-- Consumables.lua: a secure auto-filled item bar, fixed during combat, with the action bars' sockets and options.
local _, ns = ...

local K, C = KstyleUI, setmetatable(ns.Consumables, { __index = ns.BarClass })
local OWNER, KEY = "ActionBarsConsumables", "consumables.bar"
local holder, header, backing
local buttons, selected, counts = {}, {}, {}
local queued, applying, dirty, live, listening = false, false, true, false, false
local pendingRefresh
C.buttons = buttons
local INVENTORY_EVENTS = {
	BAG_UPDATE_DELAYED = "Refresh", PLAYER_LEVEL_UP = "Refresh", SPELL_UPDATE_COOLDOWN = "Update", BAG_UPDATE_COOLDOWN = "Update",
	GET_ITEM_INFO_RECEIVED = "ItemInfoReceived", SPELLS_CHANGED = "SpellsChanged",
}

local function Config() return ns.Config("consumables") end
local function Wanted() return ns.running == true and Config().enabled == true end

C.hovered, C.alpha, C.target = 0, 1, 1
C.setAlpha = function(frame, value) frame:SetAlpha(value); C.alpha = value end
C.checkFade = function() C:CheckFade() end

function C:RefreshFade()
	if live then ns.BarClass.RefreshFade(self) end
end

local targets = {}

local function Hint(b, family)
	if b.binding then b.hint, b.glyphs, b.key = ns.KeyHint(b, b.binding, family)
	else b.hint, b.glyphs, b.key = nil, nil, nil end
end

local function PaintKey(b)
	if Config().hotkey == false or not b.binding then b:SetHotkey("")
	elseif b.glyphs then K.Widgets.SetText(b.hotkey, b.glyphs)
	else b:SetHotkey(b.hint) end
end

function C.Bindings(family)
	if not live then return end
	for _, b in ipairs(buttons) do
		Hint(b, family)
		PaintKey(b)
	end
end

function C.Counts()
	for i, record in ipairs(selected) do
		local b, count = buttons[i], counts[record.id] or 0
		b:SetUsable(count > 0)
		b.count:SetText(Config().count ~= false and tostring(count) or "")
	end
end

function C.Update()
	local item = C_Item
	for i, record in ipairs(selected) do
		local b = buttons[i]
		if item and item.GetItemCooldown then
			local start, duration = item.GetItemCooldown(record.id)
			if ns.IsSecret(start) or ns.IsSecret(duration) then
				b.cooldown:SetCooldown(start, duration)
			elseif C.Plain(start, "number") and C.Plain(duration, "number") then
				b:SetCooldown(start, duration)
			end
		end
	end
end

function C.Dock()
	if not (live and Wanted()) or InCombatLockdown() or not Config().attached then return end
	local style = K.HudStyle.Current()
	local key = "unitframes.player"
	local player = K.Layout.Element(key)
	if not player then return end
	local layouts, class, name = K.Setup.Layouts, K.Scale.Aspect(), K.Layout.Setting("preset")
	local position = layouts.Attached(name, KEY, class, style)
	local reference = layouts.Place(name, style, class, key)
	if not position or not reference then return end
	local width = layouts.ConsumableFootprint(class, style)
	local frame = player.frame
	local defaultWidth = (layouts.Aspect(class, style, name, key) or layouts.Style(name, key, style) or layouts.Element(key)).width
	holder:ClearAllPoints()
	holder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", position.x + width / 2 - reference.x + defaultWidth / 2, position.y - reference.y)
	ns.Slab.PlaceConsumables()
end

local function Moved(key, values, merge)
	if key ~= KEY or merge == "setup" or not Config().attached then return end
	local position, moved = K.Layout.Get(KEY), false
	for field, value in pairs(values) do
		if ns.IsSecret(value) or position[field] ~= value then return end
		moved = moved or field == "anchor" or field == "x" or field == "y"
	end
	if moved then K.Options.Write("ActionBars", "consumables.attached", false) end
end

