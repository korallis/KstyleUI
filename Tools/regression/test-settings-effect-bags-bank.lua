-- test-settings-effect-bags-bank.lua: under both HUD styles, each Bags row that acts at the bank changes what the player sees there, live, the same as a fresh load and back on its old value: the bank's columns, the bags it opens, its tabs in the category list and its split by expansion. KstyleUI bank, which its help says takes effect after a reload, asks for one live and swaps the bank window on the next load, both ways.
local S = dofile("Tools/regression/bags_effect_env.lua")
local Effect = S.Effect

S.Visit("bank", "bags settings sweep of the bank")

-- Said(env, text) is true when the add-on said text in chat during the last show or write.
local function Said(env, text)
	for _, line in ipairs(S.Observe(env)) do
		if line:find("^chat ") and line:find(text, 1, true) then return true end
	end
	return false
end

-- Bank.lua reads KstyleUI bank once, at enable.
for _, style in ipairs({ "medallions", "frames" }) do
	local label = "KstyleUI bank under " .. style
	local env, K = S.AtBank(Effect.FreshSaved({ HudStyle = { style = style }, Bags = { enabled = true } }))
	local ours = Effect.Snapshot(env)
	assert(not env.BankFrame:IsVisible(), label .. ": KstyleUI's bank window stands in for Blizzard's")
	K.Options.Write("Bags", "replaceBank", false)
	env.RunTimers()
	local _, prompt = Effect.Mismatch(ours, Effect.Snapshot(env))
	assert(prompt > 0 and Said(env, "/reload"), label .. ": switched off live, it asks for a reload")
	assert(not env.BankFrame:IsVisible(), label .. ": and keeps KstyleUI's bank window until then")
	local blizzard, kit = S.AtBank(Effect.Saved(env, K))
	local _, swapped = Effect.Mismatch(ours, Effect.Snapshot(blizzard))
	assert(swapped > 0 and blizzard.BankFrame:IsVisible(), label .. ": the next load shows Blizzard's bank window")
	kit.Options.Write("Bags", "replaceBank", true)
	blizzard.RunTimers()
	assert(Said(blizzard, "/reload") and blizzard.BankFrame:IsVisible(), label .. ": switched back on live, it asks for a reload again")
	local back = S.AtBank(Effect.Saved(blizzard, kit))
	local lines, count = Effect.Mismatch(ours, Effect.Snapshot(back), 4, { "first:", "back:" })
	assert(count == 0 and not back.BankFrame:IsVisible(), label .. ": the load after that draws KstyleUI's bank as before: " .. table.concat(lines, " || "))
	print("replaceBank | " .. label .. " | acts after a reload")
end
