-- battleground_env.lua: the suite environment with Blizzard's battleground column, its flag carriers and the secure
-- re-anchor that places it, for the tests of where the column stands and how it looks.
--
--   local Battleground = dofile("Tools/regression/battleground_env.lua")
--   local env, K, edit = Battleground.Boot("Birg", "medallions", 1920, 1080, 768 / 1080)
--   Battleground.Enter(env)                 -- a loading screen into a battleground (IsInInstance says "pvp")
--   Battleground.Flag(env, 1, true)         -- a flag taken: carrier 1 shows and Blizzard re-anchors the column
--   local left, bottom, right, top = Battleground.Place(env, K)    -- what the column covers, in HUD root units
--
-- The column is RightManagedFrameContainer at Gethe/wow-ui-source 9dc84f0 (build 1.60.1.70862): EditModeUtil
-- GetRightContainerAnchor sets it TOPRIGHT of UIParent at x = -(right action bar width) - 5, y =
-- RIGHT_CONTAINER_OFFSET_Y = -260 (Shared/EditModeUtil.lua:77-80, Mainline/EditModePresetLayouts.lua:4); KstyleUI's
-- action bars hide Blizzard's right bars, so the width is 0. Its children stack top down 10 apart (Mainline
-- ManagedFrameSystem.xml:3-7): the below-minimap capture bar (UIWidgetTemplateCaptureBar, 196 x 26), then
-- ArenaEnemyFramesContainer (fixedWidth 245, Deprecated_ArenaUI.xml:360-363), whose match frames are 32 high and whose
-- pet frames are 31 high with a top padding of -15 (Deprecated_ArenaUI.xml:67-72, :153), 10 apart. The column's worst
-- case is a capture bar and two carriers with their pets: 26 + 10 + 32 + 10 + 16 + 10 + 32 + 10 + 16 = 162. Sideways a
-- carrier reaches past the column both ways: its faction icon 18 past the right edge, its cast bar's icon 255 left of
-- it (see Carriers below). ArenaEnemyFramesContainer shows only while IsInInstance's type is "pvp"
-- (Deprecated_ArenaUI.lua:39, :228).
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local MetersEnv = dofile("Tools/regression/meters_env.lua")

local Battleground = {}

-- Blizzard's place for the column (EditModeUtil.lua:77-80) with none of Blizzard's right action bars showing: each one
-- that shows in its default place moves the column left by its width (:39-68).
Battleground.RIGHT, Battleground.TOP = -5, -260
Battleground.WIDTH = 245
Battleground.HEIGHT = 26 + 10 + 32 + 10 + 16 + 10 + 32 + 10 + 16

-- Install(e, edit, width, height): the Edit Mode fake, Forever's damage meter API (so Meters runs KstyleUI's own
-- window, as on the client), IsInInstance, a physical screen size the test can change, and the column.
function Battleground.Install(e, edit, width, height)
	EditModeFake.Install(e, edit)
	e.Enum = e.Enum or {}
	e.Enum.DamageMeterType, e.Enum.DamageMeterSessionType = MetersEnv.METER, MetersEnv.SESSION
	e._sessions, e._available = {}, {}
	e.C_DamageMeter = {
		IsDamageMeterAvailable = function() return true, "" end,
		GetCombatSessionFromType = function() return nil end,
		GetCombatSessionFromID = function(id) return e._sessions[id] end,
		GetAvailableCombatSessions = function() return e._available end,
		GetCombatSessionSourceFromType = function() return nil end,
		GetCombatSessionSourceFromID = function() return nil end,
	}
	e._instance = "none"
	e.IsInInstance = function()
		return e._instance ~= "none", e._instance
	end
	e._physical = { width, height }
	e.GetPhysicalScreenSize = function() return e._physical[1], e._physical[2] end
	local column = e.CreateFrame("Frame", "RightManagedFrameContainer", e.UIParent)
	column:SetPoint("TOPRIGHT", e.UIParent, "TOPRIGHT", Battleground.RIGHT, Battleground.TOP)
	column:SetSize(Battleground.WIDTH, Battleground.HEIGHT)
	Battleground.Carriers(e, column)
end

