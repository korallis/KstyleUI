-- test-cooldowns-bar-entries.lua: the mirrored tracked bars and the custom bar group keep their exact ordered entries, overflow and cooldown bars across a restriction: active buffs first, then inactive ones, then cooldown bars; the group takes its listed spells in list order and the added bars after; while auras are restricted each keeps its last buffs, the tracked bars rebuild only their cooldown bars, the group keeps every bar and its cooldown bars keep counting; the lift applies every change made meanwhile.
local C = dofile("Tools/regression/cooldowns_env.lua")
local W = C.W

local function Setup(env)
	C.Game(env)
	local R, E, U = C.CATEGORY.TrackedBar, C.CATEGORY.Essential, C.CATEGORY.Utility
	env._cdm.cooldowns[403] = { spellID = 4003, category = R, selfAura = true, hasAura = true }
	env._cdm.cooldowns[404] = { spellID = 4004, category = R, selfAura = true, hasAura = true }
	env._cdm.cooldowns[105] = { spellID = 1005, category = E }
	env._cdm.cooldowns[205] = { spellID = 2005, category = U }
end

local function New(extra)
	local profile = { enabled = true, path = "mirror" }
	for key, value in pairs(extra or {}) do profile[key] = value end
	local saved = { version = 42, profiles = { Default = { Cooldowns = profile } }, characters = {} }
	local env, K, ns = C.New({ saved = saved, setup = Setup })
	env._cdm.auras[4001] = { auraInstanceID = 41 }
	env._cdm.auras[4003] = { auraInstanceID = 43 }
	env.RunTimers()
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true }); env.RunTimers()
	return env, K, ns, function(key, value) K.Options.Write("Cooldowns", key, value); env.RunTimers() end
end

-- Entries(row) -> every entry the row holds, in order: "4001" an aura bar, "1001c" a cooldown bar, "-" a blank kept
-- in place, "|" where the drawn bars end and the overflow begins.
local function Entries(row)
	local out = {}
	for i, entry in ipairs(row and row.entries or {}) do
		if i == row.count + 1 then out[#out + 1] = "|" end
		local bar = row.bars and row.bars[i]
		local id = tostring(entry.spellID or entry.spell)
		if row.blank and row.blank[entry] then id = "-" .. id end
		if bar and i <= row.count and bar.cdStamp ~= nil then id = id .. "c" end
		out[#out + 1] = id
	end
	return table.concat(out, ",")
end

local function Chip(row)
	return row.chip and row.chip:IsShown() and row.chip.text and row.chip.text:GetText() or nil
end

local function Timed(row)
	local n = 0
	for i = 1, row.count do n = n + #W.Calls(row.bars[i].timer, "SetCooldownFromDurationObject") end
	return n
end

local function Clean(env, K, what) assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " raised no errors") end

-- A mixed tracked bar row: active buffs, inactive ones, cooldown bars and the overflow past its count.
do
	local env, K, ns, Write = New()
	local bars = ns.Mirror.Row("bars")
	Write("bars.inactive", true)
	Write("bars.count", 3)
	Write("rules.cdBars", "2005, 1001")
	assert(Entries(bars) == "4001,4003,4002,|,4004,1001,2005" and Chip(bars) == "+3", "active buffs, then inactive, then cooldown bars in row order, past the count in the overflow: " .. Entries(bars) .. " " .. tostring(Chip(bars)))
	Write("bars.count", 6)
	assert(Entries(bars) == "4001,4003,4002,4004,1001c,2005c", "a larger count draws every entry: " .. Entries(bars))
	Write("bars.inactive", false)
	assert(Entries(bars) == "4001,4003,1001c,2005c", "without Show inactive only active buffs stay: " .. Entries(bars))
	Write("rules.missing", "4002")
	assert(Entries(bars) == "4001,4003,4002,1001c,2005c", "a missing-only rule shows the absent buff after the active ones: " .. Entries(bars))
	Clean(env, K, "mixed bar row")
end

-- The tracked buff icons: Keep buffs in place keeps blanks, and trailing blanks past the grid fall away.
do
	local env, K, ns, Write = New()
	for i = 3, 8 do
		env._cdm.cooldowns[300 + i] = { spellID = 3000 + i, category = C.CATEGORY.TrackedBuff, selfAura = true, hasAura = true }
	end
	env._cdm.auras[3002] = { auraInstanceID = 32 }
	env._cdm.auras[3005] = { auraInstanceID = 35 }
	env.FireEvent("COOLDOWN_VIEWER_DATA_LOADED"); env.RunTimers()
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true }); env.RunTimers()
	local buffs = ns.Mirror.Row("buffs")
	assert(Entries(buffs) == "3002,3005", "only active buffs show by default: " .. Entries(buffs))
	Write("buffs.inactive", true)
	assert(Entries(buffs) == "3002,3005,3001,3003,3004,3006,|,3007,3008", "active first, the rest in the overflow: " .. Entries(buffs))
	Write("buffs.keepPlace", true)
	assert(Entries(buffs) == "3001,3002,3003,3004,3005,3006,|,3007,3008", "with Show inactive every buff shows, so none is blank: " .. Entries(buffs))
	Write("buffs.inactive", false)
	assert(Entries(buffs) == "-3001,3002,-3003,-3004,3005,-3006", "Keep buffs in place keeps each slot and drops blanks past the grid: " .. Entries(buffs))
	env._cdm.auras[3008] = { auraInstanceID = 38 }
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true }); env.RunTimers()
	assert(Entries(buffs) == "-3001,3002,-3003,-3004,3005,-3006,|,-3007,3008", "a buff past the grid keeps the blanks before it: " .. Entries(buffs))
	Clean(env, K, "buff icons")
