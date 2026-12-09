-- StatusBar.lua: the status bar, with a texture, a background framed by a dark keyline or the square bar edge (a black pixel, then one of 45 percent black, round a dark track) that bordered bars and skinned Blizzard bars share, an optional spark and sheen, the thin-line finish (SetLine), and values that only reach the engine's setters.
local _, ns = ...

local Widgets = ns.Widgets
local Tokens, Scale, Motion = ns.Tokens, ns.Scale, ns.Motion
local min = math.min

local DEFAULT_TEXTURE = "Flat"
local SPARK_WIDTH = 10
local SPARK_HEIGHT_SHARE = 1.8
local SPARK_ALPHA = 0.8
local SHEEN_WIDTH = 28
local SHEEN_ALPHA = 0.35
local KEYLINE = "edgeOuter"
local KEYLINE_SUBLEVEL = -1
local LIT_ALPHA = 0.3
local LIT_SUBLEVEL = 6
local SHADE_ALPHA = 0.28
local SHADE_SUBLEVEL = 5
local EDGE_SOFT_SUBLEVEL, EDGE_HARD_SUBLEVEL, EDGE_TRACK_SUBLEVEL = -8, -7, -6
local GLASS_LIGHT, GLASS_DEPTH, GLASS_RIM_LIT, GLASS_RIM_LOW = 0.24, 0.3, 0.4, 0.45
local GLASS_MIN_PIXELS, GLASS_RIM_PIXELS = 3, 6
local GLASS_SUBLEVEL, GLASS_RIM_SUBLEVEL = 6, 7
local GLASS_SIDES = {
	[false] = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT", 0, -1, "SetHeight", "VERTICAL", 1, 2 },
	[true] = { "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT", 1, 0, "SetWidth", "HORIZONTAL", 2, 1 },
}

local SPARK_EDGE = {
	HORIZONTAL = { normal = "RIGHT", reverse = "LEFT" },
	VERTICAL = { normal = "TOP", reverse = "BOTTOM" },
}

local COLOR_CHANNELS = 4
local EDGE_PIXELS = 2
local EDGE_FULL_PIXELS = 8
local EDGE_THIN_PIXELS = 5
local EDGE_MIN_FILL = 3
local BACKING_ALPHA = 0.64
local CURSOR_SUBLEVEL = 3
local RAMP_KINDS = {
	plate = { { 208 / 195, 74 / 67, 67 / 61 }, { 179 / 195, 59 / 67, 54 / 61 } },
	health = { { 46 / 44, 109 / 105, 213 / 204 }, { 41 / 44, 98 / 105, 192 / 204 } },
	target = { { 208 / 197, 74 / 68, 67 / 62 }, { 179 / 197, 58 / 68, 53 / 62 } },
	power = { { 62 / 61, 62 / 61, 242 / 236 }, { 57 / 61, 57 / 61, 221 / 236 } },
}

local TEXTURE_PATHS = {}
for _, item in ipairs(Tokens.MediaList("statusbar")) do
	TEXTURE_PATHS[item.key] = item.path
end

local function ResolveTexture(key)
	key = key or DEFAULT_TEXTURE
	return TEXTURE_PATHS[key] or key
end

local function Interpolation()
	local enum = Enum and Enum.StatusBarInterpolation
	return enum and enum.ExponentialEaseOut
end

local Bar = {}

local function Shade(texture, alpha)
	if type(texture.SetGradient) ~= "function" or type(CreateColor) ~= "function" then
		texture:Hide()
		Widgets.LogOnce("bar-shade", "Texture:SetGradient or CreateColor is missing; bars draw without their shade")
		return
	end
	local r, g, b = Tokens.Color("black")
	texture:SetGradient("VERTICAL", CreateColor(r, g, b, alpha or SHADE_ALPHA), CreateColor(r, g, b, 0))
end

local Edge = {}
Edge.__index = Edge
local barEdges = setmetatable({}, { __mode = "k" })

local function Frame(region, target, outset, farX, farY)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", target, "TOPLEFT", -outset, outset)
	region:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", outset + farX, -outset - farY)
end

