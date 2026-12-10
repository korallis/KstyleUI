-- test-widgets-scrolllist-first-show.lua: AGENTS.md's Draw on first show for the kit's scroll lists and their slim scroll bar. The dropdown menu is laid out while hidden and then shown, and a list or text area on a page is filled while the page is closed, so on each show the thumb draws at the top of the bar, offset by the scrolled share of its travel, and no texture in the menu or on the page, a row's wash, chosen mark or texture sample included, is left with an invalid rect.
local W = dofile("Tools/regression/widget_env.lua")

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(env, K, frame, what)
	assert(frame:IsVisible(), what .. ": it shows")
	local undrawn = Undrawn(frame, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first in "
		.. tostring(first and first:GetDrawLayer()) .. "; lay them out again when they show")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function ThumbPlaced(K, owner, view, what)
	local bar, thumb = owner.bar, owner.thumb
	assert(bar:IsVisible() and thumb:IsVisible(), what .. ": the scroll bar and its thumb show")
	assert(thumb:IsRectValid(), what .. ": the thumb draws")
	local share = owner:GetOffset() / owner:GetMaxOffset()
	local travel = view - thumb:GetHeight()
	local point, relative, relativePoint, x, y = thumb:GetPoint(1)
	assert(point == "TOP" and relative == bar and relativePoint == "TOP" and x == 0, what .. ": the thumb hangs from the bar's top")
	assert(math.abs(-y - travel * share) <= K.Widgets.Snap(owner, 1), what .. ": the thumb sits " .. share
		.. " of the way down its travel of " .. travel .. ", not " .. -y)
end

local function ClosedPage(env, K)
	local page = env.CreateFrame("Frame", nil, K.Scale.Root())
	page:SetSize(400, 300)
	page:SetPoint("CENTER")
	page:Hide()
	return page
end

local function SharedMedia(textures)
	return function(env)
		local names, paths = {}, {}
		for i = 1, textures do
			names[i] = "Bar " .. i
			paths[names[i]] = "Interface\\AddOns\\Media\\Bar" .. i .. ".tga"
		end
		local lsm = {
			Register = function() end,
			List = function(_, kind)
				return kind == "statusbar" and names or {}
			end,
			Fetch = function(_, _, name)
				return paths[name]
			end,
		}
		env.LibStub = function()
			return lsm
		end
	end
end

local function Steps(env, K, list, menu, what)
	local up, top = { "a wheel step up", function() list:Scroll(1) end }, { "a jump to the top", function() list:ScrollTo(0, true) end }
	local down, bottom = { "a wheel step down", function() list:Scroll(-1) end }, { "a jump to the end", function() list:ScrollTo(list:GetMaxOffset(), true) end }
	local steps = list:GetOffset() > 0 and { up, top, down, bottom } or { down, bottom, up, top }
	for _, step in ipairs(steps) do
		local before = list:GetOffset()
		step[2]()
		W.Settle(env)
		local where = what .. " after " .. step[1]
		assert(list:GetOffset() ~= before, where .. ": the open menu scrolls")
		ThumbPlaced(K, list, list:GetHeight(), where)
		Drawn(env, K, menu, where)
	end
end

