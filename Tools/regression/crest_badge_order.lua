-- crest_badge_order.lua: Order.Check(split, classes) builds the HUD scene's action bars for each class named with every crest tracker lit (RENDER_TRACKERS=lit) and two trinkets worn, then builds every crest piece the class can show: each talent tree in turn, with the lit story's spells, every spell, and every spell but the centrepiece's talents and a priest's shadow spells, the hunter's hawk perches out, then with the rail and the centrepiece off, and the priest in a party and a raid. At each of six screens it checks the bar mode again, walks the hub's frames as they stand then, and asserts that every one draws below the level badge's own frame, except the five-second ring, which draws above it round the badge, and that the crest and the badge draw below every shown action slot. At each screen a slot's proc and a level-up then play the hub's 3D scenes, with the models behind the crest and on it, and each shown scene must draw below the badge and the slots too. At the first screen a crest piece raised to the badge, then to a slot, must be the first frame the check names, so the check is seen to reach the pieces and not only the hub's own art. The owner chose that crest bursts keep their size and pass behind the slots and the badge, so the order is checked whatever a piece's size, place or alpha. With split nil the bars stay joined, "slab" switches the Medallions slab off and "moved" moves bar 2 up out of line, so the crest stands on its own Crest Layout element.
local Order = {}

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 }, { 3840, 2160 } }
local RANK = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local MANA = { PALADIN = true, PRIEST = true, DRUID = true, SHAMAN = true, MAGE = true, HUNTER = true, WARLOCK = true }
local SPLIT_MOVE = 14
-- Shadowform and Shadow Weaving's ranks (Forever spell IDs, as KstyleUI_ActionBars/SlabVigil.lua names them): a priest who knows
-- neither builds the healer's crest pieces.
local SHADOW = { 15473, 15257, 15331, 15332, 15333, 15334 }
-- Core/EffectModels.lua refuses a second hub model within 2.5 s of the last, so each scene starts this much later on the clock.
local MODEL_GAP = 3

local function Strata(frame)
	while frame do
		local strata = frame:GetFrameStrata()
		if strata then
			return strata
		end
		frame = frame:GetParent()
	end
	return "MEDIUM"
end

-- Frames at the same strata and frame level have no draw order the client promises, so a frame is below another only at a
-- lower strata, or at the same strata and a lower frame level.
local function Under(frame, over)
	local a, b = RANK[Strata(frame)], RANK[Strata(over)]
	return a < b or a == b and frame:GetFrameLevel() < over:GetFrameLevel()
end

local function Above(frames, over)
	local n, first = 0, nil
	for _, f in ipairs(frames) do
		if not Under(f, over) then
			n, first = n + 1, first or f
		end
	end
	return n, first
end

