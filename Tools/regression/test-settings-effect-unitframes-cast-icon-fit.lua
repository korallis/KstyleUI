-- test-settings-effect-unitframes-cast-icon-fit.lua: with no argument, or "live", the live bars; with "preview" (test-settings-effect-unitframes-cast-icon-fit-preview.lua), the preview with Unit Frames on and off. the Spell icon rows follow the cast bar Layout actually draws and the room its layout path leaves the icon. The player's Frames Column bar saved 6 x 40 but matching the player frame's width draws wide, so every icon row shows and acts; saved 200 and matched down to 6 with Extra width, or saved 8.3 and snapped to 8, it draws no icon, so every icon row hides and none changes the screen; resizing the player frame in Edit Mode refreshes the rows the open settings window draws. The target's Frames Plate bar set to 6 x 40 is taller than wide, so its icon sits centred across it: Icon on the right hides and changes nothing, while Spell icon size still draws a smaller icon (5 units under the bar's 6). Both bars, loaded with Unit Frames on and off and the settings window open on its preview, answer alike in the rows, the live bar and the preview: the preview's sample is the bar Layout draws, and each icon row written through K.Options.Write changes the preview's sample icon exactly where it shows. So does a bar matching the player frame's width while the player frame matches its height, which resolves one axis at a time with Unit Frames off as Layout draws it on. In a pane holding the frame at half scale, a 9 x 40 bar, which keeps no unit of spell texture beside its gap on the HUD's grid, draws no icon, and an 11 x 40 bar, which fits a 3-unit icon on the HUD's grid, draws it: the preview draws the icon the HUD decides and never decides again on its own grid. Wherever the preview draws an icon, its spell art keeps a positive area, at half scale too.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local Scene = dofile("Tools/render/scene.lua")

local PLAYER, TARGET = "unitframes.castbar.player", "unitframes.castbar.target"
local results, problems = {}, {}

