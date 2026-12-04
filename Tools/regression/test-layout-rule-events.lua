-- test-layout-rule-events.lua: a step-by-step trace of Layout's rule events and hover poll: which events it listens for, whether the poll runs, what each element shows, and which frames a callback reads, for two live rules, a secure element and an element whose module is switched off, through enable, disable, profile switch, Layout Mode and combat.
local W = dofile("Tools/regression/widget_env.lua")

local EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_MOUNT_DISPLAY_CHANGED" }
local READS = { "IsShown", "IsMouseOver", "GetAlpha", "Show", "Hide" }

local env, K = W.New({ boot = false })
K.Modules.Register(W.CoreEnv.Module("UnitFrames"))
W.CoreEnv.Boot(env)
local Layout = K.Layout
K.Options.Write("Rest", "enabled", false)
assert(K.Modules.Enable("UnitFrames"))

local mounted = false
env.IsMounted = function() return mounted end
env.Condition = function(part) if part == "mounted" then return mounted end end

local function TargetListeners()
	local listening = {}
	for _, frame in ipairs(env._frames) do
		if frame:IsEventRegistered("PLAYER_TARGET_CHANGED") then listening[frame] = true end
	end
	return listening
end

-- Counted(frame) wraps the frame's reads and visibility calls so the trace shows which callbacks touch it.
local reads = {}
local function Counted(frame)
	reads[frame] = 0
	for _, method in ipairs(READS) do
		local original = frame[method]
		frame[method] = function(self, ...)
			reads[self] = reads[self] + 1
			return original(self, ...)
		end
	end
	return frame
end

local function Register(key, shown, opts, template)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root(), template)
	if template then frame.IsProtected = function() return true end end
	frame:SetSize(200, 40)
	Layout.Register(frame, key, { anchor = "CENTER", x = 0, y = 0 }, opts or { label = key })
	if shown then assert(Layout.Set(key, "shown", shown)) end
	return Counted(frame)
end

local before = TargetListeners()
local target = Register("Trace.Target", "target")
local layoutEvents
for frame in pairs(TargetListeners()) do
	if not before[frame] then layoutEvents = frame end
end
assert(layoutEvents, "the target rule makes Layout's event frame listen")
local hover = Register("Trace.Hover", "mouseover")
assert(Layout.Set("Trace.Hover", "alphaCombat", 0.5))
local owned = Register("Trace.Owned", "party", { label = "Owned", module = "UnitFrames" })
local ride = Register("Trace.Ride", "noMounted", { label = "Ride", module = "UnitFrames" })
local secure = Register("Trace.Secure", "mounted", nil, "SecureHandlerStateTemplate")
local frames = { { "target", target }, { "hover", hover }, { "owned", owned }, { "ride", ride }, { "secure", secure } }

