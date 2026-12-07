-- test-skins-tracker.lua: the objective tracker skin keeps the skin font, with the interface's fallback, on every tracker text, draws one Lumen section cap (gem, tracked title, fading rule, quest count) with accent discs and quest-gold titles over Blizzard's blocks, moves each objective's count to the line's right, and its glass panel follows the tracker's content.
local S = dofile("Tools/regression/skins_env.lua")

local function FontSize(K, text, actual, requested)
	local factor = type(text.GetEffectiveScale) == "function" and K.Widgets.ScaleFactor(text) or 1
	local pixels = actual * factor / K.Scale.Pixel(1)
	return math.abs(actual - K.Widgets.FontSize(text, requested)) < 1e-8
		and math.abs(pixels - math.floor(pixels + 0.5)) < 1e-8
end
local Near = S.W.Near

local HOOKED = {
	GetProgressBar = true, GetTimerBar = true, AddModule = true, SetFontObject = true, UpdateHeaderPosition = true,
	SetCollapsed = true, SetHeader = true, UpdateHighlight = true, EndLayout = true, SetText = true,
}
local BLIZZARD_FACE, FALLBACK_FACE = "Fonts\\FRIZQT__.TTF", "Fonts\\ARIALN.TTF"
local BLIZZARD_GOLD = { r = 1, g = 0.82, b = 0 }
local THIN_SPACE = "\226\128\137"

local function FontPath(text)
	return (text:GetFont())
end

-- Plain(text) -> the font string's text without the thin spaces the caption role tracks letters with.
local function Plain(text)
	return (tostring(text:GetText()):gsub(THIN_SPACE, ""))
end

-- Unloadable(object) makes object refuse every KstyleUI face, as the game does with a font file it cannot load.
local function Unloadable(object)
	local set = object.SetFont
	object.SetFont = function(self, path, ...)
		if type(path) == "string" and path:find("KstyleUI", 1, true) then
			return false
		end
		set(self, path, ...)
		return true
	end
end

-- Holder(B, parent, labelOnBar) -> a stand-in progress bar (label on its Bar) or timer bar (label on the holder).
local function Holder(B, parent, labelOnBar)
	local holder = B.frame("Frame", parent)
	local bar = B.frame("StatusBar", holder)
	holder.Bar = bar
	bar:SetSize(labelOnBar and 180 or 128, labelOnBar and 15 or 10)
	bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	bar.BorderLeft, bar.BorderRight, bar.BorderMid = B.texture(bar), B.texture(bar), B.texture(bar)
	local owner = labelOnBar and bar or holder
	owner.Label = B.text(owner)
	return holder
end

-- Collapsible(B, header) gives a header Blizzard's minimise button, whose art SetCollapsed swaps.
local function Collapsible(B, header)
	header.MinimizeButton = B.frame("Button", header)
	header.MinimizeButton.Art = B.texture(header.MinimizeButton)
	function header.SetCollapsed() end
end

-- Children(env, parent) -> the KstyleUI frames made on parent, oldest first.
local function Children(env, parent)
	local out = {}
	for _, frame in ipairs(env._frames) do
		if frame:GetParent() == parent then
			out[#out + 1] = frame
		end
	end
	return out
end

-- Region(env, K, parent, kind, textureName) -> the first region of kind on a KstyleUI child frame of parent; a
-- texture must show textureName.
local function Region(env, K, parent, kind, textureName)
	for _, frame in ipairs(Children(env, parent)) do
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:GetObjectType() == kind and (not textureName or region:GetTexture() == (K.Tokens.Texture(textureName))) then
				return region, frame
			end
		end
	end
end

-- Caption(env, header, text) -> the KstyleUI font string reading text on a child frame of header, and its frame.
local function Caption(env, header, text)
	for _, frame in ipairs(Children(env, header)) do
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:GetObjectType() == "FontString" and Plain(region) == text then
				return region, frame
			end
		end
	end
end

-- Chevron(env, K, button) -> the KstyleUI chevron drawn on a child frame of button.
local function Chevron(env, K, button)
	return (Region(env, K, button, "Texture", "glyphChevron"))
end

-- POIButton(B, block) -> a stand-in ObjectiveTrackerPOIButtonTemplate hung off the block's title as
-- Blizzard_ObjectiveTrackerQuestPOIBlock.lua does: the 20-unit button's right edge 7 left of the title, its
-- 32-unit art centred on it (Blizzard_POIButton/POIButton.xml), and the Display frame's icon over it.
local function POIButton(B, block)
	local button = B.frame("Button", block)
	button:SetSize(20, 20)
	button:SetPoint("TOPRIGHT", block.HeaderText, "TOPLEFT", -7, 5)
	for _, key in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "Glow" }) do
		button[key] = B.texture(button)
		button[key]:SetPoint("CENTER")
	end
	button.Display = B.frame("Frame", button)
	button.Display.Icon = B.texture(button.Display)
	button.selected = false
	function button.IsSelected(self)
		return self.selected
	end
	return button
end

