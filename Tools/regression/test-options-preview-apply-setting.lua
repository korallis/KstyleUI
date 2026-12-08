-- test-options-preview-apply-setting.lua: an open settings window hands a setting write to the shown preview's ApplySetting first; a preview that answers it (Cooldowns' Tray statues, DC-20261207-9) is not refreshed and keeps its fit, any other write refreshes it as before, and a closed window asks nothing.
local O = dofile("Tools/regression/options_env.lua")
local W = O.W
local Module = W.CoreEnv.Module

local refreshes, asked, applied, ring = 0, {}, 0, nil
local env, K, ns = O.New({
	before = function(e, KK)
		KK.Options.Write("OptionsPresentation", "tasks", false)
		KK.Modules.Register(Module("UnitFrames", { defaults = { size = 20, ring = true } }))
		local schema = {
			{ type = "header", label = "Player frame" },
			{ type = "slider", key = "size", label = "Portrait size", help = "Sets the size of the portrait.", min = 10, max = 40, step = 1 },
			{ type = "toggle", key = "ring", label = "Portrait ring", help = "Draws a ring round the portrait." },
		}
		schema.preview = function(parent)
			local frame = e.CreateFrame("Frame", nil, parent)
			frame:SetSize(200, 100)
			frame.Refresh = function()
				refreshes = refreshes + 1
			end
			frame.ApplySetting = function(_, key)
				asked[#asked + 1] = key
				if key ~= "ring" then return false end
				applied = applied + 1
				ring = KK.Store.Module("UnitFrames").ring
				return true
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
local pane = ns.Window.Parts().preview
assert(ns.Window.Frame():IsShown() and pane.current, "the page shows its preview")

-- A write the preview answers itself: asked once, applied, no refresh and the fit's generation kept.
local before, generation = refreshes, pane.generation
K.Options.Write("UnitFrames", "ring", false)
settle()
assert(applied == 1 and ring == false, "the preview applies the Portrait ring write itself")
assert(refreshes == before, "a write the preview answered refreshes nothing, refreshed " .. (refreshes - before) .. " times")
assert(pane.generation == generation, "a write the preview answered keeps its fit")

-- A write it does not answer: asked, then refreshed as before.
K.Options.Write("UnitFrames", "size", 30)
settle()
assert(asked[#asked] == "size" and applied == 1, "the preview is asked about Portrait size and declines it")
assert(refreshes > before, "a write the preview declined refreshes it as before")

-- Closed, the window asks the preview nothing; opened again, it refreshes with what changed.
K.Options.Open(false)
settle()
local count = #asked
before = refreshes
K.Options.Write("UnitFrames", "ring", true)
settle()
assert(#asked == count and refreshes == before, "a closed window neither asks nor refreshes its preview")
K.Options.Open("UnitFrames")
settle()
assert(refreshes > before, "opened again, the preview refreshes")

assert(#env._errors == 0, tostring(env._errors[1]))
print("ok options preview apply setting")
