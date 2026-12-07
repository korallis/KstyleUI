-- test-settings-effect-cooldowns-restyle.lua: on Blizzard's restyled Cooldown Manager viewers every Cooldowns row either acts on the restyled items or, where Blizzard's own layout owns what it sets, hides while its group restyles and shows while the group is mirrored; Fill opacity greys on Blizzard's thin lines whatever orientation is saved, as they never stand upright.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Cooldowns"
local GROUPS = { "essential", "utility", "buffs", "bars" }

-- WIRED: rows the restyle applies to Blizzard's own items, so each must change what a restyled viewer draws.
local ICON_WIRED = { "gcd", "desaturate", "usable", "readyGlow", "procGlow" }
local WIRED = {
	essential = ICON_WIRED,
	utility = ICON_WIRED,
	bars = { "icon", "name", "timer", "reverse" },
}

-- HIDDEN: rows whose effect Blizzard's layout or Edit Mode owns on a restyled viewer (the module README gives each
-- row's proof). The tracked buffs' icon size, icons per row and rows (CHIP_ROWS) show on every path: they cap
-- Blizzard's restyled row and size its +N chip. The cooldown rows Setup's Edit Mode writer reads to place Blizzard's
-- rows (PLACED_ROWS) show on every path too; test-settings-effect-cooldowns-editmode.lua judges what they move.
local HIDDEN = {
	essential = { "columns", "rows", "growth", "wrap" },
	utility = { "rows", "growth", "wrap" },
	buffs = { "spacing", "growth", "wrap", "inactive" },
	bars = { "width", "spacing", "count", "growth", "orientation", "inactive" },
}
local CHIP_ROWS = { "buffs.size", "buffs.columns", "buffs.rows" }
local PLACED_ROWS = { "essential.size", "essential.spacing", "utility.size", "utility.spacing", "utility.columns" }

-- The groups each Display choice restyles. The env's auras can turn secret, as on Forever, so Automatic restyles the
-- tracked buff icons and bars and mirrors the cooldowns.
local RESTYLED = {
	reskin = { essential = true, utility = true, buffs = true, bars = true },
	auto = { buffs = true, bars = true },
	mirror = {},
}

-- The bar forms: plain bars at the default height, and thin-line bars tall enough to draw as lines, saved upright:
-- KstyleUI's bars stand upright and keep their fill, while Blizzard's restyled bars stay across and draw the line at
-- full strength. A bar's control is its width on KstyleUI bars and its name size on Blizzard's, which keeps its own
-- width.
local FORMS = {
	{ label = "plain bars", bars = {} },
	{ label = "upright thin-line bars", bars = { line = true, height = 30, orientation = "VERTICAL" } },
}
local BAR_CONTROL = { reskin = "bars.nameSize", auto = "bars.nameSize", mirror = "bars.width" }

-- Blizzard at 9dc84f0: ActionButtonSpellAlertManager gives a button its SpellActivationAlert and shows or hides it
-- (Blizzard_ActionBar/Shared/ActionButtonSpellAlerts.lua:12-21, 69-90); CooldownViewerConstants holds the colours
-- RefreshIconColor dims an icon with (Blizzard_CooldownViewer/CooldownViewer.lua:14-18).
local function Alerts(env)
	env.ActionButtonSpellAlertManager = {
		ShowAlert = function(_, button)
			local alert = button.SpellActivationAlert or env.CreateFrame("Frame", nil, button)
			button.SpellActivationAlert = alert
			alert:SetAlpha(1)
			alert:Show()
		end,
		HideAlert = function(_, button)
			if button.SpellActivationAlert then button.SpellActivationAlert:Hide() end
		end,
	}
	local function Colour(r, g, b) return { r = r, g = g, b = b, a = 1 } end
	env.CooldownViewerConstants = {
		ITEM_USABLE_COLOR = Colour(1, 1, 1), ITEM_NOT_ENOUGH_MANA_COLOR = Colour(0.5, 0.5, 1), ITEM_NOT_USABLE_COLOR = Colour(0.4, 0.4, 0.4),
		ITEM_NOT_IN_RANGE_COLOR = Colour(0.64, 0.15, 0.15),
	}
end

