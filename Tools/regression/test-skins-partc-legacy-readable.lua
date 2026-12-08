-- test-skins-partc-legacy-readable.lua: the Legacy window reads over a busy world (DC-20261207-19): with page art off its page area is solid behind the glass while the window's rim keeps the Panel opacity, and after Blizzard's own card refresh every milestone number reads on its gem and every reward name on the panel, earned or not, under both HUD styles, on every card material at full Panel opacity and with larger text; a HUD style or text size change repaints the gems at once; and every texture in the window draws, while the skin's redraw writes none of Blizzard's anchors.
local Windows = dofile("Tools/regression/skins_windows.lua")
local Scene = dofile("Tools/render/scene.lua")
local S = Windows.S
local W = S.W

-- WCAG 2 AA for body text, the brief's bar for every label on this page.
local READABLE = 4.5
-- The skins_windows stand-in's points: the 15 milestone is earned, 25, 40 and 55 are ahead.
local POINTS = 18
-- Units in from the window's edge that the page art's rect reaches on every page (Blizzard_LegacyRewardTrack.xml,
-- Blizzard_LegacyChallenges.xml, Blizzard_LegacyTree.xml put it 1 to 10 units in); sampled points stay inside it.
local PAGE_EDGE = 12
local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
-- The tallest figures, 0 to 9, among the number role's faces, from each font's glyph bounds in em: PTSerif-Bold's run
-- 0.767 (Folio), AlegreyaSans ExtraBold's 0.696 (Lumen) and Barlow SemiBold's 0.723 (Medallions).
local FIGURE_EM = 0.77

