-- Dock.lua: Layout.Dock, the docks one HUD element offers another: the host registers the region a guest may sit against and how it makes room there, says when that may have changed, and each guest decides for itself whether to dock and holds its element out of Layout's placement while docked; and whether the Medallions action slab takes the fitted unit slabs' arms.
local _, ns = ...

local Layout = ns.Layout
local Dock = {}
Layout.Dock = Dock

local hosts = {}
local HOME = { "anchor", "x", "y", "width", "height", "scale", "attachTo" }
local HOME_SLACK = 0.5
local PLACE = { "anchor", "x", "y", "attachTo" }

function Dock.Offer(key, host)
	if type(host) ~= "table" or type(host.Anchor) ~= "function" or type(host.Reserve) ~= "function" then
		error("KstyleUI.Layout.Dock.Offer: the host needs Anchor and Reserve functions", 2)
	end
	hosts[key] = host
end

function Dock.Anchor(key)
	local host = hosts[key]
	return host and host.Anchor() or nil
end

function Dock.Reserve(key, width)
	local host = hosts[key]
	if host then
		host.Reserve(width)
	end
end

function Dock.Changed(key)
	ns.Callbacks.Fire("DockChanged", key)
end

function Dock.ChangedAll()
	for key in pairs(hosts) do
		Dock.Changed(key)
	end
end

function Dock.Hold(key, docked)
	local el = Layout.Element(key)
	if el then
		el.docked = docked == true or nil
	end
end

local function Matches(key, fields, slack)
	local el = Layout.Element(key)
	if not (el and el.settings and el.default) then return nil end
	for _, field in ipairs(fields) do
		local a, b = el.settings[field], el.default[field]
		if a ~= b and not (type(a) == "number" and type(b) == "number" and math.abs(a - b) < slack) then return false end
	end
	return true
end

function Dock.AtHome(key)
	return Matches(key, HOME, HOME_SLACK)
end

function Dock.AtDefaultPlace(key)
	return Matches(key, PLACE, 0)
end

local function BarAtHome(key)
	local el = Layout.Element(key)
	if not (el and el.settings and el.default) then return true end
	return el.frame:IsShown() and Dock.AtHome(key)
end

function Dock.SlabOpen()
	local bars = ns.Store.Module("ActionBars") or {}
	return ns.HudStyle.Current() == "medallions" and bars.enabled ~= false and bars.crest ~= false and ns.Setup.Layouts.SlabJoined(bars)
		and bars.extraBarsApplied ~= "rows" and bars.extraBarsApplied ~= "fives" and BarAtHome("actionbars.bar1") and BarAtHome("actionbars.bar2") or false
end
