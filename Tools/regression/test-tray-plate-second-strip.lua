-- test-tray-plate-second-strip.lua: the second data bar shares the strip's code but never wears the plate (DC-20261207-9); switching it on and off, in combat and with the interface hidden, touches no plate piece, leaves the plate standing drawn as a reload draws it, and draws every texture the second bar shows, including one anchored while it was hidden.
local Lib = dofile("Tools/regression/tray_plate_lib.lua")

local view = Lib.New()
local K, db = view.K, view.db
Lib.Right(view, "before the second data bar", true)
local function Second(on)
	K.Options.Write("DataBars", "strip.second", on)
	view.Settle()
end
local function SecondPlates()
	local second, count = db.Strip.second, 0
	if not second then return 0 end
	for _, region in ipairs({ second.frame:GetRegions() }) do
		local texture = region.GetTexture and region:GetTexture()
		if type(texture) == "string" and texture:find("Tray\\Plate", 1, true) then count = count + 1 end
	end
	return count
end
local function Undrawn(frame, out)
	out = out or {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if region.IsRectValid and region:IsVisible() and not region:IsRectValid() then out[#out + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do Undrawn(child, out) end
	return out
end
-- The main strip repaints on any strip setting and asks to keep its plate laid where it is; nothing may move, show,
-- hide or rebuild a piece.
local function NoPlateWork(label, action)
	local work = Lib.Watch(view, action)
	for what in pairs(work) do
		assert(what == "Plate.Wear lays" or what == "Plate.Reach", label .. ": the plate is touched: " .. Lib.List(work))
	end
end
for _, case in ipairs({ { false, true }, { true, true }, { true, false } }) do
	local combat, shownUI = case[1], case[2]
	local tag = (combat and " in combat" or "") .. (shownUI and "" or " with the interface hidden")
	view.env.SetCombat(combat)
	if not shownUI then view.env.UIParent:Hide() view.Settle() end
	NoPlateWork("the second data bar on" .. tag, function() Second(true) end)
	if not shownUI then NoPlateWork("the interface shown again" .. tag, function() view.env.UIParent:Show() view.Settle() end) end
	-- A bar switched on in combat is built once combat ends.
	if combat then NoPlateWork("combat ends" .. tag, function() view.env.SetCombat(false) view.Settle() end) end
	assert(db.Strip.second and db.Strip.second.frame:IsVisible(), "the second data bar shows" .. tag)
	assert(SecondPlates() == 0, "the second data bar wears no plate" .. tag)
	local undrawn = #Undrawn(db.Strip.second.frame)
	assert(undrawn == 0, "the second data bar draws everything it shows" .. tag .. ", " .. undrawn .. " textures undrawn")
	local shown, drawn = Lib.Count(Lib.PlatePieces(view))
	assert(shown == 3 and drawn == 3, "the plate stands drawn beside the second data bar" .. tag)
	view.env.SetCombat(combat)
	NoPlateWork("the second data bar off" .. tag, function() Second(false) end)
	view.env.SetCombat(false)
	view.Settle()
	Lib.Right(view, "after the second data bar" .. tag, true)
end
print("ok - the second data bar leaves the plate alone")
