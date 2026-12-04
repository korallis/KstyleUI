-- test-cooldowns-reskin-line-reuse.lua: Birg's thin-line tracked bars on Blizzard's restyled bars across a stop and a start of the restyle with the same item frames: each bar, name and time is hooked once however often the line comes and goes; a Blizzard layout and sizes set while the restyle is stopped are what the line keeps aside on the next start and what the stop gives back; a Blizzard anchor change while the line is on is kept aside once and the line stays.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Common = dofile("Tools/render/scenes/_common.lua")
local F = dofile("Tools/regression/editmode_fake.lua")

local previous = rawget(_G, "RENDER_SCREEN")
rawset(_G, "RENDER_SCREEN", { width = 1920, height = 1080, uiScale = 768 / 1080, size = "auto" })
local hooks = {}
local env, K, ns = C.New({ setup = function(e)
	C.Game(e)
	Common.ForceScreen(e)
	local hook = e.hooksecurefunc
	e.hooksecurefunc = function(target, method, fn)
		if type(target) == "table" then
			hooks[target] = hooks[target] or {}
			hooks[target][method] = (hooks[target][method] or 0) + 1
		end
		return hook(target, method, fn)
	end
end })
F.Install(env, { saved = {}, active = 1 })
C.Enable(env, K)
K.Options.Write("Cooldowns", "path", "reskin")
local viewer = C.Native(env, "BuffBarCooldownViewer", F.Find(F.Modern(), F.VIEWER, F.BUFF_BAR), {
	{ id = 401, icon = 132208, name = "Rapid Fire", left = 9, total = 15 },
	{ id = 402, icon = 132179, name = "Mend Pet", left = 12, total = 15 },
}, tostring)
local item = viewer._items[1]
local bar = item.Bar

local function Points(region)
	local out = {}
	for i = 1, region:GetNumPoints() do
		local p, rel, rp, x, y = region:GetPoint(i)
		out[#out + 1] = table.concat({ p, tostring(rel), rp, string.format("%.4f", x), string.format("%.4f", y) }, " ")
	end
	return table.concat(out, "|")
end

local function Hooked(region, what)
	for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints" }) do
		assert((hooks[region] or {})[method] == 1, what .. ": " .. method .. " is hooked once, got " .. tostring((hooks[region] or {})[method]))
	end
end

local function Line(what)
	local p, rel, rp = bar:GetPoint(1)
	assert(bar:GetNumPoints() == 2 and p == "TOPLEFT" and rel == item.Icon and rp == "TOPRIGHT", what .. ": the line starts after the icon, got " .. Points(bar))
	p, rel, rp = bar.Name:GetPoint(1)
	assert(p == "TOPLEFT" and rel == bar and rp == "BOTTOMLEFT", what .. ": the name is under the line")
	p, rel, rp = bar.Duration:GetPoint(1)
	assert(p == "TOPRIGHT" and rel == bar and rp == "BOTTOMRIGHT", what .. ": the time is under the line")
end

local function ClearCount()
	local n = 0
	for _, call in ipairs(bar._calls) do
		if call.method == "ClearAllPoints" then n = n + 1 end
	end
	return n
end

local function Sizes()
	return table.concat({ item:GetHeight(), bar:GetHeight(), item.Icon:GetWidth(), item.Icon:GetHeight() }, " ")
end

local function Write(key, value)
	K.Options.Write("Cooldowns", key, value)
	env.RunTimers()
end

-- The fixture's own bar item: 30 tall, its bar 19, its icon 30 by 30.
local native = "30 19 30 30"
Write("bars.height", 18)
Write("bars.line", true)
Line("on")
Hooked(bar, "on"); Hooked(bar.Name, "on"); Hooked(bar.Duration, "on")
assert(hooks[item].SetBarContent == 1 and hooks[item].SetScale == 1, "the item is watched once")

-- Stop the restyle: Blizzard's layout comes back. While it is stopped, Blizzard lays the bar out anew.
assert(Sizes() ~= native, "the restyle sizes the item")
Write("path", "mirror")
assert(Sizes() == native, "the stop gives back the item's own sizes: " .. Sizes() .. ", not " .. native)
local stopped = Points(bar)
assert(stopped:find("LEFT", 1, true) and select(2, bar:GetPoint(1)) == item.Icon, "the stop gives Blizzard's anchors back: " .. stopped)
bar:ClearAllPoints()
bar:SetPoint("LEFT", item, "LEFT", 0, 0)
bar:SetPoint("RIGHT", item, "RIGHT", -4, 0)
bar.Name:ClearAllPoints()
bar.Name:SetPoint("LEFT", bar, "LEFT", 3, 0)
item:SetHeight(33)
bar:SetHeight(21)
item.Icon:SetWidth(33)
item.Icon:SetHeight(33)
local resized = Sizes()
assert(resized ~= native, "Blizzard sized the item anew while the restyle was stopped")
local relaid = { bar = Points(bar), name = Points(bar.Name), duration = Points(bar.Duration) }
assert(relaid.bar ~= stopped, "Blizzard laid the bar out anew while the restyle was stopped")

-- Start it again on the same item frames: the line returns and nothing is hooked twice.
Write("path", "reskin")
Line("started again")
Hooked(bar, "started again"); Hooked(bar.Name, "started again"); Hooked(bar.Duration, "started again")
assert(hooks[item].SetBarContent == 1 and hooks[item].SetScale == 1, "the item is still watched once")

-- A Blizzard anchor change while the line is on is kept aside once and the line stays.
local clears = ClearCount()
bar:SetPoint("RIGHT", item, "RIGHT", -6, 0)
assert(ClearCount() == clears + 1, "one Blizzard anchor change places the line once, got " .. (ClearCount() - clears))
Line("after Blizzard moved the bar")

-- Stop again: the bar takes Blizzard's new layout, with the change made while the line was on.
Write("path", "mirror")
local want = "LEFT " .. tostring(item) .. " LEFT 0.0000 0.0000|RIGHT " .. tostring(item) .. " RIGHT -6.0000 0.0000"
assert(Points(bar) == want, "the stop gives the layout Blizzard set while stopped, with the change made while on: " .. Points(bar))
assert(Points(bar.Name) == relaid.name and Points(bar.Duration) == relaid.duration, "the name and the time take Blizzard's layout as it stands")
assert(Sizes() == resized, "the stop gives back the sizes Blizzard set while stopped: " .. Sizes() .. ", not " .. resized)
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
rawset(_G, "RENDER_SCREEN", previous)
print("test-cooldowns-reskin-line-reuse: ok")
