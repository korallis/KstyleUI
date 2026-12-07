-- test-unitframes-preview.lua: the settings window shows the unit frames page, one frame's rows at a time, and a live preview of the frame being customised.
local U = dofile("Tools/regression/unitframes_env.lua")
local O = dofile("Tools/regression/options_env.lua")
local Load = dofile("Tools/regression/load_files.lua")
local W = U.W

-- These checks pin the classic plate's preview, the style setting's other choice; the Medallions slab is checked at the end.
local PLATE = { enabled = true }
for _, kind in ipairs(U.KINDS) do
	PLATE[kind] = U.Older(kind)
	PLATE[kind].style = "plate"
end
PLATE.target.auras = false
local env, K, ns = O.New({
	setup = U.Install,
	saved = { version = 2, profiles = { Default = { UnitFrames = PLATE } }, characters = {} },
	before = function(e)
		Load(U.Files(), e)
	end,
})
local uf = env._addons.KstyleUI_UnitFrames
assert(K.Modules.IsRunning("UnitFrames"), "the module runs")

local function settle()
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

local function has(list, label)
	for _, value in ipairs(list) do
		if value == label then
			return true
		end
	end
	return false
end

K.Options.Open("UnitFrames")
settle()
assert(ns.Window.State().page == "UnitFrames", "the unit frames page opens")
local labels = O.Labels(ns.Window.State().items)
assert(has(labels, "Frame to customise"), "the page has the frame picker")
assert(has(labels, "Player: frame") and not has(labels, "Target: frame"), "only the player frame's rows show at first")

-- The preview is the module's own builder, drawing the player frame with sample values.
local pane = ns.Window.Parts().preview
local preview = pane.current
assert(preview and preview ~= pane.placeholder and preview.Refresh, "the preview is the module's frame")
assert(preview.kind == "player", "the preview starts on the player frame")
local view = preview.views.player
assert(U.Shown(env, view.name) == "VALERIN", "the sample name in capitals")
assert(U.Shown(env, view.healthText) == math.ceil(3120 / 3980 * 100) .. "%" and U.Shown(env, view.healthSub) == "3.1K / 3.9K",
	"at the Medallions size the sample reads the percent by Blizzard's ceil formula on the track, current and max in the row")
assert(view.power:IsVisible() and view.powerText:IsVisible(), "the row keeps the sample's power bar and number, the name giving up room for them")
assert(view.icons.leader:IsShown(), "the player sample shows where the leader icon sits")
do
	-- The sample's power bar reads the player's own power type (the owner's ruling of 2026-11-08: power is never
	-- class-coloured by default), so a warrior's preview shows a rage-red bar, not the class colour or a flat blue.
	local c = view.power.colorRGBA
	local pr, pg, pb = c[1], c[2], c[3]
	local er, eg, eb = uf.Unit.PowerTypeColor("player")
	assert(math.abs(pr - er) < 1e-6 and math.abs(pg - eg) < 1e-6 and math.abs(pb - eb) < 1e-6, "the player sample's power bar wears the player's power type colour")
	local cr, cg, cb = K.Theme.ClassColor(K.Theme.Class())
	assert(not (math.abs(pr - cr) < 1e-6 and math.abs(pg - cg) < 1e-6 and math.abs(pb - cb) < 1e-6), "and not the class colour")