function Edge:Restyle()
	local target = self.target
	local px = Widgets.Border(target)
	local farX, farY = Widgets.Remainder(target)
	farX, farY = farX * px, farY * px
	Frame(self.soft, target, 2 * px, farX, farY)
	Widgets.Tint(self.soft, "barEdgeSoft")
	Frame(self.hard, target, px, farX, farY)
	Widgets.Tint(self.hard, "black")
	Frame(self.track, target, 0, farX, farY)
	Widgets.Tint(self.track, "barTrack")
	if self.glass then
		Bar.PlaceGlass(self, target)
	end
end

function Edge:SetShown(shown)
	self.soft:SetShown(shown)
	self.hard:SetShown(shown)
	self.track:SetShown(shown)
end

local function EdgeTexture(target, sublevel, layer)
	local texture = Widgets.Crisp(target:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel))
	texture:SetColorTexture(Tokens.Color("white"))
	return texture
end

function Widgets.BarEdge(target, noTrack, glass)
	local edge = barEdges[target]
	if edge then
		edge:Restyle()
		return edge
	end
	glass = glass and type(target.GetOrientation) == "function" and type(target.GetStatusBarTexture) == "function"
	edge = setmetatable({
		target = target,
		glass = glass and {} or nil,
		glassMode = glass and "full" or nil,
		soft = EdgeTexture(target, EDGE_SOFT_SUBLEVEL),
		hard = EdgeTexture(target, EDGE_HARD_SUBLEVEL),
		track = EdgeTexture(target, EDGE_TRACK_SUBLEVEL),
	}, Edge)
	edge.regions = { [edge.soft] = true, [edge.hard] = true, [edge.track] = true }
	barEdges[target] = edge
	if noTrack then return edge end
	edge:Restyle()
	target:HookScript("OnSizeChanged", function()
		edge:Restyle()
	end)
	return Widgets.Track(edge)
end

function Bar:SetBarValue(value)
	local interpolation = self.smooth and Interpolation()
	if interpolation then
		self:SetValue(value, interpolation)
	else
		self:SetValue(value)
	end
end

function Bar:SetBarRange(low, high)
	self:SetMinMaxValues(low, high)
end

function Bar:SetBarDuration(duration)
	if type(self.SetTimerDuration) ~= "function" then
		Widgets.LogOnce("bar-timer", "StatusBar:SetTimerDuration is missing; the timer bar is not shown")
		return false
	end
	self:SetTimerDuration(duration)
	return true
end

function Bar:Paint()
	local c = self.colorRGBA
	if self.ownColor then
		self:SetStatusBarColor(unpack(c, 1, c.n))
	else
		self:SetStatusBarColor(Tokens.Color(self.colorName))
	end
	if self.background then
		Widgets.Tint(self.background, self.backgroundName)
	end
	if self.spark then
		self.spark:SetVertexColor(Widgets.Rgba("textHover", SPARK_ALPHA))
	end
	if self.sheen then
		self.sheen:SetVertexColor(Widgets.Rgba("textHover", SHEEN_ALPHA))
	end
	if self.lit and not self.glassOn then
		self.lit:SetVertexColor(Widgets.Rgba("white", self.litAlpha or LIT_ALPHA))
	end
end

function Bar:SetLitShade(lit, shade)
	if not (self.lit and self.shade) then
		return
	end
	self.litAlpha, self.shadeAlpha = lit, shade
	if not self.glassOn then
		Shade(self.shade, shade)
	end
	self:Paint()
end

local function Clamp01(value)
	if value < 0 then
		return 0
	end
	if value > 1 then
		return 1
	end
	return value
end

function Widgets.FillRamp(r, g, b, kind)
	if Widgets.IsSecret(r) or Widgets.IsSecret(g) or Widgets.IsSecret(b) or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
		return nil
	end
	local ratio = RAMP_KINDS[kind] or RAMP_KINDS.plate
	local top, bottom = ratio[1], ratio[2]
	return Clamp01(r * top[1]), Clamp01(g * top[2]), Clamp01(b * top[3]),
		Clamp01(r * bottom[1]), Clamp01(g * bottom[2]), Clamp01(b * bottom[3])
end

local function WriteColor(color, r, g, b, a)
	if type(color.SetRGBA) == "function" then
		color:SetRGBA(r, g, b, a)
	else
		color.r, color.g, color.b, color.a = r, g, b, a
	end
	return color
