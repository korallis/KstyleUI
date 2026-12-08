-- Style.lua: the look every skin shares: the text font, size and outline, the bar texture, colour and fill, the accent, and Thin-line cards (off by default; Birg turns it on), which puts the text of the cards that register as line roots (the quest card and the guide card) in the thin-line frames' faces, outlined: the label face, the number face for numbers.
local _, ns = ...

local K = KstyleUI
local Tokens, Theme, Widgets, L = K.Tokens, K.Theme, K.Widgets, K.L

local Style = {}
ns.Style = Style

local MODULE = "Skins"
local FOLLOW = "appearance"
local SIZE_MIN, SIZE_MAX, SIZE_STEP = 0.8, 1.5, 0.05
local OUTLINES = { shadow = "", outline = "OUTLINE", thick = "THICKOUTLINE" }
local BAR_SOURCES = { reaction = true, class = true, custom = true }
local FILLS = { left = true, right = true }
local ACCENTS = { appearance = true, class = true, custom = true }
local GROUPS = { text = true, bars = true, accent = true, cards = true }
local LINE_DEPTH = 12
local FALLBACK_FONT = "GameFontHighlight"
local BUTTON_TEXT_COLORS = { normal = "text", highlight = "textHover", disabled = "textDisabled" }
local BUTTON_STATES = {
	{ key = "normal", set = "SetNormalFontObject", get = "GetNormalFontObject" },
	{ key = "highlight", set = "SetHighlightFontObject", get = "GetHighlightFontObject" },
	{ key = "disabled", set = "SetDisabledFontObject", get = "GetDisabledFontObject" },
}
local STATE_OF_KEY = {}
for _, state in ipairs(BUTTON_STATES) do
	STATE_OF_KEY[state.key] = state
end
local OWNER_DEPTH = 12

local WEAK = { __mode = "k" }
local roles = setmetatable({}, WEAK)
local kept = setmetatable({}, WEAK)
local sizes = setmetatable({}, WEAK)
local stateFonts = setmetatable({}, WEAK)
local heldButtons = setmetatable({}, WEAK)
local ownFonts = setmetatable({}, WEAK)
local owners = setmetatable({}, WEAK)
local childSkips = setmetatable({}, WEAK)
local stocks = setmetatable({}, WEAK)
local unowned = setmetatable({}, WEAK)
local givenBack = setmetatable({}, WEAK)
local giving = setmetatable({}, WEAK)
local painted = setmetatable({}, WEAK)
local pending = setmetatable({}, WEAK)
local stateFontCount = 0
local bars = setmetatable({}, WEAK)
local tracked = setmetatable({}, WEAK)
local trackOrder, trackCount = setmetatable({}, { __mode = "v" }), 0
local lineRoots = setmetatable({}, WEAK)
local painting = false

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

local function AnySecret(...)
	for i = 1, select("#", ...) do
		if IsSecret((select(i, ...))) then
			return true
		end
	end
	return false
end

local function Forbidden(object)
	return type(object.IsForbidden) == "function" and object:IsForbidden() == true
end

local function IsUnit(value)
	return not IsSecret(value) and type(value) == "number" and value == value and value >= 0 and value <= 1
end

local function IsColor(value)
	return type(value) == "table" and IsUnit(value.r) and IsUnit(value.g) and IsUnit(value.b)
end

local barList = Tokens.MediaList("statusbar")
local accentR, accentG, accentB = Tokens.Color("accentDefault")

Style.FOLLOW = FOLLOW
Style.GROUPS = GROUPS
Style.defaults = {
	text = { font = FOLLOW, size = 1, outline = "shadow" },
	bars = { texture = barList[1].path, color = "reaction", customColor = { r = accentR, g = accentG, b = accentB }, fill = "left" },
	accent = { source = FOLLOW, color = { r = accentR, g = accentG, b = accentB } },
	cards = { line = false },
}

local VALID = {
	text = {
		font = function(v)
			return v == FOLLOW or Theme.IsFontPath(v)
		end,
		size = function(v)
			return not IsSecret(v) and type(v) == "number" and v >= SIZE_MIN and v <= SIZE_MAX
		end,
		outline = function(v)
			return type(v) == "string" and OUTLINES[v] ~= nil
		end,
	},
	bars = {
		texture = function(v)
			return not IsSecret(v) and ((type(v) == "string" and v ~= "") or type(v) == "number")
		end,
		color = function(v)
			return type(v) == "string" and BAR_SOURCES[v] == true
		end,
		customColor = IsColor,
		fill = function(v)
			return type(v) == "string" and FILLS[v] == true
		end,
	},
	accent = {
		source = function(v)
			return type(v) == "string" and ACCENTS[v] == true
		end,
		color = IsColor,
	},
	cards = {
		line = function(v)
			return type(v) == "boolean"
		end,
	},
}

