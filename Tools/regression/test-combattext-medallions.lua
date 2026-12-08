-- test-combattext-medallions.lua: under the Medallions HUD style the scrolling numbers take KSTY-110's look (Barlow Semi Condensed Bold at 20 units, crits 1.4 times, damage #ffd23f, crits #fff1a8, heals #62d58d, a 40-unit rise over 0.9 s that fades over its last 0.3 s, at most 6 at once); a value the player picks under Medallions stays, even Frames' default, Frames gets every default back, and saved data from version 51 draws what each player saw before.
local CT = dofile("Tools/regression/combattext_env.lua")

local function near(a, b, tolerance)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < (tolerance or 1e-6)
end

local function hex(h)
	return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end

local function rgb(cfg, prefix, h)
	local r, g, b = hex(h)
	return near(cfg[prefix .. "R"], r) and near(cfg[prefix .. "G"], g) and near(cfg[prefix .. "B"], b)
end

local env, K, ns = CT.New()
CT.Enable(env, K)
K.Options.Write("CombatText", "calmNumbers", false)
env.RunTimers()
local cfg = ns.Module.cfg
assert(cfg.fontPath == K.Tokens.FontPath("BarlowBold"), "numbers are Barlow Semi Condensed Bold: " .. tostring(cfg.fontPath))
assert(cfg.size == 20 and near(cfg.critScale, 1.4), "20 units, crits 28")
assert(cfg.flags == "OUTLINE", "an outline over the world")
assert(near(cfg.duration, 0.9) and cfg.fadeTime == 0.3 and cfg.rise == 40, "a 40-unit rise over 0.9 s, fading over the last 0.3 s")
assert(cfg.maxPerFrame == 6, "at most 6 at once")
assert(cfg.worldFace == K.Tokens.FontPath("BarlowBold"), "the game's own world numbers follow the world role into Barlow Bold: " .. tostring(cfg.worldFace))
assert(rgb(cfg, "damage", "ffd23f") and rgb(cfg, "crit", "fff1a8") and rgb(cfg, "heal", "62d58d"), "damage gold, crits pale gold, heals green")

CT.Hit(env, "player", "WOUND", "", 120, 1)
local number = CT.Shown(ns)[1]
assert(number, "a hit shows a number")
assert((number.text:GetFont()) == K.Tokens.FontPath("BarlowBold"), "the number draws in Barlow Bold")
local r, g, b = CT.LastCall(number.text, "SetTextColor")
local dr, dg, db = hex("ffd23f")
assert(near(r, dr) and near(g, dg) and near(b, db), "damage reads gold")
local fade = CT.Anim(number, "fade")
assert(near(fade.duration, 0.3) and near(fade.delay, 0.6), "it fades over the last 0.3 s of 0.9: " .. tostring(fade.delay) .. " + " .. tostring(fade.duration))
local move = CT.Anim(number, "move")
assert(near(move.duration, 0.9) and move.offsetY > 0 and move.offsetY <= 40 + 1e-6, "it rises at most 40 units over 0.9 s: " .. tostring(move.offsetY))
for i = 1, 8 do
	CT.Hit(env, "player", "WOUND", "", 100 + i, 1)
