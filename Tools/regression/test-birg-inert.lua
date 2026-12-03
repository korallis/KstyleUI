-- test-birg-inert.lua: the Birg work is inert until Birg is picked: on a fresh profile, each role (DPS, Tank, Healer) and Light under Medallions and under Frames leaves every bundle key at its default (Light under Medallions at the two crest values it has always written), the bundle unworn with no mark, and the files the Birg steps added (the bundle, the crest's power readout and class energy, the tray, the line frames) owning no object (frame, region, animation group or animation at any depth under UIParent and every frame, or font), no script (a HookScript on another file's frame included), no event on a frame of theirs or through the core's event dispatcher, no hooksecurefunc hook or live ticker, and no callback on the core's dispatcher beyond the three the bundle answers from load; Birg itself makes them, so the count is a real one.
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

-- The files a function comes from: its own, or, for a closure the stub made around others (HookScript's chain of the
-- script it found and the hook), theirs, at any depth.
local STUB = "Tools/regression/stubs/wow.lua"
local function Sources(fn, out, seen)
	if type(fn) ~= "function" or seen[fn] then return out end
	seen[fn] = true
	local source = Source(fn)
	if source ~= STUB then
		out[#out + 1] = source
		return out
	end
	for i = 1, 64 do
		local name, value = debug.getupvalue(fn, i)
		if not name then break end
		Sources(value, out, seen)
	end
	return out
end

local function Theirs(fn)
	for _, source in ipairs(Sources(fn, {}, {})) do
		if NEW[source] then return source end
	end
end

-- The core's callback lists (Core/Callbacks.lua, its lists upvalue): event -> { { owner, fn, dead } }.
local function Callbacks(K)
	for i = 1, 16 do
		local name, value = debug.getupvalue(K.Callbacks.Register, i)
		if not name then break end
		if name == "lists" and type(value) == "table" then return value end
	end
	error("Core/Callbacks.lua's Register holds its lists")
end

-- The callbacks the bundle answers from the moment it loads, before any pick (Bundle.lua registers them at the end of
-- the file to keep its marks): the baseline every profile has, so only a handler beyond them counts.
local LOADED = {
	["Core/Setup/Bundle.lua answers HudStyleChanged"] = true,
	["Core/Setup/Bundle.lua answers ProfileChanged"] = true,
	["Core/Setup/Bundle.lua answers SettingChanged"] = true,
}

-- What the new files own:
-- - each object they made (the stub's origin record, the first addon file up the stack): UIParent and every frame,
--   and everything under them at any depth, their regions, animation groups and animations (a group made on a
--   texture, an animation in a group on a region), and every font made (CreateFont, recorded as the environment
--   makes it);
-- - each script of theirs on any of those objects, a HookScript of theirs on another file's frame included;
-- - each event a frame of theirs listens for, and each event the core's dispatcher listens for with a handler of theirs;
-- - each hooksecurefunc hook of theirs and each live ticker of theirs (a C_Timer.After callback has run by the end of
--   the boot, as the stub runs every timer on RunTimers);
-- - each callback of theirs on the core's dispatcher (Core/Callbacks.lua) beyond the bundle's LOADED baseline.
local CHILDREN = { "_kids", "_regions", "_groups", "_anims", "_masks" }
local function Owned(env, K)
	local out, dispatchers, objects = {}, 0, 0
	local seen = {}
	local function Object(object)
		if seen[object] then return end
		seen[object] = true
		objects = objects + 1
		local origin = object._origin
		if origin and NEW[origin] then out[#out + 1] = origin .. " made a " .. tostring(object._type) end
		for name, fn in pairs(object._scripts or {}) do
			local source = Theirs(fn)
			if source then out[#out + 1] = source .. " owns " .. tostring(object._type) .. " " .. name end
		end
		for _, field in ipairs(CHILDREN) do
			for _, child in ipairs(object[field] or {}) do Object(child) end
		end
	end
	local roots = { env.UIParent }
	for _, frame in ipairs(env._frames) do roots[#roots + 1] = frame end
	for _, font in ipairs(env._madeFonts) do roots[#roots + 1] = font end
	for _, root in ipairs(roots) do Object(root) end
	for _, frame in ipairs(env._frames) do
		if frame._origin and NEW[frame._origin] then
			for event in pairs(frame._events) do out[#out + 1] = frame._origin .. " listens for " .. event end
		end
		local handlers = Dispatched(frame)
		if handlers then
			dispatchers = dispatchers + 1
			for event, fn in pairs(handlers) do
				local source = Theirs(fn)
				if source and frame._events[event] then out[#out + 1] = source .. " listens for " .. event .. " through the core" end
			end
		end
	end
	for _, hook in ipairs(env._madeHooks) do
		local source = Theirs(hook.fn)
		if source then out[#out + 1] = source .. " hooks " .. hook.name end
	end
	for _, entry in ipairs(env._auditTickers) do
		local source = not entry.ticker:IsCancelled() and Theirs(entry.fn)
		if source then out[#out + 1] = source .. " runs a ticker" end
	end
	local answered = 0
	for event, list in pairs(Callbacks(K)) do
		for _, entry in ipairs(list) do
			local source = not entry.dead and Theirs(entry.fn)
			local line = source and source .. " answers " .. event
			if line and not LOADED[line] then out[#out + 1] = line end
			answered = answered + (line and LOADED[line] and 1 or 0)
		end
	end
	assert(dispatchers > 0, "the scan reads the core dispatcher's event frames")
	assert(objects > #roots, "the scan walks the objects under the frames, got " .. objects)
	assert(answered == 3, "the scan reads the core's callbacks: the bundle answers its three from load, got " .. answered)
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
		-- Fonts and hooks hang on no frame, so the scan reads them as the environment makes them (suite_env.lua
		-- records the tickers, env._auditTickers).
		e._madeFonts, e._madeHooks = {}, {}
		local createFont, hook = e.CreateFont, e.hooksecurefunc
		e.CreateFont = function(...)
			local font = createFont(...)
			e._madeFonts[#e._madeFonts + 1] = font
			-- The stub's origin record stops at this wrapper (a Tools file), so the font takes its caller's file here:
			-- the first addon file up the stack.
			for level = 2, 40 do
				local info = debug.getinfo(level, "S")
				if not info then break end
				local file = info.source:sub(1, 1) == "@" and (info.source:sub(2):gsub("^%./", ""))
				if file and not file:find("^Tools/") then
					font._origin = file
					break
				end
			end
			return font
		end
		e.hooksecurefunc = function(a, b, c)
			local fn, name = c or b, type(a) == "string" and a or tostring(b)
			e._madeHooks[#e._madeHooks + 1] = { name = name, fn = fn }
			return hook(a, b, c)
		end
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
	local env, K = Fresh("Birg", "medallions")
	local owned = Owned(env, K)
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
		local owned = Owned(env, K)
		assert(#owned == 0, where .. ": the Birg files own nothing:\n" .. table.concat(owned, "\n"))
		cases = cases + 1
	end
end

print("birg inert ok: " .. cases .. " fresh profiles leave the bundle unworn and the Birg files owning nothing")
