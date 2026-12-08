"""OS process accounting, nonblocking worker-slot locks and this machine's gate settings for run_all.py and
Tools/tests/run_suite.py."""

import ctypes
import errno
import os
import re
import signal
import sys

WINDOWS = os.name == "nt"
SLOT_LOCK_BYTES = 1
GATE_MINIMUM = {"KSTYLEUI_SLOTS": 0, "JOBS": 1, "KSTYLEUI_PY_JOBS": 1}
GATE_KEY = re.compile(r"(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)(?![A-Za-z0-9_])")
GATE_VALUE = re.compile(r"=([\"']?)([0-9]+)\1(?:\s+#.*)?")
if WINDOWS:
    import msvcrt
else:
    import fcntl


def try_lock(guard, windows=WINDOWS, locker=None, constants=None):
    constants = constants or (msvcrt if windows else fcntl)
    guard.seek(0)
    try:
        if windows:
            (locker or msvcrt.locking)(guard.fileno(), constants.LK_NBLCK, SLOT_LOCK_BYTES)
        else:
            (locker or fcntl.flock)(guard.fileno(), constants.LOCK_EX | constants.LOCK_NB)
    except OSError as error:
        if error.errno in (errno.EACCES, errno.EAGAIN, errno.EDEADLK):
            return False
        raise
    return True


