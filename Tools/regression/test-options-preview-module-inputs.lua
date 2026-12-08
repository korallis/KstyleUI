-- test-options-preview-module-inputs.lua: a module's preview follows what it draws from outside its own settings (DC-20261207-9). The Cooldowns preview's tray follows the HUD style both ways, as the live tray does; with Glows only in combat its ready and proc glows light as combat starts and go as it ends, with the live tray's and before any timer, whichever of the window's and the preview's combat handlers runs first; the Minimap preview's clock follows the Data bar, which takes the clock while it shows, switched directly and from a search. Each time the preview matches a fresh open of the page.
local C = dofile("Tools/regression/cooldowns_env.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = O.W

-- The live preview and a fresh open of the same page agree on what it shows.
local function Fresh(view, label)
	local live = Lib.Content(view.pane)
	view.Fresh()
	assert(Lib.Content(view.pane) == live, label .. ": the preview differs from a fresh open")
end

-- Cooldowns: eight utility spells under the tray, glowing essential icons, Glows only in combat.
do
	local sample = C.Sample()
	for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = C.CATEGORY.Utility } end
	local saved = {
		version = 42,
		profiles = { Default = { Cooldowns = {
			enabled = true, path = "mirror", glowsInCombat = true,
			utility = { onlyCooling = true, frame = true, columns = 8, rows = 1, growth = "left" },
			essential = { readyGlow = true, procGlow = true, onlyCooling = false },
		} } },
		characters = {},
	}
	local env, K, cooldowns = C.New({ saved = saved, cooldowns = sample, setup = function(e)
		e.SetCallLog(false)
		C.Game(e)
		e.C_AddOns = e.C_AddOns or {}
		e.C_AddOns.LoadAddOn = function(name)
			if name == "KstyleUI_Options" and not e._addons[name] then Load(O.Files(), e) end
			return true
		end
	end })
	K.Options.Open("Cooldowns")
	local view = Lib.Attach(env, K)
	view.Settle()
	local frame = view.pane.current
	assert(frame and view.pane:IsVisible(), "Cooldowns shows its preview")
	local function Tray(row)
		return row and row.tray and row.tray:IsVisible() or false
	end
	for _, style in ipairs({ "frames", "medallions", "frames", "medallions" }) do
		K.Options.Write("HudStyle", "style", style)
		view.Settle()
		local live = Tray(cooldowns.Mirror.Row("utility"))
		assert(live == (style == "medallions"), "the live tray stands only under Medallions")
		assert(Tray(frame.rows.utility) == live, "the preview's tray follows the HUD style " .. style .. " as the live tray does")
		Fresh(view, "the HUD style " .. style)
	end
	-- Glows(playing) -> whether the ready and proc glows show. The ready glow fades in as it starts and out as it stops,
	-- so as combat changes it is read by whether it plays, and once the timers have run by whether it shows.
	local function Glows(playing)
		local icons = frame.rows.essential.icons
		local proc, ready = rawget(icons[4], "lumenGlow"), icons[2].readyGlow
		return playing and ready:IsPlaying() or not playing and ready.holder:IsVisible(), proc ~= nil and proc:IsVisible()
	end
	local ready, proc = Glows()
	assert(not ready and not proc, "out of combat the preview shows no glows")
	-- The client gives each event owner its own frame and promises no order between them, so the second pass fires
	-- combat to every frame in the reverse order: the preview's handler before the window's.
	local function CombatListeners()
		local list = {}
		for _, f in ipairs(env._frames) do
			if f._events.PLAYER_REGEN_DISABLED == true then list[#list + 1] = f end
		end
		return list
	end
	local before = CombatListeners()
	for pass = 1, 2 do
		if pass == 2 then
			local frames, n = env._frames, #env._frames
			for i = 1, math.floor(n / 2) do frames[i], frames[n - i + 1] = frames[n - i + 1], frames[i] end
			local after = CombatListeners()
			assert(#after >= 2 and #after == #before, "positive control: the window and the preview both listen for combat, got " .. #after)
			for i, f in ipairs(after) do assert(f == before[#before - i + 1], "positive control: the combat listeners fire in the reverse order") end
		end
		for _, combat in ipairs({ true, false }) do
			local label = (pass == 1 and "in creation order" or "in reverse order")
			env.SetCombat(combat)
			ready, proc = Glows(true)
			assert(ready == combat and proc == combat, "the preview's glows " .. (combat and "light as combat starts" or "go as combat ends") .. ", with the live tray's, before any timer, " .. label)
			view.Settle()
			ready, proc = Glows()
			assert(ready == combat and proc == combat, "the preview's glows " .. (combat and "light on entering" or "go on leaving") .. " combat, " .. label)
			Fresh(view, (combat and "in combat, " or "after combat, ") .. label)
		end
	end
	-- Alt+Z: combat starts, then ends, while the whole UI is hidden. The hidden preview stops listening, and as the UI
	-- returns it shows the glows combat calls for at once, before any timer.
	for _, combat in ipairs({ true, false }) do
		local label = combat and "combat started while the UI was hidden" or "combat ended while the UI was hidden"
		env.UIParent:Hide()
		view.Settle()
		assert(not frame:IsVisible(), label .. ": positive control: the hidden UI hides the preview")
		assert(#CombatListeners() == #before - 1, string.format("%s: the hidden preview stops listening for combat, %d listeners of %d", label, #CombatListeners(), #before))
		env.SetCombat(combat)
		view.Settle()
		env.UIParent:Show()
		ready, proc = Glows(true)
		assert(ready == combat and proc == combat, label .. ": as the UI returns the preview's glows " .. (combat and "light" or "go") .. " at once, before any timer")
		assert(#CombatListeners() == #before, label .. ": the shown preview listens for combat again")
		view.Settle()
		Fresh(view, label)
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(env._errors[1]))
end

-- Minimap: the Data bar takes the clock while it shows; the preview's clock follows it, directly and from a search.
for _, search in ipairs({ false, true }) do
	local view = Lib.Open("Minimap", { before = function(K) K.Options.Write("DataBars", "enabled", true) end })
	local K, frame = view.K, view.pane.current
	local function Clock() return frame.face.clock:IsVisible() end
	assert(K.Setup.Layouts.BarClock() and not Clock(), "with the Data bar showing, the preview has no clock")
	for _, on in ipairs({ false, true, false, true }) do
		if search then
			Lib.Search(view, K.Options.Row("DataBars", "strip.enabled").label)
			W.Click(Lib.Toggle(view, function(item) return item.module == "DataBars" and item.key == "strip.enabled" end))
		else
			K.Options.Write("DataBars", "strip.enabled", on)
		end
		view.Settle()
		local how = (on and "on" or "off") .. (search and " from a search" or "")
		assert(K.Options.Read("DataBars", "strip.enabled") == on, "the Data bar switches " .. how)
		assert(Clock() == not on, "the preview's clock " .. (on and "goes" or "shows") .. " with the Data bar " .. how)
		if search then Lib.Search(view, "") end
		Fresh(view, "the Data bar " .. how)
	end
	assert(#view.env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(view.env._errors[1]))
end

print("ok - module previews follow the HUD style, combat and the Data bar's clock")
