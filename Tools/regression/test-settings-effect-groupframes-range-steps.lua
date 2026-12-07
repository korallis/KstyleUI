-- test-settings-effect-groupframes-range-steps.lua: the Out of range opacity slider a player sees draws every step it offers on the member out of range, live, with Readable names and numbers on and off, under both HUD styles; exactly one such slider shows in each case.
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local MODULE, LABEL = "GroupFrames", "Out of range opacity"

-- Faintest(env) -> the lowest opacity drawn on a visible party member; only one member is out of range.
local function Faintest(env)
	local lowest = 1
	env._addons.KstyleUI_GroupFrames.Unit.ForEach(function(f)
		local alpha = f.unit and f:IsVisible() and f:GetAlpha()
		if alpha and env.issecretvalue(alpha) then alpha = env.Reveal(alpha) end
		if alpha then lowest = math.min(lowest, alpha) end
	end)
	return lowest
end

local problems, steps = {}, 0
for _, style in ipairs(E.STYLES) do
	for _, readable in ipairs({ true, false }) do
		local label = style .. ", Readable names and numbers " .. (readable and "on" or "off")
		local members = E.Party()
		members[2].inRange = false
		local env, K = E.Boot("party", members)(Effect.FreshSaved(E.Profile(style, { readable = { text = readable } })))
		local shown = {}
		for _, entry in ipairs(Effect.Rows(K, MODULE)) do
			if entry.row.label == LABEL and Effect.Shown(K, MODULE, entry) == "shown" then shown[#shown + 1] = entry.row end
		end
		if #shown ~= 1 then
			problems[#problems + 1] = label .. ": " .. #shown .. " " .. LABEL .. " sliders show, not one"
		else
			local row = shown[1]
			for i = 0, math.floor((row.max - row.min) / row.step + 0.5) do
				local value = row.min + i * row.step
				K.Options.Write(MODULE, row.key, value)
				env.RunTimers()
				local drawn = Faintest(env)
				steps = steps + 1
				if math.abs(drawn - value) > 1e-6 then
					problems[#problems + 1] = string.format("%s: %s %.2f draws %.2f", label, row.key, value, drawn)
				end
			end
		end
	end
end
assert(steps > 0, "positive control: no slider step was tried")
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames Out of range opacity draws every step ok (" .. steps .. " steps)")
