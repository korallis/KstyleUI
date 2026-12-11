-- test-actionbars-stop-own-frames.lua: DC-20261211-6, turning Action Bars off places, sizes and restyles none of its
-- frames in the cases test-modules-stop-own-frames.lua's default setup does not reach. Under Birg the crest stands
-- apart, pixel-snapped: the stop leaves the hub seated where it was and the crest at its size, and the start seats
-- them again. From page 2 the stop gives bar 1 its own page back without filling its buttons with that page's actions,
-- so a proc on page 1 builds no glow while the module is off, and it ends the proc playing on page 2 and releases its
-- effect; the start refills the buttons from the page the bar is on and plays the proc again. Under Frames the stop hides
-- a glowing proc without playing it out. A layout a gamepad switch queued in combat behind the stop places nothing
-- once the module is off.
local M = dofile("Tools/regression/module_off_lib.lua")
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Seat(frame)
	local point, relative, relativePoint, x, y = frame:GetPoint(1)
	return string.format("%s %s %s %.4f %.4f, %.4f x %.4f at %.4f", tostring(point), tostring(relative), tostring(relativePoint),
		x or 0, y or 0, frame:GetWidth(), frame:GetHeight(), frame:GetScale())
end

do
	local env, K, reskins = M.Boot()
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = "Birg", "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply takes Birg under Medallions")
	env.RunTimers()
	assert(K.Layout.Setting("preset") == "Birg", "Birg is the layout")
	local Slab = env._addons.KstyleUI_ActionBars.Slab
	local hub, crest = Slab.hub, Slab.crest
	assert(Slab.Crisp() and hub:GetParent() == crest, "under Birg the hub stands apart in the crest, pixel-snapped")
	local seated, sized = Seat(hub), Seat(crest)
	M.Stop(env, K, "ActionBars", reskins, "under Birg")
	M.Cycle(env, K, "ActionBars", true)
	assert(Slab.Crisp() and hub:GetParent() == crest, "started again, the hub stands apart in the crest")
	assert(Seat(hub) == seated, "started again, the hub sits where it did: " .. Seat(hub) .. ", not " .. seated)
	assert(Seat(crest) == sized, "started again, the crest keeps its size: " .. Seat(crest) .. ", not " .. sized)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	M.Stop(env, K, "ActionBars", reskins, "under Birg in Frames")
	M.Cycle(env, K, "ActionBars", true)
	M.Settled(env, K, "Action Bars off and on under Birg")
end

do
	local env, K, ns = AB.New({ class = "SHAMAN" })
	env._game.page = 2
	env._game.slots[2] = { type = "spell", id = 123, texture = 135036 }
	env._game.procs[123] = true
	AB.Enable(env, K)
	env.FireEvent("PLAYER_ENTERING_WORLD")
	env.RunTimers()
	AB.Slot(env, 13, { texture = 1, type = "spell", id = 100 })
	env._game.procs[100] = true
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 100)
	local bar = ns.bars.bar1
	local header, button, second = bar.header, bar.buttons[1], bar.buttons[2]
	assert(header:GetAttribute("actionpage") == 2 and button.slot == 13, "bar 1 pages to page 2")
	assert(button.medProc:IsVisible() and button.medProc.anim:IsPlaying() and K.Effects.Holder(button), "page 2's proc plays and holds its effect")
	assert(not second.lumenGlow.texture, "on page 2 the proc on page 1 shows no glow")
	M.Forget(env)
	M.Stop(env, K, "ActionBars", {}, "from page 2")
	assert(header:GetAttribute("actionpage") == 1, "the stop gives bar 1 its own page back")
	assert(not second.lumenGlow.texture, "the stop builds no glow for the proc on bar 1's own page")
	assert(not button.medProc.anim:IsPlaying() and K.Effects.Holder(button) == nil, "the stop ends page 2's proc and releases its effect")
	M.Cycle(env, K, "ActionBars", true)
	assert(header:GetAttribute("actionpage") == 2 and button.slot == 13, "started again, bar 1 pages to page 2")
	assert(button.medProc:IsVisible() and button.medProc.anim:IsPlaying() and K.Effects.Holder(button), "started again, page 2's proc plays")
	header:SetAttribute("actionpage", 1)
	assert(second.slot == 2 and second.proc == true, "while Action Bars runs, bar 1's own page shows its proc")
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	local glow = button.lumenGlow
	assert(button.slot == 13 and button.opts.procTransitions and glow:IsVisible() and glow.procShown, "under Frames page 2's proc glows with transitions on")
	M.Forget(env)
	M.Stop(env, K, "ActionBars", {}, "under Frames with a proc glowing")
	assert(not glow:IsShown() and not glow.leave:IsPlaying() and not glow.breath:IsPlaying(), "the stop hides the glow without playing it out")
	M.Settled(env, K, "Action Bars off and on from page 2")
end

do
	local env, K, ns = AB.New({ class = "WARRIOR" })
	AB.Enable(env, K)
	env.SetCombat(true)
	assert(K.Modules.Disable("ActionBars") and K.Modules.IsRunning("ActionBars"), "in combat the stop waits")
	env._game.style = 1
	env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0)
	assert(ns.gamepad and K.Combat.Pending() >= 2, "the gamepad switch queues a layout behind the stop")
	M.Forget(env)
	M.Watch(env, function()
		env.SetCombat(false)
		env.RunTimers()
	end)
	assert(not K.Modules.IsRunning("ActionBars"), "out of combat the stop runs")
	local placed, by = M.Writes(M.Tree(M.Roots(env, K, "ActionBars", {})), M.GEOMETRY)
	assert(placed == 0, "a layout queued behind the stop places none of the bars: " .. by)
	M.Forget(env)
	M.Settled(env, K, "Action Bars stopped in combat with a gamepad switch queued")
end

print("ok: turning Action Bars off places and restyles none of its frames under Birg, from another page and behind a queued layout")
