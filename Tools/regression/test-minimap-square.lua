-- test-minimap-square.lua: Minimap frame's "Square, no frame" choice (Birg step 18). Under Medallions it draws the bare square map: no forged
-- card, brackets, vignette, frame slices, N plate, ring or plaques, the square mask and GetMinimapShape "SQUARE", held 17 units from the
-- screen's edge when its captions are off and kept on the screen with each caption on; Blizzard's config pass keeps it bare; every texture
-- draws on first show (AGENTS.md, Draw on first show), also when picked while its Shown rule hides it; a shape change asks LibDBIcon to
-- place its buttons again, once after combat when it changes in combat; the text floor's zone shows whole on the screen. The three older
-- choices draw exactly as a run that never saw the new value, and under Frames every choice is the Frames face.
local M = dofile("Tools/regression/minimap_env.lua")
local G = dofile("Tools/regression/geometry.lua")
local Scene = dofile("Tools/render/scene.lua")
local Guard = dofile("Tools/render/guard.lua")
local W = M.W

local OLD = { "medallion", "ring", "classic" }
local CAPTIONS_OFF = { zone = { shown = false }, clock = { shown = false }, coords = { shown = false } }

local function Undrawn(frame, into)
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" and not region:IsRectValid() then into[#into + 1] = region end
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() then Undrawn(child, into) end
	end
	return into
end

-- Drawn(frame) -> how many textures under the frame are shown.
local function Drawn(frame)
	local n = 0
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:IsVisible() and region:GetObjectType() == "Texture" then n = n + 1 end
	end
	for _, child in ipairs({ frame:GetChildren() }) do n = n + Drawn(child) end
	return n
end

