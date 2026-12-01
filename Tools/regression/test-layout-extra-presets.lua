-- test-layout-extra-presets.lua: Medallions extra layouts fit every role, owner screen and arrangement, including saved positions; Three rows of five keeps the interface at or above 95.0% on 16:9 and as large as the plain slab on wider screens (the approved three-rows-of-five plan).
local C = dofile("Tools/regression/core_env.lua")
local screens = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 }, { 3840, 2160 } }
local checked = 0
for _, screen in ipairs(screens) do
	local env, K = C.New({ width = screen[1], height = screen[2], fit = true })
	C.Boot(env)
	local L = K.Setup.Layouts
	for _, arrangement in ipairs({ "centred", "spread" }) do
		K.Options.Write("Layout", "arrangement", arrangement)
		for _, name in ipairs(L.Names()) do
			K.Options.Write("Layout", "preset", name)
			local plain
			do
				local enabled = L.Enabled(name)
				enabled["consumables.bar"] = false
				plain = L.ScaleLimit(arrangement == "centred" and math.min(screen[1], screen[2] * 21 / 9) or screen[1], screen[2], name, enabled)
			end
			for _, kind in ipairs({ "rows", "beside", "fives" }) do
				local cfg = K.Store.Module("ActionBars")
				local bar1, bar2 = cfg.bar1, cfg.bar2
				cfg.extraBarsApplied = kind
				cfg.bar4, cfg.bar5 = L.ExtraBarsPreset(kind, K.Scale.Aspect()), L.ExtraBarsPreset(kind, K.Scale.Aspect())
				local main = L.ExtraBarsMain(kind, K.Scale.Aspect())
				if main then cfg.bar1, cfg.bar2 = main, L.ExtraBarsMain(kind, K.Scale.Aspect()) end
				local enabled = L.Enabled(name)
				enabled["consumables.bar"] = false
				enabled["actionbars.bar4"], enabled["actionbars.bar5"] = true, true
				local width = arrangement == "centred" and math.min(screen[1], screen[2] * 21 / 9) or screen[1]
				local cap, fits = L.ScaleLimit(width, screen[2], name, enabled)
				local label = name .. " " .. kind .. " " .. screen[1] .. "x" .. screen[2] .. " " .. arrangement
				assert(fits(cap), label .. ": default overlap guard must fit")
				if kind == "beside" and name == "DPS" then assert(fits(0.9375), label .. ": D must not shrink the usual DPS HUD") end
				if kind == "fives" then
					local size = cap
					if K.Scale.Aspect() == "16:9" then
						assert(size >= 0.9495, label .. ": orb-height buttons keep the interface at 95.0% or more, got " .. size)
					else
						assert(math.abs(cap - plain) < 1e-3, label .. ": wide screens keep the plain slab's interface size " .. plain .. ", got " .. cap)
					end
					local player, castbar = L.Place(name, "medallions", K.Scale.Aspect(), "unitframes.player"), L.Place(name, "medallions", K.Scale.Aspect(), "unitframes.castbar.player")
					local text = L.Place(name, "medallions", K.Scale.Aspect(), "combattext.player")
					local top = L.Place(name, "medallions", K.Scale.Aspect(), "actionbars.bar4").y + select(2, L.ActionBarFootprint(K.Scale.Aspect(), "actionbars.bar4", "medallions"))
					assert(player.y > top and castbar.y > top, label .. ": the unit frames and cast bars lift above the top row")
					cfg.extraBarsApplied, cfg.bar1, cfg.bar2 = "off", bar1, bar2
					local still = L.Place(name, "medallions", K.Scale.Aspect(), "combattext.player")
					local plainPlayer, plainCast = L.Place(name, "medallions", K.Scale.Aspect(), "unitframes.player"), L.Place(name, "medallions", K.Scale.Aspect(), "unitframes.castbar.player")
					local plainRows = { essential = L.Place(name, "medallions", K.Scale.Aspect(), "cooldowns.essential"), utility = L.Place(name, "medallions", K.Scale.Aspect(), "cooldowns.utility") }
					local plainTop = L.Place(name, "medallions", K.Scale.Aspect(), "actionbars.bar1").y + select(2, L.ActionBarFootprint(K.Scale.Aspect(), "actionbars.bar1", "medallions"))
					cfg.extraBarsApplied, cfg.bar1, cfg.bar2 = kind, main, L.ExtraBarsMain(kind, K.Scale.Aspect())
					local added = top - plainTop
					assert(math.abs(castbar.y - plainCast.y - added) < 0.01, label .. ": the cast bar lifts by the block's added height " .. added .. ", got " .. (castbar.y - plainCast.y))
					assert(math.abs(player.y - plainPlayer.y - added - 2) < 0.01, label .. ": the unit frames lift by the block's added height and the usual 2 px clearance, got " .. (player.y - plainPlayer.y))
					for row, plainRow in pairs(plainRows) do
						local lifted = L.Place(name, "medallions", K.Scale.Aspect(), "cooldowns." .. row)
						assert(math.abs(lifted.y - plainRow.y - added) < 0.01, label .. ": the " .. row .. " cooldown row lifts by the block's added height " .. added .. ", got " .. (lifted.y - plainRow.y))
					end
					assert(text.y == still.y, label .. ": combat text stays where it was")
				end
				local at = L.Positions(name, "medallions", K.Scale.Aspect())
				local positions = K.Store.Layout()
				for _, key in ipairs({ "actionbars.bar4", "actionbars.bar5" }) do
					local p = at[key]
					positions["medallions:" .. key] = { anchor = p.anchor, x = p.x, y = p.y + 1 }
					at[key] = positions["medallions:" .. key]
				end
				assert(L.Fits(name, width, screen[2], cap * 0.99, enabled, at), label .. ": safe saved positions must fit")
				local oldChat = { anchor = "TOPLEFT", x = 24, y = -200 }
				positions["chat.main"] = oldChat
				K.Callbacks.Fire("ProfileChanged")
				assert(positions["chat.main"] == oldChat, "a saved chat position is never written")
				local styled = L.Style(name, "chat.main")
				assert(not styled, "a saved chat position keeps its usual layout scope")
				positions["chat.main"] = nil
				at["actionbars.bar4"] = { anchor = "BOTTOM", x = 0, y = at["actionbars.bar1"].y }
				assert(not L.Fits(name, width, screen[2], cap, enabled, at), label .. ": saved bar on the hub must fail")
				cfg.extraBarsApplied = "off"
				cfg.bar1, cfg.bar2 = bar1, bar2
				positions["medallions:actionbars.bar4"], positions["medallions:actionbars.bar5"] = nil, nil
				checked = checked + 1
			end
		end
	end
	assert(#env._errors == 0, tostring(env._errors[1]))
	collectgarbage("collect")
end
print("ok layout extra presets: " .. checked .. " role, layout, screen and arrangement cases")