end
assert(#ns.Module.fieldEmitter.active == 6, "six numbers at most: " .. #ns.Module.fieldEmitter.active)

local plain = ns.Settings.Snapshot({ damageColor = { r = env.Secret(1), g = 0.82, b = 0.25 } })
assert(plain.damageR ~= nil, "a secret saved colour component never reaches a comparison")

K.Options.Write("CombatText", "sizeMedallions", 24)
K.Options.Write("CombatText", "damageColorMedallions", { r = 0.2, g = 0.4, b = 0.6 })
env.RunTimers()
cfg = ns.Module.cfg
assert(cfg.size == 24, "a chosen size stays under Medallions")
assert(near(cfg.damageR, 0.2) and near(cfg.damageG, 0.4) and near(cfg.damageB, 0.6), "a chosen damage colour stays")
assert(near(cfg.critScale, 1.4), "the settings the player left alone keep Medallions' look")
K.Options.Write("CombatText", "sizeMedallions", 18)
K.Options.Write("CombatText", "damageColorMedallions", ns.Settings.defaults.damageColor)
env.RunTimers()
cfg = ns.Module.cfg
assert(cfg.size == 18 and near(cfg.damageR, 1) and near(cfg.damageG, 1) and near(cfg.damageB, 1), "picking Frames' size and damage colour under Medallions keeps them")
K.Options.Write("CombatText", "sizeMedallions", ns.Settings.defaults.sizeMedallions)
K.Options.Write("CombatText", "damageColorMedallions", ns.Settings.defaults.damageColorMedallions)
env.RunTimers()

K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
cfg = ns.Module.cfg
assert(not cfg.fontPath:find("Barlow", 1, true) and cfg.fadeTime == nil and cfg.rise == 48, "Frames gets its own face, fade and rise back")

assert(#env._errors == 0, tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "no addon error")

-- Saved data from version 51, before each style kept its own value: a player who picked a value sees it in both styles, a
-- saved value equal to Frames' default and a value never touched both draw Medallions' look under Medallions, as they did.
-- Store saves a colour sparse, keeping only the channels that differ from Frames' default, so cyan damage saves as
-- { r = 0 } and Frames' crit tint with its blue taken out as { b = 0 }; a profile string exported at version 51 holds
-- the same sparse colours, and its import runs the same migration.
local SIZES = { "size", "critScale", "duration", "maxPerFrame" }
local COLORS = { damageColor = "damage", critTint = "crit" }
local FRAMES = { size = 18, critScale = 1.6, duration = 1.2, maxPerFrame = 4, damageColor = "ffffff", critTint = "e8c14f" }
local MEDALLIONS = { size = 20, critScale = 1.4, duration = 0.9, maxPerFrame = 6, damageColor = "ffd23f", critTint = "fff1a8" }
local PICKED = { size = 24, critScale = 1.2, duration = 2, maxPerFrame = 2, damageColor = "336699", critTint = "4d80b3" }
local SPARSE = { damageColor = { r = 0 }, critTint = { b = 0 } }
local SPARSE_DRAWN = { damageColor = "00ffff", critTint = "e8c100" }

local function With(look, colours)
	local out = {}
	for key, value in pairs(look) do out[key] = value end
	for key, value in pairs(colours) do out[key] = value end
	return out
end

local function Text(values)
	local text = { calmNumbers = false }
	for key, value in pairs(values) do
		if COLORS[key] and type(value) == "string" then
			local red, green, blue = hex(value)
			text[key] = { r = red, g = green, b = blue }
		else
			text[key] = CT.CoreEnv.DeepCopy(value)
		end
	end
	return text
end

local function FromSaved(values)
	local e, k, n = CT.New({ saved = { version = 51, profiles = { Default = { CombatText = Text(values) } } } })
	CT.Enable(e, k)
	e.RunTimers()
	return e, k, n
end

local function FromImport(values)
	local e, k, n = CT.New()
	local profile = CT.CoreEnv.CraftLua({ kind = "KstyleUI profile", version = 51, name = "Version 51", settings = { CombatText = Text(values) } })
	local ok, why = k.Store.Import(profile)
	assert(ok and k.Store.ProfileName() == "Version 51", "a version 51 profile string imports and becomes the profile: " .. tostring(why))
	CT.Enable(e, k)
	return e, k, n
end

local problems = {}
local function Check(label, load, values, medallions, frames)
	local e, k, n = load(values)
	for _, case in ipairs({ { "medallions", medallions }, { "frames", frames } }) do
		k.Options.Write("HudStyle", "style", case[1])
		e.RunTimers()
		local drawn = n.Module.cfg
		for _, key in ipairs(SIZES) do
			if not near(drawn[key], case[2][key]) then
				problems[#problems + 1] = label .. " under " .. case[1] .. ": " .. key .. " draws " .. tostring(drawn[key]) .. ", not " .. case[2][key]
			end
		end
		for key, prefix in pairs(COLORS) do
			if not rgb(drawn, prefix, case[2][key]) then
				problems[#problems + 1] = string.format("%s under %s: %s draws (%.4f, %.4f, %.4f), not #%s", label, case[1], key,
					drawn[prefix .. "R"], drawn[prefix .. "G"], drawn[prefix .. "B"], case[2][key])
			end
		end
	end
	assert(#e._errors == 0 and k.ErrorCount() == 0, tostring(e._errors[1]))
end

Check("a picked value", FromSaved, PICKED, PICKED, PICKED)
Check("a saved value equal to Frames' default", FromSaved, FRAMES, MEDALLIONS, FRAMES)
Check("a value never touched", FromSaved, {}, MEDALLIONS, FRAMES)
Check("a colour saved sparse", FromSaved, SPARSE, With(MEDALLIONS, SPARSE_DRAWN), With(FRAMES, SPARSE_DRAWN))
Check("a colour imported sparse", FromImport, SPARSE, With(MEDALLIONS, SPARSE_DRAWN), With(FRAMES, SPARSE_DRAWN))
assert(#problems == 0, #problems .. " version 51 values draw wrong:\n  " .. table.concat(problems, "\n  "))
print("ok - test-combattext-medallions")
