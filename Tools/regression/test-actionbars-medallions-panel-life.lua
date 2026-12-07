-- test-actionbars-medallions-panel-life.lua: the per-bar Panel choice (the backdrop plan's part 3) through a player's whole session. Joined bars 1 and 2 hide the row by the applied join, not a pending one. The Rows preset keeps its shared slab under bars 4 and 5 until either picks another panel or Backing strip, when each draws its own; while totems hold the slab still in combat, the change waits and lands with the slab. Free size seeds from the fit without saving anything, so Layout undo, reset and a profile switch leave no panel geometry behind, and an attached panel follows its target and matches its width. A chosen bar 4 panel shows on the first refresh after both main bars go off. Gamepad mode takes free panels out of Layout Mode with their bars. A saved free panel comes back after a reload, hides with a combat-only bar and fades with it. A pet panel chosen on purpose stays while both main bars are off. The Consumables bar has no plate by default; its free panel starts on the docked bar's fit, follows a resize and move, and returns at that size and place after a reload. Checked at 1920x1080, 2560x1440 and 5120x1440.
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Near(a, b, px, what)
	for i = 1, 4 do
		assert(math.abs(a[i] - b[i]) <= px, string.format("%s: edge %d is %.2f, want %.2f", what, i, a[i], b[i]))
	end
end

local function Start(width, height, saved)
	-- The warlock has its demon out, so the pet bar (shown by its [@pet,exists] driver) and its panel stand.
	local env, K, ns = AB.New({ width = width, height = height, class = "WARLOCK", saved = saved, setup = function(e)
		e._resolveRects = true
		e._game.petExists = true
	end })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.RunTimers()
	return env, K, ns
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0 and #env._blocked == 0, what .. ": " .. AB.Errors(env))
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 } }) do
	local width, height = screen[1], screen[2]
	local what = width .. "x" .. height
	local px = 768 / height * 1.01 * (width / height > 2 and 2 or 1)
	local env, K, ns = Start(width, height)
	local Slab, cfg = ns.Slab, K.Store.Module("ActionBars")
	local function Write(key, value) K.Options.Write("ActionBars", key, value); env.RunTimers() end
	local function Plate(key) local plate = Slab.sides and Slab.sides[key]; return plate ~= nil and plate:IsVisible() and plate or nil end
	local PANEL = "actionbars.bar1.panel"

	-- The picker itself is test-actionbars-medallions-panel-picker's; here, the bar 1 row follows the applied join.
	cfg.editBar = "bar1"
	assert(not Plate("consumables"), what .. ": the Consumables bar draws no Medallions plate by default")
	Write("consumables.hideEmpty", false)
	Write("consumables.backing", false)
	Write("consumables.panel", "fit")
	assert(Plate("consumables"), what .. ": Fits the buttons gives the Consumables bar a plate")
	-- The unit frames are not loaded here; a stand-in player frame, as in test-consumables-move, lets Consumables.Dock
	-- anchor the bar to it, away from the bar's own Layout place.
	local player = env.CreateFrame("Frame", nil, K.Scale.Root())
	player:SetSize(491, 77.5)
	K.Layout.Register(player, "unitframes.player", K.Setup.Layouts.Default("unitframes.player"))
	ns.Consumables.Apply()
	env.RunTimers()
	assert(select(2, ns.Consumables.holder:GetPoint()) == player, what .. ": the Consumables bar docks to the player frame")
	local docked = Rect(Plate("consumables"))
	Write("consumables.panel", "free")
	Near(Rect(assert(Plate("consumables"), what .. ": a free Consumables panel shows")), docked, px, what .. ": a free Consumables panel starts where the docked bar's fitted panel was")
	local CPANEL = "actionbars.consumables.panel"
	assert(K.Layout.Live(CPANEL) and K.Layout.Saved(CPANEL) == nil, what .. ": the free Consumables panel is in Layout Mode with nothing saved")
	local cl, cb, cw, ch = K.Layout.Rect(CPANEL)
	assert(K.Layout.Update(CPANEL, { width = cw + 40, height = ch + 20, x = cl - 30, y = cb + 15 }))
	env.RunTimers()
	local cunit = K.Scale.Root():GetEffectiveScale()
	local consumablesFree = Rect(Plate("consumables"))
	Near(consumablesFree, { docked[1] - 30 * cunit, docked[2] + 15 * cunit, docked[3] + 10 * cunit, docked[4] + 35 * cunit }, px, what .. ": the free Consumables plate follows its resize and move")
	Write("consumables.backing", true)
	assert(not Plate("consumables"), what .. ": Backing strip replaces the Consumables plate")
	Write("consumables.backing", false)
	Near(Rect(assert(Plate("consumables"))), consumablesFree, px, what .. ": Backing strip off brings the moved Consumables panel back")
	cfg.editBar = "bar1"
	local applied = cfg.slabApplied
	cfg.slab, cfg.slabApplied = false, "joined"
	assert(not K.Options.Row("ActionBars", "bar1.panel").showWhen(cfg), what .. ": a detach not yet applied leaves joined bar 1 without the row")
	cfg.slab, cfg.slabApplied = true, applied

	-- The Rows preset: bars 4 and 5 sit on the shared slab until one picks its own panel.
	Write("extraBarsLayout", "rows")
	assert(Slab.joined.bar4 and Slab.joined.bar5 and not Plate("bar4") and not Plate("bar5"), what .. " rows: bars 4 and 5 share the slab, untouched")
	local tall = Rect(Slab.frame)
	Write("bar4.panel", "none")
	assert(not Slab.joined.bar4 and not Plate("bar4"), what .. " rows: None leaves bar 4 bare")
	assert(Plate("bar5"), what .. " rows: bar 5 draws its own fitted panel once the slab stops covering bar 4")
	assert(Rect(Slab.frame)[4] < tall[4] - 1, what .. " rows: the slab no longer rises under bar 4")
	Write("bar4.panel", "")
	Write("bar5.backing", true)
	assert(not Slab.joined.bar5 and not Plate("bar5"), what .. " rows: Backing strip on bar 5 replaces its panel and lowers the slab")
	Write("bar5.backing", false)
	assert(Slab.joined.bar4 and Slab.joined.bar5 and not Plate("bar4"), what .. " rows: untouched again, the shared slab returns")
	-- Totems on the crest hold the slab still in combat (test-actionbars-crest-switch owns that rule; OnCrest stands in
	-- for a shaman's totem bar here). A Panel change then waits with the drawn slab and lands with it when combat ends.
	local onCrest = ns.Totems.OnCrest
	ns.Totems.OnCrest = function() return true end
	env.SetCombat(true)
	Write("bar4.panel", "free")
	Slab.Refresh()
	assert(Slab.joined.bar4 and not Plate("bar4") and not Plate("bar5"), what .. " rows in combat: the held slab still covers bars 4 and 5, with no second plate")
	Near(Rect(Slab.frame), tall, px, what .. " rows in combat: the held slab keeps its height")
	ns.Totems.OnCrest = onCrest
	env.SetCombat(false)
	env.RunTimers()
	assert(not Slab.joined.bar4 and Plate("bar4") and Plate("bar5"), what .. " rows after combat: bar 4's free panel and bar 5's own plate land with the lower slab")
	Write("bar4.panel", "fit")
	-- One refresh with both main bars off, so no later refresh can mend what the first one placed.
	cfg.bar1.enabled, cfg.bar2.enabled = false, false
	Slab.Refresh()
	assert(Plate("bar4") and not Plate("bar5"), what .. " rows, one refresh with both main bars off: bar 4's chosen panel shows as the slab goes")
	cfg.bar1.enabled, cfg.bar2.enabled = true, true
	Write("bar1.enabled", false)
	Write("bar2.enabled", false)
	assert(Plate("bar4") and not Plate("bar5"), what .. " rows with both main bars off: bar 4's chosen panel shows once the slab goes, bar 5 left on its default stays bare")
	Write("bar1.enabled", true)
	Write("bar2.enabled", true)
	Write("bar4.panel", "")
	Write("extraBarsLayout", "off")

	-- Free size seeds from the fit without saving, and undo, reset and attachment work on it.
	Write("slab", false)
	local fitted = Rect(assert(Plate("bar1"), what .. ": detached bar 1 has a fitted panel"))
	Write("bar1.panel", "free")
	assert(K.Layout.Live(PANEL) and K.Layout.Saved(PANEL) == nil, what .. ": choosing Free size saves no geometry")
	Near(Rect(Plate("bar1")), fitted, px, what .. ": the free panel starts as the fitted panel")
	K.Layout.Enter()
	local left, _, w = K.Layout.Rect(PANEL)
	assert(K.Layout.Update(PANEL, { width = w + 200, x = left - 100 }))
	env.RunTimers()
	assert(Rect(Plate("bar1"))[3] - Rect(Plate("bar1"))[1] > fitted[3] - fitted[1] + 100, what .. ": the plate follows the resize")
	assert(K.Layout.Undo())
	env.RunTimers()
	Near(Rect(Plate("bar1")), fitted, px, what .. ": undo returns the panel to the fit")
	assert(K.Layout.Redo())
	env.RunTimers()
	assert(Rect(Plate("bar1"))[3] - Rect(Plate("bar1"))[1] > fitted[3] - fitted[1] + 100, what .. ": redo resizes it again")
	assert(K.Layout.Reset(PANEL))
	env.RunTimers()
	assert(K.Layout.Saved(PANEL) == nil or next(K.Layout.Saved(PANEL)) == nil, what .. ": reset saves no panel geometry")
	Near(Rect(Plate("bar1")), fitted, px, what .. ": reset returns the panel to the fit")
	assert(K.Layout.Update(PANEL, { attachTo = "actionbars.bar2" }))
	env.RunTimers()
	local attached = Rect(Plate("bar1"))
	local bar2 = K.Layout.Get("actionbars.bar2")
	assert(K.Layout.Update("actionbars.bar2", { x = bar2.x + 60, y = bar2.y + 30 }))
	env.RunTimers()
	local moved, unit = Rect(Plate("bar1")), K.Scale.Root():GetEffectiveScale()
	Near(moved, { attached[1] + 60 * unit, attached[2] + 30 * unit, attached[3] + 60 * unit, attached[4] + 30 * unit }, px, what .. ": the attached panel follows bar 2")
	assert(K.Layout.Update("actionbars.bar2", { x = bar2.x, y = bar2.y }))
	env.RunTimers()
	assert(K.Layout.Update(PANEL, { matchWidth = true }))
	env.RunTimers()
	local function Wide(region) local e = Rect(region); return e[3] - e[1] end
	assert(math.abs(Wide(Plate("bar1")) - Wide(ns.bars.bar2.holder)) <= px, what .. ": Match width sizes the panel to bar 2")
	Write("bar2.buttons", 6)
	assert(math.abs(Wide(Plate("bar1")) - Wide(ns.bars.bar2.holder)) <= px and Wide(Plate("bar1")) < fitted[3] - fitted[1], what .. ": a narrower bar 2 narrows the matched panel")
	Write("bar2.buttons", 12)
	assert(K.Layout.Update(PANEL, { attachTo = "", matchWidth = false, width = w + 200 }))
	env.RunTimers()
	K.Layout.Exit(true)
	env.RunTimers()
	local grown = Rect(Plate("bar1"))

	-- Gamepad mode stands the keyboard bars aside, and their free panels leave Layout Mode with them.
	Write("bar3.enabled", true)
	Write("bar3.panel", "free")
	assert(K.Layout.Live("actionbars.bar3.panel"), what .. ": bar 3's free panel is in Layout Mode")
	ns.gamepad = true
	Slab.Refresh()
	assert(not K.Layout.Live("actionbars.bar3.panel") and not K.Layout.Live(PANEL), what .. ": gamepad mode takes the free panels out of Layout Mode")
	ns.gamepad = false
	Slab.Refresh()
	assert(K.Layout.Live("actionbars.bar3.panel") and K.Layout.Live(PANEL), what .. ": leaving gamepad mode brings them back")
	Write("bar3.panel", "")

	-- A profile switch carries no panel geometry into a fresh profile.
	local name = K.Store.ProfileName()
	assert(K.Store.SetProfile("Fresh"))
	env.RunTimers()
	assert(K.Layout.Saved(PANEL) == nil, what .. ": the fresh profile has no saved panel")
	assert(K.Store.SetProfile(name))
	env.RunTimers()
	Near(Rect(assert(Plate("bar1"), what .. ": back on the profile, the free panel shows")), grown, px, what .. ": back on the profile, its size returns")

	-- A reload from saved data brings the free panel back at its size.
	Clean(env, K, what)
	local saved = AB.CoreEnv.DeepCopy(env.KstyleUIDB)
	local renv, RK, rns = Start(width, height, saved)
	local plate = rns.Slab.sides and rns.Slab.sides.bar1
	assert(plate and plate:IsVisible() and RK.Layout.Live(PANEL), what .. " reload: the free panel is back")
	-- The same stand-in player frame as before the reload, so the Consumables bar docks again in the fresh session.
	local rplayer = renv.CreateFrame("Frame", nil, RK.Scale.Root())
	rplayer:SetSize(491, 77.5)
	RK.Layout.Register(rplayer, "unitframes.player", RK.Setup.Layouts.Default("unitframes.player"))
	rns.Consumables.Apply()
	renv.RunTimers()
	assert(select(2, rns.Consumables.holder:GetPoint()) == rplayer, what .. " reload: the Consumables bar docks to the player frame again")
	local cplate = rns.Slab.sides.consumables
	assert(cplate and cplate:IsVisible() and RK.Layout.Live("actionbars.consumables.panel"), what .. " reload: the Consumables bar's free panel is back once the bar is built")
	Near(Rect(cplate), consumablesFree, px, what .. " reload: the Consumables panel keeps its saved size and place")
	Near(Rect(plate), grown, px, what .. " reload: at its saved size")

	-- A combat-only bar hides its free panel out of combat; a faded bar fades it.
	RK.Options.Write("ActionBars", "bar1.visibility", "[combat] show; hide")
	renv.RunTimers()
	assert(not plate:IsVisible(), what .. " reload: out of combat the combat-only bar hides its panel")
	renv.SetCombat(true)
	renv.RunTimers()
	assert(plate:IsVisible(), what .. " reload: in combat the panel shows with its bar")
	renv.SetCombat(false)
	renv.RunTimers()
	assert(not plate:IsVisible(), what .. " reload: leaving combat hides it again")
	RK.Options.Write("ActionBars", "bar1.visibility", "")
	RK.Options.Write("ActionBars", "bar1.fade", true)
	RK.Options.Write("ActionBars", "bar1.fadeAlpha", 0.25)
	renv.RunTimers()
	assert(math.abs(plate:GetEffectiveAlpha() - rns.bars.bar1.header:GetEffectiveAlpha()) < 0.01 and plate:GetEffectiveAlpha() < 0.5, what .. " reload: the panel fades with its bar")

	-- With Join on, a chosen pet panel stays with both main bars off.
	RK.Options.Write("ActionBars", "slab", true)
	RK.Options.Write("ActionBars", "pet.panel", "fit")
	RK.Options.Write("ActionBars", "bar1.enabled", false)
	RK.Options.Write("ActionBars", "bar2.enabled", false)
	renv.RunTimers()
	assert(rns.bars.pet:Shown() and rns.Slab.sides.pet and rns.Slab.sides.pet:IsShown(), what .. ": a chosen pet panel stays with both main bars off")
	assert(not RK.Layout.Live(PANEL), what .. ": a disabled bar 1 takes its panel off Layout Mode")
	Clean(renv, RK, what .. " reload")
end

print("actionbars medallions panel life ok")
