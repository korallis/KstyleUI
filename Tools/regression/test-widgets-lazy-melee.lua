-- test-widgets-lazy-melee.lua: the rogue's vial, the warrior's shield and the paladin's hammer, lit on each of their trees, stay within that tree's action bar region ceiling and show that tree's own centrepiece; the rogue's and the paladin's load only that tree's sheets, and the paladin's none when switched off. Why each ceiling is what it is sits beside the lit class ceilings in test-widgets-lazy.lua.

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
	-- The orb plan loads only the player's race vessel and the current tree's sheets: a cold build of each tree assigns no
	-- other tree's poison, core, surface line or proc and no other race's vessel to any region, whatever the region count.
	local VIAL = { Assassination = { "Cold", "Venom" }, Combat = { "Cold" }, Subtlety = { "Cold", "Premeditation", "Mark" } }
	for _, each in ipairs({ { 1, "Assassination", 5186 }, { 2, "Combat", 5182 }, { 3, "Subtlety", 5190 } }) do
		tree = each[1]
		-- Drop the last build first: held beside the new one with its uncollected garbage, three rogue HUDs went past the
		-- 4,096 MB per-file budget.
		measured = nil
		collectgarbage("collect")
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "ROGUE", applyPreset = true }))
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each[2], "the lit rogue on tree " .. tree .. " shows its own vial")
		local allowed, vessels = { Frame = true, Mask = true, ["Light" .. each[2]] = true, ["Core" .. each[2]] = true, ["Meniscus" .. each[2]] = true }, {}
		for _, name in ipairs(VIAL[each[2]]) do allowed[name] = true end
		for _, frame in ipairs(measured._frames) do
			for _, region in ipairs(frame._regions) do
				local file = region._state and region._state.Texture and tostring(region._state.Texture[1] or "")
				local vial, vessel = file and file:match("Vial[\\/](%w+)%.png$"), file and file:match("[\\/](Vessel%w+)%.png$")
				assert(not vial or allowed[vial], "ROGUE " .. each[2] .. " loads another tree's vial sheet " .. tostring(vial))
				if vessel then vessels[vessel] = true end
			end
		end
		assert(next(vessels) and not next(vessels, next(vessels)), "ROGUE " .. each[2] .. " loads one race vessel")
		assert(created <= each[3] and #measured._errors == 0, "ROGUE " .. each[2] .. " lit creates " .. created .. " action bar regions, over " .. each[3])
		print("lazy regions actionbars lit ROGUE " .. each[2] .. ": " .. created)
	end
	for _, each in ipairs({ { "arms", "Arms", 5192 }, { "fury", "Fury", 5197 }, { "protection", "Prot", 5168 } }) do
		tree, talent, measured = nil, nil, nil
		collectgarbage("collect")
		rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or name == "RENDER_TRACKERS_SPEC" and each[1] or getenv(name) end)
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "WARRIOR", applyPreset = true }))
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each[2], "the lit warrior on " .. each[1] .. " shows its own shield")
		assert(created <= each[3] and #measured._errors == 0, "WARRIOR " .. each[2] .. " lit creates " .. created .. " action bar regions, over " .. each[3])
		print("lazy regions actionbars lit WARRIOR " .. each[2] .. ": " .. created)
	end
	-- The warrior's spec stays out of the paladin's builds, which name their tree directly.
	rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or getenv(name) end)
	-- The paladin's hammer is the same piece again, lit from a lit paladin's 5,047 without it: Holy's carries Divine Favor and
	-- Infusion of Light inside (5,066), Protection's Shieldsworn and Reckoning's four bands (5,076), and Retribution's
	-- sunburst follows Vengeance's stacks through an aura slot and builds no cooldown timer (5,059).
	-- Assigned(env) -> the centrepiece sheets (the orb, bow, vial, shield and hammer folders) any region was given while the scene was built.
	local function Assigned(env)
		local seen = {}
		for _, frame in ipairs(env._frames) do
			for _, region in ipairs(frame._regions) do
				for _, call in ipairs(region._calls or {}) do
					local path = call.method == "SetTexture" and type(call.args[1]) == "string" and call.args[1] or ""
					local folder, file = path:match("Medallions[\\/](%a+)[\\/](%w+)%.png$")
					if folder == "Orbs" or folder == "Bow" or folder == "Vial" or folder == "Shield" or folder == "Hammer" then seen[folder .. "/" .. file] = true end
				end
			end
		end
		return seen
	end
	-- Only the player's vessel and the current tree's hammer sheets load, never another tree's, the bow's, the vial's, the shield's or the mage's glass.
	local SHEETS = { Holy = { "Favor", "Infusion" }, Prot = { "Shieldsworn", "Reckoning" }, Ret = {} }
	for _, each in ipairs({ { 1, "Holy", 5066 }, { 2, "Prot", 5076 }, { 3, "Ret", 5059 } }) do
		tree, measured = each[1], nil
		collectgarbage("collect")
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "PALADIN", applyPreset = true }))
		local allowed = { ["Orbs/Vessel" .. Hud.RACES.PALADIN] = true, ["Hammer/Frame"] = true }
		for _, part in ipairs({ "Light", "Core", "Meniscus" }) do allowed["Hammer/" .. part .. each[2]] = true end
		for _, sheet in ipairs(SHEETS[each[2]]) do allowed["Hammer/" .. sheet] = true end
		local seen = Assigned(measured)
		for sheet in pairs(seen) do
			assert(allowed[sheet], "PALADIN " .. each[2] .. " loads " .. sheet .. ", which its hammer does not draw")
		end
		for sheet in pairs(allowed) do
			assert(seen[sheet], "PALADIN " .. each[2] .. " draws " .. sheet)
		end
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each[2] and (orb.window == true) == (tree == 3), "the lit paladin on tree " .. tree .. " shows its own hammer")
		assert(created <= each[3] and #measured._errors == 0, "PALADIN " .. each[2] .. " lit creates " .. created .. " action bar regions, over " .. each[3])
		print("lazy regions actionbars lit PALADIN " .. each[2] .. ": " .. created)
	end
	-- Switched off, the paladin loads no centrepiece sheet at all.
	tree = 1
	local opts = Hud.Options({ layout = "DPS", class = "PALADIN", applyPreset = true })
	opts.settings.ActionBars = opts.settings.ActionBars or {}
	opts.settings.ActionBars.crestOrb = false
	Hud.Module("actionbars", opts)
	assert(#measured._errors == 0, table.concat(measured._errors, "\n"))
	local sheet = next(Assigned(measured))
	assert(sheet == nil, "PALADIN with the hammer off loads " .. tostring(sheet))
	tree = nil
	rawset(os, "getenv", getenv)
	_G.dofile = original
	_G.RENDER_SCREEN, _G.RENDER_SCENE_LIB = screen, lib
end

print("widgets lazy melee ok")
