-- test-actionbars-medallions-rows-wide-bar4.lua: from a stub-client report and its review: with the Medallions Extra bars layout on Two rows on the slab, bar 4 raised on its own to a larger Button size than bar 1's keeps its buttons and plate off the crest, off bar 5, off the pet and stance bars and out of the chat window, joined and with Join bars 1 and 2 in the slab off, also a chat window the player moved there: bar 4 lines its crest-side edge up with bar 1's and grows outward, at 21:9 and wider the pet and stance bars rise over it, a saved chat window lifts it without moving, and the pet and stance bars stay over it as the chat window moves or grows, and a saved attachment that closes a loop through those clearances raises no error, and the interface size counts its plate where it reaches past its buttons on that side only while the plate draws; setting the size back puts bar 4 back where the preset put it.
local Suite = dofile("Tools/regression/suite_env.lua")

-- Centred over bar 1 at 1920x1080, joined, bar 4 at 64 covered the crest ring (buttons 487..1286 against the ring 1107..1257) and 25.85 units of bar 5's
-- buttons. Lined up with bar 1 and counted by its buttons alone, its plate reached 7.11 units into the chat window at 1366x768 Healer and 4.27 at 2560x1080;
-- centred at 3456x2234 with bar 4 at 49 its plate already reached the chat window. Grown outward at 3440x1440 DPS it covered 31 units of the stance
-- buttons at 55 and 65 at 64, which stand level with bar 4's row there. The saved chat window's right edge stands left of where the centred bar 4's plate
-- stood at 64, so it was clear before the change, and its bottom stands over the slab, so it is clear before bar 4 is raised. At 3440x1440 the saved chat
-- window stands just right of its usual place, clear of the slab and the pet bar, so it lifts the raised bar 4; before the pet and stance bars followed
-- the drawn bar 4, it rose into the stance buttons.
local CASES = {
	{ 1920, 1080, "DPS", { bar4 = 64 }, setBack = true },
	{ 1920, 1080, "DPS", { bar4 = 64 }, slab = false },
	{ 1920, 1080, "DPS", { bar4 = 64 }, chat = { anchor = "BOTTOMLEFT", x = 238, y = 150 } },
	{ 1920, 1080, "Tank", { bar4 = 64, bar5 = 64 } },
	{ 1366, 768, "Healer", { bar4 = 64 } },
	{ 2560, 1080, "Tank", { bar4 = 64 }, panels = true },
	{ 3440, 1440, "DPS", { bar4 = 55 } },
	{ 3440, 1440, "DPS", { bar4 = 64 }, slab = false },
	{ 3456, 2234, "DPS", { bar4 = 49 } },
	{ 3440, 1440, "DPS", { bar4 = 64 }, chat = { anchor = "BOTTOMLEFT", x = 80, y = 17 }, moveChat = true, loops = true },
	{ 3440, 1440, "DPS", { bar4 = 64 }, slab = false, chat = { anchor = "BOTTOMLEFT", x = 80, y = 17 }, moveChat = true, loops = true },
}

-- The crest's gunmetal ring (medRingLarge) is drawn as a 16-unit band inside the ring's 150-unit frame (KstyleUI_ActionBars/README.md); inside it is the crest.
local BAND = 16

-- InRoot(root, region) -> the region's left, bottom, right, top in root units from the root's corner, where K.Layout.Rect measures.
local function InRoot(root, region)
	local unit, s = root:GetEffectiveScale(), region:GetEffectiveScale()
	return { region:GetLeft() * s / unit - root:GetLeft(), region:GetBottom() * s / unit - root:GetBottom(), region:GetRight() * s / unit - root:GetLeft(), region:GetTop() * s / unit - root:GetBottom() }
end

-- Drawn(root, bar) -> left, bottom, right, top of the bar's shown buttons.
local function Drawn(root, bar)
	local out
	for _, button in ipairs(bar.buttons) do
		if button:IsShown() then
			local r = InRoot(root, button)
			out = out and { math.min(out[1], r[1]), math.min(out[2], r[2]), math.max(out[3], r[3]), math.max(out[4], r[4]) } or r
		end
	end
	assert(out, bar.def.key .. " shows buttons")
	return out
