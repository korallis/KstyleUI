-- Parts.lua: runs a module's parts so one that throws while it starts is stopped again and left out, and the others keep running.
local _, ns = ...

local Parts = {}
ns.Parts = Parts

local function Run(part, hook, ...)
	if type(hook) == "function" then
		return ns.Call(hook, part, ...)
	end
	local fn = part[hook]
	if not fn then
		return true
	end
	return ns.Call(fn, ...)
end

function Parts.New(list, start, stop)
	local started, failed = {}, {}
	local run = {}

	function run.Start(...)
		for _, part in ipairs(list) do
			if Run(part, start, ...) then
				failed[part] = nil
				started[#started + 1] = part
			else
				failed[part] = true
				Run(part, stop)
			end
		end
	end

	function run.Each(hook, ...)
		for _, part in ipairs(started) do
			Run(part, hook, ...)
		end
	end

	function run.Stop()
		for i = #started, 1, -1 do
			local part = started[i]
			started[i] = nil
			Run(part, stop)
		end
	end

	function run.Failed(part)
		return failed[part] == true
	end

	return run
end
