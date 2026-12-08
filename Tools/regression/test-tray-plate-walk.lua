-- test-tray-plate-walk.lua: seeded random walks over everything the Medallions cooldown tray and the bare dock's plate read (DC-20261207-9). Each step switches one input: combat, the interface shown, Tray frame, Tray statues, the Cooldowns module, the HUD style, Plates behind the dock, the Data bar, the Data Bars module, its placement, the experience bar, its caption, or a wider gold readout. After every step the tray stands exactly when it should and publishes it; the plate stands under the clock exactly when the tray, a bare docked data bar and both modules allow it (out of combat; in combat it is at least gone with the tray); nothing shown is left undrawn; a step with the tray down before and after does no plate work; and no Lua error is raised.
local Lib = dofile("Tools/regression/tray_plate_lib.lua")

local SEEDS, STEPS = { 3, 8, 13 }, 140

-- A small seeded generator, so a seed walks the same steps on every platform.
local function Generator(seed)
	local state = seed
	return function(n)
		state = state * 16807 % 2147483647
		return state % n + 1
	end
end

local function Walk(seed)
	-- Odd seeds start with Tray frame off, so the plate is first built somewhere along the walk.
	local framed = seed % 2 == 0
	local view = Lib.New({ framed = framed })
	local env, K, game = view.env, view.K, view.game
	local money = game.money
	local state = {
		combat = false, ui = true, tray = framed, statues = true, cooldowns = true, medallions = true,
		plates = false, bar = true, databars = true, dock = true, xp = true, caption = true, wide = false,
	}
	local function DataBars(key, value) K.Options.Write("DataBars", key, value) end
	local ACTIONS = {
		{ "combat", function(v) env.SetCombat(v) end },
		{ "ui", function(v) env.UIParent:SetShown(v) end },
		{ "tray", function(v) K.Options.Write("Cooldowns", "utility.frame", v) end },
		{ "statues", function(v) K.Options.Write("Cooldowns", "utility.statues", v) end },
		{ "cooldowns", function(v) K.Options.Write("Cooldowns", "enabled", v) end },
		{ "medallions", function(v) K.Options.Write("HudStyle", "style", v and "medallions" or "frames") end },
		{ "plates", function(v) DataBars("strip.plates", v) end },
		{ "bar", function(v) DataBars("strip.enabled", v) end },
		{ "databars", function(v) DataBars("enabled", v) end },
		{ "dock", function(v) DataBars("strip.placement", v and "dock" or "rail") end },
		{ "xp", function(v)
			game.xpDisabled = not v
			env.FireEvent(v and "ENABLE_XP_GAIN" or "DISABLE_XP_GAIN")
		end },
		{ "caption", function(v) DataBars("xp.caption", v) end },
		{ "wide", function(v)
			game.money = v and money + 987654321 or money
			env.FireEvent("PLAYER_MONEY")
		end },
	}
	local Next, history, failures = Generator(seed), {}, {}
	local function Check(step, work, trayBefore)
		local problems = {}
		local function Problem(text) problems[#problems + 1] = text end
		local tray = K.Modules.IsRunning("Cooldowns") and K.HudStyle.Current() == "medallions" and state.tray
		local published = K.Setup.Layouts.TrayFramed()
		if published ~= (tray == true) then Problem("the tray publishes " .. tostring(published) .. ", stands " .. tostring(tray)) end
		local body, caps, row = Lib.TrayPieces(view)
		local bodyShown, bodyDrawn = Lib.Count(body)
		local capsShown, capsDrawn = Lib.Count(caps)
		local draws = tray and state.ui and row and row.holder:IsVisible()
		local wantBody, wantCaps = draws and 4 or 0, draws and state.statues and 2 or 0
		if bodyShown ~= wantBody or capsShown ~= wantCaps then
			Problem(string.format("tray body %d of %d, statues %d of %d", bodyShown, wantBody, capsShown, wantCaps))
		end
		if bodyDrawn ~= bodyShown or capsDrawn ~= capsShown then Problem("a tray piece shows undrawn") end
		local plateShown, plateDrawn = Lib.Count(Lib.PlatePieces(view))
		if plateDrawn ~= plateShown then Problem(plateShown - plateDrawn .. " plate pieces show undrawn") end
		local stands = published and state.databars and state.bar and not state.plates and state.medallions and state.dock and state.ui
		if not state.combat and plateShown ~= (stands and 3 or 0) then
			Problem("the plate shows " .. plateShown .. " pieces, should " .. (stands and "stand" or "be gone"))
		end
		if state.combat and not published and plateShown > 0 then Problem("the plate outlives the tray in combat") end
		if not trayBefore and not published and next(work) then Problem("plate work with the tray down: " .. Lib.List(work)) end
		if #env._errors > 0 or K.ErrorCount() > 0 then Problem("Lua error: " .. tostring(env._errors[1] or K.ErrorCount())) end
		if #problems > 0 then
			failures[#failures + 1] = string.format("seed %d step %d after [%s]: %s", seed, step,
				table.concat(history, " ", math.max(1, #history - 6)), table.concat(problems, "; "))
		end
	end
	Check(0, {}, true)
	for step = 1, STEPS do
		local action = ACTIONS[Next(#ACTIONS)]
		local key = action[1]
		state[key] = not state[key]
		history[#history + 1] = key .. "=" .. tostring(state[key])
		local trayBefore = K.Setup.Layouts.TrayFramed()
		local work = Lib.Watch(view, function()
			action[2](state[key])
			view.Settle()
		end)
		Check(step, work, trayBefore)
		if #failures >= 3 then break end
	end
	return failures
end

local all = {}
for _, seed in ipairs(SEEDS) do
	for _, failure in ipairs(Walk(seed)) do all[#all + 1] = failure end
end
assert(#all == 0, #all .. " failing steps:\n" .. table.concat(all, "\n"))
print("ok - the tray and the plate follow every input over " .. #SEEDS * STEPS .. " random steps")
