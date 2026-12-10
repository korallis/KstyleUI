# KstyleUI settings reference

Generated from the code by `lua5.1 Tools/guide/player_guide.lua`; do not edit it by hand. Read `PLAYER_AGENT_GUIDE.md` first: it says where these keys are saved and how to change them safely.

Each section below is one part of a profile. A key with dots is a nested table: `player.fonts.health.size` is `player = { fonts = { health = { size = ... } } }`. Labels and help are the English text the settings window shows.

Values are written as Lua, so a font path's backslashes are doubled. A font or texture choice lists what KstyleUI ships; the settings window can list more from other addons.

## OptionControls

Saved as `KstyleUIDB.profiles[<profile>].OptionControls.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `numericInput` | toggle | `true` | `true` or `false` | Type slider values | Click a slider value to type a number. Off keeps the slider and its readout. |
| `changedSettings` | toggle | `true` | `true` or `false` | Changed settings and quick reset | Marks changed rows with a diamond and lets right-click reset them. Off keeps the usual rows. |

## ProfileTools

Saved as `KstyleUIDB.profiles[<profile>].ProfileTools.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `review` | toggle | `true` | `true` or `false` | Scoped sharing and import review | Choose what to share and review imports. Off shares and imports whole profiles directly. |
| `backups` | toggle | `true` | `true` or `false` | Recovery backups | Saves a restore point before setup, import or reset. Off keeps the previous direct changes. |
| `scaleWarning` | toggle | `true` | `true` or `false` | Warn about imported interface size | Adds a note to import review when the shared settings change your interface size. |
| `accountChoices` | toggle | `true` | `true` or `false` | Import account choices | Account imports bring their preferences, hotkeys and specialization choices. Off keeps yours. |

## ColorVision

Saved as `KstyleUIDB.profiles[<profile>].ColorVision.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `mode` | dropdown | `"game"` | `"game"` Follow the game, `"standard"` Standard, `"redGreen"` Red-green, `"blueYellow"` Blue-yellow | Colour vision | Changes alert colours; role and state shapes stay visible in every mode. |

## Appearance

Saved as `KstyleUIDB.profiles[<profile>].Appearance.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `accentSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent colour | Use your class colour, or a colour you pick, for lines, fills and glows. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The accent KstyleUI uses when the accent colour is set to custom. |
| `typeSet` | dropdown | `"Folio"` | `"Folio"` Folio: classic serif, `"Lumen"` Original: Cinzel and Alegreya Sans | Type set | Changes inherited fonts together; your chosen fonts stay unchanged. |
| `font` | dropdown | `""` | one of `""` Use type set, then choice list 1 (end of this file) | Font | Replaces the type set; Source Sans 3 stays on numbers unless set below. |
| `outline` | dropdown | `""` | `""` Current style, `"SHADOW"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Text outline | A thin or thick outline, or a soft shadow, around the text. |
| `fontScale` | slider | `1` | 0.8 to 1.3, step 0.05 | Text size | Makes KstyleUI's text larger or smaller without changing anything else. |
| `roleFontDisplay` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Display font | Large titles, such as window and page titles. |
| `roleFontHeading` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Heading font | Headings and marks such as the minimap's N. |
| `roleFontTitle` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Title font | Tooltip titles, such as an item's name. |
| `roleFontCaps` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Capitals font | Small capital labels and section titles. |
| `roleFontNames` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Names font | Names on plates, chat tabs and the minimap. |
| `roleFontUnit` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Unit name font | The large unit name on column unit frames. |
| `roleFontBody` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Body font | Most text: lists, chat, menus and quest lines. |
| `roleFontProse` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Prose font | Longer lines of text, such as the experience bar. |
| `roleFontCaption` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Caption font | Small descriptive text, such as macro names. |
| `roleFontNumber` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Number font | Counts, keybinds and values. |
| `roleFontTime` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Time font | Clocks and other times. |
| `roleFontTimer` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Timer font | Aura and cooldown timers. |
| `roleFontWorld` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | World text font | The game's numbers over targets, once Combat Text's KstyleUI font for world numbers is on. |
| `snapEdges` | toggle | `true` | `true` or `false` | Snap hard edges | Keep window borders and chat tab underlines on whole pixels. Off restores their original placement. |
| `uiScaleGame` | toggle | `false` | `true` or `false` | Follow the game's UI scale | Grow and shrink KstyleUI with the game's UI Scale, at the same size as the game's own windows. |
| `uiScaleAuto` | toggle | `true` | `true` or `false` | Interface size: Auto (pixel perfect) | Sizes KstyleUI for your screen so every edge lands on a whole pixel. |
| `uiScale` | slider | `0.8421` | 0.6 to 1.5, step 0.05 | Interface size | Resizes every KstyleUI element in whole-pixel steps. At large sizes some elements can overlap. |
| `textFloor` | toggle | `true` | `true` or `false` | Text follows interface size | Size small text with your interface. Off uses the original screen-height minimum. |
| `sectionHeadings` | toggle | `true` | `true` or `false` | Consistent section headings | Gold section caps and tabs, with smaller option help. Off restores the original headings. |
| `readableBars` | toggle | `true` | `true` or `false` | Readable text on bars | Clearer bar ink, outside skin captions and spaced casts. Off restores the original look. |
| `worldText` | toggle | `true` | `true` or `false` | Backing for text over the world | Stronger name shadows, thin unit and aura outlines, and soft backing for exposed text. |
| `softBacking` | toggle | `true` | `true` or `false` | Soft glow behind world text | A soft dark glow behind nameplate names and a drop shadow under outlined timers and counts. |
| `oneVoice` | toggle | `true` | `true` or `false` | One typeface voice | Medallions names, levels and cast names share the number face. Off restores the original faces. |
| `chatTabs` | toggle | `true` | `true` or `false` | Chat tabs always readable | Keep chat tabs visible, underline their names and leave room above the first message. |
| `barColors` | toggle | `true` | `true` or `false` | Bar colour refinements | Tint lost health from its bar and make mana a darker step below health. |
| `litBars` | toggle | `true` | `true` or `false` | Lit glass bars | Soft light, inner edge and depth on KstyleUI and skinned Blizzard bars. Off restores the old look. |
| `auraEndings` | toggle | `true` | `true` or `false` | Quiet aura endings | Round up aura timers and hide the finishing flash on aura swipes. Off restores the old endings. |
| `calmLists` | toggle | `true` | `true` or `false` | Calmer settings lists | Search appears at once and a page's rows settle quickly. Off restores the original list motion. |
| `motion` | dropdown | `"full"` | `"full"` Full, `"reduced"` Calm, `"off"` Off | Motion | Full animates; Calm keeps short fades and flashes without slides or loops; Off is still. |
| `classColors.WARRIOR` | color | `{ r = 0.78, g = 0.61, b = 0.43 }` | a colour { r, g, b }, each 0 to 1 | Warrior | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.PALADIN` | color | `{ r = 0.96, g = 0.55, b = 0.73 }` | a colour { r, g, b }, each 0 to 1 | Paladin | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.HUNTER` | color | `{ r = 0.67, g = 0.83, b = 0.45 }` | a colour { r, g, b }, each 0 to 1 | Hunter | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.ROGUE` | color | `{ r = 1, g = 0.96, b = 0.41 }` | a colour { r, g, b }, each 0 to 1 | Rogue | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.PRIEST` | color | `{ r = 1, g = 1, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Priest | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.SHAMAN` | color | `{ r = 0, g = 0.44, b = 0.87 }` | a colour { r, g, b }, each 0 to 1 | Shaman | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.MAGE` | color | `{ r = 0.25, g = 0.78, b = 0.92 }` | a colour { r, g, b }, each 0 to 1 | Mage | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.WARLOCK` | color | `{ r = 0.53, g = 0.53, b = 0.93 }` | a colour { r, g, b }, each 0 to 1 | Warlock | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `classColors.DRUID` | color | `{ r = 1, g = 0.49, b = 0.04 }` | a colour { r, g, b }, each 0 to 1 | Druid | Wherever KstyleUI shows this class colour; the accent keeps its own setting. |
| `powerColors.MANA` | color | `{ r = 0, g = 0, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Mana | Unit and group frame bars that show this power use this colour. |
| `powerColors.RAGE` | color | `{ r = 1, g = 0, b = 0 }` | a colour { r, g, b }, each 0 to 1 | Rage | Unit and group frame bars that show this power use this colour. |
| `powerColors.ENERGY` | color | `{ r = 1, g = 1, b = 0 }` | a colour { r, g, b }, each 0 to 1 | Energy | Unit and group frame bars that show this power use this colour. |
| `powerColors.FOCUS` | color | `{ r = 1, g = 0.5, b = 0.25 }` | a colour { r, g, b }, each 0 to 1 | Focus | Unit and group frame bars that show this power use this colour. |
| `paletteDarken` | slider | `0` | 0 to 0.6, step 0.05 | Darken class and power colours | Darkens class and power colours by this share; zero keeps them as they are. |

## HudStyle

Saved as `KstyleUIDB.profiles[<profile>].HudStyle.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `style` | pictures | `"medallions"` | `"medallions"` Medallions, `"frames"` Frames | HUD style | Medallions adds round portraits. Played on Frames before? Pick it here. Changes out of combat. |

## Medallions

Saved as `KstyleUIDB.profiles[<profile>].Medallions.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `motion` | dropdown | `"full"` | `"full"` Full, `"calm"` Calm, `"off"` Off | Medallions motion | Full adds the game's 3D effects; Calm keeps short fades and flashes; Off is still. |
| `vignette` | toggle | `true` | `true` or `false` | Low-health vignette | A red screen edge at low health. Off hides it; your own danger ring stays. |
| `ambient` | toggle | `true` | `true` or `false` | Ambient hub effects | The hub's turning runes, breathing glow and sparks. Off stills them; flashes stay. |
| `restingCrest` | toggle | `true` | `true` or `false` | Calm crest at rest | Out of combat with no target or proc, the crest's centre breathes slowly; the rail keeps moving. |

## Widgets

Saved as `KstyleUIDB.profiles[<profile>].Widgets.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `general.brandedWelcome` | toggle | `true` | `true` or `false` | Branded welcome page | Logo, HUD previews and highlights in setup. Turn off for the original welcome page. |
| `ornaments` | segmented | `"Full"` | `"Off"` Off, `"Subtle"` Subtle, `"Full"` Full | Ornaments | Adds forged trim without changing the HUD layout or its colours. |
| `cardMaterial` | dropdown | `"ForgedBrackets"` | `"Glass"` Glass, `"Flat"` Flat, `"Slate"` Slate, `"ForgedTicks"` Forged iron, gilt ticks, `"ForgedBrackets"` Forged iron, brackets | Material | Choose the surface of KstyleUI's cards and windows. Glass keeps the original smoked glass. |
| `panelOpacity` | slider | `0.75` | 0.5 to 1, step 0.01 | Panel opacity | How solid the selected material looks. Glass keeps the original smoked-glass opacity. |
| `shadows` | toggle | `false` | `true` or `false` | Panel shadows | Draws a soft shadow around KstyleUI's panels, windows and tooltips. |
| `sounds` | toggle | `true` | `true` or `false` | Interface sounds | Plays a soft click when you press KstyleUI's buttons, tabs and switches. |
| `tooltipScale` | slider | `1` | 0.75 to 1.5, step 0.05 | Tooltip size | Makes the tooltips on KstyleUI's own controls larger or smaller. |
| `resizeDebounce` | toggle | `true` | `true` or `false` | Wait for window resizing to stop | Keeps the HUD at its previous size until 120 ms after the last window resize. |

## Layout

Saved as `KstyleUIDB.profiles[<profile>].Layout.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `grid` | toggle | `false` | `true` or `false` | Show the grid | Draws a grid in Layout Mode, and elements snap to its lines. |
| `gridSize` | slider | `16` | 4 to 64, step 4 | Grid spacing | The distance between grid lines, in interface units. |
| `snap` | toggle | `true` | `true` or `false` | Snap while dragging | Snaps to other elements, the screen edges and the centre as you drag. |
| `gridAlpha` | slider | `0.07` | 0 to 0.5, step 0.01 | Grid brightness | Dims or brightens grid lines; zero hides them. The centre guides stay visible. |
| `nudgeStep` | slider | `10` | 1 to 100, step 1 | Shift nudge distance | Physical pixels moved by Shift and an arrow key; plain arrows still move one pixel. |
| `overlap` | dropdown | `"alt"` | `"off"` Off, `"scroll"` Scroll, `"shift"` Shift + scroll, `"ctrl"` Ctrl + scroll, `"alt"` Alt + scroll | Overlap cycling | Choose how scrolling selects stacked movers; other scrolling scales the element. |
| `snapDistance` | slider | `8` | 2 to 24, step 1 | Snap distance | How close an edge comes, in interface units, before it snaps. |
| `showCoordinates` | toggle | `false` | `true` or `false` | Show coordinates on every plate | Keeps position and size details visible on every Layout Mode plate. |
| `canvas` | dropdown | `"21:9"` | `"21:9"` 21:9 (default), `"16:9"` 16:9, `"full"` Full width | HUD width | On wider screens the HUD stays in a centred band this wide; the world still fills the screen. |
| `arrangement` | dropdown | `"centred"` | `"centred"` Centred (default), `"spread"` Spread | Ultrawide arrangement | Wider screens: Centred keeps all in the HUD width; Spread moves the side columns to the edges. |
| `calm` | toggle | `true` | `true` or `false` | Calm the rails in combat | In combat, chat, the map, the menus and the XP line fade until you point at them. |

## LayoutControls

Saved as `KstyleUIDB.profiles[<profile>].LayoutControls.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `clearMovers` | toggle | `true` | `true` or `false` | See-through movers | Uses 35 percent opacity and label tags on movers. Off restores the old solid plates. |
| `search` | toggle | `true` | `true` or `false` | Find Layout Mode elements | Adds a searchable element list to the toolbar. Off keeps the previous drag-only toolbar. |
| `guides` | toggle | `true` | `true` or `false` | Clear snap guides | Thicker snap lines that fade in as an element snaps. Off restores the thin lines. |

## Rest

Saved as `KstyleUIDB.profiles[<profile>].Rest.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `enabled` | toggle | `true` | `true` or `false` | Fade panels at rest | Out of combat with no target, panels fade; hover, a target, a cast or combat brings them back. |
| `alpha` | slider | `0.35` | 0.1 to 0.9, step 0.05 | Rest opacity | How much of a resting panel still shows. |
| `panels.actionBars` | toggle | `true` | `true` or `false` | Action bars | Every action bar, with the Medallions slab and hub. |
| `panels.player` | toggle | `true` | `true` or `false` | Player frame | Your own unit frame and class resource. |
| `panels.pet` | toggle | `false` | `true` or `false` | Pet frame | Your pet's unit frame, resting with the player frame. Off, it keeps only the dim after combat. |
| `panels.strip` | toggle | `true` | `true` or `false` | Data strip | The readout strip, its menus and the experience line. |
| `panels.cooldowns` | toggle | `true` | `true` or `false` | Cooldowns | KstyleUI's own cooldown rows; rows the game draws itself stay as they are. |

## OptionsPresentation

Saved as `KstyleUIDB.profiles[<profile>].OptionsPresentation.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `tasks` | toggle | `true` | `true` or `false` | Start with tasks | Open settings on six common tasks. Off opens the last module page, as before. |
| `synonyms` | toggle | `true` | `true` or `false` | Search in player words | Find settings with words like kicks, bigger text and healing clicks. Off matches labels and help. |
| `readableText` | toggle | `true` | `true` or `false` | Keep settings text readable | Keep text above the reading floor when shrinking this window. Off keeps the previous scaling. |
| `preview` | toggle | `true` | `true` or `false` | Larger top-aligned previews | Grow small previews up to 160% and place them at the top. Off keeps centred previews at 125%. |
| `switches` | toggle | `true` | `true` or `false` | Slim bright switches | Use slimmer switches with a clearer On colour. Off restores the taller, dimmer switches. |
| `columns` | toggle | `true` | `true` or `false` | Aligned settings headings | Line up the category, page and preview headings. Off restores the previous column layout. |
| `samples` | toggle | `true` | `true` or `false` | Show ornament samples | Compare Off, Subtle and Full before choosing. Off keeps the text-only ornament picker. |

## Setup

Saved as `KstyleUIDB.profiles[<profile>].Setup.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `layoutPictures` | toggle | `true` | `true` or `false` | Layout pictures in setup | Show DPS, Tank, Healer and Birg pictures for your chosen HUD. Off restores the footprint diagram. |
| `bigPictures` | toggle | `true` | `true` or `false` | Big pictures in setup | One large picture of the layout you point at; arrangements on wide screens. Off: small pictures. |
| `looks` | toggle | `true` | `true` or `false` | One-click Looks | Forged, Clean and Readable looks in setup and on this page. Off hides them; your settings stay. |
| `controls` | toggle | `true` | `true` or `false` | Keyboard or gamepad bars | The Keyboard and Gamepad bar choice in setup and on this page. Off hides it; your settings stay. |
| `readableNotes` | toggle | `true` | `true` or `false` | Readable setup notes | Use wrapping 11-unit notes in setup. Off restores the smaller, single-line module notes. |
| `closeBehaviour` | dropdown | `"apply"` | `"apply"` Apply the default setup, `"later"` Do nothing, ask again later | Closing the setup window | Choose whether first-run Close or Escape leaves your UI alone or applies the setup. |
| `replaceLayout` | toggle | `true` | `true` or `false` | Choose an Edit Mode replacement | When all layouts are full, choose one to replace. Off keeps the previous full-list message. |

## Integrations

Saved as `KstyleUIDB.profiles[<profile>].Integrations.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `notices` | toggle | `true` | `true` or `false` | Other-addon notices | Names overlapping addons in setup and explains boss-addon support. Off hides these notices. |
| `questTracker` | dropdown | `""` | `""` Automatic, `"kstyleui"` Use KstyleUI's quest card, `"questie"` Use Questie's quest tracker, `"both"` Show both quest trackers | Quest tracker | KstyleUI's card is recommended; keep Questie's map pins with either tracker, or show both. |
| `timerLane` | toggle | `true` | `true` or `false` | Boss timer lane | Reserve a movable 360 by 120 lane for your boss addon's timers. |
| `announcementLane` | toggle | `true` | `true` or `false` | Announcement lane | Reserve a movable 520 by 48 lane for boss announcements. |
| `weakAuras` | toggle | `true` | `true` or `false` | WeakAuras anchors | Two movable anchors; attach your own auras to KstyleUI_WeakAuras1 and KstyleUI_WeakAuras2. |

## Crest

Saved as `KstyleUIDB.profiles[<profile>].Crest.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `look` | dropdown | `"full"` | `"full"` Full, `"light"` Light, `"minimal"` Minimal, `"off"` Off | Show the crest | Light is small and flat, with no glow. Minimal is smaller. Off builds none and closes the gap. |
| `face` | dropdown | `"you"` | `"you"` You, `"target"` Your target | Crest shows | Your target shows the crest, class colour and level of a player you target. Any other time, yours. |
| `placement` | dropdown | `"slab"` | `"slab"` In the slab, `"free"` Free to move | Where the crest sits | In the slab sits it between bars 1 and 2. Free to move closes the gap and lets you move it. |
| `centrepiece` | slider | `1` | 0.6 to 1.3, step 0.05 | Centrepiece size | Grows or shrinks the orb inside the crest's opening. |
| `rail` | dropdown | `"crest"` | `"crest"` On the crest, `"free"` Free to move | Where the rail sits | On the crest keeps it over the crest. Free to move lets you move it in Layout Mode. |
| `show.crestJewels` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Crest resource jewels | Lights combo points, holy power or soul shards as jewels on the Medallions crest ring. |
| `show.crestHawks` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Hawk perches | Shows each Summon Hawk hawk and its time left as a perch on the Medallions crest ring. |
| `show.crestStorm` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Lightning Shield on the crest | Shows each Lightning Shield charge as a storm orb circling the Medallions crest. |
| `show.crestShout` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Battle Shout on the crest | Shows Battle Shout and its time left as a medal on the crest's left shoulder. |
| `show.crestOpening` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Openings on the crest | Lights the crest's right shoulder while Execute, Overpower, Revenge or Victory Rush is usable. |
| `show.crestEnrage` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Enrage on the crest | Burns the crest's inner rim while Enrage, Bloodrage or Berserker Rage is up. |
| `show.crestSeal` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Seal on the crest | Shows your Seal and its time left in a medal above the crest. |
| `show.crestJudgement` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Judgement on the crest | Shows Judgement's cooldown as a medal on the crest's left shoulder. |
| `show.crestJudged` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Judged target on the crest | Shows your Judgement on the target and its time left on the crest's right shoulder. |
| `show.crestSlice` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Slice and Dice on the crest | Shows Slice and Dice and its time left as a medal on the crest's left shoulder. |
| `show.crestRupture` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Rupture on the crest | Shows your Rupture or Garrote on the target and its time left on the crest's right shoulder. |
| `show.crestPoisons` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Poison vials | Shows a vial per weapon on the crest's lower ring that drains with its poison. |
| `show.crestCooldowns` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Cooldowns on the crest | Burns your newest major cooldown round the crest's rim and shows each one running as an icon. |
| `show.crestTrinkets` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Trinkets on the crest | Shows each equipped trinket with a use effect beside the crest's cooldowns, its cooldown draining. |
| `show.crestUnleashed` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Unleashed | Sets the crest ablaze while a major cooldown burns: fire round the ring and blazing runes. |
| `show.crestPopoffs` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Signature pop-offs | Raises your signature moments, such as Power Infusion or Stealth, off the crest while they last. |
| `show.crestHeat` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Rising heat | Warms a halo on the crest, or the glow under your pips, a step with each point or stack. |
| `show.crestThreat` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Threat on the crest | Lights a gem on the crest's top band while you hold the target's threat; its fill is your threat. |
| `show.crestHipLeft` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Crest left hip | Your main strike's cooldown, or anyone's Thunder Clap in Defensive Stance, on the crest's left. |
| `show.crestHipRight` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Crest right hip | Your stance's or spec's key buff or strike, such as Flurry or Shield Block, on the crest's right. |
| `show.crestFootLeft` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Crest left foot | Shows your interrupt's cooldown beside the crest's level badge, on the left. |
| `show.crestFootRight` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Crest right foot | Shows your charge, taunt, threat or spec piece beside the crest's level badge, on the right. |
| `show.crestFiveSecond` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Five-second rule on the crest | After a mana spell, a ring round the crest's level badge counts down the five seconds. |
| `show.crestTankGlow` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Tank glow on the crest | Lights the crest in gold while you hold the target's threat as a tank. |
| `show.crestRing` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Crest inner ring | Shows your spec's timer round the crest's inner rim, such as Holy Shield, Vengeance or Venom. |
| `show.crestFire` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Empowered strike fire | Burns the crest's inner rim while Remorseless, Ghostly Strike's opener or Poised is up. |
| `show.crestAspect` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Aspect sigil | Shows your Aspect, grey steel when none is up; Raptor Strike's cooldown before you learn one. |
| `show.crestPet` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Pet light | Your pet's health and focus; a haunch asks for food, a hound to be called. Arcane Shot first. |
| `show.crestTrueshot` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Trueshot Aura sigil | Shows Trueshot Aura on the crest's upper left, gold while it is up and grey steel when it is not. |
| `show.crestTracking` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Tracking compass | With Improved Tracking, lights a compass gold when your tracking matches a hostile target's type. |
| `show.crestRange` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Range ring | Rings the crest's emblem gilt when only melee reaches the target, red when nothing does. |
| `show.crestPetAbility` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Pet ability perch | Your pet's family ability cooling down, ringed while its debuff or Furious Howl runs. |
| `show.crestOrders` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Pet orders | Lights Growl red when its autocast is wrong for solo or group, or the pet hits another target. |
| `show.crestPotion` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Potion pendant | Hangs your best healing or mana potion on the crest, dim while potions cool down. |
| `show.crestTranq` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Tranquilizing Shot | Sits Tranquilizing Shot at the crest's lower left, lit gold when ready and dim while it cools. |
| `show.crestMark` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Hunter's Mark reticle | Closes a red reticle on the crest's left band while your target carries Hunter's Mark. |
| `show.crestSting` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Sting fuse | Burns your Sting's own mark down over its time while your target carries it. |
| `show.crestGust` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Quick Shots gust | Sends a gust round the crest while Quick Shots lasts, or Rapid Fire when the rail does not seat it. |
| `show.crestRail` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Cooldown rail | Your tree's major abilities and trinket over the crest, others beside; a buff rises to the crown. |
| `show.crestOrb` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Power orb | Fills a poison vial as your tree's great cooldown returns, and lights your procs inside it. |
| `show.crestArmor` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Armor mist | Shows your Frost, Ice or Mage Armor and its time left on the crest, grey steel when none is up. |
| `show.crestManaGem` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Hanging mana gem | Shows your mana gem lit, cooling or gone; Arcane Intellect and its time before you conjure one. |
| `show.crestShot` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Ready shots | Lights Counterattack or Mongoose Bite when usable, else Aimed Shot or Multi-Shot when ready. |
| `show.crestAutoShot` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Auto Shot ring | Drains a ring round the crest over each Auto Shot or swing, amber on low ammo, red when out. |
| `show.crestCounterspell` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Counterspell blade | Charges Counterspell's blade and flares it when ready; Fire Blast's orb before you learn it. |
| `show.crestSchool` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | School light | Times Fire Vulnerability or Winter's Chill as your talents use, else Arcane Wrath's cooldown. |
| `show.crestFrozen` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Frost on the ring | Times your Frost Nova or Frostbite on the target; your Frostbolt's chill before Frost Nova. |
| `show.crestYourSpell` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Spell fuse | Times your fire damage, your chill or your Polymorph on the target, as your talents use. |
| `show.crestCurse` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Curse fuse | Burns your Curse's own mark down over its time on the target. |
| `show.crestConflagrate` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Conflagrate jewel | Refills a jewel over Conflagrate's cooldown and flares when it is ready. |
| `show.crestStone` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Weapon stone jewel | Drains a jewel with the Spellstone or Firestone on your weapon; dark when it is missing. |
| `show.crestSpellLock` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Spell Lock blade | Lights your Felhunter's Spell Lock when ready; Death Coil's cooldown without one. |
| `show.crestWard` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Ward ring | Drains a frost ring round the crest over Ice Barrier, Mana Shield or a ward. |
| `show.crestClearcasting` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Clearcasting blaze | Blazes the crest's bezel until your free spell is cast. |
| `show.crestTorments` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Torment spires | Burns a spire down over each of your Corruption, Bane, Immolate and Siphon Life on the target. |
| `show.crestWisps` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Soul wisps | Circles one wisp round the crest emblem for each Soul Shard in your bags, up to five. |
| `show.crestDemon` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Demon light | Lights your demon's health and sigil or your Demonic Sacrifice; with no demon, your armor. |
| `show.crestHealthstone` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Hanging Healthstone | Shows your Healthstone lit, cooling or gone; Demon Skin and its time before you make one. |
| `show.crestTrance` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Shadow Trance blaze | Burns the crest's ring violet until your instant Shadow Bolt is cast. |
| `show.crestImbues` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Weapon imbues on the crest | Shows each weapon's imbue as a rune stone in the crest ring, lit in its element's colour. |
| `show.crestShock` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Shock cooldown on the crest | Dims the crest emblem under a sweep while your shocks cool down, then sparks. |
| `show.crestAnkh` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Reincarnation on the crest | Shows Reincarnation cooling down and ready on the crest's right foot, greyed without an Ankh. |
| `show.crestInnerFire` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Inner Fire on the crest | Shows Inner Fire's charges as four flames and a halo inside the crest ring. |
| `show.crestPenance` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Penance on the crest | Shows Penance, or Mind Blast, charging and ready as a figure on the crest's left shoulder. |
| `show.crestShadowfiend` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Shadowfiend and Shadowform on the crest | Shows Shadowfiend's cooldown, Shadowform until you wear it, then your Vampiric Embrace. |
| `show.crestPain` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Shadow Word: Pain gem on the crest | Shows your Shadow Word: Pain on your target, or a healer's Prayer of Mending ready, as a top gem. |
| `show.crestSeeds` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Your effects on the crest | Shows your damage and healing over time on your target as figures on and over the crest. |
| `show.crestLeaves` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Clearcasting on the crest | Blooms leaves round the inside of the crest ring while Clearcasting is up. |
| `show.crestSwiftmend` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Swiftmend and Maul on the crest | Shows Swiftmend, Nature's Swiftness or Innervate ready, or Maul queued in Bear Form, as a gem. |
| `show.crestMend` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Your heals on the crest | Shows your shield as a dome over the crest, and Renew and Prayer of Mending at its feet. |
| `show.crestPlague` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Devouring Plague on the crest | Shows your Devouring Plague on your target on the crest's left foot. |
| `show.crestDeath` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Shadow Word: Death on the crest | Shows Shadow Word: Death cooling down and ready on the crest's right foot. |
| `show.crestSilence` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Silence on the crest | Shows Silence cooling down and ready in a socket on the crest ring. |
| `show.crestOil` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Weapon oil on the crest | Shows your main-hand oil in a socket on the crest ring while you carry or use one. |
| `show.crestThird` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Faerie Fire and Wild Growth on the crest | Shows your Faerie Fire or Wild Growth above the crest, Faerie Fire in a Cat Form socket. |
| `show.crestGrowl` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Growl on the crest | Shows Growl cooling down and ready on the crest's left foot in Bear Form. |
| `show.crestCharge` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Feral Charge on the crest | Shows Feral Charge cooling down and ready on the crest's right foot in Bear Form. |
| `show.crestBite` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Primal Bite on the crest | Shows Primal Bite cooling down and ready in a socket on the crest ring in Bear Form. |
| `show.crestBash` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Bash on the crest | Shows Bash cooling down and ready in a socket on the crest ring in Bear Form. |
| `show.crestFlameShock` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Flame Shock and Riptide on the crest | Shows your Flame Shock or Stormstrike on an enemy, or Riptide on a friend, on the crest's foot. |
| `show.crestKill` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Kill window | Burns the foot of the crest's inner rim red while your target is in your execute range. |
| `show.crestTide` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Glyph tide | Lights the bezel's ticks from the foot upward as your rage, energy, focus or mana fills. |
| `show.crestMantle` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Stance mantle | Tints the crest's runes and halo by stance or form; under Frames, the active stance button's rim. |
| `show.crestPower` | dropdown | `"never"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Power readout on the crest | Your mana, rage or energy as a number in the crest and a thin line round it. |
| `powerShows` | dropdown | `"both"` | `"both"` Number and line, `"number"` Number, `"line"` Line | Power readout shows | Shows the number in the crest's middle, the line round its bezel, or both. |
| `powerNumber` | dropdown | `"auto"` | `"auto"` Automatic, `"value"` Value, `"percent"` Percentage | Power number | Automatic shows mana as a percentage and rage, energy or focus as a value. |
| `show.crestEnergy` | dropdown | `"never"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Class energy round the crest | Light in your tree's colour round the crest: quiet at rest, lively in combat, flaring on procs. |
| `show.hubBadge` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Level badge | Shows your level on the badge at the foot of the crest. |
| `show.hubNumber` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Clear hub level | Use the number face on a larger Medallions level badge. Off restores the original badge. |
| `show.crestLock` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Target lock | Closes gilt claws round the crest on a new enemy target and lights the top gem in its rank. |
| `show.crestCast` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Cast ring | Draws your cast round the crest's edge; it flashes when the cast lands and shakes red when stopped. |
| `show.crestSwing` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Swing ring | Drains a steel ring inside the crest over each main-hand swing, with a white tick at the hit. |
| `show.crestGcdSpark` | dropdown | `"never"` | `"always"` Always, `"combat"` In combat, `"need"` When it needs you, `"never"` Never | Global cooldown spark | Runs a small spark once round the crest's edge for each global cooldown. |

## ActionBars

Saved as `KstyleUIDB.profiles[<profile>].ActionBars.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `editBar` | segmented | `"bar1"` | `"bar1"` Bar 1, `"bar2"` Bar 2, `"bar3"` Bar 3, `"bar4"` Bar 4, `"bar5"` Bar 5, `"bar6"` Bar 6, `"pet"` Pet bar, `"stance"` Stance bar, `"consumables"` Consumables bar | Bar to edit | Choose the bar the settings below change. |
| `slab` | toggle | `true` | `true` or `false` | Join bars 1 and 2 in the slab | Off gives each bar its own panel and every arrangement option; the crest stays. |
| `crest` | toggle | `true` | `true` or `false` | Show the crest | Shows the crest between bars 1 and 2. Off builds none; once shown, a reload frees it. |
| `bar1.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `bar1.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `bar1.perRow` | slider | `12` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `bar1.rows` | slider | `1` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `bar1.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `bar1.growth` | dropdown | `"RIGHTDOWN"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `bar1.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `bar1.size` | slider | `45.125` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `bar1.spacing` | slider | `3.5625` | 0 to 16, step 0.1 | Spacing | The gap between buttons. |
| `bar1.split` | dropdown | `"off"` | `"on"` Always, `"off"` Never | Split in two | Parts each row into two halves with a gap between them. |
| `bar1.showEmpty` | toggle | `true` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `bar1.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `bar1.panel` | dropdown | `""` | `""` Fits the buttons, `"free"` Free size, `"none"` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `bar1.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `bar1.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `bar1.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `bar1.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `bar1.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `bar1.macro` | toggle | `false` | `true` or `false` | Macro names | Shows the name of each macro. |
| `bar1.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `bar1.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `bar1.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `bar1.rarityBorder` | toggle | `true` | `true` or `false` | Item quality borders | Colours the border of buttons holding an uncommon or better item. |
| `bar1.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `bar1.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar1.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar1.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar1.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar1.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar1.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar1.placement.macro.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar1.placement.macro.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar1.placement.macro.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar1.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar1.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar1.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar1.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `bar1.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `bar1.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `bar1.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `bar1.pageForms` | toggle | `true` | `true` or `false` | Stances and forms | Swaps the bar when you change stance or form. |
| `bar1.pageStealth` | toggle | `true` | `true` or `false` | Stealth | Swaps the bar while you are stealthed or prowling. |
| `bar1.pagePossess` | toggle | `true` | `true` or `false` | Possess and vehicles | Shows possess, vehicle and override actions on this bar. |
| `bar1.pageKeys` | toggle | `true` | `true` or `false` | Page keys | Follows the keys that change the action page. |
| `bar1.paging` | text | `""` | text, up to 255 letters | Custom paging | Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above. |
| `bar2.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `bar2.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `bar2.perRow` | slider | `12` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `bar2.rows` | slider | `1` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `bar2.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `bar2.growth` | dropdown | `"RIGHTDOWN"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `bar2.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `bar2.size` | slider | `45.125` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `bar2.spacing` | slider | `3.5625` | 0 to 16, step 0.1 | Spacing | The gap between buttons. |
| `bar2.split` | dropdown | `"off"` | `"on"` Always, `"off"` Never | Split in two | Parts each row into two halves with a gap between them. |
| `bar2.showEmpty` | toggle | `true` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `bar2.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `bar2.panel` | dropdown | `""` | `""` Fits the buttons, `"free"` Free size, `"none"` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `bar2.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `bar2.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `bar2.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `bar2.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `bar2.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `bar2.macro` | toggle | `false` | `true` or `false` | Macro names | Shows the name of each macro. |
| `bar2.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `bar2.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `bar2.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `bar2.rarityBorder` | toggle | `true` | `true` or `false` | Item quality borders | Colours the border of buttons holding an uncommon or better item. |
| `bar2.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `bar2.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar2.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar2.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar2.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar2.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar2.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar2.placement.macro.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar2.placement.macro.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar2.placement.macro.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar2.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar2.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar2.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar2.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `bar2.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `bar2.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `bar2.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `bar2.paging` | text | `""` | text, up to 255 letters | Custom paging | Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above. |
| `bar3.enabled` | toggle | `false` | `true` or `false` | Show this bar | Turns this bar on or off. Beside the party frames it lowers the largest HUD size. |
| `bar3.finished` | toggle | `true` | `true` or `false` | Finished third bar | Seats bar 3 clear of the HUD, with a Medallions slab. Off restores its old place and finish. |
| `bar3.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `bar3.perRow` | slider | `12` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `bar3.rows` | slider | `1` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `bar3.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `bar3.growth` | dropdown | `"RIGHTDOWN"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `bar3.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `bar3.size` | slider | `38` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `bar3.spacing` | slider | `3` | 0 to 16, step 0.1 | Spacing | The gap between buttons. |
| `bar3.split` | dropdown | `"off"` | `"on"` Always, `"off"` Never | Split in two | Parts each row into two halves with a gap between them. |
| `bar3.showEmpty` | toggle | `true` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `bar3.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `bar3.panel` | dropdown | `""` | `""` Fits the buttons, `"free"` Free size, `"none"` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `bar3.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `bar3.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `bar3.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `bar3.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `bar3.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `bar3.macro` | toggle | `false` | `true` or `false` | Macro names | Shows the name of each macro. |
| `bar3.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `bar3.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `bar3.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `bar3.rarityBorder` | toggle | `true` | `true` or `false` | Item quality borders | Colours the border of buttons holding an uncommon or better item. |
| `bar3.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `bar3.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar3.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar3.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar3.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar3.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar3.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar3.placement.macro.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar3.placement.macro.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar3.placement.macro.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar3.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar3.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar3.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar3.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `bar3.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `bar3.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `bar3.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `bar3.paging` | text | `""` | text, up to 255 letters | Custom paging | Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above. |
| `bar4.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `bar4.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `bar4.perRow` | slider | `1` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `bar4.rows` | slider | `12` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `bar4.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `bar4.growth` | dropdown | `"RIGHTUP"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `bar4.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `bar4.size` | slider | `36.7` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `bar4.spacing` | slider | `4.6` | 0 to 16, step 0.1 | Spacing | The gap between buttons. |
| `bar4.split` | dropdown | `"off"` | `"on"` Always, `"off"` Never | Split in two | Parts each row into two halves with a gap between them. |
| `bar4.showEmpty` | toggle | `false` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `bar4.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `bar4.panel` | dropdown | `""` | `"fit"` Fits the buttons, `"free"` Free size, `""` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `bar4.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `bar4.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `bar4.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `bar4.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `bar4.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `bar4.macro` | toggle | `false` | `true` or `false` | Macro names | Shows the name of each macro. |
| `bar4.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `bar4.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `bar4.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `bar4.rarityBorder` | toggle | `true` | `true` or `false` | Item quality borders | Colours the border of buttons holding an uncommon or better item. |
| `bar4.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `bar4.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar4.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar4.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar4.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar4.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar4.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar4.placement.macro.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar4.placement.macro.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar4.placement.macro.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar4.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar4.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar4.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar4.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `bar4.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `bar4.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `bar4.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `bar4.paging` | text | `""` | text, up to 255 letters | Custom paging | Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above. |
| `bar5.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `bar5.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `bar5.perRow` | slider | `1` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `bar5.rows` | slider | `12` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `bar5.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `bar5.growth` | dropdown | `"RIGHTUP"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `bar5.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `bar5.size` | slider | `36.7` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `bar5.spacing` | slider | `4.6` | 0 to 16, step 0.1 | Spacing | The gap between buttons. |
| `bar5.split` | dropdown | `"off"` | `"on"` Always, `"off"` Never | Split in two | Parts each row into two halves with a gap between them. |
| `bar5.showEmpty` | toggle | `false` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `bar5.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `bar5.panel` | dropdown | `""` | `"fit"` Fits the buttons, `"free"` Free size, `""` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `bar5.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `bar5.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `bar5.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `bar5.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `bar5.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `bar5.macro` | toggle | `false` | `true` or `false` | Macro names | Shows the name of each macro. |
| `bar5.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `bar5.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `bar5.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `bar5.rarityBorder` | toggle | `true` | `true` or `false` | Item quality borders | Colours the border of buttons holding an uncommon or better item. |
| `bar5.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `bar5.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar5.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar5.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar5.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar5.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar5.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar5.placement.macro.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar5.placement.macro.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar5.placement.macro.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar5.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar5.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar5.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar5.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `bar5.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `bar5.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `bar5.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `bar5.paging` | text | `""` | text, up to 255 letters | Custom paging | Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above. |
| `bar6.enabled` | toggle | `false` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `bar6.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `bar6.perRow` | slider | `1` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `bar6.rows` | slider | `12` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `bar6.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `bar6.growth` | dropdown | `"RIGHTUP"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `bar6.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `bar6.size` | slider | `36.7` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `bar6.spacing` | slider | `4.6` | 0 to 16, step 0.1 | Spacing | The gap between buttons. |
| `bar6.split` | dropdown | `"off"` | `"on"` Always, `"off"` Never | Split in two | Parts each row into two halves with a gap between them. |
| `bar6.showEmpty` | toggle | `true` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `bar6.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `bar6.panel` | dropdown | `""` | `"fit"` Fits the buttons, `"free"` Free size, `""` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `bar6.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `bar6.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `bar6.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `bar6.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `bar6.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `bar6.macro` | toggle | `false` | `true` or `false` | Macro names | Shows the name of each macro. |
| `bar6.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `bar6.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `bar6.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `bar6.rarityBorder` | toggle | `true` | `true` or `false` | Item quality borders | Colours the border of buttons holding an uncommon or better item. |
| `bar6.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `bar6.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar6.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar6.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar6.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar6.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar6.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar6.placement.macro.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar6.placement.macro.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar6.placement.macro.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar6.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `bar6.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `bar6.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `bar6.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `bar6.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `bar6.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `bar6.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `bar6.paging` | text | `""` | text, up to 255 letters | Custom paging | Macro conditions such as [mod:alt] 2; 1. Empty uses the rules above. |
| `pet.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `pet.buttons` | slider | `10` | 1 to 10, step 1 | Buttons | How many buttons the bar shows. |
| `pet.perRow` | slider | `0` | 0 to 10, step 1 | Buttons per row | How many buttons each row holds. 0 keeps the HUD style's default. |
| `pet.rows` | slider | `0` | 0 to 10, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. 0 keeps the HUD style's default. |
| `pet.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `pet.growth` | dropdown | `"RIGHTDOWN"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `pet.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `pet.size` | slider | `30` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `pet.spacing` | slider | `-1` | -1 to 16, step 0.1 | Spacing | The gap between buttons. -1 keeps the HUD style's default spacing. |
| `pet.showEmpty` | toggle | `true` | `true` or `false` | Show empty buttons | Shows slots with no action as empty tiles. |
| `pet.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `pet.panel` | dropdown | `""` | `""` Fits the buttons, `"free"` Free size, `"none"` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `pet.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `pet.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `pet.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `pet.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `pet.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `pet.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `pet.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `pet.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `pet.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `pet.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `pet.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `pet.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `pet.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `pet.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `pet.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `pet.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `pet.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `pet.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `stance.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `stance.buttons` | slider | `10` | 1 to 10, step 1 | Buttons | How many buttons the bar shows. |
| `stance.perRow` | slider | `0` | 0 to 10, step 1 | Buttons per row | How many buttons each row holds. 0 keeps the HUD style's default. |
| `stance.rows` | slider | `0` | 0 to 10, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. 0 keeps the HUD style's default. |
| `stance.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `stance.growth` | dropdown | `"RIGHTUP"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `stance.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `stance.size` | slider | `30` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `stance.spacing` | slider | `-1` | -1 to 16, step 0.1 | Spacing | The gap between buttons. -1 keeps the HUD style's default spacing. |
| `stance.backing` | toggle | `false` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `stance.panel` | dropdown | `""` | `""` Fits the buttons, `"free"` Free size, `"none"` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `stance.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `stance.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `stance.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `stance.hotkey` | toggle | `true` | `true` or `false` | Keybind text | Shows the key bound to each button. |
| `stance.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `stance.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `stance.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `stance.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `stance.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `stance.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `stance.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `stance.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `stance.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `stance.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `stance.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `stance.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `stance.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `stance.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `consumables.enabled` | toggle | `true` | `true` or `false` | Show this bar | Turns this bar on or off. |
| `consumables.buttons` | slider | `12` | 1 to 12, step 1 | Buttons | How many buttons the bar shows. |
| `consumables.perRow` | slider | `6` | 1 to 12, step 1 | Buttons per row | How many buttons each row holds. A shorter last row takes the rest. |
| `consumables.rows` | slider | `2` | 1 to 12, step 1 | Rows | Follows Buttons per row. Drag it to pick a row count. |
| `consumables.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Along rows first, `"VERTICAL"` Down columns first | Fill order | Whether buttons fill each row or each column first. |
| `consumables.growth` | dropdown | `"LEFTUP"` | `"RIGHTDOWN"` Right, then down, `"RIGHTUP"` Right, then up, `"LEFTDOWN"` Left, then down, `"LEFTUP"` Left, then up | Growth | The direction the buttons grow from the first one. |
| `consumables.reverse` | toggle | `false` | `true` or `false` | Reverse button order | Places the first slot at the other end. Each key stays bound to its original slot. |
| `consumables.size` | slider | `26` | 16 to 64, step 0.1 | Button size | The size of each button. |
| `consumables.spacing` | slider | `0` | -1 to 16, step 0.1 | Spacing | The gap between buttons. -1 keeps the HUD style's default spacing. |
| `consumables.backing` | toggle | `true` | `true` or `false` | Backing strip | Draws a strip of smoked glass behind the bar's buttons. |
| `consumables.panel` | dropdown | `""` | `"fit"` Fits the buttons, `"free"` Free size, `""` None | Panel | The Medallions backdrop behind this bar. Free size draws it any size in Layout Mode. |
| `consumables.clickThrough` | toggle | `false` | `true` or `false` | Click through | Ignores the mouse while keys still work. Move the bar with its Layout Mode handle. |
| `consumables.fade` | toggle | `false` | `true` or `false` | Fade until hovered | Fades the bar until the pointer is over it. |
| `consumables.fadeAlpha` | slider | `0` | 0 to 1, step 0.05 | Faded opacity | How visible the bar stays while faded. |
| `consumables.hotkey` | toggle | `false` | `true` or `false` | Keybind text | Shows the bound key. Below 30 units, it shows only when Count text is off. |
| `consumables.count` | toggle | `true` | `true` or `false` | Count text | Shows item counts and spell charges. |
| `consumables.cooldown` | toggle | `true` | `true` or `false` | Cooldown numbers | Shows the time left on each cooldown. |
| `consumables.desaturateCooldown` | toggle | `false` | `true` or `false` | Desaturate on cooldown | Greys icons during real cooldowns, keeping the global cooldown in colour. |
| `consumables.swipeOpacity` | slider | `0.65` | 0 to 1, step 0.05 | Swipe opacity | Opacity of cooldown sweeps. Quiet global cooldowns stay proportionally softer. |
| `consumables.moverOptions` | toggle | `true` | `true` or `false` | Double-click mover for settings | Opens this bar in Options from Layout Mode. Click selects; right-click resets. |
| `consumables.placement.hotkey.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `consumables.placement.hotkey.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `consumables.placement.hotkey.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `consumables.placement.count.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `consumables.placement.count.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `consumables.placement.count.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `consumables.placement.cooldown.anchor` | dropdown | `""` | `""` Current style, `"TOPLEFT"` Top left, `"TOP"` Top centre, `"TOPRIGHT"` Top right, `"LEFT"` Left centre, `"CENTER"` Centre, `"RIGHT"` Right centre, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom centre, `"BOTTOMRIGHT"` Bottom right | Text position | Current style keeps the usual position. Offsets move text within the button. |
| `consumables.placement.cooldown.x` | slider | `0` | -12 to 12, step 1 | Horizontal offset | Moves the text horizontally. |
| `consumables.placement.cooldown.y` | slider | `0` | -12 to 12, step 1 | Vertical offset | Moves the text vertically. |
| `consumables.attached` | toggle | `true` | `true` or `false` | Attach to the player frame | Controls when and where consumables appear. |
| `consumables.combat` | toggle | `true` | `true` or `false` | Show in combat | Controls when and where consumables appear. |
| `consumables.idle` | toggle | `true` | `true` or `false` | Show out of combat | Controls when and where consumables appear. |
| `consumables.hideEmpty` | toggle | `true` | `true` or `false` | Hide when empty | Controls when and where consumables appear. |
| `consumables.other` | toggle | `true` | `true` or `false` | Other usable consumables | Controls when and where consumables appear. |
| `consumables.healing` | toggle | `true` | `true` or `false` | Healing potion | Shows the best carried item of this kind. |
| `consumables.mana` | toggle | `true` | `true` or `false` | Mana potion | Shows the best carried item of this kind. |
| `consumables.rune` | toggle | `true` | `true` or `false` | Dark or Demonic Rune | Shows the best carried item of this kind. |
| `consumables.healthstone` | toggle | `true` | `true` or `false` | Healthstone | Shows the best carried item of this kind. |
| `consumables.bandage` | toggle | `true` | `true` or `false` | Bandage | Shows the best carried item of this kind. |
| `consumables.food` | toggle | `true` | `true` or `false` | Food | Shows the best carried item of this kind. |
| `consumables.drink` | toggle | `true` | `true` or `false` | Drink | Shows the best carried item of this kind. |
| `consumables.rejuvenation` | toggle | `true` | `true` or `false` | Rejuvenation potion | Shows the best carried item of this kind. |
| `consumables.buffFood` | toggle | `true` | `true` or `false` | Buff food | Shows the best carried item of this kind. |
| `consumables.flask` | toggle | `true` | `true` or `false` | Flask | Shows the best carried item of this kind. |
| `consumables.battle` | toggle | `true` | `true` or `false` | Battle elixir | Shows the best carried item of this kind. |
| `consumables.guardian` | toggle | `true` | `true` or `false` | Guardian elixir | Shows the best carried item of this kind. |
| `consumables.scroll` | toggle | `true` | `true` or `false` | Scroll | Shows the best carried item of this kind. |
| `consumables.visibilityBuilder.mode` | dropdown | `"show"` | `"show"` Show, `"hide"` Hide | When a condition matches | Show or hide this bar when any ticked condition matches. |
| `consumables.visibilityBuilder.combat` | toggle | `false` | `true` or `false` | In combat | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.idle` | toggle | `false` | `true` or `false` | Out of combat | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.target` | toggle | `false` | `true` or `false` | Has target | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.mounted` | toggle | `false` | `true` or `false` | Mounted | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.group` | toggle | `false` | `true` or `false` | In group or raid | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.shift` | toggle | `false` | `true` or `false` | Shift key | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.ctrl` | toggle | `false` | `true` or `false` | Control key | Adds this condition to Custom visibility. |
| `consumables.visibilityBuilder.alt` | toggle | `false` | `true` or `false` | Alt key | Adds this condition to Custom visibility. |
| `consumables.visibility` | text | `""` | text, up to 255 letters | Custom visibility | Macro conditions: [combat] show; hide. Empty keeps the usual visibility rules. |
| `extraBarsLayout` | dropdown | `"off"` | `"off"` Off, `"rows"` Two rows on the slab, `"beside"` Beside the slab, `"fives"` Three rows of five | Extra bars layout | Places bars 4 and 5 once; Three rows of five also sets bars 1 and 2. Off restores the bars it set. |
| `quietSockets` | toggle | `true` | `true` or `false` | Quiet empty sockets | Dims empty Medallions buttons until you drag an action, bind keys or enter Layout Mode. |
| `quietCooldown` | toggle | `true` | `true` or `false` | Quieter cooldowns | Removes the bright edge from the global cooldown and keeps cooling icons readable. |
| `readableCountdown` | toggle | `true` | `true` or `false` | Readable countdowns | Centres outlined timers and dims larger key labels during real cooldowns. |
| `seatedCrest` | toggle | `true` | `true` or `false` | Seat the crest | Fits the Medallions crest inside its opening with a small metal lip. Off restores the larger crest. |
| `crestTravel` | toggle | `true` | `true` or `false` | Crest travel clicks | Left click the crest to hearth; right click for your travel spells, items and mounts. |
| `crestJewelGlow` | toggle | `true` | `true` or `false` | Glow at max | Lights the whole crest ring in the resource's colour while the jewels are full. |
| `totemBar` | toggle | `true` | `true` or `false` | Shaman totem bar | Replaces Blizzard's totem bar: element sockets, spires timing each totem, Ghost Wolf and Call. |
| `crestVengeance` | toggle | `true` | `true` or `false` | Vengeance jewels | Lights the crest's jewels with Vengeance stacks, or Holy Shield charges. |
| `crestRailIcons` | toggle | `true` | `true` or `false` | Spell icons on the rail | Each medal shows its spell's icon in a ring of light and its tooltip on hover; off shows symbols. |
| `crestRailSeat1` | dropdown | `""` | `""` Tree's choice | Rail seat 1 | The known ability this seat of the cooldown rail shows; Tree's choice follows your talents. |
| `crestRailSeat2` | dropdown | `""` | `""` Tree's choice | Rail seat 2 | The known ability this seat of the cooldown rail shows; Tree's choice follows your talents. |
| `crestRailSeat3` | dropdown | `""` | `""` Tree's choice | Rail seat 3 | The known ability this seat of the cooldown rail shows; Tree's choice follows your talents. |
| `crestRailSeat4` | dropdown | `""` | `""` Tree's choice | Rail seat 4 | The known ability this seat of the cooldown rail shows; Tree's choice follows your talents. |
| `crestEmber` | toggle | `true` | `true` or `false` | Expiring ember | Turns the last fifth of the crest's timer rings and cooldown sigils amber and the last twelfth red. |
| `useTray` | toggle | `true` | `true` or `false` | Use the tray | Frames bars 1 and 2 in their HUD tray. Off frees the bars and removes the tray's button sizing. |
| `tray` | toggle | `true` | `true` or `false` | Tray card | Frames bar 1 and bar 2 in one card while bar 2 stands straight above bar 1. |
| `trayColumn` | toggle | `true` | `true` or `false` | Tray on the centre column | Frames: bars 1 and 2 shrink so their buttons line up with the unit bars above. |
| `backdropAlpha` | slider | `1` | 0 to 1, step 0.05 | Backdrop opacity | How visible the slab, panels, backing strips and tray card are. At 0 only the buttons show. |
| `safeDragging` | toggle | `true` | `true` or `false` | Safe dragging | Clicks cast on release; keys keep their timing. Off makes clicks follow the key setting. |
| `bindingHints` | toggle | `true` | `true` or `false` | Binding helpers | Shows Bind keys buttons and a dash on unbound actions. Off keeps the usual binding display. |
| `padGlyphs` | toggle | `true` | `true` or `false` | Controller button icons | While a gamepad is active, keybinds show its button icons. Off shows key names. |
| `text.hotkey.font` | dropdown | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Keybind text: font | The font of this text on every bar. |
| `text.hotkey.size` | slider | `12` | 6 to 24, step 1 | Keybind text: size | The size of this text, before the interface text size. |
| `text.hotkey.outline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICK"` Thick outline | Keybind text: outline | A soft shadow, or an outline for busy scenes. |
| `text.count.font` | dropdown | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Count text: font | The font of this text on every bar. |
| `text.count.size` | slider | `12` | 6 to 24, step 1 | Count text: size | The size of this text, before the interface text size. |
| `text.count.outline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICK"` Thick outline | Count text: outline | A soft shadow, or an outline for busy scenes. |
| `text.macro.font` | dropdown | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Macro name text: font | The font of this text on every bar. |
| `text.macro.size` | slider | `11` | 6 to 24, step 1 | Macro name text: size | The size of this text, before the interface text size. |
| `text.macro.outline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICK"` Thick outline | Macro name text: outline | A soft shadow, or an outline for busy scenes. |
| `text.cooldown.font` | dropdown | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Cooldown numbers: font | The font of this text on every bar. |
| `text.cooldown.size` | slider | `19` | 6 to 24, step 1 | Cooldown numbers: size | The size of this text, before the interface text size. |
| `text.cooldown.outline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICK"` Thick outline | Cooldown numbers: outline | A soft shadow, or an outline for busy scenes. |
| `procTransitions` | toggle | `true` | `true` or `false` | Soft proc and ready glow | Fade and soften proc glows and ready flashes. Turn off for the previous glow. |
| `inputContinuity` | toggle | `true` | `true` or `false` | Smooth hover and held press | Finish hover fades and light held buttons. Turn off for the previous response. |
| `bezelModels` | toggle | `true` | `true` or `false` | Models behind the crest | Space 3D flashes behind the crest and fade replacements. Turn off for the previous effects. |
| `accent` | dropdown | `"quiet"` | `"quiet"` Quiet rim, `"theme"` Interface accent, `"class"` Class colour, `"custom"` Custom colour | Accent | The colour of the button edges and proc glows. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The accent used when Accent is set to custom. |
| `rangeColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Out of range | Tints an action whose target is out of range. |
| `powerColor` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Not enough power | Tints an action you lack the mana, rage or energy for. |
| `tooltips` | dropdown | `"always"` | `"always"` Always, `"noCombat"` Out of combat only, `"never"` Never | Action tooltips | When hovering a button shows its tooltip. |
| `ranks` | dropdown | `"ask"` | `"ask"` Ask, `"auto"` Update automatically, `"off"` Off | New spell ranks | What happens when you learn a higher rank of a spell on your bars. |
| `newSpells` | dropdown | `"ask"` | `"ask"` Ask, `"auto"` Always add, `"off"` Never | New spells | What happens when you learn an active spell that is not on your bars. |

## Auras

Saved as `KstyleUIDB.profiles[<profile>].Auras.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `medallionsIcons` | toggle | `true` | `true` or `false` | Match Medallions sockets | Uses a dark metal rim around aura tiles in Medallions. Off restores the black rim. |
| `iconZoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Icon zoom | How much of the icon's edge is cropped. |
| `hiddenAlpha` | slider | `0` | 0 to 1, step 0.05 | Opacity when hidden | How visible the rows stay while their Shown rule hides them. 0 hides them. |
| `hideBlizzard` | toggle | `true` | `true` or `false` | Hide Blizzard's buff frames | Hides the default buff and debuff frames while these rows show your auras. |
| `buffs.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `buffs.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `buffs.show` | dropdown | `"all"` | `"all"` All buffs, `"important"` Important (Blizzard's list), `"bigDefensive"` Big defensives, `"external"` External defensives, `"cancelable"` Ones you can cancel | Show | Every aura, or only one of Blizzard's aura categories. |
| `buffs.timed` | toggle | `false` | `true` or `false` | Only ones with a duration | Hides auras that never run out, such as stances and passives. |
| `buffs.timers` | toggle | `true` | `true` or `false` | Show timers | Writes the time left on each aura in this row. |
| `buffs.iconSize` | slider | `27.6` | 16 to 64, step 0.1 | Icon size | How large each icon is, in units at 1080p. |
| `buffs.spacing` | slider | `3.5` | 0 to 24, step 0.5 | Spacing | The gap between icons in a row. |
| `buffs.rowSpacing` | slider | `4` | 0 to 24, step 0.5 | Row spacing | The gap between rows. |
| `buffs.rows` | slider | `1` | 1 to 8, step 1 | Rows | How many rows of icons show before the rest count as +N on the last icon. |
| `buffs.columns` | slider | `10` | 1 to 24, step 1 | Icons per row | How many icons fit in one row before the next row starts. |
| `buffs.growth` | dropdown | `"RIGHT_DOWN"` | `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up, `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up | Growth | Which way new icons are added, and where the next row starts. |
| `buffs.sort` | dropdown | `"use"` | `"use"` By use (yours, then ones you can cast, then soonest to end), `"time"` Time left, `"name"` Name, `"applied"` Order applied, `"blizzard"` Yours first (Blizzard), `"priority"` Priority (boss, important, yours first) | Sort by | The order the icons are shown in. |
| `buffs.reverse` | toggle | `false` | `true` or `false` | Reverse order | Flips the sort order, so the last icon comes first. |
| `buffs.swipe` | toggle | `false` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `buffs.swipeReverse` | toggle | `true` | `true` or `false` | Reverse swipe | The shade clears as time runs out. Off fills the icon instead. |
| `buffs.tooltips` | dropdown | `"always"` | `"always"` Always, `"noCombat"` Out of combat, `"never"` Never | Tooltips | When hovering an icon shows its tooltip. |
| `buffs.refresh` | toggle | `false` | `true` or `false` | Mark when refreshable | A gold line under an aura you can refresh without losing time. |
| `buffs.glow` | toggle | `false` | `true` or `false` | Glow | A soft glow around each icon in this row, so what it shows stands out. |
| `buffs.tracked` | dropdown | `"cdm"` | `"cdm"` Cooldown Manager only, `"both"` Here as well | Buffs the Cooldown Manager tracks | A buff the Cooldown Manager already tracks is left out of this row, so it shows in one place. |
| `buffs.enchants` | toggle | `true` | `true` or `false` | Weapon enchantments | Shows temporary weapon enchantments, such as poisons and oils, before your buffs. |
| `buffs.cancel` | toggle | `true` | `true` or `false` | Right-click to cancel | Right-clicking a buff or weapon enchantment removes it. |
| `buffs.allowSpells` | text | `""` | text, up to 240 letters | Only these spells | Spell IDs of buffs to show, separated by commas or spaces. Blank shows every buff. |
| `buffs.blockSpells` | text | `""` | text, up to 240 letters | Hide these spells | Spell IDs of buffs to hide, separated by commas or spaces. Hiding wins. |
| `debuffs.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `debuffs.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `debuffs.show` | dropdown | `"all"` | `"all"` All debuffs, `"crowdControl"` Crowd control, `"dispellable"` Dispellable by anyone | Show | Every aura, or only one of Blizzard's aura categories. |
| `debuffs.timed` | toggle | `false` | `true` or `false` | Only ones with a duration | Hides auras that never run out, such as stances and passives. |
| `debuffs.timers` | toggle | `true` | `true` or `false` | Show timers | Writes the time left on each aura in this row. |
| `debuffs.iconSize` | slider | `27.6` | 16 to 64, step 0.1 | Icon size | How large each icon is, in units at 1080p. |
| `debuffs.spacing` | slider | `3.5` | 0 to 24, step 0.5 | Spacing | The gap between icons in a row. |
| `debuffs.rowSpacing` | slider | `4` | 0 to 24, step 0.5 | Row spacing | The gap between rows. |
| `debuffs.rows` | slider | `1` | 1 to 8, step 1 | Rows | How many rows of icons show before the rest count as +N on the last icon. |
| `debuffs.columns` | slider | `10` | 1 to 24, step 1 | Icons per row | How many icons fit in one row before the next row starts. |
| `debuffs.growth` | dropdown | `"RIGHT_DOWN"` | `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up, `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up | Growth | Which way new icons are added, and where the next row starts. |
| `debuffs.sort` | dropdown | `"priority"` | `"use"` By use (yours, then ones you can cast, then soonest to end), `"time"` Time left, `"name"` Name, `"applied"` Order applied, `"blizzard"` Yours first (Blizzard), `"priority"` Priority (boss, important, yours first) | Sort by | The order the icons are shown in. |
| `debuffs.reverse` | toggle | `false` | `true` or `false` | Reverse order | Flips the sort order, so the last icon comes first. |
| `debuffs.swipe` | toggle | `false` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `debuffs.swipeReverse` | toggle | `true` | `true` or `false` | Reverse swipe | The shade clears as time runs out. Off fills the icon instead. |
| `debuffs.tooltips` | dropdown | `"always"` | `"always"` Always, `"noCombat"` Out of combat, `"never"` Never | Tooltips | When hovering an icon shows its tooltip. |
| `debuffs.refresh` | toggle | `false` | `true` or `false` | Mark when refreshable | A gold line under an aura you can refresh without losing time. |
| `debuffs.glow` | toggle | `false` | `true` or `false` | Glow | A soft glow around each icon in this row, so what it shows stands out. |
| `debuffs.dispel` | toggle | `true` | `true` or `false` | Colour by debuff type | Borders each debuff in its type's colour: magic, curse, disease, poison or none. |
| `debuffs.typeIcon` | dropdown | `"none"` | `"none"` Hidden, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Type icon | Shows each debuff's type symbol, such as magic or poison, in a corner, on an edge or in the centre. |
| `debuffs.typeIconSize` | slider | `10` | 6 to 24, step 1 | Type icon size | How large the type symbol is. |
| `extraBuffs.enabled` | toggle | `false` | `true` or `false` | Show this row | A second row with its own filter, icon size and place. Move it in Layout Mode. |
| `extraBuffs.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `extraBuffs.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `extraBuffs.show` | dropdown | `"important"` | `"all"` All buffs, `"important"` Important (Blizzard's list), `"bigDefensive"` Big defensives, `"external"` External defensives, `"cancelable"` Ones you can cancel | Show | Every aura, or only one of Blizzard's aura categories. |
| `extraBuffs.timed` | toggle | `false` | `true` or `false` | Only ones with a duration | Hides auras that never run out, such as stances and passives. |
| `extraBuffs.timers` | toggle | `true` | `true` or `false` | Show timers | Writes the time left on each aura in this row. |
| `extraBuffs.iconSize` | slider | `36` | 16 to 64, step 0.1 | Icon size | How large each icon is, in units at 1080p. |
| `extraBuffs.spacing` | slider | `3.5` | 0 to 24, step 0.5 | Spacing | The gap between icons in a row. |
| `extraBuffs.rowSpacing` | slider | `4` | 0 to 24, step 0.5 | Row spacing | The gap between rows. |
| `extraBuffs.rows` | slider | `1` | 1 to 8, step 1 | Rows | How many rows of icons show before the rest count as +N on the last icon. |
| `extraBuffs.columns` | slider | `6` | 1 to 24, step 1 | Icons per row | How many icons fit in one row before the next row starts. |
| `extraBuffs.growth` | dropdown | `"RIGHT_DOWN"` | `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up, `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up | Growth | Which way new icons are added, and where the next row starts. |
| `extraBuffs.sort` | dropdown | `"use"` | `"use"` By use (yours, then ones you can cast, then soonest to end), `"time"` Time left, `"name"` Name, `"applied"` Order applied, `"blizzard"` Yours first (Blizzard), `"priority"` Priority (boss, important, yours first) | Sort by | The order the icons are shown in. |
| `extraBuffs.reverse` | toggle | `false` | `true` or `false` | Reverse order | Flips the sort order, so the last icon comes first. |
| `extraBuffs.swipe` | toggle | `false` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `extraBuffs.swipeReverse` | toggle | `true` | `true` or `false` | Reverse swipe | The shade clears as time runs out. Off fills the icon instead. |
| `extraBuffs.tooltips` | dropdown | `"always"` | `"always"` Always, `"noCombat"` Out of combat, `"never"` Never | Tooltips | When hovering an icon shows its tooltip. |
| `extraBuffs.refresh` | toggle | `false` | `true` or `false` | Mark when refreshable | A gold line under an aura you can refresh without losing time. |
| `extraBuffs.glow` | toggle | `false` | `true` or `false` | Glow | A soft glow around each icon in this row, so what it shows stands out. |
| `extraBuffs.tracked` | dropdown | `"cdm"` | `"cdm"` Cooldown Manager only, `"both"` Here as well | Buffs the Cooldown Manager tracks | A buff the Cooldown Manager already tracks is left out of this row, so it shows in one place. |
| `extraBuffs.cancel` | toggle | `true` | `true` or `false` | Right-click to cancel | Right-clicking a buff or weapon enchantment removes it. |
| `extraBuffs.allowSpells` | text | `""` | text, up to 240 letters | Only these spells | Spell IDs of buffs to show, separated by commas or spaces. Blank shows every buff. |
| `extraBuffs.blockSpells` | text | `""` | text, up to 240 letters | Hide these spells | Spell IDs of buffs to hide, separated by commas or spaces. Hiding wins. |
| `extraDebuffs.enabled` | toggle | `false` | `true` or `false` | Show this row | A second row with its own filter, icon size and place. Move it in Layout Mode. |
| `extraDebuffs.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `extraDebuffs.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `extraDebuffs.show` | dropdown | `"crowdControl"` | `"all"` All debuffs, `"crowdControl"` Crowd control, `"dispellable"` Dispellable by anyone | Show | Every aura, or only one of Blizzard's aura categories. |
| `extraDebuffs.timed` | toggle | `false` | `true` or `false` | Only ones with a duration | Hides auras that never run out, such as stances and passives. |
| `extraDebuffs.timers` | toggle | `true` | `true` or `false` | Show timers | Writes the time left on each aura in this row. |
| `extraDebuffs.iconSize` | slider | `36` | 16 to 64, step 0.1 | Icon size | How large each icon is, in units at 1080p. |
| `extraDebuffs.spacing` | slider | `3.5` | 0 to 24, step 0.5 | Spacing | The gap between icons in a row. |
| `extraDebuffs.rowSpacing` | slider | `4` | 0 to 24, step 0.5 | Row spacing | The gap between rows. |
| `extraDebuffs.rows` | slider | `1` | 1 to 8, step 1 | Rows | How many rows of icons show before the rest count as +N on the last icon. |
| `extraDebuffs.columns` | slider | `6` | 1 to 24, step 1 | Icons per row | How many icons fit in one row before the next row starts. |
| `extraDebuffs.growth` | dropdown | `"RIGHT_DOWN"` | `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up, `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up | Growth | Which way new icons are added, and where the next row starts. |
| `extraDebuffs.sort` | dropdown | `"priority"` | `"use"` By use (yours, then ones you can cast, then soonest to end), `"time"` Time left, `"name"` Name, `"applied"` Order applied, `"blizzard"` Yours first (Blizzard), `"priority"` Priority (boss, important, yours first) | Sort by | The order the icons are shown in. |
| `extraDebuffs.reverse` | toggle | `false` | `true` or `false` | Reverse order | Flips the sort order, so the last icon comes first. |
| `extraDebuffs.swipe` | toggle | `false` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `extraDebuffs.swipeReverse` | toggle | `true` | `true` or `false` | Reverse swipe | The shade clears as time runs out. Off fills the icon instead. |
| `extraDebuffs.tooltips` | dropdown | `"always"` | `"always"` Always, `"noCombat"` Out of combat, `"never"` Never | Tooltips | When hovering an icon shows its tooltip. |
| `extraDebuffs.refresh` | toggle | `false` | `true` or `false` | Mark when refreshable | A gold line under an aura you can refresh without losing time. |
| `extraDebuffs.glow` | toggle | `false` | `true` or `false` | Glow | A soft glow around each icon in this row, so what it shows stands out. |
| `extraDebuffs.dispel` | toggle | `true` | `true` or `false` | Colour by debuff type | Borders each debuff in its type's colour: magic, curse, disease, poison or none. |
| `extraDebuffs.typeIcon` | dropdown | `"none"` | `"none"` Hidden, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Type icon | Shows each debuff's type symbol, such as magic or poison, in a corner, on an edge or in the centre. |
| `extraDebuffs.typeIconSize` | slider | `10` | 6 to 24, step 1 | Type icon size | How large the type symbol is. |
| `timer.format` | dropdown | `"short"` | `"short"` Short (8m, 24s), `"long"` Long (8m 12s), `"decimal"` Tenths under 3 seconds, `"none"` Hidden | Timer format | How the time left on each aura is written. |
| `timer.position` | dropdown | `"below"` | `"below"` Under the icon, `"inside"` On the icon, `"top"` On the icon's top edge, `"center"` Centre of the icon, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Timer position | Puts the timer under the icon, or on it: in a corner, on an edge or in the centre. |
| `timer.x` | slider | `0` | -50 to 50, step 1 | Horizontal offset | Move this text left or right. |
| `timer.y` | slider | `0` | -50 to 50, step 1 | Vertical offset | Move this text up or down. |
| `timer.font` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Timer font | The typeface of the timers. |
| `timer.size` | slider | `11` | 6 to 24, step 1 | Timer size | The text size of the timers. |
| `timer.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Timer outline | A soft shadow, or an outline that reads well over bright scenes. |
| `timer.expiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `timer.seconds` | toggle | `true` | `true` or `false` | Seconds suffix | Writes 24s rather than 24. |
| `timer.precise` | slider | `0` | 0 to 90, step 1 | Minutes and seconds under | Below this many minutes, timers read 4:05. 0 turns it off. |
| `timer.customColor` | toggle | `false` | `true` or `false` | Custom colour | Pick a colour for this text instead of the kit's. |
| `timer.color` | color | `{ r = 0.8902, g = 0.9059, b = 0.9255 }` | a colour { r, g, b }, each 0 to 1 | Timer colour | The colour of this text. |
| `count.shown` | toggle | `true` | `true` or `false` | Show stack counts | Show the number of applications on aura icons. |
| `count.font` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Stack font | The typeface of the stack counts on the icons. |
| `count.size` | slider | `10` | 6 to 24, step 1 | Stack size | The text size of the stack counts. |
| `count.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Stack outline | A soft shadow, or an outline that reads well over bright icons. |
| `count.x` | slider | `0` | -50 to 50, step 1 | Horizontal offset | Move this text left or right. |
| `count.y` | slider | `0` | -50 to 50, step 1 | Vertical offset | Move this text up or down. |
| `count.position` | dropdown | `"TOPRIGHT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Stack position | Where on the icon the stack count sits: in a corner, on an edge or in the centre. |
| `count.customColor` | toggle | `false` | `true` or `false` | Custom colour | Pick a colour for this text instead of the kit's. |
| `count.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Stack colour | The colour of this text. |
| `reminder.enabled` | toggle | `false` | `true` or `false` | Missing buff reminder | Out of combat, a card names a class buff of yours that is missing. |
| `reminder.flasks` | toggle | `false` | `true` or `false` | Flask reminder | In a raid, out of combat, the card names a flask you carry, and how many, while no flask is on you. |
| `reminder.mana` | toggle | `false` | `true` or `false` | Low mana at ready checks | During a ready check, the card warns while your mana is under 80 percent. |
| `reminder.font` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Reminder font | The typeface of the reminder text. |
| `reminder.size` | slider | `13` | 6 to 24, step 1 | Reminder text size | The text size of the reminder. |
| `reminder.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Reminder outline | A soft shadow, or an outline that reads well over bright scenes. |
| `accent.source` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Buff border colour | Your class colour, or a colour you pick, for the thin line around each buff. |
| `accent.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom colour | The colour of the line around each buff. |

## Bags

Saved as `KstyleUIDB.profiles[<profile>].Bags.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `enabled` | toggle | `false` | `true` or `false` | KstyleUI bags | Replace Blizzard's bags with one KstyleUI bag window. |
| `slotCount` | dropdown | `"freeTotal"` | `"freeTotal"` Free / total, `"usedTotal"` Used / total, `"free"` Free slots only | Slot count format | Show free slots, used slots or free slots alone in the footer. |
| `iconZoom` | slider | `7` | 0 to 20, step 1 | Icon zoom | Crop item icon edges by this percentage on each side. |
| `compactBags` | toggle | `false` | `true` or `false` | Compact bags | Group items and pack empty slots. Off keeps bags and bank in a fixed grid with every slot shown. |
| `layout` | dropdown | `"categories"` | `"categories"` Sections by item type, `"grid"` One grid | Layout | Sort items into sections by type, or show one grid. |
| `emptySlots` | dropdown | `"packed"` | `"packed"` One stacked tile per bag kind, `"all"` Every empty slot | Empty slots | In sections, show each bag kind's free slots as one counted tile, or every empty slot. |
| `columns` | slider | `10` | 4 to 24, step 1 | Columns | How many slots sit in each row of the bag window. |
| `rows` | slider | `0` | 0 to 20, step 1 | Rows shown | How many rows show before the grid or the sections scroll; 0 fits the screen. |
| `slotSize` | slider | `34` | 24 to 48, step 1 | Slot size | The size of each item slot. |
| `spacing` | slider | `4` | 0 to 12, step 1 | Spacing | The gap between item slots. |
| `growth` | dropdown | `"RIGHT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"LEFT_DOWN"` Left, then down, `"RIGHT_UP"` Right, then up, `"LEFT_UP"` Left, then up | Growth | The way the grid fills from its first slot. |
| `maxHeight` | slider | `100` | 30 to 100, step 5 | Maximum height | The tallest the bag and bank windows grow, as a percentage of the screen's height. |
| `shrink` | toggle | `true` | `true` or `false` | Shrink while open | The window shrinks as soon as it needs less room. Off keeps its size until you close it. |
| `nearestCorner` | toggle | `false` | `true` or `false` | Hold the nearest corner | A moved window holds the screen corner nearest it, so it grows and shrinks toward that corner. |
| `quickActions` | toggle | `false` | `true` or `false` | Quick actions | Hold Alt over an item and right-click to disenchant it or pick its lock, out of combat. |
| `bagSlots` | toggle | `false` | `true` or `false` | Bag slots | Show your equipped bags in a row under the search box, to swap them. |
| `listView` | toggle | `false` | `true` or `false` | List view | Show items as rows with their names instead of tiles. |
| `listRowHeight` | slider | `24` | 16 to 32, step 1 | Row height | The height of each row in the list. |
| `listFontSize` | slider | `11` | 8 to 16, step 1 | Row text size | The size of item names in the list. |
| `listLeft` | slider | `0` | 0 to 50, step 1 | Left gap | Empty space between the list's left edge and its rows. |
| `listRight` | slider | `0` | 0 to 50, step 1 | Right gap | Empty space between the list's right edge and its rows. |
| `listStripes` | toggle | `true` | `true` or `false` | Row stripes | Shade every other row of the list. |
| `capSize` | slider | `11` | 8 to 16, step 1 | Heading size | The size of the headings above each section. |
| `recentItems` | toggle | `false` | `true` or `false` | Recent items | Put items you just got in a Recent section first. |
| `recentClear` | toggle | `false` | `true` or `false` | Clear button | Show a button that empties the Recent section. |
| `recentNewOnly` | toggle | `false` | `true` or `false` | New items only | List only items you were not carrying already. |
| `recentGained` | toggle | `false` | `true` or `false` | Picked-up amount | Show each recent item once, with how many you picked up. |
| `mergeStacks` | toggle | `false` | `true` or `false` | Merge stacks | Show stacks of one item as a single tile. Not gear, and not while you trade, mail, sell or bank. |
| `sectionValue` | toggle | `false` | `true` or `false` | Section value | Show what each section's items sell for beside its count. |
| `gearBySlot` | toggle | `false` | `true` or `false` | Gear by slot | Split equipment into sections by where it is worn. |
| `splitTypes` | toggle | `false` | `true` or `false` | Split by type | Split equipment by armour or weapon type and trade goods by material. |
| `splitSets` | toggle | `false` | `true` or `false` | Equipment set sections | Give gear in each of your equipment sets its own section, named after the set. |
| `nestExpansion` | toggle | `false` | `true` or `false` | Split by expansion | Split each bag section by the expansion its items come from, newest first. |
| `bankNestExpansion` | toggle | `false` | `true` or `false` | Split the bank by expansion | Split each bank section by the expansion its items come from, newest first. |
| `compactGroups` | toggle | `false` | `true` or `false` | Small sections side by side | Place small sections two to a row. |
| `categorizeReagents` | toggle | `true` | `true` or `false` | Reagent bag in sections | File the reagent bag's items under their sections. Off gives the reagent bag a section of its own. |
| `openTo` | dropdown | `"all"` | `"all"` All items, `"grid"` One grid, `"bags"` Bag by bag | Opens to | What the bag window shows each time it opens. |
| `sidebar` | toggle | `false` | `true` or `false` | Category list | List the window's sections down its side. Click one to show only it. |
| `sidebarEmpty` | toggle | `false` | `true` or `false` | Empty categories | Also list categories that hold no items. |
| `sidebarAdd` | toggle | `true` | `true` or `false` | Add category entry | End the list with an entry that opens these settings at your custom categories. |
| `sidebarHide` | toggle | `false` | `true` or `false` | Hide the folded list | A folded list hides completely; the arrow beside the window's title unfolds it. |
| `sidebarTabs` | toggle | `true` | `true` or `false` | Bank tabs in the list | List each bank tab, to show one tab at a time. |
| `pins` | toggle | `false` | `true` or `false` | Pinned items | Alt-click an item to pin it. Pinned items also show in a Pinned section at the top. |
| `pinsOnly` | toggle | `false` | `true` or `false` | Only in Pinned | In sections, pinned items leave their own section and Recent items. |
| `pinsInGrid` | toggle | `true` | `true` or `false` | Pinned in grids | Show the Pinned section above one grid and bag by bag too. |
| `pinsDim` | toggle | `false` | `true` or `false` | Dim pinned in grids | Dim pinned items in their bag slots, since they also show in Pinned. |
| `pinsPerCharacter` | toggle | `true` | `true` or `false` | Pins per character | Each character keeps its own pins, starting from the shared ones. |
| `custom1.name` | text | `""` | text, up to 60 letters | Category 1 | The section's name. A named category with a rule sorts before the built-in sections. |
| `custom1.rule` | text | `""` | text, up to 60 letters | Rule | Items this search matches fill the section: & both, \| either, ! not, type:, ilvl>30, junk, bound. |
| `custom2.name` | text | `""` | text, up to 60 letters | Category 2 | The section's name. A named category with a rule sorts before the built-in sections. |
| `custom2.rule` | text | `""` | text, up to 60 letters | Rule | Items this search matches fill the section: & both, \| either, ! not, type:, ilvl>30, junk, bound. |
| `custom3.name` | text | `""` | text, up to 60 letters | Category 3 | The section's name. A named category with a rule sorts before the built-in sections. |
| `custom3.rule` | text | `""` | text, up to 60 letters | Rule | Items this search matches fill the section: & both, \| either, ! not, type:, ilvl>30, junk, bound. |
| `separateFigures` | toggle | `true` | `true` or `false` | Separate item figures | Put item levels above stack counts. Off keeps item levels at the lower left. |
| `readableHeaders` | toggle | `true` | `true` or `false` | Readable bag headings | Use a full title band and smaller category headings. Off restores the previous headings. |
| `showCount` | toggle | `true` | `true` or `false` | Stack counts | Show how many items are in each stack. |
| `showItemLevel` | toggle | `true` | `true` or `false` | Item levels | Show the item level of weapons and armour. |
| `cooldownSwipeOnly` | toggle | `true` | `true` or `false` | Swipe-only cooldowns | Shows an item's cooldown as the swipe alone. Off leaves the game's countdown numbers. |
| `font` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Font | The font of stack counts and item levels. |
| `fontSize` | slider | `12` | 6 to 20, step 1 | Font size | The size of stack counts and item levels. |
| `fontOutline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Font outline | A soft shadow or an outline behind slot text. |
| `bindText` | toggle | `false` | `true` or `false` | Bind labels | Mark gear that binds when equipped with BoE, or WuE for Warbound until equipped. |
| `setNames` | toggle | `false` | `true` or `false` | Equipment set names | Show the equipment set an item belongs to across the bottom of its slot. |
| `labelSize` | slider | `9` | 6 to 20, step 1 | Label size | The size of bind labels and equipment set names. |
| `showQuality` | toggle | `true` | `true` or `false` | Quality borders | Colour each slot's border by the item's quality. |
| `qualityColors` | toggle | `true` | `true` or `false` | Refined item colours | Softer quality colours and quiet common-item rims. Off restores the original colours. |
| `qualityMin` | dropdown | `2` | `0` Poor and better, `1` Common and better, `2` Uncommon and better, `3` Rare and better, `4` Epic and better, `5` Legendary and better | Coloured from | The lowest quality whose border is coloured. |
| `showNewGlow` | toggle | `true` | `true` or `false` | New item glow | Make items you just got glow until you point at them. |
| `showJunk` | toggle | `true` | `true` or `false` | Junk marker | Mark grey items that sell for money. |
| `desaturateJunk` | toggle | `false` | `true` or `false` | Desaturate junk | Show sellable grey items with grey icons. |
| `showKeyring` | toggle | `true` | `true` or `false` | Keyring | Show the keyring's slots under your bags. |
| `separateReagents` | toggle | `false` | `true` or `false` | Reagent bag apart | Show the reagent bag's slots in their own row under your bags. |
| `reagentMark` | toggle | `false` | `true` or `false` | Reagent bag marker | Mark items that sit in the reagent bag when they share a grid with other bags. |
| `reagentMarkSize` | slider | `12` | 8 to 24, step 1 | Marker size | The size of the reagent bag marker. |
| `autoSellJunk` | toggle | `true` | `true` or `false` | Sell junk by itself | Sell grey items as soon as you open a merchant, out of combat only. |
| `altCounts` | toggle | `true` | `true` or `false` | Counts in tooltips | Show how many of an item your other characters hold, from the bags and bank KstyleUI last saw. |
| `goldTooltip` | toggle | `true` | `true` or `false` | Gold of every character | Point at your money to see each character's gold and the total. |
| `goldCoins` | dropdown | `"copper"` | `"gold"` Gold only, `"silver"` Gold and silver, `"copper"` Gold, silver and copper | Coins shown | The coins the gold list shows for each character. |
| `currencies` | toggle | `false` | `true` or `false` | Tracked currencies | Show the currencies you track on the backpack under the footer. |
| `currency1` | dropdown | `0` | `0` Tracked on the backpack | Currency 1 | A currency for the footer, in place of the backpack's. Open its group in the currency tab first. |
| `currency2` | dropdown | `0` | `0` Tracked on the backpack | Currency 2 | A currency for the footer, in place of the backpack's. Open its group in the currency tab first. |
| `currency3` | dropdown | `0` | `0` Tracked on the backpack | Currency 3 | A currency for the footer, in place of the backpack's. Open its group in the currency tab first. |
| `accentSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent colour | The colour of the window's hairlines and the new item glow. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The accent colour when it does not follow your class. |
| `replaceBank` | toggle | `true` | `true` or `false` | KstyleUI bank | Replace Blizzard's bank window; a change takes effect after a reload. |
| `bankColumns` | slider | `14` | 4 to 24, step 1 | Bank columns | How many slots sit in each row of the bank window. |
| `bankOpensBags` | toggle | `true` | `true` or `false` | Bank opens bags | Open your bags beside the bank when you visit a banker. |
| `characterBags` | toggle | `false` | `true` or `false` | Character window opens bags | Open your bags with the character window and close them with it, unless you opened them first. |
| `warbandGold` | toggle | `false` | `true` or `false` | Keep gold on hand | At the bank, move gold to or from the Warband bank so you keep the amount below. |
| `warbandGoldAmount` | text | `""` | text, up to 7 letters | Gold to keep | The gold each character keeps when the bank opens. Empty moves nothing. |
| `warbandGoldChat` | toggle | `false` | `true` or `false` | Report in chat | Say in chat how much gold moved. |
| `autoMerchant` | dropdown | `"both"` | `"both"` Open and close bags, `"open"` Open bags, `"none"` Leave bags alone | Merchant | What your bags do when this window opens and closes. Closing only closes bags it opened. |
| `autoMail` | dropdown | `"both"` | `"both"` Open and close bags, `"open"` Open bags, `"none"` Leave bags alone | Mailbox | What your bags do when this window opens and closes. Closing only closes bags it opened. |
| `autoAuction` | dropdown | `"both"` | `"both"` Open and close bags, `"open"` Open bags, `"none"` Leave bags alone | Auction house | What your bags do when this window opens and closes. Closing only closes bags it opened. |
| `autoTrade` | dropdown | `"none"` | `"both"` Open and close bags, `"open"` Open bags, `"none"` Leave bags alone | Trade | What your bags do when this window opens and closes. Closing only closes bags it opened. |
| `autoLoot` | dropdown | `"none"` | `"both"` Open and close bags, `"open"` Open bags, `"none"` Leave bags alone | Loot window | What your bags do when this window opens and closes. Closing only closes bags it opened. |
| `autoQuest` | dropdown | `"none"` | `"both"` Open and close bags, `"open"` Open bags, `"none"` Leave bags alone | Quest giver | What your bags do when this window opens and closes. Closing only closes bags it opened. |
| `sortDirection` | dropdown | `"LEFT"` | `"LEFT"` Left to right, `"RIGHT"` Right to left | Sort direction | The way Sort packs items across your bags. |
| `sortBottom` | toggle | `false` | `true` or `false` | Sort to bottom | Grids show empty slots first, so your items sit at the bottom in their order. |

## Chat

Saved as `KstyleUIDB.profiles[<profile>].Chat.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `framing` | dropdown | `"card"` | `"card"` Framed card, `"bare"` Text on a soft shadow | Framing | A card with tabs, or text on a soft shadow with tabs on hover. |
| `panelOpacity` | slider | `0.75` | 0 to 1, step 0.05 | Glass opacity | How solid the glass behind the chat looks. The text stays fully visible. |
| `shadow` | toggle | `true` | `true` or `false` | Panel shadow | Draws a soft shadow around the chat panel. |
| `copyButton` | toggle | `true` | `true` or `false` | Copy button | A small copy glyph beside the plus in the tab row. A tab's right-click menu can copy too. |
| `editBox` | dropdown | `"typing"` | `"typing"` Only while typing, `"always"` Always shown | Edit box | Show the box you type in only while you type, or keep the game's resting box under the messages. |
| `buttons` | toggle | `false` | `true` or `false` | Chat buttons | Shows the game's chat menu, channel buttons and friends button beside the chat. |
| `sideHover` | toggle | `false` | `true` or `false` | Chat buttons on hover | Shows the chat buttons only while the pointer is over the chat. |
| `sideRight` | toggle | `false` | `true` or `false` | Chat buttons on the right | Puts the chat buttons on the right side of the card. |
| `sideWidth` | slider | `35` | 32 to 100, step 1 | Chat button room | The room the card keeps for the chat buttons, and their column's width, in units. |
| `sideStyle` | dropdown | `"card"` | `"card"` In the card, `"glass"` Own glass beside the card, `"bare"` Beside the card, no glass | Chat button backing | In the card, on their own glass beside it, or beside it with no glass. |
| `sideGap` | slider | `8` | 0 to 30, step 1 | Chat button gap | The gap between the card and the chat buttons beside it, in units. |
| `sideIcons.menu` | toggle | `true` | `true` or `false` | Chat menu button | Shows this button among the chat buttons. |
| `sideIcons.channels` | toggle | `true` | `true` or `false` | Channels button | Shows this button among the chat buttons. |
| `sideIcons.voice` | toggle | `true` | `true` or `false` | Voice buttons | Shows this button among the chat buttons. |
| `sideIcons.friends` | toggle | `true` | `true` or `false` | Friends button | Shows this button among the chat buttons. |
| `sideOrder` | dropdown | `"channels,voice,menu"` | `"channels,voice,menu"` Channels, Voice, Menu, `"channels,menu,voice"` Channels, Menu, Voice, `"voice,channels,menu"` Voice, Channels, Menu, `"voice,menu,channels"` Voice, Menu, Channels, `"menu,channels,voice"` Menu, Channels, Voice, `"menu,voice,channels"` Menu, Voice, Channels | Chat button order | The order of the buttons down the column. The last one sits at the foot. |
| `sideScale` | slider | `1` | 0.5 to 2, step 0.05 | Chat button size | Scales the chat buttons. |
| `sideSpacing` | slider | `2` | 0 to 30, step 1 | Chat button spacing | The gap between stacked chat buttons, in units. |
| `sideFree` | toggle | `false` | `true` or `false` | Move chat buttons freely | Shift-drag a chat button anywhere, out of combat. Off returns every button to the column. |
| `sideScroll` | toggle | `false` | `true` or `false` | Scroll button with the chat buttons | Moves the jump-to-bottom button from the card's corner to the foot of the chat buttons. |
| `inputOnTop` | toggle | `false` | `true` or `false` | Input on top | Place the typing box above chat messages, below the tabs. |
| `editHeight` | slider | `22` | 16 to 30, step 1 | Edit box tile height | The height of the tile drawn behind the text you type, in units. |
| `lockSize` | toggle | `false` | `true` or `false` | Lock chat size | Hides the size grip on docked chat windows, so the chat resizes only in Layout Mode. |
| `idleFade` | toggle | `false` | `true` or `false` | Fade when idle | The whole chat fades after a quiet spell. Hovering, typing or new player chat brings it back. |
| `idleDelay` | slider | `15` | 5 to 60, step 1 | Idle after | Seconds without new chat, hovering or typing before the chat fades. |
| `idleStrength` | slider | `0.4` | 0.05 to 1, step 0.05 | Idle fade strength | How far the idle chat fades. 1 hides it until it wakes. |
| `idleWake.emotes` | toggle | `false` | `true` or `false` | Wake on emotes | Player chat and whispers always wake the chat; these lines wake it too. |
| `idleWake.skills` | toggle | `false` | `true` or `false` | Wake on skill-ups and experience | Player chat and whispers always wake the chat; these lines wake it too. |
| `idleWake.reputation` | toggle | `false` | `true` or `false` | Wake on reputation and honour | Player chat and whispers always wake the chat; these lines wake it too. |
| `idleWake.loot` | toggle | `false` | `true` or `false` | Wake on loot and money | Player chat and whispers always wake the chat; these lines wake it too. |
| `idleWake.system` | toggle | `false` | `true` or `false` | Wake on system messages | Player chat and whispers always wake the chat; these lines wake it too. |
| `idleWake.achievements` | toggle | `false` | `true` or `false` | Wake on achievements | Player chat and whispers always wake the chat; these lines wake it too. |
| `idleWake.npc` | toggle | `false` | `true` or `false` | Wake on NPC speech | Player chat and whispers always wake the chat; these lines wake it too. |
| `font` | font | `""` | one of `""` Interface font, then choice list 2 (end of this file) | Font | The font of chat messages, the loot feed's names and the edit box unless it has its own. |
| `fontSize` | slider | `-1` | 8 to 24, step 1; the default -1 means automatic, which the window shows as 12 | Text size | The size of chat messages, and of the edit box unless it has its own. |
| `editFont` | font | `"messages"` | one of `"messages"` Message font, then choice list 3 (end of this file) | Edit box font | The font of the text you type. The default is the message font. |
| `editFontSize` | slider | `-1` | 8 to 24, step 1; the default -1 means automatic, which the window shows as 12 | Edit box text size | The size of the text you type. The default is the message size. |
| `lineSpacing` | slider | `-1` | 0 to 10, step 0.5; the default -1 means automatic, which the window shows as 6.5 | Line spacing | Extra space between chat lines, in units. |
| `fontOutline` | dropdown | `"none"` | `"none"` None, soft shadow, `"OUTLINE"` Thin, `"THICKOUTLINE"` Thick | Outline | An outline instead of the soft shadow, for busy backgrounds. |
| `fade` | toggle | `true` | `true` or `false` | Fade old messages | Old lines fade out when nothing new arrives. Scroll or hover to see them. |
| `fadeTime` | slider | `120` | 10 to 600, step 10 | Fade after | Seconds a line stays before it fades. |
| `history` | toggle | `true` | `true` or `false` | Keep chat across sessions | Each window's last lines come back after a reload or relog. Turning this off forgets them. |
| `historyLines` | slider | `100` | 10 to 500, step 10 | Lines kept per window | How many of each window's newest lines come back. The combat log is never kept. |
| `tabStyle` | dropdown | `"underline"` | `"plain"` Gold text, `"underline"` Gilt underline, `"filled"` Filled tile, `"minimal"` Bright text only | Tab style | How the selected tab stands out. |
| `tabCase` | dropdown | `"upper"` | `"upper"` Capitals, `"normal"` As typed | Tab names | Shows tab names in capitals or as you typed them. |
| `tabFontSize` | slider | `12` | 8 to 16, step 1 | Tab text size | The size of the tab names. The default is the caps size. |
| `tabFont` | font | `""` | one of `""` Caps face, then choice list 2 (end of this file) | Tab font | The font of the tab names. The default is the caps face. |
| `tabHeight` | slider | `34` | 24 to 48, step 1 | Tab row height | The height of the tab row above the messages, in units. |
| `tabsAbove` | toggle | `false` | `true` or `false` | Tabs above the card | The card starts below the tab row, so the tabs sit above it. |
| `tabSpacing` | slider | `13.5` | 4 to 30, step 0.5 | Tab spacing | The space after each tab name, in units. |
| `tabPadding` | slider | `6` | 0 to 12, step 0.5 | Tile padding | How far the selected tab's tile reaches past its name, up to half the tab spacing. |
| `tabOpacity` | slider | `1` | 0 to 1, step 0.05 | Tile opacity | How solid the selected tab's tile looks. |
| `tabEdge` | dropdown | `"accent"` | `"accent"` Accent colour, `"panel"` Card edge | Tile edge | The selected tab's tile edge in the accent colour, or matching the chat card's edge. |
| `accentSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent colour | Colours links and the chat's highlights with your class colour or a colour you pick. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The colour the chat uses when the accent is set to a custom colour. |
| `timestamp` | dropdown | `"none"` | `"none"` None, `"%H:%M"` 24-hour, 14:31, `"%H:%M:%S"` 24-hour with seconds, 14:31:05, `"%I:%M %p"` 12-hour, 02:31 PM, `"%I:%M:%S %p"` 12-hour with seconds, 02:31:05 PM, `"%I:%M"` 12-hour, 02:31, `"%I:%M:%S"` 12-hour with seconds, 02:31:05 | Timestamp format | Off by default. A format stamps player lines and the system lines the game leaves bare. |
| `timestampColor` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Timestamp colour | The colour of the time in front of each line. |
| `channels` | dropdown | `"short"` | `"short"` Short, `"full"` As the game shows them | Channel names | Shortens [Guild] to [G] and [1. General - Zone] to [1. General]. |
| `numbers` | dropdown | `"name"` | `"name"` [1. General], `"number"` [1] | Numbered channels | Shows numbered channels by number and name, or by number only. |
| `abbr.guild` | text | `"G"` | text, up to 6 letters | Guild | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.officer` | text | `"O"` | text, up to 6 letters | Officer | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.party` | text | `"P"` | text, up to 6 letters | Party | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.partyLeader` | text | `"PL"` | text, up to 6 letters | Party leader | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.raid` | text | `"R"` | text, up to 6 letters | Raid | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.raidLeader` | text | `"RL"` | text, up to 6 letters | Raid leader | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.raidWarning` | text | `"RW"` | text, up to 6 letters | Raid warning | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.instance` | text | `"I"` | text, up to 6 letters | Instance | The short name for this channel. Leave it empty to hide the channel. |
| `abbr.instanceLeader` | text | `"IL"` | text, up to 6 letters | Instance leader | The short name for this channel. Leave it empty to hide the channel. |
| `classNames` | toggle | `true` | `true` or `false` | Class-coloured names | Colours each player's name in chat with their class colour. |
| `classMentions` | toggle | `false` | `true` or `false` | Class-coloured names in messages | Colours your group's names inside say, yell, party, raid and instance messages. |
| `urls` | toggle | `true` | `true` or `false` | Clickable links | Turns web addresses into links. Click one to copy it. |
| `linkTooltips` | toggle | `false` | `true` or `false` | Link tooltips on hover | Shows an item, spell or quest tooltip while the pointer is over its link in chat. |

## CombatText

Saved as `KstyleUIDB.profiles[<profile>].CombatText.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `blizzardSelf` | dropdown | `"hide"` | `"hide"` Hide, `"keep"` Keep | Blizzard's text over you | Hide turns off the game's scrolling combat text over your character while this module is on. |
| `blizzardTargets` | dropdown | `"hide"` | `"hide"` Hide, `"keep"` Keep | Blizzard's numbers over targets | The game's numbers over targets show only your own hits. Hide turns them off. |
| `worldFont` | toggle | `true` | `true` or `false` | KstyleUI font for world numbers | Log out to the character screen and back in to apply this font; /reload is not enough. |
| `worldFace` | font | `""` | one of choice list 3 (end of this file) | World number font | Log out to the character screen and back in to apply this font; /reload is not enough. |
| `calmNumbers` | toggle | `true` | `true` or `false` | Calmer combat numbers | Five lanes, brief fades and combined nearby hits. Secret amounts always stay separate. |
| `clearLanes` | toggle | `true` | `true` or `false` | Keep combat text clear | In Medallions, places your numbers above the cast bars and target numbers above the debuffs. |
| `clearLanesFrames` | toggle | `false` | `true` or `false` | Keep combat text clear | Starts numbers on the target frame above it, so they never cover its name, health or cast bar. |
| `style` | dropdown | `"rise"` | `"rise"` Rise, `"arc"` Arc, `"pop"` Pop | Animation | Numbers rise straight up, arc to one side, or pop in and drift. |
| `direction` | dropdown | `"up"` | `"up"` Upward, `"down"` Downward | Scroll direction | Move combat text upward or downward. |
| `damage` | toggle | `true` | `true` or `false` | Damage | Shows the damage you take. |
| `heals` | toggle | `true` | `true` or `false` | Heals | Shows the healing you receive, with a plus sign. |
| `misses` | toggle | `true` | `true` or `false` | Misses and absorbs | Shows words such as Dodge, Parry, Absorb and Immune. |
| `power` | toggle | `false` | `true` or `false` | Power gains | Shows the mana, rage, energy and other power you gain, with a plus sign. |
| `format` | dropdown | `"short"` | `"short"` Short, such as 12.3K, `"full"` Full, such as 12,345 | Number format | Short numbers such as 12.3K, or full numbers such as 12,345. |
| `duration` | slider | `1.2` | 0.6 to 3, step 0.1 | Duration | How long each number stays on screen, in seconds. |
| `durationMedallions` | slider | `0.9` | 0.6 to 3, step 0.1 | Duration | How long each number stays on screen, in seconds. |
| `maxPerFrame` | slider | `4` | 1 to 8, step 1 | Numbers at once | The most numbers one place shows at a time; the oldest makes way. |
| `maxPerFrameMedallions` | slider | `6` | 1 to 8, step 1 | Numbers at once | The most numbers one place shows at a time; the oldest makes way. |
| `font` | font | `""` | one of choice list 3 (end of this file) | Font | The typeface of the numbers. |
| `size` | slider | `18` | 8 to 40, step 1 | Size | The text size of the numbers. |
| `sizeMedallions` | slider | `20` | 8 to 40, step 1 | Size | The text size of the numbers. |
| `outline` | dropdown | `"OUTLINE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or a thin or thick outline that reads well over the game world. |
| `shadow` | dropdown | `"style"` | `"style"` Current style, `"show"` Show, `"hide"` Hide | Text shadow | Keep the current outline's shadow, or show or hide it explicitly. |
| `colorMode` | dropdown | `"single"` | `"school"` By spell school, `"single"` One colour | Damage colour | Colour damage by its spell school, or use one colour for all damage. |
| `damageColor` | color | `{ r = 1, g = 1, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Damage | The colour of damage when it does not follow the school, or the school is hidden. |
| `damageColorMedallions` | color | `{ r = 1, g = 0.8235, b = 0.2471 }` | a colour { r, g, b }, each 0 to 1 | Damage | The colour of damage when it does not follow the school, or the school is hidden. |
| `healColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Heals | The colour of healing numbers. |
| `missColor` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Misses | The colour of words such as Dodge and Absorb. |
| `powerColor` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Power gains | The colour of power gains. |
| `critScale` | slider | `1.6` | 1 to 2, step 0.05 | Critical size | How much larger critical hits and heals appear; 1 turns the emphasis off. |
| `critScaleMedallions` | slider | `1.4` | 1 to 2, step 0.05 | Critical size | How much larger critical hits and heals appear; 1 turns the emphasis off. |
| `critColor` | toggle | `true` | `true` or `false` | Colour critical hits | Draws critical damage in its own colour. |
| `critTint` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Critical colour | The colour of critical damage. |
| `critTintMedallions` | color | `{ r = 1, g = 0.9451, b = 0.6588 }` | a colour { r, g, b }, each 0 to 1 | Critical colour | The colour of critical damage. |
| `units.player` | toggle | `true` | `true` or `false` | You | Shows the damage and healing you take. |
| `playerPlacement` | dropdown | `"field"` | `"field"` Above your character, `"frame"` On your player frame | Your numbers | In their own field above your character, or on your KstyleUI player frame. |
| `fieldDistance` | slider | `48` | 8 to 120, step 4 | Travel above you | How far your numbers move in their field above your character, up to the field's height. |
| `fieldDistanceMedallions` | slider | `40` | 8 to 120, step 4 | Travel above you | How far your numbers move in their field above your character, up to the field's height. |
| `units.target` | toggle | `true` | `true` or `false` | Target frame | Shows numbers on your KstyleUI target frame. |
| `units.targettarget` | toggle | `false` | `true` or `false` | Target of target | Shows numbers on your KstyleUI target-of-target frame. |
| `units.focus` | toggle | `true` | `true` or `false` | Focus frame | Shows numbers on your KstyleUI focus frame. |
| `units.focustarget` | toggle | `false` | `true` or `false` | Focus target | Shows numbers on your KstyleUI focus-target frame. |
| `units.pet` | toggle | `true` | `true` or `false` | Pet frame | Shows numbers on your KstyleUI pet frame. |
| `units.boss` | toggle | `true` | `true` or `false` | Boss frames | Shows numbers on KstyleUI boss frames. |
| `units.party` | toggle | `true` | `true` or `false` | Party frames | Shows numbers on KstyleUI party frames. |
| `units.raid` | toggle | `false` | `true` or `false` | Raid frames | Shows numbers on KstyleUI raid frames. |
| `units.nameplate` | toggle | `false` | `true` or `false` | Nameplates | Every hit a nameplate's unit takes, from any player. Needs KstyleUI's Nameplates. |
| `framePoint` | dropdown | `"CENTER"` | `"CENTER"` Centre of the frame, `"TOP"` Above the frame | Start point | Numbers on frames start at the frame's centre, or just above it. |
| `distance` | slider | `40` | 8 to 120, step 4 | Travel on frames | How far numbers move on unit, group and nameplate frames. |
| `groupSize` | slider | `14` | 8 to 40, step 1 | Size on group frames | The text size of numbers on party and raid frames. |
| `combat` | toggle | `false` | `true` or `false` | Show combat enter and leave | Show a short message when you enter or leave combat. |
| `combatColor` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Combat message colour | The colour of enter and leave combat messages. |

## Cooldowns

Saved as `KstyleUIDB.profiles[<profile>].Cooldowns.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `attached` | toggle | `true` | `true` or `false` | Attach cooldowns to the HUD | Keep rows by the HUD. Turn off for the previous placement. Custom positions are kept. |
| `quietCooldown` | toggle | `true` | `true` or `false` | Quieter cooldowns | Removes the bright edge from the global cooldown and keeps cooling icons readable. |
| `readableCountdown` | toggle | `true` | `true` or `false` | Readable countdowns | Uses the same bare seconds and minute labels as action buttons. |
| `medallionsIcons` | toggle | `true` | `true` or `false` | Match Medallions sockets | In Medallions, shows cooldowns as round crest medals on rails and tracked buffs in a metal frame. |
| `path` | dropdown | `"auto"` | `"auto"` Automatic, `"mirror"` KstyleUI icons, `"reskin"` Restyle Blizzard's | Display | Automatic uses KstyleUI icons where the game allows it in combat. |
| `accent` | dropdown | `"quiet"` | `"quiet"` Quiet, `"class"` Class colour, `"custom"` Custom colour | Accent | Keep hairlines quiet, or use your class colour or a colour you pick. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The colour of glows and hairlines when the accent is custom. |
| `tooltips` | toggle | `true` | `true` or `false` | Tooltips | Show a spell's tooltip when the pointer is over its icon. |
| `iceLance` | toggle | `true` | `true` or `false` | Ice Lance for Fire Blast | Shows Ice Lance in Fire Blast's place once you have its talent. They share one cooldown. |
| `glowsInCombat` | toggle | `false` | `true` or `false` | Glows only in combat | Hide the ready and proc glows of cooldown icons out of combat. |
| `textAboveGlow` | toggle | `false` | `true` or `false` | Numbers above glows | Draw countdowns and counts over the proc glow. |
| `timerFont` | dropdown | `"kit"` | one of `"kit"` KstyleUI font, then choice list 2 (end of this file) | Timer font | The font of the countdown numbers. |
| `timerOutline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"none"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Timer outline | A soft shadow, or an outline for busy backgrounds. |
| `countFont` | dropdown | `"kit"` | one of `"kit"` KstyleUI font, then choice list 2 (end of this file) | Count font | The font of charge and stack counts. |
| `countOutline` | dropdown | `"none"` | `"INHERIT"` Use readability setting, `"none"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Count outline | A soft shadow, or an outline for busy backgrounds. |
| `nameFont` | dropdown | `"kit"` | one of `"kit"` KstyleUI font, then choice list 2 (end of this file) | Name font | The font of the names on buff bars. |
| `nameOutline` | dropdown | `"none"` | `"INHERIT"` Use readability setting, `"none"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name outline | A soft shadow, or an outline for busy backgrounds. |
| `essential.size` | slider | `36.7` | 16 to 64, step 0.1 | Icon size | The width and height of each icon. |
| `essential.iconZoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Icon zoom | How much of the icon's edge is cropped. |
| `essential.spacing` | slider | `4.6` | 0 to 12, step 0.1 | Spacing | The gap between icons. |
| `essential.columns` | slider | `0` | 1 to 12, step 1; the default 0 means automatic, which the window shows as 6 | Icons per row | How many icons fit on one row. |
| `essential.rows` | slider | `0` | 1 to 4, step 1; the default 0 means automatic, which the window shows as 2 | Rows | How many rows the group may use. |
| `essential.growth` | dropdown | `"center"` | `"center"` Centred, `"right"` Left to right, `"left"` Right to left, `"rightAligned"` Left to right, aligned right | Growth | Where a short row starts. |
| `essential.wrap` | dropdown | `"auto"` | `"auto"` Automatic, `"down"` New rows below, `"up"` New rows above | Wrap | Whether extra rows go below or above the first. |
| `essential.centreGap` | slider | `0` | 0 to 400, step 1 | Centre gap | Splits the row into halves this far apart, overriding Growth and row sizes; 0 keeps one row. |
| `essential.timer` | toggle | `true` | `true` or `false` | Timers | Show the seconds left on each icon. |
| `essential.swipe` | toggle | `true` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `essential.showCount` | toggle | `true` | `true` or `false` | Show charges and stacks | Show charge or application counts on this group. |
| `essential.timerSize` | slider | `16.5` | 6 to 32, step 0.5 | Timer size | The size of the countdown numbers. |
| `essential.countSize` | slider | `10` | 6 to 24, step 1 | Count size | The size of the charge or stack count. |
| `essential.timerPosition` | dropdown | `""` | `""` Current style, `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Timer position | Where the countdown sits on each icon. |
| `essential.timerX` | slider | `0` | -50 to 50, step 1 | Timer horizontal offset | Moves the countdown left or right. |
| `essential.timerY` | slider | `0` | -50 to 50, step 1 | Timer vertical offset | Moves the countdown down or up. |
| `essential.countX` | slider | `0` | -50 to 50, step 1 | Count horizontal offset | Moves the charge or stack count left or right. |
| `essential.countY` | slider | `0` | -50 to 50, step 1 | Count vertical offset | Moves the charge or stack count down or up. |
| `essential.vertical` | toggle | `false` | `true` or `false` | Vertical | Fill each column first. Attached rows keep their size; a detached or moved row stands upright. |
| `essential.numbersOnly` | toggle | `false` | `true` or `false` | Numbers only | Show only the countdown, in an empty socket. |
| `essential.baseCount` | slider | `0` | 0 to 12, step 1 | Base row icons | With two rows, how many icons the first row holds; 0 keeps Icons per row. |
| `essential.baseSize` | slider | `0` | -20 to 20, step 1 | Base row size | With two rows, makes the first row's icons this much larger or smaller. |
| `essential.secondSize` | slider | `0` | -20 to 20, step 1 | Second row size | With two rows, makes the second row's icons this much larger or smaller. |
| `essential.hideZero` | toggle | `false` | `true` or `false` | Hide 0 charges | Hide the charge count while no charge is left. |
| `essential.countOnly` | toggle | `false` | `true` or `false` | Counts only | Show only the charge or stack count, in an empty socket. |
| `essential.overflow` | toggle | `false` | `true` or `false` | Overflow to the other row | Cooldowns past this row's grid join the other cooldown row. |
| `essential.itemCount` | toggle | `true` | `true` or `false` | Item counts | Show how many potions or healthstones you carry. |
| `essential.hideMissing` | toggle | `false` | `true` or `false` | Hide missing items | Hide a potion or healthstone while you carry none. |
| `essential.trinkets` | toggle | `false` | `true` or `false` | All trinkets | Also show equipped trinkets that have no use effect. |
| `essential.itemQuality` | toggle | `false` | `true` or `false` | Item quality | Show the crafted quality of potions, healthstones and trinkets as pips. |
| `essential.keybind` | toggle | `false` | `true` or `false` | Show keybind | Show the key each spell is bound to on your action bars. |
| `essential.keybindX` | slider | `0` | -50 to 50, step 1 | Keybind horizontal offset | Moves the keybind left or right. |
| `essential.keybindY` | slider | `0` | -50 to 50, step 1 | Keybind vertical offset | Moves the keybind down or up. |
| `essential.pressMirror` | toggle | `false` | `true` or `false` | Mirror key presses | Show a KstyleUI action button's press on its spell's icon. |
| `essential.gcd` | toggle | `false` | `true` or `false` | Global cooldown | Sweep every icon during the global cooldown. |
| `essential.debuffTimers` | toggle | `true` | `true` or `false` | Debuff timers | While a spell is not cooling, show the time left on your own debuff from it on your target. |
| `essential.edge` | toggle | `true` | `true` or `false` | Cooldown edge | Show the bright line that sweeps around a cooling icon. |
| `essential.desaturate` | toggle | `false` | `true` or `false` | Grey while cooling | Show an icon in grey while its spell is on cooldown. |
| `essential.usable` | toggle | `true` | `true` or `false` | Dim unusable | Dim an icon while you cannot cast its spell. |
| `essential.readyGlow` | toggle | `false` | `true` or `false` | Ready glow | A soft accent glow around a spell that is ready. |
| `essential.procGlow` | toggle | `true` | `true` or `false` | Proc glow | Pulse an icon while the game highlights its spell. |
| `utility.size` | slider | `38` | 16 to 64, step 0.1 | Icon size | The width and height of each icon. |
| `utility.iconZoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Icon zoom | How much of the icon's edge is cropped. |
| `utility.spacing` | slider | `3` | 0 to 12, step 0.1 | Spacing | The gap between icons. |
| `utility.columns` | slider | `0` | 1 to 12, step 1; the default 0 means automatic, which the window shows as 6 | Icons per row | How many icons fit on one row. |
| `utility.rows` | slider | `0` | 1 to 4, step 1; the default 0 means automatic, which the window shows as 2 | Rows | How many rows the group may use. |
| `utility.growth` | dropdown | `"center"` | `"center"` Centred, `"right"` Left to right, `"left"` Right to left, `"rightAligned"` Left to right, aligned right | Growth | Where a short row starts. |
| `utility.wrap` | dropdown | `"auto"` | `"auto"` Automatic, `"down"` New rows below, `"up"` New rows above | Wrap | Whether extra rows go below or above the first. |
| `utility.onlyCooling` | toggle | `false` | `true` or `false` | Only while cooling | Shows a spell only while it cools or recharges; the rest take no place. |
| `utility.frame` | toggle | `false` | `true` or `false` | Tray frame | In Medallions, draws a forged tray with winged statues behind this row. Off removes all of it. |
| `utility.statues` | toggle | `true` | `true` or `false` | Tray statues | The winged statues at the tray's ends. Off keeps the tray without them. |
| `utility.timer` | toggle | `true` | `true` or `false` | Timers | Show the seconds left on each icon. |
| `utility.swipe` | toggle | `true` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `utility.showCount` | toggle | `true` | `true` or `false` | Show charges and stacks | Show charge or application counts on this group. |
| `utility.timerSize` | slider | `11` | 6 to 32, step 1 | Timer size | The size of the countdown numbers. |
| `utility.countSize` | slider | `11` | 6 to 24, step 1 | Count size | The size of the charge or stack count. |
| `utility.timerPosition` | dropdown | `""` | `""` Current style, `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Timer position | Where the countdown sits on each icon. |
| `utility.timerX` | slider | `0` | -50 to 50, step 1 | Timer horizontal offset | Moves the countdown left or right. |
| `utility.timerY` | slider | `0` | -50 to 50, step 1 | Timer vertical offset | Moves the countdown down or up. |
| `utility.countX` | slider | `0` | -50 to 50, step 1 | Count horizontal offset | Moves the charge or stack count left or right. |
| `utility.countY` | slider | `0` | -50 to 50, step 1 | Count vertical offset | Moves the charge or stack count down or up. |
| `utility.vertical` | toggle | `false` | `true` or `false` | Vertical | Fill each column first. Attached rows keep their size; a detached or moved row stands upright. |
| `utility.numbersOnly` | toggle | `false` | `true` or `false` | Numbers only | Show only the countdown, in an empty socket. |
| `utility.baseCount` | slider | `0` | 0 to 12, step 1 | Base row icons | With two rows, how many icons the first row holds; 0 keeps Icons per row. |
| `utility.baseSize` | slider | `0` | -20 to 20, step 1 | Base row size | With two rows, makes the first row's icons this much larger or smaller. |
| `utility.secondSize` | slider | `0` | -20 to 20, step 1 | Second row size | With two rows, makes the second row's icons this much larger or smaller. |
| `utility.hideZero` | toggle | `false` | `true` or `false` | Hide 0 charges | Hide the charge count while no charge is left. |
| `utility.countOnly` | toggle | `false` | `true` or `false` | Counts only | Show only the charge or stack count, in an empty socket. |
| `utility.overflow` | toggle | `false` | `true` or `false` | Overflow to the other row | Cooldowns past this row's grid join the other cooldown row. |
| `utility.itemCount` | toggle | `true` | `true` or `false` | Item counts | Show how many potions or healthstones you carry. |
| `utility.hideMissing` | toggle | `false` | `true` or `false` | Hide missing items | Hide a potion or healthstone while you carry none. |
| `utility.trinkets` | toggle | `false` | `true` or `false` | All trinkets | Also show equipped trinkets that have no use effect. |
| `utility.itemQuality` | toggle | `false` | `true` or `false` | Item quality | Show the crafted quality of potions, healthstones and trinkets as pips. |
| `utility.keybind` | toggle | `false` | `true` or `false` | Show keybind | Show the key each spell is bound to on your action bars. |
| `utility.keybindX` | slider | `0` | -50 to 50, step 1 | Keybind horizontal offset | Moves the keybind left or right. |
| `utility.keybindY` | slider | `0` | -50 to 50, step 1 | Keybind vertical offset | Moves the keybind down or up. |
| `utility.pressMirror` | toggle | `false` | `true` or `false` | Mirror key presses | Show a KstyleUI action button's press on its spell's icon. |
| `utility.gcd` | toggle | `false` | `true` or `false` | Global cooldown | Sweep every icon during the global cooldown. |
| `utility.debuffTimers` | toggle | `true` | `true` or `false` | Debuff timers | While a spell is not cooling, show the time left on your own debuff from it on your target. |
| `utility.edge` | toggle | `true` | `true` or `false` | Cooldown edge | Show the bright line that sweeps around a cooling icon. |
| `utility.desaturate` | toggle | `false` | `true` or `false` | Grey while cooling | Show an icon in grey while its spell is on cooldown. |
| `utility.usable` | toggle | `true` | `true` or `false` | Dim unusable | Dim an icon while you cannot cast its spell. |
| `utility.readyGlow` | toggle | `false` | `true` or `false` | Ready glow | A soft accent glow around a spell that is ready. |
| `utility.procGlow` | toggle | `true` | `true` or `false` | Proc glow | Pulse an icon while the game highlights its spell. |
| `buffs.size` | slider | `27.6` | 16 to 64, step 0.1 | Icon size | The width and height of each icon. |
| `buffs.iconZoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Icon zoom | How much of the icon's edge is cropped. |
| `buffs.spacing` | slider | `3.4` | 0 to 12, step 0.1 | Spacing | The gap between icons. |
| `buffs.columns` | slider | `6` | 1 to 12, step 1 | Icons per row | How many icons fit on one row. Point at the +N chip beside it to list the rest. |
| `buffs.rows` | slider | `1` | 1 to 4, step 1 | Rows | How many rows the group may use. |
| `buffs.growth` | dropdown | `"rightAligned"` | `"center"` Centred, `"right"` Left to right, `"left"` Right to left, `"rightAligned"` Left to right, aligned right | Growth | Where a short row starts. |
| `buffs.wrap` | dropdown | `"up"` | `"auto"` Automatic, `"down"` New rows below, `"up"` New rows above | Wrap | Whether extra rows go below or above the first. |
| `buffs.timer` | toggle | `true` | `true` or `false` | Timers | Show the seconds left on each icon. |
| `buffs.swipe` | toggle | `true` | `true` or `false` | Duration swipe | Show the shaded duration sweep on each icon. |
| `buffs.showCount` | toggle | `true` | `true` or `false` | Show charges and stacks | Show charge or application counts on this group. |
| `buffs.timerSize` | slider | `9` | 6 to 32, step 1 | Timer size | The size of the countdown numbers. |
| `buffs.countSize` | slider | `9` | 6 to 24, step 1 | Count size | The size of the charge or stack count. |
| `buffs.timerPosition` | dropdown | `""` | `""` Current style, `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Timer position | Where the countdown sits on each icon. |
| `buffs.timerX` | slider | `0` | -50 to 50, step 1 | Timer horizontal offset | Moves the countdown left or right. |
| `buffs.timerY` | slider | `0` | -50 to 50, step 1 | Timer vertical offset | Moves the countdown down or up. |
| `buffs.countX` | slider | `0` | -50 to 50, step 1 | Count horizontal offset | Moves the charge or stack count left or right. |
| `buffs.countY` | slider | `0` | -50 to 50, step 1 | Count vertical offset | Moves the charge or stack count down or up. |
| `buffs.vertical` | toggle | `false` | `true` or `false` | Vertical | Fill each column first. Attached rows keep their size; a detached or moved row stands upright. |
| `buffs.numbersOnly` | toggle | `false` | `true` or `false` | Numbers only | Show only the countdown, in an empty socket. |
| `buffs.baseCount` | slider | `0` | 0 to 12, step 1 | Base row icons | With two rows, how many icons the first row holds; 0 keeps Icons per row. |
| `buffs.baseSize` | slider | `0` | -20 to 20, step 1 | Base row size | With two rows, makes the first row's icons this much larger or smaller. |
| `buffs.secondSize` | slider | `0` | -20 to 20, step 1 | Second row size | With two rows, makes the second row's icons this much larger or smaller. |
| `buffs.inactive` | toggle | `false` | `true` or `false` | Show inactive | Keep a dimmed icon while the buff is off you. Active buffs come first. |
| `buffs.inactiveShade` | dropdown | `""` | `""` Current style, `"grey"` Grey, `"colour"` Full colour | Inactive buffs | Grey an inactive buff, keep it in colour, or keep the current style. |
| `buffs.keepPlace` | toggle | `false` | `true` or `false` | Keep buffs in place | Each buff keeps its own slot, leaving a gap while it is off you. |
| `bars.width` | slider | `243` | 80 to 400, step 1 | Bar width | The width of each bar, icon included. |
| `bars.spacing` | slider | `3` | 0 to 12, step 1 | Spacing | The gap between bars. |
| `bars.count` | slider | `2` | 1 to 12, step 1 | Bars | How many bars show. Point at the +N more bar above them to list the rest. |
| `bars.growth` | dropdown | `"down"` | `"up"` Upward, `"down"` Downward | Growth | Whether new bars stack upward or downward. |
| `bars.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `bars.colorSource` | dropdown | `"class"` | `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `bars.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `bars.height` | slider | `12` | 8 to 40, step 1 | Bar height | The height of each bar, in interface units. |
| `bars.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Horizontal, `"VERTICAL"` Vertical | Orientation | Whether the fill runs across or up the bar. |
| `bars.line` | toggle | `false` | `true` or `false` | Thin-line bars | Across bars tall enough become 2-unit lines with the name and time under them, like cast bars. |
| `bars.reverse` | toggle | `false` | `true` or `false` | Reverse fill | Drain the fill from the other end. |
| `bars.icon` | toggle | `true` | `true` or `false` | Icon | Show the buff's icon at the start of the bar. |
| `bars.iconZoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Icon zoom | How much of the icon's edge is cropped. |
| `bars.name` | toggle | `true` | `true` or `false` | Name | Show the buff's name on the bar. |
| `bars.timer` | toggle | `true` | `true` or `false` | Timer | Show the seconds left on the bar. |
| `bars.showCount` | toggle | `true` | `true` or `false` | Show stack counts | Show the number of applications on aura icons. |
| `bars.inactive` | toggle | `false` | `true` or `false` | Show inactive | Keep an empty bar while the buff is off you. Active bars come first. |
| `bars.fillOpacity` | slider | `0.15` | 0 to 1, step 0.05 | Fill opacity | How strong the bar's coloured fill appears. |
| `bars.nameSize` | slider | `11` | 6 to 24, step 1 | Name size | The size of the buff's name. |
| `bars.timerSize` | slider | `11` | 6 to 24, step 1 | Timer size | The size of the seconds left. |
| `bars.countSize` | slider | `9` | 6 to 24, step 1 | Count size | The size of the stack count. |
| `bars.fillUp` | toggle | `false` | `true` or `false` | Fill up | Fill the bar as the buff runs instead of draining it. |
| `bars.smooth` | toggle | `false` | `true` or `false` | Smooth bars | Ease the fill to a new value instead of snapping. |
| `bars.spark` | toggle | `false` | `true` or `false` | Spark | Show a bright spark at the end of the fill. |
| `bars.nameWrap` | toggle | `false` | `true` or `false` | Wrap names | Let a long name use a second line when the bar is tall enough. |
| `bars.decimals` | toggle | `false` | `true` or `false` | Tenths | Show tenths of a second below the threshold. |
| `bars.decimalBelow` | slider | `3` | 1 to 60, step 1 | Tenths threshold | Below this many seconds, the timer shows tenths. |
| `bars.cdSmooth` | toggle | `false` | `true` or `false` | Smooth cooldown bars | Ease cooldown bars to a new value instead of snapping. |
| `bars.hashLines` | toggle | `false` | `true` or `false` | Charge hash lines | Split a cooldown bar into one section per charge; the timer shows the next charge. |
| `bars.lineWidth` | slider | `1` | 1 to 10, step 1 | Line width | The width of the charge lines, in pixels. |
| `bars.lineColor` | color | `{ r = 0, g = 0, b = 0 }` | a colour { r, g, b }, each 0 to 1 | Line colour | The colour of the charge lines. |
| `bars.chargeShade` | toggle | `false` | `true` or `false` | Partial charge shade | Darken the section still recharging the next charge. |
| `bars.shadeAlpha` | slider | `0.5` | 0.05 to 0.95, step 0.05 | Shade darkness | How dark the recharging section is. |
| `rules.group` | text | `""` | text, up to 240 letters | Spells in this group | Tracked bars or cooldowns to show here as bars, in this order, by name or ID. |
| `custom.name` | text | `""` | text, up to 40 letters | Group name | The name Layout Mode and the Elements page show for this group. |
| `custom.count` | slider | `2` | 1 to 12, step 1 | Bars | How many bars show. Point at the +N more bar above them to list the rest. |
| `custom.autoAdd` | toggle | `false` | `true` or `false` | Add new tracked bars | Every tracked bar the game shows joins this group, after the listed spells. |
| `custom.shift` | dropdown | `""` | `""` None, `"up"` Upward, `"down"` Downward | Shift attached elements | While no spell of this group is in your Cooldown Manager, move what is attached to it by one bar. |
| `custom.shiftY` | slider | `0` | -50 to 50, step 1 | Extra shift | Adds to that one-bar move. |
| `rules.hide` | text | `""` | text, up to 240 letters | Hide these | Never show these icons or bars. |
| `rules.shift` | text | `""` | text, up to 240 letters | Close gaps for these | When these hide, the icons after them move up, even with Close gaps off. |
| `rules.missing` | text | `""` | text, up to 240 letters | Show only while missing | Show these tracked buffs only while they are off you, as a reminder. |
| `rules.count` | text | `""` | text, up to 240 letters | Show counts | Show the charge or stack count of these spells, even with the group's counts off. |
| `rules.timerColour` | text | `""` | text, up to 240 letters | Colour countdown | Colour the countdown numbers of these spells. |
| `timerSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Countdown colour | Where the countdown colour comes from. |
| `timerColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom countdown colour | The countdown colour when it is custom. |
| `rules.decimals` | text | `""` | text, up to 240 letters | Tenths below threshold | Show tenths of a second below the threshold, or below a spell's own: Fireball=5. |
| `decimalBelow` | slider | `3` | 1 to 60, step 1 | Tenths threshold | Below this many seconds, listed countdowns show tenths. |
| `rules.activeGlow` | text | `""` | text, up to 240 letters | Glow while active | Glow these tracked buffs while they are on you, in the glow tint. |
| `rules.hideCooling` | text | `""` | text, up to 240 letters | Hide while cooling | Hide these while they are on cooldown. |
| `rules.hideReady` | text | `""` | text, up to 240 letters | Hide while ready | Hide these while ready; a charge spell shows once a charge is spent. |
| `rules.spent` | text | `""` | text, up to 240 letters | Hide until all charges are spent | With Hide while ready, these stay hidden while any charge is left. |
| `rules.hideUnusable` | text | `""` | text, up to 240 letters | Hide until usable | Show these only while ready and usable. Low resources do not hide them. |
| `closeGaps` | toggle | `false` | `true` or `false` | Close gaps | Icons after a hidden one move up to fill its place. |
| `rules.fade` | text | `""` | text, up to 240 letters | Fade while cooling | Lower these icons' opacity while they are on cooldown. |
| `fadeAlpha` | slider | `0.5` | 0 to 1, step 0.05 | Fade opacity | How solid a faded icon stays. |
| `rules.grey` | text | `""` | text, up to 240 letters | Grey these | Grey these cooldowns while cooling and these buffs while off you. |
| `rules.colour` | text | `""` | text, up to 240 letters | Keep these in colour | Keep these cooldowns in colour while cooling and these buffs while off you. |
| `rules.noCount` | text | `""` | text, up to 240 letters | Hide counts | Hide the charge or stack count of these spells. |
| `rules.noCost` | text | `""` | text, up to 240 letters | Ignore resource cost | Keep these in full colour while you lack the resource. |
| `rules.noGcd` | text | `""` | text, up to 240 letters | Ignore the global cooldown | Never sweep these for the global cooldown. |
| `rules.reverse` | text | `""` | text, up to 240 letters | Reverse swipe | Run the cooldown sweep of these spells the other way. |
| `rules.noSwipe` | text | `""` | text, up to 240 letters | Hide swipe | Hide the shaded cooldown sweep of these spells. |
| `rules.noEdge` | text | `""` | text, up to 240 letters | Hide recharge edge | Hide the bright line that sweeps while these spells recharge. |
| `rules.tint` | text | `""` | text, up to 240 letters | Tint swipe | Colour the cooldown sweep of these spells. |
| `tintSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Swipe tint | Where the swipe tint comes from. |
| `tintColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom swipe tint | The swipe tint when it is custom. |
| `rules.glow` | text | `""` | text, up to 240 letters | Glow colour | Colour the ready glow of these spells. |
| `glowSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Glow tint | Where the glow colour comes from. |
| `glowColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom glow colour | The glow colour when it is custom. |
| `rules.range` | text | `""` | text, up to 240 letters | Out of range tint | Tint these while your target is out of their range. |
| `rangeColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Out of range | The tint of a spell whose target is out of range. |
| `rules.names` | text | `""` | text, up to 240 letters | Bar names | Rename tracked buff bars, such as Rapid Fire=Haste. |
| `rules.chargeSwipe` | text | `""` | text, up to 240 letters | Recharge swipe | Shade these icons while a charge recharges. |
| `rules.chargeTimer` | text | `""` | text, up to 240 letters | Recharge countdown | Show the recharge countdown on these icons while charges remain. |
| `rules.threshold` | text | `""` | text, up to 240 letters | Colour below threshold | Colour the countdown of these spells below the threshold seconds. |
| `thresholdBelow` | slider | `5` | 1 to 60, step 1 | Threshold seconds | Below this many seconds, listed countdowns change colour. |
| `thresholdColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Threshold colour | The countdown colour below the threshold. |
| `rules.form` | text | `""` | text, up to 240 letters | Hide outside form | Show these only in a form or stance, named after the spell: Shred=Cat Form. |
| `rules.swing` | text | `""` | text, up to 240 letters | Swing timer | Sweep these icons with your main hand swing, for attacks on your next swing. |
| `rules.swingGlow` | text | `""` | text, up to 240 letters | Glow late in swing | Glow these in the glow tint late in your main hand swing, unless already queued. |
| `swingWindow` | slider | `0.5` | 0.1 to 2, step 0.1 | Seconds before swing | How long before the swing the glow starts. |
| `rules.sound` | text | `""` | text, up to 240 letters | Sound when ready | Play a sound when these spells come off cooldown. |
| `readySound` | dropdown | `""` | `""` None, `"warning"` Raid warning, `"ready"` Ready check | Ready sound | The sound listed spells play when ready. |
| `rules.talent` | text | `""` | text, up to 240 letters | Only with talent | Show these only while you know a talent, named after the spell: Shred=Feral Instinct. |
| `rules.cdBars` | text | `""` | text, up to 240 letters | Cooldown bars | Also show these cooldowns as tracked bars that fill as they recover. |
| `focusSpell` | text | `""` | text, up to 240 letters | Interrupt spell | Your interrupt, by name or ID. Its icon shows on your focus's nameplate. |
| `focusSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right, `"TOP"` Top, `"BOTTOM"` Bottom | Nameplate side | Which side of the nameplate the icon sits on. |
| `focusTarget` | toggle | `false` | `true` or `false` | Show on target | Use your target's nameplate instead of your focus's. |
| `focusSound` | dropdown | `""` | `""` None, `"warning"` Raid warning, `"ready"` Ready check | Focus cast sound | Plays when your focus starts a cast while your interrupt is ready, or on any cast without one. |
| `focusReminder` | toggle | `false` | `true` or `false` | Focus reminder | In dungeons, mark enemy casters while you have no focus. |

## DataBars

Saved as `KstyleUIDB.profiles[<profile>].DataBars.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `fadeBlizzard` | toggle | `true` | `true` or `false` | Fade Blizzard's bars | Fades Blizzard's experience and reputation bars while KstyleUI shows its own. |
| `accentSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent | The colour of the strip's accent touches: your class colour or your own. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Accent colour | The accent colour when the accent is set to custom. |
| `xp.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `xp.colorSource` | dropdown | `"custom"` | `"gilt"` Gilt filament, `"class"` Class colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `xp.color` | color | `{ r = 0.7137, g = 0.4863, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `xp.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Sideways, `"VERTICAL"` Upright | Orientation | A bar that fills sideways, or one that stands upright. |
| `xp.reverse` | toggle | `false` | `true` or `false` | Fill from the other end | Fills from right to left, or from top to bottom. |
| `xp.segments` | slider | `10` | 0 to 20, step 1 | Segments | Ticks that split the bar into equal parts. 0 draws none. |
| `xp.border` | toggle | `true` | `true` or `false` | Frame | Draws the chamfered frame around the bar. |
| `xp.line` | toggle | `false` | `true` or `false` | Thin line | Medallions: the experience bar is a 2-unit line, like the thin-line frames. |
| `xp.instrumentText` | toggle | `true` | `true` or `false` | Instrument experience text | Use small muted capitals under the Medallions sockets. Off restores the original face. |
| `xp.caption` | toggle | `true` | `true` or `false` | Caption under the line | Medallions: the level and rested text under the experience line. |
| `xp.rested` | toggle | `true` | `true` or `false` | Rested overlay | Shows how far your rested experience reaches past your current experience. |
| `xp.restedColor` | color | `{ r = 0.3529, g = 0.6118, b = 0.7922, a = 0.55 }` | a colour { r, g, b, a }, each 0 to 1 | Rested colour | The colour of the rested overlay. |
| `xp.questXP` | toggle | `false` | `true` or `false` | Quest experience | Marks the experience your finished quests give when you hand them in. |
| `xp.questColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529, a = 0.55 }` | a colour { r, g, b, a }, each 0 to 1 | Quest colour | The colour of the quest experience mark. |
| `xp.text` | dropdown | `"percentRested"` | `"none"` No text, `"percent"` Percent, `"value"` Value, `"valuePercent"` Value and percent, `"short"` Short value, `"remaining"` Remaining, `"label"` Name, `"labelPercent"` Name and percent, `"labelValue"` Name and value, `"shortPercent"` Short name and percent, `"levelRested"` Level, percent and rested, `"percentRested"` Percent and rested | Text | What the text on the bar says. |
| `xp.textHover` | toggle | `false` | `true` or `false` | Text on hover only | Shows the text only while the pointer is over the bar. |
| `xp.textPosition` | dropdown | `"BOTTOM"` | `"CENTER"` On the bar, `"TOP"` Above the bar, `"BOTTOM"` Below the bar, `"LEFT"` Left of the bar, `"RIGHT"` Right of the bar | Text position | Where the text sits around the bar. |
| `xp.font` | dropdown | `"default"` | one of `"default"` Interface font, then choice list 2 (end of this file) | Font | The font of the bar's text. |
| `xp.fontSize` | slider | `11` | 6 to 24, step 1 | Font size | The size of the bar's text. |
| `xp.outline` | dropdown | `"WORLD"` | `"WORLD"` Outline with a soft shadow, `"NONE"` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A thin or thick outline, or a soft shadow, around the text. |
| `rep.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `rep.colorSource` | dropdown | `"reaction"` | `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Fill the bar with the class colour, your standing's colour or your own colour. |
| `rep.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `rep.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Sideways, `"VERTICAL"` Upright | Orientation | A bar that fills sideways, or one that stands upright. |
| `rep.reverse` | toggle | `false` | `true` or `false` | Fill from the other end | Fills from right to left, or from top to bottom. |
| `rep.segments` | slider | `0` | 0 to 20, step 1 | Segments | Ticks that split the bar into equal parts. 0 draws none. |
| `rep.border` | toggle | `true` | `true` or `false` | Frame | Draws the chamfered frame around the bar. |
| `rep.rewardMarker` | toggle | `true` | `true` or `false` | Paragon reward marker | Marks a waiting paragon reward with an asterisk in the caption. |
| `rep.text` | dropdown | `"labelPercent"` | `"none"` No text, `"percent"` Percent, `"value"` Value, `"valuePercent"` Value and percent, `"short"` Short value, `"remaining"` Remaining, `"label"` Name, `"labelPercent"` Name and percent, `"labelValue"` Name and value, `"shortPercent"` Short name and percent, `"levelRested"` Level, percent and rested, `"percentRested"` Percent and rested | Text | What the text on the bar says. |
| `rep.textHover` | toggle | `true` | `true` or `false` | Text on hover only | Shows the text only while the pointer is over the bar. |
| `rep.textPosition` | dropdown | `"CENTER"` | `"CENTER"` On the bar, `"TOP"` Above the bar, `"BOTTOM"` Below the bar, `"LEFT"` Left of the bar, `"RIGHT"` Right of the bar | Text position | Where the text sits around the bar. |
| `rep.font` | dropdown | `"default"` | one of `"default"` Interface font, then choice list 2 (end of this file) | Font | The font of the bar's text. |
| `rep.fontSize` | slider | `11` | 6 to 24, step 1 | Font size | The size of the bar's text. |
| `rep.outline` | dropdown | `"OUTLINE"` | `"WORLD"` Outline with a soft shadow, `"NONE"` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A thin or thick outline, or a soft shadow, around the text. |
| `honor.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `honor.colorSource` | dropdown | `"custom"` | `"class"` Class colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `honor.color` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `honor.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Sideways, `"VERTICAL"` Upright | Orientation | A bar that fills sideways, or one that stands upright. |
| `honor.reverse` | toggle | `false` | `true` or `false` | Fill from the other end | Fills from right to left, or from top to bottom. |
| `honor.segments` | slider | `0` | 0 to 20, step 1 | Segments | Ticks that split the bar into equal parts. 0 draws none. |
| `honor.border` | toggle | `true` | `true` or `false` | Frame | Draws the chamfered frame around the bar. |
| `honor.show` | dropdown | `"pvp"` | `"pvp"` In battlegrounds and world PvP, `"always"` Always | Show | Shows honour only in battlegrounds and world PvP, or all the time. |
| `honor.matchBars` | toggle | `true` | `true` or `false` | Match the other bars | Draws honour as a strip like the other bars in Medallions. Off keeps your own honour settings. |
| `honor.text` | dropdown | `"labelPercent"` | `"none"` No text, `"percent"` Percent, `"value"` Value, `"valuePercent"` Value and percent, `"short"` Short value, `"remaining"` Remaining, `"label"` Name, `"labelPercent"` Name and percent, `"labelValue"` Name and value, `"shortPercent"` Short name and percent, `"levelRested"` Level, percent and rested, `"percentRested"` Percent and rested | Text | What the text on the bar says. |
| `honor.textHover` | toggle | `true` | `true` or `false` | Text on hover only | Shows the text only while the pointer is over the bar. |
| `honor.textPosition` | dropdown | `"CENTER"` | `"CENTER"` On the bar, `"TOP"` Above the bar, `"BOTTOM"` Below the bar, `"LEFT"` Left of the bar, `"RIGHT"` Right of the bar | Text position | Where the text sits around the bar. |
| `honor.font` | dropdown | `"default"` | one of `"default"` Interface font, then choice list 2 (end of this file) | Font | The font of the bar's text. |
| `honor.fontSize` | slider | `11` | 6 to 24, step 1 | Font size | The size of the bar's text. |
| `honor.outline` | dropdown | `"OUTLINE"` | `"WORLD"` Outline with a soft shadow, `"NONE"` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A thin or thick outline, or a soft shadow, around the text. |
| `strip.enabled` | toggle | `true` | `true` or `false` | Show the data bar | Show the data bar and its readouts. |
| `strip.placement` | dropdown | `"dock"` | `"dock"` Docked under the action bars, `"rail"` Right rail | Position | Docked sits under the action bars. Right rail is the old readout. |
| `strip.height` | slider | `14` | 12 to 32, step 1 | Height | The height of the top data bar. |
| `strip.artwork` | dropdown | `"forged"` | `"forged"` Forged, `"plain"` Plain | Data bar artwork | Forged trim and a crest gem, or a plain glass plate. |
| `strip.plates` | toggle | `true` | `true` or `false` | Plates behind the dock | The framed plates behind the readouts under the experience line. Off, the clock centres bare. |
| `strip.background` | slider | `85` | 0 to 100, step 1 | Background | The opacity of the top bar's background and the Medallions dock's plates. |
| `strip.dockMeter` | toggle | `true` | `true` or `false` | Dock readouts to the meter | Place the data strip beside the damage meter title. Off returns it to its own position. |
| `strip.modules` | order | `the window's order` | a list of { id, shown, zone } holding each of `micro`, `spec`, `hearth`, `time`, `guild`, `friends`, `durability`, `bags`, `fps`, `latency`, `gold`, `currencies`, `xp`, `location`, `itemLevel`, `coords`, `combat`, `played`, `audio`, `prof1`, `prof2`, `broker`, `spacer`, `reagents` once; zone is `left`, `centre` or `right` | Modules | Switch modules on, choose their zones and move them up or down. |
| `strip.dockModules` | order | `the window's order` | a list of { id, shown, zone } holding each of `micro`, `spec`, `hearth`, `time`, `guild`, `friends`, `durability`, `bags`, `fps`, `latency`, `gold`, `currencies`, `xp`, `location`, `itemLevel`, `coords`, `combat`, `played`, `audio`, `prof1`, `prof2`, `broker`, `spacer`, `reagents` once; zone is `left`, `centre` or `right` | Modules | Switch modules on, choose their zones and move them up or down. |
| `strip.railModules` | order | `the window's order` | a list of { id, shown, zone } holding each of `micro`, `spec`, `hearth`, `time`, `guild`, `friends`, `durability`, `bags`, `fps`, `latency`, `gold`, `currencies`, `xp`, `location`, `itemLevel`, `coords`, `combat`, `played`, `audio`, `prof1`, `prof2`, `broker`, `spacer`, `reagents` once; zone is `left`, `centre` or `right` | Modules | Switch modules on, choose their zones and move them up or down. |
| `strip.line` | toggle | `true` | `true` or `false` | One line | Items run together on one line at the right, joined by middle dots. Off, each sits in its own cell. |
| `strip.labels` | dropdown | `"inline"` | `"inline"` Units after the value: 179 fps, 55% armour, `"full"` Full: Frame rate, Durability, `"short"` Short: FPS, MS, DUR, `"none"` None | Labels | Full labels, short ones like the dungeon mockup, or values alone. |
| `strip.valueColor` | dropdown | `"plain"` | `"highlight"` Highlight and warnings, `"threshold"` Good, fair or poor, `"accent"` Accent colour, `"plain"` Plain, `"custom"` Custom colour | Value colour | Frame rate in the accent and warnings in theirs, every value by grade, all in the accent, or plain. |
| `strip.valueCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Custom value colour | The colour of every value when the value colour is custom. |
| `strip.labelCustom` | toggle | `false` | `true` or `false` | Custom label colour | Draws every label and unit in your own colour. |
| `strip.labelColor` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Label colour | The colour of the labels and units. |
| `strip.hover` | toggle | `true` | `true` or `false` | Hover highlight | Brightens a readout's label under the pointer. |
| `strip.icons` | dropdown | `"off"` | `"off"` Off, `"beside"` Beside the value, `"only"` Icons only | Icons | A glyph before each value, or the glyph alone with the value in its tooltip. On one line. |
| `strip.iconColor` | dropdown | `"label"` | `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Icon colour | Icons in the label colour, the accent colour or your own. |
| `strip.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Custom icon colour | The colour of every icon when the icon colour is custom. |
| `strip.menus` | toggle | `true` | `true` or `false` | Menu and bag buttons in the card | Docks the micro menu and the bag bar under the readout, in the same card, when they are shown. |
| `strip.accentEdge` | toggle | `false` | `true` or `false` | Accent edge | Draws the strip's inner edge in the accent colour. |
| `strip.backdrop` | toggle | `false` | `true` or `false` | Glass | Draws the strip on smoked glass. |
| `strip.separators` | toggle | `false` | `true` or `false` | Separators | Draws a thin line between the cells. |
| `strip.spacing` | slider | `16` | 0 to 32, step 1 | Spacing | The room inside each cell, split between its sides. |
| `strip.align` | dropdown | `"CENTER"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text align | Where each value sits in its cell. One line sizes each readout to its text. |
| `strip.fill` | dropdown | `"none"` | one of `"none"` None, then choice list 4 (end of this file) | Fill the rest | One readout's cell takes the room the others leave; the others keep their own width. |
| `strip.padding` | slider | `0` | 0 to 16, step 1 | Readout padding | Extra room on each side of the dots between readouts. |
| `strip.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` In a row, `"VERTICAL"` In a column | Direction | Items in a row, or stacked in a column. |
| `strip.font` | dropdown | `"default"` | one of `"default"` Interface font, then choice list 2 (end of this file) | Font | The font of the strip's text. |
| `strip.fontSize` | slider | `12` | 6 to 24, step 1 | Font size | The size of the strip's text. |
| `strip.outline` | dropdown | `"WORLD"` | `"WORLD"` Outline with a soft shadow, `"NONE"` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A thin or thick outline, or a soft shadow, around the text. |
| `strip.blocks.spec.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Specialization | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.spec.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Specialization icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.spec.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Specialization custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.hearth.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Hearthstone | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.hearth.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Hearthstone icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.hearth.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Hearthstone custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.time.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Clock | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.time.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Clock icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.time.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Clock custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.guild.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Guild | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.guild.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Guild icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.guild.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Guild custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.friends.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Friends | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.friends.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Friends icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.friends.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Friends custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.durability.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Durability | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.durability.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Durability icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.durability.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Durability custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.bags.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Bag space | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.bags.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Bag space icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.bags.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Bag space custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.fps.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Frame rate | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.fps.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Frame rate icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.fps.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Frame rate custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.latency.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Latency | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.latency.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Latency icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.latency.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Latency custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.gold.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Gold | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.gold.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Gold icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.gold.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Gold custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.currencies.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Currencies | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.currencies.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Currencies icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.currencies.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Currencies custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.xp.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Experience and reputation | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.xp.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Experience and reputation icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.xp.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Experience and reputation custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.location.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Location | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.location.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Location icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.location.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Location custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.itemLevel.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Item level | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.itemLevel.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Item level icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.itemLevel.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Item level custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.coords.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Coordinates | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.coords.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Coordinates icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.coords.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Coordinates custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.combat.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Combat | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.combat.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Combat icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.combat.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Combat custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.played.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Time played | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.played.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Time played icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.played.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Time played custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.audio.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Audio | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.audio.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Audio icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.audio.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Audio custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.prof1.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Profession 1 | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.prof1.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Profession 1 icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.prof1.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Profession 1 custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.prof2.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Profession 2 | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.prof2.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Profession 2 icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.prof2.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Profession 2 custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.broker.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | DataBroker | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.broker.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | DataBroker icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.broker.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | DataBroker custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.blocks.reagents.show` | dropdown | `"bar"` | `"bar"` Data bar's choice, `"both"` Icon and value, `"value"` Value only, `"icon"` Icon only | Class resources | What this readout shows on one line. Data bar's choice follows Icons. |
| `strip.blocks.reagents.iconColor` | dropdown | `"bar"` | `"bar"` Data bar's colour, `"label"` Label colour, `"accent"` Accent colour, `"custom"` Custom colour | Class resources icon colour | This readout's icon colour. Data bar's colour follows Icon colour. |
| `strip.blocks.reagents.iconCustom` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Class resources custom icon colour | The colour of this readout's icon when its colour is custom. |
| `strip.second` | toggle | `false` | `true` or `false` | Show a second data bar | A second line of readouts you place in Layout Mode, in this bar's style. It starts as a copy. |
| `strip.secondModules` | order | `the window's order` | a list of { id, shown, zone } holding each of `spec`, `hearth`, `time`, `guild`, `friends`, `durability`, `bags`, `fps`, `latency`, `gold`, `currencies`, `xp`, `location`, `itemLevel`, `coords`, `combat`, `played`, `audio`, `prof1`, `prof2`, `broker`, `spacer`, `reagents` once; zone is `left`, `centre` or `right` | Modules | Switch modules on and move them up or down. |
| `strip.timeSource` | dropdown | `"local"` | `"local"` Local time, `"realm"` Realm time | Clock | Your computer's time or the realm's time. |
| `strip.clock24` | toggle | `true` | `true` or `false` | 24-hour clock | Shows 14:32 instead of 2:32 PM. |
| `strip.clockMail` | toggle | `false` | `true` or `false` | Mail alert | Adds "mail" after the time while mail waits for you. |
| `strip.clockRest` | toggle | `false` | `true` or `false` | Resting alert | Adds "resting" after the time while you rest in an inn or city. |
| `strip.latency` | dropdown | `"home"` | `"home"` Home, `"world"` World | Latency shown | Home latency for chat and logins, or world latency for combat. |
| `strip.itemLevelSource` | dropdown | `"equipped"` | `"equipped"` Equipped gear, `"overall"` All owned gear | Item level shown | Use equipped gear or your best owned gear for the item level readout. |
| `strip.itemLevelDecimals` | slider | `0` | 0 to 2, step 1 | Item level decimals | How many decimal places the item level readout shows. |
| `strip.itemLevelPrefix` | dropdown | `"none"` | `"none"` None, `"short"` ilvl, `"long"` Item level | Prefix | Writes a label before the item level. |
| `strip.money` | dropdown | `"full"` | `"full"` Gold, silver and copper, `"gold"` Gold only, `"short"` Short gold, `"icons"` Coin icons | Gold format | How the strip writes your money. |
| `strip.goldSession` | toggle | `true` | `true` or `false` | Session in the tooltip | Shows the money earned or spent this session in the gold tooltip. |
| `strip.goldCharacters` | toggle | `true` | `true` or `false` | Characters in the tooltip | Lists your characters' gold in the gold tooltip. |
| `strip.goldHistory` | toggle | `false` | `true` or `false` | Gold history | Keeps your account's gold for the last seven days you played and shows the change in the tooltip. |
| `strip.locationWidth` | dropdown | `"auto"` | `"auto"` Automatic, `"manual"` Fixed | Width | Automatic follows the zone name. Fixed holds the width and clips longer names. |
| `strip.locationMaxWidth` | slider | `160` | 60 to 400, step 5 | Fixed width | The width the location keeps when it is fixed. |
| `strip.bagsDisplay` | dropdown | `"free"` | `"free"` Free, `"used"` Used, `"freeTotal"` Free / total, `"usedTotal"` Used / total | Bag count | Which slot count the bag readout shows. |
| `strip.bagsReagent` | toggle | `false` | `true` or `false` | Include the reagent bag | Counts the reagent bag's slots with your other bags. |
| `strip.bagsLow` | slider | `0` | 0 to 50, step 1 | Low space warning | Colours the count red below this many free slots. 0 turns it off. |
| `strip.specUpper` | toggle | `false` | `true` or `false` | Uppercase | Writes the specialization in capitals. |
| `strip.specLoadout` | toggle | `false` | `true` or `false` | Loadout name | Adds the active talent loadout's name. |
| `strip.spec1Text` | text | `""` | text, up to 24 letters | Group 1 text | Shown in place of the specialization name. Empty uses the name. |
| `strip.spec2Text` | text | `""` | text, up to 24 letters | Group 2 text | Shown in place of the specialization name. Empty uses the name. |
| `strip.hearthOthers` | toggle | `false` | `true` or `false` | Other characters | Lists your other characters' homes in the Hearthstone tooltip. |
| `strip.hearthText` | dropdown | `"both"` | `"both"` Cooldown and home, `"location"` Home, `"cooldown"` Cooldown, `"smart"` Cooldown, or home when ready | Text | What the Hearthstone readout shows. |
| `strip.hearthLeft` | dropdown | `""` | `""` Hearthstone | Left click | The travel spell or item a left click uses, out of combat. |
| `strip.hearthLeftText` | dropdown | `"none"` | `"none"` None, `"both"` Cooldown and destination, `"location"` Destination, `"cooldown"` Cooldown, `"smart"` Cooldown, or destination when ready | Left click text | What the readout adds for the left click. Needs a left click other than the Hearthstone. |
| `strip.hearthRight` | dropdown | `""` | `""` None | Right click | The travel spell or item a right click uses, out of combat. |
| `strip.hearthRightText` | dropdown | `"none"` | `"none"` None, `"both"` Cooldown and destination, `"location"` Destination, `"cooldown"` Cooldown, `"smart"` Cooldown, or destination when ready | Right click text | What the readout adds for the right click. Needs a right click other than None. |
| `strip.hearthMiddle` | dropdown | `""` | `""` None | Middle click | The travel spell or item a middle click uses, out of combat. |
| `strip.hearthMiddleText` | dropdown | `"none"` | `"none"` None, `"both"` Cooldown and destination, `"location"` Destination, `"cooldown"` Cooldown, `"smart"` Cooldown, or destination when ready | Middle click text | What the readout adds for the middle click. Needs a middle click other than None. |
| `strip.socialList` | slider | `0` | 0 to 40, step 1 | Names in the tooltip | Lists up to this many online guild members and friends in their tooltips. 0 shows the counts alone. |
| `strip.guildNotes` | toggle | `false` | `true` or `false` | Guild notes | Writes each listed guild member's note under the name. |
| `strip.friendNotes` | toggle | `false` | `true` or `false` | Friend notes | Writes each listed friend's note under the name. |
| `strip.currencyIcons` | toggle | `false` | `true` or `false` | Currency icons | Shows each currency's icon in place of its name. |
| `strip.reagentsShown` | dropdown | `"all"` | `"all"` Reagents and ammunition, `"reagents"` Reagents, `"ammo"` Ammunition | Items shown | Class reagents, your equipped ammunition, or both. |
| `strip.reagentsLabel` | toggle | `false` | `true` or `false` | Show names | Writes each item's name after its count. |
| `strip.xpMode` | dropdown | `"auto"` | `"auto"` Automatic, `"xp"` Experience, `"rep"` Reputation | Mode | Automatic shows experience while levelling and reputation at the level cap. |
| `strip.xpText` | dropdown | `"percent"` | `"percent"` Percent, `"values"` Value | Text display | A percentage, or the value and the total. |
| `strip.xpFormat` | dropdown | `"plain"` | `"plain"` Value only, `"context"` With level or faction | Text format | The value alone, or with your level or the faction. |
| `strip.coordsDecimals` | slider | `1` | 0 to 2, step 1 | Decimals | How precise the coordinates read. |
| `strip.combatOnly` | toggle | `false` | `true` or `false` | Only in combat | Shows the combat timer only while you fight. |
| `strip.playedTotal` | toggle | `false` | `true` or `false` | Always show total | Shows your total time played instead of the time at this level. |
| `strip.audioChannel` | dropdown | `"Master"` | `"Master"` Master, `"SFX"` Effects, `"Music"` Music, `"Ambience"` Ambience, `"Dialog"` Dialog | Audio channel | Which volume the audio readout shows. |
| `strip.professionText` | dropdown | `"name"` | `"name"` Name, `"values"` Name and skill | Profession text | The profession's name, or its name and skill. |
| `strip.brokerPlugin` | text | `""` | text, up to 64 letters | Plugin | The LibDataBroker plugin's name, as its addon registers it. |
| `strip.brokerWidth` | slider | `0` | 0 to 400, step 5 | Fixed width | Holds the plugin at this width and clips longer text. 0 follows the text. |
| `strip.brokerLabel` | toggle | `true` | `true` or `false` | Show label | Writes the plugin's label before its text. |
| `micro.enabled` | toggle | `true` | `true` or `false` | Replace Blizzard's | Shows KstyleUI's micro menu in place of Blizzard's. Off, Blizzard's returns. |
| `micro.shown` | toggle | `true` | `true` or `false` | Show the micro menu | The system buttons under the readout. Off, the card is one line; keybinds and Escape still work. |
| `micro.size` | slider | `26` | 12 to 48, step 1 | Button size | The height of each button. Layout Mode moves and scales the bar. |
| `micro.spacing` | slider | `4` | 0 to 12, step 1 | Spacing | The gap between buttons. |
| `micro.rows` | slider | `1` | 1 to 16, step 1 | Rows | How many rows the buttons fill; the columns follow. |
| `micro.shape` | dropdown | `"round"` | `"round"` Round crystal, `"tile"` Chamfered tile | Button shape | Round crystal discs, or the chamfered tiles the action buttons wear. |
| `micro.backdrop` | toggle | `true` | `true` or `false` | Glass | Draws smoked glass behind the buttons. |
| `micro.align` | dropdown | `"LEFT"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Align | Where a shorter last row of buttons sits. |
| `micro.set` | dropdown | `"compact"` | `"compact"` The eight you reach for, `"full"` Every button | Buttons | Eight buttons: character, professions, spells, talents, quests, guild, finder, menu. Or all. |
| `micro.tint` | dropdown | `"none"` | `"none"` Blizzard's colours, `"accent"` Accent colour, `"white"` White | Icon colour | Keeps Blizzard's icon colours, or tints the icons in the accent colour or white. |
| `bags.enabled` | toggle | `true` | `true` or `false` | Replace Blizzard's | Shows KstyleUI's bag bar in place of Blizzard's. Off, Blizzard's returns. |
| `bags.shown` | toggle | `true` | `true` or `false` | Show the bag bar | Your bags under the readout. Off, the card is one line; B and the gold still open your bags. |
| `bags.size` | slider | `26` | 12 to 48, step 1 | Button size | The height of each button. Layout Mode moves and scales the bar. |
| `bags.spacing` | slider | `4` | 0 to 12, step 1 | Spacing | The gap between buttons. |
| `bags.rows` | slider | `1` | 1 to 7, step 1 | Rows | How many rows the buttons fill; the columns follow. |
| `bags.shape` | dropdown | `"round"` | `"round"` Round crystal, `"tile"` Chamfered tile | Button shape | Round crystal discs, or the chamfered tiles the action buttons wear. |
| `bags.backdrop` | toggle | `true` | `true` or `false` | Glass | Draws smoked glass behind the buttons. |
| `bags.align` | dropdown | `"LEFT"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Align | Where a shorter last row of buttons sits. |
| `bags.freeSlots` | toggle | `true` | `true` or `false` | Free slots | Shows on the backpack how many slots are free in all your bags. |
| `menus.always` | toggle | `false` | `true` or `false` | Always show the menu and bag bars | Off, both stay hidden until you point at them, open a bag or use Edit Mode. |

## GroupFrames

Saved as `KstyleUIDB.profiles[<profile>].GroupFrames.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `presets.raid` | dropdown | `"Compact"` | `"Compact"` Compact, `"Healer"` Healer | Raid preset | Healer keeps missing health and priority indicators visible in a full raid. |
| `blizzard.party` | toggle | `true` | `true` or `false` | Hide Blizzard party frames | Hides the game's own party frames while these are on. |
| `blizzard.raid` | toggle | `true` | `true` or `false` | Hide Blizzard raid frames | Hides the game's own raid frames while these are on. |
| `blizzard.keepManager` | toggle | `true` | `true` or `false` | Keep raid tools available | Keeps the game's raid controls available. Off restores the previous hidden raid manager. |
| `party.width` | slider | `259` | 40 to 400, step 1 | Frame width | How wide each frame is. |
| `party.height` | slider | `39` | 16 to 120, step 1 | Frame height | How tall each frame is. |
| `party.spacing` | slider | `13` | 0 to 40, step 1 | Spacing | The gap between frames. |
| `party.growth` | dropdown | `"DOWN"` | `"DOWN"` Down, `"UP"` Up, `"RIGHT"` Right, `"LEFT"` Left | Growth | Which way the next frame goes. |
| `party.card` | toggle | `false` | `true` or `false` | Card | Seats the frames in a card with a title, as the quest tracker is. |
| `party.roleRing` | toggle | `false` | `true` or `false` | Role rings | A ring in the class colour with the role's letter where the portrait would be. |
| `party.classLine` | toggle | `false` | `true` or `false` | Class and level | A small caption with the member's class and level at the right. |
| `party.sortBy` | dropdown | `"INDEX"` | `"INDEX"` Group order, `"NAME"` Name, `"ROLE"` Role | Sort by | The order of the party frames. |
| `party.selfPosition` | dropdown | `"SORTED"` | `"SORTED"` In the sort order, `"FIRST"` At the start, `"LAST"` At the end | Your frame's place | Puts your own frame at the start or the end of a party, whatever the order. |
| `party.showPlayer` | toggle | `true` | `true` or `false` | Show yourself | Includes your own frame with the party. |
| `follow.text` | toggle | `false` | `true` or `false` | Use the raid's text | Party frames take the raid frames' name and health text settings. |
| `follow.auras` | toggle | `false` | `true` or `false` | Use the raid's debuffs | Party frames take the raid frames' debuff icon settings. |
| `follow.heals` | toggle | `false` | `true` or `false` | Use the raid's heal icons | Party frames take the raid frames' heal icon settings. |
| `follow.icons` | toggle | `false` | `true` or `false` | Use the raid's status icon size | Party frames take the raid frames' status icon size. |
| `follow.power` | toggle | `false` | `true` or `false` | Use the raid's power bar | Party frames take the raid frames' power bar settings. |
| `party.showSolo` | toggle | `false` | `true` or `false` | Show when solo | Shows your frame even when you are not in a group. |
| `party.centerSolo` | toggle | `false` | `true` or `false` | Centre when solo | Centres your own frame in the party frames' space while you are not in a group. |
| `party.smallRaid` | toggle | `false` | `true` or `false` | Party frames in small raids | In a raid of under 10 players, shows group 1 as party frames. Not in battlegrounds. |
| `party.portrait` | toggle | `true` | `true` or `false` | Portraits | Shows each member's portrait beside the bar. |
| `party.portraitZoom` | slider | `0` | 0 to 0.3, step 0.05 | Portrait zoom | Crops into each portrait so the face fills more of it. |
| `party.portraitRingAlpha` | slider | `1` | 0 to 1, step 0.05 | Ring opacity | How solid the class ring round each portrait or role ring is. |
| `party.line` | toggle | `false` | `true` or `false` | Thin-line party frames | Each row shows a medallion disc and the name over a thin health line, like Thin-line frames. |
| `party.power` | toggle | `true` | `true` or `false` | Power bar | Shows a thin mana, rage or energy bar under the health bar. |
| `party.powerHeight` | slider | `3` | 1 to 12, step 1 | Power bar height | The height of the power bar in interface units. |
| `party.textLayout` | dropdown | `"ABOVE"` | `"ABOVE"` Name above the bar, `"INSIDE"` Name on the bar | Name position | Puts the name above the health bar or on it. |
| `party.nameSize` | slider | `13` | 6 to 24, step 1 | Name size | The size of the name text. |
| `party.nameChars` | slider | `0` | 0 to 20, step 1 | Name letters | Shortens names to this many letters. 0 keeps whole names. |
| `party.nameFormat` | dropdown | `"FULL"` | `"FULL"` Whole name, `"FIRST"` First word, `"LAST"` Last word, `"ABBR"` Initials and last word | Name format | Shows the whole name, its first or last word, or the first words as initials. |
| `party.healthText` | dropdown | `"PERCENT"` | `"NONE"` None, `"PERCENT"` Percent, `"CURRENT"` Current, `"DEFICIT"` Missing, `"CURRENT_MAX"` Current and maximum, `"CURRENT_PERCENT"` Current and percent | Health text | What the health text shows. |
| `party.healthTextSize` | slider | `11` | 6 to 24, step 1 | Health text size | The size of the health text. |
| `party.healthTextPlace` | dropdown | `"ROW"` | `"ROW"` Beside the name, `"BAR"` On the bar | Health text place | Beside the name, or on the bar so a narrow frame keeps the whole name. |
| `party.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `party.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `party.extra1.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `party.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `party.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `party.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `party.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `party.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `party.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `party.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `party.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `party.extra2.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `party.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `party.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `party.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `party.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `party.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `party.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `party.iconSize` | slider | `14` | 6 to 32, step 1 | Status icon size | The size of the role, leader, marker and ready-check icons. |
| `party.auraSize` | slider | `18` | 8 to 40, step 1 | Debuff icon size | The size of each debuff icon. |
| `party.auraCount` | slider | `6` | 1 to 10, step 1 | Debuff count | The most debuffs each frame shows. |
| `party.auraDispelCount` | slider | `1` | 0 to 4, step 1 | Dispellable debuff count | How many dispellable debuffs show first, before the others. |
| `party.auraColumns` | slider | `3` | 1 to 10, step 1 | Debuffs per row | How many debuff icons sit in a row. |
| `party.auraRows` | slider | `2` | 1 to 4, step 1 | Debuff rows | How many rows of debuff icons a frame may show. |
| `party.auraSpacing` | slider | `2` | 0 to 10, step 1 | Debuff spacing | The gap between debuff icons. |
| `party.auraPosition` | dropdown | `"OUTSIDE_RIGHT"` | `"BOTTOMLEFT"` Inside, bottom left, `"BOTTOMRIGHT"` Inside, bottom right, `"TOPLEFT"` Inside, top left, `"TOPRIGHT"` Inside, top right, `"OUTSIDE_RIGHT"` Outside, right, `"OUTSIDE_LEFT"` Outside, left | Debuff position | Where the debuff icons sit on or beside the frame. |
| `party.auraGrowth` | dropdown | `"RIGHT"` | `"RIGHT"` Right, `"LEFT"` Left | Debuff growth | Which way the next debuff icon goes. |
| `party.auraWrap` | dropdown | `"DOWN"` | `"DOWN"` Down, `"UP"` Up | Debuff row growth | Which way a new row of debuff icons goes. |
| `party.auraX` | slider | `0` | -60 to 60, step 1 | Debuff offset across | Moves the debuff icons left or right from their place. |
| `party.auraY` | slider | `0` | -60 to 60, step 1 | Debuff offset up | Moves the debuff icons up or down from their place. |
| `party.buffSize` | slider | `11` | 6 to 24, step 1 | Your heal icon size | The size of each of your heals over time and shields on the frame. |
| `party.buffCount` | slider | `3` | 1 to 6, step 1 | Your heal icon count | The most of your heals over time and shields each frame shows. |
| `party.buffX` | slider | `0` | -100 to 100, step 1 | Heal icon offset across | Moves your heal icons left or right from their place. |
| `party.buffY` | slider | `0` | -100 to 100, step 1 | Heal icon offset up | Moves your heal icons up or down from their place. |
| `party.buffAnchor` | dropdown | `"FRAME"` | `"FRAME"` On the frame, `"RIGHT"` Outside, right, `"LEFT"` Outside, left | Heal icon place | Outside: beside stacked frames, past debuffs, targets and pets; above frames side by side. |
| `targets.enabled` | toggle | `false` | `true` or `false` | Party targets | A small frame beside each party member for what they target; click it to target that too. |
| `targets.self` | toggle | `false` | `true` or `false` | Include your own target | Also shows your own target beside your frame. |
| `targets.width` | slider | `96` | 30 to 200, step 1 | Target width | How wide each target frame is. |
| `targets.height` | slider | `24` | 12 to 60, step 1 | Target height | How tall each target frame is. |
| `targets.x` | slider | `0` | -100 to 100, step 1 | Target offset across | Moves the target frames left or right from their place. |
| `targets.y` | slider | `0` | -100 to 100, step 1 | Target offset up | Moves the target frames up or down from their place. |
| `targets.nameColor` | dropdown | `"text"` | `"text"` Text colour, `"class"` Class colour, `"custom"` Custom colour | Target name colour | Colours target names in the text colour, by class for players or in one colour. |
| `targets.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom target name colour | The target names' colour when they use a custom colour. |
| `raid.width` | slider | `116` | 40 to 400, step 1 | Frame width | How wide each frame is. |
| `raid.height` | slider | `36` | 16 to 120, step 1 | Frame height | How tall each frame is. |
| `raid.spacing` | slider | `9` | 0 to 40, step 1 | Spacing | The gap between frames. |
| `raid.growth` | dropdown | `"DOWN"` | `"DOWN"` Down, `"UP"` Up, `"RIGHT"` Right, `"LEFT"` Left | Growth | Which way the next frame goes. |
| `raid.card` | toggle | `true` | `true` or `false` | Card | Seats the frames in a card with a title, as the quest tracker is. |
| `raid.roleRing` | toggle | `false` | `true` or `false` | Role rings | A ring in the class colour with the role's letter where the portrait would be. |
| `raid.classLine` | toggle | `false` | `true` or `false` | Class and level | A small caption with the member's class and level at the right. |
| `raid.sortBy` | dropdown | `"GROUP"` | `"GROUP"` Group, `"ROLE"` Role, `"CLASS"` Class | Sort by | Groups side by side, or everyone in role or class order. |
| `raid.merge` | toggle | `false` | `true` or `false` | Merge groups | Runs the groups on in one block, in group order, with no gap between them. |
| `raid.groupGrowth` | dropdown | `"RIGHT"` | `"DOWN"` Down, `"UP"` Up, `"RIGHT"` Right, `"LEFT"` Left | Group growth | Which way the next group or column goes. |
| `raid.groupSpacing` | slider | `13` | 0 to 40, step 1 | Group spacing | The gap between groups or columns. |
| `raid.groupsPerRow` | slider | `8` | 1 to 8, step 1 | Groups per row | How many groups sit side by side before a new row. |
| `raid.center` | toggle | `false` | `true` or `false` | Centre groups | Centres the raid groups with members along their row, out of combat. |
| `raid.unitsPerColumn` | slider | `5` | 1 to 40, step 1 | Frames per column | How many frames fill a column before the next. |
| `groups.show1` | toggle | `true` | `true` or `false` | Show group 1 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show2` | toggle | `true` | `true` or `false` | Show group 2 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show3` | toggle | `true` | `true` or `false` | Show group 3 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show4` | toggle | `true` | `true` or `false` | Show group 4 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show5` | toggle | `true` | `true` or `false` | Show group 5 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show6` | toggle | `true` | `true` or `false` | Show group 6 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show7` | toggle | `true` | `true` or `false` | Show group 7 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.show8` | toggle | `true` | `true` or `false` | Show group 8 | Shows this raid group's members. The groups shown close up, in order. |
| `groups.mythicBench` | toggle | `true` | `true` or `false` | Groups 5 to 8 in Mythic raids | Off hides groups 5 to 8 in a Mythic raid, where only groups 1 to 4 fight. |
| `groups.hideEmpty` | toggle | `false` | `true` or `false` | Close up empty groups | Moves empty raid groups to the end, so the groups with members sit side by side. |
| `raid.power` | toggle | `false` | `true` or `false` | Power bar | Shows a thin mana, rage or energy bar under the health bar. |
| `raid.powerHeight` | slider | `2` | 1 to 12, step 1 | Power bar height | The height of the power bar in interface units. |
| `raid.textLayout` | dropdown | `"INSIDE"` | `"ABOVE"` Name above the bar, `"INSIDE"` Name on the bar | Name position | Puts the name above the health bar or on it. |
| `raid.nameSize` | slider | `12` | 6 to 24, step 1 | Name size | The size of the name text. |
| `raid.nameChars` | slider | `0` | 0 to 20, step 1 | Name letters | Shortens names to this many letters. 0 keeps whole names. |
| `raid.nameFormat` | dropdown | `"FULL"` | `"FULL"` Whole name, `"FIRST"` First word, `"LAST"` Last word, `"ABBR"` Initials and last word | Name format | Shows the whole name, its first or last word, or the first words as initials. |
| `raid.healthText` | dropdown | `"PERCENT"` | `"NONE"` None, `"PERCENT"` Percent, `"CURRENT"` Current, `"DEFICIT"` Missing, `"CURRENT_MAX"` Current and maximum, `"CURRENT_PERCENT"` Current and percent | Health text | What the health text shows. |
| `raid.healthTextSize` | slider | `10` | 6 to 24, step 1 | Health text size | The size of the health text. |
| `raid.healthTextPlace` | dropdown | `"ROW"` | `"ROW"` Beside the name, `"BAR"` On the bar | Health text place | Beside the name, or on the bar so a narrow frame keeps the whole name. |
| `raid.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `raid.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `raid.extra1.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `raid.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `raid.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `raid.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `raid.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `raid.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `raid.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `raid.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `raid.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `raid.extra2.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `raid.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `raid.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `raid.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `raid.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `raid.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `raid.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `raid.iconSize` | slider | `10` | 6 to 32, step 1 | Status icon size | The size of the role, leader, marker and ready-check icons. |
| `raid.auraSize` | slider | `12` | 8 to 40, step 1 | Debuff icon size | The size of each debuff icon. |
| `raid.auraCount` | slider | `3` | 1 to 10, step 1 | Debuff count | The most debuffs each frame shows. |
| `raid.auraDispelCount` | slider | `1` | 0 to 4, step 1 | Dispellable debuff count | How many dispellable debuffs show first, before the others. |
| `raid.auraColumns` | slider | `3` | 1 to 10, step 1 | Debuffs per row | How many debuff icons sit in a row. |
| `raid.auraRows` | slider | `1` | 1 to 4, step 1 | Debuff rows | How many rows of debuff icons a frame may show. |
| `raid.auraSpacing` | slider | `1` | 0 to 10, step 1 | Debuff spacing | The gap between debuff icons. |
| `raid.auraPosition` | dropdown | `"BOTTOMRIGHT"` | `"BOTTOMLEFT"` Inside, bottom left, `"BOTTOMRIGHT"` Inside, bottom right, `"TOPLEFT"` Inside, top left, `"TOPRIGHT"` Inside, top right, `"OUTSIDE_RIGHT"` Outside, right, `"OUTSIDE_LEFT"` Outside, left | Debuff position | Where the debuff icons sit on or beside the frame. |
| `raid.auraGrowth` | dropdown | `"RIGHT"` | `"RIGHT"` Right, `"LEFT"` Left | Debuff growth | Which way the next debuff icon goes. |
| `raid.auraWrap` | dropdown | `"DOWN"` | `"DOWN"` Down, `"UP"` Up | Debuff row growth | Which way a new row of debuff icons goes. |
| `raid.auraX` | slider | `0` | -60 to 60, step 1 | Debuff offset across | Moves the debuff icons left or right from their place. |
| `raid.auraY` | slider | `0` | -60 to 60, step 1 | Debuff offset up | Moves the debuff icons up or down from their place. |
| `raid.buffSize` | slider | `10` | 6 to 24, step 1 | Your heal icon size | The size of each of your heals over time and shields on the frame. |
| `raid.buffCount` | slider | `0` | 0 to 6, step 1 | Your heal icon count | The most of your heals over time and shields each frame shows. |
| `raid.buffX` | slider | `0` | -100 to 100, step 1 | Heal icon offset across | Moves your heal icons left or right from their place. |
| `raid.buffY` | slider | `0` | -100 to 100, step 1 | Heal icon offset up | Moves your heal icons up or down from their place. |
| `health.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture of the health and power bars. |
| `health.colorSource` | dropdown | `"class"` | `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour, `"gradient"` By health | Bar colour | Where the bar's colour comes from. |
| `health.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `health.gradientHigh` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Full health colour | The bar's colour at full health; it blends toward the half health colour as health falls. |
| `health.gradientMid` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Half health colour | The bar's colour at half health. |
| `health.gradientLow` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Low health colour | The bar's colour as health runs out. |
| `health.gradientLowAt` | slider | `0` | 0 to 20, step 1 | Low threshold | At or below this health percentage the low health colour holds. |
| `health.gradientHighAt` | slider | `100` | 80 to 100, step 1 | High threshold | At or above this health percentage the full health colour holds. |
| `health.alpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. |
| `health.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Horizontal, `"VERTICAL"` Vertical | Fill direction | Fills the health bar from left to right or from the bottom up. |
| `health.missing` | toggle | `false` | `true` or `false` | Fill missing health | The bar fills with the health a member has lost, growing as they take damage. |
| `health.statusGrey` | toggle | `true` | `true` or `false` | Grey dead and offline bars | Off paints the bars of dead and offline members in colours you choose. |
| `health.deadColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Dead colour | The bar's colour while a member is dead or a ghost. |
| `health.offlineColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Offline colour | The bar's colour while a member is offline. |
| `power.colorSource` | dropdown | `"power"` | `"power"` Power type colour, `"class"` Class colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `power.color` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `power.tanks` | toggle | `true` | `true` or `false` | Power bar for tanks | Shows the power bar on tanks' frames; off gives their health bar the room. |
| `power.healers` | toggle | `true` | `true` or `false` | Power bar for healers | Shows the power bar on healers' frames; off gives their health bar the room. |
| `power.damagers` | toggle | `true` | `true` or `false` | Power bar for damage dealers | Shows the power bar on damage dealers' frames; off gives their health bar the room. |
| `power.keepRoom` | toggle | `false` | `true` or `false` | Keep the power bar's room | Frames without a power bar keep its room, so every frame's bar, icons and text line up. |
| `power.behind` | toggle | `false` | `true` or `false` | Health bar behind the power bar | The health bar runs the frame's full height and the power bar lies over its foot. |
| `text.nameFont` | font | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name font | The font of the names. |
| `text.nameOutline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name outline | A soft shadow, or an outline for busy backgrounds. |
| `text.nameColorSource` | dropdown | `"class"` | `"text"` Text colour, `"class"` Class colour, `"custom"` Custom colour | Name colour | Colours names in the text colour, by class or in one colour. |
| `text.nameColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom name colour | The names' colour when they use a custom colour. |
| `text.healthFont` | font | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text font | The font of the health text. |
| `text.healthOutline` | dropdown | `"NONE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text outline | A soft shadow, or an outline for busy backgrounds. |
| `text.above` | toggle | `false` | `true` or `false` | Text above icons | Draws names and health text over the debuff and indicator icons, not under them. |
| `text.aboveName` | toggle | `true` | `true` or `false` | Names above icons | Draws names over the icons while Text above icons is on. |
| `text.aboveHealth` | toggle | `true` | `true` or `false` | Health text above icons | Draws the health text over the icons while Text above icons is on. |
| `text.aboveExtra` | toggle | `true` | `true` or `false` | Extra texts above icons | Draws extra texts 1 and 2 over the icons while Text above icons is on. |
| `readable.size` | toggle | `true` | `true` or `false` | Larger party frames | Party frames a quarter larger on ultrawide screens, unless you set their size. Off restores it. |
| `readable.text` | toggle | `true` | `true` or `false` | Readable names and numbers | Whole percentages and names on a darker backing, legible out of range. Off restores them. |
| `readable.track` | toggle | `true` | `true` or `false` | Dark missing health | Keeps the missing part of each health bar dark, without the just-lost band. Off restores the band. |
| `layout.tidyLanes` | toggle | `true` | `true` or `false` | Tidy Medallions lanes | Separates names, indicators and percentages, with metal role pips. Off restores the earlier layout. |
| `icons.role` | toggle | `true` | `true` or `false` | Role icons | Shows each member's role; raid tiles show it only as Role letters or at a chosen Role icon place. |
| `icons.roleShapes` | toggle | `true` | `true` or `false` | Role shapes | Uses distinct role symbols on compact frames. Off restores the coloured pips. |
| `icons.roleTank` | toggle | `true` | `true` or `false` | Tank role icons | Shows the role icon on tanks. |
| `icons.roleHealer` | toggle | `true` | `true` or `false` | Healer role icons | Shows the role icon on healers. |
| `icons.roleDamager` | toggle | `true` | `true` or `false` | Damage role icons | Shows the role icon on damage dealers. |
| `icons.roleInCombat` | toggle | `true` | `true` or `false` | Role icons in combat | Off hides role icons while you are in combat. |
| `icons.roleText` | toggle | `false` | `true` or `false` | Role letters | Shows T, H or D in the role's colour instead of the role icon. |
| `icons.roleBehind` | toggle | `false` | `true` or `false` | Role icons under the highlights | Draws role icons under the hover line, the names and the target ring. |
| `icons.rolePlace` | dropdown | `"AUTO"` | `"AUTO"` Automatic, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Role icon place | Where on the health bar the role icon sits; Automatic keeps today's place. |
| `icons.roleX` | slider | `0` | -50 to 50, step 1 | Role icon offset across | Moves it left or right from its place. |
| `icons.roleY` | slider | `0` | -50 to 50, step 1 | Role icon offset up | Moves it up or down from its place. |
| `icons.leader` | toggle | `true` | `true` or `false` | Leader icons | Marks the group leader and raid assistants. |
| `icons.leaderInCombat` | toggle | `true` | `true` or `false` | Leader icons in combat | Off hides leader and assistant icons while you are in combat. |
| `icons.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon offset across | Moves it left or right from its place. |
| `icons.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon offset up | Moves it up or down from its place. |
| `icons.marker` | toggle | `true` | `true` or `false` | Raid markers | Shows the raid marker, such as a skull, set on a member. |
| `icons.markerPlace` | dropdown | `"AUTO"` | `"AUTO"` Automatic, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Raid marker place | Where on the health bar the raid marker sits; Automatic keeps today's place. |
| `icons.markerX` | slider | `0` | -50 to 50, step 1 | Raid marker offset across | Moves it left or right from its place. |
| `icons.markerY` | slider | `0` | -50 to 50, step 1 | Raid marker offset up | Moves it up or down from its place. |
| `icons.readyCheck` | toggle | `true` | `true` or `false` | Ready checks | Shows each member's answer during a ready check. |
| `icons.statuses` | toggle | `true` | `true` or `false` | Resurrection, summon and AFK | Shows these states in the ready-check space. Off leaves only ready checks. |
| `icons.afk` | toggle | `true` | `true` or `false` | AFK indicator | Marks members who are away from their keyboard. |
| `icons.resurrection` | toggle | `true` | `true` or `false` | Incoming resurrection | Marks members with a resurrection on the way. |
| `icons.summon` | toggle | `true` | `true` or `false` | Incoming summon | Marks members with a summon on the way. |
| `icons.readyPlace` | dropdown | `"AUTO"` | `"AUTO"` Automatic, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Ready check place | Where on the health bar the ready check, resurrection, summon and AFK icons sit. |
| `icons.readySize` | slider | `0` | 0 to 40, step 1 | Ready check size | The size of those icons; 0 sizes them to the bar. |
| `icons.readyX` | slider | `0` | -50 to 50, step 1 | Ready check offset across | Moves it left or right from its place. |
| `icons.readyY` | slider | `0` | -50 to 50, step 1 | Ready check offset up | Moves it up or down from its place. |
| `icons.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords on members who are in combat. |
| `icons.combatPlace` | dropdown | `"LEFT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Combat icon place | Where on the health bar the combat icon sits. |
| `icons.combatSize` | slider | `14` | 8 to 40, step 1 | Combat icon size | The size of the combat icon. |
| `icons.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon offset across | Moves it left or right from its place. |
| `icons.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon offset up | Moves it up or down from its place. |
| `icons.combatClass` | toggle | `false` | `true` or `false` | Class-coloured combat icon | Tints the combat icon in the member's class colour. |
| `threat.enabled` | toggle | `true` | `true` or `false` | Threat border | Draws a border in the threat colour around members with aggro. |
| `threat.shapes` | toggle | `true` | `true` or `false` | Threat shapes | Adds a tick, triangle or square beside the threat border. Off keeps the border alone. |
| `threat.edge` | toggle | `false` | `true` or `false` | Threat edge | Colours a tiled frame's own edge in the threat colour; rows without a tile keep the border. |
| `auras.enabled` | toggle | `true` | `true` or `false` | Debuff icons | Shows a few debuffs on each frame. |
| `auras.typeLetters` | toggle | `true` | `true` or `false` | Debuff type letters | Adds M, C, D, P or E when the game knows the debuff type. Off keeps the usual border. |
| `auras.stacks` | toggle | `true` | `true` or `false` | Stacks | Shows how many times a debuff has stacked. |
| `auras.countX` | slider | `0` | -20 to 20, step 1 | Stack offset across | Moves it left or right from its place. |
| `auras.countY` | slider | `0` | -20 to 20, step 1 | Stack offset up | Moves it up or down from its place. |
| `auras.timers` | toggle | `false` | `true` or `false` | Time left | Shows the time left on each aura. |
| `auras.timerSize` | slider | `0` | 0 to 24, step 1 | Time left size | The size of the time left; 0 sizes it to the icon. |
| `auras.timerX` | slider | `0` | -20 to 20, step 1 | Time left offset across | Moves it left or right from its place. |
| `auras.timerY` | slider | `0` | -20 to 20, step 1 | Time left offset up | Moves it up or down from its place. |
| `auras.expiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `auras.filter` | dropdown | `"ALL"` | `"ALL"` All debuffs, `"RAID"` Debuffs Blizzard's raid frames show, `"DISPELLABLE"` Debuffs you can dispel, `"BOSS"` Boss debuffs, `"ROLE"` Role debuffs, `"CROWD_CONTROL"` Crowd control, `"IMPORTANT"` Important debuffs | Which debuffs | All debuffs, the ones raid frames show, the ones you can dispel, or one kind. |
| `auras.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `auras.sort` | dropdown | `""` | `""` Current style, `"time"` Time left, `"name"` Name, `"applied"` Order applied | Sort by | The order the icons are shown in. |
| `auras.source` | dropdown | `"ANY"` | `"ANY"` Anyone, `"NPC"` Enemies, not players, `"PLAYERS"` Players and their pets | Debuffs from | Debuffs from anyone, only from enemies, or only from players and their pets. |
| `auras.canApply` | toggle | `false` | `true` or `false` | Only debuffs you can apply | Shows only debuffs your class can put on a target. |
| `auras.magic` | toggle | `true` | `true` or `false` | Magic debuffs | Shows debuffs of this type; off leaves them out of every debuff row. |
| `auras.curse` | toggle | `true` | `true` or `false` | Curse debuffs | Shows debuffs of this type; off leaves them out of every debuff row. |
| `auras.poison` | toggle | `true` | `true` or `false` | Poison debuffs | Shows debuffs of this type; off leaves them out of every debuff row. |
| `auras.disease` | toggle | `true` | `true` or `false` | Disease debuffs | Shows debuffs of this type; off leaves them out of every debuff row. |
| `auras.bleed` | toggle | `true` | `true` or `false` | Bleed debuffs | Shows debuffs of this type; off leaves them out of every debuff row. |
| `auras.typeMode` | dropdown | `"HIDE"` | `"HIDE"` Leave out the types switched off, `"ONLY"` Only the types switched on | Debuff types | Leaves out the types switched off, or shows only debuffs of the types switched on. |
| `auras.lasting` | toggle | `true` | `true` or `false` | Debuffs that last until removed | Shows debuffs that never expire; off leaves them out of every debuff row. |
| `auras.swipe` | toggle | `true` | `true` or `false` | Duration swipe | Darkens each debuff icon as it runs out. |
| `auras.zoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Icon zoom | How far into its artwork each debuff and heal icon crops. |
| `auras.zoomEach` | toggle | `false` | `true` or `false` | Zoom for each kind | Gives boss debuff and heal icons a zoom of their own. |
| `auras.bossZoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Boss debuff zoom | How far into its artwork the boss debuff icon crops. |
| `buffs.zoom` | slider | `0.07` | 0 to 0.2, step 0.01 | Heal icon zoom | How far into its artwork each heal icon crops. |
| `auras.tooltips` | toggle | `true` | `true` or `false` | Debuff tooltips | Shows a debuff's tooltip when you point at its icon. |
| `auras.tipCombat` | toggle | `true` | `true` or `false` | Aura tooltips in combat | Off keeps debuff, heal and indicator tooltips hidden while you are in combat. |
| `auras.tipCursor` | toggle | `false` | `true` or `false` | Aura tooltips at the cursor | Shows debuff, heal and indicator tooltips at the mouse pointer. |
| `auras.textOutline` | dropdown | `"OUTLINE"` | `"NONE"` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Icon text outline | The outline of the stack count and time left on debuff, heal and indicator icons. |
| `auras.dispelHighlight` | toggle | `true` | `true` or `false` | Dispel highlight | Outlines a frame in the debuff type's colour when it can be dispelled. |
| `auras.dispelFilter` | dropdown | `"PLAYER"` | `"PLAYER"` Debuffs you can dispel, `"GROUP"` Debuffs anyone in the group can dispel | Highlight debuffs | Highlights debuffs you can dispel, or ones anyone in the group can. |
| `auras.dispelAlpha` | slider | `0.16` | 0 to 0.5, step 0.02 | Highlight fill opacity | How strongly the debuff type's colour tints the frame. |
| `auras.dispelLines` | slider | `2` | 0 to 2, step 1 | Highlight outline | The highlight's outline: two lines, one, or none for the tint alone. |
| `auras.dispelUnder` | toggle | `false` | `true` or `false` | Highlight under the bar's fills | Draws the dispel tint under heal absorbs, shields and incoming heals, so they read through it. |
| `auras.priority1` | dropdown | `"DISPEL"` | `"BOSS"` Boss debuffs, `"IMPORTANT"` Important debuffs, `"DISPEL"` Debuffs you can dispel, `"OTHER"` Other debuffs | Priority 1 | Which debuffs take this place in the row; a repeat counts once. |
| `auras.priority2` | dropdown | `"BOSS"` | `"BOSS"` Boss debuffs, `"IMPORTANT"` Important debuffs, `"DISPEL"` Debuffs you can dispel, `"OTHER"` Other debuffs | Priority 2 | Which debuffs take this place in the row; a repeat counts once. |
| `auras.priority3` | dropdown | `"IMPORTANT"` | `"BOSS"` Boss debuffs, `"IMPORTANT"` Important debuffs, `"DISPEL"` Debuffs you can dispel, `"OTHER"` Other debuffs | Priority 3 | Which debuffs take this place in the row; a repeat counts once. |
| `auras.priority4` | dropdown | `"OTHER"` | `"BOSS"` Boss debuffs, `"IMPORTANT"` Important debuffs, `"DISPEL"` Debuffs you can dispel, `"OTHER"` Other debuffs | Priority 4 | Which debuffs take this place in the row; a repeat counts once. |
| `auras.glow` | toggle | `true` | `true` or `false` | Glow on boss and important debuffs | A red glow around a member with a boss or important debuff. |
| `indicator1.category` | dropdown | `"EXTERNAL"` | `"OFF"` Off, `"EXTERNAL"` External defensives, `"BIG_DEFENSIVE"` Big defensives, `"HOTS"` Your heals over time, `"IMPORTANT"` Important buffs, `"CROWD_CONTROL"` Crowd control, `"BOSS"` Boss debuffs, `"DISPEL"` Debuffs anyone in the group can dispel, `"SPELLS"` Buffs you choose by spell ID | Indicator 1 | What this indicator shows; slots sharing a place sit side by side. |
| `indicator1.position` | dropdown | `"CENTER"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where on the frame the indicator sits. |
| `indicator1.show` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Show on | Shows this indicator on party and raid frames, or on one kind only. |
| `indicator1.role` | dropdown | `"ANY"` | `"ANY"` Any role, `"TANK"` Tank, `"HEALER"` Healer, `"DAMAGER"` Damage dealer | While you are | Shows this indicator only while your role is this one. |
| `indicator1.class` | dropdown | `"ANY"` | `"ANY"` Any class, `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Only for your class | Shows this indicator only while you play this class, so one profile suits each character. |
| `indicator1.size` | slider | `14` | 6 to 32, step 1 | Size | The indicator's icon size. |
| `indicator1.mine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `indicator1.x` | slider | `0` | -50 to 50, step 1 | Offset across | Moves it left or right from its place. |
| `indicator1.y` | slider | `0` | -50 to 50, step 1 | Offset up | Moves it up or down from its place. |
| `indicator1.style` | dropdown | `"ICON"` | `"ICON"` Icon, `"SQUARE"` Square, `"BAR"` Bar | Look | The aura's icon, a square in one colour, or a bar on the health bar's edge that drains as it ends. |
| `indicator1.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Colour | The colour of the square or bar. |
| `indicator1.thick` | slider | `4` | 1 to 20, step 1 | Bar thickness | How thick the bar is, never thicker than the health bar. |
| `indicator1.reverse` | toggle | `false` | `true` or `false` | Reverse fill | The bar fills from the other end. |
| `indicator1.over` | toggle | `false` | `true` or `false` | Bar over the debuff icons | Draws the bar over debuff and heal icons. Off, it sits under them, over the health bar. |
| `indicator1.spells` | text | `""` | text, up to 120 letters | Spell IDs | Buff spell IDs, separated by commas, such as 774, 139. |
| `indicator2.category` | dropdown | `"CROWD_CONTROL"` | `"OFF"` Off, `"EXTERNAL"` External defensives, `"BIG_DEFENSIVE"` Big defensives, `"HOTS"` Your heals over time, `"IMPORTANT"` Important buffs, `"CROWD_CONTROL"` Crowd control, `"BOSS"` Boss debuffs, `"DISPEL"` Debuffs anyone in the group can dispel, `"SPELLS"` Buffs you choose by spell ID | Indicator 2 | What this indicator shows; slots sharing a place sit side by side. |
| `indicator2.position` | dropdown | `"CENTER"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where on the frame the indicator sits. |
| `indicator2.show` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Show on | Shows this indicator on party and raid frames, or on one kind only. |
| `indicator2.role` | dropdown | `"ANY"` | `"ANY"` Any role, `"TANK"` Tank, `"HEALER"` Healer, `"DAMAGER"` Damage dealer | While you are | Shows this indicator only while your role is this one. |
| `indicator2.class` | dropdown | `"ANY"` | `"ANY"` Any class, `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Only for your class | Shows this indicator only while you play this class, so one profile suits each character. |
| `indicator2.size` | slider | `14` | 6 to 32, step 1 | Size | The indicator's icon size. |
| `indicator2.mine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `indicator2.x` | slider | `0` | -50 to 50, step 1 | Offset across | Moves it left or right from its place. |
| `indicator2.y` | slider | `0` | -50 to 50, step 1 | Offset up | Moves it up or down from its place. |
| `indicator2.style` | dropdown | `"ICON"` | `"ICON"` Icon, `"SQUARE"` Square, `"BAR"` Bar | Look | The aura's icon, a square in one colour, or a bar on the health bar's edge that drains as it ends. |
| `indicator2.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Colour | The colour of the square or bar. |
| `indicator2.thick` | slider | `4` | 1 to 20, step 1 | Bar thickness | How thick the bar is, never thicker than the health bar. |
| `indicator2.reverse` | toggle | `false` | `true` or `false` | Reverse fill | The bar fills from the other end. |
| `indicator2.over` | toggle | `false` | `true` or `false` | Bar over the debuff icons | Draws the bar over debuff and heal icons. Off, it sits under them, over the health bar. |
| `indicator2.spells` | text | `""` | text, up to 120 letters | Spell IDs | Buff spell IDs, separated by commas, such as 774, 139. |
| `indicator3.category` | dropdown | `"BIG_DEFENSIVE"` | `"OFF"` Off, `"EXTERNAL"` External defensives, `"BIG_DEFENSIVE"` Big defensives, `"HOTS"` Your heals over time, `"IMPORTANT"` Important buffs, `"CROWD_CONTROL"` Crowd control, `"BOSS"` Boss debuffs, `"DISPEL"` Debuffs anyone in the group can dispel, `"SPELLS"` Buffs you choose by spell ID | Indicator 3 | What this indicator shows; slots sharing a place sit side by side. |
| `indicator3.position` | dropdown | `"BOTTOMRIGHT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where on the frame the indicator sits. |
| `indicator3.show` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Show on | Shows this indicator on party and raid frames, or on one kind only. |
| `indicator3.role` | dropdown | `"ANY"` | `"ANY"` Any role, `"TANK"` Tank, `"HEALER"` Healer, `"DAMAGER"` Damage dealer | While you are | Shows this indicator only while your role is this one. |
| `indicator3.class` | dropdown | `"ANY"` | `"ANY"` Any class, `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Only for your class | Shows this indicator only while you play this class, so one profile suits each character. |
| `indicator3.size` | slider | `14` | 6 to 32, step 1 | Size | The indicator's icon size. |
| `indicator3.mine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `indicator3.x` | slider | `0` | -50 to 50, step 1 | Offset across | Moves it left or right from its place. |
| `indicator3.y` | slider | `0` | -50 to 50, step 1 | Offset up | Moves it up or down from its place. |
| `indicator3.style` | dropdown | `"ICON"` | `"ICON"` Icon, `"SQUARE"` Square, `"BAR"` Bar | Look | The aura's icon, a square in one colour, or a bar on the health bar's edge that drains as it ends. |
| `indicator3.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Colour | The colour of the square or bar. |
| `indicator3.thick` | slider | `4` | 1 to 20, step 1 | Bar thickness | How thick the bar is, never thicker than the health bar. |
| `indicator3.reverse` | toggle | `false` | `true` or `false` | Reverse fill | The bar fills from the other end. |
| `indicator3.over` | toggle | `false` | `true` or `false` | Bar over the debuff icons | Draws the bar over debuff and heal icons. Off, it sits under them, over the health bar. |
| `indicator3.spells` | text | `""` | text, up to 120 letters | Spell IDs | Buff spell IDs, separated by commas, such as 774, 139. |
| `indicator4.category` | dropdown | `"OFF"` | `"OFF"` Off, `"EXTERNAL"` External defensives, `"BIG_DEFENSIVE"` Big defensives, `"HOTS"` Your heals over time, `"IMPORTANT"` Important buffs, `"CROWD_CONTROL"` Crowd control, `"BOSS"` Boss debuffs, `"DISPEL"` Debuffs anyone in the group can dispel, `"SPELLS"` Buffs you choose by spell ID | Indicator 4 | What this indicator shows; slots sharing a place sit side by side. |
| `indicator4.position` | dropdown | `"TOPLEFT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where on the frame the indicator sits. |
| `indicator4.show` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Show on | Shows this indicator on party and raid frames, or on one kind only. |
| `indicator4.role` | dropdown | `"ANY"` | `"ANY"` Any role, `"TANK"` Tank, `"HEALER"` Healer, `"DAMAGER"` Damage dealer | While you are | Shows this indicator only while your role is this one. |
| `indicator4.class` | dropdown | `"ANY"` | `"ANY"` Any class, `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Only for your class | Shows this indicator only while you play this class, so one profile suits each character. |
| `indicator4.size` | slider | `14` | 6 to 32, step 1 | Size | The indicator's icon size. |
| `indicator4.mine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `indicator4.x` | slider | `0` | -50 to 50, step 1 | Offset across | Moves it left or right from its place. |
| `indicator4.y` | slider | `0` | -50 to 50, step 1 | Offset up | Moves it up or down from its place. |
| `indicator4.style` | dropdown | `"ICON"` | `"ICON"` Icon, `"SQUARE"` Square, `"BAR"` Bar | Look | The aura's icon, a square in one colour, or a bar on the health bar's edge that drains as it ends. |
| `indicator4.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Colour | The colour of the square or bar. |
| `indicator4.thick` | slider | `4` | 1 to 20, step 1 | Bar thickness | How thick the bar is, never thicker than the health bar. |
| `indicator4.reverse` | toggle | `false` | `true` or `false` | Reverse fill | The bar fills from the other end. |
| `indicator4.over` | toggle | `false` | `true` or `false` | Bar over the debuff icons | Draws the bar over debuff and heal icons. Off, it sits under them, over the health bar. |
| `indicator4.spells` | text | `""` | text, up to 120 letters | Spell IDs | Buff spell IDs, separated by commas, such as 774, 139. |
| `indicator5.category` | dropdown | `"OFF"` | `"OFF"` Off, `"EXTERNAL"` External defensives, `"BIG_DEFENSIVE"` Big defensives, `"HOTS"` Your heals over time, `"IMPORTANT"` Important buffs, `"CROWD_CONTROL"` Crowd control, `"BOSS"` Boss debuffs, `"DISPEL"` Debuffs anyone in the group can dispel, `"SPELLS"` Buffs you choose by spell ID | Indicator 5 | What this indicator shows; slots sharing a place sit side by side. |
| `indicator5.position` | dropdown | `"TOPLEFT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where on the frame the indicator sits. |
| `indicator5.show` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Show on | Shows this indicator on party and raid frames, or on one kind only. |
| `indicator5.role` | dropdown | `"ANY"` | `"ANY"` Any role, `"TANK"` Tank, `"HEALER"` Healer, `"DAMAGER"` Damage dealer | While you are | Shows this indicator only while your role is this one. |
| `indicator5.class` | dropdown | `"ANY"` | `"ANY"` Any class, `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Only for your class | Shows this indicator only while you play this class, so one profile suits each character. |
| `indicator5.size` | slider | `14` | 6 to 32, step 1 | Size | The indicator's icon size. |
| `indicator5.mine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `indicator5.x` | slider | `0` | -50 to 50, step 1 | Offset across | Moves it left or right from its place. |
| `indicator5.y` | slider | `0` | -50 to 50, step 1 | Offset up | Moves it up or down from its place. |
| `indicator5.style` | dropdown | `"ICON"` | `"ICON"` Icon, `"SQUARE"` Square, `"BAR"` Bar | Look | The aura's icon, a square in one colour, or a bar on the health bar's edge that drains as it ends. |
| `indicator5.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Colour | The colour of the square or bar. |
| `indicator5.thick` | slider | `4` | 1 to 20, step 1 | Bar thickness | How thick the bar is, never thicker than the health bar. |
| `indicator5.reverse` | toggle | `false` | `true` or `false` | Reverse fill | The bar fills from the other end. |
| `indicator5.over` | toggle | `false` | `true` or `false` | Bar over the debuff icons | Draws the bar over debuff and heal icons. Off, it sits under them, over the health bar. |
| `indicator5.spells` | text | `""` | text, up to 120 letters | Spell IDs | Buff spell IDs, separated by commas, such as 774, 139. |
| `indicator6.category` | dropdown | `"OFF"` | `"OFF"` Off, `"EXTERNAL"` External defensives, `"BIG_DEFENSIVE"` Big defensives, `"HOTS"` Your heals over time, `"IMPORTANT"` Important buffs, `"CROWD_CONTROL"` Crowd control, `"BOSS"` Boss debuffs, `"DISPEL"` Debuffs anyone in the group can dispel, `"SPELLS"` Buffs you choose by spell ID | Indicator 6 | What this indicator shows; slots sharing a place sit side by side. |
| `indicator6.position` | dropdown | `"TOPLEFT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where on the frame the indicator sits. |
| `indicator6.show` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Show on | Shows this indicator on party and raid frames, or on one kind only. |
| `indicator6.role` | dropdown | `"ANY"` | `"ANY"` Any role, `"TANK"` Tank, `"HEALER"` Healer, `"DAMAGER"` Damage dealer | While you are | Shows this indicator only while your role is this one. |
| `indicator6.class` | dropdown | `"ANY"` | `"ANY"` Any class, `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Only for your class | Shows this indicator only while you play this class, so one profile suits each character. |
| `indicator6.size` | slider | `14` | 6 to 32, step 1 | Size | The indicator's icon size. |
| `indicator6.mine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `indicator6.x` | slider | `0` | -50 to 50, step 1 | Offset across | Moves it left or right from its place. |
| `indicator6.y` | slider | `0` | -50 to 50, step 1 | Offset up | Moves it up or down from its place. |
| `indicator6.style` | dropdown | `"ICON"` | `"ICON"` Icon, `"SQUARE"` Square, `"BAR"` Bar | Look | The aura's icon, a square in one colour, or a bar on the health bar's edge that drains as it ends. |
| `indicator6.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Colour | The colour of the square or bar. |
| `indicator6.thick` | slider | `4` | 1 to 20, step 1 | Bar thickness | How thick the bar is, never thicker than the health bar. |
| `indicator6.reverse` | toggle | `false` | `true` or `false` | Reverse fill | The bar fills from the other end. |
| `indicator6.over` | toggle | `false` | `true` or `false` | Bar over the debuff icons | Draws the bar over debuff and heal icons. Off, it sits under them, over the health bar. |
| `indicator6.spells` | text | `""` | text, up to 120 letters | Spell IDs | Buff spell IDs, separated by commas, such as 774, 139. |
| `buffs.enabled` | toggle | `true` | `true` or `false` | Your heals over time | Shows your own heals over time and shields beside or under the health bar, never on it. |
| `buffs.tooltips` | toggle | `true` | `true` or `false` | Heal icon tooltips | Shows a heal's tooltip when you point at its icon. |
| `auto.size` | toggle | `true` | `true` or `false` | Size by raid size | Larger raid frames up to 10 players; over 25, shorter ones without power bars or health text. |
| `auto.smallMost` | slider | `10` | 5 to 14, step 1 | Larger frames up to | The most players a raid may have and still get the larger frames. |
| `auto.largeLeast` | slider | `26` | 21 to 40, step 1 | Compact frames from | The fewest players a raid needs for the compact frames. |
| `auto.customLeast` | slider | `0` | 0 to 40, step 1 | Own size from | From this many players, raid frames take the size below; 0 turns it off. Compact frames still win. |
| `auto.customWidth` | slider | `0` | 0 to 400, step 1 | Own size: width | The frames' width at this raid size; 0 sizes them automatically. |
| `auto.customHeight` | slider | `0` | 0 to 120, step 1 | Own size: height | The frames' height at this raid size; 0 sizes them automatically. |
| `auto.customX` | slider | `0` | -400 to 400, step 1 | Own size: X offset | Moves the raid frames right, or left below 0, at this raid size. |
| `auto.customY` | slider | `0` | -400 to 400, step 1 | Own size: Y offset | Moves the raid frames up, or down below 0, at this raid size. |
| `auto.shownOnly` | toggle | `false` | `true` or `false` | Count only shown groups | Sizes the raid by the members in the groups you show, not by everyone. |
| `auto.icons` | toggle | `false` | `true` or `false` | Resize icons with the frames | Debuff icons and indicators grow and shrink with the larger and compact frames. |
| `auto.heals` | toggle | `false` | `true` or `false` | Resize heal icons with the frames | Your heal icons grow and shrink with the larger and compact frames. |
| `auto.smallWidth` | slider | `0` | 0 to 400, step 1 | Larger frames: width | The frames' width at this raid size; 0 sizes them automatically. |
| `auto.smallHeight` | slider | `0` | 0 to 120, step 1 | Larger frames: height | The frames' height at this raid size; 0 sizes them automatically. |
| `auto.smallX` | slider | `0` | -400 to 400, step 1 | Larger frames: X offset | Moves the raid frames right, or left below 0, at this raid size. |
| `auto.smallY` | slider | `0` | -400 to 400, step 1 | Larger frames: Y offset | Moves the raid frames up, or down below 0, at this raid size. |
| `auto.largeWidth` | slider | `0` | 0 to 400, step 1 | Compact frames: width | The frames' width at this raid size; 0 sizes them automatically. |
| `auto.largeHeight` | slider | `0` | 0 to 120, step 1 | Compact frames: height | The frames' height at this raid size; 0 sizes them automatically. |
| `auto.largeX` | slider | `0` | -400 to 400, step 1 | Compact frames: X offset | Moves the raid frames right, or left below 0, at this raid size. |
| `auto.largeY` | slider | `0` | -400 to 400, step 1 | Compact frames: Y offset | Moves the raid frames up, or down below 0, at this raid size. |
| `auto.role` | toggle | `true` | `true` or `false` | Healer frames when you heal | As a healer: two dispellable debuffs first and three of your heals, on wider raid frames. |
| `clickCast.hint` | toggle | `true` | `true` or `false` | Click casting reminder | Points the tooltip to the game's Click Casting, which these frames use, until you bind a spell. |
| `tooltip.mode` | dropdown | `"ALWAYS"` | `"ALWAYS"` Always, `"COMBAT"` Out of combat, `"BOSS"` Out of boss fights, `"NEVER"` Never | Member tooltips | When the member's tooltip shows as you point at a frame. |
| `prediction.heals` | toggle | `true` | `true` or `false` | Incoming heals | Extends the health bar with heals on the way. |
| `prediction.healColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529, a = 0.5 }` | a colour { r, g, b, a }, each 0 to 1 | Incoming heal colour | The colour of incoming heals on the health bar. |
| `prediction.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows shields, such as Power Word: Shield, after the health. |
| `prediction.absorbColor` | color | `{ r = 1, g = 1, b = 1, a = 0.45 }` | a colour { r, g, b, a }, each 0 to 1 | Absorb colour | The colour of shields on the health bar. |
| `prediction.absorbPlace` | dropdown | `"FILL"` | `"FILL"` After the health, `"END"` Back from the bar's end | Absorb place | Draws shields after the health, or back from the bar's end. |
| `prediction.absorbStyle` | dropdown | `"SOLID"` | `"SOLID"` Solid, `"STRIPES"` Patterned | Absorb style | Draws shields as a solid fill or in the game's shield pattern. |
| `prediction.overshield` | toggle | `false` | `true` or `false` | Overshield | Draws the part of a shield larger than the missing health back over the health, from the bar's end. |
| `prediction.glow` | toggle | `false` | `true` or `false` | Shield glow | A bright line at the bar's end when a shield is bigger than the missing health. |
| `prediction.edge` | toggle | `false` | `true` or `false` | Shield edge | A bright line where a shield meets the health. |
| `prediction.shield` | toggle | `true` | `true` or `false` | Shield line | A thin line under the health bar for the whole shield, seen even at full health. |
| `prediction.shieldLines` | slider | `2` | 1 to 20, step 1 | Shield line thickness | How many pixels thick the shield line is. |
| `prediction.shieldPlace` | dropdown | `"BOTTOM"` | `"BOTTOM"` Bottom, `"TOP"` Top, `"LEFT"` Left, `"RIGHT"` Right | Shield line place | Which edge of the health bar the shield line runs along. |
| `prediction.shieldGrow` | dropdown | `"UP"` | `"UP"` Up, `"DOWN"` Down | Shield line growth | Which way a shield line on the left or right edge grows. |
| `prediction.healAbsorbs` | toggle | `true` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `prediction.healAbsorbColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098, a = 0.7 }` | a colour { r, g, b, a }, each 0 to 1 | Heal absorb colour | The colour of heal absorbs on the health bar. |
| `prediction.healAbsorbStyle` | dropdown | `"SOLID"` | `"SOLID"` Solid, `"STRIPES"` Patterned | Heal absorb style | Draws heal absorbs as a solid fill or in the game's heal absorb pattern. |
| `prediction.healAbsorbLine` | toggle | `false` | `true` or `false` | Heal absorb line | A thin line for the whole heal absorb on the edge across from the shield line. |
| `prediction.healAbsorbLines` | slider | `0` | 0 to 20, step 1 | Heal absorb line thickness | How many pixels thick the heal absorb line is; 0 matches the shield line. |
| `prediction.maxLoss` | dropdown | `"OFF"` | `"OFF"` Off, `"SOLID"` Solid, `"STRIPES"` Patterned | Lost maximum health | Marks the maximum health a debuff has taken away, at the bar's end. |
| `prediction.maxLossColor` | color | `{ r = 0, g = 0, b = 0, a = 0.6 }` | a colour { r, g, b, a }, each 0 to 1 | Lost maximum health colour | The colour and opacity of lost maximum health. |
| `prediction.backing` | slider | `1` | 0 to 1, step 0.05 | Backing opacity | How solid the fill under patterned shields, heal absorbs and lost maximum health is. |
| `prediction.backingOwn` | toggle | `false` | `true` or `false` | Own backings | Gives heal absorbs and lost maximum health a backing opacity each. |
| `prediction.healAbsorbBacking` | slider | `1` | 0 to 1, step 0.05 | Heal absorb backing | How solid the fill under patterned heal absorbs is. |
| `prediction.maxLossBacking` | slider | `1` | 0 to 1, step 0.05 | Lost maximum health backing | How solid the fill under patterned lost maximum health is. |
| `range.fade` | toggle | `true` | `true` or `false` | Fade out of range | Fades members who are too far away to heal. |
| `range.alpha` | slider | `0.4` | 0.1 to 1, step 0.05 | Out of range opacity | How faint a member out of range looks. |
| `range.alphaReadable` | slider | `0.7` | 0.1 to 1, step 0.05 | Out of range opacity | How faint a member out of range looks. |
| `accent.source` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Highlight colour | The colour that marks your target and the frame under the mouse. |
| `accent.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom highlight colour | The highlight colour when it uses a custom colour. |
| `accent.hover` | toggle | `true` | `true` or `false` | Hover highlight | Lights the frame's edge under the mouse. |
| `accent.hoverLines` | slider | `1` | 1 to 2, step 1 | Hover highlight lines | The hover highlight's thickness: one line or two. |
| `accent.target` | toggle | `true` | `true` or `false` | Highlight the target | Rings the frame of the member you target. |
| `accent.targetLines` | slider | `2` | 1 to 2, step 1 | Target ring lines | The target ring's thickness: two lines or one. |
| `reminders.place` | dropdown | `"NONE"` | `"NONE"` Off, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Missing buffs | Shows a buff you can cast on members who lack it, except while the game hides auras. |
| `reminders.size` | slider | `14` | 8 to 40, step 1 | Missing buff size | The missing buff icon's size. |
| `reminders.fortitude` | toggle | `true` | `true` or `false` | Fortitude | Reminds you of this buff; only buffs you know show. |
| `reminders.fortitudeWho` | dropdown | `"EVERYONE"` | `"EVERYONE"` Everyone, `"TANK"` Tanks, `"HEALER"` Healers, `"DAMAGER"` Damage dealers, `"MANA"` Mana users, `"NOT_TANK"` Everyone but tanks | Who needs Fortitude | Who it shows on. Members with no role count as damage dealers; Tanks adds you while no one tanks. |
| `reminders.wild` | toggle | `true` | `true` or `false` | Mark of the Wild | Reminds you of this buff; only buffs you know show. |
| `reminders.wildWho` | dropdown | `"EVERYONE"` | `"EVERYONE"` Everyone, `"TANK"` Tanks, `"HEALER"` Healers, `"DAMAGER"` Damage dealers, `"MANA"` Mana users, `"NOT_TANK"` Everyone but tanks | Who needs Mark of the Wild | Who it shows on. Members with no role count as damage dealers; Tanks adds you while no one tanks. |
| `reminders.intellect` | toggle | `true` | `true` or `false` | Arcane Intellect | Reminds you of this buff; only buffs you know show. |
| `reminders.intellectWho` | dropdown | `"MANA"` | `"EVERYONE"` Everyone, `"TANK"` Tanks, `"HEALER"` Healers, `"DAMAGER"` Damage dealers, `"MANA"` Mana users, `"NOT_TANK"` Everyone but tanks | Who needs Arcane Intellect | Who it shows on. Members with no role count as damage dealers; Tanks adds you while no one tanks. |
| `reminders.spirit` | toggle | `true` | `true` or `false` | Divine Spirit | Reminds you of this buff; only buffs you know show. |
| `reminders.spiritWho` | dropdown | `"MANA"` | `"EVERYONE"` Everyone, `"TANK"` Tanks, `"HEALER"` Healers, `"DAMAGER"` Damage dealers, `"MANA"` Mana users, `"NOT_TANK"` Everyone but tanks | Who needs Divine Spirit | Who it shows on. Members with no role count as damage dealers; Tanks adds you while no one tanks. |
| `reminders.thorns` | toggle | `true` | `true` or `false` | Thorns | Reminds you of this buff; only buffs you know show. |
| `reminders.thornsWho` | dropdown | `"EVERYONE"` | `"EVERYONE"` Everyone, `"TANK"` Tanks, `"HEALER"` Healers, `"DAMAGER"` Damage dealers, `"MANA"` Mana users, `"NOT_TANK"` Everyone but tanks | Who needs Thorns | Who it shows on. Members with no role count as damage dealers; Tanks adds you while no one tanks. |
| `reminders.salvation` | toggle | `true` | `true` or `false` | Salvation | Reminds you of this buff; only buffs you know show. |
| `reminders.salvationWho` | dropdown | `"NOT_TANK"` | `"EVERYONE"` Everyone, `"TANK"` Tanks, `"HEALER"` Healers, `"DAMAGER"` Damage dealers, `"MANA"` Mana users, `"NOT_TANK"` Everyone but tanks | Who needs Salvation | Who it shows on. Members with no role count as damage dealers; Tanks adds you while no one tanks. |
| `reminders.tankBlessing` | dropdown | `"NONE"` | `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for tanks | The blessing a paladin is reminded of on this role; members with no role count as damage dealers. |
| `reminders.healerBlessing` | dropdown | `"NONE"` | `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for healers | The blessing a paladin is reminded of on this role; members with no role count as damage dealers. |
| `reminders.damageBlessing` | dropdown | `"NONE"` | `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for damage dealers | The blessing a paladin is reminded of on this role; members with no role count as damage dealers. |
| `reminders.blessWARRIOR` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for WARRIOR | Replaces the role's blessing on members of this class. |
| `reminders.blessPALADIN` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for PALADIN | Replaces the role's blessing on members of this class. |
| `reminders.blessPRIEST` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for PRIEST | Replaces the role's blessing on members of this class. |
| `reminders.blessSHAMAN` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for SHAMAN | Replaces the role's blessing on members of this class. |
| `reminders.blessDRUID` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for DRUID | Replaces the role's blessing on members of this class. |
| `reminders.blessROGUE` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for ROGUE | Replaces the role's blessing on members of this class. |
| `reminders.blessMAGE` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for MAGE | Replaces the role's blessing on members of this class. |
| `reminders.blessWARLOCK` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for WARLOCK | Replaces the role's blessing on members of this class. |
| `reminders.blessHUNTER` | dropdown | `"ROLE"` | `"ROLE"` Like their role, `"NONE"` Off, `"MIGHT"` Blessing of Might, `"WISDOM"` Blessing of Wisdom, `"KINGS"` Blessing of Kings | Blessing for HUNTER | Replaces the role's blessing on members of this class. |
| `reminders.glow` | toggle | `false` | `true` or `false` | Missing buff glow | A soft glow round the missing buff icon, so it catches the eye. |
| `reminders.x` | slider | `0` | -50 to 50, step 1 | Missing buff offset across | Moves it left or right from its place. |
| `reminders.y` | slider | `0` | -50 to 50, step 1 | Missing buff offset up | Moves it up or down from its place. |
| `status.place` | dropdown | `"AUTO"` | `"AUTO"` With the health text, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Status text place | Where Dead, Ghost and Offline sit on the health bar. |
| `status.size` | slider | `0` | 0 to 30, step 1 | Status text size | The size of Dead, Ghost and Offline; 0 uses the health text's size. |
| `status.x` | slider | `0` | -50 to 50, step 1 | Status text offset across | Moves it left or right from its place. |
| `status.y` | slider | `0` | -50 to 50, step 1 | Status text offset up | Moves it up or down from its place. |
| `dispel.icon` | dropdown | `"NONE"` | `"NONE"` Off, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Dispel type icon | Shows the type icon of a debuff you can dispel on the health bar. Off shows none. |
| `dispel.iconSize` | slider | `14` | 8 to 40, step 1 | Dispel type icon size | The dispel type icon's size. |
| `dispel.x` | slider | `0` | -50 to 50, step 1 | Dispel type icon offset across | Moves it left or right from its place. |
| `dispel.y` | slider | `0` | -50 to 50, step 1 | Dispel type icon offset up | Moves it up or down from its place. |
| `dispel.iconBorder` | toggle | `true` | `true` or `false` | Debuff type border | Outlines each debuff icon in its type's colour. Off keeps the plain border. |
| `dispel.custom` | toggle | `false` | `true` or `false` | Own dispel colours | Colours the highlight, the debuff borders and the type icon in the colours below. |
| `dispel.magic` | color | `{ r = 0.2, g = 0.6, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Magic colour | The colour of this debuff type. |
| `dispel.curse` | color | `{ r = 0.6, g = 0, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Curse colour | The colour of this debuff type. |
| `dispel.poison` | color | `{ r = 0, g = 0.6, b = 0 }` | a colour { r, g, b }, each 0 to 1 | Poison colour | The colour of this debuff type. |
| `dispel.disease` | color | `{ r = 0.6, g = 0.4, b = 0 }` | a colour { r, g, b }, each 0 to 1 | Disease colour | The colour of this debuff type. |
| `dispel.bleed` | color | `{ r = 0.8, g = 0.1, b = 0.1 }` | a colour { r, g, b }, each 0 to 1 | Bleed colour | The colour of this debuff type. |
| `names.align` | dropdown | `"AUTO"` | `"AUTO"` Automatic, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Name alignment | Lines names above the bar up at the left, centre or right; Automatic keeps today's place. |
| `names.divider` | toggle | `false` | `true` or `false` | Name divider | A thin line between the name and the health bar. |
| `names.dividerAccent` | toggle | `false` | `true` or `false` | Divider in the highlight colour | Draws the divider in the hover and target highlight colour. |
| `names.height` | slider | `0` | 0 to 40, step 1 | Name line height | The height of the name line above the bar; 0 sizes it to the name. |
| `names.bottom` | toggle | `false` | `true` or `false` | Name under the bar | Puts the name line under the health and power bars instead of above them. |
| `names.x` | slider | `0` | -50 to 50, step 1 | Name offset across | Moves it left or right from its place. |
| `names.y` | slider | `0` | -50 to 50, step 1 | Name offset up | Moves it up or down from its place. |
| `numbers.show` | toggle | `false` | `true` or `false` | Group numbers | Numbers each raid group above its frames while raid frames sit in groups. |
| `numbers.size` | slider | `8` | 6 to 30, step 1 | Group number size | The size of the group numbers. |
| `numbers.x` | slider | `0` | -50 to 50, step 1 | Group number offset across | Moves it left or right from its place. |
| `numbers.y` | slider | `0` | -50 to 50, step 1 | Group number offset up | Moves it up or down from its place. |
| `mana.mode` | dropdown | `"NONE"` | `"NONE"` Off, `"PARTY"` In a party, `"RAID"` In a raid, `"BOTH"` In a party or raid | Healer mana | A movable list of your group's healers and their mana. Place it in Layout Mode. |
| `mana.size` | slider | `12` | 8 to 24, step 1 | Healer mana text size | The size of each healer's line. |
| `mana.spacing` | slider | `2` | 0 to 12, step 1 | Healer mana spacing | The gap between healers' lines. |
| `mana.align` | dropdown | `"LEFT"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Healer mana alignment | Lines the healers' lines up at the left, centre or right. |
| `mana.growth` | dropdown | `"DOWN"` | `"DOWN"` Down, `"UP"` Up | Healer mana growth | Which way the list grows as healers join. |
| `mana.names` | toggle | `true` | `true` or `false` | Healer names in a raid | Puts each healer's name before the mana in a raid; a party shows the mana alone. |
| `mana.colorSource` | dropdown | `"power"` | `"power"` Power type colour, `"custom"` Custom colour | Healer mana colour | Colours the mana in the mana colour or in one colour. |
| `mana.color` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom healer mana colour | The mana's colour when it uses a custom colour. |
| `label.enabled` | toggle | `false` | `true` or `false` | Your group label | A movable label with your raid group's number. Place it in Layout Mode. |
| `label.format` | dropdown | `"FULL"` | `"NUMBER"` 3, `"FULL"` 3 | Label text | The number alone, or the word Group with it. |
| `label.size` | slider | `14` | 6 to 40, step 1 | Label text size | The size of the label's text. |
| `label.padding` | slider | `4` | 0 to 20, step 1 | Label padding | The room between the label's text and its plate. |
| `label.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Label text colour | The colour of the label's text. |
| `pets.enabled` | toggle | `false` | `true` or `false` | Pet frames | Your group's pets in frames of their own. Place them in Layout Mode, or attach them to a side. |
| `pets.nameColor` | dropdown | `"raid"` | `"raid"` Like the raid frames, `"text"` Text colour, `"custom"` Custom colour | Pet name colour | Colours pet names like the raid frames' names, in the text colour or in one colour. |
| `pets.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom pet name colour | The pet names' colour when they use a custom colour. |
| `pets.beside` | toggle | `false` | `true` or `false` | Party pets beside their owners | In a party, each pet shows beside its owner, past any target frame; raids keep the pet frames. |
| `pets.width` | slider | `0` | -50 to 100, step 1 | Extra width | Widens these frames from the raid frames' width, or narrows them below 0. |
| `pets.height` | slider | `0` | -20 to 100, step 1 | Extra height | Makes these frames taller than the raid frames, or shorter below 0. |
| `pets.icons` | toggle | `false` | `true` or `false` | Resize icons with the frames | Debuff, heal and indicator icons grow and shrink with these frames' extra height. |
| `tanks.enabled` | toggle | `false` | `true` or `false` | Tank frames | The raid's tanks again in frames of their own, in a raid. Place them in Layout Mode. |
| `tanks.growth` | dropdown | `"DOWN"` | `"DOWN"` Down, `"UP"` Up, `"RIGHT"` Right, `"LEFT"` Left | Growth | Which way the next frame goes. |
| `tanks.wrap` | dropdown | `"RIGHT"` | `"DOWN"` Down, `"UP"` Up, `"RIGHT"` Right, `"LEFT"` Left | Wrap direction | Which way a new column or row goes once Wrap after is set. |
| `tanks.wrapAfter` | slider | `0` | 0 to 8, step 1 | Wrap after | How many frames fill a line before the next; 0 keeps them in one line. |
| `tanks.excludeSelf` | toggle | `false` | `true` or `false` | Leave yourself out | Keeps your own frame out of the tank frames. Changes in combat follow when it ends. |
| `tanks.width` | slider | `0` | -50 to 100, step 1 | Extra width | Widens these frames from the raid frames' width, or narrows them below 0. |
| `tanks.height` | slider | `0` | -20 to 100, step 1 | Extra height | Makes these frames taller than the raid frames, or shorter below 0. |
| `tanks.icons` | toggle | `false` | `true` or `false` | Resize icons with the frames | Debuff, heal and indicator icons grow and shrink with these frames' extra height. |
| `boss.display` | dropdown | `"NEVER"` | `"NEVER"` Never, `"HEALERS"` While you heal, `"ALWAYS"` Always | Friendly boss frames | Frames for bosses you can help, such as one to heal, in a raid. Place them in Layout Mode. |
| `boss.dungeons` | toggle | `false` | `true` or `false` | Show in dungeons | Also shows friendly bosses in a party, not only in a raid. |
| `boss.colorSource` | dropdown | `"reaction"` | `"reaction"` Friendly colour, `"raid"` Like the raid frames | Boss bar colour | Colours the bars in the friendly colour, or like the raid frames' bars. |
| `boss.width` | slider | `0` | -50 to 100, step 1 | Extra width | Widens these frames from the raid frames' width, or narrows them below 0. |
| `boss.height` | slider | `0` | -20 to 100, step 1 | Extra height | Makes these frames taller than the raid frames, or shorter below 0. |
| `boss.icons` | toggle | `false` | `true` or `false` | Resize icons with the frames | Debuff, heal and indicator icons grow and shrink with these frames' extra height. |
| `sort.classFirst` | toggle | `false` | `true` or `false` | Sort by class first | Sorts each group's members by the class order below; role order still comes first. |
| `sort.classFirstIn` | dropdown | `"BOTH"` | `"BOTH"` Party and raid frames, `"PARTY"` Party frames, `"RAID"` Raid frames | Sort by class first in | Sorts party frames, raid frames or both by class first. |
| `sort.class1` | dropdown | `"WARRIOR"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 1 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class2` | dropdown | `"PALADIN"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 2 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class3` | dropdown | `"PRIEST"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 3 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class4` | dropdown | `"SHAMAN"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 4 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class5` | dropdown | `"DRUID"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 5 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class6` | dropdown | `"ROGUE"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 6 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class7` | dropdown | `"MAGE"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 7 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class8` | dropdown | `"WARLOCK"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 8 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.class9` | dropdown | `"HUNTER"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Class 9 | Which class takes this place; a repeat's place goes to the class the list leaves out. |
| `sort.partyOwn` | toggle | `false` | `true` or `false` | Own party class order | Party frames follow a class order of their own; off, they follow the list above. |
| `sort.partyClass1` | dropdown | `"WARRIOR"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 1 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass2` | dropdown | `"PALADIN"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 2 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass3` | dropdown | `"PRIEST"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 3 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass4` | dropdown | `"SHAMAN"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 4 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass5` | dropdown | `"DRUID"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 5 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass6` | dropdown | `"ROGUE"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 6 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass7` | dropdown | `"MAGE"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 7 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass8` | dropdown | `"WARLOCK"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 8 | The class in this place on party frames; a repeat's place goes to the one left out. |
| `sort.partyClass9` | dropdown | `"HUNTER"` | `"WARRIOR"` WARRIOR, `"PALADIN"` PALADIN, `"PRIEST"` PRIEST, `"SHAMAN"` SHAMAN, `"DRUID"` DRUID, `"ROGUE"` ROGUE, `"MAGE"` MAGE, `"WARLOCK"` WARLOCK, `"HUNTER"` HUNTER | Party class 9 | The class in this place on party frames; a repeat's place goes to the one left out. |

## Meters

Saved as `KstyleUIDB.profiles[<profile>].Meters.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `nameplateRows` | toggle | `true` | `true` or `false` | Nameplate-style meter rows | Match meter rows to nameplates. Off restores the previous rows and separate threat appearance. |
| `lineBars` | toggle | `false` | `true` or `false` | Thin-line bars | Meter rows draw 2-unit lines under their names, like the thin-line frames. |
| `bareCard` | toggle | `false` | `true` or `false` | Bare card | Meter cards drop their glass for a soft backing, like the thin-line cards. |
| `followRole` | toggle | `true` | `true` or `false` | Show the meter for my role | Follows your group role, then spec role, after combat. Off restores the manual show switches. |
| `roles.TANK` | dropdown | `"threat"` | `"damage"` Damage, `"threat"` Threat, `"both"` Both | Tank | The meter to show while tanking. This overrides the manual show switches. |
| `roles.HEALER` | dropdown | `"damage"` | `"damage"` Damage, `"threat"` Threat, `"both"` Both | Healer | The meter to show while healing. This overrides the manual show switches. |
| `roles.DAMAGER` | dropdown | `"damage"` | `"damage"` Damage, `"threat"` Threat, `"both"` Both | Meter while dealing damage | Both shows a threat card next to the damage meter. |
| `fitCards` | toggle | `true` | `true` or `false` | Fit meter cards to rows | Fit cards to their rows, with a three-row minimum. Off restores the previous card heights. |
| `instrumentNames` | toggle | `true` | `true` or `false` | Instrument row names | Use compact sans capitals for Medallions meter names. Off restores the original face. |
| `accent` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent colour | The colour of the meters' title marks: the class colour or one you pick. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The accent colour the meters use when the accent is custom. |
| `damage.shown` | toggle | `true` | `true` or `false` | Show the damage meter | Shows the Damage Meter in KstyleUI's style when role-based meters are off, or overrides Details. |
| `damage.mode` | dropdown | `"auto"` | `"auto"` Automatic: Blizzard's, restyled, `"window"` KstyleUI window, `"skin"` Restyle Blizzard's window | Style | Automatic picks once, at login, the window that shows numbers in combat on this client. |
| `damage.meter` | dropdown | `"DamageDone"` | `"DamageDone"` Damage done, `"Dps"` Damage per second, `"HealingDone"` Healing done, `"Hps"` Healing per second, `"Absorbs"` Absorbs, `"Interrupts"` Interrupts, `"Dispels"` Dispels, `"DamageTaken"` Damage taken, `"AvoidableDamageTaken"` Avoidable damage taken, `"Deaths"` Deaths, `"EnemyDamageTaken"` Enemy damage taken | Show | What the window measures. Click its title to switch between damage and healing in game. |
| `damage.session` | dropdown | `"Current"` | `"Current"` Current fight, `"Previous"` Previous fight, `"Overall"` Overall | Fight | The current fight, the one before it, or every fight. Right-click the meter to switch. |
| `damage2.shown` | toggle | `false` | `true` or `false` | Second damage window | Shows another damage meter with its own Show and Fight. Move it in Layout Mode. |
| `damage2.meter` | dropdown | `"HealingDone"` | `"DamageDone"` Damage done, `"Dps"` Damage per second, `"HealingDone"` Healing done, `"Hps"` Healing per second, `"Absorbs"` Absorbs, `"Interrupts"` Interrupts, `"Dispels"` Dispels, `"DamageTaken"` Damage taken, `"AvoidableDamageTaken"` Avoidable damage taken, `"Deaths"` Deaths, `"EnemyDamageTaken"` Enemy damage taken | Show | What the window measures. Click its title to switch between damage and healing in game. |
| `damage2.session` | dropdown | `"Current"` | `"Current"` Current fight, `"Previous"` Previous fight, `"Overall"` Overall | Fight | The current fight, the one before it, or every fight. Right-click the meter to switch. |
| `damage.group` | toggle | `false` | `true` or `false` | Only in a group | Hides the damage meter while you play alone, in either style. |
| `damage.percent` | toggle | `true` | `true` or `false` | Show percentages | Shows each share of the total, when the game lets addons read it. |
| `damage.icons` | toggle | `true` | `true` or `false` | Show icons | Shows each player's class or each spell's icon at the start of its row. |
| `damage.iconZoom` | slider | `0.08` | 0 to 0.2, step 0.01 | Icon zoom | How much of the icon's edge is cropped. |
| `damage.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `damage.colorSource` | dropdown | `"school"` | `"school"` By spell school, `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `damage.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `damage.rowHeight` | slider | `18` | 10 to 40, step 1 | Bar height | The height of each bar, in interface units. |
| `damage.fill` | dropdown | `"left"` | `"left"` From the left, `"right"` From the right | Bar direction | The side the bars grow from. |
| `damage.spacing` | slider | `3` | 0 to 12, step 1 | Row spacing | The gap between rows. |
| `damage.title` | toggle | `true` | `true` or `false` | Show the title | Shows the meter's name and column heading above the rows. |
| `damage.titleSize` | slider | `11` | 6 to 24, step 1 | Title size | How large the title and column heading are. |
| `damage.font` | dropdown | `""` | one of choice list 3 (end of this file) | Font | The typeface of the text. The interface font follows the Appearance page. |
| `damage.fontSize` | slider | `12` | 6 to 24, step 1 | Text size | How large the text is, in units at the 1080 reference. |
| `damage.outline` | dropdown | `""` | `""` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Text outline | A soft shadow, or an outline for text over bright scenes. |
| `damage.refresh` | slider | `0.5` | 0.1 to 2, step 0.1 | Refresh interval | Seconds between grouped meter updates. Lower values refresh sooner. |
| `damage.hoverSpells` | slider | `3` | 1 to 10, step 1 | Spells on hover | The maximum number of spells in a row's hover breakdown. |
| `damage.hideRank` | toggle | `false` | `true` or `false` | Hide pinned rank | Hide the rank number beside your pinned row. |
| `damage.alwaysPlayer` | toggle | `true` | `true` or `false` | Always show player | Keep your row visible when it falls outside the meter's visible rows. |
| `damage.hover` | toggle | `true` | `true` or `false` | Show breakdown on hover | Open the spell breakdown when you point at a player's row. |
| `damage.spellTooltips` | toggle | `false` | `true` or `false` | Spell tooltips | Show a spell's tooltip when you point at it in a player's spell list. |
| `damage.format` | dropdown | `"short"` | `"short"` Short, such as 12.3K, `"full"` Full, such as 12,345 | Number format | Use short or full numbers for damage and healing amounts. |
| `damage.englishUnits` | toggle | `true` | `true` or `false` | English number units | Writes K, M and B in every language. Off uses the game's own number units. |
| `damage.panelAlpha` | slider | `1` | 0 to 1, step 0.05 | Background opacity | How solid the meter cards' background is. |
| `damage.capAlpha` | slider | `1` | 0 to 1, step 0.05 | Title opacity | How solid the meter cards' title is. |
| `damage.headerHeight` | slider | `0` | -8 to 16, step 1 | Header height | Adds or removes room between the title and the rows. |
| `damage.titleX` | slider | `0` | 0 to 20, step 1 | Title X offset | Moves the title to the right. |
| `damage.titleY` | slider | `0` | -4 to 8, step 1 | Title Y offset | Moves the title and rows up or down. |
| `damage.nameScale` | slider | `1` | 0.5 to 2, step 0.05 | Name size | Scales the names on meter rows. |
| `damage.valueScale` | slider | `1` | 0.5 to 2, step 0.05 | Number size | Scales the numbers on meter rows. |
| `damage.playerMarker` | toggle | `false` | `true` or `false` | Mark your bar | Draws a white stripe on your own meter bar. |
| `damage.resetButton` | toggle | `false` | `true` or `false` | Reset button | Shows a button on the damage meter's title that clears every fight, after combat. |
| `damage.resetHover` | toggle | `false` | `true` or `false` | Reset button on mouseover | Shows the reset button only while you point at the meter. |
| `damage.resetSize` | slider | `12` | 8 to 20, step 1 | Reset button size | How large the reset button is. |
| `damage.report` | toggle | `false` | `true` or `false` | Report with Shift-click | Shift-click a damage meter to send the rows it shows to chat, out of combat. |
| `damage.reportTo` | dropdown | `"auto"` | `"auto"` Automatic, `"PARTY"` Party, `"RAID"` Raid, `"INSTANCE_CHAT"` Instance, `"GUILD"` Guild | Report to | Automatic uses your instance, raid or party chat. Without that chat, only you see the report. |
| `threat.tankAlarm` | toggle | `true` | `true` or `false` | Tank threat alarm | Flashes when another player passes 90 percent of your threat. Off keeps the usual warnings. |
| `threat.shown` | toggle | `true` | `true` or `false` | Show the threat meter | Shows your group's threat on your target when role-based meters are off. |
| `threat.group` | toggle | `true` | `true` or `false` | Only in a group | Hides the meter while you play alone. |
| `threat.pets` | toggle | `true` | `true` or `false` | Include pets | Lists the group's pets as well as its players. |
| `threat.value` | dropdown | `"both"` | `"both"` Threat and percentage, `"percent"` Percentage, `"threat"` Threat | Numbers | Threat as a percentage of pulling aggro, as threat points, or both. |
| `threat.warnings` | toggle | `true` | `true` or `false` | Threat warnings | Lights the meter when you near aggro, or when a tank is about to lose it. |
| `threat.warnAt` | slider | `80` | 50 to 100, step 5 | Warn at | The threat percentage that turns the meter yellow. |
| `threat.dangerAt` | slider | `95` | 50 to 100, step 5 | Danger at | The threat percentage that turns the meter red and makes it pulse. |
| `threat.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `threat.colorSource` | dropdown | `"class"` | `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `threat.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `threat.rowHeight` | slider | `18` | 10 to 40, step 1 | Bar height | The height of each bar, in interface units. |
| `threat.fill` | dropdown | `"left"` | `"left"` From the left, `"right"` From the right | Bar direction | The side the bars grow from. |
| `threat.spacing` | slider | `2` | 0 to 12, step 1 | Row spacing | The gap between rows. |
| `threat.title` | toggle | `true` | `true` or `false` | Show the title | Shows the meter's name and column heading above the rows. |
| `threat.titleSize` | slider | `11` | 6 to 24, step 1 | Title size | How large the title and column heading are. |
| `threat.font` | dropdown | `""` | one of choice list 3 (end of this file) | Font | The typeface of the text. The interface font follows the Appearance page. |
| `threat.fontSize` | slider | `12` | 6 to 24, step 1 | Text size | How large the text is, in units at the 1080 reference. |
| `threat.outline` | dropdown | `""` | `""` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Text outline | A soft shadow, or an outline for text over bright scenes. |
| `swing.shown` | toggle | `true` | `true` or `false` | Show the swing timer | Replaces Blizzard's swing timer with KstyleUI's bars. |
| `swing.mainHand` | toggle | `true` | `true` or `false` | Main hand | Shows a bar for your main-hand swings. |
| `swing.offHand` | toggle | `true` | `true` or `false` | Off hand | Shows a bar for your off-hand swings. |
| `swing.ranged` | toggle | `true` | `true` or `false` | Ranged | Shows a bar for your ranged attacks. |
| `swing.hideIdle` | toggle | `true` | `true` or `false` | Hide when idle | Hides the bars while no swing is running, in combat too. |
| `swing.range` | toggle | `true` | `true` or `false` | Dim out of range | Dims a bar while your target is out of reach of that attack. |
| `swing.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `swing.colorSource` | dropdown | `"class"` | `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `swing.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `swing.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Horizontal, `"VERTICAL"` Vertical | Orientation | Bars that fill across, or bars that fill upward side by side. |
| `swing.reverse` | toggle | `false` | `true` or `false` | Reverse fill | Fills the bars from the other end. |
| `swing.spacing` | slider | `1` | 0 to 12, step 1 | Bar spacing | The gap between the main-hand, off-hand and ranged bars. |
| `swing.time` | toggle | `true` | `true` or `false` | Show the time | Shows the seconds left until the next swing. |
| `swing.label` | toggle | `true` | `true` or `false` | Show the label | The caption on the swing bar: Swing timer, or the hand's name while two bars show. |
| `swing.font` | dropdown | `""` | one of choice list 3 (end of this file) | Font | The typeface of the text. The interface font follows the Appearance page. |
| `swing.fontSize` | slider | `11` | 6 to 24, step 1 | Text size | How large the text is, in units at the 1080 reference. |
| `swing.outline` | dropdown | `""` | `""` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Text outline | A soft shadow, or an outline for text over bright scenes. |
| `timer.shown` | toggle | `false` | `true` or `false` | Show the combat timer | Shows how long you have been in combat. Move it in Layout Mode. |
| `timer.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Timer colour | The colour of the combat timer. |
| `timer.align` | dropdown | `"CENTER"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Alignment | Where the time sits in its frame. |
| `timer.decimal` | toggle | `false` | `true` or `false` | Show tenths | Shows tenths of a second. |
| `timer.ooc` | toggle | `false` | `true` or `false` | Show out of combat | Keeps the last fight's time on screen after combat. |
| `timer.desat` | toggle | `false` | `true` or `false` | Grey out of combat | Greys the time while you are out of combat. |
| `timer.font` | dropdown | `""` | one of choice list 3 (end of this file) | Font | The typeface of the text. The interface font follows the Appearance page. |
| `timer.fontSize` | slider | `16` | 6 to 24, step 1 | Text size | How large the text is, in units at the 1080 reference. |
| `timer.outline` | dropdown | `""` | `""` Soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Text outline | A soft shadow, or an outline for text over bright scenes. |
| `timer.toggle` | toggle | `false` | `true` or `false` | Meters key hides the timer | The Show or hide meters key in Key Bindings also hides the combat timer. |
| `history.icons` | toggle | `false` | `true` or `false` | Spell history icons | Shows a strip of the spells you cast last. Move it in Layout Mode. |
| `history.grow` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right, `"UP"` Up, `"DOWN"` Down | Grow direction | The side new spells push the strip towards. |
| `history.size` | slider | `28` | 16 to 48, step 1 | Icon size | How large each spell icon is. |
| `history.count` | slider | `5` | 1 to 10, step 1 | Most icons | How many spells the strip keeps. |
| `history.gap` | slider | `2` | 0 to 10, step 1 | Icon spacing | The gap between spell icons. |
| `history.anim` | dropdown | `"slide"` | `"none"` None, `"slide"` Slide in, `"fly"` Fly in | Animation | How a new spell enters the strip. |
| `history.fade` | slider | `0` | 0 to 60, step 1 | Fade after | Seconds out of combat before the strip fades. 0 keeps it. |
| `history.bars` | toggle | `false` | `true` or `false` | Spell history bars | Shows a card of the spells you cast last, like the damage meter. Move it in Layout Mode. |
| `history.barCount` | slider | `5` | 1 to 10, step 1 | Most bars | How many spells the card lists. |
| `history.title` | toggle | `true` | `true` or `false` | Show the title | Shows the card's title above the bars. |
| `history.colorSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Bar colour | Your class colour or one you pick. |
| `history.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom colour | The bar colour when it is custom. |
| `history.hideDungeon` | toggle | `false` | `true` or `false` | Hide in dungeons | Applies to the spell history icons and bars. |
| `history.hideRaid` | toggle | `false` | `true` or `false` | Hide in raids | Applies to the spell history icons and bars. |
| `history.hideDelve` | toggle | `false` | `true` or `false` | Hide in delves | Applies to the spell history icons and bars. |
| `history.hidePvP` | toggle | `false` | `true` or `false` | Hide in battlegrounds and arenas | Applies to the spell history icons and bars. |
| `history.hideWorld` | toggle | `false` | `true` or `false` | Hide outside instances | Applies to the spell history icons and bars. |
| `history.toggle` | toggle | `false` | `true` or `false` | Meters key hides spell history | The Show or hide meters key in Key Bindings also hides spell history. |
| `swing.attached` | toggle | `true` | `true` or `false` | Swing timer matches the HUD | Use the HUD's bar finish and placement. Turn off for the previous swing timer. |

## Minimap

Saved as `KstyleUIDB.profiles[<profile>].Minimap.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `frame` | dropdown | `"medallion"` | `"medallion"` Crest medallion, `"ring"` Crest ring, `"classic"` Classic, `"square"` Square, no frame | Minimap frame | Medallions only: crest medallion, crest ring, the classic frame, or a bare square map. |
| `compactIcons` | toggle | `false` | `true` or `false` | Compact map icons | Shrink map pins, tracking and drawer icons. Off by default keeps at least their native size. |
| `clearPlaques` | toggle | `true` | `true` or `false` | Keep map plaques clear | Keep round-map labels below the screen edge and clear of the ring. Off uses the old positions. |
| `rotate` | toggle | `false` | `true` or `false` | Rotate the map | Turns the map so you always face up, and hides the N. Off leaves the game's own setting alone. |
| `microMenu` | toggle | `false` | `true` or `false` | Micro menu on middle-click | Middle-click the map for a list of the game's menus, out of combat. |
| `tooltipScale` | slider | `1` | 0.5 to 2, step 0.05 | Tooltip size | Scales the tooltips of the map's buttons, zone, clock and readouts. |
| `accent.source` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent colour | The zoom slider's fill and the active buttons follow your class colour or your own colour. |
| `accent.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom colour | The hairline colour when it does not follow your class. |
| `column.side` | dropdown | `"right"` | `"right"` Inside the right edge, `"left"` Inside the left edge, `"inside"` Inside the right edge | Button column side | Which edge of the map the small buttons line. |
| `column.hover` | toggle | `true` | `true` or `false` | Buttons only on hover | Shows the tracking, calendar and addon buttons only while the pointer is over the map. |
| `column.growth` | dropdown | `"down"` | `"down"` From the top, downward, `"up"` From the bottom, upward | Button order | Whether the buttons start at the top or the bottom of the column. |
| `column.size` | slider | `19.5` | 14 to 96, step 1 | Button size | The width and height of each button in the column. |
| `column.spacing` | slider | `5.5` | 0 to 12, step 1 | Button spacing | The gap between the buttons in the column. |
| `column.offset` | slider | `0` | -40 to 40, step 1 | Distance from the edge | Moves the column in from the map's edge, or out past it. |
| `column.tooltip` | dropdown | `"auto"` | `"auto"` Away from the map, `"up"` Up, `"down"` Down, `"left"` Left, `"right"` Right | Button tooltips open | Which way button tooltips open. Tooltips > Keep minimap clear places them while it is on. |
| `column.backgrounds` | toggle | `true` | `true` or `false` | Button backgrounds | The crystal disc behind each button. Off shows the bare symbols. |
| `column.free` | toggle | `false` | `true` or `false` | Move buttons freely | Shift-drag a button anywhere on the map, out of combat. Off returns every button to the column. |
| `column.tracking` | toggle | `true` | `true` or `false` | Tracking button | Picks what the map tracks, such as herbs or the nearest innkeeper. |
| `column.mail` | toggle | `true` | `true` or `false` | Mail indicator | Shows an envelope while you have unread mail. |
| `mail.position` | dropdown | `"column"` | `"column"` In the button column, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Mail place | Keep the envelope in the column, or in a corner of the map. |
| `mail.x` | slider | `0` | -100 to 100, step 1 | Mail horizontal offset | Moves it left or right. |
| `mail.y` | slider | `0` | -100 to 100, step 1 | Mail vertical offset | Moves it up or down. |
| `column.calendar` | toggle | `true` | `true` or `false` | Calendar button | Opens the calendar; right-click for the clock options. |
| `column.queue` | toggle | `true` | `true` or `false` | Group finder status | Shows an eye while you are queued, in place of Blizzard's queue eye. |
| `column.drawer` | toggle | `true` | `true` or `false` | Addon drawer button | Gathers minimap buttons from other addons into a drawer. |
| `compartment.shown` | toggle | `false` | `true` or `false` | Compartment button | A button in a corner of the map that lists the addon compartment. |
| `compartment.scale` | slider | `1` | 0.5 to 1.5, step 0.05 | Compartment size | Its size next to the other buttons. |
| `compartment.position` | dropdown | `"TOPRIGHT"` | `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Compartment place | Where it sits inside the map's edge. |
| `compartment.x` | slider | `0` | -200 to 200, step 1 | Compartment horizontal offset | Moves it left or right. |
| `compartment.y` | slider | `0` | -200 to 200, step 1 | Compartment vertical offset | Moves it up or down. |
| `drawer.behaviour` | dropdown | `"click"` | `"click"` Open on click, `"hover"` Open on mouseover, `"open"` Always open | Drawer opens | Open the drawer with a click, on mouseover, or keep it open. |
| `drawer.direction` | dropdown | `"auto"` | `"auto"` Away from the map, `"left"` Left, `"right"` Right, `"up"` Up, `"down"` Down | Drawer direction | Which way the drawer opens from its button. |
| `drawer.size` | slider | `24` | 16 to 128, step 1 | Drawer icon size | The size of each addon button in the drawer. |
| `drawer.spacing` | slider | `4` | 0 to 12, step 1 | Drawer spacing | The gap between addon buttons in the drawer. |
| `drawer.columns` | slider | `6` | 1 to 12, step 1 | Drawer columns | How many addon buttons sit in each row before a new row starts. |
| `drawer.autoClose` | toggle | `true` | `true` or `false` | Close after a click | Closes the drawer when you click one of its buttons. |
| `drawer.compartment` | toggle | `true` | `true` or `false` | Addon compartment | Right-click the drawer button for Blizzard's addon compartment list. |
| `drawer.hideEmpty` | toggle | `false` | `true` or `false` | Hide when empty | Hides the drawer button while no addon has a button to show. |
| `drawer.edgePins` | toggle | `false` | `true` or `false` | Addon pins on the map's edge | Shows the pins addons such as guides park on the map's edge for places off the map. |
| `drawer.list` | toggle | `false` | `true` or `false` | Show as a list | One column with each addon's name beside its button. |
| `drawer.button` | dropdown | `""` | `""` Choose a button | Addon button | Pick an addon's button, then choose where it sits. |
| `drawer.place` | dropdown | `"drawer"` | `"drawer"` In the drawer, `"column"` In the button column, `"hidden"` Hidden | Its place | In the drawer, in the button column, or hidden. |
| `zoom.wheel` | toggle | `true` | `true` or `false` | Zoom with the mouse wheel | Scroll over the map to zoom in and out. |
| `zoom.slider` | toggle | `true` | `true` or `false` | Zoom slider | A thin slider inside the map's left edge while the pointer is over it. Click or drag it to zoom. |
| `zoom.reset` | toggle | `false` | `true` or `false` | Zoom back out | Returns the map to its widest view a few seconds after you zoom. |
| `zoom.delay` | slider | `10` | 3 to 30, step 1 | Zoom-out delay | Seconds before the map zooms back out. |
| `zone.shown` | toggle | `true` | `true` or `false` | Zone name | Shows the zone name under the map's left edge. |
| `zone.subzone` | toggle | `true` | `true` or `false` | Display subzone | Use the minimap's local area name. Off shows the whole zone. |
| `zone.color` | dropdown | `"plain"` | `"plain"` Plain, `"pvp"` By PvP status, `"accent"` Accent colour | Zone colour | Colours the zone name plainly, by PvP status or with the accent. |
| `zone.font` | dropdown | `""` | one of choice list 3 (end of this file) | Zone font | The typeface of the zone name. |
| `zone.size` | slider | `12` | 6 to 24, step 1 | Zone text size | The size of the zone name, before the interface text size. |
| `zone.outline` | dropdown | `"world"` | `"world"` Outline with a soft shadow, `""` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Zone outline | An outline helps the zone name read over bright terrain. |
| `zone.position` | dropdown | `""` | `""` Usual place, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Zone place | Its usual place, or inside the map's edge. |
| `zone.x` | slider | `0` | -200 to 200, step 1 | Zone horizontal offset | Moves it left or right. |
| `zone.y` | slider | `0` | -200 to 200, step 1 | Zone vertical offset | Moves it up or down. |
| `clock.shown` | toggle | `true` | `true` or `false` | Clock | Hidden while the data bar shows the clock. |
| `clock.mode` | dropdown | `"game"` | `"game"` Game clock settings, `"local24"` Local time, 24-hour, `"local12"` Local time, 12-hour, `"realm24"` Realm time, 24-hour, `"realm12"` Realm time, 12-hour | Clock format | Follow the game's clock settings, or pick local or realm time. |
| `clock.font` | dropdown | `""` | one of choice list 3 (end of this file) | Clock font | The typeface of the clock. |
| `clock.size` | slider | `12.5` | 6 to 24, step 1 | Clock text size | The size of the clock, before the interface text size. |
| `clock.outline` | dropdown | `"world"` | `"world"` Outline with a soft shadow, `""` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Clock outline | An outline helps the clock read over bright terrain. |
| `clock.position` | dropdown | `""` | `""` Usual place, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Clock place | Its usual place, or inside the map's edge. |
| `clock.x` | slider | `0` | -200 to 200, step 1 | Clock horizontal offset | Moves it left or right. |
| `clock.y` | slider | `0` | -200 to 200, step 1 | Clock vertical offset | Moves it up or down. |
| `clock.accent` | toggle | `false` | `true` or `false` | Accent AM and PM | Colours the clock's AM or PM with the accent. |
| `clock.hover` | dropdown | `"none"` | `"none"` None, `"lockouts"` Instance lockouts | Clock tooltip adds | Adds your saved instances and their resets to the clock's tooltip. |
| `coords.shown` | toggle | `true` | `true` or `false` | Coordinates | Shows your position on the zone map, under the zone name. |
| `coords.hover` | toggle | `false` | `true` or `false` | Coordinates only on hover | Show coordinates only while the pointer is over the map. |
| `coords.precision` | dropdown | `1` | `0` Whole numbers (45, 62), `1` Tenths (45.3, 62.1), `2` Hundredths (45.32, 62.18) | Coordinate format | How many decimals the coordinates show. |
| `coords.font` | dropdown | `""` | one of choice list 3 (end of this file) | Coordinate font | The typeface of the coordinates. |
| `coords.size` | slider | `11.5` | 6 to 24, step 1 | Coordinate text size | The size of the coordinates, before the interface text size. |
| `coords.outline` | dropdown | `"world"` | `"world"` Outline with a soft shadow, `""` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Coordinate outline | An outline helps the coordinates read over bright terrain. |
| `coords.position` | dropdown | `""` | `""` Usual place, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Coordinates place | Its usual place, or inside the map's edge. |
| `coords.x` | slider | `0` | -200 to 200, step 1 | Coordinates horizontal offset | Moves it left or right. |
| `coords.y` | slider | `0` | -200 to 200, step 1 | Coordinates vertical offset | Moves it up or down. |
| `difficulty.shown` | toggle | `false` | `true` or `false` | Instance difficulty | Shows the group size and difficulty, such as 25H, while you are in a dungeon or raid. |
| `difficulty.accent` | toggle | `false` | `true` or `false` | Accent the difficulty | Colours the difficulty with the accent. |
| `difficulty.position` | dropdown | `"TOPLEFT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Difficulty place | Where it sits inside the map's edge. |
| `difficulty.x` | slider | `0` | -200 to 200, step 1 | Difficulty horizontal offset | Moves it left or right. |
| `difficulty.y` | slider | `0` | -200 to 200, step 1 | Difficulty vertical offset | Moves it up or down. |
| `difficulty.font` | dropdown | `""` | one of choice list 3 (end of this file) | Difficulty font | The typeface of the difficulty. |
| `difficulty.size` | slider | `12` | 6 to 24, step 1 | Difficulty text size | The size of the difficulty, before the interface text size. |
| `difficulty.outline` | dropdown | `"world"` | `"world"` Outline with a soft shadow, `""` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Difficulty outline | An outline helps the difficulty read over bright terrain. |
| `perf.shown` | toggle | `false` | `true` or `false` | Frame rate and latency | Shows frames per second and latency on the map. |
| `perf.latency` | dropdown | `"home"` | `"home"` Home, `"world"` World | Latency shown | Home latency for chat and logins, or world latency for combat. |
| `perf.interval` | slider | `3` | 1 to 5, step 1 | Update every | Seconds between readings. |
| `perf.accent` | toggle | `true` | `true` or `false` | Accent fps and ms | Colours the fps and ms labels with the accent. |
| `perf.hover` | dropdown | `"none"` | `"none"` None, `"lockouts"` Instance lockouts | Tooltip on hover | Shows your saved instances and their resets while the pointer is over the readout. |
| `perf.position` | dropdown | `"BOTTOMLEFT"` | `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Readout place | Where it sits inside the map's edge. |
| `perf.x` | slider | `0` | -200 to 200, step 1 | Readout horizontal offset | Moves it left or right. |
| `perf.y` | slider | `0` | -200 to 200, step 1 | Readout vertical offset | Moves it up or down. |
| `perf.font` | dropdown | `""` | one of choice list 3 (end of this file) | Readout font | The typeface of the readout. |
| `perf.size` | slider | `12` | 6 to 24, step 1 | Readout text size | The size of the readout, before the interface text size. |
| `perf.outline` | dropdown | `"world"` | `"world"` Outline with a soft shadow, `""` None, with a soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Readout outline | An outline helps the readout read over bright terrain. |

## Nameplates

Saved as `KstyleUIDB.profiles[<profile>].Nameplates.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `preset` | dropdown | `"lumen"` | `"lumen"` Minimal: the defaults, `"dungeon"` Dungeon: fuller plates, `"compact"` Compact: a dense pull, `"tank"` Tank: threat on the bar, `"healer"` Healer: friendly bars with health, `"custom"` Custom | Preset | Applies a whole set of plate settings. Changing a setting by hand makes it Custom. |
| `personalResource` | toggle | `false` | `true` or `false` | Personal resource display | Changes Blizzard's bars near your character out of combat. Later Blizzard setting changes are kept. |
| `offsetY` | slider | `0` | -40 to 40, step 1 | Height above the unit | Moves every plate up or down from where the game places it. |
| `shrinkDistant` | toggle | `false` | `true` or `false` | Shrink distant plates | Plates shrink with distance and grow on your target, as the game's own do. |
| `range.fade` | toggle | `false` | `true` or `false` | Fade out of range | Fades enemy plates your range spell cannot reach. |
| `range.alpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Out of range opacity | How visible enemy plates out of range are. |
| `range.spell` | text | `""` | text, up to 40 letters | Range spell | The spell whose range is checked. Blank uses your interrupt. |
| `font` | font | `""` | one of choice list 3 (end of this file) | Font | The font of plate values, debuff timers and optional cast text. Names use the kit's Cinzel heading. |
| `lineBars` | toggle | `false` | `true` or `false` | Thin-line bars | Draws health and cast bars as 2-unit lines like the thin-line frames; clicks keep the full height. |
| `health.width` | slider | `156.75` | 80 to 240, step 1 | Width | The width of the health bar, in interface units. |
| `health.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `health.height` | slider | `12` | 6 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `health.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Horizontal, `"VERTICAL"` Vertical | Orientation | Fills the health bar across or upward. |
| `health.reverse` | toggle | `false` | `true` or `false` | Reverse fill | Fills the bar from the other end. |
| `health.border` | toggle | `true` | `true` or `false` | Health bar border | Frames the health bar with its dark edge. Off drops it; threat and focus edges still show. |
| `health.absorbs` | toggle | `false` | `true` or `false` | Absorb shields | Shows absorb shields on the health bar, as the unit frames do. |
| `health.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `health.absorbPlace` | dropdown | `"after"` | `"after"` After the health, `"back"` Back over the health, `"far"` From the far end, `"near"` From the near end | Absorb placement | Where the shield is drawn on the health bar. |
| `health.execute` | toggle | `false` | `true` or `false` | Execute glow | Pulses a red glow around enemies below the execute health percent. |
| `health.executePercent` | slider | `30` | 5 to 50, step 1 | Execute health percent | Enemies below this health percent glow. |
| `enemy.colorSource` | dropdown | `"class"` | `"class"` Class colour for players, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `enemy.color` | color | `{ r = 0.7647, g = 0.2627, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `enemy.playersUseEnemy` | toggle | `false` | `true` or `false` | Enemy players use the enemy colour | Enemy players take the enemy bar colour instead of their class colour. |
| `friendly.colorSource` | dropdown | `"class"` | `"class"` Class colour for players, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `friendly.color` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `friendly.nameOnly` | toggle | `false` | `true` or `false` | Name only | Friendly plates show just the name, without a health bar. |
| `friendly.nameMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Player name colour | Colours friendly players' names. The current style keeps the name's own colour. |
| `friendly.nameColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom player name colour | The name colour when its colour mode is custom. |
| `friendly.playerFormat` | text | `""` | text, up to 160 letters | Player name format | A format for friendly players' names, with the name tags. Blank uses the name's format. |
| `friendly.title` | toggle | `false` | `true` or `false` | Player titles | Writes friendly players' names with their title. |
| `friendly.guild` | dropdown | `""` | `""` Off, `"plain"` Guild name, `"brackets"` <Guild name> | Guild under the name | Shows a friendly player's guild on a line under the name. |
| `friendly.guildSize` | slider | `12` | 6 to 20, step 1 | Guild text size | The size of the guild line, in interface units. |
| `friendly.guildMatch` | toggle | `true` | `true` or `false` | Guild in the name colour | Colours the guild like the player's name. Off uses the guild colour. |
| `friendly.guildColor` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Guild colour | The guild line's colour. |
| `friendly.npcFormat` | text | `""` | text, up to 160 letters | NPC name format | A format for friendly NPCs' names, with the name tags. Blank uses the name's format. |
| `friendly.npcSize` | slider | `0` | 0 to 20, step 1 | NPC name size | The size of friendly NPCs' names. 0 uses the name size. |
| `friendly.npcNameMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | NPC name colour | Colours friendly NPCs' names. The current style keeps the name's own colour. |
| `friendly.npcColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom NPC name colour | The name colour when its colour mode is custom. |
| `friendly.npcTitle` | toggle | `false` | `true` or `false` | NPC titles | Shows a friendly NPC's title, such as Innkeeper, on a line under its name. |
| `friendly.npcTitleSize` | slider | `12` | 6 to 20, step 1 | NPC title size | The size of this text, in interface units. |
| `friendly.npcTitleMatch` | toggle | `true` | `true` or `false` | Title in the NPC name colour | Colours the title like the NPC's name. Off uses the title colour. |
| `friendly.npcTitleColor` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | NPC title colour | The title line's colour. |
| `friendly.petSize` | slider | `0` | 0 to 20, step 1 | Pet name size | The size of friendly pets' and minions' names. 0 uses the name size. |
| `friendly.owner` | toggle | `false` | `true` or `false` | Owner under pet names | Shows whose pet or minion it is on a line under a friendly pet's name. |
| `friendly.ownerOwnSize` | toggle | `false` | `true` or `false` | Owner text uses its own size | Off, the owner line takes the pet name's size. |
| `friendly.ownerSize` | slider | `12` | 6 to 20, step 1 | Owner text size | The size of the owner line, in interface units. |
| `friendly.ownerMatch` | toggle | `true` | `true` or `false` | Owner in the pet name colour | Colours the owner line like the pet's name. Off uses the owner colour. |
| `friendly.ownerColor` | color | `{ r = 0.7843, g = 0.8196, b = 0.8549 }` | a colour { r, g, b }, each 0 to 1 | Owner colour | The owner line's colour. |
| `types.quest` | toggle | `false` | `true` or `false` | Quest mobs | Colours the plates of mobs one of your quests needs. Wins over the other types. |
| `types.questColor` | color | `{ r = 0.9647, g = 0.8235, b = 0.4784 }` | a colour { r, g, b }, each 0 to 1 | Quest colour | The bar colour of quest mobs. |
| `types.rare` | toggle | `false` | `true` or `false` | Rares | Colours the plates of rare and rare elite mobs. |
| `types.rareColor` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Rare colour | The bar colour of rares. |
| `types.elite` | toggle | `false` | `true` or `false` | Elites | Colours the plates of elites and bosses. Off, the gold diamond alone marks them. |
| `types.eliteColor` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Elite colour | The bar colour of elites. |
| `types.caster` | toggle | `false` | `true` or `false` | Casters | Colours the plates of mobs that have mana: the ones that cast and can be interrupted. |
| `types.casterColor` | color | `{ r = 0.7137, g = 0.4863, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Caster colour | The bar colour of casters. |
| `types.casting` | toggle | `false` | `true` or `false` | Casting enemies | Colours enemies while they cast. Threat on the bar wins unless Threat beats unit types is off. |
| `types.castingColor` | color | `{ r = 0.8275, g = 0.7098, b = 0.4549 }` | a colour { r, g, b }, each 0 to 1 | Casting colour | The bar colour of enemies while they cast. |
| `types.boss` | toggle | `false` | `true` or `false` | Bosses | Colours world bosses and skull-level mobs. Wins over rares and elites. |
| `types.bossColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Boss colour | The bar colour of this unit type. |
| `types.miniBoss` | toggle | `false` | `true` or `false` | Mini-bosses | Colours elites above your level. |
| `types.miniBossColor` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Mini-boss colour | The bar colour of this unit type. |
| `types.neutral` | toggle | `false` | `true` or `false` | Neutral mobs | Colours mobs that leave you alone until you attack them. |
| `types.neutralColor` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Neutral colour | The bar colour of this unit type. |
| `types.minor` | toggle | `false` | `true` or `false` | Minor mobs | Colours the small mobs that come in swarms. |
| `types.minorColor` | color | `{ r = 0.5608, g = 0.5961, b = 0.6431 }` | a colour { r, g, b }, each 0 to 1 | Minor colour | The bar colour of this unit type. |
| `types.normal` | toggle | `false` | `true` or `false` | Normal mobs | Colours ordinary and trivial mobs. The other types win. |
| `types.normalColor` | color | `{ r = 0.7647, g = 0.2627, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Normal colour | The bar colour of this unit type. |
| `name.show` | toggle | `true` | `true` or `false` | Show | Shows this text on every plate. |
| `name.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `name.size` | slider | `11` | 6 to 20, step 1 | Text size | The size of this text, in interface units. |
| `name.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `name.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `name.upper` | toggle | `true` | `true` or `false` | Upper case | Writes names in capitals. Names hidden by the game in combat stay as they are. |
| `name.classColor` | toggle | `false` | `true` or `false` | Class-coloured player names | Colours players' names with their class colour. |
| `name.afk` | toggle | `false` | `true` or `false` | AFK tag | Adds <AFK> to the names of players who are away. |
| `name.dnd` | toggle | `false` | `true` or `false` | DND tag | Adds <DND> to the names of players who do not want to be disturbed. |
| `level.show` | toggle | `true` | `true` or `false` | Show | Shows this text on every plate. |
| `level.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `level.size` | slider | `12` | 6 to 20, step 1 | Text size | The size of this text, in interface units. |
| `level.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `level.colorMode` | dropdown | `""` | `""` Current style, `"difficulty"` Level difficulty colour, `"custom"` Custom colour | Text colour | Keeps the current style, colours the level by how hard the unit is, or uses your own colour. |
| `level.color` | color | `{ r = 0.9529, g = 0.8627, b = 0.6431 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `level.x` | slider | `0` | -50 to 50, step 1 | Horizontal offset | Moves the level left or right. |
| `level.y` | slider | `0` | -50 to 50, step 1 | Vertical offset | Moves the level up or down. |
| `level.diamond` | slider | `1` | 0.5 to 1.5, step 0.05 | Diamond size | Scales the level diamond and its elite and rare rim. |
| `healthText.show` | toggle | `false` | `true` or `false` | Show | Shows this text on every plate. |
| `healthText.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `healthText.size` | slider | `13` | 6 to 20, step 1 | Text size | The size of this text, in interface units. |
| `healthText.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `healthText.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `healthText.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `healthText.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `healthText.format` | dropdown | `"percent"` | `"percent"` Percent, `"value"` Value, `"both"` Value and percent | Format | Shows health as a percent, a value, or both. |
| `extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `extra1.size` | slider | `12` | 6 to 20, step 1 | Text size | The size of this text, in interface units. |
| `extra1.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `extra2.size` | slider | `12` | 6 to 20, step 1 | Text size | The size of this text, in interface units. |
| `extra2.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `cast.spark` | toggle | `false` | `true` or `false` | Cast spark | Shows the current style's bright cast progress edge. |
| `cast.hideUnitName` | toggle | `false` | `true` or `false` | Hide unit name while casting | Hides the unit name for the duration of its cast. |
| `cast.fullOpacity` | toggle | `false` | `true` or `false` | Keep casting units at full opacity | Keeps casting units visible when other plates are dimmed. |
| `cast.shieldBadge` | toggle | `true` | `true` or `false` | Interrupt shield | Adds a shield beside casts you cannot interrupt. Off keeps the usual cast bar. |
| `cast.combatCues` | toggle | `true` | `true` or `false` | Combat cast cues | Dims casts while your interrupt is unavailable and marks uninterruptible casts with a shield. |
| `cast.caster` | toggle | `true` | `true` or `false` | Cast targets and interrupts | Shows who a cast targets in class colour or YOU, who interrupted it and when you can interrupt. |
| `cast.enabled` | toggle | `true` | `true` or `false` | Show cast bars | Shows the spell a unit is casting under its health bar. |
| `cast.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `cast.colorSource` | dropdown | `"custom"` | `"class"` Accent (class colour), `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `cast.color` | color | `{ r = 0.8275, g = 0.7098, b = 0.4549 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The colour of casts you can interrupt. |
| `cast.height` | slider | `6` | 6 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `cast.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Horizontal, `"VERTICAL"` Vertical | Orientation | Fills the cast bar across or upward. |
| `cast.reverse` | toggle | `false` | `true` or `false` | Reverse fill | Fills the cast bar from the other end. |
| `cast.shieldColor` | color | `{ r = 0.4196, g = 0.451, b = 0.502 }` | a colour { r, g, b }, each 0 to 1 | Uninterruptible colour | The colour of casts nothing can interrupt. |
| `cast.waitColor` | color | `{ r = 0.5412, g = 0.4235, b = 0.2039 }` | a colour { r, g, b }, each 0 to 1 | Interrupt recharging colour | The colour of casts you could interrupt, while your interrupt is on cooldown. |
| `cast.interruptSpell` | text | `""` | text, up to 40 letters | Interrupt spell | The spell the recharging colour watches. Blank finds your class's interrupt. |
| `cast.hideOnTarget` | toggle | `false` | `true` or `false` | One cast for your target | Hides your target's cast on its plate while the target frame shows that cast. |
| `cast.showIcon` | toggle | `false` | `true` or `false` | Spell icon | Shows the spell's icon at the left of the cast bar. |
| `cast.iconRight` | toggle | `false` | `true` or `false` | Icon on the right | Puts the spell icon at the right of the cast bar. |
| `cast.iconFull` | toggle | `false` | `true` or `false` | Full-height icon | Makes the spell icon a square as tall as the health and cast bars together, beside both. |
| `cast.iconScale` | slider | `1` | 0.5 to 2, step 0.1 | Icon scale | Scales the spell icon around its place. |
| `cast.iconX` | slider | `0` | -50 to 50, step 1 | Icon horizontal offset | Moves the spell icon left or right. |
| `cast.iconY` | slider | `0` | -50 to 50, step 1 | Icon vertical offset | Moves the spell icon up or down. |
| `cast.offsetX` | slider | `0` | -50 to 50, step 1 | Horizontal offset | Moves the cast bar left or right. |
| `cast.offsetY` | slider | `0` | -25 to 75, step 1 | Gap under the health bar | Moves the cast bar down from the health bar, or up into it below zero. |
| `cast.inFront` | toggle | `false` | `true` or `false` | Casts in front of plates | Draws cast bars over neighbouring plates. |
| `cast.border` | toggle | `true` | `true` or `false` | Cast bar border | Frames the cast bar with the dark bar edge. Off draws it without one. |
| `cast.bgAlpha` | slider | `1` | 0 to 1, step 0.05 | Cast background opacity | How solid the dark track behind the cast fill is. |
| `cast.important` | toggle | `false` | `true` or `false` | Important cast colour | Colours casts the game marks as important, such as spells that are deadly if not interrupted. |
| `cast.importantGlow` | toggle | `false` | `true` or `false` | Important cast glow | Glows around the cast bar during important casts. |
| `cast.importantColor` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Important colour | The colour of important casts and their glow. |
| `cast.importantKick` | toggle | `false` | `true` or `false` | Usual colour while you can interrupt | Important casts keep the usual cast colour while your interrupt is ready. |
| `cast.scale` | slider | `1` | 1 to 1.5, step 0.05 | Plate size while casting | Draws enemy plates larger while they cast. 1 keeps their size. |
| `cast.showName` | toggle | `true` | `true` or `false` | Spell name | Shows the name of the spell being cast. |
| `cast.nameSelectedOnly` | toggle | `true` | `true` or `false` | Spell names on target and focus only | Keeps other plates quiet while showing the spell your target or focus is casting. |
| `cast.nameBelow` | toggle | `true` | `true` or `false` | Spell names below the cast bar | Gives the spell name its own line. Off puts it inside the cast bar. |
| `cast.nameAlign` | dropdown | `"LEFT"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Spell name position | Aligns the spell name left, centred or right. |
| `cast.showTarget` | toggle | `false` | `true` or `false` | Spell target | Adds who the spell is aimed at after the spell name. |
| `cast.targetPlace` | dropdown | `""` | `""` After the spell name, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Spell target position | Writes the target after the spell name, or on its own inside the cast bar. |
| `cast.targetGlow` | toggle | `false` | `true` or `false` | Glow when a cast targets you | Glows around the cast bar while the spell is aimed at you. |
| `cast.targetGlowColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Targets-you colour | The colour of the glow around casts aimed at you. |
| `cast.showTime` | toggle | `false` | `true` or `false` | Time left | Shows the seconds left on the cast bar. |
| `cast.textSize` | slider | `11` | 6 to 20, step 1 | Text size | The size of the cast bar's text, in interface units. |
| `cast.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | An outline keeps text readable over the game world. |
| `cast.outcomes` | toggle | `true` | `true` or `false` | Readable cast outcomes | Holds failed casts before fading. Off restores the original cast effects. |
| `debuffs.enabled` | toggle | `true` | `true` or `false` | Show debuffs | Shows debuffs on each unit. |
| `debuffs.onlyMine` | toggle | `true` | `true` or `false` | Only yours | Shows only auras you cast. |
| `debuffs.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `debuffs.allowSpells` | text | `""` | text, up to 240 letters | Allow spell IDs | On nameplates, only these spell IDs, separated by commas or spaces. Blank allows any spell. |
| `debuffs.blockSpells` | text | `""` | text, up to 240 letters | Block spell IDs | On nameplates, hides these spell IDs, separated by commas or spaces. Blocking wins. |
| `debuffs.order` | dropdown | `"important"` | `"important"` Important first, `"longest"` Most time left first, `"expiring"` Soonest to fade first, `"default"` The game's order | Sort by | The order the icons are shown in. |
| `debuffs.includePlateOnly` | toggle | `true` | `true` or `false` | Nameplate-only debuffs | Also shows debuffs that the game marks for nameplates only. |
| `debuffs.frameTiles` | toggle | `false` | `true` or `false` | Target frame tiles | Draws each debuff like the target frame's: a rounded icon in a rim. Birg turns this on. |
| `debuffs.size` | slider | `22` | 10 to 40, step 1 | Icon size | The size of each debuff icon, in interface units. |
| `debuffs.frameSize` | slider | `24` | 10 to 40, step 1 | Target frame tile size | The size of each debuff tile while Target frame tiles is on, in interface units. |
| `debuffs.spacing` | slider | `2` | 0 to 10, step 1 | Spacing | The gap between debuff icons. |
| `debuffs.columns` | slider | `5` | 1 to 10, step 1 | Icons per row | Shows up to this many debuffs in a row. |
| `debuffs.rows` | slider | `1` | 1 to 4, step 1 | Rows | Shows up to icons per row times rows debuffs; a +N chip counts the rest. |
| `debuffs.growthX` | dropdown | `"LEFT"` | `"RIGHT"` Right, `"LEFT"` Left | Grow across | Which way a row of debuffs grows. |
| `debuffs.growthY` | dropdown | `"UP"` | `"UP"` Up, above the name, `"DOWN"` Down, under the cast bar | Grow | Whether rows of debuffs stack upward above the name or downward under the cast bar. |
| `debuffs.nameGap` | slider | `8` | 0 to 20, step 1 | Gap to the name | The space between the name and debuffs that grow above it. |
| `debuffs.showTime` | toggle | `true` | `true` or `false` | Time left | Shows the time left under each debuff. |
| `debuffs.showCount` | toggle | `true` | `true` or `false` | Stacks | Shows how many times a debuff has stacked. |
| `debuffs.timePlace` | dropdown | `"BELOW"` | `"BELOW"` Under the icon, `"CENTER"` Centre, `"TOP"` Top, `"BOTTOM"` Bottom | Time left position | Where each debuff's time left sits. |
| `debuffs.timeX` | slider | `0` | -20 to 20, step 1 | Timer horizontal offset | Moves each debuff's time left sideways. |
| `debuffs.timeY` | slider | `0` | -20 to 20, step 1 | Timer vertical offset | Moves each debuff's time left up or down. |
| `debuffs.countPlace` | dropdown | `"TOPRIGHT"` | `"TOPRIGHT"` Top right, `"TOPLEFT"` Top left, `"BOTTOMRIGHT"` Bottom right, `"BOTTOMLEFT"` Bottom left, `"CENTER"` Centre | Stacks position | Where each debuff's stacks sit. |
| `debuffs.countX` | slider | `0` | -20 to 20, step 1 | Stacks horizontal offset | Moves each debuff's stacks sideways. |
| `debuffs.countY` | slider | `0` | -20 to 20, step 1 | Stacks vertical offset | Moves each debuff's stacks up or down. |
| `debuffs.border` | toggle | `true` | `true` or `false` | Debuff border | Rings each debuff with its dark and red edge. Off shows the bare icon. |
| `debuffs.dispelColor` | toggle | `false` | `true` or `false` | Colour by dispel type | Colours the red ring of each debuff by its type, such as magic or poison. |
| `debuffs.cropped` | toggle | `false` | `true` or `false` | Cropped icons | Trims the top and bottom of each debuff into a wide tile. |
| `debuffs.crop` | slider | `10` | 5 to 25, step 1 | Crop | How much is trimmed from the top and from the bottom, in percent. |
| `debuffs.raise` | toggle | `false` | `true` or `false` | Debuffs in front of plates | Draws debuffs over neighbouring plates. |
| `debuffs.pandemic` | toggle | `false` | `true` or `false` | Pandemic mark | Underlines a debuff in gold once refreshing it keeps its full duration. |
| `debuffs.tooltips` | toggle | `false` | `true` or `false` | Debuff tooltips | Shows a debuff's tooltip while you hover it. The plate behind the icon does not take the mouse. |
| `debuffs.readableText` | toggle | `true` | `true` or `false` | Number font for debuffs | Uses the number font for debuff timers and stacks. Turn off to use the plate font. |
| `debuffs.expiring` | slider | `5` | 0 to 20, step 1 | Expiring timer colour | Colours a debuff timer red below this many seconds. Set to zero to keep one colour. |
| `debuffs.textSize` | slider | `11` | 6 to 20, step 1 | Text size | The size of the debuffs' text, in interface units. |
| `debuffs.outline` | dropdown | `"OUTLINE"` | `"NONE"` None, soft shadow, `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | An outline keeps text readable over the game world. |
| `debuffs.sunder` | toggle | `false` | `true` or `false` | Show Sunder Armor | Also shows Sunder Armor and its stacks when another warrior applied it. |
| `buffs.enabled` | toggle | `false` | `true` or `false` | Show enemy buffs | Shows buffs on enemy plates in the debuffs' icon style. |
| `buffs.filter` | dropdown | `"important"` | `"important"` Important, `"dispellable"` Only dispellable, `"all"` All buffs | Enemy buff filter | Important shows the buffs the game marks for enemy plates; the others, dispellable buffs or all. |
| `buffs.place` | dropdown | `"RIGHT"` | `"LEFT"` Left of the bar, `"RIGHT"` Right of the bar, `"TOP"` Above the name, `"TOPLEFT"` Above the name, left, `"TOPRIGHT"` Above the name, right, `"BOTTOM"` Under the cast bar | Position | Where these icons sit around the plate. |
| `buffs.count` | slider | `3` | 1 to 8, step 1 | Icons | Shows up to this many icons. |
| `buffs.showTime` | toggle | `true` | `true` or `false` | Time left | Shows the time left on each icon. |
| `buffs.dispelGlow` | toggle | `false` | `true` or `false` | Dispel glow | Glows around buffs that can be dispelled or purged, in their type's colour. |
| `ccs.enabled` | toggle | `false` | `true` or `false` | Show crowd control | Shows stuns, fears and other crowd control on enemies, from anyone. Yours leaves the debuff row. |
| `ccs.place` | dropdown | `"LEFT"` | `"LEFT"` Left of the bar, `"RIGHT"` Right of the bar, `"TOP"` Above the name, `"TOPLEFT"` Above the name, left, `"TOPRIGHT"` Above the name, right, `"BOTTOM"` Under the cast bar | Position | Where these icons sit around the plate. |
| `ccs.count` | slider | `2` | 1 to 8, step 1 | Icons | Shows up to this many icons. |
| `ccs.showTime` | toggle | `true` | `true` or `false` | Time left | Shows the time left on each icon. |
| `ccs.first` | toggle | `false` | `true` or `false` | Crowd control first | Puts crowd control nearest the plate when it shares a place with enemy buffs. |
| `threat.shapes` | toggle | `true` | `true` or `false` | Threat shapes | Adds a tick, triangle or square beside threat colours. Off keeps the colours alone. |
| `threat.keyline` | toggle | `true` | `true` or `false` | Threat as an edge | Colours the bar edge instead of glowing around it. Off restores the threat glow. |
| `threat.display` | dropdown | `"glow"` | `"glow"` Glow around the plate, `"health"` Health bar colour, `"healthEdge"` Health bar colour and edge, `"name"` The name only, `"off"` Off | Threat display | How a plate shows that its unit is attacking you or about to. |
| `threat.role` | dropdown | `"auto"` | `"auto"` From my group role, `"tank"` Tank: I want aggro, `"other"` Damage or healing: I avoid aggro | Role | Tanks want aggro; everyone else wants to avoid it. |
| `threat.groupOnly` | toggle | `true` | `true` or `false` | Only in a group | Shows threat only while you are in a party or raid. |
| `threat.name` | toggle | `false` | `true` or `false` | Threat on the name | Also colours the unit's name with its threat colour. |
| `threat.calm` | toggle | `false` | `true` or `false` | Safe colour while you hold no aggro | Damage dealers and healers see the safe colour on units attacking someone else. |
| `threat.overTypes` | toggle | `true` | `true` or `false` | Threat beats unit types | Threat on the health bar wins over unit type colours. Off keeps the type colour. |
| `threat.overBoss` | toggle | `true` | `true` or `false` | Threat beats bosses | Damage dealers and healers: threat wins over the boss colour. |
| `threat.overMiniBoss` | toggle | `true` | `true` or `false` | Threat beats mini-bosses | Damage dealers and healers: threat wins over the mini-boss colour. |
| `threat.overCaster` | toggle | `true` | `true` or `false` | Threat beats casters | Damage dealers and healers: threat wins over the caster colour. |
| `threat.tankOverBoss` | toggle | `true` | `true` or `false` | Tanks: threat beats bosses | Tanks: threat wins over the boss colour. |
| `threat.tankOverOthers` | toggle | `true` | `true` or `false` | Tanks: threat beats mini-bosses and casters | Tanks: threat wins over the mini-boss and caster colours. |
| `threat.safe` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Safe colour | A tank holds aggro. |
| `threat.warning` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Warning colour | Aggro is about to change hands. |
| `threat.danger` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Danger colour | A damage dealer or healer has aggro, or a tank lost it. |
| `threat.percent` | toggle | `false` | `true` or `false` | Threat percent | Shows your share of threat on units that are attacking your group. |
| `threat.percentPlace` | dropdown | `"LEFT"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Threat percent position | Where the threat percent sits inside the health bar. |
| `threat.percentColor` | toggle | `false` | `true` or `false` | Colour by threat | Colours the threat percent with the threat colour. Off shows it in white. |
| `focus.fullOpacity` | toggle | `false` | `true` or `false` | Keep focus at full opacity | Keeps your focus visible when other plates are dimmed. |
| `target.readableTicks` | toggle | `true` | `true` or `false` | Bright target ticks | Medallions: bright, outlined ticks settle beside your target. Off restores the dark ticks. |
| `target.smoothOpacity` | toggle | `true` | `true` or `false` | Smooth plate opacity | Fades other plates smoothly when your target changes. Off changes their opacity immediately. |
| `target.highlight` | toggle | `true` | `true` or `false` | Highlight the target | Draws a glow and an edge around your target's plate. |
| `target.glow` | toggle | `false` | `true` or `false` | Target glow | Glows around your target's plate in the target colour. |
| `target.glowAlpha` | slider | `0.9` | 0 to 1, step 0.05 | Glow opacity | How strong the target glow is. |
| `target.fill` | toggle | `false` | `true` or `false` | Target bar highlight | Brightens your target's health bar. |
| `target.fillColor` | color | `{ r = 1, g = 1, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Highlight colour | The colour that brightens your target's health bar. |
| `target.fillAlpha` | slider | `0.2` | 0 to 1, step 0.05 | Highlight opacity | How strongly your target's health bar is brightened. |
| `target.scale` | slider | `1` | 1 to 1.6, step 0.05 | Target plate size | Draws your target's plate larger. 1 keeps its size. |
| `target.hover` | toggle | `false` | `true` or `false` | Highlight under the mouse | Brightens the health bar of the plate under your mouse with the highlight colour. |
| `target.fillOwn` | toggle | `false` | `true` or `false` | Highlight in the bar's colour | Highlights take the health bar's own colour instead of their highlight colour. |
| `target.friendly` | toggle | `true` | `true` or `false` | Highlight friendly targets | Also highlights your target when it is friendly. |
| `target.hashLine` | toggle | `false` | `true` or `false` | Health line on the target | Marks a health percent, such as an execute range, on your target's health bar. |
| `target.hashPercent` | slider | `30` | 0 to 100, step 1 | Health line percent | The health percent the line marks. |
| `target.distance` | toggle | `false` | `true` or `false` | Distance to your target | Writes how far away your target is in yards, such as 8-20, from your spells' ranges. |
| `target.distanceSize` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `target.distanceX` | slider | `0` | -100 to 100, step 1 | Horizontal offset | Moves this text left or right. |
| `target.distanceY` | slider | `0` | -100 to 100, step 1 | Vertical offset | Moves this text up or down. |
| `target.colorSource` | dropdown | `"custom"` | `"class"` Accent (class colour), `"custom"` Custom colour | Target colour | The target highlight follows the accent or uses your own colour. |
| `target.color` | color | `{ r = 0.9529, g = 0.8627, b = 0.6431 }` | a colour { r, g, b }, each 0 to 1 | Custom target colour | The colour of the target highlight. |
| `target.dimOthers` | slider | `1` | 0.2 to 1, step 0.05 | Other plates' opacity | Fades plates that are not your target while you have one. |
| `focus.highlight` | toggle | `true` | `true` or `false` | Mark the focus | Gives your focus's plate a coloured edge. |
| `focus.color` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Focus colour | The edge colour of your focus's plate. |
| `focus.fill` | toggle | `false` | `true` or `false` | Focus bar highlight | Brightens your focus's health bar. |
| `focus.fillColor` | color | `{ r = 1, g = 1, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Focus highlight colour | The colour that brightens your focus's health bar. |
| `focus.fillAlpha` | slider | `0.2` | 0 to 1, step 0.05 | Focus highlight opacity | How strongly your focus's health bar is brightened. |
| `focus.castHeight` | slider | `1` | 1 to 2, step 0.05 | Focus cast bar height | Draws your focus's cast bar taller. 1 keeps its height. |
| `focus.letter` | dropdown | `""` | `""` Off, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Focus letter | Writes F on your focus's health bar. |
| `focus.letterSize` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `focus.letterX` | slider | `0` | -100 to 100, step 1 | Horizontal offset | Moves this text left or right. |
| `focus.letterY` | slider | `0` | -100 to 100, step 1 | Vertical offset | Moves this text up or down. |
| `resource.show` | toggle | `false` | `true` or `false` | Combo points on the target | Shows your combo points on your target's plate, as the unit frames' pips. |
| `resource.colorSource` | dropdown | `"class"` | `"class"` Accent (class colour), `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `resource.color` | color | `{ r = 0.8275, g = 0.7098, b = 0.4549 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `resource.place` | dropdown | `"BOTTOM"` | `"BOTTOM"` Under the plate, `"TOP"` Above the name | Position | Puts the points under the plate or above the name. |
| `resource.scale` | slider | `1` | 0.5 to 3, step 0.1 | Points size | Scales the points. |
| `resource.spacing` | slider | `2` | -2 to 10, step 1 | Spacing | The gap between the points. |
| `resource.energy` | toggle | `false` | `true` or `false` | Energy bar | Adds your energy as a thin bar beside the points. |
| `resource.energyHeight` | slider | `3` | 1 to 12, step 1 | Energy bar height | The height of the energy bar, in interface units. |
| `resource.energyPlace` | dropdown | `"BELOW"` | `"BELOW"` Under the points, `"ABOVE"` Above the points | Energy bar position | Puts the energy bar under or above the points. |
| `resource.energyWidth` | slider | `1` | 0.5 to 3, step 0.1 | Energy bar width | The energy bar's width against the row of points. |
| `resource.energyHideFull` | toggle | `false` | `true` or `false` | Hide full energy out of combat | Hides the energy bar while it is full and you are out of combat. |
| `markers.classification` | toggle | `true` | `true` or `false` | Elite and rare markers | A gold diamond marks elites and bosses, a blue one rares. |
| `markers.raid` | toggle | `true` | `true` or `false` | Raid markers | Shows the raid marker a unit carries. |
| `markers.raidSize` | slider | `16` | 8 to 32, step 1 | Raid marker size | The size of the raid marker, in interface units. |
| `markers.nameRaid` | toggle | `false` | `true` or `false` | Raid marker by the name | Also shows the raid marker just before the unit's name. |
| `markers.nameRaidSize` | slider | `14` | 8 to 32, step 1 | Name raid marker size | The size of the raid marker by the name, in interface units. |
| `markers.pvp` | toggle | `false` | `true` or `false` | PvP flag | Shows a faction badge after the names of units flagged for PvP. |
| `markers.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Opposite faction only | Shows the PvP badge only on the other faction. |
| `markers.pvpPlayersOnly` | toggle | `true` | `true` or `false` | Players only | Hides the PvP badge on faction NPCs such as guards. |
| `markers.instances` | toggle | `true` | `true` or `false` | Markers in instances | Shows elite and rare rims, quest colours and quest progress in dungeons, raids and battlegrounds. |
| `markers.questText` | toggle | `false` | `true` or `false` | Quest progress | Writes your quest progress, such as 3/8, after the names of mobs your quests need. |
| `markers.questSize` | slider | `12` | 6 to 20, step 1 | Text size | The size of this text, in interface units. |
| `markers.questIcon` | toggle | `false` | `true` or `false` | Objective type icon | Adds a sword for kill objectives, a bag for item objectives and the quest icon for the rest. |
| `markers.questIconScale` | slider | `1` | 0.5 to 2, step 0.05 | Icon scale | Scales the objective icon against the text. |
| `stacking.footprint` | dropdown | `"plate"` | `"plate"` KstyleUI's plate, `"game"` The game's own size | Plate size for the game | The size the game stacks and clicks plates by. KstyleUI's plate keeps stacked plates apart. |
| `stacking.spacing` | slider | `1` | 0.5 to 2, step 0.05 | Stacked plate spacing | Spreads stacked plates further apart, or packs them closer below 1. |
| `stacking.clickWidth` | slider | `1` | 0.25 to 1, step 0.05 | Enemy click width | Narrows the part of enemy plates that takes clicks. 1 keeps the game's area. |
| `stacking.clickHeight` | slider | `1` | 0.25 to 1, step 0.05 | Enemy click height | Shortens the part of enemy plates that takes clicks. 1 keeps the game's area. |
| `stacking.friendlyClicks` | toggle | `true` | `true` or `false` | Click friendly plates | Off, clicks pass through friendly plates, so their names never get in the way. |
| `cvars.enabled` | toggle | `false` | `true` or `false` | Manage these settings | Applies the settings below out of combat. Off returns them to the game's defaults. |
| `cvars.maxDistance` | slider | `40` | 10 to 60, step 1 | Distance | How far away, in yards, plates show. |
| `cvars.verticalDistance` | slider | `0` | 0 to 100, step 5 | Height difference | Hides plates this far above or below you. 0 shows them at any height. |
| `cvars.stacking` | dropdown | `"enemy"` | `"none"` Overlap, `"enemy"` Stack enemy plates, `"all"` Stack all plates | Stacking | Stacked plates move apart so they never overlap. |
| `cvars.selectedScale` | slider | `1.2` | 1 to 1.6, step 0.05 | Target plate scale | How much larger your target's plate is drawn. |
| `cvars.minScale` | slider | `0.8` | 0.5 to 1, step 0.05 | Distant plate scale | How small plates shrink with distance. |
| `cvars.clickSize` | slider | `2` | 1 to 5, step 1 | Click area size | The game's own plate size, which sets where you can click and how plates stack. |
| `cvars.lineOfSight` | toggle | `false` | `true` or `false` | Line of sight opacity | Sets how visible plates behind walls are. Off leaves the game's setting. |
| `cvars.lineOfSightAlpha` | slider | `0.4` | 0 to 1, step 0.05 | Opacity behind walls | How visible plates of units out of sight are. |
| `cvars.showEnemies` | dropdown | `"game"` | `"game"` The game's setting, `"show"` On, `"hide"` Off | Enemy plates | Turns these game plates on or off. The game's setting leaves them alone. |
| `cvars.showFriends` | dropdown | `"game"` | `"game"` The game's setting, `"show"` On, `"hide"` Off | Friendly player plates | Turns these game plates on or off. The game's setting leaves them alone. |
| `cvars.enemyMinions` | dropdown | `"game"` | `"game"` The game's setting, `"show"` On, `"hide"` Off | Enemy pets and minions | Turns these game plates on or off. The game's setting leaves them alone. |
| `cvars.friendlyMinions` | dropdown | `"game"` | `"game"` The game's setting, `"show"` On, `"hide"` Off | Friendly pets and minions | Turns these game plates on or off. The game's setting leaves them alone. |
| `cvars.friendlyNpcs` | dropdown | `"game"` | `"game"` The game's setting, `"show"` On, `"hide"` Off | Friendly NPC plates | Turns these game plates on or off. The game's setting leaves them alone. |
| `cvars.friendlyNameOnly` | dropdown | `"game"` | `"game"` The game's setting, `"show"` On, `"hide"` Off | Names only for friendly players in instances | Turns these game plates on or off. The game's setting leaves them alone. |

## QoL

Saved as `KstyleUIDB.profiles[<profile>].QoL.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `enabled` | toggle | `false` | `true` or `false` | KstyleUI quality of life | Small helpers for looting, merchants, quests, the camera and error text. |
| `fastLoot` | toggle | `true` | `true` or `false` | Faster auto loot | When the game auto loots, take every item the moment the window opens. |
| `lootFeed` | toggle | `true` | `true` or `false` | Loot feed | Short lines above the chat for what you loot, with icons, quality colours and coin colours. |
| `coinIcons` | toggle | `false` | `true` or `false` | Coin icons | Show coin icons instead of gold, silver and copper letters in the loot feed. |
| `autoRepair` | toggle | `true` | `true` or `false` | Repair by itself | Repair your gear at merchants and print the cost. |
| `guildRepair` | toggle | `false` | `true` or `false` | Guild funds first | Pay from the guild bank when your rank allows it. |
| `autoQuests` | toggle | `false` | `true` or `false` | Accept and turn in quests | Accept quests and hand in finished ones. A choice of rewards stays yours. |
| `autoGossip` | toggle | `false` | `true` or `false` | Select single gossip | Choose a lone gossip option when the NPC offers no quests. The pause key still works. |
| `ignoreTrivial` | toggle | `true` | `true` or `false` | Ignore low-level quests | Leave low-level quest offers for you to choose. |
| `questInstances` | toggle | `true` | `true` or `false` | Quest helpers in instances | Allow automatic quests and single gossip inside instances. |
| `questModifier` | dropdown | `"SHIFT"` | `"SHIFT"` Shift, `"CTRL"` Ctrl, `"ALT"` Alt | Pause key | Hold this key as you talk to a quest giver to do it yourself. |
| `skipCinematics` | toggle | `false` | `true` or `false` | Skip cinematics | Skip cancellable cinematics. Hold Shift to watch them. |
| `skipMode` | dropdown | `"cinematics"` | `"cinematics"` Cinematics, `"movies"` Movies, `"both"` Both | Skip which | Skip in-game cinematics, movies, or both. |
| `skipAuto` | toggle | `true` | `true` or `false` | Skip at once | Skip as it starts. Off, Escape skips without asking. |
| `skipDelay` | slider | `0` | 0 to 30, step 1 | Skip after | Seconds before skipping a cancellable cinematic; zero skips now. Hold Shift to watch. |
| `maxCamera` | toggle | `true` | `true` or `false` | Max camera distance | Let the camera zoom out as far as the game allows. |
| `alertSize` | slider | `28` | 14 to 64, step 1 | Alert text size | The size of the combat, talent, death and durability alerts. |
| `combatAlert` | toggle | `false` | `true` or `false` | Combat alert | Show large text as you enter or leave combat. |
| `combatAlertOn` | dropdown | `"both"` | `"both"` Both, `"enter"` Entering, `"leave"` Leaving | Show on | Show the alert as you enter combat, as you leave it, or both. |
| `combatEnterText` | text | `""` | text, up to 40 letters | Entering text | Blank shows +Combat. |
| `combatEnterColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Entering colour | The colour of the alert as you enter combat. |
| `combatEnterClass` | toggle | `false` | `true` or `false` | Entering in class colour | Use your class colour as you enter combat. |
| `combatLeaveText` | text | `""` | text, up to 40 letters | Leaving text | Blank shows -Combat. |
| `combatLeaveColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Leaving colour | The colour of the alert as you leave combat. |
| `combatLeaveClass` | toggle | `false` | `true` or `false` | Leaving in class colour | Use your class colour as you leave combat. |
| `talentAlert` | toggle | `false` | `true` or `false` | Unspent talents alert | Show text out of combat while you have talent points to spend. |
| `talentText` | text | `""` | text, up to 40 letters | Talent alert text | Blank shows Unspent talent points. |
| `talentColor` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Talent alert colour | The colour of the unspent talents alert. |
| `talentClass` | toggle | `false` | `true` or `false` | Talent alert in class colour | Use your class colour for the unspent talents alert. |
| `deathAlert` | toggle | `false` | `true` or `false` | Group death alert | Show large text when a party or raid member dies. |
| `deathSound` | dropdown | `"warning"` | `"none"` None, `"warning"` Raid warning, `"ready"` Ready check | Death sound | The sound that plays with a group death alert. |
| `durabilityAlert` | toggle | `false` | `true` or `false` | Low durability warning | Warn out of combat when worn gear wears down. |
| `durabilityPercent` | slider | `40` | 5 to 100, step 1 | Warn below | Warn when any worn item falls below this durability, in percent. |
| `durabilityY` | slider | `250` | -500 to 500, step 1 | Warning height | Moves the durability warning up or down from the screen centre. |
| `durabilityThrown` | toggle | `true` | `true` or `false` | Ignore thrown weapons | Leave out thrown weapons, which wear down with every throw. |
| `potionAlert` | toggle | `false` | `true` or `false` | Potion ready alert | Show large text when your potions are off cooldown again. |
| `crosshair` | dropdown | `"none"` | `"none"` None, `"thin"` Thin, `"normal"` Normal, `"thick"` Thick | Crosshair | A crosshair at the centre of the screen, over your character. |
| `crosshairShow` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"instances"` In instances, `"instancesCombat"` In instance combat | Show crosshair | When the crosshair shows. |
| `crosshairHLength` | slider | `40` | 1 to 500, step 1 | Horizontal length | The length of the horizontal line. |
| `crosshairHWidth` | slider | `0` | 0 to 20, step 1 | Horizontal thickness | The horizontal line's thickness in pixels; zero follows the style. |
| `crosshairVLength` | slider | `40` | 1 to 500, step 1 | Vertical length | The length of the vertical line. |
| `crosshairVWidth` | slider | `0` | 0 to 20, step 1 | Vertical thickness | The vertical line's thickness in pixels; zero follows the style. |
| `crosshairBorder` | slider | `0` | 0 to 5, step 1 | Outline | A dark outline around the lines, in pixels. |
| `crosshairX` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves the crosshair left or right. |
| `crosshairY` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves the crosshair up or down. |
| `crosshairRange` | toggle | `false` | `true` or `false` | Colour out of range | Colour the crosshair while your target is beyond the reach of your spells. |
| `crosshairRangeColor` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Out of range colour | The crosshair's colour while your target is out of range. |
| `crosshairMelee` | toggle | `false` | `true` or `false` | Melee range only | Count your target as out of range beyond melee range, for paladins and other melee fighters. |
| `cursorRing` | toggle | `false` | `true` or `false` | Cursor ring | A ring around the mouse pointer, so you can find it. |
| `cursorShow` | dropdown | `"always"` | `"always"` Always, `"combat"` In combat, `"instances"` In instances, `"instancesCombat"` In instance combat | Show cursor ring | When the cursor ring shows. |
| `cursorHidden` | toggle | `false` | `true` or `false` | Only while looking around | Show the ring only while you hold a mouse button to turn the camera. |
| `cursorDot` | toggle | `false` | `true` or `false` | Centre dot | A small dot at the centre of the ring. |
| `cursorTrail` | toggle | `false` | `true` or `false` | Cursor trail | Dots that follow the ring as the pointer moves. |
| `castRing` | toggle | `false` | `true` or `false` | Cast circle | A ring that fills as you cast, in the ring's colour. |
| `castSpark` | toggle | `true` | `true` or `false` | Cast spark | A bright edge on the filling cast and global cooldown circles. |
| `gcdRing` | toggle | `false` | `true` or `false` | Global cooldown circle | A ring that fills over the global cooldown, between the cursor ring and the cast circle. |
| `castAttach` | toggle | `true` | `true` or `false` | Cast circle on the pointer | Off puts the cast and global cooldown circles at the screen centre. |
| `cursorTexture` | dropdown | `"ring"` | `"ring"` Plain, `"ringBevel"` Bevelled | Ring style | The look of the cursor ring and its circles. |
| `cursorScale` | slider | `100` | 50 to 200, step 5 | Ring size | The size of the cursor ring and its circles, in percent. |
| `cursorOpacity` | slider | `70` | 10 to 100, step 5 | Ring opacity | How solid the cursor ring and its circles are, in percent. |
| `cursorClass` | toggle | `false` | `true` or `false` | Ring in class colour | Use your class colour for the cursor ring and its circles. |
| `cursorColor` | color | `{ r = 0.8275, g = 0.7098, b = 0.4549 }` | a colour { r, g, b }, each 0 to 1 | Ring colour | The colour of the cursor ring and its circles. |
| `stats` | toggle | `false` | `true` or `false` | Show character stats | Your stats as text at the top left of the screen. Move them in Layout Mode. |
| `statsList` | order | `the window's order` | a list of { id, shown, zone } holding each of `strength`, `agility`, `stamina`, `intellect`, `spirit`, `crit`, `spellCrit`, `haste`, `spellPower`, `healing`, `dodge`, `parry`, `block`, `armour`, `fps`, `home`, `world` once; zone is `left`, `centre` or `right` | Stats | Switch stats on and move them up or down. |
| `statsValue` | dropdown | `"percent"` | `"percent"` Percent, `"rating"` Rating, `"both"` Percent and rating | Show ratings as | Crit, haste, dodge, parry and block as a percentage, the rating, or both. |
| `statsColored` | toggle | `false` | `true` or `false` | Coloured values | Draw the values in the accent colour. |
| `statsShort` | toggle | `false` | `true` or `false` | Short labels | Abbreviate the stat names. |
| `statsScale` | slider | `100` | 50 to 200, step 5 | Stats size | The size of the stats text, in percent. |
| `statsInterval` | slider | `1` | 1 to 5, step 1 | Frame rate and latency every | Seconds between frame rate and latency updates. |
| `statsNetLabels` | toggle | `true` | `true` or `false` | Latency labels | Off shows only the milliseconds for home and world latency. |
| `dialogKeys` | toggle | `false` | `true` or `false` | Space continues dialogs | Space accepts, continues or hands in a quest and picks the first choice. Out of combat. |
| `numberKeys` | toggle | `false` | `true` or `false` | Number keys pick choices | Keys 1 to 9 pick the matching gossip or quest choice. Out of combat. |
| `confirmPopups` | toggle | `false` | `true` or `false` | Space confirms popups | Space clicks the first button of a popup. Out of combat. |
| `hideScreenshot` | toggle | `false` | `true` or `false` | Hide screenshot notice | Hide the message that says a screenshot was saved. |
| `announceReset` | toggle | `false` | `true` or `false` | Announce instance resets | Tell your party or raid when you reset instances. |
| `autoLog` | toggle | `false` | `true` or `false` | Combat log in instances | Start the combat log as you enter an instance and stop it as you leave. |
| `autoLogWhere` | dropdown | `"raid"` | `"raid"` Raids, `"party"` Dungeons, `"both"` Raids and dungeons, `"all"` All instances | Log in | The instances that start the combat log. |
| `autoLogNotice` | toggle | `true` | `true` or `false` | Combat log notice | Say in chat when the combat log starts or stops. |
| `autoLogDelay` | toggle | `false` | `true` or `false` | Keep logging 30 seconds | Stop the combat log 30 seconds after you leave, for recording tools that read it. |
| `hideToasts` | dropdown | `"none"` | `"none"` None, `"loot"` Loot, `"achievements"` Achievements, `"both"` Both | Hide toasts | Hide the loot or achievement toasts that pop up on screen. |
| `rollsClose` | slider | `0` | 0 to 60, step 1 | Close loot rolls after | Seconds before the loot rolls window closes once you open it; zero leaves it open. |
| `autoOpen` | toggle | `false` | `true` or `false` | Open containers | Open boxes and bags in your bags, out of combat and away from merchants, mail, banks and trades. |
| `openSkipWarbound` | toggle | `true` | `true` or `false` | Leave warbound containers | Leave containers bound to your account for your other characters. |
| `autoUnwrap` | toggle | `false` | `true` or `false` | Unwrap new mounts and toys | Clear the gift wrap from new mounts and toys in the collections. |
| `hideTransforms` | toggle | `false` | `true` or `false` | Hide item transforms | Take off costume, food and toy transforms out of combat. Disguises stay. |
| `cdCommand` | toggle | `false` | `true` or `false` | /cd opens the cooldown manager | Type /cd to open or close the game's cooldown manager settings. |
| `wayCommand` | toggle | `false` | `true` or `false` | /way command | Type /way x y, or /way zone x y, to pin a map waypoint and print its link. |
| `wayPaste` | toggle | `false` | `true` or `false` | /kpaste command | Paste /way lines; each pin follows the last as you arrive. /kpaste macro makes a bar macro. |
| `wayArrival` | toggle | `true` | `true` or `false` | Arrival message | Say in chat when you reach a /way or /kpaste pin. |
| `wayManual` | toggle | `false` | `true` or `false` | Arrival at your own pins | Also say when you reach a pin you placed on the map yourself. |
| `mapSidebars` | toggle | `false` | `true` or `false` | Clear world map sidebars | Lighten the black bars beside the full-screen world map. |
| `mapSidebarsOpacity` | slider | `0` | 0 to 100, step 5 | Sidebar opacity | How dark the bars beside the full-screen map stay, in percent. |
| `mapClickThrough` | toggle | `true` | `true` or `false` | Click through sidebars | Let clicks and camera turns pass through the bars beside the map. |
| `ahCurrent` | toggle | `false` | `true` or `false` | Current expansion at the auction house | Tick the auction house's Current Expansion Only filter when it opens, if the game offers it. |
| `guildCover` | toggle | `false` | `true` or `false` | Guild chat privacy cover | Cover guild chat in the guild and communities window until you click it. |
| `raidTools` | dropdown | `"never"` | `"never"` Never, `"raid"` In a raid, `"group"` In a party or raid, `"always"` Always | Show raid tools | Ready check, role check, pull timer and markers. Raids: leader and assistants only, unless Always. |
| `raidToolsShow` | dropdown | `"all"` | `"all"` One panel, `"two"` Two panels, `"group"` Group tools only, `"markers"` Markers only | Raid tools show | Every tool in one panel, the group tools and the markers in two panels, or only one of them. |
| `raidToolsCollapsed` | toggle | `false` | `true` or `false` | Start collapsed | Show only the raid tools button until you click it or press its key. |
| `raidToolsLayout` | dropdown | `"row"` | `"row"` Row, `"column"` Column | Raid tools layout | The buttons in one row or one column. |
| `raidToolsGrow` | dropdown | `"downright"` | `"downright"` Down and right, `"downleft"` Down and left, `"upright"` Up and right, `"upleft"` Up and left | Raid tools open | Which way the tools open from their button. |
| `raidToolsReady` | toggle | `false` | `true` or `false` | Open on ready check | Open the raid tools when a ready check starts. |
| `quickFire` | toggle | `false` | `true` or `false` | Quick fire world markers | Keys to place, undo or clear world markers at the pointer, in combat too. Bind them under KstyleUI. |
| `quietErrors` | toggle | `false` | `true` or `false` | Quiet error text | Hide the red cooldown, range and resource errors that flood the screen in combat. |
| `autoDelete` | toggle | `false` | `true` or `false` | Fill in the delete word | Type the confirmation word when you delete a good item. You still click Yes. |
| `autoResurrect` | toggle | `false` | `true` or `false` | Accept resurrection | Accept a resurrection out of combat the moment it is offered, unless the game makes you wait. |
| `moveAlert` | toggle | `false` | `true` or `false` | Movement alert | Count down your movement spells while they cool down. Move it in Layout Mode. |
| `moveSprint` | toggle | `true` | `true` or `false` | 11305 | Count this spell down while it cools. |
| `moveCombat` | toggle | `false` | `true` or `false` | Only in combat | Show the movement alert only while you are in combat. |
| `moveMode` | dropdown | `"text"` | `"text"` Name and time, `"timeFirst"` Time and name, `"time"` Time left, `"icon"` Icon, `"bar"` Bar | Show as | Text with the spell's name, the time alone, an icon or a bar. |
| `moveSize` | slider | `18` | 8 to 72, step 1 | Movement text size | The size of the movement alert's text. |
| `moveIconSize` | slider | `40` | 16 to 128, step 1 | Movement icon size | The size of the movement alert's icon. |
| `moveDecimal` | toggle | `false` | `true` or `false` | Tenths under 3 seconds | Show the last three seconds in tenths. |
| `moveTexture` | texture | `"Flat"` | a texture name | Bar texture | The texture the bar is filled with. |
| `moveBarIcon` | toggle | `true` | `true` or `false` | Icon on the bar | Show the spell's icon at the bar's left end. |
| `moveBarText` | toggle | `true` | `true` or `false` | Time on the bar | Show the time left after the spell's name on the bar. |
| `moveClass` | toggle | `false` | `true` or `false` | Movement alert in class colour | Use your class colour for the movement alert's text or bar. |
| `moveColor` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Movement alert colour | The colour of the movement alert's text or bar. |
| `moveSound` | dropdown | `"none"` | `"none"` None, `"warning"` Raid warning, `"ready"` Ready check | Ready sound | The sound that plays when a movement spell is ready. |
| `moveVoice` | dropdown | `-1` | `-1` None | Speak when ready | Say the spell's name in this voice when it is ready, instead of the sound. |
| `moveVolume` | slider | `100` | 0 to 100, step 5 | Speech volume | How loud the spoken name is, in percent. |
| `rangeText` | toggle | `true` | `true` or `false` | Target distance | Yards to your target, from your spells: green in reach, orange past it. Move it in Layout Mode. |
| `rangeFormat` | dropdown | `"range"` | `"range"` 30-35, `"plus"` 30+, `"min"` 30 | Distance format | A band of yards, its lower end with a plus, or the lower end alone. |
| `rangeAlign` | dropdown | `"CENTER"` | `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text align | Line the distance up to the left, the centre or the right of its box. |
| `rangeSize` | slider | `18` | 10 to 48, step 1 | Distance text size | The size of the target distance text. |

## Skins

Saved as `KstyleUIDB.profiles[<profile>].Skins.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `steelButtons` | toggle | `true` | `true` or `false` | Steel window buttons | Give window buttons steel surfaces and clearer states. Off restores the previous finish. |
| `windowMetrics` | toggle | `true` | `true` or `false` | Consistent window spacing | Use shared window sizes and spacing. Off restores previous layouts; reload to apply. |
| `restyleAddons` | toggle | `true` | `true` or `false` | Restyle other addons' text | KstyleUI fonts and colours in addon panels, at their sizes. Off restores theirs; reload to apply. |
| `contextMenus.enabled` | toggle | `true` | `true` or `false` | Context menus | Style KstyleUI's tracking, addon and quest menus outside combat. Off keeps Blizzard's look. |
| `character.enabled` | toggle | `true` | `true` or `false` | Character sheet | Restyles the character window: equipment, stats, reputation and currency. |
| `spellbook.enabled` | toggle | `true` | `true` or `false` | Spellbook | Restyles the spellbook: its window, pages, spell icons and search. |
| `talents.enabled` | toggle | `true` | `true` or `false` | Talents | Restyles the talent window's frame, search, buttons and point counter. |
| `worldMap.enabled` | toggle | `true` | `true` or `false` | World map | Restyles the world map's frame, title bar, buttons and navigation bar. |
| `questLog.enabled` | toggle | `true` | `true` or `false` | Quest log | Restyles the quest list and quest details beside the world map. |
| `tracker.enabled` | toggle | `true` | `true` or `false` | Objective tracker | Restyles the quest and objective tracker beside the minimap. |
| `quests.enabled` | toggle | `true` | `true` or `false` | Quest card | Shows your tracked quests in the story rail, a few at a time; the wheel scrolls to the rest. |
| `gameMenu.enabled` | toggle | `true` | `true` or `false` | Game menu | Restyles the game menu that Escape opens. |
| `groupFinder.enabled` | toggle | `true` | `true` or `false` | Group finder | Restyles the Looking for Group window: listing, browsing and the who list. |
| `mail.enabled` | toggle | `true` | `true` or `false` | Mail | Restyles the inbox, the send mail form and open letters. |
| `merchant.enabled` | toggle | `true` | `true` or `false` | Merchant | Restyles the vendor window and its buyback page. |
| `trainer.enabled` | toggle | `true` | `true` or `false` | Trainer | Restyles the class and profession trainer window. |
| `professions.enabled` | toggle | `true` | `true` or `false` | Professions | Restyles the professions window, its recipe list and its overview page. |
| `friends.enabled` | toggle | `true` | `true` or `false` | Friends list | Restyles the friends, ignore, raid and quick join tabs. |
| `communities.enabled` | toggle | `true` | `true` or `false` | Guild and communities | Restyles the guild and communities window: lists, chat, tabs and buttons. |
| `legacy.enabled` | toggle | `true` | `true` or `false` | Legacy | Restyles the Legacy window: its tabs, bars, lists and buttons. |
| `loot.enabled` | toggle | `true` | `true` or `false` | Loot window | Restyles the loot window: a glass panel and a tile for each item. |
| `lootRolls.enabled` | toggle | `true` | `true` or `false` | Loot rolls | Restyles the need, greed and pass rolls in a group. |
| `popups.enabled` | toggle | `true` | `true` or `false` | Popups | Restyles the game's confirmation popups and their buttons. |
| `readyCheck.enabled` | toggle | `true` | `true` or `false` | Ready check | Restyles the ready check question and its two buttons. |
| `addonList.enabled` | toggle | `true` | `true` or `false` | Addon list | Restyles the addon list: its rows, check boxes, search and buttons. |
| `encounterWarnings.enabled` | toggle | `true` | `true` or `false` | Encounter warnings | Puts boss emotes and raid warnings on a glass lane above the target. |
| `questie.enabled` | toggle | `true` | `true` or `false` | Questie | Gives Questie's own quest tracker the KstyleUI card and header. |
| `restedXP.enabled` | toggle | `true` | `true` or `false` | RestedXP | Gives RestedXP Guides the KstyleUI theme and restyles its windows. |
| `zygor.enabled` | toggle | `true` | `true` or `false` | Zygor | Gives Zygor Guides Viewer the KstyleUI theme and puts its guide in a card in the top left corner. |
| `character.qualityBorders` | toggle | `true` | `true` or `false` | Quality borders | Colours each equipment slot's border by its item's quality. |
| `character.qualityFrom` | dropdown | `2` | `0` Poor and better, `1` Common and better, `2` Uncommon and better, `3` Rare and better, `4` Epic and better | Colour borders from | The lowest item quality that colours a slot border. |
| `character.itemLevels` | toggle | `true` | `true` or `false` | Item levels | Shows each piece of gear's item level on your equipment and on players you inspect. |
| `worldMap.routes` | toggle | `true` | `true` or `false` | Search and routes | Search client destinations and show a route with estimated travel time. |
| `worldMap.followRoads` | toggle | `true` | `true` or `false` | Follow roads | Follow roads, flights and boats when connected; use a straight line otherwise. |
| `worldMap.travelStops` | toggle | `true` | `true` or `false` | Travel stops | Add zeppelins, the tram, sea crossings, your hearthstone and teleports when they are faster. |
| `worldMap.dungeonLevels` | toggle | `true` | `true` or `false` | Dungeon level ranges | Show the client's level range in dungeon and raid entrance tooltips. |
| `worldMap.zoneLevels` | toggle | `true` | `true` or `false` | Zone level ranges | Show zone level ranges on continent maps. |
| `worldMap.entrances` | toggle | `true` | `true` or `false` | Dungeon entrances | Show Blizzard's dungeon and raid entrance pins on the map. |
| `worldMap.services` | toggle | `true` | `true` or `false` | Nearest services | Remember the innkeepers, trainers, banks and vendors you visit, pin them and find the nearest. |
| `worldMap.questRoutes` | toggle | `true` | `true` or `false` | Click a quest to route | Clicking a quest on the quest card also routes to it on the world map. |
| `worldMap.reveal` | toggle | `false` | `true` or `false` | Reveal unexplored areas | Show the map's unexplored areas, dimmed, from the game's own map art. |
| `tracker.panel` | toggle | `true` | `true` or `false` | Glass panel | Draws a KstyleUI glass panel behind the tracker. |
| `tracker.font` | toggle | `true` | `true` or `false` | Skin font | Uses the skin's font for tracker text. Turning it off needs a reload. |
| `tracker.titles` | toggle | `true` | `true` or `false` | Gold titles | Colours quest titles in quest gold instead of Blizzard's quest colours. |
| `tracker.counts` | toggle | `true` | `true` or `false` | Counts on the right | Moves each objective's count, such as 0/4, to the right of its line. |
| `quests.partyProgress` | toggle | `true` | `true` or `false` | Show party progress on quests | Show party members' objectives when you hover a quest. |
| `quests.continuation` | toggle | `true` | `true` or `false` | Show the next quest | Let the next quest continue under a soft fade. Off shows only complete quest rows. |
| `quests.shown` | slider | `4` | 1 to 8, step 1 | Quests shown | How many quests the card shows at once. |
| `mail.qualityRims` | toggle | `true` | `true` or `false` | Quality rims | Rings each item in the item's quality colour. |
| `merchant.qualityRims` | toggle | `true` | `true` or `false` | Quality rims | Rings each item in the item's quality colour. |
| `professions.qualityRims` | toggle | `true` | `true` or `false` | Quality rims | Rings each item in the item's quality colour. |
| `legacy.pageArt` | toggle | `false` | `true` or `false` | Page art | Shows Blizzard's art behind the Legacy pages instead of a plain dark panel. |
| `loot.qualityBorders` | toggle | `true` | `true` or `false` | Quality borders | Colours each loot icon's border by its item's quality. |
| `loot.qualityFrom` | dropdown | `2` | `0` Poor and better, `1` Common and better, `2` Uncommon and better, `3` Rare and better, `4` Epic and better | Colour borders from | The lowest item quality that colours a border. |
| `lootRolls.qualityBorders` | toggle | `true` | `true` or `false` | Quality borders | Colours each roll's item border by its quality. |
| `lootRolls.qualityFrom` | dropdown | `2` | `0` Poor and better, `1` Common and better, `2` Uncommon and better, `3` Rare and better, `4` Epic and better | Colour borders from | The lowest item quality that colours a border. |
| `restedXP.compose` | toggle | `true` | `true` or `false` | Trim the guide card | Ends the guide card under its steps. Off ends it at RestedXP's own window foot. |
| `restedXP.fit` | toggle | `true` | `true` or `false` | Fit guide to its steps | Lets the guide card shrink to its steps. Off keeps it at least as tall as the quest card. |
| `restedXP.rail` | toggle | `true` | `true` or `false` | Guide card | Puts the guide in its own card in the top left corner. Drag the guide away to keep your spot. |
| `restedXP.boxes` | toggle | `true` | `true` or `false` | Dock RestedXP's boxes | Docks RestedXP's target and item boxes under the guide's card. Drag one away to keep your spot. |
| `restedXP.arrowYields` | toggle | `true` | `true` or `false` | Arrow text makes way for zone names | Hides the guide arrow's step text while the game shows the name of the zone you enter. |
| `zygor.fit` | toggle | `true` | `true` or `false` | Fit guide to its steps | Size the guide to its steps, never past its card. Off stretches it over its card. |
| `zygor.rail` | toggle | `true` | `true` or `false` | Guide card | Puts the guide in its own card in the top left corner. Drag the guide away to keep your spot. |
| `text.font` | dropdown | `"appearance"` | one of `"appearance"` Interface font, then choice list 2 (end of this file) | Font | The font of skinned window titles, headers and lists. |
| `text.size` | slider | `1` | 0.8 to 1.5, step 0.05 | Text size | Makes the text in skinned windows larger or smaller. |
| `text.outline` | dropdown | `"shadow"` | `"shadow"` Soft shadow, `"outline"` Thin outline, `"thick"` Thick outline | Text edge | A soft shadow or an outline behind skinned text. |
| `bars.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The fill of reputation, currency and quest progress bars. |
| `bars.color` | dropdown | `"reaction"` | `"reaction"` Standing or reaction, `"class"` Class colour, `"custom"` Custom colour | Bar colour | Colours bars by their standing, by your class, or with one colour. |
| `bars.customColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar colour when Bar colour is set to custom. |
| `bars.fill` | dropdown | `"left"` | `"left"` Left to right, `"right"` Right to left | Bar fill direction | Which end skinned bars fill from. |
| `accent.source` | dropdown | `"appearance"` | `"appearance"` Interface accent, `"class"` Class colour, `"custom"` Custom colour | Accent colour | The colour of selected tabs, headers and hairlines in skinned windows. |
| `accent.color` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The accent when Accent colour is set to custom. |
| `cards.line` | toggle | `false` | `true` or `false` | Thin-line cards | Bare quest and guide cards in the thin-line frames' faces. Birg turns it on. |

## Tooltips

Saved as `KstyleUIDB.profiles[<profile>].Tooltips.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `anchor` | dropdown | `"cursorOutOfCombat"` | `"fixed"` Tooltip anchor, `"cursor"` Mouse cursor, `"cursorOutOfCombat"` Mouse cursor out of combat | Tooltip position | The combat choice follows the mouse outside combat and uses the Layout Mode anchor in combat. |
| `minimapAnchor` | toggle | `true` | `true` or `false` | Keep minimap clear | Place minimap tooltips beside the map. Turn off to use Tooltip position for them. |
| `cursorX` | slider | `0` | -64 to 64, step 1 | Cursor offset X | How far right of the mouse the tooltip sits. |
| `cursorY` | slider | `0` | -64 to 64, step 1 | Cursor offset Y | How far above the mouse the tooltip sits. |
| `cursorSide` | dropdown | `"ANCHOR_CURSOR_RIGHT"` | `"ANCHOR_CURSOR_RIGHT"` Right, `"ANCHOR_CURSOR_LEFT"` Left, `"ANCHOR_CURSOR"` Above | Cursor side | Where the tooltip opens beside the mouse. |
| `growth` | dropdown | `"auto"` | `"auto"` Automatic, `"up"` Up, `"down"` Down | Growth direction | How a tooltip at the Layout Mode anchor grows. Automatic grows away from the screen edge. |
| `show` | dropdown | `"always"` | `"always"` Always, `"outOfCombat"` Out of combat, `"outOfBoss"` Out of boss fights, `"never"` Never | Show tooltips | Hide the game tooltip in combat, in boss fights or always. The peek key still shows it. |
| `peekKey` | dropdown | `"SHIFT"` | `"none"` None, `"SHIFT"` Shift, `"CTRL"` Ctrl, `"ALT"` Alt | Peek key | Hold this key as a tooltip opens to see it while tooltips are hidden. |
| `hierarchy` | toggle | `true` | `true` or `false` | Clear tooltip hierarchy | Larger titles, readable lines and smaller icons. Off restores the original sizes and title face. |
| `qualityColors` | toggle | `true` | `true` or `false` | Refined tooltip colours | Softer item qualities, bright stat lines and readable hostile names. Off uses original colours. |
| `followFont` | toggle | `true` | `true` or `false` | Use KstyleUI's font | Tooltips use the font from Appearance. Turn off to pick a font for each kind of line. |
| `title.font` | font | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Title font | The typeface for these lines while Use KstyleUI's font is off. |
| `title.size` | slider | `13` | 8 to 32, step 1 | Title size | The text size in KstyleUI units; Appearance's text size scales it too. |
| `title.outline` | dropdown | `"NONE"` | `"NONE"` None, `"OUTLINE"` Thin, `"THICKOUTLINE"` Thick | Title outline | An outline instead of the soft shadow, for busy backgrounds. |
| `body.font` | font | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Line font | The typeface for these lines while Use KstyleUI's font is off. |
| `body.size` | slider | `12` | 8 to 32, step 1 | Line size | The text size in KstyleUI units; Appearance's text size scales it too. |
| `body.outline` | dropdown | `"NONE"` | `"NONE"` None, `"OUTLINE"` Thin, `"THICKOUTLINE"` Thick | Line outline | An outline instead of the soft shadow, for busy backgrounds. |
| `small.font` | font | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Small line font | The typeface for these lines while Use KstyleUI's font is off. |
| `small.size` | slider | `11` | 8 to 32, step 1 | Small line size | The text size in KstyleUI units; Appearance's text size scales it too. |
| `small.outline` | dropdown | `"NONE"` | `"NONE"` None, `"OUTLINE"` Thin, `"THICKOUTLINE"` Thick | Small line outline | An outline instead of the soft shadow, for busy backgrounds. |
| `qualityEdge` | toggle | `false` | `true` or `false` | Item quality edge | Lights the tooltip's edge in the item's quality colour, from uncommon up. |
| `divider` | toggle | `true` | `true` or `false` | Title divider | Draws a gilt line under the tooltip's title. |
| `softColors` | toggle | `true` | `true` or `false` | Soft line colours | Turns Blizzard's gold and white lines into KstyleUI's greys. Coloured lines stay. |
| `accentSource` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent colour | The colour of the You target and spell icon rims: your class colour or one you pick. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The tooltip accent when Accent colour is set to custom. |
| `playerTitles` | toggle | `true` | `true` or `false` | Player titles | Keep titles in player names. Off shows the character name alone. |
| `classNames` | toggle | `true` | `true` or `false` | Class colours | Colours player names by class and other names by reaction. |
| `guildLine` | toggle | `true` | `true` or `false` | Guild line | Shows a player's guild in angle brackets, green for your own guild. |
| `guildRank` | toggle | `false` | `true` or `false` | Guild rank | Adds the player's guild rank after the guild name. |
| `targetLine` | toggle | `true` | `true` or `false` | Target line | Adds a line naming the unit's target, or You in the accent colour. |
| `awayTag` | toggle | `false` | `true` or `false` | Away and busy tag | Adds <AFK> or <DND> after the names of away or busy players. |
| `mountLine` | toggle | `false` | `true` or `false` | Mount line | Adds the mount a player rides, when the game shares it. |
| `itemLevel` | toggle | `false` | `true` or `false` | Item level | Adds a player's item level. Other players are inspected out of combat, a few seconds apart. |
| `levelColor` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours the unit's level from grey for trivial to red for far above you. |
| `classLine` | toggle | `false` | `true` or `false` | Class-coloured class | Colours the class on a player's level line in the class colour. |
| `compactLevel` | toggle | `false` | `true` or `false` | Compact level line | Drops the word Level and the (Player) tag from the level line. |
| `factionColor` | toggle | `false` | `true` or `false` | Faction colour | Colours the Alliance or Horde line in its faction colour. |
| `unitEdge` | toggle | `false` | `true` or `false` | Unit edge | Lights the tooltip's edge in the unit's class or reaction colour. |
| `buffs.shown` | toggle | `false` | `true` or `false` | Player buffs | Shows a player's buffs as icons beside the tooltip whenever the game shares them. |
| `buffs.position` | dropdown | `"BOTTOM"` | `"BOTTOM"` Bottom, `"TOP"` Top, `"LEFT"` Left, `"RIGHT"` Right | Position | The side of the tooltip the buff icons sit on. |
| `buffs.size` | slider | `20` | 12 to 40, step 1 | Icon size | The size of each buff icon, in KstyleUI units. |
| `buffs.perRow` | slider | `8` | 1 to 16, step 1 | Icons per row | How many buff icons sit in each row. |
| `buffs.x` | slider | `0` | -100 to 100, step 1 | Buff offset X | Moves the buff icons right, or left when negative. |
| `buffs.y` | slider | `0` | -100 to 100, step 1 | Buff offset Y | Moves the buff icons up, or down when negative. |
| `healthBar` | toggle | `true` | `true` or `false` | Health bar | Shows the unit's health on a KstyleUI bar under the tooltip. |
| `bar.texture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The fill texture of the health bar. |
| `bar.color` | dropdown | `"class"` | `"class"` Class colour, `"reaction"` Reaction colour, `"custom"` Custom colour | Bar colour | Class colour for players, reaction colour for everyone, or a colour you pick. |
| `bar.custom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The health bar colour when Bar colour is set to custom. |
| `bar.orientation` | dropdown | `"HORIZONTAL"` | `"HORIZONTAL"` Horizontal, `"VERTICAL"` Vertical | Bar orientation | A horizontal bar under the tooltip, or a vertical bar beside it. |
| `bar.reverse` | toggle | `false` | `true` or `false` | Reverse fill | Fills the bar from the right, or from the top when it is vertical. |
| `bar.size` | slider | `12` | 2 to 16, step 1 | Bar thickness | How thick the health bar is, in KstyleUI units. |
| `maxStack` | toggle | `false` | `true` or `false` | Maximum stack | Adds the maximum stack size to stackable item tooltips. |
| `itemID` | toggle | `false` | `true` or `false` | Item ID | Adds the item's ID to item tooltips. |
| `spellID` | toggle | `false` | `true` or `false` | Spell ID | Adds the spell's ID to spell and aura tooltips. |
| `iconID` | toggle | `false` | `true` or `false` | Icon ID | Adds the icon's file ID to item, spell and aura tooltips. |
| `idKey` | dropdown | `"none"` | `"none"` None, `"SHIFT"` Shift, `"CTRL"` Ctrl, `"ALT"` Alt | ID key | Shows the item, spell and icon ID lines only while this key is held. |
| `stackKey` | dropdown | `"none"` | `"none"` None, `"SHIFT"` Shift, `"CTRL"` Ctrl, `"ALT"` Alt | Stack key | Shows the maximum stack line only while this key is held. |
| `detailed` | dropdown | `"game"` | `"game"` Game setting, `"on"` On, `"off"` Off | Detailed tooltips | Blizzard's longer spell descriptions. Game setting leaves the game's own choice alone. |
| `icon` | toggle | `true` | `true` or `false` | Icon | Shows the item or spell icon in the tooltip's top left corner. |
| `iconSize` | slider | `44` | 20 to 64, step 1 | Icon size | The size of that icon, in KstyleUI units. |

## UnitFrames

Saved as `KstyleUIDB.profiles[<profile>].UnitFrames.<key>`.

| Key | Type | Default | Allowed | Label | Help |
| --- | --- | --- | --- | --- | --- |
| `auraLayout` | dropdown | `"rows"` | `"rows"` Rows above frames, `"fan"` Crest fan | Aura layout | Place auras above their frames or restore the crest fan. |
| `castbarOnFrame` | toggle | `true` | `true` or `false` | Cast bars on unit frames | Puts each cast bar on its frame. Off restores both bars above the crest. |
| `castOutcomes` | toggle | `true` | `true` or `false` | Readable cast outcomes | Keeps failed casts readable and acknowledges channels. Off restores the original cast effects. |
| `castCaster` | toggle | `true` | `true` or `false` | Cast targets and interrupts | Shows who target and focus casts are aimed at, who interrupted them and if you can interrupt. |
| `castbarRaise` | toggle | `false` | `true` or `false` | Cast bars above other frames | Draws every unit frame cast bar above other frames so nothing covers it. |
| `healthDecimal` | toggle | `false` | `true` or `false` | Health percent with a decimal | Shows health percentages with one decimal place. Shortened health values already show one. |
| `unitTooltip` | dropdown | `"always"` | `"always"` Always, `"noCombat"` Out of combat, `"never"` Never | Unit tooltips | When hovering a unit frame shows the unit's tooltip. |
| `healthDecimalBoss` | toggle | `false` | `true` or `false` | Boss health percent with two decimals | Shows boss frame health percentages with two decimal places, such as 41.27%. |
| `healthDecimalTrim` | toggle | `false` | `true` or `false` | Hide trailing zeros | Shows 41% rather than 41.0%, and 41.5% rather than 41.50%. |
| `healthDecimalPercentOnly` | toggle | `true` | `true` or `false` | Boss decimals on percentages only | Off gives boss health values two decimals too, such as 240.55K. |
| `targetSounds` | toggle | `false` | `true` or `false` | Target lost sound | Plays the game's sound when you lose your target while KstyleUI hides Blizzard's target frame. |
| `reactionColors` | toggle | `false` | `true` or `false` | Custom reaction colours | Your own colours for hostile, neutral, friendly and tapped units on bars that follow reaction. |
| `hostileColor` | color | `{ r = 0.8784, g = 0.2314, b = 0.2471 }` | a colour { r, g, b }, each 0 to 1 | Hostile colour | The bar colour for these units while custom reaction colours are on. |
| `neutralColor` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Neutral colour | The bar colour for these units while custom reaction colours are on. |
| `friendlyColor` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Friendly colour | The bar colour for these units while custom reaction colours are on. |
| `tappedColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Tapped colour | The bar colour for these units while custom reaction colours are on. |
| `dispelCustom` | toggle | `false` | `true` or `false` | Own dispel colours | Colours the dispel overlay, edge and type icon and the aura dispel edges in the colours below. |
| `dispelMagic` | color | `{ r = 0.3529, g = 0.6627, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Magic colour | The colour of this debuff type. |
| `dispelCurse` | color | `{ r = 0.7137, g = 0.4863, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Curse colour | The colour of this debuff type. |
| `dispelPoison` | color | `{ r = 0.4353, g = 0.8627, b = 0.3529 }` | a colour { r, g, b }, each 0 to 1 | Poison colour | The colour of this debuff type. |
| `dispelDisease` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Disease colour | The colour of this debuff type. |
| `dispelBleed` | color | `{ r = 0.8863, g = 0.3216, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Bleed colour | The colour of this debuff type. |
| `stableSlabNames` | toggle | `true` | `true` or `false` | Keep Medallions name face | Shorten long names in the same face and capitals. Off allows the original body face. |
| `singleSlabLevel` | toggle | `true` | `true` or `false` | Show each level once | Keep the portrait level and leave room for names. Off repeats the level beside the name. |
| `slabCaps` | toggle | `true` | `true` or `false` | Forged slab ends | Ends each Medallions frame and cast bar in a cut steel cap. Off restores the rounded ends. |
| `predictionTint` | toggle | `true` | `true` or `false` | Heal prediction in the bar's colour | Draws incoming heals as a faint part of the health fill. Off restores the green segment. |
| `fittedSlabs` | toggle | `true` | `true` or `false` | Fitted slabs | Docks slabs into the crest, evens bars, colours power by type, sockets icons. Off: earlier slabs. |
| `lineFrames` | toggle | `false` | `true` or `false` | Thin-line frames | Medallions: player, target, pet and target's target draw as a portrait on a thin health line. |
| `lineTargetHealth` | toggle | `true` | `true` or `false` | Target health on the badge | Thin-line frames: the target's badge shows its health, shortened. Off shows its level. |
| `lineRank` | toggle | `true` | `true` or `false` | Elite and boss marks | Thin-line frames: an elite, rare or boss target wears a forged mark around its portrait. |
| `hideBlizzard` | toggle | `true` | `true` or `false` | Hide Blizzard's unit frames | Hides Blizzard's player, target, focus, pet and boss frames that KstyleUI replaces. |
| `accent` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Accent | The colour of the portrait frames, and of the badges on round portraits. |
| `accentColor` | color | `{ r = 0.6667, g = 0.8275, b = 0.4471 }` | a colour { r, g, b }, each 0 to 1 | Custom accent | The accent colour when the accent is custom. |
| `dangerEdge` | toggle | `true` | `true` or `false` | Restrained danger edge | Keeps danger at the edges and hides it with the UI. Off restores the original red glow. |
| `cleanLowRing` | toggle | `true` | `true` or `false` | Clean player danger ring | A smooth ring on you, a still red rim on enemies. Off restores every portrait's smoky pulse. |
| `edit` | dropdown | `"player"` | `"player"` Player, `"target"` Target, `"targettarget"` Target of target, `"focus"` Focus, `"focustarget"` Focus target, `"pet"` Pet, `"boss"` Boss | Frame to customise | Pick a frame to show its settings below. |
| `player.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `player.clickHidden` | toggle | `false` | `true` or `false` | Clickable while hidden | While Panels or its Shown rule hides this frame, a left click on its place still targets you. |
| `player.style` | dropdown | `"column"` | `"column"` Standard, `"plate"` Plate | Style | Medallions: Standard, the slab. Frames: Column or Vitals line. Plate: a panel. |
| `player.portrait` | toggle | `true` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `player.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon, `"custom"` Custom image | Portrait style | A 2D character portrait, your class icon or a picture of your own. |
| `player.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `player.portraitSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `player.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `player.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `player.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `player.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `player.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `player.level` | toggle | `true` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `player.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `player.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `player.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `player.healthColor` | dropdown | `"hud"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `player.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `player.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `player.healthText` | dropdown | `"both"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `player.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `player.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `player.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `player.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `player.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `player.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `player.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `player.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `player.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `player.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `player.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `player.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `player.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `player.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `player.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `player.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `player.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `player.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `player.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `player.dispelOverlay` | dropdown | `""` | `""` Off, `"health"` Health bar, `"frame"` Whole frame | Dispel overlay | Washes the health bar or the whole frame in a debuff's dispel colour. |
| `player.dispelAlpha` | slider | `0.3` | 0.05 to 1, step 0.05 | Highlight fill opacity | How strongly the debuff type's colour tints the frame. |
| `player.dispelEdge` | toggle | `false` | `true` or `false` | Dispel edge | Outlines the frame in a debuff's dispel colour. |
| `player.dispelIcon` | dropdown | `""` | `""` Off, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Dispel type icon | Shows the type icon of a debuff you can dispel on the health bar. Off shows none. |
| `player.dispelIconSize` | slider | `14` | 8 to 40, step 1 | Dispel type icon size | The dispel type icon's size. |
| `player.dispelFilter` | dropdown | `"PLAYER"` | `"PLAYER"` Debuffs you can dispel, `"GROUP"` Debuffs anyone in the group can dispel | Highlight debuffs | Highlights debuffs you can dispel, or ones anyone in the group can. |
| `player.totems` | toggle | `false` | `true` or `false` | Totem timers | Shows your totems and their time left beside the player frame. |
| `player.totemPosition` | dropdown | `"RIGHT"` | `"ABOVE"` Above the frame, `"BELOW"` Below the frame, `"LEFT"` Left of the frame, `"RIGHT"` Right of the frame | Totem position | Which side of the player frame the totems sit on. |
| `player.totemSize` | slider | `24` | 16 to 48, step 1 | Totem size | The size of each totem icon in units. |
| `player.power` | toggle | `true` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `player.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `player.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `player.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `player.powerHeight` | slider | `7` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `player.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `player.powerText` | dropdown | `"auto"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `player.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `player.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `player.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `player.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `player.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `player.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `player.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `player.powerCost` | toggle | `false` | `true` or `false` | Spell cost | While you cast, marks the power the spell will cost at the end of the fill. |
| `player.powerCostColor` | color | `{ r = 1, g = 1, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Spell cost colour | The colour of the spell cost mark. |
| `player.manaSpark` | toggle | `false` | `true` or `false` | Five-second rule | After you spend mana, a spark crosses the bar for the five seconds before regeneration resumes. |
| `player.energyTick` | toggle | `true` | `true` or `false` | Energy tick | Rogues and cat druids: a spark sweeps the energy bar between the two-second energy ticks. |
| `player.powerMana` | toggle | `false` | `true` or `false` | Mana in forms | Druids: shows mana in bear and cat form; the class resource bar shows the form's power. |
| `player.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `player.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `player.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `player.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `player.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `player.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `player.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `player.fonts.name.size` | slider | `22` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `player.fonts.name.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `player.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `player.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `player.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `player.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `player.fonts.health.size` | slider | `15` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `player.fonts.health.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `player.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `player.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `player.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `player.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `player.fonts.power.size` | slider | `12` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `player.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `player.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `player.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `player.fonts.level.size` | slider | `14` | 6 to 32, step 1 | Level text: Text size | The size of this text, in interface units. |
| `player.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `player.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `player.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `player.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `player.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `player.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `player.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `player.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `player.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `player.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `player.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `player.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `player.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `player.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `player.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `player.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `player.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `player.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `player.textBar` | toggle | `false` | `true` or `false` | Text bar | A strip with left, centre and right text. It takes its room from the frame, so nothing moves. |
| `player.textBarPlace` | dropdown | `"BOTTOM"` | `"BOTTOM"` Bottom of the frame, `"TOP"` Top of the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Text bar place | The frame's bottom or top edge, or below or above it with a gap. |
| `player.textBarHeight` | slider | `16` | 8 to 40, step 1 | Text bar height | The strip's height in units. |
| `player.textBarWidth` | slider | `0` | 0 to 400, step 1 | Text bar width | The strip's width when it sits apart, centred on the frame. 0 matches the frame. |
| `player.textBarStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Text bar strata | Which layer the strip draws in. |
| `player.textBarIcon` | dropdown | `""` | `""` None, `"LEFT"` Left, `"RIGHT"` Right | Class icon | The unit's class icon at one end of the strip. |
| `player.textBarLeft.font` | font | `""` | one of choice list 3 (end of this file) | Left text: Font | Uses the role font unless you choose a font for this text. |
| `player.textBarLeft.size` | slider | `12` | 6 to 32, step 1 | Left text: Text size | The size of this text, in interface units. |
| `player.textBarLeft.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Left text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.textBarLeft.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Left text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.textBarLeft.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Left text: Custom text colour | The text colour when its colour mode is custom. |
| `player.textBarLeft.textFormat` | text | `""` | text, up to 160 letters | Left text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `player.textBarLeft.width` | slider | `100` | 20 to 100, step 5 | Left text: Text width | How much of the frame's width this text may use, in percent. |
| `player.textBarLeft.x` | slider | `0` | -50 to 50, step 1 | Left text: Horizontal offset | Moves this text left or right. |
| `player.textBarLeft.y` | slider | `0` | -50 to 50, step 1 | Left text: Vertical offset | Moves this text up or down. |
| `player.textBarCenter.font` | font | `""` | one of choice list 3 (end of this file) | Centre text: Font | Uses the role font unless you choose a font for this text. |
| `player.textBarCenter.size` | slider | `12` | 6 to 32, step 1 | Centre text: Text size | The size of this text, in interface units. |
| `player.textBarCenter.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Centre text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.textBarCenter.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Centre text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.textBarCenter.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Centre text: Custom text colour | The text colour when its colour mode is custom. |
| `player.textBarCenter.textFormat` | text | `""` | text, up to 160 letters | Centre text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `player.textBarCenter.width` | slider | `100` | 20 to 100, step 5 | Centre text: Text width | How much of the frame's width this text may use, in percent. |
| `player.textBarCenter.x` | slider | `0` | -50 to 50, step 1 | Centre text: Horizontal offset | Moves this text left or right. |
| `player.textBarCenter.y` | slider | `0` | -50 to 50, step 1 | Centre text: Vertical offset | Moves this text up or down. |
| `player.textBarRight.font` | font | `""` | one of choice list 3 (end of this file) | Right text: Font | Uses the role font unless you choose a font for this text. |
| `player.textBarRight.size` | slider | `12` | 6 to 32, step 1 | Right text: Text size | The size of this text, in interface units. |
| `player.textBarRight.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Right text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.textBarRight.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Right text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `player.textBarRight.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Right text: Custom text colour | The text colour when its colour mode is custom. |
| `player.textBarRight.textFormat` | text | `""` | text, up to 160 letters | Right text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `player.textBarRight.width` | slider | `100` | 20 to 100, step 5 | Right text: Text width | How much of the frame's width this text may use, in percent. |
| `player.textBarRight.x` | slider | `0` | -50 to 50, step 1 | Right text: Horizontal offset | Moves this text left or right. |
| `player.textBarRight.y` | slider | `0` | -50 to 50, step 1 | Right text: Vertical offset | Moves this text up or down. |
| `player.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `player.leader` | toggle | `true` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `player.role` | toggle | `true` | `true` or `false` | Role icon | Shows the unit's group role. |
| `player.pvp` | toggle | `true` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `player.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `player.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `player.combat` | toggle | `true` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `player.resting` | toggle | `true` | `true` or `false` | Resting | Shows Zz while you rest in an inn or a city. |
| `player.threat` | toggle | `true` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `player.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `player.targetBorder` | toggle | `false` | `true` or `false` | Target highlight | Outlines the frame in the accent colour while this unit is your target. |
| `player.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `player.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `player.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `player.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `player.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `player.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `player.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `player.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `player.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `player.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `player.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `player.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `player.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `player.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `player.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `player.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `player.pvpTimer` | toggle | `false` | `true` or `false` | PvP flag timer | Shows the time left before your PvP flag drops, after the status icons. |
| `player.pvpTimerSize` | slider | `10` | 6 to 32, step 1 | Timer text size | The size of the PvP flag timer. |
| `player.pvpTimerPlace` | dropdown | `""` | `""` After the status icons, `"LEFT"` Left of the badge, `"RIGHT"` Right of the badge, `"TOP"` Above the badge, `"BOTTOM"` Below the badge | PvP flag timer: Place | Above and below keep clear of the frame's text, taking the other side if needed. |
| `player.pvpTimerX` | slider | `0` | -50 to 50, step 1 | PvP flag timer: Horizontal offset | Moves it left or right. |
| `player.pvpTimerY` | slider | `0` | -50 to 50, step 1 | PvP flag timer: Vertical offset | Moves it up or down. |
| `player.threatNonTank` | toggle | `false` | `true` or `false` | Threat glow only as a non-tank | Glows only in dungeons and raids, and only while your role is damage or healer. |
| `player.castbar` | toggle | `true` | `true` or `false` | Cast bar | Shows the unit's casts and channels. |
| `player.castbarInside` | toggle | `true` | `true` or `false` | Spell name inside the bar | Frames: the spell name and timer sit inside the cast bar. Off puts them on their own line. |
| `player.castbarIcon` | toggle | `true` | `true` or `false` | Spell icon | Shows the spell's icon beside the cast bar. |
| `player.castbarText` | toggle | `true` | `true` or `false` | Spell name | Shows the spell's name on the cast bar. |
| `player.castbarCaps` | toggle | `true` | `true` or `false` | Spell name in capitals | Capitals spaced wide, like the frame's name. Off, the name reads as the game writes it. |
| `player.castbarTimer` | toggle | `true` | `true` or `false` | Timer | Shows the seconds left on the cast bar. |
| `player.castbarTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `player.castbarColor` | dropdown | `"gold"` | `"class"` Class colour, `"gold"` Gilt, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `player.castbarCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `player.castbarOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the cast bar fills. A bar taller than it is wide stacks its icon on top. |
| `player.castbarIconRight` | toggle | `false` | `true` or `false` | Icon on the right | Put the spell icon at the right end of the cast bar. |
| `player.castbarIconSize` | slider | `0` | 0 to 64, step 1 | Spell icon size | The spell icon's size, up to what the bar fits. 0 is the bar's height, or the largest that fits. |
| `player.castbarIconX` | slider | `0` | -50 to 50, step 1 | Spell icon: Horizontal offset | Moves it left or right. |
| `player.castbarIconY` | slider | `0` | -50 to 50, step 1 | Spell icon: Vertical offset | Moves it up or down. |
| `player.castbarTextX` | slider | `0` | -50 to 50, step 1 | Spell name: Horizontal offset | Moves it left or right. |
| `player.castbarTextY` | slider | `0` | -50 to 50, step 1 | Spell name: Vertical offset | Moves it up or down. |
| `player.castbarTimerX` | slider | `0` | -50 to 50, step 1 | Timer: Horizontal offset | Moves it left or right. |
| `player.castbarTimerY` | slider | `0` | -50 to 50, step 1 | Timer: Vertical offset | Moves it up or down. |
| `player.castbarTarget` | toggle | `false` | `true` or `false` | Spell target | Adds who the spell is cast on after its name, when the game shows it. |
| `player.castbarTargetPlace` | dropdown | `""` | `""` With the spell name, `"LEFT"` On its own, left, `"RIGHT"` On its own, right | Spell target place | After the spell name, or its own text on one half of the name's line. |
| `player.castbarTargetSize` | slider | `0` | 0 to 32, step 1; the default 0 means automatic, which the window shows as 12 | Spell target size | The spell target's text size. 0 matches the spell name. |
| `player.castbarTargetColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Spell target colour | The spell target's text colour. |
| `player.castbarTargetX` | slider | `0` | -50 to 50, step 1 | Spell target: Horizontal offset | Moves it left or right. |
| `player.castbarTargetY` | slider | `0` | -50 to 50, step 1 | Spell target: Vertical offset | Moves it up or down. |
| `player.castbarAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the cast fill is. Lower lets the track show through. |
| `player.castbarSpark` | toggle | `true` | `true` or `false` | Cast spark | Shows the current style's bright cast progress edge. |
| `player.castbarLockedColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Uninterruptible colour | The colour of casts nothing can interrupt. |
| `player.castbarHideIdle` | toggle | `true` | `true` or `false` | Hide when idle | Hides the cast bar between casts. Off keeps its empty track shown. |
| `player.castbarSmooth` | toggle | `false` | `true` or `false` | Smooth cast progress | Use the game's smoothing for cast and channel progress. |
| `player.castbarChannelOverride` | toggle | `false` | `true` or `false` | Separate channel colour | Use a separate fill colour while you channel a spell. |
| `player.castbarChannelColor` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Channel colour | The fill colour for channels. Uninterruptible colour still takes priority. |
| `player.castbarGcd` | toggle | `false` | `true` or `false` | Global cooldown | Between casts, the cast bar fills over the global cooldown after an instant spell. |
| `player.castbarRangeGrey` | toggle | `false` | `true` or `false` | Grey when out of range | Greys the fill while your target is out of range of the spell you are casting. |
| `player.castbarLatency` | toggle | `false` | `true` or `false` | Latency zone | Marks world latency at the end of your cast when cast times are readable. |
| `player.castbarTotal` | toggle | `false` | `true` or `false` | Show total duration | Show the time cast so far and the full cast time, such as 0.4 / 2.0. |
| `player.castbarFit` | toggle | `false` | `true` or `false` | Show full spell name | Shrinks long spell names to fit instead of cutting them off. |
| `player.castbarRank` | toggle | `false` | `true` or `false` | Show spell rank | Adds the spell's rank after its name, for spells that have one. |
| `player.castbarLagText` | toggle | `false` | `true` or `false` | Show latency | Adds your world latency to the timer, such as 1.8 (42ms). |
| `player.castbarCraft` | toggle | `false` | `true` or `false` | Whole craft batch | Crafting a batch, the timer counts down the whole batch and the name shows how many are left. |
| `player.castbarCraftBar` | toggle | `false` | `true` or `false` | Whole batch on the bar | Crafting a batch, the bar fills once across every craft, with the batch's timer and count. |
| `player.fonts.cast.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Cast bar text: Font | Uses the role font unless you choose a font for this text. |
| `player.fonts.cast.size` | slider | `12` | 6 to 32, step 1 | Cast bar text: Text size | The size of this text, in interface units. |
| `player.fonts.cast.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Cast bar text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `player.auras` | toggle | `false` | `true` or `false` | Auras | Shows the unit's buffs and debuffs beside the frame. |
| `player.auraFilter` | dropdown | `"mine"` | `"mine"` Your debuffs, `"debuffs"` All debuffs, `"buffs"` Buffs, `"both"` Debuffs and buffs | Which auras | Your debuffs, all debuffs, buffs, or debuffs and buffs. |
| `player.medallionsAuras` | toggle | `false` | `true` or `false` | Auras | Shows the unit's buffs and debuffs beside the frame. |
| `player.medallionsAuraFilter` | dropdown | `"buffs"` | `"mine"` Your debuffs, `"debuffs"` All debuffs, `"buffs"` Buffs, `"both"` Debuffs and buffs | Which auras | Your debuffs, all debuffs, buffs, or debuffs and buffs. |
| `player.auraFilters.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `player.auraFilters.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `player.auraFilters.sort` | dropdown | `""` | `""` Current style, `"time"` Time left, `"name"` Name, `"applied"` Order applied | Sort by | The order the icons are shown in. |
| `player.auraCopy` | dropdown | `""` | `""` Own settings, `"target"` Target, `"focus"` Focus, `"pet"` Pet, `"boss"` Boss | Copy auras from | Use another frame's aura size, spacing, rows, growth, timers and zoom. |
| `player.auraLists` | dropdown | `""` | `""` Own settings, `"target"` Target, `"focus"` Focus, `"pet"` Pet, `"boss"` Boss | Spell ID lists from | Use another frame's hidden and tracked spell IDs, and its Only tracked buffs switch. |
| `player.buffStealable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Stealable buffs | Buffs a spell steal or purge can take: show only these, or hide them. |
| `player.buffDefensive` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Big defensives | Major defensive cooldowns: show only these, or hide them. |
| `player.buffDispellable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Dispellable buffs | Buffs with a dispel type: show only these, or hide them. |
| `player.auraTimed` | toggle | `false` | `true` or `false` | Only auras with a duration | Hides auras that never run out. |
| `player.auraHideLockout` | toggle | `false` | `true` or `false` | Hide Bloodlust lockouts | Hides Sated, Exhaustion and the other Bloodlust lockout debuffs on friendly units. |
| `player.auraHidden` | text | `""` | text, up to 240 letters | Hidden spell IDs | Hides these spell IDs, separated by commas or spaces, on buffs of friends and debuffs of enemies. |
| `player.auraTracked` | text | `""` | text, up to 240 letters | Tracked spell IDs | Spell IDs, separated by commas or spaces, that Only tracked buffs and debuffs keep. |
| `player.auraTrackedOnly` | toggle | `false` | `true` or `false` | Only tracked buffs | On friendly units, shows only the buffs in Tracked spell IDs. Enemy buffs show as usual. |
| `player.auraRowGap` | slider | `0` | 0 to 12, step 1 | Extra row spacing | Adds this many units between aura rows, on top of Aura spacing. |
| `player.auraPrecise` | slider | `0` | 0 to 90, step 1 | Precise timers below (minutes) | Timers under this many minutes show minutes and seconds, such as 4m 32s. 0 keeps the short form. |
| `player.auraExpiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `player.auraPosition` | dropdown | `"BELOW"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `player.rowsAuraPosition` | dropdown | `"ABOVE"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `player.auraX` | slider | `0` | -50 to 50, step 1 | Auras: Horizontal offset | Moves it left or right. |
| `player.auraY` | slider | `0` | -50 to 50, step 1 | Auras: Vertical offset | Moves it up or down. |
| `player.auraBuffPlace` | dropdown | `""` | `""` With the debuffs, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame | Buff position | With the debuffs, or in their own block on another side of the frame. |
| `player.auraBuffX` | slider | `0` | -50 to 50, step 1 | Buffs: Horizontal offset | Moves it left or right. |
| `player.auraBuffY` | slider | `0` | -50 to 50, step 1 | Buffs: Vertical offset | Moves it up or down. |
| `player.auraGrowth` | dropdown | `"RIGHT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `player.rowsAuraGrowth` | dropdown | `"RIGHT_UP"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `player.auraSize` | slider | `22` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `player.rowsAuraSize` | slider | `28` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `player.auraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `player.rowsAuraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `player.auraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `player.rowsAuraRows` | slider | `2` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `player.auraColumns` | slider | `8` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `player.rowsAuraColumns` | slider | `6` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `player.auraTimer` | toggle | `true` | `true` or `false` | Aura timers | Shows the time left on each aura. |
| `player.auraTimerX` | slider | `0` | -50 to 50, step 1 | Aura timers: Horizontal offset | Moves it left or right. |
| `player.auraTimerY` | slider | `0` | -50 to 50, step 1 | Aura timers: Vertical offset | Moves it up or down. |
| `player.auraCountSize` | slider | `0` | 6 to 32, step 1; the default 0 means automatic, which the window shows as 10 | Stack text size | The size of aura stack counts. It matches the aura text size until you move it. |
| `player.auraCountPoint` | dropdown | `"TOPRIGHT"` | `"TOPRIGHT"` Top right, `"TOPLEFT"` Top left, `"CENTER"` Centre | Stack position | Which corner of each aura icon shows its stack count. |
| `player.auraCountX` | slider | `0` | -50 to 50, step 1 | Stack position: Horizontal offset | Moves it left or right. |
| `player.auraCountY` | slider | `0` | -50 to 50, step 1 | Stack position: Vertical offset | Moves it up or down. |
| `player.auraDispel` | toggle | `true` | `true` or `false` | Debuff dispel colours | Edges debuffs in their dispel type's colour. |
| `player.auraBuffDispel` | toggle | `false` | `true` or `false` | Buff dispel colours | Edges buffs that have a dispel type in its colour, such as magic buffs you can purge. |
| `player.auraStealable` | toggle | `false` | `true` or `false` | Only buffs you can steal | Edges only buffs a spell steal can take. |
| `player.auraZoom` | slider | `0.07` | 0 to 0.3, step 0.01 | Aura icon zoom | Crops into each aura icon. 0 shows the whole icon with its border. |
| `player.auraBuffZoom` | slider | `-1` | 0 to 0.3, step 0.01; the default -1 means automatic, which the window shows as 0.07 | Buff icon zoom | Crops buff icons on their own. Until set, buffs follow the aura icon zoom. |
| `player.auraTooltips` | toggle | `true` | `true` or `false` | Aura tooltips | Off never shows a tooltip when you hover this frame's auras. |
| `player.auraTooltipCombat` | toggle | `true` | `true` or `false` | Aura tooltips in combat | Off hides aura tooltips while you fight; they still show out of combat. |
| `player.fonts.aura.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Aura text: Font | Uses the role font unless you choose a font for this text. |
| `player.fonts.aura.size` | slider | `8` | 6 to 32, step 1 | Aura text: Text size | The size of this text, in interface units. |
| `player.fonts.aura.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Aura text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `resource.enabled` | toggle | `true` | `true` or `false` | Class resource | Shows combo points and the druid's mana under the player frame, and the crest's class crowns. |
| `resource.comboPoints` | toggle | `true` | `true` or `false` | Combo points | Shows rogue and cat form combo points as pips. |
| `resource.classPips` | toggle | `true` | `true` or `false` | Class-themed pips | Animated class marks, from a rogue's daggers to a hunter's arrows. Off: plain combo pips only. |
| `resource.comboColor` | dropdown | `"class"` | `"class"` Class colour, `"custom"` Custom colour | Combo point colour | The pips follow the class colour or a custom colour. |
| `resource.comboCustom` | color | `{ r = 0.9098, g = 0.7569, b = 0.3098 }` | a colour { r, g, b }, each 0 to 1 | Custom combo point colour | The pips' colour when it is custom. |
| `resource.spacing` | slider | `3` | 0 to 12, step 1 | Pip spacing | The gap between combo point pips in units. |
| `resource.druidMana` | toggle | `true` | `true` or `false` | Druid mana | Shows your mana in bear and cat form. |
| `resource.manaTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `resource.manaColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class colour, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `resource.manaCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `resource.manaOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the druid mana bar fills. |
| `resource.manaText` | dropdown | `"none"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Druid bar text | Writes the druid bar's value on it. |
| `resource.manaTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `target.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `target.style` | dropdown | `"column"` | `"column"` Standard, `"plate"` Plate | Style | Medallions: Standard, the slab. Frames: Column, Wide bar or Sigil. Plate: a panel. |
| `target.portrait` | toggle | `true` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `target.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon | Portrait style | A 2D character portrait or the unit's class icon. |
| `target.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `target.portraitSide` | dropdown | `"RIGHT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `target.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `target.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `target.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `target.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `target.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `target.level` | toggle | `true` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `target.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `target.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `target.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `target.healthColor` | dropdown | `"hud"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `target.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `target.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `target.healthText` | dropdown | `"both"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `target.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `target.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `target.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `target.transitions` | toggle | `true` | `true` or `false` | Gentle target changes | Medallions: a dead target greys over a moment before it leaves. Off changes it immediately. |
| `target.percentLead` | toggle | `true` | `true` or `false` | Lead with target percent | In Medallions, shows percent first and smaller current and maximum health at the far end. |
| `target.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `target.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `target.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `target.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `target.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `target.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `target.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `target.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `target.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `target.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `target.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `target.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `target.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `target.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `target.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `target.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `target.power` | toggle | `false` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `target.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `target.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `target.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `target.powerHeight` | slider | `7` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `target.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `target.powerText` | dropdown | `"none"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `target.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `target.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `target.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `target.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `target.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `target.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `target.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `target.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `target.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `target.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `target.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `target.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `target.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `target.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `target.fonts.name.size` | slider | `22` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `target.fonts.name.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `target.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `target.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `target.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `target.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `target.fonts.health.size` | slider | `15` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `target.fonts.health.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `target.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `target.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `target.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `target.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `target.fonts.power.size` | slider | `12` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `target.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `target.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `target.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `target.fonts.level.size` | slider | `14` | 6 to 32, step 0.5 | Level text: Text size | The size of this text, in interface units. |
| `target.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `target.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `target.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `target.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `target.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `target.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `target.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `target.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `target.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `target.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `target.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `target.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `target.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `target.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `target.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `target.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `target.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `target.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `target.textBar` | toggle | `false` | `true` or `false` | Text bar | A strip with left, centre and right text. It takes its room from the frame, so nothing moves. |
| `target.textBarPlace` | dropdown | `"BOTTOM"` | `"BOTTOM"` Bottom of the frame, `"TOP"` Top of the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Text bar place | The frame's bottom or top edge, or below or above it with a gap. |
| `target.textBarHeight` | slider | `16` | 8 to 40, step 1 | Text bar height | The strip's height in units. |
| `target.textBarWidth` | slider | `0` | 0 to 400, step 1 | Text bar width | The strip's width when it sits apart, centred on the frame. 0 matches the frame. |
| `target.textBarStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Text bar strata | Which layer the strip draws in. |
| `target.textBarIcon` | dropdown | `""` | `""` None, `"LEFT"` Left, `"RIGHT"` Right | Class icon | The unit's class icon at one end of the strip. |
| `target.textBarLeft.font` | font | `""` | one of choice list 3 (end of this file) | Left text: Font | Uses the role font unless you choose a font for this text. |
| `target.textBarLeft.size` | slider | `12` | 6 to 32, step 1 | Left text: Text size | The size of this text, in interface units. |
| `target.textBarLeft.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Left text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.textBarLeft.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Left text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.textBarLeft.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Left text: Custom text colour | The text colour when its colour mode is custom. |
| `target.textBarLeft.textFormat` | text | `""` | text, up to 160 letters | Left text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `target.textBarLeft.width` | slider | `100` | 20 to 100, step 5 | Left text: Text width | How much of the frame's width this text may use, in percent. |
| `target.textBarLeft.x` | slider | `0` | -50 to 50, step 1 | Left text: Horizontal offset | Moves this text left or right. |
| `target.textBarLeft.y` | slider | `0` | -50 to 50, step 1 | Left text: Vertical offset | Moves this text up or down. |
| `target.textBarCenter.font` | font | `""` | one of choice list 3 (end of this file) | Centre text: Font | Uses the role font unless you choose a font for this text. |
| `target.textBarCenter.size` | slider | `12` | 6 to 32, step 1 | Centre text: Text size | The size of this text, in interface units. |
| `target.textBarCenter.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Centre text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.textBarCenter.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Centre text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.textBarCenter.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Centre text: Custom text colour | The text colour when its colour mode is custom. |
| `target.textBarCenter.textFormat` | text | `""` | text, up to 160 letters | Centre text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `target.textBarCenter.width` | slider | `100` | 20 to 100, step 5 | Centre text: Text width | How much of the frame's width this text may use, in percent. |
| `target.textBarCenter.x` | slider | `0` | -50 to 50, step 1 | Centre text: Horizontal offset | Moves this text left or right. |
| `target.textBarCenter.y` | slider | `0` | -50 to 50, step 1 | Centre text: Vertical offset | Moves this text up or down. |
| `target.textBarRight.font` | font | `""` | one of choice list 3 (end of this file) | Right text: Font | Uses the role font unless you choose a font for this text. |
| `target.textBarRight.size` | slider | `12` | 6 to 32, step 1 | Right text: Text size | The size of this text, in interface units. |
| `target.textBarRight.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Right text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.textBarRight.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Right text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `target.textBarRight.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Right text: Custom text colour | The text colour when its colour mode is custom. |
| `target.textBarRight.textFormat` | text | `""` | text, up to 160 letters | Right text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `target.textBarRight.width` | slider | `100` | 20 to 100, step 5 | Right text: Text width | How much of the frame's width this text may use, in percent. |
| `target.textBarRight.x` | slider | `0` | -50 to 50, step 1 | Right text: Horizontal offset | Moves this text left or right. |
| `target.textBarRight.y` | slider | `0` | -50 to 50, step 1 | Right text: Vertical offset | Moves this text up or down. |
| `target.rangeFade` | toggle | `true` | `true` or `false` | Fade target out of range | Fades the target name and portrait to 55 percent out of range. Off keeps them fully visible. |
| `target.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `target.leader` | toggle | `true` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `target.role` | toggle | `true` | `true` or `false` | Role icon | Shows the unit's group role. |
| `target.pvp` | toggle | `true` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `target.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `target.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `target.elite` | toggle | `false` | `true` or `false` | Elite and rare icon | Marks elite, rare and boss units with the game's dragon badge. |
| `target.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `target.threat` | toggle | `true` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `target.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `target.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `target.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `target.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `target.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `target.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `target.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `target.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `target.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `target.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `target.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `target.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `target.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `target.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `target.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `target.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `target.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `target.eliteSize` | slider | `0` | 0 to 32, step 1 | Elite and rare icon: Size | 0 follows Icon size. |
| `target.eliteX` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Horizontal offset | Moves it left or right. |
| `target.eliteY` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Vertical offset | Moves it up or down. |
| `target.elitePlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Elite and rare icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `target.eliteInstances` | toggle | `true` | `true` or `false` | Elite icon in instances | Off hides the elite badge in dungeons and raids, where most enemies are elite. |
| `target.threatPercent` | toggle | `false` | `true` or `false` | Threat percent | Shows your threat on this unit as a percentage while the game shares it. |
| `target.threatPercentPosition` | dropdown | `"RIGHT"` | `"OUTLEFT"` Left of the bar, `"OUTRIGHT"` Right of the bar, `"LEFT"` Inside the left edge, `"RIGHT"` Inside the right edge, `"CENTER"` Centre | Threat percent place | Where the threat percentage sits on the health bar. |
| `target.slabThreatPercentPosition` | dropdown | `"OUTLEFT"` | `"OUTLEFT"` Left of the bar, `"OUTRIGHT"` Right of the bar, `"LEFT"` Inside the left edge, `"RIGHT"` Inside the right edge, `"CENTER"` Centre | Threat percent place | Where the threat percentage sits on the health bar. |
| `target.threatPercentColor` | toggle | `true` | `true` or `false` | Colour by threat | Colours the percentage by your threat. Off uses the frame's text colour. |
| `target.castbar` | toggle | `true` | `true` or `false` | Cast bar | Shows the unit's casts and channels. |
| `target.castbarInside` | toggle | `true` | `true` or `false` | Spell name inside the bar | Frames: the spell name and timer sit inside the cast bar. Off puts them on their own line. |
| `target.castbarIcon` | toggle | `false` | `true` or `false` | Spell icon | Shows the spell's icon beside the cast bar. |
| `target.castbarText` | toggle | `true` | `true` or `false` | Spell name | Shows the spell's name on the cast bar. |
| `target.castbarCaps` | toggle | `true` | `true` or `false` | Spell name in capitals | Capitals spaced wide, like the frame's name. Off, the name reads as the game writes it. |
| `target.castbarTimer` | toggle | `true` | `true` or `false` | Timer | Shows the seconds left on the cast bar. |
| `target.castbarTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `target.castbarColor` | dropdown | `"gold"` | `"class"` Class colour, `"gold"` Gilt, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `target.castbarCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `target.castbarOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the cast bar fills. A bar taller than it is wide stacks its icon on top. |
| `target.castbarIconRight` | toggle | `false` | `true` or `false` | Icon on the right | Put the spell icon at the right end of the cast bar. |
| `target.castbarIconSize` | slider | `0` | 0 to 64, step 1 | Spell icon size | The spell icon's size, up to what the bar fits. 0 is the bar's height, or the largest that fits. |
| `target.castbarIconX` | slider | `0` | -50 to 50, step 1 | Spell icon: Horizontal offset | Moves it left or right. |
| `target.castbarIconY` | slider | `0` | -50 to 50, step 1 | Spell icon: Vertical offset | Moves it up or down. |
| `target.castbarTextX` | slider | `0` | -50 to 50, step 1 | Spell name: Horizontal offset | Moves it left or right. |
| `target.castbarTextY` | slider | `0` | -50 to 50, step 1 | Spell name: Vertical offset | Moves it up or down. |
| `target.castbarTimerX` | slider | `0` | -50 to 50, step 1 | Timer: Horizontal offset | Moves it left or right. |
| `target.castbarTimerY` | slider | `0` | -50 to 50, step 1 | Timer: Vertical offset | Moves it up or down. |
| `target.castbarTarget` | toggle | `false` | `true` or `false` | Spell target | Adds who the spell is cast on after its name, when the game shows it. |
| `target.castbarTargetPlace` | dropdown | `""` | `""` With the spell name, `"LEFT"` On its own, left, `"RIGHT"` On its own, right | Spell target place | After the spell name, or its own text on one half of the name's line. |
| `target.castbarTargetSize` | slider | `0` | 0 to 32, step 1; the default 0 means automatic, which the window shows as 12 | Spell target size | The spell target's text size. 0 matches the spell name. |
| `target.castbarTargetColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Spell target colour | The spell target's text colour. |
| `target.castbarTargetX` | slider | `0` | -50 to 50, step 1 | Spell target: Horizontal offset | Moves it left or right. |
| `target.castbarTargetY` | slider | `0` | -50 to 50, step 1 | Spell target: Vertical offset | Moves it up or down. |
| `target.castbarImportant` | toggle | `false` | `true` or `false` | Important cast outline | Outlines the cast bar while the unit casts a spell the game marks as important. |
| `target.castbarImportantColor` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Outline colour | The colour of the important cast outline. |
| `target.castbarAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the cast fill is. Lower lets the track show through. |
| `target.castbarSpark` | toggle | `true` | `true` or `false` | Cast spark | Shows the current style's bright cast progress edge. |
| `target.castbarLockedColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Uninterruptible colour | The colour of casts nothing can interrupt. |
| `target.castbarHideIdle` | toggle | `true` | `true` or `false` | Hide when idle | Hides the cast bar between casts. Off keeps its empty track shown. |
| `target.castbarFit` | toggle | `false` | `true` or `false` | Show full spell name | Shrinks long spell names to fit instead of cutting them off. |
| `target.fonts.cast.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Cast bar text: Font | Uses the role font unless you choose a font for this text. |
| `target.fonts.cast.size` | slider | `12` | 6 to 32, step 1 | Cast bar text: Text size | The size of this text, in interface units. |
| `target.fonts.cast.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Cast bar text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `target.crestDebuffs` | toggle | `true` | `true` or `false` | Your target debuffs above the crest | Medallions: fans your debuffs above the crest, with the rest on the target frame. |
| `target.auras` | toggle | `true` | `true` or `false` | Auras | Shows the unit's buffs and debuffs beside the frame. |
| `target.auraFilter` | dropdown | `"mine"` | `"mine"` Your debuffs, `"debuffs"` All debuffs, `"buffs"` Buffs, `"both"` Debuffs and buffs | Which auras | Your debuffs, all debuffs, buffs, or debuffs and buffs. |
| `target.auraFilters.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `target.auraFilters.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `target.auraFilters.sort` | dropdown | `""` | `""` Current style, `"time"` Time left, `"name"` Name, `"applied"` Order applied | Sort by | The order the icons are shown in. |
| `target.auraCopy` | dropdown | `""` | `""` Own settings, `"player"` Player, `"focus"` Focus, `"pet"` Pet, `"boss"` Boss | Copy auras from | Use another frame's aura size, spacing, rows, growth, timers and zoom. |
| `target.auraLists` | dropdown | `""` | `""` Own settings, `"player"` Player, `"focus"` Focus, `"pet"` Pet, `"boss"` Boss | Spell ID lists from | Use another frame's hidden and tracked spell IDs, and its Only tracked buffs switch. |
| `target.buffStealable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Stealable buffs | Buffs a spell steal or purge can take: show only these, or hide them. |
| `target.buffDefensive` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Big defensives | Major defensive cooldowns: show only these, or hide them. |
| `target.buffDispellable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Dispellable buffs | Buffs with a dispel type: show only these, or hide them. |
| `target.auraTimed` | toggle | `false` | `true` or `false` | Only auras with a duration | Hides auras that never run out. |
| `target.auraHideLockout` | toggle | `false` | `true` or `false` | Hide Bloodlust lockouts | Hides Sated, Exhaustion and the other Bloodlust lockout debuffs on friendly units. |
| `target.auraHidden` | text | `""` | text, up to 240 letters | Hidden spell IDs | Hides these spell IDs, separated by commas or spaces, on buffs of friends and debuffs of enemies. |
| `target.auraTracked` | text | `""` | text, up to 240 letters | Tracked spell IDs | Spell IDs, separated by commas or spaces, that Only tracked buffs and debuffs keep. |
| `target.auraTrackedOnly` | toggle | `false` | `true` or `false` | Only tracked buffs | On friendly units, shows only the buffs in Tracked spell IDs. Enemy buffs show as usual. |
| `target.auraTrackedDebuffs` | toggle | `false` | `true` or `false` | Only tracked debuffs | On enemies, shows only the debuffs in Tracked spell IDs. Debuffs on friends show as usual. |
| `target.auraRowGap` | slider | `0` | 0 to 12, step 1 | Extra row spacing | Adds this many units between aura rows, on top of Aura spacing. |
| `target.auraPrecise` | slider | `0` | 0 to 90, step 1 | Precise timers below (minutes) | Timers under this many minutes show minutes and seconds, such as 4m 32s. 0 keeps the short form. |
| `target.auraExpiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `target.auraPosition` | dropdown | `"SIDE"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `target.rowsAuraPosition` | dropdown | `"ABOVE"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `target.lineAuraPosition` | dropdown | `"SIDE"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `target.auraX` | slider | `0` | -50 to 50, step 1 | Auras: Horizontal offset | Moves it left or right. |
| `target.auraY` | slider | `0` | -50 to 50, step 1 | Auras: Vertical offset | Moves it up or down. |
| `target.auraBuffPlace` | dropdown | `""` | `""` With the debuffs, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame | Buff position | With the debuffs, or in their own block on another side of the frame. |
| `target.auraBuffX` | slider | `0` | -50 to 50, step 1 | Buffs: Horizontal offset | Moves it left or right. |
| `target.auraBuffY` | slider | `0` | -50 to 50, step 1 | Buffs: Vertical offset | Moves it up or down. |
| `target.auraGrowth` | dropdown | `"RIGHT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `target.rowsAuraGrowth` | dropdown | `"LEFT_UP"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `target.slabAuraGrowth` | dropdown | `"LEFT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `target.lineAuraGrowth` | dropdown | `"RIGHT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `target.auraSize` | slider | `27.6` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `target.rowsAuraSize` | slider | `28` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `target.slabAuraSize` | slider | `22` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `target.lineAuraSize` | slider | `35` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `target.auraSpacing` | slider | `4` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `target.rowsAuraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `target.slabAuraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `target.lineAuraSpacing` | slider | `5` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `target.auraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `target.rowsAuraRows` | slider | `2` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `target.rowsBothAuraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `target.lineAuraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `target.auraColumns` | slider | `4` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `target.rowsAuraColumns` | slider | `6` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `target.slabAuraColumns` | slider | `6` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `target.lineAuraColumns` | slider | `5` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `target.auraTimer` | toggle | `true` | `true` or `false` | Aura timers | Shows the time left on each aura. |
| `target.auraTimerX` | slider | `0` | -50 to 50, step 1 | Aura timers: Horizontal offset | Moves it left or right. Not the Medallions crest. |
| `target.auraTimerY` | slider | `0` | -50 to 50, step 1 | Aura timers: Vertical offset | Moves it up or down. Not the Medallions crest. |
| `target.auraCountSize` | slider | `0` | 6 to 32, step 1; the default 0 means automatic, which the window shows as 10 | Stack text size | Stack count size; the aura text size until you move it. Not the Medallions crest. |
| `target.auraCountPoint` | dropdown | `"TOPRIGHT"` | `"TOPRIGHT"` Top right, `"TOPLEFT"` Top left, `"CENTER"` Centre | Stack position | Which corner of each aura icon shows its stack count. Not the Medallions crest. |
| `target.auraCountX` | slider | `0` | -50 to 50, step 1 | Stack position: Horizontal offset | Moves it left or right. Not the Medallions crest. |
| `target.auraCountY` | slider | `0` | -50 to 50, step 1 | Stack position: Vertical offset | Moves it up or down. Not the Medallions crest. |
| `target.auraDispel` | toggle | `true` | `true` or `false` | Debuff dispel colours | Edges debuffs in their dispel type's colour. |
| `target.auraBuffDispel` | toggle | `false` | `true` or `false` | Buff dispel colours | Edges buffs that have a dispel type in its colour, such as magic buffs you can purge. |
| `target.auraStealable` | toggle | `false` | `true` or `false` | Only buffs you can steal | Edges only buffs a spell steal can take. |
| `target.auraZoom` | slider | `0.07` | 0 to 0.3, step 0.01 | Aura icon zoom | Crops into each aura icon. 0 shows the whole icon with its border. |
| `target.auraBuffZoom` | slider | `-1` | 0 to 0.3, step 0.01; the default -1 means automatic, which the window shows as 0.07 | Buff icon zoom | Crops buff icons on their own. Until set, buffs follow the aura icon zoom. |
| `target.auraTooltips` | toggle | `true` | `true` or `false` | Aura tooltips | Off never shows a tooltip when you hover this frame's auras. |
| `target.auraTooltipCombat` | toggle | `true` | `true` or `false` | Aura tooltips in combat | Off hides aura tooltips while you fight; they still show out of combat. |
| `target.fonts.aura.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Aura text: Font | Uses the role font unless you choose a font for this text. |
| `target.fonts.aura.size` | slider | `12` | 6 to 32, step 1 | Aura text: Text size | The size of this text, in interface units. |
| `target.fonts.aura.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Aura text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `targettarget.style` | dropdown | `"lumen"` | `"lumen"` Standard, `"plate"` Plate | Style | Standard: the slab in Medallions, a name over a thin bar in Frames. Plate: a small tile. |
| `targettarget.portrait` | toggle | `false` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `targettarget.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon | Portrait style | A 2D character portrait or the unit's class icon. |
| `targettarget.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `targettarget.portraitSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `targettarget.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `targettarget.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `targettarget.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `targettarget.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `targettarget.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `targettarget.level` | toggle | `false` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `targettarget.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `targettarget.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `targettarget.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `targettarget.healthColor` | dropdown | `"class"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `targettarget.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `targettarget.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `targettarget.healthText` | dropdown | `"percent"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `targettarget.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `targettarget.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `targettarget.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `targettarget.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `targettarget.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `targettarget.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `targettarget.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `targettarget.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `targettarget.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `targettarget.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `targettarget.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `targettarget.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `targettarget.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `targettarget.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `targettarget.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `targettarget.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `targettarget.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `targettarget.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `targettarget.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `targettarget.power` | toggle | `false` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `targettarget.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `targettarget.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `targettarget.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `targettarget.powerHeight` | slider | `3` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `targettarget.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `targettarget.powerText` | dropdown | `"none"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `targettarget.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `targettarget.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `targettarget.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `targettarget.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `targettarget.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `targettarget.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `targettarget.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `targettarget.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `targettarget.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `targettarget.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `targettarget.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `targettarget.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `targettarget.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `targettarget.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `targettarget.fonts.name.size` | slider | `12` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `targettarget.fonts.name.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `targettarget.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `targettarget.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `targettarget.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `targettarget.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `targettarget.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `targettarget.fonts.health.size` | slider | `12` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `targettarget.fonts.health.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `targettarget.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `targettarget.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `targettarget.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `targettarget.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `targettarget.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `targettarget.fonts.power.size` | slider | `9` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `targettarget.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `targettarget.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `targettarget.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `targettarget.fonts.level.size` | slider | `10` | 6 to 32, step 1 | Level text: Text size | The size of this text, in interface units. |
| `targettarget.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `targettarget.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `targettarget.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `targettarget.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `targettarget.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `targettarget.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `targettarget.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `targettarget.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `targettarget.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `targettarget.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `targettarget.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `targettarget.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `targettarget.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `targettarget.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `targettarget.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `targettarget.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `targettarget.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `targettarget.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `targettarget.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `targettarget.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `targettarget.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `targettarget.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `targettarget.leader` | toggle | `false` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `targettarget.role` | toggle | `false` | `true` or `false` | Role icon | Shows the unit's group role. |
| `targettarget.pvp` | toggle | `false` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `targettarget.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `targettarget.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `targettarget.elite` | toggle | `false` | `true` or `false` | Elite and rare icon | Marks elite, rare and boss units with the game's dragon badge. |
| `targettarget.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `targettarget.threat` | toggle | `false` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `targettarget.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `targettarget.targetBorder` | toggle | `false` | `true` or `false` | Target highlight | Outlines the frame in the accent colour while this unit is your target. |
| `targettarget.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `targettarget.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `targettarget.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `targettarget.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `targettarget.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `targettarget.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `targettarget.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `targettarget.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `targettarget.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `targettarget.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `targettarget.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `targettarget.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `targettarget.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `targettarget.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `targettarget.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `targettarget.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `targettarget.eliteSize` | slider | `0` | 0 to 32, step 1 | Elite and rare icon: Size | 0 follows Icon size. |
| `targettarget.eliteX` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Horizontal offset | Moves it left or right. |
| `targettarget.eliteY` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Vertical offset | Moves it up or down. |
| `targettarget.elitePlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Elite and rare icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `targettarget.eliteInstances` | toggle | `true` | `true` or `false` | Elite icon in instances | Off hides the elite badge in dungeons and raids, where most enemies are elite. |
| `focus.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `focus.style` | dropdown | `"lumen"` | `"lumen"` Standard, `"plate"` Plate | Style | Standard: the slab in Medallions, bars under a cap in Frames. Plate: a panel. |
| `focus.portrait` | toggle | `true` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `focus.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon | Portrait style | A 2D character portrait or the unit's class icon. |
| `focus.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `focus.portraitSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `focus.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `focus.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `focus.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `focus.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `focus.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `focus.level` | toggle | `true` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `focus.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `focus.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `focus.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `focus.healthColor` | dropdown | `"class"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `focus.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `focus.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `focus.healthText` | dropdown | `"both"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `focus.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `focus.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `focus.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `focus.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `focus.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `focus.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `focus.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `focus.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `focus.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `focus.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `focus.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `focus.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `focus.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `focus.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `focus.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `focus.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `focus.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `focus.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `focus.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `focus.power` | toggle | `false` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `focus.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `focus.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `focus.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `focus.powerHeight` | slider | `7` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `focus.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `focus.powerText` | dropdown | `"auto"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `focus.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `focus.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `focus.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `focus.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `focus.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `focus.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `focus.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `focus.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `focus.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `focus.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `focus.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `focus.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `focus.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `focus.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `focus.fonts.name.size` | slider | `16` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `focus.fonts.name.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `focus.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `focus.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `focus.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `focus.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `focus.fonts.health.size` | slider | `14` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `focus.fonts.health.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `focus.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `focus.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `focus.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `focus.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `focus.fonts.power.size` | slider | `12` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `focus.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `focus.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `focus.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `focus.fonts.level.size` | slider | `12` | 6 to 32, step 1 | Level text: Text size | The size of this text, in interface units. |
| `focus.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `focus.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `focus.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `focus.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `focus.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `focus.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focus.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `focus.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `focus.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `focus.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `focus.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `focus.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `focus.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `focus.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focus.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `focus.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `focus.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `focus.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `focus.textBar` | toggle | `false` | `true` or `false` | Text bar | A strip with left, centre and right text. It takes its room from the frame, so nothing moves. |
| `focus.textBarPlace` | dropdown | `"BOTTOM"` | `"BOTTOM"` Bottom of the frame, `"TOP"` Top of the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Text bar place | The frame's bottom or top edge, or below or above it with a gap. |
| `focus.textBarHeight` | slider | `16` | 8 to 40, step 1 | Text bar height | The strip's height in units. |
| `focus.textBarWidth` | slider | `0` | 0 to 400, step 1 | Text bar width | The strip's width when it sits apart, centred on the frame. 0 matches the frame. |
| `focus.textBarStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Text bar strata | Which layer the strip draws in. |
| `focus.textBarIcon` | dropdown | `""` | `""` None, `"LEFT"` Left, `"RIGHT"` Right | Class icon | The unit's class icon at one end of the strip. |
| `focus.textBarLeft.font` | font | `""` | one of choice list 3 (end of this file) | Left text: Font | Uses the role font unless you choose a font for this text. |
| `focus.textBarLeft.size` | slider | `12` | 6 to 32, step 1 | Left text: Text size | The size of this text, in interface units. |
| `focus.textBarLeft.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Left text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.textBarLeft.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Left text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.textBarLeft.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Left text: Custom text colour | The text colour when its colour mode is custom. |
| `focus.textBarLeft.textFormat` | text | `""` | text, up to 160 letters | Left text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focus.textBarLeft.width` | slider | `100` | 20 to 100, step 5 | Left text: Text width | How much of the frame's width this text may use, in percent. |
| `focus.textBarLeft.x` | slider | `0` | -50 to 50, step 1 | Left text: Horizontal offset | Moves this text left or right. |
| `focus.textBarLeft.y` | slider | `0` | -50 to 50, step 1 | Left text: Vertical offset | Moves this text up or down. |
| `focus.textBarCenter.font` | font | `""` | one of choice list 3 (end of this file) | Centre text: Font | Uses the role font unless you choose a font for this text. |
| `focus.textBarCenter.size` | slider | `12` | 6 to 32, step 1 | Centre text: Text size | The size of this text, in interface units. |
| `focus.textBarCenter.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Centre text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.textBarCenter.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Centre text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.textBarCenter.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Centre text: Custom text colour | The text colour when its colour mode is custom. |
| `focus.textBarCenter.textFormat` | text | `""` | text, up to 160 letters | Centre text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focus.textBarCenter.width` | slider | `100` | 20 to 100, step 5 | Centre text: Text width | How much of the frame's width this text may use, in percent. |
| `focus.textBarCenter.x` | slider | `0` | -50 to 50, step 1 | Centre text: Horizontal offset | Moves this text left or right. |
| `focus.textBarCenter.y` | slider | `0` | -50 to 50, step 1 | Centre text: Vertical offset | Moves this text up or down. |
| `focus.textBarRight.font` | font | `""` | one of choice list 3 (end of this file) | Right text: Font | Uses the role font unless you choose a font for this text. |
| `focus.textBarRight.size` | slider | `12` | 6 to 32, step 1 | Right text: Text size | The size of this text, in interface units. |
| `focus.textBarRight.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Right text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.textBarRight.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Right text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focus.textBarRight.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Right text: Custom text colour | The text colour when its colour mode is custom. |
| `focus.textBarRight.textFormat` | text | `""` | text, up to 160 letters | Right text: Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focus.textBarRight.width` | slider | `100` | 20 to 100, step 5 | Right text: Text width | How much of the frame's width this text may use, in percent. |
| `focus.textBarRight.x` | slider | `0` | -50 to 50, step 1 | Right text: Horizontal offset | Moves this text left or right. |
| `focus.textBarRight.y` | slider | `0` | -50 to 50, step 1 | Right text: Vertical offset | Moves this text up or down. |
| `focus.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `focus.leader` | toggle | `true` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `focus.role` | toggle | `true` | `true` or `false` | Role icon | Shows the unit's group role. |
| `focus.pvp` | toggle | `true` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `focus.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `focus.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `focus.elite` | toggle | `false` | `true` or `false` | Elite and rare icon | Marks elite, rare and boss units with the game's dragon badge. |
| `focus.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `focus.threat` | toggle | `true` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `focus.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `focus.targetBorder` | toggle | `false` | `true` or `false` | Target highlight | Outlines the frame in the accent colour while this unit is your target. |
| `focus.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `focus.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `focus.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focus.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `focus.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `focus.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `focus.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focus.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `focus.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `focus.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `focus.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focus.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `focus.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `focus.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `focus.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focus.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `focus.eliteSize` | slider | `0` | 0 to 32, step 1 | Elite and rare icon: Size | 0 follows Icon size. |
| `focus.eliteX` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Horizontal offset | Moves it left or right. |
| `focus.eliteY` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Vertical offset | Moves it up or down. |
| `focus.elitePlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Elite and rare icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focus.eliteInstances` | toggle | `true` | `true` or `false` | Elite icon in instances | Off hides the elite badge in dungeons and raids, where most enemies are elite. |
| `focus.threatPercent` | toggle | `false` | `true` or `false` | Threat percent | Shows your threat on this unit as a percentage while the game shares it. |
| `focus.threatPercentPosition` | dropdown | `"OUTRIGHT"` | `"OUTLEFT"` Left of the bar, `"OUTRIGHT"` Right of the bar, `"LEFT"` Inside the left edge, `"RIGHT"` Inside the right edge, `"CENTER"` Centre | Threat percent place | Where the threat percentage sits on the health bar. |
| `focus.slabThreatPercentPosition` | dropdown | `"OUTLEFT"` | `"OUTLEFT"` Left of the bar, `"OUTRIGHT"` Right of the bar, `"LEFT"` Inside the left edge, `"RIGHT"` Inside the right edge, `"CENTER"` Centre | Threat percent place | Where the threat percentage sits on the health bar. |
| `focus.threatPercentColor` | toggle | `true` | `true` or `false` | Colour by threat | Colours the percentage by your threat. Off uses the frame's text colour. |
| `focus.castbar` | toggle | `true` | `true` or `false` | Cast bar | Shows the unit's casts and channels. |
| `focus.castbarIcon` | toggle | `true` | `true` or `false` | Spell icon | Shows the spell's icon beside the cast bar. |
| `focus.castbarText` | toggle | `true` | `true` or `false` | Spell name | Shows the spell's name on the cast bar. |
| `focus.castbarCaps` | toggle | `false` | `true` or `false` | Spell name in capitals | Capitals spaced wide, like the frame's name. Off, the name reads as the game writes it. |
| `focus.castbarTimer` | toggle | `true` | `true` or `false` | Timer | Shows the seconds left on the cast bar. |
| `focus.castbarTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `focus.castbarColor` | dropdown | `"gold"` | `"class"` Class colour, `"gold"` Gilt, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `focus.castbarCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `focus.castbarHeight` | slider | `16` | 6 to 40, step 1 | Bar height | The height of each bar, in interface units. |
| `focus.castbarOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the cast bar fills. A bar taller than it is wide stacks its icon on top. |
| `focus.castbarIconRight` | toggle | `false` | `true` or `false` | Icon on the right | Put the spell icon at the right end of the cast bar. |
| `focus.castbarIconSize` | slider | `0` | 0 to 64, step 1 | Spell icon size | The spell icon's size, up to what the bar fits. 0 is the bar's height, or the largest that fits. |
| `focus.castbarIconX` | slider | `0` | -50 to 50, step 1 | Spell icon: Horizontal offset | Moves it left or right. |
| `focus.castbarIconY` | slider | `0` | -50 to 50, step 1 | Spell icon: Vertical offset | Moves it up or down. |
| `focus.castbarTextX` | slider | `0` | -50 to 50, step 1 | Spell name: Horizontal offset | Moves it left or right. |
| `focus.castbarTextY` | slider | `0` | -50 to 50, step 1 | Spell name: Vertical offset | Moves it up or down. |
| `focus.castbarTimerX` | slider | `0` | -50 to 50, step 1 | Timer: Horizontal offset | Moves it left or right. |
| `focus.castbarTimerY` | slider | `0` | -50 to 50, step 1 | Timer: Vertical offset | Moves it up or down. |
| `focus.castbarTarget` | toggle | `false` | `true` or `false` | Spell target | Adds who the spell is cast on after its name, when the game shows it. |
| `focus.castbarTargetPlace` | dropdown | `""` | `""` With the spell name, `"LEFT"` On its own, left, `"RIGHT"` On its own, right | Spell target place | After the spell name, or its own text on one half of the name's line. |
| `focus.castbarTargetSize` | slider | `0` | 0 to 32, step 1; the default 0 means automatic, which the window shows as 12 | Spell target size | The spell target's text size. 0 matches the spell name. |
| `focus.castbarTargetColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Spell target colour | The spell target's text colour. |
| `focus.castbarTargetX` | slider | `0` | -50 to 50, step 1 | Spell target: Horizontal offset | Moves it left or right. |
| `focus.castbarTargetY` | slider | `0` | -50 to 50, step 1 | Spell target: Vertical offset | Moves it up or down. |
| `focus.castbarImportant` | toggle | `false` | `true` or `false` | Important cast outline | Outlines the cast bar while the unit casts a spell the game marks as important. |
| `focus.castbarImportantColor` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Outline colour | The colour of the important cast outline. |
| `focus.castbarAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the cast fill is. Lower lets the track show through. |
| `focus.castbarSpark` | toggle | `true` | `true` or `false` | Cast spark | Shows the current style's bright cast progress edge. |
| `focus.castbarLockedColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Uninterruptible colour | The colour of casts nothing can interrupt. |
| `focus.castbarHideIdle` | toggle | `true` | `true` or `false` | Hide when idle | Hides the cast bar between casts. Off keeps its empty track shown. |
| `focus.castbarFit` | toggle | `false` | `true` or `false` | Show full spell name | Shrinks long spell names to fit instead of cutting them off. |
| `focus.fonts.cast.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Cast bar text: Font | Uses the role font unless you choose a font for this text. |
| `focus.fonts.cast.size` | slider | `12` | 6 to 32, step 1 | Cast bar text: Text size | The size of this text, in interface units. |
| `focus.fonts.cast.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Cast bar text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focus.auras` | toggle | `true` | `true` or `false` | Auras | Shows the unit's buffs and debuffs beside the frame. |
| `focus.auraFilter` | dropdown | `"mine"` | `"mine"` Your debuffs, `"debuffs"` All debuffs, `"buffs"` Buffs, `"both"` Debuffs and buffs | Which auras | Your debuffs, all debuffs, buffs, or debuffs and buffs. |
| `focus.auraFilters.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `focus.auraFilters.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `focus.auraFilters.sort` | dropdown | `""` | `""` Current style, `"time"` Time left, `"name"` Name, `"applied"` Order applied | Sort by | The order the icons are shown in. |
| `focus.auraCopy` | dropdown | `""` | `""` Own settings, `"player"` Player, `"target"` Target, `"pet"` Pet, `"boss"` Boss | Copy auras from | Use another frame's aura size, spacing, rows, growth, timers and zoom. |
| `focus.auraLists` | dropdown | `""` | `""` Own settings, `"player"` Player, `"target"` Target, `"pet"` Pet, `"boss"` Boss | Spell ID lists from | Use another frame's hidden and tracked spell IDs, and its Only tracked buffs switch. |
| `focus.buffStealable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Stealable buffs | Buffs a spell steal or purge can take: show only these, or hide them. |
| `focus.buffDefensive` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Big defensives | Major defensive cooldowns: show only these, or hide them. |
| `focus.buffDispellable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Dispellable buffs | Buffs with a dispel type: show only these, or hide them. |
| `focus.auraTimed` | toggle | `false` | `true` or `false` | Only auras with a duration | Hides auras that never run out. |
| `focus.auraHideLockout` | toggle | `false` | `true` or `false` | Hide Bloodlust lockouts | Hides Sated, Exhaustion and the other Bloodlust lockout debuffs on friendly units. |
| `focus.auraHidden` | text | `""` | text, up to 240 letters | Hidden spell IDs | Hides these spell IDs, separated by commas or spaces, on buffs of friends and debuffs of enemies. |
| `focus.auraTracked` | text | `""` | text, up to 240 letters | Tracked spell IDs | Spell IDs, separated by commas or spaces, that Only tracked buffs and debuffs keep. |
| `focus.auraTrackedOnly` | toggle | `false` | `true` or `false` | Only tracked buffs | On friendly units, shows only the buffs in Tracked spell IDs. Enemy buffs show as usual. |
| `focus.auraTrackedDebuffs` | toggle | `false` | `true` or `false` | Only tracked debuffs | On enemies, shows only the debuffs in Tracked spell IDs. Debuffs on friends show as usual. |
| `focus.auraRowGap` | slider | `0` | 0 to 12, step 1 | Extra row spacing | Adds this many units between aura rows, on top of Aura spacing. |
| `focus.auraPrecise` | slider | `0` | 0 to 90, step 1 | Precise timers below (minutes) | Timers under this many minutes show minutes and seconds, such as 4m 32s. 0 keeps the short form. |
| `focus.auraExpiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `focus.auraPosition` | dropdown | `"ABOVE"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `focus.auraX` | slider | `0` | -50 to 50, step 1 | Auras: Horizontal offset | Moves it left or right. |
| `focus.auraY` | slider | `0` | -50 to 50, step 1 | Auras: Vertical offset | Moves it up or down. |
| `focus.auraBuffPlace` | dropdown | `""` | `""` With the debuffs, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame | Buff position | With the debuffs, or in their own block on another side of the frame. |
| `focus.auraBuffX` | slider | `0` | -50 to 50, step 1 | Buffs: Horizontal offset | Moves it left or right. |
| `focus.auraBuffY` | slider | `0` | -50 to 50, step 1 | Buffs: Vertical offset | Moves it up or down. |
| `focus.auraGrowth` | dropdown | `"RIGHT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `focus.auraSize` | slider | `20` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `focus.auraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `focus.auraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `focus.auraColumns` | slider | `8` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `focus.auraTimer` | toggle | `true` | `true` or `false` | Aura timers | Shows the time left on each aura. |
| `focus.auraTimerX` | slider | `0` | -50 to 50, step 1 | Aura timers: Horizontal offset | Moves it left or right. |
| `focus.auraTimerY` | slider | `0` | -50 to 50, step 1 | Aura timers: Vertical offset | Moves it up or down. |
| `focus.auraCountSize` | slider | `0` | 6 to 32, step 1; the default 0 means automatic, which the window shows as 10 | Stack text size | The size of aura stack counts. It matches the aura text size until you move it. |
| `focus.auraCountPoint` | dropdown | `"TOPRIGHT"` | `"TOPRIGHT"` Top right, `"TOPLEFT"` Top left, `"CENTER"` Centre | Stack position | Which corner of each aura icon shows its stack count. |
| `focus.auraCountX` | slider | `0` | -50 to 50, step 1 | Stack position: Horizontal offset | Moves it left or right. |
| `focus.auraCountY` | slider | `0` | -50 to 50, step 1 | Stack position: Vertical offset | Moves it up or down. |
| `focus.auraDispel` | toggle | `true` | `true` or `false` | Debuff dispel colours | Edges debuffs in their dispel type's colour. |
| `focus.auraBuffDispel` | toggle | `false` | `true` or `false` | Buff dispel colours | Edges buffs that have a dispel type in its colour, such as magic buffs you can purge. |
| `focus.auraStealable` | toggle | `false` | `true` or `false` | Only buffs you can steal | Edges only buffs a spell steal can take. |
| `focus.auraZoom` | slider | `0.07` | 0 to 0.3, step 0.01 | Aura icon zoom | Crops into each aura icon. 0 shows the whole icon with its border. |
| `focus.auraBuffZoom` | slider | `-1` | 0 to 0.3, step 0.01; the default -1 means automatic, which the window shows as 0.07 | Buff icon zoom | Crops buff icons on their own. Until set, buffs follow the aura icon zoom. |
| `focus.auraTooltips` | toggle | `true` | `true` or `false` | Aura tooltips | Off never shows a tooltip when you hover this frame's auras. |
| `focus.auraTooltipCombat` | toggle | `true` | `true` or `false` | Aura tooltips in combat | Off hides aura tooltips while you fight; they still show out of combat. |
| `focus.fonts.aura.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Aura text: Font | Uses the role font unless you choose a font for this text. |
| `focus.fonts.aura.size` | slider | `8` | 6 to 32, step 1 | Aura text: Text size | The size of this text, in interface units. |
| `focus.fonts.aura.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Aura text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `focustarget.style` | dropdown | `"lumen"` | `"lumen"` Standard, `"plate"` Plate | Style | Standard: the slab in Medallions, a name over a thin bar in Frames. Plate: a small tile. |
| `focustarget.portrait` | toggle | `false` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `focustarget.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon | Portrait style | A 2D character portrait or the unit's class icon. |
| `focustarget.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `focustarget.portraitSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `focustarget.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `focustarget.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `focustarget.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `focustarget.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `focustarget.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `focustarget.level` | toggle | `false` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `focustarget.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `focustarget.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `focustarget.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `focustarget.healthColor` | dropdown | `"class"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `focustarget.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `focustarget.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `focustarget.healthText` | dropdown | `"percent"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `focustarget.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `focustarget.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `focustarget.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `focustarget.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `focustarget.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `focustarget.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `focustarget.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `focustarget.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `focustarget.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `focustarget.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `focustarget.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `focustarget.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `focustarget.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `focustarget.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `focustarget.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `focustarget.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `focustarget.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `focustarget.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `focustarget.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `focustarget.power` | toggle | `false` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `focustarget.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `focustarget.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `focustarget.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `focustarget.powerHeight` | slider | `3` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `focustarget.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `focustarget.powerText` | dropdown | `"none"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `focustarget.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `focustarget.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `focustarget.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `focustarget.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `focustarget.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `focustarget.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `focustarget.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `focustarget.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `focustarget.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `focustarget.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `focustarget.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `focustarget.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `focustarget.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `focustarget.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `focustarget.fonts.name.size` | slider | `12` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `focustarget.fonts.name.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focustarget.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `focustarget.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `focustarget.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `focustarget.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `focustarget.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `focustarget.fonts.health.size` | slider | `12` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `focustarget.fonts.health.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focustarget.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `focustarget.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `focustarget.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `focustarget.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `focustarget.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `focustarget.fonts.power.size` | slider | `9` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `focustarget.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `focustarget.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `focustarget.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `focustarget.fonts.level.size` | slider | `10` | 6 to 32, step 1 | Level text: Text size | The size of this text, in interface units. |
| `focustarget.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `focustarget.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `focustarget.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `focustarget.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `focustarget.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focustarget.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `focustarget.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focustarget.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `focustarget.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `focustarget.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `focustarget.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `focustarget.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `focustarget.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `focustarget.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `focustarget.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `focustarget.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `focustarget.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `focustarget.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `focustarget.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `focustarget.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `focustarget.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `focustarget.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `focustarget.leader` | toggle | `false` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `focustarget.role` | toggle | `false` | `true` or `false` | Role icon | Shows the unit's group role. |
| `focustarget.pvp` | toggle | `false` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `focustarget.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `focustarget.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `focustarget.elite` | toggle | `false` | `true` or `false` | Elite and rare icon | Marks elite, rare and boss units with the game's dragon badge. |
| `focustarget.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `focustarget.threat` | toggle | `false` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `focustarget.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `focustarget.targetBorder` | toggle | `false` | `true` or `false` | Target highlight | Outlines the frame in the accent colour while this unit is your target. |
| `focustarget.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `focustarget.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `focustarget.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focustarget.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `focustarget.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `focustarget.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `focustarget.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focustarget.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `focustarget.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `focustarget.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `focustarget.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focustarget.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `focustarget.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `focustarget.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `focustarget.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focustarget.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `focustarget.eliteSize` | slider | `0` | 0 to 32, step 1 | Elite and rare icon: Size | 0 follows Icon size. |
| `focustarget.eliteX` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Horizontal offset | Moves it left or right. |
| `focustarget.eliteY` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Vertical offset | Moves it up or down. |
| `focustarget.elitePlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Elite and rare icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `focustarget.eliteInstances` | toggle | `true` | `true` or `false` | Elite icon in instances | Off hides the elite badge in dungeons and raids, where most enemies are elite. |
| `pet.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `pet.style` | dropdown | `"lumen"` | `"lumen"` Standard, `"plate"` Plate | Style | Standard: the slab in Medallions, a name over a thin bar in Frames. Plate: a small tile. |
| `pet.portrait` | toggle | `false` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `pet.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon | Portrait style | A 2D character portrait or the unit's class icon. |
| `pet.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `pet.portraitSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `pet.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `pet.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `pet.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `pet.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `pet.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `pet.level` | toggle | `false` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `pet.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `pet.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `pet.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `pet.healthColor` | dropdown | `"class"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `pet.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `pet.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `pet.healthText` | dropdown | `"percent"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `pet.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `pet.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `pet.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `pet.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `pet.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `pet.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `pet.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `pet.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `pet.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `pet.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `pet.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `pet.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `pet.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `pet.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `pet.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `pet.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `pet.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `pet.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `pet.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `pet.power` | toggle | `false` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `pet.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `pet.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `pet.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `pet.powerHeight` | slider | `3` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `pet.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `pet.powerText` | dropdown | `"none"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `pet.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `pet.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `pet.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `pet.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `pet.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `pet.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `pet.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `pet.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `pet.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `pet.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `pet.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `pet.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `pet.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `pet.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `pet.fonts.name.size` | slider | `12` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `pet.fonts.name.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `pet.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `pet.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `pet.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `pet.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `pet.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `pet.fonts.health.size` | slider | `12` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `pet.fonts.health.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `pet.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `pet.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `pet.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `pet.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `pet.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `pet.fonts.power.size` | slider | `9` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `pet.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `pet.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `pet.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `pet.fonts.level.size` | slider | `10` | 6 to 32, step 1 | Level text: Text size | The size of this text, in interface units. |
| `pet.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `pet.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `pet.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `pet.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `pet.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `pet.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `pet.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `pet.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `pet.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `pet.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `pet.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `pet.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `pet.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `pet.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `pet.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `pet.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `pet.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `pet.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `pet.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `pet.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `pet.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `pet.leader` | toggle | `false` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `pet.role` | toggle | `false` | `true` or `false` | Role icon | Shows the unit's group role. |
| `pet.pvp` | toggle | `false` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `pet.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `pet.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `pet.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `pet.threat` | toggle | `false` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `pet.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `pet.targetBorder` | toggle | `false` | `true` or `false` | Target highlight | Outlines the frame in the accent colour while this unit is your target. |
| `pet.happiness` | dropdown | `"unhappy"` | `"off"` Off, `"unhappy"` When not happy, `"always"` Always | Pet happiness | Shows your hunter pet's happiness: when it is not happy, always, or never. |
| `pet.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `pet.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `pet.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `pet.happinessPosition` | dropdown | `""` | `""` Standard, `"TOPLEFT"` Above the left end, `"TOPRIGHT"` Above the right end, `"LEFT"` Left of the frame, `"RIGHT"` Right of the frame | Happiness position | Where the pet happiness badge sits. |
| `pet.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `pet.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `pet.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `pet.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `pet.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `pet.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `pet.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `pet.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `pet.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `pet.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `pet.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `pet.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `pet.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `pet.castbar` | toggle | `false` | `true` or `false` | Cast bar | Shows the unit's casts and channels. |
| `pet.castbarIcon` | toggle | `true` | `true` or `false` | Spell icon | Shows the spell's icon beside the cast bar. |
| `pet.castbarText` | toggle | `true` | `true` or `false` | Spell name | Shows the spell's name on the cast bar. |
| `pet.castbarCaps` | toggle | `true` | `true` or `false` | Spell name in capitals | Capitals spaced wide, like the frame's name. Off, the name reads as the game writes it. |
| `pet.castbarTimer` | toggle | `true` | `true` or `false` | Timer | Shows the seconds left on the cast bar. |
| `pet.castbarTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `pet.castbarColor` | dropdown | `"class"` | `"class"` Class colour, `"gold"` Gilt, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `pet.castbarCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `pet.castbarHeight` | slider | `12` | 6 to 40, step 1 | Bar height | The height of each bar, in interface units. |
| `pet.castbarOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the cast bar fills. A bar taller than it is wide stacks its icon on top. |
| `pet.castbarIconRight` | toggle | `false` | `true` or `false` | Icon on the right | Put the spell icon at the right end of the cast bar. |
| `pet.castbarIconSize` | slider | `0` | 0 to 64, step 1 | Spell icon size | The spell icon's size, up to what the bar fits. 0 is the bar's height, or the largest that fits. |
| `pet.castbarIconX` | slider | `0` | -50 to 50, step 1 | Spell icon: Horizontal offset | Moves it left or right. |
| `pet.castbarIconY` | slider | `0` | -50 to 50, step 1 | Spell icon: Vertical offset | Moves it up or down. |
| `pet.castbarTextX` | slider | `0` | -50 to 50, step 1 | Spell name: Horizontal offset | Moves it left or right. |
| `pet.castbarTextY` | slider | `0` | -50 to 50, step 1 | Spell name: Vertical offset | Moves it up or down. |
| `pet.castbarTimerX` | slider | `0` | -50 to 50, step 1 | Timer: Horizontal offset | Moves it left or right. |
| `pet.castbarTimerY` | slider | `0` | -50 to 50, step 1 | Timer: Vertical offset | Moves it up or down. |
| `pet.castbarTarget` | toggle | `false` | `true` or `false` | Spell target | Adds who the spell is cast on after its name, when the game shows it. |
| `pet.castbarTargetPlace` | dropdown | `""` | `""` With the spell name, `"LEFT"` On its own, left, `"RIGHT"` On its own, right | Spell target place | After the spell name, or its own text on one half of the name's line. |
| `pet.castbarTargetSize` | slider | `0` | 0 to 32, step 1; the default 0 means automatic, which the window shows as 10 | Spell target size | The spell target's text size. 0 matches the spell name. |
| `pet.castbarTargetColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Spell target colour | The spell target's text colour. |
| `pet.castbarTargetX` | slider | `0` | -50 to 50, step 1 | Spell target: Horizontal offset | Moves it left or right. |
| `pet.castbarTargetY` | slider | `0` | -50 to 50, step 1 | Spell target: Vertical offset | Moves it up or down. |
| `pet.castbarImportant` | toggle | `false` | `true` or `false` | Important cast outline | Outlines the cast bar while the unit casts a spell the game marks as important. |
| `pet.castbarImportantColor` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Outline colour | The colour of the important cast outline. |
| `pet.castbarAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the cast fill is. Lower lets the track show through. |
| `pet.castbarSpark` | toggle | `true` | `true` or `false` | Cast spark | Shows the current style's bright cast progress edge. |
| `pet.castbarLockedColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Uninterruptible colour | The colour of casts nothing can interrupt. |
| `pet.castbarWidth` | slider | `0` | 0 to 400, step 1 | Cast bar width | The cast bar's width under the frame. 0 matches the frame. |
| `pet.castbarHideIdle` | toggle | `true` | `true` or `false` | Hide when idle | Hides the cast bar between casts. Off keeps its empty track shown. |
| `pet.castbarFit` | toggle | `false` | `true` or `false` | Show full spell name | Shrinks long spell names to fit instead of cutting them off. |
| `pet.fonts.cast.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Cast bar text: Font | Uses the role font unless you choose a font for this text. |
| `pet.fonts.cast.size` | slider | `10` | 6 to 32, step 1 | Cast bar text: Text size | The size of this text, in interface units. |
| `pet.fonts.cast.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Cast bar text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `pet.auras` | toggle | `false` | `true` or `false` | Auras | Shows the unit's buffs and debuffs beside the frame. |
| `pet.auraFilter` | dropdown | `"debuffs"` | `"mine"` Your debuffs, `"debuffs"` All debuffs, `"buffs"` Buffs, `"both"` Debuffs and buffs | Which auras | Your debuffs, all debuffs, buffs, or debuffs and buffs. |
| `pet.auraFilters.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `pet.auraFilters.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `pet.auraFilters.sort` | dropdown | `""` | `""` Current style, `"time"` Time left, `"name"` Name, `"applied"` Order applied | Sort by | The order the icons are shown in. |
| `pet.auraCopy` | dropdown | `""` | `""` Own settings, `"player"` Player, `"target"` Target, `"focus"` Focus, `"boss"` Boss | Copy auras from | Use another frame's aura size, spacing, rows, growth, timers and zoom. |
| `pet.auraLists` | dropdown | `""` | `""` Own settings, `"player"` Player, `"target"` Target, `"focus"` Focus, `"boss"` Boss | Spell ID lists from | Use another frame's hidden and tracked spell IDs, and its Only tracked buffs switch. |
| `pet.buffStealable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Stealable buffs | Buffs a spell steal or purge can take: show only these, or hide them. |
| `pet.buffDefensive` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Big defensives | Major defensive cooldowns: show only these, or hide them. |
| `pet.buffDispellable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Dispellable buffs | Buffs with a dispel type: show only these, or hide them. |
| `pet.auraTimed` | toggle | `false` | `true` or `false` | Only auras with a duration | Hides auras that never run out. |
| `pet.auraHideLockout` | toggle | `false` | `true` or `false` | Hide Bloodlust lockouts | Hides Sated, Exhaustion and the other Bloodlust lockout debuffs on friendly units. |
| `pet.auraHidden` | text | `""` | text, up to 240 letters | Hidden spell IDs | Hides these spell IDs, separated by commas or spaces, on buffs of friends and debuffs of enemies. |
| `pet.auraTracked` | text | `""` | text, up to 240 letters | Tracked spell IDs | Spell IDs, separated by commas or spaces, that Only tracked buffs and debuffs keep. |
| `pet.auraTrackedOnly` | toggle | `false` | `true` or `false` | Only tracked buffs | On friendly units, shows only the buffs in Tracked spell IDs. Enemy buffs show as usual. |
| `pet.auraRowGap` | slider | `0` | 0 to 12, step 1 | Extra row spacing | Adds this many units between aura rows, on top of Aura spacing. |
| `pet.auraPrecise` | slider | `0` | 0 to 90, step 1 | Precise timers below (minutes) | Timers under this many minutes show minutes and seconds, such as 4m 32s. 0 keeps the short form. |
| `pet.auraExpiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `pet.auraPosition` | dropdown | `"ABOVE"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `pet.auraX` | slider | `0` | -50 to 50, step 1 | Auras: Horizontal offset | Moves it left or right. |
| `pet.auraY` | slider | `0` | -50 to 50, step 1 | Auras: Vertical offset | Moves it up or down. |
| `pet.auraBuffPlace` | dropdown | `""` | `""` With the debuffs, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame | Buff position | With the debuffs, or in their own block on another side of the frame. |
| `pet.auraBuffX` | slider | `0` | -50 to 50, step 1 | Buffs: Horizontal offset | Moves it left or right. |
| `pet.auraBuffY` | slider | `0` | -50 to 50, step 1 | Buffs: Vertical offset | Moves it up or down. |
| `pet.auraGrowth` | dropdown | `"RIGHT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `pet.auraSize` | slider | `20` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `pet.auraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `pet.auraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `pet.auraColumns` | slider | `5` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `pet.auraTimer` | toggle | `true` | `true` or `false` | Aura timers | Shows the time left on each aura. |
| `pet.auraTimerX` | slider | `0` | -50 to 50, step 1 | Aura timers: Horizontal offset | Moves it left or right. |
| `pet.auraTimerY` | slider | `0` | -50 to 50, step 1 | Aura timers: Vertical offset | Moves it up or down. |
| `pet.auraCountSize` | slider | `0` | 6 to 32, step 1; the default 0 means automatic, which the window shows as 10 | Stack text size | The size of aura stack counts. It matches the aura text size until you move it. |
| `pet.auraCountPoint` | dropdown | `"TOPRIGHT"` | `"TOPRIGHT"` Top right, `"TOPLEFT"` Top left, `"CENTER"` Centre | Stack position | Which corner of each aura icon shows its stack count. |
| `pet.auraCountX` | slider | `0` | -50 to 50, step 1 | Stack position: Horizontal offset | Moves it left or right. |
| `pet.auraCountY` | slider | `0` | -50 to 50, step 1 | Stack position: Vertical offset | Moves it up or down. |
| `pet.auraDispel` | toggle | `true` | `true` or `false` | Debuff dispel colours | Edges debuffs in their dispel type's colour. |
| `pet.auraBuffDispel` | toggle | `false` | `true` or `false` | Buff dispel colours | Edges buffs that have a dispel type in its colour, such as magic buffs you can purge. |
| `pet.auraStealable` | toggle | `false` | `true` or `false` | Only buffs you can steal | Edges only buffs a spell steal can take. |
| `pet.auraZoom` | slider | `0.07` | 0 to 0.3, step 0.01 | Aura icon zoom | Crops into each aura icon. 0 shows the whole icon with its border. |
| `pet.auraBuffZoom` | slider | `-1` | 0 to 0.3, step 0.01; the default -1 means automatic, which the window shows as 0.07 | Buff icon zoom | Crops buff icons on their own. Until set, buffs follow the aura icon zoom. |
| `pet.auraTooltips` | toggle | `true` | `true` or `false` | Aura tooltips | Off never shows a tooltip when you hover this frame's auras. |
| `pet.auraTooltipCombat` | toggle | `true` | `true` or `false` | Aura tooltips in combat | Off hides aura tooltips while you fight; they still show out of combat. |
| `pet.fonts.aura.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Aura text: Font | Uses the role font unless you choose a font for this text. |
| `pet.fonts.aura.size` | slider | `8` | 6 to 32, step 1 | Aura text: Text size | The size of this text, in interface units. |
| `pet.fonts.aura.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Aura text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.enabled` | toggle | `true` | `true` or `false` | Show this frame | Turn this frame off to leave its unit without a KstyleUI frame. |
| `boss.style` | dropdown | `"lumen"` | `"lumen"` Standard, `"plate"` Plate | Style | Standard: the slab in Medallions, bars under a cap in Frames. Plate: a panel. |
| `boss.growth` | dropdown | `"DOWN"` | `"DOWN"` Downward, `"UP"` Upward | Growth | Down from the top, or up from the foot so a lone boss sits by your combat cluster. |
| `boss.gap` | slider | `6` | 0 to 20, step 1 | Spacing | The gap between boss frames in units. The frames share the element's height. |
| `boss.portrait` | toggle | `true` | `true` or `false` | Portrait | Shows a portrait beside the bars. |
| `boss.portraitStyle` | dropdown | `"portrait"` | `"portrait"` Character portrait, `"class"` Class icon | Portrait style | A 2D character portrait or the unit's class icon. |
| `boss.portraitShape` | dropdown | `"round"` | `"chamfered"` Chamfered, `"round"` Round | Portrait shape | A chamfered frame, as on the KstyleUI kit, or a round ring. The level badge follows it. |
| `boss.portraitSide` | dropdown | `"LEFT"` | `"LEFT"` Left, `"RIGHT"` Right | Portrait side | Which side of the bars the portrait sits on. |
| `boss.portraitMirror` | toggle | `false` | `true` or `false` | Mirror portrait | Flips the portrait or class icon to face the other way. |
| `boss.portraitZoom` | slider | `0` | 0 to 0.3, step 0.01 | Portrait zoom | Crops into the portrait. 0 shows all of it. |
| `boss.classZoom` | slider | `0` | 0 to 0.3, step 0.01 | Class icon zoom | Crops into the class icon. 0 shows all of it. |
| `boss.name` | toggle | `true` | `true` or `false` | Name | Shows the unit's name. |
| `boss.nameCaps` | toggle | `true` | `true` or `false` | Capital letters | Writes the name in capital letters, as the KstyleUI captions do. |
| `boss.level` | toggle | `true` | `true` or `false` | Level | Shows the unit's level in a badge on the portrait, or after the name. |
| `boss.levelDifficulty` | toggle | `false` | `true` or `false` | Level difficulty colour | Colours an enemy's level number by how hard it is for you. |
| `boss.levelFriendly` | toggle | `false` | `true` or `false` | Friendly level colour | Gives friendly units their level's difficulty colour too. |
| `boss.healthTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `boss.healthColor` | dropdown | `"class"` | `"hud"` KstyleUI colours, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"health"` By health left, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `boss.healthCustom` | color | `{ r = 0.3843, g = 0.8353, b = 0.5529 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `boss.healthOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `boss.healthText` | dropdown | `"both"` | `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the health text reads. |
| `boss.healthAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the health fill is. Lower lets the track show through. |
| `boss.healthGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the health fill from darker to its colour. |
| `boss.healthHeight` | slider | `0` | 0 to 40, step 1 | Health bar height | The health bar's height in units. 0 keeps the style's own. |
| `boss.healPrediction` | toggle | `true` | `true` or `false` | Incoming heals | Shows incoming heals and absorb shields on the health bar. |
| `boss.absorbs` | toggle | `true` | `true` or `false` | Absorbs | Shows absorb shields when incoming heals are enabled. |
| `boss.healAbsorbs` | toggle | `false` | `true` or `false` | Heal absorbs | Marks the health that heal-absorbing debuffs will eat, from the fill's end. |
| `boss.incomingAlpha` | slider | `0.45` | 0.1 to 1, step 0.05 | Incoming heal opacity | How solid incoming heals look on the health bar. |
| `boss.absorbAlpha` | slider | `0.35` | 0.1 to 1, step 0.05 | Absorb opacity | How solid absorb shields look on the health bar. |
| `boss.healAbsorbAlpha` | slider | `0.7` | 0.1 to 1, step 0.05 | Heal absorb opacity | How solid heal absorbs look on the health bar. |
| `boss.incomingTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Incoming heal texture | The texture this part is drawn with; Same as the health bar follows it. |
| `boss.absorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Absorb placement | After the health fill, or from the bar's end or start, so a shield on full health shows. |
| `boss.absorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `boss.absorbGlow` | toggle | `false` | `true` or `false` | Overshield glow | Lights the bar's end while shields are larger than the missing health. |
| `boss.absorbBar` | dropdown | `""` | `""` None, `"TOP"` Top, `"BOTTOM"` Bottom | Absorb bar | A thin bar along the health bar's top or bottom that fills with the unit's shields. |
| `boss.absorbBarHeight` | slider | `3` | 1 to 10, step 1 | Absorb bar height | The absorb bar's height in units. |
| `boss.healAbsorbPlacement` | dropdown | `""` | `""` Current style, `"END"` From the bar's end, `"START"` From the bar's start | Heal absorb placement | Back from the health fill's end, or from the bar's end or start. |
| `boss.healAbsorbTexture` | texture | `""` | `""` Same as the health bar, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` Flat, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarGlass.png"` Glass, `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarSoft.png"` Soft | Heal absorb texture | The texture this part is drawn with; Same as the health bar follows it. |
| `boss.maxHealthLoss` | toggle | `false` | `true` or `false` | Lost maximum health | Shortens the health fill by the maximum health lost to effects and marks the lost part. |
| `boss.maxHealthAlpha` | slider | `0.5` | 0.1 to 1, step 0.05 | Lost maximum health opacity | How solid the lost maximum health mark looks. |
| `boss.power` | toggle | `false` | `true` or `false` | Power bar | Shows the unit's mana, rage, energy or focus under its health. |
| `boss.powerTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `boss.powerColor` | dropdown | `"power"` | `"power"` Power type, `"class"` Class, or reaction for NPCs, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `boss.powerCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `boss.powerHeight` | slider | `7` | 2 to 24, step 1 | Bar height | The height of each bar, in interface units. |
| `boss.powerOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the bar fills. |
| `boss.powerText` | dropdown | `"none"` | `"auto"` Automatic: mana percent, other resources current, `"legacy"` Previous display, `"percent"` Percentage, `"current"` Current, `"currentMax"` Current and max, `"both"` Current, max and percentage, `"none"` None | Text | How the power text reads. |
| `boss.powerSeparate` | toggle | `true` | `true` or `false` | Separate similar health and power colours | When the colours are close, draws power in steel with a thin line of its original colour. |
| `boss.powerAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the power fill is. Lower lets the track show through. |
| `boss.powerGradient` | dropdown | `""` | `""` None, `"HORIZONTAL"` Left to right, `"VERTICAL"` Bottom to top | Fill gradient | Shades the power fill from darker to its colour. |
| `boss.powerAbove` | toggle | `false` | `true` or `false` | Above the health bar | Puts the power bar above the health bar, keeping the gap between them. |
| `boss.powerTextAlign` | dropdown | `""` | `""` Current style, `"LEFT"` Left, `"CENTER"` Centre, `"RIGHT"` Right | Text position | Where the text sits on the bar: left, centre or right. |
| `boss.powerTextColor` | dropdown | `""` | `""` Current style, `"power"` Power type, `"custom"` Custom colour | Text colour | Keep the current style, or colour the power text by its power type or a custom colour. |
| `boss.powerTextCustom` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `boss.powerDetach` | dropdown | `""` | `""` In the frame, `"BELOW"` Below the frame, apart, `"ABOVE"` Above the frame, apart | Power bar place | In the frame, or apart below or above its bars at its own width. The frame keeps its size. |
| `boss.powerDetachWidth` | slider | `0` | 0 to 600, step 1 | Power bar width | The detached power bar's width. 0 matches the frame. |
| `boss.powerDetachStrata` | dropdown | `""` | `""` Same as the frame, `"BACKGROUND"` Background, `"LOW"` Low, `"MEDIUM"` Medium, `"HIGH"` High | Power bar strata | Which layer the detached power bar draws in. |
| `boss.powerDetachX` | slider | `0` | -50 to 50, step 1 | Power bar: Horizontal offset | Moves it left or right. |
| `boss.powerDetachY` | slider | `0` | -50 to 50, step 1 | Power bar: Vertical offset | Moves it up or down. |
| `boss.powerPercentSign` | toggle | `true` | `true` or `false` | Percent sign | Writes % after the power percentage. Off shows the number alone. |
| `boss.fonts.name.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Name text: Font | Uses the role font unless you choose a font for this text. |
| `boss.fonts.name.size` | slider | `13` | 6 to 32, step 1 | Name text: Text size | The size of this text, in interface units. |
| `boss.fonts.name.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Name text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.fonts.name.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Name text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `boss.fonts.name.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Name text: Custom text colour | The text colour when its colour mode is custom. |
| `boss.fonts.name.textFormat` | text | `""` | text, up to 160 letters | Name text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `boss.fonts.name.x` | slider | `0` | -100 to 100, step 1 | Name text: Horizontal offset | Moves this text left or right. |
| `boss.fonts.name.y` | slider | `0` | -100 to 100, step 1 | Name text: Vertical offset | Moves this text up or down. |
| `boss.fonts.health.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Health text: Font | Uses the role font unless you choose a font for this text. |
| `boss.fonts.health.size` | slider | `13` | 6 to 32, step 1 | Health text: Text size | The size of this text, in interface units. |
| `boss.fonts.health.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Health text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.fonts.health.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Health text: Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `boss.fonts.health.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Health text: Custom text colour | The text colour when its colour mode is custom. |
| `boss.fonts.health.textFormat` | text | `""` | text, up to 160 letters | Health text: Text format | Blank uses the preset. Tags: [name] [hp] [hp:pct] [hp:abr] [pp] [level] [absorb] [c:ff8800]x[/c]. |
| `boss.fonts.health.x` | slider | `0` | -100 to 100, step 1 | Health text: Horizontal offset | Moves this text left or right. |
| `boss.fonts.health.y` | slider | `0` | -100 to 100, step 1 | Health text: Vertical offset | Moves this text up or down. |
| `boss.fonts.power.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Power text: Font | Uses the role font unless you choose a font for this text. |
| `boss.fonts.power.size` | slider | `12` | 6 to 32, step 1 | Power text: Text size | The size of this text, in interface units. |
| `boss.fonts.power.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Power text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.fonts.power.x` | slider | `0` | -100 to 100, step 1 | Power text: Horizontal offset | Moves this text left or right. |
| `boss.fonts.power.y` | slider | `0` | -100 to 100, step 1 | Power text: Vertical offset | Moves this text up or down. |
| `boss.fonts.level.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Level text: Font | Uses the role font unless you choose a font for this text. |
| `boss.fonts.level.size` | slider | `12` | 6 to 32, step 1 | Level text: Text size | The size of this text, in interface units. |
| `boss.fonts.level.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Level text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.fonts.level.x` | slider | `0` | -100 to 100, step 1 | Level text: Horizontal offset | Moves this text left or right. |
| `boss.fonts.level.y` | slider | `0` | -100 to 100, step 1 | Level text: Vertical offset | Moves this text up or down. |
| `boss.extra1.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `boss.extra1.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `boss.extra1.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.extra1.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `boss.extra1.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `boss.extra1.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `boss.extra1.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `boss.extra1.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `boss.extra1.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `boss.extra1.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `boss.extra2.font` | font | `""` | one of choice list 3 (end of this file) | Font | Uses the role font unless you choose a font for this text. |
| `boss.extra2.size` | slider | `12` | 6 to 32, step 1 | Text size | The size of this text, in interface units. |
| `boss.extra2.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.extra2.colorMode` | dropdown | `""` | `""` Current style, `"class"` Class colour, `"reaction"` Reaction colour, `"accent"` Accent, `"custom"` Custom colour | Text colour | Keep the current style, or choose class, reaction, accent or a custom colour. |
| `boss.extra2.color` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Custom text colour | The text colour when its colour mode is custom. |
| `boss.extra2.textFormat` | text | `""` | text, up to 160 letters | Text format | Blank hides it. Tags: [name] [hp:pct] [pp:abr] [level] [absorb] [target] [group] [c:ff8800]x[/c]. |
| `boss.extra2.position` | dropdown | `"CENTER"` | `"CENTER"` Centre, `"TOPLEFT"` Top left, `"TOP"` Top, `"TOPRIGHT"` Top right, `"LEFT"` Left, `"RIGHT"` Right, `"BOTTOMLEFT"` Bottom left, `"BOTTOM"` Bottom, `"BOTTOMRIGHT"` Bottom right | Place | Where this text sits on the frame. |
| `boss.extra2.x` | slider | `0` | -200 to 200, step 1 | Horizontal offset | Moves this text left or right. |
| `boss.extra2.y` | slider | `0` | -200 to 200, step 1 | Vertical offset | Moves this text up or down. |
| `boss.extra2.width` | slider | `100` | 20 to 100, step 5 | Text width | How much of the frame's width this text may use, in percent. |
| `boss.raidMarker` | toggle | `true` | `true` or `false` | Raid marker | Shows the raid marker set on the unit. |
| `boss.leader` | toggle | `true` | `true` or `false` | Leader icon | Shows a crown when the unit leads the group. |
| `boss.role` | toggle | `true` | `true` or `false` | Role icon | Shows the unit's group role. |
| `boss.pvp` | toggle | `true` | `true` or `false` | PvP icon | Shows the faction badge while the unit is flagged for PvP. |
| `boss.pvpEnemyOnly` | toggle | `false` | `true` or `false` | Other faction only | Shows the PvP badge only on units of the other faction. |
| `boss.pvpPlayersOnly` | toggle | `false` | `true` or `false` | Players only | Hides the PvP badge on NPCs such as guards. |
| `boss.elite` | toggle | `false` | `true` or `false` | Elite and rare icon | Marks elite, rare and boss units with the game's dragon badge. |
| `boss.combat` | toggle | `false` | `true` or `false` | Combat icon | Shows crossed swords while the unit is in combat. |
| `boss.threat` | toggle | `true` | `true` or `false` | Threat glow | Glows in the threat colour when the unit has or causes threat. |
| `boss.hoverBorder` | toggle | `false` | `true` or `false` | Hover highlight | Outlines the frame in the accent colour while the mouse is over it. |
| `boss.targetBorder` | toggle | `false` | `true` or `false` | Target highlight | Outlines the frame in the accent colour while this unit is your target. |
| `boss.iconSize` | slider | `12` | 8 to 32, step 1 | Icon size | The size of the status icons on the frame's top edge. |
| `boss.markerSize` | slider | `0` | 0 to 48, step 1 | Raid marker size | The raid marker's size in units. 0 follows the icon size. |
| `boss.markerPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Raid marker: Place | A corner moves it there, outside the frame where it would cross its text. |
| `boss.leaderSize` | slider | `0` | 0 to 32, step 1 | Leader icon: Size | 0 follows Icon size. |
| `boss.leaderX` | slider | `0` | -50 to 50, step 1 | Leader icon: Horizontal offset | Moves it left or right. |
| `boss.leaderY` | slider | `0` | -50 to 50, step 1 | Leader icon: Vertical offset | Moves it up or down. |
| `boss.leaderPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Leader icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `boss.pvpSize` | slider | `0` | 0 to 32, step 1 | PvP icon: Size | 0 follows Icon size. |
| `boss.pvpX` | slider | `0` | -50 to 50, step 1 | PvP icon: Horizontal offset | Moves it left or right. |
| `boss.pvpY` | slider | `0` | -50 to 50, step 1 | PvP icon: Vertical offset | Moves it up or down. |
| `boss.pvpPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | PvP icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `boss.combatSize` | slider | `0` | 0 to 32, step 1 | Combat icon: Size | 0 follows Icon size. |
| `boss.combatX` | slider | `0` | -50 to 50, step 1 | Combat icon: Horizontal offset | Moves it left or right. |
| `boss.combatY` | slider | `0` | -50 to 50, step 1 | Combat icon: Vertical offset | Moves it up or down. |
| `boss.combatPlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Combat icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `boss.combatClassColor` | toggle | `false` | `true` or `false` | Combat icon in class colour | Tints the crossed swords in the unit's class colour. |
| `boss.eliteSize` | slider | `0` | 0 to 32, step 1 | Elite and rare icon: Size | 0 follows Icon size. |
| `boss.eliteX` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Horizontal offset | Moves it left or right. |
| `boss.eliteY` | slider | `0` | -50 to 50, step 1 | Elite and rare icon: Vertical offset | Moves it up or down. |
| `boss.elitePlace` | dropdown | `""` | `""` In the status row, `"TOPLEFT"` Top left, `"TOPRIGHT"` Top right, `"BOTTOMLEFT"` Bottom left, `"BOTTOMRIGHT"` Bottom right | Elite and rare icon: Place | A corner moves it there, outside the frame where it would cross its text. |
| `boss.eliteInstances` | toggle | `true` | `true` or `false` | Elite icon in instances | Off hides the elite badge in dungeons and raids, where most enemies are elite. |
| `boss.castbar` | toggle | `true` | `true` or `false` | Cast bar | Shows the unit's casts and channels. |
| `boss.castbarIcon` | toggle | `true` | `true` or `false` | Spell icon | Shows the spell's icon beside the cast bar. |
| `boss.castbarText` | toggle | `true` | `true` or `false` | Spell name | Shows the spell's name on the cast bar. |
| `boss.castbarCaps` | toggle | `true` | `true` or `false` | Spell name in capitals | Capitals spaced wide, like the frame's name. Off, the name reads as the game writes it. |
| `boss.castbarTimer` | toggle | `true` | `true` or `false` | Timer | Shows the seconds left on the cast bar. |
| `boss.castbarTexture` | texture | `"Interface\\AddOns\\KstyleUI\\Media\\Textures\\BarFlat.png"` | a texture name | Bar texture | The texture the bar is filled with. |
| `boss.castbarColor` | dropdown | `"gold"` | `"class"` Class colour, `"gold"` Gilt, `"reaction"` Reaction, `"custom"` Custom colour | Bar colour | Where the bar's colour comes from. |
| `boss.castbarCustom` | color | `{ r = 0.3098, g = 0.7647, b = 1 }` | a colour { r, g, b }, each 0 to 1 | Custom bar colour | The bar's colour when its colour source is custom. |
| `boss.castbarHeight` | slider | `10` | 6 to 40, step 1 | Bar height | The height of each bar, in interface units. |
| `boss.castbarOrientation` | dropdown | `"RIGHT"` | `"RIGHT"` Left to right, `"LEFT"` Right to left, `"UP"` Bottom to top, `"DOWN"` Top to bottom | Fill direction | Which way the cast bar fills. A bar taller than it is wide stacks its icon on top. |
| `boss.castbarIconRight` | toggle | `false` | `true` or `false` | Icon on the right | Put the spell icon at the right end of the cast bar. |
| `boss.castbarIconSize` | slider | `0` | 0 to 64, step 1 | Spell icon size | The spell icon's size, up to what the bar fits. 0 is the bar's height, or the largest that fits. |
| `boss.castbarIconX` | slider | `0` | -50 to 50, step 1 | Spell icon: Horizontal offset | Moves it left or right. |
| `boss.castbarIconY` | slider | `0` | -50 to 50, step 1 | Spell icon: Vertical offset | Moves it up or down. |
| `boss.castbarTextX` | slider | `0` | -50 to 50, step 1 | Spell name: Horizontal offset | Moves it left or right. |
| `boss.castbarTextY` | slider | `0` | -50 to 50, step 1 | Spell name: Vertical offset | Moves it up or down. |
| `boss.castbarTimerX` | slider | `0` | -50 to 50, step 1 | Timer: Horizontal offset | Moves it left or right. |
| `boss.castbarTimerY` | slider | `0` | -50 to 50, step 1 | Timer: Vertical offset | Moves it up or down. |
| `boss.castbarTarget` | toggle | `false` | `true` or `false` | Spell target | Adds who the spell is cast on after its name, when the game shows it. |
| `boss.castbarTargetPlace` | dropdown | `""` | `""` With the spell name, `"LEFT"` On its own, left, `"RIGHT"` On its own, right | Spell target place | After the spell name, or its own text on one half of the name's line. |
| `boss.castbarTargetSize` | slider | `0` | 0 to 32, step 1; the default 0 means automatic, which the window shows as 12 | Spell target size | The spell target's text size. 0 matches the spell name. |
| `boss.castbarTargetColor` | color | `{ r = 0.949, g = 0.9608, b = 0.9725 }` | a colour { r, g, b }, each 0 to 1 | Spell target colour | The spell target's text colour. |
| `boss.castbarTargetX` | slider | `0` | -50 to 50, step 1 | Spell target: Horizontal offset | Moves it left or right. |
| `boss.castbarTargetY` | slider | `0` | -50 to 50, step 1 | Spell target: Vertical offset | Moves it up or down. |
| `boss.castbarImportant` | toggle | `false` | `true` or `false` | Important cast outline | Outlines the cast bar while the unit casts a spell the game marks as important. |
| `boss.castbarImportantColor` | color | `{ r = 1, g = 0.6157, b = 0.2392 }` | a colour { r, g, b }, each 0 to 1 | Outline colour | The colour of the important cast outline. |
| `boss.castbarAlpha` | slider | `1` | 0.1 to 1, step 0.05 | Fill opacity | How solid the cast fill is. Lower lets the track show through. |
| `boss.castbarSpark` | toggle | `true` | `true` or `false` | Cast spark | Shows the current style's bright cast progress edge. |
| `boss.castbarLockedColor` | color | `{ r = 0.4353, g = 0.4902, b = 0.5412 }` | a colour { r, g, b }, each 0 to 1 | Uninterruptible colour | The colour of casts nothing can interrupt. |
| `boss.castbarWidth` | slider | `0` | 0 to 400, step 1 | Cast bar width | The cast bar's width, from its left end. 0 matches the frame. |
| `boss.castbarHideIdle` | toggle | `true` | `true` or `false` | Hide when idle | Hides the cast bar between casts. Off keeps its empty track shown. |
| `boss.castbarFit` | toggle | `false` | `true` or `false` | Show full spell name | Shrinks long spell names to fit instead of cutting them off. |
| `boss.fonts.cast.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Cast bar text: Font | Uses the role font unless you choose a font for this text. |
| `boss.fonts.cast.size` | slider | `12` | 6 to 32, step 1 | Cast bar text: Text size | The size of this text, in interface units. |
| `boss.fonts.cast.outline` | dropdown | `"INHERIT"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Cast bar text: Outline | A soft shadow, or an outline for text over busy scenes. |
| `boss.auras` | toggle | `true` | `true` or `false` | Auras | Shows the unit's buffs and debuffs beside the frame. |
| `boss.auraFilter` | dropdown | `"mine"` | `"mine"` Your debuffs, `"debuffs"` All debuffs, `"buffs"` Buffs, `"both"` Debuffs and buffs | Which auras | Your debuffs, all debuffs, buffs, or debuffs and buffs. |
| `boss.auraFilters.onlyMine` | toggle | `false` | `true` or `false` | Only yours | Shows only auras you cast. |
| `boss.auraFilters.dispellable` | toggle | `false` | `true` or `false` | Dispellable by you | Shows only debuffs you can dispel; for buffs, only ones you can apply. |
| `boss.auraFilters.sort` | dropdown | `""` | `""` Current style, `"time"` Time left, `"name"` Name, `"applied"` Order applied | Sort by | The order the icons are shown in. |
| `boss.auraCopy` | dropdown | `""` | `""` Own settings, `"player"` Player, `"target"` Target, `"focus"` Focus, `"pet"` Pet | Copy auras from | Use another frame's aura size, spacing, rows, growth, timers and zoom. |
| `boss.auraLists` | dropdown | `""` | `""` Own settings, `"player"` Player, `"target"` Target, `"focus"` Focus, `"pet"` Pet | Spell ID lists from | Use another frame's hidden and tracked spell IDs, and its Only tracked buffs switch. |
| `boss.auraSimple` | dropdown | `""` | `""` Off, `"LEFT"` Left of the frame, `"RIGHT"` Right of the frame | Simple aura display | Large icons beside each boss frame, filling its height: one row, or one each for debuffs and buffs. |
| `boss.buffStealable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Stealable buffs | Buffs a spell steal or purge can take: show only these, or hide them. |
| `boss.buffDefensive` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Big defensives | Major defensive cooldowns: show only these, or hide them. |
| `boss.buffDispellable` | dropdown | `""` | `""` Show all, `"only"` Only these, `"hide"` Hide these | Dispellable buffs | Buffs with a dispel type: show only these, or hide them. |
| `boss.auraTimed` | toggle | `false` | `true` or `false` | Only auras with a duration | Hides auras that never run out. |
| `boss.auraHideLockout` | toggle | `false` | `true` or `false` | Hide Bloodlust lockouts | Hides Sated, Exhaustion and the other Bloodlust lockout debuffs on friendly units. |
| `boss.auraHidden` | text | `""` | text, up to 240 letters | Hidden spell IDs | Hides these spell IDs, separated by commas or spaces, on buffs of friends and debuffs of enemies. |
| `boss.auraTracked` | text | `""` | text, up to 240 letters | Tracked spell IDs | Spell IDs, separated by commas or spaces, that Only tracked buffs and debuffs keep. |
| `boss.auraTrackedOnly` | toggle | `false` | `true` or `false` | Only tracked buffs | On friendly units, shows only the buffs in Tracked spell IDs. Enemy buffs show as usual. |
| `boss.auraTrackedDebuffs` | toggle | `false` | `true` or `false` | Only tracked debuffs | On enemies, shows only the debuffs in Tracked spell IDs. Debuffs on friends show as usual. |
| `boss.auraRowGap` | slider | `0` | 0 to 12, step 1 | Extra row spacing | Adds this many units between aura rows, on top of Aura spacing. |
| `boss.auraPrecise` | slider | `0` | 0 to 90, step 1 | Precise timers below (minutes) | Timers under this many minutes show minutes and seconds, such as 4m 32s. 0 keeps the short form. |
| `boss.auraExpiring` | slider | `5` | 0 to 30, step 1 | Warn under | Seconds left when a timer turns red. 0 turns the warning off. |
| `boss.auraPosition` | dropdown | `"LEFT"` | `"CENTER"` Centred below the frame, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame, `"SIDE"` Right of the portrait | Aura position | Which side of the frame the auras sit on. |
| `boss.auraX` | slider | `0` | -50 to 50, step 1 | Auras: Horizontal offset | Moves it left or right. |
| `boss.auraY` | slider | `0` | -50 to 50, step 1 | Auras: Vertical offset | Moves it up or down. |
| `boss.auraBuffPlace` | dropdown | `""` | `""` With the debuffs, `"BELOW"` Below the frame, `"ABOVE"` Above the frame, `"RIGHT"` Right of the frame, `"LEFT"` Left of the frame | Buff position | With the debuffs, or in their own block on another side of the frame. |
| `boss.auraBuffX` | slider | `0` | -50 to 50, step 1 | Buffs: Horizontal offset | Moves it left or right. |
| `boss.auraBuffY` | slider | `0` | -50 to 50, step 1 | Buffs: Vertical offset | Moves it up or down. |
| `boss.auraGrowth` | dropdown | `"LEFT_DOWN"` | `"RIGHT_DOWN"` Right, then down, `"RIGHT_UP"` Right, then up, `"LEFT_DOWN"` Left, then down, `"LEFT_UP"` Left, then up | Aura growth | Which way new aura icons are added. |
| `boss.auraSize` | slider | `22` | 12 to 48, step 1 | Aura icon size | The size of each aura icon in units. |
| `boss.auraSpacing` | slider | `2` | 0 to 12, step 1 | Aura spacing | The gap between aura icons in units. |
| `boss.auraRows` | slider | `1` | 1 to 6, step 1 | Aura rows | How many rows of each kind of aura show. |
| `boss.auraColumns` | slider | `4` | 1 to 16, step 1 | Aura columns | How many aura icons fit in a row. |
| `boss.auraTimer` | toggle | `true` | `true` or `false` | Aura timers | Shows the time left on each aura. |
| `boss.auraTimerX` | slider | `0` | -50 to 50, step 1 | Aura timers: Horizontal offset | Moves it left or right. |
| `boss.auraTimerY` | slider | `0` | -50 to 50, step 1 | Aura timers: Vertical offset | Moves it up or down. |
| `boss.auraCountSize` | slider | `0` | 6 to 32, step 1; the default 0 means automatic, which the window shows as 10 | Stack text size | The size of aura stack counts. It matches the aura text size until you move it. |
| `boss.auraCountPoint` | dropdown | `"TOPRIGHT"` | `"TOPRIGHT"` Top right, `"TOPLEFT"` Top left, `"CENTER"` Centre | Stack position | Which corner of each aura icon shows its stack count. |
| `boss.auraCountX` | slider | `0` | -50 to 50, step 1 | Stack position: Horizontal offset | Moves it left or right. |
| `boss.auraCountY` | slider | `0` | -50 to 50, step 1 | Stack position: Vertical offset | Moves it up or down. |
| `boss.auraDispel` | toggle | `true` | `true` or `false` | Debuff dispel colours | Edges debuffs in their dispel type's colour. |
| `boss.auraBuffDispel` | toggle | `false` | `true` or `false` | Buff dispel colours | Edges buffs that have a dispel type in its colour, such as magic buffs you can purge. |
| `boss.auraStealable` | toggle | `false` | `true` or `false` | Only buffs you can steal | Edges only buffs a spell steal can take. |
| `boss.auraZoom` | slider | `0.07` | 0 to 0.3, step 0.01 | Aura icon zoom | Crops into each aura icon. 0 shows the whole icon with its border. |
| `boss.auraBuffZoom` | slider | `-1` | 0 to 0.3, step 0.01; the default -1 means automatic, which the window shows as 0.07 | Buff icon zoom | Crops buff icons on their own. Until set, buffs follow the aura icon zoom. |
| `boss.auraTooltips` | toggle | `true` | `true` or `false` | Aura tooltips | Off never shows a tooltip when you hover this frame's auras. |
| `boss.auraTooltipCombat` | toggle | `true` | `true` or `false` | Aura tooltips in combat | Off hides aura tooltips while you fight; they still show out of combat. |
| `boss.fonts.aura.font` | dropdown | `"theme"` | one of `"theme"` KstyleUI font, then choice list 2 (end of this file) | Aura text: Font | Uses the role font unless you choose a font for this text. |
| `boss.fonts.aura.size` | slider | `8` | 6 to 32, step 1 | Aura text: Text size | The size of this text, in interface units. |
| `boss.fonts.aura.outline` | dropdown | `"OUTLINE"` | `"INHERIT"` Use readability setting, `"NONE"` None (soft shadow), `"OUTLINE"` Thin outline, `"THICKOUTLINE"` Thick outline | Aura text: Outline | A soft shadow, or an outline for text over busy scenes. |

## Choice lists

1. `"CinzelSemiBold"` Cinzel SemiBold, `"AlegreyaSansRegular"` Alegreya Sans, `"AlegreyaSansMedium"` Alegreya Sans Medium, `"AlegreyaSansBold"` Alegreya Sans Bold, `"SourceSans3Semibold"` Source Sans 3 Semibold, `"SourceSans3Regular"` Source Sans 3, `"InterSemiBold"` Inter SemiBold, `"FolioDisplay"` IM Fell Double Pica SC, `"FolioCaps"` Folio Caps, `"FolioNames"` Cinzel Names SemiBold, `"FolioUnit"` Cinzel Unit SemiBold, `"PTSerifRegular"` PT Serif, `"PTSerifBold"` PT Serif Bold, `"BarlowSemiBold"` Barlow Semi Condensed SemiBold, `"BarlowBold"` Barlow Semi Condensed Bold, `"CinzelCaps"` Cinzel Caps Medium, `"CinzelNames"` Cinzel Names Medium, `"CinzelUnit"` Cinzel Unit Medium, `"AlegreyaSansProse"` Alegreya Sans Proportional, `"AlegreyaSansExtraBold"` Alegreya Sans ExtraBold
2. `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Cinzel-SemiBold.ttf"` Cinzel SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-Regular.ttf"` Alegreya Sans, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-Medium.ttf"` Alegreya Sans Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-Bold.ttf"` Alegreya Sans Bold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\SourceSans3-Semibold.ttf"` Source Sans 3 Semibold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\SourceSans3-Regular.ttf"` Source Sans 3, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Inter-SemiBold.ttf"` Inter SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\FolioDisplay-Regular.ttf"` IM Fell Double Pica SC, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\FolioCaps-SemiBold.ttf"` Folio Caps, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelNames-SemiBold.ttf"` Cinzel Names SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelUnit-SemiBold.ttf"` Cinzel Unit SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\PTSerif-Regular.ttf"` PT Serif, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\PTSerif-Bold.ttf"` PT Serif Bold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\BarlowSemiCondensedTabular-SemiBold.ttf"` Barlow Semi Condensed SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\BarlowSemiCondensedTabular-Bold.ttf"` Barlow Semi Condensed Bold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelCaps-Medium.ttf"` Cinzel Caps Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelNames-Medium.ttf"` Cinzel Names Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelUnit-Medium.ttf"` Cinzel Unit Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSans-Regular.ttf"` Alegreya Sans Proportional, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-ExtraBold.ttf"` Alegreya Sans ExtraBold
3. `""` Interface font, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Cinzel-SemiBold.ttf"` Cinzel SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-Regular.ttf"` Alegreya Sans, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-Medium.ttf"` Alegreya Sans Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-Bold.ttf"` Alegreya Sans Bold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\SourceSans3-Semibold.ttf"` Source Sans 3 Semibold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\SourceSans3-Regular.ttf"` Source Sans 3, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\Inter-SemiBold.ttf"` Inter SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\FolioDisplay-Regular.ttf"` IM Fell Double Pica SC, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\FolioCaps-SemiBold.ttf"` Folio Caps, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelNames-SemiBold.ttf"` Cinzel Names SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelUnit-SemiBold.ttf"` Cinzel Unit SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\PTSerif-Regular.ttf"` PT Serif, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\PTSerif-Bold.ttf"` PT Serif Bold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\BarlowSemiCondensedTabular-SemiBold.ttf"` Barlow Semi Condensed SemiBold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\BarlowSemiCondensedTabular-Bold.ttf"` Barlow Semi Condensed Bold, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelCaps-Medium.ttf"` Cinzel Caps Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelNames-Medium.ttf"` Cinzel Names Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\CinzelUnit-Medium.ttf"` Cinzel Unit Medium, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSans-Regular.ttf"` Alegreya Sans Proportional, `"Interface\\AddOns\\KstyleUI\\Media\\Fonts\\AlegreyaSansTabular-ExtraBold.ttf"` Alegreya Sans ExtraBold
4. `"micro"` Micro menu, `"spec"` Specialization, `"hearth"` Hearthstone, `"time"` Clock, `"guild"` Guild, `"friends"` Friends, `"durability"` Durability, `"bags"` Bag space, `"fps"` Frame rate, `"latency"` Latency, `"gold"` Gold, `"currencies"` Currencies, `"xp"` Experience and reputation, `"location"` Location, `"itemLevel"` Item level, `"coords"` Coordinates, `"combat"` Combat, `"played"` Time played, `"audio"` Audio, `"prof1"` Profession 1, `"prof2"` Profession 2, `"broker"` DataBroker, `"spacer"` Spacer, `"reagents"` Class resources
