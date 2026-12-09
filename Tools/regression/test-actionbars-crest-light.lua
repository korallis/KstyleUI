-- test-actionbars-crest-light.lua: the Crest page's Light look (KstyleUI_ActionBars/Crest.lua, Slab.lua, SlabPower.lua, SlabLight.lua), from Emma's ask for a super minimal crest with no glow that tracks Eclipse 1-4 and Omen of Clarity, and Lee's for every class to track only its core rotation procs and stacks: Full stays the default and builds nothing of Light's; Light draws a thin dark disc, the power gauge and the centre number at Minimal's size in Minimal's gap, with no additive texture, no animation playing and no proc model through combat, a target, a level-up and a slot's proc, for every class; each class's readouts show its picks' stacks or seconds left at their side and clear when the aura goes, the druid's Eclipse counting 1 to 4 and its combo points showing only in Cat Form; no per-piece switch is rewritten and Full brings every piece back; a look picked in combat waits for combat to end with no protected call; the readouts are built only once auras are readable and out of combat; the Crest page keeps only the rows that apply; and Light comes back from a reload.
local R = dofile("Tools/regression/ranged_env.lua")
local Slots = R.Slots

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local MINIMAL, NARROWER, ENERGY, MANA = 0.6, 60, 3, 0
local px = 768 / 1080 * 1.01

-- Each class's Light picks, its core rotation procs and stacks on Forever (README, The Light crest): a count shows the
-- aura's stacks, a time its seconds left, combo the points on the target. Every ID was read from the Forever client's
-- SpellName, SpellAuraOptions, SpellMisc and SpellDuration tables (1.60.1.71309).
local PICKS = {
	DRUID = { left = { count = 408255 }, right = { time = 16870 }, top = { combo = true } },
	MAGE = { left = { count = 400625 }, right = { time = 400589 }, top = { count = 400670 } },
	HUNTER = { left = { time = 6150 }, right = { time = 415407 }, top = { time = 1310726 } },
	WARLOCK = { left = { time = 440873 }, right = { time = 17941 } },
	WARRIOR = { left = { time = 12880 }, right = { time = 12966 }, top = { time = 1323969 } },
	PALADIN = { left = { count = 20050 }, top = { count = 1326084 } },
	SHAMAN = { left = { count = 408505 }, right = { time = 16246 }, top = { time = 1238931 } },
	PRIEST = { left = { count = 15258, unit = "target" }, right = { time = 1284536 } },
	ROGUE = { left = { combo = true }, right = { time = 6774 }, top = { time = 1310703 } },
}
local SIDES = { "left", "right", "top" }

local function Rect(region)
	local s = region:GetEffectiveScale()
	return { region:GetLeft() * s, region:GetBottom() * s, region:GetRight() * s, region:GetTop() * s }
end

local function Centre(region)
	local r = Rect(region)
	return (r[1] + r[3]) / 2, (r[2] + r[4]) / 2, r[3] - r[1]
end

-- The client's abbreviated number formatter writes every count, 1 included (Blizzard_CustomAuraButton.lua:434-451).
local function Formatter(env)
	env.C_StringUtil = env.C_StringUtil or {}
	env.C_StringUtil.CreateAbbreviatedNumberFormatter = function()
		return { FormatNumber = function(_, n) return tostring(n) end }
	end
end

local function Boot(class, opts)
	opts = opts or {}
	local before = opts.before
	opts.before = function(env, K, ns)
		Formatter(env)
		env._form, env._points = MANA, 0
		env.UnitPowerType = function() return env._form, env._form == ENERGY and "ENERGY" or "MANA" end
		env.GetComboPoints = function(unit, target)
			assert(unit == "player" and target == "target", "combo points are read on the target")
			return env._points
		end
		if before then before(env, K, ns) end
	end
	local env, K, ns = R.New(class, opts)
	env._resolveRects = true
	local unregister = K.Events.Unregister
	K.Events.Unregister = function(owner, event)
		if env._owned[owner] then env._owned[owner][event] = nil end
		return unregister(owner, event)
	end
	env.RunTimers()
	return env, K, ns
