-- test-options-preview-presence.lua: the settings list makes room for the preview pane exactly while the pane shows, whatever shows or hides it (DC-20261207-9, r4.4, B2). Previews on Elements and Profiles switched on and off from a search, on Profiles and on Elements, and a page change between a page with a preview and one without, leave the list's right edge and the pane where a fresh open of the same page puts them; the list never runs under the pane, and with the pane gone it takes the pane's room.
local Lib = dofile("Tools/regression/preview_follow_lib.lua")
local W = dofile("Tools/regression/widget_env.lua")

-- The list's right edge and the pane's left edge (or "hidden"), rounded.
local function Edges(view)
	local parts = view.ns.Window.Parts()
	local pane = view.pane
	return string.format("list right %.1f, pane %s", parts.content:GetRight(), pane:IsShown() and string.format("left %.1f", pane:GetLeft()) or "hidden")
end

-- The window as a fresh open of page shows it: closed, reopened on page, the search cleared.
local function Fresh(view, page)
	local K = view.K
	K.Options.Open(false)
	view.Settle()
	K.Options.Open(page)
	view.Settle()
	return Edges(view)
end

local function Right(view, page, label, shown)
	local parts, pane = view.ns.Window.Parts(), view.pane
	assert(pane:IsShown() == shown, label .. ": the pane " .. (shown and "shows" or "is hidden"))
	local right = parts.content:GetRight()
	if shown then
		assert(right <= pane:GetLeft(), label .. ": the list runs under the pane: " .. Edges(view))
	else
		assert(right > pane:GetLeft(), label .. ": the list takes the hidden pane's room: " .. Edges(view) .. ", the pane's place starts at " .. pane:GetLeft())
	end
	local live = Edges(view)
	local query = parts.search:GetText()
	local fresh = Fresh(view, page)
	assert(live == fresh, label .. ": the window differs from a fresh open\n  live:  " .. live .. "\n  fresh: " .. fresh)
	if query ~= "" then Lib.Search(view, query) end
end

for _, page in ipairs({ "Profiles", "Elements" }) do
	local view = Lib.Open("General")
	local K = view.K
	K.Store.Account().optionsPreviewAll = false
	K.Options.Open(page)
	view.Settle()
	Right(view, page, page .. " with the previews off", false)
	local label = K.L["Previews on Elements and Profiles"]
	Lib.Search(view, label)
	for _, on in ipairs({ true, false, true }) do
		W.Click(Lib.Toggle(view, function(item) return item.label == label end))
		view.Settle()
		Right(view, page, page .. ", the previews switched " .. (on and "on" or "off") .. " from the search", on)
	end
end

-- A page change between a page with a preview and one without.
do
	local view = Lib.Open("General")
	for _, step in ipairs({ { "About", false }, { "General", true }, { "About", false } }) do
		view.K.Options.Open(step[1])
		view.Settle()
		Right(view, step[1], "opening " .. step[1], step[2])
	end
end

print("ok - the list makes room for the preview exactly while it shows")