function Style.Setting(group, key)
	local valid = VALID[group] and VALID[group][key]
	if not valid then
		error("KstyleUI_Skins Style.Setting: unknown setting " .. tostring(group) .. "." .. tostring(key), 2)
	end
	local Store = K.Store
	if Store.IsLoaded() then
		local values = Store.Module(MODULE)[group]
		local value
		if type(values) == "table" then
			value = values[key]
		end
		if valid(value) then
			return value
		end
	end
	return Style.defaults[group][key]
end

function Style.MetricsEnabled()
	if Style.metricsChoice ~= nil then return Style.metricsChoice end
	return not K.Store.IsLoaded() or K.Store.Module(MODULE).windowMetrics ~= false
end

local function Log(message)
	K.DevTest.Log(MODULE, message)
end

local loggedFonts = {}

local function LogFont(path, outcome)
	local message = "the font " .. tostring(path) .. " did not load; " .. outcome
	if not loggedFonts[message] then
		loggedFonts[message] = true
		Log(message)
	end
end

function Style.Font(role)
	local path, size = Tokens.Font(role)
	local face = Style.Setting("text", "font")
	if face ~= FOLLOW then
		path = face
	end
	return path, size * Style.Setting("text", "size"), OUTLINES[Style.Setting("text", "outline")]
end

function Style.Line()
	return Style.Setting("cards", "line") == true
end

local function Always()
	return true
end

function Style.LineRoot(frame, Owned)
	lineRoots[frame] = Owned or Always
	return frame
end

function Style.InLine(object)
	if next(lineRoots) == nil or not Style.Line() then
		return false
	end
	local frame = object
	for _ = 1, LINE_DEPTH do
		local Owned = lineRoots[frame]
		if Owned then
			return Owned() == true
		end
		if type(frame) ~= "table" or type(frame.GetParent) ~= "function" or type(frame.IsForbidden) == "function" and frame:IsForbidden() then
			return false
		end
		frame = frame:GetParent()
	end
	return false
end

function Style.FontFor(object, role)
	local path, size, flags = Style.Font(role)
	if Style.InLine(object) then
		return role == "number" and (Tokens.Font("number")) or Widgets.LabelFace(), size, "OUTLINE"
	end
	return path, size, flags
end

local function SetFace(object, path, role, size, flags, plain)
	if Widgets.ApplyFont(object, path, size, flags, plain) then
		return true
	end
	local kitPath = Tokens.Font(role)
	if kitPath ~= path and Widgets.ApplyFont(object, kitPath, size, flags, plain) then
		LogFont(path, "skinned text uses the KstyleUI face")
		return true
	end
	local fallback = _G[FALLBACK_FONT]
	local face = type(fallback) == "table" and type(fallback.GetFont) == "function" and fallback:GetFont()
	if not IsSecret(face) and type(face) == "string" and Widgets.ApplyFont(object, face, size, flags, plain) then
		LogFont(path, "skinned text uses the face of " .. FALLBACK_FONT)
		return true
	end
	LogFont(path, "no fallback face loaded either")
	return false
end

function Style.ApplyFont(object, role, size, plain)
	local path, roleSize, flags = Style.FontFor(object, role)
	return SetFace(object, path, role, size or roleSize, flags, plain)
end

local function NewStateFonts(held)
	local fonts = {}
	for _, state in ipairs(BUTTON_STATES) do
		stateFontCount = stateFontCount + 1
		local font = CreateFont("KstyleUISkinButtonFont" .. stateFontCount)
		ownFonts[font] = held
		fonts[state.key] = font
	end
	return fonts
end

local function StateKeyOf(held, font)
	for _, state in ipairs(BUTTON_STATES) do
		if held.fonts[state.key] == font then
			return state.key
		end
	end
	return nil
end

local function OriginalOf(font, key, stock)
	local maker = font and ownFonts[font]
	if not maker then
		return font
	end
	local template = stock and _G[stock[key]]
	if type(template) == "table" then
		return template
	end
	return maker.blizzard[StateKeyOf(maker, font)]
end

local function ButtonFonts(button, stock)
	local fonts = {}
	for _, state in ipairs(BUTTON_STATES) do
		fonts[state.key] = OriginalOf(button[state.get](button), state.key, stock)
	end
	return fonts
end

local function Keep(font, get, set, ...)
	if AnySecret(...) then
		return
	end
	local a, b, c, d = font[get](font)
	local wantA, wantB, wantC, wantD = ...
	if a ~= wantA or b ~= wantB or c ~= wantC or d ~= wantD then
		font[set](font, ...)
	end
