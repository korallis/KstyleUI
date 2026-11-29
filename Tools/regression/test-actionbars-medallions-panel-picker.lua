-- test-actionbars-medallions-panel-picker.lua: the per-bar Panel choice (the backdrop plan's part 3) in the real options window. A player picks a bar on its visible tab and sees a Panel dropdown reading that bar's earlier backdrop among exactly three choices, Fits the buttons, Free size and None; picking one there changes the bar. Joined bars 1 and 2 show no Panel row, and under Frames no bar does.
local AB = dofile("Tools/regression/actionbars_env.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local env, K, bars = AB.New({ class = "WARLOCK", setup = function(e)
	e._game.petExists = true
	e.C_AddOns.LoadAddOn = function(name)
		if name == "KstyleUI_Options" and not e._addons[name] then Load(O.Files(), e) end
		return true
	end
end })
AB.Enable(env, K)
assert(K.Options.Open("ActionBars"))
local ns = env._addons.KstyleUI_Options
local function Settle() env.RunTimers(); AB.W.Settle(env); env.RunTimers() end
local function Visible(key)
	for _, row in ipairs(ns.Window.Parts().content.rows) do
		if row:IsShown() and row.item and row.item.key == key then return row end
	end
end
local function Pick(barKey)
	ns.Window.Jump({ page = "ActionBars", module = "ActionBars", key = "editBar" })
	Settle()
	local picker = assert(ns.Window.Parts().picker.controls.segmented, "the bars sit on visible tabs")
	AB.W.Click(picker.buttons[assert(picker:IndexOf(barKey))])
	Settle()
	ns.Window.Jump({ page = "ActionBars", module = "ActionBars", key = barKey .. ".panel" })
	Settle()
	return Visible(barKey .. ".panel")
end
local function Labels(dropdown)
	local out = {}
	for _, option in ipairs(dropdown:GetOptions()) do out[#out + 1] = option.label end
	table.sort(out)
	return table.concat(out, ", ")
end
Settle()
K.Options.Write("ActionBars", "consumables.hideEmpty", false)
Settle()

local THREE = "Fits the buttons, Free size, None"
for _, case in ipairs({ { "pet", "Fits the buttons" }, { "bar3", nil }, { "bar6", "None" }, { "consumables", "None" } }) do
	local key, reads = case[1], case[2]
	K.Options.Write("ActionBars", key .. ".enabled", true)
	Settle()
	reads = reads or (K.Store.Module("ActionBars").bar3.finished and "Fits the buttons" or "None")
	local row = assert(Pick(key), key .. " shows a Panel row under Medallions")
	local dropdown = assert(row.controls.dropdown, key .. ": Panel is a dropdown")
	assert(Labels(dropdown) == THREE, key .. " offers exactly the three choices, got " .. Labels(dropdown))
	assert(dropdown.text:GetText() == reads, key .. " reads its earlier backdrop, " .. reads .. ", got " .. tostring(dropdown.text:GetText()))
end

local row = assert(Pick("bar6"))
row.controls.dropdown:SetValue("fit")
Settle()
assert(K.Store.Module("ActionBars").bar6.panel == "fit" and bars.Slab.sides.bar6 and bars.Slab.sides.bar6:IsShown(), "choosing Fits the buttons gives bar 6 a plate")
row = assert(Pick("bar6"))
row.controls.dropdown:SetValue("free")
Settle()
assert(K.Layout.Live("actionbars.bar6.panel"), "choosing Free size puts bar 6's panel in Layout Mode")
row = assert(Pick("bar6"))
row.controls.dropdown:SetValue("none")
Settle()
assert(not (bars.Slab.sides.bar6 and bars.Slab.sides.bar6:IsShown()) and not K.Layout.Live("actionbars.bar6.panel"), "choosing None takes bar 6's panel away")

assert(Pick("bar1") == nil, "joined bar 1 shows no Panel row: the slab is its panel")
K.Options.Write("ActionBars", "slab", false)
Settle()
row = assert(Pick("bar1"), "detached bar 1 shows its Panel row")
assert(row.controls.dropdown.text:GetText() == "Fits the buttons", "detached bar 1 reads Fits the buttons")

K.Options.Write("HudStyle", "style", "frames")
Settle()
for _, key in ipairs({ "pet", "bar1", "bar6", "consumables" }) do
	assert(Pick(key) == nil, key .. " shows no Panel row under Frames")
end
assert(#env._errors == 0 and K.ErrorCount() == 0 and #env._blocked == 0, AB.Errors(env))
print("actionbars medallions panel picker ok")