end
assert(view.geometry.glass.x < view.geometry.portrait.x + view.geometry.portrait.w, "the sample's glass runs under its portrait")
assert(view.ring:IsShown() and not view.portraitChrome.rim[1]:IsShown(), "the sample portrait is round by default, as the owner's mockup draws it")
assert(view.badgeChrome.rim[1]:IsShown(), "with the octagon level badge on the ring")
K.Options.Write("UnitFrames", "player.portraitShape", "chamfered")
settle()
assert(view.portraitChrome.rim[1]:IsShown() and not view.ring:IsShown(), "the square portrait is the other choice")
assert(env._unmasked[view.portrait] == true, "the sample asks for the square portrait the rounded mask masks")
assert(view.badgeChrome.rim[1]:IsShown(), "the sample's level badge is the octagon there too")
local cast = preview.casts.player
assert(cast and cast.frame:IsShown() and U.Shown(env, cast.text) == "Frostbolt", "the player sample shows a cast bar under the frame, its spell as the game writes it")
K.Options.Write("UnitFrames", "player.portraitShape", "round")
settle()
assert(view.ring:IsShown() and not view.portraitChrome.rim[1]:IsShown(), "a round portrait shows in the preview")
assert(view.badgeChrome.rim[1]:IsShown(), "with the octagon badge on its ring")
K.Options.Write("UnitFrames", "player.portraitShape", "chamfered")
settle()
for _, frame in ipairs(env._frames) do
	if frame:GetParent() == preview or (frame:GetParent() and frame:GetParent():GetParent() == preview) then
		assert(frame._template == nil, "the preview makes no secure frames")
	end
end

-- Picking another frame shows its rows and its preview.
K.Options.Write("UnitFrames", "edit", "target")
settle()
labels = O.Labels(ns.Window.State().items)
assert(has(labels, "Target: frame") and not has(labels, "Player: frame"), "picking the target shows the target's rows")
assert(preview.kind == "target", "the preview follows the picked frame")
local target = preview.views.target
assert(U.Shown(env, target.name) == "FROST HOWLER", "the target sample")
assert(target.marker:IsShown() and target.glowFrame:IsShown(), "the target sample shows a raid marker and the threat glow")
local tr, tg, tb = K.Theme.ThreatColor(3)
assert(W.SameRGB(target.glow[1], tr, tg, tb), "the sample's threat glow is the tanking colour")
assert(target.geometry.portrait.x > target.geometry.panel.x, "the target sample mirrors the player frame")

-- Settings redraw the preview at once.
K.Options.Write("UnitFrames", "target.healthText", "currentMax")
settle()
assert(U.Shown(env, target.healthText) == "2.2K / 4K", "a new text format shows in the preview")
K.Options.Write("UnitFrames", "target.portrait", false)
settle()
assert(target.portraitFrame:IsShown() == false, "switching the portrait off hides it in the preview")
K.Options.Write("UnitFrames", "target.healthColor", "custom")
K.Options.Write("UnitFrames", "target.healthCustom", { r = 0.3, g = 0.6, b = 0.9 })
settle()
local last = W.LastCall(target.health, "SetStatusBarColor")
assert(last[1] == 0.3 and last[2] == 0.6 and last[3] == 0.9, "a custom colour shows in the preview")
K.Options.Write("UnitFrames", "target.castbarColor", "reaction")
settle()
local castColor = W.LastCall(preview.casts.target.bar, "SetStatusBarColor")
local hr, hg, hb = K.Theme.ReactionColor(2)
assert(castColor[1] == hr and castColor[2] == hg and castColor[3] == hb, "a reaction cast bar shows the hostile sample's colour")
K.Options.Write("UnitFrames", "target.castbarOrientation", "LEFT")
settle()
assert(W.LastCall(preview.casts.target.bar, "SetReverseFill")[1] == true, "the sample cast bar fills the chosen way")
K.Options.Write("UnitFrames", "target.castbar", false)
settle()
assert(not preview.casts.target.frame:IsShown(), "switching the cast bar off hides it in the preview")
assert(preview.auraCount == 0, "the target sample shows no auras while they are off")
K.Options.Write("UnitFrames", "target.auras", true)
settle()
assert(preview.auraCount > 0 and preview.auraIcons.target[1]:IsShown(), "switching target auras on shows sample aura icons")
local bevels = 0
for _, region in ipairs(W.Regions(preview.auraIcons.target[1], "Texture")) do
	local set = W.LastCall(region, "SetTexture")
	if set and (set[1] == (K.Tokens.Texture("ringLine3")) or set[1] == (K.Tokens.Texture("ringLine2"))) then
		bevels = bevels + 1
	end
