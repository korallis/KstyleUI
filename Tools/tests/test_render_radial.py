"""The page draws a status bar in Blizzard's Radial render mode as the sector its fill has swept.

The Birg reference scene's crest power gauge is the one radial item a scene writes. The Lua suite
(test-render-scenes-reference-birg.lua) holds the scene to that item without Chrome; here the item, read from the
scene's own JSON, is drawn through Tools/render/render.js and page.js in headless Chrome on two white squares, one
clockwise and one reversed, and a circle of samples must be lit inside the sector Blizzard's Radial mode fills and
dark outside it. The expected sector follows Blizzard's documentation, not the page's code: the sweep starts at the
bottom (a start offset of 0), runs clockwise unless reversed, and fills the share of the turn the two offsets leave
times the fill (Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua at 9dc84f0).
Skipped without Lua, Chrome or Pillow, as the other Chrome renders are (test_render_deterministic.py).
"""

import json
import math
import os
import re
import shutil
import sys
import tempfile
import unittest
from pathlib import Path
from urllib.parse import quote

from Tools.tests.subprocess_budget import run as budgeted_run

try:
    from PIL import Image
except ImportError:  # pragma: no cover - CI installs Pillow
    Image = None

ROOT = Path(__file__).resolve().parents[2]
SCENE = ROOT / "Tools" / "render" / "scenes" / "hud_reference.lua"
SIZE = (200, 100)
RADIUS = 28
STEP = 5
EDGE_SLACK = 4


def lua():
    return os.environ.get("LUA") or shutil.which("luajit") or shutil.which("lua5.1")


def chrome():
    named = os.environ.get("CHROME") or "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    if os.access(named, os.X_OK):
        return named
    return shutil.which("google-chrome") or shutil.which("chromium") or shutil.which("chromium-browser")


def file_url(path):
    """A file URL as Tools/render/shoot.sh writes one: every character but / and : percent-encoded, so a # or a
    space in the path stays part of it."""
    path = str(path).replace("\\", "/")
    return "file://" + ("" if path.startswith("/") else "/") + quote(path, safe="/:")


def sector(radial, reverse, cx, cy):
    """Samples (x, y, lit) on a circle every STEP degrees from the foot, leaving out those within EDGE_SLACK degrees
    of the sector's edges. The screen's y grows downward, so clockwise from the foot passes the left side first."""
    start = 360 * radial["start"]
    end = start + 360 * (1 - radial["start"] - radial["finish"]) * radial["fraction"]
    samples = []
    for angle in range(0, 360, STEP):
        near = min(abs(angle - start), abs(angle - end), 360 - abs(angle - start), 360 - abs(angle - end))
        if near <= EDGE_SLACK:
            continue
        a = math.radians(angle)
        x = cx + (1 if reverse else -1) * RADIUS * math.sin(a)
        y = cy + RADIUS * math.cos(a)
        samples.append((math.floor(x + 0.5), math.floor(y + 0.5), start < angle < end))
    return samples


def page(radial, root_url):
    def square(x, reverse):
        return {"kind": "texture", "rect": [x, 10, 80, 80], "alpha": 1, "color": [1, 1, 1, 1],
                "radial": dict(radial, reverse=reverse)}
    scene = {"screen": {"width": SIZE[0], "height": SIZE[1]}, "items": [square(10, False), square(110, True)]}
    return ('<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;background:#000;'
            'overflow:hidden}canvas{display:block}</style></head><body>\n'
            '<script>window.SCENE=' + json.dumps(scene) + ';window.RENDER_OPTIONS={ppu:1,base:' +
            json.dumps(root_url + "/") + ',background:"#000"};</script>\n'
            '<script src="' + root_url + '/Tools/render/render.js"></script>\n'
            '<script src="' + root_url + '/Tools/render/page.js"></script>\n</body></html>\n')


class FileUrl(unittest.TestCase):
    def test_hash_space_and_percent_stay_in_the_path(self):
        self.assertEqual(file_url("/tmp/a #1%/page.html"), "file:///tmp/a%20%231%25/page.html")
        self.assertEqual(file_url("C:\\work\\#1\\page.html"), "file:///C:/work/%231/page.html")


