-- test-actionbars-medallions-join-legacy.lua: KSTY-171 part 2 for profiles saved with the slab off before the Join bars 1 and 2 in the slab switch (KSTY-179): such a profile takes the slab's socket size once, only where bar 2 covered the crest, also when it is opened or chosen in combat. Split from test-actionbars-medallions-join.lua to keep each file inside its memory limit.
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Overlaps(a, b)
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
	local width, height = screen[1], screen[2]
	local what = width .. "x" .. height
	local env, K = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.RunTimers()
	local profile = K.Store.ProfileName()
	local _, _, _, _, cell, gap = K.Setup.Layouts.MedallionsGroup(K.Scale.Aspect())
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))

	-- Saved with the slab off before this switch: bars at their own larger size in places the profile saved where they
	-- stood. Each place holds its bar's centre, so the larger bars reach under the crest; in their default places they
	-- grow away from it and clear it (below).
	local saved = AB.CoreEnv.DeepCopy(env.KstyleUIDB)
	local bars = saved.profiles[profile].ActionBars
	bars.slab, bars.slabApplied, bars.slabPrevious = false, nil, nil
	local placed = {}
	for _, key in ipairs({ "bar1", "bar2" }) do
		bars[key].size, bars[key].spacing, bars[key].rows, bars[key].perRow = 50, 4, 1, 12
		local at = K.Layout.Get("actionbars." .. key)
		placed["medallions:actionbars." .. key] = { anchor = at.anchor, x = at.x, y = at.y }
	end
	saved.layouts = { [profile] = placed }
	local old, OK, ons = AB.New({ width = width, height = height, class = "WARLOCK", saved = AB.CoreEnv.DeepCopy(saved), setup = function(e) e._resolveRects = true end })
	AB.Hiding(old)
	AB.Enable(old, OK)
	old.RunTimers()
	local ocfg = OK.Store.Module("ActionBars")
	assert(ocfg.slabApplied == "detached" and math.abs(ocfg.bar2.size - cell) < 1e-6 and math.abs(ocfg.bar2.spacing - gap) < 1e-6, what .. " slab off before: the socket size once")
	assert(ocfg.slabPrevious.bar2.settings.size == 50, what .. " slab off before: the own size is kept")
	local hubRect = Rect(ons.Slab.hub)
	for i = 1, 12 do
		assert(not Overlaps(Rect(ons.bars.bar2.buttons[i]), hubRect) and not Overlaps(Rect(ons.bars.bar1.buttons[i]), hubRect), what .. " slab off before: slot " .. i .. " clears the crest")
	end
	OK.Options.Write("ActionBars", "bar2.size", 40)
	old.RunTimers()
	local again = AB.CoreEnv.DeepCopy(old.KstyleUIDB)
	local reload, RK = AB.New({ width = width, height = height, class = "WARLOCK", saved = again })
	AB.Enable(reload, RK)
	reload.RunTimers()
	assert(RK.Store.Module("ActionBars").bar2.size == 40, what .. " slab off before: a later edit survives a reload")
	RK.Options.Write("ActionBars", "slab", true)
	reload.RunTimers()
	assert(RK.Store.Module("ActionBars").bar1.size == 50, what .. " slab off before, joined: the own size scales the slab again")
	assert(#old._errors == 0 and OK.ErrorCount() == 0 and #reload._errors == 0 and RK.ErrorCount() == 0, AB.Errors(old) .. AB.Errors(reload))

	-- The same profile opened in combat (a reload mid-fight) waits, then takes the socket size once combat ends.
	local fight, FK = AB.New({ width = width, height = height, class = "WARLOCK", saved = AB.CoreEnv.DeepCopy(saved), setup = function(e) e._resolveRects = true e.SetCombat(true) end })
	AB.Hiding(fight)
	AB.Enable(fight, FK)
	fight.RunTimers()
	local fcfg = FK.Store.Module("ActionBars")
	assert(fcfg.slabApplied == "unset" and fcfg.bar2.size == 50, what .. " slab off before, in combat: nothing is rewritten yet")
	fight.SetCombat(false)
	fight.RunTimers()
	assert(fcfg.slabApplied == "detached" and math.abs(fcfg.bar2.size - cell) < 1e-6 and fcfg.slabPrevious.bar2.settings.size == 50, what .. " slab off before, after combat: the socket size once")
	assert(#fight._errors == 0 and FK.ErrorCount() == 0 and #fight._blocked == 0, AB.Errors(fight))

	-- Chosen in combat from a joined profile, the old profile waits too.
	local pick, PK = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
	AB.Hiding(pick)
	AB.Enable(pick, PK)
	pick.RunTimers()
	local fresh = PK.Store.ProfileName()
	assert(PK.Store.CopyProfile(fresh, "Old"))
	pick.KstyleUIDB.profiles.Old.ActionBars = AB.CoreEnv.DeepCopy(bars)
	pick.KstyleUIDB.layouts.Old = AB.CoreEnv.DeepCopy(placed)
	pick.SetCombat(true)
	assert(PK.Store.SetProfile("Old"))
	pick.RunTimers()
	local pcfg = PK.Store.Module("ActionBars")
	assert(pcfg.slabApplied == "unset" and pcfg.bar2.size == 50, what .. " slab off before, chosen in combat: nothing is rewritten yet")
	pick.SetCombat(false)
	pick.RunTimers()
	assert(pcfg.slabApplied == "detached" and math.abs(pcfg.bar2.size - cell) < 1e-6, what .. " slab off before, chosen in combat: the socket size once combat ends")
	assert(#pick._errors == 0 and PK.ErrorCount() == 0 and #pick._blocked == 0, AB.Errors(pick))

	-- Saved with the slab off at a grid that clears the crest, at the larger size in the default places, with the crest
	-- off, with bars 1 and 2 hidden, or with only empty sockets over the crest and Show empty buttons off: nothing is
	-- rewritten.
	for _, case in ipairs({ { size = 24, crest = true }, { size = 50, crest = true, unplaced = true }, { size = 50, crest = false }, { size = 50, crest = true, hidden = true }, { size = 50, crest = true, empty = true } }) do
		local clear = AB.CoreEnv.DeepCopy(saved)
		if case.unplaced then clear.layouts = {} end
		local cb = clear.profiles[profile].ActionBars
		cb.crest = case.crest
		if case.empty then
			for _, key in ipairs({ "bar1", "bar2" }) do cb[key].showEmpty = false end
		end
		if case.hidden then
			for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do clear.layouts[profile][key] = { shown = "never" } end
		end
		for _, key in ipairs({ "bar1", "bar2" }) do cb[key].size = case.size end
		local cenv, CK, cns = AB.New({ width = width, height = height, class = "WARLOCK", saved = clear, setup = function(e) e._resolveRects = true end })
		AB.Hiding(cenv)
		AB.Enable(cenv, CK)
		cenv.RunTimers()
		local ccfg = CK.Store.Module("ActionBars")
		local label = what .. " slab off before at " .. case.size .. (case.unplaced and " in the default places" or case.hidden and " with bars 1 and 2 hidden"
			or case.empty and " with only empty sockets over the crest" or not case.crest and " with the crest off" or "")
		assert(ccfg.bar1.size == case.size and ccfg.bar2.size == case.size and ccfg.bar2.spacing == 4 and next(ccfg.slabPrevious) == nil, label .. ": the grid stays")
		if case.crest then
			assert(ccfg.slabApplied == "detached" and cns.Slab.Covered() == false, label .. ": checked once, clear of the crest")
		end
		assert(#cenv._errors == 0 and CK.ErrorCount() == 0, AB.Errors(cenv))
	end
end

print("ok actionbars medallions join legacy")
