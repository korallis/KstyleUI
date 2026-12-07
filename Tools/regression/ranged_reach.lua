-- ranged_reach.lua: Reach.Check(sizes, low, classes, trees, only, split, extra) builds the HUD scene's action bars for a hunter, mage and warlock (or the classes named) with every crest tracker lit (RENDER_TRACKERS=lit), and the hunter's hawk perches with their summon lift, at each screen size and asserts that no texture of a break-out piece, at full alpha (a waiting flare at its peak), swept through every pass of the Scale, Rotation and Translation animations on it and on every frame above it, draws a pixel (alpha at least a quarter, read from the texture: an additive RGB aura sheet by its brightest channel, a flipbook sheet folded into one cell, a still cell through its texture coordinates; an addon file the reader cannot read stops the check; a rail medal's game spell or item icon, which has no addon file, counts as its whole square, and every measured rail must show some) on an action slot, the level badge, the player or target frame or either cast bar, or outside the crest's column. The warlock knows every summon and Demonic Sacrifice, so its demon piece builds each demon's mark and each Sacrifice copy, and each of those aura sheets must be among the measured textures. Each class's cooldown rail is measured at its widest, four abilities, the trinket and six round medals on its second rail, with the hunter's pet, its family ability and orders, Immolation Trap, Tranquilizing Shot and a potion known too, against the Medallions cooldown row's placed rows and may reach past the crest's column. With low true each screen is built with Cast bars on unit frames off instead, where the rail must take its own flat row and every crest piece, the rail included, must clear the centred cast bars too; each layout is a call of its own, so a test file can build one screen in one layout inside the hosted runner's CPU budget. With only set to a piece's key (crestRail) or a list of keys, only those pieces are measured, with no hawk perches, so a warrior's, paladin's, rogue's, priest's, druid's or shaman's rail, the rogue's vial, the warrior's shield and the paladin's hammer, are checked alone (test-actionbars-crest-melee-reach and test-actionbars-crest-healer-reach, each with its 1440 and wide files, and the warrior's other two trees in test-actionbars-crest-melee-reach-warrior and its 1440 and wide files) while their armory pieces are measured by test-actionbars-crest-armory, and the paladin's hammer (crestOrb) is checked alone on each tree (test-actionbars-crest-melee-reach-paladin and its 1440 and wide files), as is the shaman's totem (test-actionbars-crest-healer-reach-totem and its 1440 and wide files), leaving its rail seats' aura sheets to the rail's files. Each crowned buff must show its countdown numbers, which, drawn with two digits, must clear the crest's shown top gem (measured by its drawn pixels; the warrior, priest and druid show one), every rail medal and the same obstacles in both layouts. The pieces that ring the whole crest (moments, the ward, the Auto Shot ring, the cooldown sigils, the five-second ring) are the ring itself and are left out. Each second-rail medal's flight to the crown and its fold home are swept apart from the rest, through the lift's own animation alone, as the circle its drawn pixels reach from their centre, against those obstacles and every other rail medal (each the circle of its seat), at every sample from leaving its seat to settling in the crown and back. Only its own seat is left out, and in the crown only the other medals, and only while each of its textures stays inside the crown's own texture of that name at the largest scale a main seat's landing reaches. With trees and low true the mage, hunter, warlock, rogue, warrior and paladin run once per talent tree named (the mage, hunter, warlock and warrior their first tree when none is named), with trees and low false any class runs once per tree named on the arc (the Fire mage, the only tree that seats Cone of Cold, in test-actionbars-crest-ranged-reach-mage-arc), and the priest, druid and shaman run once per tree named in either layout (test-actionbars-crest-healer-reach-trees and its 1080 file), since their trees change which medals stand where and which fly; the shown orb, bow, soul shard, vial, shield, hammer, totem or antlers and each of that tree's sheets and rail seat aura sheets among the measured textures; the hunter knows Expose Prey, so on Survival its bow follows the window, the warlock knows Decimation and Apocalypse, so on Demonology its shard follows Decimation's window and on Destruction holds a half for each of Flame and Shadow, each half's light and meniscus measured, and the paladin knows Vengeance, so on Retribution its hammer follows the stacks. The druid knows Eclipse, Tiger's Fury and Lacerate, so its antlers follow Eclipse on Balance and Tiger's Fury in Cat Form; Reach.Antlers measures them alone on each tree and in both Feral forms (test-actionbars-crest-healer-reach-druid and its 1440, wide and split files), where the antlers' own drawing must also leave every crest cue on a point seat (the top gem, sockets, seeds and pop-offs) uncovered, read pixel by pixel. A class name such as SHAMAN/Troll runs an attainable build (ATTAINABLE) on its own tree, knowing only its own spells, and expects the rail seats and second rail that build leaves over beside the totem holding its tree's great cooldown (test-actionbars-crest-healer-reach-shaman). Without trees the rogue, paladin, priest, druid and shaman run on the lit story's own tree, the vial or hammer measured whenever it is. A seat cut from a full second rail stays built, hidden, and draws nothing, so it is left out. With split "slab" the Medallions slab is switched off, and with "moved" bar 2 is moved up 14 units out of line with bar 1, so bars 1 and 2 split and the crest stands on its own Crest Layout element at the joined gap's spot; with "free" the Crest page's Free to move placement closes the joined bars' gap and stands the crest on that element at its default place above them, the rail following it. The action slots are measured where they then stand. extra names an upper-bar preset (rows, beside or fives) as Setup applies it. Check returns the Media key of every texture it measured, so a file can require a sheet by name.
local Png = dofile("Tools/regression/png.lua")
local Scene = dofile("Tools/render/scene.lua")
local Pose = dofile("Tools/regression/anim_pose.lua")
local Reach = {}

local RING = { crestGust = true, crestClearcasting = true, crestTrance = true, crestWard = true, crestAutoShot = true, crestCooldowns = true, crestFiveSecond = true }
local FRAMES = { "unitframes.player", "unitframes.target", "unitframes.castbar.player", "unitframes.castbar.target" }
local ROW = { "cooldowns.essential", "cooldowns.utility", "cooldowns.buffs", "cooldowns.bars" }
local RUNS, CONTENT, SAMPLES = {}, {}, {}
local DEMON_SHEETS = { "HornsPet", "Imp", "Voidwalker", "Succubus", "Fangs", "ImpFel", "VoidwalkerFel", "SuccubusFel", "FangsFel" }
local floor, min, max, abs, find = math.floor, math.min, math.max, math.abs, string.find
local SPLIT_MOVE = 14
-- A rail face showing the game's own spell or item icon has no addon file to read. It counts as drawn over its whole region in
-- Content, and in Spread as reaching the region's corners, though its mask draws it round: a bound no larger face can pass.
local CORNER = math.sqrt(0.5)

-- Game(texture) -> whether the texture is the game's own picture (a file ID or a path outside the addon's Media), not an addon file.
local function Game(texture)
	local path = texture and texture[1]
	return path ~= nil and not tostring(path):gsub("\\", "/"):match("Media/.+$")
end

-- Runs(file) -> runs, width and height of an addon file, read once for both sweeps: runs[y] holds row y's spans of pixels of alpha
-- 64 or more as first and last x, in pairs. A file the reader cannot read stops the check. The runs hold only the texture's own
-- pixels, so Content and Spread stop on texture coordinates past its edge instead of measuring nothing there.
local function Runs(file)
	if not RUNS[file] then
		local rows, w, h = Png.Coverage(file)
		local runs = {}
		for y = 0, h - 1 do
			local row, list, at = rows[y], {}, 1
			while true do
				local first, last = find(row, "[\64-\255]+", at)
				if not first then break end
				list[#list + 1], list[#list + 2] = first - 1, last - 1
				at = last + 1
			end
			runs[y] = list
		end
		RUNS[file] = { runs, w, h }
	end
	return RUNS[file][1], RUNS[file][2], RUNS[file][3]
end

-- Cuts(x0, x1, cw) -> the first x of each cell of width cw from x0 to x1, then x1 + 1. A cell is the one x % cw measures x in
-- (Lua's floor((x - x0) / cw)), so inside each piece of a run cut here a pixel's place in its cell grows with x, and the per-pixel
-- measures below reach their extremes at the piece's two ends: Content and Spread read only those, which gives the same answer
-- as reading every pixel.
local function Cuts(x0, x1, cw)
	local cuts, cell = { x0 }, 0
	for x = x0, x1 do
		local k = floor((x - x0) / cw)
		if k ~= cell then cuts[#cuts + 1], cell = x, k end
	end
	cuts[#cuts + 1] = x1 + 1
	return cuts
end

-- Spread(path, rows, columns, coords) -> how far from its cell's centre, as a share of the cell's width, the texture's pixels of alpha
-- 64 or more reach in any direction, so a round medal measures as round however it turns. A flipbook sheet folds into one cell;
-- otherwise only the part the texture coordinates show counts. False for a texture that is not one of the addon's own files; an
-- addon file the reader cannot read stops the check.
local SPREAD = {}
local function Spread(path, rows, columns, coords)
	local u0, u1, v0, v1 = 0, 1, 0, 1
	if rows == 1 and columns == 1 and coords then
		u0, u1 = math.min(coords[1], coords[2]), math.max(coords[1], coords[2])
		v0, v1 = math.min(coords[3], coords[4]), math.max(coords[3], coords[4])
	end
	local key = table.concat({ tostring(path), rows, columns, u0, u1, v0, v1 }, "/")
	if SPREAD[key] == nil then
		local file = tostring(path):gsub("\\", "/"):match("Media/.+$")
		local most = path ~= nil and not file and CORNER or 0
		if file then
			local runs, w, h = Runs(file)
			local x0, x1, y0, y1 = math.floor(u0 * w), math.ceil(u1 * w) - 1, math.floor(v0 * h), math.ceil(v1 * h) - 1
			assert(x0 >= 0 and x1 < w and y0 >= 0 and y1 < h, file .. ": the texture coordinates measured reach past the texture")
			local cw, ch = (x1 - x0 + 1) / columns, (y1 - y0 + 1) / rows
			local cuts = Cuts(x0, x1, cw)
			for y = y0, y1 do
				local list = runs[y]
				local dy = (abs(((y - y0) % ch + 0.5) / ch - 0.5) + 0.5 / ch) * ch / cw
				for i = 1, #list, 2 do
					local s, e = max(list[i], x0), min(list[i + 1], x1)
					for j = 1, #cuts - 1 do
						local lo, hi = max(s, cuts[j]), min(e, cuts[j + 1] - 1)
						if lo <= hi then
							local a = abs(((lo - x0) % cw + 0.5) / cw - 0.5) + 0.5 / cw
							local b = abs(((hi - x0) % cw + 0.5) / cw - 0.5) + 0.5 / cw
							local dx = max(a, b)
							most = max(most, math.sqrt(dx * dx + dy * dy))
						end
					end
				end
			end
		end
		SPREAD[key] = most > 0 and most or false
	end
	return SPREAD[key]
end

-- Cells(region) -> the rows and columns of the flipbook a group on the region plays, or 1, 1.
local function Cells(region)
	for _, group in ipairs(region._groups or {}) do
		for _, anim in ipairs(group._anims or {}) do
			local state = anim._state or {}
			if anim._type == "FlipBook" and state.FlipBookRows then return state.FlipBookRows[1], state.FlipBookColumns[1] end
		end
	end
	return 1, 1
end

-- Window(region) -> the texture coordinates at the region's left, right, top and bottom edges (reversed for a flipped texture), or
-- nil when they turn the texture, reach past it or show a single texel row or column, where the whole region counts as drawn.
local function Window(region)
	local c = region._state.TexCoord
	if not c or (c.n or #c) < 4 then return 0, 1, 0, 1 end
	local l, r, t, b = c[1], c[2], c[3], c[4]
	if (c.n or #c) >= 8 then
		if c[1] ~= c[3] or c[5] ~= c[7] or c[2] ~= c[6] or c[4] ~= c[8] then return nil end
		l, r, t, b = c[1], c[5], c[2], c[4]
	end
	for _, v in ipairs({ l, r, t, b }) do
		if type(v) ~= "number" or v < 0 or v > 1 then return nil end
	end
	if l == r or t == b then return nil end
	return l, r, t, b
end

-- Content(region) -> the share of the region its texture's pixels of alpha 64 or more span: left, right, top, bottom; false if none
-- or if the texture is not one of the addon's own files. A flipbook sheet folds into one cell, since the region shows one cell at a
-- time; otherwise only the part the texture coordinates show counts, mirrored as they mirror it. An addon file the reader cannot
-- read stops the check, so a piece is never passed unmeasured.
local function Content(region)
	local texture = region._state.Texture
	local file = texture and tostring(texture[1]):gsub("\\", "/"):match("Media/.+$")
	if not file then return false end
	local runs, w, h = Runs(file)
	local rows, columns = Cells(region)
	local ul, ur, vt, vb = 0, 1, 0, 1
	if rows == 1 and columns == 1 then
		ul, ur, vt, vb = Window(region)
		if not ul then return { 0, 1, 0, 1 } end
	end
	local key = table.concat({ file, rows, columns, ul, ur, vt, vb }, "/")
	if CONTENT[key] == nil then
		local x0, x1 = math.floor(math.min(ul, ur) * w), math.ceil(math.max(ul, ur) * w) - 1
		local y0, y1 = math.floor(math.min(vt, vb) * h), math.ceil(math.max(vt, vb) * h) - 1
		assert(x0 >= 0 and x1 < w and y0 >= 0 and y1 < h, file .. ": the texture coordinates measured reach past the texture")
		local cw, ch = (x1 - x0 + 1) / columns, (y1 - y0 + 1) / rows
		local cells, cuts = columns > 1 or rows > 1, Cuts(x0, x1, cw)
		local l, r, t, b = 1, 0, 1, 0
		for y = y0, y1 do
			local list, drawn = runs[y], false
			for i = 1, #list, 2 do
				local s, e = max(list[i], x0), min(list[i + 1], x1)
				for j = 1, #cuts - 1 do
					local lo, hi = max(s, cuts[j]), min(e, cuts[j + 1] - 1)
					if lo <= hi then
						drawn = true
						for k = 1, 2 do
							local x = k == 1 and lo or hi
							local sx, ex
							if cells then
								sx = ((x - x0) % cw) / cw
								ex = sx + 1 / cw
							else
								sx, ex = (x / w - ul) / (ur - ul), ((x + 1) / w - ul) / (ur - ul)
							end
							l, r = min(l, sx, ex), max(r, sx, ex)
						end
					end
				end
			end
			if drawn then
				local sy, ey
				if cells then
					sy = ((y - y0) % ch) / ch
					ey = sy + 1 / ch
				else
					sy, ey = (y / h - vt) / (vb - vt), ((y + 1) / h - vt) / (vb - vt)
				end
				t, b = min(t, sy, ey), max(b, sy, ey)
			end
		end
		CONTENT[key] = r > l and { l, r, t, b } or false
	end
	return CONTENT[key]
end

-- Covers(region, u0, u1, v0, v1) -> whether any of the texture's pixels of alpha 64 or more falls in that share of the region (left,
-- right, top, bottom); a flipbook sheet folds into one cell, so a pixel any frame draws counts.
local function Covers(region, u0, u1, v0, v1)
	local file = tostring(region._state.Texture[1]):gsub("\\", "/"):match("Media/.+$")
	local runs, w, h = Runs(file)
	local rows, columns = Cells(region)
	local cw, ch = w / columns, h / rows
	for row = 0, rows - 1 do
		for y = floor(row * ch + v0 * ch), math.ceil(row * ch + v1 * ch) - 1 do
			local list = runs[y] or {}
			for column = 0, columns - 1 do
				local x0, x1 = floor(column * cw + u0 * cw), math.ceil(column * cw + u1 * cw) - 1
				for i = 1, #list, 2 do
					if list[i] <= x1 and list[i + 1] >= x0 then return true end
				end
			end
		end
	end
	return false
end

Reach.Covers = Covers

-- Samples(group) -> the group's offset, turn and scale at each sampled time of its pass (anim_pose.lua), worked out once per group and check.
local function Samples(group)
	if not SAMPLES[group] then
		local timed, times = Pose.Passes(group)
		local list = {}
		for _, time in ipairs(#timed > 0 and times or {}) do
			local x, y, turn, scale = Pose.At(timed, time)
			list[#list + 1] = { x, y, math.cos(math.rad(turn)), math.sin(math.rad(turn)), scale }
		end
		SAMPLES[group] = list
	end
	return SAMPLES[group]
end

-- Sweep(solver, region, l, r, t, b, unit) -> the boxes {l, r, t, b} the region's drawn content takes over every pass of every Translation,
-- Rotation and Scale animation group on it and on each frame above it, sampled through each pass: a frame's scale and turn about its own
-- centre, then its offset, as the client applies them; a frame's groups are swept one at a time. Each sample keeps its own box, so a
-- path that turns a corner is measured where it goes rather than by the box round its ends; only where nested groups would multiply
-- past CAP boxes are the boxes coming in from the frames below merged into one first.
local CAP = 256
local function Sweep(solver, region, l, r, t, b, unit)
	local boxes, node = { { l, r, t, b } }, region
	while node do
		local groups = node._groups or {}
		if #groups > 0 then
			local count = 0
			for _, group in ipairs(groups) do count = count + #Samples(group) end
			if #boxes * (count + 1) > CAP then
				local u = { boxes[1][1], boxes[1][2], boxes[1][3], boxes[1][4] }
				for _, box in ipairs(boxes) do
					u[1], u[2], u[3], u[4] = math.min(u[1], box[1]), math.max(u[2], box[2]), math.max(u[3], box[3]), math.min(u[4], box[4])
				end
				boxes = { u }
			end
			local at = solver:rect(node)
			local out = {}
			for _, box in ipairs(boxes) do
				local bl, br, bt, bb = box[1], box[2], box[3], box[4]
				local cx, cy = at and (at[1] + at[3]) / 2 or (bl + br) / 2, at and (at[2] + at[4]) / 2 or (bt + bb) / 2
				out[#out + 1] = box
				for _, group in ipairs(groups) do
					for _, sample in ipairs(Samples(group)) do
						local x, y, c, s, scale = sample[1], sample[2], sample[3], sample[4], sample[5]
						local nl, nr, nt, nb = math.huge, -math.huge, -math.huge, math.huge
						for _, corner in ipairs({ { bl, bt }, { br, bt }, { bl, bb }, { br, bb } }) do
							local dx, dy = (corner[1] - cx) * scale, (corner[2] - cy) * scale
							local px, py = cx + dx * c - dy * s + x * unit, cy + dx * s + dy * c + y * unit
							nl, nr, nt, nb = math.min(nl, px), math.max(nr, px), math.max(nt, py), math.min(nb, py)
						end
						out[#out + 1] = { nl, nr, nt, nb }
					end
				end
			end
			boxes = out
		end
		node = node:GetParent()
	end
	return boxes
end

local function Textures(frame, list)
	for _, region in ipairs(frame._regions or {}) do
		if region._type == "Texture" then list[#list + 1] = region end
	end
	for _, kid in ipairs(frame._kids or {}) do Textures(kid, list) end
	return list
end

-- Each class's widest rail: four seats, the trinket and a full second rail of six, with the racials standing in for a
-- character's one or two so every class fills it, a stress build no character has (ATTAINABLE below is a shaman a player can
-- build). The warlock also knows every summon and Demonic Sacrifice, so the demon
-- piece builds each demon's mark and each Sacrifice copy (SlabRanged.lua's Pet).
local WIDEST = {
	HUNTER = { 1293241, 19574, 3045, 19577, 14305, 19263, 20572, 20554, 20594, 1259799, 20600, 1260270, 13795, 24579, 14916, 19801, 1310532 },
	MAGE = { 12042, 12043, 12051, 11129, 11958, 12472, 10199, 10161, 1953, 10230, 13033, 13021, 1240047, 20589, 20572, 20554, 1260270 },
	WARLOCK = { 6789, 1122, 18288, 18708, 6353, 20757, 18540, 20572, 20554, 1259821, 1299026, 7744, 1260270, 688, 697, 712, 691, 18788, 440870, 18096 },
	WARRIOR = { 1719, 12328, 871, 12975, 12292, 2687, 20230, 676, 20560, 5246, 1161, 20572, 20554 },
	PALADIN = { 20216, 1311015, 642, 10310, 10278, 1310994, 5573, 19752, 20066, 10318, 1310897, 20594, 20554, 20049 },
	ROGUE = { 13750, 13877, 14177, 1856, 5277, 2983, 14183, 14185, 2094, 20554, 20572 },
	PRIEST = { 14751, 10060, 6346, 19243, 19275, 2651, 1277328, 1277640, 1277335, 1277455, 20594, 20554, 15334 },
	DRUID = { 22812, 22842, 29166, 20748, 9863, 17116, 5229, 5209, 17329, 9821, 20554, 1259799, 20594, 1260270, 408248, 5217, 414644 },
	SHAMAN = { 16166, 1325256, 425336, 16188, 408345, 17364, 1239243, 20572, 20554, 20594, 1260270, 20549, 20600 },
}
local SPARES = 6
-- A shaman as a player can build one, beside the widest stress build above: each race's racials only, on one tree with that
-- tree's own talent (Lightning Mastery, Stormstrike or Nature's Swiftness) and the shaman spells the client marks as no talent
-- (Fire Nova, Mana Tide Totem, Rage of the Farseer, Riptide, Reincarnation). Its second rail holds what that build leaves over:
-- the troll's two racials, the tauren's War Stomp, which has no buff and never flies, and the orc's Blood Fury. The totem holds
-- the tree's great cooldown (Lightning Mastery, Rage of the Farseer or Nature's Swiftness) and the rail leaves it out, so each
-- build stands three abilities and the trinket, and the tauren's rail keeps no buff to crown.
local BASE = { 408345, 1325256, 425336, 1239243, 20608 }
local ATTAINABLE = {
	["SHAMAN/Troll"] = { class = "SHAMAN", tree = 1, known = { 16166, 20554, 1260270 }, spares = 2, seats = 4 },
	["SHAMAN/Tauren"] = { class = "SHAMAN", tree = 2, known = { 17364, 20549 }, spares = 1, seats = 4, crowns = 0 },
	["SHAMAN/Orc"] = { class = "SHAMAN", tree = 3, known = { 16188, 20572 }, spares = 1, seats = 4 },
}
for _, build in pairs(ATTAINABLE) do
	for _, id in ipairs(BASE) do build.known[#build.known + 1] = id end
end
Reach.ATTAINABLE = ATTAINABLE
Reach.WIDEST = WIDEST

-- Key(path) -> the texture's path from Media/ on, so a forged face and its aura sheet of the same file name stay apart.
local function Key(path)
	return tostring(path):gsub("\\", "/"):match("Media/.+$") or tostring(path)
end

-- OrbSheets(ns, Tokens, orb, class) -> the Media key of every sheet the shown centrepiece's tree builds (no race vessel): the
-- glass orb's body, sheen, light, core, surface line and return corona, and the turning sigil where the tree has a proc.
-- A landing's burst is built only once a spell lands, so it is measured where a fixture lands one and never required.
local function OrbSheets(ns, Tokens, orb, class)
	local school, own = orb.school, ns.SlabOrb.CLASSES[class]
	local names = { "glassOrb", "glassSheen", "glassLight", "glassCore", "glassMeniscus", "glassCorona" }
	for _, each in ipairs(own.procs) do
		-- A proc kept to some forms (the druid's Lacerate in Bear Form) is built only on the piece that follows one of them.
		local stance = not each.forms
		for _, id in ipairs(stance and {} or orb.spec.forms or {}) do
			for _, form in ipairs(each.forms) do stance = stance or id == form end
		end
		if stance and (not each.school or each.school == school) then
			names[#names + 1] = "glassSigil"
		end
	end
	for i, name in ipairs(names) do
		names[i] = Key((Tokens.Texture(name)))
	end
	return names
end

function Reach.Check(sizes, low, classes, trees, only, split, extra)
	local keys = type(only) == "table" and only or { only }
	local function Measured(key)
		if not only then return true end
		for _, each in ipairs(keys) do
			if each == key then return true end
		end
		return false
	end
	assert(type(low) == "boolean", "Reach.Check takes low: true for the centred cast bars or false for the cast bars on the unit frames")
	assert(split == nil or split == "slab" or split == "moved" or split == "free", "Reach.Check takes split: nil for joined bars, \"slab\" for the slab off, \"moved\" for bar 2 out of line or \"free\" for the crest's Free to move placement")
	local original, measured, seen = dofile, nil, {}
	_G.dofile = function(path)
		local result = original(path)
		if path == "Tools/render/scenes/_common.lua" then
			local force = result.ForceScreen
			result.ForceScreen = function(env, ...)
				measured = env
				return force(env, ...)
			end
		end
		return result
	end
	_G.RENDER_SCENE_LIB, _G.RENDER_TRACKERS = true, "lit"
	_G.RENDER_CAST_ON_FRAME = low and "off" or nil
	_G.RENDER_SLAB, _G.RENDER_BAR_MOVE = split == "slab" and "off" or nil, split == "moved" and "actionbars.bar2=" .. SPLIT_MOVE or nil
	_G.RENDER_CREST, _G.RENDER_EXTRA_BARS = split == "free" and "placement=free" or nil, extra
	for _, size in ipairs(sizes) do
		local at = size[1] .. "x" .. size[2] .. (low and " with the centred cast bars" or "") .. (split == "slab" and " with the slab off" or split == "moved" and " with bar 2 moved up" or split == "free" and " with the crest free to move" or "") .. (extra and " with the upper bars as " .. extra or "")
		_G.RENDER_SCREEN = { width = size[1], height = size[2], size = "auto" }
		local Hud = dofile("Tools/render/scenes/hud.lua")
		Hud.Module("unitframes", Hud.Options({ layout = "DPS", class = "HUNTER", applyPreset = true }))
		local frames, rail, casts = {}, {}, 0
		for i, key in ipairs(FRAMES) do
			local element = measured.KstyleUI.Layout.Element(key)
			frames[#frames + 1] = assert(element and Scene.RectSolver(measured):rect(element.frame), at .. ": " .. key .. " is placed")
			if element.live ~= false then
				rail[#rail + 1] = frames[#frames]
				casts = casts + (i > 2 and 1 or 0)
			end
		end
		assert(casts == (low and 2 or 0), at .. ": the rail is measured against both centred cast bars exactly while they show (" .. casts .. ")")
		local Layouts, cast = measured.KstyleUI.Setup.Layouts, frames[3]
		local from = Layouts.Style("DPS", FRAMES[3], "medallions")
		local k = (cast[3] - cast[1]) / from.width
		for _, key in ipairs(ROW) do
			local place, box = Layouts.Style("DPS", key, "medallions"), Layouts.Element(key)
			local x, y = (cast[1] + cast[3]) / 2 + (place.x - from.x) * k, cast[2] + (place.y - from.y) * k
			rail[#rail + 1] = { x - box.width * k / 2, y, x + box.width * k / 2, y + box.height * k }
		end
		local runs = {}
		for _, name in ipairs(classes or { "HUNTER", "MAGE", "WARLOCK" }) do
			-- The mage's, hunter's, warrior's and warlock's trees are measured in the centred layout, where the rail's flat row sits
			-- lowest, and the rogue's and paladin's when trees are named. The priest's, druid's and shaman's trees change which medals
			-- stand where and which fly to the crown, so theirs run in both layouts when named. Trees named on the arc run there for
			-- any class, so a seat only one tree holds is measured where the rail stands highest. An attainable build runs on its own
			-- tree. Each tree is a whole HUD build, so the other trees run in their own files (trees) to keep every file inside its
			-- wall-clock guard.
			local build, class = ATTAINABLE[name], name
			class = build and build.class or class
			local healer = class == "PRIEST" or class == "DRUID" or class == "SHAMAN"
			for _, tree in ipairs(build and { build.tree } or (class == "MAGE" or class == "HUNTER" or class == "WARRIOR" or class == "WARLOCK") and low and (trees or { 1 })
				or (not low or class == "ROGUE" or class == "PALADIN" or healer) and trees or { false }) do
				runs[#runs + 1] = { class = class, tree = tree or nil, build = build and name }
			end
		end
		for _, each in ipairs(runs) do
			-- Each run is a whole HUD build and sweep that leaves hundreds of MB of garbage. Lua's collector lets the heap grow
			-- to twice what is live before it finishes a cycle, so nine trees in one file peaked at 3.3 GB on Linux and over the
			-- 4096 MB budget on Windows (test-actionbars-crest-healer-reach-trees.lua); a full collection here keeps one run's.
			collectgarbage("collect")
			local class, tree, race = each.class, each.tree, each.build
			local build = ATTAINABLE[race]
			SAMPLES = {}
			local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = class, applyPreset = true }))
			assert((ns.Slab.hub:GetParent() == ns.Slab.crest) == (split ~= nil), at .. " " .. class .. ": the crest stands " .. (split and "on its own element" or "in the joined slab's gap"))
			assert((ns.Slab.frame and ns.Slab.frame:IsShown() or false) == (split == nil or split == "free"), at .. " " .. class .. ": the joined slab plate " .. ((split == nil or split == "free") and "shows" or "hides"))
			local known, widest = measured.C_SpellBook.IsSpellKnown, {}
			for _, id in ipairs(build and build.known or WIDEST[class]) do widest[id] = true end
			-- An attainable build knows only its own spells, not the lit story's, which teach every tree's.
			measured.C_SpellBook.IsSpellKnown = function(id, ...) return widest[id] or not build and known(id, ...) end
			measured.GetInventoryItemID = function(_, slot) return slot == 13 and 5002 or nil end
			measured.C_Item.GetItemSpell = function(id) if id == 5002 then return "Use", 9002 end end
			measured.GetTotemInfo = measured.GetTotemInfo or function() return false, "", 0, 0, 0, 1, 0 end
			if tree then
				measured.C_SpecializationInfo = measured.C_SpecializationInfo or {}
				measured.C_SpecializationInfo.GetSpecialization = function() return tree end
			end
			local where = at .. (race and " " .. race or "") .. (tree and " tree " .. tree or "")
			for i = 3, low and 4 or 0 do
				measured.KstyleUI.Layout.Register(measured.CreateFrame("Frame"), FRAMES[i], measured.KstyleUI.Setup.Layouts.Default(FRAMES[i]))
			end
			if ns.SlabHawks then ns.SlabHawks.Update() end
			ns.SlabTrackers.Update()
			local solver = Scene.RectSolver(measured)
			local hub = solver:rect(ns.Slab.hub)
			local cx, unit = (hub[1] + hub[3]) / 2, (hub[3] - hub[1]) / ns.Slab.RING
			local avoid = { solver:rect(ns.Slab.hub.plaque) }
			for _, bar in pairs(ns.bars) do
				for _, button in ipairs(bar.buttons or {}) do
					if button:IsVisible() then avoid[#avoid + 1] = solver:rect(button) end
				end
			end
			local railed = { unpack(avoid) }
			for _, box in ipairs(frames) do avoid[#avoid + 1] = box end
			for _, box in ipairs(rail) do railed[#railed + 1] = box end
			local orbed = { unpack(avoid) }
			for _, box in ipairs(rail) do orbed[#orbed + 1] = box end
			-- The druid's antlers stand in the crest's opening. Its opening, the light, its surface line, the burst and
			-- Lacerate's rim bands are the orb's own round shapes, which every class's sockets sit round by design, and the ring layers
			-- (rim, cooldown ring, plaque and the RING pieces) are drawn over them on purpose. The antlers' own drawing (the frame,
			-- the lit moon and the Clearcasting and Swiftness sheets) must leave each cue on a point seat (the top gem, the
			-- sockets, the seeds and pop-offs) uncovered, pixel for pixel, at every swept pose. A cue drawn on a higher frame
			-- level stays over the antlers, as Cat Form's Rake and Rip figures do across the opening, so only antler art at or
			-- above a cue's level can cover it.
			local cued = {}
			for _, q in pairs(class == "DRUID" and ns.SlabTrackers.state.forms.crest.pieces or {}) do
				local seat = q.spec.seat
				local ring = RING[q.spec.key] or seat == nil or seat == "rim" or seat == "cooldowns" or seat == "plaque"
				local box = not ring and q:IsShown() and q.spec.key ~= "crestOrb" and solver:rect(q)
				if box then
					cued[#cued + 1] = { box, q.spec.key, q:GetFrameLevel() }
				end
			end
			assert(class ~= "DRUID" or #cued > 0, where .. ": the druid's crest cues on point seats are measured against the antlers")
			assert(#avoid > 16, where .. " " .. class .. ": the action slots, badge, unit frames and cast bars are placed")
			local checked, demons, faced = 0, {}, 0
			local pieces = {}
			-- The druid's antlers are built once per form they follow, so a shift swaps them without building in combat; the
			-- forms' pieces not shown stay hidden and unplaced and draw nothing, so only the shown one is measured.
			for _, p in pairs(ns.SlabTrackers.state.forms.crest.pieces) do
				if Measured(p.spec.key) and (p.spec.key ~= "crestOrb" or p:IsShown()) then
					pieces[#pieces + 1] = { key = p.spec.key, regions = RING[p.spec.key] and {} or Textures(p, {}) }
				end
			end
			for i, p in ipairs(not low and not only and ns.SlabHawks and ns.SlabHawks.state.perches or {}) do
				pieces[#pieces + 1] = { key = "hawk perch " .. i, regions = Textures(p.holder, {}) }
			end
			assert(class ~= "HUNTER" or low or only or #pieces > 2 and pieces[#pieces].key == "hawk perch 2", where .. ": the hunter's hawk perches are measured")
			local seated = ns.SlabTrackers.state.forms.crest.pieces
			local railPiece
			for _, p in pairs(seated) do railPiece = p.spec.key == "crestRail" and p or railPiece end
			assert(railPiece and railPiece:IsShown() and #railPiece.order == (build and build.seats or 5) and #railPiece.spare == (build and build.spares or SPARES) and #rail >= #ROW,
				where .. " " .. class .. ": the rail's seats and full second rail are measured against the cooldown row")
			assert(railPiece.low == low, where .. ": the rail takes its own flat row exactly while the centred cast bars show")
			local flying = {}
			for _, seat in ipairs(railPiece.spare) do
				for _, layer in ipairs(seat.lift and { seat.lift, seat.ghost } or {}) do
					for _, region in ipairs(Textures(layer, {})) do flying[region] = true end
				end
			end
			-- A seat the full second rail cut stays built until it is seated again: hidden, its crown layers at alpha 0.
			local cut = {}
			local function Hidden(frame, off)
				off = off or not frame:IsShown()
				for _, region in ipairs(off and frame._regions or {}) do cut[region] = true end
				for _, kid in ipairs(frame._kids or {}) do Hidden(kid, off) end
			end
			Hidden(railPiece)
			for _, seat in pairs(railPiece.made) do
				for _, layer in ipairs(not seat:IsShown() and seat.gate and { seat.gate, seat.ghost } or {}) do
					assert(layer:GetAlpha() == 0, where .. " " .. class .. ": a cut seat's crown layer is hidden")
					Hidden(layer, true)
				end
			end
			local sampled = {}
			for _, p in ipairs(pieces) do
				local strict = p.key == "crestOrb" or p.key == "crestRail"
				for _, region in ipairs(p.regions) do
					local texture = (region._barOwner and region or region)._state.Texture
					local game = p.key == "crestRail" and Game(texture)
					local box, content = solver:rect(region._barOwner or region), texture and (game and { 0, 1, 0, 1 } or Content(region))
					-- A layer pinned to a status bar's fill (the orb's light and its meniscus) has no rectangle of its own; it never
					-- leaves the frame it is drawn on, so that frame's whole rectangle stands in for it.
					box = box or strict and region.GetParent and solver:rect(region:GetParent()) or box
					assert(not (strict and texture and tostring(texture[1]):match("Media[\\/]")) or box,
						where .. " " .. class .. " " .. p.key .. "'s " .. tostring(texture and tostring(texture[1]):match("[^\\/]+$")) .. " is placed")
					-- A status bar's own texture the orb sets to alpha 0 never draws: its bar only clips the light or a proc's
					-- sigil, whose own sheets are measured here, so a stack band as wide as the rim sigil crosses nothing.
					local bar = region.GetParent and region:GetParent()
					local unseen = bar and bar.GetStatusBarTexture and bar:GetStatusBarTexture() == region and region:GetAlpha() == 0
					if box and content and not flying[region] and not cut[region] and not unseen then
						sampled[Key(texture[1])], seen[Key(texture[1])] = true, true
						checked, faced = checked + 1, faced + (game and 1 or 0)
						if p.key == "crestDemon" then demons[tostring(texture[1]):gsub("\\", "/"):match("Auras/Glyphs/(.+)%.png$") or ""] = true end
						local w, h = box[3] - box[1], box[4] - box[2]
						local name = where .. " " .. class .. " " .. p.key .. "'s " .. tostring(texture[1]):match("[^\\/]+$")
						local own = p.key == "crestRail" and railed or p.key == "crestOrb" and orbed or avoid
						for _, swept in ipairs(Sweep(solver, region, box[1] + content[1] * w, box[1] + content[2] * w, box[4] - content[3] * h, box[4] - content[4] * h, unit)) do
							local l, r, t, b = swept[1], swept[2], swept[3], swept[4]
							assert(own == railed or math.abs(l - cx) <= 80 * unit and math.abs(r - cx) <= 80 * unit, name .. " stays inside the crest's column")
							for _, a in ipairs(own) do
								assert(r <= a[1] or a[3] <= l or t <= a[2] or a[4] <= b, name .. " crosses an action slot, the level badge, a unit frame, a cast bar or the cooldown row")
							end
							local art = p.key == "crestOrb" and tostring(texture[1]):gsub("\\", "/"):match("Medallions/Antler/(%a+)%.png$")
							for _, cue in ipairs(art and not art:match("^Light") and not art:match("^Meniscus") and art ~= "Lacerate" and cued or {}) do
								local a = cue[1]
								local x0, x1, y0, y1 = max(l, a[1]), min(r, a[3]), min(t, a[4]), max(b, a[2])
								if x0 < x1 and y1 < y0 and region:GetParent():GetFrameLevel() >= cue[3] then
									local cu, cv = content[2] - content[1], content[4] - content[3]
									local u0, u1 = content[1] + cu * (x0 - l) / (r - l), content[1] + cu * (x1 - l) / (r - l)
									local v0, v1 = content[3] + cv * (t - y0) / (t - b), content[3] + cv * (t - y1) / (t - b)
									assert(not Covers(region, u0, u1, v0, v1), name .. " covers the crest's " .. cue[2])
								end
							end
						end
					end
				end
			end
			-- The centrepiece measured alone draws ten textures, and Discipline's halo, which lights no proc, nine.
			local fewest = only == "crestOrb" and (class == "PRIEST" and tree == 1 and 8 or 9) or (low or only) and 10 or 20
			assert(checked > fewest, where .. " " .. class .. ": the lit pieces are measured (" .. checked .. ")")
			-- Spell icons on the rail is on by default, so a measured rail shows the game's icons on its medals.
			assert(not Measured("crestRail") or ns.Config("crestRailIcons") == false or faced > 0, where .. " " .. class .. ": the rail's game icon faces are measured")
			if ns.SlabOrb.CLASSES[class] and Measured("crestOrb") then
				local Tokens, orb = measured.KstyleUI.Tokens, nil
				for _, p in pairs(seated) do orb = p.spec.key == "crestOrb" and p:IsShown() and p or orb end
				local need = OrbSheets(ns, Tokens, assert(orb, where .. ": the " .. class .. " centrepiece shows"), class)
				-- The paladin and the priest without trees run on the lit story's tree, whichever that is.
				assert(class ~= "HUNTER" and (class ~= "PALADIN" and class ~= "PRIEST" or not tree) or (orb.window == true) == (tree == 3), where .. ": the " .. class .. " centrepiece follows its window or stacks on the third tree alone")
				assert(class ~= "DRUID" or not tree or (orb.window == true) == (tree == 1 or tree == 2 and measured.GetShapeshiftFormID() == 1),
					where .. ": the druid's antlers follow Eclipse on Balance and Tiger's Fury in Cat Form, and a cooldown otherwise")
				assert(class ~= "WARLOCK" or not tree or (orb.window == true) == (tree > 1) and (orb.steps ~= nil) == (tree == 3),
					where .. ": the warlock's shard follows Decimation's window on Demonology and Flame and Shadow on Destruction")
				-- A run measuring the centrepiece without the rail leaves the rail seats' sheets to the rail's own reach files.
				for _, list in ipairs(Measured("crestRail") and { railPiece.order, railPiece.spare } or {}) do
					for _, seat in ipairs(list) do
						-- Only the aura sheet each mage seat's sigil publishes; the rail's own sheets and its lookup order are the test-actionbars-crest-rail*.lua files'.
						-- A sigil with the rail's own animated aura (`auraRail<Name>`, SlabRail.lua's Baked) burns that sheet; only one without it falls back to the sigil's sheet.
						local sigil = seat.ability.sigil
						local found, _, _, _, _, aura = pcall(Tokens.Texture, "sigil" .. tostring(sigil))
						if sigil and found and aura and not pcall(Tokens.Flipbook, "auraRail" .. sigil) then need[#need + 1] = Key((Tokens.Texture(aura))) end
					end
				end
				for _, name in ipairs(need) do
					assert(sampled[name], where .. ": " .. name .. " is measured")
				end
			end
			for _, sheet in ipairs(class == "WARLOCK" and DEMON_SHEETS or {}) do
				assert(demons[sheet], at .. " WARLOCK: the demon piece's " .. sheet .. " aura sheet is measured")
			end
			local medals, fliers, faces, landing = {}, 0, {}, 1
			for _, seat in ipairs(railPiece.order) do
				for _, sample in ipairs(seat.rise and Samples(seat.rise) or {}) do landing = math.max(landing, sample[5]) end
			end
			for _, region in ipairs(Textures(railPiece.crown, {})) do
				local texture, box = region._state.Texture, solver:rect(region)
				local rows, columns = Cells(region)
				local reach = texture and box and not flying[region] and Spread(texture[1], rows, columns, region._state.TexCoord)
				if reach then
					local face = { (box[1] + box[3]) / 2, (box[2] + box[4]) / 2, reach * math.max(box[3] - box[1], box[4] - box[2]) * landing }
					faces[texture[1]] = faces[texture[1]] and faces[texture[1]][3] > face[3] and faces[texture[1]] or face
				end
			end
			for _, list in ipairs({ railPiece.order, railPiece.spare }) do
				for _, seat in ipairs(list) do
					local box = solver:rect(seat)
					medals[#medals + 1] = { seat = seat, x = (box[1] + box[3]) / 2, y = (box[2] + box[4]) / 2, r = (box[3] - box[1]) / 2 }
				end
			end
			for _, seat in ipairs(railPiece.spare) do
				for _, leg in ipairs(seat.lift and { { seat.lift, seat.rise }, { seat.ghost, seat.home } } or {}) do
					fliers = fliers + 1
					local layer = solver:rect(leg[1])
					local lx, ly = (layer[1] + layer[3]) / 2, (layer[2] + layer[4]) / 2
					for _, region in ipairs(Textures(leg[1], {})) do
						local texture = region._state.Texture
						local rows, columns = Cells(region)
						local box, reach = solver:rect(region), texture and Spread(texture[1], rows, columns, region._state.TexCoord)
						if box and reach then
							local rx, ry, across = (box[1] + box[3]) / 2 - lx, (box[2] + box[4]) / 2 - ly, math.max(box[3] - box[1], box[4] - box[2])
							local name = where .. " " .. class .. " second-rail " .. seat.key .. "'s flight " .. tostring(texture[1]):match("[^\\/]+$")
							for _, sample in ipairs(Samples(leg[2])) do
								local x, y, c, s, scale = sample[1], sample[2], sample[3], sample[4], sample[5]
								local px = lx + (rx * c - ry * s) * scale + x * unit
								local py = ly + (rx * s + ry * c) * scale + y * unit
								local radius = reach * across * scale
								for _, a in ipairs(railed) do
									local nx, ny = math.max(a[1], math.min(px, a[3])), math.max(a[2], math.min(py, a[4]))
									assert((px - nx) ^ 2 + (py - ny) ^ 2 >= radius ^ 2, name .. " crosses an action slot, the level badge, a unit frame, a cast bar or the cooldown row")
								end
								local face = faces[texture[1]]
								local crowned = face and math.sqrt((px - face[1]) ^ 2 + (py - face[2]) ^ 2) + radius <= face[3] + 1e-6
								for _, m in ipairs(medals) do
									assert(m.seat == seat or crowned or (px - m.x) ^ 2 + (py - m.y) ^ 2 >= (radius + m.r) ^ 2, name .. " crosses the " .. m.seat.key .. " medal")
								end
							end
						end
					end
				end
			end
			-- Each crowned buff's countdown, a two-digit number as the engine draws it, must stay off the crest's top gem (the warrior's
			-- threat, the priest's Pain, the druid's gem) and the rune ring's resource jewels (the rogue's combo points, whose middle
			-- jewel sits under the crown), every rail medal, the action slots, unit frames, cast bars and the cooldown row.
			local gems, tags = {}, 0
			local tops = {}
			for _, p in pairs(seated) do
				if p.spec.seat == "topGem" and p:IsShown() then tops[#tops + 1] = p end
			end
			for _, jewel in ipairs(ns.SlabJewels.state.jewels) do
				if jewel.holder:IsShown() then tops[#tops + 1] = jewel.holder end
			end
			for _, p in ipairs(tops) do
				for _, region in ipairs(Textures(p, {})) do
					local box = region:IsVisible() and region._state.Texture and solver:rect(region)
					local content = box and Content(region)
					if content then
						local w, h = box[3] - box[1], box[4] - box[2]
						gems[#gems + 1] = { box[1] + content[1] * w, box[4] - content[4] * h, box[1] + content[2] * w, box[4] - content[3] * h }
					end
				end
			end
			for _, list in ipairs({ railPiece.order, railPiece.spare }) do
				for _, seat in ipairs(list) do
					if seat.crowned then
						local timer = seat.crowned.timer
						assert(timer and timer:GetHideCountdownNumbers() == false, where .. " " .. class .. ": " .. seat.key .. "'s crown shows its countdown numbers")
						local tag = assert(timer.GetCountdownFontString and timer:GetCountdownFontString(), where .. " " .. class .. ": " .. seat.key .. "'s crown has a countdown")
						tag:SetText("59")
						local box = assert(solver:rect(tag), where .. " " .. class .. ": " .. seat.key .. "'s crown countdown is placed")
						tags = tags + 1
						local name = where .. " " .. class .. " " .. seat.key .. "'s crown countdown"
						for _, a in ipairs(gems) do
							assert(box[3] <= a[1] or a[3] <= box[1] or box[4] <= a[2] or a[4] <= box[2], name .. " covers the crest's top gem")
						end
						for _, a in ipairs(railed) do
							assert(box[3] <= a[1] or a[3] <= box[1] or box[4] <= a[2] or a[4] <= box[2], name .. " crosses an action slot, the level badge, a unit frame, a cast bar or the cooldown row")
						end
						for _, m in ipairs(medals) do
							local nx, ny = math.max(box[1], math.min(m.x, box[3])), math.max(box[2], math.min(m.y, box[4]))
							assert((m.x - nx) ^ 2 + (m.y - ny) ^ 2 >= m.r ^ 2, name .. " covers the " .. m.seat.key .. " medal")
						end
					end
				end
			end
			local gemmed = ns.SlabJewels.state.count > 0
			for _, row in ipairs(ns.SlabTrackers.CLASSES[class] or {}) do gemmed = gemmed or row.seat == "topGem" end
			local crownless = build and build.crowns == 0
			assert((crownless and tags == 0 or not crownless and tags > 0) and (#gems > 0) == gemmed, where .. " " .. class .. ": the crown countdowns are measured beside the shown top gem (" .. tags .. " countdowns, " .. #gems .. " gem textures)")
			-- The Fire mage's orb holds Combustion and its main seats take Arcane Power and Presence of Mind, and the tauren shaman's
			-- second rail holds War Stomp beside no buff, so neither has a second-rail flight; every other run has one to measure.
			local buffed = false
			for _, seat in ipairs(railPiece.spare) do buffed = buffed or seat.ability.unit ~= nil end
			assert(fliers > 0 or not buffed and (tree == 2 and class == "MAGE" or race == "SHAMAN/Tauren"), where .. " " .. class .. ": a second-rail medal's flight is measured against the other medals")
		end
		-- A full collect once each screen is done frees its scene before the next is built: the peak then stays near 2 GB
		-- instead of drifting with the collector's phase towards the test runner's 4096 MB limit.
		measured = nil
		collectgarbage("collect")
	end
	_G.dofile, _G.RENDER_TRACKERS, _G.RENDER_CAST_ON_FRAME = original, nil, nil
	return seen
end

-- Antlers(sizes, split) checks the druid's antlers alone in the centred layout on each tree in caster form, then on Feral in Cat
-- Form (Tiger's Fury's window) and in Bear Form (Frenzied Regeneration with Lacerate's bands), the forms the antlers follow.
function Reach.Antlers(sizes, split)
	local getenv, form = os.getenv, nil
	rawset(os, "getenv", function(name)
		if name == "RENDER_FORM" then return form end
		return getenv(name)
	end)
	Reach.Check(sizes, true, { "DRUID" }, { 1, 2, 3 }, "crestOrb", split)
	for _, each in ipairs({ "cat", "bear" }) do
		form = each
		Reach.Check(sizes, true, { "DRUID" }, { 2 }, "crestOrb", split)
	end
	rawset(os, "getenv", getenv)
end

return Reach
