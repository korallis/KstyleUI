-- test-tray-plate-order.lua: the plate under the bare dock's clock draws whatever order its pieces are anchored and shown in, and stands only while it may (DC-20261207-9). Anchored while the dock is hidden and then shown (in combat or out of it, first build or a relay), or shown first and then anchored, it draws at once and matches a reload; it goes with Plates behind the dock, the Data bar, the Data Bars module and the tray, and a step that leaves the tray down does no plate work.
local Lib = dofile("Tools/regression/tray_plate_lib.lua")

local function Data(view, key, value)
	view.K.Options.Write("DataBars", key, value)
	view.Settle()
end
local function Tray(view, on)
	view.K.Options.Write("Cooldowns", "utility.frame", on)
	view.Settle()
end
local function UI(view, shown)
	view.env.UIParent:SetShown(shown)
	view.Settle()
end
local function Drawn(view)
	local shown, drawn = Lib.Count(Lib.PlatePieces(view))
	return shown .. " shown, " .. drawn .. " drawn"
end
local function None(view, label, action)
	local work = Lib.Watch(view, action)
	assert(next(work) == nil, label .. ": plate work with the tray down: " .. Lib.List(work))
end

-- Anchored, then shown: in combat the tray's arrival builds and lays the plate while the interface is hidden (r4.1);
-- out of combat the hidden dock waits, and the plate is built as it shows.
for _, combat in ipairs({ true, false }) do
	local tag = combat and " in combat" or ""
	local view = Lib.New({ framed = false })
	assert(#Lib.PlatePieces(view) == 0, "the plate is not built while the tray is off")
	view.env.SetCombat(combat)
	UI(view, false)
	Tray(view, true)
	assert(#Lib.PlatePieces(view) == (combat and 3 or 0), "the tray on while the interface is hidden" .. tag .. " builds the plate " .. (combat and "at once" or "only once the dock shows"))
	UI(view, true)
	assert(Drawn(view) == "3 shown, 3 drawn", "first built while hidden" .. tag .. ", the plate draws as the interface returns: " .. Drawn(view))
	view.env.SetCombat(false)
	view.Settle()
	Lib.Right(view, "first built while hidden" .. tag .. ", after combat", true)
end

-- Shown, then anchored: the interface shows when the tray stands, and the plate is built and laid while it shows.
do
	local view = Lib.New({ framed = false })
	Tray(view, true)
	Lib.Right(view, "built while the dock shows", true)
	-- Laid again while hidden: a wider readout moves the run while the interface is hidden, in combat.
	view.env.SetCombat(true)
	UI(view, false)
	view.game.money = view.game.money + 987654321
	view.env.FireEvent("PLAYER_MONEY")
	view.Settle()
	UI(view, true)
	assert(Drawn(view) == "3 shown, 3 drawn", "laid again while hidden, the plate draws as the interface returns: " .. Drawn(view))
	view.env.SetCombat(false)
	view.Settle()
	Lib.Right(view, "laid again while hidden, after combat", true)
	-- Anchored while hidden, its pieces hidden, then shown again with the same run: the tray goes while the interface is
	-- hidden and returns once it shows.
	UI(view, false)
	Tray(view, false)
	UI(view, true)
	Tray(view, true)
	Lib.Right(view, "the tray back after it went while the interface was hidden", true)
end

-- The plate goes with each thing it stands on, and a later step with the tray down does no plate work (r4.2).
do
	local view = Lib.New()
	Lib.Right(view, "Medallions with the bare dock and the tray", true)
	Data(view, "strip.plates", true)
	Lib.Right(view, "Plates behind the dock on", false)
	Data(view, "strip.plates", false)
	Lib.Right(view, "Plates behind the dock off again", true)
	-- r4.2: the Data bar off, the tray off, the Data bar on.
	Data(view, "strip.enabled", false)
	Lib.Right(view, "the Data bar off", false)
	Tray(view, false)
	None(view, "the Data bar back on with the tray off", function() Data(view, "strip.enabled", true) end)
	Lib.Right(view, "the Data bar back on with the tray off", false)
	Tray(view, true)
	Lib.Right(view, "the tray back on", true)
	-- The Data Bars module off, the tray off, the module on.
	Data(view, "enabled", false)
	assert(Drawn(view) == "0 shown, 0 drawn", "the plate goes with the Data Bars module: " .. Drawn(view))
	Tray(view, false)
	None(view, "the Data Bars module back on with the tray off", function() Data(view, "enabled", true) end)
	Lib.Right(view, "the Data Bars module back on with the tray off", false)
	-- With the tray down, Plates behind the dock and the HUD style switch without touching the plate.
	None(view, "Plates behind the dock with the tray off", function() Data(view, "strip.plates", true) Data(view, "strip.plates", false) end)
	-- Positive control: the watch sees the plate's work when the tray returns.
	local work = Lib.Watch(view, function() Tray(view, true) end)
	assert(work["Plate.Wear lays"], "the watch sees the plate laid when the tray returns: " .. Lib.List(work))
	Lib.Right(view, "the tray on again", true)
end

print("ok - the plate draws in either order and stands only while it may")
