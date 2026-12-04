-- Stacking.lua: has the game stack plates by the plate's own footprint, through each base's stacking bounds where the client has them (the game keeps its own nameplate size and each bar sits where Blizzard's own health bar does) and through the nameplate size where it has not, holds the game's plate scale CVars at 1 while plates ignore that scale, out of combat, and gives the game's size and values back when the module stops.
local _, ns = ...

local K = KstyleUI
local Settings, Logic = ns.Settings, ns.Logic
local IsSecret = Logic.IsSecret
local LogOnce = ns.LogOnce
local MODULE = Settings.MODULE

local Stacking = {}
ns.Stacking = Stacking

local original
local applied = { w = nil, h = nil }
local queued, hooked, bounded = false, false, false

local SCALE_CVARS = { "nameplateMinScale", "nameplateMaxScale", "nameplateSelectedScale" }
local HELD = {}
for _, name in ipairs(SCALE_CVARS) do
	HELD[name] = true
end
local PIN, MEMORY = "1", "nameplateScaleCVars"
local hold = { loaded = false, pinned = false, waiting = false }

local function Api(name)
	local api = C_NamePlate
	if api and type(api[name]) == "function" then
		return api[name]
	end
	LogOnce("stacking-" .. name, "C_NamePlate." .. name .. " is missing; the game keeps its own nameplate size")
	return nil
end

local Plain = ns.Plates.Plain

local function Bounding()
	local mixin = NamePlateScriptBaseMixin
	return ns.Plates.running and Settings.Get("stacking.footprint") == "plate"
		and type(mixin) == "table" and type(mixin.SetStackingBoundsFrame) == "function"
end

function Stacking.Size()
	if applied.w then
		return applied.w, applied.h
	end
	if original and Bounding() then
		return original.w, original.h
	end
	return nil
end

function Stacking.BarRise()
	local options = NamePlateSetupOptions
	if not Bounding() or type(options) ~= "table" then
		return nil
	end
	local cast, icon, gap = Plain(options.castBarHeight), Plain(options.castIconHeight), Plain(options.castBarToHealthBarSpacing)
	if not (cast and icon and gap) then
		LogOnce("stacking-rise", "NamePlateSetupOptions has no cast block; plates keep their own room under the bar")
		return nil
	end
	local inside = options.spellNameInsideCastBar
	if not IsSecret(inside) and inside == true then
		icon = 0
	end
	return cast + icon + gap
end

local function Register(plate)
	local base = plate.base
	if not plate.unit or plate.boundsTried or plate.boundTo == base or type(base.SetStackingBoundsFrame) ~= "function" then
		return
	end
	plate.boundsTried = true
	local ok, err = pcall(base.SetStackingBoundsFrame, base, plate.stackBounds)
	if ok then
		plate.boundTo = base
	else
		LogOnce("stacking-bounds-refused", "SetStackingBoundsFrame refused a plate: " .. tostring(err) .. "; the game keeps its bounds")
		if InCombatLockdown() then
			local function retry()
				if plate.boundsTried ~= retry then return end
				plate.boundsTried = nil
				if Bounding() then Register(plate) end
			end
			plate.boundsTried = retry
			K.Combat.Queue(retry)
		end
	end
end

local function CoverBase(plate)
	local frame = plate.stackBounds
	frame:ClearAllPoints()
	frame:SetAllPoints(plate.base)
end

function Stacking.Bound(plate, rise)
	local frame = plate.stackBounds
	if not frame then
		return
	end
	if Bounding() and plate.unit then
		local width, above, height, below = Stacking.Extent(plate)
		local own, theirs = Plain(plate:GetEffectiveScale()), Plain(frame:GetEffectiveScale())
		if not (width and own and theirs and own > 0 and theirs > 0) then
			LogOnce("stacking-bounds-scale", "a plate's scale could not be read; its stacking bounds wait for the next restyle")
			return
		end
		local k = own / theirs
		below = math.max(below, rise)
		frame:ClearAllPoints()
		frame:SetPoint("BOTTOM", plate, "BOTTOM", 0, -below * k)
		frame:SetSize(width * k, (above + height + below) * k * Settings.Get("stacking.spacing"))
		Register(plate)
	elseif plate.boundTo then
		CoverBase(plate)
	end
end

function Stacking.Release(plate)
	plate.boundsTried = nil
	if plate.boundTo then
		CoverBase(plate)
	end
end

function Stacking.Extent(plate)
	plate = plate or ns.Preview.samplePlate
	if not plate then
		return nil
	end
	local above, below = ns.Auras.Extent(plate)
	local state = ns.state
	local Plate = ns.Plate
	local left, right = 0, 0
	if Settings.Get("name.show") then
		left, right = Plate.NAME_OVERHANG, Plate.NAME_OVERHANG
	end
	if Settings.Get("target.highlight") then
		left, right = math.max(left, Plate.BRACKET_REACH), math.max(right, Plate.BRACKET_REACH)
		local overhang = math.max(0, (Plate.BRACKET_HEIGHT - state.height) / 2)
		above, below = math.max(above, overhang), math.max(below, overhang)
	end
	if Settings.Get("level.show") or Settings.Get("markers.classification") then
		left = math.max(left, Plate.DiamondReach(plate))
		local overhang = math.max(0, (Plate.DiamondSize(plate) - state.height) / 2)
		above = math.max(above, overhang)
		below = math.max(below, overhang)
	end
	if Settings.Get("markers.raid") then
		right = math.max(right, Plate.MarkerReach() + Settings.Get("markers.raidSize"))
	end
	if Settings.Get("debuffs.enabled") then
		local size, spacing, columns = ns.Auras.Grid(plate)
		local extra = math.max(0, ns.Logic.AuraLineSize(columns, size, spacing) + spacing + size - state.width)
		if Settings.Get("debuffs.growthX") == "LEFT" then
			left = math.max(left, extra)
		else
			right = math.max(right, extra)
		end
	end
	local sign, Snap = Settings.Get("cast.iconRight") and 1 or -1, K.Widgets.Snap
	local icon = ns.Cast.FullIcon(plate, sign)
	icon = icon and sign * Snap(plate, sign * ns.Auras.SideReach(plate, sign, true) + Settings.Get("cast.iconX")) + Snap(plate, icon) + (Snap(plate, state.width) - state.width) / 2
	local reach = math.max(icon or 0, ns.Auras.Reach(plate))
	left, right = math.max(left, reach), math.max(right, reach)
	local width = state.width + left + right
	if Settings.Get("name.show") then
		width = math.max(width, K.Widgets.Snap(plate, state.width + ns.Plate.NAME_OVERHANG * 2))
	end
	return width, above, state.height, below
end

local function Footprint()
	local width, above, height, below = Stacking.Extent()
	if not width then
		return nil
	end
	local scale = Logic.PlateScale(K.Scale.Root():GetEffectiveScale(), UIParent:GetEffectiveScale())
	local w, h = Logic.Footprint(width, height, above, below, scale)
	return w, h and h * Settings.Get("stacking.spacing")
end

local hit = { written = {}, original = {} }

local function HitInsets()
	local manager, types = C_NamePlateManager, Enum and Enum.NamePlateType
	if not (manager and types and type(manager.SetNamePlateHitTestInsets) == "function" and type(manager.GetNamePlateHitTestInsets) == "function") then
		LogOnce("hit-insets", "C_NamePlateManager.SetNamePlateHitTestInsets is missing; plates keep the game's click area")
		return
	end
	local get = Api("GetNamePlateSize")
	local ok, w, h = false, nil, nil
	if get then ok, w, h = pcall(get) end
	w, h = ok and Plain(w), ok and Plain(h)
	local running = ns.Plates.running
	local cw, ch = Settings.Get("stacking.clickWidth"), Settings.Get("stacking.clickHeight")
	local want = {
		[types.Enemy] = running and w and h and (cw ~= 1 or ch ~= 1) and { cw ~= 1 and w * (1 - cw) / 2, ch ~= 1 and h * (1 - ch) / 2 } or nil,
		[types.Friendly] = running and w and h and not Settings.Get("stacking.friendlyClicks") and { w / 2, h / 2 } or nil,
	}
	for _, kind in pairs(types) do
		local insets, last, o = want[kind], hit.written[kind], hit.original[kind]
		if insets and not o then
			local read, l, r, t, b = pcall(manager.GetNamePlateHitTestInsets, kind)
			o = read and Plain(l) and Plain(r) and Plain(t) and Plain(b) and { l, r, t, b } or nil
			hit.original[kind] = o
			if not o then LogOnce("hit-original", "the game's plate click area could not be read, so KstyleUI leaves it alone") end
		end
		if insets and o and not (last and last[1] == insets[1] and last[2] == insets[2]) then
			if pcall(manager.SetNamePlateHitTestInsets, kind, insets[1] or o[1], insets[1] or o[2], insets[2] or o[3], insets[2] or o[4]) then hit.written[kind] = insets end
		elseif not insets and last then
			if pcall(manager.SetNamePlateHitTestInsets, kind, o[1], o[2], o[3], o[4]) then hit.written[kind], hit.original[kind] = nil, nil end
		end
	end
end

local function Settle(plate)
	if not plate.sample then
		plate:PlaceOnBase(ns.state.width, ns.state.height)
	end
end

local function Write(w, h)
	local set = Api("SetNamePlateSize")
	if not set then
		return
	end
	local ok, err = pcall(set, w, h)
	if not ok then
		LogOnce("stacking-refused", "SetNamePlateSize refused the footprint: " .. tostring(err))
		return
	end
	applied.w, applied.h = w, h
	ns.Plates.Each(Settle)
end

local function Remember()
	if original ~= nil then
		return
	end
	local get = Api("GetNamePlateSize")
	if not get then
		original = false
		return
	end
	local ok, w, h = pcall(get)
	w, h = Plain(w), Plain(h)
	if ok and w and h then
		original = { w = w, h = h }
	else
		original = false
		LogOnce("stacking-original", "GetNamePlateSize gave no size; turning the footprint off leaves the size as it is")
	end
end

local function Apply()
	local w, h = Footprint()
	if not w then
		return
	end
	Remember()
	if applied.stale or applied.w ~= w or applied.h ~= h then
		applied.stale = nil
		Write(w, h)
		K.DevTest.Log(MODULE, "the game's nameplate size follows the plate: " .. w .. " x " .. h)
	end
end

local function Restore()
	if not applied.w then
		return
	end
	applied.w, applied.h = nil, nil
	if original then
		local set = Api("SetNamePlateSize")
		if set then
			pcall(set, original.w, original.h)
			K.DevTest.Log(MODULE, "the game's nameplate size is its own again")
		end
	end
	original = nil
end

local function Records(create)
	local key = K.Store.CharacterKey()
	if type(key) ~= "string" then
		return nil
	end
	local account = K.Store.Account()
	local all = account[MEMORY]
	if type(all) ~= "table" then
		if not create then
			return nil
		end
		all = {}
		account[MEMORY] = all
	end
	local records = all[key]
	if type(records) ~= "table" then
		if not create then
			return nil
		end
		records = {}
		all[key] = records
	end
	return records, all, key
end

local function Pinning()
	return ns.Plates.running and not Settings.Get("shrinkDistant")
end

function Stacking.Holds(name)
	return HELD[name] == true and Pinning()
end

function Stacking.HandBack(name, value)
	local records = HELD[name] and type(value) == "string" and Records(true)
	if not records then
		return
	end
	local record = records[name]
	if type(record) == "table" then
		record.original = value
	else
		local current = K.CVars.Get(name)
		if current and current ~= value then
			records[name] = { original = value, written = current }
		end
	end
end

local function Pin()
	local records = Records(true)
	if not records then
		LogOnce("scale-character", "no character yet; the plate scale CVars wait")
		return
	end
	hold.pinned = true
	for _, name in ipairs(SCALE_CVARS) do
		local current = K.CVars.Get(name)
		local record = records[name]
		if not current then
			LogOnce("scale-missing:" .. name, "CVar " .. name .. " is missing on this client; the game keeps scaling the stacking box by it")
		elseif not (type(record) == "table" and record.written == current) and tonumber(current) ~= 1 then
			local kept = ns.CVars.Original(name) or current
			local written = K.CVars.Set(name, PIN) and K.CVars.Get(name)
			if written and written ~= current then
				records[name] = { original = kept, written = written }
				K.DevTest.Log(MODULE, name .. " is held at " .. written .. " (the game had " .. current .. "), so the box the game stacks by matches the plate at every distance")
			else
				LogOnce("scale-refused:" .. name, "the game refused CVar " .. name .. "; the game keeps scaling the stacking box by it")
			end
		end
	end
end

local function Release()
	local leaving, restored = hold.pinned, false
	hold.pinned = false
	local records, all, key = Records(false)
	if not records or not (leaving or ns.Plates.running) then
		if leaving then
			ns.CVars.Schedule()
		end
		return
	end
	for name, record in pairs(records) do
		local valid = type(record) == "table" and type(record.original) == "string" and type(record.written) == "string"
		local current = valid and K.CVars.Get(name)
		if valid and current == nil then
			LogOnce("scale-read:" .. name, name .. " cannot be read; KstyleUI gives it back later")
		elseif not valid or current ~= record.written then
			records[name] = nil
		elseif K.CVars.Set(name, record.original) and K.CVars.Get(name) == record.original then
			records[name] = nil
			restored = true
			K.DevTest.Log(MODULE, name .. " is the game's own again: " .. record.original)
		else
			LogOnce("scale-back:" .. name, "the game refused " .. name .. " back; KstyleUI tries again later")
		end
	end
	hold.pinned = next(records) ~= nil
	if not hold.pinned then
		all[key] = nil
		if next(all) == nil then
			K.Store.Account()[MEMORY] = nil
		end
	end
	if leaving or restored then
		ns.CVars.Schedule()
	end
end

local function OnVariables()
	K.Events.Unregister("NameplatesScale", "VARIABLES_LOADED")
	hold.loaded = true
	Stacking.Schedule()
end

function Stacking.Sync()
	if hold.loaded or K.CVars.Loaded() then
		if Pinning() then
			Pin()
		else
			Release()
		end
	elseif Pinning() and not hold.waiting then
		hold.waiting = true
		K.Events.Register("NameplatesScale", "VARIABLES_LOADED", OnVariables)
	end
	local was = bounded
	bounded = Bounding()
	if bounded then
		Restore()
		Remember()
		LogOnce("stacking-bounds", "plates stack by their own footprint through SetStackingBoundsFrame; the game keeps its own nameplate size and each bar sits where Blizzard's own health bar does")
	elseif ns.Plates.running and Settings.Get("stacking.footprint") == "plate" then
		Apply()
	else
		Restore()
	end
	if bounded or was then
		ns.Plates.Each(Settle)
	end
	if next(hit.written) or Settings.Get("stacking.clickWidth") ~= 1 or Settings.Get("stacking.clickHeight") ~= 1 or not Settings.Get("stacking.friendlyClicks") then
		HitInsets()
	end
end

local function Hook()
	if hooked or type(hooksecurefunc) ~= "function" then
		return
	end
	local driver = NamePlateDriverFrame
	if type(driver) ~= "table" or type(driver.UpdateNamePlateSize) ~= "function" then
		LogOnce("stacking-driver", "NamePlateDriverFrame.UpdateNamePlateSize is missing; the footprint is set once, and again on each restyle")
		return
	end
	hooked = true
	hooksecurefunc(driver, "UpdateNamePlateSize", function()
		if applied.w then
			original = nil
			Remember()
			applied.stale = true
			if InCombatLockdown() then
				local size = original and (original.w .. " x " .. original.h) or "a size it would not report"
				K.DevTest.Log(MODULE, "Blizzard reset the nameplate size in combat to " .. size .. "; the game stacks plates by it until combat ends, then KstyleUI's footprint comes back")
			end
			Stacking.Schedule()
		elseif bounded or next(hit.written) then
			original = nil
			Remember()
			Stacking.Schedule()
		end
	end)
end

function Stacking.Schedule()
	Hook()
	if queued then
		return
	end
	queued = true
	K.Combat.Queue(function()
		queued = false
		Stacking.Sync()
	end)
end
