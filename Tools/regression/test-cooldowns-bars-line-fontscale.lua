-- test-cooldowns-bars-line-fontscale.lua: Thin-line bars' room check (Settings.BarLine) measures the name and the time at the size they are drawn, after the interface font scale. With 18-unit bars and 10-unit text, the line and its text fit at 100% and the bars draw lines, on KstyleUI's own bars and on Blizzard's restyled ones; at 130% the text is 13 units, past the slot's room, so both keep the square bar, and back at 100% both draw lines again. Birg's 11-unit text at its 18-unit bars fits at 100% only.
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

-- The check itself, Birg's text sizes.
local cfg = { line = true, height = 18, nameSize = 11, timerSize = 11 }
assert(ns.Settings.BarLine(cfg), "Birg's 11-unit text fits its 18-unit bars at 100%")
Scale(env, K, 1.1)
assert(not ns.Settings.BarLine(cfg), "and not at 110%")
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
assert(#renv._errors == 0 and RK.ErrorCount() == 0, "no error: " .. tostring(renv._errors[1]))
rawset(_G, "RENDER_SCREEN", previous)
print("ok cooldowns bars line font scale: the room check measures the text after the interface font scale")
