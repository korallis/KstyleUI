-- test-stubs.lua: the stub WoW environment behaves as later tests expect.
local Stubs = dofile("Tools/regression/stubs/wow.lua")

local function raises(fn, message)
	local ok, err = pcall(fn)
	assert(not ok, "expected an error containing: " .. message)
	assert(tostring(err):find(message, 1, true), "wrong error: " .. tostring(err))
end

-- The plan's contract.
local env = Stubs.NewEnv({ width = 3840, height = 2160 })
local f = env.CreateFrame("Frame", "TestFrame", env.UIParent)
f:SetSize(10, 20)
assert(f._calls[1].method == "SetSize" and f._calls[1].args[2] == 20)
assert(select(2, env.GetPhysicalScreenSize()) == 2160)
local ran = false
env.C_Timer.After(0, function() ran = true end)
assert(not ran); env.RunTimers(); assert(ran)
local ticks = 0
local ticker = env.C_Timer.NewTicker(1, function() ticks = ticks + 1 end)
assert(ticks == 0); env.RunTickers(); env.RunTickers(); assert(ticks == 2, "RunTickers runs each live ticker once")
assert(not ticker:IsCancelled()); ticker:Cancel(); assert(ticker:IsCancelled())
env.RunTickers(); assert(ticks == 2, "a cancelled ticker never runs again")
assert(env.issecretvalue(env.Secret(5)) and not env.issecretvalue(5))
f:RegisterEvent("PLAYER_LOGIN")
local got
f:SetScript("OnEvent", function(_, e) got = e end)
env.FireEvent("PLAYER_LOGIN"); assert(got == "PLAYER_LOGIN")

-- Frames keep simple state and resolve globals, parents and scales.
assert(env.TestFrame == f and f:GetName() == "TestFrame" and f:GetObjectType() == "Frame")
assert(f:GetWidth() == 10 and f:GetHeight() == 20 and f:GetParent() == env.UIParent)
f:SetScale(2)
assert(f:GetEffectiveScale() == 2 * env.UIParent:GetEffectiveScale())
f:SetIgnoreParentScale(true)
assert(f:IsIgnoringParentScale() and f:GetEffectiveScale() == 2, "a frame ignoring its parent's scale draws at its own")
f:SetIgnoreParentScale(false)
assert(not f:IsIgnoringParentScale() and f:GetEffectiveScale() == 2 * env.UIParent:GetEffectiveScale())
assert(f:IsShown()); f:Hide(); assert(not f:IsShown())
f:SetAlpha(0.5); assert(f:GetAlpha() == 0.5)
assert(env.CreateFrame("Frame"):GetAlpha() == 1)
local tex = f:CreateTexture(nil, "ARTWORK")
assert(tex:GetObjectType() == "Texture" and tex:GetParent() == f)
f:SetPoint("CENTER", env.UIParent, "CENTER", 1, 2)
assert(f:GetNumPoints() == 1 and select(5, f:GetPoint(1)) == 2)
f:ClearAllPoints(); assert(f:GetNumPoints() == 0)

-- Frames answer only the widget methods Forever documents. Any other key reads as nil, as in the game,
-- so "if not f.Title then" works and a call to a method Forever lacks fails the test.
assert(f.Title == nil and f.CloseButton == nil, "a field that is not a widget method must read as nil")
assert(f.SetBackdrop == nil, "SetBackdrop comes from BackdropTemplate, not the widget API")
raises(function() f:SetBackdrop({}) end, "SetBackdrop")
f.Title = f:CreateFontString(nil, "OVERLAY")
assert(f.Title:GetObjectType() == "FontString" and f.Title:GetParent() == f)
local before = #f._calls
f:SetAlphaFromBoolean(true)
assert(f._calls[before + 1].method == "SetAlphaFromBoolean", "documented methods without stub logic still record")

