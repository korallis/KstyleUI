-- Chrome.lua: the kit's chrome on cards, panels, windows, rails, sockets and bars (the sliced fill, rim, edge line, shadow and gilt ticks; the card material's grain, forged frame and brackets; the Medallions bevel and header band) and the card registry.
local _, ns = ...

local Widgets, Tokens, Scale = ns.Widgets, ns.Tokens, ns.Scale
local Kit = Widgets.ChromeKit
local NewTexture, NewSlice, MaterializeSlice, SliceCoords = Kit.NewTexture, Kit.NewSlice, Kit.MaterializeSlice, Kit.SliceCoords
local SnapIn, ReanchorRegion, MaybeUndrawn, previews = Kit.SnapIn, Kit.ReanchorRegion, Kit.MaybeUndrawn, Kit.Previews
local RINGS, SURFACE_ALPHA, TEXELS = Kit.RINGS, Kit.SURFACE_ALPHA, Widgets.TEXTURE_TEXELS
local IsSecret, PaintSlice = Widgets.IsSecret, Widgets.PaintSlice
local abs, floor, log, max, min = math.abs, math.floor, math.log, math.max, math.min

local SUBLEVEL_SHADOW, SUBLEVEL_FILL = -8, -7
local SUBLEVEL_LINE, SUBLEVEL_RIM, SUBLEVEL_GILT = -3, -2, -1
local SUBLEVEL_HEADER = -5
local BEVEL_RADIUS, BEVEL_RAMP, BEVEL_RAMP_ALPHA = 4, 3, 0.75
local HEADER_REACH, HEADER_BELOW, HEADER_DEPTH = 28, 11, 6
local BRACKET_CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }

local SHAPES = {
	panel = { radius = "radius", lines = 6, card = true, line = "edgeOuter", shadow = true },
	card = { radius = "radius", lines = 6, card = true, line = "edgeOuter", shadow = true },
	window = { radius = "radius", lines = 6, card = true, line = "edgeOuter", shadow = true },
	rail = { radius = "radius", lines = 6, card = true, line = "edgeOuter", shadow = true },
	tile = { radius = "radiusTile", lines = 3, line = "socketEdge", fill = "buttonFill" },
	socket = { radius = "radiusTile", lines = 3, line = "socketEdge", fill = "buttonFill" },
	bar = { pill = true },
}

Widgets.Cards = setmetatable({}, { __mode = "k" })
local cardOf = setmetatable({}, { __mode = "k" })

local Chrome = {}
Chrome.__index = Chrome
local CHROME_SLICES = { "shadow", "fill", "rim", "line" }
local CHROME_PIECES = { "shadow", "fill", "rim", "line", "gilt", "materialFrame", "materialEdge", "materialBrackets", "bevel", "header" }

local function NewTicks(owner)
	local ticks = {}
	for i = 1, 6 do
		ticks[i] = NewTexture(owner, "BORDER", SUBLEVEL_GILT)
		if i % 3 ~= 1 then
			Widgets.Crisp(ticks[i])
		end
	end
	return ticks
end

local function ChromeSite(owner)
	local node = owner
	while node do
		if previews[node] then return "preview" end
		if node:GetObjectType() == "AuraButton" then return "aura" end
		node = node:GetParent()
	end
end

function Widgets.Chrome(owner, opts)
	opts = opts or {}
	local shapeName = opts.shape or "panel"
	local shape = SHAPES[shapeName]
	if not shape then
		error("KstyleUI.Widgets.Chrome: shape must be panel, card, window, rail, tile, socket or bar, got " .. tostring(shapeName), 2)
	end
	local site = ChromeSite(owner)
	local c = setmetatable({
		owner = owner,
		prebuild = site ~= nil,
		onAuraButton = site == "aura",
		shape = shape,
		shapeName = shapeName,
		radius = opts.radius or opts.chamfer,
		share = opts.share,
		materialOn = opts.grain ~= false,
		popup = opts.popup == true,
		shadowOn = opts.shadow == true or (opts.shadow == nil and shape.shadow == true),
		fillName = opts.fill or shape.fill or "surface",
		steelFill = opts.steelFill,
		ownEdge = opts.edge ~= nil and opts.edge ~= "edgeInner",
		edge = { Widgets.Rgba(opts.edge or (shape.pill and "edgeBar") or "edgeInner") },
		fillColor = { 0, 0, 0, 0 },
		ownFill = false,
		proc = false,
		visible = true,
		ticksShown = false,
	}, Chrome)
	c.giltOn = shape.card and opts.gilt ~= false
	if shape.card then
		Widgets.Cards[c] = true
		cardOf[owner] = c
	end
	if opts.ornament == "crest" and Widgets.Ornament and type(owner.AttachTexture) ~= "function" then
		c.ornament = Widgets.Ornament(owner, "crest", nil, true)
		c.ornament.chrome, c.ornament.inside, c.ornament.avoid, c.ornament.span = c, opts.inside, opts.avoid, opts.span
		owner:HookScript("OnHide", function()
			c.ornament.stale = true
		end)
		if type(owner.StopMovingOrSizing) == "function" then
			hooksecurefunc(owner, "StopMovingOrSizing", function()
				c:RestyleOrnament()
			end)
		end
	end
	c:Restyle()
	if type(owner.HookScript) == "function" then
		owner:HookScript("OnShow", function()
			if not c.drawReady then
				local ready = c:Restyle()
				if ready then c:DrawSlices() end
			else
				c:Reanchor()
			end
		end)
		owner:HookScript("OnSizeChanged", function()
			c:OnSizeChanged()
		end)
	end
	if type(owner.AttachTexture) == "function" then
		return c
	end
	return Widgets.Track(c)
