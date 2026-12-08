# HUD style switch

The HUD style is Medallions (the default) or Frames, saved per profile in the `HudStyle` section. Store migration 45 keeps a pre-45 profile on Frames when it saved Frames or saved no style (Frames was the old default), with its ornaments, card material and samples switch, and writes the Frames look where the profile saved nothing; only Orbs moves to Medallions. Data already migrated by v0.2.12 or later has no trace of Frames, so such a player picks it again; their Frames Layout Mode positions (unprefixed keys) were kept. `Core/HudStyle.lua` owns the switch: it applies the saved style out of combat, holds a change made in combat until combat ends, fires `HudStyleChanged` once per real change, and offers a reload when a listener raised an error. `test-hud-style-gate` drives the live switch both ways and the two pickers; `test-hud-style-switch` covers a pick in combat (a second pick prints nothing more, the switch lands once when combat ends) and the reload prompt's offer; no test covers ending combat with the pick undone or the prompt's Later and Reload now.

```mermaid
stateDiagram-v2
    [*] --> Unapplied
    Unapplied --> Applied : first Apply() takes Saved(), fires nothing
    Applied --> Applied : Apply() with Saved() equal to applied
    Applied --> Queued : Apply() in combat lockdown
    Queued --> Queued : Apply() again in combat, ignored
    Queued --> Applied : combat ends, Saved() is back to applied
    Queued --> Switching : combat ends, Saved() differs
    Applied --> Switching : Apply() out of combat, Saved() differs
    Switching --> Applied : HudStyleChanged fired, no listener raised
    Switching --> ReloadOffered : ErrorCount() rose during the fire
    ReloadOffered --> Applied : Later
    ReloadOffered --> [*] : Reload now
```

## States

| State | What holds | Code |
| --- | --- | --- |
| Unapplied | `applied` is nil, so `HudStyle.Current()` returns `HudStyle.Saved()`: the profile's style when the Store is loaded and the value is a known, non-secret style, else `medallions`. | `HudStyle.Saved`, `HudStyle.Current` |
| Applied | `applied` is the style every module draws; `Current()` returns it. | `Apply` (local) |
| Queued | `queued` is true. The player was told "Your HUD style changes when combat ends." and one function waits in `ns.Combat.Queue`. `Current()` still returns the old style, so modules keep drawing it while `Saved()` already holds the new one. | `Apply`, `Combat.Queue` (`Core/Combat.lua`) |
| Switching | When the player picked the style (General > HUD style or `Setup.Apply`, not a login or profile switch), `Look` first rewrites the settings whose Frames look differs (`HudStyle.FRAMES_LOOK`): picking Frames writes the Frames value over any still at its default and records it in `HudStyle.look`, and picking Medallions puts the default back only where it wrote and the value is still the Frames value, so a value the player set survives a round trip. At login and on a profile change `Look` runs for the current style too, so a module loaded after Frames was chosen gets the look. Then `applied` is the new style. `ns.Callbacks.Fire("HudStyleChanged", style)` runs each listener through `ns.Call`, so a listener that raises is counted, not propagated. | `Apply`, `Look`, `Callbacks.Fire` (`Core/Callbacks.lua`), `ns.ErrorCount` (`Core/Init.lua`) |
| ReloadOffered | `Widgets.ReloadPrompt` shows "Your HUD style finishes changing when you reload." with Reload now and Later. Later leaves the new style applied, with the failed module part-way switched until the next reload. | `Widgets.ReloadPrompt` (`Core/Widgets/Dialog.lua`) |

## What calls Apply

- `ADDON_LOADED` for KstyleUI once the Store is loaded; the handler unregisters itself.
- `SettingChanged` for the `HudStyle` section: General > HUD style in the settings window, and `Setup.Apply`, which writes `HudStyle.style` through `Options.Write` with its `applying` flag set.
- `ProfileChanged`.

`Combat.Queue` flushes on `PLAYER_REGEN_ENABLED`; the queued function clears `queued` and calls `Apply` again, so a player who switches twice in one fight gets one change, or none when the second pick undoes the first.

## Who listens to HudStyleChanged

