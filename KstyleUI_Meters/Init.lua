-- Init.lua: the KstyleUI_Meters addon table, which the module's files share, and the helper that places a meter with Layout.
local addonName, ns = ...

ns.addonName = addonName

local K = KstyleUI

function ns.Footprint(key)
	local element = K.Setup.Layouts.Element(key)
	if element then
		return element.width, element.height, element.label
	end
	return nil
end

function ns.SetLive(key, live)
	K.Layout.SetLive(key, live and true or false)
end

function ns.Place(frame, key, limits)
	local layouts = K.Setup.Layouts
	local width, _, label = ns.Footprint(key)
	local saved = K.Store.Layout()[key]
	if key == "meters.damage" and saved and saved.width == 269 and saved.height == 158 and not (saved.anchor or saved.x or saved.y) then
		saved.width = width
	end
	K.Layout.Register(frame, key, layouts.Default(key), {
		label = label or key,
		module = ns.MODULE,
		resizable = true,
		minWidth = limits.minWidth,
		maxWidth = limits.maxWidth,
		minHeight = limits.minHeight,
		maxHeight = limits.maxHeight,
	})
end
