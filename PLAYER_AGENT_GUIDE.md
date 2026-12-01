# KstyleUI guide for a player's AI agent

This guide is for an AI agent, or a person, that changes a player's KstyleUI settings and layout outside the game. It ships in the `KstyleUI` addon folder of every release, so it describes the version installed beside it. `SETTINGS_REFERENCE.md`, in the same folder, lists every setting.

It is not the guide to changing KstyleUI's code; that one lives with the source on GitHub.

## 1. Close the game first, and copy the file

The game reads the settings file once at login and writes it again at logout, at `/reload` and when the game exits. An edit made while the game runs is lost the next time the game writes the file.

1. Quit World of Warcraft completely. Logging out to the character list is not enough.
2. Copy `KstyleUI.lua` (section 2) to a backup before you change it.
3. Make the change, then start the game and check it (section 7).

If something goes wrong, quit the game and put the backup back.

## 2. Where things live

The file is:

```text
World of Warcraft/_forever_/WTF/Account/<ACCOUNT>/SavedVariables/KstyleUI.lua
```

`<ACCOUNT>` is the account's folder name. The file is plain Lua that sets one table, `KstyleUIDB`:

| Field | What it holds |
| --- | --- |
| `version` | The saved data's version. Never change it: KstyleUI uses it to upgrade old data. |
| `profiles[<profile>][<Section>][<key>]` | Settings. Each profile is a table of sections, such as `UnitFrames` or `Chat`, and each section a table of settings. For example `profiles.Default.UnitFrames.player.fonts.health.size`. |
| `characters["<Realm>-<Name>"]` | The name of the profile each character uses. |
| `layouts[<profile>][<panel key>]` | Where each panel sits, per profile (section 3). |
| `account` | Choices for the whole account, such as saved named layouts and which profile each specialization uses. Leave it alone unless a reference row names it. |
| `devlog` | KstyleUI's own diagnostic log. Leave it alone. |

The first profile is called `Default`. Only values that differ from the defaults are saved, so most settings are absent from the file: to change one, add its key with the new value. A key with dots is a nested table: `player.fonts.health.size = 14` is written as

```lua
KstyleUIDB = {
	["profiles"] = {
		["Default"] = {
			["UnitFrames"] = {
				["player"] = {
					["fonts"] = {
						["health"] = {
							["size"] = 14,
						},
					},
				},
			},
		},
	},
}
```

Keep every other table in the file as it is; the example shows only the path. A module's on and off switch is its section's `enabled` key, such as `profiles.Default.Chat.enabled = true`.

<!-- generated:modules -->
Sections with a module switch: `ActionBars`, `Auras`, `Bags`, `Chat`, `CombatText`, `Cooldowns`, `DataBars`, `GroupFrames`, `Meters`, `Minimap`, `Nameplates`, `QoL`, `Skins`, `Tooltips`, `UnitFrames`.
<!-- /generated:modules -->

## 3. Panel places

`layouts[<profile>][<panel key>]` holds the fields below for one panel. Only fields that differ from the panel's default are saved. Positions and offsets are in root units, KstyleUI's own screen units; `/kstyle layout` shows a selected panel's anchor, offsets, size and scale in the same units.

| Field | Values |
| --- | --- |
| `anchor` | One of the nine anchors below. The panel's anchor point sits at the same point of the screen. |
| `x`, `y` | Root units from the anchor, from -8192 to 8192. |
| `width`, `height` | The panel's size, for a panel whose width and height can change (section 4). Other panels ignore them. |
| `scale` | 0.5 to 2, for a panel that can scale (section 4). |
| `shown` | One of the Shown rules below. |
| `alphaCombat`, `alphaIdle` | Opacity in and out of combat, 0 to 1. |
| `strata` | One of the strata below: which panels draw on top. |
| `attachTo` | Another panel's key to sit beside it, or `""` for the panel's own place. |
| `side` | Where it sits by the panel it is attached to: `above`, `below`, `left` or `right`, centred; or `aboveLeft`, `aboveRight`, `belowLeft`, `belowRight`, `leftTop`, `leftBottom`, `rightTop`, `rightBottom` to line up that edge. |
| `offset` | Gap from the attached panel in root units; negative overlaps. |
| `matchWidth`, `matchHeight` | `true` to take the attached panel's width or height, for a panel whose size can change. |
| `extraWidth`, `extraHeight` | Root units added to a matched width or height. |
| `link` | Optional fine placement: `{ point, target, x, y, width, height, snap }`. `point` and `target` are anchors that join a point of this panel to a point of the attached panel, `x` and `y` offset it, `width` and `height` name a panel whose size to match, and `snap` names the one panel to snap to while dragging. |

A place is saved whole: once any of `anchor`, `x` and `y` differs from the default, all three are saved. Always write the three together.

Under the Medallions HUD style, the default, many panels keep their place under a second key, `medallions:<panel key>`, as section 4 lists. For those panels write the listed fields there, and the other fields under the plain key. If you saved a named layout and gave it to a specialization, its places replace the profile's while that specialization is active.

<!-- generated:shown -->
Shown rules: `"always"` Always, `"combat"` In combat only, `"noCombat"` Out of combat only, `"party"` In a party only, `"raid"` In a raid only, `"solo"` When solo only, `"noParty"` Not in a party, `"noRaid"` Not in a raid, `"noSolo"` In a group only, `"target"` With a target, `"combatTarget"` In combat or with a target, `"mounted"` When mounted only, `"noMounted"` Not while mounted, `"mouseover"` On mouseover, `"never"` Never.

Strata: `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High.

Anchors: `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right.
<!-- /generated:shown -->

## 4. Every panel key

