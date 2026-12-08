-- SlabLight.lua: the Light crest's flat readouts (KstyleUI_ActionBars/README.md, The Light crest, lists each class's picks): up to three small numbers beside and above the power number, each a class's core Forever stack count, proc or buff seconds left, or combo points, written by the engine's aura slots or the combo point count, built the first time the Light crest shows and silent while it is hidden.
local _, ns = ...

local K = KstyleUI
local Tokens, Widgets, Events = K.Tokens, K.Widgets, K.Events
local Medals = ns.SlabMedals
local IsSecret = Widgets.IsSecret

local Light = {}
ns.SlabLight = Light

local OWNER = "ActionBars.SlabLight"
local NUMBER, HOLDER = 20, 24
local AT = { left = { -46, -2 }, right = { 46, -2 }, top = { 0, 40 } }
local ENERGY = 3

local ECLIPSE, CLEARCASTING = { 408255 }, { 16870, 457342, 467735 }
local HEATING_UP, FINGERS_OF_FROST, ARCANE_PROCS = { 400625 }, { 400670 }, { 400589, 1326083, 12536 }
local QUICK_SHOTS, RAPID_KILLING, EXPOSE_PREY = { 6150, 469144, 1299448 }, { 415407 }, { 1310726 }
local DECIMATION, SHADOW_TRANCE = { 440873 }, { 17941 }
local ENRAGE, FLURRY, FURY_CHARGES = { 12880 }, { 12966 }, { 1323969, 1329555 }
local VENGEANCE, RECKONING = { 20050 }, { 1326084 }
local MAELSTROM_WEAPON, ELEMENTAL_FOCUS, IMPROVED_STORMSTRIKE = { 408505 }, { 16246 }, { 1238931 }
local SHADOW_WEAVING, HOLY_PURPOSE = { 15258 }, { 1284536 }
local SLICE_AND_DICE, VENOM = { 6774, 5171 }, { 1310703 }

local READOUTS = {
	DRUID = {
		{ at = "left", kind = "count", spells = ECLIPSE },
		{ at = "right", kind = "time", spells = CLEARCASTING },
		{ at = "top", kind = "combo", power = ENERGY },
	},
	MAGE = {
		{ at = "left", kind = "count", spells = HEATING_UP },
		{ at = "right", kind = "time", spells = ARCANE_PROCS },
		{ at = "top", kind = "count", spells = FINGERS_OF_FROST },
	},
	HUNTER = {
		{ at = "left", kind = "time", spells = QUICK_SHOTS },
		{ at = "right", kind = "time", spells = RAPID_KILLING },
		{ at = "top", kind = "time", spells = EXPOSE_PREY },
	},
	WARLOCK = {
		{ at = "left", kind = "time", spells = DECIMATION },
		{ at = "right", kind = "time", spells = SHADOW_TRANCE },
	},
	WARRIOR = {
		{ at = "left", kind = "time", spells = ENRAGE },
		{ at = "right", kind = "time", spells = FLURRY },
		{ at = "top", kind = "time", spells = FURY_CHARGES },
	},
	PALADIN = {
		{ at = "left", kind = "count", spells = VENGEANCE },
		{ at = "top", kind = "count", spells = RECKONING },
	},
	SHAMAN = {
		{ at = "left", kind = "count", spells = MAELSTROM_WEAPON },
		{ at = "right", kind = "time", spells = ELEMENTAL_FOCUS },
		{ at = "top", kind = "time", spells = IMPROVED_STORMSTRIKE },
	},
	PRIEST = {
		{ at = "left", kind = "count", spells = SHADOW_WEAVING, unit = "target", filter = "HARMFUL|PLAYER" },
		{ at = "right", kind = "time", spells = HOLY_PURPOSE },
	},
	ROGUE = {
		{ at = "left", kind = "combo" },
		{ at = "right", kind = "time", spells = SLICE_AND_DICE },
		{ at = "top", kind = "time", spells = VENOM },
	},
}
Light.READOUTS = READOUTS

local state = { enabled = false, shown = false, texts = {}, combos = {}, containers = {} }
Light.state = state

local function Counts()
	local util = C_StringUtil
	if state.counts == nil then
		local ok, formatter = false, nil
		if util and type(util.CreateAbbreviatedNumberFormatter) == "function" then
			ok, formatter = pcall(util.CreateAbbreviatedNumberFormatter)
		end
		state.counts = ok and formatter or false
		if not state.counts then
			K.DevTest.Log("ActionBars", "C_StringUtil.CreateAbbreviatedNumberFormatter is missing; the Light crest's counts show from 2")
		end
	end
	return state.counts or nil
end

