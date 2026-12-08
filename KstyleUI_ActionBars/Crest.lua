-- Crest.lua: the crest page: where the crest and its rail sit, the centrepiece size, and when each crest piece shows.
local _, ns = ...

local K = KstyleUI
local L = K.L

local SECTION, OWNER = "Crest", "ActionBars.Crest"
local CREST_KEY = "actionbars.crest"
local RULES = { always = true, combat = true, need = true, never = true }
local LOOKS = { full = true, light = true, minimal = true, off = true }
local LIGHT_KEEPS = { crestPower = true }
local EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED" }
local Show = {}
ns.CrestShow = Show

local pieces = {}
local defaults = { look = "full", face = "you", placement = "slab", centrepiece = 1, rail = "crest", powerShows = "both", powerNumber = "auto", kept = {}, show = {} }
for _, key in ipairs(ns.CREST_PIECES) do
	pieces[key] = true
	defaults.show[key] = ns.defaults[key] == false and "never" or "always"
end
K.Store.RegisterDefaults(SECTION, defaults)

local state = { on = false, combat = false, target = false, listening = false, flat = false }

local function Medallions()
	return K.HudStyle.Current() == "medallions"
end

local function Trackers()
	ns.SlabTrackers.Update()
end

local function Jewels()
	ns.SlabJewels.Update()
	ns.SlabEffects.UpdateCap()
end

local function Target()
	ns.SlabTarget.Update()
end

local function Rings()
	ns.SlabRings.Update()
end

local function Glyphs()
	ns.SlabGlyphs.Update()
end

local function Badge()
	ns.Slab.Badge()
end

local function Power()
	ns.SlabPower.Update()
end

local function Energy()
	ns.SlabEnergy.Update()
end

local OWNERS = {
	crestJewels = Jewels, crestHawks = function() ns.SlabHawks.Update() end, crestStorm = function() ns.SlabStorm.Update() end,
	crestUnleashed = function() ns.SlabUnleashed.Paint() end, crestHeat = function() ns.SlabHeat.Paint() end,
	crestKill = Target, crestLock = Target, crestCast = Rings, crestSwing = Rings, crestGcdSpark = Rings,
	crestTide = Glyphs, crestMantle = Glyphs, crestPower = Power, crestEnergy = Energy, hubNumber = Badge, hubBadge = Badge,
}

function Show.Rule(key)
	local rule = K.Store.Module(SECTION).show[key]
	return RULES[rule] and rule or "always"
end

local function Hides(rule)
	return rule == "combat" and not state.combat or rule == "need" and not (state.combat or state.target)
end

local function Flat()
	return state.on and Medallions() and ns.Slab.SyncFlat() or false
end

