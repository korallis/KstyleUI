-- test-unitframes-tooltip-missing-names.lua: with any one name of the unit tooltip path missing, a unit frame adds no fault that staging's own code (KstyleUI 8c8c2f85, held verbatim in unit_tooltip_staging.lua) lacks in the same state. On all 11 buttons, through hover, refresh and leave in and out of combat, a switch to Never and back, combat under Out of combat, the unit vanishing and coming back, and another frame reopening the tooltip on the hovered button, with the name missing from the start, while the tooltip is open or for a moment, the unit frame raises only where staging raises, never shows the right-click hint or its blank line, and leaves no tooltip stuck open, stale or replaced where staging does not. Its OnEnter and OnLeave are staging's, word for word, and its tooltip selector keeps staging's checks (DC-20261207-14).
local U = dofile("Tools/regression/unitframes_env.lua")
local Staging = dofile("Tools/regression/unit_tooltip_staging.lua")
local W, GT = U.W, U.GT

local env, K, ns = U.New()
local function write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
write("unitTooltip", "always")
U.SetUnit(env, "target", { name = "Ogre", level = 62, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "targettarget", { name = "Valerin", class = "PRIEST", level = 60, health = 10, healthMax = 20, isPlayer = true, reaction = 5 })
U.SetUnit(env, "focus", { name = "Elunara", level = 60, health = 2530, healthMax = 4010, reaction = 2, canAttack = true })
U.SetUnit(env, "focustarget", { name = "Gorbash", level = 60, health = 3000, healthMax = 4000, reaction = 2, canAttack = true })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 10, healthMax = 20, reaction = 5 })
for i = 1, 5 do
	U.SetUnit(env, "boss" .. i, { name = "Boss " .. i, level = -1, classification = "worldboss", health = 70, healthMax = 100, reaction = 2, canAttack = true })
end
U.Lockdown(env, ns)
local tip = env.GameTooltip
local typeMethods = getmetatable(tip).__index
local frameShow = getmetatable(typeMethods).__index(tip, "Show")
local HINT = env.UNIT_POPUP_RIGHT_CLICK
local FOREIGN = "Another frame's line"
local staging = Staging.New(env, ns)

