-- test-skins-closed-in-combat.lua: a skinned window opened in combat and closed before combat ends gets its skin at its next show, not while closed, so every texture the skin draws has a valid rect when the window opens again, as on a window first opened out of combat; for every stand-in window. In game a texture anchored while its window is hidden is not drawn, and a skin built at the end of combat on a closed window left close glyphs, chevrons, dividers, bar glass and Legacy's solid panel and gems undrawn (DC-20261207-19 review).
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

-- Close(parts) hides each window the player closes: a shown frame with no other shown frame above it. Frames inside a
-- window keep their own shown state, as Blizzard leaves them.
local function Close(parts)
	local listed = {}
	for _, frame in ipairs(parts.show) do listed[frame] = true end
	for _, frame in ipairs(parts.show) do
		local above, inside = frame:GetParent(), false
		while above and not inside do
			inside = listed[above] == true
			above = above:GetParent()
		end
		if not inside then frame:Hide() end
	end
end

-- The quest log skin's frame, QuestMapFrame, stays shown inside the closed map, so the registry applies it when Skins
-- starts (Watch reads IsShown) and it never waits for the map to open; 4 of its quest log textures then have no valid
-- rect on the first open. A follow-up of DC-20261207-19: this fails once the registry waits for the map, and the entry
-- goes.
local APPLIED_AT_LOAD = { questLog = true }

-- Opened(spec, closedInCombat) -> how many of the skin's shown textures have no valid rect once the window shows, the
-- window closed at login and opened as a player opens it; closedInCombat first opens it in combat and closes it before
-- combat ends.
local function Opened(spec, closedInCombat)
	local B, parts
	local env, K, ns = S.New({ before = function(e)
		B = S.Blizzard(e)
		parts = select(2, Windows.Build(spec.key, e, B))
		Close(parts)
	end })
	K.Modules.Enable("Skins")
	if spec.addon then S.LoadAddOn(env, spec.addon) end
	local function ShowWindow()
		for _, frame in ipairs(parts.show) do S.Show(frame) end
		env.RunTimers()
		W.Settle(env)
	end
	for _, skin in ipairs(spec.skins) do
		Check(ns.Skins.IsApplied(skin) == (APPLIED_AT_LOAD[skin] == true), spec.key .. ": the " .. skin .. " skin waits for its window to open, or is a listed exception that applies at load")
	end
	if closedInCombat then
		env.SetCombat(true)
		ShowWindow()
		Close(parts)
		env.SetCombat(false)
		W.Settle(env)
		for _, skin in ipairs(spec.skins) do
			Check(APPLIED_AT_LOAD[skin] or not ns.Skins.IsApplied(skin), spec.key .. ": closed before combat ends, the " .. skin .. " skin waits for the window to open again")
		end
	end
	ShowWindow()
	for _, skin in ipairs(spec.skins) do
		Check(ns.Skins.IsApplied(skin), spec.key .. ": the " .. skin .. " skin applies when the window opens")
	end
	Check(#env._errors == 0, spec.key .. ": " .. tostring(env._errors[1]))
	return #Undrawn(B, parts)
end

-- Two loot rolls or two popups open in combat and the first closed before combat ends: the skin styles all four of its
-- frames, Blizzard fills the lowest free one first, so the second still shows and takes its skin when combat ends.
local SIBLINGS = { lootrolls = { "GroupLootFrame1", "GroupLootFrame2" }, popups = { "StaticPopup1", "StaticPopup2" } }

local function SiblingStillOpen(spec, names)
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
	env.SetCombat(false)
	W.Settle(env)
	for _, skin in ipairs(spec.skins) do
		Check(ns.Skins.IsApplied(skin), spec.key .. ": with " .. names[2] .. " still open when combat ends, the " .. skin .. " skin applies")
	end
	local undrawn = #Undrawn(B, { show = { second } })
	Check(undrawn == 0, spec.key .. ": " .. names[2] .. ", open when its skin applied, has " .. undrawn .. " undrawn skin textures")
	Check(#env._errors == 0, spec.key .. ": " .. tostring(env._errors[1]))
end

for _, spec in ipairs(Windows.LIST) do
	if SIBLINGS[spec.key] and (not arg[1] or arg[1] == spec.key) then
		SiblingStillOpen(spec, SIBLINGS[spec.key])
	end
	if not arg[1] or arg[1] == spec.key then
		local outOfCombat, afterCombat = Opened(spec, false), Opened(spec, true)
		Check(afterCombat <= outOfCombat, spec.key .. ": opened again after combat, " .. afterCombat .. " of the skin's shown textures have no valid rect, more than the " .. outOfCombat .. " on a window opened out of combat")
	end
end

if #failures > 0 then
	error(#failures .. " closed-in-combat failures:\n" .. table.concat(failures, "\n"))
end
print("skins closed in combat ok: every window opened after combat draws its skin as one opened out of combat")
