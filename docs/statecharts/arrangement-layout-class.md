# Ultrawide arrangement and layout class

`Core/Scale.lua` sizes and places `KstyleUI_Root`, the canvas every HUD element anchors to, and names its layout class. Three Elements settings feed it: Ultrawide arrangement (Centred or Spread), HUD width (21:9, 16:9 or full) and the layout preset. When the class or the Spread band inset changes, `Core/Layout/Layout.lua` moves every element still at its default to the new class's place; a place the player set stays. `test-layout-ultrawide` drives it.

A default place has a third dimension besides the class and the HUD style: the layout preset. The roles share each style's places; a layout with places of its own, Birg, has its own under its style (`OWN.Birg` in `Core/Setup/Layouts.lua`, one table for 16:9, 21:9 and 32:9 in which only the action and consumables bars differ from 21:9), and its Auto aims for the step nearest 15/16 rather than 1 (`Layouts.AutoTarget`). Under Frames Birg resolves as DPS in every class. `Layout.preset` changing is one more `Request`, so picking Birg or leaving it fits the HUD again and places every element still at its default. `test-layout-birg` checks Birg's places on the ten test screens, Centred and Spread.

```mermaid
stateDiagram-v2
    [*] --> Applying : the file loads and calls Apply
    Settled --> Applying : PLAYER_LOGIN calls Apply, even in combat
    Settled --> DisplayPending : display, UI scale, scale CVar or root size event
    DisplayPending --> DisplayPending : more events update the inputs
    DisplayPending --> Requested : next frame reads the final inputs
    Settled --> Requested : a setting calls Request(reason)
    Requested --> ResizePending : resize, option on, out of combat
    ResizePending --> ResizePending : another resize restarts 120 ms wait
    ResizePending --> Requested : last resize was 120 ms ago
    state combat <<choice>>
    Requested --> combat
    combat --> Applying : out of combat
    combat --> Waiting : in combat, nothing waiting yet
    Waiting --> Waiting : another Request in combat, dropped
    Waiting --> Applying : combat ends, ApplyWaiting
    state changed <<choice>>
    Applying --> changed
    changed --> Settled : inputs equal the last Apply
    changed --> Rescaled : any input differs
    state newClass <<choice>>
    Rescaled --> newClass : ScaleChanged fired
    newClass --> Settled : same class and band, ApplyAll and Mode Refresh
    newClass --> Relifted : same class and band, Follow the game's UI scale changed
    Relifted --> Settled : resolve the slab-lift group, ApplyAll, notify changed geometry, Mode Refresh
    newClass --> Reclassed : class or band changed
    Reclassed --> Settled : resolve elements, ApplyAll, notify changed geometry, Mode Refresh
```

## States

