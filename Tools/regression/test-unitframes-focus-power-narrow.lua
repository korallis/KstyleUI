-- test-unitframes-focus-power-narrow.lua: the focus's mana number at its narrowest, split from test-unitframes-focus-power.lua to keep each file under the runner's CPU budget. A compact focus narrowed from 200 to 120 units by resizing alone draws the number whole and keeps the name; with the percent sign off the number needs only "100"'s room and the name keeps the rest; and a text the frame sizes to its box is hidden when its box has no width, because the client draws a text with no width whole.
local U = dofile("Tools/regression/unitframes_env.lua")
local D = dofile("Tools/regression/databars_env.lua")
local W = U.W

local MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 2900, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }

local function Copy(fields)
	local out = {}
	for key, value in pairs(fields) do out[key] = value end
	return out
end

local function NoErrors(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Focus(env, fields)
	U.SetUnit(env, "focus", fields and Copy(fields))
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
end

-- A form's frame with the focus Power bar turned on, and nothing else changed.
local function Build(f)
	local env, K, ns = U.New({ frames = f.frames })
	U.Lockdown(env, ns)
	for key, value in pairs(f.writes or {}) do K.Options.Write("UnitFrames", key, value) end
	if f.height then K.Layout.Set("unitframes.focus", "height", f.height) end
	K.Options.Write("UnitFrames", "focus.power", true)
	env.RunTimers()
	return env, K, ns, ns.Frames.Get("focus").views[1]
end

-- A4: the mana number and the health detail that may share its row are not cut off, each measured with the kit
-- font's glyph advances against the width its placement gave it.
local function Uncut(env, view, what)
	for _, key in ipairs({ "powerText", "healthSub" }) do
		local text = view[key]
		if text:IsVisible() then
			local shown, path, size = U.Shown(env, text), text:GetFont()
			local need, room = D.TextWidth(shown, path, size), W.LastCall(text, "SetSize")[1]
			assert(need <= room, what .. ": the " .. key .. " \"" .. shown .. "\" needs " .. need .. " units and has " .. room)
		end
	end
end

-- A4 at a compact focus's narrowest, 120 to 200 units wide and 24 to 35 tall: the number is always drawn whole and
-- the name is never hidden. The number drops its percent sign first; only then does the health text give up the width
-- it has with the number off; the name keeps room for its first letter and an ellipsis throughout, also when it is
-- set under the text floor and draws at the floor. Narrowed by resizing alone. Taking its full column, the number once
-- left a 120- to 140-unit compact focus no name; leaving the number out instead cost a 120- to 155-unit focus its mana.
local function NameStays(f)
	local env, K, _, view = Build(f)
	Focus(env, MAGE)
	local healthOff, checked, bare, yielded = {}, 0, 0, 0
	local function Each(widths, visit)
		for _, width in ipairs(widths) do
			K.Layout.Set("unitframes.focus", "width", width)
			for height = 24, 35 do
				K.Layout.Set("unitframes.focus", "height", height)
				env.RunTimers()
				visit(f.name .. ", compact, " .. width .. " by " .. height .. " units", width .. " by " .. height)
			end
		end
	end
	local widths, narrowing = {}, {}
	for width = 120, 200, 5 do widths[#widths + 1] = width; table.insert(narrowing, 1, width) end
	K.Options.Write("UnitFrames", "focus.powerText", "none")
	Each(widths, function(what, key)
		assert(view.geometry.compact and view.name:IsVisible(), what .. ": the name shows with the number off")
		healthOff[key] = view.geometry.healthText and view.geometry.healthText.w or 0
	end)
	K.Options.Write("UnitFrames", "focus.powerText", "auto")
	Each(narrowing, function(what, key)
		checked = checked + 1
		local path, size = view.name:GetFont()
		local need = D.TextWidth(MAGE.name:sub(1, 1) .. "...", path, size)
		local room = view.name:IsVisible() and W.LastCall(view.name, "SetSize")[1] or 0
		assert(room + 1e-6 >= need, what .. ": with the number on the name has " .. room .. " units; its first letter and an ellipsis need " .. need)
		local shown = view.powerText:IsVisible() and U.Shown(env, view.powerText) or "nothing"
		assert(shown == "66%" or shown == "66", what .. ": the number reads 66% or 66, got " .. shown)
		Uncut(env, view, what)
		if shown == "66" then bare = bare + 1 end
		local healthOn = view.geometry.healthText and view.geometry.healthText.w or 0
		if healthOn + 1e-6 < healthOff[key] then
			assert(shown == "66", what .. ": the health text gives up width (" .. healthOff[key] .. " to " .. healthOn .. ") only after the number drops its percent sign")
			yielded = yielded + 1
		end
	end)
	NoErrors(env, K, f.name .. " compact plate, number on at its narrowest")
	return checked, bare, yielded
end
for _, f in ipairs({ { name = "Medallions plate", writes = { ["focus.style"] = "plate" } }, { name = "Frames plate", frames = true, writes = { ["focus.style"] = "plate" } },
	{ name = "Frames plate with a 6-unit name", frames = true, writes = { ["focus.style"] = "plate", ["focus.fonts.name.size"] = 6 } } }) do
	local checked, bare, yielded = NameStays(f)
	assert(checked == 17 * 12 and bare > 0 and yielded > 0, f.name .. ": the narrow sweep met " .. checked .. " compact plates, " .. bare
		.. " with the number without its sign and " .. yielded .. " where the health text gave up width")
end

-- With the percent sign turned off, the compact number needs only the room "100" takes, and the name keeps the rest.
do
	local env, K, _, view = Build({ frames = true, height = 30, writes = { ["focus.style"] = "plate" } })
	Focus(env, MAGE)
	local signed = W.LastCall(view.name, "SetSize")[1]
	assert(view.geometry.compact and U.Shown(env, view.powerText) == "66%", "the compact focus reads 66% at its default width")
	K.Options.Write("UnitFrames", "focus.powerPercentSign", false)
	env.RunTimers()
	local bare = W.LastCall(view.name, "SetSize")[1]
	assert(U.Shown(env, view.powerText) == "66" and bare > signed, "with the sign off the number reads 66 and the name grows from "
		.. signed .. " units, got " .. bare .. " reading " .. U.Shown(env, view.powerText))
	NoErrors(env, K, "compact focus, percent sign off")
end

print("ok unitframes focus power narrow: a compact focus from 200 to 120 units wide draws the number whole and keeps its name, and with the sign off the name keeps the room")
