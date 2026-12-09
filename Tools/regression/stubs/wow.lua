-- wow.lua: a stub World of Warcraft API for offline tests. Extend it additively.
--
--   local Stubs = dofile("Tools/regression/stubs/wow.lua")
--   local env = Stubs.NewEnv({ width = 2560, height = 1440 })
--
-- Frames answer only the widget methods Forever documents (widget_methods.lua) and record every call
-- in frame._calls, unless env.SetQuiet(true) has made them quiet for the performance check or
-- env.SetCallLog(false) has turned the record off for a test that never reads it. Any other
-- key reads as nil, so a call to a method Forever lacks fails the test.
-- Give a method real behaviour by adding it to Object below. Lua mixins from templates, such as
-- BackdropTemplate's SetBackdrop, are not stubbed.

local unpack = unpack

local function pack(...)
	return { n = select("#", ...), ... }
end

-- Insecure(env, hook, ...): an addon's hook runs with the addon's own taint, outside any secure context its caller ran
-- in, as the client runs a hooksecurefunc or HookScript hook; the caller's context comes back after it, also when the
-- hook throws, whose error then reaches the caller unchanged.
local function Insecure(env, hook, ...)
	local secure = env._secure
	env._secure = false
	local ok, err = pcall(hook, ...)
	env._secure = secure
	if not ok then
		error(err, 0)
	end
end

-- origin() -> the addon file whose code made the object being created, or false when a test, a scene or a fake made
-- it. Only an environment made while the global PIXEL_AUDIT is set records it (pixel_audit_lib.lua).
-- The kit's placement helpers (Widgets.Point, Fill and Size) place for their caller, so a region they place is the
-- caller's: the first addon file up the stack outside them. When the kit replays a placement (on a rescale or a size
-- change), or Widgets.Reanchor or Widgets.ReanchorSlice anchors a region again at the points it already has (their
-- shared ReanchorRegion makes the SetPoint calls), the region keeps the file that placed it first (KEEP).
local HELPERS = { Point = true, Fill = true, Size = true }
local REPLAYS = { PlaceAgain = true, Reown = true, Refollow = true, Refill = true }
local REANCHORS = { Reanchor = true, ReanchorRegion = true }
local KIT = "Core/Widgets/Base.lua"
local KEEP = {}
local function origin()
	local helped = false
	for level = 3, 60 do
		local info = debug.getinfo(level, "Sn")
		if not info then
			return helped and KIT or false
		end
		local source = info.source
		if source:sub(1, 1) == "@" and not source:find("Tools/regression/stubs/", 1, true) then
			local path = source:sub(2):gsub("^%./", "")
			if path == KIT and (REANCHORS[info.name] or helped and (info.name == nil or REPLAYS[info.name])) then
				return KEEP
			elseif path == KIT and (helped or HELPERS[info.name]) then
				helped = true
			else
				return not path:find("^Tools/") and path
			end
		end
	end
	return helped and KIT or false
end
local function originFile()
	local found = origin()
	if found == KEEP then
		return KIT
	end
	return found
end
local function placedBy(self)
	local found = origin()
	if found ~= KEEP then
		self._placedBy = found
	elseif self._placedBy == nil then
		self._placedBy = KIT
	end
end

-- Secret values ---------------------------------------------------------------------------------

local COMPARE = "attempt to compare a secret value"
local ARITH = "attempt to perform arithmetic on a secret value"
local secretValues = setmetatable({}, { __mode = "k" })

local newSecret

-- The plain value behind a secret, or the value itself.
local function plain(value)
	local box = secretValues[value]
	if box then
		return box[1]
	end
	return value
end

-- What the game allows on a secret: storing it, passing it on, type() and concatenation. What it
-- forbids raises here: comparison, arithmetic, # and indexing. Lua cannot intercept a boolean test,
-- a comparison with a non-secret (== is plain false) or use as a table key; the secret lint covers
-- those.
local secretMeta = {
	__tostring = function()
		return "<secret>"
	end,
	__index = function()
		error("attempt to index a secret value", 2)
	end,
	__newindex = function()
		error("attempt to index a secret value", 2)
	end,
	__concat = function(a, b)
		return newSecret(plain(a) .. plain(b))
	end,
}
for _, key in ipairs({ "__lt", "__le", "__eq" }) do
	secretMeta[key] = function()
		error(COMPARE, 2)
	end
end
for _, key in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm", "__len" }) do
	secretMeta[key] = function()
		error(ARITH, 2)
	end
end

-- Lua 5.1 honours __len only on userdata, so a secret is a newproxy userdata where one exists.
local secretTemplate
if newproxy then
	secretTemplate = newproxy(true)
	for key, fn in pairs(secretMeta) do
		getmetatable(secretTemplate)[key] = fn
	end
end

-- While an environment is quiet (env.SetQuiet), one value gives one shared secret, so a fake that
-- returns a secret allocates nothing on a combat path. NIL stands for a nil value as a key.
local quietEnvs = 0
local sharedSecrets = {}
local NIL = {}

local function makeSecret(value)
	local secret = secretTemplate and newproxy(secretTemplate) or setmetatable({}, secretMeta)
	secretValues[secret] = { value }
	return secret
end

function newSecret(value)
	if quietEnvs == 0 or value ~= value then
		return makeSecret(value)
	end
	local key = value == nil and NIL or value
	local secret = sharedSecrets[key]
	if not secret then
		secret = makeSecret(value)
		sharedSecrets[key] = secret
	end
	return secret
end

-- Widgets ---------------------------------------------------------------------------------------

-- Every widget method Forever documents, as a set. Regenerate the list with
-- python3 Tools/build/gen_widget_methods.py --source <wow-ui-source on branch forever>.
local here = (debug.getinfo(1, "S").source:match("^@(.*[/\\])") or "")
local METHODS = {}
for _, name in ipairs(dofile(here .. "widget_methods.lua")) do
	METHODS[name] = true
end

-- Values a generic Get<X>() returns before Set<X>() is called.
local DEFAULTS = { Alpha = 1 }

local Object = {}
local placed, anchoringSecret, rawSize

function Object:GetName() return self._name end
function Object:GetObjectType() return self._type end
function Object:IsObjectType(t) return self._type == t end
function Object:GetParent() return self._parent end
function Object:SetParent(parent)
	local old = self._parent
	if old and old._kids then
		for i = #old._kids, 1, -1 do
			if old._kids[i] == self then
				table.remove(old._kids, i)
			end
		end
	end
	self._parent = parent
	if parent and parent._kids and self._kids then
		parent._kids[#parent._kids + 1] = self
	end
end
-- Hiding a frame stops its animation groups without running OnFinished, as the client does; a group set to final
-- alpha leaves its alpha animations' end alpha on the frame (SetToFinalAlpha, SimpleAnimGroupAPIDocumentation.lua).
local function finalAlpha(group)
	local final = group._state.ToFinalAlpha
	if not (final and final[1]) then
		return
	end
	for _, animation in ipairs(group._anims or {}) do
		local to = animation._type == "Alpha" and animation._state.ToAlpha
		if to and group._parent then
			group._parent:SetAlpha(to[1])
		end
	end
end
local function stopGroups(self)
	for _, group in ipairs(self._groups or {}) do
		if group._playedAt then
			group._playedAt = nil
			finalAlpha(group)
		end
	end
end
local function shownScripts(frame)
	if not frame._shown then return end
	local fn = frame._scripts.OnShow
	if fn then fn(frame) end
	for _, child in ipairs(frame._kids or {}) do
		shownScripts(child)
	end
end
function Object:Show()
	local changed = not self._shown
	self._shown = true
	if changed and (not self._parent or self._parent:IsVisible()) then
		shownScripts(self)
	end
end
-- Hiding a visible frame runs OnHide on it and on each shown frame under it, as the client does. Whether it was visible
-- is read from the stub's own fields, so the check makes no widget call and runs no IsVisible a test replaced.
local function onScreen(frame)
	while frame do
		if not frame._shown then return false end
		frame = frame._parent
	end
	return true
end
local function hiddenScripts(frame)
	local fn = frame._scripts.OnHide
	if fn then fn(frame) end
	for _, child in ipairs(frame._kids or {}) do
		if child._shown then hiddenScripts(child) end
	end
end
function Object:Hide()
	local visible = onScreen(self)
	self._shown = false
	stopGroups(self)
	if visible then hiddenScripts(self) end
end
function Object:SetShown(shown)
	if shown then
		Object.Show(self)
	else
		Object.Hide(self)
	end
end
function Object:IsShown() return self._shown end
function Object:IsVisible() return self._shown and (self._parent == nil or self._parent:IsVisible()) end
-- Clamping is a hint to the game's own mover; the stub keeps the flags so a caller can read them back.
function Object:SetClampedToScreen(on) self._clamped = on == true end
function Object:IsClampedToScreen() return self._clamped == true end
function Object:SetClampRectInsets(left, right, top, bottom)
	self._clampInsets = { left, right, top, bottom }
end
function Object:GetClampRectInsets()
	return unpack(self._clampInsets or { 0, 0, 0, 0 })
end
function Object:SetResizeBounds(minW, minH, maxW, maxH)
	self._resizeBounds = { minW, minH, maxW, maxH }
end
-- A size change runs OnSizeChanged, as the game does, so chrome that follows its owner's size relays out.
-- A size no script has seen yet reaches the first OnSizeChanged script when the frame is next measured, as
-- the game resolves a frame's rect on GetWidth or GetHeight: a hook set after SetSize runs inside that call.
-- After env.SetLateSizes(true) every size change waits for that measure, not only one no script has seen.
local notifySpanners
local lateSizes = false
local NOT_FRAMES
local function resize(self, w, h)
	if self._width == w and self._height == h then
		return
	end
	self._width, self._height = w, h
	local script = self._scripts.OnSizeChanged
	if script and not lateSizes then
		script(self, w, h)
	elseif not NOT_FRAMES[self._type] then
		rawset(self, "_sizeUnseen", true)
	end
	notifySpanners(self, {})
end
local function resolvePendingSizeChange(self)
	local script = rawget(self, "_sizeUnseen") and self._scripts.OnSizeChanged
	if script then
		rawset(self, "_sizeUnseen", nil)
		script(self, rawSize(self, "w"), rawSize(self, "h"))
	end
end
function Object:SetSize(w, h) resize(self, w, h) end
function Object:SetWidth(w) resize(self, w, self._height) end
function Object:SetHeight(h) resize(self, self._width, h) end
-- A frame that hangs from both corners of one target (SetAllPoints, or a TOPLEFT and a BOTTOMRIGHT point on the
-- same frame) is as big as that target plus its offsets, whatever size it was given, as in the game.
local function spanned(self, axis)
	local a, b
	for _, p in ipairs(self._points) do
		if p[1] == "TOPLEFT" then a = p elseif p[1] == "BOTTOMRIGHT" then b = p end
	end
	if not (a and b) or a[2] ~= b[2] or type(a[2]) ~= "table" or a[2] == self then
		return nil
	end
	local size
	if a[2]._points then
		size = rawSize(a[2], axis)
	else
		size = axis == "w" and a[2]:GetWidth() or a[2]:GetHeight()
	end
	if type(size) ~= "number" then
		return nil
	end
	local own, theirs = self:GetEffectiveScale(), a[2]:GetEffectiveScale()
	if type(own) == "number" and type(theirs) == "number" and own > 0 then
		size = size * theirs / own
	end
	if axis == "w" then
		return size + (b[4] or 0) - (a[4] or 0)
	end
	return size + (a[5] or 0) - (b[5] or 0)
end
-- A frame whose size comes from its anchors (spanned on a target) runs OnSizeChanged when that size changes, from a
-- SetPoint or from its target's resize, as the game does; regions that are not frames have no such script.
NOT_FRAMES = { Texture = true, FontString = true, Line = true, MaskTexture = true }
local function spanSize(frame)
	if not (spanned(frame, "w") or spanned(frame, "h")) then
		return nil
	end
	return rawSize(frame, "w"), rawSize(frame, "h")
end
local function spanChanged(frame)
	if NOT_FRAMES[frame._type] then
		return false
	end
	local ok, w, h = pcall(spanSize, frame)
	if not ok or w == nil then
		return false
	end
	local last = rawget(frame, "_lastSpan")
	if last and last[1] == w and last[2] == h then
		return false
	end
	rawset(frame, "_lastSpan", { w, h })
	local script = frame._scripts and frame._scripts.OnSizeChanged
	if script and (last or (type(w) == "number" and w > 0) or (type(h) == "number" and h > 0)) then
		if lateSizes then rawset(frame, "_sizeUnseen", true) else script(frame, w, h) end
	end
	return true
end
function notifySpanners(self, seen)
	local set = rawget(self, "_spanners")
	if not set then
		return
	end
	for frame in pairs(set) do
		if not seen[frame] then
			seen[frame] = true
			if spanChanged(frame) then
				notifySpanners(frame, seen)
			end
		end
	end
end
function rawSize(self, axis)
	if axis == "w" then
		return spanned(self, "w") or self._width
	end
	return spanned(self, "h") or self._height
end
-- A region whose anchoring is secret answers its geometry as secrets (see anchoringSecret below).
local function veil(self, value)
	if value ~= nil and anchoringSecret(self) then
		return newSecret(value)
	end
	return value
end
function Object:GetWidth()
	resolvePendingSizeChange(self)
	return veil(self, rawSize(self, "w"))
end
function Object:GetHeight()
	resolvePendingSizeChange(self)
	return veil(self, rawSize(self, "h"))
end
function Object:GetSize() return self:GetWidth(), self:GetHeight() end

-- A font string's text metrics. The stub has none, so GetUnboundedStringWidth answers nil and IsTruncated
-- false, unless the environment installs env._textWidth(text, fontPath, size) -> width (the renderer's
-- glyph measure, or a test's); then a string answers its text's width in its font, and IsTruncated is true
-- when the string is narrower than its text, as the game answers for a string with word wrap off.
-- plainText(text) -> the text without its escapes, as the game measures it: colour codes, links and textures go.
local function plainText(text)
	return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""))