| Listener | What it does |
| --- | --- |
| `Core/Setup/Bundle.lua` | `Sync`: while the preset is Birg, entering Medallions wears its settings bundle again when the profile wore it, owes it or has it suspended, and leaving Medallions gives it back and suspends it, keeping the player's own changes as `false` marks ([The Birg bundle](setup.md#the-birg-bundle)). A style picked in combat changes `HudStyle.Saved()` before `Current()`, so its `SettingChanged` handler marks the pass owed until combat ends. For a role with nothing left to give back, the pass finds nothing to do and writes nothing; with a kept mark whose addon has loaded since, it gives that value back. |
| `Core/Scale.lua` | `Request("the HUD style")`: the scale limit depends on the style. Under Medallions `Layouts.Fits` sizes bars 1 and 2 as the slab's two groups (12 by 1 at every layout class, the slots `Layouts.MEDALLIONS_SLOT` wide) and counts the hub, a square 150 units wide centred on the slots' top edge, as a rect no element may enter except the experience strip, which runs along the slab's lower edge under the hub (the hub draws over it). While split (the slab off, or one of bars 1 and 2 off), the hub's rect sits at the Crest element's default place, the joined gap's centre, and bars 1 and 2 do not count against it: one bar off leaves the other in its joined place, clear of the rect, and with the slab off a bar with the default grid keeps the slot size and its joined place, clear of it, and a bar with its own grid in its default place at Layout scale 1 stays clear of it too, since a wider grid grows away from the crest (`Layouts.ActionBarPlace`) and a narrower one stands within the joined group's width; that default is set for scale 1, so a bar scaled up may reach under the rect. A bar in a place the player saved holds that place's centre, so its own grid may reach under the rect, which the fit does not stop. With Show the crest off no crest is built, so no hub rect is counted, and joined bars close the gap to their own spacing. With the crest Minimal the rect is 90 units wide. See [arrangement-layout-class.md](arrangement-layout-class.md). |
| `Core/Layout/Layout.lua` | `Restyle`: `ResolveAll` (each element's default comes from `StyleDefault` for the new style: Medallions has a table in `Setup/Layouts.lua`, with 21:9 and 32:9 places of its own, and Frames takes the role preset's), `UpdateEvents`, `ApplyAll`, `LayoutChanged` for every element, then `Mode("Refresh")` when Layout Mode is open. |
| `Core/Setup/Setup.lua` | `Apply` writes the picked style, or the layout's own where it has one (`Layouts.StyleFor`: Medallions for Birg); `Restyle`: when `Setup.Apply` is not writing and the active Edit Mode layout is KstyleUI's layout for the current `Layout.preset` (`EditMode.ActiveName()` equals the preset), queues `EditMode.Restyle` to move the viewers and rows KstyleUI placed. |
| `KstyleUI_UnitFrames/Frames.lua` | `OnHudStyleChanged`: the player frame, every restyle, and Blizzard's frames. Entering Medallions with Cast bars on unit frames on moves the player and target casts onto their frames' own bars and takes the two cast elements out of Layout Mode, unless the player moved one or gave it its own shown rule; leaving gives Frames its own cast placement back. `Auras.Apply` releases the old debuff/buff groups and selects tiles born in the new style; restricted auras wait for the gate to open. |
| `KstyleUI_UnitFrames/Fan.lua` (through `Auras.Apply`) | Medallions with Aura layout set to Crest fan and the target's crest-debuff option enables seven clipped native target-aura groups and the overflow counter, and gives the target medallion the complementary `HARMFUL\|!PLAYER` filter. Frames, disabling the option or disabling UnitFrames stops those engines and hides the fan and its mover. The target's original aura filter returns; Rows above frames selects the cached mirrored upward-growing pool instead. Changing Aura layout uses the existing deferred frame restyle. |
| `KstyleUI_Skins/Quests/Quests.lua` | `Replace`: places the quest card again. |
| `KstyleUI_QoL/Feed.lua` | `Restyle`, registered while the loot feed is on. |
| `KstyleUI_GroupFrames/Medallions.lua` | `Frames.Apply`, registered while the group frames run: the party medallions and the raid tiles. |
| `KstyleUI_Nameplates/Medallions.lua` | `Plates.ReadSize` and `Plates.RestyleAll`, registered while the plates run: the badges, brackets and level diamonds; `RestyleAll` then restacks a shown settings preview (`Preview.Restack`), which reads the plates' size itself whenever it draws. |
| `Core/Widgets/Base.lua` | Fires `ThemeChanged` when the switch enters or leaves Medallions, so every module repaints its gilt as steel (or back), cards take or drop the steel material, the forged ornaments show or hide and the minimap turns round or square. |
| `Core/EffectModels.lua` | Leaving Medallions stops every live 3D model. |
| `Core/Vignette.lua` | Listens to the player's health and death only under Medallions; shows or hides the low-health vignette. |
| `Core/Layout/Rest.lua` | Listens to combat only under Medallions; leaving Medallions wakes any resting secondary frame at once. |
| `KstyleUI_ActionBars/Slab.lua` | `OnStyle`: `Slab.Refresh` shows the action slab plate under Medallions while bars 1 and 2 stand on one baseline with the slab switch on, and the crest hub in its gap only while the crest is live. Otherwise it splits them: each shown bar wears the plate its Panel choice names and the hub, while the crest is live, stays on the `actionbars.crest` Layout element, live only while split. Gamepad mode, or both bars off, hides the slab and the hub. `Slab.PlaceSides` then gives every bar its plate: Fits the buttons around the buttons, Free size on the `actionbars.<bar>.panel` element, live in Layout Mode only while Free size is chosen and the bar is shown (not in gamepad mode). A bar has no plate under None, under Backing strip, while its bar is hidden, while it sits on the slab (joined bars 1 and 2, and bars 4 and 5 seated under the Rows presets while all of them stay on Fits the buttons, or while totems hold that slab still in combat), and, for the pet, stance, 4 and 5 bars left on their default, while both main bars are off. It also starts or stops each proc slot's Medallions loop. `Slab.SyncCrest` then starts or stops the crest (see [the crest switch](#the-crest-switch)). Bars 1 and 2 take the slab's one row (`Slab.Shape`) and its slot size (`Slab.Size`, from `Layouts.MedallionsGroup`), and at 16:9 the pet and stance bars its two rows of five, when Layout's `LayoutChanged` lays them out again. |
| `KstyleUI_ActionBars/Totems.lua` | `Totems.Update`, from `Slab.Refresh`: a shaman's totem bar (Spirit Poles) shows on the crest hub under Medallions while the crest is live, stays closed with Show the crest off, and shows as a row at the stance bar's place under Frames, and while it shows it hides Blizzard's `MultiCastActionBarFrame` and the Ghost Wolf stance bar; turning the totem bar off, or losing the crest under Medallions (gamepad mode, both bars off, or the Crest element hidden while split), gives both back, out of combat. Split bars keep the crest, so the totem bar stays on the Crest element and follows its place and scale. A Crest element whose Shown rule can hide it (any rule with a state driver) gives both back too, joined or split, since combat can split the bars and hide the crest. |
| `KstyleUI_ActionBars/SlabTarget.lua` | `SlabTarget.Update`, from `Slab.Refresh`: the target lock's claws and rank gem show on the crest hub under Medallions and hide under Frames, which has none, and with Show the crest off. The kill window is a tracker row, so `SlabTrackers.Update` moves it from the crest's inner rim to a red line under the Frames tracker row. Its target and health events run only while the lock shows or a kill window shows on a visible crest or Frames row, so a hidden crest handles neither, including a split crest its Crest element or combat gate hides; `SlabTrackers` rechecks after each layout and stop, `Slab.Relisten` when the gate or the Crest element shows or hides, and a lock that starts listening again reads the target it missed in place: its kill window burns at once, and its claws close only for a readable target other than the one it last read while listening, told apart by `UnitGUID`, never for one whose identity is secret. |
| `KstyleUI_ActionBars/SlabPopoffs.lua` | The signature pop-offs are crest-only tracker rows: `SlabTrackers.Update` builds and shows them on the crest hub under Medallions and has no Frames row for them, so Frames shows none and a running fold stops with the crest. Their target, focus and roster events run only while a pop-off shows on a visible crest. With Show the crest off its rest callback is unsubscribed (`SlabPopoffs.SetEnabled(false)`). |

