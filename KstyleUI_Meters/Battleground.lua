-- Battleground.lua: the Meters part that re-places the meter cards when a loading screen takes the player into or out of a battleground, where Layout steps a card that would meet Blizzard's flag-carrier column below it (Setup.Layouts.BattlegroundDrop).
local _, ns = ...

local K = KstyleUI
local EVENT = "PLAYER_ENTERING_WORLD"

local keys = {}
for key in pairs(K.Setup.Layouts.BATTLEGROUND_KEYS) do
	keys[#keys + 1] = key
end
table.sort(keys)

local Battleground = { placedInside = false }
ns.Battleground = Battleground

local function Inside()
	local _, instanceType = IsInInstance()
	return instanceType == "pvp"
end

function Battleground:Apply()
	if not ns.IsRunning() then
		return
	end
	local inside = Inside()
	if inside == self.placedInside then
		return
	end
	self.placedInside = inside
	for _, key in ipairs(keys) do
		K.Layout.Refresh(key)
	end
end

function Battleground:Start()
	ns.Watch(self, EVENT)
	self:Apply()
end

function Battleground:Stop()
	ns.Unwatch(self, EVENT)
end

Battleground.OnEvent = Battleground.Apply
