-- test-options-cpu-readout.lua: the About page's CPU readout samples the profiler only while About itself shows; a search across pages neither samples it nor keeps a ticker refreshing the results.
local O = dofile("Tools/regression/options_env.lua")
local W = O.W

local samples = 0
local env, K, ns = O.New({
	setup = function(e)
		e.C_AddOnProfiler = {
			IsEnabled = function() return true end,
			GetAddOnMetric = function()
				samples = samples + 1
				return 1
			end,
		}
	end,
	before = function(_, kit)
		kit.Options.Write("OptionsPresentation", "tasks", false)
	end,
})
K.Store.Account().optionsCpuMetric = 1

local function settle()
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

local function Search(text)
	local search = ns.Window.Parts().search
	search:SetText(text)
	search:GetScript("OnTextChanged")(search, true)
	settle()
end

local function Renders(fn)
	local renders = 0
	local content = ns.Window.Parts().content
	local setData = content.SetData
	content.SetData = function(...)
		renders = renders + 1
		return setData(...)
	end
	fn()
	content.SetData = setData
	return renders
end

-- A search typed on another page never samples the profiler or starts the readout's ticker.
K.Options.Open("General")
settle()
samples = 0
Search("sounds")
assert(#ns.Window.State().items > 0, "the search finds rows")
assert(samples == 0, "an all-page search must not sample the CPU readout, sampled " .. samples .. " metrics")
assert(env.LiveTickers() == 0, "an all-page search must not start the CPU readout's ticker")
assert(O.Find(ns.Model.Search(ns.Window.State().pages, "CPU readout"), function(item) return item.label == "CPU readout" end),
	"the CPU readout setting stays searchable")
Search("")

-- The About page samples and refreshes its readout each second while it shows.
K.Options.Open("About")
settle()
assert(samples > 0 and env.LiveTickers() == 1, "the About page samples the readout and starts its ticker")
samples = 0
env.RunTickers()
settle()
assert(samples > 0, "the ticker refreshes the readout while About shows")

-- A search started on About stops the ticker: the results are not rebuilt each second.
Search("sounds")
samples = 0
local renders = Renders(function()
	for _ = 1, 3 do
		env.RunTickers()
		settle()
	end
end)
assert(renders == 0 and samples == 0, "search results must not refresh each second, rendered " .. renders .. " times and sampled " .. samples .. " metrics")
assert(env.LiveTickers() == 0, "the ticker stops once a search replaces the About view")

-- Folding the window to its header stops the readout; unfolding brings it back.
Search("")
ns.Window.SetFolded(true)
assert(ns.Window.State().folded, "the window folded")
samples = 0
renders = Renders(function()
	env.RunTickers()
	settle()
end)
assert(renders == 0 and samples == 0 and env.LiveTickers() == 0, "a folded window must not refresh the readout, rendered " .. renders .. " times and sampled " .. samples .. " metrics")
ns.Window.SetFolded(false)
settle()
assert(samples > 0 and env.LiveTickers() == 1, "unfolding samples the readout and starts its ticker again")
Search("sounds")

-- Back on About the readout samples and ticks again; closing the window stops it.
Search("")
assert(samples > 0 and env.LiveTickers() == 1, "clearing the search shows About's readout again")
K.Options.Open(false)
settle()
env.RunTickers()
assert(env.LiveTickers() == 0, "closing the window stops the ticker")
assert(#env._errors == 0, tostring(env._errors[1]))
print("ok options cpu readout")
