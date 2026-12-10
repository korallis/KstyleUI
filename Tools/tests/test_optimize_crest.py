"""The release recovery keeps crest sheets usable and refuses unexpected source artwork."""

import hashlib
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / "Tools/media/optimize_crest.py"
IMAGE = Path("Media/Textures/Medallions/Bow/LightSurvival.png")
SAME_SIZE = Path("Media/Textures/Medallions/BurstDruid.png")


def optimize_original(test, folder, image, halve_cells):
    """Optimize the image as v0.4.0 shipped it."""
    source = folder / "source" / image
    source.parent.mkdir(parents=True)
    original = subprocess.run(["git", "show", "v0.4.0:" + image.as_posix()], cwd=ROOT, capture_output=True, check=True)
    source.write_bytes(original.stdout)
    manifest = folder / "manifest.json"
    manifest.write_text(json.dumps([{"path": str(image), "sha256": hashlib.sha256(original.stdout).hexdigest(), "halve_cells": halve_cells}]))
    result = subprocess.run([sys.executable, str(TOOL), str(folder / "source"), str(folder / "out"), "--manifest", str(manifest)], capture_output=True, text=True)
    test.assertEqual(result.returncode, 0, result.stderr)
    return source, folder / "out" / image


class CrestOptimization(unittest.TestCase):
    def test_real_crest_keeps_its_frames_and_transparent_background(self):
        with tempfile.TemporaryDirectory() as folder:
            source, out = optimize_original(self, Path(folder), IMAGE, True)
            with Image.open(out) as image:
                self.assertEqual((image.format, image.mode, image.size), ("PNG", "RGBA", (1024, 512)))
                self.assertEqual(image.getpixel((0, 0))[3], 0)
                self.assertIsNotNone(image.getcolors(maxcolors=256), "the sheet keeps more than 256 colours")
                with Image.open(source) as original:
                    expected = []
                    for row in range(4):
                        for column in range(8):
                            box = (column * 256, row * 256, (column + 1) * 256, (row + 1) * 256)
                            expected.append(original.crop(box).resize((32, 32), Image.Resampling.LANCZOS))
                    for index in range(32):
                        column, row = index % 8, index // 8
                        box = (column * 128, row * 128, (column + 1) * 128, (row + 1) * 128)
                        cell = image.crop(box).resize((32, 32), Image.Resampling.LANCZOS)
                        differences = [sum(ImageStat.Stat(ImageChops.difference(cell, frame)).mean) for frame in expected]
                        self.assertEqual(differences.index(min(differences)), index, (column, row))

    def test_same_size_sheet_is_reduced_to_a_palette_and_shrinks(self):
        with tempfile.TemporaryDirectory() as folder:
            source, out = optimize_original(self, Path(folder), SAME_SIZE, False)
            with Image.open(source) as original, Image.open(out) as image:
                self.assertEqual((image.format, image.mode, image.size), ("PNG", "RGBA", original.size))
                self.assertIsNotNone(image.getcolors(maxcolors=256), "the sheet keeps more than 256 colours")
            # Measured on this sheet: 423,971 bytes shipped in v0.4.0, 219,465 after reduction.
            self.assertLess(out.stat().st_size, source.stat().st_size * 0.6)

    def test_rejects_the_wrong_original_before_writing(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = Path(folder)
            manifest = folder / "manifest.json"
            different = Path("Media/Textures/Medallions/BurstHunter.png")
            valid_hash = hashlib.sha256((ROOT / SAME_SIZE).read_bytes()).hexdigest()
            manifest.write_text(json.dumps([
                {"path": str(SAME_SIZE), "sha256": valid_hash, "halve_cells": False},
                {"path": str(different), "sha256": valid_hash, "halve_cells": False},
            ]))
            result = subprocess.run([sys.executable, str(TOOL), str(ROOT), str(folder / "out"), "--manifest", str(manifest)], capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("source hash mismatch", result.stderr)
            self.assertFalse((folder / "out" / SAME_SIZE).exists())
            self.assertFalse((folder / "out" / different).exists())


if __name__ == "__main__":
    unittest.main()