-- A cooldown item's refreshes as Blizzard writes them (CooldownViewer.lua): RefreshSpellCooldownInfo draws the sweep
-- its cached values describe (:1137), with isOnGCD, cooldownShowSwipe and cooldownUseAuraDisplayTime cached from the
-- spell, its charges or its aura (:902-1062); RefreshOverlayGlow shows or hides the spell alert (:1235). IsDesaturated
-- answers what SetDesaturated stored (SimpleTextureBaseAPIDocumentation.lua:332), which the stub leaves out.
local function Refreshes(env, item)
	item.RefreshSpellCooldownInfo = function(self) self.Cooldown:SetDrawSwipe(self.cooldownShowSwipe) end
	item.RefreshOverlayGlow = function(self, show)
		if show then env.ActionButtonSpellAlertManager:ShowAlert(self) else env.ActionButtonSpellAlertManager:HideAlert(self) end
	end
	item.Icon.IsDesaturated = function(icon)
		local stored = icon._state.Desaturated
		return stored ~= nil and stored[1] == true
	end
	item.Cooldown:SetAlpha(1)
end

-- Game(env) is the Cooldown Manager at login with the tracked buff 3001 and bar 4001 on the player. Each cooldown row
-- holds three spells as Blizzard has drawn them: the first on its real cooldown (isOnActualCooldown, :993) and so
-- greyed (RefreshIconDesaturation, :1195, which every refresh runs, :1259), the second unusable (RefreshIconColor,
-- :1204), sweeping the global cooldown and highlighted, and the third ready. Each bar has the template's anchors
-- (CooldownViewer.xml:252-256) and the bar content set when Blizzard acquired it. Blizzard's bar icons and texts
-- start at full alpha and its bars fill forward, as the template gives them; the stub would otherwise tell a value
-- never set from the same value set back.
local function Game(env)
	env.SetCallLog(false)
	C.Game(env)
	Alerts(env)
	env._cdm.auras[3001], env._cdm.auras[4001] = { auraInstanceID = 71 }, { auraInstanceID = 81 }
	for _, name in ipairs({ "EssentialCooldownViewer", "UtilityCooldownViewer" }) do
		local viewer = env._viewers[name]
		C.Item(env, viewer, 3)
		local first, second, third = viewer._items[1], viewer._items[2], viewer._items[3]
		for _, item in ipairs({ first, second, third }) do
			Refreshes(env, item)
			item.Icon:SetDesaturated(item == first)
			item.Icon:SetVertexColor(1, 1, 1, 1)
			item.isOnGCD, item.isOnActualCooldown, item.cooldownShowSwipe, item.cooldownUseAuraDisplayTime = item == second, item == first, true, false
			item:RefreshSpellCooldownInfo()
		end
		second.Icon:SetVertexColor(0.4, 0.4, 0.4, 1)
		second:RefreshOverlayGlow(true)
	end
	for _, item in ipairs(env._viewers.BuffBarCooldownViewer._items) do
		item.Bar:SetPoint("RIGHT", item, "RIGHT", 0, 0)
		item:SetBarContent(C.BAR_CONTENT.IconAndName)
		item.Icon:SetAlpha(1)
		item.Bar.Name:SetAlpha(1)
		item.Bar.Duration:SetAlpha(1)
		item.Bar:SetReverseFill(false)
	end
end

-- Boot(saved) also starts Motion's pooled tween driver (Core/Motion.lua:248), a parentless frame that draws nothing
-- and lives from a session's first fade on: the live game starts it with its first glow, and a reload that never fades
-- would otherwise differ from it by that empty frame alone.
local function Boot(saved)
	local env, K = C.New({ saved = saved, setup = Game })
	if not K.Modules.IsRunning(MODULE) then C.Enable(env, K) end
	local faded = env.CreateFrame("Frame")
	K.Motion.Tween(faded, "SetAlpha", 0, 1, 0.1)
	for _ = 1, 10 do C.W.Tick(env, 0.016) end
	faded:Hide()
	env.RunTimers()
	return env, K
end

-- Tick(env) steps two seconds of 16 ms frames, so the clean screen's rest fade ends where a live write puts it at once.
local function Tick(env)
	for _ = 1, 125 do C.W.Tick(env, 0.016) end
	C.W.FinishGroups(env)
	env.RunTimers()
end

