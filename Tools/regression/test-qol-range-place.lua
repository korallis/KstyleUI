-- test-qol-range-place.lua: QoL's Target distance (DC-20261208-3) is on by default with every addon loaded, and the nameplate distance stays off
-- by default. Applying each Medallions layout (DPS, Tank, Healer, Birg) puts the number just above the target frame, centred on it
-- (on Birg's thin line, over the target's disc), meeting no other element, at 16:9 (all four) and ultrawide (DPS's link and Birg's disc); it follows the target frame when the player moves the
-- frame, and a number the player moved keeps its place when a layout is applied again. The setup window and the bags are windows the player opens, not the HUD.
local Suite = dofile("Tools/regression/suite_env.lua")

local LAYOUTS = { "DPS", "Tank", "Healer", "Birg" }
local SCREENS = { { 1920, 1080, LAYOUTS }, { 3440, 1440, { "DPS", "Birg" } } }

local px = 1
local function near(a, b) return math.abs(a - b) <= px + 1e-6 end

local function Rect(K, key)
	local l, b, w, h = K.Layout.Rect(key)
	return l and { l = l, b = b, w = w, h = h, r = l + w, t = b + h } or nil
end

local function Meets(a, b)
	return a.l < b.r and b.l < a.r and a.b < b.t and b.b < a.t
end

local function Apply(env, K, name)
	local choice = K.Setup.NewChoice()
	choice.layout, choice.hudStyle = name, "medallions"
	assert(K.Setup.Apply(choice), "Setup.Apply takes " .. name)
	env.RunTimers()
	assert(K.Store.Module("Layout").preset == name and K.HudStyle.Current() == "medallions", name .. " applied under Medallions")
end

-- Each layout boots its own suite: every Setup.Apply keeps a few hundred MB alive in the stubs, so one boot per layout keeps the peak to one.
local function Boot(screen, name)
	local env, K = Suite.New(nil, screen[1], screen[2])
	env.RunTimers()
	px = K.Scale.Pixel(1)
	Apply(env, K, name)
	assert(K.Modules.IsRunning("QoL"), "the setup turns QoL on")
	assert(K.Options.Read("QoL", "rangeText") == true, "Target distance is on by default")
	assert(K.Store.Defaults("Nameplates").target.distance == false, "the nameplate distance stays off by default")
	assert(K.Layout.Element("qol.range") and K.Layout.Live("qol.range"), "the number is a live Layout element")
	return env, K
end

