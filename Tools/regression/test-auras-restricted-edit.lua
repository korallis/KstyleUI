-- test-auras-restricted-edit.lua: aura rows edited while auras are secret, out of combat: the filter, candidates and capacity reach each engine container at once (it has no access restriction) while no button is restyled; a weapon enchantment event in the restriction changes only the buff row's count; the restriction-change event that lifts it restyles every button of every row exactly once with the edited look, and a later restriction-change event with nothing waiting restyles nothing.
local A = dofile("Tools/regression/auras_env.lua")
local env, K, ns = A.New()
K.Modules.Enable("Auras")
env.RunTimers()

local function write(key, value)
	K.Options.Write("Auras", key, value)
	env.RunTimers()
end

write("debuffs.typeIcon", "TOPLEFT")
local buffs, debuffs = ns.Panel.Group("buffs"), ns.Panel.Group("debuffs")
local buffRow, helpful = A.Container(env, "HELPFUL")
local harmful = select(2, A.Container(env, "HARMFUL"))
assert(#buffs.buttons > 0 and #debuffs.buttons > 0, "both rows have buttons")

local styled = {}
local style = ns.Button.Style
ns.Button.Style = function(entry, ctx)
	styled[entry] = (styled[entry] or 0) + 1
	return style(entry, ctx)
end

local function Styles()
	local total, once = 0, true
	for _, desc in ipairs({ buffs, debuffs }) do
		for _, entry in ipairs(desc.buttons) do
			total = total + (styled[entry] or 0)
			once = once and styled[entry] == 1
		end
	end
	return total, once
end

local checks, valid = 0, env.AuraUtil.IsValidFilterString
env.AuraUtil.IsValidFilterString = function(...)
	checks = checks + 1
	return valid(...)
end

-- The restriction starts out of combat; nothing waits yet, so its event restyles nothing.
env._aurasSecret = true
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
assert(Styles() == 0, "a restriction with nothing waiting restyles nothing")

-- Edits while restricted: the containers take the filter, candidates and capacity at once; the buttons wait.
local capacity = helpful.maxFrameCount
write("buffs.show", "important")
write("buffs.timed", true)
write("debuffs.dispellable", true)
write("buffs.rows", 2)
write("debuffs.typeIcon", "BOTTOMRIGHT")
assert(helpful.filter == "HELPFUL|IMPORTANT", "the buff filter reaches the container at once: " .. tostring(helpful.filter))
assert(helpful.candidateFilters and helpful.candidateFilters.maxDuration, "the timed-only candidates reach the container at once")
assert(harmful.filter == "HARMFUL|RAID", "the debuff filter reaches the container at once: " .. tostring(harmful.filter))
assert(helpful.maxFrameCount ~= capacity and helpful.maxFrameCount == buffs.capacity, "the capacity reaches the container at once")
assert(Styles() == 0, "no button is restyled while auras are secret")
assert(debuffs.buttons[1].typeIcon._points[1][1] == "TOPLEFT", "the type icon waits for the lift")

-- A weapon enchantment event while restricted changes only the count and builds no filter.
local SETTERS = { "SetAuraGroupLayout", "SetAuraGroupSortMethod", "SetAuraGroupFilterString", "SetAuraGroupCandidateFilters", "SetAuraGroupMaxFrameCount" }
local writes, setters = {}, {}
for _, name in ipairs(SETTERS) do
	local set = buffRow[name]
	setters[name], writes[name] = set, 0
	buffRow[name] = function(...)
		writes[name] = writes[name] + 1
		return set(...)
	end
end
checks = 0
local filter, room = helpful.filter, helpful.maxFrameCount
env._enchants[env.INVSLOT_MAINHAND] = { enchantID = 1, hasExpirationTime = true, remainingTimeMs = 60000 }
env.FireEvent("WEAPON_ENCHANT_CHANGED")
env.RunTimers()
for _, name in ipairs(SETTERS) do
	buffRow[name] = setters[name]
	assert(writes[name] == (name == "SetAuraGroupMaxFrameCount" and 1 or 0), "an enchantment event writes only the buff count, not " .. writes[name] .. " " .. name)
end
assert(helpful.maxFrameCount == room - 1, "a main-hand enchantment takes one buff place at once, " .. helpful.maxFrameCount .. " of " .. room)
assert(checks == 0 and helpful.filter == filter, "an enchantment event builds no filter")
assert(Styles() == 0, "an enchantment event restyles no button")

-- The lift: its event restyles each button once, after the frame it arrives in.
env._aurasSecret = false
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
assert(Styles() == 0, "the restyle waits a frame after the lift event")
env.RunTimers()
local total, once = Styles()
assert(once, "every button is restyled exactly once after the lift, " .. total .. " restyles in all")
assert(debuffs.buttons[1].typeIcon._points[1][1] == "BOTTOMRIGHT", "the type icon takes the edited corner")

-- A later restriction-change event with nothing waiting restyles nothing.
env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
env.RunTimers()
assert(Styles() == total, "a lift with nothing waiting restyles nothing")

env.AuraUtil.IsValidFilterString = valid
ns.Button.Style = style
assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("test-auras-restricted-edit: ok")
