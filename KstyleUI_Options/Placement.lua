-- Placement.lua: the Elements and Panels pages: each Layout element's placement rows and reset, and the Panels list of Show switches.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Model = ns.Model
local format, floor = string.format, math.floor
local Pages = ns.Pages
local Append, ModuleNames, ModuleRank = Pages.Append, Pages.ModuleNames, Pages.ModuleRank

local ANCHORS = {
	{ value = "TOPLEFT", label = L["Top left"] },
	{ value = "TOP", label = L["Top"] },
	{ value = "TOPRIGHT", label = L["Top right"] },
	{ value = "LEFT", label = L["Left"] },
	{ value = "CENTER", label = L["Centre"] },
	{ value = "RIGHT", label = L["Right"] },
	{ value = "BOTTOMLEFT", label = L["Bottom left"] },
	{ value = "BOTTOM", label = L["Bottom"] },
	{ value = "BOTTOMRIGHT", label = L["Bottom right"] },
}
local SHOWN = {
	{ value = "always", label = L["Always"] },
	{ value = "combat", label = L["In combat only"] },
	{ value = "noCombat", label = L["Out of combat only"] },
	{ value = "party", label = L["In a party only"] },
	{ value = "raid", label = L["In a raid only"] },
	{ value = "solo", label = L["When solo only"] },
	{ value = "noParty", label = L["Not in a party"] },
	{ value = "noRaid", label = L["Not in a raid"] },
	{ value = "noSolo", label = L["In a group only"] },
	{ value = "target", label = L["With a target"] },
	{ value = "combatTarget", label = L["In combat or with a target"] },
	{ value = "mounted", label = L["When mounted only"] },
	{ value = "noMounted", label = L["Not while mounted"] },
	{ value = "mouseover", label = L["On mouseover"] },
	{ value = "never", label = L["Never"] },
}
local STRATA = {
	{ value = "BACKGROUND", label = L["Background"] },
	{ value = "LOW", label = L["Low"] },
	{ value = "MEDIUM", label = L["Medium"] },
	{ value = "HIGH", label = L["High"] },
}
Pages.ANCHORS, Pages.SHOWN, Pages.STRATA = ANCHORS, SHOWN, STRATA

local ELEMENT_FIELDS = { "anchor", "x", "y", "width", "height", "scale", "shown", "alphaCombat", "alphaIdle", "strata" }
local FALLBACK = { anchor = "CENTER", x = 0, y = 0, scale = 1, shown = "always", alphaCombat = 1, alphaIdle = 1, strata = "MEDIUM" }
local SCALE_MIN, SCALE_MAX, SCALE_STEP = 0.5, 2, 0.05
local ALPHA_STEP = 0.05
local OWN_MIN_ALPHA = 0.25
local SIZE_MIN = 8
local ROOT_WIDTH, ROOT_HEIGHT = 1920, 1080

local function Whole(value)
	return tostring(floor(value + 0.5))
end

local function LayoutFn(name)
	local layout = K.Layout
	if type(layout) == "table" and type(layout[name]) == "function" then
		return layout[name]
	end
	return nil
end

function Pages.HasLayout()
	return LayoutFn("Elements") ~= nil and LayoutFn("Get") ~= nil and LayoutFn("Set") ~= nil
end

