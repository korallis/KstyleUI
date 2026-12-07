-- Toggle.lua: the on and off switch, a pill track whose round knob slides right and lights the accent when on.
local _, ns = ...

local Widgets = ns.Widgets
local Tokens, Scale, Motion = ns.Tokens, ns.Scale, ns.Motion

local TRACK_WIDTH = 58
local TRACK_HEIGHT = 20
local KNOB_GAP = 5
local ON_FILL_MIX = 0.65
local OLD_HEIGHT, OLD_MIX = 28, 0.3
local OFF_KNOB_LIFT = 0.63
local OFF_EDGE_ALPHA, OFF_EDGE_HOVER_ALPHA = 0.4, 0.7

local Toggle = {}

local function Metrics()
	if ns.Store.IsLoaded() and ns.Store.Module("OptionsPresentation").switches == false then
		return OLD_HEIGHT, OLD_MIX
	end
	return TRACK_HEIGHT, ON_FILL_MIX
end

local function SetOn(self, t)
	self.onT = t
	self:Paint()
end

function Toggle:GetValue()
	return self.value
end

function Toggle:SetValue(value, silent, instant)
	value = value and true or false
	local target = value and 1 or 0
	if value == self.value then
		if instant and self.onT ~= target then
			Motion.Tween(self, SetOn, target, target, 0)
		end
		return
	end
	self.value = value
	Motion.Tween(self, SetOn, self.onT or 0, target, not instant and Motion.Slides() and Tokens.Duration("hover") or 0, Tokens.Easing("move"))
	if not silent then
		Widgets.Sound(value and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
		local onChange = self.opts.onChange
		if onChange then
			ns.Call(onChange, value, self)
		end
	end
end

function Toggle:Paint()
	local height, mix = Metrics()
	local on, hover = self.onT or 0, self.hoverT or 0
	local enabled = self:IsEnabled() ~= false
	local er, eg, eb, ea = Widgets.MixTokens("white", OFF_EDGE_ALPHA, "white", OFF_EDGE_HOVER_ALPHA, enabled and hover or 0)
	local ar, ag, ab, aa = Widgets.Rgba("accent")
	Widgets.ColorSlice(self.track, Widgets.Mix(er, eg, eb, ea, ar, ag, ab, aa, on))
	Widgets.ColorSlice(self.fill, Widgets.MixTokens("surface", 1, "accent", 1, mix * on))
	self.knob:SetVertexColor(Widgets.MixTokens("text", 1, "textHover", 1, OFF_KNOB_LIFT + (1 - OFF_KNOB_LIFT) * on))
	local width = Widgets.Snap(self, TRACK_WIDTH)
	local gap = Widgets.Snap(self, KNOB_GAP)
	local knob = Widgets.Snap(self, height - 2 * KNOB_GAP)
	local x = Widgets.Snap(self, gap + (width - knob - 2 * gap) * on)
	Widgets.Point(self.knob, "LEFT", self.trackBox, "LEFT", x, 0)
	if not enabled then
		Widgets.TextColor(self.label, "textDisabled")
	else
		self.label:SetTextColor(Widgets.MixTokens("text", 1, "textHover", 1, hover))
	end
end

function Toggle:Restyle()
	local height = Metrics()
	local width = TRACK_WIDTH
	Widgets.Size(self.trackBox, width, height)
	local h = Widgets.Snap(self, height)
	local border = Widgets.Border(self)
	Widgets.LayoutPill(self.track, h)
	self.fillBox:ClearAllPoints()
	Widgets.Point(self.fillBox, "TOPLEFT", self.trackBox, "TOPLEFT", border, -border)
	Widgets.Point(self.fillBox, "BOTTOMRIGHT", self.trackBox, "BOTTOMRIGHT", -border, border)
	Widgets.LayoutPill(self.fill, h - 2 * border)
	Widgets.Size(self.knob, height - 2 * KNOB_GAP, height - 2 * KNOB_GAP)
	local labelWidth = self.label:GetText() ~= "" and (Widgets.TextWidth(self.label, 0) + Tokens.Size("gapMedium")) or 0
	Widgets.Size(self, width + labelWidth, height)
	self:Paint()
end

function Widgets.Toggle(parent, opts)
	opts = opts or {}
	local toggle = CreateFrame("Button", opts.name, parent or Scale.Root())
	for k, fn in pairs(Toggle) do
		toggle[k] = fn
	end
	toggle.opts = opts
	toggle.value = opts.value == true
	toggle.onT = toggle.value and 1 or 0
	toggle.trackBox = CreateFrame("Frame", nil, toggle)
	Widgets.Point(toggle.trackBox, "LEFT", toggle, "LEFT")
	toggle.track = Widgets.Pill(toggle.trackBox, "BORDER", 0)
	toggle.fillBox = CreateFrame("Frame", nil, toggle.trackBox)
	toggle.fill = Widgets.Pill(toggle.fillBox, "ARTWORK", 0)
	toggle.knob = toggle.fillBox:CreateTexture(nil, "OVERLAY")
	toggle.knob:SetTexture((Tokens.Texture("dot")))
	toggle.label = Widgets.Text(toggle, "body", "text")
	Widgets.Point(toggle.label, "LEFT", toggle.trackBox, "RIGHT", Widgets.Snap(toggle, Tokens.Size("gapMedium")), 0)
	Widgets.SetText(toggle.label, opts.label or "")
	toggle.onClick = function(self)
		self:SetValue(not self.value)
	end
	Widgets.HookPointer(toggle)
	if opts.tooltip and Widgets.AttachTooltip then
		Widgets.AttachTooltip(toggle, opts.tooltip)
	end
	toggle:Restyle()
	return Widgets.Track(toggle)
end

ns.Callbacks.Register("SettingChanged", "Toggle.Presentation", function(_, module, key)
	if module == "OptionsPresentation" and key == "switches" then Widgets.RestyleAll() end
end)
