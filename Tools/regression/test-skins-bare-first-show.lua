-- test-skins-bare-first-show.lua: a bare card's feathered backing laid out while its card was hidden is drawn on the card's first show, every texture of it with a valid rect: the quest card with Skins > Thin-line cards on at login (it builds hidden and shows after); and the RestedXP and Zygor guide cards and the damage and threat meter cards, each hidden when Thin-line cards or Meters > Bare card is switched on (as /kstyle setup's Birg does out of combat, the threat card down) and shown after.
local Boot = dofile("Tools/regression/questcard_guide_env.lua")
local S = dofile("Tools/regression/skins_env.lua")
local Fake = dofile("Tools/regression/zygor_fake.lua")
local Quests = dofile("Tools/regression/quests_fake.lua")
local Measure = dofile("Tools/regression/databars_env.lua")
local M = dofile("Tools/regression/meters_env.lua")

-- Owner's in-game reading 2026-11-27: a texture anchored while its frame was hidden read IsRectValid false and was not drawn.
local function Undrawn(owner, what)
	local slice = owner.bareScrim
	assert(owner.bareOn and slice, what .. ": the card wears the bare backing")
	assert(owner:IsVisible(), what .. ": the card shows")
	local bad = 0
	for i = 1, 9 do
		local texture = slice[i]
		if texture:IsVisible() and not texture:IsRectValid() then bad = bad + 1 end
	end
	assert(bad == 0, what .. ": " .. bad .. " of the backing's textures have no valid rect on the first show and are not drawn")
end

-- The quest card, Thin-line cards on at login: it builds hidden and shows after.
local R = Boot({ width = 1920, height = 1080, skins = { cards = { line = true } } })
local env, K, ns = R.env, R.K, R.ns
assert(ns.Style.Line(), "Thin-line cards is on at login")
Undrawn(ns.Quests.Parts().glass, "quest card")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))

-- The RestedXP guide card, hidden when Thin-line cards is switched on.
R = Boot({ width = 1920, height = 1080 })
env, K, ns = R.env, R.K, R.ns
local guide = R.rxp.RXPFrame
assert(not ns.Style.Line() and guide:IsVisible(), "Thin-line cards starts off, the guide shown")
guide:Hide()
K.Options.Write("Skins", "cards.line", true)
R.settle()
guide:Show()
R.settle()
Undrawn(K.Skin.Parts(guide).backdrop, "RestedXP guide card")
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))

-- Zygor's guide card, hidden when Thin-line cards is switched on.
local zygor
local zenv, ZK = S.New({
	width = 1920, height = 1080,
	saved = {
		version = 12, profiles = { Default = { Layout = { preset = "DPS" } } },
		characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
	},
	setup = function(e)
		e._textWidth = Measure.TextWidth
		Quests.Install(e, Quests.List(8))
		zygor = Fake.Install(e, {})
	end,
	before = function(e) Quests.Tracker(e, S.Blizzard(e)) end,
})
ZK.Modules.Enable("Skins")
zenv.RunTimers()
S.LoadAddOn(zenv, "Blizzard_ObjectiveTracker")
zenv.RunTimers()
zygor.Show()
zenv.RunTimers()
S.W.Settle(zenv)
zenv.RunTimers()
local zcard = ZK.Skin.Parts(zygor.frame.Border).backdrop
assert(zcard and zcard:IsVisible(), "Zygor's guide card shows")
zygor.frame:Hide()
ZK.Options.Write("Skins", "cards.line", true)
zenv.RunTimers()
zygor.frame:Show()
zenv.RunTimers()
Undrawn(zcard, "Zygor guide card")
assert(#zenv._errors == 0 and ZK.ErrorCount() == 0, "no error: " .. tostring(zenv._errors[1]))

-- The damage and threat meter cards, each hidden when Bare card is switched on.
local menv, MK, mns = M.New({ saved = { version = 38, account = { setupSeen = true }, profiles = { Default = { Meters = { followRole = false } } } } })
M.Enable(menv, MK)
local damage = mns.Damage.list
local threat = mns.BarList.New(MK.Scale.Root(), "threat", { width = 218, height = 128, columns = function() return { value = true, percent = true } end })
threat:SetRow(1, "Kragar", "WARRIOR", "friendly", 80, 100, "80", "80%")
menv.RunTimers()
assert(damage.panel:IsVisible() and threat.panel:IsVisible() and not damage.panel.bareOn, "both cards show, Bare card off")
damage.holder:Hide()
threat.holder:Hide()
M.Write(menv, MK, "bareCard", true)
threat:Restyle()
damage.holder:Show()
threat.holder:Show()
menv.RunTimers()
Undrawn(damage.panel, "damage meter card")
Undrawn(threat.panel, "threat card")
assert(#menv._errors == 0 and MK.ErrorCount() == 0, "no error: " .. tostring(menv._errors[1]))
print("ok skins bare first show: every bare card's backing is drawn on its first show")
