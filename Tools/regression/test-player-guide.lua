-- test-player-guide.lua: the player agent guide's generated lists match the code, and its section 6 says truly what loading a hand-edited settings file does.
-- Intent: the captain's approved part C of the modular-layout plan, a player agent guide and settings reference that a
-- gate check keeps current, asked for by two players so their agents can lay KstyleUI out for them.
local Guide = dofile("Tools/guide/player_guide.lua")
local Suite = dofile("Tools/regression/suite_env.lua")

local stale = Guide.Stale()
assert(#stale == 0, "out of date: " .. table.concat(stale, ", ") .. "; run " .. Guide.RUN .. " and commit the result")
-- The generated parts list one line per setting, panel, module or rule. A total, such as the guide's count of settings or
-- a section's count of rows, is one line every pull request that adds a setting rewrites, so each merge made every other
-- such pull request stale until it was rebased and regenerated.
local function ReadAll(path) local f = assert(io.open(path, "rb")); local text = f:read("*a"); f:close(); return text end
assert(not ReadAll(Guide.GUIDE):find("generated:count", 1, true) and not ReadAll(Guide.GUIDE):find("reference lists %d+ settings in %d+ sections"),
	"keep the count of settings out of " .. Guide.GUIDE .. ": every pull request that adds a setting would rewrite it")
assert(not ReadAll(Guide.REFERENCE):find("<key>`%. %d+ settings?%."),
	"keep each section's count of settings out of " .. Guide.REFERENCE .. ": every pull request that adds a setting would rewrite it")

-- Sections 3 and 6, read in Core/Store.lua (fill and strip) and Core/Layout/Layout.lua (Resolve and CHECK): a setting
-- of the wrong type goes back to its default, a number outside its slider's range is kept as written, a panel size
-- outside the panel's limits is clamped, a panel field that is not allowed is ignored for that field alone, a link
-- with a field or value that is not allowed is rejected whole, and a key no code reads is kept untouched.
local _, fresh = Suite.New(nil, 1920, 1080)
local sizeRow = assert(fresh.Options.Row("UnitFrames", "player.fonts.health.size"), "the guide's example key is a setting")
local outside = sizeRow.max + 40
local saved = {
	version = fresh.Store.DB_VERSION,
	profiles = { Default = {
		UnitFrames = { enabled = true, player = { fonts = { health = { size = outside }, name = { size = "huge" } } } },
		Chat = { enabled = true, notASetting = 3, emptyTable = {} },
		QoL = { enabled = true },
		ActionBars = { enabled = true },
	} },
	layouts = { Default = {
		["chat.main"] = { shown = "sometimes", strata = "TOP", alphaIdle = 0.5, width = 5000, height = 9000,
			link = { snap = "none", bogus = true } },
		["qol.lootfeed"] = { width = 500 },
		["actionbars.bar1"] = { link = { snap = "all" } },
		["medallions:actionbars.bar1"] = { scale = 5 },
		["actionbars.bar2"] = { link = { snap = "actionbars.bar2" } },
		["medallions:actionbars.bar2"] = { scale = 1.5 },
	} },
}
local env, K = Suite.New(saved, 1920, 1080)
assert(#env._errors == 0 and K.ErrorCount() == 0, "a hand-edited file loads without an error: " .. tostring(env._errors[1]))

assert(K.Options.Read("UnitFrames", "player.fonts.name.size") == K.Options.Default("UnitFrames", "player.fonts.name.size"),
	"text where a number belongs goes back to the default")
assert(K.Options.Read("UnitFrames", "player.fonts.health.size") == outside,
	"a number outside its range is kept as written, so the guide tells agents to stay inside the ranges")
assert(K.Store.Module("Chat").notASetting == 3,
	"a key no code reads is kept in the file, so the guide does not call it ignored")

local chat = assert(K.Layout.Get("chat.main"), "the chat panel is registered")
local chatElement = K.Layout.Element("chat.main")
assert(chat.shown == "always", "an unknown Shown rule is ignored and the default rule used, got " .. tostring(chat.shown))
assert(type(chat.strata) == "string" and chat.strata ~= "TOP", "an unknown strata is ignored and the default used")
assert(chat.alphaIdle == 0.5, "an allowed field beside an ignored one still applies")
assert(chatElement.limits.maxWidth < 5000 and chat.width == chatElement.limits.maxWidth,
	"a panel size past its limits is clamped to them, got " .. tostring(chat.width))
assert(chat.height == chatElement.default.height,
	"a panel size over 8192 is ignored and the default used, got " .. tostring(chat.height))
assert(chat.link == nil, "a link with an unknown field is rejected as a whole")

local loot = assert(K.Layout.Get("qol.lootfeed"), "the loot feed panel is registered")
assert(loot.width ~= 500, "a panel whose size is fixed ignores a saved size, got " .. tostring(loot.width))

local bar1 = assert(K.Layout.Get("actionbars.bar1"), "action bar 1 is registered")
local bar2 = assert(K.Layout.Get("actionbars.bar2"), "action bar 2 is registered")
assert(bar2.scale == 1.5, "a scale inside 0.5 to 2, under the key section 4 names for this style, is kept, got " .. tostring(bar2.scale))
assert(bar1.scale == 1, "a scale outside 0.5 to 2 is ignored, not clamped, got " .. tostring(bar1.scale))
assert(bar1.link and bar1.link.snap == "all", "a valid link is kept")
assert(bar2.link == nil, "a link that names its own panel is rejected as a whole")

env.FireEvent("PLAYER_LOGOUT")
local savedChat = assert(env.KstyleUIDB.profiles.Default.Chat, "chat is saved")
assert(savedChat.notASetting == 3, "a key no code reads survives the save")
assert(savedChat.emptyTable == nil, "an unknown empty table is dropped at the save")

print("test-player-guide: ok")