end

function Chrome:Build()
	if self.fill then
		return
	end
	local owner, shape = self.owner, self.shape
	local deferred = not self.prebuild and type(owner.AttachTexture) ~= "function"
	if shape.pill then
		self.fill = NewSlice(owner, "lumenShape", "BACKGROUND", SUBLEVEL_FILL, deferred)
		self.rim = NewSlice(owner, "lumenOutline", "BORDER", SUBLEVEL_RIM, deferred)
	else
		self.shadow = NewSlice(owner, "lumenShadow", "BACKGROUND", SUBLEVEL_SHADOW, deferred)
		Widgets.ColorSlice(self.shadow, Tokens.Color("shadow"))
		self.fill = NewSlice(owner, shape.card and "cardShape" or "lumenShape", "BACKGROUND", SUBLEVEL_FILL, deferred)
		self.rim = NewSlice(owner, "ringLine" .. shape.lines, "BORDER", SUBLEVEL_RIM, deferred)
		self.line = NewSlice(owner, "ringLine" .. shape.lines, "BORDER", SUBLEVEL_LINE, deferred)
		if shape.card and self.giltOn then
			self.gilt = NewTicks(owner)
			Widgets.ColorSlice(self.gilt, Tokens.Color("gilt"))
		end
	end
	if not deferred then self.drawReady = true end
end

function Chrome:DrawSlices()
	if self.released then return end
	local protected = type(self.owner.IsProtected) == "function" and self.owner:IsProtected()
	protected = IsSecret(protected) or protected == true
	local visible = self.visible and not self.released
	if visible and not protected and type(self.owner.IsVisible) == "function" then
		local shown = self.owner:IsVisible()
		visible = IsSecret(shown) or shown ~= false
	end
	for _, key in ipairs(CHROME_SLICES) do
		local slice = self[key]
		if slice then
			slice.preparing = false
			if slice.pending and (protected or visible and slice.shown ~= false) then
				MaterializeSlice(slice)
			end
		end
	end
	if self.fill and not self.fill.pending then
		self.drawReady = true
	end
end

local function ShortSide(owner)
	local w, h = owner:GetWidth(), owner:GetHeight()
	if IsSecret(w) or IsSecret(h) or type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then
		return nil
	end
	return min(w, h)
end

function Chrome:Radius()
	local short = ShortSide(self.owner)
	if self.shape.pill then
		return short and short / 2 or Tokens.Size("radiusTile")
	end
	local radius
	if self.radius then
		radius = self.radius
	elseif self.share and short then
		radius = short * self.share
	elseif self:Bevelled() then
		radius = BEVEL_RADIUS
	else
		radius = self.shape.lines * Widgets.Border(self.owner)
	end
	return short and min(radius, short / 2) or radius
end
Chrome.Chamfer = Chrome.Radius

function Chrome:PadRadius()
	local short = ShortSide(self.owner)
	if self.shape.pill then
		return short and short / 2 or Tokens.Size("radiusTile")
	end
	if self.radius then
		return short and min(self.radius, short / 2) or self.radius
	end
	local cap = Tokens.Size(self.shape.radius)
	if not short then
		return cap
	end
	if self.share then
		return min(short / 2, short * self.share)
	end
	return min(cap, short / 2)
end

function Chrome:Inset(gap)
	return Widgets.Inset(self.owner, self:PadRadius(), gap)
end

function Chrome:InsetUnits(gap)
	return Widgets.InsetUnits(self:PadRadius(), gap)
end

function Chrome:TicksWanted()
	if not self.gilt or self.radius or self.share then
		return false
	end
	local short = ShortSide(self.owner)
	return short == nil or short >= 2 * Widgets.Snap(self.owner, Tokens.Size("tick"))
end

function Chrome:OnSizeChanged()
	if not self.fill then
		self:Restyle()
		return
	end
	if self.released then
		return
	end
	if self.ornament and not Widgets.MayMove(self.owner) then
		self.ornament:Yield()
	end
	local farX, farY = Widgets.Remainder(self.owner)
	if self:Radius() ~= self.laidRadius or self:TicksWanted() ~= self.ticksShown then
		self:Restyle()
	else
		if self.fill.remainderX ~= farX or self.fill.remainderY ~= farY then
			self:Layout()
		end
		self:PaintMaterial()
		self:RestyleOrnament()
	end
	self:MeasureHeader()
