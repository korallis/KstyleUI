# Regression tests

`run-all.sh` runs every `test-*.lua` in this folder from the repository root and prints the last 5 lines of each failing test. Tests run in parallel, `JOBS` at a time (default: the worker slot count below; with no worker slots, every CPU on a GitHub-hosted runner and the default count anywhere else), never more than the machine-wide worker slots allow (below) or the run's memory pool admits (below), and report in file order; a test must write only to its own temporary paths. `run-all.sh` starts `run_all.py`, which does the work.

```bash
bash Tools/regression/run-all.sh                            # every file, as the release gate runs them
bash Tools/regression/run-all.sh --affected origin/staging  # only the files a change can reach
bash Tools/regression/run-all.sh --shard 2/4                # slice 2 of 4, to split the files across runs
bash Tools/regression/run-all.sh --affected origin/staging --list # preview without running tests
bash Tools/regression/run-all.sh test-layout-tag-budget.lua     # explicit files, still using shared slots
```

To see a failing test's full output, run that test alone, for example `lua5.1 Tools/regression/test-taint-scan.lua`.

Run the tests from the root of a git checkout. `test-fs.lua`, `test-lua-runtime.lua`, `test-lua-source.lua` and `test-shell-guard.lua` read the files git tracks through `fs.tracked` (`git ls-files`). In a `git archive` export or a copied tree, below the root of another clone, or without git on PATH, they fail with an error that says which. Because they scan every tracked Lua file (the shell guard skips `Tools/regression/fixtures/`), `test-shell-guard.lua` and `test-lua-source.lua` judge any new or changed test file too (the shell only through `fs.lua`, no `io.lines` or `io.input`, and `io.open` only with a literal binary mode), and `gate.sh` in its default fast mode runs no tests: run both by hand before pushing a change under `Tools/`.

## HUD reach gate

`test-hud-reach*.lua` runs the full live HUD in both HUD styles (Frames and Medallions), the three role layouts and both arrangements across the four required screens and the existing layout edge cases (378 combinations for the roles; the Birg files below add their own). It checks visible ornaments, labels, mouse targets and empty-slot reservations against the screen margin and each other. The commented stacking allow list is in `hud_reach_lib.lua`; failures name the pair and the placement fix. `test-hud-saved-columns*.lua` also reloads off-screen and valid player/target positions in every style at the four required sizes, including ultrawide Centred and Spread at scale 0.6, and asserts Store is unchanged. `test-hud-reach-medallions-birg*.lua` and `test-hud-reach-frames-birg*.lua` run the same check on the Birg layout under each of the two styles (under Frames it is DPS), split by screens and cases to stay inside the CPU budget; a layout of its own drawn in its own style takes no waiver for its invisible bars 1 and 2. The normal Lua suite finds these files, so `bash scripts/gate.sh lua` runs the ones the change reaches, and `lua5.1 Tools/regression/<file>` runs one. Bare `bash scripts/gate.sh` is lint only and runs none of them.

## Modes

The `checks` workflow runs the files a pull request or push reaches with `--shard I/8 --affected <base>`, none for a change no Lua test can see; the `nightly` workflow runs every file and records what each loads, and a `checks` run for anything but a pull request, such as a push to `staging`, saves the records that hold at its commit under a key that starts with that commit. Each slice also writes to `KSTYLEUI_DEPS_TRACED` which slice it was, every test it ran and the records it traced. A test a slice ran keeps only the record that slice traced, never a restored copy: a restored record's hash covers only what it lists, so it can hold while missing a file the new trace read. A test that passed with no readable trace keeps none, and nothing is saved unless every slice's file is there. A slice that could not write its file uploads a marker the merge rejects instead, so a rerun slice always replaces its earlier upload. A pull request restores the records saved for its merge base when that commit's run saved any, and otherwise the newest saved, such as while the run of the push it is based on is still going. The checks workflow sets `KSTYLEUI_DEPS_VERIFY=1`, which keeps a restored record only while every file, listing and tracked name it read is unchanged, each file the change edits as its merge base holds it except a module's TOC or XML, so a record from an older commit never leaves a test out and the change's own edits do not cost the records of the tests they reach. `bash scripts/gate.sh lua` runs `--affected` locally. Functional tests, instruction budgets, memory limits and hang guards fail on every computer; CPU-time overruns print a warning.

| Option | What it runs | Last line |
| --- | --- | --- |
| none | Every `test-*.lua` | `passed N, failed M` |
| `--shard I/N` | Slice I of N of the files; prints `shard I/N: X of Y test files`. | `passed N, failed M` for the slice |
| `--affected [BASE]` | The files that load something changed against BASE (default `origin/staging`) | `passed N, failed M (affected mode: X of Y test files ran; the other Z did not; the nightly run runs them all)` |
| `--margins` | The files one at a time, then the files within 20% of a budget | `passed N, failed M` |
| `--write-weights` | Every file, then writes `weights.json` | `passed N, failed M` |
| `--list` | Prints selected paths without needing Lua, taking slots, checking locales or writing records | `N test files selected; no tests run` |
| explicit filenames or `Tools/regression/test-*.lua` paths | Only those tests, with normal slots and budgets | `passed N, failed M` |

`--shard`, `--affected` and `--margins` can be combined with each other, but none of them with `--write-weights`. A shard exits 0 only when its own files pass.
Explicit files cannot be combined with `--shard`, `--affected` or `--write-weights`. `--list` previews any selection but cannot write weights.

### Shards and weights

`weights.json` holds each file's time in seconds, and `peaks.json` its peak memory in MB, on the GitHub-hosted Linux runners that run the `checks` and `nightly` shards, four files at a time or, for a long file (below), beside one other. So a refreshed time mixes those two levels: a long file recorded beside one other can drop under the 40 s line and run four at a time on the next refresh, which the line's margin allows. `--shard` puts the heaviest remaining file in the lightest slice, balancing predicted test time. A file with no weight counts as the median, so a new test file needs no entry and a stale entry does no harm. Every run hands its workers the heaviest files first. Refresh both from a recent `nightly` run when the slices drift apart (its `lua I/8` jobs end more than a minute apart); no extra suite run is needed. Replace `RUN_ID` below with the nightly run's ID. This one command imports the per-file wall times and peaks, rejects an incomplete log and drops deleted tests:

```bash
gh run view RUN_ID --log | python3 -c 'import json,re,sys; from pathlib import Path; tests={p.name for p in Path("Tools/regression").glob("test-*.lua")}; rows={n:(float(w),int(m)) for n,w,m in re.findall(r"usage: (test-\S+\.lua) cpu=\S+ wall=([0-9.]+) peak_mb=([0-9]+)",sys.stdin.read())}; assert tests <= rows.keys(), "Incomplete log: every current test needs a usage line"; [Path("Tools/regression/"+f).write_text(json.dumps({n:v(rows[n]) for n in sorted(tests)},indent=1)+"\n",encoding="utf-8",newline="\n") for f,v in (("weights.json",lambda r:round(r[0],1)),("peaks.json",lambda r:r[1]))]'
```

`bash Tools/regression/run-all.sh --write-weights` writes both files from a full local run, but a Mac's times and peaks are not the hosted runners'; prefer the nightly log. Weight refreshes are not part of a pull request's checks. The 2026-12-02 refresh took the times from `checks` run [46986869949](https://github.com/korallis/KstyleUI/actions/runs/46986869949), every file four at a time, and each file's worst peak from that run, nightly run [46803206659](https://github.com/korallis/KstyleUI/actions/runs/46803206659) and `checks` runs [46975509810](https://github.com/korallis/KstyleUI/actions/runs/46975509810) and [46964624599](https://github.com/korallis/KstyleUI/actions/runs/46964624599). The older Mac weights covered 775 of 1,288 files and left the nightly slices up to 23% apart; times taken two at a time left the four-at-a-time slices 25% apart, because sharing a CPU core slows some files more than others.

**Memory.** A run's memory pool is the machine's physical memory less 1536 MB (half of it on a machine with under 3 GB), or `KSTYLEUI_MEMORY_MB` when set; `KSTYLEUI_MEMORY_MB=0`, or memory the runner cannot read, turns it off. Each test file reserves its `peaks.json` peak plus 20%, at most the 4096 MB memory budget, or that budget when it has no entry, and starts only while its reservation fits beside those of the files running, or when none runs. Workers take the files heaviest first by time; a worker that cannot fit its next file waits for room, so a lighter file queued behind it may start first on another worker. Reservations are estimates from earlier runs, and the pool counts only its own run's files: two runs on one machine each budget the whole pool. A GitHub-hosted runner has 4 CPUs and 16 GB, and the heaviest files peak near 3.7 GB, so four at once could otherwise run it out of memory; on run 46986869949 no file waited. The line that starts `N at a time; memory:` gives the pool, and the summary says how long files waited for it.

Five equal-weight Mac slices let the six-slot host process three while the four-slot host processes two. The two runners on the six-slot host share its existing machine-wide locks. Three equal slices give that host twice the work of the four-slot host; four slices still cannot divide work in the hosts' 3:2 capacity ratio.

The AMD pilot on 2026-11-20 kept PR Lua on hosted runners: the full 839-file suite at `164b2cc3` took 388.4 s with 12 slots and 351.8 s with 16 slots, and both runs failed the existing `test-perf` and `test-perf-frames` CPU headroom checks. Against the same tree's Mac run, AMD/Mac per-file CPU ratios for 351 files using at least 2 Mac CPU seconds ranged from 0.77 to 2.61 (12 slots) and 0.82 to 4.06 (16 slots). A single fatal AMD CPU factor is not justified by those samples. No budget or guard was changed.

### Affected mode

`--affected BASE` compares the working tree (staged, unstaged and untracked files included) with the merge base of BASE and HEAD, and runs the test files whose record meets a changed file. It prints how many files it runs and why each one runs.

When a changed file is an addon `.lua` file (anything outside `Tools/` and `docs/`) or is under `Tools/locale/`, `--affected` also runs `python3 Tools/locale/strings.py check`, which is the cheap part of `test_locale_strings` in the Python suite. A failure prints `FAIL locale`, each problem and the fix (`python3 Tools/locale/strings.py sync`, then commit `Tools/locale` and `Core/Locales`), and counts as one failed file. A change that touches neither skips it.

What a test file loads comes from running it, not from its name. `trace.lua` is loaded before the test through `LUA_INIT` and writes each file the test opens for reading (`io.open`, `io.lines`, `dofile`, `loadfile`) and each listing it makes through `fs.lua`, the only file that runs shell commands (`test-shell-guard.lua`). `affected.py` turns that into a record per test file:

- **files:** the files read. A change to one of them selects the test. The test file itself counts.
- **idle:** the language files (`Core/Locales/<code>.lua`) that `load_files.lua` ran only in an environment with no `GetLocale`. Each returns on its first line there (`test-locale-early-return.lua` checks it), so a change to one does not select the test. A test that sets a game language, or opens the file itself, has it under files and runs.
- **listings:** the folders a test listed with `fs.list`, each with its glob (`KstyleUI_*`, `Tools/render/scenes/gallery_*.lua`). A name that appears or disappears in the folder selects the test: an added or deleted file there, or a file in a new or removed subfolder whose name the glob matches.
- **names:** the patterns a test passed to `fs.tracked` (`git ls-files`). An added or deleted file that matches selects the test.

Each record carries a hash of its test file, so a record made from another version of the test (another worktree changed it) does not count and the test runs. The records live in the working copy's own git folder, `kstyleui-regression-deps.json` beside its `HEAD` (`git rev-parse --absolute-git-dir` names the folder; `KSTYLEUI_DEPS_CACHE` moves the file), so a run in another working copy on another branch never replaces them. A working copy with no records yet starts from `~/.cache/kstyleui/regression-deps.json`, which every run also updates, so its first run is not a run of every file. It takes only the records whose files it holds byte for byte and whose listings and tracked-name patterns answer the same names, files and folders told apart (each record's `seen` hash): a record made on a tree where one of them differed may name the wrong files, so that test runs. A test file that passes is traced and its record is replaced; a test file that fails keeps its old record, or has none and runs next time. Where records are weighed (`KSTYLEUI_DEPS_VERIFY=1`, or a new working copy starting from the shared copy), each file the change edits counts as the merge base holds it, an added one as no file: a record stands when its test read the same at the base, and the edit still selects that test. A module's TOC or XML counts as it is now, because the module rule below would not select a test that read it: a record that read a changed one is left out and its test runs. The first note says how many saved records were kept; a test whose record was left out runs with `its saved record is out of date`. Delete both files to rebuild every record; the next `--affected` run then runs and traces every test file.

