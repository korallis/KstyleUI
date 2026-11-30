-- test-hud-bar-shapes-raid.lua: under Frames with bars 1 and 2 in two rows, the focus frame and its debuff room stand clear of a full 21 to 25-player raid card at 2560x1440, 2560x1600 and 3456x2234, a Healer in the healer role included, whose raid card is wider.
local Suite = dofile("Tools/regression/suite_env.lua")
local Group = dofile("Tools/regression/group_env.lua")

-- The fit counted the raid frames at 401 units, but a raid of 21 to 25 draws its card about 505 tall, so with bars 1 and 2 in two
-- rows the focus frame stood 11 units inside that card at 2560x1600 and, in the healer role, 18 at 2560x1440 and 41 at 3456x2234.
-- A raid of 21 shows the fifth group, so its card is as tall as a raid of 25's.
local PLAYERS = {
	DPS = { "Warlock", "WARLOCK", 9, role = "DAMAGER", pet = { { 3110, 135809 }, { 6307, 136168 }, { 2947, 135806 }, { 4511, 136164 } } },
	Healer = { "Druid", "DRUID", 11, role = "HEALER", forms = { { 5487, 132276 }, { 1066, 132112 }, { 768, 132115 }, { 783, 132144 } } },
}
local RAIDS = {
	{ 2560, 1440, "Healer", 21 },
	{ 2560, 1600, "DPS", 25 },
	{ 3456, 2234, "Healer", 25 },
}

local checked = 0
for _, case in ipairs(RAIDS) do
	local width, height, layout, members = case[1], case[2], case[3], case[4]
	local player = PLAYERS[layout]
	local env, K = Suite.New(nil, width, height, function(e)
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
		e.UnitReaction = function() return 5 end
		e._units = e._units or {}
		e._units.focus = { name = "Focus", class = "WARRIOR", reaction = 2, hostile = true, exists = true, health = 3000, maxHealth = 4000, power = 60, maxPower = 100, level = 60 }
		Group.SetRoster(e, "raid", Group.Members(members, function(i, m) m.name = "M" .. i end),
			{ name = "Tester", class = player[2], role = player.role, health = 3000, maxHealth = 4000, power = 60, maxPower = 100, level = 60 }, true)
	end, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "frames", layout
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	K.Options.Write("ActionBars", "bar1.rows", 2)
	K.Options.Write("ActionBars", "bar2.rows", 2)
	env.RunTimers()
	env.FireEvent("GROUP_ROSTER_UPDATE")
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunStateDrivers()
	env.UpdateHeaders()
	env.RunTimers()
	local label = "Frames, " .. layout .. " (" .. player.role:lower() .. " role), bars 1 and 2 in two rows at " .. width .. "x" .. height .. " in a raid of " .. members
	local groups, root = env._addons.KstyleUI_GroupFrames.Headers, env.KstyleUI_Root
	local shown = 0
	for _, header in ipairs(groups.raid) do
		shown = shown + #Group.Shown(header)
	end
	assert(shown == members, label .. ": the raid card must show all " .. members .. " members, showed " .. shown)
	local function Box(frame)
		local s = frame:GetEffectiveScale() / root:GetEffectiveScale()
		local left, bottom = frame:GetLeft() * s, frame:GetBottom() * s
		return left, bottom, frame:GetRight() * s - left, frame:GetTop() * s - bottom
	end
	local card, focus = groups.cards.raid.frame, K.Layout.Element("unitframes.focus").frame
	assert(card:IsVisible() and focus:IsVisible(), label .. ": the raid card and the focus frame must both show")
	local cx, cy, cw, ch = Box(card)
	local fx, fy, fw = Box(focus)
	local _, reserve = K.Setup.Layouts.Footprint(layout, "unitframes.focus")
	local apart = cx + cw <= fx + 0.5 or fx + fw <= cx + 0.5 or cy + ch <= fy + 0.5 or fy + reserve <= cy + 0.5
	assert(apart, label .. ": the focus frame and its debuff room must stand clear of the raid card, they reach " .. (fy + reserve)
		.. " and " .. fx .. " where the card's foot is at " .. cy .. " and its right edge at " .. (cx + cw))
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	checked = checked + 1
end
print("hud bar shapes raid ok: the focus frame stands clear of the raid card in " .. checked .. " raids with two-row bars")
