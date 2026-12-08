-- battleground_lib.lua: the checks the battleground column tests share: where the column stands and what it must clear
-- in the Birg layout, Blizzard's place, Birg's look on Blizzard's flag carriers and Blizzard's own, and a guard that
-- KstyleUI sets no script and writes no field on Blizzard's frames.
--
--   local Checks = dofile("Tools/regression/battleground_lib.lua")
--   local env, K = Checks.Boot("Birg")       -- 1920 x 1080 at 768 / 1080, the carriers' classes answered
--   local blizzard, Untouched, Rebase = Checks.Guard(env)
--   Battleground.Enter(env); Checks.Prime(env, K)
--   local shared = Checks.LeftOfMap(env, K, "what")  -- how many shared cards (Birg's boss frames) the column meets
--   Checks.Styled(env, K, blizzard, "what"); Checks.AtBlizzard(env, "what"); Checks.Plain(env, K, blizzard, "what")
local Battleground = dofile("Tools/regression/battleground_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local Checks = {}

Checks.SCREENS = { { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 5120, 1440, true } }
Checks.ROLES = { "DAMAGER", "TANK", "HEALER" }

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

-- BesideMap: the column where the map now stands puts it, wherever the player moved the map: one gap left of the map,
-- its top one gap under the doll's place for that map (DURABILITY_TOP under the map's top). Birg's Edit Mode layout
-- keeps the doll where the preset put it, so after a move only the map says where the column goes.
local function BesideMap(env, K, what)
	local column, map, gap = Column(env, K), Map(K), K.Setup.Layouts.GAP
	local top = map[4] - K.Setup.EditMode.DURABILITY_TOP - DOLL_H / Factor(env, K) - gap
	assert(math.abs(column[3] - (map[1] - gap)) < EPS, what .. ": the column's right edge is not one gap left of the map: " .. Show(column) .. " map " .. Show(map))
	assert(math.abs(column[4] - top) < ROUNDED, what .. ": the column's top is not one gap under the doll's place for the map: " .. Show(column) .. " map " .. Show(map))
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

-- Drawn(backing): KstyleUI's backing shows and draws its feathered art (Widgets.Bare's slice), not merely an empty frame:
-- it has shown regions, and every one of them has a valid rect.
local function Drawn(backing)
	if not (backing and backing:IsShown()) then return false end
	local drawn = false
	for _, region in ipairs(backing._regions) do
		if region:IsShown() then
			if not region:IsRectValid() then return false end
			drawn = true
		end
	end
	return drawn
end

-- The flag carriers' classes, as UnitClass answers for the arena tokens. A pet answers a unit class too, as an NPC
-- does on the client, but is no player (UnitIsPlayer), so only CLASSES colour a health bar.
local CLASSES = { arena1 = "WARRIOR", arena2 = "MAGE", arena3 = "ROGUE" }
local PET_CLASSES = { arenapet1 = "MAGE", arenapet2 = "WARRIOR", arenapet3 = "MAGE" }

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

-- StyledUnit and PlainUnit: Birg's look, or Blizzard's, on one carrier or pet.
local function StyledUnit(env, K, blizzard, name, what)
	local Tokens, Widgets = K.Tokens, K.Widgets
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
	local palette = K.Theme.Palette("MANA")
	local mana = type(palette) == "table" and { K.Theme.Brighten(palette.r, palette.g, palette.b) } or { Tokens.Color("hudMana") }
	Colour(env[name .. "ManaBar"], mana, what .. ": " .. name .. "'s mana")
	local path, _, flags = env[name .. "Name"]:GetFont()
	assert(path == Widgets.LabelFace() and tostring(flags):find("OUTLINE"), what .. ": " .. name .. "Name is not in the thin-line face: " .. tostring(path) .. " " .. tostring(flags))
	local backing = Backing(env, unit, blizzard)
	assert(Drawn(backing) and Behind(backing, unit), what .. ": " .. name .. " has no backing drawn behind it")
end

