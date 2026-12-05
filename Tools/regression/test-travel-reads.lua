-- test-travel-reads.lua: the data bar's Hearthstone readout and travel click choices and the crest's travel read one inventory with Data Bars alone, Action Bars alone and both loaded, and while both are off nothing reads it until the player opens a travel click list.
local D = dofile("Tools/regression/databars_env.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")
local Fixture = dofile("Tools/regression/travel_fixture.lua")

local function eq(a, b, what) assert(a == b, (what or "") .. ": " .. tostring(a) .. " differs from " .. tostring(b)) end

local TRANSPORTER = "item:18986"

local function Game(env)
	local clock = { now = 100 }
	env.C_Spell = env.C_Spell or {}
	env.GetTime = function() return clock.now end
	local data = Fixture.Install(env, true)
	return data, clock
end

local function Counted(env, calls)
	local function Count(api, name)
		local fn = api[name]
		api[name] = function(...) calls[name] = (calls[name] or 0) + 1; return fn(...) end
	end
	Count(env.C_Container, "GetContainerItemInfo")
	Count(env.C_SpellBook, "IsSpellKnown")
	Count(env.C_Item, "GetItemCooldown")
	Count(env, "GetBindLocation")
end

local function Values(K, click)
	local out = {}
	for _, choice in ipairs(K.Options.Row("DataBars", "strip." .. click).options()) do out[#out + 1] = choice.value end
	return out
end

local function Has(list, value)
	for _, entry in ipairs(list) do if entry == value then return true end end
	return false
end

local function ShowHearth(K, env)
	local s = K.Store.Module("DataBars").strip
	local key = K.Widgets.Medallions() and "dockModules" or "modules"
	for _, entry in ipairs(s[key]) do if entry.id == "hearth" then entry.shown = true end end
	assert(K.Options.Write("DataBars", "strip." .. key, s[key]) ~= false)
	env.RunTimers()
end

local function Shown(group)
	local n = 0
	for _, b in ipairs(group.buttons) do if b:IsShown() then n = n + 1 end end
	return n
end

local function HearthText(ns) return ns.Strip.view.items.hearth.value:GetText() end

local function TooltipText(K, show)
	show()
	local lines = {}
	for _, row in ipairs(K.Widgets.Tooltip().used) do lines[#lines + 1] = (row.left:GetText() or "") .. "=" .. (row.right:GetText() or "") end
	return (table.concat(lines, "|"):gsub("\226\128\137", ""))
end

-- The data bar reads the same choices, readout and cooldown text whether or not Action Bars is loaded.
local function CheckDataBars(env, K, ns, data, clock, who)
	ShowHearth(K, env)
	eq(HearthText(ns), "ready Stormwind City", who .. ": the readout shows the cooldown and bind location")
	local tip = TooltipText(K, function() ns.Strip.ShowTooltip(ns.Strip.view.items.hearth) end)
	assert(tip:find("Home=Stormwind City", 1, true) and tip:find("Cooldown=ready", 1, true), who .. ": the readout's tooltip shows the bind location and cooldown, got " .. tip)
	local right, left = Values(K, "hearthRight"), Values(K, "hearthLeft")
	eq(#right, 16, who .. ": right click lists None, the Hearthstone, 13 portals and the carried transporter")
	assert(right[1] == "" and right[2] == "item:6948" and right[3] == "spell:3561" and right[16] == TRANSPORTER, who .. ": choices keep the Home then Travel order")
	eq(#left, 15, who .. ": the left click lists the Hearthstone only as its default")
	assert(not Has(left, "item:6948"), who .. ": no second Hearthstone on the left click")
	data.cooldown = { 40, 1800 }
	K.Callbacks.Fire("SettingChanged", "DataBars", "strip.hearthText", "both")
	env.RunTimers()
	assert(HearthText(ns):find("^29m Stormwind City"), who .. ": a cooling Hearthstone shows its time left, got " .. tostring(HearthText(ns)))
	data.cooldown = { env.Secret(40), env.Secret(1800) }
	eq(select(2, ns.Readouts.Travel("")), "--", who .. ": a secret cooldown stays unread")
	data.cooldown = { 0, 0 }
	clock.now = 101
	env.RunTimers()
	data.items[3] = { itemID = env.Secret(18986) }
	assert(not Has(Values(K, "hearthRight"), TRANSPORTER), who .. ": the next list after a bag change drops an item whose ID is secret")
	data.items[1] = nil
	env.RunTimers()
	assert(not Has(Values(K, "hearthRight"), "item:6948"), who .. ": no Hearthstone choice without one in the bags")
	assert(#env._errors == 0 and K.ErrorCount() == 0, who .. ": " .. tostring(env._errors[1]))
end

do
	local data, clock
	local env, K, ns = D.New({ setup = function(e) D.Menus(e); data, clock = Game(e) end })
	assert(env._addons.KstyleUI_ActionBars == nil, "Data Bars alone loads no Action Bars file")
	CheckDataBars(env, K, ns, data, clock, "Data Bars alone")
end

do
	local env, K, ns = AB.New({ class = "MAGE" })
	local data = Game(env)
	env._resolveRects = true
	AB.Enable(env, K)
	env.RunTimers()
	assert(env._addons.KstyleUI_DataBars == nil, "Action Bars alone loads no Data Bars file")
	local text = TooltipText(K, function() AB.W.Enter(ns.Travel.crest) end)
	AB.W.Leave(ns.Travel.crest)
	assert(text:find("Bind location=Stormwind City", 1, true) and text:find("Hearthstone cooldown=ready", 1, true), "Action Bars alone: the crest tooltip reads the bind location and cooldown, got " .. text)
	AB.Click(env, ns.Travel.crest, "RightButton", false)
	local groups = ns.Travel.groups
	eq(Shown(groups[1]) .. "/" .. Shown(groups[2]) .. "/" .. Shown(groups[3]), "1/14/1", "Action Bars alone: Home, Travel and Mounts")
	eq(ns.Travel.groups[2].buttons[14].travel.id, 18986, "Action Bars alone: the carried transporter follows the portals")
	data.items[3] = { itemID = env.Secret(18986) }
	env.FireEvent("BAG_UPDATE_DELAYED")
	assert(ns.Travel.menu:IsShown())
	eq(Shown(groups[2]), 13, "Action Bars alone: an open flyout drops an item whose ID turned secret")
	assert(#env._errors == 0 and #env._blocked == 0, AB.Errors(env))
end

-- Both addons loaded, both modules off: login and the travel events read nothing.
do
	local calls = {}
	local env, K = Suite.New(nil, 1920, 1080, function(e) Game(e); Counted(e, calls) end)
	env.RunTimers()
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD", "NEW_MOUNT_ADDED" }) do env.FireEvent(event) end
	env.RunTimers()
	assert(not K.Modules.IsEnabled("ActionBars") and not K.Modules.IsEnabled("DataBars"))
	assert(next(calls) == nil, "both consumers off read no travel inventory, bind location or cooldown")
	for _ = 1, 2 do
		for _, click in ipairs({ "hearthLeft", "hearthRight", "hearthMiddle" }) do Values(K, click) end
	end
	eq(calls.GetContainerItemInfo, 3, "opening the Data Bars travel click lists reads the three carried bag slots once, as the player asks for them")
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- Both addons loaded and both modules on: the data bar reads as it does alone.
do
	local data, clock
	local env, K = Suite.New(nil, 1920, 1080, function(e) data, clock = Game(e) end, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	assert(K.Modules.IsEnabled("ActionBars") and K.Modules.IsEnabled("DataBars"), "the Medallions setup turns both modules on")
	CheckDataBars(env, K, env._addons.KstyleUI_DataBars, data, clock, "both loaded")
end

print("ok travel reads")
