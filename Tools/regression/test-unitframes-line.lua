-- test-unitframes-line.lua: the thin-line unit frame's settings and geometry. With Thin-line frames off (the default) every form, aura key, font, cast placement and rectangle of every frame equals a run without the new keys under both HUD styles; on under Medallions, player, target, pet and target of target resolve to the line form while focus, focus target and boss stay slabs, a plate stays a plate and Frames ignores the switch; the line target reads its own aura family, the player its plain aura keys and the cast bar leaves the frame; the line rectangles sit as Birg's places expect (a 70-unit disc centred 2 inside the outer end of a 224 x 36 band, a 2-unit health line across the lane, a 0.41 power line from the disc, the name above, the target's debuffs 38 beyond its disc on the axis; a 45-unit disc and the name under the line on a 102 x 12 band), no rectangle is stored under two keys, a top text bar shifts each one once (by hand for every line frame, with the target's debuff row tagged to follow the body and kept on the disc's axis, and through the real layout for the player and for the target, whose debuff row stays on the disc's axis), and stored power-above, detached-power and health-height values change nothing; Medallion:SetPlaque sizes the plaque and nil restores it.
local U = dofile("Tools/regression/unitframes_env.lua")

local LINED = { player = true, target = true, pet = true, targettarget = true }
local AURA_KEYS = { "auraPosition", "auraGrowth", "auraSize", "auraSpacing", "auraColumns", "auraRows", "auras", "auraFilter" }
local ELEMENTS = { "name", "health", "power", "level", "cast", "aura" }
local SIZES = { player = { 224, 36 }, target = { 224, 36 }, pet = { 102, 12 }, targettarget = { 102, 12 }, focus = { 261.25, 76 }, focustarget = { 170, 34 }, boss = { 332.5, 76.95 } }
local NEW_KEYS = { "lineAuraPosition", "lineAuraGrowth", "lineAuraSize", "lineAuraSpacing", "lineAuraColumns", "lineAuraRows" }

local env, K, ns = U.New({
	setup = function(e)
		local me = e._units.player
		me.class, me.race, me.sex = "SHAMAN", "Dwarf", 2
	end,
})
local Settings, Geometry = ns.Settings, ns.Geometry

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function near(a, b, what)
	assert(type(a) == "number" and math.abs(a - b) < 1e-6, what .. ": want " .. tostring(b) .. ", got " .. tostring(a))
end

local function rect(r, want, what)
	assert(r, what .. ": no rectangle")
	near(r.x, want[1], what .. " x")
	near(r.y, want[2], what .. " y")
	near(r.w, want[3], what .. " width")
	near(r.h, want[4], what .. " height")
end

local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