end

function Chrome:LayoutPill()
	local radius = self:Radius()
	self.laidRadius = radius
	Widgets.LayoutSlice(self.fill, self.owner, radius, 0)
	Widgets.LayoutSlice(self.rim, self.owner, radius, 0)
end

local function PickRing(slice, corner, line)
	local want, lines = corner / line, RINGS[1]
	for _, n in ipairs(RINGS) do
		if abs(log(n / want)) < abs(log(lines / want)) then
			lines = n
		end
	end
	local name = "ringLine" .. lines
	if slice.texture ~= name then
		PaintSlice(slice, name)
	end
end

function Chrome:LayoutTicks(corner, line, f)
	local ticks, owner = self.gilt, self.owner
	self.ticksShown = self:TicksWanted()
	local path, texels = Tokens.Texture(self.rim.texture)
	local share = texels / TEXELS[self.rim.texture]
	local leg = max(0, SnapIn(Tokens.Size("tick"), f) - line - corner)
	local arcTL, topLeg, leftLeg, arcBR, bottomLeg, rightLeg = ticks[1], ticks[2], ticks[3], ticks[4], ticks[5], ticks[6]
	for i = 1, #ticks do
		ticks[i]:ClearAllPoints()
	end
	arcTL:SetTexture(path)
	SliceCoords(arcTL, 1, share)
	arcBR:SetTexture(path)
	SliceCoords(arcBR, 9, share)
	arcTL:SetSize(corner, corner)
	arcBR:SetSize(corner, corner)
	local farX, farY = Widgets.Remainder(owner)
	local px = Scale.Pixel(1) / f
	arcTL:SetPoint("TOPLEFT", owner, "TOPLEFT", line, -line)
	arcBR:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -line + farX * px, line - farY * px)
	topLeg:SetSize(leg, line)
	topLeg:SetPoint("TOPLEFT", arcTL, "TOPRIGHT")
	leftLeg:SetSize(line, leg)
	leftLeg:SetPoint("TOPLEFT", arcTL, "BOTTOMLEFT")
	bottomLeg:SetSize(leg, line)
	bottomLeg:SetPoint("BOTTOMRIGHT", arcBR, "BOTTOMLEFT")
	rightLeg:SetSize(line, leg)
	rightLeg:SetPoint("BOTTOMRIGHT", arcBR, "TOPRIGHT")
end

function Chrome:Layout()
	if self.shape.pill then
		self:LayoutPill()
		return
	end
	local owner = self.owner
	local f = Widgets.ScaleFactor(owner)
	local line = Scale.Border() / f
	local radius = self:Radius()
	self.laidRadius = radius
	local corner = SnapIn(radius, f)
	local inner = max(line, corner - line)
	PickRing(self.line, corner, line)
	Widgets.LayoutSlice(self.line, owner, corner, 0)
	Widgets.LayoutSlice(self.fill, owner, inner, -line)
	PickRing(self.rim, inner, line)
	Widgets.LayoutSlice(self.rim, owner, inner, -line)
	local reach = Tokens.Size("shadow")
	Widgets.LayoutSlice(self.shadow, owner, 2 * reach, SnapIn(reach, f))
	if self.gilt then
		self:LayoutTicks(inner, line, f)
	end
	self:LayoutBevel(corner, line, f)
end

local function OwnerVisible(owner)
	if type(owner.IsVisible) ~= "function" then
		return false
	end
	local visible = owner:IsVisible()
	return not IsSecret(visible) and visible == true
end

function Chrome:ReanchorAll()
	for _, key in ipairs(CHROME_PIECES) do
		local pieces = self[key]
		if pieces then
			Widgets.ReanchorSlice(pieces)
		end
	end
	if self.grain then
		ReanchorRegion(self.grain)
	end
end

local function SliceMaybeUndrawn(slice)
	if type(slice) ~= "table" or rawget(slice, "pending") then
		return false
	end
	for i = 1, 9 do
		local region = rawget(slice, i)
		if region and MaybeUndrawn(region) then
			return true
		end
	end
	return false
end

function Chrome:MaybeUndrawn(pieces)
	if pieces then
		return SliceMaybeUndrawn(pieces)
	end
	for _, key in ipairs(CHROME_PIECES) do
		if self[key] and SliceMaybeUndrawn(self[key]) then
			return true
		end
	end
	return self.grain ~= nil and MaybeUndrawn(self.grain) == true
end

