-- test-cooldowns-tray-first-show.lua: with Only while cooling on the utility row and a centre gap on the essential row, both holders draw every shown texture each time Layout shows them: built while a Shown rule hides them, empty, with one spell cooling, and after a cooldown starts while they are hidden.
local C = dofile("Tools/regression/cooldowns_env.lua")
local U = C.CATEGORY.Utility

-- AGENTS.md, Draw on first show: in game a texture anchored while hidden read IsRectValid false and was not drawn when
-- it showed; stubs/wow.lua models it. A Layout Shown rule hides a cooldown holder with Hide (Core/Layout/Layout.lua
-- ApplyVisibility), and under Only while cooling every cooldown event places the medals and rails again.
local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Drawn(frame, count)
	count = count or 0
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" then count = count + 1 end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then count = Drawn(child, count) end
	end
	return count
end

local function Sample()
	local sample = C.Sample()
	for id = 204, 211 do sample[id] = { spellID = 1800 + id, category = U } end
	sample[104].flags = nil
	return sample
end

local TRAY = { onlyCooling = true, columns = 8, rows = 1, growth = "left" }
local SPLIT = { centreGap = 200, size = 32, spacing = 0, columns = 4, rows = 1 }

local function New(cooldowns)
	local saved = {
		version = 42,
		profiles = { Default = { Cooldowns = { enabled = true, path = "mirror", utility = cooldowns.utility, essential = cooldowns.essential } } },
		layouts = { Default = { ["cooldowns.utility"] = { shown = "combat" }, ["cooldowns.essential"] = { shown = "combat" } } },
		characters = {},
	}
	local env, K, ns = C.New({ saved = saved, setup = C.Game, cooldowns = Sample() })
	env.RunTimers()
	return env, K, ns
end

local function Check(env, ns, label)
	for _, group in ipairs({ "essential", "utility" }) do
		local row = ns.Mirror.Row(group)
		assert(row.holder:IsVisible(), label .. ": the " .. group .. " holder shows")
		local undrawn = Undrawn(row.holder, {})
		assert(#undrawn == 0, label .. ": " .. #undrawn .. " shown textures of the " .. group .. " row have an invalid rect and are not drawn, the first " .. tostring(undrawn[1] and (undrawn[1]:GetTexture() or undrawn[1]:GetAtlas() or "a colour fill")))
	end
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
end

local env, K, ns = New({ utility = TRAY, essential = SPLIT })
local cdm = env._cdm
local utility, essential = ns.Mirror.Row("utility"), ns.Mirror.Row("essential")
assert(utility.cfg.onlyCooling and essential.cfg.centreGap == 200, "the tray and the split row are on")
assert(not utility.holder:IsShown() and not essential.holder:IsShown(), "out of combat an In combat Shown rule hides both holders")
assert(utility.count == 10 and essential.count == 4, "both rows were built while hidden")

-- Built while hidden, one spell cooling: combat shows both holders and every texture draws.
cdm.cooldown[2004] = { active = true }
cdm.cooldown[1001], cdm.cooldown[1002] = { active = true }, { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
env.SetCombat(true)
Check(env, ns, "built hidden, shown by combat with one tray spell cooling")
assert(Drawn(utility.holder) > 0 and Drawn(essential.holder) > 0, "the shown rows draw textures")

-- Empty: every tray spell ready, the holder hidden and shown again.
cdm.cooldown[2004] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
env.SetCombat(false)
env.SetCombat(true)
Check(env, ns, "the empty tray shown again")

-- Cooldowns starting while Layout hides the holders place medals and rails while hidden; the next show draws them.
env.SetCombat(false)
for _, spell in ipairs({ 2004, 2005, 2006, 2007 }) do cdm.cooldown[spell] = { active = true } end
cdm.cooldown[1001] = nil
cdm.cooldown[1033] = { active = true }
env.FireEvent("SPELL_UPDATE_COOLDOWN")
env.SetCombat(true)
Check(env, ns, "cooldowns started while hidden, then shown")
local shown = 0
for i = 1, utility.count do if utility.icons[i]:GetAlpha() == 1 then shown = shown + 1 end end
assert(shown == 4, "the four cooling spells stand in the tray, got " .. shown)
local rails = 0
for _, rail in ipairs(utility.rails or {}) do if rail[1]:IsVisible() then rails = rails + 1 end end
assert(rails == 1, "the tray's medals stand on one drawn rail, got " .. rails)

-- A spell moving while hidden, with the tray switched off and on again while hidden.
env.SetCombat(false)
cdm.cooldown[2004] = nil
env.FireEvent("SPELL_UPDATE_COOLDOWN")
K.Options.Write("Cooldowns", "utility.onlyCooling", false)
env.RunTimers()
K.Options.Write("Cooldowns", "utility.onlyCooling", true)
env.RunTimers()
env.SetCombat(true)
Check(env, ns, "the tray switched off and on while hidden, then shown")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

print("cooldowns tray first show: both holders draw every texture each time they show")
