-- test-cooldowns-tray-statues-order.lua: the Medallions tray's two statues draw whatever the order they are anchored and shown in (DC-20261207-9): switched off and on while the tray shows (they were anchored while hidden, r2), switched on while the interface is hidden (in combat and out of it) and then shown, and switched on before Tray frame itself; every time both show with a valid rect, where a reload of the same settings puts them.
local C = dofile("Tools/regression/cooldowns_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local function New(saved)
	local sample = C.Sample()
	for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = C.CATEGORY.Utility } end
	local env, K, ns = C.New({ saved = saved, cooldowns = sample, setup = function(e) C.Game(e) end })
	local function Settle() env.RunTimers() W.Settle(env) end
	Settle()
	return { env = env, K = K, ns = ns, Settle = Settle }
end
local view = New({ version = 42, characters = {}, profiles = { Default = {
	Cooldowns = { enabled = true, path = "mirror", utility = { onlyCooling = true, frame = true, columns = 8, rows = 1 } },
} } })
local env, K = view.env, view.K

local function Caps(of)
	local row = of.ns.Mirror.Row("utility")
	return row and row.tray and row.tray.caps or {}
end
local function Statues(of)
	local out = {}
	for _, cap in ipairs(Caps(of)) do
		if cap:IsVisible() then
			out[#out + 1] = string.format("%s %.2f %.2f %.2f %.2f", tostring(cap:IsRectValid()), cap:GetLeft(), cap:GetRight(), cap:GetTop(), cap:GetBottom())
		end
	end
	return table.concat(out, " | ")
end
local function Write(key, value)
	K.Options.Write("Cooldowns", key, value)
	view.Settle()
end
local function Right(label)
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(env._errors[1]))
	local caps = Caps(view)
	local shown, drawn = 0, 0
	for _, cap in ipairs(caps) do
		if cap:IsVisible() then
			shown = shown + 1
			if cap:IsRectValid() then drawn = drawn + 1 end
		end
	end
	assert(shown == 2 and drawn == 2, label .. ": both statues draw, " .. shown .. " shown, " .. drawn .. " drawn")
	local reload = New(CoreEnv.DeepCopy(env.KstyleUIDB))
	assert(Statues(view) == Statues(reload), label .. ": the statues sit where a reload puts them\n  live:   " .. Statues(view) .. "\n  reload: " .. Statues(reload))
end

Right("the tray with its statues at login")
-- r2: switched off and on while the tray shows; the statues were anchored while hidden.
Write("utility.statues", false)
assert(not Caps(view)[1]:IsShown() and not Caps(view)[2]:IsShown(), "Tray statues off hides both statues")
Write("utility.statues", true)
Right("Tray statues off and on again")
-- Switched on while the interface is hidden, out of combat and in it, then shown.
for _, combat in ipairs({ false, true }) do
	local tag = combat and " in combat" or ""
	Write("utility.statues", false)
	env.SetCombat(combat)
	env.UIParent:Hide()
	view.Settle()
	Write("utility.statues", true)
	env.UIParent:Show()
	view.Settle()
	env.SetCombat(false)
	view.Settle()
	Right("Tray statues on while the interface was hidden" .. tag)
end
-- Switched on before Tray frame: the statues are laid as the tray is first built and shown.
Write("utility.frame", false)
Write("utility.statues", false)
Write("utility.statues", true)
Write("utility.frame", true)
Right("Tray statues on before Tray frame")
print("ok - the tray statues draw whatever the order they are shown and anchored in")
