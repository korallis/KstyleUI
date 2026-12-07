-- gallery_auras.lua: every tile KstyleUI_Auras draws, each cropped as one frame of the gallery: the buff rows with
-- a weapon enchantment and eight buffs over two rows of eight (timers in the body face, two stack badges, one long
-- duration), the debuff rows with their five dispel-type plates, a close crop of three buff tiles, and the Auras
-- page's live preview. The fake AuraContainer engine lays out no buttons and binds no icon, timer or dispel colour,
-- so this scene fills the buttons and places them as the engine's flow layout would, the way scenes/hud.lua does.
local Common = dofile("Tools/render/scenes/_common.lua")
local Gallery = dofile("Tools/render/scenes/_gallery.lua")
local Hud = dofile("Tools/render/scenes/hud.lua")
local I = Hud.ICONS

local BUFFS_X, BUFFS_Y = 60, 80
local DEBUFFS_Y = BUFFS_Y + 88 + 16
local PREVIEW_X, PREVIEW_Y, PREVIEW_W, PREVIEW_H = 400, 80, 300, 300
local TILE_PAD = 4

-- Each sample: icon, timer text, stack count (debuffs: dispel type, then count), and the seconds it stands for.
-- The enchantment first (the module places enchantments before the aura groups), then the buffs by time left, the
-- order the default buff sort gives when every buff is the player's own.
local ENCHANT = { "sweepingStrikes", "28m", nil, 1680 }
local BUFFS = {
	{ "victoryRush", "2s", nil, 2.4 },
	{ "enrage", "9s", "5", 9 },
	{ "bloodrage", "12s", nil, 12 },
	{ "berserkerRage", "17s", "3", 17 },
	{ "battleShout", "24s", nil, 24 },
	{ "bloodFury", "3m", nil, 180 },
	{ "shieldBlock", "8m", nil, 480 },
	{ "retaliation", "1h", nil, 3600 },
}
-- Debuffs with the engine's dispel-type colours (poison, curse, magic, none and disease), in a sample order by time
-- left: the live rows sort debuffs by priority by default (boss, important, then yours; KstyleUI_Auras/README.md).
local DEBUFFS = {
	{ "sunderArmor", "4s", "POISON", nil, 4 },
	{ "hamstring", "9s", "CURSE", nil, 9 },
	{ "rend", "18s", "MAGIC", "2", 18 },
	{ "thunderClap", "26s", "NONE", nil, 26 },
	{ "demoralizingShout", "1m", "DISEASE", nil, 60 },
}

-- RENDER_AURAS_PARITY=1 switches on the EllesmereUI parity options a player sees: the dispel-type icon in the stack
-- count's corner (so the count sits beside it), the refresh mark, a custom timer colour, and timers without the seconds
-- suffix and in minutes and seconds under ten minutes, written by the timer formatter the module hands the engine (the
-- seconds each tile above stands for).
local PARITY = os.getenv("RENDER_AURAS_PARITY") == "1"
-- RENDER_AURAS_PARITY=2 switches on round two's options: the extra buff and debuff rows (filled with two important buffs
-- and one crowd control debuff) under the debuff rows, the glow on the debuff rows, the timer in the tile's top right
-- corner with the stack count stepped under it, and the type icon on the debuffs' bottom edge (in the extra debuff row's
-- top right corner, with the timer in the lane under it).
local ROUND2 = os.getenv("RENDER_AURAS_PARITY") == "2"
local REFRESHABLE = { buffs = 2, debuffs = 1 }

local function at(frame, x, y, w, h)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", frame:GetParent(), "TOPLEFT", x, -y)
	if w then
		frame:SetSize(w, h)
	end
end

local function move(K, key, x, y)
	local ok, why = K.Layout.Update(key, { anchor = "TOPLEFT", x = x, y = -y })
	assert(ok, key .. ": " .. tostring(why))
end

-- fill(env, button, icon, timer, count) binds what the engine would: the icon's texture, as a secret the way
-- Forever's engine writes it (so the watched tile keeps the game's art), the timer text, and the stack count with
-- its badge shown, as the engine shows the application bar from two applications.
local function fill(env, button, icon, timer, count, seconds, refresh)
	local aura = button._aura
	if aura.icon then
		aura.icon:SetTexture(env.Secret(I[icon]))
	end
	if aura.timer then
		local formatter = aura.timerOptions and aura.timerOptions.textFormatter
		aura.timer:SetText(PARITY and formatter and formatter:FormatNumber(seconds) or timer)
		-- The engine's expiring curve (Duration.ExpiringColor) turns a timer under the warning red.
		if seconds < env.KstyleUI.Options.Read("Auras", "timer.expiring") then
			aura.timer:SetTextColor(env.KstyleUI.Tokens.Color("timerExpiring"))
		end
	end
	if refresh and aura.pandemic and aura.pandemic[1] then
		aura.pandemic[1]:Show()
	end
	if aura.count then
		aura.count:SetText(count or "")
	end
	if aura.bar then
		aura.bar:SetShown(count ~= nil)
	end
