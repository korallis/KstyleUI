-- test-auras-row-timers.lua: the per-row Show timers switch (buffs.timers and the other rows', on by default; the Birg bundle turns the corner buffs' off): off, that row's buttons draw no timer and its sizes and gaps are the no-timer ones (Model.RowTimer gives the row format "none"), while the other rows keep their timers in the module's shared position; on, everything is as before.
local A = dofile("Tools/regression/auras_env.lua")
local saved = { version = 4, profiles = { Default = { Auras = { enabled = true } } }, characters = {} }
local env, K, ns = A.New({ saved = saved })
env.RunTimers()
local Model, Panel = ns.Model, ns.Panel
local function write(key, value) K.Options.Write("Auras", key, value); env.RunTimers() end
local buffs, debuffs = Panel.Group("buffs"), Panel.Group("debuffs")
local buff, debuff = buffs.buttons[1], debuffs.buttons[1]

local function Size(name)
	local ctx = Panel.Group(name).ctx
	return ctx.width, ctx.height, ctx.spacing, ctx.rowSpacing
end

-- Defaults: every row shows its timers, and each row has its switch.
for _, name in ipairs(Model.GROUPS) do
	assert(Model.defaults[name].timers == true and Model.Group({}, name).timers == true, name .. " shows its timers by default")
end
local rows = {}
for _, row in ipairs(K.Options.Get("Auras")) do
	if row.key then rows[row.key] = row end
end
for _, name in ipairs(Model.GROUPS) do
	assert(rows[name .. ".timers"] and rows[name .. ".timers"].type == "toggle", name .. " has its Show timers row")
end
local timer = Model.Timer(K.Store.Module("Auras"))
assert(Model.RowTimer({ timers = true }, timer) == timer, "a row with timers on draws with the shared timer table itself")
local copy = Model.RowTimer({ timers = false }, timer)
assert(copy ~= timer and copy.format == "none" and copy.position == timer.position and timer.format ~= "none", "a row with timers off draws with a copy written as None; the shared table is untouched")

assert(buff.timer:IsShown() and debuff.timer:IsShown(), "both rows draw their timers by default")
local before = { buffs = { Size("buffs") }, debuffs = { Size("debuffs") } }

-- The reference: what the buff row measures with the module's timers off.
write("timer.format", "none")
local none = { Size("buffs") }
assert(none[2] < before.buffs[2], "the default timers sit below the icons, so the row is taller with them")
write("timer.format", "short")

for _, position in ipairs({ "below", "center" }) do
	write("timer.position", position)
	local lit = { Size("buffs") }
	write("buffs.timers", false)
	assert(not buff.timer:IsShown(), position .. ": the buff row's timers are off")
	assert(debuff.timer:IsShown(), position .. ": the debuff row keeps its timers")
	write("timer.format", "none")
	local bare = { Size("buffs") }
	write("timer.format", "short")
	local got = { Size("buffs") }
	for i = 1, 4 do
		assert(math.abs(got[i] - bare[i]) < 1e-6, string.format("%s: the buff row measures as with no timers (%d: %.3f, want %.3f)", position, i, got[i], bare[i]))
	end
	local dw, dh = Size("debuffs")
	write("buffs.timers", true)
	assert(buff.timer:IsShown(), position .. ": on again, the buff row's timers are back")
	local again = { Size("buffs") }
	for i = 1, 4 do
		assert(math.abs(again[i] - lit[i]) < 1e-6, position .. ": and the row measures as before")
	end
	assert(select(2, Size("debuffs")) == dh and Size("debuffs") == dw, position .. ": the debuff row never changed size")
end

-- Each row's switch is its own.
write("timer.position", "below")
write("debuffs.timers", false)
assert(buff.timer:IsShown() and not debuff.timer:IsShown(), "the debuff row's switch leaves the buff row alone")
write("debuffs.timers", true)
local after = { buffs = { Size("buffs") }, debuffs = { Size("debuffs") } }
for _, name in ipairs({ "buffs", "debuffs" }) do
	for i = 1, 4 do
		assert(after[name][i] == before[name][i], name .. ": every switch back on restores today's sizes")
	end
end
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("ok auras row timers")
