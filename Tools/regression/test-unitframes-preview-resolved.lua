-- test-unitframes-preview-resolved.lua: the settings preview lays every unit's frame out at the size the HUD draws it, Layout's resolved size with Match width and the pixel snap applied, and only then fits the pane to it: player, target, target of target, focus, focus target, pet and each boss slot, saved 64.5 high (boss 300.5) and matched to the player frame's width with Extra width, with Unit Frames on and off. The class resource box in the preview takes the resource element's resolved size too.
local U = dofile("Tools/regression/unitframes_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local problems = {}
local KINDS = { "player", "target", "targettarget", "focus", "focustarget", "pet", "boss" }
local WIDTH = 150

local function Preview(env)
	for _, frame in ipairs(env._frames) do
		if type(rawget(frame, "holders")) == "table" then return frame end
	end
end

local function Size(region)
	local w, h = region:GetSize()
	return string.format("%.3f x %.3f", w, h)
end

local function Boot(kind, enabled)
	local mine = { enabled = true }
	if kind == "player" then mine.style = "column" end
	local saved = Effect.FreshSaved({ HudStyle = { style = "frames" }, UnitFrames = { enabled = enabled, edit = kind, [kind] = mine,
		resource = { manaText = "percent" } } })
	saved.layouts.Default = {
		["unitframes." .. kind] = { width = 200, height = kind == "boss" and 300.5 or 64.5, matchWidth = kind ~= "player" or nil, extraWidth = WIDTH - 491,
			link = kind ~= "player" and { width = "unitframes.player" } or nil },
		["unitframes.resource"] = { width = 150.5, height = 20 },
	}
	local env, K = U.PreviewBoot(saved)
	env.RunTimers()
	return env, K
end

for _, kind in ipairs(KINDS) do
	local answers = {}
	for _, enabled in ipairs({ true, false }) do
		local env, K = Boot(kind, enabled)
		local preview = Preview(env)
		local holder = preview and preview.holders[kind]
		answers[enabled] = holder and Size(holder) or "no preview frame"
		if enabled then
			local _, _, w, h = K.Layout.Rect("unitframes." .. kind)
			if kind == "boss" then
				local s = env._addons.KstyleUI_UnitFrames.Settings.Snapshot("boss")
				h = env._addons.KstyleUI_UnitFrames.Geometry.Slots(env._addons.KstyleUI_UnitFrames.Geometry.BOSS_COUNT, s.gap, w, h)[1].h
			end
			local drawn = string.format("%.3f x %.3f", w, h)
			if answers[enabled] ~= drawn then
				problems[#problems + 1] = kind .. ", Unit Frames on: the preview lays the frame out at " .. answers[enabled] .. ", the HUD draws it at " .. drawn
			end
			if kind == "player" then
				local _, _, rw, rh = K.Layout.Rect("unitframes.resource")
				local box = preview and rawget(preview, "resource")
				local got = box and Size(box) or "no resource box"
				answers.resource = got
				if got ~= string.format("%.3f x %.3f", rw, rh) then
					problems[#problems + 1] = "the class resource, Unit Frames on: the preview's box is " .. got .. ", the HUD draws the element at " .. string.format("%.3f x %.3f", rw, rh)
				end
			end
		elseif kind == "player" then
			local box = preview and rawget(preview, "resource")
			local got = box and Size(box) or "no resource box"
			if got ~= answers.resource then problems[#problems + 1] = "the class resource, Unit Frames off: the preview's box is " .. got .. ", with it on " .. tostring(answers.resource) end
		end
		if #env._errors > 0 then problems[#problems + 1] = kind .. ": " .. tostring(env._errors[1]) end
		collectgarbage()
	end
	if answers[true] ~= answers[false] then
		problems[#problems + 1] = kind .. ": the preview lays the frame out at " .. answers[false] .. " with Unit Frames off, " .. answers[true] .. " with it on"
	end
end

if #problems > 0 then error(#problems .. " problems:\n  " .. table.concat(problems, "\n  "), 0) end
print("unit frames preview resolved ok")
