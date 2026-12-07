# First-run setup

The first-run setup picks a HUD style, a DPS, Tank, Healer or Birg layout (or the Light setup), the modules and addon choices, then applies them and writes a matching Edit Mode layout. `Core/Setup/Setup.lua` holds the choice and Apply; `Core/Setup/Window.lua` holds the window and `Addons.lua` its addon controls; `Bundle.lua` wears and gives back Birg's settings ([The Birg bundle](#the-birg-bundle)). The window has six steps when enabled supported addons are detected, otherwise five. `test-setup`, `test-setup-addons`, `test-setup-summary` and `test-setup-editmode*` drive it.

## Window flow

```mermaid
stateDiagram-v2
    [*] --> LoggedIn
    LoggedIn --> Done : setupSeen already set, or Store not loaded
    LoggedIn --> Delayed : first login on this account
    Delayed --> Done : 2 s later, setupSeen set or window already shown
    Delayed --> Open : 2 s later, Setup.Open(true)
    Done --> Open : /kstyle setup, Setup.Open() with the Store loaded
    Done --> Done : /kstyle setup before the Store loads, refused

    state Open {
        [*] --> Welcome
        Welcome --> HudStyle : Next
        HudStyle --> HudStyle : a Look tab, choice.look
        HudStyle --> HudStyle : a Controls tab, choice.controls
        HudStyle --> HudStyle : an Interface size tab, choice.uiScale
        HudStyle --> HudStyle : the Frames card while Birg is picked, choice.layout back to DPS
        HudStyle --> Layout : Next, role pictures follow the chosen HUD, Birg's stay Medallions
        Layout --> Layout : an arrangement card on a wide screen, choice.arrangement
        Layout --> Layout : the Birg card, choice.layout Birg, step 2 lights Medallions
        Layout --> Layout : the Light card, choice.light, every module pick off
        Layout --> Layout : a role card after Light, the earlier module picks back
        Layout --> Modules : Next, whole-module overlaps start off
        Modules --> YourAddons : Next, enabled supported addons detected
        Modules --> Summary : Next, no enabled supported addons
        YourAddons --> Summary : Next
        Summary --> YourAddons : Back, addons detected
        Summary --> Modules : Back, no addons
        YourAddons --> Modules : Back
        Modules --> Layout : Back
        Layout --> HudStyle : Back
        HudStyle --> Welcome : Back
        state Summary {
            [*] --> NotApplied
            NotApplied --> Applied : Apply, Setup.Apply returned true
            NotApplied --> NotApplied : Apply, Setup.Apply refused
            Applied --> NotApplied : a card, module or addon choice changed
            Applied --> Recovery : Edit Mode refused, every account layout in use, replacement on
            Recovery --> Recovery : a Replace this one pick, or Apply or Try again with no pick
            Recovery --> Applied : Apply or Try again, Edit Mode took the layout
            Recovery --> Applied : replacement turned off, or a retry waits for combat or fails another way
            Recovery --> NotApplied : a card, module or addon choice changed
        }
    }

    Open --> Closing : close button, Esc or Later
    Open --> Closing : Keep my UI on Welcome, Setup.Keep()
    Open --> [*] : Reload, after Apply
    Closing --> Done : Later choice; leave choices alone, ask next login
    Closing --> Done : Apply the default setup (default); first-run close calls Apply
    Closing --> Done : Keep my UI or already applied; save setupSeen
```