end

local function IsOn(root)
	local list = owners[root]
	if list then
		for _, active in ipairs(list) do
			if active() then
				return true
			end
		end
	end
	return false
end

local function Wanted(held, key)
	local want = held.blizzard[key]
	if want ~= nil and IsOn(held.owner) then
		return held.fonts[key]
	end
	return want
end

local function WriteSlot(held, state, font)
	local key, button = state.key, held.button
	held.writing[key], held.nested[key] = font, nil
	K.Call(button[state.set], button, font)
	held.writing[key] = nil
	local nested = held.nested[key]
	held.nested[key] = nil
	return nested
end

local function ReconcileSlot(held, state)
	local key, button = state.key, held.button
	if held.writing[key] then
		return false
	end
	local live = button[state.get](button)
	if live ~= nil and not ownFonts[live] then
		if live == held.yielded[key] then
			return false
		end
		held.blizzard[key], held.yielded[key] = live, nil
	elseif live ~= nil and held.blizzard[key] == nil then
		held.blizzard[key] = OriginalOf(live, key)
	end
	local want = Wanted(held, key)
	if want == nil or live == want then
		return false
	end
	local nested = WriteSlot(held, state, want)
	if nested then
		held.blizzard[key] = nested
		want = Wanted(held, key)
		if button[state.get](button) ~= want and WriteSlot(held, state, want) then
			held.yielded[key] = button[state.get](button)
		end
	end
	return true
end

local function SlotSet(held, state, font)
	local key = state.key
	local writing = held.writing[key]
	if writing then
		if font ~= writing and not ownFonts[font] then
			held.nested[key] = font
		end
		return
	end
	held.yielded[key] = nil
	ReconcileSlot(held, state)
end

local function MatchStateFonts(text, held)
	painted[text] = true
	local path, height, flags = text:GetFont()
	if IsSecret(path) or IsSecret(height) or type(path) ~= "string" or type(height) ~= "number" then
		return
	end
	flags = flags or ""
	local object = text:GetFontObject()
	local shadowX, shadowY = text:GetShadowOffset()
	local shadowR, shadowG, shadowB, shadowA = text:GetShadowColor()
	local spacing, justifyH, justifyV = text:GetSpacing(), text:GetJustifyH(), text:GetJustifyV()
	local newSource = object ~= nil and object ~= held.source and not ownFonts[object]
	if newSource then
		held.source = object
	end
	for _, state in ipairs(BUTTON_STATES) do
		local font = held.fonts[state.key]
		if newSource then
			font:CopyFontObject(object)
		end
		Keep(font, "GetFont", "SetFont", path, height, flags)
		Keep(font, "GetShadowOffset", "SetShadowOffset", shadowX, shadowY)
		Keep(font, "GetShadowColor", "SetShadowColor", shadowR, shadowG, shadowB, shadowA)
		Keep(font, "GetSpacing", "SetSpacing", spacing)
		Keep(font, "GetJustifyH", "SetJustifyH", justifyH)
		Keep(font, "GetJustifyV", "SetJustifyV", justifyV)
		Keep(font, "GetTextColor", "SetTextColor", Widgets.Rgba(BUTTON_TEXT_COLORS[state.key]))
		ReconcileSlot(held, state)
	end
end

local function HasStateFonts(held)
	local button = held.button
	for _, state in ipairs(BUTTON_STATES) do
		local live = button[state.get](button)
		if held.blizzard[state.key] and live ~= held.fonts[state.key] and live ~= held.yielded[state.key] then
			return false
		end
	end
	return true
end

local function Holds(held, state, object)
	local button = held.button
	return object == held.fonts[state.key] or object == button[state.get](button)
end

local function StateOf(held, object)
	if object == nil then
		return nil
	end
	for _, state in ipairs(BUTTON_STATES) do
		if Holds(held, state, object) then
			return state.key
		end
	end
	return nil
end

local function EnabledState(button)
	local enabled = button:IsEnabled()
	return not IsSecret(enabled) and enabled == false and "disabled" or "normal"
end

local function ShownState(text, held)
	return StateOf(held, text:GetFontObject()) or held.shown or EnabledState(held.button)
end

local function Remember(text, held)
	held.shown = StateOf(held, text:GetFontObject()) or held.shown
end

local function SettledFont(held, key)
	local button, state = held.button, STATE_OF_KEY[key]
	local live = button[state.get](button)
	if live == nil or ownFonts[live] then
		return held.blizzard[key]
	end
	return live
end

