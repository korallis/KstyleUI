-- test-options-preview-follows-search-1.lua: part 1 of 3: Tray statues switched from a global search (DC-20261207-9, Codex r3) does no work on the built-in preview in view on General, its Existing addons lanes, Panels, Elements, Profiles or Tasks while the statues themselves follow, and with Cooldowns on every Cooldowns setting that moves or resizes a cooldown row redraws the screen preview on Panels and Elements at once, as a fresh open would, while no other Cooldowns setting touches it. Each Cooldowns sweep is split along its own halving: part 2, run through this file, sweeps the second half of both below the frames that write them together, and part 3 the rest of the Elements sweep, so the three parts write every frame the two sweeps would; this part switches Tray statues from search and sweeps the rest of the Panels sweep.
local C = dofile("Tools/regression/cooldowns_env.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = O.W

-- Ten known utility spells under the tray, with its statues.
local sample = C.Sample()
for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = C.CATEGORY.Utility } end
local saved = {
	version = 42,
	profiles = { Default = { Cooldowns = { enabled = true, path = "mirror", utility = { onlyCooling = true, frame = true, columns = 8, rows = 1, growth = "left" } } } },
	characters = {},
}
local env, K, cooldowns = C.New({ saved = saved, cooldowns = sample, setup = function(e)
	e.SetCallLog(false)
	C.Game(e)
	e.C_AddOns = e.C_AddOns or {}
	e.C_AddOns.LoadAddOn = function(name)
		if name == "KstyleUI_Options" and not e._addons[name] then Load(O.Files(), e) end
		return true
	end
end })
local function settle() env.RunTimers() W.Settle(env) env.RunTimers() end
K.Options.Write("OptionsPresentation", "tasks", true)
K.Options.Write("Integrations", "timerLane", true)
settle()
local tray = cooldowns.Mirror.Row("utility").tray
assert(tray and tray:IsShown() and tray.caps and tray.caps[1]:IsShown(), "the tray stands with its statues")

K.Options.Open("General")
settle()
local view = Lib.Attach(env, K)
local ns = view.ns
local parts = ns.Window.Parts()

local function Open(page, section)
	K.Options.Open(page)
	settle()
	if section then
		for i, item in ipairs(ns.Window.State().items) do
			if item.kind == "header" and item.label == section then parts.content:ScrollToIndex(i, true, "TOP") break end
		end
		settle()
		assert(view.pane.section == section, page .. " scrolled to " .. section)
	end
	assert(view.pane.current and view.pane:IsVisible(), page .. " shows its preview")
	view.content = nil
end

local part = rawget(_G, "FOLLOWS_PART") or 1

local PAGES = {
	{ "General" },
	{ "General", K.L["Existing addons"] },
	{ "Panels" },
	{ "Elements" },
	{ "Profiles" },
	{ "Tasks" },
}
if part == 1 then
	for _, spec in ipairs(PAGES) do
		local page, section = spec[1], spec[2]
		local where = page .. (section and (" at " .. section) or "")
		Open(page, section)
		Lib.Search(view, K.L["Tray statues"])
		for _, on in ipairs({ false, true }) do
			local toggle = Lib.Toggle(view, function(item) return item.module == "Cooldowns" and item.key == "utility.statues" end)
			local related = Lib.Check(view, "Tray statues from search on " .. where, function() W.Click(toggle) end)
			assert(not related, "Tray statues from search on " .. where .. " changes the preview")
			assert(K.Options.Read("Cooldowns", "utility.statues") == on and tray.caps[1]:IsShown() == on, "Tray statues from search on " .. where .. " switches the statues " .. (on and "on" or "off"))
		end
		Lib.Search(view, "")
		local current = view.pane.current
		assert(view.Fresh() == current, where .. " shows the preview a fresh open would after the search")
	end
end

-- With Cooldowns on, the screen preview follows every Cooldowns setting that moves or resizes a cooldown row, and only those.
-- Each sweep's second half (its cut "2") runs in part 2; the rest of it in the part its parts list names first.
local SWEEPS = {
	{ page = "Panels", parts = { 1, 2 } },
	{ page = "Elements", section = K.L["Cooldowns"], parts = { 3, 2 } },
}
for _, sweep in ipairs(SWEEPS) do
	for own, file in ipairs(sweep.parts) do
		if file == part then
			Open(sweep.page, sweep.section)
			local opts = { modules = { "Cooldowns" }, split = { module = "Cooldowns", cuts = { ["2"] = 2 }, part = own } }
			local result = Lib.Sweep(view, opts)
			Lib.Expect(K, opts, result, {
				rows = 201, of = "Cooldowns on " .. sweep.page .. "'s screen",
				related = { "Cooldowns.utility.size", "Cooldowns.essential.size" },
				unrelated = { "Cooldowns.utility.statues" },
			})
			print(string.format("%s, part %d of its sweep: %d Cooldowns settings, %d move a row: %s", sweep.page, own, result.rows, #result.related, table.concat(result.related, ", ")))
		end
	end
end

assert(#env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(env._errors[1]))
print("ok options preview follows search, part " .. part .. " of 3")
