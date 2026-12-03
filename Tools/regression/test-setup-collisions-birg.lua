-- test-setup-collisions-birg.lua: test-setup-collisions.lua's whole check run for the Birg layout alone (COLLISION_NAMES), in its own file so neither stays over its CPU budget: Birg's element rects, story slot and quest card on every aspect, every bar placed, nothing off screen or overlapping, the boss column and the aura rows at their full footprints.
rawset(_G, "COLLISION_NAMES", { "Birg" })
-- SPEC section 6: Birg's possess bar stands at TOPLEFT 950, -17, beside its raid frames.
rawset(_G, "COLLISION_POSSESS_LEFT", 950)
-- Birg's places stand round a free crest and the split row its bundle writes (rows 1, 3 and 19 are structural), so the
-- core environment wears the bundle as the render scene does (Tools/render/scenes/hud.lua, Hud.Bundle).
rawset(_G, "COLLISION_BOOT", function(_, K)
	dofile("Tools/render/scenes/hud.lua").Bundle(K, "Birg")
end)
dofile("Tools/regression/test-setup-collisions.lua")
