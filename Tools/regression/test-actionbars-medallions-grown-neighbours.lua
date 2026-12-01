-- test-actionbars-medallions-grown-neighbours.lua: KSTY-297, from a 21:9 player's measurements: with Join bars 1 and 2 in the slab off, or with Beside the slab, a bars 1 and 2 Button size above the default keeps bar 1's buttons and plate clear of the pet bar's, bar 2's and bar 4's at 21:9 and wider, also when the size was raised before Join was turned off, with the automatic interface size leaving the moved pet and stance plates clear of the chat window.
local AB = dofile("Tools/regression/actionbars_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")

-- 2560x1080 and 3440x1440 are 21:9; 5120x1440 is 32:9.
local SCREENS = { { 2560, 1080 }, { 3440, 1440 }, { 5120, 1440 } }
-- 49 and 64 are the sizes the report measured: 49 put bar 1 over the pet bar or bar 4, 64 put bars 1 and 2 over each other.
local SIZES = { 49, 64 }
local MODES = {
	{ label = "Join off", slab = false },
	{ label = "Beside the slab", extra = "beside" },
	{ label = "Join off with Beside the slab", slab = false, extra = "beside" },
}

-- Drawn(bar) -> left, bottom, right, top of the bar's shown buttons in screen pixels.
local function Drawn(bar)
	local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local s = button:GetEffectiveScale()
			l, b = math.min(l, button:GetLeft() * s), math.min(b, button:GetBottom() * s)
			r, t = math.max(r, button:GetRight() * s), math.max(t, button:GetTop() * s)
		end
	end
	assert(l < r, bar.def.key .. " shows buttons")
	return { l, b, r, t }
end

-- Plate(ns, key) -> the screen rect of the plate the bar wears, and true when it is the joined slab bars 1 and 2 share.
-- Plates reach a pad past the buttons, so buttons can stand apart while their plates overlap.
local function Plate(ns, key)
	local Slab = ns.Slab
	local region = Slab.sides and Slab.sides[key]
	local shared = false
	if not (region and region:IsVisible()) and (key == "bar1" or key == "bar2") then region, shared = Slab.frame, true end
	assert(region and region:IsVisible(), key .. " wears a shown plate")
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }, shared
end

-- Gap(a, b) -> how far apart two rects stand: 0 when they touch or overlap, else the larger of the two axis gaps.
local function Gap(a, b)
	return math.max(0, a[1] - b[3], b[1] - a[3], a[2] - b[4], b[2] - a[4])
end

