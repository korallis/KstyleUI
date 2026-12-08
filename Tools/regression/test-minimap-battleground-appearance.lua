-- test-minimap-battleground-appearance.lua: Birg's look on the flag carriers follows KstyleUI's appearance settings as they change: a new class colour repaints a carrier's health bar and the typeface setting re-faces its name at once, with no update of Blizzard's needed; a class colour changed in combat waits for combat's end, then applies.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local env, K = Checks.Boot("Birg")
local blizzard, Untouched = Checks.Guard(env)
Battleground.Enter(env)
Checks.Prime(env, K)
Checks.Styled(env, K, blizzard, "Birg")

K.Options.Write("Appearance", "oneVoice", not K.Options.Read("Appearance", "oneVoice"))
K.Options.Write("Appearance", "classColors.WARRIOR", { r = 0.1, g = 0.4, b = 0.7 })
env.RunTimers()
Checks.Styled(env, K, blizzard, "a new typeface setting and Warrior colour")

local mage = { K.Theme.ClassColor("MAGE") }
env.SetCombat(true)
K.Options.Write("Appearance", "classColors.MAGE", { r = 0.9, g = 0.2, b = 0.3 })
env.RunTimers()
Checks.Colour(env.ArenaEnemyMatchFrame2HealthBar, mage, "carrier 2's health while combat holds the new Mage colour back")
env.SetCombat(false)
env.RunTimers()
Checks.Styled(env, K, blizzard, "the new Mage colour once combat ends")
Untouched("the appearance changes")
Checks.NoErrors(env, K, "the appearance changes")
print("minimap battleground appearance ok: the carriers follow the class colours and the typeface setting")