The choice is conservative in these cases:

- A test file with no record, or whose saved record is out of date, runs.
- Environment helpers (`*_env.lua`) use the per-test read records. If any selected test's record is missing or stale, an environment change falls back to every file. With complete records, the audit's `worldmap_roads_env.lua` change selects 17 of 834 tests instead of 834, including all 14 mandatory source guards.
- Every file runs when a changed file is one of `SHARED_PATHS` in `affected.py` (the runner, `trace.lua`, `fs.lua`, `stubs/`, `load_files.lua`, `toc_files.lua`, `.luacheckrc`), or when 10 or more test files, and at least half of them, load the changed file. Stub changes stay conservative: read records cannot attribute individual stub functions. In practice a change under `Core/` runs everything, except an edit to a language file, `Core/Locales/<code>.lua` (see idle above); adding or deleting one still selects every test that loads it.
- The source guards in `GUARDS` (the scanners and loaders that read the whole tree) run on every affected run, even when nothing they read changed.
- A module's own TOC or XML only lists that module's files, so a change to `KstyleUI_<Module>/*.toc` or `*.xml` selects the tests that load that module's Lua files, not every test that walks the TOCs. No check holds a module's XML to its own folder, so weighed records never rely on this: every test that read the changed TOC or XML also runs.

What it cannot see: a file a test reads through a path it builds at run time is recorded when the test last passed, not when it will next run; a dependency that appeared after the record was made is missed until the test runs again. The record also cannot see files outside the repository; no test reads one. The `nightly` workflow runs every file each night and on the commit of every release tag, or `bash scripts/gate.sh release` does on that commit when GitHub cannot run `nightly`, so a miss here is caught there, and an affected run says so on its last line.

It uses `JOBS` files at a time, the worker slot count below by default, as do the full run and the release gate. On a GitHub-hosted runner (`CI=true`, `RUNNER_ENVIRONMENT=github-hosted`) every run asks for all the CPUs, since nothing else runs there; the memory pool above still holds it. Its 4 CPUs share cores: four files at once each ran about 1.4 times slower than two did (run 46986869949 against nightly 46803206659), and on a slower runner the longest file took 114.7 s against its 120 s hang guard (a CPU allowance over 24 s lengthens it; the guard is unchanged). So there a **long file**, one whose `weights.json` time is at least 40 s (a third of the 120 s guard), runs beside at most one other file, as two files ran before; while a long file runs no other file starts beside two, and while one waits no short file starts, so short files cannot hold it back. 64 files are long. The threshold sits low enough that a file run four at a time stays well inside the guard whichever way its next refresh records it. `JOBS=2` in the workflow restores two at a time for every file.

## Worker slots

Every run takes a **worker slot** per test file, so all local runs together use at most the slot count, which follows the machine: three quarters of the CPUs, and no more than three quarters of the memory holds at 1536 MB a file (about the 90th percentile of `peaks.json`, 1545 MB over the 1287 test files it held on 7 December 2026), never under 2. The last quarter stays free for the game and builders. On an 18-CPU, 128 GB Mac that is 14 slots, set by the CPUs; memory sets it only on a machine with under 1.5 GB per CPU. The release gate uses the same count. `KSTYLEUI_SLOTS` sets the count. CI skips worker slots and never reads `KSTYLEUI_SLOTS` unless the runner is self-hosted. A run also has no slots when `KSTYLEUI_SLOTS=0` or its slot folder cannot be used (below). The run's width comes once from the slots it actually got: with slots it is `JOBS` held to the slot count, else the slot count; with none it is `JOBS`, else every CPU on a GitHub-hosted runner and the default count anywhere else, never `KSTYLEUI_SLOTS`. The width is read only after the busy-slot refusal, the interpreter check and the CPU allowance check, so an invalid `JOBS` never hides them. A machine can keep its own counts in `~/.config/kstyleui/gate.env`, or in the file `KSTYLEUI_GATE_CONFIG` names: `KEY=VALUE` lines for `KSTYLEUI_SLOTS`, `JOBS` and `KSTYLEUI_PY_JOBS` (the Python suite's width), each with an optional leading `export`; an `export KEY` line with no `=` sets nothing, as in a shell. Both runners read it through one reader, `runner_platform.GateSettings`; `run-all.sh` and `gate.sh` leave it to the Python they start. The file is read, never run, and a count from it applies only when that variable is empty or unset in the environment, so a shell or agent started before the file changed still gets this machine's counts. Each run reads the environment as it starts and the file at most once, the first time it reads a count the environment leaves empty or unset, so a run whose counts all come from the environment never opens the file. A count is checked only when the run reads it. The last line for a key wins, as in a shell. A run stops with exit 2 before any test, and the gate fails, when the file it reads is there or named but cannot be read, has a carriage return anywhere (Windows line ends included: save it with LF line ends) or text that is not UTF-8, or when a count it reads, from the environment or the file's last line for that key, is not a whole number of at most four ASCII digits at or above its minimum (0 for `KSTYLEUI_SLOTS`, 1 for the others). A count the run does not read never stops it: the other runner's, `KSTYLEUI_SLOTS` in CI off a self-hosted runner, or `JOBS` with `--margins`. A line that names none of the three keys is reported on stderr and ignored; only a missing default file is silent. Reports name the file and line number, never the line's text. A run waits and polls when every slot is held; waiting does not consume a test's CPU budget.

The **Beast speed rule** refuses a local selection of more than 150 files when another run holds a shared slot. Preview with `--list`, pass explicit files to keep work focused, or set `KSTYLEUI_FULL=1` to force the selection. Explicit files still take shared slots. CI bypasses admission, including self-hosted CI.

Each slot is a lock file, `~/.cache/kstyleui/worker-slot-N.lock` (`KSTYLEUI_SLOT_DIR` moves the folder), held with nonblocking `flock` on POSIX or `msvcrt.locking` on Windows. When the folder or a lock file cannot be opened, for example a file where the folder should be, a read-only folder or a folder where a lock file should be, the run prints `worker slots: off, cannot use <folder> (<error>)`, takes no slots and runs at the width a run without slots has (above). The OS releases a crashed or killed runner's locks. A hung runner keeps its slots until it exits or is killed; stop only a runner you started, by its PID. The runner never kills a process it did not start, and nobody needs a `pkill` or a full-suite `lockf`. On a GitHub-hosted runner `CI=true` turns the limit off, because that runner has no other runs. CI's self-hosted Mac runners set `RUNNER_ENVIRONMENT=self-hosted`, so there CI takes slots like any other run on the Mac.

Each completed file prints `progress: N/T test files done`. Each file also prints `usage: NAME cpu=SECONDS wall=SECONDS peak_mb=MB`, including passing files, so run logs contain calibration data. Load averages print `n/a` where the OS does not provide them. The summary reports slot waiting separately from test wall time.

### Python test subprocesses

Python tests that bound a command use `Tools.tests.subprocess_budget.run(..., cpu_budget=N)` instead of `subprocess.run(..., timeout=N)`. A test that starts a runner gives it `subprocess_budget.runner_environment(...)`, which leaves out the host's CI variables, counts, `KSTYLEUI_RELEASE` and `KSTYLEUI_FULL` and names no gate config, so the test sees the same runner on a developer's Mac and on a GitHub-hosted runner. Their existing limits are CPU seconds, with a separate wall-clock hang guard of `max(120, 5 * N)` seconds. Child accounting reuses `runner_platform.wait`: `wait4` on POSIX and `GetProcessTimes` on Windows. Windows accounts for the direct child; POSIX also includes descendants that child waited for. Shell-launcher tests retain the hang guard on both platforms. Captured input and output use temporary files so pipe buffers cannot deadlock the accounting wait.

Every command prints measured CPU and wall time. Failed commands include those measurements with their captured output; `CPU budget exceeded` says to make the test cheaper, while `hang guard` identifies the independent wall limit. CPU overruns fail on Mac CI and warn elsewhere, as in the Lua runner; missing CPU accounting fails on Mac CI rather than substituting wall time. LuaJIT reports `not budgeted` and still has the 120-second hang guard. `test_subprocess_budget.py` exercises an actual hung child with a shortened guard, checks the production floor and multiplier separately, and rejects fixed `subprocess.run` timeouts in Python tests with the replacement command in its failure message.

### Margins

`bash Tools/regression/run-all.sh --margins` runs files serially and lists those using at least 80% of their CPU or peak memory budget. Wall time does not determine this list. Runs without a CPU budget still report peak-memory margins. Allowance removal is a dedicated serial `--margins` calibration review: propose deleting a line only when the file is below 16 CPU seconds on every sampled Mac. Normal shard runs never expire an allowance from a single fast sample. LEE-5827 owns reducing these files and removing the lines; the list may only shrink.

## Show and hide scripts

As the client does, the stub runs `OnShow` on a frame that becomes visible and on each shown frame under it, and `OnHide` on a visible frame that hides and on each shown frame under it. Whether the frame was visible is read from the stub's own fields, so the check makes no widget call: `path_budget.lua` counts widget calls, and the client makes none here. A test needs no hand-run `OnHide` after a `Hide()`; a second call runs the handler twice. A fixture that hides a frame through a secure driver (`RunStateDrivers`) gets the same scripts, so an action bar's pet bar hides with no pet out, and the stance bar with no forms, as in the client (`test-actionbars-medallions-panels`).

## Interface size in tests

`Stubs.NewEnv` takes a `size` option: the Appearance page's Interface size the addon starts at. It is 1 by default, so a root unit is a whole number of pixels on the stub screens and a module test can measure exact unit sizes; `load_files.lua` applies it once `Core/Appearance.lua` registers its defaults. Pass `size = "default"` to test the size KstyleUI ships (`Scale.DEFAULT_USER_SCALE`, 16 / 19), as `test-hud-scale.lua`, `test-appearance.lua` and the owner's screen in the setup tests do. The render scenes always use the shipped size (`Common.ForceScreen`). The Lumen layouts are drawn on the shipped canvas (`Setup.Layouts.HEIGHT`) whatever the size.

