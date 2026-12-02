-- test-unitframes-line-auras.lua: the thin-line frames' auras, threat glow, totems, dispel overlay, settings preview and settings rows. The line target's debuff row reads the line aura keys (lineAuraSize and the rest), not the plain ones, starts 38 units outside the disc centred on the axis, grows right in five 35-unit tiles, and has its own tile pool (medallionsLine), so a crest-fan slab's forged tiles are never reused on the line and come back when the line goes; no aura slot gets an OnShow or OnHide hook. The threat glow is a round halo on the disc, drawn on first show, and the slab's nine-slice glow returns when the line goes; the threat percent stays off the 2-unit line. The totem row clears the player's disc, and the dispel overlay stays off as on the slab. The settings preview draws the disc's percent, veil, badge and ink with sample values, the round glow inside the pane, and the pet's cast under its disc. Thin-line frames shows under Medallions, Target health on the badge only while it is on, and a line frame hides the rows it does not draw, the power text's font rows among them.
local U = dofile("Tools/regression/unitframes_env.lua")
local Scene = dofile("Tools/render/scene.lua")

local TARGET = { name = "Kodo", level = 32, health = 18250, healthMax = 36500, reaction = 2, canAttack = true, threatOn = 3 }

local function Boot(extra)
	local saved = { enabled = true, lineFrames = true }
	for key, value in pairs(extra or {}) do saved[key] = value end
	local env, K, ns = U.New({ saved = { version = 2, characters = {}, profiles = { Default = { UnitFrames = saved } } } })
	local fields = {}
	for key, value in pairs(TARGET) do fields[key] = value end
	U.SetUnit(env, "target", fields)
	U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 450, healthMax = 900, reaction = 5 })
	env.SetTarget(true)
	env.RunTimers()
	return env, K, ns
end

local function noErrors(env, K, where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function near(a, b, eps)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6)
end

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local env, K, ns = Boot()
local Settings, Snap = ns.Settings, K.Widgets.Snap
local function View(kind) return ns.Frames.Get(kind).views[1] end
local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end
noErrors(env, K, "login")

-- The target's debuff row: the line family's keys.
local target = View("target")
assert(target.form == "line", "the target logs in as a line frame")
for key, want in pairs({ auraPosition = "SIDE", auraGrowth = "RIGHT_DOWN", auraSize = 35, auraSpacing = 5, auraColumns = 5, auraRows = 1 }) do
	local line = "line" .. key:gsub("^a", "A")
	assert(Settings.AuraKey("target", key) == line, key .. " reads " .. line .. " on the line target, got " .. tostring(Settings.AuraKey("target", key)))
	assert(Settings.Value("target", key) == want, key .. " is " .. tostring(want) .. " on the line target, got " .. tostring(Settings.Value("target", key)))
end
Write("target.auraSize", 20)
Write("target.auraColumns", 2)
assert(Settings.Value("target", "auraSize") == 35 and Settings.Value("target", "auraColumns") == 5, "the plain aura keys the Frames target reads do not reach the line target")
Write("target.auraSize", K.Options.Default("UnitFrames", "target.auraSize"))
Write("target.auraColumns", K.Options.Default("UnitFrames", "target.auraColumns"))
Write("target.lineAuraSize", 30)
assert(Settings.Value("target", "auraSize") == 30, "a saved line aura size wins")
Write("target.lineAuraSize", 35)

-- Its place: 38 units outside the disc, centred on the axis, growing right.
do
	local g, a = target.geometry, target.auras
	assert(a and a.container and a.style == "medallionsLine", "the line target's auras use their own pool, got " .. tostring(a and a.style))
	-- The disc and the row are each snapped to whole pixels on their own, so they may differ by one unit.
	local px = 1 + K.Widgets.Border(a.host)
	local disc = target.medallion
	assert(near(a.host:GetLeft() - disc:GetRight(), 38, px), "the row starts 38 units outside the disc, got " .. tostring(a.host:GetLeft() - disc:GetRight()))
	local _, discMiddle = disc:GetCenter()
	local size = Snap(a.host, 35)
	assert(near(a.host:GetTop() - size / 2, discMiddle, px), "the row is centred on the axis through the disc")
	local _, buttonMiddle = target.button:GetCenter()
	assert(near(discMiddle, buttonMiddle, px), "and the disc on the box's middle")
	local c = a.container
	local directions = env.AnchorUtil.FlowDirection
	assert(c._anchor == "TOPLEFT" and c._growth[1] == directions.Right and c._growth[2] == directions.Down, "the row grows right from its top left")
	assert(near(c._line, 5 * Snap(a.host, 35) + 4 * Snap(a.host, 5), px), "five 35-unit tiles 5 apart in a row, got " .. tostring(c._line))
	assert(g.aura.follows, "the row follows the body under a text bar")
	for _, entry in ipairs(a.buttons) do
		assert(entry.slab == nil, "a line target's tile is the plain tile, not the slab's forged one")
	end
