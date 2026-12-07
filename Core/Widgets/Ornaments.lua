-- Ornaments.lua: optional painted attachments authored at native texel sizes, outside existing content.
local _, ns = ...

local W, Scale = ns.Widgets, ns.Scale
local Edges = W.Edges
local floor, min, max, huge = math.floor, math.min, math.max, math.huge
local PATH = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\ForgedOrnaments\\"
local ASSETS, INK = W.OrnamentAssets, W.OrnamentInk
local POINTS = { TOPLEFT = { 0, 0 }, TOP = { 0.5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, 0.5 },
	CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { 0.5, 1 }, BOTTOMRIGHT = { 1, 1 } }
local Handle = {}
Handle.__index = Handle

local function Plain(v)
	return not W.IsSecret(v) and type(v) == "number" and v > 0
end

local SCREEN = {}

local function Origin(root)
	local l, _, t = Edges(root)
	local scale = root:GetEffectiveScale()
	if W.IsSecret(l) or W.IsSecret(t) or type(l) ~= "number" or type(t) ~= "number" or not Plain(scale) then return end
	return l * scale, t * scale
end

local function Snug(v)
	return floor(v * 1e6 + 0.5) / 1e6
end

local function Unread(l, r, t, b)
	if W.IsSecret(l) or W.IsSecret(r) or W.IsSecret(t) or W.IsSecret(b) then return true end
	return l == false
end

function Handle:Begin()
	W.LocalBegin()
	self.mode = SCREEN
	if not Unread(Edges(self.target)) then return end
	local root, l, _, t = W.LocalRect(self.target)
	if root and not Origin(root) then self.mode, self.localX, self.localY = root, l, t end
end

function Handle:Edges(region)
	local mode = self.mode
	if mode ~= SCREEN and mode ~= nil then
		local root, l, r, t, b = W.LocalRect(region)
		local scale = root == mode and region:GetEffectiveScale()
		if not Plain(scale) then return false, false, false, false end
		local x, y = self.localX, self.localY
		return (l - x) / scale, (r - x) / scale, (t - y) / scale, (b - y) / scale
	end
	local l, r, t, b = Edges(region)
	if not Unread(l, r, t, b) then return l, r, t, b end
	local root, ll, rr, tt, bb = W.LocalRect(region)
	if not root then return l, r, t, b end
	local ox, oy = Origin(root)
	local scale = region:GetEffectiveScale()
	if not ox or not Plain(scale) then return l, r, t, b end
	return (ox + ll) / scale, (ox + rr) / scale, (oy + tt) / scale, (oy + bb) / scale
end

local function Known(v)
	return not W.IsSecret(v) and type(v) == "number" and v == v and v > -huge and v < huge
end

local EMPTY = {}
local TIER_SIZES = { 6, 8, 10, 12, 14, 16, 20, 24, 28, 32, 40, 48, 64, 80, 96 }
local NAMED, PATHS = {}, {}

local function Named(prefix, n)
	local names = NAMED[prefix]
	if not names then
		names = {}
		NAMED[prefix] = names
	end
	local name = names[n]
	if not name then
		name = prefix .. n
		names[n] = name
	end
	return name
end

local function Tier(family, wanted)
	for i = #TIER_SIZES, 1, -1 do
		local n = TIER_SIZES[i]
		if n <= wanted then
			local name = Named(family, n)
			if ASSETS[name] then return name end
		end
	end
end

local function Scratch(self)
	local S = self.scratch
	if not S then
		S = { recs = {}, nrec = 0, cands = {}, ncand = 0, wrap = { 0, 0 }, blocked = { false, false }, ring = {}, caps = {},
			lanes = { {}, {} } }
		self.scratch = S
	end
	return S
end

local FIELDS = { "l", "r", "t", "b", "clear", "icon", "other", "ink", "cut", "card", "cx", "cy", "radius", "spans" }

local function Rec(S)
	local n = S.nrec + 1
	S.nrec = n
	local o = S.recs[n]
	if not o then
		o = {}
		S.recs[n] = o
	end
	for i = 1, #FIELDS do o[FIELDS[i]] = false end
	return o
end

local function Copy(S, o, clear)
	local c = Rec(S)
	for i = 1, #FIELDS do
		local key = FIELDS[i]
		c[key] = o[key]
	end
	c.clear = clear
	return c
end

local function List(S, key)
	local t = S[key]
	if not t then
		t = {}
		S[key] = t
	end
	for i = #t, 1, -1 do t[i] = nil end
	return t
end

function Handle:Blocked(x, y, w, h)
	local pixel = Scale.Pixel(1)
	local clearance = max(4 / pixel, 3)
	for _, frame in ipairs(self.avoid) do
		if frame.textures then frame = frame.used > 0 and frame.textures[1] or EMPTY end
		local shown = self.avoidShown or type(frame.IsShown) == "function" and frame:IsShown()
		if W.IsSecret(shown) then return true end
		if shown then
			local l, r, t, b = self:Edges(frame)
			local f = W.ScaleFactor(frame)
			if not (Known(l) and Known(r) and Known(t) and Known(b) and Plain(f)) then return true end
			l, r, t, b = l * f / pixel, r * f / pixel, t * f / pixel, b * f / pixel
			local px, py = x / pixel, y / pixel
			if px < r + clearance and l < px + w + clearance and py - h < t + clearance and b < py + clearance then return true end
		end
	end
	return false
end

local function Slot(self)
	local level = self.kind == "bar" and self.target:GetFrameLevel()
	if level ~= false and (W.IsSecret(level) or type(level) ~= "number") then return end
	self.used = self.used + 1
	local t = self.textures[self.used]
	if not t then
		if self.kind == "bar" then
			if not self.host then
				self.host = CreateFrame("Frame", nil, self.owner)
				self.host:SetAllPoints(self.target)
			end
			self.host:SetFrameLevel(level + 1)
			t = W.Crisp(self.host:CreateTexture(nil, "BORDER"))
		else
			t = W.Crisp(self.kind == "corners" and self.owner:CreateTexture(nil, "OVERLAY")
				or self.owner:CreateTexture(nil, "BACKGROUND", nil, self.kind == "ring" and self.used == 1 and -2 or -1))
		end
		self.textures[self.used] = t
	end
	return t
end

