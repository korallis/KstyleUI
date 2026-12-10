-- Init.lua: the KstyleUI_Skins addon table, which the module's files share, and its deep copy of a table.
local addonName, ns = ...

ns.addonName = addonName

local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = Copy(v)
	end
	return out
end

ns.Copy = Copy
