-- test-bags-grouping.lua: Compact Bags' grouping pass keeps each slot's group, rank and value, packed empty slots, merged stack counts, picked-up recent counts and pinned items left out, and a regroup that waits for combat lands on the groups a fresh refresh makes.
local B = dofile("Tools/regression/bags_env.lua")
local Item = B.Item

local function saved(settings)
	return { version = 42, profiles = { Default = { Bags = settings } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
end

local function new(settings, opts)
	opts.saved = saved(settings)
	opts.setup = function(env)
		env.INVTYPE_HEAD, env.INVTYPE_WEAPON, env.INVTYPE_FINGER = "Head", "One-Hand", "Finger"
		env.EXPANSION_NAME0, env.EXPANSION_NAME1 = "Classic", "Burning Crusade"
		env._textWidth = function(text, _, size) return #text * size * 0.6 end
	end
	local env, K, ns = B.New(opts)
	env.ToggleAllBags()
	env.RunTimers()
	return env, K, ns, ns.Inventory.window
end

local function clean(env, K)
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

-- Snapshot(win) -> one line per group of the main section: key, caption, rank, category, total, value, then each
-- slot it shows as bag:slot with p<packed>, x<shown count>, h when hidden and ! when its button is not under the
-- group's frame for its bag; then the slots the pass hid, with their packed and shown counts.
local function Snapshot(win)
	local main = win.sections[1]
	local keys, lines, listed = {}, {}, {}
	for key in pairs(main.groups) do keys[#keys + 1] = key end
	table.sort(keys)
	for _, key in ipairs(keys) do
		local group = main.groups[key]
		local slots = {}
		for _, slot in ipairs(group.order) do
			listed[slot] = true
			local frame = group.bagFrames[slot.bag]
			slots[#slots + 1] = slot.bag .. ":" .. slot.id .. (slot.packed and ("p" .. slot.packed) or "") .. (slot.shownCount and ("x" .. slot.shownCount) or "")
				.. (slot.button:IsShown() and "" or "h") .. (frame and slot.button:GetParent() == frame and "" or "!")
		end
		local caption = tostring(group.spec.caption):gsub("[\128-\255]", function(byte) return "\\" .. byte:byte() end)
		lines[#lines + 1] = string.format("%s|%s|%s|%s|%d|%d|%s", key, caption, tostring(group.rank), tostring(group.category), group.total, group.value, table.concat(slots, " "))
	end
	local hidden = {}
	for _, slot in ipairs(main.order) do
		if not listed[slot] then
			hidden[#hidden + 1] = slot.bag .. ":" .. slot.id .. (slot.packed and ("p" .. slot.packed) or "") .. (slot.shownCount and ("x" .. slot.shownCount) or "") .. (slot.button:IsShown() and "" or "h")
		end
	end
	lines[#lines + 1] = "hidden " .. table.concat(hidden, " ")
	return table.concat(lines, "\n")
end

local function Check(got, want, what)
	if got ~= want then
		error(what .. ":\n--- want\n" .. want .. "\n--- got\n" .. got, 2)
	end
end

-- The snapshots staging drew before the grouping pass moved out of Window:Sort.
local GOLDEN = {
	rest = [[
consumables|Consumables|2|consumables|2|40|0:1x8
empty|Empty|7|empty|7|0|0:9p7
equipment||Finger|Equipment \194\183 Finger|1.0014|equipment|1|5|0:8
equipment||Head|Equipment \194\183 Head|1.0001|equipment|1|5|0:5
equipment||One-Hand|Equipment \194\183 One-Hand|1.0016|equipment|1|5|0:3
junk|Junk|6|junk|0|0|
other|Other|5|other|1|0|1:2
tradeGoods|Trade goods|3|tradeGoods|4|290|0:2x58
hidden 0:4h 0:6h 0:7h 0:10h 0:11h 0:12h 1:1h 1:3h 1:4h 5:1h 5:2h]],
	recent = [[
consumables|Consumables|2|consumables|2|40|0:1x8
empty|Empty|7|empty|6|0|0:9p6
equipment||Finger|Equipment \194\183 Finger|1.0014|equipment|1|5|0:8
equipment||Head|Equipment \194\183 Head|1.0001|equipment|1|5|0:5
equipment||One-Hand|Equipment \194\183 One-Hand|1.0016|equipment|1|5|0:3
junk|Junk|6|junk|0|0|
other|Other|5|other|1|0|1:2
recent|Recent items|0|nil|1|10|0:10x2
tradeGoods|Trade goods|3|tradeGoods|4|290|0:2x58
hidden 0:4h 0:6h 0:7h 0:11h 0:12h 1:1h 1:3h 1:4h 5:1h 5:2h]],
	combat = [[
consumables|Consumables|2|consumables|2|40|0:1x8
empty|Empty|7|empty|6|0|0:2p6!
equipment||Finger|Equipment \194\183 Finger|1.0014|equipment|1|5|0:8
equipment||Head|Equipment \194\183 Head|1.0001|equipment|1|5|0:5
equipment||One-Hand|Equipment \194\183 One-Hand|1.0016|equipment|1|5|0:3
junk|Junk|6|junk|0|0|
other|Other|5|other|1|0|1:2
recent|Recent items|0|nil|2|30|0:10x2 1:3x4h!
tradeGoods|Trade goods|3|tradeGoods|3|190|0:4x38h!
hidden 0:6h 0:7h 0:9p5 0:11h 0:12h 1:1h 1:4h 5:1h 5:2h]],
	after = [[
consumables|Consumables|2|consumables|2|40|0:1x8
empty|Empty|7|empty|6|0|0:2p6
equipment||Finger|Equipment \194\183 Finger|1.0014|equipment|1|5|0:8
equipment||Head|Equipment \194\183 Head|1.0001|equipment|1|5|0:5
equipment||One-Hand|Equipment \194\183 One-Hand|1.0016|equipment|1|5|0:3
junk|Junk|6|junk|0|0|
other|Other|5|other|1|0|1:2
recent|Recent items|0|nil|2|30|0:10x2 1:3x4
tradeGoods|Trade goods|3|tradeGoods|3|190|0:4x38
hidden 0:6h 0:7h 0:9p5h 0:11h 0:12h 1:1h 1:4h 5:1h 5:2h]],
}

local settings = {
	enabled = true, compactBags = true, mergeStacks = true, emptySlots = "packed", recentItems = true, recentGained = true,
	sectionValue = true, gearBySlot = true, pins = true, pinsOnly = true,
}
local env, K, ns, win = new(settings, {
	bags = {
		[0] = { size = 12, items = { Item("potion", { count = 5 }), Item("cloth"), Item("sword", { bind = 2, equipLoc = "INVTYPE_WEAPON" }), Item("cloth", { count = 7 }),
			Item("helm", { bind = 2, bound = true, equipLoc = "INVTYPE_HEAD", expansion = 1 }), Item("junk"), Item("potion", { count = 3 }), Item("ring", { bound = true, equipLoc = "INVTYPE_FINGER" }) } },
		[1] = { size = 4, items = { Item("cloth", { count = 11 }), Item("hearth") } },
		[5] = { size = 2, items = { Item("cloth", { reagent = true }) } },
	},
})
ns.Data.TogglePin(2000)
win:Refresh()
env.RunTimers()
-- Item buttons are secure in the game, so in combat they cannot move or hide; the stub does not mark them.
local function Protect()
	for _, bagSlots in pairs(win.slots) do
		for _, slot in pairs(bagSlots) do
			slot.button.IsProtected = function() return true end
		end
	end
end
Protect()
Check(Snapshot(win), GOLDEN.rest, "at rest: merged stacks, packed empties, the pinned junk left out")

env._new["0:10"] = true
B.Put(env, 0, 10, Item("potion", { count = 2 }))
env.RunTimers()
Check(Snapshot(win), GOLDEN.recent, "a new potion opens Recent with what arrived")

env.SetCombat(true)
env._new["1:3"] = true
B.Put(env, 1, 3, Item("cloth", { count = 4 }))
B.Put(env, 0, 2, nil)
env.FireEvent("BAG_UPDATE_DELAYED")
env.RunTimers()
Check(Snapshot(win), GOLDEN.combat, "in combat the regroup is decided but no button moves")

env.SetCombat(false)
env.RunTimers()
local after = Snapshot(win)
Check(after, GOLDEN.after, "after combat the waiting regroup lands")
win:Refresh(true)
env.RunTimers()
Check(Snapshot(win), after, "and it is the grouping a fresh refresh makes")
clean(env, K)
print("bags grouping ok")
