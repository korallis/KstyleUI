-- test-unitframes-focus-power-unbounded.lua: a text the focus frame sizes to its box is hidden when its box has no width, because the client draws a text with no width whole, on the Medallions and Frames plates from 24 to 160 units tall and the fitted slab, with the power text on and off; split from test-unitframes-focus-power.lua to keep each file under the runner's CPU budget.
local U = dofile("Tools/regression/unitframes_env.lua")

local MAGE = { name = "Din", class = "MAGE", isPlayer = true, level = 54, health = 3900, healthMax = 3900,
	power = 2900, powerMax = 4400, powerType = 0, powerToken = "MANA", reaction = 5 }
local SLAB = { name = "Medallions fitted slab", form = "slab" }

local function NoErrors(env, K, what)
	assert(#env._errors == 0 and K.ErrorCount() == 0, what .. ": no error: " .. tostring(env._errors[1]))
end

local function Focus(env, fields)
	local unit = {}
	for key, value in pairs(fields) do unit[key] = value end
	U.SetUnit(env, "focus", unit)
	env.FireEvent("PLAYER_FOCUS_CHANGED")
	env.RunTimers()
end

-- A form's frame with the focus Power bar turned on, and nothing else changed.
local function Build(f)
	local env, K, ns = U.New({ frames = f.frames })
	U.Lockdown(env, ns)
	for key, value in pairs(f.writes or {}) do K.Options.Write("UnitFrames", key, value) end
	K.Options.Write("UnitFrames", "focus.power", true)
	env.RunTimers()
	return env, K, ns, ns.Frames.Get("focus").views[1]
end

-- A4 at the focus's narrowest: a text the frame sizes to its box is hidden when its box has no width, because the
-- client draws a text with no width whole. When the number took its full column, a 120- to 140-unit compact plate
-- gave the name no width, and shown at that width it drew the whole name over the health text; a 120-unit slab gave
-- its health text and number none until its medal stopped taking more than half its width. The texts' own widths can
-- be secret, so the check reads the box, snapped to the pixel grid as the frame sizes it. The sweep now meets no box
-- with no width, so a positive control gives the number one and sees it hidden.
local SIZED = { plate = { "name", "healthText", "healthSub", "powerText", "levelText" }, slab = { "healthText", "powerText" } }
local function NoUnboundedText(f, heights)
	local env, K, _, view = Build(f)
	Focus(env, MAGE)
	local met = 0
	for _, text in ipairs({ "auto", "none" }) do
		K.Options.Write("UnitFrames", "focus.powerText", text)
		for _, width in ipairs({ 120, 130, 140, 160, 200 }) do
			K.Layout.Set("unitframes.focus", "width", width)
			for _, height in ipairs(heights) do
				K.Layout.Set("unitframes.focus", "height", height)
				env.RunTimers()
				local g = view.geometry
				for _, key in ipairs(SIZED[g.form]) do
					local box = g[key]
					if box and K.Widgets.Snap(view.parent, box.w) <= 0 then
						met = met + 1
						assert(not view[key]:IsShown(), f.name .. " " .. width .. " by " .. height .. " units, Text " .. text .. ": the "
							.. key .. " is shown in a box with no width, so the client draws it whole")
					end
				end
			end
		end
	end
	NoErrors(env, K, f.name .. " at its narrowest")
	return met
end
local compactThenFull, every = {}, {}
for height = 24, 35 do compactThenFull[#compactThenFull + 1] = height end
for height = 36, 160, 4 do compactThenFull[#compactThenFull + 1] = height end
for height = 24, 160, 2 do every[#every + 1] = height end
local metPlate = NoUnboundedText({ name = "Medallions plate", writes = { ["focus.style"] = "plate" } }, compactThenFull)
	+ NoUnboundedText({ name = "Frames plate", frames = true, writes = { ["focus.style"] = "plate" } }, compactThenFull)
local metSlab = NoUnboundedText({ name = "Medallions fitted slab" }, every)
do
	local env, K, ns, view = Build(SLAB)
	Focus(env, MAGE)
	local frame = ns.Geometry.Frame
	ns.Geometry.Frame = function(...)
		local g = frame(...)
		if g.powerText then g.powerText.w = 0 end
		return g
	end
	K.Layout.Set("unitframes.focus", "width", 150)
	env.RunTimers()
	ns.Geometry.Frame = frame
	local box = view.geometry.powerText
	assert(box and box.w == 0 and not view.powerText:IsShown(), "positive control: the number given a box with no width is hidden ("
		.. metSlab .. " such boxes on the slab and " .. metPlate .. " on plates in the sweep)")
	NoErrors(env, K, "a number box with no width")
end

print("ok unitframes focus power unbounded: no focus text shows in a box with no width on the plates and the slab, with a positive control")