end

function Bar:RampColors()
	local colors = self.rampColors
	if colors or type(CreateColor) ~= "function" then
		return colors
	end
	local wr, wg, wb, wa = Tokens.Color("white")
	colors = { CreateColor(wr, wg, wb, wa), CreateColor(wr, wg, wb, wa), CreateColor(wr, wg, wb, wa) }
	self.rampColors = colors
	return colors
end

function Bar:FlatTexture()
	local path = self.texturePath
	if type(path) ~= "string" then
		return false
	end
	local flat = Tokens.Texture("barFlat")
	return path == flat
end

local function CrossPixels(self, vertical)
	local span = vertical and self:GetWidth() or self:GetHeight()
	local unit = Scale.Pixel(1) / Widgets.ScaleFactor(self)
	if type(span) ~= "number" or Widgets.IsSecret(span) or span <= 0 or type(unit) ~= "number" or unit <= 0 then
		return nil
	end
	return span / unit
end

function Bar:EdgeThickness()
	local pixels = CrossPixels(self, self.vertical)
	if not pixels then
		return EDGE_PIXELS
	end
	local edge = 0
	local band = pixels + 0.001
	if band >= EDGE_FULL_PIXELS then
		edge = EDGE_PIXELS
	elseif band >= EDGE_THIN_PIXELS then
		edge = 1
	end
	while edge > 0 and band - edge * 2 < EDGE_MIN_FILL do
		edge = edge - 1
	end
	return edge
end

function Bar:EdgeLine()
	return math.min(self:EdgeThickness(), self.edgeMax or EDGE_PIXELS)
end

local glassColors

local function Waits(edge, bar)
	if type(bar.IsProtected) == "function" and not Widgets.MayMove(bar) then
		if not edge.queued then
			edge.queued = true
			ns.Combat.Queue(function()
				edge.queued = nil
				edge:Restyle()
			end)
		end
		return true
	end
	local shown = bar:IsVisible()
	if Widgets.IsSecret(shown) or shown then
		return false
	end
	if not edge.hooked then
		edge.hooked = true
		bar:HookScript("OnShow", function()
			if not edge.glass[1] then
				edge:Restyle()
			end
		end)
	end
	return true
end

local unseenGlass = setmetatable({}, { __mode = "k" })
local watchedGlass = setmetatable({}, { __mode = "k" })
local queuedGlass = setmetatable({}, { __mode = "k" })

local function PlaceUnseenGlass(self, bar)
	if not unseenGlass[self] then
		return
	end
	if type(bar.IsProtected) == "function" and not Widgets.MayMove(bar) then
		if not queuedGlass[self] then
			queuedGlass[self] = true
			ns.Combat.Queue(function()
				queuedGlass[self] = nil
				PlaceUnseenGlass(self, bar)
			end)
		end
		return
	end
	self.glass.fill = nil
	Bar.PlaceGlass(self, bar)
end

local function WatchGlass(self, bar)
	local shown = bar:IsVisible()
	unseenGlass[self] = not Widgets.IsSecret(shown) and not shown or nil
	if not unseenGlass[self] or watchedGlass[self] then
		return
	end
	watchedGlass[self] = true
	bar:HookScript("OnShow", function()
		PlaceUnseenGlass(self, bar)
	end)
end

