"""Tests for Tools/tests/run_suite.py: which test files a change runs, and that one failing file fails the run.

Intent: the approved faster-gate plan. The Python suite runs one process per file, a tool's own tests run when
the tool changed, and the release gate runs every file.
"""

import ast
import os
import re
import subprocess
import sys
import tempfile
import threading
import unittest
from pathlib import Path
from unittest import mock

import run_suite
from Tools.tests.subprocess_budget import runner_environment

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]

NAMES = ["test_check_pr.py", "test_crlf.py", "test_fonts.py", "test_gate.py"]


class SelectTest(unittest.TestCase):
    def test_a_tool_test_runs_only_when_its_tool_or_its_own_file_changed(self):
        self.assertEqual(run_suite.select(NAMES, {"Core/Init.lua": "M"}), (["test_fonts.py"], ["test_check_pr.py", "test_crlf.py", "test_gate.py"]))
        # Intent: Codex r8: test_gate.py runs the real check-pr.sh, so a change to it alone must run that file too.
        self.assertEqual(run_suite.select(NAMES, {"Tools/hooks/check-pr.sh": "M"})[0], ["test_check_pr.py", "test_fonts.py", "test_gate.py"])
        self.assertEqual(run_suite.select(NAMES, {"Tools/hooks/mask_gallery_images.py": "M"})[0], ["test_fonts.py", "test_gate.py"])
        self.assertEqual(run_suite.select(NAMES, {"scripts/gate.sh": "M"})[0], ["test_fonts.py", "test_gate.py"])
        self.assertEqual(run_suite.select(NAMES, {"Tools/tests/test_crlf.py": "M"})[0], ["test_crlf.py", "test_fonts.py"])

    def test_every_file_runs_with_no_base_and_when_a_suite_helper_changed(self):
        self.assertEqual(run_suite.select(NAMES, None), (NAMES, []))
        self.assertEqual(run_suite.select(NAMES, {"Tools/tests/run_suite.py": "M"}), (NAMES, []))

    def test_every_tool_test_and_wide_file_names_a_file_in_the_suite(self):
        self.assertEqual([name for name in (*run_suite.TOOL_TESTS, *run_suite.WIDE) if not (HERE / name).is_file()], [])

    def test_a_tool_test_runs_when_a_tools_module_it_imports_changed(self):
        # Intent: DC-20261207-18, Codex r1: test_gate.py imported runner_platform.py, so a change to that module alone
        # skipped a test that read it.
        modules = {path.stem: path.relative_to(REPO).as_posix() for path in (REPO / "Tools").rglob("*.py")
                   if "tests" not in path.parts}
        skipped = []
        for name in run_suite.TOOL_TESTS:
            imported = set()
            for node in ast.walk(ast.parse((HERE / name).read_text(encoding="utf-8"))):
                if isinstance(node, ast.Import):
                    imported.update(alias.name.split(".")[0] for alias in node.names)
                elif isinstance(node, ast.ImportFrom) and node.module:
                    imported.add(node.module.split(".")[0])
            for module in sorted(imported & modules.keys()):
                if not run_suite.select([name], {modules[module]: "M"})[0]:
                    skipped.append(name + " imports " + modules[module])
        self.assertEqual(skipped, [])


class ScheduleTest(unittest.TestCase):
    NAMES = ["test_a.py", "test_b.py", "test_run_all.py", "test_z.py"]

    def test_every_file_that_starts_processes_side_by_side_runs_alone(self):
        # Intent: the approved faster-gate plan, a file in the pool holds one process at a time, so the pool's
        # size bounds the suite.
        wide = sorted(path.name for path in run_suite.HERE.glob("test_*.py")
                      if re.search(r"ThreadPoolExecutor|Popen\(|\bJOBS\b|max_workers|multiprocessing",
                                   path.read_text(encoding="utf-8")))
        self.assertEqual(wide, sorted(run_suite.WIDE))

    def test_a_wide_file_finishes_before_any_file_is_given_to_the_pool(self):
        events = []

        class Pool:
            def __init__(self, max_workers):
                events.append(("workers", max_workers))

            def __enter__(self):
                return self

            def __exit__(self, *exc):
                return False

            def map(self, start, names):
                events.append(("pooled", list(names)))
                return map(start, names)

        def start(name):
            events.append(("ran", name))
            return name

        with mock.patch.object(run_suite, "ThreadPoolExecutor", Pool):
            order = list(run_suite.results(self.NAMES, 3, start))
        self.assertEqual(order, ["test_run_all.py", "test_a.py", "test_b.py", "test_z.py"])
        self.assertEqual(events[:3], [("workers", 3), ("ran", "test_run_all.py"), ("pooled", ["test_a.py", "test_b.py", "test_z.py"])])

    def test_the_other_files_run_side_by_side(self):
        together = threading.Barrier(3, timeout=60)

        def start(name):
            if name != "test_run_all.py":
                together.wait()
            return name

        self.assertEqual(len(list(run_suite.results(self.NAMES, 3, start))), 4)

    def test_the_suite_runs_half_the_cpus_at_once_and_every_cpu_on_a_hosted_runner(self):
        # Intent: Lee, 7 Dec 2026, "use whatever resources are available": 9 at once on this 18-CPU Mac, not a fixed 4.
        # A GitHub-hosted runner runs nothing else, so its 4 CPUs keep the 4 at once the pull request checks had.
        hosted = {"CI": "true", "RUNNER_ENVIRONMENT": "github-hosted"}
        for cpus, environment, expected in ((18, {}, 9), (8, {}, 4), (3, {}, 2), (1, {}, 2), (None, {}, 2), (4, hosted, 4),
                                            (None, hosted, 2), (4, dict(hosted, RUNNER_ENVIRONMENT="self-hosted"), 2)):
            with self.subTest(cpus=cpus, environment=environment), mock.patch.dict(os.environ, environment, clear=True), \
                    mock.patch.object(run_suite.os, "cpu_count", return_value=cpus):
                self.assertEqual(run_suite.default_jobs(), expected)


