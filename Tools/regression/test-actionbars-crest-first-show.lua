-- test-actionbars-crest-first-show.lua: AGENTS.md's Draw on first show for the Medallions crest: for every class, no shown texture under the crest hub has an invalid rect on its first show, each time it shows again (Show the crest Off, Minimal or Light and back, Birg's stand-alone crest back on Full after Light, Light's disc and readouts on their first show, Frames and back, Free with its element hidden and shown, shown only in combat) or through its own states (Seat the crest, each motion level, a target, combat, the rail's icons, the hunter's pet out, dead and gone), a hub shown again while auras are secret raises no error, laying it out again never reads the engine's aura buttons, even when an aura container answers the generic type Frame or a secret type, with auras readable or secret, or an unmarked frame's or texture's type cannot be read, and the hunter's active Rapid Fire draws its crown and seat backing, whether its buff arrives with auras readable or secret or on a freed rail first built hidden, and darkens them when the buff ends.
local R = dofile("Tools/regression/ranged_env.lua")
local Slots = R.Slots

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- The owner's in-game reading of 2026-11-27 on the setup's Your addons step: a texture anchored while it or a parent was
-- hidden read IsRectValid false and was not drawn when it showed. stubs/wow.lua models it. The walk reads as the
-- engine, so it also sees the addon's textures inside the engine's aura buttons while auras are secret.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

