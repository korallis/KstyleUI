"""Run every Tools/regression/test-*.lua in parallel under Lua 5.1, with a time and memory budget per file.

run-all.sh starts this from the repository root. Tools/regression/README.md describes the interpreter
choice, the budgets, the output, --shard (one slice of the files, for CI) and --affected (only the files a change can reach).
"""

import argparse
import json
import math
import os
import random
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import affected
import runner_platform

HERE = Path(__file__).resolve().parent

TIME_BUDGET = 20.0
ALLOWANCE_THRESHOLD = 16.0
WINDOWS_CPU_FACTOR = 2.21
MEMORY_BUDGET_MB = 4096
MEMORY_RESERVE_MB = 1536
HANG_GUARD = 120.0
LONG_SECONDS = HANG_GUARD / 3
TAIL_LINES = 5
SLOWEST = 5
AFFECTED_LINES = 40
MARGIN = 0.2
SLOT_POLL = 0.25
WORKER_MB = 1536

LUA51_HELP = "Install Lua 5.1 with bash Tools/dev/install-lua51.sh, or set LUA."


def interpreter():
    """Return (command, label), or (None, message) when no Lua is found."""
    chosen = os.environ.get("LUA")
    if chosen:
        command = shlex.split(chosen, posix=os.name != "nt")
        if not command:
            return None, LUA51_HELP
        executable = command[0].strip('"')
        found = shutil.which(executable)
        if not found:
            return None, "{0} not found. {1}".format(command[0], LUA51_HELP)
        command[0] = found
        if Path(command[0]).name.lower().startswith("luajit") and "-joff" not in command[1:]:
            return command, "LUA={0}: fast mode, not budgeted. Run without LUA before a push.".format(chosen)
        return command, "LUA={0}".format(chosen)
    found = shutil.which("lua5.1")
    home = Path(os.environ.get("HOME", "~")).expanduser() / ".local" / "bin" / ("lua5.1.exe" if os.name == "nt" else "lua5.1")
    if not found and os.access(home, os.X_OK):
        found = str(home)
    if found:
        return [found], "lua: {0} (Lua 5.1)".format(found)
    found = shutil.which("luajit")
    if found:
        return [found, "-joff"], ("lua: luajit -joff (not budgeted). "
                                     "For Lua 5.1 itself: bash Tools/dev/install-lua51.sh")
    return None, "No Lua found: lua5.1, ~/.local/bin/lua5.1 and luajit are missing. " + LUA51_HELP


def budgets():
    return float(os.environ.get("TEST_TIME_BUDGET", TIME_BUDGET)), float(os.environ.get("TEST_MEMORY_BUDGET", MEMORY_BUDGET_MB))


def budgeted(command):
    """Whether CPU budgets apply: True when the default interpreter answers as PUC Lua 5.1.5, False when it answers as
    LuaJIT or LUA chose it. Any other answer, or a probe that fails, raises OSError: an interpreter the probe cannot name
    must not drop the CPU allowance check. The probe runs without LUA_INIT, whose startup code would add to the answer."""
    if os.environ.get("LUA"):
        return False
    environment = {name: value for name, value in os.environ.items() if name.upper() != "LUA_INIT"}
    try:
        probe = subprocess.run(command + ["-v", "-e", 'print(_VERSION); print(jit == nil)'],
                               capture_output=True, text=True, timeout=10, env=environment)
    except subprocess.TimeoutExpired as error:
        raise OSError("it did not answer within 10 s when asked its version") from error
    if probe.returncode:
        raise OSError("it exited {0} when asked its version".format(probe.returncode))
    lines = probe.stdout.splitlines()
    if lines == ["Lua 5.1", "true"] and probe.stderr.startswith("Lua 5.1.5 "):
        return True
    if len(lines) == 3 and lines[0].startswith("LuaJIT ") and lines[1:] == ["Lua 5.1", "false"]:
        return False
    raise OSError("it answered as neither PUC Lua 5.1.5 nor LuaJIT when asked its version")