local failures = {}
local function Check(ok, message)
	if not ok then failures[#failures + 1] = message end
end

local function Linear(c)
	return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end

local function Luminance(r, g, b)
	return 0.2126 * Linear(r) + 0.7152 * Linear(g) + 0.0722 * Linear(b)
end

local function Contrast(a, b)
	local la, lb = Luminance(a[1], a[2], a[3]), Luminance(b[1], b[2], b[3])
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

local function TextColor(text)
	local r, g, b = text:GetTextColor()
	return { r, g, b }
end

local function Contains(region, x, y)
	local left, right, bottom, top = region:GetLeft(), region:GetRight(), region:GetBottom(), region:GetTop()
	return left and right and bottom and top and x >= left and x <= right and y >= bottom and y <= top
end

-- OnPicture(region, x, y) -> whether region's picture covers x, y inside its rect: the kit's Diamond.png fills only the
-- square turned 45 degrees whose points touch the middle of each edge (its opaque pixels reach |dx| + |dy| of half its
-- size); every other texture fills its rect.
local function OnPicture(region, x, y)
	if not tostring(region:GetTexture()):lower():find("diamond%.png$") then
		return true
	end
	local halfWidth, halfHeight = region:GetWidth() / 2, region:GetHeight() / 2
	return math.abs(x - region:GetLeft() - halfWidth) / halfWidth + math.abs(y - region:GetBottom() - halfHeight) / halfHeight <= 1
end

local function Layered(frame, x, y, into, depth)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region:IsVisible() and region:IsRectValid() and region:GetEffectiveAlpha() > 0 and Contains(region, x, y) and OnPicture(region, x, y) then
			local layer, sublevel = region:GetDrawLayer()
			into[#into + 1] = { region = region, level = frame:GetFrameLevel(), layer = LAYERS[layer] or 1, sublevel = sublevel or 0, order = #into }
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() and depth < 12 then Layered(child, x, y, into, depth + 1) end
	end
	return into
end

-- Behind(roots, x, y) -> the colour and opacity the textures under roots draw at x, y, composited in the client's
-- order (frame level, draw layer, sublevel, creation) over nothing: what a player sees there before the world. A texture
-- with an invalid rect draws nothing, as in game.
local function Behind(roots, x, y)
	local drawn = {}
	for _, root in ipairs(roots) do Layered(root, x, y, drawn, 0) end
	table.sort(drawn, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		if a.layer ~= b.layer then return a.layer < b.layer end
		if a.sublevel ~= b.sublevel then return a.sublevel < b.sublevel end
		return a.order < b.order
	end)
	local colour, opacity = { 0, 0, 0 }, 0
	for _, piece in ipairs(drawn) do
		local region = piece.region
		local a = region:GetEffectiveAlpha()
		local r, g, b = region:GetVertexColor()
		local fill = region._state.ColorTexture
		if fill then r, g, b = fill[1], fill[2], fill[3] end
		colour = { colour[1] * (1 - a) + r * a, colour[2] * (1 - a) + g * a, colour[3] * (1 - a) + b * a }
		opacity = opacity + (1 - opacity) * a
	end
	return colour, opacity
end

local function Centre(region)
	return (region:GetLeft() + region:GetRight()) / 2, (region:GetBottom() + region:GetTop()) / 2
end

local function Gem(K, card)
	local diamond = K.Tokens.Texture("diamond")
	for _, region in ipairs({ card:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region:GetTexture() == diamond and region:IsVisible() then
			return region
		end
	end
end

-- SearchIcon(region) -> whether region is a search box's magnifier (SearchBoxTemplate, InputBoxTemplates.xml:209-220
-- at 9dc84f0). Kit.EditBox moves it when the skin applies, while its page is hidden, as staging does; that move is
-- queued for a follow-up, and the Legacy skin leaves the magnifier's anchors alone after it (Codex r4).
local function SearchIcon(region)
	local box = region:GetParent()
	return type(box) == "table" and rawget(box, "searchIcon") == region
end

-- FigureCorners(text) -> the corners of each figure's ink in text: as wide as its advance (the renderer's glyph advances,
-- Tools/render/glyphs.lua) and FIGURE_EM tall, centred on the text as the client centres a line.
local function FigureCorners(text)
	local path, size = text:GetFont()
	local content = text:GetText()
	local x, y = Centre(text)
	local left = x - Scene.TextWidth(content, size, path) / 2
	local half = FIGURE_EM * size / 2
	local corners = {}
	for i = 1, #content do
		for _, edge in ipairs({ Scene.TextWidth(content:sub(1, i - 1), size, path), Scene.TextWidth(content:sub(1, i), size, path) }) do
			corners[#corners + 1] = { left + edge, y - half }
			corners[#corners + 1] = { left + edge, y + half }
		end
	end
	return corners
end

-- FiguresRead(frame, card, label) checks the card's number at each corner of its figures against what the window draws
-- there: the gem where the corner falls on its diamond, the panel where it falls off (interrogate r5: 1.35-em gems left
-- the earned 15's figures on the dark panel at 1.02:1 while the ink still read against the gem's tint).
local function FiguresRead(frame, card, label)
	local ink, worst = TextColor(card.Level), math.huge
	for _, corner in ipairs(FigureCorners(card.Level)) do
		worst = math.min(worst, Contrast(ink, (Behind({ frame }, corner[1], corner[2]))))
	end
	Check(worst >= READABLE, label .. ": every figure of the " .. card.level .. " milestone's number reads at " .. string.format("%.2f", worst) .. ":1 on what the window draws behind it, under " .. READABLE)
end

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() and not SearchIcon(region) then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

-- UndrawnCount(frame) -> how many shown textures under frame have no valid rect, Blizzard's included but for the
-- search magnifiers. The stand-in starts its textures drawn, as Forever's XML anchors are (skins_windows.lua,
-- XmlDrawn), so an undrawn one was anchored while hidden and not again since.
local function UndrawnCount(frame)
	return #Undrawn(frame, {})
end

-- Made(B) -> the set of objects the stand-in made: Blizzard's own.
local function Made(B)
	local blizzard = {}
	for _, object in ipairs(B.made) do blizzard[object] = true end
	return blizzard
end

local function Textures(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do Textures(child, into) end
	return into
end

-- CountAnchors(B, frame) -> a counter of every SetPoint and ClearAllPoints, from now on, on the textures under frame
-- that the stand-in did not make.
local function CountAnchors(B, frame)
	local blizzard, count = Made(B), { n = 0 }
	for _, texture in ipairs(Textures(frame, {})) do
		if not blizzard[texture] then
			for _, method in ipairs({ "SetPoint", "ClearAllPoints" }) do
				local original = texture[method]
				texture[method] = function(self, ...)
					count.n = count.n + 1
					return original(self, ...)
				end
			end
		end
	end
	return count
end

local secretRefreshes = 0

-- SecretColours(env, card) makes the card's refresh leave its level and name in a secret colour, as a colour set from a
-- secret value does: SetTextColor adds the VertexColor aspect and GetTextColor then answers secrets
-- (SimpleFontStringAPIDocumentation.lua 366-381 and 675-687 at Forever commit 9dc84f0).
local function SecretColours(env, card)
	local blizzard = card.Refresh
	card.Refresh = function(self, ...)
		blizzard(self, ...)
		for _, text in ipairs({ self.Level, self.RewardName }) do
			local r, g, b = text:GetTextColor()
			text:SetTextColor(env.Secret(r), env.Secret(g), env.Secret(b))
		end
		secretRefreshes = secretRefreshes + 1
	end
end

local function ShowWindow(env, parts)
	for _, frame in ipairs(parts.show) do S.Show(frame) end
	env.RunTimers()
	W.Settle(env)
end

-- SelectPage(frame, page) shows one page and hides the others, as LegacySystemFrameMixin:SelectPage does
-- (Blizzard_LegacySystem.lua:70 at 9dc84f0).
local function SelectPage(env, frame, page)
	for _, key in ipairs({ "RewardTrackPage", "ChallengesPage", "TreePage" }) do
		frame[key]:SetShown(frame[key] == page)
	end
	env.RunTimers()
	W.Settle(env)
end

-- In combat, the skin waits for combat to end. Each sequence opens the window in combat on the reward track and
-- leaves combat with the cards hidden, then brings the reward track back as a player does:
-- closed: the window closed, then opened again on the reward track.
-- challenges: Challenges selected when combat ends, then the reward track selected again.
-- closedOnChallenges: closed on Challenges, opened again there, then the reward track selected.
local COMBAT = {
	closed = function(env, frame, parts)
		frame:Hide()
		env.SetCombat(false)
		W.Settle(env)
		ShowWindow(env, parts)
	end,
	challenges = function(env, frame)
		SelectPage(env, frame, frame.ChallengesPage)
		env.SetCombat(false)
		W.Settle(env)
		SelectPage(env, frame, frame.RewardTrackPage)
	end,
	closedOnChallenges = function(env, frame)
		SelectPage(env, frame, frame.ChallengesPage)
		frame:Hide()
		env.SetCombat(false)
		W.Settle(env)
		S.Show(frame)
		env.RunTimers()
		W.Settle(env)
		SelectPage(env, frame, frame.RewardTrackPage)
	end,
}

-- Open(style, opts) -> env, K, the Legacy window shown as a player opens it: Skins on, Blizzard_LegacySystem loaded,
-- the window shown, its reward track page setting up its cards while they are hidden and refreshing them at the
-- player's points. opts.combat names a COMBAT sequence; opts.secretColours leaves each card's text in a secret colour
-- after Blizzard's refresh; opts.before(env) runs once the stand-in is built, before the skin loads; opts.settings
-- lists { module, key, value } written before the skin applies; opts.screen is { width, height }, 1920 by 1080 when absent;
-- opts.uiScale and opts.size set the game's UI scale and the Interface size as Stubs.NewEnv takes them.
local function Open(style, opts)
	opts = opts or {}
	local B, parts
	local screen = opts.screen or {}
	local env, K = S.New({ width = screen[1], height = screen[2], uiScale = opts.uiScale, size = opts.size, before = function(e)
		B = S.Blizzard(e)
		parts = select(2, Windows.Build("legacy", e, B))
		if opts.secretColours then
			local progress = e.LegacySystemFrame.RewardTrackPage.LegacyRewardProgressFrame
			local init, secret = progress.Init, {}
			progress.Init = function(self)
				init(self)
				for _, card in ipairs(self.Elements) do
					if not secret[card] then
						secret[card] = true
						SecretColours(e, card)
					end
				end
			end
		end
		if opts.before then opts.before(e) end
	end })
	K.Options.Write("HudStyle", "style", style)
	for _, setting in ipairs(opts.settings or {}) do K.Options.Write(setting[1], setting[2], setting[3]) end
	if opts.skinOff then K.Options.Write("Skins", "legacy.enabled", false) end
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_LegacySystem")
	local frame = env.LegacySystemFrame
	if opts.combat then
		env.SetCombat(true)
		ShowWindow(env, parts)
		COMBAT[opts.combat](env, frame, parts)
	else
		ShowWindow(env, parts)
	end
	return env, K, frame, B
end

-- PageArea(frame) -> points across the window's page area, clear of its rim.
local function PageArea(frame)
	local points = {}
	local left, right, bottom, top = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
	for i = 0, 8 do
		for j = 0, 8 do
			points[#points + 1] = { left + PAGE_EDGE + (right - left - 2 * PAGE_EDGE) * i / 8, bottom + PAGE_EDGE + (top - bottom - 2 * PAGE_EDGE) * j / 8 }
		end
	end
	return points
end

local function Glass(K, frame)
	return { K.Skin.Parts(frame).backdrop }
end

-- PanelContrast(K, frame, text) -> how text's colour contrasts with what the window draws behind its centre.
local function PanelContrast(K, frame, text)
	local x, y = Centre(text)
	return Contrast(TextColor(text), Behind(Glass(K, frame), x, y))
end

local function Opaque(K, frame, label)
	local worst = 1
	for _, p in ipairs(PageArea(frame)) do
		local _, opacity = Behind(Glass(K, frame), p[1], p[2])
		worst = math.min(worst, opacity)
	end
	Check(worst >= 0.99, label .. ": the page area must be solid behind the glass with page art off, got opacity " .. string.format("%.3f", worst))
end

local function Rim(K, frame)
	local x, y = frame:GetLeft() + 2, (frame:GetBottom() + frame:GetTop()) / 2
	return select(2, Behind(Glass(K, frame), x, y))
end

-- FirstShow(K, frame, label) checks, while the reward track shows, that every texture KstyleUI drew on the window's
-- backdrop and every milestone gem has a valid rect.
local function FirstShow(K, frame, label)
	local backdrop = #Undrawn(K.Skin.Parts(frame).backdrop, {})
	Check(backdrop == 0, label .. ": " .. backdrop .. " of the backdrop's shown textures have no valid rect on show")
	for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
		local gem = Gem(K, card)
		Check(gem ~= nil, label .. ": the " .. card.level .. " milestone shows its gem on the reward track")
		Check(gem == nil or gem:IsRectValid(), label .. ": the " .. card.level .. " milestone's gem has no valid rect on show")
	end
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, frame = Open(style)
	local label = "legacy (" .. style .. ")"
	local track = frame.RewardTrackPage
	local cards = track.LegacyRewardProgressFrame:GetElements()

	FirstShow(K, frame, label .. " on its first open")
	Opaque(K, frame, label)
	local rim = Rim(K, frame)
	K.Options.Write("Widgets", "panelOpacity", 0.5)
	W.Settle(env)
	Opaque(K, frame, label .. " at Panel opacity 0.5")
	local thinRim = Rim(K, frame)
	Check(thinRim < rim and thinRim < 0.99, label .. ": the window's rim keeps the Panel opacity, see-through at 0.5, got " .. string.format("%.3f", thinRim) .. " from " .. string.format("%.3f", rim))

	local function Readable(text, what)
		local ratio = PanelContrast(K, frame, text)
		Check(ratio >= READABLE, label .. ": " .. what .. " reads at " .. string.format("%.2f", ratio) .. ":1 on the panel, under " .. READABLE)
	end
	Readable(track.Points, "the points")
	Readable(track.PointsLabel, "the Legacy Points label")

	local function Milestones(points, when)
		for _, card in ipairs(cards) do
			card:Refresh(points, points, false)
		end
		local earnedGem, aheadGem
		for _, card in ipairs(cards) do
			local earned = card.level <= points
			local state = (earned and "earned " or "unearned ") .. card.level .. " " .. when
			local gem = Gem(K, card)
			Check(gem ~= nil, label .. ": the " .. state .. " milestone has its gem")
			if gem then
				local _, fontSize = card.Level:GetFont()
				local x, y = Centre(card.Level)
				local width, height = gem:GetWidth() or 0, gem:GetHeight() or 0
				Check(Contains(gem, x, y) and width > fontSize and height > fontSize, label .. ": the " .. state .. " milestone number sits on a gem wider and taller than its text, got " .. string.format("%.1f by %.1f for size %.1f", width, height, fontSize))
				local gr, gg, gb = gem:GetVertexColor()
				local ratio = Contrast(TextColor(card.Level), { gr, gg, gb })
				Check(ratio >= READABLE, label .. ": the " .. state .. " milestone number reads at " .. string.format("%.2f", ratio) .. ":1 on its gem, under " .. READABLE)
				FiguresRead(frame, card, label .. " " .. when)
				if earned then earnedGem = Luminance(gr, gg, gb) else aheadGem = Luminance(gr, gg, gb) end
			end
			Readable(card.RewardName, "the " .. state .. " reward name")
		end
		Check(earnedGem and aheadGem and earnedGem > aheadGem, label .. ": an earned milestone's gem is brighter than one ahead " .. when)
		local earnedName, aheadName = TextColor(cards[1].RewardName), TextColor(cards[#cards].RewardName)
		Check(Luminance(earnedName[1], earnedName[2], earnedName[3]) > Luminance(aheadName[1], aheadName[2], aheadName[3]), label .. ": an earned reward's name is brighter than one not yet earned " .. when)
	end
	Milestones(POINTS, "at 18 points")
	Milestones(30, "after Blizzard refreshes the track at 30 points")

	K.Options.Write("Skins", "legacy.pageArt", true)
	Check(track.Background:GetAlpha() == 1 and frame.ChallengesPage.Background:GetAlpha() == 1 and frame.TreePage.Background:GetAlpha() == 1, label .. ": Page art shows Blizzard's art on every page")
	K.Options.Write("Skins", "legacy.pageArt", false)
	Check(track.Background:GetAlpha() == 0 and frame.TreePage.Background:GetAlpha() == 0, label .. ": switching Page art off hides it again")

	track:Hide()
	S.Show(frame.ChallengesPage)
	W.Settle(env)
	Opaque(K, frame, label .. " on the Challenges page")
	local undrawn = UndrawnCount(frame.ChallengesPage)
	Check(undrawn == 0, label .. ": the Challenges page, chosen after the window opened, has " .. undrawn .. " undrawn textures")
	frame.ChallengesPage:Hide()
	S.Show(frame.TreePage)
	W.Settle(env)
	Opaque(K, frame, label .. " on the Tree page")
	undrawn = UndrawnCount(frame.TreePage)
	Check(undrawn == 0, label .. ": the Tree page, chosen after the window opened, has " .. undrawn .. " undrawn textures")

	Check(#Undrawn(K.Skin.Parts(frame).backdrop, {}) == 0, label .. ": KstyleUI's backdrop draws on the Tree page")
	Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

-- Opened in combat and left with the cards hidden when combat ends, the reward track shown again draws the solid panel
-- and every gem, and every number reads (DC-20261207-19 reviews r1 and r2).
local function AfterCombat(sequence, style)
	local env, K, frame = Open(style, { combat = sequence })
	local label = "legacy (" .. style .. ") after combat, " .. sequence
	FirstShow(K, frame, label)
	Opaque(K, frame, label)
	for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
		local gem = Gem(K, card)
		if gem then
			local gr, gg, gb = gem:GetVertexColor()
			local ratio = Contrast(TextColor(card.Level), { gr, gg, gb })
			Check(ratio >= READABLE, label .. ": the " .. card.level .. " milestone number reads at " .. string.format("%.2f", ratio) .. ":1 on its gem")
		end
	end
	Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

for _, sequence in ipairs({ "closed", "challenges", "closedOnChallenges" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		AfterCombat(sequence, style)
	end
end

-- A card whose text colour turns secret: the hook never compares the secret and puts KstyleUI's colours back.
local function SecretColoursCheck()
	local label = "legacy with secret text colours"
	local opened, env, K, frame = pcall(Open, "medallions", { secretColours = true })
	if not opened then
		Check(false, label .. ": the window opens and Blizzard refreshes its cards without an error, got " .. tostring(env))
		return
	end
	local cards = frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()
	local before = secretRefreshes
	local ok, err = pcall(function()
		for _, card in ipairs(cards) do card:Refresh(POINTS, POINTS, false) end
	end)
	Check(ok, label .. ": Blizzard's refresh runs without an error, got " .. tostring(err))
	Check(secretRefreshes - before == #cards, label .. ": control: each card's refresh left its text in a secret colour, " .. (secretRefreshes - before) .. " of " .. #cards)
	Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	for _, card in ipairs(cards) do
		local earned = card.level <= POINTS
		for _, pair in ipairs({ { card.Level, earned and "plaqueFill" or "white" }, { card.RewardName, earned and "textEmphasis" or "muted" } }) do
			local r, g, b = pair[1]:GetTextColor()
			local wr, wg, wb = K.Widgets.Rgba(pair[2])
			Check(not env.issecretvalue(r) and W.Near(r, wr) and W.Near(g, wg) and W.Near(b, wb), label .. ": the " .. card.level .. " card's text takes " .. pair[2] .. " again")
		end
	end
end
SecretColoursCheck()

do
	local env, K, frame = Open("medallions", { skinOff = true })
	Check(not K.Skin.IsSkinned(frame, "Window"), "with the Legacy skin off the window keeps Blizzard's look")
	for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
		local shade = card.level <= POINTS and 1 or 0.5
		local colour = TextColor(card.RewardName)
		Check(W.Near(colour[1], shade) and W.Near(colour[2], shade) and W.Near(colour[3], shade), "with the Legacy skin off a reward name keeps Blizzard's colour")
		Check(Gem(K, card) == nil, "with the Legacy skin off no gem is drawn")
	end
	Check(#env._errors == 0, tostring(env._errors[1]))
end

local function Drawn(frame, label)
	local undrawn = UndrawnCount(frame)
	Check(undrawn == 0, label .. ": " .. undrawn .. " of the shown textures in the window are undrawn")
end

-- The look changes while a page is hidden, as a Panel opacity, HUD style or scale change does with Legacy open on
-- another page, and the player walks the pages: each shows the skin whole (Codex r3: the reward track's bar stayed
-- undrawn after a restyle on Challenges).
local RESTYLES = {
	["Panel opacity"] = function(K, i) K.Options.Write("Widgets", "panelOpacity", i % 2 == 0 and 0.6 or 0.8) end,
	["HUD style"] = function(K, i) K.Options.Write("HudStyle", "style", i % 2 == 0 and "frames" or "medallions") end,
	["scale"] = function(K) K.Callbacks.Fire("ScaleChanged") end,
}
for _, name in ipairs({ "Panel opacity", "HUD style", "scale" }) do
	local env, K, frame = Open("medallions")
	for i, key in ipairs({ "ChallengesPage", "TreePage", "RewardTrackPage", "TreePage", "ChallengesPage" }) do
		RESTYLES[name](K, i)
		W.Settle(env)
		SelectPage(env, frame, frame[key])
		Drawn(frame, "legacy after a " .. name .. " change, then " .. key)
	end
	Check(#env._errors == 0, tostring(env._errors[1]))
end

-- Forever shows a list's scroll thumb on its own once the list outgrows its box (ScrollBarMixin:Update, ScrollBar.lua
-- 255 at 9dc84f0), so the thumb shows while its scroll bar stays open.
do
	local thumb
	local env, _, frame = Open("medallions", { before = function(e)
		thumb = e.LegacySystemFrame.ChallengesPage.CategoryList.ScrollBar.Thumb
		thumb:Hide()
	end })
	SelectPage(env, frame, frame.ChallengesPage)
	thumb:Show()
	W.Settle(env)
	Drawn(frame, "legacy: the challenge list's thumb shown after the page opened")
	Check(#env._errors == 0, tostring(env._errors[1]))
end

-- Steel window buttons turned on with the Tree page open, after the window opened on the reward track with it off, draws
-- the Apply button's steel surface and top line (Codex r4 Major 1: both stayed undrawn until the page showed again).
do
	local env, K, frame = Open("medallions", { settings = { { "Skins", "steelButtons", false } } })
	SelectPage(env, frame, frame.TreePage)
	K.Options.Write("Skins", "steelButtons", true)
	W.Settle(env)
	Check(frame.TreePage:IsVisible(), "legacy: the Tree page stays open through the Steel window buttons change")
	local apply = K.Skin.Parts(frame.TreePage.LegacyTreeTraitPanel.ApplyButton)
	for _, key in ipairs({ "material", "topLine" }) do
		local texture = apply[key]
		Check(texture:IsVisible() and texture:IsRectValid(), "legacy: the Apply button's steel " .. key .. " draws when Steel window buttons is turned on with the Tree page open")
	end
	Drawn(frame, "legacy: Steel window buttons turned on with the Tree page open")
	Check(#env._errors == 0, tostring(env._errors[1]))
end

-- Kit.EditBox clears and sets each search magnifier's anchor once when the skin applies, as staging does. Walking the
-- pages after that writes no magnifier anchor (Codex r4: the redraw cleared and set both again on first show).
do
	local ANCHOR_WRITES = { "ClearAllPoints", "SetPoint" }
	local writes = {}
	local function Magnifiers(frame)
		return { frame.ChallengesPage.CategoryList.SearchBox.searchIcon, frame.TreePage.LegacyTreeTraitPanel.SearchBox.searchIcon }
	end
	local env, _, frame = Open("medallions", { before = function(e)
		for _, icon in ipairs(Magnifiers(e.LegacySystemFrame)) do
			local count = {}
			writes[icon] = count
			for _, method in ipairs(ANCHOR_WRITES) do
				local original = icon[method]
				count[method] = 0
				icon[method] = function(self, ...)
					count[method] = count[method] + 1
					return original(self, ...)
				end
			end
		end
	end })
	for _, key in ipairs({ "ChallengesPage", "TreePage", "RewardTrackPage", "ChallengesPage", "TreePage" }) do
		SelectPage(env, frame, frame[key])
	end
	for i, icon in ipairs(Magnifiers(frame)) do
		local count = writes[icon]
		Check(count.ClearAllPoints == 1 and count.SetPoint == 1, "legacy: search magnifier " .. i .. " has only the apply's anchor writes after the pages show, 1 ClearAllPoints and 1 SetPoint, got " .. count.ClearAllPoints .. " and " .. count.SetPoint)
	end
	Check(#env._errors == 0, tostring(env._errors[1]))
end

-- KeepSpare(e) has the pool hand the track one card fewer, so the last card is first made and shown by the Init that
-- HandSpare(env, frame) starts by showing the reward track, as Forever's pool makes a card the page has not had before
-- (RewardTrackTemplates.lua 34 to 55 at 9dc84f0). HandSpare returns that card.
local function KeepSpare(e)
	local progress = e.LegacySystemFrame.RewardTrackPage.LegacyRewardProgressFrame
	progress.stock = progress.stock - 1
end

local function HandSpare(env, frame)
	local progress = frame.RewardTrackPage.LegacyRewardProgressFrame
	progress.stock = progress.stock + 1
	SelectPage(env, frame, frame.RewardTrackPage)
	return progress:GetElements()[progress.stock]
end

-- ProfileWith(K, field, value) moves to a copy of the current profile whose Legacy field is value, as a player switching
-- to another profile does.
local profiles = 0
local function ProfileWith(K, field, value)
	local legacy = K.Store.Module("Skins").legacy
	local kept = legacy[field]
	legacy[field] = value
	profiles = profiles + 1
	local name = "Legacy " .. profiles
	K.Store.CopyProfile(K.Store.ProfileName(), name)
	legacy[field] = kept
	K.Store.SetProfile(name)
end

local SWITCHES = {
	{ name = "the Legacy skin",
		off = function(K) K.Options.Write("Skins", "legacy.enabled", false) end,
		on = function(K) K.Options.Write("Skins", "legacy.enabled", true) end },
	{ name = "Skins",
		off = function(K) K.Modules.Disable("Skins") end,
		on = function(K) K.Modules.Enable("Skins") end },
	{ name = "a profile with the Legacy skin",
		off = function(K) ProfileWith(K, "enabled", false) end,
		on = function(K) ProfileWith(K, "enabled", true) end },
}

local function ReadsOnGems(K, frame, cards, label)
	for _, card in ipairs(cards) do
		local gem = Gem(K, card)
		Check(gem ~= nil and gem:IsRectValid(), label .. ": the " .. card.level .. " milestone shows a drawn gem")
		if gem then
			local ratio = Contrast(TextColor(card.Level), { gem:GetVertexColor() })
			Check(ratio >= READABLE, label .. ": the " .. card.level .. " milestone number reads at " .. string.format("%.2f", ratio) .. ":1 on its gem")
			FiguresRead(frame, card, label)
		end
	end
end

-- Switched off, the skin writes nothing: no texture is anchored again, Blizzard's card colours stand after its refresh
-- and a card Blizzard sets up keeps its own art. Switched back on, the page in view reads and draws at once
-- (Codex r3 Major 4; interrogate V4 and V5).
local function SwitchedOff(switch)
	local label = "legacy with " .. switch.name .. " off"
	local env, K, frame, B = Open("medallions", { before = KeepSpare })
	local track = frame.RewardTrackPage
	switch.off(K)
	W.Settle(env)
	local anchors = CountAnchors(B, frame)
	SelectPage(env, frame, frame.TreePage)
	SelectPage(env, frame, frame.ChallengesPage)
	local spare = HandSpare(env, frame)
	local cards = track.LegacyRewardProgressFrame:GetElements()
	Check(anchors.n == 0, label .. ": the skin anchored textures " .. anchors.n .. " times while off")
	for _, card in ipairs(cards) do
		local shade = card.level <= POINTS and 1 or 0.5
		local level, name = TextColor(card.Level), TextColor(card.RewardName)
		Check(W.Near(level[1], shade) and W.Near(name[1], shade), label .. ": the " .. card.level .. " card keeps Blizzard's colours after its refresh")
	end
	Check(spare:IsVisible() and Gem(K, spare) == nil and spare.LevelSquare:GetAlpha() == 1, label .. ": a card Blizzard sets up while off keeps its level square and gets no gem")
	switch.on(K)
	W.Settle(env)
	ReadsOnGems(K, frame, cards, label .. ", switched back on with the reward track open")
	Drawn(frame, label .. ", switched back on with the reward track open")
	Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))

	env, K, frame = Open("medallions")
	switch.off(K)
	W.Settle(env)
	SelectPage(env, frame, frame.TreePage)
	switch.on(K)
	W.Settle(env)
	Drawn(frame, label .. ", switched back on with the Tree page open")
	Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

for _, switch in ipairs(SWITCHES) do
	SwitchedOff(switch)
end

-- A card the pool hands the track after the skin applied is set up in Init while the track is still hidden, so its
-- gem is laid out hidden too; it draws and reads once the track shows.
do
	local env, K, frame = Open("medallions", { before = KeepSpare })
	SelectPage(env, frame, frame.ChallengesPage)
	local spare = HandSpare(env, frame)
	Check(spare:IsVisible(), "legacy: the pool's new card shows on the reward track")
	ReadsOnGems(K, frame, { spare }, "legacy: a card the pool hands the track after the skin applied")
	Check(#env._errors == 0, tostring(env._errors[1]))
end

-- Positive control: with the skin on, the same walk anchors the skin's textures laid out on hidden pages again, so the
-- counter above sees the writes it says did not happen.
do
	local env, _, frame, B = Open("medallions")
	local anchors = CountAnchors(B, frame)
	SelectPage(env, frame, frame.TreePage)
	SelectPage(env, frame, frame.ChallengesPage)
	Check(anchors.n > 0, "legacy kept on: the counter records the skin anchoring the textures of pages chosen later")
end

-- Everything that can reach the window after the skin applied, as a player meets it: both Page art choices, a profile
-- that changes Page art, theme, scale, HUD style and Panel opacity changes, the pages walked (Blizzard's Init and
-- Refresh, each page's show), the window reopened, and the side tabs and Apply hovered.
local function Entries(env, K, frame)
	local apply = frame.TreePage.LegacyTreeTraitPanel.ApplyButton
	return {
		function() K.Options.Write("Skins", "legacy.pageArt", true) end,
		function() K.Options.Write("Skins", "legacy.pageArt", false) end,
		function() ProfileWith(K, "pageArt", true) end,
		function() K.Callbacks.Fire("ThemeChanged") end,
		function() K.Callbacks.Fire("ScaleChanged") end,
		function() K.Options.Write("HudStyle", "style", "frames") end,
		function() K.Options.Write("Widgets", "panelOpacity", 0.6) end,
		function()
			SelectPage(env, frame, frame.ChallengesPage)
			SelectPage(env, frame, frame.TreePage)
			SelectPage(env, frame, frame.RewardTrackPage)
		end,
		function()
			frame:Hide()
			W.Settle(env)
			S.Show(frame)
		end,
		function()
			for _, tab in ipairs(frame.Tabs) do
				W.Enter(tab)
				W.Leave(tab)
			end
			SelectPage(env, frame, frame.TreePage)
			W.Enter(apply)
			W.Leave(apply)
			SelectPage(env, frame, frame.RewardTrackPage)
		end,
	}
end

local SETTERS = { "SetAlpha", "SetPoint", "ClearAllPoints", "SetAllPoints", "SetTextColor", "SetVertexColor", "SetColorTexture",
	"SetTexture", "SetAtlas", "Show", "Hide", "SetShown", "SetSize", "SetWidth", "SetHeight", "SetFont", "SetFontObject",
	"SetTexCoord", "SetDesaturated", "SetFrameLevel", "SetStatusBarTexture", "SetStatusBarColor", "SetDrawLayer" }
local LEGACY_FILE = "KstyleUI_Skins/PartC/Legacy.lua"

local function Objects(frame, into)
	into[#into + 1] = frame
	for _, region in ipairs({ frame:GetRegions() }) do into[#into + 1] = region end
	for _, child in ipairs({ frame:GetChildren() }) do Objects(child, into) end
	return into
end

-- CountLegacyWrites(frame) -> a counter of every setter call, from now on, on any object under frame, Blizzard's or
-- the skin's, made with Legacy.lua on the stack: any path into the skin's own code, whichever entry it came by.
local function CountLegacyWrites(frame)
	local count = { n = 0 }
	for _, object in ipairs(Objects(frame, {})) do
		for _, setter in ipairs(SETTERS) do
			local original = object[setter]
			if type(original) == "function" then
				object[setter] = function(self, ...)
					if debug.traceback():find(LEGACY_FILE, 1, true) then count.n = count.n + 1 end
					return original(self, ...)
				end
			end
		end
	end
	return count
end

local PAGE_ART = { { "RewardTrackPage", "Background" }, { "RewardTrackPage", "Icon" }, { "ChallengesPage", "Background" }, { "TreePage", "Background" } }

local function Rgb(...)
	local out = {}
	for i = 1, select("#", ...) do out[i] = string.format("%.3f", (select(i, ...)) or -1) end
	return table.concat(out, ",")
end

-- LegacyState(K, frame, env) -> what the Legacy skin sets, by name: each Page art alpha, each card's number, name and
-- gem colours, each gem's size, and how many textures are undrawn on each page once the player walks to it.
local function LegacyState(K, frame, env)
	local rows = {}
	for _, key in ipairs(PAGE_ART) do
		rows[#rows + 1] = { "Page art " .. key[1] .. "." .. key[2], string.format("%.2f", frame[key[1]][key[2]]:GetAlpha()) }
	end
	for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
		local gem = Gem(K, card)
		rows[#rows + 1] = { "the " .. card.level .. " card's number", Rgb(card.Level:GetTextColor()) }
		rows[#rows + 1] = { "the " .. card.level .. " card's name", Rgb(card.RewardName:GetTextColor()) }
		rows[#rows + 1] = { "the " .. card.level .. " card's gem", gem and Rgb(gem:GetVertexColor()) or "none" }
		rows[#rows + 1] = { "the " .. card.level .. " card's gem size", gem and string.format("%.1f", gem:GetWidth()) or "none" }
	end
	for _, key in ipairs({ "ChallengesPage", "TreePage", "RewardTrackPage" }) do
		SelectPage(env, frame, frame[key])
		rows[#rows + 1] = { "textures undrawn on " .. key, tostring(UndrawnCount(frame)) }
	end
	return rows
end

-- Switched off by its switch, the module or a profile, the skin's own code writes nothing whatever reaches the window
-- (Codex r3b: Page art through a profile change). Switched on again, everything the skin sets matches a window opened
-- fresh on the same settings, Page art saved while the module was off included.
local FINAL = { { "HudStyle", "style", "frames" }, { "Widgets", "panelOpacity", 0.6 }, { "Skins", "legacy.pageArt", true } }

local function MatchesFresh(K, frame, env, label)
	local fenv, fK = S.New({ before = function(e)
		Windows.Build("legacy", e, S.Blizzard(e))
	end })
	for _, setting in ipairs(FINAL) do fK.Options.Write(setting[1], setting[2], setting[3]) end
	fK.Modules.Enable("Skins")
	S.LoadAddOn(fenv, "Blizzard_LegacySystem")
	local fresh = fenv.LegacySystemFrame
	S.Show(fresh)
	fenv.RunTimers()
	W.Settle(fenv)
	local now, want = LegacyState(K, frame, env), LegacyState(fK, fresh, fenv)
	for i, row in ipairs(want) do
		Check(now[i] and now[i][2] == row[2], label .. ": " .. row[1] .. " is " .. tostring(now[i] and now[i][2]) .. ", a fresh window has " .. row[2])
	end
end

for _, switch in ipairs(SWITCHES) do
	local label = "legacy with " .. switch.name .. " off"
	local env, K, frame = Open("medallions")
	for _, page in ipairs({ frame.ChallengesPage, frame.TreePage, frame.RewardTrackPage }) do SelectPage(env, frame, page) end
	switch.off(K)
	W.Settle(env)
	local writes = CountLegacyWrites(frame)
	for _, entry in ipairs(Entries(env, K, frame)) do
		entry()
		env.RunTimers()
		W.Settle(env)
	end
	Check(writes.n == 0, label .. ": the skin's own code wrote " .. writes.n .. " times to the window while off")
	switch.on(K)
	env.RunTimers()
	W.Settle(env)
	MatchesFresh(K, frame, env, label .. ", switched back on")
	Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

-- Positive controls: with the skin on, the same entries write through the skin's own code, and the state matches a
-- fresh window, so the counter and the comparison above can each see what they say did not happen.
do
	local env, K, frame = Open("medallions")
	local writes = CountLegacyWrites(frame)
	for _, entry in ipairs(Entries(env, K, frame)) do
		entry()
		env.RunTimers()
		W.Settle(env)
	end
	Check(writes.n > 0, "legacy kept on: the counter records the skin's own writes")
	MatchesFresh(K, frame, env, "legacy kept on")
end

-- Each of the skin's textures is redrawn once each time its frame shows, also for cards Blizzard set up before the
-- skin applied, whose textures the card and the window both list (Codex r3b Minor). Forever's Init hides every card
-- and shows it again (RewardTrackTemplates.lua 39 to 52 at 9dc84f0), so a card can show more than once as its page
-- shows; the count is per show of the card.
do
	local env, K, frame = Open("medallions", { combat = "challenges" })
	local cards = frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()
	local visits, shows = {}, {}
	for _, card in ipairs(cards) do
		card:HookScript("OnShow", function(self) shows[self] = (shows[self] or 0) + 1 end)
	end
	local reanchor = K.Widgets.ReanchorRegion
	K.Widgets.ReanchorRegion = function(region)
		visits[region] = (visits[region] or 0) + 1
		return reanchor(region)
	end
	SelectPage(env, frame, frame.ChallengesPage)
	SelectPage(env, frame, frame.RewardTrackPage)
	K.Widgets.ReanchorRegion = reanchor
	for _, card in ipairs(cards) do
		local gem, shown = Gem(K, card), shows[card] or 0
		Check(shown > 0, "legacy after combat: control: the " .. card.level .. " card shows when the track does")
		Check(gem and (visits[gem] or 0) == shown, "legacy after combat: the " .. card.level .. " card's gem is redrawn " .. tostring(gem and visits[gem]) .. " times in " .. shown .. " shows of its card, once a show wanted")
	end
end

-- Every reward name and the points read on each card material at full Panel opacity, where its grain is strongest
-- (Codex, interrogate r4: on Slate at opacity 1 a name ahead read 4.40:1). Behind draws a grain at its tint, brighter
-- than any of its texels, so a pass here holds on every texel.
for _, material in ipairs({ "Glass", "Flat", "Slate", "ForgedTicks", "ForgedBrackets" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		local env, K, frame = Open(style, { settings = { { "Widgets", "cardMaterial", material }, { "Widgets", "panelOpacity", 1 } } })
		local label = "legacy (" .. style .. ") on " .. material .. " at Panel opacity 1"
		local texts = { { frame.RewardTrackPage.Points, "the points" } }
		for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
			texts[#texts + 1] = { card.RewardName, "the " .. card.level .. " reward name" }
		end
		for _, text in ipairs(texts) do
			local ratio = PanelContrast(K, frame, text[1])
			Check(ratio >= READABLE, label .. ": " .. text[2] .. " reads at " .. string.format("%.2f", ratio) .. ":1, under " .. READABLE)
		end
		Check(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	end
end

-- The milestone numbers follow the Skins and interface text sizes, and each gem follows its number, at once and in a
-- window opened at those sizes, so a number keeps its gem behind it as at the default size (Codex, interrogate r4: at
-- Skins text size 1.5 an earned 15 spilled off its 22-unit gem, and its dark ink read 1:1 on the panel). On a screen
-- over 1440 lines tall the smallest sizes take the number down to the readable text floor (Scale.TextFloor), where it
-- stops while the sizes shrink on, and its gem stops with it: a gem sized from the settings alone shrinks past it.
local LARGE_TEXT = { { "Skins", "text.size", 1.5 }, { "Appearance", "fontScale", 1.3 } }
local SMALL_TEXT = { { "Skins", "text.size", 0.8 }, { "Appearance", "fontScale", 0.8 } }

local function GemPerSize(K, card)
	local gem = Gem(K, card)
	local _, size = card.Level:GetFont()
	return gem and gem:GetWidth() / size or 0, size
end

for _, screen in ipairs({ { 1920, 1080 }, { 3840, 2160 } }) do
	local at = " at " .. screen[1] .. "x" .. screen[2]
	local _, dK, defaults = Open("frames", { screen = screen })
	local base, baseSize = GemPerSize(dK, defaults.RewardTrackPage.LegacyRewardProgressFrame:GetElements()[1])
	local floored = screen[2] > 1440
	local function Fits(K, frame, label, grew)
		local cards = frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()
		for _, card in ipairs(cards) do
			local ratio, size = GemPerSize(K, card)
			if grew then
				Check(size > baseSize * 1.5, label .. ": the " .. card.level .. " milestone's number grew from " .. baseSize .. " to " .. size)
			elseif floored then
				Check(size > baseSize * 0.8 * 0.8 * 1.02, label .. ": control: the " .. card.level .. " milestone's number stops at the text floor, " .. size .. " against " .. baseSize * 0.8 * 0.8 .. " from the sizes")
			end
			Check(ratio >= base * 0.97, label .. ": the " .. card.level .. " milestone's gem is " .. string.format("%.2f", ratio) .. " times its number's size, " .. string.format("%.2f", base) .. " at the default size")
		end
		ReadsOnGems(K, frame, cards, label)
	end
	for _, sizes in ipairs({ { LARGE_TEXT, "larger", true }, { SMALL_TEXT, "smaller", false } }) do
		local env, K, frame = Open("frames", { screen = screen })
		for _, setting in ipairs(sizes[1]) do K.Options.Write(setting[1], setting[2], setting[3]) end
		W.Settle(env)
		Fits(K, frame, "legacy with " .. sizes[2] .. " text set while the reward track shows" .. at, sizes[3])
		Check(#env._errors == 0, tostring(env._errors[1]))
		env, K, frame = Open("frames", { screen = screen, settings = sizes[1] })
		Fits(K, frame, "legacy opened with " .. sizes[2] .. " text" .. at, sizes[3])
		Check(#env._errors == 0, tostring(env._errors[1]))
	end
end

-- A HUD style change repaints each gem at once while the reward track shows, as the rest of the skin restyles, and so
-- does one that waits for combat to end after a profile switched Legacy back on (Codex, interrogate r4: the gem kept
-- the old style's colour until Blizzard next refreshed its card).
local function GemColours(K, frame)
	local out = {}
	for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
		local gem = Gem(K, card)
		out[#out + 1] = gem and Rgb(gem:GetVertexColor()) or "none"
	end
	return table.concat(out, " ")
end

do
	local _, fK, fresh = Open("medallions")
	local want = GemColours(fK, fresh)
	local env, K, frame = Open("frames")
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	W.Settle(env)
	local got = GemColours(K, frame)
	Check(got == want, "legacy: after a HUD style change with the reward track open the gems are " .. got .. ", a fresh Medallions window has " .. want)
	Check(#env._errors == 0, tostring(env._errors[1]))
end

do
	local _, fK, fresh = Open("frames")
	local want = GemColours(fK, fresh)
	local env, K, frame = Open("frames")
	local framesProfile = K.Store.ProfileName()
	K.Store.CopyProfile(framesProfile, "Medallions")
	K.Store.SetProfile("Medallions")
	K.Options.Write("HudStyle", "style", "medallions")
	K.Options.Write("Skins", "legacy.enabled", false)
	W.Settle(env)
	env.SetCombat(true)
	K.Store.SetProfile(framesProfile)
	env.SetCombat(false)
	env.RunTimers()
	W.Settle(env)
	local got = GemColours(K, frame)
	Check(got == want, "legacy switched back on by a profile in combat: after combat the gems are " .. got .. ", a fresh Frames window has " .. want)
	Check(#env._errors == 0, tostring(env._errors[1]))
end

-- A move to a screen with another pixel size snaps each gem to the new grid, with the reward track open and with Legacy
-- off across the move, as a window opened fresh on that screen does (interrogate r6: at 1440 lines a gem kept 1080's
-- 26 pixels, 34.667 of the new ones, where a fresh window has 35, because the number's size in units had not changed).
local function GemGeometry(K, frame)
	local out = {}
	for _, card in ipairs(frame.RewardTrackPage.LegacyRewardProgressFrame:GetElements()) do
		local gem = Gem(K, card)
		if gem then
			local x, y = Centre(gem)
			out[#out + 1] = string.format("%.3f@%.3f,%.3f", gem:GetWidth(), x - card:GetLeft(), y - card:GetTop())
		else
			out[#out + 1] = "none"
		end
	end
	return table.concat(out, " ")
end

local function MoveScreen(env, width, height)
	env.GetPhysicalScreenSize = function() return width, height end
	env.FireEvent("DISPLAY_SIZE_CHANGED")
	env.RunTimers()
	W.Settle(env)
end

-- The game's UI scale a player's screen runs at, as the pixel matrix renders it, so a unit is not a whole number of
-- pixels on the larger screen; with the Interface size KstyleUI picks for the screen (auto) and with one held fixed, where
-- the gem's share of the root's scale stays the same while the pixel's size in units changes (review of record).
local PLAYER_UI_SCALE = 768 / 1080

for _, style in ipairs({ "medallions", "frames" }) do
for _, size in ipairs({ "auto", 1 }) do
	local display = { uiScale = PLAYER_UI_SCALE, size = size }
	local _, fK, fresh = Open(style, { screen = { 2560, 1440 }, uiScale = display.uiScale, size = display.size })
	local want = GemGeometry(fK, fresh)
	for _, offAcross in ipairs({ false, true }) do
		local env, K, frame = Open(style, { uiScale = display.uiScale, size = display.size })
		local before = GemGeometry(K, frame)
		if offAcross then K.Options.Write("Skins", "legacy.enabled", false) end
		MoveScreen(env, 2560, 1440)
		if offAcross then
			K.Options.Write("Skins", "legacy.enabled", true)
			env.RunTimers()
			W.Settle(env)
		end
		local got = GemGeometry(K, frame)
		local label = "legacy " .. style .. " at Interface size " .. size .. (offAcross and " switched off across" or " open through") .. " a move from 1920x1080 to 2560x1440"
		Check(before ~= want, label .. ": control: the gems at 1080 lines differ from a fresh window's at 1440, " .. before)
		Check(got == want, label .. ": the gems are " .. got .. ", a fresh window has " .. want)
		Check(#env._errors == 0, tostring(env._errors[1]))
	end
end
end

if #failures > 0 then
	error(#failures .. " legacy readability failures:\n" .. table.concat(failures, "\n"))
end
print("skins part C legacy readable ok")