-- Block(B, module, title, quest, objectives) -> a stand-in ObjectiveTrackerQuestPOIBlockTemplate: the title font
-- string Blizzard colours in SetHeader and UpdateHighlight (Blizzard_ObjectiveTrackerBlock.lua), a POI button when
-- quest is set, and one pooled line per objective text, kept in usedLines and re-set on every layout as
-- AddObjective does.
local function Block(B, module, title, quest, objectives)
	local block = B.frame("Frame", module)
	block.HeaderText = B.text(block)
	block.HeaderText:SetPoint("TOPLEFT")
	block.title = title
	block.isHighlighted = false
	block.poiQuestID = quest
	block.poiIsComplete = false
	block.objectives = objectives or {}
	block.usedLines = {}
	for key, text in ipairs(block.objectives) do
		local line = B.frame("Frame", block)
		line.Text, line.Dash = B.text(line), B.text(line)
		line.Text:SetPoint("TOPLEFT")
		line.Text:SetPoint("RIGHT")
		line.Text:SetText(text)
		block.usedLines[key] = line
	end
	function block.SetHeader(self, text)
		self.HeaderText:SetText(text)
		self.HeaderText:SetTextColor(BLIZZARD_GOLD.r, BLIZZARD_GOLD.g, BLIZZARD_GOLD.b)
		self.HeaderText.colorStyle = BLIZZARD_GOLD
		for key, line in pairs(self.usedLines) do
			line.Text:SetText(self.objectives[key])
		end
	end
	function block.UpdateHighlight(self)
		local c = self.isHighlighted and { r = 1, g = 1, b = 1 } or BLIZZARD_GOLD
		self.HeaderText:SetTextColor(c.r, c.g, c.b)
		self.HeaderText.colorStyle = c
	end
	if quest then
		block.poiButton = POIButton(B, block)
	end
	block.nextBlock = false
	return block
end