local function Recompute()
	local hidden, changed, timed = ns.crestHidden, {}, false
	local crest = state.on and Medallions()
	local flat = Flat()
	state.flat = flat
	for _, key in ipairs(ns.CREST_PIECES) do
		local rule = Show.Rule(key)
		timed = timed or crest and not flat and (rule == "combat" or rule == "need")
		local hide
		if flat then
			hide = not LIGHT_KEEPS[key] or nil
		else
			hide = crest and Hides(rule) or nil
		end
		if hidden[key] ~= hide then
			hidden[key] = hide
			changed[#changed + 1] = key
		end
	end
	return changed, timed
end

local function Repaint()
	if not ns.running or ns.slabHeld then return end
	local main, second = ns.bars.bar1, ns.bars.bar2
	if main and second then
		main:RefreshSlab(true)
	else
		ns.Slab.Refresh()
	end
end

local function Refresh(keys)
	if not ns.running then return end
	local done = {}
	for _, key in ipairs(keys) do
		local owner = OWNERS[key] or Trackers
		if not done[owner] then
			done[owner] = true
			owner()
		end
	end
end

local function Targeted()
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
		state.target = Targeted()
	end
	Update()
end

Update = function()
	if not state.listening then
		state.combat = InCombatLockdown() or false
		state.target = Targeted()
	end
	local flat = state.flat
	local changed, timed = Recompute()
	local listen = state.on and timed
	if listen ~= state.listening then
		state.listening = listen
		for _, event in ipairs(EVENTS) do
			if listen then K.Events.Register(OWNER, event, OnEvent) else K.Events.Unregister(OWNER, event) end
		end
	end
	if #changed > 0 then Refresh(changed) end
	if state.flat ~= flat then Repaint() end
end

local function Reflatten()
	if Flat() ~= state.flat then Update() end
end

function Show.Visible(key)
	return ns.Stored(key) ~= false and not ns.crestHidden[key]
end

local function Look(store, bars)
	if bars.crest == false then return "off" end
	return store.look ~= "off" and LOOKS[store.look] and store.look or "full"
end

local function Reconcile()
	local store, bars = K.Store.Module(SECTION), K.Store.Module("ActionBars")
	store.look = Look(store, bars)
	local show = store.show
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
	elseif module == "ActionBars" and key == "crest" then
		local store = K.Store.Module(SECTION)
		local look = Look(store, K.Store.Module("ActionBars"))
		if store.look ~= look then K.Options.Write(SECTION, "look", look) end
	elseif module == "ActionBars" and pieces[key] then
		local rule = Show.Rule(key)
		if value == false and rule ~= "never" then
			K.Options.Write(SECTION, "show." .. key, "never")
		elseif value ~= false and rule == "never" then
			K.Options.Write(SECTION, "show." .. key, "always")
		end
		if key == "crestPower" and ns.running then Power() end
	elseif module == SECTION then
		local piece = key:match("^show%.(.+)$")
		if piece and pieces[piece] then
			local want = Show.Rule(piece) ~= "never"
			if (ns.Stored(piece) ~= false) ~= want then
				K.Options.Write("ActionBars", piece, want)
			end
			Update()
		elseif key == "look" then
			if (K.Store.Module("ActionBars").crest ~= false) ~= (value ~= "off") then
				K.Options.Write("ActionBars", "crest", value ~= "off")
			end
			Repaint()
			K.Combat.Queue(Reflatten)
		elseif key == "face" then
			ns.Slab.Follow()
		elseif key == "placement" then
			if value == "free" then Show.Unkeep() end
			Repaint()
		elseif key == "centrepiece" or key == "rail" then
			Repaint()
		elseif key == "powerShows" or key == "powerNumber" then
			if ns.running then Power() end
		end
	end
end

local function OnProfile()
	Reconcile()
	Update()
	K.Combat.Queue(Reflatten)
end

local function Placed(saved, kept)
	return type(saved) == "table" and type(kept) == "table" and kept.anchor ~= nil
		and saved.anchor == kept.anchor and saved.x == kept.x and saved.y == kept.y
end

function Show.Keep(place, before)
	local id = K.Layout.Identity()
	if not id then return end
	local marks = K.Store.Module(SECTION).kept
	local old = marks[id]
	local was = Placed(before, old) and old.was or before or {}
	marks[id] = { anchor = place.anchor, x = place.x, y = place.y, was = { anchor = was.anchor, x = was.x, y = was.y } }
	local note, scale = marks.scale, before and before.scale
	if type(note) == "table" and scale == note.split then
		scale = note.was
	end
	marks.scale = { split = place.scale, was = scale }
end

local function Mark(store)
	local id = K.Layout.Identity()
	if not id or K.Store.Module(SECTION) ~= store then return end
	local mark = store.kept[id]
	if Placed(K.Layout.Saved(CREST_KEY), mark) then
		return id, mark
	end
end

local function Pending(store)
	local id, mark = Mark(store)
	local note, saved = store.kept.scale, K.Layout.Saved(CREST_KEY)
	if type(note) ~= "table" or type(saved) ~= "table" or saved.scale ~= note.split then
		note = nil
	end
	return id, mark, note
end

function Show.Unkeep()
	local store = K.Store.Module(SECTION)
	local id, mark, note = Pending(store)
	if not (id or note) then return end
	K.Combat.Queue(function()
		if K.Store.Module(SECTION) ~= store or store.placement ~= "free" then return end
		local now, current, scale = Pending(store)
		if now ~= id or current ~= mark then now = nil end
		if not (now or scale) then return end
		local saved = K.Layout.Saved(CREST_KEY)
		if scale then
			saved.scale = scale.was
			store.kept.scale = nil
		end
		if now then
			saved.anchor, saved.x, saved.y = mark.was.anchor, mark.was.x, mark.was.y
			store.kept[now] = nil
		end
		K.Layout.Save(CREST_KEY, saved)
	end)
end

local function OnLayout(_, key)
	if key ~= CREST_KEY then return end
	local store, id = K.Store.Module(SECTION), K.Layout.Identity()
	if store == state.store and id == state.layout then return end
	state.store, state.layout = store, id
	if store.placement == "free" then Show.Unkeep() end
end

function Show.SetEnabled(on)
	state.on = on
	if on then
		state.combat = InCombatLockdown() or false
		state.target = Targeted()
		Reconcile()
		K.Callbacks.Register("SettingChanged", OWNER, OnSetting)
		K.Callbacks.Register("ProfileChanged", OWNER, OnProfile)
		K.Callbacks.Register("HudStyleChanged", OWNER, Update)
		state.store, state.layout = K.Store.Module(SECTION), K.Layout.Identity()
		K.Callbacks.Register("LayoutChanged", OWNER, OnLayout)
	else
		for _, name in ipairs({ "SettingChanged", "ProfileChanged", "HudStyleChanged", "LayoutChanged" }) do K.Callbacks.Unregister(name, OWNER) end
	end
	Update()
end

local function Off()
	return not ns.running
end

local function Shown()
	return ns.Slab.Builds(K.Store.Module("ActionBars"))
end

local function Unflanked()
	return not K.Setup.Layouts.CrestFlanked(K.Store.Module("ActionBars"))
end

local function Laid()
	local bars = K.Store.Module("ActionBars")
	return Medallions() and K.Setup.Layouts.CrestBuilt(bars) and K.Setup.Layouts.SlabJoined(bars)
end

local function Saved()
	return K.Setup.Layouts.CrestLook() == "light"
end

local function Light()
	return Shown() and Saved()
end

local function Pieces()
	return ns.Slab.Pieces(K.Store.Module("ActionBars"))
end

local function Reading()
	return Pieces() and K.Store.Module("ActionBars").crestPower ~= false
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
		{ type = "dropdown", key = "look", label = L["Show the crest"], help = L["Light is small and flat, with no glow. Minimal is smaller. Off builds none and closes the gap."],
			options = { { value = "full", label = L["Full"] }, { value = "light", label = L["Light"] }, { value = "minimal", label = L["Minimal"] }, { value = "off", label = L["Off"] } },
			showWhen = Medallions, disableWhen = function() return Off() or Unflanked() end },
		{ type = "note", label = L["Turn on bar 1 or bar 2 to change the crest."],
			showWhen = function() return Medallions() and not Off() and Unflanked() end },
		{ type = "dropdown", key = "face", label = L["Crest shows"], help = L["Your target shows the crest, class colour and level of a player you target. Any other time, yours."],
			options = { { value = "you", label = L["You"] }, { value = "target", label = L["Your target"] } },
			showWhen = Pieces, disableWhen = Off },
		{ type = "dropdown", key = "placement", label = L["Where the crest sits"], help = L["In the slab sits it between bars 1 and 2. Free to move closes the gap and lets you move it."],
			options = { { value = "slab", label = L["In the slab"] }, { value = "free", label = L["Free to move"] } },
			showWhen = Laid, disableWhen = Off },
		{ type = "slider", key = "centrepiece", label = L["Centrepiece size"], help = L["Grows or shrinks the orb inside the crest's opening."], min = 0.6, max = 1.3, step = 0.05,
			showWhen = function() return Pieces() and ns.SlabOrb.CLASSES[ns.class] ~= nil end, disableWhen = Off },
		{ type = "dropdown", key = "rail", label = L["Where the rail sits"], help = L["On the crest keeps it over the crest. Free to move lets you move it in Layout Mode."],
			options = { { value = "crest", label = L["On the crest"] }, { value = "free", label = L["Free to move"] } },
			showWhen = function() return Pieces() and ns.SlabRail.data ~= nil end, disableWhen = Off },
		{ type = "header", label = L["What the crest shows"], showWhen = function() return not Medallions() or Shown() end },
		{ type = "note", label = L["Light shows only your power and your class's main procs and stacks. Choose Full for every piece."], showWhen = Light },
		{ type = "note", label = L["When it needs you shows a piece in combat or while you have a target."], showWhen = Pieces },
		{ type = "note", label = L["Under Frames, In combat and When it needs you show a piece all the time."], showWhen = function() return not Medallions() end },
	}
	for _, row in ipairs(ns.CrestPieceRows()) do
		local shown = row.showWhen
		schema[#schema + 1] = {
			type = "dropdown", key = "show." .. row.key, label = row.label, help = row.help, options = WHEN, disableWhen = Off,
			showWhen = function() return (not Medallions() or Pieces()) and (shown == nil or shown(K.Store.Module("ActionBars"))) end,
		}
		if row.key == "crestPower" then
			schema[#schema + 1] = { type = "dropdown", key = "powerShows", label = L["Power readout shows"], help = L["Shows the number in the crest's middle, the line round its bezel, or both."],
				options = { { value = "both", label = L["Number and line"] }, { value = "number", label = L["Number"] }, { value = "line", label = L["Line"] } },
				showWhen = Reading, disableWhen = Off }
			schema[#schema + 1] = { type = "dropdown", key = "powerNumber", label = L["Power number"], help = L["Automatic shows mana as a percentage and rage, energy or focus as a value."],
				options = { { value = "auto", label = L["Automatic"] }, { value = "value", label = L["Value"] }, { value = "percent", label = L["Percentage"] } },
				showWhen = function() return Light() or Reading() and K.Store.Module(SECTION).powerShows ~= "line" end, disableWhen = Off }
		end
	end
	return schema
end)