end

local function measured(self)
	local stored = self._state.UnboundedStringWidth
	if stored then
		return stored[1]
	end
	local measure = self._env and self._env._textWidth
	local text = self._state.Text
	if type(measure) ~= "function" or not text or type(text[1]) ~= "string" then
		return nil
	end
	local path, size = Object.GetFont(self)
	return measure(plainText(text[1]), path, type(size) == "number" and size or 12)
end
function Object:GetUnboundedStringWidth() return measured(self) end
function Object:GetStringWidth()
	local width, own = measured(self), self:GetWidth()
	if width and type(own) == "number" and own > 0 then
		width = math.min(width, own)
	end
	return veil(self, width)
end
-- A wrapping string with a line cap (SetMaxLines) is truncated when its text needs more lines than the cap,
-- estimated from its width in whole lines, as the game ends the last line in "...".
function Object:IsTruncated()
	local width, own = measured(self), self:GetWidth()
	local wrap = self._state.WordWrap
	if not width or type(own) ~= "number" or own <= 0 then
		return false
	end
	if wrap and wrap[1] ~= false then
		local cap = self._state.MaxLines
		cap = cap and cap[1]
		return type(cap) == "number" and cap > 0 and math.ceil(width / own - 0.01) > cap
	end
	return width > own + 0.01
end
-- GetNumLines and GetStringHeight answer only where the environment measures text (env._textWidth); without it
-- both answer nil, as before. A string that wraps and has a width (GetWidth) takes the lines its text wraps
-- into by the renderer's rule (Tools/render/scene.lua Scene.WrappedLines: words fill a line while they fit, a
-- word that fits nowhere takes a line of its own, an explicit "\n" starts a new line); a string with word wrap
-- off takes one line per paragraph. SetMaxLines caps the count. The height is the lines times the font's size
-- times 1.2, the renderer's line height (LINE_HEIGHT_EM), plus SetSpacing's units between each two lines. A test
-- that sets _state.StringHeight sets the height.
-- A string with no width of its own that two anchors stretch wraps in the width its anchors give it, as the game's does.
local function anchoredWidth(self)
	local own = self:GetEffectiveScale()
	local low, high
	for _, p in ipairs(self._points) do
		local point, rel, relPoint, x = p[1], p[2] or self._parent, p[3] or p[1], p[4] or 0
		local side = point:find("LEFT", 1, true) and "low" or point:find("RIGHT", 1, true) and "high"
		if side and type(rel) == "table" and type(rel.GetLeft) == "function" then
			local left, right
			if rel._points and not rel._denied then
				local r = placed(rel)
				left, right = r and r.left, r and r.right
			else
				left, right = rel:GetLeft(), rel:GetRight()
			end
			local scale = rel:GetEffectiveScale()
			if left and right and type(scale) == "number" and type(own) == "number" and own > 0 then
				local edge = relPoint:find("LEFT", 1, true) and left or relPoint:find("RIGHT", 1, true) and right or (left + right) / 2
				local at = edge * scale / own + x
				if side == "low" then
					low = at
				else
					high = at
				end
			end
		end
	end
	return low and high and high > low and high - low or nil
end

local function textLines(self)
	local measure = self._env and self._env._textWidth
	local stored = self._state.Text
	if type(measure) ~= "function" or not stored or type(stored[1]) ~= "string" then
		return nil
	end
	local path, size = Object.GetFont(self)
	size = type(size) == "number" and size or 12
	local width, wrap = self:GetWidth(), self._state.WordWrap
	if not (type(width) == "number" and width > 0) and #self._points > 1 then
		width = anchoredWidth(self)
	end
	local wraps = not (wrap and wrap[1] == false) and type(width) == "number" and width > 0
	local lines = 0
	for paragraph in (plainText(stored[1]) .. "\n"):gmatch("(.-)\n") do
		local line
		for word in (paragraph .. " "):gmatch("(.-) ") do
			local candidate = line and (line .. " " .. word) or word
			if wraps and line and measure(candidate, path, size) > width + 0.01 then
				lines, line = lines + 1, word
			else
				line = candidate
			end
		end
		lines = lines + 1
	end
	local cap = self._state.MaxLines
	cap = cap and cap[1]
	if type(cap) == "number" and cap > 0 then
		lines = math.min(lines, cap)
	end
	return lines, size
end
function Object:GetNumLines() return (textLines(self)) end
function Object:GetStringHeight()
	local stored = self._state.StringHeight
	if stored then
		return stored[1]
	end
	local lines, size = textLines(self)
	local spacing = self._state.Spacing
	spacing = spacing and type(spacing[1]) == "number" and spacing[1] > 0 and spacing[1] or 0
	return lines and lines * size * 1.2 + (lines - 1) * spacing
end
-- SetScale refuses a scale that is not a number, with the game's usage error.
function Object:SetScale(scale)
	if type(scale) ~= "number" or scale ~= scale then
		error("bad argument #1 to 'SetScale' (Usage: self:SetScale(scale))", 2)
	end
	self._scale = scale
end
function Object:DoesClipChildren()
	local stored = self._state.ClipsChildren
	return stored ~= nil and stored[1] == true
end
function Object:GetScale() return self._scale end
-- An object's own scale times its parent's effective scale, unless it ignores its parent's scale.
function Object:SetIgnoreParentScale(ignore) self._ignoreParentScale = not not ignore end
function Object:IsIgnoringParentScale() return self._ignoreParentScale == true end
function Object:GetEffectiveScale()
	if self._ignoreParentScale or not self._parent then
		return self._scale
	end
	local parent = self._parent
	if rawget(parent, "_calls") ~= nil and parent._denied ~= true and rawget(parent, "GetEffectiveScale") == nil then
		return self._scale * Object.GetEffectiveScale(parent)
	end
	return self._scale * parent:GetEffectiveScale()
end

local function booleanAlpha(value, yes, no)
	yes, no = yes == nil and 1 or yes, no == nil and 0 or no
	local selected = plain(value) and yes or no
	if secretValues[value] or secretValues[selected] then
		return newSecret(plain(selected))
	end
	return selected
end

-- Texture alpha is one value: SetAlpha and colour alpha writes replace each other, last write wins.
-- Forever's FloatingChatFrame.lua writes backgrounds in FCF_SetWindowAlpha with SetAlpha, then reads
-- that same opacity with GetVertexColor in FCF_GetChatWindowInfo; keep both getters in agreement.
function Object:SetAlpha(alpha)
	self._state.Alpha = pack(alpha)
	self._alpha = alpha
end

function Object:SetAlphaFromBoolean(value, yes, no)
	self._state.AlphaFromBoolean = pack(value, yes, no)
	self._alpha = booleanAlpha(value, yes, no)
end

function Object:GetAlpha()
	if type(self._alpha) == "nil" then
		return 1
	end
	return self._alpha
end

-- A texture shows whichever of a flat colour (SetColorTexture) and a file or atlas (SetTexture, SetAtlas) came last, as
-- the game does; _colourLast records which, whether or not the call log is on (Tools/render/scene.lua colourWins).
for _, field in ipairs({ "VertexColor", "ColorTexture" }) do
	Object["Set" .. field] = function(self, ...)
		local a = select(4, ...)
		if field == "ColorTexture" then
			self._state.Atlas = nil
			self._colourLast = true
		end
		self._state[field] = pack(...)
		self._alpha = a == nil and 1 or a
	end
end

function Object:GetVertexColor()
	local color = self._state.VertexColor or { 1, 1, 1 }
	return color[1], color[2], color[3], self:GetAlpha()
end

-- A frame made from a Secure template is protected. The game refuses to anchor a protected frame to a
-- region, or to a frame whose own anchors lead to one, with the error below.
local ANCHOR_REGIONS = { Texture = true, FontString = true, MaskTexture = true, Line = true }
local REGION_ANCHOR = "Action[SetPoint] failed because[Cannot anchor protected frames to regions]"

local function isProtected(object)
	return type(object._template) == "string" and object._template:find("Secure", 1, true) ~= nil
end

-- IsProtected answers whether the frame is protected and whether it is so explicitly
-- (SimpleScriptRegionAPIDocumentation.lua:540 at Forever 9dc84f0). Protection a frame takes from the protected frames
-- anchored to it is not modelled: a test that needs it gives that frame its own IsProtected.
function Object:IsProtected()
	local protected = isProtected(self)
	return protected, protected
end

-- SetForbidden marks an object forbidden for good, and IsForbidden says so (SimpleFrameScriptObjectAPIDocumentation.lua:242
-- and :288).
function Object:SetForbidden() self._forbidden = true end
function Object:IsForbidden() return self._forbidden == true end

local function anchorTarget(object, relative)
	if type(relative) == "string" then
		relative = object._env and object._env[relative]
	end
	if type(relative) ~= "table" then
		return object._parent
	end
	return relative
end

local function reachesRegion(object, seen)
	if type(object) ~= "table" or seen[object] then
		return false
	end
	if ANCHOR_REGIONS[object._type] then
		return true
	end
	seen[object] = true
	for _, p in ipairs(object._points or {}) do
		if reachesRegion(anchorTarget(object, p[2]), seen) then
			return true
		end
	end
	return false
end

local function checkAnchor(self, relative)
	if isProtected(self) and reachesRegion(anchorTarget(self, relative), {}) then
		error(REGION_ANCHOR, 3)
	end
end

local function spans(self, relative)
	local target = anchorTarget(self, relative)
	if type(target) == "table" and target ~= self then
		local set = rawget(target, "_spanners")
		if not set then
			set = setmetatable({}, { __mode = "k" })
			rawset(target, "_spanners", set)
		end
		set[self] = true
	end