end

local function Look(env, K, look)
	K.Options.Write("Crest", "look", look)
	env.RunTimers()
end

local function Listening(env, prefix)
	local found = {}
	for owner, events in pairs(env._owned) do
		if owner:sub(1, #prefix) == prefix then
			for event in pairs(events) do found[#found + 1] = owner .. " " .. event end
		end
	end
	table.sort(found)
	return found
end

-- The text a string shows, as the client answers it: SetFormattedText's arguments formatted.
local function Text(region)
	local last, formatted = region._lastText, region._state.FormattedText
	if last and last == formatted then return string.format(unpack(formatted, 1, formatted.n)) end
	return region:GetText()
end

-- Everything the hub draws or plays, walked as the client draws it: shown regions under shown frames, with their
-- animation groups.
local function Walk(frame, out)
	if not frame:IsVisible() then return out end
	out.frames[#out.frames + 1] = frame
	for _, group in ipairs(frame._groups or {}) do
		if group:IsPlaying() then out.playing[#out.playing + 1] = frame:GetObjectType() end
	end
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() then
			local kind = region:GetObjectType()
			if kind == "Texture" and region:GetAlpha() > 0 then
				out.textures[#out.textures + 1] = region
			elseif kind == "FontString" and (Text(region) or "") ~= "" and region:GetAlpha() > 0 then
				out.texts[#out.texts + 1] = region
			end
			for _, group in ipairs(region._groups or {}) do
				if group:IsPlaying() then out.playing[#out.playing + 1] = kind end
			end
		end
	end
	for _, child in ipairs({ frame:GetChildren() }) do Walk(child, out) end
	return out
end

local function Drawn(env, ns)
	return Slots.Engine(env, Walk, ns.Slab.hub, { frames = {}, textures = {}, texts = {}, playing = {} })
end

local function File(texture)
	return tostring(texture:GetTexture()):match("([^\\/]+)$") or ""
end

-- Where a readout stands on the crest, as a player reads it.
local function Side(ns, region)
	local x, y = Centre(region)
	local hx, hy = Centre(ns.Slab.hub)
	if y - hy > math.abs(x - hx) then return "top" end
	return x < hx and "left" or "right"
end

local function Readouts(env, ns)
	local shown, power = {}, ns.SlabPower.state.text
	for _, text in ipairs(Drawn(env, ns).texts) do
		if text ~= power then
			local side = Side(ns, text)
			assert(shown[side] == nil, "one readout per side, two at the " .. side)
			shown[side] = Text(text)
		end
	end
	return shown
end

-- AC2: nothing glows, flashes, pulses or plays, and nothing but the flat disc, the gauge and the numbers draws.
local function Flat(env, ns, what)
	local drawn = Drawn(env, ns)
	assert(#drawn.playing == 0, what .. ": nothing animates on the Light crest, got " .. table.concat(drawn.playing, ", "))
	for _, frame in ipairs(drawn.frames) do
		local kind = frame:GetObjectType()
		assert(not kind:find("Model"), what .. ": no model shows on the Light crest, got a " .. kind)
	end
	for _, texture in ipairs(drawn.textures) do
		assert(texture:GetBlendMode() ~= "ADD", what .. ": no additive texture on the Light crest, got " .. File(texture))
		assert(File(texture) == "Dot.png" or File(texture) == "Gauge.png", what .. ": only the flat disc and the power gauge draw, got " .. File(texture))
	end
	local power, numbers = ns.SlabPower.state.text, {}
	for _, text in ipairs(drawn.texts) do numbers[text] = true end
	for _, text in ipairs(ns.SlabLight.state.texts) do numbers[text] = nil end
	numbers[power] = nil
	assert(next(numbers) == nil, what .. ": no text but the power number and the readouts shows")
	local disc
	for _, texture in ipairs(drawn.textures) do disc = disc or File(texture) == "Dot.png" and texture end
	assert(disc, what .. ": the crest draws its disc")
	local r, g, b = disc:GetVertexColor()
	assert(r + g + b < 0.05, what .. ": the disc is dark")
end

local function Aura(pick, now)
	if pick.count then return { id = pick.count, count = 3 } end
	return { id = pick.time, start = now, duration = 10 }
end

local function Give(env, pick)
	local unit = pick.unit or "player"
	local aura = Aura(pick, env._now or 0)
	aura.harmful = unit == "target"
	Slots.Set(env, unit, { aura })
	env.RunTimers()
end

local function Clear(env)
	Slots.Set(env, "player", {})
	Slots.Set(env, "target", {})
	env.RunTimers()
end

-- Full is the default and builds nothing of Light's; Light then shows the flat crest at Minimal's size.
do
	local env, K, ns = Boot("DRUID", { trinket = true })
	local hub = ns.Slab.hub
	assert(K.Store.Module("Crest").look == "full", "the crest starts Full")
	assert(ns.SlabLight.state.frame == nil and ns.SlabPower.state.flat == nil, "Full builds no readout and no flat disc")
	assert(#Listening(env, "ActionBars.SlabLight") == 0, "Full registers no event for Light")
	assert(hub.glow:IsShown() and hub.ring:IsShown(), "Full draws the crest's own art")
	-- The positive control for the proc check below: at Full a slot's proc claims the hub for its burst.
	K.Options.Write("Medallions", "motion", "full")
	ns.Button.SetProc(ns.bars.bar1.buttons[1], true)
	assert(K.Effects.Holder("hub") ~= nil and K.Effects.LiveModels() > 0, "at Full a slot's proc claims the hub for its burst and plays its model")
	-- A burst still playing when Light is picked stops with its claim and its model.
	Look(env, K, "light")
	assert(K.Effects.Holder("hub") == nil and K.Effects.LiveModels() == 0, "picking Light stops the Full crest's burst, its claim and its model")
	ns.Button.SetProc(ns.bars.bar1.buttons[1], false)
	Look(env, K, "full")
	local stored = {}
	for _, key in ipairs(ns.CREST_PIECES) do stored[key] = ns.Stored(key) end
	local bar1, bar2 = ns.bars.bar1, ns.bars.bar2
	local function Gap() return Rect(bar2.buttons[1])[1] - Rect(bar1.buttons[12])[3] end
	local unit = K.Scale.Root():GetEffectiveScale()
	local gap0, w0 = Gap(), select(3, Centre(hub))

	Look(env, K, "light")
	assert(K.Store.Module("Crest").look == "light" and K.Store.Module("ActionBars").crest ~= false, "Light is kept as the crest's look with the Action Bars switch on")
	assert(hub:IsVisible() and math.abs(select(3, Centre(hub)) - w0 * MINIMAL) < px, "Light draws the crest at Minimal's 0.6")
	assert(math.abs((gap0 - Gap()) / unit - NARROWER) < 2 * px / unit, "Light narrows the gap by Minimal's 60 units")
	Flat(env, ns, "druid on Light")
	for _, key in ipairs(ns.CREST_PIECES) do
		assert(ns.Stored(key) == stored[key], "Light rewrites no per-piece switch, " .. key .. " changed")
		assert(key == "crestPower" or ns.Config(key) ~= true, "Light hides every crest piece but the power readout, " .. key .. " shows")
	end
	assert(ns.SlabPower.state.text:IsVisible(), "the centre number shows even with the crest's power readout switched off")

	-- The page keeps the choice, its placement and the number's format, and drops the pieces' rows and Power readout
	-- shows (Light always draws the number inside its outline) with a note why.
	local function Rows()
		local rows = {}
		for _, row in ipairs(K.Options.Get("Crest")) do
			if row.showWhen == nil or row.showWhen() then rows[row.key or row.label] = true end
		end
		return rows
	end
	local rows = Rows()
	assert(rows.look and rows.placement and rows.powerNumber, "Light keeps the choice, the placement and the number's format")
	assert(not rows.powerShows, "Light drops Power readout shows")
	assert(not rows.rail and not rows.centrepiece and not rows["show.crestRail"] and not rows["show.crestLeaves"], "Light drops the rail, centrepiece and per-piece rules")
	assert(rows[K.L["Light shows only your power and your class's main procs and stacks. Choose Full for every piece."]], "Light says why the pieces' rows are gone")

	-- Full brings every piece back as it was, and Light's readouts stop.
	Look(env, K, "full")
	assert(hub.glow:IsShown() and hub.ring:IsShown() and math.abs(select(3, Centre(hub)) - w0) < px and math.abs(Gap() - gap0) < px, "Full draws the full crest in its gap again")
	for _, key in ipairs(ns.CREST_PIECES) do
		assert(ns.Config(key) == (stored[key] ~= false), "Full shows " .. key .. " as its switch says")
	end
	assert(not ns.SlabLight.state.frame:IsShown() and not ns.SlabPower.state.flat:IsShown(), "Full hides the readouts and the flat disc")
	assert(#Listening(env, "ActionBars.SlabLight") == 0, "Full leaves Light listening to nothing: " .. table.concat(Listening(env, "ActionBars.SlabLight"), ", "))
	Give(env, PICKS.DRUID.left)
	assert(Readouts(env, ns).left == nil, "an Eclipse charge under Full draws no Light readout")
	Clear(env)

	-- In combat nothing changes and nothing protected runs; Light takes effect once combat ends.
	env.SetCombat(true)
	env._blocked = {}
	Look(env, K, "light")
	assert(#env._blocked == 0, "no protected call picking Light in combat: " .. table.concat(env._blocked, ", "))
	assert(hub.glow:IsShown() and math.abs(select(3, Centre(hub)) - w0) < px and not ns.crestHidden.crestLeaves, "in combat the crest keeps its full look, size and pieces")
	env.SetCombat(false)
	env.RunTimers()
	assert(not hub.glow:IsShown() and math.abs(select(3, Centre(hub)) - w0 * MINIMAL) < px and ns.crestHidden.crestLeaves, "after combat the Light crest shows")
	Flat(env, ns, "Light after combat")
	env.SetCombat(true)
	Look(env, K, "full")
	assert(not hub.glow:IsShown() and ns.crestHidden.crestLeaves, "Full picked in combat waits too")
	env.SetCombat(false)
	env.RunTimers()
	assert(hub.glow:IsShown() and not ns.crestHidden.crestLeaves, "after combat Full is back")

	-- A reload keeps Light.
	Look(env, K, "light")
	R.Clean(env, K)
	R.AB.CoreEnv.Logout(env)
	local again, K2, ns2 = Boot("DRUID", { trinket = true, saved = env.KstyleUIDB })
	assert(K2.Store.Module("Crest").look == "light", "Light comes back from a reload")
	assert(ns2.SlabLight.state.frame:IsShown() and math.abs(select(3, Centre(ns2.Slab.hub)) - w0 * MINIMAL) < px, "a reload at Light draws the readouts on the smaller crest")
	Flat(again, ns2, "Light after a reload")
	R.Clean(again, K2)
end

-- The druid's picks: Eclipse counts 1 to 4 on the left, Clearcasting's seconds on the right while it lasts, and combo
-- points on top only in Cat Form.
do
	local env, K, ns = Boot("DRUID")
	Look(env, K, "light")
	for n = 1, 4 do
		Slots.Set(env, "player", { { id = 408255, count = n } })
		env.RunTimers()
		assert(Readouts(env, ns).left == tostring(n), "Eclipse at " .. n .. " shows " .. n .. " on the left, got " .. tostring(Readouts(env, ns).left))
	end
	Slots.Set(env, "player", { { id = 408255, count = 4 }, { id = 16870, start = env._now or 0, duration = 15 } })
	env.RunTimers()
	local shown = Readouts(env, ns)
	assert(shown.left == "4" and shown.right == "15", "Clearcasting shows its 15 seconds on the right beside Eclipse, got " .. tostring(shown.right))
	Slots.Set(env, "player", { { id = 408255, count = 4 } })
	env.RunTimers()
	assert(Readouts(env, ns).right == nil, "a consumed Clearcasting clears the right")
	env._points = 3
	env.FireEvent("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
	assert(Readouts(env, ns).top == nil, "combo points stay off the crest outside Cat Form")
	env._form = ENERGY
	env.FireEvent("UNIT_DISPLAYPOWER", "player")
	assert(Readouts(env, ns).top == "3", "in Cat Form the combo points show on top")
	env._points = 0
	env.FireEvent("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
	assert(Readouts(env, ns).top == nil, "no combo points clears the top")
	Clear(env)
	assert(next(Readouts(env, ns)) == nil, "with no aura the druid's readouts are empty")
	R.Clean(env, K)
end

-- Every class: each pick shows at its side and clears when its aura goes; nothing else draws; the crest stays flat
-- through a target, combat, a level-up and a slot's proc.
for _, class in ipairs(CLASSES) do
	local env, K, ns = Boot(class)
	Look(env, K, "light")
	local picks = PICKS[class]
	for _, side in ipairs(SIDES) do
		local pick = picks[side]
		if pick and pick.combo then
			if class == "DRUID" then
				env._form = ENERGY
				env.FireEvent("UNIT_DISPLAYPOWER", "player")
			end
			env._points = 4
			env.FireEvent("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
			assert(Readouts(env, ns)[side] == "4", class .. ": combo points show at the " .. side)
			env._points = 0
			env.FireEvent("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
		elseif pick then
			Give(env, pick)
			local shown = Readouts(env, ns)
			local want = pick.count and "3" or "10"
			assert(shown[side] == want, class .. ": " .. (pick.count or pick.time) .. " shows " .. want .. " at the " .. side .. ", got " .. tostring(shown[side]))
			for _, other in ipairs(SIDES) do
				assert(other == side or shown[other] == nil, class .. ": " .. (pick.count or pick.time) .. " draws nothing at the " .. other)
			end
			Clear(env)
		end
		assert(Readouts(env, ns)[side] == nil, class .. ": the " .. side .. " is empty without its aura")
	end
	local all = {}
	for _, side in ipairs(SIDES) do
		local pick = picks[side]
		if pick and not pick.combo then
			local aura = Aura(pick, env._now or 0)
			aura.harmful = pick.unit == "target"
			all[pick.unit or "player"] = all[pick.unit or "player"] or {}
			table.insert(all[pick.unit or "player"], aura)
		end
	end
	env.SetTarget(true)
	Slots.Set(env, "player", all.player)
	Slots.Set(env, "target", all.target)
	K.Options.Write("Medallions", "motion", "full")
	env.SetCombat(true)
	env.FireEvent("PLAYER_LEVEL_UP", 12)
	ns.Button.SetProc(ns.bars.bar1.buttons[1], true)
	assert(K.Effects.Holder("hub") == nil, class .. ": no proc model, burst or level-up rays claim the Light crest")
	env.RunTimers()
	Flat(env, ns, class .. " in combat after a level-up and a proc")
	ns.Button.SetProc(ns.bars.bar1.buttons[1], false)
	env.SetCombat(false)
	env.SetTarget(false)
	Clear(env)
	R.Clean(env, K)
end

-- A profile switched in combat takes its own look once combat ends, pieces included, with no timed piece rule to
-- recompute them.
do
	local env, K, ns = Boot("DRUID")
	local hub, light = ns.Slab.hub, K.Store.ProfileName()
	assert(K.Store.CopyProfile(light, "Plain") and K.Store.SetProfile("Plain"))
	env.RunTimers()
	assert(K.Store.SetProfile(light))
	Look(env, K, "light")
	env.SetCombat(true)
	assert(K.Store.SetProfile("Plain"))
	env.SetCombat(false)
	env.RunTimers()
	assert(K.Store.Module("Crest").look == "full", "the other profile is Full")
	assert(hub.glow:IsShown() and not ns.crestHidden.crestLeaves and ns.Config("crestLeaves") == true, "a Full profile picked in combat brings the crest's art and pieces back after combat")
	env.SetCombat(true)
	assert(K.Store.SetProfile(light))
	env.SetCombat(false)
	env.RunTimers()
	assert(not hub.glow:IsShown() and ns.crestHidden.crestLeaves, "a Light profile picked in combat flattens the crest after combat")
	Flat(env, ns, "a Light profile picked in combat")
	R.Clean(env, K)
end

-- With bar 2 off the crest stands alone and the two-bar slab refresh returns early, so each look and profile change
-- reaches the crest itself, in and out of combat.
do
	local env, K, ns = Boot("DRUID", { saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { bar2 = { enabled = false } } } } } })
	local hub, full = ns.Slab.hub, K.Store.ProfileName()
	assert(ns.bars.bar2 == nil and hub:IsVisible() and hub.glow:IsShown(), "with bar 2 off the Full crest shows")
	local function Is(look, what)
		env.RunTimers()
		if look == "light" then
			assert(not hub.glow:IsShown() and ns.SlabLight.state.frame and ns.SlabLight.state.frame:IsShown(), what .. ": the lone crest is Light")
			Flat(env, ns, what)
		else
			assert(hub.glow:IsShown() and not (ns.SlabLight.state.frame and ns.SlabLight.state.frame:IsShown()), what .. ": the lone crest is Full")
		end
	end
	Look(env, K, "light")
	Is("light", "Light picked")
	Look(env, K, "full")
	Is("full", "Full picked")
	env.SetCombat(true)
	Look(env, K, "light")
	Is("full", "Light picked in combat")
	env.SetCombat(false)
	Is("light", "Light picked in combat, after combat")
	assert(K.Store.CopyProfile(full, "Lit") and K.Store.SetProfile(full))
	Look(env, K, "full")
	Is("full", "Full again")
	assert(K.Store.SetProfile("Lit"))
	Is("light", "a Light profile")
	assert(K.Store.SetProfile(full))
	Is("full", "back to the Full profile")
	R.Clean(env, K)
end

-- Crest shows Your target paints the crest's own art, which Light hides: on Light the row is gone and the crest follows
-- no target, and Full follows it again.
do
	local env, K = Boot("DRUID")
	local function Following()
		return (env._owned["ActionBars.Slab"] or {}).UNIT_LEVEL ~= nil
	end
	local function Row()
		for _, row in ipairs(K.Options.Get("Crest")) do
			if row.key == "face" then return row.showWhen == nil or row.showWhen() end
		end
	end
	K.Options.Write("Crest", "face", "target")
	env.RunTimers()
	assert(Row() and Following(), "at Full, Crest shows Your target is offered and follows the target's level")
	Look(env, K, "light")
	assert(not Row() and not Following(), "on Light the Crest shows row is gone and the crest follows no target")
	Look(env, K, "full")
	assert(Row() and Following() and K.Store.Module("Crest").face == "target", "back on Full, Your target is kept and followed again")
	R.Clean(env, K)
end

-- The Crest page follows the saved look, also between profiles while Action Bars is off and the crest paints nothing.
do
	local env, K = Boot("DRUID")
	local full = K.Store.ProfileName()
	local function Shows(key)
		for _, row in ipairs(K.Options.Get("Crest")) do
			if (row.key or row.label) == key then return row.showWhen == nil or row.showWhen() end
		end
	end
	local NOTE = K.L["Light shows only your power and your class's main procs and stacks. Choose Full for every piece."]
	K.Options.Write("ActionBars", "enabled", false)
	env.RunTimers()
	assert(K.Store.CopyProfile(full, "Off and Light") and K.Store.SetProfile("Off and Light"))
	K.Options.Write("Crest", "look", "light")
	env.RunTimers()
	assert(K.Store.SetProfile(full))
	env.RunTimers()
	assert(Shows("face") and not Shows(NOTE), "a Full profile with Action Bars off offers Full's rows")
	assert(K.Store.SetProfile("Off and Light"))
	env.RunTimers()
	assert(Shows(NOTE) and not Shows("face"), "a Light profile with Action Bars off offers Light's rows")
	R.Clean(env, K)
end

-- Combat's sweep over the slab stops when Light takes over at the end of combat.
do
	local env, K, ns = Boot("DRUID")
	K.Options.Write("Medallions", "motion", "full")
	local function Sweeping()
		for _, sweep in ipairs(ns.Slab.frame.sweeps) do
			if sweep.anim:IsPlaying() or sweep:GetAlpha() > 0 then return true end
		end
		return false
	end
	env.SetCombat(true)
	assert(Sweeping(), "at Full combat starts the slab's sweep")
	Look(env, K, "light")
	env.SetCombat(false)
	assert(ns.Slab.Flat() and not Sweeping(), "Light taking over at the end of combat stops the sweep")
	R.Clean(env, K)
end

-- Light always draws the centre number inside a static outline in the class colour; a saved Power readout shows of
-- Line stays for Full.
do
	local env, K, ns = Boot("DRUID")
	local power = ns.SlabPower.state
	K.Options.Write("ActionBars", "crestPower", true)
	K.Options.Write("Crest", "powerShows", "line")
	env.RunTimers()
	assert(power.bar:IsVisible() and not power.text:IsVisible(), "Full with Line shows the line and no number")
	Look(env, K, "light")
	assert(power.text:IsVisible() and not power.bar:IsVisible(), "Light shows the number and no power line, whatever Power readout shows says")
	assert(power.edge:IsVisible(), "Light draws its outline")
	local r, g, b = power.edge:GetVertexColor()
	local cr, cg, cb = ns.Slab.ClassRGB()
	assert(math.abs(r - cr) + math.abs(g - cg) + math.abs(b - cb) < 0.01, "Light's outline is the class colour")
	Look(env, K, "full")
	assert(K.Store.Module("Crest").powerShows == "line" and power.bar:IsVisible() and not power.text:IsVisible(), "Full keeps Line")
	R.Clean(env, K)
end

-- A hidden free crest handles no combo point events, and shows the current points when it shows again.
do
	local env, K, ns = Boot("ROGUE")
	Look(env, K, "light")
	K.Options.Write("Crest", "placement", "free")
	env.RunTimers()
	assert(#Listening(env, "ActionBars.SlabLight") > 0, "the shown Light crest listens for combo points")
	K.Layout.Set("actionbars.crest", "shown", "never")
	env.RunTimers()
	assert(#Listening(env, "ActionBars.SlabLight") == 0, "a hidden crest listens to nothing: " .. table.concat(Listening(env, "ActionBars.SlabLight"), ", "))
	env._points = 3
	env.SetTarget(true)
	K.Layout.Set("actionbars.crest", "shown", "always")
	env.RunTimers()
	assert(Readouts(env, ns).left == "3", "the crest shown again draws the points it missed, got " .. tostring(Readouts(env, ns).left))
	env.SetTarget(false)
	R.Clean(env, K)
end

-- A readout that fails to build is reported and left out: the crest stays flat with its number, and later shows build
-- nothing more.
do
	local env, K, ns = Boot("MAGE")
	local feed, fed = ns.SlabMedals.Feed, 0
	ns.SlabMedals.Feed = function(...)
		if debug.getinfo(2, "S").source:find("SlabLight.lua", 1, true) then
			fed = fed + 1
			if fed == 2 then error("injected readout failure") end
		end
		return feed(...)
	end
	Look(env, K, "light")
	assert(fed == 2 and ns.SlabLight.state.failed and ns.SlabLight.state.frame == nil, "the failed build stops at the second readout")
	assert(K.Store.Data().devlog[#K.Store.Data().devlog].message:find("injected readout failure", 1, true), "the failure is reported")
	assert(#Listening(env, "ActionBars.SlabLight") == 0, "a failed build listens to nothing")
	Flat(env, ns, "Light after a failed readout")
	assert(ns.SlabPower.state.text:IsVisible(), "the power number still shows")
	Look(env, K, "full")
	Look(env, K, "light")
	assert(fed == 2, "later shows build no readout again")
	ns.SlabMedals.Feed = feed
	R.Clean(env, K)
end

-- Aura data can turn secret before combat lockdown: the readouts wait to be built, and their feed waits to stop, until
-- auras read again.
do
	local env, K, ns = Boot("MAGE", { secret = true })
	Look(env, K, "light")
	assert(ns.SlabLight.state.frame == nil, "no readout is built while auras are secret")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(ns.SlabLight.state.frame and ns.SlabLight.state.frame:IsShown(), "the readouts build once auras read again")
	Give(env, PICKS.MAGE.top)
	assert(Readouts(env, ns).top == "3", "and Fingers of Frost shows its charges")
	env._aurasSecret = true
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	Look(env, K, "full")
	assert(#Listening(env, "ActionBars.SlabLight.Wait") > 0, "Full while auras are secret waits to stop the readouts' feed")
	env._aurasSecret = false
	env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
	env.RunTimers()
	assert(#Listening(env, "ActionBars.SlabLight") == 0, "once auras read again the feed stops and Light listens to nothing")
	R.Clean(env, K)
end

-- Seat the crest sizes the crest art, and the crest's travel button covers that art (Travel.lua, Widgets.Cover). Light
-- hides the art and draws no crest to seat, so the row hides there and the saved seat leaves the travel button at the
-- seated size Light gives it by default: a hidden row must not move what a player clicks. The client settles no
-- rect for a texture resized while hidden (GetRect may return nothing, SimpleScriptRegionAPIDocumentation.lua; Blizzard
-- reads a rect only once IsRectValid is true, Blizzard_LegacyRewardTrack.lua:107-111, at 9dc84f0), so Seat the crest
-- had no click a player could rely on under Light (round 7 trace). At Full the same write resizes the button.
do
	local env, K, ns = Boot("MAGE")
	local function Width()
		local travel = assert(ns.Travel.crest, "the crest's travel button is built")
		assert(travel:IsShown(), "the travel button covers the crest")
		local _, _, width = travel:GetRect()
		return width * travel:GetEffectiveScale()
	end
	local function Seat(on)
		K.Options.Write("ActionBars", "seatedCrest", on)
		env.RunTimers()
	end
	local function Listed()
		local row = assert(K.Options.Row("ActionBars", "seatedCrest"))
		return row.showWhen == nil or row.showWhen(K.Store.Module("ActionBars")) == true
	end
	local seated = Width()
	Seat(false)
	local open = Width()
	Seat(true)
	assert(open > seated + 1 and Listed(), "positive control: at Full Seat the crest is listed and resizes the travel button with the crest, " .. seated .. " to " .. open)
	Look(env, K, "light")
	local light = Width()
	Seat(false)
	local unseated = Width()
	Seat(true)
	assert(math.abs(unseated - light) < 0.01, "on Light, Seat the crest off resizes the travel button over the crest Light hides, " .. light .. " to " .. unseated)
	assert(not Listed(), "on Light the Seat the crest row is listed, though Light draws no crest to seat")
	R.Clean(env, K)
end

print("ok")
