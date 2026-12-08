-- test-skins-shared-window-owners.lua: a window two skins share (PlayerSpellsFrame: Spellbook and Talents) keeps its show work while either skin is on: showing it again runs the shared window measures and sweeps its text, with one of them switched off without a reload, and stops both only when both are off (DC-20261207-11 adversary review: turning Spellbook off stopped the measures while Talents was still on, because the window kept the first skin's switch alone).
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S
local SPEC = Windows.Spec("spellbook")

local function Boot()
	local parts
	local env, K, ns = S.New({ saved = {
		version = 12, profiles = { Default = { Skins = { windowMetrics = true } } },
		characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
	}, before = function(e)
		parts = select(2, Windows.Build(SPEC.key, e, S.Blizzard(e)))
	end })
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_PlayerSpells")
	for _, frame in ipairs(parts.show) do
		S.Show(frame)
	end
	env.RunTimers()
	S.W.Settle(env)
	return env, K, ns, env.PlayerSpellsFrame
end

-- Reshow(env, ns, frame) -> how often showing the window again ran the measures and swept its text.
local function Reshow(env, ns, frame)
	local measured, swept = 0, 0
	local metricText, sweep = ns.Style.MetricText, ns.Style.Sweep
	ns.Style.MetricText = function(...)
		measured = measured + 1
		return metricText(...)
	end
	ns.Style.Sweep = function(target, ...)
		if target == frame then
			swept = swept + 1
		end
		return sweep(target, ...)
	end
	frame:Hide()
	S.Show(frame)
	env.RunTimers()
	S.W.Settle(env)
	ns.Style.MetricText, ns.Style.Sweep = metricText, sweep
	return measured, swept
end

for _, off in ipairs({ {}, { "spellbook" }, { "talents" }, { "spellbook", "talents" } }) do
	local env, K, ns, frame = Boot()
	assert(ns.Skins.IsApplied("spellbook") and ns.Skins.IsApplied("talents"), "both skins dress the window")
	for _, key in ipairs(off) do
		K.Options.Write("Skins", key .. ".enabled", false)
	end
	env.RunTimers()
	S.W.Settle(env)
	local name = #off == 0 and "both on" or table.concat(off, " and ") .. " off"
	local measured, swept = Reshow(env, ns, frame)
	if #off < 2 then
		assert(measured > 0, name .. ": showing the window again runs its measures")
		assert(swept > 0, name .. ": showing the window again sweeps its text")
	else
		assert(measured == 0, name .. ": showing the window again runs no measures, got " .. measured)
		assert(swept == 0, name .. ": showing the window again sweeps nothing, got " .. swept)
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

print("a window two skins share keeps its measures and sweep on show while either skin is on, and stops both when both are off")