These are the panels KstyleUI places when every module is on, at the default settings. A switched-off extra, such as action bar 3, an extra aura row or a second meter window, adds its own panel when it is turned on; `/kstyle layout` names it, and its key appears under `layouts` once it is moved.

<!-- generated:panels -->
| Panel key | Panel | Module | Width and height | Scale | Under the Medallions style, saved under `medallions:<key>` |
| --- | --- | --- | --- | --- | --- |
| `actionbars.bar1` | Action bar 1 | ActionBars | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
| `actionbars.bar2` | Action bar 2 | ActionBars | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
| `actionbars.bar4` | Action bar 4 | ActionBars | fixed | 0.5 to 2 | nothing |
| `actionbars.bar5` | Action bar 5 | ActionBars | fixed | 0.5 to 2 | nothing |
| `actionbars.crest` | Crest | ActionBars | fixed | 0.5 to 2 | nothing |
| `actionbars.pet` | Pet bar | ActionBars | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
| `actionbars.rail` | Cooldown rail | ActionBars | fixed | 0.5 to 2 | nothing |
| `actionbars.stance` | Stance bar | ActionBars | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
| `auras.buffs` | Buffs | Auras | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
| `auras.debuffs` | Debuffs | Auras | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
| `bags.bank` | Bank window | Bags | fixed | 0.5 to 2 | nothing |
| `bags.inventory` | Bag window | Bags | fixed | 0.5 to 2 | nothing |
| `chat.main` | Chat | Chat | can change | fixed | nothing |
| `combattext.player` | Your combat text | CombatText | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `databars.honor` | Honour bar | DataBars | can change | fixed | `anchor`, `x`, `y`, `scale` |
| `databars.rep` | Reputation bar | DataBars | can change | fixed | `anchor`, `x`, `y`, `scale` |
| `databars.strip` | Data strip | DataBars | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `databars.xp` | Experience bar | DataBars | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `groupframes.party` | Party frames | GroupFrames | fixed | 0.5 to 2 | nothing |
| `groupframes.raid` | Raid frames | GroupFrames | fixed | 0.5 to 2 | nothing |
| `integrations.KstyleUI_WeakAuras1` | WeakAuras anchor 1 | Integrations | fixed | fixed | nothing |
| `integrations.KstyleUI_WeakAuras2` | WeakAuras anchor 2 | Integrations | fixed | fixed | nothing |
| `integrations.announcementLane` | Boss announcements | Integrations | fixed | fixed | nothing |
| `integrations.timerLane` | Boss timers | Integrations | fixed | fixed | nothing |
| `meters.damage` | Damage meter | Meters | can change | fixed | nothing |
| `meters.swing` | Swing timer | Meters | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `meters.threat` | Threat meter | Meters | can change | fixed | nothing |
| `minimap.main` | Minimap | Minimap | can change | fixed | `anchor`, `x`, `y`, `scale` |
| `nameplates.plate` | Nameplate size | Nameplates | can change | fixed | nothing |
| `qol.lootfeed` | Loot feed | QoL | fixed | fixed | nothing |
| `tooltips.anchor` | Tooltip anchor | Tooltips | fixed | 0.5 to 2 | nothing |
| `unitframes.boss` | Boss frames | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.castbar.player` | Player cast bar | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.castbar.target` | Target cast bar | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.focus` | Focus frame | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.focustarget` | Focus target | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.pet` | Pet frame | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.player` | Player frame | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.resource` | Class resource | UnitFrames | can change | fixed | nothing |
| `unitframes.target` | Target frame | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
| `unitframes.targettarget` | Target of target | UnitFrames | can change | fixed | `anchor`, `x`, `y`, `width`, `height`, `scale` |
<!-- /generated:panels -->

## 5. Every setting

`SETTINGS_REFERENCE.md` lists each setting with its section, key, type, default, allowed values, label and help, as the settings window shows them.

<!-- generated:count -->
The reference lists 4246 settings in 29 sections.
<!-- /generated:count -->

Write only keys the reference lists, or a module switch from section 2, with a value of the listed type and inside the listed range or choices.

## 6. Safe ways to change things, in order

1. The settings window (`/kstyle`) and Layout Mode (`/kstyle layout`). They check every value and can be undone.
2. `/kstyle`, then Profiles, then Share, then Import, with a profile string someone shared. Import shows what will change and makes a backup first.
3. The settings file, only with the game closed (section 1).

When KstyleUI loads the file:

- A setting of the wrong type, such as text where a number belongs, goes back to its default.
- A number outside its range is kept as written. Nothing corrects it, so stay inside the ranges the reference lists.
- A panel field that is not allowed, such as a scale of 5 or an unknown anchor, is ignored, and the panel uses its default for that field.
- A key the reference does not list is ignored.

## 7. Commands, and checking the result

| Command | What it does |
| --- | --- |
| `/kstyle` | Opens the settings window. |
| `/kstyle panels` | Opens the Panels page: show or hide each panel. |
| `/kstyle layout` | Layout Mode: drag a panel to move it, and read its place. Arrow keys nudge one pixel, Shift with an arrow by the nudge distance; Ctrl+Z undoes, Ctrl+Y redoes; Escape leaves. |
| `/kstyle profile` | Lists the profiles. |
| `/kstyle profile use <name>` | Switches this character to a profile, creating it if needed. |
| `/kstyle profile new <name>`, `copy <name>`, `rename <name>`, `delete <name>`, `reset` | Creates, copies into the active profile, renames the active profile, deletes, or resets the active profile to the defaults. |
| `/kstyle setup` | Runs the first-run setup again. |

To check a change: start the game, open `/kstyle` and look at the changed rows, or `/kstyle layout` for a panel's place. The About page in `/kstyle` shows the installed version; this guide matches that version.
