-- test-skins-item-levels-off.lua: the character sheet's item levels do no work while Skins, the character window's
-- switch or Window Skins > Character > Item levels is off (DC-20261210-4). Their setting and profile callbacks start
-- and stop with the module. The inspect window's hooks (InspectFrame_LoadUI from its bootstrap, then
-- InspectPaperDollItemSlotButton_Update, Blizzard_InspectUI/Mainline/InspectPaperDollFrame.lua:245) go in on the
-- first enable, whether the inspect window loads before or after it, once however often the module starts, and never
-- while it is off. While off, no slot, inspect, settings or profile path asks a slot for its ID, reads an item or
-- paints a number. Turning any of the three off clears every number on both windows at once; turning it on again
-- labels the open windows' slots, including slots first shown while it was off (the inspect slots through Blizzard's
-- INSPECTPAPERDOLLFRAME_SLOTS, Camelot/Blizzard_InspectUI.lua:13). A start that throws is rolled back: the hooks stay
-- quiet until the module starts again, which retries a hook the client refused. Window Skins switched off in combat clears and quiets them at once, while Core
-- waits for combat to end to stop the module. While off, setting and profile changes run no Character.lua code. The probe counts slot ID reads made from Character.lua with the quality rims
-- off: Blizzard's own slot scripts read the ID on every equipment event, and the rims stay part of the skin a reload
-- removes.
local S = dofile("Tools/regression/skins_env.lua")
local Windows = dofile("Tools/regression/skins_windows.lua")

local SKIN = "@KstyleUI_Skins/Character.lua"
local PLAYER = { "CharacterHeadSlot", "CharacterMainHandSlot", "CharacterRangedSlot" }

local function Level(slot)
	for _, region in ipairs({ slot:GetRegions() }) do
		if region:GetObjectType() == "FontString" then
			return region
		end
	end
	return nil
end

local function Shown(slot)
	local text = Level(slot)
	return text ~= nil and text:IsShown() and tostring(text:GetText()) or nil
end

local function Event(slot, event, ...)
	slot:GetScript("OnEvent")(slot, event, ...)
end

