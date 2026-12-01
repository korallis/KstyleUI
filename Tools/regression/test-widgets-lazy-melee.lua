-- test-widgets-lazy-melee.lua: the rogue's, warrior's and paladin's glass orbs, lit on each of their trees, stay within that tree's action bar region ceiling and show that tree's own orb; the rogue's and the paladin's load only the glass orb's sheets and their tree's landing burst, never a race vessel, and the paladin's none when switched off. Why the rogue's and warrior's ceilings are what they are sits beside the lit class ceilings in test-widgets-lazy.lua; the paladin's is explained here.

local function count(env)
	local n = 0
	for _, frame in ipairs(env._frames) do
		n = n + #frame._regions
	end
	return n
end

do
	local original, measured, tree = dofile, nil, nil
	_G.dofile = function(path)
		local result = original(path)
		if path == "Tools/render/scenes/_common.lua" then
			local force = result.ForceScreen
			result.ForceScreen = function(env, ...)
				measured = env
				if tree then
					local info = env.C_SpecializationInfo or {}
					info.GetSpecialization = function() return tree end
					env.C_SpecializationInfo = info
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
	-- Spell icons on the rail adds 6 regions for each rail medal (test-widgets-lazy.lua says which): measured below. The glass
	-- orb then took each centrepiece's place: its glass body and the burst of the story's first landing add
	-- 2 regions to every tree's ceiling. From the approved crest plan, the glass bezel's combat-entry wave (one region) and a gold hairline on every rail medal (one each) then joined the glass orb, which lost its race vessel (one fewer),
	-- measured on every tree below.
	-- Assigned(env) -> the centrepiece sheets (the old orb and its race vessels, glass, bow, vial, shield and hammer folders) any region was given while the scene was built.
	local function Assigned(env)
		local seen = {}
		for _, frame in ipairs(env._frames) do
			for _, region in ipairs(frame._regions) do
				for _, call in ipairs(region._calls or {}) do
					local path = call.method == "SetTexture" and type(call.args[1]) == "string" and call.args[1] or ""
					local folder, file = path:match("Medallions[\\/](%a+)[\\/](%w+)%.png$")
					if folder == "Orbs" or folder == "Glass" or folder == "Bow" or folder == "Vial" or folder == "Shield" or folder == "Hammer" then seen[folder .. "/" .. file] = true end
				end
			end
		end
		return seen
	end
	-- The orb plan loads only the glass orb's sheets and the burst of the school the story's cast lands in, and by the approved
	-- crest plan no race vessel: a cold build of each tree assigns no other burst and no vessel to any region, whatever the region count.
	-- Every tree's lit story lands a cast, so its burst is among them, and each tree's procs turn a sigil;
	-- the ray-free corona only where a flare sits in an aura slot (a proc's, or a great cooldown read from an aura) and keeps it for Calm.
	local GLASS = { "Glass/Orb", "Glass/Sheen", "Glass/Light", "Glass/Core", "Glass/Meniscus", "Glass/Corona" }
	local function Glass(class, what, extra)
		local seen, allowed = Assigned(measured), {}
		for _, sheet in ipairs(GLASS) do allowed[sheet] = true end
		for _, sheet in ipairs(extra) do allowed[sheet] = true end
		for sheet in pairs(seen) do
			assert(allowed[sheet], class .. " " .. what .. " loads " .. sheet .. ", which its orb does not draw")
		end
		for sheet in pairs(allowed) do
			assert(seen[sheet], class .. " " .. what .. " draws " .. sheet)
		end
	end
	for _, each in ipairs({ { 1, "Assassination", 5223, "Holy" }, { 2, "Combat", 5219, "Holy" }, { 3, "Subtlety", 5227, "Holy" } }) do
		tree = each[1]
		-- Drop the last build first: held beside the new one with its uncollected garbage, three rogue HUDs went past the
		-- 4,096 MB per-file budget.
		measured = nil
		collectgarbage("collect")
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "ROGUE", applyPreset = true }))
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each[2], "the lit rogue on tree " .. tree .. " shows its own orb")
		Glass("ROGUE", each[2], { "Glass/Burst" .. each[4], "Glass/Sigil", "Glass/CoronaCalm" })
		assert(created <= each[3] and #measured._errors == 0, "ROGUE " .. each[2] .. " lit creates " .. created .. " action bar regions, over " .. each[3])
		print("lazy regions actionbars lit ROGUE " .. each[2] .. ": " .. created)
	end
	for _, each in ipairs({ { "arms", "Arms", 5242 }, { "fury", "Fury", 5233 }, { "protection", "Prot", 5204 } }) do
		tree, measured = nil, nil
		collectgarbage("collect")
		rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or name == "RENDER_TRACKERS_SPEC" and each[1] or getenv(name) end)
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "WARRIOR", applyPreset = true }))
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each[2], "the lit warrior on " .. each[1] .. " shows its own orb")
		assert(created <= each[3] and #measured._errors == 0, "WARRIOR " .. each[2] .. " lit creates " .. created .. " action bar regions, over " .. each[3])
		print("lazy regions actionbars lit WARRIOR " .. each[2] .. ": " .. created)
	end
	-- The warrior's spec stays out of the paladin's builds, which name their tree directly.
	rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or getenv(name) end)
	-- The paladin's centrepiece (once its hammer) is the same piece again, lit from a lit paladin's 5,047 without it: Holy's carries Divine Favor and
	-- Infusion of Light inside (5,066), Protection's Shieldsworn and Reckoning's four bands (5,076), and Retribution's
	-- sunburst follows Vengeance's stacks through an aura slot and builds no cooldown timer (5,059).
	-- Only the glass orb's sheets and the tree's Holy burst load, never a race vessel.
	for _, each in ipairs({ { 1, "Holy", 5060 }, { 2, "Prot", 5070 }, { 3, "Ret", 5053 } }) do
		tree, measured = each[1], nil
		collectgarbage("collect")
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "PALADIN", applyPreset = true }))
		Glass("PALADIN", each[2], each[2] == "Ret" and { "Glass/BurstHoly", "Glass/CoronaCalm" } or { "Glass/BurstHoly", "Glass/Sigil", "Glass/CoronaCalm" })
		local created, orb = count(assert(measured)), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each[2] and (orb.window == true) == (tree == 3), "the lit paladin on tree " .. tree .. " shows its own orb")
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
	assert(sheet == nil, "PALADIN with the orb off loads " .. tostring(sheet))
	tree = nil
	rawset(os, "getenv", getenv)
	_G.dofile = original
	_G.RENDER_SCREEN, _G.RENDER_SCENE_LIB = screen, lib
end

print("widgets lazy melee ok")
