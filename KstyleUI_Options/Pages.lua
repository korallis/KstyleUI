-- Pages.lua: the settings window's page list and its General, module, Tasks and About pages, and the helpers the Elements, Panels and Profiles pages share.
local _, ns = ...

local K = KstyleUI
local L = K.L
local Model = ns.Model
local format, lower = string.format, string.lower

local Pages = {}
ns.Pages = Pages

Pages.WINDOW_KEY = "Options.Window"
Pages.GENERAL_SECTIONS = { "HudStyle", "Appearance", "Medallions", "Widgets", "ColorVision", "Integrations", "Setup", "OptionControls", "OptionsPresentation" }
Pages.ELEMENTS_SECTION = "Layout"
local APPLY_ON_RELEASE = { ["Appearance.uiScale"] = true }
local PERCENT = { ["Appearance.uiScale"] = true }
local HIDDEN_MODULES = { Options = true, ProfileTools = true, LayoutControls = true, Rest = true }
local MODULE_ORDER = {
	"UnitFrames", "GroupFrames", "ActionBars", "Crest", "Cooldowns", "Auras", "Nameplates", "CombatText",
	"Minimap", "Chat", "Bags", "Tooltips", "DataBars", "Meters", "Skins", "QoL",
}
local MODULE_LABELS = {
	Options = L["Settings"],
	Integrations = L["Existing addons"],
	UnitFrames = L["Unit Frames"],
	GroupFrames = L["Party and Raid"],
	ActionBars = L["Action Bars"],
	Crest = L["Crest"],
	Cooldowns = L["Cooldowns"],
	Auras = L["Auras"],
	Nameplates = L["Nameplates"],
	CombatText = L["Combat Text"],
	Minimap = L["Minimap"],
	Chat = L["Chat"],
	Bags = L["Bags"],
	Tooltips = L["Tooltips"],
	DataBars = L["Data Bars"],
	Meters = L["Meters"],
	Skins = L["Window Skins"],
	QoL = L["Quality of Life"],
	Appearance = L["Appearance"],
	HudStyle = L["HUD style"],
	Readability = L["Readability"],
	Widgets = L["Widgets"],
	Layout = L["Layout"],
}

function Pages.ModuleLabel(name)
	local label = MODULE_LABELS[name]
	if label then
		return label
	end
	return (tostring(name):gsub("(%l)(%u)", "%1 %2"))
end

local function IsGeneral(name)
	for _, section in ipairs(Pages.GENERAL_SECTIONS) do
		if section == name then
			return true
		end
	end
	return false
end

