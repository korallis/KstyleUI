-- statefont_report.lua: compare the statefont spike's runs in KstyleUI_Spike.lua (the spike's SavedVariables) with what
-- the regression harness predicts, and say which of the harness's two state-font rules the client follows.
--
--   lua5.1 Tools/spikes/statefont_report.lua "/Applications/World of Warcraft/_forever_/WTF/Account/<ACCOUNT>/SavedVariables/KstyleUI_Spike.lua"
--   local Report = dofile("Tools/spikes/statefont_report.lua")
--   local lines, differences = Report.Read(KstyleUISpikeDB)
--
-- The harness's prediction (Tools/regression/stubs/wow.lua, showStateFont): a button draws its label in its disabled
-- font while disabled, its highlight font while the pointer is over it or its highlight is locked, else its normal
-- font; a state with no font falls back to the normal font. A button the skin holds (its state fonts are the skin's
-- KstyleUISkinButtonFont<n>) also keeps the rest face and size in every state. The harness swaps without the label's
-- Lua hooks by default and with them in its other mode; SetFontObject keeps a string's own colour, shadow, spacing and
-- justification; CopyFontObject keeps a font family's members.
--
-- Exit 0: no difference. 1: differences, each listed. 2: no file, or no statefont run in it.
local Report = {}

local HELD = "^KstyleUISkinButtonFont%d+$"
local PROBED = { "rest", "lock", "unlock", "pushed", "released" }
local OWN_LOOK = { textColor = { 0, 1, 0 }, shadowOffset = { 3, -3 } }

local function Held(entry)
	for _, name in pairs(entry.stateFonts or {}) do
		if type(name) == "string" and name:match(HELD) then
			return true
		end
	end
	return false
end

local function PointerOver(entry, step)
	if step == "hover" then
		return true
	end
	return step ~= "leave" and entry.pointer == true
end

function Report.Expected(entry, step, shown)
	local fonts = entry.stateFonts or {}
	local enabled = shown.enabled
	if step == "rest" then
		enabled = entry.wasEnabled
	end
	local locked = step == "lock" or step == "rest" and entry.wasLocked == true
	local font
	if enabled == false then
		font = fonts.disabled
	elseif locked or PointerOver(entry, step) then
		font = fonts.highlight
	end
	return font or fonts.normal
end

local function Near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.01
end

local function Same(list, want)
	for i, value in ipairs(want) do
		if not Near(list and list[i], value) then
			return false
		end
	end
	return true
end

local function Join(list)
	local parts = {}
	for i, value in ipairs(list or {}) do
		parts[i] = tostring(value)
	end
	return table.concat(parts, ",")
end

