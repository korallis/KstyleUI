-- test-unitframes-tooltip-hint.lua: hovering any unit frame shows its unit's tooltip without Blizzard's "<Right click for Frame Settings>" hint, because right-click opens the unit menu; it passes the frame's hideStatusOnTooltip to SetUnit, anchors each draw through GameTooltip_SetDefaultAnchor and closes with FadeOut, as Blizzard's unit frames do, and on every frame its hover and refresh call GameTooltip exactly as a frame of Blizzard's own does less the blank line and the hint, so no blank line is left and nothing is resized (DC-20261207-14).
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

-- Blizzard's unit frames pass the frame's hideStatusOnTooltip to SetUnit (Blizzard_UnitFrame/Mainline/UnitFrame.lua:398),
-- as staging's buttons did through UnitFrame_OnEnter: every unit frame passes its own, on hover and on each refresh.
local function HideStatusSeen(view, flag)
	view.button.hideStatusOnTooltip = flag
	W.Enter(view.button)
	local onHover = GT.Shown(tip)
	U.TooltipTick(env)
	local refreshed = GT.Shown(tip)
	W.Leave(view.button)
	view.button.hideStatusOnTooltip = nil
	return onHover and onHover.hideStatus, refreshed and refreshed.hideStatus
end
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(Frames.Get(kind).views) do
		local onHover, refreshed = HideStatusSeen(view, true)
		assert(onHover == true and refreshed == true,
			view.unit .. ": SetUnit gets the frame's hideStatusOnTooltip, got " .. tostring(onHover) .. " and " .. tostring(refreshed))
		onHover, refreshed = HideStatusSeen(view, nil)
		assert(onHover == nil and refreshed == nil, view.unit .. ": SetUnit gets no hideStatus when the frame sets none")
	end
end

-- Each draw anchors through Blizzard's GameTooltip_SetDefaultAnchor, so whatever anchors that helper (the Tooltips
-- module's cursor and placed anchors) places unit tooltips too; leave closes with FadeOut, as Blizzard's
-- UnitFrame_OnLeave does.
local typeMethods = getmetatable(tip).__index
local helper = env.GameTooltip_SetDefaultAnchor
local anchored, closes = {}, {}
env.GameTooltip_SetDefaultAnchor = function(tooltip, parent)
	anchored[#anchored + 1] = tooltip == tip and parent == player.button
	return helper(tooltip, parent)
end
for _, method in ipairs({ "FadeOut", "Hide" }) do
	rawset(tip, method, function(self)
		closes[#closes + 1] = method
		return typeMethods[method](self)
	end)
end
W.Enter(player.button)
U.TooltipTick(env)
U.TooltipTick(env)
W.Leave(player.button)
env.GameTooltip_SetDefaultAnchor = helper
rawset(tip, "FadeOut", nil)
rawset(tip, "Hide", nil)
assert(#anchored == 3 and anchored[1] and anchored[2] and anchored[3],
	"the hover and both refreshes anchor the frame's tooltip through GameTooltip_SetDefaultAnchor")
assert(table.concat(closes, " ") == "FadeOut", "leave closes the tooltip with FadeOut alone, got " .. table.concat(closes, " "))

-- No stray blank line and nothing resized: on every unit frame, the calls a hover and a refresh make to GameTooltip are
-- exactly those a frame of Blizzard's own makes on the same unit, in the same order and with the same owner, anchor,
-- unit and hideStatus, less the blank line and the right-click hint its UnitFrame_UpdateTooltip adds before Show. The
-- client lays a tooltip out from its lines when it shows, and nothing here sizes it from Lua, so it draws the same
-- tooltip less those two lines.
local RECORDED = { "SetOwner", "ClearAllPoints", "SetPoint", "SetUnit", "AddLine", "ClearLines", "Show", "Hide", "FadeOut",
	"SetText", "SetWidth", "SetHeight", "SetSize", "SetMinimumWidth", "SetPadding" }
local function TooltipCalls(frame, run)
	local calls, kept = {}, {}
	local function label(value)
		if value == frame then return "frame" end
		if value == env.GameTooltipDefaultContainer then return "default container" end
		return tostring(value)
	end
	for i, method in ipairs(RECORDED) do
		kept[i] = rawget(tip, method)
		local original = tip[method]
		rawset(tip, method, function(self, ...)
			local args = {}
			for n = 1, select("#", ...) do
				args[n] = label((select(n, ...)))
			end
			calls[#calls + 1] = { method = method, first = args[1], text = method .. "(" .. table.concat(args, ", ") .. ")" }
			return original(self, ...)
		end)
	end
	run()
	for i, method in ipairs(RECORDED) do
		rawset(tip, method, kept[i])
	end
	return calls
end
local checked = 0
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(Frames.Get(kind).views) do
		local reference = env.CreateFrame("Button", nil, env.UIParent)
		reference.unit = view.unit
		local ours = TooltipCalls(view.button, function()
			W.Enter(view.button)
			U.TooltipTick(env)
		end)
		W.Leave(view.button)
		local theirs = TooltipCalls(reference, function()
			env.UnitFrame_OnEnter(reference)
			U.TooltipTick(env)
		end)
		env.UnitFrame_OnLeave(reference)
		local ourCalls, kept, dropped = {}, {}, 0
		for _, call in ipairs(ours) do
			ourCalls[#ourCalls + 1] = call.text
		end
		for _, call in ipairs(theirs) do
			if call.method == "AddLine" and (call.first == " " or call.first == env.UNIT_POPUP_RIGHT_CLICK) then
				dropped = dropped + 1
			else
				kept[#kept + 1] = call.text
			end
		end
		assert(dropped == 4, view.unit .. ": Blizzard's frame adds the blank line and the hint on hover and on refresh "
			.. "(positive control), got " .. dropped)
		assert(table.concat(ourCalls, " ") == table.concat(kept, " "), view.unit .. ": the unit frame's tooltip calls are "
			.. table.concat(ourCalls, " ") .. " where Blizzard's frame's, less the hint, are " .. table.concat(kept, " "))
		checked = checked + 1
	end
end
assert(checked == #U.KINDS - 1 + 5, "every frame and all five boss cards were compared, got " .. checked)
noErrors("comparing the tooltip calls")

print("test-unitframes-tooltip-hint: ok")
