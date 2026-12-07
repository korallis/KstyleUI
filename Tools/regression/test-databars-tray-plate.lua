-- test-databars-tray-plate.lua: the bare dock's clock under the Medallions cooldown tray (DC-20261207-9). Before the tray stands the clock wears the black scrim and no plate is built; while Setup.Layouts says the tray stands (TrayChanged), its value wears the tray's forged plate (Plate.lua: trayPlate in three BACKGROUND pieces round the text, 3 units out on every side, the right end mirrored) in place of the scrim, and every shown piece draws on first show; the tray gone, the plate hides and the scrim comes back; the plated dock and Frames draw no tray plate; and a TrayChanged while the module is stopped does no work.
local D = dofile("Tools/regression/databars_env.lua")
local W = D.W

local env, K, ns = D.New({ width = 1920, height = 1080, size = "auto", setup = D.Menus })
local Layouts = K.Setup.Layouts
local function settle() env.RunTimers() W.Settle(env) end
local function near(a, b, what)
	assert(type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6, what .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end

-- The plate's pieces on the clock's button, and whether the value's scrim shows (a slice still pending says so itself).
local function Plates(owner)
	local found = {}
	for _, region in ipairs({ owner:GetRegions() }) do
		local texture = region.GetTexture and region:GetTexture()
		if type(texture) == "string" and texture:find("Tray\\Plate", 1, true) then found[#found + 1] = region end
	end
	return found
end
local function Worn(owner)
	local shown = 0
	for _, piece in ipairs(Plates(owner)) do if piece:IsShown() then shown = shown + 1 end end
	return shown
end
local function Scrim(text)
	local slice = text.inkScrim
	if not slice then return false end
	if slice.pending then return slice.shown == true end
	return slice[1] ~= nil and slice[1]:IsShown()
end

settle()
K.Options.Write("HudStyle", "style", "medallions")
K.Options.Write("DataBars", "strip.plates", false)
settle()
local view = ns.Strip.view
local time = view.items.time
assert(view.bareDock and time.button:IsShown(), "the bare dock shows its clock")

-- Before the tray: the scrim, and no plate built.
assert(Layouts.TrayFramed() == false, "no tray stands yet")
assert(Scrim(time.value), "without the tray the bare clock wears its scrim")
assert(#Plates(time.button) == 0, "without the tray no plate is built")

-- The tray stands: three plate pieces round the value, no scrim.
Layouts.SetTrayFramed(true)
settle()
local pieces = Plates(time.button)
assert(#pieces == 3 and Worn(time.button) == 3, "under the tray the clock wears the plate's three pieces, got " .. #pieces)
assert(not Scrim(time.value), "under the tray the scrim hides")
for i, piece in ipairs(pieces) do
	assert(piece:GetDrawLayer() == "BACKGROUND", "plate piece " .. i .. " draws behind the text")
	assert(piece:GetTexture() == (K.Tokens.Texture("trayPlate")), "plate piece " .. i .. " is the trayPlate art")
	assert(piece:IsRectValid(), "plate piece " .. i .. " draws on first show")
end
local left, middle, right = pieces[1], pieces[2], pieces[3]
local a1, a2 = left:GetTexCoord()
local m1, m2 = middle:GetTexCoord()
local r1, r2 = right:GetTexCoord()
assert(a1 == 0 and a2 == 0.5 and m1 == 0.75 and m2 == 1 and r1 == 0.5 and r2 == 0, "the left end draws the art's point, the middle its stretch and the right end the point mirrored")
local pad = K.Widgets.Snap(time.button, 3)
near(left:GetRight(), time.value:GetLeft() - pad, "the plate starts 3 left of the clock")
near(right:GetLeft(), time.value:GetRight() + pad, "the plate ends 3 right of the clock")
near(middle:GetTop(), time.value:GetTop() + pad, "the plate rises 3 above the clock")
near(middle:GetBottom(), time.value:GetBottom() - pad, "the plate drops 3 below the clock")
near(middle:GetLeft(), left:GetRight(), "the middle starts where the left end stops")
near(middle:GetRight(), right:GetLeft(), "the middle stops where the right end starts")

-- The tray gone: the plate hides and the scrim is back; standing again, the same pieces show.
Layouts.SetTrayFramed(false)
settle()
assert(Worn(time.button) == 0 and Scrim(time.value), "the tray gone, the plate hides and the scrim comes back")
Layouts.SetTrayFramed(true)
settle()
assert(Worn(time.button) == 3 and #Plates(time.button) == 3, "standing again, the same three pieces show")

-- The plated dock and Frames have no bare clock, so no tray plate.
K.Options.Write("DataBars", "strip.plates", true)
settle()
assert(not view.bareDock and Worn(time.button) == 0, "the plated dock draws no tray plate")
K.Options.Write("DataBars", "strip.plates", false)
settle()
assert(Worn(time.button) == 3, "bare again, the plate is back")
K.Options.Write("HudStyle", "style", "frames")
settle()
assert(Worn(time.button) == 0, "under Frames no tray plate draws")
K.Options.Write("HudStyle", "style", "medallions")
settle()
assert(Worn(time.button) == 3, "back under Medallions the plate is back")

-- Stopped, the strip does no work on TrayChanged.
K.Modules.Disable("DataBars")
settle()
local Paint, painted = ns.Strip.Paint, 0
ns.Strip.Paint = function(...)
	painted = painted + 1
	return Paint(...)
end
Layouts.SetTrayFramed(false)
settle()
Layouts.SetTrayFramed(true)
settle()
ns.Strip.Paint = Paint
assert(painted == 0, "a stopped strip paints nothing on TrayChanged, painted " .. painted .. " times")

assert(#env._errors == 0 and K.ErrorCount() == 0, "no error: " .. tostring(env._errors[1]))
print("databars tray plate: the bare clock wears the tray's plate while the tray stands and its scrim otherwise")