end

-- dispel(env, Widgets, button, kind) paints the debuff's nine-piece plate in the dispel type's colour, as the
-- engine's PreserveAsset style does with the pieces the module handed it.
local function dispel(env, Widgets, button, kind)
	local color = env["DEBUFF_TYPE_" .. kind .. "_COLOR"]
	local pieces = {}
	for _, entry in ipairs(button._aura.dispel) do
		if entry.options.style == env.Enum.CustomAuraButtonDispelTypeTextureStyle.Icon then
			local atlas = env.AuraUtil.GetAuraDispelTypeIcon(kind:sub(1, 1) .. kind:sub(2):lower())
			if atlas and kind ~= "NONE" then entry.texture:SetAtlas(atlas) end
			entry.texture:SetShown(atlas ~= nil and kind ~= "NONE")
		else
			pieces[#pieces + 1] = entry.texture
		end
	end
	Widgets.ColorSlice(pieces, color:GetRGB())
	Widgets.ShowSlice(pieces, true)
end

return Common.Run(function()
	local A = dofile("Tools/regression/auras_env.lua")
	local env, K, ns = A.New(Common.ScreenOpts({ saved = Gallery.Saved({ "Auras" }), setup = Gallery.Setup }))
	if not K.Modules.IsRunning("Auras") then
		K.Modules.Enable("Auras")
	end
	env.RunTimers()
	if PARITY then
		for key, value in Common.Sorted({
			["debuffs.typeIcon"] = "TOPRIGHT", ["debuffs.refresh"] = true, ["buffs.refresh"] = true, ["timer.seconds"] = false,
			["timer.precise"] = 10, ["timer.color"] = { r = 0.62, g = 0.82, b = 1 }, ["timer.customColor"] = true,
		}) do
			K.Options.Write("Auras", key, value)
		end
		env.RunTimers()
	end
	if ROUND2 then
		for key, value in Common.Sorted({
			["extraBuffs.enabled"] = true, ["extraDebuffs.enabled"] = true, ["debuffs.glow"] = true, ["extraDebuffs.glow"] = true,
			["timer.position"] = "TOPRIGHT", ["debuffs.typeIcon"] = "BOTTOM", ["extraDebuffs.typeIcon"] = "TOPRIGHT",
		}) do
			K.Options.Write("Auras", key, value)
		end
		env.RunTimers()
	end
	local Widgets = K.Widgets
	local frames = Gallery.Frames()
	for _, container in ipairs(env._containers) do
		for _, button in ipairs(A.Buttons(container)) do
			button:Hide()
		end
	end

	-- The buff rows: the main-hand enchantment, then eight buffs, over two rows of eight growing left.
	move(K, "auras.buffs", BUFFS_X, BUFFS_Y)
	move(K, "auras.debuffs", BUFFS_X, DEBUFFS_Y)
	local buffs, buffGroup = A.Container(env, "HELPFUL")
	assert(buffs, "the buff container")
	local tiles = {}
	local enchant = buffs._enchants[env.AuraContainerItemEnchantmentSlot.MainHand]
	if enchant then
		fill(env, enchant.frame, ENCHANT[1], ENCHANT[2], nil, ENCHANT[4])
		tiles[#tiles + 1] = enchant.frame
	end
	for i, buff in ipairs(BUFFS) do
		local button = buffGroup.frames[i]
		fill(env, button, buff[1], buff[2], buff[3], buff[4], i + 1 == REFRESHABLE.buffs)
		tiles[#tiles + 1] = button
	end
	Hud.PlaceAuras(buffs, buffGroup, tiles, 8)
	A.Counters(ns, { #BUFFS, 0, #DEBUFFS })
	frames:Add(env, K.Layout.Element("auras.buffs").frame, {
		name = "auras_buffs", title = "Buff rows", grade = "button", reference = "bufficons",
		caption = "The buff rows (Panel.lua): no card, cap or gem; a weapon enchantment tile first, then eight buffs by time left over two rows of eight growing left from the element's right edge, each a 30-unit icon in a thin rim with its timer under it in the body face and a stack count on a corner badge on two.",
		match = "Body-free tiles: the icon under the socket mask one border inside a half-strength edgeInner rim, as the mockup's quiet buff icons; no shadow, no bezel.",
	})

	-- The debuff rows: five debuffs, each plate in its dispel type's colour, on their own element under the buffs.
	local debuffs, debuffGroup = A.Container(env, "HARMFUL")
	assert(debuffs, "the debuff container")
	local harmful = {}
	for i, debuff in ipairs(DEBUFFS) do
		local button = debuffGroup.frames[i]
		fill(env, button, debuff[1], debuff[2], debuff[4], debuff[5], i == REFRESHABLE.debuffs)
		dispel(env, Widgets, button, debuff[3])
		harmful[#harmful + 1] = button
	end
	Hud.PlaceAuras(debuffs, debuffGroup, harmful, 8)
	frames:Add(env, K.Layout.Element("auras.debuffs").frame, {
		name = "auras_debuffs", title = "Debuff rows", grade = "button", reference = "bufficons",
		caption = "The debuff rows, their own element 16 under the buffs: five debuffs on the same bare tiles, the hostile rim under a nine-piece plate the engine colours poison, curse, magic, none (red) and disease, a sample ordered by time left (the live rows sort debuffs by priority by default), timers under the icons and a stack badge on the third.",
		match = "Tiles as the buff rows; the rims are the dispel colours, not the mockup's neutral grey, since the mockup shows no debuffs.",
	})

	if ROUND2 then
		local top = DEBUFFS_Y + 88 + 16
		move(K, "auras.extraBuffs", BUFFS_X, top)
		move(K, "auras.extraDebuffs", BUFFS_X, top + 66)
		for _, row in ipairs({ { "HELPFUL|IMPORTANT", "extraBuffs", { 4, 7 }, BUFFS }, { "HARMFUL|CROWD_CONTROL", "extraDebuffs", { 2 }, DEBUFFS } }) do
			local container, group = A.Container(env, row[1])
			local list = {}
			for i, n in ipairs(row[3]) do
				local spec, button, buff = row[4][n], group.frames[i], row[4] == BUFFS
				fill(env, button, spec[1], spec[2], spec[buff and 3 or 4], spec[buff and 4 or 5])
				if row[4] == DEBUFFS then dispel(env, Widgets, button, spec[3]) end
				list[#list + 1] = button
			end
			Hud.PlaceAuras(container, group, list, 8)
			frames:Add(env, K.Layout.Element("auras." .. row[2]).frame, {
				name = "auras_" .. row[2]:lower(), title = row[2] == "extraBuffs" and "Extra buff row" or "Extra debuff row", grade = "button", reference = "bufficons",
				caption = "Parity round 2: an extra row with its own filter (Blizzard's important buffs, or crowd control) and 36-unit tiles; the debuff one glows.",
				match = "The same tiles as the main rows, larger.",
			})
		end
	end

	-- The Auras page's live preview: sample buffs and debuffs on the module's own tiles.
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	at(parent, PREVIEW_X, PREVIEW_Y, PREVIEW_W, PREVIEW_H)
	local preview = K.Options.Preview("Auras")(parent)
	preview:Refresh()
	frames:Add(env, parent, {
		name = "auras_preview", title = "Auras preview", grade = "button", reference = "bufficons",
		caption = "The Auras page's live preview: seven sample buffs (the last permanent, so it has no timer) and three sample debuffs on the module's own plain tiles with the settings' sizes, timers and badges, the buffs' rim neutral and the debuffs' hostile under dispel plates.",
		match = "The same tiles the rows draw, so the preview shows what a setting does.",
	})

	A.W.Settle(env)
	-- A close crop of the first three buff tiles.
	local closeup = Gallery.Union(env, { tiles[1], tiles[2], tiles[3] })
	assert(closeup, "the first three buff tiles resolve")
	frames:Add(env, tiles[1], {
		name = "auras_tile", title = "Buff tiles, close", grade = "button", reference = "bufficons", pad = TILE_PAD, rect = closeup,
		caption = "Three buff tiles close up: the icon one border inside the half-strength edgeInner rim, the socket chamfer, the timer under each in the body face with a soft shadow, and one stack count on its dark corner badge.",
		match = "A neutral rim as the mockup's buff icons (rim lum 50 to 80), one border wide; no body, no inner band.",
	})

	local scene = Gallery.Build(env)
	scene.log[#scene.log + 1] = "the aura buttons are laid out and filled by the scene as the AuraContainer engine would; the game binds each icon (as a secret, so the tiles show Blizzard's art), timer, badge and dispel colour itself"
	return frames:Finish(scene, env, K, "gallery auras")
end)
