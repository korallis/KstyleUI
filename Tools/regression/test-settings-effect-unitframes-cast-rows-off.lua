-- test-settings-effect-unitframes-cast-rows-off.lua: on the player and target, or on the frame kinds given, the cast bar rows that follow the cast bar's layout (Spell icon, Spell icon size, Icon on the right, the icon's X and Y, and Spell target place) show the same with Unit Frames off as on, in every style each frame offers under both HUD styles, on the frame and, under Medallions, off it, on the player's cast bar narrowed in Edit Mode, and on the player's Medallions slab bar moved in Edit Mode, whose preview sample agrees too: they follow the frame's configured cast bar, not a running one. With Unit Frames off, the settings window's live preview, the only cast bar then drawn, changes with each icon row that shows and with none that hides. test-settings-effect-unitframes-cast-rows-off-others.lua runs it on the focus and boss, and -rows-off-pet.lua on the pet.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local KINDS = { ... }
if #KINDS == 0 then KINDS = { "player", "target" } end
local ICON_ROWS = { "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }
local ROWS = { "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY", "castbarTargetPlace" }
-- The icon is saved at 8 units, below every cast bar's height here, so both ends of the size slider change it.
local OWN = { castbar = true, castbarIcon = true, castbarIconSize = 8, castbarTarget = true }
local problems, shownSeen, hiddenSeen = {}, false, false

local function Shown(K, kind)
	local rows, out = {}, {}
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do rows[entry.row.key] = entry end
	for _, name in ipairs(ROWS) do
		local shown = Effect.Shown(K, "UnitFrames", rows[kind .. "." .. name])
		shownSeen, hiddenSeen = shownSeen or shown == "shown", hiddenSeen or shown ~= "shown"
		out[#out + 1] = name .. " " .. shown
	end
	return table.concat(out, ", ")
end

local function Module(shared, enabled)
	local module = { enabled = enabled }
	for field, value in pairs(shared or {}) do module[field] = value end
	return module
end

local function Narrowed(saved)
	saved.layouts.Default = { ["unitframes.castbar.player"] = { width = 20, height = 40 } }
	return saved
end

local function Copy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for key, field in pairs(value) do out[key] = Copy(field) end
	return out
end

-- Moved(profile) -> a layout function for Compare: the player's cast bar dragged off its seat in Edit Mode while Unit
-- Frames runs, with Cast bar on frame left on. Under Medallions Layout keeps the move in the style's own entry
-- ("medallions:unitframes.castbar.player"), which the element reads once registered; with Unit Frames off it is never
-- registered, so the rows and the preview must read that saved, styled entry through Layout's own rules.
local function Moved(profile)
	local saved = Effect.FreshSaved(profile(true))
	local env, K = U.EffectBoot(saved)
	env.RunTimers()
	local key = "unitframes.castbar.player"
	local default = K.Layout.Element(key).default
	K.Layout.Update(key, { x = default.x + 120, y = default.y + 40 })
	env.RunTimers()
	local layouts = Copy(saved.layouts)
	collectgarbage()
	return function(fresh)
		fresh.layouts = Copy(layouts)
		return fresh
	end
end

-- Same answer: each context loaded with Unit Frames on and off. Returns the answer with Unit Frames on.
local function Compare(kind, label, profile, layout)
	local answers = {}
	for _, enabled in ipairs({ true, false }) do
		local saved = Effect.FreshSaved(profile(enabled))
		local env, K = U.EffectBoot(layout and layout(saved) or saved)
		env.RunTimers()
		answers[enabled] = Shown(K, kind)
		collectgarbage()
	end
	if answers[true] ~= answers[false] then
		problems[#problems + 1] = label .. ": the rows show differently with Unit Frames off (" .. answers[false] .. ") than on (" .. answers[true] .. ")"
	end
	return answers[true]
end

-- SampleIcon(env, kind) -> what the preview draws of kind's sample cast bar icon, anchors and size included: only two fresh
-- loads compare by it, since a write nudges the preview's scale.
local function SampleIcon(env, kind)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == kind and cb.unit == nil and frame:IsVisible() then
			if not (cb.iconFrame:IsVisible() and #cb.icon._points > 0) then return "no icon" end
			local p = rawget(cb.iconFrame, "_points")[1]
			return string.format("icon at %s %.3f %.3f size %.3f x %.3f", tostring(p and p[1]), p and p[4] or 0, p and p[5] or 0, rawget(cb.iconFrame, "_width") or 0, rawget(cb.iconFrame, "_height") or 0)
		end
	end
	return "no sample cast"
end

-- With Unit Frames off, each icon row saved before a fresh load of the preview changes its sample icon exactly where it
-- shows. Returns false when the preview draws no icon in this context, so the caller can try the next.
local function Preview(kind, label, profile)
	local base, K = U.PreviewBoot(Effect.FreshSaved(profile(false)))
	base.RunTimers()
	local fresh = SampleIcon(base, kind)
	if fresh:find("^no ") then return false end
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do rows[entry.row.key] = entry end
	for _, name in ipairs(ICON_ROWS) do
		local key = kind .. "." .. name
		local shown = Effect.Shown(K, "UnitFrames", rows[key])
		local value = Effect.Values(rows[key].row, K.Options.Read("UnitFrames", key), key)[1]
		local saved = Effect.FreshSaved(profile(false))
		saved.profiles.Default.UnitFrames[kind][name] = value
		local moved = U.PreviewBoot(saved)
		moved.RunTimers()
		local now = SampleIcon(moved, kind)
		if (shown == "shown") ~= (now ~= fresh) then
			problems[#problems + 1] = label .. ", Unit Frames off: " .. key .. " is " .. shown .. " but saving " .. tostring(value) .. " " .. (now ~= fresh and "changes" or "leaves")
				.. " the preview's sample icon (" .. fresh .. (now ~= fresh and " to " .. now or "") .. ")"
		end
		collectgarbage()
	end
	return true
end

for _, kind in ipairs(KINDS) do
	local previewed = {}
	for _, context in ipairs(U.Contexts(kind)) do
		for _, variant in ipairs({ { "on the frame" }, { "off the frame", { castbarOnFrame = false } } }) do
			if variant[2] == nil or context.hud == "medallions" then
				local label = context.label .. ", " .. variant[1]
				local function profile(enabled) return context.profile(OWN, Module(variant[2], enabled)) end
				Compare(kind, label, profile)
				if not previewed[context.hud] then previewed[context.hud] = Preview(kind, label, profile) end
			end
		end
	end
	if not (previewed.medallions or previewed.frames) then
		problems[#problems + 1] = kind .. ": the preview draws its sample icon in no context, so no check against it can fail"
	end
	if kind == "player" then
		Compare(kind, "player, frames column, cast bar 20 x 40 in Edit Mode", function(enabled)
			return { HudStyle = { style = "frames" }, UnitFrames = { enabled = enabled, edit = "player", player = { castbar = true, style = "column", castbarIcon = true } } }
		end, Narrowed)
		local function medallions(enabled)
			return { HudStyle = { style = "medallions" }, UnitFrames = { enabled = enabled, edit = "player", player = { castbar = true, castbarIcon = true } } }
		end
		local moved, label = Moved(medallions), "player, medallions slab, cast bar moved in Edit Mode with Cast bar on frame on"
		local on = Compare(kind, label, medallions, moved)
		if not on:find("castbarIcon hidden", 1, true) then
			problems[#problems + 1] = label .. ": with Unit Frames on, the moved bar is its own element, which draws no icon under Medallions, so Spell icon hides; got " .. on
		end
		local samples = {}
		for _, enabled in ipairs({ true, false }) do
			local env = U.PreviewBoot(moved(Effect.FreshSaved(medallions(enabled))))
			env.RunTimers()
			samples[enabled] = SampleIcon(env, kind)
			collectgarbage()
		end
		if samples[true] ~= samples[false] then
			problems[#problems + 1] = label .. ": the preview draws its sample differently with Unit Frames off (" .. samples[false] .. ") than on (" .. samples[true] .. ")"
		end
	end
end
if not (shownSeen and hiddenSeen) then
	problems[#problems + 1] = "no row showed in one context and hid in another, so the comparison cannot fail"
end
Effect.Assert({}, problems)
print("unit frames " .. table.concat(KINDS, ", ") .. " cast rows with unit frames off settings effect ok")
