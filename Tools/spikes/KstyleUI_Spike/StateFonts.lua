-- StateFonts.lua: the statefont spike records the font each window's button labels draw in through every button state, and whether hooks on a label see the client swap it.
local _, ns = ...

local WINDOWS = {
	"GameMenuFrame", "CharacterFrame", "PlayerSpellsFrame", "WorldMapFrame", "LFGParentFrame", "MailFrame",
	"OpenMailFrame", "MerchantFrame", "ProfessionsFrame", "ClassTrainerFrame", "AddonList", "CommunitiesFrame",
	"FriendsFrame", "LegacySystemFrame", "LootFrame", "GroupLootFrame1", "GroupLootFrame2", "GroupLootFrame3",
	"GroupLootFrame4", "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "ReadyCheckFrame",
	"QuestFrame", "ObjectiveTrackerFrame",
}
local STATE_FONTS = {
	{ key = "normal", get = "GetNormalFontObject" },
	{ key = "highlight", get = "GetHighlightFontObject" },
	{ key = "disabled", get = "GetDisabledFontObject" },
}
local HOOKED = { "SetFontObject", "SetFont" }
local USER_SCALED = {
	"UserScaledFontGameNormal", "UserScaledFontGameHighlight", "UserScaledFontGameNormalSmall",
	"UserScaledFontGameHighlightSmall", "UserScaledFontGameNormalLarge",
}
local ALPHABETS = { "roman", "russian" }
local POLL_SECONDS = 0.1
local WALK_EVERY = 10
local WINDOW = 900
local DEPTH = 8
local PROBE_FONT = "KstyleUISpikeStateFontProbe"

local fires = setmetatable({}, { __mode = "k" })
local probeFonts = 0

local function FontName(font)
	if type(font) ~= "table" or type(font.GetName) ~= "function" then
		return nil
	end
	return ns.Describe(font:GetName()) or "<unnamed>"
end

local function Shown(text)
	local face, size, flags = text:GetFont()
	return { font = FontName(text:GetFontObject()), face = ns.Describe(face), size = ns.Describe(size), flags = ns.Describe(flags) }
end

local function Hook(text)
	if fires[text] then
		return
	end
	local counts = { SetFontObject = 0, SetFont = 0 }
	fires[text] = counts
	for _, method in ipairs(HOOKED) do
		hooksecurefunc(text, method, function()
			counts[method] = counts[method] + 1
		end)
	end
end

local function Mark(text)
	local counts = fires[text]
	return { SetFontObject = counts.SetFontObject, SetFont = counts.SetFont }
end

local function Fired(text, mark)
	local counts = fires[text]
	return { SetFontObject = counts.SetFontObject - mark.SetFontObject, SetFont = counts.SetFont - mark.SetFont }
end

local function Step(button, text, method, ...)
	local mark = Mark(text)
	local ok, err = pcall(button[method], button, ...)
	local shown = Shown(text)
	shown.fired = Fired(text, mark)
	shown.enabled = button:IsEnabled()
	if not ok then
		shown.error = tostring(err)
	end
	return shown
end

local function KeyIn(parent, frame)
	local found
	for key, value in pairs(parent) do
		if type(key) == "string" and not key:find("^_") and not ns.IsSecret(value) and value == frame and (not found or key < found) then
			found = key
		end
	end
	return found
end

local function Path(frame, depth)
	local name = frame:GetName()
	if name then
		return name
	end
	local parent = frame:GetParent()
	if not parent or depth > DEPTH then
		return "?"
	end
	return Path(parent, depth + 1) .. "." .. (KeyIn(parent, frame) or "<child>")
end

local function Probe(window, button, text)
	Hook(text)
	local entry = { window = window, path = Path(button, 0), label = ns.Describe(text:GetText()), stateFonts = {}, hovers = 0 }
	for _, state in ipairs(STATE_FONTS) do
		entry.stateFonts[state.key] = FontName(button[state.get](button))
	end
	local locked, buttonState, enabled = button:IsHighlightLocked(), button:GetButtonState(), button:IsEnabled()
	entry.wasEnabled, entry.wasLocked, entry.pointer = enabled, locked, button:IsMouseOver()
	entry.rest = Shown(text)
	entry.lock = Step(button, text, "LockHighlight")
	entry.unlock = Step(button, text, "UnlockHighlight")
	if not ns.IsSecret(buttonState) then
		entry.pushed = Step(button, text, "SetButtonState", "PUSHED")
		entry.released = Step(button, text, "SetButtonState", "NORMAL")
		if buttonState ~= "NORMAL" then
			button:SetButtonState(buttonState)
		end
	end
	if enabled then
		entry.disabled = Step(button, text, "Disable")
		entry.enabled = Step(button, text, "Enable")
	else
		entry.enabled = Step(button, text, "Enable")
		entry.disabled = Step(button, text, "Disable")
	end
	if locked == true then
		button:LockHighlight()
	end
	return entry
end

local function IsForbidden(frame)
	return type(frame.IsForbidden) == "function" and frame:IsForbidden() == true
end

