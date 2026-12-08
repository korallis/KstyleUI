-- test-tray-plate-profile.lua: a profile change takes the plate under the bare dock's clock to what the new profile allows, and back, drawing what a reload of each profile draws (DC-20261207-9): to a profile with Plates behind the dock, to one with Tray frame off, in combat and out of it.
local Lib = dofile("Tools/regression/tray_plate_lib.lua")

local view = Lib.New()
local K, Store = view.K, view.K.Store
Lib.Right(view, "the Default profile", true)
assert(Store.CopyProfile("Default", "Plates") and Store.CopyProfile("Default", "Trayless"), "two copies of the profile")
local function Use(name, combat)
	view.env.SetCombat(combat)
	assert(Store.SetProfile(name), "the profile " .. name .. " is chosen")
	view.Settle()
	view.env.SetCombat(false)
	view.Settle()
end
Use("Plates", false)
K.Options.Write("DataBars", "strip.plates", true)
view.Settle()
Use("Trayless", false)
K.Options.Write("Cooldowns", "utility.frame", false)
view.Settle()
for _, combat in ipairs({ false, true }) do
	local tag = combat and " in combat" or ""
	Use("Default", combat)
	Lib.Right(view, "back to the Default profile" .. tag, true)
	Use("Plates", combat)
	Lib.Right(view, "to the profile with Plates behind the dock" .. tag, false)
	Use("Default", combat)
	Lib.Right(view, "from Plates behind the dock to Default" .. tag, true)
	Use("Trayless", combat)
	Lib.Right(view, "to the profile with Tray frame off" .. tag, false)
end
print("ok - a profile change takes the plate where the profile says")
