-- AuraSamples.lua: the settings preview's sample auras on each sample group frame: debuff icons with their stack and timer labels, the +N chip, heal icons, the boss icon, the dispel wash and ring and the type letter, built, laid out and painted with the aura engine's own tiles and measures.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Settings, Style, Button, Auras = ns.Settings, ns.Style, ns.Button, ns.Auras
local NewTile, NewDispel, PlaceIcon, PlaceTimer, Zoom, IconZoom = Auras.NewTile, Auras.NewDispel, Auras.PlaceIcon, Auras.PlaceTimer, Auras.Zoom, Auras.IconZoom
local Block, Anchor, Count, TimerSize, HealIcons, Under, LayoutDispel = Auras.Block, Auras.Anchor, Auras.Count, Auras.TimerSize, Auras.HealIcons, Auras.Under, Auras.LayoutDispel
local CONTAINER_LEVEL, COUNT_SHARE, BOSS_SLOT, DISPEL_SUBLEVEL, MARK = Auras.CONTAINER_LEVEL, Auras.COUNT_SHARE, Auras.BOSS_SLOT, Auras.DISPEL_SUBLEVEL, Auras.MARK

local SAMPLE_ICONS = { 136207, 135848, 136139, 136071, 135894, 136207, 135848, 136139, 136071, 135894 }
local SAMPLE_TYPES = Auras.DISPEL_ORDER
local SAMPLE_LASTING = 6
local SAMPLE_BUFF_ICONS = { 136081, 135953, 135940 }
local SAMPLE_BOSS_ICON = 136207

