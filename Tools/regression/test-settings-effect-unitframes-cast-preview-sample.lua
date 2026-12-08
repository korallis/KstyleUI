-- test-settings-effect-unitframes-cast-preview-sample.lua: with Unit Frames off, the settings window's live preview is the only cast bar drawn, so on the player, or on the frame kinds given, in every style each frame offers under both HUD styles, on the frame and, under Medallions, off it, the preview draws a sample cast bar, and Spell icon, Spell timer, Caps spell name and Spell target each change that sample where they show and leave it where they hide. test-settings-effect-unitframes-cast-preview-sample-target.lua runs it on the target.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KINDS = { ... }
if #KINDS == 0 then KINDS = { "player" } end
local ROWS = { "castbarIcon", "castbarTimer", "castbarCaps", "castbarTarget" }
local OWN = { castbar = true, castbarIcon = true, castbarIconSize = 8, castbarTarget = true }
local problems, shownSeen, hiddenSeen = {}, false, false

local function Number(value)
	return type(value) == "number" and string.format("%.3f", value) or tostring(value)
end

local function Point(point)
	return point and table.concat({ tostring(point[1]), tostring(point[3]), Number(point[4]), Number(point[5]) }, " ") or "-"
end

-- Reading(object, depth, out): each shown frame and region under object, with its size, first anchor, alpha, text and
-- texture, in the bar's own units, so two fresh loads compare by it whatever scale the preview fits itself to.
local function Reading(object, depth, out)
	if not rawget(object, "_shown") then return end
	local text = object.GetText and object:GetText() or nil
	local texture = object.GetTexture and object:GetTexture() or nil
	out[#out + 1] = string.rep(" ", depth) .. table.concat({ Number(rawget(object, "_width")), Number(rawget(object, "_height")),
		Point((rawget(object, "_points") or {})[1]), Number(rawget(object, "_alpha")), tostring(text), tostring(texture) }, " | ")
	for _, region in ipairs(rawget(object, "_regions") or {}) do
		if region ~= object then Reading(region, depth + 1, out) end
	end
	for _, child in ipairs(rawget(object, "_kids") or {}) do
		Reading(child, depth + 1, out)
	end
end

-- Sample(env, kind) -> what the preview draws of kind's sample cast bar, or "no sample cast".
local function Sample(env, kind)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == kind and cb.unit == nil and frame:IsVisible() then
			local out = {}
			Reading(cb.frame, 0, out)
			return table.concat(out, "\n")
		end
	end
	return "no sample cast"
end

local function Module(shared)
	local module = { enabled = false }
	for field, value in pairs(shared or {}) do module[field] = value end
	return module
end

local function Check(kind, label, profile)
	local base, K = U.PreviewBoot(Effect.FreshSaved(profile()))
	base.RunTimers()
	local fresh = Sample(base, kind)
	if fresh == "no sample cast" then
		problems[#problems + 1] = label .. ", Unit Frames off: the preview draws no sample cast bar, so no cast row changes the screen"
		return
	end
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do rows[entry.row.key] = entry end
	for _, name in ipairs(ROWS) do
		local key = kind .. "." .. name
		local entry = rows[key]
		local shown = Effect.Shown(K, "UnitFrames", entry)
		shownSeen, hiddenSeen = shownSeen or shown == "shown", hiddenSeen or shown ~= "shown"
		local value = Effect.Values(entry.row, K.Options.Read("UnitFrames", key), key)[1]
		local saved = Effect.FreshSaved(profile())
		saved.profiles.Default.UnitFrames[kind][name] = value
		local moved = U.PreviewBoot(saved)
		moved.RunTimers()
		local changed = Sample(moved, kind) ~= fresh
		if (shown == "shown") ~= changed then
			problems[#problems + 1] = label .. ", Unit Frames off: " .. key .. " is " .. shown .. " but saving " .. tostring(value) .. " "
				.. (changed and "changes" or "leaves") .. " the preview's sample cast bar"
		end
		collectgarbage()
	end
end

for _, kind in ipairs(KINDS) do
	for _, context in ipairs(U.Contexts(kind)) do
		for _, variant in ipairs({ { "on the frame" }, { "off the frame", { castbarOnFrame = false } } }) do
			if variant[2] == nil or context.hud == "medallions" then
				Check(kind, context.label .. ", " .. variant[1], function() return context.profile(OWN, Module(variant[2])) end)
				collectgarbage()
			end
		end
	end
end
if not (shownSeen and hiddenSeen) then
	problems[#problems + 1] = "no row showed in one context and hid in another, so the comparison cannot fail"
end
Effect.Assert({}, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " cast preview sample settings effect ok")
