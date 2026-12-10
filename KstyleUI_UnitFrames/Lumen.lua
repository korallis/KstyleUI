-- Lumen.lua: the Lumen look's palette, gem and font roles for the unit frames, named here and nowhere else: token colours, two colours mixed from tokens, and the diamond gem.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens

local Lumen = {}
ns.Lumen = Lumen

local TOKENS = { gold = "gilt", goldLit = "giltLit", muted = "muted", deep = "deep", hudPlayerHealth = "hudPlayerHealth", hudTargetHealth = "hudTargetHealth" }

local RECIPES = {
	cast = { "neutral", "white", 0.28 },
	subLabel = { "text", "giltLit", 0.25 },
}

local ROLES = { cap = "caps", time = "time", caption = "body" }

local cache = {}

function Lumen.Color(name)
	local hit = cache[name]
	if hit then
		return hit[1], hit[2], hit[3]
	end
	local token, recipe = TOKENS[name], RECIPES[name]
	local r, g, b
	if token then
		r, g, b = Tokens.Color(token)
	elseif recipe then
		local r1, g1, b1 = Tokens.Color(recipe[1])
		local r2, g2, b2 = Tokens.Color(recipe[2])
		r, g, b = Widgets.Mix(r1, g1, b1, 1, r2, g2, b2, 1, recipe[3])
	else
		error("UnitFrames.Lumen.Color: unknown colour " .. tostring(name), 2)
	end
	cache[name] = { r, g, b }
	return r, g, b
end

function Lumen.Font(role)
	return Tokens.Font(ROLES[role] or "body")
end

function Lumen.Gem(parent, layer)
	local gem = parent:CreateTexture(nil, layer or "OVERLAY")
	gem:SetTexture((Tokens.Texture("diamond")))
	gem:SetVertexColor(Lumen.Color("goldLit"))
	return gem
end
