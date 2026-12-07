-- birg_consumables_lib.lua: the Birg layout's consumables bar on the given screens (test-birg-consumables*.lua): picked as setup picks it, with all twelve kinds in the bags, the bar is on and never faded (alpha 1 at rest), and its full grid stands at Birg's own place, on screen and clear of every drawn piece of the unit frames, cooldowns (the tray and its caps), data bars, auras and meters and of bars 1 to 3, pet and stance, Centred and Spread.
local Scene = dofile("Tools/render/scene.lua")

local function Overlap(a, b)
	return a[1] < b[1] + b[3] - 0.01 and b[1] < a[1] + a[3] - 0.01 and a[2] < b[2] + b[4] - 0.01 and b[2] < a[2] + a[4] - 0.01
end

return function(screens)
	local checked = 0
	dofile("Tools/regression/consumables_clearance_lib.lua")("Birg", screens, nil, {
		modules = { "unitframes", "cooldowns", "databars", "auras", "meters" },
		check = function(env, ns, label, rect)
			local K = env.KstyleUI
			assert(K.Layout.Setting("preset") == "Birg" and K.HudStyle.Current() == "medallions", label .. ": Birg is picked, under Medallions")
			assert(K.Options.Read("ActionBars", "consumables.enabled") == true, label .. ": Birg switches the consumables bar on")
			assert(K.Options.Read("ActionBars", "consumables.fade") == false, label .. ": and never fades it")
			local header = ns.Consumables.header
			assert(header:IsShown() and header:GetAlpha() == 1 and header:GetEffectiveAlpha() == 1, label .. ": the bar shows at rest at alpha 1, read " .. tostring(header:GetEffectiveAlpha()))
			local place = K.Setup.Layouts.Place("Birg", "medallions", K.Scale.Aspect(), "consumables.bar")
			local saved = K.Layout.Get("consumables.bar")
			assert(saved and saved.anchor == place.anchor and math.abs(saved.x - place.x) < 0.01 and math.abs(saved.y - place.y) < 0.01,
				label .. ": the bar stands at Birg's own place, " .. place.anchor .. " " .. place.x .. ", " .. place.y)
			for _, key in ipairs({ "bar1", "bar2", "bar3", "pet", "stance" }) do
				local bar = ns.bars[key]
				if bar and bar.header and bar.header:IsShown() then
					local other = { Scene.Rect(env, bar.header) }
					assert(not Overlap(rect, other), label .. ": the consumables bar meets " .. key .. " " .. table.concat(other, ","))
				end
			end
			checked = checked + 1
		end,
	})
	assert(checked == 2 * #screens, "every screen, Centred and Spread, got " .. checked)
	print("ok birg consumables: shown, never faded, at Birg's place and clear of the HUD at " .. #screens .. " screens")
end
