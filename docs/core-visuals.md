# Core visuals reference

The core's visual service files carry one comment each, their first line, so their contracts live here, as [`core-services.md`](core-services.md) does for the other services. The roadmap's [Core public API](superpowers/plans/2026-11-07-kstyleui-roadmap.md#core-public-api) names stay binding. This page adds the details and the extra functions. Tests: `Tools/regression/test-tokens.lua`, `test-theme.lua`, `test-pixels.lua`, `test-motion.lua` and `test-appearance.lua`.

## Tokens

`Core/Tokens.lua` is the only addon file where a colour literal may appear. `test-tokens.lua` runs `Tools/regression/color_lint.lua` over every TOC-loaded Lua and XML file and fails on a hex string, a `|cAARRGGBB` escape, a six or eight-digit `0x` number, a `*Color(` or `*Colour(` call whose first three arguments are numbers, a `{ r = , g = , b = }` table of numbers, or an XML `<...Color r= g= b=>`. Every accessor raises an error for an unknown name, so a typo fails its module's test.

### Colours

`Color(name) -> r, g, b, a`, each from 0 to 1. The Lumen palette comes from the mockup's `:root` (`~/.local/share/kstyleui-handoff/arena2/parent/index.html`); the older names map onto it, so modules that ask for them draw Lumen.

| Name | Value | Use |
| --- | --- | --- |
| `deep`, `surface` | `#0e1217` at 75% | The card fill of the owner's picture of 2026-11-09; `surface` is the name every chrome fills with |
| `rim` | `#d6eeff` at 55% | The mockup's rim light, for callers that still draw one |
| `edgeInner` | `#869094` at 16% | A card's muted rim, one line inside its edge, as the picture draws it |
| `socketEdge` | `#000000` at 94% | The near-black edge line of tiles, sockets and buttons |
| `rimSoft` | `#d6eeff` at 18% | The rim-soft line on its own |
| `edgeFaint` | `#d6eeff` at 8% | Neutral dividers |
| `edgeBar` | `#d6eeff` at 14% | The bar grade's faint rim, the mockup's `.bar` inset line |
| `edgeOuter` | `#000000` at 55% | A card's dark edge line |
| `giltLit`, `gilt`, `giltDim` | `#f3dca4`, `#d3b574`, `#8a6c34` | Gold as punctuation: `gilt` is the picture's L-tick gold; gems, caption heads and the proc edge are `giltLit` |
| `buttonFill` | `#0e1217` at 50% | The socket body: icon buttons, tiles and the kit's controls |
| `raised` | `#1a2633` at 85% | The tone a pressed, cooling or unusable icon button lifts its body toward; no chrome fills with it (`test-grades.lua`) |
| `track` | `#05090e` at 70% | The empty part of bars and sliders, the mockup's `.bar` track |
| `text`, `muted` | `#a9b6c2` | Body text at rest; the mockup's muted tone |
| `textEmphasis` | `#f2f5f8` | Titles and values, the mockup's text colour |
| `textHover` | `#ffffff` | Text under the mouse |
| `timerText` | `#e3e7ec` | The aura timers under the buff and debuff icons, the picture's soft grey-white (measured: every stroke of its timers is this one colour) |
| `timerExpiring` | `#ff7060` | An aura timer under its warning time, where the timer has a warning (above 0 seconds): the buff bar and its preview, plate debuffs, unit frame rows, the crest fan and the unit frame preview, and party and raid frames and their preview, all through `Duration.ExpiringColor`; other timers keep `timerText` or their own colour. It is a light red at 7.7:1 against the black outline, so the outline keeps it readable over bright and dark scenery (`test-aura-endings.lua` holds it at 7:1 or more) |
| `textDisabled`, `dim` | `#6f7d8a` | Disabled and dim text |
| `rare`, `epic` | `#4fc3ff`, `#b67cff` | Item quality |
| `hostile`, `neutral`, `friendly` | `#e2524f`, `#e8c14f`, `#62d58d` | Reactions; `friend` is the same green |
| `magic`, `quest` | `#5aa9ff`, `#f6d27a` | The mockup's signal colours for magic and quests |
| `questGold` | `#f2cf55` | The quest titles on the story card, as the owner's picture of 2026-11-09 draws them (242, 207, 85); the quest card and the tracker skin read it through `Lumen.Color("questGold")` |
| `questDisc` | `#2f6ed6` | The story card's four numbered blue discs, measured across and down the fill in acceptance pass 2 (LEE-92); fixed picture blue rather than the class accent (LEE-20: the picture wins) |
| `healthHostile` | `#e03b3f` | A hostile unit frame's health fill |
| `accentDefault` | `#aad372` | The fallback and default custom accent; the class colour stays the accent |
| `shadow` | `#000000` at 45% | The card shadow's tint |
| `textShadow` | `#000000` at 85% | Text shadow |
| `white`, `black` | | Plain tints, such as resetting a vertex colour |
| `schoolPhysical`, `schoolHoly`, `schoolFire`, `schoolNature`, `schoolFrost`, `schoolShadow`, `schoolArcane` | `#d8c3a0`, `#ffe27a`, `#ff8a3d`, `#6fdc5a`, `#6fd6ff`, `#9d7bff`, `#e07bff` | Spell school colours; the combat text's school colour mode reads them |
| `accent` | live | `Theme.Accent()` at full alpha |

### Grades

Every chrome wears one of the kit's grades: the card (panel, card, window and rail), the socket (tile and socket) and the bar (a pill track, which no bar wears since KSTY-60 item 10: status bars use the square `Widgets.BarEdge`). Under Medallions, cards wear the Medallions steel (`Widgets.SteelMaterial()`). Under Frames they default to `ForgedBrackets`, the owner's choice on 2026-11-10 (LEE-106): opaque charcoal, a forged frame and four corner brackets. `Glass` retains the picture's original surface tokens and gilt L-ticks; `Flat`, `Slate` and `ForgedTicks` are also selectable. [Card materials](card-materials.md) describes profile inheritance and relative opacity. The socket and bar grades are unchanged. [Chrome](../Core/Widgets/README.md#chrome) lists the layers; `test-lumen-material.lua` preserves the explicit Glass recipe, `test-card-material.lua` holds the steel, and the material tests cover the Frames default and switching. Rows in the options window have no chrome of their own: they sit on the selected window surface and light their text on hover.

### Sizes, durations and easings

`Size(name)` returns root units at the 1080 reference: the padding radii `radius` 14 (cards, panels, windows, rails) and `radiusTile` 8 (tiles and sockets), with the older names `chamferPanel` 14, `chamferWindow` 14 and `chamferTile` 8 reading the same values; the corners drawn are whole border lines, not these (see [Corner sizes](../Core/Widgets/README.md#corner-sizes)); `shadow` 14 (how far the card shadow reaches) and `shadowOffset` 3 (its drop, baked into `lumenShadow`); `tick` 15 (how far a gilt L-tick reaches from the card's edge) and `gem` 16 (the gem texture's square); Lumen's spacing scale `gapSmall` 4, `gapMedium` 8, `gapLarge` 12, `gapHuge` 16, `gapXLarge` 20 and `gapXXLarge` 28, with `gapTiny` 2; the rail column `railWidth` 318, `railPadding` 20, `sectionGap` 22, `rowGap` 12, `socketGap` 8 and `screenMargin` 17 (the owner's picture of 2026-11-09; it was 28); `actionButton` 34, `actionGap` 3, `cooldownEssential` 40, `cooldownUtility` 30, `unitFrameWidth` 220, `unitFrameHeight` 46, `portrait` 46, `buffBarWidth` 180, `buffBarHeight` 18; the type sizes `display` 22, `heading` 16, `body` 12, `caption` 9, `number` 12 and `world` 13; `textShadowOffset` 0.6, `pressOffset` 1, `panelRise` 6 (the design bible's card rise, KSTY-44 3.9), `panelOvershoot` 2 and `rowHeight` 24. Body, number and world sizes are one unit up from Source Sans's because Alegreya Sans's x-height is smaller (458 to 465 against 491 per 1000), so each role keeps its apparent size and the frames their footprints; the mockup's larger type scale (body 15) comes with the layout. A panel's content inset is not a token: `Widgets.Inset(frame, radius, gap)` derives it from the radius and the rim (see [Chrome](../Core/Widgets/README.md#chrome)).

`Share(name)` returns a plain fraction. No share is defined now: `radiusSocket` is retired, because a socket's corner is three border lines at every size.

`Duration(name)` returns seconds and `Easing(name)` the name of a `Motion.Ease` function:

| Name | Duration | Easing |
| --- | --- | --- |
| `hover` | 0.12 | `outQuad` |
| `combatIn` | 0.24 | `outCubic` |
| `combatOut` | 0.6, after `combatOutDelay` 3 | `inOutSine` |
| `panelOpen` | 0.25 | `outSine` |
| `panelRise` | 0.4 | `outBack` |
| `panelClose` | 0.15 | `outQuad` |
| `fade` | 0.2 | `outQuad` |
| `listStagger` | 0.05 | |
| `castSheen` | 0.6 | |
| `procPulse` | 0.7, Lumen's proc breathing (alpha only) | |

### Fonts

`Font(role) -> path, size, flags`.

**Role fonts (KSTY-22, PR 2).** Each of the thirteen roles may carry its own font in Appearance (`roleFontDisplay` ... `roleFontWorld`, default `""`, meaning inherit). The precedence for text a module draws is: an element's own font (a saved path in the module's settings) > the role's font > the whole-interface `Appearance.font` > the selected type set's face for the role. A role font is a key of `MediaList("font")` or a font path `Theme.IsFontPath` accepts; a type set key, an unknown name or a damaged saved value reads as inherit. Clearing a role stores nothing and follows the other levels afterwards; it never captures the file in use. A role font replaces the role's face only: size, flags, the `FontScale` multiplier and the 10-unit minimum are unchanged, and `number`, `time` and `timer` take an explicit role font instead of the Source Sans 3 Semibold they use under a whole-interface font. Without a choice every record and render equals the Folio and Lumen tables below.

`Tokens.FontRoles()` lists the roles; `Theme.RoleFont(role)` reads a choice; `Theme.SetRoleFonts(choices)` replaces all choices at once with one `ThemeChanged` (a missing role or `""` clears it; an unknown role or a face that is not accepted refuses the whole table and changes nothing). `Appearance` applies the thirteen settings through it on load, login, a setting change and a profile switch.

**Tracking rule (Captain, 2026-11-10): no synthetic tracking for a face the kit did not build.** `Locale.TrackMode` answers only for files in `Interface\AddOns\KstyleUI\Media\Fonts` (the folder compares without case or slash direction): `"face"` for the Cinzel and Folio caps files, `"space"` for the four Alegreya Sans Tabular files the kit rebuilt with tabular figures, `nil` for everything else, including the unmodified bundled Source Sans 3, Inter, PT Serif, Folio Display and Alegreya Sans Proportional. This removes the thin spaces that a whole-interface font of Source Sans 3 or Inter used to get on unit names (`Tracked`); Lumen's built Alegreya caption tracking is unchanged, and `test-role-fonts.lua` pins both. A font a player chooses may lack letters or equal-width figures, and keeps its natural spacing: `Locale.TrackMode`, `Tokens.FaceTracking` and `Tokens.FaceShadow` know only KstyleUI's bundled files, so a custom or shared-media path never gets thin spaces or baked-tracking compensation. Fallbacks that replace a font only when it fails to load are unchanged. Long-name fitting keeps a role font: GroupFrames treats an explicit `names` role like an explicit face (no compact Alegreya swap, distinct abbreviations in a lane that cannot hold the name, no floor reduced, no box moved), and UnitFrames drops a long name to the body size in the role's face, not the body face. Its compact default, the `theme` sentinel and the health default are unchanged.

The default is **Folio**, approved under LEE-113 on 2026-11-10: the owner asked for the closest openly licensed match to the new dark-fantasy direction and retired the old picture's type measurements, while keeping its geometry. `Appearance.typeSet` chooses Folio or the original Lumen set. An explicit `Appearance.font` retains the previous whole-interface override behavior; an empty value follows the set. Saved per-element choices still win. Migration 18 moves a saved `font = "Lumen"` into `typeSet = "Lumen"` without touching element paths; an absent saved choice receives Folio. It also preserves Chat's old implicit size (14) or spacing (4.5) when only the other value was customised, so the new default pair does not change that saved line pitch. Defaults equal to an old default were already stripped at logout, so no migration can recover that unrecorded intent.

| Role | Folio face | Root-unit size |
| --- | --- | ---: |
| `display`, `heading` | Unmodified IM Fell Double Pica SC | 22, 16 |
| `title`, `caps` | EB Garamond 600, uppercase-mapped, +0.045 em tracking and +0.08 em word-space addition | 12, 10 |
| `names` | Cinzel 600, uppercase-mapped, no tracking and +0.16 em word-space addition | 10 |
| `unit` | Cinzel 600, uppercase-mapped, -0.064 em tracking and +0.25 em word-space addition | 18 |
| `body`, `prose` | PT Serif Regular | 12 |
| `caption`, `timer` | PT Serif Regular | 11 |
| `number`, `time` | PT Serif Bold | 12 |
| `world` | PT Serif Regular, existing thin outline | 13 |

PT Serif's native lining figures are tabular, 533/1000 em in Regular and 565/1000 in Bold. No runtime OpenType switch is needed. IM Fell is reserved for the larger headings; the sturdier EB Garamond carries small titles. All added faces and their source pins/licences are recorded in `Media/PROVENANCE.md`. Chinese text still uses the client's `Fonts\ARKai_T.ttf` for both sets; no Chinese font is bundled and its repertoire belongs to the client.

`Locale.TrackMode(path)` only permits inserted thin spaces for known bundled faces with that glyph. Generated tracked faces return `"face"`; external faces, IM Fell and PT Serif receive no synthetic tracking. A foreign face retains its own figures and natural spacing, not the kit's baked figure/spacing guarantees. Group-frame health keeps Alegreya Sans ExtraBold; names follow the kit through the theme sentinel, with the explicit Alegreya Sans Regular fallback in compact lanes. Saved user paths remain authoritative.

The original set remains as follows:

| Role | Lumen face | Size | Flags | Tracking | Uppercase |
| --- | --- | --- | --- | --- | --- |
| `display` | Cinzel SemiBold | 22 | `""` | 0.6 | |
| `heading` | Cinzel SemiBold | 16 | `""` | 0.4 | |
| `body` | Alegreya Sans Tabular | 12 | `""` | 0 | |
| `prose` | Alegreya Sans (the unmodified file: proportional oldstyle figures) | 12 | `""` | 0 | |
| `caption` | Cinzel SemiBold | 9 | `""` | 1.4 | yes |
| `caps` | Cinzel Caps (Medium, spaced 0.065 em, word space +0.18 em) | 10 | `""` | 0 | yes |
| `names` | Cinzel Names (Medium, no letter spacing, word space +0.16 em) | 10 | `""` | 0 | yes |
| `unit` | Cinzel Unit (Medium, spaced -0.064 em, word space +0.25 em) | 18 | `""` | 0 | yes |
| `number` | Alegreya Sans Tabular Extra Bold | 12 | `""` | 0 | |
| `world` | Alegreya Sans Tabular Medium | 13 | `"OUTLINE"` | 0 | |

The effective face or set comes from `Theme.FontFace()`. Folio and Lumen resolve each role separately. A legacy whole-interface face choice (a media key or LibSharedMedia path) sets non-numeric roles to that face and keeps `number`, `time` and `timer` on Source Sans 3 Semibold, preserving its previous behavior. Lumen's Alegreya files retain their baked tabular oldstyle figures; `Tools/media/make_fonts.py --figures lining` can rebuild those with lining figures. Every role but `world` is multiplied by `Theme.FontScale()`, with the existing 10-unit minimum. Whatever the role or element size, the kit's font setter (`Widgets.ApplyFont`, `Widgets.FontSize`) never draws a text under `Scale.TextFloor()` physical pixels: 11 at 1080 lines, scaled with the screen's height, and no floor under 1080 lines. A text marked with `Widgets.Fitted(text)` is exempt, and a text inside a frame marked with `Widgets.MarkPreview(frame)` takes the floor times the frame's scale when that scale is under 1; `test-text-floor.lua` checks the HUD in both styles. Per-element sizes and outlines are independent of the set.

`TextStyle(role) -> tracking, uppercase` gives the kit's letter spacing in units. The game has no letter-spacing setter, so widgets treat it as a hint. The hint is the Lumen set's alone: Folio, any role font and any whole-interface font report `0`.

**Type-set values (KSTY-22, PR 2).** Numbers that belong to a type set live in its data, not in modules. `Tokens.TypeDefault(name)` reads one for the selected set (`Theme.TypeSet()`, which a whole-interface font does not change): `chatSize` 12 (Folio) or 14 (Lumen), `chatSpacing` 6.5 or 4.5, `noteSize` 10 or 12, `tooltipTitle` `body` or `heading` (the role of a tooltip's title) and `tooltipName` `names` or `heading` (the role of a unit, spell or aura name in that title). `Tokens.NoteFont() -> path, size, flags` is the small-note text of the setup window and the merchant skin: the body role's face (so a chosen body font applies) at `noteSize`, scaled by `Theme.FontScale()` and never below the text floor, the rule `Tokens.Font` applies. A module never reads `Theme.FontFace()` to choose a size.

A setting that follows the set stores a sentinel outside its range as its default, so `Store` strips only the never-chosen state and a chosen value that equals the current set's value stays chosen. Chat's `fontSize` and `lineSpacing` default to `-1`; `ns.TextSize(settings)` and `ns.LineSpacing(settings)` resolve them. A slider row declares `shown = function(stored) -> number` so the window paints the drawn value; `Options.Register` requires `shown` to be a function whose result for the default is a finite number inside `min` and `max`, and `Store.Import` accepts the exact default for such a row and still refuses every other out-of-range number. A tab-menu pick calls `FCF_SetChatWindowFontSize(nil, frame, height)` (Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua, the font-size radios), the same call shape as Blizzard's window copy (`FCF_CopyChatSettings`) and reset (`FCF_ResetChatWindow`, `FCF_ResetChatWindows`). Chat therefore decides one frame later: a pick is stored as a choice, including one equal to the size drawn now (so it stays after a type-set switch and a reload), unless a copy or reset ran in the same frame, which restyles without choosing. An existing saved number stays chosen; a size or spacing that an old profile stripped because it equalled a default cannot be told from never chosen and now follows the set, and no migration infers it.

**Following the kit.** `Theme.FollowsKit(value) -> boolean` is the one test every module uses on a saved font: true for `""`, `"theme"` (GroupFrames, UnitFrames), `"kit"` (Cooldowns), `"default"` (DataBars), a non-string and a secret value; false for any other string, so an explicit path never inherits. New settings default to `""` and offer `options = Widgets.InheritedFontOptions`; the older words stay readable.

Three roles carry the picture's letter-spaced Cinzel capitals, each from its own file whose advances hold the spacing, because the game has no letter-spacing call and Cinzel has no thin space. `caps` is the gold captions (SKYBORNE, QUESTS, DAMAGE), at 10 units (a 21-pixel face on the owner's screen): `Media/Fonts/CinzelCaps-Medium.ttf`, Cinzel Medium with every advance 0.065 em wider and the space 0.18 em wider again, drawn without a text shadow, in `capsGold` (#d3b574) for card captions. `names` is the white names at the same 10 units (the zone, spell, nameplate and chat tab names): `Media/Fonts/CinzelNames-Medium.ttf`, the same weight with Cinzel's own letter advances and the space 0.16 em wider, with a lighter shadow (one border down and right at half the kit's opacity, see below), in the text colour of the module that uses it (the picture's white headings fit almost no tracking once the word space is its own value). `unit` is the player and target names, which the picture sets at about 37 px (18 units) and draws tighter than Cinzel's own advances: `Media/Fonts/CinzelUnit-Medium.ttf`, the same weight with every advance 0.064 em narrower and the space 0.25 em wider, with the names' shadow; `UnitFrames` takes it for the name of a column frame (the player and the target), and the names role for the other forms. Each file also sets its own word space, an extra advance on the space glyph beside the tracking (`TRACKED` in `Tools/media/make_fonts.py`: +0.18 em, +0.16 em and +0.25 em), because the picture's browser sets a wider word space than Cinzel's 250 units and the tracking that fits the letters squeezes it; `Tools/tests/test_fonts.py` pins each face's tracking and space advance. `Media/PROVENANCE.md` has the proof from the Forever source and how each number was measured. Every one of the three draws each lowercase letter as its capital, so a name Lua cannot uppercase (a secret) still reads in capitals. `Tokens.FaceTracking(path) -> em` is the face's tracking (0.065, 0 and -0.064) and 0 for every other path, including the game's own font that stands in for them on `ruRU`, `zhCN`, `zhTW` and `koKR`. `Tokens.FaceShadow(path)` is false for the caps file, whose text `Widgets.ApplyFont` and `Widgets.TextShadow` leave without a shadow, `{ x, y, alpha }` (borders and opacity) for the names and unit files, and true, the kit's `textShadow`, for every other path. The picture's names carry a soft halo, about 4 pixels wide, darkening the ground by up to 0.4 to 0.5 (the 90th percentile of the ring around WINDFIELD ORCHARD, LIGHTNING BOLT, SHADOWGALE POACHER and POACHER LOOKOUT). The client cannot draw one: `SetShadowColor` takes a colour and an alpha, `SetShadowOffset` an offset, and the Forever documentation lists nothing else (`SimpleFontStringAPIDocumentation.lua` and `SimpleFontAPIDocumentation.lua`, `UI.xsd`'s `Shadow` has only `Color` and `Offset`), so the shadow is always a hard copy of the glyphs. The names shadow takes the nearest hard copy: one border down and right, as the kit's, at 50% opacity in place of 85%, so its edge darkens the ground about as much as the picture's halo does at its darkest instead of drawing a black outline. The files stay out of `MediaList("font")`, so no picker offers them; `Tokens.RoleFontPaths()` lists them for `Fonts` to request while the game loads. Text set in one of them leaves a tracking-wide gap after its last letter (a negative one for `unit`: its last letter's ink runs past the box), which `Widgets.ApplyFont` and `Widgets.SyncTracking` take back (`Widgets/README.md`).

Window and panel titles, the Options window's title and section headings, the setup cards' titles and the previews' sample titles wear `caps` in `capsGold` at the card caption size, 12 units (`Widgets.CAPS_SIZE`, `Widgets.CapsSize(text)`), the same treatment as the HUD's card captions (LEE-76; the owner's ruling of 2026-11-09, "let the picture win", extended from the picture to the windows it does not show). An Options section header is a `Widgets.SectionCap`, diamond and rule included; a long localized heading wraps within its row and hides the rule rather than clipping. The character window's title is the character's name and wears `names`, and the spellbook's spell names wear `names` at the heading size. Caption sizing survives restyles: the global caption size is clamped to its role minimum before applying the player's Skins text-size multiplier. Text on a Blizzard frame takes these faces through `Widgets.ApplyFont(text, path, size, flags, true)`, which skips the tracking hooks that would write methods onto the engine's font string; kit-owned captions retain their tracking compensation.

`FontPath(key)` returns a face's file, or `nil` for an unknown key. Set keys return their body face. `DEFAULT_FONT_FACE` is `"Folio"`; `IsFontSet(key)` recognizes `"Folio"` and `"Lumen"`.

### Media lists

`MediaList(kind) -> { { key, label, path }, ... }` returns a fresh copy: `"font"` lists all eighteen shipped files once each (the seven original faces, the six Folio faces and the five role-only faces Cinzel Caps, Names and Unit Medium, Alegreya Sans Proportional and Alegreya Sans ExtraBold), which LibSharedMedia also registers; a registration that returns `false` or errors is retried at each `PLAYER_ENTERING_WORLD` until the library accepts it; `"fontSet"` lists Folio and Lumen separately, never as actual shared-media fonts; `"statusbar"` lists Glass, Soft and Flat. Inheriting element rows opt in through `font.options = Widgets.InheritedFontOptions`, which prepends an empty “Interface font” choice without adding it to shared media. Ordinary font pickers keep their existing lists.

### Textures

`Texture(name) -> path, sliceTexels, sliceUnits`. `Media/PROVENANCE.md` describes each file and how it was drawn; `Tools/media/make_media.py` draws them all.

| Name | File | Slice margin | Use |
| --- | --- | --- | --- |
| `lumenShape` | `LumenShape.png`, 128x128 | 56 texels (14 units) | The rounded card: chrome fills, the dispel tint |
| `cardShape` | `CardShape.png`, 128x128 | 56 texels | The card fill: the same rounded shape, a file of its own so the render guard tells a card from a socket |
| `ringLine2` to `ringLine6`, `ringLine8`, `10`, `12`, `16`, `20`, `24`, `32` | `RingLineN.png`, 128x128 | 64 texels | A ring one line thick on a corner N lines round: a card's edge (6), its rim and tick arcs (5), a socket's edge (3) and rim (2); the larger counts serve pinned corners and discs |
| `lumenOutline` | `LumenOutline.png`, 128x128 | 32 texels | An even outline at the 8-unit radius: highlight rings, the proc rim |
| `lumenShadow` | `LumenShadow.png`, 128x128 | 56 texels at 2 per unit | The card shadow with its drop baked in and the card cut out |
| `chamferTile` | `LumenShape.png` | 56 texels | The older name, kept for modules that slice it |
| `diamond` | `Diamond.png`, 64x64 | | The picture's caption bullet: a flat square turned 45 degrees, its points on the middle of the edges, with no facets and no halo. The story card's captions draw it in gilt, 8 units from point to point |
| `pillCapLeft`, `pillCapRight`, `barSheen` | | | Unused since KSTY-60 item 10 (bars are square): the old bar fill's round-end masks and its top sheen |
| `lensMask` | `LensMask.png`, 512x512 | | A round mask, for round portraits and discs |
| `ruleFade` | `RuleFade.png`, 256x4 | | A rule that fades out to the right; the section cap's rule is now a flat colour, as the picture draws it, so no widget uses this one |
| `iconMask` | `SocketMask.png`, 128x128 | | Every square icon, rounded 3 units on 44 to meet the socket's inner corner |
| `portraitMask` | `PortraitMask.png`, 128x128 | | The square portrait, rounded 8 units on 44 inside its frame's rounder corner |
| `shadow` | `Shadow.png`, 128x128 | 24 texels | A square soft falloff for glows (unit frame glows, a bar's own-colour glow) |
| `ringBevel` | `RingBevel.png`, 128x128: a 5-texel line from radius 57 to 62 whose colour channels shade it dark outside, lit in the middle and three quarters inside | | tinted once (the accent lifted 30% toward white) it is the mockup's thin metal ring; a portrait inside starts `Widgets.RING_INSET` (8/128 of the size) in |
| `medMinimapMask` | `Medallions/MapMask.png`, 256x256 | | The Medallions minimap's round mask: a white disc touching the edges |
| `minimapMask` | `MinimapMask.png`, 64x64 | | The Frames minimap's plain square mask: opaque white to every edge. It replaced a chamfered square when the owner's picture (LEE-20) showed square corners |
| `glow`, `divider`, `noise`, `ring`, `barFlat`, `barSoft`, `barGlass`, `logo`, `logoLarge` | | | |
| `dot`, `pill` | `Dot.png` 64x64, `Pill.png` 64x32 | | |
| `glyphChevron`, `glyphClose` | `GlyphChevron.png`, `GlyphClose.png`, 32x32 | | |

`dot` and `pill` are the knobs and tracks of toggles and sliders. Each round cap of the pill is a quarter of its width, so a widget three-slices it at any length. `glyphChevron` and `glyphClose` are line glyphs for dropdowns, scroll steppers and close buttons; flip the chevron's texture coordinates to point it up.

Shapes are white with their coverage in alpha: tint them with `SetVertexColor`. Between its margins a sliced texture has the same column everywhere, and the same row everywhere, so it stretches cleanly as nine `SetTexCoord` pieces. Draw a corner piece at `Scale.Snap(radius)` so it covers whole pixels. A ring line has no centre: its corner pieces meet in the middle and the kit draws its straight runs as solid lines. The new textures need a full client restart the first time.

## Theme

`Core/Theme.lua` resolves the accent and gives colours for classes, items and reactions.

| Function | Behaviour |
| --- | --- |
| `Accent() -> r, g, b` | The player's class colour, or the custom colour. |
| `Class() -> classFile` | The player's class, such as `"MAGE"`, or `nil` while it is unknown. |
| `AccentSource()`, `SetAccentSource(source) -> ok` | `"class"` or `"custom"`. |
| `CustomAccent()`, `SetCustomAccent(r, g, b) -> ok` | Each channel a plain number from 0 to 1; a secret, NaN or a string is refused. |
| `FontFace()`, `SetFontFace(face) -> ok` | The effective set or legacy face override. The setter accepts bundled keys, validated font paths or `""` to follow the selected set. Existing direct set-key callers remain supported. |
| `RoleFont(role)`, `SetRoleFonts(choices) -> ok` | The explicit font of a role (`""` inherits) and the atomic setter; see Role fonts above. |
| `SetTypeSet(key) -> ok` | Selects Folio or Lumen and fires `ThemeChanged`; an explicit legacy face override remains authoritative. |
| `IsFontPath(path) -> boolean` | True for a string of up to 260 characters with a `\` or `/`, ending in `.ttf` or `.otf` in any case, with no control character and no `\|`. |
| `FontScale()`, `SetFontScale(scale) -> ok` | The text size, a plain number from `MIN_FONT_SCALE` 0.8 to `MAX_FONT_SCALE` 1.3, default 1. A secret, NaN or a value out of range is refused. A change fires `ThemeChanged`, which restyles every kit text. |
| `ClassColor(classFile) -> r, g, b` | Any unit's class colour as plain numbers, safe for arithmetic such as `Brighten`. An unknown or secret class gives the `text` colour: the colour the game returns for a secret class has secret channels, so it is never used here. |
| `ClassTextColorForWidget(classFile, least) -> r, g, b` | For a class-coloured name: `ClassColorForWidget`, lifted towards white until its luminance (0.2126 r + 0.7152 g + 0.0722 b) reaches `least` (0.5 when omitted; group frames pass 0.62), so shaman blue and death knight red read on the dark cards and the world (KSTY-60 item 11). Secret channels are passed on whole, unlifted. |
| `ClassColorForWidget(classFile) -> r, g, b` | For widget setters only (`SetStatusBarColor`, `SetTextColor`, `SetVertexColor` and the kit's `SetBarColor`). A secret class name goes to `C_ClassColor.GetClassColor(file):GetRGB()` inside `pcall`, and the secret channels are passed on whole. Never compare them or do arithmetic on them. A plain class gives `ClassColor`. |
| `ThreatColor(status) -> r, g, b` | A threat status from `UnitThreatSituation`: 1 `neutral`, 2 halfway from `neutral` to `hostile`, 3 `hostile`. Any other status, a secret or `nil` gives `nil`. Unit frames, group frames and nameplates use it, so one threat state has one colour across the HUD. |
| `QualityColor(quality) -> r, g, b` | Rare and epic from the tokens. Other qualities from `C_Item.GetItemQualityColor`, else `ITEM_QUALITY_COLORS`, lifted by `Brighten`. |
| `ReactionColor(reaction) -> r, g, b` | 1 to 3 `hostile`, 4 `neutral`, 5 to 8 `friendly`. A secret or missing reaction gives `neutral`. |
| `Brighten(r, g, b) -> r, g, b` | Mixes toward white until the relative luminance reaches `MIN_LUMINANCE` (0.3), so the hue stays. |

The class colour comes from `C_ClassColor.GetClassColor`, then `RAID_CLASS_COLORS`, then `accentDefault`. A secret or missing class gives `accentDefault` and a devlog line. Colour values that are not plain numbers are never used.

The accent resolves on first use without firing anything, and again at `PLAYER_LOGIN`. A login on a class other than the last one announced fires `ClassChanged(newClass, oldClass)` and then, when the accent changed, `ThemeChanged`. The new accent is in place before either fires, so every open window restyles from its `ThemeChanged` handler (Review Focus item 1). A login on the same class fires nothing. Each setter fires `ThemeChanged` only when the result changes.

## Scale

`Core/Scale.lua` owns `KstyleUI_Root`, the automatic pixel-perfect size and the whole-pixel maths.

| Function | Behaviour |
| --- | --- |
| `Root() -> Frame` | `KstyleUI_Root`, created at load on `UIParent` with `SetAllPoints(UIParent)`. |
| `Origin() -> units` | The root's left edge in `UIParent` units: 0 unless the HUD width narrows it to a centred band. |
| `Aspect() -> class` | The layout class: `16:9`, `21:9` or `32:9`, the shape of the root itself (see below). |
| `AspectClass(width, height) -> class` | The class of any shape: `21:9` from a width-to-height ratio of `ASPECT_FROM["21:9"]` (2.05), `32:9` from 2.9, else `16:9`. |
| `Arrangement() -> arrangement` | The `Layout.arrangement` setting, `centred` or `spread`. |
| `Band() -> units` | Under Spread, the inset in root units of the centred band the HUD width would give; 0 under Centred or on a screen that fits it. The party, raid and boss frames keep to it (`Setup.Layouts.Band`). |
| `Pixel(n) -> units` | `n` whole physical pixels in root units. |
| `Border() -> units` | The border line: exactly one physical pixel at every screen and size. |
| `Snap(units) -> units` | The nearest whole physical pixel. |
| `IsAuto()`, `SetAuto(on) -> ok` | Whether the size is automatic (the default), and switching it. |
| `UserScale()`, `SetUserScale(size) -> ok` | The requested size, clamped to `MIN_USER_SCALE` 0.6 and `MAX_USER_SCALE` 1.5, without rewriting the saved setting. It applies only while the size is not automatic. |
| `Step() -> size` | One pixel-perfect step of the size on this screen: `1080 / (STEPS_PER_PIXEL * physicalHeight)`. |
| `AppliedUserScale()`, `MaxUserScale()` | The applied size, a step except while Follow the game's UI scale is on, and the current preset's screen-fit maximum (1.5 or the followed size, whichever is larger, while following). |
| `Sizing() -> parentScale, size, auto, game` | The sizing inputs the last rescale applied: `UIParent`'s effective scale, the requested size (the followed size while Follow the game's UI scale is on), whether the size was automatic and whether it followed the game's UI scale. Following and a manual size are different ways of sizing even when they request the same number: switching Follow on at the game's default scale over a manual 100% applies the game's exact scale, and switching it off applies the manual size again. A change that leaves all four as they were is not a sizing-setting change: an element setting while Follow is on applies nothing, and a HUD width or arrangement change can still resize the root without counting as one. Setup compares them to tell a sizing change from a HUD width or arrangement change. |

The root's scale is `768 / 1080 / UIParent:GetEffectiveScale() * appliedSize`, so it is `1080 / appliedSize` units tall on the normal UIParent canvas, and one unit is `physicalHeight * appliedSize / 1080` physical pixels whatever the game's own UI scale. One pixel is `768 / (physicalHeight * root:GetEffectiveScale())` units, read from the root's real effective scale.

### Layout classes and the ultrawide arrangement

Lee, 2026-11-13: "we should have a seperate profile for the ultra wide resolution so everything just slots into place perfectly", with Centred and Spread both offered ("A and b as options user can select between them"). `Scale` reads the class from the root it lays out, at load, at `PLAYER_LOGIN`, on `DISPLAY_SIZE_CHANGED` and when the HUD width or the arrangement changes, out of combat like every rescale. The root is the HUD width's centred column under Centred and the whole screen under Spread:

| Screen | Centred (HUD width 21:9) | Spread, or HUD width Full |
| --- | --- | --- |
| 1920x1080, 2560x1600, 3456x2234 | `16:9`, the screen | `16:9` |
| 2560x1080, 3440x1440 | `21:9`, the screen | `21:9` |
| 3840x1080, 5120x1440 | `21:9`, the centred column | `32:9`, the screen |

A HUD width of 16:9 makes the class `16:9` on any wider screen under Centred. Positions anchor to the root, so Spread moves every rail element anchored to a side out to its margin from the screen edge and leaves the centre cluster, anchored to the centre, where it was; the party, raid and boss frames keep to the band (below). `Setup.Layouts.PLACES` holds a class's own places; Layout applies them to elements at their defaults and re-resolves on a class change (Core/Layout/README.md). The class also chooses the places `ScaleLimit` checks. Under Spread, `Band() -> units` is the inset, in root units, that the centred band would have had (0 under Centred, or when the screen fits the HUD width); the party, raid and boss frames keep to it at their defaults, so on a 32:9 screen only the rails go to the edges (KSTY-60 item 6). `test-layout-ultrawide.lua` covers the classes, the switch, combat, the places, the band (including a HUD width change under Spread) and migration 30; `test-store-placement.lua` covers migration 31.

### The pixel-perfect size

Lee, 2026-11-12: "Ensure the ui auto scales to pixel perfection". A size is a pixel-perfect step when one unit is a whole number of sixteenths of a physical pixel (`STEPS_PER_PIXEL` 16), so every 16 units are whole pixels; at the whole steps (1, 2 or 3 pixels per unit) every unit is. Automatic and Chosen sizes are always a step; a size that follows the game's UI scale is the game's exact scale and need not be one:

- **Automatic** (`Appearance.uiScaleAuto`, on by default; the Options row "Interface size: Auto (pixel perfect)"). The step nearest the KSTY-44 mock-ups' size (`MOCKUP_SIZE` 1: one unit per mock-up pixel at the 1080 reference) that fits the active HUD style on the screen (KSTY-60 item 2; the Captain's ruling of 2026-11-13: the mock-ups Lee approved set the on-screen size, and the pixel rule sets the crispness). The size was measured on 18 pieces of the four full-screen mock-ups against their root units: the geometric mean is 0.99 and the median 1.03, so one unit per mock-up pixel. The pieces spread from 0.84 to 1.13. The tray, the action bar rows and the nameplate were built at `MOCK_PX` (19 / 16) and match the mock-ups at the old `16 / 19`. The minimap, the story cards, chat and the damage card match at 1.08 to 1.13. One size cannot hold both, so at this size the centre draws 11 to 19% larger than the mock-ups and the rails 5 to 13% smaller, until the rails are rebuilt in mock-up units. In Frames every screen 1080 lines tall draws 15/16 of a pixel per unit (16/16 does not fit, see below), 1440 lines 21/16, 2160 lines 31/16, 720 lines 10/16 and 768 lines 11/16. The Medallions DPS preset draws 15/16 of a pixel per unit on 1920x1080 and 5120x1440. Edges stay on whole pixels at any step through the helpers below.
- **Why 1080 lines stop at 15/16.** At one unit per pixel a 1080-line screen gives a root 1080 units tall and, on 16:9, 1920 wide. Between the centre line and the quest card's column there are then 355 units. The boss column (318 by 334, with its debuff lane) and your combat text (160 by 149, rising right of the cluster) cannot stand side by side there, and stacked, foot over the cluster, they need 1119 of the 1080 units. The world centre stays clear (the boss column may reach only its outer quarter, `test-setup-layouts.lua`) and the combat text stays by the character, so the boss column's top sets the fit cap, 0.995 on every screen (the Captain, 2026-11-13: "Combat text belongs near the character, and the centre stays clear").
- **Following the game's UI scale** (`Appearance.uiScaleGame`, off by default; the Options row "Follow the game's UI scale", above Auto, which hides Auto and the slider while on; also the setup's Interface size row). For players who size Blizzard's windows with the game's UI Scale: the root sits at scale 1 under `UIParent`, so KstyleUI draws at exactly the game's scale, the size `UIParent`'s effective scale over `768 / 1080`. It skips the fit cap, the 0.6 to 1.5 range and the pixel-perfect steps, and no bar or element setting changes it: at the game's default 0.71 the size is 1.0, 0.64 gives 0.9 and 0.90 gives 1.265625. Elements that do not fit at that size can overlap, as the game's own windows can. In v0.3.5.4 and earlier the followed size went through the fit cap, so a larger Button size under the slab shrank the whole HUD. `UI_SCALE_CHANGED` and the `uiScale` and `useUiScale` CVars already reapply the size, waiting for the end of combat.
- **Chosen**. With Auto off, the slider moves in steps (`Step()`), from the first step above 0.6 to the fit maximum. A saved size that is not a step, from an older version or another screen, applies as the nearest step that fits; the saved value is kept, so the same profile on another screen snaps for that screen.

Store migration 27 leaves a profile whose saved `uiScale` is missing or equal to the old default `16 / 19` on Auto, keeping that size for when Auto is switched off; any other saved size sets `uiScaleAuto = false` and stays chosen.

### Whole-pixel geometry

Every frame KstyleUI creates should land on whole physical pixels: positions, sizes, borders, bar fills and text anchors. These helpers do it. Each takes values in the region's own units and is safe on restricted regions, where it skips the correction and snaps the offset alone.

| Function | Behaviour |
| --- | --- |
| `Scale.Snap(units)`, `Widgets.Snap(region, units)` | The nearest whole pixel, in root units or in the region's own units. |
| `Widgets.Size(region, width, height)` | `SetSize` with both sides snapped. |
| `Widgets.TakeSize(region) -> width, height` | The size `Widgets.Size` was last asked for, side by side: each side while the region still has the size the kit set on it, nil for a side that does not. Either way the kit forgets the request, so `Widgets.PlaceAgain` no longer sizes the region. Layout takes the size of an element it does not size this way. |
| `Widgets.Border(region)` | One physical pixel in the region's units. |
| `Widgets.Point(region, point, relativeTo, relativePoint, x, y)` | `SetPoint` with the offset chosen so the region's anchored edge lands on a whole pixel measured from the relative region's top left corner. It snaps the offset, takes out the half pixel a centre or middle anchor gets from an odd size on either side, and the fraction a far anchor (`RIGHT`, `BOTTOM`) gets from a relative region whose size is not whole. On a font string it puts the anchor point itself on a whole pixel. On a protected frame in combat it waits for `Combat.Queue`. |
| `Widgets.Fill(region, relativeTo, left, top, right, bottom)` | Replaces the region's points with a two-point inset fill whose four edges land on whole pixels from the relative region's top left corner, even when that region's size is not whole. A filled frame fills again on `OnSizeChanged`; a protected frame in combat waits for `Combat.Queue`. |
| `Widgets.Remainder(region) -> x, y` | How far, in pixels, the region's width and height are from the nearest whole pixel (-0.5 to 0.5); `0` for each dimension that cannot be read. A chrome moves its far corners by it. |

**Replays (KSTY-61).** The helpers remember what they were asked for, so a placement stays on whole pixels when the scale or a size changes after it was made. `Widgets.Size` records the requested size and re-places the regions anchored to the far side or centre of the frame it sized. `Widgets.Point` records its anchor, re-places itself when its own frame's size changes (a hooked `OnSizeChanged`, frames only), and re-places when its relative frame changes size, including a raw content-height change after a section cap is built (LEE-5826). `Widgets.PlaceAgain(roots)` replays every recorded size, fill and anchor under the given frames (all of them when `roots` is nil), outer frames first. Scale runs it on `ScaleChanged` after the kit restyles, and Layout runs it after it restyles a window whose scale or size changed. A replay touches only a region whose current anchor or size is still the one the helper set, so a raw `SetPoint` or `SetSize` made later by anyone else wins.

Edges are judged from the relative region's corner, not the screen, so a correction stays right when the region moves. Place again from a `ScaleChanged` handler, and after the relative region resizes. The kit uses the helpers itself: a chrome lays its far corners, ticks and pills out by `Remainder`, so a card on an owner of any size has whole corners, and lays out again when the owner's fraction changes; `Layout` snaps an element's frame again whenever its size changes to one that is not whole (a skin or module that resizes its frame after Apply); the skin kit's overlays and backdrops use `Fill`. A chrome's default corner is still `lines` border lines round, so with one-pixel lines a card's corner is 6 pixels and a socket's 3 at every screen; at 4K and on a 3456x2234 Mac, where the border used to be two pixels, corners and the insets measured in border lines are half as many pixels as before.

`Tools/regression/pixel_audit_lib.lua` checks it. The 32 `test-pixel-grid-<n>.lua` files build `hud_reference` (DPS) and every gallery at 5120x1440, 3440x1440, 3840x1080, 2560x1440, 1920x1080, 3840x2160 and 1280x720. They walk every texture, line, cooldown swipe and font string KstyleUI's own code made (the stubs record the file that made and placed each region while `PIXEL_AUDIT` is set) and judge each edge before the renderer rounds it: a texture's four edges, the fixed edges of a status bar's fill and of a region laid on its moving end (an edge whose own point is anchored to that end a whole number of pixels from it is the fill's), and a font string's anchor points. A frame whose own translation is part way, or has ended in a group whose OnFinished takes the frame away, is judged at its place, not mid-flight; a finished group without one stays at its end offset. An edge is measured from the corner of the nearest frame KstyleUI does not place (a Blizzard window, another addon's frame, a gallery's own arrangement); an edge anchored to a side of a font string that its glyphs place (not one its own points or an explicit width or height fix) is the font's and is not judged. Each offender is blamed on the code that placed the outermost off-grid frame above it. A region the helpers placed is blamed on the code that called the helper, and a replay keeps the file that placed the region first, so converting a file to the helpers moves no count into `Core/Widgets/Base.lua`. The stubs run `OnSizeChanged` on a frame spanned on a target whose size changes, as the game does. `Tools/regression/pixel_allow.tsv` carries, per scene, screen and file, the regions that may still be off: a count that rises fails, and a count that falls fails until its line is lowered, so the list only shrinks. `lua5.1 Tools/dev/pixel_allow.lua` measures the matrix and rewrites it.

`Setup.Layouts.ScaleLimit(width, height, preset, enabled, style)` computes the largest fit to sub-pixel search precision, down to the slider's minimum 0.6, or half of it when the layout first fits there. When the layout does not fit at the largest size, the limit first records pairs that it treats as cured by no size, then checks the largest size again and searches as if those pairs were absent, so they do not shrink the HUD. When the layout fits at neither the minimum nor half of it, the limit records each pair that overlaps at half the minimum and, with bars 1 and 2 joined in the Medallions slab, each pair on one anchor that overlaps at the minimum itself, as bar 1 meets the player frame at Button size 64 at the minimum while pixel rounding parts them at half of it. A pair on two anchors that overlaps at the minimum is not recorded there, because a smaller size can part it: on a 5:4 screen the joined slab at Button size 64 still reaches the DPS and Tank chat window at the minimum, so at 1280x1024 the search goes on to 0.5273, the largest step at which bar 1 and the slab's plate clear the chat window. Recording that pair at the minimum left bar 1's buttons 128 units inside the chat window at 0.6592. Then, whether or not that fallback ran, it samples the layout once at half the minimum without pixel rounding and without the story cards, whose shape follows the size, and records each pair that overlaps in that sample. Two elements on one anchor overlap by the same root units at every size, so for them the sample holds at every size; two on different anchors can move together or apart as the HUD grows, and for them the sample proves nothing beyond itself. The pairs it finds are two bars a setting stands on one place or, with bars 1 and 2 joined in the Medallions slab, the crest ring that a large Button size raises onto the resource bar. The sample is unrounded because rounding parts such a pair at some sizes and not others: with only rounded checks, the joined slab at Button size 55 at 1280x720 fell to 0.5625, where rounding happened to part the crest ring and the resource bar, and so left a smaller HUD than Button size 58 did. Every recorded pair comes from one or two sampled sizes, so it may clear at another size. Outside the joined slab the crest ring stays strict. `Layouts.BarLift(class, key, style)` is the height a bar 1 or 2 in more than one row adds and, under Frames, the height a Button size above the default adds. That second part waits while the Medallions HUD shows. `Layouts.Place` and `Layouts.Positions` take the HUD whose bars the lift measures as an optional last argument, the style they place when it is absent, and Setup passes the HUD on screen when it writes the frames places (`Layouts.Positions(name, "frames", class, band, HudStyle.Current())`): Layout compares them with frames defaults lifted for the HUD on screen, and a lift only one side applied would save every lifted frame as moved, so it would stop following later shape and size changes. Its rows part showed it: measured on Frames bars, a setup run again from Medallions with bar 1 in two rows saved bar 2 and the eleven frames above at the two-row Frames height, then put bar 1 back in one row, so under Frames bar 2 floated a row above it. Every other caller, the fit included, gets the rows part of the style it names. `Layouts.TraySides(class, name, key)` moves the Frames pet and stance defaults out by as much as bars 1 and 2's widest footprint, plus the tray card's pad, passes the default tray, so they keep their gap outside the tray card; `Layouts.Place` and Layout's defaults raise bar 2 (Frames) and the unit frames, cooldown rows, swing timer and combat text above the bars by it, except that the Frames focus frame and its target rise by the added rows alone: they stand far above bars 1 and 2 at any Button size, and the Button size part carried the focus frame into a full 21 to 25-player raid card at 2560x1440 and 2560x1600 at Button size 64. That card is about 505 units tall where `Footprint` gives the raid frames 401, so under Frames the fit counts the card itself: four groups across at the raid frames' width and two rows of groups of five at the raid frames' height, with GroupFrames' spacing, group gap and the card's pad, cap and gap. `Layouts.RaidCard(name)` gives that width and height. Outside GroupFrames' Healer raid preset, the width is 116 units, or 136 while the raid assigns the player the healer role and Healer frames when you heal is on. The height is the setup's 36 units, or 44 under the Readable look, which raises GroupFrames' raid rows to at least 44. GroupFrames' Healer raid preset draws 128 by 44 tiles whatever the role, so the fit counts those instead; at 2560x1440 both settings' taller cards reached the focus frame at the size the 36-unit card allowed, with bars 1 and 2 in one row as well as two. That healer width follows the assigned role on every layout, as GroupFrames does, not the Healer layout: an assigned healer on DPS or Tank draws the wide card, and a damage dealer or a player with no role on Healer draws the narrow one. Each part is rounded to whole pixels before the parts are added, as the raid headers round them: at 2560x1440 and size 0.890625 an assigned healer's card draws 741 pixels wide, where rounding the whole width once counted 740. A part that lands on exactly half a pixel rounds up: at 1920x1200 and size 0.7875 a 116-unit tile is 101.5 pixels and a 36-unit row 31.5, GroupFrames drew them at 102 and 32, and the fit's own arithmetic, landing just under the half, counted the card 4 pixels narrower and 11 shorter. The game's arithmetic can land on either side of the half, so the fit may count the card up to a pixel per part larger than it draws, never smaller: at 1680x1050 and size 0.835714 it counts 136-unit tiles at 111 pixels where the headless render draws 110. The fit cache and the saved scale cache both key on that width and height, and Scale sizes the HUD again when the readable text preset changes: picking the Readable look writes only that setting when the text sizes already match it. `Specialization` fires `PlayerRoleChanged` when the raid assigns another role even when the player's role reads the same, as for a Restoration druid with no assigned role who is then assigned healer, so Scale sizes the HUD again once combat allows. It counts GroupFrames' default raid sizes, the Readable look and the Healer raid preset, not sizes the player changed. Counted at 401, two-row bars 1 and 2 let the focus frame and its debuffs stand inside the card at 2560x1600 and 3456x2234, and for an assigned healer at 2560x1440 too; now Auto takes a smaller size there. The setup preview and Layout Mode keep the 401 footprint (623 wide for Healer), and Medallions, which draws no raid card, keeps it in the fit. `Layouts.LiftSetting(module, key)` names the settings that change it or the side places, Use the tray, Tray on the centre column and bars 1 and 2's Split in two among them, so Layout and Setup place the defaults again when one changes. The fit keeps the Medallions side slabs' pad around the pet and stance bars only under Medallions; Frames draws no side slab, so its fit counts the bars alone. A screen whose size cannot be read gets the shipped `16 / 19`. It checks the preset's default footprints and story slot for the HUD style (`frames` when absent), not saved positions or sizes; Scale passes `HudStyle.Current()` and rescales on `HudStyleChanged`. `Fits(..., positions, style)` takes a style's own footprint where the style gives one and leaves out any element the style replaces. `Layouts.Enabled(preset, profile)` snapshots the current profile's module and element switches; Scale passes that map to the limit. Without a map, `ScaleLimit` and `Fits` use the preset's configured switches (`Layouts.Shown`), not every reserved slot. Disabled modules, bars and other explicit element switches do not constrain the limit; enabled focus, boss, threat and other situational elements still do, without reading live visibility. Separate cast-bar slots count only when the frame style and cast-bar switches configure them. The story slot remains reserved for the quest tracker, even without its skin.

The fit test snaps each footprint’s size first, then aligns its anchored bottom-left as Layout.Place does. Under Frames it sizes the pet and stance bars as `Bar:Layout` draws them: each button and gap snapped to a whole pixel, then added up. Snapping each part can draw a bar a pixel or more wider than its footprint snapped whole: the default pet bar, four 30-unit buttons 3 apart, is 129 units, 88.7 pixels at 1280x1024 and size 0.7251, which round to 89, while it draws four 21-pixel buttons 2 apart, 90 pixels. At Button size 60 that pixel put the pet bar's outer button over the chat window; all bounds and unintended overlaps are strict, except the pairs the limit records above and the micro-menu/bag-bar shared dock boundary, which may touch by at most one physical pixel vertically. With bars 1 and 2 joined in the Medallions slab, bar 1 and the player frame may also overlap after rounding by less than a pixel, on either axis, while they stand apart without it: rounding moves an edge by up to half a pixel and a far edge by up to a pixel, so the two a hair apart can overlap at one size and stand apart at the next. An overlap of a pixel or more on both axes counts even then, and every other pair counts as soon as rounding makes it overlap. At Button size 59 bar 1 stands 0.09 units under the player frame's power reserve at every size, and rounding overlapped them at four of the five pixel steps under the limit at 2560x1080, so the HUD fell from 0.8125 to 0.625. The game aligns both to whole pixels, and the cast bars on the player and target frames end on the last whole pixel inside the frames' reserve, so with the rounded overlap under a pixel they end on the top edge of bars 1 and 2: at 0.8125 they meet exactly, as at 0.625, rather than covering the bars' top pixel row while casting. Under Healer at 3840x1600 the step under the limit rounds the pair 1.25 pixels together and the cast bar would cover a row, so that step still counts as overlapping. The separate check of the slab's crest ring against the other footprints is unchanged and still rounds. Docked content and mutually exclusive party/raid frames are intentional intersections. A descending search handles quantization islands before refining the last boundary; a monotonic binary search alone can stop at the wrong island. The result is cached per preset, screen dimensions, HUD style and enabled-element signature. At 2383x1540 the default-profile cap is about 0.8697 in every preset (0.8688 at 3456x2234): the target frame's reserved footprint meets the enabled micro menu. The Captain accepted that real collision in LEE-73 rather than moving either element. Widening the aspect can restore more of a saved larger request. A higher-resolution screen with the same aspect does not make the proportional layout larger: it changes rounding, not the available reference units.

The Interface size slider displays the applied value and the fit maximum, while the settings schema keeps its storage range of 0.6–1.5 so profiles retain larger requests. Display, preset, profile, module, element-setting and readable text preset changes recompute the applied size. Enabling an element that lowers the applied size prints one line explaining that the HUD was resized to keep enabled elements on screen and apart. The same combat queue defers both that resize and its message; reverting an enable before combat ends does not resize or print a stale warning. Resizes and moves a player made in Layout Mode never lower the cap.

The optional threat card uses Tank's 200 by 112 combat-cluster slot under target of target in all three presets (LEE-73). It stays off by default in DPS and Healer, but enabling it no longer paints over damage. The generic element and each preset use the same size, so a newly built card is correct without Apply. Setup stores default coordinates and dimensions, so a narrow migration clears only an untouched old DPS/Healer threat default. Saved custom values are retained, including partially saved positions completed against the old corner; unsaved size axes continue to follow the default, now 200 by 112. Party and raid retain their shared origin and mutual fit exemption because their secure group drivers are exclusive; damage and threat have no such exemption.

The root rescales at `PLAYER_LOGIN`, `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED` and `CVAR_UPDATE` for `uiScale` or `useUiScale` (the game's own UI scale), plus one recheck on the next frame for a size the engine settles late, and when the window resizes the root (its `OnSizeChanged`). `ScaleChanged` fires when either screen dimension, `UIParent`'s scale, the size or the fit maximum changed since the last rescale. Redraw borders, snapped sizes and fonts in a `ScaleChanged` handler (Review Focus item 2).

Secure frames on the root make `SetScale` protected in combat. A rescale in combat waits for `Combat.Queue`, once however many events arrive. `PLAYER_LOGIN` rescales even in combat, the one moment protected setup may run after a reload. A secret or missing screen size falls back to 1080 lines and a devlog line.

The source contract was checked against Forever 1.60.1.70862 (`~/.capy/work/wow-ui-source-70862/Interface/AddOns`): `Blizzard_SharedXML/PixelUtil.lua` derives pixels from `768 / physicalHeight` and the region's effective scale; `ScreenDocumentation.lua` documents `GetPhysicalScreenSize`; `ConsoleDocumentation.lua` documents `CVAR_UPDATE` and its `eventName` payload; `SimpleFrameAPIDocumentation.lua` marks effective scale as potentially secret and scale setters as protected; `VideoDocumentation.lua` and `UIManagerDocumentation.lua` define both display/scale events. These documentation files live under `Blizzard_APIDocumentationGenerated`. `Blizzard_SettingsDefinitions_Shared/Graphics.lua` owns the `useUiScale` and `uiscale` CVars (0.65–1.15); KstyleUI does not write them and compensates the actual UIParent scale instead. Texture texel snapping is separate from layout/font sizing: `SimpleTextureBaseAPIDocumentation.lua` documents the texture setters, and `Blizzard_SharedXML/NineSlice.lua` disables texel snapping for sliced artwork. Font strings have font-height and shadow methods, not texture texel-snapping methods. Native `SetRoundLayoutToNearestPixel` exists but is protected; this change does not rely on undocumented inheritance or native rasterization behavior.

The regression matrix measures the Lua values before the renderer rounds anything. The canvas renderer cannot prove Forever's glyph hinting, texture filtering, masks, live secret status-bar fills, engine aura flow, moving nameplates or UIParent's notch/debug-bar placement. Inspect those in the client after a display change and a combat-deferred rescale; a smooth animation intentionally passes through sub-pixel positions between its snapped endpoints.

## Motion

`Core/Motion.lua` holds the easings, the tween driver and the fades.

`Ease[name](t)` for `linear`, `outSine`, `inOutSine`, `outQuad`, `outQuart`, `outQuint` and `outBack` (Penner's formulas, `outBack` peaking about 10% past the end). Each clamps `t` to 0..1.

| Function | Behaviour |
| --- | --- |
| `Tween(obj, setter, from, to, duration, easing, onDone) -> handle` | `setter` is `function(obj, value)` or a method name such as `"SetAlpha"`. `easing` is a name, a function, or `outQuad` by default; an unknown name raises an error. The start value is set at once. A new tween on the same object and setter replaces the old one, whose `onDone` never runs. `onDone(obj)` runs after the end value is set. |
| `Stop(handle, finish) -> stopped` | Stops a tween. With `finish`, sets the end value and runs `onDone`. A stale handle does nothing. |
| `IsPlaying(handle) -> boolean` | |
| `FadeIn(frame, duration, alpha) -> handle` | Shows a hidden frame at alpha 0 and fades it to `alpha` (1) over `duration` (`panelOpen`). |
| `FadeOut(frame, duration) -> handle` | Fades a shown frame to 0 over `duration` (`panelClose`), hides it and restores the alpha the last FadeIn aimed at, so a plain `Show` later shows it. A FadeIn during a FadeOut cancels the hide. A hidden frame returns `nil`. |
| `Level()`, `SetLevel(level) -> ok` | `"full"`, `"reduced"` or `"off"`; anything else is refused. `"off"` finishes every running tween. |
| `ReducedMotion() -> boolean` | True at `"reduced"` and `"off"`. Widgets check it to skip movement: the panel rise and overshoot, the scroll bounce, the cast sheen and the proc pulse. |
| `SetReducedMotion(on) -> ok` | `SetLevel("off")` or `SetLevel("full")`, for callers that only switch motion on and off. |

At `"reduced"` tweens still play, so fades, hover transitions and eased scrolling stay; only movement stops.

`Tween` returns `nil` and sets the end value at once, running `onDone` before it returns, when the level is `"off"`, for a duration that is not a positive number, or when `from` or `to` is a secret. Secrets reach the setter untouched; the engine animates them. Otherwise `from` and `to` must be numbers, or `Tween` raises an error. A setter that fails on the start value raises its error to the caller and leaves nothing registered.

One driver frame runs one `OnUpdate`, only while a tween plays. Records come from a pool and handles are numbers, so a stale handle never reaches a reused record. Each frame stamps the records it steps, so a tween that a callback starts or moves is stepped at most once per frame. The step allocates nothing: `test-motion.lua` runs 1000 frames of 20 tweens with the garbage collector stopped. A failing easing, setter or `onDone` goes to `geterrorhandler()` and drops only its tween.

`IsShown`, `GetAlpha` and `IsProtected` can return secrets on Forever, so the fades never branch on one: a secret visibility changes alpha only. On a protected frame in combat a fade changes alpha only, because `Show` and `Hide` are protected there.

The spec's AnimationGroup presets (proc pulse, cast sheen, panel rise) belong to the widgets that play them. Their timings are in `Tokens`.

## Appearance

`Core/Appearance.lua` holds the player's look settings and hands them to `Theme`, `Scale` and `Motion`. It loads after `Options.lua`, registers its defaults with `Store.RegisterDefaults("Appearance", defaults)` and its settings page with `Options.Register("Appearance", schema)` at load.

| Setting | Default | Row | Drives |
| --- | --- | --- | --- |
| `accentSource` | `"class"` | dropdown: class colour or custom colour | `Theme.SetAccentSource` |
| `accentColor` | the kit's accent, from `Tokens.Color("accentDefault")` | colour, shown only for a custom accent | `Theme.SetCustomAccent` |
| `typeSet` | `"Folio"` | dropdown: Folio or Lumen | `Theme.SetTypeSet` |
| `font` | `""` | dropdown: Use type set, the bundled faces, then LibSharedMedia's fonts | `Theme.SetFontFace` |
| `roleFontDisplay` ... `roleFontWorld` | `""` | thirteen `font` rows on `Widgets.InheritedFontOptions`: Interface font, the eighteen bundled faces, then LibSharedMedia's fonts | `Theme.SetRoleFonts` |
| `fontScale` | `1` | slider from 0.8 to 1.3 in steps of 0.05 | `Theme.SetFontScale` |
| `uiScaleGame` | `false` | toggle: Follow the game's UI scale | `Scale.SetGame` |
| `uiScaleAuto` | `true` | toggle: Interface size: Auto (pixel perfect), hidden while the size follows the game's UI scale | `Scale.SetAuto` |
| `uiScale` | `16 / 19` (`Scale.DEFAULT_USER_SCALE`) | slider, shown while Auto and Follow the game's UI scale are off, from 0.6 to the fit maximum in the screen's pixel-perfect steps (`Scale.Step()`); the stored range stays 0.6 to 1.5 | `Scale.SetUserScale` |
| `motion` | `"full"` | dropdown: full, reduced or off | `Motion.SetLevel` |

The font is a dropdown, not a `font` row, because a bundled face is stored by its key of `Tokens.MediaList("font")`. Its options are a function, built when the list opens: the bundled faces, then each LibSharedMedia font (from `Widgets.MediaOptions("font")`) stored by its path, skipping paths the bundled faces already cover. A profile that names a LibSharedMedia font the importing player does not have fails `Store.Import`'s choice check, as any unknown dropdown value does.

| Function | Behaviour |
| --- | --- |
| `Get(key) -> value` | The active profile's value. A value the setting does not allow (an unknown accent source or face, a colour channel outside 0 to 1) gives the default and a devlog line. A size outside 0.6 to 1.5, or a text size outside 0.8 to 1.3, is clamped. Before the saved data loads, the default. An unknown key raises an error. |
| `Apply()` | Hands every setting to its service. The custom colour goes before the accent source, so switching to a custom accent fires `ThemeChanged` once. |
| `defaults`, `schema` | The tables registered with `Store` and `Options`. |

When the settings apply:

1. `ADDON_LOADED` for `KstyleUI`, right after `Store` loads the saved data, so the size and the accent are right before `PLAYER_LOGIN` builds frames.
2. `PLAYER_LOGIN`, again, in case the saved data loaded late.
3. `SettingChanged` for the `Appearance` page: the one setting that changed. The settings window writes through `Options.Write`, which fires it.
4. `ProfileChanged`: every setting of the new profile.

The accent itself is never saved. A profile shared by characters of different classes stores only the accent source and the custom colour, so each character gets its own class colour at login.

### LibSharedMedia

At `PLAYER_LOGIN`, if `LibStub` is loaded and `LibStub("LibSharedMedia-3.0", true)` returns the library, `Appearance` registers the three fonts and the three status bar textures under `KstyleUI <label>`, for example `KstyleUI Source Sans 3 Semibold` and `KstyleUI Glass`. It does this once. KstyleUI never loads or embeds the library. A library that raises an error while registering is counted in a devlog line and never stops login.

## Fonts

This client loads a font file only when something first asks for it during a loading screen. A file first asked for later makes `SetFont` return `false` for the rest of the session, so the text falls back to `GameFontHighlight`. The first in-game test showed this: Source Sans 3 Semibold failed in the setup window, which opens after loading, and loaded after the reload. Fonts declared in XML, as Narcissus does, are asked for while loading.

`Core/Fonts.lua` loads after `Appearance.lua`. It keeps one hidden `Font` object per font path and asks for:

- the three bundled faces, when the file loads;
- every font path in the active profile, at any depth, at KstyleUI's `ADDON_LOADED` and again at `PLAYER_LOGIN`;
- a font path in a changed setting (`SettingChanged`), and every font path in a new profile (`ProfileChanged`).

A font that fails while the game loads, such as one from a removed addon, gets one devlog line. A font chosen later that the game refuses prints `KstyleUI: the font <file> shows after you type /reload.` once per font. After the reload, `Fonts.lua` asks for it while loading.

| Function | Behaviour |
| --- | --- |
| `Fonts.Request(path) -> loaded` | Asks the game for the font at `path` and returns whether it loaded. A loaded font is not asked for again. A value that is not a `.ttf` or `.otf` path, or a client without `CreateFont`, returns `false` and raises nothing. |
| `Fonts.IsLoaded(path) -> boolean` | Whether `path` has loaded this session. |

Tests: `Tools/regression/test-fonts.lua`.
