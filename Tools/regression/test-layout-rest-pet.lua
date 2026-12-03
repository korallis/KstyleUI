-- test-layout-rest-pet.lua: the clean screen's Pet frame panel (Rest panels.pet, off by default; the Birg bundle turns it on). With every default, Rest.Level returns exactly what it returned before the panel existed, for every panel key, every secondary key and keys in neither, through rest, combat, the leave-combat dim, a hover, a target and the switch; on, the pet rests with the player at the rest opacity, takes the lower of that and the leave-combat dim, and wakes with the rest.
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

print("ok layout rest pet")
