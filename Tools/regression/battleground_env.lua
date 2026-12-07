-- battleground_env.lua: the suite environment with Blizzard's battleground column, for the tests of where the meter
-- cards stand while the flag-carrier and capture frames show.
--
--   local Battleground = dofile("Tools/regression/battleground_env.lua")
--   local env, K, edit = Battleground.Boot("Birg", "medallions", 1920, 1080, 768 / 1080)
--   Battleground.Enter(env)                 -- a loading screen into a battleground (IsInInstance says "pvp")
--   local left, bottom, right, top = Battleground.Column(env, K)   -- the column in HUD root units
--   Battleground.Leave(env)
--
-- The column is RightManagedFrameContainer at Gethe/wow-ui-source 9dc84f0 (build 1.60.1.70862): EditModeUtil
-- GetRightContainerAnchor sets it TOPRIGHT of UIParent at x = -(right action bar width) - 5, y =
-- RIGHT_CONTAINER_OFFSET_Y = -260 (Shared/EditModeUtil.lua:77-80, Mainline/EditModePresetLayouts.lua:4); KstyleUI's
-- action bars hide Blizzard's right bars, so the width is 0. Its children stack top down 10 apart (Mainline
-- ManagedFrameSystem.xml:3-7): the below-minimap capture bar (UIWidgetTemplateCaptureBar, 196 x 26), then
-- ArenaEnemyFramesContainer (fixedWidth 245, Deprecated_ArenaUI.xml:360-363), whose match frames are 32 high and whose
-- pet frames are 31 high with a top padding of -15 (Deprecated_ArenaUI.xml:67-72, :153), 10 apart. The column's worst
-- case is a capture bar and two carriers with their pets: 26 + 10 + 32 + 10 + 16 + 10 + 32 + 10 + 16 = 162.
-- ArenaEnemyFramesContainer shows only while IsInInstance's type is "pvp" (Deprecated_ArenaUI.lua:39, :228).
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local MetersEnv = dofile("Tools/regression/meters_env.lua")

local Battleground = {}

Battleground.RIGHT, Battleground.TOP = -5, -260
Battleground.WIDTH = 245
Battleground.HEIGHT = 26 + 10 + 32 + 10 + 16 + 10 + 32 + 10 + 16
Battleground.METERS = { "meters.damage", "meters.threat", "meters.damage2" }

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
end

-- GameScale(e, width, height, scale): UIParent as the game sizes it at that UI scale.
function Battleground.GameScale(e, width, height, scale)
	e.UIParent._scale = scale
	e.UIParent._width, e.UIParent._height = 768 * width / height / scale, 768 / scale
end

-- Boot(layout, style, width, height, scale, saved) -> env, K, edit: the suite booted at that screen and game UI scale,
-- with the layout applied through Setup as a player picks it (a nil layout applies nothing). "Light" picks the
-- Light card over whatever places the profile already holds, keeping the Meters module.
function Battleground.Boot(layout, style, width, height, scale, saved)
	local edit = { saved = {}, active = 1 }
	local env, K = Suite.New(saved, width, height, function(e)
		Battleground.Install(e, edit, width, height)
		Battleground.GameScale(e, width, height, scale)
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

-- Screen(env, K, width, height, scale, size, spread): a display change, a game UI scale and an Interface size ("auto"
-- or a number), with the ultrawide arrangement. Each setting is written and each event fired only when it changes, as
-- the game fires them, since every one re-lays the whole HUD.
function Battleground.Screen(env, K, width, height, scale, size, spread)
	local arrangement = spread and "spread" or "centred"
	if K.Options.Read("Layout", "arrangement") ~= arrangement then K.Options.Write("Layout", "arrangement", arrangement) end
	if K.Options.Read("Appearance", "uiScaleAuto") ~= (size == "auto") then K.Options.Write("Appearance", "uiScaleAuto", size == "auto") end
	if size ~= "auto" and K.Options.Read("Appearance", "uiScale") ~= size then K.Options.Write("Appearance", "uiScale", size) end
	local resized = env._physical[1] ~= width or env._physical[2] ~= height
	local rescaled = env.UIParent._scale ~= scale or resized
	env._physical = { width, height }
	Battleground.GameScale(env, width, height, scale)
	if resized then env.FireEvent("DISPLAY_SIZE_CHANGED") end
	if rescaled then env.FireEvent("UI_SCALE_CHANGED") end
	env.RunTimers()
end

local function Travel(env, instance)
	env._instance = instance
	env.FireEvent("PLAYER_ENTERING_WORLD", false, true)
	env.RunTimers()
	assert(#env._errors == 0, "the loading screen raised: " .. tostring(env._errors[1]))
end

function Battleground.Enter(env) Travel(env, "pvp") end
function Battleground.Leave(env) Travel(env, "none") end

-- Column(env, K) -> left, bottom, right, top: the worst-case column in HUD root units, from the pinned geometry
-- above and UIParent's size, not from the addon.
function Battleground.Column(env, K)
	local root = K.Scale.Root()
	local k = root:GetEffectiveScale() / env.UIParent:GetEffectiveScale()
	local uiWidth, uiHeight = env.UIParent:GetWidth(), env.UIParent:GetHeight()
	local rootLeft, rootBottom = (root:GetLeft() or 0) * k, (root:GetBottom() or 0) * k
	local right, top = uiWidth + Battleground.RIGHT - rootLeft, uiHeight + Battleground.TOP - rootBottom
	return (right - Battleground.WIDTH) / k, (top - Battleground.HEIGHT) / k, right / k, top / k
end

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
