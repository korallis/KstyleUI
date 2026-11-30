-- KstyleUI_Skins.lua: reviewed taint-scan exceptions for KstyleUI_Skins/. Tools/regression/README.md has the format.
return {
	["KstyleUI_Skins/Character.lua"] = {
		why = "The paper doll's sidebar tabs (stats, titles, equipment sets, pet) are plain check buttons that Blizzard anchors flush against each other (PaperDollFrame_UpdateSidebarTabLayout), so their rims would cross; the skin re-anchors the first, third and pet tabs a gapSmall from the middle one, inside their own holder, and does it again after Blizzard's layout through hooksecurefunc. CharacterFrame is not protected and the tabs run no secure code, so the re-anchor taints nothing that matters.",
		calls = {
			["PaperDollSidebarTab1:ClearAllPoints"] = 1,
			["PaperDollSidebarTab1:SetPoint"] = 1,
			["PaperDollSidebarTab3:ClearAllPoints"] = 1,
			["PaperDollSidebarTab3:SetPoint"] = 1,
			["PaperDollSidebarTab4:ClearAllPoints"] = 1,
			["PaperDollSidebarTab4:SetPoint"] = 1,
		},
	},
	["KstyleUI_Skins/PartB/GameMenu.lua"] = {
		why = "The game menu's title is a font string on DialogHeaderTemplate, a plate Blizzard hangs 11 units above the frame; the skin anchors the text inside the glass's header band, across it from the title cap's indent to its right padding (two points). GameMenuFrame is not protected and the header runs no secure code, so the re-anchor taints nothing that matters.",
		calls = {
			["GameMenuFrame.Header.Text:ClearAllPoints"] = 1,
			["GameMenuFrame.Header.Text:SetPoint"] = 2,
		},
	},
	["KstyleUI_Skins/PartB/Mail.lua"] = {
		why = "MailFrame.xml anchors the first inbox row below the old portrait header; the skin moves that plain row to twelve units below its 32-unit title band, only when Widgets.MayMove permits it outside combat. Its child item button keeps its own actions and scripts, and MailItem1 is not a protected action frame. With the 28-unit To and Subject boxes the skin also hangs the send form's body scroll frame a gapMedium under the Subject box, under the same Widgets.MayMove check; SendMailScrollFrame is a plain ScrollFrameTemplate that Blizzard only resizes (SendMailFrame_Update), and the compose box inside keeps its own scripts. On Chinese clients the send form's Subject box takes the width of its own middle border art less one, as MailFrame.xml sizes them, because Localization.lua narrows only that art there and the skin's tile on the box would run past the window; SendMailSubjectEditBox is a plain EditBox Blizzard never sizes again, the skin sizes it only when Widgets.MayMove permits, and its scripts and text stay Blizzard's.",
		calls = {
			["MailItem1:ClearAllPoints"] = 1,
			["SendMailScrollFrame:ClearAllPoints"] = 1,
			["SendMailSubjectEditBox:SetWidth"] = 1,
		},
	},
	["KstyleUI_Skins/PartB/Trainer.lua"] = {
		why = "Blizzard_TrainerUI.xml defines the trainer's ScrollBox and money as ordinary frames and TrainButton as a MagicButtonTemplate, with no secure actions. The skin reserves a footer by moving these regions only through Combat.Queue and Widgets.MayMove, without changing their scripts or training actions.",
		calls = {
			["ClassTrainerFrame.ScrollBox:SetPoint"] = 1,
			["ClassTrainerFrame.TrainButton:ClearAllPoints"] = 1,
			["ClassTrainerFrame.TrainButton:SetPoint"] = 1,
			["ClassTrainerFrame.money:ClearAllPoints"] = 1,
			["ClassTrainerFrame.money:SetPoint"] = 1,
		},
	},
	["KstyleUI_Skins/Addons/RestedXP/Chrome.lua"] = {
		why = "RestedXP refreshes or fades guide regions and native text on step changes, guide refreshes and animation ticks. RestAlpha remembers requested alpha and hides only during combat calm; HushText keeps replaced labels transparent. Both hooks guard recursive alpha writes.",
		calls = {
			["region:SetAlpha"] = 1,
			["text:SetAlpha"] = 1,
		},
	},
	["KstyleUI_Skins/Encounter/Warnings.lua"] = {
		why = "The engine runs RaidWarningFrame OnUpdate every shown frame, including warnings posted by DBM or BigWigs. Fade returns when the private plate is hidden and otherwise follows the pooled messages alpha so the glass fades with the warning.",
		calls = {
			["_G[?]:OnUpdate"] = 1,
		},
	},
	["KstyleUI_Skins/Tracker.lua"] = {
		why = "Blizzard objective-tracker updates and fade animations set native tracker label alpha on quest changes and animation ticks; tracker addons may too. Rehush sets zero under a recursion guard because KstyleUI draws the replacement caption.",
		calls = {
			["text:SetAlpha"] = 1,
		},
	},
}
