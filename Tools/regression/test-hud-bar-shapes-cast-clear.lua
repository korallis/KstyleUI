-- test-hud-bar-shapes-cast-clear.lua: with bars 1 and 2 joined in the Medallions slab at a Button size above 59, or at 59 with the HUD following the game's UI scale, the cast bars on the player and target frames cover no pixel row of bars 1 and 2 while casting, also with the HUD following the game's UI scale, turning that switch on or off, also in combat, moves the frames clear of the bars or back with it, moving the frames clear of the bars never makes the HUD smaller, the move leaves the focus frame, its target and combat text where they are, and turning Action Bars off and back on or changing Button size, also in combat, takes the move away and brings it back with the bars, the switch placing nothing else again, and moving or hiding the data bar in combat keeps the frames clear of the bars still shown, also after a reload in combat.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local function Fresh(width, height, layout, game)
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
	if game then
		K.Options.Write("Appearance", "uiScaleGame", true)
		env.UIParent._scale = game
		env.UIParent._width, env.UIParent._height = 768 * width / height / game, 768 / game
		env.FireEvent("UI_SCALE_CHANGED")
		env.RunTimers()
	end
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
-- there. The independent review: with the HUD following the game's UI scale the size limit's pixel steps no longer apply, and at
-- 2560x1440 and 0.6875 units to the pixel, Button size 62.6, where bars 1 and 2 stop 0.03 units under the reserve and no lift
-- ran, rounding let both cast bars cover a row.
for _, case in ipairs({
	{ 3840, 1600, "Healer", { 59.1, 63, 64 } },
	{ 3456, 2234, "DPS", { 62.6, 63.5 } },
	{ 1280, 720, "DPS", { 63.5 } },
	{ 2560, 1440, "DPS", { 62.6 }, 768 / (1440 * 0.6875) },
}) do
	local width, height, layout, game = case[1], case[2], case[3], case[5]
	local env, K = Fresh(width, height, layout, game)
	assert(not game or math.abs(K.Scale.Pixel(1) - 0.6875) < 1e-9, "the HUD follows the game's UI scale at 0.6875 units to the pixel, got " .. K.Scale.Pixel(1))
	for _, size in ipairs(case[4]) do
		Size(env, K, size)
		Clear(env, K, height, string.format("Medallions slab, %s at %dx%d%s, bars 1 and 2 at Button size %s", layout, width, height, game and " following the game's UI scale" or "", size))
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
-- stand far from bars 1 and 2. Like Two rows on the slab, it moves the player and target frames with the pet, the target of
-- target and a swing timer attached to them. The cast bars and the class resource stand over the crest, so they keep their
-- place over its ring from the default Button size instead.
do
	local env, K = Fresh(3840, 1600, "Healer")
	local follow = { "unitframes.player", "unitframes.target", "unitframes.pet", "unitframes.targettarget" }
	local column = { "unitframes.castbar.player", "unitframes.castbar.target", "unitframes.resource" }
	local hub = env._addons.KstyleUI_ActionBars.Slab.hub
	local function Above(key)
		local frame = K.Layout.Element(key).frame
		return (frame:GetBottom() * frame:GetEffectiveScale() - hub:GetTop() * hub:GetEffectiveScale()) / K.Scale.Root():GetEffectiveScale()
	end
	local over = {}
	for _, key in ipairs(column) do over[key] = Above(key) end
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
	for _, key in ipairs(column) do
		assert(math.abs(Above(key) - over[key]) <= pixel, string.format("%s: %s keeps its place %.2f units over the crest's ring from the default Button size, got %.2f", label, key, over[key], Above(key)))
	end
	assert(math.abs(rise["meters.swing"] - up) <= pixel, label .. ": the attached swing timer moves with the player frame, got " .. rise["meters.swing"])
	for _, key in ipairs(stay) do assert(rise[key] == 0, label .. ": " .. key .. " stays where it is, moved " .. rise[key]) end
	K.Options.Write("Meters", "swing.attached", false)
	env.RunTimers()
	assert(Rise({ "meters.swing" })["meters.swing"] == 0, label .. ": a detached swing timer stays where it is")
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end
-- The independent review: the lift ran with Action Bars turned off, and once it no longer did, turning Action Bars off or
-- back on left the frames where they were until a Button size changed. Button size stays at 64 between the switches here.
-- Following the game's UI scale keeps the HUD the same size with Action Bars off, so the frames' places compare exactly.
-- In combat Action Bars starts and stops only when combat ends, and the frames dropped at once onto bars 1 and 2 still
-- shown, where both cast bars covered 7 pixel rows until combat ended; the frames now move when the bars do. The bars take
-- a new Button size only when combat ends too, and the review found the frames dropping the same way when Button size
-- changed in combat after Action Bars was turned off; so did a smaller Button size in combat. Turning the data bar off or
-- moving it places every frame again at once, also in combat, and the review found that placing the frames from the
-- pending switch and Button size dropped them onto the bars still shown at 64 the same way. Following the game's UI scale
-- on this screen the frames keep clear of the bars from Button size 58.1, so 58 is the size where they stand unlifted. The
-- cast bars rise with the crest at every Button size above the default, so they stand unlifted only at the default size or
-- with Action Bars off.
do
	local width, height = 3840, 1600
	local env, K = Fresh(width, height, "Healer", 0.8)
	local label = "Medallions slab, Healer at 3840x1600 following the game's UI scale, bars 1 and 2 at Button size 64"
	local keys = { "unitframes.player", "unitframes.target", "unitframes.castbar.player", "unitframes.castbar.target" }
	local function Expect(want, state)
		for _, key in ipairs(keys) do
			local got = K.Layout.Element(key).frame:GetBottom()
			assert(got == want[key], label .. ", " .. state .. ": " .. key .. " stands at " .. want[key] .. ", got " .. got)
		end
	end
	local function Switch(on, combat)
		env.SetCombat(combat)
		K.Options.Write("ActionBars", "enabled", on)
		env.RunTimers()
	end
	local function EndCombat()
		env.SetCombat(false)
		env.FireEvent("PLAYER_REGEN_ENABLED")
		env.RunTimers()
	end
	local function DataBar(state)
		for _, change in ipairs({ { "strip.enabled", false, "turned off" }, { "strip.enabled", true, "turned back on" }, { "strip.placement", "rail", "moved to the rail" }, { "strip.placement", "dock", "moved back to the dock" } }) do
			K.Options.Write("DataBars", change[1], change[2])
			env.RunTimers()
			Clear(env, K, height, label .. ", " .. state .. ", then the data bar " .. change[3])
		end
	end
	local rest, still, lifted = {}, {}, {}
	for _, key in ipairs(keys) do rest[key] = K.Layout.Element(key).frame:GetBottom() end
	Size(env, K, 58)
	for _, key in ipairs(keys) do still[key] = K.Layout.Element(key).frame:GetBottom() end
	Size(env, K, 64)
	for _, key in ipairs(keys) do lifted[key] = K.Layout.Element(key).frame:GetBottom() end
	assert(lifted["unitframes.player"] > still["unitframes.player"], label .. ": the player frame moves up")
	Switch(false, false)
	Expect(rest, "Action Bars off")
	Switch(true, false)
	Expect(lifted, "Action Bars back on")
	Clear(env, K, height, label .. ", Action Bars back on")
	Switch(false, true)
	Clear(env, K, height, label .. ", Action Bars off in combat while the bars still show")
	Size(env, K, 63)
	Clear(env, K, height, label .. ", Action Bars off in combat, then Button size 63 while the bars still show at 64")
	DataBar("Action Bars off and Button size 63 in combat while the bars still show at 64")
	EndCombat()
	Expect(rest, "Action Bars off once combat ends")
	Size(env, K, 64)
	Switch(true, true)
	EndCombat()
	Expect(lifted, "Action Bars on in combat, once combat ends")
	Clear(env, K, height, label .. ", Action Bars on in combat, once combat ends")
	env.SetCombat(true)
	Size(env, K, 58)
	Clear(env, K, height, label .. ", Button size 58 in combat while the bars still show at 64")
	DataBar("Button size 58 in combat while the bars still show at 64")
	EndCombat()
	Expect(still, "Button size 58 in combat, once combat ends")
