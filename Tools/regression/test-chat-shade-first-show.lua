-- test-chat-shade-first-show.lua: AGENTS.md's Draw on first show for the bare chat's shade. The three soft falloffs behind the text show with no invalid rect when the chat starts bare (as Birg sets it), when the framing turns bare from the card, after a resize while bare, after a resize while framed and bare again, and when the layout shows a chat that turned bare or was resized while it hid the chat. The shade follows each resize.
local C = dofile("Tools/regression/chat_env.lua")

-- The owner's in-game reading of 2026-11-27: a texture anchored while it or a parent was hidden read IsRectValid false
-- and was not drawn when it showed. stubs/wow.lua models it.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	return into
end

local function Falloffs(holder)
	local out = {}
	for _, region in ipairs({ holder:GetRegions() }) do
		if tostring(region:GetTexture()):find("Glow", 1, true) then out[#out + 1] = region end
	end
	return out
end

local function Shaded(holder)
	local shown = 0
	for _, falloff in ipairs(Falloffs(holder)) do
		if falloff:IsVisible() then shown = shown + 1 end
	end
	return shown
end

local function Reach(holder)
	return (Falloffs(holder)[1]:GetWidth())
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
	local reach = Reach(holder)
	holder:SetSize(w * 1.5, h * 1.5)
	env.RunTimers()
	Drawn(env, K, holder, "resized while bare")
	assert(Reach(holder) > reach * 1.4, "the shade follows the resize")
	K.Options.Write("Chat", "framing", "card")
	env.RunTimers()
	holder:SetSize(w, h)
	env.RunTimers()
	assert(Shaded(holder) == 0, "the card keeps the shade hidden through a resize")
	K.Options.Write("Chat", "framing", "bare")
	env.RunTimers()
	Drawn(env, K, holder, "resized while framed and bare again")
	assert(math.abs(Reach(holder) - reach) < 0.01, "the shade fits the size the card was resized to")
end

do
	local env, K, ns = C.New()
	C.Enable(env, K)
	local holder = ns.Panel.Holder()
	assert(K.Layout.Set("chat.main", "shown", "never"))
	env.RunTimers()
	assert(not holder:IsVisible(), "Shown Never hides the chat")
	K.Options.Write("Chat", "framing", "bare")
	env.RunTimers()
	assert(K.Layout.Set("chat.main", "shown", "always"))
	env.RunTimers()
	Drawn(env, K, holder, "turned bare while hidden by the layout, then shown")
	local reach = Reach(holder)
	assert(K.Layout.Set("chat.main", "shown", "never"))
	env.RunTimers()
	local w, h = holder:GetSize()
	assert(K.Layout.Set("chat.main", "width", w * 1.5) and K.Layout.Set("chat.main", "height", h * 1.5))
	env.RunTimers()
	assert(K.Layout.Set("chat.main", "shown", "always"))
	env.RunTimers()
	Drawn(env, K, holder, "resized while bare and hidden by the layout, then shown")
	assert(Reach(holder) > reach * 1.4, "the shade fits the size it took while hidden")
end
print("ok chat shade first show: the bare chat's falloffs draw when it starts bare, turns bare, after a resize either way, and when the layout shows a chat it hid")
