-- test-chat-part-failure.lua: a chat part that throws while it starts is stopped again and left out, and the other parts
-- and the module keep running. The error is still reported, setting changes reach only the parts that started, and
-- switching Chat off stops only those, in reverse, leaving nothing registered. Turned on again, every part starts.
-- Decided by Lee on 2026-12-05: one piece must never stop its module (AGENTS.md). Before, the core turned the whole
-- module off when any part's Start threw.
local C = dofile("Tools/regression/chat_env.lua")

local PARTS = { "Stamps", "Messages", "Panel", "Frames", "Copy", "History" }

local function Sorted(set)
	local out = {}
	for key, count in pairs(set) do
		if count ~= 0 then
			out[#out + 1] = key .. "=" .. tostring(count)
		end
	end
	table.sort(out)
	return table.concat(out, " ")
end

local function Bump(set, key)
	set[key] = (set[key] or 0) + 1
end

-- What the chat holds in the game and in the core: its events, core callbacks, EventRegistry callbacks, chat
-- filters and tab-menu entries. Owners are named so two runs compare as text.
local function Registrations(env, ns, probe)
	local function Owner(owner)
		for _, name in ipairs(PARTS) do
			if owner == ns[name] then
				return name
			end
		end
		return tostring(owner)
	end
	local events, registry, filters, menus = {}, {}, {}, {}
	for key in pairs(probe.events) do
		Bump(events, key)
	end
	for event, owners in pairs(env._callbacks) do
		for owner in pairs(owners) do
			Bump(registry, event .. ":" .. Owner(owner))
		end
	end
	for event, list in pairs(env._messageFilters) do
		filters[event] = #list
	end
	filters.names = #env._nameFilters
	for tag, list in pairs(env._menus) do
		for _, entry in ipairs(list) do
			if not entry.dead then
				Bump(menus, tag)
			end
		end
	end
	local live = {}
	for key, owner in pairs(probe.callbacks) do
		live[key:match("^[^:]+") .. ":" .. Owner(owner)] = 1
	end
	return table.concat({
		"events " .. Sorted(events),
		"callbacks " .. Sorted(live),
		"registry " .. Sorted(registry),
		"filters " .. Sorted(filters),
		"menus " .. Sorted(menus),
	}, "\n")
end

-- Core events have no public listing either: the test follows the module's own event owners (named Chat...).
local function FollowEvents(K)
	local live = {}
	local Register, RegisterUnit, Unregister, UnregisterAll = K.Events.Register, K.Events.RegisterUnit, K.Events.Unregister, K.Events.UnregisterAll
	local function Ours(owner)
		return type(owner) == "string" and owner:find("^Chat") ~= nil
	end
	K.Events.Register = function(owner, event, ...)
		if Ours(owner) then
			live[owner .. " " .. event] = true
		end
		return Register(owner, event, ...)
	end
	K.Events.RegisterUnit = function(owner, event, ...)
		if Ours(owner) then
			live[owner .. " " .. event] = true
		end
		return RegisterUnit(owner, event, ...)
	end
	K.Events.Unregister = function(owner, event)
		live[tostring(owner) .. " " .. tostring(event)] = nil
		return Unregister(owner, event)
	end
	K.Events.UnregisterAll = function(owner)
		for key in pairs(live) do
			if key:sub(1, #owner + 1) == owner .. " " then
				live[key] = nil
			end
		end
		return UnregisterAll(owner)
	end
	return live
end

-- Core callbacks have no public listing, so the test follows Register and Unregister calls from here on.
local function FollowCallbacks(K)
	local live = {}
	local Register, Unregister, UnregisterAll = K.Callbacks.Register, K.Callbacks.Unregister, K.Callbacks.UnregisterAll
	local function Key(event, owner)
		return event .. ":" .. tostring(owner)
	end
	K.Callbacks.Register = function(event, owner, fn)
		live[Key(event, owner)] = owner
		return Register(event, owner, fn)
	end
	K.Callbacks.Unregister = function(event, owner)
		live[Key(event, owner)] = nil
		return Unregister(event, owner)
	end
	K.Callbacks.UnregisterAll = function(owner)
		for key, held in pairs(live) do
			if held == owner then
				live[key] = nil
			end
		end
		return UnregisterAll(owner)
	end
	return live
end

-- A chat with every part's Start, Stop and Refresh counted. fail names a part and how it throws: "late" after its
-- Start ran in full, "early" before it did anything. absent names a part whose Start and Stop do nothing.
local function Chat(fail, how, absent)
	local env, K, ns = C.New()
	local events, callbacks = FollowEvents(K), FollowCallbacks(K)
	local calls, order = {}, {}
	local run = { fail = fail }
	for _, name in ipairs(PARTS) do
		local part = ns[name]
		calls[name] = { Start = 0, Stop = 0, Refresh = 0 }
		for _, hook in ipairs({ "Start", "Stop", "Refresh" }) do
			local original = part[hook]
			if absent == name and hook ~= "Refresh" then
				original = function() end
			end
			part[hook] = function(...)
				calls[name][hook] = calls[name][hook] + 1
				order[#order + 1] = name .. "." .. hook
				if hook == "Start" and run.fail == name and how == "early" then
					error("injected chat part failure: " .. name)
				end
				local a, b = original(...)
				if hook == "Start" and run.fail == name and how == "late" then
					error("injected chat part failure: " .. name)
				end
				return a, b
			end
		end
	end
	return env, K, ns, { calls = calls, order = order, run = run, events = events, callbacks = callbacks }
end

local function Errors(env)
	local out = {}
	for _, err in ipairs(env._errors) do
		out[#out + 1] = tostring(err)
	end
	return out
end

local function Count(calls, hook)
	local out = {}
	for _, name in ipairs(PARTS) do
		out[#out + 1] = name .. "=" .. calls[name][hook]
	end
	return table.concat(out, " ")
end

local function Expect(calls, hook, want)
	local got = Count(calls, hook)
	local expected = {}
	for _, name in ipairs(PARTS) do
		expected[#expected + 1] = name .. "=" .. (want[name] or 0)
	end
	expected = table.concat(expected, " ")
	assert(got == expected, hook .. " calls: want " .. expected .. ", got " .. got)
end

local function Each(value, except)
	local out = {}
	for _, name in ipairs(PARTS) do
		out[name] = name == except and 0 or value
	end
	return out
end

local function Clear(list)
	for i = #list, 1, -1 do
		list[i] = nil
	end
end

local function Reference(absent, settings)
	local env, K, ns, probe = Chat(nil, nil, absent)
	for key, value in pairs(settings or {}) do
		K.Options.Write("Chat", key, value)
	end
	C.Enable(env, K)
	assert(#env._errors == 0, "the reference chat starts cleanly: " .. table.concat(Errors(env), " | "))
	return Registrations(env, ns, probe)
end

local healthy = Reference()

for _, failing in ipairs(PARTS) do
	local without = Reference(failing)
	for _, how in ipairs({ "late", "early" }) do
		local label = failing .. " (" .. how .. ")"
		local env, K, ns, probe = Chat(failing, how)
		local calls = probe.calls
		local before = Registrations(env, ns, probe)
		C.Enable(env, K)

		local errors = Errors(env)
		assert(#errors == 1 and errors[1]:find("injected chat part failure: " .. failing, 1, true),
			label .. ": the part's own error is reported, and only it: " .. table.concat(errors, " | "))
		assert(K.Modules.IsRunning("Chat") and not K.Modules.HasFailed("Chat"), label .. ": Chat keeps running")
		Expect(calls, "Start", Each(1))
		local stopped = {}
		stopped[failing] = 1
		Expect(calls, "Stop", stopped)
		assert(Registrations(env, ns, probe) == without,
			label .. ": the failed part holds nothing and the others hold what they hold without it\nwant:\n" .. without
			.. "\ngot:\n" .. Registrations(env, ns, probe))

		for _, name in ipairs(PARTS) do
			calls[name].Refresh = 0
		end
		K.Options.Write("Chat", "fontSize", 15)
		env.RunTimers()
		Expect(calls, "Refresh", Each(1, failing))
		K.Callbacks.Fire("ThemeChanged")
		env.RunTimers()
		Expect(calls, "Refresh", Each(2, failing))
		assert(#env._errors == 1, label .. ": refreshing the parts that run raises nothing: " .. table.concat(Errors(env), " | "))

		Clear(probe.order)
		K.Modules.Disable("Chat")
		env.RunTimers()
		assert(not K.Modules.IsRunning("Chat"), label .. ": Chat switches off")
		assert(#env._errors == 1, label .. ": switching off raises nothing: " .. table.concat(Errors(env), " | "))
		Expect(calls, "Stop", Each(1))
		local reverse = {}
		for i = #PARTS, 1, -1 do
			if PARTS[i] ~= failing then
				reverse[#reverse + 1] = PARTS[i] .. ".Stop"
			end
		end
		assert(table.concat(probe.order, " ") == table.concat(reverse, " "),
			label .. ": only the parts that started stop, in reverse: " .. table.concat(probe.order, " "))
		local off = Registrations(env, ns, probe)
		assert(off == before, label .. ": switched off, the chat holds what it held before it first ran\nwant:\n" .. before .. "\ngot:\n" .. off)

		K.Modules.Enable("Chat")
		env.RunTimers()
		assert(K.Modules.IsRunning("Chat"), label .. ": on again with the failure still there, Chat runs")
		assert(#env._errors == 2 and Errors(env)[2]:find("injected chat part failure: " .. failing, 1, true),
			label .. ": the failure is reported again: " .. table.concat(Errors(env), " | "))
		assert(Registrations(env, ns, probe) == without, label .. ": on again, the failed part still holds nothing")
		K.Modules.Disable("Chat")
		env.RunTimers()

		probe.run.fail = nil
		K.Modules.Enable("Chat")
		env.RunTimers()
		assert(K.Modules.IsRunning("Chat") and #env._errors == 2, label .. ": with the failure gone, Chat starts cleanly")
		Expect(calls, "Start", Each(3))
		assert(Registrations(env, ns, probe) == healthy,
			label .. ": every part runs again, as on a clean start\nwant:\n" .. healthy .. "\ngot:\n" .. Registrations(env, ns, probe))
		for _, name in ipairs(PARTS) do
			calls[name].Refresh, calls[name].Stop = 0, 0
		end
		K.Options.Write("Chat", "fontSize", 14)
		env.RunTimers()
		Expect(calls, "Refresh", Each(1))
		K.Modules.Disable("Chat")
		env.RunTimers()
		Expect(calls, "Stop", Each(1))
		assert(#env._errors == 2, label .. ": the clean run raises nothing: " .. table.concat(Errors(env), " | "))
	end
end

-- Failures from inside a part's own steps rather than its Start as a whole: the part that hit one releases what it
-- holds, its partial state does not reach the others, and switched off the chat holds what it held before.
local INSIDE = "injected chat step failure"

local function Inside(label, absent, setup, check, settings)
	local env, K, ns, probe = Chat()
	local before = Registrations(env, ns, probe)
	for key, value in pairs(settings or {}) do
		K.Options.Write("Chat", key, value)
	end
	setup(env, K, ns)
	C.Enable(env, K)
	local errors = Errors(env)
	assert(#errors >= 1 and errors[1]:find(INSIDE, 1, true), label .. ": the step's error is reported: " .. table.concat(errors, " | "))
	assert(K.Modules.IsRunning("Chat") and not K.Modules.HasFailed("Chat"), label .. ": Chat keeps running")
	local without = Reference(absent, settings)
	assert(Registrations(env, ns, probe) == without,
		label .. ": the part holds nothing and the others hold what they hold without it\nwant:\n" .. without
		.. "\ngot:\n" .. Registrations(env, ns, probe))
	check(env, K, ns, probe)
	K.Modules.Disable("Chat")
	env.RunTimers()
	assert(Registrations(env, ns, probe) == before, label .. ": switched off, the chat holds what it held before it first ran")
end

-- Registering throws part way through one of Messages' batches: what the batch registered before is released again.
-- The link filters come first (18 events), then the mention filters and the link tooltips' two callbacks. after
-- makes the call take effect before it throws, as a registry that fails once it has added the callback.
local function ThrowOn(owner, key, nth, match, after)
	local original, seen = owner[key], 0
	owner[key] = function(...)
		if match and not match(...) then
			return original(...)
		end
		seen = seen + 1
		if seen ~= nth then
			return original(...)
		end
		if after then
			original(...)
		end
		error(INSIDE)
	end
end

local function Event(name)
	return function(_, event)
		return event == name
	end
end

Inside("the link filters", "Messages", function(env)
	ThrowOn(env.ChatFrameUtil, "AddMessageEventFilter", 2)
end, function() end)

Inside("the mention filters", "Messages", function(env)
	ThrowOn(env.ChatFrameUtil, "AddMessageEventFilter", 20)
end, function() end, { classMentions = true })

Inside("the link tooltips", "Messages", function(env)
	ThrowOn(env.EventRegistry, "RegisterCallback", 1, Event("ChatFrame.OnHyperlinkLeave"))
end, function() end, { linkTooltips = true })

-- A one-call registration that takes effect and then throws: the link click and Edit Mode callbacks are released too.
Inside("the link click callback", "Messages", function(env)
	ThrowOn(env.EventRegistry, "RegisterCallback", 1, Event("SetItemRef"), true)
end, function() end)

Inside("the Edit Mode callback", "Panel", function(env)
	ThrowOn(env.EventRegistry, "RegisterCallback", 1, Event("EditMode.Exit"), true)
end, function() end)

-- A release that throws while a failed part stops does not skip the part's other releases.
do
	local env, K, ns, probe = Chat("Messages", "late")
	K.Options.Write("Chat", "linkTooltips", true)
	ThrowOn(env.EventRegistry, "UnregisterCallback", 1, Event("ChatFrame.OnHyperlinkEnter"))
	C.Enable(env, K)
	local held = Registrations(env, ns, probe)
	assert(not held:find("SetItemRef", 1, true), "the tooltip callback that will not go leaves the link click callback released:\n" .. held)
	for event, list in pairs(env._messageFilters) do
		assert(#list == 0, "and the filters: " .. event)
	end
	local shown = 0
	env.GameTooltip = { SetOwner = function() end, SetHyperlink = function() end, Show = function() shown = shown + 1 end }
	for owner, fn in pairs(env._callbacks["ChatFrame.OnHyperlinkEnter"] or {}) do
		fn(owner, env.ChatFrame1, "item:19019")
	end
	assert(shown == 0, "the callback left behind shows no tooltip while Messages is off")
	K.Modules.Disable("Chat")
	env.RunTimers()
end

-- A tooltip a link opened is dismissed when Messages stops, even if its callbacks refuse to go.
do
	local env, K = Chat()
	K.Options.Write("Chat", "linkTooltips", true)
	C.Enable(env, K)
	local open = false
	env.GameTooltip = { SetOwner = function() end, SetHyperlink = function() end, Show = function() open = true end,
		Hide = function() open = false end, IsOwned = function() return open end }
	env.EventRegistry:TriggerEvent("ChatFrame.OnHyperlinkEnter", env.ChatFrame1, "item:19019")
	assert(open, "a link opens its tooltip")
	ThrowOn(env.EventRegistry, "UnregisterCallback", 1, Event("ChatFrame.OnHyperlinkEnter"), true)
	K.Modules.Disable("Chat")
	env.RunTimers()
	assert(not open, "switching Chat off dismisses the tooltip")
end

-- The link click callback that will not go opens nothing while Messages is off.
do
	local env, K, ns = Chat("Messages", "late")
	ThrowOn(env.EventRegistry, "UnregisterCallback", 1, Event("SetItemRef"))
	C.Enable(env, K)
	local show, shown = ns.Messages.ShowURL, 0
	ns.Messages.ShowURL = function(...)
		shown = shown + 1
		return show(...)
	end
	env.EventRegistry:TriggerEvent("SetItemRef", ns.Format.LINK .. "https://a.com/x", "https://a.com/x", "LeftButton", env.ChatFrame1)
	assert(shown == 0, "the link click callback left behind opens no address while Messages is off")
	K.Modules.Disable("Chat")
	env.RunTimers()
end

-- A window that refuses its resize bounds once, as Panel gives them back after failing, keeps the player's own: the
-- next clean run gives those back, not the bounds Panel set.
do
	local env, K, _, probe = Chat("Panel", "late")
	local chat = env.ChatFrame1
	chat:SetResizeBounds(10, 20, 300, 400)
	chat.GetResizeBounds = function(self)
		return unpack(self._resizeBounds)
	end
	ThrowOn(chat, "SetResizeBounds", 2)
	C.Enable(env, K)
	assert(#env._errors == 2, "the failure and the refused restore are reported: " .. table.concat(Errors(env), " | "))
	K.Modules.Disable("Chat")
	env.RunTimers()
	probe.run.fail = nil
	K.Modules.Enable("Chat")
	env.RunTimers()
	K.Modules.Disable("Chat")
	env.RunTimers()
	assert(table.concat(chat._resizeBounds, " ") == "10 20 300 400", "the player's own bounds come back: " .. table.concat(chat._resizeBounds, " "))
end

do
	local env, K, ns, probe = Chat("Panel", "late")
	ThrowOn(env.EventRegistry, "UnregisterCallback", 1, Event("EditMode.Exit"))
	C.Enable(env, K)
	assert(not Registrations(env, ns, probe):find("LayoutChanged:Panel", 1, true), "the Edit Mode callback that will not go leaves the layout callback released")
	assert(not ns.Panel.Holder():IsShown(), "and the panel's holder hidden")
	K.Modules.Disable("Chat")
	env.RunTimers()
end

-- The window refuses its resize bounds while Panel places it: Panel still releases its callbacks and hides its holder.
Inside("the window's resize bounds", "Panel", function(env)
	env.ChatFrame1.SetResizeBounds = function()
		error(INSIDE)
	end
end, function(env, _, ns)
	for _, err in ipairs(Errors(env)) do
		assert(err:find(INSIDE, 1, true), "only the window's refusals are reported: " .. err)
	end
	assert(not ns.Panel.Holder():IsShown(), "the panel's holder is hidden")
end)

-- A window throws while History puts last session's lines back: new lines are still timestamped and coloured.
Inside("a history restore", "History", function(env, K, ns)
	K.Store.Account().chatHistory = { characters = { [K.Store.CharacterKey()] = { ChatFrame1 = { { "an old line", 1, 1, 1 } } } } }
	local getName = env.ChatFrame1.GetName
	env.ChatFrame1.GetName = function(self)
		if ns.History.restoring then
			error(INSIDE)
		end
		return getName(self)
	end
end, function(env, _, ns)
	assert(ns.History.restoring == false, "History is no longer restoring")
	local decorate, decorated = ns.Format.Decorate, 0
	ns.Format.Decorate = function(...)
		decorated = decorated + 1
		return decorate(...)
	end
	env.ChatFrame1:AddMessage("a fresh line", 1, 1, 1)
	ns.Format.Decorate = decorate
	assert(decorated == 1, "Messages decorates the new line")
end)

-- Panel's hooks on Blizzard's window, tab and input box cannot come off. While the panel is not running, because it
-- failed after hooking them or because Chat is off, pointing at the window or its tab, leaving it, and the box taking
-- focus, losing it or getting a new alpha from Blizzard start no timer and touch no frame. The hooks still note the
-- pointer, the focus and Blizzard's alpha, so the panel starts from them when it runs again.
for _, why in ipairs({ "failed", "off" }) do
	local env, K, ns, probe = Chat("Panel", "late")
	if why == "off" then
		probe.run.fail = nil
	end
	C.Enable(env, K)
	if why == "off" then
		K.Modules.Disable("Chat")
		env.RunTimers()
	end
	local Panel = ns.Panel
	assert(not Panel.Holder():IsShown(), why .. ": the panel is not running")
	local chat, tab, box = env.ChatFrame1, env.ChatFrame1Tab, env.ChatFrame1.editBox
	-- The tab is left out: its skin, which Chat keeps until a reload, paints it on hover whatever Panel does.
	local frames = { chat, box, env.GENERAL_CHAT_DOCK }
	local marks = {}
	for i, frame in ipairs(frames) do
		marks[i] = #frame._calls
	end
	local acted = {}
	local spied = {}
	for _, name in ipairs({ "Rest", "Place", "Wake" }) do
		spied[name] = Panel[name]
		Panel[name] = function(...)
			acted[#acted + 1] = name
			return spied[name](...)
		end
	end
	local after = env.C_Timer.After
	env.C_Timer.After = function(...)
		acted[#acted + 1] = "timer"
		return after(...)
	end

	chat:GetScript("OnEnter")(chat)
	tab:GetScript("OnEnter")(tab)
	tab:GetScript("OnLeave")(tab)
	chat:GetScript("OnLeave")(chat)
	rawset(box, "HasFocus", function()
		return true
	end)
	box:GetScript("OnEditFocusGained")(box)
	rawset(box, "HasFocus", nil)
	box:GetScript("OnEditFocusLost")(box)
	local own = #box._calls
	box:SetAlpha(0.35)

	env.C_Timer.After = after
	for name, original in pairs(spied) do
		Panel[name] = original
	end
	assert(#acted == 0, why .. ": the hooks start no timer and run no panel work: " .. table.concat(acted, " "))
	for i, frame in ipairs(frames) do
		for n = marks[i] + 1, #frame._calls do
			local method = frame._calls[n].method
			assert(frame == box and n == own + 1 or method:find("^Get") or method:find("^Is") or method == "HasFocus",
				why .. ": " .. tostring(frame:GetName()) .. " is left alone, but got " .. method)
		end
	end

	probe.run.fail = nil
	if why == "failed" then
		K.Modules.Disable("Chat")
		env.RunTimers()
	end
	K.Modules.Enable("Chat")
	env.RunTimers()
	assert(Panel.Holder():IsShown(), why .. ": the panel runs again")
	local plus = Panel.Glass().plus
	assert(not plus:IsShown(), why .. ": the pointer left while it was off, so the panel starts at rest")
	chat:GetScript("OnEnter")(chat)
	assert(plus:IsShown(), why .. ": pointing at the window shows the panel's glyph again")
	chat:GetScript("OnLeave")(chat)
	env.RunTimers()
	assert(not plus:IsShown(), why .. ": and leaving it hides the glyph")
	assert(box:GetAlpha() == 0, why .. ": the box rests hidden while nobody types")
	rawset(box, "HasFocus", function()
		return true
	end)
	box:GetScript("OnEditFocusGained")(box)
	rawset(box, "HasFocus", nil)
	assert(math.abs(box:GetAlpha() - 0.35) < 1e-6, why .. ": typing shows the box at the alpha Blizzard gave it while the panel was off")
	assert(#env._errors == (why == "failed" and 1 or 0), why .. ": nothing else throws: " .. table.concat(Errors(env), " | "))
	K.Modules.Disable("Chat")
	env.RunTimers()
end

-- An input box that keeps focus while the chat is switched off and on fires no focus hook, so the panel reads the
-- focus when it starts: it keeps the room it gave the box.
do
	local env, K, ns = Chat()
	C.Enable(env, K)
	local chat, box = env.ChatFrame1, env.ChatFrame1.editBox
	local rest = ns.Panel.Geometry(chat).bottom
	rawset(box, "HasFocus", function()
		return true
	end)
	box:GetScript("OnEditFocusGained")(box)
	local typing = ns.Panel.Geometry(chat).bottom
	assert(typing > rest, "typing gives the box room in the panel")
	K.Modules.Disable("Chat")
	env.RunTimers()
	K.Modules.Enable("Chat")
	env.RunTimers()
	assert(ns.Panel.Geometry(chat).bottom == typing, "started while typing, the panel keeps the box's room: " .. ns.Panel.Geometry(chat).bottom)
	rawset(box, "HasFocus", nil)
	box:GetScript("OnEditFocusLost")(box)
	assert(ns.Panel.Geometry(chat).bottom == rest, "and gives it back when typing ends")
	K.Modules.Disable("Chat")
	env.RunTimers()
end

-- A whisper window opened after Frames failed is left as Blizzard drew it, and Frames styles it once it runs again.
do
	local env, K, _, probe = Chat("Frames", "late")
	local strip, stripped = K.Skin.Strip, {}
	K.Skin.Strip = function(frame, ...)
		stripped[frame] = true
		return strip(frame, ...)
	end
	C.Enable(env, K)
	local whisper = env.FCF_OpenTemporaryWindow("WHISPER", "Kragar")
	env.RunTimers()
	assert(not stripped[whisper], "a window opened after Frames failed keeps Blizzard's art")
	K.Modules.Disable("Chat")
	env.RunTimers()
	probe.run.fail = nil
	K.Modules.Enable("Chat")
	env.RunTimers()
	assert(stripped[whisper] and #env._errors == 1, "Frames running again styles it: " .. table.concat(Errors(env), " | "))
end

print("chat part failure ok")
