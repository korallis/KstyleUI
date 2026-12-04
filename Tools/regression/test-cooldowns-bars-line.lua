-- test-cooldowns-bars-line.lua: Cooldowns > Tracked buff bars > Thin-line bars (bars.line, off by default; Birg's bundle turns it on). On, a tracked buff bar on the mirror path keeps its slot and its icon tile, drops the black pixel and the track round it, and draws its fill at full strength as the thin-line frames' 2-unit line over a dark track along the slot's foot, from the icon's right to the slot's right end; the name and the countdown stand on the line, the countdown at its right end, so nothing leaves the slot and the bars keep their spacing. Off, the square bar, its pixel, the subtle fill and the centred text come back.
local C = dofile("Tools/regression/cooldowns_env.lua")
local W = C.W

local env, K, ns = C.New({ setup = C.Game })
local cdm = env._cdm
cdm.auras[4001] = { auraInstanceID = 81 }
cdm.auras[4002] = { auraInstanceID = 82 }
K.Options.Write("Cooldowns", "path", "mirror")
C.Enable(env, K)
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
env.RunTimers()

assert(K.Options.Default("Cooldowns", "bars.line") == false and ns.Settings.current.bars.line == false, "Thin-line bars is off by default")
local row = ns.Mirror.Row("bars")
assert(row.count == 2, "two active bars show, got " .. tostring(row.count))
local holder = row.holder
local first, second = row.bars[1], row.bars[2]
local hw, hh = holder:GetSize()
local spacing = W.LastCall(second, "SetPoint")[5]
local fillAlpha = select(4, ns.Settings.BarColor())
assert(fillAlpha < 1, "the square bar's fill is subtle")

local function Point(object, point)
	local calls = W.Calls(object, "SetPoint")
	for i = #calls, 1, -1 do
		if calls[i][1] == point then return calls[i] end
	end
end

K.Options.Write("Cooldowns", "bars.line", true)
env.RunTimers()
assert(#env._errors == 0 and K.ErrorCount() == 0, "the switch raised no error: " .. tostring(env._errors[1]))
assert(ns.Settings.current.bars.line, "Thin-line bars is on")
local px = K.Widgets.Border(first)
for i, bar in ipairs({ first, second }) do
	local status = bar.status
	local h = status:GetHeight()
	assert(h >= px - 1e-6 and h <= K.Widgets.LINE_BAR + px + 1e-6, "bar " .. i .. ": the fill is a 2-unit line, got " .. tostring(h))
	assert(status.lineOn and not bar.edge.hard:IsShown() and not bar.edge.track:IsShown(), "bar " .. i .. ": no black pixel or square track")
	assert(status.lineTrack and status.lineTrack:IsShown() and W.SameColor(status.lineTrack, K.Tokens.Color("barTrack")), "bar " .. i .. ": a dark track runs under the line")
	local foot = Point(status, "BOTTOMLEFT")
	assert(foot and foot[2] == bar and foot[3] == "BOTTOMLEFT" and foot[5] == 0, "bar " .. i .. ": the line runs along the slot's foot")
	assert(foot[4] >= bar.iconTile:GetWidth(), "bar " .. i .. ": from the icon's right")
	assert(W.Near(foot[4] + status:GetWidth(), bar:GetWidth()), "bar " .. i .. ": to the slot's right end")
	local color = W.LastCall(status, "SetStatusBarColor")
	assert(color and W.Near(color[4], 1), "bar " .. i .. ": the line's fill is at full strength, got " .. tostring(color and color[4]))
	assert(bar.iconTile:IsShown(), "bar " .. i .. ": the icon tile stays")
	local name, countdown = Point(bar.name, "BOTTOMLEFT"), Point(bar.countdown, "BOTTOMRIGHT")
	assert(name and name[2] == status and name[3] == "TOPLEFT" and name[5] > 0, "bar " .. i .. ": the name stands on the line")
	assert(countdown and countdown[2] == status and countdown[3] == "TOPRIGHT", "bar " .. i .. ": the countdown stands on the line's right end")
	local nameEnd = Point(bar.name, "BOTTOMRIGHT")
	assert(nameEnd and nameEnd[2] == bar.countdown, "bar " .. i .. ": the name stops short of the countdown")
	local _, size = bar.name:GetFont()
	assert(size >= 9, "bar " .. i .. ": the name keeps a readable size, got " .. tostring(size))
end
local w2, h2 = holder:GetSize()
assert(w2 == hw and h2 == hh, "the bars keep their footprint, " .. tostring(w2) .. " by " .. tostring(h2))
assert(W.LastCall(second, "SetPoint")[5] == spacing, "and their spacing")

-- Off: the square bar comes back.
K.Options.Write("Cooldowns", "bars.line", false)
env.RunTimers()
for i, bar in ipairs({ first, second }) do
	local status = bar.status
	assert(not status.lineOn and bar.edge.hard:IsShown() and bar.edge.track:IsShown() and not status.lineTrack:IsShown(), "bar " .. i .. ": the pixel and the square track are back")
	assert(W.Near(status:GetHeight(), bar:GetHeight() - 2 * px), "bar " .. i .. ": the fill fills the bar again")
	local color = W.LastCall(status, "SetStatusBarColor")
	assert(W.Near(color[4], fillAlpha), "bar " .. i .. ": the subtle fill is back")
	local name = Point(bar.name, "LEFT")
	assert(name and name[2] == bar.iconTile, "bar " .. i .. ": the name is centred beside the icon again")
end
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("ok cooldowns bars line: 2-unit tracked bar lines in their slots, text on the line, and back")
