-- test-birg-periphery.lua: the Birg layout's periphery as the real addon draws it (the Birg build specification,
-- section 6, and the periphery plan). Every addon is booted, Birg is picked through Setup.Apply under Medallions, so
-- the bundle is worn and the crest stands free (its lift is live), and each place is read back from Layout.Rect, never
-- from the place table, and its frame is measured to stand there: the square map, the damage and threat meters under
-- it, the corner buffs growing left then up, the player's debuffs under the player line, bare chat and the loot feed,
-- the tooltip anchor, combat text, focus and focus target, the party stack and the top band's raid and boss frames, on
-- 16:9, 21:9 and 32:9 and a screen narrower than 16:9, Centred and Spread. On every screen each of these stands on its
-- place, 17 from the screen's edges, clear of every other element, the four unit discs and the story cards. At
-- 1920x1080 also: Edit Mode's writer hangs the quest tracker 16 right of and 34 above the quest card, sizes Blizzard's
-- meter to the 218 x 128 card and keeps the tracked-buff viewers in their slots; the corner row and the debuff row take
-- the bundle's shape and growth and wrap after its columns, the debuff row resizes about its centre (as
-- KstyleUI_Auras/README.md says); under Spread the raid and boss frames stay on the HUD width's band; the party's rows
-- are 194 wide with the aura lane outside right, the player first, growing up, at scale 1; the tooltip anchor never
-- lifts; the textures the map, chat, focus, focus target and boss frames show draw on first show; the corner row, the
-- debuff row and the target's debuff row keep their places and restyle nothing while aura data is secret, before the
-- pull, in it and after it, then restyle once it is readable; the medallion, ring and classic map frames leave the aura
-- rows where they are and drop the meters clear of the map, and the square comes back to the same places; Layouts.Story
-- and Layouts.Slot answer the live callers (no style, no root width) as the fit does.
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local F = EditModeFake
local EDGE = 17
local EPS = 0.01

-- Section 6: anchor, x, y, width, height for each periphery element, the frame Layout places (the boss frame's top
-- is lowered by its 12-unit top inset, which Layout.Clamp keeps on the screen). Tiles are how many pixel-snapped
-- pieces make up the width and height (the aura rows' icons, the party's rows), each adding up to a pixel of
-- snapping. Banded elements stand in the top band: Centred narrows the root to the HUD width's centred band, so they
-- keep their place on it; Spread gives the root the whole screen and moves the side-anchored ones (raid and boss) in by
-- the band's inset (Core/Layout/README.md, arrangement).
local PLACES = {
	["minimap.main"] = { "TOPRIGHT", -17, -17, 218, 218 },
	["meters.damage"] = { "TOPRIGHT", -17, -237, 218, 128 },
	["meters.threat"] = { "TOPRIGHT", -251, -237, 180, 128 },
	["auras.buffs"] = { "BOTTOMRIGHT", -17, 17, 526, 66, tiles = { 16, 2 } },
	["auras.debuffs"] = { "BOTTOM", -180.6, 320, 134, 62, tiles = { 4, 2 } },
	["chat.main"] = { "BOTTOMLEFT", 17, 17, 370, 130 },
	["qol.lootfeed"] = { "BOTTOMLEFT", 17, 163, 318, 144 },
	["tooltips.anchor"] = { "BOTTOMRIGHT", -17, 175, 180, 24 },
	["combattext.player"] = { "BOTTOM", -190, 523, 160, 80 },
	["unitframes.focus"] = { "BOTTOM", 435, 529, 261.25, 76 },
	["unitframes.focustarget"] = { "BOTTOM", 389.38, 488, 170, 34 },
	["groupframes.party"] = { "BOTTOM", -402.8, 491, 259, 223, tiles = { 1, 9 } },
	["groupframes.raid"] = { "TOPLEFT", 311, -17, banded = true },
	["unitframes.boss"] = { "TOPRIGHT", -487, -29, 332.5, 384.75, banded = true },
}
local DISCS = { { "unitframes.player", 70, -1 }, { "unitframes.target", 70, 1 }, { "unitframes.pet", 45, -1 }, { "unitframes.targettarget", 45, 1 } }
-- The fit's own exemptions (Core/Setup/Layouts.lua): the raid block shares its room with the party stack and the guide
-- card, which never show together.
local EXEMPT = { ["groupframes.raid|groupframes.party"] = true, ["groupframes.raid|guide"] = true }

local function NoErrors(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end

local function Boot(width, height, arrangement, edit, natives)
	local env, K = Suite.New(nil, width, height, function(e) F.Install(e, edit or { saved = {}, active = 1 }) end)
	if arrangement then K.Options.Write("Layout", "arrangement", arrangement) end
	env.RunTimers()
	if natives then K.Setup.EditMode.NativeRows(natives) end
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = "Birg", "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply takes Birg")
	env.RunTimers()
	assert(K.Store.Module("Layout").preset == "Birg" and K.HudStyle.Current() == "medallions", "Birg is applied under Medallions")
	assert(K.Store.Module("Bundle").applied == "Birg", "the Birg bundle is worn")
	NoErrors(env, K, string.format("%dx%d %s, Birg applied", width, height, arrangement or "centred"))
	return env, K
end

