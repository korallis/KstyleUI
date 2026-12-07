-- test-groupframes-tooltip-anchor.lua: a party member's tooltip opens at the default tooltip anchor only where Blizzard's anchor helper and the tooltip have all they need; otherwise hovering skips it, logged, with the highlight kept, no Lua error and no tooltip left open (DC-20261207-14).
local G = dofile("Tools/regression/group_env.lua")
local GT = G.GT

local MODULE = "GroupFrames"

local env, K, ns = G.New()
G.SetRoster(env, "party", { { name = "Thaldren", class = "WARRIOR" }, { name = "Elunara", class = "PRIEST" } })
K.Modules.Enable(MODULE)
env.RunTimers()

local function write(key, value)
	K.Options.Write(MODULE, key, value)
	env.RunTimers()
end

local member
ns.Unit.ForEach(function(f) if f.unit == "party1" then member = f end end)
assert(member, "the party has a frame for party1")
local button, tip = member.owner, env.GameTooltip
local function enter() button:GetScript("OnEnter")(button) end
local function leave() button:GetScript("OnLeave")(button) end
local function noErrors(where)
	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
	assert(K.ErrorCount() == 0, where .. ": KstyleUI caught an error")
end

-- With everything present, hovering opens the member's tooltip at the default anchor, and leaving closes it.
enter()
local shown = GT.Shown(tip)
assert(shown and shown.owner == button and shown.unit == "party1" and shown.lines[1] == "Thaldren",
	"hovering a member opens its unit tooltip")
assert(shown.anchor == env.GameTooltipDefaultContainer, "the tooltip sits at the default tooltip anchor")
assert(member.hovered, "hovering lights the member's highlight")
leave()
assert(GT.Shown(tip) == nil and not member.hovered, "leaving closes the tooltip and clears the highlight")
noErrors("hovering a member")

-- Never opens no tooltip and keeps the highlight.
write("tooltip.mode", "NEVER")
enter()
assert(GT.Shown(tip) == nil and member.hovered, "under Never hovering lights the member and opens no tooltip")
leave()
write("tooltip.mode", "ALWAYS")

-- Anything Blizzard's anchor helper or the member tooltip needs, missing, skips the tooltip and nothing else: the
-- highlight lights and clears, no tooltip opens or is left open, combat starting under the pointer leaves none, and the
-- skip is logged. IsOwned and Hide are how leaving and a combat start close it.
GT.CheckSkips(env, K, { "SetUnit", "AddLine", "Show", "IsOwned", "Hide" }, {
	name = "a party member",
	enter = enter,
	held = function()
		env.SetCombat(true)
		env.SetCombat(false)
	end,
	leave = leave,
	lit = function() return member.hovered == true end,
})

-- Everything back, the tooltip opens again.
enter()
assert(GT.Shown(tip) and GT.Shown(tip).owner == button, "with everything back the member tooltip opens again")
leave()
noErrors("everything back")

print("test-groupframes-tooltip-anchor: ok")
