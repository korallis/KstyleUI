-- test-skins-button-material.lua: skinned controls have a material fill, a visible edge, a lit top edge and a distinct pressed state.
local S = dofile("Tools/regression/skins_env.lua")
local env, K, ns = S.New({ setup = function(e)
	e.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
end })
K.Modules.Enable("Skins")
local B = S.Blizzard(env)
local button = B.frame("Button", K.Scale.Root())
button:SetSize(100, 28)
button:SetFontString(B.text(button))
K.Skin.Button(button)
ns.PartBKit.Accent(button)
local parts = K.Skin.Parts(button)
assert(parts.material and parts.topLine, "give skinned buttons a vertical material fill and a one-pixel top line")
assert(S.W.SameRGB(parts.backdrop.chrome.rim[1], K.Tokens.Color("medGunLit")), "use medGunLit for an enabled button's edge")
local gradient = S.W.LastCall(parts.material, "SetGradient")
assert(gradient and gradient[1] == "VERTICAL", "skin button material runs vertically")
S.W.Down(button)
local fill = S.W.LastCall(parts.material, "SetColorTexture")
assert(fill and fill[1] == K.Tokens.Color("slotFill"), "pressed buttons use slotFill")
S.W.Up(button)
button:Disable()
assert(S.W.SameRGB(parts.backdrop.chrome.rim[1], K.Tokens.Color("medRimLit")), "disabled buttons have the muted material edge")
local r, g, b = button:GetFontString():GetTextColor()
local er, eg, eb = K.Tokens.Color("textDisabled")
assert(r == er and g == eg and b == eb, "disabled buttons use textDisabled")
K.Options.Write("Skins", "steelButtons", false)
assert(not parts.material:IsShown() and not parts.topLine:IsShown(), "turning steel buttons off removes the added material and top light")
assert(S.W.SameRGB(parts.backdrop.chrome.rim[1], K.Tokens.Color("edgeInner")), "steel buttons off restores the previous edge")
K.Options.Write("Skins", "steelButtons", true)
assert(parts.material:IsShown() and parts.topLine:IsShown(), "steel buttons can be enabled again")

assert(parts.material:IsRectValid() and parts.topLine:IsRectValid(), "control: a button skinned in view draws its material and top line")

-- A button skinned in a hidden window with steel off lays its material and top line out unseen. Turned on while the
-- window is open, both show and draw: in game a texture anchored while hidden draws only once anchored again in view
-- (Codex r4, the Legacy Tree page's Apply button).
local function SkinInHiddenWindow()
	K.Options.Write("Skins", "steelButtons", false)
	local window = B.frame("Frame", K.Scale.Root())
	window:SetSize(200, 100)
	window:SetPoint("CENTER")
	window:Hide()
	local skinned = B.frame("Button", window)
	skinned:SetSize(100, 28)
	skinned:SetPoint("CENTER")
	skinned:SetFontString(B.text(skinned))
	K.Skin.Button(skinned)
	return window, K.Skin.Parts(skinned)
end

local STEEL = { "material", "topLine" }

local function AnchorWrites(skinParts)
	local count = 0
	for _, key in ipairs(STEEL) do
		count = count + #S.W.Calls(skinParts[key], "ClearAllPoints") + #S.W.Calls(skinParts[key], "SetPoint")
	end
	return count
end

local window, hiddenParts = SkinInHiddenWindow()
window:Show()
K.Options.Write("Skins", "steelButtons", true)
for _, key in ipairs(STEEL) do
	local texture = hiddenParts[key]
	assert(texture:IsVisible() and texture:IsRectValid(), "steel turned on with the window open draws the button's " .. key .. " laid out while the window was hidden")
end

-- Anchoring a texture while its window is hidden cannot draw it, so steel turned on with the window still hidden writes
-- no anchor (review of record on eb08dbedb: 4 SetPoint on the Legacy Apply button with Legacy switched off).
local closed, closedParts = SkinInHiddenWindow()
local before = AnchorWrites(closedParts)
K.Options.Write("Skins", "steelButtons", true)
assert(not closed:IsVisible() and closedParts.material:IsShown(), "control: steel shows the material of a button in a closed window")
assert(AnchorWrites(closedParts) == before, "steel turned on with the window closed writes no anchor on the button's steel, got " .. (AnchorWrites(closedParts) - before))

-- A protected button's steel is not anchored in combat, and nothing waits for combat to end on its behalf: once Skins
-- is off, leaving combat writes no anchor (review of record on eb08dbedb: 4 SetPoint after Skins was disabled in combat).
local guarded, guardedParts = SkinInHiddenWindow()
guarded:Show()
rawset(guardedParts.backdrop, "IsProtected", function() return true, true end)
before = AnchorWrites(guardedParts)
env.SetCombat(true)
K.Options.Write("Skins", "steelButtons", true)
assert(guardedParts.material:IsVisible(), "control: steel shows the material of a protected button in combat")
assert(AnchorWrites(guardedParts) == before, "steel turned on in combat writes no anchor on a protected button's steel, got " .. (AnchorWrites(guardedParts) - before))
K.Modules.Disable("Skins")
env.SetCombat(false)
S.W.Settle(env)
assert(AnchorWrites(guardedParts) == before, "leaving combat with Skins off writes no anchor on a protected button's steel, got " .. (AnchorWrites(guardedParts) - before))
K.Modules.Enable("Skins")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("skins button material ok")