local function ShowsFont(text, font)
	if text:GetFontObject() ~= font then
		return false
	end
	local path, size = text:GetFont()
	local wantPath, wantSize = font:GetFont()
	return AnySecret(path, size) or path == wantPath and size == wantSize
end

local function GiveBackLabel(text, font)
	if type(font) ~= "table" then
		return true
	end
	local ok, shows = K.Call(ShowsFont, text, font)
	if ok and shows then
		return true
	end
	K.Call(text.SetFontObject, text, font)
	ok, shows = K.Call(ShowsFont, text, font)
	return ok and shows
end

local function ButtonOf(text)
	local parent = type(text.GetParent) == "function" and text:GetParent()
	if type(parent) ~= "table" or Forbidden(parent) or type(parent.GetFontString) ~= "function" then
		return nil
	end
	return parent:GetFontString() == text and parent or nil
end

local function SettleOld(held, old)
	if painted[old] and stateFonts[old] == nil and ButtonOf(old) == nil then
		local key = StateOf(held, old:GetFontObject()) or held.shown or "normal"
		painted[old] = false
		GiveBackLabel(old, held.blizzard[key])
	end
end

local function SettleStale(held)
	local settled = true
	for old in pairs(held.stale) do
		if K.Call(SettleOld, held, old) then
			held.stale[old] = nil
		else
			settled = false
		end
	end
	return settled
end

local function MoveLabel(held, text)
	local old = held.text
	roles[text], sizes[text] = roles[old], sizes[old]
	held.text, held.source = text, nil
	stateFonts[text], stateFonts[old] = held, nil
	held.stale[old] = true
	SettleStale(held)
end

local function GiveBackStateFonts(held)
	local button = held.button
	for _, state in ipairs(BUTTON_STATES) do
		ReconcileSlot(held, state)
	end
	local done = true
	for _, state in ipairs(BUTTON_STATES) do
		if held.blizzard[state.key] and ownFonts[button[state.get](button)] then
			done = false
		end
	end
	local text = button:GetFontString()
	if type(text) == "table" and text ~= held.text then
		MoveLabel(held, text)
	end
	done = SettleStale(held) and done
	if type(text) == "table" then
		painted[text] = false
		done = GiveBackLabel(text, SettledFont(held, ShownState(text, held))) and button:GetFontString() == text and done
	end
	return done
end

local function HoldButtonFont(text, button, owner, stock)
	local held = {
		button = button, owner = owner, text = text, blizzard = ButtonFonts(button, stock),
		writing = {}, nested = {}, yielded = {}, stale = setmetatable({}, WEAK),
	}
	held.fonts = NewStateFonts(held)
	heldButtons[button], stateFonts[text] = held, held
	for _, state in ipairs(BUTTON_STATES) do
		hooksecurefunc(button, state.set, function(_, font)
			SlotSet(held, state, font)
		end)
	end
	MatchStateFonts(text, held)
end

local function LiveHeld(text)
	local held = stateFonts[text]
	return held and held.text == text and held or nil
end

local function TakesStateFonts(button)
	for _, state in ipairs(BUTTON_STATES) do
		if button[state.get](button) then
			return true
		end
	end
	return false
end

local function RootOf(frame)
	for _ = 1, OWNER_DEPTH do
		if owners[frame] then
			return frame
		end
		frame = type(frame.GetParent) == "function" and frame:GetParent()
		if type(frame) ~= "table" or Forbidden(frame) then
			return nil
		end
	end
	return nil
end

local function HoldOf(text)
	local button = ButtonOf(text)
	if button then
		return heldButtons[button], button
	end
	return LiveHeld(text), nil
end

local function LabelOffNow(text, painter)
	if painter and painted[text] ~= nil and painter:GetFontString() ~= text then
		return true
	end
	local held, button = HoldOf(text)
	if held then
		return not IsOn(held.owner)
	end
	if button and TakesStateFonts(button) then
		local owner = RootOf(button)
		if owner then
			return not IsOn(owner)
		end
	end
	return painted[text] ~= nil
end

local function LabelOff(text, painter)
	local ok, off = K.Call(LabelOffNow, text, painter)
	if not ok then
		pending[text] = true
	end
	return not ok or off
end

local function FitButtonFontNow(text)
	local held, button = HoldOf(text)
	if held then
		if held.text ~= text and painted[text] == nil then
			Style.KeepButtonFont(button, held.owner, stocks[held.owner])
			return
		end
		if held.text ~= text then
			MoveLabel(held, text)
		end
		MatchStateFonts(text, held)
		return
	end
	if not button or not TakesStateFonts(button) then
		return
	end
	local owner = RootOf(button)
	if owner then
		unowned[text] = nil
		Style.KeepButtonFont(button, owner, stocks[owner])
	else
		unowned[text] = button
	end
