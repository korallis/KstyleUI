-- test-auras-row-timers.lua: the per-row Show timers switch (buffs.timers and the other rows', on by default; the Birg bundle turns the corner buffs' off): off, that row's buttons draw no timer and its sizes and gaps are the no-timer ones (Model.RowTimer gives the row format "none"), while the other rows keep their timers in the module's shared position; on, everything is as before. The settings page's preview follows each switch beside the live rows: its sample buffs drop their timers and the timer's height with the live row, and its sample debuffs keep both (Codex, step 32 round 1: the live rows alone passed with the old preview, which kept drawing the buffs' timers).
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

-- The settings page's preview, as test-auras.lua builds it.
local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
parent:SetSize(248, 300)
local preview = K.Options.Preview("Auras")(parent)
assert(type(preview) == "table" and #preview.buffs > 1 and #preview.debuffs > 1, "the preview shows sample buffs and debuffs")

-- Sample(name) -> what the preview draws for a row once refreshed: whether its first sample shows a timer, and its box's
-- width and height, its first sample's width and height and its second sample's offset (the spacing).
local function Sample(name)
	preview:Refresh()
	local entries = preview[name]
	local box = name == "buffs" and preview.buffBox or preview.debuffBox
	local w, h = entries[1].button:GetSize()
	local _, _, _, x, y = entries[2].button:GetPoint(1)
	assert(entries[1].button:IsShown() and entries[2].button:IsShown(), name .. ": the preview shows two samples")
	return entries[1].timer:IsShown(), { box:GetWidth(), box:GetHeight(), w, h, x, y }
end

local function Same(a, b, what)
	for i = 1, #b do
		assert(math.abs(a[i] - b[i]) < 1e-6, string.format("%s (%d: %.3f, want %.3f)", what, i, a[i], b[i]))
	end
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
local timed, previewBefore = Sample("buffs")
assert(timed and Sample("debuffs"), "the preview's sample buffs and debuffs draw their timers by default")

-- The reference: what the buff row measures with the module's timers off.
write("timer.format", "none")
local none = { Size("buffs") }
assert(none[2] < before.buffs[2], "the default timers sit below the icons, so the row is taller with them")
local _, previewNone = Sample("buffs")
assert(previewNone[4] < previewBefore[4], "and so is the preview's sample buff")
write("timer.format", "short")

for _, position in ipairs({ "below", "center" }) do
	write("timer.position", position)
	local lit = { Size("buffs") }
	local _, previewLit = Sample("buffs")
	local _, previewDebuffs = Sample("debuffs")
	write("buffs.timers", false)
	assert(not buff.timer:IsShown(), position .. ": the buff row's timers are off")
	assert(debuff.timer:IsShown(), position .. ": the debuff row keeps its timers")
	local previewTimed, previewOff = Sample("buffs")
	assert(not previewTimed, position .. ": the preview's sample buffs draw no timer beside the live row")
	local debuffTimed, previewDebuffsOff = Sample("debuffs")
	assert(debuffTimed, position .. ": the preview's sample debuffs keep their timers")
	Same(previewDebuffsOff, previewDebuffs, position .. ": the preview's sample debuffs keep their size")
	write("timer.format", "none")
	local bare = { Size("buffs") }
	local _, previewBare = Sample("buffs")
	write("timer.format", "short")
	Same(previewOff, previewBare, position .. ": the preview's sample buffs measure as with no timers")
	local got = { Size("buffs") }
	for i = 1, 4 do
		assert(math.abs(got[i] - bare[i]) < 1e-6, string.format("%s: the buff row measures as with no timers (%d: %.3f, want %.3f)", position, i, got[i], bare[i]))
	end
	local dw, dh = Size("debuffs")
	write("buffs.timers", true)
	assert(buff.timer:IsShown(), position .. ": on again, the buff row's timers are back")
	local previewAgainTimed, previewAgain = Sample("buffs")
	assert(previewAgainTimed, position .. ": and the preview's")
	Same(previewAgain, previewLit, position .. ": and the preview's sample buffs measure as before")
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
