-- test-layout-slab-crest-column.lua: with the crest in the Medallions slab and bars 1 and 2 joined at Button size 59 or 64, a fresh run of the setup's collision guard (Layouts.Fits with no pair waived) finds nothing off screen and nothing overlapping, the class resource against the crest's ring included, on six screens, centred and spread, for every role, with readable bars on and off; and in play the class resource rises with the crest and stays clear of its ring, also when the Button size changes in combat and the data bar changes before combat ends. At 1920x1080 and Button size 64 the ring's box reached 5.9 px over the class resource, and the size check passed only because it waived that pair at every size.
local C = dofile("Tools/regression/core_env.lua")
local Suite = dofile("Tools/regression/suite_env.lua")

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 2160 } }
local SIZES = { 59, 64 }

local checked = 0
for _, readable in ipairs({ true, false }) do
	for _, screen in ipairs(SCREENS) do
		local env, K = C.New({ width = screen[1], height = screen[2], fit = true })
		C.Boot(env)
		local L, aspect = K.Setup.Layouts, K.Scale.Aspect()
		if not readable then
			K.Options.Write("Appearance", "readableBars", false)
			L.BuildMedallions()
		end
		assert(L.MEDALLIONS_UNITS.castGap == (readable and 27 or 22), "readable bars " .. tostring(readable) .. " sets the cast bar gap")
		for _, arrangement in ipairs({ "centred", "spread" }) do
			K.Options.Write("Layout", "arrangement", arrangement)
			local width = arrangement == "centred" and math.min(screen[1], screen[2] * 21 / 9) or screen[1]
			for _, name in ipairs(L.Names()) do
				K.Options.Write("Layout", "preset", name)
				for _, size in ipairs(SIZES) do
					local cfg = K.Store.Module("ActionBars")
					cfg.enabled, cfg.bar1, cfg.bar2 = true, { size = size }, { size = size }
					local label = string.format("%s %dx%d %s, Button size %d, readable bars %s", name, screen[1], screen[2], arrangement, size, readable and "on" or "off")
					local enabled = L.Enabled(name)
					enabled["consumables.bar"] = false
					local cap = L.ScaleLimit(width, screen[2], name, enabled, "medallions")
					assert(cap > 0, label .. ": the size check finds a size")
					local positions = L.Positions(name, "medallions", aspect)
					assert(L.Fits(name, width, screen[2], cap, enabled, positions, nil, "medallions"), label .. ": a fresh collision guard fits every element at the largest size, the class resource clear of the crest's ring")
					cfg.bar1, cfg.bar2 = nil, nil
					checked = checked + 1
				end
			end
		end
		C.Logout(env)
	end
end
assert(checked == 2 * #SCREENS * 2 * 3 * #SIZES, "every readability, screen, arrangement, role and Button size is checked")

-- The default player is a Rogue, whose combo points are the class resource. The hub is the ring's box, RING units square. The
-- test client's UIParent is 768 units tall, so a unit at its scale is 1080 / 768 screen pixels here.
local PX = 1080 / 768
local env, K = Suite.New(nil, 1920, 1080, nil, function(_, addon)
	local choice = addon.Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", "DPS"
	assert(addon.Setup.Apply(choice), "the first-run setup must apply")
end)
env.RunTimers()
local hub = env._addons.KstyleUI_ActionBars.Slab.hub
local resource = K.Layout.Element("unitframes.resource").frame

local function Clear(where)
	assert(hub:IsShown() and resource:IsShown(), where .. ": the crest and the class resource show")
	local top = hub:GetTop() * hub:GetEffectiveScale() * PX
	local bottom = resource:GetBottom() * resource:GetEffectiveScale() * PX
	assert(bottom >= top, string.format("Medallions DPS at 1920x1080, %s: the class resource (bottom %.2f px) stands clear of the crest's ring (top %.2f px)", where, bottom, top))
	assert(#env._errors + K.ErrorCount() == 0, where .. ": no Lua error")
	return top, bottom
end

local function SetSize(size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end

local function EndCombat()
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	env.RunTimers()
end

Clear("the default Button size")
SetSize(59)
local small = Clear("Button size 59")
env.SetCombat(true)
SetSize(64)
Clear("Button size 64 set in combat")
EndCombat()
local grown, above = Clear("Button size 64 once combat ends")
assert(grown > small, string.format("the crest rises from %.2f px once combat ends, got %.2f px", small, grown))
-- A data bar change places every frame at once, also in combat, while the bars and the crest keep the Button size they were
-- drawn with until combat ends.
env.SetCombat(true)
SetSize(59)
for _, shown in ipairs({ false, true }) do
	K.Options.Write("DataBars", "strip.enabled", shown)
	env.RunTimers()
	local where = "Button size 59 set in combat while the bars still show at 64, then the data bar turned " .. (shown and "on" or "off")
	local top, bottom = Clear(where)
	assert(top == grown and bottom == above, string.format("%s: the crest and the class resource keep their places until combat ends, %.2f and %.2f px, got %.2f and %.2f px", where, grown, above, top, bottom))
end
EndCombat()
assert(Clear("Button size 59 once combat ends") == small, "the crest returns to its place at Button size 59 once combat ends")
print(string.format("layout slab crest column ok: %d fresh collision guard runs fit, and the class resource stays above the crest's ring at Button sizes 59 and 64, in and out of combat", checked))
