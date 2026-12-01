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


class CrestOptimization(unittest.TestCase):
    def test_real_crest_keeps_its_frames_and_transparent_background(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = Path(folder)
            source = folder / "source" / IMAGE
            source.parent.mkdir(parents=True)
            original = subprocess.run(["git", "show", "v0.4.0:" + IMAGE.as_posix()], cwd=ROOT, capture_output=True, check=True)
            source.write_bytes(original.stdout)
            manifest = folder / "manifest.json"
            manifest.write_text(json.dumps([{"path": str(IMAGE), "sha256": hashlib.sha256(original.stdout).hexdigest(), "halve_cells": True}]))
            result = subprocess.run([sys.executable, str(TOOL), str(folder / "source"), str(folder / "out"), "--manifest", str(manifest)], capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            with Image.open(folder / "out" / IMAGE) as image:
                self.assertEqual((image.format, image.mode, image.size), ("PNG", "RGBA", (1024, 512)))
                self.assertEqual(image.getpixel((0, 0))[3], 0)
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

    def test_rejects_the_wrong_original_before_writing(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = Path(folder)
            manifest = folder / "manifest.json"
            different = Path("Media/Textures/Medallions/Bow/LightMarks.png")
            valid_hash = hashlib.sha256((ROOT / IMAGE).read_bytes()).hexdigest()
            manifest.write_text(json.dumps([
                {"path": str(IMAGE), "sha256": valid_hash, "halve_cells": False},
                {"path": str(different), "sha256": valid_hash, "halve_cells": False},
            ]))
            result = subprocess.run([sys.executable, str(TOOL), str(ROOT), str(folder / "out"), "--manifest", str(manifest)], capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("source hash mismatch", result.stderr)
            self.assertFalse((folder / "out" / IMAGE).exists())
            self.assertFalse((folder / "out" / different).exists())


if __name__ == "__main__":
    unittest.main()
