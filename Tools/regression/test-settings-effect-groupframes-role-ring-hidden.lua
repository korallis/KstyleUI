-- test-settings-effect-groupframes-role-ring-hidden.lua: a role ring saved on with party portraits off, where its row is hidden, draws nothing: the party frames load as they do with it off under both HUD styles, names on the bar and above it (positive control: with portraits on the ring changes the frames).
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

-- Load(style, party) -> the snapshot of a fresh load of a party of five with these saved party settings; on Frames the
-- look mark says Frames turned portraits off when picked, so the load keeps the saved choice.
local function Load(style, party)
	local profile = E.Profile(style, { party = party })
	if style == "frames" then profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true } end
	local env = E.Boot("party", E.Party())(Effect.FreshSaved(profile))
	env.RunTimers()
	return Effect.Snapshot(env)
end

local problems = {}
for _, style in ipairs(E.STYLES) do
	for _, layout in ipairs({ "INSIDE", "ABOVE" }) do
		local label = style .. ", names " .. (layout == "INSIDE" and "on the bar" or "above it")
		local ring = Load(style, { portrait = true, textLayout = layout, roleRing = true })
		local _, count = Effect.Mismatch(ring, Load(style, { portrait = true, textLayout = layout, roleRing = false }))
		if count == 0 then problems[#problems + 1] = label .. ", portraits on: positive control: a role ring changes nothing" end
		local hidden = Load(style, { portrait = false, textLayout = layout, roleRing = true })
		local diff, differ = Effect.Mismatch(hidden, Load(style, { portrait = false, textLayout = layout, roleRing = false }), 4, { "ring on only:", "ring off only:" })
		if differ > 0 then
			problems[#problems + 1] = label .. ", portraits off: a role ring saved on still changes " .. differ .. " lines:\n    " .. table.concat(diff, "\n    ")
		end
	end
end
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames hidden Role rings draw nothing")
