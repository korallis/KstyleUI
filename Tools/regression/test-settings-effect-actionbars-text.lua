-- test-settings-effect-actionbars-text.lua: the bar text rows show only where they can act. Readable countdowns sizes and outlines every countdown itself (Slab.TextSize and Slab.TextFlags; its help: "Centres outlined timers"), so Cooldown text size and outline hide while it is on and act once it is off; Medallions fixes the key labels' size and outline, so Keybind text size and outline hide there and act under Frames. The count text's font is the sibling that shows a text change is seen in every context.
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "ActionBars"
local COOLDOWN = { "text.cooldown.size", "text.cooldown.outline" }
local HOTKEY = { "text.hotkey.size", "text.hotkey.outline" }
local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }

-- Boot(saved) -> env, K: an Arcane mage logs in and fights once, as the rail tests boot.
local function Boot(saved)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = saved, before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
	end })
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	return env, K
end

local function Keys(...)
	local keys = {}
	for _, list in ipairs({ ... }) do
		for _, key in ipairs(list) do keys[#keys + 1] = key end
	end
	return keys
end

-- CONTEXTS: style, Readable countdowns, and the rows that must hide there.
local CONTEXTS = {
	{ "medallions", true, Keys(COOLDOWN, HOTKEY) },
	{ "frames", true, COOLDOWN },
	{ "medallions", false, HOTKEY },
	{ "frames", false, {} },
}

-- Values(row, original, key): every row's own values, but Cooldown text size tries only a size above the slab's text
-- floor: under Medallions every countdown size below it draws at the floor, by design, so a smaller one shows nothing.
local function Values(row, original, key)
	if key == "text.cooldown.size" then return { original + 10 } end
	return Effect.Values(row, original, key)
end

local results = {}
for _, c in ipairs(CONTEXTS) do
	local style, readable, hidden = c[1], c[2], {}
	for _, key in ipairs(c[3]) do hidden[key] = true end
	local result = Effect.Judge({
		module = MODULE, resolved = true, boot = Boot, control = "text.count.font", keys = Keys(COOLDOWN, HOTKEY),
		label = "Bar text under " .. style .. ", Readable countdowns " .. (readable and "on" or "off"),
		profile = { HudStyle = { style = style }, ActionBars = { readableCountdown = readable } }, values = Values,
	})
	for _, verdict in ipairs(result.rows) do
		local want = hidden[verdict.key] and "hidden" or "shown"
		if verdict.shown ~= want then
			result.problems[#result.problems + 1] = result.label .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not " .. want
		end
	end
	results[#results + 1] = result
end
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, Keys(COOLDOWN, HOTKEY)))
print("test-settings-effect-actionbars-text: ok")
