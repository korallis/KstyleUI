-- Spot.lua: the player frame's spot: with Player > Clickable while hidden on, a secure stand-in on the frame's place shows only while Panels or its Shown rule hides the frame, and a left click there targets you; other mouse buttons pass through to the world.
local _, ns = ...

local K = KstyleUI
local Settings = ns.Settings

local Spot = {}
ns.Spot = Spot

local KIND = "player"
local KEY = Settings.ELEMENTS[KIND]
Spot.SETTING = "clickHidden"
Spot.PASS_THROUGH = { "RightButton", "MiddleButton", "Button4", "Button5" }

local stand, driver, queued, failed, warned

local function Log(message)
	K.DevTest.Log(Settings.MODULE, message)
end

local function CanDrive()
	if type(RegisterStateDriver) == "function" and type(UnregisterStateDriver) == "function" then
		return true
	end
	if not warned then
		warned = true
		Log("the state driver API is missing, so the hidden player frame's place stays unclickable")
	end
	return false
end

local function PlayerButton()
	local uf = ns.Frames.Get(KIND)
	return uf and uf.active and uf.views[1].button
end

local function Wanted(button)
	if not (button and Settings.Value(KIND, Spot.SETTING) == true and CanDrive()) then
		return nil
	end
	local placed = K.Layout.Get(KEY)
	return placed and K.Layout.Rules.HiddenDriver(placed.shown), placed
end

local function Build(button)
	local candidate = CreateFrame("Button", nil, K.Scale.Root(), "SecureUnitButtonTemplate")
	candidate:Hide()
	candidate:SetAttribute("unit", KIND)
	candidate:SetAttribute("type1", "target")
	candidate:RegisterForClicks("LeftButtonUp")
	candidate:SetPassThroughButtons(unpack(Spot.PASS_THROUGH))
	candidate:SetAllPoints(button)
	stand = candidate
end

local function Fit(button, placed)
	stand:SetHitRectInsets(button:GetHitRectInsets())
	stand:SetFrameStrata(placed.strata)
	stand:SetFrameLevel(button:GetFrameLevel())
end

local function Follow(want)
	if want == driver then
		return
	end
	if want then
		RegisterStateDriver(stand, "visibility", want)
	else
		UnregisterStateDriver(stand, "visibility")
		stand:Hide()
	end
	driver = want
end

local function Sync()
	local button = PlayerButton()
	local want, placed = Wanted(button)
	if want and not stand then
		Build(button)
	end
	if not stand then
		return
	end
	if want then
		Fit(button, placed)
	end
	Follow(want)
end

local function Stop()
	failed, driver = true, nil
	Log("the hidden player frame's place failed and stays unclickable until /reload")
	if not stand then
		return
	end
	stand:EnableMouse(false)
	stand:Hide()
	if not pcall(UnregisterStateDriver, stand, "visibility") then
		Log("its state driver could not be removed, so it may still show, with its mouse off")
	end
end

local function ApplyAfterCombat()
	queued = false
	Spot.Apply()
end

function Spot.Apply()
	if failed then
		return
	end
	if InCombatLockdown() then
		if not queued then
			queued = true
			K.Combat.Queue(ApplyAfterCombat)
		end
		return
	end
	if not K.Call(Sync) then
		K.Call(Stop)
	end
end

function Spot.Frame()
	return stand
end
