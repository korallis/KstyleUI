-- test-actionbars-medallions-split-recover.lua: KSTY-311, the captain's choice to recover untouched automatic positions: a profile an earlier version detached at 16:9 after a joined Button size of 49 saved each bar's joined place, which holds the bar's centre; loaded on this version, a place still as Join off wrote it is cleared without moving the bar, so a raise to 64 keeps bars 1 and 2 the crest's gap apart, while a bar the player moved since, one attached to another element, and a place this version's Join off writes for a narrower bar keep their places.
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

local function Start(saved)
	local env, K = AB.New({ width = 1920, height = 1080, class = "WARLOCK", saved = saved, setup = function(e) e._resolveRects = true end })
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
		assert(not (K.Layout.Saved("medallions:actionbars." .. key) or {}).anchor, "this version's Join off saves no place for " .. key)
	end
	if edit then
		edit(K, joinedAt)
		env.RunTimers()
	end
	local data = AB.CoreEnv.DeepCopy(env.KstyleUIDB)
	data.layouts[profile] = data.layouts[profile] or {}
	for key, at in pairs(joinedAt) do
		data.profiles[profile].ActionBars.slabPrevious[key].wrote = AB.CoreEnv.DeepCopy(at)
		local styled = "medallions:actionbars." .. key
		if not (data.layouts[profile][styled] or {}).x then data.layouts[profile][styled] = AB.CoreEnv.DeepCopy(at) end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
	return data, joinedAt
end

local function Place(K2, key)
	return K2.Layout.Saved("medallions:actionbars." .. key) or {}
end

-- Untouched since Join off: both places are cleared on load and the bars stay where they stood, then grow away from
-- the crest at 64, its ring between them.
local earlier, joinedAt = Earlier()
local fresh, FK, fns = Start(earlier)
for key, at in pairs(joinedAt) do
	assert(not Place(FK, key).anchor and FK.Store.Module("ActionBars").slabPrevious[key].wrote == nil, "untouched: the place Join off wrote for " .. key .. " is cleared")
	local now = FK.Layout.Get("actionbars." .. key)
	assert(now.anchor == at.anchor and math.abs(now.x - at.x) < 0.01 and math.abs(now.y - at.y) < 0.01, string.format("untouched: %s stays at x %.2f, got %.2f", key, at.x, now.x))
end
SetSize(fresh, FK, 64)
local one, two = Drawn(fns.bars.bar1), Drawn(fns.bars.bar2)
local unit, px = FK.Scale.Root():GetEffectiveScale(), FK.Scale.Pixel(1)
local gap = (two[1] - one[3]) / unit
assert(gap >= FK.Setup.Layouts.MEDALLIONS_HUB_GAP - 2 * px, string.format("untouched, Button size 64: bars 1 and 2 stand the crest's gap apart, got %.2f", gap))
local ring = Rect(fns.Slab.hub)
assert(fns.Slab.hub:IsVisible() and one[3] <= ring[1] and two[1] >= ring[3], "untouched, Button size 64: the crest's ring stands between bar 1 and bar 2")
assert(#fresh._errors == 0 and FK.ErrorCount() == 0, AB.Errors(fresh))

-- Bar 2 moved by the player after Join off, or attached to bar 1: bar 2 keeps its place and Join off's record of it,
-- and bar 1's untouched place is still cleared.
local EDITS = {
	moved = function(K, at) assert(K.Layout.Set("actionbars.bar2", "x", at.bar2.x + 30)) end,
	attached = function(K) assert(K.Layout.Set("actionbars.bar2", "attachTo", "actionbars.bar1")) end,
}
for _, label in ipairs({ "moved", "attached" }) do
	local data = Earlier(EDITS[label])
	local kept = AB.CoreEnv.DeepCopy(data.layouts[profile]["medallions:actionbars.bar2"])
	local loaded, LK = Start(data)
	local now = Place(LK, "bar2")
	assert(now.anchor == kept.anchor and now.x == kept.x and now.y == kept.y and LK.Store.Module("ActionBars").slabPrevious.bar2.wrote ~= nil, string.format("%s: bar 2 keeps its place at x %s, got %s", label, tostring(kept.x), tostring(now.x)))
	assert(not Place(LK, "bar1").anchor, label .. ": bar 1's untouched place is cleared")
	assert(#loaded._errors == 0 and LK.ErrorCount() == 0, AB.Errors(loaded))
end

-- Joined at a Button size of 40, narrower than the slab's group, Join off writes the joined place on this version too,
-- keeping the bars' inner edges at the crest's gap: a reload keeps that place.
local narrow, NK = Start()
SetSize(narrow, NK, 40)
NK.Options.Write("ActionBars", "slab", false)
narrow.RunTimers()
local written = Place(NK, "bar1")
assert(written.anchor and NK.Store.Module("ActionBars").slabPrevious.bar1.wrote, "narrower: Join off writes bar 1's joined place")
local reload, RK = Start(AB.CoreEnv.DeepCopy(narrow.KstyleUIDB))
local again = Place(RK, "bar1")
assert(again.anchor == written.anchor and again.x == written.x and again.y == written.y, string.format("narrower: a reload keeps bar 1's place at x %s, got %s", tostring(written.x), tostring(again.x)))
assert(#narrow._errors == 0 and NK.ErrorCount() == 0 and #reload._errors == 0 and RK.ErrorCount() == 0, AB.Errors(narrow) .. AB.Errors(reload))

print("ok - test-actionbars-medallions-split-recover")
