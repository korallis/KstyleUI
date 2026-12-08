-- test-cooldowns-restyle-secret-colours.lua: on Blizzard's restyled Cooldown Manager viewers, Blizzard may paint an icon with secret colours while its cooldown state is secret; the restyle's colour and refresh hooks leave Blizzard's colour as painted and raise no Lua error, under both HUD styles with Dim unusable on and off, and Quieter cooldowns quiets a plain cooling icon again once the restriction ends.
local C = dofile("Tools/regression/cooldowns_env.lua")
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local GROUPS = { "essential", "utility" }
local VIEWERS = { "EssentialCooldownViewer", "UtilityCooldownViewer" }

-- Blizzard at 9dc84f0: CooldownViewerConstants holds the colours RefreshIconColor paints an icon with
-- (Blizzard_CooldownViewer/CooldownViewer.lua:14-18); RefreshSpellCooldownInfo draws the sweep its cached values
-- describe (:1137) and RefreshOverlayGlow shows or hides the spell alert (:1235). The fake game gives each viewer
-- two spells.
local function Game(env)
	C.Game(env)
	local function Colour(r, g, b) return { r = r, g = g, b = b, a = 1 } end
	env.CooldownViewerConstants = {
		ITEM_USABLE_COLOR = Colour(1, 1, 1), ITEM_NOT_ENOUGH_MANA_COLOR = Colour(0.5, 0.5, 1), ITEM_NOT_USABLE_COLOR = Colour(0.4, 0.4, 0.4),
		ITEM_NOT_IN_RANGE_COLOR = Colour(0.64, 0.15, 0.15),
	}
	for _, name in ipairs(VIEWERS) do
		for _, item in ipairs(env._viewers[name]._items) do
			item.RefreshSpellCooldownInfo = function(self) self.Cooldown:SetDrawSwipe(self.cooldownShowSwipe) end
			item.RefreshOverlayGlow = function() end
			item.Icon:SetVertexColor(1, 1, 1, 1)
			item.isOnGCD, item.isOnActualCooldown, item.cooldownShowSwipe = false, true, true
		end
	end
end

local function Boot(style, usable)
	local saved = Effect.FreshSaved({ HudStyle = { style = style }, Cooldowns = { enabled = true, path = "reskin" } })
	local env, K = C.New({ saved = saved, setup = Game })
	if not K.Modules.IsRunning("Cooldowns") then C.Enable(env, K) end
	K.Options.Write("Cooldowns", "quietCooldown", true)
	for _, group in ipairs(GROUPS) do
		K.Options.Write("Cooldowns", group .. ".readyGlow", true)
		K.Options.Write("Cooldowns", group .. ".usable", usable)
	end
	env.RunTimers()
	return env, K
end

local function Items(env)
	local items = {}
	for _, name in ipairs(VIEWERS) do
		for _, item in ipairs(env._viewers[name]._items) do items[#items + 1] = item end
	end
	return items
end

-- Quieted(env, items, label): Blizzard paints each icon plain white while it is cooling, and the restyle draws it
-- darker. This shows Blizzard's paint reaches the restyle, so the silence of the secret paints below means something.
local function Quieted(env, items, label)
	for _, item in ipairs(items) do
		item.isOnActualCooldown, item.isOnGCD = true, false
		item.Icon:SetVertexColor(1, 1, 1, 1)
		env.RunTimers()
		local red = item.Icon:GetVertexColor()
		assert(not env.issecretvalue(red) and red < 1, label .. ": a plain cooling icon is not quieted (red " .. tostring(red) .. ")")
	end
end

-- Positive control: the stub's secrets throw when compared or multiplied, as the client's do.
local env0 = C.New({ setup = Game })
assert(not pcall(function() return env0.Secret(0.4) < 1 end), "a stub secret compares without error")
assert(not pcall(function() return env0.Secret(0.4) * 0.5 end), "a stub secret multiplies without error")

local painted = 0
for _, style in ipairs({ "medallions", "frames" }) do
	for _, usable in ipairs({ true, false }) do
		local label = style .. ", Dim unusable " .. (usable and "on" or "off")
		local env, K = Boot(style, usable)
		local items = Items(env)
		assert(#items == 4, label .. ": " .. #items .. " restyled cooldown icons, not 4")
		Quieted(env, items, label .. ", before the restriction")
		env._cdm.secretCooldowns = true
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		env.RunTimers()
		for _, item in ipairs(items) do
			for _, cooling in ipairs({ env.Secret(true), env.Secret(false), true, false }) do
				item.isOnActualCooldown, item.isOnGCD = cooling, env.Secret(true)
				item.Icon:SetVertexColor(env.Secret(0.4), env.Secret(0.4), env.Secret(0.4), env.Secret(1))
				item:RefreshSpellCooldownInfo()
				item:RefreshOverlayGlow(true)
				env.RunTimers()
				assert(env.issecretvalue((item.Icon:GetVertexColor())), label .. ": Blizzard's secret colour was replaced")
				painted = painted + 1
			end
		end
		env._cdm.secretCooldowns = false
		env.FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
		env.RunTimers()
		Quieted(env, items, label .. ", after the restriction")
		assert(#env._errors == 0 and K.ErrorCount() == 0, label .. ": " .. tostring(env._errors[1]))
	end
end
assert(painted == 64, painted .. " secret paints, not 64")
print("ok - test-cooldowns-restyle-secret-colours (" .. painted .. " secret paints)")
