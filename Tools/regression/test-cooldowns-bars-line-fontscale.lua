-- test-cooldowns-bars-line-fontscale.lua: Thin-line bars' room check measures the name and the time at the size they are drawn, after the interface font scale: KstyleUI's own bars from the settings (Settings.BarLine), Blizzard's restyled bars from the font each text Blizzard shows really holds, in the item's own units (Codex's two probes: a 24-unit name font while Blizzard's bar shows its name, and the viewer at 150%; KstyleUI's Name off fades Blizzard's name, and a faded name takes no room). With 18-unit bars and 10-unit text, the line and its text fit at 100% and the bars draw lines, on KstyleUI's own bars and on Blizzard's restyled ones; at 130% the text is 13 units, past the slot's room, so both keep the square bar, and back at 100% both draw lines again. 11-unit text in 18-unit bars fits at 100% only; Birg's own 8-unit caption in its 22-unit bars fits up to 130%.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local F = dofile("Tools/regression/editmode_fake.lua")

local function Setup(K, path)
	K.Options.Write("Cooldowns", "path", path)
	K.Options.Write("Cooldowns", "bars.line", true)
	K.Options.Write("Cooldowns", "bars.height", 18)
	K.Options.Write("Cooldowns", "bars.nameSize", 10)
	K.Options.Write("Cooldowns", "bars.timerSize", 10)
end

local function Scale(env, K, scale)
	assert(K.Theme.SetFontScale(scale), "the font scale " .. scale .. " is allowed")
	env.RunTimers()
end

-- KstyleUI's own tracked bars.
local env, K, ns = C.New({ setup = C.Game })
env._cdm.auras[4001] = { auraInstanceID = 81 }
env._cdm.auras[4002] = { auraInstanceID = 82 }
Setup(K, "mirror")
C.Enable(env, K)
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
env.RunTimers()
local row = ns.Mirror.Row("bars")
local function MirrorLines()
	local lines = 0
	for _, bar in ipairs({ row.bars[1], row.bars[2] }) do
		if bar.status.lineOn then lines = lines + 1 end
	end
	return lines
end
assert(MirrorLines() == 2, "own bars: 10-unit text fits an 18-unit line bar at 100%")
Scale(env, K, 1.3)
assert(MirrorLines() == 0 and row.bars[1].edge.hard:IsShown(), "own bars: at 130% the 13-unit text has no room under the line, so the square bar stays")
Scale(env, K, 1)
assert(MirrorLines() == 2, "own bars: back at 100% the lines come back")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))

-- The check itself: 11-unit text in 18-unit bars fits at 100% and not at 110%. Birg's 8-unit caption in its 22-unit
-- bars fits up to 130%.
local cfg = { line = true, height = 18, nameSize = 11, timerSize = 11 }
assert(ns.Settings.BarLine(cfg), "11-unit text fits 18-unit bars at 100%")
Scale(env, K, 1.1)
assert(not ns.Settings.BarLine(cfg), "and not at 110%")
Scale(env, K, 1.3)
assert(ns.Settings.BarLine({ line = true, height = 22, nameSize = 8, timerSize = 8 }), "Birg's 8-unit caption fits its 22-unit bars at 130%")
Scale(env, K, 1)