class Children:
    """The test processes this run owns."""

    def __init__(self):
        self.lock = threading.Lock()
        self.children = set()
        self.peak = 0
        self.stopping = False

    def start(self, args, out, env=None):
        with self.lock:
            if self.stopping:
                raise KeyboardInterrupt
            child = subprocess.Popen(args, stdout=out, stderr=subprocess.STDOUT, start_new_session=not runner_platform.WINDOWS, env=env)
            self.children.add(child)
            self.peak = max(self.peak, len(self.children))
            return child

    def done(self, child):
        with self.lock:
            self.children.discard(child)

    def stop_all(self):
        with self.lock:
            self.stopping = True
            for child in self.children:
                runner_platform.kill(child)


CHILDREN = Children()


class Slots:
    """One OS-held lock per machine-wide worker slot; process exit releases it."""

    def __init__(self, folder, count):
        self.folder, self.count = Path(folder), count
        self.held = {}
        self.lock = threading.Lock()
        self.waited = 0.0
        self.peak_others = 0

    def probe(self, index):
        guard = open(self.folder / "worker-slot-{0}.lock".format(index), "a+b")
        if runner_platform.try_lock(guard):
            return guard
        guard.close()
        return None

    def others(self):
        with self.lock:
            return self.scan()[1]

    def scan(self):
        free, others = None, 0
        for index in range(self.count):
            if index in self.held:
                continue
            guard = self.probe(index)
            if guard is None:
                others += 1
            else:
                guard.close()
                if free is None:
                    free = index
        return free, others

    def acquire(self):
        """Wait for a free slot and return (token, slots held by other runs)."""
        started = time.monotonic()
        while True:
            if CHILDREN.stopping:
                raise KeyboardInterrupt
            with self.lock:
                index, others = self.scan()
                self.peak_others = max(self.peak_others, others)
                if index is not None:
                    guard = self.probe(index)
                    if guard is not None:
                        self.held[index] = guard
                        self.waited += time.monotonic() - started
                        return index, others
            time.sleep(SLOT_POLL + random.random() * SLOT_POLL)

    def release(self, token):
        with self.lock:
            self.held.pop(token).close()


class MemoryPool:
    """The memory, in whole MB, this run's test files may hold at once. Each file reserves an estimate of its peak
    (reservation) and starts only while its reservation fits beside the files running, or when none runs. It counts
    this run's files only: two runs on one machine each budget the whole pool."""

    def __init__(self, size):
        self.size = int(size)
        self.used = 0
        self.running = 0
        self.condition = threading.Condition()
        self.waited = 0.0

    def acquire(self, megabytes):
        started = time.monotonic()
        with self.condition:
            while self.running and self.used + megabytes > self.size:
                if CHILDREN.stopping:
                    raise KeyboardInterrupt
                self.condition.wait(SLOT_POLL)
            self.used += megabytes
            self.running += 1
            self.waited += time.monotonic() - started

    def release(self, megabytes):
        with self.condition:
            self.used -= megabytes
            self.running -= 1
            self.condition.notify_all()


class Crowd:
    """On a GitHub-hosted runner, whose CPUs share cores: a long file (recorded time at least LONG_SECONDS) runs beside
    at most one other file, so it never shares a core and keeps its margin to the hang guard. While a long file runs
    or waits, no other file starts beside two, and no short file while a long one waits, so a stream of short files
    cannot hold a long one back."""

    def __init__(self):
        self.running = self.long_running = self.long_waiting = self.waiting = 0
        self.condition = threading.Condition()
        self.waited = 0.0

    def blocked(self, long):
        if long:
            return self.running >= 2
        if self.long_waiting:
            return True
        return self.long_running and self.running >= 2

    def acquire(self, long):
        started = time.monotonic()
        with self.condition:
            self.long_waiting += long
            self.waiting += 1
            try:
                while self.blocked(long):
                    if CHILDREN.stopping:
                        raise KeyboardInterrupt
                    self.condition.wait(SLOT_POLL)
            finally:
                self.long_waiting -= long
                self.waiting -= 1
            self.running += 1
            self.long_running += long
            self.waited += time.monotonic() - started

    def release(self, long):
        with self.condition:
            self.running -= 1
            self.long_running -= long
            self.condition.notify_all()


