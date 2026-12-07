-- Module.lua: registers the chat module with the core and runs its parts while it is on.
local _, ns = ...

local K = KstyleUI
local NAME = ns.NAME

local parts = K.Parts.New({ ns.Stamps, ns.Messages, ns.Panel, ns.Frames, ns.Copy, ns.History }, "Start", "Stop")

local function Refresh(key)
	parts.Each("Refresh", ns.Settings(), key)
end

local def = { name = NAME, defaults = ns.defaults, reskin = true }
local checked = false

local function Check()
	if not K.Modules.IsRunning(NAME) then
		return true, "the chat module is off"
	end
	return ns.Panel.Status()
end

function def.Enable()
	K.Setup.Integrations.Leatrix()
	parts.Start(ns.Settings())
	if not checked then
		checked = true
		K.DevTest.AddCheck("chat panel", Check)
	end
	K.Callbacks.Register("SettingChanged", NAME, function(_, module, key)
		if module == NAME then
			Refresh(key)
		end
	end)
	K.Callbacks.Register("ProfileChanged", NAME, function()
		Refresh()
	end)
	K.Callbacks.Register("ThemeChanged", NAME, function()
		Refresh("theme")
	end)
	K.Callbacks.Register("ScaleChanged", NAME, function()
		Refresh("scale")
	end)
	K.Callbacks.Register("HudStyleChanged", NAME, function()
		Refresh("framing")
	end)
end

function def.Disable()
	parts.Stop()
end

K.Modules.Register(def)
K.Options.Register(NAME, ns.Schema)
