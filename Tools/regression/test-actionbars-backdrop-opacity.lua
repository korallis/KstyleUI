-- test-actionbars-backdrop-opacity.lua: a player asked to fade the action-bar backdrops to fully transparent. Action Bars > Backdrop opacity fades the Medallions slab, the side panels, the backing strips and the Frames tray card, never the buttons or the crest; it keeps its value across a profile switch, a reload and combat, and its default leaves every backdrop as it was.
local AB = dofile("Tools/regression/actionbars_env.lua")

local function Start(saved)
	local env, K, ns = AB.New({ width = 1920, height = 1080, class = "WARLOCK", saved = saved })
	AB.Hiding(env)
	AB.Enable(env, K)
	env.RunTimers()
	return env, K, ns
end

local function Clean(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0 and #env._blocked == 0, what .. ": " .. AB.Errors(env))
end

-- The Consumables bar's backing strip is the plain frame under its header that wears a chrome; its buttons wear one too.
local function ConsumablesBacking(ns)
	for _, child in ipairs({ ns.Consumables.header:GetChildren() }) do
		if child.chrome and child:GetObjectType() == "Frame" then
			return child
		end
	end
end

-- Faded(ns, alpha, what) -> panels, strips: checks every shown backdrop the setting owns stands at alpha and counts
-- the side panels and backing strips it saw. A hidden plate or strip takes the opacity as it is laid out to show.
local function Faded(ns, alpha, what)
	local Slab = ns.Slab
	local slice = assert(Slab.frame.slice, what .. ": the slab draws its nine-slice plate")
	for i = 1, #slice do
		assert(slice[i]:GetAlpha() == alpha, string.format("%s: slab piece %d is at %s, want %s", what, i, tostring(slice[i]:GetAlpha()), alpha))
	end
	local panels, strips = 0, 0
	for key, plate in pairs(Slab.sides or {}) do
		if plate:IsVisible() then
			panels = panels + 1
			for i = 1, #plate.slice do
				assert(plate.slice[i]:GetAlpha() == alpha, what .. ": the " .. key .. " panel piece " .. i .. " is at " .. tostring(plate.slice[i]:GetAlpha()))
			end
		end
	end
	for _, def in ipairs(ns.BARS) do
		local bar = ns.bars[def.key]
		if bar and bar.backing:IsVisible() then
			strips = strips + 1
			assert(bar.backing:GetAlpha() == alpha, what .. ": the " .. def.key .. " backing strip is at " .. tostring(bar.backing:GetAlpha()))
		end
	end
	local consumables = ConsumablesBacking(ns)
	if consumables and consumables:IsVisible() then
		strips = strips + 1
		assert(consumables:GetAlpha() == alpha, what .. ": the Consumables backing strip is at " .. tostring(consumables:GetAlpha()))
	end
	return panels, strips
end

-- Everything(ns, alpha, what) checks the slab, bar 3's panel, and the bar 6 and Consumables strips all stand at alpha.
local function Everything(ns, alpha, what)
	local panels, strips = Faded(ns, alpha, what)
	assert(panels == 1 and strips == 2, string.format("%s: saw %d panel(s) and %d strip(s), want bar 3's panel and two strips", what, panels, strips))
end

local env, K, ns = Start()
local Slab = ns.Slab
local cfg = K.Store.Module("ActionBars")
local function Write(key, value) K.Options.Write("ActionBars", key, value); env.RunTimers() end

-- Default: every backdrop draws as it did before the setting existed.
assert(cfg.backdropAlpha == 1, "Backdrop opacity starts at 1, got " .. tostring(cfg.backdropAlpha))
assert(Slab.frame:IsShown() and Slab.hub:IsShown(), "Medallions shows the slab and its crest")
-- A bar wears its panel or its backing strip, never both: bar 3 takes a panel and bar 6 a strip.
Write("bar3.enabled", true)
Write("bar3.panel", "fit")
Write("bar6.enabled", true)
Write("bar6.backing", true)
-- With no consumables in the bags the Consumables bar builds only when told to show its empty slots.
Write("consumables.hideEmpty", false)
assert(Slab.sides.bar3 and Slab.sides.bar3:IsVisible(), "bar 3 wears its own panel")
assert(ns.bars.bar6.backing:IsShown() and ConsumablesBacking(ns):IsShown(), "bar 6 and the Consumables bar wear backing strips")
Everything(ns, 1, "default")

local slabAlpha, hubAlpha = Slab.frame:GetAlpha(), Slab.hub:GetAlpha()
local button = ns.bars.bar1.buttons[1]
local buttonAlpha = button:GetAlpha()

-- At 0 only the buttons and the crest show.
Write("backdropAlpha", 0)
Everything(ns, 0, "at 0")
assert(Slab.frame:IsShown() and Slab.frame:GetAlpha() == slabAlpha, "at 0: the slab frame keeps its alpha, which clean-screen rest owns")
assert(Slab.hub:IsShown() and Slab.hub:GetAlpha() == hubAlpha, "at 0: the crest keeps its alpha")
assert(button:IsShown() and button:GetAlpha() == buttonAlpha, "at 0: the buttons keep their alpha")

Write("backdropAlpha", 0.5)
Everything(ns, 0.5, "at 0.5")

-- A plate laid out again keeps the chosen opacity.
Write("bar3.panel", "free")
Everything(ns, 0.5, "a free panel")

-- The slider works in combat: it only sets texture and frame alpha.
env.SetCombat(true)
Write("backdropAlpha", 0.25)
Everything(ns, 0.25, "in combat")
env.SetCombat(false)
env.RunTimers()
Everything(ns, 0.25, "after combat")
Clean(env, K, "in combat")

-- A fresh profile starts at the default, and the old profile brings its opacity back.
Write("backdropAlpha", 0)
local name = K.Store.ProfileName()
assert(K.Store.SetProfile("Fresh"))
env.RunTimers()
-- A new profile starts with Action Bars off; switched on, it draws every backdrop at the default.
AB.Enable(env, K)
assert(K.Store.Module("ActionBars").backdropAlpha == 1, "the fresh profile starts at 1")
Faded(ns, 1, "fresh profile")
assert(K.Store.SetProfile(name))
env.RunTimers()
Everything(ns, 0, "back on the profile")

-- The Frames tray card follows the same setting.
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(ns.Tray.card:IsShown(), "Frames shows the tray card")
assert(ns.Tray.card:GetAlpha() == 0, "Frames: the tray card is at " .. tostring(ns.Tray.card:GetAlpha()))
Write("backdropAlpha", 0.75)
assert(ns.Tray.card:GetAlpha() == 0.75, "Frames: the tray card follows the slider, got " .. tostring(ns.Tray.card:GetAlpha()))
Write("backdropAlpha", 0)
K.Options.Write("HudStyle", "style", "medallions")
env.RunTimers()
Clean(env, K, "first session")

-- A reload from saved data draws the backdrops faded from the first frame.
local renv, RK, rns = Start(AB.CoreEnv.DeepCopy(env.KstyleUIDB))
assert(RK.Store.Module("ActionBars").backdropAlpha == 0, "reload: the setting is saved")
Everything(rns, 0, "reload")
Clean(renv, RK, "reload")

print("PASS test-actionbars-backdrop-opacity")
