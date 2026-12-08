-- test-settings-effect-groupframes-portrait-grid.lua: on the shipped pixel grid, where the live party header snaps each frame's size before laying it out, the portrait rows (Role rings, Ring opacity, Portrait zoom), the live party frames and the settings preview's party samples agree on whether a portrait fits, just above the boundary (103 x 48, which snaps to 103.3125 x 47.5 and fits) and just below it (102 x 48, which does not); positive control: where it fits, Role rings changes the live frames (round 4 review Major 2).
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

local problems = {}
-- At the shipped Interface size a pixel is 19/16 of a unit, and the live party header snaps each frame's width and
-- height to whole pixels before laying it out (Headers.lua OnGrid): 103 x 48 becomes 103.3125 x 47.5, which has room
-- for a portrait though 103 x 48 has not, and 102 x 48 becomes 102.125 x 47.5, which has none. With no outside debuff
-- lane, the live frames, the settings preview's party samples and the portrait rows must agree on both sides of that
-- boundary; where the portrait fits, Role rings acts on the live frames (the positive control; round 4 review Major 2).
local SNAPPED_ROWS = { "party.roleRing", "party.portraitRingAlpha", "party.portraitZoom" }

local function Snapped(style)
	local profile = E.Profile(style, { party = { width = 103, height = 48, portrait = true, auraPosition = "BOTTOMRIGHT" } })
	if style == "frames" then profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true } end
	local env, K, ns = E.G.New({ saved = Effect.FreshSaved(profile), size = "default", setup = function(e) e.SetCallLog(false) end })
	E.G.SetRoster(env, "party", E.Party())
	env.RunTimers()
	Effect.Resolve(env)
	local parent = env.CreateFrame("Frame", nil, K.Scale.Root())
	parent:SetSize(300, 420)
	local preview = K.Options.Preview(E.MODULE)(parent)
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, E.MODULE)) do rows[entry.row.key] = entry end
	local function Write(key, value)
		K.Options.Write(E.MODULE, key, value)
		env.RunTimers()
		preview:Refresh()
	end
	local function Portraits(frames)
		local shown, drawn = 0, 0
		for _, f in ipairs(frames) do
			if f:IsShown() then
				shown = shown + 1
				if f.parts and f.parts.portrait then drawn = drawn + 1 end
			end
		end
		return shown, drawn
	end
	for _, case in ipairs({ { width = 103, fits = true }, { width = 102, fits = false } }) do
		Write("party.width", case.width)
		local live = {}
		ns.Unit.ForEach(function(f)
			if f.kind == "party" and f.unit and f:IsVisible() and f ~= preview then live[#live + 1] = f end
		end)
		local label = style .. ", " .. case.width .. " x 48 on the shipped pixel grid: "
		local liveShown, liveDrawn = Portraits(live)
		local sampleShown, sampleDrawn = Portraits(preview.partyFrames)
		if liveShown == 0 or sampleShown == 0 then
			problems[#problems + 1] = label .. "positive control: " .. liveShown .. " live party frames and " .. sampleShown .. " preview samples shown"
		end
		local want = case.fits and "draw" or "do not draw"
		if liveDrawn ~= (case.fits and liveShown or 0) then
			problems[#problems + 1] = label .. liveDrawn .. " of " .. liveShown .. " live party frames draw a portrait; they " .. want .. " one"
		end
		if sampleDrawn ~= (case.fits and sampleShown or 0) then
			problems[#problems + 1] = label .. sampleDrawn .. " of " .. sampleShown .. " preview party samples draw a portrait, while the live frames " .. want .. " one"
		end
		for _, key in ipairs(SNAPPED_ROWS) do
			local shown = Effect.Shown(K, E.MODULE, rows[key])
			if (shown == "shown") ~= case.fits then
				problems[#problems + 1] = label .. key .. " is " .. shown .. " while the live frames " .. want .. " a portrait"
			end
		end
		if case.fits then
			local before = Effect.Snapshot(env)
			Write("party.roleRing", true)
			local _, count = Effect.Mismatch(before, Effect.Snapshot(env), 0)
			Write("party.roleRing", false)
			if count == 0 then problems[#problems + 1] = label .. "positive control: Role rings changes nothing on the live frames" end
		end
	end
end
for _, style in ipairs(E.STYLES) do Snapped(style) end
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames portrait rows follow the live pixel grid")
