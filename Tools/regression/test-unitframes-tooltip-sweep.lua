-- test-unitframes-tooltip-sweep.lua: on all 11 unit frame buttons, with every set of one, two or three of the 11 tooltip pieces missing (11, 55 and 165 sets), from the start, lost while the tooltip is open or lost for one refresh, in and out of combat, each step of a hover, refresh, leave, refresh after leave, hover again and leave raises exactly where a frame of Blizzard's own raises and shows exactly what it shows, less its blank line and right-click hint; Blizzard's frame loses only the pieces it shares, as it cannot hover without its own UnitFrame_OnEnter (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local Parity = dofile("Tools/regression/unit_tooltip_parity.lua")

local env, K, ns = U.New()
K.Options.Write("UnitFrames", "unitTooltip", "always")
env.RunTimers()

U.SetUnit(env, "target", { name = "Ogre", level = 62, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "targettarget", { name = "Valerin", class = "PRIEST", level = 60, health = 10, healthMax = 20, isPlayer = true, reaction = 5 })
U.SetUnit(env, "focus", { name = "Elunara", level = 60, health = 2530, healthMax = 4010, reaction = 2, canAttack = true })
U.SetUnit(env, "focustarget", { name = "Gorbash", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 10, healthMax = 20, reaction = 5 })
for i = 1, 5 do
	U.SetUnit(env, "boss" .. i, { name = "Boss " .. i, level = -1, classification = "worldboss", health = 70, healthMax = 100, reaction = 2, canAttack = true })
end
U.Lockdown(env, ns)

local p = Parity.New(env, K, ns)
local views = {}
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(ns.Frames.Get(kind).views) do
		views[#views + 1] = view
	end
end
assert(#views == 11, "the sweep covers all 11 unit frame buttons, got " .. #views)

-- The timeline, step by step: what the step does and which checks apply. The unit is renamed before each refresh and
-- before the second hover, so a refresh that does not run, or a hover that shows the last tooltip again, shows an old name.
local STEPS = {
	{ name = "hover", kind = "hover", run = "enter" },
	{ name = "refresh", kind = "tick", run = "tick" },
	{ name = "second refresh", kind = "tick", run = "tick" },
	{ name = "leave", kind = "leave", run = "leave" },
	{ name = "refresh after leave", kind = "hidden", run = "tick" },
	{ name = "hover again", kind = "rehover", run = "enter" },
	{ name = "refresh while hovered again", kind = "tick", run = "tick" },
	{ name = "leave again", kind = "leave", run = "leave" },
}
-- When the pieces go and come back: from the start until before the second hover; lost after the hover until before the
-- second hover; or lost after the hover for one refresh.
local WHEN = {
	start = { take = 0, restore = 5 },
	open = { take = 1, restore = 5 },
	["one refresh"] = { take = 1, restore = 2 },
}
local WHEN_ORDER = { "start", "open", "one refresh" }

local function Run(subject, view, group, when, inCombat)
	if inCombat then
		env.SetCombat(true)
	end
	local seen, restore = {}, nil
	for i, step in ipairs(STEPS) do
		if i - 1 == WHEN[when].take then
			restore = p.Take(group)
		end
		if i == WHEN[when].restore + 1 then
			restore()
		end
		if step.run == "tick" or step.name == "hover again" then
			p.Rename(view.unit)
		end
		seen[i] = p.Step(subject, step.run == "tick" and function() U.TooltipTick(env) end or subject[step.run])
	end
	return seen
end

-- Positive controls for the stand-in the comparison rests on: like Blizzard's tooltip data processor
-- (TooltipDataHandler.lua:264-306), its SetUnit reaches the tooltip's current Show and hides the tooltip without unit
-- data; SetOwner, an engine method, closes the tooltip without its Lua Hide.
do
	local tip = env.GameTooltip
	local other = env.CreateFrame("Button", nil, env.UIParent)
	local restore = p.Take({ { tip, "Show" } })
	local ok = pcall(tip.SetUnit, tip, "player")
	restore()
	assert(not ok and U.GT.Shown(tip) == nil, "the stand-in's SetUnit raises with Show missing, as Blizzard's does")
	tip:SetOwner(other, "ANCHOR_RIGHT")
	assert(tip:SetUnit("player") and U.GT.Shown(tip), "the stand-in's SetUnit shows the unit")
	assert(tip:SetUnit("boss9") == false and U.GT.Shown(tip) == nil, "the stand-in's SetUnit hides without unit data")
	tip:SetOwner(other, "ANCHOR_RIGHT")
	tip:SetUnit("player")
	restore = p.Take({ { tip, "Hide" } })
	tip:SetOwner(other, "ANCHOR_RIGHT")
	restore()
	assert(U.GT.Shown(tip) == nil, "the stand-in's SetOwner closes the tooltip with its Lua Hide taken away")
end

local runs = 0
for size = 1, 3 do
	local groups = p.Groups(size)
	assert(#groups == ({ 11, 55, 165 })[size], size .. " missing pieces make " .. #groups .. " sets")
	for _, view in ipairs(views) do
		local subjects = p.Subjects(view)
		for _, group in ipairs(groups) do
			for _, inCombat in ipairs({ false, true }) do
				for _, when in ipairs(WHEN_ORDER) do
					local where = string.format("%s: %s missing %s%s", view.unit, p.Name(group), when,
						inCombat and " in combat" or "")
					local ours = Run(subjects.kstyle, view, group, when, inCombat)
					p.Reset(subjects)
					local theirs = Run(subjects.blizzard, view, p.Shared(group), when, inCombat)
					p.Reset(subjects)
					for i, step in ipairs(STEPS) do
						p.Check(where .. ", " .. step.name, ours[i], theirs[i])
					end
					assert(view.button.UpdateTooltip == nil, where .. ": leaving stops the frame's refresh")
					runs = runs + 1
				end
			end
		end
	end
end
assert(runs == 11 * (11 + 55 + 165) * 2 * 3, "every button, set, combat state and moment ran, got " .. runs)
assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
print("test-unitframes-tooltip-sweep: ok")