end
-- A texture anchored while it is not visible keeps an invalid rect, IsRectValid false, until it is anchored again while
-- visible. This models the owner's in-game reading of 2026-11-27 on the setup's Your addons step, built while its page
-- was hidden: the switch's track frame and the dropdown read valid, while the pill's right cap, the knob and the
-- dropdown's chevron, all textures, read IsRectValid false on the page's first show and were not drawn. Frames and font
-- strings are not modelled: the reading showed them valid, and the label anchored to the track drew. A texture left
-- with no anchor after ClearAllPoints has no rect, so it reads invalid until it is anchored again.
-- It walks the fields rather than calling IsVisible, so the perf tests' widget call counts do not see the model.
local function noteAnchor(self)
	if self._type == "Texture" then
		local node = self
		while node and node._shown do node = node._parent end
		self._rectInvalid = node ~= nil or nil
	end
end
function Object:IsRectValid() return self._rectInvalid ~= true end
function Object:SetPoint(point, ...)
	noteAnchor(self)
	checkAnchor(self, (...))
	spans(self, (...))
	if self._env._trackOrigin then
		placedBy(self)
	end
	local replaced = false
	for i, existing in ipairs(self._points) do
		if existing[1] == point then
			self._points[i] = pack(point, ...)
			replaced = true
			break
		end
	end
	if not replaced then
		self._points[#self._points + 1] = pack(point, ...)
	end
	if spanChanged(self) then
		notifySpanners(self, {})
	end
end
function Object:ClearAllPoints()
	if self._type == "Texture" then self._rectInvalid = true end
	self._points = {}
end
-- SetAllPoints anchors both corners to the target, the parent by default, as in the game.
function Object:SetAllPoints(relative)
	noteAnchor(self)
	checkAnchor(self, relative)
	spans(self, relative)
	if self._env._trackOrigin then
		placedBy(self)
	end
	local target = anchorTarget(self, relative)
	self._points = { pack("TOPLEFT", target, "TOPLEFT", 0, 0), pack("BOTTOMRIGHT", target, "BOTTOMRIGHT", 0, 0) }
	if spanChanged(self) then
		notifySpanners(self, {})
	end
end
-- GetRect reads frame._rect { left, bottom, width, height } when a test sets it, otherwise a rect of the
-- frame's size at the origin, or nothing for a frame with no size.
function Object:GetNumPoints() return #self._points end
function Object:GetPoint(i)
	local p = self._points[i or 1]
	if p then
		return unpack(p, 1, p.n)
	end
end
-- env.RestrictAnchoring(frame) restricts a frame's anchoring, as the game restricts a nameplate's base frame, and
-- env.RestrictAnchoring(frame, false) lifts it. An object whose anchors lead to a restricted frame is restricted too.
-- A restricted object's IsAnchoringRestricted reads true, and GetLeft, GetRight, GetTop, GetBottom, GetCenter and
-- GetRect raise the game's FrameMeasurement error, as the owner's first live session caught on 2026-11-12. GetWidth,
-- GetHeight and GetSize still answer, as the game's GetWidth did for the same restricted health bar.
local MEASURE = "Action[FrameMeasurement] failed because[Can't measure restricted regions]"

local function restrictedBy(object, seen)
	if type(object) ~= "table" then
		return false
	end
	if object._restricted then
		return true
	end
	if seen[object] then
		return false
	end
	seen[object] = true
	for _, p in ipairs(object._points or {}) do
		if restrictedBy(anchorTarget(object, p[2]), seen) then
			return true
		end
	end
	return false
end

local function isRestricted(object)
	local env = object._env
	return env ~= nil and env._restricting == true and restrictedBy(object, {})
end

function Object:IsAnchoringRestricted() return isRestricted(self) end

-- A region with a secret aspect anchors secretly, and so does every object whose anchors lead to one: a status bar
-- given a secret value or range (SetValue adds the BarValue aspect, SimpleStatusBarAPIDocumentation.lua:355) and a
-- font string given secret text (Blizzard_RaidWarning/RaidWarning.lua:39 clears the text "so anchoring stops being
-- secret"). GetLeft, GetRight, GetTop, GetBottom, GetCenter, GetRect, GetWidth, GetHeight and GetSize then answer
-- secrets (SecretWhenAnchoringSecret), and IsAnchoringSecret reads true. env.SecretAnchoring(false) turns it off for a
-- test that compares against the plain answers.
local function markSecret(self)
	self._secretAspect = true
	if self._env then
		self._env._secretAnchors = true
	end
end

local function secretBy(object, seen)
	if type(object) ~= "table" then
		return false
	end
	if object._secretAspect then
		return true
	end
	if seen[object] then
		return false
	end
	seen[object] = true
	for _, p in ipairs(object._points or {}) do
		if secretBy(anchorTarget(object, p[2]), seen) then
			return true
		end
	end
	return false
end

function anchoringSecret(object)
	local env = object._env
	return env ~= nil and env._secretAnchors == true and env._secretAnchoring ~= false and secretBy(object, {})
end

function Object:IsAnchoringSecret() return anchoringSecret(self) end
function Object:HasAnySecretAspect() return self._secretAspect == true end
function Object:ClearText()
	self._secretAspect = nil
	self:SetText("")
end

local function refuse(self, method)
	if isRestricted(self) then
		error(self._type .. ":" .. method .. "(): " .. MEASURE .. ": attempted from: " .. self._type .. ":" .. method .. "().", 0)
	end
end

local function measure(self, method)
	refuse(self, method)
	return placed(self)
end

-- GetLeft, GetRight, GetTop, GetBottom and GetCenter resolve the object's anchors and scales down to its
-- environment's UIParent with the renderer's solver (Tools/render/scene.lua, Scene.Rect) and answer in the
-- object's own scaled units, as the game does (an edge times the object's effective scale is its screen
-- position), or nil for an object the anchors cannot place, as the game answers before a frame's rect is valid.
-- The solver caches every rect it resolves; the environment keeps one until a call that can move or resize
-- anything (any method that is not a Get, Is, Has or Can) bumps env._generation, so a walk over many regions
-- between layout changes resolves each ancestor once.
local Scene
local SCREEN_UNITS, UI_HEIGHT = 1080, 768
function placed(self)
	local env = self._env
	if not (env and env.UIParent and env.GetPhysicalScreenSize) then
		return nil
	end
	Scene = Scene or dofile(here .. "../../render/scene.lua")
	local cache = env._rectSolver
	if not cache or cache.generation ~= env._generation or cache.textWidth ~= env._textWidth then
		cache = { generation = env._generation, textWidth = env._textWidth, solver = Scene.RectSolver(env) }
		env._rectSolver = cache
	end
	local x, y, w, h = Scene.RectIn(cache.solver, self)
	if not x then
		return nil
	end
	local eff = self:GetEffectiveScale()
	local k = UI_HEIGHT / SCREEN_UNITS / (type(eff) == "number" and eff > 0 and eff or 1)
	return { left = x * k, right = (x + w) * k, top = (SCREEN_UNITS - y) * k, bottom = (SCREEN_UNITS - y - h) * k }
end
-- GetRect reads frame._rect { left, bottom, width, height } when a test sets it, otherwise a rect of the object's
-- size at the origin, or nothing for an object with no size. In an environment with _resolveRects set, an anchored
-- object answers from the same solver as GetLeft instead, and nil when its anchors cannot place it (a loop, a target
-- with no rect, one point and no size), as the game does: Edit Mode's GetScaledSelectionSides then does arithmetic
-- on nil. The solver is slow, so only the tests that hold a frame's rect turn it on.
function Object:GetRect()
	refuse(self, "GetRect")
	if self._rect then
		if anchoringSecret(self) then
			return newSecret(self._rect[1]), newSecret(self._rect[2]), newSecret(self._rect[3]), newSecret(self._rect[4])
		end
		return unpack(self._rect, 1, 4)
	end
	if #self._points > 0 and self._env and self._env._resolveRects and self._env.GetPhysicalScreenSize then
		local r = placed(self)
		if not r then
			return nil
		end
		return veil(self, r.left), veil(self, r.bottom), veil(self, r.right - r.left), veil(self, r.top - r.bottom)
	end
	if type(self._width) == "number" and type(self._height) == "number" then
		return veil(self, 0), veil(self, 0), veil(self, self._width), veil(self, self._height)
	end
end
function Object:GetLeft() local r = measure(self, "GetLeft") return veil(self, r and r.left) end
function Object:GetRight() local r = measure(self, "GetRight") return veil(self, r and r.right) end
function Object:GetTop() local r = measure(self, "GetTop") return veil(self, r and r.top) end
function Object:GetBottom() local r = measure(self, "GetBottom") return veil(self, r and r.bottom) end
function Object:GetCenter()
	local r = measure(self, "GetCenter")
	if r then
		return veil(self, (r.left + r.right) / 2), veil(self, (r.bottom + r.top) / 2)
	end
end
-- AdjustPointsOffset moves every anchor's offsets by dx, dy, as the game does.
function Object:AdjustPointsOffset(dx, dy)
	for _, p in ipairs(self._points) do
		p[4], p[5] = (p[4] or 0) + (dx or 0), (p[5] or 0) + (dy or 0)
	end
end

function Object:SetScript(name, fn) self._scripts[name] = fn end
function Object:GetScript(name) return self._scripts[name] end
function Object:HookScript(name, fn)
	local original, env = self._scripts[name], self._env
	self._scripts[name] = function(...)
		if original then original(...) end
		Insecure(env, fn, ...)
	end
end

function Object:RegisterEvent(event) self._events[event] = true end
function Object:RegisterUnitEvent(event, ...) self._events[event] = select("#", ...) > 0 and { ... } or true end
function Object:UnregisterEvent(event) self._events[event] = nil end
function Object:UnregisterAllEvents() self._events = {} end
function Object:IsEventRegistered(event)
	local registered = self._events[event]
	if type(registered) == "table" then
		return true, unpack(registered)
	end
	return registered ~= nil
end

function Object:SetAttribute(key, value) self._attributes[key] = value end
function Object:GetAttribute(key) return self._attributes[key] end

function Object:SetPassThroughButtons(...)
	assert(not self._env.InCombatLockdown() or self._env._secure, "ADDON_ACTION_BLOCKED: Button:SetPassThroughButtons()")
	self._state.PassThroughButtons = pack(...)
end

-- A frame starts one level above its parent, as in the game.
function Object:SetFrameLevel(level) self._level = level end
function Object:GetFrameLevel()
	if self._level then
		return self._level
	end
	return self._parent and self._parent:GetFrameLevel() + 1 or 0
end

-- GetFrameStrata never answers nil (SimpleFrameAPIDocumentation.lua at 9dc84f0: strata, Nilable = false). The answer follows
-- the renderer's model, which the pinned source does not spell out: a frame's own strata, else its nearest ancestor's, else
-- MEDIUM. FrameUtil.lua's SetParentMaintainRenderLayering, saving a strata across SetParent, is consistent with it. Only the
-- layers the renderer ranks count as a frame's own, so the stub and the renderer never disagree.
local STRATA = { WORLD = true, BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true, DIALOG = true, FULLSCREEN = true,
	FULLSCREEN_DIALOG = true, TOOLTIP = true }
function Object:GetFrameStrata()
	local frame = self
	while frame do
		local own = frame._state.FrameStrata
		if own and STRATA[own[1]] then
			return own[1]
		end
		frame = frame._parent
	end
	return "MEDIUM"
end

-- The frames and regions made on a frame, in creation order.
function Object:GetChildren() return unpack(self._kids) end
function Object:GetRegions() return unpack(self._regions) end
function Object:GetNumChildren() return #self._kids end
function Object:GetNumRegions() return #self._regions end

-- A button draws its label in one of its state fonts, over any font set on the label itself: the disabled font while
-- disabled, the highlight font while the pointer is over it or its highlight is locked, else the normal font (a
-- template's DisabledFont, HighlightFont and NormalFont, UI.xsd ButtonType; MainMenuFrameTemplates.xml:13-15 gives the game menu's buttons). The client swaps it as the state changes.
-- Whether it does so before or after the button's own scripts is not measured, so the stand-in swaps it after them, and
-- a script that sets the label's font back cannot pass for a fix. The client swaps it inside the button, not through
-- the label's Lua method, so by default a hook on that method does not run; Stubs.NewEnv({ stateFontHooks = true })
-- runs it, the other rule, until a client measures which one holds. A button with no font for its state leaves the
-- label alone without a call, so the call logs other tests read do not change.
local function stateFont(self, field)
	local stored = self._state[field]
	return stored and stored[1]
end

-- A font object's look beyond its face. In a strict environment SetFontObject hands a string every field of it the font
-- object defines (handOverLook), which is why SetRegionFamily (Core/Widgets/Base.lua) saves and restores it;
-- CopyFontObject copies it to a Font.
local FONT_LOOK = { "TextColor", "ShadowColor", "ShadowOffset", "Spacing", "JustifyH", "JustifyV", "IndentedWordWrap" }
local function copyStored(to, from, field)
	local stored = from._state[field]
	to._state[field] = stored and pack(unpack(stored, 1, stored.n)) or nil
end

local function showStateFont(self)
	local font
	if self._enabled == false then
		font = stateFont(self, "DisabledFontObject")
	elseif self._pointerOver or self._highlightLocked then
		font = stateFont(self, "HighlightFontObject")
	end
	font = font or stateFont(self, "NormalFontObject")
	local text = font and self:GetFontString()
	if not text then
		return
	end
	if self._env._stateFontHooks then
		text:SetFontObject(font)
	else
		getmetatable(text).__index(text, "SetFontObject")(text, font)
	end
end

-- Buttons and other controls are enabled until Disable. A change runs OnEnable or OnDisable.
local function setEnabled(self, enabled)
	enabled = not not enabled
	if self._enabled == enabled then
		return
	end
	self._enabled = enabled
	local script = self._scripts[enabled and "OnEnable" or "OnDisable"]
	if script then
		script(self)
	end
	showStateFont(self)
end
function Object:Enable() setEnabled(self, true) end
function Object:Disable() setEnabled(self, false) end
function Object:SetEnabled(enabled) setEnabled(self, enabled) end
-- Forever answers IsEnabled with a secret while the button has the ButtonState secret aspect
-- (SimpleButtonAPIDocumentation.lua:259, SecretReturnsForAspect); a test sets button._secretButtonState to model it.
function Object:IsEnabled()
	if self._secretButtonState then
		return newSecret(self._enabled)
	end
	return self._enabled
end

-- LockHighlight holds a button in its highlight state, and its label in the highlight font, until UnlockHighlight.
-- IsHighlightLocked answers whether it is held.
function Object:IsHighlightLocked() return self._highlightLocked == true end
function Object:LockHighlight()
	self._highlightLocked = true
	showStateFont(self)
end
function Object:UnlockHighlight()
	self._highlightLocked = nil
	showStateFont(self)
end

-- SetButtonState("PUSHED") presses a button and "NORMAL" releases it. A pressed button keeps the font of its pointer
-- state: no template names a pushed font.
function Object:SetButtonState(...)
	self._state.ButtonState = pack(...)
	showStateFont(self)
end

-- The pointer is over a frame while a test sets frame._mouseOver.
function Object:IsMouseOver() return self._mouseOver == true end

-- A frame takes the mouse once EnableMouse asked for it (RestedXP passes 1 for true), and IsMouseEnabled says so.
function Object:EnableMouse(enabled) self._mouse = enabled == true or enabled == 1 end
function Object:IsMouseEnabled() return self._mouse == true end

-- EnableKeyboard and EnableMouseWheel are protected functions that refuse a secret argument
-- (SimpleFrameAPIDocumentation.lua:247, SimpleScriptRegionAPIDocumentation.lua:95 at Forever 9dc84f0): addon code
-- calling one on a protected frame in combat is blocked. Otherwise the frame keeps the choice for IsKeyboardEnabled and
-- IsMouseWheelEnabled.
local function protectedChoice(self, method, enable)
	local env = self._env
	if isProtected(self) and env.InCombatLockdown() and not env._secure then
		error("ADDON_ACTION_BLOCKED: " .. self._type .. ":" .. method .. "()", 3)
	end
	if secretValues[enable] then
		error(self._type .. ":" .. method .. "(): secret values are not allowed from addon code", 3)
	end
	return enable ~= nil and enable ~= false
end
function Object:EnableKeyboard(enable) self._keyboard = protectedChoice(self, "EnableKeyboard", enable) end
function Object:IsKeyboardEnabled() return self._keyboard == true end
function Object:EnableMouseWheel(enable) self._mouseWheel = protectedChoice(self, "EnableMouseWheel", enable) end
function Object:IsMouseWheelEnabled() return self._mouseWheel == true end

-- One edit box at a time has the keyboard focus. SetFocus takes it from the box that had it and ClearFocus gives it up,
-- each change running OnEditFocusLost and OnEditFocusGained, and HasFocus says which box has it
-- (SimpleEditBoxAPIDocumentation.lua:20, :408 and :668 at Forever 9dc84f0).
local function runFocusScript(box, script)
	local handler = box._scripts[script]
	if handler then
		handler(box)
	end
end
function Object:SetFocus()
	local env = self._env
	local previous = env._focus
	if previous == self then
		return
	end
	env._focus = self
	if previous then
		runFocusScript(previous, "OnEditFocusLost")
	end
	runFocusScript(self, "OnEditFocusGained")
end
function Object:ClearFocus()
	local env = self._env
	if env._focus ~= self then
		return
	end
	env._focus = nil
	runFocusScript(self, "OnEditFocusLost")
end
function Object:HasFocus() return self._env._focus == self end

-- RegisterForClicks names the clicks a button takes (SimpleButtonAPIDocumentation.lua:271 at Forever 9dc84f0);
-- env.TakesClick(button, mouseButton) answers whether a press and release of that mouse button fires its OnClick. A button
-- that never registered takes every click here, where the client's takes only LeftButtonUp.
function Object:RegisterForClicks(...)
	local clicks = self._clicks or {}
	for click in pairs(clicks) do
		clicks[click] = nil
	end
	for i = 1, select("#", ...) do
		clicks[(select(i, ...))] = true
	end
	self._clicks = clicks
end

-- An object's own alpha times its parent's effective alpha, unless it ignores its parent's alpha. A test sets
-- env._stalled to model animations the client never steps: a playing Alpha animation holds its frame at its start alpha.
function Object:SetIgnoreParentAlpha(ignore) self._ignoreParentAlpha = not not ignore end
function Object:IsIgnoringParentAlpha() return self._ignoreParentAlpha == true end
function Object:GetEffectiveAlpha()
	local alpha = self:GetAlpha()
	if self._env._stalled then
		for _, group in ipairs(self._groups or {}) do
			for _, animation in ipairs(group._playedAt and group._anims or {}) do
				local from = animation._type == "Alpha" and animation._state.FromAlpha
				alpha = from and from[1] or alpha
			end
		end
	end
	if self._ignoreParentAlpha or not self._parent then
		return alpha
	end
	return alpha * self._parent:GetEffectiveAlpha()
end

-- A test sets frame._denied to model an object enforcing access restrictions, such as an aura button
-- while auras are secret: CanBeAccessedInContext reads false and every other method raises the client's
-- forbidden-object error. A function _denied denies while it returns true, and objects made under it inherit it.
local function denied(self)
	local deny = self._denied
	return deny == true or type(deny) == "function" and deny() == true
end
function Object:CanBeAccessedInContext() return not denied(self) end

local ObjectMeta = {}

-- GetSourceLocation answers where the object was made, as the client does (SimpleScriptRegionAPIDocumentation.lua:294,
-- a string that is never nil): the file and line of the first caller outside the stub. A test's stand-in for a Blizzard
-- frame answers its fixture's file, which, like Blizzard's own, names no other addon. The answer lives beside the object,
-- not on it, so a test that lists an object's fields does not change when a fixture's lines move.
local STUB_FILE = "Tools/regression/stubs/"
local sources = setmetatable({}, { __mode = "k" })
local function madeAt()
	for level = 3, 60 do
		local info = debug.getinfo(level, "Sl")
		if not info then
			break
		end
		local source = info.source
		if source:sub(1, 1) == "@" and not source:find(STUB_FILE, 1, true) then
			return source:sub(2):gsub("^%./", "") .. ":" .. info.currentline
		end
	end
	return STUB_FILE .. "wow.lua"
end
function Object:GetSourceLocation() return sources[self] end

local function newObject(env, objectType, name, parent)
	local object = setmetatable({
		_env = env, _type = objectType, _name = name, _parent = parent, _calls = {}, _state = {}, _lastAlpha = false,
		_scripts = {}, _events = {}, _attributes = {}, _points = {}, _scale = 1, _shown = true,
		_kids = {}, _regions = {}, _enabled = true, _origin = env._trackOrigin and originFile(),
		_denied = parent and type(rawget(parent, "_denied")) == "function" and parent._denied or nil,
	}, ObjectMeta)
	sources[object] = madeAt()
	return object
end

-- An AnimationGroup plays from the stub clock (env._now) when Play is called, so a render can sample its
-- animations at a later time; Stop and Finish end it, and Pause holds it until Play. Stop runs OnStop on a group that was playing, as the
-- client's engine does when it stops a slot's shown animations (Blizzard_CustomAuraButton.lua:694-705; OnStop: GamepadReticle.lua:70).
-- The group lists its animations in _anims and the frame its groups in _groups.
function Object:Play()
	self._playedAt, self._paused = self._env._now, nil
	local onPlay = self._scripts and self._scripts.OnPlay
	if onPlay then onPlay(self) end
end
function Object:Stop()
	local was = self._playedAt ~= nil or self._paused
	self._playedAt, self._paused = nil, nil
	local onStop = was and self._scripts and self._scripts.OnStop
	if onStop then onStop(self) end
end
function Object:Finish() self._playedAt, self._paused = nil, nil end
function Object:Pause() if self._playedAt then self._playedAt, self._paused = nil, true end end
function Object:IsPaused() return self._paused == true end
function Object:IsPlaying() return self._playedAt ~= nil end

-- A status bar draws its fill with a texture region that GetStatusBarTexture returns.
function Object:SetStatusBarTexture(asset)
	if not self._barTexture then
		self._barTexture = newObject(self._env, "Texture", nil, self)
		self._regions[#self._regions + 1] = self._barTexture
	end
	self._barTexture:SetTexture(asset)
end
function Object:GetStatusBarTexture() return self._barTexture end
-- A status bar runs OnValueChanged when SetValue changes its value, and OnMinMaxChanged when SetMinMaxValues changes
-- its range, as the game does. Other frames only store what they are given.
function Object:SetValue(value, ...)
	if secretValues[value] then
		markSecret(self)
	end
	local stored = self._state.Value
	local changed = not (stored and rawequal(stored[1], value))
	self._state.Value = pack(value, ...)
	local script = self._type == "StatusBar" and changed and self._scripts.OnValueChanged
	if script then script(self, value) end
end
function Object:SetMinMaxValues(low, high)
	if secretValues[low] or secretValues[high] then
		markSecret(self)
	end
	local stored = self._state.MinMaxValues
	local changed = not (stored and rawequal(stored[1], low) and rawequal(stored[2], high))
	self._state.MinMaxValues = pack(low, high)
	local script = self._type == "StatusBar" and changed and self._scripts.OnMinMaxChanged
	if script then script(self, low, high) end
end

-- A Cooldown frame draws its countdown numbers with a font string that GetCountdownFontString returns,
-- centred on the frame until the addon anchors it, as the engine does. Other frames have none.
function Object:GetCountdownFontString()
	if self._type ~= "Cooldown" then
		return nil
	end
	if not self._countdown then
		local text = newObject(self._env, "FontString", nil, self)
		text._font = true
		text._template = "GameFontHighlight"
		text._state.DrawLayer = pack("OVERLAY", 0)
		self._regions[#self._regions + 1] = text
		text:SetPoint("CENTER", self, "CENTER", 0, 0)
		self._countdown = text
	end
	return self._countdown
end

-- A Cooldown keeps, as _lastCooldown, the arguments of the setter that last started it (each setter also keeps its own
-- state, as any setter does), and Clear sets it to false: the cooldown runs again only once a setter starts it. The
-- renderer reads false as cleared whether or not the call log is on (Tools/render/scene.lua Scene.CooldownFraction).
local COOLDOWN_SETTERS = { "SetCooldown", "SetCooldownDuration", "SetCooldownFromDurationObject",
	"SetCooldownFromExpirationTime", "SetCooldownUNIX" }
for _, method in ipairs(COOLDOWN_SETTERS) do
	local field = method:sub(4)
	Object[method] = function(self, ...)
		self._state[field] = pack(...)
		self._lastCooldown = { field = field, args = self._state[field] }
	end
end
function Object:Clear()
	if self._type == "Cooldown" then
		self._lastCooldown = false
	end
end

-- A FontString has a font once it inherits a template or SetFont or SetFontObject gives it one.
-- Until then SetText and SetFormattedText raise the game's "Font not set" error.
local function needFont(self, method)
	if self._type == "FontString" and not self._font then
		error("FontString:" .. method .. "(): Font not set", 3)
	end
end
local function fontGiven(self, method, font, height)
	if method == "SetFont" then
		if self._type == "FontString" and (secretValues[height] or type(height) ~= "number" or height ~= height or height <= 0 or height == math.huge) then
			error(self._type .. ":SetFont(): Invalid font height (" .. tostring(height) .. "): height must be > 0", 3)
		end
		self._font = type(font) == "string" and font ~= ""
		if rawget(_G, "STUB_FONT_ORIGINS") then
			local source = debug.getinfo(3, "S").source
			self._fontFromAddon = source:find("^@Core/") ~= nil or source:find("^@KstyleUI_") ~= nil
		end
	else
		self._font = font ~= nil
	end
end
-- buttonLabel(self) -> the font string a button shows its text in, nil for any other object or a button with none.
-- As in the client, a button's text is its label's: the button's SetText writes the label's text and its GetText
-- reads it (the game menu names its rows through the button, MainMenuFrameTemplates.lua:32 at Forever 9dc84f0). The
-- engine writes the label itself, so, as with the state font swap, the stub runs no hook on the label's own SetText.
local function buttonLabel(self)
	local stored = self._state.FontString
	return stored and stored[1]
end
local function labelMethod(label, method)
	return getmetatable(label).__index(label, method)
end
for _, method in ipairs({ "SetText", "SetFormattedText" }) do
	local field = method:sub(4)
	Object[method] = function(self, ...)
		local label = buttonLabel(self)
		if label then
			return labelMethod(label, method)(label, ...)
		end
		needFont(self, method)
		for i = 1, select("#", ...) do
			if secretValues[(select(i, ...))] then
				markSecret(self)
			end
		end
		self._state[field] = pack(...)
		self._lastText = self._state[field]
	end
end
-- The text last given, as the game answers it: the first argument, formatting arguments and all.
function Object:GetText()
	local label = buttonLabel(self)
	if label then
		return labelMethod(label, "GetText")(label)
	end
	local stored = self._state.Text
	return stored and stored[1]
end
local handOverLook

-- SetFontObject hands the object's font to the string, over a font SetFont gave it before; SetFont gives it a font of
-- its own, over the object's. GetFont answers the string's own font, else its font object's, as the game does.
for _, method in ipairs({ "SetFont", "SetFontObject" }) do
	local field = method:sub(4)
	Object[method] = function(self, ...)
		fontGiven(self, method, ...)
		self._state[field] = pack(...)
		if method == "SetFontObject" then
			self._state.Font = nil
			handOverLook(self)
		end
	end
end
-- fontObjectOf(object) -> the Font a string, edit box or Font takes its face and look from, by object or by name.
local function fontObjectOf(object)
	local from = object._state.FontObject
	from = from and from[1]
	if type(from) == "string" then
		from = object._env and object._env[from]
	end
	if type(from) == "table" and from ~= object and type(from.GetFont) == "function" then
		return from
	end
end

function Object:GetFont()
	local own = self._state.Font
	if own then
		return unpack(own, 1, own.n)
	end
	local from = fontObjectOf(self)
	if from then
		return from:GetFont()
	end
end

-- A texture's masks, in the order AddMaskTexture added them.
function Object:AddMaskTexture(mask)
	self._masks = self._masks or {}
	self._masks[#self._masks + 1] = mask
end
function Object:RemoveMaskTexture(mask)
	for i, existing in ipairs(self._masks or {}) do
		if existing == mask then
			table.remove(self._masks, i)
			return
		end
	end
end
function Object:GetNumMaskTextures() return self._masks and #self._masks or 0 end
function Object:GetMaskTexture(i) return self._masks and self._masks[i] end

-- An atlas replaces the file asset; the render harness resolves its sheet through the atlas cache.
function Object:SetTexture(...)
	self._state.Atlas = nil
	self._state.Texture = pack(...)
	self._colourLast = false
end

function Object:SetAtlas(...)
	self._state.Texture = nil
	self._state.Atlas = pack(...)
	self._colourLast = false
end

-- The file ID a texture shows: the number SetTexture last got, as the game reports it. A secret
-- file ID comes back secret: an API that takes a secret with no secret aspect marks the whole object
-- as holding secrets, so its getters return secrets too.
function Object:GetTextureFileID()
	local stored = self._state.Texture
	local value = stored and stored[1]
	if secretValues[value] ~= nil then
		return type(plain(value)) == "number" and value or nil
	end
	return type(value) == "number" and value or nil
end

-- An edit box draws its text from its own edges until SetTextInsets, or its template's TextInsets, moves it in: the
-- client answers 0, 0, 0, 0 before then (SimpleEditBoxAPIDocumentation.lua: four uiUnits, none nilable).
function Object:GetTextInsets()
	local stored = self._state.TextInsets
	if stored then
		return unpack(stored, 1, stored.n)
	end
	return 0, 0, 0, 0
end

-- A frame takes clicks over its own rect until SetHitRectInsets moves the edges. SimpleFrameAPIDocumentation.lua
-- documents four uiUnits, none nilable; this stub answers 0, 0, 0, 0 before then, an assumption no client reading has
-- confirmed.
function Object:GetHitRectInsets()
	local stored = self._state.HitRectInsets
	if stored then
		return unpack(stored, 1, stored.n)
	end
	return 0, 0, 0, 0
end

for name in pairs(Object) do
	assert(METHODS[name], "stub method " .. name .. " is not a Forever widget method")
end

-- Create<Type> methods that make a region, which GetRegions lists.
local REGIONS = { Texture = true, FontString = true, MaskTexture = true, Line = true }

-- A documented method with no hand-written behaviour: Create<Type> makes a child, Set<X> stores its
-- arguments for Get<X>, and any other method does nothing. In an environment made with strict = true, a method that
-- would do nothing raises instead, naming the method to model here.
local function unmodelled(self, key)
	if self._env and self._env._strict then
		error("stub method " .. key .. " on a " .. tostring(self._type) .. " is not modelled; give it behaviour in Tools/regression/stubs/wow.lua", 3)
	end
end

-- unmeasured(self, key, measuredBy): the client answers key with a value the pinned source does not document and no one
-- has measured. In a strict environment that raises, naming the line that measures it in the client; any other
-- environment carries on, and the caller answers what it stores.
local function unmeasured(self, key, measuredBy)
	if self._env and self._env._strict then
		error(key .. " on a " .. tostring(self._type) .. " answers a value that is not documented or measured; measure it in the client with: " .. tostring(measuredBy), 3)
	end
end

-- A string made from a Font template takes that Font as its font object: Blizzard's covenant upgrades compare
-- GetFontObject() with the SystemFont_Shadow_Med2 their XML string inherits (Blizzard_CovenantSanctumUpgrades.lua:621,
-- .xml:380). In a strict environment a template the stand-in made no Font for raises, naming it.
local function templateFont(child, template)
	if type(template) ~= "string" or template == "" then
		return
	end
	local font = child._env and child._env[template]
	if type(font) == "table" and rawget(font, "_type") == "Font" then
		child._state.FontObject = pack(font)
	elseif child._env and child._env._strict then
		error("CreateFontString(): the template " .. template .. " is no Font in this environment; give the stand-in one", 4)
	end
end

local function genericMethod(key)
	local childType = key:match("^Create(%u%w*)$")
	if childType then
		return function(self, a, b, c, d)
			if childType == "Animation" then
				local animation = newObject(self._env, a or "Animation", b, self)
				self._anims = self._anims or {}
				self._anims[#self._anims + 1] = animation
				return animation
			end
			local child = newObject(self._env, childType, type(a) == "string" and a or nil, self)
			if childType == "AnimationGroup" then
				self._groups = self._groups or {}
				self._groups[#self._groups + 1] = child
			end
			if childType == "FontString" then
				child._font = type(c) == "string" and c ~= ""
				child._template = type(c) == "string" and c or nil
				templateFont(child, c)
			end
			if REGIONS[childType] then
				self._regions[#self._regions + 1] = child
				if type(b) == "string" then
					child._state.DrawLayer = pack(b, d or 0)
				end
			end
			return child
		end
	end
	local setField = key:match("^Set(%u%w*)$")
	if setField then
		return function(self, ...)
			self._state[setField] = pack(...)
		end
	end
	local getField = key:match("^Get(%u%w*)$")
	if getField then
		return function(self)
			local stored = self._state[getField]
			if stored then
				return unpack(stored, 1, stored.n)
			end
			return DEFAULTS[getField]
		end
	end
	return function(self)
		unmodelled(self, key)
	end
end

-- TEST_DEFAULT_LOOK: the look a fresh Font, FontString or EditBox shows before anything sets it. These are test-only
-- defaults, not yet measured in the client: the engine's standard look, taken on the owner's decision
-- (DC-20261207-11) so the harness answers instead of blocking. UI.xsd at Forever 9dc84f0 documents only a <Font>'s spacing and
-- justification (FontType :505-509) and a <FontString>'s (:763-771) with its indented wrap (:771); the colour, the
-- shadow, a Font's or EditBox's indented wrap and an EditBox's justification are the standard look, unmeasured.
-- Engine holds the value of an engine colour Blizzard's XML names (engineLooks): NORMAL_FONT_COLOR is Blizzard's normal
-- yellow, which FontStyles.xml writes as 1.0, 0.82, 0 where it spells it out (:173, :312). Shipped code must not depend
-- on any of them. A field, type or engine value this table lacks stays unmeasured and raises in a strict environment.
-- The hand-over rule is a test-only default too: SetFontObject replaces every field the font object defines
-- (handOverLook) and leaves the string's own value for a field it does not. This look model (the table, the engine
-- colours and the hand-over) answers only in a strict environment. A loose one answers as it did before the model: nil
-- for a look nothing set, and SetFontObject hands over only the face. So these unmeasured values reach only the tests
-- that run strict, and no pin or ceiling of a loose test rests on them.
local function standardLook(justifyH)
	return {
		TextColor = pack(1, 1, 1, 1), ShadowColor = pack(0, 0, 0, 0), ShadowOffset = pack(0, 0), Spacing = pack(0),
		JustifyH = pack(justifyH), JustifyV = pack("MIDDLE"), IndentedWordWrap = pack(false),
	}
end
local TEST_DEFAULT_LOOK = {
	Font = standardLook("CENTER"), FontString = standardLook("CENTER"), EditBox = standardLook("LEFT"),
	Engine = { NORMAL_FONT_COLOR = pack(1, 0.82, 0, 1) },
}

-- The client lines that measure TEST_DEFAULT_LOOK, each short enough for the chat box (255 characters). A fresh
-- object's look: the make line for its type, then print. The hand-over rule: make.FontString, ownLook, nextFont, then
-- print, which shows GameFontHighlight's look if SetFontObject replaces the string's own, or green, red, 3 -3, 4,
-- RIGHT, TOP and true if it does not. An engine value: its line prints the colour and a Font that names it.
local MEASURE_LOOK_LINES = {
	make = {
		Font = '/run KP = CreateFont("KstyleUIProbe" .. GetTime())',
		FontString = "/run KP = UIParent:CreateFontString()",
		EditBox = '/run KP = CreateFrame("EditBox")',
	},
	print = "/run print(KP:GetTextColor()) print(KP:GetShadowColor()) print(KP:GetShadowOffset()) print(KP:GetSpacing(), KP:GetJustifyH(), KP:GetJustifyV(), KP:GetIndentedWordWrap())",
	ownLook = '/run KP:SetFontObject(GameFontNormal) KP:SetTextColor(0, 1, 0) KP:SetShadowColor(1, 0, 0) KP:SetShadowOffset(3, -3) KP:SetSpacing(4) KP:SetJustifyH("RIGHT") KP:SetJustifyV("TOP") KP:SetIndentedWordWrap(true)',
	nextFont = "/run KP:SetFontObject(GameFontHighlight)",
	engine = { NORMAL_FONT_COLOR = "/run print(NORMAL_FONT_COLOR:GetRGBA()) print(GameFontNormal:GetTextColor())" },
}

-- engineLooks[object][field] -> { engine = name }: the object's XML defines the field through a value only the engine
-- holds, such as GameFontNormal's <Color color="NORMAL_FONT_COLOR"/>, which Blizzard_SharedXMLBase/Color.lua:82 reads
-- from C_UIColor.GetColors() at Forever 9dc84f0. In a strict environment the object defines the field, so
-- SetFontObject hands it over and a fresh object's default never answers it; a loose one ignores it. It reads
-- TEST_DEFAULT_LOOK.Engine[name], and raises in a strict environment for a name the table lacks. It lives beside the object, not in _state, so nothing that reads stored values takes it
-- for one, and a setter replaces it.
local engineLooks = setmetatable({}, { __mode = "k" })

-- inStrictEnv(object) -> whether the object was made in a strict environment, the only kind the look model answers in.
local function inStrictEnv(object)
	return object._env and object._env._strict
end

-- definedLook(object, field) -> the look an object holds for a field, else its font object's, through the chain. With
-- neither, nil and the object at the chain's end.
local function definedLook(object, field)
	local own = object._state[field]
	if own then
		return own
	end
	local engine = inStrictEnv(object) and engineLooks[object]
	if engine and engine[field] then
		return engine[field]
	end
	local from = fontObjectOf(object)
	if from then
		return definedLook(from, field)
	end
	return nil, object
end

-- lookOf(object, field) -> the look an object shows for a field: the one it defines, else, in a strict environment,
-- the test-only default for the object at the end of its chain. With none, nil and that object.
local function lookOf(object, field)
	local look, fresh = definedLook(object, field)
	if look then
		return look
	end
	local default = inStrictEnv(fresh) and TEST_DEFAULT_LOOK[fresh._type]
	return default and default[field], fresh
end

handOverLook = function(self)
	local from = inStrictEnv(self) and fontObjectOf(self)
	if not from then
		return
	end
	local engine = engineLooks[self]
	for _, field in ipairs(FONT_LOOK) do
		if definedLook(from, field) then
			self._state[field] = nil
			if engine then
				engine[field] = nil
			end
		end
	end
end

-- A string, edit box or Font shows its own look, else its font object's, else, in a strict environment,
-- TEST_DEFAULT_LOOK's; any other object has no modelled look, and an engine look (engineLooks) has no measured value,
-- both of which raise in a strict environment.
for _, field in ipairs(FONT_LOOK) do
	local getter = "Get" .. field
	Object[getter] = function(self)
		local look, fresh = lookOf(self, field)
		local engine = look and look.engine
		if engine then
			look = TEST_DEFAULT_LOOK.Engine[engine]
			if not look then
				unmeasured(self, getter, MEASURE_LOOK_LINES.engine[engine] or "/run print(" .. engine .. ":GetRGBA())")
				return nil
			end
		end
		if look then
			return unpack(look, 1, look.n)
		end
		unmeasured(self, getter, '/run print(CreateFrame("' .. tostring(fresh._type) .. '"):' .. getter .. "())")
		return nil
	end
end

-- Quiet mode (env.SetQuiet) is for the performance check: a lookup returns one shared function per
-- method that records nothing, a repeated Set<X> refills its stored table, and anchors reuse their
-- point tables, so the stubs allocate nothing once a path has run.
local quietMethods = {}

local function refill(stored, ...)
	local n = select("#", ...)
	for i = 1, n do
		stored[i] = (select(i, ...))
	end
	for i = n + 1, stored.n do
		stored[i] = nil
	end
	stored.n = n
end

local function quietSetter(field)
	return function(self, ...)
		local stored = self._state[field]
		if stored then
			refill(stored, ...)
		else
			self._state[field] = pack(...)
		end
	end
end

-- A scroll frame draws its child only within the size the child had when the frame last took its scroll rect: at
-- SetScrollChild, UpdateScrollChildRect or a scroll that moves it. Content a later resize adds stays undrawn until then,
-- as in the client; Blizzard calls UpdateScrollChildRect after laying out a scroll child
-- (Blizzard_UIPanels_Game/Mainline/CampaignOverview.lua). env.Undrawn(scroll) measures that content.
function Object:UpdateScrollChildRect()
	local child = self._state.ScrollChild
	child = child and child[1]
	self._scrollW, self._scrollH = child and rawSize(child, "w") or 0, child and rawSize(child, "h") or 0
end
local setScrollChild, setVerticalScroll = quietSetter("ScrollChild"), quietSetter("VerticalScroll")
function Object:SetScrollChild(child)
	setScrollChild(self, child)
	Object.UpdateScrollChildRect(self)
end
function Object:SetVerticalScroll(offset)
	local old = self._state.VerticalScroll
	old = old and old[1] or 0
	setVerticalScroll(self, offset)
	if plain(offset) ~= plain(old) then
		Object.UpdateScrollChildRect(self)
	end
end

-- The look setters. Each needs its required numbers, and refuses a secret from addon code ("AllowedWhenUntainted"),
-- as Blizzard_APIDocumentationGenerated at Forever 9dc84f0 documents for a Font (SimpleFontAPIDocumentation.lua:264,
-- 277, 298), a FontString (SimpleFontStringAPIDocumentation.lua:620, 633) and an EditBox
-- (SimpleEditBoxAPIDocumentation.lua:857, 870, 902). A FontString's SetTextColor takes a secret ("AllowedWhenTainted",
-- SimpleFontStringAPIDocumentation.lua:675).
local LOOK_NUMBERS = {
	SetTextColor = { "colorR", "colorG", "colorB" },
	SetShadowColor = { "colorR", "colorG", "colorB" },
	SetShadowOffset = { "offsetX", "offsetY" },
}
local CHECKS_LOOK = { Font = true, FontString = true, EditBox = true }
local TAKES_SECRET = { FontString = { SetTextColor = true } }
local function checkLook(self, method, ...)
	local takesSecret = TAKES_SECRET[self._type]
	takesSecret = takesSecret and takesSecret[method]
	if not takesSecret then
		for i = 1, select("#", ...) do
			if secretValues[(select(i, ...))] then
				error(self._type .. ":" .. method .. "(): secret values are not allowed from addon code", 4)
			end
		end
	end
	for i, name in ipairs(LOOK_NUMBERS[method]) do
		local value = select(i, ...)
		if type(value) ~= "number" and not (takesSecret and secretValues[value]) then
			error(self._type .. ":" .. method .. "(): " .. name .. " must be a number", 4)
		end
	end
end
-- copiesUnsetLook(self, ...) -> true for the one nil a loose environment's look getter answers for a look nothing set,
-- passed on as Set(source:Get()) does; the client's getter answers numbers there, so its setter never refuses that copy.
local function copiesUnsetLook(self, ...)
	return not inStrictEnv(self) and select("#", ...) == 1 and (...) == nil
end
for _, field in ipairs(FONT_LOOK) do
	local method = "Set" .. field
	local store = quietSetter(field)
	local numbers = LOOK_NUMBERS[method]
	Object[method] = function(self, ...)
		if numbers and CHECKS_LOOK[self._type] then
			if copiesUnsetLook(self, ...) then
				self._state[field] = nil
				return
			end
			checkLook(self, method, ...)
		end
		store(self, ...)
	end
end

-- CopyFontObject(source) gives a Font the face, look and alpha the source shows, and a font family's members
-- (ModelFontFamilies). That the client's copy keeps a family's members is assumed, not measured:
-- /run local f = CreateFont("KstyleUIProbeCopy") f:CopyFontObject(GameFontNormal)
-- print(GameFontNormal:GetFontObjectForAlphabet("russian") ~= GameFontNormal, f:GetFontObjectForAlphabet("russian") ~= f)
-- prints true true if it does.
function Object:CopyFontObject(source)
	local font = pack(source:GetFont())
	self._state.Font = font[1] ~= nil and font or nil
	self._state.FontObject = nil
	local engine = {}
	for _, field in ipairs(FONT_LOOK) do
		local look = lookOf(source, field)
		if look and look.engine then
			engine[field], self._state[field] = look, nil
		else
			self._state[field] = look and pack(unpack(look, 1, look.n)) or nil
		end
	end
	engineLooks[self] = next(engine) and engine or nil
	copyStored(self, source, "Alpha")
	rawset(self, "_members", rawget(source, "_members"))
end

-- A font family answers its member for the alphabet, any other Font itself (SimpleFontAPIDocumentation.lua:75: the
-- return is never nil). Only a Font has the method (ONLY_ON).
function Object:GetFontObjectForAlphabet(alphabet)
	local members = rawget(self, "_members")
	return members and members[alphabet] or self
end

-- A slider always has a thumb texture: GetThumbTexture never answers nil (SimpleSliderAPIDocumentation.lua:79-88), and
-- SetThumbTexture(asset) draws a texture asset in it (:195-202). The stub makes the thumb on first use. A texture
-- object is not a documented asset; what the client does with one is unmeasured, and otherwise it becomes the thumb.
local MEASURE_THUMB = '/run local s = CreateFrame("Slider") local t = s:CreateTexture() s:SetThumbTexture(t) print(s:GetThumbTexture() == t)'
local function thumbOf(self)
	local thumb = rawget(self, "_thumb")
	if not thumb then
		thumb = newObject(self._env, "Texture", nil, self)
		self._regions[#self._regions + 1] = thumb
		self._thumb = thumb
	end
	return thumb
end
function Object:GetThumbTexture()
	return thumbOf(self)
end
function Object:SetThumbTexture(asset)
	if type(asset) == "table" then
		unmeasured(self, "SetThumbTexture", MEASURE_THUMB)
		self._thumb = asset
		return
	end
	thumbOf(self):SetTexture(asset)
end

-- A status bar fills from its start until SetReverseFill(true): UI.xsd at Forever 9dc84f0 gives a <StatusBar>
-- reverseFill="false" (:1007), and CreateFrame makes the same object. The flag is a bool
-- (SimpleStatusBarAPIDocumentation.lua), so nil reads as false, as the client's bool arguments do.
local storeReverseFill = quietSetter("ReverseFill")
function Object:SetReverseFill(isReverseFill)
	storeReverseFill(self, isReverseFill and true or false)
end
function Object:GetReverseFill()
	local stored = self._state.ReverseFill
	return stored ~= nil and stored[1] or false
end

-- GetResizeBounds answers the four SetResizeBounds gave, a minimum and an optional maximum
-- (SimpleFrameAPIDocumentation.lua:591, 1447). What it answers for bounds never set, or a maximum never given, is not
-- documented or measured.
local MEASURE_BOUNDS = '/run local f = CreateFrame("Frame") print(f:GetResizeBounds()) f:SetResizeBounds(10, 20) print(f:GetResizeBounds())'
function Object:GetResizeBounds()
	local bounds = rawget(self, "_resizeBounds")
	if not (bounds and bounds[3] ~= nil and bounds[4] ~= nil) then
		unmeasured(self, "GetResizeBounds", MEASURE_BOUNDS)
	end
	if bounds then
		return bounds[1], bounds[2], bounds[3], bounds[4]
	end
end

local Quiet = {}

local setTexture = quietSetter("Texture")
function Quiet:SetTexture(...)
	self._state.Atlas = nil
	setTexture(self, ...)
	self._colourLast = false
end

local setAtlas = quietSetter("Atlas")
function Quiet:SetAtlas(...)
	self._state.Texture = nil
	setAtlas(self, ...)
	self._colourLast = false
end

local setAlpha, setBooleanAlpha = quietSetter("Alpha"), quietSetter("AlphaFromBoolean")
for _, field in ipairs({ "VertexColor", "ColorTexture" }) do
	local set = quietSetter(field)
	Quiet["Set" .. field] = function(self, ...)
		if field == "ColorTexture" then
			self._state.Atlas = nil
			self._colourLast = true
		end
		set(self, ...)
		local a = select(4, ...)
		self._alpha = a == nil and 1 or a
	end
end

function Quiet:SetAlpha(alpha)
	setAlpha(self, alpha)
	self._alpha = alpha
end

function Quiet:SetAlphaFromBoolean(value, yes, no)
	setBooleanAlpha(self, value, yes, no)
	self._alpha = booleanAlpha(value, yes, no)
end

function Quiet:SetPoint(point, ...)
	local points = self._points
	for i = 1, #points do
		if points[i][1] == point then
			refill(points[i], point, ...)
			return
		end
	end
	local spare = self._sparePoints
	local slot = spare and spare[#spare]
	if slot then
		spare[#spare] = nil
		refill(slot, point, ...)
	else
		slot = pack(point, ...)
	end
	points[#points + 1] = slot
end

function Quiet:ClearAllPoints()
	local points = self._points
	if #points == 0 then
		return
	end
	local spare = self._sparePoints
	if not spare then
		spare = {}
		self._sparePoints = spare
	end
	for i = #points, 1, -1 do
		spare[#spare + 1] = points[i]
		points[i] = nil
	end
end

for _, method in ipairs(COOLDOWN_SETTERS) do
	local field = method:sub(4)
	local set = quietSetter(field)
	Quiet[method] = function(self, ...)
		set(self, ...)
		local last = self._lastCooldown
		if last then
			last.field, last.args = field, self._state[field]
		else
			self._lastCooldown = { field = field, args = self._state[field] }
		end
	end
end

for _, method in ipairs({ "SetText", "SetFormattedText" }) do
	local field = method:sub(4)
	local set = quietSetter(field)
	Quiet[method] = function(self, ...)
		local label = buttonLabel(self)
		if label then
			return labelMethod(label, method)(label, ...)
		end
		needFont(self, method)
		for i = 1, select("#", ...) do
			if secretValues[(select(i, ...))] then
				markSecret(self)
			end
		end
		set(self, ...)
		self._lastText = self._state[field]
	end
end
for _, method in ipairs({ "SetFont", "SetFontObject" }) do
	local set = quietSetter(method:sub(4))
	Quiet[method] = function(self, ...)
		fontGiven(self, method, ...)
		set(self, ...)
	end
end

local function quietMethod(key)
	local fn = quietMethods[key]
	if not fn then
		local setField = not Object[key] and key:match("^Set(%u%w*)$")
		fn = Quiet[key] or Object[key] or (setField and quietSetter(setField)) or genericMethod(key)
		quietMethods[key] = fn
	end
	return fn
end

-- A reader never moves anything, so it keeps the rect cache (placed) warm; every other method may.
local READERS = setmetatable({}, { __index = function(t, key)
	local reader = key:match("^Get") ~= nil or key:match("^Is") ~= nil or key:match("^Has") ~= nil or key:match("^Can") ~= nil
	t[key] = reader
	return reader
end })

-- Any other key reads as nil, as on a real frame.
local WRAPPERS = {}
-- A Font object (CreateFont, ObjectiveTrackerLineFont) is no region: it answers only SimpleFontAPI and
-- SimpleFrameScriptObjectAPI (Blizzard_APIDocumentationGenerated, 70862), so it has no GetParent or GetWidth.
local FONT_METHODS = {}
for name in ([[CopyFontObject GetAlpha GetFont GetFontHeight GetFontObject GetFontObjectForAlphabet GetIndentedWordWrap
	GetJustifyH GetJustifyV GetShadowColor GetShadowOffset GetSpacing GetTextColor SetAlpha SetFont SetFontHeight
	SetFontObject SetIndentedWordWrap SetJustifyH SetJustifyV SetShadowColor SetShadowOffset SetSpacing SetTextColor
	AddAccessRestrictions AddForbiddenAspects AddSecretAspect CanBeAccessedInContext GetAccessRestrictions
	GetForbiddenAspects GetInheritableForbiddenAspects GetName GetObjectTable GetObjectType HasAccessConstraints
	HasAnyAccessRestrictions HasAnyForbiddenAspects HasAnySecretAspect HasSecretAspect HasSecretValues IsForbidden
	IsObjectType IsPreventingSecretValues SetForbidden SetToDefaults]]):gmatch("%a+") do
	FONT_METHODS[name] = true
end

-- Methods only one widget type documents (Blizzard_APIDocumentationGenerated at Forever 9dc84f0): the Font's in
-- SimpleFontAPIDocumentation.lua, the Slider's thumb in SimpleSliderAPIDocumentation.lua and the StatusBar's reverse
-- fill in SimpleStatusBarAPIDocumentation.lua. On any other object they read as nil, as on the client's.
local ONLY_ON = {
	CopyFontObject = "Font",
	GetFontObjectForAlphabet = "Font",
	GetThumbTexture = "Slider",
	SetThumbTexture = "Slider",
	GetReverseFill = "StatusBar",
	SetReverseFill = "StatusBar",
}

ObjectMeta.__index = function(object, key)
	local objectType = rawget(object, "_type")
	if not METHODS[key] or (objectType == "Font" and not FONT_METHODS[key]) or (ONLY_ON[key] and ONLY_ON[key] ~= objectType) then
		return nil
	end
	if object._env and object._env._quiet then
		return quietMethod(key)
	end
	local wrapper = WRAPPERS[key]
	if wrapper then
		return wrapper
	end
	wrapper = function(self, ...)
		local impl = Object[key] or genericMethod(key)
		if self._denied and key ~= "CanBeAccessedInContext" and denied(self) then
			error("calling '" .. key .. "' on bad self (Attempt to access forbidden object from code tainted by an AddOn)", 2)
		end
		local call = { method = key, args = pack(...) }
		if not (self._env and self._env._callLogOff) then
			self._calls[#self._calls + 1] = call
		end
		if key == "SetAlpha" or key == "SetAlphaFromBoolean" or key == "SetVertexColor" then
			self._lastAlpha = call
		end
		if not READERS[key] then
			local env = self._env
			if env then
				env._generation = (env._generation or 0) + 1
			end
		end
		return impl(self, ...)
	end
	WRAPPERS[key] = wrapper
	return wrapper
end

-- Environment -----------------------------------------------------------------------------------

local Stubs = {}
Stubs.TEST_DEFAULT_LOOK, Stubs.MEASURE_LOOK_LINES = TEST_DEFAULT_LOOK, MEASURE_LOOK_LINES

-- Stubs.NewEnv(opts) -> env. opts: width, height (physical pixels, default 1920x1080), uiScale (1), and size, the
-- Appearance page's Interface size the addon starts at: 1 by default, so a unit is a whole number of pixels and a
-- test can measure exact unit sizes; "default" keeps the size KstyleUI ships (Scale.DEFAULT_USER_SCALE). Load
-- applies it (load_files.lua). stateFontHooks true runs a label's Lua hooks when its button swaps its state font
-- (showStateFont above).
function Stubs.NewEnv(opts)
	opts = opts or {}
	local width, height, uiScale = opts.width or 1920, opts.height or 1080, opts.uiScale or 1
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.KSTYLEUI_DEV_MEDALLIONS = opts.medallions ~= false
	env._size = opts.size == nil and 1 or opts.size
	env._fitScale = opts.fit == true or opts.size == "default"
	env._trackOrigin = rawget(_G, "PIXEL_AUDIT") == true
	local made = rawget(_G, "STUB_ENVS")
	if type(made) == "table" then
		made[#made + 1] = env
	end
	env._combat = false
	env._strict = opts.strict == true
	env._stateFontHooks = opts.stateFontHooks == true
	env._frames = {}
	env._showScripts = shownScripts
	local timers = {}

	env.UIParent = newObject(env, "Frame", "UIParent", nil)
	env.UIParent._scale = uiScale
	env.UIParent._width, env.UIParent._height = 768 * width / height / uiScale, 768 / uiScale

	function env.CreateFrame(frameType, name, parent, template)
		local frame = newObject(env, frameType, name, parent)
		frame._template = template
		if parent then
			parent._kids[#parent._kids + 1] = frame
		end
		env._frames[#env._frames + 1] = frame
		if name then
			env[name] = frame
		end
		return frame
	end

	-- Layout can leave a size notification pending until GetWidth or GetHeight resolves the frame.
	function env.QueueSizeChanged(frame)
		rawset(frame, "_sizeUnseen", true)
	end

	-- PointerOver(button, over) moves the pointer onto or off the button, which swaps its label into the state font.
	function env.PointerOver(button, over)
		button._pointerOver = over or nil
		showStateFont(button)
	end

	-- CreateFont(name) makes a Font object, which SetFontObject and templates use.
	function env.CreateFont(name)
		local font = newObject(env, "Font", name, nil)
		if name then
			env[name] = font
		end
		return font
	end

	-- EngineLook(object, field, name): the object's XML defines field through the engine value name (engineLooks).
	function env.EngineLook(object, field, name)
		local looks = engineLooks[object] or {}
		looks[field] = { engine = name }
		engineLooks[object] = looks
	end

	-- ModelFontFamilies() gives the client CreateFontFamily: a Font whose members answer GetFontObjectForAlphabet for
	-- their alphabet, and whose GetFont is its roman member's face. The client picks the member from the alphabet of the
	-- text it draws. Call it in a test's setup: the kit looks for CreateFontFamily once, when it loads.
	function env.ModelFontFamilies()
		function env.CreateFontFamily(name, members)
			local family = env.CreateFont(name)
			local byAlphabet = {}
			for _, member in ipairs(members) do
				local font = env.CreateFont()
				font:SetFont(member.file, member.height, member.flags)
				byAlphabet[member.alphabet] = font
			end
			rawset(family, "_members", byAlphabet)
			family:SetFont(byAlphabet.roman:GetFont())
			return family
		end
	end

	function env.FireEvent(event, ...)
		local frames = {}
		for i = 1, #env._frames do
			frames[i] = env._frames[i]
		end
		for _, frame in ipairs(frames) do
			local registered = frame._events[event]
			local wanted = registered == true
			if type(registered) == "table" then
				for _, unit in ipairs(registered) do
					wanted = wanted or unit == (...)
				end
			end
			local handler = frame._scripts.OnEvent
			if wanted and handler then
				handler(frame, event, ...)
			end
		end
	end

	-- PLAYER_REGEN_DISABLED fires before lockdown starts, and PLAYER_REGEN_ENABLED after it ends. The
	-- secure state drivers rescan after each, as SecureStateDriverManager does on those events.
	function env.SetCombat(inCombat)
		if inCombat then
			env.FireEvent("PLAYER_REGEN_DISABLED")
			env._combat = true
		else
			env._combat = false
			env.FireEvent("PLAYER_REGEN_ENABLED")
		end
		env.RunStateDrivers()
	end

	function env.InCombatLockdown()
		return env._combat == true
	end

	-- TakesClick(button, mouseButton) -> whether a press and release of mouseButton ("LeftButton" when nil) fires the
	-- button's OnClick, by the clicks it registered with RegisterForClicks.
	function env.TakesClick(button, mouseButton)
		local clicks = rawget(button, "_clicks")
		if not clicks then
			return true
		end
		mouseButton = mouseButton or "LeftButton"
		return clicks.AnyUp or clicks.AnyDown or clicks[mouseButton .. "Up"] or clicks[mouseButton .. "Down"] or false
	end

	-- SecretAnchoring(false) makes secret aspects stop veiling geometry, for a test that compares with the plain answers.
	function env.SecretAnchoring(on)
		env._secretAnchoring = on ~= false
		env._generation = (env._generation or 0) + 1
	end

	-- RestrictAnchoring(frame[, false]) restricts or frees a frame's anchoring; see the stub's measurement methods.
	function env.RestrictAnchoring(frame, restricted)
		frame._restricted = restricted ~= false
		if frame._restricted then
			env._restricting = true
		end
	end

	-- SetQuiet(true) makes the stubs quiet for the performance check: frames stop recording their calls
	-- in _calls, and the stubs stop allocating once a path has run.
	function env.SetQuiet(quiet)
		quiet = quiet and true or false
		if quiet ~= (env._quiet == true) then
			quietEnvs = quietEnvs + (quiet and 1 or -1)
		end
		env._quiet = quiet
	end

	-- SetCallLog(false) stops frames recording their calls in _calls, for a test that never reads them and builds
	-- enough frames that the record alone runs to gigabytes; every other behaviour of a call (the forbidden-object
	-- check, _lastAlpha, the rect cache's generation) stays as it is. SetCallLog(true) records again from then on.
	function env.SetCallLog(on)
		env._callLogOff = on == false or nil
	end

	-- SetLateSizes(true) reports each size change only when the frame is next measured; false reports it at once.
	function env.SetLateSizes(late)
		lateSizes = late
	end

	-- How far a scroll frame's child has grown past the rect the frame last took: content there is undrawn.
	function env.Undrawn(scroll)
		local child = scroll._state.ScrollChild
		child = child and child[1]
		if not (child and scroll._scrollH) then
			return 0
		end
		return math.max(0, (rawSize(child, "w") or 0) - scroll._scrollW, (rawSize(child, "h") or 0) - scroll._scrollH)
	end

	-- Forever's xpcall passes extra arguments to the function. Lua 5.1's does not, so on Lua 5.1 the
	-- stub's runs the function with pcall and hands an error to the handler after the stack unwinds.
	if select(2, xpcall(function(value)
		return value
	end, function() end, true)) ~= true then
		local function settle(handler, ok, ...)
			if ok then
				return true, ...
			end
			return false, handler((...))
		end
		function env.xpcall(fn, handler, ...)
			return settle(handler, pcall(fn, ...))
		end
	end

	function env.GetPhysicalScreenSize()
		return width, height
	end

	-- C_Timer.NewTicker returns a ticker with Cancel and IsCancelled; RunTickers runs each live one once.
	local tickers = {}
	env.C_Timer = {
		After = function(delay, fn)
			timers[#timers + 1] = env._clip and { at = env._time + (tonumber(delay) or 0), fn = fn } or fn
		end,
		NewTicker = function(interval, fn, iterations)
			local ticker = { interval = interval, fn = fn, cancelled = false, left = iterations, at = env._clip and env._time + interval }
			function ticker.Cancel(self)
				self.cancelled = true
			end
			function ticker.IsCancelled(self)
				return self.cancelled
			end
			tickers[#tickers + 1] = ticker
			return ticker
		end,
	}

	-- With env._clip set (Tools/render clips) the clock drives them: a timer runs once env._time reaches its delay and a
	-- ticker every interval, for its iterations.
	function env.RunTickers()
		for _, ticker in ipairs({ unpack(tickers) }) do
			while not ticker.cancelled and (not env._clip or (ticker.at or env._time) <= env._time) do
				ticker.fn(ticker)
				if not env._clip then break end
				ticker.at = (ticker.at or env._time) + ticker.interval
				ticker.left = ticker.left and ticker.left - 1
				ticker.cancelled = ticker.left == 0 or ticker.cancelled
			end
		end
	end
	function env.LiveTickers()
		local n = 0
		for _, ticker in ipairs(tickers) do
			if not ticker.cancelled then
				n = n + 1
			end
		end
		return n
	end

	-- A batch runs from its own list while new timers go to the other one, which the last batch freed.
	local spareTimers = {}
	function env.RunTimers()
		if env._clip then
			for _ = 1, 1000 do
				local due
				for i, t in ipairs(timers) do
					if type(t) == "function" or t.at <= env._time then due = table.remove(timers, i) break end
				end
				if not due then return end
				;(type(due) == "function" and due or due.fn)()
			end
			error("RunTimers: timers keep scheduling timers")
		end
		local rounds = 0
		while #timers > 0 do
			rounds = rounds + 1
			assert(rounds <= 1000, "RunTimers: timers keep scheduling timers")
			local batch = timers
			timers = spareTimers or {}
			spareTimers = nil
			for i = 1, #batch do
				batch[i]()
			end
			for i = #batch, 1, -1 do
				batch[i] = nil
			end
			spareTimers = batch
		end
	end

	function env.hooksecurefunc(a, b, c)
		local target, name, hook = a, b, c
		if type(a) == "string" then
			target, name, hook = env, a, b
		end
		local original = target[name]
		assert(type(original) == "function", "hooksecurefunc: no function " .. tostring(name))
		target[name] = function(...)
			local results = pack(original(...))
			Insecure(env, hook, ...)
			return unpack(results, 1, results.n)
		end
	end

	env.Secret = newSecret

	-- wipe(t) empties a table and answers it, as the game's table.wipe does.
	function env.wipe(t)
		for key in pairs(t) do
			t[key] = nil
		end
		return t
	end

	-- type() sees through a secret, as in the game.
	function env.type(value)
		return type(plain(value))
	end

	function env.issecretvalue(value)
		return secretValues[value] ~= nil
	end

	-- strcmputf8i(a, b) compares in any case, as the client does; the stub folds ASCII and the Latin-1 capitals.
	local function Fold(text)
		return (text:lower():gsub("\195([\128-\150\152-\158])", function(c) return "\195" .. string.char(c:byte() + 32) end))
	end
	function env.strcmputf8i(a, b)
		a, b = Fold(a), Fold(b)
		return a == b and 0 or a < b and -1 or 1
	end

	-- Reveal(secret) -> the value a test stored in it. Tests only: addon code never sees this.
	function env.Reveal(secret)
		return assert(secretValues[secret], "Reveal: not a secret value")[1]
	end

	-- Look(...) -> the values with every secret revealed, for a test that reads geometry the game draws but would
	-- answer the addon as secrets: Look(bar:GetSize()).
	function env.Look(...)
		local values = pack(...)
		for i = 1, values.n do
			local box = secretValues[values[i]]
			if box then
				values[i] = box[1]
			end
		end
		return unpack(values, 1, values.n)
	end

	-- The player and realm (opts.player, opts.realm), the clock (env._now, read by time()), the error
	-- handler (the default one records each error in env._errors) and the slash command table.
	function env.UnitName(unit)
		if unit == "player" then
			return opts.player or "Tester"
		end
	end
	function env.GetRealmName()
		return opts.realm or "Realm"
	end
	env._now = opts.now or 1700000000
	function env.time()
		return env._now
	end
	env._errors = {}
	local errorHandler = function(message)
		env._errors[#env._errors + 1] = message
	end
	function env.geterrorhandler()
		return errorHandler
	end
	function env.seterrorhandler(handler)
		errorHandler = handler
	end
	env.SlashCmdList = {}

	-- Input: the cursor (env._cursor, in the units GetCursorPosition returns: UIParent units times
	-- UIParent's effective scale) and the modifier keys (env._modifiers.shift, .ctrl and .alt).
	env._cursor = { 0, 0 }
	function env.GetCursorPosition()
		return env._cursor[1], env._cursor[2]
	end
	env._modifiers = {}
	function env.IsShiftKeyDown()
		return env._modifiers.shift == true
	end
	function env.IsControlKeyDown()
		return env._modifiers.ctrl == true
	end
	function env.IsAltKeyDown()
		return env._modifiers.alt == true
	end

	-- The player always exists; the target exists while env._target is true. SetTarget fires
	-- PLAYER_TARGET_CHANGED, then the state drivers rescan.
	env._target = false
	function env.UnitExists(unit)
		if unit == "player" then
			return true
		end
		return unit == "target" and env._target == true
	end
	function env.SetTarget(exists)
		env._target = exists and true or false
		env.FireEvent("PLAYER_TARGET_CHANGED")
		env.RunStateDrivers()
	end

	-- Macro options: "[cond,cond] value; [cond] value; default". The conditions known here are combat,
	-- nocombat, exists, noexists, group, group:party, group:raid and a unit as @unit or target=unit (the default unit is the target).
	-- A test adds more by setting env.Condition(part, unit) -> true, false, or nil for an unknown part.
	local function holds(group)
		local unit, ok = "target", true
		for part in group:gmatch("[^,]+") do
			part = part:match("^%s*(.-)%s*$")
			local named = part:match("^@(.+)$") or part:match("^target=(.+)$")
			if named then
				unit = named
			elseif part == "combat" then
				ok = ok and env._combat == true
			elseif part == "nocombat" then
				ok = ok and env._combat ~= true
			elseif part == "exists" then
				ok = ok and env.UnitExists(unit) == true
			elseif part == "noexists" then
				ok = ok and env.UnitExists(unit) ~= true
			elseif part == "group" then
				ok = ok and env._group ~= nil and env._group ~= "solo"
			elseif part == "group:party" then
				ok = ok and (env._group == "party" or env._group == "raid")
			elseif part == "group:raid" then
				ok = ok and env._group == "raid"
			elseif env.Condition and env.Condition(part, unit) ~= nil then
				ok = ok and env.Condition(part, unit) == true
			else
				error("SecureCmdOptionParse stub: unknown condition " .. part)
			end
		end
		return ok
	end
	function env.SecureCmdOptionParse(options)
		for clause in (options .. ";"):gmatch("([^;]*);") do
			local rest = clause:match("^%s*(.-)%s*$")
			local groups = {}
			while rest:sub(1, 1) == "[" do
				local group, after = rest:match("^%[([^%]]*)%]%s*(.*)$")
				assert(group, "SecureCmdOptionParse stub: unclosed [ in " .. options)
				groups[#groups + 1] = group
				rest = after
			end
			if #groups == 0 then
				return rest
			end
			for _, group in ipairs(groups) do
				if holds(group) then
					return rest
				end
			end
		end
		return nil
	end

	-- State drivers, as SecureStateDriver.lua runs them: a "visibility" driver shows or hides the
	-- frame from secure code (env._secure is true meanwhile) and sets "statehidden"; any other state
	-- sets the attribute "state-<state>". A driver resolves when registered and on RunStateDrivers.
	env._drivers = {}
	local function resolveDriver(entry)
		local value = env.SecureCmdOptionParse(entry.values)
		local frame = entry.frame
		env._secure = true
		if entry.state == "visibility" then
			if value == "show" then
				frame:Show()
				frame:SetAttribute("statehidden", nil)
			elseif value == "hide" then
				frame:Hide()
				frame:SetAttribute("statehidden", true)
			end
		elseif value ~= nil then
			frame:SetAttribute("state-" .. entry.state, tonumber(value) or value)
		end
		env._secure = false
	end
	function env.UnregisterStateDriver(frame, state)
		for i = #env._drivers, 1, -1 do
			local entry = env._drivers[i]
			if entry.frame == frame and entry.state == state then
				table.remove(env._drivers, i)
			end
		end
	end
	function env.RegisterStateDriver(frame, state, values)
		env.UnregisterStateDriver(frame, state)
		if values == nil or values == "" then
			return
		end
		local entry = { frame = frame, state = state, values = values }
		env._drivers[#env._drivers + 1] = entry
		resolveDriver(entry)
	end
	function env.RunStateDrivers()
		for _, entry in ipairs({ unpack(env._drivers) }) do
			resolveDriver(entry)
		end
	end
	-- Driver(frame, state) -> the macro options registered for the frame's state, or nil.
	function env.Driver(frame, state)
		for _, entry in ipairs(env._drivers) do
			if entry.frame == frame and entry.state == state then
				return entry.values
			end
		end
	end

	return env
end

return Stubs
