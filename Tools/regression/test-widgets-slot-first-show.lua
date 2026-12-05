-- test-widgets-slot-first-show.lua: AGENTS.md's Draw on first show for the shared action slot's state layers, through Action Bars under Medallions and Frames. The hover, press, held and proc layers are built and placed while hidden, so on an action button's first hover, press, held press and proc after login, on the next ones, after its bar is switched off and on, after a restyle while they are hidden, with the soft glow and smooth hover settings off, with motion off and in combat, every shown texture of the button draws, with no protected call: none is left with an invalid rect. Under Medallions that includes the socket's hover highlight on the hover layer.
local AB = dofile("Tools/regression/actionbars_env.lua")
local W = AB.W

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

local function Drawn(env, K, b, what)
	local undrawn = Undrawn(b, {})
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": the button shows " .. #undrawn .. " textures with an invalid rect, not drawn, the first "
		.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay the layer out again when it shows")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. AB.Errors(env))
	assert(#env._blocked == 0, what .. ": no protected call: " .. tostring(env._blocked[1]))
end

local function Hover(env, K, b, what)
	b:GetScript("OnEnter")(b)
	env.RunTimers()
	assert(b.hoverLayer:IsVisible(), what .. ": the hover layer shows")
	Drawn(env, K, b, what)
	b:GetScript("OnLeave")(b)
	env.RunTimers()
	W.Settle(env)
	assert(not b.hoverLayer:IsShown(), what .. ": the hover layer hides again")
end

local function Press(env, K, b, what, layer)
	AB.Click(env, b, "LeftButton", true)
	env.RunTimers()
	assert(b[layer]:IsVisible(), what .. ": the " .. layer .. " shows")
	Drawn(env, K, b, what)
	AB.Click(env, b, "LeftButton", false)
	env.RunTimers()
	W.Settle(env)
end

local function Proc(env, K, b, spell, what)
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", spell)
	env.RunTimers()
	assert(b.proc, what .. ": the button procs")
	Drawn(env, K, b, what)
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", spell)
	env.RunTimers()
	W.Settle(env)
end

local function Walk(env, K, ns, what)
	local hovered, pressed, procced = AB.Button(ns, "bar1", 1), AB.Button(ns, "bar1", 2), AB.Button(ns, "bar1", 3)
	Hover(env, K, hovered, what .. ", hover")
	Hover(env, K, hovered, what .. ", the next hover")
	if not pressed.slabDressed and K.Motion.Level() ~= "off" then
		Press(env, K, pressed, what .. ", press", "pressLayer")
	end
	if pressed.opts.inputContinuity and not pressed.slabDressed then
		Press(env, K, pressed, what .. ", held press", "heldLayer")
	end
	Proc(env, K, procced, 103, what .. ", proc")
	Proc(env, K, procced, 103, what .. ", the next proc")
end

for _, style in ipairs({ "medallions", "frames" }) do
	local env, K, ns = AB.New({ class = "SHAMAN" })
	AB.Enable(env, K)
	if style == "frames" then K.Options.Write("HudStyle", "style", "frames") end
	env.FireEvent("PLAYER_ENTERING_WORLD")
	env.RunTimers()
	assert(K.HudStyle.Current() == style, "the HUD is in " .. style)
	for n = 1, 3 do AB.Slot(env, n, { texture = 1, type = "spell", id = 100 + n }) end
	env.RunTimers()
	Walk(env, K, ns, style .. ", after login")
	K.Options.Write("ActionBars", "bar1.enabled", false)
	env.RunTimers()
	K.Options.Write("ActionBars", "bar1.enabled", true)
	env.RunTimers()
	Walk(env, K, ns, style .. ", bar 1 off and on")
	K.Options.Write("ActionBars", "bar1.size", 44)
	env.RunTimers()
	Walk(env, K, ns, style .. ", restyled while the layers hide")
	K.Options.Write("ActionBars", "procTransitions", false)
	K.Options.Write("ActionBars", "inputContinuity", false)
	env.RunTimers()
	Walk(env, K, ns, style .. ", soft glow and smooth hover off")
	K.Options.Write("ActionBars", "procTransitions", true)
	K.Options.Write("ActionBars", "inputContinuity", true)
	K.Motion.SetLevel("off")
	env.RunTimers()
	Walk(env, K, ns, style .. ", motion off")
	K.Motion.SetLevel("full")
	env.SetCombat(true)
	env.RunTimers()
	Walk(env, K, ns, style .. ", in combat")
	env.SetCombat(false)
	env.RunTimers()
end

print("widgets slot first show ok")
