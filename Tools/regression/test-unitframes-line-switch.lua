-- test-unitframes-line-switch.lua: switching Thin-line frames. A profile that logs in with the switch on draws four line frames with one disc each; switched off it draws slabs whose rectangles, disc, plaque, finish and texts equal those of a profile never switched, still with one disc per frame and every shown texture drawn (AGENTS.md's Draw on first show), and off, on, off again changes nothing more; a plate chosen while the line is on leaves no disc behind; switched in combat the frames keep their form until PLAYER_REGEN_ENABLED; the target's aura pool keeps its Medallions rows while auras are secret and changes once they are readable again.
local U = dofile("Tools/regression/unitframes_env.lua")

local LINED = { "player", "target", "pet", "targettarget" }
local UNITS = {
	target = { name = "Kodo", level = 32, health = 18250, healthMax = 36500, reaction = 2, canAttack = true },
	pet = { name = "Wolf", level = 58, health = 450, healthMax = 900, reaction = 5 },
	targettarget = { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" },
}

-- Boot(on) -> env, K, ns, counts: a profile that logs in with Thin-line frames on or off, counting the discs made per
-- parent frame.
local function Boot(on)
	local counts = {}
	local env, K, ns = U.New({
		saved = { version = 2, profiles = { Default = { UnitFrames = { enabled = true, lineFrames = on or nil } } }, characters = {} },
		before = function(_, k)
			local make = k.Widgets.Medallion
			k.Widgets.Medallion = function(parent)
				counts[parent] = (counts[parent] or 0) + 1
				return make(parent)
			end
		end,
	})
	for kind, fields in pairs(UNITS) do U.SetUnit(env, kind, fields) end
	env.SetTarget(true)
	env.RunTimers()
	return env, K, ns, counts
end

local function Fields(r)
	local out = {}
	for field, value in pairs(r) do out[#out + 1] = tostring(field) .. "=" .. (type(value) == "number" and string.format("%.4f", value) or tostring(value)) end
	table.sort(out)
	return table.concat(out, ",")
end

local function Points(region)
	local out = {}
	for i = 1, region:GetNumPoints() do
		local point, _, relative, x, y = region:GetPoint(i)
		out[#out + 1] = string.format("%s>%s:%.3f,%.3f", tostring(point), tostring(relative), x or 0, y or 0)
	end
	return table.concat(out, ";")
end

local function N(...)
	local out = {}
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		out[i] = type(v) == "number" and string.format("%.3f", v) or tostring(v)
	end
	return table.concat(out, ",")
end

-- Picture(view) -> everything a slab shows that the line could have left behind, as one string.
local function Picture(view)
	local g, parts = view.geometry, {}
	local keys = {}
	for key, r in pairs(g) do if type(r) == "table" then keys[#keys + 1] = key end end
	table.sort(keys)
	for _, key in ipairs(keys) do parts[#parts + 1] = key .. "{" .. Fields(g[key]) .. "}" end
	parts[#parts + 1] = "form=" .. tostring(view.form) .. " finish=" .. tostring(view.health.finish) .. "/" .. tostring(view.power.finish)
	local m = view.medallion
	if m and not m:IsShown() then
		parts[#parts + 1] = "disc hidden"
	elseif m then
		parts[#parts + 1] = "disc " .. N(m:IsShown()) .. " " .. Points(m) .. " " .. N(m:GetSize()) .. " plaque " .. N(m.plaque:IsShown(), m.plaque:GetSize()) .. " share " .. N(m.plaqueShare, m.plaqueFont)
		parts[#parts + 1] = "level font " .. N(m.levelText:GetFont()) .. " colour " .. N(m.levelText:GetTextColor())
		parts[#parts + 1] = "line parts " .. N((view.lineVeil and view.lineVeil:IsShown()) == true, (view.lineReadout and view.lineReadout:IsShown()) == true)
	end
	parts[#parts + 1] = "name " .. Points(view.name) .. " " .. N(view.name:GetJustifyH(), view.name:GetWidth(), view.name:GetTextColor())
	parts[#parts + 1] = "orientation " .. tostring(view.orientation)
	return table.concat(parts, " | ")
end

local function noErrors(env, K, where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

-- Undrawn(frame, into) -> the shown textures under frame with an invalid rect, which the client does not draw
-- (stubs/wow.lua models a texture anchored while it or a parent was hidden).
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(ns, where)
	for _, kind in ipairs(LINED) do
		local undrawn = Undrawn(ns.Frames.Get(kind).holder, {})
		local first = undrawn[1]
		assert(#undrawn == 0, where .. ": " .. kind .. " shows " .. #undrawn .. " textures with an invalid rect, the first "
			.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again once the slab shows them")
	end
end

local function OneDisc(ns, counts, where)
	for _, kind in ipairs(LINED) do
		local view = ns.Frames.Get(kind).views[1]
		assert((counts[view.parent] or 0) <= 1, where .. ": " .. kind .. " made " .. tostring(counts[view.parent]) .. " discs, one is enough")
	end
end

-- The reference: a profile that never switched on. Writing the switch off restyles every frame once, as the switch
-- does in the other profile, so a part laid out from what the previous layout left (a name's bound width) compares.
local plainEnv, plainK, plainNs = Boot(false)
plainK.Options.Write("UnitFrames", "lineFrames", false)
plainEnv.RunTimers()
local plain = {}
for _, kind in ipairs(LINED) do plain[kind] = Picture(plainNs.Frames.Get(kind).views[1]) end
noErrors(plainEnv, plainK, "never switched")

-- Logged in with the switch on.
local env, K, ns, counts = Boot(true)
local function View(kind) return ns.Frames.Get(kind).views[1] end
local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
for _, kind in ipairs(LINED) do
	local view = View(kind)
	assert(view.form == "line" and view.medallion and view.medallion:IsShown() and view.lineVeil:IsShown(), kind .. " logs in as a line frame with its disc")
	assert(view.health.finish == "line", kind .. "'s health bar wears the line finish")
end
OneDisc(ns, counts, "login on")
noErrors(env, K, "login on")

-- Off: the slabs of a profile never switched.
Write("lineFrames", false)
for _, kind in ipairs(LINED) do
	local now = Picture(View(kind))
	assert(now == plain[kind], kind .. " switched off differs from a profile never switched\n  never:    " .. plain[kind] .. "\n  switched: " .. now)
end
OneDisc(ns, counts, "login on, then off")
Drawn(ns, "login on, then off")
-- Off, on, off.
for _ = 1, 2 do
	Write("lineFrames", true)
	for _, kind in ipairs(LINED) do assert(View(kind).form == "line", kind .. " is a line frame again") end
	Write("lineFrames", false)
end
for _, kind in ipairs(LINED) do
	local now = Picture(View(kind))
	assert(now == plain[kind], kind .. " after off, on, off differs from a profile never switched\n  never:    " .. plain[kind] .. "\n  switched: " .. now)
end
OneDisc(ns, counts, "off, on, off")
Drawn(ns, "off, on, off")
noErrors(env, K, "switching")

-- A plate chosen while the line is on leaves no disc behind.
Write("lineFrames", true)
Write("target.style", "plate")
do
	local view = View("target")
	assert(view.form == "plate" and not view.medallion:IsShown(), "a plate after the line hides the disc")
	assert(not view.lineVeil:IsShown() and not view.lineReadout:IsShown(), "and the disc's veil and readout")
	assert(view.health.finish == nil, "the plate's bars leave the line finish")
end
Write("target.style", "column")
assert(View("target").form == "line" and View("target").medallion:IsShown(), "back to the line, the disc returns")
OneDisc(ns, counts, "plate")
noErrors(env, K, "plate")

-- In combat the switch waits for PLAYER_REGEN_ENABLED.
env.SetCombat(true)
Write("lineFrames", false)
for _, kind in ipairs(LINED) do
	local view = View(kind)
	assert(view.form == "line" and view.geometry.form == "line", kind .. " keeps its line form in combat")
end
env.SetCombat(false)
env.RunTimers()
for _, kind in ipairs(LINED) do
	local view = View(kind)
	assert(view.form == "slab" and view.geometry.form == "slab", kind .. " becomes a slab once combat ends")
end
env.SetCombat(true)
Write("lineFrames", true)
assert(View("player").form == "slab", "switched on in combat, the player stays a slab")
env.SetCombat(false)
env.RunTimers()
assert(View("player").form == "line", "and becomes a line frame once combat ends")
noErrors(env, K, "combat")

-- The target's aura pool: its Medallions rows wait while auras are secret.
Write("lineFrames", false)
local auras = View("target").auras
assert(auras and auras.style == "medallionsRows", "the slab target's auras use the Medallions rows")
env._restricted = true
Write("lineFrames", true)
assert(View("target").form == "line", "the target is a line frame while auras are secret")
assert(View("target").auras.style == "medallionsRows", "the aura pool keeps its rows while auras are secret")
env._restricted = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
assert(View("target").auras.style == "medallionsLine", "the aura pool takes the line's own style once auras are readable, got " .. tostring(View("target").auras.style))
noErrors(env, K, "aura pool")

print("ok unitframes line switch: login on then off, off on off, plate, combat, aura pool")