-- AGENTS.md: never read state back from the engine's aura buttons. aura_slots.lua marks each one with _shownAspect.
local WALK = { CanBeAccessedInContext = true, IsProtected = true, GetRegions = true, GetChildren = true, GetNumPoints = true, GetPoint = true, IsRectValid = true }
local function Buttons(frame, into)
	if rawget(frame, "_shownAspect") then into[#into + 1] = frame end
	for _, child in ipairs({ frame:GetChildren() }) do Buttons(child, into) end
	return into
end

for _, class in ipairs(CLASSES) do
	local env, K, ns = R.New(class, { trinket = true })
	local hub = ns.Slab.hub
	local function Drawn(what, hidden)
		env.RunTimers()
		assert(hub:IsVisible() == not hidden, class .. ": the crest is " .. (hidden and "hidden" or "shown") .. " " .. what)
		local undrawn = Slots.Engine(env, Undrawn, hub, {})
		local first = undrawn[1]
		assert(#undrawn == 0, class .. " " .. what .. ": " .. #undrawn .. " shown textures under the crest have an invalid rect and are not drawn, the first "
			.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
	end
	Drawn("on its first show")

	local buttons, from = Slots.Engine(env, Buttons, hub, {}), {}
	for _, button in ipairs(buttons) do from[button] = #button._calls end
	for _, look in ipairs({ "off", "minimal", "light" }) do
		K.Options.Write("Crest", "look", look)
		if look == "off" then env.RunTimers() else Drawn("on its first " .. look .. " show") end
		K.Options.Write("Crest", "look", "full")
		Drawn("shown Full again after " .. look)
	end
	for _, button in ipairs(buttons) do
		for i = from[button] + 1, #button._calls do
			local method = button._calls[i].method
			assert(not WALK[method], class .. ": the crest shown again calls " .. method .. " on the engine's aura button")
		end
	end
	K.Options.Write("Crest", "look", "minimal")
	Drawn("shown Minimal")
	K.Options.Write("Crest", "look", "light")
	Drawn("shown Light again")
	K.Options.Write("Crest", "look", "full")
	K.Options.Write("HudStyle", "style", "frames")
	Drawn("under Frames", true)
	K.Options.Write("HudStyle", "style", "medallions")
	Drawn("back under Medallions")

	K.Options.Write("ActionBars", "seatedCrest", false)
	Drawn("with Seat the crest off")
	K.Options.Write("ActionBars", "seatedCrest", true)
	Drawn("with Seat the crest on again")
	for _, level in ipairs({ "off", "calm", "full" }) do
		K.Options.Write("Medallions", "motion", level)
		Drawn("at motion " .. level)
	end
	K.Options.Write("ActionBars", "crestRailIcons", false)
	Drawn("with Spell icons on the rail off")
	K.Options.Write("ActionBars", "crestRailIcons", true)
	Drawn("with Spell icons on the rail on again")
	env.SetTarget(true)
	Drawn("with a target")
	env.SetCombat(true)
	Drawn("in combat")
	env.SetCombat(false)
	env.SetTarget(false)
	Drawn("after combat")

	if class == "HUNTER" then
		env._pet = { max = 100, missing = 0, mood = 3, focus = 50 }
		env.FireEvent("UNIT_PET", "player")
		Drawn("with the pet out")
		env._pet.dead = true
		env.FireEvent("UNIT_PET", "player")
		Drawn("with the pet dead")
		env._pet = nil
		env.FireEvent("UNIT_PET", "player")
		Drawn("with the pet gone")
	end

	K.Options.Write("Crest", "placement", "free")
	K.Options.Write("Crest", "rail", "free")
	Drawn("Free to move")
	K.Layout.Set("actionbars.crest", "shown", "never")
	Drawn("on a hidden element", true)
	K.Layout.Set("actionbars.crest", "shown", "always")
	Drawn("on its element shown again")
	K.Layout.Set("actionbars.crest", "shown", "combat")
	Drawn("out of combat on an In combat element", true)
	env.SetCombat(true)
	Drawn("shown by combat")
	assert(#env._blocked == 0, class .. ": a crest shown by combat makes no protected call: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	K.Layout.Set("actionbars.crest", "shown", "always")
	K.Options.Write("Crest", "rail", "crest")
	K.Options.Write("Crest", "placement", "slab")
	Drawn("back in the slab")

	-- Aura data turns secret during a boss pull before combat lockdown, and the engine's aura buttons then refuse addon calls.
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	K.Options.Write("Crest", "look", "off")
	env.RunTimers()
	K.Options.Write("Crest", "look", "full")
	Drawn("shown again while auras are secret")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Drawn("once auras read again")
	R.Clean(env, K)
end

-- Birg's stand-alone crest lays its art out again on each layout pass, so on Light the hidden crest and bloom are
-- anchored while hidden, and Full shows them again on a hub that is already shown.
do
	local env, K, ns = R.New("DRUID", { trinket = true })
	assert(K.Setup.Apply({ layout = "Birg", hudStyle = "medallions", modules = { ActionBars = true } }), "Setup.Apply refused Birg")
	local hub = ns.Slab.hub
	for _, look in ipairs({ "light", "full" }) do
		K.Options.Write("Crest", "look", look)
		env.RunTimers()
		local undrawn = Slots.Engine(env, Undrawn, hub, {})
		assert(hub:IsVisible() and #undrawn == 0, "Birg on " .. look .. " after Light: " .. #undrawn .. " shown crest textures have an invalid rect and are not drawn")
	end
	R.Clean(env, K)
end

-- The engine shows the Rapid Fire seat's and the crown's aura slots when the buff arrives, after the addon placed its
-- textures under them while they were hidden, so a crown or seat backing kept under a slot stays undrawn. A rail freed
-- from the crest and hidden when the hunter learns Rapid Fire builds the crown away from the hub's own walk.
local L = dofile("Tools/regression/crest_rail_lib.lua")
local KNOWN = { 13165, 883, 75, 19574, 19577, 14305 }
local function Pieces(frame)
	local found = {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then found[tostring(region:GetTexture())] = region end
	end
	return found
end
for _, case in ipairs({ { when = "arriving" }, { when = "arriving while auras are secret", secret = true },
	{ when = "on a freed rail that was hidden when Rapid Fire was learned", free = true } }) do
	local env, K, ns = L.New("HUNTER", { known = case.free and KNOWN or { 3045, unpack(KNOWN) }, tree = 1, sigils = true })
	local r = L.Rail(ns)
	L.Awake(env)
	if case.free then
		K.Options.Write("Crest", "placement", "free")
		K.Options.Write("Crest", "rail", "free")
		K.Layout.Set("actionbars.rail", "shown", "never")
		env.RunTimers()
		assert(not r:IsVisible(), "the freed rail is hidden")
		L.R.Learn(env, 3045)
		env.RunTimers()
		-- Blizzard's documentation does not say how the client names an aura container's type, so the crown's walk must
		-- stay off the game's aura slots even when a container answers the generic Frame. The seats' own walk is the
		-- shared Widgets.Reanchor's, so this reads only the crown's slots.
		Slots.Engine(env, function(frame)
			local function Plain(f)
				if f._type == "AuraContainer" then f.GetObjectType = function() return "Frame" end end
				for _, child in ipairs({ f:GetChildren() }) do Plain(child) end
			end
			Plain(frame)
		end, r.crown)
		local buttons, from = Slots.Engine(env, Buttons, r.crown, {}), {}
		for _, button in ipairs(buttons) do from[button] = #button._calls end
		K.Layout.Set("actionbars.rail", "shown", "always")
		env.RunTimers()
		assert(r:IsVisible(), "the freed rail shows again")
		for _, button in ipairs(buttons) do
			for i = from[button] + 1, #button._calls do
				assert(not WALK[button._calls[i].method], "the freed rail's crown shown again calls " .. button._calls[i].method .. " on the engine's aura button")
			end
		end
	end
	local seat = r.made.rapid
	local function Texture(token) return tostring((K.Tokens.Texture(token))) end
	assert(seat.face and seat.back, "the crown's face and the seat's backing sit on the rail's own layers, not inside the game's aura slots")
	local face, back = Pieces(seat.face), Pieces(seat.back)
	-- The crown's glow, enamel, ring, last-fifth notch and signal dot, and the seat's dark backing (SlabRail.lua Major).
	local pieces = { glow = face[Texture("glow")], enamel = face[Texture("medEnamel")], ring = face[Texture("medRing")],
		notch = face[Texture("diamond")], dot = face[Texture("dot")], backing = back[Texture("dot")] }
	local NAMES = { "glow", "enamel", "ring", "notch", "dot", "backing" }
	for _, name in ipairs(NAMES) do assert(pieces[name], "Rapid Fire's crown or seat has its " .. name) end
	assert(seat.face:GetEffectiveAlpha() == 0 and seat.back:GetEffectiveAlpha() == 0, "the crown's face and the seat's backing are dark before Rapid Fire's buff " .. case.when)
	if case.secret then
		env._aurasSecret = true
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	end
	L.Cast(env, 3045)
	L.Auras(env, { { 3045, 15 } })
	env.RunTimers()
	assert(r.owner == seat, "Rapid Fire owns the crown with its buff " .. case.when)
	for what, root in pairs({ crown = r.crown, ["Rapid Fire seat"] = seat }) do
		local undrawn = Slots.Engine(env, Undrawn, root, {})
		assert(#undrawn == 0, "Rapid Fire's buff " .. case.when .. ": " .. #undrawn .. " shown textures under the " .. what
			.. " have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and undrawn[1]:GetTexture()))
	end
	for _, name in ipairs(NAMES) do
		local t = pieces[name]
		assert(t:IsVisible() and t:IsRectValid(), "Rapid Fire's " .. name .. " shows with a valid rect with its buff " .. case.when)
		local lit = t:GetEffectiveAlpha() > 0
		assert(lit == (name ~= "dot"), "Rapid Fire's " .. name .. (name == "dot" and " stays at zero alpha" or " is lit") .. " with its buff " .. case.when)
	end
	L.Auras(env, {})
	env.RunTimers()
	assert(seat.face:GetEffectiveAlpha() == 0 and seat.back:GetEffectiveAlpha() == 0, "the crown's face and the seat's backing go dark when Rapid Fire's buff " .. case.when .. " ends")
	R.Clean(env, K)
end

local function Hunter()
	local env, K, ns = L.New("HUNTER", { known = { 13165, 883, 75, 19574, 3045, 19577, 14305 }, tree = 1, sigils = true })
	K.Options.Write("Crest", "look", "off")
	env.RunTimers()
	return env, K, ns.Slab.hub
end
local function ShowAgain(env, K, hub, secretAuras, what)
	if secretAuras then
		env._aurasSecret = true
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	end
	K.Options.Write("Crest", "look", "full")
	env.RunTimers()
	assert(hub:IsVisible(), what .. ": the crest shows")
end
local function Untouched(frames, from, calls, what)
	for _, frame in ipairs(frames) do
		for i = from[frame] + 1, #frame._calls do
			local method = frame._calls[i].method
			assert(not calls[method], what .. ": the walk calls " .. method .. " on " .. frame._seen)
		end
	end
end
for _, secretAuras in ipairs({ false, true }) do
	local auras = " with auras " .. (secretAuras and "secret" or "readable")
	for _, answer in ipairs({ "Frame", "secret" }) do
		local env, K, hub = Hunter()
		local what = "a hunter's crest shown again" .. auras .. " and its aura containers answering " .. answer
		local kind = answer == "Frame" and "Frame" or env.Secret("AuraContainer")
		local containers, typed = {}, 0
		local function Disguise(frame)
			for _, child in ipairs({ frame:GetChildren() }) do
				if child._type == "AuraContainer" then
					containers[#containers + 1] = child
					child._seen = "a container marked with KeepOut"
					child.GetObjectType = function() typed = typed + 1 return kind end
				end
				Disguise(child)
			end
		end
		Slots.Engine(env, Disguise, hub)
		local buttons, from = Slots.Engine(env, Buttons, hub, {}), {}
		assert(#buttons > 0 and #containers > 0, what .. ": the crest has aura containers and engine aura buttons to guard")
		for _, button in ipairs(buttons) do from[button], button._seen = #button._calls, "the engine's aura button" end
		for _, container in ipairs(containers) do from[container] = #container._calls end
		ShowAgain(env, K, hub, secretAuras, what)
		Untouched(buttons, from, WALK, what)
		Untouched(containers, from, WALK, what)
		assert(typed == 0, what .. ": the walk reads the type of a container marked with KeepOut " .. typed .. " times")
		R.Clean(env, K)
	end
	-- A frame of the addon's own, not marked with KeepOut, whose type is secret or raises: the walk skips it before
	-- IsProtected and never enters it.
	for _, answer in ipairs({ "secret", "an error" }) do
		local env, K, hub = Hunter()
		local what = "a hunter's crest shown again" .. auras .. " over a frame whose type answers " .. answer
		local unread = env.CreateFrame("Frame", nil, hub)
		local inner = env.CreateFrame("Frame", nil, unread)
		unread._seen, inner._seen = "a frame it cannot read the type of", "a child of a frame it cannot read the type of"
		unread.GetObjectType = answer == "secret" and function() return env.Secret("Frame") end or function() error("type unreadable") end
		ShowAgain(env, K, hub, secretAuras, what)
		Untouched({ unread }, { [unread] = 0 }, { IsProtected = true, IsShown = true, GetRegions = true, GetChildren = true }, what)
		Untouched({ inner }, { [inner] = 0 }, WALK, what)
		R.Clean(env, K)
	end
	-- A shown texture whose type raises is skipped, and the walk still lays out its readable sibling again.
	do
		local env, K, hub = Hunter()
		local what = "a hunter's crest shown again" .. auras .. " with a texture whose type raises"
		local unread, sibling = hub:CreateTexture(nil, "ARTWORK"), hub:CreateTexture(nil, "ARTWORK")
		for _, texture in ipairs({ unread, sibling }) do
			texture:SetSize(8, 8)
			texture:SetPoint("CENTER", hub, "CENTER", 0, 0)
		end
		unread.GetObjectType = function() error("type unreadable") end
		assert(not sibling:IsRectValid(), what .. ": the sibling is anchored while the crest is hidden")
		ShowAgain(env, K, hub, secretAuras, what)
		assert(sibling:IsRectValid(), what .. ": the readable sibling is not laid out again")
		R.Clean(env, K)
	end
end
print("crest first show ok")
