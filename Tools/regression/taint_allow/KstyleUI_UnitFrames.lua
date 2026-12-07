-- KstyleUI_UnitFrames.lua: reviewed taint-scan exceptions for KstyleUI_UnitFrames/. Tools/regression/README.md has the format.
return {
	["KstyleUI_UnitFrames/Frames.lua"] = {
		why = "A unit frame closes its unit tooltip with Hide only when the client has no GameTooltip:FadeOut, the close Blizzard's unit frames use on OnLeave, and only while the tooltip is this button's own (IsOwned, else GetOwner). GameTooltip is not a layout frame and is never protected, and a tooltip another frame opened is never hidden.",
		calls = {
			["GameTooltip:Hide"] = 1,
		},
	},
	["KstyleUI_UnitFrames/Style.lua"] = {
		why = "Power bar strata moves KstyleUI's own power text FontString and its fill clip frame between the frame's text layer and a KstyleUI layer frame on that strata, both made by KstyleUI under the unit frame's text frame, so the raised bar never covers its text. Neither is protected or a Blizzard object, and the move runs only when the strata or the bar's place changes.",
		calls = {
			["view.powerText:SetParent"] = 1,
			["view.powerFillClip:SetParent"] = 1,
		},
	},
	["KstyleUI_UnitFrames/Auras.lua"] = {
		why = "KstyleUI unit-frame range and visibility fades call holder SetAlpha on range updates and every fade tick. The hook forwards that alpha once to the private aura host so restricted aura children follow the unit frame; Blizzard and other addons do not drive this holder.",
		calls = {
			["view.uf.holder:SetAlpha"] = 1,
		},
	},
}