-- Only registered frames get events, and unit events honour their unit filter.
local units = {}
local u = env.CreateFrame("Frame")
u:RegisterUnitEvent("UNIT_HEALTH", "player")
u:SetScript("OnEvent", function(_, _, unit) units[#units + 1] = unit end)
env.FireEvent("UNIT_HEALTH", "target"); env.FireEvent("UNIT_HEALTH", "player")
assert(#units == 1 and units[1] == "player")
u:UnregisterEvent("UNIT_HEALTH"); env.FireEvent("UNIT_HEALTH", "player"); assert(#units == 1)

-- Combat state follows SetCombat and fires the regen events.
assert(env.InCombatLockdown() == false)
local regen, lockedInHandler
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:SetScript("OnEvent", function(_, e) regen, lockedInHandler = e, env.InCombatLockdown() end)
env.SetCombat(true)
assert(env.InCombatLockdown() == true and regen == "PLAYER_REGEN_DISABLED")
assert(lockedInHandler == false, "PLAYER_REGEN_DISABLED fires before lockdown starts")
env._combat = false
assert(env.InCombatLockdown() == false, "InCombatLockdown reads env._combat")

-- hooksecurefunc runs the hook after the original, for globals and for methods.
local order = {}
env.Original = function(x) order[#order + 1] = "orig" .. x end
env.hooksecurefunc("Original", function(x) order[#order + 1] = "hook" .. x end)
env.Original(1)
assert(order[1] == "orig1" and order[2] == "hook1")
env.hooksecurefunc(f, "Show", function() order[#order + 1] = "shown" end)
f:Show(); assert(f:IsShown() and order[3] == "shown")

-- A hook runs outside the secure context of the Blizzard code it follows, and that context comes back after it.
local context = {}
env.Secured = function() context.blizzard = env._secure end
env.hooksecurefunc("Secured", function() context.hook = env._secure end)
f:RegisterEvent("STUB_HOOK_CONTEXT")
f:HookScript("OnEvent", function(_, event) if event == "STUB_HOOK_CONTEXT" then context.script = env._secure end end)
env._secure = true
env.Secured()
env.FireEvent("STUB_HOOK_CONTEXT")
assert(context.blizzard == true and context.hook == false and context.script == false and env._secure == true,
	"hooks run outside the caller's secure context, which comes back after them")
env._secure = false

-- A hook that throws: its error reaches the secure caller, and the caller's secure context still comes back.
env.Throws = function() end
env.hooksecurefunc("Throws", function() error("STUB_HOOK_FAILED") end)
f:RegisterEvent("STUB_HOOK_THROW")
f:HookScript("OnEvent", function(_, event) if event == "STUB_HOOK_THROW" then error("STUB_SCRIPT_FAILED") end end)
env._secure = true
local thrown, thrownError = pcall(env.Throws)
assert(not thrown and tostring(thrownError):find("STUB_HOOK_FAILED", 1, true) and env._secure == true,
	"a hooksecurefunc hook that throws hands back the caller's secure context: " .. tostring(thrownError))
thrown, thrownError = pcall(env.FireEvent, "STUB_HOOK_THROW")
assert(not thrown and tostring(thrownError):find("STUB_SCRIPT_FAILED", 1, true) and env._secure == true,
	"a HookScript hook that throws hands back the caller's secure context: " .. tostring(thrownError))
env._secure = false
f:UnregisterEvent("STUB_HOOK_THROW")

-- A secret value raises on comparison, arithmetic and length, and passes through widget setters.
local s, s2 = env.Secret(5), env.Secret(6)
raises(function() return s < s2 end, "attempt to compare a secret value")
raises(function() return s <= s2 end, "attempt to compare a secret value")
raises(function() return s == s2 end, "attempt to compare a secret value")
raises(function() return s + 1 end, "attempt to perform arithmetic on a secret value")
raises(function() return 1 - s end, "attempt to perform arithmetic on a secret value")
raises(function() return s * 2 end, "attempt to perform arithmetic on a secret value")
raises(function() return s / 2 end, "attempt to perform arithmetic on a secret value")
raises(function() return s % 2 end, "attempt to perform arithmetic on a secret value")
raises(function() return s ^ 2 end, "attempt to perform arithmetic on a secret value")
raises(function() return -s end, "attempt to perform arithmetic on a secret value")
raises(function() return #s end, "attempt to perform arithmetic on a secret value")
raises(function() return s < 5 end, "attempt to compare")
raises(function() return s.field end, "attempt to index a secret value")
raises(function() s.field = 1 end, "attempt to index a secret value")
local bar = env.CreateFrame("StatusBar")
bar:SetValue(s)
assert(env.Reveal(bar:GetValue()) == 5)

-- As in the game, type() sees through a secret, and concatenation makes a new secret string.
assert(env.type(s) == "number" and env.type(env.Secret("Hogger")) == "string")
assert(env.type(5) == "number" and env.type(f) == "table" and env.type(nil) == "nil")
local label = "HP " .. s .. "%"
assert(env.issecretvalue(label) and env.Reveal(label) == "HP 5%")

-- Frame levels start one above the parent, and a frame lists the frames and regions made on it.
local parent = env.CreateFrame("Frame", nil, env.UIParent)
assert(env.UIParent:GetFrameLevel() == 0 and parent:GetFrameLevel() == 1, "a frame starts one level above its parent")
parent:SetFrameLevel(7)
local kid = env.CreateFrame("Button", nil, parent)
assert(kid:GetFrameLevel() == 8, "a child starts one level above its parent")
local made = parent:CreateTexture(nil, "ARTWORK")
local text = parent:CreateFontString(nil, "OVERLAY")
local regions = { parent:GetRegions() }
assert(#regions == 2 and regions[1] == made and regions[2] == text, "GetRegions lists the textures and font strings made on the frame")
local kids = { parent:GetChildren() }
assert(#kids == 1 and kids[1] == kid, "GetChildren lists the frames made with the frame as parent")

-- GetFrameStrata never answers nil, as in the game, so a strata saved to restore later is a real layer. It follows the
-- renderer's model: a frame's own strata, else its parent's, else MEDIUM. Reading it records no call on the ancestors it walks.
assert(env.CreateFrame("Frame"):GetFrameStrata() == "MEDIUM", "a frame with no parent and no strata draws in MEDIUM")
assert(kid:GetFrameStrata() == "MEDIUM", "a frame with no strata of its own draws in its parent's")
parent:SetFrameStrata("LOW")
local parentCalls = #parent._calls
assert(kid:GetFrameStrata() == "LOW", "and follows the parent's later change")
assert(#parent._calls == parentCalls, "reading a child's strata records no call on its parent")
kid:SetFrameStrata("DIALOG")
local grandchild = env.CreateFrame("Frame", nil, kid)
assert(kid:GetFrameStrata() == "DIALOG" and grandchild:GetFrameStrata() == "DIALOG" and parent:GetFrameStrata() == "LOW",
	"a frame's own strata wins, and its children take it")
assert(made:GetObjectType() == "Texture" and made:GetParent() == parent)

-- Buttons are enabled until Disable, and Enable and Disable run the frame's scripts.
local seen = {}
kid:SetScript("OnDisable", function() seen[#seen + 1] = "off" end)
kid:SetScript("OnEnable", function() seen[#seen + 1] = "on" end)
assert(kid:IsEnabled() == true)
kid:Disable(); assert(kid:IsEnabled() == false and seen[1] == "off")
kid:SetEnabled(true); assert(kid:IsEnabled() == true and seen[2] == "on")
kid:Enable(); assert(#seen == 2, "enabling an enabled button runs no script")

-- A status bar's fill is a texture region, as in the game.
local sb = env.CreateFrame("StatusBar")
sb:SetStatusBarTexture("Interface\\Bar")
local fillTexture = sb:GetStatusBarTexture()
assert(type(fillTexture) == "table" and fillTexture:GetObjectType() == "Texture" and fillTexture:GetTexture() == "Interface\\Bar")
sb:SetStatusBarTexture("Interface\\Other")
assert(sb:GetStatusBarTexture() == fillTexture, "the same region keeps the new texture")

-- A region remembers the draw layer it was made in, and a texture lists its masks in order.
local layered = parent:CreateTexture(nil, "ARTWORK", nil, 3)
local l, sub = layered:GetDrawLayer()
assert(l == "ARTWORK" and sub == 3, "CreateTexture keeps its layer and sublevel")
local flat = parent:CreateTexture()
assert(flat:GetDrawLayer() == nil, "no layer given reads as nil")
layered:SetDrawLayer("OVERLAY", 1)
assert(select(1, layered:GetDrawLayer()) == "OVERLAY", "SetDrawLayer replaces it")
local mask1, mask2 = parent:CreateMaskTexture(), parent:CreateMaskTexture()
assert(layered:GetNumMaskTextures() == 0 and layered:GetMaskTexture(1) == nil)
layered:AddMaskTexture(mask1)
layered:AddMaskTexture(mask2)
assert(layered:GetNumMaskTextures() == 2 and layered:GetMaskTexture(1) == mask1 and layered:GetMaskTexture(2) == mask2)
layered:RemoveMaskTexture(mask1)
assert(layered:GetNumMaskTextures() == 1 and layered:GetMaskTexture(1) == mask2)

-- Macro options, as SecureCmdOptionParse reads them.
do
	local e = Stubs.NewEnv()
	assert(e.SecureCmdOptionParse("[combat] show; hide") == "hide")
	e._combat = true
	assert(e.SecureCmdOptionParse("[combat] show; hide") == "show")
	assert(e.SecureCmdOptionParse("[nocombat] a; b") == "b")
	assert(e.SecureCmdOptionParse("[@target,exists] show; hide") == "hide")
	e._target = true
	assert(e.SecureCmdOptionParse("[target=target,exists] show; hide") == "show")
	assert(e.SecureCmdOptionParse("[noexists] a; [combat] b; c") == "b", "the first clause that holds wins")
	assert(e.SecureCmdOptionParse("[nocombat] a") == nil, "no clause holds and no default: nil")
	assert(e.SecureCmdOptionParse("[nocombat][exists] a; b") == "a", "any of several groups may hold")
end

-- State drivers resolve when registered and after combat or target changes, from secure code.
do
	local e = Stubs.NewEnv()
	local frame = e.CreateFrame("Frame")
	local secureShows = {}
	local show = frame.Show
	frame.Show = function(self)
		secureShows[#secureShows + 1] = e._secure == true
		return show(self)
	end
	e.RegisterStateDriver(frame, "visibility", "[combat] show; hide")
	assert(frame:IsShown() == false and frame:GetAttribute("statehidden") == true, "a visibility driver hides at once")
	assert(e.Driver(frame, "visibility") == "[combat] show; hide")
	e.SetCombat(true)
	assert(frame:IsShown() == true and frame:GetAttribute("statehidden") == nil, "and shows in combat")
	assert(secureShows[1] == true, "from secure code")
	e.SetCombat(false)
	assert(frame:IsShown() == false)
	e.RegisterStateDriver(frame, "page", "[@target,exists] 2; 1")
	assert(frame:GetAttribute("state-page") == 1, "other states set an attribute")
	e.SetTarget(true)
	assert(frame:GetAttribute("state-page") == 2, "SetTarget rescans")
	e.UnregisterStateDriver(frame, "visibility")
	assert(e.Driver(frame, "visibility") == nil)
	e.SetCombat(true)
	assert(frame:IsShown() == false, "an unregistered driver no longer runs")
	e.RegisterStateDriver(frame, "page", "")
	assert(e.Driver(frame, "page") == nil, "empty options unregister, as in the game")
end

-- The cursor, the modifier keys, the target and IsMouseOver.
do
	local e = Stubs.NewEnv()
	e._cursor = { 12, 34 }
	local x, y = e.GetCursorPosition()
	assert(x == 12 and y == 34)
	assert(e.IsShiftKeyDown() == false and e.IsControlKeyDown() == false and e.IsAltKeyDown() == false)
	e._modifiers.shift = true
	assert(e.IsShiftKeyDown() == true)
	e._modifiers.alt = true
	assert(e.IsAltKeyDown() == true)
	assert(e.UnitExists("player") == true and e.UnitExists("target") == false)
	local heard
	local frame = e.CreateFrame("Frame")
	frame:RegisterEvent("PLAYER_TARGET_CHANGED")
	frame:SetScript("OnEvent", function(_, event) heard = event end)
	e.SetTarget(true)
	assert(e.UnitExists("target") == true and heard == "PLAYER_TARGET_CHANGED")
	assert(frame:IsMouseOver() == false)
	frame._mouseOver = true
	assert(frame:IsMouseOver() == true)
end

-- Environments do not share state, and builtins come from _G.
local other = Stubs.NewEnv()
assert(other.TestFrame == nil and select(2, other.GetPhysicalScreenSize()) == 1080)
assert(other.InCombatLockdown() == false and other.print == print)

-- xpcall passes extra arguments to the function, as Forever's does, on Lua 5.1 too.
do
	local e = Stubs.NewEnv()
	local ok, sum = e.xpcall(function(a, b)
		return a + b
	end, error, 2, 3)
	assert(ok == true and sum == 5, "xpcall passes its extra arguments")
	local handled
	local failed, result = e.xpcall(function(value)
		error("bad " .. value, 0)
	end, function(message)
		handled = message
		return "handled"
	end, "input")
	assert(failed == false and result == "handled" and handled == "bad input", "an error goes to the handler")
end

-- Quiet mode, for the performance check: frames stop recording calls, a method lookup returns the same
-- function each time, and a repeated Set<X> reuses its stored table, so the stubs allocate nothing.
do
	local Measure = dofile("Tools/regression/measure.lua")
	local e = Stubs.NewEnv()
	local q = e.CreateFrame("Frame", nil, e.UIParent)
	q:SetAlpha(0.2)
	local recorded = #q._calls
	e.SetQuiet(true)
	assert(q.SetAlpha == q.SetAlpha and q.Show == q.Show, "a quiet lookup returns the same function")
	q:SetAlpha(0.4)
	q:SetSize(3, 4)
	assert(#q._calls == recorded, "a quiet frame records no calls")
	assert(q:GetAlpha() == 0.4 and q:GetWidth() == 3, "quiet methods still keep state")
	q:SetVertexColor(1, 0.5, 0, 0.25)
	q:SetVertexColor(0.1, 0.2, 0.3)
	local r, g, b, a = q:GetVertexColor()
	assert(r == 0.1 and g == 0.2 and b == 0.3 and a == 1, "omitting vertex alpha resets native region opacity to one")
	assert(q._state.VertexColor.n == 3 and q._state.VertexColor[4] == nil, "a shorter setter clears the values it no longer records")
	local result = Measure.Run(function()
		q:SetAlpha(0.5)
		q:Show()
		q:SetVertexColor(0.3, 0.2, 0.1)
		q:GetAlpha()
	end)
	assert(result.kb == 0, "quiet stubs allocate nothing, got " .. result.kb .. " KB per call")

	-- Anchors: a quiet frame reuses its point tables, and the points read back as set.
	result = Measure.Run(function()
		q:ClearAllPoints()
		q:SetPoint("TOPLEFT", e.UIParent, "TOPLEFT", 1, 2)
		q:SetPoint("BOTTOMRIGHT", e.UIParent, "BOTTOMRIGHT", -3, 4)
		q:SetPoint("TOPLEFT", e.UIParent, "TOPLEFT", 5, 6)
	end)
	assert(result.kb == 0, "quiet anchors allocate nothing, got " .. result.kb .. " KB per call")
	local point, relative, relativePoint, x, y = q:GetPoint(1)
	assert(q:GetNumPoints() == 2 and point == "TOPLEFT" and relative == e.UIParent and relativePoint == "TOPLEFT" and x == 5 and y == 6, "a repeated anchor replaces the first")
	assert(select(5, q:GetPoint(2)) == 4, "the second anchor keeps its own values")
	q:ClearAllPoints()
	q:SetPoint("CENTER")
	assert(q:GetNumPoints() == 1 and select(2, q:GetPoint(1)) == nil, "a reused point table holds no stale values")

	-- Secrets: in quiet mode one value gives one secret, so a fake that returns a secret allocates nothing.
	assert(rawequal(e.Secret(7), e.Secret(7)) and e.Reveal(e.Secret(7)) == 7, "a quiet secret is shared per value")
	assert(e.issecretvalue(e.Secret(nil)) and e.Reveal(e.Secret(nil)) == nil, "a secret nil still works")
	result = Measure.Run(function()
		e.Secret(7)
		e.Secret(nil)
	end)
	assert(result.kb == 0, "quiet secrets allocate nothing, got " .. result.kb .. " KB per call")

	-- Timers: scheduling and running a timer reuses the timer lists.
	local runs = 0
	local tick = function()
		runs = runs + 1
	end
	result = Measure.Run(function()
		e.C_Timer.After(0, tick)
		e.RunTimers()
	end)
	assert(result.kb == 0 and runs > 0, "timers allocate nothing, got " .. result.kb .. " KB per call")

	e.SetQuiet(false)
	q:SetAlpha(0.6)
	assert(#q._calls == recorded + 1 and q:GetAlpha() == 0.6, "leaving quiet mode records calls again")
	assert(not rawequal(e.Secret(7), e.Secret(7)), "outside quiet mode each secret is new")
end

-- Fonts: as in the game, text on a FontString with no font raises "Font not set". A template,
-- SetFont or SetFontObject gives it a font. Other widgets' SetText is unaffected.
do
	local e = Stubs.NewEnv()
	local holder = e.CreateFrame("Frame", nil, e.UIParent)
	local bare = holder:CreateFontString(nil, "OVERLAY")
	raises(function() bare:SetText("N") end, "FontString:SetText(): Font not set")
	raises(function() bare:SetFormattedText("%d", 1) end, "FontString:SetFormattedText(): Font not set")
	bare:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	bare:SetText("N")
	assert(bare:GetText() == "N", "SetFont gives the text a font")

	local inherited = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	inherited:SetText("a")
	local font = e.CreateFont("TestFont")
	assert(e.TestFont == font and font:GetObjectType() == "Font", "CreateFont makes a named Font object")
	local adopted = holder:CreateFontString(nil, "OVERLAY")
	adopted:SetFontObject(font)
	adopted:SetFormattedText("%d", 2)

	local button = e.CreateFrame("Button", nil, holder)
	button:SetText("b")
	local edit = e.CreateFrame("EditBox", nil, holder)
	edit:SetText("c")

	local Measure = dofile("Tools/regression/measure.lua")
	local late = holder:CreateFontString(nil, "OVERLAY")
	e.SetQuiet(true)
	raises(function() late:SetText("x") end, "FontString:SetText(): Font not set")
	adopted:SetText("warm")
	local result = Measure.Run(function()
		adopted:SetText("y")
	end)
	assert(result.kb == 0, "quiet SetText allocates nothing, got " .. result.kb .. " KB per call")
	assert(adopted:GetText() == "y", "quiet SetText keeps the text")
	e.SetQuiet(false)
end

-- Anchoring: a protected frame (made from a Secure template) may not anchor to a region, or to a frame
-- whose anchors lead to one. SetAllPoints anchors both corners and keeps nothing else, as a TOPLEFT and a BOTTOMRIGHT
-- point to the target do in the game, and GetRect reads _rect or the size.
do
	local e = Stubs.NewEnv()
	local holder = e.CreateFrame("Frame", nil, e.UIParent)
	local zone = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	local hit = e.CreateFrame("Button", nil, holder)
	hit:SetAllPoints(zone)
	assert(hit:GetNumPoints() == 2 and select(2, hit:GetPoint(1)) == zone, "SetAllPoints anchors to the target")
	local secure = e.CreateFrame("Button", nil, e.UIParent, "SecureActionButtonTemplate")
	raises(function() secure:SetAllPoints(zone) end, "Cannot anchor protected frames to regions")
	raises(function() secure:SetAllPoints(hit) end, "Cannot anchor protected frames to regions")
	raises(function() secure:SetPoint("TOPLEFT", hit, "TOPLEFT") end, "Cannot anchor protected frames to regions")
	local plain = e.CreateFrame("Button", nil, holder)
	plain:SetPoint("CENTER", holder, "CENTER")
	secure:SetAllPoints(plain)
	secure:SetPoint("BOTTOMLEFT", e.UIParent, "BOTTOMLEFT", 10, 20)
	local open = e.CreateFrame("Button", nil, holder)
	open:SetAllPoints(hit)
	assert(open:GetNumPoints() == 2, "an unprotected frame may anchor anywhere")
	local twin = e.CreateFrame("Button", nil, holder)
	twin:SetPoint("TOPLEFT", hit, "TOPLEFT", 0, 0)
	twin:SetPoint("BOTTOMRIGHT", hit, "BOTTOMRIGHT", 0, 0)
	for i = 1, 2 do
		local a, b = { open:GetPoint(i) }, { twin:GetPoint(i) }
		assert(a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4] and a[5] == b[5], "SetAllPoints gives the two corner anchors")
	end
	assert(open._state.AllPoints == nil, "SetAllPoints keeps nothing beside its anchors, so a frame anchored either way reads the same")
	plain:SetSize(30, 40)
	local rl, rb, rw, rh = plain:GetRect()
	assert(rl == 0 and rb == 0 and rw == 30 and rh == 40, "GetRect falls back to the size")
	plain._rect = { 5, 6, 7, 8 }
	assert(select(4, plain:GetRect()) == 8, "GetRect reads _rect")
	assert(e.CreateFrame("Frame"):GetRect() == nil, "no size, no rect")
end

-- With _resolveRects on, GetRect answers from the anchors, as the game does, and nil when they cannot place the
-- frame: an anchor loop, or a target that has no rect. Edit Mode reads the selection's rect while a frame drags.
do
	local e = Stubs.NewEnv()
	e._resolveRects = true
	local frame = e.CreateFrame("Frame", nil, e.UIParent)
	frame:SetSize(30, 40)
	frame:SetPoint("BOTTOMLEFT", e.UIParent, "BOTTOMLEFT", 10, 20)
	local left, b, w, h = frame:GetRect()
	assert(math.abs(left - 10) < 1e-6 and math.abs(b - 20) < 1e-6 and math.abs(w - 30) < 1e-6 and math.abs(h - 40) < 1e-6, "GetRect resolves the anchors")
	local selection = e.CreateFrame("Frame", nil, frame)
	selection:SetPoint("TOPLEFT", frame, "TOPLEFT", -30, 0)
	selection:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	assert(select(3, selection:GetRect()) and math.abs(select(3, selection:GetRect()) - 60) < 1e-6, "a selection hung from both corners has a rect")
	local a, c = e.CreateFrame("Frame", nil, e.UIParent), e.CreateFrame("Frame", nil, e.UIParent)
	a:SetSize(10, 10)
	c:SetSize(10, 10)
	a:SetPoint("TOPLEFT", c, "BOTTOMLEFT")
	c:SetPoint("TOPLEFT", a, "BOTTOMLEFT")
	assert(a:GetRect() == nil, "an anchor loop has no rect")
	local loose = e.CreateFrame("Frame", nil, e.UIParent)
	loose:SetPoint("TOPLEFT", e.UIParent, "TOPLEFT")
	assert(loose:GetRect() == nil, "one point and no size has no rect")
end

-- GetLeft, GetRight, GetTop, GetBottom and GetCenter answer in the region's own scaled units, as the game does:
-- a frame's edge times its effective scale is the screen position, so a frame at scale 2 reads half the root's
-- numbers for the same spot (Blizzard_SharedTalentFrame.lua: cursorX - self:GetLeft() * scale).
do
	local e = Stubs.NewEnv({ width = 1920, height = 1080 })
	local root = e.UIParent
	local holder = e.CreateFrame("Frame", nil, root)
	holder:SetSize(100, 50)
	holder:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 200, 100)
	assert(holder:GetLeft() == 200 and holder:GetBottom() == 100 and holder:GetRight() == 300 and holder:GetTop() == 150, "a frame at the root's scale reads root units")
	local box = e.CreateFrame("Frame", nil, holder)
	box:SetSize(100, 50)
	box:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
	box:SetScale(2)
	assert(box:GetLeft() == 100 and box:GetBottom() == 50, "a frame at scale 2 on the same spot reads half the root's numbers: " .. tostring(box:GetLeft()) .. ", " .. tostring(box:GetBottom()))
	assert(box:GetRight() == 200 and box:GetTop() == 100, "and its size in its own units: " .. tostring(box:GetRight()) .. ", " .. tostring(box:GetTop()))
	local cx, cy = box:GetCenter()
	assert(cx == 150 and cy == 75, "the centre too: " .. tostring(cx) .. ", " .. tostring(cy))
	assert(box:GetLeft() * box:GetEffectiveScale() == holder:GetLeft() * holder:GetEffectiveScale(), "edge times effective scale is the screen position")
	local child = e.CreateFrame("Frame", nil, box)
	child:SetSize(10, 10)
	child:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 5, 5)
	assert(child:GetLeft() == 105 and child:GetBottom() == 55, "a child shares its parent's scale and reads in it: " .. tostring(child:GetLeft()))
	assert(child:GetRight() == 115 and child:GetTop() == 65, "its size reads in that scale too")
end

-- A font string's lines and height: nil without a text measure; with env._textWidth a string takes the lines its
-- text wraps into at its width (words fill a line while they fit, "\n" starts one, word wrap off is one line per
-- paragraph), SetMaxLines caps them, and the height is the lines times the font size times 1.2.
do
	local e = Stubs.NewEnv({ width = 1920, height = 1080 })
	local fs = e.CreateFrame("Frame", nil, e.UIParent):CreateFontString(nil, "OVERLAY")
	fs:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
	fs:SetText(e.Secret("hidden"))
	fs:SetText("plain")
	assert(fs:HasAnySecretAspect(), "plain SetText does not remove the Text secret aspect")
	fs:ClearText()
	assert(not fs:HasAnySecretAspect() and fs:GetText() == "", "ClearText must remove the Text secret aspect before reuse")
	fs:SetText("aaaa bbbb cccc")
	fs:SetWidth(40)
	assert(fs:GetStringHeight() == nil and fs:GetNumLines() == nil, "no measure, no answer")
	e._textWidth = function(words, _, size)
		return #words * size * 0.5
	end
	assert(fs:GetNumLines() == 3 and fs:GetStringHeight() == 36, "three words of 20 wide fill three lines of a 40 wide string")
	fs:SetSpacing(3)
	assert(fs:GetNumLines() == 3 and fs:GetStringHeight() == 42, "SetSpacing puts its units between each two lines, and none above the first or under the last, got " .. tostring(fs:GetStringHeight()))
	fs:SetSpacing(0)
	do
		-- A string measures in the font it draws in: its own, else its font object's (GetFont's answer).
		local object = e.CreateFont("KstyleStubInheritedFont")
		object:SetFont("Fonts\\FRIZQT__.TTF", 20, "")
		fs:SetFontObject(object)
		assert(select(2, fs:GetFont()) == 20 and fs:GetUnboundedStringWidth() == 140, "a string with a font object and no font of its own measures in the object's size, got " .. tostring(fs:GetUnboundedStringWidth()))
		fs:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
		assert(fs:GetUnboundedStringWidth() == 70, "and in its own again after SetFont")
	end
	fs:SetWidth(200)
	assert(fs:GetNumLines() == 1 and fs:GetStringHeight() == 12, "one line where they fit")
	fs:SetWidth(40)
	fs:SetMaxLines(2)
	assert(fs:GetNumLines() == 2 and fs:GetStringHeight() == 24, "a line cap holds the count")
	fs:SetMaxLines(0)
	fs:SetWordWrap(false)
	assert(fs:GetNumLines() == 1 and fs:GetStringHeight() == 12, "word wrap off is one line")
	fs:SetText("aaaa\nbbbb")
	assert(fs:GetNumLines() == 2, "and an explicit break starts another")
	fs:SetWordWrap(true)
	fs:SetText("aaaa\nbbbb cccc")
	assert(fs:GetNumLines() == 3, "a break and a wrap together")
end

-- Protection, forbidden marks, keyboard, mouse wheel, focus and click registration answer as the client's
-- (Blizzard_APIDocumentationGenerated at Forever 9dc84f0), so no safety check or input switch reads nothing.
do
	local e = Stubs.NewEnv()
	local plain = e.CreateFrame("Frame", nil, e.UIParent)
	local secure = e.CreateFrame("Button", nil, e.UIParent, "SecureActionButtonTemplate")
	local protected, explicit = plain:IsProtected()
	assert(protected == false and explicit == false, "a plain frame is not protected")
	protected, explicit = secure:IsProtected()
	assert(protected == true and explicit == true, "a frame made from a Secure template is protected")
	assert(plain:IsForbidden() == false, "a frame is not forbidden until marked")
	plain:SetForbidden()
	assert(plain:IsForbidden() == true, "SetForbidden marks a frame forbidden")
	assert(e.CreateFont():IsForbidden() == false, "a Font answers IsForbidden")

	for _, pair in ipairs({ { "EnableKeyboard", "IsKeyboardEnabled" }, { "EnableMouseWheel", "IsMouseWheelEnabled" } }) do
		local enable, read = pair[1], pair[2]
		assert(plain[read](plain) == false, read .. " is false until " .. enable)
		plain[enable](plain, true)
		assert(plain[read](plain) == true, enable .. "(true) turns it on")
		plain[enable](plain)
		assert(plain[read](plain) == false, enable .. "() turns it off")
		raises(function() plain[enable](plain, e.Secret(true)) end, "secret values are not allowed")
		e.SetCombat(true)
		plain[enable](plain, true)
		raises(function() secure[enable](secure, true) end, "ADDON_ACTION_BLOCKED")
		e.SetCombat(false)
		secure[enable](secure, true)
		assert(secure[read](secure) == true, enable .. " works on a protected frame out of combat")
	end

	local a, b = e.CreateFrame("EditBox", nil, e.UIParent), e.CreateFrame("EditBox", nil, e.UIParent)
	local focus = {}
	for name, box in pairs({ a = a, b = b }) do
		box:SetScript("OnEditFocusGained", function() focus[#focus + 1] = name .. "+" end)
		box:SetScript("OnEditFocusLost", function() focus[#focus + 1] = name .. "-" end)
	end
	assert(a:HasFocus() == false, "no box has the focus at first")
	a:SetFocus()
	a:SetFocus()
	b:SetFocus()
	assert(b:HasFocus() and not a:HasFocus(), "the focus moves to the box that takes it")
	a:ClearFocus()
	b:ClearFocus()
	assert(not b:HasFocus(), "ClearFocus gives the focus up")
	assert(table.concat(focus, " ") == "a+ a- b+ b-", "each focus change runs its scripts once, got " .. table.concat(focus, " "))

	local button = e.CreateFrame("Button", nil, e.UIParent)
	assert(e.TakesClick(button, "RightButton"), "a button that never registered takes the click")
	button:RegisterForClicks("RightButtonUp")
	assert(e.TakesClick(button, "RightButton") and not e.TakesClick(button), "a button takes only the clicks it registered")
	button:RegisterForClicks("AnyUp")
	assert(e.TakesClick(button, "MiddleButton"), "AnyUp takes every mouse button")
end

-- A strict environment raises on a method the stub has not modelled, so a test that opts in cannot pass through a
-- silent no-op; any other environment keeps doing nothing. A string, edit box or Font with no look of its own shows its
-- font object's.
do
	local strictEnv = Stubs.NewEnv({ strict = true })
	local strict = strictEnv.CreateFrame("Frame")
	raises(function() strict:StopMovingOrSizing() end, "stub method StopMovingOrSizing on a Frame is not modelled")
	strict:SetID(4)
	assert(strict:GetID() == 4 and strict:GetAlpha() == 1, "a strict frame still answers what was stored or defaulted")
	Stubs.NewEnv().CreateFrame("Frame"):StopMovingOrSizing()
	local here = debug.getinfo(1, "l").currentline
	local sourced, sourcedRegion = strictEnv.CreateFrame("Frame"), strict:CreateFontString(nil, "OVERLAY")
	assert(sourced:GetSourceLocation() == "Tools/regression/test-stubs.lua:" .. (here + 1)
		and sourcedRegion:GetSourceLocation() == sourced:GetSourceLocation(), "a frame and a region answer the file and line that made them, got " .. tostring(sourced:GetSourceLocation()))
	assert(rawget(sourced, "_source") == nil, "the location lives beside the frame, so a test listing its fields does not see it")

	local font = strictEnv.CreateFont("TestLookFont")
	font:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	font:SetTextColor(1, 0.5, 0)
	font:SetJustifyH("LEFT")
	local looked = strict:CreateFontString(nil, "OVERLAY")
	assert(looked:GetJustifyH() == "CENTER" and looked:GetSpacing() == 0, "a fresh string shows UI.xsd's FontString defaults")
	looked:SetFontObject(font)
	assert(looked:GetJustifyH() == "LEFT" and select(2, looked:GetTextColor()) == 0.5, "a string shows its font object's look")
	looked:SetFontObject("TestLookFont")
	assert(looked:GetJustifyH() == "LEFT" and looked:GetFont() == "Fonts\\FRIZQT__.TTF", "a font object named by its global reads through too")
	looked:SetJustifyH("RIGHT")
	assert(looked:GetJustifyH() == "RIGHT", "a string's own look wins")
	local copy = strictEnv.CreateFont()
	copy:CopyFontObject(looked)
	assert(copy:GetJustifyH() == "RIGHT" and select(2, copy:GetTextColor()) == 0.5, "a copy takes the look the source shows, its own and its font object's")
end

-- A fresh Font, FontString or EditBox shows TEST_DEFAULT_LOOK: test-only defaults, not yet measured in the client, the
-- engine's standard look, with an EditBox justified left. Each line that measures them fits the chat box.
-- SetFontObject replaces every field the font object defines and leaves the string's own value for a field it does
-- not. A type the table lacks has no modelled look: a strict environment raises, any other answers one nil.
do
	local GETTERS = { "GetTextColor", "GetShadowColor", "GetShadowOffset", "GetSpacing", "GetJustifyH", "GetJustifyV", "GetIndentedWordWrap" }
	local function Look(object)
		local parts = {}
		for _, getter in ipairs(GETTERS) do
			local values = { object[getter](object) }
			for i = 1, #values do
				values[i] = tostring(values[i])
			end
			parts[#parts + 1] = table.concat(values, ",")
		end
		return table.concat(parts, " ")
	end
	local e = Stubs.NewEnv({ strict = true })
	local standard = "1,1,1,1 0,0,0,0 0,0 0 CENTER MIDDLE false"
	local fresh = e.UIParent:CreateFontString(nil, "OVERLAY")
	assert(Look(fresh) == standard, "a fresh string shows the standard look, got " .. Look(fresh))
	assert(Look(e.CreateFont()) == standard, "a fresh Font shows the standard look, got " .. Look(e.CreateFont()))
	local box = e.CreateFrame("EditBox")
	assert(Look(box) == "1,1,1,1 0,0,0,0 0,0 0 LEFT MIDDLE false", "a fresh edit box shows the standard look, justified left, got " .. Look(box))
	local lines = Stubs.MEASURE_LOOK_LINES
	for _, line in ipairs({ lines.make.Font, lines.make.FontString, lines.make.EditBox, lines.print, lines.ownLook, lines.nextFont }) do
		assert(#line <= 255 and line:find("^/run "), "each measuring line is one /run that fits the chat box: " .. line)
	end
	raises(function() e.CreateFrame("Frame"):GetTextColor() end, 'GetTextColor on a Frame answers a value that is not documented or measured; measure it in the client with: /run print(CreateFrame("Frame"):GetTextColor())')
	local loose = Stubs.NewEnv().CreateFrame("Frame")
	assert(select("#", loose:GetShadowOffset()) == 1 and loose:GetShadowOffset() == nil, "a loose environment answers one nil")

	local normal, highlight = e.CreateFont(), e.CreateFont()
	normal:SetTextColor(1, 0.82, 0)
	highlight:SetTextColor(1, 1, 1)
	highlight:SetShadowOffset(1, -1)
	local own = e.UIParent:CreateFontString(nil, "OVERLAY")
	own:SetFontObject(normal)
	own:SetTextColor(0, 1, 0)
	own:SetSpacing(4)
	assert(select(2, own:GetTextColor()) == 1 and select(3, own:GetTextColor()) == 0, "a colour set after SetFontObject is the string's")
	own:SetFontObject(highlight)
	assert(select(3, own:GetTextColor()) == 1 and select(2, own:GetShadowOffset()) == -1, "SetFontObject replaces every field the font object defines")
	assert(own:GetSpacing() == 4, "and leaves the string's own value for a field the font object does not define")
	highlight:SetTextColor(0.5, 0.5, 0.5)
	assert(own:GetTextColor() == 0.5, "the string shows its font object's look as it changes")
	own:SetTextColor(0, 0, 1)
	assert(own:GetTextColor() == 0 and select(3, own:GetTextColor()) == 1, "a setter gives the string its own look again")
end

-- A colour Blizzard's XML takes from the engine, such as GameFontNormal's NORMAL_FONT_COLOR, is defined: it reads the
-- test-only table's Engine value, SetFontObject hands it over, a copy keeps it and a setter replaces it. An engine value
-- the table lacks raises in a strict environment and answers one nil in any other.
do
	local Fonts = dofile("Tools/regression/blizzard_fonts.lua")
	local e = Stubs.NewEnv({ strict = true })
	local normal = Fonts.Make(e, "GameFontNormal")
	local shown = table.concat({ normal:GetTextColor() }, ",")
	assert(shown == "1,0.82,0,1", "GameFontNormal shows NORMAL_FONT_COLOR, Blizzard's yellow, got " .. shown)
	assert(select(2, Fonts.Make(e, "GameFontNormalSmall"):GetTextColor()) == 0.82, "so does GameFontNormalSmall")
	local offset = table.concat({ Fonts.Make(e, "GameFontNormalSmall"):GetShadowOffset() }, ",")
	assert(offset == "1,-1", "GameFontNormalSmall casts its family's shadow at 1,-1, as each member of SystemFont_Shadow_Small does (Fonts.xml:39-73), got " .. offset)
	local line = Stubs.MEASURE_LOOK_LINES.engine.NORMAL_FONT_COLOR
	assert(#line <= 255 and line:find("^/run "), "the line that measures it is one /run that fits the chat box: " .. line)
	local own = e.UIParent:CreateFontString(nil, "OVERLAY")
	own:SetTextColor(0, 1, 0)
	own:SetFontObject(normal)
	assert(own:GetTextColor() == 1 and select(2, own:GetTextColor()) == 0.82, "SetFontObject hands the engine colour over, replacing the string's own")
	local copy = e.CreateFont()
	copy:CopyFontObject(normal)
	assert(select(2, copy:GetTextColor()) == 0.82, "a copy keeps the engine colour")
	normal:SetTextColor(0, 0, 1)
	assert(normal:GetTextColor() == 0 and own:GetTextColor() == 0, "a setter replaces it, and a string using the font follows")
	local small, white = Fonts.Make(e, "GameFontNormalSmall"), e.CreateFont()
	white:SetTextColor(1, 1, 1)
	small:SetFontObject(white)
	assert(select(2, small:GetTextColor()) == 1, "SetFontObject replaces a Font's engine colour too")
	local unknown = e.CreateFont()
	e.EngineLook(unknown, "TextColor", "KSTYLEUI_PROBE_COLOR")
	raises(function() unknown:GetTextColor() end, "GetTextColor on a Font answers a value that is not documented or measured; measure it in the client with: /run print(KSTYLEUI_PROBE_COLOR:GetRGBA())")
	local loose = Stubs.NewEnv()
	local looseFont = loose.CreateFont()
	loose.EngineLook(looseFont, "TextColor", "KSTYLEUI_PROBE_COLOR")
	assert(select("#", looseFont:GetTextColor()) == 1 and looseFont:GetTextColor() == nil, "a loose environment answers one nil for it")
end

-- The look model (the test-only defaults, the engine colours and the hand-over) answers only in a strict environment,
-- so no pin or ceiling of a loose test rests on its unmeasured values. A loose environment answers as before the model:
-- one nil for a look nothing set, no engine colour, and SetFontObject handing over the face alone. Both kinds read a
-- look the string's font object chain sets through to a string with no look of its own, as the client draws it.
do
	local Fonts = dofile("Tools/regression/blizzard_fonts.lua")
	local loose = Stubs.NewEnv()
	local fresh = loose.UIParent:CreateFontString(nil, "OVERLAY")
	assert(select("#", fresh:GetTextColor()) == 1 and fresh:GetTextColor() == nil, "a loose environment's fresh string answers one nil, not the test-only default")
	local normal = Fonts.Make(loose, "GameFontNormal")
	assert(normal:GetTextColor() == nil, "nor does a loose GameFontNormal answer the engine yellow")
	local white = loose.CreateFont()
	white:SetTextColor(1, 1, 1)
	local own = loose.UIParent:CreateFontString(nil, "OVERLAY")
	own:SetTextColor(0, 1, 0)
	own:SetFontObject(white)
	assert(own:GetTextColor() == 0 and select(2, own:GetTextColor()) == 1, "a loose SetFontObject leaves the string's own colour, though the font object sets one")
	own:SetFontObject(normal)
	assert(own:GetFont() ~= nil and own:GetFont() == normal:GetFont(), "and hands over the face alone")
	local source = loose.CreateFont()
	source:SetTextColor(0.25, 0.5, 0.75, 1)
	source:SetSpacing(3)
	local plain = loose.UIParent:CreateFontString(nil, "OVERLAY")
	plain:SetFontObject(source)
	local through = table.concat({ plain:GetTextColor() }, ",") .. " spacing " .. tostring(plain:GetSpacing())
	assert(through == "0.25,0.5,0.75,1 spacing 3", "a loose string with no colour or spacing of its own reads its font object's, got " .. through)
end

-- In a loose environment the one nil a look getter answers stands for a look nothing set, so copying it with the matching
-- setter, as Set(source:Get()) does, sets that look back to nothing set. The client's getter always answers numbers, so
-- such a copy never raises there. Any other missing number still raises, and a strict environment, whose getters answer
-- the measured defaults, keeps refusing a nil.
do
	local loose = Stubs.NewEnv()
	local unset, copy = loose.UIParent:CreateFontString(nil, "OVERLAY"), loose.UIParent:CreateFontString(nil, "OVERLAY")
	copy:SetShadowColor(1, 0, 0, 1)
	copy:SetShadowOffset(2, -2)
	copy:SetShadowColor(unset:GetShadowColor())
	copy:SetShadowOffset(unset:GetShadowOffset())
	assert(select("#", copy:GetShadowColor()) == 1 and copy:GetShadowColor() == nil, "a copied unset shadow colour reads unset")
	assert(select("#", copy:GetShadowOffset()) == 1 and copy:GetShadowOffset() == nil, "a copied unset shadow offset reads unset")
	raises(function() copy:SetShadowColor() end, "FontString:SetShadowColor(): colorR must be a number")
	raises(function() copy:SetShadowColor(nil, 0, 0) end, "FontString:SetShadowColor(): colorR must be a number")
	local strict = Stubs.NewEnv({ strict = true })
	local str = strict.UIParent:CreateFontString(nil, "OVERLAY")
	raises(function() str:SetShadowColor(nil) end, "FontString:SetShadowColor(): colorR must be a number")
end

-- Each look setter needs its numbers and refuses a secret from addon code, except a FontString's text colour, which
-- takes one (SimpleFontStringAPIDocumentation.lua:620, 633, 675; SimpleEditBoxAPIDocumentation.lua:857, 870, 902).
do
	local e = Stubs.NewEnv()
	local str, box = e.UIParent:CreateFontString(nil, "OVERLAY"), e.CreateFrame("EditBox")
	raises(function() str:SetShadowColor(0, 0, e.Secret(0)) end, "FontString:SetShadowColor(): secret values are not allowed")
	raises(function() str:SetShadowColor() end, "FontString:SetShadowColor(): colorR must be a number")
	raises(function() str:SetShadowOffset(1) end, "FontString:SetShadowOffset(): offsetY must be a number")
	str:SetTextColor(e.Secret(1), 0, 0)
	raises(function() str:SetTextColor(nil, 0, 0) end, "FontString:SetTextColor(): colorR must be a number")
	raises(function() box:SetTextColor(e.Secret(1), 0, 0) end, "EditBox:SetTextColor(): secret values are not allowed")
	raises(function() box:SetShadowOffset(e.Secret(1), 0) end, "EditBox:SetShadowOffset(): secret values are not allowed")
	str:SetShadowColor(0, 0, 0)
	str:SetShadowOffset(1, -1)
	assert(select(2, str:GetShadowOffset()) == -1, "a string stores a shadow it may take")
end

-- Methods one widget type documents are nil on the rest: the Font's alphabet and copy, the Slider's thumb and the
-- StatusBar's reverse fill.
do
	local e = Stubs.NewEnv()
	local str, frame = e.UIParent:CreateFontString(nil, "OVERLAY"), e.CreateFrame("Frame")
	assert(str.GetFontObjectForAlphabet == nil and str.CopyFontObject == nil, "a FontString has no alphabet or copy method")
	assert(e.CreateFont().GetFontObjectForAlphabet ~= nil, "a Font has them")
	assert(frame.GetThumbTexture == nil and frame.GetReverseFill == nil, "a Frame has no thumb or reverse fill")

	local slider = e.CreateFrame("Slider")
	local thumb = slider:GetThumbTexture()
	assert(thumb and thumb:GetObjectType() == "Texture" and thumb:GetParent() == slider and slider:GetThumbTexture() == thumb, "a slider always has its own thumb texture")
	local listed = false
	for _, region in ipairs({ slider:GetRegions() }) do
		listed = listed or region == thumb
	end
	assert(listed, "the thumb is one of the slider's regions")
	slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	assert(thumb:GetTexture() == "Interface\\Buttons\\UI-SliderBar-Button-Horizontal", "SetThumbTexture draws the asset in the thumb")
	local art = slider:CreateTexture()
	slider:SetThumbTexture(art)
	assert(slider:GetThumbTexture() == art, "a loose environment takes a texture object as the thumb")
	local strictSlider = Stubs.NewEnv({ strict = true }).CreateFrame("Slider")
	raises(function() strictSlider:SetThumbTexture(strictSlider:CreateTexture()) end, '/run local s = CreateFrame("Slider")')

	local status = e.CreateFrame("StatusBar")
	assert(status:GetReverseFill() == false, "a status bar fills from its start")
	status:SetReverseFill(true)
	assert(status:GetReverseFill() == true, "until SetReverseFill(true)")
	status:SetReverseFill(nil)
	assert(status:GetReverseFill() == false, "nil reads as false")
end

-- Resize bounds answer what SetResizeBounds gave; bounds never set, or a maximum never given, are unmeasured.
do
	local loose = Stubs.NewEnv().CreateFrame("Frame")
	assert(loose:GetResizeBounds() == nil, "a loose environment answers nothing for bounds never set")
	local e = Stubs.NewEnv({ strict = true })
	local frame = e.CreateFrame("Frame")
	raises(function() frame:GetResizeBounds() end, '/run local f = CreateFrame("Frame") print(f:GetResizeBounds())')
	frame:SetResizeBounds(10, 20)
	raises(function() frame:GetResizeBounds() end, "f:SetResizeBounds(10, 20)")
	frame:SetResizeBounds(10, 20, 300, 400)
	local minW, minH, maxW, maxH = frame:GetResizeBounds()
	assert(minW == 10 and minH == 20 and maxW == 300 and maxH == 400, "the bounds SetResizeBounds gave")
end

-- A string made from a Font template takes that Font as its font object; a strict environment refuses a template it
-- has no Font for.
do
	local e = Stubs.NewEnv()
	local font = e.CreateFont("TestTemplateFont")
	font:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	local templated = e.UIParent:CreateFontString(nil, "OVERLAY", "TestTemplateFont")
	assert(templated:GetFontObject() == font and templated:GetFont() == "Fonts\\FRIZQT__.TTF", "the template's Font is the string's font object")
	assert(e.UIParent:CreateFontString(nil, "OVERLAY", "NoSuchFont"):GetFontObject() == nil, "a loose environment leaves an unknown template alone")
	local strict = Stubs.NewEnv({ strict = true })
	raises(function() strict.UIParent:CreateFontString(nil, "OVERLAY", "NoSuchFont") end, "the template NoSuchFont is no Font in this environment")
end

-- The Blizzard fonts the stand-ins use carry their XML look (Tools/regression/blizzard_fonts.lua), and a font family's
-- members once families are modelled.
do
	local Fonts = dofile("Tools/regression/blizzard_fonts.lua")
	local e = Stubs.NewEnv({ strict = true })
	local tip = Fonts.Make(e, "GameTooltipText")
	assert(e.GameTooltipText == tip and Fonts.Make(e, "GameTooltipText") == tip, "made once, as the global")
	local path, height = tip:GetFont()
	assert(path == "Fonts\\FRIZQT__.TTF" and height == 12 and tip:GetJustifyH() == "LEFT" and tip:GetTextColor() == 1, "Tooltip_Med's face, left, in white")
	assert(tip:GetShadowOffset() == 0 and select(4, tip:GetShadowColor()) == 0, "the tooltip family gives no shadow, so its font shows the test-only default")
	local large = Fonts.Make(e, "GameFontDisableLarge")
	assert(select(2, large:GetFont()) == 16 and large:GetTextColor() == 0.5 and select(4, large:GetShadowColor()) == 1 and select(2, large:GetShadowOffset()) == -1, "SystemFont_Shadow_Large's face and shadow, in grey")
	local families = Stubs.NewEnv()
	families.ModelFontFamilies()
	local cyrillic = Fonts.Make(families, "GameFontNormal"):GetFontObjectForAlphabet("russian")
	path, height = cyrillic:GetFont()
	assert(path == "Fonts\\FRIZQT___CYR.TTF" and height == 12 and select(2, cyrillic:GetShadowOffset()) == -1, "a family's member carries its face and shadow")
end

-- The client swaps a button's state font inside the button: the label takes it, and a hook on the label's own
-- SetFontObject does not run.
do
	local e = Stubs.NewEnv()
	local button = e.CreateFrame("Button")
	local caption = button:CreateFontString(nil, "OVERLAY")
	button:SetFontString(caption)
	local normal, highlight = e.CreateFont(), e.CreateFont()
	button:SetNormalFontObject(normal)
	button:SetHighlightFontObject(highlight)
	local hooked = 0
	e.hooksecurefunc(caption, "SetFontObject", function()
		hooked = hooked + 1
	end)
	e.PointerOver(button, true)
	assert(caption:GetFontObject() == highlight and hooked == 0, "the label takes the highlight font and no hook on it runs")
	e.PointerOver(button, false)
	assert(caption:GetFontObject() == normal and hooked == 0, "and the normal font when the pointer leaves")
end

-- A button's text is its label's, as in the client: the button's SetText writes its label's text and its GetText reads
-- it back, whichever of the two set it. The game menu names its rows through the button (MainMenuFrameTemplates.lua:32
-- at Forever 9dc84f0), and a hook on a row's SetText reads the caption the player sees. As with the state font swap,
-- the label's own SetText hook does not run.
do
	local e = Stubs.NewEnv({ strict = true })
	local button = e.CreateFrame("Button")
	local caption = button:CreateFontString(nil, "OVERLAY")
	caption:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	button:SetFontString(caption)
	local hooked = 0
	e.hooksecurefunc(caption, "SetText", function()
		hooked = hooked + 1
	end)
	button:SetText("Options")
	assert(caption:GetText() == "Options", "a button's SetText writes its label's text, got " .. tostring(caption:GetText()))
	assert(hooked == 0, "the engine writes the label itself, so no hook on the label's own SetText runs")
	caption:SetText("Support")
	assert(button:GetText() == "Support", "a button's GetText reads its label's text, got " .. tostring(button:GetText()))
end

-- IsEnabled answers a secret while a test gives the button the ButtonState secret aspect, and a plain value otherwise.
do
	local e = Stubs.NewEnv()
	local button = e.CreateFrame("Button", nil, e.UIParent)
	button:Disable()
	assert(not e.issecretvalue(button:IsEnabled()) and button:IsEnabled() == false, "IsEnabled is plain without the aspect")
	button._secretButtonState = true
	assert(e.issecretvalue(button:IsEnabled()), "IsEnabled is a secret under the ButtonState aspect")
end

-- A button swaps its label into the font of its state, and by default runs none of the label's Lua hooks on the way
-- (stateFontHooks true runs them). Each mode's control: the label takes the state font, and the hook count says
-- which rule ran.
for _, hooks in ipairs({ false, true }) do
	local e = Stubs.NewEnv({ stateFontHooks = hooks })
	local mode = hooks and "with hooks" or "without hooks"
	local fonts = {}
	for _, state in ipairs({ "Normal", "Highlight", "Disabled" }) do
		fonts[state] = e.CreateFont("KstyleStubState" .. state)
		fonts[state]:SetFont("Fonts\\FRIZQT__.TTF", #state, "")
	end
	local button = e.CreateFrame("Button", nil, e.UIParent)
	local fontString = button:CreateFontString(nil, "OVERLAY")
	fontString:SetFont("Skin.ttf", 13, "")
	button:SetFontString(fontString)
	local hooked = 0
	e.hooksecurefunc(fontString, "SetFontObject", function() hooked = hooked + 1 end)
	e.PointerOver(button, true)
	assert(fontString:GetFont() == "Skin.ttf" and hooked == 0, mode .. ": a button with no state fonts leaves its label alone")
	button:SetNormalFontObject(fonts.Normal)
	button:SetHighlightFontObject(fonts.Highlight)
	button:SetDisabledFontObject(fonts.Disabled)
	local calls = hooks and 1 or 0
	local function shows(state, after, count)
		assert(fontString:GetFontObject() == fonts[state] and select(2, fontString:GetFont()) == #state,
			mode .. ": " .. after .. ", the label draws in the " .. state .. " font")
		assert(hooked == count, mode .. ": " .. after .. ", the label's hook ran " .. hooked .. " times, expected " .. count)
	end
	e.PointerOver(button, false)
	shows("Normal", "the pointer off", calls)
	e.PointerOver(button, true)
	shows("Highlight", "the pointer on", 2 * calls)
	button:SetButtonState("PUSHED")
	shows("Highlight", "pressed under the pointer", 3 * calls)
	button:Disable()
	shows("Disabled", "disabled", 4 * calls)
	button:Enable()
	shows("Highlight", "enabled again under the pointer", 5 * calls)
	e.PointerOver(button, false)
	button:LockHighlight()
	shows("Highlight", "the highlight locked", 7 * calls)
	button:UnlockHighlight()
	shows("Normal", "the highlight unlocked", 8 * calls)
end

-- CopyFontObject gives a font the face, the look and the font family members the source shows.
do
	local e = Stubs.NewEnv()
	local source = e.CreateFont("KstyleStubCopySource")
	source:SetFont("Skin.ttf", 13, "OUTLINE")
	source:SetTextColor(0.1, 0.2, 0.3, 1)
	source:SetShadowOffset(1, -1)
	source:SetJustifyH("LEFT")
	local members = { russian = e.CreateFont() }
	rawset(source, "_members", members)
	local copy = e.CreateFont("KstyleStubCopy")
	copy:CopyFontObject(source)
	local path, size, flags = copy:GetFont()
	assert(path == "Skin.ttf" and size == 13 and flags == "OUTLINE", "a copy draws in the source's face")
	assert(select(3, copy:GetTextColor()) == 0.3 and select(2, copy:GetShadowOffset()) == -1 and copy:GetJustifyH() == "LEFT",
		"a copy takes the source's colour, shadow and justification")
	assert(rawget(copy, "_members") == members, "a copy keeps the source's family members")
end

print("stubs ok")
