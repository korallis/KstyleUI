-- test-actionbars-layout-live.lua: a layout written live draws the bar buttons as a fresh load with it does, under both HUD styles: joining or splitting the slab and the extra bars' layout re-dress each button's socket, whose icon inset follows the layout, a countdown placed and set back to its default returns to the icon's centre, where the slot puts it, and a count placed and set back keeps the right justification a fresh load gives it. Each row is judged against a fresh load with its value, with the count text's font as the sibling that shows a text change is seen. The scene is the bar text tests' (actionbars_text_lib.lua): bar 1 holds a stack of water, whose count draws, and Arcane Power cooling after a cast, whose countdown runs, with its keys bound; before, these rows were judged only on blank counts and idle countdowns.
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local Text = dofile("Tools/regression/actionbars_text_lib.lua")

local MODULE = "ActionBars"
local KEYS = { "slab", "extraBarsLayout", "bar1.placement.count.anchor", "bar1.placement.cooldown.anchor" }

local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	results[#results + 1] = Effect.Judge({
		module = MODULE, resolved = true, label = "Bar layout under " .. style, boot = Text.Boot, show = Text.Show,
		profile = { HudStyle = { style = style } }, control = "text.count.font", keys = KEYS,
	})
end
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, { "bar1.placement.count.anchor", "bar1.placement.cooldown.anchor" }))
print("test-actionbars-layout-live: ok")