function Bar:PlaceGlass(bar)
	bar = bar or self
	local glass, on = self.glass, self.glassMode and Widgets.Readability("litBars") and type(CreateColor) == "function"
	local vertical, px, fill, pixels
	if on then
		vertical, px, fill = bar:GetOrientation() == "VERTICAL", Widgets.Border(bar), bar:GetStatusBarTexture()
		pixels = CrossPixels(bar, vertical) or self.opts and (self.opts[vertical and "width" or "height"] or Tokens.Size("buffBarHeight")) / px
		on = fill and type(fill.SetGradient) == "function" and pixels and pixels >= GLASS_MIN_PIXELS
	end
	if not on then
		unseenGlass[self] = nil
		if self.glassOn then
			self.glassOn, glass.fill = false, nil
			for i = 1, 4 do
				if glass[i] then
					glass[i]:Hide()
				end
			end
			if self.lit then
				self.lit:Show()
				self.shade:Show()
				self.lit.fill = nil
				self:PlaceLit()
				Shade(self.shade, self.shadeAlpha)
				self.lit:SetVertexColor(Widgets.Rgba("white", self.litAlpha or LIT_ALPHA))
			end
		end
		return
	end
	if self ~= bar and not glass[1] and Waits(self, bar) then
		return
	end
	if not glassColors then
		local wr, wg, wb = Tokens.Color("white")
		local kr, kg, kb = Tokens.Color("black")
		glassColors = { CreateColor(wr, wg, wb, 0), CreateColor(wr, wg, wb, GLASS_LIGHT), CreateColor(kr, kg, kb, GLASS_DEPTH), CreateColor(kr, kg, kb, 0) }
	end
	local full, inset = self.glassMode == "full", self.innerEdgeOn and self:EdgeLine() * px or 0
	for i = 1, 4 do
		if not glass[i] and (full or i % 2 == 1) then
			glass[i] = EdgeTexture(self.glassHost or bar, i < 3 and GLASS_SUBLEVEL or GLASS_RIM_SUBLEVEL, "ARTWORK")
			if self ~= bar then
				ns.Skin.Keep(glass[i])
			end
		end
	end
	self.glassOn = true
	local n = math.floor((pixels - 2 * inset / px) / 2 + 0.01)
	if glass.fill == fill and glass.inset == inset and glass.px == px and glass.n == n and glass.vertical == vertical then
		return
	end
	glass.fill, glass.inset, glass.px, glass.n, glass.vertical = fill, inset, px, n, vertical
	local near1, near2, far1, far2, x, y, size, direction, lo, hi = unpack(GLASS_SIDES[vertical])
	local light, depth, top, low, rims = glass[1], glass[2], glass[3], glass[4], 2 * n >= GLASS_RIM_PIXELS
	x, y = x * inset, y * inset
	for i = 1, 4 do
		if glass[i] then
			glass[i]:ClearAllPoints()
		end
	end
	light:Show()
	top:SetShown(rims)
	if depth then
		depth:SetShown(full)
	end
	for _, layer in ipairs({ light, top }) do
		layer:SetPoint(near1, fill, near1, x, y)
		layer:SetPoint(near2, fill, near2, x, y)
	end
	light[size](light, n * px)
	light:SetGradient(direction, glassColors[lo], glassColors[hi])
	top[size](top, px)
	Widgets.Tint(top, "white", GLASS_RIM_LIT)
	if full then
		low:SetShown(rims)
		depth:SetPoint(near1, light, far1)
		depth:SetPoint(far2, fill, far2, -x, -y)
		depth:SetGradient(direction, glassColors[lo + 2], glassColors[hi + 2])
		low:SetPoint(far1, fill, far1, -x, -y)
		low:SetPoint(far2, fill, far2, -x, -y)
		low[size](low, px)
		Widgets.Tint(low, "black", GLASS_RIM_LOW)
	end
	WatchGlass(self, bar)
end

local function Ends(visibleTop, visibleBot, tHi, tLo, span)
	return Clamp01((visibleTop * tLo - visibleBot * tHi) / span),
		Clamp01(((1 - tHi) * visibleBot - (1 - tLo) * visibleTop) / span)
end

local function Extrapolate(self, topR, topG, topB, botR, botG, botB)
	if not self.innerEdgeOn then
		return topR, topG, topB, botR, botG, botB
	end
	local height = self:GetHeight()
	local unit = Scale.Pixel(1) / Widgets.ScaleFactor(self)
	if type(height) ~= "number" or Widgets.IsSecret(height) or height <= 0 or type(unit) ~= "number" or unit <= 0 then
		return topR, topG, topB, botR, botG, botB
	end
	local pixels = height / unit
	local edge = self:EdgeLine()
	if edge <= 0 or pixels <= edge * 2 + 1 then
		return topR, topG, topB, botR, botG, botB
	end
	local tHi = (edge + 0.5) / pixels
	local tLo = (pixels - edge - 0.5) / pixels
	local span = tLo - tHi
	local hiR, loR = Ends(topR, botR, tHi, tLo, span)
	local hiG, loG = Ends(topG, botG, tHi, tLo, span)
	local hiB, loB = Ends(topB, botB, tHi, tLo, span)
	return hiR, hiG, hiB, loR, loG, loB
