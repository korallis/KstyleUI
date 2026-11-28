-- test-actionbars.lua: KstyleUI_ActionBars builds its secure bars on Enable, pages bar 1, mirrors keybinds, hides Blizzard's bars and stays out of gamepad mode's way.
local AB = dofile("Tools/regression/actionbars_env.lua")
local fs = dofile("Tools/regression/fs.lua")
local W = AB.W

local function near(a, b)
	return math.abs(a - b) < 1e-6
end

local function logged(env, text)
	for _, entry in ipairs(env.KstyleUIDB.devlog) do
		if tostring(entry.message):find(text, 1, true) then
			return true
		end
	end
	return false
end

-- Off by default: the module registers, builds nothing and binds nothing until it is switched on.
do
	local env, K, ns = AB.New()
	assert(K.Modules.IsEnabled("ActionBars") == false, "the module is off in code")
	assert(ns.bars == nil or next(ns.bars) == nil, "no bars while off")
	assert(next(env._game.overrides) == nil, "no override bindings while off")
	assert(K.Options.Get("ActionBars"), "the settings schema is registered")
	assert(type(K.Options.Preview("ActionBars")) == "function", "the settings window gets a live preview")
	-- KSTY-60 item 6: bar 3 on the left rail meets the mid-left party, so its switch says it lowers the largest size.
	local bar3 = K.Options.Row("ActionBars", "bar3.enabled")
	assert(bar3 and bar3.help:find("largest HUD size", 1, true), "bar 3's switch says it lowers the largest HUD size")
	assert(K.Options.Row("ActionBars", "bar4.enabled").help == K.L["Turns this bar on or off."], "the other bars keep the plain help")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Enable builds bars 1 and 2, the pet and stance bars and (the owner's picture, LEE-20) bars 4 and 5 in the right rail,
-- each a scalable Layout element at its layout position.
do
	local env, K, ns = AB.New()
	AB.Enable(env, K)
	assert(K.Modules.IsRunning("ActionBars"), "Enable ran: " .. AB.Errors(env))
	for _, key in ipairs({ "bar1", "bar2", "bar4", "bar5", "pet", "stance" }) do
		assert(ns.bars[key], key .. " is built")
	end
	for _, key in ipairs({ "bar3", "bar6" }) do
		assert(ns.bars[key] == nil, key .. " is off by default and costs nothing")
	end
	local found = {}
	for _, element in ipairs(K.Layout.Elements()) do
		found[element.key] = element
	end
	for _, key in ipairs({ "actionbars.bar1", "actionbars.bar2", "actionbars.pet", "actionbars.stance" }) do
		local element = found[key]
		assert(element, key .. " registered with Layout")
		assert(element.module == "ActionBars" and element.opts.scalable == true, key .. " is a scalable ActionBars element")
		assert(element.label == K.Setup.Layouts.Element(key).label, key .. " uses the setup's label")
		local settings = K.Layout.Get(key)
		local default = K.Setup.Layouts.Place("DPS", "medallions", K.Scale.Aspect(), key, K.Scale.Band())
		assert(settings.anchor == default.anchor and settings.x == default.x and settings.y == default.y, key .. " starts at the Medallions position")
	end
	local bar1 = ns.bars.bar1
	local _, _, cell, spacing = K.Setup.Layouts.ActionBarGrid(K.Scale.Aspect(), "actionbars.bar1")
	local pitch = cell + spacing
	local size = K.Widgets.Snap(bar1.header, cell)
	local width = K.Widgets.Snap(bar1.header, 11 * pitch) + size
	assert(near(bar1.holder:GetWidth(), width) and near(bar1.holder:GetHeight(), size), "bar 1 encloses twelve slab sockets at the slab's pitch")
	local button = bar1.buttons[3]
	assert(near(button:GetWidth(), size), "the slab's sockets snap to physical pixels")
	local point, relative, _, x, y = button:GetPoint(1)
	assert(point == "TOPLEFT" and relative == bar1.header and near(x, K.Widgets.Snap(bar1.header, 2 * pitch)) and near(y, 0), "the third button sits two slab steps right")
	assert(button._template == "SecureActionButtonTemplate", "buttons are KstyleUI's own secure action buttons")
	assert(button:GetName() == "KstyleUI_ActionBar1Button3")
	assert(button:GetAttribute("type") == "action" and button:GetAttribute("useparent-actionpage") == true and button:GetID() == 3)
	assert(bar1.header:GetAttribute("actionpage") == 1 and ns.bars.bar2.header:GetAttribute("actionpage") == 6, "bar 2 shows page 6")
	local _, petWidth, petHeight = K.Setup.Layouts.MedallionsSide(K.Scale.Aspect(), "actionbars.pet")
	assert(near(ns.bars.pet.holder:GetWidth(), petWidth) and near(ns.bars.pet.holder:GetHeight(), petHeight), "the pet bar is the Medallions side grid's two rows, the footprint the layouts plan for it")
	local bar2 = ns.bars.bar2
	assert(near(bar2.holder:GetWidth(), width) and near(bar2.holder:GetHeight(), size), "bar 2 uses the same measured row as bar 1")
	assert(ns.defaults.bar3.rows == 1 and ns.defaults.bar4.rows == 12 and ns.defaults.bar5.rows == 12, "bar 3 is a row too; bars 4 and 5 are columns, as the layouts stand them in the right rail")
	for _, key in ipairs({ "bar4", "bar5" }) do
		local bar = ns.bars[key]
		assert(ns.defaults[key].enabled == true and ns.defaults[key].showEmpty == false, key .. " is on and draws only its filled slots at rest: the owner's ruling (KSTY-34) hides the 23 empty squares in the rail")
	assert(ns.defaults.bar1.showEmpty == true and ns.defaults.bar2.showEmpty == true, "the centre bars keep drawing their empty slots, as the picture shows")
		assert(near(ns.defaults[key].size, 36.7) and near(ns.defaults[key].spacing, 4.6), key .. " has the centre bars' 36.7-unit slots 4.6 apart, 72 px at the picture's scale")
		assert(near(bar.holder:GetWidth(), K.Widgets.Snap(bar.header, 36.7)) and near(bar.holder:GetHeight(), K.Widgets.Snap(bar.header, 11 * 41.3) + K.Widgets.Snap(bar.header, 36.7)), key .. " is a column of twelve 36.7-unit slots on one cumulative 41.3-unit pitch, as bars 1 and 2 stand (72 px a step on the picture's screen)")
	end
	assert(#env._blocked == 0 and #env._errors == 0, AB.Errors(env))
end

-- Blizzard's main, multi, pet and stance bars are reparented to a hidden frame through Safe, deferred a frame.
do
	local env, K = AB.New()
	K.Modules.Enable("ActionBars")
	assert(not K.Safe.IsHidden(env.MainActionBar), "hiding waits a frame")
	env.RunTimers()
	for _, name in ipairs({ "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar" }) do
		assert(K.Safe.IsHidden(env[name]), name .. " is hidden")
	end
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(not K.Safe.IsHidden(env.MainActionBar) and env.MainActionBar:GetParent() == env.UIParent, "turning the module off restores Blizzard's bars")
	assert(next(env._game.overrides) == nil, "and clears the override bindings")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Keybinds mirror Blizzard's binding names: every key the player bound clicks KstyleUI's button instead.
do
	local env, K, ns = AB.New({
		setup = function(e)
			e._game.bindings.ACTIONBUTTON1 = { "1", "SHIFT-Q" }
			e._game.bindings.MULTIACTIONBAR1BUTTON2 = { "CTRL-2" }
			e._game.bindings.ACTIONBUTTON2 = { "BUTTON4" }
		end,
	})
	AB.Slot(env, 1, { texture = 135489, type = "spell", id = 100 })
	AB.Enable(env, K)
	assert(AB.PressKey(env, "1") and AB.Used(env) == 1, "key 1 uses slot 1")
	assert(AB.PressKey(env, "SHIFT-Q") and AB.Used(env) == 1, "a second key for the same binding works too")
	assert(AB.PressKey(env, "CTRL-2") and AB.Used(env) == 62, "bar 2's second button uses slot 62")
	local b1 = AB.Button(ns, "bar1", 1)
	assert(b1.hotkey:GetText() == "1", "the first key is the hotkey text")
	assert(AB.Button(ns, "bar1", 2).hotkey:GetText() == "M4", "mouse buttons are shortened")
	env._game.bindings.ACTIONBUTTON1 = { "F" }
	env.SetCombat(true)
	env.FireEvent("UPDATE_BINDINGS")
	assert(#env._blocked == 0, "a binding change in combat waits: " .. table.concat(env._blocked, ", "))
	assert(AB.PressKey(env, "1"), "the old key still works until combat ends")
	env.SetCombat(false)
	assert(AB.PressKey(env, "F") and not AB.PressKey(env, "1"), "after combat the new key replaces the old one")
	assert(b1.hotkey:GetText() == "F")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Paging: stance, form, stealth and possess bonus bars swap bar 1 through a secure state driver, in combat too.
do
	local env, K, ns = AB.New({
		class = "WARRIOR",
		setup = function(e)
			e._game.bindings.ACTIONBUTTON1 = { "1" }
		end,
	})
	AB.Slot(env, 73, { texture = 132355, type = "spell", id = 2457 })
	AB.Enable(env, K)
	local header = ns.bars.bar1.header
	assert(env.Driver(header, "page"):find("[bonusbar:1] 7", 1, true), "bar 1 has a paging driver")
	assert(env.Driver(ns.bars.bar2.header, "page") == nil, "bar 2 does not page")
	local b1 = AB.Button(ns, "bar1", 1)
	assert(b1.slot == 1)
	env.SetCombat(true)
	env._game.bonusbar, env._game.bonus = 1, 7
	env.RunStateDrivers()
	assert(header:GetAttribute("actionpage") == 7, "battle stance shows page 7")
	assert(b1.slot == 73, "the button follows the page")
	assert(W.LastCall(b1.icon, "SetTexture")[1] == 132355, "and shows the paged action's icon")
	assert(AB.PressKey(env, "1") and AB.Used(env) == 73, "the key casts what the button shows")
	env._game.bonusbar, env._game.bonus = nil, nil
	env._game.possess = true
	env._game.bonus = 11
	env.RunStateDrivers()
	assert(header:GetAttribute("actionpage") == 11, "a possess shows the possess page")
	env._game.possess, env._game.bonus = false, nil
	env.RunStateDrivers()
	assert(header:GetAttribute("actionpage") == 1 and b1.slot == 1, "back to page 1")
	assert(#env._blocked == 0, "paging in combat makes no protected call: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	assert(#env._errors == 0, AB.Errors(env))
end

-- Paging rules are settings: switching stance paging off rebuilds the driver out of combat; bad custom conditions fall back.
do
	local env, K, ns = AB.New({ class = "ROGUE" })
	AB.Enable(env, K)
	local header = ns.bars.bar1.header
	assert(env.Driver(header, "page"):find("[bonusbar:1] 7", 1, true), "a rogue's stealth pages bar 1")
	env.SetCombat(true)
	K.Options.Write("ActionBars", "bar1.pageStealth", false)
	assert(#env._blocked == 0, "a paging change in combat waits")
	env.SetCombat(false)
	assert(not env.Driver(header, "page"):find("bonusbar:1", 1, true), "stealth paging is off after combat")
	K.Options.Write("ActionBars", "bar1.paging", "[mod:alt] 2; 1")
	assert(env.Driver(header, "page") == "[mod:alt] 2; 1", "custom conditions replace the rules")
	env._game.mod = "alt"
	env.RunStateDrivers()
	assert(header:GetAttribute("actionpage") == 2)
	K.Options.Write("ActionBars", "bar1.paging", "[bogus 2; 1")
	assert(env.Driver(header, "page") ~= "[bogus 2; 1", "conditions the game cannot parse are not used")
	assert(logged(env, "paging conditions"), "and the fallback is logged")
	K.Options.Write("ActionBars", "bar2.paging", "[mod:alt] 4; 6")
	assert(env.Driver(ns.bars.bar2.header, "page") == "[mod:alt] 4; 6", "any bar can take custom paging")
	assert(#env._errors == 0, AB.Errors(env))
end

-- The v3 mockup drew a dark glass strip behind each action bar row, 3 units beyond the buttons with 6-unit
-- chamfers. Lumen's sockets float with no strip, so every bar starts without one; the toggle still draws it.
do
	local env, K, ns = AB.New()
	AB.Enable(env, K)
	local bar1, pet = ns.bars.bar1, ns.bars.pet
	local backing = bar1.backing
	assert(backing and not backing:IsShown(), "bar 1 has no strip by default: the Lumen sockets float")
	K.Options.Write("ActionBars", "slab", false)
	K.Options.Write("ActionBars", "bar1.backing", true)
	assert(backing:IsShown() and backing:GetParent() == bar1.header, "switched on, bar 1's strip sits on its header, so it fades with the bar")
	assert(backing.chrome and backing.chrome.fillName == "buttonFill" and near(backing.chrome:Chamfer(), 3 * K.Widgets.Border(backing)), "the strip is the button body, its ends rounded by the shared rule: the socket grade's three border lines (the owner's picture, 2026-11-09)")
	local p1, p2 = backing._points[1], backing._points[2]
	assert(p1[1] == "TOPLEFT" and p1[2] == bar1.header and near(p1[4], -3) and near(p1[5], 3), "the strip starts 3 units outside the buttons' top left, the mockup's 3 units above the buttons")
	assert(p2[1] == "BOTTOMRIGHT" and p2[2] == bar1.header and near(p2[4], 3) and near(p2[5], -3), "and ends 3 units outside their bottom right")
	assert(backing:GetFrameLevel() < bar1.buttons[1]:GetFrameLevel(), "the strip draws behind the buttons")
	assert(pet.backing and not pet.backing:IsShown(), "the pet bar has no strip by default")
	K.Options.Write("ActionBars", "bar1.backing", false)
	assert(not backing:IsShown(), "the toggle hides the strip")
	K.Options.Write("ActionBars", "pet.backing", true)
	assert(pet.backing:IsShown(), "and shows it on another bar")
	assert(K.Options.Row("ActionBars", "bar1.backing") and K.Options.Row("ActionBars", "bar1.backing").type == "toggle", "the strip is a per-bar toggle")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Settings reshape a bar out of combat: buttons shown, rows, size and spacing; enabling bar 3 builds it.
do
	local env, K, ns = AB.New()
	AB.Enable(env, K)
	K.Options.Write("ActionBars", "slab", false)
	-- Detaching seeds the slab's socket size; this block reshapes from the bar's own grid.
	local own = K.Setup.Layouts.Grid("actionbars.bar1")
	K.Options.Write("ActionBars", "bar1.size", own.size)
	K.Options.Write("ActionBars", "bar1.spacing", own.spacing)
	local bar1 = ns.bars.bar1
	env.SetCombat(true)
	K.Options.Write("ActionBars", "bar1.buttons", 6)
	assert(#env._blocked == 0, "a layout change in combat waits: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	local grid = K.Setup.Layouts.Grid("actionbars.bar1")
	local pitch = grid.size + grid.spacing
	local size = K.Widgets.Snap(bar1.header, grid.size)
	assert(near(bar1.holder:GetWidth(), K.Widgets.Snap(bar1.header, 5 * pitch) + size), "six tiles wide")
	assert(bar1.buttons[6]:IsShown() and not bar1.buttons[7]:IsShown(), "buttons past the count hide")
	K.Options.Write("ActionBars", "bar1.rows", 2)
	assert(near(bar1.holder:GetWidth(), K.Widgets.Snap(bar1.header, 2 * pitch) + size) and near(bar1.holder:GetHeight(), K.Widgets.Snap(bar1.header, pitch) + size), "two rows of three tiles")
	K.Options.Write("ActionBars", "bar1.size", 40)
	K.Options.Write("ActionBars", "bar1.spacing", 6)
	assert(near(bar1.buttons[1]:GetWidth(), 40) and near(bar1.holder:GetWidth(), 3 * 40 + 2 * 6))
	K.Options.Write("ActionBars", "bar3.enabled", true)
	local bar3 = ns.bars.bar3
	assert(bar3 and near(bar3.holder:GetWidth(), 489) and near(bar3.holder:GetHeight(), 38), "bar 3 is a row of 12, its slot over bar 2")
	assert(bar3.header:GetAttribute("actionpage") == 5)
	assert(K.Layout.Live("actionbars.bar3"), "a bar switched on has a mover in Layout Mode")
	K.Options.Write("ActionBars", "bar3.enabled", false)
	assert(env.Driver(bar3.header, "visibility") == "hide", "a bar switched off hides")
	assert(not K.Layout.Live("actionbars.bar3"), "and leaves Layout Mode and the Elements page")
	assert(#env._errors == 0, AB.Errors(env))
end

-- Gamepad mode (Review Focus 4): KstyleUI hides its bars and drops its bindings, waits for combat to end, and never touches the gamepad bars.
do
	local env, K, ns = AB.New({
		setup = function(e)
			e._game.bindings.ACTIONBUTTON1 = { "1" }
		end,
	})
	AB.Enable(env, K)
	assert(AB.PressKey(env, "1"))
	env.SetCombat(true)
	env._game.style = 1
	env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0)
	assert(#env._blocked == 0, "a transition in combat makes no protected call: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	assert(not AB.PressKey(env, "1"), "gamepad mode drops KstyleUI's override bindings")
	for key, bar in pairs(ns.bars) do
		assert(env.Driver(bar.header, "visibility") == "hide", key .. " hides in gamepad mode")
	end
	assert(logged(env, "gamepad"), "the switch is logged")
	env._game.style = 0
	env.FireEvent("INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
	assert(AB.PressKey(env, "1"), "keyboard mode brings the bindings back")
	assert(env.Driver(ns.bars.bar1.header, "visibility") == "show")
	assert(#env._errors == 0, AB.Errors(env))
end

do
	local env, K, ns = AB.New({
		setup = function(e)
			e._game.style = 1
			e._game.bindings.ACTIONBUTTON1 = { "1" }
		end,
	})
	AB.Enable(env, K)
	assert(not AB.PressKey(env, "1") and env.Driver(ns.bars.bar1.header, "visibility") == "hide", "starting in gamepad mode binds and shows nothing")
end

-- The module's code never names a frame or function of Blizzard_GamepadActionBars.
do
	local names = {}
	local list = assert(io.open("Tools/data/gamepad_actionbar_names.txt", "rb"))
	for name in list:read("*a"):gmatch("[^\r\n]+") do
		if name:sub(1, 1) ~= "#" then
			names[name] = true
		end
	end
	list:close()
	assert(names.GamepadActionBarMixin, "Tools/data/gamepad_actionbar_names.txt lists Blizzard_GamepadActionBars' names")
	for _, file in ipairs(fs.list("KstyleUI_ActionBars", { match = "*.lua" })) do
		local path = "KstyleUI_ActionBars/" .. file
		local handle = assert(io.open(path, "rb"))
		local text = handle:read("*a")
		handle:close()
		assert(not text:find("Gamepad[%w_]*ActionBar"), path .. " names a gamepad action bar")
		for word in text:gmatch("[%a_][%w_]*") do
			assert(not names[word], path .. " names " .. word .. " from Blizzard_GamepadActionBars")
		end
	end
end

-- A reload in combat: Enable at PLAYER_LOGIN builds the secure bars at once, the one time that is allowed.
do
	local env, K, ns = AB.New({
		combatAtLogin = true,
		saved = { version = 2, profiles = { Default = { ActionBars = { enabled = true } } }, characters = { ["Realm-Tester"] = "Default" } },
		setup = function(e)
			e._game.bindings.ACTIONBUTTON1 = { "1" }
		end,
	})
	assert(K.Modules.IsRunning("ActionBars"), "the module started at login: " .. AB.Errors(env))
	assert(ns.bars.bar1 and AB.PressKey(env, "1"), "the bars and bindings exist during the fight")
	assert(#env._blocked == 0, "nothing was blocked: " .. table.concat(env._blocked, ", "))
	env.SetCombat(false)
	assert(#env._errors == 0, AB.Errors(env))
end

-- A client with fewer action slots: bar 6's page does not exist, so its buttons stay empty without errors.
do
	local env, K, ns = AB.New({ maxSlot = 132 })
	AB.Enable(env, K)
	K.Options.Write("ActionBars", "bar6.enabled", true)
	env.FireEvent("ACTIONBAR_UPDATE_COOLDOWN")
	env.FireEvent("ACTIONBAR_SLOT_CHANGED", 0)
	assert(ns.bars.bar6 and #env._errors == 0, AB.Errors(env))
	assert(logged(env, "slot 145"), "the missing slots are logged")
end

-- The settings page: the bar picker shows one bar's rows at a time, and the window opens the page with its preview.
do
	local env, K, ns = AB.New()
	AB.Enable(env, K)
	assert(K.Options.Open("ActionBars"), "the settings window opens on the action bars page")
	local Model = env._addons.KstyleUI_Options.Model
	local function VisibleKeys()
		local keys = {}
		for _, item in ipairs(Model.Visible(Model.SchemaItems("ActionBars", K.Options.Get("ActionBars"), "ActionBars"))) do
			if item.key then
				keys[item.key] = true
			end
		end
		return keys
	end
	local keys = VisibleKeys()
	assert(keys["bar1.buttons"] and keys["bar1.pageStealth"] and keys["text.count.size"] and keys.accent, "bar 1's rows and the shared rows show")
	assert(not keys["bar2.buttons"] and not keys["pet.size"], "other bars' rows hide")
	assert(not keys["bar1.fadeAlpha"], "the faded opacity shows only with the fade on")
	K.Options.Write("ActionBars", "editBar", "pet")
	keys = VisibleKeys()
	assert(keys["pet.buttons"] and not keys["bar1.buttons"] and not keys["pet.paging"], "the pet bar has no paging rows")
	assert(#env._errors == 0, AB.Errors(env))
	assert(#ns.actionButtons > 0)
end

-- Under Frames bars 1 and 2 are twelve tray tiles at the KSTY-44 tray's pitch, the pet bar is three rows of four
-- and the page keeps every tray control in one Tray section.
do
	local env, K, ns = AB.New()
	AB.Enable(env, K)
	K.Options.Write("HudStyle", "style", "frames")
	K.Options.Write("ActionBars", "trayColumn", false)
	local bar1 = ns.bars.bar1
	local grid = K.Setup.Layouts.Grid("actionbars.bar1")
	local size = K.Widgets.Snap(bar1.header, grid.size)
	assert(near(bar1.holder:GetWidth(), K.Widgets.Snap(bar1.header, 11 * (grid.size + grid.spacing)) + size) and near(bar1.holder:GetHeight(), size), "bar 1 encloses twelve tray tiles at the KSTY-44 tray's pitch")
	assert(near(ns.bars.pet.holder:GetWidth(), 129) and near(ns.bars.pet.holder:GetHeight(), 96), "the pet bar is three rows of four beside the tray")
	local section, trays = nil, 0
	for _, row in ipairs(K.Options.Get("ActionBars")) do
		if row.type == "header" then section = row.label; if section == K.L["Tray"] then trays = trays + 1 end end
		if row.key == "useTray" or row.key == "tray" or row.key == "trayColumn" then assert(section == K.L["Tray"], "keep every tray control in the same Tray section") end
	end
	assert(trays == 1, "the Action Bars page has one Tray section")
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
end

print("action bars ok")
