-- test-cooldowns-reskin-line.lua: Thin-line bars (bars.line, Birg's, here with 18-unit bars) on the restyled path, the one tracked buff bars take on a client whose aura data can turn secret. On, each of Blizzard's tracked bars keeps its slot, its height and its icon tile; the black edge goes, the dark track stays under a full-strength fill, and the bar becomes a 2-unit line along the slot's top from the icon's right to the slot's end, the time under its right end and the name before it, 2 units under the line, as the cast bars hold their spell. A 12-unit bar has no room for that and stays square. It holds through a scale change in combat; with Edit Mode's viewer at 130% the text draws 30% taller in a slot that keeps its height, so the bar is square until the viewer is back. Off, or when the restyle stops, Blizzard's own anchors, the bar's height and the edge come back, and the item frames themselves never move.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local F = dofile("Tools/regression/editmode_fake.lua")

local previous = rawget(_G, "RENDER_SCREEN")
rawset(_G, "RENDER_SCREEN", { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" })
local env, K, ns = C.New({ setup = function(e)
	C.Game(e)
	Common.ForceScreen(e)
end })
local edit = { saved = {}, active = 1 }
F.Install(env, edit)
C.Enable(env, K)
K.Options.Write("Cooldowns", "path", "reskin")
local entry = F.Find(F.Modern(), F.VIEWER, F.BUFF_BAR)
local viewer = C.Native(env, "BuffBarCooldownViewer", entry, {
	{ id = 401, icon = 132208, name = "Rapid Fire", left = 9, total = 15 },
	{ id = 402, icon = 132179, name = "Mend Pet", left = 12, total = 15 },
}, tostring)
assert(ns.Reskin.IsActive("bars"), "tracked bars take the restyled path")
local W, Widgets = C.W, K.Widgets

-- Forever's own anchors (the fake game's, from CooldownViewer.xml at 1.60.1): the bar 2 units after the icon, the name
-- and the time inside it.
local function Points(region)
	local out = {}
	for i = 1, region:GetNumPoints() do
		local p, rel, rp, x, y = region:GetPoint(i)
		out[#out + 1] = table.concat({ p, tostring(rel), rp, string.format("%.4f", x), string.format("%.4f", y) }, " ")
	end
	return table.concat(out, "|")
end
-- JustifyV(text): a font string's vertical justification; one the fake game never set answers nil, the game's MIDDLE.
local function JustifyV(text)
	return text:GetJustifyV() or "MIDDLE"
end
local native = {}
for _, item in ipairs(viewer._items) do
	local bar = item.Bar
	assert(select(3, bar:GetPoint(1)) == "RIGHT" and bar.Name:GetNumPoints() == 2, "the fake game anchors the bar after the icon")
	native[item] = { bar = Points(bar), name = Points(bar.Name), duration = Points(bar.Duration), nameV = JustifyV(bar.Name), durationV = JustifyV(bar.Duration) }
end
-- Moved(item) -> whether KstyleUI anchored the item frame itself (Blizzard's grid places items without these calls).
local function Moved(item)
	for _, call in ipairs(item._calls) do
		if call.method == "SetPoint" or call.method == "ClearAllPoints" then return true end
	end
	return false
end
ns.Reskin.Refresh()
env.RunTimers()

local function Off(what)
	for _, item in ipairs(viewer._items) do
		local bar, factor = item.Bar, Widgets.ScaleFactor(item)
		assert(Points(bar) == native[item].bar and Points(bar.Name) == native[item].name and Points(bar.Duration) == native[item].duration,
			what .. ": Blizzard's anchors are back, got " .. Points(bar))
		assert(JustifyV(bar.Name) == native[item].nameV and JustifyV(bar.Duration) == native[item].durationV, what .. ": and Blizzard's vertical justification")
		assert(W.Near((bar:GetHeight() + 2 * Widgets.Border(bar)) * factor, K.Scale.Snap(ns.Settings.current.bars.height)), what .. ": the bar fills its slot inside its edge")
		local edge = Widgets.BarEdge(bar)
		assert(edge.hard:IsShown() and edge.soft:IsShown(), what .. ": the black edge is back")
	end
end
assert(K.Options.Default("Cooldowns", "bars.line") == false, "Thin-line bars is off by default")
Off("off")

local function On(what)
	local height = K.Scale.Snap(ns.Settings.current.bars.height)
	for _, item in ipairs(viewer._items) do
		local bar, factor = item.Bar, Widgets.ScaleFactor(item)
		local h = bar:GetHeight() * factor
		local px = Widgets.Border(bar) * factor
		assert(h >= px - 1e-6 and h <= Widgets.LINE_BAR + px + 1e-6, what .. ": the bar is a 2-unit line, got " .. tostring(h))
		local p, rel, rp, _, y = bar:GetPoint(1)
		assert(p == "TOPLEFT" and rel == item.Icon and rp == "TOPRIGHT" and y == 0, what .. ": the line starts at the icon's top right")
		p, rel, rp = bar:GetPoint(2)
		assert(p == "TOPRIGHT" and rel == item and rp == "TOPRIGHT", what .. ": and runs along the slot's top to its end")
		p, rel, rp, _, y = bar.Duration:GetPoint(1)
		assert(p == "TOPRIGHT" and rel == bar and rp == "BOTTOMRIGHT" and y < 0, what .. ": the time is under the line's right end")
		p, rel, rp = bar.Name:GetPoint(1)
		assert(p == "TOPLEFT" and rel == bar and rp == "BOTTOMLEFT", what .. ": the name is under the line")
		assert(bar.Name:GetJustifyV() == "TOP" and bar.Duration:GetJustifyV() == "TOP", what .. ": the name and the time hang from their boxes' tops, under the line")
		p, rel, rp = bar.Name:GetPoint(2)
		assert(p == "BOTTOMRIGHT" and rel == bar.Duration and rp == "BOTTOMLEFT", what .. ": and stops before the time")
		p, rel, rp, _, y = bar.Duration:GetPoint(2)
		assert(p == "BOTTOMRIGHT" and rel == item and rp == "BOTTOMRIGHT" and y == 0, what .. ": the time's box ends at the slot's foot")
		assert(W.Near(bar.Name:GetBottom(), item:GetBottom()) and W.Near(bar.Duration:GetBottom(), item:GetBottom()),
			what .. ": no text box hangs below its slot, name " .. tostring(bar.Name:GetBottom()) .. ", slot " .. tostring(item:GetBottom()))
		local edge = Widgets.BarEdge(bar)
		assert(not edge.hard:IsShown() and not edge.soft:IsShown() and edge.track:IsShown(), what .. ": no black edge, the dark track under the fill")
		local color = W.LastCall(bar, "SetStatusBarColor")
		assert(color and color[4] == 1, what .. ": the line is at full strength")
		assert(W.Near(item:GetHeight() * factor, height) and W.Near(item.Icon:GetHeight() * factor, height), what .. ": the slot and the icon tile keep their height")
		assert(not Moved(item), what .. ": the item frame itself never moves")
	end
end
K.Options.Write("Cooldowns", "bars.line", true)
env.RunTimers()
Off("on, in a 12-unit bar with no room for the text under the line")
K.Options.Write("Cooldowns", "bars.height", 18)
env.RunTimers()
On("on")

env.SetCombat(true)
viewer:SetScale(0.8)
viewer._items[1]:SetScale(0.7)
On("a scale change in combat")
viewer:SetScale(1.3)
Off("the viewer at 130%, its text past the slot's room")
viewer:SetScale(0.8)
On("the viewer back at 80%")
K.Options.Write("Cooldowns", "bars.line", false)
env.RunTimers()
Off("off in combat")
env.SetCombat(false)

K.Options.Write("Cooldowns", "bars.line", true)
env.RunTimers()
On("on again")
K.Options.Write("Cooldowns", "path", "mirror")
env.RunTimers()
for _, item in ipairs(viewer._items) do
	assert(Points(item.Bar) == native[item].bar and Points(item.Bar.Name) == native[item].name and Points(item.Bar.Duration) == native[item].duration,
		"the restyle stopping gives Blizzard's anchors back")
end
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
C.Clean(env, { SetParent = true, Hide = true, SetScript = true })
rawset(_G, "RENDER_SCREEN", previous)
print("ok cooldowns reskin line: Blizzard's tracked bars as 2-unit lines with the text under them, and back")
