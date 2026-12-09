-- test-auras-reminder-ranks.lua: the reminder card counts every rank Forever trains of a class buff (DC-20261209-1): a character whose spellbook answers only for the top ranks, or for one top rank alone, is still reminded of the buff by name, and a secret answer for any rank keeps the card hidden.
local A = dofile("Tools/regression/auras_env.lua")

local function Read(path)
	local file = assert(io.open(path, "rb"))
	local text = file:read("*a")
	file:close()
	return text
end

-- The name the client gives each class spell, from Forever's spell export (Tools/data/abilities.json, 1.60.1.70840).
local NAMES = {}
for id, name in Read("Tools/data/abilities.json"):gmatch('"id": (%d+),%s*"name": "([^"]*)",%s*"subtext": "[^"]*",%s*"category": "class"') do
	NAMES[tonumber(id)] = name
end
-- A rune or talent teaches these, so the export's SkillLineAbility lacks them; the client's SpellName table names them
-- (KstyleUI_Auras/README.md, the 1.60.1.71037 export).
NAMES[428741], NAMES[20218] = "Molten Armor", "Sanctity Aura"

-- A levelled character's spellbook if the game answers only for the highest rank learned: the top rank of each class buff
-- the card reads, as the export ranks them, and the buff the card names first.
local CLASSES = {
	{ class = "MAGE", top = { 10157, 23028, 7301, 10220, 22783 }, first = "Arcane Intellect" },
	{ class = "PRIEST", top = { 10938, 21564, 10952 }, first = "Power Word: Fortitude" },
	{ class = "DRUID", top = { 9885, 21850 }, first = "Mark of the Wild" },
	{ class = "WARLOCK", top = { 696, 11735 }, first = "Demon Skin" },
	{ class = "SHAMAN", top = { 10432 }, first = "Lightning Shield" },
	{ class = "PALADIN", top = { 10293, 10301, 19896, 19898, 19900 }, first = "Devotion Aura" },
	{ class = "HUNTER", top = { 25296, 20190, 1299447 }, first = "Aspect of the Hawk" },
}
for _, each in ipairs(CLASSES) do
	for _, id in ipairs(each.top) do assert(NAMES[id], each.class .. ": the export lists " .. id) end
end

local saved = { version = 4, profiles = { Default = { Auras = { enabled = true }, Rest = { enabled = false } } }, characters = {} }
local env, K = A.New({ saved = saved, setup = function(e)
	e._known, e._class = {}, "DRUID"
	e.UnitClass = function() return e._class, e._class end
	e.UnitIsDeadOrGhost = function() return false end
	e.C_SpellBook = { IsSpellKnown = function(id) return e._known[id] == true end }
	e.C_Spell = e.C_Spell or {}
	e.C_Spell.GetSpellName = function(id) return NAMES[id] end
	e.C_Spell.GetSpellTexture = function(id) return 100000 + id end
	e.C_Secrets.ShouldSpellAuraBeSecret = function() return e._aurasSecret == true end
	e.C_UnitAuras = e.C_UnitAuras or {}
	e.C_UnitAuras.GetAuraDataBySpellName = function() return nil end
	e.Enum = e.Enum or {}
	e.Enum.AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 }
end })
env.RunTimers()
K.Options.Write("Auras", "reminder.enabled", true)
env.RunTimers()
local card = K.Layout.Element("auras.reminder").frame

local function Learn(known)
	env._known = {}
	for _, id in ipairs(known) do env._known[id] = true end
	env.FireEvent("SPELLS_CHANGED")
	env.RunTimers()
end

local function Says()
	return card:IsShown() and card.text:GetText() or "nothing"
end

for _, each in ipairs(CLASSES) do
	env._class = each.class
	Learn(each.top)
	assert(Says() == "Missing: " .. each.first, each.class .. " with only the top ranks: expected Missing: " .. each.first .. ", got " .. Says()
		.. " (KstyleUI_Auras/Reminder.lua must count every rank in BUFFS)")
	for _, id in ipairs(each.top) do
		Learn({ id })
		assert(Says() == "Missing: " .. NAMES[id], each.class .. " knowing only " .. NAMES[id] .. " " .. id .. ": got " .. Says())
	end