end
noErrors(env, K, "debuff row")

-- No OnShow or OnHide on an engine aura slot (AGENTS.md).
for _, c in ipairs(env._containers) do
	for _, group in pairs(c._groups) do
		for _, button in ipairs(group.buttons) do
			assert(button._scripts.OnShow == nil and button._scripts.OnHide == nil, "no OnShow or OnHide script on an aura slot")
		end
	end
	for _, slot in pairs(c._slots or {}) do
		assert(slot.frame._scripts.OnShow == nil and slot.frame._scripts.OnHide == nil, "no OnShow or OnHide script on an aura slot")
	end
end

-- The threat glow: a round halo on the disc.
do
	local g = target.geometry
	assert(target.glowRound and target.halo and target.halo:IsShown(), "the line's threat glow is a round halo")
	for _, piece in ipairs(target.glow) do assert(not piece:IsShown(), "the slab's nine-slice glow hides on the line") end
	local point, relative, relativePoint, x, y = target.glowFrame:GetPoint(1)
	assert(point == "CENTER" and relative == target.parent and relativePoint == "TOPLEFT", "the halo centres on the disc")
	assert(near(x, Snap(target.parent, g.medal.x + g.medal.w / 2)) and near(y, -Snap(target.parent, g.medal.y + g.medal.h / 2)), "at the disc's centre")
	local w, h = target.glowFrame:GetSize()
	assert(near(w, Snap(target.parent, g.medal.w * 1.7)) and near(h, w), "1.7 times the disc across, got " .. tostring(w))
	assert(target.glowFrame:IsShown(), "the player has threat on the target, so the glow shows")
	local r, gg, b = K.Theme.ThreatColor(3)
	local hr, hg, hb, ha = target.halo:GetVertexColor()
	assert(near(hr, r) and near(hg, gg) and near(hb, b) and near(ha, 0.9), "the halo takes the threat colour")
	assert(target.halo:IsRectValid(), "the halo is drawn")
end
-- The threat percent stays off the line, as a sample shows.
Write("target.threatPercent", true)
ns.Indicators.ThreatText(target, nil, 87)
assert(not (target.threatText and target.threatText:IsShown()), "no threat percent on the 2-unit line")
noErrors(env, K, "glow")

-- Drawn on first show: the target lost, then acquired while the player has threat on it.
U.SetUnit(env, "target", nil)
env.SetTarget(false)
env.RunTimers()
assert(not target.button:IsVisible(), "the target frame hides with no target")
Write("target.healthText", "percent")
Write("target.healthText", "both")
local fields = {}
for key, value in pairs(TARGET) do fields[key] = value end
U.SetUnit(env, "target", fields)
env.SetTarget(true)
env.RunTimers()
do
	local undrawn = Undrawn(ns.Frames.Get("target").holder, {})
	assert(target.glowFrame:IsVisible() and target.halo:IsVisible(), "the halo shows on the reacquired target")
	assert(target.halo:IsRectValid(), "the halo laid out while hidden is drawn when the glow shows")
	assert(#undrawn == 0, #undrawn .. " shown textures are not drawn on the reacquired target, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or undrawn[1]:GetAtlas())))
end
-- The frame shows with no threat and is laid out again, so the halo is anchored while its glow is hidden; threat
-- then starts and the glow shows the halo drawn.
env._units.target.threatOn = nil
env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "target")
assert(target.button:IsVisible() and not target.glowFrame:IsShown(), "no threat, no glow")
Write("target.healthText", "percent")
Write("target.healthText", "both")
env._units.target.threatOn = 3
env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "target")
assert(target.glowFrame:IsShown() and target.halo:IsVisible(), "threat on the shown target lights the halo")
assert(target.halo:IsRectValid(), "the halo laid out while its glow was hidden is drawn when the glow shows")
noErrors(env, K, "first show")

