-- test-actionbars-medallions-panel-life.lua: the per-bar Panel choice (the backdrop plan's part 3) through a player's whole session. Every bar offers the choice under Medallions and none under Frames; joined bars 1 and 2 hide it by the applied join, not a pending one. The Rows preset keeps its shared slab under bars 4 and 5 until either picks another panel or Backing strip, when each draws its own. Free size seeds from the fit without saving anything, so Layout undo, reset and a profile switch leave no panel geometry behind, and it can attach to another element. A saved free panel comes back after a reload, hides with a combat-only bar and fades with it. Pet and stance panels chosen on purpose stay while both main bars are off. The Consumables bar gains the choice with no plate by default. Checked at 1920x1080, 2560x1440 and 5120x1440.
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
	local env, K, ns = AB.New({ width = width, height = height, class = "WARLOCK", saved = saved, setup = function(e) e._resolveRects = true end })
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

	-- The picker: every bar has a Panel row under Medallions and none under Frames.
	for _, key in ipairs({ "pet", "stance", "bar1", "bar2", "bar3", "bar4", "bar5", "bar6", "consumables" }) do
		local row = assert(K.Options.Row("ActionBars", key .. ".panel"), what .. ": " .. key .. " has a Panel row")
		cfg.editBar = key
		local joinedMain = (key == "bar1" or key == "bar2") and cfg.slab ~= false
		assert(row.showWhen(cfg) == (cfg[key].enabled == true and not joinedMain), what .. ": " .. key .. " Panel row under Medallions")
		local current = K.HudStyle.Current
		K.HudStyle.Current = function() return "frames" end
		assert(not row.showWhen(cfg), what .. ": " .. key .. " has no Panel row under Frames")
		K.HudStyle.Current = current
		local values = {}
		for _, option in ipairs(row.options(true)) do values[option.value] = true end
		assert(values[""] and values.fit and values.free and values.none, what .. ": " .. key .. " offers every choice")
	end
	assert(not Plate("consumables"), what .. ": the Consumables bar draws no Medallions plate by default")
	Write("consumables.hideEmpty", false)
	Write("consumables.backing", false)
	Write("consumables.panel", "fit")
	assert(Plate("consumables"), what .. ": Fits the buttons gives the Consumables bar a plate")
	Write("consumables.backing", true)
	assert(not Plate("consumables"), what .. ": Backing strip replaces the Consumables plate")
	Write("consumables.panel", "")
	Write("consumables.hideEmpty", true)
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
	assert(K.Layout.Get(PANEL).attachTo == "actionbars.bar2" and Plate("bar1"), what .. ": the panel attaches to bar 2")
	assert(K.Layout.Update(PANEL, { attachTo = "", width = w + 200 }))
	env.RunTimers()
	K.Layout.Exit(true)
	env.RunTimers()
	local grown = Rect(Plate("bar1"))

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
