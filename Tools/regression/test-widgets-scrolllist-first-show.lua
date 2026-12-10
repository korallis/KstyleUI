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

do
	local env, K = W.New()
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
	list:Scroll(1)
	W.Settle(env)
	assert(list:GetOffset() < list:GetMaxOffset(), "a wheel step up scrolls the open menu")
	ThumbPlaced(K, list, list:GetHeight(), "a wheel step in the open menu")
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
	assert(list.rows[1].sample:IsVisible(), "the texture picker's rows show their samples")
	Drawn(env, K, menu, "the texture picker's first open")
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

print("widgets scrolllist first show ok")
