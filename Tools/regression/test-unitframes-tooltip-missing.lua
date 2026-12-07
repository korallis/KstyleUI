-- test-unitframes-tooltip-missing.lua: with any tooltip piece missing, from the start or lost while open, in or out of combat, a unit frame never shows the right-click hint and never touches another frame's tooltip; it still lights and clears its highlight, leaves its own tooltip stale or open after leave only where Blizzard's own frame does, and raises only where Blizzard's frame raises in the same state (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local tip = env.GameTooltip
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
	blizzard = { frame = blizzard, enter = function() env.UnitFrame_OnEnter(blizzard) end,
		leave = function() env.UnitFrame_OnLeave(blizzard) end },
	kstyle = { frame = button, enter = function() W.Enter(button) end, leave = function() W.Leave(button) end },
}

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
	pcall(subjects.kstyle.leave)
	tip:Hide()
	blizzard.UpdateTooltip = nil
	env.SetCombat(false)
	write("unitTooltip", "always")
	env._units.player.name = "Tester"
end

-- Step(subject, run) runs a step as the client runs a script and gives what the player sees right after it: the error,
-- if any, and the tooltip when the subject owns it.
local function Step(subject, run)
	local ok, err = pcall(run)
	local shown = GT.Shown(tip)
	local own = shown ~= nil and shown.owner == subject.frame and shown or nil
	return { err = not ok and tostring(err) or nil, own = own }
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
					pcall(subjects.kstyle.enter)
					restore()
					otherOpens()
					assert(otherIntact(), where .. ": the other frame's tooltip opened")
					restore = take(need)
					pcall(exit.run)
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
	pcall(subjects.kstyle.enter)
	restore()
	env._units.player.name = "Renamed"
	for _ = 1, 3 do
		U.TooltipTick(env)
	end
	assert(not hinted(Step(subjects.kstyle, function() end)),
		need[2] .. " back while hovering: the refresh shows the right-click hint")
	reset()
end

-- 4. A piece lost while the tooltip is open and back before the next three refreshes: the tooltip is closed or shows
-- the current name, without the hint.
for _, need in ipairs(needs) do
	pcall(subjects.kstyle.enter)
	local restore = take(need)
	env._units.player.name = "Renamed"
	pcall(U.TooltipTick, env)
	restore()
	env._units.player.name = "Renamed again"
	for _ = 1, 3 do
		U.TooltipTick(env)
	end
	local seen = Step(subjects.kstyle, function() end)
	assert(not hinted(seen), need[2] .. " lost while open and back: the refresh shows the right-click hint")
	assert(seen.own == nil or seen.own.lines[1] == "Renamed again",
		need[2] .. " lost while open and back: the tooltip keeps showing an old name")
	reset()
end

-- 5. A piece lost while one unit frame's tooltip is open, then the pointer moves to another unit frame: the tooltip
-- shows the new frame's unit wherever Blizzard's own frames show it.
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
	pcall(move.from.enter)
	local restore = take(need)
	pcall(move.from.leave)
	pcall(move.enter)
	local shown = GT.Shown(tip)
	local showsTarget = shown ~= nil and shown.owner == move.to and shown.lines[1] == "Ogre"
	restore()
	pcall(move.leave)
	reset()
	return showsTarget
end
for _, need in ipairs(needs) do
	assert(MoveShowsTarget("kstyle", need) or not MoveShowsTarget("blizzard", need),
		need[2] .. " lost while open: the next unit frame does not show its unit where Blizzard's does")
end

-- 6. Each missing piece is logged once, however many are missing together, in a fresh client so nothing above has
-- logged them already.
do
	local fresh, freshK, freshNs = U.New()
	freshK.Options.Write("UnitFrames", "unitTooltip", "always")
	fresh.RunTimers()
	local freshButton = freshNs.Frames.Get("player").views[1].button
	local freshTip = fresh.GameTooltip
	local restoreSetUnit, restoreShow = take({ freshTip, "SetUnit" }), take({ freshTip, "Show" })
	for _ = 1, 3 do
		pcall(W.Enter, freshButton)
		pcall(W.Leave, freshButton)
	end
	local function Logged(prefix)
		local count = 0
		for _, entry in ipairs(fresh.KstyleUIDB and fresh.KstyleUIDB.devlog or {}) do
			if entry.module == "UnitFrames" and entry.message:sub(1, #prefix) == prefix then
				count = count + 1
			end
		end
		return count
	end
	assert(Logged("GameTooltip:SetUnit is missing") == 1 and Logged("GameTooltip:Show is missing") == 1,
		"two missing pieces are each logged once")

	-- Without FadeOut the tooltip closes with Hide, and that is logged once too.
	restoreSetUnit()
	restoreShow()
	take({ freshTip, "FadeOut" })
	for _ = 1, 3 do
		W.Enter(freshButton)
		assert(GT.Shown(freshTip), "with FadeOut missing hovering still opens the tooltip")
		W.Leave(freshButton)
		assert(GT.Shown(freshTip) == nil, "with FadeOut missing leaving closes the tooltip with Hide")
	end
	assert(Logged("GameTooltip:FadeOut is missing") == 1, "closing without FadeOut is logged once")
end

-- 7. A tooltip the frame could not close is never opened: with both owner checks or both ways to close missing,
-- hovering opens nothing over another frame's tooltip or on its own, and leaving leaves the other tooltip as it was.
for _, pair in ipairs({ { "IsOwned", "GetOwner" }, { "FadeOut", "Hide" } }) do
	for _, inCombat in ipairs({ false, true }) do
		local where = pair[1] .. " and " .. pair[2] .. " missing" .. (inCombat and " in combat" or "")
		env.SetCombat(inCombat)
		otherOpens()
		local restoreFirst, restoreSecond = take({ tip, pair[1] }), take({ tip, pair[2] })
		W.Enter(button)
		assert(otherIntact(), where .. ": hovering opens a tooltip it could not close over another frame's")
		W.Leave(button)
		assert(otherIntact(), where .. ": leaving leaves the other frame's tooltip as it was")
		restoreFirst()
		restoreSecond()
		tip:Hide()
		restoreFirst, restoreSecond = take({ tip, pair[1] }), take({ tip, pair[2] })
		local seen = Step(subjects.kstyle, subjects.kstyle.enter)
		assert(seen.err == nil and seen.own == nil, where .. ": hovering opens a tooltip it could not close")
		W.Leave(button)
		restoreFirst()
		restoreSecond()
		reset()
	end
end

assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
assert(#env._errors == 0, "a Lua error reached the player outside the steps above: " .. tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "KstyleUI catches no error: each one reaches the player as Blizzard's would")
print("test-unitframes-tooltip-missing: ok")
