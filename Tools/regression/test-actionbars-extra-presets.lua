-- test-actionbars-extra-presets.lua: one-shot extra-bar layouts, restoration, editing and combat on five owner screens; Three rows of five also sets bars 1 and 2 (the approved three-rows-of-five plan).
local AB = dofile("Tools/regression/actionbars_env.lua")
local C = AB.CoreEnv
local screens = { { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 }, { 3840, 2160 } }
local function Near(a, b, why) assert(math.abs(a - b) < 2, why .. ": " .. a .. " ~= " .. b) end
for _, screen in ipairs(screens) do
	local env, K, ns = AB.New({ width = screen[1], height = screen[2] })
	AB.Enable(env, K)
	local cfg, positions = K.Store.Module("ActionBars"), K.Store.Layout()
	assert(cfg.extraBarsLayout == "off" and cfg.extraBarsApplied == "off", "presets ship off")
	local option = K.Options.Row("ActionBars", "extraBarsLayout")
	assert(option and option.showWhen(cfg), "Medallions offers the preset selector")
	K.Options.Write("ActionBars", "bar4.rows", 3)
	K.Options.Write("ActionBars", "bar5.enabled", false)
	assert(K.Layout.Update("actionbars.bar4", { anchor = "TOPLEFT", x = 80, y = -200, scale = 0.8 }))
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
		assert(K.Layout.Set(key, "y", K.Layout.Get(key).y + 8))
	end
	local before4, before5 = C.DeepCopy(cfg.bar4), C.DeepCopy(cfg.bar5)
	local before1, before2 = C.DeepCopy(cfg.bar1), C.DeepCopy(cfg.bar2)
	AB.Slot(env, 9, { texture = 135807, type = "spell", id = 133 })
	local function Restored(why)
		for key, before in pairs({ bar1 = before1, bar2 = before2, bar4 = before4, bar5 = before5 }) do
			assert(C.DeepEqual(cfg[key], before), why .. ": " .. key)
		end
	end
	local original = C.DeepCopy(positions)
	local baseline = K.Layout.Get("actionbars.bar1")
	if screen[1] == 1920 then
		local saved = C.DeepCopy(env.KstyleUIDB)
		saved.profiles.Default.ActionBars.extraBarsLayout = "rows"
		local reloaded, RK, RN = AB.New({ saved = saved, combatAtLogin = true })
		AB.Enable(reloaded, RK)
		assert(RN.Config("extraBarsApplied") == "off", "a pending preset also waits when reloading in combat")
		reloaded.SetCombat(false)
		assert(RN.Config("extraBarsApplied") == "rows", "the pending login preset applies after combat")
		assert(#reloaded._blocked == 0 and #reloaded._errors == 0, AB.Errors(reloaded))
		local pending = C.DeepCopy(env.KstyleUIDB)
		pending.profiles.Default.ActionBars.extraBarsLayout = "fives"
		local cold, CK, CN = AB.New({ saved = pending })
		AB.Enable(cold, CK)
		assert(CN.Config("extraBarsApplied") == "fives" and CN.Config("bar1").buttons == 5, "a pending Three rows of five applies at an out-of-combat login")
		for i, key in ipairs({ "bar4", "bar5" }) do
			local bar, base = CN.bars[key], CN.bars[i == 1 and "bar1" or "bar2"]
			assert(CN.Slab.joined[key], "a pending Three rows of five at login joins " .. key .. " above its moved main bar")
			Near(bar.holder:GetLeft(), base.holder:GetLeft(), "a pending Three rows of five at login aligns " .. key)
		end
		assert(#cold._blocked == 0 and #cold._errors == 0 and CK.ErrorCount() == 0, AB.Errors(cold))
	end
	for _, kind in ipairs({ "rows", "beside", "fives" }) do
		K.Options.Write("ActionBars", "extraBarsLayout", kind)
		local main = K.Setup.Layouts.ExtraBarsMain(kind, K.Scale.Aspect())
		assert((main ~= nil) == (kind == "fives"), kind .. ": only Three rows of five sets bars 1 and 2")
		if main then
			local size = K.Scale.Aspect() == "16:9" and 64 or 50
			for _, key in ipairs({ "bar1", "bar2" }) do
				assert(cfg[key].buttons == 5 and cfg[key].rows == 1 and cfg[key].perRow == 5 and cfg[key].size == size, "fives sets " .. key .. " to five buttons at orb height " .. size)
				assert(ns.bars[key].count == 5 and not AB.Button(ns, key, 6):IsShown(), "fives hides " .. key .. "'s buttons 6 to 12")
			end
			assert(env._game.slots[9] and env._game.slots[9].id == 133, "fives keeps the spell in a hidden slot")
			local _, _, drawn = K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), "actionbars.bar1", nil, "medallions")
			Near(cfg.bar4.size, drawn, "bars 4 and 5 match the drawn size of bars 1 and 2")
		end
		for _, key in ipairs({ "bar4", "bar5" }) do
			local expected = K.Setup.Layouts.ExtraBarsPreset(kind, K.Scale.Aspect())
			for field, value in pairs(expected) do assert(cfg[key][field] == value, kind .. " writes " .. key .. "." .. field) end
			local bar, base = ns.bars[key], ns.bars[key == "bar4" and "bar1" or "bar2"]
			assert(bar.count == expected.buttons and bar.header:IsShown(), "preset enables both bars")
			assert(math.abs(bar.holder:GetScale() - 1) < 1e-6, "preset resets layout scale")
			if kind ~= "beside" then
				assert(ns.Slab.joined[key], "the upper row joins the slab")
				Near(bar.holder:GetLeft(), base.holder:GetLeft(), "rows align")
				Near(bar.holder:GetBottom() - base.holder:GetTop(), expected.spacing, "slab socket gap")
			else
				assert(ns.Slab.sides[key]:IsShown(), "beside bars use the slab plate builder")
				Near(ns.Slab.sides[key]:GetTop(), ns.Slab.frame:GetTop(), "beside plates align at their tops")
			end
		end
		assert(K.Layout.Get("actionbars.bar1").y == baseline.y, "main bars keep their baseline")
		if kind ~= "beside" then
			Near(select(2, ns.Slab.hub:GetCenter()), (ns.bars.bar1.holder:GetBottom() + ns.bars.bar4.holder:GetTop()) / 2, "crest centres across every row")
			Near(ns.Slab.frame:GetTop() - ns.bars.bar4.holder:GetTop(), K.Setup.Layouts.MEDALLIONS_SLAB.pad, "the plate covers the top row")
		end
		local schema = K.Options.Row("ActionBars", "bar4.rows")
		cfg.editBar = "bar4"
		assert(schema.showWhen(cfg), "preset bars keep row controls")
		K.Options.Write("ActionBars", "bar4.buttons", 4)
		K.Options.Write("ActionBars", "bar4.rows", 4)
		K.Options.Write("ActionBars", "bar4.size", 24)
		assert(K.Layout.Update("actionbars.bar4", { anchor = "TOPLEFT", x = 600, y = -250, scale = 1.2 }))
		K.Callbacks.Fire("ProfileChanged")
		K.Callbacks.Fire("ScaleChanged")
		assert(cfg.bar4.rows == 4 and cfg.bar4.buttons == 4 and cfg.bar4.size == 24, "refreshes preserve edits")
		assert(K.Layout.Get("actionbars.bar4").x == 600 and K.Layout.Get("actionbars.bar4").scale == 1.2, "position and scale edits stick")
		assert(ns.Slab.sides.bar4:IsShown(), "a moved or reshaped row gets its own slab")
		if screen[1] == 1920 then
			local reloaded, RK, RN = AB.New({ saved = C.DeepCopy(env.KstyleUIDB) })
			AB.Enable(reloaded, RK)
			assert(RN.Config("bar4").rows == 4 and RK.Layout.Get("actionbars.bar4").x == 600, "reload preserves the player's edits")
			RK.Options.Write("ActionBars", "extraBarsLayout", "off")
			assert(C.DeepEqual(RN.Config("bar4"), before4) and C.DeepEqual(RN.Config("bar1"), before1), "the original snapshot survives reload")
			assert(#reloaded._errors == 0 and #reloaded._blocked == 0, AB.Errors(reloaded))
		end
		K.Options.Write("ActionBars", "extraBarsLayout", "off")
		Restored("Off restores every previous bar setting")
		assert(C.DeepEqual(positions, original), "Off restores the raw saved positions exactly")
	end
	local width = ns.bars.bar4.holder:GetWidth()
	env.SetCombat(true)
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	K.Options.Write("ActionBars", "extraBarsLayout", "beside")
	assert(cfg.extraBarsApplied == "off" and ns.bars.bar4.holder:GetWidth() == width, "combat keeps the current bars")
	env.SetCombat(false)
	assert(cfg.extraBarsApplied == "beside" and cfg.bar4.buttons == 8, "combat end applies the last request")
	env.SetCombat(true)
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	assert(cfg.extraBarsApplied == "beside", "Off also waits for combat")
	env.SetCombat(false)
	assert(C.DeepEqual(cfg.bar4, before4), "queued Off restores the original snapshot")
	local chat = env.CreateFrame("Frame", nil, K.Scale.Root())
	chat:SetSize(442, 186)
	K.Layout.Register(chat, "chat.main", K.Setup.Layouts.Default("chat.main"), { module = "Chat" })
	K.Options.Write("ActionBars", "extraBarsLayout", "beside")
	local chatY = K.Layout.Get("chat.main").y
	assert(K.Layout.Set("chat.main", "x", 20))
	assert(K.Layout.Get("chat.main").y == chatY, "editing default chat x keeps its current y")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	K.Layout.Update("chat.main", { anchor = "BOTTOMLEFT", x = 18, y = 18 })
	local savedChat = C.DeepCopy(positions["chat.main"])
	K.Options.Write("ActionBars", "extraBarsLayout", "beside")
	assert(C.DeepEqual(positions["chat.main"], savedChat), "D preserves saved chat positions")
	assert(K.Layout.Set("chat.main", "x", 20))
	assert(positions["chat.main"].x == 20 and not positions["medallions:chat.main"], "chat edits keep the usual position scope")
	local x, y, w, h = K.Layout.Rect("actionbars.bar4")
	local cx, cy, cw, ch = K.Layout.Rect("chat.main")
	local pad = K.Setup.Layouts.MEDALLIONS_SLAB.pad
	assert(x + w + pad <= cx or cx + cw <= x - pad or y + h + pad <= cy or cy + ch <= y - pad, "D moves its left bar clear of saved chat")
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	assert(C.DeepEqual(cfg.bar4, before4) and C.DeepEqual(cfg.bar5, before5), "switching C and D keeps the original restore point")
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	K.Options.Write("ActionBars", "extraBarsLayout", "fives")
	K.Options.Write("ActionBars", "bar1.size", 40)
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	assert(C.DeepEqual(cfg.bar1, before1) and C.DeepEqual(cfg.bar2, before2), "leaving Three rows of five for another choice restores bars 1 and 2")
	assert(ns.Slab.joined.bar4 and ns.Slab.joined.bar5, "the rows choice joins again after five")
	env.SetCombat(true)
	K.Options.Write("ActionBars", "extraBarsLayout", "fives")
	assert(cfg.extraBarsApplied == "rows" and cfg.bar1.buttons == before1.buttons, "Three rows of five waits for combat to end")
	env.SetCombat(false)
	assert(cfg.extraBarsApplied == "fives" and cfg.bar1.buttons == 5, "combat end applies Three rows of five")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	Restored("rows, five, then Off keeps the restore point taken before any choice")
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do assert(K.Layout.Set(key, "scale", 0.8)) end
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	local hub, lower, upper = ns.Slab.hub, ns.bars.bar1.holder, ns.bars.bar4.holder
	Near(select(2, hub:GetCenter()) * hub:GetEffectiveScale(), (lower:GetBottom() * lower:GetEffectiveScale() + upper:GetTop() * upper:GetEffectiveScale()) / 2, "crest centres across saved scaled rows")
	local rowsRise = upper:GetBottom() * upper:GetEffectiveScale() - lower:GetTop() * lower:GetEffectiveScale()
	local rowsGap = K.Setup.Layouts.ExtraBarsPreset("rows", K.Scale.Aspect()).spacing * K.Scale.Root():GetEffectiveScale()
	assert(math.abs(rowsRise - rowsGap) < 0.25, "Two rows on the slab keeps its unscaled socket gap over bars scaled to 0.8: " .. rowsRise .. " ~= " .. rowsGap)
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	local named = {
		["actionbars.bar4"] = { anchor = "TOPLEFT", x = 300, y = -300 }, ["medallions:actionbars.bar4"] = { anchor = "TOPLEFT", x = 310, y = -310 },
		["actionbars.bar5"] = { anchor = "TOPRIGHT", x = -300, y = -300 },
	}
	local namedCopy = C.DeepCopy(named)
	K.Layout.ApplyNamed(named)
	K.Options.Write("ActionBars", "extraBarsLayout", "fives")
	assert(C.DeepEqual(named, namedCopy), "Three rows of five leaves a saved named layout's positions alone")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	assert(C.DeepEqual(named, namedCopy), "Off leaves a saved named layout's positions alone")
	K.Layout.ApplyNamed(nil, named)
	local lowered = {}
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2" }) do
		local at = K.Layout.Get(key)
		lowered["medallions:" .. key] = { anchor = at.anchor, x = at.x + (key == "actionbars.bar1" and -40 or 40), y = at.y + 30 }
	end
	local loweredCopy = C.DeepCopy(lowered)
	K.Layout.ApplyNamed(lowered)
	K.Options.Write("ActionBars", "extraBarsLayout", "fives")
	for i, key in ipairs({ "bar4", "bar5" }) do
		local bar, base = ns.bars[key], ns.bars[i == 1 and "bar1" or "bar2"]
		local k, kb = bar.holder:GetEffectiveScale(), base.holder:GetEffectiveScale()
		assert(ns.Slab.joined[key], "a named layout that moves only bars 1 and 2: Three rows of five joins " .. key)
		Near(bar.holder:GetLeft() * k, base.holder:GetLeft() * kb, "a named layout that moves only bars 1 and 2: " .. key .. " aligns with its moved main bar")
	end
	assert(C.DeepEqual(lowered, loweredCopy), "Three rows of five leaves a named layout of moved main bars alone")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	Restored("Off after a named layout of moved main bars")
	assert(C.DeepEqual(lowered, loweredCopy), "Off leaves a named layout of moved main bars alone")
	K.Layout.ApplyNamed(nil, lowered)
	local offered = {}
	for _, choice in ipairs(option.options()) do offered[choice.value] = true end
	assert(offered.fives, "the selector offers Three rows of five")
	local unfived = C.DeepCopy(positions)
	K.Options.Write("ActionBars", "extraBarsLayout", "fives")
	local label = "Three rows of five over moved bars scaled to 0.8 at " .. screen[1] .. "x" .. screen[2]
	local _, _, _, _, cell, socketGap = K.Setup.Layouts.MedallionsGroup(K.Scale.Aspect())
	local orb = K.Scale.Aspect() == "16:9" and 64 or 50
	for i, key in ipairs({ "bar4", "bar5" }) do
		local c, bar, base = cfg[key], ns.bars[key], ns.bars[i == 1 and "bar1" or "bar2"]
		assert(c.buttons == 10 and c.rows == 2 and c.perRow == 5 and c.growth == "RIGHTUP" and c.orientation == "HORIZONTAL", label .. ": " .. key .. " holds two rows of five growing up")
		Near(c.size, cell * orb / 45.125, label .. ": " .. key .. " buttons match the orb-height socket")
		assert(ns.Slab.joined[key], label .. ": " .. key .. " joins its main bar")
		local k, kb = bar.holder:GetEffectiveScale(), base.holder:GetEffectiveScale()
		Near(bar.holder:GetLeft() * k, base.holder:GetLeft() * kb, label .. ": " .. key .. " aligns with its main bar")
		local rise, want = bar.holder:GetBottom() * k - base.holder:GetTop() * kb, socketGap * orb / 45.125 * kb
		assert(math.abs(rise - want) < 0.25 * kb, label .. ": " .. key .. " sits one scaled socket gap above its main bar: " .. rise .. " ~= " .. want)
	end
	upper = ns.bars.bar4.holder
	Near(select(2, hub:GetCenter()) * hub:GetEffectiveScale(), (lower:GetBottom() * lower:GetEffectiveScale() + upper:GetTop() * upper:GetEffectiveScale()) / 2, label .. ": the crest centres across the three rows")
	if screen[1] == 3440 then
		local reloaded, RK, RN = AB.New({ width = screen[1], height = screen[2], saved = C.DeepCopy(env.KstyleUIDB) })
		AB.Enable(reloaded, RK)
		assert(RN.Config("extraBarsApplied") == "fives", label .. ": the choice survives a reload")
		reloaded.SetCombat(true)
		RK.Options.Write("ActionBars", "extraBarsLayout", "off")
		assert(RN.Config("extraBarsApplied") == "fives", label .. ": Off waits for combat after a reload")
		reloaded.SetCombat(false)
		for key, before in pairs({ bar1 = before1, bar2 = before2, bar4 = before4, bar5 = before5 }) do
			assert(C.DeepEqual(RN.Config(key), before), label .. ": queued Off after a reload restores " .. key)
		end
		assert(C.DeepEqual(RK.Store.Layout(), unfived), label .. ": queued Off after a reload restores the raw saved positions")
		assert(#reloaded._errors == 0 and #reloaded._blocked == 0, AB.Errors(reloaded))
	end
	assert(K.Layout.Enter(), label .. ": Layout Mode opens")
	local Mode, overlay = K.Layout.Mode, K.Layout.Mode.Overlay()
	local function Cursor(px, py)
		local k = K.Scale.Root():GetEffectiveScale()
		env._cursor = { (px + K.Scale.Origin()) * k, py * k }
	end
	assert(K.Layout.Update("actionbars.bar4", { link = { point = "BOTTOM", target = "TOP" } }), label .. ": a point link on bar4 saves without a target of its own")
	local l4, b4, w4, h4 = K.Layout.Rect("actionbars.bar4")
	local plate = Mode.Plate("actionbars.bar4")
	Cursor(l4 + w4 / 2, b4 + h4 / 2)
	plate:GetScript("OnDragStart")(plate, "LeftButton")
	Cursor(l4 + w4 / 2 - 150, b4 + h4 / 2 + 40)
	overlay:GetScript("OnUpdate")(overlay, 0.016)
	plate:GetScript("OnDragStop")(plate)
	local dl, db = K.Layout.Rect("actionbars.bar4")
	assert(dl < l4 - 100 and db > b4 + 20, label .. ": dragging bar4 in Layout Mode moves it sideways and up, from " .. l4 .. ", " .. b4 .. " to " .. dl .. ", " .. db)
	assert(K.Layout.Get("actionbars.bar4").attachTo == "" and positions["medallions:actionbars.bar4"].anchor, label .. ": the dragged bar4 keeps its own position instead of the preset's link")
	assert(not ns.Slab.joined.bar4, label .. ": the dragged bar4 leaves the slab")
	local l5, b5 = K.Layout.Rect("actionbars.bar5")
	Mode.Select("actionbars.bar5")
	overlay:GetScript("OnKeyDown")(overlay, "RIGHT")
	local nl, nb = K.Layout.Rect("actionbars.bar5")
	assert(nl > l5 and math.abs(nb - b5) < 0.01, label .. ": a nudge moves bar5 sideways, from " .. l5 .. " to " .. nl)
	assert(K.Layout.Get("actionbars.bar5").attachTo == "" and positions["medallions:actionbars.bar5"].anchor, label .. ": the nudged bar5 keeps its own position instead of the preset's link")
	Mode.Select(nil)
	K.Layout.Exit()
	env.SetCombat(true)
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	assert(cfg.extraBarsApplied == "fives", label .. ": Off waits for combat")
	env.SetCombat(false)
	Restored(label .. ": queued Off restores the bar")
	assert(C.DeepEqual(positions, unfived), label .. ": queued Off restores the raw saved positions")
	local resource = env.CreateFrame("Frame", nil, K.Scale.Root())
	resource:SetSize(120, 14)
	K.Layout.Register(resource, "unitframes.resource", K.Setup.Layouts.Default("unitframes.resource"))
	K.Layout.Update("unitframes.resource", { anchor = "BOTTOM", x = 40, y = 460 })
	local savedResource = C.DeepCopy(positions["unitframes.resource"])
	K.Options.Write("ActionBars", "extraBarsLayout", "rows")
	assert(K.Layout.Get("unitframes.resource").y == 460 and not positions["medallions:unitframes.resource"], "C preserves a saved class-resource position and its scope")
	K.Options.Write("ActionBars", "extraBarsLayout", "off")
	assert(C.DeepEqual(positions["unitframes.resource"], savedResource), "Off preserves the saved class-resource position")
	K.Options.Write("HudStyle", "style", "frames")
	assert(not option.showWhen(cfg), "Frames hides this option")
	assert(#env._blocked == 0 and #env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env) .. table.concat(env._blocked, ", "))
	collectgarbage("collect")
end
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
print("ok extra bar presets: settings, editing, restoration and combat on five screens")
