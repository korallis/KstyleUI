-- test-unitframes-tooltip-handoff.lua: while the shared GameTooltip changes hands around the unit frames (the pointer reaching a second unit frame before the first one's leave arrives, another frame's tooltip opening, closing, clearing or reusing a unit frame as its owner, the unit vanishing, a fade that raises), each unit frame raises exactly where staging's frame raises, shows exactly what it shows, less its blank line and right-click hint, and keeps its refresh set exactly where staging's frame does, step by step: no tooltip is left open after the pointer has gone, another frame's tooltip stays as it was wherever the unit frame draws and closes nothing, and where staging's and Blizzard's own frames fade or redraw over another frame's tooltip, the unit frame does the same (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local tip = env.GameTooltip
local typeMethods = getmetatable(tip).__index
local HINT = env.UNIT_POPUP_RIGHT_CLICK
local FOREIGN = "Another frame's line"

local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
write("player.hoverBorder", true)
U.SetUnit(env, "target", { name = "Ogre", level = 62, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
local ogre = env._units.target
U.Lockdown(env, ns)
local other = env.CreateFrame("Button", "SomeAddonButton", env.UIParent)

-- KstyleUI's subject: the player and target frames' buttons, entered and left as the client does. The module follows the
-- setting and combat itself.
local playerView = ns.Frames.Get("player").views[1]
local kstyle = { frames = { player = playerView.button, target = ns.Frames.Get("target").views[1].button } }
function kstyle.enter(unit) W.Enter(kstyle.frames[unit]) end
function kstyle.leave(unit) W.Leave(kstyle.frames[unit]) end
function kstyle.react() end

-- Staging's subject: staging at 8c8c2f85 (KstyleUI_UnitFrames/Frames.lua:239-263, 1018-1019 and 1157-1162) called
-- Blizzard's UnitFrame_OnEnter and UnitFrame_OnLeave from its buttons, and on a change of the setting or of combat
-- called them again for the hovered button; this runs that on frames of Blizzard's own, calling the handlers as
-- Blizzard's own frame does, without staging's checks that skipped a missing one without a word.
local staging = { frames = {} }
for _, unit in ipairs({ "player", "target" }) do
	local frame = env.CreateFrame("Button", nil, env.UIParent)
	frame.unit = unit
	staging.frames[unit] = frame
end
local stagingHovered
local function StagingTooltip(frame, combat)
	local mode = ns.Settings.Module().unitTooltip
	local show = mode == "always" or mode == "noCombat" and not combat
	if show ~= frame.tip then
		frame.tip = show
		local fn = show and env.UnitFrame_OnEnter or env.UnitFrame_OnLeave
		fn(frame)
	end
end
function staging.enter(unit)
	local frame = staging.frames[unit]
	stagingHovered, frame.tip = frame, false
	StagingTooltip(frame, env.InCombatLockdown())
end
function staging.leave(unit)
	local frame = staging.frames[unit]
	stagingHovered, frame.tip = nil, nil
	env.UnitFrame_OnLeave(frame)
end
function staging.react()
	if stagingHovered then
		StagingTooltip(stagingHovered, env.InCombatLockdown())
	end
end

-- What a step does. "show" opens another frame's tooltip, owned by that frame or, given a unit, by the subject's frame
-- for it; "hide" closes the tooltip through its own Hide, as another addon would; "clear" replaces its lines without
-- closing it; "vanish" takes the unit away; "breakFade" makes the tooltip's FadeOut raise and "mendFade" gives it back.
local ACTIONS = {
	enter = function(s, unit) s.enter(unit) end,
	leave = function(s, unit) s.leave(unit) end,
	mode = function(s, value)
		write("unitTooltip", value)
		s.react()
	end,
	combat = function(s, on)
		env.SetCombat(on)
		s.react()
	end,
	show = function(s, unit)
		tip:SetOwner(unit and s.frames[unit] or other, "ANCHOR_RIGHT")
		tip:AddLine(FOREIGN)
		tip:Show()
	end,
	hide = function() tip:Hide() end,
	clear = function()
		tip:ClearLines()
		tip:AddLine(FOREIGN)
	end,
	tick = function() U.TooltipTick(env) end,
	vanish = function(_, unit) env._units[unit] = nil end,
	breakFade = function() rawset(tip, "FadeOut", function() error("FadeOut refused") end) end,
	mendFade = function() rawset(tip, "FadeOut", nil) end,
}

-- A screen is "closed", or whose tooltip shows ("player", "target" or "other") and its lines. Staging's frame's blank
-- line and right-click hint are dropped from its screen; KstyleUI's screen keeps every line.
local function Screen(s)
	local shown = GT.Shown(tip)
	if shown == nil then
		return "closed"
	end
	local owner = shown.owner == other and "other" or "unknown"
	for _, unit in ipairs({ "player", "target" }) do
		if shown.owner == s.frames[unit] then
			owner = unit
		end
	end
	local lines = { unpack(shown.lines) }
	if s == staging and lines[#lines] == HINT and lines[#lines - 1] == " " then
		lines[#lines], lines[#lines - 1] = nil, nil
	end
	return owner .. ": " .. table.concat(lines, " | ")
end

local function Reset()
	rawset(tip, "FadeOut", nil)
	env._units.target = ogre
	for _, s in ipairs({ kstyle, staging }) do
		s.leave("player")
		s.leave("target")
	end
	typeMethods.Hide(tip)
	if env.InCombatLockdown() then
		env.SetCombat(false)
	end
	write("unitTooltip", "always")
end

-- Which of the subject's frames would refresh on the tooltip's next tick, if GameTooltip named it as owner.
local function Refreshing(s)
	local names = {}
	for _, unit in ipairs({ "player", "target" }) do
		if s.frames[unit].UpdateTooltip ~= nil then
			names[#names + 1] = unit
		end
	end
	return #names > 0 and table.concat(names, " and ") or "none"
end

local function Run(s, steps)
	Reset()
	local seen = {}
	for i, step in ipairs(steps) do
		local raised, caught = #env._errors, K.ErrorCount()
		local ok = pcall(ACTIONS[step[1]], s, step[2])
		seen[i] = { raised = not ok or #env._errors > raised or K.ErrorCount() > caught, screen = Screen(s),
			refreshing = Refreshing(s) }
	end
	return seen
end

local PLAYER, TARGET, OTHER, CLOSED = "player: Tester", "target: Ogre", "other: " .. FOREIGN, "closed"
local cases = {
	-- No tooltip is left open once the pointer has gone, whatever order the leaves arrive in.
	{ "the pointer reaches the target frame before the player frame's leave arrives, then leaves it", {
		{ "enter", "player", want = PLAYER }, { "enter", "target", want = TARGET }, { "leave", "player", want = CLOSED },
		{ "tick", want = CLOSED }, { "leave", "target", want = CLOSED }, { "tick", want = CLOSED } } },
	{ "the same, then a switch to Never", {
		{ "enter", "player" }, { "enter", "target" }, { "leave", "player" }, { "mode", "never", want = CLOSED },
		{ "tick", want = CLOSED }, { "mode", "always" }, { "leave", "target", want = CLOSED } } },
	{ "the same under Out of combat, then combat starting and ending", {
		{ "mode", "noCombat" }, { "enter", "player" }, { "enter", "target", want = TARGET }, { "leave", "player" },
		{ "combat", true, want = CLOSED }, { "tick", want = CLOSED }, { "combat", false },
		{ "leave", "target", want = CLOSED } } },
	-- Another frame's tooltip stays as it was wherever the unit frame draws and closes nothing.
	{ "another frame's tooltip refreshes while a unit frame is hovered", {
		{ "enter", "player" }, { "show", want = OTHER }, { "tick", want = OTHER } } },
	{ "hovering under Never", {
		{ "mode", "never" }, { "show" }, { "enter", "player", want = OTHER }, { "tick", want = OTHER } } },
	{ "hovering in combat under Out of combat", {
		{ "mode", "noCombat" }, { "combat", true }, { "show" }, { "enter", "player", want = OTHER }, { "tick", want = OTHER } } },
	{ "combat starting and ending under Always", {
		{ "enter", "player" }, { "show" }, { "combat", true, want = OTHER }, { "combat", false, want = OTHER } } },
	{ "switches that leave the tooltip shown or hidden as it was", {
		{ "enter", "player" }, { "show" }, { "mode", "noCombat", want = OTHER }, { "mode", "always", want = OTHER },
		{ "mode", "never" }, { "show" }, { "combat", true }, { "mode", "noCombat", want = OTHER } } },
	-- Where staging's and Blizzard's own frames fade or redraw over another frame's tooltip, so does the unit frame: its
	-- leave is Blizzard's UnitFrame_OnLeave, which fades whatever GameTooltip shows, and its refresh redraws for whichever
	-- frame GameTooltip names as owner.
	{ "leave while another frame's tooltip shows", {
		{ "enter", "player" }, { "show" }, { "leave", "player", want = CLOSED } } },
	{ "leave under Never while another frame's tooltip shows", {
		{ "mode", "never" }, { "show" }, { "enter", "player", want = OTHER }, { "leave", "player", want = CLOSED } } },
	{ "a switch to Never while another frame's tooltip shows", {
		{ "enter", "player" }, { "show" }, { "mode", "never", want = CLOSED } } },
	{ "combat starting under Out of combat while another frame's tooltip shows", {
		{ "mode", "noCombat" }, { "enter", "player" }, { "show" }, { "combat", true, want = CLOSED } } },
	{ "the switch back to Always while another frame's tooltip shows", {
		{ "enter", "player" }, { "show" }, { "mode", "never" }, { "show" }, { "mode", "always", want = PLAYER } } },
	{ "combat ending under Out of combat while another frame's tooltip shows", {
		{ "mode", "noCombat" }, { "enter", "player" }, { "show" }, { "combat", true }, { "show" },
		{ "combat", false, want = PLAYER } } },
	{ "another frame closes the tooltip and reopens it on the hovered unit frame, then a refresh", {
		{ "enter", "player" }, { "hide", want = CLOSED }, { "show", "player", want = "player: " .. FOREIGN },
		{ "tick", want = PLAYER } } },
	{ "another frame rewrites the hovered unit frame's tooltip, then a refresh", {
		{ "enter", "player" }, { "clear", want = "player: " .. FOREIGN }, { "tick", want = PLAYER } } },
	{ "another frame reopens the tooltip on the hovered unit frame, then leave", {
		{ "enter", "player" }, { "hide" }, { "show", "player" }, { "leave", "player", want = CLOSED } } },
	{ "under Never, another frame opens the tooltip on a unit frame, then hover and leave", {
		{ "mode", "never" }, { "show", "player" }, { "enter", "player", want = "player: " .. FOREIGN },
		{ "leave", "player", want = CLOSED } } },
	-- The unit vanishing while its tooltip shows: the next refresh closes it, as Blizzard's UnitFrame_UpdateTooltip does
	-- when SetUnit finds no unit.
	{ "the unit vanishing while hovered", {
		{ "enter", "target", want = TARGET }, { "vanish", "target" }, { "tick", want = CLOSED },
		{ "leave", "target", want = CLOSED } } },
	-- A fade that raises reaches the player, and the next leave closes the tooltip.
	{ "a fade that raises at a switch to Never, then leave", {
		{ "enter", "player" }, { "breakFade" }, { "mode", "never", raises = true, want = PLAYER }, { "mendFade" },
		{ "tick", want = PLAYER }, { "leave", "player", want = CLOSED } } },
	{ "a fade that raises at combat start under Out of combat, then leave", {
		{ "mode", "noCombat" }, { "enter", "player" }, { "breakFade" }, { "combat", true, raises = true, want = PLAYER },
		{ "mendFade" }, { "leave", "player", want = CLOSED } } },
	{ "a fade that raises on leave, then hover and leave", {
		{ "enter", "player" }, { "breakFade" }, { "leave", "player", raises = true, want = PLAYER }, { "mendFade" },
		{ "tick", want = PLAYER }, { "enter", "player", want = PLAYER }, { "leave", "player", want = CLOSED } } },
}

for _, case in ipairs(cases) do
	local name, steps = case[1], case[2]
	local ours, theirs = Run(kstyle, steps), Run(staging, steps)
	for i, step in ipairs(steps) do
		local at = name .. ", step " .. i .. " (" .. step[1] .. (step[2] ~= nil and " " .. tostring(step[2]) or "") .. ")"
		assert(not ours[i].screen:find(HINT, 1, true), at .. ": the unit frame's tooltip shows the right-click hint")
		if step.want then
			assert(ours[i].screen == step.want, at .. ": KstyleUI shows " .. ours[i].screen .. ", expected " .. step.want)
		end
		assert(step.raises == nil or ours[i].raised == step.raises, at .. ": the error reaches the player")
		assert(ours[i].raised == theirs[i].raised, at .. ": KstyleUI " .. (ours[i].raised and "raises" or "is quiet")
			.. " where staging's frame " .. (theirs[i].raised and "raises" or "is quiet"))
		assert(ours[i].screen == theirs[i].screen, at .. ": KstyleUI shows " .. ours[i].screen .. " where staging's frame shows "
			.. theirs[i].screen)
		assert(ours[i].refreshing == theirs[i].refreshing, at .. ": KstyleUI's frames that refresh are "
			.. ours[i].refreshing .. " where staging's are " .. theirs[i].refreshing)
	end
end

-- The highlight goes with the pointer even when the tooltip fails: it lights before the tooltip is drawn and clears
-- before it is closed, so a draw or a fade that raises leaves it as the pointer left it.
local function lit()
	return playerView.edge ~= nil and playerView.edge:IsShown()
end
Reset()
W.Enter(playerView.button)
assert(lit(), "hovering lights the player frame (positive control)")
W.Leave(playerView.button)
assert(not lit(), "leaving clears the highlight (positive control)")
local function Raises(run)
	local raised, caught = #env._errors, K.ErrorCount()
	local ok = pcall(run)
	return not ok or #env._errors > raised or K.ErrorCount() > caught
end
local anchor = env.GameTooltip_SetDefaultAnchor
env.GameTooltip_SetDefaultAnchor = function() error("anchor refused") end
assert(Raises(function() W.Enter(playerView.button) end), "the hover's error reaches the player")
env.GameTooltip_SetDefaultAnchor = anchor
assert(lit(), "a hover whose tooltip raises still lights the frame under the pointer")
W.Leave(playerView.button)
W.Enter(playerView.button)
ACTIONS.breakFade()
assert(Raises(function() W.Leave(playerView.button) end), "the leave's error reaches the player")
ACTIONS.mendFade()
assert(not lit(), "a leave whose fade raises still clears the highlight")
Reset()

assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
print("test-unitframes-tooltip-handoff: ok")
