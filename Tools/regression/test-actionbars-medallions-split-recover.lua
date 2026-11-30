-- test-actionbars-medallions-split-recover.lua: KSTY-311, the captain's choice to recover untouched automatic positions, leaving custom positions alone, with the review's rules for it, and KSTY-401, the same rule on 21:9 and wider screens: a place Join off wrote holds its bar's centre, so once a larger Button size would push the bar, at its own Layout scale, inside the crest's gap the place is released and the bar grows away from the crest; a place that still stands its bar at the gap stays, also one written on another screen shape; a bar the player moved or attached, or whose own place Join off wrote over, keeps its place; a malformed record loads without an error.
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

-- Drawn(bar) -> left, bottom, right, top of the bar's shown buttons in screen pixels.
local function Drawn(bar)
	local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local rect = Rect(button)
			l, b, r, t = math.min(l, rect[1]), math.min(b, rect[2]), math.max(r, rect[3]), math.max(t, rect[4])
		end
	end
	assert(l < r, bar.def.key .. " shows buttons")
	return { l, b, r, t }
end

local function Start(saved, width, height)
	local env, K = AB.New({ width = width or 1920, height = height or 1080, class = "WARLOCK", saved = saved, setup = function(e) e._resolveRects = true end })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.RunTimers()
	return env, K, env._addons.KstyleUI_ActionBars
end