local function PlainUnit(env, K, blizzard, name, what)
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

-- Styled: Birg's look on every carrier and pet that is visible, and Blizzard's on every one that is not, since KstyleUI
-- dresses only what is visible. Plain: Blizzard's look on all of them.
local function Styled(env, K, blizzard, what)
	for _, name in ipairs(Units(env)) do
		if env[name]:IsVisible() then
			StyledUnit(env, K, blizzard, name, what)
		else
			PlainUnit(env, K, blizzard, name, what)
		end
	end
end

local function Plain(env, K, blizzard, what)
	for _, name in ipairs(Units(env)) do
		PlainUnit(env, K, blizzard, name, what)
	end
end

-- Birg's look on each capture bar under the minimap: Blizzard's frame art faded, its fills (the zone's faction colours)
-- as Blizzard draws them, and a feathered backing of KstyleUI's own behind the bar. CaptureBars lists the bars by ID.
local function CaptureBars(env)
	local frames, ids, out = env.UIWidgetBelowMinimapContainerFrame.widgetFrames, {}, {}
	for id in pairs(frames) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do out[#out + 1] = frames[id] end
	return out
end

local function CaptureStyled(env, blizzard, what)
	local bars = CaptureBars(env)
	assert(#bars > 0, what .. ": no capture bar shows")
	for i, bar in ipairs(bars) do
		for _, piece in ipairs(Battleground.CAPTURE_ART) do
			assert(bar[piece]:GetAlpha() == 0, what .. ": capture bar " .. i .. "'s " .. piece .. " still draws Blizzard's art")
		end
		for _, piece in ipairs(Battleground.CAPTURE_FILLS) do
			assert(bar[piece]:GetAlpha() == env._captureAlpha[piece], what .. ": capture bar " .. i .. "'s " .. piece .. " lost the zone's colours")
		end
		local backing = Backing(env, bar, blizzard)
		assert(Drawn(backing) and Behind(backing, bar), what .. ": capture bar " .. i .. " has no backing drawn behind it")
	end
end

local function CapturePlain(env, blizzard, what)
	for i, bar in ipairs(CaptureBars(env)) do
		for _, piece in ipairs(Battleground.CAPTURE_ART) do
			assert(bar[piece]:GetAlpha() == env._captureAlpha[piece], what .. ": capture bar " .. i .. "'s " .. piece .. " stays faded")
		end
		local backing = Backing(env, bar, blizzard)
		assert(not (backing and backing:IsShown()), what .. ": capture bar " .. i .. " keeps its backing")
	end
end

-- CaptureUntouched(env, bar, blizzard, what): a capture bar KstyleUI has not touched: its frame art at Blizzard's own
-- alpha and no backing of KstyleUI's made for it.
local function CaptureUntouched(env, bar, blizzard, what)
	for _, piece in ipairs(Battleground.CAPTURE_ART) do
		assert(bar[piece]:GetAlpha() == env._captureAlpha[piece], what .. ": the new capture bar's " .. piece .. " was faded")
	end
	assert(not Backing(env, bar, blizzard), what .. ": the new capture bar got a backing")
end

-- CaptureBlizzard(env, bar, blizzard, what): a capture bar in Blizzard's look: its frame art at Blizzard's own alpha
-- and no backing of KstyleUI's shown (a frame the pool gives back may keep a hidden one from an earlier bar).
local function CaptureBlizzard(env, bar, blizzard, what)
	for _, piece in ipairs(Battleground.CAPTURE_ART) do
		assert(bar[piece]:GetAlpha() == env._captureAlpha[piece], what .. ": the capture bar's " .. piece .. " stays faded")
	end
	local backing = Backing(env, bar, blizzard)
	assert(not (backing and backing:IsShown()), what .. ": the capture bar keeps KstyleUI's backing shown")
end

-- Blizzard(env, K, widgetID) -> bar, calls: Blizzard updates carrier 1's bars and opens capture bar widgetID; calls
-- counts the K.Call entries those two updates made.
local function Blizzard(env, K, widgetID)
	local calls, call = 0, K.Call
	K.Call = function(...)
		calls = calls + 1
		return call(...)
	end
	Battleground.Update(env, 1)
	Battleground.Capture(env, widgetID, 50)
	K.Call = call
	return env.UIWidgetBelowMinimapContainerFrame.widgetFrames[widgetID], calls
end

-- Blizzard's frames: their scripts are Blizzard's own, and KstyleUI neither adds a field to them nor replaces one's value
-- but for the hooksecurefunc wrappers, which replace the hooked method's key as the client's own does: SetStatusBarColor
-- and SetStatusBarTexture on the carriers' bars, ProcessWidget on the widget row, OnReset and SetParent on a capture
-- bar. It also sees a field KstyleUI deletes. lockColor on
-- a carrier's bars is Blizzard's own field (LockUnitFrame and UnlockUnitFrame, Deprecated_ArenaUI.lua:10-24). The
-- capture bars and their regions count from the end of Blizzard's ProcessWidget that first shows them, before
-- KstyleUI's post-hook runs, and stay counted in the row's pool.
-- Rebase takes the fields again after the test's own instrumentation (Birg.Protect wraps the protected methods) adds some.
local HOOKED = { SetStatusBarColor = "bar", SetStatusBarTexture = "bar", lockColor = "bar", ProcessWidget = "row", OnReset = "capture", SetParent = "capture" }

local function Guard(env)
	local frames, fields, names = {}, {}, { "RightManagedFrameContainer", "ArenaEnemyFramesContainer", "ArenaEnemyMatchFramesContainer", "UIWidgetBelowMinimapContainerFrame" }
	for _, name in ipairs(Units(env)) do
		names[#names + 1] = name
		for _, piece in ipairs({ "Texture", "Background", "SpecBorder", "ClassPortrait", "Name", "HealthBar", "ManaBar" }) do
			names[#names + 1] = name .. piece
		end
	end
	local function Objects()
		local out = {}
		for _, name in ipairs(names) do
			local kind = (name:sub(-9) == "HealthBar" or name:sub(-7) == "ManaBar") and "bar" or name == "UIWidgetBelowMinimapContainerFrame" and "row" or nil
			if env[name] then out[#out + 1] = { env[name], name, kind } end
		end
		local bars = CaptureBars(env)
		for _, pooled in ipairs(env.UIWidgetBelowMinimapContainerFrame._pool) do bars[#bars + 1] = pooled end
		for i, bar in ipairs(bars) do
			out[#out + 1] = { bar, "capture bar " .. i, "capture" }
			for _, piece in ipairs(Battleground.CAPTURE_ART) do out[#out + 1] = { bar[piece], "capture bar " .. i .. " " .. piece } end
			for _, piece in ipairs(Battleground.CAPTURE_FILLS) do out[#out + 1] = { bar[piece], "capture bar " .. i .. " " .. piece } end
		end
		return out
	end
	local function Take(object, name)
		if not frames[object] and object.SetScript then
			object.SetScript = function() error("SetScript on Blizzard's " .. name, 2) end
		end
		frames[object] = true
		local values = {}
		for key, value in pairs(object) do
			if type(key) ~= "string" or key:sub(1, 1) ~= "_" then values[key] = value end
		end
		fields[object] = values
	end
	local function Rebase()
		for _, row in ipairs(Objects()) do Take(row[1], row[2]) end
	end
	Rebase()
	env._sawWidget = function(widget)
		if fields[widget] then return end
		Take(widget, "capture bar")
		for _, piece in ipairs(Battleground.CAPTURE_ART) do Take(widget[piece], "capture bar " .. piece) end
		for _, piece in ipairs(Battleground.CAPTURE_FILLS) do Take(widget[piece], "capture bar " .. piece) end
	end
	return frames, function(what)
		for _, row in ipairs(Objects()) do
			local object, name, kind = row[1], row[2], row[3]
			local values = fields[object]
			if values then
				for key, value in pairs(object) do
					local hooked = kind ~= nil and HOOKED[key] == kind
					local own = type(key) == "string" and key:sub(1, 1) == "_"
					assert(hooked or own or values[key] == value, what .. ": KstyleUI " .. (values[key] == nil and "wrote " or "replaced ") .. tostring(key) .. " on Blizzard's " .. name)
				end
				for key in pairs(values) do
					local hooked = kind ~= nil and HOOKED[key] == kind
					assert(hooked or rawget(object, key) ~= nil, what .. ": KstyleUI deleted " .. tostring(key) .. " from Blizzard's " .. name)
				end
			end
		end
	end, Rebase
end

-- Valid(frame, what): draw on first show: every shown texture of the frame and its children has a valid rect.
local function Valid(frame, what)
	for _, region in ipairs(frame._regions) do
		if region:IsShown() and region:IsVisible() then
			assert(region:IsRectValid(), what .. ": a backing texture has an invalid rect on first show")
		end
	end
	for _, kid in ipairs(frame._kids) do Valid(kid, what) end
end

-- Refuse(object, method, fault) -> undo: the battleground module's next call of the method on object fails once as the
-- client's can: fault "false" returns the documented false (SetStatusBarTexture, SetFont) with nothing changed, "throw"
-- raises TEST_REFUSED. undo() puts the method back and answers whether the fault fired.
local MODULE_FILE = "KstyleUI_Minimap/Battleground.lua"
local function FromModule()
	for level = 3, 14 do
		local info = debug.getinfo(level, "S")
		if not info then return false end
		if info.short_src:find(MODULE_FILE, 1, true) then return true end
	end
	return false
end

local function Refuse(object, method, fault)
	local own, original, fired = rawget(object, method), object[method], false
	object[method] = function(self, ...)
		if not fired and FromModule() then
			fired = true
			if fault == "throw" then error("TEST_REFUSED", 2) end
			return false
		end
		return original(self, ...)
	end
	return function()
		object[method] = own
		return fired
	end
end

local function Prime(env, K)
	for i = 1, 2 do Battleground.Flag(env, i, true) end
	env.RunTimers()
	NoErrors(env, K, "two flags taken")
end

-- Boot(layout) -> env, K: the suite at 1920 x 1080 and the game's UI scale 768 / 1080 with the layout applied, UnitClass
-- answering the carriers' and their pets' classes, and env._edit holding the Edit Mode layouts KstyleUI wrote. The stubs keep no call
-- log: no check here reads _calls, and the log alone grew by about 740 MB on each layout switch.
function Checks.Boot(layout)
	local env, K, edit = Battleground.Boot(layout, "medallions", 1920, 1080, 768 / 1080, nil, function(e)
		e.SetCallLog(false)
		local unitClass = e.UnitClass
		e.UnitClass = function(unit)
			local class = CLASSES[unit] or PET_CLASSES[unit]
			if class then return class:sub(1, 1) .. class:sub(2):lower(), class end
			return unitClass(unit)
		end
	end)
	env._edit = edit
	return env, K
end

Checks.NoErrors, Checks.Colour, Checks.Backing = NoErrors, Colour, Backing
Checks.AtBlizzard, Checks.LeftOfMap, Checks.Styled, Checks.Plain = AtBlizzard, LeftOfMap, Styled, Plain
Checks.BesideMap = BesideMap
Checks.Guard, Checks.Prime, Checks.Valid = Guard, Prime, Valid
Checks.CaptureBars, Checks.CaptureStyled, Checks.CapturePlain = CaptureBars, CaptureStyled, CapturePlain
Checks.CaptureUntouched, Checks.Blizzard, Checks.CaptureBlizzard = CaptureUntouched, Blizzard, CaptureBlizzard
Checks.StyledUnit, Checks.PlainUnit, Checks.Units = StyledUnit, PlainUnit, Units
Checks.Drawn, Checks.Refuse = Drawn, Refuse

return Checks