local function Append(items, more)
	for _, item in ipairs(more) do
		items[#items + 1] = item
	end
end

local NONE = ""

local function OtherProfiles(placeholder)
	return function()
		local out = { { value = NONE, label = placeholder } }
		local active = K.Store.ProfileName()
		for _, name in ipairs(K.Store.ListProfiles()) do
			if name ~= active then
				out[#out + 1] = { value = name, label = name }
			end
		end
		return out
	end
end

local function GeneralItems()
	local items = {}
	for _, section in ipairs(Pages.GENERAL_SECTIONS) do
		local schema = K.Options.Get(section)
		if schema then
			Append(items, Model.SchemaItems(section, schema, "General"))
		end
	end
	local looks = K.Setup.Looks
	for i, item in ipairs(items) do
		if item.module == "Widgets" and item.key == "ornaments" and K.Store.Module("OptionsPresentation").samples then
			item.kind = "ornaments"
		end
		local id = item.module and item.key and item.module .. "." .. item.key
		if id and APPLY_ON_RELEASE[id] then
			item.defer = true
		end
		if id and PERCENT[id] then
			item.percent = true
		end
		if item.module == "HudStyle" and item.key == "style" and K.Store.Module("Setup").looks then
			table.insert(items, i + 1, { kind = "segmented", page = "General", label = L["Look"], options = looks.Current() and looks.STATUS or looks.CUSTOM,
				help = L["Sets trim, panels, motion and text together. Forged is the look KstyleUI ships with."],
				get = function() return looks.Current() or "Custom" end, set = looks.Apply })
		end
		if item.module == "HudStyle" and item.key == "style" and looks.ControlsShown() then
			table.insert(items, i + (K.Store.Module("Setup").looks and 2 or 1), { kind = "segmented", page = "General", label = L["Controls"], stacked = true, options = looks.Controls() and looks.CONTROLS_STATUS or looks.CONTROLS_CUSTOM,
				help = L["Sets bars 1 and 2 for a keyboard or a gamepad. Keyboard is how KstyleUI ships."],
				get = function() return looks.Controls() or "Custom" end, set = looks.ApplyControls })
		end
	end
	local function account(key, default, apply)
		return function()
			local value = K.Store.Account()[key]
			if value == nil then return default end
			return value
		end, function(value)
			K.Store.Account()[key] = value
			if apply == true then K.Appearance.ApplyGameText() elseif apply then apply() end
			ns.Changed()
		end
	end
	for i, item in ipairs(items) do
		if item.module == "Appearance" and item.key == "paletteDarken" then
			local function confirm(text, run)
				K.Widgets.Confirm({ title = L["Class and power colours"], text = text, acceptLabel = L["Apply"], onAccept = function() run(); ns.Changed() end })
			end
			table.insert(items, i + 1, { kind = "button", page = "General", label = L["Use these colours in every profile"],
				help = L["Copies these class and power colours to all your other profiles."], buttons = { { label = L["Apply"], onClick = function()
					confirm(L["Copy these class and power colours to every other profile?"], function() K.Appearance.CopyPalette(K.Store.ProfileName()) end)
				end } } })
			table.insert(items, i + 2, { kind = "dropdown", page = "General", label = L["Copy colours from"],
				help = L["Takes the class and power colours from another profile."], get = function() return NONE end,
				options = OtherProfiles(L["Choose a profile"]), set = function(name)
					if name == NONE then return end
					confirm(format(L["Copy the class and power colours from %s?"], name), function() K.Appearance.CopyPalette(name, K.Store.ProfileName()) end)
				end })
			break
		end
	end
	local function add(item, key, default, apply)
		item.kind, item.page = item.kind or "toggle", "General"
		if key then item.get, item.set = account(key, default, apply) end
		items[#items + 1] = item
	end
	add({ kind = "header", level = 1, label = L["Game text"] })
	add({ label = L["Use your font for game text"], help = L["Blizzard windows and quest text use your font; names in the world follow after relogging."] }, "gameFont", false, true)
	add({ kind = "slider", label = L["Game text size"], min = 0.8, max = 1.5, step = 0.05, percent = true, defer = true,
		help = L["Makes Blizzard's own text larger or smaller; 100 percent keeps the game's sizes."] }, "gameTextScale", 1, true)
	add({ label = L["Use your number font for combat text"], help = L["Damage and healing numbers in the world use your number font after relogging."] }, "combatFont", false, true)
	add({ label = L["Use your names font for names in the world"], help = L["Names over characters use the Names font after relogging; other game text keeps its font."] }, "nameFont", false, true)
	add({ kind = "slider", label = L["Combat text size"], min = 0.8, max = 1.5, step = 0.05, percent = true, defer = true,
		help = L["Makes the game's combat text beside your character larger or smaller."] }, "combatTextScale", 1, true)
	add({ kind = "header", level = 1, label = L["Window conveniences"] })
	add({ label = L["Search current page only"], help = L["Searches this page only. Off searches every settings page."] }, "optionsSearchPage", false)
	add({ label = L["List page sections in the rail"], help = L["Shows the open page's sections; right-click a page to fold them. Off lists pages only."] }, "optionsRailSections", true)
	add({ label = L["Remember search picks"], help = L["Settings you change from search results are listed first in later searches."] }, "optionsSearchMemory", false)
	add({ kind = "button", label = L["Clear search picks"], help = L["Forgets the settings remembered from your searches."],
		buttons = { { label = L["Clear"], onClick = function() K.Store.Account().optionsSearchPicks = nil; ns.Changed() end } } })
	add({ label = L["Double-click the header to fold"], help = L["Double-click the window's header to fold it to its header; again to open it."] }, "optionsFold", false)
	add({ label = L["Search takes you there"], help = L["Press Enter or click a result's name to open its page at that setting; words such as hp find health. Off restores the previous search."] }, "optionsSearchJump", true)
	add({ label = L["Previews on Elements and Profiles"], help = L["Shows where elements sit on screen and your profile's text. Off hides the preview there."] }, "optionsPreviewAll", true)
	add({ label = L["One motion style"], help = L["A page change shows the whole list at once, as windows and menus open. Off lets its rows rise in one after another."] }, "motionOneStyle", true)
	add({ kind = "header", level = 1, label = L["Game menu"] })
	add({ label = L["KstyleUI settings button"], help = L["Adds a button under the game menu that opens these settings."] }, "gameMenuOptions", false, function() K.OptionsEntry.GameMenu() end)
	add({ label = L["Layout Mode button"], help = L["Adds a button under the game menu that opens Layout Mode."] }, "gameMenuLayout", false, function() K.OptionsEntry.GameMenu() end)
	for _, element in ipairs(Pages.Elements(true)) do
		if element.key == Pages.WINDOW_KEY then
			element.label = L["Window size and opacity"]
			element.opts.fields = { "width", "height", "scale", "alphaCombat", "alphaIdle" }
			Append(items, Pages.ElementItems(element, "General", 1))
		end
	end
	items[#items + 1] = { kind = "header", level = 1, page = "General", label = L["Text preset"] }
	items[#items + 1] = {
		kind = "dropdown", page = "General", module = "Readability", key = "preset", label = L["Text preset"], help = L["Readable grows text and its rows; Standard restores the usual sizes."],
		options = { { value = "Standard", label = L["Standard"] }, { value = "Readable", label = L["Readable"] } },
		get = function() return K.Store.Module("Readability").preset end, set = K.Profiles.Readable,
	}
	if K.Store.Module("Integrations").notices then
		items[#items + 1] = { kind = "note", page = "General", label = L["BigWigs and DBM are not skinned; tested addon versions: none, pending a verified Forever API."] }
	end
	return items
end

local function ResetGeneral()
	local account = K.Store.Account()
	account.optionsSearchPage, account.optionsRailSections, account.gameFont, account.gameTextScale, account.combatFont = nil, nil, nil, nil, nil
	account.nameFont, account.combatTextScale, account.optionsSearchMemory, account.optionsFold = nil, nil, nil, nil
	account.gameMenuOptions, account.gameMenuLayout, account.optionsRailFolded = nil, nil, nil
	account.optionsSearchJump, account.optionsPreviewAll, account.motionOneStyle = nil, nil, nil
	K.Appearance.ApplyGameText()
	K.OptionsEntry.GameMenu()
	for _, section in ipairs(Pages.GENERAL_SECTIONS) do
		Model.ResetSchema(section, K.Options.Get(section))
	end
	K.Profiles.Readable("Standard")
end

local function HasKey(schema, key)
	for _, row in ipairs(schema or {}) do
		if row.key == key then
			return true
		end
	end
	return false
end

local function SharesTitle(schema, label)
	local first = type(schema) == "table" and schema[1]
	return type(first) == "table" and first.type == "header" and (first.level or 1) == 1
		and first.showWhen == nil and first.disableWhen == nil
		and type(first.label) == "string" and lower(first.label) == lower(tostring(label))
end

local function ModuleItems(page)
	local module = page.module
	local items = {}
	local schema = K.Options.Get(module)
	local defaults = K.Store.Defaults(module)
	local titled = false
	if K.Features.modules[module] ~= nil and defaults and not HasKey(schema, "enabled") then
		local label = Pages.ModuleLabel(module)
		titled = SharesTitle(schema, label)
		items[#items + 1] = { kind = "header", level = 1, label = label, page = page.id }
		items[#items + 1] = {
			kind = "toggle", label = format(L["Enable %s"], label), help = L["Turns this module on or off."],
			page = page.id, module = module, key = "enabled",
			get = function()
				return K.Modules.IsEnabled(module)
			end,
			set = function(value)
				K.Options.Write(module, "enabled", value)
			end,
		}
	end
	if schema then
		local rows = Model.SchemaItems(module, schema, page.id)
		if titled then
			table.remove(rows, 1)
		end
		for _, item in ipairs(rows) do
			if module == "ActionBars" and item.kind == "header" and item.label == L["Slab and cooldowns"] then Pages.ElementSection(items, module, page.id) end
			items[#items + 1] = item
		end
	end
	if module ~= "ActionBars" then Pages.ElementSection(items, module, page.id) end
	if module == "ActionBars" and K.Store.Module("ActionBars").bindingHints ~= false then
		table.insert(items, 2, { kind = "button", page = page.id, label = L["Bind keys"],
			help = L["Hover a button and press a key; Save keeps the bindings."],
			buttons = { { label = L["Bind keys"], onClick = K.Options.BindKeys } } })
	end
	return items
end

local function ResetModule(page)
	Model.ResetSchema(page.module, K.Options.Get(page.module))
	Pages.ResetElements(page.module)
end

local function SelectLater(handle)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			C_Timer.After(0, function()
				if handle:IsShown() and handle.editBox then
					handle.editBox:HighlightText()
				end
			end)
		end)
	end
end

local COMMANDS = {
	{ "/kstyle", L["open the settings"] },
	{ "/kstyle layout", L["enter or leave Layout Mode"] },
	{ "/kstyle setup", L["run the first-run setup again"] },
	{ "/kstyle test", L["run the smoke checks and write the devlog"] },
	{ "/kstyle profile", L["list and manage profiles"] },
}

local function Version()
	local version = K.VERSION
	if type(version) ~= "string" or version:find("^@") then
		return L["development build"]
	end
	return version
end

local cpuTicker
local function AboutShown()
	local win, state = ns.Window.Frame(), ns.Window.State()
	return win ~= nil and win:IsShown() and not state.folded and state.page == "About" and state.query == nil
end

function Pages.Cpu(metric)
	local api = type(C_AddOnProfiler) == "table" and C_AddOnProfiler or {}
	local enabled, on = pcall(api.IsEnabled)
	if not (enabled and on == true and type(api.GetAddOnMetric) == "function") then
		return L["The game's addon profiler is off, so there is no CPU readout."]
	end
	local total, names = 0, { KstyleUI = true, KstyleUI_Options = true }
	for _, name in ipairs(K.Modules.List()) do names["KstyleUI_" .. name] = true end
	for name in pairs(names) do
		local ok, value = pcall(api.GetAddOnMetric, name, metric)
		if ok and type(value) == "number" and not K.Widgets.IsSecret(value) then total = total + value end
	end
	if not cpuTicker and C_Timer and C_Timer.NewTicker then
		cpuTicker = C_Timer.NewTicker(1, function()
			if AboutShown() and K.Store.Account().optionsCpuMetric then return ns.Changed() end
			cpuTicker:Cancel()
			cpuTicker = nil
		end)
	end
	return format(L["KstyleUI: %.2f ms"], total)
end

local function AboutItems()
	local items = {}
	local function add(item)
		item.page = "About"
		items[#items + 1] = item
	end
	add({ kind = "header", level = 1, label = "KstyleUI" })
	add({ kind = "note", label = format(L["Version %s"], Version()) })
	add({ kind = "note", label = L["A complete interface for World of Warcraft: Forever, by korallis. All rights reserved."] })
	ns.StatusItems(add, SelectLater)
	add({ kind = "header", level = 1, label = L["Commands"] })
	for _, command in ipairs(COMMANDS) do
		add({ kind = "note", label = command[1] .. " - " .. command[2] })
	end
	add({ kind = "header", level = 1, label = L["Tools"] })
	add({
		kind = "button", label = L["Smoke checks"], help = L["Runs /kstyle test and writes the results to the devlog."],
		buttons = { {
			label = L["Run"],
			onClick = function()
				K.Call(K.DevTest.Run)
			end,
		} },
	})
	local setup = K.Setup
	add({
		kind = "button", label = L["First-run setup"], help = L["Opens the setup again to pick a layout and modules."],
		disabled = not (type(setup) == "table" and type(setup.Open) == "function"),
		buttons = { {
			label = L["Open"],
			onClick = function()
				local s = K.Setup
				if type(s) == "table" and type(s.Open) == "function" then
					K.Call(s.Open)
				end
			end,
		} },
	})
	local metrics = { { value = "", label = L["Off"] }, { value = 0, label = L["Session average"] }, { value = 1, label = L["Recent average"] },
		{ value = 2, label = L["Encounter average"] }, { value = 3, label = L["Last frame"] } }
	add({ kind = "dropdown", label = L["CPU readout"], help = L["Shows how long KstyleUI takes each frame, refreshed while this page is open."], options = metrics,
		get = function() return K.Store.Account().optionsCpuMetric or "" end,
		set = function(value) K.Store.Account().optionsCpuMetric = value ~= "" and value or nil; ns.Changed() end })
	local metric = K.Store.Account().optionsCpuMetric
	if metric and AboutShown() then add({ kind = "note", label = Pages.Cpu(metric) }) end
	add({
		kind = "button", label = L["What's new"], help = L["Shows the link to every version's release notes, ready to copy."],
		buttons = { { label = L["Show"], onClick = function()
			SelectLater(K.Widgets.Popup({ title = L["What's new"], text = L["Press Ctrl+C to copy this link, then open it in your browser."],
				editBox = { text = "https://github.com/korallis/KstyleUI/releases" }, buttons = { { label = L["Close"], primary = true } } }))
		end } },
	})
	for _, note in ipairs(ns.NOTES) do
		add({ kind = "header", level = 2, label = note[1] })
		for _, line in ipairs(note[2]) do add({ kind = "note", label = line }) end
	end
	add({ kind = "header", level = 1, label = L["Credits"] })
	add({ kind = "note", label = L["Fonts: Source Sans 3 and Inter, under the SIL Open Font Licence."] })
	return items
end

local function ModuleNames()
	local seen, names = {}, {}
	local function add(name)
		if not seen[name] and not HIDDEN_MODULES[name] and not IsGeneral(name) and name ~= Pages.ELEMENTS_SECTION then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	local registered = {}
	for _, name in ipairs(K.Options.List()) do
		registered[name] = true
	end
	for _, name in ipairs(K.Modules.List()) do
		registered[name] = true
	end
	for _, name in ipairs(MODULE_ORDER) do
		if registered[name] then
			add(name)
		end
	end
	local rest = {}
	for name in pairs(registered) do
		rest[#rest + 1] = name
	end
	table.sort(rest)
	for _, name in ipairs(rest) do
		add(name)
	end
	return names
end

local function GeneralPreview(section)
	local cfg = K.Store.Module("Integrations")
	if section == L["Existing addons"] and (cfg.timerLane or cfg.announcementLane) then return K.Setup.Integrations.Preview end
	return ns.Preview and ns.Preview.Sample
end

Pages.TASKS = {
	{ label = L["Change HUD"], help = L["Choose Medallions or Frames."], page = "General", module = "HudStyle", key = "style" },
	{ label = L["Choose role"], help = L["Open setup to choose a damage, tank or healer layout."], page = "About", labelTarget = L["First-run setup"] },
	{ label = L["Readable text"], help = L["Grow text and its rows with the Readable preset."], page = "General", module = "Readability", key = "preset" },
	{ label = L["Bind keys"], help = L["Open Action Bars to assign your keybinds."], page = "ActionBars", labelTarget = L["Bind keys"] },
	{ label = L["Healing clicks"], help = L["Find the click casting settings for party and raid frames."], page = "GroupFrames", module = "GroupFrames", key = "clickCast.hint" },
	{ label = L["Existing addons"], help = L["Choose how KstyleUI works with your other addons."], page = "General", module = "Integrations", key = "notices" },
}

local function TasksItems()
	local items = {}
	for _, task in ipairs(Pages.TASKS) do
		items[#items + 1] = { kind = "task", label = task.label, help = task.help, page = "Tasks", onClick = function() ns.Window.Jump(task) end }
	end
	return items
end

local function ModuleRank(module)
	for i, name in ipairs(MODULE_ORDER) do
		if name == module then
			return i
		end
	end
	return #MODULE_ORDER + 1
end

Pages.Append, Pages.NO_PROFILE, Pages.OtherProfiles, Pages.SelectLater = Append, NONE, OtherProfiles, SelectLater
Pages.ModuleNames, Pages.ModuleRank = ModuleNames, ModuleRank

function Pages.List()
	local pages = {
		{ id = "General", label = L["General"], Items = GeneralItems, reset = ResetGeneral, builtinPreview = GeneralPreview },
		{ id = "Panels", label = L["Panels"], Items = Pages.PanelsItems, builtinPreview = function() return K.Store.Account().optionsPreviewAll ~= false and Pages.HasLayout() and ns.Preview.Screen or nil end },
		{
			id = "Elements", label = L["Elements"], Items = Pages.ElementsItems, builtinPreview = function() return K.Store.Account().optionsPreviewAll ~= false and Pages.HasLayout() and ns.Preview.Screen or nil end,
			reset = function()
				Pages.ResetElements(nil)
				Model.ResetSchema("Rest", K.Options.Get("Rest"))
				K.Options.Write("Rest", "enabled", true)
			end,
		},
	}
	if K.Store.Module("OptionsPresentation").tasks then
		table.insert(pages, 1, { id = "Tasks", label = L["Tasks"], Items = TasksItems, builtinPreview = function() return ns.Preview.Sample end })
	end
	for _, module in ipairs(ModuleNames()) do
		pages[#pages + 1] = { id = module, module = module, label = Pages.ModuleLabel(module), Items = ModuleItems, reset = ResetModule }
	end
	pages[#pages + 1] = { id = "Profiles", label = L["Profiles"], Items = Pages.ProfileItems, builtinPreview = function() return K.Store.Account().optionsPreviewAll ~= false and ns.Preview.Sample or nil end }
	pages[#pages + 1] = { id = "About", label = L["About"], Items = AboutItems }
	return pages
end

function Pages.Find(pages, id)
	if type(id) ~= "string" then
		return nil
	end
	local wanted = id:lower()
	for _, page in ipairs(pages) do
		if page.id:lower() == wanted then
			return page
		end
	end
	for _, page in ipairs(pages) do
		for _, section in ipairs(Pages.GENERAL_SECTIONS) do
			if page.id == "General" and section:lower() == wanted then
				return page
			end
		end
	end
	return nil
end
