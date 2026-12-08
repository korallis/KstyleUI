-- test-layout-resolved.lua: Layout.Resolved answers an element's settings and default before anything registers it, from the saved entries under the style's own rules (a Medallions place, and a size the Medallions preset sets, under the "medallions:" key; a size it leaves alone, and every Frames field, under the plain key), exactly as Layout resolves them once the element registers, under both HUD styles, with the size Layout draws (the matched element's width plus Extra width, and the pixel snap), and registers nothing. Cold, with neither the element nor the element it matches registered, the matched element's owner describes it (the same position, options and size it registers it with) and the drawn size is the one Layout draws once both register; a matched element its owner says is off is not matched, and one nobody describes is reported, with no drawn width. Cross-axis links resolve one axis at a time, as Layout draws them: the bar matching the source's width while the source matches the bar's height gives the same answer cold as registered, and a pair whose aspect locks couple both axes ends at a finite size.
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

local function Check(label, style, layout, setup)
	local env, K = W.New()
	K.Options.Write("HudStyle", "style", style)
	if setup then setup(env, K) end
	local saved = env.KstyleUIDB.layouts.Default
	for key, entry in pairs(layout) do saved[key] = entry end
	local Layout, Layouts = K.Layout, K.Setup.Layouts
	local element, position = Layouts.Element(KEY), Layouts.Default(KEY)
	local count = #Layout.Elements()
	local settings, default, width, height = Layout.Resolved(KEY, position, OPTS, element.width, element.height)
	assert(Layout.Get(KEY) == nil and #Layout.Elements() == count, label .. ": resolving registers nothing")
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(element.width, element.height)
	Layout.Register(frame, KEY, position, OPTS)
	env.RunTimers()
	local after, afterDefault, afterWidth, afterHeight = Layout.Resolved(KEY, position, OPTS, element.width, element.height)
	Same(settings, Layout.Get(KEY), label .. ": settings")
	Same(settings, after, label .. ": settings")
	Same(default, afterDefault, label .. ": default")
	Same({ width, height }, { afterWidth, afterHeight }, label .. ": drawn size")
	Same({ width, height }, { frame:GetWidth(), frame:GetHeight() }, label .. ": drawn size against the frame Layout sized")
	assert(#env._errors == 0, label .. ": " .. tostring(env._errors[1]))
	return settings, default, width, height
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
local function Target(env, K)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(491, 30)
	K.Layout.Register(frame, "Test.Target", { anchor = "CENTER", x = 0, y = 0 }, { label = "Target", resizable = true })
end
local _, _, width, height = Check("frames, matching another element's width", "frames",
	{ [KEY] = { width = 6, height = 40, matchWidth = true, extraWidth = -480, link = { width = "Test.Target" } } }, Target)
assert(width == 11 and height == 40, "the matched width is the target's 491 plus Extra width -480, got " .. tostring(width) .. " x " .. tostring(height))
_, _, width = Check("frames, a fractional width", "frames", { [KEY] = { width = 8.3, height = 40 } })
assert(width ~= 8.3 and math.abs(width - 8.3) < 1, "the drawn width snaps to the pixel grid, got " .. tostring(width))
do
	local env, K = W.New()
	K.Options.Write("HudStyle", "style", "frames")
	local Layout, Layouts = K.Layout, K.Setup.Layouts
	local saved = env.KstyleUIDB.layouts.Default
	saved[KEY] = { width = 6, height = 40, matchWidth = true, extraWidth = -480, link = { width = "Test.Source" } }
	saved["Test.Source"] = { width = 491, height = 30, matchHeight = true, extraHeight = 0, link = { height = KEY } }
	local element, position = Layouts.Element(KEY), Layouts.Default(KEY)
	local SOURCE_POSITION, SOURCE_OPTS = { anchor = "CENTER", x = 0, y = 0 }, { label = "Source", resizable = true }
	local function Specs(live)
		return function(key)
			if key == "Test.Source" then return SOURCE_POSITION, SOURCE_OPTS, 300, 30, live end
		end
	end
	local count = #Layout.Elements()
	local unresolved
	_, _, width, height, unresolved = Layout.Resolved(KEY, position, OPTS, element.width, element.height, Specs(true))
	assert(width == 11 and height == 40 and unresolved == nil, "cold: the described source's saved 491 plus Extra width -480 is 11 wide, got " .. tostring(width) .. " x " .. tostring(height))
	assert(#Layout.Elements() == count and Layout.Get("Test.Source") == nil, "cold: resolving registers neither element")
	_, _, width, _, unresolved = Layout.Resolved(KEY, position, OPTS, element.width, element.height, Specs(false))
	assert(width == 6 and unresolved == nil, "cold: a source its owner says is off is not matched, as Layout matches only a live one; got " .. tostring(width))
	_, _, width, _, unresolved = Layout.Resolved(KEY, position, OPTS, element.width, element.height)
	assert(width == nil and unresolved == "Test.Source", "cold: a source nobody describes is reported, with no drawn width; got " .. tostring(width) .. ", " .. tostring(unresolved))
	local source = env.CreateFrame("Frame", nil, K.Scale.Root())
	source:SetSize(300, 30)
	Layout.Register(source, "Test.Source", SOURCE_POSITION, SOURCE_OPTS)
	local frame = env.CreateFrame("Frame", nil, K.Scale.Root())
	frame:SetSize(element.width, element.height)
	Layout.Register(frame, KEY, position, OPTS)
	env.RunTimers()
	_, _, width = Layout.Resolved(KEY, position, OPTS, element.width, element.height, Specs(true))
	assert(width == 11 and frame:GetWidth() == 11, "both registered, Layout draws the 11 the cold answer gave; got " .. tostring(width) .. " and a frame " .. tostring(frame:GetWidth()) .. " wide")
	assert(source:GetHeight() == 40, "and the source takes the bar's 40 height, as cold resolution leaves the bar's own height; got " .. tostring(source:GetHeight()))
	assert(#env._errors == 0, tostring(env._errors[1]))
end
do
	local env, K = W.New()
	K.Options.Write("HudStyle", "style", "frames")
	local Layout, Layouts = K.Layout, K.Setup.Layouts
	local saved = env.KstyleUIDB.layouts.Default
	saved[KEY] = { width = 60, height = 40, matchWidth = true, extraWidth = 0, link = { width = "Test.Locked" } }
	saved["Test.Locked"] = { width = 90, height = 30, matchHeight = true, extraHeight = 0, link = { height = KEY } }
	local element, position = Layouts.Element(KEY), Layouts.Default(KEY)
	local locked = { label = "Locked", resizable = true, aspect = 3 }
	local own = { label = "Player cast bar", resizable = true, aspect = 1.5, minWidth = 6, minHeight = 6, maxWidth = 640, maxHeight = 640 }
	local _, _, lockedW, lockedH = Layout.Resolved(KEY, position, own, element.width, element.height, function(key)
		if key == "Test.Locked" then return { anchor = "CENTER", x = 0, y = 0 }, locked, 90, 30, true end
	end)
	assert(type(lockedW) == "number" and type(lockedH) == "number" and lockedW > 0 and lockedH > 0,
		"cold: aspect locks that couple both axes of a cross-axis pair end at a finite size, got " .. tostring(lockedW) .. " x " .. tostring(lockedH))
	assert(#env._errors == 0, tostring(env._errors[1]))
end
print("layout resolved ok")
