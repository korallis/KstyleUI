-- test-tooltips-parity-r1.lua: the EllesmereUI parity round 1 tooltip options keep today's defaults, apply when switched on, refresh on their events and restore when switched off.
local T = dofile("Tools/regression/tooltips_env.lua")
local W = T.W

local s = { player = true, me = false, combat = false, now = 100, ilvl = 71.6, asks = {}, auras = {}, secretAuras = false, open = false }

local function saved(settings)
	return { version = 42, profiles = { Default = { Tooltips = settings } }, characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {} }
end

local env, K, ns = T.New({ saved = saved({ enabled = true, iconSize = 28, anchor = "fixed", itemID = true }), setup = function(e)
	e.UnitTokenFromGUID = function() return "mouseover" end
	e.UnitIsPlayer = function() return s.player end
	e.UnitIsUnit = function(a, b) return a == b or (b == "player" and s.me) end
	e.UnitGUID = function() return "Player-1-2" end
	e.UnitLevel = function() return 60 end
	e.UnitClass = function() return "Hunter", "HUNTER" end
	e.UnitFactionGroup = function() return "Horde", "Horde" end
	e.GetFactionColor = function() return { GetRGB = function() return 0.9, 0.05, 0.07 end } end
	e.GetCreatureDifficultyColor = function() return { r = 1, g = 0.5, b = 0.25 } end
	e.TOOLTIP_UNIT_LEVEL, e.PLAYER = "Level %s", "Player"
	e.GetTime = function() return s.now end
	e.InCombatLockdown = function() return s.combat end
	e.CanInspect = function() return true end
	e.NotifyInspect = function(unit) s.asks[#s.asks + 1] = unit end
	e.InspectFrame = { IsShown = function() return s.open end }
	e.C_PaperDollInfo = { GetInspectItemLevel = function() return s.ilvl end }
	e.GetAverageItemLevel = function() return 70.4, 66.6 end
	e.C_Secrets = { ShouldAurasBeSecret = function() return s.secretAuras end }
	e.C_UnitAuras = { GetAuraDataByIndex = function(_, i) return s.auras[i] end }
	e.C_Item.GetItemMaxStackSizeByID = function() return 20 end
	e._cvars = { UberTooltips = "1" }
	e.C_CVar = {
		GetCVar = function(name) return e._cvars[name] end,
		GetCVarInfo = function(name) if e._cvars[name] then return e._cvars[name], "1", false, false, false, false, false end end,
		SetCVar = function(name, value) e._cvars[name] = value; return true end,
	}
end })
assert(K.Modules.Enable("Tooltips"), tostring(env._errors[1]))
env.FireEvent("VARIABLES_LOADED")
env.RunTimers()
local tip, Get = env.GameTooltip, ns.Settings.Get

-- Only Blizzard rebuilds an open tooltip, as a unit frame's or action button's UpdateTooltip does every 0.2 s
-- (GameTooltip.lua:451-463 at 9dc84f0). A rebuild on KstyleUI's path runs Blizzard's tooltip processing tainted,
-- which can leave the tooltip without its secret lines (GameTooltip.lua:994-997).
local blizzardRebuild, addonRebuilds = tip.RefreshData, 0
tip.RefreshData = function() addonRebuilds = addonRebuilds + 1 end
local function untouched(what)
	assert(addonRebuilds == 0, what .. " rebuilt Blizzard's tooltip on KstyleUI's path")
end

local function write(key, value)
	assert(K.Options.Write("Tooltips", key, value) ~= false, key .. " must write")
	env.RunTimers()
end

local function hover(lines)
	tip:ClearLines()
	tip:SetOwner(env.UIParent, "ANCHOR_NONE")
	for _, text in ipairs(lines or { "Valerin", "Level 60 Hunter (Player)", "Horde" }) do
		tip:AddLine(text)
	end
	T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Unit, guid = "Player-1-2" })
	T.BlizzardShow(tip, true)
	return T.Lines(tip)
end

local function find(lines, label)
	for _, line in ipairs(lines) do
		if line[1] == label then return line[2] end
	end
end

local function item()
	env._items[19019] = { quality = 3, icon = 135499 }
	tip:ClearLines()
	tip:SetOwner(env.UIParent, "ANCHOR_NONE")
	tip:AddLine("Thunderfury")
	T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Item, id = 19019 })
	return T.Lines(tip)
