-- test-layout-crest-look.lua: the Crest page's Show the crest choice in the setup's layout (Core/Setup/Layouts.lua), from a player's ask to turn the Medallions crest off entirely or shrink it to a minimal version with the layout reflowing cleanly: on each of the six screens the crest's reach files measure, centred and spread, for every role, Minimal and Light (the flat crest at Minimal's size) narrow the joined gap from 158 to 98 units and Off closes it to the bars' own spacing, bars 1 and 2 moving in by half the difference each; the setup's collision guard (Layouts.Fits) finds nothing off screen and nothing overlapping at the largest size, which is never smaller than Full's; and Minimal or Light while Free to move keeps the ring clear above the bars and lifts the column above the slab as for a full crest, since a lift sized to the smaller ring puts the swing timer on the pet frame at 1280x720.
local C = dofile("Tools/regression/core_env.lua")
local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 2160 } }
local checked = 0
for _, screen in ipairs(SCREENS) do
	local env, K = C.New({ width = screen[1], height = screen[2], fit = true })
	C.Boot(env)
	-- The core environment loads no Crest page; the setup reads only its look and placement, as the render scenes give
	-- them, and Off is the Action Bars switch the Crest page keeps in step.
	K.Store.RegisterDefaults("Crest", { look = "full", placement = "slab", centrepiece = 1, rail = "crest", show = {} })
	local L, aspect = K.Setup.Layouts, K.Scale.Aspect()
	local crest, bars = K.Store.Module("Crest"), K.Store.Module("ActionBars")
	local spacing = select(4, L.ActionBarGrid(aspect, "actionbars.bar1", nil, "medallions"))
	local function Look(look, placement)
		crest.look, crest.placement = look, placement or "slab"
		bars.crest = look ~= "off"
	end
	for _, arrangement in ipairs({ "centred", "spread" }) do
		K.Options.Write("Layout", "arrangement", arrangement)
		local width = arrangement == "centred" and math.min(screen[1], screen[2] * 21 / 9) or screen[1]
		for _, name in ipairs(L.Roles()) do
			K.Options.Write("Layout", "preset", name)
			local enabled = L.Enabled(name)
			enabled["consumables.bar"] = false
			local function Bar(key)
				local place = L.ActionBarPlace(aspect, name, key, "medallions") or L.Place(name, "medallions", aspect, key)
				return place.x
			end
			Look("full", "free")
			local fullLift = L.CrestLift("unitframes.castbar.player")
			Look("full")
			assert(L.HubGap(aspect) == 158, "Full keeps the 158-unit gap")
			local full1, full2 = Bar("actionbars.bar1"), Bar("actionbars.bar2")
			local fullCap = L.ScaleLimit(width, screen[2], name, enabled, "medallions")
			for _, case in ipairs({ { "minimal", nil, 98 }, { "light", nil, 98 }, { "off", nil, spacing }, { "minimal", "free", spacing }, { "light", "free", spacing } }) do
				Look(case[1], case[2])
				local label = string.format("%s %s%s %dx%d %s", name, case[1], case[2] and " and Free" or "", screen[1], screen[2], arrangement)
				assert(math.abs(L.HubGap(aspect) - case[3]) < 1e-9, label .. ": the joined gap is " .. case[3] .. " units, got " .. L.HubGap(aspect))
				local shift = (158 - case[3]) / 2
				assert(math.abs(Bar("actionbars.bar1") - (full1 + shift)) < 1e-6 and math.abs(Bar("actionbars.bar2") - (full2 - shift)) < 1e-6, label .. ": bars 1 and 2 each move in by half the gap they lose")
				local cap, fits = L.ScaleLimit(width, screen[2], name, enabled, "medallions")
				assert(fits(cap), label .. ": the setup's collision guard fits every element and the crest at the largest size")
				assert(cap >= fullCap - 1e-9, string.format("%s: the largest size %.4f is never smaller than Full's %.4f", label, cap, fullCap))
				assert(L.Fits(name, width, screen[2], cap, enabled, L.Positions(name, "medallions", aspect), nil, "medallions"), label .. ": a fresh run of the collision guard fits at that size")
				if case[2] == "free" then
					local place = L.CrestPlace(aspect, name, bars)
					local top = L.Place(name, "medallions", aspect, "actionbars.bar1").y + select(2, L.ActionBarFootprint(aspect, "actionbars.bar1", "medallions"))
					assert(place.y + (L.MEDALLIONS_HUB_GAP - L.MEDALLIONS_RING) / 2 >= top, label .. ": the smaller ring stands clear above the bars")
					assert(fullLift > 0 and L.CrestLift("unitframes.castbar.player") == fullLift, label .. ": the column lifts as for a full Free crest")
				end
				checked = checked + 1
			end
			Look("full")
		end
	end
	C.Logout(env)
end
assert(checked == #SCREENS * 2 * 3 * 5, "every screen, arrangement, role and look is checked")
print("layout crest look ok")
