-- Watch.lua: Layout.Watch: what the shown rules and opacities read from the game (combat, a target, the group, a mount and the pointer over a mouseover element), and the events and hover poll that keep it current only while a running element that is not parked needs them.
local _, ns = ...

local Layout = ns.Layout
local Rules = Layout.Rules

local format = string.format

local Watch = {}
Layout.Watch = Watch

local SECTION = "Layout"
local HOOK_DEPTH = 4
local HOVER_POLL = 0.1

local now = { combat = false, target = false, mounted = false }
local listening = { combat = false, target = false, group = false, mount = false }
local hoverOwner = setmetatable({}, { __mode = "k" })
local registry, poll

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

local logged = {}
local function LogOnce(id, message)
	if logged[id] then
		return
	end
	logged[id] = true
	local devtest = ns.DevTest
	if devtest and devtest.Log then
		pcall(devtest.Log, SECTION, message)
	end
end

function Watch.Bind(layout)
	registry = layout
end

local function Mounted()
	local mounted = type(IsMounted) == "function" and IsMounted()
	return not IsSecret(mounted) and mounted == true
end

local function TargetExists()
	if type(UnitExists) ~= "function" then
		return false
	end
	local exists = UnitExists("target")
	if IsSecret(exists) then
		return true
	end
	return exists == true
end

function Watch.Sample()
	now.combat = InCombatLockdown() == true
	now.target = TargetExists()
end

function Watch.InCombat()
	return now.combat
end

function Watch.Visible(rule)
	return Rules.Visible(rule, now.combat, now.target, now.group, now.mounted)
end

function Watch.Alpha(el)
	local s = el.settings
	return Rules.Alpha(s.shown, now.combat, el.hovered, s.alphaCombat, s.alphaIdle)
end

local function Accessible(frame)
	local check = frame.CanBeAccessedInContext
	if type(check) ~= "function" then
		return true
	end
	local ok, allowed = pcall(check, frame)
	return ok and not IsSecret(allowed) and allowed ~= false
end

local function IsOver(frame)
	if not Accessible(frame) then
		return false
	end
	local ok, over = pcall(frame.IsMouseOver, frame)
	if not ok then
		return false
	end
	if IsSecret(over) then
		LogOnce("secretOver", "IsMouseOver read a secret, so an element on the mouseover rule stays shown while that lasts")
		return true
	end
	return over == true
end

local HookTree

local function SetHovered(el, hovered)
	if el.hovered == hovered then
		return
	end
	el.hovered = hovered
	registry.ApplyAlpha(el)
	if hovered then
		HookTree(el, el.frame, 0)
	end
end

local function HoverEnter(frame)
	local el = hoverOwner[frame]
	if not el or el.parked or el.settings.shown ~= "mouseover" then
		return
	end
	el.over[frame] = true
	SetHovered(el, true)
end

local function HoverLeave(frame)
	local el = hoverOwner[frame]
	if el and not el.parked and el.settings.shown == "mouseover" then
		el.over[frame] = nil
		C_Timer.After(0, el.checkHover)
	end
end

local function StillOver(el)
	for frame in pairs(el.over) do
		if IsOver(frame) then
			return true
		end
		el.over[frame] = nil
	end
	return IsOver(el.frame)
end

local function PollElement(el)
	if registry.IsLive(el) and not el.parked then
		SetHovered(el, StillOver(el))
	end
end

local function PollHover()
	local elements, order = registry.elements, registry.order
	for i = 1, #order do
		local el = elements[order[i]]
		if el.settings.shown == "mouseover" then
			ns.Call(PollElement, el)
		end
	end
end

local function UpdatePoll(needed)
	if needed and not poll then
		if type(C_Timer) ~= "table" or type(C_Timer.NewTicker) ~= "function" then
			LogOnce("noTicker", "C_Timer.NewTicker is missing, so the mouseover rule follows only the frames Layout can hook")
			return
		end
		poll = C_Timer.NewTicker(HOVER_POLL, PollHover)
		LogOnce("poll", format("polls the pointer every %.1f s while an element uses the mouseover rule, for content that keeps the mouse from Layout's hooks", HOVER_POLL))
	elseif not needed and poll then
		poll:Cancel()
		poll = nil
	end
end

local function HookFrame(frame)
	local ok, done = pcall(frame.HookScript, frame, "OnEnter", HoverEnter)
	if not ok or done == false then
		LogOnce("hookEnter", "a frame refused the mouseover hook (" .. tostring(done) .. "); the poll still finds the pointer over its element's rect")
		return false
	end
	ok, done = pcall(frame.HookScript, frame, "OnLeave", HoverLeave)
	if not ok or done == false then
		LogOnce("hookLeave", "a frame refused the mouseover leave hook (" .. tostring(done) .. "); the poll hides its element once the pointer leaves")
	end
	return true