| State | What holds | Code |
| --- | --- | --- |
| DisplayPending | Display, UI-scale, scale-CVar and root-size events invalidate live scale reads immediately, then share one next-frame request; intermediate sizes never run fitting or layout. In combat they queue the final apply through Combat.Queue. | `RequestDisplay`, `test-scale-resize` |
| Requested | Out of combat `Request` calls `Apply` at once. In combat it sets `state.waiting` once and queues `ApplyWaiting` with `ns.Combat.Queue`; later requests in the same fight are dropped, because the one Apply reads every input fresh. `PLAYER_LOGIN` and the file's last line skip `Request` and call `Apply` even in combat, so a `/reload` in a fight rescales at once. | `Request`, `ApplyWaiting` |
| ResizePending | General > Window resizing offers **Wait for window resizing to stop**, on by default. When enabled, display and root-size events retain the current HUD for 120 ms after the last event, after the next-frame request. Only the latest timer requests an apply; combat still queues protected work. | `Request`, `RequestDisplay`, `test-resize-debounce` |
| Applying | `Apply` reads the physical screen, works out the canvas width (`CanvasWidth`: the screen under Spread; under Centred `BandWidth`, the screen capped at the HUD width's aspect), the band width, and the size: under Auto the scale limit for the preset, style and enabled elements (`Limit`) and the step nearest 1 (15/16 for Birg under Medallions) within it; a chosen size as its own nearest step up to 1.5, with no fit search; while following, the game's scale. It compares eight inputs with the last Apply and returns when none changed. The six latest Auto answers stay in session memory, including in development checkouts; fitting settings clear them before the next search. | `Apply`, `CanvasWidth`, `BandWidth`, `Limit` |
| Rescaled | The root's scale and points are set: centred on the screen when the canvas is narrower than it, else all points on `UIParent`. `state.aspect` is `AspectClass(width, height)` of the canvas: `16:9` below 2.05, `21:9` from 2.05, `32:9` from 2.9. `state.band` is the Spread inset where group and boss frames stay. Then `ScaleChanged` fires. | `Apply`, `AspectClass`, `Scale.Aspect`, `Scale.Band` |
| Reclassed | Layout's `ScaleChanged` handler always runs `ApplyAll`, whose `LayoutApplied` fires once as the scale change returns (the settings window's screen map follows it), and `Mode("Refresh")` when Layout Mode is open. Only when it saw a new class or band does it first run `ResolveAll`, which gives each element `StyleDefault`, the place for this class and HUD style from `Setup.Layouts`, with the player's saved fields on top, then `UpdateEvents`, and afterwards fire `LayoutChanged(key, "scale")` only for elements whose resolved anchor, offsets, size or scale changed. Setup's own `ScaleChanged` handler, on a new class or band, when the raid warnings lane (`EditMode.WarningLane`) changes width, or on the same screen when the root-to-`UIParent` ratio or the root's size moves, calls `Restyle`, which queues `EditMode.Restyle` when the active Edit Mode layout is KstyleUI's. Only a restyle whose cause is a change of the sizing inputs Scale applied (`Scale.Sizing()`: the game's UI Scale, Follow, Auto or the size slider), or the rescale an Extra bars pick causes (`ScaleChanged` carrying `ActionBars`, `extraBarsApplied`), leaves unstamped cooldown viewers where they are, so an arrangement or HUD width change re-places them as before, also after a pick that left the size alone. The restyle runs after the warnings skin has resized its frame, so the warnings anchor Apply owns follows the new width. | `Layout.lua` `ScaleChanged` handler, `ResolveAll`, `StyleDefault`; `Setup.lua` `Restyle` |
| Relifted | With bars 1 and 2 joined in the Medallions slab, the frames' lift clear of them applies from Button size 58.1 while the HUD follows the game's UI scale and only above 59 otherwise (`Layouts.BarLift`), so when Follow the game's UI scale changed with the class and band, Layout's handler resolves the elements `Setup.Layouts.SlabLifts` names again before `ApplyAll`, and fires `LayoutChanged(key, "scale")` for those whose place changed. Setup's handler calls `Restyle` whenever Follow changed, also where the root's scale stays the same, as under Healer at 3840x1600 at Button size 58.5 and a game UI scale of 0.66, so Blizzard's buff bars attached to the frames move with them. The column over the crest rises with the crest whatever Follow says, so the switch leaves it where it is. | `Layout.lua` `ScaleChanged` handler; `Setup.lua` `Restyle`; `test-hud-bar-shapes-cast-clear`, `test-setup-editmode-slab-lift` |

## What calls Request

- `SettingChanged` for `Layout.arrangement`, `Layout.canvas` (HUD width), `Layout.preset`, or any module's setting.
- `HudStyleChanged` (see [hud-style.md](hud-style.md)), `ModuleChanged` and `ProfileChanged` (which first reloads Auto and the size from Appearance).
- `Scale.SetAuto` and `Scale.SetUserScale` when the value changes.
- `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED` and `CVAR_UPDATE` for `uiScale` or `useUiScale`, and the root's `OnSizeChanged`, coalesced into one request on the next frame.

`PLAYER_LOGIN` and the file's last line call `Apply` directly, without the combat wait.