end

local function Apart(label, what, a, b)
	local across, up = math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[4], b[4]) - math.max(a[2], b[2])
	assert(across <= 0 or up <= 0, string.format("%s: %s overlap by %.2f across and %.2f up", label, what, across, up))
end

-- Reach(rect, ring) -> how far the rect reaches inside the circle the ring's frame holds, measured from that circle's edge toward its centre.
local function Reach(rect, ring)
	local cx, cy, radius = (ring[1] + ring[3]) / 2, (ring[2] + ring[4]) / 2, (ring[3] - ring[1]) / 2
	local x, y = math.max(rect[1], math.min(cx, rect[3])), math.max(rect[2], math.min(cy, rect[4]))
	return radius - math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
end

local checked = 0
local function Check(env, K, label, case)
	local ab = env._addons.KstyleUI_ActionBars
	local root = K.Scale.Root()
	-- Buttons snap to whole pixels, so an edge that lines up can land one pixel, plus float error, past the edge it lines up with.
	local pixel = K.Scale.Pixel(1) + 1e-6
	local ring = InRoot(root, ab.Slab.hub)
	local drawn = {}
	for _, key in ipairs({ "bar1", "bar4", "bar5", "stance" }) do drawn[key] = Drawn(root, ab.bars[key]) end
	local upper, lower = drawn.bar4, drawn.bar1
	assert(upper[2] > lower[4], string.format("%s: bar 4's buttons (bottom %.1f) stand above bar 1's (top %.1f)", label, upper[2], lower[4]))
	Apart(label, "bar 4's buttons and the drawn crest ring", upper, ring)
	-- Wider than bar 1, bar 4 keeps its right edge, the crest side, where bar 1's is and grows outward.
	assert(math.abs(upper[3] - lower[3]) <= pixel and upper[1] < lower[1] - pixel,
		string.format("%s: bar 4 (%.2f..%.2f) lines its crest-side edge up with bar 1's (%.2f..%.2f) and grows outward", label, upper[1], upper[3], lower[1], lower[3]))
	local own = ab.Slab.sides.bar4
	assert(own and own:IsVisible(), label .. ": bar 4 wears its own plate")
	local plate = InRoot(root, own)
	-- The plate reaches a pad past bar 4's crest-side edge, as the slab does past bar 1's, so its rim passes under the ring's band but never onto the crest inside it.
	local band = BAND * (ring[3] - ring[1]) / ab.Slab.RING
	assert(Reach(plate, ring) < band, string.format("%s: bar 4's plate reaches %.2f units inside the ring, past its %.2f-unit band onto the crest", label, Reach(plate, ring), band))
	assert(own:GetFrameStrata() == ab.Slab.hub:GetFrameStrata() and own:GetFrameLevel() < ab.Slab.hub:GetFrameLevel(), label .. ": the crest draws over bar 4's plate")
	Apart(label, "bar 4's and bar 5's buttons", upper, drawn.bar5)
	Apart(label, "bar 4's plate and bar 5's buttons", plate, drawn.bar5)
	local plate5 = ab.Slab.sides.bar5
	if case[4].bar5 then
		assert(plate5 and plate5:IsVisible(), label .. ": bar 5 wears its own plate")
		Apart(label, "bar 4's buttons and bar 5's plate", upper, InRoot(root, plate5))
		Apart(label, "bar 4's and bar 5's plates", plate, InRoot(root, plate5))
	end
	-- The pet bar shows only with a pet out, so its place stands in for it, grown by the pad its plate reaches past its buttons.
	Apart(label, "bar 4's and the stance bar's buttons", upper, drawn.stance)
	Apart(label, "bar 4's plate and the stance bar's plate", plate, InRoot(root, ab.Slab.sides.stance))
	local pl, pb, pw, ph = K.Layout.Rect("actionbars.pet")
	local pad = K.Setup.Layouts.MEDALLIONS_SIDE.pad
	Apart(label, "bar 4's plate and the pet bar's plate", plate, { pl - pad, pb - pad, pl + pw + pad, pb + ph + pad })
	Apart(label, "the stance bar's buttons and the pet bar's place", drawn.stance, { pl, pb, pl + pw, pb + ph })
	local chat = InRoot(root, K.Layout.Element("chat.main").frame)
	Apart(label, "bar 4's buttons and the chat window", upper, chat)
	Apart(label, "bar 4's plate and the chat window", plate, chat)
	-- The automatic interface size fits the places Positions gives, so bar 4 must be counted where it is drawn; over a saved chat window Layout lifts it.
	local place = K.Setup.Layouts.Positions(K.Store.Module("Layout").preset, "medallions", K.Scale.Aspect())["actionbars.bar4"]
	local centre = (upper[1] + upper[3]) / 2 - K.Layout.RootSize() / 2
	local level = case.chat and upper[2] > place.y + pixel or not case.chat and math.abs(upper[2] - place.y) <= pixel
	assert(place.anchor == "BOTTOM" and level and math.abs(centre - place.x) <= pixel,
		string.format("%s: the size calculation counts bar 4 where it is drawn (bottom %.1f, centre %.1f; counted %.1f, %.1f)", label, upper[2], centre, place.y, place.x))
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
	checked = checked + 1
