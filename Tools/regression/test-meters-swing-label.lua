-- test-meters-swing-label.lua: Meters swing.label (Show the label, on by default; the Birg bundle turns it off): off, the swing bar draws its time and no caption, attached or not, one bar or two, through a swing, a restyle and a hand change; on, every caption is back as before.
local M = dofile("Tools/regression/meters_env.lua")

local env, K, ns = M.New()
M.Enable(env, K)
local swing = ns.Swing
local main, off = swing.bars[M.SWING.MainHand], swing.bars[M.SWING.OffHand]
assert(K.Store.Module("Meters").swing.label == true and K.Options.Default("Meters", "swing.label") == true, "the label shows by default")
local row
for _, each in ipairs(ns.schema) do
	if each.key == "swing.label" then row = each end
end
assert(row and row.type == "toggle" and row.disableWhen({ swing = { shown = false } }) and not row.disableWhen({ swing = { shown = true } }), "Show the label has its row, greyed while the swing timer is off")

local function Swing(at, hand, speed)
	env.SetTime(at)
	env.FireEvent("PLAYER_SWING", speed or 2.6, hand)
end

for _, attached in ipairs({ true, false }) do
	local how = attached and "attached" or "not attached"
	M.Write(env, K, "swing.attached", attached)
	M.Write(env, K, "swing.time", true)
	M.Write(env, K, "swing.label", true)
	env._speeds[2] = nil
	Swing(100, M.SWING.MainHand)
	assert(main:IsShown() and main.time:IsShown() and main.label:IsShown() and main.label:GetText() == K.L["Swing timer"], how .. ": on, a lone bar shows its caption as before")
	M.Write(env, K, "swing.label", false)
	assert(main.time:IsShown() and not main.label:IsShown(), how .. ": off, the bar keeps its time and drops its caption at once")
	Swing(103, M.SWING.MainHand)
	M.Tick(env)
	assert(main.time:IsShown() and not main.label:IsShown(), how .. ": a new swing keeps the caption hidden")
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("HudStyle", "style", "medallions")
	Swing(106, M.SWING.MainHand)
	assert(not main.label:IsShown(), how .. ": a restyle keeps the caption hidden")
	env._speeds[2] = 2.4
	Swing(107, M.SWING.OffHand, 2.4)
	M.Tick(env)
	assert(main:IsShown() and off:IsShown() and not main.label:IsShown() and not off.label:IsShown(), how .. ": two hands draw no captions")
	assert(main.time:IsShown() and off.time:IsShown(), how .. ": both keep their times")
	M.Write(env, K, "swing.label", true)
	Swing(110, M.SWING.MainHand)
	M.Tick(env)
	assert(main.label:IsShown() and main.label:GetText() == K.L["Main hand"] and off.label:IsShown(), how .. ": on again, both hands are named as before")
	env.SetTime(120)
	M.Tick(env)
end
M.Disable(env, K)
assert(#env._errors == 0, tostring(env._errors[1]))
print("ok meters swing label")
