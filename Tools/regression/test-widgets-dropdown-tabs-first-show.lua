-- test-widgets-dropdown-tabs-first-show.lua: AGENTS.md's Draw on first show for the kit's dropdown and tab strip. Each places its own textures, the dropdown's chevron and the strip's underline and glow, when it is built and on every restyle, often while it or its page is hidden, as the Bags character picker and the bank's Bank and Warband tabs are. So on the first show, on a reopen after a restyle or a tab change while closed, on a plain reopen, when the widget itself was hidden and shows later, and on a first show in combat, those textures draw: none is left with an invalid rect.
local W = dofile("Tools/regression/widget_env.lua")

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(env, K, frame, textures, what)
	assert(frame:IsVisible(), what .. ": it shows")
	for name, texture in pairs(textures) do
		assert(texture:IsVisible(), what .. ": the " .. name .. " shows")
	end
	local undrawn = Undrawn(frame, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown textures have an invalid rect and are not drawn, the first "
		.. tostring(first and (first:GetTexture() or "a colour fill")) .. "; lay them out again when they show")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function ClosedPage(env, K)
	local page = env.CreateFrame("Frame", nil, K.Scale.Root())
	page:SetSize(400, 300)
	page:SetPoint("CENTER")
	page:Hide()
	return page
end

local function Reopen(env, page)
	page:Hide()
	page:Show()
	W.Settle(env)
end

local OPTIONS = { { value = "valerin", label = "Valerin" }, { value = "thargor", label = "Thargor" } }

local function NewDropdown(env, K)
	local page = ClosedPage(env, K)
	local dropdown = K.Widgets.Dropdown(page, { options = OPTIONS, value = "valerin" })
	dropdown:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)
	assert(not dropdown.chevron:IsRectValid(), "control: the stub records the chevron placed on a closed page as not drawn")
	return page, dropdown
end

local function DropdownDrawn(env, K, page, dropdown, what)
	Drawn(env, K, page, { chevron = dropdown.chevron }, "the dropdown, " .. what)
end

do
	local env, K = W.New()
	local page, dropdown = NewDropdown(env, K)
	page:Show()
	DropdownDrawn(env, K, page, dropdown, "the first show")
	page:Hide()
	K.Widgets.RestyleAll()
	page:Show()
	DropdownDrawn(env, K, page, dropdown, "reopened after a restyle while closed")
	Reopen(env, page)
	DropdownDrawn(env, K, page, dropdown, "a plain reopen")

	env, K = W.New()
	page, dropdown = NewDropdown(env, K)
	dropdown:Hide()
	page:Show()
	dropdown:Show()
	DropdownDrawn(env, K, page, dropdown, "built hidden on a closed page and shown once the page shows")
	dropdown:Hide()
	K.Widgets.RestyleAll()
	dropdown:Show()
	DropdownDrawn(env, K, page, dropdown, "shown again after a restyle while it was hidden")

	env, K = W.New()
	page, dropdown = NewDropdown(env, K)
	env.SetCombat(true)
	page:Show()
	DropdownDrawn(env, K, page, dropdown, "a first show in combat")
	env.SetCombat(false)
end

local TABS = { { value = "bank", label = "Bank" }, { value = "warband", label = "Warband" } }

local function NewTabs(env, K)
	local page = ClosedPage(env, K)
	local strip = K.Widgets.Tabs(page, { tabs = TABS, value = "bank" })
	strip:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)
	assert(not strip.underline:IsRectValid() and not strip.underGlow:IsRectValid(),
		"control: the stub records the underline and glow placed on a closed page as not drawn")
	return page, strip
end

local function TabsDrawn(env, K, page, strip, what)
	what = "the tab strip, " .. what
	Drawn(env, K, page, { underline = strip.underline, glow = strip.underGlow }, what)
	local tab = strip.buttons[strip:IndexOf(strip:GetValue())]
	local _, relative, _, x = strip.underline:GetPoint(1)
	assert(relative == strip and x == tab.x, what .. ": the underline sits under the selected tab at " .. tab.x .. ", not " .. tostring(x))
end

do
	local env, K = W.New()
	local page, strip = NewTabs(env, K)
	page:Show()
	TabsDrawn(env, K, page, strip, "the first show")
	page:Hide()
	strip:Select("warband")
	W.Settle(env)
	page:Show()
	TabsDrawn(env, K, page, strip, "reopened after a tab change while closed")
	page:Hide()
	K.Widgets.RestyleAll()
	page:Show()
	TabsDrawn(env, K, page, strip, "reopened after a restyle while closed")
	Reopen(env, page)
	TabsDrawn(env, K, page, strip, "a plain reopen")
	W.Click(strip.buttons[1])
	W.Settle(env)
	TabsDrawn(env, K, page, strip, "a tab clicked while it shows")

	env, K = W.New()
	page, strip = NewTabs(env, K)
	strip:Hide()
	page:Show()
	strip:Show()
	TabsDrawn(env, K, page, strip, "built hidden on a closed page and shown once the page shows")
	strip:Hide()
	strip:Select("warband", true, true)
	strip:Show()
	TabsDrawn(env, K, page, strip, "shown again after a tab change while it was hidden")

	env, K = W.New()
	page, strip = NewTabs(env, K)
	env.SetCombat(true)
	page:Show()
	TabsDrawn(env, K, page, strip, "a first show in combat")
	env.SetCombat(false)
end

print("widgets dropdown tabs first show ok")
