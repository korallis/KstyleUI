-- test-settings-effect-groupframes-pin-sizes.lua: Missing buff size, Dispel type icon size and Combat icon size grey exactly where no shown frame has room to draw them larger than their smallest size.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local MODULE = "GroupFrames"
-- Each size, the frame region it sizes and the setting that shows that region. Group Frames caps a pinned icon at the
-- frame's pin room (Style.PinRoom), so a slider whose smallest size already fills the room changes nothing.
local SIZES = {
	{ key = "reminders.size", region = "reminder" },
	{ key = "dispel.iconSize", region = "typeIcon" },
	{ key = "icons.combatSize", region = "combatIcon" },
}
local PROFILE = { icons = { combat = true }, dispel = { icon = "TOPLEFT" }, reminders = { place = "TOPRIGHT" } }

-- Sizes(env, ns, region) -> each shown frame's drawn size of that region, keyed by unit, and how many frames drew it.
-- The dispel type texture belongs to the engine's aura slot, whose size the stub keeps secret; the test reads through.
local function Sizes(env, ns, region)
	local out, count = {}, 0
	ns.Unit.ForEach(function(f)
		local r = f[region]
		if f.parts and f:IsVisible() and r then
			local width = r:GetWidth()
			out[f.unit] = env.issecretvalue(width) and env.Reveal(width) or width
			count = count + 1
		end
	end)
	return out, count
end

local function Write(env, K, key, value)
	K.Options.Write(MODULE, key, value)
	env.RunTimers()
end

local problems, acted, dead = {}, {}, {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, kind in ipairs({ "party", "raid" }) do
		local context = style .. " " .. kind
		local env, K, ns = E.Boot(kind, kind == "raid" and E.Raid(10) or E.Party())(Effect.FreshSaved(E.Profile(style, PROFILE)))
		local rows = {}
		for _, entry in ipairs(Effect.Rows(K, MODULE)) do rows[entry.row.key] = entry end
		for _, size in ipairs(SIZES) do
			local entry = assert(rows[size.key], size.key .. " has a settings row")
			local row, before = entry.row, K.Options.Read(MODULE, size.key)
			Write(env, K, size.key, row.min)
			local low, count = Sizes(env, ns, size.region)
			Write(env, K, size.key, row.max)
			local high = Sizes(env, ns, size.region)
			local acts = false
			for unit, width in pairs(low) do acts = acts or high[unit] ~= width end
			Write(env, K, size.key, before)
			if count == 0 then
				problems[#problems + 1] = context .. ": positive control: no shown frame draws " .. size.region
			end
			local shown = Effect.Shown(K, MODULE, entry)
			local want = acts and "shown" or "disabled"
			if shown ~= want then
				problems[#problems + 1] = context .. ": " .. size.key .. " is " .. shown .. " where writing " .. row.min .. " then " .. row.max .. (acts and " resizes" or " resizes nothing")
			end
			if acts then acted[context] = true else dead[context] = true end
		end
		assert(#env._errors == 0 and K.ErrorCount() == 0, context .. ": " .. tostring(env._errors[1]))
	end
end
-- Positive controls: Medallions party bars are shorter than every smallest size (Codex round 1 #23), and Frames party
-- bars leave room above it, so both outcomes are measured.
if not dead["medallions party"] then problems[#problems + 1] = "positive control: every size resizes on Medallions party frames" end
if not acted["frames party"] then problems[#problems + 1] = "positive control: no size resizes on Frames party frames" end
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames pinned icon sizes grey where they cannot act ok")
