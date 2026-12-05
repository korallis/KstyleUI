-- Dock.lua: Layout.Dock, the docks one HUD element offers another: the host registers the region a guest may sit against and how it makes room there, says when that may have changed, and each guest decides for itself whether to dock.
local _, ns = ...

local Dock = {}
ns.Layout.Dock = Dock

local hosts = {}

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