-- Blizzard's restyled tracked bars.
local previous = rawget(_G, "RENDER_SCREEN")
rawset(_G, "RENDER_SCREEN", { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" })
local renv, RK, rns = C.New({ setup = function(e)
	C.Game(e)
	Common.ForceScreen(e)
end })
F.Install(renv, { saved = {}, active = 1 })
C.Enable(renv, RK)
Setup(RK, "reskin")
local viewer = C.Native(renv, "BuffBarCooldownViewer", F.Find(F.Modern(), F.VIEWER, F.BUFF_BAR), {
	{ id = 401, icon = 132208, name = "Rapid Fire", left = 9, total = 15 },
	{ id = 402, icon = 132179, name = "Mend Pet", left = 12, total = 15 },
}, tostring)
rns.Reskin.Refresh()
renv.RunTimers()
local function ReskinLines()
	local lines = 0
	for _, item in ipairs(viewer._items) do
		if not RK.Widgets.BarEdge(item.Bar).hard:IsShown() and select(1, item.Bar.Name:GetPoint(1)) == "TOPLEFT" and select(3, item.Bar.Name:GetPoint(1)) == "BOTTOMLEFT" then
			lines = lines + 1
		end
	end
	return lines
end
assert(rns.Reskin.IsActive("bars") and ReskinLines() == 2, "restyled bars: 10-unit text fits an 18-unit line bar at 100%")
Scale(renv, RK, 1.3)
assert(ReskinLines() == 0, "restyled bars: at 130% the square bar stays")
Scale(renv, RK, 1)
assert(ReskinLines() == 2, "restyled bars: back at 100% the lines come back")

-- Blizzard's bars measure the text they really draw, in the item's own units. Fits(): every bar with the line on has a
-- lane under it (the slot less the line and the gap) at least as tall as the font of each text Blizzard shows and
-- KstyleUI has not faded.
local function Fits()
	for _, item in ipairs(viewer._items) do
		local bar = item.Bar
		local _, _, _, _, gapY = bar.Name:GetPoint(1)
		local lane = item:GetHeight() - bar:GetHeight() + gapY
		for _, text in ipairs({ bar.Name, bar.Duration }) do
			local _, size = text:GetFont()
			if text:IsShown() and text:GetAlpha() > 0 and size > lane + 1e-6 then return false end
		end
	end
	return true
end
local function Restyle()
	rns.Reskin.Refresh()
	renv.RunTimers()
end
assert(Fits(), "restyled bars: the 10-unit text sits in the lane under the line")

-- Codex's first probe: a 24-unit name font. Blizzard's bar shows its name at Icon and Name, so the 24-unit name has
-- no room: the square bar. KstyleUI's Name off fades Blizzard's name, which then takes no room, and only the 10-unit
-- time draws under the line; Bar Content at Icon Only, where Blizzard hides the name itself, does the same.
RK.Options.Write("Cooldowns", "bars.nameSize", 24)
Restyle()
assert(viewer._items[1].Bar.Name:IsShown() and ReskinLines() == 0, "restyled bars: Blizzard's name shows, and 24 units of it has no room under the line")
RK.Options.Write("Cooldowns", "bars.name", false)
Restyle()
assert(viewer._items[1].Bar.Name:GetAlpha() == 0 and ReskinLines() == 2 and Fits(), "restyled bars: with Name off the faded name takes no room, and the 10-unit time fits under the line")
RK.Options.Write("Cooldowns", "bars.name", true)
Restyle()
assert(ReskinLines() == 0, "restyled bars: Name on again, the 24-unit name has no room")
viewer:SetBarContent(C.BAR_CONTENT.IconOnly)
renv.RunTimers()
assert(not viewer._items[1].Bar.Name:IsShown() and ReskinLines() == 2 and Fits(), "restyled bars: with the name hidden by Icon Only, the 10-unit time fits under the line")
viewer:SetBarContent(C.BAR_CONTENT.IconAndName)
renv.RunTimers()
assert(ReskinLines() == 0, "restyled bars: back at Icon and Name, the 24-unit name has no room again")
RK.Options.Write("Cooldowns", "bars.nameSize", 10)
Restyle()
assert(ReskinLines() == 2 and Fits(), "restyled bars: the 10-unit name back, the lines come back")

-- Codex's second probe: the 10-unit name with Edit Mode's viewer at 150%. The text follows the viewer's scale while
-- the slot keeps its 18 units, so in the item's own units the lane is about 8.7 and the font 10: the square bar.
viewer:SetScale(1.5)
renv.RunTimers()
assert(ReskinLines() == 0, "restyled bars: with the viewer at 150% the 10-unit font is taller than the lane under the line")
viewer:SetScale(1)
renv.RunTimers()
assert(ReskinLines() == 2 and Fits(), "restyled bars: the viewer back at 100%, the lines come back")
assert(#renv._errors == 0 and RK.ErrorCount() == 0, "no error: " .. tostring(renv._errors[1]))
rawset(_G, "RENDER_SCREEN", previous)
print("ok cooldowns bars line font scale: the room check measures the text after the interface font scale")
