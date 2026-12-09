-- test-spike-statefont.lua: the statefont spike records a window button's label font through every state, counts the
-- label hooks the swap runs in both harness modes, leaves the button as it found it, and its report finds a difference.
local SpikeEnv = dofile("Tools/regression/spike_env.lua")
local Report = dofile("Tools/spikes/statefont_report.lua")

local FACE, SKIN_FACE = "Fonts\\FRIZQT__.TTF", "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Barlow.ttf"

local function Font(env, name, face, size)
	local font = env.CreateFont(name)
	font:SetFont(face or FACE, size or 12, "")
	return font
end

-- A game menu with one button whose template gives it Blizzard's three state fonts.
local function GameMenu(env, opts)
	opts = opts or {}
	local normal, highlight, disabled = Font(env, "GameFontNormal"), Font(env, "GameFontHighlight"), Font(env, "GameFontDisable")
	if opts.held then
		normal = Font(env, "KstyleUISkinButtonFont1", SKIN_FACE, 14)
		highlight = Font(env, "KstyleUISkinButtonFont2", SKIN_FACE, 14)
		disabled = Font(env, "KstyleUISkinButtonFont3", SKIN_FACE, 14)
	end
	local menu = env.CreateFrame("Frame", "GameMenuFrame", env.UIParent)
	local button = env.CreateFrame("Button", nil, menu)
	menu.Settings = button
	local label = button:CreateFontString(nil, "OVERLAY")
	button:SetFontString(label)
	button:SetNormalFontObject(normal)
	button:SetHighlightFontObject(highlight)
	button:SetDisabledFontObject(disabled)
	label:SetFontObject(normal)
	label:SetText("Settings")
	button:SetButtonState("NORMAL")
	return button, label
end

local function Pointer(env, button, over)
	button._mouseOver = over
	env.PointerOver(button, over)
	env.RunTickers(1)
end

local function Run(opts)
	local env, ns = SpikeEnv({ stateFontHooks = opts.hooks })
	local button = GameMenu(env, opts)
	if opts.locked then
		button:LockHighlight()
	end
	env.Slash("statefont")
	local run = env.LastRun()
	assert(run.spike == "statefont" and ns.active.statefont, "statefont runs until stopped")
	env.RunTickers(1)
	assert(run.results.buttons and #run.results.buttons == 1, "statefont records the game menu's one button")
	return env, run, button, ns
end

-- Skip mode, the harness's default: each state shows its font, and no swap runs the label's hooks.
local env, run, button, ns = Run({})
local entry = run.results.buttons[1]
assert(entry.window == "GameMenuFrame" and entry.path == "GameMenuFrame.Settings" and entry.label == "Settings", "names the button")
assert(entry.stateFonts.normal == "GameFontNormal" and entry.stateFonts.highlight == "GameFontHighlight"
	and entry.stateFonts.disabled == "GameFontDisable", "records the button's state fonts")
local want = { rest = "GameFontNormal", lock = "GameFontHighlight", unlock = "GameFontNormal", pushed = "GameFontNormal",
	released = "GameFontNormal", disabled = "GameFontDisable", enabled = "GameFontNormal" }
for step, font in pairs(want) do
	assert(entry[step] and entry[step].font == font, step .. ": expected " .. font .. ", got " .. tostring(entry[step] and entry[step].font))
	assert(entry[step].face == FACE and entry[step].size == 12, step .. ": face and size recorded")
end
assert(entry.lock.fired.SetFontObject == 0 and entry.disabled.fired.SetFontObject == 0, "skip mode runs no label hook on a swap")
assert(button:IsEnabled() and not button:IsHighlightLocked() and button:GetButtonState() == "NORMAL", "the button is left as found")
assert(run.results.skins == "KstyleUI not loaded", "records that KstyleUI is not loaded")
Pointer(env, button, true)
Pointer(env, button, false)
assert(entry.hovers == 1 and entry.hover.font == "GameFontHighlight" and entry.leave.font == "GameFontNormal", "follows the pointer")
local measured = run.results.measurements
assert(measured.ownLookAfterSetFontObject.textColor[2] == 1, "measures what SetFontObject does to a string's own look")
assert(measured.fontString and measured.font and measured.editBox and measured.copiedFamily, "takes DC-11's look measurements")
local lines, differences = Report.Read(env.KstyleUISpikeDB)
assert(lines and differences == 0, "the report finds no difference in a run the harness made: " .. table.concat(lines or {}, "\n"))
assert(table.concat(lines, "\n"):find("without the label's Lua hooks", 1, true), "the report names the skip rule")

-- The report's positive control: a hover font the prediction does not give is a difference.
entry.hover.font = "GameFontNormal"
lines, differences = Report.Read(env.KstyleUISpikeDB)
assert(differences == 1 and table.concat(lines, "\n"):find("hover: font GameFontNormal, predicted GameFontHighlight", 1, true),
	"the report lists a wrong hover font")
env.Slash("stop")
assert(not ns.active.statefont and env.LiveTickers() == 0, "stop ends the poll")

-- Run mode: the same swaps run the label's SetFontObject hook, and the report names that rule.
env, run = Run({ hooks = true })
entry = run.results.buttons[1]
assert(entry.lock.fired.SetFontObject == 1 and entry.disabled.fired.SetFontObject == 1, "run mode runs the label hook on each swap")
lines, differences = Report.Read(env.KstyleUISpikeDB)
assert(differences == 0 and table.concat(lines, "\n"):find("runs the label's Lua hooks", 1, true), "the report names the run rule")

-- A button the skin holds keeps one face and size; the report catches a size change.
env, run = Run({ held = true })
entry = run.results.buttons[1]
assert(entry.lock.font == "KstyleUISkinButtonFont2" and entry.lock.size == 14, "a held button shows the skin's highlight font")
lines, differences = Report.Read(env.KstyleUISpikeDB)
assert(differences == 0, "a held button matches: " .. table.concat(lines, "\n"))
entry.lock.size = 12
lines, differences = Report.Read(env.KstyleUISpikeDB)
assert(differences == 1 and table.concat(lines, "\n"):find("lock: " .. SKIN_FACE .. " 12, rest", 1, true), "the report lists a size change")

-- A highlight locked before the probe is locked again after it.
env, run, button = Run({ locked = true })
entry = run.results.buttons[1]
assert(entry.wasLocked == true and entry.rest.font == "GameFontHighlight", "records a locked highlight at rest")
assert(button:IsHighlightLocked(), "the probe locks the highlight again")
lines, differences = Report.Read(env.KstyleUISpikeDB)
assert(differences == 0, "a locked rest matches: " .. table.concat(lines, "\n"))

-- No statefont run, no report.
assert(Report.Read({ runs = { { spike = "fonts", results = {} } } }) == nil, "the report needs a statefont run")

print("spike statefont ok: both harness modes, a held button, a locked highlight and the report's controls")