local function Text(parent)
	local text = Widgets.FontString(parent, "OVERLAY")
	text:SetJustifyH("CENTER")
	text:SetTextColor(Tokens.Color("textEmphasis"))
	Widgets.Point(text, "CENTER", parent, "CENTER", 0, 0)
	state.texts[#state.texts + 1] = text
	return text
end

local function Holder(frame, at)
	local holder = CreateFrame("Frame", nil, frame)
	Widgets.Size(holder, HOLDER, HOLDER)
	Widgets.Point(holder, "CENTER", frame, "CENTER", AT[at][1], AT[at][2])
	return holder
end

local function Aura(frame, readout, level)
	local feed = { feed = "aura", spells = readout.spells, unit = readout.unit, filter = readout.filter }
	local button = Medals.Feed(Holder(frame, readout.at), feed, level)
	if readout.kind == "count" then
		button:SetApplicationCount(Text(Medals.Layer(button, level + 1)), { formatter = Counts() })
	else
		button:SetDurationText(Text(Medals.Layer(button, level + 1)), { textFormatter = Widgets.Duration.Formatter("short", true) })
	end
	state.containers[#state.containers + 1] = button.container
end

local function Build(hub)
	local frame = CreateFrame("Frame", nil, hub)
	frame:Hide()
	frame:SetAllPoints(hub)
	frame:SetFrameLevel(hub:GetFrameLevel() + 3)
	for _, readout in ipairs(READOUTS[ns.class] or {}) do
		if readout.kind ~= "combo" then
			Aura(frame, readout, frame:GetFrameLevel() + 1)
		elseif type(GetComboPoints) == "function" then
			state.combos[#state.combos + 1] = { text = Text(Holder(frame, readout.at)), power = readout.power }
		else
			K.DevTest.Log("ActionBars", "GetComboPoints is missing; the Light crest shows no combo points")
		end
	end
	frame:HookScript("OnShow", Widgets.Reanchor)
	state.frame = frame
end

local function Fail(err)
	state.failed = true
	state.texts, state.combos, state.containers = {}, {}, {}
	K.DevTest.Log("ActionBars", "the Light crest's readouts are unavailable: " .. tostring(err))
end

local function Size()
	local path = (Tokens.Font("number"))
	for _, text in ipairs(state.texts) do
		Widgets.ApplyFont(text, path, NUMBER * K.Theme.FontScale(), "OUTLINE")
	end
end

local function Comboing(combo)
	if not combo.power then
		return true
	end
	local kind = UnitPowerType("player")
	return not IsSecret(kind) and kind == combo.power
end

local function Points()
	if #state.combos == 0 then
		return
	end
	local points = GetComboPoints("player", "target")
	for _, combo in ipairs(state.combos) do
		local text = combo.text
		if not Comboing(combo) then
			text:SetText("")
		elseif IsSecret(points) then
			text:SetText(Widgets.ShortNumber(points))
		elseif type(points) == "number" and points > 0 then
			text:SetFormattedText("%d", points)
		else
			text:SetText("")
		end
	end
end

local function Listen(on)
	if on == state.listening then
		return
	end
	state.listening = on
	if not on then
		Events.UnregisterAll(OWNER)
		return
	end
	Events.RegisterUnit(OWNER, "UNIT_POWER_FREQUENT", Points, "player")
	Events.RegisterUnit(OWNER, "UNIT_DISPLAYPOWER", Points, "player")
	Events.Register(OWNER, "PLAYER_TARGET_CHANGED", Points)
	Events.Register(OWNER, "COMBO_TARGET_CHANGED", Points)
end

local function Feed(on)
	if on == state.fed or #state.containers == 0 then
		return true
	end
	if Medals.Restricted() then
		return false
	end
	state.fed = on
	for _, container in ipairs(state.containers) do
		if on then
			container:SetEnabled(false)
		end
		container:SetEnabled(on)
		container.on = on
	end
	Medals.Relisten()
	return true
end

local function Wait(waiting)
	local listen = waiting and Events.Register or Events.Unregister
	for _, gate in ipairs({ "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED" }) do
		listen(OWNER .. ".Wait", gate, Light.Update)
	end
end

local function Hide()
	state.shown = false
	Listen(false)
	Wait(not Feed(false))
	if state.frame then
		state.frame:Hide()
	end
end

function Light.Relisten()
	if not state.shown then
		return
	end
	Listen(#state.combos > 0 and ns.Slab.CrestVisible())
	if state.listening then
		Points()
	end
end

function Light.Update()
	local slab = ns.Slab
	local on = state.enabled and ns.running == true and slab.hub ~= nil and slab.HubShown() and slab.Flat() and READOUTS[ns.class] ~= nil
	if not (state.frame or state.failed) and on then
		if Medals.Locked() then
			Wait(true)
			return
		end
		local ok, err = pcall(Build, slab.hub)
		if not ok then
			Fail(err)
		end
	end
	if not on or state.failed then
		Hide()
		return
	end
	state.shown = true
	Size()
	state.frame:Show()
	Wait(not Feed(true))
	Light.Relisten()
end

function Light.SetEnabled(on)
	state.enabled = on == true
	Light.Update()
end
