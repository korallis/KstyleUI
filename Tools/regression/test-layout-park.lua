-- test-layout-park.lua: Layout.Park, the owner-off state. An element its owner switched off and parked is neither shown nor watched: its
-- shown rule registers no event and a rule turning visible never shows it again, while an element only taken off Layout's screen with
-- SetLive(false), as a docked bar is, keeps following its rule. Unparking listens again and applies the rule at once.
local W = dofile("Tools/regression/widget_env.lua")

local function Element(K, env, key)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(120, 20)
	K.Layout.Register(frame, key, { anchor = "CENTER", x = 0, y = 0 }, { label = key })
	return frame
end

local function Listening(env, event)
	local n = 0
	for _, frame in ipairs(env._frames) do
		if not frame._blizzard and frame:IsEventRegistered(event) then n = n + 1 end
	end
	return n
end

local env, K = W.New()
local Layout = K.Layout
local base = Listening(env, "PLAYER_TARGET_CHANGED")
local parked, docked = Element(K, env, "Test.Parked"), Element(K, env, "Test.Docked")
assert(Layout.Set("Test.Parked", "shown", "target") and Layout.Set("Test.Docked", "shown", "target"))
env.SetTarget(false)
assert(not parked:IsShown() and not docked:IsShown(), "no target: the rule hides both")
assert(Listening(env, "PLAYER_TARGET_CHANGED") == base + 1, "Layout watches the target for their rules")

-- The owner switches one off and parks it; the other is only taken off Layout's screen, as a docked bar is.
assert(Layout.SetLive("Test.Parked", false) and Layout.Park("Test.Parked", true))
parked:Hide()
assert(Layout.SetLive("Test.Docked", false))
env.SetTarget(true)
assert(docked:IsShown(), "an element off Layout's screen still shows with a target")
assert(not parked:IsShown(), "a parked element stays hidden when its rule turns visible")
env.SetTarget(false)
assert(not docked:IsShown(), "and the docked one hides without a target")

-- Parked alone, the rule's event is let go.
assert(Layout.Park("Test.Docked", true))
docked:Hide()
assert(Listening(env, "PLAYER_TARGET_CHANGED") == base, "with every element that reads the target parked, Layout lets PLAYER_TARGET_CHANGED go")
env.SetTarget(true)
assert(not parked:IsShown() and not docked:IsShown(), "and shows neither")

-- Unparking listens again and applies the rule at once.
env.SetTarget(false)
parked:Show()
assert(Layout.SetLive("Test.Parked", true) and Layout.Park("Test.Parked", false))
assert(Listening(env, "PLAYER_TARGET_CHANGED") == base + 1, "unparked, Layout watches the target again")
assert(not parked:IsShown(), "and the rule hides it at once without a target")
env.SetTarget(true)
assert(parked:IsShown(), "and shows it with one")
assert(Layout.Park("Test.Unknown", true) == false, "an unknown key parks nothing")
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))

-- Rule 12 (DC-20261208-3, decisions 15:55): a parked element is out of every Watch path, the hover walk and fades included, while a docked one
-- keeps both. Each is linked to a host, so moving the host re-applies them; each fades in combat to its own opacity at rest.
do
	local e, KK = W.New()
	local L = KK.Layout
	Element(KK, e, "Test.Host")
	local function Counted(frame)
		local walks, alphas = 0, 0
		local children, alpha = frame.GetChildren, frame.SetAlpha
		frame.GetChildren = function(self, ...) walks = walks + 1; return children(self, ...) end
		frame.SetAlpha = function(self, ...) alphas = alphas + 1; return alpha(self, ...) end
		return function() local w, a = walks, alphas; walks, alphas = 0, 0; return w, a end
	end
	local function Move(x)
		assert(L.Update("Test.Host", { anchor = "CENTER", x = x, y = 0 }))
		e.RunTimers()
	end
	local count = {}
	for _, key in ipairs({ "Test.ParkedHover", "Test.DockedHover" }) do
		local frame = Element(KK, e, key)
		frame.Child = e.CreateFrame("Frame", nil, frame)
		assert(L.Update(key, { attachTo = "Test.Host", side = "above", offset = 4 }) and L.Set(key, "shown", "mouseover"))
		count[key] = Counted(frame)
	end
	assert(L.SetLive("Test.ParkedHover", false) and L.Park("Test.ParkedHover", true))
	L.Element("Test.ParkedHover").frame:Hide()
	assert(L.SetLive("Test.DockedHover", false))
	count["Test.ParkedHover"](); count["Test.DockedHover"]()
	Move(40)
	assert(count["Test.DockedHover"]() > 0, "moving the host re-applies the docked element's hover walk")
	assert(count["Test.ParkedHover"]() == 0, "and never walks the parked element's tree")
	-- GPT r4 (Minor): the pointer leaving a parked element queues no hover check; a docked one's leave still queues one.
	local queued, after = { parked = 0, docked = 0 }, e.C_Timer.After
	local parkedEl, dockedEl = L.Element("Test.ParkedHover"), L.Element("Test.DockedHover")
	e.C_Timer.After = function(delay, fn, ...)
		if fn == parkedEl.checkHover then queued.parked = queued.parked + 1 end
		if fn == dockedEl.checkHover then queued.docked = queued.docked + 1 end
		return after(delay, fn, ...)
	end
	W.Leave(parkedEl.frame)
	W.Leave(dockedEl.frame)
	e.C_Timer.After = after
	e.RunTimers()
	assert(queued.parked == 0, "the parked element's OnLeave queues no hover check, got " .. queued.parked)
	assert(queued.docked == 1, "the docked element's OnLeave still queues one, got " .. queued.docked)

	for _, key in ipairs({ "Test.ParkedFade", "Test.DockedFade" }) do
		Element(KK, e, key)
		assert(L.Set(key, "alphaIdle", 0.25))
		count[key] = Counted(L.Element(key).frame)
	end
	W.Settle(e)
	assert(L.SetLive("Test.DockedFade", false))
	e.SetCombat(true)
	W.Tick(e, 0.01)
	assert(select(2, count["Test.ParkedFade"]()) > 0 and select(2, count["Test.DockedFade"]()) > 0, "entering combat starts both fades")
	assert(L.SetLive("Test.ParkedFade", false) and L.Park("Test.ParkedFade", true))
	L.Element("Test.ParkedFade").frame:Hide()
	count["Test.ParkedFade"](); count["Test.DockedFade"]()
	for _ = 1, 3 do W.Tick(e, 0.01) end
	assert(select(2, count["Test.ParkedFade"]()) == 0, "parking stops the running fade: no opacity writes after it")
	assert(select(2, count["Test.DockedFade"]()) > 0, "while the docked element's fade runs on")
	e.SetCombat(false)
	W.Tick(e, 0.01)
	assert(select(2, count["Test.ParkedFade"]()) == 0, "and leaving combat starts none for the parked one")
	assert(#e._errors == 0 and KK.ErrorCount() == 0, tostring(e._errors[1]))
end
print("layout park ok")
