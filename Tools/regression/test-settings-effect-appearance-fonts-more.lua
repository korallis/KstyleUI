-- test-settings-effect-appearance-fonts-more.lua: the Unit name, Prose and World text font rows (Appearance) change what they draw, live, the same as a fresh load, and back on Default, under both HUD styles: Unit on a column player frame (Frames) and the sample unit name in the settings window's live preview (Medallions), Prose on the experience bar's text (Frames, and Medallions with Instrument experience text off), World on the font the game draws world numbers in once Combat text's KstyleUI font for world numbers is on.
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
Effect.GameAnchors = true
Effect.Unseen = true

local MODULE = "Appearance"
local FACE = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Inter-SemiBold.ttf"

-- Every role row here tries Inter, a face no style draws these roles in by default.
local function Pick(row, current, key)
	if key:find("^roleFont") then return { FACE } end
	return Effect.Values(row, current)
end

local function Quiet(e)
	e.SetCallLog(false)
end

local function UnitFramesBoot(saved)
	local U = dofile("Tools/regression/unitframes_env.lua")
	local env, K = U.New({ saved = saved, setup = Quiet })
	env.RunTimers()
	return env, K
end

local function DataBarsBoot(saved)
	local D = dofile("Tools/regression/databars_env.lua")
	local env, K = D.New({ saved = saved, setup = Quiet })
	env.RunTimers()
	return env, K
end

local function OptionsBoot(saved)
	local O = dofile("Tools/regression/options_env.lua")
	local env, K = O.New({ saved = saved, setup = Quiet })
	K.Options.Open("UnitFrames")
	env.RunTimers()
	return env, K
end

local function CombatTextBoot(saved)
	local CT = dofile("Tools/regression/combattext_env.lua")
	local env, K = CT.New({ saved = saved, setup = Quiet })
	if not K.Modules.IsRunning("CombatText") then CT.Enable(env, K) end
	env.RunTimers()
	return env, K
end

local function DamageFont(env)
	return { "DAMAGE_TEXT_FONT=" .. tostring(rawget(env, "DAMAGE_TEXT_FONT")) }
end

-- ShownFont(pattern) -> read(env) -> the font of the shown text matching pattern, case ignored.
local function ShownFont(pattern)
	return function(env)
		for _, frame in ipairs(env._frames) do
			for _, region in ipairs(frame._regions) do
				if frame:IsVisible() and region._shown and region._type == "FontString" and tostring(region:GetText()):upper():find(pattern) then
					return (region:GetFont())
				end
			end
		end
	end
end

local results = {}

-- Frames: Text size is the sibling that redraws each piece, and the World font reaches the game through Type set.
results[#results + 1] = Effect.Judge({
	module = MODULE, label = "Unit name font under frames, a column player frame",
	profile = { HudStyle = { style = "frames" }, UnitFrames = { enabled = true, player = { style = "column" } } },
	control = "fontScale", keys = { "roleFontUnit" }, values = Pick, boot = UnitFramesBoot,
})
-- Data Bars lays its bars out once at enable and again on any theme change, in different places (the part report
-- lists it); the show runs one theme refresh so a fresh load and a live write compare on the text alone.
results[#results + 1] = Effect.Judge({
	module = MODULE, label = "Prose font under frames, the experience bar",
	profile = { HudStyle = { style = "frames" } }, control = "fontScale", keys = { "roleFontProse" }, values = Pick,
	boot = DataBarsBoot,
	show = function(env, K)
		K.Callbacks.Fire("ThemeChanged")
		env.RunTimers()
	end,
})
results[#results + 1] = Effect.Judge({
	module = MODULE, label = "World text font under frames, the game's world numbers",
	profile = { HudStyle = { style = "frames" }, CombatText = { worldFont = true } }, control = "typeSet",
	keys = { "roleFontWorld" }, values = Pick, boot = CombatTextBoot, observe = DamageFont,
})
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, { "roleFontUnit", "roleFontProse", "roleFontWorld" }))

-- Medallions has no sibling row for these pieces, so each row is checked on its own text: live, the same after a fresh
-- load, and back on Default. No unit frame takes the column form there, so the Unit role draws only the sample unit
-- name in the settings window's live preview ("Frost Howler", KstyleUI_Options/Preview.lua); the style pins the World
-- face; and the experience text draws in Prose only with Instrument experience text off. Any Appearance write also leaves the settings preview's panel grown and Data Bars'
-- side bars faded where a fresh load does not (the part report lists both), which is why the oracle cannot judge here.
local MEDALLIONS = {
	{ "roleFontUnit", "the settings window's live preview", {}, OptionsBoot, ShownFont("^FROST HOWLER$") },
	{ "roleFontProse", "the experience bar", { DataBars = { xp = { instrumentText = false } } }, DataBarsBoot, ShownFont("RESTED") },
	{ "roleFontWorld", "the game's world numbers", { CombatText = { worldFont = true } }, CombatTextBoot, function(env) return rawget(env, "DAMAGE_TEXT_FONT") end },
}
for _, check in ipairs(MEDALLIONS) do
	local key, where, profile, boot, read = check[1], check[2], check[3], check[4], check[5]
	local label = key .. " under medallions, " .. where
	profile.HudStyle = { style = "medallions" }
	local env, K = boot(Effect.FreshSaved(profile))
	local before = read(env)
	assert(before and before ~= FACE, label .. ": the piece shows in its style's face, read " .. tostring(before))
	K.Options.Write(MODULE, key, FACE)
	env.RunTimers()
	assert(read(env) == FACE, label .. ": the row redraws it live, read " .. tostring(read(env)))
	assert(read(boot(Effect.Saved(env, K))) == FACE, label .. ": a fresh load with the row saved draws the same")
	K.Options.Write(MODULE, key, "")
	env.RunTimers()
	assert(read(env) == before, label .. ": Default gives it back its face, read " .. tostring(read(env)))
	print(key .. " | " .. label .. " | acts")
end

print("appearance role fonts (unit, prose, world) settings effect ok")
