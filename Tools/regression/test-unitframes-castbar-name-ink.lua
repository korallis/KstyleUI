-- test-unitframes-castbar-name-ink.lua: on a 1920 by 1080 screen at Interface size 81.25% the text floor makes the target frame's Medallions cast name taller than its bar, so the name takes the light outlined ink and the tops of its capitals still read where the dark fill ink vanished into the bar's black edge (the target's Shadow Bolt lost them); where the name fits, at the automatic 93.75%, it keeps the dark ink its light fill picks. The bar above the crest is a pixel taller and first spills at 68.75%, or when Layout Mode makes it shorter, and Show full spell name shrinking a long name to fit gives it the dark ink back; this holds also during a cast whose interruptibility is secret, where the bar's colour cannot be read and the name returns to its last fill's ink.
local U = dofile("Tools/regression/unitframes_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local W = U.W

local env, K, ns = U.New({ width = 1920, height = 1080, uiScale = 768 / 1080, size = 0.8125 })
local CastBars, Tokens = ns.CastBars, K.Tokens

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6
end

local function clean(where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": " .. tostring(env._errors[1]))
end

local function size(value)
	K.Options.Write("Appearance", "uiScale", value)
	env.RunTimers()
	W.Tick(env, 0.1)
end

local function spills(cb)
	return select(2, cb.text:GetFont()) > cb.text:GetHeight()
end

local LIGHT, DARK = { Tokens.Color("textEmphasis") }, { Tokens.Color("slabBottom") }

local function inked(cb, want, alpha, flags, where)
	local color = W.LastCall(cb.text, "SetTextColor")
	local got = select(3, cb.text:GetFont())
	assert(color and near(color[1], want[1]) and near(color[2], want[2]) and near(color[3], want[3]) and near(color[4], alpha) and got == flags,
		where .. ": got " .. (color and table.concat({ tostring(color[1]), tostring(color[2]), tostring(color[3]), tostring(color[4]) }, ", ") or "no colour") .. " with flags '" .. tostring(got) .. "'")
end

env._time = 9.6
U.SetUnit(env, "target", { name = "Shadowgale Poacher", level = 12, health = 60, healthMax = 100, reaction = 2, canAttack = true,
	cast = { name = "Shadow Bolt", texture = 136197, start = 8800, finish = 10800, spellID = 686 } })
env.SetTarget(true)
W.Tick(env, 0.1)

for _, case in ipairs({ { "on the frame", 0.8125, "81.25%" }, { "above the crest", 0.6875, "68.75%" } }) do
	local place, small, label = case[1], case[2], case[3]
	size(small)
	local cb = place == "on the frame" and CastBars.Inline("target")[1] or CastBars.Get("target")[1]
	assert(cb.medal and cb.active and cb.frame:IsShown(), place .. ": the target's Medallions cast bar shows the cast")
	assert(U.Shown(env, cb.text) == "SHADOW BOLT", place .. ": the spell name, got " .. U.Shown(env, cb.text))
	assert(spills(cb), place .. ": at " .. label .. " the name's font is taller than its bar, the case this guards")
	inked(cb, LIGHT, 1, "OUTLINE", place .. ", " .. label .. ": the name takes the light outlined ink")
	clean(place .. ", " .. label)

	size(0.9375)
	assert(not spills(cb), place .. ": at 93.75% the name fits its bar")
	inked(cb, DARK, 0.92, "", place .. ", 93.75%: the name keeps the dark ink on the light fill")
	clean(place .. ", 93.75%")

	size(small)
	assert(spills(cb), place .. ": back at " .. label .. " the name is taller than its bar again")
	inked(cb, LIGHT, 1, "OUTLINE", place .. ", back to " .. label .. ": the light outlined ink returns")

	env._units.target.cast = nil
	env.FireEvent("UNIT_SPELLCAST_STOP", "target", "Cast-1", 686)
	env.RunTimers()
	W.Settle(env)
	env._time = 20.4
	env._units.target.cast = { name = "Shadow Bolt", texture = 136197, start = 20000, finish = 22000, spellID = 686 }
	env.FireEvent("UNIT_SPELLCAST_START", "target", "Cast-2", 686)
	W.Tick(env, 0.1)
	assert(cb.active and U.Shown(env, cb.text) == "SHADOW BOLT", place .. ": the next cast shows")
	inked(cb, LIGHT, 1, "OUTLINE", place .. ", next cast at " .. label .. ": the name stays in the light outlined ink")
	clean(place .. ", next cast")

	if place == "above the crest" then
		size(0.9375)
		inked(cb, DARK, 0.92, "", "above the crest, 93.75%, 20 units tall: dark ink")
		assert(K.Layout.Set("unitframes.castbar.target", "height", 16), "Layout Mode sets the target cast bar 16 units tall")
		env.RunTimers()
		assert(spills(cb), "a 16-unit cast bar at 93.75% is shorter than the name")
		inked(cb, LIGHT, 1, "OUTLINE", "a shorter cast bar from Layout Mode gives the name the light outlined ink")
		assert(K.Layout.Set("unitframes.castbar.target", "height", 20), "and back to 20 units")
		env.RunTimers()
		assert(not spills(cb), "the 20-unit bar fits the name again")
		inked(cb, DARK, 0.92, "", "back at 20 units the name takes the dark ink again")
		clean("Layout Mode height")

		env._units.target.cast = nil
		env.FireEvent("UNIT_SPELLCAST_STOP", "target", "Cast-2", 686)
		env.RunTimers()
		W.Settle(env)
		env._time = 30.4
		U.SetUnit(env, "target", { name = "Shadowgale Poacher", level = 12, health = 60, healthMax = 100, reaction = 2, canAttack = true, secretCast = true,
			cast = { name = "Shadow Bolt", texture = 136197, start = 30000, finish = 32000, notInterruptible = false, spellID = 686 } })
		env.FireEvent("UNIT_SPELLCAST_START", "target", "Cast-3", 686)
		W.Tick(env, 0.1)
		local tint = W.LastCall(cb.bar:GetStatusBarTexture(), "SetVertexColorFromBoolean")
		assert(cb.active and tint and env.issecretvalue(tint[1]), "a cast whose interruptibility is secret colours the bar from a boolean, the case the next resize guards")
		inked(cb, DARK, 0.92, "", "the secret cast keeps the name's dark ink at 20 units")
		assert(K.Layout.Set("unitframes.castbar.target", "height", 16), "Layout Mode sets the bar 16 units tall during the secret cast, the height measured shorter than the name above")
		env.RunTimers()
		inked(cb, LIGHT, 1, "OUTLINE", "a shorter bar during a secret cast gives the name the light outlined ink")
		assert(K.Layout.Set("unitframes.castbar.target", "height", 20), "and back to 20 units during the secret cast")
		env.RunTimers()
		inked(cb, DARK, 0.92, "", "back at 20 units during the secret cast the name regains its dark ink")
		clean("Layout Mode height during a secret cast")
	end

	if place == "on the frame" then
		local running, runningID = "Cast-2", 686
		local function recast(name, spellID, at)
			env._units.target.cast = nil
			env.FireEvent("UNIT_SPELLCAST_STOP", "target", running, runningID)
			env.RunTimers()
			W.Settle(env)
			env._time = at + 0.4
			running, runningID = "Cast-" .. at, spellID
			env._units.target.cast = { name = name, start = at * 1000, finish = at * 1000 + 2500, spellID = spellID }
			env.FireEvent("UNIT_SPELLCAST_START", "target", running, spellID)
			W.Tick(env, 0.1)
		end
		local castSize = K.Options.Read("UnitFrames", "target.fonts.cast.size")
		env._textWidth = function(text, path, fontSize) return Scene.TextWidth(text, fontSize, path) end
		size(0.9375)
		K.Options.Write("UnitFrames", "target.fonts.cast.size", 14)
		K.Options.Write("UnitFrames", "target.castbarFit", true)
		env.RunTimers()
		W.Tick(env, 0.1)
		local full = select(2, cb.text:GetFont())
		assert(spills(cb), "a 14-unit cast font at 93.75% is taller than the bar")
		inked(cb, LIGHT, 1, "OUTLINE", "the taller font takes the light outlined ink")
		recast("Greater Blessing of Salvation", 25895, 40)
		assert(select(2, cb.text:GetFont()) < full and not spills(cb), "Show full spell name shrinks the long name until it fits the bar")
		inked(cb, DARK, 0.92, "", "the shrunk name fits and takes the dark ink again")
		recast("Shadow Bolt", 686, 50)
		assert(select(2, cb.text:GetFont()) == full and spills(cb), "a short name returns to the full font, taller than the bar")
		inked(cb, LIGHT, 1, "OUTLINE", "and to the light outlined ink")
		clean("Show full spell name")
		K.Options.Write("UnitFrames", "target.castbarFit", false)
		K.Options.Write("UnitFrames", "target.fonts.cast.size", castSize)
		env._textWidth = nil
		size(small)

		K.Options.Write("UnitFrames", "castbarOnFrame", false)
		env.RunTimers()
		W.Tick(env, 0.1)
		assert(CastBars.ElementLive("target"), "Cast bars on unit frames off puts the target's cast above the crest")
	end
end

print("unitframes castbar name ink ok")
