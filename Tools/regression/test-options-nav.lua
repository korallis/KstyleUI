-- test-options-nav.lua: moving around the settings window redoes only what changed: a scroll fills only the rows that come into view and never slides a reused switch, a page switch measures only the new page, once, row headings leave the window's card gems alone, an unchanged preview shows again without a refit, a changed, wider or moved one refits, a kept fit remembers its new bounds, a reused row stops a slider drag, a switch style change measures with the restyled switch, the last of fast clicks wins, and every shown texture is drawn, after a fold and after the window closes and opens again too, and a hidden rail row reused for the current section draws its mark.
-- Owner's report 2026-12-04: "everything when your navigating options it feels super laggy, and as your scrolling down the menus bars and toggles flicker".
local O = dofile("Tools/regression/options_env.lua")
local W = O.W

local ROWS, SECTION = 60, 10
local previewRefreshes, previewWide, previewTall, previewShift = 0, 1, 1, 0
local env, K, ns = O.New({ setup = function(e)
	e._textWidth = function(text, _, size) return #text * size * 0.5 end
end, before = function(e, kit)
	local defaults, schema = { long = false }, {}
	for i = 1, ROWS do
		if i % SECTION == 1 then
			schema[#schema + 1] = { type = "header", label = "Section " .. i }
		end
		defaults["row" .. i] = i % 2 == 0
		schema[#schema + 1] = { type = "toggle", key = "row" .. i, label = "Row " .. i, help = "Toggle this test row." }
		if i == 2 then
			schema[#schema + 1] = { type = "toggle", key = "long", label = string.rep("A label long enough to put its switch under it. ", 6), help = "Toggle this test row." }
		end
		if i % SECTION == 5 then
			defaults["width" .. i] = 10 + i % 30
			schema[#schema + 1] = { type = "slider", key = "width" .. i, label = "Width " .. i, help = "Sets a test width.", min = 10, max = 40, step = 1 }
		end
	end
	kit.Modules.Register(W.CoreEnv.Module("UnitFrames", { defaults = defaults }))
	kit.Options.Register("UnitFrames", schema)
	kit.Modules.Register(W.CoreEnv.Module("GroupFrames", { defaults = { size = 20 } }))
	kit.Options.Register("GroupFrames", {
		{ type = "slider", key = "size", label = "Size", help = "Sets the sample size.", min = 10, max = 40, step = 1 },
		preview = function(parent)
			local frame = e.CreateFrame("Frame", nil, parent)
			frame:SetSize(200, 100)
			frame.fill = frame:CreateTexture(nil, "ARTWORK")
			function frame.Refresh(self)
				previewRefreshes = previewRefreshes + 1
				local size = kit.Store.Module("GroupFrames").size
				self:SetSize(size * 10 * previewWide, size * 5 * previewTall)
				self.fill:ClearAllPoints()
				self.fill:SetPoint("TOPLEFT", self, "TOPLEFT", previewShift, 0)
				self.fill:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", previewShift, 0)
			end
			frame:Refresh()
			return frame
		end,
	})
end })

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(where)
	local undrawn = Undrawn(ns.Window.Frame(), {})
	assert(#undrawn == 0, where .. ": " .. #undrawn .. " shown textures have an invalid rect and are not drawn; anchor a row's parts while it shows")
end

local function Shown(list)
	local out = {}
	for _, row in ipairs(list.rows) do
		if row:IsShown() and row.index then out[row.index] = row end
	end
	return out
end

local function Toggles(list, where)
	for _, row in ipairs(list.rows) do
		local toggle = row:IsShown() and row.item and row.item.kind == "toggle" and row.controls.toggle
		if toggle then
			local want = toggle.value and 1 or 0
			assert(toggle.onT == want, where .. ": " .. row.item.label .. "'s switch is mid-slide (" .. tostring(toggle.onT) .. ") after its row was filled with another setting; a reused switch must jump to its value")
		end
	end
end

K.Motion.SetLevel("full")
K.Options.Open("UnitFrames")
W.Settle(env)
env.RunTimers()
W.Settle(env)
local parts = ns.Window.Parts()
local content, rail, pane = parts.content, parts.rail, parts.preview
Drawn("Unit Frames on open")

-- A scroll fills only the rows that come into view; the others keep their settings and their frames.
local fills = 0
local update = content.opts.updateRow
content.opts.updateRow = function(...)
	fills = fills + 1
	return update(...)
end
local before = Shown(content)
local first = math.huge
for index in pairs(before) do first = math.min(first, index) end
local tops = content.tops
content:SetOffset(tops[first + 1] + 1)
local after, entering = Shown(content), 0
for index, row in pairs(after) do
	if before[index] then
		assert(before[index] == row, "row " .. index .. " stayed in view, so it keeps its frame")
	else
		entering = entering + 1
	end
end
assert(fills == entering, "scrolling one row fills only the " .. entering .. " rows that came into view, not " .. fills .. ": every refill relays a row out and its switch slides")
local last = 0
for _, row in ipairs(content.rows) do
	if row:IsShown() and row.index then
		assert(row.index > last, "rows stay in screen order, the top row first")
		last = row.index
	end
end
Toggles(content, "one row scrolled")

-- A wheel step, frame by frame: no reused switch slides and every shown texture is drawn.
fills = 0
content:GetScript("OnMouseWheel")(content, -1)
for _ = 1, 15 do
	W.Tick(env, 0.016)
	Toggles(content, "a wheel step")
end
assert(fills <= 4, "a wheel step of three rows fills at most the four rows that come into view, not " .. fills)
Drawn("after a wheel step")
content.opts.updateRow = update

-- Row headings never register their gem with the window's card: showing or hiding one re-measured every gem in the window.
for _, row in ipairs(content.rows) do
	assert(row.caption.gem.headerTracked ~= true, "a row heading's gem leaves the card header alone")
end
assert(content.measureRow.caption.gem.headerTracked ~= true, "the measuring row's heading leaves the card header alone")

-- A page switch measures only the new page, once, even when the preview appearing narrows the list.
local measures = 0
local heightOf = content.opts.heightOf
content.opts.heightOf = function(...)
	measures = measures + 1
	return heightOf(...)
end
local function Click(id)
	rail:ScrollToIndex(1, true)
	for _, row in ipairs(rail.rows) do
		if row:IsShown() and row.page and row.page.id == id then
			W.Click(row)
			return
		end
	end
	error("no rail row for " .. id)
end
Click("GroupFrames")
assert(ns.Window.State().page == "GroupFrames" and pane:IsShown(), "the click opens Group Frames with its preview")
assert(measures == #content.items, "a page switch measures the new page's " .. #content.items .. " rows once, not " .. measures .. ": the resize before it measured the old page too")
content.opts.heightOf = heightOf
Drawn("Group Frames")
W.Settle(env)

-- An unchanged preview shows again without a refit: one Refresh and one placement.
Click("UnitFrames")
W.Settle(env)
local places, place = 0, pane.Place
pane.Place = function(...)
	places = places + 1
	return place(...)
end
previewRefreshes = 0
Click("GroupFrames")
assert(previewRefreshes == 1 and places == 1, "an unchanged preview shows again with one Refresh and one placement, not " .. previewRefreshes .. " and " .. places)
Drawn("Group Frames again")
local scale = pane.current:GetScale()

-- A setting changed while the preview is hidden makes it fit again when it shows.
Click("UnitFrames")
W.Settle(env)
K.Options.Write("GroupFrames", "size", 40)
env.RunTimers()
Click("GroupFrames")
assert(places > 2, "a preview whose setting changed while hidden fits again when it shows")
assert(pane.current:GetScale() < scale, "the refit sees the larger sample: scale " .. pane.current:GetScale() .. " was " .. scale)
pane.Place = place

-- A preview that grows wider on its own while hidden fits again: the kept fit's height alone does not show it.
scale = pane.current:GetScale()
Click("UnitFrames")
W.Settle(env)
previewWide = 3
Click("GroupFrames")
W.Settle(env)
assert(pane.current:GetScale() < scale, "a preview three times wider fits again: scale " .. pane.current:GetScale() .. " was " .. scale)
previewWide = 1

-- A preview whose content moves sideways on its own while hidden fits again: its width and height alone do not show it.
local function Visit(setup)
	Click("UnitFrames")
	W.Settle(env)
	if setup then setup() end
	places = 0
	pane.Place = function(...)
		places = places + 1
		return place(...)
	end
	Click("GroupFrames")
	W.Settle(env)
	pane.Place = place
	return places
end
Visit()
assert(Visit(function() previewShift = 300 end) > 1, "a preview whose content moved 300 units sideways fits again")
previewShift = 0
Visit()

-- A kept fit that holds after a small change remembers its new bounds, so the next unchanged visit places once.
Visit()
assert(Visit(function() previewTall = 1.02 end) > 1, "a slightly taller preview is checked again")
assert(Visit() == 1, "after the kept fit took the taller sample, the next unchanged visit places once, not " .. places .. ": the fit kept its old bounds")
previewTall = 1

-- A row that takes another setting while its slider is dragged stops the drag, so the drag never writes the new setting.
Click("UnitFrames")
W.Settle(env)
content:ScrollToIndex(1, true)
local dragged, other
for _, row in ipairs(content.rows) do
	if not dragged and row:IsShown() and row.item and row.item.kind == "slider" then dragged = row end
end
for index, item in ipairs(content.items) do
	if item.kind == "slider" and item ~= dragged.item then other = { item = item, index = index } end
end
local slider = dragged.controls.slider
slider:GetScript("OnMouseDown")(slider, "LeftButton")
assert(slider:GetScript("OnUpdate") ~= nil, "the slider drags")
local kept = K.Store.Module("UnitFrames")[other.item.key]
content.opts.updateRow(dragged, other.item, other.index, content)
assert(slider:GetScript("OnUpdate") == nil, "a row given another setting stops its slider's drag")
for _ = 1, 3 do W.Tick(env, 0.016) end
assert(K.Store.Module("UnitFrames")[other.item.key] == kept, "the old drag leaves " .. other.item.label .. " alone")
content:ScrollToIndex(1, true)
content:SetData(content.items, true)
W.Settle(env)

-- A switch style change measures rows with the restyled switch: a stacked switch row grows with the taller switch.
local long
for _, item in ipairs(content.items) do
	if item.key == "long" then long = item end
end
local slim = ns.Rows.Measure(long, nil, content)
K.Options.Write("OptionsPresentation", "switches", K.Store.Module("OptionsPresentation").switches == false)
env.RunTimers()
W.Settle(env)
local cached = ns.Rows.Measure(long, nil, content)
ns.Rows.ForgetHeights(content)
local fresh = ns.Rows.Measure(long, nil, content)
assert(fresh ~= slim, "the long label stacks its switch, so the row's height follows the switch style")
assert(cached == fresh, "after a switch style change the kept height " .. cached .. " matches a fresh measure " .. fresh .. ": the list measured before its measuring row restyled")
K.Options.Write("OptionsPresentation", "switches", K.Options.Default("OptionsPresentation", "switches"))
env.RunTimers()
W.Settle(env)

-- A click during the row cascade lands on the page clicked and leaves no row of the old page behind.
K.Store.Account().motionOneStyle = false
Click("UnitFrames")
Click("GroupFrames")
Click("UnitFrames")
W.Tick(env, 0.016)
local state = ns.Window.State()
assert(state.page == "UnitFrames", "the last click wins")
for _, row in ipairs(content.rows) do
	if row:IsShown() and row.item then
		assert(row.item.page == nil or row.item.page == "UnitFrames", "no row of another page is left showing")
		assert(row.item == content.items[row.index], "each shown row shows its own item")
	end
end
for _, row in ipairs(rail.rows) do
	if row:IsShown() and row.page then
		assert(row.bar:IsShown() == (row.page.id == "UnitFrames"), "only the open page's rail entry carries the accent bar")
	end
end
W.Settle(env)
Drawn("after fast clicks")
K.Store.Account().motionOneStyle = nil

-- Folding the rail and closing and opening the window again on the same page leave every row on its own setting, drawn.
content:SetOffset(content.tops[20])
W.Settle(env)
for _, row in ipairs(rail.rows) do
	if row:IsShown() and row.page and row.page.id == "UnitFrames" then
		row.onClick(row, "RightButton")
		break
	end
end
W.Settle(env)
Drawn("after a fold")
for _, row in ipairs(rail.rows) do
	if row:IsShown() and row.page and row.page.id == "UnitFrames" then
		row.onClick(row, "RightButton")
		break
	end
end
W.Settle(env)
local marked = false
for _, row in ipairs(rail.rows) do
	marked = marked or row:IsShown() and row.entry and row.entry.section == true and row.mark:IsShown()
end
assert(marked, "unfolded, the current section's rail entry is marked")
Drawn("after unfolding: the rows that come back show the current section's mark")
content:SetOffset(content.tops[12])
W.Settle(env)
ns.Window.Frame():Close()
W.Settle(env)
K.Options.Open("UnitFrames")
W.Settle(env)
assert(ns.Window.State().page == "UnitFrames", "the window opens again on Unit Frames")
for _, row in ipairs(content.rows) do
	if row:IsShown() and row.item then
		assert(row.item == content.items[row.index], "after a close and open each shown row shows its own item")
		local toggle = row.item.kind == "toggle" and row.controls.toggle
		if toggle then
			assert(toggle.value == (K.Store.Module("UnitFrames")[row.item.key] == true), row.item.label .. "'s switch shows its saved value")
		end
	end
end
Toggles(content, "after a close and open")
Drawn("after a close and open")

-- A hidden rail row reused for the current section draws its mark: the mark was anchored while the row was hidden.
local spare = ns.Rail.Create(K.Scale.Root())
spare:SetSize(180, 100)
spare:SetData({})
local pooled = spare.rows[1]
assert(not pooled:IsShown(), "an empty rail's row starts hidden")
spare.current = 1
spare:SetData({ { section = true, label = "First", index = 1 } })
assert(spare.rows[1] == pooled and pooled.mark:IsVisible(), "the hidden row shows the current section with its mark")
assert(pooled.mark:IsRectValid(), "the current section's mark is anchored again when its row shows")
spare:Hide()

assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("options nav ok")