local function Boot(off, inspectFirst, saved)
	local B
	local env, K, ns = S.New({
		enabled = not off,
		saved = saved,
		setup = function(env)
			env.InspectFrame_LoadUI = function()
				Windows.InspectLoad(env)
				env.InspectPaperDollItemSlotButton_Update = env.InspectPaperDollItemSlotButton_Update or function() end
				return true
			end
			if inspectFirst then
				env.InspectFrame_LoadUI()
			end
		end,
		before = function(env)
			B = S.Blizzard(env)
			Windows.Build("character", env, B)
		end,
	})
	K.Options.Write("Skins", "character.qualityBorders", false)
	local t = { env = env, K = K, ns = ns, ids = { player = 0, inspect = 0 }, reads = 0, paints = 0, hooks = 0, player = {} }
	local function Watch(slot, kind)
		local getID = slot.GetID
		slot.GetID = function(self)
			if debug.getinfo(2, "S").source == SKIN then
				t.ids[kind] = t.ids[kind] + 1
			end
			return getID(self)
		end
	end
	for _, name in ipairs(PLAYER) do
		t.player[#t.player + 1] = env[name]
		Watch(env[name], "player")
	end
	local inspect = B.frame("Frame", nil, "InspectFrame")
	inspect.unit = "target"
	t.inspect = B.frame("Button", inspect, "InspectHeadSlot")
	t.inspect:SetID(1)
	Watch(t.inspect, "inspect")
	local link = env.GetInventoryItemLink
	env.GetInventoryItemLink = function(unit, id)
		t.reads = t.reads + 1
		return link(unit, id)
	end
	local hook = env.hooksecurefunc
	env.hooksecurefunc = function(...)
		t.hooks = t.hooks + 1
		return hook(...)
	end
	function t.Update()
		env.InspectPaperDollItemSlotButton_Update(t.inspect)
	end
	local painted = {}
	local function WatchText(slot)
		local text = Level(slot)
		if not text or painted[text] then
			return
		end
		painted[text] = true
		for _, method in ipairs({ "Show", "Hide", "SetText", "SetTextColor" }) do
			local original = text[method]
			text[method] = function(self, ...)
				t.paints = t.paints + 1
				return original(self, ...)
			end
		end
	end
	function t.Count(fn)
		for _, slot in ipairs(t.player) do
			WatchText(slot)
		end
		WatchText(t.inspect)
		t.ids.player, t.ids.inspect, t.reads, t.paints, t.hooks = 0, 0, 0, 0, 0
		fn()
		return t.ids.player, t.ids.inspect, t.reads
	end
	function t.Quiet(label, fn)
		local player, inspected, reads = t.Count(fn)
		assert(player == 0 and inspected == 0, label .. ": no slot is asked for its ID, got " .. player .. " character and " .. inspected .. " inspect")
		assert(reads == 0, label .. ": no item is read, got " .. reads)
		assert(t.paints == 0, label .. ": no number is painted or hidden, got " .. t.paints .. " calls")
		assert(t.hooks == 0, label .. ": no hook is installed, got " .. t.hooks)
	end
	function t.Untouched(label)
		local calls = 0
		debug.sethook(function()
			if debug.getinfo(2, "S").source == SKIN then
				calls = calls + 1
			end
		end, "c")
		local ok, err = pcall(function()
			K.Options.Write("Skins", "character.itemLevels", false)
			K.Options.Write("Skins", "character.itemLevels", true)
			K.Options.Write("Skins", "character.enabled", false)
			K.Options.Write("Skins", "character.enabled", true)
			K.Callbacks.Fire("ProfileChanged", "Default", "Default")
		end)
		debug.sethook()
		assert(ok, err)
		assert(calls == 0, label .. ": setting and profile changes run no character sheet code, got " .. calls .. " calls")
	end
	function t.Cleared(label)
		for _, slot in ipairs(t.player) do
			assert(Shown(slot) == nil, label .. ": " .. slot:GetName() .. " shows no number, got " .. tostring(Shown(slot)))
		end
		assert(Shown(t.inspect) == nil, label .. ": the inspect slot shows no number, got " .. tostring(Shown(t.inspect)))
	end
	function t.Labelled(label)
		assert(Shown(t.player[1]) == "45" and Shown(t.player[2]) == "42" and Shown(t.player[3]) == "36",
			label .. ": the open character window shows its item levels")
		assert(Shown(t.inspect) == "45", label .. ": the open inspect window shows its item level, got " .. tostring(Shown(t.inspect)))
	end
	function t.Reopen()
		env.CharacterFrame:Hide()
		S.Show(env.CharacterFrame)
	end
	function t.Errors()
		assert(#env._errors == 0, tostring(env._errors[1]))
	end
	return t
end

local function Busy(t)
	t.env.InspectFrame_LoadUI()
	t.Update()
	t.Reopen()
	for id = 1, 19 do
		for _, slot in ipairs(t.player) do
			Event(slot, "PLAYER_EQUIPMENT_CHANGED", id)
		end
	end
end

local t = Boot(false, false)
S.Show(t.env.CharacterFrame)
assert(t.ns.Skins.IsApplied("character"), "the character sheet skin applies")
t.env.InspectFrame_LoadUI()
t.Update()
t.Labelled("Skins on")

t.K.Options.Write("Skins", "enabled", false)
assert(not t.K.Modules.IsRunning("Skins"), "Skins is off")
t.Untouched("Skins off")
t.Quiet("Skins off", function()
	t.K.Options.Write("Skins", "character.itemLevels", false)
	t.K.Options.Write("Skins", "character.itemLevels", true)
	t.K.Callbacks.Fire("ProfileChanged", "Default", "Default")
	Busy(t)
end)
t.Cleared("switching Skins off")

t.K.Options.Write("Skins", "enabled", true)
t.Labelled("Skins on again")
local _, _, reads = t.Count(t.Update)
assert(reads == 1, "an off and on cycle still hooks the inspect slot update once, got " .. reads .. " reads")
t.K.Options.Write("Skins", "enabled", false)
t.K.Options.Write("Skins", "enabled", true)
_, _, reads = t.Count(t.Update)
assert(reads == 1, "and so does a second cycle, got " .. reads .. " reads")
t.Reopen()
t.Labelled("reopened after the cycles")
t.Errors()

for _, setting in ipairs({ "character.enabled", "character.itemLevels" }) do
	t.K.Options.Write("Skins", setting, false)
	t.Cleared(setting .. " off")
	t.Quiet(setting .. " off", function()
		Busy(t)
	end)
	local _, inspected, read = t.Count(function()
		t.K.Callbacks.Fire("ProfileChanged", "Default", "Default")
	end)
	assert(inspected == 0 and read == 0 and t.paints == 0, setting .. " off: a profile refresh leaves the item levels alone, got "
		.. inspected .. " inspect IDs, " .. read .. " reads and " .. t.paints .. " paints")
	t.Cleared(setting .. " off after every update")
	t.K.Options.Write("Skins", setting, true)
	t.Labelled(setting .. " on again")
end
t.Errors()

t.env.SetCombat(true)
t.K.Options.Write("Skins", "enabled", false)
assert(t.K.Modules.IsRunning("Skins"), "Window Skins switched off in combat stops when combat ends")
t.Cleared("Window Skins switched off in combat")
t.Quiet("Window Skins switched off in combat", function()
	t.K.Callbacks.Fire("ProfileChanged", "Default", "Default")
	Busy(t)
end)
t.Cleared("Window Skins switched off in combat, every update")
t.K.Options.Write("Skins", "enabled", true)
t.Labelled("Window Skins switched on again before combat ends")
t.K.Options.Write("Skins", "enabled", false)
t.Cleared("and off again")
t.env.SetCombat(false)
assert(not t.K.Modules.IsRunning("Skins"), "Skins stops once combat ends")
t.Cleared("once combat ends")
t.K.Options.Write("Skins", "enabled", true)
t.Labelled("Window Skins on after the combat")
t.Errors()

t.K.Options.Write("Skins", "enabled", false)
local refuse = t.inspect.IsVisible
t.inspect.IsVisible = function()
	error("probe: the inspect slot refuses")
end
t.K.Options.Write("Skins", "enabled", true)
t.inspect.IsVisible = refuse
assert(t.K.Modules.IsRunning("Skins"), "a throwing item-level start leaves the rest of Skins running")
assert(#t.env._errors == 1 and tostring(t.env._errors[1]):find("probe: the inspect slot refuses", 1, true), "and reports the error, got " .. tostring(t.env._errors[1]))
table.remove(t.env._errors, 1)
t.Cleared("a start that throws")
t.Quiet("after a start that throws", function()
	t.K.Options.Write("Skins", "character.itemLevels", false)
	t.K.Options.Write("Skins", "character.itemLevels", true)
	t.K.Callbacks.Fire("ProfileChanged", "Default", "Default")
	Busy(t)
end)
t.Cleared("after a start that throws, every update")
t.K.Options.Write("Skins", "enabled", false)
t.K.Options.Write("Skins", "enabled", true)
t.Labelled("the next start")
t.Errors()

local itemLevelsOff = { version = 2, profiles = { Default = { Skins = { enabled = true, character = { enabled = true, itemLevels = false } } } }, characters = {}, layouts = {}, account = { setupSeen = true } }
t = Boot(false, false, itemLevelsOff)
S.Show(t.env.CharacterFrame)
t.env.InspectFrame_LoadUI()
t.Update()
assert(t.ns.Skins.IsApplied("character"), "the character sheet first opens with Item levels off")
t.Cleared("Item levels off from the start")
t.K.Options.Write("Skins", "character.itemLevels", true)
t.Labelled("Item levels turned on with both windows open")
t.Errors()

t = Boot(true, true)
t.Quiet("Skins never on, the inspect window loaded first", function()
	t.K.Options.Write("Skins", "character.itemLevels", false)
	t.K.Options.Write("Skins", "character.itemLevels", true)
	t.K.Callbacks.Fire("ProfileChanged", "Default", "Default")
	Busy(t)
end)
t.Cleared("Skins never on")
t.Untouched("Skins never on")
t.K.Options.Write("Skins", "enabled", true)
t.Labelled("enabling Skins with both windows open")
_, _, reads = t.Count(t.Update)
assert(reads == 1, "and the inspect slot update is hooked once, got " .. reads .. " reads")
t.Errors()

t = Boot(true, false)
t.K.Options.Write("Skins", "enabled", true)
t.K.Options.Write("Skins", "enabled", false)
t.Quiet("the inspect window loads while Skins is off", function()
	Busy(t)
end)
t.K.Options.Write("Skins", "enabled", true)
assert(Shown(t.inspect) == "45", "once Skins is on again the open inspect window is labelled, got " .. tostring(Shown(t.inspect)))
_, _, reads = t.Count(t.Update)
assert(reads == 1 and t.hooks == 0, "its slot update is hooked once, got " .. reads .. " reads and " .. t.hooks .. " new hooks")
t.Errors()

t = Boot(true, false)
local install = t.env.hooksecurefunc
t.env.hooksecurefunc = function(name, ...)
	t.env.hooksecurefunc = install
	assert(name ~= "InspectFrame_LoadUI", "probe: the client refuses the loader hook once")
	return install(name, ...)
end
t.K.Options.Write("Skins", "enabled", true)
assert(#t.env._errors == 1 and tostring(t.env._errors[1]):find("probe: the client refuses the loader hook once", 1, true), "a refused hook is reported, got " .. tostring(t.env._errors[1]))
table.remove(t.env._errors, 1)
t.K.Options.Write("Skins", "enabled", false)
t.K.Options.Write("Skins", "enabled", true)
t.env.InspectFrame_LoadUI()
t.Update()
assert(Shown(t.inspect) == "45", "the next start installs the refused hook, got " .. tostring(Shown(t.inspect)))
t.Errors()

print("skins item levels off ok")
