-- test-setup-light-combat.lua: a layout picked in combat after Light saves no places of its own for the buffs and
-- debuffs. Light turns the minimap off and the pick turns it on again; the places follow the map only when combat ends,
-- and Setup must compare against the places as they are with the map on, not the ones still worked out without it.
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local KEYS = { "auras.buffs", "auras.debuffs" }
local edit = { saved = {}, active = 1 }
local env, K = Suite.New(nil, 1920, 1080, function(e)
	e.SetQuiet(true)
	e.SetCallLog(false)
	EditModeFake.Install(e, edit)
end)
local Setup = K.Setup

local function Apply(layout)
	local choice = Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", layout
	if layout == "Light" then
		choice.light, choice.layout = true, "DPS"
		for name in pairs(choice.modules) do choice.modules[name] = name == "ActionBars" end
	end
	assert(Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
end

local function Places()
	local out = {}
	for _, key in ipairs(KEYS) do
		local place = assert(K.Layout.Get(key), key .. " is registered")
		out[key] = string.format("%s %.4f %.4f", place.anchor, place.x, place.y)
	end
	return out
end

for _, layout in ipairs({ "Tank", "DPS", "Healer" }) do
	local where = layout .. " in combat after Light"
	Apply(layout)
	local wanted = Places()
	Apply("Light")
	assert(Places()["auras.buffs"] ~= wanted["auras.buffs"], where .. ": Light, with no minimap, stands the buffs elsewhere")
	env.SetCombat(true)
	Apply(layout)
	env.SetCombat(false)
	env.RunTimers()
	local now = Places()
	for _, key in ipairs(KEYS) do
		local saved = K.Layout.Saved(key) or {}
		assert(saved.anchor == nil and saved.x == nil and saved.y == nil, where .. ": saves no place for " .. key .. ", got "
			.. tostring(saved.anchor) .. " " .. tostring(saved.x) .. " " .. tostring(saved.y))
		assert(now[key] == wanted[key], where .. ": " .. key .. " stands at " .. now[key] .. ", wanted " .. wanted[key])
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end

print("setup light combat ok: Tank, DPS and Healer picked in combat after Light save no buff places")
