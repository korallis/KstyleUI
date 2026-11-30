-- test-widgets-lazy-ranged.lua: the hunter's bow on Marksmanship and Survival, the warlock's soul shard on Demonology and Destruction, and the shaman's totem on Enhancement and Restoration, lit, stay within that tree's action bar region ceiling and show that tree's own centrepiece. The lit story's own trees for them, Beast Mastery, Affliction and Elemental, are among the lit class ceilings in test-widgets-lazy.lua, beside the comment that says why each ceiling is what it is.

local function count(env)
	local n = 0
	for _, frame in ipairs(env._frames) do
		n = n + #frame._regions
	end
	return n
end

do
	local original, measured, tree, talent = dofile, nil, nil, nil
	_G.dofile = function(path)
		local result = original(path)
		if path == "Tools/render/scenes/_common.lua" then
			local force = result.ForceScreen
			result.ForceScreen = function(env, ...)
				measured = env
				if tree then
					local info, book = env.C_SpecializationInfo or {}, env.C_SpellBook or {}
					local known = book.IsSpellKnown
					info.GetSpecialization = function() return tree end
					book.IsSpellKnown = function(id, ...) return id == talent or known ~= nil and known(id, ...) end
					env.C_SpecializationInfo, env.C_SpellBook = info, book
				end
				return force(env, ...)
			end
		end
		return result
	end
	local screen, lib = _G.RENDER_SCREEN, _G.RENDER_SCENE_LIB
	_G.RENDER_SCREEN = { width = 5120, height = 1440, size = "auto" }
	_G.RENDER_SCENE_LIB = true
	local Hud = dofile("Tools/render/scenes/hud.lua")
	local getenv = os.getenv
	rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or getenv(name) end)
	for _, each in ipairs({ { "HUNTER", 2, "Marks", 5136, 1310532 }, { "HUNTER", 3, "Survival", 5160, 1310532, true },
		{ "WARLOCK", 2, "Demonology", 5239, 440870, true }, { "WARLOCK", 3, "Destruction", 5244, 18096, true },
		{ "SHAMAN", 2, "Enhancement", 4969, 425336 }, { "SHAMAN", 3, "Restoration", 4973, 16188 } }) do
		local class, school, limit = each[1], each[3], each[4]
		tree, talent = each[2], each[5]
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = class, applyPreset = true }))
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == school and (orb.window == true) == (each[6] == true), "the lit " .. class .. " on tree " .. tree .. " shows its own centrepiece")
		assert(created <= limit and #measured._errors == 0, class .. " " .. school .. " lit creates " .. created .. " action bar regions, over " .. limit)
		print("lazy regions actionbars lit " .. class .. " " .. school .. ": " .. created)
	end
	rawset(os, "getenv", getenv)
	_G.dofile = original
	_G.RENDER_SCREEN, _G.RENDER_SCENE_LIB = screen, lib
end

print("widgets lazy ranged ok")
