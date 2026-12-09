-- widget_env.lua: load the core with its widget kit into a stub environment and drive frames like a player.
--
--   local W = dofile("Tools/regression/widget_env.lua")
--   local env, K = W.New()          -- core loaded, saved data loaded and PLAYER_LOGIN fired
--   local button = K.Widgets.Button(K.Scale.Root(), { text = "OK" })
--   W.Enter(button); W.Settle(env)  -- hover, then run tweens to their end

local CoreEnv = dofile("Tools/regression/core_env.lua")

local W = {}
W.CoreEnv = CoreEnv

-- New(opts) -> env, KstyleUI. opts: the CoreEnv.New options, plus
--   layout   true to install a KstyleUI.Layout stand-in that records Register calls in env._layout and SetLive in env._live
--   boot     false to skip ADDON_LOADED and PLAYER_LOGIN
function W.New(opts)
	opts = opts or {}
	local setup = opts.setup
	opts.setup = function(env)
		env.UnitClass = function()
			return "Hunter", "HUNTER", 3
		end
		env._errors = env._errors or {}
		if setup then
			setup(env)
		end
	end
	local env, K = CoreEnv.New(opts)
	if opts.layout then
		env._layout = {}
		env._live = {}
		K.Layout = K.Layout or {}
		K.Layout.Register = function(frame, key, position, layoutOpts)
			env._layout[#env._layout + 1] = { frame = frame, key = key, position = position, opts = layoutOpts }
		end
		K.Layout.SetLive = function(key, live)
			env._live[key] = live ~= false
			return true
		end
	end
	if opts.boot ~= false then
		CoreEnv.Boot(env)
	end
	return env, K
end

-- The frames whose OnUpdate is set, such as the tween driver while it runs.
local function updating(env)
	local out = {}
	for _, frame in ipairs(env._frames) do
		if frame:GetScript("OnUpdate") then
			out[#out + 1] = frame
		end
	end
	return out
end

function W.Tick(env, dt)
	for _, frame in ipairs(updating(env)) do
		frame:GetScript("OnUpdate")(frame, dt or 0.016)
	end
end

-- FinishGroups(env, only) ends every animation group still playing on a shown frame, or on a shown texture of a shown
-- frame, that does not loop (only those only(group) accepts, when it is given), leaves its end alpha on its owner when
-- it is set to final alpha, and runs its OnFinished, as the client does once its animations have run; it reports
-- whether it ended any. With env._stalled set it ends none, as a client that never steps them.
local function Finish(owner, Shown, only)
	local finished = false
	for _, group in ipairs(owner._groups or {}) do
		local looping = group._state.Looping
		if group._playedAt and Shown(owner) and not (looping and looping[1] ~= "NONE") and (not only or only(group)) then
			group._playedAt = nil
			finished = true
			local final = group._state.ToFinalAlpha
			if final and final[1] then
				for _, animation in ipairs(group._anims or {}) do
					local to = animation._type == "Alpha" and animation._state.ToAlpha
					if to then
						owner:SetAlpha(to[1])
					end
				end
			end
			local onFinished = group:GetScript("OnFinished")
			if onFinished then
				onFinished(group, false)
			end
		end
	end
	return finished
end

-- Only a region with a group playing is asked whether it shows, and from its own fields, never through its methods: some
-- regions and frames are stand-ins that reject every call the addon must not make (test-layout-hover-auras, the engine's
-- aura slots).
local function FrameShown(frame)
	return frame:IsShown()
end

local function RegionShown(region)
	local parent = region._parent
	return region._shown ~= false and (parent == nil or parent == region or parent._shown ~= false)
end

function W.FinishGroups(env, only)
	local finished = false
	if env._stalled then return finished end
	for _, frame in ipairs(env._frames) do
		finished = Finish(frame, FrameShown, only) or finished
		for _, region in ipairs(frame._regions or {}) do
			finished = Finish(region, RegionShown, only) or finished
		end
	end
	return finished
end

-- Settle(env) steps every OnUpdate in 16 ms frames until none is left, at most 1000 frames, then ends the animation
-- groups that played (FinishGroups), and steps again for any OnUpdate their OnFinished started.
function W.Settle(env)
	for _ = 1, 1000 do
		if #updating(env) == 0 then
			if not W.FinishGroups(env) then
				return
			end
		else
			W.Tick(env, 0.016)
		end
	end
	error("Settle: an OnUpdate kept running for 1000 frames")
end

local function run(frame, script, ...)
	local fn = frame:GetScript(script)
	if fn then
		fn(frame, ...)
	end
end

-- Enter and Leave run the frame's script, then let the stub's client rules swap a button's state font.
local function pointer(frame, over)
	local env = rawget(frame, "_env")
	if env and env.PointerOver then
		env.PointerOver(frame, over)
	end
end

function W.Enter(frame)
	run(frame, "OnEnter", false)
	pointer(frame, true)
end

function W.Leave(frame)
	run(frame, "OnLeave", false)
	pointer(frame, false)
end

function W.Down(frame, button)
	run(frame, "OnMouseDown", button or "LeftButton")
end

function W.Up(frame, button)
	run(frame, "OnMouseUp", button or "LeftButton")
end

local function takesClick(frame, button)
	local env = rawget(frame, "_env")
	return not (env and env.TakesClick) or env.TakesClick(frame, button)
end

-- Click(frame) presses and releases the left button over the frame, then runs OnClick if the frame is enabled and takes
-- that click.
function W.Click(frame, button)
	W.Down(frame, button)
	W.Up(frame, button)
	if frame:IsEnabled() ~= false and takesClick(frame, button) then
		run(frame, "OnClick", button or "LeftButton", false)
	end
end

function W.Key(frame, key)
	run(frame, "OnKeyDown", key)
end

function W.Color(region)
	return region:GetVertexColor()
end

function W.Near(a, b, eps)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < (eps or 1e-6)
end

-- SameColor(region, r, g, b, a) is true when the region's vertex colour is r, g, b and, if given, a.
function W.SameColor(region, r, g, b, a)
	local cr, cg, cb, ca = region:GetVertexColor()
	if not (W.Near(cr, r) and W.Near(cg, g) and W.Near(cb, b)) then
		return false
	end
	return a == nil or W.Near(ca or 1, a)
end

-- SameRGB(region, r, g, b) compares the colour only, for regions drawn at a token's colour with their own alpha.
function W.SameRGB(region, r, g, b)
	return W.SameColor(region, r, g, b)
end

-- SameRimColor(rim, r, g, b) is true when a Parts.Rim holder is coloured r, g, b; an unpainted rim is false.
function W.SameRimColor(rim, r, g, b)
	local cr, cg, cb = rim:GetRimColor()
	return W.Near(cr, r) and W.Near(cg, g) and W.Near(cb, b)
end

-- Calls(object, method) -> the list of argument packs the object's method got, oldest first.
function W.Calls(object, method)
	local out = {}
	for _, call in ipairs(object._calls) do
		if call.method == method then
			out[#out + 1] = call.args
		end
	end
	return out
end

function W.LastCall(object, method)
	local calls = W.Calls(object, method)
	return calls[#calls]
end

-- Regions(frame, objectType) -> the regions made on the frame, of one type when given.
function W.Regions(frame, objectType)
	local out = {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if not objectType or region:GetObjectType() == objectType then
			out[#out + 1] = region
		end
	end
	return out
end

-- Text(frame) -> the texts of the font strings made on the frame, in creation order.
function W.Texts(frame)
	local out = {}
	for _, region in ipairs(W.Regions(frame, "FontString")) do
		out[#out + 1] = region:GetText()
	end
	return out
end

W.Raises = CoreEnv.Raises

-- W.Covers(env, overlay, visual) -> true when overlay sits on UIParent exactly over visual's screen rect,
-- with no anchor to visual, so a protected overlay never depends on visual's anchors.
function W.Covers(env, overlay, visual)
	local left, bottom, width, height = visual:GetRect()
	if not left or overlay:GetNumPoints() ~= 1 then
		return false
	end
	local ratio = visual:GetEffectiveScale() / overlay:GetEffectiveScale()
	local point, relative, relativePoint, x, y = overlay:GetPoint(1)
	local w, h = overlay:GetSize()
	return point == "BOTTOMLEFT" and relative == env.UIParent and relativePoint == "BOTTOMLEFT"
		and W.Near(x, left * ratio) and W.Near(y, bottom * ratio) and W.Near(w, width * ratio) and W.Near(h, height * ratio)
end


-- Lockdown(env, frames) models combat lockdown for frames that report protected in game: in lockdown the game blocks
-- anchoring a protected frame or a region one owns (docs/ORNAMENT-SPEC.md, Combat lockdown). It marks each of frames
-- protected (its IsProtected is W.Protected) and, while InCombatLockdown is true, records each anchoring call the game
-- would block in env._blockedAnchors, which it empties.
local ANCHORING = { SetPoint = true, SetAllPoints = true, ClearAllPoints = true, SetSize = true, SetWidth = true, SetHeight = true }
local REGIONS = { Texture = true, FontString = true, MaskTexture = true, Line = true }
function W.Protected()
	return true, true
end
local recording = {}

function W.Lockdown(env, frames)
	for _, frame in ipairs(frames) do
		frame.IsProtected = W.Protected
	end
	env._blockedAnchors = {}
	local meta = getmetatable(env.UIParent)
	if recording[meta] then return end
	recording[meta] = true
	local index = meta.__index
	meta.__index = function(object, key)
		local method = index(object, key)
		if not ANCHORING[key] or type(method) ~= "function" then return method end
		return function(self, ...)
			local e = self._env
			if e and e._blockedAnchors and e.InCombatLockdown() then
				local owner = REGIONS[self._type] and self._parent or self
				if owner and rawget(owner, "IsProtected") == W.Protected then
					e._blockedAnchors[#e._blockedAnchors + 1] = tostring(self._type) .. ":" .. key
				end
			end
			return method(self, ...)
		end
	end
end

return W
