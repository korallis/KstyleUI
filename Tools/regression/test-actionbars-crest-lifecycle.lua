-- test-actionbars-crest-lifecycle.lua: the order in which the crest's lifecycle drives its pieces. Module enable and
-- disable, the Show the crest setting, a split and a rejoin, the Frames style and back, and a crest switched on in combat
-- each reach the crest's piece owners (the class pieces, the effects, travel, totems and the crest's Layout element) in a
-- fixed order, for bars 1 and 2 joined and split. The order is pinned as the staging code ran it, so moving the crest's
-- code between files keeps every transition, and its order, as it was.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Fixture = dofile("Tools/regression/travel_fixture.lua")

-- The crest's piece owners as Action Bars publishes them. A call into one of them from outside every other recorded call
-- is one transition step; the calls a piece makes into another piece while it runs are its own business.
local OWNERS = {
	"SlabMedals", "SlabUnleashed", "SlabHeat", "SlabArmory", "SlabEffects", "SlabGlyphs", "SlabJewels", "SlabHawks",
	"SlabStorm", "SlabRail", "SlabOrb", "SlabPower", "SlabEnergy", "SlabTrackers", "SlabCrown", "SlabRings", "SlabRanged",
	"SlabPopoffs", "SlabTarget", "Totems", "Travel", "CrestShow",
}

local function Record(ns)
	local log, depth = {}, 0
	for _, name in ipairs(OWNERS) do
		local owner = ns[name]
		local names = {}
		for key, fn in pairs(owner) do
			if type(fn) == "function" then names[#names + 1] = key end
		end
		for _, key in ipairs(names) do
			local fn = owner[key]
			owner[key] = function(...)
				if depth == 0 then log[#log + 1] = name .. "." .. key end
				depth = depth + 1
				local result = { n = 0 }
				local function Keep(ok, ...)
					result.ok, result.n = ok, select("#", ...)
					for i = 1, result.n do result[i] = (select(i, ...)) end
				end
				Keep(pcall(fn, ...))
				depth = depth - 1
				if not result.ok then error(result[1], 0) end
				return unpack(result, 1, result.n)
			end
		end
	end
	-- Runs of the same step read as one entry with its count, so the pinned order stays readable.
	return function()
		local steps, i = {}, 1
		while log[i] do
			local run = i
			while log[run + 1] == log[i] do run = run + 1 end
			steps[#steps + 1] = log[i] .. (run > i and "*" .. (run - i + 1) or "")
			i = run + 1
		end
		for n = #log, 1, -1 do log[n] = nil end
		return table.concat(steps, " ")
	end
end

local function Start(class)
	local env, K, ns = AB.New({ width = 2560, height = 1440, class = class, setup = function(e)
		e._resolveRects = true
	end })
	Fixture.Install(env, true)
	AB.Hiding(env)
	return env, K, ns, Record(ns)
end

local function Run(class)
	local env, K, ns, Take = Start(class)
	local seen = {}
	local function Step(name, act)
		act()
		env.RunTimers()
		local steps = Take()
		seen[#seen + 1] = name .. ":" .. (steps ~= "" and " " .. steps or "")
		assert(AB.Errors(env) == "", class .. " " .. name .. ": " .. AB.Errors(env))
	end
	local Layout = K.Layout
	Step("enable joined", function() AB.Enable(env, K) end)
	local y = Layout.Get("actionbars.bar2").y
	assert(ns.Slab.CrestLive() and ns.Slab.HubShown(), class .. ": the joined crest is live and shown")
	Step("crest off", function() K.Options.Write("ActionBars", "crest", false) end)
	assert(not ns.Slab.CrestLive(), class .. ": Show the crest off takes the crest down")
	Step("crest on", function() K.Options.Write("ActionBars", "crest", true) end)
	assert(ns.Slab.CrestLive() and ns.Slab.HubShown(), class .. ": and on brings it back")
	Step("split", function() assert(Layout.Set("actionbars.bar2", "y", y + 14)) end)
	assert(ns.Slab.hub:GetParent() == ns.Slab.crest, class .. ": split, the crest stands on its element")
	Step("crest off split", function() K.Options.Write("ActionBars", "crest", false) end)
	Step("combat", function()
		env._combat = true
		env.FireEvent("PLAYER_REGEN_DISABLED")
	end)
	Step("crest on in combat", function() K.Options.Write("ActionBars", "crest", true) end)
	assert(not ns.Slab.CrestLive(), class .. ": the crest waits for combat to end")
	Step("combat ends", function()
		env._combat = false
		env.FireEvent("PLAYER_REGEN_ENABLED")
	end)
	assert(ns.Slab.CrestLive() and ns.Slab.HubShown(), class .. ": and comes up when it does")
	Step("rejoin", function() assert(Layout.Set("actionbars.bar2", "y", y)) end)
	assert(ns.Slab.hub:GetParent() ~= ns.Slab.crest, class .. ": rejoined, the crest leaves its element")
	Step("frames style", function() K.Options.Write("HudStyle", "style", "frames") end)
	assert(not ns.Slab.HubShown(), class .. ": Frames hides the crest")
	Step("medallions style", function() K.Options.Write("HudStyle", "style", "medallions") end)
	assert(ns.Slab.HubShown(), class .. ": Medallions brings it back")
	Step("disable joined", function() K.Modules.Disable("ActionBars") end)
	assert(not ns.Slab.CrestLive(), class .. ": module off takes the crest down")
	Step("enable again", function() AB.Enable(env, K) end)
	Step("split again", function() assert(Layout.Set("actionbars.bar2", "y", y + 14)) end)
	Step("disable split", function() K.Modules.Disable("ActionBars") end)
	return seen
end

-- Every class runs the same transitions; the class pieces' own work happens inside the steps.
local GOLDEN = "Tools/regression/fixtures/crest_lifecycle_order.txt"
local runs = {}
for _, class in ipairs({ "WARRIOR", "HUNTER", "SHAMAN" }) do
	runs[class] = table.concat(Run(class), "\n") .. "\n"
end
assert(runs.HUNTER == runs.WARRIOR and runs.SHAMAN == runs.WARRIOR, "every class runs the same crest transitions")
local got = runs.WARRIOR
if os.getenv("CREST_LIFECYCLE_WRITE") then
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
			error(string.format("crest lifecycle order changed at line %d:\n  pinned: %s\n  now:    %s", i, tostring(a[i]), tostring(b[i])))
		end
	end
end
print("crest lifecycle ok")