| State | What holds | Code |
| --- | --- | --- |
| LoggedIn | `PLAYER_LOGIN` fired once; the handler unregisters itself. | `Setup.lua`, the `PLAYER_LOGIN` handler |
| Delayed | `C_Timer.After(OPEN_DELAY)`, 2 s, so the game's own frames settle first. | same |
| Open | `Setup.Open(first)`: refuses and prints when the Store is not loaded or `Setup.ShowWindow` is missing; otherwise sets `firstRun`, resets the choice with `Setup.NewChoice` (the saved HUD style, DPS, installed modules on unless `Integrations.Detected` finds a whole-module overlap) and calls `Setup.ShowWindow`, which opens on step 1 with only step 1 reachable. DataBars and Meters stay selected: only their overlapping parts yield. | `Setup.Open`, `Setup.NewChoice`, `Setup.ShowWindow` |
| Steps | Next and Back call `Setup.Go` one step on; a step tab calls `Setup.Go(value)` for any step up to the furthest reached. Your addons follows Modules only when the live client list contains enabled supported addons; the strip and final step adjust to five or six steps. Keep my UI shows only on step 1. | `Setup.Go`, `Setup.ShowWindow`, `Refresh` |
| Your addons | Enumerates `C_AddOns.GetNumAddOns` / `GetAddOnInfo`, excluding Blizzard and KstyleUI addons. `GetAddOnEnableState` uses the player's GUID, as Blizzard's AddOnList does; `Integrations.Loaded` is the fallback. Registry skins get Skin it; same-job addons get the existing Options settings, including the Questie tracker choices. Unsupported addons and unavailable skin choices are omitted. Reopening rebuilds the list and reads current choices. Changes remain pending until Apply. | `Integrations.Addons`, `Integrations.AddonRows`, `Setup.NewChoice`, `Addons.lua`; `test-setup-addons` |
| Layout pictures | General > Layout pictures in setup defaults on: the DPS, Tank, Healer and Birg layouts show as rendered pictures, one big one under the cards, or a small one on each card with Big pictures off, in the HUD style chosen on the previous step (Birg's always Medallions). Light has no picture: its drawn diagram shows in the big preview when it is pointed at or picked, or inside its card with Big pictures off. Off restores the hovered footprint diagram and story-rail legend. The picture never applies settings. | `PlaceLayouts`, `BuildLayouts`; `test-setup-polish` |
| Birg | The fourth Layout card, after the three roles (`Layouts.Names()`; `Layouts.Roles()` lists only the roles): a layout with places of its own that belongs to Medallions (`Layouts.StyleFor` answers `medallions`, nil for a role). Its card, big picture and diagram show Medallions whatever step 2 picked, with its own places, accent and story slot (top left). While it is picked, step 2 lights the Medallions card, its hint says picking Frames returns the layout to DPS, and the summary names Medallions; picking Frames there sets `choice.layout` back to DPS. Apply writes Medallions as the HUD style (`choice.hudStyle` keeps its own value), saves no Frames places (under Frames a Birg profile is DPS in every place), turns the threat meter, bars 4 and 5 and the consumables bar off, writes the Edit Mode layout `KstyleUI Birg`, and wears the settings bundle after the Edit Mode write ([below](#the-birg-bundle)). Profiles > New profile from a preset offers Birg too, through the same Apply. | `Layouts.StyleFor`, `StyleOf`, `BuildStyles`, `FitStyles`, `Setup.Apply`; `test-setup-birg`, `test-layout-birg`, `test-setup-bundle` |
| Light | The last Layout card, after Birg. A click sets `choice.light` and turns every module pick off, keeping the earlier picks; a role card brings them back. Apply runs with DPS places, writes `Setup.light`, sets Interface size to 100% with Auto off, splits the slab and frees the crest under Medallions, writes only the picked modules' places and settings, and writes no Edit Mode layout and no personal resource display reset (the Nameplates module it switches on applies its saved display choice, and one it switches off hands the game's earlier value back unless the player changed it in the game since; Restore backup puts the module back, which applies or hands back the same way); while `Setup.light` is on, `EditMode.Write`, `EditMode.Restyle` and the cooldown-row write do nothing, even when queued earlier, and no automatic Edit Mode write is queued, so a Restore backup in the same combat lets none through; restoring a Light backup holds them until it settles, so the size or HUD style it brings back does not restyle Edit Mode. Restore backup undoes it, as it undoes the full setup. | `Setup.PickLight`, `Setup.Apply`, `Restyle`, `BuildLayouts`, `Preview:Draw`; `test-setup-light` |
| Big pictures | General > Big pictures in setup defaults on: with layout pictures on, one large picture of the picked or pointed-at layout takes the diagram's place, and the summary shows the picked one. Where the screen is wider than the HUD width, Centred and Spread cards beside it set `choice.arrangement`, and pointing at one shows its DPS picture, captioned as such. A texture loads only while its step shows; turning Big pictures off or closing clears it. Off restores the small card pictures and Apply ignores an arrangement picked before. | `Preview:Picture`, `PlaceArrangements`, `OnClose`; `test-setup-first-run` |
| Looks | General > One-click Looks defaults on: the HUD style step's Look tabs show the Look the settings match (Your own when they match none) and a click sets `choice.look`. Apply wears only a Look picked while the Looks are on; turning them off hides the row at once. The same Looks sit under the HUD style on the General page, where one click wears them at once. | `Setup.Looks`, `FitStyles`, `Refresh`; `test-setup-first-run` |
| Controls | General > Keyboard or gamepad bars defaults on and Action Bars loaded: under the Look, the HUD style step's Controls tabs show Keyboard or Gamepad when bars 1 and 2 match one (Your own when they match neither), the window grows by the row's height while that step shows and shrinks back at once when the row is turned off there, and a click sets `choice.controls`. Apply writes it after the Look only while the choice is on. The same row sits under the Look on the General page, where a click applies it at once; Keyboard puts every value back. Birg's bundle detaches the slab, which turns both splits off, so each bundle pass wears the set again after it writes, or owes it while Action Bars is off ([The Controls set](#the-controls-set)). | `Setup.Looks.Controls`, `ApplyControls`, `FitStyles`; `Rewear`, `Guarded`, `Await`, `Settle` in `Bundle.lua`; `test-gamepad`, `test-setup-birg-controls` and its `-combat` and `-never` twins |
| Interface size | Always shown under the Controls (or the Look): Pixel perfect while Auto is on, Game's UI scale while Follow the game's UI scale is on, Your own with a size from the slider; the window grows by its row while that step shows, and a click sets `choice.uiScale`. Apply writes it after the controls; an untouched row writes nothing. | `Setup.Looks.Size`, `ApplySize`, `FitStyles`; `test-scale-game` |
| NotApplied, Applied, Recovery | The window's `applied` flag. Apply shows while it is false; Reload and Later while it is true, except in Recovery. Picking a HUD style or layout card or a module toggle calls `Changed`, which clears it; the Apply that follows runs all of `Setup.Apply` again but keeps this run's first **Before setup** backup while it is still the restore point (see below). Recovery is Applied while the last Edit Mode write failed with the writer's full-list refusal (`EditMode.Last().full`) and General > Choose an Edit Mode replacement is on: Replace this one and Apply take Reload and Later's place, a pick keeps `applied`, and Apply, like Try again, calls only `Setup.RetryEditMode`, so the first backup stays the restore point. Any other failure keeps Reload and Later. Recovery ends when Edit Mode takes the layout, when a retry waits for combat or fails another way, or when the replacement setting is turned off, which refreshes the open summary at once; a changed choice clears `applied` as from Applied. The line asking for a reload waits until Reload shows. The summary words a full-list refusal from the current state, as the controls are: Choose Replace this one while the list is full and the replacement is on, Delete one in Edit Mode while it is off, a slot is free once one is, and Try again while the layout list or its limit cannot be read (`FullWhy`, from the one `EditMode.Replacements` read the picker uses). | `Refresh`, `Changed`, `Refused`, the Apply button's `onClick`, the window's `SettingChanged` handler |
| Closing | Close, Escape and Later call `Setup.Closed(applied)`. By default an unapplied first-run close applies the picked setup, as before. General > Closing the setup window > Do nothing, ask again later leaves settings, modules, positions and setupSeen alone, so next login asks again. Keep my UI and an applied setup mark setupSeen. | `OnClose`, `Setup.Closed`, `Setup.MarkSeen` |

`Setup.Apply(picked)` refuses when the Store is not loaded or the layout is unknown. With Profiles > Recovery backups on (default), it first saves a named **Before setup** recovery profile, then writes module switches, layout positions, module settings, the Look, controls, interface size and arrangement you clicked, if any, and the chosen HUD style, queues the Edit Mode write, and marks setup seen. Closing calls Apply in the default **Apply the default setup** mode; the **Do nothing, ask again later** choice does not apply. One setup run, from `Setup.Open` to `Setup.Closed`, saves one backup while that backup stays the restore point: a later Apply in the same run, after a changed choice or from the first-run close, keeps the run's first **Before setup** profile and the Edit Mode layouts saved with it as the restore point, so **Restore backup** returns to the UI from before setup, not to the first Apply's. That Apply saves a fresh backup instead when the first is no longer the restore point for the profile being set up: you switched profile, copied another profile into it, renamed the backup (Restore backup follows the new name, but this check also needs the name the run saved), deleted the backup or replaced it with another profile under its name, or an import or reset saved its own. An Apply pressed in combat decides this when pressed, so its Edit Mode write, queued until combat ends, keeps the first backup's layouts even after the window closes; that write, like Try again's, saves layouts only for the backup that was the restore point when it was pressed, never for one an import or reset made meanwhile. Setup opened again is a new run with its own backup. `test-setup-reapply` checks it. Timer/announcement lanes and named WeakAuras anchors default on and can be switched off in General. With General > Other-addon notices on (default), the Modules step names detected overlapping addons; its feature toggles choose which KstyleUI modules Apply enables, without rewriting another addon's settings.

When all five account Edit Mode layouts are occupied, the summary offers **Replace this one** while General > Choose an Edit Mode replacement is on (default). Off retains the previous full-list refusal. Apply replaces only the chosen account layout; leaving the picker empty preserves every layout and reports the refusal. After that refusal, with the replacement on, the summary keeps the picker and **Apply** in place of Reload and Later (Recovery above); Apply then retries only the Edit Mode write with the pick (`Setup.RetryEditMode`), as Try again does. With Recovery backups on, the previous Edit Mode layouts are included in the setup backup and restored with the profile's **Restore backup** action, queued out of combat; a retry keeps the layouts saved for that backup instead of reading them again, so Restore still brings back a layout deleted to free a slot.

DataBars stays on beside Bartender4 or Dominos. On the profile's first detected overlap, only **Micro menu > Replace Blizzard's** and **Bag bar > Replace Blizzard's** start off; the data strip and XP bars keep running. Meters stays on beside Details: only **Show the damage meter** starts off, leaving threat and swing available. Turning those part switches back on overrides the yield and survives reload; the damage switch remains available beside Details even with role-based meters on. ActionBars posts its bindings notice after the setting change finishes, only while bindings still yield and **Other-addon notices** is on.

Skins and every registry skin default on. Missing values inherit the new defaults without a migration; saved master and per-skin off values remain off. A master off stripped as the old default now inherits on. Questie never disables the entire Skins module: Your addons offers KstyleUI's quest card (recommended), Questie's tracker or both, using the same setting as General > Existing addons. Addon choices apply after the layout preset so the player's menu and meter decisions win. Keep my UI discards pending addon choices too.

Forever proof: `Interface/AddOns/Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua` and `Interface/AddOns/Blizzard_AddOnList/AddonList.lua` at `9dc84f0` prove enumeration, addon information, loaded/enabled state and the current-character GUID argument. No new game global is introduced.

## The Birg bundle

Birg's looks are module settings whose defaults are today's behaviour; `Core/Setup/Bundle.lua` writes Birg's value over each one still at its default and marks it, and gives back only what still holds its mark. `Bundle.ROWS.Birg` lists the 93 rows; the profile's `Bundle` section holds `applied`, `pending`, `suspended` and `marks`, and `controls` while a Controls set is owed ([below](#the-controls-set)). [The settings bundle](../../Core/Setup/README.md#the-settings-bundle) has every rule; `test-setup-bundle`, `test-birg-switch*`, `test-birg-frames*` and `test-birg-inert` drive it.

```mermaid
stateDiagram-v2
    [*] --> Unworn
    Unworn --> Worn : Setup.Apply picks Birg under Medallions, or from Frames out of combat
    Unworn --> Owed : Setup.Apply picks Birg in combat, or its Medallions waits for combat
    Owed --> Worn : combat ends, or the next login or profile change, Birg still wanted
    Owed --> Unworn : combat ends with another layout wanted, given back
    Worn --> Worn : a player change, its row marked false
    Worn --> Worn : login, profile change or Setup.Apply picking Birg again, worn again
    Worn --> Suspended : the HUD style turns to Frames, given back, false marks kept
    Suspended --> Worn : the HUD style turns back to Medallions, rows marked false skipped
    Worn --> Unworn : Setup.Apply picks a role or the Light setup out of combat, given back
    Worn --> Owed : Setup.Apply picks a role or the Light setup in combat
    Suspended --> Unworn : Setup.Apply picks a role or the Light setup, false marks dropped
    Unworn --> Unworn : login, profile or HUD style change with a kept mark's addon loaded, its value given back
```

| State | What holds | Code |
| --- | --- | --- |
| Unworn | `applied`, `pending` and `suspended` are empty: every role, the Light setup and a profile that never picked Birg. Two things can still be unsettled. **A kept mark:** a give-back keeps the mark of a row whose addon did not load (the Chat addon, say; no defaults registered), still holding Birg's value. The next login, profile change or HUD style change with that addon loaded writes the default, if the value is still Birg's, and drops the mark (`Unsettled`, `Bundle.Refresh`); in combat that is owed. A module switched off in Options keeps its defaults, so its values are given back at once. **An owed Controls set** (`controls`): see [below](#the-controls-set). Once settled, `marks` is empty, no bundle key is written, and the bundle's three callbacks (`SettingChanged`, `HudStyleChanged`, `ProfileChanged`) and Setup's login call find nothing to do and return (`test-birg-inert`). Writing `Layout.preset = "Birg"` alone wears nothing: only Setup's own pass (`Bundle.Hold(false)` after Apply's Edit Mode step, `fresh`) wears a bundle afresh. | `Bundle.Wanted`, `Allowed`, `Sync` |
| Worn | `applied` is `Birg`. Each row (in list order) still at its default took Birg's value and a mark holding it; a value the player set, or one already equal to Birg's with no mark (the Light setup's split slab and free crest), is marked `false` and never given back. A player's write to a bundle key marks its row `false`. Login (Setup's `PLAYER_LOGIN` handler), a profile change and a HUD style change wear it again: a release's changed value replaces a value still at its mark, and a mark for a key no longer a row is given back. `BundleChanged` fires once after a pass that wrote; `Bundle.Syncing()` is true while it writes. | `Wear`, `Bundle.Refresh`, the `SettingChanged` handler |
| Suspended | The HUD style left Medallions while the preset is still Birg: the pass gave back every value still at its mark (reverse list order, so the bar fades go before the slab joins), kept the `false` marks and set `suspended`, so Birg under Frames draws DPS and coming back to Medallions does not stamp over the player's choices. A bundle key written meanwhile is marked `false`. | `Revert(saved, true)`, the `HudStyleChanged` handler |
| Owed | A pass waits: `pending` names Birg, or the give-back, while combat locks it (one `Combat.Queue` entry) or while the saved HUD style differs from the live one (a style picked in combat waits for combat to end). `pending` survives a logout, so the next login or profile change finishes it. | `Sync`, `QueueSync` |

Out of combat, leaving Birg for a role or the Light setup gives the bundle back inside Apply's hold (`Bundle.Hold(true, wanted)`), before the new layout's writes, so they land on given-back values. In combat the give-back is owed instead: the new layout's writes (the Light setup's split slab and free crest) land while Birg is still worn and mark their rows `false`, and the give-back that runs when combat ends leaves them as written. Apply also holds Edit Mode from just before that give-back to its own Edit Mode step, so `KstyleUI Birg` stays as Birg left it. Under Frames neither the bundle nor Birg's places apply: Birg is DPS in every place, size, slot and story card.

### The Controls set

Birg's bundle detaches the slab, which turns both bars' split off. Leaving Birg joins the slab, which brings the old split back. So each bundle pass reads the Controls set (Keyboard or Gamepad) just before it writes, and wears it again just after if the pass changed it. A pass that waits for combat reads the set when it runs, so a set picked meanwhile wins.

While Action Bars is off, the bars cannot follow yet, so the set is owed in `controls`. This is separate from the bundle's own state: leave Birg for DPS with Action Bars off, and the bundle is Unworn while `controls` still holds the set.

```mermaid
stateDiagram-v2
    [*] --> NotOwed
    NotOwed --> NotOwed : a pass with Action Bars running, the set worn again
    NotOwed --> ControlsOwed : a pass that wrote, a set in force, Action Bars not running
    ControlsOwed --> ControlsOwed : a set picked meanwhile replaces it, or none if the bars match neither
    ControlsOwed --> ControlsOwed : login or profile change, Action Bars still off, the listener registered again
    ControlsOwed --> NotOwed : Action Bars running, out of combat, the set worn and controls cleared
```

| State | What holds | Code |
| --- | --- | --- |
| NotOwed | `controls` is not saved, and the bundle has no `ModuleChanged` listener. | `Guarded`, `Rewear` |
| ControlsOwed | `controls` holds the set. A `ModuleChanged` listener waits for Action Bars to start; `Bundle.Refresh` (login, profile change) registers it again, or settles at once if Action Bars already runs. A settings change to Action Bars while it is off saves the set the bars then match. | `Await`, `Settle`, the `SettingChanged` handler |

`test-setup-birg-controls` walks these, with `-combat` for the same journeys picked in combat and `-never` for Light and the roles with Birg never picked.

## Edit Mode write

General > Readable setup notes defaults on. Notes use the body face at 11 units, obey the reading floor when the setup window is scaled, and wrap. The module list scrolls when the notes need more room; Off restores the previous small single-line notes. `test-setup-polish` covers the 0.65 scale and both choices.

Setup Apply also queues `nameplateShowSelf = 0` out of combat. Keep my UI does not write it. After setup, only a deliberate change to Nameplates > Personal resource display writes that CVar; login, presets and profile refreshes preserve later choices in Blizzard's settings. `test-personal-resource-display` checks those transitions and combat deferral.

```mermaid
stateDiagram-v2
    [*] --> None
    None --> Waiting : Setup.Apply calls WriteEditMode
    Written --> Waiting : a later Setup.Apply
    Failed --> Waiting : a later Setup.Apply
    None --> None : a Light setup Apply, no write
    Written --> None : a Light setup Apply, no write
    Failed --> None : a Light setup Apply, no write
    Waiting --> None : a Light setup Apply cancels the queued write, no write
    Waiting --> Written : EditMode.Write saved and activated the layout
    Waiting --> Failed : no C_EditMode, layouts or active layout unreadable, every account layout taken, name refused, save or activate failed
    Written --> Waiting : Try again, when notes remain
    Failed --> Waiting : Try again, or Apply in Recovery
```

`WriteEditMode` calls `EditMode.Waiting(name)` and queues `EditMode.Write` with `EditMode.Queue`, which hands it to `ns.Combat.Queue`, so in combat the write waits for combat to end; a write queued before `EditMode.Cancel` ran does nothing. `EditMode.Last().state` is the state above; a Failed result from the full-list refusal also carries `full = true`. The summary's Try again (`Setup.RetryEditMode`) shows when the state is Failed, or Written with notes, such as tracked buffs that did not fit; Open the Cooldown Manager shows beside it for Written with notes. `Setup.EditModeChanged` refreshes the summary after each write. Code: `Core/Setup/Setup.lua` (`WriteEditMode`, `EditModeChanged`), `EditModeWrite.lua` (`EditMode.Waiting`, `EditMode.Queue`, `EditMode.Write`, `Read`, `Target`, `Fail`, `EditMode.Last`), `Window.lua` (`RefreshEditMode`, `Setup.EditModeChanged`).