end

local function red(region)
	local r, g, b = region:GetTextColor()
	return W.Near(r, 0.9) and W.Near(g, 0.05) and W.Near(b, 0.07)
end

local function buffs()
	local out, glass = {}, T.Glass(ns, tip)
	local function walk(frame)
		for _, child in ipairs({ frame:GetChildren() }) do
			if child.texture and child:IsShown() and select(2, child:GetPoint(1)) == glass then out[#out + 1] = child end
			walk(child)
		end
	end
	walk(env.UIParent)
	return out
end

-- Defaults: every new option keeps today's tooltip, and the v0.2.8-shaped profile keeps its choices.
local store = K.Store.Module("Tooltips")
assert(store.iconSize == 28 and Get("anchor") == "fixed" and Get("itemID"), "the old profile's choices survive")
for key, value in pairs({ cursorSide = "ANCHOR_CURSOR_RIGHT", growth = "auto", itemLevel = false, levelColor = false, classLine = false,
	compactLevel = false, factionColor = false, ["buffs.shown"] = false, idKey = "none", stackKey = "none", detailed = "game" }) do
	assert(Get(key) == value, key .. " defaults to " .. tostring(value))
end
s.auras = { { icon = 136076 }, { icon = 132212 }, { icon = 132328 } }
local snap = T.Snapshot(env)
local lines = hover()
assert(lines[2][1] == "Level 60 Hunter (Player)" and not find(lines, K.L["Item level"]) and #s.asks == 0, "the default unit tooltip is unchanged and inspects no one")
assert(#buffs() == 0 and env._cvars.UberTooltips == "1", "no buff icons and the game's Detailed tooltips are left alone")
assert(not red(tip._left[3]), "the faction line keeps its colour")
assert(find(item(), K.L["Item ID"]) == "19019", "an ID line shows without a key by default")

-- Item level: the player's own level at once, others from a throttled inspect out of combat, then cached.
write("itemLevel", true)
s.me = true
assert(find(hover(), K.L["Item level"]) == "66" and #s.asks == 0, "your own equipped level, with no inspect")
s.me = false
assert(not find(hover(), K.L["Item level"]) and #s.asks == 1 and s.asks[1] == "mouseover", "another player is inspected")
hover()
assert(#s.asks == 1, "a second hover within the gap asks no more")
env.FireEvent("INSPECT_READY", "Player-9-9")
assert(not find(T.Lines(tip), K.L["Item level"]), "another player's answer adds nothing")
env.FireEvent("INSPECT_READY", "Player-1-2")
untouched("an inspect answer")
blizzardRebuild(tip)
assert(find(T.Lines(tip), K.L["Item level"]) == "71", "Blizzard's next rebuild shows the answer")
env.FireEvent("INSPECT_READY", "Player-1-2")
lines = hover()
assert(find(lines, K.L["Item level"]) == "71" and #s.asks == 1, "the cached level shows without asking again")
local count = 0
for _, line in ipairs(lines) do count = count + (line[1] == K.L["Item level"] and 1 or 0) end
assert(count == 1, "the level shows once")
s.now = s.now + 400
s.combat = true
hover()
assert(#s.asks == 1, "combat never inspects")
s.combat, s.open = false, true
hover()
assert(#s.asks == 1, "an open inspect window is never disturbed")
s.open = false
s.ilvl = env.Secret(80)
hover()
assert(#s.asks == 2, "a stale level is asked again out of combat")
env.FireEvent("INSPECT_READY", "Player-1-2")
assert(find(T.Lines(tip), K.L["Last inspected"]) == "71", "a secret answer keeps the last readable level")
s.player = false
assert(not find(hover(), K.L["Item level"]), "creatures get no item level")
s.player = true
write("itemLevel", false)
assert(not find(hover(), K.L["Item level"]), "off removes the line")

-- The level line: each option on its own, then all together, never on a secret or coloured line.
write("compactLevel", true)
assert(hover()[2][1] == "60 Hunter", "compact drops the level word and the player tag")
write("compactLevel", false)
write("levelColor", true)
assert(hover()[2][1] == "Level |cffff8040" .. "60|r Hunter (Player)", "the level reads in its difficulty colour")
write("levelColor", false)
write("classLine", true)
local r, g, b = K.Theme.ClassColor("HUNTER")
local hex = string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
assert(hover()[2][1] == "Level 60 " .. hex .. "Hunter|r (Player)", "the class reads in its class colour")
s.player = false
assert(hover()[2][1] == "Level 60 Hunter (Player)", "a creature's type is never class-coloured")
s.player = true
write("compactLevel", true)
write("levelColor", true)
assert(hover()[2][1] == "|cffff8040" .. "60|r " .. hex .. "Hunter|r", "all three combine")
assert(ns.Logic.LevelLine(env.Secret("Level 60 Hunter (Player)"), "Level %s", true) == nil, "a secret level line is left alone")
assert(ns.Logic.LevelLine("Level |cffffffff60|r", "Level %s", true) == nil, "so is one Blizzard already coloured")
for _, key in ipairs({ "compactLevel", "levelColor", "classLine" }) do write(key, false) end
assert(hover()[2][1] == "Level 60 Hunter (Player)", "off restores Blizzard's line")

-- Faction colour.
write("factionColor", true)
hover()
assert(red(tip._left[3]), "the Horde line takes its faction colour")
write("factionColor", false)
hover()
assert(not red(tip._left[3]), "off leaves the faction line alone")

-- Unit buffs: icons beside the tooltip, refreshed on aura and combat events, placed once per change.
write("buffs.shown", true)
hover()
local shown = buffs()
assert(#shown == 3, "three buffs, three icons")
assert(W.LastCall(shown[1].texture, "SetTexture")[1] == 136076, "the first buff's icon")
local p1 = { shown[1]:GetPoint(1) }
assert(p1[1] == "TOPLEFT" and p1[3] == "BOTTOMLEFT" and p1[5] < 0, "the default row sits under the tooltip")
local places = #W.Calls(shown[1], "SetPoint")
s.auras = { { icon = 136076 }, { icon = 132212 } }
env.FireEvent("UNIT_AURA", "mouseover")
assert(#buffs() == 2, "a lost buff leaves the row")
assert(#W.Calls(shown[1], "SetPoint") == places, "an aura change does not place the icons again")
env.FireEvent("UNIT_AURA", "party1")
assert(#buffs() == 2, "another unit's auras change nothing")
-- ADDON_RESTRICTION_STATE_CHANGED fires before a restriction applies and after it ends
-- (RestrictedActionsDocumentation.lua:96-107), so the predicate still reads false while the event is dispatched.
local restriction, restrictions = env.Enum.AddOnRestrictionState, env.Enum.AddOnRestrictionType
s.secretAuras = true
env.FireEvent("PLAYER_REGEN_DISABLED")
assert(#buffs() == 0, "secret auras in combat show no icons")
s.secretAuras = false
env.FireEvent("PLAYER_REGEN_ENABLED")
assert(#buffs() == 0, "combat ending is not a restriction ending, so the icons wait")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Combat, restriction.Inactive)
assert(#buffs() == 2, "and return once the combat restriction ends")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Activating)
env.C_MountJournal = {
	GetMountFromSpell = function() return 1 end,
	GetMountInfoByID = function() return "Test Mount" end,
}
s.auras[1].spellId = 123
assert(K.Options.Write("Tooltips", "mountLine", true) ~= false)
local readAura, scans = env.C_UnitAuras.GetAuraDataByIndex, 0
env.C_UnitAuras.GetAuraDataByIndex = function(...)
	scans = scans + 1
	return readAura(...)
end
hover()
assert(scans == 0, "the mount line scanned during restriction activation")
env.C_UnitAuras.GetAuraDataByIndex = readAura
assert(K.Options.Write("Tooltips", "mountLine", false) ~= false)
assert(#buffs() == 0, "a restriction that starts before combat hides the icons at once, with no aura event")
s.secretAuras = true
env.RunTimers()
assert(#buffs() == 0, "and keeps them hidden once it applies and auras read secret")
s.secretAuras = false
env.FireEvent("UNIT_AURA", "mouseover")
assert(#buffs() == 0, "an aura event does not resume reads before the restriction ends")
env.FireEvent("PLAYER_REGEN_ENABLED")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Chat, restriction.Activating)
env.RunTimers()
assert(#buffs() == 0, "an unrelated activation released the pending aura freeze")
assert(#buffs() == 0, "nor does combat ending while auras read again")
s.secretAuras = true
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Combat, restriction.Inactive)
assert(#buffs() == 0, "a restriction ending while auras still read secret keeps them hidden")
tip:ClearLines()
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.PvPMatch, restriction.Inactive)
s.secretAuras = false
hover()
assert(#buffs() == 0, "so does one that ends while no player tooltip is open")
s.secretAuras = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Inactive)
assert(#buffs() == 2, "the last restriction ending shows them again, with no aura event")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Chat, restriction.Activating)
assert(#buffs() == 0, "any restriction hides the icons as it starts")
env.RunTimers()
assert(#buffs() == 2, "and one that leaves auras readable shows them again once it applies")
local timerAfter, checks = env.C_Timer.After, {}
env.C_Timer.After = function(_, fn) checks[#checks + 1] = fn end
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Chat, restriction.Activating)
write("buffs.shown", false)
write("buffs.shown", true)
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Activating)
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.PvPMatch, restriction.Activating)
env.C_Timer.After = timerAfter
assert(#checks == 3, "each activation queues its own check, got " .. #checks)
checks[1]()
hover()
assert(#buffs() == 0, "a check queued before Player buffs went off and on again releases nothing")
checks[2]()
hover()
assert(#buffs() == 0, "an older activation's check does not release a newer one's hold")
checks[3]()
assert(#buffs() == 2, "the newest activation's check shows them again once auras read")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Activating)
tip:ClearLines()
s.secretAuras = true
env.RunTimers()
s.secretAuras = false
hover()
assert(#buffs() == 0, "a restriction that applies while no player tooltip is open still holds the icons back")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Inactive)
assert(#buffs() == 2, "until it ends")
local shouldBeSecret, sampled = env.C_Secrets.ShouldAurasBeSecret, 0
env.C_Secrets.ShouldAurasBeSecret = function() sampled = sampled + 1; return shouldBeSecret() end
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Activating)
write("buffs.shown", false)
assert(sampled == 0, "a check queued as a restriction starts does nothing once Player buffs is off")
env.C_Secrets.ShouldAurasBeSecret = shouldBeSecret
write("buffs.shown", true)
hover()
write("buffs.position", "RIGHT")
write("buffs.perRow", 1)
write("buffs.size", 30)
shown = buffs()
local p2 = { shown[2]:GetPoint(1) }
assert(p2[1] == "TOPLEFT" and p2[3] == "TOPRIGHT" and p2[4] > 0 and p2[5] < 0, "one per row on the right: the second sits under the first")
assert(W.Near(shown[1]:GetWidth(), 30, 0.5), "the size applies")
write("buffs.position", "LEFT")
assert(select(1, buffs()[1]:GetPoint(1)) == "TOPRIGHT", "the left side grows away from the tooltip")
write("buffs.position", "TOP")
assert(select(1, buffs()[1]:GetPoint(1)) == "BOTTOMLEFT", "the top side sits above it")
tip:ClearLines()
assert(#buffs() == 0, "a cleared tooltip hides its icons")
env.C_Secrets = nil
s.combat = true
hover()
assert(#buffs() == 0, "without the secrecy predicate combat reads no auras")
s.combat = false
env.FireEvent("PLAYER_REGEN_ENABLED")
hover()
assert(#buffs() == 2, "and out of combat it does")
write("buffs.shown", false)
assert(#buffs() == 0, "off hides the icons at once")
env.FireEvent("UNIT_AURA", "mouseover")
assert(#buffs() == 0, "and stops following auras")
env.C_Secrets = { ShouldAurasBeSecret = function() return s.secretAuras end }
assert(K.Options.Write("Tooltips", "mountLine", true) ~= false)
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Activating)
scans = 0
env.C_UnitAuras.GetAuraDataByIndex = function(...)
	scans = scans + 1
	return readAura(...)
end
assert(not find(hover(), K.L["Mount"]) and scans == 0, "Mount line on its own holds aura reads as a restriction starts")
env.RunTimers()
assert(find(hover(), K.L["Mount"]) == "Test Mount", "and reads them once the restriction applies with auras readable")
s.secretAuras = true
hover()
s.secretAuras = false
env.FireEvent("PLAYER_REGEN_ENABLED")
assert(not find(hover(), K.L["Mount"]), "a secret read holds the mount line until a restriction ends")
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Inactive)
assert(find(hover(), K.L["Mount"]) == "Test Mount", "and the restriction ending brings it back")
env.C_UnitAuras.GetAuraDataByIndex = readAura
write("mountLine", false)
env.C_Secrets = nil

-- ID and stack keys: those lines show only while their key is held.
write("maxStack", true)
write("idKey", "SHIFT")
write("stackKey", "SHIFT")
lines = item()
assert(not find(lines, K.L["Item ID"]) and not find(lines, K.L["Maximum stack"]), "without Shift the extra lines stay hidden")
env._modifiers.shift = true
lines = item()
assert(find(lines, K.L["Item ID"]) == "19019" and find(lines, K.L["Maximum stack"]) == "20", "holding Shift shows them")
env._modifiers.shift = false
write("idKey", "none")
write("stackKey", "none")
assert(find(item(), K.L["Item ID"]) == "19019", "no key shows them always")

-- Position: the cursor side and the anchor's growth.
write("anchor", "cursor")
env.GameTooltip_SetDefaultAnchor(tip, env.UIParent)
assert(tip._anchor[1] == "ANCHOR_CURSOR_RIGHT", "the default cursor side")
write("cursorSide", "ANCHOR_CURSOR_LEFT")
env.GameTooltip_SetDefaultAnchor(tip, env.UIParent)
assert(tip._anchor[1] == "ANCHOR_CURSOR_LEFT", "the chosen cursor side")
write("anchor", "fixed")
env.GameTooltip_SetDefaultAnchor(tip, env.UIParent)
assert(tip:GetPoint(1) == "BOTTOMRIGHT", "the anchor grows up and left by default")
write("growth", "down")
env.GameTooltip_SetDefaultAnchor(tip, env.UIParent)
assert(tip:GetPoint(1) == "TOPRIGHT", "Down hangs the tooltip from the anchor")
write("growth", "auto")
env.GameTooltip_SetDefaultAnchor(tip, env.UIParent)
assert(tip:GetPoint(1) == "BOTTOMRIGHT", "Automatic restores it")

-- Detailed tooltips: written on choice, restored to the player's value on Game setting and on Disable.
write("detailed", "off")
assert(env._cvars.UberTooltips == "0" and K.Store.Account().tooltipsDetailed["*"].UberTooltips.original == "1", "Off writes the CVar and remembers the player's value")
write("detailed", "game")
assert(env._cvars.UberTooltips == "1" and next(K.Store.Account().tooltipsDetailed["*"]) == nil, "Game setting puts it back")
write("detailed", "off")
env._cvars.UberTooltips = "1"
write("detailed", "game")
assert(env._cvars.UberTooltips == "1", "a value the player set since stays")
write("detailed", "off")

-- The preview reflects each new option.
local preview = K.Options.Preview("Tooltips")(env.CreateFrame("Frame", nil, K.Scale.Root()))
write("compactLevel", true)
write("factionColor", true)
write("itemLevel", true)
write("buffs.shown", true)
preview:Refresh()
local rows = preview.unit.rows
assert(rows[3].left:GetText() == "60 Hunter" and rows[4].left:IsShown() and rows[7].left:IsShown(), "compact level, faction and item level in the preview")
assert(red(rows[4].left), "the sample faction line takes the faction colour")
assert(#preview.buffs == 5 and preview.buffs[1]:IsShown(), "the sample buffs show")
for _, key in ipairs({ "compactLevel", "factionColor", "itemLevel", "buffs.shown" }) do write(key, false) end
preview:Refresh()
assert(rows[3].left:GetText() == "Level 60 Hunter (Player)" and not rows[4].left:IsShown() and not rows[7].left:IsShown() and not preview.buffs[1]:IsShown(), "off restores the sample")

-- Review of a2f70fe2: each case is one of the review's probes, switched on.
local guid = "Player-1-2"
env.UnitGUID = function() return guid end
local function player(id)
	guid = id
	tip:ClearLines()
	tip:SetOwner(env.UIParent, "ANCHOR_NONE")
	for _, text in ipairs({ "Valerin", "Level 60 Hunter (Player)", "Horde" }) do tip:AddLine(text) end
	T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Unit, guid = id })
	T.BlizzardShow(tip, true)
end
local function ilvl()
	local n = 0
	for _, line in ipairs(T.Lines(tip)) do n = n + (line[1] == K.L["Item level"] and 1 or 0) end
	return find(T.Lines(tip), K.L["Item level"]), n
end
local function upvalue(fn, name, seen)
	seen = seen or {}
	if seen[fn] then return nil end
	seen[fn] = true
	for i = 1, math.huge do
		local key, value = debug.getupvalue(fn, i)
		if not key then return nil end
		if key == name then return value end
		local found = type(value) == "function" and upvalue(value, name, seen)
		if found then return found end
	end
end
write("itemLevel", true)
s.ilvl, s.now = 71.6, 1000
local asked = #s.asks
player("Player-1-20")
env.FireEvent("INSPECT_READY", "Player-1-20")
player("Player-1-21")
assert(#s.asks == asked + 1, "an answer does not lift the gap between inspects")
s.now = 1002
player("Player-1-22")
env.FireEvent("INSPECT_READY", "Player-1-22")
s.now, s.ilvl = 1400, 81.2
player("Player-1-22")
env.FireEvent("INSPECT_READY", "Player-1-22")
blizzardRebuild(tip)
local level, times = ilvl()
assert(level == "81" and times == 1, "Blizzard's next rebuild replaces the level with the fresher answer: " .. tostring(level) .. " x" .. times)
s.now = 1410
player("Player-1-23")
K.Modules.Disable("Tooltips")
env.FireEvent("INSPECT_READY", "Player-1-23")
assert(not ilvl(), "an answer after Disable adds nothing")
K.Modules.Enable("Tooltips")
env.RunTimers()
s.now = 2000
player("Player-1-24")
env.FireEvent("INSPECT_READY", "Player-1-24")
local levels = upvalue(ns.Units.Decorate, "levels")
assert(levels and levels["Player-1-24"] and not levels["Player-1-22"], "levels older than the refresh age leave the cache")

-- An unanswered inspect stops listening when Item level or the module turns off, and once its answer is overdue.
local listening = false
local register, unregister = K.Events.Register, K.Events.Unregister
K.Events.Register = function(owner, event, fn)
	if owner == "TooltipsInspect" then listening = true end
	return register(owner, event, fn)
end
K.Events.Unregister = function(owner, event)
	if owner == "TooltipsInspect" then listening = false end
	return unregister(owner, event)
end
s.now = 3000
player("Player-1-30")
assert(listening, "an inspect waits for its answer")
write("itemLevel", false)
assert(not listening, "turning Item level off stops waiting")
env.FireEvent("INSPECT_READY", "Player-1-30")
assert(not levels["Player-1-30"], "a late answer after Item level is off is not kept")
write("itemLevel", true)
s.now = 3010
player("Player-1-31")
K.Modules.Disable("Tooltips")
assert(not listening, "turning Tooltips off stops waiting")
env.FireEvent("INSPECT_READY", "Player-1-31")
assert(not levels["Player-1-31"], "a late answer after Tooltips is off is not kept")
K.Modules.Enable("Tooltips")
env.RunTimers()
s.now = 3020
player("Player-1-32")
env.FireEvent("INSPECT_READY", "Player-9-9")
assert(listening, "another player's answer soon after leaves the wait open")
s.now = 3031
env.RunTimers()
assert(not listening, "an answer that never comes stops being awaited, with no further inspect event")
local after = env.C_Timer.After
env.C_Timer.After = function() end
s.now = 3040
player("Player-1-33")
s.now = 3050
env.FireEvent("INSPECT_READY", "Player-1-33")
assert(not levels["Player-1-33"] and not listening, "an answer at the end of the wait is not kept")
env.C_Timer.After = after
K.Events.Register, K.Events.Unregister = register, unregister

local lockdown, aurasAt = env.InCombatLockdown, env.C_UnitAuras.GetAuraDataByIndex
local reads = 0
env.C_UnitAuras.GetAuraDataByIndex = function(...) reads = reads + 1; return aurasAt(...) end
write("buffs.shown", true)
env.InCombatLockdown, s.now, asked, reads = nil, 2100, #s.asks, 0
player("Player-1-25")
assert(#s.asks == asked and reads == 0, "without InCombatLockdown nothing is inspected and no aura is read")
env.InCombatLockdown = lockdown
env.FireEvent("PLAYER_REGEN_ENABLED")
local getTime, errors = env.GetTime, K.ErrorCount()
env.GetTime = nil
player("Player-1-26")
assert(K.ErrorCount() == errors, "without GetTime the item level is skipped, not an error")
env.GetTime = getTime
env.C_UnitAuras.GetAuraDataByIndex = aurasAt
write("itemLevel", false)

local isUnit = env.UnitIsUnit
env.UnitIsUnit = function(one, two)
	assert(not env.issecretvalue(one) and not env.issecretvalue(two), "a secret unit token reached UnitIsUnit")
	return isUnit(one, two)
end
for key, value in pairs({ ["buffs.position"] = "BOTTOM", ["buffs.size"] = 20, ["buffs.perRow"] = 8 }) do write(key, value) end
hover()
errors = K.ErrorCount()
env.FireEvent("UNIT_AURA", env.Secret("mouseover"))
assert(K.ErrorCount() == errors, "a secret UNIT_AURA token is refused")
env.UnitIsUnit = isUnit
env.C_UnitAuras.GetAuraDataByIndex = function(_, i) return i <= 42 and { icon = 123 } or nil end
s.player = false
hover()
assert(#buffs() == 0, "a creature's buffs are not shown")
s.player = true
hover()
assert(#buffs() == 16, "a player shows at most 16 buffs")
local first = buffs()[1]
local painted = #W.Calls(first.texture, "SetTexture")
env.FireEvent("UNIT_AURA", "mouseover", { isFullUpdate = false })
assert(#W.Calls(first.texture, "SetTexture") == painted, "an unchanged buff keeps its texture")
tip:SetAlpha(0.25)
assert(W.Near(first:GetEffectiveAlpha(), 0.25), "the icons fade with the tooltip")
tip:SetAlpha(1)
env.C_UnitAuras.GetAuraDataByIndex = aurasAt
for _, key in ipairs({ "buffs.x", "buffs.y" }) do
	write(key, -100)
	assert(Get(key) == -100, key .. " reaches -100 like EllesmereUI's offsets")
	write(key, 0)
end

write("levelColor", true)
write("compactLevel", true)
lines = hover({ "Valerin", "Level Headed", "Level 60 Hunter (Player)", "Horde" })
assert(lines[2][1] == "Level Headed" and lines[3][1] == "|cffff8040" .. "60|r Hunter", "only the line holding the level changes")
local Logic, white = ns.Logic, { r = 1, g = 1, b = 1 }
assert(Logic.LevelLine("Chasseur niveau 60 (joueur)", "Niveau %s", true, "Joueur") == "Chasseur 60", "French compact")
assert(Logic.LevelLine("Chasseur niveau 60 (joueur)", "Niveau %s", false, "Joueur", white, "Chasseur", white)
	== "|cffffffffChasseur|r niveau |cffffffff60|r (joueur)", "French colours")
assert(Logic.LevelLine("60级猎人（玩家）", "%s级", true, "玩家") == "60猎人", "Chinese compact")
write("levelColor", false)
hover()
write("compactLevel", false)
untouched("a setting change")
blizzardRebuild(tip)
assert(T.Lines(tip)[2][1] == "Level 60 Hunter (Player)", "Blizzard's next rebuild after turning Compact off restores the line")

local sample = K.Options.Preview("Tooltips")(env.CreateFrame("Frame", nil, K.Scale.Root()))
for key, value in pairs({ ["buffs.position"] = "TOP", ["buffs.size"] = 40, ["buffs.perRow"] = 1 }) do write(key, value) end
sample:Refresh()
local _, _, _, _, dy = sample.unit:GetPoint(1)
local _, _, _, _, rise = sample.buffs[5]:GetPoint(1)
assert(rise + sample.buffs[5]:GetHeight() <= -dy, "top buffs fit between the item and unit samples")
for key, value in pairs({ ["buffs.position"] = "BOTTOM", ["buffs.size"] = 20, ["buffs.perRow"] = 8, ["buffs.shown"] = false }) do write(key, value) end

local read, get = {}, ns.Settings.Get
ns.Settings.Get = function(key) read[key] = true; return get(key) end
hover()
ns.Settings.Get = get
for _, key in ipairs({ "itemLevel", "levelColor", "classLine", "compactLevel", "factionColor", "buffs.shown", "mountLine" }) do
	assert(not read[key], key .. " is read once per change, not on every unit tooltip")
end

write("idKey", "SHIFT")
item()
T.BlizzardShow(tip, true)
assert(not find(T.Lines(tip), K.L["Item ID"]), "no ID without Shift")
env._modifiers.shift = true
env.FireEvent("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
untouched("pressing Shift")
blizzardRebuild(tip)
assert(find(T.Lines(tip), K.L["Item ID"]) == "19019", "Blizzard's next rebuild while Shift is held adds the ID")
env._modifiers.shift = false
env.FireEvent("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
blizzardRebuild(tip)
assert(not find(T.Lines(tip), K.L["Item ID"]), "and the one after releasing it takes it away")
write("idKey", "none")
write("stackKey", "SHIFT")
lines = item()
assert(find(lines, K.L["Item ID"]) == "19019" and not find(lines, K.L["Maximum stack"]), "the ID and stack keys are separate")
write("stackKey", "none")

local function memory(account)
	local all = account.tooltipsDetailed
	return type(all) == "table" and type(all["*"]) == "table" and all["*"].UberTooltips or nil
end
local setCVar = env.C_CVar.SetCVar
env.C_CVar.SetCVar = function() return false end
write("detailed", "game")
assert(env._cvars.UberTooltips == "0" and memory(K.Store.Account()).original == "1", "a refused restore keeps the player's value to try again")
env.C_CVar.SetCVar = setCVar
write("detailed", "off")
local off = saved({ enabled = false })
off.account.tooltipsDetailed = { ["*"] = { UberTooltips = { original = "1", written = "0" } } }
local value = "0"
local other, otherK = T.New({ saved = off, setup = function(e)
	e.C_CVar = {
		GetCVar = function() return value end,
		GetCVarInfo = function() return value, "1", false, false, false, false, false end,
		SetCVar = function(_, v) value = v; return true end,
	}
end })
other.FireEvent("VARIABLES_LOADED")
other.RunTimers()
assert(not otherK.Modules.IsRunning("Tooltips") and value == "1" and not memory(otherK.Store.Account()), "a login with Tooltips off puts the player's Detailed tooltips back")

-- A timer queued before the tooltip hides and Tooltips goes off and on again acts on nothing of the next hover:
-- an old activation's check releases no newer hold, and an old inspect's expiry ends no newer wait.
write("buffs.shown", true)
write("itemLevel", true)
local timerAt = env.C_Timer.After
local function queue(step)
	local queued = {}
	env.C_Timer.After = function(_, fn) queued[#queued + 1] = fn end
	step()
	env.C_Timer.After = timerAt
	return queued
end
s.now, s.secretAuras = 5000, false
local old = queue(function()
	player("Player-1-40")
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Chat, restriction.Activating)
end)
assert(#old == 2, "the hover's inspect and the activation each queue a timer, got " .. #old)
T.BlizzardShow(tip, false)
K.Modules.Disable("Tooltips")
K.Modules.Enable("Tooltips")
env.RunTimers()
s.now = 5010
local new = queue(function()
	player("Player-1-41")
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", restrictions.Encounter, restriction.Activating)
end)
assert(#new == 2 and #buffs() == 0, "the next hover asks again and its activation holds the icons back")
for _, fire in ipairs(old) do fire() end
assert(#buffs() == 0, "a check queued before the tooltip hid and Tooltips went off and on releases nothing")
env.FireEvent("INSPECT_READY", "Player-1-41")
assert(levels["Player-1-41"], "an inspect expiry queued before then does not end the next hover's wait")
new[2]()
assert(#buffs() == 2, "the next hover's own check shows the icons once auras read")
write("buffs.shown", false)
write("itemLevel", false)

untouched("the whole run")
T.Check(env, snap)
K.Modules.Disable("Tooltips")
assert(env._cvars.UberTooltips == "1", "turning the module off puts the player's Detailed tooltips back")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("test-tooltips-parity-r1: ok")
