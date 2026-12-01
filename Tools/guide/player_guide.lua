-- player_guide.lua: write or check the generated parts of PLAYER_AGENT_GUIDE.md and SETTINGS_REFERENCE.md.
--
--   lua5.1 Tools/guide/player_guide.lua           rewrite both files from the code
--   lua5.1 Tools/guide/player_guide.lua --check   exit 1 when either file is out of date
--
-- Tools/regression/test-player-guide.lua runs the check, so the gate fails when a setting or panel changes and the
-- files were not rewritten. Run from the repository root.
local Suite = dofile("Tools/regression/suite_env.lua")

local Guide = {
	GUIDE = "PLAYER_AGENT_GUIDE.md",
	REFERENCE = "SETTINGS_REFERENCE.md",
	RUN = "lua5.1 Tools/guide/player_guide.lua",
}

local concat, format = table.concat, string.format

local function Read(path)
	local handle = io.open(path, "rb")
	if not handle then return nil end
	local text = handle:read("*a")
	handle:close()
	return text
end

local function Write(path, text)
	local handle = assert(io.open(path, "wb"))
	handle:write(text)
	handle:close()
end

-- Markdown cells: a pipe would end the cell and a line break would end the row.
local function Cell(text)
	return (tostring(text):gsub("|", "\\|"):gsub("[\r\n]+", " "))
end

local function Number(value)
	if value == math.floor(value) and math.abs(value) < 1e15 then
		return format("%d", value)
	end
	return (format("%.4f", value):gsub("0+$", ""))
end

local function Value(value)
	local kind = type(value)
	if kind == "number" then
		return Number(value)
	elseif kind == "string" then
		return format("%q", value)
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "table" and type(value.r) == "number" then
		local parts = { "r = " .. Number(value.r), "g = " .. Number(value.g), "b = " .. Number(value.b) }
		if value.a ~= nil then parts[4] = "a = " .. Number(value.a) end
		return "{ " .. concat(parts, ", ") .. " }"
	end
	return "a table"
end

local function Code(text)
	return "`" .. text .. "`"
end

