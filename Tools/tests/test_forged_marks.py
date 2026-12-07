"""The forged marks as shipped: the cooldown tray's end cap (Tools/media/tray_cap.py, Media/Textures/Medallions/Tray/)
and the unit frames' rank marks (Tools/media/rank_marks.py, Media/Textures/Medallions/Rank/).

Without Pillow: the trayCap token in Core/Tokens.lua names the file as a plain texture (no flipbook, no tint), the PNG
header gives 256x256, the file is under 80 KB, the Tray folder holds only it, and Media/PROVENANCE.md records its SHA-256.
With NumPy and Pillow: drawn on a square 76-unit quad anchored by its bottom edge, the figure fills the quad's width and
its lower 68 units, so the top 27 rows are clear, 2 texels are clear at the other three edges, and the opaque figure
reaches within 6 texels (two root units) of the top of its 68, of both sides and of the bottom; RGB is zero where alpha
is zero; the silhouette's outer 3 texels (one root unit) are the dark outline; the cap is dark steel with pale
catch-lights and gilt kept to its trims; it is modelled facing right for the left end, so the wing rises on its left and
the plinth's inner end runs to its right edge, under the tray; the figure and its plinth are one silhouette.

The rank marks: the medRankElite and medRankBoss tokens name plain 256x256 files under 80 KB, alone in the Rank folder,
with their SHA-256 in Media/PROVENANCE.md. Drawn on a square quad whose half-size is the disc's radius over 0.625, each
keeps 2 texels clear at every edge and nothing inside 0.60 of the half-size; RGB is zero where alpha is zero; the outer 3
texels are the dark outline; the metal is light and neutral so a tint multiplies cleanly. Elite's collar is open on the
lane side (from 215 degrees round to 20, clockwise of 12 o'clock) and its spurs stand on the outer side; Boss's collar
is closed, its crown rises at 12 o'clock and spurs stand on both sides; the box of the line and the name to the left of
the disc (0.32 of the half-size either side of the centre) is clear beyond the name's end on both (4 units from the
disc, 9 for a Boss-marked name); no blade stands under the target's badge at 135 degrees; Boss's silhouette is its own
mirror.
"""

import hashlib
import importlib.util
import re
import struct
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TRAY = ROOT / "Media/Textures/Medallions/Tray"
CAP = TRAY / "Cap.png"
SIZE = 256
# Rows clear above the figure: the top 8 of the quad's 76 units.
CLEAR_TOP = 27
MARGIN = 2
# How near the opaque figure comes to the edges it fills: two root units.
REACH = 6
HAVE = importlib.util.find_spec("numpy") and importlib.util.find_spec("PIL")


def token(name):
    text = (ROOT / "Core/Tokens.lua").read_text()
    m = re.search(r"^TEXTURES\." + name + r" = \{ (.*) \}\r?$", text, re.M)
    return m and dict(re.findall(r'(\w+) = ("[^"]*"|[\w.]+)', m.group(1)))


class CapFiles(unittest.TestCase):
    def test_the_token_names_a_plain_256_px_texture(self):
        self.assertEqual(token("trayCap"), {"file": '"Textures\\\\Medallions\\\\Tray\\\\Cap.png"'})
        data = CAP.read_bytes()
        self.assertEqual(data[:8], b"\x89PNG\r\n\x1a\n")
        self.assertEqual(struct.unpack(">II", data[16:24]), (SIZE, SIZE))
        self.assertLess(len(data), 80_000)

    def test_the_tray_folder_holds_only_the_cap(self):
        # Hidden entries, such as the .DS_Store Finder leaves, are ignored by Git and never ship.
        self.assertEqual(sorted(p.name for p in TRAY.iterdir() if not p.name.startswith(".")), ["Cap.png"])

    def test_provenance_records_the_shipped_hash(self):
        text = (ROOT / "Media/PROVENANCE.md").read_text(encoding="utf-8")
        row = next(line for line in text.splitlines() if line.startswith("| `Media/Textures/Medallions/Tray/Cap.png` |"))
        self.assertIn("SHA-256 `" + hashlib.sha256(CAP.read_bytes()).hexdigest() + "`", row)
        self.assertIn("Tools/media/tray_cap.py", row)


