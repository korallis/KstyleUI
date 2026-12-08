-- test-actionbars-text-first-load.lua: a fresh load draws the action bars' text and countdowns as the same choice made live does, under both HUD styles: Quieter cooldowns off restyles every button, whose text a fresh load sized before its bar was registered, and Readable countdowns off swaps each countdown's formatter, which a fresh load never set. Each row is judged against a fresh load with its value, with the count text's font as the sibling that shows a text change is seen. The scene is the bar text tests' (actionbars_text_lib.lua): bar 1 holds a stack of water, whose count draws, and Arcane Power cooling after a cast, whose countdown runs, with its keys bound; before, these rows were judged only on blank counts and idle countdowns.
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local Text = dofile("Tools/regression/actionbars_text_lib.lua")

local MODULE = "ActionBars"
local KEYS = { "quietCooldown", "readableCountdown" }

-- resolved: under Frames, Widgets.Reanchor replays a corner bracket's anchor on a fresh load with nil offsets, the
-- same point the live load set without them.
local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	results[#results + 1] = Effect.Judge({
		module = MODULE, resolved = true, label = "Bar text under " .. style, boot = Text.Boot, show = Text.Show,
		profile = { HudStyle = { style = style } }, control = "text.count.font", keys = KEYS,
	})
end
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, KEYS))
print("test-actionbars-text-first-load: ok")