end

local function FitButtonFont(text)
	if not K.Call(FitButtonFontNow, text) then
		pending[text] = true
	end
end

function Style.Own(frame, active, stock)
	owners[frame] = owners[frame] or {}
	stocks[frame] = stock or stocks[frame]
	for _, known in ipairs(owners[frame]) do
		if known == active then
			return
		end
	end
	table.insert(owners[frame], active)
	for text in pairs(unowned) do
		FitButtonFont(text)
	end
end

Style.IsOn = IsOn
Style.LabelOff = LabelOff

function Style.SkipChildren(parent, skips)
	childSkips[parent] = skips
end

function Style.SkipsChild(parent, child)
	local skips = childSkips[parent]
	return skips ~= nil and skips(child) == true
end

function Style.KeepButtonFont(button, root, stock)
	local text = button:GetFontString()
	if type(text) ~= "table" or type(CreateFont) ~= "function" or not IsOn(root) then
		return
	end
	local held = heldButtons[button]
	if not held then
		HoldButtonFont(text, button, root, stock)
	elseif held.text ~= text then
		MoveLabel(held, text)
		Style.Text(text)
	elseif not HasStateFonts(held) then
		Style.Text(text)
	end
end

function Style.Text(text, role, colorName, size)
	if LabelOff(text) then
		return text
	end
	if role then
		sizes[text] = size
	end
	role = role or roles[text] or "body"
	roles[text] = role
	local wanted = sizes[text]
	local section = role == "caps" and type(wanted) ~= "function" and Widgets.Readability("sectionHeadings")
	if section then
		wanted = 10 * K.Theme.FontScale() * Style.Setting("text", "size")
		colorName = "capsGold"
	end
	if type(wanted) == "function" then
		wanted = wanted()
	end
	local held = LiveHeld(text)
	if held then
		Remember(text, held)
	end
	if not Style.ApplyFont(text, role, wanted, true) then
		text:SetFontObject(FALLBACK_FONT)
	end
	if colorName then
		Widgets.TextColor(text, colorName)
		if section then text:SetTextColor(Tokens.Color("capsGold")) end
	end
	FitButtonFont(text)
	return text
end

function Style.Title(text, colorName, role)
	if role then
		Style.Text(text, role, colorName or "textEmphasis")
	else
		Style.Text(text, "caps", colorName or "capsGold", function()
			return math.max(Tokens.Size("caps"), Widgets.CAPS_SIZE * K.Theme.FontScale()) * Style.Setting("text", "size")
		end)
	end
	if type(text.SetWordWrap) == "function" then
		text:SetWordWrap(false)
	end
	return text
end

local HTML_TYPES = { "P", "H1", "H2", "H3" }
local htmls = setmetatable({}, WEAK)

local function PaintHtml(state)
	local html = state.html
	local path, size, flags = Style.FontFor(html, state.role)
	if state.units then
		size = state.units * K.Theme.FontScale() * Style.Setting("text", "size")
	end
	local r, g, b = Tokens.Color(state.color)
	for _, kind in ipairs(HTML_TYPES) do
		html:SetFont(kind, path, Widgets.FontSize(html, size), flags)
		html:SetTextColor(kind, r, g, b)
		html:SetJustifyH(kind, "LEFT")
	end
end

function Style.Html(html, role, colorName, units)
	local state = htmls[html]
	if not state then
		state = { html = html, Restyle = PaintHtml }
		htmls[html] = state
		Style.Track(state)
	end
	state.role, state.color = role or "body", colorName or "text"
	state.units = units
	PaintHtml(state)
	return html
end

function Style.Accent()
	local source = Style.Setting("accent", "source")
	if source == "custom" then
		local c = Style.Setting("accent", "color")
		return c.r, c.g, c.b
	elseif source == "class" then
		local class = Theme.Class()
		if class then
			return Theme.ClassColor(class)
		end
	end
	return Theme.Accent()
end

function Style.TintAccent(region, alpha)
	local r, g, b = Style.Accent()
	region:SetVertexColor(r, g, b, alpha or 1)
end

function Style.BarTexture()
	return Style.Setting("bars", "texture")
end

function Style.ReverseFill()
	return Style.Setting("bars", "fill") == "right"
end