local function Done(env, K, where)
	assert(#env._errors == 0 and K.ErrorCount() == 0, where .. ": raised " .. tostring(env._errors[1]))
	collectgarbage("collect")
end

local placed, apart = 0, 0

for _, screen in ipairs(SCREENS) do
	local where = screen[1] .. "x" .. screen[2]
	for _, name in ipairs(screen[3]) do
		local env, K = Boot(screen, name)
		local gap = K.Tokens.Size("gapSmall")
		local range, target = Rect(K, "qol.range"), Rect(K, "unitframes.target")
		assert(range and target, name .. " at " .. where .. ": both elements have a rectangle")
		local centre, floor = target.l + target.w / 2, target.t + gap
		local disc = K.Setup.Layouts.Metric(name, "disc")
		if disc then
			centre, floor = target.r, target.b + target.h / 2 + disc / 2 + gap
		end
		assert(near(range.l + range.w / 2, centre), string.format("%s at %s: centred on the target at %.2f, got %.2f", name, where, centre, range.l + range.w / 2))
		assert(near(range.b, floor), string.format("%s at %s: just above the target at %.2f, got %.2f", name, where, floor, range.b))
		for _, element in ipairs(K.Layout.Elements()) do
			local hud = element.module ~= nil and not element.key:match("^bags%.")
			local other = hud and element.key ~= "qol.range" and element.live and K.Layout.Get(element.key).shown ~= "never" and Rect(K, element.key)
			if other and other.w > 0 and other.h > 0 then
				assert(not Meets(range, other), string.format("%s at %s: the number meets %s", name, where, element.key))
				apart = apart + 1
			end
		end
		local L, class, rw, rh = K.Setup.Layouts, K.Scale.Aspect(), K.Layout.RootSize()
		local medal, cy = L.Medals(name, "medallions")["unitframes.target"], target.b + target.h / 2
		local left = disc and target.r - medal.d / 2 or target.r + K.Tokens.Size("gapMedium")
		assert(not Meets(range, { l = left, b = cy - medal.d / 2, r = left + medal.d, t = cy + medal.d / 2 }), name .. " at " .. where .. ": the number meets the target's medallion")
		local enabled = L.Enabled(name, K.Store.Profile())
		for key, place in pairs(L.Positions(name, "medallions", class)) do
			local w, h, ox, oy = L.Footprint(name, key, class, "medallions")
			if enabled[key] and key ~= "unitframes.target" and w and h and w > 0 and h > 0 then
				local l, b, r, t = L.Rect({ key = key, width = w, height = h, offsetX = ox, offsetY = oy }, place, rw, rh, "medallions")
				assert(not Meets(range, { l = l, b = b, r = r, t = t }), string.format("%s at %s: the number meets %s's place in the layout", name, where, key))
				apart = apart + 1
			end
		end
		placed = placed + 1
		local function Over(why)
			range, target = Rect(K, "qol.range"), Rect(K, "unitframes.target")
			local x, y = target.l + target.w / 2, target.t + gap
			if disc then x, y = target.r, target.b + target.h / 2 + disc / 2 + gap end
			assert(near(range.l + range.w / 2, x) and near(range.b, y), string.format("%s at %s: %s, the number at %.1f, %.1f, wanted %.1f, %.1f", name, where, why, range.l + range.w / 2, range.b, x, y))
		end
		if screen == SCREENS[1] and name == "Birg" then
			-- Rule 9 (decisions 15:55): on Birg the number is linked to the target frame too, so a moved frame takes it along, over its disc.
			K.Layout.Update("unitframes.target", { anchor = "CENTER", x = -300, y = 120 }, true)
			env.RunTimers()
			Over("the number follows the moved target frame and stays over its disc")
		end
		if screen == SCREENS[1] and name == "DPS" then
			-- The number follows its target frame when the player moves the frame, and a number the player moved keeps its place when a layout is applied.
			K.Layout.Update("unitframes.target", { anchor = "CENTER", x = -300, y = 120 }, true)
			env.RunTimers()
			Over("the number follows the moved target frame")
			-- Rule 10: a named layout saved with the frame moved and applied again keeps the number linked to it.
			assert(K.Profiles.SaveLayout("Sample"), "the layout saves under a name")
			K.Layout.ApplyNamed(K.Profiles.Layouts().Sample)
			env.RunTimers()
			Over("a named layout saved and applied again keeps the link")
			K.Layout.ApplyNamed(nil)
			env.RunTimers()
			K.Layout.Reset("unitframes.target")
			K.Layout.Update("qol.range", { anchor = "CENTER", x = 40, y = -60 }, true)
			env.RunTimers()
			local moved = Rect(K, "qol.range")
			Apply(env, K, "Tank")
			local kept = Rect(K, "qol.range")
			assert(near(kept.l, moved.l) and near(kept.b, moved.b), "a moved number keeps its place when a layout is applied")
		end
		Done(env, K, name .. " at " .. where)
	end
end

-- Review round 1 (DC-20261208-3), finding 2: a save from before qol.range had a Medallions place keeps the player's move and scale, on login
-- and after a layout is applied again.
local upgraded = 0
do
	local saved = {
		version = 51, characters = {}, account = { setupSeen = true }, devlog = {},
		profiles = { Default = { QoL = { enabled = true }, HudStyle = { style = "medallions" }, Layout = { preset = "DPS" } } },
		layouts = { Default = { ["qol.range"] = { anchor = "CENTER", x = 40, y = -60, scale = 1.2 } } },
	}
	saved.account.namedLayouts = { Mine = { ["qol.range"] = { anchor = "CENTER", x = -90, y = 0 } } }
	local env, K = Suite.New(saved, 1920, 1080)
	env.RunTimers()
	px = K.Scale.Pixel(1)
	local function Kept(why)
		local s, r, rw, rh = K.Layout.Get("qol.range"), Rect(K, "qol.range"), K.Layout.RootSize()
		assert(s and r, why .. ": the readout is a Layout element")
		assert(s.anchor == "CENTER" and near(s.x, 40) and near(s.y, -60) and near(s.scale, 1.2), string.format("%s: the saved place and scale, got %s %s %s at %s", why, tostring(s.anchor), tostring(s.x), tostring(s.y), tostring(s.scale)))
		assert(near(r.l + r.w / 2, rw / 2 + 40) and near(r.b + r.h / 2, rh / 2 - 60), why .. ": the saved rectangle")
		upgraded = upgraded + 1
	end
	Kept("on login")
	Apply(env, K, "DPS")
	Kept("after DPS is applied again")
	-- Rule 11 (adversary 1, named layout): a named layout saved before the change captured the number at its old default; migration 52 leaves that
	-- default out of the Medallions entry, so applying the named layout puts the number just above the target frame, not near the screen centre.
	K.Layout.ApplyNamed(K.Store.Account().namedLayouts.Mine)
	env.RunTimers()
	local r, t = Rect(K, "qol.range"), Rect(K, "unitframes.target")
	assert(near(r.l + r.w / 2, t.l + t.w / 2) and near(r.b, t.t + K.Tokens.Size("gapSmall")), string.format("the old named layout applied: the number just above the target, got %.1f, %.1f", r.l + r.w / 2, r.b))
	Done(env, K, "an old save")
end

-- GPT r4 (Major): a player's saved side link wins whole over Birg's preset point. A version-51 save attached Target distance below the player
-- frame at a 6-unit gap; through load, migration 52 and Birg applied, it stays centred below the player frame at that gap.
do
	local saved = {
		version = 51, characters = {}, account = { setupSeen = true }, devlog = {},
		profiles = { Default = { QoL = { enabled = true }, HudStyle = { style = "medallions" }, Layout = { preset = "DPS" } } },
		layouts = { Default = { ["qol.range"] = { attachTo = "unitframes.player", side = "below", offset = 6 } } },
	}
	local env, K = Suite.New(saved, 1920, 1080)
	env.RunTimers()
	px = K.Scale.Pixel(1)
	Apply(env, K, "Birg")
	local s, r, p = K.Layout.Get("qol.range"), Rect(K, "qol.range"), Rect(K, "unitframes.player")
	assert(s.attachTo == "unitframes.player" and s.side == "below" and s.offset == 6 and s.link == nil, "the saved side link stands, with no preset point")
	assert(near(r.l + r.w / 2, p.l + p.w / 2) and near(r.t, p.b - 6), string.format("Birg: centred below the player frame at the saved gap, got %.1f, %.1f, wanted %.1f, %.1f", r.l + r.w / 2, r.t, p.l + p.w / 2, p.b - 6))
	Done(env, K, "a saved side link")
end

print(string.format("qol range place ok: %d layout places just above the target, %d element pairs apart, an old save kept %d times", placed, apart, upgraded))
