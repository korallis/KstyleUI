-- test-setup-editmode-extra-bars.lua: picking Three rows of five out of combat re-places Blizzard's tracked buff icons and bars through Setup's Edit Mode restyle, clear of the lifted cooldown rows, cast bars and unit frames; Off puts both back, Two rows on the slab and Beside the slab save nothing to Edit Mode, a viewer the player moved without KstyleUI's stamp stays, and nothing is written in combat (the approved three-rows-of-five plan: the lab showed the utility cooldowns covering the tracked buff icons).
local AB = dofile("Tools/regression/actionbars_env.lua")
local EditModeFake = dofile("Tools/regression/editmode_fake.lua")
local VIEWER, BUFF_ICON, BUFF_BAR = EditModeFake.VIEWER, EditModeFake.BUFF_ICON, EditModeFake.BUFF_BAR
local Find, Named = EditModeFake.Find, EditModeFake.Named

local function Overlaps(a, b)
	return a[1] < b[3] - 0.5 and b[1] < a[3] - 0.5 and a[2] < b[4] - 0.5 and b[2] < a[4] - 0.5
end

local function Copy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for key, child in pairs(value) do out[key] = Copy(child) end
	return out
end

local SCREENS = { { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 } }
local checked = 0
for _, name in ipairs({ "DPS", "Tank", "Healer" }) do
	for _, screen in ipairs(SCREENS) do
		local state = { saved = {}, active = 1 }
		local env, K = AB.New({ width = screen[1], height = screen[2], setup = function(e) EditModeFake.Install(e, state) end })
		AB.Enable(env, K)
		K.Setup.EditMode.CountTracked(function(group) return ({ buffs = 5, bars = 2 })[group] end)
		assert(K.Setup.Apply({ layout = name, modules = { ActionBars = true }, hudStyle = "medallions" }), "Apply " .. name .. " under Medallions")
		env.RunTimers()
		local Layouts, where = K.Setup.Layouts, name .. " at " .. screen[1] .. "x" .. screen[2]
		local function Viewers()
			local k, origin = K.Scale.Root():GetEffectiveScale() / env.UIParent:GetEffectiveScale(), K.Scale.Origin()
			local layout = Named(state, "KstyleUI " .. name)
			local icons, bars = { EditModeFake.ViewerRect(Find(layout, VIEWER, BUFF_ICON), 5, k) }, { EditModeFake.ViewerRect(Find(layout, VIEWER, BUFF_BAR), 2, k, true) }
			for _, box in ipairs({ icons, bars }) do box[1], box[3] = box[1] - origin, box[3] - origin end
			return icons, bars
		end
		local function Box(key)
			local rw, rh = K.Layout.RootSize()
			local position = Layouts.Positions(name, "medallions", K.Scale.Aspect(), K.Scale.Band())[key]
			local w, h, offsetX = Layouts.Footprint(name, key)
			local styled = Layouts.Aspect(K.Scale.Aspect(), "medallions", name, key) or Layouts.Style(name, key)
			if styled and styled.width then w, h, offsetX = styled.width, styled.height, nil end
			return { Layouts.Rect({ width = w, height = h, offsetX = offsetX }, position, rw, rh) }
		end
		local before, beforeBars = Copy(Find(Named(state, "KstyleUI " .. name), VIEWER, BUFF_ICON)), Copy(Find(Named(state, "KstyleUI " .. name), VIEWER, BUFF_BAR))
		local plainIcons = Viewers()
		K.Options.Write("ActionBars", "extraBarsLayout", "fives")
		env.RunTimers()
		assert(K.Store.Module("ActionBars").extraBarsApplied == "fives", where .. ": Three rows of five applies")
		local icons, bars = Viewers()
		assert(icons[2] > plainIcons[2], where .. ": the tracked buff icons rise with the taller slab")
		for _, key in ipairs({ "cooldowns.utility", "cooldowns.essential", "unitframes.player", "unitframes.target", "unitframes.castbar.player", "unitframes.castbar.target", "actionbars.bar4", "actionbars.bar5" }) do
			if Layouts.Shown(name, key) ~= false then
				local box = Box(key)
				assert(not Overlaps(icons, box), where .. ": the tracked buff icons touch " .. key)
				assert(not Overlaps(bars, box), where .. ": the tracked buff bars touch " .. key)
			end
		end
		K.Options.Write("ActionBars", "extraBarsLayout", "off")
		env.RunTimers()
		for label, was in pairs({ icons = before, bars = beforeBars }) do
			local back = Find(Named(state, "KstyleUI " .. name), VIEWER, label == "icons" and BUFF_ICON or BUFF_BAR)
			assert(math.abs(back.anchorInfo.offsetX - was.anchorInfo.offsetX) < 0.01 and math.abs(back.anchorInfo.offsetY - was.anchorInfo.offsetY) < 0.01, where .. ": Off puts the tracked buff " .. label .. " back")
		end

		local untouched = state.saves or 0
		for _, kind in ipairs({ "rows", "beside", "off" }) do
			K.Options.Write("ActionBars", "extraBarsLayout", kind)
			env.RunTimers()
		end
		assert((state.saves or 0) == untouched, where .. ": Two rows on the slab and Beside the slab leave Edit Mode alone")

		K.Store.Account().editModeRows = nil
		local held = {}
		for i, index in ipairs({ BUFF_ICON, BUFF_BAR }) do
			local moved = Find(Named(state, "KstyleUI " .. name), VIEWER, index)
			moved.isInDefaultPosition = false
			moved.anchorInfo = { point = "CENTER", relativeTo = "UIParent", relativePoint = "CENTER", offsetX = 120 * i, offsetY = -40 }
			held[index] = Copy(moved.anchorInfo)
		end
		env.SetCombat(true)
		local saves = state.saves or 0
		K.Options.Write("ActionBars", "extraBarsLayout", "fives")
		env.RunTimers()
		assert(K.Store.Module("ActionBars").extraBarsApplied == "off" and (state.saves or 0) == saves, where .. ": nothing is applied or written to Edit Mode in combat")
		env.SetCombat(false)
		env.RunTimers()
		assert(K.Store.Module("ActionBars").extraBarsApplied == "fives", where .. ": combat end applies Three rows of five")
		for index, was in pairs(held) do
			local kept = Find(Named(state, "KstyleUI " .. name), VIEWER, index).anchorInfo
			assert(kept.point == was.point and kept.offsetX == was.offsetX and kept.offsetY == was.offsetY, where .. ": a tracked buff viewer the player moved, with no KstyleUI stamp, keeps its place")
		end
		assert(#env._errors == 0 and #env._blocked == 0, AB.Errors(env))
		checked = checked + 1
		collectgarbage("collect")
	end
end
print("ok setup editmode extra bars: " .. checked .. " role and screen cases")
