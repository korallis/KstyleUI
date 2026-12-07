-- test-unitframes-hidden-spot.lua: Player > Clickable while hidden (DC-20261207-2). A left click on the empty place of a player frame that Panels (the Never rule) or a Shown rule hides reaches the world, as before, until the setting is on; then it targets you, in and out of combat, under Medallions, Frames and Birg's thin-line frame at Birg's place, while the other mouse buttons still reach the world. The stand-in is built only once the setting is on, shows exactly while the frame's rule hides the frame (a secure state driver, the inverse of the frame's), takes the frame's hit rect and strata, makes no protected call in combat (a rule changed in combat waits for its end), and goes away with the setting, the player frame or the module. Writing the setting restyles nothing. Every rule's hidden driver reads the opposite of its driver in every state.
local U = dofile("Tools/regression/unitframes_env.lua")
local W = U.W

local KEY = "unitframes.player"
local SUFFIX = { LeftButton = "1", RightButton = "2", MiddleButton = "3", Button4 = "4", Button5 = "5" }
local OTHERS = { "RightButton", "MiddleButton", "Button4", "Button5" }

local function Each(frame, fn)
	fn(frame)
	for _, child in ipairs({ frame:GetChildren() }) do Each(child, fn) end
end

local function Holds(frame, x, y)
	local left, right, top, bottom = frame:GetHitRectInsets()
	return x >= frame:GetLeft() + left and x <= frame:GetRight() - right and y >= frame:GetBottom() + bottom and y <= frame:GetTop() - top
end

local function Registered(frame, button)
	local call = W.LastCall(frame, "RegisterForClicks")
	for i = 1, call and call.n or 0 do
		if call[i] == "AnyUp" or call[i] == button .. "Up" then return true end
	end
	return false
end

local function PassesThrough(frame, button)
	local through = frame._state.PassThroughButtons
	for i = 1, through and through.n or 0 do
		if through[i] == button then return true end
	end
	return false
end