## The crest switch

Show the crest (`ActionBars.crest`) decides whether the crest is live under Medallions; Frames ignores it. `Slab.SyncCrest` runs from `OnStyle`, the bars' apply and the setting itself, and moves only when the wanted state differs from the live one.

```mermaid
stateDiagram-v2
    [*] --> Off : login with the crest off, nothing built
    [*] --> On : login with the crest on
    Off --> Waiting : switched on in combat
    Waiting --> Off : switched off again before combat ends
    Waiting --> On : combat ends
    Off --> On : switched on out of combat
    On --> Off : switched off, in or out of combat
```

- Off: no hub, sweeps, texture or animation exists until the first switch-on. The plate, the side plates and the buttons' Medallions dressing stay; the hub keeps only `PLAYER_ENTERING_WORLD` and its button-styling callbacks.
- Leaving Frames with the crest off: `HideHub` updates the totems even when no hub was built, so the Frames totem row closes.
- A profile picked in combat: the action bars' profile handler calls `SyncCrest` at once and queues only the bars' apply.
- Waiting: the setting is saved but nothing builds. `Slab.Refresh` from a loading screen or a bar refresh still lays out only the plate, because it builds the hub only while the crest is live; one `Combat.Queue` entry runs `SyncCrest` again when combat ends.
- Off to On: `SyncCrest` reads `InCombatLockdown` before the first paint, builds or shows the hub, registers its combat and level events (its target event runs only while the crest is visible), and enables the travel button, the effects layer and every crest owner (jewels, hawks, storm, trackers, rings, crown, heat, target lock, Unleashed, pop-offs and the glyph mantle).
- On to Off: at once, even in combat, the hub hides, its loops, particles and sweeps stop, its ambient effect and any hub claim are released, and every crest listener and rest callback stops. Only protected work waits for combat to end: the secure travel button and, for a shaman, the secure totem frames, which are placed over the hub by coordinates; the hub under them holds still and stays shown until then. Until then the hub and the totems fade to alpha 0, `Slab.HubShown` answers false and the totems stop listening; one `Combat.Queue` entry refreshes the slab, which hides the hub and gives it back its rest opacity. The fade cancels a clean-screen tween still easing as combat starts; the clean screen changes nothing else in combat. While the totem frames sit on the hub, a bar refresh, badge sizing or slab hide in combat holds the hub's place, scale and visibility, and the gap's and a shown slab plate's place, for that entry, by choice rather than for an anchor; a plate a split or slab hide takes away fades like the hub, and bars back in line show the joined plate again at once; hidden totems let go of the hub, so it then hides at once. If the hub was built, a reload is offered, because the game cannot free a built frame.