-- Build() -> env, KstyleUI: every module loaded, the first-run setup applied with its defaults, saved, reloaded, and
-- every module switched on, so each panel a module places at its defaults is registered.
function Guide.Build()
	local reload = Suite.Prepare(1920, 1080)
	local env, K = reload()
	local names = {}
	for name in pairs(K.Features.modules) do names[#names + 1] = name end
	table.sort(names)
	for _, name in ipairs(names) do K.Modules.Enable(name) end
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(#env._errors == 0, "loading the suite raised: " .. tostring(env._errors[1]))
	return env, K
end

function Guide.Panels(K)
	local out = {
		"| Panel key | Panel | Module | Width and height | Scale | Under the Medallions style, saved under `medallions:<key>` |",
		"| --- | --- | --- | --- | --- | --- |",
	}
	-- Registration order follows pairs() inside some modules, which differs between Lua 5.1 and LuaJIT.
	local elements = K.Layout.Elements()
	table.sort(elements, function(a, b) return a.key < b.key end)
	for _, entry in ipairs(elements) do
		if entry.opts.plate ~= false then
			local el, styled = K.Layout.Element(entry.key), {}
			for _, field in ipairs(K.Layout.FIELDS) do
				if el.style == "medallions" and el.styled[field] then styled[#styled + 1] = Code(field) end
			end
			out[#out + 1] = format("| %s | %s | %s | %s | %s | %s |", Code(entry.key), Cell(entry.label), Cell(entry.module or ""),
				entry.opts.resizable and "can change" or "fixed", entry.opts.scalable and "0.5 to 2" or "fixed",
				#styled > 0 and concat(styled, ", ") or "nothing")
		end
	end
	return concat(out, "\n")
end

-- Gated(K) -> the setup's panels that Build() leaves unplaced, because a setting, the game or the cooldown path holds
-- them back, so the guide names every key a player can write before its panel appears.
function Guide.Gated(K)
	local live = {}
	for _, entry in ipairs(K.Layout.Elements()) do live[entry.key] = true end
	local elements = {}
	for _, element in ipairs(K.Setup.Layouts.ELEMENTS) do
		if not live[element.key] then elements[#elements + 1] = element end
	end
	table.sort(elements, function(a, b) return a.key < b.key end)
	local out = { "| Panel key | Panel | Module |", "| --- | --- | --- |" }
	for _, element in ipairs(elements) do
		out[#out + 1] = format("| %s | %s | %s |", Code(element.key), Cell(element.label), Cell(element.module or ""))
	end
	return concat(out, "\n")
end

local function Options(list)
	local out = {}
	for _, option in ipairs(list) do out[#out + 1] = Code(Value(option.value)) .. " " .. Cell(option.label) end
	return concat(out, ", ")
end

function Guide.Modules(K)
	local names = K.Modules.List()
	table.sort(names)
	for i, name in ipairs(names) do names[i] = Code(name) end
	return "Sections with a module switch: " .. concat(names, ", ") .. "."
end

function Guide.Shown(K)
	return "Shown rules: " .. Options(K.Layout.SHOWN_OPTIONS) .. ".\n\nStrata: " .. Options(K.Layout.STRATA_OPTIONS)
		.. ".\n\nAnchors: " .. Options(K.Layout.ANCHOR_OPTIONS) .. "."
end

local function Allowed(K, module, row, default)
	local kind = row.type
	if kind == "toggle" then
		return "`true` or `false`"
	elseif kind == "slider" then
		local text = format("%s to %s, step %s", Number(row.min), Number(row.max), Number(row.step))
		if row.shown and row.shown(default) ~= default then
			text = text .. format("; the default %s means automatic, which the window shows as %s", Number(default), Number(row.shown(default)))
		end
		return text
	elseif kind == "color" then
		return row.hasAlpha and "a colour { r, g, b, a }, each 0 to 1" or "a colour { r, g, b }, each 0 to 1"
	elseif kind == "text" then
		return row.maxLetters and format("text, up to %d letters", row.maxLetters) or "text"
	elseif kind == "order" then
		local ids = {}
		for i, option in ipairs(row.options) do ids[i] = Code(option.value) end
		return "a list of { id, shown, zone } holding each of " .. concat(ids, ", ") .. " once; zone is `left`, `centre` or `right`"
	end
	local options = row.options
	if type(options) == "function" then
		local ok, list = pcall(options)
		if not ok or type(list) ~= "table" then
			return kind == "font" and "a font name" or kind == "texture" and "a texture name" or "a choice the window lists"
		end
		options = list
	end
	if type(options) ~= "table" then
		return kind == "font" and "a font name" or kind == "texture" and "a texture name" or "a choice the window lists"
	end
	return Options(options), options
end

-- Long choice lists, such as every font, repeat across many rows; the reference prints each once and names it.
local LONG = 400

-- A repeated list usually differs only in its first entry, so the rest is shared as one numbered list and the row
-- keeps its own first choice; that keeps the reference short without losing a choice.
local function Shared(lists, text, list)
	if #text < LONG then return text end
	local index = lists.index[text]
	if index then return format("one of choice list %d (end of this file)", index) end
	if list and #list > 1 then
		local rest = {}
		for i = 2, #list do rest[i - 1] = list[i] end
		local tail = Options(rest)
		local tailIndex = lists.index[tail]
		if not tailIndex then
			tailIndex = #lists + 1
			lists[tailIndex], lists.index[tail] = tail, tailIndex
		end
		return format("one of %s %s, then choice list %d (end of this file)",
			Code(Value(list[1].value)), Cell(list[1].label), tailIndex)
	end
	index = #lists + 1
	lists[index], lists.index[text] = text, index
	return format("one of choice list %d (end of this file)", index)
end

local function Rows(K, module, rows, out, lists)
	for _, row in ipairs(rows) do
		if row.key then
			local default = K.Options.Default(module, row.key)
			local default_text = row.type == "order" and "the window's order" or Value(default)
			local text, options = Allowed(K, module, row, default)
			out[#out + 1] = format("| %s | %s | %s | %s | %s | %s |", Code(row.key), row.type, Cell(Code(default_text)),
				Cell(Shared(lists, text, options)), Cell(row.label), Cell(row.help or ""))
			if row.type == "order" then
				for _, option in ipairs(row.options) do Rows(K, module, option.rows or {}, out, lists) end
			end
		end
	end
end

function Guide.Settings(K)
	local out, lists = {}, { index = {} }
	for _, module in ipairs(K.Options.List()) do
		local rows = K.Options.Get(module)
		local body = {}
		Rows(K, module, rows, body, lists)
		if #body > 0 then
			out[#out + 1] = "## " .. module .. "\n"
			out[#out + 1] = format("Saved as `KstyleUIDB.profiles[<profile>].%s.<key>`. %d setting%s.\n", module, #body, #body == 1 and "" or "s")
			out[#out + 1] = "| Key | Type | Default | Allowed | Label | Help |"
			out[#out + 1] = "| --- | --- | --- | --- | --- | --- |"
			for _, line in ipairs(body) do out[#out + 1] = line end
			out[#out + 1] = ""
		end
	end
	out[#out + 1] = "## Choice lists\n"
	for index, text in ipairs(lists) do
		out[#out + 1] = format("%d. %s", index, text)
	end
	out[#out + 1] = ""
	return concat(out, "\n")
end

function Guide.Count(K)
	local count = 0
	for _, module in ipairs(K.Options.List()) do
		local body = {}
		Rows(K, module, K.Options.Get(module), body, { index = {} })
		count = count + #body
	end
	return count
end

-- Fill(text, name, body) -> text with the lines between "<!-- generated:name -->" and "<!-- /generated:name -->"
-- replaced by body, or nil when the markers are missing.
local function Fill(text, name, body)
	local open, close = "<!-- generated:" .. name .. " -->", "<!-- /generated:" .. name .. " -->"
	local _, last = text:find(open, 1, true)
	local after = last and text:find(close, last, true)
	if not after then return nil end
	return text:sub(1, last) .. "\n" .. body .. "\n" .. text:sub(after)
end

local HEADER = "# KstyleUI settings reference\n\n"
	.. "Generated from the code by `" .. Guide.RUN .. "`; do not edit it by hand. "
	.. "Read `PLAYER_AGENT_GUIDE.md` first: it says where these keys are saved and how to change them safely.\n\n"
	.. "Each section below is one part of a profile. A key with dots is a nested table: `player.fonts.health.size` "
	.. "is `player = { fonts = { health = { size = ... } } }`. Labels and help are the English text the settings window shows.\n\n"
	.. "Values are written as Lua, so a font path's backslashes are doubled. A font or texture choice lists what KstyleUI "
	.. "ships; the settings window can list more from other addons.\n\n"

-- Expected() -> the guide and reference as the code says they should read now.
function Guide.Expected()
	local _, K = Guide.Build()
	local guide = assert(Read(Guide.GUIDE), "cannot read " .. Guide.GUIDE)
	for name, body in pairs({
		panels = Guide.Panels(K),
		gated = Guide.Gated(K),
		shown = Guide.Shown(K),
		modules = Guide.Modules(K),
		count = format("The reference lists %d settings in %d sections.", Guide.Count(K), #K.Options.List()),
	}) do
		guide = assert(Fill(guide, name, body), Guide.GUIDE .. " has no generated:" .. name .. " block")
	end
	return guide, HEADER .. Guide.Settings(K)
end

-- Stale() -> a list of the files that differ from Expected(), and the expected texts.
function Guide.Stale()
	local guide, reference = Guide.Expected()
	local stale = {}
	if Read(Guide.GUIDE) ~= guide then stale[#stale + 1] = Guide.GUIDE end
	if Read(Guide.REFERENCE) ~= reference then stale[#stale + 1] = Guide.REFERENCE end
	return stale, guide, reference
end

-- A test loads this file with dofile, which leaves arg as the test's own; only a direct run writes or checks.
if arg and type(arg[0]) == "string" and arg[0]:match("player_guide%.lua$") then
	local stale, guide, reference = Guide.Stale()
	if arg[1] == "--check" then
		if #stale > 0 then
			print("out of date: " .. concat(stale, ", ") .. "; run " .. Guide.RUN)
			os.exit(1)
		end
		print("player guide: up to date")
	else
		Write(Guide.GUIDE, guide)
		Write(Guide.REFERENCE, reference)
		print("player guide: wrote " .. Guide.GUIDE .. " and " .. Guide.REFERENCE)
	end
end

return Guide
