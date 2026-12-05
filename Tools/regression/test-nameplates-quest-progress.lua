-- test-nameplates-quest-progress.lua: quest progress draws and reflows each plate exactly as it did before its code left Plate.lua: two quest mobs on their own bases, then a third and a plain mob taking over the first one's base, through quest log updates that change an objective's type, size and icon changes, a PvP badge coming and going, a fight, a secret objective, a cast that hides the name, the preview's sample, the option off and a mob with the same progress taking over a base, each plate's quest text, objective icon, quest rise, aura row and stacking bounds digest to the values captured on staging (PIN_CAPTURE=1 prints the digests; PIN_DUMP=<step> prints one step in full).
local N = dofile("Tools/regression/nameplates_env.lua")

local CAPTURE = os.getenv("PIN_CAPTURE") == "1"
local DUMP = os.getenv("PIN_DUMP")

local function client(env)
	env.Enum.TooltipDataLineType = { None = 0, UnitName = 2, QuestObjective = 8, UnitLevel = 47 }
	local atlases = { crosshair_attack_48 = true, crosshair_lootall_48 = true, crosshair_quest_48 = true }
	env.C_Texture = { GetAtlasInfo = function(name) return atlases[name] and { width = 48, height = 48 } or nil end }
	env.C_TooltipInfo = { GetUnit = function(token)
		local u = N.ResolveUnit(token)
		local lines = { { type = 2, leftText = u and u.name } }
		for _, goal in ipairs(u and u.goals or {}) do
			lines[#lines + 1] = { type = 8, leftText = u.secretGoal and env.Secret(goal[1]) or goal[1], completed = goal[2] == true }
		end
		lines[#lines + 1] = { type = 47, leftText = "Level 10" }
		return { lines = lines }
	end }
	env._log = { { 1, { { text = "Kobold Vermin slain: 3/8", type = "monster" }, { text = "Candles: 2/5", type = "item" }, { text = "Ward placed: 0/1", type = "object" } } } }
	env.C_QuestLog.GetNumQuestLogEntries = function() return #env._log, #env._log end
	env.C_QuestLog.GetInfo = function(i) return env._log[i] and { questID = env._log[i][1], isHeader = false } end
	env.C_QuestLog.GetQuestObjectives = function(id)
		for _, entry in ipairs(env._log) do if entry[1] == id then return entry[2] end end
	end
end

local env, K, ns = N.New({ saved = { version = 42, profiles = { Default = { Nameplates = { enabled = true } } }, characters = {}, layouts = {} },
	setup = client, stackingBounds = true })

local function Set(key, value)
	K.Options.Write("Nameplates", key, value)
	env.RunTimers()
end

local function Text(value)
	if env.issecretvalue(value) then return "secret" end
	return type(value) == "number" and string.format("%.3f", value) or tostring(value)
end

local function Region(name, region, names, out)
	if not region then
		out[#out + 1] = name .. " none"
		return
	end
	local w, h = region:GetSize()
	local row = { name, tostring(region:IsShown()), Text(w) .. "x" .. Text(h), "alpha=" .. Text(region:GetAlpha()) }
	for i = 1, region:GetNumPoints() do
		local point, relative, relativePoint, x, y = region:GetPoint(i)
		row[#row + 1] = point .. ">" .. (names[relative] or "other") .. "." .. tostring(relativePoint) .. "@" .. Text(x) .. "," .. Text(y)
	end
	if region.GetText then row[#row + 1] = "text=" .. Text(region:GetText()) end
	if region.GetFont then
		local path, size, flags = region:GetFont()
		row[#row + 1] = "font=" .. tostring(path) .. "," .. Text(size) .. "," .. tostring(flags)
	end
	if region.GetTextColor then
		local r, g, b = region:GetTextColor()
		row[#row + 1] = "color=" .. Text(r) .. "," .. Text(g) .. "," .. Text(b)
	end
	if region.atlas ~= nil then row[#row + 1] = "atlas=" .. tostring(region.atlas) end
	if region.GetDrawLayer then
		local layer, sub = region:GetDrawLayer()
		row[#row + 1] = "layer=" .. tostring(layer) .. "," .. tostring(sub)
	end
	if region.GetFrameLevel then row[#row + 1] = "level=" .. Text(region:GetFrameLevel()) end
	out[#out + 1] = table.concat(row, " ")
end

local function Describe(name, plate)
	local names = { [plate] = "plate", [plate.name] = "name", [plate.questIcon or false] = "icon", [plate.pvpBadge or false] = "pvp", [plate.base or false] = "base" }
	local out = { name .. " unit=" .. tostring(plate.unit) .. " quest=" .. tostring(plate.quest) .. " rise=" .. Text(ns.Plate.QuestRise(plate))
		.. " count=" .. Text(plate.questText and plate.questText.count) .. " kind=" .. tostring(plate.questText and plate.questText.kind) }
	Region("text", plate.questText, names, out)
	Region("icon", plate.questIcon, names, out)
	Region("name", plate.name, names, out)
	Region("bounds", plate.stackBounds, names, out)
	for _, key in ipairs({ "debuffs", "buffs", "auras" }) do
		if type(plate[key]) == "table" and plate[key].GetPoint then Region(key, plate[key], names, out) end
	end
	return table.concat(out, "\n")
end

local function Digest(text)
	local hash = 5381
	for i = 1, #text do
		hash = (hash * 33 + text:byte(i)) % 4294967296
	end
	return hash
end

local function Plates()
	local tokens = {}
	for token in pairs(env._bases) do tokens[#tokens + 1] = token end
	table.sort(tokens)
	local out = {}
	for _, token in ipairs(tokens) do
		local plate = ns.Plates.Get(token)
		if plate then out[#out + 1] = Describe(token, plate) end
	end
	return table.concat(out, "\n\n")
end

local function Goals(token, goals)
	env._units[token].goals = goals
	env.FireEvent("QUEST_LOG_UPDATE")
	env.RunTimers()
end

local preview
local STEPS = {
	{ "two mobs", function()
		Set("markers.questText", true)
		Set("markers.questIcon", true)
		N.Add(env, "nameplate1", { name = "Kobold Vermin", quest = true, goals = { { "Kobold Vermin slain: 3/8" } } })
		N.Add(env, "nameplate2", { name = "Candle Keeper", quest = true, goals = { { "Candles: 2/5" } } })
		env.RunTimers()
	end },
	{ "shared base", function()
		local base = N.Remove(env, "nameplate1")
		N.Add(env, "nameplate3", { name = "Warden", quest = true, goals = { { "Ward placed: 0/1" } } }, { base = base })
		env.RunTimers()
	end },
	{ "plain on the shared base", function()
		local base = N.Remove(env, "nameplate3")
		N.Add(env, "nameplate4", { name = "Wolf" }, { base = base })
		env.RunTimers()
	end },
	{ "quest mob back on the base", function()
		local base = N.Remove(env, "nameplate4")
		N.Add(env, "nameplate5", { name = "Kobold Vermin", quest = true, goals = { { "Kobold Vermin slain: 8/8", true }, { "Escort the Caravan: 50%" } } }, { base = base })
		env.RunTimers()
	end },
	{ "log update", function()
		env._log[1][2][2] = { text = "Candles: 3/5", type = "item" }
		Goals("nameplate2", { { "Candles: 3/5" } })
	end },
	{ "unit log change", function()
		env._units.nameplate5.goals = { { "Kobold Vermin slain: 8/8", true }, { "Escort the Caravan: 75%" } }
		env._log[1][2][4] = { text = "Escort the Caravan: 75%", type = "monster" }
		env.FireEvent("UNIT_QUEST_LOG_CHANGED", "player")
		env.RunTimers()
	end },
	{ "size", function() Set("markers.questSize", 16) end },
	{ "icon scale", function() Set("markers.questIconScale", 1.5) end },
	{ "name size", function() Set("name.size", 15) end },
	{ "no icon", function() Set("markers.questIcon", false) end },
	{ "icon again", function() Set("markers.questIcon", true) end },
	{ "pvp badge", function()
		Set("markers.pvp", true)
		Set("markers.pvpPlayersOnly", false)
		env._units.nameplate5.pvp, env._units.nameplate5.faction = true, "Horde"
		env.FireEvent("UNIT_FACTION", "nameplate5")
		env.RunTimers()
	end },
	{ "pvp badge gone", function()
		env._units.nameplate5.pvp = false
		env.FireEvent("UNIT_FACTION", "nameplate5")
		env.RunTimers()
	end },
	{ "fight", function()
		env.SetCombat(true)
		env.FireEvent("PLAYER_REGEN_DISABLED")
		Goals("nameplate2", { { "Candles: 4/5" } })
	end },
	{ "fight ends", function()
		env.SetCombat(false)
		env.FireEvent("PLAYER_REGEN_ENABLED")
		env.RunTimers()
	end },
	{ "secret", function()
		env._units.nameplate2.secretGoal = true
		Goals("nameplate2", { { "Candles: 5/5" } })
	end },
	{ "done", function()
		env._units.nameplate2.secretGoal = nil
		Goals("nameplate2", { { "Candles: 5/5", true } })
	end },
	{ "cast hides the name", function()
		Set("cast.hideUnitName", true)
		N.Cast(env, "nameplate5", { name = "Fear", text = "Fear", texture = 136183 })
		env.RunTimers()
	end },
	{ "cast ends", function()
		env._units.nameplate5.cast = nil
		env.FireEvent("UNIT_SPELLCAST_STOP", "nameplate5")
		env.RunTimers()
	end },
	{ "preview", function()
		local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
		parent:SetSize(400, 300)
		preview = K.Options.Preview("Nameplates")(parent)
		env.RunTimers()
	end },
	{ "off", function() Set("markers.questText", false) end },
	{ "on again", function() Set("markers.questText", true) end },
	{ "same progress on the base", function()
		local base = N.Remove(env, "nameplate5")
		N.Add(env, "nameplate6", { name = "Kobold Vermin", quest = true, goals = { { "Kobold Vermin slain: 8/8", true }, { "Escort the Caravan: 75%" } } }, { base = base })
		env.RunTimers()
	end },
	{ "removed", function()
		N.Remove(env, "nameplate2")
		env.RunTimers()
	end },
}

local function Samples()
	local out = {}
	for i, plate in ipairs(preview and preview.plates or {}) do
		if plate.questText then out[#out + 1] = Describe("sample" .. i, plate) end
	end
	return table.concat(out, "\n\n")
end

local expected = {
	["two mobs"] = 1795513098,
	["shared base"] = 45021336,
	["plain on the shared base"] = 691578636,
	["quest mob back on the base"] = 820219079,
	["log update"] = 511239273,
	["unit log change"] = 1494035778,
	["size"] = 766509466,
	["icon scale"] = 3513986662,
	["name size"] = 1706894264,
	["no icon"] = 3241475580,
	["icon again"] = 1706894264,
	["pvp badge"] = 1646031469,
	["pvp badge gone"] = 1706894264,
	["fight"] = 642050217,
	["fight ends"] = 642050217,
	["secret"] = 642050217,
	["done"] = 2720574565,
	["cast hides the name"] = 3743954690,
	["cast ends"] = 2720574565,
	["preview"] = 3451201229,
	["off"] = 2348974668,
	["on again"] = 3451201229,
	["same progress on the base"] = 2989960463,
	["removed"] = 3046196311,
}

local failures = {}
for i, step in ipairs(STEPS) do
	step[2]()
	local drawn = Plates() .. "\n\n" .. Samples()
	local digest = Digest(drawn)
	if DUMP == step[1] then print(drawn) end
	if CAPTURE then
		print(string.format("\t[%q] = %d,", step[1], digest))
	elseif digest ~= expected[step[1]] then
		failures[#failures + 1] = i .. " " .. step[1] .. ": digest " .. digest .. ", want " .. tostring(expected[step[1]])
	end
end
assert(#failures == 0, "quest progress changed (PIN_DUMP=<step> prints one):\n" .. table.concat(failures, "\n"))
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("nameplates quest progress ok")
