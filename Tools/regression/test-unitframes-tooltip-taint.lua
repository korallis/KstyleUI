-- test-unitframes-tooltip-taint.lua: the unit tooltip's hover path, with every tooltip piece there and with the owner check or the fade missing, changes no protected frame in combat, adds no hook, writes nothing to GameTooltip itself, not even a write it undoes before the step ends or makes with rawset, and through the Blizzard functions it calls writes to GameTooltip exactly what Blizzard's own frame writes at the same step (DC-20261207-14).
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

-- Every write to GameTooltip, recorded as it happens. Its fields move to a shadow table, so that every assignment, to a
-- new field or to one it already has, reaches __newindex; a write undone before the step ends still counts. The shadow
-- reads through to the tooltip's widget type, so the tooltip's metatable keeps a method table as its __index, as the
-- client's does. A write that skips __newindex, through rawset or the table library's writers, is recorded by name as it
-- happens too. The stand-in and Blizzard's functions keep their own bookkeeping on the tooltip, so only writes made from
-- KstyleUI's files are recorded. A test takes a method away with rawset, which lands on the tooltip itself and shadows
-- the field.
local tipFields = setmetatable({}, { __index = getmetatable(tip).__index })
for key, value in pairs(tip) do
	rawset(tipFields, key, value)
end
for key in pairs(tipFields) do
	rawset(tip, key, nil)
end
local function KstyleUIWrites(level)
	local source = debug.getinfo(level, "S").source
	return source:find("^@KstyleUI_") ~= nil or source:find("^@Core/") ~= nil