function Pages.Elements(all)
	local elements = LayoutFn("Elements")
	if not elements then
		return {}
	end
	local ok, list = K.Call(elements)
	local out = {}
	if ok and type(list) == "table" then
		for _, element in ipairs(list) do
			if type(element) == "table" and type(element.key) == "string" and (all or element.live ~= false) then
				out[#out + 1] = element
			end
		end
	end
	return out
end

local function ElementSettings(key)
	local get = LayoutFn("Get")
	if not get then
		return nil
	end
	local ok, settings = pcall(get, key)
	if ok and type(settings) == "table" then
		return settings
	end
	return nil
end

function Pages.ResetElement(key)
	local reset = LayoutFn("Reset")
	if reset then
		K.Call(reset, key)
		return
	end
	local set = LayoutFn("Set")
	if not set then
		return
	end
	Model.Log("Layout.Reset is missing; clearing each field of " .. key .. " with Layout.Set")
	for _, field in ipairs(ELEMENT_FIELDS) do
		K.Call(set, key, field, nil)
	end
end

local function Choices(name, fallback)
	local layout = K.Layout
	local list = type(layout) == "table" and layout[name]
	if type(list) == "table" and #list > 0 then
		return list
	end
	return fallback
end

local function Limit(name, fallback)
	local layout = K.Layout
	local value = type(layout) == "table" and layout[name]
	if type(value) == "number" then
		return value
	end
	return fallback
end

local function RootSize()
	local width, height
	local rootSize = LayoutFn("RootSize")
	if rootSize then
		local ok, w, h = pcall(rootSize)
		if ok then
			width, height = w, h
		end
	end
	if type(width) ~= "number" or type(height) ~= "number" then
		local root = K.Scale.Root()
		width, height = root:GetWidth(), root:GetHeight()
	end
	if type(width) ~= "number" or width <= 0 then
		width = ROOT_WIDTH
	end
	if type(height) ~= "number" or height <= 0 then
		height = ROOT_HEIGHT
	end
	return floor(width + 0.5), floor(height + 0.5)
end

function Pages.ElementItems(element, page, level)
	local key = element.key
	local opts = type(element.opts) == "table" and element.opts or {}
	local own = key == Pages.WINDOW_KEY
	local window = own or opts.window == true
	local allowed
	if type(opts.fields) == "table" then
		allowed = {}
		for _, field in ipairs(opts.fields) do
			allowed[field] = true
		end
	end
	local function has(field)
		return allowed == nil or allowed[field] == true
	end
	local items = {}
	local function add(item)
		item.page = page
		item.element = key
		item.defer = own or nil
		items[#items + 1] = item
		return item
	end
	local function get(field, fallback)
		return function()
			local settings = ElementSettings(key)
			local value = settings and settings[field]
			if value == nil then
				return fallback
			end
			return value
		end
	end
	local function set(field)
		return function(value)
			local fn = LayoutFn("Set")
			if fn then
				K.Call(fn, key, field, value)
			end
		end
	end
	local width, height = RootSize()
	local minAlpha = window and OWN_MIN_ALPHA or 0
	local function link(field)
		return function()
			local settings = ElementSettings(key)
			return settings and settings.link and settings.link[field]
		end, function(value)
			local settings = ElementSettings(key)
			local changed = Model.Copy(settings and settings.link or {})
			changed[field] = value ~= "" and value ~= 0 and value or nil
			set("link")(next(changed) and changed or nil)
		end
	end
	local function others(first)
		return function()
			local choices = { { value = "", label = first } }
			for _, target in ipairs(Pages.Elements()) do
				if target.key ~= key then choices[#choices + 1] = { value = target.key, label = target.label or target.key } end
			end
			return choices
		end
	end
	local function linkRow(item, field, fallback)
		local read, put = link(field)
		item.get, item.set = function() return read() or fallback end, put
		return add(item)
	end
	local function pointed()
		return link("point")() ~= nil
	end
	add({ kind = "header", level = level, label = element.label or opts.label or key })
	if not window and has("shown") then
		add({
			kind = "dropdown", label = L["Shown"], help = L["When the element shows."], options = Choices("SHOWN_OPTIONS", SHOWN),
			get = get("shown", FALLBACK.shown), set = set("shown"),
		})
	end
	if has("attachTo") then
		add({ kind = "dropdown", label = L["Attach to"], help = L["Follows another element. An unavailable element uses your saved place."],
			options = function()
				local choices = { { value = "", label = L["Not attached"] } }
				local can = LayoutFn("CanAttach")
				for _, target in ipairs(Pages.Elements()) do
					if target.key ~= key and (not can or can(key, target.key)) then
						choices[#choices + 1] = { value = target.key, label = target.label or target.key }
					end
				end
				return choices
			end, get = get("attachTo", ""), set = set("attachTo"),
		})
		add({ kind = "dropdown", label = L["Side"], advanced = true, help = L["Which side of the other element this one sits on."],
			options = LayoutFn("SideOptions"), get = get("side", "above"), set = set("side"), disableWhen = pointed })
		add({ kind = "slider", label = L["Offset"], advanced = true, help = L["The gap from the attached element, in interface units."],
			min = -height, max = height, step = 1, format = Whole, get = get("offset", 0), set = set("offset"), disableWhen = pointed })
		local points = { { value = "", label = L["Use Side"] } }
		for _, anchor in ipairs(Choices("ANCHOR_OPTIONS", ANCHORS)) do points[#points + 1] = anchor end
		linkRow({ kind = "dropdown", label = L["Point on this element"], advanced = true, options = points,
			help = L["Joins this point to a point on the other element instead of using Side."] }, "point", "")
		linkRow({ kind = "dropdown", label = L["Point on the other element"], advanced = true, options = Choices("ANCHOR_OPTIONS", ANCHORS),
			help = L["The point on the attached element that this element joins."], disableWhen = function() return not pointed() end }, "target", "CENTER")
		linkRow({ kind = "slider", label = L["Attached X offset"], advanced = true, min = -width, max = width, step = 1, format = Whole,
			help = L["Moves an attached element left or right of where it joins."] }, "x", 0)
		linkRow({ kind = "slider", label = L["Attached Y offset"], advanced = true, min = -height, max = height, step = 1, format = Whole,
			help = L["Moves an attached element down or up from where it joins."] }, "y", 0)
		if opts.resizable then
			add({ kind = "toggle", label = L["Match width"], advanced = true, help = L["Uses the other element's width within this element's size limits."],
				get = get("matchWidth", false), set = set("matchWidth") })
			add({ kind = "toggle", label = L["Match height"], advanced = true, help = L["Uses the other element's height within this element's size limits."],
				get = get("matchHeight", false), set = set("matchHeight") })
			add({ kind = "slider", label = L["Extra width"], advanced = true, min = -width, max = width, step = 1,
				help = L["Adds interface units to the matched width; zero matches exactly."],
				get = get("extraWidth", 0), set = set("extraWidth"), disableWhen = function() return not get("matchWidth", false)() end })
			add({ kind = "slider", label = L["Extra height"], advanced = true, min = -height, max = height, step = 1,
				help = L["Adds interface units to the matched height; zero matches exactly."],
				get = get("extraHeight", 0), set = set("extraHeight"), disableWhen = function() return not get("matchHeight", false)() end })
			linkRow({ kind = "dropdown", label = L["Match width of"], advanced = true, options = others(L["The attached element"]),
				help = L["Takes the width from this element, attached or not."], disableWhen = function() return not get("matchWidth", false)() end }, "width", "")
			linkRow({ kind = "dropdown", label = L["Match height of"], advanced = true, options = others(L["The attached element"]),
				help = L["Takes the height from this element, attached or not."], disableWhen = function() return not get("matchHeight", false)() end }, "height", "")
		end
	end
	if has("anchor") then
		add({
			kind = "dropdown", label = L["Anchor"], advanced = true, help = L["The point of the screen the element is placed from."], options = Choices("ANCHOR_OPTIONS", ANCHORS),
			get = get("anchor", FALLBACK.anchor), set = set("anchor"),
		})
	end
	if has("x") and not window then
		local snaps = others(L["Follow Snap while dragging"])
		linkRow({ kind = "dropdown", label = L["Snap"], advanced = true, help = L["Snap this element to everything, nothing or one element while dragging."],
			options = function()
				local choices = snaps()
				table.insert(choices, 2, { value = "none", label = L["Never"] })
				table.insert(choices, 3, { value = "all", label = L["Always"] })
				for i = 4, #choices do choices[i].label = format(L["Only to %s"], choices[i].label) end
				return choices
			end }, "snap", "")
	end
	if has("x") then
		add({
			kind = "slider", label = L["X offset"], advanced = true, help = L["Moves the element left or right from its anchor."],
			min = -width, max = width, step = 1, format = Whole, get = get("x", FALLBACK.x), set = set("x"),
		})
	end
	if has("y") then
		add({
			kind = "slider", label = L["Y offset"], advanced = true, help = L["Moves the element down or up from its anchor."],
			min = -height, max = height, step = 1, format = Whole, get = get("y", FALLBACK.y), set = set("y"),
		})
	end
	if opts.resizable then
		local minW, maxW = opts.minWidth or SIZE_MIN, opts.maxWidth or width
		local minH, maxH = opts.minHeight or SIZE_MIN, opts.maxHeight or height
		if minW < maxW and has("width") then
			add({
				kind = "slider", label = L["Width"], help = own and L["Settings window width in interface units; release the slider to apply."] or L["The element's width in interface units."],
				min = minW, max = maxW, step = 1, format = Whole, get = get("width", minW), set = set("width"),
			})
		end
		if minH < maxH and has("height") then
			add({
				kind = "slider", label = L["Height"], help = own and L["Settings window height in interface units; release the slider to apply."] or L["The element's height in interface units."],
				min = minH, max = maxH, step = 1, format = Whole, get = get("height", minH), set = set("height"),
			})
		end
	end
	if opts.scalable and has("scale") then
		add({
			kind = "slider", label = L["Scale"], help = own and L["Scales the entire settings window, including its text; release to apply."] or L["Makes the element larger or smaller."],
			min = Limit("SCALE_MIN", SCALE_MIN), max = Limit("SCALE_MAX", SCALE_MAX), step = Limit("SCALE_STEP", SCALE_STEP),
			percent = true, get = get("scale", FALLBACK.scale), set = set("scale"),
		})
	end
	if has("alphaCombat") then
		add({
			kind = "slider", label = L["Opacity in combat"], help = own and L["Settings window opacity during combat, with a 25 percent minimum."] or L["How solid the element is while you fight."],
			min = minAlpha, max = 1, step = ALPHA_STEP, percent = true, get = get("alphaCombat", FALLBACK.alphaCombat), set = set("alphaCombat"),
		})
	end
	if has("alphaIdle") then
		add({
			kind = "slider", label = L["Opacity out of combat"], help = own and L["Settings window opacity outside combat, with a 25 percent minimum."] or L["How solid the element is the rest of the time."],
			min = minAlpha, max = 1, step = ALPHA_STEP, percent = true, get = get("alphaIdle", FALLBACK.alphaIdle), set = set("alphaIdle"),
		})
	end
	if has("strata") then
		add({
			kind = "dropdown", label = L["Strata"], advanced = true, help = L["Which layer the element draws in, from back to front."], options = Choices("STRATA_OPTIONS", STRATA),
			get = get("strata", FALLBACK.strata), set = set("strata"),
		})
	end
	add({
		kind = "button", label = own and L["Reset window size and opacity"] or L["Reset this element"], help = own and L["Restores the settings window size, scale and opacity while keeping its position."] or L["Puts the element back where its module placed it."],
		buttons = {
			{
				label = L["Reset"],
				onClick = function()
					if own then
						for _, field in ipairs({ "width", "height", "scale", "alphaCombat", "alphaIdle" }) do set(field)(nil) end
					else Pages.ResetElement(key) end
				end,
			},
		},
	})
	return items
end

function Pages.FinePlacementSwitch(page)
	return { kind = "toggle", page = page, finePlacement = true, label = L["Show fine placement"],
		help = L["Shows anchor, offsets, strata, snap and attachment points for every element."],
		get = Model.FinePlacement, set = function(value) K.Store.Account().optionsFinePlacement = value or nil; ns.Changed() end }
end

function Pages.WithFinePlacement(items)
	for i, item in ipairs(items) do
		if item.finePlacement then
			return items
		elseif item.advanced then
			table.insert(items, i, Pages.FinePlacementSwitch(nil))
			return items
		end
	end
	return items
end

local function ElementsOf(module, all)
	local out = {}
	for _, element in ipairs(Pages.Elements(all)) do
		if module == nil or element.module == module then
			out[#out + 1] = element
		end
	end
	return out
end

function Pages.ElementSection(items, module, page)
	local elements = ElementsOf(module)
	if #elements == 0 then
		return
	end
	items[#items + 1] = { kind = "header", level = 1, label = L["Positions and sizes"], page = page }
	items[#items + 1] = Pages.FinePlacementSwitch(page)
	for _, element in ipairs(elements) do
		for _, item in ipairs(Pages.ElementItems(element, page, 2)) do
			if module == "ActionBars" then
				local key = element.key == "consumables.bar" and "consumables" or element.key:match("^actionbars%.(.+)$")
				if key then item.showWhen = function()
					local settings = K.Store.Module(module)
					return settings.editBar == key and settings[key] and settings[key].enabled
				end end
			end
			items[#items + 1] = item
		end
	end
end

local function NoLayoutNote(items, page)
	if not Pages.HasLayout() then
		items[#items + 1] = { kind = "note", label = L["Layout Mode is not available yet, so elements cannot be placed here."], page = page }
	end
end

function Pages.ElementsItems()
	local items = {}
	local schema = K.Options.Get(Pages.ELEMENTS_SECTION)
	if schema then
		Append(items, Model.SchemaItems(Pages.ELEMENTS_SECTION, schema, "Elements"))
	end
	local rest = Model.SchemaItems("Rest", K.Options.Get("Rest"), "Elements")
	for _, item in ipairs(rest) do
		item.percent = item.kind == "slider"
	end
	Append(items, rest)
	Append(items, Model.SchemaItems("LayoutControls", K.Options.Get("LayoutControls"), "Elements"))
	items[#items + 1] = { kind = "toggle", page = "Elements", label = L["Double-click movers for settings"],
		help = L["Opens element settings on double-click. Action bars keep their own shortcut setting."],
		get = function() return K.Store.Account().moverOptions ~= false end,
		set = function(value) K.Store.Account().moverOptions = value; ns.Changed() end }
	items[#items + 1] = { kind = "toggle", page = "Elements", label = L["Light the grid around the pointer"],
		help = L["While you drag, grid lines near the pointer brighten. Off keeps the grid even."],
		get = function() return K.Store.Account().layoutGridLight == true end,
		set = function(value) K.Store.Account().layoutGridLight = value or nil; ns.Changed() end }
	items[#items + 1] = { kind = "toggle", page = "Elements", label = L["Fade the toolbar until pointed at"],
		help = L["The Layout Mode toolbar rests at 25 percent until pointed at; hold Shift to hide it."],
		get = function() return K.Store.Account().layoutToolbarHover == true end,
		set = function(value) K.Store.Account().layoutToolbarHover = value; ns.Changed() end }
	items[#items + 1] = Pages.FinePlacementSwitch("Elements")
	NoLayoutNote(items, "Elements")
	local byModule, order = {}, {}
	for _, element in ipairs(Pages.Elements()) do
		local module = element.module or "Other"
		if not byModule[module] then
			byModule[module] = {}
			order[#order + 1] = module
		end
		local list = byModule[module]
		list[#list + 1] = element
	end
	for _, module in ipairs(order) do
		items[#items + 1] = { kind = "header", level = 1, label = Pages.ModuleLabel(module), page = "Elements" }
		for _, element in ipairs(byModule[module]) do
			Append(items, Pages.ElementItems(element, "Elements", 2))
		end
	end
	if #order == 0 and Pages.HasLayout() then
		items[#items + 1] = { kind = "note", label = L["No element has registered with Layout Mode yet."], page = "Elements" }
	end
	return items
end

function Pages.ResetElements(module)
	local all = LayoutFn("ResetAll")
	if module == nil then K.Store.Account().layoutToolbarHover, K.Store.Account().layoutGridLight = nil, nil end
	if module == nil and all then
		K.Call(all)
		return
	end
	for _, element in ipairs(ElementsOf(module, true)) do
		Pages.ResetElement(element.key)
	end
end

local hiddenRules = {}
local NO_PANELS = { QoL = true }

local function ModuleOn(module)
	if module == nil or K.Features.modules[module] == nil then
		return true
	end
	return K.Modules.IsRunning(module) == true
end

local function HasShownRow(element)
	local opts = type(element.opts) == "table" and element.opts or {}
	if element.key == Pages.WINDOW_KEY or opts.window == true then
		return false
	end
	if type(opts.fields) ~= "table" then
		return true
	end
	for _, field in ipairs(opts.fields) do
		if field == "shown" then
			return true
		end
	end
	return false
end

function Pages.PanelGroups()
	local groups, byModule = {}, {}
	for _, element in ipairs(Pages.Elements(true)) do
		local module = element.module or "Other"
		local on = ModuleOn(element.module)
		if HasShownRow(element) and (element.live or not on) then
			local group = byModule[module]
			if not group then
				group = { module = module, rank = ModuleRank(module), at = #groups + 1, on = on, elements = {} }
				byModule[module] = group
				groups[#groups + 1] = group
			end
			group.elements[#group.elements + 1] = element
		end
	end
	table.sort(groups, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.at < b.at
	end)
	return groups, byModule
end

function Pages.PanelShown(key)
	local settings = ElementSettings(key)
	local rule = settings and settings.shown
	if type(rule) ~= "string" then
		return FALLBACK.shown
	end
	return rule
end

function Pages.ShowPanel(key, on)
	local set = LayoutFn("Set")
	if not set then
		return false
	end
	local rule = Pages.PanelShown(key)
	if on then
		if rule ~= "never" then
			return true
		end
		local ok, done = K.Call(set, key, "shown", hiddenRules[key] or FALLBACK.shown)
		if ok and done then
			hiddenRules[key] = nil
		end
		return ok and done
	end
	if rule == "never" then
		return true
	end
	local ok, done = K.Call(set, key, "shown", "never")
	if ok and done then
		hiddenRules[key] = rule
	end
	return ok and done
end

local function RuleLabel(rule)
	for _, option in ipairs(Choices("SHOWN_OPTIONS", SHOWN)) do
		if option.value == rule then
			return option.label
		end
	end
	return tostring(rule)
end

local function PanelHelp(element, on, moduleLabel)
	if not on then
		return format(L["Turn on Enable %s to use it."], moduleLabel)
	end
	local rule = Pages.PanelShown(element.key)
	if rule == "never" then
		local earlier = hiddenRules[element.key]
		if earlier and earlier ~= FALLBACK.shown then
			return format(L["Hidden. On brings back %s."], RuleLabel(earlier))
		end
		return L["Hidden."]
	end
	if rule ~= FALLBACK.shown then
		return format(L["Shown: %s."], RuleLabel(rule))
	end
	return nil
end

function Pages.HiddenPanels()
	local keys = {}
	for _, group in ipairs((Pages.PanelGroups())) do
		if group.on then
			for _, element in ipairs(group.elements) do
				if Pages.PanelShown(element.key) == "never" then
					keys[#keys + 1] = element.key
				end
			end
		end
	end
	return keys
end

function Pages.PanelsItems()
	local items = {}
	items[#items + 1] = { kind = "note", page = "Panels", label = L["Show only the panels you want. A panel attached to one you hide goes back to its own saved place."] }
	NoLayoutNote(items, "Panels")
	local groups, byModule = Pages.PanelGroups()
	for _, group in ipairs(groups) do
		local moduleLabel = Pages.ModuleLabel(group.module)
		items[#items + 1] = { kind = "header", level = 1, label = moduleLabel, page = "Panels" }
		for _, element in ipairs(group.elements) do
			local key, on = element.key, group.on
			items[#items + 1] = {
				kind = "panel", page = "Panels", element = key, label = element.label or key,
				help = PanelHelp(element, on, moduleLabel), disabled = not on or nil,
				get = function() return Pages.PanelShown(key) ~= "never" end,
				set = function(value) Pages.ShowPanel(key, value) end,
				move = function() ns.Window.EnterLayout(key) end,
			}
		end
	end
	local off = {}
	for _, module in ipairs(ModuleNames()) do
		if not byModule[module] and not NO_PANELS[module] and K.Features.modules[module] ~= nil and not ModuleOn(module) then
			off[#off + 1] = module
		end
	end
	if #off > 0 then
		items[#items + 1] = { kind = "header", level = 1, label = L["Modules that are off"], page = "Panels" }
		for _, module in ipairs(off) do
			local label = Pages.ModuleLabel(module)
			items[#items + 1] = {
				kind = "button", page = "Panels", label = label, help = format(L["Turn on Enable %s to list its panels here."], label),
				buttons = { { label = L["Open"], onClick = function()
					ns.Window.Jump({ page = module, module = module, key = "enabled" })
				end } },
			}
		end
	end
	if #groups > 0 then
		items[#items + 1] = {
			kind = "button", page = "Panels", label = L["Show all"], help = L["Turns every hidden panel back on."],
			disableWhen = function() return #Pages.HiddenPanels() == 0 end,
			buttons = { { label = L["Show all"], onClick = function()
				for _, key in ipairs(Pages.HiddenPanels()) do
					Pages.ShowPanel(key, true)
				end
			end } },
		}
	elseif Pages.HasLayout() and #off == 0 then
		items[#items + 1] = { kind = "note", label = L["No element has registered with Layout Mode yet."], page = "Panels" }
	end
	return items
end