-- Tracker(env, B, unloadable) -> a stand-in ObjectiveTrackerFrame that lays out as Blizzard's container does:
-- each layout re-anchors NineSlice's bottom to the last module with content, hides the frame when nothing is
-- tracked, and ends with self:UpdateHeaderPosition(). Each module lays its blocks out in the order of its
-- blocks list, chaining firstBlock and nextBlock, calls SetHeader on each block and ends with EndLayout, as
-- Blizzard_ObjectiveTrackerModule.lua does. p.layout is the Update captured before any hook, which a dirty
-- update runs, as DirtiableMixin does. Edit Mode, not the content, sizes the frame.
local function Tracker(env, B, unloadable)
	local p = { modules = {} }
	local tracker = B.frame("Frame", nil, "ObjectiveTrackerFrame")
	tracker.isCollapsed = false
	tracker.NineSlice = B.frame("Frame", tracker)
	tracker.Header = B.frame("Frame", tracker)
	tracker.Header.Background, tracker.Header.Text = B.texture(tracker.Header, "BACKGROUND"), B.text(tracker.Header)
	tracker.Header.Text:SetText("All Objectives")
	Collapsible(B, tracker.Header)
	for i, def in ipairs({
		{ height = 120, name = "Quests", quests = {
			{ "Riverglade Crocolisks", 101, { "0/4 Riverglade Crocolisk Hide", "Speak with Sergeant Hale" } },
			{ "The Lost Patrol", 102, { "Lost Patrol Found: 1/3" } },
		} },
		{ height = 60, name = "Achievements", quests = { { "Explore Riverglades" } } },
	}) do
		local module = B.frame("Frame", tracker)
		module.contentsHeight = def.height
		module.Header = B.frame("Frame", module)
		module.Header.Background, module.Header.Text = B.texture(module.Header, "BACKGROUND"), B.text(module.Header)
		module.Header.Text:SetText(def.name)
		Collapsible(B, module.Header)
		module.usedProgressBars, module.usedTimerBars = {}, {}
		module.blocks = {}
		for _, quest in ipairs(def.quests) do
			module.blocks[#module.blocks + 1] = Block(B, module, quest[1], quest[2], quest[3])
		end
		module.firstBlock = nil
		local progress, timer = Holder(B, module, true), Holder(B, module, false)
		function module.GetContentsHeight(self)
			return self.contentsHeight
		end
		function module.GetProgressBar(self, key)
			self.usedProgressBars[key] = progress
			return progress
		end
		function module.GetTimerBar(self, key)
			self.usedTimerBars[key] = timer
			return timer
		end
		function module.SetHeader(self, text)
			self.Header.Text:SetText(text)
		end
		function module.EndLayout() end
		function module.Update(self)
			local last
			self.firstBlock = nil
			for _, block in ipairs(self.blocks) do
				block.nextBlock = false
				block:SetHeader(block.title)
				if last then
					last.nextBlock = block
				else
					self.firstBlock = block
				end
				last = block
			end
			self:EndLayout()
		end
		p.modules[i] = module
	end
	function tracker.ForEachModule(self, fn)
		for _, module in ipairs(p.modules) do
			fn(module)
		end
	end
	function tracker.IsCollapsed(self)
		return self.isCollapsed
	end
	function tracker.UpdateHeaderPosition() end
	function tracker.Update(self)
		local last
		for _, module in ipairs(p.modules) do
			module:Update()
			last = module:GetContentsHeight() > 0 and module or last
		end
		if last then
			self.NineSlice:SetPoint("BOTTOM", last, "BOTTOM", 0, -10)
		end
		self._shown = last ~= nil
		self:UpdateHeaderPosition()
	end
	function tracker.SetCollapsed(self, collapsed)
		self.isCollapsed = collapsed
		self:Update()
	end
	p.layout = tracker.Update
	p.layout(tracker)

	env.GameFontHighlight = env.CreateFont("GameFontHighlight")
	env.GameFontHighlight:SetFont(FALLBACK_FACE, 12, "")
	env.ObjectiveTrackerLineFont, env.ObjectiveTrackerHeaderFont = env.CreateFont("ObjectiveTrackerLineFont"), env.CreateFont("ObjectiveTrackerHeaderFont")
	env.ObjectiveTrackerLineFont:SetFont(BLIZZARD_FACE, 12, "")
	env.ObjectiveTrackerHeaderFont:SetFont(BLIZZARD_FACE, 14, "")
	if unloadable then
		for _, object in ipairs({ env.ObjectiveTrackerLineFont, env.ObjectiveTrackerHeaderFont, tracker.Header.Text, p.modules[1].Header.Text }) do
			Unloadable(object)
		end
	end
	p.tracker = tracker
	return p
end

-- Edge(frame, side, blizzard) -> the Blizzard object and point that frame's TOP, BOTTOM, LEFT or RIGHT edge
-- hangs from, following anchors through KstyleUI's own frames, and the x and y offsets summed along the way.
-- blizzard is keyed by Blizzard objects, as B.snapshot() is.
local function Edge(frame, side, blizzard)
	for i = 1, frame:GetNumPoints() do
		local point, relative, relativePoint, x, y = frame:GetPoint(i)
		if point:find(side, 1, true) then
			x, y = x or 0, y or 0
			if blizzard[relative] then
				return relative, relativePoint, x, y
			end
			local object, objectPoint, dx, dy = Edge(relative, side, blizzard)
			return object, objectPoint, x + (dx or 0), y + (dy or 0)
		end
	end
end

-- The mockup at 1.348 px per unit: quest titles start 39 units from the panel's left edge, the discs 8 inside
-- it, and Blizzard puts titles blockOffsetX = 20 in from the tracker with the POI button's centre 17 left of them
-- (Blizzard_ObjectiveTrackerModule.lua, Blizzard_ObjectiveTrackerQuestPOIBlock.lua), so the panel starts 16 units
-- left of the tracker. Its top rises 4 units above the first shown module's header, whose text row the caption
-- takes, so the caption's centre sits 17 below the panel's top and the rule 30; its bottom hangs 8 below
-- Blizzard's NineSlice, which already hangs 10 below the content. The find-group button
-- (questFindGroupButtonSettings.offsetX = 5) reaches 5 right of the tracker.
local PANEL_LEFT, PANEL_TOP, PANEL_BOTTOM = 16, 4, 8
local FIND_GROUP_REACH = 5
local DISC_UNITS = 18

-- At the owner's interface scale (768 / 1080, where UIParent's units are KstyleUI's), the glass takes the story
-- rail's width, so the quest card shares one edge and one width with every left-rail card (round 2, Fable).

do
	local B, snap, p
	local env, K, ns = S.New({
		width = 2383, height = 1540, uiScale = 768 / 1080,
		before = function(env)
			B = S.Blizzard(env)
			p = Tracker(env, B)
			p.tracker:SetSize(260, 600)
			snap = B.snapshot()
		end,
	})
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_ObjectiveTracker")
	local tracker = p.tracker
	local panel = K.Skin.Parts(tracker).backdrop
	local _, _, leftX = Edge(panel, "LEFT", snap)
	local right, _, rightX = Edge(panel, "RIGHT", snap)
	assert(right == tracker, "the panel's right edge still hangs from the tracker")
	local scale = K.Widgets.ScaleFactor(tracker)
	local story = K.Setup.Story("DPS", false).tracker
	local glass = (tracker:GetWidth() - leftX + rightX) * scale
	assert(Near(glass, story.right - story.left, 0.6), "the glass is the story rail's width, got " .. tostring(glass))
	assert(Near(leftX, -K.Widgets.Snap(panel, PANEL_LEFT), K.Scale.Pixel()), "and still starts 16 left of the tracker, where Apply's Edit Mode anchor puts the rail's edge")
	assert(K.Setup.EditMode.TRACKER_LEFT == PANEL_LEFT, "Apply and the skin agree on that inset")
	-- That glass is barely wider than Blizzard's 260 units, so the right column steps in to the glass's padded edge:
	-- objective counts and the collapse chevron sit one window inset inside the border, not on it (polish audit A #1).
	local edge = rightX - K.Widgets.WindowInset(panel)
	assert(edge < 0, "the glass leaves less than one inset right of Blizzard's content here, got " .. tostring(edge))
	local quests = p.modules[1]
	for _, line in pairs(quests.blocks[1].usedLines) do
		for _, frame in ipairs({ line:GetChildren() }) do
			for _, region in ipairs({ frame:GetRegions() }) do
				if region:GetObjectType() == "FontString" and region:IsShown() then
					local _, relative, _, x = region:GetPoint(1)
					assert(relative == line.Text and Near(x, edge, K.Scale.Pixel()), "a count ends one inset inside the glass, got " .. tostring(x))
				end
			end
		end
	end
	local chevron = Chevron(env, K, quests.Header.MinimizeButton)
	local point, relative, relativePoint, x = quests.Header.MinimizeButton:GetPoint(1)
	assert(point == "CENTER" and relative == quests.Header and relativePoint == "RIGHT", "the collapse button centres on the header's right edge")
	assert(Near(x + chevron:GetWidth() / 2, edge, K.Scale.Pixel()), "so its chevron ends on the counts' edge, got " .. tostring(x))
	-- GetWidth is SecretWhenAnchoringSecret (SimpleScriptRegionAPIDocumentation.lua): a chevron whose measurements
	-- turn secret leaves the collapse button where it is instead of breaking the header's restyle (review of #773,
	-- finding 8).
	local veil = K.Widgets.FontString(quests.Header, "OVERLAY")
	veil:SetText(env.Secret("Quests"))
	chevron:GetParent():SetPoint("BOTTOM", veil, "BOTTOM")
	assert(env.issecretvalue(chevron:GetWidth()), "the chevron now measures in secrets")
	ns.Style.RestyleAll()
	assert(select(4, quests.Header.MinimizeButton:GetPoint(1)) == x, "a secret chevron width keeps the collapse button in place")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The glass panel hugs the tracker's content through every Blizzard layout -------------------------------

do
	local B, snap, p
	local env, K, ns = S.New({
		setup = S.CreateColor,
		before = function(env)
			B = S.Blizzard(env)
			p = Tracker(env, B)
			snap = B.snapshot()
		end,
	})
	local Style = ns.Style
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_ObjectiveTracker")
	assert(ns.Skins.IsApplied("tracker"), "the shown tracker is skinned once its addon has loaded")
	local tracker = p.tracker
	local quests = p.modules[1]
	local panel = K.Skin.Parts(tracker).backdrop
	assert(panel and panel:IsShown(), "a glass panel sits behind the tracker")
	assert(panel.chrome.shapeName == "window", "window-grade glass: the mockup cuts the tracker's corners 12 units")
	local function Top()
		return Edge(panel, "TOP", snap)
	end
	local function Bottom()
		return Edge(panel, "BOTTOM", snap)
	end
	local function Snap(units)
		return K.Widgets.Snap(panel, units)
	end
	local top, topPoint, _, topY = Top()
	assert(top == quests.Header and topPoint:find("TOP", 1, true), "the panel starts at the first shown module's header, the row the caption takes, not at the tracker's own header")
	assert(Near(topY, Snap(PANEL_TOP)), "the panel's top rises " .. PANEL_TOP .. " above that header's top, got " .. tostring(topY))
	local bottom, bottomPoint, _, bottomY = Bottom()
	assert(bottom == tracker.NineSlice and bottomPoint == "BOTTOM", "with quests tracked, the panel ends where Blizzard's content ends, not at the tracker's Edit Mode height: " .. tostring(bottomPoint))
	assert(Near(bottomY, -Snap(PANEL_BOTTOM)), "the panel ends " .. PANEL_BOTTOM .. " below Blizzard's content, got " .. tostring(bottomY))
	local pad, pixel = K.Widgets.WindowInset(panel), K.Scale.Pixel()
	local function Sides()
		local left, leftPoint, leftX = Edge(panel, "LEFT", snap)
		local right, rightPoint, rightX = Edge(panel, "RIGHT", snap)
		assert(left == tracker and leftPoint:find("LEFT", 1, true), "the panel's left edge hangs from the tracker's left")
		assert(right == tracker and rightPoint:find("RIGHT", 1, true), "the panel's right edge hangs from the tracker's right")
		return leftX, rightX
	end
	local leftX, rightX = Sides()
	assert(Near(leftX, -Snap(PANEL_LEFT), pixel), "the panel starts " .. PANEL_LEFT .. " left of the tracker, so titles sit 36 from its edge and the POI discs 10 inside it, got " .. tostring(leftX))
	assert(Near(rightX, pad, pixel), "the panel gives the quest text the design's padding on the right, got " .. tostring(rightX))
	assert(rightX >= FIND_GROUP_REACH, "the find-group button sits inside the panel")

	for _, header in ipairs({ tracker.Header, quests.Header }) do
		local chevron = Chevron(env, K, header.MinimizeButton)
		assert(header.MinimizeButton.Art:GetAlpha() == 0 and chevron, "Blizzard's red and yellow collapse buttons become KstyleUI chevrons")
		header:SetCollapsed(true)
		assert(S.W.LastCall(chevron, "SetTexCoord")[3] == 0, "collapsed, the chevron points down to open")
		header:SetCollapsed(false)
		assert(S.W.LastCall(chevron, "SetTexCoord")[3] == 1, "open, it points up to collapse")
	end
	tracker:SetCollapsed(true)
	assert(Top() == tracker, "collapsed, the panel starts at the tracker's top")
	assert(Bottom() == tracker.Header, "collapsed, the panel wraps the header only")
	tracker:SetCollapsed(false)
	assert(Top() == quests.Header and Bottom() == tracker.NineSlice, "expanded again, the panel follows the content")
	local leftAgain, rightAgain = Sides()
	assert(Near(leftAgain, leftX) and Near(rightAgain, rightX), "a relayout keeps the panel's width")
	for _, module in ipairs(p.modules) do
		module.contentsHeight = 0
	end
	p.layout(tracker)
	assert(Top() == tracker and Bottom() == tracker.Header, "with nothing tracked, a dirty layout shrinks the panel to the header")
	p.modules[2].contentsHeight = 40
	p.layout(tracker)
	assert(Top() == p.modules[2].Header, "with only achievements tracked, the panel starts at the achievement module's header")
	assert(Bottom() == tracker.NineSlice, "a quest tracked again grows the panel back with the next layout")
	quests.contentsHeight = 120
	p.layout(tracker)
	assert(Top() == quests.Header, "with quests back, the quest module leads again")

	local module = p.modules[1]
	local timer = module:GetTimerBar("t1")
	assert(FontPath(timer.Label) == Style.Font("caption"), "timer bar labels take the skin font")
	assert(timer.Bar.BorderLeft:GetAlpha() == 0, "timer bars lose their border art")
	assert(timer.Bar:GetStatusBarTexture():GetAlpha() == 1, "timer bars keep their fill")
	local kids = select("#", timer.Bar:GetRegions())
	local timerEdge = K.Widgets.BarEdge(timer.Bar)
	assert(select("#", timer.Bar:GetRegions()) == kids and S.W.SameColor(timerEdge.hard, K.Tokens.Color("black")), "timer and progress bars are the square bar: a black pixel round a dark track")
	assert(timerEdge.glassOn and timerEdge.glass[4]:IsShown() and K.Widgets.BarEdge(module:GetProgressBar("q1").Bar).glassOn, "timer and progress bars wear the lit glass")
	assert(FontPath(module:GetProgressBar("q1").Bar.Label) == Style.Font("caption"), "progress bar labels take the skin font")
	K.Options.Write("Skins", "tracker.panel", false)
	assert(not panel:IsShown(), "the panel switch still hides the panel")
	B.check(snap, HOOKED)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- One Lumen section cap, accent discs and quest-gold titles over Blizzard's blocks -----------------------

do
	local B, snap, p
	local env, K, ns = S.New({
		loaded = { Blizzard_ObjectiveTracker = true },
		before = function(env)
			B = S.Blizzard(env)
			p = Tracker(env, B)
			snap = B.snapshot()
		end,
	})
	local Style, Lumen = ns.Style, ns.Lumen
	K.Modules.Enable("Skins")
	assert(ns.Skins.IsApplied("tracker"))
	local tracker, quests = p.tracker, p.modules[1]
	local ar, ag, ab = Style.Accent()
	local qr, qg, qb = Lumen.Color("questGold")

	-- Blizzard's two headers become one: its "All Objectives" and "Quests" texts are hushed, and a Lumen section
	-- cap (a gilt gem, a tracked title, a rule fading toward the quest count) takes the quest module's header row.
	assert(tracker.Header.Text:GetAlpha() == 0, "Blizzard's All Objectives text is hushed")
	assert(quests.Header.Text:GetAlpha() == 0, "Blizzard's Quests text is hushed; the caption is KstyleUI's")
	tracker.Header.Text:SetAlpha(1)
	assert(tracker.Header.Text:GetAlpha() == 0, "a Blizzard alpha change keeps the text hushed")
	local caption, row = Caption(env, quests.Header, "QUESTS")
	assert(caption, "a KstyleUI caption reads QUESTS, upper case, on the quest module's header")
	assert(not caption:GetText():find(THIN_SPACE, 1, true), "the caption carries no thin space, which Cinzel cannot draw")
	assert(FontPath(caption) == Style.Font("caps") and FontSize(K, caption, select(2, caption:GetFont()), 10 * K.Theme.FontScale() / K.Widgets.ScaleFactor(caption)), "in the caps face at the shared heading size, got " .. tostring((select(2, caption:GetFont()))))
	local cr, cg, cb = caption:GetTextColor()
	local wr, wg, wb = K.Tokens.Color("capsGold")
	assert(Near(cr, wr) and Near(cg, wg) and Near(cb, wb), "the caption is the picture's muted gold")
	assert(row:IsShown(), "the quest caption shows while the tracker is expanded")
	local gem = Region(env, K, quests.Header, "Texture", Lumen.TEXTURES.gem)
	assert(gem and gem:GetParent() == row, "a gem leads the caption row")
	assert(S.W.SameRGB(gem, K.Tokens.Color("capsGold")), "in the shared card gold")
	assert(not Region(env, K, quests.Header, "Texture", "glyphChevron"), "no chevron on the caption row any more; the gem is the mark")
	local gemPoint = { gem:GetPoint(1) }
	local captionPoint = { caption:GetPoint(1) }
	assert(gemPoint[1] == "CENTER" and gemPoint[2] == row and captionPoint[2] == gem and captionPoint[3] == "CENTER", "the shared cap centres its gem and places the title from it")
	local inset = K.Widgets.Inset(row, K.Tokens.Size("radius"))
	local rowPoint = { row:GetPoint(1) }
	assert(rowPoint[2] == quests.Header and Near(rowPoint[4], K.Widgets.Snap(row, inset - PANEL_LEFT), K.Scale.Pixel()), "the header frame starts one shared inset inside the glass")
	assert(Near(gemPoint[4] + captionPoint[4], Lumen.CapColumn(row), K.Scale.Pixel()), "the title follows the shared card column")
	local rule
	for _, region in ipairs({ row:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region ~= gem then
			rule = region
		end
	end
	assert(rule and Near(rule:GetHeight(), K.Widgets.Border(row)), "an even rule one root unit thick runs on the caption row")
	local ruleLeft = { rule:GetPoint(1) }
	assert(ruleLeft[2] == row and ruleLeft[5] < select(5, caption:GetPoint(1)), "the rule sits below the heading")
	local count = Region(env, K, quests.Header, "FontString")
	for _, frame in ipairs(Children(env, quests.Header)) do
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:GetObjectType() == "FontString" and region ~= caption and region:IsShown() then
				count = region
			end
		end
	end
	assert(count and Plain(count) == tostring(#quests.blocks), "the cap counts the module's blocks, got " .. tostring(count and Plain(count)))
	assert(FontPath(count) == (K.Tokens.Font("number")), "card-header figures follow the shared number role")
	local countPoint = { count:GetPoint(1) }
	assert(countPoint[1] == "RIGHT" and countPoint[2] == row and math.abs(countPoint[4] or 0) <= K.Widgets.Border(row), "right-aligned before the collapse button")
	local allCaption, allRow = Caption(env, tracker.Header, "OBJECTIVES")
	assert(allCaption and not allRow:IsShown(), "the tracker's own header keeps an OBJECTIVES caption for the collapsed tracker, hidden while expanded")
	local allChevron = Chevron(env, K, tracker.Header.MinimizeButton)
	assert(allChevron and not allChevron:IsShown(), "the collapse-all chevron hides with it")
	tracker:SetCollapsed(true)
	assert(allRow:IsShown() and allChevron:IsShown(), "collapsed, the OBJECTIVES cap and its chevron show in the panel")
	tracker:SetCollapsed(false)
	assert(not allRow:IsShown() and not allChevron:IsShown(), "expanded again, they hide")
	assert(caption:GetNumPoints() == 1, "the caption sizes to its text, so the rule starts where the title ends")
	assert(S.W.LastCall(caption, "SetWordWrap")[1] == false, "on one line")
	quests:SetHeader("Tracked quests")
	assert(Plain(caption) == "TRACKED QUESTS", "a header Blizzard renames follows, upper case")
	quests.Header.Text:SetText("The Deadmines")
	assert(Plain(caption) == "THE DEADMINES", "a header Blizzard writes directly, as the scenario module does, follows too")
	assert(quests.Header.Text:GetAlpha() == 0, "and stays hushed")

	-- Each objective line keeps its words and moves its count to the line's right, in the number face, muted.
	local function CountOf(line)
		for _, frame in ipairs(Children(env, line)) do
			for _, region in ipairs({ frame:GetRegions() }) do
				if region:GetObjectType() == "FontString" then
					return region
				end
			end
		end
	end
	local crocolisks, patrol = quests.blocks[1], quests.blocks[2]
	local hide, speak, found = crocolisks.usedLines[1], crocolisks.usedLines[2], patrol.usedLines[1]
	assert(hide.Text:GetText() == "Riverglade Crocolisk Hide", "a leading count leaves the line's words, got " .. tostring(hide.Text:GetText()))
	local hideCount = CountOf(hide)
	assert(hideCount and Plain(hideCount) == "0/4", "and shows as a KstyleUI count on the line, got " .. tostring(hideCount and Plain(hideCount)))
	assert(FontPath(hideCount) == Style.Font("number"), "in the number face")
	local hidePoint = { hideCount:GetPoint(1) }
	assert(hidePoint[1] == "TOPRIGHT" and hidePoint[2] == hide.Text and hidePoint[3] == "TOPRIGHT", "right-aligned to the line's text edge")
	local tr, tg, tb = hideCount:GetTextColor()
	local mr, mg, mb = K.Tokens.Color("text")
	assert(Near(tr, mr) and Near(tg, mg) and Near(tb, mb), "muted")
	assert(found.Text:GetText() == "Lost Patrol Found", "a trailing count after a colon leaves the words, got " .. tostring(found.Text:GetText()))
	assert(Plain(CountOf(found)) == "1/3", "and shows at the right")
	assert(speak.Text:GetText() == "Speak with Sergeant Hale", "a line with no count keeps its text")
	assert(not CountOf(speak) or not CountOf(speak):IsShown(), "and shows no count")
	-- A line whose full text does not fit on one line with a gap to spare keeps Blizzard's text, so the words
	-- never wrap under the count and the line never shrinks under the height Blizzard measured.
	crocolisks.objectives[2] = "0/8 Lake Everstill Thresher slain near the eastern shore"
	speak.Text._state.UnboundedStringWidth = { n = 1, 320 }
	speak.Text:SetSize(240, 14)
	p.layout(tracker)
	assert(speak.Text:GetText() == "0/8 Lake Everstill Thresher slain near the eastern shore", "a long objective keeps its count inline")
	assert(not CountOf(speak):IsShown(), "and shows no count at the right")
	speak.Text._state.UnboundedStringWidth = { n = 1, 200 }
	p.layout(tracker)
	assert(speak.Text:GetText() == "Lake Everstill Thresher slain near the eastern shore" and Plain(CountOf(speak)) == "0/8", "once it fits on one line, the count moves right")
	-- A rail that narrows after the split gives the count back to the words at once, without waiting for
	-- Blizzard's next layout (review of #773, finding 4).
	local originalStory = K.Setup.Story
	local function Rail(width)
		K.Setup.Story = function(...)
			local s = originalStory(...)
			s.tracker.right = s.tracker.left + width
			return s
		end
		Style.RestyleAll()
	end
	tracker:SetSize(260, 600)
	Rail(420)
	speak.Text._state.UnboundedStringWidth = { n = 1, 238 }
	p.layout(tracker)
	assert(CountOf(speak):IsShown(), "a 238-unit objective splits on a wide rail")
	Rail(230)
	assert(not CountOf(speak):IsShown() and speak.Text:GetText() == "0/8 Lake Everstill Thresher slain near the eastern shore", "a narrower rail gives the count back to the words at once")
	K.Setup.Story = originalStory
	Style.RestyleAll()
	speak.Text._state.UnboundedStringWidth = nil
	crocolisks.objectives[2] = "Speak with Sergeant Hale"
	p.layout(tracker)
	crocolisks.objectives[1] = "2/4 Riverglade Crocolisk Hide"
	p.layout(tracker)
	assert(hide.Text:GetText() == "Riverglade Crocolisk Hide" and Plain(hideCount) == "2/4", "a relayout with progress updates the count")
	K.Options.Write("Skins", "tracker.counts", false)
	assert(hide.Text:GetText() == "2/4 Riverglade Crocolisk Hide" and not hideCount:IsShown(), "the counts switch gives the line Blizzard's text back at once")
	p.layout(tracker)
	assert(hide.Text:GetText() == "2/4 Riverglade Crocolisk Hide" and not hideCount:IsShown(), "and leaves it alone on the next layout")
	K.Options.Write("Skins", "tracker.counts", true)
	assert(hide.Text:GetText() == "Riverglade Crocolisk Hide" and hideCount:IsShown(), "switched back on, the count moves right again")
	hide.Text:SetText("Riverglade Crocolisk Hide")
	assert(not hideCount:IsShown(), "an external assignment of the same words without progress clears the obsolete count")

	-- Each quest's POI button loses Blizzard's 32-unit art and gets a 13-unit accent disc with a dark numeral in
	-- the block's order; the super-tracked quest and the hovered button show a ring.
	local function Disc(button)
		local disc, holder = Region(env, K, button, "Texture", "dot")
		local ring = Region(env, K, button, "Texture", "ringBevel")
		local numeral = Region(env, K, button, "FontString")
		return disc, ring, numeral, holder
	end
	for index, block in ipairs(quests.blocks) do
		local button = block.poiButton
		for _, key in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "Glow" }) do
			assert(button[key]:GetAlpha() == 0, "Blizzard's POI " .. key .. " is hushed")
		end
		assert(button.Display.Icon:GetAlpha() == 0, "Blizzard's POI icon is hushed")
		button.NormalTexture:SetAlpha(1)
		assert(button.NormalTexture:GetAlpha() == 0, "Blizzard's UpdateButtonAlpha cannot bring the art back")
		local disc, ring, numeral, holder = Disc(button)
		assert(disc and ring and numeral and holder:GetParent() == button, "a KstyleUI disc, ring and numeral sit on the POI button")
		assert(Near(disc:GetWidth(), K.Widgets.Snap(disc, DISC_UNITS)) and Near(disc:GetHeight(), disc:GetWidth()), "the disc is " .. DISC_UNITS .. " units, got " .. tostring(disc:GetWidth()))
		assert(S.W.SameRGB(disc, ar, ag, ab), "in the accent")
		assert(Plain(numeral) == tostring(index), "numbered in the block's order, got " .. Plain(numeral))
		assert(FontPath(numeral) == Style.Font("number"), "the numeral uses the number font")
		local nr, ng, nb = numeral:GetTextColor()
		assert(nr + ng + nb < 0.3, "in a dark colour")
		assert(not ring:IsShown(), "no ring while the quest is neither super-tracked nor hovered")
	end
	local first, second = quests.blocks[1], quests.blocks[2]
	quests.blocks[1], quests.blocks[2] = second, first
	p.layout(tracker)
	assert(Plain(select(3, Disc(second.poiButton))) == "1" and Plain(select(3, Disc(first.poiButton))) == "2", "a relayout renumbers the discs in the new order")
	second.poiButton.selected = true
	p.layout(tracker)
	local _, ring = Disc(second.poiButton)
	assert(ring:IsShown(), "the super-tracked quest's disc gets a ring")
	assert(S.W.SameRGB(ring, ar, ag, ab), "in the accent")
	second.poiButton.selected = false
	p.layout(tracker)
	assert(not ring:IsShown(), "cleared when super-tracking moves on")
	first.poiButton:GetScript("OnEnter")(first.poiButton)
	local _, hoverRing = Disc(first.poiButton)
	assert(hoverRing:IsShown(), "hovering a POI button shows its ring")
	first.poiButton:GetScript("OnLeave")(first.poiButton)
	assert(not hoverRing:IsShown(), "and leaving hides it")

	-- Titles keep quest gold under the shared white hover wash; the setting restores Blizzard's colours.
	local function TitleColor(block)
		return block.HeaderText:GetTextColor()
	end
	local r, g, b = TitleColor(first)
	assert(Near(r, qr) and Near(g, qg) and Near(b, qb), "quest titles take quest gold after Blizzard colours them")
	first.isHighlighted = true
	first:UpdateHighlight()
	local hr, hg, hb = TitleColor(first)
	assert(Near(hr, qr) and Near(hg, qg) and Near(hb, qb), "hover preserves the quest title's gold")
	local wash
	for _, holder in ipairs(Children(env, first)) do
		local texture = Region(env, K, holder, "Texture")
		if texture and S.W.SameColor(texture, K.Widgets.Rgba("white", K.Tokens.Share("rowHover"))) then wash = texture end
	end
	assert(wash and wash:IsShown(), "the hovered tracker block uses the shared white row wash")
	first.isHighlighted = false
	first:UpdateHighlight()
	r, g, b = TitleColor(first)
	assert(not wash:IsShown(), "leaving the tracker block hides its wash")
	assert(Near(r, qr) and Near(g, qg) and Near(b, qb), "and returns to quest gold")
	local achievement = p.modules[2].blocks[1]
	r, g, b = TitleColor(achievement)
	assert(Near(r, qr) and Near(g, qg) and Near(b, qb), "every module's titles take quest gold")
	K.Options.Write("Skins", "tracker.titles", false)
	r, g, b = TitleColor(first)
	assert(Near(r, BLIZZARD_GOLD.r) and Near(g, BLIZZARD_GOLD.g) and Near(b, BLIZZARD_GOLD.b), "the titles switch restores Blizzard's colour at once")
	p.layout(tracker)
	r, g, b = TitleColor(first)
	assert(Near(r, BLIZZARD_GOLD.r) and Near(g, BLIZZARD_GOLD.g) and Near(b, BLIZZARD_GOLD.b), "and leaves Blizzard's colour alone on the next layout")
	K.Options.Write("Skins", "tracker.titles", true)
	r, g, b = TitleColor(first)
	assert(Near(r, qr) and Near(g, qg) and Near(b, qb), "switched back on, quest gold returns")
	B.check(snap, HOOKED)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A face the game cannot load: tracker text falls back like the rest of the interface ------------------

do
	local B, snap, p
	local env, K, ns = S.New({
		loaded = { Blizzard_ObjectiveTracker = true },
		before = function(env)
			B = S.Blizzard(env)
			p = Tracker(env, B, true)
			snap = B.snapshot()
		end,
	})
	local Style = ns.Style
	assert(Style.Font("body"):find("KstyleUI", 1, true), "the test needs the default face to be KstyleUI's")
	K.Modules.Enable("Skins")
	assert(ns.Skins.IsApplied("tracker"))
	local lineFont, headerFont = env.ObjectiveTrackerLineFont, env.ObjectiveTrackerHeaderFont
	local path, size = lineFont:GetFont()
	assert(path == FALLBACK_FACE, "quest lines and titles use GameFontHighlight's face, as the rest of the interface does, got " .. tostring(path))
	assert(FontSize(K, lineFont, size, 12), "at Blizzard's tracker size, got " .. tostring(size))
	assert(FontPath(headerFont) == FALLBACK_FACE and FontSize(K, headerFont, select(2, headerFont:GetFont()), 14))
	assert(Caption(env, p.modules[1].Header, "QUESTS"), "the caption still draws")
	assert(S.Logged(env, "GameFontHighlight"), "the fallback is logged")

	lineFont:SetFontObject("ObjectiveTrackerFont16")
	path, size = lineFont:GetFont()
	assert(path == FALLBACK_FACE and FontSize(K, lineFont, size, 16), "Edit Mode's text size keeps the fallback face at the new size, got " .. tostring(path) .. " " .. tostring(size))
	K.Options.Write("Skins", "text.size", 1.25)
	assert(FontPath(lineFont) == FALLBACK_FACE and FontSize(K, lineFont, select(2, lineFont:GetFont()), 20), "the text size setting still scales it")
	B.check(snap, HOOKED)
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- No cap title truncates at the story rail's width: measured with the kit fonts' real glyph advances (the
-- renderer's table, thin spaces included), the tracked Cinzel title of every module header the game can show
-- fits its row with room for the gem, the gaps, the count and the collapse button, so it takes its natural width
-- and IsTruncated is false. A render that read "QUES..." came from measuring the thin spaces at half their width.
do
	local Scene = dofile("Tools/render/scene.lua")
	local StandIn = dofile("Tools/render/scenes/_tracker.lua")
	local module
	local env, K, ns = S.New({
		width = 2383, height = 1540, uiScale = 768 / 1080,
		setup = function(env)
			env._textWidth = function(text, fontPath, size)
				return Scene.TextWidth(text, size, fontPath)
			end
		end,
		before = function(env)
			local _
			_, module = StandIn.StandIn(env, S.Blizzard(env), StandIn.QUESTS)
		end,
	})
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_ObjectiveTracker")
	local Lumen = ns.Lumen
	assert(not (Lumen.Tracked("AB")):find(THIN_SPACE, 1, true), "the Cinzel title takes no thin spaces, which the game draws as boxes")
	local cap = Caption(env, module.Header, "QUESTS")
	assert(cap, "the Quests cap draws")
	local extra = K.Widgets.TextWidth(cap) + K.Widgets.TrackPad(cap) - Scene.TextWidth("QUESTS", select(2, cap:GetFont()), (cap:GetFont()))
	assert(math.abs(extra) < 0.5, "the measure is the tracked capitals' width less the tracking after the last letter, got " .. tostring(extra) .. " extra")
	local header = module.Header
	for _, name in ipairs({ "Quests", "Campaign", "Achievements", "World Quests", "Scenario" }) do
		header.Text:SetText(name)
		assert(Plain(cap) == name:upper(), "the cap follows the header text, got " .. Plain(cap))
		assert(not cap:IsTruncated(), name .. " is truncated at the story rail's width")
		assert(cap:GetWidth() == 0 or cap:GetWidth() >= K.Widgets.TextWidth(cap) - 0.01, name .. " is clamped below its text width: " .. tostring(cap:GetWidth()) .. " for " .. tostring(K.Widgets.TextWidth(cap)))
	end
	-- The title is clamped only when the row is truly narrower than it: a 90-unit header leaves no room for
	-- "Achievements", so it ellipsises instead of running under the count.
	header:SetWidth(90)
	header.Text:SetText("Achievements")
	assert(cap:GetWidth() > 0 and cap:GetWidth() < K.Widgets.TextWidth(cap), "on a 90-unit row the title is clamped to the room, got " .. tostring(cap:GetWidth()))
	assert(cap:IsTruncated(), "and reads as truncated")
	header:SetWidth(260)
	header.Text:SetText("Quests")
	assert(not cap:IsTruncated() and cap:GetWidth() == 0, "back at the rail's width the title takes its natural width again")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- The tracker's fonts are Font objects, which have no parent (SimpleFontAPIDocumentation.lua). With the Options
-- window's preview open and the smallest text size, a HUD style switch restyles them below the text floor, where
-- the kit asks whether the text sits in a preview; it must answer no for a Font object instead of calling its
-- GetParent, which raised "attempt to call a nil value" in the owner's v0.1.0 session (Base.lua:282).
do
	local env, K = S.New({
		loaded = { Blizzard_ObjectiveTracker = true },
		before = function(env)
			Tracker(env, S.Blizzard(env))
		end,
	})
	K.Modules.Enable("Skins")
	K.Widgets.MarkPreview(env.CreateFrame("Frame", nil, env.UIParent))
	K.Options.Write("Skins", "text.size", 0.8)
	local lineFont = env.ObjectiveTrackerLineFont
	assert(lineFont.GetParent == nil, "the stub's Font object has no GetParent, as the game's has none")
	assert(FontPath(lineFont):find("KstyleUI", 1, true), "the line font still takes the skin face, got " .. tostring(FontPath(lineFont)))
	local caps = K.Tokens.FontPath("CinzelCaps")
	assert(caps and K.Tokens.FaceTracking(caps) ~= 0, "the test needs a tracked face, got " .. tostring(caps))
	K.Options.Write("Skins", "text.font", caps)
	assert(FontPath(lineFont) == caps, "a tracked face reaches the Font object without the kit's letter tracking, got " .. tostring(FontPath(lineFont)))
	assert(#env._errors == 0, tostring(env._errors[1]))
end

-- A reload in combat asks for the tracker skin in combat: it waits for combat to end and applies then while the tracker
-- shows. With the tracker hidden when combat ends it waits for the tracker's next show, and every texture of its glass
-- then has a valid rect; in game a texture anchored while hidden is not drawn (DC-20261207-19 review).
for _, hiddenAtEnd in ipairs({ false, true }) do
	local p
	local env, K, ns = S.New({ before = function(env)
		p = Tracker(env, S.Blizzard(env))
	end })
	local when = hiddenAtEnd and "hidden when combat ends" or "shown when combat ends"
	env.SetCombat(true)
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_ObjectiveTracker")
	assert(not ns.Skins.IsApplied("tracker"), "in combat the tracker skin waits for combat to end")
	if hiddenAtEnd then p.tracker:Hide() end
	env.SetCombat(false)
	S.W.Settle(env)
	assert(ns.Skins.IsApplied("tracker") == not hiddenAtEnd, "the tracker " .. when .. ": the skin applies only while the tracker shows")
	if hiddenAtEnd then
		S.Show(p.tracker)
		env.RunTimers()
		S.W.Settle(env)
		assert(ns.Skins.IsApplied("tracker"), "the tracker hidden when combat ended takes its skin at its next show")
	end
	local undrawn = 0
	for _, region in ipairs({ K.Skin.Parts(p.tracker).backdrop:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region:IsVisible() and not region:IsRectValid() then undrawn = undrawn + 1 end
	end
	assert(undrawn == 0, "the tracker " .. when .. ": " .. undrawn .. " of its glass textures have no valid rect")
	assert(#env._errors == 0, tostring(env._errors[1]))
end

print("skins tracker ok")
