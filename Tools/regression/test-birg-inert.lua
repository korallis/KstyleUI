-- test-birg-inert.lua: the Birg work is inert until Birg is picked: on a fresh profile, each role (DPS, Tank, Healer) and Light under Medallions and under Frames leaves every bundle key at its default (Light under Medallions at the two crest values it has always written), the bundle unworn with no mark, and the files the Birg steps added (the bundle, the crest's power readout and class energy, the tray, the line frames) owning no frame, texture, font string, animation, script or event, on a frame of theirs or through the core's event dispatcher; Birg itself makes them, so the count is a real one.
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")

local NEW = {}
for file in pairs(Birg.SECRET_NEW_FILES) do NEW[file] = true end

local function Source(fn)
	local source = debug.getinfo(fn, "S").source
	return (source:gsub("^@", ""):gsub("^%./", ""))
end

-- The handlers the core's event dispatcher (Core/Events.lua) holds for the event frame it made, read from that frame's
-- OnEvent closure: event -> handler.
local function Dispatched(frame)
	local script = frame._scripts.OnEvent
	if type(script) ~= "function" or Source(script) ~= "Core/Events.lua" then return nil end
	for i = 1, 16 do
		local name, value = debug.getupvalue(script, i)
		if not name then break end
		if name == "handlers" and type(value) == "table" then return value end
	end
	error("Core/Events.lua's OnEvent closure holds its handlers")
end

-- What the new files own: each object they made, frames and the regions, animation groups and animations on any
-- frame, UIParent included (the stub's origin record, the first addon file up the stack); each script whose function they define; each
-- event a frame of theirs listens for; and each event the core's dispatcher listens for with a handler of theirs.
local function Owned(env)
	local out, dispatchers = {}, 0
	local function Object(object)
		local origin = object._origin
		if origin and NEW[origin] then out[#out + 1] = origin .. " made a " .. tostring(object._type) end
		for name, fn in pairs(object._scripts or {}) do
			if type(fn) == "function" and NEW[Source(fn)] then out[#out + 1] = Source(fn) .. " owns " .. tostring(object._type) .. " " .. name end
		end
	end
	local frames = { env.UIParent }
	for _, frame in ipairs(env._frames) do frames[#frames + 1] = frame end
	for _, frame in ipairs(frames) do
		Object(frame)
		if frame._origin and NEW[frame._origin] then
			for event in pairs(frame._events) do out[#out + 1] = frame._origin .. " listens for " .. event end
		end
		for _, list in ipairs({ frame._regions, frame._groups, frame._anims }) do
			for _, object in ipairs(list or {}) do
				Object(object)
				for _, animation in ipairs(object._anims or {}) do Object(animation) end
			end
		end
		local handlers = Dispatched(frame)
		if handlers then
			dispatchers = dispatchers + 1
			for event, fn in pairs(handlers) do
				if type(fn) == "function" and NEW[Source(fn)] and frame._events[event] then out[#out + 1] = Source(fn) .. " listens for " .. event .. " through the core" end
			end
		end
	end
	assert(dispatchers > 0, "the scan reads the core dispatcher's event frames")
	table.sort(out)
	return out
end

local function Fresh(layout, style)
	local edit = { saved = {}, active = 1 }
	local env, K = Suite.New(nil, 1920, 1080, function(e)
		e.SetQuiet(true)
		e.SetCallLog(false)
		e._trackOrigin = true
		EditModeFake.Install(e, edit)
	end)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, style
	if layout == "Light" then
		choice.light, choice.layout = true, "DPS"
		for name in pairs(choice.modules) do choice.modules[name] = name == "ActionBars" end
	end
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout .. " under " .. style)
	env.RunTimers()
	assert(#env._errors == 0 and K.ErrorCount() == 0, layout .. " under " .. style .. ": the addon raised " .. tostring(env._errors[1]))
	return env, K
end

-- The positive control: Birg makes the pieces the count looks for.
do
	local env = Fresh("Birg", "medallions")
	local owned = Owned(env)
	assert(#owned > 0, "Birg under Medallions makes objects from its new files, so the count sees them")
end

local LIGHT = { ["ActionBars.slab"] = false, ["Crest.placement"] = "free" }
local cases = 0
for _, layout in ipairs({ "DPS", "Tank", "Healer", "Light" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		local where = layout .. " under " .. style
		local env, K = Fresh(layout, style)
		local Bundle = K.Setup.Bundle
		local saved = K.Store.Module("Bundle")
		assert(Bundle.Applied() == "" and saved.pending == "" and saved.suspended == "", where .. ": the bundle is not worn, owed or suspended")
		assert(next(saved.marks) == nil, where .. ": the bundle leaves no mark")
		-- Light under Medallions frees the crest from the slab itself (Core/Setup/Setup.lua, since the Light card, before
		-- Birg): two of its keys are bundle rows too, at the values Light has always written.
		local own = layout == "Light" and style == "medallions" and LIGHT or {}
		for _, row in ipairs(Bundle.ROWS.Birg) do
			local ok, _, default = Bundle.Check(row)
			local id = row.section .. "." .. row.key
			local expected = own[id]
			if expected == nil then expected = default end
			assert(ok, where .. ": " .. id .. " passes the skip checks")
			assert(K.Options.Equal(K.Options.Read(row.section, row.key), expected), where .. ": " .. id .. " stays at " .. tostring(expected))
		end
		local owned = Owned(env)
		assert(#owned == 0, where .. ": the Birg files own nothing:\n" .. table.concat(owned, "\n"))
		cases = cases + 1
	end
end

print("birg inert ok: " .. cases .. " fresh profiles leave the bundle unworn and the Birg files owning nothing")
