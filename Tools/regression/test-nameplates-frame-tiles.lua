-- test-nameplates-frame-tiles.lua: Nameplates > Debuffs > Target frame tiles (debuffs.frameTiles, off by default; Birg's bundle turns it on with Colour by dispel type and the Pandemic mark, DC-20261207-6 Option A). On, each of the player's debuffs over an enemy plate takes the target frame's debuff tile at Target frame tile size (24): the rings give way to the socket's chamfered rim, the icon and its swipe take the socket mask, the rim is the engine's dispel colour for every harmful aura (a typeless one in the game's own colour, as on the target row), the gold underline is the engine's refresh window and the time turns red under five seconds. The engine's tint and visibility hold through every switch order (dispel colour, border, tiles); a switch while aura data is secret waits for it to be readable, the layout keeping the buttons' size in both directions, a batch built meanwhile matching their size, shape, border, dispel binding and crop, and the whole plate (slots, enemy buffs on a plate without debuffs, stacking bounds) restyling once readable; enemy buffs keep Icon size; off again, the ring tile comes back as it was and later restyles leave the rim alone; Frames draws the same tile; and Birg's bundle wears the three switches, leaves the plate preset alone and gives them back on leaving.
local N = dofile("Tools/regression/nameplates_env.lua")

local ICON_MASK = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\SocketMask.png"
local BAR_FLAT = "Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"

local function NoErrors(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": " .. tostring(env._errors[1]))
end