function Handle:Place(name, left, top, flipX, flipY, width)
	local spec = ASSETS[name]
	if not spec then return end
	local t = Slot(self)
	if not t then return end
	t.ink, t.inkFlip = (INK.spans[name] or INK.circles[name]) and name or nil, flipX
	local path = PATHS[name]
	if not path then
		path = PATH .. name .. ".png"
		PATHS[name] = path
	end
	local loaded = t:SetTexture(path)
	if not W.IsSecret(loaded) and loaded == false then
		t.placed = false
		t:Hide()
		return t
	end
	local u, v = (name:find("^Forge") and width or spec[1]) / spec[3], spec[2] / spec[4]
	t:SetTexCoord(flipX and u or 0, flipX and 0 or u, flipY and v or 0, flipY and 0 or v)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", self.target, "TOPLEFT", left * self.pixel, -top * self.pixel)
	t:SetSize((width or spec[1]) * self.pixel, spec[2] * self.pixel)
	t.placed = true
	t:Show()
	return t
end

function Handle:Spot(name, point, relative, x, y)
	local spec = name and ASSETS[name]
	if not spec then return end
	local originX, _, originY = self:Edges(self.target)
	if W.IsSecret(originX) or W.IsSecret(originY) or type(originX) ~= "number" or type(originY) ~= "number" then return end
	local a, b = POINTS[point], POINTS[relative]
	local left = floor(b[1] * self.width + x - a[1] * spec[1] + 0.5)
	local top = floor(b[2] * self.height - y - a[2] * spec[2] + 0.5)
	originX, originY = originX / self.pixel, originY / self.pixel
	left = floor(originX + left + 0.5) - originX
	top = originY - floor(originY - top + 0.5)
	return left, top, originX, originY, spec
end

function Handle:Piece(name, point, relative, x, y, flipX, flipY)
	local left, top, originX, originY, spec = self:Spot(name, point, relative, x, y)
	if not left then return end
	if self.avoid and self:Blocked((originX + left) * Scale.Pixel(1), (originY - top) * Scale.Pixel(1), spec[1], spec[2]) then
		self.blocked = true
		return
	end
	return self:Place(name, left, top, flipX, flipY)
end

