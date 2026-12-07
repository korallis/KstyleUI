-- test-minimap-battleground.lua: in the Birg layout Blizzard's battleground column (capture bars, flag carriers) stands left of the map, below the durability doll, in Birg's faces, bars and backing; Blizzard's re-anchor in combat wins until combat ends; every other layout keeps Blizzard's place and look.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local SCREENS = { { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 5120, 1440, true } }
local ROLES = { "DAMAGER", "TANK", "HEALER" }
local DOLL_W, DOLL_H = 60, 75
local EPS = 0.01
-- The doll stands where Edit Mode puts it from the offsets it stored, which it rounds: half a unit covers that.
local ROUNDED = 0.5
-- Birg's boss frames stand left of the map too; they show only while boss units exist, which no battleground has.
local SHARED = { ["unitframes.boss"] = true }

local function NoErrors(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " raised: " .. tostring(env._errors[1]))
end

local function Show(r)
	return ("%.1f,%.1f,%.1f,%.1f"):format(r[1], r[2], r[3], r[4])
end

local function Factor(env, K)
	return K.Scale.Root():GetEffectiveScale() / env.UIParent:GetEffectiveScale()
end

local function Column(env, K)
	return { Battleground.Place(env, K) }
end

local function Map(K)
	return { Battleground.Rect(K, "minimap.main") }
end

