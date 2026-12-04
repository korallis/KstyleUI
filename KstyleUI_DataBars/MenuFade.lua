-- MenuFade.lua: the micro menu's and bag bar's fade: a row comes into sight under the pointer, in Edit Mode or Layout Mode, while a bag is open or the game points at a micro button, and fades out after the pointer leaves.
local _, ns = ...

local K = ns.K
local Tokens = K.Tokens
local Frame, Flag, Call = ns.GameFrame, ns.Flag, ns.QuietCall

local MenuFade = {}
ns.MenuFade = MenuFade

local FADE_DELAY = 0.2
local HELP_SYSTEM = "MicroButtons"

local rows = {}
local watched = setmetatable({}, { __mode = "k" })
local live = false

local function Pulsing(target)
	local pulsing = Call(target.IsPulsing, target)
	local notified = Call(target.HasNotification, target)
	return Flag(pulsing, false) or Flag(notified, false)
end
MenuFade.Pulsing = Pulsing

local function Shows(frame)
	return frame ~= nil and Flag(Call(frame.IsShown, frame), false)
end

local function Over(frame)
	local ok, over = pcall(frame.IsMouseOver, frame)
	if not ok then
		return false
	end
	if ns.IsSecret(over) then
		return true
	end
	return over == true
end

local function Editing()
	local layout = K.Layout
	if type(layout.IsActive) == "function" and layout.IsActive() then
		return true
	end
	local manager = Frame("EditModeManagerFrame")
	return manager ~= nil and Flag(Call(manager.IsEditModeActive, manager), false)
end

local Reveal, RevealAll

local function Inventory()
	local element = type(K.Layout.Element) == "function" and K.Layout.Element("bags.inventory")
	local frame = element and element.frame
	if frame and not watched[frame] and type(frame.HookScript) == "function" then
		watched[frame] = true
		frame:HookScript("OnShow", function()
			RevealAll()
		end)
		frame:HookScript("OnHide", function()
			RevealAll()
		end)
	end
	return frame
end

local function BagOpen()
	local inventory = Inventory()
	if Flag(Call(IsAnyBagOpen), false) then
		return true
	end
	return Shows(inventory)
end

local function Pointed(bar)
	for _, entry in ipairs(bar.entries) do
		if Pulsing(entry.target) then
			return true
		end
	end
	local tips = HelpTip
	if type(tips) ~= "table" or type(tips.IsShowingAnyInSystem) ~= "function" then
		return false
	end
	local ok, showing = pcall(tips.IsShowingAnyInSystem, tips, HELP_SYSTEM)
	return ok and Flag(showing, false)
end

local function Whole(bar)
	local menus = ns.Settings().menus
	return bar.inline or (type(menus) == "table" and menus.always == true) or bar.hover or Editing()
end

local function Lit(bar)
	if Whole(bar) then
		return true
	end
	if bar.id == "bags" then
		return BagOpen()
	end
	return Pointed(bar)
end

local function Spotlight(bar, want)
	if bar.id ~= "micro" then
		return
	end
	local only = false
	if not Whole(bar) then
		for _, entry in ipairs(bar.entries) do
			only = only or Pulsing(entry.target)
		end
	end
	if not only and (not bar.spotlight or want == 0) then
		return
	end
	bar.spotlight = only
	for _, entry in ipairs(bar.entries) do
		entry.button:SetAlpha((not only or Pulsing(entry.target)) and 1 or 0)
	end
	bar.glass:SetAlpha(only and 0 or 1)
end

function Reveal(bar)
	if not bar or not live then
		return
	end
	local want = Lit(bar) and 1 or 0
	Spotlight(bar, want)
	if bar.fadeTarget == want then
		return
	end
	local content = bar.content
	local from = content:GetAlpha()
	if ns.IsSecret(from) or type(from) ~= "number" then
		from = want
	end
	local duration = bar.fadeTarget == nil and 0 or Tokens.Duration("fade")
	bar.fadeTarget = want
	bar.fadeTween = K.Motion.Tween(content, "SetAlpha", from, want, duration, Tokens.Easing("fade"))
end

MenuFade.Reveal = Reveal

function RevealAll()
	for _, bar in ipairs(rows) do
		Reveal(bar)
	end
end
MenuFade.RevealAll = RevealAll

function MenuFade.RevealSoon()
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
		C_Timer.After(0, RevealAll)
	else
		RevealAll()
	end
end

local function StopWatching(bar)
	if bar.watch then
		bar.watch:Cancel()
		bar.watch = nil
	end
end

local function Unfade(bar)
	StopWatching(bar)
	if bar.fadeTween then
		K.Motion.Stop(bar.fadeTween)
		bar.fadeTween = nil
	end
	bar.fadeTarget, bar.hover, bar.checking = nil, false, false
	bar.content:SetAlpha(1)
	if bar.spotlight then
		bar.spotlight = nil
		for _, entry in ipairs(bar.entries) do
			entry.button:SetAlpha(1)
		end
		bar.glass:SetAlpha(1)
	end
end

local function Recheck(bar)
	bar.checking = false
	bar.hover = live and Over(bar.content)
	if not bar.hover then
		StopWatching(bar)
	elseif not bar.watch and type(C_Timer) == "table" and type(C_Timer.NewTicker) == "function" then
		bar.watch = C_Timer.NewTicker(FADE_DELAY, function()
			if not Over(bar.content) then
				Recheck(bar)
			end
		end)
	end
	Reveal(bar)
end

local function HoverIn(bar)
	if not bar or not live then
		return
	end
	bar.hover = true
	Reveal(bar)
end

local function HoverOut(bar)
	if not bar or not live or bar.checking then
		return
	end
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
		bar.checking = true
		C_Timer.After(FADE_DELAY, function()
			Recheck(bar)
		end)
	else
		Recheck(bar)
	end
end
MenuFade.HoverIn, MenuFade.HoverOut = HoverIn, HoverOut

function MenuFade.Watch(bar)
	rows[#rows + 1] = bar
	local content = bar.content
	content:HookScript("OnEnter", function()
		HoverIn(bar)
	end)
	content:HookScript("OnLeave", function()
		HoverOut(bar)
	end)
	if type(content.SetMouseMotionEnabled) ~= "function" then
		ns.LogOnce("menus-motion", "SetMouseMotionEnabled is missing; a row comes in only under its buttons")
		return
	end
	K.Combat.Queue(function()
		content:SetMouseMotionEnabled(true)
	end)
end

function MenuFade.Start()
	live = true
end

function MenuFade.Stop()
	live = false
	for _, bar in ipairs(rows) do
		Unfade(bar)
	end
end