local function Shaped(S, ink, flip, l, r, t, b, clear)
	local o = Rec(S)
	o.l, o.r, o.t, o.b, o.clear = l, r, t, b, clear
	local runs = type(ink) == "string" and INK.spans[ink]
	if runs then
		local sx, sy = (r - l) / runs[1], (t - b) / runs[2]
		local spans = o.spanList
		if not spans then
			spans = {}
			o.spanList = spans
		end
		for i = #spans, 1, -1 do spans[i] = nil end
		o.spans = spans
		for i = 3, #runs, 4 do
			local x0, x1 = runs[i + 2] * sx, runs[i + 3] * sx
			local span = Rec(S)
			span.l, span.r, span.t, span.b = flip and r - x1 or l + x0, flip and r - x0 or l + x1, t - runs[i] * sy, t - runs[i + 1] * sy
			spans[#spans + 1] = span
			o.l, o.r = min(o.l, span.l), max(o.r, span.r)
		end
		return o
	end
	local reach = 0
	if type(ink) == "table" then
		for i = 1, #ink, 2 do
			local fraction = INK.circles[ink[i]]
			if not fraction then return o end
			reach = max(reach, fraction / (1 - 2 * ink[i + 1]))
		end
	else
		local fraction = INK.circles[ink]
		if not fraction then return o end
		reach = max(reach, fraction)
	end
	o.cx, o.cy, o.radius = (l + r) / 2, (t + b) / 2, reach * (r - l) / 2 + 1
	return o
end



local function Add(self, S, list, pixel, region, clear, ink, outset)
	local reserved = ink and self.reserve and self.reserve[region]
	local shown, frame = true, region
	while shown and frame and frame ~= self.owner do
		shown = type(frame.IsShown) == "function" and frame:IsShown()
		if W.IsSecret(shown) then return false end
		frame = type(frame.GetParent) == "function" and frame:GetParent() or nil
	end
	if not shown then return true end
	if ink and not reserved and type(region.GetText) == "function" then
		local text = region:GetText()
		if not W.IsSecret(text) and (text == nil or text == "") then return true end
	end
	local l, r, t, b = self:Edges(region)
	local f = W.ScaleFactor(region)
	if W.IsSecret(l) or W.IsSecret(r) or W.IsSecret(t) or W.IsSecret(b) then return false end
	if l == nil and r == nil and t == nil and b == nil then return true end
	if not (Known(l) and Known(r) and Known(t) and Known(b) and Plain(f)) then return false end
	if region.ink then
		list[#list + 1] = Shaped(S, region.ink, region.inkFlip, l * f / pixel, r * f / pixel, t * f / pixel, b * f / pixel, clear)
		return true
	end
	if ink and not reserved and type(region.GetStringWidth) == "function" then
		local width = W.StringWidth(region)
		if Plain(width) and width < r - l then
			local justify = type(region.GetJustifyH) == "function" and region:GetJustifyH()
			if justify == "LEFT" then r = l + width
			elseif justify == "RIGHT" then l = r - width
			else l, r = (l + r - width) / 2, (l + r + width) / 2 end
		end
	end
	outset = outset or 0
	local o = Rec(S)
	o.l, o.r, o.t, o.b, o.clear = (l - outset) * f / pixel, (r + outset) * f / pixel, (t + outset) * f / pixel, (b - outset) * f / pixel, clear
	if self.mode ~= SCREEN then
		o.l, o.r, o.t, o.b = Snug(o.l), Snug(o.r), Snug(o.t), Snug(o.b)
	end
	list[#list + 1] = o
	return true
end

local function AddSet(self, S, list, pixel, set, avoid, clear)
	for _, frame in ipairs(set) do
		if frame ~= self.yoke and (frame.blockOf ~= self or not (self.yoke and self.yoke.used > 0)) then
			local textures = frame.textures
			for i = 1, textures and frame.used or 1 do
				local count = #list
				if not Add(self, S, list, pixel, textures and textures[i] or frame, clear or max(4 / pixel, 3)) then return false end
				if #list > count then list[#list].icon, list[#list].other = avoid, not avoid and textures ~= nil end
			end
		end
	end
	return true
end

local function Far(S, list, l, r, t, b, card)
	local o = Rec(S)
	o.l, o.r, o.t, o.b, o.clear, o.card = l, r, t, b, 1, card
	list[#list + 1] = o
end

local function AddNeighbours(self, S, list, pixel)
	local near = self.neighbours
	if type(near) == "function" then near = near() end
	for _, frame in ipairs(near or EMPTY) do
		local l, r, t, b = self:Edges(frame)
		local f = W.ScaleFactor(frame)
		local known = not (W.IsSecret(l) or W.IsSecret(r) or W.IsSecret(t) or W.IsSecret(b) or W.IsSecret(f))
			and type(l) == "number" and type(r) == "number" and type(t) == "number" and type(b) == "number" and Plain(f)
		if known then
			local o = Rec(S)
			o.l, o.r, o.t, o.b, o.clear, o.cut = l * f / pixel, r * f / pixel, t * f / pixel, b * f / pixel, 1, self.kind == "bar"
			list[#list + 1] = o
		end
	end
end

function Handle:Obstacles()
	local pixel = Scale.Pixel(1)
	local S = Scratch(self)
	S.nrec = 0
	local list = List(S, "list")
	if not AddSet(self, S, list, pixel, self.avoid or EMPTY, true) then return end
	if not AddSet(self, S, list, pixel, self.others or EMPTY, false) then return end
	if not AddSet(self, S, list, pixel, self.peers or EMPTY, false, 1) then return end
	for _, text in ipairs(self.texts or EMPTY) do
		local count = #list
		if not Add(self, S, list, pixel, text, 1, true) then return end
		if #list > count then list[#list].ink = true end
	end
	for _, bar in ipairs(self.near or EMPTY) do
		if not Add(self, S, list, pixel, bar, 1, false, bar.rimOutset or W.Border(bar)) then return end
	end
	AddNeighbours(self, S, list, pixel)
	local card = self.card
	if card and card.visible then
		local frame = card.owner
		local l, r, t, b = self:Edges(frame)
		local f = W.ScaleFactor(frame)
		if W.IsSecret(l) or W.IsSecret(r) or W.IsSecret(t) or W.IsSecret(b) then return end
		if not (Known(l) and Known(r) and Known(t) and Known(b) and Plain(f)) then return end
		local inset = card:InsetUnits() - ns.Tokens.Size("gapSmall")
		l, r, t, b = (l + inset) * f / pixel, (r - inset) * f / pixel, (t - inset) * f / pixel, (b + inset) * f / pixel
		local far = 1e6
		Far(S, list, l - far, l, far, -far, true)
		Far(S, list, r, r + far, far, -far, true)
		Far(S, list, -far, far, t + far, t, true)
		Far(S, list, -far, far, b, b - far, true)
	end
	local clip = not self.unbounded and self.mode == SCREEN and self.owner
	while clip do
		local clips = type(clip.DoesClipChildren) == "function" and clip:DoesClipChildren()
		if W.IsSecret(clips) then return end
		if clips then break end
		local parent = type(clip.GetParent) == "function" and clip:GetParent()
		if W.IsSecret(parent) then parent = nil end
		clip = parent or nil
	end
	if clip then
		local l, r, t, b = self:Edges(clip)
		local f = W.ScaleFactor(clip)
		if not (Known(l) and Known(r) and Known(t) and Known(b) and Plain(f)) then return end
		l, r, t, b = l * f / pixel, r * f / pixel, t * f / pixel, b * f / pixel
		local far = 1e6
		Far(S, list, l - far, l, far, -far)
		Far(S, list, r, r + far, far, -far)
		Far(S, list, -far, far, t + far, t)
		Far(S, list, -far, far, b, b - far)
	end
	return list
end

local INSET = 2
local CAP_SHARE = 0.4

local CREST_SIZES = { 32, 20 }
local ENDS = { Clawed = "EndClawed", Pointed = "EndPointed" }

local function CutOrder(a, b)
	return a[1] < b[1]
end

local FAMILIES = {
	Clawed = { "Clawed", "Pointed" },
	Pointed = { "Pointed" },
}
local function Free(list, l, t, w, h)
	for _, o in ipairs(list) do
		local c = o.clear
		if l < o.r + c and o.l < l + w + c and t - h < o.t + c and o.b < t + c then
			if o.radius then
				local dx, dy = max(o.cx - l - w, l - o.cx, 0), max(o.cy - t, t - h - o.cy, 0)
				if dx * dx + dy * dy < (o.radius + c) ^ 2 then return false end
			elseif o.spans then
				for _, s in ipairs(o.spans) do
					if l < s.r + c and s.l < l + w + c and t - h < s.t + c and s.b < t + c then return false end
				end
			else
				return false
			end
		end
	end
	return true
end

function Handle:Family(full)
	if self.light then return "Pointed" end
	return full and "Clawed" or "Pointed"
end

local function CapFits(pieces, x0, boxW, y0, height, spec, ring, portraitWest)
	local capTop = y0 - floor((height - spec[2]) / 2)
	local west = not (ring and ring.left) and Free(pieces, x0 - spec[1], capTop, spec[1], spec[2])
	local east = not (ring and not ring.left) and Free(pieces, x0 + boxW, capTop, spec[1], spec[2])
	local fits = spec[2] <= height and (west or ring and ring.left or portraitWest == true) and (east or ring and not ring.left or portraitWest == false) and (west or east)
	return fits, capTop, west, east
end

local function Fits(S, west, k, spec, near)
	local ring = S.ringOn and S.ring
	if ring and ring.left == west then return 0 end
	local x0, y0, boxW = S.x0, S.y0, S.boxW
	local extra = S.wrap[west and 1 or 2]
	if Free(near, west and x0 - extra - spec[1] or x0 + boxW + extra, y0 + k + floor(spec[5] + 0.5), spec[1], spec[2]) then return extra end
end

local function Reachable(n, reach)
	for k = reach, -INSET, -1 do
		if ASSETS[Named(ENDS.Pointed, n + 2 * k)] then return k end
	end
	return -INSET - 1
end

local function Grown(n, rim)
	local most = min(6, 12 - rim)
	return Reachable(n + 1, most) > Reachable(n, most) and n + 1 or n
end

local function Search(S, families, strict, loose)
	local single
	for _, name in ipairs(families) do
		for k = S.reach, -INSET, -1 do
			local endName = Named(ENDS[name], S.boxH + 2 * k)
			local spec = ASSETS[endName]
			if spec then
				local near = not strict and loose or name == "Pointed" and S.pieces or S.hooked
				local west, east = Fits(S, true, k, spec, near), Fits(S, false, k, spec, near)
				S.ncand = S.ncand + 1
				local piece = S.cands[S.ncand]
				if not piece then
					piece = {}
					S.cands[S.ncand] = piece
				end
				piece.name, piece.rise, piece.width, piece.reach, piece.west, piece.east = endName, floor(spec[5] + 0.5), spec[1], k, west, east
				piece.weight = spec[2] * ((west and 1 or 0) + (east and 1 or 0))
				if west and east then
					return piece
				end
				local blocked = S.blocked
				if not single and (west and (blocked[2] or S.portraitWest == false) or east and (blocked[1] or S.portraitWest == true)) then single = piece end
			end
		end
	end
	return single
end

local function SpanEdges(self)
	local left, right, top, bottom = self:Edges(self.target)
	if not (Known(left) and Known(top) and Known(right) and Known(bottom)) then return end
	local base, joined, upper = self.height, nil, bottom
	local spans = self.spans
	for i = 1, spans and #spans or (self.span and 1 or 0) do
		local span = spans and spans[i] or self.span
		local shown = type(span.IsVisible) == "function" and span:IsVisible()
		if W.IsSecret(shown) then return end
		if shown then
			local _, _, _, low = self:Edges(span)
			if self.swaps and not Known(low) then return end
			if Known(low) and low < bottom and (top - low) / self.pixel <= base * 4 + 0.5 then
				upper, bottom, joined = bottom, low - (span.rimOutset or W.Border(span)), span
			end
		end
	end
	return left, right, top, bottom, joined, upper
end

local function Box(self, S, pixel, left, right, top, bottom, joined)
	local rim = max(1, floor((self.target.rimOutset or W.Border(self.target)) / self.pixel + 0.5))
	local f = self.factor / pixel
	local x0, y0 = floor(left * f + 0.5) - rim, floor(top * f + 0.5) + rim
	local boxW = floor(right * f + 0.5) + rim - x0
	local boxH = y0 - (floor(bottom * f + 0.5) - rim) + (joined and 1 or 0)
	local wrap, blocked = S.wrap, S.blocked
	wrap[1], wrap[2], blocked[1], blocked[2] = 0, 0, false, false
	S.rim, S.x0, S.y0, S.boxW, S.boxH = rim, x0, y0, boxW, boxH
	S.f, S.ox, S.oy = f, left * f, top * f
	return boxH - 2 * rim
end

local function Clearance(S, list, full, forged, bar)
	local x0, y0, boxW, boxH = S.x0, S.y0, S.boxW, S.boxH
	local open, reach = list, 0
	if not forged then
		open = List(S, "open")
		for _, o in ipairs(list) do
			if not (bar and o.other) then open[#open + 1] = o end
		end
	end
	if not full and Free(open, x0, y0 + 1, boxW, 1) and Free(open, x0, y0 - boxH, boxW, 1) then reach = 1 end
	if full then
		while S.rim + reach < 12 and reach < 6 and Free(open, x0, y0 + reach + 1, boxW, 1) and Free(open, x0, y0 - boxH - reach, boxW, 1) do
			reach = reach + 1
		end
	end
	return reach
end

local function Yoke(self, S, pixel)
	local middle = S.x0 + S.boxW / 2
	local ring
	local tex = self.yoke and self.yoke.used > 0 and self.yoke.textures[1]
	if tex then
		local l, r, t, b = self:Edges(tex)
		local scale = W.ScaleFactor(tex)
		if Known(l) and Known(r) and Known(t) and Known(b) and Plain(scale) then
			ring = S.ring
			ring.x, ring.y, ring.r = (l + r) / 2 * scale / pixel, (t + b) / 2 * scale / pixel, (r - l) / 2 * scale / pixel
			ring.left = ring.x < middle
		end
	end
	S.ringOn = ring ~= nil
	local portraitWest
	if self.yoke and not ring then
		local l, r = self:Edges(self.yoke.target)
		local scale = W.ScaleFactor(self.yoke.target)
		if Known(l) and Known(r) and Plain(scale) then portraitWest = (l + r) / 2 * scale / pixel < middle end
	end
	S.portraitWest = portraitWest
	return ring
end

local function Classify(S, list, forged, pixel)
	local plain, pieces, hooked = List(S, "plain"), list, list
	for _, o in ipairs(list) do
		if not o.icon then plain[#plain + 1] = o end
	end
	if forged then
		pieces, hooked = List(S, "pieces"), List(S, "hooked")
		for i, o in ipairs(list) do
			pieces[i] = o.ink and Copy(S, o, max(o.clear, floor(3 / pixel + 0.5))) or o
			hooked[i] = pieces[i]
		end
	end
	S.plain, S.pieces, S.hooked = plain, pieces, hooked
end

local function SpanReach(self, S, reach, base, top, bottom)
	local span = self.span
	local _, _, _, low = self:Edges(span)
	if not Known(low) and self.spanDrop then low = bottom - self.spanDrop end
	if Known(low) and low < bottom and (top - low) / self.pixel <= base * 4 + 0.5 then
		local rim = S.rim
		local k = Reachable(Grown(S.y0 - (floor((low - (span.rimOutset or W.Border(span))) * S.f + 0.5) - rim) + 1, rim), reach)
		if k >= 0 then reach = min(reach, k) end
	end
	return reach
end

local function Ends(self, S, full, forged, list, reach)
	S.reach = reach
	local ends = Search(S, FAMILIES[self:Family(full)] or EMPTY, forged)
	if forged then
		local least = Search(S, FAMILIES.Pointed, false, list)
		if least and (not ends or ends.weight < least.weight) then ends = least end
	end
	local solid = self.target.solidRim
	if solid and ends and ends.reach < 1 then ends = nil end
	reach = ends and max(ends.reach, 0) or ((not full or solid) and reach or 0)
	S.wrap[1], S.wrap[2] = ends and ends.west or 0, ends and ends.east or 0
	return ends, reach
end

local function Caps(self, S, full, forged, ends, joined, upper)
	if not (self.kind == "bar" and not self.light and (not ends or full and ends.name:find("Pointed", 1, true))) then return nil, ends end
	local x0, y0, boxW, boxH, f = S.x0, S.y0, S.boxW, S.boxH, S.f
	local pieces, ring, portraitWest = S.pieces, S.ringOn and S.ring, S.portraitWest
	local family = full and not forged and "Wing" or "Arrow"
	local tiers = List(S, "tiers")
	tiers[1] = Tier(family, boxH)
	for n = forged and boxH - 1 or 0, 6, -1 do
		local name = Tier(family, n)
		if name and name ~= tiers[#tiers] then tiers[#tiers + 1] = name end
	end
	local second = forged and joined and y0 - (floor(upper * f + 0.5) - S.rim) or nil
	local least
	if full and not forged then
		if ends then
			least = ASSETS[ends.name]
		else
			local arrow = Tier("Arrow", boxH)
			local spec = arrow and ASSETS[arrow]
			if spec and CapFits(pieces, x0, boxW, y0, boxH, spec, ring, portraitWest) then
				least, tiers[#tiers + 1] = spec, arrow
			end
		end
	end
	for _, name in ipairs(tiers) do
		local spec = ASSETS[name]
		for pass = 1, second and 2 or 1 do
			local height = pass == 1 and boxH or second
			local fits, capTop, west, east = CapFits(pieces, x0, boxW, y0, height, spec, ring, portraitWest)
			local smaller = forged and (ends and spec[2] < ASSETS[ends.name][2] or capTop <= floor(upper * f + 0.5))
				or least and (spec[2] < least[2] or spec[2] == least[2] and spec[1] < least[1])
				or not forged and spec[2] < CAP_SHARE * height
			if not smaller and fits then
				local caps = S.caps
				caps.name, caps.top, caps.width, caps.west, caps.east = name, capTop, spec[1], west, east
				S.wrap[1], S.wrap[2] = 0, 0
				return caps, nil
			end
		end
	end
	return nil, ends
end

local function Lanes(S, full, forged, bar, list, reach, pixel)
	local x0, y0, boxW, boxH, rim, wrap = S.x0, S.y0, S.boxW, S.boxH, S.rim, S.wrap
	local thickness = full and max(1, rim + reach - 1) or 1
	while thickness > 1 and not ASSETS[Named("Rail", thickness)] do thickness = thickness - 1 end
	local touching, loose = List(S, "touching"), List(S, "loose")
	for _, o in ipairs(S.plain) do
		if not (o.cut or bar and o.other) then
			touching[#touching + 1] = Copy(S, o, o.clear)
			if not o.card then loose[#loose + 1] = touching[#touching] end
		end
	end
	local fenced = List(S, "fenced")
	for i, o in ipairs(loose) do fenced[i] = o end
	for _, o in ipairs(list) do
		if o.icon then fenced[#fenced + 1] = o end
	end
	local railName = Named("Rail", thickness)
	local lanes = S.lanes
	local out = full and reach or max(reach, 1)
	lanes[1][1], lanes[1][2], lanes[1][3] = railName, thickness, y0 + out
	lanes[2][1], lanes[2][2], lanes[2][3] = railName, thickness, y0 - boxH - out + thickness
	if forged then
		local least = pixel <= 2 / 3 and 3 or 2
		local want = max(least, min(8, floor(3 / pixel + 0.5), floor(boxH / 5)))
		for side = 1, 2 do
			for size = want, least, -1 do
				local edge = side == 1 and y0 - rim + 1 + size or y0 - boxH + rim - 1
				local forge = Named("Forge", size)
				if ASSETS[forge] and Free(touching, x0 - wrap[1], edge, boxW + wrap[1] + wrap[2], size) then
					lanes[side][1], lanes[side][2], lanes[side][3] = forge, size, edge
					break
				end
			end
		end
	end
end

local function Ringed(self, S, pixel, ring, forged, list, lane, from, to)
	local weight, edge = lane[2], lane[3]
	local yoke = lane[1]:find("^Forge") ~= nil and self.yoke.target
	local gl, gr, gs
	if yoke then
		gl, gr = self:Edges(yoke)
		gs = W.ScaleFactor(yoke)
	end
	if yoke and Known(gl) and Known(gr) and Plain(gs) then
		local far = max(math.abs(edge - ring.y), math.abs(edge - weight - ring.y))
		local near = (edge - ring.y) * (edge - weight - ring.y) < 0 and 0 or min(math.abs(edge - ring.y), math.abs(edge - weight - ring.y))
		local gilt = (gr - gl) * gs / pixel / 2 + 1
		local chord = near < gilt and math.sqrt(gilt * gilt - near * near) or gilt
		local stop = ring.left and math.ceil(ring.x + chord) + 1 or floor(ring.x - chord) - 1
		if (stop - ring.x) ^ 2 + far * far < (ring.r - 1) ^ 2 then
			if ring.left and stop < from and Free(S.fenced, stop, edge, from - stop, weight) then
				from = stop
			elseif not ring.left and stop > to and Free(S.fenced, to, edge, stop - to, weight) then
				to = stop
			end
		end
	else
		local d = max(math.abs(edge - ring.y), math.abs(edge - weight - ring.y))
		if d < ring.r then
			local chord = math.sqrt(ring.r * ring.r - d * d)
			if ring.left then
				local touch = floor(ring.x + chord)
				if touch < from and Free(forged and S.fenced or list, touch, edge, from - touch, weight) then from = touch end
			else
				local touch = math.ceil(ring.x - chord)
				if touch > to and Free(forged and S.fenced or list, to, edge, touch - to, weight) then to = touch end
			end
		end
	end
	return from, to, yoke
end

local function AddRun(S, runs, side, start, stop)
	local pool = S.runPool
	if not pool then
		pool = {}
		S.runPool = pool
	end
	S.nrun = S.nrun + 1
	local run = pool[S.nrun]
	if not run then
		run = {}
		pool[S.nrun] = run
	end
	run[1], run[2], run[3] = side, start, stop
	runs[#runs + 1] = run
end

local function Rails(self, S, pixel, ring, forged, bar, list, ends, caps, weights)
	local x0, boxW, wrap = S.x0, S.boxW, S.wrap
	local runs = List(S, "runs")
	S.nrun = 0
	local reached1, reached2 = false, false
	for side = 1, 2 do
		local lane = S.lanes[side]
		local rail, weight, edge = lane[1], lane[2], lane[3]
		local railed = ASSETS[rail] ~= nil
		local from, to = x0 - wrap[1], x0 + boxW + wrap[2]
		local yoke
		if ring then from, to, yoke = Ringed(self, S, pixel, ring, forged, list, lane, from, to) end
		local cuts = List(S, "cuts")
		local pool = S.cutPool
		if not pool then
			pool = {}
			S.cutPool = pool
		end
		for _, o in ipairs(list) do
			local split = o.cut or bar and o.other
			local clear = (forged or split) and 1 or o.clear
			if (o.icon or split) and from < o.r + clear and o.l - clear < to and edge - weight < o.t + clear and o.b - clear < edge then
				S.ncut = S.ncut + 1
				local cut = pool[S.ncut]
				if not cut then
					cut = {}
					pool[S.ncut] = cut
				end
				cut[1], cut[2], cut[3] = floor(o.l - clear), math.ceil(o.r + clear), split
				cuts[#cuts + 1] = cut
			end
		end
		table.sort(cuts, CutOrder)
		if cuts[1] and cuts[1][1] - from <= 1 then reached1 = true end
		if cuts[#cuts] and to - cuts[#cuts][2] <= 1 then reached2 = true end
		local start = from
		for i = 1, #cuts + 1 do
			local stop = cuts[i] and min(cuts[i][1], to) or to
			local beside = cuts[i] and cuts[i][3] or i > 1 and cuts[i - 1][3]
			local shortest = beside and max(1, ends and ends.width or caps and caps.width or 1) or 1
			if railed and stop - start >= shortest and Free(yoke and S.loose or S.touching, start, edge, stop - start, weight) then
				AddRun(S, runs, side, start, stop)
				weights[side] = rail
				if start == from then reached1 = true end
				if stop == to then reached2 = true end
			end
			if cuts[i] then start = max(start, cuts[i][2]) end
		end
	end
	return reached1, reached2
end

local function ForgeCrest(self, S, pixel)
	local weight, edge = S.lanes[1][2], S.lanes[1][3]
	local margin = floor(2 / pixel + 0.5)
	local guard = List(S, "guard")
	for i, o in ipairs(S.pieces) do guard[i] = o end
	for _, text in ipairs(self.texts or EMPTY) do
		local l, r, t, b = self:Edges(text)
		local sc = W.ScaleFactor(text)
		if Known(l) and Known(r) and Known(t) and Known(b) and Plain(sc) then
			local o = Rec(S)
			o.l, o.r, o.t, o.b, o.clear = l * sc / pixel, r * sc / pixel, t * sc / pixel, b * sc / pixel, floor(3 / pixel + 0.5)
			guard[#guard + 1] = o
		end
	end
	for _, n in ipairs(CREST_SIZES) do
		local name = Named("Crest", n)
		local spec = ASSETS[name]
		local cx = spec and floor(S.x0 + (S.boxW - spec[1]) / 2 + 0.5)
		if spec and n <= 6 * weight + 2 and Free(guard, cx - margin, edge - 1 + spec[2] + margin, spec[1] + 2 * margin, spec[2] + 2 * margin) then
			return name, cx
		end
	end
end

local function DrawRails(self, S)
	local ox, oy = S.ox, S.oy
	for _, run in ipairs(S.runs) do
		local side, x, length = run[1], run[2], run[3] - run[2]
		local lane = S.lanes[side]
		local rail, weight, edge = lane[1], lane[2], lane[3]
		local isForge = rail:find("^Forge") ~= nil
		local piece = ASSETS[rail][1]
		local tipName = isForge and Named("Tip", weight)
		local tip = tipName and ASSETS[tipName]
		if tip and length >= 2 * tip[1] + 2 then
			self:Place(tipName, x - ox, oy - edge, false, side == 2)
			self:Place(tipName, x + length - tip[1] - ox, oy - edge, true, side == 2)
			x, length = x + tip[1], length - 2 * tip[1]
		end
		while length > 0 do
			local width = isForge and min(length, piece) or length
			self:Place(rail, x - ox, oy - edge, false, side == 2, width)
			x, length = x + width, length - width
		end
	end
end

local function DrawEnds(self, S, ring, ends, caps, reached1, reached2)
	local dx, oy, wrap = S.x0 - S.ox, S.oy, S.wrap
	if caps then
		if caps.west then self:Place(caps.name, dx - caps.width, oy - caps.top) end
		if caps.east then self:Place(caps.name, dx + S.boxW, oy - caps.top, true) end
	end
	if ends then
		local tip = oy - S.y0 - ends.reach - ends.rise
		local west = ends.west and not (ring and ring.left) and (reached1 or wrap[1] == 0)
		local east = ends.east and not (ring and not ring.left) and (reached2 or wrap[2] == 0)
		if west then self:Place(ends.name, dx - wrap[1] - ends.width, tip) end
		if east then self:Place(ends.name, dx + S.boxW + wrap[2], tip, true) end
	end
end

local function KeepSwap(self, reach, joined, upper)
	self.textures.reach = reach
	local idle = joined and self.sets and self.sets[false]
	if joined then
		local _, _, _, low = self:Edges(joined)
		if Known(low) then self.spanDrop = upper - low end
	end
	if idle and idle.reach ~= reach then idle.epoch = nil end
end

function Handle:Frame(full)
	local pixel = Scale.Pixel(1)
	local left, right, top, bottom, joined, upper = SpanEdges(self)
	if not left then return end
	local base = self.height
	if base < 4 or self.width < 24 or self.target.vertical then return true end
	local list = self:Obstacles()
	if not list then return end
	local S = self.scratch
	S.ncand, S.ncut = 0, 0
	local height = Box(self, S, pixel, left, right, top, bottom, joined)
	local forged = full and self.forged
	local bar = self.kind == "bar" and not forged
	local reach = Clearance(S, list, full, forged, bar)
	local ring = Yoke(self, S, pixel)
	Classify(S, list, forged, pixel)
	if self.swaps and not joined then reach = SpanReach(self, S, reach, base, top, bottom) end
	local ends, caps
	ends, reach = Ends(self, S, full, forged, list, reach)
	caps, ends = Caps(self, S, full, forged, ends, joined, upper)
	Lanes(S, full, forged, bar, list, reach, pixel)
	local weights = self.weights
	if not weights then
		weights = {}
		self.weights = weights
	end
	weights[1], weights[2] = nil, nil
	local reached1, reached2 = Rails(self, S, pixel, ring, forged, bar, list, ends, caps, weights)
	local crest, crestX
	if full and weights[1] and weights[1]:find("^Forge") then crest, crestX = ForgeCrest(self, S, pixel) end
	DrawRails(self, S)
	if crest then self:Place(crest, crestX - S.ox, S.oy - S.lanes[1][3] + 1 - ASSETS[crest][2]) end
	DrawEnds(self, S, ring, ends, caps, reached1, reached2)
	self.height = height
	if self.swaps then KeepSwap(self, reach, joined, upper) end
	return true
end

local HOLES = { 14, 17, 20, 24, 28, 32, 38, 44, 52, 60, 70, 80 }

function Handle:Rank(family, flipX)
	local hole = min(self.width, self.height) / 2 + 1
	local index = #HOLES
	for i = #HOLES, 1, -1 do
		if HOLES[i] >= hole then index = i end
	end
	while index > 1 and not ASSETS[Named(family, HOLES[index])] do index = index - 1 end
	local name = Named(family, HOLES[index])
	local spec = ASSETS[name]
	if not spec or not spec[6] then return end
	self:Piece(name, "TOPLEFT", "CENTER", -(flipX and spec[1] - spec[5] or spec[5]), spec[6], flipX)
end

function Handle:Ring(full)
	local side = min(self.width, self.height)
	if side < 24 or not full then return end
	local ring = ASSETS[Named("Ring", side)] and side or floor((side + 1) / 2) * 2
	if not ASSETS[Named("Ring", ring)] then ring = ring + 2 end
	if not ASSETS[Named("Ring", ring)] then return end
	self:Piece(Named("Ring", ring), "CENTER", "CENTER", 0, 0, self.mirror)
	if not full or self.player then return end
	if self.boss then
		self:Rank("BossPendantR")
	elseif self.elite then
		self:Rank("ElitePendantR")
	end
end

local CORNER_SIZES = { 40, 32, 24, 20, 16, 12 }

function Handle:Corners(full)
	local block, chrome = self.block, self.chrome
	if not full or not (chrome and chrome.visible) then return end
	if block then block:Begin() end
	local found = block and block:Obstacles() or not block and EMPTY
	if not found then return end
	local pixel = Scale.Pixel(1)
	local S = Scratch(self)
	S.nrec = 0
	local list = List(S, "corners")
	for _, o in ipairs(found) do
		if not o.card then list[#list + 1] = o end
	end
	for _, region in ipairs(self.inside or EMPTY) do
		local l, r, t, b = self:Edges(region)
		local f = W.ScaleFactor(region)
		if W.IsSecret(l) or W.IsSecret(r) or W.IsSecret(t) or W.IsSecret(b) then return end
		if Known(l) and Known(r) and Known(t) and Known(b) and Plain(f) then
			local o = Rec(S)
			o.l, o.r, o.t, o.b, o.clear = l * f / pixel, r * f / pixel, t * f / pixel, b * f / pixel, 1
			list[#list + 1] = o
		end
	end
	for _, bar in ipairs(self.bars or EMPTY) do
		local shown = type(bar.IsVisible) == "function" and bar:IsVisible()
		if W.IsSecret(shown) then return end
		local l, r, t, b = self:Edges(bar)
		local f = W.ScaleFactor(bar)
		if shown and Known(l) and Known(r) and Known(t) and Known(b) and Plain(f) then
			local rim = bar.rimOutset or W.Border(bar)
			local o = Rec(S)
			o.l, o.r, o.t, o.b, o.clear = (l - rim) * f / pixel, (r + rim) * f / pixel, (t + rim) * f / pixel, (b - rim) * f / pixel, 1
			list[#list + 1] = o
		end
	end
	local left, _, top = self:Edges(self.target)
	if not (Known(left) and Known(top)) then return end
	left, top = left * self.factor / pixel, top * self.factor / pixel
	for _, n in ipairs(CORNER_SIZES) do
		local name = Named("Corner", n)
		local spec = ASSETS[name]
		local out = 0
		if spec and n * 3 <= self.height * 2 then
			local w, h = spec[1], spec[2]
			local fits = true
			for corner = 1, 4 do
				local x = (corner == 1 or corner == 3) and left - out or left + self.width + out - w
				local y = corner <= 2 and top + out or top - self.height - out + h
				fits = fits and Free(list, floor(x + 0.5), floor(y + 0.5), w, h)
			end
			if fits then
				self:Piece(name, "TOPLEFT", "TOPLEFT", -out, out)
				self:Piece(name, "TOPRIGHT", "TOPRIGHT", out, out, true)
				self:Piece(name, "BOTTOMLEFT", "BOTTOMLEFT", -out, -out, false, true)
				self:Piece(name, "BOTTOMRIGHT", "BOTTOMRIGHT", out, -out, true, true)
				return
			end
		end
	end
end

local CREST_SHARE, CREST_SINK, CREST_WIDTH, CREST_HEIGHT = 0.06, 0.25, 180, 64
local WINDOW_CRESTS = { 64, 48, 32, 20 }

function Handle:Crest(full)
	local pixel = Scale.Pixel(1)
	local height = self.height
	if self.body then
		local _, _, top = self:Edges(self.target)
		local _, _, _, bottom = self:Edges(self.body)
		local f = W.ScaleFactor(self.body)
		if not (Known(top) and Known(bottom) and Plain(f)) then return end
		height = (top * self.factor - bottom * f) / pixel
	end
	if not full or not self.span and self.width * pixel < CREST_WIDTH or height * pixel < CREST_HEIGHT then return end
	if not self.inside or not next(self.inside) then return end
	local root = Scale.Root()
	local left, right, top = self:Edges(self.target)
	local _, rootRight, rootTop = self:Edges(root)
	if not (Known(top) and Known(right) and Plain(rootTop) and Plain(rootRight) and Known(left)) then return end
	local S = Scratch(self)
	S.nrec = 0
	local list = List(S, "crest")
	for _, region in ipairs(self.inside) do
		local shown = type(region.IsVisible) ~= "function" or region:IsVisible()
		local l, r, t, b = self:Edges(region)
		local f = W.ScaleFactor(region)
		if W.IsSecret(shown) or W.IsSecret(l) or W.IsSecret(r) or W.IsSecret(t) or W.IsSecret(b) then return end
		if shown and (l ~= nil or r ~= nil or t ~= nil or b ~= nil) then
			if not (Known(l) and Known(r) and Known(t) and Known(b) and Plain(f)) then return end
			local o = Rec(S)
			o.l, o.r, o.t, o.b, o.clear = l * f / pixel, r * f / pixel, t * f / pixel, b * f / pixel, 1
			list[#list + 1] = o
		end
	end
	local edge, origin = top * self.factor / pixel, left / self.pixel
	local above = List(S, "above")
	for card in pairs(W.Cards) do
		local owner = card.owner
		if card ~= self.chrome and card.visible then
			local shown = owner:IsVisible()
			local l, r, t, b = self:Edges(owner)
			local f = W.ScaleFactor(owner)
			if not W.IsSecret(shown) and shown and Known(l) and Known(r) and Known(t) and Known(b) and Plain(f) and b * f / pixel - edge > 0.5 then
				local reach = card.shadowState and ns.Tokens.Size("shadow") * f / pixel or 0
				local o = Rec(S)
				o.l, o.r, o.t, o.b, o.clear = l * f / pixel - reach, r * f / pixel + reach, t * f / pixel + reach, b * f / pixel - reach, 1
				above[#above + 1] = o
			end
		end
	end
	for _, n in ipairs(WINDOW_CRESTS) do
		local name = Named("Crest", n)
		local spec = ASSETS[name]
		if spec and (self.span and spec[1] * self.span <= self.width or not self.span and n <= self.width * CREST_SHARE) then
			local x, sink = floor(origin + floor(self.width / 2 - spec[1] / 2 + 0.5) + 0.5), floor(spec[2] * CREST_SINK)
			if rootTop / pixel - edge >= spec[2] - sink and x >= 0 and x + spec[1] <= rootRight / pixel and Free(list, x, floor(edge + 0.5), spec[1], sink) and Free(above, x, floor(edge + 0.5) - sink + spec[2], spec[1], spec[2]) then
				self:Piece(name, "BOTTOM", "TOP", 0, -sink)
				return
			end
		end
	end
end

local function Spanned(self)
	local shown = self.span:IsVisible()
	if W.IsSecret(shown) then return nil end
	return shown and true or false
end

local function Select(self, key)
	if key == self.key then return false end
	local textures = self.textures
	if self.key == nil then
		self.key, textures.epoch = key, nil
		return true
	end
	local sets = self.sets or {}
	self.sets = sets
	textures.used = self.used
	sets[self.key] = textures
	for i = 1, self.used do textures[i]:Hide() end
	textures = sets[key] or { used = 0 }
	self.key, self.textures, self.used = key, textures, textures.used
	return true
end

local function Draw(self)
	self.textures.epoch = nil
	if self.hold then return end
	local visible = self.owner:IsVisible()
	if not W.IsSecret(visible) and not visible then
		self.stale = true
		return
	end
	self.stale = nil
	if not W.MayMove(self.owner) then
		if not self.queued then
			self.queued = true
			if not self.requeue then
				self.requeue = function()
					self.queued = false
					self:Restyle()
				end
			end
			ns.Combat.Queue(self.requeue)
		end
		return
	end
	self.used = 0
	local level = W.Setting("ornaments")
	if level == "Off" or W.Setting("cardMaterial") == "Glass" or W.Medallions() or self.enabled == false or self.joined or self.bare then
		for _, texture in ipairs(self.textures) do texture:Hide() end
		return
	end
	self:Begin()
	local width, height = self.target:GetWidth(), self.target:GetHeight()
	if not (Plain(width) and Plain(height)) then
		local root, l, r, t, b = W.LocalRect(self.target)
		local scale = root and self.target:GetEffectiveScale()
		if Plain(scale) then width, height = (r - l) / scale, (t - b) / scale end
	end
	local factor = W.ScaleFactor(self.owner)
	local done = false
	if Plain(width) and Plain(height) and Plain(factor) then
		self.pixel, self.factor = Scale.Pixel(1) / factor, factor
		if Plain(self.pixel) then
			self.width, self.height = floor(width / self.pixel + 0.5), floor(height / self.pixel + 0.5)
			local full = level == "Full"
			done = true
			if self.kind == "bar" then done = self:Frame(full)
			elseif self.kind == "ring" then self:Ring(full)
			elseif self.kind == "crest" then self:Crest(full)
			elseif self.kind == "corners" then self:Corners(full)
			end
		end
	end
	for i = self.used + 1, #self.textures do self.textures[i]:Hide() end
	self.textures.epoch = done and self.epoch or nil
	if self.swaps then
		if done then
			self.tries = nil
		elseif (self.tries or 0) < 3 then
			self.tries = (self.tries or 0) + 1
			if not self.retry then
				self.retry = function()
					if self.textures.epoch ~= self.epoch and Spanned(self) == self.key then Draw(self) end
				end
			end
			C_Timer.After(0, self.retry)
		end
	end
	for _, dependent in ipairs(self.dependents or EMPTY) do dependent:Restyle() end
end

function Handle:Restyle()
	self.epoch, self.tries = (self.epoch or 0) + 1, nil
	if self.swaps then
		local key = Spanned(self)
		if key ~= nil then Select(self, key) end
	end
	Draw(self)
end

function Handle:Swap()
	local key = Spanned(self)
	if key == nil then return self:Restyle() end
	if not Select(self, key) then return end
	self.tries = nil
	local textures = self.textures
	if textures.epoch ~= self.epoch then return Draw(self) end
	for i = 1, self.used do
		if textures[i].placed then textures[i]:Show() end
	end
end

function Handle:Yield(frame)
	local l, r, t, b, f
	if frame then
		l, r, t, b = self:Edges(frame)
		f = W.ScaleFactor(frame)
	end
	local known = frame and Known(l) and Known(r) and Known(t) and Known(b) and Plain(f)
	local own, gap = W.ScaleFactor(self.owner), max(4, 3 * Scale.Pixel(1))
	for i = 1, self.used do
		local texture = self.textures[i]
		local hide = not known or not Plain(own)
		if not hide then
			local tl, tr, tt, tb = self:Edges(texture)
			hide = not (Known(tl) and Known(tr) and Known(tt) and Known(tb))
				or (tl * own < r * f + gap and l * f < tr * own + gap and tb * own < t * f + gap and b * f < tt * own + gap)
		end
		if hide then texture:Hide() end
	end
end

function W.IsOrnament(widget)
	return getmetatable(widget) == Handle
end

function W.OrnamentExtent(roots)
	local found = {}
	W.RestyleUnder(roots, function(widget)
		if getmetatable(widget) ~= Handle then return false end
		widget.unbounded = true
		found[#found + 1] = widget
		return true
	end)
	local l, r, t, b
	for _, handle in ipairs(found) do
		handle.unbounded = nil
		for i = 1, handle.used do
			local texture = handle.textures[i]
			if texture:IsVisible() then
				local x0, x1, y1, y0 = Edges(texture)
				local f = W.ScaleFactor(texture)
				if Known(x0) and Known(x1) and Known(y0) and Known(y1) and Plain(f) then
					x0, x1, y0, y1 = x0 * f, x1 * f, y0 * f, y1 * f
					l, r, t, b = min(l or x0, x0), max(r or x1, x1), max(t or y1, y1), min(b or y0, y0)
				end
			end
		end
	end
	if #found > 0 then W.RestyleUnder(roots, W.IsOrnament) end
	return l, r, t, b
end

function W.Ornament(owner, kind, target, passive)
	target = target or owner
	local handle = setmetatable({ owner = owner, target = target, kind = kind, textures = {}, used = 0 }, Handle)
	if not passive and type(target.HookScript) == "function" then
		target:HookScript("OnSizeChanged", function() handle:Restyle() end)
		if target ~= owner then
			target:HookScript("OnShow", function()
				handle.enabled = true
				handle:Restyle()
			end)
			target:HookScript("OnHide", function()
				handle.enabled = false
				handle:Restyle()
			end)
		end
	end
	local function wake()
		if handle.stale then handle:Restyle() end
	end
	local frame = owner
	while frame and frame ~= UIParent do
		if type(frame.HookScript) == "function" then
			frame:HookScript("OnShow", wake)
		end
		frame = type(frame.GetParent) == "function" and frame:GetParent() or nil
	end
	handle:Restyle()
	if passive then return handle end
	return W.Track(handle)
end
