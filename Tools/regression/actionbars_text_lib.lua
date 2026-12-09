-- actionbars_text_lib.lua: the scene the test-settings-effect-actionbars-text-*.lua files share, split by HUD style and
-- Readable countdowns so each file stays inside the CPU budget. The bar text rows show exactly where they act. Readable
-- countdowns sizes and outlines every countdown on the slab's bars itself, and Medallions their key labels (Slab.Fixes).
-- The consumables bar has no slab text rule, so it draws its countdowns and key labels at the sizes the player sets,
-- outlined by the slab or by its compact form: the size rows show while it draws that text, and the outline rows follow
-- the slab alone (Codex round 2 #7, #8). The settings preview of the consumables bar draws nothing while that bar is
-- off, so there the hidden size rows change nothing in it either (round 4 A2). The count text's font is the sibling that
-- shows a text change is seen in every context; Bar to edit, which changes only the preview, shows the preview is on
-- screen.
--
--   local Text = dofile("Tools/regression/actionbars_text_lib.lua")
--   Text.Assert(Text.Judge("frames", false), { "text.cooldown.size", ... })   -- the keys these contexts show and act on
--   Effect.Judge({ ..., boot = Text.Boot, show = Text.Show })   -- the same scene for another family of bar rows
local R = dofile("Tools/regression/ranged_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local Text = {}

local MODULE = "ActionBars"
local KEYS = { "text.cooldown.size", "text.cooldown.outline", "text.hotkey.size", "text.hotkey.outline" }
local KNOWN = { 12042, 12043, 12051, 11129, 11958, 12472, 2136, 11113, 120, 11426 }
local POTION = 13446
local WATER = { texture = 132805, type = "item", id = 8079, count = "20" }
local ARCANE_POWER = 12042
local CAST = { slot = 2, ago = 10, cooldown = 180 }
local BAR1_KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" }

-- Boot(saved) -> env, K: an Arcane mage logs in and fights once, as the rail tests boot, carrying five Major Healing
-- Potions whose use is bound to Shift-1. The game reports the bags, key bindings and action slots once login is done
-- (BAG_UPDATE_DELAYED, UPDATE_BINDINGS, ACTIONBAR_SLOT_CHANGED): a load whose saved data has the module on enables it
-- before the stub's level, bindings and slots are set, and reads them again then.
-- Bar 1 keeps the game's default keys, 1 to =, and a stack of conjured water in its first slot, so every context draws a
-- key label and a count on the bars as well: the compact consumables button hides its own count and key label while
-- its potion counts down (Socket.lua AfterPaint), and the old scene drew only empty strings on bars 1 and 2 (round 4b).
-- Arcane Power sits in bar 1's second slot, so Show can put a cast of it on cooldown.
local function Boot(saved)
	local env, K = R.New("MAGE", { known = KNOWN, tree = 1, trinket = true, saved = saved, before = function(e)
		e.SetCallLog(false)
		e.C_Spell.GetSpellName = function(id) return "Spell " .. id end
		e.C_Container = {
			GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
			GetContainerItemInfo = function(bag, slot) return bag == 0 and slot == 1 and { itemID = POTION, stackCount = 5, iconFileID = 134833 } or nil end,
		}
		e.C_Item.GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, 0 end
		e.C_Item.GetItemInfo = function(id) return "Item " .. id, nil, nil, 55, 45, nil, nil, 5 end
		e._game.bindings["CLICK KstyleUI_Use_healing:LeftButton"] = { "SHIFT-1" }
		for i, key in ipairs(BAR1_KEYS) do e._game.bindings["ACTIONBUTTON" .. i] = { key } end
		e._game.slots[1] = WATER
		e._game.slots[CAST.slot] = { texture = 136048, type = "spell", id = ARCANE_POWER }
	end })
	env.FireEvent("BAG_UPDATE_DELAYED")
	env.FireEvent("UPDATE_BINDINGS")
	env.FireEvent("ACTIONBAR_SLOT_CHANGED", 1)
	env.FireEvent("ACTIONBAR_SLOT_CHANGED", CAST.slot)
	env.SetCombat(true)
	env.RunTimers()
	env.SetCombat(false)
	env.RunTimers()
	return env, K
end

-- Cooling(env) asserts that bar 1's Arcane Power counts its cooldown down: its cooldown frame took the cast's duration,
-- shows, and shows its numbers. A countdown draws only while its cooldown runs, so this is the positive control that
-- the bars' countdowns the cooldown rows change are drawn, not idle (round 4: an idle countdown was the only one there
-- while Readable countdowns was off and the consumables bar drew none).
local function Cooling(env, cast)
	local button = env._addons.KstyleUI_ActionBars.bars.bar1.buttons[CAST.slot]
	local cooldown = button.cooldown
	local set = cooldown._state.CooldownFromDurationObject
	local hidden = cooldown._state.HideCountdownNumbers
	assert(set and set[1] == cast and cooldown:IsVisible() and not (hidden and hidden[1] == true),
		"positive control: bar 1's Arcane Power does not count its cooldown down")
end

-- Show(env): the potion was drunk a moment ago, so its button counts its cooldown down, and Arcane Power was cast a
-- moment ago, so its button on bar 1 does too, as the game reports a cast: the slot's cooldown duration, then
-- ACTIONBAR_UPDATE_COOLDOWN and SPELL_UPDATE_COOLDOWN.
local function Show(env)
	env._cooling[POTION] = { env.GetTime() - 5, 120 }
	env.FireEvent("BAG_UPDATE_COOLDOWN")
	local cast = env.C_DurationUtil.CreateDuration()
	cast:SetTimeFromStart(env.GetTime() - CAST.ago, CAST.cooldown)
	env._game.slots[CAST.slot].cooldown = cast
	env.FireEvent("ACTIONBAR_UPDATE_COOLDOWN")
	env.FireEvent("SPELL_UPDATE_COOLDOWN")
	Cooling(env, cast)
end

Text.Boot, Text.Show = Boot, Show

-- CONSUMABLES: what the consumables bar draws. Off draws neither text; the default size is compact, where the count
-- takes the key label's place; at 38 the key label shows beside the count.
local CONSUMABLES = {
	{ "drawing no countdown or key label", { cooldown = false, hotkey = false } },
	{ "compact, key labels on", { hotkey = true } },
	{ "at size 38, key labels on", { size = 38, hotkey = true } },
}

-- Values(row, original, key): every row's own values, but Cooldown text size tries only a size above the slab's text
-- floor: under Medallions every countdown size below it draws at the floor, by design, so a smaller one shows nothing.
local function Values(row, original, key)
	if key == "text.cooldown.size" then return { original + 10 } end
	return Effect.Values(row, original, key)
end

-- Judge(style, readable) -> results: Effect.Exact for the bar text rows under that HUD style and Readable countdowns,
-- once for each of the consumables bar's forms.
function Text.Judge(style, readable)
	local results = {}
	for _, consumables in ipairs(CONSUMABLES) do
		for _, result in ipairs(Effect.Exact({
			module = MODULE, resolved = true, boot = Boot, show = Show, control = "text.count.font", keys = KEYS, values = Values,
			label = "Bar text under " .. style .. ", Readable countdowns " .. (readable and "on" or "off") .. ", consumables " .. consumables[1],
			profile = { HudStyle = { style = style }, ActionBars = { readableCountdown = readable, consumables = consumables[2] } },
		})) do results[#results + 1] = result end
	end
	return results
end

-- The settings window's preview reads the same text rows for the bar being edited. With the consumables bar off the game
-- draws none of it, so the preview draws nothing for it either, and the hidden size rows stay inert there too (round 4
-- A2: Cooldown text size still resized the preview's consumable countdown). Bar to edit changes only the preview, so
-- as the control it proves the preview is on screen in this scene.
local previews = setmetatable({}, { __mode = "k" })

-- Previewed(env, K) -> the settings window's preview, made on first use and refreshed as the window does.
local function Previewed(env, K)
	local preview = previews[env]
	if not preview then
		local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
		parent:SetSize(400, 200)
		parent:SetPoint("CENTER", K.Scale.Root(), "CENTER")
		preview = K.Options.Preview(MODULE)(parent)
		previews[env] = preview
	end
	preview:Refresh()
	return preview
end

local function ShowWithPreview(env, K)
	Show(env)
	Previewed(env, K)
end

-- Preview() -> results: Effect.Exact for the bar text rows in the preview of the consumables bar while it is off, under
-- Medallions with Readable countdowns on.
function Text.Preview()
	return Effect.Exact({
		module = MODULE, resolved = true, boot = Boot, show = ShowWithPreview, control = "editBar", keys = KEYS, values = Values,
		label = "Bar text in the settings preview of the consumables bar, off, under medallions, Readable countdowns on",
		profile = { HudStyle = { style = "medallions" }, ActionBars = { readableCountdown = true, editBar = "consumables",
			consumables = { enabled = false, cooldown = true, hotkey = true, size = 38 } } },
	})
end

-- With Action Bars off the page keeps every row and the preview is what they change: it draws the bar being edited as
-- turning the module on draws it, by the same text rule, so the size rows the slab fixes stay hidden and inert there
-- too (round 5 review: the preview of an off module drew bar 1's key and countdown at the player's sizes).
local AB = dofile("Tools/regression/actionbars_env.lua")
local SAVED_AFTER_51 = 51

-- BootOff(saved) -> env, K: a load whose saved data has Action Bars off, bar 1's keys bound as the game's defaults.
local function BootOff(saved)
	saved.version = math.max(saved.version, SAVED_AFTER_51)
	local env, K = AB.New({ saved = saved, setup = function(e)
		e.SetCallLog(false)
		e.GetTime = function() return e._now end
		for i, key in ipairs(BAR1_KEYS) do e._game.bindings["ACTIONBUTTON" .. i] = { key } end
	end })
	env.RunTimers()
	return env, K
end

-- ShowOff(env, K): the preview of the off module, with its positive control: on bar 1 it draws the key label and a
-- running sample countdown the size rows would change.
local function ShowOff(env, K)
	local preview = Previewed(env, K)
	if K.Store.Module(MODULE).editBar == "bar1" then
		local key, sample = preview.buttons[1].hotkey, preview.buttons[3].cooldown
		local hidden, set = sample._state.HideCountdownNumbers, sample._state.Cooldown
		assert(preview:GetAlpha() > 0 and key:IsVisible() and key:GetText() ~= "" and sample:IsVisible() and not (hidden and hidden[1] == true)
			and set and set[1] + set[2] > env.GetTime(), "positive control: the preview of the off module draws bar 1's key label and a running countdown")
	end
end

-- PreviewOff() -> results: Effect.Exact for the bar text rows in the preview of bar 1 while Action Bars is off, under
-- Medallions with Readable countdowns on and the consumables bar off.
function Text.PreviewOff()
	return Effect.Exact({
		module = MODULE, resolved = true, boot = BootOff, show = ShowOff, control = "editBar", keys = KEYS, values = Values,
		label = "Bar text in the settings preview of bar 1 with Action Bars off, under medallions, Readable countdowns on",
		profile = { HudStyle = { style = "medallions" }, ActionBars = { enabled = false, readableCountdown = true, editBar = "bar1",
			consumables = { enabled = false } } },
	})
end

-- Assert(results, covered) fails on every problem, and on each covered key that no context showed and judged acting.
function Text.Assert(results, covered)
	Effect.Print(results)
	Effect.Assert(results, Effect.Covered(results, covered))
end

return Text
