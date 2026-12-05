-- test-databars-xp-slab.lua: under Medallions the experience bar and the data bar hung from it follow bars 1 and 2 when they split, join or change button size or count, whichever of Action Bars and Data Bars starts first, and sit where a reload with the same choices puts them.
local Suite = dofile("Tools/regression/suite_env.lua")
local CoreEnv = dofile("Tools/regression/core_env.lua")

local KEYS = { "databars.xp", "databars.strip" }
local STEPS = {
	{ "split", "slab", false },
	{ "joined", "slab", true },
	{ "joined with 40-pixel buttons", "bar1.size", 40 },
	{ "split with 40-pixel buttons", "slab", false },
	{ "joined again with 40-pixel buttons", "slab", true },
	{ "joined with eight buttons on bar 1", "bar1.buttons", 8 },
	{ "split with eight buttons on bar 1", "slab", false },
}

local function Boot(saved, later)
	local env, K = Suite.New(saved, 1920, 1080, nil, not saved and function(_, K)
		local choice = K.Setup.NewChoice()
		choice.hudStyle, choice.layout = "medallions", "DPS"
		assert(K.Setup.Apply(choice))
		if later then K.Store.Module(later).enabled = false end
	end or nil)
	env.RunTimers()
	if later then
		K.Modules.Enable(later)
		env.RunTimers()
	end
	return env, K
end

local function Rects(K)
	local out = {}
	for _, key in ipairs(KEYS) do
		local frame = K.Layout.Element(key).frame
		out[key] = { K.Layout.Rect(key) }
		out[key .. " frame"] = { frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight() }
	end
	return out
end

local function Reloaded(env)
	local _, K = Boot(CoreEnv.DeepCopy(env.KstyleUIDB))
	return Rects(K)
end

local function Same(label, got, want)
	for key in pairs(want) do
		for i, side in ipairs({ "left", "bottom", "width", "height" }) do
			local g, w = got[key][i], want[key][i]
			assert(g and w and math.abs(g - w) < 0.01, label .. ": " .. key .. "'s " .. side .. " must be " .. tostring(w) .. " as a reload puts it, got " .. tostring(g))
		end
	end
end

for _, start in ipairs({ { "both at login" }, { "Data Bars first", "ActionBars" }, { "Action Bars first", "DataBars" } }) do
	local env, K = Boot(nil, start[2])
	local widths = {}
	for i, step in ipairs(STEPS) do
		K.Options.Write("ActionBars", step[2], step[3])
		env.RunTimers()
		local got = Rects(K)
		widths[i] = got["databars.xp frame"][3]
		Same(start[1] .. ", " .. step[1], got, Reloaded(env))
	end
	assert(widths[3] < widths[2] - 50, start[1] .. ": smaller buttons must narrow the joined experience bar, got " .. widths[2] .. " then " .. widths[3])
	assert(#env._errors == 0 and K.ErrorCount() == 0, start[1] .. ": " .. tostring(env._errors[1]))
end

print("ok databars xp slab")
