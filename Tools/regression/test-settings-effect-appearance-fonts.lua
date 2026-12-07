-- test-settings-effect-appearance-fonts.lua: each Fonts by role row (Appearance) redraws the text of its role, live and the same as a fresh load, wherever a player reads that role, under both HUD styles: Display, Capitals, Body and Caption in the setup window, Heading in Layout Mode, Number and Time on the minimap, Timer on the player's buffs and Names on a unit's tooltip; setting the row back to Default restores the look. The Title row changes neither a unit's tooltip nor a KstyleUI tooltip, while the rows that draw their titles do (listed for the lead).
local Effect = dofile("Tools/regression/settings_effect_lib.lua")

local MODULE = "Appearance"
local FONTS = "Interface\\AddOns\\KstyleUI\\Media\\Fonts\\"

-- A face no style draws the role in by default. The capitals faces draw no shadow, so a capitals role takes the other
-- capitals face: going to a shadowed face and back leaves the shadow colour behind (a widget kit trace the part
-- report lists), which would read as a restore failure unrelated to the row.
local PICK = {
	roleFontDisplay = "Inter-SemiBold.ttf", roleFontHeading = "Inter-SemiBold.ttf", roleFontCaps = "CinzelCaps-Medium.ttf",
	roleFontNames = "Inter-SemiBold.ttf", roleFontBody = "Inter-SemiBold.ttf", roleFontCaption = "Inter-SemiBold.ttf",
	roleFontNumber = "Inter-SemiBold.ttf", roleFontTime = "Inter-SemiBold.ttf", roleFontTimer = "Inter-SemiBold.ttf",
	roleFontTitle = "Inter-SemiBold.ttf",
}

local function Pick(row, current, key)
	if not PICK[key] then return Effect.Values(row, current) end
	return { FONTS .. PICK[key] }
end

local function Quiet(e)
	e.SetCallLog(false)
end

-- The player hovers a unit; the tooltip is built at each hover, so the show hovers again at every look.
local UNIT_TOOLTIP = {
	"a unit's tooltip", { "roleFontNames" },
	function(saved)
		local T = dofile("Tools/regression/tooltips_env.lua")
		local env, K = T.New({ saved = saved, setup = Quiet })
		K.Modules.Enable("Tooltips")
		env.RunTimers()
		return env, K
	end,
	function(env)
		local T = dofile("Tools/regression/tooltips_env.lua")
		local tip = env.GameTooltip
		T.BlizzardShow(tip, false)
		tip:SetOwner(env.UIParent, "ANCHOR_CURSOR")
		tip:ClearLines()
		tip:AddLine("Valerin Longname", 0.2, 0.7, 0.4)
		tip:AddLine("Level 60 Human Mage", 1, 1, 1)
		T.BlizzardShow(tip, true)
		T.PostCall(env, tip, { type = env.Enum.TooltipDataType.Unit, id = 5 })
		env.RunTimers()
	end,
}

-- A KstyleUI tooltip, such as a settings row's, shown again at every look.
local KIT_TOOLTIP = {
	"a KstyleUI tooltip", {},
	function(saved)
		local W = dofile("Tools/regression/widget_env.lua")
		return W.New({ saved = saved, setup = Quiet })
	end,
	function(env, K)
		local tip = K.Widgets.Tooltip()
		tip:Hide()
		tip:SetOwner(K.Scale.Root(), "ANCHOR_CURSOR")
		tip:AddTitle("Rail seat")
		tip:AddLine("The known ability this seat of the cooldown rail shows.")
		tip:Show()
		env.RunTimers()
	end,
}