function Chrome:Reanchor(pieces)
	if self.released or self.onAuraButton or not OwnerVisible(self.owner) or not self:MaybeUndrawn(pieces) then
		return
	end
	if not Widgets.MayMove(self.owner) then
		if not self.reanchorQueued then
			self.reanchorQueued = true
			ns.Combat.Queue(function()
				self.reanchorQueued = false
				self:Reanchor()
			end)
		end
	elseif pieces then
		Widgets.ReanchorSlice(pieces)
	else
		self:ReanchorAll()
	end
end

function Chrome:ShowPieces(pieces, shown)
	local first = shown and not self.onAuraButton and rawget(pieces, 1)
	local was = first and first:IsShown()
	Widgets.ShowSlice(pieces, shown)
	if first and not IsSecret(was) and not was then
		self:Reanchor(pieces)
	end
end

local function ShowOnce(chrome, key, slice, shown)
	shown = shown and true or false
	if chrome[key] ~= shown then
		chrome[key] = shown
		chrome:ShowPieces(slice, shown)
	end
end

function Chrome:Material()
	if (self.shape.card or self.popup) and self.materialOn and not self.radius and not self.share and self.fillName == "surface" then
		if self.ownFill then
			local r, g, b = Tokens.Color("surface")
			local c = self.fillColor
			for i = 1, 4 do
				if IsSecret(c[i]) or type(c[i]) ~= "number" then
					return nil
				end
			end
			if c[1] ~= r or c[2] ~= g or c[3] ~= b then
				return nil
			end
		end
		if Widgets.Medallions() then
			return Widgets.SteelMaterial()
		end
		return Tokens.Material(Widgets.Setting("cardMaterial"))
	end
end

function Chrome:MaterialOpacity()
	if self.popup then
		return 1
	end
	local alpha = self.ownFill and self.fillColor[4] or Widgets.Setting("panelOpacity")
	return max(0, alpha / SURFACE_ALPHA)
end

function Chrome:SyncMaterialFrame()
	if not self.fill then
		return
	end
	if not self.frameWanted and not self.materialFrame then
		if self.gilt and self.steel then
			ShowOnce(self, "giltState", self.gilt, false)
		end
		return
	end
	local active = self.frameWanted and self.frameReady
	local accent = active and (self.ownEdge or self.proc)
	if self.line then
		self:ShowPieces(self.line, self.visible and not active)
	end
	self:ShowPieces(self.rim, self.visible and not active)
	if self.materialEdge then
		self:ShowPieces(self.materialEdge, self.visible and accent and true or false)
	end
	if self.materialFrame then
		self:ShowPieces(self.materialFrame, self.visible and active)
	end
	if self.materialBrackets then
		self:ShowPieces(self.materialBrackets, self.visible and active and self.bracketsWanted)
	end
	if self.gilt then
		ShowOnce(self, "giltState", self.gilt, self.visible and self.ticksShown and not self.steel and not (active and self.bracketsWanted))
	end
end

function Chrome:Bevelled()
	return Widgets.Medallions() and self:Material() ~= nil
end

local function Fade(texture, orientation, r, g, b, from, to)
	if type(texture.SetGradient) == "function" and type(CreateColor) == "function" then
		texture:SetVertexColor(Tokens.Color("white"))
		texture:SetGradient(orientation, CreateColor(r, g, b, from), CreateColor(r, g, b, to))
	else
		Widgets.LogOnce("card-bevel", "Texture:SetGradient or CreateColor is missing; cards draw their rim flat")
		texture:SetVertexColor(r, g, b, (from + to) / 2)
	end
end

local function Strip(texture, owner, left, top, right, fx)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", owner, "TOPLEFT", left, -top)
	texture:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -right + fx, -top)
end

function Chrome:LayoutBevel(corner, line, f)
	local bevel, owner = self.bevel, self.owner
	if not self:Bevelled() then
		if bevel then
			Widgets.ShowSlice(bevel, false)
			Widgets.ShowSlice(self.header, false)
		end
		return
	end
	if not bevel then
		MaterializeSlice(self.rim)
		bevel = {}
		for i = 1, 5 do
			bevel[i] = Widgets.Crisp(NewTexture(owner, "BORDER", SUBLEVEL_RIM))
		end
		self.bevel = bevel
		self.header = {}
		for i = 1, 3 do
			self.header[i] = Widgets.Crisp(NewTexture(owner, "BACKGROUND", SUBLEVEL_HEADER))
		end
	end
	local farX, farY = Widgets.Remainder(owner)
	local px = Scale.Pixel(1) / f
	local fx, fy = farX * px, farY * px
	local depth = max(line, SnapIn(BEVEL_RAMP, f) - line)
	local inset = 2 * line
	local top, bottom, left, right, shine = bevel[1], bevel[2], bevel[3], bevel[4], bevel[5]
	Strip(top, owner, corner, inset, corner, fx)
	top:SetHeight(depth)
	bottom:ClearAllPoints()
	bottom:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", corner, inset - fy)
	bottom:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -corner + fx, inset - fy)
	bottom:SetHeight(depth)
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", owner, "TOPLEFT", inset, -corner)
	left:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", inset, corner - fy)
	left:SetWidth(depth)
	right:ClearAllPoints()
	right:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -inset + fx, -corner)
	right:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -inset + fx, corner - fy)
	right:SetWidth(depth)
	Strip(shine, owner, corner, line, corner, fx)
	shine:SetHeight(line)
	local height = self.headerUnits and SnapIn(self.headerUnits, f)
	local header = self.header
	self.headerSplit = nil
	if height and height > corner + 2 * line then
		Strip(header[1], owner, corner, line, corner, fx)
		header[1]:SetHeight(corner - line)
		Strip(header[2], owner, line, corner, line, fx)
		header[2]:SetHeight(height - corner - line)
		Strip(header[3], owner, line, height - line, line, fx)
		header[3]:SetHeight(line)
		self.headerSplit = (corner - line) / (height - 2 * line)
	end