local trace = {}
local function Step(name)
	W.Settle(env)
	local parts = { name }
	local listening = {}
	for i, event in ipairs(EVENTS) do
		listening[i] = layoutEvents:IsEventRegistered(event) and "1" or "0"
	end
	parts[#parts + 1] = "events=" .. table.concat(listening)
	parts[#parts + 1] = "poll=" .. env.LiveTickers()
	for _, entry in ipairs(frames) do
		local frame = entry[2]
		local count = reads[frame]
		parts[#parts + 1] = string.format("%s=%s/%.2f/%d", entry[1], tostring(frame:IsShown()), frame:GetAlpha(), count)
		reads[frame] = 0
	end
	parts[#parts + 1] = "driver=" .. tostring((env.Driver(secure, "visibility")))
	parts[#parts + 1] = "errors=" .. #env._errors
	trace[#trace + 1] = table.concat(parts, " ")
end

local function Group(kind)
	env._group = kind
	env.FireEvent("GROUP_ROSTER_UPDATE")
	env.RunStateDrivers()
end

local function Mount(on)
	mounted = on
	env.FireEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
	env.RunStateDrivers()
end

local function Pointer(frame, over)
	frame._mouseOver = over
	env.RunTickers()
end

Step("registered")
env.SetTarget(true) Step("target on")
env.SetTarget(false) Step("target off")
Group("party") Step("party")
Group("solo") Step("solo")
Mount(true) Step("mounted")
Mount(false) Step("on foot")
Pointer(hover, true) Step("pointer over hover")
Pointer(hover, false) Step("pointer off hover")
env.SetCombat(true) Step("combat")
Pointer(hover, true) Step("pointer over hover in combat")
Pointer(hover, false) env.SetCombat(false) Step("combat over")
assert(K.Modules.Disable("UnitFrames")) Step("owner off")
env.SetTarget(true) Group("party") env.SetCombat(true) Step("events with owner off")
env.SetCombat(false) env.SetTarget(false) Step("events with owner off over")
assert(K.Store.SetProfile("Second")) Step("second profile")
env.SetTarget(true) Group("solo") Pointer(hover, true) Step("events on second profile")
env.SetTarget(false) Pointer(hover, false)
assert(K.Store.SetProfile("Default")) Step("first profile")
assert(K.Modules.Enable("UnitFrames")) Step("owner on")
Group("party") Step("party with owner on")
assert(Layout.Enter()) Step("layout mode")
env.SetCombat(true) Step("combat closes layout mode")
env.SetCombat(false) Step("combat over again")
assert(Layout.SetLive("Trace.Hover", false)) Pointer(hover, true) Step("hover off screen")
assert(Layout.SetLive("Trace.Hover", true)) Pointer(hover, true) Step("hover back on screen")
W.Enter(hover) W.Leave(hover) hover._mouseOver = false env.RunTimers() Step("hover left")
local replacement = Counted(env.CreateFrame("Frame", nil, K.Scale.Root()))
replacement:SetSize(200, 40)
Layout.Register(replacement, "Trace.Hover", { anchor = "CENTER", x = 0, y = 0 }, { label = "Trace.Hover" })
frames[2] = { "hover", replacement }
Step("hover registered again")
Pointer(replacement, true) Step("pointer over the new hover frame")
assert(Layout.Set("Trace.Hover", "shown", "always")) assert(Layout.Set("Trace.Target", "shown", "always"))
Step("rules back to always")

local EXPECTED = [[
registered events=11111 poll=1 target=false/1.00/2 hover=true/0.00/0 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
target on events=11111 poll=1 target=true/1.00/1 hover=true/0.00/1 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
target off events=11111 poll=1 target=false/1.00/2 hover=true/0.00/1 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
party events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=true/1.00/1 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
solo events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/2 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
mounted events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/1 ride=false/1.00/2 secure=true/1.00/1 driver=[mounted] show; hide errors=0
on foot events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/1 ride=true/1.00/1 secure=false/1.00/1 driver=[mounted] show; hide errors=0
pointer over hover events=11111 poll=1 target=false/1.00/0 hover=true/1.00/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
pointer off hover events=11111 poll=1 target=false/1.00/0 hover=true/0.00/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
combat events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
pointer over hover in combat events=11111 poll=1 target=false/1.00/0 hover=true/0.50/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
combat over events=11111 poll=1 target=false/1.00/1 hover=true/0.00/2 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
owner off events=11100 poll=1 target=false/1.00/0 hover=true/0.00/0 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
events with owner off events=11100 poll=1 target=true/1.00/1 hover=true/0.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/3 driver=[mounted] show; hide errors=0
events with owner off over events=11100 poll=1 target=false/1.00/2 hover=true/0.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/2 driver=[mounted] show; hide errors=0
second profile events=00000 poll=0 target=true/1.00/1 hover=true/1.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=true/1.00/1 driver=nil errors=0
events on second profile events=00000 poll=0 target=true/1.00/0 hover=true/1.00/0 owned=false/1.00/0 ride=true/1.00/0 secure=true/1.00/0 driver=nil errors=0
first profile events=11100 poll=1 target=false/1.00/2 hover=true/0.00/1 owned=false/1.00/1 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
owner on events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/2 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
party with owner on events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
layout mode events=11111 poll=1 target=false/1.00/0 hover=true/0.00/0 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
combat closes layout mode events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
combat over again events=11111 poll=1 target=false/1.00/1 hover=true/0.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/1 driver=[mounted] show; hide errors=0
hover off screen events=11111 poll=0 target=false/1.00/0 hover=true/0.00/0 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
hover back on screen events=11111 poll=1 target=false/1.00/0 hover=true/1.00/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
hover left events=11111 poll=1 target=false/1.00/0 hover=true/0.00/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
hover registered again events=11111 poll=1 target=false/1.00/0 hover=true/0.00/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
pointer over the new hover frame events=11111 poll=1 target=false/1.00/0 hover=true/1.00/2 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
rules back to always events=11011 poll=0 target=true/1.00/1 hover=true/1.00/1 owned=false/1.00/0 ride=true/1.00/0 secure=false/1.00/0 driver=[mounted] show; hide errors=0
]]

if os.getenv("TRACE_PRINT") then
	print(table.concat(trace, "\n"))
	return
end
local got = table.concat(trace, "\n") .. "\n"
if got ~= EXPECTED then
	local want = {}
	for line in EXPECTED:gmatch("[^\n]+") do want[#want + 1] = line end
	for i, line in ipairs(trace) do
		assert(line == want[i], string.format("step %d changed:\n  got  %s\n  want %s", i, line, tostring(want[i])))
	end
	error("the trace has " .. #trace .. " steps, the pin " .. #want)
end
print("layout rule events ok")