## Crest placement

The Crest page (`Crest.placement`, saved in the `Crest` section) decides where a joined crest sits under Medallions. In the slab is today's crest in the gap between bars 1 and 2. Free to move closes that gap to the bars' own spacing, keeps the joined slab, and stands the crest on the live `actionbars.crest` Layout element, at first centred clear above the slab (and above Two rows on the slab or Three rows of five). Split bars always use the element, whichever is picked. `Layouts.CrestFree` is the one reader; `Slab.Refresh`, `Layouts.ActionBarPlace`, `Layouts.CrestPlace` and the fit all ask it.

```mermaid
stateDiagram-v2
    [*] --> InSlab : default
    InSlab --> Free : Free picked out of combat
    Free --> InSlab : In the slab picked out of combat
    InSlab --> FreeWaiting : Free picked in combat
    Free --> SlabWaiting : In the slab picked in combat
    FreeWaiting --> Free : combat ends
    SlabWaiting --> InSlab : combat ends
```

- Waiting: the setting is saved, but the crest, its secure travel button and the bars hold their places; `Slab.Refresh` holds and queues itself through `Combat.Queue` (`Later`), and the move happens once on `PLAYER_REGEN_ENABLED`. A switch to Free to move keeps a place the player gave the Crest element. A place the split slab kept for the crest (`Slab.KeepCrest`, noted by `CrestShow.Keep`) is replaced through `Combat.Queue` by the player's Free place from before the split, or by the default clear above the slab; only the anchor and X and Y change, and only while Free to move is still the choice and the kept place and its note still stand in the same profile and layout that queued the restore. `CrestShow.Keep` notes one kept place per layout (`Layout.Identity`) and compares the earlier note with the entry as it stood before the split wrote, so a second split keeps the first Free place. A layout activated while the crest is Free to move (`LayoutChanged` with a new identity) restores its own kept place the same way. The scale is the profile's in every layout, so the split's scale is noted once per profile with the player's, which comes back while the split's still stands, in any layout. Layout Mode never opens in combat and closes when combat starts, undoing an unsaved drag, so no drag happens while the travel button is locked.
- Free: bars 1 and 2 close the gap (`Layouts.HubGap`), and the centred column above the slab (the player and target cast bars, the class resource, the four cooldown rows, the swing timer, and combat text under rows of five) lifts together by half the ring and the slab's pad (`Layouts.CrestLift`), and, without upper rows, by bar 1's growth past its default Button size, since the crest rises with bar 1 (`Layouts.BarLift`), so the crest above the slab clears them and the column keeps its own spacing. In combat the column keeps the placement and Button size already drawn until combat ends, when a placement queued in combat applies. The pet and stance bars keep their slab place on 21:9 screens, so the pet frame stays clear of them.
- The rail (`Crest.rail`): On the crest keeps the cooldown rail over the crest, so it follows every crest move. Free to move reparents it to its own `actionbars.rail` element, live while the rail's own switch is on (`Slab.RailFree`), also while an In combat or When it needs you rule hides it, and it then moves alone; the crest moves without it. Engine aura slots sit under its seats and crown, so a move between the crest and its element asked for in combat waits for combat to end, the rail staying where it was with its seats laid. The rail element starts 165 units above the crest's default place.
- What each piece shows (`Crest.show.<piece>`): Always, In combat, When it needs you (in combat or with a target) or Never. Never is the piece's Action Bars switch off, so nothing is built for it; the two stay in step both ways. The rules apply under Medallions only: under Frames, In combat and When it needs you show a piece all the time, and the page says so. A piece an In combat or When it needs you rule hides stays built and laid, hidden, so it can show in combat under the boss restriction, when nothing may be built; no aura engine list or tracker route serves it while it is hidden. The page listens for `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED` and `PLAYER_TARGET_CHANGED` only while some piece uses In combat or When it needs you, reads both afresh when it starts listening, and refreshes only the owner of each piece whose visibility changed.
- Centrepiece size (`Crest.centrepiece`, 0.6 to 1.3) scales the power orb about the crest's centre; the ring keeps its size.

