-- birg_dump.lua: what the DPS, Tank, Healer and Light layouts resolve to, cut into named blocks, so a change made for
-- the Birg layout that moves any of them is caught and the block it moved is named.
--
-- Dump.Check hashes the blocks of Dump.Frozen() with SHA-256 and compares the sums with fixtures/roles-frozen.tsv,
-- written from origin/staging before the Birg layout was built: test-layout-roles-frozen.lua checks the core blocks
-- and test-layout-roles-frozen-applied.lua the applied and switched ones, each inside its CPU budget. A block is
-- "<role> <style> <screen> <state>":
--   role    DPS, Tank or Healer (Light in the applied blocks)
--   style   frames or medallions
--   screen  WxH, Centred, or WxH-spread; "*" for what a role holds on every screen
--   state   the settings the block runs under (STATES below); "applied" for a block made through Setup.Apply, and
--           "switched" for one made by switching the HUD style after the Setup.Apply before it
--
-- The core blocks load the core alone (core_env.lua, with editmode_fake.lua), register the modules' real defaults
-- (taken once from a suite boot), switch every element's module on and write the state's settings; then, for each
-- role, they write the role's switches and settings (RoleSettings) and read every Setup.Layouts answer the role gives
-- at that screen: each element's style and aspect place, its place, lift, footprint, display insets and rect, the
-- positions Setup.Apply's writeLayout saves (the "write" line), the story cards and slot, the crest, the data-bar
-- dock, the party scale and raid card, the fit cap and its predicate, the applied interface size, the Edit Mode
-- warnings lane, the elements switched off and the Bundle section. Each core block also runs Setup.EditMode.Write
-- for the role into an empty Edit Mode, with Blizzard's essential and utility rows reported as shown, and prints
-- every system it placed (the "editmode" line): the tracker, the damage meter, the durability doll, both cooldown
-- rows, the buff viewers and the raid warnings. Those blocks load no module, so no element is registered and the
-- live K.Layout path does not run in them.
-- The applied blocks boot every addon (suite_env.lua with editmode_fake.lua), run Setup.Apply as the setup window
-- does, or then switch the HUD style, and read what it left: every registered element's Layout.Get and Layout.Rect
-- (the live path with its clamping, attachment and pixel snapping, Core/Layout/Layout.lua), the positions saved for the reload, the profile's values that differ from their defaults
-- (the Bundle section aside), the Edit Mode layouts, the warnings lane and the applied size.
-- test-layout-roles-frozen-applied.lua keeps the applied blocks of CI_APPLIED below; --applied runs the rest.
--
-- From the repository root:
--   lua5.1 Tools/regression/birg_dump.lua                     the text of every frozen block, a "== <block>" line before each
--   lua5.1 Tools/regression/birg_dump.lua --block "<block>"   one block (core, applied or switched), for a diff against
--                                                             the same command on origin/staging
--   lua5.1 Tools/regression/birg_dump.lua --sums              the fixture's lines for this tree
--   lua5.1 Tools/regression/birg_dump.lua --write             rewrite fixtures/roles-frozen.tsv; only on origin/staging,
--                                                             or for a role change the pull request explains
--   lua5.1 Tools/regression/birg_dump.lua --applied [--screen WxH[-spread]] [--size auto|16/19] [--role R] [--style S]
--                                                             the state proof (tier D): DPS, Tank, Healer and Light
--                                                             through Setup.Apply under both styles on the ten test
--                                                             screens Centred and two Spread (3840x1080 and 5120x1440;
--                                                             at 3440x1440 Spread draws the same canvas as Centred), at
--                                                             Auto and 16/19, with every element's Layout.Rect; minutes
--                                                             long, run it on the merge base and the branch and diff
--                                                             the two
local CoreEnv = dofile("Tools/regression/core_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")

local Dump = {}

-- SHA-256 (FIPS 180-4) in Lua 5.1, which has no bit operations: 32-bit words are numbers, and xor and and work
-- byte by byte through two 65,536-entry tables built once. About a megabyte a second.
local XOR, AND = {}, {}
local function Tables()
	if XOR[1] then return end
	for a = 0, 255 do
		for b = 0, 255 do
			local x, y, xr, ar, m = a, b, 0, 0, 1
			for _ = 1, 8 do
				local p, q = x % 2, y % 2
				if p ~= q then xr = xr + m elseif p == 1 then ar = ar + m end
				x, y, m = (x - p) / 2, (y - q) / 2, m * 2
			end
			XOR[a * 256 + b + 1], AND[a * 256 + b + 1] = xr, ar
		end
	end
end

