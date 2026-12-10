"""Tests for Tools/hooks/apt-install.sh with fake sudo and apt-get on PATH and a made-up apt source and template."""

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "hooks" / "apt-install.sh"
SOURCE = "Types: deb\nURIs: mirror+file:/etc/apt/apt-mirrors.txt\nSuites: resolute resolute-updates\nComponents: main universe\n"


class AptInstallTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        root = Path(self._tmp.name)
        self.bin = root / "bin"
        self.bin.mkdir()
        self.log = root / "calls.log"
        self.sources = root / "sources.list.d" / "ubuntu.sources"
        self.sources.parent.mkdir()
        self.template = root / "templates" / "sources.list.ubuntu.deb822.tmpl"
        self.template.parent.mkdir()
        self.fake("sudo", 'printf \'%s\\n\' "$*" >> "$FAKE_LOG"\nexec "$@"\n')
        self.fake("apt-get", 'case $1 in\nupdate) exit "${FAKE_UPDATE_EXIT:-0}" ;;\n*) exit "${FAKE_INSTALL_EXIT:-0}" ;;\nesac\n')

    def tearDown(self):
        self._tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body)
        path.chmod(0o755)

    def run_script(self, *args, **env):
        env = dict(os.environ, PATH=f"{self.bin}{os.pathsep}{os.environ['PATH']}", FAKE_LOG=str(self.log),
                   KSTYLEUI_APT_SOURCES=str(self.sources), KSTYLEUI_APT_TEMPLATE=str(self.template), **env)
        done = subprocess.run(["bash", str(SCRIPT), *args], env=env, capture_output=True, text=True)
        calls = self.log.read_text().splitlines() if self.log.exists() else []
        return done, calls

    def test_an_empty_or_missing_ubuntu_source_is_written_back_before_the_update(self):
        # DC-20261210-8: AWS runners on image 20261207.23.1 boot with this file empty (actions/runner-images#15501).
        for state in ("empty", "missing"):
            with self.subTest(state=state):
                if state == "empty":
                    self.sources.write_text("")
                else:
                    self.sources.unlink(missing_ok=True)
                self.template.write_text(SOURCE)
                self.log.unlink(missing_ok=True)
                done, calls = self.run_script("-o", "Dir::Cache::archives=/cache", "lua5.1")
                self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                self.assertEqual(self.sources.read_text(), SOURCE)
                self.assertEqual(calls, [f"install -m 644 {self.template} {self.sources}", "apt-get update -qq",
                                         "apt-get install -y -o Dir::Cache::archives=/cache lua5.1"])
                self.assertIn(f"::warning::{self.sources} was empty on this runner (actions/runner-images#15501)",
                              done.stdout)

    def test_a_runner_with_its_ubuntu_source_keeps_it(self):
        self.sources.write_text("Types: deb\n")
        self.template.write_text(SOURCE)
        done, calls = self.run_script("lua5.1", "luajit", "luarocks")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.sources.read_text(), "Types: deb\n")
        self.assertEqual(calls, ["apt-get update -qq", "apt-get install -y lua5.1 luajit luarocks"])
        self.assertNotIn("::warning::", done.stdout)

    def test_a_failed_install_fails_with_its_code_and_lists_the_apt_sources(self):
        self.sources.write_text("")
        done, calls = self.run_script("lua5.1", FAKE_INSTALL_EXIT="100")
        self.assertEqual(done.returncode, 100, done.stdout + done.stderr)
        self.assertEqual(calls, ["apt-get update -qq", "apt-get install -y lua5.1"])
        self.assertIn("::error::apt-get install lua5.1 failed with exit code 100. The runner's apt sources:", done.stdout)
        listing = [line for line in done.stdout.splitlines() if line.endswith("ubuntu.sources")]
        self.assertEqual(len(listing), 1, done.stdout)
        self.assertEqual(listing[0].split()[4], "0", "the listing shows the empty file's size")

    def test_a_failed_update_stops_before_the_install(self):
        self.sources.write_text("Types: deb\n")
        done, calls = self.run_script("lua5.1", FAKE_UPDATE_EXIT="100")
        self.assertEqual(done.returncode, 100, done.stdout + done.stderr)
        self.assertEqual(calls, ["apt-get update -qq"])


if __name__ == "__main__":
    unittest.main()
