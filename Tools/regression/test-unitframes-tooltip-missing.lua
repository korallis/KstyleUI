-- test-unitframes-tooltip-missing.lua: with any tooltip piece missing, from the start or lost while open, in or out of combat, a unit frame never shows the right-click hint and never touches another frame's tooltip; it still lights and clears its highlight, leaves its own tooltip stale or open after leave only where Blizzard's own frame does, raises only where Blizzard's frame raises in the same state, and logs each missing piece once under its own name with what the step did; a close that raises reaches the player, and a unit that goes away stops the refresh (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local Parity = dofile("Tools/regression/unit_tooltip_parity.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local tip = env.GameTooltip
local typeMethods = getmetatable(tip).__index
local p = Parity.New(env, K, ns)
local player = ns.Frames.Get("player").views[1]
local button = player.button
local HINT = env.UNIT_POPUP_RIGHT_CLICK

local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
write("unitTooltip", "always")
write("player.hoverBorder", true)

local function lit()
	return player.edge ~= nil and player.edge:IsShown()
end

-- Another frame or addon opens the tooltip with every piece present.
local other = env.CreateFrame("Button", "SomeAddonButton", env.UIParent)
local function otherOpens()
	tip:SetOwner(other, "ANCHOR_RIGHT")
	tip:AddLine("Another frame's line")
	tip:Show()
end
local function otherIntact()
	local shown = GT.Shown(tip)
	return shown ~= nil and shown.owner == other and #shown.lines == 1 and shown.lines[1] == "Another frame's line"
end

-- Each case is held to a frame of Blizzard's own, hovered through Blizzard's own handlers with the same piece missing.
local blizzard = env.CreateFrame("Button", "PlayerFrame", env.UIParent)
blizzard.unit = "player"
local subjects = {
	blizzard = { frame = blizzard, unit = "player", enter = function() env.UnitFrame_OnEnter(blizzard) end,
		leave = function() env.UnitFrame_OnLeave(blizzard) end },
	kstyle = { frame = button, unit = "player", enter = function() W.Enter(button) end, leave = function() W.Leave(button) end },
}

-- Step(subject, run) runs a step as the client runs a script and gives what the player sees right after it: the error,
-- if any, and the tooltip when the subject owns it. Every step that can log runs through it, so the parity audit reads
-- each missing-piece line against the step that logged it.
local Step = p.Step
local function Act(run)
	return Step(subjects.kstyle, run)
end

-- Every piece the unit frames or Blizzard's handlers reach: the helpers, the tooltip and its methods. KstyleUI never
-- calls Blizzard's handlers, so it has no need to log them.
local needs = {
	{ env, "GameTooltip_SetDefaultAnchor" }, { env, "GameTooltip" }, { env, "UnitFrame_OnEnter", blizzardOnly = true },
	{ env, "UnitFrame_OnLeave", blizzardOnly = true }, { tip, "SetUnit" }, { tip, "Show" }, { tip, "IsOwned" },
	{ tip, "GetOwner" }, { tip, "FadeOut" }, { tip, "SetOwner" },
}

-- LoggedMissing(need) -> whether the unit frames have logged the piece as missing.
local function LoggedMissing(need)
	local name = (need[1] == tip and "GameTooltip:" or "") .. need[2] .. " "
	for _, entry in ipairs(env.KstyleUIDB.devlog) do
		if entry.module == "UnitFrames" and entry.message:find(name, 1, true) then
			return true
		end
	end
	return false
end

-- take(need) removes the piece and gives the function that puts back exactly what was there. With no need, nothing is
-- taken: the whole client.
local function take(need)
	if not need then
		return function() end
	end
	local holder, key = need[1], need[2]
	local kept = rawget(holder, key)
	rawset(holder, key, false)
	return function() rawset(holder, key, kept) end
end