-- The textures of one draw layer on the tile, less any the engine tints (the ring tile's dispel edge).
local function Layer(button, skin, layer)
	local tinted, out = {}, {}
	for _, entry in ipairs(button._aura.dispel) do
		if layer == "BACKGROUND" then tinted[entry.texture] = true end
	end
	for _, region in ipairs({ skin:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region:GetDrawLayer() == layer and not tinted[region] then out[#out + 1] = region end
	end
	return out
end

local function Shown(regions)
	local n = 0
	for _, region in ipairs(regions) do
		if region:IsShown() then n = n + 1 end
	end
	return n
end

local function Tile(button)
	local icon = button._aura.icon
	local skin = icon:GetParent()
	return { icon = icon, skin = skin, rings = Layer(button, skin, "BACKGROUND"), rim = Layer(button, skin, "BORDER"), swipe = N.Last(button._aura.cooldown, "SetSwipeTexture")[1] }
end

local function RingTile(button, where)
	local t = Tile(button)
	assert(Shown(t.rings) == 3 and Shown(t.rim) == 0, where .. ": the three rings show and no rim")
	assert(t.icon:GetNumMaskTextures() == 0 and t.swipe == BAR_FLAT, where .. ": the icon and swipe are square")
	assert(button:GetWidth() == 22, where .. ": the ring tile keeps Icon size, 22, got " .. button:GetWidth())
end

local function FramedTile(K, button, where, size)
	size = size or 24
	local t = Tile(button)
	assert(Shown(t.rings) == 0, where .. ": the rings give way to the rim")
	assert(#t.rim == 9 and Shown(t.rim) == 9, where .. ": the rim is the socket's nine-slice chamfer, shown")
	assert(t.icon:GetNumMaskTextures() == 1 and t.icon:GetMaskTexture(1):GetTexture() == ICON_MASK, where .. ": the icon takes the socket mask")
	assert(t.swipe == ICON_MASK, where .. ": the swipe takes the socket mask")
	local _, _, _, x, y = t.icon:GetPoint(1)
	local inset = 2 * K.Widgets.Border(t.skin)
	assert(x == inset and y == -inset, where .. ": the icon sits two border lines in, as on the target row")
	assert(button:GetWidth() == size and button:GetHeight() == size, where .. ": the tile is Target frame tile size, " .. size .. ", got " .. button:GetWidth())
	return t
end

-- Off by default: the ring tile, and only the player's own harmful auras -------------------------------------------

local env, K, ns = N.New()
local d = ns.Settings.defaults.debuffs
assert(d.frameTiles == false and d.frameSize == 24 and d.onlyMine == true and d.expiring == 5, "the defaults keep the ring tile, a 24-unit frame tile, your debuffs only and red under five seconds")
N.Add(env, "nameplate1")
local plate = ns.Plates.Get("nameplate1")
local group = plate.auras._groups.debuffs
local button = group.frames[1]
RingTile(button, "default")
assert(group.filter:find("^HARMFUL|PLAYER"), "the plate lists only your harmful auras: " .. group.filter)

-- On: the target frame's tile ----------------------------------------------------------------------------------------

K.Options.Write("Nameplates", "debuffs.frameTiles", true)
local t = FramedTile(K, button, "on")
local function Colour(region, token)
	local r, g, b = region:GetVertexColor()
	local wr, wg, wb = K.Tokens.Color(token)
	return N.SameColor(r, g, b, wr, wg, wb)
end
assert(Colour(t.rim[1], "hostile"), "without dispel colours the rim is the hostile red")
assert(#button._aura.dispel == 0, "the engine tints nothing while Colour by dispel type is off")
for _, frame in ipairs(group.frames) do
	assert(frame:GetWidth() == 24, "every button of the batch takes the frame tile")
end
local size = ns.Auras.Grid(plate)
assert(size == 24, "the row, the plate's extent and the stacking footprint read the frame tile's size")
K.Options.Write("Nameplates", "debuffs.size", 30)
assert(button:GetWidth() == 24, "Icon size leaves the frame tile alone")
K.Options.Write("Nameplates", "debuffs.size", 22)

-- Dispel colour: every rim piece is the engine's, typeless debuffs included, as the target row's are ------------------

K.Options.Write("Nameplates", "debuffs.dispelColor", true)
local dispel = button._aura.dispel
assert(#dispel == 9, "the engine tints the rim's nine pieces, got " .. #dispel)
local rim = {}
for _, piece in ipairs(t.rim) do rim[piece] = true end
for i, entry in ipairs(dispel) do
	assert(rim[entry.texture], "bound piece " .. i .. " is a rim piece")
	local o = entry.options
	assert(o.style == env.Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset and o.showWhenHarmful == true and o.showWithoutDispelType == true,
		"the rim keeps its asset and shows for every harmful aura, a typeless one in the game's own colour")
end

-- The refresh window: a gold underline the engine shows; the time red under five seconds ------------------------------

K.Options.Write("Nameplates", "debuffs.pandemic", true)
local cue = button._aura.pandemic[1]
assert(cue and #button._aura.pandemic == 1, "the engine shows the gold underline in the refresh window")
assert(select(2, cue:GetPoint(1)) == t.skin and cue:GetPoint(1) == "BOTTOMLEFT", "the underline sits on the tile's foot")
local ink = button._aura.timerOptions.textColor
assert(ink and ink.curve.points[2].x == 5, "the time turns red under five seconds")

-- Back to the ring tile, and to the square edge where dispel colours stay on -------------------------------------------

K.Options.Write("Nameplates", "debuffs.frameTiles", false)
RingTile(button, "off again")
assert(#button._aura.dispel == 1 and button._aura.dispel[1].options.showWithoutDispelType == nil, "the ring tile's single dispel edge comes back")
K.Options.Write("Nameplates", "debuffs.dispelColor", false)
assert(#button._aura.dispel == 0, "dispel colours off untint everything")
K.Options.Write("Nameplates", "debuffs.frameTiles", true)
FramedTile(K, button, "on again")
K.Options.Write("Nameplates", "debuffs.border", false)
assert(Shown(Tile(button).rim) == 0, "Debuff border off shows the bare icon")
K.Options.Write("Nameplates", "debuffs.border", true)
NoErrors(env, K, "switching")

-- A switch while aura data is secret waits for it, then lands --------------------------------------------------------

K.Options.Write("Nameplates", "debuffs.frameTiles", false)
env._aurasSecret = true
K.Options.Write("Nameplates", "debuffs.frameTiles", true)
assert(button:GetWidth() == 22 and Shown(Tile(button).rings) == 3, "nothing touches a restricted aura button while aura data is secret")
K.Options.Write("Nameplates", "debuffs.dispelColor", true)
assert(#button._aura.dispel == 0, "and the engine binding waits too")
env._aurasSecret = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
env.RunTimers()
FramedTile(K, button, "after the restriction")
assert(#button._aura.dispel == 9, "the waiting dispel binding lands")
NoErrors(env, K, "secret")

-- A new plate in combat builds its tiles before the engine restricts them ----------------------------------------------

env._aurasSecret = true
N.Add(env, "nameplate2")
NoErrors(env, K, "added while secret")
local late = ns.Plates.Get("nameplate2").auras._groups.debuffs.frames[1]
assert(#late._aura.dispel == 9 and #late._aura.pandemic == 1, "its rim and underline are bound as it is built")
env._aurasSecret = false
FramedTile(K, late, "a plate added while secret, read once aura data is readable")

-- Birg's bundle wears the three switches, leaves the plate preset alone and gives them back ----------------------------

do
	local benv, BK, bns = N.New()
	N.Add(benv, "nameplate1")
	local birg = bns.Plates.Get("nameplate1").auras._groups.debuffs.frames[1]
	RingTile(birg, "before Birg")
	local Bundle = BK.Setup.Bundle
	BK.Options.Write("Layout", "preset", "Birg")
	Bundle.Hold(true, "Birg")
	Bundle.Hold(false)
	benv.RunTimers()
	assert(Bundle.Applied() == "Birg", "the Birg bundle is worn")
	for _, key in ipairs({ "debuffs.frameTiles", "debuffs.dispelColor", "debuffs.pandemic" }) do
		assert(BK.Options.Read("Nameplates", key) == true, "Birg turns " .. key .. " on")
	end
	assert(BK.Options.Read("Nameplates", "preset") == "lumen", "the bundle's writes leave the plate preset as it was")
	FramedTile(BK, birg, "under Birg")
	assert(#birg._aura.dispel == 9 and #birg._aura.pandemic == 1, "under Birg the rim and underline are the engine's")
	BK.Options.Write("Layout", "preset", "DPS")
	Bundle.Hold(true, "")
	Bundle.Hold(false)
	benv.RunTimers()
	for _, key in ipairs({ "debuffs.frameTiles", "debuffs.dispelColor", "debuffs.pandemic" }) do
		assert(BK.Options.Read("Nameplates", key) == false, "leaving Birg gives " .. key .. " back")
	end
	RingTile(birg, "after Birg")
	NoErrors(benv, BK, "Birg")
end

-- The engine's tint and visibility through every switch, in either order --------------------------------------------
-- Apply stands in for the engine's refresh: Blizzard_CustomAuraButton.lua at 9dc84f0 shows a bound dispel texture
-- when ShouldShowDispelTypeForAura passes (:454-477: harmful needs showWhenHarmful, typeless needs
-- showWithoutDispelType) and PreserveAsset only colours it (:533-534), in the type's colour or "None"'s.

do
	local denv, DK, dns = N.New()
	N.Add(denv, "nameplate1")
	local dbutton = dns.Plates.Get("nameplate1").auras._groups.debuffs.frames[1]
	local COLOURS = { Magic = denv.DEBUFF_TYPE_MAGIC_COLOR, None = denv.DEBUFF_TYPE_NONE_COLOR }
	local function Apply(dispelName)
		for _, entry in ipairs(dbutton._aura.dispel) do
			local o = entry.options
			if o.showAlways or o.showWhenHarmful and (dispelName ~= nil or o.showWithoutDispelType) then
				entry.texture:SetVertexColor(COLOURS[dispelName or "None"]:GetRGBA())
				entry.texture:Show()
			else
				entry.texture:Hide()
			end
		end
	end
	local function Tinted(region, name)
		local r, g, b = region:GetVertexColor()
		local wr, wg, wb = COLOURS[name]:GetRGBA()
		return region:IsShown() and N.SameColor(r, g, b, wr, wg, wb)
	end
	DK.Options.Write("Nameplates", "debuffs.dispelColor", true)
	assert(#dbutton._aura.dispel == 1, "the ring tile binds its one dispel edge")
	local edge = dbutton._aura.dispel[1].texture
	Apply("Magic")
	assert(Tinted(edge, "Magic"), "a Magic debuff tints the ring tile's edge")

	DK.Options.Write("Nameplates", "debuffs.frameTiles", true)
	local framedRim = Tile(dbutton).rim
	assert(not edge:IsShown() and #dbutton._aura.dispel == 9, "framed with dispel colours on, the edge is let go and hidden and the rim's nine pieces are bound")
	for i, entry in ipairs(dbutton._aura.dispel) do
		assert(entry.texture == framedRim[i], "bound piece " .. i .. " is rim piece " .. i)
	end
	Apply(nil)
	for i, piece in ipairs(framedRim) do
		assert(Tinted(piece, "None"), "a typeless debuff rims piece " .. i .. " in the game's own colour")
	end
	assert(not edge:IsShown(), "and the old edge stays hidden")

	DK.Options.Write("Nameplates", "debuffs.border", false)
	assert(#dbutton._aura.dispel == 0 and Shown(framedRim) == 0 and not edge:IsShown(), "Debuff border off lets the rim go and hides it, dispel colours still on")
	DK.Options.Write("Nameplates", "debuffs.border", true)
	assert(#dbutton._aura.dispel == 9, "border on binds the rim again")
	Apply("Magic")
	for i, piece in ipairs(framedRim) do
		assert(Tinted(piece, "Magic"), "a Magic debuff rims piece " .. i .. " in blue")
	end

	DK.Options.Write("Nameplates", "debuffs.frameTiles", false)
	assert(#dbutton._aura.dispel == 1 and dbutton._aura.dispel[1].texture == edge and Shown(framedRim) == 0, "back on the ring tile the rim is let go and hidden and the edge is bound again")
	Apply(nil)
	assert(not edge:IsShown(), "the ring tile's edge stays off for a typeless debuff, as before")
	Apply("Magic")
	assert(Tinted(edge, "Magic"), "and tints for a Magic one")

	local painted = #N.Calls(framedRim[1], "SetVertexColor")
	DK.Options.Write("Nameplates", "debuffs.spacing", 4)
	assert(#N.Calls(framedRim[1], "SetVertexColor") == painted and Shown(framedRim) == 0, "a ring tile's restyle leaves the unused rim alone")
	NoErrors(denv, DK, "dispel switches")
end

-- A switch while aura data is secret keeps the layout at the buttons' size until both can change --------------------

do
	local senv, SK, sns = N.New()
	SK.Options.Write("Nameplates", "buffs.enabled", true)
	N.Add(senv, "nameplate1")
	local splate = sns.Plates.Get("nameplate1")
	local sgroup = splate.auras._groups.debuffs
	local buffs = splate.kinds.buffs._groups.buffs
	SK.Options.Write("Nameplates", "debuffs.frameSize", 40)
	SK.Options.Write("Nameplates", "debuffs.frameTiles", true)
	assert(sgroup.frames[1]:GetWidth() == 40 and sgroup.layout.elementWidth == 40, "framed at 40, the buttons and their slots are 40")
	assert(buffs.frames[1]:GetWidth() == 22 and buffs.layout.elementWidth == 22, "enemy buffs keep the ring tile at Icon size")
	senv._aurasSecret = true
	SK.Options.Write("Nameplates", "debuffs.frameTiles", false)
	assert(sgroup.frames[1]:GetWidth() == 40 and sgroup.layout.elementWidth == 40, "framed to ring while secret: the slots keep the 40-unit buttons' size")
	assert(select(1, sns.Auras.Grid(splate)) == 40, "and so do the plate's extent and its stacking footprint")
	senv._aurasSecret = false
	senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	senv.RunTimers()
	assert(sgroup.frames[1]:GetWidth() == 22 and sgroup.layout.elementWidth == 22, "once readable the buttons and slots change together")
	senv._aurasSecret = true
	SK.Options.Write("Nameplates", "debuffs.frameTiles", true)
	assert(sgroup.layout.elementWidth == 22, "ring to framed while secret: the slots keep the 22-unit buttons' size")
	senv._aurasSecret = false
	senv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	senv.RunTimers()
	assert(sgroup.frames[1]:GetWidth() == 40 and sgroup.layout.elementWidth == 40, "and change together once readable")
	assert(buffs.frames[1]:GetWidth() == 22 and buffs.layout.elementWidth == 22, "enemy buffs stay at Icon size throughout")
	NoErrors(senv, SK, "secret sizes")
end

-- A batch the engine builds during the restriction takes the tiles the plate's buttons were styled with, and once
-- readable the whole plate restyles as one: its slots, enemy buffs on a plate without debuffs and its stacking bounds

do
	local benv, BK, bns = N.New({ stackingBounds = true })
	N.Add(benv, "nameplate1")
	local bplate = bns.Plates.Get("nameplate1")
	local bgroup = bplate.auras._groups.debuffs
	BK.Options.Write("Nameplates", "debuffs.frameSize", 40)
	benv._aurasSecret = true
	BK.Options.Write("Nameplates", "debuffs.frameTiles", true)
	bgroup.provider:CreateFrameBatch()
	local fresh = bgroup.frames[#bgroup.frames]
	assert(#bgroup.frames == 20 and fresh:GetWidth() == 22 and bgroup.layout.elementWidth == 22, "a batch built while secret matches the plate's 22-unit ring buttons and slots")
	assert(Shown(Tile(fresh).rim) == 0 and #fresh._aura.dispel == 0, "and its tiles are ring tiles too")
	local before = bplate.stackBounds and bplate.stackBounds:GetHeight()
	benv._aurasSecret = false
	benv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	benv.RunTimers()
	for i, frame in ipairs(bgroup.frames) do
		FramedTile(BK, frame, "button " .. i .. " once readable", 40)
	end
	assert(bgroup.layout.elementWidth == 40, "the slots follow")
	local bounds = assert(bplate.stackBounds, "the plate stacks by its own bounds")
	local after = bounds:GetHeight()
	bns.Stacking.Bound(bplate, bplate.rise or 0)
	assert(after > before and math.abs(bounds:GetHeight() - after) < 1e-6, "the stacking bounds already hold the 40-unit tiles: " .. before .. " to " .. after .. ", recomputed " .. bounds:GetHeight())
	NoErrors(benv, BK, "batch while secret")

	local cenv, CK, cns = N.New()
	N.Add(cenv, "nameplate1")
	local cgroup = cns.Plates.Get("nameplate1").auras._groups.debuffs
	CK.Options.Write("Nameplates", "debuffs.frameTiles", true)
	CK.Options.Write("Nameplates", "debuffs.dispelColor", true)
	cenv._aurasSecret = true
	CK.Options.Write("Nameplates", "debuffs.border", false)
	cgroup.provider:CreateFrameBatch()
	local cfresh = cgroup.frames[#cgroup.frames]
	assert(#cgroup.frames[1]._aura.dispel == 9 and #cfresh._aura.dispel == 9, "a batch built while Debuff border off waits binds its rim like the waiting buttons")
	cenv._aurasSecret = false
	cenv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	cenv.RunTimers()
	assert(#cgroup.frames[1]._aura.dispel == 0 and #cfresh._aura.dispel == 0 and Shown(Tile(cfresh).rim) == 0, "and both batches let it go once readable")
	NoErrors(cenv, CK, "border while secret")

	local renv, RK, rns = N.New()
	N.Add(renv, "nameplate1")
	local rgroup = rns.Plates.Get("nameplate1").auras._groups.debuffs
	local function Rows(frame)
		local coords = N.Last(frame._aura.icon, "SetTexCoord")
		return coords[3], coords[4]
	end
	local top = Rows(rgroup.frames[1])
	renv._aurasSecret = true
	RK.Options.Write("Nameplates", "debuffs.cropped", true)
	rgroup.provider:CreateFrameBatch()
	local rfresh = rgroup.frames[#rgroup.frames]
	assert(Rows(rfresh) == top and rfresh:GetHeight() == 22 and rgroup.layout.elementHeight == 22, "a batch built while Cropped icons waits keeps its siblings' crop and height")
	renv._aurasSecret = false
	renv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	renv.RunTimers()
	assert(Rows(rfresh) > top and Rows(rgroup.frames[1]) == Rows(rfresh) and rfresh:GetHeight() < 22 and rgroup.layout.elementHeight == rfresh:GetHeight(), "and both batches crop together once readable")
	NoErrors(renv, RK, "crop while secret")

	local kenv, KK, kns = N.New()
	KK.Options.Write("Nameplates", "debuffs.enabled", false)
	KK.Options.Write("Nameplates", "buffs.enabled", true)
	N.Add(kenv, "nameplate1")
	local kplate = kns.Plates.Get("nameplate1")
	local kbuffs = kplate.kinds.buffs._groups.buffs
	kenv._aurasSecret = true
	KK.Options.Write("Nameplates", "debuffs.size", 35)
	assert(kbuffs.frames[1]:GetWidth() == 22 and kbuffs.layout.elementWidth == 22, "a plate with only enemy buffs keeps buttons and slots at 22 while secret")
	kenv._aurasSecret = false
	kenv.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
	kenv.RunTimers()
	assert(kbuffs.frames[1]:GetWidth() == 35 and kbuffs.layout.elementWidth == 35, "and both reach 35 together once readable")
	NoErrors(kenv, KK, "buffs only")
end

-- Under Frames the switch draws the same tile at its own size, leaving the Frames style's 29-unit icons to the ring tile --

do
	local fenv, FK, fns = N.New({ frames = true })
	N.Add(fenv, "nameplate1")
	local framesButton = fns.Plates.Get("nameplate1").auras._groups.debuffs.frames[1]
	assert(framesButton:GetWidth() == 29, "Frames draws its 29-unit ring tile")
	FK.Options.Write("Nameplates", "debuffs.frameTiles", true)
	FramedTile(FK, framesButton, "under Frames")
	FK.Options.Write("Nameplates", "debuffs.frameTiles", false)
	assert(framesButton:GetWidth() == 29 and Shown(Tile(framesButton).rings) == 3, "and gives the Frames ring tile back")
	NoErrors(fenv, FK, "Frames")
end

print("nameplates frame tiles ok")
