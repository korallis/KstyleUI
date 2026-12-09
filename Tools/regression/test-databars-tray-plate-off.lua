-- test-databars-tray-plate-off.lua: with Tray frame off the bare dock does no plate work at all (DC-20261207-9). Across every Data Bars setting and every event the module registers, in and out of combat, nothing reaches for the plate, lays it, measures its band, marks the clock's run or touches a plate piece; switching the tray off (with a readout's new width still unpainted, in combat, or while the dock is hidden) only hides the plate, once, and switching it on while the dock is hidden still shows the plate when the dock returns.
local D = dofile("Tools/regression/databars_env.lua")
local W = D.W

local env, K, ns, game = D.New({ width = 1920, height = 1080, size = "auto", setup = D.Menus })
local Layouts, Tokens = K.Setup.Layouts, K.Tokens
local function settle() env.RunTimers() W.Settle(env) end
settle()
K.Options.Write("HudStyle", "style", "medallions")
K.Options.Write("DataBars", "strip.plates", false)
settle()
Layouts.SetTrayFramed(true)
settle()
local view, MONEY = ns.Strip.view, game.money

-- The plate's three pieces on the strip's frame, and how many show with a valid rect.
local function Pieces()
	local found = {}
	for _, region in ipairs({ view.frame:GetRegions() }) do
		local texture = region.GetTexture and region:GetTexture()
		if type(texture) == "string" and texture:find("Tray\\Plate", 1, true) then found[#found + 1] = region end
	end
	return found
end
local function Drawn()
	local drawn = 0
	for _, piece in ipairs(Pieces()) do
		if piece:IsVisible() and piece:IsRectValid() then drawn = drawn + 1 end
	end
	return drawn
end
assert(#Pieces() == 3 and Drawn() == 3, "the plate stands drawn under the tray before the sweep, drew " .. Drawn())

-- Every piece of plate work done while Watch runs: plate calls, calls on a plate piece, the band measured and the
-- clock's run marked (a band or run left as the sentinel was not touched).
local work
local function Note(what) if work then work[what] = (work[what] or 0) + 1 end end
local Reach, Wear = ns.Plate.Reach, ns.Plate.Wear
ns.Plate.Reach = function(...) Note("Plate.Reach") return Reach(...) end
ns.Plate.Wear = function(owner, first, ...) Note(first and "Plate.Wear lays" or "Plate.Wear hides") return Wear(owner, first, ...) end
for _, piece in ipairs(Pieces()) do
	for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "SetWidth", "SetHeight", "Show", "Hide", "SetShown", "SetTexCoord", "SetTexture", "SetAlpha", "SetVertexColor" }) do
		local original = piece[method]
		piece[method] = function(...) Note("piece " .. method) return original(...) end
	end
end
local BAND, RUN = -98765.25, {}
local function Watch(action)
	work = {}
	local band, run = view.bandTop, view.centreFirst
	view.bandTop, view.centreFirst = BAND, RUN
	action()
	if view.bandTop ~= BAND then Note("band measured") else view.bandTop = band end
	if view.centreFirst ~= RUN then Note("run marked") else view.centreFirst = run end
	local done = work
	work = nil
	return done
