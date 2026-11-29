-- test-actionbars-extra-presets-links.lua: Beside the slab and Three rows of five link bars 4 and 5 to bars 1 and 2 without closing a loop through the player's saved links, made before or after the pick, and lift bar 4 over a saved chat window without saving a place, also after the chat moves, when it follows another element and at a larger Button size (the reviews of the Beside the slab links).
local AB = dofile("Tools/regression/actionbars_env.lua")
local C = AB.CoreEnv
-- Bars 4 and 5 that leave the preset link out take the preset's anchor, X and Y, which can round to the next
-- physical pixel from the linked place: bar 5 under Beside the slab stands one pixel (0.75 units at 3440x1440) off.
local function Near(a, b, px, why) assert(math.abs(a - b) <= px + 1e-6, why .. ": " .. a .. " ~= " .. b) end
-- From the reviews of the Beside the slab links: a player who attached bar 1 to bar 5 and bar 2 to bar 4, before
-- picking Beside the slab or Three rows of five or after it applied, in either order, closes a loop with the preset's
-- links from bar 4 to bar 1 and bar 5 to bar 2. Bars 4 and 5 then keep the places the preset gives them and bars 1 and
-- 2 keep the player's links, also after a larger Button size restyles the bars.
local CROSS = { { "actionbars.bar1", "actionbars.bar5" }, { "actionbars.bar2", "actionbars.bar4" } }
for _, layout in ipairs({ "beside", "fives" }) do
	local function Bars(links, after)
		local env, K = AB.New({ width = 3440, height = 1440 })
		AB.Enable(env, K)
		local function Link()
			for _, link in ipairs(links) do assert(K.Layout.Set(link[1], "attachTo", link[2])) end
		end
		if not after then Link() end
		K.Options.Write("ActionBars", "extraBarsLayout", layout)
		env.RunTimers()
		if after then
			Link()
			env.RunTimers()
		end
		local rects = {}
		for _, key in ipairs({ "actionbars.bar4", "actionbars.bar5" }) do rects[key] = { K.Layout.Rect(key) } end
		assert(#env._errors == 0 and K.ErrorCount() == 0, layout .. ": " .. AB.Errors(env))
		return K, rects, env
	end
	local _, preset = Bars({})
	for _, case in ipairs({
		{ "linked before the pick", CROSS },
		{ "bar 1 linked after the pick, then bar 2", CROSS, true },
		{ "bar 2 linked after the pick, then bar 1", { CROSS[2], CROSS[1] }, true },
	}) do
		local what = layout .. ", " .. case[1]
		local K, looped, env = Bars(case[2], case[3])
		local function Linked(why)
			assert(K.Layout.Get("actionbars.bar1").attachTo == "actionbars.bar5" and K.Layout.Get("actionbars.bar2").attachTo == "actionbars.bar4", why .. ": bars 1 and 2 keep the player's links")
		end
		Linked(what)
		local px = K.Scale.Pixel(1)
		for key, rect in pairs(looped) do
			Near(rect[1], preset[key][1], px, what .. ": " .. key .. " left at its preset place")
			Near(rect[2], preset[key][2], px, what .. ": " .. key .. " bottom at its preset place")
		end
		K.Options.Write("ActionBars", "bar1.size", 64)
		K.Options.Write("ActionBars", "bar2.size", 64)
		env.RunTimers()
		for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2", "actionbars.bar4", "actionbars.bar5" }) do
			assert(K.Layout.Rect(key), what .. " at Button size 64: " .. key .. " has a place")
		end
		assert(#env._errors == 0 and K.ErrorCount() == 0, what .. " at Button size 64: " .. AB.Errors(env))
		Linked(what .. " at Button size 64")
	end
end
-- From the reviews of the Beside the slab links: a saved chat window where bar 4 would stand lifts bar 4 over it
-- without saving a place, so bar 4 still follows bar 1 when its Button size grows, the drawn bar rises again at once
-- when the player moves the chat window or it grows taller, also when the chat window follows another element that
-- moves, and Off leaves the saved places as they were, in the profile's own layout or in a named layout that holds the
-- chat window. A chat window whose links lead back to bar 4 places nothing over it and raises no error.
for _, inNamed in ipairs({ false, true }) do
	local what = inNamed and "a named layout's chat" or "the profile's chat"
	local env, K = AB.New({ width = 1920, height = 1080 })
	AB.Enable(env, K)
	local chat = env.CreateFrame("Frame", nil, K.Scale.Root())
	chat:SetSize(442, 186)
	K.Layout.Register(chat, "chat.main", K.Setup.Layouts.Default("chat.main"), { module = "Chat" })
	local feed = env.CreateFrame("Frame", nil, K.Scale.Root())
	feed:SetSize(200, 40)
	K.Layout.Register(feed, "qol.lootfeed", K.Setup.Layouts.Default("qol.lootfeed"), { module = "QoL" })
	local named = inNamed and { ["chat.main"] = { anchor = "BOTTOMLEFT", x = 18, y = 18 } } or nil
	if named then K.Layout.ApplyNamed(named) else K.Layout.Update("chat.main", { anchor = "BOTTOMLEFT", x = 18, y = 18 }) end
	env.RunTimers()
	local positions = K.Store.Layout()
	local namedCopy = C.DeepCopy(named)
	local pad = K.Setup.Layouts.MEDALLIONS_SLAB.pad
	-- Drawn(frame) -> left, bottom, right, top of a shown frame in the Layout root's units.
	local function Drawn(frame)
		local s = frame:GetEffectiveScale() / K.Scale.Root():GetEffectiveScale()
		return frame:GetLeft() * s, frame:GetBottom() * s, frame:GetRight() * s, frame:GetTop() * s
	end
	local function Clear(why)
		local l, b, r, t = Drawn(K.Layout.Element("actionbars.bar4").frame)
		local cl, cb, cr, ct = Drawn(chat)
		local bl = Drawn(K.Layout.Element("actionbars.bar1").frame)
		assert(r + pad <= cl or cr <= l - pad or t + pad <= cb or ct <= b - pad, string.format("%s: the drawn bar 4 (bottom %.1f) is clear of %s (top %.1f)", why, b, what, ct))
		assert(r <= bl, why .. ": bar 4 stays on bar 1's outer side")
		assert(not positions["medallions:actionbars.bar4"] and not positions["actionbars.bar4"], why .. ": the lift saves no place for bar 4")
	end
	K.Options.Write("ActionBars", "extraBarsLayout", "beside")
	env.RunTimers()
	Clear("Beside the slab")
	assert(C.DeepEqual(named, namedCopy), what .. ": the lift leaves the named layout alone")
	assert(K.Layout.Update("chat.main", { anchor = "BOTTOMLEFT", x = 18, y = 60 }))
	env.RunTimers()
	Clear("the chat window moved up")
	chat:SetSize(442, 240)
	env.RunTimers()
	Clear("the chat window grew taller")
	assert(K.Layout.Update("qol.lootfeed", { anchor = "BOTTOMLEFT", x = 18, y = 300 }))
	assert(K.Layout.Update("chat.main", { attachTo = "qol.lootfeed", side = "belowLeft", offset = 0 }))
	env.RunTimers()
	Clear("the chat window follows the loot feed")
	assert(K.Layout.Update("qol.lootfeed", { y = 340 }))
	env.RunTimers()
	Clear("the loot feed the chat window follows moved up")
	local profile = C.DeepCopy(positions)
	namedCopy = C.DeepCopy(named)
	K.Options.Write("ActionBars", "bar1.size", 64)
	K.Options.Write("ActionBars", "bar2.size", 64)
	env.RunTimers()
	Clear("Button size 64")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	env.RunTimers()
	assert(C.DeepEqual(positions, profile), what .. ": Off leaves the profile's saved places as they were")
	assert(C.DeepEqual(named, namedCopy), what .. ": Off leaves the named layout as it was")
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. AB.Errors(env))
	if not inNamed then
		K.Options.Write("ActionBars", "extraBarsLayout", "beside")
		env.RunTimers()
		for _, case in ipairs({
			{ "the chat window attached to bar 4", { ["chat.main"] = "actionbars.bar4" } },
			{ "the chat window attached to bar 5 and bar 2 to bar 4", { ["chat.main"] = "actionbars.bar5", ["actionbars.bar2"] = "actionbars.bar4" } },
		}) do
			for key, target in pairs(case[2]) do assert(K.Layout.Set(key, "attachTo", target)) end
			env.RunTimers()
			for _, key in ipairs({ "chat.main", "actionbars.bar1", "actionbars.bar2", "actionbars.bar4", "actionbars.bar5" }) do
				assert(K.Layout.Rect(key), case[1] .. ": " .. key .. " has a place")
			end
			assert(not positions["medallions:actionbars.bar4"] and not positions["actionbars.bar4"], case[1] .. ": nothing saves a place for bar 4")
			assert(#env._errors == 0 and K.ErrorCount() == 0, case[1] .. ": " .. AB.Errors(env))
		end
	end
end
print("ok extra bar preset links: saved loops before and after the pick, and a saved chat window that moves or follows another element, also at Button size 64")