function Style.BarColor(r, g, b, a)
	if IsSecret(r) or IsSecret(g) or IsSecret(b) or IsSecret(a) then
		return r, g, b, a
	end
	local source = Style.Setting("bars", "color")
	if source == "custom" then
		local c = Style.Setting("bars", "customColor")
		return c.r, c.g, c.b, a
	elseif source == "class" then
		local class = Theme.Class()
		local cr, cg, cb
		if class then
			cr, cg, cb = Theme.ClassColor(class)
		else
			cr, cg, cb = Theme.Accent()
		end
		return cr, cg, cb, a
	end
	if IsUnit(r) and IsUnit(g) and IsUnit(b) then
		local br, bg, bb = Theme.Brighten(r, g, b)
		return br, bg, bb, a
	end
	if r == nil then
		local nr, ng, nb = Tokens.Color("neutral")
		return nr, ng, nb, a
	end
	return r, g, b, a
end

local function SetColor(bar, state)
	if state.accent then
		local r, g, b = Style.Accent()
		bar:SetStatusBarColor(Style.BarColor(r, g, b, 1))
		return
	end
	bar:SetStatusBarColor(Style.BarColor(state.r, state.g, state.b, state.a))
end

local function PaintBar(bar, state)
	painting = true
	local ok, err = pcall(SetColor, bar, state)
	painting = false
	if not ok then
		Log("a bar colour could not be set: " .. tostring(err))
	end
end

function Style.StatusBar(bar, opts)
	local state = bars[bar]
	if not state then
		state = {}
		bars[bar] = state
		if type(bar.GetStatusBarColor) == "function" then
			state.r, state.g, state.b, state.a = bar:GetStatusBarColor()
		end
		hooksecurefunc(bar, "SetStatusBarColor", function(self, r, g, b, a)
			if painting then
				return
			end
			state.r, state.g, state.b, state.a = r, g, b, a
			PaintBar(self, state)
		end)
	end
	if type(opts) == "table" and opts.accent ~= nil then
		state.accent = opts.accent == true
	end
	bar:SetStatusBarTexture(Style.BarTexture())
	bar:SetReverseFill(Style.ReverseFill())
	PaintBar(bar, state)
	return bar
end

function Style.Track(object)
	if not tracked[object] then
		tracked[object] = true
		trackCount = trackCount + 1
		trackOrder[trackCount] = object
	end
	return object
end

local SWEEP_DEPTH = 10
local SWEEP_ROLE = "body"
local YELLOW_MIN_R, YELLOW_MIN_G, YELLOW_MAX_G, YELLOW_MAX_B = 0.9, 0.7, 0.95, 0.25
local SWEEP_COLOR = "text"
local swept = setmetatable({}, WEAK)

local function IsFontString(region)
	return type(region) == "table" and not Forbidden(region) and type(region.GetObjectType) == "function" and region:GetObjectType() == "FontString"
end

local kitFaces

local function IsKitFace(path)
	if type(path) ~= "string" then
		return false
	end
	if not kitFaces then
		kitFaces = {}
		for _, kind in ipairs({ "font", "fontSet" }) do
			for _, face in ipairs(Tokens.MediaList(kind)) do
				kitFaces[face.path] = true
			end
		end
	end
	return kitFaces[path] == true or path == Style.Setting("text", "font")
end

local function IsBlizzardYellow(r, g, b)
	return IsUnit(r) and IsUnit(g) and IsUnit(b) and r >= YELLOW_MIN_R and g >= YELLOW_MIN_G and g <= YELLOW_MAX_G and b <= YELLOW_MAX_B
end

local caps = setmetatable({}, WEAK)

local function PaintSwept(text, entry)
	if entry.busy or LabelOff(text) then
		return
	end
	entry.busy = true
	local _, minimum = Style.Font(SWEEP_ROLE)
	local size = entry.size and entry.size * Style.Setting("text", "size") or nil
	if size == nil or size < minimum then
		size = minimum
	end
	if caps[text] and size > caps[text] then
		size = caps[text]
	end
	local ok, err = pcall(Style.ApplyFont, text, SWEEP_ROLE, size)
	if ok and err == false then
		pcall(text.SetFontObject, text, FALLBACK_FONT)
	elseif not ok then
		Log("a swept text could not take the skin face: " .. tostring(err))
	end
	entry.busy = false
	FitButtonFont(text)
end

local function RecolorSwept(text, entry, r, g, b)
	if entry.busy or LabelOff(text) then
		return
	end
	if r == nil or IsBlizzardYellow(r, g, b) then
		entry.busy = true
		pcall(Widgets.TextColor, text, SWEEP_COLOR)
		entry.busy = false
	end
end

local function OnSweptFontObject(text)
	local entry = swept[text]
	if entry and not entry.busy then
		PaintSwept(text, entry)
		local r, g, b = text:GetTextColor()
		RecolorSwept(text, entry, r, g, b)
	end