end

function Chrome:PaintBevel()
	local bevel = self.bevel
	if not bevel then
		return
	end
	local shown = self.visible and self:Bevelled()
	self:ShowPieces(bevel, shown)
	self:ShowPieces(self.header, shown and self.headerSplit ~= nil)
	if not shown then
		return
	end
	local lr, lg, lb = Widgets.Rgba("medRimLit")
	local dr, dg, db = Widgets.Rgba("medRimLow")
	local mr, mg, mb = (lr + dr) / 2, (lg + dg) / 2, (lb + db) / 2
	Fade(bevel[1], "VERTICAL", lr, lg, lb, 0, BEVEL_RAMP_ALPHA)
	Fade(bevel[2], "VERTICAL", dr, dg, db, BEVEL_RAMP_ALPHA, 0)
	Fade(bevel[3], "HORIZONTAL", mr, mg, mb, BEVEL_RAMP_ALPHA, 0)
	Fade(bevel[4], "HORIZONTAL", mr, mg, mb, 0, BEVEL_RAMP_ALPHA)
	bevel[5]:SetVertexColor(Widgets.Rgba("medTopLine"))
	local split = self.headerSplit
	if split then
		local alpha = self.fillAlpha or 1
		local tr, tg, tb = Widgets.Rgba("medCardHeaderTop")
		local br, bg, bb = Widgets.Rgba("medCardHeaderBottom")
		local sr, sg, sb = tr + (br - tr) * split, tg + (bg - tg) * split, tb + (bb - tb) * split
		local header = self.header
		if type(header[1].SetGradient) == "function" and type(CreateColor) == "function" then
			header[1]:SetVertexColor(Tokens.Color("white"))
			header[1]:SetGradient("VERTICAL", CreateColor(sr, sg, sb, alpha), CreateColor(tr, tg, tb, alpha))
			header[2]:SetVertexColor(Tokens.Color("white"))
			header[2]:SetGradient("VERTICAL", CreateColor(br, bg, bb, alpha), CreateColor(sr, sg, sb, alpha))
		else
			header[1]:SetVertexColor(sr, sg, sb, alpha)
			header[2]:SetVertexColor(sr, sg, sb, alpha)
		end
		header[3]:SetVertexColor(Widgets.Rgba("medCardDivider"))
	end
end

local function Measured(v)
	return not IsSecret(v) and type(v) == "number" and v == v
end

local function Reach(owner, gem)
	local holder = gem:GetParent()
	if gem.headerHidden or not holder or Widgets.Restricted(holder) then
		return nil
	end
	local _, _, top = Widgets.Edges(owner)
	local _, _, gemTop, gemBottom = Widgets.Edges(gem)
	local scale, gemScale = owner:GetEffectiveScale(), holder:GetEffectiveScale()
	if Measured(top) and Measured(gemTop) and Measured(gemBottom) and Measured(scale) and Measured(gemScale) and scale > 0 then
		local reach = top - (gemTop + gemBottom) / 2 * gemScale / scale
		if reach > 0 and reach <= HEADER_REACH then
			return reach
		end
	end
end

function Chrome:MeasureHeader()
	local gems = self.headerGems
	if not gems or self.headerFixed then
		return
	end
	local nearest
	for gem in pairs(gems) do
		local reach = Reach(self.owner, gem)
		if reach and (not nearest or reach < nearest) then
			nearest = reach
		end
	end
	self:ShowHeader(nearest and floor((nearest + HEADER_BELOW) * 100 + 0.5) / 100 or self.headerBand)
end

local function Watch(chrome, frame)
	if frame and not chrome.headerHolders[frame] and type(frame.HookScript) == "function" then
		chrome.headerHolders[frame] = true
		frame:HookScript("OnShow", chrome.measureHeader)
		frame:HookScript("OnSizeChanged", chrome.measureHeader)
	end
end

