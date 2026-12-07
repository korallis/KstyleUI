-- test-consumables-off.lua: a Consumables bar switched off reads no bags, docks nowhere, paints no key label, stays faded in layout mode and clears its item shortcuts, and switched on again, even in combat, reads afresh; item metadata arriving in a burst rescans the bags once, only for items the bar waits on, and not again after a restart has read them.
local AB = dofile("Tools/regression/actionbars_env.lua")

local MYSTERY, OTHER, TRAVEL = 90002, 90003, 6948
local bag, loaded, uses, reads = { 118, MYSTERY }, {}, { [TRAVEL] = false }, 0
local env, K, ns = AB.New({ setup = function(e)
	e.UnitLevel = function() return 60 end
	e.C_Container = {
		GetContainerNumSlots = function(index) return index == 0 and #bag or 0 end,
		GetContainerItemInfo = function(_, slot)
			reads = reads + 1
			return bag[slot] and { itemID = bag[slot], stackCount = 5, iconFileID = 134829 }
		end,
	}
	e.C_Item = {
		GetItemCooldown = function() return 0, 0, 1 end,
		GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, 0 end,
		GetItemSpell = function(id)
			if uses[id] == false then return end
			return "Use", uses[id] or id
		end,
		GetItemInfo = function(id)
			if id == MYSTERY and not loaded[id] then return end
			return "Item", nil, nil, 1, 1, nil, nil, 20
		end,
	}
end })
AB.Enable(env, K)
local C = ns.Consumables
assert(C.travel[1] == TRAVEL, "the fixture's travel item is the first travel exclusion")
local scan, scans = C.Scan, 0
C.Scan = function(...) scans = scans + 1; return scan(...) end
local first = C.buttons[1]
local restyle, restyles = first.Restyle, 0
first.Restyle = function(...) restyles = restyles + 1; return restyle(...) end

local player = env.CreateFrame("Frame", nil, K.Scale.Root())
player:SetSize(491, 77.5)
K.Layout.Register(player, "unitframes.player", K.Setup.Layouts.Default("unitframes.player"))
K.Callbacks.Fire("LayoutChanged", "unitframes.player")
env.RunTimers()
assert(select(2, C.holder:GetPoint()) == player, "the bar docks to the player frame")

