-- test-widgets-theme-module-off.lua: DC-20261211-4, a theme change with a module off makes no call on that module's
-- frames, QoL's Target distance and loot feed among them, nor on any frame its files made outside Layout, such as QoL's
-- combat notice and guild chat cover or Action Bars' leave-vehicle button, and each module turned on again draws as
-- one that stayed on. A reskin module's own frames are left out: they stay on Blizzard's frames until a reload, so they
-- keep taking the theme.
local M = dofile("Tools/regression/module_off_lib.lua")

local QOL_KEYS = { "qol.range", "qol.lootfeed" }
local QOL_MADE = { "KstyleUI_QoL/Notices.lua", "KstyleUI_QoL/Windows.lua" }
local THEMED = { "QoL", "Bags", "ActionBars" }
local RESTYLED = { "QoL", "ActionBars", "Auras", "Bags", "UnitFrames" }
local THEME = {
	{ "Appearance", "fontScale", 1.3 },
	{ "Appearance", "accentSource", "custom" },
	{ "Widgets", "panelOpacity", 0.5 },
	{ "Widgets", "shadows", true },
}

local function Read(K)
	local look = {}
	for i, change in ipairs(THEME) do look[i] = K.Options.Read(change[1], change[2]) end
	return look
end

local function Theme(env, K, step, original)
	for i, change in ipairs(THEME) do
		local value = original[i]
		if step % 2 == 1 then value = change[3] end
		K.Options.Write(change[1], change[2], value)
		env.RunTimers()
		assert(K.Options.Read(change[1], change[2]) == value, change[2] .. " takes " .. tostring(value))
	end
end

local function QoLParts(env, K)
	local parts = M.Elements(K, QOL_KEYS)
	for _, root in ipairs(M.Made(env, QOL_MADE)) do parts[#parts + 1] = root end
	return parts
end

local stayedOn, themed, restyles = {}, {}, {}
local modules, original
do
	local env, K, reskins = M.Boot()
	modules, original = M.Running(K), Read(K)
	for _, key in ipairs(QOL_KEYS) do
		assert(K.Layout.Element(key) and K.Layout.Live(key), key .. " is a live QoL element after the default setup")
	end
	for _, folder in ipairs(QOL_MADE) do
		assert(#M.Made(env, { folder }) > 0, folder .. " made its frames, the combat notice and guild chat cover")
	end
	for step, module in ipairs(modules) do
		M.Cycle(env, K, module, false)
		M.Cycle(env, K, module, true)
		local roots = M.Roots(env, K, module, reskins)
		local before = M.Look(roots)
		M.Watch(env, function() Theme(env, K, step, original) end)
		stayedOn[module] = M.Look(roots)
		themed[module] = #M.Differences(before, stayedOn[module]) > 0
		restyles[module] = M.Restyled((M.Tree(roots)))
		if module == "QoL" then
			for _, part in ipairs(QoLParts(env, K)) do
				assert(M.Writes((M.Tree({ part }))) > 0, "with QoL on, a theme change restyles " .. part.path)
			end
		end
		M.Forget(env)
	end
	for _, module in ipairs(THEMED) do
		assert(themed[module], "the theme change shows on " .. module .. "'s frames, so matching it after a restart means something")
	end
	for _, module in ipairs(RESTYLED) do
		assert((restyles[module] or 0) > 0, "with " .. module .. " on, a theme change restyles its widgets, so counting none while off means something")
	end
	M.Settled(env, K, "a theme change with every module on")
end

do
	local env, K, reskins = M.Boot()
	for step, module in ipairs(modules) do
		M.Cycle(env, K, module, false)
		local roots = M.Roots(env, K, module, reskins)
		M.Watch(env, function() Theme(env, K, step, original) end)
		if module == "QoL" then
			for _, part in ipairs(QoLParts(env, K)) do
				local made, by = M.Writes((M.Tree({ part })))
				assert(made == 0, "with QoL off, a theme change makes no call on " .. part.path .. ": " .. by)
			end
		end
		local list = M.Tree(roots)
		local made, by = M.Writes(list)
		assert(made == 0, "with " .. module .. " off, a theme change makes no call on its frames: " .. by)
		local count = M.Restyled(list)
		assert(count == 0, "with " .. module .. " off, a theme change restyles none of its widgets: " .. count)
		M.Forget(env)
		M.Cycle(env, K, module, true)
		local differences = M.Differences(stayedOn[module], M.Look(M.Roots(env, K, module, reskins)))
		assert(#differences == 0, module .. " turned on after a theme change draws as one that stayed on through it: "
			.. #differences .. " differ, first " .. tostring(differences[1]))
	end
	M.Settled(env, K, "a theme change with each module off in turn")
end

print("ok: a theme change makes no call on the frames of a module that is off, and the module takes the theme when it starts")
