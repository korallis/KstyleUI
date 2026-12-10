-- Init.lua: the KstyleUI_Cooldowns addon table, which the module's files share, and its devlog helpers.
local _, ns = ...

ns.MODULE = "Cooldowns"
ns.INACTIVE_ALPHA = 0.45
ns.Log, ns.LogOnce = KstyleUI.Logger(ns.MODULE)
ns.IsSecret = KstyleUI.IsSecret

function ns.Plain(value)
	if ns.IsSecret(value) then
		return nil
	end
	return value
end

function ns.Present(value)
	return ns.IsSecret(value) or value ~= nil
end

function ns.Finite(value)
	return not ns.IsSecret(value) and type(value) == "number" and value == value and value > -math.huge and value < math.huge
end
