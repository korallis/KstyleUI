-- test-perf-aura-inputs.lua: unchanged group aura inputs do no font work, while settings, scale and theme changes still restyle.
local G = dofile("Tools/regression/group_env.lua")
local A = dofile("Tools/regression/auras_env.lua")
local env, K, ns = G.New()
G.SetRoster(env, "party", G.Members(2))
K.Modules.Enable("GroupFrames")
env.RunTimers()
local f = ns.Button.Content(ns.Headers.party:GetAttribute("child1"))
A.Assign(env, f.auras, "debuffs", 1)
env.RunTimers()
local fonts, real = 0, ns.Style.SetFont
ns.Style.SetFont = function(...)
	fonts = fonts + 1
	return real(...)
end
ns.Auras.Restyle(f)
assert(fonts == 0, "P5c: skip aura groups whose geometry, font, swipe, accent and priority inputs did not change")
K.Options.Write("GroupFrames", "party.auraSize", 24)
assert(fonts > 0, "P5c: changed aura geometry must still restyle every required engine button before restrictions")
local before = fonts
K.Callbacks.Fire("ThemeChanged")
assert(fonts > before, "P5c: a font-role or colour theme change must invalidate aura inputs")
before = fonts
K.Callbacks.Fire("ScaleChanged")
assert(fonts > before, "P5c: a physical pixel or font floor change must invalidate aura inputs")
local row = assert(f.parts.healRow)
row.side = row.side == "RIGHT" and "LEFT" or "RIGHT"
local buffButton = A.Buttons(f.buffs)[1]
local buff = assert(ns.Auras.Parts(buffButton))
ns.Auras.Restyle(f)
local changed = buff.markBack._points[1][4]
buff.styledGeneration = nil
f.auraInputsDirty = true
ns.Auras.Restyle(f)
assert(buff.markBack._points[1][4] == changed, "P5c: include the heal-row side so cached buff-mark placement equals a full restyle")
env._aurasSecret = true
K.Options.Write("GroupFrames", "party.auraSize", 18)
assert(#env._errors == 0, "P5c: never inspect or mutate restricted aura buttons to check cached inputs")
env._aurasSecret = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
env.RunTimers()
local generation = buff.styledGeneration
K.Callbacks.Fire("ThemeChanged")
ns.Auras.Restyle(f)
assert(buff.styledGeneration ~= generation, "P5c: a theme change restyles the aura buttons")
K.Modules.Disable("GroupFrames")
env.RunTimers()
generation = buff.styledGeneration
K.Callbacks.Fire("ThemeChanged")
K.Modules.Enable("GroupFrames")
env.RunTimers()
assert(buff.styledGeneration ~= generation, "P5c: a theme change while the module is off still restyles its auras when it comes back on")
assert(#env._errors == 0, table.concat(env._errors, "\n"))
print("perf aura inputs ok")
