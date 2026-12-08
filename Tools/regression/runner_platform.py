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
GATE_KEY = re.compile(r"(?:export[ \t]+)?([^ \t=]*)")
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
    """A count a run reads cannot be trusted: the gate config cannot be read, or the value the run would use, from the
    environment or the gate config, is not a whole number in ASCII digits at or above the key's minimum."""


class GateSettings:
    """This run's counts. The environment and the gate config are each read once, as the run starts, so one run never
    mixes two versions of either. A count is checked only when the run reads it, so a count it does not use in this mode,
    or one only the other runner uses, never stops it. Raises GateConfigError when the gate config cannot be read."""

    def __init__(self):
        self.environment = {key: os.environ.get(key) for key in GATE_MINIMUM}
        self.lines = gate_config()

    def get(self, key, default=None):
        """Return key's count: the environment's when it is set and not empty, else the one on the gate config's last
        line for key, as in a shell, else default. Raises GateConfigError when that value is not a count."""
        explicit = self.environment[key]
        if explicit:
            source, value = "{0} in the environment".format(key), explicit
        elif key in self.lines:
            line, assignment = self.lines[key]
            match = GATE_VALUE.fullmatch(assignment)
            source, value = "{0}: {1}".format(line, key), (match.group(2) if match else "")
        else:
            return default
        try:
            return gate_count(key, value)
        except ValueError as reason:
            raise GateConfigError("{0} {1}".format(source, reason)) from None


def gate_config():
    """Return {key: ("gate config PATH line N", text after the key)} for the last line naming each key in
    KSTYLEUI_GATE_CONFIG, or ~/.config/kstyleui/gate.env when it is not set. The file is read, never run, and this is
    its only reader: run-all.sh and gate.sh leave it to the Python they start. Lines end only at a line end and spaces
    and tabs are the only blanks, as in a shell, and a leading byte order mark, which some Windows editors write, is
    skipped. A line names a key when it starts with it, after an optional export, up to a blank or =. A line that is not
    blank or a comment and names none of the three keys is reported on stderr and ignored. A report names the line by
    number and reason, never its text, which may hold a value that must not reach a log. A file that cannot be read
    raises GateConfigError, as does one that is not UTF-8 text, unless it is the default file and nothing, not even a
    broken link, is there."""
    named = os.environ.get("KSTYLEUI_GATE_CONFIG")
    path = named or os.path.join(os.path.expanduser("~"), ".config", "kstyleui", "gate.env")
    try:
        with open(path, encoding="utf-8-sig") as config:
            lines = config.read().split("\n")
    except OSError as error:
        if not named and isinstance(error, FileNotFoundError) and not os.path.lexists(path):
            return {}
        raise GateConfigError("gate config {0}: cannot read it ({1})".format(path, error.strerror or error)) from None
    except UnicodeDecodeError:
        raise GateConfigError("gate config {0}: cannot read it (it is not UTF-8 text)".format(path)) from None
    named_lines = {}
    for number, line in enumerate(lines, 1):
        text = line.strip(" \t")
        if not text or text.startswith("#"):
            continue
        match = GATE_KEY.match(text)
        key = match.group(1)
        if key not in GATE_MINIMUM:
            print("gate config {0} line {1}: ignored, it sets none of KSTYLEUI_SLOTS, JOBS or KSTYLEUI_PY_JOBS".format(
                path, number), file=sys.stderr)
            continue
        named_lines[key] = ("gate config {0} line {1}".format(path, number), text[match.end():])
    return named_lines


def gate_count(key, value):
    """Return the count value sets for key, or raise ValueError saying why it sets none: a count is a whole number in
    ASCII digits at or above the key's minimum."""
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