end

function Bar:ApplyFillRamp()
	local source = self.fillSource
	if not source then
		return
	end
	local r, g, b = source[1], source[2], source[3]
	local topR, topG, topB, botR, botG, botB = Widgets.FillRamp(r, g, b, self.rampKind)
	local texture = self:GetStatusBarTexture()
	local colors = self:RampColors()
	local canGradient = self.rampOn == true and texture and colors and type(texture.SetGradient) == "function" and self:FlatTexture()
	if not topR or not canGradient then
		if canGradient and self.fillRamped then
			texture:SetGradient("VERTICAL", colors[1], colors[1])
		elseif texture and colors and type(texture.SetGradient) == "function" and self.fillRamped then
			texture:SetGradient("VERTICAL", colors[1], colors[1])
		end
		self.fillRamped = false
		self:SetStatusBarColor(r, g, b)
		return
	end
	local wr, wg, wb, wa = Tokens.Color("white")
	self:SetStatusBarColor(wr, wg, wb, wa)
	topR, topG, topB, botR, botG, botB = Extrapolate(self, topR, topG, topB, botR, botG, botB)
	texture:SetGradient("VERTICAL", WriteColor(colors[2], botR, botG, botB, wa), WriteColor(colors[3], topR, topG, topB, wa))
	self.fillRamped = true
end

function Bar:SetFillRamp(r, g, b, kind)
	local source = self.fillSource
	if not source then
		source = {}
		self.fillSource = source
	end
	source[1], source[2], source[3] = r, g, b
	self.rampKind = kind
	self.rampOn = true
	local c = self.colorRGBA
	c.n = 3
	c[1], c[2], c[3], c[4] = r, g, b, nil
	self.ownColor = true
	self:ApplyFillRamp()
end

function Bar:PlaceInnerEdge()
	local edge = self.innerEdge
	if not edge then
		return
	end
	local thickness = self:EdgeLine()
	local px = Widgets.Snap(self, Scale.Pixel(math.max(thickness, 1)) / Widgets.ScaleFactor(self))
	local token = self.innerEdgeToken or "black"
	local show = self.innerEdgeOn == true and thickness > 0 and not self.lineOn
	for i = 1, 4 do
		Widgets.Tint(edge[i], token)
		edge[i]:SetShown(show)
	end
	if self.lit then
		self:PlaceLit()
	end
	if self.fillSource and (self.rampOn or self.fillRamped) then
		self:ApplyFillRamp()
	end
	edge[1]:ClearAllPoints()
	edge[1]:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
	edge[1]:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, 0)
	edge[1]:SetHeight(px)
	edge[2]:ClearAllPoints()
	edge[2]:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, 0)
	edge[2]:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
	edge[2]:SetHeight(px)
	edge[3]:ClearAllPoints()
	edge[3]:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -px)
	edge[3]:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, px)
	edge[3]:SetWidth(px)
	edge[4]:ClearAllPoints()
	edge[4]:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -px)
	edge[4]:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, px)
	edge[4]:SetWidth(px)
end

function Bar:SetInnerEdge(on, token)
	if on and not self.innerEdge then
		local edge = {}
		for i = 1, 4 do
			local texture = Widgets.Crisp(self:CreateTexture(nil, "OVERLAY", nil, 2))
			texture:SetColorTexture(Tokens.Color("white"))
			edge[i] = texture
		end
		self.innerEdge = edge
	end
	self.innerEdgeOn = on == true
	if token then
		self.innerEdgeToken = token
	end
	self:PlaceInnerEdge()
	self:PlaceGlass()
end

function Bar:PlaceBacking()
	local backing = self.backing
	if not backing then
		return
	end
	backing:ClearAllPoints()
	backing:SetAllPoints(self)
	Widgets.Tint(backing, "black", BACKING_ALPHA)
	backing:SetShown(self.backingOn == true and not self.lineOn)
end

function Bar:SetTrackBacking(on)
	on = on == true
	if on and not self.backing then
		local texture = Widgets.Crisp(self:CreateTexture(nil, "BACKGROUND", nil, KEYLINE_SUBLEVEL))
		texture:SetColorTexture(Tokens.Color("white"))
		self.backing = texture
	end
	self.backingOn = on
	self:PlaceBacking()
