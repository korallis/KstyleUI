-- skins_button_fonts.lua: give the stand-in windows' buttons the state fonts Forever's templates give the real ones, and
-- Blizzard's tab selection, which swaps those fonts, so a test sees the label change state as the client draws it.
--
--   local Fonts = dofile("Tools/regression/skins_button_fonts.lua")
--   Fonts.Dress(env, "mail", B.made)   -- before the skins apply, as the client makes its buttons first
--   Fonts.PanelTabs(env)               -- Blizzard's PanelTemplates_SetTab, for a test that selects panel tabs
--   Fonts.Path(button), Fonts.Row(window, path, label)
--
-- Tools/data/skins_button_fonts.lua lists each button and each font from Forever's XML at the pinned commit
-- (Tools/build/gen_button_fonts.py). A font's named colour (NORMAL_FONT_COLOR and its kin) is an engine colour the
-- source does not define, so that font keeps no colour of its own here. Every one of those fonts roots in a FontFamily
-- (SystemFont_Shadow_Med1 and its kin) whose members draw the other alphabets, so each carries its family's members
-- in the field test-names-other-alphabets models them with, which CopyFontObject copies.
local DATA = dofile("Tools/data/skins_button_fonts.lua")

local Fonts = { DATA = DATA }

local STATES = {
	{ key = "normal", set = "SetNormalFontObject", get = "GetNormalFontObject" },
	{ key = "highlight", set = "SetHighlightFontObject", get = "GetHighlightFontObject" },
	{ key = "disabled", set = "SetDisabledFontObject", get = "GetDisabledFontObject" },
}
Fonts.STATES = STATES

local TAB_SYSTEM = { ClassTalentsFrameTabTemplate = true, FriendsTabTemplate = true }
local families = setmetatable({}, { __mode = "k" })

-- Members(env, spec) -> one members table for each family root in the environment.
local function Members(env, spec)
	local root = spec.chain:match("([%w_]+)$")
	families[env] = families[env] or {}
	families[env][root] = families[env][root] or { family = root }
	return families[env][root]
end

-- IsFamily(font) -> whether the font carries the members of one of the families above, or of a family the stub's
-- ModelFontFamilies made (blizzard_fonts.lua), which keeps one member per alphabet.
function Fonts.IsFamily(font)
	local members = rawget(font, "_members")
	return type(members) == "table" and (type(members.family) == "string" or members.roman ~= nil)
end

-- Font(env, name) -> env[name], the Blizzard font made as its XML defines it.
function Fonts.Font(env, name)
	local made = rawget(env, name)
	if made then
		return made
	end
	local spec = assert(DATA.fonts[name], "no font " .. tostring(name) .. " in Tools/data/skins_button_fonts.lua")
	local font = env.CreateFont(name)
	font:SetFont(spec.file, spec.height, spec.flags or "")
	if type(spec.color) == "table" then
		font:SetTextColor(unpack(spec.color))
	end
	if spec.shadowColor then
		font:SetShadowColor(unpack(spec.shadowColor))
	end
	if spec.shadowOffset then
		font:SetShadowOffset(unpack(spec.shadowOffset))
	end
	if spec.justifyH then
		font:SetJustifyH(spec.justifyH)
	end
	if spec.justifyV then
		font:SetJustifyV(spec.justifyV)
	end
	rawset(font, "_members", Members(env, spec))
	return font
end

local function KeyIn(parent, frame)
	local found
	for key, value in pairs(parent) do
		if value == frame and type(key) == "string" and not key:find("^_") and (not found or key < found) then
			found = key
		end
	end
	return found
end

-- Path(frame) -> the frame's global name, else its parent's path and its key on that parent ("<child>" for none).
function Fonts.Path(frame)
	local name = frame:GetName()
	if name then
		return name
	end
	local parent = frame:GetParent()
	if not parent then
		return "?"
	end
	return Fonts.Path(parent) .. "." .. (KeyIn(parent, frame) or "<child>")
end

function Fonts.Row(window, path, label)
	for _, row in ipairs(DATA.buttons) do
		if row.window == window and row.path == path and row.label == label then
			return row
		end
	end
end

-- Rows(window) -> the data's rows for one stand-in window.
function Fonts.Rows(window)
	local rows = {}
	for _, row in ipairs(DATA.buttons) do
		if row.window == window then
			rows[#rows + 1] = row
		end
	end
	return rows
end

function Fonts.Label(frame)
	local kind = frame:GetObjectType()
	if kind ~= "Button" and kind ~= "CheckButton" then
		return nil
	end
	local text = frame:GetFontString()
	return text
end

-- TabSystemButtonMixin:SetTabSelected (TabSystemTemplates.lua:50-67): the selected tab's normal font is
-- GameFontHighlightSmall and the others' GameFontNormalSmall, and the selected tab is disabled.
local function DressTabSystem(env, tab)
	local own = tab.SetTabSelected
	function tab.SetTabSelected(self, selected)
		own(self, selected)
		self:SetNormalFontObject(Fonts.Font(env, selected and "GameFontHighlightSmall" or "GameFontNormalSmall"))
		self:SetEnabled(not selected)
	end
end

-- PanelTabs(env) gives the environment PanelTemplates_SelectTab and _DeselectTab (SharedUIPanelTemplates.lua:614-640):
-- a selected tab is disabled and draws in GameFontHighlightSmall, a deselected one is enabled; and PanelTemplates_SetTab,
-- which selects one of a frame's numbered tabs and deselects the rest. Core/Skin.lua hooks the first two once they
-- exist, so only a test that selects tabs installs them.
function Fonts.PanelTabs(env)
	function env.PanelTemplates_SelectTab(tab)
		tab:Disable()
		tab:SetDisabledFontObject(Fonts.Font(env, "GameFontHighlightSmall"))
	end
	function env.PanelTemplates_DeselectTab(tab)
		tab:Enable()
	end
	function env.PanelTemplates_SetTab(frame, id)
		frame.selectedTab = id
		for i = 1, frame.numTabs do
			local tab = env[frame:GetName() .. "Tab" .. i]
			if i == id then
				env.PanelTemplates_SelectTab(tab)
			else
				env.PanelTemplates_DeselectTab(tab)
			end
		end
	end
end

-- Dress(env, window, frames) gives each listed button its row's state fonts and its label the normal one, as the
-- client makes them, and a tab system's tab Blizzard's selection, which sets its normal font. It returns the dressed
-- buttons with their rows.
function Fonts.Dress(env, window, frames)
	local dressed = {}
	for _, frame in ipairs(frames) do
		local label = Fonts.Label(frame)
		local row = label and Fonts.Row(window, Fonts.Path(frame), label:GetText() or "")
		if row and not row.missing then
			for _, state in ipairs(STATES) do
				if row[state.key] then
					frame[state.set](frame, Fonts.Font(env, row[state.key]))
				end
			end
			label:SetFontObject(Fonts.Font(env, row.normal))
			local template = row.source:match("^(%w+) %(")
			if TAB_SYSTEM[template] then
				DressTabSystem(env, frame)
				frame:SetTabSelected(frame.isSelected == true)
			end
			dressed[#dressed + 1] = { button = frame, row = row }
		end
	end
	return dressed
end

return Fonts
