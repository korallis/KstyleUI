-- test-layout-crest-free.lua: with the Crest page's Free to move placement, every role's Medallions layout with the upper bars in rows and in three rows of five fits each of the six screens the crest's reach files measure (1280x720, 1920x1080, 2560x1080, 2560x1440, 3440x1440 and 3840x2160), centred and spread: the setup's collision guard (Layouts.Fits) finds nothing off screen and nothing overlapping, the crest's own ring included, at the largest interface size it allows, and the Free crest stands clear above the top upper row; without upper bars and with bars 1 and 2 at Button size 64, where the unit frames also lift clear of the larger bars, the same guard finds nothing overlapping, from the owner's ask to "move the orb, detatch it from actionbars". test-layout-extra-presets.lua owns the same layouts with the crest in the slab.
local C = dofile("Tools/regression/core_env.lua")
local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 2160 } }
local checked = 0
for _, screen in ipairs(SCREENS) do
	local env, K = C.New({ width = screen[1], height = screen[2], fit = true })
	C.Boot(env)
	-- The core environment loads no Crest page; the setup reads only its placement, as the render scenes give it.
	K.Store.RegisterDefaults("Crest", { placement = "slab", centrepiece = 1, rail = "crest", show = {} })
	K.Store.Module("Crest").placement = "free"
	local L, aspect = K.Setup.Layouts, K.Scale.Aspect()
	for _, arrangement in ipairs({ "centred", "spread" }) do
		K.Options.Write("Layout", "arrangement", arrangement)
		local width = arrangement == "centred" and math.min(screen[1], screen[2] * 21 / 9) or screen[1]
		for _, name in ipairs(L.Names()) do
			K.Options.Write("Layout", "preset", name)
			for _, kind in ipairs({ "rows", "fives" }) do
				local cfg = K.Store.Module("ActionBars")
				local bar1, bar2 = cfg.bar1, cfg.bar2
				cfg.extraBarsApplied = kind
				cfg.bar4, cfg.bar5 = L.ExtraBarsPreset(kind, aspect), L.ExtraBarsPreset(kind, aspect)
				local main = L.ExtraBarsMain(kind, aspect)
				if main then cfg.bar1, cfg.bar2 = main, L.ExtraBarsMain(kind, aspect) end
				local label = string.format("%s %s %dx%d %s", name, kind, screen[1], screen[2], arrangement)
				assert(L.CrestFree(cfg), label .. ": the crest is Free to move on the joined slab")
				local enabled = L.Enabled(name)
				enabled["consumables.bar"] = false
				enabled["actionbars.bar4"], enabled["actionbars.bar5"] = true, true
				local cap, fits = L.ScaleLimit(width, screen[2], name, enabled, "medallions")
				assert(fits(cap), label .. ": the setup's collision guard fits every element and the Free crest at the largest size")
				assert(L.Fits(name, width, screen[2], cap * 0.99, enabled, L.Positions(name, "medallions", aspect), nil, "medallions"), label .. ": live placement fits just under the largest size")
				local crest = L.CrestPlace(aspect, name, cfg)
				local top = L.Place(name, "medallions", aspect, "actionbars.bar4").y + select(2, L.ActionBarFootprint(aspect, "actionbars.bar4", "medallions"))
				local ring = L.MEDALLIONS_RING
				assert(crest.y + L.MEDALLIONS_HUB_GAP / 2 - ring / 2 >= top, string.format("%s: the Free crest's ring (bottom %.1f) stands above the top upper row (%.1f)", label, crest.y + L.MEDALLIONS_HUB_GAP / 2 - ring / 2, top))
				cfg.extraBarsApplied, cfg.bar1, cfg.bar2 = "off", bar1, bar2
				checked = checked + 1
			end
			-- Without upper bars and with bars 1 and 2 joined at Button size 64, the unit frames' lift clear of the larger bars
			-- runs beside the Free crest's column lift, and the two add up.
			local cfg = K.Store.Module("ActionBars")
			local enabledBefore, bar1, bar2 = cfg.enabled, cfg.bar1, cfg.bar2
			cfg.enabled, cfg.bar1, cfg.bar2 = true, { size = 64 }, { size = 64 }
			local label = string.format("%s without upper bars at Button size 64 %dx%d %s", name, screen[1], screen[2], arrangement)
			local column = L.CrestLift("unitframes.castbar.player")
			assert(column > 0 and L.BarLift(aspect, "unitframes.castbar.player", "medallions") > column, label .. ": the frames' lift for the larger bars runs on top of the Free crest's column lift")
			local enabled = L.Enabled(name)
			enabled["consumables.bar"] = false
			local cap, fits = L.ScaleLimit(width, screen[2], name, enabled, "medallions")
			assert(fits(cap), label .. ": the setup's collision guard fits every element and the Free crest at the largest size")
			cfg.enabled, cfg.bar1, cfg.bar2 = enabledBefore, bar1, bar2
			checked = checked + 1
		end
	end
	C.Logout(env)
end
assert(checked == #SCREENS * 2 * 3 * 3, "every screen, arrangement, role and upper-row preset is checked")
print("layout crest free ok")
