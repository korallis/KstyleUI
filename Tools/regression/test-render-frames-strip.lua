-- test-render-frames-strip.lua: under Frames, every class's crown pips in the HUD scene draw clear of the crest tracker strip (KSTY-325: a strip plate and its medal covered the middle pips): no plate or medal the strip draws overlaps any piece, aura or glow of the class resource row, and the strip stays centred above the player cast bar.
local L = dofile("Tools/regression/render_scenes_lib.lua")
local Hud, check = L.Hud, L.check

rawset(_G, "RENDER_HUD_STYLE", "Frames")
rawset(_G, "RENDER_PIPS", "4,5")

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
			rects[#rects + 1] = { x = r[1], y = r[2], w = r[3], h = r[4], asset = file, soft = file:find("/Glow%.png$") ~= nil, light = item.blend == "ADD" }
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

-- The nine Frames pip rows: every class's crown or combo row, and the druid's in cat and in bear form. The warlock has none.
local CASES = {
	{ "MAGE" }, { "WARRIOR" }, { "PRIEST" }, { "HUNTER" }, { "SHAMAN" }, { "PALADIN" }, { "ROGUE" }, { "DRUID", "cat" }, { "DRUID", "bear" },
}
for _, case in ipairs(CASES) do
	local class, form = case[1], case[2]
	local label = class .. (form and " in " .. form .. " form" or "")
	rawset(_G, "RENDER_FORM", form)
	local opts = Hud.Options({ layout = "DPS", class = class })
	Hud.built = {}
	local units, U = Hud.Module("unitframes", opts)
	Hud.built.unitframes = Hud.envs[units]
	local bars, A = Hud.Module("actionbars", opts)
	Hud.built = nil
	check(label .. " unit frames", units)
	check(label .. " action bars", bars)
	local row = A.SlabTrackers.state.forms.row
	assert(row and row.frame:IsShown(), label .. ": the tracker strip shows under Frames")
	local pips = Drawn(units, U.Resource.state.content)
	local strip = Drawn(bars, row.frame)
	assert(#pips > 0 and #strip > 0, label .. ": draws the pip row (" .. #pips .. ") and the strip (" .. #strip .. ")")
	-- A strip medal casts a soft black shade wider than itself (Media/Textures/Glow.png, whose alpha is under 2% of full in
	-- the outer eighth of its radius). The shade has to clear the pips' pieces; its faint rim may meet the additive light
	-- round them, which reaches about two units past a piece. Every other part of the strip clears all of the row.
	for _, p in ipairs(pips) do
		for _, s in ipairs(strip) do
			local dx = math.max(p.x - s.x - s.w, s.x - p.x - p.w)
			local dy = math.max(p.y - s.y - s.h, s.y - p.y - p.h)
			assert(dx >= 0 or dy >= 0 or s.soft and p.light, label .. ": the strip's " .. s.asset .. " overlaps the pip row's " .. p.asset)
		end
	end
	local solid = {}
	for _, s in ipairs(strip) do
		if not s.soft then
			solid[#solid + 1] = s
		end
	end
	local _, _, top = Bounds(pips)
	local _, _, _, bottom = Bounds(solid)
	assert(bottom <= top, label .. ": the strip stands above the pip row")
	local cast = Hud.envs[units].KstyleUI.Layout.Element("unitframes.castbar.player").frame
	local cx, _, cw = L.Common.Scene.Rect(Hud.envs[units], cast)
	local plates = {}
	for _, plate in ipairs(row.plates) do
		if plate[1]:IsShown() then
			plates[#plates + 1] = plate[1]
		end
	end
	local left, right = math.huge, -math.huge
	for _, plate in ipairs(plates) do
		local x, _, w = L.Common.Scene.Rect(Hud.envs[bars], plate)
		left, right = math.min(left, x), math.max(right, x + w)
	end
	assert(#plates > 0 and math.abs((left + right) / 2 - (cx + cw / 2)) < 0.5, label .. ": the strip stays centred on the player cast bar")
end
rawset(_G, "RENDER_FORM", nil)
rawset(_G, "RENDER_PIPS", nil)
rawset(_G, "RENDER_HUD_STYLE", nil)

print("render frames strip ok")