Reference-unit fixtures isolate the fit cap: `load_files.lua` supplies their unrestricted 1.5 maximum. Pass `fit = true` to exercise the production preset-fit calculation, which sizes Auto alone: a numeric size is a chosen size and applies without it. `size = "default"` and render scenes enable it automatically. `test-setup-collisions.lua` explicitly opts into it across nine screens, Auto and three chosen requests, and all three presets. `test-pixels.lua` checks unbounded pixel arithmetic; `test-text-pixels.lua` builds modules once and drives live display/size changes through production fit and restyle callbacks. Its optional `STUB_ENVS` collector and `STUB_FONT_ORIGINS` marker distinguish addon setters from scene stand-ins: engine-sized world numbers and manually copied chat lines are not addon font setters.

## Strict stubs

`Stubs.NewEnv({ strict = true })` makes the stub refuse to pass silently. A method it has not modelled raises and names itself. So does a value the client answers that the pinned source does not document, no one has measured, and nothing models, and the error carries the client lines that measure it. Model a value from the pinned source, `UI.xsd` included, or from a client measurement. Any other environment carries on and answers what it stores. `test-skins-gamemenu-hover-font.lua` runs strict. Stand-ins that need a Blizzard font take it from `blizzard_fonts.lua`, which builds it as its XML does.

`TEST_DEFAULT_LOOK` in `stubs/wow.lua` is the one exception. It holds test-only values, not yet measured in the client: the look a fresh Font, FontString or EditBox shows (white text, a clear shadow at 0,0, spacing 0, centred, left for an edit box), the rule that `SetFontObject` replaces every field the font object defines, and under `Engine` the colours Blizzard's XML takes from the engine. So far that is `NORMAL_FONT_COLOR`, the yellow of `GameFontNormal` and `GameFontNormalSmall` (`env.EngineLook`; `blizzard_fonts.lua` marks them). The lines that measure them sit beside the table, and `test-stubs.lua` pins it. This look model answers only in a strict environment (`NewEnv({ strict = true })`, today the game menu regression and `test-stubs.lua`). A loose one answers nil for a look that nothing in the string's font object chain set, and its `SetFontObject` hands over only the face. Both kinds read a look the font object chain does set through to the string, as the client draws it; before that read-through a loose string answered nil for it too. So no pin or ceiling of a loose test rests on an unmeasured value, and measuring one moves only the strict tests. Shipped code must not depend on these values: the game menu regression also passes with every value changed and with the opposite hand-over rule. Replace an entry with its measured value once someone runs those lines in the client.

## State fonts

A button draws its label in its disabled font while disabled, its highlight font while the pointer is over it or its highlight is locked, and its normal font otherwise, over any font set on the label itself. `stubs/wow.lua` swaps the font on `Enable`, `Disable`, `LockHighlight`, `UnlockHighlight`, `SetButtonState` and `env.PointerOver(button, over)`; `widget_env.lua`'s `W.Enter` and `W.Leave` call the last.

The client has not said whether that swap runs a Lua hook on the label's `SetFontObject`. `Stubs.NewEnv` skips the hook by default, the inferred client rule, and runs it with `stateFontHooks = true`. `test-stubs.lua` holds a positive control for each mode. `test-skins-button-state-fonts.lua` walks every window under the default rule and `test-skins-button-state-fonts-hooks.lua` under the other, each in a process of its own to stay inside the CPU budget. The `statefont` spike (`Tools/spikes/KstyleUI_Spike/README.md`) measures which rule holds; once it answers, delete the other mode.

`test-skins-button-state-fonts.lua` walks every button of each skin registry window through rest, hover, pushed, leave, disabled, skin off and back on, a text-size change, a profile change and reopen. It checks each state against `Tools/data/skins_button_looks.lua`, the colour, shadow, spacing and justification recorded before the fix. With the skin on, the face and size must equal the rest state, and each state font the skin installs carries the label's shadow, spacing and justification; with it off, through a reopen and a text-size change, the label shows Blizzard's own state font, and a button that gave its fonts back keeps the look it had at rest through the pointer and Enable or Disable, because the skin writes nothing to it while off. The skin makes three font objects for each button that holds its fonts and no more, since the client never frees them. After an intended look change, run `lua5.1 Tools/regression/test-skins-button-state-fonts.lua --record` to rewrite the file, and explain the change in the pull request.

`test-skins-button-font-owners.lua` (label hooks skipped) and `test-skins-button-font-owners-hooks.lua` (label hooks run) run the cases where the owner decides, each rule in a process of its own so each file stays inside the CPU budget: a button made while its window's skin is off, a colour Blizzard gives a label while off, the quest log's buttons inside the world map with either switch turned first or with the quest log off since login (window spacing on and off, and with the map's frames arriving when its addon loads, as a load-on-demand window's do), the pointer over a button and a tab of the core skin's and of the Part B kit's while their skin is off, each window registered once however many addons load, a popup button swept before its popup registers (window spacing off), a new button in the window the spellbook and talents skins share, turning the skin off with a button disabled while its state reads secret or with its highlight locked, and, with the window's skin or the Skins module turned off, another addon's font for a state (one the button had, set with the pointer away and over it, and one its template left empty) and the skin's normal font that another addon copies into the highlight slot while the skin is on or writes back once it is off. A test sets `button._secretButtonState` for the ButtonState secret aspect, under which the stub's `IsEnabled` answers a secret, as Forever's does; `test-stubs.lua` holds its control.

Each stand-in button's state fonts come from Forever's XML at the commit `Tools/data/forever_api_contracts.json` pins. `Tools/data/skins_button_sources.tsv` says where Forever makes each button: an element (`file:line`), a template, or `none` with the reason. To regenerate the data, check out `Gethe/wow-ui-source` at that commit and run:

```bash
python3 Tools/build/gen_button_fonts.py <wow-ui-source>/Interface/AddOns
```

With `--check`, it exits 1 when the committed file is stale. The test also compares the runtime buttons with the data in both directions, so a button the registry skins without a row, or a row with no button, fails it.

Three stand-in windows have no rows, because no label there can change under the pointer. Forever gives the loot window's and loot rolls' buttons no state font (`Mainline/LootFrame.xml`, `Mainline/GroupLootFrame.xml`). The spellbook's category tabs are icon tabs with no text (`Camelot/SpellBook/Blizzard_SpellBookFrame.lua:124`, `AddIconTab`). Forever hides the spells window's own tab system (`Camelot/Blizzard_PlayerSpellsFrame.lua:57`). A new stand-in button in another window needs its row.

## Property tests

