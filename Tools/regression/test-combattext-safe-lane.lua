-- test-combattext-safe-lane.lua: Medallions player text starts above the cooldown block and target text stays above the 60-unit debuff lane, including its fall and pop; Frames keeps its centre start by default, and Keep combat text clear there keeps target text above the frame.
local CT = dofile("Tools/regression/combattext_env.lua")
local env, K, ns = CT.New()
local target
K.Modules.Register(CT.CoreEnv.Module("UnitFrames", { onEnable = function()
	local _, buttons = CT.UnitHolder(env, K, "unitframes.target", "UnitFrames", { "target" })
	target = buttons[1]
end }))
K.Modules.Enable("UnitFrames")
CT.Enable(env, K)
local class = K.Scale.AspectClass(1920, 1080)
local layouts = K.Setup.Layouts
local field = layouts.Aspect(class, "medallions", "DPS", "combattext.player") or layouts.Style("DPS", "combattext.player")
local buffs = layouts.Aspect(class, "medallions", "DPS", "cooldowns.buffs") or layouts.Style("DPS", "cooldowns.buffs")
assert(field and field.y >= buffs.y + select(2, layouts.Footprint("DPS", "cooldowns.buffs", "medallions", class)) + 4, "H10: the player lane clears the centred buff row and its timers")
assert(field.x == 0 and field.height == 80, "the default field clears the 16:9 pet stack and keeps room for the full 40-unit rise")
for _, style in ipairs({ "rise", "arc", "pop" }) do
	K.Options.Write("CombatText", "style", style)
	CT.Hit(env, "target", "WOUND", "CRITICAL", env.Secret(120), 1)
	local numbers = CT.On(ns, target)
	local number = numbers[#numbers]
	local _, _, point, _, y = number.frame:GetPoint(1)
	local scale = number.frame:GetScale()
	local move, fall, pop = CT.Anim(number, "move"), CT.Anim(number, "fall"), CT.Anim(number, "pop")
	local half = ns.Module.cfg.size * scale * math.max(1, pop.scaleFrom) / 2
	local low = y * scale + math.min(0, (move.offsetY + fall.offsetY) * scale) - half
	assert(point == "TOP" and low >= 60, "H10: " .. style .. " must clear the target's 60-unit debuff lane, bottom " .. low)
end
K.Options.Write("CombatText", "clearLanes", false)
CT.Hit(env, "target", "WOUND", "", env.Secret(20), 1)
local old = CT.On(ns, target)
assert(select(3, old[#old].frame:GetPoint(1)) == "CENTER", "off restores the original target anchor")
assert(layouts.Style("DPS", "combattext.player") == nil, "off restores the original inherited player-field position")
local previous = layouts.Place("DPS", "frames", class, "combattext.player")
local actual = K.Layout.Get("combattext.player")
assert(actual.anchor == previous.anchor and actual.x == previous.x and actual.y == previous.y, "off moves the actual player field back to its previous place")
CT.Hit(env, "target", "WOUND", "", env.Secret(20), 1)
local numbers = CT.On(ns, target)
local _, _, point = numbers[#numbers].frame:GetPoint(1)
assert(point == "CENTER", "Frames keeps its existing text anchor")

-- Lowest(number) -> how far above the frame's top edge the number's lowest point reaches, counting its fall and pop.
local function Lowest(number)
	local _, _, anchor, _, y = number.frame:GetPoint(1)
	local scale = number.frame:GetScale()
	local move, fall, pop = CT.Anim(number, "move"), CT.Anim(number, "fall"), CT.Anim(number, "pop")
	local half = ns.Module.cfg.size * scale * math.max(1, pop.scaleFrom) / 2
	return anchor, y * scale + math.min(0, (move.offsetY + fall.offsetY) * scale) - half
end

K.Options.Write("CombatText", "clearLanes", true)
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
CT.Hit(env, "target", "WOUND", "", env.Secret(20), 1)
numbers = CT.On(ns, target)
assert(select(3, numbers[#numbers].frame:GetPoint(1)) == "CENTER", "Frames starts target numbers at the frame's centre by default, as before")
K.Options.Write("CombatText", "clearLanesFrames", true)
for _, style in ipairs({ "rise", "arc", "pop" }) do
	K.Options.Write("CombatText", "style", style)
	CT.Hit(env, "target", "WOUND", "CRITICAL", env.Secret(120), 1)
	numbers = CT.On(ns, target)
	local anchor, low = Lowest(numbers[#numbers])
	assert(anchor == "TOP" and low >= 0, "Keep combat text clear under Frames keeps " .. style .. " above the target frame, bottom " .. low)
end
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("combattext safe lane ok")
