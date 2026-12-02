-- test-unitframes-line-secret.lua: the thin-line frames under secret values. With health, power, level, classification, reaction and name secret, the disc's percent goes to SetFormattedText, the percent and veil visibility to SetAlpha and the target's health badge to SetText as secrets the module never reads; the health and power lines take their secrets through their setters; nothing errors; entering and leaving the aura restriction refreshes the disc; no part of the four line frames runs an OnUpdate script.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local env, K, ns = U.New()

local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

local function View(kind)
	return ns.Frames.Get(kind).views[1]
end

local function Secret(region, method, index)
	local call = W.LastCall(region, method)
	return call ~= nil and env.issecretvalue(call[index or 1])
end

local function Count(region, method)
	return #W.Calls(region, method)
end

U.SetUnit(env, "target", { name = "Kodo", level = 32, health = 18250, healthMax = 36500, power = 40, powerMax = 100, powerType = 1, powerToken = "RAGE", reaction = 2, canAttack = true, classification = "elite" })
U.SetUnit(env, "pet", { name = "Wolf", level = 58, health = 450, healthMax = 900, reaction = 5 })
U.SetUnit(env, "targettarget", { name = "Tester", level = 60, health = 3120, healthMax = 3980, reaction = 5, isPlayer = true, class = "HUNTER" })
env.SetTarget(true)
K.Options.Write("UnitFrames", "target.power", true)
K.Options.Write("UnitFrames", "lineFrames", true)
env.RunTimers()
noErrors("Thin-line frames on")

-- Everything secret, as on a boss pull.
env._restricted = true
local target = env._units.target
target.secretName, target.secretReaction = true, true
target.level, target.classification = env.Secret(32), env.Secret("elite")
env.SetTarget(true)
env.FireEvent("UNIT_HEALTH", "target")
env.FireEvent("UNIT_POWER_UPDATE", "target")
env.FireEvent("UNIT_LEVEL", "target")
env.FireEvent("UNIT_NAME_UPDATE", "target")
noErrors("secret target")

local view = View("target")
assert(view.form == "line", "the target draws the line form")
assert(Secret(view.lineReadout, "SetFormattedText", 2), "the percent reaches SetFormattedText as a secret")
assert(Secret(view.lineReadout, "SetAlpha") and Secret(view.lineVeil, "SetAlpha"), "the percent's and the veil's visibility reach SetAlpha as secrets")
assert(Secret(view.medallion.levelText, "SetText"), "the health badge reaches SetText as a secret")
assert(U.Shown(env, view.lineReadout) == "50" and U.Shown(env, view.medallion.levelText) == "18K", "the secrets carry the true percent and health")
assert(Secret(view.health, "SetValue") and Secret(view.health, "SetMinMaxValues", 2), "the health line takes its secret value and range through its setters")
assert(Secret(view.power, "SetValue"), "the power line takes its secret value through its setter")
assert(Secret(view.name, "SetText"), "a secret name reaches SetText unread")

-- A secret level on the level badge.
target.secretName = nil
ns.Settings.Module().lineTargetHealth = false
K.Callbacks.Fire("SettingChanged", "UnitFrames", "lineTargetHealth", false)
env.RunTimers()
env.FireEvent("UNIT_LEVEL", "target")
assert(Secret(view.medallion.levelText, "SetText"), "a secret level reaches the badge unread")
ns.Settings.Module().lineTargetHealth = nil
K.Callbacks.Fire("SettingChanged", "UnitFrames", "lineTargetHealth", true)
env.RunTimers()
noErrors("secret level")

-- The player, pet and target of target under secrets.
for _, kind in ipairs({ "player", "pet" }) do
	env.FireEvent("UNIT_HEALTH", kind)
	env.FireEvent("UNIT_POWER_UPDATE", kind)
	local each = View(kind)
	assert(each.form == "line" and Secret(each.lineReadout, "SetAlpha") and Secret(each.lineVeil, "SetAlpha"), kind .. ": the disc's visibility goes through SetAlpha as a secret")
end
noErrors("secret player and pet")

-- Entering and leaving the restriction refreshes the disc.
local before = Count(view.lineReadout, "SetAlpha")
env._restricted = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
assert(Count(view.lineReadout, "SetAlpha") > before, "leaving the restriction refreshes the disc")
before = Count(view.lineReadout, "SetAlpha")
env._restricted = true
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
assert(Count(view.lineReadout, "SetAlpha") > before, "entering the restriction refreshes the disc")
env._restricted = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
noErrors("restriction")

-- No OnUpdate anywhere on the four line frames.
local function Walk(frame, where)
	assert(frame:GetScript("OnUpdate") == nil, where .. ": a line frame part runs an OnUpdate script")
	for _, child in ipairs({ frame:GetChildren() }) do Walk(child, where) end
end
for _, kind in ipairs({ "player", "target", "pet", "targettarget" }) do
	local each = View(kind)
	assert(each.form == "line", kind .. " draws the line form")
	Walk(each.parent, kind)
	Walk(each.medallion, kind .. " disc")
end
noErrors("walk")

print("ok unitframes line secret: percent, veil, badge and name pass secrets unread; restriction refreshes; no OnUpdate")
