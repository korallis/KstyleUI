-- Safe.lua: taint-safe helpers: hide Blizzard frames by reparenting them onto a hidden frame that spans UIParent, so a hidden frame whose anchors name no frame (they hang on its parent) keeps a rect for Edit Mode and the client to read, keep a reparent pending until it takes and retry one that fails, weak-keyed per-frame side tables, and GameTooltip at Blizzard's default anchor only where the anchor helper and the tooltip have all they need.
local _, ns = ...

local Safe = {}
ns.Safe = Safe

local RETRY_DELAY, RETRIES = 1, 3
local WEAK = { __mode = "k" }
local wanted = setmetatable({}, WEAK)
local hidden = setmetatable({}, WEAK)
local originals = setmetatable({}, WEAK)
local waiting = setmetatable({}, WEAK)
local side = setmetatable({}, WEAK)
local hiddenParent
local listening = false
local schedule, apply

local function log(message)
	ns.DevTest.Log("Safe", message)
end

local function caller()
	if debugstack then
		local line = debugstack(3, 1, 0)
		if type(line) == "string" then
			return " (" .. line:gsub("%s+$", "") .. ")"
		end
	end
	return ""
end

local function onEditModeExit()
	if EventRegistry and EventRegistry.UnregisterCallback then
		EventRegistry:UnregisterCallback("EditMode.Exit", Safe)
	end
	listening = false
	for frame, request in pairs(waiting) do
		waiting[frame] = nil
		schedule(frame, request)
	end
end

local function waitForEditMode(frame, request)
	waiting[frame] = request
	if listening then
		return
	end
	if EventRegistry and EventRegistry.RegisterCallback then
		listening = true
		EventRegistry:RegisterCallback("EditMode.Exit", onEditModeExit, Safe)
	elseif C_Timer and C_Timer.After then
		C_Timer.After(1, onEditModeExit)
		log("EventRegistry missing; polling for the end of Edit Mode")
	end
end

local function editModeOpen()
	if EditModeManagerFrame and EditModeManagerFrame:IsShown() then
		return true
	end
	return EditModeManagerFrame ~= nil and EditModeManagerFrame.IsEditModeActive ~= nil and EditModeManagerFrame:IsEditModeActive() == true
end

local function reparent(frame, want)
	local parent = frame:GetParent()
	if want == "hide" then
		if parent ~= hiddenParent then
			originals[frame] = parent
			frame:SetParent(hiddenParent)
		end
		hidden[frame] = frame:GetParent() == hiddenParent or nil
		return hidden[frame] == true
	end
	if parent == hiddenParent then
		frame:SetParent(originals[frame])
		if frame:GetParent() == hiddenParent then
			return false
		end
	end
	hidden[frame], originals[frame] = nil, nil
	return true
end

local function retry(frame, request)
	request.failed = request.failed + 1
	local what = "the " .. request.want .. " of " .. tostring(frame:GetName())
	if request.failed > RETRIES or not (C_Timer and C_Timer.After) then
		log(what .. " did not take; the next request tries again")
		return
	end
	log(what .. " did not take; retry " .. request.failed .. " of " .. RETRIES)
	C_Timer.After(RETRY_DELAY, function()
		apply(frame, request)
	end)
end

function apply(frame, request)
	if request == nil or wanted[frame] ~= request then
		return
	end
	if InCombatLockdown() then
		ns.Combat.Queue(function()
			apply(frame, request)
		end)
		return
	end
	if editModeOpen() then
		waitForEditMode(frame, request)
		return
	end
	local ok, done = ns.Call(reparent, frame, request.want)
	if not (ok and done) then
		retry(frame, request)
	elseif wanted[frame] == request then
		wanted[frame] = nil
	end
end

function schedule(frame, request)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			apply(frame, request)
		end)
	else
		apply(frame, request)
	end
end

local function ask(frame, want)
	local request = { want = want, failed = 0 }
	wanted[frame] = request
	schedule(frame, request)
end

local function isFrame(frame)
	return type(frame) == "table" and type(frame.SetParent) == "function" and type(frame.GetParent) == "function"
end

function Safe.HideBlizzard(frame)
	if frame == nil then
		log("HideBlizzard: frame missing on this client; skipped" .. caller())
		return
	end
	if not isFrame(frame) then
		error("KstyleUI.Safe.HideBlizzard: expected a frame, got " .. type(frame), 2)
	end
	if hidden[frame] and wanted[frame] == nil and frame:GetParent() == hiddenParent then
		return
	end
	if not hiddenParent then
		hiddenParent = CreateFrame("Frame")
		hiddenParent:SetAllPoints(UIParent)
		hiddenParent:Hide()
	end
	ask(frame, "hide")
end

function Safe.RestoreBlizzard(frame)
	if frame == nil then
		return
	end
	if not isFrame(frame) then
		error("KstyleUI.Safe.RestoreBlizzard: expected a frame, got " .. type(frame), 2)
	end
	if not hidden[frame] and wanted[frame] == nil then
		return
	end
	ask(frame, "restore")
end

function Safe.IsHidden(frame)
	return hidden[frame] == true
end

function Safe.Side(frame)
	if type(frame) ~= "table" then
		error("KstyleUI.Safe.Side: expected a frame, got " .. type(frame), 2)
	end
	local state = side[frame]
	if not state then
		state = {}
		side[frame] = state
	end
	return state
end

local ANCHOR_METHODS = { "SetOwner", "SetPoint" }
local POINT_METHODS = { "GetPoint" }
local loggedMissing = {}

local function missingMethod(object, methods)
	for i = 1, #methods do
		if type(object[methods[i]]) ~= "function" then
			return methods[i]
		end
	end
end

local function missingFrom(label, object, methods)
	if type(object) ~= "table" then
		return label
	end
	local method = missingMethod(object, methods)
	return method and label .. ":" .. method
end

local function missingForDefaultTooltip(tooltip, methods)
	if type(GameTooltip_SetDefaultAnchor) ~= "function" then
		return "GameTooltip_SetDefaultAnchor"
	end
	local editMode = GameTooltipDefaultContainer
	return missingFrom("SharedTooltipDefaultContainer", SharedTooltipDefaultContainer, POINT_METHODS)
		or editMode ~= nil and missingFrom("GameTooltipDefaultContainer", editMode, POINT_METHODS)
		or missingFrom("GameTooltip", tooltip, ANCHOR_METHODS)
		or missingFrom("GameTooltip", tooltip, methods)
end

function Safe.DefaultTooltip(owner, methods)
	local tooltip = GameTooltip
	local missing = missingForDefaultTooltip(tooltip, methods)
	if missing then
		if not loggedMissing[missing] then
			loggedMissing[missing] = true
			log(missing .. " is missing; tooltips that need it stay closed")
		end
		return nil
	end
	GameTooltip_SetDefaultAnchor(tooltip, owner)
	return tooltip
end
