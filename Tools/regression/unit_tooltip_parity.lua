-- unit_tooltip_parity.lua: hold a KstyleUI unit frame's tooltip to a frame of Blizzard's own, step by step, with tooltip
-- pieces taken away, and audit every line the unit frames log about a missing piece (DC-20261207-14).
--
--   local Parity = dofile("Tools/regression/unit_tooltip_parity.lua")
--   local p = Parity.New(env, K, ns)     an env from unitframes_env.lua's U.New
--   p.pieces                             the 11 pieces the unit frames or Blizzard's handlers reach
--   p.Groups(size) -> groups             every set of size pieces, in a fixed order
--   p.Name(group) -> text                the pieces' names joined with "+", or "nothing"
--   p.Take(group) -> restore             writes false over each piece; restore puts back exactly what was there
--   p.Subjects(view) -> subjects         { kstyle, blizzard }: the view's button, and a frame of Blizzard's own on the same
--                                        unit, entered and left through Blizzard's UnitFrame_OnEnter and UnitFrame_OnLeave
--   p.Step(subject, run) -> seen         runs run as the client runs a script; seen.err (raised, or reported to the
--                                        player by KstyleUI's error reporter), seen.own (the tooltip while the subject
--                                        owns it) and seen.name (the unit's name after the step, nil once it is gone)
--   p.Check(where, kind, ours, theirs, group, run)  the checks below for one step: kind is "hover", "rehover",
--                                        "tick", "leave" or "hidden"; run is one table per timeline, kept across its steps
--   p.Rename(unit)                       gives the unit a new name, so a refresh that does not run shows the old one
--   p.Reset(subjects)                    leaves both subjects, closes the tooltip, Always, out of combat
--   p.Audited() -> count                 how many missing-piece lines the audit has read
--
-- The checks, for every step: KstyleUI's frame raises only where Blizzard's raises; where Blizzard's raises and
-- KstyleUI's does not, the unit frames have logged a missing piece of the group, unless the group holds a handler only
-- Blizzard's frame calls; the tooltip never shows the right-click hint. After a refresh or a hover with every piece back
-- ("rehover"): KstyleUI's tooltip shows an old name only where Blizzard's does, and the current name wherever Blizzard's
-- does. After leave, and while the tooltip should be hidden ("hidden": after a switch to Never or combat start, or a
-- refresh after leave): it is open only where Blizzard's is, and shows an old name only where Blizzard's does. A hover,
-- or a show after a switch back or combat ending, with a piece missing may open nothing where Blizzard's opens, only if
-- the unit frames have logged a piece of the group; that tooltip then stays closed until the next hover or show.
--
-- The audit, after every Step: each line the unit frames log about a missing piece reads "<name> is missing;
-- <consequence>", names exactly one of NAMES, appears once per name in the session, and its consequence is true of what
-- the step that logged it did (CONSEQUENCES).
local W = dofile("Tools/regression/widget_env.lua")
local GT = dofile("Tools/regression/game_tooltip_env.lua")

local Parity = {}

Parity.NAMES = {
	["GameTooltip_SetDefaultAnchor"] = true, ["GameTooltip"] = true, ["GameTooltip:SetUnit"] = true,
	["GameTooltip:Show"] = true, ["GameTooltip:SetOwner"] = true, ["GameTooltip:GetOwner"] = true,
	["GameTooltip:IsOwned"] = true,
	["GameTooltip:FadeOut"] = true, ["GameTooltip:Hide"] = true, ["the GameTooltip type's IsOwned"] = true,
	["the GameTooltip type's Hide"] = true,
}

-- Each consequence, and what must be true of the step that logged it. s.before and s.after: the unit frame tooltip on
-- screen before and after the step, or nil; s.has[method]: the tooltip's own method is there after the step;
-- s.typeHas[method]: the GameTooltip widget type's is.
Parity.CONSEQUENCES = {
	["unit frames open no unit tooltip until it is back"] = function(s)
		return s.after == nil or s.after == s.before
	end,
	["a unit frame tooltip keeps its last lines until it is back"] = function(s)
		return s.after ~= nil and s.after == s.before
	end,
	["a unit frame tooltip closes instead of refreshing"] = function(s) return s.after == nil end,
	["unit frame tooltips close without fading"] = function(s) return s.after == nil and not s.has.FadeOut end,
	["unit frame tooltips close through the GameTooltip type's own Hide"] = function(s)
		return s.after == nil and not s.has.Hide
	end,
	["unit frames check the owner through the GameTooltip type's own IsOwned"] = function(s)
		return not s.has.IsOwned and s.typeHas.IsOwned
	end,
	["unit frames check the owner with GetOwner"] = function(s)
		return not s.has.IsOwned and not s.typeHas.IsOwned and s.has.GetOwner
	end,
	["unit frames leave GameTooltip as it is"] = function(s)
		return not s.has.IsOwned and not s.typeHas.IsOwned and not s.has.GetOwner and s.after == s.before
	end,
	["a unit frame tooltip stays until another tooltip replaces it"] = function(s)
		return s.after ~= nil and s.after == s.before
	end,
}

function Parity.New(env, K, ns)
	local p = {}
	local tip = env.GameTooltip
	local typeMethods = getmetatable(tip).__index
	local HINT = env.UNIT_POPUP_RIGHT_CLICK

	p.pieces = {
		{ env, "GameTooltip_SetDefaultAnchor", name = "GameTooltip_SetDefaultAnchor" },
		{ env, "GameTooltip", name = "GameTooltip" },
		{ env, "UnitFrame_OnEnter", name = "UnitFrame_OnEnter", blizzardOnly = true },
		{ env, "UnitFrame_OnLeave", name = "UnitFrame_OnLeave", blizzardOnly = true },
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

	local unitButtons = {}
	for _, kind in ipairs({ "player", "target", "targettarget", "focus", "focustarget", "pet", "boss" }) do
		for _, view in ipairs(ns.Frames.Get(kind).views) do
			unitButtons[view.button] = true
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
			blizzard = { frame = blizzard, unit = unit, enter = function() env.UnitFrame_OnEnter(blizzard) end,
				leave = function() env.UnitFrame_OnLeave(blizzard) end },
		}
	end

	-- UnitTooltip() -> the unit frame tooltip on screen as one string (owner, unit and lines), or nil.
	local function UnitTooltip()
		local shown = GT.Shown(tip)
		if shown == nil or not unitButtons[shown.owner] then
			return nil
		end
		return tostring(shown.owner) .. "|" .. tostring(shown.unit) .. "|" .. table.concat(shown.lines, "|")
	end

	local audited, counts = 0, {}
	local function Audit(before)
		local state = { before = before, after = UnitTooltip(), has = {}, typeHas = {} }
		for _, method in ipairs({ "FadeOut", "Hide", "IsOwned", "GetOwner" }) do
			state.has[method] = type(tip[method]) == "function"
			state.typeHas[method] = type(typeMethods[method]) == "function"
		end
		local log = env.KstyleUIDB.devlog
		for i = audited + 1, #log do
			local entry = log[i]
			if entry.module == "UnitFrames" and entry.message:find(" is missing", 1, true) then
				local name, consequence = entry.message:match("^(.-) is missing; (.+)$")
				assert(name and Parity.NAMES[name], "a missing-piece log names one known piece: " .. entry.message)
				counts[name] = (counts[name] or 0) + 1
				assert(counts[name] == 1, name .. " is logged more than once: " .. entry.message)
				local holds = Parity.CONSEQUENCES[consequence]
				assert(holds, "a missing-piece log gives a consequence the unit frames know: " .. entry.message)
				assert(holds(state), "a missing-piece log is false of the step that logged it: " .. entry.message)
			end
		end
		audited = #log
	end

	function p.Audited()
		local n = 0
		for _ in pairs(counts) do
			n = n + 1
		end
		return n
	end

	function p.Step(subject, run)
		local before, raised, caught = UnitTooltip(), #env._errors, K.ErrorCount()
		local ok, err = pcall(run)
		if ok and (#env._errors > raised or K.ErrorCount() > caught) then
			ok, err = false, env._errors[#env._errors] or "an error KstyleUI reported"
		end
		Audit(before)
		local shown = GT.Shown(tip)
		local own = shown ~= nil and shown.owner == subject.frame and shown or nil
		local unit = env._units[subject.unit]
		return { err = not ok and tostring(err) or nil, own = own, name = unit and unit.name }
	end

	local function Logged(group)
		for _, piece in ipairs(group) do
			if piece.blizzardOnly or counts[piece.name] then
				return true
			end
		end
		return false
	end

	local function hinted(seen)
		for _, line in ipairs(seen.own and seen.own.lines or {}) do
			if line == HINT then
				return true
			end
		end
		return false
	end
	local function stale(seen)
		return seen.own ~= nil and seen.own.lines[1] ~= seen.name
	end
	local function current(seen)
		return seen.own ~= nil and seen.own.lines[1] == seen.name
	end

	function p.Check(where, kind, ours, theirs, group, run)
		local at = where .. ", " .. kind
		assert(ours.err == nil or theirs.err ~= nil, at .. ": KstyleUI raises " .. tostring(ours.err)
			.. " where Blizzard's frame does not")
		assert(ours.err ~= nil or theirs.err == nil or Logged(group),
			at .. ": KstyleUI is quiet where Blizzard's frame raises " .. tostring(theirs.err) .. ", and logs nothing")
		assert(not hinted(ours), at .. ": the unit frame's tooltip shows the right-click hint")
		if kind == "hover" then
			run.refused = ours.own == nil and theirs.own ~= nil
			assert(not run.refused or Logged(group), at .. ": KstyleUI opens nothing where Blizzard's frame opens, and logs nothing")
		elseif kind == "rehover" then
			run.refused = false
		end
		if kind == "tick" or kind == "rehover" then
			assert(not stale(ours) or stale(theirs), at .. ": an old name shows where Blizzard's frame's shows the current one")
			assert(current(ours) or not current(theirs) or run.refused,
				at .. ": no current name shows where Blizzard's frame's shows it")
		elseif kind == "leave" or kind == "hidden" then
			assert(ours.own == nil or theirs.own ~= nil, at .. ": the tooltip stays open where Blizzard's frame's closes")
			assert(not stale(ours) or stale(theirs), at .. ": an old name shows where Blizzard's frame's shows the current one")
		end
	end

	local renames = 0
	function p.Rename(unit)
		renames = renames + 1
		env._units[unit].name = "Renamed " .. renames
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
