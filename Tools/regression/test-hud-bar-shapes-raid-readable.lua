-- test-hud-bar-shapes-raid-readable.lua: the Readable look keeps the focus clear of a raid card, including when it changes only its text setting.
local Raid = dofile("Tools/regression/hud_raid_card_lib.lua")

-- The Readable look raises GroupFrames' raid rows from 36 to at least 44 units. At the size an assigned healer's
-- default card takes, that taller card's lower edge reached down onto the focus frame. When the text sizes already
-- match the look, picking it writes only its text setting, and the HUD must still take the taller card's size.
local env, K = Raid.New(2560, 1440, "DPS", "HEALER", 21)
local Looks = K.Setup.Looks
local function Check(members, look)
	collectgarbage("collect")
	return Raid.Check(env, K, "Frames, DPS layout, assigned healer, " .. look .. ", bars 1 and 2 in two rows at 2560x1440 in a raid of " .. members)
end
local function Rows(look, units)
	local _, height = Raid.Tile(env)
	assert(math.abs(height - units) < 1, look .. " must draw " .. units .. "-unit raid rows, drew " .. height)
end
local written = {}
K.Callbacks.Register("SettingChanged", "raid-readable-test", function(_, module, key) written[#written + 1] = module .. "." .. key end)
local function Apply(name, keys)
	collectgarbage("collect")
	for i = #written, 1, -1 do written[i] = nil end
	assert(Looks.Apply(name, nil, keys), "the " .. name .. " look must apply")
	env.RunTimers()
end

local before = Check(21, "the Forged look")
Rows("the Forged look", 36)
Apply("Readable")
Rows("the Readable look", 44)
Check(21, "the Readable look")
Raid.SetMembers(env, 25)
Apply("Forged", { "Readability.preset" })
Rows("the Forged look's text setting", 36)
local standard = Check(25, "the Forged look's text setting with the Readable look's text sizes")
assert(standard == before, "the Forged look's text setting alone must give back the size " .. before .. ", took " .. standard)
Apply("Readable")
assert(#written == 1 and written[1] == "Readability.preset", "with its text sizes already set, the Readable look must write only its text setting, wrote " .. table.concat(written, ", "))
Rows("the Readable look picked with its text sizes already set", 44)
Check(25, "the Readable look picked with its text sizes already set")
K.Callbacks.Unregister("SettingChanged", "raid-readable-test")
print("hud bar shapes raid readable ok: the focus and its debuffs stand clear of the raid card at 2560x1440 with two-row bars under the Readable look")
