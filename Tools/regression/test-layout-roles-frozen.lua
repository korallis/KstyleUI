-- test-layout-roles-frozen.lua: the DPS, Tank and Healer layouts resolve exactly as fixtures/roles-frozen.tsv recorded them on origin/staging before the Birg layout was built, block by block (birg_dump.lua's core blocks: every Setup.Layouts answer and the Edit Mode write, for every layout, style, screen and state), so a change made for Birg that moves a role fails here and names every block it moved; test-layout-roles-frozen-applied.lua holds the blocks made through Setup.Apply.
local Dump = dofile("Tools/regression/birg_dump.lua")

-- The hash: FIPS 180-4's examples and the padding edges (a message of 55, 56, 64 and 119 bytes), checked with shasum.
local KNOWN = {
	{ "", "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" },
	{ "abc", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" },
	{ "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq", "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1" },
	{ string.rep("a", 55), "9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318" },
	{ string.rep("a", 56), "b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a" },
	{ string.rep("a", 64), "ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb" },
	{ string.rep("a", 119), "31eba51c313a5c08226adf18d4a359cfdfd8d2e816b13f4af952f7ea6584dcfb" },
}
for _, case in ipairs(KNOWN) do
	local got = Dump.Sha256(case[1])
	assert(got == case[2], "SHA-256 of a " .. #case[1] .. "-byte message: expected " .. case[2] .. ", got " .. got)
	assert(Dump.Sha256(case[1]) == case[2], "a text hashed again gives the same sum")
end

-- The text every platform prints alike: one zero, ten significant digits, no padded exponent.
assert(Dump.Num(-0) == "0" and Dump.Num(1e-12) == "0", "zero has one spelling")
assert(Dump.Num(1 / 3) == "0.3333333333", "ten significant digits, got " .. Dump.Num(1 / 3))
assert(Dump.Num(2.5e21) == "2.5e+21" and Dump.Num(-4e-7) == "-4e-7", "exponents drop leading zeros, got " .. Dump.Num(2.5e21) .. " and " .. Dump.Num(-4e-7))
assert(Dump.Num(math.huge) == "inf" and Dump.Num(0 / 0) == "nan", "infinity and NaN have one spelling")
-- A value exactly halfway between two ten-digit numbers rounds to the even one on every runtime: Windows' C runtime
-- printed 1539.539063 for 1539.5390625, where glibc and macOS print 1539.539062.
for _, case in ipairs({ { 1539.5390625, "1539.539062" }, { -1539.5390625, "-1539.539062" }, { 1234567890.5, "1234567890" },
	{ 1234567891.5, "1234567892" }, { -1234567891.5, "-1234567892" }, { 0.0001234567890625, "0.0001234567891" },
	{ 1539.5390626, "1539.539063" }, { 1539.539062499, "1539.539062" }, { 1.0000000005, "1.000000001" }, { -1.0000000005, "-1.000000001" },
	{ 2.0000000005, "2.000000001" }, { 12345678905, "1.23456789e+10" }, { 12345678915, "1.234567892e+10" } }) do
	assert(Dump.Num(case[1]) == case[2], "a value halfway between two ten-digit numbers rounds to the even one: "
		.. string.format("%.17g", case[1]) .. " printed " .. Dump.Num(case[1]) .. ", not " .. case[2])
end
-- The addon's own joins of numbers print as Num prints them while the dump reads them, and only then.
local addonEnv = setmetatable({}, { __index = _G })
local join = setfenv(function(list) return table.concat(list, "/") end, addonEnv)
local joined = Dump.AddonText(addonEnv, function() return join({ 10, "HORIZONTAL", 46.537396121884, 5.54016620498614998, 1539.5390625, "off" }) end)
assert(joined == "10/HORIZONTAL/46.53739612/5.540166205/1539.539062/off", "the addon's join prints numbers as Num does, got " .. joined)
assert(rawget(addonEnv, "table") == nil and join({ 1.5, 2 }) == "1.5/2", "the addon's table is its own again once the dump has read")
assert(not pcall(Dump.AddonText, addonEnv, function() return join({ 1, nil, 3 }) end), "a missing value in the addon's join is still an error")
assert(not pcall(Dump.AddonText, addonEnv, function() error("boom") end) and rawget(addonEnv, "table") == nil,
	"a failing read raises and still gives the addon its table back")
assert(Dump.Ser({ b = 1, a = { 2, 3 }, [1] = false }) == "{[1]=false,a=[2,3],b=1}", "tables print with sorted keys and lists in order, got " .. Dump.Ser({ b = 1, a = { 2, 3 }, [1] = false }))
assert(table.concat(Dump.Diff({ a = false, b = 2, c = { d = 1, e = 4 } }, { a = false, b = 3, c = { d = 1 } }, "S", {}), " ") == "S.b=2 S.c.e=4",
	"a profile prints only what differs from its defaults, a false default included")
-- A value that changes type changes the text: a role setting written as "true" where its default is true is skipped
-- by Setup.Apply, so the two must not print alike.
assert(Dump.Ser(true) ~= Dump.Ser("true") and Dump.Ser(1) ~= Dump.Ser("1") and Dump.Ser({ [1] = 0, x = 0 }) ~= Dump.Ser({ ["1"] = 0, x = 0 }),
	"a boolean, a number and a number key print apart from the same text as a string")
assert(Dump.Ser("a\"b\nc") == "\"a\\\"b\\\nc\"", "a string prints quoted and escaped, got " .. Dump.Ser("a\"b\nc"))
assert(table.concat(Dump.Diff({ a = "true", b = 1 }, { a = true, b = "1" }, "S", {}), " ") == "S.a=\"true\" S.b=1", "a value of another type differs from its default")
assert(Dump.Kind("Tank frames 1920x1080 applied") == "applied" and Dump.Kind("Tank medallions 1920x1080 switched") == "applied"
	and Dump.Kind("Tank frames * plain") == "core", "applied and switched blocks belong to the applied test")

local count = Dump.Check("core")
print("roles frozen: " .. count .. " core blocks of DPS, Tank and Healer match fixtures/roles-frozen.tsv")
