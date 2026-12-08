-- test-skins-button-state-fonts.lua: every button whose label a skin restyles keeps the skin's face and size when the
-- client swaps the label into the button's normal, highlight or disabled font (DC-20261207-15: a tester saw the game
-- menu's Settings grow under the pointer, and a sweep found the same swap on the buttons of 14 other windows). It walks
-- the skin registry, so a skinned window added later with a stand-in is covered, and fails on a registry skin with no
-- stand-in unless NO_STANDIN gives the reason. The buttons it finds are diffed against the list Forever's XML gives
-- (Tools/data/skins_button_fonts.lua). Each button is walked at rest, under the pointer, pressed, after the pointer
-- leaves, disabled and enabled; then after every tab is selected, a text size change, a reopen, a profile change and a
-- button made after the skin applied; then with each of the window's skins off (walked, reopened and through a text
-- size change) and on again, and the Skins module off and on again; and once more opened first with its skins off.
-- While a skin is on the label's face and size never change with the state; while it is off each state shows
-- Blizzard's own font. Every look other than face and size (colour, shadow, spacing, justification) must equal
-- Tools/data/skins_button_looks.lua, recorded on the code before the fix with --record. This file walks with the client
-- rule the stub assumes (the swap runs none of the label's Lua hooks); test-skins-button-state-fonts-hooks.lua walks
-- with the other rule, in a process of its own so each stays inside the CPU budget. --record walks both.
local Windows = dofile("Tools/regression/skins_windows.lua")
local Fonts = dofile("Tools/regression/skins_button_fonts.lua")
local S = Windows.S
local W = S.W

local LOOKS_FILE = "Tools/data/skins_button_looks.lua"
local RECORD = arg and arg[1] == "--record"
local SKIP, RUN = { name = "skip", hooks = false }, { name = "run", hooks = true }
local MODES = RECORD and { SKIP, RUN } or { rawget(_G, "SKINS_STATE_FONTS_HOOKS") and RUN or SKIP }
local OFF_TEXT_SIZE = 1.3
local SKIN_FONT = "^KstyleUISkinButtonFont%d+$"

-- Registry skins with no stand-in window, and why none of them has a Blizzard button whose label it restyles.
local NO_STANDIN = {
	contextMenus = "menu entries draw in the menu's own Font objects, which ContextMenus.lua sets; no button state font",
	quests = "the quest card is KstyleUI's own frame; its rows are not Blizzard buttons",
	tracker = "sweep = false: the tracker paints Blizzard's font objects themselves, so a state font that names one follows",
	questie = "Questie's own frames; it restyles font strings, never a Blizzard button's label",
	zygor = "Zygor's own frames; it restyles font strings, never a Blizzard button's label",
	restedXP = "RestedXP's own windows; test-skins-restedxp-windows walks their buttons in both modes",
	encounterWarnings = "raid warning and boss emote texts; no buttons",
}

-- Buttons under the roots of more than one skin, by the start of their path: every skin listed must be off before
-- such a button gives its fonts back. The quest log's root (QuestMapFrame) sits inside the world map's and is the
-- nearer, and the spellbook and talents skins both sweep PlayerSpellsFrame. Any other button belongs to its window's
-- first skin.
local SHARED = {
	{ prefix = "QuestMapFrame.", keys = { questLog = true } },
	{ prefix = "PlayerSpellsFrame.", keys = { spellbook = true, talents = true } },
}

-- Stand-in buttons the XML Forever loads does not make (the data marks them missing).
local NOT_IN_FOREVER = { ["friends|FriendsFrameTab2|Who"] = true }

local failures = {}
local function check(ok, message)
	if not ok then
		failures[#failures + 1] = message
	end
end

local function Number(value)
	return type(value) == "number" and string.format("%.4f", value) or tostring(value)
end

local function Numbers(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[i] = Number((select(i, ...)))
	end
	return table.concat(parts, ",")
end

-- Look(text) -> the label's face, size and edge, and the rest of its look.
local function Look(text)
	local path, size, flags = text:GetFont()
	return {
		face = tostring(path) .. " " .. Number(size) .. " " .. tostring(flags),
		rest = "colour " .. Numbers(text:GetTextColor()) .. " shadow " .. Numbers(text:GetShadowColor()) .. " offset "
			.. Numbers(text:GetShadowOffset()) .. " spacing " .. Number(text:GetSpacing()) .. " justify "
			.. tostring(text:GetJustifyH()) .. " " .. tostring(text:GetJustifyV()),
	}
end

local function IsSkinFace(text)
	return tostring((text:GetFont())):find("KstyleUI", 1, true) ~= nil
end

local function Key(window, path, label)
	return window .. "|" .. path .. "|" .. label
end

-- Specs(ns) -> the stand-in windows that hold the registry's skins, and the registry keys none holds.
local function Specs(ns)
	local byKey = {}
	for _, spec in ipairs(Windows.LIST) do
		for _, key in ipairs(spec.skins) do
			byKey[key] = byKey[key] or {}
			table.insert(byKey[key], spec)
		end
	end
	local specs, seen, bare = {}, {}, {}
	for _, def in ipairs(ns.Skins.List()) do
		local list = byKey[def.key]
		if not list then
			bare[#bare + 1] = def.key
		end
		for _, spec in ipairs(list or {}) do
			if not seen[spec.key] then
				seen[spec.key] = true
				specs[#specs + 1] = spec
			end
		end
	end
	return specs, bare
end

local function Open(spec, mode, beforeShow)
	local B, parts
	local made = {}
	local env, K = S.New({
		stateFontHooks = mode.hooks,
		setup = function(e)
			local create = e.CreateFont
			function e.CreateFont(name, ...)
				local font = create(name, ...)
				if type(name) == "string" and name:match(SKIN_FONT) then
					made[#made + 1] = font
				end
				return font
			end
		end,
		before = function(e)
			e.ModelFontFamilies()
			B = S.Blizzard(e)
			parts = select(2, Windows.Build(spec.key, e, B))
			Fonts.Dress(e, spec.key, B.made)
			Fonts.PanelTabs(e)
		end,
	})
	K.Modules.Enable("Skins")
	if spec.addon then
		S.LoadAddOn(env, spec.addon)
	end
	if beforeShow then
		beforeShow(K, env)
	end
	for _, frame in ipairs(parts.show) do
		S.Show(frame)
	end
	env.RunTimers()
	W.Settle(env)
	return { env = env, K = K, B = B, parts = parts, spec = spec, mode = mode, made = made }
end

-- SkinFonts(button) -> each state font of the button's that the skin made, with its state's key.
local function SkinFonts(button)
	local held = {}
	for _, state in ipairs(Fonts.STATES) do
		local font = button[state.get](button)
		if font and tostring(font:GetName()):match(SKIN_FONT) then
			held[#held + 1] = { key = state.key, font = font }
		end
	end
	return held
end

local function HoldsSkinFonts(frame)
	local kind = frame:GetObjectType()
	return (kind == "Button" or kind == "CheckButton") and #SkinFonts(frame) > 0
end

-- SpareFonts(ctx) checks the client's never-freed font objects: three for each button that holds the skin's, none for a
-- button Blizzard gave no state font, and no more after every state, reopen, text size, profile and switch the walk went
-- through.
local function SpareFonts(ctx)
	local holders = 0
	for _, frame in ipairs(ctx.env._frames) do
		holders = holders + (HoldsSkinFonts(frame) and 1 or 0)
	end
	check(#ctx.made == 3 * holders, ctx.mode.name .. "|" .. ctx.spec.key .. ": " .. #ctx.made .. " skin state fonts made for "
		.. holders .. " buttons that hold them; each holder needs three")
end

-- Buttons(ctx) -> every stand-in button whose label the skin restyled, in path order, each with its row.
local function Buttons(ctx)
	local list = {}
	for _, frame in ipairs(ctx.B.made) do
		local label = Fonts.Label(frame)
		if label and IsSkinFace(label) then
			local path, text = Fonts.Path(frame), label:GetText() or ""
			list[#list + 1] = { button = frame, label = label, key = Key(ctx.spec.key, path, text), row = Fonts.Row(ctx.spec.key, path, text) }
		end
	end
	table.sort(list, function(a, b)
		return a.key < b.key
	end)
	return list
end

-- The diff of the buttons the skin restyled with the buttons Forever's XML lists for the window.
local function Diff(ctx, list)
	local found = {}
	for _, entry in ipairs(list) do
		found[entry.key] = true
		if not entry.row then
			check(false, entry.key .. ": the skin restyles this button's label, and Tools/data/skins_button_sources.tsv has no row for it")
		elseif entry.row.missing then
			check(NOT_IN_FOREVER[entry.key], entry.key .. ": the stand-in has this button, and the XML Forever loads does not make it")
		end
	end
	for _, row in ipairs(Fonts.Rows(ctx.spec.key)) do
		local key = Key(row.window, row.path, row.label)
		check(found[key], key .. ": Tools/data/skins_button_sources.tsv lists this button, and the skin restyles no such label")
	end
end

local function Settle(ctx)
	ctx.env.RunTimers()
	W.Settle(ctx.env)
end

-- Walker: records each look under its state name and checks it against the look recorded before the fix, or against
-- still, a look the label already had.
local function Recorder(ctx, looks, expected)
	local rec = {}
	local mode = ctx.mode.name
	function rec.Take(entry, state, still)
		local look = Look(entry.label)
		local name = mode .. "|" .. entry.key .. "|" .. state
		looks[name] = look.rest
		if not RECORD then
			local before = still or expected[name]
			check(before ~= nil, name .. ": no look recorded before the fix; rerun with --record on the unfixed code")
			check(before == nil or before == look.rest, name .. ": the look changed: " .. tostring(before) .. " became " .. look.rest)
		end
		return look
	end
	function rec.Same(entry, state, rest)
		local look = rec.Take(entry, state)
		check(RECORD or look.face == rest.face, ctx.mode.name .. "|" .. entry.key .. "|" .. state .. ": " .. rest.face .. " became " .. look.face)
		return look
	end
	-- Blizzard(entry, state, which, still) checks that the label draws in Blizzard's own font for that state.
	function rec.Blizzard(entry, state, which, still)
		local look = rec.Take(entry, state, still)
		local name = entry.row and (entry.row[which] or entry.row.normal)
		local spec = name and Fonts.DATA.fonts[name]
		local want = spec and (tostring(spec.file) .. " " .. Number(spec.height) .. " " .. tostring(spec.flags or ""))
		check(RECORD or look.face == want, ctx.mode.name .. "|" .. entry.key .. "|" .. state .. ": with the skin off the label should draw in "
			.. tostring(name) .. " (" .. tostring(want) .. "), got " .. look.face)
		return look
	end
	return rec
end

-- Carries(ctx, entry, state) checks that each skin font the button holds carries the label's own shadow, spacing and
-- justification, the skin's colour for its state and the font family's members: a label shows its state font's look
-- after a swap if the client hands a font object's look over, which the stub does not and no client has measured
-- (DC-11's measurement 4; the statefont spike measures it), and draws Cyrillic with the family's Cyrillic member.
local CARRIED = { "GetShadowColor", "GetShadowOffset", "GetSpacing", "GetJustifyH", "GetJustifyV" }
local STATE_COLORS = { normal = "text", highlight = "textHover", disabled = "textDisabled" }
local function Carries(ctx, entry, state)
	local label = entry.label
	for _, held in ipairs(SkinFonts(entry.button)) do
		local font, where = held.font, ctx.mode.name .. "|" .. entry.key .. "|" .. state .. ": the " .. held.key .. " state font"
		for _, getter in ipairs(CARRIED) do
			local want, got = Numbers(label[getter](label)), Numbers(font[getter](font))
			check(RECORD or got == want, where .. "'s " .. getter:sub(4) .. " is " .. got .. ", the label's " .. want)
		end
		local color, want = Numbers(font:GetTextColor()), Numbers(ctx.K.Widgets.Rgba(STATE_COLORS[held.key]))
		check(RECORD or color == want, where .. "'s colour is " .. color .. ", the skin's " .. STATE_COLORS[held.key] .. " is " .. want)
		check(RECORD or Fonts.IsFamily(font), where .. " lost its font family's members, so Cyrillic would draw as boxes")
	end
end

local function Pointer(ctx, rec, entry, prefix, rest)
	local button = entry.button
	Carries(ctx, entry, prefix .. "rest")
	W.Enter(button)
	Settle(ctx)
	rec.Same(entry, prefix .. "hover", rest)
	W.Leave(button)
	Settle(ctx)
	rec.Same(entry, prefix .. "leave", rest)
end

local function WalkButton(ctx, rec, entry)
	local button = entry.button
	local rest = rec.Take(entry, "rest")
	Carries(ctx, entry, "rest")
	W.Enter(button)
	Settle(ctx)
	rec.Same(entry, "hover", rest)
	button:SetButtonState("PUSHED")
	Settle(ctx)
	rec.Same(entry, "pushed", rest)
	button:SetButtonState("NORMAL")
	Settle(ctx)
	rec.Same(entry, "released", rest)
	W.Leave(button)
	Settle(ctx)
	rec.Same(entry, "leave", rest)
	local enabled = button:IsEnabled()
	button:SetEnabled(not enabled)
	Settle(ctx)
	rec.Same(entry, enabled and "disabled" or "enabled", rest)
	button:SetEnabled(enabled)
	Settle(ctx)
	rec.Same(entry, enabled and "enabled" or "disabled", rest)
end

-- SelectEveryTab(ctx) selects each tab of the window's panel tabs and tab systems in turn, then the first again, as
-- Blizzard does when the player clicks them.
local function SelectEveryTab(ctx)
	local env = ctx.env
	for _, frame in ipairs(ctx.B.made) do
		if type(frame.numTabs) == "number" and frame:GetName() and env[frame:GetName() .. "Tab1"] then
			for id = 1, frame.numTabs do
				env.PanelTemplates_SetTab(frame, id)
			end
			env.PanelTemplates_SetTab(frame, 1)
		end
		if type(frame.tabs) == "table" then
			for _, order in ipairs({ #frame.tabs, 1 }) do
				for i = 1, order == 1 and #frame.tabs or 1 do
					local pick = order == 1 and i or #frame.tabs
					for j, tab in ipairs(frame.tabs) do
						tab:SetTabSelected(j == pick)
					end
				end
			end
		end
	end
	Settle(ctx)
end

local function Reopen(ctx)
	for _, frame in ipairs(ctx.parts.show) do
		frame:Hide()
	end
	for _, frame in ipairs(ctx.parts.show) do
		S.Show(frame)
	end
	Settle(ctx)
end

-- Windows whose buttons come only from their own pool, which each show builds again: the game menu's (GameMenuFrame.lua
-- InitButtons at 9dc84f0). A row added late arrives through AddButton, which test-skins-gamemenu-hover-font covers.
local POOLED = { gamemenu = true }

-- Lazy(ctx, list) makes a button after the skin applied, as a pooled or lazily built Blizzard button arrives, with the
-- state fonts of the window's first button, and opens the window again so the skin reaches it.
local function Lazy(ctx, list)
	local first = list[1]
	local parent = first.button:GetParent()
	local button = ctx.env.CreateFrame("Button", nil, parent)
	button:SetSize(80, 22)
	local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	label:SetText("Made later")
	button:SetFontString(label)
	for _, state in ipairs(Fonts.STATES) do
		local name = first.row[state.key]
		if name then
			button[state.set](button, Fonts.Font(ctx.env, name))
		end
	end
	label:SetFontObject(Fonts.Font(ctx.env, first.row.normal))
	Reopen(ctx)
	return { button = button, label = label, key = first.key .. "+lazy", row = first.row }
end

local function Toggle(ctx, write, on)
	write(on)
	Settle(ctx)
end

-- GivesBack(spec, entry, off) -> whether turning off the skin off (or "module", the Skins module) gives the button's
-- fonts back: only once every skin whose root holds the button is off.
local function GivesBack(spec, entry, off)
	if off == "module" then
		return true
	end
	local path = entry.key:match("^[^|]+|([^|]+)|")
	local owners = { [spec.skins[1]] = true }
	for _, shared in ipairs(SHARED) do
		if path:sub(1, #shared.prefix) == shared.prefix then
			owners = shared.keys
		end
	end
	local count = 0
	for _ in pairs(owners) do
		count = count + 1
	end
	return owners[off] == true and count == 1
end

-- Off(rec, entry, state, which, gives, rest, still) checks one state while a skin is off: Blizzard's own font for it
-- when the button gave its fonts back, else the skin's face at rest, as while the skin is on. A button that gave its
-- fonts back keeps still, the look its label had at rest with the skin off, through the pointer and Enable or Disable:
-- the skin writes nothing to it while off, so the colour the skin used to paint there is gone.
local function Off(rec, entry, state, which, gives, rest, still)
	if gives then
		return rec.Blizzard(entry, state, which, still and still.rest)
	end
	return rec.Same(entry, state, rest)
end

local function SkinOff(ctx, rec, list, prefix, write)
	local rests = {}
	for _, entry in ipairs(list) do
		rests[entry] = Look(entry.label)
	end
	Toggle(ctx, write, false)
	for _, entry in ipairs(list) do
		local button, rest = entry.button, rests[entry]
		local gives = GivesBack(ctx.spec, entry, prefix)
		local enabled = button:IsEnabled()
		local still = Off(rec, entry, prefix .. "-off rest", enabled and "normal" or "disabled", gives, rest)
		W.Enter(button)
		Settle(ctx)
		Off(rec, entry, prefix .. "-off hover", enabled and "highlight" or "disabled", gives, rest, still)
		W.Leave(button)
		Settle(ctx)
		Off(rec, entry, prefix .. "-off leave", enabled and "normal" or "disabled", gives, rest, still)
		button:SetEnabled(not enabled)
		Settle(ctx)
		Off(rec, entry, prefix .. "-off " .. (enabled and "disabled" or "enabled"), enabled and "disabled" or "normal", gives, rest, still)
		button:SetEnabled(enabled)
		Settle(ctx)
	end
	Reopen(ctx)
	for _, entry in ipairs(list) do
		local gives = GivesBack(ctx.spec, entry, prefix)
		Off(rec, entry, prefix .. "-off reopen", entry.button:IsEnabled() and "normal" or "disabled", gives, rests[entry])
	end
	local size = ctx.K.Store.Module("Skins").text.size
	ctx.K.Options.Write("Skins", "text.size", OFF_TEXT_SIZE)
	Settle(ctx)
	for _, entry in ipairs(list) do
		if GivesBack(ctx.spec, entry, prefix) then
			rec.Blizzard(entry, prefix .. "-off text size", entry.button:IsEnabled() and "normal" or "disabled")
		end
	end
	ctx.K.Options.Write("Skins", "text.size", size)
	Settle(ctx)
	Toggle(ctx, write, true)
	for _, entry in ipairs(list) do
		local rest = rec.Take(entry, prefix .. "-on rest")
		check(RECORD or IsSkinFace(entry.label), ctx.mode.name .. "|" .. entry.key .. "|" .. prefix .. "-on: the label is back in the skin's face, got " .. rest.face)
		Pointer(ctx, rec, entry, prefix .. "-on ", rest)
	end
end

local function Phase(ctx, rec, list, name)
	for _, entry in ipairs(list) do
		Pointer(ctx, rec, entry, name .. " ", rec.Take(entry, name .. " rest"))
	end
end

local function WalkWindow(spec, mode, looks, expected)
	local ctx = Open(spec, mode)
	local K = ctx.K
	local list = Buttons(ctx)
	Diff(ctx, list)
	local covered = {}
	for _, entry in ipairs(list) do
		if entry.row and not entry.row.missing then
			covered[#covered + 1] = entry
		end
	end
	check(#covered > 0 or #Fonts.Rows(spec.key) == 0, spec.key .. ": no restyled button with a state font to walk")
	if #covered == 0 then
		return 0
	end
	local rec = Recorder(ctx, looks, expected)
	for _, entry in ipairs(covered) do
		WalkButton(ctx, rec, entry)
	end
	SpareFonts(ctx)
	SelectEveryTab(ctx)
	Phase(ctx, rec, covered, "tabs")
	K.Options.Write("Skins", "text.size", 1.2)
	Settle(ctx)
	Phase(ctx, rec, covered, "text size")
	Reopen(ctx)
	Phase(ctx, rec, covered, "reopen")
	K.Store.Module("Skins").text.size = 1.1
	K.Callbacks.Fire("ProfileChanged", "Other", "Default")
	Settle(ctx)
	Phase(ctx, rec, covered, "profile")
	if not POOLED[spec.key] then
		local lazy = Lazy(ctx, covered)
		check(IsSkinFace(lazy.label), mode.name .. "|" .. lazy.key .. ": the skin restyles a button made after it applied")
		if IsSkinFace(lazy.label) then
			Phase(ctx, rec, { lazy }, "lazy")
			covered[#covered + 1] = lazy
		end
	end
	for _, key in ipairs(spec.skins) do
		SkinOff(ctx, rec, covered, key, function(on)
			K.Options.Write("Skins", key .. ".enabled", on)
		end)
	end
	SkinOff(ctx, rec, covered, "module", function(on)
		if on then
			K.Modules.Enable("Skins")
		else
			K.Modules.Disable("Skins")
		end
	end)
	SpareFonts(ctx)
	check(#ctx.env._errors == 0 and K.ErrorCount() == 0, mode.name .. "|" .. spec.key .. ": " .. tostring(ctx.env._errors[1]))
	return #covered
end

local function Serialize(looks)
	local names = {}
	for name in pairs(looks) do
		names[#names + 1] = name
	end
	table.sort(names)
	local out = { "-- skins_button_looks.lua: written by lua5.1 Tools/regression/test-skins-button-state-fonts.lua --record on the code before the fix; each button's look other than face and size, per harness mode and state.", "return {" }
	for _, name in ipairs(names) do
		out[#out + 1] = string.format("\t[%q] = %q,", name, looks[name])
	end
	out[#out + 1] = "}"
	return table.concat(out, "\n") .. "\n"
end

local _, _, registry = S.New({})
local specs, bare = Specs(registry)
for _, key in ipairs(bare) do
	check(NO_STANDIN[key], key .. ": a registry skin with no stand-in window in skins_windows.lua; add one, or say in NO_STANDIN why it has no button to walk")
end
for key in pairs(NO_STANDIN) do
	check(registry.Skins.Get(key) ~= nil, key .. ": NO_STANDIN names a skin the registry does not have")
end

local expected = {}
if not RECORD then
	expected = dofile(LOOKS_FILE)
end
local looks, walked = {}, 0
-- OffFirst(spec, mode) opens the window for the first time after each of its skins is switched off, as a player does
-- who turns a skin off before ever opening its window: window metrics and the reopen sweep run, and every button with a
-- state font keeps Blizzard's fonts in its slots, no skin font among them, and draws its label in Blizzard's own font for
-- each state. It returns the buttons it walked.
local function OffFirst(spec, mode)
	local ctx = Open(spec, mode, function(K, env)
		for _, key in ipairs(spec.skins) do
			K.Options.Write("Skins", key .. ".enabled", false)
		end
		env.RunTimers()
	end)
	local count = 0
	for _, frame in ipairs(ctx.B.made) do
		local label = Fonts.Label(frame)
		local normal = label and frame:GetNormalFontObject()
		if normal then
			count = count + 1
			local function Shows(state, font)
				local want, got = Look(font or normal).face, Look(label).face
				check(got == want, mode.name .. "|" .. spec.key .. "|" .. Fonts.Path(frame) .. "|off first " .. state .. ": the label draws in "
					.. got .. ", Blizzard's font for the state is " .. want)
				for _, skin in ipairs(SkinFonts(frame)) do
					check(false, mode.name .. "|" .. spec.key .. "|" .. Fonts.Path(frame) .. "|off first " .. state .. ": the " .. skin.key
						.. " slot holds the skin's " .. tostring(skin.font:GetName()))
				end
			end
			local resting = not frame:IsEnabled() and frame:GetDisabledFontObject() or normal
			local hover = frame:IsEnabled() and frame:GetHighlightFontObject() or resting
			Shows("rest", resting)
			W.Enter(frame)
			Settle(ctx)
			Shows("hover", hover)
			W.Leave(frame)
			Settle(ctx)
			Shows("leave", resting)
		end
	end
	check(#ctx.env._errors == 0 and ctx.K.ErrorCount() == 0, mode.name .. "|" .. spec.key .. " off first: " .. tostring(ctx.env._errors[1]))
	return count
end

local offFirst = 0
for _, mode in ipairs(MODES) do
	for _, spec in ipairs(specs) do
		walked = walked + WalkWindow(spec, mode, looks, expected)
		offFirst = offFirst + OffFirst(spec, mode)
	end
end
check(offFirst > 0, "no button walked with its window opened first after its skin was switched off")

if RECORD then
	local file = assert(io.open(LOOKS_FILE, "wb"))
	file:write(Serialize(looks))
	file:close()
	print("recorded " .. LOOKS_FILE)
end
local function InWalkedMode(name)
	for _, mode in ipairs(MODES) do
		if name:sub(1, #mode.name + 1) == mode.name .. "|" then
			return true
		end
	end
	return false
end
for name in pairs(expected) do
	check(looks[name] ~= nil or not InWalkedMode(name), name .. ": recorded before the fix, and no longer walked")
end
if #failures > 0 then
	table.sort(failures)
	for i = 1, math.min(#failures, 40) do
		print(failures[i])
	end
	error(#failures .. " checks failed (first 40 above)")
end
local modeNames = {}
for _, mode in ipairs(MODES) do
	modeNames[#modeNames + 1] = mode.name
end
print("skins button state fonts ok: " .. walked .. " buttons in " .. #specs .. " windows, harness mode " .. table.concat(modeNames, " and ")
	.. "; " .. offFirst .. " buttons in windows first opened with their skin off")