local function BuildSamples(f)
	if not f.sample then
		return
	end
	local holder = CreateFrame("Frame", nil, f)
	holder:SetFrameLevel(f:GetFrameLevel() + CONTAINER_LEVEL)
	f.sampleAuraHolder = holder
	f.sampleAuras = {}
	for i, fileID in ipairs(SAMPLE_ICONS) do
		local icon = CreateFrame("Frame", nil, holder)
		local tile = NewTile(icon)
		tile.icon:SetTexture(fileID)
		icon.tile, icon.art = tile, tile.icon
		f.sampleAuras[i] = icon
	end
	f.sampleBuffs = {}
	for i, fileID in ipairs(SAMPLE_BUFF_ICONS) do
		local icon = CreateFrame("Frame", nil, holder)
		local tile = NewTile(icon)
		tile.icon:SetTexture(fileID)
		icon.tile, icon.art = tile, tile.icon
		f.sampleBuffs[i] = icon
	end
	local boss = CreateFrame("Frame", nil, holder)
	boss.tile = NewTile(boss)
	boss.tile.icon:SetTexture(SAMPLE_BOSS_ICON)
	boss:SetFrameLevel(holder:GetFrameLevel() + #SAMPLE_ICONS + 1)
	f.sampleBoss = boss
	local chip = CreateFrame("Frame", nil, holder)
	chip:SetFrameLevel(holder:GetFrameLevel() + #SAMPLE_ICONS + 1)
	chip.chrome = Widgets.IconChrome(chip)
	chip.text = Widgets.FontString(chip, "OVERLAY")
	chip.text:SetPoint("CENTER", chip, "CENTER", 0, 0)
	f.sampleChip = chip
	f.sampleDispel = CreateFrame("Frame", nil, holder)
	f.sampleDispel:SetAllPoints(f)
	f.sampleDispelWash, f.sampleDispelRing = NewDispel(f.sampleDispel)
	f.sampleDispel.kstyleLevel = f.sampleDispel:GetFrameLevel()
end
Button.built[#Button.built + 1] = BuildSamples

local function SampleLabel(icon, key, on, text, size)
	local label = icon[key]
	if on and not label then
		label = Widgets.Fitted(Widgets.FontString(icon.tile.skin, "OVERLAY"))
		label:SetText(text)
		icon[key] = label
	end
	if label then
		Style.SetFont(label, Settings.current.text.healthFont, size, Settings.current.auras.textOutline)
		label:SetShown(on)
	end
	return label
end

local function LayoutSamples(f, k)
	local holder = f.sampleAuraHolder
	local block = Block(f, k)
	local size, spacing = block.size, block.spacing
	local columns = math.max(1, block.columns)
	f.sampleCells = block.cells
	local point, x, y = Anchor(f, block, k)
	holder:ClearAllPoints()
	holder:SetPoint(point, f, "TOPLEFT", x, y)
	holder:SetSize(size, size)
	local dx = k.auraGrowth == "LEFT" and -1 or 1
	local dy = k.auraWrap == "DOWN" and -1 or 1
	for i, icon in ipairs(f.sampleAuras) do
		local index = i - 1
		local col, row = index % columns, math.floor(index / columns)
		icon:ClearAllPoints()
		icon:SetSize(size, size)
		icon:SetPoint(point, holder, point, dx * col * (size + spacing), dy * row * (size + spacing))
		icon.tile.chrome:Restyle()
		icon.tile.chrome:SetRimAccent(Style.Accent())
		PlaceIcon(icon.tile)
		Zoom(icon.art, Settings.current.auras.zoom)
	end
	local first, a = f.sampleAuras[1], Settings.current.auras
	local textSize = math.max(6, math.floor(size * COUNT_SHARE + 0.5))
	local count = SampleLabel(first, "count", a.stacks, "3", textSize)
	if count then
		local inset = PlaceIcon(first.tile)
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", first.tile.skin, "BOTTOMRIGHT", Widgets.Snap(first.tile.skin, a.countX) - inset, inset + Widgets.Snap(first.tile.skin, a.countY))
	end
	local timer = SampleLabel(first, "timer", a.timers and not block.noTimer, "12s", block.timerSize or TimerSize(size))
	if timer then
		PlaceTimer(timer, first.tile.skin)
		timer:SetTextColor(Tokens.Color(12 < a.expiring and "timerExpiring" or "white"))
	end
	local chip = f.sampleChip
	local last = f.sampleAuras[math.max(1, block.cells)]
	chip:ClearAllPoints()
	chip:SetAllPoints(last)
	chip.chrome:Restyle()
	local r, g, b = Tokens.Color("buttonFill")
	chip.chrome:SetFillRGBA(r, g, b, 1)
	Style.SetFont(chip.text, Settings.current.text.healthFont, math.max(8, math.floor(size * 0.42 + 0.5)), "")
	chip.text:SetTextColor(Tokens.Color("textEmphasis"))
	local side, fit, buffSize, buffSpacing, _, _, row = HealIcons(f, k)
	f.sampleBuffFit = fit
	for i, icon in ipairs(f.sampleBuffs) do
		icon:ClearAllPoints()
		icon:SetSize(buffSize, buffSize)
		local along = (i - 1) * (buffSize + buffSpacing)
		if row and side == "RIGHT" then
			icon:SetPoint("TOPRIGHT", f, "TOPLEFT", Widgets.Snap(f, row.left + row.width - along), -Widgets.Snap(f, row.top))
		elseif row then
			icon:SetPoint("TOPLEFT", f, "TOPLEFT", Widgets.Snap(f, row.left + along), -Widgets.Snap(f, row.top))
		else
			icon:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		end
		icon.tile.chrome:Restyle()
		icon.tile.chrome:SetRimAccent(Style.Accent())
		PlaceIcon(icon.tile)
		Zoom(icon.art, IconZoom("buff"))
	end
	local rect, boss = f.parts and f.parts.boss, f.sampleBoss
	if rect then
		boss:ClearAllPoints()
		boss:SetSize(Widgets.Snap(f, rect.width), Widgets.Snap(f, rect.height))
		boss:SetPoint("TOPLEFT", f, "TOPLEFT", Widgets.Snap(f, rect.left), -Widgets.Snap(f, rect.top))
		boss.tile.chrome:Restyle()
		boss.tile.chrome:SetRimAccent(Style.Accent())
		PlaceIcon(boss.tile)
		Zoom(boss.tile.icon, IconZoom(BOSS_SLOT))
	end
	Under(f, f.sampleDispel)
	LayoutDispel(f.sampleDispelWash, f.sampleDispelRing, f.sampleDispel, f.chrome:Chamfer())
end

local function Applied(f, _, k)
	if f.sample then
		LayoutSamples(f, k)
	end
end
Style.appliers[#Style.appliers + 1] = Applied

local function PaintSample(f, sample)
	local k, a = Settings.current[f.kind], Settings.current.auras
	local cells = math.min(f.sampleCells or Count(k), #f.sampleAuras)
	local kept = {}
	local enemy = not (a.canApply or a.source == "PLAYERS" or a.filter == "ROLE" or a.filter == "CROWD_CONTROL")
	for i = 1, a.enabled and enemy and a.filter ~= "BOSS" and a.filter ~= "IMPORTANT" and (sample.debuffs or 0) or 0 do
		local kind = SAMPLE_TYPES[i]
		if (kind and a[kind] or not kind and a.typeMode ~= "ONLY") and (i ~= SAMPLE_LASTING or a.lasting) then
			kept[#kept + 1] = i
		end
	end
	local debuffs = #kept
	local more = cells > 0 and debuffs > cells
	local shown = more and cells - 1 or math.min(debuffs, cells)
	local d = Settings.current.dispel
	for i, icon in ipairs(f.sampleAuras) do
		icon:SetShown(i <= shown)
		if kept[i] then icon.art:SetTexture(SAMPLE_ICONS[kept[i]]) end
		local c = d.iconBorder and kept[i] and (d.custom and d or Settings.defaults.dispel)[SAMPLE_TYPES[kept[i]] or ""]
		if c and not icon.typeBorder then icon.typeBorder = Widgets.NineSlice(icon.tile.skin, "chamferTile", "BORDER", DISPEL_SUBLEVEL) end
		if icon.typeBorder then
			Widgets.ShowSlice(icon.typeBorder, c and true or false)
			if c then
				Widgets.LayoutSlice(icon.typeBorder, icon.tile.skin, icon.tile.chrome:Chamfer(), 0)
				Widgets.ColorSlice(icon.typeBorder, c.r, c.g, c.b, 1)
			end
		end
	end
	if more then
		Widgets.SetText(f.sampleChip.text, MARK .. (debuffs - shown))
	end
	f.sampleChip:SetShown(more)
	f.sampleBoss:SetShown(a.enabled and enemy and a.typeMode ~= "ONLY" and a.filter ~= "IMPORTANT" and sample.boss == true and f.parts ~= nil and f.parts.boss ~= nil)
	local hots = Settings.current.buffs.enabled and math.min(sample.hots or 0, f.sampleBuffFit or k.buffCount) or 0
	for i, icon in ipairs(f.sampleBuffs) do
		icon:SetShown(i <= hots)
	end
	local own = sample.dispel and d.custom and d[sample.dispel:lower()]
	if sample.dispel and d.icon ~= "NONE" then
		f.sampleType = f.sampleType or f.text:CreateTexture(nil, "OVERLAY")
		f.sampleType:SetTexture((Tokens.Texture("dispel" .. sample.dispel:sub(1, 1))))
		f.sampleType:SetVertexColor(own and own.r or 1, own and own.g or 1, own and own.b or 1)
		Style.Pin(f, f.sampleType, d.icon, Widgets.Snap(f, math.min(d.iconSize, Style.PinRoom(f))), d.x, d.y)
	end
	if f.sampleType then f.sampleType:SetShown(sample.dispel ~= nil and d.icon ~= "NONE") end
	local dispel = a.dispelHighlight and sample.dispel
	if dispel then
		local r, g, b = Tokens.Color("rare")
		if own then r, g, b = own.r, own.g, own.b end
		Widgets.ColorSlice(f.sampleDispelWash, r, g, b, a.dispelAlpha)
		Style.ColorRing(f.sampleDispelRing, r, g, b, 1)
	end
	f.sampleDispel:SetShown(dispel and true or false)
end
Style.painters[#Style.painters + 1] = PaintSample