-- Click(env, x, y, button) -> what a click there does: one entry for each shown unit button whose hit rect holds the
-- point and that does not pass the button through. A Button takes the mouse unless EnableMouse(false) turned it off.
-- Registered for the button's release, it does "<type> <unit>", as SecureTemplates.lua resolves a unit button's click;
-- otherwise it swallows the click, "nothing <unit>". An empty answer means the click reaches the world.
local function Click(env, x, y, button)
	button = button or "LeftButton"
	local found = {}
	Each(env.UIParent, function(frame)
		local unit = frame:GetAttribute("unit")
		if unit and frame:GetObjectType() == "Button" and frame._mouse ~= false and frame:IsVisible() and Holds(frame, x, y)
			and not PassesThrough(frame, button) then
			local action = Registered(frame, button) and (frame:GetAttribute("type" .. SUFFIX[button]) or frame:GetAttribute("type"))
			found[#found + 1] = tostring(action or "nothing") .. " " .. unit
		end
	end)
	return table.concat(found, ", ")
end

-- Guard(env, frame) -> a list that collects each protected call made on frame, or a state driver changed for it,
-- while InCombatLockdown is true and no secure code runs: the game blocks each one.
local PROTECTED = { "Show", "Hide", "SetShown", "SetAttribute", "SetPoint", "SetAllPoints", "ClearAllPoints", "SetSize",
	"SetHitRectInsets", "SetFrameStrata", "SetFrameLevel", "SetPassThroughButtons", "RegisterForClicks", "EnableMouse" }
local function Guard(env, frame)
	local blocked = {}
	for _, name in ipairs(PROTECTED) do
		local method = frame[name]
		rawset(frame, name, function(self, ...)
			if env.InCombatLockdown() and not env._secure then blocked[#blocked + 1] = name end
			return method(self, ...)
		end)
	end
	for _, name in ipairs({ "RegisterStateDriver", "UnregisterStateDriver" }) do
		local fn = env[name]
		env[name] = function(target, ...)
			if target == frame and env.InCombatLockdown() then blocked[#blocked + 1] = name end
			return fn(target, ...)
		end
	end
	return blocked
end

local function Write(env, K, key, value)
	K.Options.Write("UnitFrames", key, value)
	env.RunTimers()
end

local function Rule(env, K, rule)
	assert(K.Layout.Set(KEY, "shown", rule), "sets the Shown rule " .. rule)
	env.RunTimers()
end

local function Clean(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": no error: " .. tostring(env._errors[1]))
end

local function Run(label, opts)
	local env, K, ns = U.New({ frames = opts.frames })
	U.Lockdown(env, ns)
	assert(K.HudStyle.Current() == (opts.frames and "frames" or "medallions"), label .. ": the HUD style")
	if opts.birg then
		Write(env, K, "lineFrames", true)
		local place = K.Setup.Layouts.Get("Birg")[KEY]
		assert(K.Layout.Update(KEY, { anchor = place.anchor, x = place.x, y = place.y, width = place.width, height = place.height }), label .. ": moves to Birg's place")
		env.RunTimers()
	end
	local uf = ns.Frames.Get("player")
	local holder, button = uf.holder, uf.views[1].button
	assert(holder:IsProtected(), label .. ": the holder is protected through its secure button, so Layout hides it with a state driver")
	local cx, cy = (button:GetLeft() + button:GetRight()) / 2, (button:GetTop() + button:GetBottom()) / 2
	local insetLeft = button:GetHitRectInsets()
	local reach = insetLeft < 0 and button:GetLeft() + insetLeft / 2 or nil
	local function Places(what, expected)
		assert(Click(env, cx, cy) == expected, label .. ", " .. what .. ": a left click on the frame's place does '" .. expected .. "', not '" .. Click(env, cx, cy) .. "'")
		if reach then
			assert(Click(env, reach, cy) == expected, label .. ", " .. what .. ": a left click on the portrait's reach does '" .. expected .. "', not '" .. Click(env, reach, cy) .. "'")
		end
	end

	-- Positive controls: the pointer model finds the shown frame itself, for each button it takes.
	Places("the frame shown", "target player")
	assert(Click(env, cx, cy, "RightButton") == "togglemenu player", label .. ": a right click on the shown frame opens its menu")
	Rule(env, K, "never")
	assert(not holder:IsVisible() and env.Driver(holder, "visibility") == "hide", label .. ": Panels' Never rule hides the frame with its driver")
	Places("the frame hidden, setting off (the reported bug)", "")
	assert(ns.Settings.Value("player", "clickHidden") == false, label .. ": the setting is off by default")
	assert(ns.Spot.Frame() == nil, label .. ": nothing is built while the setting is off")

	env.SetCombat(true)
	Write(env, K, "player.clickHidden", true)
	assert(ns.Spot.Frame() == nil, label .. ": the setting first turned on in combat builds nothing in lockdown")
	Places("the setting first turned on in combat, in combat", "")
	env.SetCombat(false)
	env.RunTimers()
	local spot = assert(ns.Spot.Frame(), label .. ": the stand-in is built once combat ends")
	local blocked = Guard(env, spot)
	env._combat = true
	spot:SetFrameLevel(spot:GetFrameLevel())
	env._combat = false
	assert(#blocked == 1 and blocked[1] == "SetFrameLevel", label .. ": the guard records a protected call made in combat")
	blocked[1] = nil
	assert(spot._template == "SecureUnitButtonTemplate" and spot:GetAttribute("unit") == "player" and spot:GetAttribute("type1") == "target", label .. ": the stand-in is a secure unit button that targets the player")
	assert(env.Driver(spot, "visibility") == "show", label .. ": the stand-in shows while Never hides the frame")
	Places("Never", "target player")
	for _, other in ipairs(OTHERS) do
		assert(Click(env, cx, cy, other) == "", label .. ": " .. other .. " on the hidden frame's place reaches the world")
	end
	local a, b, c, d = spot:GetHitRectInsets()
	local e, f, g, h = button:GetHitRectInsets()
	assert(a == e and b == f and c == g and d == h, label .. ": the stand-in takes the frame's hit rect")
	assert(spot:GetFrameStrata() == K.Layout.Get(KEY).strata, label .. ": the stand-in takes the frame's strata")
	assert(K.Layout.Set(KEY, "strata", "LOW"), label .. ": sets the frame's strata")
	env.RunTimers()
	assert(spot:GetFrameStrata() == "LOW", label .. ": the stand-in follows a strata the player sets")

	Rule(env, K, "combat")
	assert(env.Driver(spot, "visibility") == "[combat] hide; show", label .. ": In combat only gives the stand-in the inverse driver")
	Places("In combat only, out of combat", "target player")
	env.SetCombat(true)
	assert(holder:IsVisible() and not spot:IsVisible(), label .. ": in combat the frame shows and the stand-in hides")
	Places("In combat only, in combat", "target player")
	Rule(env, K, "never")
	assert(env.Driver(spot, "visibility") == "[combat] hide; show", label .. ": a rule changed in combat leaves the stand-in's driver until combat ends")
	env.SetCombat(false)
	env.RunTimers()
	assert(env.Driver(spot, "visibility") == "show", label .. ": the stand-in takes the new rule once combat ends")
	Places("Never, after combat", "target player")
	Rule(env, K, "noCombat")
	env.SetCombat(true)
	assert(not holder:IsVisible() and spot:IsVisible(), label .. ": Out of combat only hides the frame in combat and shows the stand-in")
	Places("Out of combat only, in combat", "target player")
	env.SetCombat(false)
	env.RunTimers()
	Places("Out of combat only, out of combat", "target player")
	Rule(env, K, "never")
	env.SetCombat(true)
	Write(env, K, "player.clickHidden", false)
	assert(env.Driver(spot, "visibility") == "show", label .. ": the setting turned off in combat leaves the stand-in until combat ends")
	env.SetCombat(false)
	env.RunTimers()
	assert(env.Driver(spot, "visibility") == nil and not spot:IsVisible(), label .. ": the setting turned off in combat hides the stand-in once combat ends")
	env.SetCombat(true)
	Write(env, K, "player.clickHidden", true)
	Places("the setting turned on in combat, in combat", "")
	env.SetCombat(false)
	env.RunTimers()
	Places("the setting turned on in combat, after combat", "target player")
	assert(#blocked == 0, label .. ": no protected call on the stand-in in combat, not " .. table.concat(blocked, ", "))

	Rule(env, K, "target")
	Places("With a target, no target", "target player")
	U.SetUnit(env, "target", { name = "Kodo", level = 32, health = 10, healthMax = 20, reaction = 2, canAttack = true })
	env.SetTarget(true)
	env.RunTimers()
	assert(holder:IsVisible() and not spot:IsVisible(), label .. ": a target shows the frame and hides the stand-in")
	Places("With a target, a target", "target player")
	env.SetTarget(false)
	env.RunTimers()
	for _, rule in ipairs({ "always", "mouseover" }) do
		Rule(env, K, rule)
		assert(env.Driver(spot, "visibility") == nil and not spot:IsVisible(), label .. ": " .. rule .. " never hides the frame, so the stand-in stays hidden")
		Places(rule, "target player")
	end

	Rule(env, K, "never")
	Places("Never again", "target player")
	local restyled = 0
	local restyle = ns.Frames.Restyle
	ns.Frames.Restyle = function(...)
		restyled = restyled + 1
		return restyle(...)
	end
	Write(env, K, "player.clickHidden", false)
	assert(env.Driver(spot, "visibility") == nil, label .. ": turning the setting off removes the stand-in's driver")
	Places("the setting turned off", "")
	Write(env, K, "player.clickHidden", true)
	Places("the setting turned on again", "target player")
	ns.Frames.Restyle = restyle
	assert(restyled == 0, label .. ": writing the setting restyles nothing, not " .. restyled .. " frames")
	Write(env, K, "player.enabled", false)
	assert(env.Driver(spot, "visibility") == nil and not spot:IsVisible(), label .. ": turning the player frame off hides the stand-in")
	Write(env, K, "player.enabled", true)
	Places("the player frame turned on again", "target player")
	K.Modules.Disable("UnitFrames")
	env.RunTimers()
	assert(env.Driver(spot, "visibility") == nil and not spot:IsVisible(), label .. ": turning Unit frames off hides the stand-in")
	K.Modules.Enable("UnitFrames")
	env.RunTimers()
	Places("Unit frames turned on again", "target player")
	assert(#blocked == 0, label .. ": no protected call on the stand-in in combat, not " .. table.concat(blocked, ", "))
	Clean(env, K, label)
end

Run("Medallions", {})
Run("Frames", { frames = true })
Run("Birg", { birg = true })

-- A reload in combat with Never and the setting saved builds nothing in lockdown, then the place targets you once
-- combat ends.
local SAVED = { version = 2, characters = {}, profiles = { Default = { UnitFrames = { enabled = true, player = { clickHidden = true } } } },
	layouts = { Default = { [KEY] = { shown = "never" } } } }
do
	local env, K, ns = U.New({ saved = SAVED, before = function(e) e._combat = true end })
	U.Lockdown(env, ns)
	assert(K.Layout.Get(KEY).shown == "never" and ns.Settings.Value("player", "clickHidden") == true, "reload in combat: Never and the setting are saved")
	assert(ns.Spot.Frame() == nil, "reload in combat: nothing is built in lockdown")
	env.SetCombat(false)
	env.RunTimers()
	local spot = assert(ns.Spot.Frame(), "reload in combat: the stand-in is built once combat ends")
	assert(spot:IsVisible() and env.Driver(spot, "visibility") == "show", "reload in combat: the stand-in shows once combat ends")
	Clean(env, K, "reload in combat")
end

-- The stand-in is one optional piece: without the state driver API it is never built, and a stand-in that throws while
-- it is built is reported, stays hidden and unpublished, and is left out afterwards, while Unit Frames keeps running.
do
	local env, K, ns = U.New({ saved = SAVED, before = function(e)
		e.RegisterStateDriver = nil
	end })
	assert(K.Modules.IsRunning("UnitFrames") and not K.Modules.HasFailed("UnitFrames"), "no state driver API: Unit Frames runs")
	assert(ns.Spot.Frame() == nil and #env._errors == 0 and K.ErrorCount() == 0, "no state driver API: no stand-in and no error")
end
do
	local candidate
	local env, K, ns = U.New({ saved = SAVED, setup = function(e)
		local create = e.CreateFrame
		e.CreateFrame = function(kind, name, parent, template, ...)
			local frame = create(kind, name, parent, template, ...)
			if template == "SecureUnitButtonTemplate" and parent == e.KstyleUI.Scale.Root() and not candidate then
				candidate = frame
				rawset(frame, "SetPassThroughButtons", function() error("refused") end)
			end
			return frame
		end
	end })
	assert(K.Modules.IsRunning("UnitFrames") and not K.Modules.HasFailed("UnitFrames"), "a failing stand-in: Unit Frames runs")
	assert(candidate and not candidate:IsShown() and ns.Spot.Frame() == nil, "a failing stand-in stays hidden and unpublished")
	assert(K.ErrorCount() == 1, "a failing stand-in is reported once, not " .. K.ErrorCount() .. " times")
	K.Options.Write("UnitFrames", "player.clickHidden", false)
	K.Options.Write("UnitFrames", "player.clickHidden", true)
	env.RunTimers()
	assert(ns.Spot.Frame() == nil and not candidate:IsShown() and K.ErrorCount() == 1, "a failing stand-in is left out afterwards")
	assert(ns.Frames.Get("player").active, "a failing stand-in leaves the player frame on")
end
-- A stand-in whose driver cannot be removed, failing as the setting turns off, stays shown by its driver on the next
-- rescan, but with its mouse off, so the place reaches the world again.
do
	local env, K, ns = U.New({ saved = SAVED })
	U.Lockdown(env, ns)
	local spot = assert(ns.Spot.Frame(), "a driver that stays: the stand-in is built")
	local button = ns.Frames.Get("player").views[1].button
	local cx, cy = (button:GetLeft() + button:GetRight()) / 2, (button:GetTop() + button:GetBottom()) / 2
	assert(Click(env, cx, cy) == "target player", "a driver that stays: the hidden place targets you first")
	local unregister = env.UnregisterStateDriver
	env.UnregisterStateDriver = function(frame, ...)
		if frame == spot then error("refused") end
		return unregister(frame, ...)
	end
	K.Options.Write("UnitFrames", "player.clickHidden", false)
	env.RunTimers()
	env.RunStateDrivers()
	assert(env.Driver(spot, "visibility") == "show" and spot:IsShown(), "a driver that stays shows the stand-in again on the next rescan")
	assert(Click(env, cx, cy) == "", "a driver that stays: the stand-in's mouse is off, so the place reaches the world")
	assert(K.ErrorCount() == 1 and K.Modules.IsRunning("UnitFrames"), "a driver that stays is reported once and Unit Frames runs")
end

-- Every rule's hidden driver reads the opposite of its driver in every combat, target, group and mount state, and a
-- rule that never hides its frame has none.
local env, K = U.New({})
local Rules = K.Layout.Rules
local mounted = false
env.Condition = function(part)
	if part == "mounted" then return mounted end
	if part == "nomounted" then return not mounted end
end
local OPPOSITE = { show = "hide", hide = "show" }
for _, rule in ipairs(Rules.SHOWN) do
	local driver, hidden = Rules.Driver(rule), Rules.HiddenDriver(rule)
	assert((driver == nil) == (hidden == nil), rule .. ": a hidden driver exactly when the rule has a driver")
	if driver then
		for _, combat in ipairs({ false, true }) do
			for _, target in ipairs({ false, true }) do
				for _, group in ipairs({ "solo", "party", "raid" }) do
					for _, mount in ipairs({ false, true }) do
						env._combat, env._target, env._group, mounted = combat, target, group, mount
						U.SetUnit(env, "target", target and { name = "Kodo", healthMax = 1 } or nil)
						local shows = env.SecureCmdOptionParse(driver)
						assert(OPPOSITE[shows] and env.SecureCmdOptionParse(hidden) == OPPOSITE[shows], rule .. ": the hidden driver " .. hidden
							.. " reads the opposite of " .. driver .. " in combat " .. tostring(combat) .. ", target " .. tostring(target) .. ", " .. group .. ", mounted " .. tostring(mount))
					end
				end
			end
		end
	end
end
env._combat = false
print("test-unitframes-hidden-spot: ok")
