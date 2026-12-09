-- test-groupframes-range-migration.lua: a player updating from saved version 52 keeps the Out of range opacity they picked with Readable names and numbers on, a player who never picked one keeps the 0.7 Readable look, and every pick still draws with Readable off.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local READABLE_DEFAULT, PLAIN_DEFAULT = 0.7, 0.4

-- Faintest(env) -> the lowest opacity drawn on a visible party member; only one member is out of range.
local function Faintest(env)
	local lowest = 1
	env._addons.KstyleUI_GroupFrames.Unit.ForEach(function(f)
		local alpha = f.unit and f:IsVisible() and f:GetAlpha()
		if alpha and env.issecretvalue(alpha) then alpha = env.Reveal(alpha) end
		if alpha then lowest = math.min(lowest, alpha) end
	end)
	return lowest
end

-- Drawn(range, readable) -> the opacity the member out of range draws after loading saved version 52 data with this
-- GroupFrames.range table, and the migrated range table.
local function Drawn(range, readable)
	local members = E.Party()
	members[2].inRange = false
	local saved = Effect.FreshSaved(E.Profile("frames", { range = range, readable = { text = readable } }))
	saved.version = 52
	local env, K = E.Boot("party", members)(saved)
	env.RunTimers()
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
	return Faintest(env), env.KstyleUIDB.profiles.Default.GroupFrames.range
end

local CASES = {
	{ "a pick above Readable's 0.7", { alpha = 0.85 }, 0.85, 0.85 },
	{ "a pick below Readable's 0.7", { alpha = 0.5 }, 0.5, 0.5 },
	{ "a saved value equal to the default", { alpha = PLAIN_DEFAULT }, READABLE_DEFAULT, PLAIN_DEFAULT },
	{ "a value never picked", {}, READABLE_DEFAULT, PLAIN_DEFAULT },
	{ "Readable's own pick saved already", { alpha = 0.5, alphaReadable = 0.9 }, 0.9, 0.5 },
}

local problems, checked = {}, 0
for _, case in ipairs(CASES) do
	local label, range, onReadable, offReadable = case[1], case[2], case[3], case[4]
	for _, readable in ipairs({ true, false }) do
		local want = readable and onReadable or offReadable
		local drawn, migrated = Drawn(range, readable)
		checked = checked + 1
		if math.abs(drawn - want) > 1e-6 then
			problems[#problems + 1] = string.format("%s, Readable names and numbers %s: draws %.2f, not %.2f (saved range.alphaReadable %s)",
				label, readable and "on" or "off", drawn, want, tostring(migrated and migrated.alphaReadable))
		end
	end
end
assert(checked == 2 * #CASES, "positive control: every case loads with Readable on and off")
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames Out of range opacity migration ok (" .. checked .. " loads)")
