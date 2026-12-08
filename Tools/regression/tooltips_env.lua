-- tooltips_env.lua: load the core and KstyleUI_Tooltips into a stub environment with stand-in Blizzard tooltips.
--
--   local T = dofile("Tools/regression/tooltips_env.lua")
--   local env, K, ns = T.New()           -- core and module loaded, saved data loaded, PLAYER_LOGIN fired
--   K.Modules.Enable("Tooltips")
--   T.PostCall(env, env.GameTooltip, { type = env.Enum.TooltipDataType.Item, id = 19019 })
--
-- The stand-ins answer the GameTooltip methods Blizzard's code calls (AddLine, AddDoubleLine, NumLines,
-- ClearLines, SetOwner, GetOwner, GetLeftLine, GetRightLine, RefreshData) as plain fields the test sets before it
-- takes a snapshot, so T.Check can fail on any field the module writes onto a Blizzard object.
local W = dofile("Tools/regression/widget_env.lua")
local TocFiles = dofile("Tools/regression/toc_files.lua")
local Load = dofile("Tools/regression/load_files.lua")
local Fonts = dofile("Tools/regression/blizzard_fonts.lua")

local T = { W = W }

local FOLDER = "KstyleUI_Tooltips"

local files
function T.Files()
	if not files then
		files = {}
		for _, path in ipairs(TocFiles("%.lua$")) do
			if path:sub(1, #FOLDER + 1) == FOLDER .. "/" then
				files[#files + 1] = path
			end
		end
		assert(#files > 0, "no KstyleUI_Tooltips files found")
	end
	return files
end

-- Methods a hook may add: hooksecurefunc replaces the hooked method on the object it hooks.
T.HOOKED = { SetAlpha = true, SetValue = true, SetVertexColor = true, SetColorTexture = true, SetPadding = true, ClearPadding = true, StopMovingOrSizing = true }

local function fields(object)
	local out = {}
	for k in pairs(object) do
		if type(k) ~= "string" or k:sub(1, 1) ~= "_" then
			out[k] = true
		end
	end
	return out
end

local function line(tip, index)
	local left = tip._left[index]
	if not left then
		left = tip:CreateFontString(nil, "ARTWORK", "GameTooltipText")
		local right = tip:CreateFontString(nil, "ARTWORK", "GameTooltipText")
		left._standIn, right._standIn = true, true
		-- A line AddLine adds without the wrap flag never wraps in the game; the renderer sizes it one line tall.
		left:SetWordWrap(false)
		right:SetWordWrap(false)
		-- SharedTooltipTemplates.xml:3-4: TooltipTextLeftTemplate is justified LEFT, TooltipTextRightTemplate RIGHT.
		left:SetJustifyH("LEFT")
		right:SetJustifyH("RIGHT")
		tip._left[index], tip._right[index] = left, right
		tip._made[#tip._made + 1] = left
		tip._made[#tip._made + 1] = right
	end
	return tip._left[index], tip._right[index]
end

local function setLine(region, text, r, g, b)
	region:SetText(text)
	region:SetTextColor(r or 1, g or 0.82, b or 0)
	region:Show()
end

-- Tooltip(env, name, opts) -> a stand-in GameTooltip. opts.statusBar adds the unit health bar,
-- opts.itemTooltip the embedded item frame, opts.compareHeader the shopping tooltips' header.
function T.Tooltip(env, name, opts)
	opts = opts or {}
	local tip = env.CreateFrame("GameTooltip", name, env.UIParent)
	tip._made = { tip }
	tip._shown = false
	tip._left, tip._right, tip._count = {}, {}, 0
	tip:SetFrameStrata("TOOLTIP")
	local nine = env.CreateFrame("Frame", nil, tip)
	tip._made[#tip._made + 1] = nine
	for _ = 1, 9 do
		local piece = nine:CreateTexture(nil, "BORDER")
		piece:SetTexture("Interface\\Tooltips\\UI-Tooltip-Border")
		tip._made[#tip._made + 1] = piece
	end
	tip.NineSlice = nine
	tip:SetPadding(0, 0, 0, 0)
	tip.ClearPadding = function(self) self._state.Padding = { n = 4, 0, 0, 0, 0 } end
	tip.SetCustomLineSpacing = function(self, spacing) self._lineSpacing = spacing end
	tip.GetCustomLineSpacing = function(self) return self._lineSpacing end
	tip.TextLeft1, tip.TextRight1 = line(tip, 1)
	tip.TextLeft2, tip.TextRight2 = line(tip, 2)
	tip.AddLine = function(self, text, r, g, b)
		self._count = self._count + 1
		local left, right = line(self, self._count)
		setLine(left, text, r, g, b)
		right:SetText(nil)
		right:Hide()
	end
	tip.AddDoubleLine = function(self, leftText, rightText, lr, lg, lb, rr, rg, rb)
		self._count = self._count + 1
		local left, right = line(self, self._count)
		setLine(left, leftText, lr, lg, lb)
		setLine(right, rightText, rr, rg, rb)
	end
	tip.NumLines = function(self)
		return self._count
	end
	tip.ClearLines = function(self)
		for i = 1, self._count do
			self._left[i]:SetText(nil)
			self._left[i]:Hide()
			self._right[i]:SetText(nil)
			self._right[i]:Hide()
		end
		self._count, self._info = 0, nil
		local cleared = self:GetScript("OnTooltipCleared")
		if cleared then
			cleared(self)
		end
	end
	tip.SetOwner = function(self, owner, anchor, x, y)
		self._owner, self._anchor = owner, { anchor, x, y }
		self:ClearLines()
	end
	-- RefreshData rebuilds the tooltip from its last data, as GameTooltipDataMixin:RefreshData does: Blizzard's lines, then the post-calls.
	tip.RefreshData = function(self)
		local info = self._info
		if not info then
			return
		end
		self:ClearLines()
		for _, l in ipairs(info.lines) do
			local lc, rc = l[3], l[4]
			if l[2] then
				self:AddDoubleLine(l[1], l[2], lc[1], lc[2], lc[3], rc[1], rc[2], rc[3])
			else
				self:AddLine(l[1], lc[1], lc[2], lc[3])
			end
		end
		T.PostCall(self._env, self, info.data)
	end
	tip.GetOwner = function(self)
		return self._owner
	end
	tip.GetLeftLine = function(self, index)
		return self._left[index]
	end
	tip.GetRightLine = function(self, index)
		return self._right[index]
	end
	if opts.statusBar then
		local bar = env.CreateFrame("StatusBar", nil, tip)
		bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-TargetingFrame-BarFill")
		bar:SetMinMaxValues(0, 1)
		bar:Hide()
		tip.StatusBar = bar
		tip._made[#tip._made + 1] = bar
		tip._made[#tip._made + 1] = bar:GetStatusBarTexture()
	end
	if opts.compareHeader then
		local header = env.CreateFrame("Frame", nil, tip)
		local art = header:CreateTexture(nil, "BACKGROUND")
		art:SetAtlas("tooltip-compare-label")
		header.Label = header:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		tip.CompareHeader = header
		tip._made[#tip._made + 1] = header
		tip._made[#tip._made + 1] = art
		tip._made[#tip._made + 1] = header.Label
	end
	if opts.closeButton then
		local close = env.CreateFrame("Button", nil, tip)
		local art = close:CreateTexture(nil, "ARTWORK")
		art:SetTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
		tip.CloseButton = close
		tip._made[#tip._made + 1] = close
		tip._made[#tip._made + 1] = art
	end
	if opts.itemTooltip then
		local item = env.CreateFrame("Frame", nil, tip)
		item.Icon = item:CreateTexture(nil, "ARTWORK")
		item.IconBorder = item:CreateTexture(nil, "OVERLAY")
		item.IconBorder:SetTexture("Interface\\Common\\WhiteIconFrame")
		item.IconOverlay = item:CreateTexture(nil, "OVERLAY")
		item.IconOverlay2 = item:CreateTexture(nil, "OVERLAY")
		item:Hide()
		tip.ItemTooltip = item
		for _, object in ipairs({ item, item.Icon, item.IconBorder, item.IconOverlay, item.IconOverlay2 }) do
			tip._made[#tip._made + 1] = object
		end
	end
	return tip
end

-- TooltipFont(env, name) -> the tooltip font object of that name, as its XML makes it (blizzard_fonts.lua). The XML gives
-- it no shadow, and what the client answers for one is not measured: /run print(GameTooltipText:GetShadowOffset())
-- print(GameTooltipText:GetShadowColor()). The fixture gives each a black shadow one unit right and down, so the tests
-- see Tooltips change it and give it back.
local function TooltipFont(env, name)
	local font = Fonts.Make(env, name)
	font:SetShadowOffset(1, -1)
	font:SetShadowColor(0, 0, 0, 1)
	return font
end

-- T.TOOLTIP_ORDER: the stand-in tooltips in the order the client makes them (wow-ui-source 9dc84f0:
-- Blizzard_GameTooltip's GameTooltip.xml, then Blizzard_UIPanels_Game's ItemRef.xml), so a scene stacks
-- them the same way on every run. T.TOOLTIPS maps each name to its options.
T.TOOLTIP_ORDER = {
	{ "ShoppingTooltip1", { compareHeader = true } },
	{ "ShoppingTooltip2", { compareHeader = true } },
	{ "GameTooltip", { statusBar = true, itemTooltip = true } },
	{ "EmbeddedItemTooltip", { statusBar = true, itemTooltip = true } },
	{ "ItemRefShoppingTooltip1", { compareHeader = true } },
	{ "ItemRefShoppingTooltip2", { compareHeader = true } },
	{ "ItemRefTooltip", { statusBar = true, closeButton = true } },
}
T.TOOLTIPS = {}
for _, entry in ipairs(T.TOOLTIP_ORDER) do
	T.TOOLTIPS[entry[1]] = entry[2]
end

-- Blizzard(env) installs the stand-in tooltips, font objects, tooltip data processor and the game
-- data the module reads. env._postCalls[type] lists the registered post-calls.
function T.Blizzard(env)
	env.Enum = {
		TooltipDataType = { Item = 0, Spell = 1, Unit = 2, Corpse = 3, Object = 4, Currency = 5, UnitAura = 7, Mount = 10, Macro = 25 },
		ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Artifact = 6, Heirloom = 7 },
		-- RestrictedActionsConstantsDocumentation.lua at 9dc84f0.
		AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 },
		AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 },
	}
	local function color(r, g, b)
		return { r = r, g = g, b = b, GetRGB = function(self) return self.r, self.g, self.b end }
	end
	env.NORMAL_FONT_COLOR = color(1, 0.82, 0)
	env.HIGHLIGHT_FONT_COLOR = color(1, 1, 1)
	env.GREEN_FONT_COLOR = color(0.1, 1, 0.1)
	env.RED_FONT_COLOR = color(1, 0.1, 0.1)
	env.CreateColor = function(r, g, b, a)
		local c = color(r, g, b)
		c.a = a
		c.GetRGBA = function(self)
			return self.r, self.g, self.b, self.a
		end
		return c
	end
	env.ITEM_QUALITY1_DESC, env.ITEM_QUALITY2_DESC = "Common", "Uncommon"
	env.ITEM_QUALITY3_DESC, env.ITEM_QUALITY4_DESC = "Rare", "Epic"
	env._postCalls = {}
	env.TooltipDataProcessor = {
		AllTypes = "ALL",
		AddTooltipPostCall = function(kind, fn)
			assert(kind ~= nil and type(fn) == "function", "AddTooltipPostCall(type, fn)")
			env._postCalls[kind] = env._postCalls[kind] or {}
			table.insert(env._postCalls[kind], fn)
		end,
	}
	TooltipFont(env, "GameTooltipHeaderText")
	TooltipFont(env, "GameTooltipText")
	TooltipFont(env, "GameTooltipTextSmall")
	env.GameTooltipDefaultContainer = env.CreateFrame("Frame", "GameTooltipDefaultContainer", env.UIParent)
	env._blizzard = {}
	for _, entry in ipairs(T.TOOLTIP_ORDER) do
		env._blizzard[#env._blizzard + 1] = T.Tooltip(env, entry[1], entry[2])
	end
	env.GameTooltip_SetDefaultAnchor = function(tooltip, parent)
		tooltip:SetOwner(parent, "ANCHOR_NONE")
		tooltip:ClearAllPoints()
		tooltip:SetPoint("BOTTOMRIGHT", env.GameTooltipDefaultContainer, "BOTTOMRIGHT")
	end
	env._items = {}
	local qualityColors = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }
	env.C_Item = {
		GetItemQualityByID = function(info)
			local item = env._items[info]
			return item and item.quality
		end,
		GetItemQualityColor = function(quality)
			local c = qualityColors[quality]
			if c then
				return c[1], c[2], c[3]
			end
		end,
		GetItemIconByID = function(info)
			local item = env._items[info]
			return item and item.icon
		end,
		GetDetailedItemLevelInfo = function(info)
			local item = env._items[info]
			if item and item.level then
				return item.level, false, item.level
			end
		end,
	}
end

-- New(opts) -> env, KstyleUI, the module's addon table. opts: the widget_env options, plus
--   login   false to stop after the module loads, before PLAYER_LOGIN
function T.New(opts)
	opts = opts or {}
	local setup = opts.setup
	local env, K = W.New({
		boot = false,
		saved = opts.saved,
		width = opts.width,
		height = opts.height,
		setup = function(env)
			T.Blizzard(env)
			if setup then
				setup(env)
			end
		end,
	})
	W.CoreEnv.LoadSaved(env)
	Load(T.Files(), env)
	if opts.login ~= false then
		W.CoreEnv.Login(env)
	end
	return env, K, env._addons[FOLDER]
end

-- Snapshot(env) remembers the fields and the call count of every stand-in Blizzard object.
function T.Snapshot(env)
	local snap = {}
	for _, tip in ipairs(env._blizzard) do
		for _, object in ipairs(tip._made) do
			snap[object] = { fields = fields(object), calls = #object._calls }
		end
	end
	return snap
end

-- Check(env, snap) fails on a field written onto a stand-in Blizzard object since the snapshot, other
-- than a hooked method, and on SetScript, SetParent or Hide called on one. The stand-ins' own line
-- handling (ClearLines hides unused lines) is Blizzard's, so it does not count.
function T.Check(env, snap)
	for _, tip in ipairs(env._blizzard) do
		for _, object in ipairs(tip._made) do
			local before = snap[object] or { fields = {}, calls = 0 }
			for k in pairs(fields(object)) do
				assert(before.fields[k] or T.HOOKED[k], "a field was written onto a Blizzard object: " .. tostring(k))
			end
			for i = before.calls + 1, #object._calls do
				local method = object._calls[i].method
				assert(method ~= "SetScript", "SetScript on a Blizzard object")
				assert(method ~= "SetParent", "SetParent on a Blizzard object")
				assert(method ~= "Hide" or object._standIn, "Hide on a Blizzard object")
			end
		end
	end
end

-- BlizzardShow(object, shown) shows or hides a stand-in as Blizzard's code would, and runs its
-- OnShow or OnHide script, without counting as a call the module made.
function T.BlizzardShow(object, shown)
	object._shown = shown and true or false
	if shown then
		object._env._showScripts(object)
		return
	end
	local script = object:GetScript(shown and "OnShow" or "OnHide")
	if script then
		script(object)
	end
end

-- PostCall(env, tooltip, data) runs the registered post-calls for data.type, as TooltipDataProcessor does, and keeps the data and
-- Blizzard's lines for RefreshData.
function T.PostCall(env, tooltip, data)
	if tooltip._left then
		local lines = {}
		for i = 1, tooltip:NumLines() do
			local l, r = tooltip._left[i], tooltip._right[i]
			lines[i] = { l:GetText(), r:IsShown() and r:GetText() or nil, { l:GetTextColor() }, { r:GetTextColor() } }
		end
		tooltip._info = { data = data, lines = lines }
	end
	for _, kind in ipairs({ "ALL", data.type }) do
		for _, fn in ipairs(env._postCalls[kind] or {}) do
			fn(tooltip, data)
		end
	end
end

-- Lines(tooltip) -> { { left, right }, ... } for the lines the tooltip shows.
function T.Lines(tooltip)
	local out = {}
	for i = 1, tooltip:NumLines() do
		out[i] = { tooltip._left[i]:GetText(), tooltip._right[i]:GetText() }
	end
	return out
end

-- Glass(K, tooltip) -> the module's glass frame on a tooltip, or nil.
function T.Glass(ns, tooltip)
	return ns.Style.Glass(tooltip)
end

T.Near = W.Near

return T
