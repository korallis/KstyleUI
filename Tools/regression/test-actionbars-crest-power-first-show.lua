-- test-actionbars-crest-power-first-show.lua: AGENTS.md's Draw on first show for the crest's power readout
-- (KstyleUI_ActionBars/SlabPower.lua): the gauge's track and fill and the stand-in body's well, glass and sheen draw on
-- every first show. In game a texture anchored while it or a parent was hidden read IsRectValid false and was not drawn
-- (stubs/wow.lua models it), and the readout is built when it is first switched on, which can be while the crest stands
-- hidden on a Free element. So the walk below finds no shown texture with an invalid rect under the crest: saved on from a
-- fresh load and from a /reload in combat, switched on, through Show the crest Off, Minimal and Full, Frames and back, each
-- of its three choices, built on a hidden Free crest and shown by combat, the gauge first shown after that, the orb switched
-- off so the body first shows, the same build while power is secret, and a character with no orb, whose body shows from
-- the start.
local R = dofile("Tools/regression/ranged_env.lua")
local AB, Slots = R.AB, R.Slots

local ARCANE = { 168, 759, 116, 118, 12574, 12042, 12043, 12051, 1953, 122, 2136, 2139 }

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

local function Install(e)
	e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
	e.UnitPowerType = function() return 0, "MANA" end
	e.UnitPower = function(unit) return unit == "player" and 600 or 0 end
	e.UnitPowerMax = function(unit) return unit == "player" and 1000 or 0 end
end

local function Check(env, ns, label, what, hidden)
	env.RunTimers()
	local hub, st = ns.Slab.hub, ns.SlabPower.state
	assert(hub:IsVisible() == not hidden, label .. ": the crest is " .. (hidden and "hidden " or "shown ") .. what)
	local undrawn = Slots.Engine(env, Undrawn, hub, {})
	local first = undrawn[1]
	assert(#undrawn == 0, label .. " " .. what .. ": " .. #undrawn .. " shown textures under the crest have an invalid rect and are not drawn, the first "
		.. tostring(first and first:GetTexture()) .. "; lay them out again when they show")
	return st
end

local SAVED = { version = 49, profiles = { Default = { HudStyle = { style = "medallions" }, ActionBars = { crestPower = true } } } }

for _, case in ipairs({ { label = "MAGE with Arcane Power", known = ARCANE }, { label = "MAGE with no orb", known = { 168 }, bare = true } }) do
	local label = case.label
	local env, K, ns = R.New("MAGE", { known = case.known, saved = SAVED, before = Install })
	local st = Check(env, ns, label, "saved on, from a fresh load")
	assert(st.bar:IsVisible() and st.text:IsVisible(), label .. ": the gauge and number show from a fresh load")
	assert(st.body:IsVisible() == (case.bare == true), label .. ": the stand-in body shows only with no orb")

	K.Options.Write("ActionBars", "crestPower", false)
	Check(env, ns, label, "switched off")
	K.Options.Write("ActionBars", "crestPower", true)
	Check(env, ns, label, "switched on again")
	for _, look in ipairs({ "off", "minimal" }) do
		K.Options.Write("Crest", "look", look)
		env.RunTimers()
		K.Options.Write("Crest", "look", "full")
		Check(env, ns, label, "shown Full again after " .. look)
	end
	K.Options.Write("Crest", "look", "minimal")
	Check(env, ns, label, "shown Minimal")
	K.Options.Write("HudStyle", "style", "frames")
	Check(env, ns, label, "under Frames", true)
	K.Options.Write("HudStyle", "style", "medallions")
	Check(env, ns, label, "back under Medallions")
	for _, shows in ipairs({ "line", "number", "both" }) do
		K.Options.Write("Crest", "powerShows", shows)
		Check(env, ns, label, "drawing " .. shows)
	end
	for _, level in ipairs({ "off", "calm", "full" }) do
		K.Options.Write("Medallions", "motion", level)
		Check(env, ns, label, "at motion " .. level)
	end
	env.SetCombat(true)
	Check(env, ns, label, "in combat")
	env.SetCombat(false)
	Check(env, ns, label, "after combat")
	R.Clean(env, K)
end