-- Dump(t) -> one line holding every plain field of a geometry table, sorted, so two runs compare as strings.
local function Dump(t)
	local keys = {}
	for key in pairs(t) do keys[#keys + 1] = tostring(key) end
	table.sort(keys)
	local out = {}
	for _, key in ipairs(keys) do
		local v = t[key]
		if type(v) == "table" then
			local fields = {}
			for field, value in pairs(v) do fields[#fields + 1] = tostring(field) .. "=" .. string.format("%.4f", tonumber(value) or 0) .. (type(value) == "boolean" and tostring(value) or "") end
			table.sort(fields)
			out[#out + 1] = key .. "{" .. table.concat(fields, ",") .. "}"
		else
			out[#out + 1] = key .. "=" .. tostring(v)
		end
	end
	return table.concat(out, " ")
end

local function Frame(kind, width, height)
	local size = SIZES[kind]
	return Geometry.Frame(Settings.Snapshot(kind), width or size[1], height or size[2], 1)
end

-- Record() -> everything the new keys could change, for every frame under the current HUD style.
local function Record()
	local out = {}
	for _, kind in ipairs(U.KINDS) do
		local parts = { "form=" .. tostring(Settings.Form(kind)), "rows=" .. tostring(Settings.AuraRows(kind)), "cast=" .. tostring(Settings.CastOnFrame(kind)) }
		for _, key in ipairs(AURA_KEYS) do
			parts[#parts + 1] = key .. "=" .. tostring(Settings.AuraKey(kind, key)) .. ":" .. tostring(Settings.Value(kind, key))
		end
		for _, element in ipairs(ELEMENTS) do
			local path, size, flags = Settings.Font(kind, element)
			parts[#parts + 1] = element .. "=" .. tostring(path) .. ":" .. string.format("%.4f", size) .. ":" .. tostring(flags)
		end
		parts[#parts + 1] = Dump(Frame(kind))
		out[kind] = table.concat(parts, " ")
	end
	return out
end

local function Same(a, b, what)
	for _, kind in ipairs(U.KINDS) do
		assert(a[kind] == b[kind], what .. ": " .. kind .. " changed\n  " .. tostring(a[kind]) .. "\n  " .. tostring(b[kind]))
	end
end

env.SetTarget(true)
env.RunTimers()
noErrors("login")

assert(Settings.defaults.lineFrames == false, "Thin-line frames is off by default")
assert(Settings.LINE and Settings.MEDAL and Settings.MEDAL.slab and Settings.MEDAL.line and Geometry.LINE, "the line kinds, the medal forms and the line geometry are exported")
for _, key in ipairs(NEW_KEYS) do
	assert(Settings.defaults.target[key] ~= nil, "the target carries its line aura key " .. key)
end

-- Off: both styles read as before the new keys existed.
local off = { medallions = Record() }
Write("lineFrames", true)
Write("lineFrames", false)
Same(off.medallions, Record(), "Medallions, switched on and off again")
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
off.frames = Record()
Write("lineFrames", true)
Same(off.frames, Record(), "Frames ignores Thin-line frames")
noErrors("Frames with Thin-line frames on")
Write("lineFrames", false)
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
do
	local saved, kept = Settings.defaults.lineFrames, {}
	Settings.defaults.lineFrames = nil
	for _, key in ipairs(NEW_KEYS) do kept[key], Settings.defaults.target[key] = Settings.defaults.target[key], nil end
	local without = Record()
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	local framesWithout = Record()
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	Settings.defaults.lineFrames = saved
	for key, value in pairs(kept) do Settings.defaults.target[key] = value end
	Same(without, off.medallions, "Medallions, off against a run without the new keys")
	Same(framesWithout, off.frames, "Frames, off against a run without the new keys")
end
for _, kind in ipairs(U.KINDS) do
	assert(Settings.Form(kind) == "slab", kind .. " is a slab while Thin-line frames is off")
end
assert(Settings.AuraRows("player") and Settings.AuraKey("target", "auraSize") == "rowsAuraSize", "off, the Medallions aura rows keep their keys")
assert(Settings.CastOnFrame("player"), "off, the player's cast bar sits on its frame")
noErrors("off")

-- Without the line renderer (ns.Line), a stored switch still draws slabs. The value is set in the saved table, with
-- no restyle, because a restyle would reach the missing renderer.
do
	local renderer = assert(ns.Line, "Line.lua loads the line renderer")
	ns.Line = nil
	Settings.Module().lineFrames = true
	for _, kind in ipairs(U.KINDS) do
		assert(Settings.Form(kind) == "slab", kind .. " stays a slab without the line renderer")
	end
	assert(Settings.CastOnFrame("player") and Settings.AuraRows("player"), "and keeps its Medallions cast bar and aura rows")
	Settings.Module().lineFrames = false
	ns.Line = renderer
end
noErrors("switch on without the renderer")

-- On under Medallions.
Write("player.medallionsAuras", true)
Write("lineFrames", true)
for _, kind in ipairs(U.KINDS) do
	local want = LINED[kind] and "line" or "slab"
	assert(Settings.Form(kind) == want, kind .. " is a " .. want .. ", got " .. tostring(Settings.Form(kind)))
	assert(Settings.Snapshot(kind).form == want and Frame(kind).form == want, kind .. "'s snapshot and geometry carry the " .. want .. " form")
end
Write("target.style", "plate")
assert(Settings.Form("target") == "plate", "a plate stays a plate under Thin-line frames")
Write("target.style", "column")
assert(Settings.Form("target") == "line", "the column style draws the line")

-- The target's line aura family; the player leaves the Medallions aura rows.
local WANT = { auraPosition = "SIDE", auraGrowth = "RIGHT_DOWN", auraSize = 35, auraSpacing = 5, auraColumns = 5, auraRows = 1 }
for key, value in pairs(WANT) do
	local name = "line" .. key:gsub("^a", "A")
	assert(Settings.AuraKey("target", key) == name, "the line target reads " .. name .. ", got " .. tostring(Settings.AuraKey("target", key)))
	assert(Settings.Value("target", key) == value, "the line target's " .. key .. " is " .. tostring(value) .. ", got " .. tostring(Settings.Value("target", key)))
end
Write("target.lineAuraSize", 30)
assert(Settings.Value("target", "auraSize") == 30, "a stored line aura size is read")
Write("target.auraSize", 40)
assert(Settings.Value("target", "auraSize") == 30, "the plain aura size the Frames target reads does not reach the line")
Write("target.lineAuraSize", 35)
assert(not Settings.AuraRows("player") and not Settings.AuraRows("target"), "the line frames leave the Medallions aura rows")
assert(Settings.Value("player", "auras") == false, "the line player reads its plain auras switch, not the Medallions rows' one")
assert(not Settings.CastOnFrame("player") and not Settings.CastOnFrame("target"), "the line frames' cast bars stay on their own elements")

-- Fonts: the line sizes, the label face for names and levels, the number role for power.
do
	local scale = K.Theme.FontScale()
	local path, size = Settings.Font("player", "name")
	assert(path == K.Widgets.LabelFace(), "the line player's name uses the label face")
	near(size, 13 * scale, "the line player's name size")
	near(select(2, Settings.Font("target", "name")), 13 * scale, "the line target's name size")
	near(select(2, Settings.Font("pet", "name")), 11 * scale, "the line pet's name size")
	near(select(2, Settings.Font("targettarget", "name")), 11 * scale, "the line target of target's name size")
	near(select(2, Settings.Font("player", "health")), 15 * scale, "the line player's health size")
	near(select(2, Settings.Font("player", "level")), 10 * scale, "the line player's level size")
	assert(Settings.Font("player", "power") == K.Tokens.Font("number"), "the line power text reads in the number role")
	near(select(2, Settings.Font("focustarget", "name")), 9 * scale, "the slab focus target keeps its mini name")
	local now = Record()
	for _, kind in ipairs({ "focus", "focustarget", "boss" }) do
		assert(now[kind] == off.medallions[kind], kind .. " stays the slab it was\n  " .. off.medallions[kind] .. "\n  " .. now[kind])
	end
end

-- Geometry of the four line frames.
Write("target.power", true)
do
	local g = Frame("player")
	rect(g.medal, { -33, -17, 70, 70 }, "player disc")
	assert(g.medalSide == "LEFT" and g.mirror == false, "the player's plaque sits on its left, unmirrored")
	rect(g.health, { 37, 17, 187, 2 }, "player health line")
	rect(g.power, { 37, 22, 187 * 0.41, 2 }, "player power line")
	rect(g.name, { 41, -3, 183, 16 }, "player name")
	assert(g.nameAuto and g.nameRoom == 183, "the player's name fits its room")
	assert(g.aura == nil and g.powerText == nil and g.healthText == nil and g.caption == nil and g.badge == nil, "the player line has no aura spot, text lane, caption or badge rectangle")
	assert(g.glass.w == 224 and g.glass.h == 36 and g.panel.w == 224 and g.panel.h == 36 and g.chrome == false, "glass and panel are the whole band")
	rect(g.marker, { 2 - 35 * Geometry.SLAB_FIT.across - 8, -17 + 35 - 35 * Geometry.SLAB_FIT.rise - 8, 16, 16 }, "player raid marker on the disc's rim")

	g = Frame("target")
	rect(g.medal, { 187, -17, 70, 70 }, "target disc")
	assert(g.medalSide == "RIGHT" and g.mirror == true, "the target is mirrored, its plaque on the right")
	rect(g.health, { 0, 17, 187, 2 }, "target health line")
	rect(g.power, { 187 - 187 * 0.41, 22, 187 * 0.41, 2 }, "target power line, from the disc")
	rect(g.name, { 0, -3, 183, 16 }, "target name")
	rect(g.aura, { 222 + 35 + 38, 18 - 35 / 2, 0, 0 }, "target debuffs, 38 beyond the disc on the axis")

	g = Frame("pet")
	rect(g.medal, { -20.5, -16.5, 45, 45 }, "pet disc")
	assert(g.medalSide == nil and g.power == nil, "the pet has no plaque and no power line")
	rect(g.health, { 24.5, 5, 77.5, 2 }, "pet health line")
	rect(g.name, { 28.5, 11, 73.5, 14 }, "pet name under the line")

	g = Frame("targettarget")
	rect(g.medal, { 77.5, -16.5, 45, 45 }, "target of target disc")
	assert(g.mirror == true and g.medalSide == nil, "the target of target is mirrored, with no plaque")
	rect(g.health, { 0, 5, 77.5, 2 }, "target of target health line")
	rect(g.name, { 0, 11, 73.5, 14 }, "target of target name under the line")

	g = Frame("player", 222, 58)
	near(g.medal.w, 70 * 1.22, "in a taller box the disc grows to 1.22 times")
	g = Frame("pet", 102, 6)
	near(g.medal.w, 45, "in a shorter box the disc keeps its size")

	assert(select(1, Geometry.Reach({ form = "line", kind = "player" })) == 33 and select(2, Geometry.Reach({ form = "line", kind = "target" })) == 33, "the line disc reaches 33 past the band's outer end")
	assert(select(1, Geometry.Reach({ form = "line", kind = "pet" })) == 20.5 and select(2, Geometry.Reach({ form = "line", kind = "targettarget" })) == 20.5, "the small disc reaches 20.5 past the band")
	assert(select(1, Geometry.Reach({ form = "slab", kind = "player" })) == 41, "the slab's reach is unchanged")
	near(select(1, Geometry.Reach({ form = "line", kind = "player" }, 58)), 70 * 1.22 / 2 - 2, "in a taller box the reach follows the grown disc")
	near(select(1, Geometry.Reach({ form = "line", kind = "pet" }, 6)), 20.5, "in a shorter box the reach keeps the disc's size")
	local s = Settings.Snapshot("target")
	local size = SIZES.target
	g = Frame("target")
	local row = s.auraColumns * s.auraSize + (s.auraColumns - 1) * s.auraSpacing
	assert(s.auras and s.auraPosition == "SIDE" and row == 195, "the line target's debuff row is five 35-unit tiles, spacing 5")
	near(select(2, Geometry.Reach(s, size[2])), g.aura.x + row - size[1], "the target's reach covers its whole debuff row")
	near(select(2, Geometry.Reach(s, size[2])), 266, "the row stands 266 past the band's outer end")
	s.auras = false
	near(select(2, Geometry.Reach(s, size[2])), 33, "with its auras off only the disc reaches past the band")
end

-- No rectangle under two keys; a top text bar shifts each once.
for kind in pairs(LINED) do
	local g = Frame(kind)
	local seen, before = {}, {}
	for key, r in pairs(g) do
		if type(r) == "table" then
			assert(not seen[r], kind .. ": " .. key .. " and " .. tostring(seen[r]) .. " share one rectangle")
			seen[r], before[key] = key, r.y
		end
	end
	if g.aura then
		assert(g.aura.follows == true and not g.aura.centred, kind .. ": the side debuff row on the line's axis is tagged to move with the body, and is not a centred block")
	end
	local shift = 16 + 4
	for key, r in pairs(g) do
		if type(r) == "table" and type(r.y) == "number" and (key ~= "aura" or r.centred or r.follows) then r.y = r.y + shift end
	end
	for key, r in pairs(g) do
		if type(r) == "table" and type(r.y) == "number" then near(r.y, before[key] + shift, kind .. " " .. key .. " after a top text bar") end
	end
	if g.aura then
		local size = Settings.Value(kind, "auraSize")
		near(g.aura.y + size / 2, g.medal.y + g.medal.h / 2, kind .. ": the debuff row stays on the disc's axis after a top text bar")
		near(g.aura.x, g.medal.x + g.medal.w + 38, kind .. ": the debuff row stays 38 beyond the drawn disc after a top text bar")
	end
end
assert(Frame("target").aura, "the line target has a side debuff row for the text-bar case to check")

-- The name switch, and the stored values the line ignores.
do
	local base = {}
	for kind in pairs(LINED) do base[kind] = Dump(Frame(kind)) end
	Write("player.powerAbove", true)
	Write("player.powerDetach", "BELOW")
	Write("player.healthHeight", 20)
	Write("target.powerAbove", true)
	Write("target.healthHeight", 12)
	for kind in pairs(LINED) do
		assert(Dump(Frame(kind)) == base[kind], kind .. ": stored power-above, detached power and health height change nothing on the line")
	end
	Write("player.name", false)
	local g = Frame("player")
	assert(g.name == nil and not g.nameAuto, "with the name off there is no name rectangle")
	Write("player.name", true)
	Write("player.powerAbove", false)
	Write("player.powerDetach", "")
	Write("player.healthHeight", 0)
	Write("target.powerAbove", false)
	Write("target.healthHeight", 0)
end

-- A text bar at the top, through the real layout: every part moves down once, together.
do
	Write("player.textBar", true)
	Write("player.textBarPlace", "TOP")
	local view = ns.Frames.Get("player").views[1]
	local g, bar = view.geometry, view.barRect
	assert(g and g.form == "line" and bar and bar.y == 0 and bar.h > 0, "the line player lays a text bar out at its top")
	near(g.medal.y + g.medal.h / 2, g.health.y + g.health.h / 2, "the disc stays centred on the health line under a text bar")
	near(g.power.y - g.health.y, 5, "the power line keeps its place under the health line")
	near(g.health.y - (g.name.y + g.name.h), 4, "the name keeps its place over the line")
	assert(g.health.y > bar.h and g.name.y >= bar.h, "the line and its name sit below the text bar")
	Write("player.textBar", false)
	Write("player.textBarPlace", "BOTTOM")
	Write("target.textBar", true)
	Write("target.textBarPlace", "TOP")
	view = ns.Frames.Get("target").views[1]
	g, bar = view.geometry, view.barRect
	local size = Settings.Value("target", "auraSize")
	assert(g and g.form == "line" and bar and bar.y == 0 and bar.h > 0 and g.aura, "the line target lays a text bar out at its top, with its side debuff row")
	near(g.aura.y + size / 2, g.medal.y + g.medal.h / 2, "the target's debuff row stays on the disc's axis under a top text bar")
	near(g.aura.x, g.medal.x + g.medal.w + 38, "the target's debuff row stays 38 beyond the drawn disc under a top text bar")
	Write("target.textBar", false)
	Write("target.textBarPlace", "BOTTOM")
end
noErrors("on")

-- The Frames style never reaches the line.
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
for _, kind in ipairs(U.KINDS) do
	assert(Settings.Form(kind) ~= "line" and Settings.Form(kind) ~= "slab", kind .. " keeps its Frames form, got " .. tostring(Settings.Form(kind)))
end
assert(Settings.AuraKey("target", "auraSize") == "auraSize" and Settings.Value("target", "auraSize") == 40, "the Frames target reads its plain aura size")
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
noErrors("Frames")

-- Medallion:SetPlaque.
do
	local root = K.Scale.Root()
	local m = K.Widgets.Medallion(root)
	m:SetSize(70, 70)
	m:Layout(70, "LEFT")
	local width, font = m.plaque:GetWidth(), select(2, m.levelText:GetFont())
	m:SetPlaque(0.4, 0.42)
	m:Layout(70, "LEFT")
	near(m.plaque:GetWidth(), K.Widgets.Snap(m, 70 * 0.4), "SetPlaque's share sizes the plaque")
	local probe = env.CreateFrame("Frame", nil, m.plaque):CreateFontString()
	K.Widgets.ApplyFont(probe, (K.Tokens.Font("number")), m.plaque:GetWidth() * 0.42, "")
	near(select(2, m.levelText:GetFont()), select(2, probe:GetFont()), "SetPlaque's font share sizes the level")
	assert(m.plaque:GetWidth() > width and select(2, m.levelText:GetFont()) > font, "the line's larger plaque holds a larger level")
	m:LowHealthStyle("player", false, true)
	near(m.plaque:GetWidth(), K.Widgets.Snap(m, 70 * 0.4), "a low-health restyle keeps the stored plaque")
	m:SetPlaque()
	m:Layout(70, "LEFT")
	near(m.plaque:GetWidth(), width, "nil restores the plaque's size")
	near(select(2, m.levelText:GetFont()), font, "nil restores the level's size")
end
noErrors("plaque")

print("ok unitframes line: settings, forms, aura family, fonts, geometry and plaque")
