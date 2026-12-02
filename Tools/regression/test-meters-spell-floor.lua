-- test-meters-spell-floor.lua: at small Interface sizes the damage card widens toward the screen's middle by what the text floor added to its rows, so the reference fight's spell names show whole.
local M = dofile("Tools/regression/meters_env.lua")
local Scene = dofile("Tools/render/scene.lua")
local Guard = dofile("Tools/render/guard.lua")

-- Reported under Frames on 1920x1080, 2560x1440 and 3440x1440 screens at 60% and 62.5%: the strict render of the
-- reference scene cut Lightning Bolt, Flame Shock and Earth Shock on the damage card (on 1920x1080 at 60%, Lightning
-- Bolt needs 103.0 units and had 76.4). The text floor holds the names and the figures at 11 pixels on a 1080-line
-- screen while the card shrank with the Interface size. These are the reference fight's spells ({ spellID, name,
-- icon, amount }), as the hud scene's solo shaman casts them.
local REFERENCE = { { 403, "Lightning Bolt", 136048, 412 }, { 8050, "Flame Shock", 135813, 188 }, { 8042, "Earth Shock", 136026, 134 } }
-- Short warrior spells, which fit at every size, and one name too long for the card even at full size.
local SHORT = { { 772, "Rend", 132155, 412 }, { 845, "Cleave", 132338, 188 }, { 5308, "Execute", 135358, 134 } }
local LONG = { { 10444, "Flametongue Attack", 136040, 412 }, { 8050, "Flame Shock", 135813, 188 }, { 8042, "Earth Shock", 136026, 134 } }
local SCREENS = { { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }
local PLAYER = "Player-Korallis"

local function Measure(text, path, size)
	return Scene.TextWidth(Scene.PlainText(text), size, path)
end

local function Fight(env, spells)
	local list, total = {}, 0
	for i, s in ipairs(spells) do
		env._spells[s[1]] = { name = s[2], icon = s[3] }
		list[i] = { spellID = s[1], totalAmount = s[4], amountPerSecond = s[4] / 60, creatureName = "" }
		total = total + s[4]
	end
	env._sources[PLAYER] = { combatSpells = list, maxAmount = list[1].totalAmount, totalAmount = total }
	env._session = {
		combatSources = { {
			name = "Korallis", classFilename = "SHAMAN", totalAmount = total, amountPerSecond = total / 60, sourceGUID = PLAYER,
			sourceDisplayType = 1, isLocalPlayer = true, deathRecapID = 0, deathTimeSeconds = 0,
		} },
		maxAmount = total, totalAmount = total, durationSeconds = 60,
	}
	env.FireEvent("DAMAGE_METER_CURRENT_SESSION_UPDATED")
	env.RunTimers()
end

local function New(screen, size, preset)
	local env, K, ns = M.New({
		width = screen[1], height = screen[2],
		saved = { version = 13, account = { setupSeen = true }, profiles = { Default = {
			Layout = { preset = preset or "DPS" }, Meters = { enabled = true, damage = { shown = true, mode = "window" }, threat = { shown = preset == "Tank", group = false } },
		} } },
		setup = function(e)
			e._size = size
			e._textWidth = Measure
		end,
		game = function(e)
			e._units.player = { name = "Korallis", class = "SHAMAN", guid = PLAYER }
			e._units.target = { name = "Shadowgale Poacher", hostile = true }
			e._threat.player = { true, 3, 100, 100, 1000 }
		end,
	})
	K.Options.Write("HudStyle", "style", "frames")
	M.Enable(env, K)
	Fight(env, REFERENCE)
	return env, K, ns
end

-- Edges(region) -> its left and right edges in its own units, as the game answers them.
local function Edges(region)
	return { left = assert(region:GetLeft()), right = assert(region:GetRight()) }
end

local function Cuts(env, list)
	local names, cut = {}, {}
	for i = 1, list.count do
		names[list.rows[i].name] = true
	end
	for _, finding in ipairs(Guard.Check(Scene.Build(env))) do
		if finding.kind == "ellipsis" and names[finding.object] then
			cut[#cut + 1] = tostring(finding.object:GetText()) .. " (" .. finding.detail .. ")"
		end
	end
	return cut
end

-- What the text floor and pixel snapping added to a row's texts, in the card's units: each shown text's width at
-- its drawn size less its width at the size the settings ask for (asked, read off the same text at 100%).
local function Grown(row, asked)
	local grown = 0
	for part, size in pairs(asked) do
		local text = row[part]
		if text:IsShown() then
			local path, drawn = text:GetFont()
			grown = grown + Measure(text:GetText(), path, drawn) - Measure(text:GetText(), path, size)
		end
	end
	return grown
end

local function Spread(list)
	local panel, holder = Edges(list.panel), Edges(list.holder)
	return holder.left - panel.left, panel.right - holder.right
end

local function Pixel(K, list)
	return K.Scale.Pixel(1) / K.Widgets.ScaleFactor(list.panel)
end

local function Clean(label, env, K)
	assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
end

-- At 100% on a 1080-line screen a unit is one pixel and no text reaches the floor, so the fonts read there are the
-- sizes the settings ask for, in units, on every screen and Interface size.
local asked
do
	local env, K, ns = New({ 1920, 1080 }, 1)
	local list, row = ns.Damage.list, ns.Damage.list.rows[1]
	asked = { name = select(2, row.name:GetFont()), value = select(2, row.value:GetFont()), dot = select(2, row.dot:GetFont()), percent = select(2, row.percent:GetFont()) }
	local left, right = Spread(list)
	assert(left == 0 and right == 0, "1920x1080 at 100%: the card keeps its holder's width, read " .. left .. " and " .. right)
	assert(#Cuts(env, list) == 0, "1920x1080 at 100%: the reference spells fit")
	Clean("1920x1080 at 100%", env, K)
end

local cases = 0
for _, screen in ipairs(SCREENS) do
	for _, size in ipairs({ 0.6, 0.625 }) do
		local label = string.format("Frames %dx%d at %g", screen[1], screen[2], size)
		local env, K, ns = New(screen, size)
		local list = ns.Damage.list
		local pixel = Pixel(K, list)
		assert(list.count == #REFERENCE, label .. ": the card lists the reference spells, read " .. list.count)
		local cut = Cuts(env, list)
		assert(#cut == 0, label .. ": the spell names show whole, cut " .. table.concat(cut, ", "))
		local left, right = Spread(list)
		assert(left > 0, label .. ": the card widens past its holder for names the floor pushed past it")
		assert(math.abs(right) < 1e-6, label .. ": the card keeps its right edge at the holder's, toward the screen's edge")
		local slack = math.huge
		for i = 1, list.count do
			local name = list.rows[i].name
			local room = Edges(name)
			slack = math.min(slack, room.right - room.left - name:GetUnboundedStringWidth())
		end
		assert(slack >= -1e-6 and slack < pixel, string.format("%s: the card widens to the pixel the longest name needs, %.3f spare", label, slack))
		local root = K.Scale.Root()
		assert(Edges(list.panel).left * list.panel:GetEffectiveScale() >= Edges(root).left * root:GetEffectiveScale(), label .. ": the card stays on the screen")
		Clean(label, env, K)

		Fight(env, SHORT)
		left, right = Spread(list)
		assert(left == 0 and right == 0, label .. ": short names keep the holder's width, read " .. left .. " and " .. right)
		Fight(env, REFERENCE)
		assert(#Cuts(env, list) == 0, label .. ": back on the reference spells, the names show whole")

		Fight(env, LONG)
		local long = list.rows[1]
		local grown = Grown(long, asked)
		left = Spread(list)
		assert(left > 0 and left <= grown + pixel + 1e-6,
			string.format("%s: a name too long at any size widens the card by no more than the floor added to its row, %.2f against %.2f", label, left, grown))
		local stillCut = false
		for _, entry in ipairs(Cuts(env, list)) do
			stillCut = stillCut or entry:find("Flametongue Attack", 1, true) ~= nil
		end
		assert(stillCut, label .. ": the card does not chase a name the settings' size would cut too")
		Clean(label .. " with long names", env, K)
		cases = cases + 1
		collectgarbage("collect")
	end
end

-- Tank pairs the threat card a layout gap left of the damage card; it follows the widened card. The threat card shows
-- outside a group here, so the damage card keeps the solo spell list.
for _, screen in ipairs(SCREENS) do
	local label = string.format("Frames Tank %dx%d at 60%%", screen[1], screen[2])
	local env, K, ns = New(screen, 0.6, "Tank")
	assert(ns.Threat.paired, label .. ": the threat card pairs with the damage card")
	local damage, threat = Edges(ns.Damage.list.panel), Edges(ns.Threat.list.panel)
	assert(damage.left < Edges(ns.Damage.holder).left, label .. ": the damage card widens")
	local gap = (damage.left - threat.right) * K.Widgets.ScaleFactor(ns.Threat.holder)
	assert(math.abs(gap - K.Setup.Layouts.GAP) <= K.Scale.Pixel(1) / 2 + 1e-6, string.format("%s: the threat card keeps a layout gap, to the nearest pixel, from the widened damage card, read %.3f", label, gap))
	Clean(label, env, K)
	cases = cases + 1
	collectgarbage("collect")
end

-- The same profile moved from 60% to 100% and back.
do
	local label = "Frames 1920x1080 moved from 60% to 100% and back"
	local env, K, ns = New({ 1920, 1080 }, 0.6)
	local list = ns.Damage.list
	local wide = Spread(list)
	assert(wide > 0, label .. ": at 60% the card widens")
	K.Options.Write("Appearance", "uiScaleAuto", false)
	K.Options.Write("Appearance", "uiScale", 1)
	env.RunTimers()
	Fight(env, REFERENCE)
	local left, right = Spread(list)
	assert(left == 0 and right == 0, label .. ": at 100% the card returns to its holder's width, read " .. left .. " and " .. right)
	K.Options.Write("Appearance", "uiScale", 0.6)
	env.RunTimers()
	Fight(env, REFERENCE)
	assert(math.abs(Spread(list) - wide) < 1e-6, label .. ": back at 60% the card widens as before")
	assert(#Cuts(env, list) == 0, label .. ": back at 60% the names show whole")
	Clean(label, env, K)
	cases = cases + 1
end

print("test-meters-spell-floor: " .. cases .. " cases passed")
