-- test-unitframes-tooltip-fallback.lua: a unit frame tooltip KstyleUI cannot open its own way opens Blizzard's way, logged once, and fails only where Blizzard's own frame fails; hiding it never closes another frame's tooltip (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local Frames = ns.Frames
local tip = env.GameTooltip
local player = Frames.Get("player").views[1]
local button = player.button

local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
write("unitTooltip", "always")
write("player.hoverBorder", true)

local function lit()
	return player.edge ~= nil and player.edge:IsShown()
end

-- Missing(name) -> how many times the unit frames logged name missing.
local function Missing(name)
	local message, count = name .. " is missing", 0
	for _, entry in ipairs(env.KstyleUIDB and env.KstyleUIDB.devlog or {}) do
		if entry.module == "UnitFrames" and entry.message:sub(1, #message) == message then
			count = count + 1
		end
	end
	return count
end

-- Each case is held to a frame of Blizzard's own, hovered through Blizzard's own handlers with the same piece missing.
local blizzard = env.CreateFrame("Button", "PlayerFrame", env.UIParent)
blizzard.unit = "player"
local hovers = {
	blizzard = {
		frame = blizzard,
		enter = function() env.UnitFrame_OnEnter(blizzard) end,
		leave = function() env.UnitFrame_OnLeave(blizzard) end,
	},
	kstyle = {
		frame = button,
		enter = function() W.Enter(button) end,
		leave = function() W.Leave(button) end,
	},
}

-- Seen(hover, step) runs a step as the client runs a script, the error reaching the player, and gives what the player
-- sees after it: the error (nil without one), whose tooltip is open ("closed" when none is), and the tooltip with its
-- lines.
local function Seen(hover, step)
	local ok, err = pcall(step)
	local shown = GT.Shown(tip)
	local open, view = "closed", "closed"
	if shown then
		open = shown.owner == hover.frame and "the hovered frame's" or tostring(shown.owner)
		view = open .. ": " .. table.concat(shown.lines, " | ")
	end
	return { err = not ok and tostring(err) or nil, open = open, view = view }
end

local function tick()
	U.TooltipTick(env)
end

local function closeTooltip()
	tip:Hide()
	blizzard.UpdateTooltip = nil
end

local function same(where, step, ours, theirs)
	assert(ours.err == theirs.err, where .. ", " .. step .. ": KstyleUI raises " .. tostring(ours.err)
		.. " where Blizzard's frame raises " .. tostring(theirs.err))
	assert(ours.view == theirs.view, where .. ", " .. step .. ": KstyleUI shows " .. ours.view
		.. " where Blizzard's frame shows " .. theirs.view)
end

-- The normal path: everything there, KstyleUI's own tooltip, without the hint, and nothing logged.
W.Enter(button)
local shown = GT.Shown(tip)
assert(shown and shown.owner == button and #shown.lines == 1, "with everything there the frame opens its own tooltip")
W.Leave(button)
assert(GT.Shown(tip) == nil, "leaving closes it")
for _, name in ipairs({ "GameTooltip_SetDefaultAnchor", "GameTooltip", "UnitFrame_OnEnter", "UnitFrame_OnLeave" }) do
	assert(Missing(name) == 0, "nothing is logged missing on a whole client: " .. name)
end

-- KstyleUI's own path calls the anchor helper, SetUnit, Show, IsOwned and FadeOut: it checks them, logs the first one
-- missing and hands the frame to Blizzard's handlers, which show the hint and raise where they raise for Blizzard's
-- frames. What only Blizzard's anchor helper reaches, KstyleUI does not check: the helper raises on it for every frame.
local needs = {
	{ env, "GameTooltip_SetDefaultAnchor", false, "GameTooltip_SetDefaultAnchor" },
	{ env, "GameTooltip", false, "GameTooltip" },
	{ tip, "SetUnit", false, "GameTooltip:SetUnit" },
	{ tip, "Show", false, "GameTooltip:Show" },
	{ tip, "IsOwned", false, "GameTooltip:IsOwned" },
	{ tip, "FadeOut", false, "GameTooltip:FadeOut" },
	{ tip, "SetOwner", false },
	{ tip, "SetPoint", false },
	{ env, "SharedTooltipDefaultContainer", false },
	{ env.GameTooltipDefaultContainer, "GetPoint", function() end },
}

local function without(need, run)
	local holder, key, stand = need[1], need[2], need[3]
	local kept = rawget(holder, key)
	rawset(holder, key, stand)
	run()
	rawset(holder, key, kept)
	closeTooltip()
end

local function name(need)
	return need[4] or (tostring(need[2]) .. " (Blizzard's helper only)")
end

U.Lockdown(env, ns)
env.SetCombat(true)
button:SetSize(button:GetSize())
assert(table.concat(env._blockedAnchors, " ") == "Button:SetSize", "in combat the model records anchoring a protected unit button")
env._blockedAnchors = {}
env.SetCombat(false)

for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	local during = combat and " in combat" or ""
	for _, need in ipairs(needs) do
		-- Missing from the start: hovering, the tooltip's refresh and leaving.
		local where = name(need) .. " missing" .. during
		local seen = {}
		without(need, function()
			for _, side in ipairs({ "blizzard", "kstyle" }) do
				local hover = hovers[side]
				seen[side] = { enter = Seen(hover, hover.enter) }
				if side == "kstyle" then
					assert(lit(), where .. ": hovering lights the frame")
				end
				seen[side].tick = Seen(hover, tick)
				seen[side].leave = Seen(hover, hover.leave)
				closeTooltip()
			end
		end)
		for _, step in ipairs({ "enter", "tick", "leave" }) do
			same(where, step, seen.kstyle[step], seen.blizzard[step])
		end
		assert(not lit(), where .. ": leaving clears the highlight")
		assert(button.UpdateTooltip == nil, where .. ": leaving stops the frame's refresh")
		assert(Missing(name(need)) == (need[4] and 1 or 0),
			where .. ": KstyleUI logs it once when it checks it, got " .. Missing(name(need)))

		-- Lost while the tooltip is open: the refresh raises only where Blizzard's does, and leaving leaves open only
		-- what Blizzard's frame leaves open. A tooltip both leave open keeps the lines it had, and KstyleUI's had no hint.
		where = name(need) .. " lost while open" .. during
		for _, side in ipairs({ "blizzard", "kstyle" }) do
			local hover = hovers[side]
			hover.enter()
			without(need, function()
				seen[side] = { tick = Seen(hover, tick), leave = Seen(hover, hover.leave) }
			end)
		end
		assert(seen.kstyle.tick.err == seen.blizzard.tick.err, where .. ": the refresh raises " .. tostring(seen.kstyle.tick.err)
			.. " where Blizzard's raises " .. tostring(seen.blizzard.tick.err))
		if not seen.kstyle.tick.err then
			same(where, "tick", seen.kstyle.tick, seen.blizzard.tick)
		end
		local ours, theirs = seen.kstyle.leave, seen.blizzard.leave
		assert(ours.err == theirs.err, where .. ", leave: KstyleUI raises " .. tostring(ours.err)
			.. " where Blizzard's frame raises " .. tostring(theirs.err))
		assert(ours.open == theirs.open, where .. ", leave: KstyleUI leaves " .. ours.open
			.. " open where Blizzard's frame leaves " .. theirs.open)
		assert(button.UpdateTooltip == nil, where .. ": leaving stops the frame's refresh")
	end
	assert(#env._blockedAnchors == 0, "hovering with a piece missing" .. during .. ": the game blocks " .. tostring(env._blockedAnchors[1]))
end
env.SetCombat(false)
assert(K.ErrorCount() == 0, "KstyleUI catches no error: each one reaches the player as Blizzard's would")

-- Hiding KstyleUI's tooltip never closes another frame's. Blizzard's player frame stands for any frame that opens the
-- tooltip while a unit frame is hovered.
local function otherOpens()
	env.UnitFrame_OnEnter(blizzard)
end
local function expectOther(where)
	local open = GT.Shown(tip)
	assert(open and open.owner == blizzard, where .. ": the other frame's tooltip stays open")
	closeTooltip()
end

write("unitTooltip", "never")
otherOpens()
W.Enter(button)
W.Leave(button)
expectOther("hovering and leaving a unit frame with Unit tooltips on Never")

write("unitTooltip", "always")
W.Enter(button)
otherOpens()
W.Leave(button)
assert(button.UpdateTooltip == nil, "leaving after another frame took the tooltip stops the unit frame's refresh")
expectOther("leaving a unit frame after another frame took the tooltip")

W.Enter(button)
otherOpens()
write("unitTooltip", "never")
expectOther("switching to Never after another frame took the tooltip")
W.Leave(button)

write("unitTooltip", "noCombat")
W.Enter(button)
otherOpens()
env.SetCombat(true)
assert(button.UpdateTooltip == nil, "combat starting under Out of combat stops the unit frame's refresh")
otherOpens()
W.Leave(button)
expectOther("combat starting under Out of combat after another frame took the tooltip")
env.SetCombat(false)

-- The same with KstyleUI's own path unable to run: a frame that asked for no tooltip hands nothing to Blizzard's
-- UnitFrame_OnLeave, which would close whatever tooltip is open.
write("unitTooltip", "never")
local isOwned = rawget(tip, "IsOwned")
rawset(tip, "IsOwned", false)
otherOpens()
W.Enter(button)
W.Leave(button)
expectOther("hovering and leaving with Never while KstyleUI's own path cannot run")

-- With Blizzard's UnitFrame_OnEnter gone as well there is nothing to hand over to: hovering logs it, opens nothing and
-- does not run UnitFrame_OnLeave in its place, which would close another frame's tooltip.
write("unitTooltip", "always")
local onEnter = env.UnitFrame_OnEnter
otherOpens()
env.UnitFrame_OnEnter = nil
W.Enter(button)
local open = GT.Shown(tip)
assert(open and open.owner == blizzard, "hovering with UnitFrame_OnEnter missing leaves the other frame's tooltip open")
assert(Missing("UnitFrame_OnEnter") == 1, "hovering with UnitFrame_OnEnter missing logs it")
W.Leave(button)
env.UnitFrame_OnEnter = onEnter
closeTooltip()

-- With UnitFrame_OnLeave gone, leaving logs it and raises nothing; the tooltip stays until another replaces it, and the
-- frame's refresh stops so it does not keep it alive.
local onLeave = env.UnitFrame_OnLeave
env.UnitFrame_OnLeave = nil
W.Enter(button)
W.Leave(button)
assert(Missing("UnitFrame_OnLeave") == 1, "leaving with UnitFrame_OnLeave missing logs it")
assert(button.UpdateTooltip == nil, "leaving with UnitFrame_OnLeave missing stops the frame's refresh")
env.UnitFrame_OnLeave = onLeave
rawset(tip, "IsOwned", isOwned)
closeTooltip()

assert(#env._errors == 0, "no Lua error reached the player outside the cases above: " .. tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "KstyleUI caught no error")
print("test-unitframes-tooltip-fallback: ok")
