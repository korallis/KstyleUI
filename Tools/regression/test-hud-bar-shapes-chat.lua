-- test-hud-bar-shapes-chat.lua: on a 1280x1024 screen under Medallions DPS and Tank, bars 1 and 2 joined in the slab at Button size 64 fit only below the smallest Interface size, and under Auto the HUD takes the largest step at which bar 1 and the slab's plate clear the chat window, below the smallest Interface size, with bar 1's twelve buttons and the slab drawn clear of the chat window, while a chosen Interface size 1 applies its own step.
local Suite = dofile("Tools/regression/suite_env.lua")

local WIDTH, HEIGHT = 1280, 1024

local function Fresh(layout)
	local env, K = Suite.New(nil, WIDTH, HEIGHT, nil, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", layout
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	return env, K
end

-- Layouts.ScaleLimit leaves the consumables bar out of its fit, so this does too.
local function FitsAt(K, size)
	local Layouts = K.Setup.Layouts
	local preset = K.Store.Module("Layout").preset
	local enabled = Layouts.Enabled(preset, K.Store.Profile())
	enabled["consumables.bar"] = false
	return Layouts.Fits(preset, WIDTH, HEIGHT, size, enabled, nil, nil, K.HudStyle.Current())
end

local function Inside(K, frame, x, y, w, h)
	local root = K.Scale.Root()
	local s = frame:GetEffectiveScale() / root:GetEffectiveScale()
	local left, bottom = frame:GetLeft() * s - root:GetLeft(), frame:GetBottom() * s - root:GetBottom()
	local right, top = frame:GetRight() * s - root:GetLeft(), frame:GetTop() * s - root:GetBottom()
	return not (right <= x + 0.5 or x + w <= left + 0.5 or top <= y + 0.5 or y + h <= bottom + 0.5)
end

-- The joined slab at Button size 64 still reaches the DPS and Tank chat window at the smallest Interface size and parts from it
-- only below that size, where the root is wider. The size check's fallback set the pair aside because it overlapped at the
-- smallest size, so bar 1's buttons stood 128 units inside the chat window at 0.6592. A step here is 1080 / (16 * 1024): bar 1's
-- outer button reaches 692.8 units left of the centre, the slab's plate 702.4, and the chat window ends 459.2 units from the left
-- edge, so step 9 (a root 2275 units wide) still overlaps and step 8 (2560) is the largest that clears.
local checked = 0
for _, layout in ipairs({ "DPS", "Tank" }) do
	local env, K = Fresh(layout)
	local floor, want = K.Scale.MIN_USER_SCALE, 8 * 1080 / (16 * HEIGHT)
	K.Options.Write("ActionBars", "bar1.size", 64)
	K.Options.Write("ActionBars", "bar2.size", 64)
	env.RunTimers()
	local label = "Medallions slab, " .. layout .. ", bars 1 and 2 at Button size 64 at 1280x1024"
	assert(not FitsAt(K, floor) and FitsAt(K, floor / 2), label .. ": the layout fits only below the smallest Interface size, which is the case this guards")
	do
		local mode = "Auto"
		assert(math.abs(K.Scale.AppliedUserScale() - want) < 1e-6, label .. ", " .. mode .. ": the HUD must take the largest step at which bar 1 and the slab's plate clear the chat, " .. want .. ", got " .. K.Scale.AppliedUserScale())
		local x, y, w, h = K.Layout.Rect("chat.main")
		local bars = env._addons.KstyleUI_ActionBars
		local shown = 0
		for slot, button in ipairs(bars.bars.bar1.buttons) do
			if button:IsVisible() then
				shown = shown + 1
				assert(not Inside(K, button, x, y, w, h), label .. ", " .. mode .. ": bar 1's button " .. slot .. " must stand clear of the chat window")
			end
		end
		assert(shown == 12, label .. ", " .. mode .. ": bar 1 must show its twelve buttons, showed " .. shown)
		assert(bars.Slab.frame:IsVisible() and not Inside(K, bars.Slab.frame, x, y, w, h), label .. ", " .. mode .. ": the slab must show and stand clear of the chat window")
		checked = checked + 1
	end
	-- A chosen size is the player's: Interface size 1 applies its own step, 15 at 1024 lines, though the slab then meets the chat.
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 1)
	env.RunTimers()
	local chosen = 15 * 1080 / (16 * HEIGHT)
	assert(K.Scale.IsAuto() == false and math.abs(K.Scale.AppliedUserScale() - chosen) < 1e-6, label .. ", Interface size 1: the HUD must take the step nearest 1, " .. chosen .. ", got " .. K.Scale.AppliedUserScale())
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end
print("hud bar shapes chat ok: " .. checked .. " checks keep bar 1 and the slab clear of the chat window at 1280x1024")
