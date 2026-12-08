-- test-actionbars-medallions-panels.lua: the per-bar Panel choice under Medallions (the backdrop plan's part 3, from a player who asked to pick a backdrop and arrange the bars on it). Left alone, every bar keeps the panel it drew before the choice existed: pet, stance and bar 3 fitted, bars 4 to 6 on their rails bare, joined bars 1 and 2 on the slab with no row, and detached bars 1 and 2 fitted. None takes away only that bar's panel and leaves the crest. Free size makes actionbars.<bar>.panel a live resizable Layout element whose first rect is the fitted panel, the plate follows the element's size and place, the size is saved, the plate still hides with its bar and under Backing strip, a reset returns it to the fit, and Fits the buttons takes the element off Layout Mode and refits the plate.
local Scene = dofile("Tools/render/scene.lua")

local original, measured = dofile, nil
_G.dofile = function(path)
	local result = original(path)
	if path == "Tools/render/scenes/_common.lua" then
		local force = result.ForceScreen
		result.ForceScreen = function(env, ...)
			measured = env
			return force(env, ...)
		end
	end
	return result
end
_G.RENDER_SCENE_LIB = true
_G.RENDER_SCREEN = { width = 1920, height = 1080, size = "auto" }

local Hud = dofile("Tools/render/scenes/hud.lua")
local _, ns = Hud.Module("actionbars", Hud.Options({ layout = "DPS", class = "MAGE", applyPreset = true }))
local K, Slab = measured.KstyleUI, ns.Slab
local PANEL = "actionbars.bar1.panel"
local pixel = 768 / 1080

local function Settle() measured.RunTimers() end
local function Write(key, value) K.Options.Write("ActionBars", key, value); Settle() end
local function Shown(key) local plate = Slab.sides[key]; return plate ~= nil and plate:IsShown() end
local function Rect(frame) return assert(Scene.RectSolver(measured):rect(frame), "the plate is placed") end
local function Near(a, b, what)
	for i = 1, 4 do
		assert(math.abs(a[i] - b[i]) <= pixel * 1.01, string.format("%s: edge %d is %.3f, want %.3f", what, i, a[i], b[i]))
	end
end

-- A pet out and two forms, so the pet and stance bars show: with no pet or no form a bar hides, and its panel with it.
measured._game.petExists = true
measured._game.forms = { { texture = 132349, spellID = 2457, isActive = true }, { texture = 132341, spellID = 71 } }
measured.FireEvent("UPDATE_SHAPESHIFT_FORMS")
measured.RunStateDrivers()
Settle()

-- Left alone: the panels drawn before the choice existed.
for _, key in ipairs({ "pet", "stance", "bar3" }) do
	if ns.Config(key).enabled then assert(Shown(key), key .. " keeps its fitted panel by default") end
end
for _, key in ipairs({ "bar4", "bar5", "bar6" }) do assert(not Shown(key), key .. " on its rail has no panel by default") end
assert(not Shown("bar1") and not Shown("bar2") and Slab.frame:IsShown(), "joined bars 1 and 2 wear the slab, not panels of their own")
assert(not K.Layout.Live(PANEL), "no panel element is in Layout Mode by default")

local row = assert(K.Options.Row("ActionBars", "bar1.panel"), "bar 1 has a Panel row")
local settings = K.Store.Module("ActionBars")
settings.editBar = "bar1"
assert(not row.showWhen(settings), "joined bar 1 shows no Panel row: the slab is its panel")
settings.editBar = "pet"
assert(K.Options.Row("ActionBars", "pet.panel").showWhen(settings), "the pet bar shows its Panel row under Medallions")
local labels = {}
for _, option in ipairs(K.Options.Row("ActionBars", "bar6.panel").options()) do labels[option.value] = option.label end
assert(labels[""] == "None" and labels.fit == "Fits the buttons" and labels.free == "Free size" and labels.none == nil,
	"bar 6's untouched choice reads None, its default, among three choices")

Write("slab", false)
settings.editBar = "bar1"
assert(row.showWhen(settings), "detached bar 1 shows its Panel row")
assert(Shown("bar1") and Shown("bar2"), "detached bars 1 and 2 each get a fitted panel by default")
local fitted = Rect(Slab.sides.bar1)

Write("bar2.panel", "none")
assert(not Shown("bar2") and Shown("bar1"), "None takes away only bar 2's panel")
assert(Slab.hub:IsShown(), "the crest stays when bar 2 has no panel")

Write("bar1.panel", "free")
assert(K.Layout.Live(PANEL), "Free size puts bar 1's panel in Layout Mode")
local el = K.Layout.Element(PANEL)
assert(el.opts.resizable and el.opts.minWidth == 24 and el.opts.minHeight == 24 and not el.opts.aspect, "the panel resizes freely down to 24 by 24")
assert(Slab.sides.bar1:GetParent() == ns.bars.bar1.header, "the free plate stays a child of bar 1's header, so it fades and hides with the bar")
Near(Rect(Slab.sides.bar1), fitted, "on first use the free panel is the fitted panel")

local left, _, width, height = K.Layout.Rect(PANEL)
assert(K.Layout.Update(PANEL, { width = width + 300, height = height + 40, x = left - 150 }))
Settle()
local frame = K.Layout.Element(PANEL).frame
local _, _, grownWidth, grownHeight = K.Layout.Rect(PANEL)
assert(math.abs(grownWidth - width - 300) < 1 and math.abs(grownHeight - height - 40) < 1, "Layout resizes the panel element")
Near(Rect(Slab.sides.bar1), Rect(frame), "the plate covers the resized and moved panel element")
assert(Rect(Slab.sides.bar1)[3] - Rect(Slab.sides.bar1)[1] > fitted[3] - fitted[1] + 100, "the plate grew past the fitted panel")
assert(K.Layout.Saved(PANEL).width == width + 300, "the free size is saved with the layout")

Write("bar1.backing", true)
assert(not Shown("bar1"), "Backing strip still replaces a free panel")
Write("bar1.backing", false)
assert(Shown("bar1"), "turning Backing strip off brings the free panel back")
assert(K.Layout.Set("actionbars.bar1", "shown", "never"))
Settle()
assert(not Slab.sides.bar1:IsVisible() and Slab.hub:IsShown(), "a hidden bar 1 hides its free panel and the crest stays")
assert(K.Layout.Set("actionbars.bar1", "shown", "always"))
Settle()
assert(Slab.sides.bar1:IsVisible(), "bar 1 shown again shows its free panel")

K.Layout.Reset(PANEL)
Settle()
Near(Rect(Slab.sides.bar1), fitted, "a reset free panel returns to the fitted panel")

Write("bar1.panel", "fit")
assert(not K.Layout.Live(PANEL), "Fits the buttons takes the panel out of Layout Mode")
Near(Rect(Slab.sides.bar1), fitted, "Fits the buttons draws the fitted panel again")

Write("slab", true)
assert(not Shown("bar1") and not K.Layout.Live(PANEL) and Slab.frame:IsShown(), "joined again, bar 1 wears the slab")

print("actionbars medallions panels ok")
