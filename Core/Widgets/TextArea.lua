-- TextArea.lua: the multi-line text field, a raised tile with a scrolling edit box, the kit's slim scroll bar, a read-only mode and select-all.
local _, ns = ...

local Widgets = ns.Widgets
local Tokens, Scale = ns.Tokens, ns.Scale
local Bar = Widgets.SlimBar
local Plain = Bar.Plain
local max = math.max

local DEFAULT_WIDTH, DEFAULT_HEIGHT = 300, 160
local WHEEL_LINES = 3

local Area = {}
Area.GetOffset, Area.ScrollTo = Bar.GetOffset, Bar.ScrollTo

local function ViewHeight(self)
	return max(0, Plain(self.scroll:GetHeight(), 0))
end

local function LineHeight(self)
	local _, size = self.box:GetFont()
	return Plain(size, Tokens.Size("body")) + Tokens.Size("gapTiny")
end

function Area:GetMaxOffset()
	return max(0, Plain(self.scroll:GetVerticalScrollRange(), 0))
end

function Area:SetOffset(offset)
	self.offset = offset
	self.scroll:SetVerticalScroll(offset)
	self:PaintBar()
end

function Area:ScrollToBottom(instant)
	self:ScrollTo(self:GetMaxOffset(), instant)
end

function Area:Scroll(delta)
	local step = LineHeight(self) * WHEEL_LINES * (delta > 0 and -1 or 1)
	self:ScrollTo((self.target or self.offset) + step)
end

function Area:PaintBar()
	local view, range = ViewHeight(self), self:GetMaxOffset()
	Bar.Paint(self, view, range, view + range)
end

function Area:Paint()
	self.chrome:SetEdgeRGBA(Widgets.MixTokens("edgeInner", 1, "accent", 1, self.focused and 1 or 0))
	self:PaintBar()
end

function Area:Refresh()
	local maxOffset = self:GetMaxOffset()
	if self.offset > maxOffset or (self.target or 0) > maxOffset then
		self:ScrollTo(maxOffset, true)
	end
	self:PaintBar()
end

local function Put(box, text)
	if Widgets.IsSecret(text) then
		box:SetText(text)
	elseif type(text) == "string" then
		box:SetText(text)
	else
		box:SetText("")
	end
end

function Area:SetText(text)
	self.text = text
	Put(self.box, text)
	self:Refresh()
end

function Area:GetText()
	return self.box:GetText()
end

function Area:SetReadOnly(on)
	self.readOnly = on and true or false
	self.text = self.box:GetText()
end

function Area:SelectAll()
	self.box:SetFocus()
	self.box:HighlightText()
end

local function Fit(self)
	local opts = self.opts
	local pad = Widgets.Snap(self, Tokens.Size("gapMedium"))
	local barSpace = Bar.Space(self)
	local width = Plain(self:GetWidth(), opts.width or DEFAULT_WIDTH)
	local height = Plain(self:GetHeight(), opts.height or DEFAULT_HEIGHT)
	Widgets.Size(self.box, max(1, width - 2 * pad - barSpace), max(1, height - 2 * pad))
end

function Area:Restyle()
	local opts = self.opts
	if (opts.width and opts.height) or Plain(self:GetWidth(), 0) <= 0 or Plain(self:GetHeight(), 0) <= 0 then
		Widgets.Size(self, opts.width or DEFAULT_WIDTH, opts.height or DEFAULT_HEIGHT)
	end
	local pad = Widgets.Snap(self, Tokens.Size("gapMedium"))
	self.scroll:ClearAllPoints()
	self.scroll:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -pad)
	self.scroll:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -(pad + Bar.Space(self)), pad)
	Fit(self)
	Bar.Place(self, Tokens.Size("gapSmall"), -pad, pad)
	self:Paint()
end

local function OnTextChanged(box, userInput)
	local self = box.area
	if userInput and self.readOnly then
		Put(box, self.text)
		box:HighlightText()
		return
	end
	self.text = box:GetText()
	self:Refresh()
	local onChange = self.opts.onChange
	if onChange then
		ns.Call(onChange, box:GetText(), self, userInput)
	end
end

local function OnCursorChanged(box, _, y, _, height)
	local self = box.area
	y, height = Plain(y, nil), Plain(height, 0)
	if not y then
		return
	end
	local top = -y
	local view = ViewHeight(self)
	local offset = self.target or self.offset
	if top < offset then
		self:ScrollTo(top, true)
	elseif top + height > offset + view then
		self:ScrollTo(top + height - view, true)
	end
end

function Widgets.TextArea(parent, opts)
	opts = opts or {}
	local area = CreateFrame("Frame", opts.name, parent or Scale.Root())
	for k, fn in pairs(Area) do
		area[k] = fn
	end
	area.opts = opts
	area.offset = 0
	area.readOnly = opts.readOnly == true
	area.chrome = Widgets.Chrome(area, { shape = "tile", fill = "buttonFill", shadow = false })
	area.scroll = CreateFrame("ScrollFrame", nil, area)
	area.scroll:SetClipsChildren(true)
	area.box = CreateFrame("EditBox", nil, area.scroll)
	area.box.area = area
	area.box:SetMultiLine(true)
	area.box:SetAutoFocus(false)
	if opts.maxLetters then
		area.box:SetMaxLetters(opts.maxLetters)
	end
	Widgets.StyleText(area.box, "body")
	area.box:SetTextColor(Tokens.Color("textEmphasis"))
	area.scroll:SetScrollChild(area.box)
	area.box:HookScript("OnTextChanged", OnTextChanged)
	area.box:HookScript("OnCursorChanged", OnCursorChanged)
	area.box:HookScript("OnEscapePressed", function(box)
		box:ClearFocus()
	end)
	area.box:HookScript("OnEditFocusGained", function(box)
		box.area.focused = true
		box.area:Paint()
	end)
	area.box:HookScript("OnEditFocusLost", function(box)
		box.area.focused = false
		box.area:Paint()
	end)
	Bar.New(area)
	area:EnableMouse(true)
	area:SetScript("OnMouseDown", function(self)
		self.box:SetFocus()
	end)
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(self, delta)
		self:Scroll(delta)
	end)
	area:HookScript("OnSizeChanged", function(self)
		Fit(self)
		self:Refresh()
	end)
	area:Restyle()
	if opts.text ~= nil then
		area:SetText(opts.text)
	end
	return Widgets.Track(area)
end