local function Keys(kind)
	local out = {}
	for _, name in ipairs({ "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }) do out[#out + 1] = kind .. "." .. name end
	return out
end

local function Saved(key, entry)
	return function(saved)
		saved.layouts = saved.layouts or {}
		saved.layouts.Default = saved.layouts.Default or {}
		saved.layouts.Default[key] = entry
		return saved
	end
end

local function Boot(key, entry)
	local save = Saved(key, entry)
	return function(saved) return U.EffectBoot(save(saved)) end
end

local function Profile(kind, style)
	return { HudStyle = { style = "frames" }, UnitFrames = { enabled = true, edit = kind, [kind] = { castbar = true, style = style, castbarIcon = true, castbarIconSize = 0 } } }
end

local function Add(found)
	for _, result in ipairs(found[1] and found or { found }) do
		result.env, result.K = nil, nil
		results[#results + 1] = result
	end
	collectgarbage()
end

local function Matched(width, extra)
	return { width = width, height = 40, matchWidth = true, extraWidth = extra, link = { width = "unitframes.player" } }
end

local function SizeValues(size)
	return function(row, current, key)
		return key:find("castbarIconSize$") and { size } or Effect.Values(row, current)
	end
end

local PART = ... or "live"
if PART == "live" then
	Add(Effect.Exact({ boot = Boot(PLAYER, Matched(6, 0)), resolved = true, module = "UnitFrames",
		label = "player, frames column cast bar saved 6 x 40, matching the player frame's width", profile = Profile("player", "column"),
		show = U.EffectCast("player"), control = "player.castbarCaps", keys = Keys("player"), values = SizeValues(8) }))
	Add(Effect.Inert({ boot = Boot(PLAYER, Matched(200, -485)), resolved = true, module = "UnitFrames",
		label = "player, frames column cast bar saved 200 x 40, matched down to 6 with Extra width", profile = Profile("player", "column"),
		show = U.EffectCast("player"), control = "player.castbarCaps", keys = Keys("player") }))
	Add(Effect.Inert({ boot = Boot(PLAYER, { width = 8.3, height = 40 }), resolved = true, module = "UnitFrames",
		label = "player, frames column cast bar saved 8.3 x 40, snapped to 8", profile = Profile("player", "column"),
		show = U.EffectCast("player"), control = "player.castbarCaps", keys = Keys("player") }))
	Add(Effect.Exact({ boot = Boot(TARGET, { width = 6, height = 40 }), resolved = true, module = "UnitFrames",
		label = "target, frames plate cast bar set to 6 x 40", profile = Profile("target", "plate"),
		show = U.EffectCast("target"), control = "target.castbarCaps", keys = Keys("target"), values = SizeValues(5) }))

	-- The open settings window: the player frame resized in Edit Mode narrows the matched cast bar from 13 to its 6-unit
	-- minimum, which has no room for an icon beside its 7-unit gap, so the window stops drawing the icon rows.
	do
		local env, K = U.PreviewBoot(Saved(PLAYER, Matched(6, -478))(Effect.FreshSaved(Profile("player", "column"))))
		env.RunTimers()
		local Window = env._addons.KstyleUI_Options.Window
		local function Drawn()
			local out = {}
			for _, item in ipairs(Window.State().items) do
				if item.key and item.key:find("^player%.castbarIcon") then out[#out + 1] = item.key end
			end
			table.sort(out)
			return table.concat(out, ", ")
		end
		local want = "player.castbarIcon, player.castbarIconRight, player.castbarIconSize, player.castbarIconX, player.castbarIconY"
		if Drawn() ~= want then problems[#problems + 1] = "the matched 13-unit cast bar: the window draws " .. Drawn() .. ", want " .. want end
		assert(K.Layout.Set("unitframes.player", "width", 300))
		env.RunTimers()
		if Drawn() ~= "" then problems[#problems + 1] = "the player frame resized to 300: the window still draws " .. Drawn() .. " for a 6-unit cast bar" end
		collectgarbage()
	end

end
-- Unit Frames on and off: the same saved layout, loaded with the settings window open on the preview. The rows, the
-- live bar (Effect.Exact above, Unit Frames on) and the preview read one answer: each icon row shows alike on and off,
-- the preview's sample bar is the element Layout draws while Unit Frames runs, and a write through K.Options.Write
-- changes the preview's sample icon exactly where its row shows. The sample cast and the pane's scale may differ from
-- the HUD; these may not. The sample's icon size is read from its finished layout, in the bar's own units, before the
-- pane draws it at about half scale, where one unit can fall inside one of the pane's pixels.
local ICON_ROWS = { "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }
local ROW_VALUES = { castbarIcon = false, castbarIconRight = true, castbarIconX = 10, castbarIconY = 10 }

-- Art(env, cb) -> the width and height the spell art inside cb's icon draws at on screen, its border inset taken off,
-- as the renderer resolves its anchors.
local function Art(env, cb)
	for _, item in ipairs(Scene.Build(env, { roots = { cb.iconFrame }, paths = function() return "synthetic.png" end }).items) do
		if item.object == cb.icon then return item.rect[3], item.rect[4] end
	end
	return 0, 0
end

-- Sample(env, kind) -> the preview's sample bar, its icon (holder place and size, and its art), and the art's area.
local function Sample(env, kind)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == kind and cb.unit == nil and frame:IsVisible() then
			local bar = string.format("%.3f x %.3f", rawget(cb.frame, "_width") or 0, rawget(cb.frame, "_height") or 0)
			if not (cb.iconFrame:IsVisible() and #cb.icon._points > 0) then return bar, "no icon" end
			local point, artW, artH = rawget(cb.iconFrame, "_points")[1] or {}, Art(env, cb)
			return bar, string.format("icon %s %.3f %.3f size %.3f art %.3f x %.3f", tostring(point[1]), point[4] or 0, point[5] or 0,
				rawget(cb.iconFrame, "_width") or 0, artW, artH), math.max(0, artW) * math.max(0, artH)
		end
	end
	return "no sample cast", "no sample cast"
end

-- Pane(env, kind, scale) holds the preview's frame at scale, as the settings pane does when it holds the frame at half
-- scale, and lays the preview out again there.
local function Pane(env, kind, scale)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == kind and cb.unit == nil then
			local holder = cb.frame:GetParent()
			local set = holder.SetScale
			holder.SetScale = function(self) set(self, scale) end
			holder:SetScale(scale)
			env._addons.KstyleUI_Options.Window.Refresh()
			env.RunTimers()
			return
		end
	end
	error("the preview draws no sample cast bar to hold at a scale")
end

local function OnOff(label, kind, key, entry, style, size, more, scale)
	local answers, bars = {}, {}
	for _, enabled in ipairs({ true, false }) do
		local profile = Profile(kind, style)
		profile.UnitFrames.enabled = enabled
		local saved = Saved(key, entry)(Effect.FreshSaved(profile))
		for other, fields in pairs(more or {}) do saved.layouts.Default[other] = fields end
		local env, K = U.PreviewBoot(saved)
		env.RunTimers()
		if scale then Pane(env, kind, scale) end
		local where = label .. ", Unit Frames " .. (enabled and "on" or "off")
		local rows, shown = {}, {}
		for _, item in ipairs(Effect.Rows(K, "UnitFrames")) do rows[item.row.key] = item end
		local icon, area
		bars[enabled], icon, area = Sample(env, kind)
		if icon:find("^icon") and area <= 0 then
			problems[#problems + 1] = label .. ", Unit Frames " .. (enabled and "on" or "off") .. ": the preview draws an icon whose spell art has no area (" .. icon .. ")"
		end
		if enabled then
			local _, _, w, h = K.Layout.Rect(key)
			local drawn = string.format("%.3f x %.3f", w or 0, h or 0)
			if bars[enabled] ~= drawn then problems[#problems + 1] = where .. ": the preview's sample bar is " .. bars[enabled] .. ", but Layout draws the bar " .. drawn end
		end
		for _, name in ipairs(ICON_ROWS) do
			local full = kind .. "." .. name
			local state = Effect.Shown(K, "UnitFrames", rows[full])
			shown[#shown + 1] = name .. " " .. state
			local _, before = Sample(env, kind)
			local original = K.Options.Copy(K.Options.Read("UnitFrames", full))
			local value = name == "castbarIconSize" and size or ROW_VALUES[name]
			K.Options.Write("UnitFrames", full, value)
			env.RunTimers()
			local _, after, afterArea = Sample(env, kind)
			if after:find("^icon") and afterArea <= 0 then
				problems[#problems + 1] = where .. ": writing " .. full .. " draws an icon whose spell art has no area (" .. after .. ")"
			end
			K.Options.Write("UnitFrames", full, original)
			env.RunTimers()
			if (state == "shown") ~= (after ~= before) then
				problems[#problems + 1] = where .. ": " .. full .. " is " .. state .. " but writing " .. tostring(value) .. " "
					.. (after ~= before and "changes" or "leaves") .. " the preview's sample icon (" .. before .. (after ~= before and " to " .. after or "") .. ")"
			end
		end
		answers[enabled] = table.concat(shown, ", ")
		collectgarbage()
	end
	if answers[true] ~= answers[false] then
		problems[#problems + 1] = label .. ": the icon rows show differently with Unit Frames off (" .. answers[false] .. ") than on (" .. answers[true] .. ")"
	end
	if bars[true] ~= bars[false] then
		problems[#problems + 1] = label .. ": the preview's sample bar is " .. bars[false] .. " with Unit Frames off, " .. bars[true] .. " with it on"
	end
end

if PART == "preview" then
	OnOff("player, frames column cast bar saved 6 x 40, matching the player frame's width", "player", PLAYER, Matched(6, 0), "column", 8)
	OnOff("target, frames plate cast bar set to 6 x 40", "target", TARGET, { width = 6, height = 40 }, "plate", 5)
	OnOff("player, frames column cast bar matching the player frame's width while the player frame matches its height", "player", PLAYER, Matched(6, 0), "column", 8,
		{ ["unitframes.player"] = { matchHeight = true, extraHeight = 0, link = { height = PLAYER } } })
	OnOff("player, frames column cast bar set to 9 x 40, in a half-scale pane", "player", PLAYER, { width = 9, height = 40 }, "column", 8, nil, 0.5)
	OnOff("player, frames column cast bar set to 11 x 40, which fits a 3-unit icon on the HUD's grid, in a half-scale pane", "player", PLAYER, { width = 11, height = 40 }, "column", 8, nil, 0.5)
end

Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames cast icon fit (" .. PART .. ") settings effect ok")
