-- test-setup-birg-named-layout.lua: Setup.Apply of Birg while a named layout is active clears the named layout's places, in and out of combat, and the profile's own places under it survive.
local Suite = dofile("Tools/regression/suite_env.lua")

local KEY = "auras.buffs"

local Reload = Suite.Prepare(1920, 1080)

local function Run(combat)
	local where = combat and "in combat" or "out of combat"
	local env, K = Reload()
	local Layout, P = K.Layout, K.Profiles
	assert(Layout.Get(KEY), KEY .. " is a Layout element in the suite")
	assert(Layout.Update(KEY, { anchor = "TOPLEFT", x = 320, y = -40 }, nil, true))
	assert(K.Store.Layout()[KEY].x == 320, "the profile holds x 320")
	assert(P.SaveLayout("Spec"))
	local named = P.Layouts().Spec
	named[KEY] = { anchor = "TOPLEFT", x = 500, y = -40 }
	Layout.ApplyNamed(named)
	env.RunTimers()
	assert((Layout.Saved(KEY) or {}).x == 500, "the named layout places the buffs at x 500")
	assert(K.Store.Layout()[KEY].x == 320, "the named layout leaves the profile's x 320")

	if combat then env.SetCombat(true) end
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = "Birg", "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply refused Birg " .. where)
	if combat then env.SetCombat(false) end
	env.RunTimers()
	assert(K.Store.Module("Layout").preset == "Birg", "Birg is the preset " .. where)

	local place = named[KEY]
	assert(place == nil or place.x == nil, "Birg " .. where .. " clears the named layout's place, got x " .. tostring(place and place.x))
	local saved = Layout.Saved(KEY) or {}
	assert(saved.x == nil, "the active layer holds no place for " .. KEY .. " " .. where .. ", got x " .. tostring(saved.x))
	local profile = K.Store.Layout()[KEY]
	assert(type(profile) == "table" and profile.anchor == "TOPLEFT" and profile.x == 320 and profile.y == -40, "Birg " .. where .. " keeps the profile's place under the named layout, got x " .. tostring(profile and profile.x))

	Layout.ApplyNamed(nil)
	env.RunTimers()
	assert(K.Store.Layout()[KEY].x == 320, "leaving the named layout " .. where .. " gives back the profile's x 320")
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end

Run(false)
Run(true)
print("Birg over a named layout ok in and out of combat")
