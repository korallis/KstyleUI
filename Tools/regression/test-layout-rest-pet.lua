-- test-layout-rest-pet.lua: the clean screen's Pet frame panel (Rest panels.pet, off by default; the Birg bundle turns it on). With every default, Rest.Level returns exactly what it returned before the panel existed, for every panel key, every secondary key and keys in neither, through rest, combat, the leave-combat dim, a hover, a target and the switch; with the panel off, every alpha tween the rests start, for every layout under both HUD styles, is the one they started before the panel existed, so the pet keeps only the dim's own fall and rise; on, the pet rests with the player at the rest opacity, takes the lower of that and the leave-combat dim, wakes with the rest, and joins or leaves the rest at once when its frame is switched on or off in Unit Frames while the panels rest; switched off while the HUD is awake, the panel lets the pet go at once, so the next rest starts no tween of its own on it; and the clean screen listens for LayoutChanged only while the panel is on with the panels fading, so with every default moving an element reaches no clean screen listener, as on staging.
local W = dofile("Tools/regression/widget_env.lua")
local FX = dofile("Tools/regression/effects_env.lua")

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-3
end

-- New() -> env, K, frames, keys: the Medallions core with a frame registered under every panel key, every secondary key and a few others.
local function New()
	local env, K = W.New({
		setup = function(e)
			FX.Install(e)
			e.UnitPowerType = function() return 0, "MANA" end
		end,
	})
	local Rest = K.Layout.Rest
	local keys, seen = {}, {}
	local function Add(key)
		if not seen[key] then
			seen[key] = true
			keys[#keys + 1] = key
		end
	end
	for _, panel in ipairs(Rest.ORDER) do
		for _, key in ipairs(Rest.PANELS[panel]) do Add(key) end
	end
	for _, key in ipairs(Rest.KEYS) do Add(key) end
	for _, key in ipairs({ "unitframes.target", "minimap.main", "chat.main" }) do Add(key) end
	local frames = {}
	for i, key in ipairs(keys) do
		local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
		frame:SetSize(40, 20)
		K.Layout.Register(frame, key, { anchor = "BOTTOMLEFT", x = 10 + (i % 20) * 45, y = 10 + math.floor(i / 20) * 30 }, { label = key })
		frame.child = env.CreateFrame("Button", nil, frame)
		frames[key] = frame
	end
	W.Settle(env)
	return env, K, frames, keys
end

-- Before(Rest, key, hovered) -> the level the clean screen gave a key before step 32: the secondary dim wins outright, then a
-- member of a switched-on panel that is not hovered rests at the opacity. With the defaults this is the oracle every key must match.
local function Before(K, key, hovered)
	local Rest = K.Layout.Rest
	local s = K.Store.Module("Rest")
	for _, secondary in ipairs(Rest.KEYS) do
		if secondary == key and Rest.Resting() then
			return Rest.ALPHA
		end
	end
	if Rest.Quiet() and s.enabled == true then
		for panel, list in pairs(Rest.PANELS) do
			for _, member in ipairs(list) do
				if member == key and s.panels[panel] == true and not hovered[panel] then
					return s.alpha
				end
			end
		end
	end
	return 1
end

local function Same(K, keys, hovered, what)
	for _, key in ipairs(keys) do
		local want, got = Before(K, key, hovered or {}), K.Layout.Rest.Level(key)
		assert(got == want, string.format("%s: %s reads %s, as before %s", what, key, tostring(got), tostring(want)))
	end
end

-- 1. With every default, no key is in a switched-on panel and the secondary dim, and Level is unchanged in every state.
do
	local env, K, frames, keys = New()
	local Rest = K.Layout.Rest
	local s = K.Store.Module("Rest")
	assert(s.panels.pet == false and Rest.defaults.panels.pet == false, "the Pet frame panel is off by default")
	for _, key in ipairs(Rest.KEYS) do
		for panel, list in pairs(Rest.PANELS) do
			for _, member in ipairs(list) do
				assert(member ~= key or s.panels[panel] ~= true, key .. " is both a secondary key and in the switched-on panel " .. panel)
			end
		end
	end
	Same(K, keys, nil, "awake")
	env.RunTimers()
	W.Settle(env)
	assert(Rest.Quiet(), "the panels rest after the delay")
	Same(K, keys, nil, "at rest")
	assert(Rest.Resting() and near(frames["unitframes.pet"]:GetAlpha(), Rest.ALPHA) and near(frames["unitframes.player"]:GetAlpha(), 0.35), "with the defaults the pet keeps only the secondary dim (0.6, which the login also starts) beside the player resting at 0.35")
	env.SetCombat(true)
	Same(K, keys, nil, "in combat")
	env.SetCombat(false)
	Same(K, keys, nil, "just out of combat")
	env.RunTimers()
	W.Settle(env)
	assert(Rest.Resting() and Rest.Quiet(), "after combat the secondary frames dim and the panels rest")
	Same(K, keys, nil, "resting after combat")
	assert(Rest.Level("unitframes.pet") == Rest.ALPHA, "the pet keeps the leave-combat dim alone")
	W.Enter(frames["unitframes.player"].child)
	W.Settle(env)
	Same(K, keys, { player = true }, "the player frame hovered")
	W.Leave(frames["unitframes.player"].child)
	env.RunTimers()
	W.Settle(env)
	Same(K, keys, nil, "the hover gone")
	env.SetTarget(true)
	Same(K, keys, nil, "with a target")
	env.SetTarget(false)
	env.RunTimers()
	W.Settle(env)
	K.Options.Write("Rest", "alpha", 0.7)
	W.Settle(env)
	Same(K, keys, nil, "at a rest opacity over the dim")
	K.Options.Write("Rest", "enabled", false)
	W.Settle(env)
	Same(K, keys, nil, "with the clean screen off")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 2. The Pet frame panel on: the pet rests with the player and takes the lower level.
do
	local env, K, frames = New()
	local Rest = K.Layout.Rest
	K.Options.Write("Rest", "panels.pet", true)
	W.Settle(env)
	local rows = {}
	for _, row in ipairs(K.Options.Get("Rest")) do
		if row.key then rows[row.key] = row end
	end
	assert(rows["panels.pet"] and rows["panels.pet"].type == "toggle", "the Pet frame panel has its row")
	env.RunTimers()
	W.Settle(env)
	assert(Rest.Quiet() and Rest.Resting(), "the panels rest, and the secondary dim the login started holds too")
	assert(Rest.Level("unitframes.pet") == 0.35 and near(frames["unitframes.pet"]:GetAlpha(), 0.35), "the pet takes the lower level, the rest opacity, with the player: " .. frames["unitframes.pet"]:GetAlpha())
	assert(near(frames["unitframes.player"]:GetAlpha(), 0.35), "and the player beside it")
	env.SetCombat(true)
	W.Tick(env, Rest.WAKE + 0.02)
	assert(Rest.Level("unitframes.pet") == 1 and near(frames["unitframes.pet"]:GetAlpha(), K.Layout.Calm.Level("unitframes.pet")), "combat brings the pet back at once")
	env.SetCombat(false)
	env.RunTimers()
	W.Settle(env)
	assert(Rest.Resting() and Rest.Quiet(), "after combat both rests apply")
	assert(Rest.Level("unitframes.pet") == 0.35, "the pet takes the lower of the rest opacity and the leave-combat dim, got " .. Rest.Level("unitframes.pet"))
	assert(Rest.Level("unitframes.focus") == Rest.ALPHA, "another secondary frame keeps the leave-combat dim alone")
	W.Enter(frames["unitframes.pet"].child)
	W.Settle(env)
	assert(Rest.Level("unitframes.pet") == Rest.ALPHA and near(frames["unitframes.player"]:GetAlpha(), 0.35), "a hover lifts the pet's own panel to the leave-combat dim; the player keeps resting")
	W.Leave(frames["unitframes.pet"].child)
	env.RunTimers()
	W.Settle(env)
	assert(Rest.Level("unitframes.pet") == 0.35, "leaving the pet lets it rest again")
	K.Options.Write("Rest", "alpha", 0.8)
	W.Settle(env)
	assert(Rest.Level("unitframes.pet") == Rest.ALPHA, "a rest opacity over the dim leaves the pet at the dim")
	K.Options.Write("Rest", "alpha", 0.35)
	K.Options.Write("Rest", "panels.pet", false)
	W.Settle(env)
	assert(Rest.Level("unitframes.pet") == Rest.ALPHA and near(frames["unitframes.pet"]:GetAlpha(), Rest.ALPHA * K.Layout.Calm.Level("unitframes.pet")), "the panel off gives the pet back the leave-combat dim alone")
	env.SetTarget(true)
	assert(Rest.Level("unitframes.player") == 1, "a target wakes the player")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 3. With the Pet frame panel off, every tween the rests start is the one they started before the panel existed, for
-- every layout under both HUD styles (Birg's bundle turns the panel on; it is switched off here as a player may). The
-- reference is the same journey with the panel set taken back to the four panels before step 32. Codex, step 32 round
-- 1: the clean screen's wake (Rest.WAKE) replaced the leave-combat dim's slower rise (Rest.RISE) on the pet, so at
-- 120 ms into combat it read 1, not 0.90.
local STAGING = { "actionBars", "player", "strip", "cooldowns" }

-- Journey(name, style, staging) -> every alpha tween on a registered frame, as "step key from>to in duration" lines, and
-- the pet's alpha 120 ms into the first combat.
local function Journey(name, style, staging)
	collectgarbage("collect")
	local env, K, frames = New()
	local Rest = K.Layout.Rest
	assert(K.Setup.Apply({ layout = name, hudStyle = style }), "Setup.Apply refused " .. name)
	K.Options.Write("Rest", "panels.pet", false)
	env.RunTimers()
	W.Settle(env)
	if staging then
		Rest.ORDER, Rest.PANELS.pet = STAGING, nil
	end
	local keyOf = {}
	for key, frame in pairs(frames) do keyOf[frame] = key end
	local log, step = {}, "start"
	local tween = K.Motion.Tween
	K.Motion.Tween = function(frame, method, from, to, duration, ...)
		if method == "SetAlpha" and keyOf[frame] then
			log[#log + 1] = string.format("%s %s %.3f>%.3f in %.3f", step, keyOf[frame], from, to, duration)
		end
		return tween(frame, method, from, to, duration, ...)
	end
	local pet = frames["unitframes.pet"]
	step = "rest"
	env.RunTimers()
	W.Settle(env)
	step = "combat"
	env.SetCombat(true)
	W.Tick(env, 0.12)
	local early = pet:GetAlpha()
	W.Settle(env)
	step = "calm"
	env.SetCombat(false)
	env.RunTimers()
	W.Settle(env)
	step = "player hover"
	W.Enter(frames["unitframes.player"].child)
	W.Settle(env)
	W.Leave(frames["unitframes.player"].child)
	env.RunTimers()
	W.Settle(env)
	step = "pet hover"
	W.Enter(pet.child)
	W.Settle(env)
	W.Leave(pet.child)
	env.RunTimers()
	W.Settle(env)
	step = "target"
	env.SetTarget(true)
	W.Settle(env)
	env.SetTarget(false)
	env.RunTimers()
	W.Settle(env)
	step = "pet frame"
	K.Layout.SetLive("unitframes.pet", false)
	env.RunTimers()
	W.Settle(env)
	K.Layout.SetLive("unitframes.pet", true)
	env.RunTimers()
	W.Settle(env)
	step = "regather"
	Rest.Regather()
	W.Settle(env)
	step = "opacity"
	K.Options.Write("Rest", "alpha", 0.5)
	W.Settle(env)
	step = "combat again"
	env.SetCombat(true)
	W.Settle(env)
	env.SetCombat(false)
	env.RunTimers()
	W.Settle(env)
	step = "off"
	K.Options.Write("Rest", "enabled", false)
	W.Settle(env)
	K.Motion.Tween = tween
	assert(#env._errors == 0 and K.ErrorCount() == 0, name .. " " .. style .. ": " .. tostring(env._errors[1]))
	return log, early, K.Effects.Active(), Rest
end

do
	local env, K = New()
	local Layouts = K.Setup.Layouts
	local names = Layouts.Names()
	if Layouts.IsOwn("Birg") then names[#names + 1] = "Birg" end
	local journeys = 0
	for _, name in ipairs(names) do
		local styles = Layouts.StyleFor(name) and { Layouts.StyleFor(name) } or { "medallions", "frames" }
		for _, style in ipairs(styles) do
			local what = name .. " under " .. style
			local log, early, dims, Rest = Journey(name, style, false)
			local want, reference = Journey(name, style, true)
			for i = 1, math.max(#log, #want) do
				assert(log[i] == want[i], string.format("%s: tween %d is %s, before the Pet frame panel %s", what, i, tostring(log[i]), tostring(want[i])))
			end
			assert(early == reference, string.format("%s: 120 ms into combat the pet reads %.3f, as before %.3f", what, early, reference))
			local pet = {}
			for _, line in ipairs(log) do
				if line:find(" unitframes.pet ", 1, true) then pet[#pet + 1] = line end
			end
			local only = dims and {
				string.format("combat unitframes.pet 0.600>1.000 in %.3f", Rest.RISE),
				string.format("calm unitframes.pet 1.000>0.600 in %.3f", Rest.FALL),
				string.format("combat again unitframes.pet 0.600>1.000 in %.3f", Rest.RISE),
				string.format("combat again unitframes.pet 1.000>0.600 in %.3f", Rest.FALL),
			} or {}
			assert(#pet == #only, string.format("%s: the pet takes %d tweens, the leave-combat dim's %d: %s", what, #pet, #only, table.concat(pet, "; ")))
			for i, line in ipairs(only) do
				assert(pet[i] == line, what .. ": the pet's tween " .. i .. " is " .. tostring(pet[i]) .. ", the dim's own " .. line)
			end
			if dims then
				assert(early < 0.99, string.format("%s: 120 ms into combat the pet is still rising on the dim's own %.2f s, at %.3f", what, Rest.RISE, early))
			end
			journeys = journeys + 1
		end
	end
	assert(journeys >= 7, "every layout under both HUD styles, got " .. journeys)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 4. The Pet frame panel on, the pet frame switched on or off in Unit Frames while the panels rest: the pet joins or
-- leaves the rest at once. Codex, step 32 round 1: switched on at rest, the shown pet kept the dim's 0.6 beside the
-- player's 0.35 until a combat came and went.
do
	collectgarbage("collect")
	local U = dofile("Tools/regression/unitframes_env.lua")
	local env, K, ns = U.New({ setup = function(e)
		local me = e._units.player
		me.power = me.powerMax
	end })
	U.SetUnit(env, "pet", { name = "Zabnik", level = 38, health = 100, healthMax = 100, reaction = 5 })
	local Rest = K.Layout.Rest
	K.Options.Write("UnitFrames", "pet.enabled", false)
	K.Options.Write("Rest", "panels.pet", true)
	env.RunTimers()
	U.W.Settle(env)
	local holder = K.Layout.Element("unitframes.pet").frame
	local player = K.Layout.Element("unitframes.player").frame
	local button = ns.Frames.Get("pet").views[1].button
	assert(Rest.Quiet() and Rest.Resting(), "the panels rest and the leave-combat dim holds")
	assert(near(player:GetAlpha(), 0.35) and not button:IsShown(), "the player rests at 0.35 with the pet frame off")
	for round = 1, 2 do
		K.Options.Write("UnitFrames", "pet.enabled", true)
		env.RunTimers()
		U.W.Settle(env)
		assert(button:IsShown(), "round " .. round .. ": the pet frame shows")
		assert(Rest.Quiet() and Rest.Level("unitframes.pet") == 0.35 and near(holder:GetAlpha(), 0.35), "round " .. round .. ": switched on at rest, the pet rests with the player at 0.35, got " .. holder:GetAlpha())
		K.Options.Write("UnitFrames", "pet.enabled", false)
		env.RunTimers()
		U.W.Settle(env)
		assert(Rest.Level("unitframes.pet") == Rest.ALPHA and near(holder:GetAlpha(), Rest.ALPHA), "round " .. round .. ": switched off, it leaves the rest for the dim alone, got " .. holder:GetAlpha())
	end
	assert(near(player:GetAlpha(), 0.35), "the player rests throughout")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 5. The Pet frame panel switched off while the HUD is awake lets the pet go at once: the next rest leaves it to the dim
-- alone and starts no tween of its own on it, whether the switch is the row or a layout without the panel. Codex, step
-- 32 round 2: rest in Birg, take a target, switch to DPS, clear the target, and the held panel started a 600 ms tween
-- on the pet from 0.60 to 0.60 as the panels settled.
for _, how in ipairs({ "the row", "a layout" }) do
	collectgarbage("collect")
	local env, K, frames = New()
	local Rest = K.Layout.Rest
	if how == "a layout" then
		assert(K.Setup.Apply({ layout = "Birg", hudStyle = "medallions" }), "Setup.Apply refused Birg")
	else
		K.Options.Write("Rest", "panels.pet", true)
	end
	env.RunTimers()
	W.Settle(env)
	local pet = frames["unitframes.pet"]
	assert(K.Store.Module("Rest").panels.pet == true and Rest.Quiet() and near(pet:GetAlpha(), 0.35), how .. ": the pet rests with the player")
	env.SetTarget(true)
	W.Settle(env)
	assert(not Rest.Quiet() and Rest.Level("unitframes.pet") == Rest.ALPHA, how .. ": a target wakes the panels; the pet keeps the dim")
	if how == "a layout" then
		assert(K.Setup.Apply({ layout = "DPS", hudStyle = "medallions" }), "Setup.Apply refused DPS")
	else
		K.Options.Write("Rest", "panels.pet", false)
	end
	env.RunTimers()
	W.Settle(env)
	assert(K.Store.Module("Rest").panels.pet == false and not Rest.Quiet(), how .. ": the panel is off and the HUD still awake")
	local tweens = {}
	local tween = K.Motion.Tween
	K.Motion.Tween = function(frame, method, from, to, duration, ...)
		if frame == pet and method == "SetAlpha" then
			tweens[#tweens + 1] = string.format("%.3f>%.3f in %.3f", from, to, duration)
		end
		return tween(frame, method, from, to, duration, ...)
	end
	env.SetTarget(false)
	env.RunTimers()
	W.Settle(env)
	K.Motion.Tween = tween
	assert(Rest.Quiet() and Rest.Level("unitframes.pet") == Rest.ALPHA, how .. ": the panels rest again and the pet keeps the dim alone")
	assert(#tweens == 0, how .. ": the panel switched off awake starts no tween on the pet as the panels rest again, got " .. table.concat(tweens, "; "))
	assert(near(pet:GetAlpha(), Rest.ALPHA * K.Layout.Calm.Level("unitframes.pet")), how .. ": the pet stays at the dim, got " .. pet:GetAlpha())
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- 6. The clean screen hears LayoutChanged only while a panel off by default is on with the panels fading. With every
-- default, moving an element reaches no clean screen listener, as on staging; the Pet frame panel on, it does; Fade
-- panels at rest off, or the panel off again, it does not. Codex, step 32 round 2: the listener stayed with the panel off.
do
	collectgarbage("collect")
	local env, K = New()
	local events, heard = {}, 0
	local fire, call = K.Callbacks.Fire, K.Call
	K.Callbacks.Fire = function(event, ...)
		events[#events + 1] = event
		fire(event, ...)
		events[#events] = nil
	end
	K.Call = function(fn, owner, ...)
		if owner == "RestFade" and events[#events] == "LayoutChanged" then
			heard = heard + 1
		end
		return call(fn, owner, ...)
	end
	local x = 0
	local function Moves(what, want)
		heard = 0
		for _, key in ipairs({ "minimap.main", "unitframes.pet" }) do
			x = x + 5
			assert(K.Layout.Set(key, "x", x), what .. ": " .. key .. " moves")
			env.RunTimers()
			W.Settle(env)
		end
		assert((heard > 0) == want, string.format("%s: moving an element reaches the clean screen %d times", what, heard))
	end
	Moves("with every default", false)
	env.RunTimers()
	W.Settle(env)
	assert(K.Layout.Rest.Quiet(), "the panels rest")
	Moves("at rest with every default", false)
	K.Options.Write("Rest", "panels.pet", true)
	W.Settle(env)
	Moves("the Pet frame panel on", true)
	K.Options.Write("Rest", "enabled", false)
	W.Settle(env)
	Moves("Fade panels at rest off", false)
	K.Options.Write("Rest", "enabled", true)
	W.Settle(env)
	Moves("Fade panels at rest on again", true)
	K.Options.Write("Rest", "panels.pet", false)
	W.Settle(env)
	Moves("the Pet frame panel off again", false)
	assert(K.Setup.Apply({ layout = "Birg", hudStyle = "medallions" }), "Setup.Apply refused Birg")
	env.RunTimers()
	W.Settle(env)
	Moves("Birg", true)
	assert(K.Setup.Apply({ layout = "DPS", hudStyle = "medallions" }), "Setup.Apply refused DPS")
	env.RunTimers()
	W.Settle(env)
	Moves("back in DPS", false)
	K.Callbacks.Fire, K.Call = fire, call
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

print("ok layout rest pet")