class SuiteReach(unittest.TestCase):
    """The check reads Tools/render/render.js and page.js through Chrome, where no trace sees it, so it must run on
    every change: the pull request checks run every Python file but the tool tests whose tool did not change."""

    def test_a_page_only_change_runs_this_file(self):
        sys.path.insert(0, str(ROOT))
        from Tools.tests import run_suite
        name = Path(__file__).name
        for changed in ("Tools/render/render.js", "Tools/render/page.js"):
            run, skipped = run_suite.select([name], {changed: "M"})
            self.assertEqual((run, skipped), ([name], []), "a change to only " + changed + " runs " + name)
        checks = (ROOT / ".github" / "workflows" / "checks.yml").read_text(encoding="utf-8")
        steps = re.findall(r"^.*run_suite\.py.*$", checks, re.MULTILINE)
        self.assertTrue(steps, "the checks workflow runs the Python suite")
        for step in steps:
            self.assertNotIn(name, step, "the checks workflow does not leave " + name + " out")


@unittest.skipUnless(Image, "Pillow is not installed")
class RadialPage(unittest.TestCase):
    def setUp(self):
        self.lua, self.chrome = lua(), chrome()
        if not self.lua:
            self.skipTest("no Lua interpreter")
        if not self.chrome:
            self.skipTest("no Chrome")

    def gauge(self, tmp):
        out = tmp / "birg.json"
        env = dict(os.environ, RENDER_LAYOUT="Birg", RENDER_PPU="1")
        # A LuaJIT child is held only by the hang guard (subprocess_budget.py); Lua 5.1 by the budget.
        done = budgeted_run([self.lua, str(SCENE), str(out)], cwd=ROOT, env=env, capture_output=True, text=True,
                            cpu_budget=30)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        items = json.loads(out.read_text(encoding="utf-8"))["items"]
        gauges = [item for item in items if item.get("radial") and "Power\\Gauge" in str(item.get("path"))]
        self.assertEqual(len(gauges), 1, "the Birg scene draws one radial power gauge")
        radial = gauges[0]["radial"]
        self.assertFalse(radial.get("reverse"), "the gauge fills clockwise")
        return {key: radial[key] for key in ("fraction", "start", "finish")}

    def test_the_page_draws_the_birg_gauge_sector(self):
        # The # and the space are in the folder on purpose: the page and its scripts are file URLs.
        with tempfile.TemporaryDirectory(prefix="radial #1 ", dir=os.environ.get("KSTYLEUI_TMP") or None) as name:
            tmp = Path(name)
            radial = self.gauge(tmp)
            html = tmp / "radial.html"
            html.write_text(page(radial, file_url(ROOT)), encoding="utf-8")
            png = tmp / "radial.png"
            # Headless Chrome can die on teardown after it wrote the PNG (Tools/render/shoot.sh), so only the PNG counts.
            budgeted_run([self.chrome, "--headless=new", "--disable-gpu", "--no-sandbox", "--hide-scrollbars",
                          "--allow-file-access-from-files", "--force-device-scale-factor=1",
                          "--window-size={0},{1}".format(*SIZE), "--virtual-time-budget=10000",
                          "--screenshot=" + str(png), file_url(html)], capture_output=True, text=True, cpu_budget=20)
            self.assertTrue(png.is_file() and png.stat().st_size > 0, "Chrome drew no screenshot of " + str(html))
            with Image.open(png) as shot:
                self.assertEqual(shot.size, SIZE)
                grey = shot.convert("L")
                lit = dark = 0
                for i, reverse in enumerate((False, True)):
                    for x, y, inside in sector(radial, reverse, 50 + 100 * i, 50):
                        value = grey.getpixel((x, y))
                        where = "{0} sector at {1},{2}".format("reversed" if reverse else "clockwise", x, y)
                        if inside:
                            self.assertGreater(value, 200, "the page draws the " + where)
                            lit += 1
                        else:
                            self.assertLess(value, 40, "the page leaves the " + where + " empty")
                            dark += 1
                self.assertTrue(lit and dark, "the samples fall inside and outside the sector")


if __name__ == "__main__":
    unittest.main()
