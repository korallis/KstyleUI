-- test-settings-effect-groupframes-role-icons.lua: under Frames, turning party portraits on live draws each member's role icon in the colour a fresh load draws it, not the pip tint the portrait-less layout gave it.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local STEEL = string.format("%.3f,%.3f,%.3f", 0xe6 / 255, 0xec / 255, 0xf3 / 255)

-- Icons(env) -> { [unit] = "atlas colour" } for each shown party frame's shown role icon, and how many there are.
local function Icons(env)
	local out, count = {}, 0
	env._addons.KstyleUI_GroupFrames.Unit.ForEach(function(f)
		if f.unit and f:IsVisible() and f.role:IsShown() then
			local atlas = f.role._state.Atlas
			local r, g, b = f.role:GetVertexColor()
			out[f.unit] = tostring(atlas and atlas[1]) .. " " .. string.format("%.3f,%.3f,%.3f", r, g, b)
			count = count + 1
		end
	end)
	return out, count
end

local profile = E.Profile("frames", { party = { portrait = false } })
profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true }
local boot = E.Boot("party", E.Party())
local env, K = boot(Effect.FreshSaved(profile))
env.RunTimers()
local pips, pipCount = Icons(env)
local tinted = 0
for _, icon in pairs(pips) do if icon:sub(-#STEEL) == STEEL then tinted = tinted + 1 end end
assert(pipCount > 0 and tinted == pipCount, "positive control: without portraits each role pip is tinted steel (" .. tinted .. " of " .. pipCount .. ")")

K.Options.Write(E.MODULE, "party.portrait", true)
env.RunTimers()
local live, liveCount = Icons(env)
local fresh = boot(Effect.Saved(env, K))
fresh.RunTimers()
local loaded, loadedCount = Icons(fresh)
assert(loadedCount > 0, "a fresh load with portraits on shows role icons")
local problems = {}
if liveCount ~= loadedCount then problems[#problems + 1] = liveCount .. " role icons live, " .. loadedCount .. " after a fresh load" end
for unit, icon in pairs(loaded) do
	if live[unit] ~= icon then problems[#problems + 1] = unit .. ": live " .. tostring(live[unit]) .. ", after a fresh load " .. icon end
end
table.sort(problems)
assert(#problems == 0, "role icons after turning portraits on live differ from a fresh load:\n  " .. table.concat(problems, "\n  "))
print("group frames role icons settings effect ok")