local function CardAt(node)
	local chrome = cardOf[node]
	if chrome or type(node.GetChildren) ~= "function" then
		return chrome
	end
	local children = { node:GetChildren() }
	for i = 1, #children do
		chrome = cardOf[children[i]]
		if chrome then
			return chrome
		end
	end
end

function Widgets.CardHeader(gem, shown)
	if shown ~= nil then
		local hidden = not shown
		if gem.headerHidden == hidden then
			return
		end
		gem.headerHidden = hidden
	end
	local node = gem:GetParent()
	if node and not gem.headerTracked then
		gem.headerTracked = true
		hooksecurefunc(node, "Show", function() Widgets.CardHeader(gem, true) end)
		hooksecurefunc(node, "Hide", function() Widgets.CardHeader(gem, false) end)
		hooksecurefunc(node, "SetShown", function(_, wanted) Widgets.CardHeader(gem, wanted) end)
	end
	if not Widgets.Medallions() then
		return
	end
	for _ = 1, HEADER_DEPTH do
		if not node then
			return
		end
		local chrome = CardAt(node)
		if chrome then
			if not chrome.headerGems then
				chrome.headerGems = setmetatable({}, { __mode = "k" })
				chrome.headerHolders = setmetatable({}, { __mode = "k" })
				chrome.measureHeader = function()
					chrome:MeasureHeader()
				end
				Watch(chrome, chrome.owner)
			end
			chrome.headerGems[gem] = true
			Watch(chrome, gem:GetParent())
			chrome:MeasureHeader()
			if C_Timer and C_Timer.After then
				C_Timer.After(0, function()
					chrome:MeasureHeader()
				end)
			end
			return
		end
		node = node:GetParent()
	end
end

function Chrome:SetSteelFill(name)
	if self.steelFill ~= name then
		self.steelFill = name
		self:Paint()
	end
end

function Chrome:SetHeader(units, fixed)
	self.headerBand, self.headerFixed = units, fixed
	self:ShowHeader(units)
end

function Chrome:ShowHeader(units)
	if self.headerUnits ~= units then
		self.headerUnits = units
		self:Restyle()
	end
end

function Chrome:PaintMaterial()
	if not self.fill then
		return
	end
	if self.released then
		return
	end
	local material = self:Material()
	local steel = material ~= nil and Widgets.Medallions()
	local framed = self.shape.card and material and material.frame and not steel
	self.steel = steel
	self.frameWanted = framed
	self.bracketsWanted = material and material.brackets and not steel
	if not framed then
		self.frameReady = false
	end
	self:SyncMaterialFrame()
	if not material or not material.texture then
		if self.grain then
			self.grain:Hide()
		end
		return
	end
	if self.grain then
		self.grain:SetShown(self.visible)
	end
	if not Widgets.MayMove(self.owner) then
		if not self.materialQueued then
			self.materialQueued = true
			ns.Combat.Queue(function()
				self.materialQueued = false
				self:PaintMaterial()
			end)
		end
		return
	end
	local owner = self.owner
	local w, h = owner:GetWidth(), owner:GetHeight()
	if IsSecret(w) or IsSecret(h) or type(w) ~= "number" or type(h) ~= "number" then
		return
	end
	local inset = Widgets.Snap(owner, self:Radius())
	local pixel = Scale.Pixel(1) / Widgets.ScaleFactor(owner)
	local insetY = h < 10 * inset and w > 10 * inset and pixel or inset
	if framed then
		local pixels = min(3, max(1, floor(Widgets.Border(owner) / pixel + 0.5)))
		local name = "forgedFrame" .. pixels
		if not self.materialFrame then
			self.materialFrame = NewSlice(owner, name, "BORDER", SUBLEVEL_RIM)
			for i = 1, #self.materialFrame do
				Widgets.Crisp(self.materialFrame[i])
			end
		elseif self.materialFrame.texture ~= name then
			PaintSlice(self.materialFrame, name)
		end
		self.frameReady = min(w, h) >= 16 * pixels * pixel
		if self.frameReady then
			Widgets.LayoutSlice(self.materialFrame, owner, 8 * pixels * pixel, 0)
			Widgets.ColorSlice(self.materialFrame, Widgets.Rgba("white", min(1, self:MaterialOpacity())))
			local edge, fresh = self.materialEdge, not self.materialEdge
			if fresh then
				edge = {}
				for i = 1, 4 do
					edge[i] = Widgets.Crisp(NewTexture(owner, "BORDER", SUBLEVEL_RIM))
				end
				self.materialEdge = edge
			end
			local band, line = 3 * pixels * pixel, pixels * pixel
			local top, bottom, left, right = edge[1], edge[2], edge[3], edge[4]
			for i = 1, 4 do
				edge[i]:ClearAllPoints()
			end
			top:SetPoint("TOPLEFT", owner, "TOPLEFT", band, -band)
			top:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -band, -band)
			top:SetHeight(line)
			bottom:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", band, band)
			bottom:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -band, band)
			bottom:SetHeight(line)
			left:SetPoint("TOPLEFT", owner, "TOPLEFT", band, -band - line)
			left:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", band, band + line)
			left:SetWidth(line)
			right:SetPoint("TOPRIGHT", owner, "TOPRIGHT", -band, -band - line)
			right:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -band, band + line)
			right:SetWidth(line)
			if fresh then
				self:PaintEdge()
			end
		end
		if material.brackets then
			if not self.materialBrackets then
				self.materialBrackets = {}
				for i = 1, 4 do
					self.materialBrackets[i] = Widgets.Crisp(NewTexture(owner, "BORDER", SUBLEVEL_GILT))
				end
			end
			for i, corner in ipairs(BRACKET_CORNERS) do
				local bracket = self.materialBrackets[i]
				bracket:SetTexture(Tokens.Texture("forgedBracket" .. pixels))
				bracket:SetVertexColor(Widgets.Rgba("white", min(1, self:MaterialOpacity())))
				local share = pixels == 3 and 0.75 or 1
				local left, right = i % 2 == 1 and 0 or share, i % 2 == 1 and share or 0
				local top, bottom = i <= 2 and 0 or share, i <= 2 and share or 0
				bracket:SetTexCoord(left, right, top, bottom)
				bracket:ClearAllPoints()
				bracket:SetPoint(corner, owner, corner)
				bracket:SetSize(8 * pixels * pixel, 8 * pixels * pixel)
			end
		end
		self:SyncMaterialFrame()
	end
	if w <= 2 * inset or h <= 2 * inset or pixel <= 0 then
		if self.grain then
			self.grain:Hide()
		end
		return
	end
	if not self.grain then
		self.grain = NewTexture(owner, "BACKGROUND", SUBLEVEL_FILL + 1)
		self.grain:SetBlendMode("BLEND")
	end
	self.grain:ClearAllPoints()
	self.grain:SetPoint("TOPLEFT", owner, "TOPLEFT", inset, -insetY)
	self.grain:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -inset, insetY)
	if self.grain:SetTexture(Tokens.Texture((Widgets.TextureName(material.texture))), "REPEAT", "REPEAT") == false then
		self.grain:Hide()
		return
	end
	self.grain:SetTexCoord(0, (w - 2 * inset) / pixel / material.texels, 0, (h - 2 * insetY) / pixel / material.texels)
	self.grain:SetVertexColor(Widgets.Rgba("white", min(1, material.grain * self:MaterialOpacity())))
	self.grain:SetShown(self.visible)
