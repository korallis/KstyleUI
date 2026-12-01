-- test-options-interface-size.lua: with Auto off, General > Size > Interface size reads its value, both ends and the
-- typed value as whole percents on 1080-, 1117- and 2234-line screens, and its value stays inside the settings row.
-- The slider steps in whole pixels, 1080 / (16 * screen height) of size, which never ends as a decimal: the readout
-- once drew ten decimals (1.3898836168 at 3456x2234) and its last digit ran past the row's right edge.
local Scene = dofile("Tools/render/scene.lua")
local O = dofile("Tools/regression/options_env.lua")
local D = dofile("Tools/regression/databars_env.lua")
local W = O.W

local EPS = 0.01

-- Each screen's chosen size, then the step it snaps to and the ends, from the step 1080 / (16 * height):
-- 1080 lines: 0.0625; 0.9 is 14 steps (0.875), the ends are 10 and 24 steps (0.625, 1.5).
-- 1117 lines: 0.06043; 1 is 17 steps (1.0273), the ends are 10 and 24 steps (0.6043, 1.4503).
-- 2234 lines: 0.03021; 1.4 is 46 steps (1.3899), the ends are 20 and 49 steps (0.6043, 1.4805), and 1.5, the largest
-- size, is the top end, where the readout sits furthest right.
-- Typing 120 asks for 1.2: 19 steps (1.1875) at 1080 lines, 20 steps at 1117 and 40 at 2234 (1.2086 both).
local SCREENS = {
	{ width = 1920, height = 1080, size = 0.9, value = "88%", low = "63%", high = "150%", typed = "88", after = 1.1875, shown = "119%" },
	{ width = 1728, height = 1117, size = 1, value = "103%", low = "60%", high = "145%", typed = "103", after = 1.2086, shown = "121%" },
	{ width = 3456, height = 2234, size = 1.4, value = "139%", low = "60%", high = "148%", typed = "139", after = 1.2086, shown = "121%" },
	{ width = 3456, height = 2234, size = 1.5, value = "148%", low = "60%", high = "148%", typed = "148", after = 1.2086, shown = "121%" },
}

local function rect(env, object)
	local x, y, w, h = Scene.Rect(env, object)
	assert(x, "the rect of " .. tostring(object) .. " resolves")
	return { left = x, top = y, right = x + w, bottom = y + h }
end

for _, screen in ipairs(SCREENS) do
	local where = screen.width .. "x" .. screen.height
	local env, K, ns = O.New({
		width = screen.width, height = screen.height, uiScale = 768 / 1080, size = "auto",
		saved = { version = 50, account = { setupSeen = true }, profiles = { Default = { Appearance = { uiScaleAuto = false, uiScale = screen.size } } } },
	})
	env._textWidth = D.TextWidth
	local function settle()
		env.RunTimers()
		W.Settle(env)
		env.RunTimers()
	end
	assert(K.Options.Open("General"))
	settle()
	-- The size row, scrolled into view: a new size rescales the list, which hands its row frames to other settings.
	local function sizeRow()
		local parts = ns.Window.Parts()
		for index, item in ipairs(ns.Window.State().items) do
			if item.module == "Appearance" and item.key == "uiScale" then
				parts.content:ScrollToIndex(index, true, "TOP")
				settle()
				break
			end
		end
		for _, candidate in ipairs(parts.content.rows) do
			if candidate:IsShown() and candidate.item and candidate.item.module == "Appearance" and candidate.item.key == "uiScale" then return candidate end
		end
		error(where .. ": the Interface size row shows with Auto off")
	end
	local row = sizeRow()
	local slider = row.controls.slider
	local texts = { value = slider.readout, low = slider.minText, high = slider.maxText }
	for _, name in ipairs({ "value", "low", "high" }) do
		assert(texts[name]:GetText() == screen[name], where .. ": the " .. name .. " reads " .. screen[name] .. ", got " .. tostring(texts[name]:GetText()))
	end

	Scene.Build(env)
	local box = rect(env, row)
	for _, name in ipairs({ "value", "low", "high" }) do
		local text = rect(env, texts[name])
		assert(text.left >= box.left - EPS and text.right <= box.right + EPS, string.format("%s: the %s %s spans %.1f to %.1f, outside the row's %.1f to %.1f",
			where, name, texts[name]:GetText(), text.left, text.right, box.left, box.right))
	end

	W.Click(slider.valueButton)
	assert(slider.edit:IsShown() and slider.edit:GetText() == screen.typed, where .. ": typing starts from " .. screen.typed .. ", got " .. tostring(slider.edit:GetText()))
	slider.edit:SetText("120")
	slider.edit:GetScript("OnEnterPressed")(slider.edit)
	settle()
	local saved = K.Options.Read("Appearance", "uiScale")
	assert(math.abs(saved - screen.after) < 1e-4, where .. ": typed 120 saves the step nearest 1.2, " .. screen.after .. ", got " .. tostring(saved))
	local readout = sizeRow().controls.slider.readout
	assert(readout:GetText() == screen.shown, where .. ": the readout shows the typed size as " .. screen.shown .. ", got " .. tostring(readout:GetText()))
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
end

print("options interface size ok")
