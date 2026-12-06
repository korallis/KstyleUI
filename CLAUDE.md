# KstyleUI agent guide

KstyleUI replaces the World of Warcraft: Forever UI. This guide says what to read, which tool answers which question, which mistakes have broken the addon before, and what proves a change works. `AGENTS.md` and `CLAUDE.md` are the same guide, byte for byte: edit `AGENTS.md`, then copy it over `CLAUDE.md`.

## Start here

1. Read [the vision](VISION.md). For code, read the [design spec](docs/superpowers/specs/2026-11-07-kstyleui-design.md) and the [roadmap](docs/superpowers/plans/2026-11-07-kstyleui-roadmap.md): its Global Constraints and Core public API bind; its phase history is not a work order.
2. Find the feature's row in the [feature map](docs/feature-map.md), the module's `README.md` and the nearest working example in that module. Copy the example's shape.
3. Propose visible redesigns, new defaults, new art and new dependencies before building them. An approved design outranks other addons' conventions.

EllesmereUI is the quality bar for a setting a player can find, see working and switch off at no ongoing cost. Claim parity only with comparable evidence. Never copy another addon's code, art or libraries.

## Which tool answers which question

| Question | Use | It does not prove |
| --- | --- | --- |
| Does this Blizzard name exist on Forever, and how is it called? | [Blizzard API](#blizzard-api) | Timing, or safety in combat |
| What happens after a player acts? | Regression file ([App driver](#app-driver)) | What only the client draws or refuses |
| Does it fit on screen? | Strict render ([App driver](#app-driver)) | Taint, combat or first-show drawing |
| How should a crest or tracked spell look? | Blender ([Art](#art)) | How it reads in game |
| What does it cost in game? | [Profiling](docs/PROFILING.md) | What the profiler does not count |
| Where does a frame sit in Edit Mode? | [Edit Mode recorder](docs/EDIT_MODE_RECORDER.md) | Other builds |
| What can only the client settle? | [In-game checklist](docs/TESTING.md), on staging | Anything before a tester runs it |

Specialist guides own their areas: [API conformance](docs/API_CONFORMANCE.md) for a new client build, [icons](docs/icons.md), [medallions](docs/medallions.md), [medallion effects](docs/medallions-effects.md) and `Media/PROVENANCE.md`. Web pages and retail wikis are leads, not proof. Use GitHub for review, checks and logs; use other integrations only for work assigned to you. This guide authorizes no credential read, post or external write.

## Blizzard API

Before using any API, event, template, mixin, CVar or Blizzard frame name, use the [forever-api skill](.agents/skills/forever-api/SKILL.md):

1. Once per task, match the lookup's Forever build and commit to `source` in `Tools/data/forever_api_contracts.json`.
2. Look the name up with `flavor` set to `forever`. Read its signature, payload and secret flags.
3. Read its generated documentation or `Camelot/` override in the [Forever UI source](https://github.com/Gethe/wow-ui-source/tree/forever). Cite the file and pinned commit, or the native CVar proof, in the pull request.
4. Test the behavior a player triggers.

If the lookup is missing, mismatched or inconclusive, read the source at the pinned commit, never the branch tip. An engine CVar the source does not name needs the catalog's [build-matched client proof](docs/API_CONFORMANCE.md#cvar-proof) and a `GetCVarInfo` check before writing. In code, check availability at runtime and skip the operation when it is missing or its safety is uncertain; if a name stays unproven, skip it and report it. Never silence a global in `.luacheckrc` or edit generated data to pass. Luacheck and the contract guard check names, not safe use.

## Runtime rules

**Forever only.** No retail branches. Use classic-era spell IDs from Wowhead Forever. No deprecated shims: `C_SpellBook.IsSpellKnown`, not `IsPlayerSpell`. The combat log is closed: never register `COMBAT_LOG_EVENT_UNFILTERED` or call `CombatLogGetCurrentEventInfo`.

**Cheap while on, nothing while off.** Modules use core public services, never each other's internals, and default to off. Declare load order in XML and register the module at load; create frames, hooks and handlers on enable, not at file load. Be event-driven, with one handler per owner and event; stop all work on disable. Run `OnUpdate` only while something animates or counts down, and stop it when done. Reuse frames and buffers in hot paths. A write to one setting runs only the side effects that depend on that setting; a profile change or a shared setting, such as the theme, may still update every consumer. With Open containers on, one shared sync once opened the next container in the bags whenever any other Tools setting changed (`Tools/regression/test-qol-parity-r2.lua`, `test-qol-chores-profile.lua`).

**No taint, no Lua errors.** Code that can throw in combat or taint Blizzard's UI does not merge.

- Watch Blizzard open its windows; never call its functions to open or refresh them.
- Never `SetScript` on a Blizzard frame. Keep addon state in `KstyleUI.Safe.Side(frame)`, never on the frame. Hook with `hooksecurefunc` or `HookScript` only where it is safe.
- Never hook `OnShow` or `OnHide` on an engine aura slot or its button, even with `HookScript`. The client refuses them, and one such hook stopped Action Bars at login. `Tools/regression/test-actionbars-crest-slot-scripts.lua` rejects it.
- Fade Blizzard frames that Blizzard lays out with `SetAlpha`; never `Hide()` them. Use the existing `KstyleUI.Safe` paths, and queue protected changes through `KstyleUI.Combat.Queue`.
- Keep a failure inside its piece; one piece must never stop its module. Start and stop a module's independent pieces through `KstyleUI.Parts.New`: a piece that throws while it starts is stopped again and left out of later calls. A loop of your own owes the same rollback and exclusion; `KstyleUI.Call` alone only reports the error. Give back a frame hidden through `KstyleUI.Safe.HideBlizzard` with `KstyleUI.Safe.RestoreBlizzard`: it retries a refused reparent up to three times, and one refusal leaves no other frame hidden. Pin it by making each piece throw (`Tools/regression/test-chat-part-failure.lua`, `test-databars-part-failure.lua`, `test-actionbars-shutdown-failure.lua`) and with a move the client ignores (`test-combat.lua`).

**Secrets, in order.** Check `issecretvalue` before inspecting potentially secret data. Never compare, branch on, index by, measure or do arithmetic on a secret; pass it unchanged only to an API documented to accept it. Aura data can turn secret during a boss pull before `InCombatLockdown()` is true: check `C_Secrets.ShouldAurasBeSecret()`, freeze aura reads while true, and resume only after a restriction-change event and a fresh check. Never read state back from engine aura-button regions. Test entering and leaving the restriction.

### Draw on first show

A window, page or piece built while hidden lays itself out again each time it shows. In game, a texture anchored while hidden read `IsRectValid()` false and was not drawn (measured on the setup's Your addons step; suspected, not measured, on Modules). Its test opens it as a player does, walks every page or state it applies to and fails on any shown texture with an invalid rect, as `Tools/regression/test-setup-first-show.lua` does. Headless renders draw every texture, so they cannot show this; list the client check for staging. First-show tests in the widget kit and several modules found more of this pattern (#1077 to #1139); the client has not confirmed each one. Where code shows such a piece, replay its invalid texture anchors with `Widgets.Reanchor`, or with `Widgets.ReanchorWhenMovable` for a piece that can show in combat inside a protected frame (`Tools/regression/test-unitframes-first-show.lua`).

**Prevent a repeat.** Reproduce the player's action, fix the cause and teach the cheapest existing test or stub the client rule you saw. Show the test failing with the bug present, on staging or under a mutation. Where a stub's silence could make a check that nothing happened pass, add a positive control that proves the stub records, as `Tools/regression/test-unitframes-first-show.lua` does for calls blocked in lockdown (#1140). Explain it in the module `README.md`. Add a rule here only for a hazard across modules, naming its check. Remove a rule only when its failure can no longer happen.

## Code and files

- Use the widget kit, theme tokens and pixel snapping: `K.Widgets.FontString` for text, `K.Widgets.Cover` for secure overlays. No library for a widget the kit has. Give text that shows a player's name one of KstyleUI's faces through `Widgets.SetFont` or `Widgets.ApplyFont`: Cinzel and Barlow have no Cyrillic glyphs, and a Russian player's name drew as boxes (`Tools/regression/test-names-other-alphabets.lua`). Skin hooks, their restores and the chat message body keep their own font contracts.
- Lua leaves `pairs` order unspecified. When registration order, pin assignment, tie-breaking or anything else a player sees depends on traversal order, walk an ordered list or sorted keys (`Tools/regression/test-groupframes-frames.lua`, `test-worldmap-services.lua`).
- Write your own code; matching another addon's behavior is fine, lifting its source is not.
- Lua 5.1: no `goto`, labels or `//`. A TOC-loaded Lua file has one comment, its first line: `-- <File>.lua: <what it is>.`
- Addon `.lua`, `.toc` and `.xml` files and these two guides are ASCII with CRLF; Git never converts them, so never `sed -i` them. `python3 Tools/dev/crlf.py` repairs addon files. `Tools/` and `docs/` use UTF-8 and LF.
- After changing player text, run `python3 Tools/locale/strings.py sync`; never edit generated locales.
- `PLAYER_AGENT_GUIDE.md` and `SETTINGS_REFERENCE.md` are the player's guide for their AI agent, shipped in the release zip; this guide is not. After changing a settings row, a panel or a Shown rule, run `lua5.1 Tools/guide/player_guide.lua`; `test-player-guide.lua` fails until you do.

## Art

Make crest, aura and animation art in Blender, through a Blender skill where your environment provides one: original, animated spell effects that read at a glance and match the forged look, not static icons. Render in the background by default; work in a live open scene only when the owner asks. `Tools/media/proc_aura.py` is a working bake; record each asset in `Media/PROVENANCE.md`. Bake small, load art only when needed and draw nothing while it is unseen. Animate with engine animations, flipbooks or curves that honour Full, Calm and Off motion; with motion off the spell state must still read. Older generators are not a pattern for new crests.

## App driver

Iterate without the game. Take the regression file, render scene and settings from the feature map; [the verification guide](verify/SKILL.md) covers captures.

- **Behavior:** `lua5.1 Tools/regression/test-<name>.lua`. Fire what a player fires, including the transition into and out of any restriction.
- **Appearance:** for example `RENDER_SCREEN=1920x1080 RENDER_SIZE=auto RENDER_LAYOUT=DPS bash Tools/render/shoot.sh hud_reference --ppu 1 --strict` draws the real addon Lua with LuaJIT and headless Chrome. Inspect the picture, guard output and exit code. It shows layout, not the client.
- Update the feature map for a new, removed or renamed feature and the [statecharts](docs/statecharts/) for a changed flow.

## Check and deliver

Gate: bash scripts/gate.sh

1. Branch from `origin/staging`; one coherent change per pull request.
2. Commit, then run the gate once from the root before each push with `PR_TITLE`, `PR_BODY` or `PR_BODY_FILE`, and `PR_LABELS` set and `LUA` unset. It checks the commit and runs no tests. Read its exit code. Do not install shared Git hooks.
3. Run only what the change can affect: `bash scripts/gate.sh lua` and `bash scripts/gate.sh python` for code, strict renders for visuals. A docs-only change runs no Lua tests; its own checks, such as a guide's mirror test, still run. `bash scripts/gate.sh lint` lints every file; after editing pull request text or labels, recheck the wording with it and the same variables. The full suite runs nightly or before a release. [Developing KstyleUI](docs/DEVELOPING.md) and the [regression guide](Tools/regression/README.md) own the details.
4. Before opening the pull request, have the latest GPT Sol model review the diff against `origin/staging`; a self-review does not count.
5. Target `staging` for squash merge: title `type(scope): summary`, a `## Changelog` line starting `Added:`, `Changed:` or `Fixed:` (or the `no changelog` label for docs and tooling), and `## In-game checks`. Explain changes to `.github/workflows/`, `.pkgmeta` or `Core/Tokens.lua`. A change to `scripts/gate.sh`, `Tools/regression/run-all.sh` or `Tools/regression/run_all.py` cites the `checks` run's native Windows exit codes.
6. Wait for `checks` and `pr-rules` to pass on the newest commit. Do not rerun the gate after pushing.

Reviewed work with passing checks squash-merges to `staging` through its pull request once the required checks pass; never push to `staging` or `main` or bypass their rules. Never ask for an in-game test before merging: list client-only checks as untested for the testers' pass on `staging`, and never claim a render proves no taint. Hosted nightly and release checks are free and need no consent; that does not cover merging, tagging or publishing.

## Release

`main` moves only after the owner's in-game pass on `staging`. Release from `main` once each class completes its crest and cooldown work; hotfixes may release in between. Before any tag, hotfixes included, run `nightly` on `staging` with `commit` set to `main`'s newest full commit id, wait for it to pass, check `main` has not moved, and cite the run. This holds for every tag, `readme-media-<n>` included, even one the owner approved: create the tag only after that run passes. Run `bash scripts/gate.sh release` on that exact commit only when GitHub cannot run `nightly`. Bump versions only in a release, and release only on the owner's word.
