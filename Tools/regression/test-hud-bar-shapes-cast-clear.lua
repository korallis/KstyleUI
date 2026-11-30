-- test-hud-bar-shapes-cast-clear.lua: with bars 1 and 2 joined in the Medallions slab at a Button size above 59, the cast bars on the player and target frames cover no pixel row of bars 1 and 2 while casting, moving the frames clear of the bars never makes the HUD smaller, and the move leaves the focus frame, its target and combat text where they are.
local Suite = dofile("Tools/regression/suite_env.lua")

local function Fresh(width, height, layout)
	local env, K = Suite.New(nil, width, height, function(env)
		env.GetTime = function() return 2.2 end
		env.UnitCastingInfo = function(unit)
			if unit == "player" or unit == "target" then return "Lightning Bolt", "Lightning Bolt", 136048, 1000, 3500, false, "Cast-1", false, 188196, 1, 0 end
		end
	end, function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", layout
		assert(K.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	env.SetTarget(true)
	env.FireEvent("UNIT_SPELLCAST_START", "player", "Cast-1", 188196)
	env.FireEvent("UNIT_SPELLCAST_START", "target", "Cast-1", 188196)
	env.RunTimers()
	return env, K
end

local function Size(env, K, size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end

-- The game draws each region on whole screen pixels, as the fixture does, so a cover is counted in pixel rows: the lowest
-- row any shown part of the cast bar draws against the top row of the slot art on the shown buttons of the bar under it.
local function Covered(env, height, kind, bar)
	local px = height / 768
	local cast = env._addons.KstyleUI_UnitFrames.CastBars.Inline(kind)[1]
	assert(cast.frame:IsVisible() and cast.active, "the " .. kind .. " frame's cast bar shows the cast")
	local low = math.huge
	local function Walk(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:IsVisible() and region:GetBottom() then low = math.min(low, region:GetBottom() * region:GetEffectiveScale() * px) end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			if child:IsVisible() then Walk(child) end
		end
	end
	Walk(cast.frame)
	local top = -math.huge
	for _, button in ipairs(env._addons.KstyleUI_ActionBars.bars[bar].buttons) do
		local slot = button.medFrame
		if slot and slot:IsVisible() then top = math.max(top, slot:GetTop() * slot:GetEffectiveScale() * px) end
	end
	assert(low < math.huge and top > -math.huge, "the " .. kind .. " frame's cast bar and " .. bar .. " are both drawn")
	return top - low
end

local function Clear(env, K, height, label)
	for _, pair in ipairs({ { "player", "bar1" }, { "target", "bar2" } }) do
		local rows = Covered(env, height, pair[1], pair[2])
		assert(rows <= 1e-6, label .. ": the " .. pair[1] .. " frame's cast bar covers " .. rows .. " pixel rows of " .. pair[2])
	end
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end

-- The owner's report: past Button size 59 joined bars 1 and 2 grow into the 22-unit reserve under the player and target
-- frames, where the cast bars hang, and the cast bars covered up to 6 pixel rows of the bars. Under Healer at 3840x1600
-- they covered a row from 59.1 and 6 rows at 63. Frames lifted only to meet the bars still left a row covered there at 63
-- and under DPS at 3456x2234 at 63.5; at 1280x720 one unit is under a pixel, so the frames' one-unit margin is thinnest
-- there. At 62.6 the bars at 3456x2234 stop just under the reserve, so the frames stay put and the cast bars end on them.
for _, case in ipairs({
	{ 3840, 1600, "Healer", { 59.1, 63, 64 } },
	{ 3456, 2234, "DPS", { 62.6, 63.5 } },
	{ 1280, 720, "DPS", { 63.5 } },
}) do
	local width, height, layout = case[1], case[2], case[3]
	local env, K = Fresh(width, height, layout)
	for _, size in ipairs(case[4]) do
		Size(env, K, size)
		Clear(env, K, height, string.format("Medallions slab, %s at %dx%d, bars 1 and 2 at Button size %s", layout, width, height, size))
	end
end

-- test-hud-bar-shapes-rounding owns the rule that pixel rounding alone must not make the HUD smaller. Frames lifted only to
-- meet bars 1 and 2 at Button size 62 under Healer at 3440x1440 met them through rounding, and the HUD fell from its step
-- under the size limit, 0.890625, to 0.84375.
do
	local width, height = 3440, 1440
	local env, K = Fresh(width, height, "Healer")
	local label = "Medallions slab, Healer at 3440x1440, bars 1 and 2 at Button size 62"
	Size(env, K, 62)
	Clear(env, K, height, label)
	assert(K.Scale.AppliedUserScale() == 0.890625, label .. ": keep the HUD at 0.890625, got " .. K.Scale.AppliedUserScale())
end
-- The independent review: the lift reached the focus frame, its target, your combat text and a detached swing timer, which
-- stand far from bars 1 and 2, and still ran with Action Bars turned off. Like Two rows on the slab, it moves the player and
-- target frames with the pet, the target of target, the cast bars, the class resource and a swing timer attached to them.
do
	local env, K = Fresh(3840, 1600, "Healer")
	local follow = { "unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget", "unitframes.castbar.player", "unitframes.castbar.target", "unitframes.resource" }
	local stay = { "unitframes.focus", "unitframes.focustarget", "combattext.player" }
	local function Rise(keys)
		local before = {}
		Size(env, K, 59)
		for _, key in ipairs(keys) do before[key] = K.Layout.Element(key).frame:GetBottom() end
		Size(env, K, 64)
		local out = {}
		for _, key in ipairs(keys) do out[key] = K.Layout.Element(key).frame:GetBottom() - before[key] end
		return out
	end
	local all = { "meters.swing" }
	for _, list in ipairs({ follow, stay }) do for _, key in ipairs(list) do all[#all + 1] = key end end
	local rise = Rise(all)
	local label = "Medallions slab, Healer at 3840x1600, bars 1 and 2 from Button size 59 to 64"
	local up, pixel = rise["unitframes.player"], K.Scale.Pixel(1)
	assert(up > pixel, label .. ": the player frame moves up, got " .. up)
	for _, key in ipairs(follow) do
		assert(math.abs(rise[key] - up) <= pixel, label .. ": " .. key .. " moves with the player frame, " .. up .. ", got " .. rise[key])
	end
	assert(math.abs(rise["meters.swing"] - up) <= pixel, label .. ": the attached swing timer moves with the player frame, got " .. rise["meters.swing"])
	for _, key in ipairs(stay) do assert(rise[key] == 0, label .. ": " .. key .. " stays where it is, moved " .. rise[key]) end
	K.Options.Write("Meters", "swing.attached", false)
	env.RunTimers()
	assert(Rise({ "meters.swing" })["meters.swing"] == 0, label .. ": a detached swing timer stays where it is")
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(Rise({ "unitframes.player" })["unitframes.player"] == 0, label .. ": with Action Bars off the player frame stays where it is")
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end
print("hud bar shapes cast clear ok: the cast bars on the player and target frames cover no row of bars 1 and 2 above Button size 59")
