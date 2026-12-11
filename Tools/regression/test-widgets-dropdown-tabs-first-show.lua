-- test-widgets-dropdown-tabs-first-show.lua: AGENTS.md's Draw on first show for the kit's dropdown and tab strip.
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

local function CountAnchors(texture)
	local count = 0
	for _, method in ipairs({ "SetPoint", "ClearAllPoints" }) do
		local anchor = texture[method]
		texture[method] = function(self, ...)
			count = count + 1
			return anchor(self, ...)
		end
	end
	return function() return count end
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
	local glowAnchors, underlineCleared = CountAnchors(strip.underGlow), 0
	local clear = strip.underline.ClearAllPoints
	strip.underline.ClearAllPoints = function(self)
		underlineCleared = underlineCleared + 1
		return clear(self)
	end
	K.Widgets.RestyleAll()
	assert(glowAnchors() == 0 and underlineCleared == 0, "a strip restyled while closed leaves its repair for its next show, not "
		.. glowAnchors() .. " glow and " .. underlineCleared .. " underline anchoring calls")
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

	env, K = W.New()
	page = ClosedPage(env, K)
	strip = K.Widgets.Tabs(page, {})
	strip:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)
	page:Show()
	assert(not strip.underline:IsShown() and not strip.underGlow:IsShown(), "a strip with no tabs shows no underline")
	strip:SetTabs(TABS, "warband")
	TabsDrawn(env, K, page, strip, "shown with no tabs, then given its tabs")
end

do
	local env, K = W.New()
	local page = env.CreateFrame("Frame", nil, K.Scale.Root(), "SecureHandlerStateTemplate")
	page:SetSize(400, 300)
	page:SetPoint("CENTER")
	env.RegisterStateDriver(page, "visibility", "[combat] show; hide")
	local dropdown = K.Widgets.Dropdown(page, { options = OPTIONS, value = "valerin" })
	dropdown:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)
	local strip = K.Widgets.Tabs(page, { tabs = TABS, value = "bank" })
	strip:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -50)
	for _, host in ipairs({ dropdown, strip }) do
		local secure = env.CreateFrame("Button", nil, host, "SecureActionButtonTemplate")
		secure:SetSize(12, 12)
		secure:SetPoint("LEFT", host, "RIGHT")
	end
	local control = env.CreateFrame("Frame", nil, page)
	local mark = control:CreateTexture()
	W.Lockdown(env, { dropdown, strip, control })
	env.SetCombat(true)
	assert(dropdown:IsVisible() and strip:IsVisible(), "a page shown by its state driver in combat shows both widgets")
	assert(#env._blockedAnchors == 0, "a widget protected by a secure child, first shown in combat: the game blocks "
		.. #env._blockedAnchors .. " anchoring calls, the first " .. tostring(env._blockedAnchors[1]))
	mark:SetPoint("CENTER")
	assert(#env._blockedAnchors == 1, "control: the lockdown model records an anchoring call on a protected frame's texture")
	env._blockedAnchors[1] = nil
	local glowAnchors = CountAnchors(strip.underGlow)
	K.Widgets.RestyleAll()
	assert(glowAnchors() == 0, "a protected strip restyled in combat leaves its glow for the end of combat, not "
		.. glowAnchors() .. " anchoring calls the game blocks")
	env.UnregisterStateDriver(page, "visibility")
	env.SetCombat(false)
	env.RunTimers()
	local textures = { chevron = dropdown.chevron, underline = strip.underline, glow = strip.underGlow }
	Drawn(env, K, page, textures, "widgets protected by a secure child, first shown in combat and still open when it ends")
end

print("widgets dropdown tabs first show ok")
