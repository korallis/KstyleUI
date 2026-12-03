-- test-birg-frames.lua: Birg under the Frames HUD style is DPS: picking Frames on General after Birg, out of combat or once combat ends, gives the bundle back and leaves every element where DPS under Frames puts it and every shown frame where DPS under Frames draws it, Birg's Frames fit is DPS's on the ten test screens, and Medallions puts Birg back on; and every order of picking Birg and DPS with picking Frames and Medallions leaves the style, each HudStyle.FRAMES_LOOK key and its mark where the same journey without Birg (DPS picked under Medallions in its place) leaves them, in the twins test-birg-frames-journeys-1.lua and -2.lua, 12 of the 24 orders each.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local Scene = dofile("Tools/render/scene.lua")
local Meters = dofile("Tools/regression/meters_env.lua")
local Minimap = dofile("Tools/regression/minimap_env.lua")
local Cooldowns = dofile("Tools/regression/cooldowns_env.lua")
local DataBars = dofile("Tools/regression/databars_env.lua")
local Chat = dofile("Tools/regression/chat_env.lua")
local Group = dofile("Tools/regression/group_env.lua")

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

-- Part 2 runs in the twins test-birg-frames-journeys-1.lua and -2.lua (BIRG_FRAMES), half of its orders each; they read
-- the defaults from a plain boot and skip part 1, so each file stays inside its CPU budget.
local RUN = rawget(_G, "BIRG_FRAMES") or { part1 = true }
local DEFAULTS = {}

-- A boot with every addon loaded. With game, the game's own frames the modules draw with (the map, the cooldown viewers,
-- the bars and menus, chat, the group headers, the meters), as hud_reach_lib.lua's Reach.New gives them, so the drawn
-- comparison below covers them.
local function Full(game)
	local edit = { saved = {}, active = 1 }
	local env, K = Suite.New(nil, 1920, 1080, function(e)
		e.SetQuiet(true)
		e.SetCallLog(false)
		EditModeFake.Install(e, edit)
		if not game then return end
		Meters.Game(e)
		Group.Install(e)
		Minimap.Blizzard(e, {})
		Cooldowns.Install(e)
		Cooldowns.Viewers(e)
		DataBars.Game(e)
		DataBars.Blizzard(e)
		local glyphs = {}
		for _, button in ipairs(DataBars.MICRO) do glyphs[button[1]] = 135036 end
		DataBars.Menus(e, { glyphs = glyphs, bags = { [31] = 135036, [32] = 135036, [33] = 135036, [34] = 135036, [35] = 135036 }, backpack = 135036, keyring = 135036 })
		Chat.Install(e, {})
	end)
	NoErrors(env, K, "suite boot")
	return env, K
end

