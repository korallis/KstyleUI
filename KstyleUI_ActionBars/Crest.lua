-- Crest.lua: the crest page: where the crest and its rail sit, the centrepiece size, and when each crest piece shows.
local _, ns = ...

local K = KstyleUI
local L = K.L

local SECTION, OWNER = "Crest", "ActionBars.Crest"
local CREST_KEY = "actionbars.crest"
local RULES = { always = true, combat = true, need = true, never = true }
local EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED" }
local Show = {}
ns.CrestShow = Show

local pieces = {}
local defaults = { placement = "slab", centrepiece = 1, rail = "crest", show = {} }
for _, key in ipairs(ns.CREST_PIECES) do
	pieces[key] = true
	defaults.show[key] = ns.defaults[key] == false and "never" or "always"
end
K.Store.RegisterDefaults(SECTION, defaults)

local state = { on = false, combat = false, target = false, listening = false }

function Show.Rule(key)
	local rule = K.Store.Module(SECTION).show[key]
	return RULES[rule] and rule or "always"
end

local function Hides(rule)
	return rule == "combat" and not state.combat or rule == "need" and not (state.combat or state.target)
end

local function Recompute()
	local hidden, changed, timed = ns.crestHidden, false, false
	for _, key in ipairs(ns.CREST_PIECES) do
		local rule = Show.Rule(key)
		timed = timed or rule == "combat" or rule == "need"
		local hide = state.on and Hides(rule) or nil
		if hidden[key] ~= hide then
			hidden[key], changed = hide, true
		end
	end
	return changed, timed
end

local function Repaint()
	local main = ns.running and ns.bars.bar1
	if not main then return end
	main:RefreshSlab(true)
	ns.SlabTrackers.Update()
	ns.SlabRings.Update()
	ns.SlabHeat.Paint()
end

local function Target()
	local exists = UnitExists("target")
	return not ns.IsSecret(exists) and exists == true
end

local Update

local function OnEvent(event)
	if event == "PLAYER_REGEN_DISABLED" then
		state.combat = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		state.combat = false
	else
		state.target = Target()
	end
	Update()
end

Update = function()
	local changed, timed = Recompute()
	local listen = state.on and timed
	if listen ~= state.listening then
		state.listening = listen
		for _, event in ipairs(EVENTS) do
			if listen then K.Events.Register(OWNER, event, OnEvent) else K.Events.Unregister(OWNER, event) end
		end
	end
	if changed then Repaint() end
end

function Show.Visible(key)
	return ns.Stored(key) ~= false and not ns.crestHidden[key]
end

local function Reconcile()
	local show, bars = K.Store.Module(SECTION).show, K.Store.Module("ActionBars")
	for _, key in ipairs(ns.CREST_PIECES) do
		local rule = Show.Rule(key)
		if bars[key] == false and rule ~= "never" then
			show[key] = "never"
		elseif bars[key] ~= false and rule == "never" then
			show[key] = "always"
		end
	end
end

local function OnSetting(_, module, key, value)
	if type(key) ~= "string" then
		return
	elseif module == "ActionBars" and pieces[key] then
		local rule = Show.Rule(key)
		if value == false and rule ~= "never" then
			K.Options.Write(SECTION, "show." .. key, "never")
		elseif value ~= false and rule == "never" then
			K.Options.Write(SECTION, "show." .. key, "always")
		end
	elseif module == SECTION then
		local piece = key:match("^show%.(.+)$")
		if piece and pieces[piece] then
			local want = Show.Rule(piece) ~= "never"
			if (ns.Stored(piece) ~= false) ~= want then
				K.Options.Write("ActionBars", piece, want)
			end
			Update()
		elseif key == "placement" then
			if value == "free" then K.Combat.Queue(function() K.Layout.Reset(CREST_KEY) end) end
			Repaint()
		elseif key == "centrepiece" or key == "rail" then
			Repaint()
		end
	end
end

local function OnProfile()
	Reconcile()
	Update()
end

function Show.SetEnabled(on)
	state.on = on
	if on then
		state.combat = InCombatLockdown() or false
		state.target = Target()
		Reconcile()
		K.Callbacks.Register("SettingChanged", OWNER, OnSetting)
		K.Callbacks.Register("ProfileChanged", OWNER, OnProfile)
	else
		K.Callbacks.Unregister("SettingChanged", OWNER)
		K.Callbacks.Unregister("ProfileChanged", OWNER)
	end
	Update()
end

local function Medallions()
	return K.HudStyle.Current() == "medallions"
end

local function Off()
	return not ns.running
end

local WHEN = {
	{ value = "always", label = L["Always"] },
	{ value = "combat", label = L["In combat"] },
	{ value = "need", label = L["When it needs you"] },
	{ value = "never", label = L["Never"] },
}

K.Options.Register(SECTION, function()
	local schema = {
		{ type = "header", label = L["Crest"] },
		{ type = "note", label = L["Turn on Action Bars and the Medallions HUD style to change the crest."], showWhen = function() return Off() or not Medallions() end },
		{ type = "dropdown", key = "placement", label = L["Where the crest sits"], help = L["In the slab sits it between bars 1 and 2. Free to move closes the gap and lets you move it."],
			options = { { value = "slab", label = L["In the slab"] }, { value = "free", label = L["Free to move"] } },
			showWhen = function() local bars = K.Store.Module("ActionBars") return Medallions() and bars.crest ~= false and K.Setup.Layouts.SlabJoined(bars) end, disableWhen = Off },
		{ type = "slider", key = "centrepiece", label = L["Centrepiece size"], help = L["Grows or shrinks the orb inside the crest's opening."], min = 0.6, max = 1.3, step = 0.05,
			showWhen = function() return Medallions() and ns.SlabOrb.CLASSES[ns.class] ~= nil end, disableWhen = Off },
		{ type = "dropdown", key = "rail", label = L["Where the rail sits"], help = L["On the crest keeps it over the crest. Free to move lets you move it in Layout Mode."],
			options = { { value = "crest", label = L["On the crest"] }, { value = "free", label = L["Free to move"] } },
			showWhen = function() return Medallions() and ns.SlabRail.data ~= nil end, disableWhen = Off },
		{ type = "header", label = L["What the crest shows"], showWhen = Medallions },
		{ type = "note", label = L["When it needs you shows a piece in combat or while you have a target."], showWhen = Medallions },
	}
	for _, row in ipairs(ns.CrestPieceRows()) do
		local shown = row.showWhen
		schema[#schema + 1] = {
			type = "dropdown", key = "show." .. row.key, label = row.label, help = row.help, options = WHEN, disableWhen = Off,
			showWhen = function() return Medallions() and (shown == nil or shown(K.Store.Module("ActionBars"))) end,
		}
	end
	return schema
end)