local shortcut = first.shortcut
assert(shortcut and shortcut:GetAttribute("item") == "item:118", "the carried potion gets a secure item shortcut")
assert(#C.selected == 1, "only the potion is picked while the other item waits for its metadata")

-- Item metadata arriving in one frame rescans the bags once, and only for an item the bar waits on.
scans, restyles = 0, 0
env.FireEvent("GET_ITEM_INFO_RECEIVED", 4242, true)
env.FireEvent("GET_ITEM_INFO_RECEIVED", 4243, true)
local secretID, checked = env.Secret(MYSTERY), false
local isSecret = env.issecretvalue
env.issecretvalue = function(value)
	checked = checked or rawequal(value, secretID)
	return isSecret(value)
end
C.ItemInfoReceived("GET_ITEM_INFO_RECEIVED", secretID, true)
env.issecretvalue = isSecret
assert(checked, "a secret item id is checked before it keys any lookup")
env.RunTimers()
assert(scans == 0 and restyles == 0, "metadata for items neither carried nor travel exclusions must not rescan the bags, scanned " .. scans .. " times")
loaded[MYSTERY] = true
env.FireEvent("GET_ITEM_INFO_RECEIVED", 4242, true)
env.FireEvent("GET_ITEM_INFO_RECEIVED", MYSTERY, true)
env.FireEvent("GET_ITEM_INFO_RECEIVED", C.travel[1], true)
env.RunTimers()
assert(scans == 1 and restyles == 1, "a burst of metadata rescans and lays out the bar once, scanned " .. scans .. " and laid out " .. restyles .. " times")
assert(#C.selected == 2, "the item whose metadata arrived joins the bar")

-- Metadata queued before the bar restarts does not rescan the bags the restart already read.
loaded[MYSTERY] = false
env.FireEvent("BAG_UPDATE_DELAYED")
loaded[MYSTERY] = true
env.FireEvent("GET_ITEM_INFO_RECEIVED", MYSTERY, true)
K.Options.Write("ActionBars", "consumables.enabled", false)
K.Options.Write("ActionBars", "consumables.enabled", true)
local afterRestart = scans
env.RunTimers()
assert(scans == afterRestart, "queued metadata rescanned after the bar had already restarted, scanned " .. scans - afterRestart .. " more times")
assert(#C.selected == 2, "the restarted bar still holds the item whose metadata arrived")
K.Options.Write("ActionBars", "consumables.fade", true)
assert(C.target == 0, "a faded bar rests at its faded opacity")

-- Switched off: the shortcuts are cleared, the header hides and nothing reads the bags.
K.Options.Write("ActionBars", "consumables.enabled", false)
assert(shortcut:GetAttribute("item") == nil, "switching the bar off clears its secure item shortcut")
assert(first.binding == nil, "switching the bar off releases its key binding")
assert(env.Driver(C.header, "visibility") == "hide", "switching the bar off hides its secure header")
reads, scans = 0, 0
K.Callbacks.Fire("ProfileChanged")
restyles = 0
local cooldowns = 0
env.C_Item.GetItemCooldown = function() cooldowns = cooldowns + 1; return 0, 0, 1 end
env.FireEvent("PLAYER_LEVEL_UP", 2)
env.FireEvent("GET_ITEM_INFO_RECEIVED", MYSTERY, true)
env.FireEvent("SPELLS_CHANGED")
env.FireEvent("BAG_UPDATE_DELAYED")
env.FireEvent("BAG_UPDATE_COOLDOWN")
K.Options.Write("ActionBars", "consumables.count", false)
env.SetCombat(true)
env.FireEvent("PLAYER_LEVEL_UP", 3)
K.Options.Write("ActionBars", "consumables.count", true)
env.SetCombat(false)
env.RunTimers()
assert(reads == 0 and scans == 0, "a bar that is off reads no bags, read " .. reads .. " slots in " .. scans .. " scans")
assert(restyles == 0 and cooldowns == 0, "a bar that is off restyles no button and reads no cooldown, restyled " .. restyles .. " times, read " .. cooldowns .. " cooldowns")
assert(shortcut:GetAttribute("item") == nil and env.Driver(C.header, "visibility") == "hide", "the bar stays cleared and hidden while off")
local docks = #AB.W.Calls(C.holder, "ClearAllPoints")
K.Callbacks.Fire("LayoutChanged", "unitframes.player")
env.RunTimers()
assert(#AB.W.Calls(C.holder, "ClearAllPoints") == docks, "a bar that is off does not dock to a moved player frame")

local setHotkey = first.SetHotkey
local function CountPaints(action)
	local paints = 0
	first.SetHotkey = function(...)
		paints = paints + 1
		return setHotkey(...)
	end
	action()
	first.SetHotkey = setHotkey
	return paints
end
local paints = CountPaints(function() env.FireEvent("UPDATE_BINDINGS") end)
assert(paints == 0, "a bar that is off repaints no key label, painted " .. paints .. " times")
K.Layout.Enter()
assert(C.target == 0, "layout mode does not fade in a bar that is off")
K.Layout.Exit()
assert(ns.Keybind.Enter())
assert(C.target == 0, "keybind mode does not fade in a bar that is off")
ns.Keybind.Exit()

-- Switched back on: one fresh scan picks up what changed while it was off.
bag = { 13446 }
K.Options.Write("ActionBars", "consumables.enabled", true)
assert(scans == 1, "switching the bar on scans the bags once, scanned " .. scans .. " times")
assert(#C.selected == 1 and C.selected[1].id == 13446, "switching the bar on shows what the bags hold now")
assert(first.shortcut and first.shortcut:GetAttribute("item") == "item:13446", "switching the bar on restores the secure item shortcut")
assert(env.Driver(C.header, "visibility") ~= "hide", "switching the bar on shows its secure header")
assert(#AB.W.Calls(C.holder, "ClearAllPoints") > docks and select(2, C.holder:GetPoint()) == player, "switching the bar on docks it to the player frame again")

-- Switched off and on again in one fight: it listens again at once, and what changed while off is read afresh.
bag = { 13446, OTHER }
env.FireEvent("BAG_UPDATE_DELAYED")
assert(#C.selected == 2, "another usable consumable joins the bar")
env.SetCombat(true)
K.Options.Write("ActionBars", "consumables.enabled", false)
uses[TRAVEL] = OTHER
env.FireEvent("SPELLS_CHANGED")
K.Options.Write("ActionBars", "consumables.enabled", true)
scans = 0
env.FireEvent("BAG_UPDATE_DELAYED")
assert(scans == 1, "a bar switched back on in combat counts bag changes at once, scanned " .. scans .. " times")
local registers = 0
local register = K.Events.Register
K.Events.Register = function(owner, ...)
	if owner == "ActionBarsConsumables" then registers = registers + 1 end
	return register(owner, ...)
end
env.FireEvent("BAG_UPDATE_DELAYED")
K.Events.Register = register
assert(registers == 0, "a bag change in combat does not register the bar's listeners again, registered " .. registers .. " events")
env.SetCombat(false)
env.RunTimers()
assert(#C.selected == 1 and C.selected[1].id == 13446, "a travel use learned while the bar was off excludes the item that shares it")

-- A dock queued in combat does not move a bar switched off later in the same fight.
docks = #AB.W.Calls(C.holder, "ClearAllPoints")
env.SetCombat(true)
K.Callbacks.Fire("LayoutChanged", "unitframes.player")
K.Options.Write("ActionBars", "consumables.enabled", false)
paints = CountPaints(function() K.Options.Write("ActionBars", "bindingHints", false) end)
assert(paints > 0, "a bar switched off in combat stays on screen until combat ends and keeps its key labels current")
env.SetCombat(false)
env.RunTimers()
assert(#AB.W.Calls(C.holder, "ClearAllPoints") == docks, "a dock queued before the bar went off in combat does not move it")
assert(env.Driver(C.header, "visibility") == "hide", "the bar switched off in combat hides when combat ends")
paints = CountPaints(function() K.Options.Write("ActionBars", "bindingHints", true) end)
assert(paints == 0, "once hidden after combat the bar repaints no key label, painted " .. paints .. " times")
assert(#env._errors == 0, AB.Errors(env))
print("ok consumables off")
