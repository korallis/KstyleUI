-- test-skins-button-font-owners.lua: the skin whose switch decides a button's label is its nearest registered owner, and while every skin of that owner is off the skin writes nothing to the label: a button made while off keeps Blizzard's fonts, Blizzard's colour stays, the quest log's buttons follow the quest log's switch even when it starts off, the pointer paint leaves an off label's colour alone, a window two skins share sweeps new buttons while either is on, a label swept before its window registers takes the state fonts once it does, the restore puts back the font of the state the label shows without reading the button's possibly secret state, a font another addon sets for a state while the skin is on is taken as Blizzard's for the reload-free restore and never drawn while on, a skin font another addon copies into another state or into another button, or writes back while off, gives way to the slot's own Blizzard font, one copied into a slot Blizzard left empty to Blizzard's font of the state it stands for on the button that made it, a label another addon replaces and keeps shown draws Blizzard's face once the skin is off, replacing a label and reopening its window leaves one hold on the button, turning the skin off leaves Blizzard's own font in every slot, and every paint that reads a button's possibly secret enabled flag checks it first. Each case runs under both client rules for the state-font swap and, where it turns the skin off, with both switches.
local Windows = dofile("Tools/regression/skins_windows.lua")
local Fonts = dofile("Tools/regression/skins_button_fonts.lua")
local S = Windows.S
local W = S.W

local MODES = { rawget(_G, "SKINS_BUTTON_FONT_OWNERS_HOOKS") and { name = "run", hooks = true } or { name = "skip", hooks = false } }
local BLIZZARD_YELLOW = { 1, 0.82, 0 }
local TRACK = "QuestMapFrame.QuestsFrame.DetailsFrame.TrackButton"

