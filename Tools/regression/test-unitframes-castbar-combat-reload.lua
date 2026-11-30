-- test-unitframes-castbar-combat-reload.lua: from a stub-suite report: after a reload in combat, the Medallions player and target frames' cast bars show a cast started in that fight, and a cast still going when a delayed frame layout ends shows then.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

-- The report's setup: the first-run Medallions Healer HUD at 3840x1600, Cast bars on unit frames on by default.
-- Its cast bars draw spell names in capitals (Cast bar text in capitals is on by default).
local W, H = 3840, 1600

local function Casting(env)
	env.GetTime = function() return 2.2 end
	env.UnitCastingInfo = function(unit)
		if unit == "player" or unit == "target" then
			return "Lightning Bolt", "Lightning Bolt", 136048, 1000, 3500, false, "Cast-1", false, 188196
		end
	end
end

local function Cast(env)
	env.SetTarget(true)
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-1", 188196)
	env.FireEvent("UNIT_SPELLCAST_START", "target", "Cast-1", 188196)
	env.RunTimers()
end

local first, firstK = Suite.New(nil, W, H, Casting, function(_, K)
	local choice = K.Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", "Healer"
	assert(K.Setup.Apply(choice))
end)
first.RunTimers()
first.FireEvent("PLAYER_LOGOUT")
assert(#first._errors == 0 and firstK.ErrorCount() == 0, "the setup session raised: " .. tostring(first._errors[1]))
local saved = first.KstyleUIDB

local function Shows(env, K, when)
	local CastBars = env._addons.KstyleUI_UnitFrames.CastBars
	for _, kind in ipairs({ "player", "target" }) do
		local cb = CastBars.Inline(kind)[1]
		assert(cb.frame:IsVisible() and cb.active == true, when .. ": the " .. kind .. " frame's cast bar shows the cast (shown " .. tostring(cb.frame:IsVisible()) .. ", active " .. tostring(cb.active) .. ")")
		assert(cb.text:GetText() == "LIGHTNING BOLT", when .. ": the " .. kind .. " frame's cast bar names the spell in capitals, got " .. tostring(cb.text:GetText()))
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, when .. ": " .. tostring(env._errors[1]))
end

-- The order warcraft.wiki.gg (AddOn loading process, API InCombatLockdown) gives for a reload in combat, not yet
-- checked on Forever: PLAYER_LOGIN and PLAYER_ENTERING_WORLD run before PLAYER_REGEN_DISABLED starts the lockdown.
-- This frame is made after every addon's, so it runs last at login; the timers addons start at login then run in combat.
do
	local env, K = Suite.New(CoreEnv.DeepCopy(saved), W, H, Casting, function(e)
		local last = e.CreateFrame("Frame")
		last:RegisterEvent("PLAYER_LOGIN")
		last:SetScript("OnEvent", function()
			e.FireEvent("PLAYER_ENTERING_WORLD", false, true)
			e.SetCombat(true)
		end)
	end)
	env.RunTimers()
	assert(env.InCombatLockdown(), "the fight goes on after the reload")
	Cast(env)
	Shows(env, K, "reloaded in combat with login before the lockdown, a cast in that fight")
end

-- Lockdown already on at login, as the suite's other reload-in-combat cases hold it: the frames' layout waits for
-- the fight to end, and the cast still going then shows instead of waiting for the next cast.
do
	local env, K = Suite.New(CoreEnv.DeepCopy(saved), W, H, function(e)
		Casting(e)
		e.SetCombat(true)
	end)
	env.RunTimers()
	Cast(env)
	env.SetCombat(false)
	env.RunTimers()
	Shows(env, K, "reloaded with lockdown on at login, the same cast once that fight ends")
end