local function reset()
	Act(subjects.kstyle.leave)
	typeMethods.Hide(tip)
	blizzard.UpdateTooltip = nil
	env.SetCombat(false)
	write("unitTooltip", "always")
	env._units.player.name = "Tester"
end

local function hinted(seen)
	if seen.own then
		for _, line in ipairs(seen.own.lines) do
			if line == HINT then
				return true
			end
		end
	end
	return false
end

-- 0. Positive controls for the stand-in: like Blizzard's tooltip data processor (TooltipDataHandler.lua:264-306), its
-- SetUnit reaches the tooltip's current Show, and hides the tooltip when there is no unit data.
do
	local restore = take({ tip, "Show" })
	local ok = pcall(tip.SetUnit, tip, "player")
	restore()
	assert(not ok and GT.Shown(tip) == nil, "the stand-in's SetUnit raises with Show missing, as Blizzard's does")
	tip:SetOwner(other, "ANCHOR_RIGHT")
	assert(tip:SetUnit("player") and GT.Shown(tip), "the stand-in's SetUnit shows the unit")
	assert(tip:SetUnit("boss9") == false and GT.Shown(tip) == nil, "the stand-in's SetUnit hides without unit data")
	-- SetOwner is an engine method: it closes the tooltip without its Lua Hide, which a test may take away.
	tip:SetOwner(other, "ANCHOR_RIGHT")
	tip:SetUnit("player")
	local restoreHide = take({ tip, "Hide" })
	tip:SetOwner(other, "ANCHOR_RIGHT")
	restoreHide()
	assert(GT.Shown(tip) == nil, "the stand-in's SetOwner closes the tooltip with its Lua Hide taken away")
	tip:Hide()
end

-- The model of the client's combat lockdown records anchoring a protected unit button in combat (positive control); the
-- end of the test checks the tooltip paths anchored none.
U.Lockdown(env, ns)
env.SetCombat(true)
button:SetSize(button:GetSize())
assert(table.concat(env._blockedAnchors, " ") == "Button:SetSize", "in combat the model records anchoring a protected unit button")
env._blockedAnchors = {}
env.SetCombat(false)

