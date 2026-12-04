-- test-cooldowns-bars-line.lua: Cooldowns > Tracked buff bars > Thin-line bars (bars.line, off by default; Birg's bundle turns it on and makes the bars 22 units with an 8-unit caption; this test uses 18-unit bars). On, a tracked buff bar on the mirror path tall enough for the line and its text keeps its slot and its icon tile, drops the black pixel and its square track, and draws its fill at full strength as the thin-line frames' 2-unit line over a dark track along the slot's top, from the icon's right to the slot's end, with the name and the countdown 2 units under it as the cast bars hold their spell; the footprint and the spacing do not change. A 12-unit bar has no room for that and keeps the square bar. Off, the square bar comes back.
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
assert(not first.status.lineOn and first.edge.hard:IsShown(), "a 12-unit bar has no room for the line and the text under it, so it keeps the square bar")
-- 18-unit bars.
K.Options.Write("Cooldowns", "bars.height", 18)
env.RunTimers()
local hw, hh = holder:GetSize()
local spacing = W.LastCall(second, "SetPoint")[5]
local px = K.Widgets.Border(first)
for i, bar in ipairs({ first, second }) do
	local status = bar.status
	local h = status:GetHeight()
	assert(h >= px - 1e-6 and h <= K.Widgets.LINE_BAR + px + 1e-6, "bar " .. i .. ": the fill is a 2-unit line, got " .. tostring(h))
	assert(status.lineOn and not bar.edge.hard:IsShown() and not bar.edge.track:IsShown(), "bar " .. i .. ": no black pixel or square track")
	assert(status.lineTrack and status.lineTrack:IsShown() and W.SameColor(status.lineTrack, K.Tokens.Color("barTrack")), "bar " .. i .. ": a dark track runs under the line")
	local foot = Point(status, "TOPLEFT")
	assert(foot and foot[2] == bar and foot[3] == "TOPLEFT" and foot[5] == 0, "bar " .. i .. ": the line runs along the slot's top")
	assert(foot[4] >= bar.iconTile:GetWidth(), "bar " .. i .. ": from the icon's right")
	assert(W.Near(foot[4] + status:GetWidth(), bar:GetWidth()), "bar " .. i .. ": to the slot's right end")
	local color = W.LastCall(status, "SetStatusBarColor")
	assert(color and W.Near(color[4], 1), "bar " .. i .. ": the line's fill is at full strength, got " .. tostring(color and color[4]))
	assert(bar.iconTile:IsShown(), "bar " .. i .. ": the icon tile stays")
	local name, countdown = Point(bar.name, "TOPLEFT"), Point(bar.countdown, "TOPRIGHT")
	assert(name and name[2] == status and name[3] == "BOTTOMLEFT" and name[5] < 0, "bar " .. i .. ": the name is under the line")
	assert(countdown and countdown[2] == status and countdown[3] == "BOTTOMRIGHT", "bar " .. i .. ": the countdown is under the line's right end")
	local nameEnd = Point(bar.name, "BOTTOMRIGHT")
	assert(nameEnd and nameEnd[2] == bar.countdown and nameEnd[3] == "BOTTOMLEFT", "bar " .. i .. ": the name stops short of the countdown")
	local countdownFoot = Point(bar.countdown, "BOTTOMRIGHT")
	assert(countdownFoot and countdownFoot[2] == bar and countdownFoot[3] == "BOTTOMRIGHT" and countdownFoot[5] == 0, "bar " .. i .. ": the countdown's box ends at the slot's foot")
	assert(bar.name:GetJustifyV() == "TOP" and bar.countdown:GetJustifyV() == "TOP", "bar " .. i .. ": the name and the countdown hang from their boxes' tops, under the line")
	local _, size = bar.name:GetFont()
	assert(size >= 9, "bar " .. i .. ": the name keeps a readable size, got " .. tostring(size))
	assert(h + K.Widgets.Snap(holder, ns.Settings.LINE_TEXT_GAP) + size + 3 <= bar:GetHeight() + 1e-6, "bar " .. i .. ": the line and its text fit the slot")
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
	assert(bar.name:GetJustifyV() == "MIDDLE" and bar.countdown:GetJustifyV() == "MIDDLE", "bar " .. i .. ": and both texts are centred in the bar's height")
end
local w3, h3 = holder:GetSize()
assert(w3 == hw and h3 == hh, "the square bars have the same footprint")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("ok cooldowns bars line: 2-unit tracked bar lines with the text under them, room checked, and back")
