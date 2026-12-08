-- test-settings-effect-unitframes-cast-icon-fit.lua: the Spell icon rows follow the cast bar Layout actually draws and the room its layout path leaves the icon. The player's Frames Column bar saved 6 x 40 but matching the player frame's width draws wide, so every icon row shows and acts; saved 200 and matched down to 6 with Extra width, or saved 8.3 and snapped to 8, it draws no icon, so every icon row hides and none changes the screen; resizing the player frame in Edit Mode refreshes the rows the open settings window draws. The target's Frames Plate bar set to 6 x 40 is taller than wide, so its icon sits centred across it: Icon on the right hides and changes nothing, while Spell icon size still draws a smaller icon (5 units under the bar's 6).
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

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

-- The open settings window: the player frame resized in Edit Mode narrows the matched cast bar from 11 to its 6-unit
-- minimum, which has no room for an icon beside its 7-unit gap, so the window stops drawing the icon rows.
do
	local env, K = U.PreviewBoot(Saved(PLAYER, Matched(6, -480))(Effect.FreshSaved(Profile("player", "column"))))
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
	if Drawn() ~= want then problems[#problems + 1] = "the matched 11-unit cast bar: the window draws " .. Drawn() .. ", want " .. want end
	assert(K.Layout.Set("unitframes.player", "width", 300))
	env.RunTimers()
	if Drawn() ~= "" then problems[#problems + 1] = "the player frame resized to 300: the window still draws " .. Drawn() .. " for a 6-unit cast bar" end
	collectgarbage()
end

Effect.Print(results)
Effect.Assert(results, problems)
print("unit frames cast icon fit settings effect ok")