def kill(child, windows=WINDOWS):
    try:
        if windows:
            child.kill()
        else:
            os.killpg(child.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass


class MemoryCounters(ctypes.Structure):
    _fields_ = [("cb", ctypes.c_uint32), ("PageFaultCount", ctypes.c_uint32)] + [
        (name, ctypes.c_size_t) for name in (
            "PeakWorkingSetSize", "WorkingSetSize", "QuotaPeakPagedPoolUsage", "QuotaPagedPoolUsage",
            "QuotaPeakNonPagedPoolUsage", "QuotaNonPagedPoolUsage", "PagefileUsage", "PeakPagefileUsage")]


def windows_usage(handle, memory_api=None, times_api=None):
    try:
        memory_api = memory_api or ctypes.windll.psapi.GetProcessMemoryInfo
        times_api = times_api or ctypes.windll.kernel32.GetProcessTimes
        memory = MemoryCounters()
        memory.cb = ctypes.sizeof(memory)
        created, exited, kernel, user = (ctypes.c_uint64() for _ in range(4))
        memory_ok = memory_api(ctypes.c_void_p(int(handle)), ctypes.byref(memory), memory.cb)
        times_ok = times_api(ctypes.c_void_p(int(handle)), *map(ctypes.byref, (created, exited, kernel, user)))
        return (memory.PeakPagefileUsage / (1 << 20) if memory_ok else None,
                (kernel.value + user.value) / 10_000_000 if times_ok else None)
    except (OSError, AttributeError):
        return None, None


class MemoryStatus(ctypes.Structure):
    _fields_ = [("dwLength", ctypes.c_uint32), ("dwMemoryLoad", ctypes.c_uint32)] + [
        (name, ctypes.c_uint64) for name in (
            "ullTotalPhys", "ullAvailPhys", "ullTotalPageFile", "ullAvailPageFile", "ullTotalVirtual", "ullAvailVirtual",
            "ullAvailExtendedVirtual")]


def hosted():
    """True on a GitHub-hosted runner: a fresh machine that runs nothing else."""
    return os.environ.get("CI") == "true" and os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted"


class GateConfigError(Exception):
    """A count a run uses cannot be trusted: the gate config cannot be read, a line in it for that count cannot be used,
    or the environment sets that count to something that is not a whole number."""


def gate_settings(keys):
    """Return {key: whole number} for the counts this run uses, read once: a key set and not empty in the environment
    wins, else the last line for it in this machine's gate config. A runner calls this once with its own keys and passes
    the result on, so one run never mixes two versions of the file, and a count only another runner uses never stops
    it. Raises GateConfigError when any of keys cannot be trusted."""
    values, problems = gate_config()
    settings = {}
    for key in keys:
        if key in problems:
            raise GateConfigError(problems[key])
        explicit = os.environ.get(key)
        if explicit:
            try:
                settings[key] = int(explicit)
            except ValueError:
                raise GateConfigError("{0} in the environment is not a whole number".format(key)) from None
        elif key in values:
            settings[key] = values[key]
    return settings


def gate_config():
    """Return ({key: number}, {key: problem}) from KSTYLEUI_GATE_CONFIG, or ~/.config/kstyleui/gate.env when it is not
    set. The file is read, never run, and this is its only reader: run-all.sh and gate.sh leave it to the Python they
    start. A count line is KEY=VALUE, with an optional leading export, a quoted value or a trailing # comment, and the
    last one for a key wins. The first line for a key that is not such a line is that key's problem. A line for no key is
    reported on stderr and ignored. Reports name the line by number and reason, never its text, which may hold a value
    that must not reach a log. A file that cannot be read raises GateConfigError, unless it is the default file and does
    not exist."""
    named = os.environ.get("KSTYLEUI_GATE_CONFIG")
    path = named or os.path.join(os.path.expanduser("~"), ".config", "kstyleui", "gate.env")
    try:
        with open(path, encoding="utf-8", errors="replace") as config:
            lines = config.read().splitlines()
    except OSError as error:
        if not named and isinstance(error, FileNotFoundError):
            return {}, {}
        raise GateConfigError("gate config {0}: cannot read it ({1})".format(path, error.strerror or error)) from None
    values, problems = {}, {}
    for number, line in enumerate(lines, 1):
        text = line.strip()
        if not text or text.startswith("#"):
            continue
        named_key = GATE_KEY.match(text)
        if not named_key or named_key.group(1) not in GATE_MINIMUM:
            print("gate config {0} line {1}: ignored, it sets none of KSTYLEUI_SLOTS, JOBS or KSTYLEUI_PY_JOBS".format(
                path, number), file=sys.stderr)
            continue
        key = named_key.group(1)
        try:
            values[key] = gate_count(key, text[named_key.end():])
        except ValueError as reason:
            problems.setdefault(key, "gate config {0} line {1}: {2}".format(path, number, reason))
    return values, problems


def gate_count(key, assignment):
    """Return the number a gate config line sets for key, given the text after the key, or raise ValueError saying why
    it sets none."""
    match = GATE_VALUE.fullmatch(assignment)
    if not match:
        raise ValueError("{0} is not set to a whole number in ASCII digits".format(key))
    try:
        value = int(match.group(2))
    except ValueError:
        raise ValueError("the value of {0} is too long to be a number".format(key)) from None
    if value < GATE_MINIMUM[key]:
        raise ValueError("{0} is under its minimum of {1}".format(key, GATE_MINIMUM[key]))
    return value


def total_memory_mb(windows=WINDOWS, status_api=None):
    """Return the machine's physical memory in MB, or None when it cannot be read."""
    try:
        if windows:
            status = MemoryStatus()
            status.dwLength = ctypes.sizeof(status)
            if not (status_api or ctypes.windll.kernel32.GlobalMemoryStatusEx)(ctypes.byref(status)):
                return None
            total = status.ullTotalPhys
        else:
            total = os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_PHYS_PAGES")
    except (OSError, ValueError, AttributeError):
        return None
    return total / (1 << 20) if total > 0 else None


def wait(child, windows=WINDOWS):
    if windows:
        child.wait()
        return windows_usage(child._handle)
    _, status, usage = os.wait4(child.pid, 0)
    child.returncode = os.waitstatus_to_exitcode(status)
    divisor = (1 << 20) if sys.platform == "darwin" else 1024
    return usage.ru_maxrss / divisor, usage.ru_utime + usage.ru_stime
