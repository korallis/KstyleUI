-- test-options-panels.lua: the Panels page and /kstyle panels; each Show switch hides and returns its panel through the existing shown field only, Move opens Layout Mode on it, and the page draws every shown texture on its first show.
-- Intent: the captain's approved lighter mode, part 1 ("Panels list"), from 0xDAB's ask for "showing hiding panels" instead of so much automatic layout.
local O = dofile("Tools/regression/options_env.lua")
local W = O.W
local env, K, ns = O.New({ before = function(_, kit)
	kit.Options.Write("OptionsPresentation", "tasks", false)
	for _, name in ipairs({ "UnitFrames", "Minimap", "Chat", "QoL" }) do
		kit.Modules.Register(W.CoreEnv.Module(name, {}))
	end
	kit.Modules.Enable("UnitFrames")
	kit.Modules.Enable("Minimap")
end })
local Layout = K.Layout

local function settle()
	env.RunTimers(); W.Settle(env); env.RunTimers()
end

local function Panel(key, label, module)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(200, 50)
	frame:Show()
	Layout.Register(frame, key, { anchor = "CENTER", x = 0, y = 0 }, { label = label, module = module })
	return frame
end

local player = Panel("UnitFrames.Player", "Player frame", "UnitFrames")
Panel("UnitFrames.Target", "Target frame", "UnitFrames")
Panel("Minimap.Map", "Minimap", "Minimap")
K.Modules.Disable("Minimap")
settle()

-- Owner's in-game reading 2026-11-27: a texture anchored while its page was hidden read IsRectValid false and was not drawn.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function row(fn, why)
	local list = ns.Window.Parts().content
	local _, index = O.Find(ns.Window.State().items, fn)
	assert(index, "no row: " .. why)
	list:ScrollToIndex(index, true)
	settle()
	for _, shown in ipairs(list.rows) do
		if shown.index == index and shown:IsShown() then return shown end
	end
	error("row is not on screen: " .. why)
end

local function panelRow(label)
	return row(function(item) return item.kind == "panel" and item.label == label end, label)
end

-- /kstyle panels opens the page, after General, on its first show with every texture drawn.
env.SlashCmdList.KSTYLE("panels")
settle()
assert(ns.Window.State().page == "Panels", "/kstyle panels opens the Panels page")
local ids = {}
for i, page in ipairs(ns.Pages.List()) do ids[i] = page.id end
assert(ids[1] == "General" and ids[2] == "Panels", "Panels follows General: " .. table.concat(ids, ","))
local items = ns.Window.State().items
local checked = 0
for i = 1, #items do
	ns.Window.Parts().content:ScrollToIndex(i, true)
	for _, shown in ipairs(ns.Window.Parts().content.rows) do
		local control = shown:IsVisible() and shown.controls.panel
		if control and control:IsVisible() then
			checked = checked + 1
			local undrawn = Undrawn(control, {})
			assert(#undrawn == 0, "on the Panels page's first show, " .. #undrawn .. " textures of " .. tostring(shown.item.label) .. "'s Show switch and Move have an invalid rect")
		end
	end
end
assert(checked > 0, "the first show walked the panel rows")

-- Grouping: running modules list their panels; an off module's registered panel is listed disabled and names its switch.
local labels = O.Labels(items)
local text = table.concat(labels, "|")
assert(text:find("Unit Frames|Player frame|Target frame", 1, true), "Unit Frames groups its panels: " .. text)
assert(not O.Find(items, function(item) return item.label == "Settings window" end), "the settings window cannot hide itself from this page")
local minimap = panelRow("Minimap")
assert(minimap.item.disabled and not minimap.controls.panel.toggle:IsEnabled() and not minimap.controls.panel.move:IsEnabled(), "an off module's panel is disabled")
assert(minimap.item.help == "Turn on Enable Minimap to use it.", "it names the Enable switch: " .. tostring(minimap.item.help))

-- An off module with no panel yet gets a row that opens its Enable switch; QoL, which has no panels, gets none.
local chat = row(function(item) return item.label == "Chat" and item.kind == "button" end, "Chat is off")
assert(chat.item.help == "Turn on Enable Chat to list its panels here.")
assert(not O.Find(items, function(item) return item.label == "Quality of Life" end), "QoL has no panels to list")
W.Click(chat.controls.button.buttons[1])
settle()
assert(ns.Window.State().page == "Chat", "Open goes to the Chat page")
assert(O.Find(ns.Window.State().items, function(item) return item.label == "Enable Chat" end), "where its Enable switch is")
K.Options.Open("Panels")
settle()

-- Show switch off writes shown = never and hides the panel; on brings it back.
local saved = Layout.Saved("UnitFrames.Player")
assert(player:IsShown() and Layout.Get("UnitFrames.Player").shown == "always")
local playerRow = panelRow("Player frame")
assert(playerRow.controls.panel.toggle:GetValue() == true, "a shown panel's switch is on")
W.Click(playerRow.controls.panel.toggle)
settle()
assert(Layout.Get("UnitFrames.Player").shown == "never", "off writes Shown: Never")
assert(not player:IsShown(), "the panel hides")
local after = Layout.Saved("UnitFrames.Player")
local changed = {}
for field, value in pairs(after or {}) do
	if (saved or {})[field] ~= value then changed[#changed + 1] = field end
end
assert(#changed == 1 and changed[1] == "shown", "only the shown field is written: " .. table.concat(changed, ","))
playerRow = panelRow("Player frame")
assert(playerRow.controls.panel.toggle:GetValue() == false and playerRow.item.help == "Hidden.", "the row shows it hidden")
W.Click(playerRow.controls.panel.toggle)
settle()
assert(Layout.Get("UnitFrames.Player").shown == "always" and player:IsShown(), "on brings the panel back, shown always")

-- A panel with its own rule gets that rule back, not Always.
assert(Layout.Set("UnitFrames.Target", "shown", "combat"))
settle()
local targetRow = panelRow("Target frame")
assert(targetRow.item.help == "Shown: In combat only.", "the row names the panel's own rule: " .. tostring(targetRow.item.help))
W.Click(targetRow.controls.panel.toggle)
settle()
targetRow = panelRow("Target frame")
assert(Layout.Get("UnitFrames.Target").shown == "never" and targetRow.item.help == "Hidden. On brings back In combat only.", tostring(targetRow.item.help))

-- Show all turns every hidden panel back on, each to its own rule.
W.Click(panelRow("Player frame").controls.panel.toggle)
settle()
local showAll = row(function(item) return item.label == "Show all" end, "Show all")
assert(showAll.controls.button.buttons[1]:IsEnabled(), "Show all is on while panels are hidden")
W.Click(showAll.controls.button.buttons[1])
settle()
assert(Layout.Get("UnitFrames.Player").shown == "always" and player:IsShown(), "Show all brings the player frame back")
assert(Layout.Get("UnitFrames.Target").shown == "combat", "Show all restores the target frame's own rule")
assert(not row(function(item) return item.label == "Show all" end, "Show all").controls.button.buttons[1]:IsEnabled(), "nothing left to show")

-- Move closes the window and opens Layout Mode with the panel picked.
W.Click(panelRow("Player frame").controls.panel.move)
settle()
assert(Layout.IsActive(), "Move opens Layout Mode")
assert(Layout.Mode.Selected() == "UnitFrames.Player", "with the player frame picked")
assert(not ns.Window.Frame():IsShown(), "the settings window closes")
Layout.Exit(true)

assert(#env._errors == 0, table.concat(env._errors, "\n"))
print("options panels ok")
