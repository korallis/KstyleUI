-- test-actionbars-medallions-join.lua: KSTY-171 part 2, the Join bars 1 and 2 in the slab switch. Detaching keeps every button where it was, at the slab's socket size, with the earlier values kept; joining restores them and the slab; a profile saved with the slab off takes the socket size once, so bar 2 no longer covers the crest (KSTY-179).
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Buttons(ns)
	local out = {}
	for _, key in ipairs({ "bar1", "bar2" }) do
		for i = 1, 12 do out[#out + 1] = Rect(ns.bars[key].buttons[i]) end
	end
	return out
end

local function Same(a, b, px, what)
	for i = 1, #a do
		for j = 1, 4 do
			assert(math.abs(a[i][j] - b[i][j]) <= px, string.format("%s: button %d edge %d moved %.2f", what, i, j, b[i][j] - a[i][j]))
		end
	end
end

local function Overlaps(a, b)
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
	local width, height = screen[1], screen[2]
	local what = width .. "x" .. height
	local env, K, ns = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.RunTimers()
	local Slab, cfg = ns.Slab, K.Store.Module("ActionBars")
	local px = 768 / height * 1.01
	local _, _, _, _, cell, gap = K.Setup.Layouts.MedallionsGroup(K.Scale.Aspect())
	local before, size1 = Buttons(ns), cfg.bar1.size

	-- Detach: nothing moves or grows, each bar wears its own plate and the crest stays.
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Same(before, Buttons(ns), px, what .. " detached")
	assert(not Slab.frame:IsShown() and Slab.sides.bar1:IsVisible() and Slab.sides.bar2:IsVisible() and Slab.hub:IsVisible(), what .. " detached: two plates and the crest")
	for _, key in ipairs({ "bar1", "bar2" }) do
		local bar = cfg[key]
		assert(math.abs(bar.size - cell) < 1e-6 and math.abs(bar.spacing - gap) < 1e-6, what .. " detached: " .. key .. " takes the socket size and spacing")
		assert(bar.rows == 1 and bar.perRow == 12, what .. " detached: " .. key .. " keeps one row")
	end
	assert(cfg.slabPrevious.bar1.settings.size == size1, what .. " detached: the earlier size is kept")
	assert(K.Options.Row("ActionBars", "slab").label == "Join bars 1 and 2 in the slab", what .. ": the switch's label")
	assert(K.Options.Row("ActionBars", "bar1.rows").showWhen(cfg) and K.Options.Row("ActionBars", "bar1.perRow").showWhen(cfg), what .. " detached: the arrangement rows show")

	-- Rearranged while detached, then joined: the slab, its one row and the earlier values come back.
	K.Options.Write("ActionBars", "bar1.perRow", 6)
	local place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "x", place.x + 40))
	env.RunTimers()
	assert(ns.bars.bar1.buttons[7]:GetTop() < ns.bars.bar1.buttons[1]:GetTop(), what .. " detached: bar 1 wraps at 6 per row")
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(Slab.frame:IsShown() and Slab.Pair(), what .. " joined: the slab returns")
	Same(before, Buttons(ns), px, what .. " joined")
	assert(cfg.bar1.size == size1 and cfg.bar1.perRow == 12 and next(cfg.slabPrevious) == nil, what .. " joined: the kept values are back")
	assert(not K.Options.Row("ActionBars", "bar1.rows").showWhen(cfg), what .. " joined: the arrangement rows hide")

	-- A joined slab scaled by Button size detaches at its own socket size and joined places.
	K.Options.Write("ActionBars", "bar1.size", 52)
	env.RunTimers()
	local scaled = Buttons(ns)
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Same(scaled, Buttons(ns), px, what .. " scaled, detached")
	assert(math.abs(cfg.bar2.size - cell * 52 / ns.defaults.bar1.size) < 1e-6, what .. " scaled, detached: the socket size follows the slab's scale")
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	Same(scaled, Buttons(ns), px, what .. " scaled, joined")
	assert(cfg.bar1.size == 52, what .. " scaled, joined: the slab keeps its scale")
	K.Options.Write("ActionBars", "bar1.size", size1)
	env.RunTimers()

	-- In combat the switch waits; nothing protected moves until combat ends.
	env.SetCombat(true)
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	assert(cfg.slabApplied == true and #env._blocked == 0, what .. " combat: the detach waits with nothing blocked")
	env.SetCombat(false)
	env.RunTimers()
	assert(cfg.slabApplied == false and math.abs(cfg.bar1.size - cell) < 1e-6, what .. " after combat: detached")
	Same(before, Buttons(ns), px, what .. " detached after combat")

	-- A profile copy keeps its state; a fresh profile stays joined.
	local profile = K.Store.ProfileName()
	assert(K.Store.CopyProfile(profile, "Copy") and K.Store.SetProfile("Copy"))
	env.RunTimers()
	assert(cfg ~= K.Store.Module("ActionBars") and K.Store.Module("ActionBars").slabApplied == false and not Slab.frame:IsShown(), what .. ": the copy stays detached")
	assert(K.Store.SetProfile(profile))
	env.RunTimers()
	assert(#env._errors == 0 and K.ErrorCount() == 0 and #env._blocked == 0, AB.Errors(env))

	-- Saved with the slab off before this switch: bars at their own larger size, under the crest.
	local saved = AB.CoreEnv.DeepCopy(env.KstyleUIDB)
	local bars = saved.profiles[profile].ActionBars
	bars.slab, bars.slabApplied, bars.slabPrevious = false, nil, nil
	for _, key in ipairs({ "bar1", "bar2" }) do
		bars[key].size, bars[key].spacing, bars[key].rows, bars[key].perRow = 50, 4, 1, 12
	end
	saved.layouts = {}
	local old, OK, ons = AB.New({ width = width, height = height, class = "WARLOCK", saved = saved, setup = function(e) e._resolveRects = true end })
	AB.Hiding(old)
	AB.Enable(old, OK)
	old.RunTimers()
	local ocfg = OK.Store.Module("ActionBars")
	assert(ocfg.slabApplied == false and math.abs(ocfg.bar2.size - cell) < 1e-6 and math.abs(ocfg.bar2.spacing - gap) < 1e-6, what .. " slab off before: the socket size once")
	assert(ocfg.slabPrevious.bar2.settings.size == 50, what .. " slab off before: the own size is kept")
	local ring = Rect(ons.Slab.hub)
	for i = 1, 12 do
		assert(not Overlaps(Rect(ons.bars.bar2.buttons[i]), ring) and not Overlaps(Rect(ons.bars.bar1.buttons[i]), ring), what .. " slab off before: slot " .. i .. " clears the crest")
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
end

print("ok actionbars medallions join")
