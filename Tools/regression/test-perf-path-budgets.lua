-- test-perf-path-budgets.lua: the audit's reload, resize, strip and object ceilings name the work to remove on regression.
local Suite = dofile("Tools/regression/suite_env.lua")
local Budget = dofile("Tools/regression/path_budget.lua")
local reload, initial = Suite.Prepare(5120, 1440)
local env, K
local login = Budget.Count(initial, function() env, K = reload() end)
-- Sampling every 100th instruction aliases with the code it samples. Against its parent, DC-20261207-13's round 3 head
-- read +40k to +47k at step 100 and +28k to +62k at step 97 but -10k to -27k at step 103, while an exact count (step 1)
-- moved by 7,394 of 10.92M addon instructions; the budget keeps headroom for that aliasing.
-- Sampling every 100th instruction aliases with the stub's own code: the same addon code reads 13.00M to 13.25M at
-- steps 97, 100 and 103. The stub's look model (DC-20261207-11) moved the step-100 reading from 13.00M to 13.25M
-- while an exact count (step 1) moved by 777 of 10.98M addon instructions; the budget keeps that reading's headroom.
-- DC-20261207-13 round 4, after #1155 merged: staging f015af226 against this branch, exact count (step 1) 10,983,972 to
-- 10,984,217 against 11,005,468 to 11,006,532 (+22.5k, 0.2%: the first-login slab text rule, Slab.Fixes and Slab.Builds,
-- the count justify, the leader slot and the spark colour), but +99k to +123k at step 100, +257k to +292k at step 97
-- and +24k to +30k at step 103; the budget keeps headroom over the step-100 reading of 13.30M to 13.32M.
Budget.Check(login, 13400000, 500000,"P3/P4/P5/P12: reject undersized story cards before fitting HUD rectangles; defer unused slices and skip unchanged inputs on reload")
local _, regions = Budget.Objects(env)
assert(regions <= 11271, "P3/P12: build nine-slices only when drawn; reload keeps " .. regions .. " regions, budget 11271")
local resize = Budget.Count(env, function()
	env.GetPhysicalScreenSize = function() return 3440, 1440 end
	env.UIParent._width = 768 * 3440 / 1440 / env.UIParent._scale
	env.FireEvent("DISPLAY_SIZE_CHANGED")
	env.RunTimers()
end)
Budget.Check(resize, 16700000, 143000, "P4/P5/P12: cache scale factors and skip unchanged widget inputs on display changes")
local probe = env.CreateFrame("Frame")
local scoped = Budget.Count(env, function() K.Widgets.RestyleUnder({ [probe] = true }) end, 1)
Budget.Check(scoped, 45000, 1700, "a scoped restyle walks each tracked widget's ancestors: Under in Core/Widgets/Base.lua keeps each ancestor's answer for the call so shared ancestors are walked once")
assert(#env._errors == 0 and K.ErrorCount() == 0, "performance budgets must exercise a successful reload and resize")
local D = dofile("Tools/regression/databars_env.lua")
local stripEnv, _, ns = D.New()
local tick = Budget.Count(stripEnv, ns.Strip.Tick)
Budget.Check(tick, 24900, 701, "P2/P12: cache formatted strip text and move only after a measured width changes")
ns.Strip.view.items.fps.button.hoverT = 0.5
local hover = Budget.Count(stripEnv, ns.Strip.view.items.fps.button.Paint, 1)
Budget.Check(hover, 400, 3, "P2: paint only the hovered readout's glyph and highlight on the dock")
local ok, err = pcall(Budget.Check, { instructions = 13000100, calls = 0 }, 13000000, 500000, "P3: defer unused slices")
assert(not ok and tostring(err):find("P3: defer unused slices", 1, true), "P12: an instruction overrun must fail and name its fix")
ok, err = pcall(Budget.Check, { instructions = 0, calls = 702 }, 24900, 701, "P2: cache strip text")
assert(not ok and tostring(err):find("P2: cache strip text", 1, true), "P12: a widget-call overrun must fail and name its fix")
print(string.format("perf path budgets ok: reload %d instructions/%d calls/%d regions; resize %d/%d; scoped restyle %d/%d; strip %d/%d", login.instructions, login.calls, regions, resize.instructions, resize.calls, scoped.instructions, scoped.calls, tick.instructions, tick.calls))