-- An element's rectangle as its frame stands, in the root's units: Layout.Rect computes where Layout means to put it,
-- so the frame is measured and must agree with it, and the measured bounds are what every check reads.
local function Rect(K, key)
	local l, b, w, h = K.Layout.Rect(key)
	assert(l and b and w and h, key .. ": Layout places it")
	local frame, root = K.Layout.Element(key).frame, K.Scale.Root()
	local k = frame:GetEffectiveScale() / root:GetEffectiveScale()
	local fl, fb = frame:GetLeft(), frame:GetBottom()
	assert(fl and fb, key .. ": its frame is anchored")
	fl, fb = fl * k - root:GetLeft(), fb * k - root:GetBottom()
	local fw, fh = frame:GetWidth() * k, frame:GetHeight() * k
	assert(math.abs(fl - l) <= EPS and math.abs(fb - b) <= EPS and math.abs(fw - w) <= EPS and math.abs(fh - h) <= EPS,
		string.format("%s: the frame stands where Layout puts it, %.2f, %.2f, %.2f x %.2f, got %.2f, %.2f, %.2f x %.2f", key, l, b, w, h, fl, fb, fw, fh))
	return { l = fl, b = fb, r = fl + fw, t = fb + fh, key = key }
end

-- The point of a rectangle (or of the root, for a place) an anchor names.
local function Point(anchor, l, b, r, t)
	local x = anchor:find("LEFT") and l or anchor:find("RIGHT") and r or (l + r) / 2
	local y = anchor:find("BOTTOM") and b or anchor:find("TOP") and t or (b + t) / 2
	return x, y
end

-- The HUD width's band is 21:9, which is 12:5 (Core/Layout/README.md, canvas): under Spread the root is the whole
-- screen and the band's inset from each side is half of what it leaves over; under Centred the root is the band.
local CANVAS = 12 / 5
local function Inset(K, arrangement)
	local rw, rh = K.Layout.RootSize()
	return arrangement == "spread" and math.max(0, (rw - rh * CANVAS) / 2) or 0
end

-- Each periphery element stands on its place: its anchor point within a pixel of the root's same point plus the
-- place's offsets (a banded one's moved in by the band's inset, within a pixel more for each side's even-pixel
-- rounding), its size within a pixel per snapped tile, and 17 from every edge of the screen.
local function CheckPlaces(K, label, band)
	local rw, rh = K.Layout.RootSize()
	local tol = K.Scale.Pixel(1) + EPS
	local rects = {}
	for key, want in pairs(PLACES) do
		local r = Rect(K, key)
		rects[key] = r
		local side = want.banded and (want[1]:find("LEFT") and 1 or want[1]:find("RIGHT") and -1) or 0
		local wx, xtol = want[2] + side * band, side ~= 0 and band > 0 and 2 * tol or tol
		local px, py = Point(want[1], r.l, r.b, r.r, r.t)
		local ax, ay = Point(want[1], 0, 0, rw, rh)
		assert(math.abs(px - (ax + wx)) <= xtol and math.abs(py - (ay + want[3])) <= tol,
			string.format("%s %s: its %s at %.2f, %s from the root's, got %.2f, %.2f", label, key, want[1], wx, want[3], px - ax, py - ay))
		if want[4] then
			local tiles = want.tiles or { 1, 1 }
			assert(math.abs(r.r - r.l - want[4]) <= tiles[1] * tol and math.abs(r.t - r.b - want[5]) <= tiles[2] * tol,
				string.format("%s %s: %s x %s, got %.2f x %.2f", label, key, want[4], want[5], r.r - r.l, r.t - r.b))
		end
		local inset = key == "unitframes.boss" and 12 or 0
		assert(r.l >= EDGE - tol and r.b >= EDGE - tol and r.r <= rw - EDGE + tol and r.t + inset <= rh - EDGE + tol,
			string.format("%s %s: 17 from every edge, got %.1f, %.1f, %.1f, %.1f on %.1f x %.1f", label, key, r.l, r.b, r.r, r.t, rw, rh))
	end
	return rects
end

