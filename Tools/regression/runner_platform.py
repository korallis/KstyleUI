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
GATE_LINE = re.compile(r"(?:export\s+)?([A-Z_]+)=([\"']?)([0-9]+)\2(?:\s+#.*)?")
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


def gate_settings():
    """Return this run's counts as {key: whole number}, read once: a key set and not empty in the environment wins,
    else this machine's gate config. A runner calls this once and passes the result on, so one run never mixes two
    versions of the file."""
    settings = gate_config()
    for key in GATE_MINIMUM:
        explicit = os.environ.get(key)
        if explicit:
            settings[key] = int(explicit)
    return settings


def gate_config():
    """Return {key: number} from KSTYLEUI_GATE_CONFIG, or ~/.config/kstyleui/gate.env when it is not set.

    The file is read, never run, and this is its only reader: run-all.sh and gate.sh leave it to the Python they start.
    Only KEY=VALUE lines count, with an optional leading export, a quoted value or a trailing # comment; the last good
    line for a key wins. Any other line that is not blank or a comment is reported on stderr and sets nothing. A file
    that cannot be read is reported too and sets nothing, unless it is the default file and does not exist."""
    named = os.environ.get("KSTYLEUI_GATE_CONFIG")
    path = named or os.path.join(os.path.expanduser("~"), ".config", "kstyleui", "gate.env")
    try:
        with open(path, encoding="utf-8", errors="replace") as config:
            lines = config.read().splitlines()
    except OSError as error:
        if named or not isinstance(error, FileNotFoundError):
            print("gate config {0}: cannot read it ({1}); using the environment and this machine's defaults".format(
                path, error.strerror or error), file=sys.stderr)
        return {}
    values = {}
    for number, line in enumerate(lines, 1):
        text = line.strip()
        if not text or text.startswith("#"):
            continue
        count = gate_count(text)
        if count is None:
            print("gate config {0} line {1}: ignored, it sets no count: {2}{3}".format(
                path, number, text[:40], "..." if len(text) > 40 else ""), file=sys.stderr)
            continue
        key, value = count
        values[key] = value
    return values


def gate_count(text):
    """Return (key, number) for one gate config line, or None when the line sets nothing: a key outside GATE_MINIMUM,
    or a value that is not a whole number in ASCII digits, is too long to convert or is under the key's minimum."""
    match = GATE_LINE.fullmatch(text)
    if not match or match.group(1) not in GATE_MINIMUM:
        return None
    try:
        value = int(match.group(3))
    except ValueError:
        return None
    return (match.group(1), value) if value >= GATE_MINIMUM[match.group(1)] else None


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
