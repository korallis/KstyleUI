-- test-options-fine-placement.lua: Show fine placement; an element's 17 fine placement rows start tucked away, one account switch on the Elements page and at the top of each Positions and sizes section shows them, search still finds a tucked row with the switch beside it, going to one shows them, and the switch draws every texture on its first show.
-- Intent: the captain's approved plan to tuck fine placement away, starting tucked ("Tucked away; one switch shows them"), from 0xDAB's ask for "hidden options for pixel perfect to not owerwhelm".
local O = dofile("Tools/regression/options_env.lua")
local W = O.W
local env, K, ns = O.New({ before = function(_, kit)
	kit.Options.Write("OptionsPresentation", "tasks", false)
	kit.Modules.Register(W.CoreEnv.Module("UnitFrames", {}))
	kit.Modules.Enable("UnitFrames")
end })
local Layout, L = K.Layout, K.L
local state = ns.Window.State()

local function settle()
	env.RunTimers(); W.Settle(env); env.RunTimers()
end

local function Panel(key, label)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(200, 50)
	frame:Show()
	Layout.Register(frame, key, { anchor = "CENTER", x = 0, y = 0 },
		{ label = label, module = "UnitFrames", resizable = true, scalable = true, minWidth = 50, maxWidth = 400, minHeight = 20, maxHeight = 200 })
	return frame
end
Panel("UnitFrames.Player", "Player frame")
Panel("UnitFrames.Target", "Target frame")
settle()

local EVERYDAY = { "Shown", "Attach to", "Width", "Height", "Scale", "Opacity in combat", "Opacity out of combat" }
local FINE = { "Anchor", "X offset", "Y offset", "Strata", "Snap", "Side", "Offset", "Point on this element", "Point on the other element",
	"Attached X offset", "Attached Y offset", "Match width", "Match height", "Extra width", "Extra height", "Match width of", "Match height of" }
local SWITCH = L["Show fine placement"]

-- The rows the open page shows for one element: from its header up to its Reset button.
local function ElementRows(label)
	local out, inside = {}, false
	for _, item in ipairs(state.items) do
		if item.kind == "header" and item.label == label then
			inside = true
		elseif inside then
			if item.kind == "button" then break end
			out[item.label] = true
		end
	end
	return out
end

local function Count(rows, labels)
	local n = 0
	for _, label in ipairs(labels) do
		if rows[L[label]] then n = n + 1 end
	end
	return n
end

local function Switches()
	local n = 0
	for _, item in ipairs(state.items) do
		if item.label == SWITCH then n = n + 1 end
	end
	return n
end

-- Tucked by default: the Elements page offers the switch and each element shows its 7 everyday rows only.
assert(K.Store.Account().optionsFinePlacement == nil, "nothing is saved until the player flips the switch")
ns.Window.Show("Elements")
settle()
assert(state.page == "Elements", "the Elements page opens")
assert(Switches() == 1, "the Elements page offers one Show fine placement switch, not " .. Switches())
local rows = ElementRows("Player frame")
assert(Count(rows, EVERYDAY) == 7, "the 7 everyday rows show while tucked, not " .. Count(rows, EVERYDAY))
assert(Count(rows, FINE) == 0, "no fine placement row shows while tucked, not " .. Count(rows, FINE))

-- Unit Frames' Positions and sizes section starts with the switch.
ns.Window.Show("UnitFrames")
settle()
local _, header = O.Find(state.items, function(item) return item.kind == "header" and item.label == L["Positions and sizes"] end)
assert(header and state.items[header + 1].label == SWITCH, "the switch tops the module page's Positions and sizes section")
assert(Count(ElementRows("Target frame"), FINE) == 0, "the module page tucks the rows too")

-- Flipping the switch shows all 24 rows on every page and saves it for the account.
local switch = O.Find(state.items, function(item) return item.label == SWITCH end)
assert(switch.get() == false, "the switch reads off by default")
switch.set(true)
settle()
assert(K.Store.Account().optionsFinePlacement == true, "the switch saves for the account")
rows = ElementRows("Target frame")
assert(Count(rows, EVERYDAY) + Count(rows, FINE) == 24, "with the switch on each element shows its 24 rows, not " .. Count(rows, EVERYDAY) + Count(rows, FINE))
ns.Window.Show("Elements")
settle()
assert(Count(ElementRows("Player frame"), FINE) == 17, "the Elements page follows the same switch")

-- First show: the switch's textures are drawn on the page's first show.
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
local parts = ns.Window.Parts()
local _, at = O.Find(state.items, function(item) return item.label == SWITCH end)
parts.content:ScrollToIndex(at, true)
settle()
local drawn
for _, shown in ipairs(parts.content.rows) do
	if shown:IsShown() and shown.index == at then
		drawn = true
		local undrawn = Undrawn(shown, {})
		assert(#undrawn == 0, "on its first show, " .. #undrawn .. " textures of the switch's row have an invalid rect")
	end
end
assert(drawn, "the switch's row is on screen")

-- Search finds a tucked row and shows the switch beside it; going there shows the rows.
switch.set(false)
settle()
local function Query(text)
	parts.search:SetText(text)
	parts.search:GetScript("OnTextChanged")(parts.search, true)
end
Query("Attached Y offset")
local found, index = O.Find(state.items, function(item) return item.label == L["Attached Y offset"] end)
assert(found and found.advanced, "search finds a tucked row")
local beside = O.Find(state.items, function(item) return item.label == SWITCH end)
assert(beside, "the switch shows beside the tucked result")
local _, switchAt = O.Find(state.items, function(item) return item.label == SWITCH end)
assert(switchAt < index, "the switch comes before the tucked row")
assert(Switches() == 1, "one switch in the results, not " .. Switches())
beside.set(true)
settle()
assert(K.Store.Account().optionsFinePlacement == true, "the switch in the results flips the same setting")
beside.set(false)
settle()
Query("Attached Y offset")
found = O.Find(state.items, function(item) return item.label == L["Attached Y offset"] end)
assert(ns.Window.GoTo(found), "going to a tucked result lands on its row")
assert(K.Store.Account().optionsFinePlacement == true, "going to a tucked result shows fine placement")
settle()

print("ok test-options-fine-placement")
