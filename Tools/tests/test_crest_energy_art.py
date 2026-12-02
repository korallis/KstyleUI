"""The crest's class energy and power gauge as shipped (Tools/media/crest_energy.py, Media/Textures/Medallions/Energy/
and Power/).

Without Pillow: the tokens in Core/Tokens.lua name each file with the flipbook grid the bake writes (8x4 cells of 128 px,
32 frames over 2.4 s, tinted), the PNG headers give the shipped sizes, and the Energy folder holds only its eight files,
under its size cap. With NumPy and Pillow: every texture is white wherever it has light; each flow cell's outer texel is
clear, nothing is lit inside 0.40 of the half-size or beyond 0.70 (0.66 for the stills), and at least three quarters of
the light lies in the designed band from 0.45 to 0.62; no step of each loop, the wrap included, is more than twice the
median, every step changes at least 1% of the mean light, and it starts on a cell near its mean, since Calm and Off
hold that first cell; each still's thinnest stroke is at least 4 texels wide, one root unit at 1080p. The gauge is clear
within 38 degrees of 6 o'clock, its centre line sits at 0.88 of the half-size and its stroke is 5 to 7 texels (two root
units on its 148-unit quad); swept as the engine's Radial fill from 40 degrees past 6 o'clock, or through the three clip
bars of the fallback, which together cover every lit texel, the lit share of the ring equals the power within 1%, and
the fallback shows nothing at 0% and all at 100%.
"""

import importlib.util
import math
import re
import struct
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MEDALLIONS = ROOT / "Media/Textures/Medallions"
ENERGY = MEDALLIONS / "Energy"
GAUGE = MEDALLIONS / "Power/Gauge.png"
CHARACTERS = ("Embers", "Sparks", "Rays", "Wisps")
# The first bake's total (605,170 bytes) plus 15%.
ENERGY_CAP = 696_000
HAVE = importlib.util.find_spec("numpy") and importlib.util.find_spec("PIL")


def header(path):
    data = path.read_bytes()[:24]
    return struct.unpack(">II", data[16:24])


def token(name):
    text = (ROOT / "Core/Tokens.lua").read_text()
    m = re.search(r"^TEXTURES\." + name + r" = \{ (.*) \}\r?$", text, re.M)
    return m and dict(re.findall(r'(\w+) = ("[^"]*"|[\w.]+)', m.group(1)))


