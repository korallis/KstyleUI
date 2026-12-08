-- unit_tooltip_parity.lua: hold a KstyleUI unit frame's tooltip to a frame of Blizzard's own, step by step, with
-- tooltip pieces taken away (DC-20261207-14).
--
--   local Parity = dofile("Tools/regression/unit_tooltip_parity.lua")
--   local p = Parity.New(env, K, ns)     an env from unitframes_env.lua's U.New
--   p.pieces                             the 11 pieces the unit frames or Blizzard's handlers reach
--   p.Groups(size) -> groups             every set of size pieces, in a fixed order
--   p.Name(group) -> text                the pieces' names joined with "+", or "nothing"
--   p.Shared(group) -> group             the group less the pieces only Blizzard's frame calls: a frame of Blizzard's
--                                        own cannot hover without UnitFrame_OnEnter, and KstyleUI's never calls it
--   p.Take(group) -> restore             writes false over each piece; restore puts back exactly what was there
--   p.Subjects(view) -> subjects         { kstyle, blizzard }: the view's button, and a frame of Blizzard's own on the same
--                                        unit, entered and left through Blizzard's UnitFrame_OnEnter and UnitFrame_OnLeave
--   p.Step(subject, run) -> seen         runs run as the client runs a script; seen.err (raised, or reported to the
--                                        player by KstyleUI's error reporter) and seen.screen (what the player sees)
--   p.Check(where, ours, theirs, ref)    both raised or neither did, and both show the same screen; ref names the
--                                        reference in a failure, "Blizzard's frame" unless given
--   p.Rename(unit)                       gives the unit a new name, so a refresh that does not run shows the old one
--   p.Reset(subjects)                    leaves both subjects, closes the tooltip, Always, out of combat
--
-- A screen is "closed", or whose tooltip shows ("frame" for the subject, "other" for anything else) and its lines, with
-- the unit's current name read as CURRENT and any name it had before as OLD. Blizzard's frame's screen drops the blank
-- line and right-click hint its UnitFrame_UpdateTooltip adds last; KstyleUI's keeps every line, so a hint, a stray blank
-- line or any other line fails the comparison.
local GT = dofile("Tools/regression/game_tooltip_env.lua")
local W = dofile("Tools/regression/widget_env.lua")

local Parity = {}

function Parity.New(env, K, ns)
	local p = {}
	local tip = env.GameTooltip
	local typeMethods = getmetatable(tip).__index
	local HINT = env.UNIT_POPUP_RIGHT_CLICK

	p.pieces = {
		{ env, "GameTooltip_SetDefaultAnchor", name = "GameTooltip_SetDefaultAnchor" },
		{ env, "GameTooltip", name = "GameTooltip" },
		{ env, "UnitFrame_OnEnter", name = "UnitFrame_OnEnter", blizzardOnly = true },
		{ env, "UnitFrame_OnLeave", name = "UnitFrame_OnLeave" },
	}
	for _, method in ipairs({ "SetUnit", "Show", "IsOwned", "GetOwner", "FadeOut", "SetOwner", "Hide" }) do
		p.pieces[#p.pieces + 1] = { tip, method, name = "GameTooltip:" .. method }
	end

	function p.Groups(size)
		local groups = {}
		local function add(first, group)
			if #group == size then
				groups[#groups + 1] = group
				return
			end
			for i = first, #p.pieces do
				local grown = { unpack(group) }
				grown[#grown + 1] = p.pieces[i]
				add(i + 1, grown)
			end
		end
		add(1, {})
		return groups
	end

	function p.Name(group)
		local names = {}
		for i, piece in ipairs(group) do
			names[i] = piece[2]
		end
		return #names > 0 and table.concat(names, "+") or "nothing"
	end

	function p.Shared(group)
		local shared = {}
		for _, piece in ipairs(group) do
			if not piece.blizzardOnly then
				shared[#shared + 1] = piece
			end
		end
		return shared
	end

	function p.Take(group)
		local kept = {}
		for i, piece in ipairs(group) do
			kept[i] = rawget(piece[1], piece[2])
			rawset(piece[1], piece[2], false)
		end
		return function()
			for i, piece in ipairs(group) do
				rawset(piece[1], piece[2], kept[i])
			end
		end
	end

	local blizzardFrames = {}
	function p.Subjects(view)
		local unit = view.unit
		local blizzard = blizzardFrames[unit]
		if not blizzard then
			blizzard = env.CreateFrame("Button", nil, env.UIParent)
			blizzard.unit = unit
			blizzardFrames[unit] = blizzard
		end
		return {
			kstyle = { frame = view.button, unit = unit, enter = function() W.Enter(view.button) end,
				leave = function() W.Leave(view.button) end },
			blizzard = { frame = blizzard, unit = unit, isBlizzard = true, enter = function() env.UnitFrame_OnEnter(blizzard) end,
				leave = function() env.UnitFrame_OnLeave(blizzard) end },
		}
	end

	local oldNames = {}
	local function Screen(subject)
		local shown = GT.Shown(tip)
		if shown == nil then
			return "closed"
		end
		local unit = env._units[subject.unit]
		local lines = {}
		for i, line in ipairs(shown.lines) do
			lines[i] = unit and line == unit.name and "CURRENT" or oldNames[line] and "OLD" or line
		end
		if subject.isBlizzard and lines[#lines] == HINT and lines[#lines - 1] == " " then
			lines[#lines], lines[#lines - 1] = nil, nil
		end
		local owner = shown.owner == subject.frame and "frame" or "other"
		return owner .. ": " .. table.concat(lines, " | ")
	end

	function p.Step(subject, run)
		local raised, caught = #env._errors, K.ErrorCount()
		local ok, err = pcall(run)
		if ok and (#env._errors > raised or K.ErrorCount() > caught) then
			ok, err = false, env._errors[#env._errors] or "an error KstyleUI reported"
		end
		return { err = not ok and tostring(err) or nil, screen = Screen(subject) }
	end

	function p.Check(where, ours, theirs, ref)
		ref = ref or "Blizzard's frame"
		assert(not ours.screen:find(HINT, 1, true), where .. ": the unit frame's tooltip shows the right-click hint")
		assert((ours.err == nil) == (theirs.err == nil), where .. ": KstyleUI " .. (ours.err and "raises " .. ours.err
			or "is quiet") .. " where " .. ref .. " " .. (theirs.err and "raises " .. theirs.err or "is quiet"))
		assert(ours.screen == theirs.screen, where .. ": KstyleUI's frame shows " .. ours.screen .. " where " .. ref
			.. " shows " .. theirs.screen)
	end

	local renames = 0
	function p.Rename(unit)
		local data = env._units[unit]
		oldNames[data.name] = true
		renames = renames + 1
		data.name = "Renamed " .. renames
	end

	function p.Reset(subjects)
		p.Step(subjects.kstyle, subjects.kstyle.leave)
		subjects.blizzard.frame.UpdateTooltip = nil
		typeMethods.Hide(tip)
		if env.InCombatLockdown() then
			env.SetCombat(false)
		end
		if ns.Settings.Module().unitTooltip ~= "always" then
			K.Options.Write("UnitFrames", "unitTooltip", "always")
			env.RunTimers()
		end
	end

	return p
end

return Parity
