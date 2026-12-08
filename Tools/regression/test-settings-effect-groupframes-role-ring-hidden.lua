-- test-settings-effect-groupframes-role-ring-hidden.lua: a role ring saved on with party portraits off, where its row is hidden, draws nothing: the party frames load as they do with it off under both HUD styles, names on the bar and above it (positive control: with portraits on the ring changes the frames); and with portraits on but no room for one, Role rings, Ring opacity, Portrait zoom and Thin-line party frames hide and draw nothing, live or loaded, while widened frames show and act (round 4 G2); and with Role rings on, the ring takes every party frame's portrait, a member with no role included, so Portrait zoom hides and draws nothing (positive control: with them off it acts).
local E = dofile("Tools/regression/groupframes_effect_env.lua")
local Effect = E.Effect

-- Load(style, party) -> the snapshot of a fresh load of a party of five with these saved party settings; on Frames the
-- look mark says Frames turned portraits off when picked, so the load keeps the saved choice.
local function Load(style, party)
	local profile = E.Profile(style, { party = party })
	if style == "frames" then profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true } end
	local env = E.Boot("party", E.Party())(Effect.FreshSaved(profile))
	env.RunTimers()
	return Effect.Snapshot(env)
end

local problems = {}
for _, style in ipairs(E.STYLES) do
	for _, layout in ipairs({ "INSIDE", "ABOVE" }) do
		local label = style .. ", names " .. (layout == "INSIDE" and "on the bar" or "above it")
		local ring = Load(style, { portrait = true, textLayout = layout, roleRing = true })
		local _, count = Effect.Mismatch(ring, Load(style, { portrait = true, textLayout = layout, roleRing = false }))
		if count == 0 then problems[#problems + 1] = label .. ", portraits on: positive control: a role ring changes nothing" end
		local hidden = Load(style, { portrait = false, textLayout = layout, roleRing = true })
		local diff, differ = Effect.Mismatch(hidden, Load(style, { portrait = false, textLayout = layout, roleRing = false }), 4, { "ring on only:", "ring off only:" })
		if differ > 0 then
			problems[#problems + 1] = label .. ", portraits off: a role ring saved on still changes " .. differ .. " lines:\n    " .. table.concat(diff, "\n    ")
		end
	end
end

-- With portraits on, a party frame 40 wide and 120 high has no room for a portrait beside its bar (Geometry.Button), so
-- no portrait or ring stands: Role rings, Ring opacity, Portrait zoom and Thin-line party frames hide, writing each
-- changes nothing, and a fresh load with all four saved draws as one without them (the loop above shows a saved ring
-- reaching a fresh load). Widened to 320 the portrait fits: each row shows and its write changes the frames (the
-- positive control). Thin-line party frames are Medallions' own, so under Frames that row stays hidden (round 4 G2).
local PORTRAIT_ROWS = {
	{ key = "party.roleRing", value = true },
	{ key = "party.portraitRingAlpha", value = 0.3 },
	{ key = "party.portraitZoom", value = 0.25 },
	{ key = "party.line", value = true },
}
local NARROW, WIDE = 40, 320

local function Party(width, withRows)
	local party = { width = width, height = 120, portrait = true, textLayout = "ABOVE" }
	for _, case in ipairs(withRows and PORTRAIT_ROWS or {}) do party[case.key:match("%.(.+)$")] = case.value end
	return party
end

local function PortraitRoom(style)
	local _, loaded = Effect.Mismatch(Load(style, Party(NARROW, true)), Load(style, Party(NARROW, false)))
	if loaded > 0 then
		problems[#problems + 1] = style .. ", " .. NARROW .. " wide: the four rows saved on still change " .. loaded .. " lines on a fresh load"
	end
	local profile = E.Profile(style, { party = Party(NARROW, false) })
	if style == "frames" then profile.HudStyle.look = { ["GroupFrames.party.portrait"] = true } end
	local env, K, ns = E.Boot("party", E.Party())(Effect.FreshSaved(profile))
	Effect.Resolve(env)
	local rows = {}
	for _, entry in ipairs(Effect.Rows(K, E.MODULE)) do rows[entry.row.key] = entry end
	local function Write(key, value)
		K.Options.Write(E.MODULE, key, value)
		env.RunTimers()
	end
	local function Measure(width)
		for _, case in ipairs(PORTRAIT_ROWS) do
			local acts = width == WIDE and not (case.key == "party.line" and style == "frames")
			local shown = Effect.Shown(K, E.MODULE, rows[case.key])
			local original = K.Options.Read(E.MODULE, case.key)
			local before = Effect.Snapshot(env)
			Write(case.key, case.value)
			local _, count = Effect.Mismatch(before, Effect.Snapshot(env), 0)
			Write(case.key, original)
			local label = style .. ", " .. width .. " wide: " .. case.key .. " is " .. shown .. " and its write changes " .. count .. " lines"
			if acts and (shown ~= "shown" or count == 0) then
				problems[#problems + 1] = label .. "; positive control: it shows and acts where a portrait fits"
			elseif not acts and (shown == "shown" or count > 0) then
				problems[#problems + 1] = label .. "; it must hide and change nothing where no portrait stands"
			end
		end
	end
	Measure(NARROW)
	Write("party.width", WIDE)
	Measure(WIDE)

	-- With Role rings on, the ring stands in the portrait's place on every party frame (Style.lua LayoutPortrait), a
	-- member with no assigned role included, so Portrait zoom hides and changes nothing; with them off the zoom shows and
	-- acts on the same roster (the positive control).
	local roleless = E.Party()
	for _, member in ipairs(roleless) do member.role = "NONE" end
	local rosters = {
		{ label = "roles assigned", members = E.Party(), you = { name = "Tester", class = "HUNTER", role = "DAMAGER" } },
		{ label = "no roles", members = roleless, you = { name = "Tester", class = "HUNTER", role = "NONE" } },
	}
	local function Zoom()
		local shown = Effect.Shown(K, E.MODULE, rows["party.portraitZoom"])
		local before = Effect.Snapshot(env)
		Write("party.portraitZoom", 0.25)
		local _, count = Effect.Mismatch(before, Effect.Snapshot(env), 0)
		Write("party.portraitZoom", 0)
		return shown, count
	end
	for _, roster in ipairs(rosters) do
		E.G.SetRoster(env, "party", roster.members, roster.you)
		env.RunTimers()
		local label = style .. ", " .. WIDE .. " wide, " .. roster.label .. ": "
		Write("party.roleRing", true)
		local frames, rings = 0, 0
		ns.Unit.ForEach(function(f)
			if f.kind == "party" and f.unit and f:IsVisible() then
				frames = frames + 1
				if f.showRoleRing then rings = rings + 1 end
			end
		end)
		if frames == 0 or rings ~= frames then
			problems[#problems + 1] = label .. "positive control: role rings stand on " .. rings .. " of " .. frames .. " party frames"
		end
		local shown, count = Zoom()
		if shown == "shown" or count > 0 then
			problems[#problems + 1] = label .. "role rings on: party.portraitZoom is " .. shown .. " and its write changes " .. count .. " lines; it must hide and change nothing where the ring stands"
		end
		Write("party.roleRing", false)
		shown, count = Zoom()
		if shown ~= "shown" or count == 0 then
			problems[#problems + 1] = label .. "role rings off: party.portraitZoom is " .. shown .. " and its write changes " .. count .. " lines; positive control: it shows and acts on the portraits"
		end
	end
end
for _, style in ipairs(E.STYLES) do PortraitRoom(style) end
assert(#problems == 0, #problems .. " problems:\n  " .. table.concat(problems, "\n  "))
print("group frames hidden Role rings draw nothing")
