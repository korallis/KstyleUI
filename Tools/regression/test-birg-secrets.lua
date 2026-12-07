-- test-birg-secrets.lua: the files the Birg steps add or edit branch on no secret: the secret lint, with every source the Birg files read whose Forever documentation marks its returns secret, finds nothing in a new Birg file and no more in an edited one than fixtures/birg-secret-baseline.txt counted on origin/staging before the first Birg change.
local Birg = dofile("Tools/regression/birg_lib.lua")
local Lint = dofile("Tools/regression/secret_lint.lua")

local baseline = Birg.ReadSecretBaseline()

-- The lint is live: an unguarded comparison on a Birg source is a finding, and a new file may hold none.
local probe = "local p = UnitPowerPercent(\"player\")\nif p > 50 then return end\n"
assert(#Lint(probe, Birg.SECRET_SOURCES) > 0, "the lint flags a comparison on UnitPowerPercent")
assert(#Birg.SecretExcess("KstyleUI_ActionBars/SlabPower.lua", probe, baseline) > 0, "a new Birg file may hold no finding")

-- Every file the Birg work touches is in the tree, the new ones included, so none is skipped.
for _, file in ipairs(Birg.SECRET_FILES) do
	local handle = io.open(file, "rb")
	assert(handle, "the Birg file " .. file .. " is in the tree")
	handle:close()
end

local excess = Birg.SecretCheck(baseline)
assert(#excess == 0, "the Birg files branch on a secret beyond the baseline:\n" .. table.concat(excess, "\n"))
print("birg secrets ok: " .. #Birg.SECRET_FILES .. " files, " .. #Birg.SECRET_SOURCES .. " further sources")