end

function Bar:SetBarColor(...)
	local c = self.colorRGBA
	c.n = min(select("#", ...), COLOR_CHANNELS)
	c[1], c[2], c[3], c[4] = ...
	self.ownColor = true
	if self.rampOn then
		self:SetFillRamp(c[1], c[2], c[3], self.rampKind)
		return
	end
	if self.fillRamped then
		self:ApplyFillRamp()
	end
	self:Paint()
end

function Bar:SetFillColor(r, g, b, a)
	local c = self.colorRGBA
	c[1], c[2], c[3], c[4] = r, g, b, a
	c.n = a ~= nil and 4 or 3
	self.ownColor = true
	self:SetStatusBarColor(r, g, b, a)
end

function Bar:SetColorToken(name)
	Tokens.Color(name)
	self.colorName = name
	self.ownColor = false
	self:Paint()
end

function Bar:SetBarTexture(key)
	local path = ResolveTexture(key)
	self.textureKey = key
	if path == self.texturePath then
		return
	end
	self.texturePath = path
	self:SetStatusBarTexture(path)
	if self.background then
		self.background:SetTexture(path)
	end
end

function Bar:PlaceLit()
	if self.glassOn then
		return
	end
	local lit, fill = self.lit, self:GetStatusBarTexture()
	local inset = self.innerEdgeOn and Widgets.Snap(self, Scale.Pixel(self:EdgeLine()) / Widgets.ScaleFactor(self)) or 0
	if lit.fill ~= fill or lit.inset ~= inset then
		lit.fill, lit.inset = fill, inset
		lit:ClearAllPoints()
		lit:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, -inset)
		lit:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, -inset)
		self.shade:ClearAllPoints()
		self.shade:SetPoint("TOPLEFT", fill, "TOPLEFT")
		self.shade:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
	end
	local height = Widgets.Border(self)
	if lit.height ~= height then
		lit.height = height
		lit:SetHeight(height)
	end
end

function Bar:SetSparkShown(shown)
	if self.spark then
		if self.lineKept then self.lineKept.spark = shown end
		self.spark:SetShown(shown and not self.lineOn)
	end
end

local CURSOR_POINT = {
	HORIZONTAL = { normal = { "LEFT", "RIGHT" }, reverse = { "RIGHT", "LEFT" } },
	VERTICAL = { normal = { "BOTTOM", "TOP" }, reverse = { "TOP", "BOTTOM" } },
}

local function CursorColor(bar)
	local color = bar.fillCursorColor
	if color then
		return color[1], color[2], color[3], color[4]
	end
	return Tokens.Color("white")
end

function Bar:PlaceFillCursor()
	local cursor = self.fillCursor
	if not cursor then
		return
	end
	local thickness = self:EdgeThickness()
	local show = self.fillCursorOn == true and thickness > 0 and not self.lineOn
	local fill = self:GetStatusBarTexture()
	if not show or not fill then
		cursor:Hide()
		return
	end
	local px = Widgets.Snap(self, Scale.Pixel(thickness) / Widgets.ScaleFactor(self))
	local span = self.vertical and self:GetWidth() or self:GetHeight()
	if type(span) ~= "number" or Widgets.IsSecret(span) or span <= 0 then
		span = self.opts[self.vertical and "width" or "height"] or Tokens.Size("buffBarHeight")
	end
	local interior = Widgets.Snap(self, math.max(span - 2 * px, px))
	if self.vertical then
		cursor:SetSize(interior, px)
	else
		cursor:SetSize(px, interior)
	end
	local reverse = self:GetReverseFill()
	reverse = not Widgets.IsSecret(reverse) and reverse == true
	local points = CURSOR_POINT[self.vertical and "VERTICAL" or "HORIZONTAL"][reverse and "reverse" or "normal"]
	cursor:ClearAllPoints()
	cursor:SetPoint(points[1], fill, points[2])
	cursor:SetColorTexture(CursorColor(self))
	Widgets.Tint(cursor, "white")
	cursor:Show()
end