-- The flag carriers as Blizzard_Deprecated_ArenaUI builds them at the pinned commit (Deprecated_ArenaUI.xml:152-312,
-- :67-150): five ArenaEnemyMatchFrame<i> buttons (SecureUnitButtonTemplate, frameStrata LOW, 112 x 32, hidden) in
-- ArenaEnemyMatchFramesContainer (TOPRIGHT x = -10 in ArenaEnemyFramesContainer, :408-410), each with its frame art
-- ($parentTexture, 102 x 32), $parentBackground (72 x 17, black at half), $parentSpecBorder, $parentClassPortrait,
-- $parentName in GameFontNormalSmall, a green health and a blue mana bar (70 x 8) in UI-StatusBar, the faction icon a
-- battleground shows ($parentPVPIcon, 40 x 40, LEFT at the frame's RIGHT -12, -10, :248-250; Deprecated_ArenaUI.lua:
-- 226-233) and a cast bar ($parentCastingBar, 80 x 14, RIGHT at the frame's LEFT -32, -3 from the match container's
-- OnLoad, lua:64; its Icon 16 x 16, RIGHT at the bar's LEFT -5, xml:37-42), and a pet button ($parentPetFrame, 77 x 31) with its own art, hidden name
-- and bars (42 x 4), which its OnLoad moves into the match container (lua:376-385). The container stacks what shows top
-- down 10 apart, each frame TOPLEFT, a pet 10 in and 15 up (LayoutFrame.lua:277-366), which drops the RIGHT anchor
-- UpdatePlayer sets first (lua:234, :237) before its Layout run (:242). Region names are globals, as the client makes them; env._artAlpha keeps each
-- art region's alpha as built.
Battleground.CARRIERS = 5
Battleground.BAR = "Interface\\TargetingFrame\\UI-StatusBar"
Battleground.FONT = { "Fonts\\FRIZQT__.TTF", 10, "" }

local CARRIER = {
	size = { 112, 32 }, art = "Interface\\ArenaEnemyFrame\\UI-ArenaTargetingFrame", artSize = { 102, 32 }, artAt = { "TOPLEFT", 0, -2 },
	coords = { 0, 0.796, 0, 0.5 }, name = { "BOTTOMLEFT", 3, 24 }, bar = { 70, 8 }, health = { "TOPLEFT", 2, -12 }, mana = { "TOPLEFT", 2, -20 },
}
local PET = {
	size = { 77, 31 }, art = "Interface\\TargetingFrame\\UI-PartyFrame", artSize = { 77, 39 }, artAt = { "TOPLEFT", 0, 9 },
	coords = { 1, 0, 1, 0 }, name = { "BOTTOMRIGHT", -25, 21 }, bar = { 42, 4 }, health = { "TOPRIGHT", -28, -14 }, mana = { "TOPRIGHT", -28, -20 },
}

local ROW_GAP, PET_LEFT, PET_TOP, MATCH_RIGHT = 10, 10, -15, -10
local FACTIONS = { "Horde", "Alliance" }

local function Named(e, region, name)
	e[name] = region
	return region
end

local function Unit(e, name, parent, shape)
	local unit = e.CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
	unit:SetFrameStrata("LOW")
	unit:SetSize(shape.size[1], shape.size[2])
	unit:Hide()
	local art = Named(e, unit:CreateTexture(name .. "Texture", "BORDER"), name .. "Texture")
	art:SetTexture(shape.art)
	art:SetTexCoord(shape.coords[1], shape.coords[2], shape.coords[3], shape.coords[4])
	art:SetSize(shape.artSize[1], shape.artSize[2])
	art:SetPoint(shape.artAt[1], unit, shape.artAt[1], shape.artAt[2], shape.artAt[3])
	e._artAlpha[name .. "Texture"] = art:GetAlpha()
	local text = Named(e, unit:CreateFontString(name .. "Name", "ARTWORK"), name .. "Name")
	text:SetFontObject(e.GameFontNormalSmall)
	text:SetPoint(shape.name[1], unit, shape.name[1], shape.name[2], shape.name[3])
	for _, bar in ipairs({ { "HealthBar", shape.health, 0, 1, 0 }, { "ManaBar", shape.mana, 0, 0, 1 } }) do
		local status = e.CreateFrame("StatusBar", name .. bar[1], unit)
		status:SetStatusBarTexture(Battleground.BAR)
		status:SetStatusBarColor(bar[3], bar[4], bar[5])
		status:SetSize(shape.bar[1], shape.bar[2])
		status:SetPoint(bar[2][1], unit, bar[2][1], bar[2][2], bar[2][3])
		status:SetMinMaxValues(0, 1)
		status:SetValue(1)
	end
	return unit
end

function Battleground.Carriers(e, column)
	e.MAX_ARENA_ENEMIES = Battleground.CARRIERS
	e._artAlpha = {}
	if not e.GameFontNormalSmall then
		e.CreateFont("GameFontNormalSmall"):SetFont(Battleground.FONT[1], Battleground.FONT[2], Battleground.FONT[3])
	end
	local frames = e.CreateFrame("Frame", "ArenaEnemyFramesContainer", column)
	frames:SetPoint("TOPRIGHT", column, "TOPRIGHT", 0, -36)
	frames:SetSize(Battleground.WIDTH, 126)
	local match = e.CreateFrame("Frame", "ArenaEnemyMatchFramesContainer", frames)
	match:SetPoint("TOPRIGHT", frames, "TOPRIGHT", MATCH_RIGHT, 0)
	match:SetSize(CARRIER.size[1], 126)
	for i = 1, Battleground.CARRIERS do
		local name = "ArenaEnemyMatchFrame" .. i
		local carrier = Unit(e, name, match, CARRIER)
		carrier.unit = "arena" .. i
		local background = Named(e, carrier:CreateTexture(name .. "Background", "BACKGROUND"), name .. "Background")
		background:SetColorTexture(0, 0, 0, 0.5)
		background:SetSize(72, 17)
		background:SetPoint("TOPLEFT", carrier, "TOPLEFT", 2, -10)
		e._artAlpha[name .. "Background"] = background:GetAlpha()
		for _, piece in ipairs({ "SpecBorder", "ClassPortrait" }) do
			Named(e, carrier:CreateTexture(name .. piece, "BACKGROUND"), name .. piece):Hide()
		end
		local flag = Named(e, carrier:CreateTexture(name .. "PVPIcon", "OVERLAY"), name .. "PVPIcon")
		flag:SetSize(40, 40)
		flag:SetPoint("LEFT", carrier, "RIGHT", -12, -10)
		flag:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. FACTIONS[(i - 1) % 2 + 1])
		local cast = Named(e, e.CreateFrame("StatusBar", name .. "CastingBar", carrier), name .. "CastingBar")
		cast:SetSize(80, 14)
		cast:SetPoint("RIGHT", carrier, "LEFT", -32, -3)
		cast:Hide()
		cast.Icon = cast:CreateTexture(nil, "ARTWORK")
		cast.Icon:SetSize(16, 16)
		cast.Icon:SetPoint("RIGHT", cast, "LEFT", -5, 0)
		local pet = Unit(e, name .. "PetFrame", match, PET)
		pet.unit = "arenapet" .. i
		e[name .. "PetFrameName"]:Hide()
	end
	-- ManageFramePositions as the forbidden delegate runs it (UIParentPanelManager.lua:822-839): secure code that
	-- clears the column's points and anchors it again from EditModeUtil:GetRightContainerAnchor, in or out of combat.
	e.ManageFramePositions = function()
		local was = e._secure
		e._secure = true
		column:ClearAllPoints()
		column:SetPoint("TOPRIGHT", e.UIParent, "TOPRIGHT", Battleground.RIGHT, Battleground.TOP)
		e._secure = was
	end