local function Walk(frame, skip, out)
	if skip[frame] then
		return out
	end
	out[#out + 1] = frame
	for _, child in ipairs({ frame:GetChildren() }) do
		Walk(child, skip, out)
	end
	return out
end

local function Name(frame, owners, hub)
	local f = frame
	while f and f ~= hub do
		if owners[f] then
			return owners[f]
		end
		f = f:GetParent()
	end
	return "the hub"
end

local function Screen(env, width, height)
	env.GetPhysicalScreenSize = function() return width, height end
	env.UIParent._width, env.UIParent._height = 768 * width / height / env.UIParent._scale, 768 / env.UIParent._scale
	env.FireEvent("DISPLAY_SIZE_CHANGED")
	env.RunTimers()
end

function Order.Check(split, classes)
	assert(split == nil or split == "slab" or split == "moved", "Order.Check takes split: nil for joined bars, \"slab\" for the slab off or \"moved\" for bar 2 out of line")
	local original, measured = dofile, nil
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
	_G.RENDER_SCENE_LIB, _G.RENDER_TRACKERS = true, "lit"
	_G.RENDER_SLAB, _G.RENDER_BAR_MOVE = split == "slab" and "off" or nil, split == "moved" and "actionbars.bar2=" .. SPLIT_MOVE or nil
	_G.RENDER_SCREEN = { width = SCREENS[1][1], height = SCREENS[1][2], size = "auto" }
	local mode = split == "slab" and "slab off" or split == "moved" and "bar 2 moved up" or "joined"
	local Hud = dofile("Tools/render/scenes/hud.lua")
	local function One(class)
		local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = class, applyPreset = true }))
		local env, Slab = measured, ns.Slab
		local hub = Slab.hub
		env.GetInventoryItemID = function(_, slot) return slot == 13 and 5002 or slot == 14 and 5003 or nil end
		env.C_Item.GetItemSpell = function(id) if id == 5002 or id == 5003 then return "Use", id + 4000 end end
		env.GetTotemInfo = env.GetTotemInfo or function() return false, "", 0, 0, 0, 1, 0 end
		env.C_SpecializationInfo = env.C_SpecializationInfo or {}
		-- A tree's centrepiece and rail build only while that tree is the player's, a centrepiece's choice with or without a proc
		-- or window talent only while that talent is or is not known, a priest's healing pieces only without Shadowform, and the
		-- priest's party and raid pop-offs only in a party or raid. A built piece stays built, so after these passes every piece
		-- the class can show is measured at once.
		local untaught = {}
		for _, id in ipairs(class == "PRIEST" and SHADOW or {}) do untaught[id] = true end
		local orb = ns.SlabOrb.CLASSES[class]
		for _, each in ipairs(orb and orb.trees or {}) do
			for _, id in ipairs(each.talent or {}) do untaught[id] = true end
		end
		for _, each in ipairs(orb and orb.procs or {}) do
			for _, id in ipairs(each.when or {}) do untaught[id] = true end
		end
		local story = env.C_SpellBook.IsSpellKnown
		for _, known in ipairs({ story, function() return true end, function(id) return not untaught[id] end }) do
			env.C_SpellBook.IsSpellKnown = known
			env.FireEvent("SPELLS_CHANGED")
			for tree = 1, 3 do
				env.C_SpecializationInfo.GetSpecialization = function() return tree end
				env.FireEvent("PLAYER_TALENT_UPDATE")
				env.RunTimers()
				if ns.SlabHawks then ns.SlabHawks.Update() end
				ns.SlabTrackers.Update()
			end
		end
		-- A piece the rail or the centrepiece holds is not drawn twice, so it builds once both are off.
		env.KstyleUI.Options.Write("ActionBars", "crestRail", false)
		env.KstyleUI.Options.Write("ActionBars", "crestOrb", false)
		env.RunTimers()
		ns.SlabTrackers.Update()
		if class == "PRIEST" then
			for _, raid in ipairs({ false, true }) do
				env.IsInGroup, env.IsInRaid = function() return true end, function() return raid end
				env.FireEvent("GROUP_ROSTER_UPDATE")
				env.RunTimers()
				ns.SlabTrackers.Update()
			end
		end
		local proc
		for n = 1, 12 do
			local action = env._game.slots[n]
			if not proc and action and action.type == "spell" then proc = action.id end
		end
		assert(proc, class .. " " .. mode .. ": a spell on the first bar to proc")
		local badge, frames, owners
		local function Measure(at)
			assert((hub:GetParent() == Slab.crest) == (split ~= nil), at .. ": the crest stands " .. (split and "on its own element" or "in the joined slab's gap"))
			local form = ns.SlabTrackers.state.forms.crest
			assert(form, at .. ": the trackers stand on the crest")
			badge = hub.badge
			assert(badge and hub.plaque:GetParent() == badge and hub.level:GetParent() == badge, at .. ": the plaque and the level number stand on the badge's own frame")
			local skip, rings = { [badge] = true }, {}
			owners = {}
			for name, piece in pairs(form.pieces) do
				for _, face in ipairs({ piece, unpack(piece.twins or {}) }) do
					owners[face] = piece.spec.key or tostring(name)
					if piece.spec.key == "crestFiveSecond" then
						skip[face], rings[#rings + 1] = true, face
					end
				end
			end
			assert((#rings > 0) == (MANA[class] == true), at .. ": the five-second ring is built exactly for a mana class (" .. #rings .. ")")
			frames = Walk(hub, skip, {})
			local ringFrames = {}
			for _, ring in ipairs(rings) do
				Walk(ring, {}, ringFrames)
			end
			local faces, built = 0, 0
			for _, f in ipairs(frames) do
				faces = faces + (owners[f] and 1 or 0)
			end
			for face in pairs(owners) do
				built = built + (skip[face] and 0 or 1)
			end
			assert(faces == built, string.format("%s: every crest piece stands under the hub (%d of %d)", at, faces, built))
			assert(#frames > 100 and faces > 10, string.format("%s: the hub's own art and the crest pieces are measured (%d frames, %d pieces)", at, #frames, faces))
			assert(hub:IsVisible() and hub.level:IsVisible() and hub.level:GetText() ~= "", at .. ": the crest and its level number show")
			local slot
			for _, bar in pairs(ns.bars) do
				for _, b in ipairs(bar.buttons or {}) do
					if b:IsVisible() and (not slot or Under(b, slot)) then slot = b end
				end
			end
			assert(slot, at .. ": a shown action slot to measure against")
			assert(Under(badge, slot), at .. ": the level badge draws below the action slots")
			local n, first = Above(frames, slot)
			assert(n == 0, first and string.format("%s: %d crest frames draw at or above an action slot (%s level %d), first %s at %s level %d", at, n, Strata(slot), slot:GetFrameLevel(), Name(first, owners, hub), Strata(first), first:GetFrameLevel()))
			n, first = Above(frames, badge)
			assert(n == 0, first and string.format("%s: %d crest frames draw at or above the level badge (level %d), first %s at level %d", at, n, badge:GetFrameLevel(), Name(first, owners, hub), first:GetFrameLevel()))
			for _, f in ipairs(ringFrames) do
				assert(Under(badge, f) and Under(f, slot), at .. ": the five-second ring draws above the level badge and below the action slots")
			end
			return slot
		end
		local function Scenes(at, slot)
			local fires = {
				{ "proc", function()
					env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", proc)
					env.RunTimers()
					env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", proc)
				end },
				{ "level-up", function() env.FireEvent("PLAYER_LEVEL_UP", tonumber(hub.level:GetText()) or 60) end },
			}
			for _, behind in ipairs({ false, true }) do
				env.KstyleUI.Options.Write("ActionBars", "bezelModels", behind)
				env.RunTimers()
				for _, fire in ipairs(fires) do
					local what = string.format("%s: the hub's 3D %s scene with the models %s the crest", at, fire[1], behind and "behind" or "on")
					env._time = env._time + MODEL_GAP
					fire[2]()
					local shown = 0
					for _, f in ipairs(env._frames) do
						if f:GetObjectType() == "ModelScene" and f:IsVisible() then
							shown = shown + 1
							assert(Under(f, badge) and Under(f, slot), string.format("%s draws at %s level %d, at or above the level badge (level %d) or an action slot", what, Strata(f), f:GetFrameLevel(), badge:GetFrameLevel()))
						end
					end
					assert(shown > 0, what .. " shows")
					env.KstyleUI.Effects.StopModels("hub")
					env.RunTimers()
				end
			end
		end
		for i, size in ipairs(SCREENS) do
			local at = class .. " " .. mode .. " " .. size[1] .. "x" .. size[2]
			if i > 1 then Screen(env, size[1], size[2]) end
			local slot = Measure(at)
			if i == 1 then
				local key, piece
				for _, each in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
					local k = each.spec.key
					if k and k ~= "crestFiveSecond" and (not key or k < key) then key, piece = k, each end
				end
				local level, strata = piece:GetFrameLevel(), piece:GetFrameStrata()
				piece:SetFrameLevel(badge:GetFrameLevel())
				local _, first = Above(frames, badge)
				assert(first == piece, at .. ": " .. key .. " raised to the level badge is the first frame the check names, not " .. (first and Name(first, owners, hub) or "none"))
				piece:SetFrameStrata(Strata(slot))
				piece:SetFrameLevel(slot:GetFrameLevel())
				_, first = Above(frames, slot)
				assert(first == piece, at .. ": " .. key .. " raised to an action slot is the first frame the check names, not " .. (first and Name(first, owners, hub) or "none"))
				piece:SetFrameStrata(strata)
				piece:SetFrameLevel(level)
				Measure(at .. " after the raised piece is put back")
			end
			Scenes(at, slot)
		end
		assert(#env._errors == 0, class .. " " .. mode .. ": " .. tostring(env._errors[1]))
	end
	-- A class's scene holds about 700 MB; collecting once its locals are out of scope frees it before the next class builds.
	for _, class in ipairs(classes) do
		One(class)
		measured = nil
		collectgarbage("collect")
	end
	_G.dofile, _G.RENDER_TRACKERS, _G.RENDER_SLAB, _G.RENDER_BAR_MOVE = original, nil, nil, nil
end

return Order