local failures = {}
local function check(ok, message)
	if not ok then
		failures[#failures + 1] = message
	end
end

local function Num(v)
	return type(v) == "number" and string.format("%.4f", v) or tostring(v)
end

local function Face(object)
	local path, size, flags = object:GetFont()
	return tostring(path) .. " " .. Num(size) .. " " .. tostring(flags)
end

local function IsSkinFace(text)
	return tostring((text:GetFont())):find("KstyleUI", 1, true) ~= nil
end

local function Settle(ctx)
	ctx.env.RunTimers()
	W.Settle(ctx.env)
end

local function Show(ctx)
	for _, frame in ipairs(ctx.parts.show) do
		S.Show(frame)
	end
	Settle(ctx)
end

local function Hide(ctx)
	for _, frame in ipairs(ctx.parts.show) do
		frame:Hide()
	end
end

-- Open(key, mode, skins, late) opens a stand-in window with the Skins module on and the profile's Skins settings skins.
-- late lists frame names that only take their global names when the window's addon loads, as a load-on-demand
-- window's frames arrive in the client.
local function Open(key, mode, skins, late)
	local B, parts
	local arriving = {}
	local env, K, ns = S.New({
		stateFontHooks = mode.hooks,
		saved = {
			version = 12, profiles = { Default = { Skins = skins or {} } },
			characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
		},
		before = function(e)
			B = S.Blizzard(e)
			parts = select(2, Windows.Build(key, e, B))
			Fonts.Dress(e, key, B.made)
			Fonts.PanelTabs(e)
			for _, name in ipairs(late or {}) do
				arriving[name] = e[name]
				e[name] = nil
			end
		end,
	})
	K.Modules.Enable("Skins")
	for name, frame in pairs(arriving) do
		env[name] = frame
	end
	local spec = Windows.Spec(key)
	if spec.addon then
		S.LoadAddOn(env, spec.addon)
	end
	local ctx = { env = env, K = K, ns = ns, B = B, parts = parts, key = key, label = mode.name .. "|" .. key }
	Show(ctx)
	return ctx
end

local function Switch(ctx, skin, on)
	ctx.K.Options.Write("Skins", skin .. ".enabled", on)
	Settle(ctx)
end

-- Held(ctx, wants) -> the buttons whose label draws in the skin's face and whose state fonts Forever's XML lists, in
-- path order, each as { button, label, row }; wants(row) and swept(label) narrow them.
local function Held(ctx, wants, swept)
	local list = {}
	for _, frame in ipairs(ctx.B.made) do
		local label = Fonts.Label(frame)
		local row = label and Fonts.Row(ctx.key, Fonts.Path(frame), label:GetText() or "")
		if row and not row.missing and IsSkinFace(label) and (not wants or wants(row)) and (not swept or swept(label)) then
			list[#list + 1] = { button = frame, label = label, row = row, path = Fonts.Path(frame) }
		end
	end
	table.sort(list, function(a, b)
		return a.path < b.path
	end)
	return list
end

local function Find(ctx, path, enabled)
	for _, frame in ipairs(ctx.B.made) do
		if Fonts.Path(frame) == path and (not enabled or frame:IsEnabled()) then
			return { button = frame, label = Fonts.Label(frame), path = path }
		end
	end
	return nil
end

-- Made(ctx, model) makes a button beside model's, as a pooled or lazily built Blizzard button arrives, with the
-- Blizzard state fonts model's row lists.
local function Made(ctx, model)
	local button = ctx.env.CreateFrame("Button", nil, model.button:GetParent())
	button:SetSize(80, 22)
	local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	label:SetText("Made later")
	button:SetFontString(label)
	for _, state in ipairs(Fonts.STATES) do
		local name = model.row[state.key]
		if name then
			button[state.set](button, Fonts.Font(ctx.env, name))
		end
	end
	label:SetFontObject(Fonts.Font(ctx.env, model.row.normal))
	return { button = button, label = label, path = model.path .. "+made" }
end

-- Draws(ctx, entry, what, want) checks the label's face at rest, under the pointer and after it leaves.
local function Draws(ctx, entry, what, want)
	local states = { { "rest" }, { "hover", W.Enter }, { "leave", W.Leave } }
	for _, step in ipairs(states) do
		if step[2] then
			step[2](entry.button)
			Settle(ctx)
		end
		local expected = want(step[1])
		check(Face(entry.label) == expected, ctx.label .. "|" .. entry.path .. "|" .. what .. " " .. step[1] .. ": the label draws in "
			.. Face(entry.label) .. ", expected " .. expected)
	end
end

-- Shows(ctx, entry, what, font) checks that the skin off, the label draws in font, Blizzard's font for its state: the
-- font object, which carries the state's colour, and its face.
local function Shows(ctx, entry, what, font)
	local object = entry.label:GetFontObject()
	check(object == font and Face(entry.label) == Face(font), ctx.label .. "|" .. entry.path .. "|" .. what .. ", the skin off: the label shows "
		.. tostring(object and object:GetName()) .. " in " .. Face(entry.label) .. ", Blizzard's font for the state is "
		.. tostring(font and font:GetName()) .. " in " .. Face(font))
end

-- Blizzard(ctx, entry) -> a want for Draws: the face of Blizzard's own state font from Forever's XML, highlight under
-- the pointer and normal otherwise.
local function Blizzard(ctx, entry)
	local row = Fonts.Row(ctx.key, entry.path, entry.label:GetText() or "")
	check(row ~= nil and not row.missing, ctx.label .. "|" .. entry.path .. ": no XML row")
	return function(state)
		local name = state == "hover" and row.highlight or row.normal
		return Face(Fonts.Font(ctx.env, name))
	end
end

-- Keeps(ctx, entry, what) gives the label Blizzard's yellow and checks that the pointer entering and leaving keeps it.
local function Keeps(ctx, entry, what)
	entry.label:SetTextColor(unpack(BLIZZARD_YELLOW))
	for _, step in ipairs({ { "hover", W.Enter }, { "leave", W.Leave } }) do
		step[2](entry.button)
		Settle(ctx)
		local r, g, b = entry.label:GetTextColor()
		check(Num(r) == Num(BLIZZARD_YELLOW[1]) and Num(g) == Num(BLIZZARD_YELLOW[2]) and Num(b) == Num(BLIZZARD_YELLOW[3]),
			ctx.label .. "|" .. entry.path .. "|" .. what .. " " .. step[1] .. ": Blizzard's yellow became " .. Num(r) .. "," .. Num(g) .. "," .. Num(b))
	end
end

local function Clean(ctx)
	check(#ctx.env._errors == 0 and ctx.K.ErrorCount() == 0, ctx.label .. ": " .. tostring(ctx.env._errors[1]))
end

-- Finding 1: a button made while the character sheet's skin is off takes neither the skin's face from the window
-- measures on show nor any face the skin then drops on hover.
local function MadeWhileOff(mode)
	local ctx = Open("character", mode)
	local model = Held(ctx)[1]
	check(model ~= nil, ctx.label .. ": no skinned button to copy")
	if not model then
		return
	end
	Switch(ctx, "character", false)
	Hide(ctx)
	local made = Made(ctx, model)
	Show(ctx)
	Draws(ctx, made, "made while off", function(state)
		local font = state == "hover" and made.button:GetHighlightFontObject() or made.button:GetNormalFontObject()
		return Face(font)
	end)
	Clean(ctx)
end

-- Finding 1: once the character sheet's skin is off, a colour Blizzard gives a swept button label stays.
local function ColourWhileOff(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, nil, ctx.ns.Style.IsSwept)[1]
	check(entry ~= nil, ctx.label .. ": no swept button label")
	if not entry then
		return
	end
	Switch(ctx, "character", false)
	entry.label:SetTextColor(unpack(BLIZZARD_YELLOW))
	Settle(ctx)
	local r, g, b = entry.label:GetTextColor()
	check(Num(r) == Num(BLIZZARD_YELLOW[1]) and Num(g) == Num(BLIZZARD_YELLOW[2]) and Num(b) == Num(BLIZZARD_YELLOW[3]),
		ctx.label .. "|" .. entry.path .. ": with the skin off, Blizzard's yellow became " .. Num(r) .. "," .. Num(g) .. "," .. Num(b))
	Clean(ctx)
end

-- Finding 2: the quest log's Track button follows the quest log's switch, even when the map opened with it off.
local function QuestLogOwner(mode)
	local ctx = Open("worldmap", mode, { questLog = { enabled = false } })
	Switch(ctx, "questLog", true)
	Switch(ctx, "worldMap", false)
	local track = Find(ctx, TRACK)
	check(track ~= nil, ctx.label .. ": no " .. TRACK)
	if not track then
		return
	end
	local rest = Face(track.label)
	check(IsSkinFace(track.label), ctx.label .. "|" .. TRACK .. ": with the quest log's skin on and the map's off, the label draws in " .. rest)
	Draws(ctx, track, "quest log on, map off", function()
		return rest
	end)
	Clean(ctx)
end

-- With the quest log's skin off since login and the map's on, the quest log's own switch decides the Track button: it
-- keeps Blizzard's fonts at rest, under the pointer and after it leaves, with Consistent window spacing on or off, and
-- with the map's frames there at login or arriving when the map's addon loads.
local function QuestLogStartsOff(mode, spacing, late)
	local ctx = Open("worldmap", mode, { questLog = { enabled = false }, windowMetrics = spacing }, late)
	local track = Find(ctx, TRACK)
	check(track ~= nil, ctx.label .. ": no " .. TRACK)
	if not track then
		return
	end
	Draws(ctx, track, "quest log off since login, spacing " .. tostring(spacing) .. (late and ", map loaded later" or ""), Blizzard(ctx, track))
	Clean(ctx)
end

-- Once a skin is off, none of the four pointer paints that colour a label touches it: a button and a tab painted by the
-- core skin (the quest log's Track button, a talents tab) and by the Part B kit (the trainer's Train button, the friends
-- list's first tab) keep Blizzard's yellow under the pointer and after it leaves.
local OFF_PAINTS = {
	{ key = "worldmap", skins = { "questLog" }, path = TRACK },
	{ key = "talents", skins = { "spellbook", "talents" }, path = "PlayerSpellsFrame.TalentsFrame.TabSystem.<child>" },
	{ key = "trainer", skins = { "trainer" }, path = "ClassTrainerFrame.TrainButton" },
	{ key = "friends", skins = { "friends" }, path = "FriendsFrameTab1" },
}

local function HoverWhileOff(mode)
	for _, case in ipairs(OFF_PAINTS) do
		local ctx = Open(case.key, mode)
		local entry = Find(ctx, case.path)
		check(entry ~= nil, ctx.label .. ": no " .. case.path)
		if entry then
			for _, skin in ipairs(case.skins) do
				Switch(ctx, skin, false)
			end
			Keeps(ctx, entry, table.concat(case.skins, " and ") .. " off")
		end
		Clean(ctx)
	end
end

-- Every addon load registers each skinned window's frame again, and a frame registered again holds its skin once:
-- styling the Track button's label with the quest log's skin off asks the quest log's switch once and leaves the label.
local function ClaimsOnce(mode)
	local ctx = Open("worldmap", mode, { questLog = { enabled = false } })
	for i = 1, 5 do
		S.LoadAddOn(ctx.env, "KstyleUISpike" .. i)
	end
	local track = Find(ctx, TRACK)
	local Skins = ctx.ns.Skins
	local IsOn, asked = Skins.IsOn, 0
	Skins.IsOn = function(key)
		if key == "questLog" then
			asked = asked + 1
		end
		return IsOn(key)
	end
	ctx.ns.Style.Text(track.label)
	Skins.IsOn = IsOn
	check(asked == 1 and not IsSkinFace(track.label), ctx.label .. "|" .. TRACK .. ": after five more addon loads, styling the label asked the quest"
		.. " log's switch " .. asked .. " times and left it in " .. Face(track.label))
	Clean(ctx)
end

-- A button made beside the Track button while the quest log's skin is off keeps Blizzard's fonts though the map's skin
-- sweeps that far, and takes the skin from the reopen sweep once the quest log's skin is on again. Consistent window
-- spacing is off, so the window measures restyle nothing on show.
local function MadeUnderOffOwner(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local track = Find(ctx, TRACK)
	track.row = Fonts.Row(ctx.key, TRACK, track.label:GetText() or "")
	Switch(ctx, "questLog", false)
	Hide(ctx)
	local made = Made(ctx, track)
	Show(ctx)
	Draws(ctx, made, "quest log off", function(state)
		local font = state == "hover" and made.button:GetHighlightFontObject() or made.button:GetNormalFontObject()
		return Face(font)
	end)
	Switch(ctx, "questLog", true)
	Hide(ctx)
	Show(ctx)
	local rest = Face(made.label)
	check(IsSkinFace(made.label), ctx.label .. "|" .. made.path .. ": the quest log's skin on again, the label draws in " .. rest)
	Draws(ctx, made, "quest log on again", function()
		return rest
	end)
	Clean(ctx)
end

-- With the map's skin off first, turning the quest log's skin on gives the Track button the skin's fonts again, with
-- Consistent window spacing off, so no window measure restyles it on the way.
local function QuestLogAfterMapOff(mode)
	local ctx = Open("worldmap", mode, { questLog = { enabled = false }, windowMetrics = false })
	Switch(ctx, "worldMap", false)
	Switch(ctx, "questLog", true)
	local track = Find(ctx, TRACK)
	local rest = Face(track.label)
	check(IsSkinFace(track.label), ctx.label .. "|" .. TRACK .. ": the map's skin off, then the quest log's on: the label draws in " .. rest)
	Draws(ctx, track, "map off, quest log on", function()
		return rest
	end)
	Clean(ctx)
end

-- A skin that sweeps a window of its own before registering it, as the popups skin does for each popup, still gives
-- the swept button labels the skin's state fonts once it registers, with Consistent window spacing off, so no window
-- measure styles them again on the way: a popup button keeps one face under the pointer.
local function SweptBeforeOwned(mode)
	local ctx = Open("popups", mode, { windowMetrics = false })
	local button = Find(ctx, "StaticPopup4.ButtonContainer.Button1")
	check(button ~= nil, ctx.label .. ": no StaticPopup4.ButtonContainer.Button1")
	if not button then
		return
	end
	local rest = Face(button.label)
	check(IsSkinFace(button.label), ctx.label .. "|" .. button.path .. ": the swept popup button draws in " .. rest)
	Draws(ctx, button, "spacing off", function()
		return rest
	end)
	Clean(ctx)
end

-- Finding 3: with the spellbook's skin off and the talents' on, a button made in their shared window takes the skin.
local function SharedWindow(mode)
	local ctx = Open("talents", mode, { windowMetrics = false })
	local model = Held(ctx)[1]
	check(model ~= nil, ctx.label .. ": no skinned button to copy")
	if not model then
		return
	end
	Switch(ctx, "spellbook", false)
	Hide(ctx)
	local made = Made(ctx, model)
	Show(ctx)
	local rest = Face(made.label)
	check(IsSkinFace(made.label), ctx.label .. "|" .. made.path .. ": with the talents' skin on, a new button in the shared window draws in " .. rest)
	Draws(ctx, made, "talents on", function()
		return rest
	end)
	Clean(ctx)
end

-- Finding 4: turning the skin off puts back Blizzard's font for the state the label shows, a disabled button whose
-- state reads secret and a highlight-locked one included.
local function RestoreShownState(mode)
	local ctx = Open("character", mode)
	local list = Held(ctx, function(row)
		return row.disabled ~= nil and row.highlight ~= nil
	end)
	local disabled, locked = list[1], list[2]
	check(disabled ~= nil and locked ~= nil, ctx.label .. ": needs two skinned buttons with disabled and highlight fonts, found " .. #list)
	if not (disabled and locked) then
		return
	end
	disabled.button:Disable()
	disabled.button._secretButtonState = true
	locked.button:LockHighlight()
	Settle(ctx)
	Switch(ctx, "character", false)
	Shows(ctx, disabled, "disabled with its state secret", disabled.button:GetDisabledFontObject())
	Shows(ctx, locked, "highlight locked", locked.button:GetHighlightFontObject())
	Clean(ctx)
end

-- The two ways a button's skin goes off, its window's switch or the Skins module, and back on.
local OFFS = {
	{ name = "window skin off", run = function(ctx)
		Switch(ctx, ctx.key, false)
	end, back = function(ctx)
		Switch(ctx, ctx.key, true)
	end },
	{ name = "Skins off", run = function(ctx)
		ctx.K.Modules.Disable("Skins")
		Settle(ctx)
	end, back = function(ctx)
		ctx.K.Modules.Enable("Skins")
		Settle(ctx)
	end },
}

local function IsSkinFont(font)
	return font ~= nil and tostring((font:GetFont())):find("KstyleUI", 1, true) ~= nil
end

-- Slot(ctx, entry, what, state, want) checks that the button's font for state is want, a Blizzard font.
local function Slot(ctx, entry, what, state, want)
	local font = entry.button["Get" .. state .. "FontObject"](entry.button)
	check(font == want, ctx.label .. "|" .. entry.path .. "|" .. what .. ": the " .. state:lower() .. " font is " .. tostring(font and font:GetName())
		.. " in " .. (font and Face(font) or "nil") .. ", expected Blizzard's " .. tostring(want and want:GetName()))
end

-- Disables(ctx, entry, what, want) checks the label's face disabled and enabled again.
local function Disables(ctx, entry, what, want)
	for _, step in ipairs({ { "disabled", "Disable" }, { "enabled", "Enable" } }) do
		entry.button[step[2]](entry.button)
		Settle(ctx)
		local expected = want(step[1])
		check(Face(entry.label) == expected, ctx.label .. "|" .. entry.path .. "|" .. what .. " " .. step[1] .. ": the label draws in "
			.. Face(entry.label) .. ", expected " .. expected)
	end
end

-- With the skin on, another addon gives a state a Blizzard font: one the button had, with the pointer away and over it,
-- and one the template left empty (an unselected friends tab's disabled font). The slot keeps the skin's font, so the label keeps
-- one face, and the skin takes the addon's font as Blizzard's: with the skin off the slot holds it and the label draws it.
local function ForeignFontWhileOn(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	check(entry ~= nil, ctx.label .. ": no skinned button with a highlight font")
	if entry then
		local what = "another addon's highlight font, " .. off.name
		local rest = Face(entry.label)
		local away, over = Fonts.Font(ctx.env, "GameFontHighlightLarge"), Fonts.Font(ctx.env, "GameFontDisable")
		entry.button:SetHighlightFontObject(away)
		Settle(ctx)
		check(IsSkinFont(entry.button:GetHighlightFontObject()), ctx.label .. "|" .. entry.path .. "|" .. what .. ": the skin on, the highlight"
			.. " font became " .. Face(entry.button:GetHighlightFontObject()))
		Draws(ctx, entry, what .. ", pointer away", function()
			return rest
		end)
		W.Enter(entry.button)
		entry.button:SetHighlightFontObject(over)
		Settle(ctx)
		check(Face(entry.label) == rest, ctx.label .. "|" .. entry.path .. "|" .. what .. ", set under the pointer: the label draws in "
			.. Face(entry.label) .. ", expected " .. rest)
		W.Leave(entry.button)
		Settle(ctx)
		Draws(ctx, entry, what .. ", pointer over", function()
			return rest
		end)
		off.run(ctx)
		Slot(ctx, entry, what, "Highlight", over)
		Draws(ctx, entry, what .. ", off", function(state)
			return Face(state == "hover" and over or entry.button:GetNormalFontObject())
		end)
		Clean(ctx)
	end
	ctx = Open("friends", mode)
	local tab = Find(ctx, "FriendsTabHeader.TabSystem.<child>", true)
	check(tab ~= nil and IsSkinFace(tab.label), ctx.label .. ": no skinned, enabled FriendsTabHeader.TabSystem.<child>")
	if not (tab and IsSkinFace(tab.label)) then
		return
	end
	local what = "another addon's disabled font in an empty slot, " .. off.name
	local rest, disable = Face(tab.label), Fonts.Font(ctx.env, "GameFontDisable")
	tab.button:SetDisabledFontObject(disable)
	Settle(ctx)
	Disables(ctx, tab, what, function()
		return rest
	end)
	off.run(ctx)
	Slot(ctx, tab, what, "Disabled", disable)
	Disables(ctx, tab, what .. ", off", function(state)
		return Face(state == "disabled" and disable or tab.button:GetNormalFontObject())
	end)
	Clean(ctx)
end

-- With the skin on, another addon copies the skin's normal font into the highlight slot, or keeps it and writes it
-- there once the skin is off. Off, every slot holds its own Blizzard font, the highlight slot Blizzard's highlight
-- font as #1155's game menu cases expect, and the label draws Blizzard's face at rest and under the pointer.
local function CopiedSkinFont(mode, off)
	for _, when in ipairs({ "on", "off" }) do
		local ctx = Open("character", mode)
		local entry = Held(ctx, function(row)
			return row.highlight ~= nil and row.disabled ~= nil
		end)[1]
		check(entry ~= nil, ctx.label .. ": no skinned button with highlight and disabled fonts")
		if not entry then
			return
		end
		local what = "the skin's normal font copied to highlight while " .. when .. ", " .. off.name
		local rest, copied = Face(entry.label), entry.button:GetNormalFontObject()
		if when == "on" then
			entry.button:SetHighlightFontObject(copied)
			Settle(ctx)
			Draws(ctx, entry, what, function()
				return rest
			end)
			off.run(ctx)
		else
			off.run(ctx)
			entry.button:SetHighlightFontObject(copied)
			Settle(ctx)
		end
		local row = entry.row
		Slot(ctx, entry, what, "Normal", Fonts.Font(ctx.env, row.normal))
		Slot(ctx, entry, what, "Highlight", Fonts.Font(ctx.env, row.highlight))
		Slot(ctx, entry, what, "Disabled", Fonts.Font(ctx.env, row.disabled))
		Draws(ctx, entry, what .. ", off", Blizzard(ctx, entry))
		Clean(ctx)
	end
end

-- Another addon copies a tab's skin highlight font into the disabled slot the tab's template leaves empty (an unselected
-- friends tab), with the skin on or once it is off. Off, no skin font is left in the slot: it holds Blizzard's font of
-- the state the copied font stands for, the tab's own highlight font, and the label draws that face disabled.
local function EmptySlotSkinFont(mode, off)
	for _, when in ipairs({ "on", "off" }) do
		local ctx = Open("friends", mode)
		local tab = Find(ctx, "FriendsTabHeader.TabSystem.<child>", true)
		check(tab ~= nil and IsSkinFace(tab.label) and tab.button:GetDisabledFontObject() == nil, ctx.label
			.. ": no skinned, enabled FriendsTabHeader.TabSystem.<child> with an empty disabled slot")
		if not (tab and IsSkinFace(tab.label)) then
			return
		end
		local what = "the skin's highlight font copied to the empty disabled slot while " .. when .. ", " .. off.name
		local row = Fonts.Row(ctx.key, tab.path, tab.label:GetText() or "")
		local rest, copied = Face(tab.label), tab.button:GetHighlightFontObject()
		if when == "on" then
			tab.button:SetDisabledFontObject(copied)
			Settle(ctx)
			Disables(ctx, tab, what, function()
				return rest
			end)
			off.run(ctx)
		else
			off.run(ctx)
			tab.button:SetDisabledFontObject(copied)
			Settle(ctx)
		end
		local highlight = Fonts.Font(ctx.env, row.highlight)
		Slot(ctx, tab, what, "Normal", Fonts.Font(ctx.env, row.normal))
		Slot(ctx, tab, what, "Highlight", highlight)
		Slot(ctx, tab, what, "Disabled", highlight)
		Disables(ctx, tab, what .. ", off", function(state)
			return Face(state == "disabled" and highlight or Fonts.Font(ctx.env, row.normal))
		end)
		Clean(ctx)
	end
end

-- Another addon copies another button's skin normal font, the friends list's Add Friend button's, into the disabled slot
-- a friends tab's template leaves empty, with the skin on or once it is off. Off, the slot holds the Blizzard font the
-- copied font stands for, the other button's normal font, not the tab's own normal font, and each button keeps its own
-- fonts in its other slots.
local function OtherButtonsSkinFontInEmptySlot(mode, off)
	for _, when in ipairs({ "on", "off" }) do
		local ctx = Open("friends", mode)
		local tab = Find(ctx, "FriendsTabHeader.TabSystem.<child>", true)
		local donor = Held(ctx, function(row)
			return row.normal == "GameFontNormal"
		end)[1]
		check(tab ~= nil and donor ~= nil and IsSkinFace(tab.label) and tab.button:GetDisabledFontObject() == nil, ctx.label
			.. ": needs a skinned friends tab with an empty disabled slot and a skinned button whose normal font is GameFontNormal")
		if not (tab and donor and IsSkinFace(tab.label)) then
			return
		end
		local what = "another button's skin normal font copied to the empty disabled slot while " .. when .. ", " .. off.name
		local row = Fonts.Row(ctx.key, tab.path, tab.label:GetText() or "")
		local copied = donor.button:GetNormalFontObject()
		check(IsSkinFont(copied), ctx.label .. "|" .. donor.path .. "|" .. what .. ": the skin on, the donor's normal font is " .. Face(copied))
		if when == "on" then
			tab.button:SetDisabledFontObject(copied)
			Settle(ctx)
			off.run(ctx)
		else
			off.run(ctx)
			tab.button:SetDisabledFontObject(copied)
			Settle(ctx)
		end
		local donorNormal = Fonts.Font(ctx.env, donor.row.normal)
		Slot(ctx, tab, what, "Normal", Fonts.Font(ctx.env, row.normal))
		Slot(ctx, tab, what, "Highlight", Fonts.Font(ctx.env, row.highlight))
		Slot(ctx, tab, what, "Disabled", donorNormal)
		Slot(ctx, donor, what .. ", the donor", "Normal", donorNormal)
		Disables(ctx, tab, what .. ", off", function(state)
			return Face(state == "disabled" and donorNormal or Fonts.Font(ctx.env, row.normal))
		end)
		Clean(ctx)
	end
end

-- Another addon keeps the skin's fonts of a button while the skin is on and writes each back into its own slot once the
-- skin is off. Every slot holds Blizzard's font again and the label draws Blizzard's face.
local function SavedFontsWrittenBack(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil and row.disabled ~= nil
	end)[1]
	check(entry ~= nil, ctx.label .. ": no skinned button with highlight and disabled fonts")
	if not entry then
		return
	end
	local what = "the skin's fonts written back to their slots, " .. off.name
	local saved = {}
	for _, state in ipairs(Fonts.STATES) do
		saved[state.key] = entry.button[state.get](entry.button)
	end
	off.run(ctx)
	for _, state in ipairs(Fonts.STATES) do
		entry.button[state.set](entry.button, saved[state.key])
	end
	Settle(ctx)
	Slot(ctx, entry, what, "Normal", Fonts.Font(ctx.env, entry.row.normal))
	Slot(ctx, entry, what, "Highlight", Fonts.Font(ctx.env, entry.row.highlight))
	Slot(ctx, entry, what, "Disabled", Fonts.Font(ctx.env, entry.row.disabled))
	Draws(ctx, entry, what, Blizzard(ctx, entry))
	Clean(ctx)
end

-- Another addon gives button A's normal state its own font with the skin on, then copies A's skin normal font into
-- button B's highlight slot, with the skin on or once it is off. Off, B's highlight holds B's own Blizzard highlight
-- font, not the font A's normal state holds, and each button keeps its own fonts.
local function OtherButtonsSkinFont(mode, off)
	for _, when in ipairs({ "on", "off" }) do
		local ctx = Open("character", mode)
		local list = Held(ctx, function(row)
			return row.highlight ~= nil
		end)
		local donor, taker = list[1], list[2]
		check(donor ~= nil and taker ~= nil, ctx.label .. ": needs two skinned buttons with highlight fonts, found " .. #list)
		if not (donor and taker) then
			return
		end
		local what = "another button's skin normal font copied to highlight while " .. when .. ", " .. off.name
		local own = Fonts.Font(ctx.env, "GameFontHighlightLarge")
		donor.button:SetNormalFontObject(own)
		Settle(ctx)
		local rest, copied = Face(taker.label), donor.button:GetNormalFontObject()
		check(IsSkinFont(copied), ctx.label .. "|" .. donor.path .. "|" .. what .. ": the skin on, the normal font became " .. Face(copied))
		if when == "on" then
			taker.button:SetHighlightFontObject(copied)
			Settle(ctx)
			Draws(ctx, taker, what, function()
				return rest
			end)
			off.run(ctx)
		else
			off.run(ctx)
			taker.button:SetHighlightFontObject(copied)
			Settle(ctx)
		end
		Slot(ctx, donor, what .. ", the donor", "Normal", own)
		Slot(ctx, donor, what .. ", the donor", "Highlight", Fonts.Font(ctx.env, donor.row.highlight))
		Slot(ctx, taker, what, "Normal", Fonts.Font(ctx.env, taker.row.normal))
		Slot(ctx, taker, what, "Highlight", Fonts.Font(ctx.env, taker.row.highlight))
		Draws(ctx, taker, what .. ", off", Blizzard(ctx, taker))
		Clean(ctx)
	end
end

-- Writes(object, method) -> how many times the object's method was called.
local function Writes(object, method)
	local count = 0
	for _, call in ipairs(object._calls) do
		if call.method == method then
			count = count + 1
		end
	end
	return count
end

-- Replace(ctx, entry) gives the button a new label, as another addon does with SetFontString, in the font and text of
-- the old one, and lets the window open again so the skin reaches it.
-- NewLabel(ctx, button, text, font) -> a label another addon makes on the button, in the Blizzard font named font.
local function NewLabel(ctx, button, text, font)
	local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	label:SetFontObject(Fonts.Font(ctx.env, font or "GameFontNormal"))
	label:SetText(text)
	return label
end

local function Replace(ctx, entry)
	local label = NewLabel(ctx, entry.button, entry.label:GetText(), entry.row.normal)
	entry.button:SetFontString(label)
	Hide(ctx)
	Show(ctx)
	return { button = entry.button, label = label, row = entry.row, path = entry.path }
end

-- Another addon replaces a button's label and keeps the old one shown elsewhere. Off, the old label draws Blizzard's
-- normal face like the new one, not the face the skin gave it, and another window's switch writes nothing to it. The
-- skin back on and a text size change leave it alone, so the next switch-off finds it still Blizzard's.
local function ReplacedLabelKept(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	check(entry ~= nil, ctx.label .. ": no skinned button with a highlight font")
	if not entry then
		return
	end
	local what = "the replaced label kept shown, " .. off.name
	local new = Replace(ctx, entry)
	entry.label:SetParent(ctx.env.UIParent)
	entry.label:Show()
	check(IsSkinFace(new.label), ctx.label .. "|" .. new.path .. "|" .. what .. ": the skin on, the new label draws in " .. Face(new.label))
	off.run(ctx)
	local normal = Fonts.Font(ctx.env, entry.row.normal)
	check(Face(entry.label) == Face(normal) and not IsSkinFont(entry.label:GetFontObject()), ctx.label .. "|" .. entry.path .. "|" .. what
		.. ": the old label shows " .. tostring(entry.label:GetFontObject() and entry.label:GetFontObject():GetName()) .. " in "
		.. Face(entry.label) .. ", Blizzard's normal font is " .. Face(normal))
	Draws(ctx, new, what .. ", the new label", Blizzard(ctx, new))
	local before = Writes(entry.label, "SetFontObject")
	Switch(ctx, "friends", false)
	check(Writes(entry.label, "SetFontObject") == before, ctx.label .. "|" .. entry.path .. "|" .. what .. ": the friends window's switch gave the"
		.. " old label " .. Writes(entry.label, "SetFontObject") - before .. " more fonts")
	off.back(ctx)
	ctx.K.Options.Write("Skins", "text.size", 1.2)
	Settle(ctx)
	check(not IsSkinFace(entry.label), ctx.label .. "|" .. entry.path .. "|" .. what .. ": the skin back on and the text size changed, the old"
		.. " label draws in " .. Face(entry.label))
	off.run(ctx)
	check(Face(entry.label) == Face(normal) and not IsSkinFont(entry.label:GetFontObject()), ctx.label .. "|" .. entry.path .. "|" .. what
		.. ", back on, text size changed and off again: the old label shows " .. tostring(entry.label:GetFontObject()
		and entry.label:GetFontObject():GetName()) .. " in " .. Face(entry.label) .. ", Blizzard's normal font is " .. Face(normal))
	Clean(ctx)
end

-- Another addon's hook on each held label's SetFontObject throws the first time it runs, while the skin gives the
-- fonts back. Each error is reported, every button still gets Blizzard's fonts and the switch-off finishes.
local function LabelHookThrows(mode, off)
	local ctx = Open("character", mode)
	local prompts = 0
	ctx.K.Widgets.ReloadPrompt = function()
		prompts = prompts + 1
	end
	local list = Held(ctx, function(row)
		return row.highlight ~= nil
	end)
	check(#list >= 2, ctx.label .. ": needs two skinned buttons with highlight fonts, found " .. #list)
	local what = "a label hook that throws once, " .. off.name
	local thrown, armed = {}, true
	for _, entry in ipairs(list) do
		thrown[entry] = 0
		ctx.env.hooksecurefunc(entry.label, "SetFontObject", function()
			thrown[entry] = thrown[entry] + 1
			if armed and thrown[entry] == 1 then
				error("another addon's label hook")
			end
		end)
	end
	local ok, err = pcall(off.run, ctx)
	armed = false
	check(ok, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err))
	check(ctx.K.ErrorCount() == #list, ctx.label .. "|" .. what .. ": " .. ctx.K.ErrorCount() .. " errors reported, expected one per label ("
		.. #list .. ")")
	if off.name == "window skin off" then
		check(prompts == 1, ctx.label .. "|" .. what .. ": the switch asked for a reload " .. prompts .. " times, expected once")
	end
	local writes = {}
	for _, entry in ipairs(list) do
		writes[entry] = Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont")
	end
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	for _, entry in ipairs(list) do
		local more = Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont") - writes[entry]
		check(more == 0, ctx.label .. "|" .. entry.path .. "|" .. what .. ": the friends list's switch then wrote " .. more .. " fonts to the label")
		check(thrown[entry] >= 1, ctx.label .. "|" .. entry.path .. "|" .. what .. ": the switch-off gave the label no font")
		Slot(ctx, entry, what, "Normal", Fonts.Font(ctx.env, entry.row.normal))
		Slot(ctx, entry, what, "Highlight", Fonts.Font(ctx.env, entry.row.highlight))
		Draws(ctx, entry, what, Blizzard(ctx, entry))
	end
end

-- Another addon hooks a character sheet button's label with a SetFontObject hook that throws the first time it runs,
-- then replaces the label and keeps the old one shown. The skin gives the old label Blizzard's font when the window
-- opens again; the hook's error is reported and the old label keeps that font. Switching the skin off writes nothing
-- more to the old label and still gives the button's new label Blizzard's font.
local function RetiredLabelHookThrows(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local raised = false
	ctx.env.hooksecurefunc(entry.label, "SetFontObject", function()
		if not raised then
			raised = true
			error("another addon's label hook")
		end
	end)
	local new = Replace(ctx, entry)
	entry.label:SetParent(ctx.env.UIParent)
	entry.label:Show()
	local what = "a raising hook on the replaced label, " .. off.name
	local normal = Fonts.Font(ctx.env, entry.row.normal)
	check(raised and ctx.K.ErrorCount() == 1, ctx.label .. "|" .. what .. ": the hook raised " .. tostring(raised) .. ", " .. ctx.K.ErrorCount()
		.. " errors reported, expected 1")
	check(entry.label:GetFontObject() == normal and Face(entry.label) == Face(normal), ctx.label .. "|" .. what .. ": the replaced label shows "
		.. tostring(entry.label:GetFontObject() and entry.label:GetFontObject():GetName()) .. " in " .. Face(entry.label) .. ", expected Blizzard's "
		.. normal:GetName())
	local before = Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont")
	local ok, err = pcall(off.run, ctx)
	check(ok, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err))
	check(Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont") == before, ctx.label .. "|" .. what .. ": the switch-off wrote "
		.. Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont") - before .. " fonts to the replaced label")
	Draws(ctx, new, what .. ", the new label", Blizzard(ctx, new))
end

-- The friends list's skin goes off, then another addon's hook on each held label's SetFont and SetFontObject throws the
-- first time it runs while the skin comes back on. Every button takes the skin's face again and keeps it under the
-- pointer, and the switch-on finishes.
local function LabelHookThrowsOnReturn(mode, off)
	local ctx = Open("friends", mode)
	local list = Held(ctx, function(row)
		return row.highlight ~= nil
	end)
	check(#list >= 2, ctx.label .. ": needs two skinned buttons with highlight fonts, found " .. #list)
	local rests = {}
	for _, entry in ipairs(list) do
		rests[entry] = Face(entry.label)
	end
	off.run(ctx)
	local what = "a label hook that throws once as the skin comes back, " .. off.name
	local thrown, armed = {}, true
	for _, entry in ipairs(list) do
		thrown[entry] = 0
		for _, method in ipairs({ "SetFont", "SetFontObject" }) do
			ctx.env.hooksecurefunc(entry.label, method, function()
				thrown[entry] = thrown[entry] + 1
				if armed and thrown[entry] == 1 then
					error("another addon's label hook")
				end
			end)
		end
	end
	local ok, err = pcall(off.back, ctx)
	armed = false
	check(ok, ctx.label .. "|" .. what .. ": the switch-on raised " .. tostring(err))
	Show(ctx)
	for _, entry in ipairs(list) do
		check(thrown[entry] >= 1, ctx.label .. "|" .. entry.path .. "|" .. what .. ": the switch-on gave the label no face")
		Draws(ctx, entry, what, function()
			return rests[entry]
		end)
	end
end

-- Another addon gives the Track button a new label while the quest log's skin is off. With the skin back on, the new
-- label takes the skin's face and keeps it under the pointer, the normal slot holds the skin's font, and the old label
-- takes no font.
local function NewLabelWhileOff(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local button = Find(ctx, TRACK).button
	local old = button:GetFontString()
	local what = "a new label while the quest log is off"
	Switch(ctx, "questLog", false)
	local new = NewLabel(ctx, button, "Replacement")
	button:SetFontString(new)
	local before = Writes(old, "SetFont") + Writes(old, "SetFontObject")
	Switch(ctx, "questLog", true)
	local rest = Face(new)
	check(IsSkinFace(new), ctx.label .. "|" .. TRACK .. "|" .. what .. ", back on: the label draws in " .. rest)
	Draws(ctx, { button = button, label = new, path = TRACK }, what .. ", back on", function()
		return rest
	end)
	check(IsSkinFont(button:GetNormalFontObject()), ctx.label .. "|" .. TRACK .. "|" .. what .. ", back on: the normal font is "
		.. tostring(button:GetNormalFontObject():GetName()))
	check(Writes(old, "SetFont") + Writes(old, "SetFontObject") == before, ctx.label .. "|" .. TRACK .. "|" .. what .. ", back on: the old label"
		.. " took " .. Writes(old, "SetFont") + Writes(old, "SetFontObject") - before .. " fonts")
	Clean(ctx)
end

-- Another addon replaces a character sheet button's swept label and the window opens again; the skin goes off, and the
-- addon gives the button its first label back. With the skin back on, that label takes the skin's face in its own
-- sweep's size and keeps it under the pointer and after the window opens again, and the highlight slot holds the
-- skin's font.
local function EarlierLabelBackWhileOff(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	Replace(ctx, entry)
	off.run(ctx)
	entry.button:SetFontString(entry.label)
	off.back(ctx)
	local what = "the first label back while off, " .. off.name .. ", back on"
	for _, step in ipairs({ "", ", reopened" }) do
		if step ~= "" then
			Hide(ctx)
			Show(ctx)
		end
		local rest = Face(entry.label)
		check(IsSkinFace(entry.label), ctx.label .. "|" .. entry.path .. "|" .. what .. step .. ": the label draws in " .. rest)
		Draws(ctx, entry, what .. step, function()
			return rest
		end)
	end
	check(IsSkinFont(entry.button:GetHighlightFontObject()), ctx.label .. "|" .. entry.path .. "|" .. what .. ", reopened: the highlight slot holds "
		.. tostring(entry.button:GetHighlightFontObject():GetName()))
	Clean(ctx)
end

-- Another addon's hook on the Track label switches the friends list's skin off while the quest log's skin gives that
-- label back. The label is given back once.
local function GiveBackReentered(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local entry = Find(ctx, TRACK)
	local normal = Fonts.Font(ctx.env, "GameFontNormal")
	local gaveBack = 0
	ctx.env.hooksecurefunc(entry.label, "SetFontObject", function(_, font)
		if font == normal then
			gaveBack = gaveBack + 1
			if gaveBack == 1 then
				ctx.K.Options.Write("Skins", "friends.enabled", false)
			end
		end
	end)
	Switch(ctx, "questLog", false)
	check(gaveBack == 1, ctx.label .. "|" .. TRACK .. ": a switch inside the give-back gave the label Blizzard's font " .. gaveBack .. " times")
	Slot(ctx, entry, "a switch inside the give-back", "Normal", normal)
	Clean(ctx)
end

-- MapButton(ctx) -> a button another addon adds to the world map, with Blizzard's state fonts, after the window opens
-- again so the map's skin dresses it.
local function MapButton(ctx)
	local button = ctx.env.CreateFrame("Button", nil, ctx.env.WorldMapFrame)
	button:SetFontString(NewLabel(ctx, button, "Map action"))
	button:SetNormalFontObject(Fonts.Font(ctx.env, "GameFontHighlightLarge"))
	button:SetHighlightFontObject(Fonts.Font(ctx.env, "GameFontHighlight"))
	Hide(ctx)
	Show(ctx)
	check(IsSkinFont(button:GetNormalFontObject()), ctx.label .. ": the map's own button took no skin font")
	return button
end

-- Another addon replaces the Track label and moves the old label onto a button of the world map. Switching the quest
-- log's skin off leaves that label, now the map's, in the skin's face.
local function LabelMovedToAnotherWindow(mode)
	local ctx = Open("worldmap", mode)
	local from = Find(ctx, TRACK).button
	local moved = from:GetFontString()
	local target = MapButton(ctx)
	from:SetFontString(NewLabel(ctx, from, "New quest action"))
	Hide(ctx)
	Show(ctx)
	moved:SetParent(target)
	target:SetFontString(moved)
	Hide(ctx)
	Show(ctx)
	local before = Writes(moved, "SetFontObject")
	Switch(ctx, "questLog", false)
	local what = "the old Track label moved onto a map button, the quest log off"
	check(Writes(moved, "SetFontObject") == before, ctx.label .. "|" .. what .. ": the quest log's give-back wrote " .. Writes(moved, "SetFontObject")
		- before .. " fonts to the map's label")
	check(IsSkinFace(moved), ctx.label .. "|" .. what .. ": the map's label draws in " .. Face(moved))
	local rest = Face(moved)
	Draws(ctx, { button = target, label = moved, path = "WorldMapFrame.<map button>" }, what, function()
		return rest
	end)
	Clean(ctx)
end

-- The world map's skin is off, then another addon moves the quest log's replaced Track label onto a map button and
-- gives it the map button's stock font. Switching the quest log's skin off writes nothing to that label: the map button
-- shows it now.
local function LabelMovedToAnOffWindow(mode)
	local ctx = Open("worldmap", mode)
	local from = Find(ctx, TRACK).button
	local moved = from:GetFontString()
	local target = MapButton(ctx)
	from:SetFontString(NewLabel(ctx, from, "New quest action"))
	Hide(ctx)
	Show(ctx)
	Switch(ctx, "worldMap", false)
	local stock = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	moved:SetParent(target)
	target:SetFontString(moved)
	moved:SetFontObject(stock)
	local before = Writes(moved, "SetFontObject") + Writes(moved, "SetFont")
	Switch(ctx, "questLog", false)
	local what = "the old Track label moved onto a map button while the map is off, the quest log off"
	check(Writes(moved, "SetFontObject") + Writes(moved, "SetFont") == before, ctx.label .. "|" .. what .. ": the quest log's give-back wrote "
		.. Writes(moved, "SetFontObject") + Writes(moved, "SetFont") - before .. " fonts to the map's label")
	check(moved:GetFontObject() == stock, ctx.label .. "|" .. what .. ": the map's label shows " .. tostring(moved:GetFontObject()
		and moved:GetFontObject():GetName()) .. ", expected the map button's " .. stock:GetName())
	Clean(ctx)
end

-- Another addon's hook on the Equip button's GetNormalFontObject raises once while the character sheet's skin goes off.
-- The error is reported and every other button is given back; the next switch of another window gives Equip back.
local function GetterHookThrowsOnGiveBack(mode)
	local ctx = Open("character", mode)
	local list = Held(ctx, function(row)
		return row.highlight ~= nil
	end)
	check(#list >= 2, ctx.label .. ": needs two skinned buttons with highlight fonts, found " .. #list)
	local equip = list[1]
	local armed, raised = true, false
	ctx.env.hooksecurefunc(equip.button, "GetNormalFontObject", function()
		if armed and not raised then
			raised = true
			error("another addon's font query hook")
		end
	end)
	local what = "a font getter hook that raises once during the give-back"
	local ok, err = pcall(Switch, ctx, "character", false)
	armed = false
	check(ok, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err))
	check(raised and ctx.K.ErrorCount() == 1, ctx.label .. "|" .. what .. ": the hook raised " .. tostring(raised) .. ", " .. ctx.K.ErrorCount()
		.. " errors reported, expected 1")
	for i = 2, #list do
		Slot(ctx, list[i], what, "Normal", Fonts.Font(ctx.env, list[i].row.normal))
	end
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	Slot(ctx, equip, what .. ", then the friends list's switch off and on", "Normal", Fonts.Font(ctx.env, equip.row.normal))
	Slot(ctx, equip, what .. ", then the friends list's switch off and on", "Highlight", Fonts.Font(ctx.env, equip.row.highlight))
	Draws(ctx, equip, what .. ", then the friends list's switch off and on", Blizzard(ctx, equip))
end

-- Another addon replaces a character sheet button's label and moves the old label onto a button of its own on
-- UIParent, a button with state fonts in no skinned window, in that button's font. A text size change writes nothing
-- to it; with the skin off it keeps its button's font, and a font the addon gives it later stays.
local function LabelMovedToForeignButton(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	Replace(ctx, entry)
	local foreign = ctx.env.CreateFrame("Button", nil, ctx.env.UIParent)
	local own = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	foreign:SetNormalFontObject(own)
	foreign:SetHighlightFontObject(Fonts.Font(ctx.env, "GameFontHighlight"))
	entry.label:SetParent(foreign)
	foreign:SetFontString(entry.label)
	entry.label:SetFontObject(own)
	local what = "the old label on another addon's button outside the skinned windows, " .. off.name
	local before = Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont")
	ctx.K.Options.Write("Skins", "text.size", 1.2)
	Settle(ctx)
	check(Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont") == before, ctx.label .. "|" .. what .. ": a text size change wrote "
		.. Writes(entry.label, "SetFontObject") + Writes(entry.label, "SetFont") - before .. " fonts to it")
	off.run(ctx)
	entry.label:SetFontObject(own)
	check(Face(entry.label) == Face(own), ctx.label .. "|" .. what .. ": the addon gave it " .. own:GetName() .. " and it draws in " .. Face(entry.label))
	Clean(ctx)
end

-- Another addon's hook on the Track label switches the quest log's skin back on while the quest log's skin gives that
-- label back. When the skin goes off again, by its switch or the Skins module, the button gets Blizzard's fonts.
local function OnAgainInsideGiveBack(mode)
	for _, second in ipairs({ "quest log switch", "Skins" }) do
		local ctx = Open("worldmap", mode, { windowMetrics = false })
		local entry = Find(ctx, TRACK)
		local normal = Fonts.Font(ctx.env, "GameFontNormal")
		local fired, prompts = false, 0
		ctx.K.Widgets.ReloadPrompt = function()
			prompts = prompts + 1
		end
		ctx.env.hooksecurefunc(entry.label, "SetFontObject", function(_, font)
			if font == normal and not fired then
				fired = true
				ctx.K.Options.Write("Skins", "questLog.enabled", true)
			end
		end)
		Switch(ctx, "questLog", false)
		check(prompts == 0, ctx.label .. ": the quest log ended on, and the switch still asked for a reload " .. prompts .. " times")
		check(fired and IsSkinFont(entry.button:GetNormalFontObject()), ctx.label .. ": the hook switched the quest log on inside its give-back,"
			.. " and the button is dressed again: " .. tostring(fired) .. ", " .. tostring(entry.button:GetNormalFontObject():GetName()))
		if second == "Skins" then
			ctx.K.Modules.Disable("Skins")
			Settle(ctx)
		else
			Switch(ctx, "questLog", false)
		end
		local what = "the quest log switched on inside its own give-back, then " .. second .. " off"
		Slot(ctx, entry, what, "Normal", normal)
		check(not IsSkinFace(entry.label), ctx.label .. "|" .. TRACK .. "|" .. what .. ": the label draws in " .. Face(entry.label))
		Clean(ctx)
	end
end

-- Another addon's hook on a held button's SetNormalFontObject switches the window's skin back on when the skin gives
-- that slot back, before the rest of the give-back runs: the quest log's Track button, the character sheet's Equip
-- button, whose skin has no switch handler of its own, and the ready check's Ready button, whose label the skin styles
-- directly, with no sweep hook to repaint it. The button ends dressed: its normal font the skin's, and its label in
-- one face at rest and under the pointer.
local function OnAgainInsideSlotWrite(mode)
	for _, case in ipairs({ { key = "worldmap", skin = "questLog", path = TRACK }, { key = "character", skin = "character" },
		{ key = "readycheck", skin = "readyCheck", path = "ReadyCheckListenerFrame.YesButton" } }) do
		local ctx = Open(case.key, mode, { windowMetrics = false })
		local entry = case.path and Find(ctx, case.path) or Held(ctx, function(row)
			return row.highlight ~= nil
		end)[1]
		local normal = entry.button:GetNormalFontObject() and Fonts.Font(ctx.env, case.path and "GameFontNormal" or entry.row.normal)
		local fired = false
		ctx.env.hooksecurefunc(entry.button, "SetNormalFontObject", function(_, font)
			if font == normal and not fired then
				fired = true
				ctx.K.Options.Write("Skins", case.skin .. ".enabled", true)
			end
		end)
		Switch(ctx, case.skin, false)
		local what = case.skin .. " switched on inside its normal slot's give-back"
		check(fired, ctx.label .. "|" .. what .. ": the hook never ran")
		check(IsSkinFont(entry.button:GetNormalFontObject()), ctx.label .. "|" .. entry.path .. "|" .. what .. ": the normal font is "
			.. tostring(entry.button:GetNormalFontObject():GetName()))
		local rest = Face(entry.label)
		check(IsSkinFace(entry.label), ctx.label .. "|" .. entry.path .. "|" .. what .. ": the label draws in " .. rest)
		Draws(ctx, entry, what, function()
			return rest
		end)
		Clean(ctx)
	end
end

-- A new character sheet button with only a normal font, and another addon's hook on its SetNormalFontObject that
-- switches the character sheet's skin back on when the skin gives that slot back. The skin going off again later
-- still gives the button Blizzard's font: a button whose window came back on inside its give-back is not marked given
-- back.
local function OnAgainInsideOnlySlotWrite(mode)
	local ctx = Open("character", mode, { windowMetrics = false })
	local button = ctx.env.CreateFrame("Button", nil, ctx.env.CharacterFrame)
	button:SetFontString(NewLabel(ctx, button, "Only a normal font"))
	local normal = Fonts.Font(ctx.env, "GameFontNormal")
	button:SetNormalFontObject(normal)
	Hide(ctx)
	Show(ctx)
	check(IsSkinFont(button:GetNormalFontObject()), ctx.label .. ": the new button took no skin font")
	local fired = false
	ctx.env.hooksecurefunc(button, "SetNormalFontObject", function(_, font)
		if font == normal and not fired then
			fired = true
			ctx.K.Options.Write("Skins", "character.enabled", true)
		end
	end)
	Switch(ctx, "character", false)
	check(fired, ctx.label .. ": the hook never ran")
	Switch(ctx, "character", false)
	check(button:GetNormalFontObject() == normal and not IsSkinFace(button:GetFontString()), ctx.label .. ": switched on inside its only slot's"
		.. " give-back, then off again: the normal font is " .. tostring(button:GetNormalFontObject():GetName()) .. " and the label draws in "
		.. Face(button:GetFontString()))
	Clean(ctx)
end

-- Another addon gives a character sheet button a new label and moves the old one to UIParent, and the old label's
-- GetParent hook raises the first one or two times the skin asks, from the switch-off on. Each later sync, another
-- window's switch, asks again, so once the hook stops raising the old label has Blizzard's font as well as the new one.
local function HandoffGetterRaisesOnce(mode)
	for _, times in ipairs({ 1, 2 }) do
		local ctx = Open("character", mode)
		local entry = Held(ctx, function(row)
			return row.highlight ~= nil
		end)[1]
		local new = NewLabel(ctx, entry.button, entry.label:GetText(), entry.row.normal)
		entry.button:SetFontString(new)
		entry.label:SetParent(ctx.env.UIParent)
		entry.label:Show()
		local raised = 0
		ctx.env.hooksecurefunc(entry.label, "GetParent", function()
			if raised < times then
				raised = raised + 1
				error("another addon's GetParent hook")
			end
		end)
		local what = "a GetParent hook on the old label that raises " .. times .. " times as the hold moves"
		local ok, err = pcall(Switch, ctx, "character", false)
		check(ok and raised >= 1, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err) .. ", hook raised " .. raised .. " times")
		Switch(ctx, "friends", false)
		Switch(ctx, "friends", true)
		check(raised == times, ctx.label .. "|" .. what .. ": the hook raised " .. raised .. " times by the next two syncs")
		local normal = Fonts.Font(ctx.env, entry.row.normal)
		check(Face(entry.label) == Face(normal) and not IsSkinFace(entry.label), ctx.label .. "|" .. what .. ", then the next sync: the old label draws in "
			.. Face(entry.label) .. ", Blizzard's normal font is " .. Face(normal))
		Draws(ctx, { button = entry.button, label = new, path = entry.path }, what .. ", the new label", Blizzard(ctx, entry))
	end
end

-- The same, with a GetParent hook on the old label that raises every time, and the window opened again while the skin
-- is on, so the new label takes the skin's face: the skin cannot tell whether the old label is still the button's, so
-- it leaves it alone, and the button's slots and its new label still get Blizzard's fonts.
local function HandoffGetterAlwaysRaises(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local new = NewLabel(ctx, entry.button, entry.label:GetText(), entry.row.normal)
	entry.button:SetFontString(new)
	entry.label:SetParent(ctx.env.UIParent)
	entry.label:Show()
	local armed = true
	ctx.env.hooksecurefunc(entry.label, "GetParent", function()
		if armed then
			error("another addon's GetParent hook")
		end
	end)
	Hide(ctx)
	Show(ctx)
	check(IsSkinFace(new), ctx.label .. ": the window opened again with the skin on; the new label draws in " .. Face(new))
	local what = "a GetParent hook on the old label that always raises as the hold moves"
	local ok, err = pcall(Switch, ctx, "character", false)
	check(ok, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err))
	local before = Writes(new, "SetFontObject") + Writes(new, "SetFont")
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	armed = false
	check(Writes(new, "SetFontObject") + Writes(new, "SetFont") == before, ctx.label .. "|" .. what .. ": two more syncs tried the old label again and"
		.. " wrote " .. Writes(new, "SetFontObject") + Writes(new, "SetFont") - before .. " fonts to the new label, which already drew Blizzard's")
	local moved = { button = entry.button, label = new, path = entry.path }
	Slot(ctx, moved, what, "Normal", Fonts.Font(ctx.env, entry.row.normal))
	Slot(ctx, moved, what, "Highlight", Fonts.Font(ctx.env, entry.row.highlight))
	Draws(ctx, moved, what .. ", the new label", Blizzard(ctx, entry))
	armed = true
	local own = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	new:SetFontObject(own)
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	armed = false
	check(new:GetFontObject() == own and Face(new) == Face(own), ctx.label .. "|" .. what .. ": another addon gave the new label " .. own:GetName()
		.. " after its give-back, and a sync that tried the old label again left it " .. tostring(new:GetFontObject():GetName()) .. " in " .. Face(new))
end

-- With the world map's skin off, another addon's hook on the Track button's SetNormalFontObject, as the quest log's
-- skin gives that slot back, replaces the Track label with one in a font of its own and moves the old one onto a map
-- button in that button's own font. The give-back writes nothing to the label the map button now shows, and in the
-- same switch gives the Track button's new label Blizzard's font.
local function SlotHookMovesLabel(mode)
	local ctx = Open("worldmap", mode)
	local track = Find(ctx, TRACK)
	local target = MapButton(ctx)
	Switch(ctx, "worldMap", false)
	local trackFont = Fonts.Font(ctx.env, "GameFontNormal")
	local stock = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	local old, new, given = track.label, nil, 0
	ctx.env.hooksecurefunc(old, "SetFontObject", function(_, font)
		if font == trackFont and new then
			given = given + 1
		end
	end)
	ctx.env.hooksecurefunc(track.button, "SetNormalFontObject", function(_, font)
		if font == trackFont and not new then
			new = NewLabel(ctx, track.button, "New quest action", "GameFontHighlightLarge")
			track.button:SetFontString(new)
			old:SetParent(target)
			target:SetFontString(old)
			old:SetFontObject(stock)
		end
	end)
	Switch(ctx, "questLog", false)
	local what = "a slot hook that moved the Track label onto an off map button during the give-back"
	check(new ~= nil, ctx.label .. "|" .. what .. ": the hook never ran")
	check(given == 0 and old:GetFontObject() == stock, ctx.label .. "|" .. what .. ": the give-back wrote Track's font to the map's label " .. given
		.. " times; it shows " .. tostring(old:GetFontObject() and old:GetFontObject():GetName()))
	if new then
		check(new:GetFontObject() == trackFont and not IsSkinFace(new), ctx.label .. "|" .. what .. ": the new Track label shows "
			.. tostring(new:GetFontObject() and new:GetFontObject():GetName()) .. " in " .. Face(new))
	end
end

-- With the world map's skin off, another addon replaces the Track label and moves the old one to UIParent while the
-- quest log's skin is on. As the quest log's skin goes off and gives the old label back, the old label's SetFontObject
-- hook moves the new label onto an off map button in that button's font and gives Track a third label. The give-back
-- writes nothing to the label the map button now shows.
local function OldLabelHookMovesLabel(mode)
	local ctx = Open("worldmap", mode)
	local track = Find(ctx, TRACK)
	local target = MapButton(ctx)
	Switch(ctx, "worldMap", false)
	local trackFont = Fonts.Font(ctx.env, "GameFontNormal")
	local stock = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	local old = track.label
	local new = NewLabel(ctx, track.button, "New quest action")
	track.button:SetFontString(new)
	old:SetParent(ctx.env.UIParent)
	local moved, given = false, 0
	ctx.env.hooksecurefunc(new, "SetFontObject", function(_, font)
		if moved and font == trackFont then
			given = given + 1
		end
	end)
	ctx.env.hooksecurefunc(old, "SetFontObject", function()
		if not moved then
			moved = true
			new:SetParent(target)
			target:SetFontString(new)
			new:SetFontObject(stock)
			track.button:SetFontString(NewLabel(ctx, track.button, "Third quest action"))
		end
	end)
	Switch(ctx, "questLog", false)
	local what = "the old Track label's setter hook moved the new label onto an off map button"
	check(moved, ctx.label .. "|" .. what .. ": the hook never ran")
	check(given == 0 and new:GetFontObject() == stock, ctx.label .. "|" .. what .. ": the give-back wrote Track's font to the map's label " .. given
		.. " times; it shows " .. tostring(new:GetFontObject() and new:GetFontObject():GetName()))
	check(not IsSkinFace(old), ctx.label .. "|" .. what .. ": the old label draws in " .. Face(old))
end

-- With the world map's skin off, another addon replaces the Track label and moves the old one to UIParent while the
-- quest log's skin is on. As the quest log's skin goes off and reads the old label's font to give it back, the old
-- label's GetFontObject hook moves it onto an off map button in that button's font. The give-back writes nothing to
-- it: the label the map button shows keeps the map's font.
local function OldLabelGetterHookMovesIt(mode)
	local ctx = Open("worldmap", mode)
	local track = Find(ctx, TRACK)
	local target = MapButton(ctx)
	Switch(ctx, "worldMap", false)
	local trackFont = Fonts.Font(ctx.env, "GameFontNormal")
	local stock = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	local old = track.label
	track.button:SetFontString(NewLabel(ctx, track.button, "New quest action"))
	old:SetParent(ctx.env.UIParent)
	local armed, moved, given = false, false, 0
	ctx.env.hooksecurefunc(old, "GetFontObject", function()
		if armed and not moved then
			moved = true
			old:SetParent(target)
			target:SetFontString(old)
			old:SetFontObject(stock)
		end
	end)
	ctx.env.hooksecurefunc(old, "SetFontObject", function(_, font)
		if moved and font == trackFont then
			given = given + 1
		end
	end)
	armed = true
	Switch(ctx, "questLog", false)
	armed = false
	local what = "the old Track label's GetFontObject hook moved it onto an off map button as the give-back read its font"
	check(moved, ctx.label .. "|" .. what .. ": the hook never ran")
	check(given == 0 and old:GetFontObject() == stock, ctx.label .. "|" .. what .. ": the give-back wrote Track's font to the map's label " .. given
		.. " times; it shows " .. tostring(old:GetFontObject() and old:GetFontObject():GetName()))
end

-- Another addon replaces a character sheet button's label and moves the old one to UIParent. As the skin goes off and
-- reads the old label's font, or its parent, to give it back, the old label's hook on that getter switches the friends
-- list off, and that sync gives the old label back first. The old label takes Blizzard's font once.
local function OldLabelSettleReentered(mode)
	for _, getter in ipairs({ "GetFontObject", "GetParent" }) do
		local ctx = Open("character", mode)
		local entry = Held(ctx, function(row)
			return row.highlight ~= nil
		end)[1]
		local old = entry.label
		entry.button:SetFontString(NewLabel(ctx, entry.button, old:GetText(), entry.row.normal))
		old:SetParent(ctx.env.UIParent)
		old:Show()
		local armed, fired = false, false
		ctx.env.hooksecurefunc(old, getter, function()
			if armed and not fired then
				fired = true
				Switch(ctx, "friends", false)
			end
		end)
		local before = Writes(old, "SetFontObject")
		armed = true
		Switch(ctx, "character", false)
		armed = false
		local what = "the old label's " .. getter .. " hook switched the friends list off during its give-back"
		local normal = Fonts.Font(ctx.env, entry.row.normal)
		check(fired, ctx.label .. "|" .. what .. ": the hook never ran")
		check(Writes(old, "SetFontObject") - before == 1 and Face(old) == Face(normal), ctx.label .. "|" .. what .. ": the old label took "
			.. Writes(old, "SetFontObject") - before .. " fonts and draws in " .. Face(old) .. ", Blizzard's normal font is " .. Face(normal))
		Clean(ctx)
	end
end

-- With the world map's skin off and the quest log's on, another addon replaces the Track label and moves the old one to
-- UIParent. When the quest log opens again, the skin paints the new label and then gives the old one Blizzard's font,
-- and the old label's SetFontObject hook moves the new label onto an off map button in that button's font. The map's
-- label keeps that font, and the old label draws Blizzard's.
local function OldLabelHookMovesLabelWhileOn(mode)
	local ctx = Open("worldmap", mode)
	local track = Find(ctx, TRACK)
	local target = MapButton(ctx)
	Switch(ctx, "worldMap", false)
	local stock = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	local old = track.label
	local new = NewLabel(ctx, track.button, "New quest action")
	track.button:SetFontString(new)
	old:SetParent(ctx.env.UIParent)
	local moved = false
	ctx.env.hooksecurefunc(old, "SetFontObject", function()
		if not moved then
			moved = true
			new:SetParent(target)
			target:SetFontString(new)
			new:SetFontObject(stock)
			track.button:SetFontString(NewLabel(ctx, track.button, "Third quest action"))
		end
	end)
	Hide(ctx)
	Show(ctx)
	local what = "the quest log on, the old Track label's setter hook moved the new label onto an off map button"
	check(moved, ctx.label .. "|" .. what .. ": the hook never ran")
	check(new:GetFontObject() == stock and not IsSkinFace(new), ctx.label .. "|" .. what .. ": the map's label shows "
		.. tostring(new:GetFontObject() and new:GetFontObject():GetName()) .. " in " .. Face(new))
	local normal = Fonts.Font(ctx.env, "GameFontNormal")
	check(Face(old) == Face(normal) and not IsSkinFace(old), ctx.label .. "|" .. what .. ": the old label draws in " .. Face(old)
		.. ", Blizzard's normal font is " .. Face(normal))
	check(IsSkinFace(track.button:GetNormalFontObject()), ctx.label .. "|" .. what .. ": Track's normal font draws in "
		.. Face(track.button:GetNormalFontObject()) .. ", not the skin's face it painted the new label in")
end

-- With the world map's skin off, another addon's hook on the Track button's GetFontString, the first time the quest
-- log's skin asks as it goes off, moves the label it returned onto an off map button in that button's font, or to
-- UIParent, and gives Track a new label. The give-back writes nothing to the moved label; the next sync gives a label
-- moved to UIParent Blizzard's font, and the new label Track's.
local function LabelGetterHookMovesLabel(mode)
	for _, place in ipairs({ "map", "UIParent" }) do
		local ctx = Open("worldmap", mode)
		local track = Find(ctx, TRACK)
		local target = MapButton(ctx)
		Switch(ctx, "worldMap", false)
		local trackFont = Fonts.Font(ctx.env, "GameFontNormal")
		local stock = Fonts.Font(ctx.env, "GameFontHighlightLarge")
		local armed, new, given = true, nil, 0
		ctx.env.hooksecurefunc(track.label, "SetFontObject", function(_, font)
			if new and font == trackFont then
				given = given + 1
			end
		end)
		ctx.env.hooksecurefunc(track.button, "GetFontString", function()
			if armed and not new then
				new = NewLabel(ctx, track.button, "New quest action", "GameFontHighlightLarge")
				if place == "map" then
					track.label:SetParent(target)
					target:SetFontString(track.label)
					track.label:SetFontObject(stock)
				else
					track.label:SetParent(ctx.env.UIParent)
				end
				track.button:SetFontString(new)
			end
		end)
		Switch(ctx, "questLog", false)
		armed = false
		local what = "a GetFontString hook on Track moved its label to " .. place .. " as the give-back read it"
		check(new ~= nil, ctx.label .. "|" .. what .. ": the hook never ran")
		check(given == 0, ctx.label .. "|" .. what .. ": the give-back wrote Track's font to the moved label " .. given .. " times")
		if place == "map" then
			check(track.label:GetFontObject() == stock, ctx.label .. "|" .. what .. ": the map's label shows "
				.. tostring(track.label:GetFontObject():GetName()))
		end
		Switch(ctx, "friends", false)
		Switch(ctx, "friends", true)
		if place == "UIParent" then
			check(not IsSkinFace(track.label), ctx.label .. "|" .. what .. ", then the next sync: the moved label draws in " .. Face(track.label))
		end
		if new then
			check(new:GetFontObject() == trackFont and not IsSkinFace(new), ctx.label .. "|" .. what .. ", then the next sync: the new Track label shows "
				.. tostring(new:GetFontObject():GetName()) .. " in " .. Face(new))
		end
	end
end

-- With the world map's skin off, another addon replaces the Track label in a font of its own and moves the old one to
-- UIParent while the quest log's skin is on. As the quest log's skin goes off and writes Track's font to the new label,
-- the new label's SetFontObject hook puts the old label back on Track. The next sync gives the old label Track's font.
local function LabelSetterHookPutsOldBack(mode)
	local ctx = Open("worldmap", mode)
	local track = Find(ctx, TRACK)
	Switch(ctx, "worldMap", false)
	local old = track.label
	local new = NewLabel(ctx, track.button, "New quest action", "GameFontHighlightLarge")
	track.button:SetFontString(new)
	old:SetParent(ctx.env.UIParent)
	local back = false
	ctx.env.hooksecurefunc(new, "SetFontObject", function()
		if not back then
			back = true
			old:SetParent(track.button)
			track.button:SetFontString(old)
		end
	end)
	Switch(ctx, "questLog", false)
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	local what = "the new Track label's setter hook put the old label back on Track during the give-back"
	check(back, ctx.label .. "|" .. what .. ": the hook never ran")
	check(old:GetFontObject() == Fonts.Font(ctx.env, "GameFontNormal") and not IsSkinFace(old), ctx.label .. "|" .. what .. ", then the next sync:"
		.. " the old label shows " .. tostring(old:GetFontObject():GetName()) .. " in " .. Face(old))
end

-- Another addon replaces a character sheet button's label twice while the skin is on, moving each old label to
-- UIParent, and each old label's GetParent hook raises while the window opens again, so both wait. As the skin goes
-- off, each raises once more. A raise on one old label leaves the other's turn: by the next sync both draw Blizzard's
-- face.
local function OldLabelsSettleApart(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local left, raised, olds = {}, {}, { entry.label }
	local function Arm(label)
		left[label], raised[label] = math.huge, 0
		ctx.env.hooksecurefunc(label, "GetParent", function()
			if left[label] > 0 then
				left[label], raised[label] = left[label] - 1, raised[label] + 1
				error("another addon's GetParent hook")
			end
		end)
	end
	for i = 1, 2 do
		local old = olds[i]
		local new = NewLabel(ctx, entry.button, entry.label:GetText(), entry.row.normal)
		entry.button:SetFontString(new)
		old:SetParent(ctx.env.UIParent)
		old:Show()
		Arm(old)
		Hide(ctx)
		Show(ctx)
		olds[i + 1] = new
	end
	for i = 1, 2 do
		left[olds[i]], raised[olds[i]] = 1, 0
	end
	Switch(ctx, "character", false)
	Switch(ctx, "friends", false)
	local what = "two old labels whose GetParent hooks each raise once as the skin goes off"
	local normal = Fonts.Font(ctx.env, entry.row.normal)
	for i = 1, 2 do
		local old = olds[i]
		check(raised[old] == 1, ctx.label .. "|" .. what .. ": old label " .. i .. "'s hook raised " .. raised[old] .. " times")
		check(Face(old) == Face(normal) and not IsSkinFace(old), ctx.label .. "|" .. what .. ", then the next sync: old label " .. i .. " draws in "
			.. Face(old) .. ", Blizzard's normal font is " .. Face(normal))
	end
end

-- After the character sheet's skin goes off, another addon gives the Equip label a font of its own. Other windows'
-- switches leave that font alone: the skin gave the label back once and writes nothing more to it.
local function AddonFontAfterGiveBack(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	Switch(ctx, "character", false)
	local own = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	entry.label:SetFontObject(own)
	for _ = 1, 2 do
		Switch(ctx, "friends", false)
		Switch(ctx, "friends", true)
	end
	check(entry.label:GetFontObject() == own and Face(entry.label) == Face(own), ctx.label .. "|" .. entry.path .. ": another addon gave the label "
		.. own:GetName() .. " after the give-back; after other windows' switches it shows " .. tostring(entry.label:GetFontObject():GetName()) .. " in "
		.. Face(entry.label))
	Clean(ctx)
end

-- A new character sheet button's GetNormalFontObject hook raises once, before the sweep has taken its label. When the
-- window opens again, the label takes the skin's face and the button the skin's state fonts.
local function SweepRetriesUntrackedLabel(mode)
	local ctx = Open("character", mode, { windowMetrics = false })
	local button = ctx.env.CreateFrame("Button", nil, ctx.env.CharacterFrame)
	button:SetFontString(NewLabel(ctx, button, "Extra action"))
	button:SetNormalFontObject(Fonts.Font(ctx.env, "GameFontNormal"))
	button:SetHighlightFontObject(Fonts.Font(ctx.env, "GameFontHighlight"))
	local raised = false
	ctx.env.hooksecurefunc(button, "GetNormalFontObject", function()
		if not raised then
			raised = true
			error("another addon's font query hook")
		end
	end)
	Hide(ctx)
	Show(ctx)
	check(raised and not ctx.ns.Style.IsSwept(button:GetFontString()), ctx.label .. ": the hook raised " .. tostring(raised)
		.. " before the sweep took the label: " .. tostring(not ctx.ns.Style.IsSwept(button:GetFontString())))
	Hide(ctx)
	Show(ctx)
	check(IsSkinFace(button:GetFontString()) and IsSkinFont(button:GetNormalFontObject()), ctx.label .. ": the window opened again; the label draws in "
		.. Face(button:GetFontString()) .. " and the normal font is " .. tostring(button:GetNormalFontObject():GetName()))
end

-- A skin styles a new character sheet button's label itself (Style.Text) while another addon's GetHighlightFontObject
-- hook raises once, so the button takes no state fonts then. When the window opens again, the label is styled again
-- and the button takes the skin's state fonts.
local function StyledLabelRetriesFit(mode)
	local ctx = Open("character", mode, { windowMetrics = false })
	local button = ctx.env.CreateFrame("Button", nil, ctx.env.CharacterFrame)
	local label = NewLabel(ctx, button, "Styled action")
	button:SetFontString(label)
	button:SetNormalFontObject(Fonts.Font(ctx.env, "GameFontNormal"))
	button:SetHighlightFontObject(Fonts.Font(ctx.env, "GameFontHighlight"))
	local raised = false
	ctx.env.hooksecurefunc(button, "GetHighlightFontObject", function()
		if not raised then
			raised = true
			error("another addon's font query hook")
		end
	end)
	ctx.ns.Style.Text(label)
	check(raised and not IsSkinFont(button:GetNormalFontObject()), ctx.label .. ": the hook raised " .. tostring(raised) .. " as the skin styled the label;"
		.. " the normal font is " .. tostring(button:GetNormalFontObject():GetName()))
	Hide(ctx)
	Show(ctx)
	check(IsSkinFont(button:GetNormalFontObject()) and IsSkinFace(label), ctx.label .. ": the window opened again; the normal font is "
		.. tostring(button:GetNormalFontObject():GetName()) .. " and the label draws in " .. Face(label))
end

-- Another addon replaces a character sheet button's label, keeps the old one shown, and hooks the old label's GetParent
-- with a hook that raises every time. Switching the skin off and four more syncs still give the label the button shows
-- Blizzard's font.
local function RetiredLabelGetterAlwaysRaises(mode, off)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local new = Replace(ctx, entry)
	entry.label:SetParent(ctx.env.UIParent)
	entry.label:Show()
	local armed = true
	ctx.env.hooksecurefunc(entry.label, "GetParent", function()
		if armed then
			error("another addon's GetParent hook")
		end
	end)
	local what = "a GetParent hook that always raises on the replaced label, " .. off.name
	local ok, err = pcall(off.run, ctx)
	check(ok, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err))
	for _ = 1, 2 do
		Switch(ctx, "friends", false)
		Switch(ctx, "friends", true)
	end
	armed = false
	Slot(ctx, new, what, "Normal", Fonts.Font(ctx.env, entry.row.normal))
	Draws(ctx, new, what .. ", the label the button shows", Blizzard(ctx, new))
end

-- Another addon wraps a character sheet button's SetNormalFontObject with a wrapper that raises once before it calls
-- the setter, while the window's skin goes off. The error is reported, and the next sync, another window's switch,
-- gives the button Blizzard's fonts. (With the Skins module off no sync runs until it is on again.)
local function SetterRaisesOnceBeforeWriting(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local button = entry.button
	local setter, armed = button.SetNormalFontObject, true
	button.SetNormalFontObject = function(self, font)
		if armed then
			armed = false
			error("another addon's setter wrapper")
		end
		return setter(self, font)
	end
	local what = "a setter wrapper that raises once before writing"
	local ok, err = pcall(Switch, ctx, "character", false)
	check(ok and not armed and ctx.K.ErrorCount() == 1, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err) .. ", "
		.. ctx.K.ErrorCount() .. " errors reported")
	check(not IsSkinFace(entry.label) and not IsSkinFont(entry.label:GetFontObject()), ctx.label .. "|" .. entry.path .. "|" .. what
		.. ": with the skin's font still in the slot the label shows " .. tostring(entry.label:GetFontObject():GetName()) .. " in " .. Face(entry.label))
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	what = what .. ", then the friends list's switch off and on"
	Slot(ctx, entry, what, "Normal", Fonts.Font(ctx.env, entry.row.normal))
	Draws(ctx, entry, what, Blizzard(ctx, entry))
end

-- A profile switches the quest log and the world map off while another addon's hook on the Track label's GetParent
-- raises. The map's own button still gets Blizzard's fonts back in that same profile change.
local function ProfileChangeHookRaises(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local track = Find(ctx, TRACK)
	local map = MapButton(ctx)
	ctx.K.Store.CreateProfile("Windows off")
	ctx.K.Store.SetProfile("Windows off")
	Switch(ctx, "questLog", false)
	Switch(ctx, "worldMap", false)
	ctx.K.Store.SetProfile("Default")
	Settle(ctx)
	local raised, armed = false, true
	ctx.env.hooksecurefunc(track.label, "GetParent", function()
		if armed and not ctx.ns.Skins.IsOn("questLog") then
			raised = true
			error("another addon's GetParent hook")
		end
	end)
	ctx.K.Store.SetProfile("Windows off")
	Settle(ctx)
	armed = false
	check(raised, ctx.label .. ": the GetParent hook never ran during the profile change")
	check(map:GetNormalFontObject() == Fonts.Font(ctx.env, "GameFontHighlightLarge"), ctx.label .. ": a raising hook on the Track label, the"
		.. " profile turned the map off: the map button's normal font is " .. tostring(map:GetNormalFontObject():GetName()))
end

-- Another addon replaces the Track label and moves the old label onto a map button, whose skin stays on, while the
-- quest log's skin goes off. The pointer over the Track button writes no colour to the map's label.
local function PointerLeavesMovedLabel(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local from = Find(ctx, TRACK)
	local to = MapButton(ctx)
	from.button:SetFontString(NewLabel(ctx, from.button, "New quest action"))
	Switch(ctx, "friends", false)
	from.label:SetParent(to)
	to:SetFontString(from.label)
	Switch(ctx, "friends", true)
	Switch(ctx, "questLog", false)
	from.label:SetTextColor(0.2, 0.3, 0.4)
	local before = Writes(from.label, "SetTextColor")
	W.Enter(from.button)
	Settle(ctx)
	W.Leave(from.button)
	Settle(ctx)
	check(Writes(from.label, "SetTextColor") == before, ctx.label .. ": the pointer over the Track button wrote " .. Writes(from.label, "SetTextColor")
		- before .. " colours to its old label, now shown by a map button")
	Clean(ctx)
end

-- With the quest log's skin off, another addon replaces the Track label, moves the old one away, gives it a font of its
-- own and hooks its GetParent with a hook that raises. The quest log's skin on and off again writes nothing to the old
-- label and asks it nothing, so no error is reported.
local function ReleasedWhileOff(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local entry = Find(ctx, TRACK)
	Switch(ctx, "questLog", false)
	local replacement = NewLabel(ctx, entry.button, "Replacement")
	entry.button:SetFontString(replacement)
	entry.label:SetParent(ctx.env.UIParent)
	local own = Fonts.Font(ctx.env, "GameFontHighlightLarge")
	entry.label:SetFontObject(own)
	ctx.env.hooksecurefunc(entry.label, "GetParent", function()
		error("another addon's GetParent hook")
	end)
	local before = Writes(entry.label, "SetFontObject")
	Switch(ctx, "questLog", true)
	check(IsSkinFace(replacement), ctx.label .. ": the replacement took no skin face when the quest log came back on")
	Switch(ctx, "questLog", false)
	check(Writes(entry.label, "SetFontObject") == before and entry.label:GetFontObject() == own, ctx.label .. ": the quest log on and off again"
		.. " wrote " .. Writes(entry.label, "SetFontObject") - before .. " fonts to the label it released while off")
	Clean(ctx)
end

-- Another addon's hook raises once as the sweep reaches the first of two new character sheet buttons: on the button's
-- GetNormalFontObject (the skin's check of the label) or GetHighlightFontObject (the skin taking its fonts), or on the
-- label's GetObjectType. The second button takes the skin's face and state fonts in that same opening; the first takes
-- them when the window opens again.
local function SweepRetriesAfterHookError(mode)
	for _, hook in ipairs({ "GetNormalFontObject", "GetHighlightFontObject", "GetObjectType" }) do
		local ctx = Open("character", mode, { windowMetrics = false })
		local function Make(text)
			local button = ctx.env.CreateFrame("Button", nil, ctx.env.CharacterFrame)
			button:SetFontString(NewLabel(ctx, button, text))
			button:SetNormalFontObject(Fonts.Font(ctx.env, "GameFontNormal"))
			button:SetHighlightFontObject(Fonts.Font(ctx.env, "GameFontHighlight"))
			return button
		end
		local first, second = Make("First extra action"), Make("Second extra action")
		local raised = false
		local target = hook == "GetObjectType" and first:GetFontString() or first
		ctx.env.hooksecurefunc(target, hook, function()
			if not raised and (hook == "GetObjectType" or ctx.ns.Style.IsSwept(first:GetFontString())) then
				raised = true
				error("another addon's " .. hook .. " hook")
			end
		end)
		local function Skinned(button, when)
			check(IsSkinFont(button:GetNormalFontObject()) and IsSkinFace(button:GetFontString()), ctx.label .. "|" .. hook .. "|"
				.. button:GetFontString():GetText() .. ": a hook raised once during the sweep, " .. when .. ": the normal font is "
				.. tostring(button:GetNormalFontObject():GetName()) .. " and the label draws in " .. Face(button:GetFontString()))
		end
		Hide(ctx)
		Show(ctx)
		check(raised, ctx.label .. "|" .. hook .. ": the hook never raised")
		Skinned(second, "the same opening")
		Hide(ctx)
		Show(ctx)
		Skinned(first, "the window opened again")
	end
end

-- Another addon's hook on the GetObjectType of every swept label in the character sheet but one raises while the text
-- size changes. Each raise is reported on its own, and the one label left takes the new size.
local function RestyleSurvivesClassifyRaise(mode)
	local ctx = Open("character", mode, { windowMetrics = false })
	local holder = ctx.env.CreateFrame("Frame", nil, ctx.env.CharacterFrame)
	for i = 1, 4 do
		local text = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		text:SetFontObject(Fonts.Font(ctx.env, "GameFontNormal"))
		text:SetText("Extra line " .. i)
	end
	Hide(ctx)
	Show(ctx)
	local swept = {}
	local function Walk(frame, depth)
		if depth > 12 then
			return
		end
		for _, region in ipairs({ frame:GetRegions() }) do
			if ctx.ns.Style.IsSwept(region) then
				swept[#swept + 1] = region
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			Walk(child, depth + 1)
		end
	end
	Walk(ctx.env.CharacterFrame, 0)
	check(#swept >= 3, ctx.label .. ": needs three swept labels, found " .. #swept)
	local kept = table.remove(swept)
	local armed = true
	for _, label in ipairs(swept) do
		ctx.env.hooksecurefunc(label, "GetObjectType", function()
			if armed then
				error("another addon's GetObjectType hook")
			end
		end)
	end
	local before = Face(kept)
	ctx.K.Options.Write("Skins", "text.size", 1.25)
	Settle(ctx)
	armed = false
	check(ctx.K.ErrorCount() >= #swept, ctx.label .. ": " .. #swept .. " labels raised while the text size changed, " .. ctx.K.ErrorCount() .. " errors reported")
	check(Face(kept) ~= before, ctx.label .. ": the label without a raising hook kept " .. before .. " through the text size change")
end

-- Another addon replaces the Track label and, before either window opens again, moves the old label onto a map button.
-- When the windows open again the quest log's skin writes nothing of its own to that label, which the map button shows.
local function LabelTransferredBeforeNoticed(mode)
	local ctx = Open("worldmap", mode)
	local from = Find(ctx, TRACK).button
	local moved = from:GetFontString()
	local target = MapButton(ctx)
	local trackFont = Fonts.Font(ctx.env, "GameFontNormal")
	local given = 0
	ctx.env.hooksecurefunc(moved, "SetFontObject", function(_, font)
		if font == trackFont then
			given = given + 1
		end
	end)
	from:SetFontString(NewLabel(ctx, from, "New quest action"))
	moved:SetParent(target)
	target:SetFontString(moved)
	Hide(ctx)
	Show(ctx)
	check(given == 0, ctx.label .. ": the quest log gave the label the map button shows its own Blizzard font " .. given .. " times")
	check(IsSkinFace(moved), ctx.label .. ": the label the map button shows draws in " .. Face(moved))
	Clean(ctx)
end

-- With the quest log's skin off, another addon's hook on the Track label's GetParent raises every time. The pointer over
-- the button and away keeps Blizzard's yellow: a label the skin cannot place is not the skin's to paint.
local function HoverWhileOffGetterRaises(mode)
	local ctx = Open("worldmap", mode)
	local entry = Find(ctx, TRACK)
	Switch(ctx, "questLog", false)
	local armed = true
	ctx.env.hooksecurefunc(entry.label, "GetParent", function()
		if armed then
			error("another addon's GetParent hook")
		end
	end)
	Keeps(ctx, entry, "quest log off, a GetParent hook that always raises")
	armed = false
end

-- With the character sheet's skin going off, another addon's wrapper on the Equip label's SetFontObject raises once
-- before it writes. The next sync, another window's switch, gives the label Blizzard's font.
local function LabelSetterRaisesOnceBeforeWriting(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local label = entry.label
	local setter, armed = label.SetFontObject, true
	label.SetFontObject = function(self, font)
		if armed and font == Fonts.Font(ctx.env, entry.row.normal) then
			armed = false
			error("another addon's label setter wrapper")
		end
		return setter(self, font)
	end
	local what = "a label setter wrapper that raises once before writing"
	local ok, err = pcall(Switch, ctx, "character", false)
	check(ok and not armed, ctx.label .. "|" .. what .. ": the switch-off raised " .. tostring(err) .. ", wrapper raised " .. tostring(not armed))
	Switch(ctx, "friends", false)
	Switch(ctx, "friends", true)
	what = what .. ", then the friends list's switch off and on"
	check(not IsSkinFace(label), ctx.label .. "|" .. entry.path .. "|" .. what .. ": the label draws in " .. Face(label))
	Draws(ctx, entry, what, Blizzard(ctx, entry))
end

-- Switching the game menu's skin or the Skins module off gives each menu label Blizzard's font once. Only without
-- label hooks: with them, the stub's own state swap writes the label too.
local function GameMenuGivesBackOnce(mode)
	if mode.hooks then
		return
	end
	for _, off in ipairs({ { name = "game menu skin off", key = "gameMenu" }, { name = "Skins off" } }) do
		local ctx = Open("gamemenu", mode)
		local stock = ctx.env.GameFontHighlightLarge
		local writes = {}
		for button in ctx.env.GameMenuFrame.buttonPool:EnumerateActive() do
			local label = button:GetFontString()
			writes[label] = 0
			ctx.env.hooksecurefunc(label, "SetFontObject", function(_, font)
				if font == stock then
					writes[label] = writes[label] + 1
				end
			end)
		end
		if off.key then
			Switch(ctx, off.key, false)
		else
			ctx.K.Modules.Disable("Skins")
			Settle(ctx)
		end
		local rows = 0
		for label, count in pairs(writes) do
			rows = rows + 1
			check(count == 1, ctx.label .. "|" .. tostring(label:GetText()) .. "|" .. off.name .. ": the label took Blizzard's font " .. count .. " times")
		end
		check(rows > 0, ctx.label .. ": no game menu row")
		Clean(ctx)
	end
end

-- Another addon's hook on a font getter of a swept button raises once when the trainer's addon loads and the skin
-- registers its windows. The error is reported and the trainer's skin still applies.
local function ClaimSurvivesHookError(mode)
	local ctx = Open("worldmap", mode, { windowMetrics = false })
	local root = ctx.env.CreateFrame("Frame", nil, ctx.env.UIParent)
	local button = ctx.env.CreateFrame("Button", nil, root)
	button:SetFontString(NewLabel(ctx, button, "Waiting for an owner"))
	button:SetNormalFontObject(Fonts.Font(ctx.env, "GameFontNormal"))
	ctx.ns.Style.Sweep(root)
	local raised = false
	ctx.env.hooksecurefunc(button, "GetNormalFontObject", function()
		if not raised then
			raised = true
			error("another addon's font query hook")
		end
	end)
	local _, parts = Windows.Build("trainer", ctx.env, ctx.B)
	S.LoadAddOn(ctx.env, "Blizzard_TrainerUI")
	for _, frame in ipairs(parts.show) do
		S.Show(frame)
	end
	Settle(ctx)
	check(raised and ctx.K.ErrorCount() == 1, ctx.label .. ": the hook raised " .. tostring(raised) .. ", " .. ctx.K.ErrorCount() .. " errors reported, expected 1")
	check(ctx.ns.Skins.IsApplied("trainer"), ctx.label .. ": a raising hook on another window's button kept the trainer's skin from applying")
end

-- Another addon's hook on the first of two new character sheet buttons raises once on its font getter when the window
-- opens again. The sweep still reaches the second button, which takes the skin's state fonts.
local function SweepSurvivesGetterHook(mode)
	local ctx = Open("character", mode, { windowMetrics = false })
	local function Make(text)
		local button = ctx.env.CreateFrame("Button", nil, ctx.env.CharacterFrame)
		button:SetFontString(NewLabel(ctx, button, text))
		button:SetNormalFontObject(Fonts.Font(ctx.env, "GameFontNormal"))
		button:SetHighlightFontObject(Fonts.Font(ctx.env, "GameFontHighlight"))
		return button
	end
	local first, second = Make("First extra action"), Make("Second extra action")
	local raised = false
	ctx.env.hooksecurefunc(first, "GetNormalFontObject", function()
		if not raised then
			raised = true
			error("another addon's font query hook")
		end
	end)
	Hide(ctx)
	Show(ctx)
	check(raised, ctx.label .. ": the font getter hook never ran")
	check(IsSkinFont(second:GetNormalFontObject()), ctx.label .. ": a raising getter hook on the first new button, the window opened again: the"
		.. " second button's normal font is " .. tostring(second:GetNormalFontObject():GetName()))
end

-- Another addon gives a character sheet button a label of its own size whose font setters carry a hook that always
-- raises. When the window opens again, the sweep still reaches a label made later in the window.
local function SweepSurvivesLabelHook(mode)
	local ctx = Open("character", mode, { windowMetrics = false })
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	local label = NewLabel(ctx, entry.button, "Raising", entry.row.normal)
	label:SetFont("Fonts\\FRIZQT__.TTF", 18, "")
	for _, method in ipairs({ "SetFont", "SetFontObject" }) do
		ctx.env.hooksecurefunc(label, method, function()
			error("another addon's label hook")
		end)
	end
	entry.button:SetFontString(label)
	local later = ctx.env.CreateFrame("Frame", nil, ctx.env.PaperDollFrame):CreateFontString(nil, "OVERLAY", "GameFontNormal")
	later:SetFontObject(ctx.env.GameFontNormal)
	later:SetText("Made later")
	Hide(ctx)
	Show(ctx)
	check(ctx.ns.Style.IsSwept(later), ctx.label .. ": a label whose font hooks always raise, the window opened again: a label made later"
		.. " draws in " .. Face(later))
end

-- Another addon replaces a button's label, the window opens again, and the addon gives the highlight state a font. The
-- label keeps the skin's face, nothing raises, and each later replacement and reopening leaves the number of writes
-- one such font takes the same: the skin follows the button once, not once per label.
local function ReplacedLabelReopened(mode)
	local ctx = Open("character", mode)
	local entry = Held(ctx, function(row)
		return row.highlight ~= nil
	end)[1]
	check(entry ~= nil, ctx.label .. ": no skinned button with a highlight font")
	if not entry then
		return
	end
	local what = "the label replaced, then reopened"
	local rest = Face(entry.label)
	local fonts = { Fonts.Font(ctx.env, "GameFontHighlightLarge"), Fonts.Font(ctx.env, "GameFontDisable") }
	local counts = {}
	local current = entry
	for round = 1, 3 do
		current = Replace(ctx, current)
		Hide(ctx)
		Show(ctx)
		local before = Writes(entry.button, "SetHighlightFontObject")
		entry.button:SetHighlightFontObject(fonts[round % 2 + 1])
		Settle(ctx)
		counts[round] = Writes(entry.button, "SetHighlightFontObject") - before
		Draws(ctx, current, what .. " " .. round .. " time(s)", function()
			return rest
		end)
	end
	check(counts[1] == counts[2] and counts[2] == counts[3], ctx.label .. "|" .. entry.path .. "|" .. what .. ": one highlight font took "
		.. table.concat(counts, ", ") .. " writes after each replacement")
	Clean(ctx)
end

-- With the character sheet's skin off, other windows' switches write no font to its held labels: the skin gave them
-- back once, when the character sheet's switch went off.
local function OtherSwitchesWhileOff(mode)
	local ctx = Open("character", mode)
	local list = Held(ctx)
	check(#list > 0, ctx.label .. ": no skinned button with state fonts")
	Switch(ctx, "character", false)
	local function Fonted(label)
		return Writes(label, "SetFontObject") + Writes(label, "SetFont")
	end
	local before = {}
	for i, entry in ipairs(list) do
		before[i] = Fonted(entry.label)
	end
	for _ = 1, 3 do
		Switch(ctx, "friends", false)
		Switch(ctx, "friends", true)
	end
	for i, entry in ipairs(list) do
		check(Fonted(entry.label) == before[i], ctx.label .. "|" .. entry.path .. ": with the skin off, six switches of another window wrote "
			.. Fonted(entry.label) - before[i] .. " fonts to the label")
	end
	Clean(ctx)
end

-- FontName(font) -> the font's name, which names the same Blizzard font in every boot of a stand-in.
local function FontName(font)
	return font and font:GetName()
end

-- BlizzardSlots(key, mode) -> for each button of the window, by its place in the stand-in, the name of the font
-- Blizzard's code leaves in each state with the window's skins off from the start: a template's font, or the one a tab
-- takes when it is selected.
local function BlizzardSlots(key, mode)
	local skins = {}
	for _, skin in ipairs(Windows.Spec(key).skins) do
		skins[skin] = { enabled = false }
	end
	local ctx = Open(key, mode, skins)
	local slots = {}
	for i, frame in ipairs(ctx.B.made) do
		if Fonts.Label(frame) then
			slots[i] = {}
			for _, state in ipairs(Fonts.STATES) do
				slots[i][state.key] = FontName(frame[state.get](frame))
			end
		end
	end
	Clean(ctx)
	return slots
end

-- Turning the skin off gives every slot of every button it held the font Blizzard's code left there, and no skin font
-- in a slot Blizzard leaves empty.
local function ShutdownRestoresEverySlot(mode, off)
	for _, key in ipairs({ "character", "friends" }) do
		local blizzard = BlizzardSlots(key, mode)
		local ctx = Open(key, mode)
		local place = {}
		for i, frame in ipairs(ctx.B.made) do
			place[frame] = i
		end
		local list = Held(ctx)
		check(#list > 0, ctx.label .. ": no skinned button with state fonts")
		for _, entry in ipairs(list) do
			W.Enter(entry.button)
			W.Leave(entry.button)
		end
		Settle(ctx)
		off.run(ctx)
		for _, entry in ipairs(list) do
			local want = blizzard[place[entry.button]] or {}
			for _, state in ipairs(Fonts.STATES) do
				local font = entry.button[state.get](entry.button)
				check(not IsSkinFont(font) and FontName(font) == want[state.key], ctx.label .. "|" .. entry.path .. "|" .. off.name
					.. ": the " .. state.key .. " font is " .. tostring(FontName(font)) .. ", Blizzard's is " .. tostring(want[state.key]))
			end
		end
		Clean(ctx)
	end
end

-- Checked(ctx, reads, checks, file) checks that file read a secret enabled flag on this path, and checked every read
-- with issecretvalue first.
local function Checked(ctx, reads, checks, file)
	check((reads[file] or 0) > 0, ctx.label .. ": positive control: " .. file .. " reads the enabled flag on this path")
	for name, n in pairs(reads) do
		check((checks[name] or 0) == n, ctx.label .. ": " .. name .. " read a secret enabled flag " .. n .. " times and checked it first "
			.. (checks[name] or 0) .. " times")
	end
end

-- A button's enabled flag reads secret under the ButtonState aspect, and no compare may use a secret. Every paint that
-- reads it on these windows, the Parts glyph on the character sheet's pane toggle and the Parts dropdown chevron on the
-- addon list included, checks it with issecretvalue first, under the pointer and through a switch off and on again.
local function SecretEnabledChecked(mode)
	for _, key in ipairs({ "character", "addonlist" }) do
		local ctx = Open(key, mode)
		local frames = {}
		for _, frame in ipairs(ctx.B.made) do
			if type(frame.IsEnabled) == "function" then
				frames[#frames + 1] = frame
			end
		end
		local Reads = S.SecretEnabled(ctx.env, frames)
		for _, frame in ipairs(frames) do
			if frame:IsShown() then
				W.Enter(frame)
				W.Leave(frame)
			end
		end
		for _, on in ipairs({ false, true }) do
			for _, skin in ipairs(Windows.Spec(key).skins) do
				Switch(ctx, skin, on)
			end
		end
		Hide(ctx)
		Show(ctx)
		local reads, checks = Reads()
		Checked(ctx, reads, checks, "KstyleUI_Skins/Parts.lua")
		Clean(ctx)
	end
end

for _, mode in ipairs(MODES) do
	for _, off in ipairs(OFFS) do
		ForeignFontWhileOn(mode, off)
		CopiedSkinFont(mode, off)
		EmptySlotSkinFont(mode, off)
		OtherButtonsSkinFontInEmptySlot(mode, off)
		SavedFontsWrittenBack(mode, off)
		OtherButtonsSkinFont(mode, off)
		ReplacedLabelKept(mode, off)
		LabelHookThrows(mode, off)
		RetiredLabelHookThrows(mode, off)
		LabelMovedToForeignButton(mode, off)
		RetiredLabelGetterAlwaysRaises(mode, off)
		LabelHookThrowsOnReturn(mode, off)
		EarlierLabelBackWhileOff(mode, off)
		ShutdownRestoresEverySlot(mode, off)
	end
	MadeWhileOff(mode)
	ColourWhileOff(mode)
	QuestLogOwner(mode)
	MadeUnderOffOwner(mode)
	QuestLogAfterMapOff(mode)
	QuestLogStartsOff(mode, true)
	QuestLogStartsOff(mode, false)
	QuestLogStartsOff(mode, false, { "WorldMapFrame", "QuestMapFrame" })
	HoverWhileOff(mode)
	ClaimsOnce(mode)
	SweptBeforeOwned(mode)
	SharedWindow(mode)
	RestoreShownState(mode)
	ReplacedLabelReopened(mode)
	NewLabelWhileOff(mode)
	GiveBackReentered(mode)
	LabelMovedToAnotherWindow(mode)
	LabelMovedToAnOffWindow(mode)
	GetterHookThrowsOnGiveBack(mode)
	OnAgainInsideGiveBack(mode)
	OnAgainInsideSlotWrite(mode)
	OnAgainInsideOnlySlotWrite(mode)
	HandoffGetterRaisesOnce(mode)
	SweepRetriesUntrackedLabel(mode)
	HandoffGetterAlwaysRaises(mode)
	AddonFontAfterGiveBack(mode)
	SlotHookMovesLabel(mode)
	OldLabelHookMovesLabel(mode)
	OldLabelGetterHookMovesIt(mode)
	OldLabelSettleReentered(mode)
	OldLabelHookMovesLabelWhileOn(mode)
	LabelGetterHookMovesLabel(mode)
	LabelSetterHookPutsOldBack(mode)
	OldLabelsSettleApart(mode)
	StyledLabelRetriesFit(mode)
	SetterRaisesOnceBeforeWriting(mode)
	ProfileChangeHookRaises(mode)
	PointerLeavesMovedLabel(mode)
	ReleasedWhileOff(mode)
	SweepRetriesAfterHookError(mode)
	RestyleSurvivesClassifyRaise(mode)
	LabelTransferredBeforeNoticed(mode)
	HoverWhileOffGetterRaises(mode)
	LabelSetterRaisesOnceBeforeWriting(mode)
	GameMenuGivesBackOnce(mode)
	ClaimSurvivesHookError(mode)
	SweepSurvivesGetterHook(mode)
	SweepSurvivesLabelHook(mode)
	OtherSwitchesWhileOff(mode)
	SecretEnabledChecked(mode)
end

if #failures > 0 then
	table.sort(failures)
	for i = 1, math.min(#failures, 40) do
		print(failures[i])
	end
	error(#failures .. " checks failed (first 40 above)")
end
print("skins button font owners ok: 62 cases, harness mode " .. MODES[1].name)
