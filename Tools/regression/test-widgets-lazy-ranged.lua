-- test-widgets-lazy-ranged.lua: the hunter's bow on Marksmanship and Survival, the warlock's soul shard on Demonology and Destruction, the shaman's totem on Enhancement and Restoration, and the druid's antlers on Balance, Feral in Cat and Bear Form and Restoration, lit, stay within that tree's action bar region ceiling and show that tree's own centrepiece. The lit story's own trees for them, Beast Mastery, Affliction and Elemental, are among the lit class ceilings in test-widgets-lazy.lua; the druid's antlers give back their spell's rail seat and rim sigil, so each tree measures below the same form's story without one (caster and bear 5,347, cat 5,482 with its combo crown). Both are beside the comment that says why each ceiling is what it is.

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
	local story = {}
	-- Spell icons on the rail adds 6 regions for each rail medal (test-widgets-lazy.lua says which): measured below.
	-- The glass orb, then in the race's vessel, with the first landing's burst, then measured each row one to three regions higher.
	-- From the approved crest plan, the glass bezel's combat-entry wave (one region) and a gold hairline on every rail medal (one each) then joined the glass orb, which lost its race vessel (one fewer): measured on each row below.
	rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or story[name] or getenv(name) end)
	for _, each in ipairs({ { "HUNTER", 2, "Marks", 5175, 1310532 }, { "HUNTER", 3, "Survival", 5213, 1310532, true },
		{ "WARLOCK", 2, "Demonology", 5259, 440870, true }, { "WARLOCK", 3, "Destruction", 5264, 18096, true },
		{ "SHAMAN", 2, "Enhancement", 4985, 425336 }, { "SHAMAN", 3, "Restoration", 4989, 16188 },
		{ "DRUID", nil, "Balance", 5225, nil, true, { RENDER_TRACKERS_SPEC = "balance" } },
		{ "DRUID", nil, "Feral", 5451, nil, true, { RENDER_TRACKERS_SPEC = "feral", RENDER_FORM = "cat" } },
		{ "DRUID", nil, "Feral", 5242, nil, false, { RENDER_TRACKERS_SPEC = "feral", RENDER_FORM = "bear" } },
		{ "DRUID", nil, "Restoration", 5236, nil, false, { RENDER_TRACKERS_SPEC = "restoration" } } }) do
		local class, school, limit = each[1], each[3], each[4]
		tree, talent, story = each[2], each[5], each[7] or {}
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = class, applyPreset = true }))
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == school and (orb.window == true) == (each[6] == true), "the lit " .. class .. " on " .. school .. " shows its own centrepiece")
		assert(created <= limit and #measured._errors == 0, class .. " " .. school .. " lit creates " .. created .. " action bar regions, over " .. limit)
		print("lazy regions actionbars lit " .. class .. " " .. school .. (story.RENDER_FORM and " " .. story.RENDER_FORM or "") .. ": " .. created)
	end
	rawset(os, "getenv", getenv)
	_G.dofile = original
	_G.RENDER_SCREEN, _G.RENDER_SCENE_LIB = screen, lib
end

print("widgets lazy ranged ok")