-- Totems clear the player's disc; the dispel overlay stays off.
do
	local uf, player = ns.Frames.Get("player"), View("player")
	assert(player.form == "line", "the player is a line frame")
	Write("player.totemPosition", "LEFT")
	local row = ns.Totems.Row(uf.holder)
	ns.Totems.Place(row, uf.holder, player.geometry)
	local _, _, _, x = row:GetPoint(1)
	local reach = -player.geometry.medal.x
	assert(reach > 0, "the player's disc stands out past the box's outer end")
	assert(near(x, -(Snap(uf.holder, 4) + Snap(uf.holder, reach))), "the totems sit 4 units outside the disc, got " .. tostring(x))
	-- Above or below the 36-unit box, the row clears the disc that stands out past its top and bottom.
	local g = player.geometry
	local over = -g.medal.y
	assert(over > 0 and near(g.medal.y + g.medal.h - uf.holder:GetHeight(), over), "the disc stands out past the box's top and bottom")
	for side, sign in pairs({ ABOVE = 1, BELOW = -1 }) do
		Write("player.totemPosition", side)
		ns.Totems.Place(row, uf.holder, g)
		local _, _, _, _, y = row:GetPoint(1)
		assert(near(y, sign * (Snap(uf.holder, 4) + Snap(uf.holder, over))), side .. ": the totems sit 4 units outside the disc, got " .. tostring(y))
	end
	Write("player.totemPosition", "RIGHT")
	Write("player.dispelOverlay", "health")
	Write("player.dispelIcon", "TOPLEFT")
	local d = player.dispel
	assert(not (d and (d.parts.health:IsShown() or d.parts.mark:IsShown())), "no dispel overlay on the line, as on the slab")
	Write("player.dispelOverlay", "")
	Write("player.dispelIcon", "")
end
noErrors(env, K, "totems and dispel")

-- Settings rows.
local function Row(key) return assert(K.Options.Row("UnitFrames", key), "no settings row for " .. key) end
local settings = K.Store.Module("UnitFrames")
assert(Row("lineFrames").type == "toggle" and Row("lineTargetHealth").type == "toggle", "Thin-line frames and Target health on the badge are switches")
assert(Settings.defaults.lineFrames == false and Settings.defaults.lineTargetHealth == true, "the line is off by default and its target badge shows health")
assert(Row("lineFrames").showWhen(settings) == true, "Thin-line frames shows under Medallions")
assert(Row("lineTargetHealth").showWhen(settings) == true, "Target health on the badge shows while Thin-line frames is on")
settings.edit = "target"
local function Shown(key) return Row(key).showWhen(settings) == true end
for _, key in ipairs({ "lineAuraSize", "lineAuraSpacing", "lineAuraColumns", "lineAuraRows", "lineAuraGrowth", "lineAuraPosition", "healthText", "power" }) do
	assert(Shown("target." .. key), "the line target shows target." .. key)
end
Write("target.power", true)
for _, key in ipairs({ "rowsAuraSize", "auraSize", "slabAuraSize", "healthOrientation", "powerOrientation", "powerText", "powerTextAlign", "powerTextColor", "powerSeparate",
	"absorbBar", "healthHeight", "threatPercent", "threatPercentPosition", "slabThreatPercentPosition", "threatPercentColor", "powerAbove", "powerDetach" }) do
	assert(not Shown("target." .. key), "the line target hides target." .. key .. ", which it does not draw")
end
-- The line hides both power text regions, so the power text's font rows go with them; the other texts keep theirs.
for _, key in ipairs({ "font", "size", "outline", "x", "y" }) do
	assert(not Shown("target.fonts.power." .. key), "the line target hides target.fonts.power." .. key .. ", which it does not draw")
	assert(Shown("target.fonts.health." .. key) and Shown("target.fonts.name." .. key), "the line target keeps the health and name text's " .. key .. " row")
