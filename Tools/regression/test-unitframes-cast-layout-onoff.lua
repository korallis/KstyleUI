-- test-unitframes-cast-layout-onoff.lua: for saved layouts that size a cast bar element by another element (Match width or height, attachment, chains, a matched element switched off or never shown, cross-axis pairs, a match on the other axis to an element Unit Frames cannot describe), the size CastBars.ElementSize answers with Unit Frames off equals the size Layout draws the bar at with Unit Frames on, under both HUD styles. Only a bar matching the class resource, which Unit Frames cannot describe while it is off, reports its size as unknown, and logs it; its icon rows then show greyed, with a note that says why. Asking leaves the saved data, the Layout registry and its revision unchanged.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local PLAYER, TARGET = "unitframes.castbar.player", "unitframes.castbar.target"
local problems = {}

local function Boot(profile, layouts, enabled)
	local saved = Effect.FreshSaved(profile(enabled))
	saved.layouts.Default = CoreEnv.DeepCopy(layouts)
	local env, K = U.EffectBoot(saved)
	env.RunTimers()
	return env, K, env._addons.KstyleUI_UnitFrames
end

local function Logged(env, text)
	for _, entry in ipairs(env.KstyleUIDB.devlog or {}) do
		if tostring(entry.message or entry):find(text, 1, true) then return true end
	end
	return false
end

