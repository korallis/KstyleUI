-- test-unitframes-tooltip-reshow.lua: while a unit frame is hovered, its tooltip hidden by a switch to Never or by combat starting under Out of combat and shown again by the switch back or by combat ending raises exactly where staging's frame raises and shows exactly what it shows, less its blank line and right-click hint, step by step, with nothing missing and with any one or two tooltip pieces missing during the hide, the show or both, and with another frame's tooltip opened, or opened and closed, first; refreshes, leave and hover again match too (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local Parity = dofile("Tools/regression/unit_tooltip_parity.lua")

local env, K, ns = U.New()
local tip = env.GameTooltip
local typeMethods = getmetatable(tip).__index
local function write(value)
	K.Options.Write("UnitFrames", "unitTooltip", value)
	env.RunTimers()
end
write("always")
U.Lockdown(env, ns)

local p = Parity.New(env, K, ns)
local view = ns.Frames.Get("player").views[1]
local subjects = p.Subjects(view)

-- Staging at 8c8c2f85 (KstyleUI_UnitFrames/Frames.lua:239-263, 1018-1019 and 1157-1162) called Blizzard's handlers from
-- the buttons, as below; the staging subject runs that on a frame of Blizzard's own. Staging skipped a missing handler
-- without a word (`if fn then`, `if UnitFrame_OnLeave then`), which left its tooltip open with nothing reported; the
-- unit frames call Blizzard's handlers as Blizzard's own frame does, so the error reaches the player, and the subject
-- here calls them the same way.
local staging = subjects.blizzard
local function StagingTooltip(combat)
	local mode = ns.Settings.Module().unitTooltip
	local show = mode == "always" or mode == "noCombat" and not combat
	if show ~= staging.frame.tip then
		staging.frame.tip = show
		local fn = show and env.UnitFrame_OnEnter or env.UnitFrame_OnLeave
		fn(staging.frame)
	end
end
staging.enter = function()
	staging.frame.tip = false
	StagingTooltip(env.InCombatLockdown())
end
staging.leave = function()
	staging.frame.tip = nil
	env.UnitFrame_OnLeave(staging.frame)
end

-- Each change hides the hovered frame's tooltip and shows it again. Both subjects make the same change; the staging one
-- then runs staging's own reaction to it, as staging's settings and combat callbacks did.
local CHANGES = {
	{ name = "Never and back", mode = "always",
		hide = function() write("never") end, show = function() write("always") end },
	{ name = "combat under Out of combat", mode = "noCombat",
		hide = function() env.SetCombat(true) end, show = function() env.SetCombat(false) end },
}
local function Change(subject, change, edge)
	return function()
		change[edge]()
		if subject == staging then
			StagingTooltip(env.InCombatLockdown())
		end
	end
end

-- Another frame's tooltip before the change: none, open over the unit frame's, or opened and then closed.
local other = env.CreateFrame("Button", "SomeAddonButton", env.UIParent)
local function otherOpens()
	tip:SetOwner(other, "ANCHOR_RIGHT")
	tip:AddLine("Another frame's line")
	tip:Show()
end
local OTHERS = {
	none = function() end,
	open = otherOpens,
	["opened and closed"] = function()
		otherOpens()
		typeMethods.Hide(tip)
	end,
}

-- The timeline. Pieces go missing during the hide, the show, or from the hide through the show, and are back for the
-- rest. Without the show, the pointer leaves while the tooltip is still hidden by the change.
local PHASES = { ["the hide"] = { 2, 2 }, ["the show"] = { 4, 4 }, ["the hide to the show"] = { 2, 4 } }
local PHASE_ORDER = { "the hide", "the show", "the hide to the show" }

local function Run(subject, change, group, phase, others, reshow)
	write(change.mode)
	local window, restore = PHASES[phase], nil
	local show = { "no show", function() end }
	if reshow then
		show = { "show", Change(subject, change, "show") }
	end
	local steps = {
		{ "hover", subject.enter },
		{ "hide", Change(subject, change, "hide") },
		{ "refresh while hidden", function() U.TooltipTick(env) end },
		show,
		{ "refresh", function() U.TooltipTick(env) end },
		{ "leave", subject.leave },
		{ "refresh after leave", function() U.TooltipTick(env) end },
		{ "hover again", subject.enter },
		{ "leave again", subject.leave },
	}
	local seen = {}
	for i, step in ipairs(steps) do
		if i == 2 then
			OTHERS[others]()
		end
		if i == window[1] then
			restore = p.Take(group)
		end
		p.Rename(view.unit)
		seen[i] = p.Step(subject, step[2])
		seen[i].step = step[1]
		if i == window[2] then
			restore()
		end
	end
	return seen
end

local runs = 0
local function Compare(change, group, phase, others, reshow)
	local where = string.format("%s%s, %s missing during %s, other tooltip %s", change.name, reshow and "" or " without the show",
		p.Name(group), phase, others)
	local ours = Run(subjects.kstyle, change, group, phase, others, reshow)
	p.Reset(subjects)
	staging.frame.tip = nil
	local theirs = Run(staging, change, p.Shared(group), phase, others, reshow)
	p.Reset(subjects)
	staging.frame.tip = nil
	for i, seen in ipairs(ours) do
		p.Check(where .. ", " .. seen.step, seen, theirs[i], "staging's frame")
	end
	assert(view.button.UpdateTooltip == nil, where .. ": leaving stops the frame's refresh")
	runs = runs + 1
end

-- With every piece there, both changes show the current unit after the show, as staging does.
for _, change in ipairs(CHANGES) do
	local ours = Run(subjects.kstyle, change, {}, "the hide", "none", true)
	p.Reset(subjects)
	assert(ours[2].screen == "closed" and ours[4].screen == "frame: CURRENT",
		change.name .. ": the hide closes the tooltip and the show opens it on the current unit, got " .. ours[2].screen
		.. " and " .. ours[4].screen)
end

for _, change in ipairs(CHANGES) do
	for size = 0, 2 do
		for _, group in ipairs(p.Groups(size)) do
			for _, phase in ipairs(PHASE_ORDER) do
				Compare(change, group, phase, "none", true)
				if size <= 1 then
					Compare(change, group, phase, "open", true)
					Compare(change, group, phase, "opened and closed", true)
				end
			end
			Compare(change, group, "the hide", "none", false)
		end
	end
end

assert(runs == 2 * (67 * 4 + 12 * 3 * 2), "every change, set, phase and other tooltip ran, got " .. runs)
assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
print("test-unitframes-tooltip-reshow: ok")
