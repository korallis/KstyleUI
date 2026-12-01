-- test-widgets-lazy-priest.lua: the priest's glass orb, lit on each of its trees through that tree's own render story (Discipline with Power Infusion spent, Holy with Inner Focus waiting and Holy Purpose up, Shadow in Shadowform with Shadow Weaving on the target), stays within its tree's action bar region ceiling (the lit priest's in test-widgets-lazy.lua on Discipline and Holy, the Shadowform crest's plus the orb on Shadow), shows that tree's own orb and loads only the glass orb's sheets, its tree's landing burst and the race vessel, and none when switched off.
local function count(env)
	local n = 0
	for _, frame in ipairs(env._frames) do
		n = n + #frame._regions
	end
	return n
end

-- Assigned(env) -> the centrepiece sheets (the vessel, glass, halo and hammer folders) any region was given while the scene was built.
local function Assigned(env)
	local seen = {}
	for _, frame in ipairs(env._frames) do
		for _, region in ipairs(frame._regions) do
			for _, call in ipairs(region._calls or {}) do
				local path = call.method == "SetTexture" and type(call.args[1]) == "string" and call.args[1] or ""
				local folder, file = path:match("Medallions[\\/](%a+)[\\/](%w+)%.png$")
				if folder == "Orbs" or folder == "Glass" or folder == "Halo" or folder == "Hammer" then seen[folder .. "/" .. file] = true end
			end
		end
	end
	return seen
end

do
	local original, measured = dofile
	_G.dofile = function(path)
		local result = original(path)
		if path == "Tools/render/scenes/_common.lua" then
			local force = result.ForceScreen
			result.ForceScreen = function(env, ...)
				measured = env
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
	-- Discipline and Holy stay within the lit priest's ceiling in test-widgets-lazy.lua (4,964): the halo takes its spell's rail
	-- seat, so Discipline measured 4,960 with it and 4,964 without, and Holy 4,952 with its two proc sheets (4,948 without).
	-- The Shadowform crest builds more of its own: this fixture measured 4,977 before the halo, the same with the halo off, so the
	-- lit priest's 4,964 never bounded it. As the paladin's hammer and the hunter's and warlock's trees in the sibling files do, its
	-- ceiling is that fixture's own count plus the centrepiece: the halo's regions (its dot, the Shadow Weaving
	-- bar's dot, the meniscus and its mask, the sheet frame, and the light, jewel and flare in each of the slot's two copies).
	-- The glass orb then took the halo's place: its glass body sits under the vessel and the story's first cast lands its
	-- school's burst, measured on Shadow at 4,991.
	local CEILING = { Disc = 4964, Holy = 4964, Shadow = 4991 }
	local VESSEL = "Orbs/Vessel" .. Hud.RACES.PRIEST
	-- Every tree draws the same glass orb (Glass/), tinted by its tree; a landing's burst is the landed spell's own school, loaded
	-- once the lit story's cast lands (Inner Fire, a holy spell, on every tree), a proc's turning sigil only where the tree has a
	-- proc, and the ray-free corona only where a flare sits in an aura slot (a proc's, or a great cooldown read from an aura) and keeps it for Calm.
	local GLASS = { "Glass/Orb", "Glass/Sheen", "Glass/Light", "Glass/Core", "Glass/Meniscus", "Glass/Corona" }
	local TREES = {
		{ form = "disc", school = "Disc", sheets = { "Glass/BurstHoly" } },
		{ form = "holy", school = "Holy", sheets = { "Glass/BurstHoly", "Glass/Sigil", "Glass/CoronaCalm" } },
		{ form = "shadowform", school = "Shadow", sheets = { "Glass/BurstHoly", "Glass/CoronaCalm" } },
	}
	for _, each in ipairs(TREES) do
		-- Drop the last build first, as test-widgets-lazy-melee does, so two HUDs never sit in memory together.
		measured = nil
		collectgarbage("collect")
		rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or name == "RENDER_FORM" and each.form or getenv(name) end)
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "PRIEST", applyPreset = true }))
		local allowed = { [VESSEL] = true }
		for _, sheet in ipairs(GLASS) do allowed[sheet] = true end
		for _, sheet in ipairs(each.sheets) do allowed[sheet] = true end
		local seen = Assigned(assert(measured))
		for sheet in pairs(seen) do
			assert(allowed[sheet], "PRIEST " .. each.school .. " loads " .. sheet .. ", which its orb does not draw")
		end
		for sheet in pairs(allowed) do
			assert(seen[sheet], "PRIEST " .. each.school .. " draws " .. sheet)
		end
		local created, orb = count(measured), nil
		for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
		assert(orb and orb.school == each.school, "the lit priest on " .. each.school .. " shows its own orb")
		assert(created <= CEILING[each.school] and #measured._errors == 0, "PRIEST " .. each.school .. " lit creates " .. created .. " action bar regions, over " .. CEILING[each.school])
		print("lazy regions actionbars lit PRIEST " .. each.school .. ": " .. created)
	end
	-- Switched off, the priest loads no centrepiece sheet at all.
	measured = nil
	collectgarbage("collect")
	rawset(os, "getenv", function(name) return name == "RENDER_TRACKERS" and "lit" or name == "RENDER_FORM" and "holy" or getenv(name) end)
	local opts = Hud.Options({ layout = "DPS", class = "PRIEST", applyPreset = true })
	opts.settings.ActionBars = opts.settings.ActionBars or {}
	opts.settings.ActionBars.crestOrb = false
	Hud.Module("actionbars", opts)
	assert(#measured._errors == 0, table.concat(measured._errors, "\n"))
	local sheet = next(Assigned(measured))
	assert(sheet == nil, "PRIEST with the orb off loads " .. tostring(sheet))
	rawset(os, "getenv", getenv)
	_G.dofile = original
	_G.RENDER_SCREEN, _G.RENDER_SCENE_LIB = screen, lib
end

print("widgets lazy priest ok")
