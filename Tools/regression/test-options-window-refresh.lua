-- test-options-window-refresh.lua: a change made while the settings window shows lays the window out again once, as the change returns, so the list, the section in view and the preview that section picks never wait a frame (DC-20261207-9, Lee 00:43). A module's setting and an account setting clicked from a search, and a module switched on and off outside the window each refresh the window once before they return and leave nothing for the next frame.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

-- Count(view, action) -> the window's refreshes as action returns, and after the timers that follow it.
local function Count(view, action)
	local window = view.ns.Window
	local refresh, count = window.Refresh, 0
	window.Refresh = function(...)
		count = count + 1
		return refresh(...)
	end
	action()
	local atReturn = count
	view.Settle()
	window.Refresh = refresh
	return atReturn, count
end

local function Once(view, label, action)
	local atReturn, total = Count(view, action)
	assert(#view.env._errors == 0 and view.K.ErrorCount() == 0, label .. ": Lua errors: " .. tostring(view.env._errors[1]))
	assert(atReturn == 1 and total == 1, string.format("%s: one refresh of the window as it returns, got %d then %d after the timers", label, atReturn, total - atReturn))
end

local view = Lib.Open("General")
local K = view.K

-- Positive control: the counter sees the refresh a change asks for.
local _, total = Count(view, function() view.ns.Changed() end)
assert(total == 1, "positive control: a change asks for one refresh, counted " .. total)

local function Clicked(label, match)
	Once(view, label, function() W.Click(Lib.Toggle(view, match)) end)
end

Lib.Search(view, string.format(K.L["Enable %s"], view.ns.Pages.ModuleLabel("DataBars")))
for _, state in ipairs({ "on", "off" }) do
	Clicked("Data Bars switched " .. state .. " from a search", function(item) return item.module == "DataBars" and item.key == "enabled" end)
end

local sections = K.L["List page sections in the rail"]
Lib.Search(view, sections)
for _, state in ipairs({ "off", "on" }) do
	Clicked("the account's " .. sections .. " switched " .. state .. " from a search", function(item) return item.label == sections end)
end

Lib.Search(view, "")
for _, state in ipairs({ "on", "off" }) do
	Once(view, "Nameplates switched " .. state .. " by Modules." .. (state == "on" and "Enable" or "Disable"), function()
		assert((state == "on" and K.Modules.Enable or K.Modules.Disable)("Nameplates"))
	end)
end

print("options window refresh ok: a change refreshes the window once, as it returns")
