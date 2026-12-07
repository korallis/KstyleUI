-- test-consumables-combat-return.lua: a Consumables bar switched back on in combat after its bags changed keeps its picked
-- item and secure shortcut fixed while counts follow the bags, stays hidden until combat ends, then picks again from the
-- new inventory on the same named shortcut frame. The bar's state at each step is pinned as the staging code left it.
local AB = dofile("Tools/regression/actionbars_env.lua")

local bag = { { 118, 5 }, { 858, 2 } }
local env, K, ns = AB.New({ setup = function(e)
	e.C_Container = {
		GetContainerNumSlots = function(index) return index == 0 and #bag or 0 end,
		GetContainerItemInfo = function(_, slot)
			local stack = bag[slot]
			return stack and { itemID = stack[1], stackCount = stack[2], iconFileID = 134829 }
		end,
	}
	e.C_Item = {
		GetItemCooldown = function() return 0, 0, 1 end,
		GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, 0 end,
		GetItemSpell = function(id) return "Use", id end,
		GetItemInfo = function() return "Item", nil, nil, 1, 1, nil, nil, 20 end,
	}
end })
AB.Enable(env, K)
local C = ns.Consumables

-- State(): the picked items and, for the first two buttons, the item, count, shortcut and whether it shows.
local function State()
	local picked, parts = {}, {}
	for _, record in ipairs(C.selected) do picked[#picked + 1] = record.key .. "=" .. record.id end
	for i = 1, 2 do
		local b = C.buttons[i]
		local shortcut = b.shortcut
		parts[#parts + 1] = string.format("%d:%s/%s/%s/%s", i, tostring(b:GetAttribute("item")), tostring(b.count:GetText()),
			shortcut and shortcut:GetName() .. "=" .. tostring(shortcut:GetAttribute("item")) or "-", tostring(b:IsShown()))
	end
	return table.concat(picked, ",") .. " " .. table.concat(parts, " ") .. " header=" .. tostring(C.header:IsShown())
end

local function Step(act)
	act()
	env.RunTimers()
	assert(AB.Errors(env) == "", AB.Errors(env))
	assert(#env._blocked == 0, "no protected call in combat: " .. tostring(env._blocked[1]))
	return State()
end

local shortcut = C.buttons[1].shortcut
assert(State() == "healing=858 1:item:858/2/KstyleUI_Use_healing=item:858/true 2:nil//-/false header=true", "start: " .. State())
local off = Step(function() K.Options.Write("ActionBars", "consumables.enabled", false) end)
assert(off == "healing=858 1:item:858/2/-/true 2:nil//-/false header=false", "switched off: " .. off)
local combat = Step(function()
	env._combat = true
	env.FireEvent("PLAYER_REGEN_DISABLED")
	bag = { { 118, 3 }, { 929, 4 } }
	env.FireEvent("BAG_UPDATE_DELAYED")
	K.Options.Write("ActionBars", "consumables.enabled", true)
end)
assert(combat == "healing=858 1:item:858/0/-/true 2:nil//-/false header=false",
	"on again in combat with other bags, the pick and its shortcut hold while the count follows the bags: " .. combat)
local bags = Step(function()
	bag = { { 118, 2 }, { 929, 4 } }
	env.FireEvent("BAG_UPDATE_DELAYED")
end)
assert(bags == combat, "a bag change in combat moves nothing secure: " .. bags)
local after = Step(function()
	env._combat = false
	env.FireEvent("PLAYER_REGEN_ENABLED")
end)
assert(after == "healing=929 1:item:929/4/KstyleUI_Use_healing=item:929/true 2:nil//-/false header=true",
	"combat over, the bar picks from its new bags: " .. after)
assert(C.buttons[1].shortcut == shortcut, "on the same named shortcut frame")
print("consumables combat return ok")
