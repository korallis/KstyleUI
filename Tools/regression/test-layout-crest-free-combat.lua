-- test-layout-crest-free-combat.lua: with the Crest page's Free to move placement and bars 1 and 2 joined at Button size 64, the column above the slab (the class resource, both cast bars and the swing timer) rises with bar 1 so the crest above the slab stays clear, and a Button size made smaller in combat, which the bars draw only once combat ends, leaves that column where the drawn bars put it through every data bar change in that fight, and Free chosen in combat leaves the column where the crest In the slab puts it until combat ends and the crest moves, from the owner's ask to "move the orb, detatch it from actionbars".
local Suite = dofile("Tools/regression/suite_env.lua")

local env, K = Suite.New(nil, 1920, 1080, nil, function(_, K)
	local choice = K.Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", "DPS"
	assert(K.Setup.Apply(choice), "the first-run setup must apply")
end)
env.RunTimers()
local column = { "unitframes.resource", "unitframes.castbar.player", "unitframes.castbar.target", "meters.swing" }
local function Bottoms()
	local out = {}
	for _, key in ipairs(column) do
		local element = K.Layout.Element(key)
		out[key] = element and element.frame and element.frame:GetBottom() or "unplaced"
	end
	return out
end
local function Size(size)
	K.Options.Write("ActionBars", "bar1.size", size)
	K.Options.Write("ActionBars", "bar2.size", size)
	env.RunTimers()
end
local function Expect(want, label)
	local got = Bottoms()
	for _, key in ipairs(column) do
		assert(got[key] == want[key], label .. ": " .. key .. " stands at " .. tostring(want[key]) .. ", got " .. tostring(got[key]))
	end
end

K.Options.Write("Crest", "placement", "free")
env.RunTimers()
assert(K.Setup.Layouts.CrestFree(), "the crest is Free to move on the joined slab")
Size(59)
local small = Bottoms()
Size(64)
local large = Bottoms()
for _, key in ipairs(column) do
	assert(type(large[key]) == "number", key .. " is placed")
	assert(large[key] > small[key], "with the crest Free, Button size 64 lifts " .. key .. " above where Button size 59 puts it")
end

-- The independent review: in combat the bars keep the Button size they drew until combat ends, but a data bar change
-- places the column again at once, and the Free column's rise with bar 1 read the pending size, so the column dropped
-- toward the crest still standing above the bars at Button size 64.
env.SetCombat(true)
Size(59)
Expect(large, "Button size 59 in combat while the bars still show at 64")
for _, change in ipairs({ { "strip.enabled", false, "turned off" }, { "strip.enabled", true, "turned back on" }, { "strip.placement", "rail", "moved to the rail" }, { "strip.placement", "dock", "moved back to the dock" } }) do
	K.Options.Write("DataBars", change[1], change[2])
	env.RunTimers()
	Expect(large, "Button size 59 in combat while the bars still show at 64, then the data bar " .. change[3])
end
env.SetCombat(false)
env.FireEvent("PLAYER_REGEN_ENABLED")
env.RunTimers()
Expect(small, "Button size 59 in combat, once combat ends")

-- The independent review: the held rise was recorded only while the crest stood Free, so after Free at Button size 64,
-- then In the slab at 59 out of combat, choosing Free in combat and then a data bar change lifted the column by the stale
-- size-64 rise, and by the Free lift itself, before the crest had moved. The column keeps the applied placement until
-- combat ends, when the queued Free placement applies and the column takes its Free places.
Size(64)
K.Options.Write("Crest", "placement", "slab")
env.RunTimers()
Size(59)
local slab = Bottoms()
assert(slab["unitframes.resource"] < small["unitframes.resource"], "In the slab the column stands lower than with the crest Free")
env.SetCombat(true)
K.Options.Write("Crest", "placement", "free")
env.RunTimers()
Expect(slab, "Free chosen in combat while the crest still stands in the slab")
for _, change in ipairs({ { "strip.enabled", false, "turned off" }, { "strip.enabled", true, "turned back on" }, { "strip.placement", "rail", "moved to the rail" }, { "strip.placement", "dock", "moved back to the dock" } }) do
	K.Options.Write("DataBars", change[1], change[2])
	env.RunTimers()
	Expect(slab, "Free chosen in combat while the crest still stands in the slab, then the data bar " .. change[3])
end
env.SetCombat(false)
env.FireEvent("PLAYER_REGEN_ENABLED")
env.RunTimers()
assert(K.Layout.Live("actionbars.crest"), "once combat ends the queued Free placement stands the crest on its own element")
Expect(small, "Free chosen in combat, once combat ends")
assert(#env._errors + K.ErrorCount() == 0, "no Lua error")
print("layout crest free combat ok")
