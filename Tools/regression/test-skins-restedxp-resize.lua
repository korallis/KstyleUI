-- test-skins-restedxp-resize.lua: when the Interface size changes while RestedXP's guide shows, the guide card measures each step line again at its new width, so a line that now wraps keeps its second row inside its own line instead of drawing it over the next, and a line that no longer wraps leaves no blank row. The bug: a 1280x1024 render of the reference HUD, whose automatic Interface size stepped down to 52.73% once Extra bars went on, drew "Talk to Aarnor Galestrike" wrapped over "Train your class spells". RestedXP measures its step lines only when it lays its steps out (GuideWindow.lua UpdateText, and again after a player's own resize, 410-419); the rail set the window's new width after that. Each resized card must match a card that booted at the new size.
local S = dofile("Tools/regression/skins_env.lua")
local Fake = dofile("Tools/regression/restedxp_fake.lua")
local Scene = dofile("Tools/render/scene.lua")

-- The reference picture's step as RestedXP's guide file writes it (Tools/render/scenes/_reference.lua).
local STEP = { title = "Step 134", elements = {
	{ text = "|Tinterface/worldmap/chatbubble_64grey.blp:20|tTalk to |cRXP_FRIENDLY_Aarnor Galestrike::254082|r" },
	{ text = "Train your class spells" },
} }
-- At 1920x1080 the first line fits one row of the card at 100% and wraps to two at 60%, the smallest size.
local ROWS = { [1] = 1, [0.6] = 2 }

local function Boot(size)
	local rxp
	local env, K = S.New({
		width = 1920, height = 1080, uiScale = 1,
		saved = { version = 12, profiles = { Default = { Appearance = { uiScale = size, uiScaleAuto = false }, Layout = { preset = "DPS" } } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} },
		setup = function(e)
			e._textWidth = function(text, path, fontSize) return Scene.TextWidth(text, fontSize, path) end
			rxp = Fake.Install(e, {})
		end,
	})
	K.Modules.Enable("Skins")
	rxp.fake.guide({ STEP })
	rxp.SetStep()
	env.RunTimers()
	S.W.Settle(env)
	env.RunTimers()
	return env, K, rxp
end

local function Settle(env)
	env.RunTimers()
	S.W.Settle(env)
	env.RunTimers()
end

-- Lines(rxp) -> each step line: its frame, its text's rows, and where the text's drawn rows end.
local function Lines(rxp)
	local lines = {}
	for i, element in ipairs(rxp.RXPFrame.CurrentStepFrame.framePool[1].elements) do
		local text = element.text
		if element:IsShown() and text:GetText() then
			lines[i] = { frame = element, rows = text:GetNumLines(), height = element:GetHeight(), top = text:GetTop(), bottom = text:GetTop() - text:GetStringHeight() }
		end
	end
	return lines
end

for _, change in ipairs({ { 1, 0.6 }, { 0.6, 1 } }) do
	local from, to = change[1], change[2]
	local what = string.format("Interface size %d%% to %d%%", from * 100, to * 100)
	local _, _, twin = Boot(to)
	local want = Lines(twin)
	local env, K, rxp = Boot(from)
	assert(Lines(rxp)[1].rows == ROWS[from], what .. ": the first line takes " .. ROWS[from] .. " rows before the change")
	K.Options.Write("Appearance", "uiScale", to)
	Settle(env)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. tostring(env._errors[1]))
	local lines = Lines(rxp)
	assert(#lines == 2, what .. ": both step lines show")
	assert(lines[1].rows == ROWS[to], what .. ": the first line takes " .. ROWS[to] .. " rows after the change, got " .. tostring(lines[1].rows))
	for i, line in ipairs(lines) do
		assert(line.bottom >= line.frame:GetBottom() - 0.01, string.format("%s: line %d's text ends inside its own line, text to %.2f, line to %.2f", what, i, line.bottom, line.frame:GetBottom()))
		assert(math.abs(line.height - want[i].height) < 0.01, string.format("%s: line %d is as tall as on a card that booted at %d%%, got %.2f, want %.2f", what, i, to * 100, line.height, want[i].height))
	end
	assert(lines[1].bottom >= lines[2].top, string.format("%s: the first line's rows end above the second line, %.2f under %.2f", what, lines[1].bottom, lines[2].top))
end

print("skins restedxp resize ok")