## Crest look

Show the crest on the Crest page (`Crest.look`) picks Full, Light, Minimal or Off. Off is [the crest switch](#the-crest-switch) off (`ActionBars.crest` false): `Crest.lua` keeps the two in step both ways and again on enable and profile change, and `Layouts.CrestLook`, the one reader, gives Off whenever the switch is off.

```mermaid
stateDiagram-v2
    [*] --> Full : default
    Full --> Minimal : Minimal picked
    Minimal --> Full : Full picked
    Full --> Off : Off picked, or Show the crest switched off
    Minimal --> Off : Off picked, or Show the crest switched off
    Off --> Full : Full picked, or Show the crest switched on
    Off --> Minimal : Minimal picked
    Full --> Light : Light picked
    Light --> Full : Full picked
    Light --> Minimal : Minimal picked
    Minimal --> Light : Light picked
    Light --> Off : Off picked, or Show the crest switched off
    Off --> Light : Light picked
```

- Minimal: the crest, with its pieces and a rail on the crest, draws at 0.6 (`Layouts.CREST_MINIMAL`); the joined gap narrows from 158 to 98 units and the Crest element to the same side (`Layouts.CrestSide`), so bars 1 and 2 and the experience and data strips move in. Free to move still closes the gap and lifts the column as for a full crest (`Layouts.CrestLift`), since a lift sized to the smaller ring puts the swing timer on the pet frame at 1280x720. The fit counts a ring 90 units wide.
- Light: the crest at Minimal's size and gap (`Layouts.CrestCompact`), flat: every crest piece but the power readout hidden through `ns.crestHidden` with no switch rewritten, the hub's own art and moments off (`Slab.Flat`), a thin dark disc in a class-colour ring with the centre number (`SlabPower.lua`) and the class's readouts (`SlabLight.lua`). Leaving Light shows every piece its switch and rule allow again.
- Off: joined bars close the gap to their own spacing, as Free to move does, and the fit counts no hub rect. Split bars keep their places. The player and target slabs drop the arms that dock them under the ring (the unit frames' `Slab.Dock`).
- In combat: `Slab.lua` holds the scale it drew, so the crest, its element and the secure travel button over it keep their size until combat ends, and the bars' restyle waits for combat as for any lift setting. Off picked in combat follows the crest switch's On to Off. `Slab.Flat` holds the flat look the same way (`Slab.SyncFlat` reads it again only outside combat), and the Crest page recomputes the hidden pieces through `Combat.Queue`, so Light, or Full from Light, picked in combat, directly or through a profile change, changes nothing until combat ends.

## A layout with a style of its own (Birg)

Birg is a layout preset, not a third style: `HudStyle.Current()` still answers `medallions` or `frames`, so no style branch changes meaning. `Setup.Layouts.StyleFor("Birg")` is `medallions`, so setup's Apply (and Profiles > New profile from a preset) writes Medallions for Birg whatever the HUD style step picked, through the same `SettingChanged` path as any pick, and a pick in combat waits for combat to end. Under Frames, picked on General afterwards or saved in a Birg profile, Birg's place resolver answers nothing: every element takes DPS's Frames place, size, slot and story card, Auto takes DPS's size, and a worn settings bundle is given back and suspended. Switching back to Medallions wears the bundle again and Birg's places return. `test-birg-frames` and its two journey files hold Birg under Frames to DPS, part by part, and every order of picking Birg, DPS, Frames and Medallions to the same `HudStyle.FRAMES_LOOK` marks as the journey without Birg; no bundle key is a `FRAMES_LOOK` key.

## Medallions in the module listeners

The style switch itself has no Medallions state: `HudStyle.Valid` accepts the value and `HudStyle.Current()` answers `"medallions"`. Medallions places the unit slabs 14 units above the action slab, except that the player and target slabs stand higher where bars 1 and 2, joined at a Button size above 59, or from 58.1 while the HUD follows the game's UI scale, come within a unit of the cast bars' reserve under them ([Action Bars](../../KstyleUI_ActionBars/README.md)), with one row of twelve action sockets on each side of the crest hub. The unit frames use Medallions slabs and debuff underlines; Frames uses its own creation paths.

## Aura tile pools

`Auras.Apply` disables both old aura groups, which releases their assigned frames, and disables and hides their container. It creates a destination-style container through the same `Dress` path used at login, or reactivates that style's existing pool. Pools never change style, so switching repeatedly stays bounded and never converts regions in place. `test-unitframes-aura-style-switch` compares switched debuff and buff trees against fresh controls, including texture colours, layers, sublevels and frame levels, and keeps overlapping dispel tint below the icon.

```mermaid
stateDiagram-v2
    [*] --> ActivePool
    ActivePool --> Rebuilding : HUD style differs, auras readable
    ActivePool --> Waiting : HUD style differs, auras restricted
    Waiting --> Rebuilding : aura gate opens, style still differs
    Waiting --> ActivePool : aura gate opens, original style restored
    Rebuilding --> ActivePool : release old groups, select or create destination pool
```

The data bar follows this switch: picking Frames chooses the top placement while it is still the default Docked (`HudStyle.FRAMES_LOOK`), and Frames uses its top placement, with the micro menu docked while `strip.menus` is on and returned to its standalone hover slot while off. Medallions docks the readouts beneath the action slab, sharing the XP caption font and baseline, and returns the menu to its hover slot; the explicit Rail placement retains the rail. The bar remains movable through Layout Mode. Only a bar at its default top position reserves the shared top inset; moving it, hiding it or switching to Medallions releases that space. `test-databars-top` covers the inset, saved positions and overlap guard across both styles and all layouts.
