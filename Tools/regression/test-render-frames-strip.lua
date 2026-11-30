-- test-render-frames-strip.lua: under Frames, every class's crown pips in the HUD scene draw clear of the crest tracker strip (KSTY-325: a strip plate and its medal covered the middle pips): each fixture draws its class's lit pieces, no plate or medal the strip draws overlaps any piece, aura or glow of the class resource row beyond a medal shade's faint rim, and the strip stays centred above the player cast bar; and the real resource row and swing timer move the strip as they show, hide and change: a druid's form, a swing starting and ending, the swing timer's own settings, and a row resized and nudged until only its pieces reach under the strip; and while a swing shows the swing timer above the row, a bear's talons, their glow and their aura end below it.
local L = dofile("Tools/regression/render_scenes_lib.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")
local Meters = dofile("Tools/regression/meters_env.lua")
local Hud, check, Rect = L.Hud, L.check, L.Common.Scene.Rect

rawset(_G, "RENDER_HUD_STYLE", "Frames")
rawset(_G, "RENDER_PIPS", "4,5")

-- A medal's dark shade is 1.9 medals across (KstyleUI_ActionBars/SlabMedals.lua SHADE) and Media/Textures/Glow.png's
-- alpha is under 2% of full in the outer eighth of its radius, so the shade shows to 26 * 1.9 * 7 / 16 units from a seat's
-- centre, this far past a 26-unit medal's edge.
local SHADE = 26 * 1.9 * 7 / 16 - 13

local function Under(object, root)
	while object do
		if object == root then
			return true
		end
		object = object._parent
	end
	return false
end