-- Quieter cooldowns quiets the cooldown icons, so it follows the cooldown groups as the cooldown rules do.
local function Rows(list)
	local rows = {}
	for _, group in ipairs(GROUPS) do
		for _, key in ipairs(list[group] or {}) do rows[#rows + 1] = { key = group .. "." .. key, group = group } end
	end
	return rows
end
local HIDDEN_ROWS, WIRED_ROWS = Rows(HIDDEN), Rows(WIRED)
WIRED_ROWS[#WIRED_ROWS + 1] = { key = "quietCooldown", group = "essential" }
local judged = { ["bars.fillOpacity"] = "bars" }
for _, row in ipairs(HIDDEN_ROWS) do judged[row.key] = row.group end
for _, row in ipairs(WIRED_ROWS) do judged[row.key] = row.group end

-- Match(path) judges every listed row whose group the path restyles, so a hidden row that shows there is named dead
-- as well as shown, and a wired row must act.
local function Match(path)
	return function(key)
		local group = judged[key]
		return key == "bars.fillOpacity" or (group ~= nil and RESTYLED[path][group] == true)
	end
end

local function States(K)
	local states = {}
	for _, entry in ipairs(Effect.Rows(K, MODULE)) do states[entry.row.key] = Effect.Shown(K, MODULE, entry) end
	return states
end

local function Verdict(result, key)
	local verdict = result.keys[key]
	return verdict and (verdict.shown ~= "shown" and verdict.shown or verdict.acts and "acts" or "dead") or "missing"
end

local results, problems = {}, {}
local function Expect(label, key, got, want)
	if got ~= want then problems[#problems + 1] = label .. ": " .. key .. " is " .. tostring(got) .. ", not " .. want end
end

for _, path in ipairs({ "reskin", "auto", "mirror" }) do
	for _, style in ipairs({ "medallions", "frames" }) do
		for _, form in ipairs(FORMS) do
			local result = Effect.Judge({
				module = MODULE, label = form.label .. " on the " .. path .. " path under " .. style, boot = Boot, show = Tick,
				profile = { HudStyle = { style = style }, Cooldowns = { enabled = true, path = path, bars = form.bars } },
				control = BAR_CONTROL[path], match = Match(path),
			})
			results[#results + 1] = result
			local states = States(result.K)
			for _, row in ipairs(HIDDEN_ROWS) do
				Expect(result.label, row.key, states[row.key], RESTYLED[path][row.group] and "hidden" or "shown")
			end
			for _, row in ipairs(WIRED_ROWS) do
				Expect(result.label, row.key, RESTYLED[path][row.group] and Verdict(result, row.key) or states[row.key], RESTYLED[path][row.group] and "acts" or "shown")
			end
			for _, key in ipairs(CHIP_ROWS) do Expect(result.label, key, states[key], "shown") end
			for _, key in ipairs(PLACED_ROWS) do Expect(result.label, key, states[key], "shown") end
			local lines = form.bars.line == true
			Expect(result.label, "bars.fillOpacity", Verdict(result, "bars.fillOpacity"), lines and RESTYLED[path].bars and "disabled" or "acts")
		end
	end
end

-- Blizzard keeps refreshing a restyled icon: every override follows Blizzard's next call, and with the row on
-- Blizzard's own value goes through. The first spell goes on its real cooldown, the second runs short of mana and then
-- off the global cooldown, and the third lights up and sweeps the global cooldown while ready. A sweep that shows an
-- aura or a recharging charge (no swipe) is no GCD sweep, an out-of-range red is no dimming, and a cooling spell short
-- of mana keeps Blizzard's dim colour unquieted while Dim unusable is on, so these stay whatever the rows say.
-- The rows are written live, as a player switches them: a saved Ready glow of the cooldowns is one of the old
-- defaults Core/Migrations.lua:242 drops from a saved profile.
local function Follows(on, want)
	local env, K = Boot(Effect.FreshSaved({ HudStyle = { style = "medallions" }, Cooldowns = { enabled = true, path = "reskin" } }))
	K.Options.Write(MODULE, "quietCooldown", on)
	for _, group in ipairs({ "essential", "utility" }) do
		for _, key in ipairs(ICON_WIRED) do K.Options.Write(MODULE, group .. "." .. key, on) end
	end
	local essential, utility = env._viewers.EssentialCooldownViewer._items, env._viewers.UtilityCooldownViewer._items
	local first, second, third = essential[1], essential[2], essential[3]
	local aura, charges = utility[1], utility[2]
	first.Icon:SetDesaturated(true)
	first.Icon:SetVertexColor(1, 1, 1, 1)
	first.isOnGCD, first.isOnActualCooldown = false, true
	first:RefreshSpellCooldownInfo()
	second.Icon:SetVertexColor(0.5, 0.5, 1, 1)
	second.isOnGCD = false
	second:RefreshSpellCooldownInfo()
	third:RefreshOverlayGlow(true)
	third.isOnGCD, third.isOnActualCooldown = true, false
	third:RefreshSpellCooldownInfo()
	aura.isOnGCD, aura.cooldownShowSwipe, aura.cooldownUseAuraDisplayTime = true, true, true
	aura:RefreshSpellCooldownInfo()
	charges.isOnGCD, charges.cooldownShowSwipe, charges.cooldownUseAuraDisplayTime = true, false, false
	charges:RefreshSpellCooldownInfo()
	local function Glowing(item)
		local glow = K.Safe.Side(item).ready
		return glow ~= nil and glow:IsPlaying()
	end
	local got = {
		desaturate = first.Icon:IsDesaturated(),
		quiet = select(1, first.Icon:GetVertexColor()) < 1,
		usable = select(1, second.Icon:GetVertexColor()) == 0.5,
		procGlow = third.SpellActivationAlert:GetAlpha() > 0,
		gcd = third.Cooldown:GetAlpha() > 0,
		gcdEnds = second.Cooldown:GetAlpha() > 0,
		readyGlow = Glowing(third),
		coolingGlow = Glowing(first),
		shortGlow = Glowing(second),
		auraSweep = aura.Cooldown:GetAlpha() > 0,
		chargeEdge = charges.Cooldown:GetAlpha() > 0,
	}
	second.Icon:SetVertexColor(0.64, 0.15, 0.15, 1)
	got.range = select(1, second.Icon:GetVertexColor()) == 0.64
	first.isOnActualCooldown = false
	first:RefreshSpellCooldownInfo()
	got.cooledGlow, got.cooledQuiet = Glowing(first), select(1, first.Icon:GetVertexColor()) < 1
	second.isOnActualCooldown = true
	second:RefreshSpellCooldownInfo()
	second.Icon:SetVertexColor(0.5, 0.5, 1, 1)
	got.shortCooling = select(1, second.Icon:GetVertexColor()) == 0.5
	local order = { "desaturate", "quiet", "usable", "procGlow", "gcd", "gcdEnds", "readyGlow", "coolingGlow", "shortGlow", "auraSweep", "chargeEdge", "range", "cooledGlow", "cooledQuiet", "shortCooling" }
	for _, key in ipairs(order) do
		Expect("Blizzard's refreshes with every row " .. (on and "on" or "off"), key, tostring(got[key]), tostring(want[key]))
	end
end
Follows(false, {
	desaturate = false, quiet = false, usable = false, procGlow = false, gcd = false, gcdEnds = true, readyGlow = false, coolingGlow = false,
	shortGlow = false, auraSweep = true, chargeEdge = true, range = true, cooledGlow = false, cooledQuiet = false, shortCooling = false,
})
Follows(true, {
	desaturate = true, quiet = true, usable = true, procGlow = true, gcd = true, gcdEnds = true, readyGlow = true, coolingGlow = false,
	shortGlow = false, auraSweep = true, chargeEdge = true, range = true, cooledGlow = true, cooledQuiet = false, shortCooling = true,
})

-- A restyled bar with Icon off draws as Blizzard's own Name Only content does (CooldownViewer.lua:1527-1530): the
-- icon gone (faded) and the bar's left end at the icon's left, also after Blizzard sets the bar content again, on
-- plain bars and on thin lines; with Icon on, Blizzard's anchor after the icon comes back.
local function BarLeft(bar)
	for i = 1, bar:GetNumPoints() do
		local point, relative, relativePoint, x = bar:GetPoint(i)
		if point == "LEFT" or point == "TOPLEFT" then
			return point .. ">" .. tostring(relative and relative:GetObjectType()) .. ":" .. relativePoint .. ":" .. string.format("%.1f", x)
		end
	end
	return "none"
end
for _, form in ipairs(FORMS) do
	local env, K = Boot(Effect.FreshSaved({ HudStyle = { style = "medallions" }, Cooldowns = { enabled = true, path = "reskin", bars = form.bars } }))
	local item = env._viewers.BuffBarCooldownViewer._items[1]
	local before = BarLeft(item.Bar)
	K.Options.Write(MODULE, "bars.icon", false)
	Tick(env)
	item:SetBarContent(C.BAR_CONTENT.IconAndName)
	local label = form.label .. " with Icon off after Blizzard sets the bar content"
	Expect(label, "icon alpha", tostring(item.Icon:GetAlpha()), "0")
	Expect(label, "bar left", BarLeft(item.Bar), form.bars.line and "TOPLEFT>Frame:TOPLEFT:0.0" or "LEFT>Frame:LEFT:0.0")
	K.Options.Write(MODULE, "bars.icon", true)
	Tick(env)
	Expect(form.label .. " with Icon on again", "bar left", BarLeft(item.Bar), before)
	Expect(form.label .. " with Icon on again", "icon alpha", tostring(item.Icon:GetAlpha()), "1")
end

Effect.Print(results)
Effect.Assert(results, problems)
print("cooldowns restyle settings effect ok")
