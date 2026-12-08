-- preview_follow_lib.lua: Run(spec) opens a settings page's live preview in a fresh suite and writes every setting of one half of the modules to another value and back (DC-20261207-9). After each write the shown preview must equal a forced redraw of itself and the preview a fresh open would choose and fit, and a write that changes nothing it draws must not redraw, refit or show it again, even when the widget kit restyles every widget, unless it changed the theme or the scale (the kit's style revision), which refits every preview. Each module's settings are written together in one frame first and checked one by one only where the frame touched the preview, and each frame is checked after the window's refresh at its end, as a player sees it; a write outside the shown preview's module works on the preview only when it changes what the preview draws, and then as it returns, leaving nothing for that refresh (Lee 00:43: drawing never waits a frame).
local Suite = dofile("Tools/regression/suite_env.lua")
local W = dofile("Tools/regression/widget_env.lua")

local Lib = {}

local GETTERS = {
	FontString = { "GetText", "GetFont", "GetTextColor", "GetAlpha" },
	Texture = { "GetTexture", "GetVertexColor", "GetAlpha" },
}
local FRAME_GETTERS = { "GetAlpha" }

local function Number(value)
	return type(value) == "number" and string.format("%.3f", value) or tostring(value)
end

local function Describe(object, out)
	local width, height = object:GetSize()
	out[#out + 1] = tostring(object:IsShown()) .. " " .. Number(width) .. "x" .. Number(height)
	for i = 1, object:GetNumPoints() do
		local point, _, relative, x, y = object:GetPoint(i)
		out[#out + 1] = point .. ">" .. relative .. " " .. Number(x) .. "," .. Number(y)
	end
	for _, getter in ipairs(GETTERS[object:GetObjectType()] or FRAME_GETTERS) do
		local a, b, c, d = object[getter](object)
		out[#out + 1] = getter .. " " .. Number(a) .. " " .. Number(b) .. " " .. Number(c) .. " " .. Number(d)
	end
	if object.GetRegions then
		for _, region in ipairs({ object:GetRegions() }) do Describe(region, out) end
	end
	if object.GetChildren then
		for _, child in ipairs({ object:GetChildren() }) do Describe(child, out) end
	end
	return out
end

-- What the pane shows: which preview, and everything that preview draws.
function Lib.Content(pane)
	local frame = pane.current
	if not frame then return "no preview" end
	return tostring(frame) .. "\n" .. table.concat(Describe(frame, {}), "\n")
end

-- The pane's fit: its size, the holder's and the preview's scale and anchor.
-- Every shown region's rect under frame, frame first, in a fixed walk; a region with no rect reads -1.
function Lib.Rects(frame, out)
	out = out or {}
	local function Add(region)
		if region:IsVisible() then
			local left, top, width, height = region:GetLeft(), region:GetTop(), region:GetWidth(), region:GetHeight()
			out[#out + 1] = string.format("%s %.3f %.3f %.3f %.3f", region:GetObjectType(), tonumber(left) or -1, tonumber(top) or -1, tonumber(width) or -1, tonumber(height) or -1)
		end
	end
	Add(frame)
	for _, region in ipairs({ frame:GetRegions() }) do Add(region) end
	for _, child in ipairs({ frame:GetChildren() }) do Lib.Rects(child, out) end
	return out
end

-- The first line where two rect lists differ, or nil.
function Lib.FirstDifference(before, after)
	for i = 1, math.max(#before, #after) do
		if before[i] ~= after[i] then return tostring(before[i]) .. "  ->  " .. tostring(after[i]) end
	end
end

function Lib.Fit(pane)
	local frame = pane.current
	local out = { tostring(pane:IsShown()), Number(pane:GetWidth()), Number(pane:GetHeight()), Number(pane.holder:GetWidth()), Number(pane.holder:GetHeight()) }
	if frame then
		out[#out + 1] = Number(frame:GetScale())
		for i = 1, frame:GetNumPoints() do
			local point, _, relative, x, y = frame:GetPoint(i)
			out[#out + 1] = point .. ">" .. relative .. " " .. Number(x) .. "," .. Number(y)
		end
	end
	return table.concat(out, " ")
end

-- A value other than the setting's own for every row type; a choice whose options offer nothing else is picked again,
-- as a player can, and a row type this does not know fails the sweep.
function Lib.Other(K, row, value)
	local kind = row.type
	if kind == "toggle" then return not value end
	if kind == "slider" then
		local step = row.step or 1
		return value + step <= row.max and value + step or value - step
	end
	if kind == "color" then return { r = 1 - (value.r or 0), g = value.g, b = value.b, a = value.a } end
	if kind == "text" then return value == "Ab" and "Cd" or "Ab" end
	if kind == "order" then
		if #value < 2 then return value end
		local swapped = {}
		for i, entry in ipairs(value) do swapped[i] = entry end
		swapped[1], swapped[2] = value[2], value[1]
		return swapped
	end
	if kind == "dropdown" or kind == "font" or kind == "texture" or kind == "segmented" or kind == "pictures" then
		local options = type(row.options) == "function" and row.options() or row.options
		for _, option in ipairs(options or {}) do
			local choice = option.value
			if choice == nil then choice = option[1] end
			if choice ~= value then return choice end
		end
		return value
	end
	error("the sweep cannot vary " .. tostring(row.key) .. " (" .. tostring(kind) .. ")")
end

-- A view of the settings window already built in env: its preview pane, a watch on the work done on it, a forced
-- redraw and a fresh open of the shown page.
function Lib.Attach(env, K)
	local view = { env = env, K = K, ns = env._addons.KstyleUI_Options }
	function view.Settle()
		env.RunTimers()
		W.Settle(env)
	end
	view.pane = view.ns.Window.Parts().preview

	-- Preview work while Watch runs: the pane shown again, placed (every redraw and refit places it) or a shown
	-- preview's Refresh; and whether the widget kit's style revision moved meanwhile (a theme or scale change,
	-- which restyles and refits every preview).
	local counting = nil
	local Show, Place = view.ns.Preview.Show, view.pane.Place
	view.ns.Preview.Show = function(...) if counting then counting.show = counting.show + 1 end return Show(...) end
	view.pane.Place = function(...) if counting then counting.place = counting.place + 1 end return Place(...) end
	local refreshes = {}
	local function Wrap(frame)
		if not frame or refreshes[frame] or not frame.Refresh then return end
		local refresh = frame.Refresh
		refreshes[frame] = refresh
		frame.Refresh = function(...) if counting then counting.refresh = counting.refresh + 1 end return refresh(...) end
	end
	-- The work done so far in the running Watch.
	function view.Busy()
		return counting and counting.show + counting.place + counting.refresh or 0
	end
	function view.Watch(action)
		Wrap(view.pane.current)
		counting = { show = 0, place = 0, refresh = 0 }
		local revision = K.Widgets.StyleRevision()
		action()
		local done = counting
		counting = nil
		Wrap(view.pane.current)
		return done.show + done.place + done.refresh, K.Widgets.StyleRevision() ~= revision, done
	end
	-- A forced redraw of the shown preview, outside any watch.
	function view.Redraw()
		local frame = view.pane.current
		if frame and refreshes[frame] then refreshes[frame](frame) end
	end
	-- The preview a fresh open of this page and section would show, and its fit; the pane is left showing it.
	function view.Fresh()
		view.ns.Preview.Invalidate(view.pane)
		Show(view.pane, view.pane.page, view.pane.section)
		view.Settle()
		return view.pane.current, Lib.Fit(view.pane)
	end
	return view
end

-- A fresh suite (every module at its defaults) with the settings window open on page, at opts.section if given;
-- opts.before(K) runs first.
function Lib.Open(page, opts)
	opts = opts or {}
	local env, K = Suite.New(nil, 1920, 1080, function(e) e.SetCallLog(false) end)
	if opts.before then opts.before(K) end
	env.RunTimers()
	W.Settle(env)
	K.Options.Open(page)
	local view = Lib.Attach(env, K)
	view.Settle()
	if opts.section then
		local section = K.L[opts.section]
		local list = view.ns.Window.Parts().content
		for i, item in ipairs(view.ns.Window.State().items) do
			if item.kind == "header" and item.label == section then list:ScrollToIndex(i, true, "TOP") break end
		end
		view.Settle()
		assert(view.pane.section == section, "scrolled to " .. section .. ", the preview follows " .. tostring(view.pane.section))
	end
	assert(view.pane.current and view.pane:IsVisible(), page .. " shows its preview")
	return view
end

-- The preview the shown page picks for its section now; nil on a module's page.
function Lib.Choice(pane)
	local page = pane.page
	return page and page.builtinPreview and page.builtinPreview(pane.section)
end

-- Frame(view, writes) -> what one frame of writes ({ run, module } each) did to the preview, judged after the window's
-- refresh at its end against the content the previous check left (view.content; nil after anything else changed the
-- window): the work done (did, done), the work done during writes outside the shown preview's module (early) and at the
-- window's refresh after them (late), whether the kit's style revision moved (restyled), whether a forced redraw changes
-- the preview (stale) and whether it now draws or picks another preview than before (related).
local function Frame(view, writes)
	local pane = view.pane
	local before, choice = view.content or Lib.Content(pane), Lib.Choice(pane)
	local early, late = 0, 0
	local did, restyled, done = view.Watch(function()
		for _, write in ipairs(writes) do
			local start, own = view.Busy(), write.module == nil or write.module == pane.module
			write.run()
			if not own then early = early + view.Busy() - start end
		end
		local start = view.Busy()
		view.Settle()
		late = view.Busy() - start
	end)
	-- Nothing redrew, placed or showed the preview and the style did not change, so it still shows what it showed.
	local live = (did > 0 or restyled) and Lib.Content(pane) or before
	view.Redraw()
	local redrawn = Lib.Content(pane)
	view.content = redrawn
	return { did = did, done = done, early = early, late = late, restyled = restyled, stale = live ~= redrawn, related = redrawn ~= before or Lib.Choice(pane) ~= choice }
end

-- The window's own presentation settings lay the window out again, its preview pane included, as they are written.
local AT_ONCE = { OptionsPresentation = true }

-- Checks one write of module's (nil for a click whose setting the caller checks itself) and the window's refresh at
-- the end of its frame. Returns whether it changed what the preview draws, whether it changed the kit's style revision
-- (the one cause that may refit a preview whose drawing did not change) and the work it did.
function Lib.Check(view, name, write, module)
	local pane = view.pane
	local chosen, fit = pane.current, Lib.Fit(pane)
	local f = Frame(view, { { run = write, module = module } })
	assert(not f.stale, name .. ": the shown preview is stale; a redraw changes it")
	assert(f.early == 0 or f.related or f.restyled or AT_ONCE[module], string.format("%s works on the preview as it is written (%d times), yet changes nothing it draws", name, f.early))
	assert(f.early == 0 or f.late == 0 or f.restyled or AT_ONCE[module], string.format("%s draws the preview as it is written and again at the window's refresh (%d times)", name, f.late))
	local related = f.related
	if related or f.did > 0 then
		local liveFit, shown = Lib.Fit(pane), pane.current
		local fresh, freshFit = view.Fresh()
		assert(fresh == shown, name .. ": the pane shows another preview than a fresh open would")
		assert(liveFit == freshFit, name .. ": the pane is fitted differently from a fresh open:\n" .. liveFit .. "\n" .. freshFit)
		related = related or freshFit ~= fit or fresh ~= chosen
		view.content = Lib.Content(pane)
	end
	assert(related or f.restyled or f.did == 0, string.format("%s changes nothing the preview draws, yet the window worked on it (shown %d, placed %d, redrawn %d)", name, f.done.show, f.done.place, f.done.refresh))
	return related, f.restyled, f.did
end

-- The settings a player can write in module: its rows, and the window's own switch for a feature module whose rows
-- have none.
local function Settings(K, module)
	local list, switched = {}, false
	for _, row in ipairs(K.Options.Get(module)) do
		if row.key and row.type then
			list[#list + 1] = row
			switched = switched or row.key == "enabled"
		end
	end
	if not switched and K.Features.modules[module] ~= nil then
		list[#list + 1] = { key = "enabled", type = "toggle" }
	end
	return list
end

-- Writes one setting to another value and back, adding it to result.related when either write changes the preview.
-- Returns whether either write changed or worked on the preview.
local function Sweep1(view, result, module, row)
	local K = view.K
	local value = K.Options.Read(module, row.key)
	local other = Lib.Other(K, row, value)
	local name = module .. "." .. row.key
	result.rows = result.rows + 1
	local there, restyledThere, didThere = Lib.Check(view, name, function() K.Options.Write(module, row.key, other) end, module)
	local back, restyledBack, didBack = Lib.Check(view, name .. " back", function() K.Options.Write(module, row.key, value) end, module)
	if there or back then result.related[#result.related + 1] = name end
	return there or back or restyledThere or restyledBack or didThere + didBack > 0
end

-- Writes every row of rows to another value in one frame and back in the next. A group whose two frames leave the
-- preview as it was, untouched, clears all its rows at once; any other is halved, down to single rows checked one by
-- one. Settings that change the preview only together (an element two switches show) need no single one to; a group
-- that left the preview stale, or worked on it without changing it, must have a row that does so alone. Returns whether
-- any of its rows changed or worked on the preview.
local function Group(view, result, module, rows)
	if #rows == 1 then return Sweep1(view, result, module, rows[1]) end
	local K = view.K
	local there, back = {}, {}
	for i, row in ipairs(rows) do
		local value = K.Options.Read(module, row.key)
		local other = Lib.Other(K, row, value)
		there[i] = { module = module, run = function() K.Options.Write(module, row.key, other) end }
		back[i] = { module = module, run = function() K.Options.Write(module, row.key, value) end }
	end
	local function Quiet(f)
		return not (f.stale or f.related or f.restyled) and f.did == 0
	end
	local a, b = Frame(view, there), Frame(view, back)
	if Quiet(a) and Quiet(b) then
		result.rows = result.rows + #rows
		return false
	end
	local half = math.floor(#rows / 2)
	local first = Group(view, result, module, { unpack(rows, 1, half) })
	local second = Group(view, result, module, { unpack(rows, half + 1) })
	local function Unexplained(f)
		return f.stale or f.did > 0 and not (f.related or f.restyled)
	end
	if not (first or second) and (Unexplained(a) or Unexplained(b)) then
		local names = {}
		for _, row in ipairs(rows) do names[#names + 1] = row.key end
		error(string.format("%s's settings %s, written together, %s, though each alone leaves it quiet", module, table.concat(names, ", "),
			(a.stale or b.stale) and "leave the preview stale" or "work on a preview whose drawing they do not change"))
	end
	return true
end

-- Every setting of opts.modules (every module by default), written to another value and back: a module's own switch
-- alone, as a player can switch a module only before or after changing its settings, then its other settings together,
-- then in halves wherever they change or work on the preview, down to single settings.
function Lib.Sweep(view, opts)
	opts = opts or {}
	local result = { rows = 0, related = {} }
	for _, module in ipairs(opts.modules or view.K.Options.List()) do
		local rows, switch = {}, nil
		for _, row in ipairs(Settings(view.K, module)) do
			if row.key == "enabled" then switch = row else rows[#rows + 1] = row end
		end
		if switch then Sweep1(view, result, module, switch) end
		if #rows > 0 then Group(view, result, module, rows) end
	end
	return result
end

-- The modules a sweep half covers: "core" for the interface's own settings, "features" for the feature modules.
function Lib.Half(K, half)
	local list = {}
	for _, module in ipairs(K.Options.List()) do
		if (K.Features.modules[module] ~= nil) == (half == "features") then list[#list + 1] = module end
	end
	return list
end

-- Types text into the window's search, as a player does.
function Lib.Search(view, text)
	local search = view.ns.Window.Parts().search
	search:SetText(text)
	search:GetScript("OnTextChanged")(search, true)
	view.Settle()
	view.content = nil
end

-- The toggle of the first listed row that match(item) accepts, scrolled on screen.
function Lib.Toggle(view, match)
	local list = view.ns.Window.Parts().content
	for index, item in ipairs(view.ns.Window.State().items) do
		if item.kind == "toggle" and match(item) then
			list:ScrollToIndex(index, true)
			view.Settle()
			view.content = nil
			for _, row in ipairs(list.rows) do
				if row.index == index and row:IsShown() then return row.controls.toggle end
			end
		end
	end
	error("the list shows no such toggle")
end

function Lib.Has(list, name)
	for _, entry in ipairs(list) do
		if entry == name then return true end
	end
	return false
end

-- One sweep file: spec.page at spec.section, after spec.before(K), across spec.half's modules. Every name in
-- spec.related must redraw the preview; spec.control, a write from another half, proves the watch sees a redraw when
-- the half itself has none to show.
function Lib.Run(spec)
	local view = Lib.Open(spec.page, { section = spec.section, before = spec.before })
	local K = view.K
	local clock = os.clock()
	if spec.control then
		local module, key = spec.control[1], spec.control[2]
		local value = K.Options.Read(module, key)
		local row = K.Options.Row(module, key)
		local related = Lib.Check(view, "the control " .. module .. "." .. key, function() K.Options.Write(module, key, Lib.Other(K, row, value)) end)
		assert(related, "positive control: " .. module .. "." .. key .. " changes the preview")
		Lib.Check(view, "the control " .. module .. "." .. key .. " back", function() K.Options.Write(module, key, value) end)
	end
	local modules = Lib.Half(K, spec.half)
	local result = Lib.Sweep(view, { modules = modules })
	assert(result.rows >= spec.rows, string.format("the sweep writes every setting of the %s modules, wrote %d", spec.half, result.rows))
	for _, name in ipairs(spec.related or {}) do
		assert(Lib.Has(result.related, name), "positive control: " .. name .. " changes the preview")
	end
	for _, name in ipairs(spec.unrelated or {}) do
		assert(not Lib.Has(result.related, name), name .. " changes nothing the preview draws")
	end
	assert(#view.env._errors == 0 and K.ErrorCount() == 0, "no Lua errors: " .. tostring(view.env._errors[1]))
	print(string.format("ok options preview follows %s%s, %s (%d settings of %d modules in %.1fs; %d change it: %s)", spec.page,
		spec.section and (" at " .. spec.section) or "", spec.half, result.rows, #modules, os.clock() - clock, #result.related, table.concat(result.related, ", ")))
	return view, result
end

return Lib