function Bar:SetFillCursor(on)
	if on and not self.fillCursor then
		local clip = CreateFrame("Frame", nil, self)
		clip:SetAllPoints(self)
		clip:SetClipsChildren(true)
		local cursor = Widgets.Crisp(clip:CreateTexture(nil, "OVERLAY", nil, CURSOR_SUBLEVEL))
		cursor:SetColorTexture(CursorColor(self))
		self.fillCursorClip, self.fillCursor = clip, cursor
	end
	self.fillCursorOn = on == true
	self:PlaceFillCursor()
end

function Bar:SetFillCursorColor(r, g, b, a)
	self.fillCursorColor = r and { r, g, b, a or 1 } or nil
	if self.fillCursor then
		self.fillCursor:SetColorTexture(CursorColor(self))
	end
end

local function SheenDistance(self)
	local width = self:GetWidth()
	if type(width) ~= "number" or Widgets.IsSecret(width) then
		width = self.opts.width or Tokens.Size("buffBarWidth")
	end
	return width + 2 * Widgets.Snap(self, SHEEN_WIDTH)
end

function Bar:PlaySheen(loop)
	if not self.sheenAnim or not Motion.Slides() or self.lineOn then
		return
	end
	self.sheenMove:SetOffset(SheenDistance(self), 0)
	self.sheenAnim:SetLooping(loop and "REPEAT" or "NONE")
	self.sheenAnim:Stop()
	self.sheen:Show()
	self.sheenAnim:Play()
	self.sheenLooping = loop and true or false
end

function Bar:StopSheen()
	if self.sheenAnim then
		self.sheenAnim:Stop()
		self.sheen:Hide()
		self.sheenLooping = false
	end
end

local function Bare(self)
	if self.keyline then self.keyline:Hide() end
	if self.barEdge then self.barEdge:SetShown(false) end
	if self.lit then
		self.lit:Hide()
		self.shade:Hide()
	end
	if self.spark then self.spark:Hide() end
	if self.sheen then self:StopSheen() end
end

local EDGE_REGIONS = { "soft", "hard", "track" }

local function ShownDecorations(self)
	local kept = { keyline = self.keyline and self.keyline:IsShown(), spark = self.spark and self.spark:IsShown() }
	if self.barEdge then
		for _, region in ipairs(EDGE_REGIONS) do kept[region] = self.barEdge[region]:IsShown() end
	end
	return kept
end

local function GiveBack(self, kept)
	if self.keyline then self.keyline:SetShown(kept.keyline) end
	if self.spark then self.spark:SetShown(kept.spark) end
	if self.barEdge then
		for _, region in ipairs(EDGE_REGIONS) do self.barEdge[region]:SetShown(kept[region]) end
	end
end

Widgets.LINE_BAR = 2

function Bar:SetLine(on)
	on = on == true
	if (self.lineOn == true) == on then
		return
	end
	self.lineOn = on
	if on then
		self.lineGlass, self.glassMode = self.glassMode, nil
		self.lineKept = ShownDecorations(self)
	else
		self.glassMode, self.lineGlass = self.lineGlass, nil
		if self.lit then
			self.lit:Show()
			self.shade:Show()
		end
		GiveBack(self, self.lineKept)
		self.lineKept = nil
	end
	self:Restyle()
end

function Bar:Restyle()
	local opts = self.opts
	Widgets.Size(self, opts.width or Tokens.Size("buffBarWidth"), opts.height or Tokens.Size("buffBarHeight"))
	local height = self:GetHeight()
	if type(height) ~= "number" or Widgets.IsSecret(height) then
		height = opts.height or Tokens.Size("buffBarHeight")
	end
	if self.spark then
		if self.vertical then
			local width = self:GetWidth()
			if type(width) ~= "number" or Widgets.IsSecret(width) then
				width = opts.width or Tokens.Size("buffBarHeight")
			end
			Widgets.Size(self.spark, width * SPARK_HEIGHT_SHARE, SPARK_WIDTH)
		else
			Widgets.Size(self.spark, SPARK_WIDTH, height * SPARK_HEIGHT_SHARE)
		end
	end
	if self.sheen then
		self.sheen:ClearAllPoints()
		self.sheen:SetPoint("TOPRIGHT", self.sheenClip, "TOPLEFT")
		self.sheen:SetPoint("BOTTOMRIGHT", self.sheenClip, "BOTTOMLEFT")
		self.sheen:SetWidth(Widgets.Snap(self, SHEEN_WIDTH))
	end
	if not Motion.Slides() then
		self:StopSheen()
	end
	if self.keyline then
		local px = Widgets.Border(self)
		self.keyline:ClearAllPoints()
		self.keyline:SetPoint("TOPLEFT", self, "TOPLEFT", -px, px)
		self.keyline:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", px, -px)
		Widgets.Tint(self.keyline, KEYLINE)
	end
	if self.lit then
		self:PlaceLit()
	end
	if self.barEdge then
		self.barEdge:Restyle()
	end
	self:Paint()
	if self.rampOn or self.fillRamped then
		self:ApplyFillRamp()
	end
	self:PlaceBacking()
	self:PlaceInnerEdge()
	self:PlaceGlass()
	self:PlaceFillCursor()
	if self.lineOn then
		Bare(self)
	end