-- Every rectangle on the screen: each registered element where Layout puts it, the four unit discs (70 and 45 across,
-- centred 2 inside the line's outer end), the quest and guide cards, and anything the caller adds (Blizzard's tracked
-- buff viewers). No periphery rectangle meets another rectangle.
local function CheckApart(K, label, extra)
	local L = K.Setup.Layouts
	local all, periphery = {}, {}
	for _, element in ipairs(L.ELEMENTS) do
		if K.Layout.Element(element.key) then all[#all + 1] = Rect(K, element.key) end
	end
	for _, disc in ipairs(DISCS) do
		local box = Rect(K, disc[1])
		local cx, cy = disc[3] < 0 and box.l + 2 or box.r - 2, (box.b + box.t) / 2
		all[#all + 1] = { l = cx - disc[2] / 2, b = cy - disc[2] / 2, r = cx + disc[2] / 2, t = cy + disc[2] / 2, key = disc[1] .. " disc", own = disc[1] }
	end
	local story = K.Setup.Story("Birg", true)
	for _, part in ipairs({ "tracker", "guide" }) do
		local card = story[part]
		all[#all + 1] = { l = card.left, b = card.bottom, r = card.right, t = card.top, key = part == "tracker" and "quests" or part }
		periphery[all[#all].key] = true
	end
	for key, box in pairs(extra or {}) do
		all[#all + 1] = { l = box[1], b = box[2], r = box[3], t = box[4], key = key }
		periphery[key] = true
	end
	for key in pairs(PLACES) do periphery[key] = true end
	local checked = 0
	for i = 1, #all do
		local a = all[i]
		for j = i + 1, #all do
			local b = all[j]
			local skip = EXEMPT[a.key .. "|" .. b.key] or EXEMPT[b.key .. "|" .. a.key] or a.own == b.key or b.own == a.key
			if (periphery[a.key] or periphery[b.key]) and not skip then
				local meet = a.l < b.r - 0.5 and b.l < a.r - 0.5 and a.b < b.t - 0.5 and b.b < a.t - 0.5
				assert(not meet, string.format("%s: %s (%.1f, %.1f, %.1f, %.1f) meets %s (%.1f, %.1f, %.1f, %.1f)", label, a.key, a.l, a.b, a.r, a.t, b.key, b.l, b.b, b.r, b.t))
				checked = checked + 1
			end
		end
	end
	assert(checked > 200, label .. ": every periphery pair is checked, got " .. checked)
end

-- The party: rows 194 wide with the 65-unit aura lane outside right, five of them 39 tall with 7 between, the player's
-- own frame first and the stack growing up from the holder's bottom, at the player's scale; the rows' centre stands
-- 435 left of the screen's centre, where the reference draws them.
local function CheckParty(env, K, label)
	local GF = env._addons.KstyleUI_GroupFrames
	local s = GF.Settings.current.party
	assert(s.growth == "UP" and s.selfPosition == "FIRST" and s.spacing == 7 and s.height == 39 and s.power == false and s.width == 259,
		label .. ": the party wears Birg's rows, growing up, the player first, no power bar")
	local geo = GF.Geometry.Party(s)
	assert(geo.memberWidth == 194 and geo.lane == 65 and geo.laneSide == "RIGHT" and geo.point == "BOTTOM" and geo.corner == "BOTTOMLEFT",
		string.format("%s: rows %s wide with a %s lane on the %s, growing from the %s", label, tostring(geo.memberWidth), tostring(geo.lane), tostring(geo.laneSide), tostring(geo.corner)))
	assert(K.Setup.Layouts.PartyScale() == 1 and GF.Headers.holders.party:GetScale() == 1, label .. ": Birg's party keeps scale 1")
	local holder = Rect(K, "groupframes.party")
	local rw = K.Layout.RootSize()
	local centre = holder.l + geo.memberWidth / 2
	assert(math.abs(centre - (rw / 2 - 435)) <= 1, string.format("%s: the rows centre 435 left of the middle, got %.2f", label, rw / 2 - centre))
end

-- 1. 1920x1080, Centred: the whole periphery, Edit Mode, the aura rows, secrecy, the party, the map frames, the story.
-- Each boot of every addon is scoped to its part and collected before the next, to keep the file under its memory
-- budget.
do
	local edit = { saved = {}, active = 1 }
	local env, K = Boot(1920, 1080, nil, edit)
	local L = K.Setup.Layouts
	local rw, rh = K.Layout.RootSize()
	assert(math.abs(rw - 2048) < EPS and math.abs(rh - 1152) < EPS, "1920x1080 at Auto is the 2048 x 1152 canvas")
	assert(K.Store.Module("Crest").placement == "free", "the crest stands free, so its lift on the tracked buff slots is live")
	for _, row in ipairs(K.Setup.Bundle.ROWS.Birg) do
		if row.section == "Minimap" or row.section == "Auras" or row.section == "Chat" or row.section == "Meters" or row.section == "GroupFrames" then
			local ok, value = K.Setup.Bundle.Check(row)
			assert(ok and K.Options.Equal(K.Options.Read(row.section, row.key), value), row.section .. "." .. row.key .. ": the bundle wears Birg's value")
		end
	end
	local home = CheckPlaces(K, "1920x1080", Inset(K))
	assert(L.BarLift("16:9", "cooldowns.buffs", "medallions", nil, "Birg") == 0, "no slab or crest lift on the tracked buff slot under Birg")

	-- Edit Mode: the tracker hangs 34 above the quest card at the top left, the card ends 16 above the loot feed, Blizzard's
	-- meter takes the 218 x 128 card under the map, and the tracked buff viewers stay in their slots above the flanks.
	local viewers
	do
		local layout = F.Named(edit, "KstyleUI Birg")
		assert(layout, "the KstyleUI Birg Edit Mode layout is written")
		local k = K.Scale.Root():GetEffectiveScale() / env.UIParent:GetEffectiveScale()
		local tol = K.Scale.Pixel(1) + EPS
		local story = K.Setup.Story("Birg", false)
		local card, feed = story.tracker, Rect(K, "qol.lootfeed")
		assert(math.abs(card.left - EDGE) <= EPS and math.abs(card.top - (rh - 34)) <= EPS and math.abs(card.right - card.left - 278) <= EPS,
			"the quest card: 278 wide at 17 from the left, 34 under the top")
		assert(math.abs(card.bottom - (feed.t + 16)) <= tol, string.format("the quest card ends 16 above the loot feed, got %.2f", card.bottom - feed.t))
		-- SPEC row 17 and Core/Setup/README.md (Apply, step 3): the tracker's TOPLEFT 16 right of the card's left edge
		-- and 34 above its top, so the tracker skin's glass lands on the card.
		local tracker = F.Find(layout, F.TRACKER).anchorInfo
		local tx, ty = card.left + 16, card.top + 34
		assert(tracker.point == "TOPLEFT" and tracker.relativeTo == "UIParent" and tracker.relativePoint == "BOTTOMLEFT" and math.abs(tracker.offsetX / k - tx) <= tol and math.abs(tracker.offsetY / k - ty) <= tol,
			string.format("the tracker hangs 16 right of the quest card's left edge and 34 above its top, %.2f, %.2f, got %.2f, %.2f", tx, ty, tracker.offsetX / k, tracker.offsetY / k))
		assert(tracker.offsetY / k <= rh + EPS, "and its top stays on the screen")
		local meter = F.Find(layout, F.METER)
		local card2, at = Rect(K, "meters.damage"), meter.anchorInfo
		assert(at.point == "TOPLEFT" and at.relativeTo == "UIParent" and at.relativePoint == "BOTTOMLEFT" and meter.anchorInfo2 == nil and meter.isInDefaultPosition == false,
			string.format("Blizzard's meter hangs by its TOPLEFT from UIParent's BOTTOMLEFT, got %s from %s's %s", tostring(at.point), tostring(at.relativeTo), tostring(at.relativePoint)))
		assert(math.abs(at.offsetX / k - card2.l) <= tol and math.abs(at.offsetY / k - card2.t) <= tol,
			"Blizzard's meter stands on Birg's damage card under the map")
		assert(math.abs(F.Setting(meter, F.FRAME_WIDTH) - (218 * k - 200)) < 1 and F.Setting(meter, F.FRAME_HEIGHT) == math.floor(math.max(0, 128 * k - 120) + 0.5),
			"and takes its 218 x 128, as Edit Mode stores sizes")
		local icons = { F.ViewerRect(F.Find(layout, F.VIEWER, F.BUFF_ICON), 5, k) }
		local bars = { F.ViewerRect(F.Find(layout, F.VIEWER, F.BUFF_BAR), 2, k, true) }
		local left, right = L.Place("Birg", "medallions", "16:9", "cooldowns.buffs"), L.Place("Birg", "medallions", "16:9", "cooldowns.bars")
		assert(left.y == 439 and right.y == 439, "the tracked buff slots stand at 439 with no lift")
		assert(icons[1] >= rw / 2 - 200.3 - 182.6 / 2 - tol and icons[3] <= rw / 2 - 200.3 + 182.6 / 2 + tol and icons[2] >= 439 - tol,
			string.format("five tracked buffs stay in the left slot, got %.1f, %.1f, %.1f, %.1f", icons[1], icons[2], icons[3], icons[4]))
		assert(bars[1] >= rw / 2 + 218.5 - 243 / 2 - tol and bars[2] >= 439 - tol, string.format("tracked bars start in the right slot, got %.1f, %.1f", bars[1], bars[2]))
		viewers = { ["tracked buff icons"] = icons, ["tracked buff bars"] = bars }
	end
	CheckApart(K, "1920x1080", viewers)
	CheckParty(env, K, "1920x1080")

	-- The aura rows: the corner row grows left then up from its bottom right, sixteen 31-unit icons 2 apart in two rows
	-- with the timers on the icons (no timer lane); the debuff row grows left then down from its top right, the end by the
	-- orb, four 29-unit icons 6 apart in two rows. Both holders are sized from their settings and placed by their BOTTOM or
	-- BOTTOMRIGHT, so a debuff row given another column grows about its centre: each end moves half a column.
	local Auras = env._addons.KstyleUI_Auras
	do
		local tol = K.Scale.Pixel(1) + EPS
		local shapes = {
			buffs = { anchor = "BOTTOMRIGHT", h = -1, v = 1, count = 32, size = 31, spacing = 2, columns = 16 },
			debuffs = { anchor = "TOPRIGHT", h = -1, v = -1, count = 8, size = 29, spacing = 6, columns = 4 },
		}
		for name, want in pairs(shapes) do
			local desc = Auras.Panel.Group(name)
			assert(desc and desc.container and not desc.failed, name .. ": the row is built on the engine")
			local container, group = desc.container, desc.container._groups[name]
			local point = container:GetPoint(1)
			assert(container._flow.anchor == want.anchor and point == want.anchor and container._flow.horizontal == want.h and container._flow.vertical == want.v,
				string.format("%s: grows from its %s, got %s %s, %s", name, want.anchor, tostring(container._flow.anchor), tostring(container._flow.horizontal), tostring(container._flow.vertical)))
			assert(group.maxFrameCount == want.count and math.abs(group.layout.elementWidth - want.size) <= tol and math.abs(group.layout.elementSpacing - want.spacing) <= tol,
				string.format("%s: %d icons of %s, %s apart, got %s of %.2f, %.2f", name, want.count, want.size, want.spacing, tostring(group.maxFrameCount), group.layout.elementWidth, group.layout.elementSpacing))
			-- The engine fits as many icons on a line as its maximum line size holds, then wraps: SPEC section 5's
			-- columns (16 buffs, 4 debuffs) fit and one more does not.
			local line, w, gap = container._flow.lineSize, group.layout.elementWidth, group.layout.elementSpacing
			local fits = line and math.floor((line + gap) / (w + gap))
			assert(fits == want.columns, string.format("%s: the engine wraps after %d icons, got a line of %s that holds %s", name, want.columns, tostring(line), tostring(fits)))
		end
		assert(K.Options.Read("Auras", "timer.position") == "center", "the timers sit on the icons")
		local before = Rect(K, "auras.debuffs")
		K.Options.Write("Auras", "debuffs.columns", 5)
		env.RunTimers()
		local after = Rect(K, "auras.debuffs")
		local half = (29 + 6) / 2
		assert(math.abs(after.l - (before.l - half)) <= 2 * tol and math.abs(after.r - (before.r + half)) <= 2 * tol and math.abs(after.b - before.b) <= EPS,
			string.format("a fifth debuff column moves each end half a column: %.2f and %.2f", before.l - after.l, after.r - before.r))
		K.Options.Write("Auras", "debuffs.columns", 4)
		env.RunTimers()
		local back = Rect(K, "auras.debuffs")
		assert(math.abs(back.l - before.l) <= EPS and math.abs(back.r - before.r) <= EPS, "four columns again: the row's place again")
	end

	-- The tooltip anchor lifts only over the threat meter and the target of target in its corner column; under Birg
	-- neither reaches it, so it stays at 175 whichever shows.
	do
		local TT = env._addons.KstyleUI_Tooltips
		local anchor = Rect(K, "tooltips.anchor")
		local rects = {}
		for _, key in ipairs(TT.Anchor.LIFTS) do
			local r = Rect(K, key)
			rects[#rects + 1] = { r.l, r.b, r.r, r.t }
		end
		assert(#rects == 2 and TT.Logic.Lift(anchor.b, anchor.r - TT.Anchor.COLUMN, anchor.r, rects, K.Tokens.Size("gapLarge"), TT.Anchor.REACH) == 0,
			"the tooltip anchor never lifts under Birg")
	end

	-- The aura rows and the target's debuff row on the engine; the target's row stands 38 beyond its disc.
	local A = dofile("Tools/regression/auras_env.lua")
	local buffs, debuffs = Auras.Panel.Group("buffs"), Auras.Panel.Group("debuffs")
	local function TargetRow()
		for _, container in ipairs(env._containers) do
			if container._unit == "target" and not container._groups.count then
				for key, group in pairs(container._groups) do
					if group.filter:find("HARMFUL", 1, true) then return container, key end
				end
			end
		end
	end
	local target, targetKey = TargetRow()
	assert(target, "the target's line has its debuff row on the engine")
	local function Host(container)
		local host = container:GetParent()
		return { host:GetLeft(), host:GetBottom(), host:GetRight(), host:GetTop() }
	end
	do
		local disc = Rect(K, "unitframes.target")
		local row = Host(target)
		assert(row[1] >= disc.r - 2 + 35 + 38 - 1 and math.abs(row[4] - (disc.b + disc.t) / 2 - 17.5) <= K.Scale.Pixel(1) + EPS,
			string.format("the target's debuff row starts 38 beyond the disc, centred on the axis: %.1f, %.1f", row[1], row[4]))
	end

	-- Every texture the periphery's frames show draws on first show: a shown texture always has a valid rectangle. The
	-- walk must reach textures on the square map, chat and the focus, focus target and boss frames. It does not reach
	-- the aura buttons (their containers hang from hosts of their own) or the party and raid rows (no roster here), and
	-- the meters, the loot feed, combat text and the tooltip anchor show none yet.
	do
		local function Undrawn(frame, into, seen)
			for _, region in ipairs({ frame:GetRegions() }) do
				if region:IsVisible() and region:GetObjectType() == "Texture" then
					seen.n = seen.n + 1
					if not region:IsRectValid() then into[#into + 1] = region end
				end
			end
			for _, child in ipairs({ frame:GetChildren() }) do
				if child:IsVisible() then Undrawn(child, into, seen) end
			end
			return into
		end
		local function Walk(label, frame)
			local seen = { n = 0 }
			local missing = Undrawn(frame, {}, seen)
			assert(#missing == 0, label .. ": " .. #missing .. " shown textures have no rectangle on first show")
			return seen.n
		end
		local shown = {}
		for key in pairs(PLACES) do shown[key] = Walk(key, K.Layout.Element(key).frame) end
		for _, key in ipairs({ "minimap.main", "chat.main", "unitframes.focus", "unitframes.focustarget", "unitframes.boss" }) do
			assert(shown[key] > 0, key .. ": the first-show walk reaches its shown textures")
		end
		NoErrors(env, K, "first show")
	end

	-- Secrecy: the corner row (forty buffs, so the +N cell counts), the debuff row and the target's debuff row take auras.
	-- Aura data turns secret before the pull (an encounter's restriction can land
	-- before combat), a restyle is asked for, and it waits on secrecy alone; the pull adds lockdown and auras come and go;
	-- combat ends while the data stays secret, and it still waits. Nothing reaches an aura button and nothing moves. When
	-- aura data is readable again the restyle lands, and nothing moved.
	do
		A.Assign(env, buffs.container, "buffs", 40)
		A.Assign(env, debuffs.container, "debuffs", 6)
		A.Assign(env, target, targetKey, 5)
		env.RunTimers()
		local still = { buffs = Rect(K, "auras.buffs"), debuffs = Rect(K, "auras.debuffs"), target = Host(target) }
		local function Same(label)
			local now = { buffs = Rect(K, "auras.buffs"), debuffs = Rect(K, "auras.debuffs"), target = Host(target) }
			for _, name in ipairs({ "buffs", "debuffs" }) do
				assert(math.abs(now[name].l - still[name].l) <= EPS and math.abs(now[name].b - still[name].b) <= EPS and math.abs(now[name].r - still[name].r) <= EPS,
					label .. ": the " .. name .. " row keeps its place")
			end
			for i = 1, 4 do assert(math.abs(now.target[i] - still.target[i]) <= EPS, label .. ": the target's debuff row keeps its place") end
		end
		local styled = 0
		local style = Auras.Button.Style
		Auras.Button.Style = function(...)
			styled = styled + 1
			return style(...)
		end
		local function Waits(label)
			env.RunTimers()
			NoErrors(env, K, label)
			assert(styled == 0, label .. ": no aura button is restyled while aura data is secret, got " .. styled)
			Same(label)
		end
		env._aurasSecret = true
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		K.Options.Write("Auras", "count.position", "BOTTOMRIGHT")
		assert(not env.InCombatLockdown(), "aura data turns secret before the pull")
		Waits("auras secret before the pull")
		env.SetCombat(true)
		A.Assign(env, buffs.container, "buffs", 20)
		A.Assign(env, debuffs.container, "debuffs", 8)
		A.Assign(env, target, targetKey, 2)
		Waits("auras secret in the pull")
		env.SetCombat(false)
		Waits("combat over, aura data still secret")
		env._aurasSecret = false
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		env.RunTimers()
		NoErrors(env, K, "auras readable again")
		assert(styled > 0, "the waiting restyle lands once aura data is readable")
		Same("auras readable")
		Auras.Button.Style = style
		K.Options.Write("Auras", "count.position", "TOPRIGHT")
		env.RunTimers()
	end

	-- The three other map frames: the aura rows stay on Birg's places (no shift beside a crest map), the meters drop clear
	-- of the map, nothing meets, and the square frame brings every place back.
	do
		for _, frame in ipairs({ "medallion", "ring", "classic" }) do
			K.Options.Write("Minimap", "frame", frame)
			env.RunTimers()
			local label = "1920x1080, " .. frame .. " map"
			for _, key in ipairs({ "auras.buffs", "auras.debuffs", "chat.main", "tooltips.anchor", "unitframes.boss" }) do
				local r = Rect(K, key)
				assert(math.abs(r.l - home[key].l) <= EPS and math.abs(r.b - home[key].b) <= EPS, label .. ": " .. key .. " keeps Birg's place")
			end
			local damage, threat = Rect(K, "meters.damage"), Rect(K, "meters.threat")
			-- The map's footprint as the fit counts it: a crest map's ring and plaques, a classic map's caption.
			local w, h, ox, oy = L.Footprint("Birg", "minimap.main", "16:9", "medallions")
			local fl, fb, fr, ft = L.Rect({ width = w, height = h, offsetX = ox, offsetY = oy }, L.Place("Birg", "medallions", "16:9", "minimap.main"), rw, rh)
			assert(damage.t <= fb + EPS and threat.t <= fb + EPS and damage.t < home["meters.damage"].t,
				string.format("%s: the meters drop under the map's footprint, %.1f, got %.1f", label, fb, damage.t))
			assert(fl >= EDGE - 1 and fr <= rw - EDGE + 1 and ft <= rh - EDGE + 1, label .. ": the map's footprint stays on the screen")
			CheckApart(K, label)
			NoErrors(env, K, label)
		end
		K.Options.Write("Minimap", "frame", "square")
		env.RunTimers()
		for key, want in pairs(home) do
			local r = Rect(K, key)
			assert(math.abs(r.l - want.l) <= EPS and math.abs(r.b - want.b) <= EPS and math.abs(r.r - want.r) <= EPS and math.abs(r.t - want.t) <= EPS,
				"square again: " .. key .. " is back on its place")
		end
	end

	-- The story card's live callers pass no style and, for the guide skins, no root width: they get the answer the fit
	-- gets, and Layouts.Slot the same slot. (Birg under Frames is DPS: test-layout-birg.lua part 6.)
	do
		local live, fit = L.Story("Birg", rh, true), L.Story("Birg", rh, true, rw, nil, nil, nil, nil, "medallions")
		for _, part in ipairs({ "quests", "guide" }) do
			for _, field in ipairs({ "anchor", "x", "y", "width", "height" }) do
				assert(live[part][field] == fit[part][field], "Story without a style: the " .. part .. " card's " .. field)
			end
		end
		local slot = L.Slot("Birg", rh)
		assert(live.slot == fit.slot and slot.height == fit.slot and slot.anchor == "TOPLEFT" and slot.x == EDGE and slot.y == -34, "Story and Slot agree on the slot")
		NoErrors(env, K, "the story card")
	end
end
collectgarbage("collect")

-- 2. The wide screens and one narrower than 16:9: every place moves with its edge or the centre, the raid and boss
-- frames stay on the HUD width's band under Spread, the top band stays clear, the party keeps scale 1.
local function Screen(case)
	local senv, SK = Boot(case[1], case[2], case[3])
	local label = string.format("%dx%d %s", case[1], case[2], case[3])
	assert(SK.Scale.Aspect() == case[4], label .. ": the " .. case[4] .. " class")
	local inset = Inset(SK, case[3])
	assert(case[3] ~= "spread" or inset > 100, label .. ": Spread leaves a band inset to move the top band by, got " .. inset)
	CheckPlaces(SK, label, inset)
	CheckApart(SK, label)
	CheckParty(senv, SK, label)
	NoErrors(senv, SK, label)
end
for _, case in ipairs({ { 3440, 1440, "centred", "21:9" }, { 5120, 1440, "spread", "32:9" }, { 2383, 1540, "centred", "16:9" } }) do
	Screen(case)
	collectgarbage("collect")
end

-- 3. The bare dock's clock, drawn at the text floor, stays 17 from the screen's bottom at every Interface size: on
-- screens whose automatic size is small (1280x1080, 1024x1080, 1280x1440) and at the smallest size the setting allows
-- (60%) on 1080 and 1440 lines. Where the clock's line outgrows the room under the experience line, the line, the dock,
-- the tray and the bars stand higher together (Setup.Layouts.SetDockHang): the clock's letters stay under the line's
-- foot, the line clear of the tray, and bars 1 and 2 clear of bar 3.
local Scene = dofile("Tools/render/scene.lua")
local clocks = 0
for _, case in ipairs({ { 1920, 1080 }, { 1280, 1080 }, { 1024, 1080 }, { 1280, 1440 }, { 1920, 1080, 0.6 }, { 2560, 1440, 0.6 } }) do
	local cenv, CK = Boot(case[1], case[2])
	if case[3] then
		CK.Options.Write("Appearance", "uiScaleAuto", false)
		CK.Options.Write("Appearance", "uiScale", case[3])
		cenv.RunTimers()
	end
	local label = string.format("%dx%d at %s", case[1], case[2], case[3] and (case[3] * 100 .. "%") or "Auto")
	local view = cenv._addons.KstyleUI_DataBars.Strip.view
	assert(view.slab and view.bareDock, label .. ": the clock sits in the bare dock")
	local clock = view.items.time.value
	assert(clock:IsVisible(), label .. ": the clock shows")
	local solver, scale = Scene.RectSolver(cenv), CK.Scale.AppliedUserScale()
	local _, y, _, h = Scene.RectIn(solver, clock)
	local _, ly, _, lh = Scene.RectIn(solver, view.slab.holder)
	local foot, top, line = (1080 - y - h) / scale, (1080 - y) / scale, (1080 - ly - lh) / scale
	local _, size = clock:GetFont()
	assert(foot >= EDGE - EPS, string.format("%s: the clock's foot stands 17 from the bottom, got %.2f", label, foot))
	assert(top - (h / scale - size) / 2 <= line + EPS, string.format("%s: the clock's letters stay under the line's foot %.2f, got %.2f", label, line, top - (h / scale - size) / 2))
	local L, rw, rh = CK.Setup.Layouts, CK.Layout.RootSize()
	local function Fit(key)
		local w, fh, ox, oy = L.Footprint("Birg", key, CK.Scale.Aspect(), "medallions")
		local l, b, r, t = L.Rect({ key = key, width = w, height = fh, offsetX = ox, offsetY = oy }, L.Style("Birg", key, "medallions"), rw, rh, "medallions")
		assert(l and b and r and t, label .. ": " .. key .. " has a fitted rectangle")
		return { l = l, b = b, r = r, t = t }
	end
	local keys = { "databars.xp", "cooldowns.utility", "actionbars.bar3", "actionbars.bar1", "actionbars.bar2" }
	for i = 1, #keys do
		for j = i + 1, #keys do
			local a, b = Fit(keys[i]), Fit(keys[j])
			local meet = a.l < b.r - EPS and b.l < a.r - EPS and a.b < b.t - EPS and b.b < a.t - EPS
			assert(not meet, string.format("%s: %s (%.1f to %.1f) stands clear of %s (%.1f to %.1f)", label, keys[i], a.b, a.t, keys[j], b.b, b.t))
		end
	end
	NoErrors(cenv, CK, label)
	clocks = clocks + 1
	collectgarbage("collect")
end
assert(clocks == 6, "every clock case ran, got " .. clocks)

-- 4. What a lift reads is live: a setting or a module switch that changes it moves what stands on it at once, without
-- a reload or a layout refresh. Each element is measured where its frame stands (Rect), its bottom within a pixel of
-- the place Birg declares for the settings now saved (Layouts.Style).
local function Stands(K, label, keys)
	local tol = K.Scale.Pixel(1) + EPS
	local out = {}
	for _, key in ipairs(keys) do
		local r, want = Rect(K, key), K.Setup.Layouts.Style("Birg", key, "medallions").y
		assert(math.abs(r.b - want) <= tol, string.format("%s: %s stands at its place %.2f, got %.2f", label, key, want, r.b))
		out[key] = r
	end
	return out
end

-- 4a. Bar 3's Button size, rows, switch and finish move bars 1 and 2 (and pet and stance on them), which stand 2 over
-- bar 3's real top while it is on and finished and at 150 when it is not.
do
	local benv, BK = Boot(1920, 1080)
	BK.Options.Write("ActionBars", "bar3.enabled", true)
	benv.RunTimers()
	local STACK = { "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance" }
	local steps = 0
	for _, step in ipairs({
		{ "bar3.size", 42, 154 }, { "bar3.rows", 2, 199 }, { "bar3.enabled", false, 150 }, { "bar3.enabled", true, 199 },
		{ "bar3.finished", false, 150 }, { "bar3.finished", true, 199 }, { "bar3.rows", 1, 154 }, { "bar3.size", 38, 150 },
	}) do
		BK.Options.Write("ActionBars", step[1], step[2])
		benv.RunTimers()
		local label = string.format("1920x1080, %s set to %s", step[1], tostring(step[2]))
		local at = Stands(BK, label, STACK)
		local tol = BK.Scale.Pixel(1) + EPS
		assert(math.abs(at["actionbars.bar1"].b - step[3]) <= tol, string.format("%s: bars 1 and 2 stand at %d, got %.2f", label, step[3], at["actionbars.bar1"].b))
		local cfg = BK.Store.Module("ActionBars").bar3
		if cfg.enabled ~= false and cfg.finished ~= false then
			local third = Rect(BK, "actionbars.bar3")
			for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
				assert(at[key].b >= third.t + 2 - tol, string.format("%s: %s stands 2 over bar 3's top %.2f, got %.2f", label, key, third.t, at[key].b))
			end
		end
		steps = steps + 1
	end
	assert(steps == 8, "every bar 3 step ran, got " .. steps)
	NoErrors(benv, BK, "1920x1080, bar 3's settings")
	collectgarbage("collect")
end

-- 4b. On 1280x1080 at Auto the clock hangs past the dock and lifts the line, tray and bars. Switching the data bars off,
-- moving the strip off the dock or switching it off withdraws the hang and puts them back on their own places (the line
-- at 34, the tray at 42, bars 1 and 2 at 150); switching or docking it again lifts them again. Where the Cooldowns
-- module hands the utility row back to Blizzard (EditMode.NativeRows), Edit Mode seats that row on the tray's place, so
-- each change of the hang writes Birg's Edit Mode layout again and the row follows the tray.
do
	local edit = { saved = {}, active = 1 }
	local henv, HK = Boot(1280, 1080, nil, edit, function(group) return group == "utility" end)
	local L = HK.Setup.Layouts
	local LIFTED = { "databars.xp", "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance" }
	local steps = 0
	local function Check(label, lifted)
		local hang = L.DockHang()
		if lifted then
			assert(hang > 0, label .. ": the clock hangs past the dock")
		else
			assert(hang == 0, label .. ": the hang is withdrawn, got " .. hang)
		end
		local tray = L.Style("Birg", "cooldowns.utility", "medallions").y
		assert(lifted and tray > 42 + EPS or not lifted and math.abs(tray - 42) <= EPS, string.format("%s: the tray stands at %s, got %.2f", label, lifted and "over 42" or "42", tray))
		local at = Stands(HK, label, LIFTED)
		local tol = HK.Scale.Pixel(1) + EPS
		local row = F.Find(assert(F.Named(edit, "KstyleUI Birg"), label .. ": the KstyleUI Birg Edit Mode layout is written"), F.VIEWER, F.UTILITY).anchorInfo
		local k = HK.Scale.Root():GetEffectiveScale() / henv.UIParent:GetEffectiveScale()
		assert(math.abs(row.offsetY / k - tray) <= tol, string.format("%s: Blizzard's utility row stands on the tray's place %.2f, got %.2f", label, tray, row.offsetY / k))
		local bars = at["actionbars.bar1"].b
		assert(lifted and bars > 150 + tol or not lifted and math.abs(bars - 150) <= tol, string.format("%s: bars 1 and 2 stand at %s, got %.2f", label, lifted and "over 150" or "150", bars))
		steps = steps + 1
	end
	Check("1280x1080 at Auto", true)
	HK.Modules.Disable("DataBars")
	henv.RunTimers()
	Check("1280x1080, the data bars off", false)
	HK.Modules.Enable("DataBars")
	henv.RunTimers()
	Check("1280x1080, the data bars on again", true)
	for _, step in ipairs({ { "strip.placement", "rail", false }, { "strip.placement", "dock", true }, { "strip.enabled", false, false }, { "strip.enabled", true, true } }) do
		HK.Options.Write("DataBars", step[1], step[2])
		henv.RunTimers()
		Check(string.format("1280x1080, %s set to %s", step[1], tostring(step[2])), step[3])
	end
	assert(steps == 7, "every hang step ran, got " .. steps)
	NoErrors(henv, HK, "1280x1080, the hang's switches")
	collectgarbage("collect")
end

print("birg periphery ok")
