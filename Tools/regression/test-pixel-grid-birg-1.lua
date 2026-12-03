-- test-pixel-grid-birg-1.lua: part 1 of 5 of the Birg reference's pixel grid: hud_reference with the Birg layout, at the audit's seven screens and its three reference screens, puts no region KstyleUI makes off whole physical pixels more often per file than pixel_allow.tsv already allows hud_reference at that screen; Birg adds no row. Parts 2 to 5 run the rest of the screens through this file.
local Audit = dofile("Tools/regression/pixel_audit_lib.lua")

local PART, PARTS = rawget(_G, "PIXEL_BIRG_PART") or 1, 5
local screens = {}
for _, screen in ipairs(Audit.SCREENS) do screens[#screens + 1] = screen end
for _, screen in ipairs(Audit.REFERENCE_SCREENS) do screens[#screens + 1] = screen end
assert(#screens == 10, "the Birg audit runs ten screens, got " .. #screens)

local allow, problems, judged, offenders, ran = Audit.LoadAllow(), {}, 0, 0, 0
for i, screen in ipairs(screens) do
	if (i - 1) % PARTS + 1 == PART then
		-- Judged under hud_reference's own key, so Birg is held to the allowances the roles already carry there.
		local job = { scene = "hud_reference", screen = screen }
		local list, seen = Audit.Reference(screen, "Birg")
		local counts = {}
		for _, o in ipairs(list) do counts[o.file] = (counts[o.file] or 0) + 1 end
		judged, offenders, ran = judged + seen, offenders + #list, ran + 1
		for _, problem in ipairs(Audit.Judge(job, counts, list, allow)) do
			-- A file under its allowance is fine for Birg: the line belongs to the role reference, which Judge lowers.
			if not problem:find(" now has ", 1, true) then problems[#problems + 1] = "Birg " .. problem end
		end
		collectgarbage("collect")
	end
end

assert(ran > 0, "part " .. PART .. " runs screens")
assert(#problems == 0, table.concat(problems, "\n"))
print(string.format("pixel grid Birg part %d: %d screens, %d regions judged, %d off the grid, all inside hud_reference's allowances", PART, ran, judged, offenders))
