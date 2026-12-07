-- test-unitframes-tooltip-hint.lua: hovering any unit frame shows its unit's tooltip without Blizzard's "<Right click for Frame Settings>" hint, because right-click opens the unit menu (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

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

-- The tooltip shows the view's unit with the lines the game writes for it and nothing under them.
local function expectUnitOnly(view, where)
	local unit, lines = U.Tooltip(env)
	assert(unit == view.unit, where .. ": the tooltip shows " .. view.unit .. ", not " .. tostring(unit))
	local name = env._units[view.unit].name
	assert(#lines == 1 and lines[1] == name,
		where .. ": the tooltip holds only the unit's own lines, got " .. table.concat(lines, " | "))
end

-- Positive control: Blizzard's own helper adds the hint in this environment, so its absence below is the module's doing.
local player = Frames.Get("player").views[1]
env.UnitFrame_OnEnter(player.button)
local _, blizzard = U.Tooltip(env)
assert(blizzard[#blizzard] == env.UNIT_POPUP_RIGHT_CLICK, "Blizzard's UnitFrame_OnEnter adds the right-click hint")
env.UnitFrame_OnLeave(player.button)

U.SetUnit(env, "target", { name = "Ogre", level = 62, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "targettarget", { name = "Valerin", class = "PRIEST", level = 60, health = 10, healthMax = 20, isPlayer = true, reaction = 5 })
U.SetUnit(env, "focus", { name = "Elunara", level = 60, health = 2530, healthMax = 4010, reaction = 2, canAttack = true })
U.SetUnit(env, "focustarget", { name = "Gorbash", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 10, healthMax = 20, reaction = 5 })
for i = 1, 5 do
	U.SetUnit(env, "boss" .. i, { name = "Boss " .. i, level = -1, classification = "worldboss", health = 70, healthMax = 100, reaction = 2, canAttack = true })
end

-- Every view of every kind: hovering, the tooltip's own refresh while it stays open, and leaving.
local hovered = 0
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(Frames.Get(kind).views) do
		local button = view.button
		assert(button:GetAttribute("type2") == "togglemenu", view.unit .. ": right-click opens the unit menu")
		W.Enter(button)
		expectUnitOnly(view, view.unit .. " hovered")
		local unit = env._units[view.unit]
		unit.name = unit.name .. " the Bold"
		U.TooltipTick(env)
		expectUnitOnly(view, view.unit .. " refreshed while hovered")
		W.Leave(button)
		assert(U.Tooltip(env) == nil, view.unit .. ": leaving closes the tooltip")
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

-- A missing tooltip API, frame or anchor dependency skips the tooltip and nothing else, in and out of combat with the
-- unit tooltip on Always: hovering opens no tooltip that could not be anchored or dismissed, a refresh, Never and
-- leaving leave none open, the highlight still lights and clears, and nothing raises a Lua error or is blocked.
-- SetOwner, SetPoint and SharedTooltipDefaultContainer are what GameTooltip_SetDefaultAnchor itself needs.
local tip = env.GameTooltip
local MISSING = {
	{ env, "GameTooltip", "GameTooltip" },
	{ env, "GameTooltip_SetDefaultAnchor", "GameTooltip_SetDefaultAnchor" },
	{ env, "SharedTooltipDefaultContainer", "SharedTooltipDefaultContainer" },
	{ tip, "SetOwner", "GameTooltip:SetOwner" },
	{ tip, "SetPoint", "GameTooltip:SetPoint" },
	{ tip, "SetUnit", "GameTooltip:SetUnit" },
	{ tip, "Show", "GameTooltip:Show" },
	{ tip, "FadeOut", "GameTooltip:FadeOut" },
}
local function closed(where)
	assert(U.Tooltip(env, tip) == nil, where .. ": a tooltip is left open")
end
write("player.hoverBorder", true)
for _, missing in ipairs(MISSING) do
	local holder, key, label = missing[1], missing[2], missing[3]
	local kept = holder[key]
	holder[key] = nil
	for _, combat in ipairs({ false, true }) do
		local where = label .. " missing" .. (combat and " in combat" or "")
		env.SetCombat(combat)
		W.Enter(player.button)
		assert(player.edge and player.edge:IsShown(), where .. ": hovering still lights the highlight")
		closed(where .. ", hovered")
		U.TooltipTick(env)
		closed(where .. ", refreshed")
		write("unitTooltip", "never")
		closed(where .. ", switched to Never")
		write("unitTooltip", "always")
		closed(where .. ", switched back to Always")
		W.Leave(player.button)
		assert(not player.edge:IsShown(), where .. ": leaving clears the highlight")
		closed(where .. ", left")
		nothingBlocked(where)
		noErrors(where)
	end
	holder[key] = kept
end
env.SetCombat(false)

-- A failure inside Blizzard's anchor helper, past what the handler checks, is not hidden: the error still reaches the
-- caller. The highlight lights before the tooltip opens, so the failure cannot take it, and no tooltip is left open.
local container = env.SharedTooltipDefaultContainer
local getPoint = container.GetPoint
container.GetPoint = nil
local entered = pcall(W.Enter, player.button)
assert(not entered, "the anchor helper fails without its container's GetPoint")
assert(player.edge and player.edge:IsShown(), "the anchor helper failing leaves the hover highlight lit")
closed("the anchor helper failing")
W.Leave(player.button)
assert(not player.edge:IsShown(), "leaving after the anchor helper failed clears the highlight")
closed("left after the anchor helper failed")
container.GetPoint = getPoint
noErrors("the anchor helper failing")

-- An API that goes missing while the tooltip is open stops its refresh instead of failing on every tick.
W.Enter(player.button)
expectUnitOnly(player, "hovered with every API present")
local setUnit = tip.SetUnit
tip.SetUnit = nil
U.TooltipTick(env)
assert(player.button.UpdateTooltip == nil, "a refresh that cannot run leaves the tooltip no refresh to call")
U.TooltipTick(env)
tip.SetUnit = setUnit
W.Leave(player.button)
noErrors("an API lost while the tooltip is open")

-- With every API back, the tooltip opens again without the hint.
W.Enter(player.button)
expectUnitOnly(player, "hovered again once the APIs are back")
W.Leave(player.button)
assert(U.Tooltip(env) == nil, "leaving closes it")
noErrors("the APIs back")

print("test-unitframes-tooltip-hint: ok")
