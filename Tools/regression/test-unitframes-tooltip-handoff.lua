-- test-unitframes-tooltip-handoff.lua: while the shared GameTooltip changes hands around the unit frames, each unit frame raises only where staging's own code (KstyleUI 8c8c2f85, held verbatim in unit_tooltip_staging.lua) raises, shows what it shows less its blank line and right-click hint, and keeps its refresh set exactly where staging's frame does, step by step: when the pointer reaches a second unit frame before the first one's leave arrives; after the ordinary handoff, where the second frame's tooltip shows and a switch to Never or combat starting under Out of combat closes it; when the unit vanishes while hovered; when a fade is missing on leave and Never is chosen after; with any one name of staging's hover path missing, when another frame opens a tooltip owned by the hovered unit frame, whose line stays through the refresh as staging leaves it; and, with each name of the tooltip path missing for one draw, after a refresh from a set refresh and a hover from a set refresh or from none, in and out of combat, where a later refresh keeps or replaces another frame's tooltip as staging's does, because the draw leaves the refresh set exactly where staging's draw does (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local Staging = dofile("Tools/regression/unit_tooltip_staging.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local tip = env.GameTooltip
local typeMethods = getmetatable(tip).__index
local frameShow = getmetatable(typeMethods).__index(tip, "Show")
local HINT = env.UNIT_POPUP_RIGHT_CLICK
local FOREIGN = "Another frame's line"

local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
U.SetUnit(env, "target", { name = "Ogre", level = 62, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
local ogre = env._units.target
U.Lockdown(env, ns)
local other = env.CreateFrame("Button", "SomeAddonButton", env.UIParent)

-- KstyleUI's subject: the player and target frames' buttons, entered and left as the client does. The module follows the
-- setting and combat itself.
local kstyle = { frames = { player = ns.Frames.Get("player").views[1].button, target = ns.Frames.Get("target").views[1].button } }
function kstyle.enter(unit) W.Enter(kstyle.frames[unit]) end
function kstyle.leave(unit) W.Leave(kstyle.frames[unit]) end

-- Staging's subject: staging's handlers, verbatim, on frames of Blizzard's own, told of the setting and of combat
-- through its settings callback and PLAYER_REGEN handlers.
local staged = Staging.New(env, ns)
local staging = { frames = { player = staged.Frame("player"), target = staged.Frame("target") } }
function staging.enter(unit) staged.Enter(staging.frames[unit]) end
function staging.leave(unit) staged.Leave(staging.frames[unit]) end
staging.setting = staged.Setting
function staging.combat(on)
	if on then
		staged.CombatStart()
	else
		staged.CombatEnd()
	end
end

-- One name of the tooltip path ("GameTooltip:FadeOut", "GREEN_FONT_COLOR:GetRGB" or a global), taken away by writing
-- false over it, or for a string by removing it, and given back.
local taken = {}

-- What a step does. "show" opens another frame's tooltip with its own line, owned by that frame or, given a unit, by the
-- subject's frame for it.
local ACTIONS = {
	enter = function(s, unit) s.enter(unit) end,
	leave = function(s, unit) s.leave(unit) end,
	mode = function(s, value)
		write("unitTooltip", value)
		if s.setting then
			s.setting()
		end
	end,
	combat = function(s, on)
		env.SetCombat(on)
		if s.combat then
			s.combat(on)
		end
	end,
	show = function(s, unit)
		typeMethods.SetOwner(tip, unit and s.frames[unit] or other, "ANCHOR_RIGHT")
		typeMethods.AddLine(tip, FOREIGN)
		frameShow(tip)
	end,
	tick = function() U.TooltipTick(env) end,
	vanish = function(_, unit) env._units[unit] = nil end,
	take = function(_, name)
		local owner, key = Staging.Field(env, tip, name)
		taken[name] = { owner, key, rawget(owner, key) }
		if Staging.STRINGS[name] then
			rawset(owner, key, nil)
		else
			rawset(owner, key, false)
		end
	end,
	give = function(_, name)
		local entry = taken[name]
		rawset(entry[1], entry[2], entry[3])
		taken[name] = nil
	end,
}

-- A screen is "closed", or whose tooltip shows ("player", "target" or "other") and its lines. Staging's blank line and
-- right-click hint are dropped from its screen; KstyleUI's screen keeps every line.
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
	local lines = {}
	for _, line in ipairs(shown.lines) do
		if s ~= staging or line ~= " " and line ~= HINT then
			lines[#lines + 1] = line == " " and "BLANK" or line == HINT and "HINT" or tostring(line)
		end
	end
	return owner .. ": " .. table.concat(lines, " | ")
end

local function Reset()
	for name, entry in pairs(taken) do
		rawset(entry[1], entry[2], entry[3])
		taken[name] = nil
	end
	env._units.target = ogre
	for _, s in ipairs({ kstyle, staging }) do
		s.leave("player")
		s.leave("target")
	end
	typeMethods.Hide(tip)
	if env.InCombatLockdown() then
		ACTIONS.combat(staging, false)
	end
	ACTIONS.mode(staging, "always")
end

-- Which of the subject's frames would refresh on the tooltip's next tick, if GameTooltip named it as owner: those whose
-- UpdateTooltip GameTooltip_OnUpdate would call (Blizzard_GameTooltip/Mainline/GameTooltip.lua:456-458).
local function Refreshing(s)
	local names = {}
	for _, unit in ipairs({ "player", "target" }) do
		if s.frames[unit].UpdateTooltip then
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
	Reset()
	return seen
end

local PLAYER, TARGET, CLOSED = "player: Tester", "target: Ogre", "closed"
local cases = {
	-- The pointer reaches the target frame before the player frame's leave arrives. What shows after that leave depends
	-- on how long the client's fade takes, which the stand-in does not model (FU-DC14), so it is held to staging only.
	{ "the pointer reaches the target frame before the player frame's leave arrives, then leaves it", {
		{ "enter", "player", want = PLAYER }, { "enter", "target", want = TARGET }, { "leave", "player" }, { "tick" },
		{ "leave", "target" }, { "tick" } } },
	{ "the same, then a switch to Never", {
		{ "enter", "player" }, { "enter", "target", want = TARGET }, { "leave", "player" }, { "mode", "never" }, { "tick" },
		{ "mode", "always" }, { "leave", "target" } } },
	{ "the same under Out of combat, then combat starting and ending", {
		{ "mode", "noCombat" }, { "enter", "player" }, { "enter", "target", want = TARGET }, { "leave", "player" },
		{ "combat", true }, { "tick" }, { "combat", false }, { "leave", "target" } } },
	-- The ordinary handoff: the target frame's tooltip shows, and a switch to Never or combat starting closes it.
	{ "after the ordinary handoff, a switch to Never and back", {
		{ "enter", "player", want = PLAYER }, { "leave", "player" }, { "enter", "target", want = TARGET },
		{ "mode", "never", want = CLOSED }, { "mode", "always", want = TARGET }, { "leave", "target" } } },
	{ "after the ordinary handoff under Out of combat, combat starting and ending", {
		{ "mode", "noCombat" }, { "enter", "player", want = PLAYER }, { "leave", "player" }, { "enter", "target", want = TARGET },
		{ "combat", true, want = CLOSED }, { "combat", false, want = TARGET }, { "leave", "target" } } },
	-- The unit vanishing while its tooltip shows: the next refresh closes it and stops, as Blizzard's
	-- UnitFrame_UpdateTooltip does when SetUnit finds no unit.
	{ "the unit vanishing while hovered", {
		{ "enter", "target", want = TARGET }, { "vanish", "target" }, { "tick", want = CLOSED }, { "leave", "target" } } },
	-- A fade missing on leave raises before staging's leave lets go of the hovered frame, so a switch to Never still
	-- closes its tooltip.
	{ "a fade missing on leave, then a switch to Never", {
		{ "enter", "player", want = PLAYER }, { "take", "GameTooltip:FadeOut" }, { "leave", "player", raises = true },
		{ "give", "GameTooltip:FadeOut" }, { "mode", "never", want = CLOSED } } },
	-- Another frame opens a tooltip owned by the hovered unit frame. With every name present, the refresh redraws the unit
	-- over it, as staging's does.
	{ "every name present, another frame opens a tooltip owned by the hovered player frame, then a refresh", {
		{ "enter", "player", want = PLAYER }, { "show", "player", want = "player: " .. FOREIGN }, { "tick", want = PLAYER },
		{ "leave", "player" } } },
}
-- With one name of staging's hover path missing (UnitFrame_OnEnter, then UnitFrame_UpdateTooltip and the names it reaches
-- after SetUnit: Blizzard_UnitFrame/Mainline/UnitFrame.lua:387-405, Blizzard_SharedXML/SharedTooltipTemplates.lua:116-125,
-- 154-171), staging's hover installs no refresh, so the other frame's line stays through the refresh; the unit frame
-- leaves it too.
for _, name in ipairs({ "UnitFrame_OnEnter", "UnitFrame_UpdateTooltip", "GameTooltip_AddBlankLineToTooltip",
	"GameTooltip_AddBlankLinesToTooltip", "GameTooltip_AddInstructionLine", "GREEN_FONT_COLOR", "GREEN_FONT_COLOR:GetRGB" }) do
	cases[#cases + 1] = { name .. " missing, another frame opens a tooltip owned by the hovered player frame, then a refresh", {
		{ "take", name }, { "enter", "player" }, { "show", "player", want = "player: " .. FOREIGN },
		{ "tick", want = "player: " .. FOREIGN }, { "give", name }, { "leave", "player" } } }
end

-- Where a draw leaves the refresh decides whether a later refresh replaces a tooltip another frame opens on the hovered
-- frame. Staging's draw, Blizzard's UnitFrame_UpdateTooltip, sets the refresh to the UnitFrame_UpdateTooltip global only
-- after its hint lines and Show succeed, clears it when SetUnit finds no unit, and leaves it as it was when a step in
-- between raises (Blizzard_UnitFrame/Mainline/UnitFrame.lua:396-408). So with each name missing for one draw, nothing
-- missing included, a refresh from a set refresh, a hover from a set refresh (left set by a leave with UnitFrame_OnLeave
-- missing) and a hover from none, in and out of combat, are followed by another frame's tooltip on the hovered frame
-- and a refresh, which keeps or replaces its line as staging's does.
local DRAWS = {
	{ "a refresh from a set refresh", function(take, give)
		return { { "enter", "player" }, take, { "tick" }, give }
	end },
	{ "a hover from a refresh left set by a leave with UnitFrame_OnLeave missing", function(take, give)
		return { { "enter", "player" }, { "take", "UnitFrame_OnLeave" }, { "leave", "player" }, { "give", "UnitFrame_OnLeave" },
			take, { "enter", "player" }, give }
	end },
	{ "a hover from no refresh", function(take, give)
		return { { "enter", "player" }, { "leave", "player" }, take, { "enter", "player" }, give }
	end },
}
local function Present(list)
	local steps = {}
	for _, step in ipairs(list) do
		if step then
			steps[#steps + 1] = step
		end
	end
	return steps
end
for _, draw in ipairs(DRAWS) do
	for _, name in ipairs({ "nothing", unpack(Staging.NAMES) }) do
		for _, inCombat in ipairs({ false, true }) do
			local missing = name ~= "nothing"
			local steps = Present({ inCombat and { "combat", true }, unpack(draw[2](missing and { "take", name }, missing and { "give", name })) })
			steps[#steps + 1] = { "show", "player", want = "player: " .. FOREIGN }
			steps[#steps + 1] = { "tick" }
			steps[#steps + 1] = { "leave", "player" }
			cases[#cases + 1] = { string.format("%s missing for %s%s, then another frame's tooltip on the hovered player frame and a refresh",
				name, draw[1], inCombat and ", in combat" or ""), steps }
		end
	end
end

for _, case in ipairs(cases) do
	local name, steps = case[1], case[2]
	local ours, theirs = Run(kstyle, steps), Run(staging, steps)
	for i, step in ipairs(steps) do
		local at = name .. ", step " .. i .. " (" .. step[1] .. (step[2] ~= nil and " " .. tostring(step[2]) or "") .. ")"
		assert(not ours[i].screen:find("HINT", 1, true) and not ours[i].screen:find("BLANK", 1, true),
			at .. ": the unit frame's tooltip shows the right-click hint or its blank line, " .. ours[i].screen)
		if step.want then
			assert(ours[i].screen == step.want, at .. ": KstyleUI shows " .. ours[i].screen .. ", expected " .. step.want)
		end
		assert(step.raises == nil or ours[i].raised == step.raises, at .. ": the error reaches the player")
		assert(not ours[i].raised or theirs[i].raised, at .. ": KstyleUI raises where staging's code is quiet")
		assert(ours[i].screen == theirs[i].screen, at .. ": KstyleUI shows " .. ours[i].screen .. " where staging's frame shows "
			.. theirs[i].screen)
		assert(ours[i].refreshing == theirs[i].refreshing, at .. ": KstyleUI's frames that refresh are "
			.. ours[i].refreshing .. " where staging's are " .. theirs[i].refreshing)
	end
end

assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
print("test-unitframes-tooltip-handoff: ok")