end

-- Stack(e): ArenaEnemyMatchFramesContainer's layout of what shows, as described above.
local function Stack(e)
	local match, top = e.ArenaEnemyMatchFramesContainer, 0
	for i = 1, Battleground.CARRIERS do
		local name = "ArenaEnemyMatchFrame" .. i
		for _, row in ipairs({ { e[name], 0, 0 }, { e[name .. "PetFrame"], PET_LEFT, PET_TOP } }) do
			local frame = row[1]
			if frame:IsShown() then
				top = top + row[3]
				frame:ClearAllPoints()
				frame:SetPoint("TOPLEFT", match, "TOPLEFT", row[2], -top)
				top = top + frame:GetHeight() + ROW_GAP
			end
		end
	end
end

-- Flag(env, i, shown, pet): a carrier (and, unless pet is false, its pet) shows or hides as ARENA_OPPONENT_UPDATE makes
-- Blizzard's own code do it: its faction icon with it, then ArenaEnemyFramesContainer:Update lays the frames out and
-- runs ManageFramePositions (Deprecated_ArenaUI.lua:28-31, :204-242, :259-287).
function Battleground.Flag(e, i, shown, pet)
	local name = "ArenaEnemyMatchFrame" .. i
	local was = e._secure
	e._secure = true
	e[name]:SetShown(shown)
	e[name .. "PVPIcon"]:SetShown(shown)
	e[name .. "PetFrame"]:SetShown(shown and pet ~= false)
	Stack(e)
	e._secure = was
	e.ManageFramePositions()
end

-- Update(env, i, grey): what UnitFrame_Update does to a carrier's bars when Blizzard updates it (Blizzard_UnitFrame/Mainline/
-- UnitFrame.lua): the health bar back to its stock green (:836), and the mana bar back to UI-StatusBar (:425) in
-- PowerBarColor's mana blue; grey is the colour for a unit it cannot see (:828).
function Battleground.Update(e, i, grey)
	local was = e._secure
	e._secure = true
	local name = "ArenaEnemyMatchFrame" .. i
	if grey then
		e[name .. "HealthBar"]:SetStatusBarColor(0.5, 0.5, 0.5)
	else
		e[name .. "HealthBar"]:SetStatusBarColor(0, 1, 0)
	end
	e[name .. "ManaBar"]:SetStatusBarTexture(Battleground.BAR)
	e[name .. "ManaBar"]:SetStatusBarColor(0, 0, 1)
	e._secure = was