end

-- A secret answer for the top rank alone keeps the card hidden: the aura on you may be that rank.
env._class = "DRUID"
Learn(CLASSES[3].top)
assert(Says() == "Missing: Mark of the Wild", "readable: Mark of the Wild")
env.C_Secrets.ShouldSpellAuraBeSecret = function(id) return id == 9885 end
env.FireEvent("UNIT_AURA", "player")
env.RunTimers()
assert(Says() == "nothing", "the top rank's aura secret hides the card, got " .. Says())
env.C_Secrets.ShouldSpellAuraBeSecret = function() return env.Secret(false) end
env.FireEvent("UNIT_AURA", "player")
env.RunTimers()
assert(Says() == "nothing", "a secret answer hides it and is never compared, got " .. Says())

-- Forty aura updates in one frame ask each rank's secrecy once: a druid's nine ranks of Mark of the Wild and Gift of the Wild, no
-- worse than staging's 80 for its two spells. The next frame asks again.
env.C_Secrets.ShouldSpellAuraBeSecret = function() return env._aurasSecret == true end
env.RunTimers()
local asked = 0
local secret = env.C_Secrets.ShouldSpellAuraBeSecret
env.C_Secrets.ShouldSpellAuraBeSecret = function(...)
	asked = asked + 1
	return secret(...)
end
for _ = 1, 40 do env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true }) end
assert(Says() == "Missing: Mark of the Wild", "readable again: Mark of the Wild, got " .. Says())
assert(asked == 9, "per-rank secrecy probes for 40 aura updates in one frame: expected 9, got " .. asked)
env.RunTimers()
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
assert(asked == 18, "the next frame asks each rank again, got " .. asked)

-- Activating (ADDON_RESTRICTION_STATE_CHANGED's state, RestrictedActionsConstantsDocumentation.lua line 14 at 9dc84f0: enforced once
-- the event's dispatch ends): the card hides, reads nothing and fills no rank answer until the next-frame check finds auras plainly
-- readable. In the same frame a rank turns secret while the general predicate still says false, then a full aura update arrives
-- before the timer: no answer from before the activation may let the card look that buff up by name.
assert(Says() == "Missing: Mark of the Wild", "readable, with this frame's rank answers stored, got " .. Says())
local lookups, lookup = 0, env.C_UnitAuras.GetAuraDataBySpellName
env.C_UnitAuras.GetAuraDataBySpellName = function(...)
	lookups = lookups + 1
	return lookup(...)
end
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
env.C_Secrets.ShouldSpellAuraBeSecret = function(id) return id == 9885 end
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
assert(lookups == 0, "name lookups after Activating, before its next frame: expected 0, got " .. lookups)
assert(Says() == "nothing", "the card after Activating, before its next frame, got " .. Says())
env.RunTimers()
assert(lookups == 0 and Says() == "nothing", "the next-frame check asks the ranks afresh and finds the top rank secret: lookups " .. lookups .. ", card " .. Says())
env.C_Secrets.ShouldSpellAuraBeSecret = function() return env._aurasSecret == true end
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
env.RunTimers()
assert(Says() == "Missing: Mark of the Wild", "positive control: the restriction's end with every rank readable brings the card back, got " .. Says())

-- An event can arrive before the frame's timers run, so a newer Activating can come before an older one's next-frame check. That
-- older check must not end the newer hold: the timer the first Activating queues is held back until the second has arrived.
local held, after = {}, env.C_Timer.After
env.C_Timer.After = function(_, fn) held[#held + 1] = fn end
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
env.C_Timer.After = after
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
lookups = 0
for _, fn in ipairs(held) do fn() end
env.FireEvent("UNIT_AURA", "player", { isFullUpdate = true })
assert(lookups == 0 and Says() == "nothing", "the first Activating's check run after a newer Activating: lookups " .. lookups .. ", card " .. Says())
env.RunTimers()
assert(Says() == "Missing: Mark of the Wild", "positive control: the newer Activating's own check finds auras readable, got " .. Says())

assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("test-auras-reminder-ranks: ok")
