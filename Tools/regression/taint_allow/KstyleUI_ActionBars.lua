-- KstyleUI_ActionBars.lua: reviewed taint-scan exceptions for KstyleUI_ActionBars/. Tools/regression/README.md has the format.
return {
	["KstyleUI_ActionBars/Slab.lua"] = {
		why = "Parent() moves the crest hub, KstyleUI's own plain frame, between KstyleUI's root, KstyleUI's own crest gate (while the Crest element's Shown rule can hide it) and the Crest element's holder, out of combat, when bars 1 and 2 split or rejoin or that rule changes. Edit Mode never lays it out, and no protected frame anchors to it: its secure travel button and the Spirit Poles are placed over it by coordinates.",
		calls = {
			["Slab.hub:SetParent"] = 1,
		},
	},
	["KstyleUI_ActionBars/SlabTrackers.lua"] = {
		why = "frame is the layout holder of KstyleUI's own class resource row or swing timer (unitframes.resource, meters.swing), never a Blizzard frame. "
			.. "Only KstyleUI's Layout places them: when their layout changes, when a link, visibility rule or re-registration places them again "
			.. "without a LayoutChanged, and while the player drags one in Layout Mode, once per frame the cursor moves (Layout.Preview). "
			.. "The hook is how the Frames tracker strip follows those moves. Restand returns at once unless that strip is shown, then reads "
			.. "each bar's child frames (each module draws inside one) and places the strip; it never moves the hooked frame.",
		calls = {
			["frame:SetPoint"] = 1,
		},
	},
	["KstyleUI_ActionBars/Button.lua"] = {
		why = "GameTooltip is hidden when the pointer leaves a KstyleUI action button that showed it, and only while that button owns it, as Blizzard's own action buttons do. GameTooltip is not a layout frame.",
		calls = {
			["GameTooltip:Hide"] = 1,
		},
	},
	["KstyleUI_ActionBars/SlabStorm.lua"] = {
		why = "Read() asks C_UnitAuras.GetPlayerAuraBySpellID only after Restricted() (SlabMedals.Restricted, C_Secrets.ShouldAurasBeSecret) says auras are readable; the guard moved into the shared crest helper, so the scanner no longer sees it in this file.",
		calls = {
			["C_UnitAuras.GetPlayerAuraBySpellID"] = 1,
		},
	},
	["KstyleUI_ActionBars/SlabUnleashed.lua"] = {
		why = "Readable() asks C_UnitAuras.GetUnitAuraBySpellID only after Medals.Restricted() (C_Secrets.ShouldAurasBeSecret) says auras are readable, and passes each result through Widgets.IsSecret (issecretvalue) before it uses it.",
		calls = {
			["C_UnitAuras.GetUnitAuraBySpellID"] = 1,
		},
	},
	["KstyleUI_ActionBars/SlabRail.lua"] = {
		why = "Started() asks C_UnitAuras.GetUnitAuraBySpellID only after Medals.Restricted() (C_Secrets.ShouldAurasBeSecret) says auras are readable, and passes each result and its fields through Widgets.IsSecret (issecretvalue) before it compares them. "
			.. "GameTooltip shows a rail medal's spell or trinket tooltip while the pointer is over the medal and hides on mouse-out, only while that medal owns it, as Blizzard's own buttons do. GameTooltip is not a layout frame and is never protected. "
			.. "Rail.Place moves the rail, KstyleUI's own frame, between the crest it was built on and KstyleUI's own Cooldown rail holder when Where the rail sits changes. Its seats and crown hold engine AuraContainer slots, so the move runs only outside InCombatLockdown; a move asked for in combat waits in Combat.Queue with the rail's anchor, its seats staying laid where they are. Edit Mode never lays it out and no Blizzard frame anchors to it.",
		calls = {
			["C_UnitAuras.GetUnitAuraBySpellID"] = 1,
			["GameTooltip:Hide"] = 1,
			["r:SetParent"] = 1,
		},
	},
	["KstyleUI_ActionBars/Flyout.lua"] = {
		why = "GameTooltip is hidden when the pointer leaves a KstyleUI flyout button that showed it, and only while that button owns it. GameTooltip is not a layout frame.",
		calls = {
			["GameTooltip:Hide"] = 1,
		},
	},
	["KstyleUI_ActionBars/SlabVigil.lua"] = {
		why = "Inner Fire's charges are read only when Medals.Restricted() (ShouldAurasBeSecret) says auras are not secret, and the count passes Widgets.IsSecret (issecretvalue) before any comparison. "
			.. "Lift() moves Shadowform's glow and glyph textures, KstyleUI's own regions, between the flood piece (Medals.Piece, KstyleUI's own plain frame) and its own plain child frame "
			.. "(CreateFrame \"Frame\", no template), so they draw over the priest's halo while it shows and share the piece's draw order while it does not. "
			.. "It runs on two paths: Fire() and Flood() call it when the crest trackers build a piece, which they do only while Medals.Locked() (combat lockdown or secret auras) is false, "
			.. "and the crest commit calls it after Orb.Commit(), which returns at once while Medals.Locked() is true, so there it reparents only when the halo's shown state changed. "
			.. "Neither frame is protected, Edit Mode never lays them out, "
			.. "and no protected frame anchors to them.",
		calls = {
			["C_UnitAuras.GetPlayerAuraBySpellID"] = 1,
			["region:SetParent"] = 1,
		},
	},
	["KstyleUI_ActionBars/SlabMedals.lua"] = {
		why = "Seat() in Medals.Drain moves each copy's clip, KstyleUI's own plain clipping frame (CreateFrame \"Frame\", no template) that holds only a torment spire's aura texture, "
			.. "onto the spire piece and straight back into the aura slot it was created in, in the same call, so the texture anchors with a valid rect: "
			.. "once when the spire is built, and when the spire shows while Medals.Restricted() (C_Secrets.ShouldAurasBeSecret) says auras are readable and the texture's rect is not valid. "
			.. "The clip is not protected, Edit Mode never lays it out, and no protected frame anchors to it; the piece is KstyleUI's own plain frame "
			.. "and the slot is a button of KstyleUI's own aura container (CustomAuraContainerTemplate).",
		calls = {
			["copy.clip:SetParent"] = 2,
		},
	},
}
