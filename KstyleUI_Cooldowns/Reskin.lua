-- Reskin.lua: Blizzard's own Cooldown Manager items restyled in place with the Skin helpers, their text set against the item scale Edit Mode's IconSize gives them and moved by the text offsets from their own anchors, tracked buffs shaded and counted by the spell rules, the tracked buff row stopped at the grid by Cap; under Thin-line bars (Birg's) a restyled tracked bar keeps its slot and icon and draws its fill as a 2-unit line along the slot's top, the name and time under it as on the cast bars, Blizzard's anchors kept aside and given back.
local _, ns = ...

local K = KstyleUI
local Skin, Widgets = K.Skin, K.Widgets
local Cap, Settings, Style, Viewers, Rules = ns.Cap, ns.Settings, ns.Style, ns.Viewers, ns.Rules

local Reskin = {}
ns.Reskin = Reskin

local ICON_OUTSET = 0
local LINE_ICON_GAP = 5
local LINE_TEXT_GAP = 10
-- The text's outline: a pixel above its font and one below.
local LINE_OUTLINE_PIXELS = 2

local active = {}
local watchedItems = setmetatable({}, { __mode = "k" })
local watchedViewers = setmetatable({}, { __mode = "k" })
local nativeBars = setmetatable({}, { __mode = "k" })

local function LayoutBars()
	local viewer = Viewers.Frame("bars")
	if viewer and type(viewer.Layout) == "function" then viewer:Layout() end
end

local function IsTexture(region)
	return type(region) == "table" and type(region.GetObjectType) == "function" and region:GetObjectType() == "Texture"
end

local function Keep(...)
	local keep = {}
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if IsTexture(region) then
			keep[region] = true
		end
	end
	return keep
end

local function Crop(texture, crop)
	if IsTexture(texture) then
		texture:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
	end
end

local function Text(text, font, size, outline, role, shown)
	if type(text) == "table" and type(text.SetFont) == "function" then
		Style.Font(text, font, size, outline, role)
		Widgets.TextColor(text, "textEmphasis")
		if shown ~= nil then text:SetAlpha(shown == false and 0 or 1) end
	end
end

local function Native(text, item, moved, x, y)
	if type(text) ~= "table" or type(text.GetPoint) ~= "function" or not Widgets.MayMove(item) then return false end
	local side = K.Safe.Side(text)
	local base = side.base
	if not base then
		if not moved then return false end
		base = { justify = text:GetJustifyH() }
		local count = text:GetNumPoints()
		if ns.IsSecret(base.justify) or ns.IsSecret(count) then return false end
		for i = 1, count do
			local anchor = { text:GetPoint(i) }
			for j = 1, 5 do
				if ns.IsSecret(anchor[j]) then return false end
			end
			base[i] = anchor
		end
		side.base = base
	end
	x, y = Widgets.Snap(item, x), Widgets.Snap(item, y)
	text:ClearAllPoints()
	for _, anchor in ipairs(base) do
		text:SetPoint(anchor[1], anchor[2], anchor[3], anchor[4] + x, anchor[5] + y)
	end
	text:SetJustifyH(base.justify)
	if not moved then side.base = nil end
	return moved
end

local function Spell(item)
	if type(item.GetSpellID) ~= "function" then return nil end
	local ok, spell = pcall(item.GetSpellID, item)
	return ok and spell or nil
end

function Reskin.Buff(item)
	if not active.buffs then return end
	local cfg, rule = Settings.current.buffs, Rules.ForSpell(Spell(item))
	local applications = type(item.Applications) == "table" and item.Applications.Applications
	if type(applications) == "table" and type(applications.SetAlpha) == "function" then
		local alpha, counted = (cfg.showCount or rule.count) and not rule.noCount and 1 or 0, K.Safe.Side(applications)
		if counted.alpha ~= alpha then
			counted.alpha = alpha
			applications:SetAlpha(alpha)
		end
	end
	local icon, side, grey = item.Icon, K.Safe.Side(item), false
	if not IsTexture(icon) then return end
	local shade = rule.grey and "grey" or rule.colour and "colour" or cfg.inactiveShade
	if not rule.activeGlow then Style.Glow(side, item, "glow", false) end
	if shade == "grey" or rule.activeGlow then
		local ok, on = false, nil
		if type(item.IsActive) == "function" then ok, on = pcall(item.IsActive, item) end
		if not ok or ns.IsSecret(on) then return end
		grey = shade == "grey" and on ~= true
		Style.Glow(side, item, "glow", rule.activeGlow and on == true, Rules.Colour(rule.activeGlow, "glow"))
	end
	if grey ~= (side.greyed or false) then
		side.greyed = grey or nil
		icon:SetDesaturated(grey)
	end
end

local function ItemScale(item)
	local ok, scale = pcall(item.GetScale, item)
	if ok and type(scale) == "number" and not ns.IsSecret(scale) and scale > 0 then
		return scale
	end
	return 1
end

local function Outset(backdrop, outset)
	if backdrop then
		local pixel = K.Scale.Pixel(1) / Widgets.ScaleFactor(backdrop)
		local farX, farY = Widgets.Remainder(backdrop.target or backdrop:GetParent())
		local fraction = farX .. ":" .. farY
		if backdrop.inset ~= -outset or backdrop.reskinPixel ~= pixel or backdrop.reskinFraction ~= fraction then
			backdrop.inset, backdrop.reskinPixel, backdrop.reskinFraction = -outset, pixel, fraction
			backdrop:Restyle()
			backdrop.chrome:Restyle()
		end
	end
	return backdrop
end

local function Toggle(cooldown, group, method, key, off, native)
	if type(cooldown[method]) ~= "function" then return end
	local side = K.Safe.Side(cooldown)
	local state = side[method]
	if not state then
		state = { native = native }
		side[method] = state
		hooksecurefunc(cooldown, method, function(frame, value)
			if state.busy then return end
			state.native = value
			if active[group] and not Settings.current[group][key] then
				state.busy = true
				frame[method](frame, off)
				state.busy = nil
			end
		end)
	end
	local disabled = not Settings.current[group][key]
	if disabled or state.disabled then
		state.busy = true
		local value = state.native
		if disabled then value = off end
		cooldown[method](cooldown, value)
		state.busy = nil
	end
	state.disabled = disabled
end

local function SkinIcon(group, item)
	local cfg, current, rule = Settings.current[group], Settings.current, Rules.ForSpell(Spell(item))
	local scale = ItemScale(item)
	local icon = item.Icon
	if IsTexture(icon) then
		Skin.Strip(item, { keep = Keep(icon, item.OutOfRange) })
		Crop(icon, cfg.iconZoom)
	end
	local backdrop = Outset(Skin.Backdrop(item, { icon = true, inset = -ICON_OUTSET / scale }), ICON_OUTSET / scale)
	if backdrop and backdrop.chrome and backdrop.chrome.SetRimAccent then
		if current.accent == "quiet" then
			backdrop.chrome:SetRim(Widgets.Rgba("edgeInner"))
		else
			local r, g, b = Settings.Accent()
			backdrop.chrome:SetRimAccent(r, g, b)
		end
	end
	if backdrop and backdrop.chrome then
		backdrop.chrome:SetShadow(false)
		local dress = current.medallionsIcons and K.HudStyle.Current() == "medallions"
		if dress and not backdrop.medOverlay then
			backdrop.medOverlay = CreateFrame("Frame", nil, item)
			backdrop.medOverlay:SetFrameLevel(item:GetFrameLevel() + 1)
			Widgets.Cover(backdrop.medOverlay, item)
		end
		Widgets.MedallionsFrame(backdrop, dress, backdrop.medOverlay)
	end
	local cooldown = item.Cooldown
	if type(cooldown) == "table" and type(cooldown.GetCountdownFontString) == "function" then
		Toggle(cooldown, group, "SetHideCountdownNumbers", "timer", true, not Viewers.Frame(group).timerShown)
		Toggle(cooldown, group, "SetDrawSwipe", "swipe", false, item.cooldownShowSwipe)
		if group ~= "buffs" then Toggle(cooldown, group, "SetDrawEdge", "edge", false, item.cooldownShowDrawEdge) end
		local text = cooldown:GetCountdownFontString()
		Text(text, current.timerFont, cfg.timerSize / scale, current.timerOutline, group ~= "essential" and "timer" or nil)
		if text and rule.timerColour then Style.TextColour(text, rule.timerColour, "textEmphasis") end
		Style.Countdown(cooldown, group == "essential")
		if text and (group == "essential" or group == "buffs") then
			if group == "buffs" then
				text:ClearAllPoints()
				text:SetPoint("TOP", item, "BOTTOM", 0, -Widgets.Snap(item, 2 / scale))
				text:SetJustifyH("CENTER")
			else
				Style.PlaceEssential(text, item, scale)
			end
		end
		local x, y = cfg.timerX / scale, cfg.timerY / scale
		if text and (group ~= "utility" or Native(text, item, cfg.timerPosition ~= "" or x ~= 0 or y ~= 0, x, y) and cfg.timerPosition ~= "") then
			Style.MoveText(text, item, cfg.timerPosition, x, y)
		end
	end
	local charges = type(item.ChargeCount) == "table" and item.ChargeCount.Current
	local x, y, shown = cfg.countX / scale, cfg.countY / scale, ((cfg.showCount or rule.count) and not rule.noCount) == true
	Text(charges, current.countFont, cfg.countSize / scale, current.countOutline, nil, shown)
	Native(charges, item, x ~= 0 or y ~= 0, x, y)
	local applications = type(item.Applications) == "table" and item.Applications.Applications
	if group == "buffs" then shown = nil end
	Text(applications, current.countFont, cfg.countSize / scale, current.countOutline, nil, shown)
	Native(applications, item, x ~= 0 or y ~= 0, x, y)
	if group == "buffs" then Reskin.Buff(item) end
end

-- ReadPoints(region) -> the region's anchors as GetPoint gives them, or nil when one reads secret.
local function ReadPoints(region)
	local count = region:GetNumPoints()
	if ns.IsSecret(count) then return nil end
	local out = {}
	for i = 1, count do
		local anchor = { region:GetPoint(i) }
		for j = 1, 5 do
			if ns.IsSecret(anchor[j]) then return nil end
		end
		out[i] = anchor
	end
	return out
end

-- Place(region, points): the line's own anchoring, which the Anchored hook below leaves alone.
local placing = false
local function Place(region, points)
	placing = true
	local ok, err = pcall(function()
		region:ClearAllPoints()
		for _, point in ipairs(points) do
			region:SetPoint(point[1], point[2], point[3], point[4], point[5])
		end
	end)
	placing = false
	if not ok then error(err, 0) end
end

-- Anchored(region, method, point): Blizzard anchored a region the line holds (SetBarContent anchors the bar's LEFT
-- without clearing its points, when Edit Mode's bar content changes or a pooled item is acquired). The call is folded
-- into the anchors kept aside, read back from the region, so leaving the line restores Blizzard's layout as it stands
-- now and never a stale one; then the line's own points go back on.
local function Anchored(region, method, point)
	if placing then return end
	local side = K.Safe.Side(region)
	local base = side.lineBase
	if not base then return end
	local now = method ~= "ClearAllPoints" and ReadPoints(region) or nil
	if method == "ClearAllPoints" then
		side.lineBase = {}
	elseif method == "SetAllPoints" then
		side.lineBase = now or {}
	elseif now and type(point) == "string" then
		local found
		for _, anchor in ipairs(now) do
			if anchor[1] == point then found = anchor end
		end
		if found then
			local kept = false
			for i, anchor in ipairs(base) do
				if anchor[1] == point then base[i], kept = found, true end
			end
			if not kept then base[#base + 1] = found end
		end
	end
	if side.linePoints and Widgets.MayMove(side.lineItem or region) then Place(region, side.linePoints) end
end

-- Hold(region, item, points) places a Blizzard bar region by points, its own anchors kept aside on the first move and
-- kept current by Anchored; Hold(region, item) puts them back. Nothing moves while the item may not, or while an anchor
-- reads secret.
local function Hold(region, item, points)
	if type(region) ~= "table" or type(region.GetPoint) ~= "function" or not Widgets.MayMove(item) then return false end
	local side = K.Safe.Side(region)
	local base = side.lineBase
	if not points then
		if not base then return false end
		side.linePoints, side.lineItem = nil, nil
		Place(region, base)
		side.lineBase = nil
		return true
	end
	if not base then
		base = ReadPoints(region)
		if not base then return false end
		side.lineBase = base
		if not side.lineHooked then
			side.lineHooked = true
			for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints" }) do
				if type(region[method]) == "function" then
					hooksecurefunc(region, method, function(self, point) Anchored(self, method, point) end)
				end
			end
		end
	end
	side.linePoints, side.lineItem = points, item
	Place(region, points)
	return true
end

-- The line's thickness and the gap under it, in the item's own units (unit is Widgets.ScaleFactor(item)).
local function LineThickness(bar, unit)
	return math.max(Widgets.Border(bar), Widgets.Snap(bar, Widgets.LINE_BAR / unit))
end

local function TextGap(item, unit)
	return Widgets.Snap(item, Settings.LINE_TEXT_GAP / unit)
end

-- The tallest text Blizzard's bar draws, in the bar's own units: the font size of its name and of its time, each only
-- while Blizzard shows it. Edit Mode's Bar Content decides the name (Icon Only hides it); KstyleUI's own name and time
-- settings never reach Blizzard's bar. A size that cannot be read leaves no room.
local function DrawnText(bar)
	local tallest = 0
	for _, text in ipairs({ bar.Name, bar.Duration }) do
		local shown = type(text) == "table" and type(text.IsShown) == "function" and text:IsShown()
		if ns.IsSecret(shown) or shown then
			local _, size = text:GetFont()
			if ns.IsSecret(size) or type(size) ~= "number" then return math.huge end
			tallest = math.max(tallest, size)
		end
	end
	return tallest
end

-- LineFits(item, bar, slot) -> whether a slot `slot` tall holds the line, the gap under it and the text the bar
-- really draws with its outline, a pixel above its font and one below. Everything is measured in the item's own
-- units, as LineBar lays the line out, and counted in whole pixels of them: the font is the one the bar holds, after
-- the text floor, the interface font scale and the item's and the viewer's scales, so it is set before this runs.
local function LineFits(item, bar, slot)
	local unit = Widgets.ScaleFactor(item)
	local pixel = K.Scale.Pixel(1) / unit
	local room = slot - LineThickness(bar, unit) - TextGap(item, unit)
	return math.floor(room / pixel + 0.5) >= math.floor(DrawnText(bar) / pixel + 0.5) + LINE_OUTLINE_PIXELS
end

-- Hang(text, on): a text Hold moved under the line hangs from the top of its box, 2 units under the line, however tall
-- the lane below it is; off, once Hold gives its anchors back, Blizzard's own vertical justification comes back.
local function Hang(text, on)
	if type(text) ~= "table" or type(text.SetJustifyV) ~= "function" then return end
	local side = K.Safe.Side(text)
	if on then
		if side.justifyV == nil then
			local native = text:GetJustifyV()
			if ns.IsSecret(native) then return end
			side.justifyV = native or "MIDDLE"
		end
		text:SetJustifyV("TOP")
	elseif side.justifyV ~= nil then
		text:SetJustifyV(side.justifyV)
		side.justifyV = nil
	end
end

-- LineBar(item, bar, on): Thin-line bars on the restyled bar. On, the black edge goes, the dark track stays under the
-- fill, and the bar is a 2-unit line along the slot's top from the icon's right (the slot's left when Blizzard hides
-- the icon) to its end, with the time under its right end and the name before it, as the cast bars hold their spell.
-- Off, the edge and Blizzard's anchors come back.
-- The width the line's two points give it, set as well: the track's far edge rounds from GetWidth, which can still
-- hold the bar's old width until the new points resolve.
local function SizeLine(bar, item, icon, gap)
	local itemWidth, iconWidth = item:GetWidth(), icon and icon:GetWidth() or 0
	if ns.IsSecret(itemWidth) or ns.IsSecret(iconWidth) or type(itemWidth) ~= "number" or type(iconWidth) ~= "number" then return end
	bar:SetWidth(math.max(1, itemWidth - (icon and iconWidth + gap or 0)))
end

local function LineBar(item, bar, on)
	local edge = Widgets.BarEdge(bar)
	edge.soft:SetShown(not on)
	edge.hard:SetShown(not on)
	if not on then
		Hold(bar, item)
		for _, text in ipairs({ bar.Name, bar.Duration }) do
			if Hold(text, item) then Hang(text, false) end
		end
		return
	end
	local unit = Widgets.ScaleFactor(item)
	local icon = item.Icon
	local iconShown = type(icon) == "table" and type(icon.IsShown) == "function" and icon:IsShown()
	if ns.IsSecret(iconShown) then iconShown = true end
	local left = iconShown and { "TOPLEFT", icon, "TOPRIGHT", Widgets.Snap(item, LINE_ICON_GAP / unit), 0 } or { "TOPLEFT", item, "TOPLEFT", 0, 0 }
	if not Hold(bar, item, { left, { "TOPRIGHT", item, "TOPRIGHT", 0, 0 } }) then return end
	bar:SetHeight(LineThickness(bar, unit))
	SizeLine(bar, item, iconShown and icon, iconShown and left[4] or 0)
	local gap = TextGap(item, unit)
	-- The time and the name under the line, their boxes held to the slot's foot, so no text box leaves its slot.
	if Hold(bar.Duration, item, { { "TOPRIGHT", bar, "BOTTOMRIGHT", 0, -gap }, { "BOTTOMRIGHT", item, "BOTTOMRIGHT", 0, 0 } }) then
		Hang(bar.Duration, true)
	end
	if Hold(bar.Name, item, { { "TOPLEFT", bar, "BOTTOMLEFT", 0, -gap }, { "BOTTOMRIGHT", bar.Duration, "BOTTOMLEFT", -Widgets.Snap(item, LINE_TEXT_GAP / unit), 0 } }) then
		Hang(bar.Name, true)
	end
end

local function SkinBar(item)
	local cfg, current, rule = Settings.current.bars, Settings.current, Rules.ForSpell(Spell(item))
	local scale = ItemScale(item)
	if not nativeBars[item] then
		nativeBars[item] = { item:GetHeight(), item.Bar:GetHeight(), item.Icon:GetWidth(), item.Icon:GetHeight() }
	end
	local height = Widgets.Snap(item, cfg.height / Widgets.ScaleFactor(item))
	item:SetHeight(height)
	local bar = item.Bar
	if type(bar) == "table" and type(bar.GetStatusBarTexture) == "function" then
		bar:SetHeight(math.max(1, height - 2 * Widgets.Border(bar)))
		local keep = Keep(bar:GetStatusBarTexture())
		for region in pairs(Widgets.BarEdge(bar).regions) do
			keep[region] = true
		end
		Skin.Strip(bar, { keep = keep })
		bar:SetStatusBarTexture(cfg.texture)
		Text(bar.Name, current.nameFont, cfg.nameSize / scale, current.nameOutline, "body")
		Text(bar.Duration, current.timerFont, cfg.timerSize / scale, current.timerOutline, "timer")
		local line = cfg.line == true and LineFits(item, bar, height)
		local r, g, b, a = Settings.BarColor()
		bar:SetStatusBarColor(r, g, b, line and 1 or a)
		LineBar(item, bar, line)
	end
	local frame = item.Icon
	if type(frame) == "table" and IsTexture(frame.Icon) then
		frame:SetWidth(height)
		frame:SetHeight(height)
		Skin.Strip(frame, { keep = Keep(frame.Icon) })
		Crop(frame.Icon, cfg.iconZoom)
		Outset(Skin.Backdrop(frame, { shape = "tile", fill = "buttonFill", inset = -ICON_OUTSET / scale }), ICON_OUTSET / scale)
		Text(frame.Applications, current.countFont, cfg.countSize / scale, current.countOutline, nil, ((cfg.showCount or rule.count) and not rule.noCount) == true)
	end
end

local function Reskinned(frame)
	Reskin.Item(watchedItems[frame], frame)
end

function Reskin.Item(group, item)
	if not active[group] or type(item) ~= "table" then
		return
	end
	if not watchedItems[item] then
		for _, method in ipairs({ "SetScale", "OnCooldownIDSet", "SetBarContent" }) do
			if type(item[method]) == "function" then hooksecurefunc(item, method, Reskinned) end
		end
	end
	watchedItems[item] = group
	if group == "bars" then
		SkinBar(item)
	else
		SkinIcon(group, item)
	end
	if group == "buffs" then
		Cap.Watch(item)
	end
end

local function Hint()
	local account = K.Store.Account()
	if not (account.cooldownViewerHinted or Reskin.quiet) and ns.Path.ViewerOff() then
		account.cooldownViewerHinted = true
		ns.Log("Blizzard's Cooldown Manager is switched off, so the restyled viewers show nothing")
		local path = K.Locale.Path(GAMEMENU_OPTIONS, "Options", SETTING_GROUP_GAMEPLAY, "Gameplay", ADVANCED_OPTIONS_LABEL, "Advanced Options")
		K.Print(K.L["Turn on the Cooldown Manager in %s to see the restyled cooldowns."]:format(path))
	end
end

function Reskin.Start(group)
	if not Viewers.Watch(group, Reskin.Item) then
		return false
	end
	active[group] = true
	local frame = Viewers.Frame(group)
	if not watchedViewers[frame] and type(frame.SetScale) == "function" then
		watchedViewers[frame] = group
		hooksecurefunc(frame, "SetScale", function(viewer)
			local current = watchedViewers[viewer]
			if active[current] then
				Viewers.EachItem(current, Reskin.Item)
				if current == "bars" then LayoutBars() end
			end
		end)
	end
	Viewers.EachItem(group, Reskin.Item)
	if group == "bars" then LayoutBars() end
	if group == "buffs" then
		Cap.Start()
	end
	Hint()
	return true
end

function Reskin.Refresh()
	for group in pairs(active) do
		Viewers.EachItem(group, Reskin.Item)
	end
	if active.bars then LayoutBars() end
	if active.buffs then
		Cap.Queue()
	end
end

local function Restore(_, item)
	local side = K.Safe.Side(item)
	Style.Glow(side, item, "glow", false)
	if side.greyed and IsTexture(item.Icon) then
		side.greyed = nil
		item.Icon:SetDesaturated(false)
	end
	local applications = type(item.Applications) == "table" and item.Applications.Applications
	local counted = type(applications) == "table" and K.Safe.Side(applications)
	if counted and counted.alpha == 0 then applications:SetAlpha(1) end
	if counted then counted.alpha = nil end
	local cooldown = item.Cooldown
	local countdown = type(cooldown) == "table" and type(cooldown.GetCountdownFontString) == "function" and cooldown:GetCountdownFontString()
	Style.TextColour(countdown, nil, "textEmphasis")
	Native(countdown, item, false, 0, 0)
	Native(type(item.ChargeCount) == "table" and item.ChargeCount.Current, item, false, 0, 0)
	Native(applications, item, false, 0, 0)
	local state = type(cooldown) == "table" and K.Safe.Side(cooldown).SetDrawEdge
	if state and state.disabled then
		state.busy, state.disabled = true, nil
		cooldown:SetDrawEdge(state.native)
		state.busy = nil
	end
end

function Reskin.Stop()
	local capped, bars = active.buffs, active.bars
	for group in pairs(active) do
		Viewers.EachItem(group, Restore)
		active[group] = nil
	end
	for item, native in pairs(nativeBars) do
		LineBar(item, item.Bar, false)
		item:SetHeight(native[1])
		item.Bar:SetHeight(native[2])
		item.Icon:SetWidth(native[3])
		item.Icon:SetHeight(native[4])
		nativeBars[item] = nil
	end
	if bars then LayoutBars() end
	if capped then
		Cap.Stop()
	end
end

function Reskin.IsActive(group)
	return active[group] == true
end
