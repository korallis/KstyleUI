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
GATE_KEY = re.compile(r"(?:export[ \t]+)?([A-Za-z_][A-Za-z0-9_]*)(?![A-Za-z0-9_])")
GATE_VALUE = re.compile(r"=([\"']?)([0-9]+)\1(?:[ \t]+#.*)?")
ASCII_DIGITS = re.compile(r"[0-9]+")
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
    """A count a run uses cannot be trusted: the gate config cannot be read, or a line in it or the environment sets that
    count to something other than a whole number in ASCII digits at or above its minimum."""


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
                settings[key] = gate_count(key, explicit)
            except ValueError as reason:
                raise GateConfigError("{0} in the environment {1}".format(key, reason)) from None
        elif key in values:
            settings[key] = values[key]
    return settings


def gate_config():
    """Return ({key: number}, {key: problem}) from KSTYLEUI_GATE_CONFIG, or ~/.config/kstyleui/gate.env when it is not
    set. The file is read, never run, and this is its only reader: run-all.sh and gate.sh leave it to the Python they
    start. Lines end only at a line end and spaces and tabs are the only blanks, as in a shell, and a leading byte order
    mark, which some Windows editors write, is skipped. A count line is KEY=VALUE, with an optional leading export, a
    quoted value or a trailing # comment, and the last one for a key wins. The first line for a key that is not such a
    line is that key's problem. A line for no key is reported on stderr and ignored. Reports name the line by number and
    reason, never its text, which may hold a value that must not reach a log. A file that cannot be read raises
    GateConfigError, as does one that is not UTF-8 text, unless it is the default file and nothing, not even a broken
    link, is there."""
    named = os.environ.get("KSTYLEUI_GATE_CONFIG")
    path = named or os.path.join(os.path.expanduser("~"), ".config", "kstyleui", "gate.env")
    try:
        with open(path, encoding="utf-8-sig") as config:
            lines = config.read().split("\n")
    except OSError as error:
        if not named and isinstance(error, FileNotFoundError) and not os.path.lexists(path):
            return {}, {}
        raise GateConfigError("gate config {0}: cannot read it ({1})".format(path, error.strerror or error)) from None
    except UnicodeDecodeError:
        raise GateConfigError("gate config {0}: cannot read it (it is not UTF-8 text)".format(path)) from None
    values, problems = {}, {}
    for number, line in enumerate(lines, 1):
        text = line.strip(" \t")
        if not text or text.startswith("#"):
            continue
        named_key = GATE_KEY.match(text)
        if not named_key or named_key.group(1) not in GATE_MINIMUM:
            print("gate config {0} line {1}: ignored, it sets none of KSTYLEUI_SLOTS, JOBS or KSTYLEUI_PY_JOBS".format(
                path, number), file=sys.stderr)
            continue
        key = named_key.group(1)
        assignment = GATE_VALUE.fullmatch(text[named_key.end():])
        try:
            values[key] = gate_count(key, assignment.group(2) if assignment else "")
        except ValueError as reason:
            problems.setdefault(key, "gate config {0} line {1}: {2} {3}".format(path, number, key, reason))
    return values, problems


def gate_count(key, value):
    """Return the count value sets for key, from the environment or a gate config line, or raise ValueError saying why
    it sets none: a count is a whole number in ASCII digits at or above the key's minimum."""
    if not ASCII_DIGITS.fullmatch(value):
        raise ValueError("is not set to a whole number in ASCII digits")
    try:
        count = int(value)
    except ValueError:
        raise ValueError("is too long to be a number") from None
    if count < GATE_MINIMUM[key]:
        raise ValueError("is under its minimum of {0}".format(GATE_MINIMUM[key]))
    return count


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