end
-- written, while set, collects every write to GameTooltip by anyone, for the comparison with Blizzard's own frame below.
local written
setmetatable(tip, {
	__index = tipFields,
	__newindex = function(_, key, value)
		if recorded and KstyleUIWrites(3) then
			recorded[#recorded + 1] = "GameTooltip." .. tostring(key)
		end
		if written then
			written[#written + 1] = tostring(key)
		end
		rawset(tipFields, key, value)
	end,
})
local function RecordRaw(name, writer)
	return function(target, ...)
		local key = name == "rawset" and tostring((...)) or name
		if recorded and target == tip and KstyleUIWrites(3) then
			recorded[#recorded + 1] = "GameTooltip." .. key
		end
		if written and target == tip then
			written[#written + 1] = key
		end
		return writer(target, ...)
	end
end
env.rawset = RecordRaw("rawset", rawset)
local tableWriters = { insert = true, remove = true, sort = true }
env.table = setmetatable({}, { __index = function(_, key)
	return tableWriters[key] and RecordRaw("table." .. key, table[key]) or table[key]
end })
for _, name in ipairs({ "tinsert", "tremove", "wipe" }) do
	local writer = rawget(env, name) or _G[name]
	if writer then
		env[name] = RecordRaw(name, writer)
	end
end

-- RawFields() -> what lies on the tooltip itself: the methods a test took away, or a rawset from anywhere.
local function RawFields()
	local fields = {}
	for key, value in pairs(tip) do
		fields[key] = value
	end
	return fields
end

local function Record(step)
	recorded = {}
	local before = RawFields()
	step()
	local calls = recorded
	recorded = nil
	for key, value in pairs(RawFields()) do
		if before[key] ~= value then
			calls[#calls + 1] = "GameTooltip." .. tostring(key)
		end
	end
	return calls
end

-- KstyleUIChunk(code) compiles code as if it were a KstyleUI file, to stand in for the addon writing.
local function KstyleUIChunk(code)
	local chunk = assert(loadstring(code, "@KstyleUI_UnitFrames/TaintControl.lua"))
	setfenv(chunk, env)
	return chunk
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
	KstyleUIChunk("GameTooltip.kstyleWriteUndone = true GameTooltip.kstyleWriteUndone = nil")()
	KstyleUIChunk("GameTooltip.SetUnit = GameTooltip.SetUnit")()
	KstyleUIChunk("rawset(GameTooltip, 'kstyleRawUndone', true) rawset(GameTooltip, 'kstyleRawUndone', nil)")()
	KstyleUIChunk("table.insert(GameTooltip, true) table.remove(GameTooltip)")()
	rawset(tip, "kstyleTaintControl", true)
end)
player.button:SetAttribute("kstyleTaintControl", nil)
rawset(tip, "kstyleTaintControl", nil)
env.kstyleTaintControl = nil
local expected = { "Button:SetAttribute", "Frame:HookScript", "hooksecurefunc:kstyleTaintControl",
	"GameTooltip.kstyleWriteUndone", "GameTooltip.kstyleWriteUndone", "GameTooltip.SetUnit", "GameTooltip.kstyleRawUndone",
	"GameTooltip.kstyleRawUndone", "GameTooltip.table.insert", "GameTooltip.table.remove", "GameTooltip.kstyleTaintControl" }
for i, call in ipairs(expected) do
	assert(controls[i] and controls[i]:find(call, 1, true), "the recorder records " .. call .. ", got " .. table.concat(controls, ", "))
end
-- The stand-in's own bookkeeping is not KstyleUI writing (negative control).
expectNothing("the stand-in opening and closing the tooltip", Record(function()
	tip:SetOwner(env.UIParent, "ANCHOR_NONE")
	tip:SetUnit("player")
	tip:Hide()
end))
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

-- Every unit frame hovered, refreshed and left, in and out of combat: with every tooltip piece, with IsOwned missing
-- (the owner checked with GetOwner) and with FadeOut missing (the tooltip closed with Hide).
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	local during = combat and " in combat" or ""
	hoverEvery("hovering" .. during)
	for _, methods in ipairs({ { "IsOwned" }, { "FadeOut" } }) do
		for _, method in ipairs(methods) do
			rawset(tip, method, false)
		end
		hoverEvery("hovering with " .. table.concat(methods, " and ") .. " missing" .. during)
		for _, method in ipairs(methods) do
			rawset(tip, method, nil)
		end
	end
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

-- The client taints a write by the execution that makes it, not by the file: a field a Blizzard function writes while it
-- runs in KstyleUI's hover call is tainted like a direct write. So the hover path writes to GameTooltip, through the
-- Blizzard functions it calls, exactly what a frame of Blizzard's own writes through its own handlers at the same step
-- (staging's buttons called those handlers), in and out of combat.
local function Writes(step)
	written = {}
	step()
	local keys = written
	written = nil
	table.sort(keys)
	return table.concat(keys, " ")
end
local blizzardPlayer = env.CreateFrame("Button", nil, env.UIParent)
blizzardPlayer.unit = "player"
local STEPS = {
	{ "hover", function() W.Enter(player.button) end, function() env.UnitFrame_OnEnter(blizzardPlayer) end },
	{ "refresh", function() U.TooltipTick(env) end, function() U.TooltipTick(env) end },
	{ "leave", function() W.Leave(player.button) end, function() env.UnitFrame_OnLeave(blizzardPlayer) end },
}
write("unitTooltip", "always")
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	local ours, theirs = {}, {}
	for i, step in ipairs(STEPS) do
		ours[i] = Writes(step[2])
	end
	for i, step in ipairs(STEPS) do
		theirs[i] = Writes(step[3])
	end
	for i, step in ipairs(STEPS) do
		assert(ours[i] == theirs[i], step[1] .. (combat and " in combat" or "") .. ": KstyleUI's hover path writes " .. ours[i]
			.. " to GameTooltip where Blizzard's frame writes " .. theirs[i])
	end
	assert(ours[1] ~= "" and ours[3] ~= "", "the comparison sees the writes the tooltip's own methods make (positive control)")
end
env.SetCombat(false)

assert(#env._blockedAnchors == 0, "the game blocks " .. tostring(env._blockedAnchors[1]))
assert(#env._errors == 0, tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "KstyleUI caught an error")
print("test-unitframes-tooltip-taint: ok")
