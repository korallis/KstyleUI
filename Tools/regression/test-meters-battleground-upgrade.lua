-- test-meters-battleground-upgrade.lua: the battleground step (test-meters-battleground.lua) reaches profiles saved
-- before it. A stored Birg profile, reloaded, steps its damage card below Blizzard's battleground column on the first
-- loading screen into a battleground, with no new Apply; applying Birg again inside the battleground writes the same
-- Edit Mode layout as outside, since the step lives only in KstyleUI's own placement. A stored profile whose player
-- moved the card keeps that place in the battleground, and its saved layout is not rewritten.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local DAMAGE, STORE = "meters.damage", "medallions:meters.damage"
local WIDTH, HEIGHT, SCALE = 1920, 1080, 768 / 1080

local function Equal(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for key, value in pairs(a) do
		if not Equal(value, b[key]) then return false end
	end
	for key in pairs(b) do
		if a[key] == nil then return false end
	end
	return true
end

local function Saved(env)
	env.FireEvent("PLAYER_LOGOUT")
	return CoreEnv.DeepCopy(env.KstyleUIDB)
end

-- A player's session: Birg applied, logged out; then the same player moves the damage card and logs out again.
local env, K, edit = Battleground.Boot("Birg", "medallions", WIDTH, HEIGHT, SCALE)
local outsideLayout = CoreEnv.DeepCopy(assert(EditModeFake.Named(edit, "KstyleUI Birg"), "Birg saved its Edit Mode layout"))
local stock = Saved(env)
local place = K.Layout.Get(DAMAGE)
assert(K.Layout.Update(DAMAGE, { anchor = place.anchor, x = place.x - 30, y = place.y - 20 }))
env.RunTimers()
local customised = Saved(env)
assert(customised and not Equal(stock, customised), "moving the card changed the stored profile")

-- The stock profile, reloaded from a copy (the suite keeps the saved table it boots from as the live store): the first
-- battleground steps the card down, a logout there saves the stock layouts unchanged, and Birg applied there writes the
-- same Edit Mode layout as outside.
env, K, edit = Battleground.Boot(nil, nil, WIDTH, HEIGHT, SCALE, CoreEnv.DeepCopy(stock))
local column = { Battleground.Column(env, K) }
local home = { Battleground.Rect(K, DAMAGE) }
assert(Battleground.Meets(home, column), "the stored Birg card meets the column at this screen and game UI scale")
local storedBefore = CoreEnv.DeepCopy(K.Store.Layout())
Battleground.Enter(env)
local away = { Battleground.Rect(K, DAMAGE) }
assert(not Battleground.Meets(away, column), "a profile stored before the step gets it on the first battleground, with no new Apply")
assert(Equal(Saved(env).layouts, stock.layouts), "a logout inside the battleground saved the stepped place")
assert(Equal(K.Store.Layout(), storedBefore), "the step wrote the stored layout")
Battleground.Apply(env, K, "Birg", "medallions")
assert(Equal(EditModeFake.Named(edit, "KstyleUI Birg"), outsideLayout), "Birg applied inside a battleground writes the same Edit Mode layout as outside")
assert(not Battleground.Meets({ Battleground.Rect(K, DAMAGE) }, column), "after applying Birg inside the battleground the card is still below the column")
Battleground.Leave(env)
local back = { Battleground.Rect(K, DAMAGE) }
for i = 1, 4 do
	assert(math.abs(back[i] - home[i]) < 0.01, "out of the battleground the stored card is back at Birg's written place")
end
assert(#env._errors == 0 and K.ErrorCount() == 0, "the stock reload raised: " .. tostring(env._errors[1]))

-- The customised profile, reloaded: the player's place stands in the battleground and the stored layout is unchanged.
env, K = Battleground.Boot(nil, nil, WIDTH, HEIGHT, SCALE, CoreEnv.DeepCopy(customised))
local mine = { Battleground.Rect(K, DAMAGE) }
local storedPlace, storedLayout = CoreEnv.DeepCopy(K.Layout.Saved(STORE)), CoreEnv.DeepCopy(K.Store.Layout())
assert(storedPlace and storedPlace.anchor, "the customised profile holds the player's place")
Battleground.Enter(env)
local there = { Battleground.Rect(K, DAMAGE) }
for i = 1, 4 do
	assert(math.abs(there[i] - mine[i]) < 0.01, "the player's place moved in a battleground")
end
Battleground.Leave(env)
assert(Equal(K.Layout.Saved(STORE), storedPlace), "the battleground rewrote the player's stored place")
assert(Equal(K.Store.Layout(), storedLayout), "the battleground trip rewrote the stored layout")
assert(#env._errors == 0 and K.ErrorCount() == 0, "the customised reload raised: " .. tostring(env._errors[1]))
print("ok: a stored Birg profile steps below the battleground column on reload, Birg applied there writes the outside Edit Mode layout, and a customised one keeps its place unrewritten")
