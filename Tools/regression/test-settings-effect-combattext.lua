-- test-settings-effect-combattext.lua: every Combat text setting changes the numbers a player sees, live, in both HUD styles, including the other style's default value; a fresh load draws the same as the live write.
local CT = dofile("Tools/regression/combattext_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "CombatText"
local CANDIDATES = { "damageColor", "missColor", "critTint", "fieldDistanceMedallions", "combatColor" }
local UNIT_FRAMES = {
	{ "unitframes.player", "player" }, { "unitframes.target", "target" }, { "unitframes.targettarget", "targettarget" },
	{ "unitframes.focus", "focus" }, { "unitframes.focustarget", "focustarget" }, { "unitframes.pet", "pet" },
	{ "unitframes.boss", "boss1" },
}
local GROUP_FRAMES = { { "groupframes.party", "party1" }, { "groupframes.raid", "raid1" } }
local FRAME_UNITS = { "target", "targettarget", "focus", "focustarget", "pet", "boss1", "party1", "raid1", "nameplate1" }

local modules = {}

local function StandIn(env, K, name, holders)
	K.Modules.Register(CT.CoreEnv.Module(name, {
		onEnable = function()
			for _, spec in ipairs(holders) do CT.UnitHolder(env, K, spec[1], name, { spec[2] }, name == "GroupFrames") end
		end,
	}))
	K.Modules.Enable(name)
end

-- Booter(unitFrames, opts) -> Boot(saved) -> env, K: Combat text running beside stand-ins for the unit frames module with
-- the holders in unitFrames (no Unit Frames module when false), the group frames and nameplates modules and one plate,
-- and a client whose combat text API reports the player's power gains. opts may give the screen's width and height, a
-- setup(env) that installs more of the client and a before(env, K) that runs before Combat text starts; asSaved leaves
-- Combat text on or off as the saved data has it.
local function Booter(unitFrames, opts)
	opts = opts or {}
	return function(saved)
		local env, K, ns = CT.New({
			saved = saved, width = opts.width, height = opts.height,
			setup = function(e)
				e.SetCallLog(false)
				e.C_CombatText = {
					GetActiveUnit = function() return "player" end,
					GetCurrentEventInfo = function() return 50, "MANA" end,
				}
				if opts.setup then opts.setup(e) end
			end,
		})
		if unitFrames then StandIn(env, K, "UnitFrames", unitFrames) end
		StandIn(env, K, "GroupFrames", GROUP_FRAMES)
		StandIn(env, K, "Nameplates", {})
		CT.Plate(env, "nameplate1")
		if opts.before then opts.before(env, K) end
		if not (opts.asSaved or K.Modules.IsRunning(MODULE)) then CT.Enable(env, K) end
		env.RunTimers()
		modules[env] = ns
		return env, K
	end
end
local Boot = Booter(UNIT_FRAMES)
local NO_TARGET_FRAME = {}
for _, spec in ipairs(UNIT_FRAMES) do
	if spec[2] ~= "target" then NO_TARGET_FRAME[#NO_TARGET_FRAME + 1] = spec end
end

local ROUNDS = {
	{ { "player", "WOUND", "", 1200, 1 }, { "player", "WOUND", "", 1500, 4 }, { "player", "WOUND", "CRITICAL", 3000, 1 } },
	{ { "player", "HEAL", "", 800, 2 }, { "player", "HEAL", "CRITICAL", 1600, 2 }, { "player", "DODGE", "", 0, 1 } },
	{ { event = "COMBAT_TEXT_UPDATE", "ENERGIZE" }, { event = "PLAYER_REGEN_DISABLED" } },
	{ { "player", "WOUND", "", 101, 1, times = 10 } },
}
for _, unit in ipairs(FRAME_UNITS) do ROUNDS[#ROUNDS + 1] = { { unit, "WOUND", "", 400, 1 } } end

-- Show(env) plays the hits a player takes in rounds: each round starts from an empty screen and is kept before the next,
-- so a per-frame cap never pushes one kind of number off screen before the snapshot sees it. The rounds are your hits,
-- your heals and a dodge, a power gain and entering combat, a burst past any cap, then one hit on every frame.
local function Show(env)
	local ns = modules[env]
	for round, hits in ipairs(ROUNDS) do
		for _, pool in ipairs({ ns.Module.pool, ns.Module.framePool }) do pool:ReleaseAll() end
		env._now = env._now + 10
		env.RunTimers()
		ns.Module.fieldEmitter.lane = 0
		for _, unit in ipairs(FRAME_UNITS) do
			for _, emitter in ipairs(ns.Anchors.Lookup(unit) or {}) do emitter.lane = 0 end
		end
		for _, hit in ipairs(hits) do
			for _ = 1, hit.times or 1 do
				if hit.event then env.FireEvent(hit.event, hit[1]) else CT.Hit(env, unpack(hit)) end
			end
		end
		env.RunTimers()
		Effect.Keep(env, round)
	end
end

local function Observe(env)
	return { "DAMAGE_TEXT_FONT=" .. tostring(env.DAMAGE_TEXT_FONT) }
end

-- OtherStyle(style) -> extra values: a styled setting's default under the other HUD style. A player can pick it, and it
-- must draw as picked, not as this style's default. Frames' defaults are the module's; Medallions' are KSTY-110's look.
local FRAMES = select(3, CT.New({ login = false })).Settings.defaults
local MEDALLIONS = {
	size = 20, critScale = 1.4, duration = 0.9, maxPerFrame = 6,
	damageColor = { r = 0xff / 255, g = 0xd2 / 255, b = 0x3f / 255 },
	critTint = { r = 0xff / 255, g = 0xf1 / 255, b = 0xa8 / 255 },
}
local function OtherStyle(style)
	return function(key)
		local base = key:match("^(.+)Medallions$") or key
		if MEDALLIONS[base] == nil then return {} end
		return { style == "medallions" and FRAMES[base] or MEDALLIONS[base] }
	end
end

local results = {}
for _, style in ipairs({ "medallions", "frames" }) do
	results[#results + 1] = Effect.Judge({
		module = MODULE, label = "Combat text under " .. style, boot = Boot, show = Show, observe = Observe,
		profile = { HudStyle = { style = style }, CombatText = { combat = true, power = true, calmNumbers = false } },
		control = "healColor",
		match = function(key) return key ~= "enabled" end,
		extra = OtherStyle(style),
	})
end

-- Keep combat text clear moves a KstyleUI target frame's own numbers (Display.lua) and, under Medallions, the place the
-- layout keeps for your numbers' field (Core/Setup/Layouts.lua), which Layout > Apply also places Blizzard's frames
-- around. So the Frames row shows exactly where a target frame draws numbers (Codex round 2 #14, round 4 C2): never
-- with Where numbers show > Target frame off, with Unit Frames off, or with Unit Frames on but no target frame. The
-- Medallions row shows wherever Medallions does, and acts in each scene below: on the target frame's numbers, on the
-- numbers in the field (Your numbers on the player frame with no player frame fall back to it), or, with neither, through
-- Apply (next block). The scenes where a row shows are the positive controls: it must act. resolved: the empty field
-- holder is an unnamed frame with nothing shown in it, which the game draws nothing of.
local CLEAR = {
	{ "medallions", "Target frame off", UNIT_FRAMES, { units = { target = false } }, "shown" },
	{ "medallions", "Your numbers on the player frame", UNIT_FRAMES, { playerPlacement = "frame" }, "shown" },
	{ "medallions", "Unit Frames off, Your numbers on the player frame", false, { playerPlacement = "frame" }, "shown" },
	{ "frames", "Target frame off", UNIT_FRAMES, { units = { target = false } }, "hidden" },
	{ "frames", "Unit Frames off", false, {}, "hidden" },
	{ "frames", "Unit Frames on with no target frame", NO_TARGET_FRAME, {}, "hidden" },
	{ "frames", "a KstyleUI target frame", UNIT_FRAMES, {}, "shown" },
}
local STYLED_ROW = { medallions = "clearLanes", frames = "clearLanesFrames" }
local hidden = {}
for _, scene in ipairs(CLEAR) do
	local style, place, unitFrames, text, want = unpack(scene)
	text.combat, text.power, text.calmNumbers = true, true, false
	for _, result in ipairs(Effect.Exact({
		module = MODULE, label = "Combat text under " .. style .. ", " .. place, boot = Booter(unitFrames), show = Show, observe = Observe,
		profile = { HudStyle = { style = style }, CombatText = text },
		control = "healColor", keys = { "clearLanes", "clearLanesFrames" }, resolved = true,
	})) do
		results[#results + 1] = result
		for _, verdict in ipairs(result.rows) do
			local wanted = verdict.key == STYLED_ROW[style] and want or "hidden"
			if verdict.shown ~= wanted then hidden[#hidden + 1] = result.label .. ": " .. verdict.key .. " is " .. verdict.shown .. ", not " .. wanted end
		end
	end
end

-- Under Medallions with Target frame off and Your numbers on the player frame, no numbers draw in the field and none on
-- a target frame, yet the layout still keeps the field's place by Keep combat text clear, and Layout > Apply places
-- Blizzard's tracked buff icons clear of that box (Core/Setup/EditMode.lua). With 20 tracked buffs under the Healer
-- layout at 1920x1080 the clear place leaves the icons a slot, and without it they fit nowhere and keep Blizzard's
-- place, so the row shows and acts there. The Edit Mode fake moves no Blizzard frame: the icons' place is read from the
-- layout Apply writes, which Blizzard applies to them. Positive controls: no numbers draw in the field (it is not live)
-- and your numbers sit on the player frame, so this is that scene; and each value's Apply wrote the icons' viewer.
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local function AppliedBuffIcons(clear)
	local state = { saved = {}, active = 1 }
	local boot = Booter(UNIT_FRAMES, { width = 1920, height = 1080, setup = function(e) EditModeFake.Install(e, state) end })
	local env, K = boot(Effect.FreshSaved({ HudStyle = { style = "medallions" },
		CombatText = { calmNumbers = false, units = { target = false }, playerPlacement = "frame" } }))
	local ns = modules[env]
	local scene = { shown = "missing", fieldLive = K.Layout.Live("combattext.player"), onPlayerFrame = false }
	for _, emitter in ipairs(ns.Anchors.Lookup("player") or {}) do
		scene.onPlayerFrame = scene.onPlayerFrame or emitter.kind == "unit"
	end
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do
		if entry.row.key == "clearLanes" then scene.shown = Effect.Shown(K, MODULE, entry) end
	end
	K.Setup.EditMode.CountTracked(function(group) return ({ buffs = 20, bars = 12 })[group] end)
	K.Options.Write(MODULE, "clearLanes", clear)
	env.RunTimers()
	assert(K.Setup.Apply({ layout = "Healer", modules = { CombatText = true, UnitFrames = true }, hudStyle = "medallions" }), "Layout > Apply Healer")
	env.RunTimers()
	local icons = EditModeFake.Find(EditModeFake.Named(state, "KstyleUI Healer"), EditModeFake.VIEWER, EditModeFake.BUFF_ICON)
	local at = icons and icons.anchorInfo
	scene.icons = at and string.format("%s %.1f %.1f%s", at.point, at.offsetX, at.offsetY, icons.isInDefaultPosition and " (Blizzard's place)" or "")
	scene.errors = #env._errors
	return scene
end

local applied = {}
for _, clear in ipairs({ true, false }) do
	local scene = AppliedBuffIcons(clear)
	applied[clear] = scene
	local label = "Combat text under medallions, Target frame off, Your numbers on the player frame, clearLanes = " .. tostring(clear)
	if scene.shown ~= "shown" then hidden[#hidden + 1] = label .. ": clearLanes is " .. scene.shown .. ", not shown" end
	if scene.fieldLive ~= false or not scene.onPlayerFrame then hidden[#hidden + 1] = label .. ": your numbers are not on the player frame alone" end
	if not scene.icons then hidden[#hidden + 1] = label .. ": Layout > Apply wrote no place for Blizzard's tracked buff icons" end
	if scene.errors > 0 then hidden[#hidden + 1] = label .. ": raised an error" end
end
if applied[true].icons == applied[false].icons then
	hidden[#hidden + 1] = "Combat text under medallions, Target frame off, Your numbers on the player frame: clearLanes is dead: "
		.. "Layout > Apply puts Blizzard's tracked buff icons at " .. tostring(applied[true].icons) .. " either way"
end

-- The Frames row reads the emitters Combat text bound, so with the settings window open on Combat text it follows each
-- of their inputs at the redraw that input brings: Unit Frames switched off and on, Where numbers show > Target frame
-- switched, and the KstyleUI target frame going and coming back (Unit Frames sets its element live or not,
-- KstyleUI_UnitFrames/Frames.lua). Combat text binds its emitters again after a deferred rebuild and the window redraws
-- after a deferred refresh, so the case also opens the window before Combat text starts, whose callbacks then run
-- first. Positive control: the rendered row comes and goes, so the check reads the window's rows after each redraw.
local Options = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")

local function WithOptions(e)
	e.C_AddOns = e.C_AddOns or {}
	local load = e.C_AddOns.LoadAddOn
	e.C_AddOns.LoadAddOn = function(name)
		if name ~= "KstyleUI_Options" then return load and load(name) end
		if not e._addons.KstyleUI_Options then Load(Options.Files(), e) end
		return true
	end
end

local function OpenCombatText(env, K)
	assert(K.Options.Open(MODULE), "the settings window opens on Combat text")
	env.RunTimers()
end

local FOLLOW = {
	{ "Unit Frames switched off", false, function(K) K.Options.Write("UnitFrames", "enabled", false) end },
	{ "Unit Frames switched on", true, function(K) K.Options.Write("UnitFrames", "enabled", true) end },
	{ "Where numbers show > Target frame off", false, function(K) K.Options.Write(MODULE, "units.target", false) end },
	{ "Where numbers show > Target frame on", true, function(K) K.Options.Write(MODULE, "units.target", true) end },
	{ "the KstyleUI target frame goes", false, function(K) K.Layout.SetLive("unitframes.target", false) end },
	{ "the KstyleUI target frame comes back", true, function(K) K.Layout.SetLive("unitframes.target", true) end },
}

for _, windowFirst in ipairs({ false, true }) do
	local order = "Combat text under frames, the window opened " .. (windowFirst and "before" or "after") .. " Combat text starts"
	local boot = Booter(UNIT_FRAMES, { setup = WithOptions, before = windowFirst and OpenCombatText or nil })
	local env, K = boot(Effect.FreshSaved({ HudStyle = { style = "frames" } }))
	if not windowFirst then OpenCombatText(env, K) end
	local window = env._addons.KstyleUI_Options.Window
	local function Rendered()
		for _, item in ipairs(window.State().items or {}) do
			if item.key == "clearLanesFrames" then return true end
		end
		return false
	end
	if window.State().page ~= MODULE or not Rendered() then
		hidden[#hidden + 1] = order .. ": the window does not show Combat text with the Frames row at the start"
	end
	for _, step in ipairs(FOLLOW) do
		step[3](K)
		env.RunTimers()
		if Rendered() ~= step[2] then
			hidden[#hidden + 1] = order .. ", " .. step[1] .. ": the window " .. (step[2] and "lacks" or "still shows") .. " clearLanesFrames"
		end
	end
	if #env._errors > 0 then hidden[#hidden + 1] = order .. ": raised " .. tostring(env._errors[1]) end
end

-- Switching Combat text off or on live leaves the Frames row as a fresh load with that switch saved draws it: the row
-- reads the emitters Combat text binds, and a module that has stopped binds none (round 5). Positive control: with
-- Combat text on, the row shows, as a KstyleUI target frame is there.
local function FramesRow(K)
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do
		if entry.row.key == "clearLanesFrames" then return Effect.Shown(K, MODULE, entry) end
	end
	return "missing"
end

do
	local env, K = Boot(Effect.FreshSaved({ HudStyle = { style = "frames" } }))
	local loadAsSaved = Booter(UNIT_FRAMES, { asSaved = true })
	for _, on in ipairs({ false, true }) do
		local label = "Combat text under frames, switched " .. (on and "on" or "off") .. " live"
		K.Options.Write(MODULE, "enabled", on)
		env.RunTimers()
		local live = FramesRow(K)
		local _, freshK = loadAsSaved(Effect.Saved(env, K))
		local fresh = FramesRow(freshK)
		if K.Modules.IsRunning(MODULE) ~= on or freshK.Modules.IsRunning(MODULE) ~= on then
			hidden[#hidden + 1] = label .. ": the switch did not take, live or after a fresh load"
		end
		if live ~= fresh then
			hidden[#hidden + 1] = label .. ": clearLanesFrames is " .. live .. ", but " .. fresh .. " after a fresh load with that switch"
		end
		if on and live ~= "shown" then hidden[#hidden + 1] = label .. ": clearLanesFrames is " .. live .. " beside a KstyleUI target frame" end
	end
end

Effect.Print(results)
local problems = Effect.Covered(results, CANDIDATES)
for _, text in ipairs(hidden) do problems[#problems + 1] = text end
Effect.Assert(results, problems)
print("combat text settings effect ok")
