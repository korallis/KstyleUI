-- test-setup-collisions.lua: every preset (DPS, Tank, Healer) resolves to element rects, the right rail's story slot and the quest card's column beside it at 16:9, 16:10, 21:9, 32:9 and the owner's 2383 x 1540 on the canvas the shipped Interface size gives (Layouts.HEIGHT), every bar 1 to 6 placed, with nothing off screen and nothing overlapping, each element at the full footprint it draws: a reserve never hides part of its element (the boss stack once reserved one card of five), the tooltip anchor lies on no card (it once covered the readout and the menu you hover), the boss column's footprint covers its cards and their aura room from the live unit frames, and the live aura rows at 0 to 40 buffs beside 12 debuffs fit the footprint their preset plans and overlap nothing.
local CoreEnv = dofile("Tools/regression/core_env.lua")

local env, K = CoreEnv.New({ fit = true })
CoreEnv.Boot(env)
K.Store.Module("DataBars").strip = { placement = "rail" }
local Layouts = K.Setup.Layouts

local HEIGHT = Layouts.HEIGHT
local ASPECTS = { { "16:9", 16 / 9 }, { "16:10", 16 / 10 }, { "21:9", 21 / 9 }, { "the owner's 2383 x 1540", 2383 / 1540 }, { "32:9", 32 / 9 } }

-- Pairs that never show together or sit inside each other on purpose; everything else must stay apart.
local function apart(a, c)
	local pair = { [a] = true, [c] = true }
	if pair["medallions.hub"] and (pair["databars.xp"] or pair["databars.strip:docked"]) then
		return false
	end
	a, c = a:gsub(":%a+$", ""), c:gsub(":%a+$", "")
	if a == c then
		return false
	end
	pair = { [a] = true, [c] = true }
	if pair["groupframes.raid"] and (pair["groupframes.party"] or pair["skins.guide"]) then
		return false
	end
	if Layouts.Dock(a) == c or Layouts.Dock(c) == a then
		return false
	end
	return true
end

local function overlap(r, s)
	return r[1] < s[3] and s[1] < r[3] and r[2] < s[4] and s[2] < r[4]
end

-- The story slot stays free on the right rail under the map and the aura rows: it overlaps no element, and the damage
-- card and the readout stand clear under it.
local function Story(name, width)
	local slot = assert(Layouts.Slot(name), name .. " has a story slot")
	return { Layouts.Rect(slot, slot, width, HEIGHT) }
end

-- The quest card's column a rail gap left of the story slot (KSTY-33) and the guide card in the top left corner above
-- the party frames keep clear of everything too; the guide shares its corner with the raid frames.
local function Quests(name, width, part)
	local column = Layouts.Story(name, HEIGHT, true, width)[part or "quests"]
	return { Layouts.Rect(column, column, width, HEIGHT) }
end