end

-- Place(env, K) -> left, bottom, right, top: what the column covers now, in HUD root units, read from the frames: the
-- column, and every shown carrier's faction icon and cast bar icon, shown or not, since a cast can show it any time.
function Battleground.Place(e, K)
	local root, column = K.Scale.Root(), e.RightManagedFrameContainer
	local k = root:GetEffectiveScale() / e.UIParent:GetEffectiveScale()
	local rootLeft, rootBottom = (root:GetLeft() or 0) * k, (root:GetBottom() or 0) * k
	local left, bottom = column:GetLeft(), column:GetBottom()
	local right, top = column:GetRight(), column:GetTop()
	for i = 1, Battleground.CARRIERS do
		local name = "ArenaEnemyMatchFrame" .. i
		if e[name]:IsShown() then
			right = math.max(right, e[name .. "PVPIcon"]:GetRight())
			left = math.min(left, e[name .. "CastingBar"].Icon:GetLeft())
		end
	end
	return (left - rootLeft) / k, (bottom - rootBottom) / k, (right - rootLeft) / k, (top - rootBottom) / k
end

-- GameScale(e, width, height, scale): UIParent as the game sizes it at that UI scale.
function Battleground.GameScale(e, width, height, scale)
	e.UIParent._scale = scale
	e.UIParent._width, e.UIParent._height = 768 * width / height / scale, 768 / scale
end

-- Boot(layout, style, width, height, scale, saved, setup) -> env, K, edit: the suite booted at that screen and game UI
-- scale, with the layout applied through Setup as a player picks it (a nil layout applies nothing); setup(e), when
-- given, runs before the addons load. "Light" picks the Light card over whatever places the profile already holds,
-- keeping the Meters module.
function Battleground.Boot(layout, style, width, height, scale, saved, setup)
	local edit = { saved = {}, active = 1 }
	local env, K = Suite.New(saved, width, height, function(e)
		Battleground.Install(e, edit, width, height)
		Battleground.GameScale(e, width, height, scale)
		if setup then setup(e) end
	end)
	env.RunTimers()
	if layout then Battleground.Apply(env, K, layout, style) end
	return env, K, edit
end

function Battleground.Apply(env, K, layout, style)
	local choice
	if layout == "Light" then
		K.Setup.PickLight(true)
		choice = K.Setup.Choice()
		choice.modules.Meters = true
	else
		choice = K.Setup.NewChoice()
		choice.layout = layout
	end
	choice.hudStyle = style
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
	assert(#env._errors == 0, "applying " .. layout .. " raised: " .. tostring(env._errors[1]))
end

-- Screen(env, K, width, height, scale, size, spread): a game UI scale, then a display change, an Interface size ("auto"
-- or a number) and the ultrawide arrangement, each a setting the player changes on its own. Each is written and each
-- event fired only when it changes, as the game fires them, since every one re-lays the whole HUD.
function Battleground.Screen(env, K, width, height, scale, size, spread)
	local arrangement = spread and "spread" or "centred"
	if K.Options.Read("Layout", "arrangement") ~= arrangement then K.Options.Write("Layout", "arrangement", arrangement) end
	if K.Options.Read("Appearance", "uiScaleAuto") ~= (size == "auto") then K.Options.Write("Appearance", "uiScaleAuto", size == "auto") end
	if size ~= "auto" and K.Options.Read("Appearance", "uiScale") ~= size then K.Options.Write("Appearance", "uiScale", size) end
	if env.UIParent._scale ~= scale then
		Battleground.GameScale(env, env._physical[1], env._physical[2], scale)
		env.FireEvent("UI_SCALE_CHANGED")
		env.RunTimers()
	end
	if env._physical[1] ~= width or env._physical[2] ~= height then
		env._physical = { width, height }
		Battleground.GameScale(env, width, height, scale)
		env.FireEvent("DISPLAY_SIZE_CHANGED")
		env.FireEvent("UI_SCALE_CHANGED")
	end
	env.RunTimers()
end

local function Travel(env, instance)
	env._instance = instance
	env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	env.RunTimers()
	assert(#env._errors == 0, "the loading screen raised: " .. tostring(env._errors[1]))
end

function Battleground.Enter(env) Travel(env, "pvp") end

-- Rect(K, key) -> left, bottom, right, top of an element in root units, or nil when it is not registered.
function Battleground.Rect(K, key)
	local left, bottom, width, height = K.Layout.Rect(key)
	if not left then return nil end
	return left, bottom, left + width, bottom + height
end

-- Meets(a, b): two { left, bottom, right, top } rects share area.
function Battleground.Meets(a, b)
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end

return Battleground
