-- test-widgets-chrome-first-show.lua: a card chrome built while hidden, under Frames in ForgedBrackets and in ForgedTicks, draws every shown texture with a valid rect on its first show, and again after live switches of the card material (shown and hidden), of the HUD style and of Chrome:SetShown; each step wears the pieces its material promises (forged frame and grain; brackets or gilt ticks; the Medallions bevel). Every look (Glass, Flat, Slate, ForgedTicks, ForgedBrackets, Medallions) switched to every other and back, on a card and a popup tile, with the card shown and hidden, leaves no chrome texture undrawn.
local W = dofile("Tools/regression/widget_env.lua")

local OTHER = { ForgedBrackets = "ForgedTicks", ForgedTicks = "ForgedBrackets" }

local function Undrawn(card)
	local bad = {}
	for _, region in ipairs({ card:GetRegions() }) do
		if region._type == "Texture" and region:IsVisible() and not region:IsRectValid() then
			local layer, texture = region._state.DrawLayer or {}, region._state.Texture or region._state.ColorTexture or {}
			bad[#bad + 1] = tostring(layer[1]) .. " " .. tostring(layer[2]) .. " " .. tostring(texture[1])
		end
	end
	return bad
end

local function Shown(list)
	local count = 0
	for _, texture in ipairs(list or {}) do
		if texture:IsVisible() then count = count + 1 end
	end
	return count
end

local function Drawn(card, what)
	local bad = Undrawn(card)
	assert(#bad == 0, what .. ": " .. #bad .. " shown textures have no valid rect and are not drawn (" .. table.concat(bad, ", ") .. ")")
end

local function Wears(chrome, material, what)
	local K = chrome.K
	assert(chrome:Material() == K.Tokens.Material(material), what .. ": the card wears " .. material)
	assert(chrome.frameReady and Shown(chrome.materialFrame) == 9 - 1, what .. ": the forged frame shows its eight edge pieces")
	assert(chrome.grain and chrome.grain:IsVisible(), what .. ": the grain shows")
	assert(Shown(chrome.rim) == 0 and Shown(chrome.line) == 0, what .. ": the forged frame replaces the rim and the edge line")
	if material == "ForgedBrackets" then
		assert(Shown(chrome.materialBrackets) == 4, what .. ": four brackets show")
		assert(Shown(chrome.gilt) == 0, what .. ": the brackets replace the gilt ticks")
	else
		assert(Shown(chrome.materialBrackets) == 0, what .. ": no bracket shows")
		assert(Shown(chrome.gilt) == 6, what .. ": the gilt ticks show")
	end
end

for _, material in ipairs({ "ForgedBrackets", "ForgedTicks" }) do
	local env, K = W.New()
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("Widgets", "cardMaterial", material)
	assert(K.HudStyle.Current() == "frames", "the HUD is in Frames")

	local holder = env.CreateFrame("Frame", nil, K.Scale.Root())
	holder:SetSize(400, 300)
	holder:SetPoint("CENTER")
	holder:Hide()
	local card = env.CreateFrame("Frame", nil, holder)
	card:SetPoint("TOPLEFT", holder, "TOPLEFT")
	card:SetSize(320, 200)
	local chrome = K.Widgets.Chrome(card, { shape = "card" })
	chrome.K = K
	assert(chrome.fill == nil, material .. ": a chrome built hidden waits for its first show")

	holder:Show()
	env.RunTimers()
	Drawn(card, material .. ", first show")
	Wears(chrome, material, material .. ", first show")

	local other = OTHER[material]
	K.Options.Write("Widgets", "cardMaterial", other)
	env.RunTimers()
	Drawn(card, material .. " to " .. other .. ", shown")
	Wears(chrome, other, material .. " to " .. other .. ", shown")

	holder:Hide()
	K.Options.Write("Widgets", "cardMaterial", material)
	env.RunTimers()
	holder:Show()
	env.RunTimers()
	Drawn(card, other .. " to " .. material .. " while hidden, shown again")
	Wears(chrome, material, other .. " to " .. material .. " while hidden, shown again")

	chrome:SetShown(false)
	assert(not chrome.grain:IsVisible() and Shown(chrome.fill) == 0, material .. ": SetShown(false) hides the grain and the fill")
	chrome:SetShown(true)
	Drawn(card, material .. ", SetShown(true)")
	Wears(chrome, material, material .. ", SetShown(true)")

	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(chrome:Material() == K.Widgets.SteelMaterial(), material .. ": Medallions puts the card in the steel")
	assert(Shown(chrome.bevel) == 5, material .. ": the steel shows its bevel")
	assert(Shown(chrome.materialFrame) == 0 and Shown(chrome.materialBrackets) == 0 and Shown(chrome.gilt) == 0, material .. ": the steel shows no forged frame, bracket or tick")
	Drawn(card, material .. " to Medallions, shown")

	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	Drawn(card, "Medallions back to " .. material .. ", shown")
	Wears(chrome, material, "Medallions back to " .. material .. ", shown")
	assert(Shown(chrome.bevel) == 0, material .. ": Frames hides the bevel")

	assert(#env._errors == 0 and K.ErrorCount() == 0, material .. ": no error: " .. tostring(env._errors[1]))
end
-- Every look to every other, the card and a popup tile, switched while shown and while hidden, and back.
local LOOKS = { "Glass", "Flat", "Slate", "ForgedTicks", "ForgedBrackets", "Medallions" }
local function Look(K, look)
	if look == "Medallions" then
		K.Options.Write("HudStyle", "style", "medallions")
	else
		K.Options.Write("HudStyle", "style", "frames")
		K.Options.Write("Widgets", "cardMaterial", look)
	end
end
local switches = 0
for _, shape in ipairs({ "card", "tile" }) do
	for _, from in ipairs(LOOKS) do
		for _, to in ipairs(LOOKS) do
			for _, hidden in ipairs(from ~= to and { false, true } or {}) do
				local env, K = W.New()
				Look(K, from)
				local holder = env.CreateFrame("Frame", nil, K.Scale.Root())
				holder:SetSize(400, 300)
				holder:SetPoint("CENTER")
				local card = env.CreateFrame("Frame", nil, holder)
				card:SetPoint("TOPLEFT", holder, "TOPLEFT")
				card:SetSize(320, 200)
				K.Widgets.Chrome(card, { shape = shape, popup = shape == "tile" })
				env.RunTimers()
				local what = shape .. " " .. from .. " to " .. to .. (hidden and " while hidden" or " while shown")
				Drawn(card, what)
				if hidden then holder:Hide() end
				Look(K, to)
				env.RunTimers()
				if hidden then
					holder:Show()
					env.RunTimers()
				end
				Drawn(card, what)
				Look(K, from)
				env.RunTimers()
				Drawn(card, what .. ", and back")
				assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
				switches = switches + 1
			end
		end
	end
end
assert(switches == 120, "every switch ran, got " .. switches)
print("ok widgets chrome first show: ForgedBrackets and ForgedTicks cards draw on first show and after live switches; " .. switches .. " look switches leave no chrome texture undrawn")
