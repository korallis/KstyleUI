-- test-actionbars-fade-reveal.lua: a faded bar shows while /kb or Blizzard's Quick Keybind mode is open, and an action bar
-- paged to a vehicle, override, possess or temporary form bar shows until it pages back, in and out of combat. Otherwise a
-- faded bar rests at its fade opacity as before.
local AB = dofile("Tools/regression/actionbars_env.lua")
local W = AB.W

local QUICK_ON, QUICK_OFF = "QuickKeybindFrame.QuickKeybindModeEnabled", "QuickKeybindFrame.QuickKeybindModeDisabled"

-- EventRegistry as Blizzard_SharedXMLBase/CallbackRegistry.lua keeps it: one callback per owner and event, a function
-- callback called as func(owner, ...). QuickKeybindFrame as Blizzard_QuickKeybind/QuickKeybind.lua: its OnShow triggers
-- QuickKeybindModeEnabled and its OnHide QuickKeybindModeDisabled; KeybindFrames_InQuickKeybindMode reads IsShown
-- (Blizzard_SharedXML/BindingUtil.lua).
local function InstallQuickKeybind(env)
	local callbacks = {}
	local registry = {}
	function registry:RegisterCallback(event, func, owner)
		assert(type(event) == "string" and type(func) == "function" and owner ~= nil, "RegisterCallback(event, func, owner)")
		callbacks[event] = callbacks[event] or {}
		callbacks[event][owner] = func
		return owner
	end
	function registry:UnregisterCallback(event, owner)
		assert(type(event) == "string" and owner ~= nil, "UnregisterCallback needs the event and the owner")
		if callbacks[event] then callbacks[event][owner] = nil end
	end
	function registry:TriggerEvent(event, ...)
		local list = {}
		for owner, func in pairs(callbacks[event] or {}) do list[#list + 1] = { owner, func } end
		for _, pair in ipairs(list) do pair[2](pair[1], ...) end
	end
	function registry.Count(event)
		local n = 0
		for _ in pairs(callbacks[event] or {}) do n = n + 1 end
		return n
	end
	env.EventRegistry = registry
	local frame = env.CreateFrame("Frame", "QuickKeybindFrame", env.UIParent)
	frame:Hide()
	env.QuickKeybindFrame = frame
	env.KeybindFrames_InQuickKeybindMode = function() return frame:IsShown() end
	return function(on)
		if on then
			frame:Show()
			registry:TriggerEvent(QUICK_ON)
		else
			frame:Hide()
			registry:TriggerEvent(QUICK_OFF)
		end
	end, registry
end

local env, K, ns = AB.New({ class = "WARRIOR" })
local Quick, registry = InstallQuickKeybind(env)
K.Options.Write("Rest", "enabled", false)
AB.Enable(env, K)
for _, key in ipairs({ "bar1", "bar2", "consumables" }) do
	K.Options.Write("ActionBars", key .. ".fade", true)
end
K.Options.Write("ActionBars", "consumables.hideEmpty", false)
env.RunTimers()
W.Settle(env)

local bar1, bar2, bar4, C = ns.bars.bar1, ns.bars.bar2, ns.bars.bar4, ns.Consumables
assert(bar1 and bar2 and bar4, "bars 1, 2 and 4 are built")
assert(C.header, "the consumables bar is built, so its fade is exercised")
assert(ns.Config("bar1").fadeAlpha == 0 and ns.Config("bar4").fade == false, "exercise the default fade opacity of zero and an unfaded bar 4")

local function Alpha(frame)
	W.Settle(env)
	return frame:GetAlpha()
end

local function Faded(reason)
	assert(Alpha(bar1.header) == 0, reason .. ": bar 1 rests at its fade opacity, read " .. tostring(bar1.header:GetAlpha()))
	assert(Alpha(bar2.header) == 0, reason .. ": bar 2 rests at its fade opacity, read " .. tostring(bar2.header:GetAlpha()))
	assert(Alpha(C.header) == 0, reason .. ": the consumables bar rests at its fade opacity, read " .. tostring(C.header:GetAlpha()))
	assert(Alpha(bar4.header) == 1, reason .. ": the unfaded bar 4 stays at full opacity")
end

local function Shown(reason)
	assert(Alpha(bar1.header) == 1, reason .. ": bar 1 shows, read " .. tostring(bar1.header:GetAlpha()))
	assert(Alpha(bar2.header) == 1, reason .. ": bar 2 shows, read " .. tostring(bar2.header:GetAlpha()))
	assert(Alpha(C.header) == 1, reason .. ": the consumables bar shows, read " .. tostring(C.header:GetAlpha()))
	assert(Alpha(bar4.header) == 1, reason .. ": the unfaded bar 4 stays at full opacity")
end

Faded("at rest")

-- KstyleUI's own /kb mode.
assert(ns.Keybind.Enter(), "/kb opens")
Shown("/kb open")
local overlays = 0
for _, overlay in pairs(ns.Keybind.overlays) do
	if overlay:IsShown() then overlays = overlays + 1 end
end
assert(overlays > 0, "/kb still covers the revealed buttons with its overlays")
ns.Keybind.Exit()
Faded("/kb discarded")
assert(ns.Keybind.Enter(), "/kb opens again")
Shown("/kb open again")
ns.Keybind.Save()
Faded("/kb saved")
assert(ns.Keybind.Enter(), "/kb opens before a fight")
env._blocked = {}
env.SetCombat(true)
assert(not ns.Keybind.active, "combat closes /kb")
Faded("/kb closed by combat")
assert(#env._blocked == 0, "closing /kb in combat fades the bars without a protected call: " .. table.concat(env._blocked, ", "))
env.SetCombat(false)
print("/kb shows faded bars while open")

-- Blizzard's Quick Keybind mode (/kstyle bind, Edit Mode and the keybinding settings open it).
assert(registry.Count(QUICK_ON) == 1 and registry.Count(QUICK_OFF) == 1, "the module listens for Blizzard's mode while it runs")
Quick(true)
Shown("Quick Keybind mode open")
Quick(false)
Faded("Quick Keybind mode closed")
Quick(true)
assert(ns.Keybind.Enter(), "/kb opens beside Blizzard's mode")
ns.Keybind.Exit()
Shown("/kb closed while Blizzard's mode stays open")
Quick(false)
Faded("both modes closed")
env.SetCombat(true)
env._blocked = {}
Quick(true)
Shown("Quick Keybind mode open in combat")
Quick(false)
Faded("Quick Keybind mode closed in combat")
assert(#env._blocked == 0, "Blizzard's mode reveals and fades the bars in combat without a protected call: " .. table.concat(env._blocked, ", "))
env.SetCombat(false)
K.Modules.Disable("ActionBars")
env.RunTimers()
assert(registry.Count(QUICK_ON) == 0 and registry.Count(QUICK_OFF) == 0, "a disabled module leaves Blizzard's mode unwatched")
Quick(true)
AB.Enable(env, K)
W.Settle(env)
bar1, bar2, bar4 = ns.bars.bar1, ns.bars.bar2, ns.bars.bar4
assert(registry.Count(QUICK_ON) == 1, "re-enabling listens again")
Shown("enabled while Blizzard's mode is already open")
Quick(false)
Faded("Blizzard's mode closed after the module came back")
print("Blizzard's Quick Keybind mode shows faded bars while open")

-- A bar paged to a special state: its buttons are actions the player has not placed or seen. C_ActionBar's special bar
-- reads, as Blizzard_APIDocumentationGenerated/ActionBarFrameDocumentation.lua documents them, follow the game state the
-- page snippet's own reads use.
local g = env._game
local api = env.C_ActionBar
api.HasVehicleActionBar = function() return g.vehicle ~= nil end
api.GetVehicleBarIndex = function() return g.vehicle end
api.HasOverrideActionBar = function() return g.override ~= nil end
api.GetOverrideBarIndex = function() return g.override end
api.HasTempShapeshiftActionBar = function() return g.temp ~= nil end
api.GetTempShapeshiftBarIndex = function() return g.temp end
api.HasBonusActionBar = function() return g.bonus ~= nil end
api.GetBonusBarIndex = function() return g.bonus end
api.GetBonusBarOffset = function() return g.bonusbar or 0 end
local special = {
	{ "vehicle", function(on) g.vehicle = on and 12 or nil end },
	{ "override", function(on) g.override = on and 14 or nil end },
	{ "possess", function(on) g.possess, g.bonus = on or nil, on and 11 or nil end },
	{ "temporary form", function(on) g.temp = on and 13 or nil end },
}
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	env._blocked = {}
	for _, case in ipairs(special) do
		local name, set = case[1], case[2]
		set(true)
		env.RunStateDrivers()
		local reason = name .. (combat and " in combat" or "")
		assert(Alpha(bar1.header) == 1, reason .. ": bar 1 paged to it shows, read " .. tostring(bar1.header:GetAlpha()))
		assert(Alpha(bar2.header) == 0, reason .. ": bar 2, which does not page, stays faded")
		assert(Alpha(C.header) == 0, reason .. ": the consumables bar stays faded")
		set(false)
		env.RunStateDrivers()
		Faded(reason .. ", paged back")
	end
	assert(#env._blocked == 0, "a special page reveals bar 1 without a protected call: " .. table.concat(env._blocked, ", "))
end
env.SetCombat(false)

-- The pointer still holds a bar that pages back while hovered; it fades after the pointer leaves.
g.vehicle = 12
env.RunStateDrivers()
local button = bar1.buttons[1]
W.Enter(button)
g.vehicle = nil
env.RunStateDrivers()
assert(Alpha(bar1.header) == 1, "a hovered bar stays shown when its special page ends")
W.Leave(button)
env.RunTimers()
assert(Alpha(bar1.header) == 0, "the bar fades once the pointer leaves")

-- A secret page counts as special, and is never compared.
local changed = bar1.header:GetScript("OnAttributeChanged")
local getAttribute = bar1.header.GetAttribute
local secretPage = env.Secret("vehicle")
bar1.header.GetAttribute = function(self, name)
	if name == "state-page" then return secretPage end
	return getAttribute(self, name)
end
changed(bar1.header, "state-page", secretPage)
assert(bar1.special == true and Alpha(bar1.header) == 1, "a secret page shows the bar")
bar1.header.GetAttribute = getAttribute
changed(bar1.header, "state-page", "1")
assert(bar1.special == false and Alpha(bar1.header) == 0, "a plain page fades it again")

-- Ordinary paging (bar keys, forms) neither reveals nor runs the fade.
local refreshes = 0
local refresh = bar1.RefreshFade
bar1.RefreshFade = function(self, ...)
	refreshes = refreshes + 1
	return refresh(self, ...)
end
for page = 2, 6 do
	g.page = page
	env.RunStateDrivers()
end
g.page = 1
env.RunStateDrivers()
bar1.RefreshFade = nil
assert(refreshes == 0, "paging between ordinary pages leaves the fade alone, ran " .. refreshes)
Faded("after ordinary paging")

-- A bar whose page driver goes away while it is special forgets the special page.
K.Options.Write("ActionBars", "bar2.paging", "[vehicleui] vehicle; 2")
env.RunTimers()
g.vehicle = 12
env.RunStateDrivers()
assert(bar2.special == true and Alpha(bar2.header) == 1, "a bar with custom vehicle paging shows on the vehicle page")
K.Options.Write("ActionBars", "bar2.paging", "")
env.RunTimers()
assert(bar2.special == false and Alpha(bar2.header) == 0, "dropping the custom paging fades bar 2 back while the vehicle stays")
assert(bar2.header:GetAttribute("state-page") == nil, "removing the page driver clears the state it last wrote")
assert(bar2.header:GetAttribute("actionpage") == bar2.def.page, "bar 2 is back on its own page, read " .. tostring(bar2.header:GetAttribute("actionpage")))
assert(Alpha(bar1.header) == 1, "bar 1 still shows the vehicle page")
-- The client's state driver writes state-page only when the value changes, so a driver registered again on the page the
-- header still holds fires no OnAttributeChanged; the bar reads the page it is on instead.
local header = bar2.header
local setAttribute = header.SetAttribute
header.SetAttribute = function(self, name, value)
	if name == "state-page" and self:GetAttribute(name) == value then
		return
	end
	return setAttribute(self, name, value)
end
K.Options.Write("ActionBars", "bar2.paging", "[vehicleui] vehicle; 2")
env.RunTimers()
header.SetAttribute = setAttribute
assert(bar2.special == true and Alpha(bar2.header) == 1, "custom vehicle paging restored in the vehicle shows bar 2 again")
assert(header:GetAttribute("actionpage") == 12 and bar2.buttons[1].slot == ns.Slot(1, 12), "the restored driver puts bar 2 on the vehicle's actions, not its own, read page " .. tostring(header:GetAttribute("actionpage")))
K.Options.Write("ActionBars", "bar2.paging", "")
env.RunTimers()
assert(bar2.special == false and Alpha(bar2.header) == 0, "bar 2 fades once its custom paging is gone")
g.vehicle = nil
env.RunStateDrivers()
Faded("vehicle left")

-- Custom paging may name a special bar by its number, as "[vehicleui] 12" does. The bar shows while the page it is on is
-- the special bar the client has up; the same number with no such bar up is an ordinary page.
local numeric = {
	{ "vehicle", "[vehicleui] 12; 2", 12, function(on) g.vehicle = on and 12 or nil end },
	{ "override", "[overridebar] 14; 2", 14, function(on) g.override = on and 14 or nil end },
	{ "temporary form", "[shapeshift] 13; 2", 13, function(on) g.temp = on and 13 or nil end },
	{ "possess", "[bonusbar:5] 11; 2", 11, function(on) g.bonusbar, g.bonus = on and 5 or nil, on and 11 or nil end },
}
for _, combat in ipairs({ false, true }) do
	for _, case in ipairs(numeric) do
		local name, paging, page, set = case[1], case[2], case[3], case[4]
		K.Options.Write("ActionBars", "bar2.paging", paging)
		env.RunTimers()
		W.Settle(env)
		env.SetCombat(combat)
		env._blocked = {}
		local reason = name .. " by number" .. (combat and " in combat" or "")
		assert(Alpha(bar2.header) == 0, reason .. ": bar 2 rests faded before it pages")
		set(true)
		env.RunStateDrivers()
		assert(bar2.header:GetAttribute("actionpage") == page, reason .. ": bar 2 pages to " .. page)
		assert(bar2.special == true and Alpha(bar2.header) == 1, reason .. ": bar 2 shows, read " .. tostring(bar2.header:GetAlpha()))
		set(false)
		env.RunStateDrivers()
		assert(bar2.special == false and Alpha(bar2.header) == 0, reason .. ": bar 2 fades when it pages back")
		assert(#env._blocked == 0, reason .. ": no protected call: " .. table.concat(env._blocked, ", "))
		env.SetCombat(false)
	end
end
K.Options.Write("ActionBars", "bar2.paging", "12")
env.RunTimers()
assert(bar2.header:GetAttribute("actionpage") == 12 and bar2.special == false and Alpha(bar2.header) == 0, "page 12 with no vehicle up is an ordinary page")
g.vehicle = 16
env.RunStateDrivers()
assert(bar2.special == false and Alpha(bar2.header) == 0, "page 12 under a vehicle whose bar is 16 is still an ordinary page")
g.vehicle = nil
env.RunStateDrivers()
-- A bar held on page 12 by a driver that reads 12 throughout changes no attribute when a vehicle on bar 12 comes and goes,
-- since the client's state driver writes only changed values; the client's action bar events settle it instead.
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	env._blocked = {}
	local reason = "a fixed page 12" .. (combat and " in combat" or "")
	for _, fire in ipairs({ function() env.FireEvent("UPDATE_VEHICLE_ACTIONBAR") end, function() env.FireEvent("UNIT_ENTERED_VEHICLE", "player") end }) do
		g.vehicle = 12
		fire()
		assert(bar2.header:GetAttribute("actionpage") == 12 and bar2.special == true and Alpha(bar2.header) == 1, reason .. ": a vehicle on bar 12 shows bar 2")
		g.vehicle = nil
		fire()
		assert(bar2.special == false and Alpha(bar2.header) == 0, reason .. ": leaving the vehicle fades bar 2")
	end
	g.temp = 12
	env.FireEvent("ACTIONBAR_PAGE_CHANGED")
	assert(bar2.special == true and Alpha(bar2.header) == 1, reason .. ": a temporary form bar 12 shows bar 2")
	g.temp = nil
	env.FireEvent("ACTIONBAR_PAGE_CHANGED")
	assert(bar2.special == false and Alpha(bar2.header) == 0, reason .. ": the temporary form ending fades bar 2")
	g.override = 12
	env.FireEvent("UPDATE_OVERRIDE_ACTIONBAR")
	assert(bar2.special == true and Alpha(bar2.header) == 1, reason .. ": an override bar 12 shows bar 2")
	g.override = nil
	env.FireEvent("UPDATE_OVERRIDE_ACTIONBAR")
	assert(bar2.special == false and Alpha(bar2.header) == 0, reason .. ": the override ending fades bar 2")
	assert(#env._blocked == 0, reason .. ": no protected call: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
end
env.RunStateDrivers()
K.Options.Write("ActionBars", "bar2.paging", "")
env.RunTimers()
Faded("numbered special pages done")

-- A special state with no replacement bar up resolves to the ordinary page, so the bar stays faded.
K.Options.Write("ActionBars", "bar2.paging", "[combat] vehicle; 2")
env.RunTimers()
env.SetCombat(true)
env.RunStateDrivers()
assert(bar2.header:GetAttribute("state-page") == "vehicle", "the custom driver reads vehicle in combat")
assert(bar2.special == false and Alpha(bar2.header) == 0, "a vehicle state with no vehicle bar up leaves bar 2 faded")
env.SetCombat(false)
env.RunStateDrivers()
K.Options.Write("ActionBars", "bar2.paging", "")
env.RunTimers()
Faded("token without a replacement bar done")

-- A set fade opacity is still the rest opacity.
K.Options.Write("ActionBars", "bar1.fadeAlpha", 0.3)
env.RunTimers()
assert(math.abs(Alpha(bar1.header) - 0.3) < 1e-6, "a faded bar rests at its set opacity, read " .. tostring(bar1.header:GetAlpha()))
assert(#env._errors == 0, AB.Errors(env))
print("special pages show faded bars until they page back")
