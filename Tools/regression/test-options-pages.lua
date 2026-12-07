-- test-options-pages.lua: the page list, then the rows of the Elements, Panels and Profiles pages in order (kind, module,
-- key, label, heading level, disabled and help) and their search results for a few queries, for three Layout elements, then
-- with one panel hidden, fine placement on and no Tasks page. Pinned as the staging code built them, so moving page
-- builders between files keeps every page, row and search result as it was.
local O = dofile("Tools/regression/options_env.lua")

local GOLDEN = "Tools/regression/fixtures/options_pages.txt"
local QUERIES = { "scale", "profile", "anchor", "panel", "export", "reset" }
-- The pages whose builders move; the others' rows come from schemas and release notes that change on their own.
local PINNED = { Elements = true, Panels = true, Profiles = true }

local function Text(value)
	if type(value) == "function" then return "fn" end
	if type(value) == "table" then return "table" end
	return tostring(value)
end

local function Row(item)
	return table.concat({ Text(item.kind or item.type), Text(item.module), Text(item.key), Text(item.label), Text(item.level),
		Text(item.page), Text(item.disabled), Text(item.help) }, " | ")
end

local function Dump(ns, out)
	local Model = ns.Model
	local pages = ns.Pages.List()
	for _, page in ipairs(pages) do
		out[#out + 1] = string.format("page %s | %s | reset=%s | preview=%s", page.id, Text(page.label), tostring(page.reset ~= nil),
			tostring(page.builtinPreview ~= nil))
		if PINNED[page.id] then
			for _, item in ipairs(Model.PageItems(page)) do out[#out + 1] = "  " .. Row(item) end
		end
	end
	for _, query in ipairs(QUERIES) do
		out[#out + 1] = "search " .. query
		for _, item in ipairs(Model.Search(pages, query) or {}) do
			if PINNED[item.page] then out[#out + 1] = "  " .. Row(item) end
		end
	end
end

local out = {}
do
	local env, K, ns = O.New()
	local function Panel(key, label, module)
		local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
		frame:SetSize(200, 50)
		frame:Show()
		K.Layout.Register(frame, key, { anchor = "CENTER", x = 0, y = 0 },
			{ label = label, module = module, resizable = true, scalable = true, minWidth = 50, maxWidth = 400, minHeight = 20, maxHeight = 200 })
	end
	Panel("UnitFrames.Player", "Player frame", "UnitFrames")
	Panel("Pages.Clock", "Clock")
	Panel("Pages.Compass", "Compass")
	env.RunTimers()
	out[#out + 1] = "== default"
	Dump(ns, out)
	assert(#env._errors == 0, tostring(env._errors[1]))
	assert(ns.Pages.ShowPanel("Pages.Compass", false), "the compass panel hides")
	K.Store.Account().optionsFinePlacement = true
	K.Store.Module("OptionsPresentation").tasks = false
	env.RunTimers()
	out[#out + 1] = "== a hidden panel, fine placement on and no Tasks page"
	Dump(ns, out)
	assert(#env._errors == 0, tostring(env._errors[1]))
end
local got = table.concat(out, "\n") .. "\n"
if os.getenv("OPTIONS_PAGES_WRITE") then
	local f = assert(io.open(GOLDEN, "wb"))
	f:write(got)
	f:close()
	print("wrote " .. GOLDEN)
	return
end
local f = assert(io.open(GOLDEN, "rb"))
local want = f:read("*a")
f:close()
if got ~= want then
	local a, b = {}, {}
	for line in want:gmatch("[^\n]*") do a[#a + 1] = line end
	for line in got:gmatch("[^\n]*") do b[#b + 1] = line end
	for i = 1, math.max(#a, #b) do
		if a[i] ~= b[i] then
			error(string.format("options pages changed at line %d:\n  pinned: %s\n  now:    %s", i, tostring(a[i]), tostring(b[i])))
		end
	end
end
print("options pages ok")