-- 1. Another frame's tooltip is never touched: leaving, switching to Never, combat starting under Out of combat, or
-- hovering and leaving under Never leaves it exactly as it was, checked straight after the step, with every piece there
-- and with each one missing. Whatever ends the unit frame's tooltip also stops its refresh.
local exits = {
	{ mode = "always", name = "leave", run = function() W.Leave(button) end },
	{ mode = "always", name = "switch to Never", run = function() write("unitTooltip", "never") end },
	{ mode = "noCombat", name = "combat start", run = function() env.SetCombat(true) end },
	{ mode = "never", name = "leave under Never", run = function() W.Leave(button) end },
}
local everyCase = { false }
for _, need in ipairs(needs) do
	everyCase[#everyCase + 1] = need
end
for _, need in ipairs(everyCase) do
	for _, inCombat in ipairs({ false, true }) do
		for _, when in ipairs({ "start", "open" }) do
			for _, exit in ipairs(exits) do
				if not (exit.mode == "noCombat" and inCombat) then
					local where = string.format("%s missing from %s%s, %s", need and need[2] or "nothing", when,
						inCombat and " in combat" or "", exit.name)
					write("unitTooltip", exit.mode)
					env.SetCombat(inCombat)
					local restore = when == "start" and take(need) or take(nil)
					Act(subjects.kstyle.enter)
					restore()
					otherOpens()
					assert(otherIntact(), where .. ": the other frame's tooltip opened")
					restore = take(need)
					Act(exit.run)
					assert(otherIntact(), where .. ": the other frame's tooltip stays as it was")
					assert(button.UpdateTooltip == nil, where .. ": the unit frame's refresh stops")
					restore()
					reset()
				end
			end
		end
	end
end

-- 2. Hover, a refresh with the unit renamed, then leave: never the hint, and an error only where Blizzard's frame raises
-- at the same step; where Blizzard's raises and KstyleUI's does not, KstyleUI has logged the missing piece. A stale name
-- after the refresh, a closed tooltip where Blizzard's shows the current name, or a tooltip still open after leave,
-- only where Blizzard's own frame's is too.
local function run(subjectName, need, when, inCombat)
	local subject = subjects[subjectName]
	env.SetCombat(inCombat)
	local restore = when == "start" and take(need) or nil
	local seen = {}
	seen.hover = Step(subject, subject.enter)
	seen.litOnHover = lit()
	restore = restore or take(need)
	seen.tick = Step(subject, function()
		env._units.player.name = "Renamed"
		U.TooltipTick(env)
	end)
	seen.leave = Step(subject, subject.leave)
	seen.litAfterLeave = lit()
	seen.refreshAfterLeave = button.UpdateTooltip
	restore()
	reset()
	return seen
end

local function stale(seen)
	return seen.own ~= nil and seen.own.lines[1] ~= "Renamed"
end

local function current(seen)
	return seen.own ~= nil and seen.own.lines[1] == "Renamed"
end

for _, need in ipairs(needs) do
	for _, inCombat in ipairs({ false, true }) do
		for _, when in ipairs({ "start", "open" }) do
			local where = string.format("%s missing from %s%s", need[2], when, inCombat and " in combat" or "")
			local ours = run("kstyle", need, when, inCombat)
			local theirs = run("blizzard", need, when, inCombat)
			for _, step in ipairs({ "hover", "tick", "leave" }) do
				local o, t = ours[step], theirs[step]
				assert(o.err == nil or t.err ~= nil, where .. ", " .. step .. ": KstyleUI raises " .. tostring(o.err)
					.. " where Blizzard's frame does not")
				assert(o.err ~= nil or t.err == nil or need.blizzardOnly or LoggedMissing(need),
					where .. ", " .. step .. ": KstyleUI is quiet where Blizzard's frame raises, and logs nothing")
				assert(not hinted(o), where .. ", " .. step .. ": the unit frame's tooltip shows the right-click hint")
			end
			assert(not stale(ours.tick) or stale(theirs.tick),
				where .. ": a refresh leaves the old name showing where Blizzard's frame's refreshes")
			assert(current(ours.tick) or not current(theirs.tick),
				where .. ": a refresh closes the tooltip where Blizzard's frame's shows the current name")
			assert(ours.leave.own == nil or theirs.leave.own ~= nil,
				where .. ": the unit frame's tooltip stays open after leave where Blizzard's frame's closes")
			assert(ours.litOnHover, where .. ": hovering lights the frame")
			assert(not ours.litAfterLeave, where .. ": leaving clears the highlight")
			assert(ours.refreshAfterLeave == nil, where .. ": leaving stops the frame's refresh")
		end
	end
end

-- 3. A piece missing on hover and back before the next refreshes: they show the unit without the hint.
for _, need in ipairs(needs) do
	local restore = take(need)
	Act(subjects.kstyle.enter)
	restore()
	env._units.player.name = "Renamed"
	for _ = 1, 3 do
		Act(function() U.TooltipTick(env) end)
	end
	assert(not hinted(Act(function() end)),
		need[2] .. " back while hovering: the refresh shows the right-click hint")
	reset()
end

-- 4. A piece lost while the tooltip is open and back before the next three refreshes: the tooltip shows the current
-- name, without the hint, wherever Blizzard's frame does, and otherwise is closed, never stale.
local function LostOneRefresh(subject, need)
	Step(subject, subject.enter)
	local restore = take(need)
	env._units.player.name = "Renamed"
	Step(subject, function() U.TooltipTick(env) end)
	restore()
	env._units.player.name = "Renamed again"
	for _ = 1, 3 do
		Step(subject, function() U.TooltipTick(env) end)
	end
	local seen = Step(subject, function() end)
	reset()
	return seen
end
for _, need in ipairs(needs) do
	local seen, theirs = LostOneRefresh(subjects.kstyle, need), LostOneRefresh(subjects.blizzard, need)
	assert(not hinted(seen), need[2] .. " lost while open and back: the refresh shows the right-click hint")
	assert(seen.own == nil or seen.own.lines[1] == "Renamed again",
		need[2] .. " lost while open and back: the tooltip keeps showing an old name")
	assert(seen.own ~= nil or theirs.own == nil,
		need[2] .. " lost while open and back: the tooltip stays closed where Blizzard's frame's shows the current name")
end

-- 5. A piece lost while one unit frame's tooltip is open, then the pointer moves to another unit frame: the tooltip
-- shows the new frame's unit wherever Blizzard's own frames show it, unless the unit frames open nothing without the
-- piece and have logged it (GetOwner: Blizzard's own refresh calls it on every shown tooltip).
U.SetUnit(env, "target", { name = "Ogre", level = 60, health = 1, healthMax = 2, reaction = 2 })
env.SetTarget(true)
local blizzardTarget = env.CreateFrame("Button", "TargetFrame", env.UIParent)
blizzardTarget.unit = "target"
local kstyleTarget = ns.Frames.Get("target").views[1].button
local moves = {
	blizzard = { from = subjects.blizzard, to = blizzardTarget,
		enter = function() env.UnitFrame_OnEnter(blizzardTarget) end,
		leave = function() env.UnitFrame_OnLeave(blizzardTarget) end },
	kstyle = { from = subjects.kstyle, to = kstyleTarget,
		enter = function() W.Enter(kstyleTarget) end,
		leave = function() W.Leave(kstyleTarget) end },
}
local function MoveShowsTarget(who, need)
	local move = moves[who]
	Step(move.from, move.from.enter)
	local restore = take(need)
	Step(move.from, move.from.leave)
	Step(move.from, move.enter)
	local shown = GT.Shown(tip)
	local showsTarget = shown ~= nil and shown.owner == move.to and shown.lines[1] == "Ogre"
	restore()
	Step(move.from, move.leave)
	reset()
	return showsTarget
end
for _, need in ipairs(needs) do
	assert(MoveShowsTarget("kstyle", need) or not MoveShowsTarget("blizzard", need) or LoggedMissing(need),
		need[2] .. " lost while open: the next unit frame does not show its unit where Blizzard's does")
end

-- 6. Each missing piece is logged once under its own name, however many are missing together and whichever path meets
-- it first, in a fresh client so nothing above has logged them already. The parity audit checks every line names one
-- piece, once, and says what the step that logged it did.
do
	local fresh, freshK, freshNs = U.New()
	freshK.Options.Write("UnitFrames", "unitTooltip", "always")
	fresh.RunTimers()
	local freshP = Parity.New(fresh, freshK, freshNs)
	local freshButton = freshNs.Frames.Get("player").views[1].button
	local freshTip = fresh.GameTooltip
	local hover = { frame = freshButton, unit = "player" }
	local function HoverAndLeave(times)
		for _ = 1, times do
			freshP.Step(hover, function() W.Enter(freshButton) end)
			freshP.Step(hover, function() W.Leave(freshButton) end)
		end
	end
	local function Logged(name)
		local count = 0
		for _, entry in ipairs(fresh.KstyleUIDB.devlog) do
			if entry.module == "UnitFrames" and entry.message:sub(1, #name + 12) == name .. " is missing;" then
				count = count + 1
			end
		end
		return count
	end

	local restoreSetUnit, restoreShow = take({ freshTip, "SetUnit" }), take({ freshTip, "Show" })
	HoverAndLeave(3)
	assert(Logged("GameTooltip:SetUnit") == 1 and Logged("GameTooltip:Show") == 1, "two missing pieces are each logged once")
	restoreSetUnit()
	restoreShow()

	-- With IsOwned missing and GetOwner there, the frame checks its owner through the widget type's IsOwned, and says so.
	local restoreIsOwned = take({ freshTip, "IsOwned" })
	HoverAndLeave(3)
	assert(GT.Shown(freshTip) == nil, "with IsOwned missing leaving still closes the frame's tooltip")
	assert(Logged("GameTooltip:IsOwned") == 1, "IsOwned missing is logged once, though GetOwner is there")
	restoreIsOwned()

	-- Without FadeOut the tooltip closes with Hide; then without Hide too, with the widget type's Hide. FadeOut is logged
	-- once across both, and Hide once.
	local restoreFadeOut = take({ freshTip, "FadeOut" })
	HoverAndLeave(3)
	assert(GT.Shown(freshTip) == nil, "with FadeOut missing leaving closes the tooltip with Hide")
	local restoreHide = take({ freshTip, "Hide" })
	HoverAndLeave(3)
	assert(GT.Shown(freshTip) == nil, "with FadeOut and Hide missing leaving closes the tooltip with the type's Hide")
	assert(Logged("GameTooltip:FadeOut") == 1 and Logged("GameTooltip:Hide") == 1, "FadeOut and Hide are each logged once")
	restoreHide()
	restoreFadeOut()
	assert(freshP.Audited() == 5, "the audit read SetUnit, Show, IsOwned, FadeOut and Hide, got " .. freshP.Audited())
end

-- 7. With GetOwner or SetOwner missing, Blizzard's own refresh or anchor raises on any tooltip shown, and without
-- GetOwner and both IsOwned the frame could not tell its own tooltip at leave, where Blizzard's leave closes it unasked.
-- So hovering opens nothing, over another frame's tooltip or on its own, and leaving leaves the other tooltip as it was.
local CANNOT_OPEN = {
	{ { tip, "GetOwner" } },
	{ { tip, "SetOwner" } },
	{ { tip, "IsOwned" }, { typeMethods, "IsOwned" }, { tip, "GetOwner" } },
}
local NO_CLOSE = { { tip, "FadeOut" }, { tip, "Hide" }, { typeMethods, "Hide" } }
local function takeAll(group)
	local restores = {}
	for i, need in ipairs(group) do
		restores[i] = take(need)
	end
	return function()
		for i = #restores, 1, -1 do
			restores[i]()
		end
	end
end
for _, group in ipairs(CANNOT_OPEN) do
	for _, inCombat in ipairs({ false, true }) do
		local where = p.Name(group) .. " missing" .. (inCombat and " in combat" or "")
		env.SetCombat(inCombat)
		otherOpens()
		local restore = takeAll(group)
		Act(subjects.kstyle.enter)
		assert(otherIntact(), where .. ": hovering opens a tooltip it could not close over another frame's")
		Act(subjects.kstyle.leave)
		assert(otherIntact(), where .. ": leaving leaves the other frame's tooltip as it was")
		restore()
		typeMethods.Hide(tip)
		restore = takeAll(group)
		local seen = Act(subjects.kstyle.enter)
		assert(seen.err == nil and seen.own == nil, where .. ": hovering opens a tooltip it could not close")
		Act(subjects.kstyle.leave)
		restore()
		reset()
	end
end

-- 8. With every way to close missing, the frame still opens its tooltip, as Blizzard's does, and leave cannot close
-- it: it says so and the tooltip stays, as Blizzard's stays after its leave raises. Hovering again shows the current
-- unit, and once a way to close is back the next leave closes it.
do
	local restore = takeAll(NO_CLOSE)
	local seen = Act(subjects.kstyle.enter)
	assert(seen.err == nil and seen.own ~= nil, "with no way to close, hovering opens the frame's tooltip")
	seen = Act(subjects.kstyle.leave)
	assert(seen.err == nil and seen.own ~= nil, "with no way to close, leaving leaves the frame's tooltip open")
	env._units.player.name = "Back"
	seen = Act(subjects.kstyle.enter)
	assert(seen.own and seen.own.lines[1] == "Back", "hovering again shows the current unit")
	restore()
	seen = Act(subjects.kstyle.leave)
	assert(seen.err == nil and seen.own == nil, "with a way to close back, leaving closes the frame's tooltip")
	reset()

	-- Switching to Never with no way to close leaves the tooltip open; leave, once a way to close is back, closes it,
	-- as staging's leave does.
	Act(subjects.kstyle.enter)
	restore = takeAll(NO_CLOSE)
	Act(function() write("unitTooltip", "never") end)
	restore()
	seen = Act(subjects.kstyle.leave)
	assert(seen.own == nil, "a tooltip the switch to Never could not close is closed on leave")
	reset()
end

-- 8b. With no way to tell the owner at leave (both IsOwned and GetOwner gone after the hover), the frame leaves
-- GameTooltip as it is rather than risk closing another frame's tooltip, and says so; once one is back, the next leave
-- closes its tooltip. With both IsOwned gone and GetOwner there, it checks the owner with GetOwner and closes at leave.
do
	local NO_OWNER = { { tip, "IsOwned" }, { typeMethods, "IsOwned" }, { tip, "GetOwner" } }
	Act(subjects.kstyle.enter)
	local restore = takeAll(NO_OWNER)
	local seen = Act(subjects.kstyle.leave)
	assert(seen.err == nil and seen.own ~= nil, "with no way to tell the owner, leaving leaves GameTooltip as it is")
	restore()
	Act(subjects.kstyle.enter)
	seen = Act(subjects.kstyle.leave)
	assert(seen.own == nil, "with the owner checks back, leaving closes the frame's tooltip")
	Act(subjects.kstyle.enter)
	restore = takeAll({ NO_OWNER[1], NO_OWNER[2] })
	seen = Act(subjects.kstyle.leave)
	restore()
	assert(seen.err == nil and seen.own == nil, "with GetOwner alone, leaving closes the frame's tooltip")
	reset()
end

-- 9. A close that raises reaches the player, as Blizzard's UnitFrame_OnLeave's would: nothing catches it.
do
	Act(subjects.kstyle.enter)
	rawset(tip, "FadeOut", function() error("close refused") end)
	local seen = Act(subjects.kstyle.leave)
	rawset(tip, "FadeOut", nil)
	assert(seen.err and seen.err:find("close refused", 1, true), "a raising FadeOut reaches the player, got " .. tostring(seen.err))
	assert(button.UpdateTooltip == nil, "the frame's refresh stops even when the close raises")
	reset()
end

-- 10. The unit gone while its tooltip is open: the next refresh closes the tooltip and stops, as Blizzard's
-- UnitFrame_UpdateTooltip does when SetUnit finds no unit.
for _, unit in ipairs({ "target", "pet", "boss1" }) do
	U.SetUnit(env, unit, { name = "Here " .. unit, level = 60, health = 1, healthMax = 2, reaction = 2 })
	local unitButton = ns.Frames.Get(unit:match("^%a+")).views[1].button
	local subject = { frame = unitButton, unit = unit }
	Step(subject, function() W.Enter(unitButton) end)
	assert(GT.Shown(tip) and GT.Shown(tip).owner == unitButton, unit .. ": the tooltip opens")
	local kept = env._units[unit]
	env._units[unit] = nil
	Step(subject, function() U.TooltipTick(env) end)
	assert(GT.Shown(tip) == nil, unit .. " gone: the refresh closes the tooltip")
	assert(unitButton.UpdateTooltip == nil, unit .. " gone: the frame's refresh stops")
	env._units[unit] = kept
	Step(subject, function() W.Leave(unitButton) end)
	reset()
end

assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
assert(#env._errors == 0, "a Lua error reached the player outside the steps above: " .. tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "KstyleUI catches no error: each one reaches the player as Blizzard's would")
print("test-unitframes-tooltip-missing: ok")
