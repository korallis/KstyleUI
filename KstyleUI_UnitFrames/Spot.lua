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

local stand, driver, queued

local function PlayerButton()
	local uf = ns.Frames.Get(KIND)
	return uf and uf.active and uf.views[1].button
end

local function Wanted(button)
	if not (button and Settings.Value(KIND, Spot.SETTING) == true) then
		return nil
	end
	local placed = K.Layout.Get(KEY)
	return placed and K.Layout.Rules.HiddenDriver(placed.shown), placed
end

local function Build(button)
	stand = CreateFrame("Button", nil, K.Scale.Root(), "SecureUnitButtonTemplate")
	stand:SetAttribute("unit", KIND)
	stand:SetAttribute("type1", "target")
	stand:RegisterForClicks("LeftButtonUp")
	stand:SetPassThroughButtons(unpack(Spot.PASS_THROUGH))
	stand:SetAllPoints(button)
	stand:Hide()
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
	driver = want
	if want then
		RegisterStateDriver(stand, "visibility", want)
	else
		UnregisterStateDriver(stand, "visibility")
		stand:Hide()
	end
end

local function ApplyAfterCombat()
	queued = false
	Spot.Apply()
end

function Spot.Apply()
	if InCombatLockdown() then
		if not queued then
			queued = true
			K.Combat.Queue(ApplyAfterCombat)
		end
		return
	end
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

function Spot.Frame()
	return stand
end
