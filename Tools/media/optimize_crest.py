"""Reduce the shipped crest sheets from the verified source images in a manifest."""

import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image


def optimize(image, halve_cells):
    image = image.convert("RGBA")
    if halve_cells:
        width, height = image.size
        if (width, height) != (2048, 1024):
            raise ValueError("expected an 8 by 4 sheet of 256-pixel cells")
        sheet = Image.new("RGBA", (1024, 512))
        for row in range(4):
            for column in range(8):
                cell = image.crop((column * 256, row * 256, (column + 1) * 256, (row + 1) * 256))
                sheet.paste(cell.resize((128, 128), Image.Resampling.LANCZOS), (column * 128, row * 128))
        image = sheet
    transparent = image.getchannel("A").point(lambda alpha: 255 if alpha == 0 else 0)
    result = image.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGBA")
    result.paste((0, 0, 0, 0), mask=transparent)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--manifest", type=Path, default=Path(__file__).with_name("crest-optimization.json"))
    args = parser.parse_args()
    entries = json.loads(args.manifest.read_text(encoding="utf-8"))
    for entry in entries:
        source = args.source / entry["path"]
        if hashlib.sha256(source.read_bytes()).hexdigest() != entry["sha256"]:
            raise ValueError("source hash mismatch: " + str(source))
    for entry in entries:
        source = args.source / entry["path"]
        target = args.destination / entry["path"]
        target.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(source) as image:
            optimize(image, entry["halve_cells"]).save(target, optimize=True)
        print(entry["path"], target.stat().st_size, hashlib.sha256(target.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
