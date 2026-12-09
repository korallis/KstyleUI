-- test-settings-effect-unitframes-cast-icon-agree.lua: with no argument, or "first", the Medallions slab, focus Plate and target Plate cases; with "second" (test-settings-effect-unitframes-cast-icon-agree-more.lua), the Column, pet and spell texture cases. the Spell icon rows, the live cast bar and the settings preview's sample give one answer, in five layouts where each once decided alone: the player's Medallions bar attached to its slab while its Edit Mode element is saved 6 high (the sample follows the attached bar, not the element), the focus Plate at 24 high (no room for its cast bar, so no row and no sample) against 48 (both), the target's Plate cast bar at 20 x 20 (a full-size icon has no travel, so Icon on the right hides) against icon size 8 (it moves 12), the pet frame switched off (no bar, no sample), the pet Plate saved 120 wide but matched to 60, whose portrait leaves a 30 x 40 cast bar taller than wide (Icon on the right hides, live and in the preview, which lays the frame out at its matched width), the target's Frames Column at 24 high, too short to keep its cast slot, against its own height, and the icon's X on a Column (it moves the art) and on the Medallions slab (its fixed icon ignores offsets, so the row hides). Each row shows exactly where writing it changes the live icon, and the preview, with Unit Frames on and off, draws a sample where the HUD draws a bar and changes it exactly where the row shows. A caption bar draws its icon only where the spell texture keeps a unit inside the icon's border: 9 and 10 wide, none; 11 and 20 wide, a texture of at least one unit.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local Scene = dofile("Tools/render/scene.lua")

local problems = {}

local function RowState(K, key)
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do
		if entry.row.key == key then return Effect.Shown(K, "UnitFrames", entry) end
	end
	error("missing row: " .. key)
end

