-- test-bags-part-failure.lua: a Bags part that throws while it starts is stopped again and left out, and the other parts
-- start and work. The error is still reported, events, settings and theme changes reach only the parts that started, and
-- switching Bags off stops only those, in reverse. A failed bag window gives Blizzard's bags back. Turned on again, every
-- part starts. While Bags stands down for the gamepad, settings still reach the bag and bank windows.
local B = dofile("Tools/regression/bags_env.lua")
local W = B.W

local NAMES = { "Inventory", "Bank", "Junk", "Alts" }
local HOOKS = { "Enable", "Disable", "SettingsChanged" }

local function Errors(env)
	local out = {}
	for _, err in ipairs(env._errors) do
		out[#out + 1] = tostring(err)
	end
	return table.concat(out, " | ")
end

local function Run(env)
	env.RunTimers()
	W.Settle(env)
end

local function Bags(fail, how)
	local env, K, ns = B.New({ enable = false, bags = { [0] = { size = 16, items = { [1] = B.Item("junk"), [2] = B.Item("potion") } } } })
	local calls, order = {}, {}
	local run = { fail = fail }
	for _, name in ipairs(NAMES) do
		local part = ns[name]
		calls[name] = {}
		for _, hook in ipairs(HOOKS) do
			local original = part[hook]
			if original then
				calls[name][hook] = 0
				part[hook] = function(...)
					calls[name][hook] = calls[name][hook] + 1
					order[#order + 1] = name .. "." .. hook
					if hook == "Enable" and run.fail == name and how == "early" then
						error("injected bags part failure: " .. name)
					end
					local a, b = original(...)
					if hook == "Enable" and run.fail == name and how == "late" then
						error("injected bags part failure: " .. name)
					end
					return a, b
				end
			end
		end
	end
	return env, K, ns, { calls = calls, order = order, run = run }
end

local function Reset(calls)
	for _, name in ipairs(NAMES) do
		for hook in pairs(calls[name]) do
			calls[name][hook] = 0
		end
	end
end

local function Clear(list)
	for i = #list, 1, -1 do
		list[i] = nil
	end
end

local function Expect(calls, hook, want, label)
	local got, expected = {}, {}
	for _, name in ipairs(NAMES) do
		if calls[name][hook] then
			got[#got + 1] = name .. "=" .. calls[name][hook]
			expected[#expected + 1] = name .. "=" .. (want[name] or 0)
		end
	end
	got, expected = table.concat(got, " "), table.concat(expected, " ")
	assert(got == expected, label .. ": " .. hook .. " calls: want " .. expected .. ", got " .. got)
end

local function Each(names, except)
	local out = {}
	for _, name in ipairs(names) do
		if name ~= except then
			out[name] = 1
		end
	end
	return out
end

local function Taken(env, K)
	return K.Safe.IsHidden(env.ContainerFrameCombinedBags) and K.Safe.IsHidden(env.ContainerFrameContainer)
end

local function Shown(window)
	return window ~= nil and window.panel:IsShown() == true
end

local function Play(env, K, ns)
	local out = {}
	out.bagsTaken = tostring(Taken(env, K))
	env.ToggleAllBags()
	Run(env)
	out.bagWindow = tostring(Shown(ns.Inventory.window))
	env.ToggleAllBags()
	Run(env)
	local sold = B.Count(env, "SellAllJunkItems")
	env.SetMerchant(true)
	Run(env)
	out.junkSold = tostring(B.Count(env, "SellAllJunkItems") > sold)
	env.SetMerchant(false)
	Run(env)
	out.bankTaken = tostring(K.Safe.IsHidden(env.BankFrame))
	env.SetBank(true)
	Run(env)
	out.bankWindow = tostring(Shown(ns.Bank.window))
	out.bankOpensBags = tostring(Shown(ns.Inventory.window))
	env.SetBank(false)
	Run(env)
	out.alts = tostring(#ns.Alts.Characters() > 0)
	local keys = {}
	for key in pairs(out) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	for i, key in ipairs(keys) do
		keys[i] = key .. "=" .. out[key]
	end
	return table.concat(keys, " ")
end

local LOST_WHEN_FAILED = {
	Inventory = { bagsTaken = "false", bagWindow = "false", bankOpensBags = "false" },
	Bank = { bankTaken = "false", bankWindow = "false", bankOpensBags = "false" },
	Junk = { junkSold = "false" },
	Alts = { alts = "false" },
}

local function Without(healthy, failing)
	local out = {}
	for pair in healthy:gmatch("%S+") do
		local key, value = pair:match("^([^=]+)=(.*)$")
		out[#out + 1] = key .. "=" .. (LOST_WHEN_FAILED[failing][key] or value)
	end
	return table.concat(out, " ")
end

local healthy
do
	local env, K, ns, probe = Bags()
	B.Enable(env, K)
	assert(#env._errors == 0, "the reference starts cleanly: " .. Errors(env))
	Expect(probe.calls, "Enable", Each(NAMES), "reference")
	healthy = Play(env, K, ns)
	assert(healthy == "alts=true bagWindow=true bagsTaken=true bankOpensBags=true bankTaken=true bankWindow=true junkSold=true",
		"every part works on a clean start: " .. healthy)

	env.SetGamepad(true)
	Run(env)
	Reset(probe.calls)
	K.Options.Write("Bags", "nearestCorner", not K.Store.Module("Bags").nearestCorner)
	Run(env)
	Expect(probe.calls, "SettingsChanged", Each({ "Inventory", "Bank" }), "standing down")
	assert(#env._errors == 0, "the reference stands down cleanly: " .. Errors(env))
end

for _, failing in ipairs(NAMES) do
	for _, how in ipairs({ "late", "early" }) do
		local label = failing .. " (" .. how .. ")"
		local env, K, ns, probe = Bags(failing, how)
		local calls = probe.calls
		local without = Without(healthy, failing)
		local function Contained(errors)
			assert(#env._errors == errors and Errors(env):find("injected bags part failure: " .. failing, 1, true),
				label .. ": the part's own error is reported, and only it: " .. Errors(env))
			assert(K.Modules.IsRunning("Bags") and not K.Modules.HasFailed("Bags"), label .. ": Bags keeps running")
			Expect(calls, "Enable", Each(NAMES), label)
			Expect(calls, "Disable", { [failing] = 1 }, label .. ": the failed part is stopped again, and only it")
			Reset(calls)
			local got = Play(env, K, ns)
			assert(got == without, label .. ": the other parts work and the failed one gives nothing\nwant " .. without .. "\ngot  " .. got)
			Expect(calls, "Enable", {}, label .. ": playing starts nothing")
			Expect(calls, "Disable", {}, label .. ": playing stops nothing")
			assert(#env._errors == errors, label .. ": playing raises nothing: " .. Errors(env))
		end

		B.Enable(env, K)
		Contained(1)

		local bagWindow = ns.Inventory.window
		if failing == "Inventory" and bagWindow then
			env.SetMerchant(true)
			Run(env)
			assert(not bagWindow.junkButton:IsShown(), label .. ": the failed bag window does not follow a merchant visit")
			env.SetMerchant(false)
			Run(env)
		end

		Reset(calls)
		K.Options.Write("Bags", "nearestCorner", not K.Store.Module("Bags").nearestCorner)
		Run(env)
		Expect(calls, "SettingsChanged", Each({ "Inventory", "Bank" }, failing), label .. ": a setting reaches the running windows only")
		for _, name in ipairs({ "Inventory", "Bank" }) do
			local window = ns[name].window
			if window then
				local painted, rescaled, laying = 0, 0, false
				local layout, paint, rescale = window.Layout, window.Paint, window.ScaleChanged
				window.Layout = function(...)
					laying = true
					layout(...)
					laying = false
				end
				window.Paint = function(...)
					if not laying then
						painted = painted + 1
					end
					return paint(...)
				end
				window.ScaleChanged = function(...)
					rescaled = rescaled + 1
					return rescale(...)
				end
				K.Callbacks.Fire("ThemeChanged")
				K.Callbacks.Fire("LayoutChanged", ns[name].KEY)
				Run(env)
				window.Layout, window.Paint, window.ScaleChanged = nil, nil, nil
				local want = name == failing and 0 or 1
				assert(painted == want and rescaled == want, label .. ": Bags paints and rescales the " .. name
					.. " window only while it runs: painted " .. painted .. ", rescaled " .. rescaled)
			end
		end
		assert(#env._errors == 1, label .. ": the running parts take changes without errors: " .. Errors(env))

		Reset(calls)
		Clear(probe.order)
		K.Modules.Disable("Bags")
		Run(env)
		local stops = {}
		for i = #NAMES, 1, -1 do
			if NAMES[i] ~= failing then
				stops[#stops + 1] = NAMES[i] .. ".Disable"
			end
		end
		assert(table.concat(probe.order, " ") == table.concat(stops, " "),
			label .. ": switching Bags off stops only the parts that started, in reverse: " .. table.concat(probe.order, " "))
		assert(not K.Modules.IsRunning("Bags") and #env._errors == 1, label .. ": Bags switches off cleanly: " .. Errors(env))
		assert(not Taken(env, K) and not K.Safe.IsHidden(env.BankFrame), label .. ": and gives Blizzard back its bags and bank")

		Reset(calls)
		B.Enable(env, K)
		Contained(2)
		K.Modules.Disable("Bags")
		Run(env)

		probe.run.fail = nil
		Reset(calls)
		B.Enable(env, K)
		assert(K.Modules.IsRunning("Bags") and #env._errors == 2, label .. ": with the failure gone, Bags starts cleanly: " .. Errors(env))
		Expect(calls, "Disable", {}, label .. ": nothing is stopped on a clean start")
		local got = Play(env, K, ns)
		assert(got == healthy, label .. ": every part works again\nwant " .. healthy .. "\ngot  " .. got)
		K.Modules.Disable("Bags")
		Run(env)
		assert(#env._errors == 2, label .. ": the clean run raises nothing: " .. Errors(env))
	end
end

do
	local env, K, ns, probe = Bags(nil, "early")
	B.Enable(env, K)
	env.SetGamepad(true)
	Run(env)
	probe.run.fail = "Bank"
	Reset(probe.calls)
	env.SetGamepad(false)
	Run(env)
	assert(#env._errors == 1 and Errors(env):find("injected bags part failure: Bank", 1, true), "the switch back reports the bank's error: " .. Errors(env))
	assert(K.Modules.IsRunning("Bags") and Taken(env, K), "Bags runs and holds Blizzard's bags")
	Expect(probe.calls, "Disable", { Bank = 1 }, "the bank is stopped again, and only it")
	local got = Play(env, K, ns)
	assert(got == Without(healthy, "Bank"), "the bags work without the bank: " .. got)
	probe.run.fail = nil
	env.SetGamepad(true)
	Run(env)
	env.SetGamepad(false)
	Run(env)
	got = Play(env, K, ns)
	assert(got == healthy and #env._errors == 1, "the next switch back starts the bank again: " .. got .. " " .. Errors(env))
end

do
	local env, K, ns = Bags()
	B.Enable(env, K)
	K.Modules.Disable("Bags")
	Run(env)
	local scan = ns.Alts.ScanBags
	ns.Alts.ScanBags = function()
		error("injected alts scan failure")
	end
	B.Enable(env, K)
	assert(Errors(env):find("injected alts scan failure", 1, true) and K.Modules.IsRunning("Bags"), "the scan's error is reported and Bags runs")
	assert(#ns.Alts.Characters() == 0, "counts whose scan throws while they start hold no characters, though their stop scans again")
	K.Modules.Disable("Bags")
	Run(env)
	assert(#ns.Alts.Characters() == 0, "and off, Bags keeps no counts")
	ns.Alts.ScanBags = scan
end

do
	local env, K, ns = Bags()
	local button = K.Widgets.Button
	local broken = true
	K.Widgets.Button = function(parent, opts, ...)
		if broken and type(opts) == "table" and opts.text == "Sell junk" then
			broken = false
			error("injected sell junk button failure")
		end
		return button(parent, opts, ...)
	end
	B.Enable(env, K)
	assert(#env._errors == 1 and K.Modules.IsRunning("Bags") and not Taken(env, K), "the bag window fails once and Blizzard keeps its bags: " .. Errors(env))
	assert(K.Layout.Live(ns.Inventory.KEY) == false and K.Layout.Live(ns.Bank.KEY) == true, "Layout Mode shows no mover for the half-built bag window")
	K.Modules.Disable("Bags")
	Run(env)
	B.Enable(env, K)
	local got = Play(env, K, ns)
	assert(got == healthy and #env._errors == 1, "on again, the bag window builds in full and works: " .. got .. " " .. Errors(env))
end

do
	local env, K, ns = Bags()
	local button = K.Widgets.Button
	K.Widgets.Button = function(parent, opts, ...)
		if type(opts) == "table" and opts.text == "Buy tab" then
			error("injected buy tab button failure")
		end
		return button(parent, opts, ...)
	end
	B.Enable(env, K)
	K.Widgets.Button = button
	assert(#env._errors == 1 and K.Modules.IsRunning("Bags"), "the bank window fails while it builds: " .. Errors(env))
	assert(K.Layout.Live(ns.Bank.KEY) == false and K.Layout.Live(ns.Inventory.KEY) == true, "Layout Mode shows no mover for the half-built bank window")
end

do
	local env, K, ns = B.New({ enable = false, bags = { [0] = { size = 16, items = { [1] = B.Item("potion") } } },
		bank = { [6] = { size = 24, items = { [1] = B.Item("cloth", { count = 7 }) } } }, bankTabs = { [B.BANK.Character] = { 6 } } })
	ns.Bank.Enable = function()
		error("injected bags part failure: Bank")
	end
	B.Enable(env, K)
	local me = K.Store.Account().inventory.characters[next(K.Store.Account().inventory.characters)]
	env.SetBank(true)
	Run(env)
	assert(me.bank[4306] == 7, "with the bank failed, the counts still read the bank on a visit")
	env._bank[6].items[2] = B.Item("potion", { count = 4 })
	env.FireEvent("PLAYERBANKSLOTS_CHANGED", 2)
	env.SetBank(false)
	Run(env)
	assert(me.bank[118] == 4, "and follow a change made during the visit")
end

do
	local env, K = B.New({ enable = false, bags = { [0] = { size = 16, items = { [1] = B.Item("potion") } } },
		bank = { [6] = { size = 24, items = { [1] = B.Item("cloth", { count = 7 }) } } }, bankTabs = { [B.BANK.Character] = { 6 } } })
	B.Enable(env, K)
	local me = K.Store.Account().inventory.characters[next(K.Store.Account().inventory.characters)]
	env.SetBank(true)
	Run(env)
	K.Modules.Disable("Bags")
	env.SetBank(false)
	Run(env)
	B.Enable(env, K)
	env._bank[6].items[1] = nil
	env.FireEvent("PLAYERBANKSLOTS_CHANGED", 1)
	Run(env)
	assert(me.bank[4306] == 7, "a bank visit that ends while Bags is off is over when Bags comes back")
end

do
	local env, K, ns = Bags("Inventory", "late")
	B.Enable(env, K)
	local window = ns.Inventory.window
	local laid = 0
	local layout = window.Layout
	window.Layout = function(...)
		laid = laid + 1
		return layout(...)
	end
	K.Callbacks.Fire("ThemeChanged")
	Run(env)
	assert(laid == 0, "a theme change does not lay out the failed bag window")
	assert(K.Layout.Live(ns.Inventory.KEY) == false and K.Layout.Live(ns.Bank.KEY) == true, "Layout Mode leaves out the failed bag window, not the bank")
	K.Modules.Disable("Bags")
	Run(env)
	local bank = ns.Bank.window
	local bankLaid = 0
	local bankLayout = bank.Layout
	bank.Layout = function(...)
		bankLaid = bankLaid + 1
		return bankLayout(...)
	end
	K.Callbacks.Fire("ThemeChanged")
	Run(env)
	assert(laid == 0 and bankLaid == 0, "off, a theme change lays out no Bags window")
	window.Layout, bank.Layout = nil, nil
end

print("bags part failure ok")
