-- test-unitframes-line-states.lua: what the thin-line disc shows in each state. At full health the percent and the veil are clear; hurt, the percent in the disc reads the whole number left and the veil dims the portrait; every share from 95% to full that shows a percent shows 99 or less, whether the percent is secret or plain, so the disc never reads 100; dead, ghost and offline show their state word (the veil only for offline) and a word too long for the portrait hides; low health keeps the low ring; a health text of None hides the percent and veil; the name stands at the disc's side of its row and, once it fits, hugs its text after a restyle; the target's badge shows its health in at most four characters (2.1K, 36K, 1.2M), the level with Target health on the badge off, a dead target and a refused probe; the player's badge shows its level; the pet and target of target wear no badge.
local U = dofile("Tools/regression/unitframes_env.lua")

local env, K, ns = U.New({
	setup = function(e)
		e._units.player.level = 60
		e._textWidth = function(text, _, size) return #text * size * 0.55 end
	end,
})
local L = K.L

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function Write(key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

-- Alpha(region) -> the alpha the region was given last, secret revealed.
local function Alpha(region)
	local value = region._alpha
	if env.issecretvalue(value) then value = env.Reveal(value) end
	return value
end

local function View(kind)
	return ns.Frames.Get(kind).views[1]
end

local function Health(token, health)
	env._units[token].health = health
	env.FireEvent("UNIT_HEALTH", token)
end

U.SetUnit(env, "target", { name = "Kodo", level = 32, health = 36500, healthMax = 36500, reaction = 2, canAttack = true })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 900, healthMax = 900, reaction = 5 })
U.SetUnit(env, "targettarget", { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" })
env.SetTarget(true)
Write("lineFrames", true)
noErrors("login with Thin-line frames on")

local target = View("target")
assert(target.form == "line" and target.lineVeil and target.lineReadout, "the target draws the line form, with its veil and readout")
local readout, veil, badge = target.lineReadout, target.lineVeil, target.medallion.levelText

-- Full health: nothing in the disc.
Health("target", 36500)
assert(Alpha(readout) == 0 and Alpha(veil) == 0, "at full health the percent and the veil are clear")

-- Hurt: the whole percent, the veil at 0.62.
Health("target", 36500 * 0.87)
assert(U.Shown(env, readout) == "87", "at 87% the disc reads 87, got " .. U.Shown(env, readout))
assert(Alpha(readout) == 1 and math.abs(Alpha(veil) - 0.62) < 1e-9, "hurt, the percent shows and the veil dims the portrait")
assert((readout:GetFont()) == K.Tokens.Font("number"), "the percent reads in the number face")
noErrors("hurt")

-- Never 100: sweep the last five percent, with the percent secret (as in combat) and plain.
local real = env.UnitHealthPercent
for _, plain in ipairs({ false, true }) do
	if plain then
		env.UnitHealthPercent = function(...)
			local value = real(...)
			if env.issecretvalue(value) then return env.Reveal(value) end
			return value
		end
	end
	for step = 0, 100 do
		local share = 0.95 + step * 0.0005
		Health("target", 36500 * share)
		local text = U.Shown(env, readout)
		if Alpha(readout) > 0 then
			assert(tonumber(text) and tonumber(text) <= 99, (plain and "plain" or "secret") .. " percent at " .. share .. " reads " .. text .. "; a shown percent is 99 or less")
		end
	end
	Health("target", 36500 * 0.9905)
	assert(Alpha(readout) == 0, (plain and "plain" or "secret") .. ": at 99.05% the percent is hidden")
	Health("target", 36500 * 0.986)
	assert(Alpha(readout) == 1 and U.Shown(env, readout) == "99", (plain and "plain" or "secret") .. ": at 98.6% the disc reads 99, got " .. U.Shown(env, readout))
end
env.UnitHealthPercent = real
noErrors("never 100")

-- Dead, ghost, offline.
Health("target", 0)
env._units.target.dead = true
env.FireEvent("UNIT_HEALTH", "target")
assert(U.Shown(env, readout) == L["Dead"] and Alpha(readout) == 1 and Alpha(veil) == 0, "a dead target shows Dead with no veil")
assert((readout:GetFont()) == K.Widgets.LabelFace(), "the state word reads in the label face")
assert(U.Shown(env, badge) == "32", "a dead target's badge shows its level, got " .. U.Shown(env, badge))
env._units.target.dead, env._units.target.ghost = nil, true
env.FireEvent("UNIT_HEALTH", "target")
assert(U.Shown(env, readout) == L["Ghost"] and Alpha(readout) == 1 and Alpha(veil) == 0, "a ghost shows Ghost with no veil")
env._units.target.ghost, env._units.target.offline = nil, true
env.FireEvent("UNIT_HEALTH", "target")
assert(U.Shown(env, readout) == L["Offline"] and Alpha(readout) == 1 and math.abs(Alpha(veil) - 0.62) < 1e-9, "offline shows Offline under the veil")
env._units.target.offline = nil
Health("target", 36500 * 0.5)
assert(U.Shown(env, readout) == "50" and (readout:GetFont()) == K.Tokens.Font("number"), "back to health, the percent returns in the number face")
noErrors("states")

-- A word too long for the portrait hides; the portrait and the grey ring speak.
do
	local kept = rawget(L, "Dead")
	rawset(L, "Dead", "Gone for good and never coming back again")
	env._units.target.dead = true
	Health("target", 0)
	assert(Alpha(readout) == 0, "a state word too long for the portrait hides")
	rawset(L, "Dead", kept)
	env._units.target.dead = nil
	Health("target", 36500 * 0.5)
end

-- Low health keeps the medallion's low ring.
Health("target", 36500 * 0.2)
assert(U.Shown(env, readout) == "20" and target.medallion.lowFrame:IsShown(), "at 20% the disc reads 20 and the low ring shows")

-- Health text None hides the percent and veil.
Write("target.healthText", "none")
Health("target", 36500 * 0.4)
assert(Alpha(readout) == 0 and Alpha(veil) == 0, "health text None hides the percent and the veil")
Write("target.healthText", "both")
Health("target", 36500 * 0.4)
assert(Alpha(readout) == 1 and U.Shown(env, readout) == "40", "health text back on shows the percent")

-- The name stands at the disc's side of its row, hugging its text once it fits, through a restyle too.
do
	local g = target.geometry
	local point, _, _, x = target.name:GetPoint(1)
	assert(point == "RIGHT" and target.name:GetJustifyH() == "RIGHT" and math.abs(x - K.Widgets.Snap(target.parent, g.name.x + g.name.w)) < 1e-6, "the mirrored target's name ends at the disc's side of its row")
	assert(target.name:GetWidth() == 0, "a name that fits is not stretched across the lane, so its backing hugs it")
	local mine = View("player")
	point, _, _, x = mine.name:GetPoint(1)
	assert(point == "LEFT" and mine.name:GetJustifyH() == "LEFT" and math.abs(x - K.Widgets.Snap(mine.parent, mine.geometry.name.x)) < 1e-6, "the player's name starts at the disc's side of its row")
end

-- The target's badge: its health in four characters.
for _, case in ipairs({ { 2150, "2.1K" }, { 36500, "36K" }, { 999, "999" }, { 9999, "9.9K" }, { 999999, "999K" }, { 1250000, "1.2M" }, { 99999999, "99M" }, { 2.5e9, "2.5B" } }) do
	env._units.target.healthMax = math.max(case[1], 1)
	Health("target", case[1])
	local text = U.Shown(env, badge)
	assert(text == case[2], "the badge writes " .. case[1] .. " as " .. case[2] .. ", got " .. text)
	assert(#text <= 4, "the badge holds four characters at most, got " .. text)
end
assert(select(1, badge:GetTextColor()) == select(1, K.Tokens.Color("gilt")), "the badge reads in gilt")
env._units.target.healthMax = 36500
Health("target", 36500)

-- Target health on the badge off: the level. The key has no settings row yet, so its change is fired by hand.
local module = ns.Settings.Module()
module.lineTargetHealth = false
K.Callbacks.Fire("SettingChanged", "UnitFrames", "lineTargetHealth", false)
env.RunTimers()
Health("target", 2150)
assert(U.Shown(env, badge) == "32", "with Target health on the badge off the badge shows the level, got " .. U.Shown(env, badge))
module.lineTargetHealth = nil
K.Callbacks.Fire("SettingChanged", "UnitFrames", "lineTargetHealth", true)
env.RunTimers()
Health("target", 2150)
assert(U.Shown(env, badge) == "2.1K", "on again, the badge shows the health")

-- A refused probe shows the level.
do
	local abbreviate = env.AbbreviateNumbers
	env.AbbreviateNumbers = function(value) return env.issecretvalue(value) and env.Secret("x") or "x" end
	ns.Format.ResetBadge()
	Health("target", 2150)
	assert(U.Shown(env, badge) == "32", "when AbbreviateNumbers refuses the badge's breakpoints the badge shows the level, got " .. U.Shown(env, badge))
	env.AbbreviateNumbers = abbreviate
	ns.Format.ResetBadge()
	Health("target", 2150)
	assert(U.Shown(env, badge) == "2.1K", "a working probe shows the health again")
end
noErrors("badge")

-- The player's badge shows its level; the pet and target of target wear none.
local player = View("player")
assert(player.form == "line" and player.medallion.plaque:IsShown() and U.Shown(env, player.medallion.levelText) == "60", "the player's badge shows its level")
for _, kind in ipairs({ "pet", "targettarget" }) do
	local view = View(kind)
	assert(view.form == "line" and view.medallion and not view.medallion.plaque:IsShown(), kind .. " wears no badge")
end
Health("pet", 450)
assert(U.Shown(env, View("pet").lineReadout) == "50", "the pet's disc reads its percent")
noErrors("player and small frames")

print("ok unitframes line states: percent, veil, state words, low ring, badge")
