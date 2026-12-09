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
| `account` | Choices for the whole account, such as saved named layouts and which profile each specialization uses. Leave it alone unless a reference row or section 5 names it. |
| `scaleCache` | The automatic interface sizes KstyleUI worked out for this version, kept so login need not work them out again. Leave it alone. |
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
| `width`, `height` | The panel's size, for a panel whose width and height can change (section 4). Other panels ignore them. The minimap keeps its shape: its height follows its width. |
| `scale` | 0.5 to 2, for a panel that can scale (section 4). |
| `shown` | One of the Shown rules below. |
| `alphaCombat`, `alphaIdle` | Opacity in and out of combat, 0 to 1. |
| `strata` | One of the strata below: which panels draw on top. |
| `attachTo` | Another panel's key to sit beside it, or `""` for the panel's own place. |
| `side` | Where it sits by the panel it is attached to: `above`, `below`, `left` or `right`, centred; or `aboveLeft`, `aboveRight`, `belowLeft`, `belowRight`, `leftTop`, `leftBottom`, `rightTop`, `rightBottom` to line up that edge. |
| `offset` | Gap from the attached panel in root units; negative overlaps. |
| `matchWidth`, `matchHeight` | `true` to take the attached panel's width or height, for a panel whose size can change. |
| `extraWidth`, `extraHeight` | Root units added to a matched width or height. |
| `link` | Optional fine placement: `{ point, target, x, y, width, height, snap }`. `point` and `target` are anchors that join a point of this panel to a point of the attached panel, and `x` and `y` offset it, from -8192 to 8192. `width` and `height` name a panel whose size to match while `matchWidth` or `matchHeight` is `true`. `snap` is `"none"` to never snap while dragging, `"all"` to always snap, or a panel key to snap to that panel only; leave it out to follow the Layout Mode snap setting. Any other field, or a value that is not allowed, such as an unknown anchor or a `width`, `height` or `snap` that names this panel itself, rejects the whole link; the panel's other saved fields still apply. |

A place is saved whole: once any of `anchor`, `x` and `y` differs from the default, all three are saved. Always write the three together.

Under the Medallions HUD style, the default, many panels keep their place under a second key, `medallions:<panel key>`, as section 4 lists. For those panels write the listed fields there, and the other fields under the plain key. If you saved a named layout and gave it to a specialization, its places replace the profile's while that specialization is active.

<!-- generated:shown -->
Shown rules: `"always"` Always, `"combat"` In combat only, `"noCombat"` Out of combat only, `"party"` In a party only, `"raid"` In a raid only, `"solo"` When solo only, `"noParty"` Not in a party, `"noRaid"` Not in a raid, `"noSolo"` In a group only, `"target"` With a target, `"combatTarget"` In combat or with a target, `"mounted"` When mounted only, `"noMounted"` Not while mounted, `"mouseover"` On mouseover, `"never"` Never.

Strata: `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High.

Anchors: `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right.
<!-- /generated:shown -->

## 4. Every panel key

These are the panels KstyleUI places when every module is on, at the default settings. The second table names the setup's other panels, which appear later, so you can write their places ahead of time. Other panels, such as a QoL window, the reminder or a second meter, are created when first shown and appear under `layouts` once moved. You can write a place for a panel in either table before or after it first appears.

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
| `qol.range` | Target distance | QoL | fixed | 0.5 to 2 | `anchor`, `x`, `y`, `scale` |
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

Panels the setup knows that the table above leaves out, because each appears only in some cases: most when a setting turns them on, such as action bar 3 or the second data bar; the micro menu and bag bar when they leave the data bar; the possess bar once KstyleUI finds the game's own; and a cooldown row while KstyleUI draws its own rows rather than restyling the game's Cooldown Manager. Each takes this key when it appears:

<!-- generated:gated -->
| Panel key | Panel | Module |
| --- | --- | --- |
| `actionbars.bar3` | Action bar 3 | ActionBars |
| `actionbars.bar6` | Action bar 6 | ActionBars |
| `actionbars.possess` | Possess | ActionBars |
| `auras.extraBuffs` | Extra buff row | Auras |
| `auras.extraDebuffs` | Extra debuff row | Auras |
| `consumables.bar` | Consumables bar | ActionBars |
| `cooldowns.bars` | Tracked buff bars | Cooldowns |
| `cooldowns.buffs` | Tracked buff icons | Cooldowns |
| `cooldowns.essential` | Essential cooldowns | Cooldowns |
| `cooldowns.utility` | Utility cooldowns | Cooldowns |
| `databars.bags` | Bag bar | DataBars |
| `databars.micro` | Micro menu | DataBars |
| `databars.strip2` | Second data bar | DataBars |
<!-- /generated:gated -->

The settings window (`Options.Window`), the first-run setup (`setup.window`) and a KstyleUI dialog (`Widgets.Dialog`) are panels too; they are placed the first time they open.

## 5. Every setting

`SETTINGS_REFERENCE.md` lists each setting with its section, key, type, default, allowed values, label and help, as the settings window shows them.

The reference has one section per part of a profile and one row per setting; read every section that names the part you change.

Write only keys the reference lists, a module switch from section 2, or a key from the table below, with a value of the listed type and inside the listed range or choices.

### Settings the reference does not list

These are real settings with no reference row: the settings window draws `Readability.preset`, and the setup writes `Layout.preset`. Both live in the same profile as the reference sections.