Three test files check properties on random cases instead of fixed ones. `property_lib.lua` makes each case from a seed and the case number with its own generator (Park and Miller's, exact in both Lua 5.1 and LuaJIT), so the same seed and case give the same case on every machine.

| File | Property | Default cases |
| --- | --- | --- |
| `test-property-layout.lua` | At random screens from 1024 x 768 to 7680 x 2160 (4:3, 3:2, 16:10, 16:9, 21:9 and 32:9, and ratios between), Interface sizes, HUD widths, both HUD styles and arrangements, the three role layouts (Birg's places are checked on fixed screens by `test-layout-birg.lua`) and random optional bars, every element Layout places from its defaults (stand-ins of each element's footprint, bar 2 split under Orbs as `Bar:Layout` does, and the quest card) lies on screen with its edges on whole physical pixels, the orbs (placed and clamped as `Orbs.lua` does) lie on screen, and no two elements the fit check keeps apart overlap, the orbs included. | 60 |
| `test-property-pixels.lua` | At random screens and sizes, `Scale.Pixel(1)` is one physical pixel, `Scale.Snap`, `Geometry.Align`, `Geometry.SnapSize` and `Widgets.Snap` give whole pixels and snap a snapped value to itself, no positive size snaps below one pixel, and `Scale.Nearest` gives a whole size step inside the allowed range. | 100 |
| `test-property-migrations.lua` | Random saved data (missing keys, wrong types, damaged profiles and layouts, any version) loads without an error at the current version (newer data keeps its own), loads again unchanged, and each migration run twice on data aimed at the fields it reads changes nothing the second time. | 80 |

These environment variables steer them:

- `KSTYLE_PROPERTY_ITERATIONS`: the number of cases. The defaults keep each file near 5 s under Lua 5.1, well inside the 20 s budget. The nightly verification run sets it high: 2000 for the layout file and the pixel file and 3000 for the migration file take about 3, 2 and 4 minutes under Lua 5.1. `run-all.sh` holds files to its budget, so run the files alone with `lua5.1` for that.
- `KSTYLE_PROPERTY_SEED`: the seed, a whole number. The default, 20261114, keeps every pull request's run the same; the nightly run passes a new one each night.
- `KSTYLE_PROPERTY_CASE`: run that one case alone.
- `KSTYLE_PROPERTY_ALL=1`: report every failing case before failing, not only the first.

A failure prints the seed, the case number, the case and the command that runs it again:

```text
property "layout at any screen" failed at case 18 of seed 20261114: actionbars.bar3 overlaps actionbars.pet
  case: 4236x1495 Healer orbs spread, HUD width full, size automatic (...)
  reproduce: KSTYLE_PROPERTY_SEED=20261114 KSTYLE_PROPERTY_CASE=18 lua5.1 Tools/regression/test-property-layout.lua
```

A bug a property finds is filed, and until it is fixed the file's `known` list claims its violations, and only those, by the issue code, so the suite stays green and the run prints `known failure LEE-n` with its first case. Fixing the bug means deleting its entry. The fix also adds the failing seed and case to the file's `regressions` list, which every run checks first whatever its seed, so the case stays covered after the seed changes.

## Interpreter

The tests are written for Lua 5.1.5. With no `LUA` set, `run-all.sh` picks the first of these and prints its choice on the first line:

1. `lua5.1` on the `PATH`.
2. `~/.local/bin/lua5.1` (`lua5.1.exe` on Windows). `bash Tools/dev/install-lua51.sh` builds Lua 5.1.5 on POSIX and installs the SHA-256-checked LuaBinaries 5.1.5 Win64 archive plus luacheck 1.2.0 on Windows; Homebrew has no Lua 5.1.
3. `luajit -joff`, LuaJIT with its compiler off. These runs print `not budgeted`. It is not the same interpreter: it accepts `goto`, and `test-widgets-statusbar` fails its allocation check in about one run in ten under it.

`gate.sh` and `run-all.sh` choose Python in this order: `$KSTYLEUI_PYTHON`, `~/.local/share/wow-dev/venv/bin/python` or `Scripts/python.exe`, `py -3`, `python3`, `python`. Each candidate must run `-c 'import sys'`; a Microsoft Store alias that fails the probe is rejected. The command uses a Bash array, and `KSTYLEUI_PYTHON` exports its resolved executable for child scripts. A quoted `LUA` path may contain spaces and Windows backslashes.

`LUA=luajit bash Tools/regression/run-all.sh` is fast mode, for quick iteration only. LuaJIT's compiler runs some tests 100 times faster than Lua 5.1. A test that took 0.5 s in fast mode took 53 s under Lua 5.1 and pushed CI past its 15-minute limit. Fast mode times do not predict CI, so run without `LUA` before a push.

## Time and memory budget

**No machine enforces CPU time.** The limits below were calibrated on the owner's Mac runners with default PUC Lua 5.1.5, which measured them on every `staging` push until the project stopped running tests on Actions; the calibration tables further down are that record. The default file limit is **20 CPU seconds**. Every run prints a warning naming a file and its measured CPU time when it exceeds its CPU limit; they do not fail for CPU overruns. The **4096 MB peak-memory limit and hang guard fail everywhere**, including interpreter overrides. CPU time is user plus system time: POSIX `wait4` supplies it alongside `ru_maxrss`; Windows `GetProcessTimes` and `PeakPagefileUsage` supply process CPU time and peak committed memory. Peak committed memory cannot be hidden by working-set trimming. Measurements are collected after exit; missing measurements print `n/a` and an explicit `not budgeted` note. Wall time remains in the summary and sharding weights, so the scheduler is unchanged.

The runner still fails a CPU overrun on macOS with `CI=true`, which no workflow sets any more; every other run uses the limits as warning thresholds. `cpu_allowances.tsv` holds the measured LEE-5827 exceptions: name, CPU seconds, ticket, one file per line. Every file whose worst recorded Mac time is **at least 16 CPU seconds** receives an allowance of that worst time plus 25%, rounded up to a whole second. The list currently has 19 files, with every raw worst value and source run in the allowance-input table below. This covers the 10-16% same-runner variation measured by verification; in particular, `test-text-floor.lua` initially measured 19.918132 CPU seconds (25-second allowance); its newer 20.662359-second maximum now receives 26 seconds. With `CI=true` on macOS a listed file fails above its allowance and an unlisted file fails above 20 seconds. On Windows and non-CI runs both overruns are warnings. The runner rejects any added or changed baseline line against `origin/staging` locally or the shallow CI checkout's `HEAD^1`, once the initial approved list has merged; deletions remain allowed. The runner probes `_VERSION == "Lua 5.1"`, `jit == nil`, and the `Lua 5.1.5` release banner before applying CPU thresholds. A probe that fails, gives no answer within 10 seconds, or answers as neither PUC Lua 5.1.5 nor LuaJIT stops the run with exit 2 before any test, because it cannot say which Lua answered. The probe runs without `LUA_INIT`, so a startup script does not change its answer. A non-empty `LUA` override and LuaJIT with or without `-joff` print **not budgeted**; an empty `LUA` counts as unset. The memory limit, hang guard and functional failures still fail those runs. `TEST_TIME_BUDGET` (CPU seconds) and `TEST_MEMORY_BUDGET` (MB) override the limits for runner checks; CI does not set them.

The wall-clock hang guard is **max(120 seconds, five times the file CPU limit)**, including its allowance and platform factor. The 120-second floor applies when a run is not budgeted. POSIX kills the owned process group; Windows kills and waits for the direct test process. Its `FAIL` line gives the CPU seconds the file got and the load when it started: a file the machine starved got a small share of the guard's seconds at a high load, and one that spins got nearly all of them. Tests must limit shell children to short commands. CPU diagnostics and memory failures name the fix: make the file cheaper, use less memory, or split it. Never raise a budget without measured calibration evidence.

Two ways to use less memory leave every check as it was. A file that builds many frames and never reads `frame._calls` can call `env.SetCallLog(false)` in its setup, before the addon loads: the raid card tests do, through `hud_raid_card_lib.lua`, where the call record was most of a 3.3 GB peak. A file that builds a whole HUD several times can call `collectgarbage("collect")` between builds, as `ranged_reach.lua` does, because Lua's collector lets the heap grow to twice what is live before it finishes a cycle. Windows counts committed memory, which on hosted runners came to a median 1.07 times and at most 1.61 times a file's Linux peak, so keep a file well under 4096 MB on Linux.

The perf tests retain per-call clock measurements and allocation checks. Timing budgets and the fivefold PUC Lua 5.1 CPU headroom check fail only with `CI=true` and `RUNNER_OS=macOS`, which no workflow sets any more; timing overruns are informational elsewhere. Windows MSVC `os.clock` measures wall time, so `HeadroomProblem` prints a skip note there; hosted CI and LuaJIT also skip headroom. Allocation checks fail everywhere. Layout selection has a 1,100,000-addon-instruction budget for 200 selections (measured 866,944); nameplate construction has a sampled 180,000-instruction budget per plate over all 40 cold builds (measured 142,443), alongside its existing frame and region caps. The instruction helper counts exactly by default; these 40 builds sample every 100 instructions, as `path_budget.lua` already does, to keep the measurement itself within the file CPU limit.

### Per-path noise calibration (2026-11-17)

Every `test-perf*.lua` budget lives in `Tools/regression/perf/*.lua`. Keep the fivefold PUC Lua 5.1 CPU headroom check unchanged; calibrate each budget to at least **5 x the worst observed per-call time x 1.25**. Round increases up to the next 5 microseconds and retain an existing budget when it already meets that minimum. This calibration raises 15 budgets and retains 39; allocation checks, file CPU allowances and other limits are unchanged. Keep LEE-5831 on the Skins quest-update budget.

Recent staging/PR `checks` logs inspected: [44005345315](https://github.com/korallis/KstyleUI/actions/runs/44005345315), [44000011724](https://github.com/korallis/KstyleUI/actions/runs/44000011724), [43998377644](https://github.com/korallis/KstyleUI/actions/runs/43998377644), [43996582309](https://github.com/korallis/KstyleUI/actions/runs/43996582309), [43995158154](https://github.com/korallis/KstyleUI/actions/runs/43995158154), [43993106012](https://github.com/korallis/KstyleUI/actions/runs/43993106012), [43987318285](https://github.com/korallis/KstyleUI/actions/runs/43987318285), [43984790448](https://github.com/korallis/KstyleUI/actions/runs/43984790448), [43981688505](https://github.com/korallis/KstyleUI/actions/runs/43981688505). The harness prints only the last five lines of failing tests and deletes its temporary output, so passing paths have no recoverable per-call samples in those logs. The CI column below records every available per-path maximum, including the 218 us target-change failure and 1313.46 us quest-update failure in PR #431 (rounded up to 1314 us for calibration); a dash means no per-path timing was logged. The target-change diagnostic rounds to three significant figures. These CI observations also enter the worst-time calculation.

To supply all 54 paths, run each of `test-perf.lua` (core), `test-perf-frames.lua` (frames), `test-perf-hud.lua` (hud) and `test-perf-skins.lua` (skins) directly and serially, five times per file, with `~/.local/bin/lua5.1` (PUC Lua 5.1.5) on the CI-class Mac mini. These samples used a fresh temporary clone of `staging` at `f083193cbf33b11a0f13ec0f6bbbec04245647ca`; the clone was deleted afterward. The table uses the worst of the five reported times, each already the harness's fastest round/attempt. Original budgets were retained during sampling, so some samples correctly reported insufficient headroom. Sample IDs below are `file group/sample number`; all times are CPU microseconds per call, and the budget covers the larger of the Mac sample and available CI time.

| Path | Worst Mac us | Sample | Worst logged CI us (run) | Budget us |
| --- | ---: | --- | --- | ---: |
| Glow Start and Stop | 3.68 | core/4 | - | 30 |
| StatusBar SetBarColor | 1.89 | core/5 | - | 15 |
| StatusBar SetBarTexture | 0.64 | core/1 | - | 10 |
| Effects Claim and Release a place | 0.81 | core/5 | - | 20 |
| Effects Allows at the current level | 0.70 | core/4 | - | 20 |
| Effects Burst into the 3D pool | 5.56 | core/1 | - | 120 |
| Effects vignette UNIT_HEALTH | 0.68 | core/3 | - | 20 |
| ActionBars ACTIONBAR_UPDATE_COOLDOWN | 19.39 | core/2 | - | 125 |
| ActionBars PET_BAR_UPDATE_COOLDOWN with a pet, tray card unchanged | 33.89 | core/1 | - | 215 |
| ActionBars pet appears and leaves in combat, tray card kept | 35.98 | core/5 | - | 750 |
| ActionBars key press flashes a slot | 0.97 | core/1 | - | 20 |
| ActionBars SPELL_ACTIVATION_OVERLAY_GLOW_SHOW and HIDE on a slot | 70.44 | core/5 | - | 445 |
| ActionBars Medallions ready flash on a slot | 6.47 | core/1 | - | 120 |
| ActionBars Medallions hub ring UNIT_POWER_UPDATE | 0.69 | core/1 | - | 20 |
| CombatText UNIT_COMBAT | 37.95 | core/2 | - | 250 |
| Cooldowns UNIT_AURA | 22.41 | core/3 | - | 160 |
| Cooldowns SPELL_UPDATE_COOLDOWN | 13.16 | core/1 | - | 85 |
| DataBars PLAYER_XP_UPDATE at Full, label unchanged | 12.63 | hud/2 | - | 300 |
| DataBars experience painted at Full, label unchanged | 6.43 | hud/1 | - | 150 |
| DataBars experience painted at Full, the label's width changes | 6.34 | hud/5 | - | 1400 |
| GroupFrames UNIT_HEALTH | 12.87 | core/1 | - | 90 |
| GroupFrames UNIT_FLAGS | 8.79 | core/4 | - | 55 |
| Meters threat Update | 28.98 | core/5 | - | 300 |
| Meters damage refresh, raid of twenty | 422.92 | core/1 | - | 2645 |
| Minimap clock tick at Full | 4.85 | hud/1 | - | 50 |
| Minimap zone change at Full, the name's width changes | 5.31 | hud/2 | - | 400 |
| Minimap face layout at Full, the card and its brackets placed again | 2.33 | hud/2 | - | 1000 |
| Nameplates UNIT_HEALTH | 4.16 | frames/1 | - | 30 |
| Nameplates UNIT_SPELLCAST_START | 3.93 | frames/2 | - | 50 |
| Nameplates SPELL_UPDATE_COOLDOWN while casting | 0.79 | frames/1 | - | 20 |
| Nameplates interrupt readiness flipping under three casts | 1.64 | frames/2 | - | 80 |
| Nameplates PLAYER_TARGET_CHANGED over three casting plates | 4.15 | frames/3 | - | 200 |
| Nameplates PLAYER_TARGET_CHANGED over forty plates with their overflow ghosts | 47.32 | frames/3 | - | 2000 |
| Nameplates NAME_PLATE_UNIT_ADDED recycling a plate among forty | 34.80 | frames/3 | - | 400 |
| Nameplates cast start and stop on one plate among forty, later casts | 9.38 | frames/2 | - | 110 |
| Nameplates raid mark onto a plate among forty, then its first cast | 36.54 | frames/1 | - | 300 |
| Nameplates forty-plate pull | 2126.25 | frames/1 | - | 17000 |
| Nameplates target change between two plates among forty, brackets | 107.44 | frames/2 | - | 1000 |
| Nameplates QUEST_LOG_UPDATE with a plate | 3.39 | frames/2 | - | 25 |
| Nameplates UNIT_FLAGS while casting | 5.87 | frames/2 | - | 40 |
| Skins quest card QUEST_LOG_UPDATE, 25 quests | 1308.14 | skins/3 | 1314 (1313.46 rounded up; [44005345315](https://github.com/korallis/KstyleUI/actions/runs/44005345315)) | 8215 |
| Skins quest card QUEST_LOG_UPDATE, 25 quests, an item button up | 507.91 | skins/4 | 497.91 ([43998377644](https://github.com/korallis/KstyleUI/actions/runs/43998377644)) | 3175 |
| Tooltips GameTooltip shown for two units of different size: the card resized and shown whole | 186.92 | core/3 | - | 1170 |
| UnitFrames UNIT_HEALTH | 7.94 | frames/1 | - | 50 |
| UnitFrames UNIT_HEALTH on the player: loss band, hit flash, spark and low-health curve | 9.13 | frames/2 | - | 60 |
| UnitFrames UNIT_POWER_UPDATE | 4.42 | frames/2 | - | 25 |
| UnitFrames UNIT_FLAGS | 11.23 | frames/2 | - | 95 |
| UnitFrames UNIT_THREAT_LIST_UPDATE | 1.97 | frames/5 | - | 15 |
| UnitFrames UNIT_THREAT_LIST_UPDATE for another unit | 1.03 | frames/1 | - | 10 |
| UnitFrames UNIT_SPELLCAST_START | 10.94 | frames/2 | - | 80 |
| UnitFrames target change at Full, rank changes | 209.78 | frames/3 | 218 ([44000011724](https://github.com/korallis/KstyleUI/actions/runs/44000011724)) | 1365 |
| UnitFrames Orbs UNIT_HEALTH | 4.37 | frames/2 | - | 30 |
| UnitFrames Orbs UNIT_POWER_UPDATE | 2.54 | frames/1 | 2.38 ([43993106012](https://github.com/korallis/KstyleUI/actions/runs/43993106012)) | 20 |
| UnitFrames Medallions cast flash | 6.59 | frames/2 | 6.36 ([43993106012](https://github.com/korallis/KstyleUI/actions/runs/43993106012)) | 200 |

Load at the start of every sample (UTC on 2026-11-17); these are the 1-, 5- and 15-minute load averages, not timing multipliers:

| Sample | UTC | Load 1 min | Load 5 min | Load 15 min |
| --- | --- | ---: | ---: | ---: |
| core/1 | 02:24:51 | 9.57 | 10.03 | 9.08 |
| core/2 | 02:25:19 | 9.61 | 9.99 | 9.10 |
| core/3 | 02:25:50 | 9.48 | 9.93 | 9.10 |
| core/4 | 02:26:14 | 9.40 | 9.88 | 9.10 |
| core/5 | 02:26:41 | 8.89 | 9.72 | 9.07 |
| frames/1 | 02:27:03 | 8.98 | 9.68 | 9.07 |
| frames/2 | 02:27:19 | 9.14 | 9.67 | 9.08 |
| frames/3 | 02:27:34 | 9.20 | 9.66 | 9.09 |
| frames/4 | 02:27:50 | 9.45 | 9.69 | 9.11 |
| frames/5 | 02:28:04 | 8.90 | 9.56 | 9.07 |
| hud/1 | 02:28:19 | 10.31 | 9.81 | 9.17 |
| hud/2 | 02:28:21 | 10.31 | 9.81 | 9.17 |
| hud/3 | 02:28:23 | 10.31 | 9.81 | 9.17 |
| hud/4 | 02:28:25 | 10.84 | 9.93 | 9.21 |
| hud/5 | 02:28:27 | 10.84 | 9.93 | 9.21 |
| skins/1 | 02:28:30 | 10.53 | 9.88 | 9.20 |
| skins/2 | 02:28:41 | 10.45 | 9.88 | 9.21 |
| skins/3 | 02:29:07 | 9.77 | 9.77 | 9.18 |
| skins/4 | 02:29:33 | 9.60 | 9.72 | 9.18 |
| skins/5 | 02:29:52 | 9.65 | 9.73 | 9.20 |

Reproduce sampling in a disposable clone with `for file in Tools/regression/test-perf*.lua; do for sample in 1 2 3 4 5; do date -u; uptime; ~/.local/bin/lua5.1 "$file"; done; done`. Save the full output before deleting the clone; standard CI logs alone cannot reconstruct passing per-path measurements.

### Runtime portability

`test-lua-runtime.lua` records the seeded random hash, large integer formatting, infinity and NaN spelling. The measured seed-7 hashes are 708739911 on macOS and 1701382795 on Windows LuaBinaries 5.1.5; Windows also prints -2147483648 for `%d` of 2^40 and `1.#INF` / `-1.#IND`. No fixture requires those spellings or wide `%d` conversion; numeric infinity/NaN and the integer range fixtures use remain asserted.

No fixture consumes `math.random`, and the runtime probe rejects `math.random` callers: new fixtures must use `property_lib.lua`'s portable generator. The property tests already do. This keeps the installed, isolated Lua 5.1.5 build instead of changing its C runtime to imitate another platform.

### CPU calibration (2026-11-16)

The table records the 20 slowest files in the initial calibration, before the later perf recalibration listed below. Mac columns name `mac-KstyleUI-1`, `-2` and `-3`; a dash means no sample on that runner. Every file has samples from at least two Mac runners. Values are user plus system CPU seconds, not wall time.

Mac evidence: [full run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980), [cross-run 43944756619](https://github.com/korallis/KstyleUI/actions/runs/43944756619), and the completed 30-file `lua 2/2` calibration job in [run 43948081097](https://github.com/korallis/KstyleUI/actions/runs/43948081097/job/133582934893). The remaining queued jobs of that calibration run were cancelled after the required second-runner samples were collected. Temporary calibration selection and reversed sharding were removed before the final full-suite verification.

Windows evidence: Beast, LuaBinaries PUC 5.1.5, 21 serial files (the final slowest 20 plus the original twentieth-ranked grid-10) (`KSTYLEUI_SLOTS=1`), 2026-11-16. The calibration-only wall guard was 600 seconds, to capture complete CPU samples under the machine's concurrent agent load; no stopped sample enters the table. Raw measurements and commands are attached to the PR evidence. The installed runner uses the budget-derived guard described above.

| File | Mac 1 CPU s | Mac 2 CPU s | Mac 3 CPU s | Windows CPU s | Mac allowance s |
| --- | ---: | ---: | ---: | ---: | ---: |
| `test-render-story-guard-tank.lua` | — | 26.22 | 23.38 | 29.31 | 33 |
| `test-render-scenes-gallery.lua` | — | 26.08 | 23.84 | 40.11 | 33 |
| `test-text-pixels-hud.lua` | 25.76 | — | 23.84 | 44.70 | 33 |
| `test-render-story-guard-healer.lua` | 23.52 | — | 25.61 | 31.75 | 33 |
| `test-render-story-guard-dps.lua` | 21.30 | — | 24.30 | 30.16 | 31 |
| `test-pixel-grid-16.lua` | 24.28 | — | 24.14 | 43.45 | 31 |
| `test-pixel-grid-8.lua` | 22.26 | — | 23.10 | 39.73 | 29 |
| `test-pixel-grid-3.lua` | — | 22.58 | 21.73 | 39.50 | 29 |
| `test-groupframes-rows.lua` | 22.28 | — | 20.79 | 36.48 | 28 |
| `test-pixel-grid-2.lua` | 22.06 | — | 21.46 | 38.58 | 28 |
| `test-pixel-grid-15.lua` | — | 21.89 | 20.35 | 30.33 | 28 |
| `test-pixel-grid-12.lua` | — | 21.70 | 20.74 | 34.16 | 28 |
| `test-render-scenes-classes.lua` | 21.49 | — | 21.50 | 35.61 | 27 |
| `test-pixel-grid-9.lua` | — | 21.35 | 20.27 | 34.05 | 27 |
| `test-pixel-grid-14.lua` | 21.15 | — | 21.30 | 41.20 | 27 |
| `test-perf.lua` | — | 21.27 | 20.29 | 44.88 | 27 |
| `test-hud-material-tank.lua` | — | 21.13 | 20.27 | 46.58 | 27 |
| `test-pixel-grid-11.lua` | 20.75 | — | 21.08 | 37.30 | 27 |

The Windows factor is **2.21**, the largest ratio in the 21-file serial Windows calibration of Windows CPU / worst Mac CPU rounded up to 0.01: `test-hud-material-tank.lua` = 46.578125 / 21.126243 = 2.204752. It scales Windows CPU warning thresholds and the budget-derived hang guard, including every allowance; it does not make Windows CPU time authoritative. Hosted Linux (`CI=true`, `RUNNER_ENVIRONMENT=github-hosted`) uses **2.5** for CPU warning thresholds only: the CI audit found 149 noise warnings at factor 1 and none at 2.5. Other POSIX runs use factor 1; hosted Linux keeps its existing hang guard. The 4096 MB memory limit is unchanged. The initial LEE-5827 allowances are `ceil(worst observed Mac CPU × 1.25)` for every measured file at or above 16 CPU seconds; files omitted from the list retain 20 seconds.

The original same-logical-core time-slicing probe changed from 2.343750 CPU / 2.994216 wall seconds to 2.421875 CPU / 24.619557 wall seconds. That did not test sibling-hyperthread contention. Verification subsequently measured identical Windows work at 43.609375 CPU seconds alone and 64.000000 CPU seconds under load, and a sibling-core probe rose about 1.7 times. CPU accounting therefore does not make Windows verdicts independent of load: Windows CPU overruns are advisory, and Mac CI decides the CPU verdict. The memory and hang limits remain fatal.

LuaJIT `-joff` prints `not budgeted` for CPU; memory and hangs remain checked. The native timeout and freed-allocation peak-memory checks pass. LEE-1537 margin and ordering tests use injected measurements; fixture ordering uses separate per-file markers and the held-slot test waits for an observed-lock handshake.

### Allowance inputs

These worst observed Mac CPU values include calibration runs, full run 43953802560, and the latest merged-staging run 43972698741. The 16-second inclusion threshold and 25% allowance apply to all rows; LEE-5827 owns reducing them. The pixel-grid matrix runs as 32 parts of under 16 CPU seconds each, so they carry no allowance.

| File | Worst Mac CPU s | Allowance s | Source |
| --- | ---: | ---: | --- |
| `test-actionbars-vehicle.lua` | 19.811575 | 25 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-groupframes-grid.lua` | 17.034914 | 22 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-groupframes-medallions-tiles-wide.lua` | 18.470120 | 24 | Mac 1, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-groupframes-medallions-tiles.lua` | 18.362331 | 23 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-groupframes-raid-tile.lua` | 16.931091 | 22 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-groupframes-rows.lua` | 22.281631 | 28 | Mac 1, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-hud-material-tank.lua` | 21.126243 | 27 | Mac 2, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-perf-frames.lua` | 16.497820 | 21 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-perf-skins.lua` | 25.667379 | 33 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-perf.lua` | 30.999676 | 39 | Mac 1, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-render-scenes-classes.lua` | 22.390381 | 28 | Mac 3, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-render-scenes-gallery.lua` | 26.079952 | 33 | Mac 2, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-render-story-guard-dps.lua` | 24.303940 | 31 | Mac 3, [run 43944756619](https://github.com/korallis/KstyleUI/actions/runs/43944756619) |
| `test-render-story-guard-healer.lua` | 26.347332 | 33 | Mac 3, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-render-story-guard-tank.lua` | 26.221612 | 33 | Mac 2, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-setup-collisions.lua` | 19.201334 | 25 | Mac 1, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-text-floor.lua` | 20.662359 | 26 | Mac 3, [run 43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) |
| `test-text-pixels-hud.lua` | 25.756223 | 33 | Mac 1, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |
| `test-type-roles.lua` | 20.670064 | 26 | Mac 2, [run 43943487980](https://github.com/korallis/KstyleUI/actions/runs/43943487980) |

## Files

Each `test-*.lua` file is one test. The other files are shared by the tests:

| File | What it does |
| --- | --- |
| `run_all.py` | Runs the test files for `run-all.sh`: picks the interpreter, picks the files for `--shard` and `--affected`, runs them in parallel and checks each one's time and memory budget. |
| `runner_platform.py` | OS slot locks, process stopping and peak-memory/CPU accounting; its injectable Windows paths are tested on every OS. |
| `affected.py` | Reads `trace.lua`'s record of what a test loads, keeps it in a cache and chooses the files a change can reach. `Tools/tests/test_affected.py` covers it. |
| `trace.lua` | Records the files a test opens and the commands it runs, for `--affected`. It changes no result a test sees. |
| `render_locales_lib.lua` | The settings-scene render check for one locale; the four `test-render-scenes-locale-*.lua` files call it so they run in parallel. |
| `focus_power_lib.lua` | The focus forms, layout capture and judge of the focus frame's mana number; `test-unitframes-focus-power-axes.lua`, `-scale.lua`, `-fonts.lua` and `-places.lua` call it so they run in parallel. |
| `weights.json` | Each test file's time in seconds on the hosted runners, which `--shard` balances by. |
| `peaks.json` | Each test file's peak memory in MB on the hosted runners, which a run's memory pool reserves. |
| `toc_files.lua` | Lists the files the game loads, in load order, from the TOCs and their XML includes. |
| `load_files.lua` | Runs addon files in a stub environment with the addon's `...` arguments. |
| `stubs/wow.lua` | A stub WoW API for offline tests. Extend it additively. |
| `blizzard_fonts.lua` | Makes the Blizzard font objects the stand-ins use (`GameFontNormal`, the tooltip fonts and others) as the pinned XML defines them, as a font family once families are modelled. |
| `widget_env.lua` | Loads the core with the widget kit, boots it, and drives frames like a player: hover, press, click, keys and tween frames. |
| `render_scenes_lib.lua` | Loads the render scene scripts as libraries and checks a built scene for the `test-render-scenes-*.lua` tests, which split the scenes by area so each file stays short. |
| `spike_env.lua` | Loads the spike addon into a stub environment that fakes the game APIs its spikes call. |
| `skins_button_fonts.lua` | Gives the skins' stand-in windows' buttons the normal, highlight and disabled fonts Forever's XML gives the real ones (`Fonts.Dress`), and Blizzard's tab selection, which swaps them (`Fonts.PanelTabs`). Its data, `Tools/data/skins_button_fonts.lua`, comes from `Tools/build/gen_button_fonts.py` (see State fonts below). |
| `game_tooltip_env.lua` | GameTooltip as a stub frame that keeps its owner, lines and visibility, and Blizzard's `GameTooltip_SetDefaultAnchor` and `GameTooltip_AddColoredLine` line for line, so taking away anything they need fails as in game. Its engine methods (`SetOwner`, `GetOwner`, `IsOwned`, `Hide`, `FadeOut`, `AddLine`, `ClearLines`, `NumLines`) live on the GameTooltip widget type, `getmetatable(GameTooltip).__index`, as the client's do, so writing `false` over one on the tooltip shadows it while the type keeps its own. Its `SetUnit` follows Blizzard's data accessor (`TooltipDataHandler.lua:484-517` at 9dc84f0) through the tooltip's fields as they are at the call: the caller's permission (`GT.Refuse` makes it refuse, and a refusal leaves the tooltip as it was), the arguments through `mapvalues`, `ProcessInfo`, then `Hide` when there is no unit, or `ClearLines`, each line through `GameTooltip_AddColoredLine` and `AddLine`, `NumLines` and `Show`. So a test that takes any of them away sees `SetUnit` raise. It takes the unit's name from `UnitName`, not `C_TooltipInfo.GetUnit`, and does not model the data handler's pre- and post-calls, a right-hand column, GameTooltip's own scripts or the time `FadeOut` takes (FU-DC14). The unit frames env uses it. |
| `unit_tooltip_staging.lua` | Staging's unit frame tooltip handlers, copied verbatim from KstyleUI 8c8c2f85 (`KstyleUI_UnitFrames/Frames.lua:239-264`, and the statements at lines 1019, 1157 and 1162), as the reference the unit frame tooltip tests hold the unit frames to. They run on frames of Blizzard's own with every other name read from the env when they run, so a name a test takes away is missing for staging's code too. `test-unitframes-tooltip-missing-names` checks that the unit frames' `OnEnter` and `OnLeave` are still these lines, word for word. It also lists the 20 names the missing-names and handoff tests take away (`Staging.NAMES`), which of them are strings and so are removed rather than shadowed with `false` (`Staging.STRINGS`), and where each lives (`Staging.Field`). |
| `actionbars_env.lua` | Loads the core and `KstyleUI_ActionBars` into a fake game with action slots, bindings, a pet and forms. Secure frames record protected calls made in combat, and a fake restricted environment runs the bars' page snippet. |
| `lua_source.lua` | Tokenizes Lua 5.1 source and walks it with block and local scopes. The source scanners use it. |
| `taint_scan.lua` | Finds taint risks in addon source. |
| `taint_allow.lua` | Loads and merges the taint-scan allow-list from `taint_allow/`. |
| `secret_lint.lua` | Finds unsafe uses of secret values and any use of the combat log. |
| `color_lint.lua` | Finds colour literals, which belong only in `Core/Tokens.lua`. `test-tokens.lua` runs it. |
| `measure.lua` | Times a call and counts the memory it allocates with the garbage collector stopped, and names the addon lines that allocate. `perf_runner.lua` runs it for each `test-perf*.lua` group. |
| `perf/` | The combat paths the `test-perf*.lua` groups measure, one file per addon folder, split between them by `perf_runner.lua`. |
| `property_lib.lua` | The seeded generator and `Property.Check` for the property tests. |
| `birg_dump.lua` | What the DPS, Tank, Healer and Light layouts resolve to, in named blocks (role, style, screen, state). `test-layout-roles-frozen.lua` and `test-layout-roles-frozen-applied.lua` compare their SHA-256 sums with `fixtures/roles-frozen.tsv`, recorded on `staging` before the Birg layout was built, so a change that moves a role names the block it moved. `lua5.1 Tools/regression/birg_dump.lua --block "<block>"` prints one block for a diff. |
| `birg_lib.lua` | Shared pieces of the Birg whole-layout tests: protected frames that record calls the game would block in combat, a snapshot of what a layout leaves drawn, and the secret lint over the files the Birg work touches. |
| `render_birg_lib.lua` | The Birg reference scene's acceptance for the `test-render-scenes-reference-birg*.lua` files: the reference fight drawn under Medallions with Birg's settings bundle worn, strict and in place. |
| `fixtures/` | Inputs for the tests. luacheck skips this folder. |

## The settings checker

`settings_effect_lib.lua` judges whether a settings row changes what the player sees (`Effect.Judge`, `Effect.Inert`, `Effect.Exact`). Its rules are in the file's header and are pinned by `test-settings-effect-checker.lua`.

### The contract

The checker compares per-item paint as the renderer resolves it. A snapshot is the item list `Scene.Build` gives with `read = true`, each item reduced to what the page (`Tools/render/render.js`) paints of it. Two snapshots differ when some item paints differently. The checker does not predict every pixel the page paints.

A read is read-only. It runs none of the addon's code: no ornament restyle, no material painting, and no countdown formatter (the read names the formatter by its values instead). It marks none of the stub's data, and keeps its measures (text sizes, line angles, wrapping) in its own solver. The checker puts back the three caches a build leaves on stub objects (`_renderText`, `_barOwner`, `_atlasSize`), so a read changes nothing the addon, the stub's own measuring or a later read sees. Two reads with no write between them match.

A read keeps only what the page paints, decided once in `scene.lua` and shared by the renderer and the checker:

- **Items the page paints nothing of drop** (`Scene.Blank`, per item kind). Examples: a rect with no area, no alpha, a radial fill that sweeps nothing, a gradient whose stops both have no alpha, a texture with nothing to paint, text with no ink (no text, or colour codes and spaces only), text in a colour with no alpha unless an outline, a shadow or an inline glyph still draws, and a swipe none of whose parts draw.
- **A texture paints its one active source** (`Scene.PaintSource`: flat colour, atlas, file or cleared), whichever setter came last. A cleared texture paints nothing whatever colour it held before. A flat fill reads no texture coordinates, rotation, wrap, tiling or desaturation.
- **A swipe reads by the parts the page draws** (`Scene.SwipeParts`). The sector draws only while the swipe draws, its colour has alpha and the sector sweeps something (a reversed swipe at full time sweeps nothing). The edge draws only between 0 and 1, and only with art or a colour with alpha: with no art the page takes the edge colour's alpha for both its stroke and its glow. The countdown numbers carry their font and zoom. The swipe's clip counts.
- **A playing animation reads by what it draws over its whole run**, not where the clock has it. The read samples every playing group at the start of its run, and, while any plays, again with each one-shot group at its end, through the renderer's own sampling (`Scene.Build` with `settle`). The end adds a line only for an item it paints otherwise than the start: a changed item, one that appears, or one that is gone. The line also names each playing group's configuration. A restart reads alike; a changed configuration, or a group starting or stopping, counts; an animation that changes nothing it draws adds nothing.
- **A colour reads as the page paints it:** red, green and blue in steps of 1/255, a texture's colour times its vertex colour, alpha as it is. Nothing else is rounded beyond the renderer's own precision.

A line also carries the item's place in the draw order (`Scene.DrawOrder`), the items of the same draw key it overlaps and is drawn over, and the animations playing on its object and parents. So two overlapping pieces swapping places on top read as a change, while the order unrelated pieces were made in does not, nor the order of two overlapping additive pieces, whose light the page sums, or of two pieces that paint the same solid colour. A button's state, the mouse, an attribute, a cooldown with nothing on, or an alpha an animation overrides counts only through what the renderer then paints, or through a behaviour check (`observe`).

A look's own transient state is not a change: a pool's history (which pooled frame a number gets, as `CT.Fresh` in `combattext_env.lua` resets before each look) and a restarted animation read alike.

Each snapshot reads at one time, the env's clock (`GetTime()`, else the stub's `_time`, else its `_now`). A fixture that moves the clock moves it for everything, as `Clocked` in `test-settings-effect-checker.lua` does: it shifts `_now` and the start of every playing animation group together. The renderer reveals a secret value the stub holds and paints it as that value, as the game paints a secret it hides from Lua.

### Limits

Per-item paint is not the picture. These differences between a snapshot and the page's pixels are known and generic:

- **Occlusion:** an item fully covered by another opaque item still counts.
- **The viewport:** an item off screen still counts.
- **Aliasing:** a font the page falls back from, or art it shows as a placeholder (a grey box for a missing file or atlas sheet, an inline glyph), can paint alike for two different values.
- **Truncation:** text cut with an ellipsis can paint alike for two texts.
- **Single-line spacing:** a spacing value counts on text that holds one line, where the page puts no spacing.
- **Sub-pixel slivers:** a rect under half a device pixel paints nothing on the page but still counts.
- **Page-only paint details:** edge art ignores the edge colour, and texture coordinates under tiling, a blend mode other than additive, a repeat on one axis, and masks the page cannot load or that miss the texture can paint alike for two values.

Each of these limits makes a write read as a change where the page paints none, so a limit can be the only evidence that certifies a row. A limit is still a Major when it is the only evidence certifying a covered row known to be dead. The checker makes no claim that it never calls a live row dead or a dead row live. The reader mutation campaign below is how a row's credit is proven to come from its own reader.

Two differences from the renderer are deliberate:

- **A HIGHLIGHT layer counts as drawn.** The renderer draws a HIGHLIGHT region only for a frame the scene says is hovered. The game shows it whenever the pointer is over the frame, so a setting that changes it acts.
- **A texture never given a file, atlas or colour counts as drawn.** The page draws nothing there, but the engine paints such textures (a portrait, an aura button's icon) with no Lua call the stubs see. A path the renderer has no local copy of counts by its path too, since the game has the file; the renderer's grey box there is only an aid.

Some effects have no art for the checker to read in the stub. A family's `observe` line then judges them, and a behaviour test proves that the line is what the player sees:

| Effect | `observe` | Behaviour test |
| --- | --- | --- |
| The crest's click target (Crest travel clicks) | `actionbars_crest_rows_lib.lua`, `Clicks` | `test-actionbars-travel.lua` |
| The game's raid frames and raid manager (Hide Blizzard raid frames, Keep raid tools available) | `groupframes_effect_env.lua`, `BlizzardRaid` | `test-groupframes-blizzard-raid.lua` |
| The fonts of the game tooltip's lines, which the engine places (Fonts by role, Names and Title) | `test-settings-effect-appearance-fonts.lua`, `TooltipFonts` | `test-tooltips-role-fonts.lua` |
| The corner a moved bag window holds (Hold the nearest corner), which shows only when the window next grows or shrinks | `bags_effect_env.lua`, `Held` | `test-bags-parity.lua` |

Aura buttons draw only once a unit has auras. `aura_fixture_engine.lua` (unit frames) and `auras_env.lua` (Auras) place only the buttons an aura fills, through `aura_flow.lua`, which follows the client's flow layout at the pinned commit. An empty button stays unplaced, as in the game.

### The reader mutation campaign

The campaign proves that each row's credit comes from the row's own reader. It is a one-off run, never part of checks. `EFFECT_MUTATE` changes `Effect.Judge`:

- `EFFECT_MUTATE=list` judges as usual and writes one tab-separated line to stderr per judged row: `MUTATE`, the mode, the context label, the key, whether the row acts, and a sample of what changed.
- `EFFECT_MUTATE=freeze` writes each row's old value in place of every value it tries, the combat write included, so the store keeps the old value and `SettingChanged` carries it. Every read of the key then returns what it did before. The control row is not frozen, so its context still reaches the screen; its verdict prints no line.

Run every settings-effect file in both modes into two fresh files, putting the test file in front of each line:

```sh
: > list.tsv; : > freeze.tsv
for f in Tools/regression/test-settings-effect-*.lua; do
	EFFECT_MUTATE=list lua5.1 "$f" 2>&1 >/dev/null | grep '^MUTATE' | awk -v f="$f" '{ print f "\t" $0 }' >> list.tsv
	EFFECT_MUTATE=freeze lua5.1 "$f" 2>&1 >/dev/null | grep '^MUTATE' | awk -v f="$f" '{ print f "\t" $0 }' >> freeze.tsv
done
```

A survivor is a row whose `list` line says it acts and whose `freeze` line still says it acts: something other than its reader made the change. Join the two files on the test file, the context label and the key (the first, fourth and fifth fields); the sixth says whether the row acts. Every row that acts in `list` must have a `freeze` line too; a row with none was not reached under the freeze, so the campaign says nothing about it. Count those rows and keep the count at 0. A survivor is triaged: a read path the freeze misses (fix the freeze), an observe line that reads the setting rather than its effect (read the effect), a repaint from the look itself, such as pool history or refresh order (find the cause; report it first when it lies in addon code), or a shared effect (add a check the reader alone controls, and prove it fails under the freeze).

## Taint scan

`test-taint-scan.lua` scans every TOC-loaded Lua file outside `Libs/`. Each finding has a kind, a call, and a line.

| Kind | Example call | What it finds |
| --- | --- | --- |
| `frame-call` | `PlayerFrame:SetScript` | A call, with `:` or with `.` and the frame as first argument, of `SetScript`, `Hide`, `SetParent`, `ClearAllPoints`, `SetPoint`, `SetAllPoints`, `SetSize`, `SetWidth`, `SetHeight`, `SetScale`, `UnregisterAllEvents`, `UnregisterEvent`, `RegisterEvent`, `EnableMouse`, `SetAttribute`, or `SetFrameStrata` on a Blizzard frame. |
| `field-write` | `PlayerFrame.unit` | A field written on a Blizzard frame or table, including `function PlayerFrame:OnEvent()`. |
| `game-table-write` | `UISpecialFrames[?]` | A write into `UISpecialFrames`, `UIPanelWindows`, or `hash_SlashCmdList`, also through `tinsert`, `tremove`, or `wipe`. A `StaticPopupDialogs` key without the `KSTYLEUI_` prefix. A `SlashCmdList` key without the `KSTYLE` prefix. An assignment to a Blizzard name. |
| `protected-unguarded` | `SetBinding` | A protected call with no `InCombatLockdown` and no `Combat.Queue` in the 40 lines before it. |
| `setparent-unguarded` | `self.icon:SetParent` | `SetParent` on any frame with no `EditModeManagerFrame:IsShown` and no `Safe.<name>` in the 40 lines before it. |
| `aura-unguarded` | `C_UnitAuras.GetAuraDataByIndex` | `C_UnitAuras` in a file that never calls `C_Secrets.ShouldAurasBeSecret` or `issecretvalue`. |
| `hot-hook` | `pin:SetPoint`, `frame:OnUpdate` | `hooksecurefunc` on a frame's `SetPoint`, `Show`, `Hide`, `SetShown` or `SetAlpha`, or `HookScript("OnUpdate")`. The hook runs on every call another addon makes, often every frame. Checked in `KstyleUI_Minimap/` only so far; its why names the caller and how often it calls. |

The protected calls are `PickupAction`, `PlaceAction`, `SetBinding`, `SetOverrideBinding`, `SetOverrideBindingClick`, `ClearOverrideBindings`, `CreateMacro`, `EditMacro`, `C_Container.PickupContainerItem`, `C_Container.UseContainerItem`, `TargetUnit`, `CastSpellByName`, `CastSpellByID`, `UseAction`, `C_Macro.RunMacroText`, `RunMacroText`, `ShowUIPanel`, and `HideUIPanel`.

A Blizzard name is a name in `Tools/data/forever_globals.lua` that does not start with `KstyleUI`. `_G.PlayerFrame` and `_G["PlayerFrame"]` count as `PlayerFrame`, and `_G[name]` counts as the Blizzard frame `_G[?]`.

The scan follows locals within a file:

- A local given a Blizzard path, such as `local f = PlayerFrame` or `local hb = PlayerFrame.healthbar`, counts as that path until it is reassigned or its block ends.
- A reassignment inside a nested block or function may not run, so it never clears that path.
- A local or parameter with a Blizzard name, such as `button` or `text`, hides the global.
- A key computed at run time shows as `[?]` in the call.

The scan does not follow values through function calls, parameters, or table fields. `self:Hide()` inside a hook on a Blizzard frame is not found.

## Taint allow-list

When the scan reports a finding, fix the code. If the call is safe, list it in the allow-list with the reason. The test fails on any finding the list does not cover.

The allow-list is one file per addon folder in `Tools/regression/taint_allow/`. A file lists only its own folder's files, so agents that build different modules never edit the same file:

- `Core.lua` covers `Core/`.
- `KstyleUI_UnitFrames.lua` covers `KstyleUI_UnitFrames/`.

Each file returns a table keyed by the file path from the repository root:

```lua
return {
	["KstyleUI_Tooltips/Tooltips.lua"] = {
		why = "GameTooltip is hidden on mouse-out, as Blizzard's own buttons do. It is not a layout frame.",
		calls = {
			["GameTooltip:Hide"] = 2,
		},
	},
}
```

- `why` is required. It says why each listed call is safe.
- `calls` maps each call, written exactly as the scan prints it, to the number of places in the file that make it.
- One place can give two findings with the same call: `PlayerFrame:SetParent` with no Edit Mode check is a `frame-call` and a `setparent-unguarded` finding. It still counts as one place.

The file runs with no globals and holds data only. The test fails when:

- A finding's call has no entry.
- A call is found in more or fewer places than its count.
- An entry matches no finding, or its path is not a TOC-loaded Lua file.
- An area file is not named after a folder, lists a path outside its folder, or has an entry without a `why`.

Each failure message names the file and line, and the area file to change.

## Secret lint

`test-secrets.lua` runs `secret_lint.lua` over every TOC-loaded Lua file outside `Libs/` and fails on any finding. It has no allow-list. When a use is safe, guard it with `issecretvalue`.

`Lint(source, extra)` also treats the functions `extra` names as secret sources. `test-birg-secrets.lua` lints the files the Birg steps added or edited with every source they read whose Forever documentation marks its returns secret: a new file must have no finding, and an edited one no more than `fixtures/birg-secret-baseline.txt` counted on `staging` before the first Birg change.

A secret source is `UnitHealth`, `UnitHealthMax`, `UnitHealthMissing`, `UnitHealthPercent`, `UnitInRange`, `UnitPower`, `UnitPowerMax`, `UnitCastingInfo`, `UnitChannelInfo`, `UnitGetIncomingHeals`, or any `C_UnitAuras` function. A secret value is a local given a secret source's result, directly, through `select` or `pcall`, or from another secret value. Each field of a secret value, such as `aura.duration`, is a secret value too.

| Kind | What it finds |
| --- | --- |
| `compare` | A secret value or a secret call next to `<`, `>`, `<=`, `>=`, `==`, or `~=`. |
| `arith` | A secret value or a secret call next to `+`, `-`, `*`, `/`, `%`, or `^`. |
| `length` | `#` before a secret value. |
| `key` | A secret value used as a table key or index: `t[hp]`, `{ [hp] = true }`. |
| `bool` | A secret value after `if`, `elseif`, `while`, `until`, or `not`, or before `and`, `or`, `then`, or `do`. |
| `combatlog` | Any name or string that holds `COMBAT_LOG_EVENT`, and `CombatLogGetCurrentEventInfo`. |

Passing a secret on is allowed: to a widget setter, to `AbbreviateNumbers`, into a table, or with `..`.

A use is guarded, and allowed, when a check `issecretvalue(x)` on the same path proves the value is not secret. `issecretvalue(aura)` does not guard `aura.duration`. The check guards a use in these cases:

- It comes earlier in the same expression, joined the right way: `not issecretvalue(hp) and hp < 10`, or `issecretvalue(hp) or hp < 10`.
- The use is in the branch of an `if` whose condition holds `not issecretvalue(hp)` and no `or`.
- The use is in a later `elseif` or `else` branch, and an earlier condition holds `issecretvalue(hp)` and no `and`.
- An earlier `if issecretvalue(hp) then ... end` in the same block has no `and` and no other branch, and its body returns or gives `hp` a value that is not secret.

A guard ends when the local is given a secret value after the check.

```lua
local hp = UnitHealth(unit)
if issecretvalue(hp) then
	bar:SetValue(hp)
	return
end
if hp < 10 then
	-- hp is a plain number here
end
```

The lint follows locals within a file. It does not follow values through function parameters or table fields such as `self.hp` and `t[1]`. A `while` condition does not guard the loop body, and a check on one local does not guard another local that holds the same value.

## Performance budget

The `test-perf*.lua` groups measure every combat path registered in `perf/`. A path fails when:

- Its average time per call is over its budget on Mac CI.
- It allocates memory on an addon line. The spec allows no allocation in a combat path.
- It reports an error while it runs.

`measure.lua` calls the path 10 times to fill caches, then runs 5 rounds of 1,000 calls with the garbage collector stopped. The time is the CPU time per call in the fastest round, so a round that another process slowed does not set it. When the rounds allocate, it runs 1,000 more calls under a debug hook that charges each allocation to the line that ran it, so a line that allocates only on some calls is found too; the hook costs about fifty times a plain call, which is most of a perf test's time. Memory that a C function such as `string.format` allocates is charged to the Lua line that called it. Only lines in files outside `Tools/` count against the path, so memory that a stub or a fake allocates, such as a duration object from `UnitCastingDuration`, never fails it. A line that allocates less often than once in 1,000 calls can escape the trace. `measure.lua` switches LuaJIT's compiler off, because the game runs an interpreter and a compiled trace is itself an allocation.

The paths run as five test files to bound each file's work; their CPU limits, including `test-perf.lua`'s measured allowance, are recorded in `cpu_allowances.tsv`: `test-perf.lua` measures the core, combat text, cooldown, group frame, meter and tooltip files, `test-perf-actionbars.lua` the action bars, `test-perf-frames.lua` the nameplate and unit frame files, `test-perf-skins.lua` the quest card's, and `test-perf-hud.lua` the data bars' and the minimap's. `perf_runner.lua` holds the lists (`GROUPS`) and fails every file when a `perf/` file sits in no group, or in two. A slow path can lower `calls` (the quest card's use 100) so its allocation trace, about fifty times a plain call, stays inside the file's time.

A path that fails on time alone on Mac CI (over budget, or under the headroom rule below) is measured again, up to 3 attempts in all, and its fastest attempt counts; the printed line then says `(fastest of N attempts)`. Informational timing elsewhere does not trigger retries. An allocation never clears on another attempt. When a failure stands, the report ends with the machine's load average (`KSTYLEUI_LOAD`, which the runner sets; without it the load is unknown and not printed), so a run that failed under five parallel test runs can be told from a real regression (round 3 to 5 of the ranking loop saw `test-perf` fail a different untouched path on each loaded run).

Before it measures, the test enters combat with `env.SetCombat(true)` and switches the stubs to quiet mode with `env.SetQuiet(true)`. In quiet mode:

- A frame records no calls in `_calls`, and a method lookup returns one shared function.
- A repeated `Set<X>` refills its stored table, and `SetPoint` and `ClearAllPoints` reuse the frame's point tables.
- `env.Secret(value)` returns one shared secret per value.

`RunTimers` reuses its timer lists in every mode. The stubs then add little time, and a path whose fakes allocate nothing skips the trace.

### Register a combat path

Each file in `perf/` is named after the addon folder it covers, as in `taint_allow/`, so agents that build different modules never edit the same file:

- `Core.lua` covers `Core/`.
- `KstyleUI_UnitFrames.lua` covers `KstyleUI_UnitFrames/`.

The file runs with the test's `Perf` helper as its argument and returns a list of paths:

```lua
local Perf = ...
local U = dofile("Tools/regression/unitframes_env.lua")

return {
	{
		name = "UnitFrames UNIT_HEALTH",
		budget = 30,
		setup = function()
			local env = U.New()
			return env, Perf.Event(env, "UNIT_HEALTH", "player")
		end,
	},
}
```

- `name` is unique across `perf/`. Start it with the module.
- `budget` is the time per call in microseconds. `lua5.1 Tools/regression/test-perf.lua` prints each path's time. Use at least five times the measured PUC Lua 5.1 CPU time on the Mac.
- `setup` builds a stub environment and returns it with the function to measure. It runs once.
- `calls`, optional, sets the calls per round and the trace. The default is 1,000.

`Perf.Event(env, event, ...)` returns a function that runs the `OnEvent` script of each frame registered for the event, with the arguments given, as the game dispatches it. It finds the frames on its first call and raises if no frame is registered. A path that runs on a timer, such as the threat meter's update, fires its event and then calls `env.RunTimers()`.

When a path fails for allocation, the message names the lines and the bytes per call:

```text
StatusBar SetBarColor: allocates 152 bytes per call: Core/Widgets/StatusBar.lua:78 (152 bytes)
```

Fix the line: reuse a table that the object owns, or pass values as arguments. A table built once at load time is not a per-call allocation.

### Calibrate a budget

A per-call budget must be **at least five times the measured PUC Lua 5.1 CPU time on Mac CI**. Hosted CI skips this machine-dependent headroom check and reports per-call overruns as informational; allocations and errors still fail there. The test reports the minimum when a budget is too tight:

```text
Nameplates interrupt readiness flipping under three casts: budget 40 us is 2.8 times the 14.2 us Lua 5.1 CPU time; set it to at least 71 us (5 times)
```

Run [43972698741](https://github.com/korallis/KstyleUI/actions/runs/43972698741) measured five paths below their required headroom. Their budgets were recalibrated from the reported minimums, rounded up, while retaining the fivefold check:

| Path | Measured CPU us/call | Budget us |
| --- | ---: | ---: |
| UnitFrames target change, rank changes | 208 | 1050 |
| Skins quest update, 25 quests (LEE-5831) | 1291.75 | 6500 |
| ActionBars pet cooldown update | 33.2 | 170 |
| GroupFrames UNIT_FLAGS | 8.58 | 45 |
| Meters raid-of-twenty damage refresh | 413 | 2100 |

LEE-5831 tracks the Skins quest-update slowdown since #418. The historical slower-runner multiplier is gone. Windows prints a headroom skip note because MSVC `os.clock` measures wall time; hosted CI and LuaJIT also skip this PUC CPU-headroom check. Per-call timing stays informational outside Mac CI; allocation and error checks remain fatal everywhere.

## Cold HUD scale search

`lua5.1 Tools/regression/test-scalelimit-identity.lua` compares the search with the independent, frozen `fixtures/scalelimit-before.lua` from staging `a0984bb2`. It checks exact `%.17g` doubles, predicates at both sides of the boundary, public Story geometry and Get's copy ownership. The fixture includes the previous layout data so a shared helper cannot make both sides agree on the same mistake.

Run paired measurements from the repository root with PUC Lua 5.1, never LuaJIT:

```bash
lua5.1 Tools/regression/bench-scalelimit.lua
lua5.1 Tools/regression/bench-scalelimit.lua --display
```

Both commands alternate five before/after cold calls, stop GC while measuring, invalidate the real result cache, verify every result and report median/range time and allocated bytes. `--display` drives `DISPLAY_SIZE_CHANGED` through the loaded core's real Scale.Apply, with automatic size, Spread and the DPS enabled-element fixture. It includes the core's event dispatch, snapping and scale callbacks; the game engine and module frame construction are outside this measurement. Windows MSVC `os.clock` measures wall time, so Windows results must say so.

The perf entry measures six prepared candidate checks (one fitting size and one just above it for each style) with a 2,000 us budget and 0 B on addon lines. Cold preparation allocates the positions, dimensions and collision buffers once per search. The candidate loop reuses them and two Story cards. Its bounded memo holds the last exact Story tuple: name, guide=true, style and shown=nil are fixed by the search closure; rootHeight and the deterministically derived rootWidth are compared exactly. A changed candidate rewrites the cards without allocating, and the cached predicate retains only this small scratch state.

## Pixel-grid baseline provenance

`pixel_allow.tsv` is generated by `lua5.1 Tools/dev/pixel_allow.lua`; keep only its two standard headers and measured data. The gate reads this TSV as `SUPPRESSION_BASELINES` and authorizes growth only through the durable `Baseline-Growth: LEE-5882` commit trailer, not comments inside generated data. LEE-5882 tracks the remaining C4 native-tooltip fractional geometry; regeneration must lower improved counts and keep all checks active. `test-pixel-ledger.lua` prevents ticket notes from being added to the generated file again.

The following C1-C5 entries exceed the pre-change staging counts (base 92135ee2); their ticket is LEE-5882. The remaining changes lower counts, including removal of the Tooltips preview allowance after its positions were snapped.

| Scene | Screen | File | Staging | Current | Ticket |
| --- | --- | --- | ---: | ---: | --- |
| `gallery_groupframes` | 2560x1440 | `Core/Widgets/SectionCap.lua` | 0 | 1 | LEE-5882 |
| `gallery_groupframes` | 3440x1440 | `Core/Widgets/SectionCap.lua` | 0 | 1 | LEE-5882 |
| `gallery_groupframes` | 5120x1440 | `Core/Widgets/SectionCap.lua` | 0 | 1 | LEE-5882 |
| `gallery_restedxp` | 1280x720 | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 33 | 34 | LEE-5882 |
| `gallery_restedxp` | 1920x1080 | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 9 | 10 | LEE-5882 |
| `gallery_restedxp` | 3840x1080 | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 9 | 10 | LEE-5882 |
| `gallery_skins_talents` | 3840x2160 | `KstyleUI_Tooltips/Style.lua` | 4 | 5 | LEE-5882 |
| `gallery_tooltips` | 3840x2160 | `KstyleUI_Tooltips/Style.lua` | 37 | 39 | LEE-5882 |
| `hud_reference` | 2560x1440 | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 3 | 4 | LEE-5882 |
| `hud_reference` | 3440x1440 | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 3 | 4 | LEE-5882 |
| `hud_reference` | 5120x1440 | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 3 | 4 | LEE-5882 |
| `hud_reference` | 5120x1440 spread | `KstyleUI_Skins/Addons/RestedXP/Chrome.lua` | 3 | 4 | LEE-5882 |

The `KstyleUI_Skins/Addons/RestedXP/Leases.lua` rows (`gallery_restedxp`, every screen) are regions that moved, not new ones: the RestedXP leases (the labels and scroll bars lent to RestedXP's pooled dialogs) moved out of `Chrome.lua`, whose rows fell by the same counts, so each scene and screen total is unchanged. Their ticket is LEE-5882.