-- Built while the crest stands hidden on a Free element: every piece is anchored while invisible. Combat shows the crest
-- with the number alone; the gauge first shows on the next choice and the body once the orb is switched off.
do
	local label = "built on a hidden Free crest"
	local env, K, ns = R.New("MAGE", { known = ARCANE, before = Install })
	K.Options.Write("Crest", "placement", "free")
	K.Options.Write("Crest", "powerShows", "number")
	K.Layout.Set("actionbars.crest", "shown", "combat")
	Check(env, ns, label, "out of combat on an In combat element", true)
	K.Options.Write("ActionBars", "crestPower", true)
	local st = Check(env, ns, label, "with the readout switched on while hidden", true)
	assert(st.bar and not st.bar:IsShown() and not st.body:IsShown(), label .. ": the readout is built, its gauge and body hidden")
	env.SetCombat(true)
	Check(env, ns, label, "shown by combat")
	assert(st.text:IsVisible(), label .. ": the number shows in combat")
	K.Options.Write("Crest", "powerShows", "both")
	Check(env, ns, label, "with the gauge first shown in combat")
	assert(st.bar:IsVisible(), label .. ": the gauge shows")
	assert(#env._blocked == 0, label .. ": the readout shown in combat makes no protected call")
	env.SetCombat(false)
	K.Layout.Set("actionbars.crest", "shown", "always")
	Check(env, ns, label, "on its element shown again")
	K.Options.Write("ActionBars", "crestOrb", false)
	Check(env, ns, label, "with the body first shown")
	assert(st.body:IsVisible(), label .. ": the body shows with the orb off")
	R.Clean(env, K)
end

-- Built on a hidden Free crest while power is secret: SetValue gives the bar a secret aspect, and GetPoint answers secrets
-- for anything anchored to it (SecretWhenAnchoringSecret, SimpleScriptRegionResizingAPIDocumentation.lua at 9dc84f0), so
-- a texture anchored to the bar could not be laid out again when it shows. The stub's GetPoint stays plain, so this case
-- veils it for the readout's textures.
do
	local label = "built on a hidden Free crest with secret power"
	local env, K, ns = R.New("MAGE", { known = ARCANE, before = function(e)
		Install(e)
		e.UnitPower = function() return e.Secret(600) end
		e.UnitPowerMax = function() return e.Secret(1000) end
	end })
	K.Options.Write("Crest", "placement", "free")
	K.Layout.Set("actionbars.crest", "shown", "combat")
	Check(env, ns, label, "out of combat on an In combat element", true)
	K.Options.Write("ActionBars", "crestPower", true)
	local st = Check(env, ns, label, "with the readout switched on while hidden", true)
	assert(st.bar:IsAnchoringSecret(), label .. ": secret power gives the gauge's bar a secret aspect")
	for _, frame in ipairs({ st.bar, st.body }) do
		for _, region in ipairs({ frame:GetRegions() }) do
			local get = region.GetPoint
			rawset(region, "GetPoint", function(self, i)
				if not self:IsAnchoringSecret() then return get(self, i) end
				local point, to, relative, x, y = get(self, i)
				if point == nil then return end
				return env.Secret(point), env.Secret(to), env.Secret(relative), env.Secret(x), env.Secret(y)
			end)
		end
	end
	assert(not st.track:IsAnchoringSecret(), label .. ": the track anchors to the hub, not to the secret bar")
	env.SetCombat(true)
	Check(env, ns, label, "shown by combat")
	assert(st.bar:IsVisible() and st.track:IsVisible(), label .. ": the gauge and its track show")
	env.SetCombat(false)
	R.Clean(env, K)
end

-- A /reload in combat with the readout saved on: the crest waits for combat to end, then the readout first shows with it.
do
	local label = "WARRIOR after a /reload in combat"
	local env, K, ns = AB.New({ class = "WARRIOR", combatAtLogin = true, saved = SAVED, setup = function(e)
		e.C_Secrets = { ShouldAurasBeSecret = function() return false end }
		e.Enum.StatusBarRenderMode = { Linear = 0, Radial = 1 }
		e.UnitPowerType = function() return 1, "RAGE" end
		e.UnitPower = function() return e.Secret(40) end
		e.UnitPowerMax = function() return e.Secret(100) end
	end })
	AB.Enable(env, K)
	env.RunTimers()
	assert(not (ns.Slab.hub and ns.Slab.hub:IsShown()) and ns.SlabPower.state.bar == nil, label .. ": the crest waits for combat to end, and the readout with it")
	env.SetCombat(false)
	local st = Check(env, ns, label, "after combat")
	assert(st.bar:IsVisible() and st.text:IsVisible(), label .. ": the gauge and number show once combat ends, fed secret power")
	env.SetCombat(true)
	Check(env, ns, label, "in the next fight")
	assert(#env._errors == 0 and K.ErrorCount() == 0, AB.Errors(env))
end

print("test-actionbars-crest-power-first-show: ok")
