-- test-groupframes-aura-samples.lua: the settings preview's sample auras draw exactly as they did before their code left the aura engine's file: for each HUD style and for single changes of the debuff, heal icon and dispel settings, every sample party, raid, tank, pet and boss frame (the extra groups whether shown or not)'s debuff icons, stack and timer labels, +N chip, heal icons, boss icon, dispel wash and ring, type border and type letter digest to the values captured on staging (PIN_CAPTURE=1 prints the digests; PIN_DUMP=<config> prints one config in full).
local G = dofile("Tools/regression/group_env.lua")

local CAPTURE = os.getenv("PIN_CAPTURE") == "1"
local DUMP = os.getenv("PIN_DUMP")
local MODULE = "GroupFrames"

local env, K = G.New()
local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
parent:SetSize(300, 700)

-- Round in Lua before formatting: the C formatter breaks exact ties such as 0.5625 differently ("0.562" with glibc and
-- macOS, "0.563" on the Windows runner). After floor(v * 1000 + 0.5) / 1000, the preview's values, all within a few
-- hundred, never reach it as a tie, so the digest is the same on every platform. Negative zero prints as 0.000.
local function Text(value)
	if type(value) ~= "number" then return tostring(value) end
	return string.format("%.3f", math.floor(value * 1000 + 0.5) / 1000 + 0)
end