@unittest.skipUnless(HAVE, "needs numpy and Pillow")
class CapArt(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import numpy as np
        from PIL import Image

        with Image.open(CAP) as image:
            cls.mode = image.mode
            pixels = np.asarray(image.convert("RGBA"), np.float64) / 255
        cls.alpha = pixels[..., 3]
        cls.rgb = pixels[..., :3]
        cls.lum = pixels[..., :3] @ np.array([0.2126, 0.7152, 0.0722])

    def test_it_is_rgba(self):
        self.assertEqual(self.mode, "RGBA")

    def test_the_figure_fills_the_lower_68_units_inside_its_margins(self):
        import numpy as np

        a = self.alpha
        self.assertEqual(a[:CLEAR_TOP].max(), 0, "the top 8 units must be clear")
        self.assertEqual(a[SIZE - MARGIN:].max(), 0, "bottom margin")
        self.assertEqual(a[:, :MARGIN].max(), 0, "left margin")
        self.assertEqual(a[:, SIZE - MARGIN:].max(), 0, "right margin")
        rows, cols = np.nonzero(a >= 0.5)
        self.assertLessEqual(rows.min(), CLEAR_TOP + REACH, "the figure must rise to the top of its 68 units")
        self.assertGreaterEqual(rows.max(), SIZE - MARGIN - REACH, "the figure must stand on the quad's bottom")
        self.assertLessEqual(cols.min(), MARGIN + REACH, "the figure must reach the outer side")
        self.assertGreaterEqual(cols.max(), SIZE - MARGIN - REACH, "the figure must reach the inner side")

    def test_colour_is_zero_where_alpha_is_zero(self):
        self.assertEqual(self.rgb[self.alpha == 0].max(), 0)

    def test_the_silhouette_ends_in_a_dark_outline_one_root_unit_wide(self):
        import numpy as np
        from PIL import Image, ImageFilter

        solid = self.alpha >= 0.5
        mask = Image.fromarray(solid.astype(np.uint8) * 255, "L")
        # Solid texels within 2 of the silhouette's edge: with the edge texel itself, the outline's 3 texels.
        inside = np.asarray(mask.filter(ImageFilter.MinFilter(5))) > 0
        ring = solid & ~inside
        self.assertGreater(ring.sum(), 1000)
        self.assertLess(self.lum[ring].mean(), 0.01)
        self.assertLess(np.percentile(self.lum[ring], 99), 0.05)
        self.assertGreater(self.lum[inside].mean(), 0.15, "the figure inside the outline must not be dark too")

    def test_dark_steel_with_catch_lights_and_gilt_kept_to_the_trims(self):
        import numpy as np
        from PIL import Image, ImageFilter

        mask = Image.fromarray((self.alpha >= 0.5).astype(np.uint8) * 255, "L")
        inside = np.asarray(mask.filter(ImageFilter.MinFilter(5))) > 0
        lum = self.lum[inside]
        self.assertTrue(0.15 < lum.mean() < 0.45, lum.mean())
        bright = (lum > 0.6).mean()
        self.assertTrue(0.02 < bright < 0.15, bright)
        warm = (self.rgb[..., 0] - self.rgb[..., 2] > 0.15)[inside].mean()
        self.assertTrue(0.04 < warm < 0.20, warm)

    def test_it_faces_right_for_the_left_end(self):
        import numpy as np

        solid = self.alpha >= 0.5
        upper = solid[: SIZE // 2]
        # The wing fans up and outward, on the left of a cap modelled for the tray's left end.
        self.assertGreater(upper[:, : SIZE // 2].sum(), 1.5 * upper[:, SIZE // 2:].sum())
        # The plinth's inner end runs under the tray, to the right edge, along the bottom 34 rows (10 units): an unbroken
        # run of at least 24 rows, so a gap between the figure and its base fails rather than being skipped.
        foot = solid[SIZE - MARGIN - 34: SIZE - MARGIN]
        reaches = foot[:, SIZE - MARGIN - REACH:].any(1)
        run = longest = 0
        for row in reaches:
            run = run + 1 if row else 0
            longest = max(longest, run)
        self.assertGreaterEqual(longest, 24, "the plinth must run unbroken to the inner edge")

    def test_the_warden_stands_on_its_plinth_in_one_piece(self):
        import numpy as np

        # Every solid texel joins one texel of the plinth's bottom row through solid edge neighbours, so a gap above the
        # plinth fails, and so does a split that runs down to the bottom row.
        solid = self.alpha >= 0.5
        base = SIZE - 1 - np.argmax(solid[::-1].any(1))
        reached = np.zeros_like(solid)
        reached[base, np.argmax(solid[base])] = True
        while True:
            grown = reached.copy()
            grown[1:] |= reached[:-1]
            grown[:-1] |= reached[1:]
            grown[:, 1:] |= reached[:, :-1]
            grown[:, :-1] |= reached[:, 1:]
            grown &= solid
            if (grown == reached).all():
                break
            reached = grown
        self.assertEqual(int((solid & ~reached).sum()), 0, "the figure must join its plinth in one silhouette")


RANK = ROOT / "Media/Textures/Medallions/Rank"
MARKS = ("Elite", "Boss")
# The collar's centre line and the radius inside which nothing is drawn, as shares of the half-size.
COLLAR, KEEP_OUT = 0.70, 0.60
# The lane's half-height: the 36-unit box of the line and the name on a 112-unit quad (a 70-unit disc over 0.625).
LANE = 0.32
# Units per share of the half-size on that quad, and where a right-justified name ends beyond the disc's edge: 4 units
# (the unit-frame plan's inset), and 9 for a Boss-marked name, whose closed ring reaches about 8.5 units past the edge.
UNIT = 56
NAME_INSET = {"Elite": 4, "Boss": 9}
# The target's level or health badge, drawn over the mark: centred on the disc's rim at 135 degrees, its radius the
# badge share 0.46 of the 70-unit disc over 2, grown by the badge's outline of 3 texels.
BADGE_AT, BADGE_RADIUS = 135, 0.46 * 70 / 2 / UNIT + 3 / 128


class RankFiles(unittest.TestCase):
    def test_the_tokens_name_plain_256_px_textures(self):
        for name in MARKS:
            with self.subTest(name=name):
                self.assertEqual(token("medRank" + name), {"file": '"Textures\\\\Medallions\\\\Rank\\\\%s.png"' % name})
                data = (RANK / (name + ".png")).read_bytes()
                self.assertEqual(data[:8], b"\x89PNG\r\n\x1a\n")
                self.assertEqual(struct.unpack(">II", data[16:24]), (SIZE, SIZE))
                self.assertLess(len(data), 80_000)

    def test_the_rank_folder_holds_only_the_two_marks(self):
        self.assertEqual(sorted(p.name for p in RANK.iterdir() if not p.name.startswith(".")), ["Boss.png", "Elite.png"])

    def test_provenance_records_the_shipped_hashes(self):
        text = (ROOT / "Media/PROVENANCE.md").read_text(encoding="utf-8")
        for name in MARKS:
            with self.subTest(name=name):
                path = RANK / (name + ".png")
                row = next(line for line in text.splitlines()
                           if line.startswith("| `Media/Textures/Medallions/Rank/%s.png` |" % name))
                self.assertIn("SHA-256 `" + hashlib.sha256(path.read_bytes()).hexdigest() + "`", row)
                self.assertIn("Tools/media/rank_marks.py", row)


@unittest.skipUnless(HAVE, "needs numpy and Pillow")
class RankArt(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import numpy as np
        from PIL import Image

        cls.marks = {}
        for name in MARKS:
            with Image.open(RANK / (name + ".png")) as image:
                mode = image.mode
                pixels = np.asarray(image.convert("RGBA"), np.float64) / 255
            cls.marks[name] = (mode, pixels)
        centre = (np.arange(SIZE) + 0.5 - SIZE / 2) / (SIZE / 2)
        # x to the right and y up, in shares of the half-size.
        cls.x, cls.y = np.meshgrid(centre, -centre)
        cls.r = np.hypot(cls.x, cls.y)

    def sample(self, name, angle, radius):
        """Alpha at an angle clockwise of 12 o'clock and a share of the half-size."""
        import math

        a = math.radians(angle)
        col = int(SIZE / 2 + radius * math.sin(a) * SIZE / 2)
        row = int(SIZE / 2 - radius * math.cos(a) * SIZE / 2)
        return self.marks[name][1][row, col, 3]

    def test_they_are_rgba_with_clear_margins_and_centre(self):
        for name, (mode, pixels) in self.marks.items():
            with self.subTest(name=name):
                a = pixels[..., 3]
                self.assertEqual(mode, "RGBA")
                for edge in (a[:MARGIN], a[SIZE - MARGIN:], a[:, :MARGIN], a[:, SIZE - MARGIN:]):
                    self.assertEqual(edge.max(), 0, "2 texels clear at every edge")
                self.assertEqual(a[self.r < KEEP_OUT].max(), 0, "nothing under the disc")
                self.assertEqual(pixels[..., :3][a == 0].max(), 0, "RGB zero where alpha is zero")

    def test_the_silhouette_ends_in_a_dark_outline(self):
        import numpy as np
        from PIL import Image, ImageFilter

        for name, (_, pixels) in self.marks.items():
            with self.subTest(name=name):
                lum = pixels[..., :3] @ np.array([0.2126, 0.7152, 0.0722])
                solid = pixels[..., 3] >= 0.5
                mask = Image.fromarray(solid.astype(np.uint8) * 255, "L")
                inside = np.asarray(mask.filter(ImageFilter.MinFilter(5))) > 0
                ring = solid & ~inside
                self.assertGreater(ring.sum(), 500)
                self.assertLess(lum[ring].mean(), 0.01)
                self.assertLess(np.percentile(lum[ring], 99), 0.05)
                self.assertGreater(inside.sum(), 1500, "the metal inside the outline must show")

    def test_the_metal_is_light_and_neutral_for_tinting(self):
        import numpy as np
        from PIL import Image, ImageFilter

        for name, (_, pixels) in self.marks.items():
            with self.subTest(name=name):
                mask = Image.fromarray((pixels[..., 3] >= 0.5).astype(np.uint8) * 255, "L")
                inside = np.asarray(mask.filter(ImageFilter.MinFilter(5))) > 0
                rgb = pixels[..., :3][inside]
                lum = rgb @ np.array([0.2126, 0.7152, 0.0722])
                self.assertTrue(0.40 < lum.mean() < 0.85, lum.mean())
                self.assertGreater((lum > 0.8).mean(), 0.05, "highlights must catch the light")
                self.assertLess((rgb.max(1) - rgb.min(1)).mean(), 0.08, "a tint must multiply neutral metal")

    def test_elite_is_open_on_the_lane_side(self):
        for angle in range(30, 206, 5):
            self.assertGreaterEqual(self.sample("Elite", angle, COLLAR), 0.5, "collar at %d degrees" % angle)
        for angle in list(range(232, 360, 4)) + [0, 4]:
            self.assertEqual(self.sample("Elite", angle, COLLAR), 0, "the gap at %d degrees" % angle)

    def test_boss_is_closed(self):
        for angle in range(0, 360, 5):
            self.assertGreaterEqual(self.sample("Boss", angle, COLLAR), 0.5, "collar at %d degrees" % angle)

    def test_the_lane_is_clear_beyond_the_name_end(self):
        for name, (_, pixels) in self.marks.items():
            with self.subTest(name=name):
                end = 0.625 + NAME_INSET[name] / UNIT
                lane = (self.x < 0) & (abs(self.y) <= LANE) & (self.r > end)
                self.assertEqual(pixels[..., 3][lane].max(), 0, "the lane from %.3f of the half-size" % end)

    def test_no_blade_stands_under_the_badge(self):
        import math

        import numpy as np

        bx, by = 0.625 * math.sin(math.radians(BADGE_AT)), 0.625 * math.cos(math.radians(BADGE_AT))
        # Only the collar, out to its outline, may run under the badge.
        under = (np.hypot(self.x - bx, self.y - by) < BADGE_RADIUS) & (self.r > 0.79)
        for name, (_, pixels) in self.marks.items():
            with self.subTest(name=name):
                self.assertEqual(pixels[..., 3][under].max(), 0, "a blade under the badge")

    def test_the_blades_stand_where_designed(self):
        solid = {name: pixels[..., 3] >= 0.5 for name, (_, pixels) in self.marks.items()}
        out = self.r > 0.80
        # Elite's spurs stand on the outer side only, and reach well past the collar.
        self.assertEqual(int((solid["Elite"] & out & (self.x < 0)).sum()), 0)
        self.assertGreater(self.r[solid["Elite"]].max(), 0.90)
        # Boss's crown rises at 12 o'clock, its middle blade the longest; its spurs stand on both sides.
        top = solid["Boss"] & (abs(self.x) < 0.03)
        self.assertGreater(self.y[top].max(), 0.90)
        for side in (self.x < -0.55, self.x > 0.55):
            self.assertGreater(int((solid["Boss"] & out & side).sum()), 100)

    def test_boss_is_its_own_mirror(self):
        import numpy as np

        a = self.marks["Boss"][1][..., 3]
        differ = np.abs(a - a[:, ::-1]) > 0.25
        self.assertLess(differ.mean(), 0.002)


if __name__ == "__main__":
    unittest.main()
