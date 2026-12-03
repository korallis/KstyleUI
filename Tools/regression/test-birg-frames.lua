-- test-birg-frames.lua: Birg under the Frames HUD style is DPS: picking Frames on General after Birg, out of combat or once combat ends, gives the bundle back and leaves every element where DPS under Frames puts it, Birg's Frames fit is DPS's on the ten test screens, and Medallions puts Birg back on; and every order of picking Birg and DPS with picking Frames and Medallions leaves the style, each HudStyle.FRAMES_LOOK key and its mark where the same journey without Birg (DPS picked under Medallions in its place) leaves them.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local SCREENS = {
	{ 1280, 720 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 1080 }, { 5120, 1440 },
	{ 3840, 2160 }, { 2383, 1540 }, { 3456, 2234 },
}

local function NoErrors(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end

local function Pick(env, K, layout, style)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = layout, style or K.HudStyle.Current()
	assert(K.Setup.Apply(choice), "Setup.Apply refused " .. layout)
	env.RunTimers()
end

local function Style(env, K, style)
	K.Options.Write("HudStyle", "style", style)
	env.RunTimers()
end

-- Part 1, every addon loaded: Birg, then Frames, in and out of combat, against DPS under Frames.

local DEFAULTS = {}
do
	local edit = { saved = {}, active = 1 }
	local env, K = Suite.New(nil, 1920, 1080, function(e)
		e.SetQuiet(true)
		e.SetCallLog(false)
		EditModeFake.Install(e, edit)
	end)
	NoErrors(env, K, "suite boot")
	for _, name in ipairs({ "UnitFrames", "ActionBars", "Crest", "Cooldowns", "Minimap", "DataBars", "Meters", "GroupFrames", "Auras", "Chat", "QoL",
		"CombatText", "Tooltips", "Nameplates" }) do
		local defaults = K.Store.Defaults(name)
		if defaults then DEFAULTS[name] = CoreEnv.DeepCopy(defaults) end
	end
	local Bundle, Layouts = K.Setup.Bundle, K.Setup.Layouts
	local rows = Bundle.ROWS.Birg

	local function Given(where)
		assert(Bundle.Applied() == "", where .. ": the bundle is given back")
		assert(K.Store.Module("Bundle").suspended == "Birg", where .. ": the bundle waits, suspended, for Medallions")
		for _, row in ipairs(rows) do
			local ok, _, default = Bundle.Check(row)
			assert(ok and K.Options.Equal(K.Options.Read(row.section, row.key), default), where .. ": " .. row.section .. "." .. row.key .. " is back at its default")
		end
	end

	local function Worn(where)
		assert(Bundle.Applied() == "Birg", where .. ": the bundle is worn")
		for _, row in ipairs(rows) do
			local _, value = Bundle.Check(row)
			assert(K.Options.Equal(K.Options.Read(row.section, row.key), value), where .. ": " .. row.section .. "." .. row.key .. " wears Birg's value")
		end
	end

	local function Rects()
		local out = {}
		for _, element in ipairs(K.Layout.Elements()) do
			out[element.key] = { K.Layout.Rect(element.key) }
		end
		return out
	end

	Pick(env, K, "Birg")
	assert(K.HudStyle.Current() == "medallions", "Birg is picked under Medallions")
	Worn("Birg")
	Style(env, K, "frames")
	assert(K.HudStyle.Current() == "frames" and K.Layout.Setting("preset") == "Birg", "Frames picked on General keeps the preset Birg")
	Given("Birg, then Frames")
	local birg = Rects()
	Style(env, K, "medallions")
	Worn("Birg, then Frames, then Medallions")

	-- In combat the style waits for combat's end, and the bundle with it.
	env.SetCombat(true)
	Style(env, K, "frames")
	assert(K.HudStyle.Current() == "medallions" and Bundle.Applied() == "Birg", "Frames picked in combat waits, and the bundle with it")
	env.SetCombat(false)
	env.RunTimers()
	assert(K.HudStyle.Current() == "frames", "the style changes once combat ends")
	Given("Birg, then Frames in combat")
	local fought = Rects()
	for key, rect in pairs(birg) do
		assert(CoreEnv.DeepEqual(fought[key], rect), key .. ": Frames picked in combat lands where it lands out of combat")
	end
	NoErrors(env, K, "Birg under Frames")

	-- DPS under Frames with the preset switches Birg keeps (threat off, bars 4 and 5 off, no consumables bar).
	local enabled = Layouts.Enabled("Birg")
	Pick(env, K, "DPS", "frames")
	for _, key in ipairs({ "meters.threat", "actionbars.bar4", "actionbars.bar5", "consumables.bar" }) do
		assert(enabled[key] == false, "Birg keeps " .. key .. " off")
	end
	K.Options.Write("Meters", "threat.shown", false)
	K.Options.Write("ActionBars", "bar4.enabled", false)
	K.Options.Write("ActionBars", "bar5.enabled", false)
	K.Options.Write("ActionBars", "consumables.enabled", false)
	env.RunTimers()
	local dps = Rects()
	local compared = 0
	for key, rect in pairs(dps) do
		local a, b = birg[key], rect
		assert(a and #a == #b, key .. ": Birg under Frames places it as DPS does")
		for i = 1, #b do
			assert(math.abs(a[i] - b[i]) < 1e-6, string.format("%s: Birg under Frames places it as DPS does, %s against %s", key, table.concat(a, ","), table.concat(b, ",")))
		end
		compared = compared + 1
	end
	assert(compared >= 40, "every element is compared, got " .. compared)

	-- The fit: on the ten screens Birg under Frames caps where DPS with Birg's switches caps, and fits there.
	for _, screen in ipairs(SCREENS) do
		local w, h = screen[1], screen[2]
		local limit = Layouts.ScaleLimit(w, h, "Birg", enabled, "frames")
		local role = Layouts.ScaleLimit(w, h, "DPS", enabled, "frames")
		assert(math.abs(limit - role) < 1e-9, string.format("Birg under Frames caps at %.4f at %dx%d, DPS at %.4f", limit, w, h, role))
		assert(Layouts.Fits("Birg", w, h, limit, enabled, nil, nil, "frames"), string.format("Birg under Frames fits at its cap %.4f at %dx%d", limit, w, h))
	end
	NoErrors(env, K, "DPS under Frames")
end

-- Part 2, the core with the modules' real defaults: every order of Birg and DPS with Frames and Medallions.

local function Boot()
	local edit = { saved = {}, active = 1 }
	local env, K = CoreEnv.New({ setup = function(e)
		e.SetQuiet(true)
		e.SetCallLog(false)
		EditModeFake.Install(e, edit)
	end })
	for name, defaults in pairs(DEFAULTS) do
		if K.Features.modules[name] ~= nil then
			K.Modules.Register(CoreEnv.Module(name, { defaults = CoreEnv.DeepCopy(defaults) }))
		elseif not K.Store.Defaults(name) then
			K.Store.RegisterDefaults(name, CoreEnv.DeepCopy(defaults))
		end
	end
	CoreEnv.Boot(env)
	env.RunTimers()
	return env, K
end

local function Journey(steps)
	local env, K = Boot()
	for _, step in ipairs(steps) do
		if step == "Birg" or step == "DPS" then
			Pick(env, K, step)
		elseif step == "DPS under Medallions" then
			Pick(env, K, "DPS", "medallions")
		else
			Style(env, K, step == "Frames" and "frames" or "medallions")
		end
	end
	NoErrors(env, K, table.concat(steps, ", "))
	local out = { "style " .. K.HudStyle.Current() }
	local look = K.Store.Module("HudStyle").look
	for module, values in pairs(K.HudStyle.FRAMES_LOOK) do
		if K.Store.Defaults(module) then
			for key in pairs(values) do
				local value = K.Options.Read(module, key)
				out[#out + 1] = module .. "." .. key .. " = " .. tostring(value) .. " mark " .. tostring(look[module .. "." .. key])
			end
		end
	end
	table.sort(out)
	local bundle = K.Store.Module("Bundle")
	local preset = K.Layout.Setting("preset")
	local worn = preset == "Birg" and K.HudStyle.Current() == "medallions"
	assert(bundle.applied == (worn and "Birg" or ""), table.concat(steps, ", ") .. ": the bundle is worn exactly when Birg is the preset under Medallions")
	if preset ~= "Birg" then
		assert(next(bundle.marks) == nil and bundle.suspended == "", table.concat(steps, ", ") .. ": a role last leaves no mark and nothing suspended")
	end
	return table.concat(out, "\n")
end

-- Picking Birg is a pick under Medallions (Setup.Apply takes Birg under Medallions), so the journey without Birg puts
-- DPS picked under Medallions in its place; Birg must leave the Frames look and its marks as that pick does.
assert(DEFAULTS.GroupFrames and DEFAULTS.DataBars and DEFAULTS.Nameplates, "the three FRAMES_LOOK sections register their defaults")
local orders, without = 0, {}
local function Permute(list, n, visit)
	if n <= 1 then return visit(list) end
	for i = 1, n do
		list[i], list[n] = list[n], list[i]
		Permute(list, n - 1, visit)
		list[i], list[n] = list[n], list[i]
	end
end
Permute({ "Birg", "DPS", "Frames", "Medallions" }, 4, function(order)
	local steps, rest = {}, {}
	for i, step in ipairs(order) do
		steps[i] = step
		rest[i] = step == "Birg" and "DPS under Medallions" or step
	end
	local key = table.concat(rest, ", ")
	without[key] = without[key] or Journey(rest)
	local got = Journey(steps)
	local label = table.concat(steps, ", ")
	assert(got == without[key], label .. " ends where " .. key .. " ends:\n" .. got .. "\nagainst\n" .. without[key])
	orders = orders + 1
end)
assert(orders == 24, "every order is walked, got " .. orders)

print("birg frames ok: Birg under Frames is DPS, in and out of combat, on " .. #SCREENS .. " screens; " .. orders .. " journeys keep the Frames look")
