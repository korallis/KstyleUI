"""Scene configs that failed on staging. The four worldmap_routes configs build now that the route poll is a timer,
which Settle does not step (it was an OnUpdate that never ended); the two RENDER_MAP_ZONE ones and actionbars_keybind
also called GetLocale, which the stub environments define only for a chosen RENDER_LOCALE. A variable a scene cannot
use stops it with a message that names what is missing."""

import os
import shutil
import tempfile
import unittest
from pathlib import Path

from Tools.tests.subprocess_budget import run as budgeted_run

ROOT = Path(__file__).resolve().parents[2]
SCENES = ROOT / "Tools" / "render" / "scenes"

BUILDS = [
    ("worldmap_routes", {}),
    ("worldmap_routes", {"RENDER_MAP_MAX": "1"}),
    ("worldmap_routes", {"RENDER_MAP_ZONE": "orgrimmar"}),
    ("worldmap_routes", {"RENDER_MAP_ZONE": "kalimdor"}),
    ("actionbars_keybind", {}),
]
REFUSALS = [
    ("options_setup", {"RENDER_SETUP_PICK": "Birg"}, "need RENDER_SUBJECT=setup"),
    ("options_setup", {"RENDER_SETUP_POINT": "Tank"}, "need RENDER_SUBJECT=setup"),
    ("shell_parity", {"RENDER_SHELL_FOLLOWUP": "3"}, "has no Minimap switches; set RENDER_SHELL_MODULE to Bags, DataBars, QoL, Tooltips"),
    ("shell_parity", {"RENDER_SHELL_FOLLOWUP": "4"}, "has no Minimap switches; set RENDER_SHELL_MODULE to Tooltips"),
]


class SceneInputs(unittest.TestCase):
    def setUp(self):
        self.lua = os.environ.get("LUA") or shutil.which("luajit") or shutil.which("lua5.1")
        if not self.lua:
            self.skipTest("no Lua interpreter")

    def scene(self, name, settings, out):
        env = {key: value for key, value in os.environ.items() if not key.startswith("RENDER_")}
        return budgeted_run([self.lua, str(SCENES / f"{name}.lua"), str(out)], cwd=ROOT, env={**env, "RENDER_PPU": "1", **settings},
                            text=True, capture_output=True, cpu_budget=60)

    def test_configs_with_harness_gaps_build(self):
        with tempfile.TemporaryDirectory() as tmp:
            for i, (name, settings) in enumerate(BUILDS):
                with self.subTest(scene=name, settings=settings):
                    out = Path(tmp) / f"{i}.json"
                    result = self.scene(name, settings, out)
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    self.assertTrue(out.stat().st_size > 0, "the scene wrote no JSON")

    def test_unusable_variables_stop_with_their_reason(self):
        with tempfile.TemporaryDirectory() as tmp:
            for i, (name, settings, reason) in enumerate(REFUSALS):
                with self.subTest(scene=name, settings=settings):
                    result = self.scene(name, settings, Path(tmp) / f"{i}.json")
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(reason, result.stderr)


if __name__ == "__main__":
    unittest.main()
