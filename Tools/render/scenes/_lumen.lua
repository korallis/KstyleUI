-- _lumen.lua: the Lumen Rails HUD in the two states the mockup boards draw (handoff/arena2/parent: hud-questing.png
-- and hud-combat.png), on top of hud.lua. Every module renders where the Lumen layout puts it, with the module
-- settings Layout > Apply writes for the layout (Setup.Layouts.Settings): bar 1 alone, the pet and stance sockets in
-- two rows, the threat card in Tank only. The quests stand in their own column beside the story slot
-- (Setup.Layouts.Slot), the tracker at the anchor Apply writes into the "KstyleUI <layout>" Edit Mode layout
-- (Hud.StoryTracker), and the RestedXP guide's card in the top left corner, with RestedXP loaded.
--
--   local Lumen = dofile("Tools/render/scenes/_lumen.lua")
--   local scene = Lumen.Build("questing")     -- or "combat"; Lumen.Build(state, { layout = "Tank" })
--
-- questing: out of combat with no target, three quests, the guide in its corner, a party of three, the last fight's
-- meter. The guide's step list is folded in its card, by RestedXP's own rule, so the card reads the path.
-- combat: in combat with a party of five, the boss card, and the boss as the target, casting; the combat calm has
-- faded the slow cards (chat, the lens, the readout and menu, the XP line, the guide and the tracker) to 30%; the boss
-- emote that announces the cast shows on the encounter warnings lane above the target (_encounter.lua).
-- questing: the pointer rests on the player's meter row, so the card shows the last fight's top three spells.
local Common = dofile("Tools/render/scenes/_common.lua")
local Hud = dofile("Tools/render/scenes/hud.lua")
local Encounter = dofile("Tools/render/scenes/_encounter.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")
local Scene = Common.Scene

local Lumen = {}

local HEIGHT = 1080

-- The mockup's questing board: the seven quests the player tracks, of which the quest card shows three and scrolls
-- to the rest, with Forever's level on each title; and the party around the player.
Lumen.QUESTS = {
	{ title = "Threat from Below", level = 7, objectives = { "Ready for turn-in" }, complete = true, questID = 201, superTracked = true },
	{ title = "Break a Few Eggs", level = 8, objectives = { "Taillasher Egg 0/3" }, questID = 202 },
	{ title = "Encroachment", level = 9, objectives = { "Bloodtalon Scythemaw 0/16" }, questID = 203 },
	{ title = "The Admiral's Orders", level = 8, objectives = { "Speak to Admiral Proudmoore 0/1" }, questID = 204 },
	{ title = "Dark Storms", level = 9, objectives = { "Burning Blade Medallion 0/1" }, questID = 205 },
	{ title = "Thazz'ril's Pick", level = 7, objectives = { "Thazz'ril's Pick 0/1" }, questID = 206 },
	{ title = "Carry Your Weight", level = 9, objectives = { "Canvas Scraps 2/8", "Kul Tiras Sailor slain 3/10" }, questID = 207 },
}
Lumen.PARTY = {
	questing = { { "Leduc", "PALADIN", 92, "HEALER" }, { "Trolly", "PRIEST", 100, "DAMAGER" } },
	combat = {
		{ "Leduc", "PALADIN", 64, "HEALER" }, { "Trolly", "PRIEST", 100, "DAMAGER" },
		{ "Khont", "ROGUE", 38, "DAMAGER" }, { "Mira", "MAGE", 88, "DAMAGER" },
	},
}
Lumen.DAMAGE = {
	questing = { { nil, "WARRIOR", 18000 }, { "Leduc", "PALADIN", 442 }, { "Trolly", "PRIEST", 201 } },
	combat = {
		{ nil, "WARRIOR", 14600 }, { "Khont", "ROGUE", 9800 }, { "Mira", "MAGE", 8700 },
		{ "Trolly", "PRIEST", 2100 }, { "Leduc", "PALADIN", 1300 },
	},
}
-- The player's spells in the last fight, which the questing board's meter hover lists (its top three): a warrior's
-- 18,000 damage, as Lumen.DAMAGE.questing gives the player.
Lumen.SPELLS = {
	{ 12294, "Mortal Strike", 132355, 7900 },
	{ 1464, "Slam", 132340, 5200 },
	{ 1680, "Whirlwind", 132369, 3100 },
	{ 772, "Rend", 132155, 1800 },
}
Lumen.BOSS = {
	name = "Bloodtalon Matriarch", level = 38, classification = "elite", health = 3720, healthMax = 6000,
	power = 0, powerMax = 0, powerType = 0, powerToken = "MANA", reaction = 2, canAttack = true, threatOn = 3,
	cast = { name = "Terrifying Screech", texture = 136184, start = 9000, finish = 12500, spellID = 4321 },
	-- The boss's plate stands left of the boss column, which moved 75 units in beside the quest card (KSTY-33).
	plateX = 900,
}

