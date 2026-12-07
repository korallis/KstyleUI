-- test-cooldowns-tray-off.lua: once Tray frame is switched off the tray it built does no work (DC-20261207-9): across every Cooldowns setting and every event the module registers, in and out of combat, nothing sizes, anchors, shows, hides or layers the hidden tray, its body, its inlay or its statues, and switching the tray on again still draws all of it.
local C = dofile("Tools/regression/cooldowns_env.lua")
local W = dofile("Tools/regression/widget_env.lua")
local U = C.CATEGORY.Utility

-- Ten known utility spells, 2004 to 2011 added to C.Sample's 2001 and 2002.
local sample = C.Sample()
for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = U } end
local saved = {
	version = 42,
	profiles = { Default = { Cooldowns = { enabled = true, path = "mirror", utility = { onlyCooling = true, frame = true, columns = 8, rows = 1, growth = "left" } } } },
	characters = {},
}
local env, K, ns = C.New({ saved = saved, cooldowns = sample, setup = function(e) C.Game(e) end })
local function settle() env.RunTimers() W.Settle(env) env.RunTimers() end
settle()

local tray = ns.Mirror.Row("utility").tray
assert(tray and tray:IsShown() and tray.caps, "the tray stands with its statues before the sweep")
local parts = { tray, tray.inlay, tray.caps[1], tray.caps[2] }
for _, piece in ipairs(tray.body) do parts[#parts + 1] = piece end
local function Drawn()
	local drawn = 0
	for i = 2, #parts do
		if parts[i]:IsVisible() and parts[i]:IsRectValid() then drawn = drawn + 1 end
	end
	return drawn
end
assert(Drawn() == 6, "the tray's body, inlay and statues are drawn, drew " .. Drawn())

-- Every call made on the tray or one of its pieces while Watch runs.
local work
for _, part in ipairs(parts) do
	for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "SetWidth", "SetHeight", "Show", "Hide", "SetShown", "SetFrameLevel", "SetTexCoord", "SetTexture", "SetAlpha", "SetVertexColor" }) do
		local original = part[method]
		if original then
			part[method] = function(...)
				if work then work[method] = (work[method] or 0) + 1 end
				return original(...)
			end
		end
	end
end
local function Watch(action)
	work = {}
	action()
	local done = work
	work = nil
	return done
end
local function List(done)
	local out = {}
	for method, n in pairs(done) do out[#out + 1] = method .. " x" .. n end
	table.sort(out)
	return table.concat(out, ", ")
end
local function Write(key, value) K.Options.Write("Cooldowns", key, value) settle() end

-- Positive control: with the tray standing, a bigger icon lays the tray again, so the watch sees tray work.
local size = K.Options.Read("Cooldowns", "utility.size")
local standing = Watch(function() Write("utility.size", size + 4) Write("utility.size", size) end)
assert(next(standing) ~= nil, "the watch sees the standing tray laid again for a bigger icon")
Write("utility.frame", false)
assert(not tray:IsShown() and Drawn() == 0, "Tray frame off hides the tray")

-- A value other than the setting's own for every row type the Cooldowns page has; a row this cannot vary fails the
-- test, so a new row type is swept too.
local function Other(row, value)
	local kind = row.type
	if kind == "toggle" then return not value end
	if kind == "slider" then
		local step = row.step or 1
		return value + step <= row.max and value + step or value - step
	end
	if kind == "dropdown" or kind == "segmented" or kind == "pictures" then
		local options = type(row.options) == "function" and row.options() or row.options
		for _, option in ipairs(options or {}) do
			local choice = option.value
			if choice == nil then choice = option[1] end
			if choice ~= value then return choice end
		end
		return nil
	end
	if kind == "color" then return { r = 1 - (value.r or 0), g = value.g, b = value.b, a = value.a } end
	if kind == "texture" then
		local glass = K.Tokens.Texture("barGlass")
		return value ~= glass and glass or K.Tokens.Texture("barFlat")
	end
	if kind == "text" then return value == "Ab" and "Cd" or "Ab" end
	return nil
end
local rows = {}
for _, row in ipairs(K.Options.Get("Cooldowns")) do
	if row.key and row.type and row.key ~= "utility.frame" then rows[#rows + 1] = row end
end
assert(#rows > 100, "the sweep reads the Cooldowns page's rows, found " .. #rows)
local events = {}
for _, frame in ipairs(env._frames) do
	for event, units in pairs(frame._events) do
		if event ~= "PLAYER_REGEN_DISABLED" and event ~= "PLAYER_REGEN_ENABLED" and not events[event] then events[event] = units end
	end
end
local names = {}
for event in pairs(events) do names[#names + 1] = event end
table.sort(names)
assert(#names > 5, "the sweep reads the events the Cooldowns module registers, found " .. #names)

local function None(label, action)
	local done = Watch(action)
	assert(next(done) == nil, label .. " with Tray frame off works on the hidden tray: " .. List(done))
end
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	local tag = combat and " in combat" or ""
	for _, row in ipairs(rows) do
		local value = K.Options.Read("Cooldowns", row.key)
		local other = Other(row, value)
		assert(other ~= nil, "the sweep can vary " .. row.key .. " (" .. row.type .. ")")
		None("setting " .. row.key .. tag, function() Write(row.key, other) Write(row.key, value) end)
	end
	for _, event in ipairs(names) do
		local units = events[event]
		None("event " .. event .. tag, function()
			if type(units) == "table" then env.FireEvent(event, units[1]) else env.FireEvent(event) end
			settle()
		end)
	end
end
None("leaving combat", function() env.SetCombat(false) settle() end)

-- On again, the tray and all its pieces draw.
Write("utility.frame", true)
assert(tray:IsShown() and Drawn() == 6, "Tray frame on again draws the tray's body, inlay and statues, drew " .. Drawn())

assert(#env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(env._errors[1]))
print(string.format("ok cooldowns tray off (%d settings, %d events)", #rows, #names))