local K256 = {
	0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
	0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
	0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
	0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
	0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
	0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
	0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
	0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

-- a xor b xor c
local function Xor3(a, b, c)
	local X = XOR
	local a0, b0, c0 = a % 256, b % 256, c % 256
	a, b, c = (a - a0) / 256, (b - b0) / 256, (c - c0) / 256
	local a1, b1, c1 = a % 256, b % 256, c % 256
	a, b, c = (a - a1) / 256, (b - b1) / 256, (c - c1) / 256
	local a2, b2, c2 = a % 256, b % 256, c % 256
	a, b, c = (a - a2) / 256, (b - b2) / 256, (c - c2) / 256
	return X[X[a0 * 256 + b0 + 1] * 256 + c0 + 1] + X[X[a1 * 256 + b1 + 1] * 256 + c1 + 1] * 256
		+ X[X[a2 * 256 + b2 + 1] * 256 + c2 + 1] * 65536 + X[X[a * 256 + b + 1] * 256 + c + 1] * 16777216
end

-- ch(e, f, g) = (e and f) + (not e and g): the two parts share no bit, so they add.
local function Ch(e, f, g)
	local A = AND
	local n = 4294967295 - e
	local e0, f0, g0, n0 = e % 256, f % 256, g % 256, n % 256
	e, f, g, n = (e - e0) / 256, (f - f0) / 256, (g - g0) / 256, (n - n0) / 256
	local e1, f1, g1, n1 = e % 256, f % 256, g % 256, n % 256
	e, f, g, n = (e - e1) / 256, (f - f1) / 256, (g - g1) / 256, (n - n1) / 256
	local e2, f2, g2, n2 = e % 256, f % 256, g % 256, n % 256
	e, f, g, n = (e - e2) / 256, (f - f2) / 256, (g - g2) / 256, (n - n2) / 256
	return A[e0 * 256 + f0 + 1] + A[n0 * 256 + g0 + 1] + (A[e1 * 256 + f1 + 1] + A[n1 * 256 + g1 + 1]) * 256
		+ (A[e2 * 256 + f2 + 1] + A[n2 * 256 + g2 + 1]) * 65536 + (A[e * 256 + f + 1] + A[n * 256 + g + 1]) * 16777216
end

-- maj(a, b, c) = (a and b) + (c and (a xor b)): the two parts share no bit, so they add.
local function Maj(a, b, c)
	local A, X = AND, XOR
	local a0, b0, c0 = a % 256, b % 256, c % 256
	a, b, c = (a - a0) / 256, (b - b0) / 256, (c - c0) / 256
	local a1, b1, c1 = a % 256, b % 256, c % 256
	a, b, c = (a - a1) / 256, (b - b1) / 256, (c - c1) / 256
	local a2, b2, c2 = a % 256, b % 256, c % 256
	a, b, c = (a - a2) / 256, (b - b2) / 256, (c - c2) / 256
	local i0, i1, i2, i3 = a0 * 256 + b0 + 1, a1 * 256 + b1 + 1, a2 * 256 + b2 + 1, a * 256 + b + 1
	return A[i0] + A[c0 * 256 + X[i0] + 1] + (A[i1] + A[c1 * 256 + X[i1] + 1]) * 256
		+ (A[i2] + A[c2 * 256 + X[i2] + 1]) * 65536 + (A[i3] + A[c * 256 + X[i3] + 1]) * 16777216
end

local W = {}
local function Chunk(H, s, at)
	for i = 1, 16 do
		local p = at + (i - 1) * 4
		local b1, b2, b3, b4 = s:byte(p, p + 3)
		W[i] = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
	end
	for i = 17, 64 do
		local x, y = W[i - 15], W[i - 2]
		local r7, r18, r17, r19 = x % 128, x % 262144, y % 131072, y % 524288
		local s0 = Xor3(r7 * 33554432 + (x - r7) / 128, r18 * 16384 + (x - r18) / 262144, (x - x % 8) / 8)
		local s1 = Xor3(r17 * 32768 + (y - r17) / 131072, r19 * 8192 + (y - r19) / 524288, (y - y % 1024) / 1024)
		W[i] = (W[i - 16] + s0 + W[i - 7] + s1) % 4294967296
	end
	local a, b, c, d, e, f, g, h = H[1], H[2], H[3], H[4], H[5], H[6], H[7], H[8]
	for i = 1, 64 do
		local r6, r11, r25 = e % 64, e % 2048, e % 33554432
		local S1 = Xor3(r6 * 67108864 + (e - r6) / 64, r11 * 2097152 + (e - r11) / 2048, r25 * 128 + (e - r25) / 33554432)
		local t1 = h + S1 + Ch(e, f, g) + K256[i] + W[i]
		local r2, r13, r22 = a % 4, a % 8192, a % 4194304
		local S0 = Xor3(r2 * 1073741824 + (a - r2) / 4, r13 * 524288 + (a - r13) / 8192, r22 * 1024 + (a - r22) / 4194304)
		local t2 = S0 + Maj(a, b, c)
		h, g, f = g, f, e
		e = (d + t1) % 4294967296
		d, c, b = c, b, a
		a = (t1 + t2) % 4294967296
	end
	H[1], H[2], H[3], H[4] = (H[1] + a) % 4294967296, (H[2] + b) % 4294967296, (H[3] + c) % 4294967296, (H[4] + d) % 4294967296
	H[5], H[6], H[7], H[8] = (H[5] + e) % 4294967296, (H[6] + f) % 4294967296, (H[7] + g) % 4294967296, (H[8] + h) % 4294967296
end

local function Word(v)
	return string.char(math.floor(v / 16777216) % 256, math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256)
end

-- Many blocks print the same text (a state that moves nothing of a role, or two roles that share a place), so each
-- text is hashed once.
local hashed = {}
function Dump.Sha256(text)
	if hashed[text] then return hashed[text] end
	Tables()
	local H = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
	local bits = #text * 8
	local s = text .. "\128" .. string.rep("\0", (55 - #text) % 64) .. Word(math.floor(bits / 4294967296)) .. Word(bits % 4294967296)
	for at = 1, #s, 64 do
		Chunk(H, s, at)
	end
	hashed[text] = string.format("%08x%08x%08x%08x%08x%08x%08x%08x", H[1], H[2], H[3], H[4], H[5], H[6], H[7], H[8])
	return hashed[text]
end

-- Text. Numbers print with ten significant digits, so a reordered sum that moves only the last bits of a double
-- does not count as a move; zero has one spelling, exponents drop leading zeros and a value halfway between two
-- ten-digit numbers rounds to the even one, so Windows and POSIX print the same text. Strings print quoted and number
-- keys in brackets, so true, "true", 1 and "1" print apart. Tables print with their keys sorted.
-- Halfway(v) -> the eleven significant digits of v when v is exactly halfway between two ten-digit numbers, else nil.
-- Such a value is a decimal of eleven digits ending in 5 that a double holds exactly, which %.17g prints whole. A value
-- only near one, such as the double nearest 1.0000000005, can print the same way after %.17g rounds it, so the decimal
-- must also be exact in binary (its digits a multiple of 5 to the power of its decimal places, and small enough) and
-- read back as the same double.
local function Halfway(v)
	local mantissa, exponent = string.format("%.17g", v < 0 and -v or v):match("^([%d%.]+)e?([%+%-]?%d*)$")
	if not mantissa then return nil end
	local whole, fraction = mantissa:match("^(%d*)%.?(%d*)$")
	local digits = (whole .. fraction):gsub("^0+", "")
	if #digits ~= 11 or digits:sub(11) ~= "5" then return nil end
	local places = #fraction - (tonumber(exponent) or 0)
	local n = tonumber(digits)
	if places > 0 then
		if places > 22 or n % 5 ^ places ~= 0 then return nil end
	elseif n * 5 ^ -places >= 2 ^ 53 then
		return nil
	end
	if tonumber(digits .. "e" .. -places) ~= (v < 0 and -v or v) then return nil end
	return digits
end

local function Num(v)
	if v ~= v then return "nan" end
	if v == math.huge then return "inf" end
	if v == -math.huge then return "-inf" end
	if v > -1e-9 and v < 1e-9 then return "0" end
	if Halfway(v) then
		-- glibc and macOS round a double exactly halfway between two ten-digit numbers to the even one (1539.5390625
		-- prints 1539.539062); the C runtime of the Windows Lua 5.1.5 rounds it away from zero (1539.539063), which moved
		-- 18 frozen blocks on Windows only. A step of about one unit in the last place toward the even neighbour leaves
		-- nothing to tie, so every runtime prints what glibc does.
		local digits = Halfway(v)
		v = v + (tonumber(digits:sub(10, 10)) % 2 == 0 and -1 or 1) * v * 2 ^ -52
	end
	return (string.format("%.10g", v):gsub("e([%+%-])0*(%d)", "e%1%2"))
end

local function Before(a, b)
	local ta, tb = type(a), type(b)
	if ta ~= tb then return ta < tb end
	if ta == "number" or ta == "string" then return a < b end
	return tostring(a) < tostring(b)
end

local function Ser(v, depth)
	local t = type(v)
	if t == "nil" then return "-" end
	if t == "number" then return Num(v) end
	if t == "string" then return string.format("%q", v) end
	if t == "boolean" then return v and "true" or "false" end
	if t ~= "table" then return t end
	depth = depth or 0
	if depth > 12 then return "{...}" end
	local keys, list = {}, true
	for k in pairs(v) do
		keys[#keys + 1] = k
	end
	for i = 1, #keys do
		list = list and v[i] ~= nil
	end
	local out = {}
	if list then
		for i = 1, #keys do
			out[i] = Ser(v[i], depth + 1)
		end
		return "[" .. table.concat(out, ",") .. "]"
	end
	table.sort(keys, Before)
	for i, k in ipairs(keys) do
		out[i] = (type(k) == "number" and "[" .. Num(k) .. "]" or tostring(k)) .. "=" .. Ser(v[k], depth + 1)
	end
	return "{" .. table.concat(out, ",") .. "}"
end

-- Every value of `values` that differs from `defaults`, as "path=value" lines; a key the defaults lack counts.
local function Diff(values, defaults, path, out)
	local keys = {}
	for k in pairs(values) do
		keys[#keys + 1] = k
	end
	table.sort(keys, Before)
	for _, k in ipairs(keys) do
		local v, d, at = values[k], nil, path .. "." .. tostring(k)
		if type(defaults) == "table" then d = defaults[k] end
		if type(v) == "table" and type(d) == "table" then
			Diff(v, d, at, out)
		elseif Ser(v) ~= Ser(d) then
			out[#out + 1] = at .. "=" .. Ser(v)
		end
	end
	return out
end

-- AddonText(env, read) -> read(), with the addon's table.concat spelling each number as Num does. The addon joins the
-- numbers of its action bar signature with table.concat, which prints fourteen digits, and the C runtime of the Windows
-- Lua 5.1.5 gets the fourteenth wrong near a half: it printed 5.5401662049862 for 5.54016620498614998, where glibc
-- prints 5.5401662049861, which moved 6 frozen blocks on Windows only. Addon code finds table through its environment,
-- so only the addon's join changes, and only while read runs; the numbers are spelled from their values, not
-- re-rounded from text.
local function AddonText(env, read)
	local concat, before = table.concat, rawget(env, "table")
	rawset(env, "table", setmetatable({
		concat = function(list, sep, i, j)
			i, j = i or 1, j or #list
			local out = {}
			for k = i, j do
				local v = list[k]
				out[k - i + 1] = type(v) == "number" and Num(v) or v
			end
			-- Explicit bounds keep a missing value an error, as the addon's own join makes it.
			return concat(out, sep, 1, j - i + 1)
		end,
	}, { __index = table }))
	local ok, text = pcall(read)
	rawset(env, "table", before)
	if not ok then error(text, 0) end
	return text
end

Dump.Num, Dump.Ser, Dump.Diff, Dump.AddonText = Num, Ser, Diff, AddonText

-- The Bundle section the Birg layout adds holds nothing for a role: no bundle applied or pending, and no mark.
local function BundleLine(profile)
	local section = profile and profile.Bundle
	if section == nil then return "bundle none" end
	if type(section) ~= "table" then return "bundle " .. Ser(section) end
	local marks = type(section.marks) == "table" and next(section.marks) ~= nil
	local applied, pending = section.applied, section.pending
	if (applied == nil or applied == "") and (pending == nil or pending == "") and not marks then return "bundle none" end
	return "bundle " .. Ser(section)
end

-- The matrix ---------------------------------------------------------------------------------------------------

local ROLES = { "DPS", "Tank", "Healer" }
-- Medallions first: it is the style a fresh profile boots with, so each boot switches style once.
local STYLES = { "medallions", "frames" }
Dump.ROLES, Dump.STYLES = ROLES, STYLES

-- docs/DEVELOPING.md's ten test screens Centred, and the two where Spread draws a wider canvas than Centred (wider
-- than 12:5; at 3440x1440 the two are the same canvas).
local SCREENS = {
	{ 1280, 720 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 1080 }, { 5120, 1440 },
	{ 3840, 2160 }, { 2383, 1540 }, { 3456, 2234 }, { 3840, 1080, "spread" }, { 5120, 1440, "spread" },
}
local function ScreenName(screen)
	return screen[1] .. "x" .. screen[2] .. (screen[3] == "spread" and "-spread" or "")
end
local byScreen = {}
for _, screen in ipairs(SCREENS) do
	byScreen[ScreenName(screen)] = screen
end
Dump.SCREENS, Dump.ScreenName = SCREENS, ScreenName

local function ParseScreen(name)
	local w, h, rest = name:match("^(%d+)x(%d+)(.*)$")
	if not w or (rest ~= "" and rest ~= "-spread") then return nil end
	return { tonumber(w), tonumber(h), rest == "-spread" and "spread" or nil }
end

-- The plain state runs on every screen. Each other state runs on 1920x1080, and the extra-bar kinds, whose sizes
-- and places differ by layout class, also on a 21:9 or 32:9 screen or the narrower-than-16:9 one. A boot costs
-- about a quarter of a second, almost all of it the fit search each role and style starts.
local ANCHOR = "1920x1080"

local function ExtraBars(K, class, kind)
	local L, bars = K.Setup.Layouts, K.Store.Module("ActionBars")
	bars.extraBarsApplied = kind
	for _, bar in ipairs({ "bar4", "bar5" }) do
		bars[bar] = L.ExtraBarsPreset(kind, class)
	end
	for _, bar in ipairs({ "bar1", "bar2" }) do
		bars[bar] = bars[bar] or {}
		for k, v in pairs(L.ExtraBarsMain(kind, class) or {}) do
			bars[bar][k] = v
		end
	end
end

local function Bars(K) return K.Store.Module("ActionBars") end
local function Crest(K) return K.Store.Module("Crest") end

-- Each state's settings, written over the defaults after login, and the screens it runs on. Light is what
-- Setup.Apply writes for the Light setup with the action bars chosen under Medallions (Core/Setup/Setup.lua, Apply).
-- Loose holds the switches that move one element each and cannot hide one another: the cooldown rows and the swing
-- timer detached from the HUD, combat text free of the lanes, and the third bar not yet finished. The data bars
-- dock under the action bars by default, so plain is the docked strip. Detached, detachedfives and light set the
-- slab switch alone, as a profile saved before the switch existed holds it (slabApplied "unset"); split and
-- splitfives hold the action bars as the module's own controls leave them (Controlled below): the slab detached,
-- after Three rows of five for splitfives, with slabApplied "detached" and each HUD style's own bar values.
local Controlled
local function Split(kind)
	return function(K, style)
		local bars = K.Store.Module("ActionBars")
		for key, value in pairs(Controlled(kind)[style]) do
			bars[key] = CoreEnv.DeepCopy(value)
		end
	end
end
local STATES = {
	{ name = "plain", set = function() end },
	{ name = "rows", screens = { ANCHOR, "5120x1440-spread" }, set = function(K, class) ExtraBars(K, class, "rows") end },
	{ name = "beside", screens = { ANCHOR, "3440x1440" }, set = function(K, class) ExtraBars(K, class, "beside") end },
	{ name = "fives", screens = { "2383x1540", "5120x1440-spread" }, set = function(K, class) ExtraBars(K, class, "fives") end },
	{ name = "detachedfives", set = function(K, class) Bars(K).slab = false Crest(K).placement = "free" ExtraBars(K, class, "fives") end },
	{ name = "detached", set = function(K) Bars(K).slab = false end },
	{ name = "split", set = function() end, style = Split("split") },
	{ name = "splitfives", set = function() end, style = Split("splitfives") },
	{ name = "light", set = function(K)
		K.Store.Module("Setup").light = true
		Bars(K).slab = false
		Crest(K).placement = "free"
		local look = K.Store.Module("Appearance")
		look.uiScaleGame, look.uiScale, look.uiScaleAuto = false, 1, false
		K.Scale.SetAuto(false)
		K.Scale.SetUserScale(1)
	end },
	{ name = "free", set = function(K) Crest(K).placement = "free" end },
	{ name = "freeminimal", screens = { "3440x1440" }, set = function(K) Crest(K).placement = "free" Crest(K).look = "minimal" end },
	{ name = "minimal", set = function(K) Crest(K).look = "minimal" end },
	{ name = "crestoff", set = function(K) Bars(K).crest = false end },
	{ name = "ring", set = function(K) K.Store.Module("Minimap").frame = "ring" end },
	{ name = "classic", set = function(K) K.Store.Module("Minimap").frame = "classic" end },
	{ name = "loose", set = function(K)
		K.Store.Module("Cooldowns").attached = false
		local meters = K.Store.Module("Meters")
		if type(meters.swing) == "table" then meters.swing.attached = false else meters.swing = false end
		K.Store.Module("CombatText").clearLanes = false
		Bars(K).bar3 = Bars(K).bar3 or {}
		Bars(K).bar3.finished = false
	end },
	{ name = "striprail", set = function(K) K.Store.Module("DataBars").strip.placement = "rail" end },
	{ name = "striptop", set = function(K) K.Store.Module("DataBars").strip.placement = "top" end },
	{ name = "readable", set = function(K) K.Options.Write("Readability", "preset", "Readable") end },
}
local byState = {}
for _, state in ipairs(STATES) do
	local names = state.screens or { ANCHOR }
	state.screens = {}
	if state.name == "plain" then
		state.screens = SCREENS
	else
		for i, name in ipairs(names) do
			state.screens[i] = assert(byScreen[name], name)
		end
	end
	byState[state.name] = state
end
Dump.STATES = STATES

-- Module defaults, read once from a boot of every addon, so the core blocks read the settings a player has.
local harvested
local function Defaults()
	if harvested then return harvested end
	local Suite = dofile("Tools/regression/suite_env.lua")
	local env, K = Suite.New(nil, 1920, 1080)
	assert(#env._errors == 0, "the suite boot raised: " .. tostring(env._errors[1]))
	local names, seen = {}, {}
	for _, element in ipairs(K.Setup.Layouts.ELEMENTS) do
		if not seen[element.module] then
			seen[element.module] = true
			names[#names + 1] = element.module
		end
	end
	names[#names + 1] = "Crest"
	harvested = {}
	for _, name in ipairs(names) do
		local defaults = K.Store.Defaults(name)
		if defaults then harvested[#harvested + 1] = { name = name, defaults = CoreEnv.DeepCopy(defaults) } end
	end
	return harvested
end

local function Errors(env, K, where)
	local count = K.ErrorCount and K.ErrorCount() or 0
	if #env._errors > 0 or count > 0 then
		error(where .. ": the addon raised " .. tostring(env._errors[1] or (count .. " errors")), 0)
	end
end

-- Controlled(kind) -> the ActionBars settings under each HUD style after the player's own controls, read once from a
-- boot of every addon at 1920x1080 with the module on: Three rows of five picked for splitfives, then Join bars 1
-- and 2 turned off, then the HUD style switched to Frames, which puts the bars' own values back (ns.ApplyJoin).
local controlled = {}
Controlled = function(kind)
	if controlled[kind] then return controlled[kind] end
	local Suite = dofile("Tools/regression/suite_env.lua")
	local env, K = Suite.New(nil, 1920, 1080)
	K.Modules.Enable("ActionBars")
	env.RunTimers()
	if kind == "splitfives" then
		K.Options.Write("ActionBars", "extraBarsLayout", "fives")
		env.RunTimers()
	end
	K.Options.Write("ActionBars", "slab", false)
	env.RunTimers()
	local out = {}
	for _, style in ipairs(STYLES) do
		K.Options.Write("HudStyle", "style", style)
		env.RunTimers()
		out[style] = CoreEnv.DeepCopy(K.Store.Module("ActionBars"))
	end
	Errors(env, K, kind)
	assert(out.medallions.slabApplied == "detached" and out.frames.slabApplied == "detached", kind .. ": the module detached the slab")
	assert(kind ~= "splitfives" or out.medallions.extraBarsApplied == "fives", kind .. ": the module applied Three rows of five")
	controlled[kind] = out
	return out
end

local function Boot(screen, state)
	local width, height = screen[1], screen[2]
	local edit = { saved = {}, active = 1 }
	local env, K = CoreEnv.New({ width = width, height = height, uiScale = 768 / 1080, size = "auto", fit = true,
		setup = function(e) EditModeFake.Install(e, edit) end })
	for _, entry in ipairs(Defaults()) do
		if not K.Store.Defaults(entry.name) then K.Store.RegisterDefaults(entry.name, CoreEnv.DeepCopy(entry.defaults)) end
	end
	CoreEnv.Boot(env)
	-- Blizzard's own essential and utility rows show, as when the Cooldowns module falls back to them, so the Edit
	-- Mode write places them too; the tracked counts stay Setup's own (no module counts them).
	K.Setup.EditMode.NativeRows(function(group) return group == "essential" or group == "utility" end)
	env._edit = edit
	local L = K.Setup.Layouts
	for _, element in ipairs(L.ELEMENTS) do
		K.Store.Module(element.module).enabled = true
	end
	if screen[3] then K.Options.Write("Layout", "arrangement", screen[3]) end
	local class = K.Scale.AspectClass(K.Scale.CanvasWidth(width, height), height)
	state.set(K, class)
	K.Callbacks.Fire("ModuleChanged")
	env.RunTimers()
	Errors(env, K, ScreenName(screen) .. " " .. state.name)
	return env, K
end

local function Lookup(node, path)
	for part in path:gmatch("[^%.]+") do
		if type(node) ~= "table" then return nil end
		node = node[part]
	end
	return node
end

-- A role's switches and settings, written as Setup.Apply's writeSettings (Core/Setup/Setup.lua) writes them on the
-- Light path: only over a registered default of the same type, the strip's menus only off the rail, and no key of a
-- bar the extra-bars preset owns (bar4 and bar5, and bar1 and bar2 under fives), so those bars keep what the state
-- wrote. A full Setup.Apply writes the owned bars too; the extra-bar states here hold the preset as the Light setup
-- leaves it. A value already in place is not written again.
local function RoleSettings(K, name)
	local L, Store = K.Setup.Layouts, K.Store
	local kind = Store.Module("ActionBars").extraBarsApplied
	local owned = {}
	if L.EXTRA_BAR_KINDS[kind] then
		local main = L.ExtraBarsMain(kind) ~= nil
		owned = { bar4 = true, bar5 = true, bar1 = main, bar2 = main }
	end
	for _, entry in ipairs(L.Settings(name)) do
		local bar = entry.module == "ActionBars" and entry.key:match("^(bar%d)%.")
		local default = Lookup(Store.Defaults(entry.module), entry.key)
		if not (bar and owned[bar]) and default ~= nil and type(default) == type(entry.value) then
			local value = entry.value
			if entry.module == "DataBars" and entry.key == "strip.menus" then
				value = value and Store.Module("DataBars").strip.placement ~= "rail"
			end
			if Ser(K.Options.Read(entry.module, entry.key)) ~= Ser(value) then K.Options.Write(entry.module, entry.key, value) end
		end
	end
end

local function Off(enabled)
	local out = {}
	for key, on in pairs(enabled) do
		if on == false then out[#out + 1] = key end
	end
	table.sort(out)
	return table.concat(out, ",")
end

-- What Setup.EditMode.Write places for a role, written into an empty Edit Mode (no saved layout, no stamp) as a
-- first Apply finds it: its answer, the summary state and notes, and every system it moved, in the layout's order.
-- The fake is emptied again after, so a later HUD style switch has no KstyleUI layout to restyle.
local STAMPS = "editModeRows"
local function EditModeLine(env, K, name)
	local edit, account = env._edit, K.Store.Account()
	edit.saved, edit.active, account[STAMPS] = {}, 1, nil
	local EditMode = K.Setup.EditMode
	local ok = EditMode.Write(name, K.Setup.Story(name, K.Setup.GuideLoaded()))
	local last = EditMode.Last()
	local placed = {}
	local layout = EditModeFake.Named(edit, "KstyleUI " .. name)
	for _, entry in ipairs(layout and layout.systems or {}) do
		if entry.isInDefaultPosition == false then placed[#placed + 1] = Ser(entry) end
	end
	edit.saved, edit.active, account[STAMPS] = {}, 1, nil
	return table.concat({ "editmode", tostring(ok), tostring(last.state), Ser(last.notes), table.concat(placed, ";") }, " ")
end

-- One role under one style on the booted screen.
local function ScreenBlock(env, K, name, style, screen)
	local L, Scale, Layout = K.Setup.Layouts, K.Scale, K.Layout
	local out = {}
	local class, band = Scale.Aspect(), Scale.Band()
	local rw, rh = Layout.RootSize()
	local width, height = screen[1], screen[2]
	local canvas = Scale.CanvasWidth(width, height)
	local profile = K.Store.Profile()
	local enabled = L.Enabled(name, profile)
	local applied = Scale.AppliedUserScale()
	local cap, fits = L.ScaleLimit(canvas, height, name, enabled, style)
	out[#out + 1] = table.concat({ "scale", Num(applied), Num(Scale.MaxUserScale()), Num(cap), tostring(fits(applied)), tostring(fits(1)),
		class, Num(band), Num(canvas), Num(rw), Num(rh), Scale.Arrangement() }, " ")
	for _, element in ipairs(L.ELEMENTS) do
		local key = element.key
		local place = L.Place(name, style, class, key, band)
		local rect = place and { L.Rect(element, place, rw, rh, style) }
		local styled, aspect = Ser(L.Style(name, key, style)), Ser(L.Aspect(class, style, name, key))
		out[#out + 1] = table.concat({ key,
			"style=" .. styled,
			"aspect=" .. (aspect == styled and "same" or aspect),
			"lift=" .. Num(L.BarLift(class, key, style)),
			"foot=" .. Ser({ L.Footprint(name, key, class, style, canvas, height) }),
			"inset=" .. Ser({ L.DisplayInsets(key, rh, place and place.anchor or "BOTTOM") }),
			"rect=" .. Ser(rect) }, " ")
	end
	out[#out + 1] = "write " .. Ser(L.Positions(name, "frames", class, band, style))
	out[#out + 1] = "story " .. Ser(L.Story(name, rh, true, rw, nil, nil, nil, nil, style)) .. " " .. Ser(L.Story(name, rh, false, rw, nil, nil, nil, nil, style))
	out[#out + 1] = "slot " .. Ser(L.Slot(name, rh))
	out[#out + 1] = table.concat({ "crest", Ser(L.CrestPlace(class, name)), L.CrestLook(), tostring(L.CrestFree()), Num(L.CrestSide()), Num(L.HubGap(class)),
		L.CrestKey(), tostring(L.MinimapCrest()), Num(L.CrestRise(class)) }, " ")
	out[#out + 1] = "bars " .. AddonText(env, function() return L.ActionBarSignature(style) end)
	out[#out + 1] = table.concat({ "strip", Ser(L.DataBarDock(name, class, style)), Ser(L.DataBarHeight(style)), Num(L.TopInset(style)), Ser(L.DataBarPosition(style)) }, " ")
	out[#out + 1] = table.concat({ "party", Num(L.PartyScale(canvas, height)), Ser({ L.RaidCard(name) }) }, " ")
	out[#out + 1] = "off " .. Off(enabled)
	out[#out + 1] = "lane " .. Num(K.Setup.EditMode.WarningLane())
	out[#out + 1] = BundleLine(profile)
	out[#out + 1] = EditModeLine(env, K, name)
	return table.concat(out, "\n") .. "\n"
end

-- What one role holds on every screen: its tables, and the answers it gives for each layout class.
local function RoleBlock(K, name, style, state)
	local L = K.Setup.Layouts
	local out = {}
	if state == "plain" then
		out[#out + 1] = "get " .. Ser(L.Get(name))
		out[#out + 1] = "settings " .. Ser(L.Settings(name))
		out[#out + 1] = "sizes " .. Ser(L.Sizes(name))
		out[#out + 1] = "keys " .. table.concat(L.StyleKeys(name, style), ",")
		out[#out + 1] = "label " .. tostring(L.Label(name)) .. " | " .. tostring(L.Note(name))
		out[#out + 1] = "trays " .. Ser(L.TrayMoves(name))
		local shown = {}
		for _, element in ipairs(L.ELEMENTS) do
			shown[#shown + 1] = element.key .. "=" .. Ser(L.Shown(name, element.key))
		end
		out[#out + 1] = "shown " .. table.concat(shown, ",")
	end
	local defaults = {}
	for _, element in ipairs(L.ELEMENTS) do
		local ok, position = pcall(L.Default, element.key)
		defaults[#defaults + 1] = element.key .. "=" .. (ok and Ser(position) or "error")
	end
	out[#out + 1] = "defaults " .. table.concat(defaults, ",")
	for _, class in ipairs(L.ASPECTS) do
		out[#out + 1] = table.concat({ class,
			"positions=" .. Ser(L.Positions(name, style, class)),
			"crest=" .. Ser(L.CrestPlace(class, name)),
			"group=" .. Ser({ L.MedallionsGroup(class) }),
			"hub=" .. Num(L.HubGap(class)),
			"consumables=" .. Ser({ L.ConsumableGrid(class, style) }),
			"rows=" .. Ser(L.ExtraBarsPreset("rows", class)),
			"fives=" .. Ser(L.ExtraBarsPreset("fives", class)) }, " ")
	end
	return table.concat(out, "\n") .. "\n"
end

local function Id(role, style, screen, state)
	return role .. " " .. style .. " " .. screen .. " " .. state
end
Dump.Id = Id

-- Core blocks of one state on one screen, in matrix order. want(id) picks blocks; nil takes every one.
local function Core(state, screen, want, out)
	local screenName = ScreenName(screen)
	local any = not want
	for _, style in ipairs(STYLES) do
		for _, role in ipairs(ROLES) do
			any = any or want(Id(role, style, screenName, state.name)) or screenName == ANCHOR and want(Id(role, style, "*", state.name))
		end
	end
	if not any then return out end
	local env, K = Boot(screen, state)
	for _, style in ipairs(STYLES) do
		K.Options.Write("HudStyle", "style", style)
		env.RunTimers()
		if state.style then
			state.style(K, style)
			K.Callbacks.Fire("ModuleChanged")
			env.RunTimers()
		end
		for _, role in ipairs(ROLES) do
			RoleSettings(K, role)
			K.Options.Write("Layout", "preset", role)
			env.RunTimers()
			local id = Id(role, style, screenName, state.name)
			if not want or want(id) then out[#out + 1] = { id = id, text = ScreenBlock(env, K, role, style, screen) } end
			id = Id(role, style, "*", state.name)
			if screenName == ANCHOR and (not want or want(id)) then out[#out + 1] = { id = id, text = RoleBlock(K, role, style, state.name) } end
			Errors(env, K, id)
		end
	end
	collectgarbage()
	return out
end

-- Applied blocks ----------------------------------------------------------------------------------------------

-- The setup window's choice. The Light card is picked as a player picks it: Setup.PickLight turns every module off,
-- and Action Bars is chosen. Before that Apply, a module left unchosen gets a setting the DPS layout writes and a
-- saved place of its own, so the block shows the Light setup leaves both alone.
local function Choice(K, role, style)
	if role == "Light" then
		local height = K.Options.Read("GroupFrames", "party.height")
		K.Options.Write("GroupFrames", "party.height", height + 7)
		K.Layout.Save("groupframes.party", { anchor = "LEFT", x = 41, y = 63 })
		K.Setup.PickLight(true)
		local choice = K.Setup.Choice()
		assert(choice.light and choice.modules.GroupFrames == false, "Setup.PickLight picks the Light card with every module off")
		choice.modules.ActionBars = true
		choice.hudStyle = style
		return choice
	end
	local choice = K.Setup.NewChoice()
	choice.layout = role
	choice.hudStyle = style
	return choice
end

local function AppliedBlock(env, K, edit, rects)
	local Scale, Layout, Store = K.Scale, K.Layout, K.Store
	local out = {}
	local rw, rh = Layout.RootSize()
	out[#out + 1] = table.concat({ "scale", Num(Scale.AppliedUserScale()), Num(Scale.MaxUserScale()), Scale.Aspect(), Num(Scale.Band()), Num(rw), Num(rh),
		Scale.Arrangement(), tostring(Scale.IsAuto()) }, " ")
	local keys = {}
	for _, element in ipairs(Layout.Elements()) do
		keys[#keys + 1] = element.key
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		local line = key .. " " .. Ser(Layout.Get(key))
		if rects then line = line .. " rect=" .. Ser({ Layout.Rect(key) }) end
		out[#out + 1] = line
	end
	out[#out + 1] = "saved " .. Ser(Store.Layout())
	local profile = Store.Profile()
	local sections = {}
	for section in pairs(profile) do
		if section ~= "Bundle" then sections[#sections + 1] = section end
	end
	table.sort(sections)
	for _, section in ipairs(sections) do
		local values = profile[section]
		local lines = type(values) == "table" and Diff(values, Store.Defaults(section), section, {}) or { section .. "=" .. Ser(values) }
		for _, line in ipairs(lines) do
			out[#out + 1] = "profile " .. line
		end
	end
	out[#out + 1] = BundleLine(profile)
	out[#out + 1] = "lane " .. Num(K.Setup.EditMode.WarningLane())
	out[#out + 1] = "editmode " .. tostring(edit.active) .. " " .. Ser(edit.saved)
	return table.concat(out, "\n") .. "\n"
end

-- Applied(cases, rects) -> blocks. Each case is { role, style, screen, size, switch, fresh }; cases that share a
-- screen and size run in order in one boot, as a player who opens the setup again would, unless fresh is set: that
-- case boots anew, as a first setup. A case with switch set does not apply: it switches the HUD style to its style
-- over what the case before it left, as a player who changes the HUD style after setup would, and its block's state
-- is "switched".
function Dump.Applied(cases, rects)
	local Suite = dofile("Tools/regression/suite_env.lua")
	-- run holds the boot in use, so the one before it can be collected before the next boots.
	local out, run, at = {}, {}, nil
	for _, case in ipairs(cases) do
		local screen, size = case.screen, case.size or "auto"
		local where = ScreenName(screen) .. (size == "auto" and "" or "@" .. Num(size))
		if where ~= at or case.fresh then
			run.env, run.K, run.edit = nil, nil, nil
			collectgarbage()
			at, run.edit = where, { saved = {}, active = 1 }
			run.env, run.K = Suite.New(nil, screen[1], screen[2], function(e) EditModeFake.Install(e, run.edit) end)
			if screen[3] then run.K.Options.Write("Layout", "arrangement", screen[3]) end
			if size ~= "auto" then
				run.K.Options.Write("Appearance", "uiScaleAuto", false)
				run.K.Options.Write("Appearance", "uiScale", size)
			end
			run.env.RunTimers()
			Errors(run.env, run.K, where)
		end
		local env, K, edit = run.env, run.K, run.edit
		local id = Id(case.role, case.style, where, case.switch and "switched" or "applied")
		if case.switch then
			assert(K.Store.Module("Layout").preset == (case.role == "Light" and "DPS" or case.role), id .. ": the case before it applied another layout")
			K.Options.Write("HudStyle", "style", case.style)
		else
			assert(K.Setup.Apply(Choice(K, case.role, case.style)), id .. ": Setup.Apply refused the choice")
		end
		env.RunTimers()
		Errors(env, K, id)
		out[#out + 1] = { id = id, text = AppliedBlock(env, K, edit, rects) }
		-- Each Apply leaves hundreds of megabytes to collect.
		if rects then collectgarbage() end
	end
	run.env, run.K, run.edit = nil, nil, nil
	collectgarbage()
	return out
end

-- The applied blocks test-layout-roles-frozen-applied.lua keeps, at 1920x1080, so the live K.Layout path runs for
-- every layout under both styles. Each layout boots anew and is applied, then the HUD style is switched: DPS applied
-- under Medallions, then Frames; Tank applied under Frames, then Medallions; Healer applied under Medallions, then
-- Frames; the Light setup (the DPS layout) applied under Medallions, then Frames. DPS has blocks of its own because
-- Setup.Apply treats Light apart: it filters Light's position and setting writes, holds the size at 100% and skips
-- the Edit Mode write. A Setup.Apply with every module chosen costs about two CPU seconds and a style switch about
-- half of one, so these run in a file of their own; the core blocks hold the Edit Mode write for every layout, style
-- and screen, and the state proof (--applied) has every other applied case.
local CI_APPLIED = {
	{ role = "DPS", style = "medallions", fresh = true }, { role = "DPS", style = "frames", switch = true },
	{ role = "Tank", style = "frames", fresh = true }, { role = "Tank", style = "medallions", switch = true },
	{ role = "Healer", style = "medallions", fresh = true }, { role = "Healer", style = "frames", switch = true },
	{ role = "Light", style = "medallions", fresh = true }, { role = "Light", style = "frames", switch = true },
}
for _, case in ipairs(CI_APPLIED) do
	case.screen = byScreen[ANCHOR]
end

-- The state proof's cases: every role and Light under both styles, on every screen, at Auto and 16/19. Each case
-- boots anew, as a first setup, so its block is the same whichever filter picks it, and --block prints it alike.
function Dump.StateCases(filter)
	filter = filter or {}
	local out = {}
	for _, screen in ipairs(SCREENS) do
		for _, size in ipairs({ "auto", 16 / 19 }) do
			for _, role in ipairs({ "DPS", "Tank", "Healer", "Light" }) do
				for _, style in ipairs(STYLES) do
					local keep = (not filter.screen or filter.screen == ScreenName(screen)) and (not filter.size or filter.size == size)
						and (not filter.role or filter.role == role) and (not filter.style or filter.style == style)
					if keep then out[#out + 1] = { role = role, style = style, screen = screen, size = size, fresh = true } end
				end
			end
		end
	end
	return out
end

-- Frozen(want) -> every block the fixture holds, in fixture order: the core blocks, then the applied ones.
function Dump.Frozen(want)
	local out = {}
	for _, state in ipairs(STATES) do
		for _, screen in ipairs(state.screens) do
			Core(state, screen, want, out)
		end
	end
	local any = not want
	for _, case in ipairs(CI_APPLIED) do
		any = any or want(Id(case.role, case.style, ScreenName(case.screen), case.switch and "switched" or "applied"))
	end
	if any then
		-- Each applied block follows the ones before it, so the whole sequence runs for any of them.
		for _, block in ipairs(Dump.Applied(CI_APPLIED, true)) do
			if not want or want(block.id) then out[#out + 1] = block end
		end
	end
	return out
end

-- Block(id) -> the text of one block, core, applied or switched, or nil and why. An applied block the frozen test
-- does not keep runs alone in its own boot; a switched block exists only in the frozen test's sequence.
function Dump.Block(id)
	local role, style, screen, state = id:match("^(%S+) (%S+) (%S+) (%S+)$")
	if not role then return nil, "a block is \"<role> <style> <screen> <state>\", got " .. id end
	if state == "applied" or state == "switched" then
		local wanted = function(other) return other == id end
		for _, block in ipairs(Dump.Frozen(wanted)) do
			if block.id == id then return block.text end
		end
		if state == "switched" then return nil, "no such block: " .. id end
		-- Only a case the state proof can make: a mistyped role, style or size would otherwise run another case.
		if role ~= "DPS" and role ~= "Tank" and role ~= "Healer" and role ~= "Light" then return nil, "the role is DPS, Tank, Healer or Light, got " .. role end
		if style ~= "frames" and style ~= "medallions" then return nil, "the style is frames or medallions, got " .. style end
		local size = screen:match("@(.+)$")
		if size and size ~= Num(16 / 19) then return nil, "the size is @" .. Num(16 / 19) .. " (16/19) or none for Auto, got @" .. size end
		local parsed = ParseScreen((screen:gsub("@.*$", "")))
		if not parsed then return nil, "unknown screen " .. screen end
		local blocks = Dump.Applied({ { role = role, style = style, screen = parsed, size = size and 16 / 19 or "auto" } }, true)
		return blocks[1].text
	end
	if not byState[state] then return nil, "unknown state " .. state end
	local blocks = Dump.Frozen(function(other) return other == id end)
	if blocks[1] then return blocks[1].text end
	return nil, "no such block: " .. id
end

-- Fixture -----------------------------------------------------------------------------------------------------

Dump.FIXTURE = "Tools/regression/fixtures/roles-frozen.tsv"
local HEADER = "role\tstyle\tscreen\tstate\tsha256"

function Dump.Sums(blocks)
	local lines = { HEADER }
	for _, block in ipairs(blocks) do
		lines[#lines + 1] = block.id:gsub(" ", "\t") .. "\t" .. Dump.Sha256(block.text)
	end
	return table.concat(lines, "\n") .. "\n"
end

-- ReadFixture() -> { ids in order, sums by id }, or nil and why.
function Dump.ReadFixture(path)
	local handle = io.open(path or Dump.FIXTURE, "rb")
	if not handle then return nil, "missing " .. (path or Dump.FIXTURE) end
	local text = handle:read("*a")
	handle:close()
	local order, sums = {}, {}
	local first = true
	for line in text:gmatch("[^\n]+") do
		line = line:gsub("\r$", "")
		if first then
			if line ~= HEADER then return nil, "the fixture's first line must be the header: " .. HEADER end
			first = false
		else
			local role, style, screen, state, sum = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t(%x+)$")
			if not role or #sum ~= 64 then return nil, "a fixture line is role, style, screen, state and a SHA-256: " .. line end
			local id = Id(role, style, screen, state)
			if sums[id] then return nil, "the fixture lists a block twice: " .. id end
			order[#order + 1], sums[id] = id, sum
		end
	end
	return { order = order, sums = sums }
end

-- Kind(id) -> "applied" for an applied or switched block, else "core".
function Dump.Kind(id)
	local state = id:match("(%S+)$")
	return (state == "applied" or state == "switched") and "applied" or "core"
end

-- Check(kind) -> the number of blocks of that kind, each made once and matching the fixture; else it raises, naming
-- every block that differs, went missing or is new.
function Dump.Check(kind)
	local fixture, why = Dump.ReadFixture()
	assert(fixture, tostring(why) .. "; write it on origin/staging with lua5.1 Tools/regression/birg_dump.lua --write")
	local blocks = Dump.Frozen(function(id) return Dump.Kind(id) == kind end)
	local seen, moved, extra, missing, wanted = {}, {}, {}, {}, 0
	for _, block in ipairs(blocks) do
		assert(not seen[block.id], "birg_dump.lua made a block twice: " .. block.id)
		seen[block.id] = true
		local want = fixture.sums[block.id]
		if not want then
			extra[#extra + 1] = block.id
		elseif Dump.Sha256(block.text) ~= want then
			moved[#moved + 1] = block.id
		end
	end
	for _, id in ipairs(fixture.order) do
		if Dump.Kind(id) == kind then
			wanted = wanted + 1
			if not seen[id] then missing[#missing + 1] = id end
		end
	end
	if #moved + #extra + #missing > 0 then
		local lines = { "the role layouts changed from fixtures/roles-frozen.tsv:" }
		if #moved > 0 then lines[#lines + 1] = #moved .. " of " .. wanted .. " " .. kind .. " blocks differ: " .. table.concat(moved, "; ") end
		if #missing > 0 then lines[#lines + 1] = #missing .. " blocks are gone: " .. table.concat(missing, "; ") end
		if #extra > 0 then lines[#lines + 1] = #extra .. " blocks are new: " .. table.concat(extra, "; ") end
		lines[#lines + 1] = "See what moved: lua5.1 Tools/regression/birg_dump.lua --block \"" .. (moved[1] or missing[1] or extra[1])
			.. "\" here and in an export of origin/staging, then diff the two. Existing layouts must not change (the Birg brief,"
			.. " Decision 7); rewrite the fixture (--write) only for a role change the pull request explains."
		error(table.concat(lines, "\n"), 0)
	end
	assert(#blocks == wanted, "every fixture block was made once")
	return #blocks
end

-- Command line ------------------------------------------------------------------------------------------------

local function Main(args)
	local mode, options = "text", {}
	local i = 1
	while i <= #args do
		local a = args[i]
		if a == "--block" or a == "--screen" or a == "--size" or a == "--role" or a == "--style" then
			if args[i + 1] == nil then
				io.stderr:write("birg_dump.lua: " .. a .. " needs a value\n")
				os.exit(2)
			end
			options[a:sub(3)] = args[i + 1]
			i = i + 1
		elseif a == "--sums" or a == "--write" or a == "--applied" then
			mode = a:sub(3)
		else
			io.stderr:write("birg_dump.lua: unknown argument " .. a .. "\n")
			os.exit(2)
		end
		i = i + 1
	end
	if options.block then
		local text, why = Dump.Block(options.block)
		if not text then
			io.stderr:write("birg_dump.lua: " .. why .. "\n")
			os.exit(2)
		end
		io.write(text)
		return
	end
	if mode == "applied" then
		-- A filter must name a case the matrix has, so a mistyped filter repeated on both trees cannot diff two empty
		-- dumps clean.
		local function Refuse(why)
			io.stderr:write("birg_dump.lua: " .. why .. "\n")
			os.exit(2)
		end
		local size = options.size
		if size == "16/19" then
			size = 16 / 19
		elseif size ~= nil and size ~= "auto" then
			Refuse("--size is auto or 16/19, got " .. size)
		end
		if options.screen and not byScreen[options.screen] then Refuse("--screen is one of the test screens (WxH or WxH-spread), got " .. options.screen) end
		local roles = { DPS = true, Tank = true, Healer = true, Light = true }
		if options.role and not roles[options.role] then Refuse("--role is DPS, Tank, Healer or Light, got " .. options.role) end
		if options.style and options.style ~= "frames" and options.style ~= "medallions" then Refuse("--style is frames or medallions, got " .. options.style) end
		local cases = Dump.StateCases({ screen = options.screen, size = size, role = options.role, style = options.style })
		if #cases == 0 then Refuse("the filters match no case") end
		for _, block in ipairs(Dump.Applied(cases, true)) do
			io.write("== " .. block.id .. "\n" .. block.text)
		end
		return
	end
	local blocks = Dump.Frozen()
	if mode == "sums" then
		io.write(Dump.Sums(blocks))
	elseif mode == "write" then
		local handle = assert(io.open(Dump.FIXTURE, "wb"))
		handle:write(Dump.Sums(blocks))
		handle:close()
		print("wrote " .. #blocks .. " blocks to " .. Dump.FIXTURE)
	else
		for _, block in ipairs(blocks) do
			io.write("== " .. block.id .. "\n" .. block.text)
		end
	end
end

if arg and type(arg[0]) == "string" and arg[0]:match("birg_dump%.lua$") then
	Main(arg)
end

return Dump
