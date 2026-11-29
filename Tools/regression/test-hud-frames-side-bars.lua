-- test-hud-frames-side-bars.lua: under Frames with bars 1 and 2 at Button size 64 on 1920x1080, turning Use the tray or Tray on the centre column off, or Split in two on for bars 1 and 2, moves the pet and stance bars at once to the places a reload gives them, clear of bars 1 and 2, and a bar 2 and pet bar placed by hand in Layout Mode stay where they were put when the Button size rises, and at Button size 60 on 2560x1600 the HUD keeps its setup size, since the fit keeps no Medallions plate room around the Frames side bars.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local W, H = 1920, 1080
-- A warlock with its imp's Firebolt, Blood Pact, Fire Shield and Phase Shift from pet slot 4.
local PET = { { 3110, 135809 }, { 6307, 136168 }, { 2947, 135806 }, { 4511, 136164 } }
local function Warlock(e)
	e.UnitClass = function(unit) if unit == "player" then return "Warlock", "WARLOCK", 9 end end
	e.GetPetActionInfo = function(i)
		local spell = PET[i - 3]
		if spell then return "Pet " .. spell[1], spell[2], false, false, true, true, spell[1] end
	end
	local exists = e.UnitExists
	e.UnitExists = function(unit) if unit == "pet" then return true end return exists(unit) end
	e.UnitReaction = function() return 5 end
end

local function Fresh()
	local env, K = Suite.New(nil, W, H, Warlock, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "frames", "DPS"
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	return env, K
end

local function Clear(K, a, b)
	local ax, ay, aw, ah = K.Layout.Rect(a)
	local bx, by, bw, bh = K.Layout.Rect(b)
	return ax + aw <= bx + 0.5 or bx + bw <= ax + 0.5 or ay + ah <= by + 0.5 or by + bh <= ay + 0.5
end

local function Size(env, K, size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end

local SIDES = { "actionbars.pet", "actionbars.stance" }
local checked = 0
-- Each of these settings changes how wide bars 1 and 2 are drawn, or whether the tray card's pad stands around them, and so how
-- far out the pet and stance bars stand. The change itself must move them, not the next Button size change or a reload.
for _, change in ipairs({
	{ "Use the tray off", { { "useTray", false } } },
	{ "Tray on the centre column off", { { "trayColumn", false } } },
	{ "Split in two on for bars 1 and 2", { { "bar1.split", "on" }, { "bar2.split", "on" } } },
}) do
	local env, K = Fresh()
	Size(env, K, 64)
	local before = {}
	for _, key in ipairs(SIDES) do before[key] = { K.Layout.Rect(key) } end
	for _, write in ipairs(change[2]) do
		K.Options.Write("ActionBars", write[1], write[2])
		env.RunTimers()
	end
	local label = "Frames, bars 1 and 2 at Button size 64 at 1920x1080, " .. change[1]
	env.FireEvent("PLAYER_LOGOUT")
	local reloaded, RK = Suite.New(CoreEnv.DeepCopy(env.KstyleUIDB), W, H, Warlock)
	reloaded.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	reloaded.RunTimers()
	local moved = false
	for _, key in ipairs(SIDES) do
		local live, fresh = { K.Layout.Rect(key) }, { RK.Layout.Rect(key) }
		for i = 1, 4 do
			assert(math.abs(live[i] - fresh[i]) < 0.01, label .. ": " .. key .. " must stand where a reload places it, field " .. i .. " is " .. live[i] .. ", the reload's " .. fresh[i])
		end
		moved = moved or math.abs(live[1] - before[key][1]) > 1
		for _, bar in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
			assert(Clear(K, key, bar), label .. ": " .. key .. " must stand clear of " .. bar)
		end
	end
	assert(moved, label .. ": the change moves the side bars, which is the case this guards")
	assert(#env._errors + K.ErrorCount() == 0 and #reloaded._errors + RK.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end

-- A bar placed by hand keeps its place: only the defaults follow the Button size.
do
	local env, K = Fresh()
	local placed = {}
	for _, move in ipairs({ { "actionbars.bar2", 0, 40 }, { "actionbars.pet", -60, 0 } }) do
		local key = move[1]
		local left, bottom, w, h = K.Layout.Rect(key)
		assert(K.Layout.Update(key, K.Layout.Movement(key, left + move[2], bottom + move[3], w, h)))
		env.RunTimers()
		placed[key] = K.Layout.Saved(key)
		assert(placed[key].anchor and placed[key].x and placed[key].y, key .. " is saved as placed by hand")
	end
	Size(env, K, 64)
	for key, saved in pairs(placed) do
		local now, live = K.Layout.Saved(key), K.Layout.Get(key)
		local label = "Frames at 1920x1080, " .. key .. " placed by hand, then bars 1 and 2 at Button size 64"
		assert(now.anchor == saved.anchor and now.x == saved.x and now.y == saved.y, label .. ": the saved place must stay")
		assert(live.anchor == saved.anchor and live.x == saved.x and live.y == saved.y, label .. ": it must stand at its saved place, got " .. live.anchor .. " " .. live.x .. " " .. live.y)
	end
	assert(#env._errors + K.ErrorCount() == 0, "Frames, placed bars at Button size 64: no Lua error")
	checked = checked + 1
end

-- Frames draws no plate around the pet and stance bars, so the fit must not keep the Medallions plate's room around them: at 60
-- on 2560x1600 that room alone met the chat window and Auto dropped the HUD from 0.928 to 0.886.
do
	local env, K = Suite.New(nil, 2560, 1600, Warlock, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "frames", "DPS"
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	local setup = K.Scale.AppliedUserScale()
	Size(env, K, 60)
	local label = "Frames, bars 1 and 2 at Button size 60 at 2560x1600"
	assert(Clear(K, "actionbars.pet", "chat.main"), label .. ": the pet bar stands clear of the chat window")
	assert(K.Scale.AppliedUserScale() == setup, label .. ": keep the setup's size " .. setup .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end

print("hud frames side bars ok: " .. checked .. " cases")