local function Region(name, region, out, names)
	if not region then
		out[#out + 1] = name .. " none"
		return
	end
	local w, h = region:GetSize()
	local row = { name, tostring(region:IsShown()), Text(w) .. "x" .. Text(h) }
	for i = 1, region:GetNumPoints() do
		local point, relative, relativePoint, x, y = region:GetPoint(i)
		row[#row + 1] = point .. ">" .. (names[relative] or "other") .. "." .. tostring(relativePoint) .. "@" .. Text(x) .. "," .. Text(y)
	end
	if region.GetTexture then row[#row + 1] = "tex=" .. tostring(region:GetTexture()) end
	if region.GetVertexColor then
		local r, g, b, a = region:GetVertexColor()
		row[#row + 1] = "rgba=" .. Text(r) .. "," .. Text(g) .. "," .. Text(b) .. "," .. Text(a)
	end
	if region.GetText then row[#row + 1] = "text=" .. tostring(region:GetText()) end
	if region.GetTextColor then
		local r, g, b = region:GetTextColor()
		row[#row + 1] = "color=" .. Text(r) .. "," .. Text(g) .. "," .. Text(b)
	end
	if region.GetFont then
		local path, size, flags = region:GetFont()
		row[#row + 1] = "font=" .. tostring(path) .. "," .. Text(size) .. "," .. tostring(flags)
	end
	if region.GetTexCoord then row[#row + 1] = "coord=" .. table.concat({ (function(...) local t = {} for i = 1, select("#", ...) do t[i] = Text((select(i, ...))) end return unpack(t) end)(region:GetTexCoord()) }, ",") end
	if region.GetAlpha then row[#row + 1] = "alpha=" .. Text(region:GetAlpha()) end
	if region.GetDrawLayer then
		local layer, sub = region:GetDrawLayer()
		row[#row + 1] = "layer=" .. tostring(layer) .. "," .. tostring(sub)
	end
	if region.GetFrameLevel then row[#row + 1] = "level=" .. Text(region:GetFrameLevel()) end
	out[#out + 1] = table.concat(row, " ")
end

local function Slice(name, slice, out, names)
	if not slice then
		out[#out + 1] = name .. " none"
		return
	end
	for i, piece in ipairs(slice) do
		if piece.GetSize then Region(name .. "[" .. i .. "]", piece, out, names) else Slice(name .. "[" .. i .. "]", piece, out, names) end
	end
end

local function Describe(f)
	local names = { [f] = "frame", [f.sampleAuraHolder] = "holder" }
	for i, icon in ipairs(f.sampleAuras) do names[icon] = "aura" .. i; names[icon.tile.skin] = "aura" .. i .. ".skin" end
	for i, icon in ipairs(f.sampleBuffs) do names[icon] = "buff" .. i end
	local out = { "cells=" .. Text(f.sampleCells) .. " fit=" .. Text(f.sampleBuffFit) }
	Region("holder", f.sampleAuraHolder, out, names)
	for i, icon in ipairs(f.sampleAuras) do
		Region("aura" .. i, icon, out, names)
		Region("aura" .. i .. ".art", icon.art, out, names)
		Region("aura" .. i .. ".count", icon.count, out, names)
		Region("aura" .. i .. ".timer", icon.timer, out, names)
		Slice("aura" .. i .. ".border", icon.typeBorder, out, names)
	end
	Region("chip", f.sampleChip, out, names)
	Region("chip.text", f.sampleChip.text, out, names)
	for i, icon in ipairs(f.sampleBuffs) do
		Region("buff" .. i, icon, out, names)
		Region("buff" .. i .. ".art", icon.art, out, names)
	end
	Region("boss", f.sampleBoss, out, names)
	Region("boss.icon", f.sampleBoss.tile.icon, out, names)
	Region("dispel", f.sampleDispel, out, names)
	Slice("dispel.wash", f.sampleDispelWash, out, names)
	Slice("dispel.ring", f.sampleDispelRing, out, names)
	Region("type", f.sampleType, out, names)
	return table.concat(out, "\n")
end

local function Digest(text)
	local hash = 5381
	for i = 1, #text do
		hash = (hash * 33 + text:byte(i)) % 4294967296
	end
	return hash
end

local function Frames(preview)
	local out = {}
	local lists = { { "party", preview.partyFrames }, { "raid", preview.raidFrames } }
	for _, name in ipairs({ "pets", "tanks", "boss" }) do lists[#lists + 1] = { name, preview.extras[name] } end
	for _, list in ipairs(lists) do
		for i, f in ipairs(list[2]) do
			if f.sampleAuras then out[#out + 1] = { name = list[1] .. i, f = f } end
		end
	end
	return out
end

local VARIANTS = {
	{ "defaults" },
	{ "timers", { "auras.timers", true } },
	{ "nostacks", { "auras.stacks", false } },
	{ "timersize", { "auras.timers", true }, { "auras.timerSize", 9 }, { "auras.expiring", 20 } },
	{ "offsets", { "auras.countX", 2 }, { "auras.countY", -1 }, { "auras.timers", true }, { "auras.timerX", -2 }, { "auras.timerY", 1 } },
	{ "zoom", { "auras.zoom", 0.2 }, { "auras.zoomEach", true }, { "auras.bossZoom", 0.15 } },
	{ "off", { "auras.enabled", false } },
	{ "boss", { "auras.filter", "BOSS" } },
	{ "important", { "auras.filter", "IMPORTANT" } },
	{ "role", { "auras.filter", "ROLE" } },
	{ "players", { "auras.source", "PLAYERS" } },
	{ "canapply", { "auras.canApply", true } },
	{ "only", { "auras.typeMode", "ONLY" }, { "auras.curse", false } },
	{ "nolasting", { "auras.lasting", false }, { "auras.magic", false } },
	{ "nohighlight", { "auras.dispelHighlight", false } },
	{ "dispelalpha", { "auras.dispelAlpha", 0.4 } },
	{ "typeicon", { "dispel.icon", "TOPLEFT" }, { "dispel.iconSize", 20 }, { "dispel.x", 2 }, { "dispel.y", -1 } },
	{ "noborder", { "dispel.iconBorder", false } },
	{ "custom", { "dispel.custom", true }, { "dispel.icon", "CENTER" } },
	{ "nobuffs", { "buffs.enabled", false } },
	{ "buffzoom", { "auras.zoomEach", true }, { "buffs.zoom", 0.2 } },
	{ "grid", { "party.auraColumns", 2 }, { "party.auraRows", 1 }, { "party.auraCount", 9 }, { "raid.auraColumns", 1 } },
	{ "left", { "party.auraGrowth", "LEFT" }, { "party.auraWrap", "UP" }, { "party.auraPosition", "OUTSIDE_LEFT" } },
	{ "inside", { "party.auraPosition", "BOTTOMLEFT" }, { "party.auraSize", 14 }, { "party.auraSpacing", 3 }, { "party.auraX", 2 }, { "party.auraY", 1 } },
	{ "heals", { "party.buffCount", 1 }, { "party.buffSize", 14 }, { "party.buffX", 3 }, { "party.buffY", -2 }, { "raid.buffCount", 2 } },
	{ "outline", { "auras.textOutline", "NONE" } },
	{ "groups", { "tanks.enabled", true }, { "pets.enabled", true }, { "pets.icons", true }, { "tanks.icons", true }, { "boss.icons", true } },
}

local function Default(key)
	local node = K.Store.Module(MODULE)
	for part in key:gmatch("[^%.]+") do
		if type(node) ~= "table" then return nil end
		node = node[part]
	end
	return node
end

local touched = {}
for _, variant in ipairs(VARIANTS) do
	for i = 2, #variant do touched[variant[i][1]] = true end
end
local saved = {}
for key in pairs(touched) do saved[key] = { Default(key) } end

local preview
local function Run(style, variant)
	K.Options.Write("HudStyle", "style", style)
	for key in pairs(touched) do
		local want = saved[key][1]
		for i = 2, #variant do
			if variant[i][1] == key then want = variant[i][2] end
		end
		if want ~= nil and Default(key) ~= want then K.Options.Write(MODULE, key, want) end
	end
	env.RunTimers()
	preview = preview or K.Options.Preview(MODULE)(parent)
	preview:Refresh()
	env.RunTimers()
	local parts = {}
	for _, entry in ipairs(Frames(preview)) do
		parts[#parts + 1] = entry.name .. " " .. tostring(entry.f.kind) .. "\n" .. Describe(entry.f)
	end
	return table.concat(parts, "\n\n")
end

local expected = {
	["medallions-defaults"] = 3542423076,
	["medallions-timers"] = 1476866258,
	["medallions-nostacks"] = 1199828027,
	["medallions-timersize"] = 2321857265,
	["medallions-offsets"] = 2846848165,
	["medallions-zoom"] = 3499253698,
	["medallions-off"] = 1571923225,
	["medallions-boss"] = 4065697746,
	["medallions-important"] = 1400376029,
	["medallions-role"] = 1400376029,
	["medallions-players"] = 1400376029,
	["medallions-canapply"] = 1400376029,
	["medallions-only"] = 1395428175,
	["medallions-nolasting"] = 2296743523,
	["medallions-nohighlight"] = 2089894319,
	["medallions-dispelalpha"] = 2103818932,
	["medallions-typeicon"] = 2047233789,
	["medallions-noborder"] = 1862169087,
	["medallions-custom"] = 1205698859,
	["medallions-nobuffs"] = 1010297138,
	["medallions-buffzoom"] = 2910808694,
	["medallions-grid"] = 3096733319,
	["medallions-left"] = 3017657542,
	["medallions-inside"] = 2811119754,
	["medallions-heals"] = 1851385441,
	["medallions-outline"] = 483439146,
	["medallions-groups"] = 3092597310,
	["frames-defaults"] = 3640575200,
	["frames-timers"] = 3474689060,
	["frames-nostacks"] = 3515430797,
	["frames-timersize"] = 4248843523,
	["frames-offsets"] = 2152445047,
	["frames-zoom"] = 3479845556,
	["frames-off"] = 1634664174,
	["frames-boss"] = 2688137924,
	["frames-important"] = 2785143450,
	["frames-role"] = 2785143450,
	["frames-players"] = 2785143450,
	["frames-canapply"] = 2785143450,
	["frames-only"] = 1759251628,
	["frames-nolasting"] = 1569950805,
	["frames-nohighlight"] = 818425345,
	["frames-dispelalpha"] = 3306771942,
	["frames-typeicon"] = 728155623,
	["frames-noborder"] = 3497771561,
	["frames-custom"] = 4015644009,
	["frames-nobuffs"] = 360164835,
	["frames-buffzoom"] = 2189375636,
	["frames-grid"] = 1269767266,
	["frames-left"] = 970501546,
	["frames-inside"] = 3789550392,
	["frames-heals"] = 741468916,
	["frames-outline"] = 1488485934,
	["frames-groups"] = 1906826458,
}

local failures = {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, variant in ipairs(VARIANTS) do
		local name = style .. "-" .. variant[1]
		local drawn = Run(style, variant)
		local digest = Digest(drawn)
		if DUMP == name then print(drawn) end
		if CAPTURE then
			print(string.format("\t[%q] = %d,", name, digest))
		elseif digest ~= expected[name] then
			failures[#failures + 1] = name .. ": digest " .. digest .. ", want " .. tostring(expected[name])
		end
	end
end
assert(#failures == 0, "sample auras changed (PIN_DUMP=<config> prints one):\n" .. table.concat(failures, "\n"))
assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
print("groupframes aura samples ok")
