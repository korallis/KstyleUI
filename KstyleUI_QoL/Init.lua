-- Init.lua: the KstyleUI_QoL addon table, which the module's files share, with its log, secret-safe reads and the list of feature parts.
local addonName, ns = ...

local K = KstyleUI

ns.addonName = addonName
ns.MODULE = "QoL"
ns.K = K
ns.L = K.L
ns.parts = {}

ns.Log, ns.LogOnce = K.Logger(ns.MODULE)
ns.IsSecret = K.IsSecret

function ns.True(value)
	return not ns.IsSecret(value) and value == true
end

function ns.Number(value)
	if ns.IsSecret(value) or type(value) ~= "number" or value ~= value then
		return nil
	end
	return value
end

function ns.AddPart(part)
	ns.parts[#ns.parts + 1] = part
end

function ns.AddSyncPart(name, Sync, Owns)
	ns.AddPart({
		name = name,
		Start = Sync,
		Stop = Sync,
		Setting = function(key)
			if key == nil or type(key) == "string" and Owns(key) then Sync() end
		end,
	})
end