-- The doll where the Edit Mode layout KstyleUI wrote for Birg sets it (its TOPRIGHT from UIParent's BOTTOMLEFT), at
-- Blizzard's 60 x 75 (DurabilityFrame.xml:4), in root units.
local function Doll(env, K)
	local layout = assert(EditModeFake.Named(env._edit, "KstyleUI Birg"), "no KstyleUI Birg Edit Mode layout")
	local anchor = assert(EditModeFake.Find(layout, env.Enum.EditModeSystem.DurabilityFrame), "the Birg layout places no doll").anchorInfo
	assert(anchor.point == "TOPRIGHT" and anchor.relativeTo == "UIParent" and anchor.relativePoint == "BOTTOMLEFT", "the doll's anchor changed")
	local root, k = K.Scale.Root(), Factor(env, K)
	local right, top = anchor.offsetX / k - (root:GetLeft() or 0), anchor.offsetY / k - (root:GetBottom() or 0)
	return { right - DOLL_W / k, top - DOLL_H / k, right, top }
end

local function AtBlizzard(env, what)
	local point, relativeTo, relativePoint, x, y = env.RightManagedFrameContainer:GetPoint(1)
	assert(env.RightManagedFrameContainer:GetNumPoints() == 1 and point == "TOPRIGHT" and relativeTo == env.UIParent and relativePoint == "TOPRIGHT"
		and x == Battleground.RIGHT and y == Battleground.TOP, what .. ": the column is not at Blizzard's place: " .. tostring(point) .. " " .. tostring(x) .. "," .. tostring(y))
end

-- Everything the column must clear: every live Birg card but the shared ones, the map's buttons, and the doll.
local function Obstacles(env, K)
	local out, Layouts = {}, K.Setup.Layouts
	for _, element in ipairs(Layouts.ELEMENTS) do
		local key = element.key
		if not SHARED[key] and K.Layout.Live(key) and Layouts.Shown("Birg", key) ~= false then
			local l, b, r, t = Battleground.Rect(K, key)
			if l then out[#out + 1] = { key = key, rect = { l, b, r, t } } end
		end
	end
	local root, k = K.Scale.Root(), Factor(env, K)
	local map = env._addons.KstyleUI_Minimap.Map
	for name, button in pairs(map.column and map.column.buttons or {}) do
		if button:IsShown() and button:GetLeft() then
			local s = button:GetEffectiveScale() / root:GetEffectiveScale()
			local rl, rb = root:GetLeft() or 0, root:GetBottom() or 0
			out[#out + 1] = { key = "button " .. tostring(name), rect = { button:GetLeft() * s - rl, button:GetBottom() * s - rb, button:GetRight() * s - rl, button:GetTop() * s - rb } }
		end
	end
	out[#out + 1] = { key = "the durability doll", rect = Doll(env, K) }
	assert(k > 0)
	return out
end

local function LeftOfMap(env, K, what)
	local column, map, doll, gap = Column(env, K), Map(K), Doll(env, K), K.Setup.Layouts.GAP
	assert(math.abs(column[3] - (map[1] - gap)) < EPS, what .. ": the column's right edge is not one gap left of the map: " .. Show(column) .. " map " .. Show(map))
	assert(math.abs(column[4] - (doll[2] - gap)) < ROUNDED, what .. ": the column's top is not one gap below the doll: " .. Show(column) .. " doll " .. Show(doll))
	local rw, rh = K.Layout.RootSize()
	assert(column[1] >= 0 and column[2] >= 0 and column[3] <= rw and column[4] <= rh, what .. ": the column leaves the screen: " .. Show(column))
	for _, obstacle in ipairs(Obstacles(env, K)) do
		assert(not Battleground.Meets(column, obstacle.rect), what .. ": the column " .. Show(column) .. " meets " .. obstacle.key .. " " .. Show(obstacle.rect))
	end
	local shared = 0
	for key in pairs(SHARED) do
		local l, b, r, t = Battleground.Rect(K, key)
		if l and K.Layout.Live(key) and Battleground.Meets(column, { l, b, r, t }) then shared = shared + 1 end
	end
	return shared
end

-- Birg's look on each carrier and pet: Blizzard's frame art faded, the kit's flat bar, the thin-line label face
-- outlined, and a feathered backing of KstyleUI's own behind the frame.
local BLIZZARD_ART = { "Texture", "Background" }

local function Units(env)
	local out = {}
	for i = 1, Battleground.CARRIERS do
		out[#out + 1] = "ArenaEnemyMatchFrame" .. i
		out[#out + 1] = "ArenaEnemyMatchFrame" .. i .. "PetFrame"
	end
	return out
end

local function Backing(env, unit, blizzard)
	for _, kid in ipairs(unit._kids) do
		if not blizzard[kid] and kid._type == "Frame" then return kid end
	end
end

-- The flag carriers' classes, as UnitClass answers for the arena tokens; pets and empty slots answer nothing.
local CLASSES = { arena1 = "WARRIOR", arena2 = "MAGE", arena3 = "ROGUE" }

local function Colour(bar, want, what)
	local r, g, b = bar:GetStatusBarColor()
	assert(math.abs(r - want[1]) < EPS and math.abs(g - want[2]) < EPS and math.abs(b - want[3]) < EPS,
		what .. " is " .. ("%.2f,%.2f,%.2f"):format(r, g, b) .. ", not " .. ("%.2f,%.2f,%.2f"):format(want[1], want[2], want[3]))
end

local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }

local function Behind(backing, unit)
	local mine, theirs = STRATA[backing:GetFrameStrata()], STRATA[unit:GetFrameStrata()]
	return mine < theirs or mine == theirs and backing:GetFrameLevel() < unit:GetFrameLevel()
end

local function Styled(env, K, blizzard, what)
	local Tokens, Widgets = K.Tokens, K.Widgets
	for _, name in ipairs(Units(env)) do
		local unit = env[name]
		for _, piece in ipairs(BLIZZARD_ART) do
			local art = env[name .. piece]
			if art then assert(art:GetAlpha() == 0, what .. ": " .. name .. piece .. " still draws Blizzard's art") end
		end
		for _, bar in ipairs({ "HealthBar", "ManaBar" }) do
			assert(env[name .. bar]:GetStatusBarTexture():GetTexture() == (Tokens.Texture("barFlat")), what .. ": " .. name .. bar .. " keeps Blizzard's bar")
		end
		local class = CLASSES[unit.unit]
		local health = class and { K.Theme.ClassColor(class) } or { 0, 1, 0 }
		Colour(env[name .. "HealthBar"], health, what .. ": " .. name .. "'s health")
		Colour(env[name .. "ManaBar"], { Tokens.Color("hudMana") }, what .. ": " .. name .. "'s mana")
		local path, _, flags = env[name .. "Name"]:GetFont()
		assert(path == Widgets.LabelFace() and tostring(flags):find("OUTLINE"), what .. ": " .. name .. "Name is not in the thin-line face: " .. tostring(path) .. " " .. tostring(flags))
		local backing = Backing(env, unit, blizzard)
		assert(backing and backing:IsShown() and Behind(backing, unit), what .. ": " .. name .. " has no backing behind it")
	end
end

local function Plain(env, K, blizzard, what)
	for _, name in ipairs(Units(env)) do
		for _, piece in ipairs(BLIZZARD_ART) do
			local art = env[name .. piece]
			if art then assert(art:GetAlpha() == env._artAlpha[name .. piece], what .. ": " .. name .. piece .. " stays faded") end
		end
		for _, bar in ipairs({ "HealthBar", "ManaBar" }) do
			assert(env[name .. bar]:GetStatusBarTexture():GetTexture() == Battleground.BAR, what .. ": " .. name .. bar .. " keeps the kit's bar")
		end
		Colour(env[name .. "HealthBar"], { 0, 1, 0 }, what .. ": " .. name .. "'s health")
		Colour(env[name .. "ManaBar"], { 0, 0, 1 }, what .. ": " .. name .. "'s mana")
		local path, size, flags = env[name .. "Name"]:GetFont()
		assert(path == Battleground.FONT[1] and size == Battleground.FONT[2] and flags == Battleground.FONT[3], what .. ": " .. name .. "Name keeps the thin-line face")
		local backing = Backing(env, env[name], blizzard)
		assert(not (backing and backing:IsShown()), what .. ": " .. name .. " keeps its backing")
	end
end

-- Blizzard's frames: their scripts are Blizzard's own, and KstyleUI writes no field on them but the hooksecurefunc
-- wrapper on the bars' SetStatusBarColor. Rebase takes the fields again after the test's own instrumentation
-- (Birg.Protect wraps the protected methods) adds some.
local function Guard(env)
	local frames, fields, names = {}, {}, { "RightManagedFrameContainer", "ArenaEnemyFramesContainer", "ArenaEnemyMatchFramesContainer" }
	for _, name in ipairs(Units(env)) do
		names[#names + 1] = name
		for _, piece in ipairs({ "Texture", "Background", "SpecBorder", "ClassPortrait", "Name", "HealthBar", "ManaBar" }) do
			names[#names + 1] = name .. piece
		end
	end
	local function Rebase()
		for _, name in ipairs(names) do
			local object = env[name]
			if object then
				frames[object] = true
				local keys = {}
				for key in pairs(object) do
					if type(key) ~= "string" or key:sub(1, 1) ~= "_" then keys[key] = true end
				end
				fields[name] = keys
			end
		end
	end
	for _, name in ipairs(names) do
		local object = env[name]
		if object and object.SetScript then
			object.SetScript = function() error("SetScript on Blizzard's " .. name, 2) end
		end
	end
	Rebase()
	return frames, function(what)
		for name, keys in pairs(fields) do
			for key in pairs(env[name]) do
				local hooked = key == "SetStatusBarColor" and (name:sub(-9) == "HealthBar" or name:sub(-7) == "ManaBar")
				assert(keys[key] or hooked or type(key) == "string" and key:sub(1, 1) == "_", what .. ": KstyleUI wrote " .. tostring(key) .. " on Blizzard's " .. name)
			end
		end
	end, Rebase
end

local function Prime(env, K)
	for i = 1, 2 do Battleground.Flag(env, i, true) end
	env.RunTimers()
	NoErrors(env, K, "two flags taken")
end

-- Birg, a battleground with both flags taken -----------------------------------------------------------------
local env, K, edit = Battleground.Boot("Birg", "medallions", 1920, 1080, 768 / 1080, nil, function(e)
	local unitClass = e.UnitClass
	e.UnitClass = function(unit)
		local class = CLASSES[unit]
		if class then return class:sub(1, 1) .. class:sub(2):lower(), class end
		return unitClass(unit)
	end
end)
env._edit = edit
local blizzard, Untouched, Rebase = Guard(env)
Battleground.Enter(env)
local damageBefore = { Battleground.Rect(K, "meters.damage") }
Prime(env, K)
LeftOfMap(env, K, "Birg 1920x1080")
Styled(env, K, blizzard, "Birg")
assert(table.concat(damageBefore, ",") == table.concat({ Battleground.Rect(K, "meters.damage") }, ","), "the damage meter moved")
Untouched("Birg")

-- Blizzard's own updates put its bar and colours back; Birg's come back over them, and the grey of a carrier Blizzard
-- cannot see stays grey.
Battleground.Update(env, 1)
Styled(env, K, blizzard, "after Blizzard updates carrier 1")
Battleground.Update(env, 1, true)
Colour(env.ArenaEnemyMatchFrame1HealthBar, { 0.5, 0.5, 0.5 }, "an unseen carrier's health")
Battleground.Update(env, 1)

-- Draw on first show: the backing of a carrier first shown now draws every texture.
Battleground.Flag(env, 3, true)
env.RunTimers()
local function Valid(frame, what)
	for _, region in ipairs(frame._regions) do
		if region:IsShown() and region:IsVisible() then
			assert(region:IsRectValid(), what .. ": a backing texture has an invalid rect on first show")
		end
	end
	for _, kid in ipairs(frame._kids) do Valid(kid, what) end
end
Valid(Backing(env, env.ArenaEnemyMatchFrame3, blizzard), "carrier 3")
Battleground.Flag(env, 3, false)

-- Combat: Blizzard's secure re-anchor puts the column back under the map, KstyleUI makes no protected call (the bars'
-- colours come back over Blizzard's update all the same), and the column returns left of the map when combat ends.
local blocked = Birg.Protect(env)
Rebase()
env.SetCombat(true)
env.RightManagedFrameContainer:SetPoint("TOPRIGHT", env.UIParent, "TOPRIGHT", 0, 0)
assert(#blocked == 1, "positive control: Birg.Protect records an addon move of the column in combat")
for i = #blocked, 1, -1 do blocked[i] = nil end
Battleground.Flag(env, 2, false)
Battleground.Flag(env, 2, true)
env.RunTimers()
assert(#blocked == 0, "a protected call in combat: " .. tostring(blocked[1]))
AtBlizzard(env, "a flag taken in combat")
Battleground.Update(env, 1)
assert(#blocked == 0, "a protected call repainting a carrier's bars in combat: " .. tostring(blocked[1]))
Styled(env, K, blizzard, "Blizzard updates carrier 1 in combat")
env.SetCombat(false)
env.RunTimers()
assert(#blocked == 0, "a protected call at combat's end: " .. tostring(blocked[1]))
LeftOfMap(env, K, "after combat")
NoErrors(env, K, "combat")

-- Another layout: Blizzard's place and look come back, and stay through Blizzard's next re-anchor.
for _, layout in ipairs({ "DPS", "Tank", "Healer" }) do
	Battleground.Apply(env, K, layout, "medallions")
	AtBlizzard(env, layout)
	Plain(env, K, blizzard, layout)
	env.ManageFramePositions()
	AtBlizzard(env, layout .. " after Blizzard's re-anchor")
	Battleground.Apply(env, K, "Birg", "medallions")
	LeftOfMap(env, K, "Birg again after " .. layout)
	Styled(env, K, blizzard, "Birg again after " .. layout)
end

-- The Minimap module off: Blizzard's place and look.
K.Modules.Disable("Minimap")
env.RunTimers()
AtBlizzard(env, "Minimap off")
Plain(env, K, blizzard, "Minimap off")
env.ManageFramePositions()
AtBlizzard(env, "Minimap off after Blizzard's re-anchor")
K.Modules.Enable("Minimap")
env.RunTimers()
LeftOfMap(env, K, "Minimap on again")
Untouched("the journey")
NoErrors(env, K, "the journey")

-- A layout switch in combat waits for combat to end.
env.SetCombat(true)
Battleground.Apply(env, K, "DPS", "medallions")
assert(#blocked == 0, "a protected call switching layout in combat: " .. tostring(blocked[1]))
env.SetCombat(false)
env.RunTimers()
AtBlizzard(env, "DPS picked in combat")
NoErrors(env, K, "a layout switch in combat")

-- Every screen, game UI scale and role meter config ---------------------------------------------------------------
local benv, BK, bedit = Battleground.Boot("Birg", "medallions", 1920, 1080, 768 / 1080)
benv._edit = bedit
local role = "DAMAGER"
benv.UnitGroupRolesAssigned = function() return role end
BK.Options.Write("Meters", "roles.DAMAGER", "both")
BK.Options.Write("Meters", "roles.TANK", "both")
BK.Options.Write("Meters", "roles.HEALER", "both")
Battleground.Enter(benv)
local configs, sharedCount = 0, 0
for _, screen in ipairs(SCREENS) do
	local w, h, spread = screen[1], screen[2], screen[3]
	for _, scale in ipairs({ 0.64, 768 / h, 1 }) do
		for _, r in ipairs(ROLES) do
			role = r
			Battleground.Screen(benv, BK, w, h, scale, "auto", spread)
			benv.FireEvent("PLAYER_ROLES_ASSIGNED")
			benv.RunTimers()
			Prime(benv, BK)
			local what = ("Birg %dx%d%s scale %.4f %s"):format(w, h, spread and " Spread" or "", scale, r)
			assert(BK.Layout.Live("meters.damage") or BK.Layout.Live("meters.threat"), what .. ": no meter card is live")
			sharedCount = sharedCount + LeftOfMap(benv, BK, what)
			configs = configs + 1
		end
	end
end
NoErrors(benv, BK, "the screens")

-- Nothing to move: no column, no carriers, no ManageFramePositions.
local nenv, NK = Battleground.Boot(nil, "medallions", 1920, 1080, 768 / 1080)
nenv.RightManagedFrameContainer, nenv.ManageFramePositions = nil, nil
for i = 1, Battleground.CARRIERS do nenv["ArenaEnemyMatchFrame" .. i] = nil end
Battleground.Apply(nenv, NK, "Birg", "medallions")
NoErrors(nenv, NK, "Birg with no battleground column")

print(("minimap battleground ok: left of the map in %d configurations (%d share Birg's boss frames' place)"):format(configs, sharedCount))
