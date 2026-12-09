-- test-options-preview-one-fit.lua: one fit lays a settings preview out for good (DC-20261207-9). Opened fresh, each built-in page with a preview and each module page with one is fitted once; a forced refit after that must move, size or rescale nothing. A preview that lays itself out by its scale but stays as it was when the fit rescales it shows only after a second fit, which the window no longer makes on every restyle: Nameplates' sample plates sat off the pixel grid that way. Combat Text is left out: its preview animates without end, so the suite cannot settle it, and it snaps nothing to the pixel grid.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")

local view = Lib.Open("General")
local K, pane = view.K, view.pane

local pages = { "General", "Panels", "Elements", "Profiles" }
for _, module in ipairs(K.Options.List()) do
	if K.Options.Preview(module) and module ~= "CombatText" then pages[#pages + 1] = module end
end
assert(#pages > 12, "the built-in pages and the module previews are checked, " .. #pages .. " pages")
for _, page in ipairs(pages) do
	K.Options.Open(page)
	view.Settle()
	assert(pane.current and pane:IsVisible(), page .. " shows its preview")
	local rects, fit = Lib.Rects(pane.current), Lib.Fit(pane)
	view.ns.Preview.Refresh(pane)
	view.Settle()
	local moved = Lib.FirstDifference(rects, Lib.Rects(pane.current))
	assert(not moved, page .. ": a second fit moves the preview, so one fit left it unfinished: " .. tostring(moved))
	assert(Lib.Fit(pane) == fit, page .. ": a second fit fits the pane differently:\n" .. fit .. "\n" .. Lib.Fit(pane))
end
assert(#view.env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(view.env._errors[1]))

print("ok - one fit lays every settings preview out for good")