do
	local env, K = W.New({ setup = SharedMedia(12) })
	local fonts = K.Widgets.MediaOptions("font")
	local picker = K.Widgets.FontPicker(K.Scale.Root(), { value = fonts[#fonts].value })
	picker:SetPoint("CENTER")
	W.Click(picker)
	env.RunTimers()
	local menu = K.Widgets.DropdownMenu()
	local list = menu.list
	assert(list:GetMaxOffset() > 0 and list:GetOffset() == list:GetMaxOffset(), "the faces overflow the menu, which opens on the last one")
	ThumbPlaced(K, list, list:GetHeight(), "the font picker's first open")
	Drawn(env, K, menu, "the font picker's first open")
	Steps(env, K, list, menu, "the font picker")
	for _, reopen in ipairs({
		{ "a plain reopen", function() end },
		{ "a reopen after every widget restyled while closed", function() K.Widgets.RestyleAll() end },
	}) do
		picker:Close()
		reopen[2]()
		W.Click(picker)
		env.RunTimers()
		ThumbPlaced(K, list, list:GetHeight(), reopen[1])
		Drawn(env, K, menu, reopen[1])
	end
	picker:Close()
	local textures = K.Widgets.TexturePicker(K.Scale.Root(), {})
	textures:SetPoint("CENTER")
	W.Click(textures)
	env.RunTimers()
	assert(list:GetMaxOffset() > 0, "the textures overflow the menu")
	assert(list.rows[1].sample:IsVisible(), "the texture picker's rows show their samples")
	ThumbPlaced(K, list, list:GetHeight(), "the texture picker's first open")
	Drawn(env, K, menu, "the texture picker's first open")
	Steps(env, K, list, menu, "the texture picker")
	textures:Close()
end

do
	local env, K = W.New()
	local page = ClosedPage(env, K)
	local items = {}
	for i = 1, 40 do
		items[i] = { label = "Item " .. i }
	end
	local list = K.Widgets.ScrollList(page, { width = 200, height = 120, stagger = false })
	list:SetPoint("CENTER")
	list:SetData(items)
	list:ScrollTo(300, true)
	assert(not list.thumb:IsRectValid(), "the stub marks a thumb placed while its page is closed")
	page:Show()
	env.RunTimers()
	ThumbPlaced(K, list, list:GetHeight(), "a list filled while its page was closed")
	Drawn(env, K, page, "a list filled while its page was closed")
end

do
	local env, K = W.New()
	local page = ClosedPage(env, K)
	local area = K.Widgets.TextArea(page, { width = 300, height = 120, text = "line one\nline two" })
	rawset(area.scroll, "GetVerticalScrollRange", function()
		return 300
	end)
	area.scroll:SetHeight(100)
	area:SetPoint("CENTER")
	area:Refresh()
	area:ScrollTo(150, true)
	assert(not area.thumb:IsRectValid(), "the stub marks a thumb placed while its page is closed")
	page:Show()
	env.RunTimers()
	ThumbPlaced(K, area, area.scroll:GetHeight(), "a text area filled while its page was closed")
	Drawn(env, K, page, "a text area filled while its page was closed")
end

do
	local env, K = W.New()
	W.Lockdown(env, {})
	local page = ClosedPage(env, K)
	local items = {}
	for i = 1, 10 do
		items[i] = { label = "Item " .. i }
	end
	local list = K.Widgets.ScrollList(page, { width = 200, height = 120, stagger = false, createRow = function(owner)
		local row = env.CreateFrame("Button", nil, owner.view)
		row.IsProtected = W.Protected
		row.face = row:CreateTexture(nil, "BACKGROUND")
		row.face:SetAllPoints(row)
		row.inner = env.CreateFrame("Frame", nil, row)
		row.inner:SetAllPoints(row)
		row.inner.face = row.inner:CreateTexture(nil, "ARTWORK")
		row.inner.face:SetAllPoints(row.inner)
		return row
	end, updateRow = function() end })
	list:SetPoint("CENTER")
	list:SetData(items)
	local row = list.rows[1]
	assert(not row.face:IsRectValid() and not row.inner.face:IsRectValid(), "the stub marks a row's textures placed while its page is closed")
	env.SetCombat(true)
	page:Show()
	env.RunTimers()
	assert(#env._blockedAnchors == 0, "a protected row shown in combat makes no anchoring call the game blocks, not " .. tostring(env._blockedAnchors[1]))
	assert(row.inner.face:IsRectValid(), "in combat a protected row's open child draws at once")
	assert(not row.face:IsRectValid(), "its own texture waits for the end of combat")
	env.SetCombat(false)
	env.RunTimers()
	assert(row.face:IsRectValid(), "and draws once combat ends")
	env.SetCombat(true)
	row.face:SetPoint("CENTER")
	assert(env._blockedAnchors[1] == "Texture:SetPoint", "in combat the model records anchoring a protected row's texture: " .. tostring(env._blockedAnchors[1]))
	env.SetCombat(false)
	assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
end

print("widgets scrolllist first show ok")
