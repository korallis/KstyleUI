-- test-skins-line-cards.lua: Skins > Thin-line cards (cards.line, off by default; Birg's bundle turns it on). On, the quest card and the RestedXP guide card drop their glass for the bare card's feathered backing, their caps wear the thin-line frames' label face in capitals, outlined, and their lines the label face (numbers the number face), outlined; text outside the two cards keeps the skin's faces. Off again, the glass, the faces and the outlines all come back.
local Boot = dofile("Tools/regression/questcard_guide_env.lua")

local R = Boot({ width = 1920, height = 1080 })
local env, K, ns, rxp = R.env, R.K, R.ns, R.rxp
local Style, Widgets, Tokens = ns.Style, K.Widgets, K.Tokens

local function shown(slice)
	return slice ~= nil and slice[1] ~= nil and slice[1]:IsShown()
end

local function Face(text)
	local path, _, flags = text:GetFont()
	return path, flags
end

assert(K.Options.Default("Skins", "cards.line") == false and Style.Line() == false, "Thin-line cards is off by default")
local schemaRow
for _, row in ipairs(Style.Rows()) do
	if row.key == "cards.line" then schemaRow = row end
end
assert(schemaRow and schemaRow.type == "toggle", "Thin-line cards has its row in the shared look")

local parts = ns.Quests.Parts()
local glass, cap = parts.glass, parts.cap
local row = ns.Quests.Rows()[1]
local guide = rxp.RXPFrame
local guideGlass = K.Skin.Parts(guide).backdrop
local guideCap = ns.RestedXP.Chrome.Path(guide).cap
local step = guide.CurrentStepFrame.framePool[1].elements[1].text
assert(row and row:IsVisible() and guideGlass and guideGlass.chrome and step, "the quest card, its first row and the guide card show")

local body, caps, number = (Style.Font("body")), (Style.Font("caps")), (Tokens.Font("number"))
local before = {
	title = { Face(row.title) }, line = { Face(row.lines[1].text) }, count = { Face(row.lines[1].count) },
	cap = { Face(cap.label) }, guideCap = { Face(guideCap.label) }, step = { Face(step) },
}
assert(glass.chrome.visible and guideGlass.chrome.visible, "off, both cards keep their glass")
assert(not shown(glass.bareScrim) and not shown(guideGlass.bareScrim), "and no bare backing")
assert(before.title[1] == body and before.step[1] == body, "off, the lines take the skin's body face")
assert(before.cap[1] ~= Widgets.LabelFace(), "off, the cap keeps its caps face")

-- A skinned text outside the two cards, for the scope check.
local outside = Widgets.FontString(env.UIParent, "OVERLAY")
Style.ApplyFont(outside, "body", 12)

-- Switched off without a reload, the RestedXP guide keeps its look through a Thin-line cards change; on again, it takes the current one.
K.Options.Write("Skins", "restedXP.enabled", false)
R.settle()
assert(guideGlass.chrome.visible, "the reload prompt leaves the existing guide glass in place")
K.Options.Write("Skins", "cards.line", true)
R.settle()
assert(guideGlass.chrome.visible and not guideGlass.bareOn,
	"changing Thin-line cards repainted the switched-off RestedXP skin")
assert(not guideCap.lineFace and (Face(step)) == before.step[1], "nor its cap or steps, got " .. tostring((Face(step))))
K.Options.Write("Skins", "restedXP.enabled", true)
R.settle()
assert(not guideGlass.chrome.visible and guideGlass.bareOn and guideCap.lineFace and (Face(step)) == Widgets.LabelFace(),
	"switched on again, the guide takes the current Thin-line cards choice")
K.Options.Write("Skins", "cards.line", true)
R.settle()
assert(#env._errors == 0 and K.ErrorCount() == 0, "the switch raised no error: " .. tostring(env._errors[1]))
assert(Style.Line(), "Thin-line cards is on")

local label = Widgets.LabelFace()
for which, pair in pairs({ quest = { glass, cap }, guide = { guideGlass, guideCap } }) do
	local g, c = pair[1], pair[2]
	assert(not g.chrome.visible and g.bareOn, which .. ": the glass gives way")
	assert(shown(g.bareScrim), which .. ": to the bare card's feathered backing")
	local path, flags = Face(c.label)
	assert(c.lineFace and path == label and flags == "OUTLINE", which .. ": the cap wears the label face, outlined, got " .. tostring(path) .. " " .. tostring(flags))
	assert(c.label:GetText() == c.label:GetText():upper(), which .. ": in capitals")
end
for name, text in pairs({ title = row.title, line = row.lines[1].text, step = step }) do
	local path, flags = Face(text)
	assert(path == label and flags == "OUTLINE", name .. ": the line wears the label face, outlined, got " .. tostring(path) .. " " .. tostring(flags))
end
local countPath, countFlags = Face(row.lines[1].count)
assert(countPath == number and countFlags == "OUTLINE", "a count wears the number face, outlined, got " .. tostring(countPath))

Style.ApplyFont(outside, "body", 12)
assert((Face(outside)) == body, "a skinned text outside the cards keeps the body face")
assert(not Style.InLine(outside) and Style.InLine(row.title) and Style.InLine(step), "only the cards' text is in a line card")

-- A text-size or theme pass keeps the line faces.
Style.RestyleAll()
R.settle()
assert((Face(row.title)) == label and (Face(cap.label)) == label and (Face(guideCap.label)) == label, "a restyle keeps the line faces")
assert(not glass.chrome.visible and not guideGlass.chrome.visible, "and the bare cards")

-- Off: everything comes back.
K.Options.Write("Skins", "cards.line", false)
R.settle()
assert(glass.chrome.visible and guideGlass.chrome.visible, "off, the glass is back")
assert(not shown(glass.bareScrim) and not shown(guideGlass.bareScrim), "and the backing hides")
assert(not cap.lineFace and not guideCap.lineFace, "the caps leave the label face")
for name, text in pairs({ title = row.title, line = row.lines[1].text, count = row.lines[1].count, cap = cap.label, guideCap = guideCap.label, step = step }) do
	local path, flags = Face(text)
	assert(path == before[name][1] and flags == before[name][2], name .. ": the face and outline are back, got " .. tostring(path) .. " " .. tostring(flags))
end
assert(caps ~= nil and number ~= nil, "the kit's faces resolve")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("ok skins line cards: bare quest and guide cards in the line faces, scoped, and back")
