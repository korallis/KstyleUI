-- Lineup.lua: the ordered entries each mirrored tracked buff row and the custom bar group show and which of them draw as cooldown bars: active buffs first, then inactive or missing ones, or every buff in its own place with blanks; the tracked bars' cooldown bars after their buffs; the group's listed spells in list order, then the bars it adds; while auras are restricted a row keeps its last buffs and only the tracked bars' cooldown bars change.
local _, ns = ...

local Settings, Rules, Grid, Data = ns.Settings, ns.Rules, ns.Grid, ns.Data

local Lineup = {}
ns.Lineup = Lineup

local EMPTY = Rules.EMPTY
local COOLDOWN_LIST = { "essential", "utility" }
local RANKED = { "bars", "essential", "utility" }

local cooldownBars, held, picked, order = {}, {}, {}, {}
local ordered = false

local function Empty(set)
	for key in pairs(set) do
		set[key] = nil
	end
end

local function Unknown(rule)
	return type(rule.talent) == "string" and not Rules.Known(rule.talent)
end

local function Shows(cfg, entry)
	local rule, active = Rules.For(entry), entry.auraID ~= nil
	if rule.hide then return false, not rule.shift end
	if rule.missing then return not active, not rule.shift end
	return active or cfg.inactive, true
end

function Lineup.Buffs(cfg, list, out, blank)
	Empty(out)
	Empty(blank)
	for pass = 1, (cfg.keepPlace or not (cfg.inactive or Settings.current.rules.missing ~= "")) and 1 or 2 do
		for _, entry in ipairs(list) do
			local show, slot = Shows(cfg, entry)
			if cfg.keepPlace and (show or slot) then
				out[#out + 1], blank[entry] = entry, not show or nil
			elseif show and (entry.auraID ~= nil) == (pass == 1) then
				out[#out + 1] = entry
			end
		end
	end
	while blank[out[#out]] and #out > Grid.Capacity(cfg) do
		blank[out[#out]], out[#out] = nil, nil
	end
end

function Lineup.IsCooldown(entry)
	return cooldownBars[entry] == true
end

function Lineup.HasCooldowns()
	return next(cooldownBars) ~= nil
end

function Lineup.ForgetOrder()
	ordered = false
end

local function Order(lists)
	ordered = true
	Empty(order)
	for _, group in ipairs(RANKED) do
		for _, entry in ipairs(lists[group] or EMPTY) do
			local rank = Rules.For(entry).group
			if rank then
				local j = #order
				while j > 0 and Rules.For(order[j]).group > rank do order[j + 1], j = order[j], j - 1 end
				order[j + 1] = entry
			end
		end
	end
end

local function Claim(out, list, auto)
	Empty(picked)
	for _, entry in ipairs(out) do
		local rule = Rules.For(entry)
		if auto or rule.group then picked[entry] = not Unknown(rule) and (rule.group or true) end
	end
	local assigned = 0
	for _, entry in ipairs(list) do
		local rule = Rules.For(entry)
		if (auto or rule.group) and not rule.hide and not Unknown(rule) then assigned = assigned + 1 end
	end
	return assigned
end

local function Hold(custom)
	for _, entry in ipairs(custom) do held[entry] = cooldownBars[entry] end
end

local function AddCooldownBars(out, custom, readable, lists, live)
	local rules, assigned = Settings.current.rules, 0
	while cooldownBars[out[#out]] do out[#out] = nil end
	Empty(cooldownBars)
	for entry in pairs(held) do cooldownBars[entry] = true end
	for _, group in ipairs((rules.cdBars ~= "" or rules.group ~= "") and COOLDOWN_LIST or EMPTY) do
		for _, entry in ipairs(live(group) and lists[group] or EMPTY) do
			local rule = Rules.For(entry)
			if Data.Shown(entry) and (rule.cdBars or rule.group) and not rule.hide and not Unknown(rule) then
				if not (custom and rule.group) then
					if rule.cdBars then out[#out + 1], cooldownBars[entry] = entry, true end
				elseif readable then
					picked[entry], cooldownBars[entry], assigned = rule.group, true, assigned + 1
				end
			end
		end
	end
	return assigned
end

local function Fill(custom, out, lists)
	if not ordered then Order(lists) end
	for _, entry in ipairs(order) do
		if picked[entry] then custom[#custom + 1] = entry end
	end
	local kept = 0
	for _, entry in ipairs(out) do
		if picked[entry] == nil then
			kept = kept + 1
			out[kept] = entry
		elseif picked[entry] == true then
			custom[#custom + 1] = entry
		end
	end
	for i = #out, kept + 1, -1 do out[i] = nil end
end

function Lineup.Bars(out, custom, list, lists, live)
	local readable, assigned = list ~= nil, 0
	Empty(held)
	if custom and readable then
		Empty(custom)
		assigned = Claim(out, list, Settings.current.custom.autoAdd)
	elseif custom then
		Hold(custom)
	end
	assigned = assigned + AddCooldownBars(out, custom, readable, lists, live)
	if custom and readable then
		Fill(custom, out, lists)
		return assigned
	end
end
