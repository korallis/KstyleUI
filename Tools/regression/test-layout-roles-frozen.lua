-- test-layout-roles-frozen.lua: the DPS, Tank and Healer layouts and the Light setup resolve exactly as fixtures/roles-frozen.tsv recorded them on origin/staging before the Birg layout was built, block by block (birg_dump.lua), so a change made for Birg that moves a role fails here and names every block it moved.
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
end

-- The text every platform prints alike: one zero, ten significant digits, no padded exponent.
assert(Dump.Num(-0) == "0" and Dump.Num(1e-12) == "0", "zero has one spelling")
assert(Dump.Num(1 / 3) == "0.3333333333", "ten significant digits, got " .. Dump.Num(1 / 3))
assert(Dump.Num(2.5e21) == "2.5e+21" and Dump.Num(-4e-7) == "-4e-7", "exponents drop leading zeros, got " .. Dump.Num(2.5e21) .. " and " .. Dump.Num(-4e-7))
assert(Dump.Num(math.huge) == "inf" and Dump.Num(0 / 0) == "nan", "infinity and NaN have one spelling")
assert(Dump.Ser({ b = 1, a = { 2, 3 }, [1] = false }) == "{1=false,a=[2,3],b=1}", "tables print with sorted keys and lists in order, got " .. Dump.Ser({ b = 1, a = { 2, 3 }, [1] = false }))
assert(table.concat(Dump.Diff({ a = false, b = 2, c = { d = 1, e = 4 } }, { a = false, b = 3, c = { d = 1 } }, "S", {}), " ") == "S.b=2 S.c.e=4",
	"a profile prints only what differs from its defaults, a false default included")

local fixture, why = Dump.ReadFixture()
assert(fixture, tostring(why) .. "; write it on origin/staging with lua5.1 Tools/regression/birg_dump.lua --write")

local blocks = Dump.Frozen()
local seen, moved, extra = {}, {}, {}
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
local missing = {}
for _, id in ipairs(fixture.order) do
	if not seen[id] then missing[#missing + 1] = id end
end

if #moved + #extra + #missing > 0 then
	local lines = { "the role layouts changed from fixtures/roles-frozen.tsv:" }
	if #moved > 0 then lines[#lines + 1] = #moved .. " of " .. #fixture.order .. " blocks differ: " .. table.concat(moved, "; ") end
	if #missing > 0 then lines[#lines + 1] = #missing .. " blocks are gone: " .. table.concat(missing, "; ") end
	if #extra > 0 then lines[#lines + 1] = #extra .. " blocks are new: " .. table.concat(extra, "; ") end
	lines[#lines + 1] = "See what moved: lua5.1 Tools/regression/birg_dump.lua --block \"" .. (moved[1] or missing[1] or extra[1])
		.. "\" here and in an export of origin/staging, then diff the two. Existing layouts must not change (the Birg brief,"
		.. " Decision 7); rewrite the fixture (--write) only for a role change the pull request explains."
	error(table.concat(lines, "\n"), 0)
end

assert(#blocks == #fixture.order, "every fixture block was made once")
print("roles frozen: " .. #blocks .. " blocks of DPS, Tank, Healer and Light match fixtures/roles-frozen.tsv")
