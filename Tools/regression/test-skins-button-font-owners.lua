-- test-skins-button-font-owners.lua: the skin whose switch decides a button's label is its nearest registered owner, and while every skin of that owner is off the skin writes nothing to the label: a button made while off keeps Blizzard's fonts, Blizzard's colour stays, the quest log's buttons follow the quest log's switch, a window two skins share sweeps new buttons while either is on, and the restore puts back the font of the state the label shows without reading the button's possibly secret state. Each case runs under both client rules for the state-font swap.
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

-- Open(key, mode, skins) opens a stand-in window with the Skins module on and the profile's Skins settings skins.
local function Open(key, mode, skins)
	local B, parts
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
		end,
	})
	K.Modules.Enable("Skins")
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

local function Find(ctx, path)
	for _, frame in ipairs(ctx.B.made) do
		if Fonts.Path(frame) == path then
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

for _, mode in ipairs(MODES) do
	MadeWhileOff(mode)
	ColourWhileOff(mode)
	QuestLogOwner(mode)
	MadeUnderOffOwner(mode)
	QuestLogAfterMapOff(mode)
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
print("skins button font owners ok: 7 cases in each of " .. #MODES .. " harness modes")
