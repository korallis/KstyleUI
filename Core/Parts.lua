-- Parts.lua: runs a module's parts so one that throws while it starts is stopped again and left out, and the others keep running.
local _, ns = ...

local Parts = {}
ns.Parts = Parts

function Parts.New(list, start, stop)
	local started = {}
	local run = {}

	function run.Start(...)
		for _, part in ipairs(list) do
			local fn = part[start]
			if not fn or ns.Call(fn, ...) then
				started[#started + 1] = part
			elseif part[stop] then
				ns.Call(part[stop])
			end
		end
	end

	function run.Each(hook, ...)
		for _, part in ipairs(started) do
			local fn = part[hook]
			if fn then
				ns.Call(fn, ...)
			end
		end
	end

	function run.Stop()
		for i = #started, 1, -1 do
			local fn = started[i][stop]
			started[i] = nil
			if fn then
				ns.Call(fn)
			end
		end
	end

	return run
end