end
assert(bevels == 10, "the sample aura icons wear the live aura tile: the socket's line and rim, each ring's four corners and centre from its texture")
K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraPosition"), "RIGHT")
K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraGrowth"), "LEFT_DOWN")
settle()
local sampleHost = preview.auraHosts.target
local hp, hrel, hrp = sampleHost:GetPoint(1)
assert(hp == "TOPLEFT" and hrel == preview.holders.target and hrp == "TOPRIGHT", "the sample aura row sits right of the frame, as live")
for i, icon in ipairs(preview.auraIcons.target) do
	if icon:IsShown() then
		local ip, irel = icon:GetPoint(1)
		assert(irel == sampleHost and ip == "TOPRIGHT", "sample icon " .. i .. " grows from the row's right corner, inside the row")
	end
end
K.Options.Write("UnitFrames", "edit", "boss")
settle()
assert(preview.kind == "boss" and U.Shown(env, preview.views.boss.levelText) == "??", "the boss sample shows a skull level")
local liveBoss = uf.Frames.Get("boss").views[1].geometry.portrait.h
local _, sampleBoss = preview.holders.boss:GetSize()
assert(math.abs(sampleBoss - liveBoss) <= 2 + K.Scale.Pixel(1), "the boss sample is one live boss frame tall, within its pixel snap: " .. sampleBoss .. ", live " .. liveBoss)

