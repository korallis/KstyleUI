-- test-chat-shade-first-show.lua: AGENTS.md's Draw on first show for the bare chat's shade. The three soft falloffs behind the text show with no invalid rect when the chat starts bare (as Birg sets it), when the framing turns bare from the card, after a resize while bare, and after a resize while framed and bare again.
local C = dofile("Tools/regression/chat_env.lua")

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	return into
end

local function Shaded(holder)
	local shown = 0
	for _, region in ipairs({ holder:GetRegions() }) do
		if region:IsVisible() and tostring(region:GetTexture()):find("Glow", 1, true) then shown = shown + 1 end
	end
	return shown
end

local function Drawn(env, K, holder, what)
	assert(Shaded(holder) == 3, what .. ": the shade's three falloffs show")
	local undrawn = Undrawn(holder, {})
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown chat textures have an invalid rect and are not drawn, the first "
		.. tostring(undrawn[1] and undrawn[1]:GetTexture()) .. "; show the falloffs before anchoring them")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

do
	local env, K, ns = C.New()
	K.Options.Write("Chat", "framing", "bare")
	C.Enable(env, K)
	Drawn(env, K, ns.Panel.Holder(), "started bare")
end

do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	assert(Shaded(holder) == 0, "the framed card shows no shade")
	K.Options.Write("Chat", "framing", "bare")
	env.RunTimers()
	Drawn(env, K, holder, "bare from the card")
	local w, h = holder:GetSize()
	holder:SetSize(w * 1.5, h * 1.5)
	env.RunTimers()
	Drawn(env, K, holder, "resized while bare")
	K.Options.Write("Chat", "framing", "card")
	env.RunTimers()
	holder:SetSize(w, h)
	env.RunTimers()
	K.Options.Write("Chat", "framing", "bare")
	env.RunTimers()
	Drawn(env, K, holder, "resized while framed and bare again")
end
print("ok chat shade first show: the bare chat's falloffs draw when it starts bare, turns bare, and after a resize either way")