end

function Chrome:Paint(skipEdge)
	if not self.fill then
		return
	end
	local r, g, b, a
	if self.ownFill then
		local c = self.fillColor
		r, g, b, a = c[1], c[2], c[3], c[4]
	else
		r, g, b, a = Tokens.Color(self.fillName)
		if self.fillName == "surface" then
			a = Widgets.Setting("panelOpacity")
		end
	end
	local material = self:Material()
	if material and material.fill then
		r, g, b, a = Widgets.Rgba(Widgets.Medallions() and self.steelFill or material.fill)
		a = self.popup and 1 or min(1, a * self:MaterialOpacity())
	end
	self.fillAlpha = a
	Widgets.ColorSlice(self.fill, r, g, b, a)
	self:PaintMaterial()
	if self.shadow then
		ShowOnce(self, "shadowState", self.shadow, self.visible and self.shadowOn and Widgets.Setting("shadows"))
	end
	if self.gilt then
		ShowOnce(self, "giltState", self.gilt, self.visible and self.ticksShown and not self.steel and not (self.frameReady and material and material.brackets))
	end
	if not skipEdge then
		self:PaintEdge()
	end
end

function Chrome:PaintEdge()
	if not self.fill then
		return
	end
	self:SyncMaterialFrame()
	local r, g, b, a
	local material = self:Material()
	if material and material.edge and not self.ownEdge then
		r, g, b, a = Widgets.Rgba(material.edge)
	else
		local e = self.edge
		r, g, b, a = e[1], e[2], e[3], e[4]
	end
	local bevelled = self:Bevelled()
	if self.line then
		local name = self.proc and "giltLit" or (bevelled and "medOutline") or self.shape.line
		local key = Widgets.ColorName(name)
		if self.lineName ~= key then
			self.lineName = key
			Widgets.ColorSlice(self.line, Widgets.Rgba(name))
		end
	elseif self.proc then
		Widgets.ColorSlice(self.rim, Widgets.Rgba("gilt"))
		return
	end
	if self.frameWanted and self.frameReady and self.proc then
		r, g, b, a = Widgets.Rgba("giltLit")
	end
	Widgets.ColorSlice(self.rim, r, g, b, a)
	if bevelled and not self.ownEdge and not self.proc then
		local lr, lg, lb, la = Widgets.Rgba("medRimLit")
		local dr, dg, db, da = Widgets.Rgba("medRimLow")
		local rim = self.rim
		rim.colorValid = false
		for i = 1, 3 do
			rim[i]:SetVertexColor(lr, lg, lb, la)
			rim[i + 6]:SetVertexColor(dr, dg, db, da)
		end
		rim[5]:SetVertexColor(lr, lg, lb, la)
		local mr, mg, mb, ma = (lr + dr) / 2, (lg + dg) / 2, (lb + db) / 2, (la + da) / 2
		rim[4]:SetVertexColor(mr, mg, mb, ma)
		rim[6]:SetVertexColor(mr, mg, mb, ma)
	end
	if self.materialEdge then
		Widgets.ColorSlice(self.materialEdge, r, g, b, a)
	end
	self:PaintBevel()