-- The Medallions target: its sample sockets centred under it.
K.Options.Write("UnitFrames", "edit", "target")
K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraPosition"), "CENTER")
settle()
local cp, crel, crp = preview.auraHosts.target:GetPoint(1)
assert(cp == "TOP" and crel == preview.holders.target and crp == "BOTTOM", "the sample sockets hang centred under the frame")
local first = preview.auraIcons.target[1]
local fp, frel, frp, fx = first:GetPoint(1)
assert(frel == preview.auraHosts.target and fp == "TOPLEFT" and frp == "TOP" and fx < 0, "the sample row is centred on the host's top")
-- Round 6 (Astra #3, Opus #2): the sample sockets show what the aura settings do: the full grid (columns by rows),
-- a sample time left on each socket while Aura timers is on, stack counts, and the "+N" chip on the last cell as
-- the live row draws it when more auras are up than it holds.
do
	local columns = 6
	K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraColumns"), columns)
	K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraRows"), 1)
	K.Options.Write("UnitFrames", "target.auraTimer", true)
	settle()
	local rows = uf.Settings.Value("target", "auraRows")
	assert(preview.auraCount == columns * rows, "the sample fills the grid: " .. preview.auraCount)
	local timers, stacks = 0, 0
	for i = 1, preview.auraCount do
		local tile = preview.auraTiles.target[i]
		if tile.timer:IsShown() and U.Shown(env, tile.timer):match("^%d+[sm]$") then
			timers = timers + 1
		end
		if tile.count:IsShown() and U.Shown(env, tile.count):match("^%d+$") then
			stacks = stacks + 1
		end
	end
	assert(timers >= columns - 1, "every socket but the chip's shows a sample time left: " .. timers)
	assert(stacks >= 1, "a sample socket shows a stack count")
	local chip = preview.auraChips.target
	assert(chip and chip:IsShown() and U.Shown(env, chip.text):match("^%+%d+$"), "a +N chip shows on the full row")
	local lastCell = preview.auraTiles.target[columns * rows].skin
	local cp1, crel1 = chip:GetPoint(1)
	assert(crel1 == lastCell and cp1 == "TOPLEFT", "the chip sits on the last cell, as the live row draws it")
	K.Options.Write("UnitFrames", "target.auraTimer", false)
	settle()
	for i = 1, preview.auraCount do
		assert(not preview.auraTiles.target[i].timer:IsShown(), "Aura timers off hides the sample times")
	end
	K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraRows"), 2)
	settle()
	assert(preview.auraCount == columns * 2, "a second row shows in the sample: " .. preview.auraCount)
	K.Options.Write("UnitFrames", "target." .. uf.Settings.AuraKey("target", "auraRows"), 1)
	K.Options.Write("UnitFrames", "target.auraTimer", true)
	settle()
end
K.Options.Write("UnitFrames", "boss.style", "lumen")
K.Options.Write("UnitFrames", "edit", "boss")
settle()
assert(preview.views.boss.geometry.form == "slab", "the boss sample is a Medallions slab")
local medallion = preview.views.boss.medallion
assert(medallion.portrait._state.Texture ~= nil or env._portraits[medallion.portrait] == "player", "the slab sample's medallion shows a portrait, not an empty disc")
assert(K.Effects.playerMedallion ~= medallion, "the sample's medallion never takes the live player's place for the level-up burst")
assert(not medallion.plaque:IsShown() or U.Shown(env, medallion.levelText) == "??", "the sample's level plaque shows the sample's level: " .. tostring(U.Shown(env, medallion.levelText)))

-- The Frames Lumen preview: the vitals line with its sample values and cast line, the sigil with its level line and
-- its sockets centred under it, and the boss card with its section cap.
K.Options.Write("HudStyle", "style", "frames")
K.Options.Write("UnitFrames", "player.style", "lumen")
K.Options.Write("UnitFrames", "edit", "player")
settle()
local vitals = preview.views.player
assert(vitals.geometry.form == "vitals", "the preview draws the vitals line")
assert(U.Shown(env, vitals.healthText) == "3.1K" and U.Shown(env, vitals.healthSub) == "/ 3.9K", "current, then the max: " .. U.Shown(env, vitals.healthText) .. " " .. U.Shown(env, vitals.healthSub))
assert(U.Shown(env, vitals.levelText) == "60" and vitals.disc:IsShown(), "the level in its disc")
assert(U.Shown(env, vitals.caption) == K.L["Battle Stance"], "a sample stance follows the name")
local line = preview.casts.player
assert(line and line.frame:IsShown() and line.line and U.Shown(env, line.label) == K.L["Casting"], "the sample cast is the vitals line's own cast line")
assert(line.frame:GetParent() == preview.holders.player, "inside the sample frame")
K.Options.Write("UnitFrames", "target.style", "lumen")
K.Options.Write("UnitFrames", "target.castbar", true)
K.Options.Write("UnitFrames", "edit", "target")
settle()
local sigil = preview.views.target
assert(sigil.geometry.form == "sigil" and U.Shown(env, sigil.caption) == "Level 61 elite \194\183 Beast", "the sigil sample with its level line: " .. U.Shown(env, sigil.caption))
cp, crel, crp = preview.auraHosts.target:GetPoint(1)
assert(cp == "TOP" and crel == preview.holders.target and crp == "BOTTOM", "the sample sockets hang centred under the sigil")
K.Options.Write("UnitFrames", "edit", "boss")
settle()
local card = preview.views.boss
assert(card.geometry.form == "card" and U.Shown(env, card.capLabel) == K.L["Boss"] and U.Shown(env, card.caption) == K.L["Boss"], "the boss sample is a card with its section cap")

-- A narrow compact focus sample drops its number's percent sign where the frame would: the sample's number reads 66
-- in a column only wide enough for that, and 66% once the row has room for the sign.
K.Options.Write("UnitFrames", "focus.power", true)
K.Options.Write("UnitFrames", "focus.powerText", "auto")
K.Options.Write("UnitFrames", "focus.castbar", false)
K.Options.Write("UnitFrames", "focus.textBar", false)
K.Options.Write("UnitFrames", "edit", "focus")
local signs = {}
for width = 160, 220, 5 do
	K.Layout.Set("unitframes.focus", "width", width)
	K.Layout.Set("unitframes.focus", "height", 32)
	preview.Refresh(preview)
	settle()
	local sample = preview.views.focus
	local g = sample.geometry
	if g.powerText then
		local want = g.powerBare and "66" or "66%"
		assert(g.compact and U.Shown(env, sample.powerText) == want, "the compact focus sample " .. width .. " units wide reads " .. want .. ", got " .. U.Shown(env, sample.powerText))
		signs[want] = true
	end
end
assert(signs["66"] and signs["66%"], "the narrow focus samples drop the percent sign and then keep it")

assert(uf.Frames.Get("player"), "the live frames exist alongside the preview")
assert(#env._errors == 0, "no errors: " .. tostring(env._errors[1]))
assert(K.ErrorCount() == 0, "KstyleUI caught no errors")
print("unitframes preview ok")
