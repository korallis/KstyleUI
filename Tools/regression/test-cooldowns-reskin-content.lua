-- test-cooldowns-reskin-content.lua: Birg's thin-line tracked bars on Blizzard's restyled bars follow Blizzard's own anchoring. Edit Mode's Bar Content set to Name Only (SetBarContent hides the icon and anchors the bar's LEFT without clearing its points) leaves each bar with the line's two points only, starting at the slot's left; a pooled item acquired again under Icon Only takes the line after its icon. Leaving Birg then gives each bar Blizzard's layout as it stands now (Name Only's bar at the icon's left, Icon Only's after the icon), never the anchors from before the change, and the item frames never move.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local F = dofile("Tools/regression/editmode_fake.lua")

local previous = rawget(_G, "RENDER_SCREEN")
rawset(_G, "RENDER_SCREEN", { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" })
local env, K, ns = C.New({ setup = function(e)
	C.Game(e)
	Common.ForceScreen(e)
end })
F.Install(env, { saved = {}, active = 1 })
C.Enable(env, K)
local viewer = C.Native(env, "BuffBarCooldownViewer", F.Find(F.Modern(), F.VIEWER, F.BUFF_BAR), {
	{ id = 401, icon = 132208, name = "Rapid Fire", left = 9, total = 15 },
	{ id = 402, icon = 132179, name = "Mend Pet", left = 12, total = 15 },
}, tostring)
local first, second = viewer._items[1], viewer._items[2]

local function Pick(layout)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
end

local function Point(p, rel, rp, x, y)
	return table.concat({ p, tostring(rel), rp, string.format("%.4f", x), string.format("%.4f", y) }, " ")
end
local function Points(region)
	local out = {}
	for i = 1, region:GetNumPoints() do
		out[#out + 1] = Point(region:GetPoint(i))
	end
	return table.concat(out, "|")
end
local function Moved(item)
	for _, call in ipairs(item._calls) do
		if call.method == "SetPoint" or call.method == "ClearAllPoints" then return true end
	end
	return false
end
local XML = {}
for _, item in ipairs({ first, second }) do
	XML[item] = { name = Points(item.Bar.Name), duration = Points(item.Bar.Duration) }
end

-- Line(item, after) checks the bar is the line's two points only: after the icon, or at the slot's left.
local function Line(item, afterIcon, what)
	local bar = item.Bar
	assert(bar:GetNumPoints() == 2, what .. ": the bar holds the line's two points only, got " .. Points(bar))
	local p, rel, rp = bar:GetPoint(1)
	if afterIcon then
		assert(p == "TOPLEFT" and rel == item.Icon and rp == "TOPRIGHT", what .. ": the line starts after the icon, got " .. Points(bar))
	else
		assert(p == "TOPLEFT" and rel == item and rp == "TOPLEFT", what .. ": with no icon the line starts at the slot's left, got " .. Points(bar))
	end
	p, rel, rp = bar:GetPoint(2)
	assert(p == "TOPRIGHT" and rel == item and rp == "TOPRIGHT", what .. ": and runs to the slot's end")
	assert(bar.lineOn ~= false and select(1, bar.Name:GetPoint(1)) == "TOPLEFT", what .. ": the name is under the line")
end

Pick("Birg")
assert(ns.Reskin.IsActive("bars") and K.Options.Read("Cooldowns", "bars.line") == true, "Birg draws Blizzard's restyled tracked bars as lines")
Line(first, true, "Birg")
Line(second, true, "Birg")

-- Edit Mode: Name Only.
viewer:SetBarContent(C.BAR_CONTENT.NameOnly)
env.RunTimers()
assert(not first.Icon:IsShown(), "Name Only hides the icon")
Line(first, false, "Name Only")
Line(second, false, "Name Only")

-- A pooled item acquired again after the content changed to Icon Only, for another buff.
viewer.barContent = C.BAR_CONTENT.IconOnly
viewer:OnAcquireItemFrame(second)
second:SetCooldownID(403, true)
env.RunTimers()
assert(second.Icon:IsShown(), "Icon Only shows the icon again")
Line(second, true, "a pooled item under Icon Only")
Line(first, false, "the other item, still Name Only")

-- Leaving Birg gives each bar Blizzard's layout as it stands now.
Pick("DPS")
assert(K.Options.Read("Cooldowns", "bars.line") == false, "DPS draws no lines")
assert(Points(first.Bar) == Point("LEFT", first.Icon, "LEFT", 0, 0) .. "|" .. Point("RIGHT", first, "RIGHT", 0, 0),
	"the Name Only bar is back at the icon's left, got " .. Points(first.Bar))
assert(Points(second.Bar) == Point("LEFT", second.Icon, "RIGHT", 2, 0) .. "|" .. Point("RIGHT", second, "RIGHT", 0, 0),
	"the Icon Only bar is back after its icon, got " .. Points(second.Bar))
for _, item in ipairs({ first, second }) do
	assert(Points(item.Bar.Name) == XML[item].name and Points(item.Bar.Duration) == XML[item].duration, "the name and the time are back at Blizzard's anchors")
	assert(not Moved(item), "the item frame itself never moves")
end

-- Blizzard anchors a bar while the line is off: nothing of KstyleUI's comes back on.
viewer:SetBarContent(C.BAR_CONTENT.IconAndName)
env.RunTimers()
assert(Points(first.Bar) == Point("LEFT", first.Icon, "RIGHT", 2, 0) .. "|" .. Point("RIGHT", first, "RIGHT", 0, 0), "off, Blizzard's anchoring stands alone")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
rawset(_G, "RENDER_SCREEN", previous)
print("ok cooldowns reskin content: the line follows Blizzard's bar content and gives back its current layout")
