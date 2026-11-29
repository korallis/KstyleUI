-- test-actionbars-extra-presets-links.lua: Beside the slab and Three rows of five link bars 4 and 5 to bars 1 and 2 without closing a loop through the player's saved links, and lift bar 4 over a saved chat window without saving a place, also at a larger Button size (the review of the Beside the slab links).
local AB = dofile("Tools/regression/actionbars_env.lua")
local C = AB.CoreEnv
local function Near(a, b, why) assert(math.abs(a - b) < 2, why .. ": " .. a .. " ~= " .. b) end
-- From the review of the Beside the slab links: a player who attached bar 1 to bar 5 and bar 2 to bar 4, then picked
-- Beside the slab or Three rows of five, whose links run from bar 4 to bar 1 and bar 5 to bar 2. The four links close
-- a loop, so bars 4 and 5 keep the places the preset gives them and bars 1 and 2 keep the player's links, also after
-- a larger Button size restyles the bars.
for _, layout in ipairs({ "beside", "fives" }) do
	local function Bars(links)
		local env, K = AB.New({ width = 3440, height = 1440 })
		AB.Enable(env, K)
		for key, target in pairs(links) do assert(K.Layout.Set(key, "attachTo", target)) end
		K.Options.Write("ActionBars", "extraBarsLayout", layout)
		env.RunTimers()
		local rects = {}
		for _, key in ipairs({ "actionbars.bar4", "actionbars.bar5" }) do rects[key] = { K.Layout.Rect(key) } end
		assert(#env._errors == 0 and K.ErrorCount() == 0, layout .. ": " .. AB.Errors(env))
		return K, rects, env
	end
	local _, preset = Bars({})
	local K, looped, env = Bars({ ["actionbars.bar1"] = "actionbars.bar5", ["actionbars.bar2"] = "actionbars.bar4" })
	local function Linked(what)
		assert(K.Layout.Get("actionbars.bar1").attachTo == "actionbars.bar5" and K.Layout.Get("actionbars.bar2").attachTo == "actionbars.bar4", what .. ": bars 1 and 2 keep the player's links")
	end
	Linked(layout)
	for key, rect in pairs(looped) do
		Near(rect[1], preset[key][1], layout .. ": " .. key .. " left at its preset place")
		Near(rect[2], preset[key][2], layout .. ": " .. key .. " bottom at its preset place")
	end
	K.Options.Write("ActionBars", "bar1.size", 64)
	K.Options.Write("ActionBars", "bar2.size", 64)
	env.RunTimers()
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2", "actionbars.bar4", "actionbars.bar5" }) do
		assert(K.Layout.Rect(key), layout .. " at Button size 64: " .. key .. " has a place")
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, layout .. " at Button size 64: " .. AB.Errors(env))
	Linked(layout .. " at Button size 64")
end
-- From the review of the Beside the slab links: a saved chat window where bar 4 would stand lifts bar 4 over it
-- without saving a place, so bar 4 still follows bar 1 when its Button size grows, and Off leaves the saved places as
-- they were, in the profile's own layout or in a named layout that holds the chat window.
for _, inNamed in ipairs({ false, true }) do
	local what = inNamed and "a named layout's chat" or "the profile's chat"
	local env, K = AB.New({ width = 1920, height = 1080 })
	AB.Enable(env, K)
	local chat = env.CreateFrame("Frame", nil, K.Scale.Root())
	chat:SetSize(442, 186)
	K.Layout.Register(chat, "chat.main", K.Setup.Layouts.Default("chat.main"), { module = "Chat" })
	local named = inNamed and { ["chat.main"] = { anchor = "BOTTOMLEFT", x = 18, y = 18 } } or nil
	if named then K.Layout.ApplyNamed(named) else K.Layout.Update("chat.main", { anchor = "BOTTOMLEFT", x = 18, y = 18 }) end
	env.RunTimers()
	local positions = K.Store.Layout()
	local profile, namedCopy = C.DeepCopy(positions), C.DeepCopy(named)
	local pad = K.Setup.Layouts.MEDALLIONS_SLAB.pad
	local function Clear(why)
		local x, y, w, h = K.Layout.Rect("actionbars.bar4")
		local cx, cy, cw, ch = K.Layout.Rect("chat.main")
		local bx = K.Layout.Rect("actionbars.bar1")
		assert(x + w + pad <= cx or cx + cw <= x - pad or y + h + pad <= cy or cy + ch <= y - pad, why .. ": bar 4 is clear of " .. what)
		assert(x + w <= bx, why .. ": bar 4 stays on bar 1's outer side")
	end
	K.Options.Write("ActionBars", "extraBarsLayout", "beside")
	env.RunTimers()
	Clear("Beside the slab")
	assert(not positions["medallions:actionbars.bar4"] and not positions["actionbars.bar4"], what .. ": the lift saves no place for bar 4")
	assert(C.DeepEqual(named, namedCopy), what .. ": the lift leaves the named layout alone")
	K.Options.Write("ActionBars", "bar1.size", 64)
	K.Options.Write("ActionBars", "bar2.size", 64)
	env.RunTimers()
	Clear("Button size 64")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	env.RunTimers()
	assert(C.DeepEqual(positions, profile), what .. ": Off leaves the profile's saved places as they were")
	assert(C.DeepEqual(named, namedCopy), what .. ": Off leaves the named layout as it was")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
end
print("ok extra bar preset links: saved loops and a saved chat window, also at Button size 64")