local function SetSize(env, K, size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end

local function Place(K, key)
	return K.Layout.Saved("medallions:actionbars." .. key) or {}
end

local function Record(K, key)
	return K.Store.Module("ActionBars").slabPrevious[key].wrote
end

-- Apart(K, ns, what): bars 1 and 2 stand the crest's gap apart, up to a pixel each, with its ring between them.
local function Apart(K, ns, what)
	local one, two = Drawn(ns.bars.bar1), Drawn(ns.bars.bar2)
	local unit, px = K.Scale.Root():GetEffectiveScale(), K.Scale.Pixel(1)
	local gap = (two[1] - one[3]) / unit
	assert(gap >= K.Setup.Layouts.MEDALLIONS_HUB_GAP - 2 * px, string.format("%s: bars 1 and 2 stand the crest's gap apart, got %.2f", what, gap))
	local ring = Rect(ns.Slab.hub)
	assert(ns.Slab.hub:IsVisible() and one[3] <= ring[1] and two[1] >= ring[3], what .. ": the crest's ring stands between bar 1 and bar 2")
end

local function Clean(env, K)
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
end

-- Earlier(edit) -> the earlier version's profile: joined at Button size 49, then Join off, then edit(K) for what the
-- player did since. Joined placement did not change, so the joined places read here are the places its Join off wrote,
-- because the bars it detached then grew about their centres; this version's Join off writes none, so the test writes
-- them and Join off's record of them, leaving a place the edit saved.
local profile
local function Earlier(edit)
	local env, K = Start()
	assert(K.Scale.Aspect() == K.Setup.Layouts.ASPECTS[1], "1920x1080 is a 16:9 screen")
	profile = K.Store.ProfileName()
	SetSize(env, K, 49)
	local joinedAt = {}
	for _, key in ipairs({ "bar1", "bar2" }) do
		local at = K.Layout.Get("actionbars." .. key)
		joinedAt[key] = { anchor = at.anchor, x = at.x, y = at.y }
	end
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	assert(K.Store.Module("ActionBars").slabApplied == "detached", "the bars detach")
	for key in pairs(joinedAt) do
		assert(not Place(K, key).anchor, "this version's Join off saves no place for " .. key)
	end
	if edit then
		edit(env, K, joinedAt)
		env.RunTimers()
	end
	local data = AB.CoreEnv.DeepCopy(env.KstyleUIDB)
	data.layouts[profile] = data.layouts[profile] or {}
	for key, at in pairs(joinedAt) do
		data.profiles[profile].ActionBars.slabPrevious[key].wrote = AB.CoreEnv.DeepCopy(at)
		local styled = "medallions:actionbars." .. key
		if not (data.layouts[profile][styled] or {}).x then data.layouts[profile][styled] = AB.CoreEnv.DeepCopy(at) end
	end
	Clean(env, K)
	return data, joinedAt
end

-- Untouched since Join off: at the size it was written for, each place still stands its bar at the crest's gap, the
-- same place the bar's default gives it now, so it stays and the bars stand where they stood; a raise to 64 releases
-- both places and the bars grow away from the crest.
local earlier, joinedAt = Earlier()
local fresh, FK, fns = Start(earlier)
for key, at in pairs(joinedAt) do
	local now = FK.Layout.Get("actionbars." .. key)
	assert(Place(FK, key).x == at.x and Record(FK, key), "untouched: the place Join off wrote for " .. key .. " stays at its size")
	assert(now.anchor == at.anchor and math.abs(now.x - at.x) < 0.01 and math.abs(now.y - at.y) < 0.01, string.format("untouched: %s stays at x %.2f, got %.2f", key, at.x, now.x))
end
Apart(FK, fns, "untouched, Button size 49")
SetSize(fresh, FK, 64)
for key in pairs(joinedAt) do
	assert(not Place(FK, key).anchor and Record(FK, key) == nil, "untouched, raised to 64: the place Join off wrote for " .. key .. " is released")
end
Apart(FK, fns, "untouched, raised to 64")
Clean(fresh, FK)

-- Raised to 64 since Join off, as the earlier version allowed: loaded, both places are released at once and the bars
-- move out to their defaults, the crest's gap apart.
local EDITS = {
	raised = function(env, K) SetSize(env, K, 64) end,
	moved = function(_, K, at) assert(K.Layout.Set("actionbars.bar2", "x", at.bar2.x + 30)) end,
	attached = function(_, K) assert(K.Layout.Set("actionbars.bar2", "attachTo", "actionbars.bar1")) end,
}
local raised = Earlier(EDITS.raised)
local grown, GK, gns = Start(raised)
assert(not Place(GK, "bar1").anchor and not Place(GK, "bar2").anchor, "raised since: both places are released on load")
Apart(GK, gns, "raised since, Button size 64")
Clean(grown, GK)

-- Bar 2 moved by the player after Join off, or attached to bar 1: a raise to 64 leaves bar 2's place and Join off's
-- record of it, and releases bar 1's.
for _, label in ipairs({ "moved", "attached" }) do
	local data = Earlier(EDITS[label])
	local kept = AB.CoreEnv.DeepCopy(data.layouts[profile]["medallions:actionbars.bar2"])
	local loaded, LK = Start(data)
	SetSize(loaded, LK, 64)
	local now = Place(LK, "bar2")
	assert(now.anchor == kept.anchor and now.x == kept.x and now.y == kept.y and Record(LK, "bar2") ~= nil, string.format("%s, raised to 64: bar 2 keeps its place at x %s, got %s", label, tostring(kept.x), tostring(now.x)))
	assert(not Place(LK, "bar1").anchor, label .. ", raised to 64: bar 1's place is released")
	Clean(loaded, LK)
end

-- Joined at 40 under a named layout whose own places stand bars 1 and 2 out of line, Join seats them; Join off then
-- writes each seated place over the layout's own place and keeps that place in its record. Not an automatic place, it
-- stays through a raise to 64, and through a reload with the layout applied again and a raise to 55.
local seat, SeK = Start()
SetSize(seat, SeK, 40)
SeK.Options.Write("ActionBars", "slab", false)
seat.RunTimers()
assert(SeK.Profiles.SaveLayout("Raid"))
local raid = SeK.Profiles.Layouts().Raid
for _, key in ipairs({ "bar1", "bar2" }) do
	local at = SeK.Layout.Get("actionbars." .. key)
	raid["medallions:actionbars." .. key] = { anchor = at.anchor, x = at.x + (key == "bar1" and -120 or 120), y = at.y + (key == "bar2" and 14 or 0) }
end
SeK.Layout.ApplyNamed(raid)
seat.RunTimers()
SeK.Options.Write("ActionBars", "slab", true)
seat.RunTimers()
assert(next(SeK.Store.Module("ActionBars").slabSeat), "named layout out of line, joined: Join seats the bars")
SeK.Options.Write("ActionBars", "slab", false)
seat.RunTimers()
local seatedAt = {}
for _, key in ipairs({ "bar1", "bar2" }) do
	local kept = SeK.Store.Module("ActionBars").slabPrevious[key]
	seatedAt[key] = Place(SeK, key)
	assert(kept.wrote and kept.place.anchor and seatedAt[key].x == kept.wrote.x, "seated, Join off: " .. key .. "'s seated place is written over the layout's own place")
end
local function Kept(K, what)
	for _, key in ipairs({ "bar1", "bar2" }) do
		local now = Place(K, key)
		assert(now.x == seatedAt[key].x and now.y == seatedAt[key].y and Record(K, key), string.format("%s: %s keeps its place at x %s, got %s", what, key, tostring(seatedAt[key].x), tostring(now.x)))
	end
end
SetSize(seat, SeK, 64)
Kept(SeK, "seated, raised to 64")
Clean(seat, SeK)
local back, BaK = Start(AB.CoreEnv.DeepCopy(seat.KstyleUIDB))
BaK.Layout.ApplyNamed(BaK.Profiles.Layouts().Raid)
back.RunTimers()
SetSize(back, BaK, 55)
Kept(BaK, "seated, reloaded and raised to 55")
Clean(back, BaK)

-- Joined at a Button size of 40, narrower than the slab's group, Join off writes the joined place, keeping the bars'
-- inner edges at the crest's gap: a reload keeps it, and a raise to 64 releases it, the bars the crest's gap apart.
local narrow, NK = Start()
SetSize(narrow, NK, 40)
NK.Options.Write("ActionBars", "slab", false)
narrow.RunTimers()
local written = Place(NK, "bar1")
assert(written.anchor and Record(NK, "bar1"), "narrower: Join off writes bar 1's joined place")
Clean(narrow, NK)
local narrowData = AB.CoreEnv.DeepCopy(narrow.KstyleUIDB)
local reload, RK, rns = Start(AB.CoreEnv.DeepCopy(narrowData))
local again = Place(RK, "bar1")
assert(again.anchor == written.anchor and again.x == written.x and again.y == written.y, string.format("narrower: a reload keeps bar 1's place at x %s, got %s", tostring(written.x), tostring(again.x)))
SetSize(reload, RK, 64)
assert(not Place(RK, "bar1").anchor and not Place(RK, "bar2").anchor, "narrower, raised to 64: both places are released")
Apart(RK, rns, "narrower, raised to 64")
Clean(reload, RK)

-- The same narrow places with bars 1 and 2 at half scale: at 49 each bar, half as wide, still stands outside the
-- crest's gap from its place, so both places stay and the bars stand apart.
local half, HK, hns = Start(AB.CoreEnv.DeepCopy(narrowData))
for _, key in ipairs({ "bar1", "bar2" }) do assert(HK.Layout.Set("actionbars." .. key, "scale", 0.5)) end
SetSize(half, HK, 49)
for _, key in ipairs({ "bar1", "bar2" }) do
	assert(Place(HK, key).anchor and Record(HK, key), "half scale, raised to 49: the place Join off wrote for " .. key .. " stays")
end
Apart(HK, hns, "half scale, raised to 49")
Clean(half, HK)

-- At scale 1.25 the same places put each bar's inner end inside the crest's gap at an unchanged Button size: a reload
-- releases both.
local large, LgK = Start(AB.CoreEnv.DeepCopy(narrowData))
for _, key in ipairs({ "bar1", "bar2" }) do assert(LgK.Layout.Set("actionbars." .. key, "scale", 1.25)) end
large.RunTimers()
assert(Place(LgK, "bar1").anchor and Place(LgK, "bar2").anchor, "scale 1.25: the places stay until the next settle")
Clean(large, LgK)
local enlarged, EK = Start(AB.CoreEnv.DeepCopy(large.KstyleUIDB))
assert(not Place(EK, "bar1").anchor and not Place(EK, "bar2").anchor, "scale 1.25, reloaded: both places are released")
Clean(enlarged, EK)

-- Joined at 40 on a 21:9 screen, Join off writes the joined place there: a reload keeps it, since it still stands the
-- bar at the crest's gap, and a raise to 49 releases it, the bars the crest's gap apart. A profile raised to 49 with the
-- place still held, as the release allowed only on 16:9 before KSTY-401, loads with both places released. The same
-- profile on a 16:9 screen keeps the place as loaded, and a raise to 49 there releases it.
local wide, WK = Start(nil, 3440, 1440)
assert(WK.Scale.Aspect() == WK.Setup.Layouts.ASPECTS[2], "3440x1440 is a 21:9 screen")
SetSize(wide, WK, 40)
WK.Options.Write("ActionBars", "slab", false)
wide.RunTimers()
local there = Place(WK, "bar1")
assert(there.anchor and Record(WK, "bar1"), "21:9: Join off writes bar 1's joined place")
Clean(wide, WK)
local wideData = AB.CoreEnv.DeepCopy(wide.KstyleUIDB)
local stay, SK, sns = Start(AB.CoreEnv.DeepCopy(wideData), 3440, 1440)
assert(Place(SK, "bar1").x == there.x and Record(SK, "bar1"), "21:9, reloaded: bar 1 keeps its place")
Apart(SK, sns, "21:9, reloaded")
SetSize(stay, SK, 49)
assert(not Place(SK, "bar1").anchor and not Place(SK, "bar2").anchor, "21:9, raised to 49: both places are released")
Apart(SK, sns, "21:9, raised to 49")
Clean(stay, SK)
local held = AB.CoreEnv.DeepCopy(wideData)
for _, key in ipairs({ "bar1", "bar2" }) do held.profiles[profile].ActionBars[key].size = 49 end
local grownWide, GWK, gwns = Start(held, 3440, 1440)
assert(not Place(GWK, "bar1").anchor and not Place(GWK, "bar2").anchor, "21:9, raised to 49 before this load: both places are released on load")
Apart(GWK, gwns, "21:9, raised to 49 before this load")
Clean(grownWide, GWK)
local moved, MK, mns = Start(wideData)
local here = Place(MK, "bar1")
assert(here.x == there.x and Record(MK, "bar1"), string.format("21:9 place on a 16:9 screen: bar 1 keeps its place at x %s, got %s", tostring(there.x), tostring(here.x)))
Apart(MK, mns, "21:9 place on a 16:9 screen, as loaded")
SetSize(moved, MK, 49)
assert(not Place(MK, "bar1").anchor, "21:9 place on a 16:9 screen, raised to 49: bar 1's place is released")
Apart(MK, mns, "21:9 place on a 16:9 screen, raised to 49")
Clean(moved, MK)

-- On a 32:9 screen spread across its width, the same Join off at 40 and a raise to 49 release both places.
local spread, SpK, spns = Start(nil, 5120, 1440)
SpK.Options.Write("Layout", "arrangement", "spread")
spread.RunTimers()
assert(SpK.Scale.Aspect() == SpK.Setup.Layouts.ASPECTS[3], "5120x1440 spread is a 32:9 screen")
SetSize(spread, SpK, 40)
SpK.Options.Write("ActionBars", "slab", false)
spread.RunTimers()
assert(Place(SpK, "bar1").anchor and Record(SpK, "bar1"), "32:9: Join off writes bar 1's joined place")
SetSize(spread, SpK, 49)
assert(not Place(SpK, "bar1").anchor and not Place(SpK, "bar2").anchor, "32:9, raised to 49: both places are released")
Apart(SpK, spns, "32:9, raised to 49")
Clean(spread, SpK)

-- A detached profile whose record of a written place is not a place, as an import may carry: it loads and takes a
-- raise without an error.
local odd = Earlier()
odd.profiles[profile].ActionBars.slabPrevious.bar1.wrote = 5
odd.profiles[profile].ActionBars.slabPrevious.bar2.wrote = { anchor = "BOTTOM", y = 64 }
local broken, BK = Start(odd)
SetSize(broken, BK, 64)
Clean(broken, BK)

print("ok - test-actionbars-medallions-split-recover")
