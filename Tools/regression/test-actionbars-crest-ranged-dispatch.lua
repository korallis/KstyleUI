-- test-actionbars-crest-ranged-dispatch.lua: which painter a hunter's, mage's and warlock's crest runs on which piece, for
-- a full refresh, each event the pieces listen for, a target, combat, rest, secret auras, Full, Calm and Off motion and a
-- dismissed pet, and the event arguments the swing and rail painters are handed. The calls are pinned as the staging code
-- made them, so giving each piece its own painter keeps every call, its order and what it forwards.
local R = dofile("Tools/regression/ranged_env.lua")

local GOLDEN = "Tools/regression/fixtures/crest_ranged_dispatch.txt"
-- The painters and motion steps a ranged crest piece runs, by name, and the rail's own painter.
local WATCH = {
	PaintSwing = true, PaintPet = true, PaintTrack = true, PaintOrders = true, PaintReach = true, PaintShot = true,
	PaintWisps = true, Spin = true, Bob = true, Breathe = true, Mourn = true, ["Rail.Paint"] = true,
}
-- The painters handed the event's own arguments after the piece: the swing's duration and kind, the rail's cast.
local FORWARDS = { PaintSwing = true, ["Rail.Paint"] = true }

-- Arguments(level) -> the parameters after the piece that the function at level was called with, as text,
-- without the trailing nils; a table or function reads as its type, never its address. Lua 5.1 lists the
-- stack's temporaries after the parameters, named "(*temporary)".
local function Arguments(level)
	local args, last = {}, 0
	for i = 2, 20 do
		local name, value = debug.getlocal(level, i)
		if not name or name:sub(1, 1) == "(" then break end
		local kind = type(value)
		args[#args + 1] = (kind == "table" or kind == "function" or kind == "userdata") and kind or tostring(value)
		if value ~= nil then last = #args end
	end
	return table.concat(args, ", ", 1, last)
end

-- Names(path) -> the functions path defines at the top level, by the line each starts on.
local function Names(path)
	local names, n = {}, 0
	local file = assert(io.open(path, "rb"))
	for line in file:lines() do
		n = n + 1
		local name = line:match("^local function ([%w_]+)") or line:match("^function ([%w_.]+)")
		if name then names[n] = name end
	end
	file:close()
	return names
end

local FILES = {
	["KstyleUI_ActionBars/SlabRanged.lua"] = Names("KstyleUI_ActionBars/SlabRanged.lua"),
	["KstyleUI_ActionBars/SlabRail.lua"] = Names("KstyleUI_ActionBars/SlabRail.lua"),
}

local function Named(source, line)
	for path, names in pairs(FILES) do
		if source:sub(-#path) == path then return names[line] end
	end
end

-- Record(ns) -> start, take: start keys the pieces of every built form and watches their calls; take returns the calls
-- since the last take, a run of the same call read as one entry with its count.
local function Record(ns)
	local log, keys = {}, {}
	local Start
	local function Key(piece)
		if not keys[piece] then Start() end
		return keys[piece] or "-"
	end
	local function Watch(piece, key)
		keys[piece] = key
		if piece.container and not piece.container.recorded then
			local update = piece.container.UpdateAllAuras
			piece.container.recorded = true
			piece.container.UpdateAllAuras = function(...)
				log[#log + 1] = "UpdateAllAuras " .. key
				return update(...)
			end
		end
		if piece.lowMana and not piece.lowMana.recorded then
			local set = piece.lowMana.SetAlpha
			piece.lowMana.recorded = true
			piece.lowMana.SetAlpha = function(...)
				log[#log + 1] = "lowMana " .. key
				return set(...)
			end
		end
	end
	function Start()
		for name, form in pairs(ns.SlabTrackers.state.forms) do
			for key, piece in pairs(form.pieces) do Watch(piece, name .. "/" .. key) end
		end
	end
	debug.sethook(function()
		local info = debug.getinfo(2, "S")
		local name = info and info.what == "Lua" and Named(info.source, info.linedefined)
		if name and WATCH[name] then
			local _, piece = debug.getlocal(2, 1)
			log[#log + 1] = name .. " " .. Key(piece) .. (FORWARDS[name] and " (" .. Arguments(3) .. ")" or "")
		end
	end, "c")
	local function Take()
		Start()
		local steps, i = {}, 1
		while log[i] do
			local run = i
			while log[run + 1] == log[i] do run = run + 1 end
			steps[#steps + 1] = log[i] .. (run > i and " *" .. (run - i + 1) or "")
			i = run + 1
		end
		for n = #log, 1, -1 do log[n] = nil end
		return steps
	end
	return Start, Take
end

local UNITS = { "player", "pet", "target" }
-- PLAYER_SWING carries swingDuration and swingType (Enum.PlayerSwingType.Ranged is 2), as the client fires it.
local PAYLOAD = { PLAYER_SWING = { 2.8, 2 } }
local EVENTS = {
	"BAG_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE", "MINIMAP_UPDATE_TRACKING", "PLAYER_SWING",
	"PLAYER_TARGET_CHANGED", "SPELL_RANGE_CHECK_UPDATE", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE",
	"UNIT_FACTION", "UNIT_HAPPINESS", "UNIT_HEALTH", "UNIT_INVENTORY_CHANGED", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_PET",
	"UNIT_POWER_UPDATE", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_TARGET",
}

local function Run(class)
	local env, K, ns = R.New(class, { trinket = true, bags = { [6265] = 2, [5512] = 1, [5514] = 1 }, pet = { max = 100, missing = 20, mood = 2 },
		petSpells = { 2649 } })
	local Start, Take = Record(ns)
	Start()
	local out = {}
	local function Step(name, act)
		act()
		env.RunTimers()
		out[#out + 1] = name .. ":"
		for _, call in ipairs(Take()) do out[#out + 1] = "  " .. call end
		assert(R.AB.Errors(env) == "", class .. " " .. name .. ": " .. R.AB.Errors(env))
	end
	local function Events(tag, events)
		for _, event in ipairs(events or EVENTS) do
			if event:sub(1, 5) == "UNIT_" then
				for _, unit in ipairs(UNITS) do
					Step(tag .. event .. " " .. unit, function() env.FireEvent(event, unit, nil, event == "UNIT_SPELLCAST_SUCCEEDED" and 116 or nil) end)
				end
			else
				Step(tag .. event, function() env.FireEvent(event, unpack(PAYLOAD[event] or {})) end)
			end
		end
	end
	Step("refresh", function() ns.SlabTrackers.Update() end)
	Events("")
	Step("target", function()
		env._target, env._attackable, env._creature = true, true, 2
		env.FireEvent("PLAYER_TARGET_CHANGED")
	end)
	Events("target ")
	Step("combat", function()
		env._combat = true
		env.FireEvent("PLAYER_REGEN_DISABLED")
	end)
	Step("secret auras", function()
		env._aurasSecret = true
		env.FireEvent("UNIT_AURA", "player")
	end)
	Events("secret ")
	Step("auras readable", function()
		env._aurasSecret = false
		env.FireEvent("UNIT_AURA", "player")
	end)
	Step("combat ends", function()
		env._combat = false
		env.FireEvent("PLAYER_REGEN_ENABLED")
	end)
	Step("no target", function()
		env._target = nil
		env.FireEvent("PLAYER_TARGET_CHANGED")
	end)
	for _, level in ipairs({ "calm", "off", "full" }) do
		Step("motion " .. level, function() K.Options.Write("Medallions", "motion", level) end)
		Step("motion " .. level .. " refresh", function() ns.SlabTrackers.Update() end)
	end
	Step("pet dismissed", function()
		env._pet = nil
		env.FireEvent("UNIT_PET", "player")
	end)
	Events("no pet ", { "SPELL_UPDATE_COOLDOWN", "UNIT_HEALTH", "UNIT_PET", "UNIT_POWER_UPDATE" })
	Step("pet back", function()
		env._pet = { max = 100, missing = 20, mood = 2 }
		env.FireEvent("UNIT_PET", "player")
	end)
	Step("frames", function() K.Options.Write("HudStyle", "style", "frames") end)
	Events("frames ")
	Step("medallions", function() K.Options.Write("HudStyle", "style", "medallions") end)
	return table.concat(out, "\n")
end

local got = {}
for _, class in ipairs({ "HUNTER", "MAGE", "WARLOCK" }) do
	got[#got + 1] = "== " .. class .. "\n" .. Run(class)
end
debug.sethook()
got = table.concat(got, "\n") .. "\n"
for _, name in ipairs({ "PaintSwing", "PaintPet", "PaintTrack", "PaintOrders", "PaintShot", "PaintWisps", "PaintReach", "Rail.Paint", "Spin",
	"Bob", "Breathe", "Mourn", "UpdateAllAuras", "lowMana" }) do
	assert(got:find("\n  " .. name:gsub("%.", "%%.") .. " ", 1), "the pin sees " .. name)
end
if os.getenv("CREST_RANGED_DISPATCH_WRITE") then
	local f = assert(io.open(GOLDEN, "wb"))
	f:write(got)
	f:close()
	print("wrote " .. GOLDEN)
	return
end
local f = assert(io.open(GOLDEN, "rb"))
local want = f:read("*a")
f:close()
if got ~= want then
	local a, b = {}, {}
	for line in want:gmatch("[^\n]*") do a[#a + 1] = line end
	for line in got:gmatch("[^\n]*") do b[#b + 1] = line end
	for i = 1, math.max(#a, #b) do
		if a[i] ~= b[i] then
			error(string.format("crest ranged dispatch changed at line %d:\n  pinned: %s\n  now:    %s", i, tostring(a[i]), tostring(b[i])))
		end
	end
end
print("crest ranged dispatch ok")