class EnergyTokens(unittest.TestCase):
    def test_tokens_name_the_files_and_grids(self):
        for name in CHARACTERS:
            with self.subTest(name=name):
                flow = token("crestEnergy" + name)
                self.assertIsNotNone(flow)
                self.assertEqual(flow["file"], f'"Textures\\\\Medallions\\\\Energy\\\\{name}.png"')
                self.assertEqual((flow["rows"], flow["columns"], flow["frames"], flow["seconds"], flow["tint"]),
                                 ("4", "8", "32", "2.4", "true"))
                width, height = header(ENERGY / f"{name}.png")
                self.assertEqual((width // 8, height // 4, width % 8, height % 4), (128, 128, 0, 0))
                arcs = token("crestEnergyArcs" + name)
                self.assertEqual(arcs, {"file": f'"Textures\\\\Medallions\\\\Energy\\\\{name}Arcs.png"'})
                self.assertEqual(header(ENERGY / f"{name}Arcs.png"), (512, 512))
        self.assertEqual(token("crestGauge"), {"file": '"Textures\\\\Medallions\\\\Power\\\\Gauge.png"'})
        self.assertEqual(header(GAUGE), (256, 256))

    def test_the_energy_folder_holds_its_files_under_its_cap(self):
        # Hidden entries, such as the .DS_Store Finder leaves, are ignored by Git and never ship.
        shipped = [p for p in ENERGY.iterdir() if not p.name.startswith(".")]
        files = sorted(p.name for p in shipped)
        self.assertEqual(files, sorted([n + ".png" for n in CHARACTERS] + [n + "Arcs.png" for n in CHARACTERS]))
        self.assertLess(sum(p.stat().st_size for p in shipped), ENERGY_CAP)


def polar(size):
    import numpy as np

    c = (np.arange(size) + 0.5) / size * 2 - 1
    x, y = np.meshgrid(c, -c)
    # theta: degrees clockwise from 12 o'clock, in (-180, 180].
    return x, y, np.hypot(x, y), np.degrees(np.arctan2(x, y))


def rgba(path):
    import numpy as np
    from PIL import Image

    with Image.open(path) as image:
        return np.asarray(image.convert("RGBA"), np.float64) / 255


def sample(alpha, x, y):
    # Bilinear alpha at texel coordinates x (column) and y (row), texel centres at whole numbers.
    import numpy as np

    x0, y0 = np.clip(np.floor(x).astype(int), 0, alpha.shape[1] - 2), np.clip(np.floor(y).astype(int), 0, alpha.shape[0] - 2)
    fx, fy = np.clip(x - x0, 0, 1), np.clip(y - y0, 0, 1)
    top = alpha[y0, x0] * (1 - fx) + alpha[y0, x0 + 1] * fx
    bottom = alpha[y0 + 1, x0] * (1 - fx) + alpha[y0 + 1, x0 + 1] * fx
    return top * (1 - fy) + bottom * fy


def rays(alpha, inner, outer, step=0.25, every=0.5):
    """Alpha along radial lines from `inner` to `outer` of the half-size, one every `every` degrees."""
    import numpy as np

    half = alpha.shape[0] / 2
    radii = np.arange(inner * half, outer * half, step)
    for degrees in np.arange(0, 360, every):
        t = math.radians(degrees)
        yield degrees, sample(alpha, half - 0.5 + radii * math.sin(t), half - 0.5 - radii * math.cos(t))


@unittest.skipUnless(HAVE, "needs NumPy and Pillow")
class EnergySheets(unittest.TestCase):
    def check_white(self, px):
        import numpy as np

        lit = px[..., 3] > 0
        self.assertTrue(np.all(px[lit][:, :3] == 1.0), "white wherever there is light")
        self.assertTrue(np.all(px[~lit][:, :3] == 0.0), "no colour where there is no light")

    def check_band(self, alpha, r):
        # The light is designed between 0.45 and 0.62; only the fade-in under the bezel and the fade-out lie outside.
        band = alpha[(r >= 0.45) & (r <= 0.62)].sum() / alpha.sum()
        self.assertGreaterEqual(band, 0.75, "at least three quarters of the light lies between 0.45 and 0.62")

    def test_flow_sheets(self):
        import numpy as np

        _, _, r, _ = polar(128)
        for name in CHARACTERS:
            with self.subTest(name=name):
                px = rgba(ENERGY / f"{name}.png")
                self.check_white(px)
                alpha = px[..., 3]
                cells = [alpha[k // 8 * 128:(k // 8 + 1) * 128, k % 8 * 128:(k % 8 + 1) * 128] for k in range(32)]
                for k, cell in enumerate(cells):
                    edge = np.concatenate([cell[0], cell[-1], cell[:, 0], cell[:, -1]])
                    self.assertEqual(edge.max(), 0, f"cell {k + 1}'s outer texel is clear")
                    self.assertEqual(cell[r > 0.70].max(), 0, f"cell {k + 1} is dark beyond 0.70")
                    self.assertEqual(cell[r < 0.40].max(), 0, f"cell {k + 1} is dark inside 0.40")
                    self.assertGreater(cell.max(), 0.5, f"cell {k + 1} has light")
                self.check_band(sum(cells), r)
                # The bake rotates each loop to start near its mean, which could move a seam inside the sheet, so no step
                # anywhere, the wrap included, may jump: each is at most twice the median (the first bake's worst is 1.54).
                steps = [np.abs(cells[(k + 1) % 32] - cells[k]).mean() for k in range(32)]
                typical = sorted(steps)[16]
                self.assertLessEqual(max(steps), 2 * typical, "no step in the loop jumps")
                means = [c.mean() for c in cells]
                loop = sum(means) / 32
                # Full motion must move: every step changes at least 1% of the mean light (the first bake's least, Rays,
                # is 2.2%), so a frozen sheet or a repeated cell fails.
                self.assertGreaterEqual(min(steps), 0.01 * loop, "every step of the loop moves")
                self.assertLess(abs(means[0] - loop), 0.25 * loop, "the first cell, held by Calm and Off, is near the loop's mean")

    def test_stills(self):
        import numpy as np

        _, _, r, _ = polar(512)
        for name in CHARACTERS:
            with self.subTest(name=name):
                px = rgba(ENERGY / f"{name}Arcs.png")
                self.check_white(px)
                alpha = px[..., 3]
                self.assertEqual(alpha[r > 0.66].max(), 0, "dark beyond 0.66")
                self.assertEqual(alpha[r < 0.40].max(), 0, "dark inside 0.40")
                self.check_band(alpha, r)
                floor, thinnest = 0.25 * alpha.max(), math.inf
                for _, line in rays(alpha, 0.40, 0.66):
                    for i in range(1, len(line) - 1):
                        peak = line[i]
                        if peak < floor or line[i - 1] > peak or line[i + 1] > peak:
                            continue
                        lo = hi = i
                        while lo > 0 and line[lo - 1] >= peak / 2:
                            lo -= 1
                        while hi < len(line) - 1 and line[hi + 1] >= peak / 2:
                            hi += 1
                        thinnest = min(thinnest, (hi - lo + 1) * 0.25)
                self.assertGreaterEqual(thinnest, 4.0, "the thinnest stroke is at least 4 texels")
                self.assertLess(thinnest, 8.0, "the thinnest stroke is a fine line")


@unittest.skipUnless(HAVE, "needs NumPy and Pillow")
class Gauge(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.px = rgba(GAUGE)
        cls.alpha = cls.px[..., 3]
        cls.x, cls.y, cls.r, cls.theta = polar(256)

    def test_white_coverage(self):
        import numpy as np

        lit = self.alpha > 0
        self.assertTrue(np.all(self.px[lit][:, :3] == 1.0))
        self.assertTrue(np.all(self.px[~lit][:, :3] == 0.0))
        self.assertEqual(self.alpha.max(), 1.0, "the stroke is fully covered at its middle")

    def test_the_gap_is_clear(self):
        from_six = 180 - abs(self.theta)
        self.assertEqual(self.alpha[from_six < 38].max(), 0, "clear within 38 degrees either side of 6 o'clock")
        self.assertGreater(self.alpha[(from_six > 42) & (from_six < 50)].max(), 0.9, "lit just past the gap")

    def test_centre_line_and_stroke(self):
        import numpy as np

        body = abs(self.theta) < 120
        a = self.alpha * body
        self.assertAlmostEqual(float((a * self.r).sum() / a.sum()), 0.88, delta=0.01)
        widths = [line.sum() * 0.25 for degrees, line in rays(self.alpha, 0.7, 1.0) if degrees < 120 or degrees > 240]
        self.assertGreaterEqual(min(widths), 5.0)
        self.assertLessEqual(max(widths), 7.0)
        self.assertLess(np.ptp(widths), 0.5, "the stroke is even all round")

    def test_radial_fill_matches_power(self):
        total = self.alpha.sum()
        for f in (0, 0.10, 0.25, 0.40, 0.50, 0.60, 0.75, 0.90, 1.0):
            with self.subTest(power=f):
                shown = self.alpha[self.theta <= -140 + 280 * f].sum() / total
                self.assertAlmostEqual(shown, f, delta=0.01)

    def test_three_clip_fallback_matches_power(self):
        # Clip 1: a vertical bar over the left half from y -0.704 to 0.622 (7 to 10:30); clip 2: a horizontal bar over the
        # top from x -0.704 to 0.704 (10:30 to 1:30); clip 3: the right half from 0.622 down to -0.704 (1:30 to 5). The top
        # bar runs past +-0.622 because the stroke's outer half crosses 10:30 and 1:30 above y 0.622 out to |x| 0.65; a bar
        # cut at 0.622 would leave a nick there even at full power.
        x, y, a = self.x, self.y, self.alpha
        total = a.sum()
        side = (y >= -0.704) & (y <= 0.622)
        left, top, right = (x < 0) & side, (y > 0.622) & (abs(x) <= 0.704), (x >= 0) & side
        self.assertEqual(a[~(left | top | right)].max(), 0, "the three clips together cover every lit texel")

        def angle(f):
            return math.radians(abs(140 - 280 * f))

        def shown(f):
            # The centre-line mapping leaves the round ends' spill past it, so empty and full are exact cases: at 0 every
            # clip is empty, at 1 every clip is whole.
            v1 = 0.0 if f <= 0 else 1.0 if f > 0.339 else (0.88 * math.cos(angle(f)) + 0.704) / 1.326
            v2 = 0.0 if f < 0.339 else 1.0 if f > 0.661 else (0.88 * math.sin(math.radians(280 * f - 140)) + 0.704) / 1.408
            v3 = 1.0 if f >= 1 else 0.0 if f < 0.661 else (0.622 - 0.88 * math.cos(angle(f))) / 1.326
            lit = a[left & (y <= -0.704 + 1.326 * v1)].sum() if v1 > 0 else 0
            lit += a[top & (x <= -0.704 + 1.408 * v2)].sum() if v2 > 0 else 0
            lit += a[right & (y >= 0.622 - 1.326 * v3)].sum() if v3 > 0 else 0
            return lit

        # A texel holds at least 1/255, so 1e-6 tolerates only the order of summation.
        self.assertEqual(shown(0), 0, "nothing shows at no power")
        self.assertAlmostEqual(shown(1), total, delta=1e-6, msg="the whole ring shows at full power")
        for f in (0.10, 0.25, 0.40, 0.50, 0.60, 0.75, 0.90):
            with self.subTest(power=f):
                self.assertAlmostEqual(shown(f) / total, f, delta=0.01)


if __name__ == "__main__":
    unittest.main()
