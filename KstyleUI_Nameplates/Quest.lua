-- Quest.lua: quest progress on a quest mob's plate: the first open objective's count from the unit's tooltip in quest gold after the name, its type icon from the quest log, the rise it adds above the name for the auras and the stacking bounds, and its fade, layout and clearing with the plate.
local _, ns = ...

local K = KstyleUI
local Widgets, Tokens = K.Widgets, K.Tokens
local Logic, Settings, Plate = ns.Logic, ns.Settings, ns.Plate
local IsSecret, IsTrue, LogOnce = Logic.IsSecret, ns.IsTrue, ns.LogOnce
local StyleFont, NewText, TooltipLines = ns.StyleFont, ns.NewText, ns.TooltipLines
local BADGE_GAP, SUB_GAP = Plate.BADGE_GAP, Plate.SUB_GAP

local QUEST_ICONS, QUEST_ICON = { monster = "crosshair_attack_48", item = "crosshair_lootall_48" }, "crosshair_quest_48"
local objectives

function Plate.QuestChanged()
	objectives = nil
end

local function ObjectiveType(text)
	if not objectives then
		objectives = {}
		local log = C_QuestLog
		local count = log and type(log.GetNumQuestLogEntries) == "function" and type(log.GetInfo) == "function"
			and type(log.GetQuestObjectives) == "function" and log.GetNumQuestLogEntries()
		if IsSecret(count) or type(count) ~= "number" then
			LogOnce("quest-log", "the quest log API is missing; objective icons show the quest icon")
			count = 0
		end
		for i = 1, count do
			local info = log.GetInfo(i)
			local id = type(info) == "table" and not IsTrue(info.isHeader) and info.questID
			for _, goal in ipairs(type(id) == "number" and not IsSecret(id) and log.GetQuestObjectives(id) or {}) do
				if not IsSecret(goal.text) and type(goal.text) == "string" then objectives[goal.text] = goal.type end
			end
		end
	end
	return objectives[text] or objectives[(text:gsub("^[%s%-]+", ""))]
end

local function QuestProgress(unit, typed)
	local lines, kinds = TooltipLines(unit, "quest progress")
	local hidden = false
	for _, line in ipairs(lines or {}) do
		local text = type(line) == "table" and not IsSecret(line.type) and line.type == kinds.QuestObjective and not IsTrue(line.completed) and line.leftText
		if IsSecret(text) then
			hidden = true
		elseif type(text) == "string" then
			local count = text:match("%d+/%d+") or text:match("%d+%%")
			if count then return count, typed and ObjectiveType(text) end
		end
	end
	if hidden then return false end
end

function Plate.QuestRise(plate)
	local text = plate.questText
	if not (text and text:IsShown()) then return 0 end
	local size = Settings.Get("markers.questSize")
	local tall = plate.questIcon:IsShown() and size * math.max(1, Settings.Get("markers.questIconScale")) or size
	return math.max(0, tall - (plate.whoSize or Settings.Get("name.size")))
end

function Plate:UpdateQuest()
	local on = Settings.Get("markers.questText") and self.nameEnabled and not Plate.MarkersHidden()
	if not (on or self.questText) then return end
	local typed, count, kind = Settings.Get("markers.questIcon")
	if on and self.sample then
		count, kind = self.sample.questText, self.sample.questType
	elseif on and self.quest and self.unit then
		count, kind = QuestProgress(self.unit, typed)
	end
	local text, rise = self.questText, Plate.QuestRise(self)
	if count == false then count, kind = text and text.count, text and text.kind end
	if count and not text then
		text = NewText(self, "LEFT")
		text:SetTextColor(Tokens.Color("quest"))
		self.questText, self.questIcon = text, self:CreateTexture(nil, "OVERLAY")
		self:SetNameAlpha(self.name:GetAlpha())
	end
	if not text then return end
	text.kind = kind
	if count ~= text.count then
		text.count = count
		if count then text:SetText(count) end
		text:SetShown(count ~= nil)
	end
	local atlas = count and typed and (QUEST_ICONS[kind] or QUEST_ICON) or false
	if atlas ~= self.questIcon.atlas then
		self.questIcon.atlas = atlas
		local api = C_Texture and C_Texture.GetAtlasInfo
		local known = atlas and type(api) == "function" and api(atlas) ~= nil
		if known then self.questIcon:SetAtlas(atlas) elseif atlas then LogOnce("quest-atlas", "the client lacks " .. atlas .. "; quest progress shows no icon") end
		self.questIcon:SetShown(known)
		self:LayoutQuest()
	end
	if Plate.QuestRise(self) ~= rise then self:Reflow() end
end

function Plate:LayoutQuest()
	local text, icon = self.questText, self.questIcon
	if not text then return end
	local size = Settings.Get("markers.questSize")
	StyleFont(text, size, Settings.Get("name.outline"), "number")
	local side = size * Settings.Get("markers.questIconScale")
	Widgets.Size(icon, side, side)
	local after = self.pvpBadge and self.pvpBadge:IsShown() and self.pvpBadge or self.name
	local typed = icon:IsShown()
	icon:ClearAllPoints()
	text:ClearAllPoints()
	Widgets.Point(icon, "BOTTOMLEFT", after, "BOTTOMRIGHT", BADGE_GAP, 0)
	Widgets.Point(text, "BOTTOMLEFT", typed and icon or after, "BOTTOMRIGHT", typed and SUB_GAP or BADGE_GAP, 0)
end

function Plate:FadeQuest(alpha)
	if self.questText then self.questText:SetAlpha(alpha); self.questIcon:SetAlpha(alpha) end
end

function Plate:ClearQuest()
	if self.questText then self.questText.count, self.questIcon.atlas = nil, nil; self.questText:Hide() end
end