-- Preset(layout) -> the layout's module settings as saved sections ({ [module] = { nested } }), its story slot and the
-- quest card's column beside it
-- in screen units ({ left, top, width, height }, y down from the top), from the addon's own Setup.Layouts. The scenes
-- render at the Interface size KstyleUI ships, where the root is Layouts.HEIGHT units tall on the screen's 1080.
function Lumen.Preset(layout)
	local env, K = CoreEnv.New()
	CoreEnv.Boot(env)
	local Layouts = K.Setup.Layouts
	local settings = Hud.PresetSettings(layout)
	local rootHeight = Layouts.HEIGHT
	local width = K.Scale.CanvasWidth(Common.SCREEN.width, Common.SCREEN.height)
	if Hud.Style() then K.Options.Write("HudStyle", "style", Hud.Style():lower()) end
	K.Store.Module("Minimap").enabled = true
	K.Store.Module("Minimap").frame = os.getenv("RENDER_MINIMAP_FRAME")
	local story = Layouts.Story(layout, rootHeight, true, rootHeight * width / Common.SCREEN.height)
	local slot = Layouts.Slot(layout, rootHeight)
	if Layouts.MinimapCrest() then
		slot.y, slot.height = story.quests.y, story.slot
	end
	local column = story.quests
	local k = HEIGHT / rootHeight
	local origin = (Common.SCREEN.width - width) / 2 / Common.SCREEN.height * HEIGHT
	local function Screen(spec)
		local l, _, r, t = Layouts.Rect(spec, spec, rootHeight * width / Common.SCREEN.height, rootHeight)
		return { left = origin + l * k, top = (rootHeight - t) * k, width = (r - l) * k, height = spec.height * k }
	end
	return settings, Screen(slot), slot, Layouts.Sizes(layout), Screen(column)
end

