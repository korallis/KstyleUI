-- Init.lua: the KstyleUI_Chat addon table, which the module's files share, with its secret-safe value and scale reads and the guard that keeps the chat's own alpha writes out of its alpha hooks.
local addonName, ns = ...

local K = KstyleUI

ns.addonName = addonName

local writingAlpha = false

function ns.IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

function ns.IsText(v)
	return not ns.IsSecret(v) and type(v) == "string"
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

function ns.WriteAlpha(frame, alpha)
	writingAlpha = true
	frame:SetAlpha(alpha)
	writingAlpha = false
end

function ns.WritingAlpha()
	return writingAlpha
end
