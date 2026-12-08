-- test-layout-resolved.lua: Layout.Resolved answers an element's settings and default before anything registers it, from the saved entries under the style's own rules (a Medallions place, and a size the Medallions preset sets, under the "medallions:" key; a size it leaves alone, and every Frames field, under the plain key), exactly as Layout resolves them once the element registers, under both HUD styles, and registers nothing.
local W = dofile("Tools/regression/widget_env.lua")

local KEY = "unitframes.castbar.player"
local OPTS = { label = "Player cast bar", resizable = true, minWidth = 6, minHeight = 6, maxWidth = 640, maxHeight = 640 }

local function Same(a, b, path)
	if type(a) ~= "table" or type(b) ~= "table" then
		assert(a == b, path .. ": " .. tostring(a) .. " before registration, " .. tostring(b) .. " after")
		return
	end
	for field, value in pairs(a) do Same(value, b[field], path .. "." .. field) end
	for field, value in pairs(b) do Same(a[field], value, path .. "." .. field) end
end

local function Check(label, style, layout)
	local env, K = W.New()
	K.Options.Write("HudStyle", "style", style)
	local saved = env.KstyleUIDB.layouts.Default
	for key, entry in pairs(layout) do saved[key] = entry end
	local Layout, Layouts = K.Layout, K.Setup.Layouts
	local element, position = Layouts.Element(KEY), Layouts.Default(KEY)
	local count = #Layout.Elements()
	local settings, default = Layout.Resolved(KEY, position, OPTS, element.width, element.height)
	assert(Layout.Get(KEY) == nil and #Layout.Elements() == count, label .. ": resolving registers nothing")
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(element.width, element.height)
	Layout.Register(frame, KEY, position, OPTS)
	local after, afterDefault = Layout.Resolved(KEY, position, OPTS, element.width, element.height)
	Same(settings, Layout.Get(KEY), label .. ": settings")
	Same(settings, after, label .. ": settings")
	Same(default, afterDefault, label .. ": default")
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	return settings, default
end

local s, d = Check("medallions, nothing saved", "medallions", {})
assert(s.x == d.x and s.y == d.y and s.width == d.width, "with nothing saved the element sits at its default")
s, d = Check("medallions, moved and resized", "medallions", { ["medallions:" .. KEY] = { anchor = "BOTTOM", x = 120, y = 240, width = 20, height = 40 }, [KEY] = { width = 90, height = 50 } })
assert(s.x == 120 and s.y == 240 and s.x ~= d.x, "the Medallions place comes from the medallions: entry")
assert(s.width == 20 and s.height == 40, "the Medallions preset sets this bar's size, so its size comes from the medallions: entry too")
s = Check("medallions, a Frames place only", "medallions", { [KEY] = { anchor = "BOTTOM", x = 77, y = 99 } })
assert(s.x ~= 77, "under Medallions a Frames place is not read")
s, d = Check("frames, moved and resized", "frames", { [KEY] = { anchor = "BOTTOM", x = 77, y = 99, width = 90, height = 50 }, ["medallions:" .. KEY] = { anchor = "BOTTOM", x = 120, y = 240, width = 20 } })
assert(s.x == 77 and s.y == 99 and d.x ~= 77 and s.width == 90 and s.height == 50, "under Frames the plain entry places and sizes it")
print("layout resolved ok")
