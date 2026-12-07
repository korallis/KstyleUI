-- test-options-nav-cost.lua: what a player's moves in the settings window cost on the two longest pages with previews, Group Frames and Nameplates: a page revisited, a wheel step played to its end, a search refined by one letter and a setting change, each held to a budget of addon instructions and widget calls.
-- Owner's report 2026-12-04: "everything when your navigating options it feels super laggy". Before the fix, here: a Group Frames revisit 7.0M instructions, a Nameplates revisit 7.9M, a wheel step 1.0M, a refined search 7.5M, a setting refresh 7.4M with 303K widget calls.
local O = dofile("Tools/regression/options_env.lua")
local TocFiles = dofile("Tools/regression/toc_files.lua")
local Load = dofile("Tools/regression/load_files.lua")
local Budget = dofile("Tools/regression/path_budget.lua")
local W = O.W

local function ModuleFiles(folder)
	local out = {}
	for _, path in ipairs(TocFiles("%.lua$")) do
		if path:sub(1, #folder + 1) == folder .. "/" then out[#out + 1] = path end
	end
	return out
end

local env, K, ns = O.New({
	setup = function(e) e.GetTime = e.GetTime or function() return 0 end end,
	before = function(e)
		for _, module in ipairs({ "GroupFrames", "Nameplates" }) do
			Load(ModuleFiles("KstyleUI_" .. module), e)
		end
	end,
})
local function Settle()
	K.Motion.Settle()
	W.FinishGroups(env)
end
local function Frames(count)
	for _ = 1, count do W.Tick(env, 0.016) end
end

K.Options.Open("General")
Settle()
env.RunTimers()
Settle()
local parts = ns.Window.Parts()
local content, rail, search = parts.content, parts.rail, parts.search

local function Click(id)
	for index, entry in ipairs(rail:GetData()) do
		if entry.id == id and not entry.section then rail:ScrollToIndex(index, true) end
	end
	for _, row in ipairs(rail.rows) do
		if row:IsShown() and row.page and row.page.id == id then
			row.onClick(row, "LeftButton")
			return
		end
	end
	error("no rail row for " .. id)
end

local function Report(name, result)
	print(string.format("%-28s %9d instructions %7d widget calls", name, result.instructions, result.calls))
	return result
end

-- A first click builds the page's preview, which dominates its cost (8.9M of it), so it is reported, not held to a budget.
Report("Group Frames first click", Budget.Count(env, function() Click("GroupFrames") end))
Settle()
Click("Nameplates")
Settle()

-- A revisit with nothing changed: the preview shows at its kept fit, and the row heights come from the cache.
local revisit = Report("Group Frames revisit", Budget.Count(env, function() Click("GroupFrames") end))
Budget.Check(revisit, 3500000, 60000, "a Group Frames revisit keeps the preview's fit and the measured row heights")
Settle()
local plates = Report("Nameplates revisit", Budget.Count(env, function() Click("Nameplates") end))
Budget.Check(plates, 5000000, 110000, "a Nameplates revisit tries its kept fit before searching: a fit Snug found must pass Kept, or every revisit searches again")
Settle()

-- A wheel step, played to its end: only the rows that come into view are filled.
local wheel = Report("wheel step, 15 frames", Budget.Count(env, function()
	content:GetScript("OnMouseWheel")(content, -1)
	Frames(15)
end))
Budget.Check(wheel, 300000, 32000, "a wheel step fills only the rows that come into view, not every row at each row boundary")
Settle()

-- A search refined by one letter: the row heights come from the cache.
search:SetText("h")
search:GetScript("OnTextChanged")(search, true)
Settle()
local refine = Report("search 'h' to 'he'", Budget.Count(env, function()
	search:SetText("he")
	search:GetScript("OnTextChanged")(search, true)
end))
Budget.Check(refine, 2500000, 20000, "a refined search reads row heights from the cache and does not anchor while it measures")
search:SetText("")
search:GetScript("OnTextChanged")(search, true)
Settle()

-- A setting change: the page refreshes in place, and row headings leave the window's card gems alone.
Click("GroupFrames")
Settle()
local changed = Report("setting refresh", Budget.Count(env, function()
	ns.Changed()
	env.RunTimers()
end))
Budget.Check(changed, 3000000, 50000, "a setting refresh reads row heights from the cache, and a row heading's show or hide does not measure the card's gems")

assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("options nav cost ok")