-- known: a set of textures to pass over. Only Shared() fills it: hover-group textures the crest medallion leaves undrawn too.
-- Every other shown texture must draw.
local function AssertDrawn(env, frame, what, known)
	M.Settle(env)
	local undrawn = {}
	for _, region in ipairs(Undrawn(frame, {})) do
		if not (known and known[region]) then undrawn[#undrawn + 1] = region end
	end
	local first = undrawn[1]
	assert(#undrawn == 0, what .. ": " .. #undrawn .. " shown minimap textures have an invalid rect and are not drawn, the first "
		.. tostring(first and (first:GetTexture() or first:GetAtlas() or "a colour fill")) .. "; lay them out again when they show")
end

local function NoErrors(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": " .. tostring(env._errors[1]))
end

local function Copy(t)
	local out = {}
	for k, v in pairs(t) do out[k] = type(v) == "table" and Copy(v) or v end
	return out
end

-- Settings(frame, extra) -> a saved Minimap section with the frame and any extra keys.
local function Settings(frame, extra)
	local out = { frame = frame }
	for k, v in pairs(extra or {}) do out[k] = type(v) == "table" and Copy(v) or v end
	return out
end

local function New(opts)
	local env, K, ns = M.New({
		enabled = true, width = opts.width, height = opts.height, size = "auto", position = { 0.616, 0.579 },
		settings = opts.settings, zone = opts.zone,
		setup = function(e)
			if opts.style then e.KstyleUIDB.profiles.Default.HudStyle = { style = opts.style } end
			if opts.place then e.KstyleUIDB.layouts.Default = { ["medallions:minimap.main"] = opts.place, ["minimap.main"] = opts.place } end
			if opts.setup then opts.setup(e) end
		end,
	})
	M.Settle(env)
	return env, K, ns
end

-- Picture(env) -> every drawn item of the scene, one line each, so two runs compare piece by piece and pixel by pixel.
local function Picture(env)
	local lines = {}
	for _, item in ipairs(Scene.Build(env, {}).items) do
		local fields = {}
		for key, value in pairs(item) do
			local kind = type(value)
			if kind == "string" or kind == "number" or kind == "boolean" then
				fields[#fields + 1] = key .. "=" .. tostring(value)
			elseif kind == "table" and key ~= "object" then
				local parts = {}
				for i = 1, #value do parts[i] = tostring(value[i]) end
				fields[#fields + 1] = key .. "=" .. table.concat(parts, ",")
			end
		end
		table.sort(fields)
		lines[#lines + 1] = table.concat(fields, " ")
	end
	return table.concat(lines, "\n")
end

-- Signature(env, K, ns) -> the face's answers and the whole drawn picture.
local function Signature(env, K, ns)
	local Face = ns.Face
	local mask = W.LastCall(env.Minimap, "SetMaskTexture")
	return table.concat({
		"round=" .. tostring(Face.Round()), "bare=" .. tostring(Face.Bare()), "frame=" .. tostring(Face.Frame()),
		"mask=" .. tostring(Face.MaskPath()), "minimap mask=" .. tostring(mask and mask[1]), "shape=" .. tostring(env.GetMinimapShape and env.GetMinimapShape()),
		"rect=" .. table.concat({ K.Layout.Rect("minimap.main") }, ","), Picture(env),
	}, "\n")
end

local function Lines(text)
	local out = {}
	for line in (text .. "\n"):gmatch("(.-)\n") do out[#out + 1] = line end
	return out
end

local function FirstDifference(a, b)
	local left, right = Lines(a), Lines(b)
	for i = 1, math.max(#left, #right) do
		if left[i] ~= right[i] then return "line " .. i .. ": " .. tostring(left[i]) .. " / " .. tostring(right[i]) end
	end
	return "nowhere"
end

-- 1. The new value is a choice of the frame row, survives a write and a reload, and is the default nowhere.
do
	local env, K, ns = New({})
	assert(K.Options.Default("Minimap", "frame") == "medallion", "Crest medallion stays the default")
	local found = false
	for _, row in ipairs(ns.Settings.Schema()) do
		if row.key == "frame" then
			for _, option in ipairs(row.options) do found = found or option.value == "square" end
		end
	end
	assert(found, "Minimap frame offers Square, no frame")
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	assert(ns.Settings.Get("frame") == "square" and ns.Face.Bare(), "a written square frame reads back and draws the bare face")
	NoErrors(env, K, "write")
	local again, K2, ns2 = New({ settings = Settings("square") })
	assert(ns2.Settings.Get("frame") == "square" and ns2.Face.Bare() and not ns2.Face.Round(), "a saved square frame survives a reload")
	NoErrors(again, K2, "reload")
end

-- 2. The three older choices draw exactly as before, under Medallions and Frames, after passing through the square; under Frames the
-- square is the Frames face.
for _, style in ipairs({ "medallions", "frames" }) do
	local frames = {}
	for _, frame in ipairs(OLD) do
		local env, K, ns = New({ style = style, settings = Settings(frame) })
		frames[frame] = Signature(env, K, ns)
		NoErrors(env, K, style .. " " .. frame .. " baseline")
	end
	local env, K, ns = New({ style = style, settings = Settings("medallion") })
	for _, frame in ipairs({ "ring", "square", "classic", "square", "medallion", "square", "ring", "classic", "medallion" }) do
		K.Options.Write("Minimap", "frame", frame)
		M.Settle(env)
		if frames[frame] then
			local now = Signature(env, K, ns)
			assert(now == frames[frame], style .. " " .. frame .. " after the square differs from a run without it at " .. FirstDifference(frames[frame], now))
		end
		if style == "frames" then
			assert(not ns.Face.Bare() and not ns.Face.Round() and ns.Face.Frame() == "classic", "Frames draws its own face for " .. frame)
		end
	end
	if style == "frames" then
		K.Options.Write("Minimap", "frame", "square")
		M.Settle(env)
		local square = Signature(env, K, ns)
		assert(square == frames.medallion, "under Frames the square choice draws the Frames face at " .. FirstDifference(frames.medallion, square))
		assert(ns.Map.face.fill:IsShown() and ns.Map.face.plate:IsShown() and ns.Map.face.brackets[1].across:IsShown(), "Frames keeps its card, brackets and N")
	end
	NoErrors(env, K, style .. " cycle")
end

-- 3. The bare square: what it draws and what it does not.
local function AssertBare(env, K, ns, what)
	local face, Face = ns.Map.face, ns.Face
	assert(Face.Bare() and not Face.Round(), what .. ": the square frame is bare and not round")
	assert(not face.fill:IsVisible() and not face.plate:IsVisible() and not face.north:IsVisible(), what .. ": no card fill, N plate or N")
	for _, edge in pairs(face.vignette) do assert(not edge:IsVisible(), what .. ": no vignette") end
	for _, line in pairs(face.shade) do assert(line:IsVisible(), what .. ": the map keeps its one-pixel dark edge") end
	for _, bracket in ipairs(face.brackets) do assert(not bracket.across:IsVisible() and not bracket.down:IsVisible(), what .. ": no gilt brackets") end
	for name, slice in pairs(face.frames) do
		for i = 1, #slice do assert(not slice[i]:IsVisible(), what .. ": no forged frame slice " .. name) end
	end
	for _, piece in ipairs({ "ring", "enamel", "runes", "northBand" }) do
		assert(not (face[piece] and face[piece]:IsVisible()), what .. ": no " .. piece)
	end
	for _, plaque in ipairs(face.plaques or {}) do assert(Drawn(plaque) == 0, what .. ": no plaque") end
	local square = K.Tokens.Texture("minimapMask")
	assert(Face.MaskPath() == square and W.LastCall(env.Minimap, "SetMaskTexture")[1] == square, what .. ": the square mask, on the face and on Minimap")
	assert(env.GetMinimapShape() == "SQUARE", what .. ": button libraries read a square map")
end

do
	local env, K, ns = New({ settings = Settings("square", CAPTIONS_OFF) })
	AssertBare(env, K, ns, "login")
	-- Blizzard's config pass puts its round mask back and shows the N for a still map; the face stays bare.
	for _, rotate in ipairs({ true, false, true, false }) do
		env._cvars.rotateMinimap = rotate
		env.MinimapCluster:UpdateMinimapConfig()
		AssertBare(env, K, ns, "Blizzard config, rotate " .. tostring(rotate))
	end
	K.Options.Write("Minimap", "frame", "medallion")
	M.Settle(env)
	assert(ns.Face.Round() and ns.Map.face.ring:IsShown() and env.GetMinimapShape() == "ROUND", "back to the crest medallion draws the ring")
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	AssertBare(env, K, ns, "medallion then square")
	NoErrors(env, K, "bare")
end

-- 4. On the screen: captions off, the map stands 17 units from the corner; each caption on stays inside the margin and moves the map in.
local function Box(env, K, ns)
	local root = K.Scale.Root()
	local rw, rh = K.Layout.RootSize()
	local o, margin = K.Scale.Origin(), K.Tokens.Size("screenMargin")
	local map = assert(G.ScaledRect(ns.Map.holder, env.UIParent, root))
	local bounds = assert(G.ScaledRect(root, env.UIParent, root))
	return map, { left = bounds.left - o + margin, right = bounds.left + rw + o - margin, bottom = bounds.bottom + margin, top = bounds.bottom + rh - margin }
end

-- TextBox(env, K, ns, text) -> the drawn text's box in root units. The scene's rects are pixels from the top left; the map's own
-- top and left edge lines, whose root-unit boxes geometry.lua resolves, give the scale and offset between the two.
local function TextBox(env, K, ns, text)
	local face, root = ns.Map.face, K.Scale.Root()
	local items = {}
	for _, item in ipairs(Scene.Build(env, {}).items) do
		if item.object and item.rect then items[item.object] = item.rect end
	end
	local across, down, drawn = items[face.shade.top], items[face.shade.left], items[text]
	if not (across and down and drawn) then return nil end
	local top = assert(G.ScaledRect(face.shade.top, env.UIParent, root))
	local left = assert(G.ScaledRect(face.shade.left, env.UIParent, root))
	local ux, uy = across[3] / (top.right - top.left), down[4] / (left.top - left.bottom)
	local x0, y0 = across[1] - top.left * ux, down[2] + left.top * uy
	local l, t = (drawn[1] - x0) / ux, (y0 - drawn[2]) / uy
	return { left = l, right = l + drawn[3] / ux, top = t, bottom = t - drawn[4] / uy }
end

for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 1280, 720 } }) do
	local where = screen[1] .. "x" .. screen[2]
	for _, corner in ipairs({ "TOPRIGHT", "BOTTOMLEFT" }) do
		local place = { anchor = corner, x = 0, y = 0 }
		local env, K, ns = New({ width = screen[1], height = screen[2], place = place, settings = Settings("square", CAPTIONS_OFF) })
		local pixel = K.Scale.Pixel(1) + 1e-6
		local map, inside = Box(env, K, ns)
		if corner == "TOPRIGHT" then
			assert(math.abs(map.right - inside.right) <= pixel and math.abs(map.top - inside.top) <= pixel,
				where .. ": with its captions off the bare map stands 17 units from the top and right, at " .. (inside.right - map.right) .. ", " .. (inside.top - map.top))
			-- A frame switch alone, as a player makes it, puts the map back in the corner: the crest medallion's ring holds it further in.
			K.Options.Write("Minimap", "frame", "medallion")
			M.Settle(env)
			local crest = Box(env, K, ns)
			assert(inside.right - crest.right > 20 and inside.top - crest.top > 20, where .. ": the crest medallion's ring holds the map further from the corner")
			K.Options.Write("Minimap", "frame", "square")
			M.Settle(env)
			local again = Box(env, K, ns)
			assert(math.abs(again.right - inside.right) <= pixel and math.abs(again.top - inside.top) <= pixel,
				where .. ": medallion then square puts the bare map back 17 units from the top and right, at " .. (inside.right - again.right) .. ", " .. (inside.top - again.top))
		else
			assert(math.abs(map.left - inside.left) <= pixel and math.abs(map.bottom - inside.bottom) <= pixel,
				where .. ": with its captions off the bare map stands 17 units from the bottom and left")
		end
		AssertBare(env, K, ns, where .. " " .. corner)
		for _, caption in ipairs({ "zone", "clock", "coords" }) do
			K.Options.Write("Minimap", caption .. ".shown", true)
			M.Settle(env)
			local face = ns.Map.face
			local moved, room = Box(env, K, ns)
			local text = assert(TextBox(env, K, ns, face[caption]), where .. " " .. corner .. ": the " .. caption .. " draws")
			assert(text.top <= room.top + pixel and text.bottom >= room.bottom - pixel and text.left >= room.left - pixel,
				where .. " " .. corner .. ": the " .. caption .. " stays inside the screen margin")
			if caption ~= "zone" then
				assert(text.right <= room.right + pixel, where .. " " .. corner .. ": the " .. caption .. " stays inside the right margin")
			end
			-- With no card drawn, a caption lines up with the map's own edge: the zone and coordinates with its left, the clock with its right.
			if caption == "clock" then
				assert(math.abs(text.right - moved.right) <= pixel, where .. " " .. corner .. ": the clock ends on the map's right edge, off by " .. (text.right - moved.right))
			else
				assert(math.abs(text.left - moved.left) <= pixel, where .. " " .. corner .. ": the " .. caption .. " starts on the map's left edge, off by " .. (text.left - moved.left))
			end
			if corner == "TOPRIGHT" and caption == "zone" then
				assert(moved.top < room.top - 10, where .. ": a shown zone moves the bare map down under it")
			elseif corner == "BOTTOMLEFT" and caption ~= "zone" then
				assert(moved.bottom > room.bottom + 5, where .. ": a shown " .. caption .. " lifts the bare map over it")
			end
			assert(moved.left >= room.left - pixel and moved.right <= room.right + pixel, where .. ": the map stays inside the margin")
			if corner == "TOPRIGHT" then
				assert(math.abs(moved.right - room.right) <= pixel, where .. ": a shown " .. caption .. " keeps the bare map 17 units from the right, at " .. (room.right - moved.right))
			else
				assert(math.abs(moved.left - room.left) <= pixel, where .. ": a shown " .. caption .. " keeps the bare map 17 units from the left, at " .. (moved.left - room.left))
			end
			K.Options.Write("Minimap", caption .. ".shown", false)
			M.Settle(env)
		end
		local back = Box(env, K, ns)
		assert(math.abs(back.left - map.left) <= pixel and math.abs(back.top - map.top) <= pixel, where .. " " .. corner .. ": captions off again returns the map to the corner")
		NoErrors(env, K, where .. " " .. corner)
	end
end

-- Shared(env, K, face, show) -> the hover group's textures the crest medallion leaves undrawn when show() opens the group. On staging
-- 3d360611 every frame leaves the zoom slider's rim, track and fill and the group's three glyph buttons undrawn on hover (they are
-- anchored once while the group is hidden); that is not this choice's to fix, so the square is held to adding none of its own.
local function Shared(env, K, face, show, hide)
	K.Options.Write("Minimap", "frame", "medallion")
	M.Settle(env)
	show()
	M.Settle(env)
	local known, n = {}, 0
	for _, region in ipairs(Undrawn(face.reveal, {})) do known[region], n = true, n + 1 end
	assert(n <= 6, "the crest medallion's hover group leaves " .. n .. " textures undrawn, more than the six it did on staging 3d360611")
	hide()
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	return known
end

-- 5. Draw on first show: login, a switch from each frame and from Frames, the holder shown again, hover, and the settings preview.
do
	local env, K, ns = New({ settings = Settings("square") })
	local holder = ns.Map.holder
	AssertDrawn(env, holder, "square at login")
	-- Only the ways into the square are walked: the older faces already leave pieces undrawn when one is shown after another
	-- (on staging 3d360611 and after, Frames to Medallions leaves 35, a crest frame switch 24 to 27), which is not this choice's to fix.
	for _, frame in ipairs(OLD) do
		K.Options.Write("Minimap", "frame", frame)
		M.Settle(env)
		K.Options.Write("Minimap", "frame", "square")
		AssertDrawn(env, holder, "square after " .. frame)
	end
	K.Options.Write("HudStyle", "style", "frames")
	AssertDrawn(env, holder, "Frames with the square saved")
	K.Options.Write("HudStyle", "style", "medallions")
	AssertDrawn(env, holder, "square after Frames")
	AssertBare(env, K, ns, "square after Frames")
	holder:Hide()
	M.Settle(env)
	holder:Show()
	AssertDrawn(env, holder, "square shown again")
	-- Picked while the map is hidden by its Shown rule, the square is laid out hidden; it lays itself out again when the rule shows it.
	for _, frame in ipairs(OLD) do
		K.Options.Write("Minimap", "frame", frame)
		M.Settle(env)
		assert(K.Layout.Set("minimap.main", "shown", "never"))
		M.Settle(env)
		K.Options.Write("Minimap", "frame", "square")
		M.Settle(env)
		assert(not holder:IsVisible(), "the Shown rule hides the map")
		assert(K.Layout.Set("minimap.main", "shown", "always"))
		AssertDrawn(env, holder, "square picked after " .. frame .. " while hidden, then shown")
	end
	local face = ns.Map.face
	local known = Shared(env, K, face, function() face:SetRevealed(true) end, function() face:SetRevealed(false) end)
	face:SetRevealed(true)
	AssertDrawn(env, holder, "square on hover", known)
	face:SetRevealed(false)
	M.Settle(env)
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(300, 300)
	parent:SetPoint("CENTER")
	local preview = K.Options.Preview("Minimap")(parent)
	preview:SetPoint("CENTER", parent, "CENTER")
	preview:Refresh()
	M.Settle(env)
	local opened = Undrawn(preview, {})
	local shown = Shared(env, K, preview.face, function() preview:Refresh() end, function() end)
	for _, region in ipairs(opened) do
		assert(shown[region], "the settings preview opened on the square leaves a texture undrawn that the crest medallion draws: "
			.. tostring(region:GetTexture() or "a colour fill"))
	end
	preview:Refresh()
	AssertDrawn(env, preview, "the settings preview", shown)
	assert(not preview.face.plate:IsVisible() and not preview.face.fill:IsVisible(), "the preview draws the bare square too")
	NoErrors(env, K, "first show")
end

-- 5b. The way back out: the square hides the ring and the plaques, so the round frame lays them out again once they show, whether the
-- map is shown or hidden by its Shown rule when the player leaves the square. Each run starts on its own frame and never sees Frames:
-- after a trip through Frames a crest switch leaves 24 pieces undrawn on staging 50b7c6fc, with or without the square, which is not
-- this choice's to fix (Frames to Medallions leaves 34 or 35 there).
for _, frame in ipairs(OLD) do
	local env, K, ns = New({ settings = Settings(frame) })
	local holder = ns.Map.holder
	AssertDrawn(env, holder, frame .. " at login")
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	K.Options.Write("Minimap", "frame", frame)
	AssertDrawn(env, holder, frame .. " after the square")
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	assert(K.Layout.Set("minimap.main", "shown", "never"))
	M.Settle(env)
	K.Options.Write("Minimap", "frame", frame)
	M.Settle(env)
	assert(K.Layout.Set("minimap.main", "shown", "always"))
	AssertDrawn(env, holder, frame .. " picked after the square while hidden, then shown")
	NoErrors(env, K, frame .. " after the square")
end

-- 5c. That second pass only restyles a plaque once it shows: with a caption off, laid out hidden by an unrelated write and shown
-- again, the older frames then draw the caption's plaque whole when the player turns the caption on (a restyle of the hidden plaque
-- left it 5 textures undrawn).
for _, frame in ipairs(OLD) do
	for _, caption in ipairs({ "zone", "clock" }) do
		local off = { [caption] = { shown = false } }
		if caption == "clock" then off.coords = { shown = false } end
		local env, K, ns = New({ settings = Settings(frame, off) })
		local holder = ns.Map.holder
		assert(K.Layout.Set("minimap.main", "shown", "never"))
		M.Settle(env)
		K.Options.Write("Minimap", "compactIcons", true)
		M.Settle(env)
		assert(K.Layout.Set("minimap.main", "shown", "always"))
		AssertDrawn(env, holder, frame .. " with the " .. caption .. " off, laid out hidden, then shown")
		K.Options.Write("Minimap", caption .. ".shown", true)
		AssertDrawn(env, holder, frame .. " with the " .. caption .. " turned on after a hidden layout")
		NoErrors(env, K, frame .. " " .. caption .. " plaque")
	end
end

-- 6. LibDBIcon places its buttons again only when the map's shape changes, and a switch in combat raises nothing.
do
	local lib
	local env, K, ns = New({ settings = Settings("medallion", { column = { drawer = false } }), setup = function(e)
		lib = M.FakeLibDBIcon(e)
		lib:Add("Sample")
	end })
	local function Refreshed(frame)
		lib.refreshed = {}
		K.Options.Write("Minimap", "frame", frame)
		M.Settle(env)
		return lib.refreshed.Sample == true
	end
	assert(Refreshed("square") and env.GetMinimapShape() == "SQUARE", "round to square places the library's buttons again")
	assert(Refreshed("ring") and env.GetMinimapShape() == "ROUND", "square to round places them again")
	assert(not Refreshed("classic"), "a round frame to another round frame keeps the buttons where they are")
	assert(not Refreshed("medallion"), "a round frame to another round frame keeps the buttons where they are")
	-- A HUD style switch changes the shape too under every frame but the square: Frames draws a square map, so the buttons move with it.
	local count, refresh = 0, lib.Refresh
	lib.Refresh = function(self, name)
		count = count + 1
		return refresh(self, name)
	end
	local function Styled(style)
		count = 0
		K.Options.Write("HudStyle", "style", style)
		M.Settle(env)
		return count
	end
	assert(Styled("frames") == 1 and env.GetMinimapShape() == "SQUARE", "Medallions to Frames places the library's buttons again, once")
	assert(Styled("medallions") == 1 and env.GetMinimapShape() == "ROUND", "Frames to Medallions places them again, once")
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	assert(Styled("frames") == 0 and Styled("medallions") == 0, "with the square saved, a style switch keeps the square and the buttons where they are")
	K.Options.Write("Minimap", "frame", "medallion")
	M.Settle(env)
	-- In combat a protected button may not move, so the library places its buttons once when combat ends, for the shape then shown.
	count = 0
	env.SetCombat(true)
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	assert(ns.Face.Bare(), "the face goes bare in combat")
	K.Options.Write("Minimap", "frame", "ring")
	M.Settle(env)
	K.Options.Write("Minimap", "frame", "square")
	M.Settle(env)
	assert(count == 0, "in combat the library's buttons wait for combat to end, placed " .. count .. " times")
	env.SetCombat(false)
	env.FireEvent("PLAYER_REGEN_ENABLED")
	M.Settle(env)
	assert(count == 1 and env.GetMinimapShape() == "SQUARE", "after combat the library places its buttons once, for the square, placed " .. count .. " times")
	lib.Refresh = refresh
	AssertBare(env, K, ns, "after combat")
	AssertDrawn(env, ns.Map.holder, "after combat")
	NoErrors(env, K, "combat")
end

-- 7. The zone floor: at small Interface sizes the text floor draws the zone larger than its size asks. WINDFIELD ORCHARD fits the bare
-- map's caption at full size, yet at 60% on 2560x1440 and 3440x1440 it showed cut ("needs 135.2 units, has 132.0") while Frames showed it
-- whole: the bare caption starts on the map's edge, 3 units in from the card's on each side, and could widen only to the right, by the
-- screen margin less the kit's small gap. The clamp keeps the bare map that margin from both sides, so it may widen to the left by as
-- much, and the name shows whole and on the screen in either top corner. A name that fits still starts on the map's left edge.
do
	local function Measure(text, path, size)
		return Scene.TextWidth(Scene.PlainText(text), size, path)
	end
	local function Edges(env, object)
		local x, y, w, h = Scene.Rect(env, object)
		return { left = x, right = x + w, top = y, bottom = y + h }
	end
	for _, screen in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
		for _, size in ipairs({ 1, 0.65, 0.625, 0.6 }) do
			for _, corner in ipairs({ "TOPRIGHT", "TOPLEFT" }) do
				local label = string.format("square %dx%d at %g, %s", screen[1], screen[2], size, corner)
				local place = { anchor = corner, x = 0, y = 0 }
				local env, K, ns = M.New({
					enabled = true, zone = "Windfield Orchard", settings = Settings("square"), width = screen[1], height = screen[2], size = size,
					setup = function(e)
						e._textWidth = Measure
						e.KstyleUIDB.layouts.Default = { ["medallions:minimap.main"] = place, ["minimap.main"] = place }
					end,
				})
				M.Settle(env)
				local face, root = ns.Map.face, K.Scale.Root()
				assert(face.zone:GetText() == K.Locale.Upper("Windfield Orchard"), label .. ": the zone reads " .. tostring(face.zone:GetText()))
				for _, finding in ipairs(Guard.Check(Scene.Build(env))) do
					assert(not (finding.kind == "ellipsis" and finding.object == face.zone), label .. ": the zone shows whole, read " .. tostring(finding.detail))
				end
				local zone, map, bounds = Edges(env, face.zone), Edges(env, face.mapArea), Edges(env, root)
				local gap = K.Tokens.Size("gapSmall") * (bounds.bottom - bounds.top) / root:GetHeight()
				local pixel = K.Scale.Pixel(1) * (bounds.bottom - bounds.top) / root:GetHeight() + 1e-6
				assert(zone.left >= bounds.left + gap - pixel and zone.right <= bounds.right - gap + pixel,
					string.format("%s: the zone %.2f..%.2f stays the kit's small gap inside the screen %.2f..%.2f", label, zone.left, zone.right, bounds.left, bounds.right))
				if size == 1 then
					assert(math.abs(zone.left - map.left) <= pixel, string.format("%s: a name that fits starts on the map's left edge, off by %.2f", label, zone.left - map.left))
				end
				env._zone.text = "Ironforge"
				env.FireEvent("ZONE_CHANGED_NEW_AREA")
				M.Settle(env)
				zone = Edges(env, face.zone)
				assert(math.abs(zone.left - map.left) <= pixel and math.abs(zone.right - map.right) <= pixel, label .. ": a short name keeps the caption on the map's edges")
				NoErrors(env, K, label)
			end
		end
	end
	-- The zone's own offset is signed room: at -6 in the top left, or +6 in the top right, a long name widened by the floor ran past
	-- the screen's edge (to -0.7, and past the right edge) while Classic stayed inside, and at +10 in the top right WINDFIELD ORCHARD
	-- showed cut though the offset frees as much on the left. The offset comes off the room on the side it pushes toward and adds to
	-- the other. (An offset past the 17-unit margin puts the caption off the screen before any widening, under Frames too on staging.)
	local cases = {
		{ "TOPLEFT", -6, "The Shimmering Expanse" }, { "TOPRIGHT", 6, "The Shimmering Expanse" },
		{ "TOPLEFT", 6, "The Shimmering Expanse" }, { "TOPRIGHT", -6, "The Shimmering Expanse" },
		{ "TOPRIGHT", 10, "Windfield Orchard", true }, { "TOPLEFT", -10, "Windfield Orchard", true },
	}
	for _, case in ipairs(cases) do
		local corner, offset, name, whole = case[1], case[2], case[3], case[4]
		local label = string.format("square 2560x1440 at 0.6, %s, zone offset %d, %s", corner, offset, name)
		local place = { anchor = corner, x = 0, y = 0 }
		local env, K, ns = M.New({
			enabled = true, zone = name, settings = Settings("square", { zone = { x = offset } }), width = 2560, height = 1440, size = 0.6,
			setup = function(e)
				e._textWidth = Measure
				e.KstyleUIDB.layouts.Default = { ["medallions:minimap.main"] = place, ["minimap.main"] = place }
			end,
		})
		M.Settle(env)
		if whole then
			for _, finding in ipairs(Guard.Check(Scene.Build(env))) do
				assert(not (finding.kind == "ellipsis" and finding.object == ns.Map.face.zone), label .. ": the zone shows whole, read " .. tostring(finding.detail))
			end
		end
		local root = K.Scale.Root()
		local zone, bounds = Edges(env, ns.Map.face.zone), Edges(env, root)
		local gap = K.Tokens.Size("gapSmall") * (bounds.bottom - bounds.top) / root:GetHeight()
		local pixel = K.Scale.Pixel(1) * (bounds.bottom - bounds.top) / root:GetHeight() + 1e-6
		assert(zone.left >= bounds.left + gap - pixel and zone.right <= bounds.right - gap + pixel,
			string.format("%s: the zone %.2f..%.2f stays the kit's small gap inside the screen %.2f..%.2f", label, zone.left, zone.right, bounds.left, bounds.right))
		NoErrors(env, K, label)
	end
end

print("minimap square ok: the new choice, three old frames unchanged under both styles, bare pieces, the screen corner on four screens, captions on the map edge, first show, a switch while hidden, shape, style and combat, and the zone floor")
