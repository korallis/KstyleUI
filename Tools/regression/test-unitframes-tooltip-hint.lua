-- test-unitframes-tooltip-hint.lua: hovering any unit frame shows its unit's tooltip without Blizzard's "<Right click for Frame Settings>" hint, because right-click opens the unit menu (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local Frames = ns.Frames

local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

-- What the player sees on a hovered frame: the tooltip open, owned by the frame's button, holding the unit's own lines
-- and nothing else. Comparing every line, not looking for UNIT_POPUP_RIGHT_CLICK, catches the hint under any name.
local function expectUnitOnly(view, where)
	local shown = GT.Shown(env.GameTooltip)
	assert(shown, where .. ": the unit tooltip is open")
	assert(shown.owner == view.button, where .. ": the open tooltip is the hovered frame's")
	assert(shown.unit == view.unit, where .. ": the tooltip shows " .. view.unit .. ", not " .. tostring(shown.unit))
	local name = env._units[view.unit].name
	assert(#shown.lines == 1 and shown.lines[1] == name,
		where .. ": the tooltip holds only the unit's own lines, got " .. table.concat(shown.lines, " | "))
end

-- Positive control on a frame of Blizzard's own: Blizzard's helpers add the hint in this environment, so its absence
-- below is the module's doing.
local player = Frames.Get("player").views[1]
local blizzardFrame = env.CreateFrame("Button", "PlayerFrame", env.UIParent)
blizzardFrame.unit = "player"
env.UnitFrame_OnEnter(blizzardFrame)
local _, blizzard = U.Tooltip(env)
assert(#blizzard == 3 and blizzard[1] == env._units.player.name,
	"Blizzard's UnitFrame_OnEnter adds the blank line and the right-click hint under the unit, got " .. table.concat(blizzard, " | "))
env.UnitFrame_OnLeave(blizzardFrame)

U.SetUnit(env, "target", { name = "Ogre", level = 62, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "targettarget", { name = "Valerin", class = "PRIEST", level = 60, health = 10, healthMax = 20, isPlayer = true, reaction = 5 })
U.SetUnit(env, "focus", { name = "Elunara", level = 60, health = 2530, healthMax = 4010, reaction = 2, canAttack = true })
U.SetUnit(env, "focustarget", { name = "Gorbash", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 10, healthMax = 20, reaction = 5 })
for i = 1, 5 do
	U.SetUnit(env, "boss" .. i, { name = "Boss " .. i, level = -1, classification = "worldboss", health = 70, healthMax = 100, reaction = 2, canAttack = true })
end

-- Every view of every kind: hovering, each of the tooltip's own refreshes while it stays open (the unit renamed before
-- each, so a refresh that does not run shows the old name), and leaving.
local hovered = 0
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(Frames.Get(kind).views) do
		local button = view.button
		assert(button:GetAttribute("type2") == "togglemenu", view.unit .. ": right-click opens the unit menu")
		W.Enter(button)
		expectUnitOnly(view, view.unit .. " hovered")
		local unit = env._units[view.unit]
		local name = unit.name
		for tick = 1, 3 do
			unit.name = name .. " " .. tick
			U.TooltipTick(env)
			expectUnitOnly(view, view.unit .. " refresh " .. tick .. " while hovered")
		end
		unit.name = name
		W.Leave(button)
		assert(U.Tooltip(env) == nil, view.unit .. ": leaving closes the tooltip")
		assert(button.UpdateTooltip == nil, view.unit .. ": leaving stops the tooltip's refresh")
		hovered = hovered + 1
	end
end
assert(hovered == #U.KINDS - 1 + 5, "every frame and all five boss cards were hovered, got " .. hovered)
noErrors("hovering every unit frame")

-- The other ways a hovered frame's tooltip opens: leaving combat under Out of combat, and switching the setting back.
local target = Frames.Get("target").views[1]
write("unitTooltip", "noCombat")
env.SetCombat(true)
W.Enter(target.button)
assert(U.Tooltip(env) == nil, "Out of combat shows no tooltip in combat")
env.SetCombat(false)
expectUnitOnly(target, "leaving combat while hovered")
write("unitTooltip", "never")
assert(U.Tooltip(env) == nil, "switching to Never closes the open tooltip")
write("unitTooltip", "always")
expectUnitOnly(target, "switching back to Always while hovered")
W.Leave(target.button)
noErrors("the unit tooltip setting")

-- In combat the game blocks anchoring a protected frame. U.Lockdown marks the unit buttons protected and records any such
-- call, so the checks below that nothing was blocked cannot pass on a silent model.
U.Lockdown(env, ns)
local function nothingBlocked(where)
	assert(#env._blockedAnchors == 0, where .. ": the game blocks " .. tostring(env._blockedAnchors[1]))
end
env.SetCombat(true)
player.button:SetSize(player.button:GetSize())
local recorded = table.concat(env._blockedAnchors, " ")
assert(recorded == "Button:SetSize", "in combat the model records anchoring a protected unit button: " .. recorded)
env._blockedAnchors = {}

-- Hovered in combat with Always on, the tooltip shows the unit without the hint, refreshes, and the game blocks nothing.
W.Enter(player.button)
expectUnitOnly(player, "hovered in combat")
U.TooltipTick(env)
expectUnitOnly(player, "refreshed in combat")
W.Leave(player.button)
nothingBlocked("hovering in combat")
env.SetCombat(false)
noErrors("hovering in combat")

-- Hovered with every API present, the tooltip is the player's, anchored where Blizzard's helper puts it.
local tip = env.GameTooltip
W.Enter(player.button)
local shown = GT.Shown(tip)
assert(shown and shown.owner == player.button and shown.anchor == env.GameTooltipDefaultContainer,
	"the unit tooltip is the frame's and sits at the default tooltip anchor")
W.Leave(player.button)
assert(GT.Shown(tip) == nil, "leaving closes it")

-- Anything Blizzard's anchor helper or the unit tooltip needs, missing, skips the tooltip and nothing else, in and out
-- of combat with the unit tooltip on Always: no tooltip opens or is left open while the pointer stays, its refresh
-- runs and the setting goes to Never and back, the highlight still lights and clears, the skip is logged, and nothing
-- raises a Lua error or is blocked.
write("player.hoverBorder", true)
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	GT.CheckSkips(env, K, { "SetUnit", "Show", "FadeOut" }, {
		name = "the player frame" .. (combat and " in combat" or ""),
		enter = function() W.Enter(player.button) end,
		held = function()
			U.TooltipTick(env)
			write("unitTooltip", "never")
			write("unitTooltip", "always")
		end,
		leave = function() W.Leave(player.button) end,
		lit = function() return player.edge ~= nil and player.edge:IsShown() end,
	})
	nothingBlocked("hovering with a tooltip need missing" .. (combat and " in combat" or ""))
end
env.SetCombat(false)

-- A failure inside Blizzard's anchor helper, past what KstyleUI checks, is not hidden: with the Edit Mode tooltip
-- container holding no point, the helper's corner arithmetic fails and the error reaches the caller. The highlight
-- lights before the tooltip opens, so the failure cannot take it, and no tooltip is left open.
local container = env.GameTooltipDefaultContainer
rawset(container, "GetPoint", function() end)
local entered = pcall(W.Enter, player.button)
assert(not entered, "the anchor helper fails on a container with no point")
assert(player.edge and player.edge:IsShown(), "the anchor helper failing leaves the hover highlight lit")
assert(GT.Shown(tip) == nil, "the anchor helper failing opens no tooltip")
W.Leave(player.button)
assert(not player.edge:IsShown(), "leaving after the anchor helper failed clears the highlight")
assert(GT.Shown(tip) == nil, "leaving after the anchor helper failed leaves no tooltip open")
rawset(container, "GetPoint", nil)
noErrors("the anchor helper failing")

-- An API that goes missing while the tooltip is open stops its refresh instead of failing on every tick.
W.Enter(player.button)
expectUnitOnly(player, "hovered with every API present")
local setUnit = rawget(tip, "SetUnit")
rawset(tip, "SetUnit", false)
U.TooltipTick(env)
assert(player.button.UpdateTooltip == nil, "a refresh that cannot run leaves the tooltip no refresh to call")
U.TooltipTick(env)
rawset(tip, "SetUnit", setUnit)
W.Leave(player.button)
noErrors("an API lost while the tooltip is open")

-- With every API back, the tooltip opens again without the hint.
W.Enter(player.button)
expectUnitOnly(player, "hovered again once the APIs are back")
W.Leave(player.button)
assert(U.Tooltip(env) == nil, "leaving closes it")
noErrors("the APIs back")

print("test-unitframes-tooltip-hint: ok")