end

local function Children(frame)
	return { frame:GetChildren() }
end

function HookTree(el, frame, depth)
	if IsSecret(frame) or type(frame) ~= "table" or not Accessible(frame) then
		return
	end
	if hoverOwner[frame] == nil then
		if not HookFrame(frame) then
			return
		end
		if IsOver(frame) then
			el.over[frame] = true
		end
	end
	hoverOwner[frame] = el
	if depth < HOOK_DEPTH then
		local ok, children = pcall(Children, frame)
		if ok then
			for _, child in ipairs(children) do
				HookTree(el, child, depth + 1)
			end
		end
	end
end

function Watch.Track(el)
	el.over = setmetatable({}, { __mode = "k" })
	el.checkHover = function()
		if el.hovered and registry.IsLive(el) and not el.parked and not StillOver(el) then
			SetHovered(el, false)
		end
	end
end

function Watch.ResetHover(el)
	el.motionSet, el.hovered = false, false
end

function Watch.HookShown(el, frame)
	if not el.parked and el.settings.shown == "mouseover" then
		HookTree(el, frame, 0)
	end
end

function Watch.ApplyHover(el)
	if el.parked then
		return
	end
	local frame = el.frame
	if el.settings.shown == "mouseover" then
		HookTree(el, frame, 0)
		local mouse, motion = frame:IsMouseEnabled(), frame:IsMouseMotionEnabled()
		if not el.motionSet and not IsSecret(mouse) and not IsSecret(motion) and not mouse and not motion then
			el.motionSet = true
			frame:SetMouseMotionEnabled(true)
		end
		return
	end
	el.hovered = false
	if el.motionSet then
		el.motionSet = false
		frame:SetMouseMotionEnabled(false)
	end
end

local function Refresh()
	local elements, order = registry.elements, registry.order
	for i = 1, #order do
		local el = elements[order[i]]
		if registry.IsRunning(el) and not el.parked then
			if not registry.IsProtected(el.frame) then
				registry.ApplyVisibility(el)
			end
			registry.ApplyAlpha(el)
		end
	end
end

local function OnGroup()
	local group
	if type(SecureCmdOptionParse) == "function" then
		group = SecureCmdOptionParse("[group:raid] raid; [group:party] party; solo")
	end
	if IsSecret(group) then group = nil end
	if group == now.group then return end
	now.group = group
	Refresh()
end

local function OnTarget()
	now.target = TargetExists()
	Refresh()
end

local function OnMount()
	now.mounted = Mounted()
	Refresh()
end

local function OnCombatStart()
	now.combat = true
	if registry.LeaveForCombat() then
		now.combat = true
	end
	Refresh()
end

local function OnCombatEnd()
	now.combat = false
	Refresh()
end

local function Listen(event, on, handler)
	if on then
		ns.Events.Register(SECTION, event, handler)
	else
		ns.Events.Unregister(SECTION, event)
	end
end

function Watch.Update()
	local elements, order = registry.elements, registry.order
	local combat, target, hover, group, mount = Layout.IsActive(), false, false, false, false
	for i = 1, #order do
		local el = elements[order[i]]
		local s = el.settings
		if registry.IsRunning(el) and not el.parked then
			combat = combat or Rules.NeedsCombat(s.shown, s.alphaCombat, s.alphaIdle)
			if s.shown ~= "always" then
				target = target or Rules.NeedsTarget(s.shown)
				hover = hover or s.shown == "mouseover" and registry.IsLive(el)
				group = group or (Rules.NeedsGroup(s.shown) and not registry.IsProtected(el.frame))
				mount = mount or Rules.NeedsMount(s.shown) and not registry.IsProtected(el.frame)
			end
		end
	end
	UpdatePoll(hover)
	if mount ~= listening.mount then
		listening.mount = mount
		if mount then OnMount() end
		Listen("PLAYER_MOUNT_DISPLAY_CHANGED", mount, OnMount)
	end
	if group ~= listening.group then
		listening.group = group
		if group then OnGroup() end
		Listen("GROUP_ROSTER_UPDATE", group, OnGroup)
	end
	if combat ~= listening.combat then
		listening.combat = combat
		if combat then now.combat = InCombatLockdown() == true end
		Listen("PLAYER_REGEN_DISABLED", combat, OnCombatStart)
		Listen("PLAYER_REGEN_ENABLED", combat, OnCombatEnd)
	end
	if target ~= listening.target then
		listening.target = target
		if target then now.target = TargetExists() end
		Listen("PLAYER_TARGET_CHANGED", target, OnTarget)
	end
end
