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
local SIZES = { "size", "critScale", "duration", "maxPerFrame" }
local COLORS = { damageColor = "damage", critTint = "crit" }
local FRAMES = { size = 18, critScale = 1.6, duration = 1.2, maxPerFrame = 4, damageColor = "ffffff", critTint = "e8c14f" }
local MEDALLIONS = { size = 20, critScale = 1.4, duration = 0.9, maxPerFrame = 6, damageColor = "ffd23f", critTint = "fff1a8" }
local PICKED = { size = 24, critScale = 1.2, duration = 2, maxPerFrame = 2, damageColor = "336699", critTint = "4d80b3" }

local function Saved(values)
	local text = { calmNumbers = false }
	for key, value in pairs(values) do
		if COLORS[key] then
			local red, green, blue = hex(value)
			text[key] = { r = red, g = green, b = blue }
		else
			text[key] = value
		end
	end
	return { version = 51, profiles = { Default = { CombatText = text } } }
end

local function Check(label, values, medallions, frames)
	local e, k, n = CT.New({ saved = Saved(values) })
	CT.Enable(e, k)
	e.RunTimers()
	for _, case in ipairs({ { "medallions", medallions }, { "frames", frames } }) do
		k.Options.Write("HudStyle", "style", case[1])
		e.RunTimers()
		local drawn = n.Module.cfg
		for _, key in ipairs(SIZES) do
			assert(near(drawn[key], case[2][key]), label .. " under " .. case[1] .. ": " .. key .. " draws " .. tostring(drawn[key]) .. ", not " .. case[2][key])
		end
		for key, prefix in pairs(COLORS) do
			assert(rgb(drawn, prefix, case[2][key]), label .. " under " .. case[1] .. ": " .. key .. " does not draw #" .. case[2][key])
		end
	end
	assert(#e._errors == 0 and k.ErrorCount() == 0, tostring(e._errors[1]))
end

Check("a picked value", PICKED, PICKED, PICKED)
Check("a saved value equal to Frames' default", FRAMES, MEDALLIONS, FRAMES)
Check("a value never touched", {}, MEDALLIONS, FRAMES)
print("ok - test-combattext-medallions")
