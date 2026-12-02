-- test-unitframes-line-pixel.lua: the unit bar's "line" finish, the thin-line frame's 2-unit health and power line. At 1280x720, 1920x1080, 2560x1440 and 5120x1440 at Auto, and 1280x720 at an Interface size of 0.66, a line bar is a whole number of physical pixels from one to the ceiling of its 2 units (never 0, even for a line thinner than half a pixel), with no keyline (soft or hard edge), no sheen, shade, top line or lit glass, no fill-end line and no spark while its fill moves, over its dark track; leaving the finish for Medallions or the default brings the hard edge, and the default its soft edge and glass, back; and a nameplate's bare bar, whose hard edge the plate hides (KstyleUI_Nameplates/Plate.lua), stays bare through restyles and finish changes.
local W = dofile("Tools/regression/widget_env.lua")

local SCREENS = {
	{ 1280, 720, "auto" }, { 1920, 1080, "auto" }, { 2560, 1440, "auto" }, { 5120, 1440, "auto" }, { 1280, 720, 0.66 },
}
local LINE = 2

local function setup(e)
	e.CreateColor = function(r, g, b, a)
		return { r = r, g = g, b = b, a = a }
	end
	e.Enum = e.Enum or {}
	e.Enum.StatusBarInterpolation = e.Enum.StatusBarInterpolation or { Immediate = 0, ExponentialEaseOut = 1 }
end

local function pixels(K, frame, units)
	return units * K.Widgets.ScaleFactor(frame) / K.Scale.Pixel(1)
end

local function whole(n)
	return math.abs(n - math.floor(n + 0.5)) < 1e-6
end

local function glassShown(bar)
	for i = 1, 4 do
		if bar.glass and bar.glass[i] and bar.glass[i]:IsShown() then return true end
	end
	return false
end

local function bare(bar, where)
	local under = bar.under
	assert(not under.edgeSoft:IsShown() and not under.edgeHard:IsShown(), where .. ": a line draws no keyline, soft or hard")
	assert(under.track:IsShown(), where .. ": a line keeps its dark track under the fill")
	assert(not bar.cleanSheen:IsShown() and not bar.cleanShade:IsShown() and not bar.cleanLit:IsShown(), where .. ": a line draws no sheen, shade or top line")
	assert(not bar.glassOn and not glassShown(bar), where .. ": a line wears no lit glass")
	assert(not (bar.fillEnd and bar.fillEnd:IsShown()), where .. ": a line draws no fill-end line")
end

