"""The forged marks as shipped: the cooldown tray's end cap (Tools/media/tray_cap.py, Media/Textures/Medallions/Tray/).

Without Pillow: the trayCap token in Core/Tokens.lua names the file as a plain texture (no flipbook, no tint), the PNG
header gives 256x256, the file is under 80 KB, the Tray folder holds only it, and Media/PROVENANCE.md records its SHA-256.
With NumPy and Pillow: drawn on a square 76-unit quad anchored by its bottom edge, the figure fills the quad's width and
its lower 68 units, so the top 27 rows are clear, 2 texels are clear at the other three edges, and the opaque figure
reaches within 6 texels (two root units) of the top of its 68, of both sides and of the bottom; RGB is zero where alpha
is zero; the silhouette's outer 3 texels (one root unit) are the dark outline; the cap is dark steel with pale
catch-lights and gilt kept to its trims; it is modelled facing right for the left end, so the wing rises on its left and
the plinth's inner end runs to its right edge, under the tray; the figure and its plinth are one silhouette.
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


if __name__ == "__main__":
    unittest.main()
