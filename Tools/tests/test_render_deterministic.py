"""Two renders of one tree must be byte-identical. LuaJIT seeds its string hash per process, so a pairs() loop over
string keys that creates frames or regions draws them in a different order each run and moves overlapping pixels. Each
render runs in its own process (one process always repeats its own order), through the scene step and, where Chrome is
installed, through the screenshot."""

import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHOOT = ROOT / "Tools" / "render" / "shoot.sh"
SCENES = ROOT / "Tools" / "render" / "scenes"
SCENE = SCENES / "hud_reference.lua"
RUNS = 4
PARALLEL = 4
# Birg draws its own fixture, bundle and crest pieces (the power gauge, the class energy, the tray), so it runs too.
CONFIGS = [("1280x720", "DPS"), ("1366x768", "Healer"), ("3840x2160", "Tank"), ("1920x1080", "Birg")]
# Scenes that drew differently from run to run: settings written from a table in pairs order (bags, auras, group lanes),
# stand-in tooltips and chat buttons made in pairs order, function addresses in the JSON (layout_hud's movers), and
# GroupFrames registering its party and raid elements in pairs order (the Panels page's rows), and the world map's
# service pins built in pairs order over the saved services.
OTHERS = [
    ("bags_parity", {}),
    ("bags_parity", {"RENDER_BAGS_LIST": "1"}),
    ("gallery_auras", {"RENDER_AURAS_PARITY": "2"}),
    ("gallery_tooltips", {}),
    ("group_lanes", {"RENDER_EXTRAS": "1"}),
    ("layout_hud", {}),
    ("options_panels", {}),
    ("options_panels", {"RENDER_END": "1"}),
    ("worldmap_roads", {"RENDER_MAP_SERVICES": "1"}),
    ("shell_parity", {
        "RENDER_SHELL_MODULE": "Chat",
        "RENDER_CHAT_SETTINGS": "buttons=true;sideHover=false;sideIcons.channels=true;sideIcons.menu=true;sideIcons.friends=true",
    }),
]


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


class RenderDeterminism(unittest.TestCase):
    def setUp(self):
        self.lua = os.environ.get("LUA") or shutil.which("luajit") or shutil.which("lua5.1")
        if not self.lua:
            self.skipTest("no Lua interpreter")

    def scene(self, out, script, settings):
        env = dict(os.environ, RENDER_PPU="1", **settings)
        subprocess.run([self.lua, str(script), str(out)], cwd=ROOT, env=env, check=True, capture_output=True)
        return digest(out)

    def assert_same_across_processes(self, cases):
        """cases: {label: (script, settings)}; each runs RUNS times, each run in its own process."""
        with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(max_workers=PARALLEL) as pool:
            runs = {
                label: [pool.submit(self.scene, Path(tmp) / f"{n}-{i}.json", script, settings) for i in range(RUNS)]
                for n, (label, (script, settings)) in enumerate(cases.items())
            }
            for label, futures in runs.items():
                with self.subTest(scene=label):
                    digests = {future.result() for future in futures}
                    self.assertEqual(len(digests), 1, "the scene JSON differs between runs of one tree")

    def test_scene_json_is_identical_across_processes(self):
        self.assert_same_across_processes({
            f"hud_reference {screen} {layout}": (SCENE, {"RENDER_SCREEN": screen, "RENDER_LAYOUT": layout}) for screen, layout in CONFIGS
        })

    def test_other_scenes_json_is_identical_across_processes(self):
        self.assert_same_across_processes({
            " ".join([name] + [f"{key}={value}" for key, value in settings.items()]): (SCENES / f"{name}.lua", settings)
            for name, settings in OTHERS
        })

    def test_screenshot_is_identical_across_runs(self):
        chrome = os.environ.get("CHROME") or "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
        if not os.access(chrome, os.X_OK):
            chrome = shutil.which("google-chrome") or shutil.which("chromium")
        if not chrome:
            self.skipTest("no Chrome")
        env = dict(os.environ, CHROME=chrome, RENDER_SCREEN="1280x720", RENDER_LAYOUT="DPS")
        with tempfile.TemporaryDirectory() as tmp:
            digests = set()
            for i in range(3):
                png = Path(tmp) / f"{i}.png"
                subprocess.run(
                    ["bash", str(SHOOT), "hud_reference", "--ppu", "0.6666666667", "--report", "--no-standins", "--out", str(png)],
                    cwd=ROOT, env=env, check=True, capture_output=True,
                )
                digests.add(digest(png))
            self.assertEqual(len(digests), 1, "the screenshot differs between runs of one tree")


if __name__ == "__main__":
    unittest.main()