local function Build()
	if not holder then
		holder = CreateFrame("Frame", nil, K.Scale.Root())
		C.gate = ns.VisibilityGate(holder, "consumables")
		header = CreateFrame("Frame", nil, C.gate, "SecureHandlerStateTemplate")
		header:Hide()
		C.holder, C.header, C.buttons = holder, header, buttons
		hooksecurefunc(K.Layout, "Update", Moved)
		hooksecurefunc(K.Layout, "Set", function(key, field, value)
			if field == "anchor" or field == "x" or field == "y" then Moved(key, { [field] = value }) end
		end)
	end
	if #buttons > 0 or #selected == 0 and Config().hideEmpty ~= false then return end
	backing = CreateFrame("Frame", nil, header)
	backing:SetAllPoints(header)
	backing.chrome = K.Widgets.Chrome(backing, { shape = "tile", fill = "buttonFill", shadow = false })
	for i = 1, 12 do
		local b = K.Widgets.Slot(header, { template = "SecureActionButtonTemplate", silent = true, primary = true })
		ns.Socket.Decorate(b)
		b.kind = "consumable"
		b.macroText = K.Widgets.FontString(b.overlay, "OVERLAY")
		b:RegisterForClicks("AnyUp", "AnyDown")
		b:SetAttribute("type", "item")
		b:HookScript("OnEnter", function()
			C:SetHovered(true)
			ns.Button.ShowTooltip(b)
		end)
		b:HookScript("OnLeave", function() C:SetHovered(false); ns.Button.HideTooltip(b) end)
		buttons[i] = b
	end
end

local function Bind(b, target)
	local binding = target and "CLICK " .. target:GetName() .. ":LeftButton"
	if b.binding ~= binding then
		if ns.Keybind.active then ns.Keybind.Exit() end
		b.binding = binding
		Hint(b)
	end
	b.shortcut = target
	PaintKey(b)
end

local function ClearShortcuts()
	for _, b in ipairs(buttons) do
		if b.shortcut then b.shortcut:SetAttribute("item", nil) end
	end
end

local function Listen(on)
	if on == listening then return end
	listening = on
	for event, handler in pairs(INVENTORY_EVENTS) do
		if on then K.Events.Register(OWNER, event, C[handler]) else K.Events.Unregister(OWNER, event) end
	end
	if not on then
		dirty = true
		pendingRefresh = nil
		C.ForgetTravelUses()
	end
end

local function Stop()
	if not live then return end
	live = false
	K.Layout.SetLive(KEY, false)
	ClearShortcuts()
	for _, b in ipairs(buttons) do Bind(b, nil) end
	if RegisterStateDriver then RegisterStateDriver(header, "visibility", "hide") else header:Hide() end
	ns.Slab.PlaceConsumables()
end

local function LayHolder(cfg, style)
	local layouts = K.Setup.Layouts
	local rows, size, gap, perRow = layouts.ConsumableGrid(nil, style)
	local capacity = cfg.buttons or 12
	local columns, used = layouts.BarShape(capacity, perRow, rows, cfg.orientation)
	local width, height = ns.GridSize(columns, used, size, gap)
	holder:SetSize(width, height)
	K.Layout.Register(holder, KEY, layouts.Default(KEY), { label = K.L["Consumables bar"], module = "ActionBars", scalable = true, plate = true })
	K.Layout.SetLive(KEY, true)
	live = true
	C.Dock()
	return { size = size, gap = gap, capacity = capacity, columns = columns, used = used }
end

local function LayHeader(cfg, grid)
	local size, gap, columns, used = grid.size, grid.gap, grid.columns, grid.used
	local growth = cfg.growth
	local left, up = growth:find("LEFT") ~= nil, growth:find("UP") ~= nil
	local corner = (up and "BOTTOM" or "TOP") .. (left and "RIGHT" or "LEFT")
	local occupied = #selected == 0 and cfg.hideEmpty == false and grid.capacity or math.max(1, #selected)
	local liveColumns = cfg.orientation == "VERTICAL" and math.ceil(occupied / used) or math.min(columns, occupied)
	local liveRows = cfg.orientation == "VERTICAL" and math.min(used, occupied) or math.ceil(occupied / columns)
	header:ClearAllPoints()
	header:SetPoint(corner, holder, corner)
	header:SetSize(liveColumns * (size + gap) - gap, liveRows * (size + gap) - gap)
	grid.left, grid.up, grid.corner, grid.occupied = left, up, corner, occupied
end

local function Dress(b, cfg, size, style)
	b:EnableMouse(cfg.clickThrough ~= true)
	b.opts.size = size
	b.opts.hideNumbers = cfg.cooldown == false
	b.opts.procTransitions, b.opts.inputContinuity = ns.Config("procTransitions"), ns.Config("inputContinuity")
	ns.StyleTextsFor(b, "consumables")
	b:Restyle()
	b:SetAccent(ns.AccentRGB())
	K.Widgets.MedallionsIcon(b, style == "medallions")
end

local function Seat(b, i, cfg, grid)
	local size, gap, columns, used, corner = grid.size, grid.gap, grid.columns, grid.used, grid.corner
	local col, row
	local position = cfg.reverse and grid.occupied + 1 - i or i
	if cfg.orientation == "VERTICAL" then row, col = (position - 1) % used, math.floor((position - 1) / used)
	else col, row = (position - 1) % columns, math.floor((position - 1) / columns) end
	b:ClearAllPoints()
	b:SetPoint(corner, header, corner, (grid.left and -1 or 1) * col * (size + gap), (grid.up and 1 or -1) * row * (size + gap))