end

-- The custom group beside the tracked bars, through a restriction with edits in it, then the lift.
do
	local env, K, ns, Write = New({ bars = { count = 3, inactive = true } })
	local bars = ns.Mirror.Row("bars")
	Write("custom.count", 4)
	Write("rules.cdBars", "1001, 2005")
	Write("rules.group", "4003, 1002, 2001")
	local custom = ns.Mirror.Row("custom")
	assert(Entries(custom) == "4003,1002c,2001c", "the group takes its listed spells in list order: " .. Entries(custom))
	assert(Entries(bars) == "4001,4002,4004,|,1001,2005", "the tracked bars keep the rest: " .. Entries(bars))
	Write("custom.autoAdd", true)
	assert(Entries(custom) == "4003,1002c,2001c,4001,|,4002,4004" and Entries(bars) == "1001c,2005c", "Add new tracked bars moves the rest after the listed ones: " .. Entries(custom) .. " / " .. Entries(bars))
	Write("custom.autoAdd", false)

	local barsTimed, customTimed = Timed(bars), Timed(custom)
	env._cdm.secretAuras = true
	env.SetCombat(true)
	env._cdm.auras[4002] = { auraInstanceID = 42 }
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true }); env.RunTimers()
	Write("rules.cdBars", "1003, 2005")
	assert(Entries(bars) == "4001,4002,4004,|,1003,2005", "frozen, the tracked bars keep their buffs and rebuild their cooldown bars: " .. Entries(bars))
	Write("rules.group", "1002, 4001")
	assert(Entries(custom) == "4003,1002c,2001c", "frozen, the group keeps every bar: " .. Entries(custom))
	Write("bars.count", 6)
	assert(Entries(bars) == "4001,4002,4004,1003c,2005c" and Timed(bars) == barsTimed, "a count change shows the kept buffs without reading them: " .. Entries(bars))
	assert(Timed(custom) == customTimed, "the group's buff bars are not read while frozen")
	local cd = custom.bars[2]
	local timed = #W.Calls(cd.status, "SetTimerDuration")
	env._cdm.cooldown[1002] = { active = true }
	env.FireEvent("SPELL_UPDATE_COOLDOWN"); env.RunTimers()
	assert(#W.Calls(cd.status, "SetTimerDuration") > timed, "the group's cooldown bar keeps counting while frozen")

	env.SetCombat(false)
	env._cdm.secretAuras = nil
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED"); env.RunTimers()
	assert(Entries(custom) == "1002c,4001" and Entries(bars) == "4002,4003,4004,1003c,2005c", "the lift applies the edits: " .. Entries(custom) .. " / " .. Entries(bars))
	Write("rules.group", "")
	assert(Entries(bars) == "4001,4002,4003,4004,1003c,2005c" and not custom.holder:IsShown(), "clearing the group gives every buff back: " .. Entries(bars))
	Clean(env, K, "custom group across a restriction")
end

-- A restart while frozen keeps the last buffs and rebuilds only the cooldown bars.
do
	local env, K, ns, Write = New({ bars = { count = 4 } })
	local bars = ns.Mirror.Row("bars")
	Write("rules.cdBars", "1001")
	assert(Entries(bars) == "4001,4003,1001c", "before: " .. Entries(bars))
	env._cdm.secretAuras = true
	env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true }); env.RunTimers()
	K.Callbacks.Fire("ProfileChanged"); env.RunTimers()
	assert(Entries(bars) == "4001,4003,1001c", "a restart while frozen keeps the last buffs: " .. Entries(bars))
	Write("rules.cdBars", "2001")
	assert(Entries(bars) == "4001,4003,2001c", "and swaps its cooldown bars: " .. Entries(bars))
	env._cdm.secretAuras = nil
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED"); env.RunTimers()
	assert(Entries(bars) == "4001,4003,2001c", "the lift reads the same buffs again: " .. Entries(bars))
	Clean(env, K, "restart while frozen")
end

print("test-cooldowns-bar-entries: ok")
