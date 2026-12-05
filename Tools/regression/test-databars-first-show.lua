-- test-databars-first-show.lua: AGENTS.md's Draw on first show for the data bars under Medallions and Frames. A bar is styled while its content hides, so the reputation bar shown by watching a faction, the experience bar shown when experience gain comes back on and the honour bar shown on entering a battleground, each again after all three hide and come back, and all three at a login where each is already there, draw every shown texture, the segment ticks and the lit glass included: none is left with an invalid rect.
local D = dofile("Tools/regression/databars_env.lua")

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

local BARS = { "xp", "rep", "honor" }
local FACTION = { factionID = 72, name = "Stormwind", reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 4500 }
local HONOR = { honor = 10, honorMax = 100, honorLevel = 3 }

local function Drawn(env, K, ns, what, want)
	local shown = 0
	for _, id in ipairs(BARS) do
		local view = ns.Bars.views[id]
		if view.content:IsVisible() then
			shown = shown + 1
			local undrawn = Undrawn(view.holder, {})
			local first = undrawn[1]
			assert(#undrawn == 0, what .. ": the " .. id .. " bar shows " .. #undrawn .. " textures with an invalid rect, not drawn, the first "
				.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when the bar shows")
		end
	end
	assert(shown == want, what .. ": " .. want .. " bars show, not " .. shown)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Fire(env, ...)
	for _, event in ipairs({ ... }) do env.FireEvent(event) end
	env.RunTimers()
	D.W.Settle(env)
end

local function Login(style, game, setup)
	local env, K, ns, state = D.New({ game = game, setup = setup })
	if style == "frames" then K.Options.Write("HudStyle", "style", "frames") end
	Fire(env, "PLAYER_ENTERING_WORLD")
	assert(K.HudStyle.Current() == style, "the HUD is in " .. style)
	return env, K, ns, state
end

local function Game(extra)
	local game = {}
	for key, value in pairs(HONOR) do game[key] = value end
	for key, value in pairs(extra) do game[key] = value end
	return game
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns, game = Login(style, Game({ xpDisabled = true }), function(_, state) state.faction = nil end)
	Drawn(env, K, ns, style .. ", login with no bar to show", 0)
	game.faction = FACTION
	Fire(env, "UPDATE_FACTION")
	Drawn(env, K, ns, style .. ", watching a faction", 1)
	game.xpDisabled = false
	Fire(env, "ENABLE_XP_GAIN")
	Drawn(env, K, ns, style .. ", experience gain on", 2)
	game.battlefield = true
	Fire(env, "ZONE_CHANGED_NEW_AREA")
	Drawn(env, K, ns, style .. ", entering a battleground", 3)
	game.faction, game.xpDisabled, game.battlefield = nil, true, false
	Fire(env, "UPDATE_FACTION", "DISABLE_XP_GAIN", "ZONE_CHANGED_NEW_AREA")
	Drawn(env, K, ns, style .. ", all three gone", 0)
	game.faction, game.xpDisabled, game.battlefield = FACTION, false, true
	Fire(env, "UPDATE_FACTION", "ENABLE_XP_GAIN", "ZONE_CHANGED_NEW_AREA")
	Drawn(env, K, ns, style .. ", all three back", 3)

	env, K, ns = Login(style, Game({ battlefield = true }))
	Drawn(env, K, ns, style .. ", login with all three there", 3)
end

print("databars first show ok")