def make_pool():
    """Return the MemoryPool for this run: KSTYLEUI_MEMORY_MB when set (0 turns it off), else the machine's memory less
    MEMORY_RESERVE_MB, or half of it on a machine under twice the reserve; None when the memory cannot be read."""
    explicit = os.environ.get("KSTYLEUI_MEMORY_MB")
    if explicit:
        return MemoryPool(int(explicit)) if int(explicit) > 0 else None
    total = runner_platform.total_memory_mb()
    return MemoryPool(max(total - MEMORY_RESERVE_MB, total / 2)) if total else None


def reservation(test, peaks, megabytes):
    """Return the whole MB a test file reserves: its recorded peak plus MARGIN, never more than the budget, or the
    budget when it has no record."""
    peak = peaks.get(Path(test).name)
    return int(math.ceil(min(megabytes, peak * (1 + MARGIN) if peak is not None else megabytes)))


def default_slots():
    """Three quarters of the CPUs, and no more workers than three quarters of the memory holds at WORKER_MB each, so a
    quarter of the machine stays free for the game and builders; never under 2."""
    cpus = os.cpu_count() or 2
    memory = runner_platform.total_memory_mb()
    fits = int(memory * 3 / 4 // WORKER_MB) if memory else cpus
    return max(2, min(cpus - cpus // 4, fits))


def make_slots(settings):
    """Return the Slots this run shares with every run on the machine, or (None, why) when it has none. They are off in
    CI, except on a self-hosted runner, without reading KSTYLEUI_SLOTS, and off when it is 0; the count is KSTYLEUI_SLOTS
    from this run's GateSettings, else default_slots(). A folder that cannot be used also leaves the run without them."""
    if os.environ.get("CI") == "true" and os.environ.get("RUNNER_ENVIRONMENT") != "self-hosted":
        return None, "worker slots: off in CI"
    count = settings.get("KSTYLEUI_SLOTS", default_slots())
    if count <= 0:
        return None, "worker slots: off (KSTYLEUI_SLOTS=0)"
    folder = Path(os.environ.get("KSTYLEUI_SLOT_DIR") or Path.home() / ".cache" / "kstyleui")
    try:
        folder.mkdir(parents=True, exist_ok=True)
        slots = Slots(folder, count)
        slots.others()
    except OSError as error:
        return None, "worker slots: off, cannot use {0} ({1})".format(folder, error)
    return slots, None


def load_now():
    try:
        return os.getloadavg()[0]
    except (OSError, AttributeError):
        return None


def run_one(command, path, log, limit, trace=None, slots=None, pool=None, megabytes=0, crowd=None, long=False):
    if crowd:
        crowd.acquire(long)
    try:
        if pool:
            pool.acquire(megabytes)
        try:
            token, others = slots.acquire() if slots else (None, 0)
            try:
                return run_held(command, path, log, limit, trace, load_now(), others)
            finally:
                if slots:
                    slots.release(token)
        finally:
            if pool:
                pool.release(megabytes)
    finally:
        if crowd:
            crowd.release(long)


def run_held(command, path, log, limit, trace, load, others):
    start = time.monotonic()
    env = None
    if trace:
        env = dict(os.environ, LUA_INIT="@" + str(HERE / "trace.lua"), KSTYLEUI_TRACE=trace)
    with open(log, "wb") as out:
        child = CHILDREN.start(command + [path], out, env)
    stopped = []

    def stop():
        stopped.append(True)
        runner_platform.kill(child)

    timer = threading.Timer(limit, stop)
    timer.start()
    try:
        mb, cpu = runner_platform.wait(child)
    finally:
        timer.cancel()
        timer.join()
        CHILDREN.done(child)
    return {"seconds": time.monotonic() - start, "mb": mb, "cpu": cpu, "ok": child.returncode == 0, "stopped": bool(stopped),
            "load": load, "others": others, "hang_limit": limit}


def fmt(seconds):
    if seconds is None:
        return "n/a"
    return "{0:g}".format(round(seconds, 1))


def memory_text(mb):
    return "{0:.0f}".format(mb) if mb is not None else "n/a"


def problems(name, result, seconds, megabytes, strict_cpu=True):
    lines = []
    if result["stopped"]:
        lines.append("FAIL {0}: stopped by the {1} s wall-clock hang guard after {2} CPU s; the load was {3} on {4} CPUs "
                     "when it started.".format(name, fmt(result.get("hang_limit", HANG_GUARD)), fmt(result.get("cpu")),
                                               fmt(result.get("load")), os.cpu_count() or "n/a"))
    elif seconds is not None and result["cpu"] is not None and result["cpu"] > seconds:
        lines.append("{0} {1}: used {2:.2f} CPU s, over the {3} CPU s budget. Make the test cheaper.".format(
            "FAIL" if strict_cpu else "WARN", name, result["cpu"], fmt(seconds)))
    if megabytes is not None and result["mb"] is not None and result["mb"] > megabytes:
        lines.append("FAIL {0}: peaked at {1:.0f} MB, over the {2:.0f} MB budget. Make the test use less memory.".format(name, result["mb"], megabytes))
    return lines


def near_budget(result, seconds, megabytes):
    return ((seconds is not None and result["cpu"] is not None and result["cpu"] >= seconds * (1 - MARGIN)) or
            (megabytes is not None and result["mb"] is not None and result["mb"] >= megabytes * (1 - MARGIN)))


def hang_limit(seconds):
    return max(HANG_GUARD, 5 * seconds) if seconds is not None else HANG_GUARD


def cpu_factor(windows=runner_platform.WINDOWS):
    if sys.platform == "linux" and runner_platform.hosted():
        return 2.5
    return WINDOWS_CPU_FACTOR if windows else 1.0


def cpu_enforced():
    return os.environ.get("CI") == "true" and sys.platform == "darwin"


def load_allowances():
    path = HERE / "cpu_allowances.tsv"
    lines = path.read_text(encoding="ascii").splitlines() if path.exists() else []
    base_ref = "HEAD^1" if os.environ.get("GITHUB_ACTIONS") == "true" else "origin/staging"
    ref = subprocess.run(["git", "cat-file", "-e", base_ref], capture_output=True)
    if ref.returncode:
        raise ValueError("fetch {0} before checking the shrinking CPU allowance list".format(base_ref))
    entry = subprocess.run(["git", "ls-tree", base_ref, "--", "Tools/regression/cpu_allowances.tsv"],
                           capture_output=True, text=True)
    if entry.returncode:
        raise ValueError("cannot read origin/staging CPU allowance baseline")
    base = subprocess.run(["git", "show", base_ref + ":Tools/regression/cpu_allowances.tsv"],
                          capture_output=True, text=True) if entry.stdout else None
    if base is not None and base.returncode:
        raise ValueError("cannot read origin/staging CPU allowance baseline")
    if base is not None and not path.exists():
        raise ValueError("keep cpu_allowances.tsv empty instead of deleting it; the list may only shrink (LEE-5827)")
    if base is not None and not set(lines).issubset(base.stdout.splitlines()):
        raise ValueError("cpu_allowances.tsv may only shrink; make the test cheaper (LEE-5827)")
    allowances = {}
    for line in lines:
        name, seconds, ticket = line.split()
        if ticket != "LEE-5827" or int(seconds) < TIME_BUDGET or name in allowances:
            raise ValueError("cpu_allowances.tsv needs unique names, measured allowances of at least 20 and LEE-5827")
        allowances[name] = int(seconds)
    return allowances


def load_weights(name="weights.json"):
    """Return {test file name: number} from weights.json (seconds) or peaks.json (megabytes); {} when unreadable."""
    try:
        data = json.loads((HERE / name).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return {test: float(value) for test, value in data.items()}


def weigh(tests, weights):
    """Return {test path: expected seconds}; a file with no weight gets the median of the others."""
    known = sorted(weights.values())
    default = known[len(known) // 2] if known else 1.0
    return {test: weights.get(Path(test).name, default) for test in tests}


def shard(tests, index, count, weights):
    """Return the tests of slice index (1-based) of count: heaviest first, each to the lightest slice so far."""
    weight = weigh(tests, weights)
    loads, slices = [0.0] * count, [[] for _ in range(count)]
    for test in sorted(tests, key=lambda test: (-weight[test], test)):
        lightest = loads.index(min(loads))
        loads[lightest] += weight[test]
        slices[lightest].append(test)
    return sorted(slices[index - 1])


def parse_args(argv):
    parser = argparse.ArgumentParser(prog="run-all.sh", description="Run the Lua regression tests.")
    parser.add_argument("--shard", metavar="I/N", help="run slice I of N (1-based); CI splits the files across jobs this way")
    parser.add_argument("--affected", metavar="BASE", nargs="?", const="origin/staging",
                        help="run only the files that load something changed against BASE (default origin/staging)")
    parser.add_argument("--margins", action="store_true",
                        help="run the files one at a time and list those within 20%% of the time or memory budget")
    parser.add_argument("--write-weights", action="store_true",
                        help="run every file and write Tools/regression/weights.json, the times --shard balances by, "
                             "and peaks.json, the peak memory each file reserves")
    parser.add_argument("--list", action="store_true", help="print the selected files without running anything")
    parser.add_argument("files", nargs="*", help="explicit test filenames or Tools/regression/test-*.lua paths")
    args = parser.parse_args(argv)
    if args.files and (args.shard or args.affected or args.write_weights):
        parser.error("explicit files cannot be combined with --shard, --affected or --write-weights")
    if args.list and args.write_weights:
        parser.error("--list cannot write weights")
    args.slice = None
    if args.shard:
        try:
            index, count = (int(part) for part in args.shard.split("/"))
        except ValueError:
            index = count = 0
        if not 1 <= index <= count:
            parser.error("--shard takes I/N with 1 <= I <= N, for example 2/4")
        args.slice = (index, count)
    if args.write_weights and (args.shard or args.affected or args.margins):
        parser.error("--write-weights needs every file: do not combine it with --shard, --affected or --margins")
    return args


def plan_affected(tests, base):
    """Return (tests to run, lines to print, changed paths or None when they cannot be known) for --affected."""
    try:
        merge_base, changes = affected.changed_files(base)
    except (OSError, RuntimeError) as error:
        return tests, ["affected: cannot compare with {0} ({1}); running every test file".format(base, error)], None
    chosen, notes = affected.select(tests, changes, affected.load_records(base=merge_base, changes=changes))
    lines = ["affected: {0} files changed against {1} (merge base {2})".format(len(changes), base, merge_base[:9])]
    lines += ["affected: " + note for note in notes]
    run = [test for test in tests if test in chosen]
    lines.append("affected: running {0} of {1} test files; the other {2} load nothing that changed".format(
        len(run), len(tests), len(tests) - len(run)))
    reasons = [Path(test).stem + ": " + chosen[test] for test in run]
    lines += ["  " + reason for reason in reasons[:AFFECTED_LINES]]
    if len(reasons) > AFFECTED_LINES:
        lines.append("  and {0} more".format(len(reasons) - AFFECTED_LINES))
    return run, lines, changes


def locale_check(changes):
    """Return (lines, ok) for the string tables, or ([], True) when no addon Lua or locale file changed.

    The Python suite fails test_locale_strings on an L[...] key the English base lacks; this is its cheap part.
    """
    script = Path("Tools/locale/strings.py")
    if not script.exists():
        return [], True
    if changes is not None and not any(
            (path.endswith(".lua") and not path.startswith(("Tools/", "docs/"))) or path.startswith("Tools/locale/")
            for path in changes):
        return [], True
    done = subprocess.run([sys.executable, str(script), "check"], capture_output=True, text=True)
    if done.returncode == 0:
        return ["locale: the string tables match the code"], True
    found = done.stdout.splitlines() or done.stderr.splitlines()[-TAIL_LINES:]
    lines = ["FAIL locale: {0} problems in the string tables".format(len(found))] + ["  " + line for line in found[:AFFECTED_LINES]]
    if len(found) > AFFECTED_LINES:
        lines.append("  and {0} more".format(len(found) - AFFECTED_LINES))
    lines.append("Fix: python3 Tools/locale/strings.py sync, then commit Tools/locale and Core/Locales. A format, space or glyph problem in a translation is fixed in its Tools/locale/<code>.json.")
    return lines, False


def jobs_for(args, settings, slots):
    """Return how many test files run at once, from the slots make_slots gave this run: 1 with --margins, else JOBS
    held to the slot count, else the slot count, and with no slots JOBS, else every CPU on a GitHub-hosted runner and
    default_slots() anywhere else. A run without slots never takes its width from KSTYLEUI_SLOTS."""
    if args.margins:
        return 1
    explicit = settings.get("JOBS")
    if explicit is not None:
        return min(explicit, slots.count) if slots else explicit
    if slots:
        return slots.count
    return (os.cpu_count() or 2) if runner_platform.hosted() else default_slots()


def main(argv):
    args = parse_args(argv)
    every = sorted(path.as_posix() for path in Path("Tools/regression").glob("test-*.lua"))
    if not every:
        print("no tests found in Tools/regression")
        return 1
    tests, weights, changes = every, load_weights(), None
    if args.files:
        files = [Path(path).as_posix() for path in args.files]
        tests = sorted(set(path if "/" in path else "Tools/regression/" + path for path in files))
        if any(path not in every for path in tests):
            print("explicit files must name existing Tools/regression/test-*.lua files")
            return 2
    if args.slice:
        tests = shard(tests, *args.slice, weights)
        print("shard {0}/{1}: {2} of {3} test files".format(*args.slice, len(tests), len(every)))
    if args.affected:
        tests, lines, changes = plan_affected(tests, args.affected)
        print("\n".join(lines), flush=True)
    if args.list:
        print("\n".join(tests))
        print("{0} test files selected; no tests run".format(len(tests)))
        return 0
    try:
        settings = runner_platform.GateSettings()
        slots, off = make_slots(settings)
    except runner_platform.GateConfigError as error:
        print("FAIL {0}".format(error))
        return 2
    if (len(tests) > 150 and not args.files and os.environ.get("CI") != "true" and
            os.environ.get("KSTYLEUI_FULL") != "1" and slots and slots.others()):
        print("Beast speed rule: refusing {0} test files while other runs hold shared slots; "
              "set KSTYLEUI_FULL=1 to force, or pass explicit files. Preview with --list.".format(len(tests)))
        return 2
    command, label = interpreter()
    if command is None:
        print(label)
        return 2
    seconds, megabytes = budgets()
    try:
        measured = budgeted(command)
    except OSError as error:
        print("FAIL cannot tell which Lua {0} is: {1}. {2}".format(command[0], error, LUA51_HELP))
        return 2
    strict_cpu = measured and cpu_enforced()
    try:
        allowances = load_allowances() if measured else {}
    except (OSError, ValueError) as error:
        print("FAIL " + str(error))
        return 1
    factor = cpu_factor()
    seconds *= factor
    allowances = {name: limit * factor for name, limit in allowances.items()}
    try:
        jobs = jobs_for(args, settings, slots)
    except runner_platform.GateConfigError as error:
        print("FAIL {0}".format(error))
        return 2
    memory = make_pool()
    peaks = load_weights("peaks.json")
    crowd = Crowd() if runner_platform.hosted() else None
    print(label)
    print(("budget {0} CPU s and {1:.0f} MB per test file".format(fmt(seconds), megabytes) if measured else
           "not budgeted: CPU requires default PUC Lua 5.1.5 (_VERSION=Lua 5.1, jit=nil); LUA overrides are not budgeted") +
          "; CPU overruns {0}; memory limit {1:.0f} MB; CPU platform factor {2:g}; wall-clock hang guard {3}".format(
              "fail on Mac CI" if strict_cpu else "warn only", megabytes, factor,
              "max({0} s, 5 x file CPU limit)".format(fmt(HANG_GUARD)) if measured else "{0} s".format(fmt(HANG_GUARD))), flush=True)
    if not measured:
        seconds = None
    start_load = load_now()
    print("machine load {0} on {1} CPUs; {2}".format(fmt(start_load), os.cpu_count() or 0, off or (
        "worker slots: {0} for every run on this machine, {1} held by other runs".format(slots.count, slots.others()))), flush=True)
    print("{0} at a time; {1}".format(jobs, "memory: {0} MB for this run's files, each reserving its recorded peak plus {1:.0f}% "
                                            "up to {2:.0f} MB, or {2:.0f} MB without one".format(memory.size, MARGIN * 100, megabytes)
                                      if memory else "memory: not limited"), flush=True)
    if crowd:
        print("long files: a file recorded at {0:g} s or more runs beside at most one other, as the runner's CPUs share cores".format(
            LONG_SECONDS), flush=True)

    locale_lines, locale_ok = [], True
    if args.affected:
        locale_lines, locale_ok = locale_check(changes)
    expected = weigh(tests, weights)
    order = sorted(tests, key=lambda test: -expected[test])

    start = time.monotonic()
    records, hashes = {}, {}
    with tempfile.TemporaryDirectory() as logs:
        progress_lock = threading.Lock()
        completed = 0

        def task(path):
            nonlocal completed
            stem = Path(path).stem
            trace = os.path.join(logs, stem + ".trace") if args.affected else None
            limit = allowances.get(Path(path).name, seconds)
            hang_seconds = limit / factor if limit is not None and sys.platform == "linux" else limit
            result = run_one(command, path, os.path.join(logs, stem + ".out"),
                             hang_limit(hang_seconds), trace, slots, memory, reservation(path, peaks, megabytes),
                             crowd, expected[path] >= LONG_SECONDS)
            with progress_lock:
                completed += 1
                print("progress: {0}/{1} test files done".format(completed, len(tests)), flush=True)
            return result

        pool = ThreadPoolExecutor(max_workers=jobs)
        try:
            results = dict(zip(order, pool.map(task, order)))
        except BaseException:
            CHILDREN.stop_all()
            pool.shutdown(wait=True, cancel_futures=True)
            raise
        pool.shutdown()
        wall = time.monotonic() - start

        passed = failed = 0
        for path in tests:
            name, result = Path(path).stem, results[path]
            print("usage: {0} cpu={1} wall={2} peak_mb={3}".format(
                Path(path).name, "{0:.6f}".format(result["cpu"]) if result["cpu"] is not None else "n/a",
                "{0:.6f}".format(result["seconds"]), memory_text(result["mb"])))
            if measured and (result["cpu"] is None or result["mb"] is None):
                print("not budgeted: {0}: OS CPU or peak memory measurement unavailable".format(name))
            allowance = allowances.get(Path(path).name)
            lines = problems(name, result, allowance if allowance is not None else seconds, megabytes, strict_cpu)
            if (args.margins and sys.platform == "darwin" and allowance is not None and result["ok"] and
                    result["cpu"] is not None and result["cpu"] < ALLOWANCE_THRESHOLD):
                print("allowance review: {0} is below 16 CPU s here; remove its line only after every sampled Mac agrees (LEE-5827)".format(name))
            if args.affected and result["ok"]:
                try:
                    with open(os.path.join(logs, name + ".trace"), encoding="utf-8", errors="replace") as trace:
                        records[path] = dict(affected.record_from_trace(trace.read(), os.getcwd()), sha=affected.fingerprint(path))
                except OSError:
                    pass
                else:
                    try:
                        records[path]["seen"] = affected.seen(records[path], memo=hashes)
                    except (OSError, RuntimeError):
                        pass
            for line in lines:
                print(line)
            if result["ok"] and not any(line.startswith("FAIL ") for line in lines):
                with open(os.path.join(logs, name + ".out"), encoding="utf-8", errors="replace") as log:
                    for line in log:
                        if line.startswith("WARN ") or (name.startswith("test-perf") and "B/call on addon lines" in line):
                            print(line.rstrip())
                passed += 1
                continue
            failed += 1
            if not result["ok"] and not result["stopped"]:
                print("FAIL " + name)
                with open(os.path.join(logs, name + ".out"), encoding="utf-8", errors="replace") as log:
                    tail = log.read().splitlines()[-TAIL_LINES:]
                for line in tail:
                    print(line)

    if locale_lines:
        print("\n".join(locale_lines))
    failed += 0 if locale_ok else 1

    if records:
        try:
            affected.save_records(records)
        except OSError as error:
            print("affected: could not save what the tests load to {0}: {1}".format(affected.cache_path(), error))
    if args.affected:
        try:
            affected.save_traced(tests, records, args.slice)
        except OSError as error:
            print("affected: could not save which tests ran to {0}: {1}".format(os.environ.get("KSTYLEUI_DEPS_TRACED"), error))

    print("slowest:")
    ranked = sorted(tests, key=lambda path: results[path]["seconds"], reverse=True)
    for path in ranked[:SLOWEST]:
        print("  {0:6.1f} s {1:>6} MB  {2}".format(results[path]["seconds"], memory_text(results[path]["mb"]), Path(path).stem))
    if args.margins:
        near = [path for path in ranked if near_budget(results[path], allowances.get(Path(path).name, seconds), megabytes)]
        print("within {0:.0f}% of the budget, run alone:".format(MARGIN * 100) + ("" if near else " none"))
        for path in near:
            result = results[path]
            limit = allowances.get(Path(path).name, seconds)
            print("  {0} CPU s ({1}%) {2:>6} MB ({3}%), load {4}  {5}".format(
                fmt(result["cpu"]), fmt(100 * result["cpu"] / limit) if result["cpu"] is not None and limit is not None else "n/a", memory_text(result["mb"]),
                fmt(100 * result["mb"] / megabytes) if result["mb"] is not None else "n/a",
                fmt(result["load"]), Path(path).stem))
    total = sum(result["seconds"] for result in results.values())
    print("total {0:.1f} s of test time in {1:.1f} s, {2} at a time".format(total, wall, jobs))
    print("peak: at most {0} test processes alive at once".format(CHILDREN.peak))
    loads = [result["load"] for result in results.values() if result["load"] is not None]
    seen = "machine load {0} at the start, {1} at the end, {2} at most when a test started".format(
        fmt(start_load), fmt(load_now()), fmt(max(loads, default=start_load)))
    if slots:
        seen += "; waited {0:.1f} s for worker slots, other runs held up to {1} of {2}".format(slots.waited, slots.peak_others, slots.count)
    if memory:
        seen += "; waited {0:.1f} s for memory".format(memory.waited)
    if crowd:
        seen += "; waited {0:.1f} s beside long files".format(crowd.waited)
    print(seen)
    if args.write_weights and failed == 0:
        measured = {Path(path).name: round(results[path]["seconds"], 1) for path in tests}
        (HERE / "weights.json").write_text(json.dumps(measured, indent=1, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
        print("wrote {0} weights to {1}".format(len(measured), HERE / "weights.json"))
        peaked = {Path(path).name: round(results[path]["mb"]) for path in tests if results[path]["mb"] is not None}
        (HERE / "peaks.json").write_text(json.dumps(peaked, indent=1, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
        print("wrote {0} peaks to {1}".format(len(peaked), HERE / "peaks.json"))
    summary = "passed {0}, failed {1}".format(passed, failed)
    if args.affected:
        summary += " (affected mode: {0} of {1} test files ran; the other {2} did not; the nightly run runs them all)".format(
            len(tests), len(every), len(every) - len(tests))
    print(summary)
    return 0 if failed == 0 else 1


def terminated(signum, frame):
    raise SystemExit(128 + signum)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, terminated)
    try:
        sys.exit(main(sys.argv[1:]))
    except KeyboardInterrupt:
        sys.exit(130)
