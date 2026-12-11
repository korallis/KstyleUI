-- test-birg-switch.lua: picking Birg and leaving it gives every other layout back whole: DPS, then Birg, then DPS (and the same for Tank) leaves the profile, the saved positions, every element's rect, every shown frame and region under each element as drawn, part by part (birg_lib.lua, Birg.Drawn; an element of a module that is off counts its shown regions alone), and the Edit Mode layouts as DPS alone left them (Birg's own Edit Mode layout aside, which leaving Birg keeps as Birg left it); a deliberate protected call in combat is recorded, as the game blocks it, and the journeys touch nothing protected; every row of the bundle passes its skip checks with every module loaded; Profiles.FromPreset("Birg") under Frames ends on Medallions with the bundle worn. Its twins run the rest through this file, each inside its CPU budget: -healer-light (Healer; and Light, which arranges only the action bars and keeps Edit Mode, so Birg in between must leave what DPS in between leaves, and leaving Birg for Light leaves the active and saved Edit Mode layouts as Birg left them), -combat and -combat-healer-light (the same journeys picked in combat, and a restyle queued in combat under Birg or the first role, which must write nothing into that layout once the other is picked).
local Suite = dofile("Tools/regression/suite_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local Birg = dofile("Tools/regression/birg_lib.lua")

local RUN = rawget(_G, "BIRG_SWITCH") or { layouts = { "DPS", "Tank" }, combat = false, profile = true }
-- The fewest drawn parts a layout shows here: Light, the action bars alone, draws 1122, a full preset 1523.
local PARTS = 1000
local edit = { saved = {}, active = 1 }
-- The test never reads the frames' call records, which alone would run to gigabytes over the Applies.
local env, K = Suite.New(nil, 1920, 1080, function(e)
	e.SetQuiet(true)
	e.SetCallLog(false)
	EditModeFake.Install(e, edit)
end)
local Setup, Bundle = K.Setup, K.Setup.Bundle

local function NoErrors(where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": the addon raised " .. tostring(env._errors[1]))
end
NoErrors("boot")

-- Every row of Birg's bundle names a key, a type and a choice that exist with every module loaded.
local rows = Bundle.ROWS.Birg
assert(#rows == 93, "Birg's bundle holds SPEC section 5's rows less the two the owner took out on 2026-12-04 and with the thin-line plates, meter rows and target cast line and the thin-line cards and the bare meter cards and the thin-line tracked bars and their names' face and the focus cast and experience lines and the tracked bars' height and caption sizes, and the chat's, its tabs', the experience, reputation and honour captions' line face, the thin-line party rows and the plates' debuffs in the target frame's tiles, 93, got " .. #rows)
local wanted = {}
for i, row in ipairs(rows) do
	local ok, value, default = Bundle.Check(row)
	assert(ok, "bundle row " .. i .. " (" .. row.section .. "." .. row.key .. ") passes the skip checks with every module loaded")
	assert(not K.Options.Equal(value, default), "bundle row " .. i .. " (" .. row.section .. "." .. row.key .. ") differs from its default")
	wanted[i] = value
end

local function Choice(layout)
	local choice = Setup.NewChoice()
	choice.hudStyle, choice.layout = "medallions", layout
	if layout == "Light" then
		choice.light, choice.layout = true, "DPS"
		for name in pairs(choice.modules) do choice.modules[name] = name == "ActionBars" end
	end
	return choice
end

local function Apply(layout)
	assert(Setup.Apply(Choice(layout)), "Setup.Apply refused " .. layout)
	env.RunTimers()
end

-- Setup builds the bars; then Protect marks the secure frames, and the positive control proves it records what the
-- game would block: one protected call in combat lands in the list.
Apply("DPS")
local blocked = Birg.Protect(env)
local button
for _, frame in ipairs(env._frames) do
	if not button and frame._protectedWrap and type(frame._template) == "string" and frame._template:find("SecureActionButtonTemplate", 1, true) then button = frame end
end
assert(button, "the bars made a secure action button")
env.SetCombat(true)
button:SetPoint("CENTER", env.UIParent, "CENTER", 0, 0)
assert(#blocked == 1, "a protected call in combat is recorded, got " .. #blocked)
env.SetCombat(false)
env.RunTimers()
for i = #blocked, 1, -1 do blocked[i] = nil end

local function Snap(light)
	-- ActionBars.slabApplied records the slab state the bars last applied: a profile from before the switch holds
	-- "unset", which Layouts.SlabJoined reads as "joined" while the slab is on, so the two are one state.
	local text = Birg.Snapshot(K, not light and edit or nil, { "KstyleUI Birg" })
	if K.Store.Module("ActionBars").slab ~= false then text = text:gsub('profile ActionBars%.slabApplied="joined"\n', "") end
	return text
end

-- The Edit Mode part of the snapshot alone, every saved layout kept: Light writes no Edit Mode, so its pick leaves this
-- exactly as the layout before it did.
local function EditModeState()
	local out = {}
	for line in Birg.Snapshot(K, edit, {}):gmatch("[^\n]+") do
		if line:find("^editmode ") then out[#out + 1] = line end
	end
	return table.concat(out, "\n") .. "\n"
end

-- Birg's own Edit Mode layout alone: leaving Birg, for any layout and in combat too, must not restyle it for the
-- values its bundle has just given back.
local function OwnEditMode(name)
	for line in Birg.Snapshot(K, edit, {}):gmatch("[^\n]+") do
		if line:find('^editmode layout "KstyleUI ' .. name .. '"') then return line end
	end
end

local function BirgEditMode()
	return OwnEditMode("Birg")
end

local function Differ(a, b)
	local left, right = {}, {}
	for line in a:gmatch("[^\n]+") do left[line] = true end
	for line in b:gmatch("[^\n]+") do right[line] = true end
	local out = {}
	for line in pairs(left) do
		if not right[line] then out[#out + 1] = "- " .. line end
	end
	for line in pairs(right) do
		if not left[line] then out[#out + 1] = "+ " .. line end
	end
	table.sort(out, function(x, y) return x:sub(3) < y:sub(3) end)
	return table.concat(out, "\n", 1, math.min(#out, 12))
end

local function Worn(where)
	assert(Bundle.Applied() == "Birg", where .. ": the bundle is worn")
	for i, row in ipairs(rows) do
		local value = K.Options.Read(row.section, row.key)
		local mark = K.Store.Module("Bundle").marks[row.section .. "." .. row.key]
		assert(K.Options.Equal(value, wanted[i]) or mark == false, where .. ": " .. row.section .. "." .. row.key .. " wears Birg's value")
	end
end

for _, layout in ipairs(RUN.layouts) do
	for _, combat in ipairs({ RUN.combat }) do
		local where = layout .. ", Birg, " .. layout .. (combat and " in combat" or "")
		local light = layout == "Light"
		Apply(layout)
		if light then
			-- Light writes the action bars alone and leaves Edit Mode as it is, so what a full preset before it wrote
			-- stays; the reference is another full preset in Birg's place.
			Apply("DPS")
			Apply(layout)
		end
		local before, drawn = Snap(light), Birg.Drawn(env, K)
		if combat then env.SetCombat(true) end
		Apply("Birg")
		if combat then
			assert(#blocked == 0, where .. ": picking Birg in combat touches nothing protected, got " .. tostring(blocked[1]))
			env.SetCombat(false)
			env.RunTimers()
		end
		assert(K.Layout.Setting("preset") == "Birg" and K.HudStyle.Current() == "medallions", where .. ": Birg is picked under Medallions")
		Worn(where)
		assert(K.Layout.Rect("unitframes.player") ~= nil, where .. ": the player frame stands")
		-- Light leaves Edit Mode out of its snapshot, as Birg's pick changed it; leaving Birg for Light must not change it.
		local held = light and EditModeState()
		local own = BirgEditMode()
		assert(own, where .. ": picking Birg writes its own Edit Mode layout")
		if combat then env.SetCombat(true) end
		Apply(layout)
		if combat then
			assert(#blocked == 0, where .. ": leaving Birg in combat touches nothing protected, got " .. tostring(blocked[1]))
			assert(Bundle.Applied() == "Birg", where .. ": the bundle waits for combat's end")
			env.SetCombat(false)
			env.RunTimers()
		end
		assert(Bundle.Applied() == "", where .. ": the bundle is given back")
		if light then
			local now = EditModeState()
			assert(now == held, where .. ": leaving Birg for Light keeps Edit Mode as Birg left it:\n" .. Differ(held, now))
		end
		local kept = BirgEditMode()
		assert(kept == own, where .. ": leaving Birg keeps Birg's own Edit Mode layout as Birg left it:\n" .. Differ(own, kept or ""))
		local after = Snap(light)
		assert(after == before, where .. ": leaves the layout as it found it:\n" .. Differ(before, after))
		-- Every element's rect is in the snapshot; inside it, each shown frame and region must draw where it drew too.
		local differ, parts = Birg.DrawnDiffer(drawn, Birg.Drawn(env, K))
		assert(#differ == 0, where .. ": draws every element part by part as it drew before (" .. #differ .. " parts differ):\n" .. table.concat(differ, "\n", 1, math.min(#differ, 16)))
		assert(parts >= PARTS, where .. ": every shown frame and region is compared, got " .. parts)
		NoErrors(where)
	end
end

-- A restyle queued in combat runs at combat's end, when the preset may have changed: it must read the preset and the
-- active Edit Mode layout then, and write nothing into a layout that is no longer the preset's. Bar 1's size changes
-- in combat while one layout is picked, the other is picked before combat ends, and the first one's Edit Mode layout
-- stays as it left it, both ways.
if RUN.combat then
	local role = RUN.layouts[1]
	for _, way in ipairs({ { "Birg", role }, { role, "Birg" } }) do
		local from, to = way[1], way[2]
		local where = from .. ", Bar 1's size changed in combat, then " .. to .. " in combat"
		Apply(from)
		local size, held = K.Options.Read("ActionBars", "bar1.size"), OwnEditMode(from)
		assert(held, where .. ": picking " .. from .. " writes its own Edit Mode layout")
		env.SetCombat(true)
		K.Options.Write("ActionBars", "bar1.size", size + 8)
		env.RunTimers()
		Apply(to)
		assert(#blocked == 0, where .. ": touches nothing protected, got " .. tostring(blocked[1]))
		env.SetCombat(false)
		env.RunTimers()
		assert(K.Layout.Setting("preset") == to and OwnEditMode(to), where .. ": " .. to .. " is picked and its Edit Mode layout written")
		local kept = OwnEditMode(from)
		assert(kept == held, where .. ": keeps " .. from .. "'s own Edit Mode layout as " .. from .. " left it:\n" .. Differ(held, kept or ""))
		K.Options.Write("ActionBars", "bar1.size", size)
		env.RunTimers()
		NoErrors(where)
	end
end

if not RUN.profile then
	print("birg switch ok: " .. table.concat(RUN.layouts, ", ") .. " there and back" .. (RUN.combat and " in combat" or ""))
	return
end

-- A new profile made from Birg's preset while the HUD style is Frames lands on Medallions with the bundle worn.
K.Options.Write("HudStyle", "style", "frames")
env.RunTimers()
assert(K.HudStyle.Current() == "frames", "the HUD is on Frames before the new profile")
local made = K.Profiles.FromPreset("Birg", "Birg from Frames")
env.RunTimers()
assert(made, "Profiles.FromPreset makes a profile from Birg")
assert(K.Store.ProfileName() == "Birg from Frames", "the new profile is active")
assert(K.HudStyle.Current() == "medallions", "a profile made from Birg ends on Medallions, got " .. tostring(K.HudStyle.Current()))
assert(K.Layout.Setting("preset") == "Birg", "the new profile's preset is Birg")
Worn("Profiles.FromPreset under Frames")
assert(#blocked == 0, "nothing protected was touched out of combat")
NoErrors("Profiles.FromPreset under Frames")

print("birg switch ok: " .. table.concat(RUN.layouts, ", ") .. " there and back; " .. #rows .. " bundle rows checked")