end
-- The independent review: after a reload in combat Action Bars draws the saved Button size 64 at login, but nothing had
-- yet recorded the bars as drawn, so Button size 59 or Action Bars turned off in that first fight, then a data bar change,
-- dropped the frames onto the bars still shown at 64 the same way. Combat lockdown is already on at login here, so the cast
-- bars on the frames stay hidden through that first fight and draw nothing to measure; a cast still going shows once combat
-- ends and the frames lay out again. The frames and both cast bars must stand where a session at Button size 64 places
-- them, where the cases above find the cast bars clear. As above, 58 is the size where the frames stand unlifted here, and
-- the cast bars stand unlifted only at the default Button size or with Action Bars off.
do
	local width, height, game = 3840, 1600, 0.8
	local keys = { "unitframes.player", "unitframes.target", "unitframes.castbar.player", "unitframes.castbar.target" }
	local function Expect(K, want, label)
		for _, key in ipairs(keys) do
			local got = K.Layout.Element(key).frame:GetBottom()
			assert(got == want[key], label .. ": " .. key .. " stands at " .. want[key] .. ", got " .. got)
		end
	end
	local first, K = Fresh(width, height, "Healer", game)
	local rest, still, lifted = {}, {}, {}
	for _, key in ipairs(keys) do rest[key] = K.Layout.Element(key).frame:GetBottom() end
	Size(first, K, 58)
	for _, key in ipairs(keys) do still[key] = K.Layout.Element(key).frame:GetBottom() end
	Size(first, K, 64)
	for _, key in ipairs(keys) do lifted[key] = K.Layout.Element(key).frame:GetBottom() end
	assert(lifted["unitframes.player"] > still["unitframes.player"], "at Button size 64 the player frame moves up")
	first.FireEvent("PLAYER_LOGOUT")
	for _, pending in ipairs({ { "Button size 58", { { "bar1.size", 58 }, { "bar2.size", 58 } }, still }, { "Action Bars off", { { "enabled", false } }, rest } }) do
		local env
		env, K = Suite.New(CoreEnv.DeepCopy(first.KstyleUIDB), width, height, function(boot)
			boot.UIParent._scale = game
			boot.UIParent._width, boot.UIParent._height = 768 * width / height / game, 768 / game
			boot.SetCombat(true)
		end)
		env.RunTimers()
		local label = "Medallions slab, Healer at 3840x1600 following the game's UI scale, bars 1 and 2 at Button size 64, reloaded in combat"
		assert(K.Modules.IsRunning("ActionBars") and env.InCombatLockdown(), label .. ": Action Bars runs and the fight goes on")
		Expect(K, lifted, label)
		for _, write in ipairs(pending[2]) do K.Options.Write("ActionBars", write[1], write[2]) end
		env.RunTimers()
		label = label .. ", then " .. pending[1] .. " in that fight"
		Expect(K, lifted, label)
		for _, change in ipairs({ { "strip.enabled", false, "turned off" }, { "strip.enabled", true, "turned back on" }, { "strip.placement", "rail", "moved to the rail" }, { "strip.placement", "dock", "moved back to the dock" } }) do
			K.Options.Write("DataBars", change[1], change[2])
			env.RunTimers()
			Expect(K, lifted, label .. " while the bars still show at 64, then the data bar " .. change[3])
		end
		env.SetCombat(false)
		env.FireEvent("PLAYER_REGEN_ENABLED")
		env.RunTimers()
		Expect(K, pending[3], label .. ", once combat ends")
		assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
	end
