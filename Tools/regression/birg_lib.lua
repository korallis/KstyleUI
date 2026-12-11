-- birg_lib.lua: shared pieces of the Birg layout's whole-layout tests: protected frames that record blocked calls,
-- a snapshot of what a layout leaves behind, and the secret lint over the files the Birg work touches.
--
--   local Birg = dofile("Tools/regression/birg_lib.lua")
--
-- Birg.Protect(env)
--   Makes the environment record what the game would refuse in combat. suite_env.lua (and so hud_reach_lib.lua's
--   Reach.New) records nothing itself: its secure frames are plain. Protect marks every frame made from a Secure
--   template, and each of its parents up to UIParent, protected the way actionbars_env.lua does (AB.Protect), wraps
--   CreateFrame so frames made later are marked too, and wraps the protected global functions the environment has
--   (state drivers, bindings). A protected call made in combat, outside secure code (env._secure) and outside the
--   login window (env._login), is appended to env._blocked, as the game raises ADDON_ACTION_BLOCKED. Frames
--   group_env.lua already guards (the party and raid headers, which raise in combat) are left to it; its records
--   go to the same env._blocked. Call it once, after the boot and before the combat half of a test; a test proves
--   it works with one deliberate protected call in combat that must land in env._blocked.
--
-- Birg.Snapshot(K, edit, leave) -> text
--   What a layout leaves behind, as lines to compare with ==: every profile value that differs from its section's
--   default (the Bundle section aside, whose marks are the bundle's own record), the positions saved for the
--   reload (Store.Layout), every registered element's Layout.Rect, and, when edit (the editmode_fake.lua state) is
--   given, the active Edit Mode layout by name and each saved layout by name. Only the active profile is read, so
--   the "Before setup" backups Setup.Apply makes, and their names, are not part of it. Setup.Apply keeps the
--   "KstyleUI <layout>" Edit Mode layout of every layout picked, as it keeps a role's on leaving it, so a journey
--   through Birg and back adds "KstyleUI Birg" to the saved list: leave (a list of layout names) leaves those
--   layouts out, while the active one is always read.
--
-- Birg.Drawn(env, K) -> { [element key] = { part, ... } }
--   What each layout element draws: every shown frame and region under its frame, each as its own part (its type, its
--   box on the screen to a hundredth of a unit, and a texture's file or atlas), sorted, so a part an element moves
--   inside its outer bounds (a bar's button, the map inside its frame) shows on its own.
-- Birg.DrawnDiffer(a, b) -> lines, parts
--   Each part one of two Drawn results draws and the other does not ("key draws only in the first: part", and in the
--   second), sorted, and how many parts b holds.
--
-- The secret lint over the Birg files
--   Birg.SECRET_SOURCES   further secret sources for secret_lint.lua's Lint(source, extra): every function the
--                         Birg files read whose Forever documentation marks its returns secret, always or under a
--                         restriction, beyond the lint's own list (see the list for the citations)
--   Birg.SECRET_FILES     the TOC-loaded Lua files the Birg steps add or edit (SPEC section 9), and any file split out
--                         of one of them since
--   Birg.SECRET_NEW_FILES those of them the baseline commit does not hold; every other one must be in the exported
--                         tree before --secret-baseline overwrites the fixture, and none of these may be, so a
--                         partial export, or a tree holding a file newer than the commit, is refused;
--                         test-birg-inert.lua counts the code in these as Birg's own
--   Birg.SECRET_SPLIT_FILES the others the baseline commit does not hold: files split out of one it holds since
--                         (Core/Widgets/Chrome.lua out of Base.lua), scanned and exported like SECRET_NEW_FILES
--                         but not Birg's own code
--   Birg.SECRET_BASELINE  fixtures/birg-secret-baseline.txt: the findings in those files on origin/staging before
--                         the first Birg change, per file, kind and name
--   Birg.SecretCounts(source) -> { ["kind name"] = count }
--   Birg.ReadSecretBaseline(path) -> { rev, sources, counts = { [file] = { ["kind name"] = count } } }
--   Birg.SecretExcess(file, source, baseline) -> lines, one per kind and name found more often than the baseline
--                         allows; a file the baseline does not hold (a new Birg file) must have no finding
--   Birg.SecretCheck(baseline) -> lines for every file of SECRET_FILES in the working tree
--
-- From the repository root, rewrite the baseline after SECRET_SOURCES or SECRET_FILES change, from the same base
-- (the header names it), never from a branch. The library runs no shell (test-shell-guard.lua leaves that to
-- fs.lua), so export that commit's tree to an empty folder first and pass the folder with the full commit:
--   mkdir <dir> && git archive <rev> | tar -x -C <dir>
--   lua5.1 Tools/regression/birg_lib.lua --secret-baseline $(git rev-parse <rev>) <dir>

local Birg = {}

local function Lazy(path)
	local loaded
	return function()
		loaded = loaded or dofile(path)
		return loaded
	end
end
local Lint = Lazy("Tools/regression/secret_lint.lua")
local AB = Lazy("Tools/regression/actionbars_env.lua")
local Dump = Lazy("Tools/regression/birg_dump.lua")
local Scene = Lazy("Tools/render/scene.lua")

-- Protect ------------------------------------------------------------------------------------------------------

-- The global functions the game refuses to insecure code in combat, as actionbars_env.lua's fake game raises them.
local PROTECTED_FUNCTIONS = {
	"RegisterStateDriver", "UnregisterStateDriver", "SetOverrideBinding", "SetOverrideBindingClick", "SetOverrideBindingSpell",
	"SetOverrideBindingMacro", "SetOverrideBindingItem", "ClearOverrideBindings", "SetBinding", "SetBindingClick", "SaveBindings",
}

local function Blocked(env)
	return env._combat and not env._secure and not env._login
end

local function IsSecure(template)
	return type(template) == "string" and template:find("Secure", 1, true) ~= nil
end

function Birg.Protect(env)
	assert(type(env) == "table" and type(env._frames) == "table" and env.UIParent, "Birg.Protect: give it a booted environment")
	if env._birgProtected then return env._blocked end
	env._birgProtected = true
	env._blocked = env._blocked or {}
	local wrap = AB().Protect
	local function Mark(frame)
		if frame and frame ~= env.UIParent and not frame._guarded then wrap(env, frame) end
	end
	local function MarkUp(frame)
		Mark(frame)
		local up = frame._parent
		while up and up ~= env.UIParent do
			Mark(up)
			up = up._parent
		end
	end
	for _, frame in ipairs(env._frames) do
		if IsSecure(frame._template) then MarkUp(frame) end
	end
	local create = env.CreateFrame
	env.CreateFrame = function(frameType, name, parent, template, ...)
		local frame = create(frameType, name, parent, template, ...)
		if IsSecure(template) then MarkUp(frame) end
		return frame
	end
	for _, name in ipairs(PROTECTED_FUNCTIONS) do
		local original = rawget(env, name)
		if type(original) == "function" then
			env[name] = function(...)
				if Blocked(env) then env._blocked[#env._blocked + 1] = name end
				return original(...)
			end
		end
	end
	return env._blocked
end

-- Drawn --------------------------------------------------------------------------------------------------------

local function Art(object)
	local stored = object._type == "Texture" and (object._state.Atlas or object._state.Texture)
	return stored and " " .. tostring(stored[1]) or ""
end

-- Layout places no frame of a module that is off, so such an element counts only what it would draw: its shown regions,
-- never its bare frames, which draw nothing.
function Birg.Drawn(env, K)
	local owners, off, out = {}, {}, {}
	for _, element in ipairs(K.Layout.Elements()) do
		local el = K.Layout.Element(element.key)
		if el and el.frame then
			owners[el.frame] = element.key
			off[element.key] = el.module and K.Modules.IsRegistered(el.module) and not K.Modules.IsRunning(el.module)
		end
	end
	local S = Scene()
	local solver = S.RectSolver(env)
	local function Add(key, object)
		local x, y, w, h = S.RectIn(solver, object)
		if not (x and w > 0 and h > 0) then return end
		local parts = out[key] or {}
		out[key] = parts
		parts[#parts + 1] = string.format("%s %.2f,%.2f %.2fx%.2f%s", tostring(object._type), x, y, w, h, Art(object))
	end
	for _, frame in ipairs(env._frames) do
		if frame:IsVisible() then
			local up = frame
			while up and not owners[up] do up = up._parent end
			local key = up and owners[up]
			if key then
				if not off[key] then Add(key, frame) end
				for _, region in ipairs(frame._regions) do
					if region:IsVisible() then Add(key, region) end
				end
			end
		end
	end
	for _, parts in pairs(out) do table.sort(parts) end
	return out
end

function Birg.DrawnDiffer(a, b)
	local differ, parts = {}, 0
	local function Count(list)
		local n = {}
		for _, part in ipairs(list or {}) do n[part] = (n[part] or 0) + 1 end
		return n
	end
	local keys = {}
	for key in pairs(a) do keys[key] = true end
	for key in pairs(b) do keys[key] = true end
	for key in pairs(keys) do
		local first, second = Count(a[key]), Count(b[key])
		for part, n in pairs(first) do
			if (second[part] or 0) < n then differ[#differ + 1] = key .. " draws only in the first: " .. part end
		end
		for part, n in pairs(second) do
			if (first[part] or 0) < n then differ[#differ + 1] = key .. " draws only in the second: " .. part end
		end
		parts = parts + #(b[key] or {})
	end
	table.sort(differ)
	return differ, parts
end

-- Snapshot -----------------------------------------------------------------------------------------------------

-- editmode_fake.lua's GetCopyOfPresetLayouts gives two presets, and the active index counts them first.
local EDIT_MODE_PRESETS = 2

function Birg.Snapshot(K, edit, leave)
	local D = Dump()
	local Ser, Diff = D.Ser, D.Diff
	local Store, Layout = K.Store, K.Layout
	local out = {}
	local profile = Store.Profile()
	local sections = {}
	for section in pairs(profile) do
		if section ~= "Bundle" then sections[#sections + 1] = section end
	end
	table.sort(sections)
	for _, section in ipairs(sections) do
		local values = profile[section]
		local defaults = Store.Defaults(section)
		local lines = type(values) == "table" and Diff(values, defaults, section, {}) or { section .. "=" .. Ser(values) }
		for _, line in ipairs(lines) do
			out[#out + 1] = "profile " .. line
		end
	end
	out[#out + 1] = "saved " .. Ser(Store.Layout())
	local keys = {}
	for _, element in ipairs(Layout.Elements()) do
		keys[#keys + 1] = element.key
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		out[#out + 1] = "rect " .. key .. " " .. Ser({ Layout.Rect(key) })
	end
	if edit then
		local saved, skip = edit.saved or {}, {}
		for _, name in ipairs(leave or {}) do
			skip[name] = true
		end
		local active = type(edit.active) == "number" and edit.active > EDIT_MODE_PRESETS and saved[edit.active - EDIT_MODE_PRESETS]
		out[#out + 1] = "editmode active " .. (active and Ser(active.layoutName) or "preset " .. Ser(edit.active))
		local layouts = {}
		for _, layout in ipairs(saved) do
			if layout == active or not skip[layout.layoutName] then layouts[#layouts + 1] = layout end
		end
		table.sort(layouts, function(a, b) return tostring(a.layoutName) < tostring(b.layoutName) end)
		for _, layout in ipairs(layouts) do
			out[#out + 1] = "editmode layout " .. Ser(layout.layoutName) .. " " .. Ser(layout)
		end
	end
	return table.concat(out, "\n") .. "\n"
end

-- The secret lint over the Birg files --------------------------------------------------------------------------

-- Each is cited at Forever's pinned source, 9dc84f0 (1.60.1 (70862)), under
-- Interface/AddOns/Blizzard_APIDocumentationGenerated/. UnitPowerType (UnitDocumentation.lua:2858) and
-- UnitClassification (:965) are not here: their returns carry no secret flag, so a lint finding on them would be
-- false.
Birg.SECRET_SOURCES = {
	"UnitPowerPercent", -- UnitDocumentation.lua:2837, SecretWhenUnitPowerRestricted, SecretWhenCurveSecret
	"UnitName", -- :2488, SecretWhenUnitNameIdentityRestricted
	"UnitGUID", -- :1240, SecretWhenUnitIdentityRestricted
	"UnitClass", -- :910, SecretWhenUnitIdentityRestricted
	"UnitCreatureType", -- :1029, SecretWhenUnitIdentityRestricted
	"UnitGroupRolesAssigned", -- :1317, SecretWhenUnitIdentityRestricted
	"UnitIsGroupLeader", -- :2038, SecretWhenUnitIdentityRestricted
	"UnitIsPVP", -- :2224, SecretWhenUnitIdentityRestricted
	"UnitIsUnit", -- :2409, SecretWhenUnitComparisonRestricted
	"UnitThreatSituation", -- :3278, SecretWhenUnitThreatStateRestricted
	"UnitDetailedThreatSituation", -- :1085, SecretWhenUnitThreatValuesRestricted
	"UnitGetTotalAbsorbs", -- :1285, SecretReturns
	"UnitCastingDuration", -- :810, SecretReturns
	"UnitSpellTargetName", -- :3164, SecretReturns
	"GetPowerRegen", -- PlayerScriptDocumentation.lua:859, SecretWhenUnitStatsRestricted
	"GetRaidTargetIndex", -- RaidMarkersDocumentation.lua:54, SecretReturns
	"GetTotemInfo", -- TotemDocumentation.lua:58, SecretWhenTotemSlotSecret
	"C_Spell.GetSpellCooldown", -- SpellDocumentation.lua:308, SecretWhenCooldownsRestricted
	"C_Spell.GetSpellCharges", -- SpellDocumentation.lua:290, SecretWhenCooldownsRestricted
	"C_Spell.GetLastCategoryCooldownSource", -- SpellDocumentation.lua:154, SecretWhenCooldownsRestricted
	"C_Spell.GetSpellCastCount", -- SpellDocumentation.lua:257, SecretWhenCooldownsRestricted
}

Birg.SECRET_FILES = {
	"Core/Callbacks.lua",
	"Core/Layout/Dock.lua",
	"Core/Layout/Layout.lua",
	"Core/Layout/Rest.lua",
	"Core/Layout/Watch.lua",
	"Core/Locales/deDE.lua",
	"Core/Locales/esES.lua",
	"Core/Locales/frFR.lua",
	"Core/Locales/zhCN.lua",
	"Core/Migrations.lua",
	"Core/Profiles.lua",
	"Core/Scale.lua",
	"Core/Setup/Bundle.lua",
	"Core/Setup/EditMode.lua",
	"Core/Setup/EditModeWrite.lua",
	"Core/Setup/Layouts.lua",
	"Core/Setup/Setup.lua",
	"Core/Setup/Window.lua",
	"Core/Store.lua",
	"Core/Tokens.lua",
	"Core/Widgets/Base.lua",
	"Core/Widgets/Chrome.lua",
	"Core/Widgets/Ink.lua",
	"Core/Widgets/Medallion.lua",
	"Core/Widgets/SectionCap.lua",
	"Core/Widgets/StatusBar.lua",
	"Core/Widgets/UnitBar.lua",
	"KstyleUI_ActionBars/Bar.lua",
	"KstyleUI_ActionBars/Crest.lua",
	"KstyleUI_ActionBars/Keybind.lua",
	"KstyleUI_ActionBars/Module.lua",
	"KstyleUI_ActionBars/Settings.lua",
	"KstyleUI_ActionBars/Slab.lua",
	"KstyleUI_ActionBars/SlabEnergy.lua",
	"KstyleUI_ActionBars/SlabGlyphs.lua",
	"KstyleUI_ActionBars/SlabOrb.lua",
	"KstyleUI_ActionBars/SlabPower.lua",
	"KstyleUI_ActionBars/SocketDress.lua",
	"KstyleUI_ActionBars/SlabTrackers.lua",
	"KstyleUI_Auras/Model.lua",
	"KstyleUI_Auras/Module.lua",
	"KstyleUI_Auras/Panel.lua",
	"KstyleUI_Auras/Preview.lua",
	"KstyleUI_Auras/Row.lua",
	"KstyleUI_Chat/Settings.lua",
	"KstyleUI_Cooldowns/Bars.lua",
	"KstyleUI_Cooldowns/Grid.lua",
	"KstyleUI_Cooldowns/Lineup.lua",
	"KstyleUI_Cooldowns/Mirror.lua",
	"KstyleUI_Cooldowns/NativeBar.lua",
	"KstyleUI_Cooldowns/Preview.lua",
	"KstyleUI_Cooldowns/Refresh.lua",
	"KstyleUI_Cooldowns/Reskin.lua",
	"KstyleUI_Cooldowns/Row.lua",
	"KstyleUI_Cooldowns/Settings.lua",
	"KstyleUI_Cooldowns/Tray.lua",
	"KstyleUI_DataBars/Bars.lua",
	"KstyleUI_DataBars/Settings.lua",
	"KstyleUI_DataBars/Strip.lua",
	"KstyleUI_GroupFrames/AuraSamples.lua",
	"KstyleUI_GroupFrames/Auras.lua",
	"KstyleUI_GroupFrames/Indicators.lua",
	"KstyleUI_GroupFrames/Line.lua",
	"KstyleUI_GroupFrames/Prediction.lua",
	"KstyleUI_GroupFrames/Reminders.lua",
	"KstyleUI_GroupFrames/Settings.lua",
	"KstyleUI_GroupFrames/Slots.lua",
	"KstyleUI_GroupFrames/Style.lua",
	"KstyleUI_Meters/BarList.lua",
	"KstyleUI_Meters/DamageSkin.lua",
	"KstyleUI_Meters/Settings.lua",
	"KstyleUI_Meters/Swing.lua",
	"KstyleUI_Minimap/Face.lua",
	"KstyleUI_Minimap/Map.lua",
	"KstyleUI_Minimap/Settings.lua",
	"KstyleUI_Nameplates/Cast.lua",
	"KstyleUI_Nameplates/Medallions.lua",
	"KstyleUI_Nameplates/Plate.lua",
	"KstyleUI_Nameplates/Presets.lua",
	"KstyleUI_Nameplates/Quest.lua",
	"KstyleUI_Nameplates/Settings.lua",
	"KstyleUI_Options/Pages.lua",
	"KstyleUI_Options/Placement.lua",
	"KstyleUI_Options/Profiles.lua",
	"KstyleUI_QoL/Feed.lua",
	"KstyleUI_Skins/Addons/RestedXP/Chrome.lua",
	"KstyleUI_Skins/Addons/RestedXP/Leases.lua",
	"KstyleUI_Skins/Addons/Zygor.lua",
	"KstyleUI_Skins/Quests/Card.lua",
	"KstyleUI_Skins/Style.lua",
	"KstyleUI_UnitFrames/Auras.lua",
	"KstyleUI_UnitFrames/CastBar.lua",
	"KstyleUI_UnitFrames/CastForms.lua",
	"KstyleUI_UnitFrames/Dispel.lua",
	"KstyleUI_UnitFrames/Format.lua",
	"KstyleUI_UnitFrames/Frames.lua",
	"KstyleUI_UnitFrames/Geometry.lua",
	"KstyleUI_UnitFrames/Indicators.lua",
	"KstyleUI_UnitFrames/Line.lua",
	"KstyleUI_UnitFrames/Preview.lua",
	"KstyleUI_UnitFrames/Settings.lua",
	"KstyleUI_UnitFrames/Slab.lua",
	"KstyleUI_UnitFrames/Style.lua",
	"KstyleUI_UnitFrames/Totems.lua",
	"KstyleUI_UnitFrames/Unit.lua",
}

Birg.SECRET_NEW_FILES = {
	["Core/Setup/Bundle.lua"] = true,
	["KstyleUI_ActionBars/SlabEnergy.lua"] = true,
	["KstyleUI_ActionBars/SlabPower.lua"] = true,
	["KstyleUI_Cooldowns/Tray.lua"] = true,
	["KstyleUI_GroupFrames/Line.lua"] = true,
	["KstyleUI_UnitFrames/Line.lua"] = true,
}

Birg.SECRET_SPLIT_FILES = {
	["Core/Layout/Dock.lua"] = true,
	["Core/Layout/Watch.lua"] = true,
	["Core/Migrations.lua"] = true,
	["Core/Setup/EditModeWrite.lua"] = true,
	["Core/Widgets/Chrome.lua"] = true,
	["KstyleUI_ActionBars/SocketDress.lua"] = true,
	["KstyleUI_Auras/Row.lua"] = true,
	["KstyleUI_Cooldowns/Lineup.lua"] = true,
	["KstyleUI_Cooldowns/NativeBar.lua"] = true,
	["KstyleUI_Cooldowns/Refresh.lua"] = true,
	["KstyleUI_GroupFrames/AuraSamples.lua"] = true,
	["KstyleUI_Nameplates/Quest.lua"] = true,
	["KstyleUI_Options/Placement.lua"] = true,
	["KstyleUI_Options/Profiles.lua"] = true,
	["KstyleUI_Skins/Addons/RestedXP/Leases.lua"] = true,
	["KstyleUI_UnitFrames/CastForms.lua"] = true,
}

Birg.SECRET_BASELINE = "Tools/regression/fixtures/birg-secret-baseline.txt"

local function SourcesLine()
	return table.concat(Birg.SECRET_SOURCES, ",")
end

function Birg.SecretCounts(source)
	local counts = {}
	for _, f in ipairs(Lint()(source, Birg.SECRET_SOURCES)) do
		local key = f.kind .. " " .. f.name
		counts[key] = (counts[key] or 0) + 1
	end
	return counts
end

local function Sorted(map)
	local keys = {}
	for k in pairs(map) do
		keys[#keys + 1] = k
	end
	table.sort(keys)
	return keys
end

function Birg.ReadSecretBaseline(path)
	path = path or Birg.SECRET_BASELINE
	local handle = assert(io.open(path, "rb"))
	local text = handle:read("*a")
	handle:close()
	local out = { counts = {} }
	for line in text:gmatch("[^\n]+") do
		local rev = line:match("^# rev (%x+)$")
		local sources = line:match("^# sources (.+)$")
		if rev then
			out.rev = rev
		elseif sources then
			out.sources = sources
		elseif not line:match("^#") then
			local file, kind, name, count = line:match("^([^\t]+)\t(%a+)\t([^\t]+)\t(%d+)$")
			assert(file, path .. ": a line is file, kind, name and count, tab-separated, not: " .. line)
			out.counts[file] = out.counts[file] or {}
			out.counts[file][kind .. " " .. name] = tonumber(count)
		end
	end
	assert(out.rev and out.sources, path .. ": the header must name the rev and the sources")
	return out
end

function Birg.SecretExcess(file, source, baseline)
	assert(baseline.sources == SourcesLine(), "Birg.SECRET_SOURCES changed since " .. Birg.SECRET_BASELINE
		.. " was written; rewrite it from " .. tostring(baseline.rev) .. " as the head of Tools/regression/birg_lib.lua says")
	local allowed, out = baseline.counts[file] or {}, {}
	local counts = Birg.SecretCounts(source)
	for _, key in ipairs(Sorted(counts)) do
		local limit = allowed[key] or 0
		if counts[key] > limit then
			out[#out + 1] = string.format("%s: %s found %d times, the baseline allows %d", file, key, counts[key], limit)
		end
	end
	return out
end

function Birg.SecretCheck(baseline)
	baseline = baseline or Birg.ReadSecretBaseline()
	local out = {}
	for _, file in ipairs(Birg.SECRET_FILES) do
		local handle = io.open(file, "rb")
		if handle then
			local source = handle:read("*a")
			handle:close()
			for _, line in ipairs(Birg.SecretExcess(file, source, baseline)) do
				out[#out + 1] = line
			end
		end
	end
	return out
end

-- Command line -------------------------------------------------------------------------------------------------

local function ReadFile(path)
	local handle = io.open(path, "rb")
	if not handle then
		return nil
	end
	local text = handle:read("*a")
	handle:close()
	return text
end

local function NewSince(file)
	return Birg.SECRET_NEW_FILES[file] or Birg.SECRET_SPLIT_FILES[file] or false
end

-- rev is the full commit the folder dir was exported from (git archive <rev> | tar -x -C <dir>); the library runs
-- no git itself, so it cannot check the pair: the header records rev as given.
local function WriteBaseline(rev, dir)
	if not (rev and rev:match("^%x+$") and #rev == 40 and dir and dir ~= "") then
		io.stderr:write("birg_lib.lua: --secret-baseline needs the full commit (git rev-parse <rev>) and the folder its tree was exported to\n")
		os.exit(2)
	end
	dir = dir:gsub("\\", "/"):gsub("/+$", "")
	local lines = {
		"# birg-secret-baseline.txt: secret-lint findings in the files the Birg work touches, before it touched them.",
		"# Written by lua5.1 Tools/regression/birg_lib.lua --secret-baseline " .. rev:sub(1, 10) .. " <its tree> (origin/staging",
		"# before the first Birg change); Birg.SecretExcess allows no file more findings of a kind and name than counted",
		"# here. A file not listed (a new Birg file, or one with no finding) must have none. Lines: file, kind, name, count.",
		"# rev " .. rev,
		"# sources " .. SourcesLine(),
	}
	local read, missing, newer = {}, {}, {}
	for _, file in ipairs(Birg.SECRET_FILES) do
		local source = ReadFile(dir .. "/" .. file)
		if source and NewSince(file) then
			newer[#newer + 1] = file
		elseif source then
			read[#read + 1] = file
			local counts = Birg.SecretCounts(source)
			for _, key in ipairs(Sorted(counts)) do
				local kind, name = key:match("^(%S+) (.+)$")
				lines[#lines + 1] = table.concat({ file, kind, name, tostring(counts[key]) }, "\t")
			end
		elseif not NewSince(file) then
			missing[#missing + 1] = file
		end
	end
	if #missing > 0 then
		io.stderr:write("birg_lib.lua: " .. dir .. " lacks " .. #missing .. " of the files the baseline commit holds ("
			.. table.concat(missing, ", ") .. "); export the commit's whole tree there first, or add a file new since"
			.. " to Birg.SECRET_NEW_FILES or SECRET_SPLIT_FILES\n")
		os.exit(2)
	end
	if #newer > 0 then
		io.stderr:write("birg_lib.lua: " .. dir .. " holds " .. #newer .. " of the files Birg.SECRET_NEW_FILES and SECRET_SPLIT_FILES say the baseline"
			.. " commit lacks (" .. table.concat(newer, ", ") .. "), so it is not that commit's tree; export the commit"
			.. " itself to an empty folder, or take a file the commit holds out of Birg.SECRET_NEW_FILES or SECRET_SPLIT_FILES\n")
		os.exit(2)
	end
	local handle = assert(io.open(Birg.SECRET_BASELINE, "wb"))
	handle:write(table.concat(lines, "\n") .. "\n")
	handle:close()
	print("wrote " .. Birg.SECRET_BASELINE .. " from " .. rev:sub(1, 10) .. ": " .. (#lines - 6) .. " lines over " .. #read .. " of "
		.. #Birg.SECRET_FILES .. " files (the rest are new since)")
end

if arg and type(arg[0]) == "string" and arg[0]:match("birg_lib%.lua$") then
	if arg[1] == "--secret-baseline" then
		WriteBaseline(arg[2], arg[3])
	else
		io.stderr:write("birg_lib.lua: the one command is --secret-baseline <full commit> <folder of its exported tree>\n")
		os.exit(2)
	end
end

return Birg