end

local function OnSweptColor(text, r, g, b)
	local entry = swept[text]
	if entry then
		RecolorSwept(text, entry, r, g, b)
	end
end

local function SweepText(text, otherAddon)
	if pending[text] then
		pending[text] = nil
		if swept[text] then
			PaintSwept(text, swept[text])
			return false
		elseif roles[text] then
			Style.Text(text)
			return false
		end
	end
	if swept[text] or roles[text] or LabelOff(text) then
		return false
	end
	local path, size, flags = text:GetFont()
	if IsSecret(path) or (not otherAddon and IsKitFace(path)) then
		return false
	end
	if IsSecret(size) or type(size) ~= "number" then
		size = nil
	end
	local entry = { size = size }
	if otherAddon then
		if size == nil or IsSecret(flags) then return false end
		local face = Style.Font(SWEEP_ROLE)
		pcall(text.SetFont, text, face, size, flags)
	else
		swept[text] = entry
		PaintSwept(text, entry)
	end
	local r, g, b = text:GetTextColor()
	RecolorSwept(text, entry, r, g, b)
	if not otherAddon then
		hooksecurefunc(text, "SetFontObject", OnSweptFontObject)
		hooksecurefunc(text, "SetTextColor", OnSweptColor)
	end
	return true
end

local function SweepRegion(region, otherAddon)
	return IsFontString(region) and SweepText(region, otherAddon)
end

local function SweepFrame(frame, skip, depth, otherAddon)
	if depth > SWEEP_DEPTH or (skip and skip[frame]) or Forbidden(frame) then
		return 0
	end
	if type(frame.GetSourceLocation) == "function" then
		local source = frame:GetSourceLocation()
		local addon = not IsSecret(source) and type(source) == "string" and source:match("[/\\]AddOns[/\\]([^/\\]+)")
		otherAddon = otherAddon or (addon and not addon:match("^Blizzard_") and not addon:match("^KstyleUI"))
	end
	if otherAddon and K.Store.Module(MODULE).restyleAddons == false then return 0 end
	local count = 0
	if type(frame.GetRegions) == "function" then
		for _, region in ipairs({ frame:GetRegions() }) do
			local ok, took = K.Call(SweepRegion, region, otherAddon)
			if ok and took then
				count = count + 1
			end
		end
	end
	if type(frame.GetChildren) == "function" then
		for _, child in ipairs({ frame:GetChildren() }) do
			if type(child) == "table" and not Style.SkipsChild(frame, child) then
				count = count + SweepFrame(child, skip, depth + 1, otherAddon)
			end
		end
	end
	return count
end

local function SweepAgainOnShow(frame)
	local entry = swept[frame]
	if entry and (owners[frame] == nil or IsOn(frame)) then
		Style.Sweep(frame, { skip = entry.skip })
	end
end

function Style.Sweep(frame, opts)
	if type(frame) ~= "table" then
		return 0
	end
	opts = opts or {}
	local ok, count = pcall(SweepFrame, frame, opts.skip, 1)
	if not ok then
		Log("a text sweep stopped: " .. tostring(count))
		return 0
	end
	if opts.onShow and not Forbidden(frame) and type(frame.HookScript) == "function" and not swept[frame] then
		swept[frame] = { skip = opts.skip }
		frame:HookScript("OnShow", SweepAgainOnShow)
	end
	if opts.onShow and opts.active and not Forbidden(frame) then
		Style.Own(frame, opts.active)
	end
	return count
end

function Style.IsSwept(text)
	return swept[text] ~= nil
end

function Style.KeepPitch(text)
	kept[text] = true
	text:SetSpacing(0)
end

function Style.MetricText(text, title, cap)
	if LabelOff(text) then
		return
	end
	local role = roles[text]
	if kept[text] or not title and (role == "number" or role == "caps" or role == "display") then
		return
	end
	local units = title and 16 or role == "caption" and 12 or 13
	caps[text] = cap or caps[text]
	cap = caps[text]
	local entry = swept[text]
	if entry then
		entry.size = units * K.Theme.FontScale()
		PaintSwept(text, entry)
	else
		Style.Text(text, role or "body", nil, function()
			return math.min(units * K.Theme.FontScale() * Style.Setting("text", "size"), cap or math.huge)
		end)
	end
	if type(text.SetSpacing) == "function" then
		text:SetSpacing(cap and 0 or math.max(0, Widgets.Snap(text, 16 * K.Theme.FontScale()) - Widgets.LineHeight(text)))
	end
	local held = LiveHeld(text)
	if held then
		MatchStateFonts(text, held)
	end
end

