-- test-skins-button-font-owners.lua: the skin whose switch decides a button's label is its nearest registered owner, and while every skin of that owner is off the skin writes nothing to the label: a button made while off keeps Blizzard's fonts, Blizzard's colour stays, the quest log's buttons follow the quest log's switch even when it starts off, the pointer paint leaves an off label's colour alone, a window two skins share sweeps new buttons while either is on, a label swept before its window registers takes the state fonts once it does, the restore puts back the font of the state the label shows without reading the button's possibly secret state, a font another addon sets for a state while the skin is on is taken as Blizzard's for the reload-free restore and never drawn while on, and a skin font another addon copies into another state, or writes back while off, gives way to the Blizzard font it stands for. Each case runs under both client rules for the state-font swap.
local Windows = dofile("Tools/regression/skins_windows.lua")
local Fonts = dofile("Tools/regression/skins_button_fonts.lua")
local S = Windows.S
local W = S.W

local MODES = { { name = "skip", hooks = false }, { name = "run", hooks = true } }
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

-- The two ways a button's skin goes off: its window's switch, or the Skins module.
local OFFS = {
	{ name = "window skin off", run = function(ctx)
		Switch(ctx, ctx.key, false)
	end },
	{ name = "Skins off", run = function(ctx)
		ctx.K.Modules.Disable("Skins")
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
-- back once the skin is off. Off, every slot holds Blizzard's font, the copied one Blizzard's normal font that the
-- skin's normal font stood for, and the label draws Blizzard's face at rest and under the pointer.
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
		Slot(ctx, entry, what, "Highlight", Fonts.Font(ctx.env, row.normal))
		Slot(ctx, entry, what, "Disabled", Fonts.Font(ctx.env, row.disabled))
		Draws(ctx, entry, what .. ", off", function()
			return Face(Fonts.Font(ctx.env, row.normal))
		end)
		Clean(ctx)
	end
end

for _, mode in ipairs(MODES) do
	for _, off in ipairs(OFFS) do
		ForeignFontWhileOn(mode, off)
		CopiedSkinFont(mode, off)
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
end

if #failures > 0 then
	table.sort(failures)
	for i = 1, math.min(#failures, 40) do
		print(failures[i])
	end
	error(#failures .. " checks failed (first 40 above)")
end
print("skins button font owners ok: 13 cases in each of " .. #MODES .. " harness modes")
