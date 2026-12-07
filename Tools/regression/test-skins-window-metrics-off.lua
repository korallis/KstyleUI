-- test-skins-window-metrics-off.lua: a window whose skin is switched off after it applied still takes the shared window measures each time it shows. When the game lays the title or a button out again while the window is hidden, the next show puts it back at the measure's place. This pins staging's behaviour, which DC-20261207-15 keeps; #1155 (DC-20261207-11) deliberately changes it to place the measures only while the window's skin is on, and whichever of the two merges second flips these assertions to expect the game's own layout to stay.
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S

-- Only windows where nothing but the window measures places objects on show: the merchant, trainer and world map skins
-- also place some with the skin off, outside #1155's gate.
local WHERE = { "character", "loot", "addonlist" }

local failures = {}
local function check(ok, message)
	if not ok then
		failures[#failures + 1] = message
	end
end

local function Num(v)
	return type(v) == "number" and string.format("%.4f", v) or tostring(v)
end

-- Paths name an object the same way in every boot of a stand-in, so two boots can be compared.
local function Layout(parts)
	local order, paths = {}, {}
	local function Walk(frame, path)
		paths[frame] = path
		order[#order + 1] = frame
		for i, region in ipairs({ frame:GetRegions() }) do
			if not paths[region] then
				paths[region] = path .. ".r" .. i
				order[#order + 1] = region
			end
		end
		for i, child in ipairs({ frame:GetChildren() }) do
			if not paths[child] then
				Walk(child, path .. ".c" .. i)
			end
		end
	end
	for i, frame in ipairs(parts.show) do
		if not paths[frame] then
			Walk(frame, "w" .. i)
		end
	end
	return order, paths
end

local function Points(object)
	local points = {}
	for i = 1, object:GetNumPoints() do
		points[i] = { object:GetPoint(i) }
	end
	return points
end

local function Describe(points, paths)
	local out = {}
	for i, p in ipairs(points) do
		local relative = p[2]
		local name = relative and (paths[relative] or relative:GetName() or "<" .. relative:GetObjectType() .. ">") or "nil"
		out[i] = tostring(p[1]) .. ">" .. name .. ":" .. tostring(p[3]) .. "@" .. Num(p[4]) .. "," .. Num(p[5])
	end
	return table.concat(out, " ")
end

local function Show(env, parts)
	for _, frame in ipairs(parts.show) do
		S.Show(frame)
	end
	env.RunTimers()
	S.W.Settle(env)
end

local function TitleOf(frame)
	local container = frame.TitleContainer or type(frame.BorderFrame) == "table" and frame.BorderFrame.TitleContainer
	return type(container) == "table" and container.TitleText or type(frame.Header) == "table" and frame.Header.Text or nil
end

local function Boot(spec, metrics)
	local parts
	local env, K = S.New({ saved = {
		version = 12, profiles = { Default = { Skins = { windowMetrics = metrics } } },
		characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
	}, before = function(e)
		parts = select(2, Windows.Build(spec.key, e, S.Blizzard(e)))
	end })
	local order, paths = Layout(parts)
	local blizzard, skinned = {}, {}
	for _, object in ipairs(order) do
		blizzard[object] = Points(object)
	end
	K.Modules.Enable("Skins")
	if spec.addon then
		S.LoadAddOn(env, spec.addon)
	end
	Show(env, parts)
	for _, object in ipairs(order) do
		skinned[object] = Points(object)
	end
	return { env = env, K = K, parts = parts, order = order, paths = paths, blizzard = blizzard, skinned = skinned }
end

local function Relay(objects, layout)
	for _, object in ipairs(objects) do
		object:ClearAllPoints()
		for _, p in ipairs(layout[object]) do
			object:SetPoint(unpack(p))
		end
	end
end

local function Reshow(boot, objects)
	for _, frame in ipairs(boot.parts.show) do
		frame:Hide()
	end
	Relay(objects, boot.blizzard)
	Show(boot.env, boot.parts)
end

-- Placed(boot) -> by path, the objects back at their skinned place after the game lays the window out again with the
-- skin on; the rest are put back.
local function Placed(boot)
	local moved = {}
	for _, object in ipairs(boot.order) do
		if Describe(boot.blizzard[object], boot.paths) ~= Describe(boot.skinned[object], boot.paths) then
			moved[#moved + 1] = object
		end
	end
	Reshow(boot, moved)
	local placed, kept = {}, {}
	for _, object in ipairs(moved) do
		if Describe(Points(object), boot.paths) == Describe(boot.skinned[object], boot.paths) then
			placed[boot.paths[object]] = object
		else
			kept[#kept + 1] = object
		end
	end
	Relay(kept, boot.skinned)
	return placed
end

local titles, buttons, pinned, windows = {}, 0, 0, 0
for _, key in ipairs(WHERE) do
	local spec = Windows.Spec(key)
	local boot, bare = Boot(spec, true), Boot(spec, false)
	local function Shown(object, layout)
		return Describe(layout and layout[object] or Points(object), boot.paths)
	end
	-- Anything that also comes back with the window measures off is the skin's own work, not theirs.
	local measured, others = Placed(boot), Placed(bare)
	local placed = {}
	for _, object in ipairs(boot.order) do
		local path = boot.paths[object]
		if measured[path] and not others[path] then
			placed[#placed + 1] = object
		end
	end
	for _, skin in ipairs(spec.skins) do
		boot.K.Options.Write("Skins", skin .. ".enabled", false)
	end
	boot.env.RunTimers()
	Reshow(boot, placed)
	local windowTitles = {}
	for _, frame in ipairs(boot.parts.show) do
		local title = TitleOf(frame)
		if title then
			windowTitles[title] = true
		end
	end
	for _, object in ipairs(placed) do
		local path = boot.paths[object]
		-- Pins staging; whichever of #1155 and DC-15 merges second flips this (see the first line).
		check(Shown(object) == Shown(object, boot.skinned), spec.key .. "|" .. path .. " " .. object:GetObjectType()
			.. ", its skin off, shown after the game laid it out again: " .. Shown(object) .. "; the window measure placed it at "
			.. Shown(object, boot.skinned))
		pinned = pinned + 1
		if windowTitles[object] then
			titles[spec.key] = true
		elseif object:GetObjectType() == "Button" or object:GetObjectType() == "CheckButton" then
			buttons = buttons + 1
		end
	end
	if #placed > 0 then
		windows = windows + 1
	end
	for _, booted in ipairs({ boot, bare }) do
		check(#booted.env._errors == 0 and booted.K.ErrorCount() == 0, spec.key .. ": " .. tostring(booted.env._errors[1]))
	end
end

for _, key in ipairs(WHERE) do
	check(titles[key], key .. ": the window's title was not among the objects the window measures place")
end
check(buttons > 0, "no button the window measures place was laid out again by the game")

if #failures > 0 then
	table.sort(failures)
	for i = 1, math.min(#failures, 40) do
		print(failures[i])
	end
	error(#failures .. " checks failed (first 40 above)")
end
local titled = {}
for key in pairs(titles) do
	titled[#titled + 1] = key
end
table.sort(titled)
print("skins window metrics off ok: " .. pinned .. " objects in " .. windows .. " windows go back to the window measures on show with their skin off: "
	.. buttons .. " buttons and the titles of " .. table.concat(titled, ", "))