local function Repaint(text)
	local entry = swept[text]
	if entry then
		PaintSwept(text, entry)
	else
		Style.Text(text)
	end
end

local function GiveBackOnce(held)
	if givenBack[held] or giving[held] then
		return
	end
	giving[held] = true
	local ok, done = K.Call(GiveBackStateFonts, held)
	giving[held] = nil
	givenBack[held] = ok and done or nil
end

local function SyncHeld(held)
	if not IsOn(held.owner) then
		GiveBackOnce(held)
		if not IsOn(held.owner) then
			return
		end
	end
	givenBack[held] = nil
	local text = held.button:GetFontString()
	if type(text) == "table" and (text ~= held.text or not HasStateFonts(held)) then
		Repaint(text)
	end
end

function Style.SyncButtonFonts()
	for _, held in pairs(heldButtons) do
		K.Call(SyncHeld, held)
	end
end

local function RestyleSwept(text, entry)
	if IsFontString(text) then
		PaintSwept(text, entry)
	end
end

function Style.RestyleAll()
	for text in pairs(roles) do
		K.Call(Style.Text, text)
	end
	for text, entry in pairs(swept) do
		K.Call(RestyleSwept, text, entry)
	end
	for bar in pairs(bars) do
		K.Call(Style.StatusBar, bar)
	end
	for i = 1, trackCount do
		local object = trackOrder[i]
		if object then K.Call(object.Restyle, object) end
	end
end

local function FontOptions()
	local list = { { value = FOLLOW, label = L["Interface font"] } }
	for _, option in ipairs(Widgets.MediaOptions("font")) do
		list[#list + 1] = option
	end
	return list
end

Style.SIZE_MIN, Style.SIZE_MAX, Style.SIZE_STEP = SIZE_MIN, SIZE_MAX, SIZE_STEP
Style.BUTTON_TEXT_COLORS = BUTTON_TEXT_COLORS

function Style.Rows()
	return {
		{ type = "header", label = L["Text"] },
		{
			type = "dropdown", key = "text.font", label = L["Font"], options = FontOptions,
			help = L["The font of skinned window titles, headers and lists."],
		},
		{
			type = "slider", key = "text.size", label = L["Text size"], min = SIZE_MIN, max = SIZE_MAX, step = SIZE_STEP,
			help = L["Makes the text in skinned windows larger or smaller."],
		},
		{
			type = "dropdown", key = "text.outline", label = L["Text edge"],
			options = {
				{ value = "shadow", label = L["Soft shadow"] },
				{ value = "outline", label = L["Thin outline"] },
				{ value = "thick", label = L["Thick outline"] },
			},
			help = L["A soft shadow or an outline behind skinned text."],
		},
		{ type = "header", label = L["Bars"] },
		{
			type = "texture", key = "bars.texture", label = L["Bar texture"],
			help = L["The fill of reputation, currency and quest progress bars."],
		},
		{
			type = "dropdown", key = "bars.color", label = L["Bar colour"],
			options = {
				{ value = "reaction", label = L["Standing or reaction"] },
				{ value = "class", label = L["Class colour"] },
				{ value = "custom", label = L["Custom colour"] },
			},
			help = L["Colours bars by their standing, by your class, or with one colour."],
		},
		{
			type = "color", key = "bars.customColor", label = L["Custom bar colour"],
			help = L["The bar colour when Bar colour is set to custom."],
			showWhen = function(s)
				return type(s.bars) == "table" and s.bars.color == "custom"
			end,
		},
		{
			type = "dropdown", key = "bars.fill", label = L["Bar fill direction"],
			options = {
				{ value = "left", label = L["Left to right"] },
				{ value = "right", label = L["Right to left"] },
			},
			help = L["Which end skinned bars fill from."],
		},
		{ type = "header", label = L["Accent"] },
		{
			type = "dropdown", key = "accent.source", label = L["Accent colour"],
			options = {
				{ value = FOLLOW, label = L["Interface accent"] },
				{ value = "class", label = L["Class colour"] },
				{ value = "custom", label = L["Custom colour"] },
			},
			help = L["The colour of selected tabs, headers and hairlines in skinned windows."],
		},
		{
			type = "color", key = "accent.color", label = L["Custom accent"],
			help = L["The accent when Accent colour is set to custom."],
			showWhen = function(s)
				return type(s.accent) == "table" and s.accent.source == "custom"
			end,
		},
		{ type = "header", label = L["Cards"] },
		{
			type = "toggle", key = "cards.line", label = L["Thin-line cards"],
			help = L["Bare quest and guide cards in the thin-line frames' faces. Birg turns it on."],
		},
	}
end