local function Buttons(frame, depth, found)
	if depth > DEPTH or IsForbidden(frame) then
		return found
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		local kind = not IsForbidden(child) and child:GetObjectType()
		if (kind == "Button" or kind == "CheckButton") and child:IsVisible() and child:GetFontString() then
			found[#found + 1] = child
		end
		Buttons(child, depth + 1, found)
	end
	return found
end

local function Look(object)
	return {
		font = { object:GetFont() },
		textColor = { object:GetTextColor() },
		shadowColor = { object:GetShadowColor() },
		shadowOffset = { object:GetShadowOffset() },
		spacing = object:GetSpacing(),
		justifyH = object:GetJustifyH(),
		justifyV = object:GetJustifyV(),
		indentedWordWrap = object:GetIndentedWordWrap(),
	}
end

local function Read(make)
	local ok, result = pcall(function() return Look(make()) end)
	return ok and result or { error = tostring(result) }
end

local function NewProbeFont()
	probeFonts = probeFonts + 1
	return CreateFont(PROBE_FONT .. probeFonts)
end

local function OwnLookAfterSetFontObject(root)
	local text = root:CreateFontString(nil, "OVERLAY")
	text:SetFontObject(GameFontNormal)
	text:SetTextColor(0, 1, 0)
	text:SetShadowColor(1, 0, 0)
	text:SetShadowOffset(3, -3)
	text:SetSpacing(4)
	text:SetJustifyH("RIGHT")
	text:SetJustifyV("TOP")
	text:SetIndentedWordWrap(true)
	text:SetFontObject(GameFontHighlight)
	return text
end

local function Members(font)
	local members = {}
	for _, alphabet in ipairs(ALPHABETS) do
		local ok, member = pcall(font.GetFontObjectForAlphabet, font, alphabet)
		members[alphabet] = ok and type(member) == "table" and ns.Describe((member:GetFont())) or ("error: " .. tostring(member))
	end
	return members
end

local function CopiedFamily()
	local copy = NewProbeFont()
	copy:CopyFontObject(GameFontNormal)
	return { source = Members(GameFontNormal), copy = Members(copy) }
end

local function Measure()
	local root = ns.Root()
	local ok, family = pcall(CopiedFamily)
	return {
		fontString = Read(function() return root:CreateFontString(nil, "OVERLAY") end),
		font = Read(NewProbeFont),
		editBox = Read(function() return CreateFrame("EditBox", nil, root) end),
		ownLookAfterSetFontObject = Read(function() return OwnLookAfterSetFontObject(root) end),
		gameFontHighlight = Read(function() return GameFontHighlight end),
		copiedFamily = ok and family or { error = tostring(family) },
	}
end

local function UserScaled()
	local sizes = {}
	for _, name in ipairs(USER_SCALED) do
		local font = _G[name]
		sizes[name] = type(font) == "table" and ns.Describe((select(2, font:GetFont()))) or "absent"
	end
	return sizes
end

local function Skins()
	local core = _G.KstyleUI
	if type(core) ~= "table" or type(core.Modules) ~= "table" or type(core.Modules.IsRunning) ~= "function" then
		return "KstyleUI not loaded"
	end
	local ok, running = pcall(core.Modules.IsRunning, "Skins")
	if not ok then
		return "error: " .. tostring(running)
	end
	return running and "on" or "off"
end

local function Windows(extra)
	local names = {}
	for _, name in ipairs(WINDOWS) do
		names[#names + 1] = name
	end
	for name in extra:gmatch("%S+") do
		names[#names + 1] = name
	end
	return names
end

ns.Register("statefont", {
	summary = "records the font each window's button labels draw in as the buttons change state, and whether hooks on a label see it. Open each window and move the pointer over its buttons, then /reload.",
	Run = function(run, args)
		run:Set("skins", Skins())
		run:Set("measurements", Measure())
		run:Set("userScaled", UserScaled())
		local names = Windows(args or "")
		local absent = {}
		for _, name in ipairs(names) do
			if type(_G[name]) ~= "table" then
				absent[#absent + 1] = name
			end
		end
		run:Set("absentWindows", absent)
		local tracked, ticks = {}, 0
		local function Discover()
			for _, name in ipairs(names) do
				local window = _G[name]
				if type(window) == "table" and not IsForbidden(window) and window:IsVisible() then
					for _, button in ipairs(Buttons(window, 1, {})) do
						if not tracked[button] then
							local text = button:GetFontString()
							local entry = Probe(name, button, text)
							tracked[button] = { text = text, entry = entry, over = button:IsMouseOver(), mark = Mark(text) }
							run:Add("buttons", entry)
						end
					end
				end
			end
		end
		local function Follow()
			for button, track in pairs(tracked) do
				local over = button:IsVisible() and button:IsMouseOver()
				if over ~= track.over then
					local entry, shown = track.entry, Shown(track.text)
					shown.fired = Fired(track.text, track.mark)
					shown.enabled = button:IsEnabled()
					if over then
						entry.hovers = entry.hovers + 1
						entry.hover = entry.hover or shown
					else
						entry.leave = entry.leave or shown
					end
					track.over, track.mark = over, Mark(track.text)
				end
			end
		end
		local ticker = ns.Ticker(POLL_SECONDS, function()
			ticks = ticks + 1
			if ticks % WALK_EVERY == 1 and not ns.InCombat() then
				Discover()
			end
			Follow()
		end)
		ns.After(WINDOW, function() ns.Stop("statefont", "timeout", run) end)
		run:Note("skins " .. tostring(run.data.results.skins) .. ". Open each window, move the pointer over its buttons, then type /reload.")
		return function()
			if ticker then
				ticker:Cancel()
			end
		end
	end,
})
