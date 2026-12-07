-- test-actionbars-tooltip-anchor.lua: action, pet, stance and consumable buttons and the flyout's spells open their tooltip at the default tooltip anchor only where Blizzard's anchor helper and the tooltip have all they need; otherwise hovering skips it, logged, with the bar's hover kept, no Lua error and no tooltip left open (DC-20261207-14).
local AB = dofile("Tools/regression/actionbars_env.lua")
local W, GT = AB.W, AB.GT

local ITEM = 118
local bag = {}
local env, K, ns = AB.New({ class = "DRUID", setup = function(e)
	e._game.forms = { { texture = 132276, spellID = 768 } }
	e._game.petExists = true
	e._game.pet[1] = { name = "Bite", texture = 132278, spellID = 17253 }
	e._game.slots[1] = { texture = 1, type = "spell", id = 1 }
	e._game.slots[2] = { texture = 135744, type = "flyout", id = 9 }
	e._game.flyouts[9] = { name = "Portals", slots = { { spellID = 10059, name = "Portal: Stormwind" } } }
	e.C_Container = {
		GetContainerNumSlots = function(id) return id == 0 and #bag or 0 end,
		GetContainerItemInfo = function(_, slot) return bag[slot] end,
	}
	e.C_Item = {
		GetItemCooldown = function() return 0, 0, 1 end,
		GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, 0 end,
		GetItemSpell = function(id) return "Use", id end,
		GetItemInfo = function(id) return "Item", nil, nil, id, id, nil, nil, 20 end,
	}
end })
AB.Enable(env, K)
bag[1] = { itemID = ITEM, stackCount = 2, iconFileID = 134829 }
env.FireEvent("BAG_UPDATE_DELAYED")
env.RunTimers()

local tip = env.GameTooltip
local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
	assert(#env._blocked == 0, where .. ": the game blocks " .. tostring(env._blocked[1]))
end

-- Every kind of button, with the bar that counts its hover, the line its tooltip writes and the GameTooltip methods its
-- show and hide call.
local consumables = ns.Consumables
local consumable = consumables.buttons[1]
assert(consumable and consumable.itemID == ITEM, "the consumables bar holds the carried item")
local function barHovered(b)
	return function() return b.kbar.hovered > 0 end
end
local HOVERS = {
	{ name = "an action button", button = AB.Button(ns, "bar1", 1), line = "SetAction:1",
		methods = { "SetAction", "GetOwner", "Hide" } },
	{ name = "a pet button", button = AB.Button(ns, "pet", 1), line = "SetPetAction:1",
		methods = { "SetPetAction", "GetOwner", "Hide" } },
	{ name = "a stance button", button = AB.Button(ns, "stance", 1), line = "SetShapeshift:1",
		methods = { "SetShapeshift", "GetOwner", "Hide" } },
	{ name = "a consumable button", button = consumable, line = "SetItemByID:" .. ITEM,
		methods = { "SetItemByID", "AddLine", "Show", "GetOwner", "Hide" },
		lit = function() return consumables.hovered > 0 end },
}
for _, hover in ipairs(HOVERS) do
	hover.lit = hover.lit or barHovered(hover.button)
end

-- With everything present, hovering opens the button's tooltip at the default anchor; leaving closes it; Never opens none.
for _, hover in ipairs(HOVERS) do
	local b = hover.button
	assert(b.hasAction, hover.name .. " holds something to show")
	W.Enter(b)
	local shown = GT.Shown(tip)
	assert(shown and shown.owner == b and shown.lines[1] == hover.line,
		hover.name .. ": hovering opens its tooltip, got " .. tostring(shown and shown.lines[1]))
	assert(shown.anchor == env.GameTooltipDefaultContainer, hover.name .. ": the tooltip sits at the default tooltip anchor")
	assert(hover.lit(), hover.name .. ": hovering counts on its bar")
	W.Leave(b)
	assert(GT.Shown(tip) == nil and not hover.lit(), hover.name .. ": leaving closes the tooltip and the bar's hover")
	K.Options.Write("ActionBars", "tooltips", "never")
	W.Enter(b)
	assert(GT.Shown(tip) == nil and hover.lit(), hover.name .. ": under Never hovering opens no tooltip")
	W.Leave(b)
	K.Options.Write("ActionBars", "tooltips", "always")
	noErrors(hover.name)
end

-- Anything Blizzard's anchor helper or a button's tooltip needs, missing, skips the tooltip and nothing else: the bar
-- still counts the hover, no tooltip opens or is left open, and the skip is logged.
for _, hover in ipairs(HOVERS) do
	local b = hover.button
	GT.CheckSkips(env, K, hover.methods, {
		name = hover.name,
		enter = function() W.Enter(b) end,
		leave = function() W.Leave(b) end,
		lit = hover.lit,
	})
end

-- The flyout's spells: hovering opens the spell's tooltip at the default anchor, leaving closes it, and a missing need
-- skips it the same way.
local owner = AB.Button(ns, "bar1", 2)
AB.Click(env, owner, "LeftButton", true)
AB.Click(env, owner, "LeftButton", false)
local flyout = ns.flyout
assert(flyout.frame:IsShown(), "the click opens the flyout")
local spell = flyout.buttons[1]
W.Enter(spell)
local shown = GT.Shown(tip)
assert(shown and shown.owner == spell and shown.lines[1] == "SetSpellByID:10059", "hovering a flyout spell opens its tooltip")
assert(shown.anchor == env.GameTooltipDefaultContainer, "the flyout spell's tooltip sits at the default tooltip anchor")
W.Leave(spell)
assert(GT.Shown(tip) == nil, "leaving the flyout spell closes its tooltip")
GT.CheckSkips(env, K, { "SetSpellByID", "GetOwner", "Hide" }, {
	name = "a flyout spell",
	enter = function() W.Enter(spell) end,
	leave = function() W.Leave(spell) end,
})
noErrors("the flyout")

-- Everything back, the tooltips open again.
for _, b in ipairs({ HOVERS[1].button, spell }) do
	W.Enter(b)
	assert(GT.Shown(tip) and GT.Shown(tip).owner == b, "with everything back the tooltip opens again")
	W.Leave(b)
end
noErrors("everything back")

print("test-actionbars-tooltip-anchor: ok")
