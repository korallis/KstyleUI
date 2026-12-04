-- test-skins-metrics-reshow.lua: the character sheet keeps one set of shared window measures: showing it again moves nothing, a title the game re-anchors while the sheet is hidden goes back at the next show (in combat, once combat ends), and a sheet first shown in combat takes the same measures out of combat.
local Windows = dofile("Tools/regression/skins_windows.lua")
local S = Windows.S

local function Num(v)
	return type(v) == "number" and string.format("%.4f", v) or tostring(v)
end

-- Measures(root) -> one line per frame and region under root: type, shown, size, anchors and font size.
local function Measures(root)
	local paths, order = {}, {}
	local function Walk(frame, path)
		paths[frame] = path
		order[#order + 1] = frame
		for i, region in ipairs({ frame:GetRegions() }) do
			paths[region] = path .. ".r" .. i
			order[#order + 1] = region
		end
		for i, child in ipairs({ frame:GetChildren() }) do Walk(child, path .. ".c" .. i) end
	end
	Walk(root, "sheet")
	local lines = {}
	for _, object in ipairs(order) do
		local line = { paths[object], object:GetObjectType(), tostring(object:IsShown()), Num(object:GetWidth()), Num(object:GetHeight()) }
		for i = 1, object:GetNumPoints() do
			local point, relative, on, x, y = object:GetPoint(i)
			local name = relative and (paths[relative] or relative:GetName()) or "nil"
			line[#line + 1] = point .. ">" .. tostring(name) .. ":" .. tostring(on) .. "@" .. Num(x) .. "," .. Num(y)
		end
		if object:GetObjectType() == "FontString" then line[#line + 1] = "font=" .. Num(select(2, object:GetFont())) end
		lines[#lines + 1] = table.concat(line, " ")
	end
	return lines
end

local function Same(a, b, what)
	assert(#a == #b, what .. ": " .. #b .. " objects, the first show had " .. #a)
	for i = 1, #a do
		assert(a[i] == b[i], what .. ": " .. b[i] .. "\n  the first show had " .. a[i])
	end
end

local function Differs(a, b)
	if #a ~= #b then return true end
	for i = 1, #a do
		if a[i] ~= b[i] then return true end
	end
	return false
end

local SPEC = Windows.Spec("character")

local function Boot(inCombat)
	local B, parts
	local env, K = S.New({ saved = {
		version = 12, profiles = { Default = { Skins = { windowMetrics = true } } },
		characters = {}, layouts = {}, account = { setupSeen = true }, devlog = {},
	}, before = function(e)
		B = S.Blizzard(e)
		parts = select(2, Windows.Build(SPEC.key, e, B))
	end })
	K.Modules.Enable("Skins")
	if inCombat then env.SetCombat(true) end
	for _, frame in ipairs(parts.show) do S.Show(frame) end
	env.RunTimers()
	S.W.Settle(env)
	return env, env.CharacterFrame
end

local function Reshow(env, sheet)
	sheet:Hide()
	S.Show(sheet)
	env.RunTimers()
	S.W.Settle(env)
end

-- Regrid(sheet) re-anchors the sheet's title while it is hidden, as the game's own layout does.
local function Regrid(sheet)
	sheet:Hide()
	local title = sheet.TitleContainer.TitleText
	title:ClearAllPoints()
	title:SetPoint("TOP", sheet, "TOP", 0, -3)
end

local env, sheet = Boot(false)
local first = Measures(sheet)
Reshow(env, sheet)
Same(first, Measures(sheet), "shown again")
Regrid(sheet)
S.Show(sheet)
env.RunTimers()
Same(first, Measures(sheet), "shown after the game re-anchored its title")
env.SetCombat(true)
Reshow(env, sheet)
Same(first, Measures(sheet), "shown again in combat")
Regrid(sheet)
S.Show(sheet)
env.RunTimers()
assert(Differs(first, Measures(sheet)), "in combat the game's title anchor stays until combat ends")
env.SetCombat(false)
env.RunTimers()
Reshow(env, sheet)
Same(first, Measures(sheet), "shown again after combat")
assert(#env._errors == 0, tostring(env._errors[1]))

local late, lateSheet = Boot(true)
assert(Differs(first, Measures(lateSheet)), "a sheet first shown in combat waits for its measures")
late.SetCombat(false)
late.RunTimers()
Reshow(late, lateSheet)
Same(first, Measures(lateSheet), "first shown in combat, then shown out of combat")
assert(#late._errors == 0, tostring(late._errors[1]))

print("skins metrics reshow ok: the character sheet keeps one set of window measures across shows, combat and a first show in combat")