local views = {}
for _, kind in ipairs(U.KINDS) do
	for _, view in ipairs(ns.Frames.Get(kind).views) do
		views[#views + 1] = view
	end
end
assert(#views == 11, "the test covers all 11 unit frame buttons, got " .. #views)

-- The stand-in's SetUnit follows Blizzard's data handler: each field it reaches, taken away, makes it raise, and a
-- refusal of the caller returns false and leaves the tooltip as it was.
do
	local other = env.CreateFrame("Button", nil, env.UIParent)
	local function Raises(owner, key, unit)
		local kept = rawget(owner, key)
		rawset(owner, key, false)
		typeMethods.SetOwner(tip, other, "ANCHOR_NONE")
		local ok = pcall(tip.SetUnit, tip, unit)
		rawset(owner, key, kept)
		return not ok
	end
	for _, key in ipairs({ "ProcessInfo", "InternalProcessInfo", "ClearLines", "ProcessLines", "ProcessLineData",
		"AddLineDataText", "AddLine", "NumLines", "Show" }) do
		assert(Raises(tip, key, "player"), "the stand-in's SetUnit reaches GameTooltip's " .. key .. " for a unit")
	end
	for _, key in ipairs({ "GameTooltip_AddColoredLine", "NORMAL_FONT_COLOR", "mapvalues" }) do
		assert(Raises(env, key, "player"), "the stand-in's SetUnit reaches " .. key .. " for a unit")
	end
	assert(Raises(tip, "Hide", "nobody"), "the stand-in's SetUnit reaches GameTooltip's Hide when there is no unit")
	assert(not Raises(tip, "Hide", "player"), "the stand-in's SetUnit does not hide a unit it shows")
	typeMethods.SetOwner(tip, other, "ANCHOR_NONE")
	typeMethods.AddLine(tip, FOREIGN)
	frameShow(tip)
	GT.Refuse(tip, true)
	assert(tip:SetUnit("player") == false, "a refused SetUnit returns false")
	local shown = GT.Shown(tip)
	assert(shown and shown.owner == other and shown.lines[1] == FOREIGN, "a refused SetUnit leaves the tooltip as it was")
	GT.Refuse(tip, false)
	assert(tip:SetUnit("player") == true and GT.Shown(tip).lines[1] == "Tester", "the stand-in's SetUnit shows the unit")
	typeMethods.Hide(tip)
end

-- The names the unit frames or staging's code reach, one at a time. A function or object is taken away by writing false
-- over it, a string by removing it.
local pieces = {}
for _, name in ipairs({ "GameTooltip_SetDefaultAnchor", "GameTooltip", "UnitFrame_OnEnter", "UnitFrame_OnLeave",
	"UnitFrame_UpdateTooltip", "GameTooltip_AddBlankLineToTooltip", "GameTooltip_AddBlankLinesToTooltip",
	"GameTooltip_AddInstructionLine", "GameTooltip_AddColoredLine", "GREEN_FONT_COLOR" }) do
	pieces[#pieces + 1] = { owner = env, key = name, name = name }
end
pieces[#pieces + 1] = { owner = env, key = "UNIT_POPUP_RIGHT_CLICK", name = "UNIT_POPUP_RIGHT_CLICK", removed = true }
pieces[#pieces + 1] = { owner = env.GREEN_FONT_COLOR, key = "GetRGB", name = "GREEN_FONT_COLOR:GetRGB" }
for _, method in ipairs({ "SetUnit", "Show", "GetOwner", "FadeOut", "SetOwner", "Hide", "ClearLines", "AddLine" }) do
	pieces[#pieces + 1] = { owner = tip, key = method, name = "GameTooltip:" .. method }
end
local function Take(piece)
	local kept = rawget(piece.owner, piece.key)
	if piece.removed then
		rawset(piece.owner, piece.key, nil)
	else
		rawset(piece.owner, piece.key, false)
	end
	return function() rawset(piece.owner, piece.key, kept) end
end

-- What each subject does at a step. The unit frames follow the setting and combat themselves; staging's code is told
-- through its settings callback and PLAYER_REGEN handlers.
local function Subjects(view)
	local frame = staging.Frame(view.unit)
	frame.hideStatusOnTooltip = view.button.hideStatusOnTooltip
	return {
		{ name = "KstyleUI", frame = view.button, enter = function() W.Enter(view.button) end,
			leave = function() W.Leave(view.button) end },
		{ name = "staging", frame = frame, enter = function() staging.Enter(frame) end, leave = function() staging.Leave(frame) end,
			setting = staging.Setting, combat = function(on) if on then staging.CombatStart() else staging.CombatEnd() end end },
	}
end

local oldNames, renames, vanished = {}, 0, {}
local function Rename(unit)
	local data = env._units[unit]
	if data then
		oldNames[data.name] = true
		renames = renames + 1
		data.name = "Renamed " .. renames
	end
end

-- A screen: closed, or the tooltip's owner ("frame" for the subject's frame) and its lines, with the unit's current name
-- (its last one while it is gone) as CURRENT, an earlier one as OLD, and Blizzard's hint and blank line as HINT and BLANK.
local function Screen(subject, unit)
	local shown = GT.Shown(tip)
	if shown == nil then
		return "closed", {}
	end
	local data = env._units[unit] or vanished[unit]
	local lines = {}
	for i, line in ipairs(shown.lines) do
		lines[i] = line == HINT and "HINT" or line == " " and "BLANK" or data and line == data.name and "CURRENT"
			or oldNames[line] and "OLD" or tostring(line)
	end
	return (shown.owner == subject.frame and "frame" or "other") .. ": " .. table.concat(lines, " | "), lines
end

-- The faults at a step, from Lee's list: a Lua error, the hint (the unit frames only: staging shows it by design), a
-- tooltip open where it should be closed, stale or other content where the unit should show, another frame's line
-- replaced while the pointer stays.
local function Faults(seen, raw)
	local faults = {}
	if seen.raised then
		faults.raised = true
	end
	local body = {}
	for _, line in ipairs(seen.lines) do
		if line == "HINT" or line == "BLANK" then
			if raw then
				faults.hint = true
			end
		else
			body[#body + 1] = line
		end
	end
	if seen.expect == "closed" and seen.screen ~= "closed" then
		faults.stuck = true
	elseif seen.expect == "unit" and seen.screen ~= "closed" then
		if body[1] == "OLD" then
			faults.stale = true
		elseif not (seen.screen:find("^frame: ") and #body == 1 and body[1] == "CURRENT") then
			faults.other = true
		end
	elseif seen.expect == "foreign" then
		local kept = false
		for _, line in ipairs(body) do
			kept = kept or line == FOREIGN
		end
		if not kept then
			faults.replaced = true
		end
	end
	return faults
end

-- The sequences, each with the moments a piece goes missing ({ before step, given back after step }; 0 is before the
-- first step) and the combat states it starts in.
local SEQUENCES = {
	{ name = "hover, refresh and leave", mode = "always", combat = { false, true },
		steps = { "enter", "tick", "tick", "leave", "tick", "enter", "tick", "leave" },
		moments = { { "from the start", 0, 5 }, { "while open", 1, 5 }, { "for one refresh", 1, 2 } } },
	{ name = "Never and back", mode = "always", combat = { false },
		steps = { "enter", { "mode", "never" }, "tick", { "mode", "always" }, "tick", "leave" },
		moments = { { "from the start", 0, 4 }, { "during the switch to Never", 1, 2 }, { "during the switch back", 3, 4 } } },
	{ name = "combat under Out of combat", mode = "noCombat", combat = { false },
		steps = { "enter", { "combat", true }, "tick", { "combat", false }, "tick", "leave" },
		moments = { { "from the start", 0, 4 }, { "as combat starts", 1, 2 }, { "as combat ends", 3, 4 } } },
	{ name = "the unit vanishing and coming back", mode = "always", combat = { false, true },
		steps = { "enter", "tick", "vanish", "tick", "return", "tick", "leave" },
		moments = { { "from the start", 0, 6 }, { "while open", 1, 6 }, { "while the unit is gone", 3, 4 } } },
	{ name = "another frame reopening the tooltip on the hovered frame", mode = "always", combat = { false, true },
		steps = { "enter", "reopen", "tick", "tick", "leave" },
		moments = { { "from the start", 0, 4 }, { "while open", 1, 4 }, { "after the reopen", 2, 4 } } },
}

local function Reset(subjects)
	for _, subject in ipairs(subjects) do
		subject.leave()
	end
	typeMethods.Hide(tip)
	if env.InCombatLockdown() then
		env.SetCombat(false)
		subjects[2].combat(false)
	end
	if ns.Settings.Module().unitTooltip ~= "always" then
		write("unitTooltip", "always")
		subjects[2].setting()
	end
end

local function Run(subject, view, piece, sequence, moment, inCombat)
	local state = { hovering = false, mode = sequence.mode, combat = inCombat, reopened = false }
	local function Told(handler, value)
		if handler then
			handler(value)
		end
	end
	if sequence.mode ~= "always" then
		write("unitTooltip", sequence.mode)
		Told(subject.setting)
	end
	if inCombat then
		env.SetCombat(true)
		Told(subject.combat, true)
	end
	local gone
	local seen, restore = {}, nil
	for i, step in ipairs(sequence.steps) do
		if piece and i - 1 == moment[2] then
			restore = Take(piece)
		end
		local action, value = type(step) == "table" and step[1] or step, type(step) == "table" and step[2] or nil
		if action == "tick" or action == "enter" and i > 1 then
			Rename(view.unit)
		end
		local raised, caught = #env._errors, K.ErrorCount()
		local ok = pcall(function()
			if action == "enter" then
				state.hovering = true
				subject.enter()
			elseif action == "leave" then
				state.hovering, state.reopened = false, false
				subject.leave()
			elseif action == "tick" then
				U.TooltipTick(env)
			elseif action == "mode" then
				state.mode = value
				write("unitTooltip", value)
				Told(subject.setting)
			elseif action == "combat" then
				state.combat = value
				env.SetCombat(value)
				Told(subject.combat, value)
			elseif action == "vanish" then
				gone, env._units[view.unit] = env._units[view.unit], nil
				vanished[view.unit] = gone
			elseif action == "return" then
				env._units[view.unit], vanished[view.unit] = gone, nil
			elseif action == "reopen" then
				state.reopened = true
				typeMethods.SetOwner(tip, subject.frame, "ANCHOR_RIGHT")
				typeMethods.AddLine(tip, FOREIGN)
				frameShow(tip)
			end
		end)
		local screen, lines = Screen(subject, view.unit)
		local shows = state.hovering and env._units[view.unit] ~= nil
			and (state.mode == "always" or state.mode == "noCombat" and not state.combat)
		seen[i] = { raised = not ok or #env._errors > raised or K.ErrorCount() > caught, screen = screen, lines = lines,
			expect = state.hovering and state.reopened and "foreign" or shows and "unit" or "closed" }
		if restore and i == moment[3] then
			restore()
			restore = nil
		end
	end
	if restore then
		restore()
	end
	seen.refreshing = subject.frame.UpdateTooltip ~= nil
	return seen
end

-- A run as text. Without the hint, staging's screens drop its hint and blank line, for counting the runs that differ.
local function Describe(seen, withoutHint)
	local parts = {}
	for i, step in ipairs(seen) do
		local screen = step.screen
		if withoutHint then
			screen = screen:gsub(" | HINT", ""):gsub(" | BLANK", "")
		end
		parts[i] = (step.raised and "raises, " or "") .. screen
	end
	return table.concat(parts, " ; ")
end

local runs, differ, fewer, reached, hintsSeen = 0, 0, 0, {}, 0
for _, view in ipairs(views) do
	local subjects = Subjects(view)
	for _, sequence in ipairs(SEQUENCES) do
		for _, inCombat in ipairs(sequence.combat) do
			for _, moment in ipairs(sequence.moments) do
				local baseline = Run(subjects[2], view, nil, sequence, moment, inCombat)
				Reset(subjects)
				for _, piece in ipairs(pieces) do
					local where = string.format("%s: %s missing %s, %s%s", view.unit, piece.name, moment[1], sequence.name,
						inCombat and ", starting in combat" or "")
					local ours = Run(subjects[1], view, piece, sequence, moment, inCombat)
					Reset(subjects)
					local theirs = Run(subjects[2], view, piece, sequence, moment, inCombat)
					Reset(subjects)
					local same, better = Describe(ours) == Describe(theirs, true), false
					for i, step in ipairs(sequence.steps) do
						local mine, staged = Faults(ours[i], true), Faults(theirs[i], false)
						for fault in pairs(mine) do
							assert(staged[fault], string.format("%s, step %d (%s): KstyleUI's frame has a fault staging's code lacks (%s).\n"
								.. "  KstyleUI: %s\n  staging:  %s", where, i, type(step) == "table" and step[1] or step, fault,
								Describe(ours), Describe(theirs)))
						end
						for fault in pairs(staged) do
							better = better or not mine[fault]
						end
						if Faults(theirs[i], true).hint then
							hintsSeen = hintsSeen + 1
						end
					end
					assert(not ours.refreshing or theirs.refreshing, where .. ": KstyleUI's frame still refreshes after the pointer has gone,"
						.. " where staging's does not")
					if Describe(theirs) ~= Describe(baseline) or theirs.refreshing ~= baseline.refreshing then
						reached[piece.name] = true
					end
					runs = runs + 1
					differ = differ + (same and 0 or 1)
					fewer = fewer + (better and 1 or 0)
				end
			end
		end
	end
end

assert(runs == 11 * #pieces * 24, "every button, name, sequence, moment and combat state ran, got " .. runs)
for _, piece in ipairs(pieces) do
	assert(reached[piece.name], piece.name .. ": taking it away changes what staging's code does in at least one run")
end
assert(hintsSeen > 0, "the raw check finds staging's hint and blank line (positive control)")
-- The unit frames' OnEnter and OnLeave are staging's lines 250-264, word for word, and Tooltip is staging's lines 240-248
-- with only the selector's draw replaced: it still checks UnitFrame_OnEnter and UnitFrame_OnLeave as staging did.
do
	local source = assert(io.open("KstyleUI_UnitFrames/Frames.lua", "rb")):read("*a"):gsub("\r\n", "\n")
	local function Part(text, from, to)
		local first = assert(text:find(from, 1, true), "no " .. from)
		local last = assert(text:find(to, first, true), "no " .. to .. " after " .. from)
		return text:sub(first, last + #to - 1)
	end
	local handlersEnd = "\tFrames.Edge(button.view)\nend\n\nlocal function OnLeave(button)"
	local ours = Part(source, "local function OnEnter(button)\n", handlersEnd)
	local theirs = Part(Staging.HANDLERS .. "\n", "local function OnEnter(button)\n", handlersEnd)
	assert(ours == theirs, "the unit frames' OnEnter is staging's, word for word")
	ours = Part(source, "local function OnLeave(button)\n", "\tFrames.Edge(button.view)\nend\n")
	theirs = Part(Staging.HANDLERS .. "\n", "local function OnLeave(button)\n", "\tFrames.Edge(button.view)\nend\n")
	assert(ours == theirs, "the unit frames' OnLeave is staging's, word for word, its check on UnitFrame_OnLeave included")
	ours = Part(source, "local function Tooltip(button, combat)\n", "\t\tif fn then fn(button) end\n\tend\nend\n")
	theirs = Part(Staging.HANDLERS, "local function Tooltip(button, combat)\n", "\t\tif fn then fn(button) end\n\tend\nend\n")
	local selector = "\t\tlocal fn = show and UnitFrame_OnEnter or UnitFrame_OnLeave\n"
	local draw = ours:match("\t\tlocal fn = show and UnitFrame_OnEnter and ([%a_]+) or UnitFrame_OnLeave\n")
	assert(draw, "the unit frames' tooltip selector checks UnitFrame_OnEnter as staging's did, got " .. ours)
	assert(ours:gsub("\t\tlocal fn = show and UnitFrame_OnEnter and " .. draw .. " or UnitFrame_OnLeave\n", selector, 1) == theirs,
		"the unit frames' Tooltip is staging's but for the selector's draw")
end

assert(#env._blockedAnchors == 0, "a tooltip path anchors a protected frame in combat: " .. tostring(env._blockedAnchors[1]))
print(string.format("test-unitframes-tooltip-missing-names: ok (%d runs, %d differ from staging's code, %d with fewer faults)",
	runs, differ, fewer))
