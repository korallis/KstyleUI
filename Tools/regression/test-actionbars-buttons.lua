-- test-actionbars-buttons.lua: the action buttons' states: icons, cooldowns, charges, counts, procs, usable and range shading, empty slots, drag and drop, tooltips, texts, accent, fade, the pet and stance bars and the preview.
local AB = dofile("Tools/regression/actionbars_env.lua")
local W = AB.W

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6
end

local function new(opts)
	local env, K, ns = AB.New(opts)
	AB.Enable(env, K)
	return env, K, ns
end

do
	local env, _, ns = new()
	AB.Slot(env, 2, { texture = 10, type = "spell", id = 500 })
	local button = AB.Button(ns, "bar1", 2)
	env._game.slots[2].texture = 20
	env.FireEvent("SPELL_UPDATE_ICON", 500)
	assert(W.LastCall(button.icon, "SetTexture")[1] == 20, "spell icon updates refresh action buttons regardless of slot")
end

-- The icon texture takes the action's texture file ID as the game gives it (the icon pack replaces the file the
-- client loads for it); an empty slot clears the icon.
do
	local env, K, ns = new()
	assert(K.Icons == nil, "there is no icon service to go through")
	AB.Slot(env, 2, { texture = 136048, type = "spell", id = 5 })
	local b = AB.Button(ns, "bar1", 2)
	assert(W.LastCall(b.icon, "SetTexture")[1] == 136048, "the file ID goes straight to the texture")
	AB.Slot(env, 2, nil)
	assert(W.LastCall(b.icon, "SetTexture")[1] == nil, "an empty slot shows no icon")
	assert(#env._errors == 0, AB.Errors(env))
end

-- The global cooldown alone never dims an icon or greys its rim: the module reads isOnGCD and tells the button.
-- The interface accent makes the rim's resting colour distinct from the cooldown grey.
do
	local env, K, ns = new()
	K.Options.Write("ActionBars", "accent", "theme")
	local cooldown = { name = "cd" }
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 1, cooldown = cooldown })
	local gcd = true
	env.C_ActionBar.GetActionCooldown = function()
		return { isOnGCD = gcd }
	end
	local b = AB.Button(ns, "bar1", 1)
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(W.LastCall(b.cooldown, "SetCooldownFromDurationObject")[1] == cooldown, "the swipe runs for the GCD")
	b.cooldown:Show()
	b.cooldown:GetScript("OnShow")(b.cooldown)
	local rr, rg, rb = K.Widgets.MixTokens("accent", 1, "textHover", 1, 0.15)
	assert(b.icon:GetVertexColor() == 1 and W.SameColor(b.chrome.rim[5], rr, rg, rb, 1), "the icon stays bright and the rim on the accent during the GCD")
	gcd = false
	env.FireEvent("ACTIONBAR_UPDATE_COOLDOWN")
	assert(b.realCooldown == false, "non-spell cooldown events preserve the last trustworthy GCD state")
	env._game.slots[1].texture = 2
	env.FireEvent("SPELL_UPDATE_ICON", 1)
	assert(b.realCooldown == false, "an icon refresh does not trust a stale GCD value")
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(W.Near(b.icon:GetVertexColor(), 0.65) and W.SameRGB(b.chrome.rim[5], K.Tokens.Color("text")), "a real cooldown dims the icon once and greys the rim")
	-- Forever trusts isOnGCD only in response to SPELL_UPDATE_COOLDOWN, so that event refreshes the classification too.
	gcd = true
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	assert(b.icon:GetVertexColor() == 1 and W.SameColor(b.chrome.rim[5], rr, rg, rb, 1), "the spell cooldown event re-reads isOnGCD and brightens a GCD-only button")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Cooldowns come from duration objects; charges add a recharge edge; counts and charges show as text.
do
	local env, _, ns = new()
	local cooldown, recharge = { name = "cd" }, { name = "charge" }
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 1, cooldown = cooldown, count = "2", charges = { maxCharges = 2, currentCharges = 1, isActive = true }, chargeDuration = recharge })
	local b = AB.Button(ns, "bar1", 1)
	assert(W.LastCall(b.cooldown, "SetCooldownFromDurationObject")[1] == cooldown, "the cooldown sweep uses the duration object")
	assert(b.chargeCooldown and W.LastCall(b.chargeCooldown, "SetCooldownFromDurationObject")[1] == recharge, "a recharging charge gets the edge")
	assert(b.count:GetText() == "2", "the charge count")
	env._game.slots[1].charges = { maxCharges = 2, currentCharges = 2, isActive = false }
	env._game.slots[1].count = env.Secret("2")
	env.FireEvent("SPELL_UPDATE_CHARGES")
	env.FireEvent("ACTIONBAR_UPDATE_COOLDOWN")
	assert(#W.Calls(b.chargeCooldown, "Clear") >= 1, "full charges clear the edge")
	assert(env.issecretvalue(b.count:GetText()), "a secret count reaches the text untouched")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Proc glows follow SPELL_ACTIVATION_OVERLAY_GLOW_SHOW and HIDE for spells and spell macros.
do
	local env, _, ns = new()
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 100 })
	AB.Slot(env, 2, { texture = 2, type = "macro", id = 100, subType = "spell", text = "Burst" })
	AB.Slot(env, 3, { texture = 3, type = "spell", id = 200 })
	local b1, b2, b3 = AB.Button(ns, "bar1", 1), AB.Button(ns, "bar1", 2), AB.Button(ns, "bar1", 3)
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 100)
	assert(b1.proc and b2.proc and not b3.proc, "both buttons of spell 100 glow")
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 100)
	assert(not b1.proc and not b2.proc)
	env._game.procs[200] = true
	AB.Slot(env, 3, { texture = 3, type = "spell", id = 200 })
	assert(b3.proc, "a proc already running shows when the button updates")
	env.FireEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", env.Secret(100))
	assert(#env._errors == 0, AB.Errors(env))
end

-- Usable and range shading: unusable greys out, lacking power tints, out of range tints; secrets never compare.
do
	local env, K, ns = new()
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 1, usable = false })
	local b = AB.Button(ns, "bar1", 1)
	assert(b.usable == false and W.LastCall(b.icon, "SetDesaturated")[1] == true, "an unusable action is greyed")
	env._game.slots[1].usable, env._game.slots[1].noMana = false, true
	env.FireEvent("ACTION_USABLE_CHANGED", { { slot = 1, usable = false, noMana = true } })
	local power = K.Options.Read("ActionBars", "powerColor")
	assert(b.usable and near(b.tint[1], power.r) and near(b.tint[3], power.b), "lacking power tints with the power colour")
	env.FireEvent("ACTION_RANGE_CHECK_UPDATE", 1, false, true)
	local range = K.Options.Read("ActionBars", "rangeColor")
	assert(near(b.tint[1], range.r) and near(b.tint[2], range.g), "out of range tints with the range colour")
	env.FireEvent("ACTION_RANGE_CHECK_UPDATE", 1, true, true)
	env.FireEvent("ACTION_USABLE_CHANGED", { { slot = 1, usable = true, noMana = false } })
	assert(b.usable and near(b.tint[1], 1) and near(b.tint[2], 1), "in range and usable is untinted")
	env.FireEvent("ACTION_RANGE_CHECK_UPDATE", 1, env.Secret(false), env.Secret(true))
	env.FireEvent("ACTION_USABLE_CHANGED", { { slot = 1, usable = env.Secret(true), noMana = env.Secret(false) } })
	assert(env._game.rangeChecks[1] and env._game.rangeChecks[1] > 0, "range checks are on for shown slots")
	assert(#env._errors == 0, AB.Errors(env))
end

-- The current and auto-repeating actions are selected.
do
	local env, _, ns = new()
	AB.Slot(env, 4, { texture = 4, type = "spell", id = 4, current = true })
	local b = AB.Button(ns, "bar1", 4)
	assert(b.selected, "the current action is selected")
	env._game.slots[4].current = false
	env.FireEvent("ACTIONBAR_UPDATE_STATE")
	assert(not b.selected)
end

-- Empty buttons: visible quiet sockets by default; hidden by alpha when switched off; every slot shows in full
-- while an action is dragged; an occupied slot is always in full.
do
	local env, K, ns = new()
	local b = AB.Button(ns, "bar1", 2)
	assert(b:GetAlpha() == 0.4, "an empty slot keeps its quiet socket visible")
	K.Widgets.Hover(b, true)
	AB.W.Settle(env)
	assert(b:GetAlpha() == 0.4, "hovering a quiet socket keeps it visible, got " .. tostring(b:GetAlpha()))
	K.Widgets.Hover(b, false)
	AB.W.Settle(env)
	assert(b:GetAlpha() == 0.4, "leaving an empty slot keeps the socket visible")
	env.FireEvent("ACTIONBAR_SHOWGRID")
	assert(b:GetAlpha() == 1, "dragging an action shows every empty slot in full")
	env.FireEvent("ACTIONBAR_HIDEGRID")
	assert(b:GetAlpha() == 0.4, "the drag ends and the empty socket stays visible")
	AB.Slot(env, 2, { texture = 136048, type = "spell", id = 5 })
	assert(b:GetAlpha() == 1, "an occupied slot is in full")
	K.Widgets.Hover(b, true)
	AB.W.Settle(env)
	K.Widgets.Hover(b, false)
	AB.W.Settle(env)
	assert(b:GetAlpha() == 1, "and stays in full after a hover")
end

-- Under Frames an empty slot is a full-strength tile, and the stance bar stands in three rows of four.
do
	local env, K, ns = new({ setup = function(e)
		e._game.forms = { { texture = 132349, spellID = 2457, isActive = true }, { texture = 132341, spellID = 71 } }
	end })
	K.Options.Write("HudStyle", "style", "frames")
	local b = AB.Button(ns, "bar1", 2)
	assert(b:GetAlpha() == 1, "Frames keeps an empty slot's tile at full opacity")
	K.Widgets.Hover(b, true)
	AB.W.Settle(env)
	assert(b:GetAlpha() == 1, "hovering an empty Frames tile keeps it in full")
	local bar = ns.bars.stance
	assert(near(bar.holder:GetWidth(), 4 * 30 + 3 * 3) and near(bar.holder:GetHeight(), 30), "three rows of four keep a full row's width, the two forms on one row")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Five known forms on a 10-button stance bar (the per-bar Buttons per row plan): Down columns first keeps the chosen
-- 5 rows with the full two-column width; Along rows first keeps 2 per row in 3 rows as before.
do
	local env, K, ns = new({ setup = function(e)
		e._game.forms = {}
		for i = 1, 5 do e._game.forms[i] = { texture = 132349, spellID = 2457 + i } end
	end })
	K.Options.Write("HudStyle", "style", "frames")
	for _, write in ipairs({ { "buttons", 10 }, { "spacing", 3 }, { "orientation", "VERTICAL" }, { "growth", "RIGHTDOWN" }, { "rows", 5 } }) do
		K.Options.Write("ActionBars", "stance." .. write[1], write[2])
	end
	AB.W.Settle(env)
	local bar = ns.bars.stance
	local cfg = ns.Config("stance")
	local pitch = cfg.size + 3
	assert(cfg.rows == 5 and cfg.perRow == 2, "Rows 5 on 10 buttons follows to 2 per row")
	assert(near(bar.holder:GetWidth(), pitch + cfg.size) and near(bar.holder:GetHeight(), 4 * pitch + cfg.size), "two columns of five rows")
	local first = bar.buttons[1]
	for i = 2, 5 do
		local b = bar.buttons[i]
		assert(near(b:GetLeft(), first:GetLeft()) and near(first:GetTop() - b:GetTop(), (i - 1) * pitch), "form " .. i .. " stays in the first column, row " .. i)
	end
	K.Options.Write("ActionBars", "stance.orientation", "HORIZONTAL")
	AB.W.Settle(env)
	assert(near(bar.buttons[3]:GetLeft(), first:GetLeft()) and near(first:GetTop() - bar.buttons[3]:GetTop(), pitch), "along rows first, form 3 starts the second row")
	assert(near(first:GetTop() - bar.buttons[5]:GetTop(), 2 * pitch), "and form 5 the third")
	assert(#env._errors == 0, AB.Errors(env))
end

-- With no forms known, a stance bar down columns first keeps one cell of height, as it did before Buttons per row.
do
	local env, K, ns = new()
	K.Options.Write("HudStyle", "style", "frames")
	for _, write in ipairs({ { "buttons", 10 }, { "spacing", 3 }, { "orientation", "VERTICAL" }, { "rows", 5 } }) do
		K.Options.Write("ActionBars", "stance." .. write[1], write[2])
	end
	AB.W.Settle(env)
	local cfg = ns.Config("stance")
	assert(near(ns.bars.stance.holder:GetHeight(), cfg.size), "no forms keep one row: " .. ns.bars.stance.holder:GetHeight())
	assert(#env._errors == 0, AB.Errors(env))
end

-- Empty buttons hidden by the setting stay hidden under the pointer, and show while dragging.
do
	local env, K, ns = new()
	K.Options.Write("ActionBars", "slab", false)
	local b = AB.Button(ns, "bar1", 5)
	assert(W.LastCall(b, "SetAlpha")[1] == 0.4, "empty sockets remain visible by default")
	K.Options.Write("ActionBars", "bar1.showEmpty", false)
	assert(W.LastCall(b, "SetAlpha")[1] == 0, "hidden empty buttons fade to nothing, which works in combat")
	env.FireEvent("ACTIONBAR_SHOWGRID")
	assert(W.LastCall(b, "SetAlpha")[1] == 1, "a dragged action shows every slot")
	env.FireEvent("ACTIONBAR_HIDEGRID")
	assert(W.LastCall(b, "SetAlpha")[1] == 0)
	K.Widgets.Hover(b, true)
	AB.W.Settle(env)
	assert(b:GetAlpha() == 0, "a hidden empty slot stays hidden under the pointer")
end

-- Bars 4 and 5 (the right rail, KSTY-34): an empty slot draws nothing at rest, a filled one always draws, and an
-- empty one shows while an action is dragged and in Layout Mode. The centre bars keep their empty tiles. Only alpha
-- changes, which works in combat.
do
	local env, K, ns = new()
	AB.Slot(env, ns.Slot(1, 1), nil)
	local empty, other = AB.Button(ns, "bar4", 2), AB.Button(ns, "bar5", 2)
	local filled = AB.Button(ns, "bar4", 1)
	AB.Slot(env, filled.slot, { texture = 136048, type = "spell", id = 5 })
	env.FireEvent("ACTIONBAR_SLOT_CHANGED", filled.slot)
	local centre = AB.Button(ns, "bar1", 2)
	assert(ns.Config("bar4").showEmpty == false and ns.Config("bar5").showEmpty == false, "the rail bars start with their empty slots hidden")
	assert(empty:GetAlpha() == 0 and other:GetAlpha() == 0, "an empty slot in the rail draws nothing at rest")
	assert(filled:GetAlpha() == 1, "a filled slot in the rail always draws")
	assert(centre:GetAlpha() == 0.4, "bar 1 keeps its empty socket, quiet")
	-- KSTY-60 item 7: the rail bars grow up from the rail's foot, so the first slots (the ones a player fills first)
	-- stand on the readout beside the micro menu instead of floating at mid-height under the story cards.
	assert(ns.Config("bar6").growth == "RIGHTUP", "bar 6, the third rail column, grows up from its foot too")
	for _, bar in ipairs({ "bar4", "bar5" }) do
		assert(ns.Config(bar).growth == "RIGHTUP", bar .. " grows up from its foot")
		local lowest
		for i = 1, 12 do
			local _, _, _, _, y = AB.Button(ns, bar, i):GetPoint(1)
			assert(lowest == nil or y > lowest, bar .. ": slot " .. i .. " stands over slot " .. (i - 1))
			lowest = y
		end
		local height = ns.bars[bar].header:GetHeight()
		local _, _, _, _, first = AB.Button(ns, bar, 1):GetPoint(1)
		assert(math.abs(-first + AB.Button(ns, bar, 1):GetHeight() - height) < 1e-6, bar .. ": its first slot stands on the bar's foot")
	end
	env.FireEvent("ACTIONBAR_SHOWGRID")
	assert(empty:GetAlpha() == 1 and other:GetAlpha() == 1, "dragging an action onto the bars shows the rail's empty slots")
	env.FireEvent("ACTIONBAR_HIDEGRID")
	assert(empty:GetAlpha() == 0 and filled:GetAlpha() == 1, "dropping hides them again")
	assert(K.Layout.Enter() == true and K.Layout.IsActive(), "Layout Mode opens")
	assert(empty:GetAlpha() == 1 and other:GetAlpha() == 1, "Layout Mode shows the rail's empty slots")
	K.Layout.Exit(true)
	assert(empty:GetAlpha() == 0 and other:GetAlpha() == 0 and filled:GetAlpha() == 1, "leaving Layout Mode hides them again")
	K.Options.Write("ActionBars", "bar4.showEmpty", true)
	assert(empty:GetAlpha() == 0.4, "the setting still brings the empty slots back, as quiet sockets")
	K.Options.Write("ActionBars", "bar4.showEmpty", false)
	assert(K.Layout.Enter() and empty:GetAlpha() == 1, "Layout Mode opens again")
	assert(K.Store.CopyProfile(K.Store.ProfileName(), "Other") and K.Store.SetProfile("Other") and ns.running, "a copy of the profile keeps the module running")
	local again = AB.Button(ns, "bar4", 2)
	assert(not K.Layout.IsActive() and again:GetAlpha() == 0, "a profile change closes Layout Mode without Exit, and the rail's empty slots hide again")
	assert(#env._blocked == 0 and #env._errors == 0, AB.Errors(env))
end

-- Drag and drop: out of combat only, and the lock needs the pick-up modifier.
do
	local env, _, ns = new()
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 1 })
	local b = AB.Button(ns, "bar1", 1)
	b._scripts.OnDragStart(b, "LeftButton")
	assert(#env._game.picked == 0, "locked bars need the modifier")
	env._game.modified = true
	b._scripts.OnDragStart(b, "LeftButton")
	assert(env._game.picked[1] == 1, "the modifier picks up the action")
	env._game.modified, env._game.lockActionBars = false, false
	b._scripts.OnReceiveDrag(b)
	assert(env._game.placed[1] == 1, "dropping places on the slot")
	env.SetCombat(true)
	b._scripts.OnDragStart(b, "LeftButton")
	b._scripts.OnReceiveDrag(b)
	assert(#env._game.picked == 1 and #env._game.placed == 1 and #env._blocked == 0, "nothing is picked up or placed in combat")
	env.SetCombat(false)
end

-- Tooltips show the action on hover and follow the tooltip setting.
do
	local env, K, ns = new()
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 1 })
	local b = AB.Button(ns, "bar1", 1)
	W.Enter(b)
	local shown = AB.GT.Shown(env.GameTooltip)
	assert(shown and shown.owner == b and shown.lines[1] == "SetAction:1", "hovering shows the action's tooltip")
	W.Leave(b)
	assert(AB.GT.Shown(env.GameTooltip) == nil, "leaving closes it")
	K.Options.Write("ActionBars", "tooltips", "never")
	W.Enter(b)
	assert(AB.GT.Shown(env.GameTooltip) == nil, "no tooltip when switched off")
	W.Leave(b)
	K.Options.Write("ActionBars", "tooltips", "noCombat")
	env.SetCombat(true)
	W.Enter(b)
	assert(AB.GT.Shown(env.GameTooltip) == nil, "no tooltip in combat")
	W.Leave(b)
	env.SetCombat(false)
end

-- Texts: keybind, count, macro name and cooldown numbers each switch on and off; fonts follow the text settings.
do
	local env, K, ns = new({
		setup = function(e)
			e._game.bindings.ACTIONBUTTON1 = { "1" }
		end,
	})
	AB.Slot(env, 1, { texture = 1, type = "macro", id = 7, text = "Burst", count = "3" })
	local b = AB.Button(ns, "bar1", 1)
	assert(b.macroText:GetText() == "" or b.macroText:GetText() == nil, "macro names are off by default")
	K.Options.Write("ActionBars", "bar1.macro", true)
	assert(b.macroText:GetText() == "Burst", "the macro's name")
	K.Options.Write("ActionBars", "bar1.hotkey", false)
	assert(not b.hotkey:IsShown(), "the keybind text hides")
	K.Options.Write("ActionBars", "bar1.count", false)
	assert(not b.count:IsShown())
	K.Options.Write("ActionBars", "bar1.cooldown", false)
	assert(W.LastCall(b.cooldown, "SetHideCountdownNumbers")[1] == true, "the cooldown numbers hide")
	K.Options.Write("ActionBars", "text.count.size", 15)
	K.Options.Write("ActionBars", "text.count.outline", "OUTLINE")
	local slabbed = K.Widgets.Snap(b.count, math.max(K.Scale.TEXT_FLOOR, 15 * K.Theme.FontScale() * b.opts.size / ns.Config("bar1").size))
	local path, size, flags = b.count:GetFont()
	assert(near(size, slabbed) and flags == "OUTLINE" and type(path) == "string", "the count font follows its settings, fitted to the slab's socket")
	K.Callbacks.Fire("ThemeChanged")
	size, flags = select(2, b.count:GetFont())
	assert(near(size, slabbed) and flags == "OUTLINE", "a theme change keeps the text settings")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Accent: buttons follow the interface accent, the class colour, or a custom colour.
do
	local env, K, ns = new()
	local b = AB.Button(ns, "bar1", 1)
	assert(b.accent == nil, "the interface accent by default")
	K.Options.Write("ActionBars", "accentColor", { r = 0.1, g = 0.2, b = 0.3 })
	K.Options.Write("ActionBars", "accent", "custom")
	assert(b.accent and near(b.accent[1], 0.1) and near(b.accent[3], 0.3), "a custom accent")
	K.Options.Write("ActionBars", "accent", "class")
	local r, g = K.Theme.ClassColor(K.Theme.Class())
	assert(b.accent and near(b.accent[1], r) and near(b.accent[2], g), "the class colour")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Mouseover fade: the bar rests at the faded opacity and fades in while the pointer is over any of its buttons.
do
	local env, K, ns = new()
	local bar = ns.bars.bar1
	K.Options.Write("ActionBars", "bar1.fadeAlpha", 0.2)
	K.Options.Write("ActionBars", "bar1.fade", true)
	W.Settle(env)
	assert(near(bar.header:GetAlpha(), 0.2), "faded at rest")
	W.Enter(bar.buttons[1])
	W.Settle(env)
	assert(near(bar.header:GetAlpha(), 1), "full while hovered")
	W.Leave(bar.buttons[1])
	W.Tick(env, 0.05)
	W.Tick(env, 0.05)
	assert(near(bar.header:GetAlpha(), 1), "crossing the gap between buttons does not start a fade")
	W.Enter(bar.buttons[2])
	env.RunTimers()
	W.Settle(env)
	assert(near(bar.header:GetAlpha(), 1), "moving between buttons does not flicker")
	W.Leave(bar.buttons[2])
	env.RunTimers()
	W.Settle(env)
	assert(near(bar.header:GetAlpha(), 0.2), "fades back after the pointer leaves")
	env.FireEvent("ACTIONBAR_SHOWGRID")
	W.Settle(env)
	assert(near(bar.header:GetAlpha(), 1), "a drag shows faded bars")
	env.FireEvent("ACTIONBAR_HIDEGRID")
	K.Options.Write("ActionBars", "bar1.fade", false)
	W.Settle(env)
	assert(near(bar.header:GetAlpha(), 1))
	assert(#env._errors == 0, AB.Errors(env))
end

-- The pet bar: pet actions, a pet-exists visibility driver, right-click autocast, and BONUSACTIONBUTTON keys.
do
	local env, _, ns = new({
		setup = function(e)
			e._game.bindings.BONUSACTIONBUTTON1 = { "CTRL-1" }
			e._game.petExists = true
			e._game.pet[1] = { name = "PET_ACTION_ATTACK", texture = "PET_ATTACK_TEXTURE", isToken = 1, isActive = true }
			e._game.pet[4] = { name = "Bite", texture = 132278, spellID = 17253, autoCastAllowed = true, autoCastEnabled = true }
			e.PET_ATTACK_TEXTURE = "Interface\\Icons\\Ability_GhoulFrenzy"
		end,
	})
	local bar = ns.bars.pet
	assert(env.Driver(bar.header, "visibility") == "[@pet,exists] show; hide", "the pet bar shows while a pet exists")
	local attack, bite = bar.buttons[1], bar.buttons[4]
	assert(attack:GetAttribute("type") == "pet" and attack:GetAttribute("action") == 1)
	assert(W.LastCall(attack.icon, "SetTexture")[1] == env.PET_ATTACK_TEXTURE, "token icons resolve to their texture")
	assert(attack.selected, "the active command is selected")
	assert(bite.autocast:IsShown(), "autocast shows a mark")
	assert(bite:GetAttribute("type2") == "click", "right-click forwards to Blizzard's pet button")
	AB.Click(env, bite, "RightButton", false)
	assert(env._game.autocastToggled[1] == 4, "right-click toggles autocast")
	assert(AB.PressKey(env, "CTRL-1") and AB.Used(env) == "pet1", "the pet keybind")
	env._game.pet[4].autoCastEnabled = false
	env.SetCombat(true)
	env.FireEvent("PET_BAR_UPDATE")
	assert(not bite.autocast:IsShown() and #env._blocked == 0, "pet updates in combat are visual only")
	env.SetCombat(false)
	assert(#env._errors == 0, AB.Errors(env))
end

-- The stance bar: one button per form, selected through Blizzard's secure click; new forms wait for combat to end.
do
	local env, SK, ns = new({
		setup = function(e)
			e._game.forms = {
				{ texture = 132349, spellID = 2457, isActive = true },
				{ texture = 132341, spellID = 71 },
			}
			e._game.bindings.SHAPESHIFTBUTTON2 = { "F2" }
		end,
	})
	local bar = ns.bars.stance
	local _, _, cell, gap = SK.Setup.Layouts.ActionBarGrid(SK.Scale.Aspect(), "actionbars.stance")
	local pitch = cell + gap
	assert(bar.buttons[1]:IsShown() and bar.buttons[2]:IsShown() and not bar.buttons[3]:IsShown(), "two forms, two buttons")
	assert(near(bar.holder:GetWidth(), 5 * cell + 4 * gap) and near(bar.holder:GetHeight(), cell), "the Medallions side grid's two rows of five keep a full row's width, the two forms on one row")
	assert(bar.buttons[1]:GetAttribute("type") == "click" and bar.buttons[1]:GetAttribute("clickbutton") == env.StanceBar.actionButtons[1])
	assert(bar.buttons[1].selected and not bar.buttons[2].selected, "the active form is selected")
	assert(AB.PressKey(env, "F2") and AB.Used(env) == "form2")
	env.SetCombat(true)
	env._game.forms[3] = { texture = 132275, spellID = 2458 }
	env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
	assert(#env._blocked == 0, "a new form in combat waits: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	assert(bar.buttons[3]:IsShown() and bar.buttons[3]:GetAttribute("spell") == 2458, "and appears after combat")
	env._game.forms[2].spellID = 7376
	env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
	assert(bar.buttons[2]:GetAttribute("spell") == 7376, "a new rank of a form updates the button's spell")
	-- Folded into two rows (the Lumen layouts), the bar keeps a full row's width and fills from its bottom left: three
	-- forms make one row on the bar's foot, beside bar 1 and on its baseline, never 2 + 1 (round 3, Fable #3); a sixth
	-- form starts a second row above the first.
	SK.Options.Write("ActionBars", "stance.rows", 2)
	SK.Options.Write("ActionBars", "stance.growth", "RIGHTUP")
	env.RunTimers()
	local w, h = bar.holder:GetSize()
	assert(near(w, 5 * cell + 4 * gap) and near(h, cell), "two rows of five: the bar is a full row wide and one row tall for three forms, got " .. w .. " x " .. h)
	for i = 1, 3 do
		local _, _, _, x, y = bar.buttons[i]:GetPoint(1)
		assert(near(x, (i - 1) * pitch) and near(y, 0), "form " .. i .. " sits in the one row, left to right, got " .. x .. ", " .. y)
	end
	-- The backing strip hugs the shown forms, never the full row the bar keeps for its place.
	local function Strip(l, t, r, b, what)
		local p, q = bar.backing._points[1], bar.backing._points[2]
		assert(p[1] == "TOPLEFT" and p[2] == bar.header and q[1] == "BOTTOMRIGHT" and q[2] == bar.header)
		assert(near(p[4], l) and near(p[5], t) and near(q[4], r) and near(q[5], b), what .. ", got " .. table.concat({ p[4], p[5], q[4], q[5] }, ", "))
	end
	SK.Options.Write("ActionBars", "stance.backing", true)
	env.RunTimers()
	assert(bar.backing:IsShown(), "the stance bar's strip shows")
	Strip(-3, 3, 3 - 2 * pitch, -3, "three forms of five: the strip ends 3 units past the third")
	local three = env._game.forms
	env._game.forms = { three[1] }
	env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
	Strip(-3, 3, 3 - 4 * pitch, -3, "one form: the strip shrinks to the one button")
	env.SetCombat(true)
	env._game.forms = three
	env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
	assert(#env._blocked == 0, "a new form in combat leaves the strip alone: " .. table.concat(env._blocked, ", "))
	Strip(-3, 3, 3 - 4 * pitch, -3, "in combat the strip keeps its width")
	env.SetCombat(false)
	Strip(-3, 3, 3 - 2 * pitch, -3, "and the strip widens when combat ends")
	SK.Options.Write("ActionBars", "stance.growth", "LEFTDOWN")
	env.RunTimers()
	Strip(2 * pitch - 3, 3, 3, -3, "growing left, the strip hugs the right end")
	SK.Options.Write("ActionBars", "stance.growth", "RIGHTUP")
	env.RunTimers()
	for i = 4, 6 do
		env._game.forms[i] = { texture = 132275, spellID = 3000 + i }
	end
	env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
	w, h = bar.holder:GetSize()
	assert(near(w, 5 * cell + 4 * gap) and near(h, 2 * cell + gap), "six forms take a second row: " .. w .. " x " .. h)
	Strip(-3, 3, 3, -3, "a full row: the strip spans the whole bar")
	local _, _, _, x1, y1 = bar.buttons[1]:GetPoint(1)
	local _, _, _, x6, y6 = bar.buttons[6]:GetPoint(1)
	assert(near(x1, 0) and near(y1, -pitch) and near(x6, 0) and near(y6, 0), "growing up, the first five stay on the foot, the sixth starts the row above")
	-- The player's fill order and growth still apply (codex review): growing left and down, form 1 takes the top
	-- row's right end; filling columns first, forms 1 and 2 stack in the first column.
	SK.Options.Write("ActionBars", "stance.growth", "LEFTDOWN")
	env.RunTimers()
	x1, y1 = select(4, bar.buttons[1]:GetPoint(1)), select(5, bar.buttons[1]:GetPoint(1))
	assert(near(x1, 4 * pitch) and near(y1, 0), "growing left and down, form 1 sits at the top row's right end: " .. x1 .. ", " .. y1)
	SK.Options.Write("ActionBars", "stance.growth", "RIGHTDOWN")
	SK.Options.Write("ActionBars", "stance.orientation", "VERTICAL")
	env.RunTimers()
	local _, _, _, ax, ay = bar.buttons[1]:GetPoint(1)
	local _, _, _, bx, by = bar.buttons[2]:GetPoint(1)
	assert(near(ax, 0) and near(ay, 0) and near(bx, 0) and near(by, -pitch), "filling columns first, forms 1 and 2 share the first column")
	-- Every fill order, growth and form count: the strip wraps exactly the shown forms, 3 units out.
	local six = env._game.forms
	for _, o in ipairs({ "HORIZONTAL", "VERTICAL" }) do
		SK.Options.Write("ActionBars", "stance.orientation", o)
		for _, g in ipairs({ "RIGHTDOWN", "RIGHTUP", "LEFTDOWN", "LEFTUP" }) do
			SK.Options.Write("ActionBars", "stance.growth", g)
			for _, rev in ipairs({ false, true }) do
				SK.Options.Write("ActionBars", "stance.reverse", rev)
				for _, n in ipairs({ 1, 3, 6 }) do
					env._game.forms = { unpack(six, 1, n) }
					env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
					local l, b, r, t = math.huge, math.huge, -math.huge, -math.huge
					for i = 1, n do
						local s = bar.buttons[i]
						l, b, r, t = math.min(l, s:GetLeft()), math.min(b, s:GetBottom()), math.max(r, s:GetRight()), math.max(t, s:GetTop())
					end
					local k = bar.backing
					assert(near(k:GetLeft(), l - 3) and near(k:GetBottom(), b - 3) and near(k:GetRight(), r + 3) and near(k:GetTop(), t + 3),
						table.concat({ o, g, tostring(rev), n, "forms: the strip wraps the shown forms" }, " "))
				end
			end
		end
	end
	SK.Options.Write("ActionBars", "stance.reverse", false)
	SK.Options.Write("ActionBars", "stance.orientation", "HORIZONTAL")
	SK.Options.Write("ActionBars", "stance.rows", 1)
	env.RunTimers()
	env._game.forms = {}
	env.FireEvent("UPDATE_SHAPESHIFT_FORMS")
	assert(env.Driver(bar.header, "visibility") == "hide", "a class with no forms has no stance bar")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Flyouts open KstyleUI's own secure flyout, in combat too, and never reach Blizzard's SpellFlyout.
do
	local env, _, ns = new({
		setup = function(e)
			e._game.flyouts[9] = {
				name = "Portals",
				slots = {
					{ spellID = 10059, overrideSpellID = 20059, name = "Portal: Stormwind" },
					{ spellID = 11416, name = "Portal: Ironforge", known = false },
					{ spellID = 3561, name = "Teleport: Stormwind" },
					{ spellID = 3562, name = "Teleport: Stormwind" },
				},
			}
			e._game.slots[1] = { texture = 135744, type = "flyout", id = 9 }
			e._game.slots[2] = { texture = 1, type = "spell", id = 1 }
		end,
	})
	local owner, plain = AB.Button(ns, "bar1", 1), AB.Button(ns, "bar1", 2)
	local flyout = ns.flyout
	assert(flyout and flyout.frame, "the flyout is built")
	assert(owner.flyoutArrow:IsShown() and not plain.flyoutArrow:IsShown(), "a flyout action shows its arrow")
	assert(not flyout.frame:IsShown(), "closed at first")
	env.SetCombat(true)
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	AB.Click(env, owner, "LeftButton", true)
	assert(not flyout.frame:IsShown(), "mouse down before a drag must not open the flyout")
	AB.Click(env, owner, "LeftButton", false)
	assert(AB.Used(env) == nil, "the click does not use the flyout action through Blizzard's SpellFlyout")
	assert(flyout.frame:IsShown(), "the click opens KstyleUI's flyout")
	local first, second, third = flyout.buttons[1], flyout.buttons[2], flyout.buttons[3]
	assert(first:IsShown() and second:IsShown() and not third:IsShown(), "one button per known spell")
	assert(first:GetAttribute("type") == "spell" and first:GetAttribute("spell") == 10059 and second:GetAttribute("spell") == 3562,
		"the highest known rank of each spell")
	assert(W.LastCall(first.icon, "SetTexture")[1] == 1020059, "flyout icons use the override while the secure button casts the base spell")
	-- The flyout tells its buttons when a spell's cooldown is only the global cooldown, as the action buttons do.
	local gcd, running = true, {}
	env.C_Spell.GetSpellCooldown = function()
		return { isOnGCD = gcd }
	end
	env.C_Spell.GetSpellCooldownDuration = function()
		return running
	end
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	AB.Click(env, first, "LeftButton", true)
	AB.Click(env, first, "LeftButton", false)
	AB.Click(env, owner, "LeftButton", true)
	AB.Click(env, owner, "LeftButton", false)
	assert(flyout.frame:IsShown() and first.realCooldown == false, "a flyout opened during the GCD leaves its buttons ready")
	gcd = false
	AB.Click(env, first, "LeftButton", true)
	AB.Click(env, first, "LeftButton", false)
	AB.Click(env, owner, "LeftButton", true)
	AB.Click(env, owner, "LeftButton", false)
	assert(first.realCooldown == false, "reopening a flyout preserves its last trustworthy GCD state")
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	AB.Click(env, first, "LeftButton", true)
	AB.Click(env, first, "LeftButton", false)
	AB.Click(env, owner, "LeftButton", true)
	AB.Click(env, owner, "LeftButton", false)
	assert(flyout.frame:IsShown() and first.realCooldown == true, "a real cooldown reaches the flyout buttons as one")
	assert(W.LastCall(first.cooldown, "SetCooldownFromDurationObject")[1] == running, "the swipe ran in both cases")
	env.C_Spell.GetSpellCooldown = nil
	env.C_Spell.GetSpellCooldownDuration = nil
	AB.Click(env, first, "LeftButton", true)
	assert(AB.Used(env) == "spell10059", "a flyout button casts its spell")
	AB.Click(env, first, "LeftButton", false)
	assert(not flyout.frame:IsShown(), "and the flyout closes")
	AB.Click(env, owner, "LeftButton", true)
	AB.Click(env, owner, "LeftButton", false)
	AB.Click(env, owner, "LeftButton", true)
	AB.Click(env, owner, "LeftButton", false)
	assert(not flyout.frame:IsShown(), "clicking the owner again closes it")
	AB.Click(env, plain, "LeftButton", true)
	AB.Click(env, plain, "LeftButton", false)
	assert(AB.Used(env) == 2, "an ordinary action still casts")
	assert(#env._blocked == 0, "the flyout makes no protected call in combat: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	assert(#env._errors == 0, AB.Errors(env))
end

-- The leave-vehicle button replaces Blizzard's, which hides with the main bar.
do
	local env, K, ns = new({
		setup = function(e)
			e._exits = 0
			e.CanExitVehicle = function()
				return e._canExit == true
			end
			e.VehicleExit = function()
				e._exits = e._exits + 1
			end
			e.UnitOnTaxi = function()
				return false
			end
		end,
	})
	local leave = ns.leaveButton
	assert(leave and not leave:IsShown(), "hidden while there is no vehicle")
	assert(leave:GetParent() == K.Scale.Root(), "the leave button stands outside the tray card's content")
	assert(K.Layout.Set("actionbars.bar1", "scale", 1.3))
	env.RunTimers()
	assert(near(ns.bars.bar1.holder:GetScale(), 1.3), "exercise a non-default Layout scale")
	assert(near(leave:GetScale(), ns.bars.bar1.holder:GetScale()), "the leave button follows bar 1's Layout scale")
	local slot = ns.bars.bar1.buttons[1]
	assert(leave.well and leave.bevelTop and leave.bevelBottom and leave.innerLine, "the leave button is an action slot: its well, bevel and inner line (KSTY-60 item 26: it was a flat steel-blue tile)")
	assert(leave.opts.fill == slot.opts.fill and leave.rimToken == slot.rimToken and leave.opts.primary == slot.opts.primary, "with bar 1's slot fill and rim")
	assert(leave.opts.fill == "slotFill", "the opaque slot fill, never the half-clear button body")
	env._canExit = true
	env.FireEvent("UNIT_ENTERED_VEHICLE", "player")
	assert(leave:IsShown(), "shown in a vehicle")
	W.Click(leave)
	assert(env._exits == 1, "a click leaves the vehicle")
	env._canExit = false
	env.FireEvent("UNIT_EXITED_VEHICLE", "player")
	assert(not leave:IsShown())
	assert(#env._errors == 0, AB.Errors(env))
end

-- Turning the module off releases every range check it asked for.
do
	local env, K = new()
	AB.Slot(env, 1, { texture = 1, type = "spell", id = 1 })
	assert(env._game.rangeChecks[1] == 1)
	K.Modules.Disable("ActionBars")
	assert(env._game.rangeChecks[1] == 0, "range checks stop with the module")
	K.Modules.Enable("ActionBars")
	assert(env._game.rangeChecks[1] == 1, "and start again with it")
	env.FireEvent("ACTIONBAR_SLOT_CHANGED", 1)
	assert(env._game.rangeChecks[1] == 1, "an update never asks twice")
	K.Options.Write("ActionBars", "bar1.enabled", false)
	assert(env._game.rangeChecks[1] == 0, "a bar switched off stops its range checks")
end

-- Two buttons showing one slot each ask for its range checks and each releases only its own request, as Blizzard's
-- ActionBarButtonRangeCheckFrameMixin does (Blizzard_ActionBar/Shared/ActionButton.lua:395-411 at the pinned 9dc84f0).
-- This pins the addon's calls; the stub counts requests per slot as that Blizzard code assumes the engine does, which
-- only the client can confirm (an in-game check: bar 2's range tint after bar 1 pages away from page 6).
do
	local env, K, ns = new()
	AB.Slot(env, 61, { texture = 1, type = "spell", id = 1 })
	assert(env._game.rangeChecks[61] == 1, "bar 2 asks for range checks on the page 6 slot it shows")
	K.Options.Write("ActionBars", "bar1.paging", "[mod:alt] 6; 1")
	env._game.mod = "alt"
	env.RunStateDrivers()
	assert(AB.Button(ns, "bar1", 1).slot == 61 and env._game.rangeChecks[61] == 2, "bar 1 paged onto page 6 asks for the same slot")
	env._game.mod = nil
	env.RunStateDrivers()
	assert(AB.Button(ns, "bar1", 1).slot == 1 and env._game.rangeChecks[61] == 1, "paging bar 1 away keeps bar 2's request")
	assert(#env._errors == 0, AB.Errors(env))
end

-- The live preview builds plain icon buttons from the kit and follows the settings.
do
	local env, K = new()
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(400, 200)
	local frame = K.Options.Preview("ActionBars")(parent)
	assert(frame and type(frame.Refresh) == "function", "the preview has a Refresh")
	for _, button in ipairs(frame.buttons) do
		assert(button._template == nil, "preview buttons are not secure")
	end
	K.Options.Write("ActionBars", "bar1.size", 40)
	frame:Refresh()
	local ns = env._addons.KstyleUI_ActionBars
	assert(near(frame.buttons[1]:GetWidth(), ns.bars.bar1.buttons[1]:GetWidth()), "the preview follows the live style's button size")
	assert(#env._errors == 0, AB.Errors(env))
end

print("action bar buttons ok")

-- Action buttons are primary icon buttons: with an accent rim chosen, their rim keeps the full accent whatever
-- Widgets.SECONDARY_RIM says.
do
	local _, K, ns = new()
	K.Options.Write("ActionBars", "accent", "theme")
	local b = AB.Button(ns, "bar1", 1)
	assert(b.opts.primary == true, "an action button is a primary icon button")
	K.Widgets.SECONDARY_RIM = 0.5
	b:Paint()
	local rr, rg, rb = K.Widgets.IconRim()
	assert(W.SameColor(b.chrome.rim[5], rr, rg, rb, 1), "its rim keeps the full accent at any secondary strength")
	K.Widgets.SECONDARY_RIM = 1
end

-- Hover keybinds: in Blizzard's Quick Keybind mode (QuickKeybindFrame, which Edit Mode and the keybinding
-- settings open), hovering a KstyleUI button selects its command, so the next key pressed binds that slot, as
-- hovering one of Blizzard's buttons does. Each button carries its command name and Blizzard's tooltip method,
-- which the frame calls after each key.
do
	local env, _, ns = new()
	local selected = {}
	env.QuickKeybindFrame = env.CreateFrame("Frame", "QuickKeybindFrame", env.UIParent)
	env.QuickKeybindFrame:Hide()
	function env.QuickKeybindFrame.SetSelected(_, command, button)
		selected[#selected + 1] = { command, button }
	end
	function env.KeybindFrames_InQuickKeybindMode()
		return env.QuickKeybindFrame:IsShown()
	end
	env.QuickKeybindButtonTemplateMixin = {
		QuickKeybindButtonSetTooltip = function() end,
	}
	local b = AB.Button(ns, "bar1", 3)
	assert(b.commandName == "ACTIONBUTTON3", "a bar 1 button carries its binding command: " .. tostring(b.commandName))
	assert(AB.Button(ns, "pet", 2).commandName == "BONUSACTIONBUTTON2", "a pet button its own")
	assert(type(b.QuickKeybindButtonSetTooltip) == "function", "and Blizzard's quick keybind tooltip method")
	W.Enter(b)
	assert(#selected == 0, "outside the mode a hover selects nothing")
	W.Leave(b)
	env.QuickKeybindFrame:Show()
	W.Enter(b)
	assert(#selected == 1 and selected[1][1] == "ACTIONBUTTON3" and selected[1][2] == b, "in the mode a hover selects the button's command")
	W.Leave(b)
	assert(#selected == 2 and selected[2][1] == nil and selected[2][2] == nil, "and leaving clears it")
	assert(ns.KeybindMode() == true, "the module reports the mode")
	env.QuickKeybindFrame:Hide()
	assert(ns.KeybindMode() == false, "and its end")
	assert(#env._errors == 0, AB.Errors(env))
end