class RunTest(unittest.TestCase):
    def run_suite(self, files, *args, **env):
        with tempfile.TemporaryDirectory() as tmp:
            for name, body in files.items():
                Path(tmp, name).write_text("import unittest\n\n\nclass T(unittest.TestCase):\n" + body, encoding="utf-8", newline="\n")
            git = ["git", "-c", "user.name=t", "-c", "user.email=t@t", "-c", "commit.gpgsign=false"]
            for command in (["init", "-q"], ["add", "-A"], ["commit", "-q", "-m", "tests"]):
                subprocess.run(git + command, cwd=tmp, check=True, capture_output=True)
            return subprocess.run([sys.executable, str(HERE / "run_suite.py"), *args, "--dir", tmp], cwd=tmp,
                                  env=runner_environment(**env), capture_output=True, text=True)

    def test_a_failing_file_is_shown_and_fails_the_run_while_the_others_still_run(self):
        result = self.run_suite({
            "test_bad.py": "    def test_a(self):\n        self.assertEqual(1, 2, 'one is not two')\n",
            "test_good.py": "    def test_a(self):\n        pass\n\n    def test_b(self):\n        pass\n\n"
                            "    @unittest.skip('not here')\n    def test_c(self):\n        pass\n",
        })
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn("FAIL test_bad.py", result.stdout)
        self.assertIn("one is not two", result.stdout)
        self.assertIn("ok   test_good.py (2 tests, 1 skipped", result.stdout)
        self.assertIn("ran 3 tests and skipped 1 in 2 files", result.stdout)
        self.assertIn("failed files: test_bad.py", result.stdout)

    def test_the_width_comes_from_the_environment_then_the_gate_config_then_half_the_cpus(self):
        # Intent: DC-20261207-18, an agent whose shell predates an exported KSTYLEUI_PY_JOBS still reads the machine's file.
        # Codex r4: the default width was worked out in this process, which on a GitHub-hosted runner is every CPU.
        files = {"test_one.py": "    def test_a(self):\n        pass\n"}
        with mock.patch.dict(os.environ, runner_environment(), clear=True):
            default = run_suite.default_jobs()
        with tempfile.TemporaryDirectory() as folder:
            config = Path(folder, "gate.env")
            config.write_bytes(b"export KSTYLEUI_PY_JOBS=5\n")
            for environment, width in (({"KSTYLEUI_PY_JOBS": "3"}, 3), ({"KSTYLEUI_PY_JOBS": ""}, default),
                                       ({"KSTYLEUI_PY_JOBS": "", "KSTYLEUI_GATE_CONFIG": str(config)}, 5),
                                       ({"KSTYLEUI_PY_JOBS": "3", "KSTYLEUI_GATE_CONFIG": str(config)}, 3)):
                with self.subTest(environment=environment):
                    result = self.run_suite(files, **environment)
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    self.assertIn("1 of 1 test files, {0} at a time".format(width), result.stdout)

    def test_the_suite_stops_before_any_file_on_a_config_it_cannot_read_and_ignores_the_lua_runners_counts(self):
        # Intent: DC-20261207-18, Codex r3: a named gate config that could not be opened left the suite passing at its
        # default width, and JOBS=auto, a count only the Lua runner reads, stopped the suite with a traceback. FAIL #4:
        # that config stopped the suite even when the environment set its width, so the suite never needed the file.
        files = {"test_one.py": "    def test_a(self):\n        self.fail('ran')\n"}
        with tempfile.TemporaryDirectory() as folder:
            for environment, code, shown in (({"KSTYLEUI_GATE_CONFIG": folder}, 2, "FAIL gate config {0}: cannot read it (".format(folder)),
                                             ({"KSTYLEUI_PY_JOBS": "auto"}, 2, "FAIL KSTYLEUI_PY_JOBS in the environment is not set to a whole number in ASCII digits")):
                with self.subTest(environment=environment):
                    result = self.run_suite(files, **environment)
                    self.assertEqual(result.returncode, code, result.stdout + result.stderr)
                    self.assertIn(shown, result.stdout)
                    self.assertNotIn("test_one.py", result.stdout + result.stderr, "no test file started")
            result = self.run_suite({"test_one.py": "    def test_a(self):\n        pass\n"}, KSTYLEUI_GATE_CONFIG=folder,
                                    KSTYLEUI_PY_JOBS="1")
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("1 of 1 test files, 1 at a time", result.stdout)
        result = self.run_suite({"test_one.py": "    def test_a(self):\n        pass\n"}, JOBS="auto", KSTYLEUI_SLOTS="auto")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_the_suite_takes_its_count_from_a_gate_config_as_written_and_only_the_value_that_wins(self):
        # Intent: DC-20261207-18 decisions, findings 3, 5 and 9 in the Python suite: a byte order mark hid its count, a
        # rejected line's text reached the log, and a bad file line stopped the suite though the environment set the count.
        files = {"test_one.py": "    def test_a(self):\n        pass\n"}
        with tempfile.TemporaryDirectory() as folder:
            configs = {"secret.env": "API_TOKEN=synthetic-s3cr3t\nKSTYLEUI_PY_JOBS=s3cr3t\n", "bom-bad.env": "\ufeffKSTYLEUI_PY_JOBS=0\n",
                       "bom.env": "\ufeffKSTYLEUI_PY_JOBS=1\n", "bad.env": "KSTYLEUI_PY_JOBS=auto\n"}
            for name, text in configs.items():
                Path(folder, name).write_bytes(text.encode("utf-8"))
            for case, name, environment, code, shown in (
                    ("a secret beside a bad count", "secret.env", {}, 2, " line 2: KSTYLEUI_PY_JOBS is not set to a whole number"),
                    ("a bad count after a byte order mark", "bom-bad.env", {}, 2, " line 1: KSTYLEUI_PY_JOBS is under its minimum of 1"),
                    ("a good count after a byte order mark", "bom.env", {}, 0, "1 of 1 test files, 1 at a time"),
                    ("a bad file count the environment replaces", "bad.env", {"KSTYLEUI_PY_JOBS": "1"}, 0, "1 of 1 test files, 1 at a time")):
                with self.subTest(case=case):
                    result = self.run_suite(files, KSTYLEUI_GATE_CONFIG=str(Path(folder, name)), **environment)
                    self.assertNotIn("s3cr3t", result.stdout + result.stderr)
                    self.assertEqual(result.returncode, code, result.stdout + result.stderr)
                    self.assertIn(shown, result.stdout)
                    if code:
                        self.assertNotIn("test_one.py", result.stdout + result.stderr, "no test file started")

    def test_the_release_gate_runs_a_tool_test_whose_tool_is_unchanged(self):
        files = {"test_crlf.py": "    def test_a(self):\n        pass\n", "test_other.py": "    def test_a(self):\n        pass\n"}
        usual = self.run_suite(files, "HEAD", KSTYLEUI_RELEASE="", KSTYLEUI_FULL="1")
        self.assertEqual(usual.returncode, 0, usual.stdout + usual.stderr)
        self.assertIn("1 of 2 test files", usual.stdout)
        self.assertIn("left out 1 tool tests whose tools did not change against HEAD: test_crlf.py", usual.stdout)
        release = self.run_suite(files, "HEAD", KSTYLEUI_RELEASE="1")
        self.assertEqual(release.returncode, 0, release.stdout + release.stderr)
        self.assertIn("2 of 2 test files", release.stdout)
        self.assertIn("ok   test_crlf.py", release.stdout)

    def test_a_skipped_file_does_not_run_and_an_unknown_name_is_refused(self):
        # The captain's ruling: pull request checks leave the renders to the nightly run.
        files = {"test_render_x.py": "    def test_a(self):\n        self.fail('rendered')\n",
                 "test_other.py": "    def test_a(self):\n        pass\n"}
        result = self.run_suite(files, "--skip", "test_render_x.py")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("python suite: left out 1 by request: test_render_x.py", result.stdout)
        self.assertIn("1 of 1 test files", result.stdout)
        self.assertEqual(self.run_suite(files, "--skip", "test_missing.py").returncode, 2)


if __name__ == "__main__":
    unittest.main()
