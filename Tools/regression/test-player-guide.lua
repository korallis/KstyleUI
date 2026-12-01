-- test-player-guide.lua: the player agent guide's generated lists match the code, and its section 6 says truly what loading a hand-edited settings file does.
-- Intent: the captain's approved part C of the modular-layout plan, a player agent guide and settings reference that a
-- gate check keeps current, asked for by two players so their agents can lay KstyleUI out for them.
local Guide = dofile("Tools/guide/player_guide.lua")
local Suite = dofile("Tools/regression/suite_env.lua")

local stale = Guide.Stale()
assert(#stale == 0, "out of date: " .. table.concat(stale, ", ") .. "; run " .. Guide.RUN .. " and commit the result")

-- Section 6, read in Core/Store.lua (fill) and Core/Layout/Layout.lua (Resolve and CHECK): a setting of the wrong type
-- goes back to its default, a number outside its slider's range is kept as written, and a panel field that is not
-- allowed is ignored for that field alone.
local _, fresh = Suite.New(nil, 1920, 1080)
local sizeRow = assert(fresh.Options.Row("UnitFrames", "player.fonts.health.size"), "the guide's example key is a setting")
local outside = sizeRow.max + 40
local saved = {
	version = fresh.Store.DB_VERSION,
	profiles = { Default = {
		UnitFrames = { enabled = true, player = { fonts = { health = { size = outside }, name = { size = "huge" } } } },
		Chat = { enabled = true, notASetting = 3 },
	} },
	layouts = { Default = { ["chat.main"] = { shown = "sometimes", strata = "TOP", alphaIdle = 0.5 } } },
}
local env, K = Suite.New(saved, 1920, 1080)
assert(#env._errors == 0 and K.ErrorCount() == 0, "a hand-edited file loads without an error: " .. tostring(env._errors[1]))

assert(K.Options.Read("UnitFrames", "player.fonts.name.size") == K.Options.Default("UnitFrames", "player.fonts.name.size"),
	"text where a number belongs goes back to the default")
assert(K.Options.Read("UnitFrames", "player.fonts.health.size") == outside,
	"a number outside its range is kept as written, so the guide tells agents to stay inside the ranges")

local chat = assert(K.Layout.Get("chat.main"), "the chat panel is registered")
assert(chat.shown == "always", "an unknown Shown rule is ignored and the default rule used, got " .. tostring(chat.shown))
assert(chat.strata ~= "TOP", "an unknown strata is ignored")
assert(chat.alphaIdle == 0.5, "an allowed field beside an ignored one still applies")

print("test-player-guide: ok")
