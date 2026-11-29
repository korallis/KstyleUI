-- test-actionbars-medallions-join-fives.lua: KSTY-171 part 2 with the Extra bars layout's Three rows of five, which also sets bars 1 and 2. Detaching under it keeps the ten buttons and the crest where they were (the plan's "without moving or growing them"), and the layout picked or cleared while detached is what a later Join restores, so neither restore point leaves the bars half reshaped.
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Same(a, b, px, what)
	assert(#a == #b, string.format("%s: %d buttons drawn, %d before", what, #b, #a))
	for i = 1, #a do
		for j = 1, 4 do
			assert(math.abs(a[i][j] - b[i][j]) <= px, string.format("%s: button %d edge %d moved %.2f", what, i, j, b[i][j] - a[i][j]))
		end
	end
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
	local width, height = screen[1], screen[2]
	local what = width .. "x" .. height
	local px = 768 / height * 1.01
	local function Shown(vns)
		local out = {}
		for _, key in ipairs({ "bar1", "bar2" }) do
			for i = 1, vns.bars[key].count do out[#out + 1] = Rect(vns.bars[key].buttons[i]) end
		end
		return out
	end
	local function Fives(...)
		local venv, VK, vns = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
		AB.Hiding(venv)
		AB.Enable(venv, VK)
		venv.RunTimers()
		local vcfg, shots = VK.Store.Module("ActionBars"), { start = Shown(vns) }
		for _, step in ipairs({ ... }) do
			if type(step) == "function" then
				step(VK)
			elseif step == "fives" or step == "off" then
				VK.Options.Write("ActionBars", "extraBarsLayout", step)
			else
				VK.Options.Write("ActionBars", "slab", step == "join")
			end
			venv.RunTimers()
			shots[#shots + 1] = { buttons = Shown(vns), crest = { Rect(vns.Slab.hub) }, joined = vns.Slab.frame:IsShown(), bar1 = AB.CoreEnv.DeepCopy(vcfg.bar1),
				saved = { bar1 = AB.CoreEnv.DeepCopy(VK.Layout.Saved("medallions:actionbars.bar1")), bar2 = AB.CoreEnv.DeepCopy(VK.Layout.Saved("medallions:actionbars.bar2")) } }
		end
		assert(#venv._errors == 0 and VK.ErrorCount() == 0 and #venv._blocked == 0, AB.Errors(venv))
		return shots
	end
	local plain = Fives("fives", "detach", "join")
	local fives = plain[1]
	assert(fives.joined and #fives.buttons == 10, what .. " fives: the slab joins five buttons each")
	Same(fives.buttons, plain[2].buttons, px, what .. " fives detached")
	Same(fives.crest, plain[2].crest, px, what .. " fives detached crest")
	assert(not plain[2].joined and plain[2].bar1.perRow == 5, what .. " fives detached: one row of five")
	Same(fives.buttons, plain[3].buttons, px, what .. " fives joined again")
	assert(plain[3].joined, what .. " fives joined again: the slab joins")
	local late = Fives("detach", "fives", "join", "off")
	assert(late[2].bar1.buttons == 5 and late[2].bar1.rows == 1 and late[2].bar1.perRow == 5 and not late[2].joined, what .. " fives picked while detached: one detached row of five")
	Same(fives.buttons, late[3].buttons, px, what .. " fives picked while detached, then joined")
	assert(late[3].joined and late[3].bar1.size == fives.bar1.size and late[3].bar1.perRow == 5, what .. " fives picked while detached, then joined: the slab joins at the layout's size")
	Same(late.start, late[4].buttons, px, what .. " fives picked while detached, joined, then off")
	assert(late[4].joined and late[4].bar1.perRow == 12, what .. " fives picked while detached, joined, then off: the default slab")
	local cleared = Fives("fives", "detach", "off", "join")
	assert(#cleared[3].buttons == 24 and cleared[3].bar1.perRow == 12 and not cleared[3].joined, what .. " fives cleared while detached: one detached row of twelve")
	Same(cleared.start, cleared[3].buttons, px, what .. " fives cleared while detached")
	Same(cleared.start, cleared[4].buttons, px, what .. " fives cleared while detached, then joined")
	assert(cleared[4].joined and cleared[4].bar1.perRow == 12, what .. " fives cleared while detached, then joined: the default slab")
	-- Clearing the layout while detached clears only the places Detach wrote: a bar the player moved keeps its place, and
	-- a different layout's saved places are left alone.
	local function Nudge(VK)
		local l, b, w, h = VK.Layout.Rect("actionbars.bar2")
		VK.Layout.Update("actionbars.bar2", VK.Layout.Movement("actionbars.bar2", l + 40, b, w, h), "nudge:actionbars.bar2")
	end
	local moved = Fives("fives", "detach", Nudge, "off")
	local kept = moved[3].saved.bar2
	assert(kept and kept.anchor and moved[4].saved.bar2 and moved[4].saved.bar2.x == kept.x and moved[4].saved.bar2.y == kept.y, what .. " fives cleared after bar 2 was moved: bar 2 keeps its place")
	assert(not (moved[4].saved.bar1 or {}).anchor, what .. " fives cleared after bar 2 was moved: the place Detach wrote for bar 1 is cleared")
	local function Named(VK)
		assert(VK.Profiles.SaveLayout("Raid"))
		VK.Layout.ApplyNamed(VK.Profiles.Layouts().Raid)
	end
	local named = Fives("fives", "detach", Named, "off")
	for _, key in ipairs({ "bar1", "bar2" }) do
		local was, now = named[3].saved[key] or {}, named[4].saved[key] or {}
		assert(now.anchor == was.anchor and now.x == was.x and now.y == was.y, what .. " fives cleared under another layout: " .. key .. "'s place there is unchanged")
	end
	-- Bar 2 attached to bar 1 holds the pair out of line, so Join seats the slab over the attachment. Detached from that seat,
	-- clearing the layout grows both bars to twelve at the detached places, not over the crest at the five-button ones, and
	-- the seat keeps the saved attachment from taking over.
	local function Attach(VK)
		assert(VK.Layout.Set("actionbars.bar2", "attachTo", "actionbars.bar1"))
	end
	local seat
	local function Seat(VK)
		local cfg = VK.Store.Module("ActionBars")
		seat = { held = cfg.slabSeat.bar1 ~= nil and cfg.slabSeat.bar2 ~= nil and VK.Setup.Layouts.SlabSeated("actionbars.bar2"), link = VK.Layout.Saved("actionbars.bar2").attachTo }
	end
	local seated = Fives("fives", "detach", Attach, "join", "detach", "off", Seat)
	assert(seated[4].joined, what .. " fives with bar 2 attached, joined: the slab is seated")
	assert(seated[5].saved.bar2.anchor and not seated[5].joined, what .. " fives with bar 2 attached, detached from the seat: Detach saves the drawn place")
	assert(#seated[6].buttons == 24 and seated[6].bar1.perRow == 12 and not seated[6].joined, what .. " fives cleared after a seated Detach: one detached row of twelve")
	Same(cleared[3].buttons, seated[6].buttons, px, what .. " fives cleared after a seated Detach: the bars stand where an unseated Detach puts them")
	assert(not (seated[6].saved.bar1 or {}).anchor and not (seated[6].saved.bar2 or {}).anchor, what .. " fives cleared after a seated Detach: the places Detach wrote are cleared")
	assert(seat.held and seat.link == "actionbars.bar1", what .. " fives cleared after a seated Detach: the seat holds and bar 2 keeps its attachment")
	-- Join ends a Detach session: edits made in it do not come back when a later session clears the layout.
	local function Rows(VK)
		VK.Options.Write("ActionBars", "bar1.rows", 2)
		VK.Options.Write("ActionBars", "bar1.perRow", 6)
	end
	local again = Fives("detach", Rows, "fives", "join", "detach", "off")
	assert(again[2].bar1.rows == 2, what .. " detached and rearranged: two rows")
	assert(again[6].bar1.rows == 1 and again[6].bar1.perRow == 12 and not again[6].joined, what .. " fives cleared in a later Detach: one detached row of twelve, not the earlier session's rows")
end

print("ok actionbars medallions join fives")
