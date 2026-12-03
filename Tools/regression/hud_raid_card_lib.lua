-- hud_raid_card_lib.lua: a Frames HUD with bars 1 and 2 in two rows, a raid roster with the player's assigned role and a hostile focus carrying its full row of eight debuffs, and the checks that the HUD's fit counts the raid card at the size the raid headers draw it and that the focus frame and every debuff it shows stand clear of that card.
local Suite = dofile("Tools/regression/suite_env.lua")
local Group = dofile("Tools/regression/group_env.lua")
local A = dofile("Tools/regression/auras_env.lua")

local Raid = {}

-- The focus frame's debuff row is one row of eight by UnitFrames' defaults. The check fills all eight, so a smaller row
-- cannot make the clearance it checks easier.
local FOCUS_DEBUFFS = 8

-- A warlock with an imp fills the pet bar and a warrior or druid the stance bar, as each layout's usual player does. The
-- druid is Restoration, so the specialization alone already reads as healing before the raid assigns a role.
local PLAYERS = {
	DPS = { "Warlock", "WARLOCK", 9, pet = { { 3110, 135809 }, { 6307, 136168 }, { 2947, 135806 }, { 4511, 136164 } } },
	Tank = { "Warrior", "WARRIOR", 1, forms = { { 2457, 132349 }, { 71, 132341 }, { 2458, 132275 } } },
	Healer = { "Druid", "DRUID", 11, forms = { { 5487, 132276 }, { 1066, 132112 }, { 768, 132115 }, { 783, 132144 } }, spec = { 3, 105, "Restoration", 136041, "HEALER" } },
}

local function Roster(members)
	return Group.Members(members, function(i, m) m.name = "M" .. i end)
end

local function Settle(env)
	env.FireEvent("GROUP_ROSTER_UPDATE")
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunStateDrivers()
	env.UpdateHeaders()
	env.RunTimers()
end

