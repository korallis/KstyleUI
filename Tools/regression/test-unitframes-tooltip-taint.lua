-- test-unitframes-tooltip-taint.lua: the unit tooltip's hover path, KstyleUI's own and its hand-over to Blizzard's handlers, changes no protected frame in combat, adds no hook and writes nothing to GameTooltip (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local Frames = ns.Frames
local tip = env.GameTooltip

local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
write("unitTooltip", "always")
write("player.hoverBorder", true)
for _, unit in ipairs({ "target", "targettarget", "focus", "focustarget", "pet", "boss1", "boss2", "boss3", "boss4", "boss5" }) do
	U.SetUnit(env, unit, { name = "Unit " .. unit, level = 60, health = 50, healthMax = 100, reaction = 2 })
end
env.SetTarget(true)

U.Lockdown(env, ns)

-- The recorder: while a step runs, any call that changes a protected frame (the unit buttons and their parents) in
-- combat, any script hooked or set on any frame, and any hooksecurefunc. Reading calls are not recorded.
local CHANGES = { "^Set", "^Show$", "^Hide$", "^Clear", "^Enable", "^Disable", "^Register", "^Unregister", "^Raise",
	"^Lower", "^Hook" }
local function changes(key)
	for _, pattern in ipairs(CHANGES) do
		if key:find(pattern) then
			return true
		end
	end
	return false
end

local recorded
local meta = getmetatable(env.UIParent)
local index = meta.__index
meta.__index = function(object, key)
	local method = index(object, key)
	if not recorded or type(method) ~= "function" or type(key) ~= "string" then
		return method
	end
	return function(self, ...)
		local hook = key == "HookScript" or key == "SetScript"
		local secure = rawget(self, "IsProtected") == W.Protected and env.InCombatLockdown() and changes(key)
		if recorded and (hook or secure) then
			recorded[#recorded + 1] = tostring(rawget(self, "_name") or self._type) .. ":" .. key
		end
		return method(self, ...)
	end
end
local hooksecurefunc = env.hooksecurefunc
function env.hooksecurefunc(...)
	if recorded then
		recorded[#recorded + 1] = "hooksecurefunc:" .. tostring((...))
	end
	return hooksecurefunc(...)
end

-- Fields(tooltip) -> the tooltip's own fields, the stand-in's bookkeeping (underscored) left out.
local function Fields(tooltip)
	local fields = {}
	for key, value in pairs(tooltip) do
		if type(key) ~= "string" or key:sub(1, 1) ~= "_" then
			fields[tostring(key)] = value
		end
	end
	return fields
end

-- The fields the stand-in installed, taken again after the test takes a method away or puts it back.
local installed = Fields(tip)
local function Record(step)
	recorded = {}
	step()
	local calls = recorded
	recorded = nil
	for key, value in pairs(Fields(tip)) do
		if installed[key] ~= value then
			calls[#calls + 1] = "GameTooltip." .. key
		end
	end
	return calls
end

local function expectNothing(where, calls)
	assert(#calls == 0, where .. ": " .. table.concat(calls, ", "))
end

-- Positive controls: the recorder sees each kind of change it is there to catch.
local player = Frames.Get("player").views[1]
env.SetCombat(true)
local controls = Record(function()
	player.button:SetAttribute("kstyleTaintControl", true)
	env.CreateFrame("Frame"):HookScript("OnShow", function() end)
	env.kstyleTaintControl = function() end
	env.hooksecurefunc("kstyleTaintControl", function() end)
	rawset(tip, "kstyleTaintControl", true)
end)
player.button:SetAttribute("kstyleTaintControl", nil)
rawset(tip, "kstyleTaintControl", nil)
env.kstyleTaintControl = nil
local expected = { "Button:SetAttribute", "Frame:HookScript", "hooksecurefunc:kstyleTaintControl", "GameTooltip.kstyleTaintControl" }
for i, call in ipairs(expected) do
	assert(controls[i] and controls[i]:find(call, 1, true), "the recorder records " .. call .. ", got " .. table.concat(controls, ", "))
end
env.SetCombat(false)

local function hoverEvery(where)
	for _, kind in ipairs(U.KINDS) do
		for _, view in ipairs(Frames.Get(kind).views) do
			expectNothing(where .. ", " .. view.unit, Record(function()
				W.Enter(view.button)
				local open = GT.Shown(tip)
				assert(open and open.owner == view.button, where .. ", " .. view.unit .. ": the frame's tooltip opens")
				U.TooltipTick(env)
				U.TooltipTick(env)
				W.Leave(view.button)
			end))
		end
	end
end

-- The hover highlight's first layout watches its frames' scale once with hooksecurefunc (Core/Widgets/Base.lua,
-- ManagedScale), as it does on staging; that is the highlight, not the tooltip, so each frame is hovered once first.
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(Frames.Get(kind).views) do
		W.Enter(view.button)
		W.Leave(view.button)
	end
end

-- Every unit frame hovered, refreshed and left, in and out of combat, on KstyleUI's own path and handed to Blizzard's
-- handlers (IsOwned missing).
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	local during = combat and " in combat" or ""
	hoverEvery("hovering" .. during)
	local isOwned = rawget(tip, "IsOwned")
	rawset(tip, "IsOwned", false)
	installed = Fields(tip)
	hoverEvery("hovering on Blizzard's handlers" .. during)
	rawset(tip, "IsOwned", isOwned)
	installed = Fields(tip)
end
env.SetCombat(false)

-- Combat starting and ending under the pointer with Unit tooltips on Out of combat closes and reopens the tooltip and
-- changes nothing else. The unit watches show and hide the buttons as combat starts (the engine's state driver,
-- unitframes_env.lua's model of it), so what changes is held to the same transition with nothing hovered.
write("unitTooltip", "noCombat")
local function Transition(hovered)
	if hovered then
		W.Enter(player.button)
	end
	local starting = Record(function() env.SetCombat(true) end)
	local closed = GT.Shown(tip) == nil
	local ending = Record(function() env.SetCombat(false) end)
	local reopened = GT.Shown(tip) ~= nil
	if hovered then
		W.Leave(player.button)
	end
	table.sort(starting)
	table.sort(ending)
	return table.concat(starting, ", "), table.concat(ending, ", "), closed, reopened
end
local idleStart, idleEnd = Transition(false)
local start, finish, closed, reopened = Transition(true)
assert(start == idleStart, "combat starting while hovered changes " .. start .. " where with nothing hovered it changes " .. idleStart)
assert(finish == idleEnd, "combat ending while hovered changes " .. finish .. " where with nothing hovered it changes " .. idleEnd)
assert(closed, "combat starting under Out of combat closes the tooltip")
assert(reopened, "combat ending under Out of combat reopens the tooltip")

assert(#env._blockedAnchors == 0, "the game blocks " .. tostring(env._blockedAnchors[1]))
assert(#env._errors == 0, tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "KstyleUI caught an error")
print("test-unitframes-tooltip-taint: ok")
