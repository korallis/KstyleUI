-- test-unitframes-focus-track.lua: on a full focus plate 120 to 140 units wide with the Power bar on, the mana number takes the current/max's room beside the bar, and the health track then reads its own percentage whole ("100%") instead of the whole "3.9K / 3.9K  100%", which the client cut to "3.9K / ..." after PR #1163 moved the number there. From 160 units wide the current/max keeps its room beside the number and the track still reads "100%"; the current/max is cut there as on staging. The settings preview follows the frame. A compact plate (Birg's at 120 by 76, under its cast bar) keeps staging's health column. Each shown text is judged against the box its geometry gives it, by the kit fonts' real advances: the client cuts a text wider than its box.
local U = dofile("Tools/regression/unitframes_env.lua")
local D = dofile("Tools/regression/databars_env.lua")

local MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 2900, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }
local NARROW = { { 120, 76 }, { 120, 90 }, { 120, 104 }, { 140, 90 } }
local FORMS = {
	{ name = "Medallions plate", narrow = NARROW },
	{ name = "Birg's plate", birg = true, narrow = { { 120, 90 }, { 120, 104 }, { 140, 90 } } },
	{ name = "Frames plate", frames = true, narrow = NARROW },
}
local WIDE = { { 160, 90 }, { 200, 90 } }

local failures = {}
local function Check(ok, message)
	if not ok then failures[#failures + 1] = message end
end

local function Read(env, text)
	return text:IsVisible() and U.Shown(env, text) or nil
end

-- Whether a view's text is hidden, empty or as narrow as its geometry box.
local function Whole(env, view, key)
	local text = view[key]
	local shown = text:IsVisible() and U.Shown(env, text) or ""
	if shown == "" then return true end
	local box = view.geometry and view.geometry[key]
	local path, size = text:GetFont()
	local plain = shown:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	return box ~= nil and D.TextWidth(plain, path, size) <= box.w + 1e-6
end

for _, f in ipairs(FORMS) do
	local env, K, ns = U.New({ frames = f.frames })
	env._textWidth = D.TextWidth
	U.Lockdown(env, ns)
	K.Options.Write("UnitFrames", "focus.style", "plate")
	if f.birg then K.Options.Write("UnitFrames", "focus.castbarHeight", 21) end
	K.Options.Write("UnitFrames", "focus.power", true)
	U.SetUnit(env, "focus", MAGE)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
	local view = ns.Frames.Get("focus").views[1]
	K.Options.Write("UnitFrames", "edit", "focus")
	local pane = ns.Preview.Build(env.UIParent)
	local function Size(size)
		K.Layout.Set("unitframes.focus", "width", size[1])
		K.Layout.Set("unitframes.focus", "height", size[2])
		env.RunTimers()
		pane:Refresh()
		return string.format("%s %dx%d", f.name, size[1], size[2])
	end
	for _, size in ipairs(f.narrow) do
		local where = Size(size)
		assert(not view.geometry.compact, where .. ": a full plate")
		local track = Read(env, view.healthText)
		Check(view.powerText:IsVisible() and Whole(env, view, "powerText"), where .. ": the mana number shows whole")
		Check(track == "100%" and Whole(env, view, "healthText"),
			string.format("%s: the track reads 100%% whole, not %q%s", where, tostring(track), Whole(env, view, "healthText") and "" or " cut short"))
		local preview = pane.views.focus
		Check(Whole(env, preview, "healthText"), string.format("%s: the preview's track reads whole, not %q", where, tostring(Read(env, preview.healthText))))
	end
	-- Positive control: with room beside the number the current/max shows, so the checks above read the split track.
	for _, size in ipairs(WIDE) do
		local where = Size(size)
		local track, sub = Read(env, view.healthText), Read(env, view.healthSub)
		assert(track == "100%" and sub == "3.9K / 3.9K" and Whole(env, view, "healthText"),
			string.format("%s: positive control, the track reads 100%% whole beside the current/max, got %q and %q", where, tostring(track), tostring(sub)))
		assert(Read(env, pane.views.focus.healthSub) ~= nil and Whole(env, pane.views.focus, "healthText"), where .. ": positive control, the preview splits its track whole")
	end
	local cut = { IsVisible = function() return true end, GetFont = function() return view.healthText:GetFont() end,
		_calls = { { method = "SetText", args = { "3.9K / 3.9K  100%", n = 1 } } } }
	assert(not Whole(env, { geometry = { healthText = { w = 40 } }, healthText = cut }, "healthText"),
		"positive control: 3.9K / 3.9K  100% in a 40-unit box is caught")
	assert(#env._errors == 0 and K.ErrorCount() == 0, f.name .. ": no error: " .. tostring(env._errors[1]))
end

assert(#failures == 0, #failures .. " checks fail:\n" .. table.concat(failures, "\n"))
print("ok unitframes focus track: on 120 to 140 unit focus plates with the Power bar on, the track reads 100% whole beside the mana number, live and in the preview")
