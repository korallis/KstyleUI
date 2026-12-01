-- test-setup-editmode-slab-lift.lua: with bars 1 and 2 joined in the Medallions slab at a Button size that brings them within one unit of the player and target frames' cast bar reserve while the HUD follows the game's UI scale, turning that switch on or off, also in combat, moves Blizzard's buff bars, placed through Edit Mode in their attached place above the frames, with the frames, also where the switch leaves the HUD's scale unchanged. The buff icons stand over the cast bars, which keep their place over the crest, so the switch leaves them where they are.
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local VIEWER, BUFF_ICON, BUFF_BAR, Find, Named = EditModeFake.VIEWER, EditModeFake.BUFF_ICON, EditModeFake.BUFF_BAR, EditModeFake.Find, EditModeFake.Named

-- Under Healer at 3840x1600 at Button size 58.5 the HUD's Auto scale is 0.66 to the screen, the same as a game UI scale of
-- 0.66, so following the game's UI scale changes nothing the setup measures but the frames' lift: from Button size 58.1 the
-- bars come within one unit of the reserve on this screen, and the frames move only while the HUD follows the game's UI scale.
local width, height, game = 3840, 1600, 0.66
local state = { saved = {}, active = 1 }
local env, K = Suite.New(nil, width, height, function(e) EditModeFake.Install(e, state) end, function(_, addon)
	local choice = addon.Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", "Healer"
	assert(addon.Setup.Apply(choice), "the first-run setup must apply")
end)
env.RunTimers()
env.UIParent._scale = game
env.UIParent._width, env.UIParent._height = 768 * width / height / game, 768 / game
env.FireEvent("UI_SCALE_CHANGED")
env.RunTimers()
K.Options.Write("ActionBars", "bar1.size", 58.5)
K.Options.Write("ActionBars", "bar2.size", 58.5)
env.RunTimers()
local label = "Medallions slab, Healer at 3840x1600 at a game UI scale of 0.66, bars 1 and 2 at Button size 58.5"

local function Read()
	local layout = Named(state, "KstyleUI Healer")
	return { frame = K.Layout.Element("unitframes.player").settings.y, bars = Find(layout, VIEWER, BUFF_BAR).anchorInfo.offsetY, icons = Find(layout, VIEWER, BUFF_ICON).anchorInfo.offsetY, root = K.Scale.Root():GetEffectiveScale() }
end

local function Follow(on, where)
	K.Options.Write("Appearance", "uiScaleGame", on)
	env.RunTimers()
	assert(K.Scale.IsGame() == on, label .. ", " .. where .. ": the switch takes")
end

local function Moved(from, to, where)
	assert(to.root == from.root, label .. ", " .. where .. ": the HUD's scale stays " .. from.root .. ", got " .. to.root)
	assert(math.abs((to.bars - from.bars) - (to.frame - from.frame)) < 0.01,
		string.format("%s, %s: the buff bars move %.3f with the player frame's %.3f", label, where, to.bars - from.bars, to.frame - from.frame))
	assert(to.icons == from.icons, string.format("%s, %s: the buff icons stay at %.3f over the cast bars, got %.3f", label, where, from.icons, to.icons))
	assert(#env._errors + K.ErrorCount() == 0, label .. ", " .. where .. ": no Lua error")
end

local auto = Read()
assert(math.abs(auto.root - env.UIParent:GetEffectiveScale()) < 1e-9, label .. ": the HUD's Auto scale matches the game's UI scale, got " .. auto.root)
Follow(true, "following the game's UI scale")
local lifted = Read()
assert(lifted.frame > auto.frame, label .. ": following the game's UI scale moves the player frame up from " .. auto.frame)
Moved(auto, lifted, "following the game's UI scale")
Follow(false, "back under Auto")
Moved(lifted, Read(), "back under Auto")
assert(Read().bars == auto.bars, label .. ", back under Auto: the buff bars return to " .. auto.bars)
env.SetCombat(true)
Follow(true, "following the game's UI scale in combat")
assert(Read().bars == auto.bars, label .. ", following the game's UI scale in combat: the buff bars wait for combat to end")
env.SetCombat(false)
env.FireEvent("PLAYER_REGEN_ENABLED")
env.RunTimers()
Moved(auto, Read(), "following the game's UI scale in combat, once combat ends")
print("setup editmode slab lift ok: Blizzard's buff bars move with the frames when the HUD starts or stops following the game's UI scale at Button size 58.5")
