# Core services reference

The core addon's service files in `Core/` carry no comments beyond their first line, so their contracts live here. The roadmap's [Core public API](superpowers/plans/2026-11-07-kstyleui-roadmap.md#core-public-api) names stay binding. This page adds the details and the extra functions the services expose. Tests: `Tools/regression/test-lifecycle.lua`, `test-combat.lua`, `test-store.lua`, `test-features.lua`, `test-options-registry.lua`, `test-devtest.lua` and `test-cvars.lua`.

## Load and login order

1. The core's files run in the order `Core/Core.xml` lists them. `Codec.lua` loads before `Store.lua`, `Migrations.lua` right after it, and `Slash.lua` loads after `Options.lua`.
2. `ADDON_LOADED` for `KstyleUI`: `Store` loads `KstyleUIDB`, repairs it, runs migrations and picks the character's profile.
3. Module addons load next. Each calls `KstyleUI.Modules.Register(def)` and, after it, `KstyleUI.Options.Register(name, schema)`. Neither call starts anything.
4. `PLAYER_LOGIN`: `Modules` runs `Enable` for each registered module whose switch is on, even in combat.
5. Once `PLAYER_LOGIN` and `VARIABLES_LOADED` have both fired, [`CVars`](#cvars) puts back the CVars that modules which are off on this character had hidden.
6. `PLAYER_LOGOUT`: `Store` saves each profile with only the values that differ from the defaults. The live tables keep their defaults, so other logout handlers still read them.

## Shared helpers (`Init.lua`)

| Name | Behaviour |
| --- | --- |
| `KstyleUI.Call(fn, ...) -> ok, ...` | Runs `fn`. An error goes to `geterrorhandler()`, is counted and is logged to the devlog, followed by an `at <trace>` line when the stack holds KstyleUI code. Use it where one failure must not stop the next caller. In the game `xpcall` passes the arguments, so `Call` allocates nothing. Plain Lua 5.1 in CI falls back to a closure. |
| `KstyleUI.ErrorCount() -> number` | Errors that `Call` caught since login. `/kstyle test` fails when it is above 0. |
| `KstyleUI.LastErrorTrace() -> string or nil` | Where the last error `Call` caught happened: up to six `folder/file.lua:line` places from `debugstack`, the throw first, joined by ` < `. A place counts only when its frame's source is `Interface/AddOns/<folder>/<path>.lua` for one of KstyleUI's own 18 folders, with a path of letters, digits, underscores and slashes only, as every shipped file has, so another addon's path or a file name holding a hyphen, a space or `..` does not show; `Call`'s own frames in `Init.lua` are left out. It never holds the error's text. The file names come from the stack and are not checked against the shipped files, so a chunk that another addon names as a KstyleUI file in that shape would show under that name. It is set once the client's error handler returns, so an error caught inside that handler cannot replace it. Nil when the client has no `debugstack`, the stack is secret, reading it throws or it holds no KstyleUI frame. |
| `KstyleUI.Print(message)` | Prints `KstyleUI: <message>` to chat. |
| `KstyleUI.IsSecret(value) -> boolean` | True only when the client has `issecretvalue` and it calls `value` secret. It reads the global at call time. `KstyleUI.Widgets.IsSecret` is the same function. |
| `KstyleUI.Logger(section [, prefix]) -> Log, LogOnce` | Two devlog writers for one file. `Log(message)` calls `DevTest.Log(section, message)` in `pcall`, with `prefix` put before the message when given, so a failed devlog write never stops its caller; before `DevTest.lua` loads it writes nothing. The message is never tested, so a secret one reaches `DevTest.Log`, which stores it as `<secret>`. With a `prefix`, the message is joined to it before the write and outside the `pcall`, so it must be a string or a number; a secret string stays secret once joined. `LogOnce(key, message)` writes only the first message for each `key`. Each `Logger` call owns its keys: files with their own calls each log a shared key once, and files that share one call's writers share its keys. |

## Locale

`Core/Locale.lua` loads right after `Init.lua`, then `Core/Locales/Locales.xml` loads one generated table per shipped language. Each file checks `GetLocale()` before reading the addon namespace or constructing its translation table; Spanish also accepts esMX. All locale files still compile, so the early return saves execution only, not compilation or bytecode memory. Every shipped table holds every key of the English base (`Tools/locale/enUS.json`), so no string falls back to English on a shipped locale by omission: `python3 Tools/locale/strings.py check` and `Tools/regression/test-locale.lua` both fail on a missing key. The tables are machine-translated and not yet reviewed by native speakers; `docs/RELEASE_NOTES.md` says so until they are. Test: `Tools/regression/test-locale.lua`.

| Name | Behaviour |
| --- | --- |
| `KstyleUI.L[key] -> text` | The client's string for an English key, or the key itself when no table has it. Reading never stores anything. |
| `Locale.CLIENT` | `GetLocale()`, or `enUS` on a client without it. |
| `Locale.Uses(code) -> bool` | True for the client's locale, and for `esES` on an `esMX` client, which shares the Spanish table. |
| `Locale.Add(strings)` | Stores a `{ [English] = text }` table. Generated files call it; nothing else should. |
| `Locale.IsTranslation(text) -> bool` | True for a string a table stored. `Options.Register` holds English help under 100 characters and lets a longer translation through. |
| `Locale.Font(path) -> path` | The game's own font in place of a KstyleUI face that lacks the client's script: every face on `zhCN`, `zhTW` and `koKR`, Cinzel on `ruRU`. Other paths, another addon's fonts included, come back unchanged. `Tokens.Font` and `Tokens.FontPath` call it, so every role follows. |
| `Locale.StandIns(path) -> { { alphabet, path }, ... }` | For each alphabet a name can use beyond Latin (`russian`, `korean`, `simplifiedchinese`, `traditionalchinese`, the names `CreateFontFamily` takes), the face that draws it with `path`: `Locale.Font(path)` for the client's own alphabet, so a KstyleUI face without that alphabet gives way to the game's face even when a module chose it outright and however the path is spelled (case and `/` or `\\` do not matter), `path` itself for Cyrillic in a KstyleUI face that has it, otherwise the game's face for that alphabet (`Fonts\FRIZQT___CYR.TTF`, `Fonts\2002.TTF`, `Fonts\ARKai_T.ttf`, `Fonts\blei00d.TTF`). Another addon's font gets the game's faces, since its glyphs are unknown. `Fonts.Family` and `Widgets.SetFont` read it; `Locale.ALPHABETS` lists the four alphabets in the same order. |
| `Locale.Upper(text) -> text` | `text:upper()` that also capitalises Latin-1 letters, `œ` and `ÿ`, which plain `upper` leaves lowercase. Reachable from every module as `KstyleUI.Locale.Upper`. `Widgets.SetText` applies it for the uppercase roles, so a module calls it itself only where it uppercases a string by hand (a `string.upper` on a name, a caption built with `format`). |
| `Locale.TrackMode(path) -> "face", "space" or nil` | How KstyleUI letter-spaces text set in a font: `"face"` for a file whose advances carry the spacing (`CinzelCaps-Medium.ttf` and `CinzelNames-Medium.ttf`, drawn as themselves), `"space"` for the four Alegreya Sans Tabular files the kit built, which callers space by inserting U+2009 between the letters, and `nil` where nothing can or should (the Cinzel SemiBold file, which has no thin space, unmodified bundled faces such as Source Sans 3 and Inter, any custom or shared-media path, and every font on a client whose game font stands in for all faces). Only a caller that sees `"space"` may insert a thin space. |
| `Locale.CanTrack(path) -> bool` | `TrackMode(path) ~= nil`: the text can be letter-spaced one way or the other. A client whose script the tracked face lacks gets the game's font from `Tokens.Font`, which `TrackMode` does not call `"face"`. |
| `Locale.SPACED` | False when the game font stands in for every face: Chinese and Korean text is never letter-spaced with thin spaces. |

## Callbacks

| Function | Behaviour |
| --- | --- |
| `Register(event, owner, fn)` | `fn(owner, ...)` runs on each `Fire`. One function per owner and event: registering again replaces it. `owner` is required. |
| `Unregister(event, owner)` | Removes one owner from one event. |
| `UnregisterAll(owner)` | Removes the owner from every event. |
| `Fire(event, ...)` | Runs subscribers in registration order. A failing subscriber is reported through `Call`, and the rest still run. A subscriber added during a `Fire` first runs on the next `Fire`. |
| `Settle(owner, fn, phase)` | Runs `fn(owner)` once the current change returns, in the same frame: as the outermost `Fire` or `Change` returns, or at once when no change is running. Work runs by phase, then in the order first asked: `layout` (work that moves the layout, such as Birg's dock rehang), `state` (the default: announcements others read, such as `LayoutApplied` and `BarClockChanged`), `window` (the settings window's list), `preview` (its preview pane) and `draw` (the screen map's boxes). Work an earlier phase asks for while settling runs before later work already waiting, so a view always reads the state settled before it, whoever asked first. The owner is any value but `nil`, `false` or NaN, and the phase one of those five or `nil`. Asking again for the same owner before then runs only its last `fn`, at the place it first asked. Work asked for while settling, or by work settled outside a change, runs after the work that asked and before the settle ends. An owner asked for again after running ten times in one settle is reported and its last request dropped; every other owner still runs. A settle that has run 200 times drops and reports the work still waiting, so it always ends. A report names an owner without running its code: a table or other value with a metatable is named by its type. |
| `Change(fn, ...)` | Runs `fn(...)` as one change, so work it asks to `Settle` runs once as it returns. Returns `fn`'s results, and raises its error after settling. Core runs these as one change each: a setting write, the combat queue's batch, a module switched on or off, a named layout applied by Setup, and each of Layout's operations. An event handler is not one: that would cost every event, so a module that makes several layout writes on one event announces each. |

The events are `ThemeChanged`, `ClassChanged`, `ScaleChanged(module, key)`, whose arguments name the setting change that caused the rescale (nil when none did, or when the rescale waited for combat), `ProfileChanged(new, old)`, `ProfileDeleted(name)`, which `Store.DeleteProfile` fires after it removes a profile other than the active one, `SettingChanged(module, key, value)`, `ReloadNeeded(module)`, `LayoutChanged(key)`, which [Layout](../Core/Layout/README.md) fires when an element's settings change, `LayoutApplied`, which Layout fires once as a change returns when it applied anything that moves an element's rect, Shown rule, idle opacity or membership: every element at load and login, after a scale or profile change, after a setting that moves lifted panels and when the top inset changes, and one element after its own setting, its own resize or a move made in combat landing as combat ends, `ModuleStarting(name)`, which `Modules` fires as a module starts, before its `Enable` runs and while `IsRunning` is still false, `ModuleChanged(name, running)`, which `Modules` fires after a module starts or stops, and `HudStyleChanged(style)`, which `HudStyle` (`Core/HudStyle.lua`) fires out of combat once a new HUD style (`"medallions"` or `"frames"`) is applied; `HudStyle.Current()` returns it, and a style chosen in combat waits for `PLAYER_REGEN_ENABLED`. If a handler raises during the switch, `HudStyle` offers a reload. `RowRulesChanged()` is for live state that a settings row's `showWhen` or `disableWhen` reads without a setting write, such as which bag windows are open and the view they show: the module that owns the state fires it when that state changes, never while it sits idle, and the settings window redraws its rows. Any other name raises an error. To add an event, add its name to the `EVENTS` table in `Core/Callbacks.lua`.

When a module is disabled, `Modules` removes every callback whose owner is the module's name.

## Events

Each owner gets one event frame, created on its first `Register`.

| Function | Behaviour |
| --- | --- |
| `Register(owner, event, fn)` | `fn(event, ...)` runs on the event through `KstyleUI.Call`, so an error is reported and counted, and other frames still get the event. |
| `RegisterUnit(owner, event, fn, unit1, unit2)` | The same, filtered to one or two units with `RegisterUnitEvent`. |
| `Unregister(owner, event)` | Stops one event. |
| `UnregisterAll(owner)` | Stops every event of the owner. |

When `owner` is a module name from `Features.modules`, `Register` raises an error unless the module is running. Register module events in `Enable`. `Modules` calls `UnregisterAll` before `Disable`, so a module's `Disable` hears none of its own events. Any other owner, such as a core service, can register at any time.

## Modules

`def = { name, defaults, Enable, Disable, reskin }`.

- `name` must be a key of `Features.modules`.
- `defaults` holds the module's settings. `defaults.enabled` may be left out. If it is present, it must equal the module's switch in `Features.modules`.
- `Enable(def)` and `Disable(def)` are called with the definition as `self`.
- `reskin = true` marks a module that changes Blizzard frames in place. Turning it off prints a `/reload` request and fires `ReloadNeeded`.

| Function | Behaviour |
| --- | --- |
| `Register(def)` | Validates `def`, registers its defaults with `Store`, and starts the module at once if the player has logged in and its switch is on. |
| `IsEnabled(name) -> boolean` | True when the module is registered and its switch is on in the active profile. Raises an error for a name that is not in `Features.modules`. |
| `IsRunning(name) -> boolean` | True while `Enable` runs and after it succeeds, until the module stops. False while `Disable` runs. |
| `HasFailed(name) -> boolean` | True when the last `Enable` raised an error. `Disable` ran to clean up. |
| `FailureTrace(name) -> string or nil` | While `HasFailed(name)`, the `LastErrorTrace()` of the error that stopped its `Enable`; the load check's copied report shows it. Nil otherwise. |
| `Enable(name)`, `Disable(name)` | Set the switch in the active profile, then start or stop the module as one change. In combat the change waits for `Combat.Queue`. Before `PLAYER_LOGIN` only the switch changes. |
| `List() -> { name, ... }` | Registered modules in registration order. |
| `NeedsReload() -> boolean` | True after a `reskin` module was turned off. |

A profile change starts and stops modules to match the new profile's switches.

Before `Enable` runs, `Modules` fires `ModuleStarting(name)`; the widget kit restyles there what it skipped while the module was off. After `Enable` succeeds, `Modules` fires `ModuleChanged(name, true)`. To stop a module, or to clean up after a failed `Enable`, `Modules` marks it off and releases its events and callbacks, then runs `Disable`. So while `Disable` runs, `IsRunning(name)` is false, Layout places none of the module's elements, the widget kit restyles none of its widgets, and the module's own listeners hear nothing its `Disable` sets off (`test-lifecycle.lua`, `test-modules-stop-own-frames.lua`). After `Disable`, `Modules` fires `ModuleChanged(name, false)`. `IsRunning` already gives the new state when the callback runs. On `ModuleChanged(name, false)` the widget kit finishes the module's tweens and animation groups. While the module is off, Layout writes no opacity on its elements and keeps the restyle a scale change queued for them, the clean screen leaves their followers alone, and the kit keeps the regions it would place again on its frames. On `ModuleChanged(name, true)` each catches the module up: Layout applies the opacity it missed at once, the queued restyle runs on the next frame, a rest under way takes the module's own elements in at once while other panels' fades run on, the followers at the panel's level and the regions placed again (`test-module-off-alpha-motion.lua`).

## Combat

`Combat.Queue(fn)` runs `fn` at once out of combat. In combat it holds `fn` and runs the queue in order on `PLAYER_REGEN_ENABLED`, as one `Callbacks.Change`, so work the entries ask to settle, such as the layout's `LayoutApplied`, runs once after the whole queue. A failing entry is reported and the rest still run. The core listens for `PLAYER_REGEN_ENABLED` only while the queue holds work. `Combat.Pending()` returns the number of held entries.

## Interrupt

`Core/Interrupt.lua` (`KstyleUI.Interrupt`) finds the player's interrupt spell and whether it is ready for the cast bars that colour casts by it: the nameplates and the unit frames' target and focus bars. It registers `SPELL_UPDATE_COOLDOWN` and `SPELLS_CHANGED` only while a module watches it.

- `Interrupt.Watch(owner, fn)` starts listening on the first watcher and finds the spell; `fn()` runs whenever the spell, its readiness or its ready time changes. `Interrupt.Unwatch(owner)` drops one watcher; the last one stops the events and forgets readiness.
- `Interrupt.Name(text)` sets the spell the player named (Nameplates > Cast bar > Interrupt spell, a name or an ID); blank uses the class table. A changed name finds the spell again while listening. `Interrupt.Resolve()` finds the spell and reads the cooldown again (`SPELLS_CHANGED` runs it); another `Watch` from a running watcher does not, so a `SPELL_UPDATE_COOLDOWN` answer about the global cooldown survives a restyle.
- Fields: `spell` (an ID, a name handed to the cooldown API as written, or nil), `ready` (true, false, or nil while unknown or secret), `readyAt` (the `GetTime()` its cooldown ends, only from readable `startTime` and `duration`) and `running`.
- `Interrupt.INTERRUPTS[class]` lists Forever's interrupt spell IDs, highest rank first. `Interrupt.Spell(class, known)` and `Interrupt.Ready(info, fromCooldownEvent)` are its pure rules; `isOnGCD` is trusted only inside `SPELL_UPDATE_COOLDOWN`.
- `Interrupt.Target(unit)` returns who a unit's cast is aimed at: the name, the class file and whether it is the player, each possibly secret, or nothing when `UnitShouldDisplaySpellTargetName` says no. `Interrupt.By(guid)` returns the same for the GUID `UNIT_SPELLCAST_INTERRUPTED` and `UNIT_SPELLCAST_CHANNEL_STOP` carry, secret or not.
- `Interrupt.At(start, finish, channel)` is where the interrupt is back as a share of a cast with readable start and end times in ms (inverted for a channel), or nil outside the cast. `Interrupt.Mark(mark, bar, at, w, h, vertical, reverse, owner)` places the 2-unit `giltLit` ready mark at that share (making it when `mark` is nil); callers size it.
- `Interrupt.Left(holder, fn, on)` returns the whole seconds until the interrupt is back from a readable `readyAt` while `on`, else nil, and calls `fn(holder)` once when that number changes (one `C_Timer.After` per change, none while nothing shows).

Tests: `test-nameplates-interrupt.lua`, `test-api-cooldown-contracts.lua` and `test-cast-caster.lua`.

## Travel

`Core/Travel.lua` (`KstyleUI.Travel`) reads the player's travel inventory for the Medallions crest's travel flyout (Action Bars) and the data bar's Hearthstone readout and travel clicks (Data Bars). It has no frames or events and reads only when one of them asks: while both are off nothing reads at login or on game events, and only the Data Bars settings page reads, once, on demand, when it draws the travel click rows' choices. Each caller keeps its own cache and its secure buttons.

- `Travel.Read()` returns three ordered lists, Home, Travel and Mounts, of `{ kind, id, name, icon }` entries (`kind` is `"item"` or `"spell"`), plus whether a Hearthstone (`item:6948`) is carried. Home is the Hearthstone and the class travel spells the player knows; Travel the known portals and teleports, then the curated transport items carried or equipped; Mounts the usable carried mount items, class mount spells and, where the client has `C_MountJournal`, collected usable mounts. A secret value is never compared or indexed: a secret bag record, item ID or known-spell answer leaves its entry out, and a secret name or icon leaves only that field nil.
- `Travel.Hearth()` returns the bind location and the Hearthstone's cooldown text (`ready`, a duration, or `--` when unreadable or secret).
- `Travel.ITEMS` lists the curated transport item IDs. `Core/TravelItems.lua` is generated from `Tools/data/travel-items.json` by `python Tools/data/travel-items.py`.

The API proofs are in the [Action Bars README](../KstyleUI_ActionBars/README.md#crest-travel). Tests: `test-travel-reads.lua`, `test-actionbars-travel.lua` and `test-databars-readouts.lua`.

## CVars

A module that writes a game CVar puts the player's own value back when it stops. A module that is off at login runs no code, so without this service a character that logs in with the module off keeps what KstyleUI wrote on an earlier login, or on another character. `Core/CVars.lua` closes that gap once per login. Its one function, `KstyleUI.CVars.Loaded()`, returns true once `VARIABLES_LOADED` has fired; a module that writes a CVar from `Enable` checks it first, because before that event a CVar can read a stand-in value that looks like the player's own.

It reads the memories the modules keep in `KstyleUIDB.account`. Each record is `{ original, written }`: the player's value and the value the module wrote.

| Memory | Module | Records this character owns |
| --- | --- | --- |
| `combatTextCVars[<owner>][<cvar>]` | `CombatText` | `*`, for CVars the game saves for every character, and the character key, for CVars it saves per character |
| `chatTimestamps[<character key>]` | `Chat` | The character key's record, for `showTimestamps` |
| `qolCamera[<character key>]` | `QoL` | The character key's record, for `cameraDistanceMaxZoomFactor` |

The service starts when both `PLAYER_LOGIN` and `VARIABLES_LOADED` have fired, in either order. `PLAYER_LOGIN` is when `Modules` starts the modules. `VARIABLES_LOADED` is when the character's saved CVars have loaded, which can be after `PLAYER_LOGIN`; before it, a CVar can read the game's default, which would look like the player's change. Blizzard's own settings wait for the same event before they read CVars. The service then waits one frame and runs through `Combat.Queue`, so in combat it waits for combat to end. For each record this character owns whose module is not running (`Modules.IsRunning`) at that moment:

| Case | What happens |
| --- | --- |
| The CVar still holds `written`, and `original` differs from it | `original` is written and read back, the record is cleared, and the devlog names the CVar. |
| The CVar holds any other value, or the record is damaged | The player changed it since, so the value stays and the record is cleared. |
| The game refuses the value | KstyleUI's value stays, the record stays for the next login, and the devlog says so once. |
| The client has no `C_CVar.GetCVar` or `C_CVar.SetCVar` | Nothing changes, every record stays, and the devlog says so once. |

Records of other characters wait for those characters' logins. A shared (`*`) record comes back on any character whose module is off; the next character that runs the module hides the CVar again at its own login and takes the restored value as the player's. A running module keeps its records, because it restores them itself when it stops. To cover another module's CVar memory, add it to `MEMORIES` in `Core/CVars.lua`.

## Safe

| Function | Behaviour |
| --- | --- |
| `HideBlizzard(frame)` | Reparents `frame` to a hidden frame after `C_Timer.After(0)`. In combat it waits for `Combat.Queue`. While Edit Mode is open it waits for the `EditMode.Exit` callback on `EventRegistry`. A `nil` frame is logged and skipped, so pass `_G.SomeFrame` without a check. Hiding a frame twice does nothing. |
| `RestoreBlizzard(frame)` | Returns a hidden frame to its first parent, with the same deferral and guards. |
| `IsHidden(frame) -> boolean` | True after `HideBlizzard` has reparented the frame. |
| `Side(frame) -> table` | Per-frame state in a weak-keyed table. Never write fields onto a Blizzard frame. Use this table instead. |

A request stays pending until the reparent takes: the frame's parent is the hidden frame after a hide, or no longer is after a restore. A restore returns any frame it finds on the hidden frame to its first parent, even one whose hide threw after the move. A reparent that throws is reported through the error handler, and one the client ignores, as it does a blocked call, is logged. Either is retried a second later, through the same combat and Edit Mode waits, up to three times; a frame that refuses them all stays as it is until the next request for it. A newer request for a frame replaces the older one, whose waiting tries and retries then do nothing. Each frame's reparent runs on its own, so one frame that refuses never keeps another hidden or shown (`test-combat`).

## Store

### Saved data

`KstyleUIDB` follows the spec: `version`, `profiles`, `characters` (`"<realm>-<name>" = profileName`), `layouts`, `account` and `devlog`. Load repairs fields of the wrong type and drops profiles that are not tables.

### Defaults

- Every setting needs a default. `Import` rejects a key that a loaded module did not declare.
- A setting keeps its default's type. On load, a stored value of another type is replaced with the default.
- A default table that is a list, or is empty, is one value: it is saved whole and replaced whole. Any other default table merges key by key.
- Defaults hold only booleans, finite numbers, strings and tables. Colour defaults come from `KstyleUI.Tokens`, never from literals.
- A core service registers its own section with `Store.RegisterDefaults(section, defaults)`.

### Functions

| Function | Behaviour |
| --- | --- |
| `Profile() -> table` | The active profile: one table per section. |
| `Module(name) -> table` | One section of the active profile, with its defaults filled in. Raises an error for an unknown section. Fetch it again on `ProfileChanged`, because a profile switch, copy or reset replaces the table. |
| `Account() -> table` | Account-wide settings, filled from `Features.account`. |
| `Layout() -> table` | The active profile's layout table, `[elementKey] = position`. |
| `RegisterDefaults(section, defaults)`, `Defaults(section)` | Register and read a section's defaults. |
| `WithDefaults(section, values) -> table` | A copy of `values` with the section's defaults filled in, as the section reads once Store holds it: a list or empty default stays whole, and a section known only by its module switch gets its `enabled` value. Import review builds the sections it imports with it. |
| `WithoutDefaults(settings) -> table` | A copy of a profile's settings without the values equal to their defaults, as `Export` saves them. Import review sends the profile it imports in this form, so the review string stays within the 131,072-character limit with every module loaded. |
| `ProfileName()`, `ListProfiles()` | The active profile's name, and every profile name in sorted order. |
| `SetProfile(name)` | Assigns the character to the profile, creating it if needed, and fires `ProfileChanged`. |
| `CreateProfile(name)`, `CopyProfile(source, target)`, `RenameProfile(old, new)`, `DeleteProfile(name)`, `ResetProfile(name)` | Return `true`, or `false` and a reason. The active profile cannot be deleted. Characters on a deleted profile fall back to `Default`. A change to the active profile fires `ProfileChanged`; a deletion fires `ProfileDeleted`. Renaming the recovery backup moves the account's restore point (`restoreProfile`) to the new name, and deleting it clears the restore point. The profile names an account import saved for Restore (`restoreCharacters`: this character's previous profile, the other characters' previous profiles and the saved hotkeys and specialization choices) follow a rename; a deletion drops the name. When the name was this character's, Restore copies the backup into no profile and says the settings stay in the backup, and the character moves only when a restored specialization choice for its current specialization or role switches it, which copies nothing; another character's assignment is cleared unless `Default` is gone too, when it keeps the profile the import gave it; the hotkey slot is freed; and a specialization choice whose profile was deleted uses the profile Restore leaves this character on. Loading drops any of those names whose profile is missing at that load; a name a profile already uses again stays, since the saved data cannot tell it from the original. |
| `CharacterKey() -> key` | The logged-in character's `"<realm>-<name>"`, or `nil` before the game knows it. |
| `Characters() -> { [key] = profileName }` | A copy of every character's profile assignment. Empty before the saved data loads. |
| `AssignCharacter(key, name) -> ok, reason` | Moves a known character to an existing profile. For the logged-in character it is `SetProfile` and fires `ProfileChanged`; for any other character it only saves the assignment, which applies at that character's next login. An unknown character, a missing profile or a bad name returns `false` and a reason. |
| `Export(name) -> string, path` | A `KSUI1:` string for the profile, or the active one. `path` is `"C_EncodingUtil"` or `"Lua"`. |
| `Decode(text) -> payload` or `nil, reason` | Validates a string and applies nothing. |
| `Import(text, name) -> true, profileName` or `false, reason` | Validates the string, saves it as a new profile under a free name, and switches to it. |
| `DB_VERSION`, `migrations[v]` | `migrations[v](db)` upgrades saved data from version `v - 1` to `v`. Load runs each missing step in order, and `Import` runs the same steps on older profiles. `Core/Migrations.lua` holds the version and every step with the helpers only they use; `Store.lua` keeps the runner. |
| Version 2 | `migrations[2]` replaces each profile's `Appearance.reducedMotion` switch with `Appearance.motion`: `true` becomes `"off"`, and `false` drops the key, leaving the default `"full"`. |
| Version 4 | `migrations[4]` sets DataBars' `micro.shown` or `bags.shown` to `true` in a profile whose player had set that bar up: a bar setting changed from its version 3 default, or the bars set free of the readout card (`strip.menus` off). A bar handed back to Blizzard, or one never touched, takes the new default, hidden, so the readout card is one line. |
| Version 21 | `migrations[21]` marks the saved data that can hold the `HudStyle` section's `style` and clears a saved value no build knows. |
| Version 45 | `migrations[45]` keeps a profile on Frames when it saved Frames or saved no style (Frames was the default before version 45): it gets an explicit `HudStyle` section, keeps the keys Frames reads, and takes the Frames look (`HudStyle.FRAMES_LOOK`) in every such key it never saved, recorded in `HudStyle.look`. An Orbs profile moves to Medallions and one chat line says so. In v0.2.12 and v0.2.13 it removed every saved style, so data migrated there has no trace and a Frames player picks it again; unprefixed Frames Layout Mode positions were kept. It also drops the retired orb keys, `orbs:` and `frames:` positions (Layout reads Frames positions unprefixed) and the Chat `framing` value `auto`, and, outside a Frames profile, the tray, top data bar and Frames combat text keys. `migrations[46]` keeps the ornament level, card material and samples switch of a Frames profile. |
| Version 51 | `migrations[51]` switches the consumables bar on (`ActionBars.consumables.enabled = true`) in a profile whose layout preset is Birg and whose bar is off: Birg's preset switched the bar off until 2026-12-04. It runs once, as every step does, so a player who turns the bar off afterwards keeps it off. |
| Version 52 | `migrations[52]` merges a saved `qol.range` place and scale (`anchor`, `x`, `y`, `scale`) into `medallions:qol.range`, field by field, in each profile's layout and each named layout: it copies only the fields the Medallions entry lacks, and never an anchor, X and Y at the old default place (CENTER, -90, 0), which a named layout captured for a readout the player never moved. Target distance gained its own Medallions place (just above the target frame) on 2026-12-08, and the place a player gave it before stays theirs. The plain entry stays for Frames. |
| Version 53 | `migrations[53]` gives each HUD style its own Combat Text values: a profile's saved `size`, `critScale`, `duration`, `maxPerFrame`, `damageColor` or `critTint` that differs from the Frames default is copied into its `...Medallions` key when that key is unset. A colour the logout strip saved sparse is first filled from the version 51 (Frames) default, so a saved pick keeps its colour; a profile string imported from version 51 takes the same step. |
| Version 54 | `migrations[54]` copies a saved Group Frames `range.alpha` other than the default 0.4 into `range.alphaReadable` when that key is unset, so a player's Out of range opacity holds under Readable names and numbers. |
| Version 55 | `migrations[55]` replaces Group Frames' `reminders.thornsTank` switch with Thorns' Who needs it choice: `true` becomes `reminders.thornsWho = "TANK"`, and either value drops the old key, so `false` leaves the default, Everyone. |
| Version 56 | `migrations[56]` turns a saved Minimap `column.side` of `"inside"`, an older third choice, into `"right"`. Every reader but the tooltip anchor already drew it as the right edge, so the dropdown listed Inside the right edge twice and its tooltips opened left, over the map. |

Profile names are 1 to 48 characters, trimmed, with no control characters and no `|`.

### Profile strings

A profile string is `KSUI1:` followed by base64 (RFC 4648, standard alphabet).

- With `C_EncodingUtil`, the base64 holds `CompressString(SerializeCBOR(payload), Zlib)`.
- Without it, or when it fails, the base64 holds `KSL1:<length>:<adler32>:<body>`. `<body>` is `Codec.Serialize(payload)`: `s<len>:<bytes>`, `n<number>;`, `T`, `F`, and `{ key value ... }` with sorted keys.

The payload is `{ kind = "KstyleUI profile", version, name, settings, layout }`. `Decode` rejects, with a reason, any string that:

- is empty, is longer than 131,072 characters, or does not start with `KSUI1:`.
- has bad base64, a wrong length or checksum, a broken zlib stream, or trailing data.
- inflates past 2 MB, nests deeper than 12 levels, or holds more than 20,000 values.
- holds a string over 1,024 bytes, a control character, a key over 64 characters, a key that is not text or a whole number, or a number that is not finite.
- has another `kind`, an extra top-level field, a version newer than `DB_VERSION`, or a bad name.
- has an unknown section, an unknown setting, a value of the wrong type, a slider value out of range, or a dropdown value that is not an option. A dropdown whose `options` is a function is checked against the list the function returns. If the function fails, the value is rejected.

When `C_EncodingUtil.DecodeBase64` fails, `Decode` decodes the base64 with `Codec.DecodeBase64` instead.

## Options

`Options.Register(module, schema)` needs the module's defaults first. `schema` is a list of rows, or a function returning that list. A function defers construction and validation until the first `Get`, `Row` or `Preview` call, then retains the validated schema; `List` does not build it. Table schemas are validated at registration as before. Besides the rows, the schema may hold one named field, `preview`: a `function(parent) -> frame` that builds the module's live preview inside `parent`, the settings window's preview pane. The window calls it once, the first time the module's page opens, shows the frame while the page is open, and calls `frame:Refresh()`, when the frame has one, after any of the module's settings changes. While that preview shows, the window first offers the change to `frame:ApplySetting(key)`, when the frame has one; a `true` answer means the preview drew it itself without changing its footprint, so the window skips the refresh and keeps the fit.

| Field | Rows | Rule |
| --- | --- | --- |
| `type` | all | `header`, `toggle`, `slider`, `dropdown`, `segmented`, `pictures`, `color`, `font`, `texture` or `text` |
| `label` | all | Required text |
| `key` | all but `header` | A setting name, with dots for nested settings such as `player.healthText.size`. It must have a default, and it appears once per schema. |
| `help` | all but `header` | One sentence under 100 characters |
| `showWhen`, `disableWhen` | all | Optional `function(settings) -> boolean`. `settings` is `Store.Module(module)`. |
| `advanced` | all but `header` | Optional `true` for a fine placement row. The settings window hides it until the player turns on **Show fine placement**; search still finds it. |
| `scope` | all | Optional `{ key = setting, value = value }` for a row that a picker dropdown shows, such as `{ key = "edit", value = "target" }`. `key` is a top-level setting with a default, and `value` has the default's type and is not a table. Search runs the row's `showWhen` as if `key` held `value`, so it finds the row whatever the picker holds. The page ignores `scope`. |
| `min`, `max`, `step` | `slider` | Numbers with `min < max`, `step > 0`, and the default in range |
| `shown` | `slider` | Optional `function(stored) -> number`. The window paints `shown(value)`; `shown(default)` must be a finite number inside `min` and `max`, and the default itself is then the one stored value outside the range that `Store.Import` accepts. Use it with a sentinel default for a setting that follows the type set (`Tokens.TypeDefault`). |
| `options` | `dropdown`, `segmented`, `pictures`, optional on `font` | `{ { value, label }, ... }` holding the default, or a function that returns such a list (a `segmented` row takes the list itself, shown as one tab per option; a `pictures` row takes the list itself, each option with a `picture` texture path, shown as one card per option). A font row without it keeps the normal media list; a caller can prepend a follow-kit sentinel without resolving it to a saved path. |
| `hasAlpha` | `color` | Optional boolean |
| `maxLetters` | `text` | Optional whole number above 0 |

The default's type must match the row: `toggle` takes a boolean, `slider` a number, `dropdown`, `segmented` and `pictures` a string or a number, `color` a table with `r`, `g` and `b`, and `font`, `texture` and `text` a string. Any other field raises an error. To add a field, add it to the field tables in `Core/Options.lua`.

| Function | Behaviour |
| --- | --- |
| `Get(module)`, `Row(module, key)`, `List()` | Read the schemas. |
| `Preview(module) -> function` | The schema's `preview` builder, or `nil`. |
| `Read(module, key)`, `Write(module, key, value)` | Read and write a setting by dotted key. `Write` checks the type and fires `SettingChanged`. Writing a module's `enabled` key calls `Modules.Enable` or `Modules.Disable`. |
| `SetWindow(show)` | `KstyleUI_Options` calls it when it loads. `show(page)` opens the settings window. |
| `Open(page)` | Loads `KstyleUI_Options` on demand, then calls `show(page)`. Returns `false` and prints the reason when it cannot. |

### Other ways in

`Core/OptionsEntry.lua` gives the settings window two more doors besides `/kstyle`. Test: `test-options-entry.lua`.

- At `PLAYER_LOGIN` it registers a canvas category named `KstyleUI` in Blizzard's Settings panel with `Settings.RegisterCanvasLayoutCategory` and `Settings.RegisterAddOnCategory`. The canvas is one empty frame until the player first selects the category; then it builds the logo, a line of text and an **Open KstyleUI settings** button from the widget kit. The button calls `Options.Open()`. A client without the Settings API, or one that refuses the category, gets a devlog line and no category.
- The core TOC names `KstyleUI_OnAddonCompartmentClick` as its `AddonCompartmentFunc`, so the minimap's addon compartment lists KstyleUI. A click calls `Options.Open()`.

The canvas never calls `SettingsPanel` methods, so it cannot taint Blizzard's settings. The settings window opens in the `HIGH` strata as a top-level frame, so it shows over the Settings panel.

## Icons

The core has no icon service. KstyleUI's repainted icons ship as a loose-file texture pack the client loads from `_forever_/Interface/Icons`, so every texture that shows a game icon just calls `SetTexture(fileID)` and the client swaps the file; see [`docs/icons.md`](icons.md). Saved data from before this change carried `Icons` and `IconsColour` sections, which `Store.migrations[3]` drops.

## Medallions

`Core/Medallions.lua` resolves a unit's painted Medallions art without ever comparing a secret. Only plain strings index the art table, which is M1's generated `KstyleUI.MedallionAssets` (`portraits[raceFile][classFile][sex] = { bust, badge }`, `crests[raceFile][classFile] = { crest, glow, metal }`).

| Function | Behaviour |
| --- | --- |
| `Medallions.Identity(unit) -> raceFile, classFile, sex` | Nil when `C_Secrets.ShouldUnitIdentityBeSecret(unit)` is true or secret (SecretPredicateAPIDocumentation.lua), or when `UnitRace`, `UnitClass` or `UnitSex` (each `SecretWhenUnitIdentityRestricted` in UnitDocumentation.lua) returns a secret or a value of the wrong type. NPCs have no race, so they come back nil. |
| `Medallions.PortraitPath(unit, cut) -> path` | The `bust` (128 px) or `badge` (64 px) path, or nil when there is no identity or no art yet. |
| `Medallions.Portrait(texture, unit, cut) -> painted` | Sets the painted cut and returns true; otherwise calls `SetPortraitTexture(texture, unit)` and returns false. It resets the texture coordinates either way. |
| `Medallions.Crest(unit) -> crest, glow, metal` | The three paths of the race and class crest for the hub, or nil. |

The effects that animate Medallions (motion level, priorities, the 3D model pool) are in [medallions-effects.md](medallions-effects.md).

## Setup

`Core/Setup/` holds the first-run setup: it opens once per account, picks the HUD style (Medallions or Frames), a DPS, Tank, Healer or Birg layout (or the Light setup) and the modules, then applies them and offers the secure reload button. Birg, a layout with places of its own under Medallions, also wears its settings bundle (`Core/Setup/Bundle.lua`): the module settings it switches on, given back when the player leaves it. `/kstyle setup` reopens it. Its steps, `Apply` and functions are in [`Core/Setup/README.md`](../Core/Setup/README.md). The account switch `Features.account.setupSeen` records that it ran.

## DevTest

- `DevTest.Log(module, message)` appends `{ time, module, message }` to `KstyleUIDB.devlog`. The devlog keeps the newest 500 entries. A message is cut to 1,000 characters, and a secret value is stored as `<secret>`. Entries logged before `ADDON_LOADED` are kept and written once the saved data loads.
- `DevTest.AddCheck(name, fn)` adds a smoke check. `fn` returns `ok, detail`.
- `DevTest.Run()` logs one `PASS`, `WARN` or `FAIL` line per check and returns `passed, failed, warnings`. It checks the store, each module that is switched on, the caught errors and the blocked actions of KstyleUI addons, the APIs the core uses, an export round trip, and each added check.
- `DevTest.SetEditModeLogging(on)` and `DevTest.EditModeLogging()` control the session-only, read-only Edit Mode recorder. It is off after every reload; `/kstyle devlog on|off` is its developer command. Geometry, module/settings context, bounds and the two exact diagnostic drags are in [EDIT_MODE_RECORDER.md](EDIT_MODE_RECORDER.md).
- `DevTest.Profile(seconds)` records the frame rate and the Lua time this addon spends for that window (20 s unless given), then logs the worst work first to the devlog; `/kstyle perf [seconds]` runs it, and `/kstyle perf` again stops it early. `DevTest.Time(name, fn, ...)` attributes one call's own time to `name` while a profile runs and returns exactly what `fn` returns, and `DevTest.Timed(name, fn)` wraps an `OnUpdate` script with it. Both pass straight through when no profile runs. For the window only, the profile calls `Events.SetProfiling`, `Motion.SetProfiling` and `Layout.Calm.SetProfiling`, which swap timed handlers in and put the plain ones back when it ends. The measurement needs `debugprofilestop`; without it the command says so. [PROFILING.md](PROFILING.md) explains what each line of the report means and how to judge it.

## The /kstyle command

| Command | Action |
| --- | --- |
| `/kstyle` | `Options.Open()` |
| `/kstyle panels` | `Options.Open("Panels")`: the settings window's Panels page, one Show switch per panel |
| `/kstyle layout` | `KstyleUI.Layout.Toggle()` |
| `/kstyle setup` | `KstyleUI.Setup.Open()` |
| `/kstyle test` | `DevTest.Run()` |
| `/kstyle devlog on, off` | Enable/disable the developer-only Edit Mode geometry recorder for this session |
| `/kstyle perf`, `/kstyle perf <seconds>` | `DevTest.Profile(seconds)`: records the frame rate and the addon's Lua time into the devlog for 20 s or the given window, and a second run stops it early |
| `/kstyle profile` | Lists the profiles and marks the active one with `*` |
| `/kstyle profile use, new, copy, rename or delete <name>` | `SetProfile`, `CreateProfile`, `CopyProfile(<name>, active)`, `RenameProfile(active, <name>)` or `DeleteProfile` |
| `/kstyle profile reset` | `ResetProfile()` |

Layout Mode and the first-run setup provide `KstyleUI.Layout.Toggle` and `KstyleUI.Setup.Open`. Until they exist, the command prints that the feature is not available yet. [`Core/Layout/README.md`](../Core/Layout/README.md) documents Layout.
