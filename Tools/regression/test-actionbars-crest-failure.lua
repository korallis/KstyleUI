-- test-actionbars-crest-failure.lua: one crest piece that throws while it switches on or off stops nothing else. The
-- error is reported, every later piece still switches, the crest still shows or hides, and turning Action Bars off
-- still gives the player Blizzard's bars back. Source: the second review of the bars (finding 4, crest failure
-- boundary): a throw in one piece skipped the rest of the crest's pieces, and on module shutdown Blizzard's bars.
local AB = dofile("Tools/regression/actionbars_env.lua")

local FAILING, LATER = "SlabJewels", "SlabEnergy"

local function Start(crest, class)
	local saved = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { crest = crest } } } }
	local env, K, ns = AB.New({ width = 2560, height = 1440, class = class or "ROGUE", saved = saved })
	AB.Hiding(env)
	local fail, switched = {}, {}
	local throwing = ns[FAILING].SetEnabled
	ns[FAILING].SetEnabled = function(on)
		if fail[on] then error("injected crest piece failure, on = " .. tostring(on)) end
		return throwing(on)
	end
	local later = ns[LATER].SetEnabled
	ns[LATER].SetEnabled = function(on)
		switched[#switched + 1] = on
		return later(on)
	end
	return env, K, ns, fail, switched
end

local function Reported(env, on)
	return AB.Errors(env):find("injected crest piece failure, on = " .. tostring(on), 1, true) ~= nil
end

local function Clear(env, switched)
	for i = #env._errors, 1, -1 do env._errors[i] = nil end
	for i = #switched, 1, -1 do switched[i] = nil end
end

-- Switching on at module start: the throw is reported, later pieces switch on, and Action Bars keeps running.
do
	local env, K, ns, fail, switched = Start(true)
	fail[true] = true
	AB.Enable(env, K)
	assert(Reported(env, true), "the piece's error is reported")
	assert(K.Modules.IsRunning("ActionBars"), "a crest piece that throws on switching on does not stop Action Bars")
	assert(switched[#switched] == true, "the pieces after it switch on")
	assert(ns.Slab.HubShown(), "and the crest shows")
end

-- Show the crest on and off: each throw is reported, later pieces still switch, the crest still shows and hides.
do
	local env, K, ns, fail, switched = Start(false)
	AB.Enable(env, K)
	fail[true], fail[false] = true, true
	Clear(env, switched)
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(Reported(env, true), "switching on: the piece's error is reported")
	assert(switched[#switched] == true, "switching on: the pieces after it switch on")
	assert(ns.Slab.HubShown(), "switching on: the crest shows")
	Clear(env, switched)
	K.Options.Write("ActionBars", "crest", false)
	env.RunTimers()
	assert(Reported(env, false), "switching off: the piece's error is reported")
	assert(switched[#switched] == false, "switching off: the pieces after it switch off")
	assert(not ns.Slab.HubShown(), "switching off: the crest hides")
end

-- Turning Action Bars off: a throwing crest piece still lets the module give Blizzard's bars back.
do
	local env, K, ns, fail, switched = Start(true)
	AB.Enable(env, K)
	assert(K.Safe.IsHidden(env.MainActionBar), "Blizzard's bars are hidden while Action Bars runs")
	fail[false] = true
	Clear(env, switched)
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(Reported(env, false), "the piece's error is reported")
	assert(switched[#switched] == false, "the pieces after it switch off")
	assert(not K.Safe.IsHidden(env.MainActionBar) and env.MainActionBar:GetParent() == env.UIParent, "Blizzard's bars come back")
	assert(not ns.Slab.HubShown(), "and the crest is gone")
end

-- Turning Action Bars off: a piece that throws while the hidden crest updates it still lets the crest switch off,
-- drop its listeners and give Blizzard's bars back.
do
	local env, K, ns = Start(true)
	AB.Enable(env, K)
	local update = ns[FAILING].Update
	ns[FAILING].Update = function(...)
		if not ns.running then error("injected crest piece failure, on = update") end
		return update(...)
	end
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(AB.Errors(env):find("injected crest piece failure, on = update", 1, true), "the piece's error is reported")
	assert(not K.Safe.IsHidden(env.MainActionBar) and env.MainActionBar:GetParent() == env.UIParent, "Blizzard's bars come back")
	assert(not ns.Slab.CrestLive() and not ns.Slab.HubShown(), "the crest is switched off and hidden")
	env._combat = true
	env.FireEvent("PLAYER_REGEN_DISABLED")
	assert(not ns.Slab.InCombat(), "and its combat listener is gone")
end

-- Switching on: a piece that throws while the crest sizes its badge still lets every later piece switch on.
do
	local env, K, ns, _, switched = Start(false)
	AB.Enable(env, K)
	ns.SlabPower.Size = function()
		error("injected crest piece failure, on = size")
	end
	Clear(env, switched)
	K.Options.Write("ActionBars", "crest", true)
	env.RunTimers()
	assert(AB.Errors(env):find("injected crest piece failure, on = size", 1, true), "the piece's error is reported")
	assert(switched[#switched] == true, "the pieces after it switch on")
	assert(ns.Slab.CrestLive() and ns.Slab.HubShown(), "and the crest shows")
end

-- Turning Action Bars off as a shaman: Spirit Poles that throw while they update still let Blizzard's bars come back.
do
	local env, K, ns = Start(true, "SHAMAN")
	AB.Enable(env, K)
	local update = ns.Totems.Update
	ns.Totems.Update = function(...)
		if not ns.running then error("injected crest piece failure, on = totems") end
		return update(...)
	end
	K.Modules.Disable("ActionBars")
	env.RunTimers()
	assert(AB.Errors(env):find("injected crest piece failure, on = totems", 1, true), "the piece's error is reported")
	assert(not K.Safe.IsHidden(env.MainActionBar) and env.MainActionBar:GetParent() == env.UIParent, "Blizzard's bars come back")
	assert(not ns.Slab.CrestLive(), "and the crest is switched off")
end

print("crest failure boundary ok")