local function Drawn(scene, root)
	local rects = {}
	for _, item in ipairs(scene.items) do
		local r = item.rect
		if r[3] > 0 and r[4] > 0 and Under(item.object, root) then
			local file = tostring(item.file or item.kind)
			rects[#rects + 1] = { x = r[1], y = r[2], w = r[3], h = r[4], asset = file, soft = file:find("/Glow%.png$") ~= nil, light = item.blend == "ADD", alpha = item.alpha or 1 }
		end
	end
	return rects
end

local function Bounds(rects)
	local left, right, top, bottom = math.huge, -math.huge, math.huge, -math.huge
	for _, r in ipairs(rects) do
		left, right = math.min(left, r.x), math.max(right, r.x + r.w)
		top, bottom = math.min(top, r.y), math.max(bottom, r.y + r.h)
	end
	return left, right, top, bottom
end

local function Build(class, form, meters, sizes)
	rawset(_G, "RENDER_FORM", form)
	local opts = Hud.Options({ layout = "DPS", class = class, sizes = sizes })
	Hud.built = {}
	local p = {}
	p.units, p.U = Hud.Module("unitframes", opts)
	Hud.built.unitframes = Hud.envs[p.units]
	if meters then
		p.meters, p.M = Hud.Module("meters", opts)
		Hud.built.meters = Hud.envs[p.meters]
	end
	p.bars, p.A = Hud.Module("actionbars", opts)
	Hud.built = nil
	p.ue, p.me, p.ae = Hud.envs[p.units], p.meters and Hud.envs[p.meters], Hud.envs[p.bars]
	p.row = p.A.SlabTrackers.state.forms.row
	return p
end

-- The shade has to clear the pips' pieces. Its faint rim, the outer eighth of its radius, may meet the additive light round
-- them, which reaches about two units past a piece; every other part of the strip clears all of the row.
local function Apart(label, pips, strip)
	for _, pip in ipairs(pips) do
		for _, s in ipairs(strip) do
			local dx = math.max(pip.x - s.x - s.w, s.x - pip.x - pip.w)
			local dy = math.max(pip.y - s.y - s.h, s.y - pip.y - pip.h)
			local rim = s.soft and pip.light and math.min(-dx, -dy) <= s.w / 16
			assert(dx >= 0 or dy >= 0 or rim, label .. ": the strip's " .. s.asset .. " overlaps the pip row's " .. pip.asset)
		end
	end
end

-- The nine Frames pip rows, each with the piece its lit pips draw and how many light: RENDER_PIPS=4,5 starts at four, and
-- the hunter's and shaman's crowns hold three (Core/Widgets/ClassPip.lua count). Every class's crown or combo row, and the
-- druid's in cat and in bear form; the warlock has none.
local CASES = {
	{ "MAGE", nil, "PipShard90", 4 }, { "WARRIOR", nil, "PipBanner90", 4 }, { "PRIEST", nil, "PipCandle90", 4 }, { "HUNTER", nil, "PipArrow90", 3 },
	{ "SHAMAN", nil, "PipStorm90", 3 }, { "PALADIN", nil, "PipShard90", 4 }, { "ROGUE", nil, "PipBlade90", 4 }, { "DRUID", "cat", "PipClaw90", 4 },
	{ "DRUID", "bear", "PipTalon90", 4 },
}
for _, case in ipairs(CASES) do
	local class, form, piece, count = case[1], case[2], case[3], case[4]
	local label = class .. (form and " in " .. form .. " form" or "")
	local p = Build(class, form)
	check(label .. " unit frames", p.units)
	check(label .. " action bars", p.bars)
	assert(p.row and p.row.frame:IsShown(), label .. ": the tracker strip shows under Frames")
	local pips = Drawn(p.units, p.U.Resource.state.content)
	local strip = Drawn(p.bars, p.row.frame)
	local lit = 0
	for _, pip in ipairs(pips) do
		lit = lit + (pip.asset:find("/" .. piece .. "%.png$") and 1 or 0)
	end
	assert(lit == count and #strip > 0, label .. ": draws " .. count .. " lit " .. piece .. " pips (" .. lit .. ") and the strip (" .. #strip .. ")")
	Apart(label, pips, strip)
	local solid = {}
	for _, s in ipairs(strip) do
		if not s.soft then
			solid[#solid + 1] = s
		end
	end
	local _, _, top = Bounds(pips)
	local _, _, _, bottom = Bounds(solid)
	assert(bottom <= top, label .. ": the strip stands above the pip row")
	local cast = p.ue.KstyleUI.Layout.Element("unitframes.castbar.player").frame
	local cx, _, cw = Rect(p.ue, cast)
	local plates = {}
	for _, plate in ipairs(p.row.plates) do
		if plate[1]:IsShown() then
			plates[#plates + 1] = plate[1]
		end
	end
	local left, right = math.huge, -math.huge
	for _, plate in ipairs(plates) do
		local x, _, w = Rect(p.ae, plate)
		left, right = math.min(left, x), math.max(right, x + w)
	end
	assert(#plates > 0 and math.abs((left + right) / 2 - (cx + cw / 2)) < 0.5, label .. ": the strip stays centred on the player cast bar")
end

-- Where the strip's lowest plate stands (screen pixels, y down) against where it should: on the cast bar, or a medal
-- shade's reach above the swing timer or above the row's pieces, which reach one row height past it.
local function Expect(p, above, what)
	local bottom, unit = -math.huge, nil
	for _, plate in ipairs(p.row.plates) do
		if plate[1]:IsShown() then
			local _, y, w, h = Rect(p.ae, plate[1])
			bottom, unit = math.max(bottom, y + h), w / 26
		end
	end
	local want
	if above == "row" then
		local _, y, _, h = Rect(p.ue, p.U.Resource.state.content)
		want = y - h - SHADE * unit
	elseif above == "swing" then
		local _, y = Rect(p.me, p.M.Swing.content)
		want = y - SHADE * unit
	else
		local _, y = Rect(p.ue, p.ue.KstyleUI.Layout.Element("unitframes.castbar.player").frame)
		want = y - p.A.SlabMedals.GAP * unit
	end
	assert(math.abs(bottom - want) < 0.05, what .. ": the strip's bottom is " .. bottom .. ", expected " .. want .. " (above the " .. above .. ")")
end

-- A warrior's swing timer, with the unit frames, the meters and the action bars each in its own environment; a frame
-- that hides runs OnHide as in the client (AB.Hiding). The meters' settings go through the module's own setting path.
do
	local p = Build("WARRIOR", nil, true)
	AB.Hiding(p.ue)
	AB.Hiding(p.me)
	local swing, MK = p.M.Swing, p.me.KstyleUI
	assert(not swing.content:IsVisible(), "the swing timer hides while idle")
	Expect(p, "row", "an idle swing timer reserves nothing")
	p.me.FireEvent("PLAYER_SWING", 2.6, Meters.SWING.MainHand)
	Meters.Tick(p.me)
	assert(swing.content:IsVisible(), "a swing shows the swing timer")
	Expect(p, "swing", "a swing lifts the strip over the swing timer")
	p.me.SetTime(p.me.GetTime() + 2.7)
	Meters.Tick(p.me)
	p.me.SetTime(p.me.GetTime() + swing.LINGER + 0.1)
	Meters.Tick(p.me)
	assert(not swing.content:IsVisible(), "the swing timer hides once the finished swing's linger ends")
	Expect(p, "row", "the swing over, the strip comes down")
	Meters.Write(p.me, MK, "swing.hideIdle", false)
	assert(swing.content:IsVisible(), "the swing timer shows idle once Hide when idle is off")
	Expect(p, "swing", "an idle swing timer that shows")
	Meters.Write(p.me, MK, "swing.shown", false)
	Expect(p, "row", "the swing timer turned off")
	Meters.Write(p.me, MK, "swing.shown", true)
	assert(swing.content:IsVisible(), "the swing timer turned on again shows")
	Expect(p, "swing", "the swing timer turned on again")
	local _, before = Rect(p.me, swing.content)
	Meters.Write(p.me, MK, "swing.attached", false)
	local _, after = Rect(p.me, swing.content)
	assert(after ~= before, "the previous swing timer stands at its own height")
	Expect(p, "swing", "the previous swing timer")
	Meters.Write(p.me, MK, "swing.attached", true)
	Expect(p, "swing", "the HUD's swing timer again")
	check("warrior strip beside the swing timer", p.bars)
end

-- A bear's talons stand on its druid bar, and the Frames layout stacks the swing timer above the row. While a swing
-- shows it, every texture of the row (the talons, their glow and their Blender aura) ends below the swing timer's solid
-- border, and the talons' own art below its shadow too. With the druid bar in the row's middle the talons reached into
-- the swing timer, their tips drawn under its bar.
do
	local p = Build("DRUID", "bear", true)
	local swing = p.M.Swing
	p.me.FireEvent("PLAYER_SWING", 2.6, Meters.SWING.MainHand)
	Meters.Tick(p.me)
	assert(swing.content:IsVisible(), "a bear's swing shows the swing timer")
	local scene = L.Common.Scene
	local pips = Drawn(scene.Build(p.ue, { iconDirs = L.Common.IconDirs(), time = p.ue._time }), p.U.Resource.state.content)
	local bar = Drawn(scene.Build(p.me, { iconDirs = L.Common.IconDirs(), time = p.me._time }), swing.content)
	local lit = 0
	for _, pip in ipairs(pips) do
		lit = lit + (pip.asset:find("/PipTalon90%.png$") and 1 or 0)
	end
	assert(lit == 4 and #bar > 0, "the bear draws four lit PipTalon90 talons (" .. lit .. ") and the swing timer (" .. #bar .. ")")
	local border, shadow = -math.huge, -math.huge
	for _, s in ipairs(bar) do
		shadow = math.max(shadow, s.y + s.h)
		if s.alpha >= 1 then
			border = math.max(border, s.y + s.h)
		end
	end
	for _, pip in ipairs(pips) do
		assert(pip.y >= border - 1e-6, "a bear's " .. pip.asset .. " reaches " .. (border - pip.y) .. " px under the swing timer's border")
		assert(pip.light or pip.y >= shadow - 1e-6, "a bear's " .. pip.asset .. " reaches " .. (shadow - pip.y) .. " px under the swing timer's shadow")
	end
end

-- A druid's resource row draws nothing in caster form, the cat's combo pips in cat form.
do
	local p = Build("DRUID", "caster", true)
	AB.Hiding(p.ue)
	AB.Hiding(p.me)
	local content, player = p.U.Resource.state.content, p.ue._units.player
	assert(not content:IsVisible() and p.ue.KstyleUI.Layout.Live("unitframes.resource"), "a caster-form druid's row is live and draws nothing")
	Expect(p, "cast", "a caster-form druid's empty row reserves nothing")
	player.powerType, player.powerToken, player.power, player.powerMax = 3, "ENERGY", 80, 100
	p.ue.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(content:IsVisible(), "cat form draws the row")
	Expect(p, "row", "cat form lifts the strip over the row")
	player.powerType, player.powerToken, player.power, player.powerMax = 0, "MANA", 2000, 3000
	p.ue.FireEvent("UPDATE_SHAPESHIFT_FORM")
	assert(not content:IsVisible(), "caster form draws nothing again")
	Expect(p, "cast", "back in caster form, the strip comes down")
	check("druid strip in caster form", p.bars)
end
-- A rogue's row resized in Layout Mode until its five blades fill its box, then nudged right until that box stands just
-- clear of the strip's painted reach: the blades and their light reach about half a row height past the box, under a
-- medal's shade, so the strip rises over the row.
do
	local p = Build("ROGUE", nil, false, { ["unitframes.resource"] = { 82, 14 } })
	local UL, content, key = p.ue.KstyleUI.Layout, p.U.Resource.state.content, "unitframes.resource"
	local x, _, w = Rect(p.ue, content)
	local cells, unit, right = p.U.Resource.state.pips, nil, -math.huge
	local first = Rect(p.ue, cells[1])
	local last, _, size = Rect(p.ue, cells[#cells])
	assert(first - x < 0.5 and x + w - last - size < 0.5, "the resized row's pips fill its box")
	for _, plate in ipairs(p.row.plates) do
		if plate[1]:IsShown() then
			local px, _, pw = Rect(p.ae, plate[1])
			right, unit = math.max(right, px + pw), pw / 26
		end
	end
	local l, b, rw, rh = UL.Rect(key)
	local perUnit = select(3, Rect(p.ue, UL.Element(key).frame)) / rw
	UL.Update(key, UL.Movement(key, l + (right + SHADE * unit + 1 - x) / perUnit, b, rw, rh))
	x = Rect(p.ue, content)
	assert(math.abs(x - (right + SHADE * unit + 1)) < 0.5, "the nudged row's box stands just clear of the strip's reach")
	Expect(p, "row", "a resized row just beside the strip")
	local scene = L.Common.Scene
	local units = scene.Build(p.ue, { iconDirs = L.Common.IconDirs(), time = p.ue._time })
	local bars = scene.Build(p.ae, { iconDirs = L.Common.IconDirs(), time = p.ae._time })
	local pips, lit = Drawn(units, content), 0
	for _, pip in ipairs(pips) do
		lit = lit + (pip.asset:find("/PipBlade90%.png$") and 1 or 0)
	end
	assert(lit == 4, "the nudged row draws four lit PipBlade90 pips (" .. lit .. ")")
	Apart("a resized row just beside the strip", pips, Drawn(bars, p.row.frame))
end

rawset(_G, "RENDER_FORM", nil)
rawset(_G, "RENDER_PIPS", nil)
rawset(_G, "RENDER_HUD_STYLE", nil)

print("render frames strip ok")