end

local function Open(case)
	local env, K = Suite.New(nil, case[1], case[2], function(e)
		e.GetTime = function() return e._time or 0 end
		e.GetNumShapeshiftForms = function() return 2 end
		e.GetShapeshiftFormInfo = function(i) return 136116, i == 1, true, 100 + i end
	end, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", case[3]
		assert(K.Setup.Apply(choice))
	end)
	env.RunTimers()
	if case.slab == false then K.Options.Write("ActionBars", "slab", false) end
	env.RunTimers()
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	env.RunTimers()
	return env, K
end

for _, case in ipairs(CASES) do
	local sizes = {}
	for bar, size in pairs(case[4]) do sizes[#sizes + 1] = bar .. " " .. size end
	table.sort(sizes)
	local label = string.format("%dx%d %s%s, %s%s", case[1], case[2], case[3], case.slab == false and ", Join off" or "", table.concat(sizes, ", "), case.chat and ", saved chat window" or "")
	local env, K = Open(case)
	local bars, positions = K.Store.Module("ActionBars"), K.Store.Layout()
	local ab = env._addons.KstyleUI_ActionBars
	assert(bars.extraBarsApplied == "rows" and K.Setup.Layouts.SlabJoined(bars) == (case.slab ~= false), label .. ": the choices applied")
	local chat, saved
	if case.chat then
		assert(K.Layout.Update("chat.main", case.chat))
		env.RunTimers()
		chat = InRoot(K.Scale.Root(), K.Layout.Element("chat.main").frame)
		Apart(label, "before bar 4 is raised, the slab and the chat window", InRoot(K.Scale.Root(), ab.Slab.frame), chat)
		Apart(label, "before bar 4 is raised, bar 4's buttons and the chat window", Drawn(K.Scale.Root(), ab.bars.bar4), chat)
		saved = { positions["chat.main"].anchor, positions["chat.main"].x, positions["chat.main"].y }
	end
	local picked = { size = bars.bar4.size, rect = Drawn(K.Scale.Root(), ab.bars.bar4), user = K.Scale.AppliedUserScale() }
	for bar, size in pairs(case[4]) do K.Options.Write("ActionBars", bar .. ".size", size) end
	env.RunTimers()
	assert(bars.bar4.size > picked.size, label .. ": bar 4 is raised above the size the pick gave it")
	Check(env, K, label, case)
	if case.chat then
		local now = positions["chat.main"]
		assert(now.anchor == saved[1] and now.x == saved[2] and now.y == saved[3], label .. ": the chat window keeps the place the player saved")
		for _, key in ipairs({ "medallions:actionbars.bar4", "actionbars.bar4", "medallions:actionbars.pet", "actionbars.pet", "medallions:actionbars.stance", "actionbars.stance" }) do
			local entry = positions[key] or {}
			assert(not (entry.anchor or entry.x or entry.y or entry.attachTo), label .. ": the lift saves no place for " .. key)
		end
	end
	if case.moveChat then
		-- The player moves the chat window up, then makes it taller: bar 4 rises with its top each time, and the pet and stance bars rise with bar 4.
		for _, step in ipairs({ { "moved up", { y = case.chat.y + 40 } }, { "made taller", { height = select(4, K.Layout.Rect("chat.main")) + 50 } } }) do
			local before = Drawn(K.Scale.Root(), ab.bars.bar4)
			assert(K.Layout.Update("chat.main", step[2]))
			env.RunTimers()
			local now = Drawn(K.Scale.Root(), ab.bars.bar4)
			assert(now[2] > before[2] + 1, string.format("%s, chat window %s: bar 4 rises with it (bottom %.1f, was %.1f)", label, step[1], now[2], before[2]))
			Check(env, K, label .. ", chat window " .. step[1], case)
		end
	end
	if case.loops then
		-- From the review of the live clearance: a saved attachment can close a loop through the clearance steps, the chat window to the stance bar
		-- (chat window, stance, pet, bar 4, chat window) or bar 1 to the stance bar (stance, pet, bar 4, bar 1, stance); before the loop guard followed
		-- clearances too, Layout.Rect recursed until the stack overflowed. Taking the attachment off again brings every clearance back.
		for _, step in ipairs({ { "chat.main", "the chat window", "actionbars.stance" }, { "actionbars.bar1", "bar 1", "actionbars.stance" }, { "actionbars.bar1", "bar 1", "actionbars.pet" } }) do
			local looped = string.format("%s, %s attached to %s", label, step[2], step[3])
			assert(K.Layout.Set(step[1], "attachTo", step[3]), looped .. ": the attachment is allowed")
			env.RunTimers()
			for _, key in ipairs({ "chat.main", "actionbars.bar1", "actionbars.bar4", "actionbars.pet", "actionbars.stance" }) do
				assert(K.Layout.Rect(key), looped .. ": " .. key .. " has a place")
			end
			assert(#env._errors == 0 and K.ErrorCount() == 0, looped .. ": " .. tostring(env._errors[1]))
			assert(K.Layout.Set(step[1], "attachTo", ""), looped .. ": the attachment comes off")
			env.RunTimers()
			Check(env, K, looped .. " and taken off", case)
		end
	end
	if case.panels then
		-- Panel None and Backing strip each leave bar 4 without its plate, so the size check stops counting the plate's pad and the interface size rises.
		local fitted = K.Scale.AppliedUserScale()
		for _, step in ipairs({ { "panel", "none", "", "Panel None" }, { "backing", true, false, "Backing strip" } }) do
			local bare = label .. ", " .. step[4]
			K.Options.Write("ActionBars", "bar4." .. step[1], step[2])
			env.RunTimers()
			assert(not (ab.Slab.sides.bar4 and ab.Slab.sides.bar4:IsVisible()), bare .. ": bar 4 wears no plate")
			assert(K.Scale.AppliedUserScale() > fitted, string.format("%s: the interface size (%.4f) rises above the plate's (%.4f)", bare, K.Scale.AppliedUserScale(), fitted))
			Apart(bare, "bar 4's buttons and the chat window", Drawn(K.Scale.Root(), ab.bars.bar4), InRoot(K.Scale.Root(), K.Layout.Element("chat.main").frame))
			K.Options.Write("ActionBars", "bar4." .. step[1], step[3])
			env.RunTimers()
			assert(K.Scale.AppliedUserScale() == fitted, bare .. " undone: the interface size returns to the plate's")
		end
	end
	if case.setBack then
		K.Options.Write("ActionBars", "bar4.size", picked.size)
		env.RunTimers()
		assert(K.Scale.AppliedUserScale() == picked.user, label .. ", set back: the interface size returns to the pick's")
		local now = Drawn(K.Scale.Root(), ab.bars.bar4)
		for i = 1, 4 do assert(math.abs(now[i] - picked.rect[i]) < 0.01, label .. ", set back: bar 4 stands where the preset put it") end
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

print("ok - test-actionbars-medallions-rows-wide-bar4 (" .. #CASES .. " cases, " .. checked .. " raised bar 4 rows against the crest, bar 5, the pet and stance bars, the chat window and the size calculation)")
