-- test-settings-effect-groupframes-pin-sizes.lua: Missing buff size, Dispel type icon size and Combat icon size grey exactly where no shown frame has room to draw them larger than their smallest size, the open settings preview's samples included, and an open settings window follows a roster change without a revisit.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local MODULE = "GroupFrames"
-- Each size, the frame region it sizes and the setting that shows that region. Group Frames caps a pinned icon at the
-- frame's pin room (Style.PinRoom), so a slider whose smallest size already fills the room changes nothing.
local SIZES = {
	{ key = "reminders.size", region = "reminder" },
	{ key = "dispel.iconSize", region = "typeIcon" },
	{ key = "icons.combatSize", region = "combatIcon" },
}
local PROFILE = { icons = { combat = true }, dispel = { icon = "TOPLEFT" }, reminders = { place = "TOPRIGHT" } }

-- Sizes(env, ns, region) -> each shown frame's drawn size of that region, keyed by unit, and how many frames drew it.
-- The dispel type texture belongs to the engine's aura slot, whose size the stub keeps secret; the test reads through.
local function Sizes(env, ns, region)
	local out, count = {}, 0
	ns.Unit.ForEach(function(f)
		local r = f[region]
		if f.parts and f:IsVisible() and r then
			local width = r:GetWidth()
			out[f.unit] = env.issecretvalue(width) and env.Reveal(width) or width
			count = count + 1
		end
	end)
	return out, count
end

local function Write(env, K, key, value)
	K.Options.Write(MODULE, key, value)
	env.RunTimers()
end

local problems, acted, dead = {}, {}, {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, kind in ipairs({ "party", "raid" }) do
		local context = style .. " " .. kind
		local env, K, ns = E.Boot(kind, kind == "raid" and E.Raid(10) or E.Party())(Effect.FreshSaved(E.Profile(style, PROFILE)))
		local rows = {}
		for _, entry in ipairs(Effect.Rows(K, MODULE)) do rows[entry.row.key] = entry end
		for _, size in ipairs(SIZES) do
			local entry = assert(rows[size.key], size.key .. " has a settings row")
			local row, before = entry.row, K.Options.Read(MODULE, size.key)
			Write(env, K, size.key, row.min)
			local low, count = Sizes(env, ns, size.region)
			Write(env, K, size.key, row.max)
			local high = Sizes(env, ns, size.region)
			local acts = false
			for unit, width in pairs(low) do acts = acts or high[unit] ~= width end
			Write(env, K, size.key, before)
			if count == 0 then
				problems[#problems + 1] = context .. ": positive control: no shown frame draws " .. size.region
			end
			local shown = Effect.Shown(K, MODULE, entry)
			local want = acts and "shown" or "disabled"
			if shown ~= want then
				problems[#problems + 1] = context .. ": " .. size.key .. " is " .. shown .. " where writing " .. row.min .. " then " .. row.max .. (acts and " resizes" or " resizes nothing")
			end
			if acts then acted[context] = true else dead[context] = true end
		end
		assert(#env._errors == 0 and K.ErrorCount() == 0, context .. ": " .. tostring(env._errors[1]))
	end
end
-- Positive controls: Medallions party bars are shorter than every smallest size (Codex round 1 #23), and Frames party
-- bars leave room above it, so both outcomes are measured.
if not dead["medallions party"] then problems[#problems + 1] = "positive control: every size resizes on Medallions party frames" end
if not acted["frames party"] then problems[#problems + 1] = "positive control: no size resizes on Frames party frames" end

-- The settings window's own frames count too (round 5). In a party under Medallions the live bars have no room, but
-- the open Group Frames page's preview draws its raid samples with room, so each size resizes the preview and its row
-- must take input. You know Power Word: Fortitude, so the preview's healer sample shows the missing buff; the preview
-- draws the dispel type icon as sampleType.
local H = dofile("Tools/regression/groupframes_r3a.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local SAMPLE_REGION = { reminder = "reminder", typeIcon = "sampleType", combatIcon = "combatIcon" }

local function OpenWindow()
	local env, K, ns = H.G.New({ saved = Effect.FreshSaved(E.Profile("medallions", PROFILE)), setup = function(e)
		e.SetCallLog(false)
		H.setup(e)
		e.C_AddOns = { LoadAddOn = function(name)
			if name == "KstyleUI_Options" and not e._addons[name] then Load(O.Files(), e) end
			return true
		end }
	end })
	H.G.SetRoster(env, "party", E.Party())
	env.RunTimers()
	return env, K, ns
end

local function SampleSizes(preview, region)
	local out = {}
	for _, list in ipairs({ preview.partyFrames, preview.raidFrames }) do
		for _, f in ipairs(list) do
			local r = f[region]
			if f.parts and f:IsVisible() and r and r:IsVisible() then out[#out + 1] = r:GetWidth() end
		end
	end
	return out
end

do
	local env, K, ns = OpenWindow()
	assert(K.Options.Open({ page = MODULE, module = MODULE, key = "icons.combatSize" }))
	env.RunTimers()
	local preview = assert(ns.Preview.live, "the Group Frames page shows its preview")
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do rows[entry.row.key] = entry end
	for _, size in ipairs(SIZES) do
		local entry, region = rows[size.key], SAMPLE_REGION[size.region]
		local before = K.Options.Read(MODULE, size.key)
		Write(env, K, size.key, entry.row.min)
		preview:Refresh()
		local low = SampleSizes(preview, region)
		Write(env, K, size.key, entry.row.max)
		preview:Refresh()
		local high = SampleSizes(preview, region)
		Write(env, K, size.key, before)
		preview:Refresh()
		local acts = false
		for i, width in ipairs(low) do acts = acts or high[i] ~= width end
		local context = "medallions party with the Group Frames page open: " .. size.key
		if not acts then
			problems[#problems + 1] = context .. ": positive control: the preview's samples draw " .. region .. " at one size (" .. #low .. " drawn)"
		end
		local shown = Effect.Shown(K, MODULE, entry)
		if shown ~= "shown" then problems[#problems + 1] = context .. " is " .. shown .. " while it resizes the preview's samples" end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- A roster change refreshes an open settings window's rows (round 5): with Combat icon size listed in search results,
-- where no preview draws, the live party bars keep it greyed; joining a raid of ten, whose tiles have room, enables the
-- slider in the open window without revisiting it.
do
	local env, K = OpenWindow()
	assert(K.Options.Open("General"))
	env.RunTimers()
	local window = env._addons.KstyleUI_Options.Window
	local search = window.Parts().search
	search:SetText(K.L["Combat icon size"])
	search:GetScript("OnTextChanged")(search, true)
	env.RunTimers()
	local function Slider()
		for _, row in ipairs(window.Parts().content.rows) do
			if row:IsVisible() and row.item and row.item.key == "icons.combatSize" then return row.controls.slider end
		end
	end
	local slider = Slider()
	if not slider then
		problems[#problems + 1] = "positive control: the search lists no Combat icon size slider"
	else
		if slider:IsEnabled() then problems[#problems + 1] = "positive control: in a party under Medallions the listed Combat icon size takes input" end
		H.G.SetRoster(env, "raid", E.Raid(10))
		env.RunTimers()
		slider = Slider()
		if not (slider and slider:IsEnabled()) then
			problems[#problems + 1] = "after joining a raid of ten, the open window's Combat icon size slider is " .. (slider and "still greyed" or "gone")
		end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames pinned icon sizes grey where they cannot act ok")
