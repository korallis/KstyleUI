"""Tests for Tools/regression/run-all.sh and the runner it starts, run_all.py.

The runner only runs "<interpreter> <file>"; Python fixtures exercise the same contract on every OS.
"""

import json
import contextlib
import ctypes
import errno
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from types import SimpleNamespace
import unittest
from unittest import mock
from pathlib import Path

from Tools.tests.subprocess_budget import run as budgeted_run, runner_environment, symlink_or_skip

REGRESSION = Path(__file__).resolve().parents[1] / "regression"
BASH = shutil.which("bash")
sys.path.insert(0, str(REGRESSION))


class PortableRunnerTest(unittest.TestCase):
    def setUp(self):
        import run_all
        self.runner = run_all
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.folder = Path(self.tmp.name)

    def run_python(self, source, limit=10):
        script = self.folder / "test.py"
        script.write_text(source, encoding="utf-8")
        return self.runner.run_one([sys.executable], str(script), self.folder / "log", limit)

    def test_timeout_kills_the_native_child(self):
        start = time.monotonic()
        result = self.run_python("import time; time.sleep(30)", limit=0.3)
        self.assertTrue(result["stopped"])
        self.assertFalse(result["ok"])
        self.assertLess(time.monotonic() - start, 5)
        self.assertRegex(self.runner.problems("test", result, None, None)[0],
                         r"^FAIL test: stopped by the 0\.3 s wall-clock hang guard after (\d+(\.\d)?|n/a) CPU s; "
                         r"the load was (\d+(\.\d)?|n/a) on \d+ CPUs when it started\.$")

    def test_peak_memory_still_fails_the_budget_after_memory_is_freed(self):
        result = self.run_python("x = bytearray(100 << 20); del x")
        self.assertTrue(result["ok"])
        self.assertGreater(result["mb"], 90)
        self.assertIn("peaked at", self.runner.problems("test", result, 10, 50)[0])

    def test_shard_selection_is_unchanged(self):
        tests = ["a", "b", "c", "d"]
        weights = {"a": 9, "b": 8, "c": 2, "d": 1}
        self.assertEqual(self.runner.shard(tests, 1, 2, weights), ["a", "d"])
        self.assertEqual(self.runner.shard(tests, 2, 2, weights), ["b", "c"])

    def machine(self, cpus, memory_mb, environment):
        environment = dict({"KSTYLEUI_GATE_CONFIG": os.devnull, "KSTYLEUI_SLOT_DIR": str(self.folder / "slots")}, **environment)
        stack = contextlib.ExitStack()
        stack.enter_context(mock.patch.dict(os.environ, environment, clear=True))
        stack.enter_context(mock.patch.object(self.runner.os, "cpu_count", return_value=cpus))
        stack.enter_context(mock.patch.object(self.runner.runner_platform, "total_memory_mb", return_value=memory_mb))
        return stack

    def test_worker_slots_leave_a_quarter_of_the_cpus_and_the_memory_free(self):
        # Intent: Lee, 7 Dec 2026, "use whatever resources are available": the count follows the machine, 14 on this
        # 18-CPU, 128 GB Mac, and neither the release gate nor a forced run (KSTYLEUI_FULL=1) changes it.
        gb = 1024
        for cpus, memory_mb, environment, expected in (
                (18, 128 * gb, {}, 14), (18, 128 * gb, {"KSTYLEUI_RELEASE": "1"}, 14), (18, 128 * gb, {"KSTYLEUI_FULL": "1"}, 14),
                (64, 512 * gb, {}, 48), (8, 16 * gb, {}, 6), (18, 8 * gb, {}, 4), (18, None, {}, 14), (2, 4 * gb, {}, 2),
                (1, gb, {}, 2), (None, None, {}, 2)):
            with self.subTest(cpus=cpus, memory_mb=memory_mb, environment=environment), self.machine(cpus, memory_mb, environment):
                self.assertEqual(self.runner.default_slots(), expected)

    def test_a_local_run_is_as_wide_as_the_slot_table_unless_jobs_is_set(self):
        # Intent: KSTYLEUI_SLOTS alone sets both the machine-wide locks and the run's own width, so an --affected gate
        # runs at the slot count without JOBS, and the release gate is never narrower than a normal run.
        runs = {"affected": SimpleNamespace(margins=False, affected="origin/staging"),
                "full": SimpleNamespace(margins=False, affected=None)}
        for environment, slots, jobs in (({}, 14, 14), ({"KSTYLEUI_RELEASE": "1", "KSTYLEUI_FULL": "1"}, 14, 14),
                                         ({"KSTYLEUI_SLOTS": "20"}, 20, 20), ({"KSTYLEUI_SLOTS": "3"}, 3, 3),
                                         ({"KSTYLEUI_SLOTS": "20", "KSTYLEUI_RELEASE": "1"}, 20, 20),
                                         ({"KSTYLEUI_SLOTS": "0"}, None, 14), ({"KSTYLEUI_SLOTS": "20", "JOBS": "5"}, 20, 5)):
            with self.subTest(environment=environment), self.machine(18, 128 * 1024, environment):
                settings = self.runner.runner_platform.GateSettings()
                table, _ = self.runner.make_slots(settings)
                self.assertEqual(table.count if table else None, slots)
                for name, args in runs.items():
                    self.assertEqual(self.runner.jobs_for(args, settings, table), jobs, name)

    def test_a_run_whose_slot_folder_cannot_be_used_is_never_as_wide_as_the_slot_count(self):
        # Intent: DC-20261207-18, Codex r5: a run whose slot folder could not be used held no locks and had no clamp, yet
        # still took its width from KSTYLEUI_SLOTS, so 99 slots ran 99 files at once. Without slots it is as wide as JOBS,
        # else default_slots(), as with KSTYLEUI_SLOTS=0.
        blocker = self.folder / "blocker"
        blocker.write_text("a file, not a folder\n", encoding="utf-8")
        read_only = self.folder / "read-only"
        read_only.mkdir()
        read_only.chmod(0o555)
        self.addCleanup(read_only.chmod, 0o755)
        lock_is_a_folder = self.folder / "lock-is-a-folder"
        (lock_is_a_folder / "worker-slot-0.lock").mkdir(parents=True)
        runs = (SimpleNamespace(margins=False, affected=None), SimpleNamespace(margins=False, affected="origin/staging"))
        for name, folder in (("under a file", blocker / "slots"), ("read-only", read_only), ("a lock path is a folder", lock_is_a_folder)):
            with self.subTest(name):
                if name == "read-only" and (os.name == "nt" or os.geteuid() == 0):
                    self.skipTest("a read-only folder still takes new files on Windows and for root")
                for environment, width in (({"KSTYLEUI_SLOTS": "99"}, 14), ({"KSTYLEUI_SLOTS": "99", "JOBS": "40"}, 40)):
                    with self.machine(18, 128 * 1024, dict(environment, KSTYLEUI_SLOT_DIR=str(folder))):
                        settings = self.runner.runner_platform.GateSettings()
                        table, off = self.runner.make_slots(settings)
                        self.assertIsNone(table)
                        self.assertTrue(off.startswith("worker slots: off, cannot use " + str(folder)), off)
                        for args in runs:
                            self.assertEqual(self.runner.jobs_for(args, settings, table), width, environment)

    def test_the_environment_beats_the_gate_config_and_the_config_beats_the_machine(self):
        # Intent: DC-20261207-18. An agent whose shell started before a count was exported still reads this machine's
        # file; a count set in the environment still wins, and a file that sets none leaves the machine's default.
        config = self.folder / "gate.env"
        affected = SimpleNamespace(margins=False, affected="origin/staging")
        for text, environment, slots, jobs in (
                (None, {}, 14, 14), ("KSTYLEUI_SLOTS=9\n", {}, 9, 9), ("KSTYLEUI_SLOTS=9\nJOBS=5\n", {}, 9, 5),
                ("KSTYLEUI_SLOTS=9\nJOBS=5\n", {"KSTYLEUI_SLOTS": "20"}, 20, 5), ("KSTYLEUI_SLOTS=9\nJOBS=5\n", {"JOBS": "3"}, 9, 3),
                ("KSTYLEUI_SLOTS=9\nJOBS=5\n", {"KSTYLEUI_SLOTS": "", "JOBS": ""}, 9, 5), ("KSTYLEUI_SLOTS=0\n", {}, None, 14),
                ("KSTYLEUI_PY_JOBS=3\n", {}, 14, 14)):
            if text is not None:
                config.write_text(text, encoding="utf-8", newline="\n")
            environment = dict(environment, KSTYLEUI_GATE_CONFIG=os.devnull if text is None else str(config))
            with self.subTest(text=text, environment=environment), self.machine(18, 128 * 1024, environment), \
                    contextlib.redirect_stderr(io.StringIO()):
                settings = self.runner.runner_platform.GateSettings()
                table, _ = self.runner.make_slots(settings)
                self.assertEqual(table.count if table else None, slots)
                self.assertEqual(self.runner.jobs_for(affected, settings, table), jobs)

    def counts(self, settings):
        return {key: settings.get(key) for key in self.runner.runner_platform.GATE_MINIMUM}

    def test_the_gate_config_is_read_never_run_and_a_line_for_no_count_is_reported_by_number(self):
        # Intent: DC-20261207-18, interrogate on e2dc7ec38: JOBS.PER_CPU=2 and JOBS-PER-CPU=2 were read as bad JOBS lines
        # and stopped the run. A line names a key only up to a blank or =.
        config, ran = self.folder / "gate.env", self.folder / "ran"
        config.write_text("# this Mac\n\nexport KSTYLEUI_SLOTS=12\nJOBS='7'  # quoted, with a note\nKSTYLEUI_PY_JOBS=\"8\"\n"
                          "OTHER=3\nexport\nKSTYLEUI_SLOTS_EXTRA=4\njobs=5\n# JOBS=9\ntouch {0}\n$(touch {0})\nexport\u00a0JOBS=4\n"
                          "JOBS.PER_CPU=2\nJOBS-PER-CPU=2\n=3\n".format(ran), encoding="utf-8", newline="\n")
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            self.assertEqual(self.counts(self.runner.runner_platform.GateSettings()),
                             {"KSTYLEUI_SLOTS": 12, "JOBS": 7, "KSTYLEUI_PY_JOBS": 8})
        self.assertFalse(ran.exists())
        self.assertEqual(warnings.getvalue(), "".join(
            "gate config {0} line {1}: ignored, it sets none of KSTYLEUI_SLOTS, JOBS or KSTYLEUI_PY_JOBS\n".format(config, number)
            for number in (6, 7, 8, 9, 11, 12, 13, 14, 15, 16)))

    def test_a_bad_count_stops_a_run_that_reads_it_and_no_other(self):
        # Intent: DC-20261207-18, Codex r3: a count the reader could not use was reported and the run went on at this
        # machine's default, so the gate passed with counts nobody chose. The report names the line, never its value.
        platform = self.runner.runner_platform
        config = self.folder / "gate.env"
        not_a_number = "is not set to a whole number in ASCII digits"
        for line, key, reason in (("KSTYLEUI_PY_JOBS=five", "KSTYLEUI_PY_JOBS", not_a_number),
                                  ("KSTYLEUI_PY_JOBS=0", "KSTYLEUI_PY_JOBS", "is under its minimum of 1"),
                                  ("JOBS=0", "JOBS", "is under its minimum of 1"),
                                  ("KSTYLEUI_SLOTS=-1", "KSTYLEUI_SLOTS", not_a_number),
                                  ("KSTYLEUI_SLOTS = 4", "KSTYLEUI_SLOTS", not_a_number),
                                  ("JOBS 9", "JOBS", not_a_number),
                                  ("KSTYLEUI_SLOTS=\"4'", "KSTYLEUI_SLOTS", not_a_number),
                                  ("KSTYLEUI_SLOTS='4", "KSTYLEUI_SLOTS", not_a_number),
                                  ("JOBS=+6", "JOBS", not_a_number), ("JOBS=6#x", "JOBS", not_a_number),
                                  ("JOBS=\u0663", "JOBS", not_a_number), ("JOBS=4\u00a0", "JOBS", not_a_number),
                                  ("JOBS=4\u00a0# note", "JOBS", not_a_number),
                                  ("KSTYLEUI_SLOTS=1\x0c5", "KSTYLEUI_SLOTS", not_a_number),
                                  ("KSTYLEUI_SLOTS=3\x0c", "KSTYLEUI_SLOTS", not_a_number),
                                  ("KSTYLEUI_PY_JOBS=4\u2028", "KSTYLEUI_PY_JOBS", not_a_number),
                                  ("KSTYLEUI_SLOTS=" + "9" * 5000, "KSTYLEUI_SLOTS", "has more than 4 digits"),
                                  ("JOBS=10000", "JOBS", "has more than 4 digits")):
            config.write_text("KSTYLEUI_SLOTS=3\nJOBS=4\nKSTYLEUI_PY_JOBS=5\n{0}\n".format(line), encoding="utf-8", newline="\n")
            with self.subTest(line=line[:40]), mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                    contextlib.redirect_stderr(io.StringIO()) as warnings:
                settings = platform.GateSettings()
                with self.assertRaises(platform.GateConfigError) as stopped:
                    settings.get(key)
                self.assertEqual(str(stopped.exception), "gate config {0} line 4: {1} {2}".format(config, key, reason))
                for other, count in (("KSTYLEUI_SLOTS", 3), ("JOBS", 4), ("KSTYLEUI_PY_JOBS", 5)):
                    if other != key:
                        self.assertEqual(settings.get(other), count, other)
            self.assertEqual(warnings.getvalue(), "")

    def test_only_the_count_that_wins_is_checked(self):
        # Intent: DC-20261207-18, interrogate on e2dc7ec38: a bad JOBS line stopped the run even when a later line or the
        # environment set JOBS, though the environment and the last line win. As in a shell, an earlier line is replaced.
        platform = self.runner.runner_platform
        config = self.folder / "gate.env"
        # Interrogate on e8a96e8ea: export with no = sets nothing in a shell, so it must not replace JOBS=2 either.
        config.write_text("JOBS=auto\nJOBS=2\nexport JOBS\nexport\tJOBS # keep\nKSTYLEUI_SLOTS=auto\n", encoding="utf-8", newline="\n")
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config), "KSTYLEUI_SLOTS": "5"}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            self.assertEqual(self.counts(platform.GateSettings()), {"KSTYLEUI_SLOTS": 5, "JOBS": 2, "KSTYLEUI_PY_JOBS": None})
        self.assertEqual(warnings.getvalue(), "")

    def test_a_count_this_mode_of_run_does_not_read_never_stops_it(self):
        # Intent: DC-20261207-18, interrogate on e2dc7ec38: KSTYLEUI_SLOTS=auto stopped a GitHub-hosted run, which has no
        # slots, and JOBS=auto a --margins run, which runs one file at a time; staging ran both. Codex r4: CI without a
        # runner label turned the slots off but still sized the run from KSTYLEUI_SLOTS, so auto stopped it and 1 narrowed it.
        margins = SimpleNamespace(margins=True, affected=None)
        full = SimpleNamespace(margins=False, affected=None)
        for environment, width in (({"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted", "KSTYLEUI_SLOTS": "auto"}, 18),
                                   ({"CI": "true", "KSTYLEUI_SLOTS": "auto"}, 14), ({"CI": "true", "KSTYLEUI_SLOTS": "1"}, 14)):
            with self.subTest(environment=environment), self.machine(18, 128 * 1024, environment):
                settings = self.runner.runner_platform.GateSettings()
                table, off = self.runner.make_slots(settings)
                self.assertEqual((table, off), (None, "worker slots: off in CI"))
                self.assertEqual(self.runner.jobs_for(full, settings, table), width)
        with self.machine(18, 128 * 1024, {"JOBS": "auto"}):
            settings = self.runner.runner_platform.GateSettings()
            table, _ = self.runner.make_slots(settings)
            self.assertEqual(self.runner.jobs_for(margins, settings, table), 1)
            with self.assertRaisesRegex(self.runner.runner_platform.GateConfigError, r"^JOBS in the environment "):
                self.runner.jobs_for(full, settings, table)

    def test_a_gate_config_that_cannot_be_read_stops_the_run_unless_it_is_the_default_and_missing(self):
        # Intent: DC-20261207-18, Codex r2 and r3: a file named in KSTYLEUI_GATE_CONFIG, or a default file that is there,
        # that could not be opened left the gate at this machine's defaults and passing. A machine without the default file
        # is normal and says nothing. Interrogate on e2dc7ec38: a broken link at the default path was taken for no file.
        platform = self.runner.runner_platform
        home = self.folder / "home"
        default = home / ".config" / "kstyleui" / "gate.env"
        default.parent.mkdir(parents=True)
        for environment, unreadable in (({"KSTYLEUI_GATE_CONFIG": str(self.folder / "missing.env")}, self.folder / "missing.env"),
                                        ({"KSTYLEUI_GATE_CONFIG": str(self.folder)}, self.folder), ({}, None), ({}, default)):
            environment = dict(environment, HOME=str(home), USERPROFILE=str(home))
            with self.subTest(environment=environment), mock.patch.dict(os.environ, environment, clear=True), \
                    contextlib.redirect_stderr(io.StringIO()) as warnings:
                if unreadable == default:
                    symlink_or_skip(self, default, self.folder / "moved-away.env")
                if unreadable is None:
                    self.assertEqual(self.counts(platform.GateSettings()), dict.fromkeys(platform.GATE_MINIMUM))
                else:
                    with self.assertRaisesRegex(platform.GateConfigError,
                                                r"^gate config " + re.escape(str(unreadable)) + r": cannot read it \(.+\)$"):
                        platform.GateSettings().get("JOBS")
            self.assertEqual(warnings.getvalue(), "")
        # Interrogate on e8a96e8ea: a file where a folder on the default path should be leaves no default file to read.
        blocked = self.folder / "blocked-home"
        blocked.mkdir()
        (blocked / ".config").write_text("not a folder\n", encoding="utf-8")
        with mock.patch.dict(os.environ, {"HOME": str(blocked), "USERPROFILE": str(blocked)}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            self.assertEqual(self.counts(platform.GateSettings()), dict.fromkeys(platform.GATE_MINIMUM))
        self.assertEqual(warnings.getvalue(), "")
        default.unlink(missing_ok=True)
        default.mkdir()
        with mock.patch.dict(os.environ, {"HOME": str(home), "USERPROFILE": str(home)}, clear=True):
            with self.assertRaisesRegex(platform.GateConfigError, r"^gate config " + re.escape(str(default)) + r": cannot read it \(.+\)$"):
                platform.GateSettings().get("JOBS")

    def test_the_default_gate_config_under_home_is_read_and_only_while_it_is_there(self):
        # Intent: DC-20261207-18, crew after the prove pass: this Mac's gate.env sets 14 slots, which is also this Mac's
        # default, so a run at 14 never showed that the file at the default path is read. These counts differ from the
        # machine's defaults, and the same home without the file falls back to them.
        import run_suite
        platform = self.runner.runner_platform
        home = self.folder / "home"
        default = home / ".config" / "kstyleui" / "gate.env"
        default.parent.mkdir(parents=True)
        environment = runner_environment(HOME=str(home), USERPROFILE=str(home), KSTYLEUI_SLOT_DIR=str(self.folder / "slots"))
        del environment["KSTYLEUI_GATE_CONFIG"]
        full = SimpleNamespace(margins=False, affected=None)
        with mock.patch.dict(os.environ, environment, clear=True):
            machine_slots, machine_width = self.runner.default_slots(), run_suite.default_jobs()
            slots, width = (5 if machine_slots != 5 else 6), (3 if machine_width != 3 else 4)
            self.assertNotEqual(slots, machine_slots)
            self.assertNotEqual(width, machine_width)
            default.write_text("KSTYLEUI_SLOTS={0}\nKSTYLEUI_PY_JOBS={1}\n".format(slots, width), encoding="utf-8", newline="\n")
            settings = platform.GateSettings()
            table, _ = self.runner.make_slots(settings)
            self.assertEqual(table.count, slots)
            self.assertEqual(self.runner.jobs_for(full, settings, table), slots)
            self.assertEqual(settings.get("KSTYLEUI_PY_JOBS", machine_width), width)
            default.unlink()
            settings = platform.GateSettings()
            table, _ = self.runner.make_slots(settings)
            self.assertEqual(table.count, machine_slots)
            self.assertEqual(self.runner.jobs_for(full, settings, table), machine_slots)
            self.assertEqual(settings.get("KSTYLEUI_PY_JOBS", machine_width), machine_width)

    def test_a_gate_config_written_by_a_windows_editor_is_read_only_as_utf8_with_lf_line_ends(self):
        # Intent: DC-20261207-18, interrogate on e2dc7ec38: a byte order mark hid the first line's key, so a bad count on
        # it passed the gate and a good one was dropped. Codex r4: CRLF line ends were read, so a bare carriage return
        # could split one line into two. A file in UTF-16, which Windows PowerShell 5 writes by default, or with CRLF line
        # ends, which Notepad writes, stops the run that reads it instead of setting something else.
        platform = self.runner.runner_platform
        config = self.folder / "gate.env"
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            config.write_bytes("\ufeffKSTYLEUI_SLOTS=3\nJOBS=4\n".encode("utf-8"))
            self.assertEqual(self.counts(platform.GateSettings()), {"KSTYLEUI_SLOTS": 3, "JOBS": 4, "KSTYLEUI_PY_JOBS": None})
            config.write_bytes("\ufeffKSTYLEUI_SLOTS=abc\n".encode("utf-8"))
            with self.assertRaisesRegex(platform.GateConfigError, r" line 1: KSTYLEUI_SLOTS is not set to a whole number"):
                platform.GateSettings().get("KSTYLEUI_SLOTS")
            for text, encoding, reason in (("\ufeffKSTYLEUI_SLOTS=3\r\nJOBS=4\r\n", "utf-8", "has a carriage return; save the file with LF line ends"),
                                           ("KSTYLEUI_SLOTS=3\n", "utf-16", "is not UTF-8 text")):
                config.write_bytes(text.encode(encoding))
                with self.subTest(encoding=encoding):
                    with self.assertRaises(platform.GateConfigError) as stopped:
                        platform.GateSettings().get("JOBS")
                    self.assertEqual(str(stopped.exception), "gate config {0} line 1: {1}".format(config, reason))
        self.assertEqual(warnings.getvalue(), "")

    def test_a_carriage_return_anywhere_in_a_gate_config_stops_the_run_that_reads_it(self):
        # Intent: DC-20261207-18, Codex r4: KSTYLEUI_SLOTS=1, a carriage return and KSTYLEUI_SLOTS=9 on one line read as two
        # lines, so a malformed count set nine slots. A line ends only at LF, and a carriage return is never part of one.
        platform = self.runner.runner_platform
        config = self.folder / "gate.env"
        for text, number in ((b"KSTYLEUI_SLOTS=1\rKSTYLEUI_SLOTS=9\n", 1), (b"KSTYLEUI_SLOTS=3\n# note\r\nJOBS=4\n", 2),
                             (b"KSTYLEUI_SLOTS=3\nJOBS=4\r", 2), (b"KSTYLEUI_SLOTS=3\n# \xff\nJOBS=4\n", 2),
                             (b"\xef\xbb\xbf# note\n# \xff\nKSTYLEUI_SLOTS=3\n", 2)):
            config.write_bytes(text)
            reason = "is not UTF-8 text" if b"\xff" in text else "has a carriage return; save the file with LF line ends"
            with self.subTest(text=text), mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                    contextlib.redirect_stderr(io.StringIO()) as warnings:
                with self.assertRaises(platform.GateConfigError) as stopped:
                    platform.GateSettings().get("KSTYLEUI_SLOTS")
                self.assertEqual(str(stopped.exception), "gate config {0} line {1}: {2}".format(config, number, reason))
            self.assertEqual(warnings.getvalue(), "")

    def test_a_run_whose_counts_all_come_from_the_environment_never_reads_the_gate_config(self):
        # Intent: DC-20261207-18 decisions, FAIL #4: every shell on this Mac exports all three counts, so a gate config it
        # could not read, or one with a line the reader refuses, stopped runs that never use it.
        platform = self.runner.runner_platform
        broken = self.folder / "broken.env"
        broken.write_bytes(b"KSTYLEUI_SLOTS=3\r\n# \xff\n")
        counts = {"KSTYLEUI_SLOTS": "2", "JOBS": "3", "KSTYLEUI_PY_JOBS": "4"}
        for config in (self.folder, broken, self.folder / "missing.env"):
            with self.subTest(config=config.name), \
                    mock.patch.dict(os.environ, dict(counts, KSTYLEUI_GATE_CONFIG=str(config)), clear=True):
                self.assertEqual(self.counts(platform.GateSettings()), {"KSTYLEUI_SLOTS": 2, "JOBS": 3, "KSTYLEUI_PY_JOBS": 4})
            with self.subTest(config=config.name, reads="the file"), \
                    mock.patch.dict(os.environ, dict(counts, JOBS="", KSTYLEUI_GATE_CONFIG=str(config)), clear=True):
                settings = platform.GateSettings()
                self.assertEqual(settings.get("KSTYLEUI_SLOTS"), 2)
                with self.assertRaisesRegex(platform.GateConfigError, r"^gate config " + re.escape(str(config))):
                    settings.get("JOBS")

    def test_a_gate_config_line_ends_only_at_a_line_end(self):
        # Intent: DC-20261207-18, interrogate on e2dc7ec38: separators that are not line ends split lines, so a report
        # named the wrong line, the only pointer it gives now that it never quotes one.
        platform = self.runner.runner_platform
        config = self.folder / "gate.env"
        config.write_text("# a\x0bb\x0cc\x1cd\x85e\u2028f\nKSTYLEUI_SLOTS=3\nJOBS=x\n", encoding="utf-8", newline="")
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            settings = platform.GateSettings()
            self.assertEqual(settings.get("KSTYLEUI_SLOTS"), 3)
            with self.assertRaisesRegex(platform.GateConfigError, r" line 3: JOBS is not set to a whole number"):
                settings.get("JOBS")
        self.assertEqual(warnings.getvalue(), "")

    def test_an_environment_count_follows_the_same_rule_and_stops_only_the_run_that_reads_it(self):
        # Intent: DC-20261207-18, Codex r3: KSTYLEUI_PY_JOBS=auto stopped a Lua run and JOBS=auto the Python suite, though
        # neither uses the other's count. Interrogate on e2dc7ec38: JOBS=0 in the environment crashed the run in the
        # worker pool, where the same line in the file stopped it cleanly.
        platform = self.runner.runner_platform
        environment = {"KSTYLEUI_GATE_CONFIG": os.devnull, "KSTYLEUI_SLOTS": "3", "JOBS": "auto", "KSTYLEUI_PY_JOBS": "auto"}
        with mock.patch.dict(os.environ, environment, clear=True):
            settings = platform.GateSettings()
        self.assertEqual(settings.get("KSTYLEUI_SLOTS"), 3)
        for key in ("JOBS", "KSTYLEUI_PY_JOBS"):
            with self.assertRaisesRegex(platform.GateConfigError,
                                        r"^{0} in the environment is not set to a whole number in ASCII digits$".format(key)):
                settings.get(key)
        for key, value, reason in (("JOBS", "0", "is under its minimum of 1"), ("KSTYLEUI_PY_JOBS", "0", "is under its minimum of 1"),
                                   ("KSTYLEUI_SLOTS", "-1", "is not set to a whole number in ASCII digits"),
                                   ("JOBS", " 4", "is not set to a whole number in ASCII digits"),
                                   ("JOBS", "\u0664", "is not set to a whole number in ASCII digits")):
            with self.subTest(key=key, value=value), \
                    mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": os.devnull, key: value}, clear=True):
                with self.assertRaises(platform.GateConfigError) as stopped:
                    platform.GateSettings().get(key)
                self.assertEqual(str(stopped.exception), "{0} in the environment {1}".format(key, reason))
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": os.devnull, "KSTYLEUI_SLOTS": "0"}, clear=True):
            self.assertEqual(platform.GateSettings().get("KSTYLEUI_SLOTS"), 0)

    def test_a_line_the_reader_cannot_use_is_reported_without_its_text(self):
        # Intent: DC-20261207-18, Codex r3: the report quoted the start of a rejected line, so a secret kept in the same
        # file reached the gate's log. The path, line number and reason find the line.
        platform = self.runner.runner_platform
        config = self.folder / "gate.env"
        config.write_text("KSTYLEUI_SLOTS=3\nAPI_TOKEN=synthetic-s3cr3t\nJOBS=s3cr3t\n", encoding="utf-8", newline="\n")
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            settings = platform.GateSettings()
            with self.assertRaises(platform.GateConfigError) as stopped:
                settings.get("JOBS")
        self.assertEqual(str(stopped.exception), "gate config {0} line 3: JOBS is not set to a whole number in ASCII digits".format(config))
        self.assertEqual(warnings.getvalue(), "gate config {0} line 2: ignored, it sets none of KSTYLEUI_SLOTS, JOBS or "
                                              "KSTYLEUI_PY_JOBS\n".format(config))

    def test_a_whole_gate_config_takes_the_last_line_for_each_count(self):
        # Intent: DC-20261207-18, Codex r1. A line too long to be a number, for a key the reader ignores, is reported
        # instead of stopping the run; a count is written in ASCII digits, as a shell writes it; a last line without a
        # line end still counts.
        config, huge = self.folder / "gate.env", "9" * 5000
        config.write_bytes("OTHER={0}\nKSTYLEUI_SLOTS=2\nKSTYLEUI_SLOTS=5\nJOBS=4\nJOBS={0}\nKSTYLEUI_PY_JOBS=6"
                           .format(huge).encode("utf-8"))
        with mock.patch.dict(os.environ, {"KSTYLEUI_GATE_CONFIG": str(config)}, clear=True), \
                contextlib.redirect_stderr(io.StringIO()) as warnings:
            settings = self.runner.runner_platform.GateSettings()
            self.assertEqual((settings.get("KSTYLEUI_SLOTS"), settings.get("KSTYLEUI_PY_JOBS")), (5, 6))
            with self.assertRaisesRegex(self.runner.runner_platform.GateConfigError,
                                        r"^gate config " + re.escape(str(config)) + r" line 5: JOBS has more than 4 digits$"):
                settings.get("JOBS")
        self.assertEqual(warnings.getvalue(), "gate config {0} line 1: ignored, it sets none of KSTYLEUI_SLOTS, JOBS or "
                                              "KSTYLEUI_PY_JOBS\n".format(config))

    def test_python_picker_exports_the_selected_executable_without_a_cr(self):
        env = dict(os.environ, KSTYLEUI_PYTHON=sys.executable, RUNNER_SCRIPT=(REGRESSION / "run-all.sh").as_posix())
        result = subprocess.run([BASH, "-c", 'source "$RUNNER_SCRIPT"; pick_python || exit; printf "%s" "$KSTYLEUI_PYTHON"'],
                                cwd=self.folder, env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, sys.executable)

    def test_python_picker_warns_before_falling_back_from_an_invalid_override(self):
        invalid = str(self.folder / "missing-python")
        env = dict(os.environ, KSTYLEUI_PYTHON=invalid, RUNNER_SCRIPT=(REGRESSION / "run-all.sh").as_posix())
        result = subprocess.run([BASH, "-c", 'source "$RUNNER_SCRIPT"; pick_python || exit; printf "%s" "$KSTYLEUI_PYTHON"'],
                                cwd=self.folder, env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("warning: KSTYLEUI_PYTHON=" + invalid, result.stderr)
        self.assertIn("failed the import check; falling back", result.stderr)
        self.assertTrue(Path(result.stdout).is_file())

    def test_explicit_interpreter_passes_the_resolved_executable(self):
        with mock.patch.dict(os.environ, LUA='"C:\\Program Files\\Lua\\lua5.1.exe" -e hello'), \
                mock.patch.object(self.runner, "os", SimpleNamespace(name="nt", environ=os.environ)), \
                mock.patch.object(self.runner.shutil, "which", return_value="resolved.exe") as which:
            command, _ = self.runner.interpreter()
        which.assert_called_once_with("C:\\Program Files\\Lua\\lua5.1.exe")
        self.assertEqual(command, ["resolved.exe", "-e", "hello"])

    def test_default_interpreter_preferences_and_exe_fallback(self):
        for lua, jit, expected in (("lua51", "jit", ["lua51"]), (None, "jit", ["jit", "-joff"]), (None, None, None)):
            with self.subTest(lua=lua, jit=jit), mock.patch.dict(os.environ, {"HOME": str(self.folder)}, clear=True), \
                    mock.patch.object(self.runner.shutil, "which", side_effect=lambda name: {"lua5.1": lua, "luajit": jit}[name]):
                self.assertEqual(self.runner.interpreter()[0], expected)
        local = self.folder / ".local" / "bin" / ("lua5.1.exe" if os.name == "nt" else "lua5.1")
        local.parent.mkdir(parents=True)
        local.touch()
        local.chmod(0o755)
        with mock.patch.dict(os.environ, {"HOME": str(self.folder)}, clear=True), \
                mock.patch.object(self.runner.shutil, "which", return_value=None):
            self.assertEqual(self.runner.interpreter()[0], [str(local)])

    def test_luajit_fast_mode_and_explicit_joff(self):
        for choice, fast in (("luajit", True), ("luajit -joff", False)):
            with mock.patch.dict(os.environ, LUA=choice), mock.patch.object(self.runner.shutil, "which", return_value="luajit"):
                command, label = self.runner.interpreter()
            self.assertEqual("fast mode" in label, fast)
            self.assertEqual(command, choice.split())

    def test_platform_locks_use_nonblocking_os_calls_and_only_ignore_contention(self):
        import runner_platform as platform
        with open(self.folder / "slot", "a+b") as guard:
            for windows, flags in ((True, 20), (False, 60)):
                locker = mock.Mock()
                constants = SimpleNamespace(LK_NBLCK=20, LOCK_EX=20, LOCK_NB=40)
                self.assertTrue(platform.try_lock(guard, windows=windows, locker=locker, constants=constants))
                locker.assert_called_once_with(guard.fileno(), flags, *([1] if windows else []))
                locker.side_effect = OSError(errno.EACCES, "locked")
                self.assertFalse(platform.try_lock(guard, windows=windows, locker=locker, constants=constants))
                locker.side_effect = OSError(errno.EBADF, "bad descriptor")
                with self.assertRaises(OSError):
                    platform.try_lock(guard, windows=windows, locker=locker, constants=constants)

    def test_budget_verdict_requires_default_puc_lua_515(self):
        for stdout, stderr, expected in (
                ("Lua 5.1\ntrue\n", "Lua 5.1.5  Copyright", True),
                ("LuaJIT 2.1.1795119671 -- Copyright (C) 2005-2026 Mike Pall.\nLua 5.1\nfalse\n", "", False)):
            with self.subTest(stdout=stdout, stderr=stderr), \
                    mock.patch.dict(os.environ, {}, clear=True), \
                    mock.patch.object(self.runner.subprocess, "run", return_value=SimpleNamespace(
                        stdout=stdout, stderr=stderr, returncode=0)):
                self.assertEqual(self.runner.budgeted(["lua"]), expected)
        # Intent: DC-20261207-18, Codex r7: a probe that fails, or answers as neither PUC Lua 5.1.5 nor LuaJIT, says
        # nothing about which Lua answered, so it must not read as "another Lua, not budgeted" and drop the CPU allowance check.
        unknown = "it answered as neither PUC Lua 5.1.5 nor LuaJIT when asked its version"
        for failure, message in ((SimpleNamespace(stdout="Lua 5.1\ntrue\n", stderr="Lua 5.1.5  Copyright", returncode=1),
                                  "it exited 1 when asked its version"),
                                 (subprocess.TimeoutExpired(["lua"], 10), "it did not answer within 10 s when asked its version"),
                                 (PermissionError(13, "Permission denied"), "Permission denied"),
                                 (SimpleNamespace(stdout="", stderr="", returncode=0), unknown),
                                 (SimpleNamespace(stdout="garbage\n", stderr="", returncode=0), unknown),
                                 (SimpleNamespace(stdout="Lua 5.1\nfalse\n", stderr="LuaJIT 2.1", returncode=0), unknown),
                                 (SimpleNamespace(stdout="Lua 5.1\nfalse\n", stderr="Lua 5.1.5  Copyright", returncode=0), unknown),
                                 (SimpleNamespace(stdout="Lua 5.1\ntrue\n", stderr="Lua 5.1.4 Copyright", returncode=0), unknown),
                                 (SimpleNamespace(stdout="Lua 5.4\ntrue\n", stderr="Lua 5.4.0 Copyright", returncode=0), unknown)):
            with self.subTest(failure=failure), mock.patch.dict(os.environ, {}, clear=True), \
                    mock.patch.object(self.runner.subprocess, "run", **(
                        {"side_effect": failure} if isinstance(failure, BaseException) else {"return_value": failure})), \
                    self.assertRaisesRegex(OSError, message):
                self.runner.budgeted(["lua"])
        for override in ("luajit", "luajit -joff", "lua5.1"):
            with mock.patch.dict(os.environ, LUA=override), mock.patch.object(self.runner.subprocess, "run") as probe:
                self.assertFalse(self.runner.budgeted(["lua"]))
                probe.assert_not_called()
        # An empty LUA picks the default interpreter, as interpreter() reads it, so the default's answer decides.
        with mock.patch.dict(os.environ, LUA=""), mock.patch.object(self.runner.subprocess, "run", return_value=SimpleNamespace(
                stdout="Lua 5.1\ntrue\n", stderr="Lua 5.1.5  Copyright", returncode=0)) as probe:
            self.assertTrue(self.runner.budgeted(["lua"]))
            probe.assert_called_once()

    def test_main_applies_cpu_verdict_and_prints_cpu_margins(self):
        cases = (
            (17, 90, None, 1, 100, 0, 0), (21, 21, None, 1, 100, 1, 0),
            (25, 90, 30, 1, 100, 0, 0), (31, 90, 30, 1, 100, 1, 0), (19, 90, 30, 1, 100, 0, 0),
            (15, 90, 30, 1, 100, 0, 0),
            (35, 90, None, 2, 100, 0, 0), (41, 90, None, 2, 100, 1, 0),
            (55, 90, 30, 2, 100, 0, 0), (61, 90, 30, 2, 100, 1, 0), (35, 90, None, 2, 5000, 1, 1))
        for platform, ci, strict in (("darwin", "true", True), ("darwin", "false", False),
                                     ("win32", "true", False), ("win32", "false", False), ("linux", "true", False)):
            for cpu, wall, allowance, factor, mb, ci_exit, warning_exit in cases:
                result = dict(cpu=cpu, seconds=wall, mb=mb, ok=True, stopped=False, load=None, others=0)
                output = io.StringIO()
                expected = ci_exit if strict else warning_exit
                with self.subTest(platform=platform, ci=ci, cpu=cpu, allowance=allowance, mb=mb), \
                        mock.patch.dict(os.environ, {"CI": ci}, clear=True), \
                        mock.patch.object(self.runner, "interpreter", return_value=(["lua"], "lua")), \
                        mock.patch.object(self.runner, "budgeted", return_value=True), \
                        mock.patch.object(self.runner, "cpu_factor", return_value=factor), \
                        mock.patch.object(self.runner, "load_allowances", return_value=(
                            {"test-measured.lua": allowance} if allowance is not None else {})), \
                        mock.patch.object(self.runner, "make_slots", return_value=(None, "slots off")), \
                        mock.patch.object(self.runner.sys, "platform", platform), \
                        mock.patch.object(Path, "glob", return_value=[Path("test-measured.lua")]), \
                        mock.patch.object(self.runner, "run_one", return_value=result) as run, \
                        mock.patch("builtins.open", mock.mock_open()), \
                        contextlib.redirect_stdout(output):
                    self.assertEqual(self.runner.main(["--margins"]), expected)
                self.assertEqual(run.call_args.args[3], max(120, 5 * (allowance or 20) * (1 if platform == "linux" else factor)))
                self.assertIn(f"cpu={cpu:.6f}", output.getvalue())
                self.assertIn(f"budget {20 * factor} CPU s", output.getvalue())
                self.assertIn(f"failed {expected}", output.getvalue())
                if ci_exit != warning_exit:
                    self.assertIn(f"{'FAIL' if strict else 'WARN'} test-measured: used {cpu:.2f} CPU s", output.getvalue())
                self.assertEqual("allowance review:" in output.getvalue(),
                                 platform == "darwin" and allowance is not None and cpu < 16)

    def test_hang_and_memory_fail_even_when_cpu_only_warns(self):
        result = dict(cpu=30, seconds=300, mb=5000, stopped=True, hang_limit=120)
        for strict in (True, False):
            lines = self.runner.problems("limited", result, 20, 4096, strict)
            self.assertEqual(len(lines), 2)
            self.assertTrue(all(line.startswith("FAIL limited:") for line in lines))

    def test_cpu_allowance_list_may_only_shrink_after_bootstrap(self):
        path = self.folder / "cpu_allowances.tsv"
        baseline = "test-heavy.lua\t30\tLEE-5827\n"
        for content, accepted in ((baseline, True), ("", True), (baseline.replace("30", "31"), False),
                                  (baseline + "test-new.lua\t25\tLEE-5827\n", False)):
            path.write_text(content, encoding="ascii", newline="\n")
            with mock.patch.object(self.runner, "HERE", self.folder), \
                    mock.patch.object(self.runner.subprocess, "run", return_value=SimpleNamespace(
                        returncode=0, stdout=baseline)):
                if accepted:
                    self.runner.load_allowances()
                else:
                    with self.assertRaisesRegex(ValueError, "may only shrink"):
                        self.runner.load_allowances()

    def test_hang_guard_scales_with_allowance_and_keeps_a_floor(self):
        self.assertEqual(self.runner.hang_limit(None), 120)
        self.assertEqual(self.runner.hang_limit(20), 120)
        self.assertEqual(self.runner.hang_limit(60), 300)

    def test_platform_factor_scales_cpu_only(self):
        with mock.patch.dict(os.environ, {}, clear=True), mock.patch.object(self.runner, "WINDOWS_CPU_FACTOR", 2):
            self.assertEqual(self.runner.cpu_factor(windows=True), 2)
            self.assertEqual(self.runner.cpu_factor(windows=False), 1)
            self.assertEqual(self.runner.hang_limit(30 * self.runner.cpu_factor(windows=True)), 300)

    def test_hosted_linux_factor_does_not_apply_to_self_hosted_or_local_linux(self):
        for ci, environment, expected in (("true", "github-hosted", 2.5), ("true", "self-hosted", 1),
                                           ("false", "github-hosted", 1), ("false", "", 1)):
            with mock.patch.dict(os.environ, {"CI": ci, "RUNNER_ENVIRONMENT": environment}, clear=True), \
                    mock.patch.object(self.runner.sys, "platform", "linux"):
                self.assertEqual(self.runner.cpu_factor(windows=False), expected)

    def test_a_hosted_runner_uses_every_cpu_unless_jobs_is_set(self):
        # Intent: a GitHub-hosted runner runs nothing else, so the local share, which leaves a quarter free, would idle it.
        args = SimpleNamespace(margins=False, affected="base")
        for environment, expected in (({"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted"}, 4),
                                      ({"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted", "JOBS": "3"}, 3),
                                      ({"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted", "KSTYLEUI_SLOTS": "2"}, 4),
                                      ({"CI": "true", "RUNNER_ENVIRONMENT": "self-hosted"}, 3), ({}, 3)):
            with self.subTest(environment=environment), self.machine(4, 16 * 1024, environment):
                settings = self.runner.runner_platform.GateSettings()
                table, _ = self.runner.make_slots(settings)
                self.assertEqual(self.runner.jobs_for(args, settings, table), expected)
        with mock.patch.dict(os.environ, {"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted"}, clear=True):
            self.assertEqual(self.runner.jobs_for(SimpleNamespace(margins=True, affected=None), {}, None), 1)

    def test_a_file_reserves_its_recorded_peak_plus_the_margin_or_the_budget(self):
        peaks = {"test-small.lua": 100, "test-big.lua": 3800}
        self.assertEqual(self.runner.reservation("Tools/regression/test-small.lua", peaks, 4096), 120)
        self.assertEqual(self.runner.reservation("Tools/regression/test-odd.lua", {"test-odd.lua": 73.2}, 4096), 88)
        self.assertEqual(self.runner.reservation("Tools/regression/test-big.lua", peaks, 4096), 4096)
        self.assertEqual(self.runner.reservation("Tools/regression/test-new.lua", peaks, 4096), 4096)

    def test_the_memory_pool_starts_a_file_only_while_it_fits_or_alone(self):
        pool = self.runner.MemoryPool(1000)
        pool.acquire(600)
        pool.acquire(400)
        started = []
        waiter = threading.Thread(target=lambda: (pool.acquire(300), started.append(True)))
        waiter.start()
        time.sleep(0.3)
        self.assertEqual(started, [], "a file that does not fit beside the running ones waits")
        pool.release(400)
        waiter.join(5)
        self.assertEqual(started, [True])
        self.assertEqual(pool.used, 900)
        pool.release(600)
        pool.release(300)
        pool.acquire(5000)
        self.assertEqual(pool.used, 5000, "a file larger than the pool still runs alone")
        pool.release(5000)
        pool = self.runner.MemoryPool(4000)
        for megabytes in (2967, 88):
            pool.acquire(megabytes)
        for megabytes in (2967, 88):
            pool.release(megabytes)
        pool.acquire(5000)
        self.assertEqual((pool.used, pool.running), (5000, 1), "releases in any order leave an empty pool empty")
        pool.release(5000)

    def test_a_long_file_runs_beside_at_most_one_other_and_is_not_held_back(self):
        crowd = self.runner.Crowd()
        crowd.acquire(False)
        crowd.acquire(False)
        crowd.acquire(False)
        self.assertEqual(crowd.running, 3, "short files alone fill every worker")
        events = []

        def take(name, long):
            crowd.acquire(long)
            events.append(name)

        def until(check):
            deadline = time.monotonic() + 5
            while not check():
                self.assertLess(time.monotonic(), deadline, "the crowd never reached the expected state")
                time.sleep(0.01)

        waiting_long = threading.Thread(target=take, args=("long", True), daemon=True)
        waiting_long.start()
        until(lambda: crowd.long_waiting == 1)
        late_short = threading.Thread(target=take, args=("short", False), daemon=True)
        late_short.start()
        until(lambda: crowd.waiting == 2)
        self.assertEqual(events, [], "a long file waits for room beside one other, and a short one waits behind it")
        crowd.release(False)
        crowd.release(False)
        waiting_long.join(5)
        until(lambda: crowd.waiting == 1)
        self.assertEqual(events, ["long"], "the long file starts beside one other; the short one still waits")
        crowd.release(False)
        late_short.join(5)
        self.assertEqual(events, ["long", "short"])
        self.assertEqual((crowd.running, crowd.long_running), (2, 1))
        crowd.release(False)
        crowd.acquire(True)
        self.assertEqual((crowd.running, crowd.long_running), (2, 2), "two long files may run together")
        crowd.release(True)
        crowd.release(True)
        self.assertEqual((crowd.running, crowd.long_running, crowd.long_waiting), (0, 0, 0))

    def test_the_pool_leaves_the_reserve_and_is_off_when_memory_is_unknown(self):
        import runner_platform as platform
        clean = {key: value for key, value in os.environ.items() if key != "KSTYLEUI_MEMORY_MB"}
        patcher = mock.patch.dict(os.environ, clean, clear=True)
        patcher.start()
        self.addCleanup(patcher.stop)
        with mock.patch.object(platform, "total_memory_mb", return_value=16000):
            self.assertEqual(self.runner.make_pool().size, 16000 - self.runner.MEMORY_RESERVE_MB)
        with mock.patch.object(platform, "total_memory_mb", return_value=2000):
            self.assertEqual(self.runner.make_pool().size, 1000, "a small machine keeps half its memory for files")
        with mock.patch.object(platform, "total_memory_mb", return_value=None):
            self.assertIsNone(self.runner.make_pool())
        with mock.patch.dict(os.environ, {"KSTYLEUI_MEMORY_MB": "3000"}):
            self.assertEqual(self.runner.make_pool().size, 3000)
        with mock.patch.dict(os.environ, {"KSTYLEUI_MEMORY_MB": "0"}):
            self.assertIsNone(self.runner.make_pool())

    def test_total_memory_on_every_os(self):
        import runner_platform as platform

        def status(pointer):
            self.assertEqual(pointer._obj.dwLength, ctypes.sizeof(platform.MemoryStatus))
            pointer._obj.ullTotalPhys = 16 << 30
            return 1

        self.assertEqual(platform.total_memory_mb(windows=True, status_api=status), 16 << 10)
        self.assertIsNone(platform.total_memory_mb(windows=True, status_api=lambda pointer: 0))
        with mock.patch.object(platform.os, "sysconf", create=True, side_effect=lambda name: {"SC_PAGE_SIZE": 4096, "SC_PHYS_PAGES": 1 << 20}[name]):
            self.assertEqual(platform.total_memory_mb(windows=False), 4096)
        with mock.patch.object(platform.os, "sysconf", create=True, side_effect=ValueError):
            self.assertIsNone(platform.total_memory_mb(windows=False))

    def test_windows_accounting_on_every_os(self):
        import runner_platform as platform

        def memory(handle, counters, size):
            self.assertEqual(handle.value, 123)
            self.assertEqual(size, ctypes.sizeof(platform.MemoryCounters))
            counters._obj.PeakPagefileUsage = 123 << 20
            return 1

        def times(handle, created, exited, kernel, user):
            kernel._obj.value, user._obj.value = 10_000_000, 20_000_000
            return 1

        self.assertEqual(platform.windows_usage(123, memory, times), (123, 3))
        self.assertEqual(platform.windows_usage(123, lambda *args: 0, times), (None, 3))
        self.assertEqual(platform.windows_usage(123, memory, lambda *args: 0), (123, None))
        self.assertEqual(platform.windows_usage(123, mock.Mock(side_effect=OSError), times), (None, None))

    def test_windows_kill_and_wait_on_every_os(self):
        import runner_platform as platform
        child = mock.Mock()
        platform.kill(child, windows=True)
        child.kill.assert_called_once_with()
        with mock.patch.object(platform, "windows_usage", return_value=(12, 3)) as usage:
            self.assertEqual(platform.wait(child, windows=True), (12, 3))
        child.wait.assert_called_once_with()
        usage.assert_called_once_with(child._handle)

    def test_posix_kill_and_wait_on_every_os(self):
        import runner_platform as platform
        child = mock.Mock(pid=123)
        with mock.patch.object(platform.os, "killpg", create=True) as killpg, \
                mock.patch.object(platform, "signal", SimpleNamespace(SIGKILL=9)):
            platform.kill(child, windows=False)
        killpg.assert_called_once_with(123, 9)
        usage = SimpleNamespace(ru_maxrss=2 << 20, ru_utime=1, ru_stime=2)
        for system, mb in (("darwin", 2), ("linux", 2048)):
            with mock.patch.object(platform.os, "wait4", create=True, return_value=(123, 0, usage)), \
                    mock.patch.object(platform.os, "waitstatus_to_exitcode", create=True, return_value=0), \
                    mock.patch.object(platform.sys, "platform", system):
                self.assertEqual(platform.wait(child, windows=False), (mb, 3))
        self.assertEqual(child.returncode, 0)

    def test_missing_memory_and_load_print_na_without_failing_or_crashing(self):
        result = {"mb": None, "cpu": None, "seconds": 1, "load": None, "stopped": False}
        self.assertEqual(self.runner.problems("test", result, 2, 50), [])
        self.assertEqual(self.runner.memory_text(None), "n/a")
        with mock.patch.object(self.runner.os, "getloadavg", create=True, side_effect=AttributeError):
            self.assertIsNone(self.runner.load_now())


class RunAllTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = Path(self._tmp.name)
        self.regression = self.tmp / "Tools" / "regression"
        self.regression.mkdir(parents=True)
        for name in ("run-all.sh", "run_all.py", "runner_platform.py", "affected.py", "trace.lua"):
            shutil.copy(REGRESSION / name, self.regression / name)
        (self.regression / "helper.lua").write_text("raise SystemExit(1)\n")

    def tearDown(self):
        self._tmp.cleanup()

    def run_all(self, *args, lua=sys.executable, direct=False, **changes):
        env = {key: value for key, value in runner_environment(
                   KSTYLEUI_SLOT_DIR=str(self.tmp / "slots"), KSTYLEUI_SLOTS="64", KSTYLEUI_MEMORY_MB="0").items()
               if key not in ("LUA", "TEST_TIME_BUDGET", "TEST_MEMORY_BUDGET")}
        if lua is not None:
            env["LUA"] = f'"{lua}"' if " " in lua and Path(lua).exists() else lua
        for key, value in changes.items():
            if value is None:
                env.pop(key, None)
            else:
                env[key] = value
        command = [sys.executable, "Tools/regression/run_all.py"] if direct else [BASH, str(self.regression / "run-all.sh")]
        return subprocess.run([*command, *args], cwd=self.tmp, env=env, capture_output=True, text=True)

    def start_all(self, *, stdout=subprocess.PIPE, **changes):
        env = runner_environment(**{"LUA": f'"{sys.executable}"', "KSTYLEUI_SLOT_DIR": str(self.tmp / "slots"), "KSTYLEUI_SLOTS": "64",
                                    "JOBS": "4", "KSTYLEUI_MEMORY_MB": "0", **changes})
        return subprocess.Popen([BASH, str(self.regression / "run-all.sh")], env=env, stdout=stdout, text=True)

    def test_counts_passes_and_failures(self):
        (self.regression / "test-pass.lua").write_text("print('fine')\n")
        lines = "".join(f"print('line{i}')\n" for i in range(1, 8))
        (self.regression / "test-fail.lua").write_text(lines + "raise SystemExit(1)\n")
        result = self.run_all()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("FAIL test-fail", result.stdout)
        self.assertIn("line7", result.stdout)
        self.assertIn("line3", result.stdout)
        self.assertNotIn("line2", result.stdout)
        self.assertNotIn("FAIL test-pass", result.stdout)
        self.assertTrue(result.stdout.rstrip().endswith("passed 1, failed 1"))

    def test_exits_0_when_all_pass(self):
        (self.regression / "test-a.lua").write_text("pass\n")
        (self.regression / "test-b.lua").write_text("pass\n")
        result = self.run_all()
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertTrue(result.stdout.rstrip().endswith("passed 2, failed 0"))

    def test_passing_file_warnings_remain_visible_on_hosted_ci(self):
        warning = "WARN headroom: budget is below five times the measured CPU time"
        (self.regression / "test-warn.lua").write_text(
            f"print({warning!r})\n" + "print('ordinary test output')\n" * 7)
        result = self.run_all(CI="true", RUNNER_ENVIRONMENT="github-hosted")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn(warning, result.stdout, "Forward WARN lines from passing test logs so CI warnings stay visible")
        self.assertNotIn("ordinary test output", result.stdout)
        self.assertTrue(result.stdout.rstrip().endswith("passed 1, failed 0"))

    def test_runs_from_the_repository_root(self):
        (self.regression / "test-cwd.lua").write_text("from pathlib import Path; assert Path('Tools/regression').is_dir()\n")
        result = self.run_all()
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_list_needs_no_interpreter_and_runs_no_files(self):
        self.marking_tests("ab")
        result = self.run_all("--list", lua="no-such-lua-kstyleui")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Tools/regression/test-a.lua", result.stdout)
        self.assertIn("2 test files selected", result.stdout)
        self.assertEqual(self.marks(), [])

    def test_explicit_files_validate_and_run_only_those_files(self):
        self.marking_tests("abc")
        result = self.run_all("test-b.lua", str(Path("./Tools/regression/test-c.lua")))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(sorted(self.marks()), ["b", "c"])
        self.assertIn("worker slots: 64", result.stdout)
        self.assertEqual(self.run_all("helper.lua").returncode, 2)
        self.assertEqual(self.run_all("--shard", "1/2", "test-a.lua").returncode, 2)
        self.assertEqual(self.run_all("--write-weights", "test-a.lua").returncode, 2)

    def test_busy_slots_refuse_large_local_selection_but_allow_force_ci_and_explicit_files(self):
        import run_all
        paths = [Path("Tools/regression/test-%d.lua" % i) for i in range(151)]
        slots = mock.Mock(count=2)
        slots.others.return_value = 1
        for env, args, refused in (({}, [], True), ({"KSTYLEUI_FULL": "1"}, [], False),
                                   ({"CI": "true"}, [], False), ({}, [paths[0].as_posix()], False),
                                   ({}, ["--shard", "1/2"], False), ({}, ["--affected", "base"], True),
                                   ({}, ["--list"], False)):
            with self.subTest(env=env, args=args), mock.patch.dict(os.environ, runner_environment(**env), clear=True), \
                    mock.patch.object(Path, "glob", return_value=paths), \
                    mock.patch.object(run_all, "make_slots", return_value=(slots, None)), \
                    mock.patch.object(run_all, "plan_affected", return_value=(paths, [], {})), \
                    mock.patch.object(run_all, "interpreter", return_value=(None, "stop before execution")), \
                    contextlib.redirect_stdout(io.StringIO()) as output:
                code = run_all.main(args)
            self.assertEqual("Beast speed rule" in output.getvalue(), refused)
            if refused:
                self.assertEqual(code, 2)
                self.assertIn("KSTYLEUI_FULL=1", output.getvalue())
                self.assertIn("explicit files", output.getvalue())

    def test_admission_uses_the_affected_selection_not_the_suite_size(self):
        import run_all
        paths = [Path("Tools/regression/test-%d.lua" % i) for i in range(151)]
        slots = mock.Mock(count=2)
        slots.others.return_value = 1
        with mock.patch.dict(os.environ, runner_environment(), clear=True), \
                mock.patch.object(Path, "glob", return_value=paths), \
                mock.patch.object(run_all, "plan_affected", return_value=([paths[0].as_posix()], [], {})), \
                mock.patch.object(run_all, "make_slots", return_value=(slots, None)), \
                mock.patch.object(run_all, "interpreter", return_value=(None, "stop before execution")), \
                contextlib.redirect_stdout(io.StringIO()) as output:
            run_all.main(["--affected", "base"])
        self.assertNotIn("Beast speed rule", output.getvalue())

    def test_an_invalid_jobs_never_hides_a_refusal_staging_gives_before_it_reads_jobs(self):
        # Intent: DC-20261207-18, interrogate 3: the width was decided before the busy-slot refusal, the interpreter check
        # and the CPU allowance check, so an invalid JOBS hid each of them. Staging reads JOBS only after all three pass.
        import run_all
        paths = [Path("Tools/regression/test-%d.lua" % i) for i in range(151)]
        slots = mock.Mock(count=2)
        slots.others.return_value = 1
        for name, changes, args, measured, refusal, code in (
                ("busy slots", {}, [], False, "Beast speed rule: refusing 151 test files", 2),
                ("no interpreter", {"LUA": "no-such-lua-kstyleui"}, [paths[0].as_posix()], False, "no-such-lua-kstyleui not found.", 2),
                ("no allowance base", {"LUA": sys.executable, "GIT_DIR": str(self.tmp / "no-repository")}, [paths[0].as_posix()], True,
                 "FAIL fetch origin/staging before checking the shrinking CPU allowance list", 1)):
            with self.subTest(name):
                with mock.patch.dict(os.environ, runner_environment(JOBS="abc", **changes), clear=True), \
                        mock.patch.object(Path, "glob", return_value=paths), \
                        mock.patch.object(run_all, "make_slots", return_value=(slots, None)), \
                        mock.patch.object(run_all, "budgeted", return_value=measured), \
                        contextlib.redirect_stdout(io.StringIO()) as output:
                    returned = run_all.main(args)
                self.assertEqual(returned, code, output.getvalue())
                self.assertIn(refusal, output.getvalue())
                self.assertNotIn("JOBS", output.getvalue())

    def test_runs_tests_in_parallel(self):
        for own, other in (("x", "y"), ("y", "x")):
            (self.regression / f"test-{own}.lua").write_text(
                "import time\nfrom pathlib import Path\n"
                f"Path({str(self.tmp / own)!r}).touch()\n"
                "deadline = time.monotonic() + 5\n"
                f"while not Path({str(self.tmp / other)!r}).exists():\n"
                "    assert time.monotonic() < deadline\n    time.sleep(0.05)\n")
        result = self.run_all(JOBS="2")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertTrue(result.stdout.rstrip().endswith("passed 2, failed 0"))
        self.assertIn("\npeak: at most 2 test processes alive at once\n", result.stdout)

    def test_reports_failures_in_file_order(self):
        for name in ("test-c.lua", "test-a.lua", "test-b.lua"):
            (self.regression / name).write_text("raise SystemExit(1)\n")
        result = self.run_all()
        self.assertNotEqual(result.returncode, 0)
        order = [line for line in result.stdout.splitlines() if line.startswith("FAIL ")]
        self.assertEqual(order, ["FAIL test-a", "FAIL test-b", "FAIL test-c"])

    def test_fails_when_no_tests_exist(self):
        result = self.run_all()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no tests found", result.stdout)

    def test_stops_with_one_message_when_lua_is_missing(self):
        (self.regression / "test-a.lua").write_text("pass\n")
        (self.regression / "test-b.lua").write_text("pass\n")
        result = self.run_all(lua="no-such-lua-kstyleui")
        self.assertEqual(result.returncode, 2, result.stdout)
        self.assertIn("no-such-lua-kstyleui not found", result.stdout)
        self.assertNotIn("FAIL", result.stdout)

    def marking_tests(self, names):
        (self.tmp / "marks").mkdir(exist_ok=True)
        for name in names:
            (self.regression / f"test-{name}.lua").write_text(
                "import time\nfrom pathlib import Path\n"
                f"Path({str(self.tmp / 'marks' / name)!r}).write_text(str(time.monotonic_ns()))\n")

    def marks(self):
        path = self.tmp / "marks"
        return [name for _, name in sorted((int(mark.read_text()), mark.name) for mark in path.iterdir())] if path.exists() else []

    def test_shards_cover_every_file_exactly_once(self):
        names = list("abcdefg")
        self.marking_tests(names)
        seen = []
        for index in (1, 2, 3):
            result = self.run_all("--shard", f"{index}/3")
            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertIn(f"shard {index}/3: ", result.stdout)
            seen += self.marks()
            for mark in (self.tmp / "marks").iterdir():
                mark.unlink()
        self.assertEqual(sorted(seen), names)

    def test_a_shard_reports_only_its_own_files_and_ends_with_the_plain_summary(self):
        self.marking_tests("abcd")
        result = self.run_all("--shard", "1/2")
        self.assertIn("shard 1/2: 2 of 4 test files", result.stdout)
        self.assertTrue(result.stdout.rstrip().endswith("passed 2, failed 0"))

    def test_shards_balance_by_the_recorded_weights(self):
        self.marking_tests("abcdef")
        (self.regression / "weights.json").write_text(json.dumps({"test-a.lua": 30, "test-b.lua": 30, "test-c.lua": 1}))
        self.run_all("--shard", "1/2")
        first = self.marks()
        self.assertIn(("a" in first) + ("b" in first), (1,), "the two heavy files land in different shards")

    def test_the_heaviest_files_start_first(self):
        self.marking_tests("abc")
        (self.regression / "weights.json").write_text(json.dumps({"test-a.lua": 1, "test-b.lua": 5, "test-c.lua": 9}))
        self.run_all(JOBS="1")
        self.assertEqual(self.marks(), ["c", "b", "a"])

    def test_a_malformed_shard_is_a_usage_error(self):
        self.marking_tests("a")
        for bad in ("0/2", "3/2", "x", "1/0", "1"):
            with self.subTest(shard=bad):
                result = self.run_all("--shard", bad)
                self.assertEqual(result.returncode, 2)
                self.assertIn("--shard takes I/N", result.stderr)

    def test_write_weights_records_the_times_and_needs_every_file(self):
        self.marking_tests("ab")
        self.assertEqual(self.run_all("--write-weights", "--shard", "1/2").returncode, 2)
        result = self.run_all("--write-weights")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(sorted(json.loads((self.regression / "weights.json").read_text())), ["test-a.lua", "test-b.lua"])
        peaks = json.loads((self.regression / "peaks.json").read_text())
        self.assertEqual(sorted(peaks), ["test-a.lua", "test-b.lua"])
        self.assertTrue(all(isinstance(mb, int) and mb > 0 for mb in peaks.values()), peaks)

    def test_fails_a_test_over_the_time_budget_and_names_the_fix(self):
        import run_all
        result = dict(cpu=21, seconds=80, mb=100, stopped=False)
        self.assertEqual(run_all.problems("slow", result, 20, 4096),
                         ["FAIL slow: used 21.00 CPU s, over the 20 CPU s budget. Make the test cheaper."])

    def test_passes_tests_within_the_time_budget(self):
        import run_all
        result = dict(cpu=19, seconds=80, mb=100, stopped=False)
        self.assertEqual(run_all.problems("loaded", result, 20, 4096), [])

    def test_hang_guard_is_independent_of_budget_and_interpreter(self):
        import run_all
        result = dict(cpu=0.01, seconds=120, mb=1, stopped=True)
        with mock.patch.object(run_all.os, "cpu_count", return_value=18):
            self.assertEqual(run_all.problems("hang", result, None, None),
                             ["FAIL hang: stopped by the 120 s wall-clock hang guard after 0 CPU s; "
                              "the load was n/a on 18 CPUs when it started."])

    def test_hang_line_tells_a_starved_file_from_a_spinning_one(self):
        # A file the machine starved got a small share of the guard's seconds; one that spins got nearly all of them.
        import run_all
        starved = dict(cpu=3.755479, seconds=120.298833, mb=170, stopped=True, hang_limit=120, load=76.6)
        spinning = dict(cpu=119.6, seconds=120.0, mb=40, stopped=True, hang_limit=120, load=2.04)
        with mock.patch.object(run_all.os, "cpu_count", return_value=18):
            self.assertEqual(run_all.problems("test-groupframes-grid", starved, None, None),
                             ["FAIL test-groupframes-grid: stopped by the 120 s wall-clock hang guard after 3.8 CPU s; "
                              "the load was 76.6 on 18 CPUs when it started."])
            self.assertEqual(run_all.problems("test-spin", spinning, None, None),
                             ["FAIL test-spin: stopped by the 120 s wall-clock hang guard after 119.6 CPU s; "
                              "the load was 2 on 18 CPUs when it started."])

    def test_stopping_the_runner_stops_its_tests(self):
        import run_all
        children = run_all.Children()
        with open(os.devnull, "wb") as out:
            child = children.start([sys.executable, "-c", "import time; time.sleep(30)"], out)
        children.stop_all()
        child.wait(timeout=120)
        self.assertNotEqual(child.returncode, 0)
        with self.assertRaises(KeyboardInterrupt):
            children.start([], None)

    def test_main_interrupt_stops_the_running_child_and_exits_130(self):
        (self.regression / "test-hang.lua").write_text("import time; time.sleep(2)\n")
        source = f'''
import runpy, sys, time
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, {str(self.regression)!r})
import runner_platform
original_map = ThreadPoolExecutor.map
child = None

def interrupted_map(pool, fn, paths):
    global child
    original_map(pool, fn, paths)
    children = fn.__globals__["CHILDREN"]
    deadline = time.monotonic() + 10
    while time.monotonic() < deadline:
        with children.lock:
            if children.children:
                child = next(iter(children.children))
                break
        time.sleep(0.01)
    assert child is not None, "the test child never started"
    raise KeyboardInterrupt

ThreadPoolExecutor.map = interrupted_map
sys.argv = ["run-all.sh"]
try:
    try:
        runpy.run_path({str(self.regression / "run_all.py")!r}, run_name="__main__")
    except SystemExit as stopped:
        assert stopped.code == 130, stopped.code
    else:
        raise AssertionError("main swallowed the interrupt")
    assert child.returncode is not None, "main left its child running"
    assert child.returncode != 0, "main waited for its child instead of stopping it"
finally:
    if child is not None and child.returncode is None:
        runner_platform.kill(child)
        child.wait(timeout=120)
'''
        env = runner_environment(LUA=f'"{sys.executable}"', KSTYLEUI_SLOTS="0", JOBS="1")
        result = budgeted_run([sys.executable, "-c", source], cwd=self.tmp, env=env,
                              capture_output=True, text=True, cpu_budget=20)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_the_default_cpu_budget_is_20_s_on_local_and_ci(self):
        import run_all
        for ci in ("true", "false"):
            with mock.patch.dict(os.environ, {"CI": ci}, clear=True):
                self.assertEqual(run_all.budgets(), (20, 4096))

    def test_lua_override_skips_cpu_budget_but_still_checks_memory(self):
        (self.regression / "test-big.lua").write_text("x = bytearray(30 << 20)\n")
        result = self.run_all(TEST_MEMORY_BUDGET="1", TEST_TIME_BUDGET="0.0001")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("not budgeted", result.stdout)
        self.assertIn("peaked at", result.stdout)

    def test_prints_the_slowest_five_and_the_total(self):
        import run_all
        paths = [Path(f"Tools/regression/test-{i}.lua") for i in range(6)]
        results = {path.as_posix(): dict(seconds=i / 5, cpu=i / 10, mb=100, ok=True,
                                         stopped=False, load=None, others=0) for i, path in enumerate(paths)}
        output = io.StringIO()
        with mock.patch.dict(os.environ, {"JOBS": "6"}, clear=True), \
                mock.patch.object(run_all, "interpreter", return_value=(["lua"], "lua")), \
                mock.patch.object(run_all, "budgeted", return_value=False), \
                mock.patch.object(run_all, "make_slots", return_value=(None, "slots off")), \
                mock.patch.object(Path, "glob", return_value=paths), \
                mock.patch.object(run_all, "run_one", side_effect=lambda command, path, *args: results[path]), \
                mock.patch("builtins.open", mock.mock_open()), \
                contextlib.redirect_stdout(output):
            self.assertEqual(run_all.main([]), 0)
        lines = output.getvalue().splitlines()
        start = lines.index("slowest:")
        slowest = [re.sub(r"^\s+[\d.]+ s\s+\d+ MB\s+", "", line) for line in lines[start + 1:start + 6]]
        self.assertEqual(slowest, ["test-5", "test-4", "test-3", "test-2", "test-1"])
        self.assertRegex(output.getvalue(), r"\ntotal 3\.0 s of test time in [\d.]+ s, 6 at a time\n")

    def overlaps(self):
        """Count overlapping intervals, with a separate timestamp file per process."""
        running = most = 0
        events = [(int(path.read_text()), 1 if path.suffix == ".start" else -1)
                  for path in (self.tmp / "log").iterdir()]
        for _, change in sorted(events):
            running += change
            most = max(most, running)
        self.assertEqual(running, 0, "every started fixture must finish")
        return most

    def timed_tests(self, count):
        for i in range(count):
            (self.regression / f"test-{i}.lua").write_text(
                "import os, time\nfrom pathlib import Path\n"
                f"folder = Path({str(self.tmp / 'log')!r})\n"
                "folder.mkdir(exist_ok=True)\nstem = folder / str(os.getpid())\n"
                "stem.with_suffix('.start').write_text(str(time.monotonic_ns()))\n"
                "time.sleep(0.3)\n"
                "stem.with_suffix('.end').write_text(str(time.monotonic_ns()))\n")

    def test_the_slot_limit_caps_the_files_running_at_once(self):
        self.timed_tests(6)
        result = self.run_all(JOBS="6", KSTYLEUI_SLOTS="2")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.overlaps(), 2)
        self.assertIn("worker slots: 2 for every run on this machine", result.stdout)
        self.assertRegex(result.stdout, r"\ntotal [\d.]+ s of test time in [\d.]+ s, 2 at a time\n")
        self.assertIn("\npeak: at most 2 test processes alive at once\n", result.stdout, "six workers asked, two slots")

    def test_a_run_without_jobs_asks_for_every_slot(self):
        self.timed_tests(1)
        result = self.run_all(JOBS=None, KSTYLEUI_SLOTS="40")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("worker slots: 40 for every run on this machine", result.stdout)
        self.assertIn("\n40 at a time; ", result.stdout, "more slots than this machine's CPUs, so not the CPU count")

    def test_run_all_sh_and_run_all_py_take_the_same_counts_from_one_gate_config(self):
        # Intent: DC-20261207-18, Codex r1: the bash wrapper and the Python runner once read this file apart, so the
        # same file gave a bash gate 2 slots and a direct run 5, and a long line for another key stopped both. Crew after
        # the prove pass: both read it at the default path under HOME too, at a count that is not the machine's default.
        import run_all
        self.timed_tests(1)
        slots = 5 if run_all.default_slots() != 5 else 6
        home = self.tmp / "home"
        config = home / ".config" / "kstyleui" / "gate.env"
        config.parent.mkdir(parents=True)
        config.write_bytes(b"OTHER=" + b"9" * 5000 + b"\nKSTYLEUI_SLOTS=2\nKSTYLEUI_SLOTS=%d\n" % slots)
        named = {"KSTYLEUI_GATE_CONFIG": str(config)}
        at_home = {"KSTYLEUI_GATE_CONFIG": None, "HOME": str(home), "USERPROFILE": str(home)}
        for direct, path, changes in ((False, "named", named), (True, "named", named), (False, "default", at_home),
                                      (True, "default", at_home)):
            with self.subTest(direct=direct, path=path):
                result = self.run_all(direct=direct, JOBS=None, KSTYLEUI_SLOTS=None, **changes)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn("worker slots: {0} for every run on this machine".format(slots), result.stdout)
                self.assertIn("\n{0} at a time; ".format(slots), result.stdout)

    def test_a_run_takes_its_counts_from_one_read_of_the_gate_config(self):
        # Intent: DC-20261207-18, Codex r2: a run read the file for its slot table, probed Lua, then read it again for its
        # width, so a file replaced in between gave 20 workers with the slots off, wider than either version allows.
        self.timed_tests(1)
        config, newer, folder = self.tmp / "gate.env", self.tmp / "newer.env", self.tmp / "bin"
        config.write_text("KSTYLEUI_SLOTS=0\nJOBS=2\n", encoding="utf-8", newline="\n")
        newer.write_text("KSTYLEUI_SLOTS=2\nJOBS=20\n", encoding="utf-8", newline="\n")
        folder.mkdir()
        launcher = folder / "launcher.py"
        launcher.write_text("import os, subprocess, sys\n"
                            "if '-v' in sys.argv:\n"
                            f"    os.replace({str(newer)!r}, {str(config)!r})\n"
                            "    print('LuaJIT 2.1.1795119671 -- Copyright (C) 2005-2026 Mike Pall.')\n"
                            "    print('Lua 5.1')\n"
                            "    print('false')\n"
                            "    sys.exit(0)\n"
                            "sys.exit(subprocess.call([sys.executable, *sys.argv[1:]]))\n")
        if os.name == "nt":
            (folder / "lua5.1.bat").write_text(f'@"{sys.executable}" "{launcher}" %*\n')
        else:
            (folder / "lua5.1").write_text(f"#!/bin/sh\nexec '{sys.executable}' '{launcher}' \"$@\"\n")
            (folder / "lua5.1").chmod(0o755)
        result = self.run_all(lua=None, JOBS=None, KSTYLEUI_SLOTS=None, KSTYLEUI_GATE_CONFIG=str(config),
                              PATH=str(folder) + os.pathsep + os.environ["PATH"])
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertFalse(newer.exists(), "the Lua version probe replaced the file mid-run")
        self.assertIn("worker slots: off (KSTYLEUI_SLOTS=0)", result.stdout)
        self.assertIn("\n2 at a time; ", result.stdout)

    def test_a_run_given_a_gate_config_it_cannot_read_or_a_count_that_is_not_a_number_stops_before_any_test(self):
        # Intent: DC-20261207-18, Codex r3: such a run printed a warning and passed at this machine's defaults.
        self.timed_tests(1)
        bad = self.tmp / "bad.env"
        bad.write_text("KSTYLEUI_SLOTS=auto\n", encoding="utf-8", newline="\n")
        for changes, failure in (({"KSTYLEUI_GATE_CONFIG": str(self.tmp)}, "FAIL gate config {0}: cannot read it (".format(self.tmp)),
                                 ({"KSTYLEUI_GATE_CONFIG": str(bad)},
                                  "FAIL gate config {0} line 1: KSTYLEUI_SLOTS is not set to a whole number".format(bad)),
                                 ({"KSTYLEUI_GATE_CONFIG": os.devnull, "JOBS": "auto"}, "FAIL JOBS in the environment is not set to a whole number"),
                                 ({"KSTYLEUI_GATE_CONFIG": os.devnull, "JOBS": "0"}, "FAIL JOBS in the environment is under its minimum of 1")):
            with self.subTest(changes=changes):
                result = self.run_all(KSTYLEUI_SLOTS=None, **changes)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertIn(failure, result.stdout)
                self.assertNotIn(" at a time", result.stdout)
                self.assertFalse((self.tmp / "log").exists(), "no test file started")
        result = self.run_all(JOBS="1", KSTYLEUI_SLOTS=None, KSTYLEUI_PY_JOBS="auto")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_a_run_stops_before_any_test_on_a_gate_config_count_it_cannot_trust_and_never_prints_the_value(self):
        # Intent: DC-20261207-18 decisions, findings 3, 5, 6 and 8: each of these ran at this machine's defaults and
        # passed, and a rejected line's text reached the log.
        self.timed_tests(1)
        home = self.tmp / "home"
        (home / ".config" / "kstyleui").mkdir(parents=True)
        files = {"secret.env": "API_TOKEN=synthetic-s3cr3t\nKSTYLEUI_SLOTS=s3cr3t\n", "bom.env": "\ufeffKSTYLEUI_SLOTS=auto\n",
                 "form-feed.env": "KSTYLEUI_SLOTS=1\x0c5\n", "vertical-tab.env": "# a\x0bb\nKSTYLEUI_SLOTS=x\n"}
        for name, text in files.items():
            (self.tmp / name).write_text(text, encoding="utf-8", newline="\n")
        (self.tmp / "carriage-return.env").write_bytes(b"KSTYLEUI_SLOTS=1\rKSTYLEUI_SLOTS=9\n")
        (self.tmp / "not-utf-8.env").write_bytes(b"KSTYLEUI_SLOTS=1\n# \xff\n")
        for case, changes, failure in (
                ("a carriage return inside a line", {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "carriage-return.env")},
                 " line 1: has a carriage return; save the file with LF line ends"),
                ("a line that is not UTF-8", {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "not-utf-8.env")}, " line 2: is not UTF-8 text"),
                ("a secret beside a bad count", {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "secret.env")},
                 " line 2: KSTYLEUI_SLOTS is not set to a whole number"),
                ("a byte order mark", {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "bom.env")}, " line 1: KSTYLEUI_SLOTS is not set to a whole number"),
                ("a form feed in a value", {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "form-feed.env")},
                 " line 1: KSTYLEUI_SLOTS is not set to a whole number"),
                ("a vertical tab in a comment", {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "vertical-tab.env")},
                 " line 2: KSTYLEUI_SLOTS is not set to a whole number"),
                ("a broken link at the default path", {"KSTYLEUI_GATE_CONFIG": None, "HOME": str(home), "USERPROFILE": str(home)},
                 ": cannot read it (")):
            with self.subTest(case=case):
                if "HOME" in changes:
                    symlink_or_skip(self, home / ".config" / "kstyleui" / "gate.env", self.tmp / "moved-away.env")
                shutil.rmtree(self.tmp / "log", ignore_errors=True)
                result = self.run_all(KSTYLEUI_SLOTS=None, **changes)
                self.assertNotIn("s3cr3t", result.stdout + result.stderr)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertRegex(result.stdout, r"(?m)^FAIL gate config .*" + re.escape(failure))
                self.assertFalse((self.tmp / "log").exists(), "no test file started")

    def test_a_run_goes_ahead_on_the_counts_it_reads_whatever_it_does_not_read(self):
        # Intent: DC-20261207-18 decisions, findings 2, 4, 5, 7 and 9: a run stopped on a count staging never read in
        # that mode, on a count the environment or a later line replaced, or on a key it misread, and a byte order mark
        # dropped a good count. FAIL #4: a gate config the run never needed, its counts all set, stopped it.
        self.timed_tests(1)
        files = {"dotted.env": "JOBS.PER_CPU=2\nJOBS-PER-CPU=2\nKSTYLEUI_SLOTS=1\n", "replaced.env": "JOBS=auto\nJOBS=1\n",
                 "bad-jobs.env": "JOBS=auto\n", "bom.env": "\ufeffKSTYLEUI_SLOTS=1\n"}
        for name, text in files.items():
            (self.tmp / name).write_text(text, encoding="utf-8", newline="\n")
        (self.tmp / "broken.env").write_bytes(b"KSTYLEUI_SLOTS=3\r\n# \xff\n")
        for case, args, changes in (
                ("a gate config that cannot be read, with every count the run reads set", (),
                 {"KSTYLEUI_GATE_CONFIG": str(self.tmp), "JOBS": "1"}),
                ("a broken gate config, with every count the run reads set", (),
                 {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "broken.env"), "JOBS": "1"}),
                ("KSTYLEUI_SLOTS=auto on a GitHub-hosted runner", (),
                 {"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted", "KSTYLEUI_SLOTS": "auto", "JOBS": "1"}),
                ("JOBS=auto with --margins", ("--margins",), {"JOBS": "auto"}),
                ("KSTYLEUI_PY_JOBS=auto, the Python suite's count", (), {"KSTYLEUI_PY_JOBS": "auto", "JOBS": "1"}),
                ("JOBS.PER_CPU and JOBS-PER-CPU", (), {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "dotted.env"), "KSTYLEUI_SLOTS": None}),
                ("a bad JOBS line a later line replaces", (), {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "replaced.env")}),
                ("a bad JOBS line the environment replaces", (), {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "bad-jobs.env"), "JOBS": "1"}),
                ("a good count after a byte order mark", (), {"KSTYLEUI_GATE_CONFIG": str(self.tmp / "bom.env"), "KSTYLEUI_SLOTS": None})):
            with self.subTest(case=case):
                result = self.run_all(*args, **changes)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn("\n1 at a time; ", result.stdout)

    def test_the_memory_pool_runs_files_without_a_peak_one_at_a_time(self):
        self.timed_tests(4)
        result = self.run_all(JOBS="4", KSTYLEUI_MEMORY_MB="5000")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.overlaps(), 1, "each file reserves the 4096 MB budget, so two never fit in 5000 MB")
        self.assertIn("4 at a time; memory: 5000 MB for this run's files", result.stdout)
        self.assertRegex(result.stdout, r"; waited [\d.]+ s for memory\n")
        (self.regression / "peaks.json").write_text(json.dumps({f"test-{i}.lua": 1000 for i in range(4)}))
        shutil.rmtree(self.tmp / "log")
        result = self.run_all(JOBS="4", KSTYLEUI_MEMORY_MB="5000")
        self.assertEqual(self.overlaps(), 4, "four recorded 1000 MB peaks fit together")

    def test_long_files_run_two_at_a_time_on_a_hosted_runner_only(self):
        self.timed_tests(4)
        (self.regression / "weights.json").write_text(json.dumps({f"test-{i}.lua": 50 for i in range(4)}))
        result = self.run_all(JOBS="4", CI="true", RUNNER_ENVIRONMENT="github-hosted")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertLessEqual(self.overlaps(), 2, "four long files on a hosted runner run at most two at a time")
        self.assertIn("long files: a file recorded at 40 s or more runs beside at most one other", result.stdout)
        self.assertRegex(result.stdout, r"; waited [\d.]+ s beside long files\n")
        shutil.rmtree(self.tmp / "log")
        result = self.run_all(JOBS="4")
        self.assertNotIn("long files:", result.stdout)

    def test_two_runs_share_the_slots(self):
        self.timed_tests(4)
        first, second = self.start_all(KSTYLEUI_SLOTS="1"), self.start_all(KSTYLEUI_SLOTS="1")
        outputs = [first.communicate()[0], second.communicate()[0]]
        self.assertEqual([first.returncode, second.returncode], [0, 0], outputs)
        self.assertEqual(self.overlaps(), 1)
        self.assertTrue(any("other runs held up to 1 of 1" in out for out in outputs), outputs)

    def test_a_live_holder_keeps_its_slot_until_it_lets_go(self):
        (self.tmp / "slots").mkdir()
        ready, release = self.tmp / "ready", self.tmp / "release"
        source = ("import sys, time; from pathlib import Path; "
                  f"sys.path.insert(0, {str(REGRESSION)!r}); import runner_platform; "
                  f"guard = open({str(self.tmp / 'slots' / 'worker-slot-0.lock')!r}, 'a+b'); "
                  "assert runner_platform.try_lock(guard); "
                  f"Path({str(ready)!r}).touch()\n"
                  f"while not Path({str(release)!r}).exists(): time.sleep(0.02)")
        holder = subprocess.Popen([sys.executable, "-c", source])
        self.addCleanup(self.stop_process, holder)
        deadline = time.monotonic() + 120
        while not ready.exists() and holder.poll() is None and time.monotonic() < deadline:
            time.sleep(0.02)
        self.assertTrue(ready.exists(), "the native slot holder never started")
        self.timed_tests(1)
        log = self.tmp / "waiting.out"
        with open(log, "wb") as capture:
            waiting = self.start_all(stdout=capture, KSTYLEUI_SLOTS="1")
        self.addCleanup(self.stop_process, waiting)
        deadline = time.monotonic() + 120
        while ("held by other runs" not in log.read_text() and waiting.poll() is None and
               time.monotonic() < deadline):
            time.sleep(0.02)
        self.assertIn("1 held by other runs", log.read_text(), "wait for the runner to observe the held slot before releasing it")
        self.assertIsNone(waiting.poll(), "the run took a slot that a live holder has")
        self.assertFalse((self.tmp / "log").exists())
        release.touch()
        holder.wait(timeout=120)
        waiting.wait(timeout=120)
        output = log.read_text()
        self.assertEqual(waiting.returncode, 0, output)

    @staticmethod
    def stop_process(process):
        if process.poll() is None:
            process.kill()
        process.wait(timeout=120)

    def test_prints_the_load_the_run_saw(self):
        self.timed_tests(1)
        result = self.run_all()
        self.assertRegex(result.stdout, r"machine load (?:[\d.]+|n/a) on \d+ CPUs; worker slots: 64")
        self.assertRegex(result.stdout, r"machine load (?:[\d.]+|n/a) at the start, (?:[\d.]+|n/a) at the end, (?:[\d.]+|n/a) at most when a test started; waited [\d.]+ s for worker slots")

    def test_missing_accounting_does_not_turn_wall_time_into_cpu_time(self):
        import run_all
        result = dict(cpu=None, seconds=100, mb=None, stopped=False)
        self.assertEqual(run_all.problems("unmeasured", result, 20, 4096), [])
        self.assertFalse(run_all.near_budget(result, 20, 4096))

    def test_the_limit_is_off_in_ci_and_with_zero_slots_and_the_run_still_has_workers(self):
        # Intent: DC-20261207-18, Codex r4: CI with no runner label turned the slots off yet sized the run from
        # KSTYLEUI_SLOTS, so auto stopped it where staging ran. Interrogate on 08669d1d2: a width taken from the slot
        # count whenever slots may apply hands the pool 0 workers when KSTYLEUI_SLOTS=0.
        self.timed_tests(1)
        for changes, off in (({"CI": "true", "KSTYLEUI_SLOTS": "auto"}, "worker slots: off in CI"),
                             ({"KSTYLEUI_SLOTS": "0"}, "worker slots: off (KSTYLEUI_SLOTS=0)")):
            with self.subTest(changes=changes):
                result = self.run_all(**changes)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn(off, result.stdout)
                self.assertRegex(result.stdout, r"\n[1-9][0-9]* at a time; ")
        self.assertFalse((self.tmp / "slots" / "worker-slots.json").exists())

    def test_the_limit_stays_on_for_ci_on_a_self_hosted_runner(self):
        self.timed_tests(1)
        result = self.run_all(CI="true", RUNNER_ENVIRONMENT="self-hosted", KSTYLEUI_SLOTS="3")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("worker slots: 3 for every run on this machine", result.stdout)
        self.assertIn("worker slots: off in CI", self.run_all(CI="true", RUNNER_ENVIRONMENT="github-hosted").stdout)

    def test_runs_unlimited_when_the_slot_folder_cannot_be_made(self):
        # Intent: DC-20261207-18, Codex r5: the run holds no locks then, so it is as wide as this machine's default, never
        # as wide as KSTYLEUI_SLOTS. The count differs from that default on any machine, so the broken width cannot pass.
        import run_all
        self.timed_tests(1)
        blocker = self.tmp / "blocker"
        blocker.write_text("a file, not a folder\n")
        width = run_all.default_slots()
        count = 99 if width != 99 else 98
        self.assertNotEqual(count, width)
        result = self.run_all(KSTYLEUI_SLOT_DIR=str(blocker / "slots"), KSTYLEUI_SLOTS=str(count))
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("worker slots: off, cannot use", result.stdout)
        self.assertIn("\n{0} at a time; ".format(width), result.stdout)

    def test_margins_lists_the_files_within_20_percent_of_the_budget(self):
        import run_all
        for cpu, mb, expected in ((15.99, 3276, False), (16, 100, True), (1, 3276.8, True),
                                  (20, 4096, True), (1, 100, False), (None, 4096, True)):
            with self.subTest(cpu=cpu, mb=mb):
                self.assertEqual(run_all.near_budget(dict(cpu=cpu, mb=mb, seconds=119), 20, 4096), expected)
        self.assertFalse(run_all.near_budget(dict(cpu=100, mb=10000), None, None))

    def test_margins_says_none_when_every_file_has_room(self):
        (self.regression / "test-far.lua").write_text("pass\n")
        result = self.run_all("--margins")
        self.assertIn("within 20% of the budget, run alone: none", result.stdout)

    def test_margins_cannot_write_weights(self):
        (self.regression / "test-a.lua").write_text("pass\n")
        self.assertEqual(self.run_all("--margins", "--write-weights").returncode, 2)

if __name__ == "__main__":
    unittest.main()
