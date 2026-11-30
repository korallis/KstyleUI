-- test-setup-editmode-fives-rescale.lua: after Three rows of five is picked where it leaves the interface size alone (5120x1440 and 3440x1440), the next HUD width, arrangement or screen change, or a switch to a saved profile that has Three rows of five applied, restyles Edit Mode the same way it does with no pick, so a tracked buff viewer with no KstyleUI stamp is re-placed as it is for a layout an older setup wrote (from a probe that found Setup counting that later rescale as the pick's own and keeping the viewer where it was moved).
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local VIEWER, BUFF_BAR, Find, Named = EditModeFake.VIEWER, EditModeFake.BUFF_BAR, EditModeFake.Find, EditModeFake.Named

local function New(width, height)
	local state = { saved = {}, active = 1 }
	local env, K = Suite.New(nil, width, height, function(e) EditModeFake.Install(e, state) end, function(_, addon)
		local choice = addon.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(addon.Setup.Apply(choice), "the first-run setup must apply")
	end)
	env.RunTimers()
	local seen = { rescales = 0, restyles = {} }
	K.Callbacks.Register("ScaleChanged", "test", function() seen.rescales = seen.rescales + 1 end)
	local restyle = K.Setup.EditMode.Restyle
	K.Setup.EditMode.Restyle = function(name, story, stamped)
		seen.restyles[#seen.restyles + 1] = stamped and "stamped" or "unstamped"
		return restyle(name, story, stamped)
	end
	return env, K, state, seen
end

local function Bar(state)
	return Find(Named(state, "KstyleUI DPS"), VIEWER, BUFF_BAR).anchorInfo.offsetX
end

local function Unstamped(K, state)
	K.Store.Account().editModeRows["KstyleUI DPS"][BUFF_BAR] = nil
	Find(Named(state, "KstyleUI DPS"), VIEWER, BUFF_BAR).anchorInfo.offsetX = 100
end

local function Forget(seen)
	seen.rescales = 0
	for i = #seen.restyles, 1, -1 do seen.restyles[i] = nil end
end

local function Screen(env, width, height)
	env.GetPhysicalScreenSize = function() return width, height end
	env.UIParent:SetSize(1080 * width / height, 1080)
	env.FireEvent("DISPLAY_SIZE_CHANGED")
	env.RunTimers()
end

local CHANGES = {
	{ "a HUD width change", function(env, K) K.Options.Write("Layout", "canvas", "16:9"); env.RunTimers() end },
	{ "an arrangement change", function(env, K) K.Options.Write("Layout", "arrangement", "spread"); env.RunTimers() end },
	{ "a screen change to 1920x1080", function(env) Screen(env, 1920, 1080) end },
}

local function Run(width, height, change, fives)
	local where = string.format("%dx%d, %s%s", width, height, fives and "Three rows of five then " or "", change[1])
	local env, K, state, seen = New(width, height)
	local size = K.Scale.AppliedUserScale()
	if fives then
		Forget(seen)
		K.Options.Write("ActionBars", "extraBarsLayout", "fives")
		env.RunTimers()
		assert(K.Store.Module("ActionBars").extraBarsApplied == "fives", where .. ": Three rows of five applies")
		assert(seen.rescales == 0 and K.Scale.AppliedUserScale() == size, where .. ": Three rows of five leaves the interface size alone")
	end
	Unstamped(K, state)
	Forget(seen)
	change[2](env, K)
	assert(seen.rescales > 0, where .. ": the change rescales the HUD")
	assert(#env._errors + K.ErrorCount() == 0, where .. ": no Lua error")
	return table.concat(seen.restyles, ","), Bar(state)
end

local checked = 0
local function Same(width, height, change)
	local modes, offset = Run(width, height, change, false)
	assert(modes:find("unstamped", 1, true) and offset ~= 100, string.format("%dx%d: %s with no pick re-places a viewer with no stamp (restyles %s, offset %s)", width, height, change[1], modes, tostring(offset)))
	local fivesModes, fivesOffset = Run(width, height, change, true)
	assert(fivesModes == modes, string.format("%dx%d: %s after Three rows of five restyles Edit Mode as it does with no pick (%s, without the pick %s)", width, height, change[1], fivesModes, modes))
	assert(fivesOffset == offset, string.format("%dx%d: %s after Three rows of five re-places a viewer with no stamp as it does with no pick (offset %s, without the pick %s)", width, height, change[1], tostring(fivesOffset), tostring(offset)))
	checked = checked + 1
end

for _, change in ipairs(CHANGES) do
	Same(5120, 1440, change)
end
Same(3440, 1440, CHANGES[1])

local function Switch(applied)
	local env, K, state, seen = New(5120, 1440)
	local from = K.Store.ProfileName()
	assert(K.Store.CopyProfile(from, "Saved"), "5120x1440: the profile copies")
	assert(K.Store.SetProfile("Saved"), "5120x1440: the saved profile loads")
	env.RunTimers()
	K.Options.Write("Layout", "canvas", "16:9")
	if applied ~= "off" then K.Options.Write("ActionBars", "extraBarsLayout", applied) end
	env.RunTimers()
	assert(K.Store.Module("ActionBars").extraBarsApplied == applied, "5120x1440: the saved profile has " .. applied .. " applied")
	assert(K.Store.SetProfile(from), "5120x1440: the first profile loads again")
	env.RunTimers()
	assert(K.Store.Module("ActionBars").extraBarsApplied == "off", "5120x1440: the first profile has Off applied")
	Unstamped(K, state)
	Forget(seen)
	assert(K.Store.SetProfile("Saved"), "5120x1440: the saved profile loads again")
	env.RunTimers()
	assert(seen.rescales > 0, "5120x1440: the profile switch rescales the HUD")
	assert(#env._errors + K.ErrorCount() == 0, "5120x1440: no Lua error on the profile switch")
	return table.concat(seen.restyles, ","), Bar(state)
end
local offModes, offOffset = Switch("off")
assert(offModes:find("unstamped", 1, true) and offOffset ~= 100, "5120x1440: switching to a saved profile with Off and another HUD width re-places a viewer with no stamp")
local fivesModes, fivesOffset = Switch("fives")
assert(fivesModes == offModes and fivesOffset == offOffset, string.format("5120x1440: switching to a saved profile with Three rows of five applied restyles as the switch to one with Off does (restyles %s, offset %s; with Off %s, %s)", fivesModes, tostring(fivesOffset), offModes, tostring(offOffset)))
checked = checked + 1

print("ok setup editmode fives rescale: " .. checked .. " later changes restyle as they do with no pick")