local function Case(label, profile, layouts, kind, unknown)
	kind = kind or "player"
	local env, _, ns = Boot(profile, layouts, true)
	local onW, onH = ns.CastBars.ElementSize(kind)
	local holder = ns.CastBars.Holder(kind)
	local drawnW, drawnH = holder:GetWidth(), holder:GetHeight()
	local errors = #env._errors
	collectgarbage()
	local env2, _, ns2 = Boot(profile, layouts, false)
	local offW, offH = ns2.CastBars.ElementSize(kind)
	local line = string.format("%s: drawn %s x %s, on %s x %s, off %s x %s", label, tostring(drawnW), tostring(drawnH), tostring(onW), tostring(onH), tostring(offW), tostring(offH))
	if errors + #env2._errors > 0 then problems[#problems + 1] = line .. ": " .. tostring(env._errors[1] or env2._errors[1]) end
	if onW ~= drawnW or onH ~= drawnH then problems[#problems + 1] = line .. ": with Unit Frames on the answer is not the drawn bar" end
	if unknown then
		if offW ~= nil or not Logged(env2, unknown) then problems[#problems + 1] = line .. ": with Unit Frames off the size should be unknown and the log should name " .. unknown end
	elseif offW ~= onW or offH ~= onH then
		problems[#problems + 1] = line .. ": with Unit Frames off the answer differs"
	end
	collectgarbage()
end

local function Frames(more, edit)
	return function(enabled)
		local p = { HudStyle = { style = "frames" }, UnitFrames = { enabled = enabled, edit = edit or "player", player = { castbar = true, style = "column", castbarIcon = true } } }
		for k, v in pairs(more or {}) do p.UnitFrames[k] = v end
		return p
	end
end
local function Medallions(more)
	return function(enabled)
		local p = { HudStyle = { style = "medallions" }, UnitFrames = { enabled = enabled, edit = "player", player = { castbar = true, castbarIcon = true, castbarOnFrame = false } } }
		for k, v in pairs(more or {}) do p.UnitFrames[k] = v end
		return p
	end
end
local function Bar(fields)
	local out = { width = 6, height = 40, matchWidth = true }
	for k, v in pairs(fields) do out[k] = v end
	return out
end
local function TargetBar(more)
	return Frames(more or {}, "target")
end
local target = { target = { castbar = true, style = "plate", castbarIcon = true } }

Case("match the player frame", Frames(), { [PLAYER] = Bar({ link = { width = "unitframes.player" } }) })
Case("match the target frame", Frames(), { [PLAYER] = Bar({ link = { width = "unitframes.target" } }) })
Case("match the target frame, switched off", Frames({ target = { enabled = false } }), { [PLAYER] = Bar({ link = { width = "unitframes.target" } }) })
Case("match the player frame, which matches the target frame", Frames(), { [PLAYER] = Bar({ link = { width = "unitframes.player" } }),
	["unitframes.player"] = { matchWidth = true, link = { width = "unitframes.target" }, extraWidth = 13 } })
Case("match the target's cast bar", Frames(), { [PLAYER] = Bar({ link = { width = TARGET } }) })
Case("attached to the player frame", Frames(), { [PLAYER] = Bar({ attachTo = "unitframes.player" }) })
Case("match the player frame, never shown", Frames(), { [PLAYER] = Bar({ link = { width = "unitframes.player" } }), ["unitframes.player"] = { shown = "never" } })
Case("match the player frame's height", Frames(), { [PLAYER] = { width = 200, height = 6, matchHeight = true, link = { height = "unitframes.player" } } })
Case("match the boss frames", Frames({ boss = { enabled = true } }), { [PLAYER] = Bar({ link = { width = "unitframes.boss" } }) })
Case("match the focus frame", Frames({ focus = { enabled = true } }), { [PLAYER] = Bar({ link = { width = "unitframes.focus" } }) })
Case("Medallions, match the player frame", Medallions(), { [PLAYER] = Bar({ link = { width = "unitframes.player" } }) })
Case("Medallions, match the player frame, sized in the styled entry", Medallions(), { ["medallions:" .. PLAYER] = { width = 6, height = 40 }, [PLAYER] = { matchWidth = true, link = { width = "unitframes.player" } } })
Case("Medallions, match the pet frame", Medallions({ pet = { enabled = true } }), { [PLAYER] = Bar({ link = { width = "unitframes.pet" } }) })
Case("cross-axis: match the player frame's width while it matches the bar's height", Frames(), { [PLAYER] = Bar({ link = { width = "unitframes.player" } }),
	["unitframes.player"] = { matchHeight = true, extraHeight = 0, link = { height = PLAYER } } })
Case("match the player frame's width while it matches the class resource's height", Frames(), { [PLAYER] = Bar({ width = 300, extraWidth = -485, link = { width = "unitframes.player" } }),
	["unitframes.player"] = { matchHeight = true, link = { height = "unitframes.resource" } } })
Case("match the class resource", Frames(), { [PLAYER] = Bar({ link = { width = "unitframes.resource" } }) }, nil, "unitframes.resource")
Case("target, match the player's cast bar, which matches the player frame", TargetBar(target), { [TARGET] = Bar({ link = { width = PLAYER } }),
	[PLAYER] = { matchWidth = true, link = { width = "unitframes.player" }, extraWidth = -91 } }, "target")
Case("target, match the player's cast bar, switched off", TargetBar({ target = target.target, player = { castbar = false, style = "column" } }), { [TARGET] = Bar({ link = { width = PLAYER } }) }, "target")
Case("target, attached to the player's cast bar", TargetBar(target), { [TARGET] = Bar({ attachTo = PLAYER }) }, "target")
Case("target, match the target frame's height", TargetBar(target), { [TARGET] = { width = 200, height = 6, matchHeight = true, extraHeight = 3, link = { height = "unitframes.target" } } }, "target")

-- With Unit Frames off, the bar matching the class resource has no known size: its icon rows show greyed, with a note
-- that says why, rather than offering controls on a guess or hiding them as if it had no slot. With Unit Frames on the
-- resource is not placed for this class, so the bar draws at its own 6 x 40 and the rows hide, as for a bar with no room.
local REASON = "This cast bar matches the size of an element that is switched off, so its spell icon settings are greyed out until that element is on."
local ICON_ROWS = { "castbarIcon", "castbarIconSize", "castbarIconRight", "castbarIconX", "castbarIconY" }
for _, enabled in ipairs({ false, true }) do
	local profile = Frames()(enabled)
	profile.UnitFrames.player.castbarIconSize = 8
	local _, K = Boot(function() return profile end, { [PLAYER] = Bar({ link = { width = "unitframes.resource" } }) }, enabled)
	local rows, states, note = {}, {}, nil
	for _, entry in ipairs(Effect.Rows(K, "UnitFrames")) do rows[entry.row.key] = entry end
	for _, name in ipairs(ICON_ROWS) do states[#states + 1] = name .. " " .. Effect.Shown(K, "UnitFrames", rows["player." .. name]) end
	local function walk(list)
		for _, row in ipairs(list or {}) do
			if row.type == "note" and row.label == K.L[REASON] and row.scope and row.scope.value == "player" then note = row end
		end
	end
	walk(K.Options.Get("UnitFrames"))
	local want = enabled and "hidden" or "disabled"
	local got, expected = table.concat(states, ", "), {}
	for _, name in ipairs(ICON_ROWS) do expected[#expected + 1] = name .. " " .. want end
	local label = "the bar matching the class resource, Unit Frames " .. (enabled and "on" or "off")
	if got ~= table.concat(expected, ", ") then problems[#problems + 1] = label .. ": the icon rows are " .. got .. ", want each " .. want end
	local noted = note ~= nil and (note.showWhen == nil or note.showWhen(K.Store.Module("UnitFrames")) == true)
	if noted ~= not enabled then problems[#problems + 1] = label .. ": the note saying why " .. (noted and "shows" or "does not show") end
	collectgarbage()
end

local function Dump(value, out, path)
	if type(value) ~= "table" then out[#out + 1] = path .. "=" .. tostring(value) return out end
	local keys = {}
	for k in pairs(value) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for _, k in ipairs(keys) do Dump(value[k], out, path .. "." .. tostring(k)) end
	return out
end

for _, hud in ipairs({ "frames", "medallions" }) do
	local saved = Effect.FreshSaved({ HudStyle = { style = hud }, UnitFrames = { enabled = false, edit = "player", player = { castbar = true, castbarIcon = true, castbarOnFrame = false } } })
	saved.layouts.Default = {
		[PLAYER] = { width = 9000, height = 40, matchWidth = true, link = { width = "unitframes.player" } },
		[TARGET] = { matchWidth = true, link = { width = PLAYER } },
		["unitframes.player"] = { matchWidth = true, link = { width = "unitframes.target" }, strata = "NOPE" },
	}
	local env, K = U.EffectBoot(saved)
	env.RunTimers()
	local ns = env._addons.KstyleUI_UnitFrames
	local before = table.concat(Dump(CoreEnv.DeepCopy(env.KstyleUIDB.layouts), {}, "layouts"), "\n") .. table.concat(Dump(CoreEnv.DeepCopy(env.KstyleUIDB.profiles), {}, "profiles"), "\n")
	local count, revision = #K.Layout.Elements(), K.Layout.Revision()
	for _ = 1, 3 do
		ns.CastBars.ElementSize("player")
		ns.CastBars.ElementSize("target")
		ns.CastBars.IconRows("player")
		ns.CastBars.IconRows("target")
	end
	env.RunTimers()
	local after = table.concat(Dump(env.KstyleUIDB.layouts, {}, "layouts"), "\n") .. table.concat(Dump(env.KstyleUIDB.profiles, {}, "profiles"), "\n")
	if before ~= after or count ~= #K.Layout.Elements() or revision ~= K.Layout.Revision() or K.Layout.Get("unitframes.player") ~= nil or #env._errors > 0 then
		problems[#problems + 1] = hud .. ", Unit Frames off: asking the cast bar's size and icon room changed the saved data, the Layout registry or its revision, or raised " .. tostring(env._errors[1])
	end
	collectgarbage()
end

if #problems > 0 then error(#problems .. " problems:\n  " .. table.concat(problems, "\n  "), 0) end
print("unit frames cast layout on/off ok")