end

function Widgets.StatusBar(parent, opts)
	opts = opts or {}
	local bar = CreateFrame("StatusBar", opts.name, parent or Scale.Root())
	for k, fn in pairs(Bar) do
		bar[k] = fn
	end
	bar.opts = opts
	bar.smooth = opts.smooth == true
	bar.colorName = opts.color or "accent"
	bar.colorRGBA = { 0, 0, 0, 0, n = 0 }
	bar.ownColor = false
	bar.glassMode = opts.glass == "light" and "light" or opts.glass ~= false and "full" or nil
	bar.glassOn = false
	Tokens.Color(bar.colorName)
	local orientation = opts.orientation or "HORIZONTAL"
	bar.vertical = orientation == "VERTICAL"
	bar:SetOrientation(orientation)
	if opts.reverse then
		bar:SetReverseFill(true)
	end
	if opts.background ~= false then
		bar.backgroundName = type(opts.background) == "string" and opts.background or "track"
		bar.background = bar:CreateTexture(nil, "BACKGROUND")
		bar.background:SetAllPoints(bar)
		if not opts.border then
			bar.keyline = EdgeTexture(bar, KEYLINE_SUBLEVEL)
		end
	end
	bar:SetBarTexture(opts.texture)
	if opts.border then
		bar.barEdge = Widgets.BarEdge(bar)
	end
	if bar.background then
		bar.lit = EdgeTexture(bar, LIT_SUBLEVEL, "ARTWORK")
		bar.shade = bar:CreateTexture(nil, "ARTWORK", nil, SHADE_SUBLEVEL)
		bar.shade:SetColorTexture(Tokens.Color("white"))
		Shade(bar.shade)
	end
	bar.glass = bar.glassMode and { nil, bar.shade, bar.lit }
	if opts.spark then
		local spark = bar:CreateTexture(nil, "OVERLAY")
		spark:SetTexture((Tokens.Texture("glow")))
		spark:SetBlendMode("ADD")
		local edges = SPARK_EDGE[orientation] or SPARK_EDGE.HORIZONTAL
		spark:SetPoint("CENTER", bar:GetStatusBarTexture(), opts.reverse and edges.reverse or edges.normal)
		bar.spark = spark
	end
	if opts.sheen then
		local clip = CreateFrame("Frame", nil, bar)
		clip:SetAllPoints(bar)
		clip:SetClipsChildren(true)
		local sheen = clip:CreateTexture(nil, "OVERLAY")
		sheen:SetTexture((Tokens.Texture("glow")))
		sheen:SetBlendMode("ADD")
		sheen:Hide()
		local anim = sheen:CreateAnimationGroup()
		local move = anim:CreateAnimation("Translation")
		move:SetDuration(Tokens.Duration("castSheen"))
		move:SetSmoothing(Tokens.Smoothing.loop)
		anim:SetScript("OnFinished", function()
			sheen:Hide()
		end)
		Motion.TrackGroup(anim)
		bar.sheenClip, bar.sheen, bar.sheenAnim, bar.sheenMove = clip, sheen, anim, move
	end
	if type(opts.min) ~= "nil" and type(opts.max) ~= "nil" then
		bar:SetBarRange(opts.min, opts.max)
	end
	if type(opts.value) ~= "nil" then
		bar:SetBarValue(opts.value)
	end
	bar:Restyle()
	return Widgets.Track(bar)
end