end
-- The independent review: turning Action Bars off placed every element again, and under Auto at 2560x1080 the minimap moved
-- a unit at once, where it otherwise keeps its place until the next layout refresh. The switch places only the group the
-- lift moves again: the player, target, pet and target-of-target frames, both cast bars, the class resource and the
-- attached swing timer.
do
	local env, K = Fresh(2560, 1080, "DPS")
	local label = "Medallions slab, DPS at 2560x1080 under Auto, bars 1 and 2 at Button size 64"
	local lifted = { ["unitframes.player"] = true, ["unitframes.target"] = true, ["unitframes.pet"] = true, ["unitframes.targettarget"] = true, ["unitframes.castbar.player"] = true, ["unitframes.castbar.target"] = true, ["unitframes.resource"] = true, ["meters.swing"] = true }
	-- The reputation and honour bars sit the dock's band under their place (Layouts.DockBand), and the band grows with the
	-- docked caption, which the text floor sizes in pixels. Here Action Bars off takes the automatic size from 81.25% to
	-- 93.75%, so those two bars move by exactly the band's change and keep their place against the dock's plates.
	local banded = { ["databars.rep"] = true, ["databars.honor"] = true }
	local function Settings()
		local out = {}
		local band = K.Setup.Layouts.DockBand()
		for _, entry in ipairs(K.Layout.Elements()) do
			local s = K.Layout.Element(entry.key).settings
			local y = banded[entry.key] and string.format("%.4f + band", s.y + band) or tostring(s.y)
			out[entry.key] = string.format("%s %s %s", tostring(s.anchor), tostring(s.x), y)
		end
		return out
	end
	Size(env, K, 64)
	local before = Settings()
	assert(before["minimap.main"], label .. ": the minimap is placed")
	for _, switch in ipairs({ { false, "off" }, { true, "back on" } }) do
		K.Options.Write("ActionBars", "enabled", switch[1])
		env.RunTimers()
		for key, place in pairs(Settings()) do
			if not lifted[key] then assert(place == before[key], label .. ", Action Bars " .. switch[2] .. ": " .. key .. " keeps its place " .. before[key] .. ", got " .. place) end
		end
	end
	assert(#env._errors + K.ErrorCount() == 0, label .. ": no Lua error")
end
-- A sweep of game UI scales from 0.64 to 1 found both cast bars covering a row at Button size 59, where bars 1 and 2 stop
-- 0.086 units under the reserve on screens 21:9 and wider: under DPS at 3840x1600 at a game UI scale of 0.66, and at
-- 2560x1080 and 3840x1080 at 0.875. Under Auto and a set Interface size the size limit's pixel steps keep the cast bars on
-- the top edge of bars 1 and 2 at 59 (test-hud-bar-shapes-rounding), so the frames keep clear of the bars at 59 only while
-- the HUD follows the game's UI scale. Turning that switch on or off changes the HUD's scale only once combat ends, and
-- the frames move with it; a data bar change in combat places every frame again at once, for the scale still drawn.
do
	local width, height, game = 3840, 1600, 0.66
	local env, K = Fresh(width, height, "DPS")
	env.UIParent._scale = game
	env.UIParent._width, env.UIParent._height = 768 * width / height / game, 768 / game
	env.FireEvent("UI_SCALE_CHANGED")
	env.RunTimers()
	Size(env, K, 59)
	local label = "Medallions slab, DPS at 3840x1600 at a game UI scale of 0.66, bars 1 and 2 at Button size 59"
	local keys = { "unitframes.player", "unitframes.target", "unitframes.castbar.player", "unitframes.castbar.target" }
	local function Places()
		local out = {}
		for _, key in ipairs(keys) do out[key] = K.Layout.Element(key).settings.y end
		return out
	end
	local function Expect(want, state)
		local got = Places()
		for _, key in ipairs(keys) do assert(got[key] == want[key], label .. ", " .. state .. ": " .. key .. " stands at " .. want[key] .. ", got " .. got[key]) end
		Clear(env, K, height, label .. ", " .. state)
	end
	local function Follow(on, state)
		K.Options.Write("Appearance", "uiScaleGame", on)
		env.RunTimers()
		assert(K.Scale.IsGame() == on, label .. ", " .. state .. ": the switch takes")
	end
	local function DataBar(state)
		K.Options.Write("DataBars", "strip.enabled", false)
		env.RunTimers()
		K.Options.Write("DataBars", "strip.enabled", true)
		env.RunTimers()
		Clear(env, K, height, label .. ", " .. state .. ", then the data bar turned off and on")
	end
	local function EndCombat()
		env.SetCombat(false)
		env.FireEvent("PLAYER_REGEN_ENABLED")
		env.RunTimers()
	end
	local auto = Places()
	Clear(env, K, height, label .. ", under Auto")
	Follow(true, "following the game's UI scale")
	Clear(env, K, height, label .. ", following the game's UI scale")
	local lifted = Places()
	assert(lifted["unitframes.player"] > auto["unitframes.player"], label .. ": following the game's UI scale moves the player frame up from " .. auto["unitframes.player"])
	Follow(false, "back under Auto")
	Expect(auto, "back under Auto")
	env.SetCombat(true)
	Follow(true, "following the game's UI scale in combat")
	Expect(auto, "following the game's UI scale in combat")
	DataBar("following the game's UI scale in combat")
	Expect(auto, "following the game's UI scale in combat, then the data bar turned off and on")
	EndCombat()
	Expect(lifted, "following the game's UI scale in combat, once combat ends")
	env.SetCombat(true)
	Follow(false, "back under Auto in combat")
	DataBar("back under Auto in combat")
	Expect(lifted, "back under Auto in combat, then the data bar turned off and on")
	EndCombat()
	Expect(auto, "back under Auto in combat, once combat ends")
end
print("hud bar shapes cast clear ok: the cast bars on the player and target frames cover no row of bars 1 and 2 above Button size 59, or at 59 following the game's UI scale")
