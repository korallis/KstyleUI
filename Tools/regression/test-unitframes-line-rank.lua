-- test-unitframes-line-rank.lua: the thin-line frames' rank marks (UnitFrames lineRank, on by default, its row shown under Medallions while Thin-line frames is on). An elite or rare elite wears the Elite collar in gilt, a rare the Elite collar in steel and a world boss the Boss collar in bright gilt, drawn behind the disc by the medallion (BACKGROUND, sublevel -7) on a square quad 1.6 times the disc, centred, a whole number of pixels with the disc's parity so its edges sit on pixel lines at every interface scale. A right-hand disc (target, target of target) wears Elite as baked, open toward the lane; the pet's left-hand disc wears it mirrored. A normal unit, a secret classification and the player wear none; the mark follows UNIT_CLASSIFICATION_CHANGED and a resize. A Boss mark moves the name clear of its ring, measured from the collar as drawn: its end stands 44/56 of the snapped collar's half-size from the snapped disc's centre (9 units outside a 70-unit disc), on the nearest pixel line away from the disc, at seven interface scales, on a grown disc and on the pet's left-hand disc; the room comes back when it goes. At Birg's places the target's and its target's collars, any ranks together, never meet nor reach the other's disc, and no other Birg element (the tracked buff bars and the target's cast bar beside the Boss ring among them) meets any collar at 16:9, 21:9 or 32:9, with room for snapping. While marks are on the line skips the game's elite icon; switched off, the mark goes and the icon returns; a slab never wears a mark. Switched either way in combat, the target's mark and elite icon and the target of target's mark all wait for the queued restyle at the end of combat, whatever rank events come first. A target acquired while its frame is hidden, in and out of combat, draws its mark on first show, and so does a rank that changes while the frame is hidden. The settings preview paints the sample's mark. Nothing is built for a normal target or while the switch is off.
local U = dofile("Tools/regression/unitframes_env.lua")

local env, K, ns = U.New({
	setup = function(e)
		e._units.player.level = 60
		e._textWidth = function(text, _, size) return #text * size * 0.55 end
	end,
})
local Tokens, Widgets = K.Tokens, K.Widgets
local Settings = ns.Settings

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

local function View(kind)
	return ns.Frames.Get(kind).views[1]
end

local function Near(a, b, what)
	assert(math.abs(a - b) < 1e-6, what .. ": want " .. tostring(b) .. ", got " .. tostring(a))
end

-- The target of target hears no unit events (it is polled); the game refreshes it whole when the target's target changes.
local function Classify(token, classification)
	env._units[token].classification = classification
	if token == "targettarget" then
		env.FireEvent("UNIT_TARGET", "target")
	else
		env.FireEvent("UNIT_CLASSIFICATION_CHANGED", token)
	end
	env.RunTimers()
end

local function Shown(view)
	local mark = view.lineRank
	return mark ~= nil and mark:IsShown() and mark:IsVisible()
end

local function Row(key) return assert(K.Options.Row("UnitFrames", key), "no settings row for " .. key) end

-- The default and the row.
assert(Settings.defaults.lineRank == true, "Elite and boss marks is on by default")
local row = Row("lineRank")
assert(row.type == "toggle", "Elite and boss marks is a switch on the Unit Frames page")
assert(row.label == K.L["Elite and boss marks"], "the row reads Elite and boss marks")
assert(#row.help < 100, "the help fits the 100-character rule")
assert(row.showWhen(Settings.Module()) == false, "the row hides while Thin-line frames is off")

U.SetUnit(env, "target", { name = "Kodo", level = 32, health = 36500, healthMax = 36500, reaction = 2, canAttack = true })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 900, healthMax = 900, reaction = 5 })
U.SetUnit(env, "targettarget", { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" })
env.SetTarget(true)
Write("lineFrames", true)
noErrors("login with Thin-line frames on")
assert(row.showWhen(Settings.Module()) == true, "the row shows under Medallions while Thin-line frames is on")

local target = View("target")
assert(target.form == "line", "the target draws the line form")
assert(target.lineRank == nil, "a normal target builds no mark")

-- Each rank: its art and its ink, behind the disc on a 1.6-disc quad with the disc's pixel parity.
local CASES = {
	{ "elite", "medRankElite", "gilt" },
	{ "rareelite", "medRankElite", "gilt" },
	{ "rare", "medRankElite", "steelLit" },
	{ "worldboss", "medRankBoss", "giltLit" },
}
local function Checked(view, case, what)
	local mark = view.lineRank
	assert(Shown(view), what .. ": a " .. case[1] .. " wears a mark")
	assert(mark:GetTexture() == Tokens.Texture(case[2]), what .. ": a " .. case[1] .. " wears " .. case[2] .. ", got " .. tostring(mark:GetTexture()))
	local r, g, b = mark:GetVertexColor()
	local wr, wg, wb = Tokens.Color(case[3])
	assert(math.abs(r - wr) + math.abs(g - wg) + math.abs(b - wb) < 1e-6, what .. ": a " .. case[1] .. " is tinted " .. case[3])
	assert(mark:GetParent() == view.medallion, what .. ": the medallion owns the mark")
	local layer, sub = mark:GetDrawLayer()
	assert(layer == "BACKGROUND" and sub == -7, what .. ": the mark draws behind the disc, got " .. tostring(layer) .. " " .. tostring(sub))
	local point, rel, relPoint, x, y = mark:GetPoint(1)
	assert(mark:GetNumPoints() == 1 and point == "CENTER" and rel == view.medallion and relPoint == "CENTER" and x == 0 and y == 0, what .. ": the mark is centred on the disc")
	local px = Widgets.Border(view.medallion)
	local w, h = mark:GetSize()
	local disc = Widgets.Snap(view.parent, view.lineSize)
	assert(w == h, what .. ": the mark is square")
	local n, dn = w / px, disc / px
	assert(math.abs(n - math.floor(n + 0.5)) < 1e-6, what .. ": the mark is a whole number of pixels, got " .. n)
	assert(math.floor(n + 0.5) % 2 == math.floor(dn + 0.5) % 2, what .. ": the mark has the disc's pixel parity, so its edges sit on pixel lines (" .. n .. " on " .. dn .. ")")
	assert(math.abs(w - view.lineSize / 0.625) <= 2 * px + 1e-6, what .. ": the disc's edge sits at 0.625 of the mark, size " .. w .. " for a " .. view.lineSize .. " disc")
	return mark
end

for _, case in ipairs(CASES) do
	Classify("target", case[1])
	local mark = Checked(target, case, "target")
	local l, r, t, b = mark:GetTexCoord()
	assert(l == 0 and r == 1 and t == 0 and b == 1, "the target's right-hand disc wears the mark as baked, open toward the lane")
end
noErrors("ranks")

-- A Boss mark moves the name clear of the ring: its end stands at least 44/56 of the drawn collar's half-size from the
-- disc's centre (9 units outside a 70-unit disc under a 112-unit collar, as baked), measured from the collar as snapped
-- and the disc as placed, with the anchor on the nearest pixel line away from the disc; the room comes back when it goes.
local CLEAR = 0.625 * (1 + 2 * 9 / 70)
local function Clearance(view)
	local g = view.geometry
	local point, _, _, x = view.name:GetPoint(1)
	local centre = Widgets.Snap(view.parent, g.medal.x) + Widgets.Snap(view.parent, g.medal.w) / 2
	local edge = g.mirror and g.name.x + g.name.w or g.name.x
	assert(point == (g.mirror and "RIGHT" or "LEFT"), view.kind .. ": the name is anchored by its end at the disc")
	return g.mirror and centre - x or x - centre, view.lineRank:GetWidth() / 2, Widgets.Border(view.parent), math.abs(edge - x)
end
local function BossClear(view, what)
	local clear, half, px, inset = Clearance(view)
	assert(clear >= CLEAR * half - 1e-6, what .. ": a Boss name ends " .. CLEAR * half .. " units from the disc's centre, clear of the ring as drawn, got " .. clear)
	assert(clear < CLEAR * half + px - 1e-6, what .. ": on the nearest pixel line, " .. clear .. " for " .. CLEAR * half)
	local g = view.geometry
	Near(g.nameRoom, g.lineRoom - inset, what .. ": a Boss name has that much less room")
end
do
	local uf = ns.Frames.Get("target")
	local function Gap()
		local g = target.geometry
		local _, _, _, x = target.name:GetPoint(1)
		return Widgets.Snap(target.parent, g.medal.x) - x
	end
	local original = uf.holder:GetHeight()
	assert(original > 36, "the target's box is taller than 36 units, so its disc has grown")
	for _, height in ipairs({ 36, original }) do
		uf.holder:SetHeight(height)
		env.RunTimers()
		local g, d = target.geometry, target.lineSize
		local what = "a " .. d .. "-unit disc"
		Classify("target", "elite")
		local full = g.nameRoom
		Near(Gap(), Widgets.Snap(target.parent, 4), what .. ": an Elite target's name ends 4 units from the disc, as without a mark")
		Classify("target", "worldboss")
		BossClear(target, what)
		assert(Gap() >= Widgets.Snap(target.parent, 9 / 70 * d) - 1e-6, what .. ": a Boss target's name ends at least " .. 9 / 70 * d .. " units from the disc, got " .. Gap())
		if d == 70 then Near(Gap(), Widgets.Snap(target.parent, 9), "on the 70-unit disc a Boss target's name ends 9 units from it") end
		Classify("target", "normal")
		assert(not Shown(target), "a normal target wears no mark")
		Near(Gap(), Widgets.Snap(target.parent, 4), what .. ": the mark gone, the name ends 4 units from the disc again")
		Near(g.nameRoom, full, what .. ": the mark gone, the name has its room back")
	end
	-- A resize while the Boss mark shows moves the name with the ring.
	Classify("target", "worldboss")
	local tall = Gap()
	uf.holder:SetHeight(36)
	env.RunTimers()
	assert(target.lineSize == 70 and math.abs(Gap() - Widgets.Snap(target.parent, 9)) < 1e-6 and Gap() < tall, "a resize with the Boss mark showing moves the name to the new ring, got " .. Gap())
	-- At other interface scales the snapped collar and disc set the clearance: at 0.75 a name 9 units out by
	-- rounding would end 8 units from a 70-unit disc, inside the ring.
	for _, height in ipairs({ 36, original }) do
		uf.holder:SetHeight(height)
		for _, scale in ipairs({ 0.64, 0.71, 0.75, 0.8, 0.9, 1.07, 1.33 }) do
			uf.holder:SetScale(scale)
			Write("target.healthText", "percent")
			Write("target.healthText", "both")
			BossClear(target, "a " .. target.lineSize .. "-unit disc at scale " .. scale)
		end
		uf.holder:SetScale(1)
	end
	uf.holder:SetHeight(original)
	Write("target.healthText", "both")
	-- A long Boss name is bounded to the smaller room.
	env._units.target.name = "Highlord Kruul the Everlasting Conqueror of Azeroth"
	env.FireEvent("UNIT_NAME_UPDATE", "target")
	env.RunTimers()
	assert(target.nameBound and target.name:GetWidth() <= target.geometry.nameRoom + 1e-6, "a long Boss name is bounded to the inset room")
	env._units.target.name = "Kodo"
	env.FireEvent("UNIT_NAME_UPDATE", "target")
	Classify("target", "normal")
	-- The pet's left-hand disc: its name runs right, and its anchor rounds right, away from the disc.
	local pet, petText = ns.Frames.Get("pet"), K.Options.Read("UnitFrames", "pet.healthText")
	Classify("pet", "worldboss")
	for _, scale in ipairs({ 1, 0.64, 0.75, 0.9, 1.07, 1.33 }) do
		pet.holder:SetScale(scale)
		Write("pet.healthText", "percent")
		Write("pet.healthText", "both")
		BossClear(View("pet"), "the pet's 45-unit disc at scale " .. scale)
	end
	pet.holder:SetScale(1)
	Write("pet.healthText", petText)
	Classify("pet", "normal")
	noErrors("boss inset")
end

-- A secret classification hides the mark; it shows again when the value is plain.
do
	Classify("target", "elite")
	local real = env.UnitClassification
	env.UnitClassification = function(token) return env.Secret(real(token)) end
	env.FireEvent("UNIT_CLASSIFICATION_CHANGED", "target")
	assert(not Shown(target), "a secret classification hides the mark")
	Near(target.geometry.nameRoom, target.geometry.lineRoom, "a secret classification keeps the name's full room")
	env.UnitClassification = real
	env.FireEvent("UNIT_CLASSIFICATION_CHANGED", "target")
	assert(Shown(target), "a plain classification shows the mark again")
	noErrors("secret")
end

-- The pet's left-hand disc wears Elite mirrored; the target of target's right-hand disc as baked; the player never.
do
	Classify("pet", "elite")
	local l, r = Checked(View("pet"), CASES[1], "pet"):GetTexCoord()
	assert(l == 1 and r == 0, "the pet's left-hand disc wears Elite mirrored, open toward its lane")
	Classify("targettarget", "rare")
	l, r = Checked(View("targettarget"), CASES[3], "target of target"):GetTexCoord()
	assert(l == 0 and r == 1, "the target of target's right-hand disc wears the mark as baked")
	Classify("player", "elite")
	assert(View("player").lineRank == nil, "the player never wears a mark")
	noErrors("small discs")
end

-- Birg's places: whatever ranks the target and its target wear together (Elite or Boss on each), their collars never
-- meet, and neither collar reaches the other's disc; the pet's mirrored collar never reaches the player's disc. The
-- art's own alpha is sampled on the 16:9 canvas every quarter unit, with each quad drawn 3 units larger and the small
-- disc 1.6 units nearer on both axes than placed: the parity rounding and the snapping at the coarsest pixel of the
-- test screens (1280x720, 1.6 units).
do
	local Png = dofile("Tools/regression/png.lua")
	local L, LINE, PAD = K.Setup.Layouts, ns.Geometry.LINE, ns.Geometry.LINE_PAD
	local GROW, NEAR, STEP, SOLID = 3, 1.6, 0.25, 8
	local ART = {}
	for _, name in ipairs({ "Elite", "Boss" }) do
		local alpha, w = Png.Alpha("Media/Textures/Medallions/Rank/" .. name .. ".png")
		ART[name] = { alpha = alpha, w = w }
	end
	local function Disc(kind)
		local key = "unitframes." .. kind
		local place = L.Place("Birg", "medallions", "16:9", key)
		local w, h, ox, oy = L.Footprint("Birg", key, "16:9", "medallions")
		local spec = LINE[kind]
		assert(h == spec.h, kind .. ": Birg places the line band, " .. spec.h .. " units tall, got " .. tostring(h))
		local l, b, r, t = L.Rect({ key = key, width = w, height = h, offsetX = ox, offsetY = oy }, place, 2048, 1152, "medallions")
		local right = spec.side == "RIGHT"
		return { x = right and r - PAD.centre or l + PAD.centre, y = (b + t) / 2, d = spec.d, mirror = not right }
	end
	-- Ink(art, disc, side) -> ink(x, y): whether the collar drawn on that disc covers the canvas point.
	local function Ink(name, disc, side)
		local art = ART[name]
		return function(x, y)
			local u, v = (x - disc.x) / side + 0.5, (y - disc.y) / side + 0.5
			if u < 0 or u >= 1 or v < 0 or v >= 1 then return false end
			if disc.mirror then u = 1 - u end
			return art.alpha(math.min(art.w - 1, math.floor(u * art.w)), math.min(art.w - 1, math.floor((1 - v) * art.w))) > SOLID
		end
	end
	local function InDisc(disc)
		return function(x, y) return (x - disc.x) ^ 2 + (y - disc.y) ^ 2 <= (disc.d / 2) ^ 2 end
	end
	-- Meet(a, b, region) -> the first point in the region both cover.
	local function Meet(a, b, cx, cy, half)
		for x = cx - half, cx + half, STEP do
			for y = cy - half, cy + half, STEP do
				if a(x, y) and b(x, y) then return x, y end
			end
		end
	end
	for _, pair in ipairs({ { "target", "targettarget" }, { "player", "pet" } }) do
		local big, small = Disc(pair[1]), Disc(pair[2])
		small.x = small.x + (big.x > small.x and NEAR or -NEAR)
		small.y = small.y + (big.y > small.y and NEAR or -NEAR)
		local smallSide = small.d / 0.625 + GROW
		for _, b in ipairs({ "Elite", "Boss" }) do
			local smallInk = Ink(b, small, smallSide)
			local x, y = Meet(smallInk, InDisc(big), small.x, small.y, smallSide / 2)
			assert(not x, string.format("Birg: the %s's %s collar reaches the %s's disc at %.2f, %.2f", pair[2], b, pair[1], x or 0, y or 0))
			if pair[1] == "target" then
				for _, a in ipairs({ "Elite", "Boss" }) do
					local bigInk = Ink(a, big, big.d / 0.625 + GROW)
					x, y = Meet(bigInk, smallInk, small.x, small.y, smallSide / 2)
					assert(not x, string.format("Birg: the target's %s collar meets the target of target's %s collar at %.2f, %.2f", a, b, x or 0, y or 0))
					x, y = Meet(bigInk, InDisc(small), small.x, small.y, small.d / 2)
					assert(not x, string.format("Birg: the target's %s collar reaches the target of target's disc at %.2f, %.2f", a, x or 0, y or 0))
				end
			end
		end
	end
	-- No other Birg element meets a collar either, at all three classes: the tracked buff bars (two bars, the default,
	-- fill the footprint; more grow up, away from the ring) and the target's cast bar stand beside the target's Boss
	-- ring. Each rectangle is grown by the same 1.6-unit snap on every side.
	local CANVAS = { ["16:9"] = 2048, ["21:9"] = 2752, ["32:9"] = 4096 }
	local tested = 0
	for _, class in ipairs(L.ASPECTS) do
		local width = assert(CANVAS[class], "a canvas width for " .. class)
		local discs = {}
		for _, kind in ipairs({ "target", "targettarget", "pet" }) do
			local key = "unitframes." .. kind
			local place = L.Place("Birg", "medallions", class, key)
			local w, h, ox, oy = L.Footprint("Birg", key, class, "medallions")
			local l, b, r, t = L.Rect({ key = key, width = w, height = h, offsetX = ox, offsetY = oy }, place, width, 1152, "medallions")
			local right = LINE[kind].side == "RIGHT"
			discs[kind] = { x = right and r - PAD.centre or l + PAD.centre, y = (b + t) / 2, d = LINE[kind].d, mirror = not right }
		end
		for _, el in ipairs(L.ELEMENTS) do
			local place = L.Place("Birg", "medallions", class, el.key)
			local w, h, ox, oy = L.Footprint("Birg", el.key, class, "medallions")
			if place and w and h then
				local l, b, r, t = L.Rect({ key = el.key, width = w, height = h, offsetX = ox, offsetY = oy }, place, width, 1152, "medallions")
				l, b, r, t = l - NEAR, b - NEAR, r + NEAR, t + NEAR
				for kind, disc in pairs(discs) do
					if el.key ~= "unitframes." .. kind then
						local side = disc.d / 0.625 + GROW
						local x0, x1, y0, y1 = math.max(l, disc.x - side / 2), math.min(r, disc.x + side / 2), math.max(b, disc.y - side / 2), math.min(t, disc.y + side / 2)
						for _, name in ipairs({ "Elite", "Boss" }) do
							local ink = Ink(name, disc, side)
							for x = x0, x1, STEP do
								for y = y0, y1, STEP do
									assert(not ink(x, y), string.format("Birg %s: the %s's %s collar meets %s at %.2f, %.2f", class, kind, name, el.key, x, y))
								end
							end
						end
						tested = tested + 1
					end
				end
			end
		end
	end
	assert(tested > 100, "Birg: every placed element is tested against each collar, got " .. tested)
end

-- A resize re-places the mark for the new disc.
do
	local uf = ns.Frames.Get("target")
	Classify("target", "elite")
	local before, height = target.lineRank:GetWidth(), uf.holder:GetHeight()
	uf.holder:SetHeight(36)
	env.RunTimers()
	assert(target.lineSize == 70, "a 36-unit box draws the 70-unit disc, got " .. tostring(target.lineSize))
	Checked(target, CASES[1], "after a resize")
	assert(target.lineRank:GetWidth() < before, "a shorter box shrinks the disc and its mark (" .. height .. " to 36 units)")
	uf.holder:SetHeight(height)
	env.RunTimers()
	Checked(target, CASES[1], "after a resize back")
	noErrors("resize")
end

-- Pixel parity at other interface scales.
for _, scale in ipairs({ 0.64, 0.71, 0.9, 1.07, 1.33 }) do
	ns.Frames.Get("target").holder:SetScale(scale)
	Write("target.healthText", "percent")
	Write("target.healthText", "both")
	Checked(target, CASES[1], "at scale " .. scale)
end
ns.Frames.Get("target").holder:SetScale(1)
Write("target.healthText", "both")

-- The game's elite icon: skipped on the line while marks are on, back when they are off or on a slab.
do
	Write("target.elite", true)
	Classify("target", "elite")
	assert(not (target.extraIcon and target.extraIcon:IsShown()), "the line skips the game's elite icon while it wears a mark")
	Write("lineRank", false)
	assert(not Shown(target), "Elite and boss marks off hides the mark")
	assert(target.extraIcon and target.extraIcon:IsShown(), "Elite and boss marks off brings the game's elite icon back")
	Classify("target", "worldboss")
	assert(not Shown(target), "with the switch off a boss wears no mark")
	Near(target.geometry.nameRoom, target.geometry.lineRoom, "with the switch off the name keeps its full room")
	Write("lineRank", true)
	assert(Shown(target) and target.lineRank:GetTexture() == Tokens.Texture("medRankBoss"), "switched on again, the boss wears its mark")
	Write("lineFrames", false)
	assert(target.form == "slab", "Thin-line frames off draws the slab")
	assert(not Shown(target), "a slab wears no mark")
	assert(target.extraIcon and target.extraIcon:IsShown(), "the slab keeps the game's elite icon")
	Write("lineFrames", true)
	assert(target.form == "line" and Shown(target), "the line again wears its mark")
	Write("target.elite", false)
	noErrors("switches")
end

-- Switched in combat: the switch waits for the queued restyle, which applies it to every line frame at once. Until
-- combat ends a rank event on the target keeps its mark and keeps the game's elite icon away, and the target of target
-- keeps its mark too; then both marks go and the icon returns. Switched on again in combat, the same holds the other way.
do
	local tot = View("targettarget")
	local function Icon() return target.extraIcon ~= nil and target.extraIcon:IsShown() end
	Write("target.elite", true)
	Classify("target", "elite")
	Classify("targettarget", "rare")
	assert(Shown(target) and Shown(tot) and not Icon(), "before the switch both frames wear their marks and no elite icon")
	env.SetCombat(true)
	Write("lineRank", false)
	Classify("target", "worldboss")
	assert(Shown(target) and target.lineRank:GetTexture() == Tokens.Texture("medRankBoss"), "switched off in combat, a rank event keeps the target's mark until combat ends")
	assert(not Icon(), "switched off in combat, a rank event does not bring the target's elite icon back before combat ends")
	assert(Shown(tot), "switched off in combat, the target of target keeps its mark until combat ends")
	Classify("targettarget", "elite")
	assert(Shown(tot) and Shown(target) and not Icon(), "switched off in combat, a target of target change keeps both marks until combat ends")
	env.SetCombat(false)
	env.RunTimers()
	assert(not Shown(target) and not Shown(tot), "when combat ends the switch takes both marks away")
	assert(Icon(), "when combat ends the target's elite icon returns")
	Near(target.geometry.nameRoom, target.geometry.lineRoom, "when combat ends the boss name gets its full room back")
	env.SetCombat(true)
	Write("lineRank", true)
	Classify("target", "elite")
	assert(not Shown(target) and Icon(), "switched on in combat, a rank event keeps the elite icon and draws no mark until combat ends")
	Classify("targettarget", "rare")
	assert(not Shown(tot) and not Shown(target) and Icon(), "switched on in combat, a target of target change draws no mark until combat ends")
	env.SetCombat(false)
	env.RunTimers()
	assert(Shown(target) and Shown(tot) and not Icon(), "when combat ends both frames wear their marks and the elite icon goes")
	Write("target.elite", false)
	noErrors("switched in combat")
end

-- Nothing is built while the switch is off.
do
	local offEnv, offK, offNs = U.New({ saved = { version = 2, profiles = { Default = { UnitFrames = { enabled = true, lineFrames = true, lineRank = false } } }, characters = {} } })
	U.SetUnit(offEnv, "target", { name = "Kodo", level = 32, health = 100, healthMax = 100, reaction = 2, canAttack = true, classification = "worldboss" })
	offEnv.SetTarget(true)
	offEnv.RunTimers()
	local view = offNs.Frames.Get("target").views[1]
	assert(view.form == "line" and view.lineRank == nil, "with Elite and boss marks off no mark is built")
	assert(#offEnv._errors == 0 and offK.ErrorCount() == 0, "off: no error")
end

-- First show: a ranked target acquired while its frame is hidden, out of combat and in combat, draws its mark.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end
for _, restyle in ipairs({ true, false }) do
for _, combat in ipairs({ false, true }) do
	for _, case in ipairs(CASES) do
		U.SetUnit(env, "targettarget", nil)
		U.SetUnit(env, "target", nil)
		env.SetTarget(false)
		env.RunTimers()
		assert(not target.button:IsVisible(), "the target frame hides with no target")
		if restyle then
			Write("target.healthText", "percent")
			Write("target.healthText", "both")
		end
		if combat then env.SetCombat(true) end
		U.SetUnit(env, "target", { name = "Gnasher", level = 34, health = 900, healthMax = 1800, reaction = 2, canAttack = true, classification = case[1] })
		env.SetTarget(true)
		env.RunTimers()
		local what = case[1] .. " acquired " .. (combat and "in combat" or "out of combat") .. (restyle and " after a restyle while hidden" or "")
		assert(target.button:IsVisible() and Shown(target), what .. ": the mark shows")
		assert(target.lineRank:IsRectValid(), what .. ": the mark is drawn on first show")
		local undrawn = Undrawn(ns.Frames.Get("target").holder, {})
		assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown textures have an invalid rect")
		if combat then env.SetCombat(false) end
		noErrors(what)
	end
end
end

-- A rank that changes while the frame is hidden (a Shown rule hides the holder) draws when the frame shows again.
do
	local holder = ns.Frames.Get("target").holder
	Classify("target", "normal")
	holder:Hide()
	Classify("target", "rare")
	holder:Show()
	env.RunTimers()
	assert(Shown(target) and target.lineRank:IsRectValid(), "a mark placed while its frame was hidden is drawn when the frame shows")
	assert(#Undrawn(holder, {}) == 0, "no shown texture has an invalid rect after the frame shows again")
	noErrors("hidden change")
end

-- The settings preview paints the sample's mark.
do
	local sample = { name = "Magmatus", level = -1, classification = "worldboss", health = 50, healthMax = 100, reaction = 2 }
	ns.Line.Sample(target, sample)
	assert(Shown(target) and target.lineRank:GetTexture() == Tokens.Texture("medRankBoss"), "the preview paints a boss sample's mark")
	sample.classification = nil
	ns.Line.Sample(target, sample)
	assert(not Shown(target), "the preview paints no mark for a normal sample")
	noErrors("preview")
end

print("ok unitframes line rank: ranks, tints, quad, parity, mirror, boss inset, Birg places, secret, switches, switched in combat, first show, preview")