local function SetSize(env, K, size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end

local checked, plates = 0, 0
for _, screen in ipairs(SCREENS) do
	for _, mode in ipairs(MODES) do
		local env, K, ns = AB.New({ width = screen[1], height = screen[2], class = "WARLOCK" })
		env._game.petExists = true
		env._game.pet[1] = { name = "Firebolt", texture = 135809, spellID = 8001 }
		AB.Enable(env, K)
		assert(K.Scale.Aspect() ~= K.Setup.Layouts.ASPECTS[1], screen[1] .. "x" .. screen[2] .. " is wider than 16:9")
		if mode.slab == false then
			K.Options.Write("ActionBars", "slab", false)
			env.RunTimers()
			assert(K.Store.Module("ActionBars").slabApplied == "detached", mode.label .. ": the bars detach")
		end
		if mode.extra then
			K.Options.Write("ActionBars", "extraBarsLayout", mode.extra)
			env.RunTimers()
			assert(K.Store.Module("ActionBars").extraBarsApplied == mode.extra, mode.label .. ": the preset applies")
		end
		local bars = ns.bars
		for _, size in ipairs(SIZES) do
			SetSize(env, K, size)
			local what = string.format("%dx%d, %s, Button size %d", screen[1], screen[2], mode.label, size)
			local unit = K.Scale.Root():GetEffectiveScale()
			local bar1 = Drawn(bars.bar1)
			local neighbours = { pet = Drawn(bars.pet), bar2 = Drawn(bars.bar2) }
			if mode.extra == "beside" then neighbours.bar4 = Drawn(bars.bar4) end
			for key, rect in pairs(neighbours) do
				local gap = Gap(bar1, rect) / unit
				assert(gap > 0, string.format("%s: bar 1 (%.1f..%.1f) is clear of %s (%.1f..%.1f), got a gap of %.2f units", what, bar1[1], bar1[3], key, rect[1], rect[3], gap))
				checked = checked + 1
			end
			if neighbours.bar4 then
				assert(neighbours.bar4[3] <= bar1[1], what .. ": bar 4 stays on bar 1's outer side")
			end
			local plate1, shared = Plate(ns, "bar1")
			for key in pairs(neighbours) do
				if not (key == "bar2" and shared) then
					local rect = Plate(ns, key)
					local gap = Gap(plate1, rect) / unit
					assert(gap > 0, string.format("%s: bar 1's plate (%.1f..%.1f) is clear of %s's plate (%.1f..%.1f), got a gap of %.2f units", what, plate1[1], plate1[3], key, rect[1], rect[3], gap))
					plates = plates + 1
				end
			end
		end
		assert(#env._blocked == 0 and #env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
	end
end

-- A first-run HUD, joined, whose Button size the player raised before turning Join off. Turning Join off changes
-- the automatic interface size before the detach applies at 49, and 52 detaches to a place a rounding error off
-- the detached default; either way Detach must not save a place that holds the bars apart from their default.
-- The larger bar 1 moves the pet and stance bars out toward the chat window, and their plates reach the side pad
-- past the buttons: at 49 the plate stood 1.2 units over the chat window until the size check counted that pad.
-- 3440x1440 is the screen of the report.
do
	local screen = { 3440, 1440 }
	for _, joinedSize in ipairs({ 49, 52 }) do
		local env, K = Suite.New(nil, screen[1], screen[2], nil, function(_, K)
			local choice = K.Setup.NewChoice()
			choice.hudStyle, choice.layout = "medallions", "DPS"
			assert(K.Setup.Apply(choice))
		end)
		env.RunTimers()
		local function Box(key)
			local x, y, w, h = K.Layout.Rect(key)
			return { x, y, x + w, y + h }
		end
		local pad = K.Setup.Layouts.MEDALLIONS_SIDE.pad
		local function PlatesClearChat(when)
			local chat = Box("chat.main")
			for _, key in ipairs({ "actionbars.pet", "actionbars.stance" }) do
				local r = Box(key)
				local plate = { r[1] - pad, r[2] - pad, r[3] + pad, r[4] + pad }
				assert(Gap(plate, chat) > 0, string.format("%s: %s's plate (left %.1f) is clear of the chat window (right %.1f)", when, key, plate[1], chat[3]))
				checked = checked + 1
			end
		end
		SetSize(env, K, joinedSize)
		K.Options.Write("ActionBars", "slab", false)
		env.RunTimers()
		PlatesClearChat(string.format("%dx%d, Button size %d joined, then Join off", screen[1], screen[2], joinedSize))
		SetSize(env, K, 64)
		local what = string.format("%dx%d, Button size %d joined, Join off, then 64", screen[1], screen[2], joinedSize)
		local bar1 = Box("actionbars.bar1")
		for _, key in ipairs({ "actionbars.pet", "actionbars.bar2" }) do
			local rect = Box(key)
			assert(Gap(bar1, rect) > 0, string.format("%s: bar 1 (%.1f..%.1f) is clear of %s (%.1f..%.1f)", what, bar1[1], bar1[3], key, rect[1], rect[3]))
			checked = checked + 1
		end
		PlatesClearChat(what)
		assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. tostring(env._errors[1]))
	end
end
print("ok - test-actionbars-medallions-grown-neighbours (" .. checked .. " pairs, " .. plates .. " plate pairs)")