-- What each element draws: the box round every shown frame and region under its frame, on the screen, so a part an
-- element moves after its layout place (the map inside its frame, a bar's buttons) is compared too.
local function Drawn(env, K)
	local owners, out = {}, {}
	for _, element in ipairs(K.Layout.Elements()) do
		local el = K.Layout.Element(element.key)
		if el and el.frame then owners[el.frame] = element.key end
	end
	local solver = Scene.RectSolver(env)
	local function Add(key, object)
		local x, y, w, h = Scene.RectIn(solver, object)
		if not (x and w > 0 and h > 0) then return end
		local box = out[key]
		if not box then
			out[key] = { x, y, x + w, y + h, n = 1 }
		else
			box[1], box[2], box[3], box[4], box.n = math.min(box[1], x), math.min(box[2], y), math.max(box[3], x + w), math.max(box[4], y + h), box.n + 1
		end
	end
	for _, frame in ipairs(env._frames) do
		if frame:IsVisible() then
			local up = frame
			while up and not owners[up] do up = up._parent end
			local key = up and owners[up]
			if key then
				Add(key, frame)
				for _, region in ipairs(frame._regions) do
					if region:IsVisible() then Add(key, region) end
				end
			end
		end
	end
	return out
end

local function Same(a, b, what)
	local differ, parts = {}, 0
	for key, box in pairs(b) do
		local other = a[key]
		if not other then
			differ[#differ + 1] = key .. " draws only in the second"
		else
			for i = 1, 4 do
				if math.abs(other[i] - box[i]) > 1e-6 then
					differ[#differ + 1] = string.format("%s draws over %.2f,%.2f to %.2f,%.2f against %.2f,%.2f to %.2f,%.2f", key, other[1], other[2], other[3], other[4], box[1], box[2], box[3], box[4])
					break
				end
			end
			parts = parts + box.n
		end
	end
	for key in pairs(a) do
		if not b[key] then differ[#differ + 1] = key .. " draws only in the first" end
	end
	table.sort(differ)
	assert(#differ == 0, what .. ":\n" .. table.concat(differ, "\n", 1, math.min(#differ, 12)))
	return parts
end

do
	local env, K = Full(RUN.part1)
	for _, name in ipairs({ "UnitFrames", "ActionBars", "Crest", "Cooldowns", "Minimap", "DataBars", "Meters", "GroupFrames", "Auras", "Chat", "QoL",
		"CombatText", "Tooltips", "Nameplates" }) do
		local defaults = K.Store.Defaults(name)
		if defaults then DEFAULTS[name] = CoreEnv.DeepCopy(defaults) end
	end
	if RUN.part1 then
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

		local function Rects(of)
			local out = {}
			for _, element in ipairs(of.Layout.Elements()) do
				out[element.key] = { of.Layout.Rect(element.key) }
			end
			return out
		end

		Pick(env, K, "Birg")
		assert(K.HudStyle.Current() == "medallions", "Birg is picked under Medallions")
		Worn("Birg")
		Style(env, K, "frames")
		assert(K.HudStyle.Current() == "frames" and K.Layout.Setting("preset") == "Birg", "Frames picked on General keeps the preset Birg")
		Given("Birg, then Frames")
		local birg, birgDrawn = Rects(K), Drawn(env, K)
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
		local fought = Rects(K)
		for key, rect in pairs(birg) do
			assert(CoreEnv.DeepEqual(fought[key], rect), key .. ": Frames picked in combat lands where it lands out of combat")
		end
		Same(birgDrawn, Drawn(env, K), "Frames picked in combat draws every element where it draws out of combat")
		NoErrors(env, K, "Birg under Frames")

		-- The fit: on the ten screens Birg under Frames caps where DPS with Birg's switches caps, and fits there.
		local enabled = Layouts.Enabled("Birg")
		for _, key in ipairs({ "meters.threat", "actionbars.bar4", "actionbars.bar5", "consumables.bar" }) do
			assert(enabled[key] == false, "Birg keeps " .. key .. " off")
		end
		for _, screen in ipairs(SCREENS) do
			local w, h = screen[1], screen[2]
			local limit = Layouts.ScaleLimit(w, h, "Birg", enabled, "frames")
			local role = Layouts.ScaleLimit(w, h, "DPS", enabled, "frames")
			assert(math.abs(limit - role) < 1e-9, string.format("Birg under Frames caps at %.4f at %dx%d, DPS at %.4f", limit, w, h, role))
			assert(Layouts.Fits("Birg", w, h, limit, enabled, nil, nil, "frames"), string.format("Birg under Frames fits at its cap %.4f at %dx%d", limit, w, h))
		end

		-- DPS under Frames with the preset switches Birg keeps (threat off, bars 4 and 5 off, no consumables bar), in a fresh
		-- environment, by the same journey without Birg (DPS picked under Medallions, then Frames picked on General): an
		-- element that keeps a place or a size only Birg gave it, in the environment Birg was picked in, shows against it.
		local fresh, FK = Full(true)
		Pick(fresh, FK, "DPS", "medallions")
		Style(fresh, FK, "frames")
		FK.Options.Write("Meters", "threat.shown", false)
		FK.Options.Write("ActionBars", "bar4.enabled", false)
		FK.Options.Write("ActionBars", "bar5.enabled", false)
		FK.Options.Write("ActionBars", "consumables.enabled", false)
		fresh.RunTimers()
		NoErrors(fresh, FK, "DPS under Frames")
		local dps, differ, compared = Rects(FK), {}, 0
		for key, b in pairs(dps) do
			local a = birg[key]
			if not (a and #a == #b) then
				differ[#differ + 1] = key .. " has no place under Birg"
			else
				for i = 1, #b do
					if math.abs(a[i] - b[i]) > 1e-6 then
						differ[#differ + 1] = string.format("%s at %s against %s", key, table.concat(a, ","), table.concat(b, ","))
						break
					end
				end
			end
			compared = compared + 1
		end
		table.sort(differ)
		assert(#differ == 0, "Birg under Frames places every element as DPS under Frames does:\n" .. table.concat(differ, "\n"))
		assert(compared >= 40, "every element is compared, got " .. compared)
		local drawn = Same(birgDrawn, Drawn(fresh, FK), "Birg under Frames draws every element where DPS under Frames draws it")
		assert(drawn >= 500, "every shown frame and region is compared, got " .. drawn)
		NoErrors(env, K, "DPS under Frames")
	end
end

if not RUN.half then
	print("birg frames ok: Birg under Frames is DPS, in and out of combat, on " .. #SCREENS .. " screens")
	return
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
local walked = 0
Permute({ "Birg", "DPS", "Frames", "Medallions" }, 4, function(order)
	walked = walked + 1
	if walked % 2 ~= RUN.half % 2 then return end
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
assert(walked == 24 and orders == 12, "half of the 24 orders is walked here, got " .. orders .. " of " .. walked)

print("birg frames journeys ok: " .. orders .. " of the 24 journeys (half " .. RUN.half .. ") keep the Frames look")
