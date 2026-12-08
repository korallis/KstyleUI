-- test-skins-closed-in-combat.lua: every stand-in window draws its whole skin however a player opens it: first opened, opened in combat and closed before combat ends then opened again, its inner frames shown after the window, or a page, tab or panel hidden when the skin applied chosen later; a second loot roll or popup left open, or brought back with the UI after combat, takes its skin and draws it; and the registry redraws a window on show only while its skin is on. In game a texture anchored while it is hidden is not drawn, and a skin applied to a closed window at the end of combat left close glyphs, chevrons, dividers, bar glass and Legacy's solid panel and gems undrawn (DC-20261207-19 reviews r1 and r2).
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S
local W = S.W

local failures = {}
local function Check(ok, message)
	if not ok then failures[#failures + 1] = message end
end

-- Undrawn(B, parts) -> the shown textures under the window's frames that the stand-in did not make and whose rect is
-- invalid: the skin's own textures the game would not draw.
local function Undrawn(B, parts)
	local blizzard, into, seen = {}, {}, {}
	for _, object in ipairs(B.made) do blizzard[object] = true end
	local function Walk(frame)
		if seen[frame] then return end
		seen[frame] = true
		for _, region in ipairs({ frame:GetRegions() }) do
			if not blizzard[region] and region:GetObjectType() == "Texture" and region:IsVisible() and not region:IsRectValid() then
				into[#into + 1] = region
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			if child:IsVisible() then Walk(child) end
		end
	end
	for _, frame in ipairs(parts.show) do Walk(frame) end
	return into
end

-- Outer(parts) -> the shown frames with no other shown frame above them (the windows a player opens and closes), and
-- the frames inside them.
local function Outer(parts)
	local listed, outer, inner = {}, {}, {}
	for _, frame in ipairs(parts.show) do listed[frame] = true end
	for _, frame in ipairs(parts.show) do
		local above, inside = frame:GetParent(), false
		while above and not inside do
			inside = listed[above] == true
			above = above:GetParent()
		end
		local into = inside and inner or outer
		into[#into + 1] = frame
	end
	return outer, inner
end

-- Close(parts) hides each window the player closes. Frames inside a window keep their own shown state, as Blizzard
-- leaves them.
local function Close(parts)
	for _, frame in ipairs((Outer(parts))) do frame:Hide() end
end

-- The ways a player opens a window, each leaving some of the skin's parts hidden when it applies or anchors them:
-- open: closed at login, then opened.
-- closedInCombat: opened in combat and closed before combat ends, so the skin applies to the closed window; then opened.
-- partsLater: the window's own frame opened first and its inner frames after, as a page, tab or listener shows.
local SEQUENCES = { "open", "closedInCombat", "partsLater" }

-- Opened(spec, sequence) -> how many of the skin's shown textures have no valid rect once the window shows.
local function Opened(spec, sequence)
	local B, parts
	local env, K, ns = S.New({ before = function(e)
		B = S.Blizzard(e)
		parts = select(2, Windows.Build(spec.key, e, B))
		Close(parts)
	end })
	K.Modules.Enable("Skins")
	if spec.addon then S.LoadAddOn(env, spec.addon) end
	local function ShowWindow(frames)
		for _, frame in ipairs(frames) do S.Show(frame) end
		env.RunTimers()
		W.Settle(env)
	end
	if sequence == "closedInCombat" then
		env.SetCombat(true)
		ShowWindow(parts.show)
		Close(parts)
		env.SetCombat(false)
		W.Settle(env)
	end
	if sequence == "partsLater" then
		local outer, inner = Outer(parts)
		for _, frame in ipairs(inner) do frame:Hide() end
		ShowWindow(outer)
		ShowWindow(inner)
	else
		ShowWindow(parts.show)
	end
	for _, skin in ipairs(spec.skins) do
		Check(ns.Skins.IsApplied(skin), spec.key .. ": the " .. skin .. " skin applies when the window opens")
	end
	Check(#env._errors == 0, spec.key .. ": " .. tostring(env._errors[1]))
	return #Undrawn(B, parts)
end

-- HiddenInside(frames) -> the frames under frames that are hidden while every frame above them shows: the pages, tabs
-- and panels a player can show inside an open window.
local function HiddenInside(frames)
	local hidden = {}
	local function Collect(frame)
		for _, child in ipairs({ frame:GetChildren() }) do
			if child:IsShown() then Collect(child) else hidden[#hidden + 1] = child end
		end
	end
	for _, frame in ipairs(frames) do Collect(frame) end
	return hidden
end

-- Path(frame) -> the frame's names up to UIParent, for a failure message.
local function Path(frame)
	local names = {}
	while frame and frame:GetName() ~= "UIParent" do
		names[#names + 1] = frame:GetName() or frame:GetObjectType()
		frame = frame:GetParent()
	end
	return table.concat(names, " in ")
end

-- ShownInside(spec) opens the window as a player does, then shows each frame inside it that was hidden when the skin
-- applied, one at a time, as choosing a page or tab does; each must draw the skin's parts under it.
local function ShownInside(spec)
	local B, parts
	local env, K = S.New({ before = function(e)
		B = S.Blizzard(e)
		parts = select(2, Windows.Build(spec.key, e, B))
		Close(parts)
	end })
	K.Modules.Enable("Skins")
	if spec.addon then S.LoadAddOn(env, spec.addon) end
	for _, frame in ipairs(parts.show) do S.Show(frame) end
	env.RunTimers()
	W.Settle(env)
	for _, inside in ipairs(HiddenInside(parts.show)) do
		S.Show(inside)
		env.RunTimers()
		W.Settle(env)
		local undrawn = #Undrawn(B, { show = { inside } })
		Check(undrawn == 0, spec.key .. ": " .. Path(inside) .. ", shown after the window opened, has " .. undrawn .. " undrawn skin textures")
		inside:Hide()
	end
	Check(#env._errors == 0, spec.key .. " inner frames: " .. tostring(env._errors[1]))
end

-- Two loot rolls or two popups open in combat and the first closed before combat ends: the skin styles all four of its
-- frames, Blizzard fills the lowest free one first, so the second still shows. With hideUI the whole UI is hidden when
-- combat ends (Alt+Z) and shown again after, so the second comes back with the first still closed (DC-20261207-19 r2).
-- Either way the second takes its skin and draws it.
local SIBLINGS = { lootrolls = { "GroupLootFrame1", "GroupLootFrame2" }, popups = { "StaticPopup1", "StaticPopup2" } }

local function SiblingStillOpen(spec, names, hideUI)
	local B
	local env, K, ns = S.New({ before = function(e)
		B = S.Blizzard(e)
		Windows.Build(spec.key, e, B)
	end })
	K.Modules.Enable("Skins")
	if spec.addon then S.LoadAddOn(env, spec.addon) end
	local first, second = env[names[1]], env[names[2]]
	env.SetCombat(true)
	S.Show(first)
	S.Show(second)
	env.RunTimers()
	W.Settle(env)
	first:Hide()
	if hideUI then env.UIParent:Hide() end
	env.SetCombat(false)
	W.Settle(env)
	if hideUI then
		S.Show(env.UIParent)
		env.RunTimers()
		W.Settle(env)
	end
	local when = hideUI and "back with the UI after combat" or "still open when combat ends"
	for _, skin in ipairs(spec.skins) do
		Check(ns.Skins.IsApplied(skin), spec.key .. ": with " .. names[2] .. " " .. when .. " and " .. names[1] .. " closed, the " .. skin .. " skin applies")
	end
	local undrawn = #Undrawn(B, { show = { second } })
	Check(undrawn == 0, spec.key .. ": " .. names[2] .. " " .. when .. " has " .. undrawn .. " undrawn skin textures")
	Check(#env._errors == 0, spec.key .. ": " .. tostring(env._errors[1]))
end

for _, spec in ipairs(Windows.LIST) do
	if SIBLINGS[spec.key] and (not arg[1] or arg[1] == spec.key) then
		SiblingStillOpen(spec, SIBLINGS[spec.key], false)
		SiblingStillOpen(spec, SIBLINGS[spec.key], true)
	end
	if not arg[1] or arg[1] == spec.key then
		for _, sequence in ipairs(SEQUENCES) do
			local undrawn = Opened(spec, sequence)
			Check(undrawn == 0, spec.key .. " (" .. sequence .. "): " .. undrawn .. " of the skin's shown textures have no valid rect")
		end
		ShownInside(spec)
	end
end

-- SkinTextures(B, frame) -> the textures under frame that the stand-in did not make: the skin's own.
local function SkinTextures(B, frame)
	local blizzard, into = {}, {}
	for _, object in ipairs(B.made) do blizzard[object] = true end
	local function Walk(f)
		for _, region in ipairs({ f:GetRegions() }) do
			if not blizzard[region] and region:GetObjectType() == "Texture" then into[#into + 1] = region end
		end
		for _, child in ipairs({ f:GetChildren() }) do Walk(child) end
	end
	Walk(frame)
	return into
end

-- The registry redraws a window on show only while its skin is on. Each of the skin's shown textures is anchored again
-- while the window is hidden, so none has a valid rect; shown again, the window gets them all back with the skin on and
-- keeps the ones only the registry redraws with it switched off.
local function RedrawOnlyWhileOn(on)
	local B
	local env, K = S.New({ before = function(e)
		B = S.Blizzard(e)
		Windows.Build("legacy", e, B)
	end })
	K.Modules.Enable("Skins")
	S.LoadAddOn(env, "Blizzard_LegacySystem")
	local frame = env.LegacySystemFrame
	S.Show(frame)
	W.Settle(env)
	local textures = {}
	for _, texture in ipairs(SkinTextures(B, frame)) do
		if texture:IsVisible() and texture:GetNumPoints() > 0 then textures[#textures + 1] = texture end
	end
	frame:Hide()
	for _, texture in ipairs(textures) do
		local point = { texture:GetPoint(1) }
		texture:SetPoint(unpack(point))
	end
	if not on then K.Options.Write("Skins", "legacy.enabled", false) end
	S.Show(frame)
	W.Settle(env)
	local undrawn = 0
	for _, texture in ipairs(textures) do
		if not texture:IsRectValid() then undrawn = undrawn + 1 end
	end
	if on then
		Check(undrawn == 0, "legacy on: shown again, " .. undrawn .. " of " .. #textures .. " skin textures anchored while hidden are still undrawn")
	else
		Check(undrawn > 0, "legacy switched off: the registry still redrew all " .. #textures .. " skin textures on show")
	end
	Check(#env._errors == 0, "legacy redraw: " .. tostring(env._errors[1]))
end

if not arg[1] then
	RedrawOnlyWhileOn(true)
	RedrawOnlyWhileOn(false)
end

if #failures > 0 then
	error(#failures .. " closed-in-combat failures:\n" .. table.concat(failures, "\n"))
end
print("skins closed in combat ok: every window draws its whole skin however it opens")