| Section | Key | Type | Default | What it does |
| --- | --- | --- | --- | --- |
| `Readability` | `preset` | text | `"Standard"` | `"Readable"` grows KstyleUI's shared text sizes and the party and raid rows; `"Standard"` keeps the usual sizes. Picking it in the settings window also sets each module's font sizes to match; writing this key alone does not. |
| `Layout` | `preset` | text | `"DPS"` | The arrangement the setup chose: `"DPS"`, `"Tank"`, `"Healer"` or `"Birg"`; the Light setup saves `"DPS"`. With `"Tank"` the threat meter's tank alarm treats you as the tank. Writing this key alone does not apply the arrangement's own settings, such as the threat meter or taller party rows; run `/kstyle setup` to change the arrangement. `"Birg"` written alone is worse: under Medallions the panels still at their default places move to Birg's, but none of Birg's own settings switch on (the thin-line unit frames, the crest standing alone, the hidden bars, the cooldown tray and the rest of its settings bundle), so its centre pieces overlap. Picking Birg in the setup, or Profiles > New profile from a preset, switches them on and also picks Medallions. |

The account-wide choices live at `KstyleUIDB.account.<key>`, not inside a profile, and apply to every character and profile.

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `gameFont` | boolean | `false` | Blizzard windows and quest text use your font; names in the world follow after relogging. |
| `gameTextScale` | number | `1` | 0.8 to 1.5, step 0.05: Blizzard's own text size; 1 is 100 percent. |
| `combatFont` | boolean | `false` | Damage and healing numbers in the world use your number font after relogging. |
| `nameFont` | boolean | `false` | Names over characters use your names font after relogging. |
| `combatTextScale` | number | `1` | 0.8 to 1.5, step 0.05: the game's combat text beside your character; 1 is 100 percent. |
| `optionsSearchPage` | boolean | `false` | Search the current page only. Off searches every settings page. |
| `optionsRailSections` | boolean | `true` | List the open page's sections in the rail. Off lists pages only. |
| `optionsSearchMemory` | boolean | `false` | List settings changed from search results first in later searches. |
| `optionsFold` | boolean | `false` | Double-click the window's header to fold it. |
| `optionsSearchJump` | boolean | `true` | Enter or click a search result to open its page at that setting. Off restores the previous search. |
| `optionsPreviewAll` | boolean | `true` | Show previews on the Elements, Profiles and Panels pages. |
| `motionOneStyle` | boolean | `true` | Show a page change at once. Off lets its rows rise in one after another. |
| `gameMenuOptions` | boolean | `false` | Add a KstyleUI settings button under the game menu. |
| `gameMenuLayout` | boolean | `false` | Add a Layout Mode button under the game menu. |
| `moverOptions` | boolean | `true` | Double-click a mover to open its settings. |
| `layoutGridLight` | boolean | `false` | Brighten grid lines near the pointer while dragging. |
| `layoutToolbarHover` | boolean | `false` | Rest the Layout Mode toolbar at 25 percent until pointed at. |
| `optionsFinePlacement` | boolean | `false` | Show anchor, offsets, strata, snap and attachment points for every element. |
| `optionsCpuMetric` | whole number `0` to `3` | absent | Which CPU readout the About page shows: `0` session average, `1` recent average, `2` encounter average, `3` last frame. Leave the key out for no readout. |
| `healthChecks` | boolean | `true` | Warn once after login when part of KstyleUI fails to load, and list each part's state on the About page. |

Every other key under `account` is data KstyleUI keeps for itself, such as the named layouts and per-specialization profile choices of section 3, remembered search picks, gold and bag records, the profile-import backup and `setupSeen`. Leave those alone.

## 6. Safe ways to change things, in order

1. The settings window (`/kstyle`) and Layout Mode (`/kstyle layout`). They check every value and can be undone.
2. `/kstyle`, then Profiles, then Share, then Import, with a profile string someone shared. Import shows what will change and makes a backup first.
3. The settings file, only with the game closed (section 1).

When KstyleUI loads the file:

- A setting of the wrong type, such as text where a number belongs, goes back to its default.
- A setting outside its range is kept as written; a control that reads it may clamp it or fall back to its default, so stay inside the ranges the reference lists.
- A panel size past the panel's own limits is clamped to them; a size that is not a positive number or is over 8192, a scale outside 0.5 to 2, or another panel field that is not allowed, is ignored and the panel uses its default for that field.
- A key no code reads is kept in the file and has no effect; an empty table is dropped the next time the file is saved. Every key the code reads is honoured, including the settings in section 5 that the reference does not list.

## 7. Commands, and checking the result

| Command | What it does |
| --- | --- |
| `/kstyle` | Opens the settings window. |
| `/kstyle panels` | Opens the Panels page: show or hide each panel. |
| `/kstyle layout` | Layout Mode: drag a panel to move it, and read its place. Arrow keys nudge one pixel, Shift with an arrow by the nudge distance; Ctrl+Z undoes, Ctrl+Y redoes; Escape cancels a drag or selection, and leaves when there is neither. |
| `/kstyle kb` | Hover a KstyleUI action button and press a key to bind it; `/kstyle keybind` and `/kb` do the same, or `/bb` when another addon owns `/kb`. It needs KstyleUI's action bars on with keyboard controls, and refuses in combat. |
| `/kstyle bind` | Hover a button and press a key to bind it, in Blizzard's Quick Keybind mode; if this client has none, it names where keybinds live. It refuses in combat. |
| `/kstyle profile` | Lists the profiles. |
| `/kstyle profile use <name>` | Switches this character to a profile, creating it if needed. |
| `/kstyle profile new <name>`, `copy <name>`, `rename <name>`, `delete <name>`, `reset` | Creates, copies into the active profile, renames the active profile, deletes, or resets the active profile to the defaults. |
| `/kstyle setup` | Runs the first-run setup again. |
| `/kstyle help` | Prints the command list. |

To check a change: start the game, open `/kstyle` and look at the changed rows, or `/kstyle layout` for a panel's place. The About page in `/kstyle` shows the installed version; this guide matches that version.
