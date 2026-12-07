-- test-groupframes-shapes.lua: everything drawn on a group frame keeps the kit's rounded tile. The target highlight, the threat glow and the dispel highlight use the kit's rounded shape, outline and shadow textures, never a square colour box; debuff icons are the kit's rounded sockets, masked and sized in whole pixels; and their chrome waits while aura data is secret. test-groupframes-shapes-frames.lua passes "frames" to check the same on Frames, where the target highlight takes the accent.
local isFrames = ... == "frames"
local G = dofile("Tools/regression/group_env.lua")
if isFrames then dofile("Tools/regression/groupframes_frames.lua")(G) end
local A = dofile("Tools/regression/auras_env.lua")

local function eq(got, want, what)
	assert(got == want, what .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local function near(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6
end

local function setup(opts)
	local env, K, ns = G.New(opts)
	local party = {
		{ name = "Thaldren", class = "WARRIOR", role = "TANK", threat = 3 },
		{ name = "Sylaen", class = "DRUID", role = "HEALER" },
	}
	G.SetRoster(env, "party", party)
	K.Modules.Enable("GroupFrames")
	env.RunTimers()
	local function content(unit)
		local i = 1
		while ns.Headers.party._attributes["child" .. i] do
			local button = ns.Headers.party._attributes["child" .. i]
			if button._attributes.unit == unit and button._shown then
				return ns.Button.Content(button)
			end
			i = i + 1
		end
	end
	return env, K, ns, party, content
end

-- Every texture region made on an object and on the frames made on it.
local function textures(object)
	local out = {}
	for _, o in ipairs(A.Descendants(object)) do
		if o:GetObjectType() == "Texture" then
			out[#out + 1] = o
		end
	end
	return out
end

local function asset(texture)
	local state = texture._state.Texture
	return state and state[1]
end

local function kitPaths(K, names)
	local out = {}
	for _, name in ipairs(names) do
		out[(K.Tokens.Texture(name))] = name
	end
	return out
end

-- Every textured piece is one of the named kit textures. A flat colour piece may only be a straight
-- line one border thick along the owner's edge, ending where the kit's diagonal corner pieces begin,
-- so no square corner sticks out past the rounded corners.
-- Returns the count per texture and the number of straight lines.
-- A rim run (owner pass 1, M6): a kit rim's straight edge, a solid line one border thick between two of the corner
-- pieces drawn in the same list.
local function rimRun(texture, list, border)
	if #texture._points ~= 2 then
		return false
	end
	local inList, thin = {}, 0
	for _, t in ipairs(list) do
		inList[t] = true
	end
	for _, point in ipairs(texture._points) do
		if not inList[point[2]] or point[2]._state.ColorTexture then
			return false
		end
		thin = math.max(thin, math.abs(point[4] or 0), math.abs(point[5] or 0))
	end
	return near(thin, border)
end

local function kitOnly(K, list, names, owner, what)
	assert(#list > 0, what .. " draws something")
	local allowed = kitPaths(K, names)
	local border = K.Widgets.Border(owner)
	local counts, lines, runs = {}, 0, 0
	for _, texture in ipairs(list) do
		if texture._state.ColorTexture and rimRun(texture, list, border) then
			runs = runs + 1
		elseif texture._state.ColorTexture then
			lines = lines + 1
			eq(texture._height or texture._width, border, what .. ": a straight line is one border thick")
			eq(#texture._points, 2, what .. ": a straight line has two ends")
			for _, point in ipairs(texture._points) do
				assert(point[2] == owner, what .. ": a straight line runs along the owner's edge")
				assert(math.max(math.abs(point[4]), math.abs(point[5])) >= border, what .. ": and stops short of the corner, where the diagonal piece draws")
			end
		else
			local name = allowed[asset(texture)]
			assert(name, what .. ": " .. tostring(asset(texture)) .. " is not one of the kit's textures")
			counts[name] = (counts[name] or 0) + 1
		end
	end
	return counts, lines, runs
end

local function color(texture)
	local c = texture._state.VertexColor
	return c and c[1], c and c[2], c and c[3], c and c[4]
end

local env, K, ns, party, content = setup({ width = 2560, height = 1440 })
local px = K.Scale.Pixel(1)
local function whole(units, what)
	local pixels = units / px
	assert(math.abs(pixels - math.floor(pixels + 0.5)) < 1e-6, what .. " is " .. tostring(pixels) .. " pixels, not a whole number")
end

local tank, healer = content("party1"), content("party2")

-- The target highlight: the kit's tile bevel lines in the Medallions lit steel (on Frames the accent), faded in by the
-- secret target flag.
env._target = true
env.UnitIsUnit = function(a, b)
	return env.Secret(a == "party2" and b == "target")
end
env.FireEvent("PLAYER_TARGET_CHANGED")
local shown = healer.target._state.AlphaFromBoolean
assert(shown and env.issecretvalue(shown[1]), "the target highlight follows the secret target flag")
local counts, lines, runs = kitOnly(K, textures(healer.target), { "lumenOutline" }, healer.target, "the target highlight")
eq(counts.lumenOutline, 10, "the target highlight is two rounded outlines, two lines thick like the old outline: four corners and a centre each from the texture")
eq(runs, 8, "and four straight runs each, solid lines one border thick")
eq(lines, 0, "with no straight pieces of its own")
whole(K.Widgets.Border(healer.target), "a line's step")
local ar, ag, ab = K.Tokens.Color("steelLit")
if isFrames then
	ar, ag, ab = ns.Style.Accent()
end
for _, texture in ipairs(textures(healer.target)) do
	local r, g, b, a = color(texture)
	assert(near(r, ar) and near(g, ag) and near(b, ab) and near(a, 1), isFrames and "the target highlight is the accent" or "the target highlight is the Medallions lit steel")
end
local corner = textures(healer.target)[1]
local cw = corner:GetSize()
eq(cw, healer.chrome:Radius(), "the ring's corners are the tile's own radius")
eq(corner._points[1][1], "TOPLEFT", "the first corner sits at the top left")
eq(corner._points[1][4], 0, "inside the frame, flush with its edge")

-- The threat border: the kit's selection glow, in the threat colour unit frames and nameplates use,
-- behind the frame's tile.
eq(tank.threat:IsShown(), true, "the tank with aggro shows the threat glow")
local _, flat = kitOnly(K, textures(tank.threat), { "shadow" }, tank.threat, "the threat glow")
eq(flat, 0, "the threat glow is all falloff texture")
local hr, hg, hb = K.Theme.ThreatColor(3)
for _, texture in ipairs(textures(tank.threat)) do
	local r, g, b = color(texture)
	assert(near(r, hr) and near(g, hg) and near(b, hb), "status 3 glows in the hostile token")
end
assert(tank.threatGlow and tank.threatGlow.holder:GetFrameLevel() < tank:GetFrameLevel(), "the glow sits behind the frame's tile")
party[1].threat = 1
env.FireEvent("UNIT_THREAT_SITUATION_UPDATE", "party1")
local r, g, b = color(textures(tank.threat)[1])
local nr, ng, nb = K.Tokens.Color("neutral")
assert(near(r, nr) and near(g, ng) and near(b, nb), "status 1 recolours the glow in the neutral token")

-- The dispel highlight: a rounded wash and the tile's rounded outlines, all coloured by the engine.
local slot = tank.highlights._slots.dispel.frame
local registered = {}
for _, entry in ipairs(slot._aura.dispel) do
	registered[#registered + 1] = entry.texture
end
counts, lines, runs = kitOnly(K, registered, { "chamferTile", "lumenOutline" }, slot, "the dispel highlight")
eq(counts.chamferTile, 9, "the wash is the rounded tile shape")
eq(counts.lumenOutline, 8, "the border is two rounded outlines: four corners each from the texture, their transparent centres kept away from the engine")
eq(runs, 8, "and their straight runs, solid lines one border thick")
eq(lines, 0, "with no straight pieces")
for _, texture in ipairs(registered) do
	if asset(texture) == (K.Tokens.Texture("chamferTile")) then
		eq(texture:GetAlpha(), 0.16, "the wash is faint")
	end
end
kitOnly(K, textures(slot), { "chamferTile", "lumenOutline" }, slot, "everything on the dispel slot")

-- Debuff icons: the kit's rounded socket, the icon two borders in and masked, the swipe masked.
local group = tank.auras._groups.debuffs
A.Assign(env, tank.auras, "debuffs", 1)
env.RunTimers()
local button = group.active[1]
local mask = K.Tokens.Texture("iconMask")
local icon = button._aura.icon
eq(icon:GetNumMaskTextures(), 1, "the icon is masked")
eq(asset(icon:GetMaskTexture(1)), mask, "by the kit's rounded icon mask")
local swipe = button._aura.cooldown._state.SwipeTexture
eq(swipe and swipe[1], mask, "the duration swipe uses the same mask")
local tile = kitPaths(K, { "lumenShape", "ringLine2", "ringLine3" })
local seen = {}
for _, texture in ipairs(textures(button)) do
	local name = tile[asset(texture)]
	if name then
		seen[name] = (seen[name] or 0) + 1
	end
end
assert((seen.lumenShape or 0) >= 9, "each icon sits on a rounded socket")
assert((seen.ringLine3 or 0) >= 5 and (seen.ringLine2 or 0) >= 5, "with the socket's line and rim, each ring's corners and centre from its texture, its runs solid lines (the owner's picture, 2026-11-09)")
local dispel = {}
for _, entry in ipairs(button._aura.dispel) do
	if entry.options.style ~= env.Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset then dispel[#dispel + 1] = entry.texture end
end
counts = kitOnly(K, dispel, { "chamferTile" }, button, "the icon's debuff type border")
eq(counts.chamferTile, 9, "the debuff type colour fills a rounded tile behind the icon")

-- Sizes in whole pixels at 1440p, where a unit is 1.33 pixels.
local bw, bh = button:GetSize()
whole(bw, "the icon width")
whole(bh, "the icon height")
whole(group.layout.elementWidth, "the layout's icon width")
whole(group.layout.elementHeight, "the layout's icon height")
whole(group.layout.elementSpacing, "the layout's icon gap")
whole(group.layout.lineSpacing, "the layout's line gap")
local dispels = tank.auras._groups.dispels
whole(dispels.layout.elementWidth, "the dispellable icons' width")
assert(near(bw, group.layout.elementWidth), "the icons are as wide as the layout places them")
eq(#env._errors, 0, "no errors: " .. tostring(env._errors[1]))

-- While aura data is secret nothing touches an aura button, its chrome included; it restyles after.
local function calls(list)
	local n = 0
	for _, each in ipairs(list) do
		n = n + A.CallCount(each)
	end
	return n
end
local buttons = {}
for _, f in ipairs({ tank, healer }) do
	for _, key in ipairs({ "debuffs", "dispels" }) do
		for _, each in ipairs(f.auras._groups[key].frames) do
			buttons[#buttons + 1] = each
		end
	end
end
local before = calls(buttons)
env._aurasSecret = true
K.Callbacks.Fire("ThemeChanged")
K.Callbacks.Fire("ScaleChanged")
K.Widgets.RestyleAll()
K.Options.Write("GroupFrames", "party.auraSize", 24)
eq(#env._errors, 0, "no access to aura buttons while auras are secret: " .. tostring(env._errors[1]))
eq(calls(buttons), before, "no call reaches an aura button or anything on it while auras are secret")
env._aurasSecret = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
env.RunTimers()
assert(calls(buttons) > before, "the restyle runs once auras are readable")
whole((button:GetSize()), "the resized icon")
eq(#env._errors, 0, "no errors: " .. tostring(env._errors[1]))

-- The settings preview draws the same shapes.
local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
parent:SetSize(300, 420)
local preview = K.Options.Preview("GroupFrames")(parent)
local sample = preview.partyFrames[2]
kitOnly(K, textures(sample.target), { "lumenOutline" }, sample.target, "a sample's target highlight")
kitOnly(K, textures(sample.sampleDispel), { "chamferTile", "lumenOutline" }, sample.sampleDispel, "a sample's dispel highlight")
kitOnly(K, textures(preview.partyFrames[1].threat), { "shadow" }, preview.partyFrames[1].threat, "a sample's threat glow")
local sampleIcon = preview.partyFrames[1].sampleAuras[1]
eq(asset(sampleIcon.art:GetMaskTexture(1)), mask, "sample debuff icons are masked like the real ones")
eq(#env._errors, 0, "no errors: " .. tostring(env._errors[1]))

print("groupframes shapes ok")