for _, screen in ipairs(SCREENS) do
	local where = screen[1] .. "x" .. screen[2] .. " at " .. tostring(screen[3])
	local env, K = W.New({ width = screen[1], height = screen[2], size = screen[3], fit = screen[3] == "auto", setup = setup })
	local Widgets, root = K.Widgets, K.Scale.Root()
	assert(K.Motion.Slides(), where .. ": the test runs at full motion, where a moving fill lights its spark")

	local bar = Widgets.UnitBar(root, { width = 187, height = LINE, lowHealth = true })
	bar:SetPoint("TOPLEFT", root, "TOPLEFT", 100, -100)
	bar:SetFinish("line")
	bar:Restyle()
	local px, most = pixels(K, bar, bar:GetHeight()), math.ceil(pixels(K, bar, LINE) - 1e-6)
	assert(whole(px), where .. ": the line is a whole number of pixels, got " .. px)
	assert(px >= 1 and px <= most, where .. ": the line is one to " .. most .. " pixels, got " .. px)
	assert(math.abs(px - math.max(1, math.floor(pixels(K, bar, LINE) + 0.5))) < 1e-6, where .. ": the line is its 2 units snapped to the nearest pixel")
	bare(bar, where)

	local plain = Widgets.UnitBar(root, { width = 187, height = 14 })
	plain:SetBarRange(0, env.Secret(1000))
	plain:SetHealth(env.Secret(1000), true)
	plain:SetHealth(env.Secret(600))
	assert(plain.sparkFrame:IsShown() and plain.sparkAnim:IsPlaying(), where .. ": a default bar's moving fill lights its spark")
	plain:SetFinish("line")
	assert(not plain.sparkFrame:IsShown() and not plain.sparkAnim:IsPlaying(), where .. ": entering the line puts out a spark already playing")
	bar:SetBarRange(0, env.Secret(1000))
	bar:SetHealth(env.Secret(1000), true)
	bar:SetHealth(env.Secret(600))
	assert(not bar.sparkFrame:IsShown() and not bar.sparkAnim:IsPlaying(), where .. ": a line's moving fill lights no spark")
	bar:SetBarValue(env.Secret(500))
	assert(not bar.sparkFrame:IsShown(), where .. ": nor does a plain value change")

	local hair = Widgets.UnitBar(root, { width = 187, height = 0.2 / Widgets.ScaleFactor(root) * K.Scale.Pixel(1) })
	hair:SetFinish("line")
	hair:Restyle()
	assert(math.abs(pixels(K, hair, hair:GetHeight()) - 1) < 1e-6, where .. ": a line thinner than half a pixel still draws one pixel")

	local guarded = Widgets.UnitBar(root, { width = 187, height = LINE })
	guarded.IsProtected = function()
		return true
	end
	guarded:SetFinish("line")
	local sized, before = 0, guarded:GetHeight()
	local setHeight, setSize = guarded.SetHeight, guarded.SetSize
	guarded.SetHeight = function(self, ...) sized = sized + 1 return setHeight(self, ...) end
	guarded.SetSize = function(self, ...) sized = sized + 1 return setSize(self, ...) end
	env.SetCombat(true)
	guarded.opts.height = 14
	guarded:Restyle()
	assert(sized == 0 and guarded:GetHeight() == before, where .. ": a protected line restyled in combat waits to resize")
	guarded:Restyle()
	assert(sized == 0, where .. ": a second restyle in combat waits too")
	guarded.opts.height = LINE
	env.SetCombat(false)
	local want = math.max(Widgets.Border(guarded), Widgets.Snap(guarded, LINE))
	assert(sized > 0 and math.abs(guarded:GetHeight() - want) < 1e-6, where .. ": once combat ends the line takes the height it reads then, got " .. guarded:GetHeight())

	bar.opts.height = 14
	bar:Restyle()
	bare(bar, where .. ", a thick line")
	bar:SetFinish("medallions")
	bar:Restyle()
	assert(bar.under.edgeHard:IsShown() and not bar.under.edgeSoft:IsShown(), where .. ": leaving the line for Medallions brings the hard edge back")
	assert(bar.fillEnd and bar.fillEnd:IsShown(), where .. ": and its fill-end line")
	bar:SetFinish("line")
	bare(bar, where .. ", Medallions to line")
	bar:SetFinish(nil)
	bar:Restyle()
	assert(bar.under.edgeHard:IsShown() and bar.under.edgeSoft:IsShown(), where .. ": the default finish brings both edges back")
	assert(bar.glassMode == "full" and bar.glassOn and glassShown(bar), where .. ": and the lit glass")
	bar:SetHealth(env.Secret(400))
	assert(bar.sparkFrame:IsShown(), where .. ": and the spark")

	local plate = Widgets.UnitBar(root, { width = 120, height = 10 })
	plate:Restyle()
	plate.under.edgeSoft:Hide()
	plate.under.edgeHard:SetShown(false)
	plate:Restyle()
	assert(not plate.under.edgeHard:IsShown(), where .. ": a nameplate's bare bar stays bare after a restyle")
	plate:SetFinish("medallions")
	plate:SetFinish(nil)
	plate:Restyle()
	assert(not plate.under.edgeHard:IsShown(), where .. ": and after finishes that are not the line")

	assert(#env._errors == 0, where .. ": " .. tostring(env._errors[1]))
end

print("ok unitframes line pixel: a 2-unit line on whole pixels with no keyline, sheen or spark at every screen")