-- Match live Layout.Place: snap each size first, then align its anchored bottom-left to the pixel grid.
local function PhysicalRects(name, width, height, user, enabled)
	width = K.Scale.CanvasWidth(width, height)
	local rh = 1080 / user
	local k = height / rh
	local rw = width / k
	-- The Medallions sizes are the ones Fits plans: styled slabs, grouped bars and the player's power reserve.
	local state = Layouts.PrepareFits(name, width, height, enabled or Layouts.Enabled(name), nil)
	local positions = state.layout
	local rects, keys = {}, {}
	local function add(key, w, h, position, offsetX, offsetY)
		local fx = position.anchor:find("LEFT") and 0 or position.anchor:find("RIGHT") and 1 or 0.5
		local fy = position.anchor:find("BOTTOM") and 0 or position.anchor:find("TOP") and 1 or 0.5
		w, h = math.max(1, math.floor(w * k + 0.5)), math.max(1, math.floor(h * k + 0.5))
		local l = math.floor(width * fx + position.x * k - w * fx + 0.5) + (offsetX or 0) * k
		local b = math.floor(height * fy + position.y * k - h * fy + 0.5) + (offsetY or 0) * k
		rects[key] = { l, b, l + w, b + h }
		keys[#keys + 1] = key
	end
	for i, element in ipairs(Layouts.ELEMENTS) do
		if (enabled and enabled[element.key] ~= false) or (not enabled and Layouts.Shown(name, element.key) ~= false) then
			local size = state.sizes[i]
			add(element.key, size[1], size[2], positions[element.key], size[3], size[4])
			local medal = Layouts.MEDALLIONS_MEDALS[element.key]
			if medal then
				-- The medallion's square, centred on the frame's outer edge, two units in.
				local r, d = rects[element.key], math.floor(medal.d * k + 0.5)
				local cx = medal.side < 0 and r[1] + 2 * k or r[3] - 2 * k
				local cy = r[2] + (r[4] - r[2]) / 2 - (size[4] or 0) * k / 2
				local l, b = math.floor(cx - d / 2 + 0.5), math.floor(cy - d / 2 + 0.5)
				rects[element.key .. ":medal"] = { l, b, l + d, b + d }
				keys[#keys + 1] = element.key .. ":medal"
			end
		end
	end
	local bar = positions["actionbars.bar1"]
	if state.slab and bar and (rects["actionbars.bar1"] or rects["actionbars.bar2"]) then
		-- The hub's ring over the slab's centre; the experience track and the docked readout may pass under it.
		local ring = math.max(1, math.floor(Layouts.MEDALLIONS_RING * k + 0.5))
		local l, b = math.floor(width / 2 - ring / 2 + 0.5), math.floor((bar.y + state.groupHeight) * k - ring / 2 + 0.5)
		rects["medallions.hub"] = { l, b, l + ring, b + ring }
		keys[#keys + 1] = "medallions.hub"
		local dock = rects["databars.strip"] and Layouts.DataBarDock(name, K.Scale.AspectClass(width, height))
		local at = positions["databars.strip"]
		if dock and at.anchor == dock.anchor and at.x == dock.x and at.y == dock.y then
			rects["databars.strip:docked"], rects["databars.strip"] = rects["databars.strip"], nil
			for i, key in ipairs(keys) do
				if key == "databars.strip" then keys[i] = "databars.strip:docked" end
			end
		end
	end
	local story = Layouts.Story(name, rh, true, rw)
	for _, card in ipairs({ story.guide, story.quests }) do
		add(card.key, card.width, card.height, card)
		if card.height < Layouts.STORY_FLOOR then
			rects[card.key][4] = rects[card.key][2]
		end
	end
	return rects, keys
end

local function PhysicalFit(name, width, height, user, enabled)
	local rects, keys = PhysicalRects(name, width, height, user, enabled)
	for i, key in ipairs(keys) do
		local r = rects[key]
		if r[1] < 0 or r[2] < 0 or r[3] > width or r[4] > height or r[3] <= r[1] or r[4] <= r[2] then
			return false, key .. " leaves the screen or has no area"
		end
		for j = i + 1, #keys do
			local other = keys[j]
			local s = rects[other]
			if overlap(r, s) and apart(key, other) then
				local pair = { [key] = true, [other] = true }
				local sharedDockEdge = pair["databars.micro"] and pair["databars.bags"]
				if not sharedDockEdge or math.min(r[4], s[4]) - math.max(r[2], s[2]) > 1 then
					return false, key .. " overlaps " .. other
				end
			end
		end
	end
	return true
end

local SCREENS = {
	{ 1280, 720 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 },
	{ 5120, 1440 }, { 3840, 1080 }, { 3840, 2160 }, { 2383, 1540 }, { 3456, 2234 },
}
local REQUESTS = { 0.6, 16 / 19, 1.5 }
local function Profile(name, requested, bar3, threat)
	local profile = { Appearance = { uiScale = requested }, Layout = { preset = name } }
	for _, element in ipairs(Layouts.ELEMENTS) do
		profile[element.module] = { enabled = true }
	end
	for _, entry in ipairs(Layouts.Settings(name)) do
		local node = profile[entry.module]
		local parts = {}
		for part in entry.key:gmatch("[^.]+") do parts[#parts + 1] = part end
		for i = 1, #parts - 1 do
			node[parts[i]] = node[parts[i]] or {}
			node = node[parts[i]]
		end
		node[parts[#parts]] = entry.value
	end
	profile.UnitFrames.player = { enabled = true, style = "column", castbar = true }
	profile.UnitFrames.target = { enabled = true, style = "column", castbar = true }
	profile.ActionBars.consumables = { enabled = false }
	profile.DataBars.strip = { placement = "rail" }
	profile.ActionBars.bar3.enabled = bar3 == true
	if threat ~= nil then profile.Meters.threat.shown = threat end
	return profile
end
local capped = 0
for _, mode in ipairs({ { bar3 = false }, { bar3 = true }, { bar3 = false, threat = true } }) do
	local bar3, threat = mode.bar3, mode.threat
	for _, screen in ipairs(SCREENS) do
		local width, height = screen[1], screen[2]
		local record = { string.format("fit cap %dx%d bar3=%s threat=%s:", width, height, tostring(bar3), tostring(threat)) }
		for _, name in ipairs(Layouts.Names()) do
			local enabled = Layouts.Enabled(name)
			enabled["consumables.bar"] = false
			enabled["actionbars.bar3"] = bar3
			if threat ~= nil then enabled["meters.threat"] = threat end
			local cap = Layouts.ScaleLimit(K.Scale.CanvasWidth(width, height), height, name, enabled)
			local label = string.format("%s at %dx%d, bar3 %s", name, width, height, tostring(bar3))
			assert(cap >= K.Scale.DEFAULT_USER_SCALE and cap <= K.Scale.MAX_USER_SCALE, label .. ": cap is in the supported range")
			assert(Layouts.Fits(name, K.Scale.CanvasWidth(width, height), height, K.Scale.DEFAULT_USER_SCALE, enabled), label .. ": the shipped default fits live placement")
			assert(Layouts.Fits(name, K.Scale.CanvasWidth(width, height), height, cap, enabled), label .. ": cap fits the snapped footprints")
			local measured, why = PhysicalFit(name, width, height, cap, enabled)
			assert(measured, label .. ": " .. tostring(why) .. "; keep the independent snapped footprints apart")
			if cap < K.Scale.MAX_USER_SCALE then
				assert(not Layouts.Fits(name, K.Scale.CanvasWidth(width, height), height, cap + 1e-6, enabled), label .. ": binary search reaches the fit boundary")
				for step = 1, 32 do
					local larger = cap + (K.Scale.MAX_USER_SCALE - cap) * step / 32
					assert(not PhysicalFit(name, width, height, larger, enabled), label .. ": no larger sampled scale fits")
				end
			end
			for _, requested in ipairs(REQUESTS) do
				local moved = { anchor = "BOTTOMLEFT", x = 91, y = 77, width = 401, height = 263 }
				local menv, MK = CoreEnv.New({
					width = width, height = height, fit = true,
					saved = {
						version = K.Store.DB_VERSION,
						account = { setupSeen = true },
						profiles = { Default = Profile(name, requested, bar3, threat) },
						layouts = { Default = { ["chat.main"] = CoreEnv.DeepCopy(moved) } },
					},
				})
				CoreEnv.Boot(menv)
				local applied = MK.Scale.AppliedUserScale()
				local expected = math.min(requested, cap)
				local where = label .. " requested " .. requested
				local active = MK.Setup.Layouts.Enabled(name, MK.Store.Profile())
				assert(CoreEnv.DeepEqual(active, enabled), where .. ": the profile snapshot matches the independently selected switches")
				assert(math.abs(MK.Scale.MaxUserScale() - cap) < 1e-9, where .. ": service uses the preset cap")
				assert(math.abs(applied - expected) < 1e-9, where .. ": service applies the capped size")
				assert(MK.Scale.UserScale() == requested and MK.Appearance.Get("uiScale") == requested, where .. ": the request remains saved and readable")
				assert(CoreEnv.DeepEqual(MK.Store.Layout()["chat.main"], moved), where .. ": moved elements are unchanged")
				assert(math.abs(MK.Scale.Root():GetEffectiveScale() * 1080 / 768 - applied) < 1e-9, where .. ": applied size drives the root")
				local fits, failure = PhysicalFit(name, width, height, applied, enabled)
				assert(fits, where .. ": " .. tostring(failure))
				assert(Layouts.Fits(name, K.Scale.CanvasWidth(width, height), height, applied, enabled), where .. ": predicate agrees with the independent rects")
				assert(#menv._errors == 0, tostring(menv._errors[1]))
				capped = capped + 1
			end
			local fitsAbove, binding = PhysicalFit(name, width, height, cap + 1e-6, enabled)
			assert(not fitsAbove, label .. ": the independent model finds the binding at the boundary")
			record[#record + 1] = string.format("%s %.9f (%s)", name, cap, binding)
		end
		print(table.concat(record, " "))
	end
end

-- Tank's threat card docks beside the damage card at the 180-unit slot width (KstyleUI_Meters/Threat.lua), so Tank fits
-- the MacBook and 3:2 screens at the size DPS does; a 250-unit plan once capped it at 0.80 at 2383 x 1540.
for _, screen in ipairs({ { 3456, 2234 }, { 3024, 1964 }, { 2560, 1600 }, { 2383, 1540 }, { 1920, 1200 } }) do
	local dps = Layouts.ScaleLimit(screen[1], screen[2], "DPS")
	local tank = Layouts.ScaleLimit(screen[1], screen[2], "Tank")
	assert(math.abs(tank - dps) < 1e-9, string.format("Tank with both meter cards caps at %.4f at %dx%d, under DPS's %.4f", tank, screen[1], screen[2], dps))
end

-- The second data bar's spare slot clears the target's medallion on small, MacBook and 3:2 screens, so turning the bar
-- on never shrinks the HUD there, and the shipped size fits.
for _, screen in ipairs({ { 2383, 1540 }, { 2642, 1651 }, { 1366, 768 } }) do
	for _, name in ipairs(Layouts.Names()) do
		local enabled = Layouts.Enabled(name)
		local without = Layouts.ScaleLimit(screen[1], screen[2], name, enabled)
		enabled["databars.strip2"] = true
		local with = Layouts.ScaleLimit(screen[1], screen[2], name, enabled)
		local label = string.format("%s at %dx%d", name, screen[1], screen[2])
		assert(math.abs(with - without) < 1e-9, label .. ": the second data bar shrinks the HUD from " .. without .. " to " .. with)
		assert(without >= K.Scale.DEFAULT_USER_SCALE, label .. ": caps at " .. without .. ", under the shipped size")
	end
end

-- The boss cards hang their debuff row left of the column (the aura room the layouts reserve), so Fits counts it: the
-- tooltip anchor 40 units left of the cards meets the row; clear of the row it fits.
do
	local positions = Layouts.Positions("DPS", "medallions", "16:9")
	local base, boss = Layouts.Element("unitframes.boss"), positions["unitframes.boss"]
	local cards = Layouts.Style("DPS", "unitframes.boss").width
	local enabled = Layouts.Enabled("DPS")
	enabled["consumables.bar"] = false
	positions["tooltips.anchor"] = { anchor = "BOTTOMRIGHT", x = boss.x - cards - 40, y = boss.y + 100 }
	assert(not Layouts.Fits("DPS", 1920, 1080, K.Scale.DEFAULT_USER_SCALE, enabled, positions), "an element in the boss debuff row's room collides")
	positions["tooltips.anchor"].x = boss.x - cards - (base.reserve[1] - base.width) - 4
	assert(Layouts.Fits("DPS", 1920, 1080, K.Scale.DEFAULT_USER_SCALE, enabled, positions), "clear of the debuff row it fits")
end

-- The boss frames tighten the Healer cap at 1080p; compare enabled sets on either side of that boundary.
do
	local enabled = Layouts.Enabled("Healer")
	enabled["unitframes.boss"] = false
	assert(Layouts.Fits("Healer", 1920, 1080, 0.9685, enabled), "hidden boss frames must not collide at a size above their own cap")
	assert(not Layouts.Fits("Healer", 1920, 1080, 0.9685), "the same frames count when the player shows them")
	assert(Layouts.ScaleLimit(1920, 1080, "Healer") < Layouts.ScaleLimit(1920, 1080, "Healer", enabled), "the cache distinguishes enabled-element sets")
end

do
	local profile = Profile("Tank", 1.5)
	local active = Layouts.Enabled("Tank", profile)
	assert(active["unitframes.focus"] and active["unitframes.boss"] and active["meters.threat"], "enabled situational frames always count, without querying their current visibility")
	profile.UnitFrames.focus = { enabled = false }
	profile.DataBars.micro = { enabled = true, shown = false }
	profile.QoL.lootFeed = false
	profile.Meters.enabled = false
	active = Layouts.Enabled("Tank", profile)
	assert(not active["unitframes.focus"] and not active["databars.micro"] and not active["qol.lootfeed"], "each explicit element switch is honored")
	assert(not active["meters.damage"] and not active["meters.threat"] and not active["meters.swing"], "a disabled module excludes all its elements")
	profile.UnitFrames.target.style = "plate"
	active = Layouts.Enabled("Tank", profile)
	assert(active["unitframes.castbar.target"], "a configured separate target cast bar counts even though the preset draws it inline")
	profile.DataBars.strip = { second = true }
	assert(Layouts.Enabled("Tank", profile)["databars.strip2"], "Show a second data bar (strip.second) counts the second bar")
end

-- Exercise live resizing when the shown boss frames tighten the cap.
do
	local function Boss(requested, shown)
		local profile = Profile("Healer", requested)
		profile.UnitFrames.boss.enabled = shown
		return profile
	end
	local menv, MK = CoreEnv.New({
		width = 1920, height = 1080, fit = true,
		saved = { version = K.Store.DB_VERSION, account = { setupSeen = true }, profiles = {
			Default = Boss(1.5, false), WithBoss = Boss(1.5, true), Small = Boss(0.7, true),
		} },
	})
	local defaults = Boss(1.5, false).UnitFrames
	defaults.enabled = nil
	MK.Modules.Register(CoreEnv.Module("UnitFrames", { defaults = defaults }))
	CoreEnv.Boot(menv)
	local root = MK.Scale.Root()
	local setScale, resized = root.SetScale, 0
	root.SetScale = function(self, value)
		assert(not menv.InCombatLockdown(), "the clamp must never resize protected descendants during combat")
		resized = resized + 1
		return setScale(self, value)
	end
	local off = MK.Scale.AppliedUserScale()
	menv._printed = {}
	MK.Options.Write("UnitFrames", "boss.enabled", true)
	local on = MK.Scale.AppliedUserScale()
	assert(on < off and resized == 1, "showing colliding boss frames recomputes the cap and resizes once")
	assert(#menv._printed == 1 and CoreEnv.Printed(menv, "to keep enabled elements on screen and apart"), "one line explains the resize")
	assert(CoreEnv.Printed(menv, string.format("%.1f%%", on * 100)), "the explanation names the new size")
	assert(MK.Scale.UserScale() == 1.5 and MK.Appearance.Get("uiScale") == 1.5, "showing boss frames preserves the saved request")
	MK.Options.Write("UnitFrames", "boss.enabled", true)
	assert(resized == 1 and #menv._printed == 1, "a duplicate show neither resizes nor prints")
	MK.Options.Write("UnitFrames", "boss.enabled", false)
	assert(math.abs(MK.Scale.AppliedUserScale() - off) < 1e-9, "hiding them restores the larger saved size up to its cap")
	assert(#menv._printed == 1, "growing after a hide needs no warning")
	menv._printed, resized = {}, 0
	menv.SetCombat(true)
	MK.Options.Write("UnitFrames", "boss.enabled", true)
	assert(MK.Scale.AppliedUserScale() == off and resized == 0 and #menv._printed == 0, "showing in combat leaves the root and messages unchanged")
	menv.FireEvent("PLAYER_REGEN_ENABLED")
	assert(resized == 0, "a regen event while still locked cannot flush the clamp")
	menv.SetCombat(false)
	assert(math.abs(MK.Scale.AppliedUserScale() - on) < 1e-9 and resized == 1 and #menv._printed == 1, "after combat the pending clamp resizes and explains it once")
	MK.Options.Write("UnitFrames", "boss.enabled", false)
	menv.SetCombat(true)
	MK.Options.Write("UnitFrames", "boss.enabled", true)
	MK.Options.Write("UnitFrames", "boss.enabled", false)
	menv._printed, resized = {}, 0
	menv.SetCombat(false)
	assert(MK.Scale.AppliedUserScale() == off and resized == 0 and #menv._printed == 0, "a show reverted during combat causes no resize or stale warning")
	MK.Options.Write("UnitFrames", "boss.enabled", true)
	MK.Modules.Disable("UnitFrames")
	assert(MK.Scale.AppliedUserScale() == off, "direct module disable recomputes the active set")
	menv._printed = {}
	MK.Modules.Enable("UnitFrames")
	assert(MK.Scale.AppliedUserScale() == on and #menv._printed == 1, "direct module enable reapplies the clamp and one explanation")
	MK.Modules.Disable("UnitFrames")
	menv.SetCombat(true)
	menv._printed, resized = {}, 0
	MK.Options.Write("UnitFrames", "enabled", true)
	assert(MK.Scale.AppliedUserScale() == off and resized == 0 and #menv._printed == 0, "module enable and its clamp both wait for combat")
	menv.SetCombat(false)
	assert(MK.Scale.AppliedUserScale() == on and resized == 1 and #menv._printed == 1, "the module-start and scale queues do not duplicate the post-combat clamp")
	MK.Options.Write("UnitFrames", "boss.enabled", false)
	menv._printed = {}
	MK.Store.SetProfile("WithBoss")
	assert(MK.Scale.AppliedUserScale() == on and #menv._printed == 1, "switching to a profile with the boss frames shown recomputes the cap")
	MK.Store.SetProfile("Default")
	menv._printed = {}
	MK.Store.SetProfile("Small")
	assert(MK.Scale.UserScale() == 0.7 and MK.Scale.AppliedUserScale() == 0.7, "profile changes apply the new request before the cap")
	assert(#menv._printed == 0, "a smaller profile request does not print a stale clamp size or claim an unclamped request was resized to fit")
	assert(MK.ErrorCount() == 0 and #menv._errors == 0, tostring(menv._errors[1]))
end

-- Only the shared micro/bags dock edge (one pixel) and bar 1 on the player frame in the joined Medallions slab where only
-- rounding makes them meet (under a pixel) get a contact allowance, never a general overlap tolerance.
do
	local get = Layouts.Positions
	local k = 0.6
	local overlapPixels = 1
	Layouts.Positions = function(name, ...)
		local positions = get(name, ...)
		local micro = positions["databars.micro"]
		local _, height = Layouts.Footprint(name, "databars.micro")
		local top = math.floor(micro.y * k + 0.5) + math.floor(height * k + 0.5)
		positions["databars.bags"].y = (top - overlapPixels) / k
		return positions
	end
	assert(Layouts.Fits("DPS", 1920, 1080, k), "one pixel of contact at the shared dock boundary is intentional")
	assert(PhysicalFit("DPS", 1920, 1080, k), "the independent live model permits that same shared boundary")
	overlapPixels = 2
	assert(not Layouts.Fits("DPS", 1920, 1080, k), "two pixels at the shared dock boundary are refused")
	assert(not PhysicalFit("DPS", 1920, 1080, k), "the independent live model also refuses two pixels")
	Layouts.Positions = get
end

-- The original owner-window failure must remain a failure before the service applies the cap. Since KSTY-57 the
-- Healer group frames sit at the top left, so the boss column, which grows up from its foot, reaches the top edge.
do
	local low, high = K.Scale.DEFAULT_USER_SCALE, K.Scale.MAX_USER_SCALE
	for _ = 1, 60 do
		local mid = (low + high) / 2
		if PhysicalRects("Healer", 1920, 1080, mid)["unitframes.boss"][4] > 1080 then high = mid else low = mid end
	end
	local edge = high
	local unsafeRaid = PhysicalRects("Healer", 1920, 1080, edge)
	assert(unsafeRaid["unitframes.boss"][4] == 1081, "an edge-only cap puts the live boss column one pixel off screen")
	assert(not Layouts.Fits("Healer", 1920, 1080, edge), "live placement rejects the edge-only false positive")
	local rects = PhysicalRects("DPS", 2383, 1540, 1.5)
	assert(overlap(rects["chat.main"], rects["unitframes.player"]), "uncapped owner-window chat overlaps the player")
	assert(not Layouts.Fits("DPS", 2383, 1540, 1.5), "uncapped owner-window defaults do not fit")
	assert(Layouts.ScaleLimit(0, 1540, "DPS") == K.Scale.DEFAULT_USER_SCALE, "unknown physical width falls back to the shipped default")
	assert(Layouts.ScaleLimit(2383, 0 / 0, "DPS") == K.Scale.DEFAULT_USER_SCALE, "invalid physical height falls back safely")
	assert(Layouts.ScaleLimit(2383, 1540, "unknown") == Layouts.ScaleLimit(2383, 1540, "DPS"), "unknown preset uses DPS")
	assert(not Layouts.Fits("unknown", 2383, 1540, 1), "unknown preset does not fit")
	assert(not Layouts.Fits("DPS", 2383, 1540, env.Secret(1)), "secret scales are refused without arithmetic")
end

-- Display changes restore as much of the saved request as the new aspect can fit, without rewriting it.
do
	local screen = { 2383, 1540 }
	local menv, MK = CoreEnv.New({
		width = screen[1], height = screen[2], fit = true,
		saved = { version = K.Store.DB_VERSION, account = { setupSeen = true }, profiles = { Default = Profile("DPS", 1.5) } },
		setup = function(e)
			e.GetPhysicalScreenSize = function() return screen[1], screen[2] end
		end,
	})
	CoreEnv.Boot(menv)
	local narrow = MK.Scale.AppliedUserScale()
	screen[1], screen[2] = 5120, 1440
	menv.FireEvent("DISPLAY_SIZE_CHANGED")
	menv.RunTimers()
	assert(MK.Scale.AppliedUserScale() > narrow, "a wider aspect restores more of the requested size")
	assert(math.abs(MK.Scale.AppliedUserScale() - Layouts.ScaleLimit(5120, 1440, "DPS")) < 1e-9, "restoration stops at the new fit cap")
	MK.Options.Write("Layout", "preset", "Healer")
	assert(math.abs(MK.Scale.AppliedUserScale() - Layouts.ScaleLimit(5120, 1440, "Healer")) < 1e-9, "changing preset recomputes the cap")
	assert(MK.Appearance.Get("uiScale") == 1.5 and MK.Scale.UserScale() == 1.5, "aspect and preset changes preserve the saved request")
	assert(#menv._errors == 0, tostring(menv._errors[1]))
end

-- The options control exposes the applied cap without overwriting the larger saved request.
do
	local O = dofile("Tools/regression/options_env.lua")
	local oenv, OK, ons = O.New({
		width = 2383, height = 1540, fit = true,
		saved = { version = K.Store.DB_VERSION, account = { setupSeen = true }, profiles = { Default = { Appearance = { uiScale = 1.5 } } } },
	})
	local list = { view = OK.Scale.Root(), GetViewWidth = function() return 800 end }
	local row = ons.Rows.Create(list)
	local items = ons.Model.SchemaItems("Appearance", OK.Options.Get("Appearance"), "General")
	local item
	for _, entry in ipairs(items) do
		if entry.key == "uiScale" then item = entry end
	end
	assert(item, "the interface size has a real schema row")
	ons.Rows.Update(row, item, nil, list)
	local slider = row.controls.slider
	local step = OK.Scale.Step()
	assert(slider.max <= OK.Scale.MaxUserScale() + 1e-9 and slider.max > OK.Scale.MaxUserScale() - step, "the slider never offers a size above the actual fit maximum: its top stop is the largest pixel-perfect step within it")
	assert(math.abs(slider:GetValue() - math.min(OK.Scale.AppliedUserScale(), slider.max)) < 1e-9, "a capped request displays its actual size")
	assert(OK.Options.Read("Appearance", "uiScale") == 1.5, "filling the slider never writes the clamped display value")
	assert(OK.Options.Row("Appearance", "uiScale").max == 1.5, "the schema keeps the portable profile storage range")
	assert(#oenv._errors == 0, tostring(oenv._errors[1]))
end

-- The raw Get tables retain the previous layout; attached overlays are checked through Positions/Fits above.
K.Store.Module("Cooldowns").attached = false
K.Store.Module("Meters").swing = { attached = false }

-- A reserve is room kept around an element, never less than the element ------------------------------------------
for _, name in ipairs(Layouts.Names()) do
	for _, element in ipairs(Layouts.ELEMENTS) do
		local w, h = Layouts.Footprint(name, element.key)
		-- Action bars and consumables take their Medallions grid's size; every other element draws its element size.
		if not Layouts.Sizes(name)[element.key] and not element.key:find("^actionbars%.") and element.key ~= "consumables.bar" then
			local drawnW, drawnH = element.width, element.height
			assert(w >= drawnW and h >= drawnH, string.format("%s: %s draws %g x %g but the layout plans only %g x %g", name, element.key, drawnW, drawnH, w, h))
		end
	end
end

-- Every preset at every aspect: on screen and apart --------------------------------------------------------------
local checked = 0
for _, name in ipairs(Layouts.Names()) do
	local layout = Layouts.Get(name)
	for _, aspect in ipairs(ASPECTS) do
		local width = HEIGHT * aspect[2]
		local label = name .. " at " .. aspect[1]
		local rects, keys = {}, {}
		for _, element in ipairs(Layouts.ELEMENTS) do
			local w, h, offsetX = Layouts.Footprint(name, element.key, nil, nil, width, HEIGHT)
			local l, b, r, t = Layouts.Rect({ width = w, height = h, offsetX = offsetX }, layout[element.key], width, HEIGHT)
			assert(l >= -1e-6 and b >= -1e-6 and r <= width + 1e-6 and t <= HEIGHT + 1e-6,
				string.format("%s: %s is off screen (%.1f, %.1f to %.1f, %.1f on %.1f x %d)", label, element.key, l, b, r, t, width, HEIGHT))
			rects[element.key] = { l, b, r, t }
			keys[#keys + 1] = element.key
		end
		rects.story = Story(name, width)
		keys[#keys + 1] = "story"
		rects["story.quests"] = Quests(name, width)
		keys[#keys + 1] = "story.quests"
		rects["skins.guide"] = Quests(name, width, "guide")
		keys[#keys + 1] = "skins.guide"
		local story = rects.story
		assert(story[1] >= -1e-6 and story[2] >= -1e-6 and story[3] <= width + 1e-6 and story[4] <= HEIGHT + 1e-6, label .. ": the story slot is on screen")
		for _, key in ipairs({ "meters.damage", "databars.strip" }) do
			local r = rects[key]
			assert(r[4] <= story[2] - 16 + 1e-6, string.format("%s: %s (top %.0f) stands at least 16 under the story slot (foot %.0f)", label, key, r[4], story[2]))
		end
		-- The loot feed stands over the chat card with a card gap between, and over nothing else.
		assert(rects["qol.lootfeed"][2] - rects["chat.main"][4] >= 16 - 1e-6, label .. ": the loot feed keeps 16 units over the chat card")
		-- The tooltip anchor overlaps nothing at all: no card, no dock, no bar a player may turn on.
		local tip = rects["tooltips.anchor"]
		for _, key in ipairs(keys) do
			if key ~= "tooltips.anchor" then
				assert(not overlap(tip, rects[key]), string.format("%s: the tooltip anchor (%.0f,%.0f-%.0f,%.0f) lies on %s", label, tip[1], tip[2], tip[3], tip[4], key))
			end
		end
		for i = 1, #keys do
			for j = i + 1, #keys do
				local a, c = keys[i], keys[j]
				if apart(a, c) and overlap(rects[a], rects[c]) then
					local ra, rc = rects[a], rects[c]
					error(string.format("%s: %s (%.0f,%.0f-%.0f,%.0f) overlaps %s (%.0f,%.0f-%.0f,%.0f)", label, a, ra[1], ra[2], ra[3], ra[4], c, rc[1], rc[2], rc[3], rc[4]))
				end
			end
		end
		checked = checked + 1
	end
end

-- The live boss column: the unit frames build it at the Medallions box's size and its auras fit that box --
do
	local U = dofile("Tools/regression/unitframes_env.lua")
	local uenv, UK, ns = U.New()
	local s = ns.Settings.Snapshot("boss")
	local styled = UK.Setup.Layouts.Style("DPS", "unitframes.boss")
	assert(s.auraPosition == "LEFT", "the boss auras hang left of the cards")
	local _, _, w, h = UK.Layout.Rect("unitframes.boss")
	assert(math.abs(w - styled.width) < 1 and math.abs(h - styled.height) < 1, "the boss holder is built at the Medallions box's size")
	-- Each preset's live boss column: with the preset's own unit-frame settings and at its position, every card's debuff
	-- row lies inside the footprint the preset keeps and on screen (Healer heads the left rail, where the debuffs
	-- hang towards the centre on the right of the cards; codex review: they once hung off the left edge).
	local Geometry = dofile("Tools/regression/geometry.lua")
	local root = UK.Scale.Root()
	local rw, rh = UK.Layout.RootSize()
	for i = 1, 5 do
		uenv._units["boss" .. i] = { name = "Boss " .. i, level = 62, health = 500, healthMax = 1000, reaction = 2, canAttack = true }
	end
	uenv.FireEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
	for _, name in ipairs(Layouts.Names()) do
		for _, entry in ipairs(Layouts.Settings(name)) do
			if entry.module == "UnitFrames" then
				UK.Options.Write("UnitFrames", entry.key, entry.value)
			end
		end
		local position = Layouts.Style(name, "unitframes.boss")
		assert(UK.Layout.Update("unitframes.boss", { anchor = position.anchor, x = position.x, y = position.y }))
		uenv.RunTimers()
		local l, _, r = Layouts.Rect(position, position, rw, rh)
		for i, view in ipairs(UK.Layout and ns.Frames.Get("boss").views or {}) do
			local host = Geometry.Rect(view.auras.host, root)
			-- The Medallions box (as on staging) holds only the cards; the debuff row hangs outside it, so check it stays on screen.
			assert(host and host.left >= -0.5 and host.right <= rw + 0.5 and host.bottom >= -0.5 and host.top <= rh + 0.5,
				string.format("%s: boss%d's debuff row (%.0f-%.0f) lies on screen beside the column (%.0f-%.0f)", name, i, host and host.left or -1, host and host.right or -1, l, r))
			local card = Geometry.Rect(view.button, root)
			assert(host.right <= card.left + 0.5 or host.left >= card.right - 0.5, name .. ": boss" .. i .. "'s debuffs sit beside its card")
		end
	end
	assert(#uenv._errors == 0, tostring(uenv._errors[1]))
end

-- The live aura rows at the owner's counts: the buff and debuff rows beside the map, at each preset's position, holding
-- 0, 2, 8, 24 and 40 buffs beside 12 debuffs, stay inside the footprint the layouts plan for them and overlap nothing at
-- any aspect (owner pass 1, 2026-11-09: plain rows that never grow past their cap; the rest reads +N).
local blessings = 0
do
	local A = dofile("Tools/regression/auras_env.lua")
	local aenv, AK, ans = A.New({ layout = true })
	AK.Modules.Enable("Auras")
	aenv.RunTimers()
	local Model, Panel = ans.Model, ans.Panel
	local helpful, harmful = A.Container(aenv, "HELPFUL"), A.Container(aenv, "HARMFUL")
	local desc, ddesc = Panel.Group("buffs"), Panel.Group("debuffs")
	local Geometry = dofile("Tools/regression/geometry.lua")
	local root = AK.Scale.Root()
	local function size(container, group, n)
		local shown = math.min(n, Model.Capacity(group, 0))
		local w, h = Model.ElementSize(group, Model.Timer(AK.Store.Module("Auras")))
		local columns, rows = math.min(shown, group.columns), math.ceil(shown / group.columns)
		container:SetSize(columns > 0 and columns * w + (columns - 1) * group.spacing or 0, rows * h + math.max(0, rows - 1) * group.rowSpacing)
	end
	local settings = AK.Store.Module("Auras")
	local buffs, debuffs = Model.Group(settings, "buffs"), Model.Group(settings, "debuffs")
	local aspects = ASPECTS
	for _, name in ipairs(Layouts.Names()) do
		local layout = Layouts.Get(name)
		for _, n in ipairs({ 0, 2, 8, 24, 40 }) do
			size(helpful, buffs, n)
			size(harmful, debuffs, 12)
			A.Counters(ans, { n, 0, 12 })
			aenv.RunTimers()
			local state = string.format("%s, %d buffs and 12 debuffs", name, n)
			for _, item in ipairs({ { "auras.buffs", desc, helpful }, { "auras.debuffs", ddesc, harmful } }) do
				local key, group, container = item[1], item[2], item[3]
				local holder = Geometry.Rect(group.holder, root)
				local rows = Geometry.Rect(container, root)
				assert(holder and rows and group.host:IsShown(), state .. ": " .. key .. " shows")
				assert(math.abs(rows.top - holder.top) < 0.5 and math.abs(rows.right - holder.right) < 0.5, state .. ": " .. key .. " grows from its element's top right corner")
				local fw, fh = Layouts.Footprint(name, key)
				local cw, ch = holder.right - holder.left, holder.top - holder.bottom
				assert(rows.left >= holder.left - 0.5 and rows.bottom >= holder.bottom - 0.5, string.format("%s: %s's rows (%.0f x %.0f) run past the element (%.0f x %.0f)", state, key, rows.right - rows.left, rows.top - rows.bottom, cw, ch))
				assert(cw <= fw + 0.5 and ch <= fh + 0.5, string.format("%s: %s (%.0f x %.0f) outgrows the %d x %d the layout plans", state, key, cw, ch, fw, fh))
				for _, aspect in ipairs(aspects) do
					local width = HEIGHT * aspect[2]
					local own = { Layouts.Rect({ width = cw, height = ch }, layout[key], width, HEIGHT) }
					for _, story in ipairs({ Story(name, width), Quests(name, width) }) do
						assert(not overlap(own, story), string.format("%s at %s: %s (%.0f,%.0f-%.0f,%.0f) overlaps a story card (%.0f,%.0f-%.0f,%.0f)",
							state, aspect[1], key, own[1], own[2], own[3], own[4], story[1], story[2], story[3], story[4]))
					end
					for _, element in ipairs(Layouts.ELEMENTS) do
						local other = element.key
						if other ~= key and apart(key, other) then
							local w, h, offsetX = Layouts.Footprint(name, other)
							local r = { Layouts.Rect({ width = w, height = h, offsetX = offsetX }, layout[other], width, HEIGHT) }
							assert(not overlap(own, r), string.format("%s at %s: %s (%.0f,%.0f-%.0f,%.0f) overlaps %s (%.0f,%.0f-%.0f,%.0f)",
								state, aspect[1], key, own[1], own[2], own[3], own[4], other, r[1], r[2], r[3], r[4]))
						end
					end
				end
			end
			blessings = blessings + 1
		end
	end
	assert(#aenv._errors == 0, tostring(aenv._errors[1]))
end

-- The play field stays clear of action bars (round 5, Opus #2: bar 2, on by default, stood above the sigil across the
-- screen's centre, over the character). Every action bar a player may turn on, in every preset at 16:9 and 21:9,
-- stays out of the centre column above the sigil's top and out of the screen's central 40% band.
local bars = 0
for _, name in ipairs(Layouts.Names()) do
	for _, aspect in ipairs({ { "16:9", 16 / 9 }, { "21:9", 21 / 9 } }) do
		local width = HEIGHT * aspect[2]
		local layout = Layouts.Positions(name,"medallions",aspect[1])
		local column = { width * 0.3, 0, width * 0.7, HEIGHT }
		local band = { width * 0.3, HEIGHT * 0.3, width * 0.7, HEIGHT * 0.7 }
		local tw, th = Layouts.Footprint(name, "unitframes.target")
		local _, _, _, sigilTop = Layouts.Rect({ width = tw, height = th }, layout["unitframes.target"], width, HEIGHT)
		for _, element in ipairs(Layouts.ELEMENTS) do
			if element.key:find("^actionbars%.") then
				local w, h = Layouts.Footprint(name, element.key, aspect[1])
				local r = { Layouts.Rect({ width = w, height = h }, layout[element.key], width, HEIGHT) }
				local where = string.format("%s at %s: %s (%.0f,%.0f-%.0f,%.0f)", name, aspect[1], element.key, r[1], r[2], r[3], r[4])
				if element.key == "actionbars.possess" then
					assert(math.abs(r[1] - 656) < 1e-6 and math.abs(r[4] - (HEIGHT - 17)) < 1e-6, where .. " keeps its separate top slot beside the raid")
				else
					assert(not (overlap(r, column) and r[4] > sigilTop), where .. " stands in the centre column above the sigil's top " .. sigilTop)
				end
				assert(not overlap(r, band), where .. " lies across the central play field")
				bars = bars + 1
			end
		end
	end
end

-- An action bar's footprint is the grid its preset writes (round 5, Fable #2: the pet bar was planned as two rows of
-- five while the bar drew one row of ten, so its first button sat on the chat card). Each bar the layouts place, at
-- the rows and buttons Apply writes and the action bars' own defaults, is exactly the footprint the layouts plan.
do
	local A = dofile("Tools/regression/actionbars_env.lua")
	local aenv, AK, ans = A.New()
	A.Enable(aenv, AK)
	local written = {}
	for _, entry in ipairs(Layouts.Settings("DPS")) do
		if entry.module == "ActionBars" then
			written[entry.key] = entry.value
		end
	end
	for _, def in ipairs(ans.BARS) do
		local fw, fh = AK.Setup.Layouts.Footprint("DPS", def.element, AK.Scale.Aspect())
		local cfg = ans.defaults[def.key]
		assert(written[def.key .. ".rows"] == cfg.rows, def.key .. ": Apply writes the rows the bar has by default (" .. tostring(written[def.key .. ".rows"]) .. " against " .. tostring(cfg.rows) .. ")")
		assert(written[def.key .. ".perRow"] == cfg.perRow, def.key .. ": Apply writes the buttons per row the bar has by default (" .. tostring(written[def.key .. ".perRow"]) .. " against " .. tostring(cfg.perRow) .. ")")
		local count, rows, size, spacing, _, _, _, _, perRow = AK.Setup.Layouts.ActionBarGrid(AK.Scale.Aspect(), def.element, cfg)
		local columns, lines = AK.Setup.Layouts.BarShape(count, perRow, rows, cfg.orientation)
		local w, h = ans.GridSize(columns, lines, size, spacing)
		assert(math.abs(w - fw) < 0.5 and math.abs(h - fh) < 0.5,
			string.format("%s draws %.0f x %.0f in %d rows, but its footprint is %.0f x %.0f", def.key, w, h, rows, fw, fh))
	end
	assert(#aenv._errors == 0, tostring(aenv._errors[1]))
end

-- The extra aura rows are off in every preset; a player who switches them on finds them beside the map, clear of every
-- element the preset shows, at the four test screens, with the shipped attached overlays.
K.Store.Module("Cooldowns").attached, K.Store.Module("Meters").swing = nil, nil
local extraFits = 0
for _, name in ipairs(Layouts.Names()) do
	for _, size in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 5120, 1440 }, { 3840, 2160 } }) do
		local width, enabled = K.Scale.CanvasWidth(size[1], size[2]), Layouts.Enabled(name)
		assert(enabled["auras.extraBuffs"] == false and enabled["auras.extraDebuffs"] == false and enabled["databars.strip2"] == false, name .. ": the extra aura rows and the second data bar start off")
		assert(Layouts.Fits(name, width, size[2], K.Scale.DEFAULT_USER_SCALE, enabled, nil), string.format("%s at %dx%d: the preset fits", name, size[1], size[2]))
		enabled["auras.extraBuffs"], enabled["auras.extraDebuffs"], enabled["databars.strip2"] = true, true, true
		assert(Layouts.Fits(name, width, size[2], K.Scale.DEFAULT_USER_SCALE, enabled, nil), string.format("%s at %dx%d: the extra aura rows and the second data bar fit", name, size[1], size[2]))
		extraFits = extraFits + 1
	end
end

print("setup collisions ok: " .. capped .. " capped screen/preset/request cases; " .. bars .. " action bar rects clear of the play field; " .. #Layouts.Names() .. " presets x " .. #ASPECTS .. " aspects, " .. checked .. " screens, " .. #Layouts.ELEMENTS .. " elements each, " .. blessings .. " aura row states, " .. extraFits .. " extra aura row fits")
