-- test-worldmap-routes.lua: client search sources, EJ levels, waypoint ownership, route maths and live map options.
local M = dofile("Tools/regression/worldmap_env.lua")
local env, K, R, state, map = M.New()

local countWrites = dofile("Tools/regression/readout_count.lua")
-- AGENTS.md runs OnUpdate only while something animates or counts down. A route follows the player's position, which
-- no event reports, so it reads it on a quarter-second timer, and only while the open map shows the route.
local polls, newTicker = {}, env.C_Timer.NewTicker
env.C_Timer.NewTicker = function(interval, fn, iterations)
	local ticker = newTicker(interval, fn, iterations)
	if debug.getinfo(fn, "S").source:find("WorldMapRoutes.lua", 1, true) then
		polls[#polls + 1] = { interval = interval, ticker = ticker }
	end
	return ticker
end
local function Polls()
	local live = {}
	for _, poll in ipairs(polls) do
		if not poll.ticker:IsCancelled() then live[#live + 1] = poll.interval end
	end
	return table.concat(live, ",")
end
do
	assert(Polls() == "", "no route, no timer")
	assert(R.Pick(R.Search("Chasm")[1]))
	assert(not R.panel:GetScript("OnUpdate") and Polls() == "0.25", "a route on the open map reads the position every 0.25 s, never every frame: " .. Polls())
	local writes = countWrites(R.distance, "SetText")
	for _ = 1, 40 do env.RunTickers() end
	assert(writes() == 0)
	local x, y = state.playerX, state.playerY
	state.playerX, state.playerY = state.dungeon.position:GetXY()
	env.RunTickers()
	assert(writes() == 1 and R.distance:GetText() == "Arrived")
	state.playerX, state.playerY = x, y
	map:Hide()
	R.panel:GetScript("OnHide")(R.panel)
	assert(Polls() == "", "closing the map stops the timer")
	assert(R.Pick(R.Search("Chasm")[1]) and Polls() == "", "a route picked while the map is closed sets no timer")
	M.S.Show(map)
	assert(not R.panel:GetScript("OnUpdate") and Polls() == "0.25", "opening the map with a route starts one timer: " .. Polls())
	R.Notice("Quest", "No map position", "questRoutes")
	assert(R.card:IsShown() and Polls() == "", "a notice has no position to follow")
	assert(R.Pick(R.Search("Chasm")[1]) and Polls() == "0.25")
	R.Clear()
	assert(not R.panel:GetScript("OnUpdate") and Polls() == "", "clearing the route stops it")
end
assert(state.cvar == "1", "entrance filter defaults on")
state.cvar = "0"
map:SetMapID(2)
assert(state.id == 2, "the hooked map switch still runs Blizzard's method")
map:SetMapID(1)
map:RefreshAllDataProviders()
assert(state.refreshes == 1, "the hooked data refresh still runs Blizzard's method")
assert(state.cvar == "0" and state.cvarWrites == 1, "map refresh must leave Blizzard's entrance filter alone")
assert(R.DungeonLevels(state.dungeon) == "Level 13-18")
assert(state.queries[#state.queries] == 389, "EJ seventh return is the map passed to GetMapLevels")
state.levels = { 0, 0 }
assert(R.DungeonLevels(state.dungeon) == nil, "unknown levels stay blank")
state.levels = { 13, 18 }
local sources = { flight = "flight master", dungeon = "Chasm", link = "Barrens", poi = "Skull", quest = "Patrol", vignette = "treasure" }
for kind, query in pairs(sources) do
	local rows = R.Search(query)
	assert(#rows == 1 and rows[1].kind == kind, "search source " .. kind)
end
assert(#R.Search("Harpies") == 1, "watched quest absent from GetQuestsOnMap uses GetNextWaypoint")
assert(#R.Search("Untracked") == 0, "unwatched quests are excluded")
assert(#R.Search("[literal pattern") == 0, "search is literal")
local named = state.flight.name
state.flight.name = "Étape über"
assert(#R.Search("étape") == 1 and #R.Search("ÜBER") == 1, "search matches accented capitals in either case")
state.flight.name = named
local taxiNodes = env.C_TaxiMap.GetTaxiNodesForMap
env.C_TaxiMap.GetTaxiNodesForMap = function()
	return {
		{ name = "Enemy flight", position = M.Vector(0.2, 0.3), faction = 2 },
		{ name = "Neutral flight", position = M.Vector(0.2, 0.3), faction = 0 },
		state.flight,
	}
end
assert(#R.Search("flight") == 2 and #R.Search("Enemy") == 0, "apply Blizzard's flight faction filter")
env.C_TaxiMap.ShouldMapShowTaxiNodes = function() return false end
assert(#R.Search("flight") == 0, "hide taxi nodes on maps Blizzard excludes")
env.C_TaxiMap.ShouldMapShowTaxiNodes = nil
assert(#R.Search("flight") == 0, "missing taxi visibility API degrades silently")
env.C_TaxiMap.ShouldMapShowTaxiNodes = function() return true end
env.C_TaxiMap.GetTaxiNodesForMap = taxiNodes
R.search:GetScript("OnEditFocusGained")(R.search)
R.search:SetText("Ragefire")
R.search:GetScript("OnTextChanged")(R.search, true)
local result
for _, frame in ipairs({ R.panel:GetChildren() }) do
	if frame:GetObjectType() == "Button" and frame.Text and frame.Text:GetText() == "Ragefire Chasm" then result = frame end
end
assert(result and result:IsShown(), "typing builds a selectable search result")
assert(result.Text:GetJustifyH() == "LEFT" and result.Text:GetFont() == K.Tokens.Font("body"), "search list uses the quest rows' body face and left alignment")
local highlight
for _, region in ipairs({ result:GetRegions() }) do
	if region:GetObjectType() == "Texture" and region:GetAtlas() == "questlog-quest-glow-yellow" then highlight = region end
end
assert(highlight and not highlight:IsShown(), "search row uses the native quest list highlight")
result:GetScript("OnEnter")(result)
assert(highlight:IsShown())
result:GetScript("OnLeave")(result)
assert(not highlight:IsShown())
result:GetScript("OnClick")(result)
assert(R.card:IsShown() and not result:IsShown(), "picking the visible result opens its route and closes results")
R.Clear()

local yards, minutes = R.Measure(0, 0, 0.3, 0.4, 1000, 1000, false)
assert(yards == 500 and math.abs(minutes - 500 / 420) < 0.000001)
local _, mountedMinutes = R.Measure(0, 0, 0.3, 0.4, 1000, 1000, true)
assert(mountedMinutes == minutes / 2)
assert(R.Measure(0, 0, 1, 1, nil, 1000) == nil, "unavailable map size is safe")
assert(R.Measure(0, 0, 1, 1, 0 / 0, 1000) == nil, "NaN size is safe")

local native = state.pins.DungeonEntrancePinTemplate
native:CheckShowTooltip()
assert(state.tooltip[1] == "Level 13-18")
K.Options.Write("Skins", "worldMap.dungeonLevels", false)
native:CheckShowTooltip()
assert(#state.tooltip == 0, "tooltip off preserves Blizzard's tooltip")
K.Options.Write("Skins", "worldMap.dungeonLevels", true)
state.levels = { 0, 0 }
native:CheckShowTooltip()
assert(#state.tooltip == 0)
state.levels = { 13, 18 }

local old = env.UiMapPoint.CreateFromCoordinates(1, 0.1, 0.2)
state.waypoint = old
env.SetCombat(true)
native:OnMouseClickAction("LeftButton")
assert(state.nativeClicks == 1, "Blizzard click still runs in combat")
assert(state.waypoint == old and not state.tracked and state.nativeTracked == native and R.card:IsShown(), "pin route preserves native tracking without a duplicate waypoint")
assert(R.distance:GetText():find("about", 1, true))
native:OnMouseClickAction("LeftButton")
assert(not state.nativeTracked and not state.tracked and not R.card:IsShown(), "second pin click untracks and clears our route")
native:OnMouseClickAction("RightButton")
assert(not R.card:IsShown(), "right click does not pick a route")
local acquired = map:AcquirePin("DungeonEntrancePinTemplate", state.dungeon)
acquired:OnMouseClickAction("LeftButton")
assert(state.nativeTracked == acquired and R.card:IsShown(), "pins acquired by a provider event get route hooks immediately")
R.Clear()
assert(state.waypoint == old and not state.tracked and not R.card:IsShown(), "clear restores the prior Blizzard waypoint")
R.Pick(R.Search("Chasm")[1])
local dot
for _, region in ipairs({ map:GetCanvas():GetRegions() }) do
	if region:GetObjectType() == "Texture" and region:IsShown() then dot = region; break end
end
assert(dot, "route draws dots")
local points, setPoint = 0, dot.SetPoint
dot.SetPoint = function(self, ...) points = points + 1; return setPoint(self, ...) end
env.RunTickers()
env.RunTickers()
assert(points == 0, "a stationary poll must not redraw route textures")
state.playerX = 0.31
env.RunTickers()
assert(points == 1, "moving player redraws the route")
env.SetCombat(false)
map:SetMapID(2)
assert(not dot:IsShown(), "changing map clears the old route line")
map:SetMapID(1)
assert(dot:IsShown(), "returning to the route map redraws while stationary")
R.Clear()
env.SetCombat(true)
env.C_QuestLog.GetNextWaypoint = function(id) if id == 11 then return 2, 0.65, 0.3 end end
local crossMap = R.Search("Harpies")[1]
R.Pick(crossMap)
assert(state.id == 1 and state.waypoint.uiMapID == 2 and state.tracked, "combat selection sets the waypoint without changing Blizzard's map")
assert(R.card:IsShown() and R.distance:GetText() == "Distance unavailable", "another map has no line or distance on the current canvas")
env.SetCombat(false)
R.Pick(crossMap)
assert(state.id == 1 and state.waypoint.uiMapID == 2, "out of combat selection also leaves Blizzard's map alone: an addon-set map ID taints later pins")
R.Clear()

-- An addon write to the map's ID, zoom or pan taints every pin Blizzard acquires afterwards, and in combat
-- AcquirePin's SetPassThroughButtons is then blocked. The world map files may hook them but never call them.
for _, path in ipairs({ "KstyleUI_Skins/WorldMap.lua", "KstyleUI_Skins/WorldMapRoutes.lua", "KstyleUI_Skins/WorldMapRoads.lua", "KstyleUI_Skins/WorldMapServices.lua" }) do
	local file = assert(io.open(path, "rb"))
	local source = file:read("*a"):gsub("%-%-[^\n]*", "")
	file:close()
	for _, writer in ipairs({ "SetMapID", "NavigateToParentMap", "InstantPanAndZoom", "SetZoomTarget", "SetPanTarget",
		"ResetZoom", "SetMouseWheelZoomMode", "SetShouldZoomInstantly", "ZoomIn", "ZoomOut" }) do
		assert(not source:find("[:.]" .. writer .. "%s*%("),
			path .. " calls the map writer " .. writer .. "; it taints Blizzard's pins (ADDON_ACTION_BLOCKED SetPassThroughButtons)")
	end
end

local zone
for _, region in ipairs({ map:GetCanvas():GetRegions() }) do
	if region:GetObjectType() == "FontString" and region:GetText() == "Level 13-18" then zone = region end
end
assert(zone and zone:IsShown(), "continent shows child zone level ranges")
K.Options.Write("Skins", "worldMap.zoneLevels", false)
assert(not zone:IsShown(), "zone toggle removes its labels")
K.Options.Write("Skins", "worldMap.entrances", false)
assert(state.cvar == "0", "entrance filter off hides native entrances")
assert(#R.Search("Chasm") == 1, "search also finds filtered destinations")
R.Pick(R.Search("Chasm")[1])
K.Options.Write("Skins", "worldMap.routes", false)
assert(not R.card:IsShown() and not R.panel:IsShown() and state.waypoint == old)
assert(Polls() == "", "turning routes off stops the route timer")
K.Options.Write("Skins", "worldMap.routes", true)
K.Options.Write("Skins", "worldMap.entrances", true)
assert(R.Pick(R.Search("Chasm")[1]) and Polls() == "0.25")
K.Modules.Disable("Skins")
assert(state.cvar == "0" and not zone:IsShown() and not R.panel:IsShown(), "module off restores Blizzard")
assert(Polls() == "", "turning the module off stops the route timer")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

env, _, R, state = M.New()
for _, api in ipairs({ "C_TaxiMap", "C_EncounterJournal", "C_AreaPoiInfo", "C_VignetteInfo", "C_QuestLog", "C_Map" }) do
	env[api] = nil
	assert(type(R.Search("a")) == "table", "missing " .. api .. " degrades silently")
end
assert(R.DungeonLevels(state.dungeon) == nil)
R.Pick({ name = "Missing", mapID = 1, x = 0.5, y = 0.5 })
assert(not state.waypoint and not state.tracked and not R.card:IsShown(), "missing waypoint API must not change tracking or open a route")

env, _, R, state = M.New()
R.Pick(R.Search("Chasm")[1])
local external = env.UiMapPoint.CreateFromCoordinates(1, 0.9, 0.9)
state.waypoint = external
R.Clear()
assert(state.waypoint == external, "clear leaves a waypoint another addon or the player set afterward")
R.Pick(R.Search("Chasm")[1])
local destination = R.Search("Chasm")[1]
state.playerX, state.playerY = destination.x, destination.y
env.RunTickers()
assert(R.distance:GetText() == "Arrived", "the destination does not quote another minute")
local moved = env.UiMapPoint.CreateFromCoordinates(1, 0.90, 0.90)
state.waypoint = moved
R.Pick(R.Search("Harpies")[1])
R.Clear()
assert(state.waypoint == moved, "clearing the second route restores the manual move between routes")
K = env.KstyleUI
K.Options.Write("Skins", "worldMap.entrances", false)
state.cvar = "1"
K.Options.Write("Skins", "worldMap.entrances", true)
K.Options.Write("Skins", "worldMap.entrances", false)
assert(state.cvar == "1", "turning entrances off restores a previously enabled Blizzard filter")
local saved = env.C_Map.GetMapLevels
env.C_Map.GetMapLevels = function() return env.Secret(13), env.Secret(18) end
assert(R.DungeonLevels(state.dungeon) == nil, "secret levels stay blank")
env.C_Map.GetMapLevels = saved
env.C_TaxiMap.GetTaxiNodesForMap = function() return { { name = env.Secret("secret"), position = M.Vector(0.2, 0.3) } } end
assert(#R.Search("secret") == 0, "secret destination names are ignored")
env.EJ_GetInstanceInfo = nil
assert(R.DungeonLevels(state.dungeon) == nil, "missing EJ degrades silently")
-- A profile switch that keeps the skin on but flips Dungeon entrances reconciles Blizzard's filter both ways.
env, K, _, state = M.New()
local first = K.Store.ProfileName()
K.Store.CopyProfile(first, "Entrances off")
K.Store.SetProfile("Entrances off")
K.Store.Module("Skins").worldMap.entrances = false
K.Store.SetProfile(first)
assert(state.cvar == "1", "the first profile shows entrances")
K.Store.SetProfile("Entrances off")
assert(state.cvar == "0", "a profile with entrances off restores the player's own filter")
K.Store.SetProfile(first)
assert(state.cvar == "1", "a profile with entrances on takes the filter over again")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("world map destinations, ranges, routes and toggles ok")