end

local function Shortcut(record)
	local target = targets[record.key]
	if not target then
		target = CreateFrame("Button", "KstyleUI_Use_" .. record.key:gsub(":", "_"), header, "SecureActionButtonTemplate")
		target:EnableMouse(false)
		target:RegisterForClicks("AnyUp", "AnyDown")
		target:SetAttribute("type", "item")
		targets[record.key] = target
	end
	target:SetAttribute("item", "item:" .. record.id)
	return target
end

local function Fill(b, i, cfg, capacity)
	local record = selected[i]
	b.itemID, b.hasAction = record and record.id, record ~= nil
	b:SetAttribute("item", record and "item:" .. record.id or nil)
	b:SetIcon(record and record.icon)
	Bind(b, record and Shortcut(record))
	if not record then b.count:SetText(""); b.hotkey:SetText(""); b:ClearCooldown(); b:SetUsable(false) end
	b:SetShown(i <= capacity and (record ~= nil or #selected == 0 and cfg.hideEmpty == false))
end

local function Visibility(cfg)
	local show = #selected > 0 or not cfg.hideEmpty
	local driver = not show and "hide" or cfg.combat and cfg.idle and "show" or cfg.combat and "[combat] show; hide" or cfg.idle and "[combat] hide; show" or "hide"
	if show and cfg.visibility and cfg.visibility:match("%S") then driver = cfg.visibility end
	if RegisterStateDriver then RegisterStateDriver(header, "visibility", driver) else header:SetShown(show) end
end

function C.Apply()
	local on = Wanted()
	Listen(on)
	if InCombatLockdown() then
		if not queued then queued = true; K.Combat.Queue(C.Apply) end
		return
	end
	queued = false
	if applying then return end
	if not on then Stop(); return end
	applying = true
	local cfg = Config()
	if dirty then selected, counts = C.Scan(cfg); dirty = false end
	C.selected, C.counts = selected, counts
	if not holder and #selected == 0 and cfg.hideEmpty then applying = false; return end
	Build()
	local style = K.HudStyle.Current()
	local grid = LayHolder(cfg, style)
	if #buttons == 0 then applying = false; return end
	LayHeader(cfg, grid)
	ClearShortcuts()
	for i, b in ipairs(buttons) do
		Dress(b, cfg, grid.size, style)
		Seat(b, i, cfg, grid)
		Fill(b, i, cfg, grid.capacity)
	end
	backing:SetAlpha(ns.BackdropAlpha())
	backing:SetShown(cfg.backing == true)
	Visibility(cfg)
	C:RefreshFade()
	C.Counts()
	C.Update()
	ns.Slab.PlaceConsumables()
	applying = false
end

function C.Tint()
	if backing then backing:SetAlpha(ns.BackdropAlpha()) end
end

function C.Refresh()
	if not ns.running then return end
	dirty = true
	local cfg = Config()
	if not cfg.enabled or not InCombatLockdown() then C.Apply(); return end
	local _, found = C.Scan(cfg)
	counts = found
	C.counts = counts
	C.Counts()
	C.Update()
	C.Apply()
end

local function QueueRefresh()
	if pendingRefresh then return end
	local function Run()
		if pendingRefresh ~= Run then return end
		pendingRefresh = nil
		C.Refresh()
	end
	pendingRefresh = Run
	C_Timer.After(0, Run)
end

function C.ItemInfoReceived(_, id)
	if C.ItemInfoMatters(id) then QueueRefresh() end
end

function C.SpellsChanged()
	C.ForgetTravelUses()
	C.Refresh()
end

function C.Enable()
	dirty = true
	K.Callbacks.Register("ModuleChanged", OWNER, function(_, name) if name == "UnitFrames" then C.Apply() end end)
	K.Callbacks.Register("SettingChanged", OWNER, function(_, module) if module == "ActionBars" then C.Refresh() end end)
	K.Callbacks.Register("ProfileChanged", OWNER, C.Refresh)
	for _, event in ipairs({ "HudStyleChanged", "ScaleChanged", "ThemeChanged" }) do K.Callbacks.Register(event, OWNER, C.Apply) end
	K.Callbacks.Register("LayoutChanged", OWNER, function(_, key)
		if key == "unitframes.player" or key == "actionbars.bar1" or key == KEY then K.Combat.Queue(C.Dock) end
	end)
	C.Apply()
end

function C.Disable()
	Listen(false)
	K.Events.UnregisterAll(OWNER)
	K.Callbacks.UnregisterAll(OWNER)
	K.Combat.Queue(C.Apply)
end