end
settings.edit = "player"
for _, key in ipairs({ "dispelOverlay", "dispelEdge", "dispelIcon" }) do
	assert(not Shown("player." .. key), "the line player hides player." .. key)
end
Write("lineTargetHealth", false)
Write("lineFrames", false)
assert(Row("lineTargetHealth").showWhen(settings) == false, "Target health on the badge hides while Thin-line frames is off")
settings.edit = "target"
for _, key in ipairs({ "healthOrientation", "powerText", "threatPercent", "absorbBar", "rowsAuraSize", "fonts.power.font", "fonts.power.size", "fonts.power.outline", "fonts.power.x", "fonts.power.y" }) do
	assert(Shown("target." .. key), "the slab target shows target." .. key .. " again")
end
for _, key in ipairs({ "lineAuraSize", "healthHeight" }) do
	assert(not Shown("target." .. key), "the slab target hides target." .. key)
end
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(Row("lineFrames").showWhen(settings) == false, "Thin-line frames hides under Frames, which never draws it")
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
Write("target.threatPercent", false)
Write("lineTargetHealth", true)

-- Switching the line off brings the slab's glow back.
do
	assert(target.form == "slab" and not target.glowRound and not target.halo:IsShown(), "the slab target has no halo")
	local shown = 0
	for _, piece in ipairs(target.glow) do if piece:IsShown() then shown = shown + 1 end end
	assert(shown == #target.glow, "the slab's nine-slice glow shows again")
	assert(target.glowFrame:GetNumPoints() == 2, "the glow wraps the slab again")
end
noErrors(env, K, "rows")

-- The settings preview.
Write("lineFrames", true)
Write("edit", "target")
Write("target.threatPercent", true)
local pane = env.CreateFrame("Frame", nil, K.Scale.Root())
pane:SetSize(560, 300)
pane:SetPoint("CENTER")
local preview = K.Options.Preview("UnitFrames")(pane)
preview:Refresh()
do
	local view = preview.views.target
	assert(view.form == "line" and view.medallion:IsShown(), "the preview draws the line target with its disc")
	assert(U.Shown(env, view.lineReadout) == "56" and view.lineReadout:GetAlpha() == 1, "the sample's 2240 of 4020 reads 56 on the disc, got " .. tostring(U.Shown(env, view.lineReadout)))
	assert((view.lineReadout:GetFont()) == K.Tokens.Font("number"), "in the number face")
	assert(near(view.lineVeil:GetAlpha(), 0.62), "and the veil dims the hurt portrait")
	assert(view.medallion.levelText:GetText() == "2.2K", "the target's badge shows its health, got " .. tostring(view.medallion.levelText:GetText()))
	local r, g, b = view.medallion.levelText:GetTextColor()
	local gr, gg, gb = K.Tokens.Color("gilt")
	assert(near(r, gr) and near(g, gg) and near(b, gb), "in gilt")
	local hr, hg, hb = K.Tokens.Color("nameHostile")
	local nr, ng, nb = view.name:GetTextColor()
	assert(near(nr, hr) and near(ng, hg) and near(nb, hb), "the hostile sample's name takes the hostile ink")
	r, g, b = view.lineReadout:GetTextColor()
	assert(near(r, hr) and near(g, hg) and near(b, hb), "and so does the disc's percent")
	assert(view.glowRound and view.glowFrame:IsShown() and view.halo:IsShown(), "the sample threat glows round on the disc")
	-- The fit takes in the halo, which reaches past the disc, so a short pane does not clip its top (without it, 10 units at 120 high).
	pane:SetHeight(120)
	preview:Refresh()
	local halo, box = { Scene.Rect(env, view.halo) }, { Scene.Rect(env, pane) }
	assert(halo[1] >= box[1] - 0.5 and halo[2] >= box[2] - 0.5 and halo[1] + halo[3] <= box[1] + box[3] + 0.5 and halo[2] + halo[4] <= box[2] + box[4] + 0.5,
		string.format("the halo (%.1f,%.1f %.1fx%.1f) lies inside the pane (%.1f,%.1f %.1fx%.1f)", halo[1], halo[2], halo[3], halo[4], box[1], box[2], box[3], box[4]))
	pane:SetHeight(300)
	preview:Refresh()
	assert(not (view.threatText and view.threatText:IsShown()), "the preview shows no threat percent on the line")
end
-- A custom name colour holds over the line's ink in the preview, as it does on the live frame.
Write("target.fonts.name.colorMode", "custom")
Write("target.fonts.name.color", { r = 0, g = 1, b = 0 })
preview:Refresh()
do
	local r, g, b = preview.views.target.name:GetTextColor()
	assert(near(r, 0) and near(g, 1) and near(b, 0), "the preview keeps the configured green name, got " .. tostring(r) .. " " .. tostring(g) .. " " .. tostring(b))
end
Write("target.fonts.name.colorMode", "")
Write("lineTargetHealth", false)
preview:Refresh()
assert(tostring(preview.views.target.medallion.levelText:GetText()) == "61", "with Target health on the badge off the preview's badge shows the level")
Write("target.healthText", "none")
preview:Refresh()
assert(preview.views.target.lineReadout:GetAlpha() == 0 and preview.views.target.lineVeil:GetAlpha() == 0, "a health text of None clears the disc in the preview")
Write("target.healthText", "both")
Write("edit", "player")
preview:Refresh()
do
	local view = preview.views.player
	local r, g, b = K.Theme.ClassColorForWidget(K.Theme.Class())
	local nr, ng, nb = view.name:GetTextColor()
	assert(view.form == "line" and near(nr, r) and near(ng, g) and near(nb, b), "the player's own name takes the class colour")
	assert(tostring(view.medallion.levelText:GetText()) == "60", "the player's badge shows the level")
end
Write("edit", "pet")
Write("pet.castbar", true)
preview:Refresh()
do
	local view, cb = preview.views.pet, preview.casts.pet
	assert(view.form == "line" and cb and cb.frame:IsShown(), "the preview draws the line pet's cast bar")
	local _, _, _, _, y = cb.frame:GetPoint(1)
	local g = view.geometry
	assert(-y >= g.medal.y + g.medal.h, "under the pet's disc, not over it: " .. tostring(-y))
end
-- Slabs never reach the line renderer's sample painter, so the preview opens while the renderer is missing.
Write("lineFrames", false)
Write("edit", "target")
do
	local renderer = ns.Line
	ns.Line = setmetatable({ Sample = function() error("the preview painted a slab with the line sample") end }, { __index = renderer })
	local ok, err = pcall(preview.Refresh, preview)
	ns.Line = renderer
	assert(ok, tostring(err))
	assert(preview.views.target.form == "slab", "the preview draws the slab target")
end
Write("lineFrames", true)
preview:Refresh()
noErrors(env, K, "preview")

-- A crest-fan slab target dresses its tiles in the forged slab; the line never reuses them.
do
	local fanEnv, fanK, fanNs = Boot({ lineFrames = false, auraLayout = "fan" })
	local view = fanNs.Frames.Get("target").views[1]
	local slabPool = view.auras.container
	assert(view.form == "slab" and view.auras.style == "medallions", "the fan's slab target uses the Medallions pool")
	local forged = false
	for _, entry in ipairs(view.auras.buttons) do forged = forged or entry.slab ~= nil end
	assert(forged, "with forged slab tiles")
	fanK.Options.Write("UnitFrames", "lineFrames", true)
	fanEnv.RunTimers()
	assert(view.form == "line" and view.auras.style == "medallionsLine", "the line target takes its own pool, got " .. tostring(view.auras.style))
	assert(view.auras.container ~= slabPool and not slabPool:IsShown(), "and puts the slab's pool away")
	for _, entry in ipairs(view.auras.buttons) do
		assert(entry.slab == nil, "the line's tiles are plain")
	end
	fanK.Options.Write("UnitFrames", "lineFrames", false)
	fanEnv.RunTimers()
	assert(view.auras.style == "medallions" and view.auras.container == slabPool and slabPool:IsShown(), "switched off, the slab gets its forged tiles back")
	noErrors(fanEnv, fanK, "fan")
end

print("ok unitframes line auras: debuff row, own pool, round glow, totems, dispel, preview and settings rows")
