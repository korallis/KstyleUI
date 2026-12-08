-- test-settings-effect-unitframes-cast-icon-rows.lua: on the player cast bar, or on the cast bars of the frame kinds given, with Spell icon on, Icon on the right, Spell icon size and the spell icon's X and Y rows show exactly where the cast bar places the icon by them while the unit casts, in every style each frame offers under both HUD styles, with the cast bar on its frame and, under Medallions, off it: where they show, each moves or sizes the icon; where they hide (the frame's own line, and the Medallions slab, which sizes and places the icon itself), no value written to one changes the screen. A fresh load draws the same, and a write in combat lands once combat ends. test-settings-effect-unitframes-cast-icon-rows-target.lua runs it on the target, and -rows-focus.lua, -rows-pet.lua and -rows-boss.lua on those frames.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

-- Spell name in capitals is the control. The icon is saved at 8 units, below every cast bar's height here, so both of
-- the size slider's ends change it: the size never grows past the bar's height, as the row's help says. Off the frame
-- under Medallions only the player's and target's line places the icon by these rows, so that sweep asks no frame to act.
local KINDS = { ... }
if #KINDS == 0 then KINDS = { "player" } end
local ICON = { castbarIcon = true, castbarIconSize = 8 }
local function Rows(kind)
	return { kind .. ".castbarIconRight", kind .. ".castbarIconSize", kind .. ".castbarIconX", kind .. ".castbarIconY" }
end
local function Medallions(_, context) return context.hud == "medallions" end
local results, problems = U.SweepAll(Effect, {
	{ KINDS, U.CastFamily("spell icon rows", {}, "castbarCaps", ICON, { keys = Rows, exact = true }) },
	{ KINDS, U.CastFamily("spell icon rows off the frame", {}, "castbarCaps", ICON, {
		keys = function(kind, context) return context and Rows(kind) or {} end, exact = true, reload = false, when = Medallions,
		shared = function() return { castbarOnFrame = false } end,
	}) },
})

-- A cast bar too narrow for the icon at its saved size: the player's Frames Column cast bar, set to 20 x 40 in Edit
-- Mode, has no room for an icon the bar's height (size 0) but has room for one of 8 units. A pick of the size slider
-- draws the icon there, so Spell icon and Spell icon size show, from Spell icon off too; Icon on the right, X and Y
-- hide, as nothing they move draws, until a size that fits does. At 6 wide, the element's narrowest, no pick fits, so
-- every icon row hides and none changes the screen.
local function Narrow(width, own)
	return function(saved)
		saved.layouts = saved.layouts or {}
		saved.layouts.Default = saved.layouts.Default or {}
		saved.layouts.Default["unitframes.castbar.player"] = { width = width, height = 40 }
		local mine = saved.profiles.Default.UnitFrames.player
		for key, value in pairs(own) do mine[key] = value end
		return U.EffectBoot(saved)
	end
end
local function Drawn(env)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == "player" and cb.unit and frame:IsVisible() then return cb.iconFrame:IsVisible() and #cb.icon._points > 0 end
	end
	return false
end
local NARROW_PROFILE = { HudStyle = { style = "frames" }, UnitFrames = { enabled = true, edit = "player", player = { castbar = true, style = "column" } } }
local function RowState(K)
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do rows[entry.row.key] = entry end
	return function(names)
		local out = {}
		for _, name in ipairs(names) do out[#out + 1] = name .. " " .. Effect.Shown(K, "UnitFrames", rows["player." .. name]) end
		return table.concat(out, ", ")
	end
end
local function Expect(label, got, want)
	if got ~= want then problems[#problems + 1] = label .. ": " .. tostring(got) .. ", want " .. tostring(want) end
end
local function Pick(env, K, key, value)
	K.Options.Write("UnitFrames", "player." .. key, value)
	env.RunTimers()
	U.EffectCast("player")(env)
	env.RunTimers()
end
if KINDS[1] == "player" then
	for _, start in ipairs({ { "Spell icon on", true }, { "Spell icon off", false } }) do
		local label = "player, frames column cast bar 20 x 40, size 0, " .. start[1]
		local env, K = Narrow(20, { castbarIcon = start[2], castbarIconSize = 0 })(Effect.FreshSaved(NARROW_PROFILE))
		U.EffectCast("player")(env)
		env.RunTimers()
		local shown = RowState(K)
		Expect(label .. ": the icon draws", Drawn(env), false)
		Expect(label .. ": the Spell icon row", shown({ "castbarIcon" }), "castbarIcon shown")
		if not start[2] then
			Pick(env, K, "castbarIcon", true)
			label = label .. ", then Spell icon on"
		end
		Expect(label .. ": the icon rows", shown({ "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }),
			"castbarIconSize shown, castbarIconRight hidden, castbarIconX hidden, castbarIconY hidden")
		Pick(env, K, "castbarIconSize", 8)
		Expect(label .. ", then size 8: the icon draws", Drawn(env), true)
		Expect(label .. ", then size 8: the icon rows", shown({ "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }),
			"castbarIcon shown, castbarIconSize shown, castbarIconRight shown, castbarIconX shown, castbarIconY shown")
		Pick(env, K, "castbarIconSize", 0)
		Expect(label .. ", then size 0 again: the icon draws", Drawn(env), false)
		collectgarbage()
	end
	for _, case in ipairs({ { 20, "castbarIconRight", "castbarIconX", "castbarIconY" }, { 6, "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" } }) do
		local keys = {}
		for i = 2, #case do keys[#keys + 1] = "player." .. case[i] end
		local result = Effect.Inert({ boot = Narrow(case[1], { castbarIcon = true, castbarIconSize = 0 }), resolved = true, module = "UnitFrames",
			label = "player, frames column cast bar " .. case[1] .. " x 40, size 0, Spell icon on", profile = NARROW_PROFILE,
			show = U.EffectCast("player"), control = "player.castbarCaps", keys = keys })
		result.env, result.K = nil, nil
		results[#results + 1] = result
		collectgarbage()
	end
end
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " spell icon rows settings effect ok")