-- New(width, height, layout, role, members) -> env, K: the first-run setup on Frames with the layout, then bars 1 and 2
-- set to two rows, in a raid of members where the player's assigned role is role. A released version keeps the saved scale
-- cache in front of the fit's own, as players have it, so a role change must miss both.
function Raid.New(width, height, layout, role, members)
	local player = PLAYERS[layout]
	local env, K = Suite.New(nil, width, height, function(e)
		-- No raid card check reads a frame's call record, and a raid of 25 over several looks records millions of calls:
		-- 3.7 GB on Linux and over the 4096 MB budget on Windows for test-hud-bar-shapes-raid-readable-roster-return.lua.
		e.SetCallLog(false)
		Group.Install(e)
		local unitClass = e.UnitClass
		e.UnitClass = function(unit) if unit == "player" then return player[1], player[2], player[3] end return unitClass(unit) end
		local forms, pet = player.forms or {}, player.pet
		e.GetNumShapeshiftForms = function() return #forms end
		e.GetShapeshiftFormInfo = function(i) if forms[i] then return forms[i][2], i == 1, true, forms[i][1] end end
		e.GetPetActionInfo = function(i)
			local spell = pet and pet[i - 3]
			if spell then return "Pet " .. spell[1], spell[2], false, false, true, true, spell[1] end
		end
		local spec = player.spec
		if spec then
			e.C_SpecializationInfo = {
				GetSpecialization = function() return spec[1] end,
				GetSpecializationInfo = function(index) if index == spec[1] then return spec[2], spec[3], "", spec[4], spec[5] end end,
			}
		end
		e.UnitReaction = function() return 5 end
		e._units = e._units or {}
		e._units.focus = { name = "Focus", class = "WARRIOR", reaction = 2, hostile = true, exists = true, health = 3000, maxHealth = 4000, power = 60, maxPower = 100, level = 60 }
		Group.SetRoster(e, "raid", Roster(members), { name = "Tester", class = player[2], role = role, health = 3000, maxHealth = 4000, power = 60, maxPower = 100, level = 60 }, true)
	end, function(_, K)
		K.VERSION = "raid-card-test"
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "frames", layout
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	K.Options.Write("ActionBars", "bar1.rows", 2)
	K.Options.Write("ActionBars", "bar2.rows", 2)
	env.RunTimers()
	Settle(env)
	return env, K
end

-- SetRole(env, role): the raid leader assigns the player another role. Only the role event fires, so the HUD must follow
-- it without a roster event settling what the role event missed.
function Raid.SetRole(env, role)
	env._roster.player.role = role
	env.FireEvent("PLAYER_ROLES_ASSIGNED")
	env.RunStateDrivers()
	env.UpdateHeaders()
	env.RunTimers()
end

-- SetMembers(env, members): players join or leave until the raid holds members.
function Raid.SetMembers(env, members)
	Group.SetRoster(env, "raid", Roster(members), env._roster.player, true)
	Settle(env)
end

-- Tile(env) -> width, height: the first raid member's tile as GroupFrames draws it, in the tile's own units.
function Raid.Tile(env)
	local button = env._addons.KstyleUI_GroupFrames.Headers.raid[1]._attributes.child1
	return button:GetWidth(), button:GetHeight()
end

-- Check(env, K, label, fit): the raid card shows every member, the fit's raid card is the drawn card's size to the pixel, and
-- the focus frame and each debuff it shows stand clear of the card. Given fit = { width, height } in pixels, the fit's card
-- must be that size and the drawn card no larger, for parts on exactly half a pixel, which the fit counts up and the
-- drawing may round either way. Returns the HUD size.
function Raid.Check(env, K, label, fit)
	local root = env.KstyleUI_Root
	local width, height = env.GetPhysicalScreenSize()
	local groups = env._addons.KstyleUI_GroupFrames.Headers
	local members = 0
	for unit in pairs(env._roster.units) do
		if unit:match("^raid%d+$") then members = members + 1 end
	end
	local shown = 0
	for _, header in ipairs(groups.raid) do
		shown = shown + #Group.Shown(header)
	end
	assert(shown == members, label .. ": the raid card must show all " .. members .. " members, showed " .. shown)

	local function Box(frame)
		local s = frame:GetEffectiveScale() / root:GetEffectiveScale()
		local left, bottom = frame:GetLeft() * s, frame:GetBottom() * s
		return { left, bottom, frame:GetRight() * s, frame:GetTop() * s }
	end
	local card = groups.cards.raid.frame
	local focus = K.Layout.Element("unitframes.focus").frame
	assert(card:IsVisible() and focus:IsVisible(), label .. ": the raid card and the focus frame must both show")
	local c = Box(card)

	local Layouts, size = K.Setup.Layouts, K.Scale.AppliedUserScale()
	local preset = K.Layout.Setting("preset")
	local enabled = {}
	for key, on in pairs(Layouts.Enabled(preset, K.Store.Profile())) do enabled[key] = on end
	enabled["consumables.bar"] = false
	local positions = Layouts.Positions(preset, "frames", K.Scale.AspectClass(width, height))
	if Layouts.DataBarHeight("frames") then positions["databars.strip"] = Layouts.DataBarPosition("frames") end
	local state = Layouts.PrepareFits(preset, width, height, enabled, positions, nil, "frames")
	assert(Layouts.Fits(preset, width, height, size, enabled, positions, state, "frames"), label .. ": the HUD must fit at the size it took, " .. size .. "; a size kept from before the change does not")
	local counted
	for _, rect in ipairs(state.rects) do
		if rect.key == "groupframes.raid" then counted = rect end
	end
	assert(counted, label .. ": the fit must count the raid frames")
	local pixels = height / root:GetHeight()
	local drawnW, drawnH = (c[3] - c[1]) * pixels, (c[4] - c[2]) * pixels
	local fitW, fitH = counted[3] - counted[1], counted[4] - counted[2]
	if fit then
		assert(math.abs(fitW - fit[1]) < 0.01 and math.abs(fitH - fit[2]) < 0.01, string.format(
			"%s: the fit must count the raid card at %d by %d pixels, counted %.2f by %.2f at size %.6f", label, fit[1], fit[2], fitW, fitH, size))
		assert(drawnW < fitW + 0.01 and drawnH < fitH + 0.01, string.format(
			"%s: the raid card must draw no larger than the %.2f by %.2f pixels the fit counts, drew %.2f by %.2f at size %.6f", label, fitW, fitH, drawnW, drawnH, size))
	else
		assert(math.abs(fitW - drawnW) < 0.01 and math.abs(fitH - drawnH) < 0.01, string.format(
			"%s: the fit must count the raid card at the %.2f by %.2f pixels it draws, counted %.2f by %.2f at size %.6f", label, drawnW, drawnH, fitW, fitH, size))
	end

	local function Clear(name, r)
		local apart = c[3] <= r[1] + 0.5 or r[3] <= c[1] + 0.5 or c[4] <= r[2] + 0.5 or r[4] <= c[2] + 0.5
		assert(apart, string.format("%s: the %s (%.1f..%.1f by %.1f..%.1f) must stand clear of the raid card (%.1f..%.1f by %.1f..%.1f)",
			label, name, r[1], r[3], r[2], r[4], c[1], c[3], c[2], c[4]))
	end
	Clear("focus frame", Box(focus))
	local container = env._addons.KstyleUI_UnitFrames.Frames.Get("focus").views[1].auras.container
	local group = container._groups.debuffs
	local flow, layout = container._flow, group.layout
	local count = A.Assign(env, container, "debuffs", FOCUS_DEBUFFS)
	local w, h, gap, line = layout.elementWidth, layout.elementHeight, layout.elementSpacing, layout.lineSpacing
	local columns = math.max(1, math.floor((flow.lineSize + gap + 0.01) / (w + gap)))
	for i, button in ipairs(group.active) do
		local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
		button:ClearAllPoints()
		button:SetSize(w, h)
		button:SetPoint(flow.anchor, container, flow.anchor, flow.horizontal * col * (w + gap), flow.vertical * row * (h + line))
		button._aura.icon:SetTexture(env.Secret(135813))
	end
	local rows = math.ceil(count / columns)
	container:SetSize(math.min(count, columns) * (w + gap) - gap, rows * h + (rows - 1) * line)
	local seen = 0
	for i, button in ipairs(group.active) do
		if button:IsVisible() then
			seen = seen + 1
			Clear("focus debuff " .. i, Box(button))
		end
	end
	assert(count == FOCUS_DEBUFFS and seen == FOCUS_DEBUFFS, label .. ": the focus must show its row of " .. FOCUS_DEBUFFS .. " debuffs, held " .. count .. " and showed " .. seen)
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	A.Assign(env, container, "debuffs", 0)
	return size
end

return Raid