local function Icon(env, kind, preview)
	for _, frame in ipairs(env._frames) do
		local cb = rawget(frame, "cb")
		if cb and cb.kind == kind and (cb.unit == nil) == preview and frame:IsVisible() then
			if not (cb.iconFrame:IsVisible() and #cb.icon._points > 0) then return "no icon" end
			local point = cb.iconFrame._points[1]
			return string.format("icon %.3f wide at %.3f", cb.iconFrame:GetWidth(), point and point[4] or 0)
		end
	end
	return "no cast bar"
end

local function Case(label, kind, hud, own, layout, setting, to, want)
	local key = kind .. "." .. setting
	local hudBar
	for _, boot in ipairs({ { "the HUD", true, U.EffectBoot, false }, { "the preview, Unit Frames on", true, U.PreviewBoot, true },
		{ "the preview, Unit Frames off", false, U.PreviewBoot, true } }) do
		local where, preview = label .. ", " .. boot[1], boot[4]
		local mine = {}
		for field, value in pairs(own) do mine[field] = value end
		local saved = Effect.FreshSaved({ HudStyle = { style = hud }, UnitFrames = { edit = kind, enabled = boot[2], [kind] = mine } })
		saved.layouts.Default = saved.layouts.Default or {}
		for element, fields in pairs(layout) do saved.layouts.Default[element] = fields end
		local env, K = boot[3](saved)
		local function Read()
			env.RunTimers()
			if not preview then U.EffectCast(kind)(env) end
			env.RunTimers()
			return Icon(env, kind, preview)
		end
		local before = Read()
		local row = RowState(K, key)
		K.Options.Write("UnitFrames", key, to)
		local after = Read()
		if row ~= want then problems[#problems + 1] = where .. ": " .. key .. " is " .. row .. ", want " .. want end
		if (row == "shown") ~= (after ~= before) then
			problems[#problems + 1] = where .. ": " .. key .. " is " .. row .. " but writing " .. tostring(to) .. " " .. (after ~= before and "changes" or "leaves") .. " the icon (" .. before .. (after ~= before and " to " .. after or "") .. ")"
		end
		if not preview then
			hudBar = before ~= "no cast bar"
		elseif (before ~= "no cast bar") ~= hudBar then
			problems[#problems + 1] = where .. ": the preview draws " .. (hudBar and "no sample cast bar where the HUD draws one" or "a sample cast bar where the HUD draws none")
		end
		if #env._errors > 0 then problems[#problems + 1] = where .. ": " .. tostring(env._errors[1]) end
		collectgarbage()
	end
end

local PART = ... or "first"
if PART == "first" then
	Case("player, Medallions slab cast bar on the frame, its Edit Mode element saved 6 high", "player", "medallions",
		{ style = "column", castbar = true, castbarIcon = true, castbarHideIdle = true },
		{ ["medallions:unitframes.castbar.player"] = { height = 6 } }, "castbarIcon", false, "shown")
	Case("focus, Frames plate 24 high", "focus", "frames", { style = "plate", enabled = true, castbar = true, castbarIcon = true, castbarHideIdle = true },
		{ ["unitframes.focus"] = { height = 24 } }, "castbarIcon", false, "hidden")
	Case("focus, Frames plate 48 high", "focus", "frames", { style = "plate", enabled = true, castbar = true, castbarIcon = true, castbarHideIdle = true },
		{ ["unitframes.focus"] = { height = 48 } }, "castbarIcon", false, "shown")
	Case("target, Frames plate cast bar 20 x 20, icon at full size", "target", "frames",
		{ style = "plate", castbar = true, castbarIcon = true, castbarIconSize = 0, castbarIconRight = false, castbarHideIdle = true },
		{ ["unitframes.castbar.target"] = { width = 20, height = 20 } }, "castbarIconRight", true, "hidden")
	Case("target, Frames plate cast bar 20 x 20, icon size 8", "target", "frames",
		{ style = "plate", castbar = true, castbarIcon = true, castbarIconSize = 8, castbarIconRight = false, castbarHideIdle = true },
		{ ["unitframes.castbar.target"] = { width = 20, height = 20 } }, "castbarIconRight", true, "shown")
end
if PART == "second" then
	Case("target, Frames column 24 high, too short to keep its cast slot", "target", "frames", { style = "column", castbar = true, castbarIcon = true, castbarHideIdle = true },
		{ ["unitframes.target"] = { height = 24 } }, "castbarIcon", false, "hidden")
	Case("target, Frames column at its own height", "target", "frames", { style = "column", castbar = true, castbarIcon = true, castbarHideIdle = true },
		{}, "castbarIcon", false, "shown")
	Case("target, Frames column at its own height, the icon's X", "target", "frames", { style = "column", castbar = true, castbarIcon = true, castbarHideIdle = true },
		{}, "castbarIconX", 20, "shown")
	Case("player, Medallions slab cast bar on the frame, the icon's X", "player", "medallions", { style = "column", castbar = true, castbarIcon = true, castbarHideIdle = true },
		{}, "castbarIconX", 20, "hidden")
	Case("pet, Frames plate saved 120 x 100, Match width making it 60, portrait on, a 40-unit cast bar", "pet", "frames",
		{ style = "plate", enabled = true, portrait = true, castbar = true, castbarIcon = true, castbarHeight = 40, castbarWidth = 0, castbarIconRight = false, castbarHideIdle = true },
		{ ["unitframes.pet"] = { width = 120, height = 100, matchWidth = true, extraWidth = -431, link = { width = "unitframes.player" } } }, "castbarIconRight", true, "hidden")
	Case("pet, Frames plate with the pet frame off", "pet", "frames", { style = "plate", enabled = false, castbar = true, castbarIcon = true, castbarHideIdle = true },
		{}, "castbarIcon", false, "hidden")

	for _, width in ipairs({ 9, 10, 11, 20 }) do
		local label = "player, Frames Column cast bar " .. width .. " x 40"
		local saved = Effect.FreshSaved({ HudStyle = { style = "frames" }, UnitFrames = { enabled = true, edit = "player",
			player = { style = "column", castbar = true, castbarIcon = true, castbarIconSize = 0 } } })
		saved.layouts.Default = { ["unitframes.castbar.player"] = { width = width, height = 40 } }
		local env, K = U.EffectBoot(saved)
		env.RunTimers()
		U.EffectCast("player")(env)
		env.RunTimers()
		local row = RowState(K, "player.castbarIcon")
		local texture
		for _, frame in ipairs(env._frames) do
			local cb = rawget(frame, "cb")
			if cb and cb.kind == "player" and cb.unit and frame:IsVisible() and cb.iconFrame:IsVisible() then
				local scene = Scene.Build(env, { roots = { cb.iconFrame }, paths = function() return "synthetic.png" end })
				for _, item in ipairs(scene.items) do
					if item.object == cb.icon then texture = math.min(item.rect[3], item.rect[4]) end
				end
				texture = texture or 0
			end
		end
		local drawn = texture ~= nil
		if (row == "shown") ~= drawn then
			problems[#problems + 1] = label .. ": Spell icon is " .. row .. " while the bar " .. (drawn and "draws" or "draws no") .. " icon"
		end
		if drawn and texture < 1 then
			problems[#problems + 1] = label .. ": the spell texture inside the icon's border is " .. string.format("%.2f", texture) .. " units, want at least 1"
		end
		if drawn ~= (width >= 11) then
			problems[#problems + 1] = label .. ": " .. (drawn and "an icon draws" or "no icon draws") .. ", want " .. (width >= 11 and "one, its texture a unit or more" or "none, as no icon keeps a unit of texture beside its 7-unit gap")
		end
		collectgarbage()
	end

end
Effect.Assert({}, problems)
print("unit frames cast icon agree (" .. PART .. ") settings effect ok")
