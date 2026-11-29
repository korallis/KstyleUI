-- test-actionbars-medallions-join.lua: KSTY-171 part 2, the Join bars 1 and 2 in the slab switch. Detaching keeps every button and the crest where they were, at the slab's socket size, with the earlier values kept; joining restores them and seats the slab; Frames keeps its own values; a profile saved with the slab off takes the socket size once only where bar 2 covered the crest (KSTY-179).
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Buttons(ns)
	local out = {}
	for _, key in ipairs({ "bar1", "bar2" }) do
		for i = 1, 12 do out[#out + 1] = Rect(ns.bars[key].buttons[i]) end
	end
	return out
end

local function Same(a, b, px, what)
	for i = 1, #a do
		for j = 1, 4 do
			assert(math.abs(a[i][j] - b[i][j]) <= px, string.format("%s: button %d edge %d moved %.2f", what, i, j, b[i][j] - a[i][j]))
		end
	end
end

local function Overlaps(a, b)
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
	local width, height = screen[1], screen[2]
	local what = width .. "x" .. height
	local env, K, ns = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.RunTimers()
	local Slab, cfg = ns.Slab, K.Store.Module("ActionBars")
	local px = 768 / height * 1.01
	local _, _, _, _, cell, gap = K.Setup.Layouts.MedallionsGroup(K.Scale.Aspect())
	local before, size1 = Buttons(ns), cfg.bar1.size
	local crest = { Rect(Slab.hub) }
	K.Options.Write("ActionBars", "bar1.backing", true)
	env.RunTimers()

	-- Detach: nothing moves or grows, each bar wears its own plate and the crest stays where and as large as it was.
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Same(before, Buttons(ns), px, what .. " detached")
	Same(crest, { Rect(Slab.hub) }, px, what .. " detached crest")
	assert(cfg.bar1.backing == true, what .. " detached: Backing strip keeps its setting")
	K.Options.Write("ActionBars", "bar1.backing", false)
	env.RunTimers()
	assert(not Slab.frame:IsShown() and Slab.sides.bar1:IsVisible() and Slab.sides.bar2:IsVisible() and Slab.hub:IsVisible(), what .. " detached: two plates and the crest")
	for _, key in ipairs({ "bar1", "bar2" }) do
		local bar = cfg[key]
		assert(math.abs(bar.size - cell) < 1e-6 and math.abs(bar.spacing - gap) < 1e-6, what .. " detached: " .. key .. " takes the socket size and spacing")
		assert(bar.rows == 1 and bar.perRow == 12, what .. " detached: " .. key .. " keeps one row")
	end
	assert(cfg.slabPrevious.bar1.settings.size == size1, what .. " detached: the earlier size is kept")
	assert(K.Options.Row("ActionBars", "slab").label == "Join bars 1 and 2 in the slab", what .. ": the switch's label")
	assert(K.Options.Row("ActionBars", "bar1.rows").showWhen(cfg) and K.Options.Row("ActionBars", "bar1.perRow").showWhen(cfg), what .. " detached: the arrangement rows show")

	-- Rearranged while detached, then joined: the slab, its one row and the earlier values come back.
	K.Options.Write("ActionBars", "bar1.perRow", 6)
	local place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "x", place.x + 40))
	env.RunTimers()
	assert(ns.bars.bar1.buttons[7]:GetTop() < ns.bars.bar1.buttons[1]:GetTop(), what .. " detached: bar 1 wraps at 6 per row")
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(Slab.frame:IsShown() and Slab.Pair(), what .. " joined: the slab returns")
	Same(before, Buttons(ns), px, what .. " joined")
	assert(cfg.bar1.size == size1 and cfg.bar1.perRow == 12 and next(cfg.slabPrevious) == nil, what .. " joined: the kept values are back")
	assert(not K.Options.Row("ActionBars", "bar1.rows").showWhen(cfg), what .. " joined: the arrangement rows hide")

	-- Frames keeps its own values while Medallions is detached, and its edits survive a later Join.
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	local detached = Buttons(ns)
	K.Options.Write("HudStyle", "style", "frames")
	env.RunTimers()
	assert(cfg.bar1.size == size1 and cfg.bar2.spacing == ns.defaults.bar2.spacing, what .. " Frames: the bars keep their own size and spacing")
	K.Options.Write("ActionBars", "bar1.size", 40)
	K.Options.Write("HudStyle", "style", "medallions")
	env.RunTimers()
	assert(math.abs(cfg.bar1.size - cell) < 1e-6, what .. " back on Medallions: the detached size returns")
	Same(detached, Buttons(ns), px, what .. " back on Medallions")
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(cfg.bar1.size == 40 and Slab.Pair(), what .. " joined: the Frames edit stays and the slab returns")
	K.Options.Write("ActionBars", "bar1.size", size1)
	env.RunTimers()

	-- Joined bars already out of line (bar 2 nudged up) detach as they stand and Join seats them on the slab.
	place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "y", place.y + 14))
	env.RunTimers()
	assert(not Slab.Pair(), what .. ": the nudge splits the slab")
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(Slab.frame:IsShown() and Slab.Pair(), what .. " joined after a nudge: the slab is seated")
	Same(before, Buttons(ns), px, what .. " joined after a nudge")

	-- A joined slab scaled by Button size and moved detaches at its own socket size and joined places; the crest stays put.
	K.Options.Write("ActionBars", "bar1.size", 52)
	env.RunTimers()
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
		local at = K.Layout.Get(key)
		assert(K.Layout.Set(key, "x", at.x + 60))
	end
	env.RunTimers()
	assert(Slab.Pair(), what .. " scaled and moved: still joined")
	local scaled, ring = Buttons(ns), { Rect(Slab.hub) }
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Same(scaled, Buttons(ns), px, what .. " scaled, detached")
	Same(ring, { Rect(Slab.hub) }, px, what .. " scaled, detached crest")
	assert(math.abs(cfg.bar2.size - cell * 52 / ns.defaults.bar1.size) < 1e-6, what .. " scaled, detached: the socket size follows the slab's scale")
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	Same(scaled, Buttons(ns), px, what .. " scaled, joined")
	assert(cfg.bar1.size == 52, what .. " scaled, joined: the slab keeps its scale")
	K.Options.Write("ActionBars", "bar1.size", size1)
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do K.Layout.Reset(key) end
	env.RunTimers()
	Same(before, Buttons(ns), px, what .. " reset")

	-- Bar 2 dragged in while joined squeezes the crest under the Crest mover's half-size limit; detached, it stays as small as it was.
	place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "x", place.x - 90))
	env.RunTimers()
	assert(Slab.Pair() and Slab.hub:GetEffectiveScale() / K.Scale.Root():GetEffectiveScale() < 0.5, what .. " squeezed: the joined crest is under half size")
	local squeezed = { Rect(Slab.hub) }
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Same(squeezed, { Rect(Slab.hub) }, px, what .. " squeezed, detached crest")
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	K.Layout.Reset("actionbars.bar2")
	env.RunTimers()
	assert(Slab.Pair() and next(cfg.slabPrevious) == nil, what .. " squeezed, joined")
	Same(before, Buttons(ns), px, what .. " squeezed, reset")

	-- Under a specialization's named layout from the library, Join puts the places back in that layout and leaves the profile's own places alone.
	local P, own, joinedAt = K.Profiles, {}, {}
	for _, key in ipairs({ "bar1", "bar2" }) do
		own[key] = AB.CoreEnv.DeepCopy(K.Store.Layout()["medallions:actionbars." .. key])
		joinedAt[key] = K.Layout.Get("actionbars." .. key)
	end
	local function Untouched(when)
		for _, key in ipairs({ "bar1", "bar2" }) do
			local now, was = K.Store.Layout()["medallions:actionbars." .. key] or {}, own[key] or {}
			assert(now.anchor == was.anchor and now.x == was.x and now.y == was.y, what .. " " .. when .. ": the profile's own place of " .. key .. " is untouched")
		end
	end
	local function Shifted(Profiles, name, dx, rise)
		assert(Profiles.SaveLayout(name))
		local positions, spots = Profiles.Layouts()[name], {}
		for _, key in ipairs({ "bar1", "bar2" }) do
			local at, y = joinedAt[key], joinedAt[key].y + (key == "bar2" and rise or 0)
			positions["medallions:actionbars." .. key] = { anchor = at.anchor, x = at.x + dx, y = y }
			spots[key] = { x = at.x + dx, y = y }
		end
		return positions, spots
	end
	local function At(Layout, spots, when)
		for _, key in ipairs({ "bar1", "bar2" }) do
			local now = Layout.Saved("medallions:actionbars." .. key)
			assert(now and now.x == spots[key].x and now.y == spots[key].y, what .. " " .. when .. ": " .. key .. " is at the layout's own place")
		end
	end
	local raid, spots = Shifted(P, "Raid", 60, 0)
	K.Layout.ApplyNamed(raid)
	env.RunTimers()
	assert(Slab.Pair(), what .. " named layout: joined")
	local moved = Buttons(ns)
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Same(moved, Buttons(ns), px, what .. " named layout, detached")
	place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "y", place.y + 30))
	env.RunTimers()
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(Slab.frame:IsShown() and Slab.Pair(), what .. " named layout, joined: the slab returns")
	Same(moved, Buttons(ns), px, what .. " named layout, joined")
	At(K.Layout, spots, "named layout, joined")
	Untouched("named layout, joined")

	-- Detached under it with bar 2 moved, then reloaded with the same layout applied: Join still restores its places.
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "y", place.y + 30))
	env.RunTimers()
	local back, BK, bns = AB.New({ width = width, height = height, class = "WARLOCK", saved = AB.CoreEnv.DeepCopy(env.KstyleUIDB), setup = function(e) e._resolveRects = true end })
	AB.Hiding(back)
	AB.Enable(back, BK)
	back.RunTimers()
	BK.Layout.ApplyNamed(BK.Profiles.Layouts().Raid)
	back.RunTimers()
	BK.Options.Write("ActionBars", "slab", true)
	back.RunTimers()
	assert(bns.Slab.frame:IsShown() and bns.Slab.Pair(), what .. " named layout after a reload, joined: the slab returns")
	At(BK.Layout, spots, "named layout after a reload, joined")
	assert(#back._errors == 0 and BK.ErrorCount() == 0, AB.Errors(back))

	-- Then the layout deleted and saved again under the same name, out of line: Join seats the slab and leaves the new layout's places alone.
	assert(P.DeleteLayout("Raid"))
	env.RunTimers()
	local replaced, replacedAt = Shifted(P, "Raid", 120, 14)
	K.Layout.ApplyNamed(replaced)
	env.RunTimers()
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(Slab.frame:IsShown() and Slab.Pair(), what .. " same-name replacement out of line, joined: the slab is seated")
	At(K.Layout, replacedAt, "same-name replacement, joined")
	Untouched("same-name replacement, joined")
	-- Moving bar 2 in that layout ends its seat only: bar 2 stands where it was moved and bar 1, untouched, stays where it was drawn.
	local seated1 = { K.Layout.Rect("actionbars.bar1") }
	place = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Set("actionbars.bar2", "x", place.x + 8))
	env.RunTimers()
	assert(cfg.slabSeat.bar2 == nil and cfg.slabSeat.bar1 and not Slab.Pair(), what .. " seated, then bar 2 moved: bar 2's seat ends")
	Same({ seated1 }, { { K.Layout.Rect("actionbars.bar1") } }, px, what .. " seated, then bar 2 moved: bar 1 stays")
	assert(K.Layout.Get("actionbars.bar2").x == place.x + 8, what .. " seated, then bar 2 moved: bar 2 is where it was moved")
	place = K.Layout.Get("actionbars.bar1")
	assert(K.Layout.Set("actionbars.bar1", "y", place.y + 4))
	env.RunTimers()
	assert(next(cfg.slabSeat) == nil, what .. " seated, then bar 1 moved too: the seat ends")
	assert(K.Layout.Saved("medallions:actionbars.bar2").y == replacedAt.bar2.y and K.Layout.Saved("medallions:actionbars.bar1").x == replacedAt.bar1.x, what .. " seated, then bar 2 moved: the layout keeps its other places")
	K.Layout.ApplyNamed(nil, replaced)
	env.RunTimers()

	-- A profile detached under a named layout and imported on another account whose layout of that name differs, out of line and with bar 2 attached to bar 1: Join seats the slab and leaves that layout and the attachment alone.
	K.Layout.ApplyNamed(replaced)
	env.RunTimers()
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	local sharedText = assert(K.Store.Export())
	local far, FK2, fns = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
	AB.Hiding(far)
	AB.Enable(far, FK2)
	far.RunTimers()
	local theirs, theirAt = Shifted(FK2.Profiles, "Raid", 180, 14)
	assert(FK2.Store.Import(sharedText, "Moved"))
	far.RunTimers()
	assert(FK2.Profiles.Layouts()["Raid 2"], what .. ": the incoming layout takes a new name")
	FK2.Layout.ApplyNamed(theirs)
	far.RunTimers()
	assert(FK2.Layout.Set("actionbars.bar2", "attachTo", "actionbars.bar1"))
	far.RunTimers()
	assert(not fns.Slab.Pair(), what .. " imported under a same-name layout: out of line before Join")
	FK2.Options.Write("ActionBars", "slab", true)
	far.RunTimers()
	assert(fns.Slab.frame:IsShown() and fns.Slab.Pair() and next(FK2.Store.Module("ActionBars").slabSeat), what .. " imported under a same-name layout, joined: the slab is seated")
	At(FK2.Layout, theirAt, "imported under a same-name layout, joined")
	local link = FK2.Layout.Saved("actionbars.bar2")
	assert(link.attachTo == "actionbars.bar1", what .. " imported under a same-name layout, joined: bar 2 keeps its attachment")
	-- Frames ignores the Medallions seat: bar 2 stands on its saved attachment above bar 1, and the seat waits for Medallions.
	FK2.Options.Write("HudStyle", "style", "frames")
	far.RunTimers()
	local _, b1, _, h1 = FK2.Layout.Rect("actionbars.bar1")
	local _, b2 = FK2.Layout.Rect("actionbars.bar2")
	assert(math.abs(b2 - (b1 + h1 + (link.offset or 0))) <= px and next(FK2.Store.Module("ActionBars").slabSeat), what .. " seated, under Frames: bar 2 follows its attachment above bar 1")
	FK2.Options.Write("HudStyle", "style", "medallions")
	far.RunTimers()
	assert(fns.Slab.Pair(), what .. " seated, back under Medallions: the slab is seated again")
	-- Dragging the attached bar 2 while seated saves the drop through its attachment, which ends its seat and leaves the bar where the drag showed it.
	local l, b, w, h = FK2.Layout.Rect("actionbars.bar2")
	FK2.Layout.Preview("actionbars.bar2", l + 8, b + 6, w, h)
	local shown = { FK2.Layout.Rect("actionbars.bar2") }
	FK2.Layout.Update("actionbars.bar2", FK2.Layout.Movement("actionbars.bar2", l + 8, b + 6, w, h), "nudge:actionbars.bar2")
	far.RunTimers()
	assert(FK2.Store.Module("ActionBars").slabSeat.bar2 == nil and not fns.Slab.Pair(), what .. " seated with bar 2 attached, then dragged: bar 2's seat ends")
	assert(math.abs(shown[2] - (b + 6)) <= px, what .. " seated with bar 2 attached, dragged: the drag shows the drop's height")
	Same({ shown }, { { FK2.Layout.Rect("actionbars.bar2") } }, px, what .. " seated with bar 2 attached, then dragged: bar 2 stays where the drag showed it")
	assert(FK2.Layout.Saved("actionbars.bar2").attachTo == "actionbars.bar1", what .. " seated with bar 2 attached, then dragged: the attachment stays")
	-- Detached and joined again in the same layout, bar 2's attachment still holds the pair out of line: Join seats it over the attachment.
	local reach = FK2.Layout.Saved("actionbars.bar2").offset
	FK2.Options.Write("ActionBars", "slab", false)
	far.RunTimers()
	FK2.Options.Write("ActionBars", "slab", true)
	far.RunTimers()
	assert(fns.Slab.frame:IsShown() and fns.Slab.Pair() and next(FK2.Store.Module("ActionBars").slabSeat), what .. " attached pair joined in its own layout: the slab is seated")
	-- Detached from that seat with the slab scaled up, every drawn button and the crest stay where they were and bar 2 keeps its saved attachment.
	FK2.Options.Write("ActionBars", "bar1.size", 52)
	far.RunTimers()
	assert(fns.Slab.Pair(), what .. " seated attached pair, scaled")
	local drawn = Buttons(fns)
	drawn[#drawn + 1] = Rect(fns.Slab.hub)
	FK2.Options.Write("ActionBars", "slab", false)
	far.RunTimers()
	local now = Buttons(fns)
	now[#now + 1] = Rect(fns.Slab.hub)
	Same(drawn, now, px, what .. " seated attached pair, detached: the buttons and the crest stay")
	link = FK2.Layout.Saved("actionbars.bar2")
	assert(link.attachTo == "actionbars.bar1" and link.offset == reach, what .. " seated attached pair, detached: the attachment is unchanged")
	FK2.Options.Write("ActionBars", "slab", true)
	far.RunTimers()
	assert(fns.Slab.Pair(), what .. " seated attached pair, joined again")
	assert(#far._errors == 0 and FK2.ErrorCount() == 0, AB.Errors(far))

	-- Back on the profile's own layout, the profile detached under the named layout joins at its own places.
	K.Layout.ApplyNamed(nil, replaced)
	env.RunTimers()
	K.Options.Write("ActionBars", "slab", true)
	env.RunTimers()
	assert(Slab.frame:IsShown() and Slab.Pair() and next(cfg.slabPrevious) == nil, what .. " joined after the named layout cleared: the slab returns")
	Same(before, Buttons(ns), px, what .. " joined after the named layout cleared")
	Untouched("joined after the named layout cleared")
	assert(P.DeleteLayout("Raid"))
	env.RunTimers()

	-- In combat the switch waits, the slab included; nothing moves until combat ends.
	local profile = K.Store.ProfileName()
	assert(K.Store.CopyProfile(profile, "Joined"))
	env.SetCombat(true)
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	Slab.Refresh()
	assert(cfg.slabApplied == "joined" and Slab.frame:IsShown() and Slab.Pair() and #env._blocked == 0, what .. " combat: the detach waits, the slab still drawn, nothing blocked")
	-- The waiting switch belongs to its own profile: another profile chosen before combat ends stays joined.
	assert(K.Store.SetProfile("Joined"))
	env.SetCombat(false)
	env.RunTimers()
	local other = K.Store.Module("ActionBars")
	assert(other ~= cfg and other.slab == true and K.Setup.Layouts.SlabJoined(other) and other.bar1.size == size1 and Slab.frame:IsShown(), what .. ": the other profile stays joined")
	Same(before, Buttons(ns), px, what .. " other profile")
	assert(K.Store.SetProfile(profile))
	env.RunTimers()
	assert(cfg.slabApplied == "detached" and math.abs(cfg.bar1.size - cell) < 1e-6, what .. " after combat: detached")
	Same(before, Buttons(ns), px, what .. " detached after combat")

	-- A profile copy keeps its state.
	assert(K.Store.CopyProfile(profile, "Copy") and K.Store.SetProfile("Copy"))
	env.RunTimers()
	assert(cfg ~= K.Store.Module("ActionBars") and K.Store.Module("ActionBars").slabApplied == "detached" and not Slab.frame:IsShown(), what .. ": the copy stays detached")
	assert(K.Store.SetProfile(profile))
	env.RunTimers()

	-- A detached profile shared as text imports as it stands.
	local text = assert(K.Store.Export())
	local imported, why = K.Store.Import(text, "Shared")
	assert(imported, what .. ": the detached profile imports: " .. tostring(why))
	env.RunTimers()
	local shared = K.Store.Module("ActionBars")
	assert(shared ~= cfg and shared.slabApplied == "detached" and math.abs(shared.bar1.size - cell) < 1e-6 and not Slab.frame:IsShown(), what .. ": the imported profile stays detached")
	assert(K.Store.SetProfile(profile))
	env.RunTimers()
	assert(#env._errors == 0 and K.ErrorCount() == 0 and #env._blocked == 0, AB.Errors(env))

	-- Saved with the slab off before this switch: bars at their own larger size, under the crest.
	local saved = AB.CoreEnv.DeepCopy(env.KstyleUIDB)
	local bars = saved.profiles[profile].ActionBars
	bars.slab, bars.slabApplied, bars.slabPrevious = false, nil, nil
	for _, key in ipairs({ "bar1", "bar2" }) do
		bars[key].size, bars[key].spacing, bars[key].rows, bars[key].perRow = 50, 4, 1, 12
	end
	saved.layouts = {}
	local old, OK, ons = AB.New({ width = width, height = height, class = "WARLOCK", saved = AB.CoreEnv.DeepCopy(saved), setup = function(e) e._resolveRects = true end })
	AB.Hiding(old)
	AB.Enable(old, OK)
	old.RunTimers()
	local ocfg = OK.Store.Module("ActionBars")
	assert(ocfg.slabApplied == "detached" and math.abs(ocfg.bar2.size - cell) < 1e-6 and math.abs(ocfg.bar2.spacing - gap) < 1e-6, what .. " slab off before: the socket size once")
	assert(ocfg.slabPrevious.bar2.settings.size == 50, what .. " slab off before: the own size is kept")
	local hubRect = Rect(ons.Slab.hub)
	for i = 1, 12 do
		assert(not Overlaps(Rect(ons.bars.bar2.buttons[i]), hubRect) and not Overlaps(Rect(ons.bars.bar1.buttons[i]), hubRect), what .. " slab off before: slot " .. i .. " clears the crest")
	end
	OK.Options.Write("ActionBars", "bar2.size", 40)
	old.RunTimers()
	local again = AB.CoreEnv.DeepCopy(old.KstyleUIDB)
	local reload, RK = AB.New({ width = width, height = height, class = "WARLOCK", saved = again })
	AB.Enable(reload, RK)
	reload.RunTimers()
	assert(RK.Store.Module("ActionBars").bar2.size == 40, what .. " slab off before: a later edit survives a reload")
	RK.Options.Write("ActionBars", "slab", true)
	reload.RunTimers()
	assert(RK.Store.Module("ActionBars").bar1.size == 50, what .. " slab off before, joined: the own size scales the slab again")
	assert(#old._errors == 0 and OK.ErrorCount() == 0 and #reload._errors == 0 and RK.ErrorCount() == 0, AB.Errors(old) .. AB.Errors(reload))

	-- The same profile opened in combat (a reload mid-fight) waits, then takes the socket size once combat ends.
	local fight, FK = AB.New({ width = width, height = height, class = "WARLOCK", saved = AB.CoreEnv.DeepCopy(saved), setup = function(e) e._resolveRects = true e.SetCombat(true) end })
	AB.Hiding(fight)
	AB.Enable(fight, FK)
	fight.RunTimers()
	local fcfg = FK.Store.Module("ActionBars")
	assert(fcfg.slabApplied == "unset" and fcfg.bar2.size == 50, what .. " slab off before, in combat: nothing is rewritten yet")
	fight.SetCombat(false)
	fight.RunTimers()
	assert(fcfg.slabApplied == "detached" and math.abs(fcfg.bar2.size - cell) < 1e-6 and fcfg.slabPrevious.bar2.settings.size == 50, what .. " slab off before, after combat: the socket size once")
	assert(#fight._errors == 0 and FK.ErrorCount() == 0 and #fight._blocked == 0, AB.Errors(fight))

	-- Chosen in combat from a joined profile, the old profile waits too.
	local pick, PK = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
	AB.Hiding(pick)
	AB.Enable(pick, PK)
	pick.RunTimers()
	local fresh = PK.Store.ProfileName()
	assert(PK.Store.CopyProfile(fresh, "Old"))
	pick.KstyleUIDB.profiles.Old.ActionBars = AB.CoreEnv.DeepCopy(bars)
	pick.SetCombat(true)
	assert(PK.Store.SetProfile("Old"))
	pick.RunTimers()
	local pcfg = PK.Store.Module("ActionBars")
	assert(pcfg.slabApplied == "unset" and pcfg.bar2.size == 50, what .. " slab off before, chosen in combat: nothing is rewritten yet")
	pick.SetCombat(false)
	pick.RunTimers()
	assert(pcfg.slabApplied == "detached" and math.abs(pcfg.bar2.size - cell) < 1e-6, what .. " slab off before, chosen in combat: the socket size once combat ends")
	assert(#pick._errors == 0 and PK.ErrorCount() == 0 and #pick._blocked == 0, AB.Errors(pick))

	-- Saved with the slab off at a grid that clears the crest, with the crest off, with bars 1 and 2 hidden, or with only
	-- empty sockets over the crest and Show empty buttons off: nothing is rewritten.
	for _, case in ipairs({ { size = 24, crest = true }, { size = 50, crest = false }, { size = 50, crest = true, hidden = true }, { size = 50, crest = true, empty = true } }) do
		local clear = AB.CoreEnv.DeepCopy(saved)
		local cb = clear.profiles[profile].ActionBars
		cb.crest = case.crest
		if case.empty then
			for _, key in ipairs({ "bar1", "bar2" }) do cb[key].showEmpty = false end
		end
		if case.hidden then
			clear.layouts[profile] = { ["actionbars.bar1"] = { shown = "never" }, ["actionbars.bar2"] = { shown = "never" } }
		end
		for _, key in ipairs({ "bar1", "bar2" }) do cb[key].size = case.size end
		local cenv, CK, cns = AB.New({ width = width, height = height, class = "WARLOCK", saved = clear, setup = function(e) e._resolveRects = true end })
		AB.Hiding(cenv)
		AB.Enable(cenv, CK)
		cenv.RunTimers()
		local ccfg = CK.Store.Module("ActionBars")
		assert(ccfg.bar1.size == case.size and ccfg.bar2.size == case.size and ccfg.bar2.spacing == 4 and next(ccfg.slabPrevious) == nil, what .. " slab off before at " .. case.size .. ": the grid stays")
		if case.crest then
			assert(ccfg.slabApplied == "detached" and cns.Slab.Covered() == false, what .. " slab off before at " .. case.size .. ": checked once, clear of the crest")
		end
		assert(#cenv._errors == 0 and CK.ErrorCount() == 0, AB.Errors(cenv))
	end
	-- Three rows of five, staging's Extra bars layout that also sets bars 1 and 2: detaching under it keeps the ten buttons
	-- and the crest where they were (the plan's "without moving or growing them"), and the layout picked or cleared while
	-- detached is what a later Join restores, so neither restore point leaves the bars half reshaped.
	local function Shown(fns)
		local out = {}
		for _, key in ipairs({ "bar1", "bar2" }) do
			for i = 1, fns.bars[key].count do out[#out + 1] = Rect(fns.bars[key].buttons[i]) end
		end
		return out
	end
	local function Fives(...)
		local fenv, FK, fns = AB.New({ width = width, height = height, class = "WARLOCK", setup = function(e) e._resolveRects = true end })
		AB.Hiding(fenv)
		AB.Enable(fenv, FK)
		fenv.RunTimers()
		local fcfg, shots = FK.Store.Module("ActionBars"), { start = Shown(fns) }
		for _, step in ipairs({ ... }) do
			if step == "fives" or step == "off" then
				FK.Options.Write("ActionBars", "extraBarsLayout", step)
			else
				FK.Options.Write("ActionBars", "slab", step == "join")
			end
			fenv.RunTimers()
			shots[#shots + 1] = { buttons = Shown(fns), crest = { Rect(fns.Slab.hub) }, joined = fns.Slab.frame:IsShown(), bar1 = AB.CoreEnv.DeepCopy(fcfg.bar1) }
		end
		assert(#fenv._errors == 0 and FK.ErrorCount() == 0 and #fenv._blocked == 0, AB.Errors(fenv))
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
end

print("ok actionbars medallions join")
