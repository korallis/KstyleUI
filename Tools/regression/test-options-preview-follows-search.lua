-- test-options-preview-follows-search.lua: Tray statues switched from a global search (DC-20261207-9, Codex r3) does no work on the built-in preview in view on General, its Existing addons lanes, Panels, Elements, Profiles or Tasks while the statues themselves follow, and with Cooldowns on every Cooldowns setting that moves or resizes a cooldown row redraws the screen preview on Panels and Elements at once, as a fresh open would, while no other Cooldowns setting touches it.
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

local PAGES = {
	{ "General" },
	{ "General", K.L["Existing addons"] },
	{ "Panels" },
	{ "Elements" },
	{ "Profiles" },
	{ "Tasks" },
}
for _, spec in ipairs(PAGES) do
	local page, section = spec[1], spec[2]
	local where = page .. (section and (" at " .. section) or "")
	Open(page, section)
	Lib.Search(view, K.L["Tray statues"])
	for _, on in ipairs({ false, true }) do
		local toggle = Lib.Toggle(view, function(item) return item.module == "Cooldowns" and item.key == "utility.statues" end)
		local related, wide = Lib.Check(view, "Tray statues from search on " .. where, function() W.Click(toggle) end)
		assert(not related and not wide, "Tray statues from search on " .. where .. " changes the preview")
		related = Lib.Check(view, "the window's refresh after Tray statues on " .. where, settle)
		assert(not related, "the window's refresh after Tray statues on " .. where .. " changes the preview")
		assert(K.Options.Read("Cooldowns", "utility.statues") == on and tray.caps[1]:IsShown() == on, "Tray statues from search on " .. where .. " switches the statues " .. (on and "on" or "off"))
	end
	Lib.Search(view, "")
	local current = view.pane.current
	assert(view.Fresh() == current, where .. " shows the preview a fresh open would after the search")
end

-- With Cooldowns on, the screen preview follows every Cooldowns setting that moves or resizes a cooldown row, and only those.
for _, spec in ipairs({ { "Panels" }, { "Elements", K.L["Cooldowns"] } }) do
	Open(spec[1], spec[2])
	local result = Lib.Sweep(view, { modules = { "Cooldowns" } })
	assert(result.rows > 200, "the sweep writes every Cooldowns setting, wrote " .. result.rows)
	assert(Lib.Has(result.related, "Cooldowns.utility.size") and Lib.Has(result.related, "Cooldowns.essential.size"), "positive control: icon size moves the cooldown rows on " .. spec[1] .. "'s screen")
	assert(not Lib.Has(result.related, "Cooldowns.utility.statues"), "Tray statues does not change " .. spec[1] .. "'s screen")
	print(string.format("%s: %d Cooldowns settings, %d move a row: %s", spec[1], result.rows, #result.related, table.concat(result.related, ", ")))
end

assert(#env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(env._errors[1]))
print("ok options preview follows search")
