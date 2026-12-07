-- test-profiles-review-materialize.lua: import review builds the profile it imports the way Store holds it. With every module loaded the review string still fits Store's input limit, a shared list arrives whole, and a section known only by its module switch is no change.
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")

-- Every module and the Options addon are loaded, as when a player imports from the Options window.
do
	local env, K = Suite.New(nil, 1920, 1080)
	assert(env.C_AddOns.LoadAddOn("KstyleUI_Options"))
	local own, why = K.Profiles.Preview((K.Store.Export()))
	assert(own, "reviewing a full profile with every module loaded: " .. tostring(why))
	assert(own.summary == "No changes", "reviewing your own profile reports no change: " .. own.summary)

	K.Options.Write("Chat", "shadow", false)
	K.Store.Layout().sample = { anchor = "CENTER", x = 80, y = 0 }
	local shares = {
		{ label = "full", text = (K.Store.Export()), shadow = false, divider = true, x = 80 },
		{ label = "settings", text = assert(K.Profiles.Export("settings")), shadow = false, divider = true, x = 90 },
		{ label = "layout", text = assert(K.Profiles.Export("layout")), shadow = true, divider = false, x = 80 },
		{ label = "Chat", text = assert(K.Profiles.Export("Chat")), shadow = false, divider = false, x = 90 },
		{ label = "Chat and Tooltips", text = assert(K.Profiles.Export({ Chat = true, Tooltips = true }, false)), shadow = false, divider = true, x = 90 },
	}
	K.Options.Write("Chat", "shadow", true)
	K.Options.Write("Tooltips", "divider", false)
	K.Store.Layout().sample.x = 90
	for _, share in ipairs(shares) do
		assert(K.Store.SetProfile("Default"))
		local review
		review, why = K.Profiles.Preview(share.text)
		assert(review, share.label .. " review with every module loaded: " .. tostring(why))
		local ok, name = K.Store.Import(review.text)
		assert(ok, share.label .. " import: " .. tostring(name))
		assert(K.Store.ProfileName() == name)
		assert(K.Options.Read("Chat", "shadow") == share.shadow, share.label .. ": Chat shadow")
		assert(K.Options.Read("Tooltips", "divider") == share.divider, share.label .. ": Tooltips divider")
		assert(K.Store.Layout().sample.x == share.x, share.label .. ": layout")
	end
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

do
	local env, K = W.New({ boot = false })
	K.Modules.Register(W.CoreEnv.Module("Chat", { defaults = { size = 12, tabs = { "General", "Combat", "Trade" } } }))
	W.CoreEnv.Boot(env)
	local own = assert(K.Profiles.Preview((K.Store.Export())))
	assert(own.summary == "No changes", "sections known only by their module switch are no change: " .. own.summary)

	K.Store.Module("Chat").tabs = { "General" }
	local shared = assert(K.Profiles.Export("Chat"))
	K.Store.Module("Chat").tabs = { "General", "Combat", "Trade" }
	local review = assert(K.Profiles.Preview(shared))
	assert(review.summary == "Chat", review.summary)
	assert(K.Store.Import(review.text))
	local tabs = K.Store.Module("Chat").tabs
	assert(#tabs == 1 and tabs[1] == "General", "a shared list arrives whole, not padded with the default entries: " .. table.concat(tabs, ", "))
	assert(#env._errors == 0 and K.ErrorCount() == 0, tostring(env._errors[1]))
end

print("profiles review materialize ok")