-- Each scene is a boot(saved) -> env, K that leaves the role's text on screen, an optional show replayed at every look,
-- and the Fonts by role keys read there. Text size is the sibling that redraws every scene's text but the buffs', which
-- take their size and outline from the Auras module; there the Number font, which redraws the buffs' counts, is.
local SCENES = {
	{
		"the setup window", { "roleFontDisplay", "roleFontCaps", "roleFontBody", "roleFontCaption" },
		function(saved)
			local W = dofile("Tools/regression/widget_env.lua")
			local env, K = W.New({ saved = saved, setup = Quiet })
			K.Setup.Open(false)
			env.RunTimers()
			return env, K
		end,
	},
	{
		"Layout Mode", { "roleFontHeading" },
		function(saved)
			local W = dofile("Tools/regression/widget_env.lua")
			local env, K = W.New({ saved = saved, setup = Quiet })
			local sample = env.CreateFrame("Frame", nil, K.Scale.Root())
			K.Widgets.Size(sample, 100, 50)
			K.Layout.Register(sample, "appearance.sample", { anchor = "CENTER", x = 0, y = 0 })
			K.Layout.Enter()
			env.RunTimers()
			return env, K
		end,
	},
	{
		"the minimap", { "roleFontNumber", "roleFontTime" },
		function(saved)
			local M = dofile("Tools/regression/minimap_env.lua")
			local env, K = M.New({ saved = saved, setup = Quiet })
			K.Modules.Enable("Minimap")
			M.Settle(env)
			return env, K
		end,
	},
	{
		"the player's buffs", { "roleFontTimer" }, control = "roleFontNumber",
		function(saved)
			local A = dofile("Tools/regression/auras_env.lua")
			local env, K = A.New({ saved = saved, setup = Quiet })
			K.Modules.Enable("Auras")
			env.RunTimers()
			local container, group = A.Container(env, "HELPFUL")
			local key
			for name, each in pairs(container._groups) do
				if each == group then key = name end
			end
			A.Assign(env, container, key, 2)
			for _, button in ipairs(A.Buttons(container)) do
				if button._aura then A.Remaining(env, button, 95) end
			end
			env.RunTimers()
			return env, K
		end,
	},
	UNIT_TOOLTIP,
}

-- resolved: under Frames a fresh load replays the kit's corner brackets (seen in Layout Mode) through Widgets.Reanchor
-- from the stub's GetPoint, so the same anchor reads ("BOTTOMLEFT", f, "BOTTOMLEFT", nil, nil) there and without offsets
-- live.
local results, keys = {}, {}
for _, style in ipairs({ "medallions", "frames" }) do
	for _, scene in ipairs(SCENES) do
		local family = {}
		for _, key in ipairs(scene[2]) do
			family[key] = true
			keys[key] = true
		end
		results[#results + 1] = Effect.Judge({
			module = MODULE, resolved = true, label = "Fonts by role under " .. style .. ", " .. scene[1], boot = scene[3], show = scene[4],
			profile = { HudStyle = { style = style } }, control = scene.control or "fontScale",
			match = function(key) return family[key] end, values = Pick,
		})
	end
end

local candidates = {}
for key in pairs(keys) do candidates[#candidates + 1] = key end
table.sort(candidates)
Effect.Print(results)
Effect.Assert(results, Effect.Covered(results, candidates))

-- Title: tooltip titles draw in the Heading, Body or Names font (KstyleUI_Tooltips/Style.lua KitRole, Core/Tokens.lua
-- tooltipTitle and tooltipLegacyTitle; Core/Widgets/Tooltip.lua ROLES.title = "body"), and the Title font only chooses
-- whether a KstyleUI tooltip's title is spaced. So the Title row shows and changes nothing on either tooltip (listed for
-- the lead), while a sibling row that draws those titles, judged in the same setup, redraws them.
for _, style in ipairs({ "medallions", "frames" }) do
	for _, pin in ipairs({ { UNIT_TOOLTIP, "roleFontNames" }, { KIT_TOOLTIP, "roleFontBody" } }) do
		local scene, control = pin[1], pin[2]
		local result = Effect.Judge({
			module = MODULE, resolved = true, label = "Title font under " .. style .. ", " .. scene[1], boot = scene[3], show = scene[4],
			profile = { HudStyle = { style = style } }, control = control, keys = { "roleFontTitle" }, values = Pick,
		})
		Effect.Print({ result })
		assert(result.control and result.control.acts and not result.unreached, result.label .. ": " .. control .. " redraws the title, so the show reaches it")
		local verdict = result.keys.roleFontTitle
		assert(verdict and verdict.shown == "shown" and verdict.dead, result.label .. ": the Title font row shows and changes nothing")
	end
end

print("appearance role fonts settings effect ok")
