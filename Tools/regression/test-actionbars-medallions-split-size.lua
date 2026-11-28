-- test-actionbars-medallions-split-size.lua: from a report that, with Medallions bars 1 and 2 split, the mage's orb flare crossed the level badge at 1280x720 and the warlock's demon socket crossed bar 1's last slot at 1280x720 and 3840x2160, though both clear them joined: the joined crest shrinks to the gap its two bars snap to while the split crest stood at full size. At every screen the crest reach checks build, the split crest, with the slab switched off and with bar 2 moved up out of line, is the joined crest's size, its level badge the joined badge's size, and its centre stays within a pixel of the joined crest's, all at the Crest element's default scale; a Crest element left at half size that splits and is then scaled back to 1 draws at the joined crest's scale and size with the joined badge again, with no bar refresh, after Layout has placed the pieces under the Crest element again at each scale, where the hub, snapped again at its split scale, had come out 0.9 px narrower at 1920x1080 and the badge on its foot had risen into the mage's orb flare; slab back on and bar 2 back in line, the crest is joined again at its first size (Tools/render/scenes/hud.lua, the scene the reach checks measure).
local Scene = dofile("Tools/render/scene.lua")

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 2160 }, { 5120, 1440 } }
local UI_HEIGHT = 768
local CREST = "actionbars.crest"

local original, measured = dofile, nil
_G.dofile = function(path)
	local result = original(path)
	if path == "Tools/render/scenes/_common.lua" then
		local force = result.ForceScreen
		result.ForceScreen = function(env, ...)
			measured = env
			return force(env, ...)
		end
	end
	return result
end
_G.RENDER_SCENE_LIB = true

for _, size in ipairs(SCREENS) do
	local at = size[1] .. "x" .. size[2]
	_G.RENDER_SCREEN = { width = size[1], height = size[2], size = "auto" }
	local Hud = dofile("Tools/render/scenes/hud.lua")
	local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "MAGE", applyPreset = true }))
	local K, Slab = measured.KstyleUI, ns.Slab
	local pixel = UI_HEIGHT / size[2]
	local function Measure(what, split)
		assert((Slab.hub:GetParent() == Slab.crest) == split, at .. " " .. what .. ": the crest stands " .. (split and "on its own element" or "in the joined slab's gap"))
		assert(Slab.frame:IsShown() == not split, at .. " " .. what .. ": the joined slab plate " .. (split and "hides" or "shows"))
		local solver = Scene.RectSolver(measured)
		local hub, badge = assert(solver:rect(Slab.hub), at .. " " .. what .. ": the crest is placed"), assert(solver:rect(Slab.hub.plaque), at .. " " .. what .. ": the badge is placed")
		return { x = (hub[1] + hub[3]) / 2, y = (hub[2] + hub[4]) / 2, w = hub[3] - hub[1], h = hub[4] - hub[2], bw = badge[3] - badge[1], bh = badge[4] - badge[2], scale = Slab.hub:GetEffectiveScale() }
	end
	local joined = Measure("at first", false)
	local function Same(what, split)
		local m = Measure(what, split)
		assert(math.abs(m.scale - joined.scale) < 1e-9, string.format("%s %s: the crest draws at the joined crest's scale, %.6f against %.6f", at, what, m.scale, joined.scale))
		assert(math.abs(m.w - joined.w) < 1e-6 and math.abs(m.h - joined.h) < 1e-6,
			string.format("%s %s: the crest is the joined crest's size, %.4f against %.4f units", at, what, m.w, joined.w))
		assert(math.abs(m.bw - joined.bw) < 1e-6 and math.abs(m.bh - joined.bh) < 1e-6,
			string.format("%s %s: the level badge is the joined badge's size, %.4f against %.4f units", at, what, m.bw, joined.bw))
		assert(math.abs(m.x - joined.x) <= pixel * 1.01 and math.abs(m.y - joined.y) <= pixel * 1.01,
			string.format("%s %s: the crest keeps the joined crest's centre within a pixel, moved %.2f %.2f units", at, what, m.x - joined.x, m.y - joined.y))
		if not split then
			assert(math.abs(m.x - joined.x) < 1e-6 and math.abs(m.y - joined.y) < 1e-6, at .. " " .. what .. ": the crest is back where it was")
		end
	end

	K.Options.Write("ActionBars", "slab", false)
	measured.RunTimers()
	Same("slab off", true)
	K.Options.Write("ActionBars", "slab", true)
	measured.RunTimers()
	Same("slab back on", false)

	local y = K.Layout.Get("actionbars.bar2").y
	assert(K.Layout.Set("actionbars.bar2", "y", y + 14))
	measured.RunTimers()
	Same("bar 2 up 14", true)
	assert(K.Layout.Set("actionbars.bar2", "y", y))
	measured.RunTimers()
	Same("bar 2 back in line", false)

	-- A Crest element left at half size splits at that size. Scaled back to 1, nothing refreshes the bars, so only the
	-- Crest edit itself can bring the joined scale back, and Layout places everything under the Crest element again at each scale.
	assert(K.Layout.Set(CREST, "scale", 0.5))
	K.Options.Write("ActionBars", "slab", false)
	measured.RunTimers()
	assert(K.Layout.Set(CREST, "scale", 1))
	measured.RunTimers()
	Same("Crest at half size, slab off, scaled back to 1", true)
	K.Options.Write("ActionBars", "slab", true)
	measured.RunTimers()
	Same("slab back on after the Crest scale edit", false)

	measured = nil
	collectgarbage("collect")
end

print("actionbars medallions split size ok")
