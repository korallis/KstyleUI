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

-- A cast bar too narrow for an icon the bar's height: the player's Frames Column cast bar, set to 20 x 40 in Edit Mode.
-- Size 0 (the bar's height) draws the largest icon that fits beside the spell name there instead, as does any size past
-- it, the way the bar's height caps a larger one, so every icon row shows and acts, Spell icon included, from Spell icon
-- off too. Spell icon size is tried at 8, since the cap holds 64 to the same icon as 0. At 11 wide only a 3-unit icon,
-- whose spell texture keeps one unit inside its border, fits beside its 7-unit gap, so 0, 8 and 64 all draw that one
-- size: Spell icon size hides and changes nothing, while
-- Spell icon and Icon on the right still act, and X and Y still show. At 6 wide, the element's narrowest, no size fits,
-- so every icon row hides and none changes the screen.
local function Narrow(width)
	return function(saved)
		saved.layouts = saved.layouts or {}
		saved.layouts.Default = saved.layouts.Default or {}
		saved.layouts.Default["unitframes.castbar.player"] = { width = width, height = 40 }
		return U.EffectBoot(saved)
	end
end
local function NarrowProfile(own)
	local player = { castbar = true, style = "column" }
	for key, value in pairs(own) do player[key] = value end
	return { HudStyle = { style = "frames" }, UnitFrames = { enabled = true, edit = "player", player = player } }
end
local function Icon(env)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == "player" and cb.unit and frame:IsVisible() then
			return cb.iconFrame:IsVisible() and #cb.icon._points > 0 and rawget(cb.iconFrame, "_width") or nil
		end
	end
end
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
local ICON_KEYS = { "player.castbarIcon", "player.castbarIconSize", "player.castbarIconRight", "player.castbarIconX", "player.castbarIconY" }
if KINDS[1] == "player" then
	for _, start in ipairs({ { "Spell icon on", true }, { "Spell icon off", false } }) do
		local label = "player, frames column cast bar 20 x 40, size 0, " .. start[1]
		local env, K = Narrow(20)(Effect.FreshSaved(NarrowProfile({ castbarIcon = start[2], castbarIconSize = 0 })))
		U.EffectCast("player")(env)
		env.RunTimers()
		local shown = RowState(K)
		Expect(label .. ": the Spell icon row", shown({ "castbarIcon" }), "castbarIcon shown")
		if not start[2] then
			Expect(label .. ": an icon draws", Icon(env) ~= nil, false)
			Pick(env, K, "castbarIcon", true)
			label = label .. ", then Spell icon on"
		end
		local side = Icon(env)
		Expect(label .. ": an icon draws, narrower than the bar's 14 and with its 7-unit gap inside the bar's 20", side and side < 14 and side + 7 < 20 and side >= 11, true)
		Expect(label .. ": the icon rows", shown({ "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }),
			"castbarIcon shown, castbarIconSize shown, castbarIconRight shown, castbarIconX shown, castbarIconY shown")
		collectgarbage()
	end
	for _, result in ipairs(Effect.Exact({ boot = Narrow(20), resolved = true, module = "UnitFrames",
		label = "player, frames column cast bar 20 x 40, size 0, Spell icon on", profile = NarrowProfile({ castbarIcon = true, castbarIconSize = 0 }), show = U.EffectCast("player"),
		control = "player.castbarCaps", keys = ICON_KEYS,
		values = function(row, current, key) return key == "player.castbarIconSize" and { 8 } or Effect.Values(row, current) end })) do
		results[#results + 1] = result
	end
	do
		local env, K = Narrow(11)(Effect.FreshSaved(NarrowProfile({ castbarIcon = true, castbarIconSize = 0 })))
		U.EffectCast("player")(env)
		env.RunTimers()
		local label = "player, frames column cast bar 11 x 40, size 0, Spell icon on"
		Expect(label .. ": the 3-unit icon draws", Icon(env), 3)
		Expect(label .. ": the icon rows", RowState(K)({ "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }),
			"castbarIcon shown, castbarIconSize hidden, castbarIconRight shown, castbarIconX shown, castbarIconY shown")
		collectgarbage()
	end
	for _, result in ipairs(Effect.Exact({ boot = Narrow(11), resolved = true, module = "UnitFrames",
		label = "player, frames column cast bar 11 x 40, size 0, Spell icon on", profile = NarrowProfile({ castbarIcon = true, castbarIconSize = 0 }), show = U.EffectCast("player"),
		control = "player.castbarCaps", keys = { "player.castbarIcon", "player.castbarIconSize", "player.castbarIconRight" },
		values = function(row, current, key) return key == "player.castbarIconSize" and { 8, 64 } or Effect.Values(row, current) end })) do
		results[#results + 1] = result
	end
	local result = Effect.Inert({ boot = Narrow(6), resolved = true, module = "UnitFrames",
		label = "player, frames column cast bar 6 x 40, size 0, Spell icon on", profile = NarrowProfile({ castbarIcon = true, castbarIconSize = 0 }),
		show = U.EffectCast("player"), control = "player.castbarCaps", keys = ICON_KEYS })
	result.env, result.K = nil, nil
	results[#results + 1] = result
	collectgarbage()
end
Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " spell icon rows settings effect ok")
