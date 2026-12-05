-- test-groupframes-first-show.lua: AGENTS.md's Draw on first show for the party and raid frames, under Medallions and Frames. The headers lay their buttons and cards out while hidden, so in their default forms and with the party card on (the thin-line rows: test-groupframes-line-first-show), when you join a party, a member joins, the party converts to a raid and grows, you leave and join again, after a setting changes while you are alone, and when a party forms in combat, everything shown draws: no texture is left with an invalid rect, nothing protected is called, and the content frames and cards that re-anchor on show stay unprotected.
local G = dofile("Tools/regression/group_env.lua")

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

local function Buttons(ns)
	local shown = 0
	ns.Unit.ForEach(function(f)
		if f.unit and f:IsVisible() then shown = shown + 1 end
	end)
	return shown
end

-- The repair re-anchors from the content frame's and the card's OnShow, so in combat it relies on neither being
-- protected; the secure button above the content frame is.
local function Unprotected(ns, what)
	ns.Unit.ForEach(function(f)
		if f.unit then
			assert(f:GetParent():IsProtected(), what .. ": the secure button is protected")
			assert(not f:IsProtected(), what .. ": the button's content frame is not protected")
		end
	end)
	for kind, card in pairs(ns.Headers.cards) do
		assert(not card.frame:IsProtected(), what .. ": the " .. kind .. " card is not protected")
	end
end

local function Drawn(env, K, ns, what, want)
	assert(Buttons(ns) == want, what .. ": " .. want .. " group buttons show, not " .. Buttons(ns))
	local undrawn = Undrawn(env.UIParent, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown textures have an invalid rect, not drawn, the first "
		.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	assert(#env._blocked == 0, what .. ": no protected call: " .. tostring(env._blocked[1]))
	Unprotected(ns, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Roster(env, kind, n)
	G.SetRoster(env, kind, n > 0 and G.Members(n) or {})
	env.RunTimers()
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns = G.New({ saved = { version = 2, profiles = { Default = { GroupFrames = { enabled = true } } }, characters = {} } })
	if style == "frames" then K.Options.Write("HudStyle", "style", "frames") end
	env.RunTimers()
	assert(K.HudStyle.Current() == style, "the HUD is in " .. style)
	Drawn(env, K, ns, style .. ", alone", 0)
	Roster(env, "party", 4)
	Drawn(env, K, ns, style .. ", joining a party", 5)
	Roster(env, "party", 2)
	Roster(env, "party", 4)
	Drawn(env, K, ns, style .. ", a member joins", 5)
	Roster(env, "raid", 12)
	Drawn(env, K, ns, style .. ", converted to a raid", 12)
	Roster(env, "raid", 25)
	Drawn(env, K, ns, style .. ", the raid grows to 25", 25)
	Roster(env, nil, 0)
	Drawn(env, K, ns, style .. ", leaving the group", 0)
	K.Options.Write("GroupFrames", "party.height", 48)
	env.RunTimers()
	Roster(env, "party", 3)
	Drawn(env, K, ns, style .. ", joining again after a setting changed while alone", 4)
	Roster(env, nil, 0)
	K.Options.Write("GroupFrames", "party.card", true)
	env.RunTimers()
	Roster(env, "party", 4)
	assert(ns.Headers.cards.party.frame:IsVisible(), style .. ": the party card shows")
	Drawn(env, K, ns, style .. ", joining a party after the party card is turned on while alone", 5)
	Roster(env, nil, 0)
	env.SetCombat(true)
	Roster(env, "party", 4)
	Drawn(env, K, ns, style .. ", a party formed in combat", 5)
	env.SetCombat(false)
	env.RunTimers()
	Drawn(env, K, ns, style .. ", after that combat", 5)
end

print("groupframes first show ok")