-- Steps(entry) -> the states the spike recorded, in the order it set them: its own changes, then the pointer's.
local function Steps(entry)
	local steps = {}
	for _, step in ipairs(PROBED) do
		steps[#steps + 1] = step
	end
	local toggles = entry.wasEnabled == false and { "enabled", "disabled" } or { "disabled", "enabled" }
	for _, step in ipairs(toggles) do
		steps[#steps + 1] = step
	end
	steps[#steps + 1] = "hover"
	steps[#steps + 1] = "leave"
	return steps
end

local function CountHook(shown, before, hooks)
	if before and shown.fired and shown.font ~= before.font then
		local kind = (shown.fired.SetFontObject or 0) > 0 and "hooked" or "silent"
		hooks[kind] = hooks[kind] + 1
	end
end

local function CheckButton(entry, out, hooks)
	local held, rest = Held(entry), entry.rest or {}
	local name = entry.window .. " " .. tostring(entry.path) .. " \"" .. tostring(entry.label) .. "\""
	local differences, before = 0, nil
	for _, step in ipairs(Steps(entry)) do
		local shown = entry[step]
		if shown then
			local want = Report.Expected(entry, step, shown)
			if want and shown.font ~= want then
				differences = differences + 1
				out[#out + 1] = string.format("  DIFF %s %s: font %s, predicted %s", name, step, tostring(shown.font), want)
			end
			if held and (shown.face ~= rest.face or shown.size ~= rest.size) then
				differences = differences + 1
				out[#out + 1] = string.format("  DIFF %s %s: %s %s, rest %s %s", name, step, tostring(shown.face),
					tostring(shown.size), tostring(rest.face), tostring(rest.size))
			end
			CountHook(shown, step == "hover" and rest or before, hooks)
			before = shown
		end
	end
	return differences, held
end

local function HookRule(hooks)
	if hooks.hooked == 0 and hooks.silent == 0 then
		return "no state swap seen", 0
	elseif hooks.hooked == 0 then
		return "the client swaps without the label's Lua hooks (the harness's default mode)", 0
	elseif hooks.silent == 0 then
		return "the client runs the label's Lua hooks on a swap (the harness's stateFontHooks mode)", 0
	end
	return "MIXED: neither harness mode matches", 1
end

local function Measurements(measured, out)
	if type(measured) ~= "table" then
		out[#out + 1] = "  DIFF no look measurements"
		return 1
	end
	for _, key in ipairs({ "fontString", "font", "editBox" }) do
		local look = measured[key] or {}
		out[#out + 1] = string.format("  fresh %s: text %s, shadow %s at %s, spacing %s, %s %s, indented wrap %s%s", key,
			Join(look.textColor), Join(look.shadowColor), Join(look.shadowOffset), tostring(look.spacing),
			tostring(look.justifyH), tostring(look.justifyV), tostring(look.indentedWordWrap),
			look.error and (" (error " .. look.error .. ")") or "")
	end
	local differences = 0
	local own = measured.ownLookAfterSetFontObject or {}
	local kept = Same(own.textColor, OWN_LOOK.textColor) and Same(own.shadowOffset, OWN_LOOK.shadowOffset)
	out[#out + 1] = string.format("  SetFontObject over a string's own look: text %s, shadow %s at %s, spacing %s, %s %s, wrap %s: %s",
		Join(own.textColor), Join(own.shadowColor), Join(own.shadowOffset), tostring(own.spacing), tostring(own.justifyH),
		tostring(own.justifyV), tostring(own.indentedWordWrap), kept and "the string keeps its own look (as the harness predicts)"
		or "the font object replaces it")
	if not kept then
		differences = differences + 1
		out[#out + 1] = "  DIFF SetFontObject replaces a string's own look; the harness keeps it"
	end
	local family = measured.copiedFamily or {}
	local source, copy = family.source or {}, family.copy or {}
	local members = source.russian ~= nil and source.russian == copy.russian
	out[#out + 1] = string.format("  CopyFontObject(GameFontNormal) russian member: %s, source %s", tostring(copy.russian), tostring(source.russian))
	if not members then
		differences = differences + 1
		out[#out + 1] = "  DIFF CopyFontObject does not keep a family's russian member; the harness keeps it"
	end
	return differences
end

local function PopupSizes(run, out)
	local sizes = {}
	for name, size in pairs(run.results.userScaled or {}) do
		sizes[#sizes + 1] = name .. " " .. tostring(size)
	end
	table.sort(sizes)
	out[#out + 1] = "  game text-scale fonts: " .. table.concat(sizes, ", ")
	for _, entry in ipairs(run.results.buttons or {}) do
		if tostring(entry.window):match("^StaticPopup") and entry.rest then
			out[#out + 1] = string.format("  popup %s \"%s\": rest %s %s", tostring(entry.path), tostring(entry.label),
				tostring(entry.rest.font), tostring(entry.rest.size))
		end
	end
end

-- Read(db) -> the report's lines and the number of differences from the harness's prediction, or nil when db holds no
-- statefont run.
function Report.Read(db)
	local out, differences, runs = {}, 0, 0
	for index, run in ipairs(type(db) == "table" and db.runs or {}) do
		if run.spike == "statefont" then
			runs = runs + 1
			local results = run.results or {}
			out[#out + 1] = string.format("run %d: build %s, skins %s, %d buttons%s", index, tostring(run.build),
				tostring(results.skins), #(results.buttons or {}), results.buttonsDropped and (", " .. results.buttonsDropped .. " dropped") or "")
			differences = differences + Measurements(results.measurements, out)
			local hooks, perWindow, order = { hooked = 0, silent = 0 }, {}, {}
			for _, entry in ipairs(results.buttons or {}) do
				local found, held = CheckButton(entry, out, hooks)
				differences = differences + found
				local window = perWindow[entry.window]
				if not window then
					window = { buttons = 0, held = 0 }
					perWindow[entry.window] = window
					order[#order + 1] = entry.window
				end
				window.buttons = window.buttons + 1
				window.held = window.held + (held and 1 or 0)
			end
			for _, name in ipairs(order) do
				out[#out + 1] = string.format("  %s: %d buttons, %d held by the skin", name, perWindow[name].buttons, perWindow[name].held)
			end
			local rule, mixed = HookRule(hooks)
			differences = differences + mixed
			out[#out + 1] = string.format("  hooks: %s (%d swaps hooked, %d silent)", rule, hooks.hooked, hooks.silent)
			PopupSizes(run, out)
		end
	end
	if runs == 0 then
		return nil, 0
	end
	out[#out + 1] = differences == 0 and "no differences from the harness's prediction" or (differences .. " differences from the harness's prediction")
	return out, differences
end

local function Load(path)
	local chunk, err = loadfile(path)
	if not chunk then
		return nil, err
	end
	local saved = {}
	setfenv(chunk, saved)
	local ok, failure = pcall(chunk)
	if not ok then
		return nil, failure
	end
	return saved.KstyleUISpikeDB
end

local function Main(path)
	if not path then
		io.stderr:write("usage: lua5.1 Tools/spikes/statefont_report.lua <SavedVariables/KstyleUI_Spike.lua>\n")
		return 2
	end
	local db, err = Load(path)
	if not db then
		io.stderr:write("cannot read " .. path .. ": " .. tostring(err) .. "\n")
		return 2
	end
	local lines, differences = Report.Read(db)
	if not lines then
		io.stderr:write("no statefont run in " .. path .. ": type /kspike statefont in game, then /reload\n")
		return 2
	end
	print(table.concat(lines, "\n"))
	return differences == 0 and 0 or 1
end

if type(arg) == "table" and type(arg[0]) == "string" and arg[0]:find("statefont_report%.lua$") then
	os.exit(Main(arg[1]))
end

return Report
