-- Init.lua: the KstyleUI_Chat addon table, which the module's files share, with its secret-safe value and scale reads.
local addonName, ns = ...

local K = KstyleUI

ns.addonName = addonName

function ns.IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

function ns.Number(v, fallback)
	if ns.IsSecret(v) or type(v) ~= "number" or v ~= v or v <= 0 then
		return fallback
	end
	return v
end

function ns.Ratio(frame, holder)
	local own = ns.Number(frame:GetEffectiveScale(), nil)
	local root = ns.Number((holder or K.Scale.Root()):GetEffectiveScale(), nil)
	if not own or not root then
		return 1
	end
	return own / root
end