end
local function List(done)
	local out = {}
	for what, n in pairs(done) do out[#out + 1] = what .. " x" .. n end
	table.sort(out)
	return table.concat(out, ", ")
end
local function Widen() game.money = MONEY + 987654321 end
local function Restore()
	game.money = MONEY
	env.FireEvent("PLAYER_MONEY")
	Layouts.SetTrayFramed(true)
	settle()
	assert(Drawn() == 3, "the plate stands drawn again with the tray, drew " .. Drawn())
end

-- Positive controls: with the tray standing a wider readout reaches for, lays and marks the plate, and switching the
-- tray off hides it once; so the watch sees plate work when there is some.
local on = Watch(function() Widen() env.FireEvent("PLAYER_MONEY") settle() end)
assert(on["Plate.Reach"] and on["Plate.Wear lays"] and on["band measured"] and on["run marked"], "the watch sees the standing plate's work: " .. List(on))
game.money = MONEY env.FireEvent("PLAYER_MONEY") settle()

-- Switching the tray off only hides the plate, once, whatever is pending and wherever the dock is.
local function OnlyHides(label, done)
	assert((done["Plate.Wear hides"] or 0) <= 1, label .. ": hides the plate once, did " .. List(done))
	for what in pairs(done) do
		assert(what == "Plate.Wear hides" or what == "piece SetShown", label .. ": only hides the plate, did " .. List(done))
	end
	assert(Drawn() == 0, label .. ": the plate is gone, " .. Drawn() .. " pieces drawn")
end
local off = Watch(function() Layouts.SetTrayFramed(false) settle() end)
assert(off["Plate.Wear hides"] == 1, "the watch sees the plate hidden when the tray goes: " .. List(off))
OnlyHides("tray off", off)
Restore()
OnlyHides("tray off with a wider gold readout unpainted", Watch(function() Widen() Layouts.SetTrayFramed(false) settle() end))
Restore()
env.SetCombat(true)
OnlyHides("tray off in combat with a wider gold readout unpainted", Watch(function() Widen() Layouts.SetTrayFramed(false) end))
env.SetCombat(false)
Restore()
-- While the dock is hidden (the interface hidden here), with or without a readout growing meanwhile, and the dock shown
-- again out of combat or in it.
local function Hidden(combat, wider, change)
	env.UIParent:Hide()
	settle()
	change()
	settle()
	if wider then
		Widen()
		env.FireEvent("PLAYER_MONEY")
		settle()
	end
	env.SetCombat(combat)
	env.UIParent:Show()
	settle()
end
for _, combat in ipairs({ false, true }) do
	for _, wider in ipairs({ true, false }) do
		local when = (wider and ", a wider gold readout" or "") .. " and the dock shown" .. (combat and " in combat" or "")
		OnlyHides("tray off while the dock is hidden" .. when, Watch(function() Hidden(combat, wider, function() Layouts.SetTrayFramed(false) end) end))
		env.SetCombat(false)
		Restore()
		Layouts.SetTrayFramed(false)
		settle()
		Hidden(combat, wider, function() Layouts.SetTrayFramed(true) end)
		assert(Drawn() == 3, "tray on while the dock is hidden" .. when .. ": the plate is drawn, drew " .. Drawn())
		env.SetCombat(false)
		Restore()
	end
end

-- A value other than the setting's own for every row type the Data Bars page has; a row this cannot vary fails the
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
		local glass = Tokens.Texture("barGlass")
		return value ~= glass and glass or Tokens.Texture("barFlat")
	end
	if kind == "text" then return value == "Ab" and "Cd" or "Ab" end
	if kind == "order" and #value > 1 then
		local swapped = {}
		for i, entry in ipairs(value) do swapped[i] = entry end
		swapped[1], swapped[2] = value[2], value[1]
		return swapped
	end
	return nil
end
-- The player knows a travel spell (as the parity tests' fixture does), so the click rows have a choice besides their own.
K.Travel.Read = function() return { { { kind = "spell", id = 556, name = "Astral Recall" } }, {} } end
local rows = {}
for _, row in ipairs(K.Options.Get("DataBars")) do
	if row.key and row.type then rows[#rows + 1] = row end
end
assert(#rows > 200, "the sweep reads the Data Bars page's rows, found " .. #rows)
local events = {}
for _, frame in ipairs(env._frames) do
	for event, units in pairs(frame._events) do
		if event ~= "PLAYER_REGEN_DISABLED" and event ~= "PLAYER_REGEN_ENABLED" and not events[event] then events[event] = units end
	end
end
local names = {}
for event in pairs(events) do names[#names + 1] = event end
table.sort(names)
assert(#names > 10, "the sweep reads the events the Data Bars module registers, found " .. #names)

-- With the tray off: every setting, every event, a caption relayout, a full repaint and leaving combat do no plate work.
local function None(label, action)
	local done = Watch(action)
	assert(next(done) == nil, label .. " with Tray frame off does plate work: " .. List(done))
end
Layouts.SetTrayFramed(false)
settle()
for _, combat in ipairs({ false, true }) do
	env.SetCombat(combat)
	local tag = combat and " in combat" or ""
	for _, row in ipairs(rows) do
		local value = K.Options.Read("DataBars", row.key)
		local other = Other(row, value)
		assert(other ~= nil, "the sweep can vary " .. row.key .. " (" .. row.type .. ")")
		None("setting " .. row.key .. tag, function()
			K.Options.Write("DataBars", row.key, other)
			settle()
			K.Options.Write("DataBars", row.key, value)
			settle()
		end)
	end
	for _, event in ipairs(names) do
		local units = events[event]
		None("event " .. event .. tag, function()
			if type(units) == "table" then env.FireEvent(event, units[1]) else env.FireEvent(event) end
			settle()
		end)
	end
	None("a wider gold readout" .. tag, function() Widen() env.FireEvent("PLAYER_MONEY") settle() game.money = MONEY env.FireEvent("PLAYER_MONEY") settle() end)
	None("rested XP on and off" .. tag, function()
		game.rested = 45000
		env.FireEvent("UPDATE_EXHAUSTION")
		settle()
		game.rested = 0
		env.FireEvent("UPDATE_EXHAUSTION")
		settle()
	end)
	None("a full repaint" .. tag, function() ns.Strip.Refresh() settle() end)
end
None("leaving combat", function() env.SetCombat(false) settle() end)
Restore()

assert(#env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(env._errors[1]))
print(string.format("ok databars tray plate off (%d settings, %d events)", #rows, #names))
