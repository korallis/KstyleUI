-- test-options-preview-hidden.lua: a closed settings window repaints no preview when settings, roles or profiles change, and shows current values when it opens again.
local O = dofile("Tools/regression/options_env.lua")
local W = O.W
local Module = W.CoreEnv.Module

local refreshes, seen = 0, nil
local env, K, ns = O.New({
	before = function(e, KK)
		KK.Options.Write("OptionsPresentation", "tasks", false)
		KK.Modules.Register(Module("UnitFrames", { defaults = { size = 20 } }))
		local schema = {
			{ type = "header", label = "Player frame" },
			{ type = "slider", key = "size", label = "Portrait size", help = "Sets the size of the portrait.", min = 10, max = 40, step = 1 },
		}
		schema.preview = function(parent)
			local frame = e.CreateFrame("Frame", nil, parent)
			frame.Refresh = function()
				refreshes = refreshes + 1
				seen = KK.Store.Module("UnitFrames").size
			end
			return frame
		end
		KK.Options.Register("UnitFrames", schema)
	end,
})

local function settle()
	env.RunTimers()
	W.Settle(env)
	env.RunTimers()
end

K.Options.Open("UnitFrames")
settle()
assert(ns.Window.Frame():IsShown() and seen == 20, "the open page's preview shows the stored value")
K.Options.Open(false)
settle()
assert(not ns.Window.Frame():IsShown(), "the window closed")

local before = refreshes
K.Options.Write("UnitFrames", "size", 30)
K.Options.Write("Widgets", "sounds", false)
K.Options.Write("OptionsPresentation", "readableText", true)
K.Callbacks.Fire("PlayerRoleChanged")
K.Callbacks.Fire("ProfileChanged")
settle()
assert(refreshes == before, "a closed window must not refresh its preview, refreshed " .. (refreshes - before) .. " times")

K.Options.Open("UnitFrames")
settle()
assert(refreshes > before and seen == 30, "reopening refreshes the preview with the value changed while closed, saw " .. tostring(seen))
K.Options.Write("UnitFrames", "size", 35)
settle()
assert(seen == 35, "an open window still refreshes its preview on a change")
assert(#env._errors == 0, tostring(env._errors[1]))
print("ok options preview hidden")