-- Rail(built, R) -> the glass of every rail card, top to bottom: { name, left, top, width, height } in screen units,
-- from the frames each module drew (the party card and chat on the left rail; RestedXP's steps, head and footer and the
-- quests in the right rail's story slot), so a test can hold each rail to one edge and one width.
function Lumen.Rail(built, R)
	local out = {}
	local function add(name, env, frame)
		if env and frame and frame:IsShown() then
			local x, y, w, h = Scene.Rect(env, frame)
			if x then
				out[#out + 1] = { name = name, left = x, top = y, width = w, height = h }
			end
		end
	end
	local group, chat, tracker = built.groupframes, built.chat, built.tracker
	local cards = group and group.ns.Headers and group.ns.Headers.cards
	if group then
		local party = cards and cards.party and cards.party.frame
		add("party", Hud.envs[group.scene], party and party:IsShown() and party or group.ns.Headers.holders.party)
	end
	local f = R.rxp.RXPFrame
	local parts = R.K.Skin.Parts(f)
	add("guide", R.env, parts and parts.backdrop)
	local env = Hud.envs[tracker.scene]
	if tracker.ns.Quests.Active() then
		add("quests", env, tracker.ns.Quests.Parts().glass)
	else
		parts = env.KstyleUI.Skin.Parts(tracker.extra)
		add("quests", env, parts and parts.backdrop)
	end
	add("chat", Hud.envs[chat.scene], chat.ns.Panel.Glass())
	table.sort(out, function(a, b)
		return a.top < b.top
	end)
	return out
end

-- Elements(built) -> every Layout element a running module placed, by key: { module, left, bottom, width, height } in
-- root units from the root's bottom left, as Layout.Rect gives them, for scenes/_reference.lua's measurements.
function Lumen.Elements(built)
	local out = {}
	local names = {}
	for name in pairs(built) do names[#names + 1] = name end
	table.sort(names)
	for _, name in ipairs(names) do
		local b = built[name]
		local env = b.scene and Hud.envs[b.scene]
		local K = env and env.KstyleUI
		local bars = env and env._viewers and env._viewers.BuffBarCooldownViewer
		if bars and bars._items[1] and bars._items[1]:IsShown() then
			local x, y, w, h = Scene.Rect(env, bars)
			local k = K.Scale.Root():GetHeight() / 1080
			out["native.cooldowns.bars"] = { module = name, left = x * k, bottom = (1080 - y - h) * k, width = w * k, height = h * k }
		end
		if K and K.Layout and K.Layout.Elements then
			for _, e in ipairs(K.Layout.Elements()) do
				if e.live and not out[e.key] then
					local left, bottom, width, height = K.Layout.Rect(e.key)
					if e.key == "meters.threat" then
						local x, y, w, h = Scene.Rect(env, K.Layout.Element(e.key).frame)
						local k = K.Scale.Root():GetHeight() / 1080
						left, bottom, width, height = x * k, (1080 - y - h) * k, w * k, h * k
					end
					if left then
						out[e.key] = { module = name, left = left, bottom = bottom, width = width, height = height }
					end
				end
			end
		end
	end
	return out
end

function Lumen.Build(state, opts)
	opts = opts or {}
	local layout = opts.layout or "DPS"
	local settings, slot, _, sizes, column = Lumen.Preset(layout)
	local _, spec = Hud.Class(opts)
	local damage = {}
	for i, row in ipairs(Lumen.DAMAGE[state]) do
		damage[i] = { row[1] or spec.name, row[2], row[3] }
	end
	local base = {
		class = opts.class,
		layout = layout,
		settings = opts.settings or not opts.applyPreset and settings or nil,
		applyPreset = opts.applyPreset,
		combat = state == "combat",
		party = Lumen.PARTY[state],
		damage = damage,
		quests = Lumen.QUESTS,
	}
	if state == "combat" then
		base.boss = Lumen.BOSS
		base.target = Lumen.BOSS
	else
		base.target = false
		base.meterHover = Lumen.SPELLS
		base.playerCast = false
	end
	base.menus = true
	-- opts.state overlays the board's state field by field (scenes/_reference.lua: the owner's picture).
	for k, v in pairs(opts.state or {}) do
		base[k] = v
	end
	base.sizes = {}
	if not opts.applyPreset then
		for key, size in pairs(sizes) do
			base.sizes[key] = { size.width, size.height }
		end
	end
	local scenes, log = {}, {}
	base.trackerAnchor = Hud.StoryTracker(layout, true)
	-- RestedXP is loaded, so the guide's card holds the top left corner and the quests stand in their own column beside
	-- the story slot (KSTY-33): the two cards render in separate environments and need nothing from each other.
	base.withGuide = true
	local names = { "chat", "minimap", "auras", "databars", "tracker", "groupframes", "meters", "unitframes", "actionbars", "cooldowns" }
	if state == "combat" then
		table.insert(names, 1, "nameplates")
	else
		names[#names + 1] = "lootfeed"
	end
	names = opts.modules or names
	for _, name in ipairs(names) do
		if name == "databars" then
			local D = dofile("Tools/regression/databars_env.lua")
			local _, kit = D.New({ enable = false })
			base.dataBar = D.CoreEnv.DeepCopy(kit.Store.Defaults("DataBars"))
			base.dataBar.enabled = true
			-- The copy saves every default, so a Frames profile keeps the look Frames writes over them.
			for key, value in pairs(Hud.Style() == "Frames" and kit.HudStyle.FRAMES_LOOK.DataBars or {}) do
				local section, field = key:match("^(%w+)%.(%w+)$")
				base.dataBar[section][field] = value
			end
		end
	end
	-- The data bars' environment draws the bare dock's clock and publishes how far it hangs past the dock (DockHang);
	-- every module built after it takes the hang (base.dockHang, hud.lua's build), and one that stands on it and was
	-- built before it is drawn again, so the tray and bars stand where the game's one Layout puts them. The cooldowns'
	-- environment publishes whether its tray stands (TrayFramed) the same way, and the data bars, whose bare clock
	-- wears the tray's plate under it, are drawn again with it (base.trayFramed).
	local HUNG, TRAYED = { "actionbars", "cooldowns" }, { "databars" }
	local built, at = {}, {}
	local function Again(list)
		for _, before in ipairs(list) do
			if built[before] then
				local again, bns, bextra = Hud.Module(before, base)
				scenes[at[before]] = again
				built[before] = { scene = again, ns = bns, extra = bextra }
			end
		end
	end
	for _, name in ipairs(names) do
		local scene, ns, extra = Hud.Module(name, base)
		scenes[#scenes + 1] = scene
		built[name] = { scene = scene, ns = ns, extra = extra }
		at[name] = #scenes
		local env = Hud.envs[scene]
		local Layouts = env and env.KstyleUI and env.KstyleUI.Setup.Layouts
		local hang = name == "databars" and Layouts and Layouts.DockHang() or 0
		if hang > 0 then
			base.dockHang = hang
			Again(HUNG)
		end
		if name == "cooldowns" and Layouts and Layouts.TrayFramed() then
			base.trayFramed = true
			Again(TRAYED)
		end
	end
	-- The minimap's corners and the data bars keep clear of the Layout elements beside them, which the game finds in
	-- its one Layout registry; each module builds in its own environment here, so a module is drawn again with every
	-- module's elements in reach when they change its pieces.
	Hud.layoutElements = {}
	for _, name in ipairs(names) do
		local env = Hud.envs[built[name].scene]
		local Layout = env and env.KstyleUI and env.KstyleUI.Layout
		if Layout then
			for _, element in ipairs(env.KstyleUI.Setup.Layouts.ELEMENTS) do
				local el = Layout.Element(element.key)
				if el and el.frame and not Hud.layoutElements[element.key] then
					Hud.layoutElements[element.key] = { el = el, live = Layout.Live(element.key) }
				end
			end
		end
	end
	for _, name in ipairs(names) do
		local env = Hud.envs[built[name].scene]
		local handles = env and env._ornamentHandles or {}
		local function placed()
			local out = {}
			for _, handle in ipairs(handles) do
				if handle.neighbours then
					handle:Restyle()
					for i = 1, handle.used do
						local t = handle.textures[i]
						out[#out + 1] = table.concat({ tostring(t:GetTexture()), tostring(t:GetLeft()), tostring(t:GetTop()), tostring(t:GetWidth()) }, " ")
					end
				end
			end
			return table.concat(out, "\n")
		end
		local before = placed()
		if before ~= "" then
			Hud.ShareLayout(env)
			if placed() ~= before then
				local scene, ns, extra = Hud.Module(name, base)
				scenes[at[name]] = scene
				built[name] = { scene = scene, ns = ns, extra = extra }
				log[#log + 1] = "ornaments: " .. name .. " is drawn again with every module's Layout elements in reach, as the game's one Layout registry holds them"
			end
		end
	end
	Hud.layoutElements = nil
	-- opts.seat(built, plates, rect) -> the fixture plates seated clear of a card the HUD drew over them, or nil to keep
	-- them; rect(name, object) is Scene.Rect in that module's environment. The plates are then drawn again.
	if opts.seat and built.nameplates and base.plates then
		local seated = opts.seat(built, base.plates, function(name, object)
			return Scene.Rect(Hud.envs[built[name].scene], object)
		end)
		if seated then
			base.plates = seated
			local scene, ns, extra = Hud.Module("nameplates", base)
			scenes[at.nameplates] = scene
			built.nameplates = { scene = scene, ns = ns, extra = extra }
			log[#log + 1] = "nameplates: drawn again with the fixture plates seated clear of the cards the HUD draws over them"
		end
	end
	local function QuestCard()
		local tracked = built.tracker and built.tracker.ns and built.tracker.ns.QuestCard
		local card = tracked and tracked.Frame()
		if card and card:IsShown() then
			local K = Hud.envs[built.tracker.scene].KstyleUI
			local root, f = K.Scale.Root(), K.Widgets.ScaleFactor(card)
			base.questCard = { card:GetLeft() * f - root:GetLeft(), card:GetBottom() * f - root:GetBottom(), card:GetWidth() * f, card:GetHeight() * f }
		end
	end
	QuestCard()
	local guide, R = Hud.Module("restedxp", base)
	table.insert(scenes, 1, guide)
	if state == "combat" then
		scenes[#scenes + 1] = (Encounter.Build(Hud, { layout = layout, guide = true, saved = Hud.Saved(base, "Skins") }))
	end
	-- opts.inspect(built, envOf) sees every module's build before the merge; envOf(name) is that module's environment.
	if opts.inspect then
		opts.inspect(built, function(name)
			return built[name] and Hud.envs[built[name].scene]
		end)
	end
	local merged = Hud.Merge(scenes, Hud.Style() ~= "Frames")
	if built.chat and built.tracker then
		merged.rail = Lumen.Rail(built, R)
	end
	if opts.elements then
		merged.elements = Lumen.Elements(built)
		-- The reputation and honour bars sit the dock's band under their declared place, and the band grows with the docked
		-- caption at the Interface size this scene drew (Setup.Layouts.DockBand); a reader of the declared places needs it.
		local bars = built.databars and Hud.envs[built.databars.scene]
		merged.dockReach = bars and bars.KstyleUI and bars.KstyleUI.Setup.Layouts.DockReach() or 0
		-- Birg's line, tray and bars stand higher by however far the bare dock's clock hangs past the margin (DockHang).
		merged.dockHang = base.dockHang
	end
	merged.slot = slot
	merged.column = column
	merged.state = state
	merged.layout = layout
	merged.log[#merged.log + 1] = "lumen: the " .. layout .. " layout " .. (state == "combat" and "in combat, the combat calm on" or "out of combat")
		.. "; the story slot (" .. math.floor(slot.left) .. ", " .. math.floor(slot.top) .. ", " .. math.floor(slot.width) .. " by "
		.. math.floor(slot.height) .. ") stays free, the quests stand in their own column beside it and the guide's card in the top left corner"
	for _, line in ipairs(log) do
		merged.log[#merged.log + 1] = line
	end
	return merged
end

return Lumen