end

function Chrome:Restyle()
	if self.released then
		return
	end
	if not self.fill then
		if not self.visible then
			return
		end
		local owner = self.owner
		if type(owner.AttachTexture) ~= "function" and type(owner.IsVisible) == "function" then
			local visible = owner:IsVisible()
			if not IsSecret(visible) and not visible then
				local protected = type(owner.IsProtected) == "function" and owner:IsProtected()
				if not IsSecret(protected) and not protected then
					return
				end
			end
		end
	end
	if Widgets.MayMove(self.owner) then
		self:Build()
		self:Layout()
	elseif not self.layoutQueued then
		self.layoutQueued = true
		ns.Combat.Queue(function()
			self.layoutQueued = false
			if not self.released then
				self:Restyle()
			end
		end)
	end
	if self.fill then
		self:Paint()
		self:RestyleOrnament()
		if self.fill.preparing then self:DrawSlices() end
	end
	return self.fill ~= nil
end

function Chrome:RestyleOrnament()
	if not self.ornament or self.ornamentQueued then
		return
	end
	if self.ornament.kind == "crest" or not (C_Timer and C_Timer.After) then
		if not self.released then
			self.ornament:Restyle()
		end
		return
	end
	self.ornamentQueued = true
	if not self.ornamentRun then
		self.ornamentRun = function()
			self.ornamentQueued = false
			if not self.released then
				self.ornament:Restyle()
			end
		end
	end
	C_Timer.After(0, self.ornamentRun)
end

function Chrome:Release()
	self.released = true
end

local function StoreFill(chrome, r, g, b, a)
	local c = chrome.fillColor
	c[1], c[2], c[3], c[4] = r, g, b, a
	chrome.ownFill = true
end

function Chrome:SetFill(name, alphaScale)
	self.fillName = name
	if alphaScale then
		StoreFill(self, Widgets.Rgba(name, alphaScale))
	else
		self.ownFill = false
	end
	self:Paint()
end

function Chrome:SetFillRGBA(r, g, b, a)
	StoreFill(self, r, g, b, a)
	self:Paint()
end

function Chrome:SetEdge(name, alphaScale)
	self:SetEdgeRGBA(Widgets.Rgba(name, alphaScale))
	if name == "edgeInner" and (alphaScale == nil or alphaScale == 1) then
		self.ownEdge = false
		self:PaintEdge()
	end
end

function Chrome:SetEdgeRGBA(r, g, b, a)
	self.ownEdge = true
	local e = self.edge
	e[1], e[2], e[3], e[4] = r, g, b, a
	self:PaintEdge()
end

function Chrome:SetProc(on)
	on = on and true or false
	if self.proc ~= on then
		self.proc = on
		self:PaintEdge()
	end
end

function Chrome:SetRadius(units)
	if self.radius ~= units then
		self.radius = units
		self:Restyle()
	end
end
Chrome.SetChamfer = Chrome.SetRadius

function Chrome:SetShadow(on)
	self.shadowOn = on and true or false
	self:Paint()
end

function Chrome:SetShown(shown)
	shown = shown and true or false
	if self.fill and self.visible == shown then
		return
	end
	self.visible = shown
	if self.ornament then
		self.ornament.enabled = shown
	end
	if not self.fill then
		if shown then
			Chrome.Restyle(self)
		end
		if not self.fill then
			return
		end
	end
	if self.ornament then
		self:RestyleOrnament()
	end
	if self.grain then
		self:PaintMaterial()
	end
	self:ShowPieces(self.fill, shown)
	self:ShowPieces(self.rim, shown)
	if self.line then
		self:ShowPieces(self.line, shown)
	end
	if self.gilt then
		ShowOnce(self, "giltState", self.gilt, self.visible and self.ticksShown)
	end
	self:PaintBevel()
	if self.shadow then
		ShowOnce(self, "shadowState", self.shadow, self.visible and self.shadowOn and Widgets.Setting("shadows"))
	end
	self:PaintMaterial()
	local material = self:Material()
	if self.gilt and self.frameReady and material and material.brackets then
		ShowOnce(self, "giltState", self.gilt, false)
	end
end
