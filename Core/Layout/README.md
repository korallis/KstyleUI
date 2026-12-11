# Layout

## EllesmereUI parity audit (2026-11-20)

Inventory of the public v9.9.1 editor, checked against public source at `8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5` for labels and behaviour only. No code or assets were copied. Sources: [CurseForge description](https://www.curseforge.com/wow/addons/ellesmereui), [Wago listing](https://addons.wago.io/addons/ellesmereui/versions?stability=stable), [release notes](https://www.curseforge.com/wow/addons/ellesmereui/files/8961439), and the source files linked below. Wago's detail page requires JavaScript and adds no independently readable menu inventory; its release listing identifies the same product. The [public settings screenshot](https://media.forgecdn.net/attachments/1663/776/3-png.png) establishes the editor entry and shared window; individual editor controls come from the pinned source. Repeated source/target choices are listed together with all their values rather than counted as separate features.

| Publicly documented option | KstyleUI status | Control or remaining work | Public source |
| --- | --- | --- | --- |
| Enter / leave Unlock Mode | Present | Layout Mode button; `/kstyle layout`; refuses combat | [Session] |
| Save and exit | Present | Done; positions save to the current profile | [Session] |
| Exit without saving | Present | Layout.Exit(false); combat restores the session snapshot | [Session] |
| Drag to move | Present | Every live element's mover | [Movers] |
| Shift drag on one axis | Present | Shift locks to the first direction | [Session] |
| Arrow-key 1px nudge | Present | Selected mover, physical pixels at every resolution | [Session] |
| Shift arrow-key 100px nudge | Present | Elements > Shift nudge distance, 1–100; default stays 10 | [Session] |
| Grid off / dim / bright | Present | Show the grid and Grid brightness, 0–50%; original 7% remains default | [Session] |
| Cursor light on grid | Present | Elements > Light the grid around the pointer, off by default: grid lines near the pointer brighten during a drag, inside the drag's existing update, repaint only when the pointer moves, and dim when it ends | [Session] |
| Dark element overlays on / off | Present | See-through movers; off restores solid plates | [Session] |
| Snap to elements / screen | Present | Snap while dragging, including edges and centres | [Session] |
| Snap to grid | Present | Show the grid with snapping enabled | [Unlock tools] |
| Per-element snap target: auto / none / selected / all | Present | Each element > Snap: Follow Snap while dragging (default), Never, Always or Only to one element; stored in the element's optional link record, read only while dragging | [Movers] |
| Coordinates always visible | Present | Show coordinates on every plate | [Session] |
| Overlap cycle: off / scroll / Shift / Ctrl / Alt scroll | Present | Elements > Overlap cycling; Alt remains default; other scrolling still scales | [General source] |
| Select element from list / filter | Present | Find Layout Mode elements; searchable toolbar list | [Unlock filter] |
| Temporarily hide an individual overlay | Present | Middle-click hides a mover for this session; Restore movers or the element picker shows it again | [Session] |
| Hover-only top toolbar / hold Shift to hide | Present | Elements > Fade the toolbar until pointed at, off by default: the toolbar rests at 25%, shows when pointed at and hides while Shift is held | [Session] |
| Toolbar smaller / bigger | Present | Layout.Toolbar scale through Elements | [Session] |
| Open element options from mover | Present | Elements > Double-click movers for settings, on by default; action bars retain their own shortcut setting | [Session] |
| Numeric X position | Present | Element > X offset | [Movers] |
| Numeric Y position | Present | Element > Y offset | [Movers] |
| Centre on screen | Present | Anchor Centre with X and Y zero | [Movers] |
| Width / height sizing | Present | Element Width / Height and resize handles | [Movers] |
| Element scale | Present | Element Scale, corner handle and wheel | [Movers] |
| Width match | Present | Attach to > Match width; respects limits and physical size across scales | [Movers] |
| Height match | Present | Attach to > Match height; off by default; respects limits and combat queue | [Movers] |
| Extra matched width | Present | Extra width in root units; zero preserves exact matching | [v9.2.5] |
| Extra matched height | Present | Extra height in root units; zero preserves exact matching | [v9.2.5] |
| Independent width / height match targets | Present | Each element > Match width of / Match height of: any element, attached or not; refreshes when that element changes; elements whose matches form a cycle keep their own sizes | [Movers] |
| Attach above / below / left / right | Present | Attach to, Side and Offset | [Movers] |
| Nine source points × nine target points | Present | Each element > Point on this element and Point on the other element (Use Side by default; the other element's point starts at its centre) | [Point picker] |
| Independent anchor X and Y offsets | Present | Each element > Attached X offset and Attached Y offset, zero by default; dragging a point link moves them | [Movers] |
| Grow / corner direction; fallback direction | Present | Attach to > Side: each side centred or lined up at either edge; an unavailable target falls back to the saved place; module growth stays on each module's page | [Movers] |
| Remove anchor | Present | Attach to > Not attached restores saved root position | [Movers] |
| Anchor connector colour | Missing, breaks consistency | Layout guides use the shared accent; a separate guide palette would split the editor's visual language | [General source] |
| Anchor border colour | Missing, breaks consistency | Mover borders follow the same accent as selection everywhere | [General source] |
| Anchor point colour | Missing, breaks consistency | Point marks must use the shared accent, rather than another per-control palette | [General source] |
| Layout per spec / spec group | Present | Profiles > Save layout and each specialization's layout; defaults to Profile's layout | [Session] |
| Conditional per-element override anchors | Missing, breaks consistency | A second per-setting condition editor duplicates the profile/layout assignment system | [Movers] |
| Position Blizzard-owned frames through Edit Mode | Missing, breaks consistency | Layout owns KstyleUI replacements; it never moves Blizzard frames (binding design rule) | [Unlock tools] |

This follow-up adds session-only mover hiding and optional double-click settings, preserving the existing action-bar toggle. Hidden movers return when Layout Mode reopens; their elements and saved positions never change. The mover tooltip names the actual overlap modifier (Alt + scroll by default).

The third batch adds the fading toolbar and corner-aligned sides. The toolbar preference is account-wide and off by default; Layout Mode reads it only while it is open. Corner sides reuse the existing `side` field, so no element gains a field and reload resolves nothing new. Remaining L1 covers cursor lighting and snap targets; L2 covers point pairs, sideways offsets and independent match targets. Each of those needs a per-frame update or a new element field that every reload resolves, so they wait for a design with no reload cost. Together with the appearance/profile follow-ups in `KstyleUI_Options/README.md`, fitting gaps exceed a 600-line implementation batch; this PR ships height matching, match adjustments, grid brightness and interaction controls first. No existing place, font, scale or opacity changes by default. Both matches preserve an element's saved fallback size. When both matches conflict with a locked aspect ratio, width wins. Protected changes reuse `Combat.Queue`; no new event, ticker or per-frame path was added.

Round 1 builds the remaining L1 and L2 rows with one optional `link` record per element ({ point, target, x, y, width, height, snap }), validated like every field and kept out of the shared field list, so an element without one resolves nothing new on reload and a drag preview adds a 9-instruction check. A point pair joins any of nine points on the element to any of nine on its target, plus the X and Y offsets; dragging moves those offsets. Match width of and Match height of take a size from any live element, attached or not, and follow it through `RefreshLinks`, which skips an element already being applied so a match cycle settles. Snap is read when a drag starts: Never skips snapping, Always snaps even with Snap off, Only to an element snaps to its edges alone without the grid. The grid light brightens lines within two steps of the pointer inside the drag's existing OnUpdate and restores them when the drag ends; it is off by default.

Forever API proof is pinned to `9dc84f0d3bbae1768ac3405b3716000bd93eda06`: `Blizzard_APIDocumentationGenerated/InputDocumentation.lua` declares `IsAltKeyDown`, `IsControlKeyDown`, `IsShiftKeyDown`; the shared modifier reader guards availability and secrecy. `SimpleScriptRegionAPIDocumentation.lua` declares size getters and `SimpleScriptRegionResizingAPIDocumentation.lua` declares setters; the existing frame measurement path rejects secret/invalid dimensions before matching. `SimpleRegionAPIDocumentation.lua` and `SimpleTextureBaseAPIDocumentation.lua` prove alpha/vertex colour setters used by the existing grid painter. New geometry fields use Layout's existing validation, sparse saved records, history and combat queue.

Verification: `test-core-parity-round1`, `test-core-parity-round1-review` (the review's probes, switched on), `test-core-parity-third`, `test-core-parity`, `test-layout-links`, the existing Layout tests, and `test-perf-path-budgets` under PUC Lua 5.1. Scene `parity_core` accepts `RENDER_CORE_PAGE=layout`, `links`, `mode`, `toolbar`, `points` or `palette`, `RENDER_CORE_SIDE` for the target frame's side, and `RENDER_CORE_LIGHT=1` with `mode` for the grid light mid-drag; use the four requested screen sizes with strict guards and a real backdrop. Evidence stays outside the repository.

[Session]: https://github.com/EllesmereGaming/EllesmereUI/blob/8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5/EUI_UnlockMode_Session.lua
[Movers]: https://github.com/EllesmereGaming/EllesmereUI/blob/8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5/EUI_UnlockMode_Movers.lua
[Unlock tools]: https://github.com/EllesmereGaming/EllesmereUI/blob/8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5/EUI_UnlockMode_Tools.lua
[Unlock filter]: https://github.com/EllesmereGaming/EllesmereUI/blob/8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5/EUI_UnlockMode_Filter.lua
[Point picker]: https://github.com/EllesmereGaming/EllesmereUI/blob/8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5/EUI_UnlockMode_PointPicker.lua
[General source]: https://github.com/EllesmereGaming/EllesmereUI/blob/8abfcbf6afa4129369cdc9fb5e03e96d1fdd94e5/EllesmereUIOptions/EUI__General_Options.lua
[v9.2.5]: https://www.curseforge.com/wow/addons/ellesmereui/files/8961439

`KstyleUI.Layout` places every visible KstyleUI element, stores where the player puts it, and runs Layout Mode. The spec's [Layout Mode](../../docs/superpowers/specs/2026-11-07-kstyleui-design.md#layout-mode) and [Customisation and resizing](../../docs/superpowers/specs/2026-11-07-kstyleui-design.md#customisation-and-resizing) sections are binding. `Core/Layout/Layout.xml` loads the files in this order:

| File | What it holds |
| --- | --- |
| `Geometry.lua` | `Layout.Geometry`: pure maths for anchors, rects, whole-pixel snapping, guides, resizing and rescaling |
| `History.lua` | `Layout.History`: the undo and redo stacks |
| `Rules.lua` | `Layout.Rules`: the shown rules, as Lua tests and as state-driver macro options; `HiddenDriver(rule)` gives the inverse options, which show a stand-in exactly while the rule hides its element (nil for `always` and `mouseover`), as the player frame's [clickable place](../../KstyleUI_UnitFrames/README.md#clickable-while-hidden) does |
| `Watch.lua` | `Layout.Watch`: what the shown rules and opacities read from the game (combat, a target, the group, a mount and the pointer), the events and hover poll that keep it current while a running element needs them, and the mouseover hooks. `Layout.lua` binds it to its registry and appliers at load (`Watch.Bind`) |
| `Layout.lua` | The registry, per-profile settings, applying (geometry, secure drivers, visibility and opacity), sessions, undo, and Layout Mode's own settings page |
| `Mode.lua` | `Layout.Mode`: Layout Mode's screen: plates, handles, guides, the grid, the story slot's outline, the keyboard and the toolbar. The story slot's label and hint stand on their own glass card at its top; the card hides while a mover plate covers any of it, so a plate's label is never written over and the guidance never hides half under a plate. |
| `Calm.lua` | `Layout.Calm`: the combat calm, which rests the idle lines at 30%, the readout card at a legible 65%, dims the cards you read to 75% and the story card (tracker and guide) only to 90% in combat |
| `Dock.lua` | `Layout.Dock`: the docks one element offers another ([below](#docks)) |
| `Rest.lua` | `Layout.Rest`: the Medallions leave-combat dim of the secondary unit frames, and the clean screen at rest ([below](#the-clean-screen-at-rest)); a frame in both (the pet, with its panel on) takes the lower level, and with every default no key is in both, so `Rest.Level` is unchanged (`test-layout-rest-pet.lua`) |

Tests: `Tools/regression/test-layout.lua` (maths, snapping, resize clamping, history, shown rules), `test-layout-service.lua` (the registry against the stubs), `test-layout-scale-round-trip.lua` (a scale away from 1 and back keeps an element's pixels and place), `test-layout-hover.lua` (the mouseover rule over content Layout cannot hook), `test-layout-rule-events.lua` (a step trace of the rule events, the hover poll and the frames each callback reads, through enable, disable, a profile switch, Layout Mode and combat), `test-layout-mode.lua` (the screen, driven like a player), `test-layout-calm.lua` (the combat calm) and `test-layout-rest.lua` (the clean screen at rest).

## The clean screen at rest

Elements > Clean screen at rest (section `Rest`): **Fade panels at rest** (on), **Rest opacity** (35%) and one switch per panel, all on but Pet frame: Action bars (every bar, the consumables bar, and the Medallions slab and hub through `Rest.Follow`, and the hub on its own `actionbars.crest` element while bars 1 and 2 are split, when `Rest.Unfollow` takes it off bar 1's followers and gives it back full alpha, and `Rest.Regather` takes the newly live element into a rest already under way), Player frame (`unitframes.player`, `unitframes.resource`), Pet frame (`unitframes.pet`; the one panel off by default, which the Birg layout turns on so its pet medallion rests with the player's line; while it is off the clean screen never refreshes the pet, so every tween is the one it was before the panel existed and the pet keeps only the leave-combat dim's own fall and rise; switched off at rest it eases the pet back once, switched off while the HUD is awake it lets the pet go at once, so the next rest starts no tween on it, and switched on it gathers the pet again when Unit Frames switches the pet frame on or off while the panels rest, through a `LayoutChanged` listener registered only while the panel is on with Fade panels at rest on, so with every default the clean screen has no `LayoutChanged` listener), Data strip (the strips, menus, bags and the experience, reputation and honour lines) and Cooldowns (KstyleUI's own cooldown rows and custom tracker; rows the game draws itself, such as tracked buffs on the Blizzard reskin path, are not Layout holders and stay as they are). `Rest.PANELS` lists the keys. The minimap drawer has no row and is exempt: with Minimap > Buttons only on hover (on by default) its buttons already show only while pointed at, through the minimap's own hover fade. Resetting the Elements page restores these settings.

[docs/statecharts/rest-fade.md](../../docs/statecharts/rest-fade.md) charts it.

- **Nothing needs the panels** when the player is out of combat (`InCombatLockdown`), has no target (`UnitExists`), casts or channels nothing (`UnitCastingInfo`, `UnitChannelInfo`), is not dead or a ghost (`UnitIsDeadOrGhost`), the action bar grid is closed (`ACTIONBAR_SHOWGRID`, `ACTIONBAR_HIDEGRID`), Layout Mode is closed, and the main power is full or empty (`UnitPower` and `UnitPowerMax`, read when plain; a secret power counts as not full, and an empty power that refills sends an update within the wait). An API the client lacks counts as that condition being absent.
- **Health is judged by silence**, because Forever keeps it secret (`UnitHealth`, `UnitHealthPercent` and `UnitHealthMissing` have `SecretReturns`). Entering the world, a login or a reload (`PLAYER_ENTERING_WORLD`), `UNIT_HEALTH`, `UNIT_MAXHEALTH` and an instant cast (`UNIT_SPELLCAST_SUCCEEDED`, which has no `START`) wake the panels and restart the wait. Out of combat, health moves until it is full, so the panels rest three seconds after the last change; a reload at low health stays up while it climbs.
- **Event-driven.** One owner, `RestFade`: `PLAYER_REGEN_DISABLED` and `ENABLED`, `PLAYER_ENTERING_WORLD` and the grid events while the switch is on; the target, cast, health and power events only while out of combat. The wait is one `C_Timer.After`: changes during it only move its end (`GetTime`), and nothing is scheduled while something needs the panels. No ticker or `OnUpdate` runs except the tween itself (`Motion.Tween` through `Layout.RefreshAlpha`, the `fade` curve). Opening Layout Mode wakes the panels and closing it starts the wait again (`Layout.Enter` and its close call `Rest.Listen`).
- **Hover.** When the panels come to rest, `OnEnter` and `OnLeave` are hooked once per frame, three levels deep, on each shown, live element of a resting panel and on its followers, and only on frames KstyleUI made (unnamed, or named `KstyleUI...`), never on another addon's. A hook the client refuses is asked for again at the next rest. A pointer already over a panel when the rest begins keeps that panel up. A hover lights its own panel only; leaving every frame of the panel lets it rest again. An element registered while the panels rest stays up until the next rest.
- **Alpha only, never hide.** `Layout.ApplyAlpha` multiplies `Rest.Level(key)` in only for elements that joined the rest: the player kept them at full alpha with no mouseover rule, their alpha is the one Layout last wrote (so a fade another owner set is left alone), and, for a bar, Action bars > Fade until hovered is off. A follower checks the same. The followers of an element whose module is off are left as they are, and take the panel's level at once when the module starts. A module that owns a panel's element and starts while the panels rest joins the rest at once, as it would have had it stayed on: only its own elements and their followers take the rest level, so a fade already under way on another panel runs on. Nothing is shown, hidden, moved or resized, and alpha on a protected holder is allowed in combat.
- **Off restores today.** With the switch off nothing listens, no alpha is written, and the hooks already installed do nothing.

## Registering an element

```lua
KstyleUI.Layout.Register(frame, key, defaultPosition, opts)
```

- `frame`: the KstyleUI frame to place. Never a Blizzard frame.
- `key`: a unique name of 1 to 64 characters, such as `"UnitFrames.Player"`. Saved positions use it, so never rename a key.
- `defaultPosition = { anchor, x, y }`: one of the nine anchors (`TOPLEFT`, `TOP`, `TOPRIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOMLEFT`, `BOTTOM`, `BOTTOMRIGHT`) and offsets in root units. The frame's anchor point sits at the same anchor of `KstyleUI_Root`.
- `opts`, all optional:

| Option | Meaning |
| --- | --- |
| `label` | The name on the mover plate and in the settings window. Default: the key. |
| `module` | The module that owns the element, such as `"UnitFrames"`. Layout never shows a frame of a module that is not running, and gives the frame to `Widgets.ModuleRoot`, so the widget kit skips its restyle while the module is off. |
| `resizable` | Layout owns the frame's width and height. Default size: the frame's size when it registers. |
| `minWidth`, `maxWidth`, `minHeight`, `maxHeight` | Size limits in the frame's own units. Defaults 8 and 4096. |
| `aspect` | `true` keeps the default proportions; a number is width over height. Only with `resizable`. |
| `scalable` | Layout owns the frame's scale, from 0.5 to 2. Default: the frame's scale when it registers. |
| `defaultPosition` | A function returning `{ anchor, x, y }`, or nil to keep the registered position. Layout calls it when resolving defaults, including display/aspect changes; saved player positions and scale still take precedence. |
| `plate` | `false` draws no mover plate, for a frame that moves itself in Layout Mode, such as the Layout toolbar. |
| `window` | `true` for a core window the player needs to get back to: the settings window, the dialog host, the Layout Mode toolbar and the first-run setup. The settings window shows no Shown row for it, and its opacity sliders stop at 25%. |
| `fields` | The settings that apply, as a list of `shown`, `anchor`, `x`, `y`, `width`, `height`, `scale`, `alphaCombat`, `alphaIdle`, `strata`, `attachTo`, `side`, `offset`, `matchWidth`, `matchHeight`, `extraWidth` and `extraHeight`. The settings window builds only those rows; `attachTo` includes the companion link controls. For a proxy element, such as the nameplate size sample (`{ "width", "height" }`) or the tooltip anchor (`{ "anchor", "x", "y", "scale" }`). Default: every field. |

`Register` raises an error for a bad argument. Registering a key again updates its frame, default and options. `Widgets.Place(frame, key, position, opts)` positions a frame and registers it in one call.

### What Layout owns

Layout owns the registered frame's anchor, and its size, scale, strata, visibility and alpha where the element's settings ask for them:

- Position: always. Layout clears the frame's points and sets one point on `KstyleUI_Root`.
- Size: only for a `resizable` element. Scale: only for a `scalable` element.
- Strata: once the player picks one other than the frame's own.
- Alpha: once the player picks an opacity other than 100% or the mouseover rule.
- Visibility: for any rule other than `always`.

A module that fades or shows and hides its own frame, such as a cast bar, a unit frame with `RegisterUnitWatch` or a range fade with `SetAlphaFromBoolean`, registers a holder frame and fades or toggles a child, so Layout and the module never fight over one frame.

A registered frame with a `Restyle` method, such as a kit panel, restyles itself on a theme or scale change and may reset its own size for a moment. For a `resizable` or `scalable` element, Layout then places the frame again with its own size, scale and place, and places the elements linked to it again. So a follower that matches its width takes the restored width, not the size the restyle gave the frame for a moment. Layout skips this while the element's module is off: registered with `Modules` and not running. It also skips placing an element linked to another, and snapping the size a frame's owner gives it, while that element's module is off. So a theme change makes no geometry call on the panels of a module that is off, nor on one of its elements attached to a panel the theme change resizes. The module's start places all of its elements again (`ModuleChanged`), so they come back with Layout's geometry. An element its running module took off screen with `SetLive(false)` is still placed, as it still follows its shown rule. So is the settings window: its module, `Options`, never registers with `Modules`, so it never counts as off. `test-layout-service.lua` and `test-layout-theme-module-off.lua` cover it, and `test-options-rows-minimum.lua` fails if the settings window stops following Layout.

Layout places no element of a module that is off. `ApplyGeometry` checks the module before it sets the frame's scale, size, place or strata. So a full re-apply (`ApplyAll`) after a profile, HUD style, readability or scale change makes no geometry call on that module's frames, and neither does resetting every position or a saved change to one of its elements. `Modules` marks the module off before its `Disable` runs, so work the module's own `Disable` sets off places none of its frames either (`test-modules-stop-own-frames.lua`). The frame keeps the place it last had. Layout still resolves the element's settings and applies its visibility, opacity and hover, so a protected frame's state driver still comes off when its module stops. While the frame lags, each apply records the size `PlaceGeometry` would have given the frame, and `Layout.Rect` reads that record where it would read the frame. So an element that stands clear of it, as bar 4 under Beside the slab stands clear of a saved chat window, follows the chat window's height in the current profile while Chat is off. The size is recorded when the element is applied, not worked out inside `Layout.Rect`: a chat window that matches bar 4's width asks for bar 4's rect, and bar 4's clearance asks for the chat window's, so working it out there never ends. `Layout.Rect`, `Layout.Resolved`, the clamp and a size match take the factor at the element's saved scale. An element whose module sizes its own frame, such as the bag window, keeps that size, at the scale Layout gives it. The module's start applies all of its elements (`ModuleChanged`), so each takes the place the current profile, HUD style, readability and scale give it, the place it would have had if the module had stayed on. Layout writes no opacity on such an element either: a re-apply, an idle opacity change, combat calm, the clean screen and the motion settings leave its alpha as it was. The element records that it missed an opacity, and the module's start applies the element again with that opacity at once, with no fade, so the frame comes back at the alpha it would have had. A switch under a fixed scale fires no `ScaleChanged`, so nothing else re-applies it. The next-frame restyle a scale or HUD style change queues skips the frames of a module that is off, also one that stops before that frame, and keeps them for the module's start. `test-module-off-alpha-motion.lua` covers these. `test-layout-reapply-module-off.lua` covers the bag, bank, chat and copy chat windows and bar 4, and `test-layout-service.lua` a resizable and a fixed-size scalable element.

A Layout Mode drag on an element whose module stops ends there and saves nothing, the way combat ends one. `Mode.Changed` ends the drag without committing once the element is no longer live, so the pointer and the release make no call on the stopped module's frame, and the module's start places it again (`test-layout-mode.lua`).

## Element settings

Every element has these settings, saved per profile in `KstyleUIDB.layouts[profile][key]`. Only the fields that differ from the defaults are saved, with one exception: a place is saved whole. Once any of `anchor`, `x` and `y` differs from the default, all three are saved, so a layout class (`Scale.Aspect()`, whose places can differ) never moves an element the player placed; when all three are back at the default, none is saved and the element follows its class again. Store migration 30 made older partial places whole against the defaults they were saved against.

The defaults themselves are layered: the element's registered position, then the layout class's place (`Setup.Layouts.Aspect`), then, under Medallions, the Medallions place and its place for the class (the 21:9 and 32:9 classes have their own, where the slab is one row); Frames keeps the class's place. A class change (a display change or the arrangement, out of combat) resolves them again and fires `LayoutChanged(key, "scale")` for elements whose resolved geometry changed. Modules already handling `ScaleChanged` can skip that geometry notification.

| Field | Values | Default |
| --- | --- | --- |
| `anchor` | One of the nine anchors | `defaultPosition.anchor` |
| `x`, `y` | Root units from the anchor | `defaultPosition.x` and `.y`, or 0 |
| `attachTo` | Another element's key, or `""` for the saved root position | `""` |
| `side` | `above`, `below`, `left`, `right` centre the other axis; `aboveLeft`, `aboveRight`, `belowLeft`, `belowRight`, `leftTop`, `leftBottom`, `rightTop` and `rightBottom` line up that edge instead | `above` |
| `offset` | Gap from the linked element in root units; negative overlaps | 0 |
| `matchWidth` | Matches the target's visible width across scales, within this element's size limits; resizable elements only | `false` |
| `matchHeight` | Matches the target's visible height across scales, within this element's size limits; resizable elements only | `false` |
| `extraWidth`, `extraHeight` | Root units added to the matched dimension; ignored when that match is off | 0 |
| `width`, `height` | Frame units, within the limits. For an element that is not resizable, the frame's current size, read only | The frame's size |
| `scale` | 0.5 to 2, read only unless `scalable` | The frame's scale |
| `shown` | `always`, `combat`, `noCombat`, `target`, `mouseover`, `never`, `party`, `raid`, `solo`, `noParty`, `noRaid`, `noSolo` | `always` |
| `alphaCombat`, `alphaIdle` | 0 to 1 | 1 |
| `strata` | `BACKGROUND`, `LOW`, `MEDIUM`, `HIGH`, or the frame's own strata | The frame's strata |

`Layout.SHOWN_OPTIONS`, `Layout.STRATA_OPTIONS` and `Layout.ANCHOR_OPTIONS` are `{ { value, label }, ... }` lists for the settings window's dropdowns. `Layout.SCALE_MIN`, `SCALE_MAX` and `SCALE_STEP` give the scale slider.

A saved value that is not allowed, such as from a damaged or hand-edited profile, gives the default and one devlog line.

In the settings window, the rows for `anchor`, `x`, `y`, `strata`, `side`, `offset`, `matchWidth`, `matchHeight`, `extraWidth`, `extraHeight` and the `link` fields (points, attached offsets, match targets and snap) are fine placement rows. They show only while the account's **Show fine placement** switch is on; the fields themselves, and Layout Mode, work the same either way. `KstyleUI_Options/README.md` lists the rows.

### Attaching elements

On an element's Options rows, **Attach to** chooses a target, **Side** chooses one of four sides, centred or lined up at either edge (`Layout.SideOptions()`), **Offset** sets the gap and **Match width** / **Match height** follow its dimensions. **Extra width** and **Extra height** adjust a matched dimension in root units. These rows use the same controls as every other element setting and build when the page opens. An absent link leaves today's layout unchanged; choosing or clearing a link never rewrites `anchor`, `x`, `y` or the element's own saved width and height. A missing target, a module switched off, `SetLive(false)` or `shown = "never"` restores that saved place and size, and the link returns when the target does. Temporary visibility rules leave the attachment in place.

The selected Layout Mode plate describes its link. Dragging or nudging an attached element adjusts the gap along its chosen side; moving or resizing the target updates its dependants, including during a drag preview. Undo, redo, reset, profile changes and combat cancellation include links. Circular links are refused, and circular data imported in a profile uses the root fallback. Protected frames move and resize through `Combat.Queue` after combat. Aspect-locked elements retain their proportions; width matching respects their size limits.

`Layout.CanAttach(key, target)` checks a prospective chain. `Layout.Movement(key, left, bottom, width, height)` returns a gap patch for an active link, or a root-position patch for an unattached element, an unavailable target or a link that only a style preset's default gives (bars 4 and 5 under Two rows on the slab, Three rows of five or Beside the slab), so a deliberate move saves an independent position. A preset link that would close a loop through the links already in force, such as bar 4 to bar 1 and bar 5 to bar 2 while the player has attached bar 1 to bar 5 and bar 2 to bar 4, is left out: that element keeps the preset's anchor, X and Y, and the player's links stand. `Layout.CanAttach` walks saved links only, so without that check the four links recursed through `Layout.Rect` until the stack overflowed. The check runs when the preset link resolves and again for every preset-linked element after each saved change (`Changed`), so a loop the player closes by linking bars 1 and 2 after the preset applied, in either order, also leaves the preset links out, and opening the loop again brings them back. A preset link may give a point link too (`link` with `point`, `target`, `x` and `y`, checked as a saved one is): the element's `point` sits on its target's `target` point, offset by X and Y, instead of on a side. It applies only while the element has no saved link: a saved `attachTo`, `side`, `offset` or `link` wins whole, as a saved anchor already wins over the preset link itself. Birg's Target distance stands this way over the target's disc, its bottom on the target frame's right end lifted by half the disc and a gap, so a moved target frame takes it along. `Layout.CapturePositions` leaves out an element its preset link holds, so a named layout saved and applied again keeps that link rather than the place it stood in when saved. A preset link may also name an element to stay clear of (`clear`, with `clearPad` and `clearGap`): while that element has a saved place of its own and meets the linked place within `clearPad`, the linked element stands `clearGap` plus `clearPad` above its top. A saved window that is itself attached to another element counts too, unless the links and clearances in force from it, saved or given by a preset, lead back to the linked element: then each would be placed from the other, so the check is skipped (it follows at most 32 steps down each path). It follows a clearance only where `Cleared` would: the element names one, has no saved link of its own, and stands over it live or over a window with a saved place. Nothing is saved, so the element still follows its target; a link or place the player saved for it turns this off. Bar 4 under Beside the slab, and under Two rows on the slab while it is wider than bar 1, uses it for a saved chat window. `RefreshLinks` places the element again whenever the window it stands clear of is applied or changes size, as it does for its target, so the drawn bar rises as soon as the chat window moves or grows. A preset place without a link may name an element to stand over (`clear` with `clearLive`): wherever the two share width within `clearPad` and it stands lower than `clearPad` plus `clearGap` above that element's drawn top, Layout lifts it to that height, whether or not that element has a saved place. `RefreshLinks` places it again whenever that element is applied or changes size, so a chain follows a move at once. Under Two rows on the slab at 21:9 and wider the pet bar stands over a wide bar 4 this way and the stance bar over the pet bar, so both rise with a bar 4 that a saved chat window lifts. A place the player saved for the element, or a link, turns it off. The same loop check guards it: where the links and clearances in force from the element it stands over lead back to it, it keeps its preset place. A saved chat window the player attached to the stance bar closes such a loop through bar 4's clearance of it (chat window, stance bar, pet bar, bar 4, chat window), and so does bar 1 attached to the stance bar (stance bar, pet bar, bar 4, bar 1); following links alone missed both, and `Layout.Rect` recursed until the stack overflowed. Every element pays one field test for it each time it is placed or measured, two Lua instructions per rect in a drag preview. A link without `clear` pays one field test for it, five Lua instructions per placed link in a drag preview, and two more on each link `RefreshLinks` looks at (`test-core-parity-third` holds the preview's budget); the clear check itself runs only for a link that names one. `Layout.Identity()` names the layout that applies now: `profile` under the profile's own layout, or `named:` and the named layout's account-local stamp from `Profiles.LayoutStamp`, which survives a reload, is made new when the layout is deleted or saved again under its name, and is never exported, so a module can tell which layout a saved place belongs to. While `Layouts.SlabSeated` holds for bar 1 or 2 under Medallions, Resolve uses the Medallions default anchor, X and Y for that bar while the slab is joined, without saving them, and the bar ignores a saved attachment to another element until its seat ends. `Layout.Movement` and the drag preview still measure against that attachment, so a drag saves its gap through the attachment and the bar stays where the drag showed it; the change ends that bar's seat. `Layout.Saved(storeKey)` returns a copy of one saved entry as it applies now, with an applied named layout's anchor, X and Y in place of the profile's, and `Layout.Save(storeKey, entry)` writes one back the same way, without undo history: the profile keeps every other field and its own places, so a module restoring a place it saved through `Layout.Saved` never writes under an applied named layout. `Layout.SavedField(key, field, style)` returns what Layout would resolve from saved data for one field of a registered element under a HUD style. It reads the style-prefixed entry for a field that style's preset owns and the plain entry otherwise, then applies the field's check and limits. A nil result means the default applies. Setup's top-bar inset reads the strip through it, so the inset matches the drawn bar. `Layout.SavedScale(key, base)` returns the scale a scalable element at `key` that registers with `base` would resolve to from saved data under the current HUD style, whether or not it has registered: a valid scale saved for the key (style-prefixed where the style's preset places the element), else the preset's scale, else `base`. Group Frames reads it for the party and raid holders while the module is off, so its settings preview and rows snap on the grid the holder will have.

## Functions

| Function | Behaviour |
| --- | --- |
| `Register(frame, key, defaultPosition, opts)` | See above. Applies the saved settings at once, or the defaults before the saved data loads. |
| `Elements() -> { { key, label, module, opts, live }, ... }` | Every element in registration order. `opts` is a copy. `live` is `Live(key)`; the settings window lists only live elements. |
| `Get(key) -> settings` | A copy of the element's settings, or `nil` for an unknown key. |
| `Resolved(key, defaultPosition, opts, width, height, specs) -> settings, default, drawnWidth, drawnHeight, unresolved` | Copies of the settings and default Layout resolves for the element: a registered one's own, or, before anything registers the key, what `Register` with the same position and options and a frame of that size, at scale 1 under `KstyleUI_Root`, would resolve from the saved entries under the style's rules (a Medallions place under the `medallions:` key). The drawn size is the size Layout gives a resizable element's frame: Match width or height (the matched element's size plus Extra width or height, while that element is registered and live), clamped and snapped to the pixel grid, as `PlaceGeometry` applies it; any other element's is its settings' size. While the element's module runs, the matched element is the one Layout matches now. While it does not, or before the element registers, the size is the one Layout would draw with the module running, one axis at a time, as `PlaceGeometry` reads a matched element's placed width or height and never its other axis: `specs(key)`, when given, answers a matched element's `defaultPosition, opts, width, height, live` the way its owner registers it, and Layout resolves that element from its saved entries (or reads it as it stands, if registered) and matches it only while `live`. An element being resolved that is reached again through a chain of links (only an aspect lock couples its two axes) answers its own saved size, so no saved links recurse. A matched element that is not registered and that `specs` does not describe leaves the size it sets unknown, and only on the axis that depends on it: that dimension is `nil` and `unresolved` names the element, so the caller can report it rather than guess. It registers nothing, so a module that is off can read a place or size the player saved, as Unit Frames' cast bar rows do (`test-layout-resolved.lua`). |
| `Set(key, field, value) -> true` or `false, reason` | Checks, stores and applies one field, then fires `LayoutChanged(key)`. `nil` resets the field. Sizes clamp to the limits and an aspect-locked element moves the other size with it. A scale outside 0.5 to 2 clamps. A new anchor keeps the element where it is by converting `x` and `y`. A bad field, a bad value, a secret, an unknown key, or a call before the saved data loads is refused with a reason. |
| `Update(key, values, merge) -> true` or `false, reason` | Several fields as one change. Layout Mode uses it. Consecutive changes with the same `merge` key fold into one undo step. |
| `Reset(key)`, `ResetAll()` | Return elements to their defaults. Each call is one undo step. |
| `Enter() -> boolean` | Opens Layout Mode. Refused in combat and before the saved data loads, with a chat line. |
| `Exit(save)` | Closes Layout Mode. `Exit(false)` restores the layout saved when Layout Mode opened; any other value keeps the changes. |
| `Toggle()`, `IsActive()` | `/kstyle layout` calls `Toggle`. |
| `Undo()`, `Redo()`, `CanUndo()`, `CanRedo()` | The history of one Layout Mode session. Changes made outside Layout Mode are not recorded. |
| `Rect(key) -> left, bottom, width, height` | The element's rect in root units, as applied: the place Layout computes and the frame's live size, so a test that compares a frame with it checks place only. While a Layout Mode preview holds the element, the previewed rect after clamping. |
| `Revision() -> number` | A count that moves whenever Layout applies something that moves an element's rect, Shown rule, idle opacity or membership, the same applies that fire `LayoutApplied`. A measurement of the layout taken at one revision stays true until it moves. |
| `RefreshAlpha(key, duration) -> boolean` | Applies the element's alpha again over `duration` seconds (0 is instant). The combat calm uses it. `false` for an unknown key. |
| `Preview(key, left, bottom, width, height, scale)` | Moves the frame without saving, for drags. |
| `Restore(key)` | Applies the saved settings again, after a preview. |
| `Refresh(key) -> boolean` | Resolves the element's defaults again and applies them, a saved place still winning, then fires `LayoutChanged(key)`. It is for a default that moves with something other than the display, such as the reputation and honour bars under the Medallions dock. Registering the key again would also take the frame's current size as the default, which is snapped to the Interface size of the moment. `false` for an unknown key. |
| `Remeasure(key) -> boolean` | Registers the element again with its own frame, default position and options, so Layout measures the frame afresh and places it, as a new `Register` call would. Setup uses it when Cooldowns or swing attachment, or the Minimap, changes a frame's size. `false` for an unknown key. |
| `RemeasureAfterDefaultSizeChange(key) -> boolean` | `Remeasure`, but when the element is resizable and its default size differs from the size it registered with, `Refresh` lays it out first: the frame takes the size Layout resolves now (a saved size still wins, and combat defers a protected frame's geometry as usual) before it is measured. Leaving Birg in combat needs it: the map holder still has Birg's own size when the Minimap's change is handled at combat's end. `false` for an unknown key. |
| `RootSize() -> width, height` | `KstyleUI_Root`'s size in root units. |
| `Live(key) -> boolean` | True when the element exists, its module, if it names one, is running, and the module has not switched it off with `SetLive`. Layout Mode draws plates only for live elements. |
| `ModuleOff(key) -> boolean` | True when the element exists and names a module that is registered with `Modules` and not running. The clean screen reads it to leave the followers of such an element alone. |
| `SetLive(key, live) -> boolean` | A module switches one of its elements off (`false`) or on (`true`, the default) when the element's own setting changes, such as a unit frame, a cast bar, an action bar or a meter switched off. A change refreshes the element's plate and fires `LayoutChanged(key)`. Returns `false` for an unknown key. |
| `Park(key, parked) -> boolean` | The owner-off state, for an element whose owner switched it off and hid it (QoL's Target distance switched off). A parked element is out of every `Watch` path: its shown rule registers no event, no event refreshes it, the hover poll, the enter and leave hooks (a leave queues no next-frame check) and the mouseover tree walk skip it, `ApplyAlpha` writes no opacity, and Layout never shows it, so a rule turning visible cannot bring it back. Parking stops a running fade. `SetLive(false)` alone keeps its other meaning: an element taken off Layout's screen, as a docked data bar is, still follows its rule. Unparking (`false`) listens again and applies the element at once, so its rule hides it if it should. Park acts on elements Layout shows and hides in Lua; a protected element keeps its state driver. Returns `false` for an unknown key. `test-layout-park.lua`. |
| `Setting(key)` | One of Layout Mode's own settings, checked. |

`LayoutChanged(key)` fires through `KstyleUI.Callbacks` after `Set`, `Update`, `Reset`, `ResetAll`, `Refresh`, undo, redo, a restore on `Exit(false)`, and for every element after `ProfileChanged`. `LayoutApplied` fires once, as the change returns (`Callbacks.Settle`), after Layout applied anything that moves an element's rect, Shown rule, idle opacity or membership, which its module starting or stopping changes as `SetLive` does. That covers every element at load and login, after a scale or profile change, after a setting that moves lifted panels and when the top inset changes, and one element after its own setting, its own resize, a switch on or off, or a move made in combat landing as combat ends. An apply that leaves all of these as they were announces nothing, and so does a drag preview: the settings window closes as Layout Mode opens, and the place lands with the drop. Each of Layout's operations runs as one change (`Callbacks.Change`), so an element and those linked to it announce once however many of them move: a write (`Set`, `Update`, `Reset`, `Save`), `ResetAll`, `SetLive`, `Refresh`, undo, redo and leaving Layout Mode, a whole re-apply, and an element's own resize. A one-element `Restore` and the next-frame restyle re-apply do not: what they apply was already announced, so they move nothing the map draws. `Revision()` moves with each of them, so something that draws the live layout, such as the settings window's screen map, can keep a measurement until it moves and never draws the HUD half applied.

## Docks

`Layout.Dock` lets one module's element sit inside another's without either reading the other's frames or tables. The host offers a dock under its element key; a guest asks for it and decides for itself whether to dock. The damage meter offers its title row (`meters.damage`) and the data strip docks there, holding its own element while it does (`test-rails-meter-docking.lua`). Two queries answer for the Medallions action slab, which no module offers: Core reads Action Bars' saved and applied join for it, as the HUD layouts do.

| Function | Behaviour |
| --- | --- |
| `Dock.Offer(key, host)` | The host registers `host.Anchor()`, which returns the region a guest sits against while the dock is open and `nil` while it is not (the meter: its rate, while the card's cap shows), and `host.Reserve(width)`, which makes room for a guest `width` units wide, or gives the room back for `nil` (the meter: its title). A key has one host, which offers once, when it is built (the damage card does); a second offer would replace the first without giving its room back. |
| `Dock.Anchor(key) -> region` or `nil` | The host's anchor now, or `nil` when nothing offers that key. |
| `Dock.Reserve(key, width)` | Passes the guest's width, or `nil`, to the host. |
| `Dock.Changed(key)` | The host calls it when the dock may have opened, closed or moved (the meter: after each fit and whenever its card shows or hides); Core fires `DockChanged(key)` through `KstyleUI.Callbacks`, and each guest asks again. |
| `Dock.ChangedAll()` | Fires `DockChanged` for every offered key. Layout calls it as Layout Mode opens and closes, so a guest that stays out of its dock in Layout Mode (the data strip) leaves as the plates show and comes back after. |
| `Dock.Hold(key, docked)` | A guest that docks its own element says so with `true`, and with `false` as it leaves. While held, Layout leaves the element's size and place to the guest: applying the element again (at login, after a readability, Interface size or style change, as a module starts, or when an element it links to moves or resizes) sets only its strata. `Preview` does not check the hold: a guest holds only outside Layout Mode, which releases it before a plate can be dragged. After `false`, `Layout.Restore(key)` puts it where Layout would, attachment included (`test-layout-service.lua`). |
| `Dock.AtHome(key) -> boolean` or `nil` | Whether the element stands where its defaults put it: anchor, x, y, width, height, scale and attachment equal, numbers less than half a unit apart (exactly half a unit is away). `nil` for a key Layout does not know. |
| `Dock.AtDefaultPlace(key) -> boolean` or `nil` | Whether the element stands exactly at its default place: anchor, x, y and attachment equal to the defaults, with no slack. The data strip docks into the meter and the threat card pairs beside damage only then (`test-rails-meter-docking.lua`, `test-meters-both.lua`). `nil` for a key Layout does not know. |
| `Dock.SlabOpen() -> boolean` | Whether the Medallions action slab takes the fitted player and target slabs' arms: Medallions, Action Bars on with the crest, bars 1 and 2 joined as applied (a join or split saved in combat counts once it applies), no extra bars in rows or fives, and bars 1 and 2 shown at home (a bar Layout does not know counts as home). Unit Frames asks it and keeps its own frame's `AtHome` check and the arm's drawing (`test-unitframes-slab-arm.lua`). |

## Whole pixels

Layout applies every position and size in whole physical pixels on every screen. For each element it:

1. Computes the element's rect on the root from the anchor and offsets, using the frame's size times its scale against the root.
2. Moves the left and bottom edges to the nearest whole pixel (`Scale.Pixel(1)` root units).
3. Converts back to offsets from the same anchor, divided by the frame's scale, because `SetPoint` offsets are in the frame's own units.

A resizable element's width and height snap so that size times scale is a whole number of pixels. Layout applies everything again on `ScaleChanged`, so a move to another monitor or a new size setting keeps every edge on a pixel. A `ProfileChanged` re-applies the new profile's layout.

An element Layout does not size snaps the same way, from the size its owner asked for rather than the size Layout's last snap left, so a scale edit and its undo, a scale away from 1 and back, or an interface size change and back return it to the same pixels and place. Snapping the last snap again rounded each step once more: the Medallions Crest element at 1280x720 stood 99 pixels wide, 100 after its scale went to 0.5 and back to 1, and with the bars split, a run of 21 edits in the render scene that each ended at its starting scale left it three pixels smaller. The owner's size is, in order:

1. What `Widgets.Size` was asked for, side by side: each side the frame still has at the size the kit gave it keeps the kit's request, so an owner that asks the kit for a size and then sets only the width keeps the asked height. Layout takes the request over with `Widgets.TakeSize`, and the kit forgets it either way. Kept, it went wrong twice: the kit snapped it again at each scale when Layout restyled the element (`Widgets.PlaceAgain`), so at 3840x2160 the crest stood 593 pixels at scale 2 and came back to 297 instead of 296; and a plain `SetSize` that happened to match the kit's size from before a rescale read as the kit's old request, so 158.4 units set at scale 1.3 stood 128 pixels instead of 129.
2. Otherwise, for each side the kit's request does not cover: a side that still has the size Layout's last snap left (`snapWidth`, `snapHeight` on the element) keeps the owner's size that snap came from (`ownWidth`, `ownHeight`), within a thousandth of a pixel, the margin Layout's `OnSizeChanged` hook already allows a size on the grid. An owner that sets only the width at half scale keeps its height: the crest comes back to 99 pixels tall, not the 98 its half-scale 49 would give.
3. Any other side takes the frame's size now: the owner set a new one, and Layout remembers it. A size the owner sets while the element is scaled is the size the element keeps at every other scale.

An element's owner may also set a size Layout's snap already left, which Layout cannot tell apart from its own; both snap to the same pixels at that scale.

## Shown rules and opacity

| Rule | Lua frame | Protected frame |
| --- | --- | --- |
| `always` | Left alone | No state driver |
| `combat` | Shown from `PLAYER_REGEN_DISABLED`, hidden from `PLAYER_REGEN_ENABLED` | `RegisterStateDriver(frame, "visibility", "[combat] show; hide")` |
| `noCombat` | The reverse | `"[combat] hide; show"` |
| `target` | Follows `PLAYER_TARGET_CHANGED` and `UnitExists("target")` | `"[@target,exists] show; hide"` |
| `mouseover` | Shown at alpha 0 until the pointer is over the frame's rect or a hooked child | No state driver; alpha only |
| `never` | Hidden | `"hide"` |
| `party` | Shown only in a party (not a raid) | `"[group:raid] hide; [group:party] show; hide"` |
| `raid` | Shown only in a raid | `"[group:raid] show; hide"` |
| `solo` | Shown only outside a group | `"[group] hide; show"` |
| `noParty` | Shown solo or in a raid | `"[group:raid] show; [group:party] hide; show"` |
| `noRaid` | Shown solo or in a party | `"[group:raid] hide; show"` |
| `noSolo` | Shown in a party or raid | `"[group] show; hide"` |
| `mounted` | Shown only while `IsMounted()`, read on `PLAYER_MOUNT_DISPLAY_CHANGED` | `"[mounted] show; hide"` |
| `noMounted` | The reverse: hidden while mounted | `"[mounted] hide; show"` |
| `combatTarget` | Shown in combat or with a target (both events) | `"[combat] show; [@target,exists] show; hide"` |

- A frame counts as protected when `IsProtected()` is true or secret. Its state driver changes only out of combat; in combat the change waits for `Combat.Queue`. The secure state driver manager shows and hides the frame in combat, so no KstyleUI code makes a protected call there. Each driver is logged to the devlog with what `SecureCmdOptionParse` reads for it.
- Without `RegisterStateDriver`, a protected element keeps its own visibility and the devlog says so.
- On a Lua frame Layout hides a frame the rule hides, and shows it again only if Layout hid it and its module is running. A hooked `OnShow` hides the frame again while the rule says hidden.
- The alpha is `alphaCombat` in combat and `alphaIdle` out of it, faded over `fade`. Alpha changes are allowed on protected frames in combat. The mouseover rule uses alpha 0 until the pointer is over the element, and turns on mouse motion for a frame that has no mouse, so the pointer finds it without blocking clicks.
- The mouseover rule finds the pointer in two ways:
  - Hooks: `OnEnter` and `OnLeave` on the frame and its children, four levels deep, show and hide it at once. Layout hooks the tree again when the rule applies, when the frame shows, and when a hover starts, so a child made since, such as a lazily made icon, joins.
  - A poll: while any element uses the rule, one `C_Timer.NewTicker` reads `IsMouseOver` on each such frame, and on each hooked child under the pointer, every 0.1 s. It finds content that keeps the mouse focus from Layout's hooks: a child made since the last hook pass, or a frame mirrored over the element from outside its tree, such as the Auras host, whose aura buttons Layout never touches. It reads only live elements, skipping one whose module is off or that its module took off screen with `SetLive`, as does the check an `OnLeave` queues for the next frame, and it runs only while a live element uses the rule: turning off the last such element's module, or taking it off screen with `SetLive`, stops it, and turning either back starts it.
- A frame that denies access, as an aura button does while auras are secret (`CanBeAccessedInContext` is false), is never hooked or read; it counts as not under the pointer. A secret `IsMouseOver` counts as under it, so the element stays visible rather than invisible and clickable. Each fallback is logged once.
- Ordinary frames using a group rule listen for `GROUP_ROSTER_UPDATE` and read the same macro conditions through `SecureCmdOptionParse`. Protected frames use only the installed driver; roster changes in combat make no addon Show/Hide calls. An absent `shown` stays `always`, and resetting it removes the saved key.
- Layout listens for `PLAYER_REGEN_DISABLED` and `PLAYER_REGEN_ENABLED` only while Layout Mode is open or an element needs them, for `PLAYER_TARGET_CHANGED` only while an element uses a target rule, and for `PLAYER_MOUNT_DISPLAY_CHANGED` only while a Lua frame uses a mounted rule. Only elements whose module is running count, and only they are refreshed when one of these events fires; an element taken off screen with `SetLive` still counts, since a docked data bar follows its rule. An element its owner parked with `Park` counts for nothing, so switching it off lets its events go. A module that starts again makes Layout listen first, reading the current state, then applies its elements. `Watch.lua` decides both what to listen for and what an event refreshes, from the same test: an element counts while its module is running (`IsRunning`), and for the poll only while it is also live (`IsLive`). Combat starting with Layout Mode open closes it (`LeaveForCombat`, in `Layout.lua`); Watch then marks combat again, because restoring the saved places can start the combat events, which read `InCombatLockdown` before the lockdown begins. A secret or missing `IsMounted` counts as not mounted. Forever proof (`9dc84f0`): `PlayerScriptDocumentation.lua` (`IsMounted`) and `UnitDocumentation.lua` (`PLAYER_MOUNT_DISPLAY_CHANGED`); the `[mounted]` macro condition is the one the action bars' Custom visibility already uses.

## Forever API evidence

The Forever tree at [`9dc84f0`](https://github.com/Gethe/wow-ui-source/tree/9dc84f0d3bbae1768ac3405b3716000bd93eda06) loads this service on camelot in [`Blizzard_RestrictedAddOnEnvironment.toc`](https://github.com/Gethe/wow-ui-source/blob/9dc84f0d3bbae1768ac3405b3716000bd93eda06/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/Blizzard_RestrictedAddOnEnvironment.toc). Its [`SecureStateDriver.lua`](https://github.com/Gethe/wow-ui-source/blob/9dc84f0d3bbae1768ac3405b3716000bd93eda06/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureStateDriver.lua#L26) bridges `RegisterStateDriver` to the attribute driver; `resolveDriver` (line 95) passes the condition string to `SecureCmdOptionParse`, then shows or hides securely. The manager polls every 0.2 seconds and rescans early on `GROUP_ROSTER_UPDATE` (line 196).

Party-only drivers test raid first because `group:party` also matches raids. The native macro parser is not implemented in the published Lua tree. The [`group`, `group:party` and `group:raid` conditions](https://warcraft.wiki.gg/wiki/Macro_conditionals) are documented macro syntax; their interpretation on the live Forever client remains an in-game check. Tests model those conditions and prove that roster transitions in combat use the installed driver, while changing the chosen rule waits for `Combat.Queue`.

## Protected frames and combat

- Position, size, scale, strata and state-driver changes on a protected frame in combat wait for `Combat.Queue`, once per element however many changes arrive.
- `PLAYER_REGEN_DISABLED` fires before lockdown. If Layout Mode is open then, Layout leaves it, restores the layout saved when it opened, and prints a line (Review Focus item 3). Every restore runs before lockdown, so no protected call fires in combat.
- `Enter` refuses to open in combat.

## Sessions and undo

`Enter` copies the active profile's layout. Every change in Layout Mode goes on a history of up to 100 steps. `Exit(false)` writes the copy back. A profile change while Layout Mode is open closes it and keeps the old profile's changes, because they belong to that profile.

## Layout Mode

`/kstyle layout`, `Layout.Toggle()` or the settings window's Layout Mode button opens it out of combat.

| Part | What it does |
| --- | --- |
| Overlay | A frame over `KstyleUI_Root` in the `FULLSCREEN` strata. It takes the keyboard with propagation on, so only the keys below stop at it. The overlay and the grid show and hide at once, with no alpha fade: in game a fade on a whole window left its content half drawn. Plates, Reset, Bind keys and the Grid and Snap switches ignore clicks once Layout Mode ends. |
| Plates | One per element whose `plate` option is not `false` and whose module is running: a chamfered tile over the element on the button grade's body, translucent so the element shows through, with the accent on its edge and the element's name as a caption. The body deepens and the edge brightens under the mouse and when selected. The selected plate shows its anchor, offsets, size and scale. With See-through movers on, names and details share left-aligned tags above or below movers, packed clear of movers, the toolbar and other tags. Readout widths and mover rectangles are cached when the layout changes; selection checks only the old and new tags against the cached rectangles, and dragging repacks once on release. Off restores the centred labels on solid plates. Both plate dimensions are at least 16 units so thin bars can still be grabbed, matching the wheel and guidance hit tests. |
| Handles | The selected resizable element shows eight handles on its corners and edges. A selected element that is scalable and not resizable shows one scale handle on its bottom right corner. |
| Guides | An accent line on each axis while a drag is snapped. With Elements > Mover controls > Clear snap guides (on by default) a line is two units wide at full accent and fades in with the `snap` moment; off restores the one-pixel line at 90% shown at once. A guide is re-placed only when its line moves. |
| Grid | Lines every `gridSize` units from the centre, in the `BACKGROUND` strata, while `grid` is on. The centre lines are the accent. |
| Toolbar | A glass panel in the `FULLSCREEN_DIALOG` strata with the Grid and Snap switches and the Undo, Redo, Reset, Discard and Done buttons. Discard restores the positions from the start of the session. It registers as the element `Layout.Toolbar` (scalable, no plate) and moves by its title bar. With Elements > Fade the toolbar until pointed at, it rests at 25%, shows when pointed at and hides while Shift is held. |
| Story slot | An accent outline under the plates, at the story slot of the layout last applied (the `preset` setting): `Setup.Layouts.Slot(preset)`, the right rail under the map and the aura rows. It shows the slot's label, **Story rail**, and a one-line hint: Apply places the quest tracker beside this space through Edit Mode. The outline takes no mouse. `Mode.Slot()` returns it. |

| Input | Effect |
| --- | --- |
| Press a plate | Selects it. |
| Drag a plate | Moves the element; a frame whose rectangle did not change since the last frame is not re-placed, so a snapped element stays put while the pointer moves inside the snap. With `snap` on, an edge or the centre within `snapDistance` units snaps to another element's edges and centre, the screen's edges and centre, and, with the grid on, the nearest grid line. The release saves the position against the nearest of the nine anchors. |
| Shift while dragging | Locks movement to the first axis the drag moved along, including while snapping. Releasing Shift restores free movement. |
| Drag a handle | Resizes within the limits, keeping the opposite edge, the aspect when it is locked, and whole pixels. The scale handle scales from 0.5 to 2 and keeps the top left corner. |
| Mouse wheel on a plate | Scales a scalable element by 0.05 around its anchor. |
| Alt+mouse wheel on a plate | Cycles the visible plates under the pointer in either direction, raising and selecting the next plate. Alt never scales the element. |
| Right-click a plate | Resets the element. |
| Arrow keys | Nudge the selected element by one physical pixel, or ten with Shift. A run of nudges is one undo step. |
| Ctrl+Z, Ctrl+Y, Ctrl+Shift+Z | Undo, redo, redo. |
| Escape | Cancels a drag, then deselects, then leaves Layout Mode keeping the changes. |

A drag runs one `OnUpdate` on the overlay and removes it on release. It moves the frame with `Layout.Preview` and saves once, on release, as one undo step. Combat, a profile change or leaving Layout Mode cancels a drag and puts the frame back.

## Layout Mode's settings

`Layout` registers its own settings page with `Store.RegisterDefaults("Layout", defaults)` and `Options.Register("Layout", schema)`:

| Key | Default | Row |
| --- | --- | --- |
| `grid` | `false` | toggle |
| `gridSize` | 16 | slider, 4 to 64 in steps of 4 |
| `snap` | `true` | toggle |
| `snapDistance` | 8 | slider, 2 to 24 |
| `showCoordinates` | `false` | toggle, **Show coordinates on every plate**. Off keeps details on the selected plate only; on puts details below each name in its external tag. |
| `calm` | `true` | toggle, **Calm the rails in combat**, under a **Combat** header |
| `canvas` | `"21:9"` | `"21:9"`, `"16:9"` or `"full"` (Options, **HUD width**). On a screen wider than that aspect (21:9 is 12:5, so 2560x1080, 3440x1440 and 3840x1600 are untouched) `Scale` narrows `KstyleUI_Root` to a centred band that wide, an even number of pixels in from each edge, so every element, Layout Mode and the fit cap work on the band; the world, nameplates and Blizzard's frames keep the whole screen. `Scale.Origin()` is the band's left edge in root units, for the frames KstyleUI places from `UIParent` (the RestedXP guide, Apply's Edit Mode positions). |
| `arrangement` | `"centred"` | `"centred"` or `"spread"` (Options, **Ultrawide arrangement**, under HUD width; KSTY-59). It matters only on a screen wider than the HUD width. Centred keeps every element in the centred band. Spread gives `KstyleUI_Root` the whole screen, so every rail element anchored to a side (chat and loot, the map, its aura rows and the story cards, the meters, the readout and the rail bars) goes out to its margin from the screen edge, and the centre cluster, anchored to the centre, stays put. The party, raid and boss frames stay on the centred band's line (the Captain's ruling on KSTY-60 item 6): at their defaults Layout moves them in by `Scale.Band()`, the band's inset, through `Setup.Layouts.Band`, and re-resolves when the band changes. Apply's Edit Mode viewers follow the class and the band. |
| `preset` | `"DPS"` | none. The layout the first-run setup last applied, which Layout Mode outlines the story slot for |

## Why

- Layout stores positions against nine anchors in root units, so one layout fits 16:9, 16:10 and the Mac's 3456x2234 screen alike. An element near the right edge stays near the right edge on a wider screen.
- Layout never moves a Blizzard frame. A Blizzard frame that needs a new place is hidden through `Safe` and replaced by a KstyleUI frame.
- Layout owns only what an element's settings ask for, so an element at its defaults behaves exactly as its module made it.

## Combat calm

`Calm.lua` rests the rails' slow cards in combat, so the eye stays on the centre and the focus cards. It owns no frame's alpha of its own: for a Layout element it gives Layout's alpha a factor, so Layout stays the one writer.

| Value | |
| --- | --- |
| `Calm.IDLE` | The idle lines, which nobody reads mid-pull: `databars.xp`, `databars.rep`, `databars.honor` |
| `Calm.READOUT` | The readout card and its docked menus, which a player glances at mid-pull (frame rate, latency, durability): `databars.strip`, `databars.micro`, `databars.bags` |
| `Calm.READ` | The cards you read mid-pull (raid calls, the map): `chat.main`, `minimap.main` |
| `Calm.CARDS` | Every list, read cards first |
| `Calm.SURFACES` | The guide and quest skins: `ObjectiveTrackerFrame` and `RXPFrame`, while the Skins module runs. They are the story card and rest at `Calm.STORY`, 90%: objective lines over bright scenery were the HUD's hardest read at 75% (round 5, Muse 6e) |
| `Calm.ALPHA` | 0.3, the idle lines' level |
| `Calm.FLOOR` | 0.65, the readout card's level: legible, never a ghost (round 3, Muse #3) |
| `Calm.SOFT` | 0.75, the read cards' and surfaces' level: dimmed so the centre leads, never below 60%, so chat, the map and the quests stay readable |
| `Calm.FALL`, `Calm.RISE`, `Calm.HOVER` | 0.24 s into the calm, 0.6 s out of it, 0.24 s for a hover |
| `Calm.DELAY` | 3 s after combat ends before the cards rise |

- **Focus cards never calm:** party and raid, the boss card, the target sigil and every centre hand (unit frames, cast bars, action bars, cooldowns), the aura rows (`auras.*`), and the damage and threat meters. The damage meter stays readable in a pull.
- **In combat** (`PLAYER_REGEN_DISABLED`), each idle line tweens to 30%, the readout card to 65%, each read card to 75% and the story surfaces to 90% over 0.24 s. **Out of combat** (`PLAYER_REGEN_ENABLED`), the cards wait 3 s, counted on an `OnUpdate` that runs only while it waits, then rise over 0.6 s. A pull during the wait keeps them calm, and the wait starts again when it ends.
- **Hover:** while calm, a `C_Timer.NewTicker` reads `IsMouseOver` on each calmed card every 0.1 s. A card under the pointer rises to 100% and calms again when the pointer leaves. A secret `IsMouseOver` counts as over, and a frame that denies access counts as not over. The ticker stops with the calm.
- **Alpha only:** the calm never changes a size, a point, a scale or a shown rule, so it never touches a protected frame's geometry in combat.
- **One owner per frame:** a Layout element calms only while its own opacity is at the defaults (`shown` is not `mouseover`, `alphaCombat` and `alphaIdle` are 1). A player's own opacity or mouseover rule wins. Layout's `ApplyAlpha` multiplies its alpha by `Calm.Level(key)` and does not restart a fade already heading to the same alpha. A surface outside Layout calms only from 100%. When the calm ends it rises only if its alpha is still what the calm set, so a fade another addon starts in the meantime is left alone.
- **Skins stopping** gives each surface the calm still holds back at 100% at once and forgets it, so the calm's later rise makes no call on Blizzard's tracker, the guide or the quest card (`test-module-off-alpha-motion.lua`).
- **Reduced motion** (`Motion.ReducedMotion()`) makes every calm fade instant; the 3-second wait stays.
- **The setting** `Layout.calm`, on by default. Turned off in combat, the cards rise at once; turned on in combat, they calm. The calm listens for combat only while the setting is on and a slow card is registered or the Skins module runs.
