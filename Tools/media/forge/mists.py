"""Make the mage's buff bands as steady spell mist in Blender: each band's still and its looping flip-book.

Frost or Ice Armor (ArmorFrost) and Mage Armor (ArmorArcane) on the ring's upper left band and Arcane Intellect (Runes,
the name its files kept) on the lower right band. mist.py renders the mist where KstyleUI_ActionBars/SlabRanged.lua seats
each band. The still, Media/Textures/Glyphs/<Name>.png, is the light alone at 128 px: white, alpha the brightness,
drawn ADD and tinted by the crest, as the band's status bar texture. The flip-book,
Media/Textures/Auras/Bands/<Name>.png, is 16 frames in the band's spell colour packed by auras.bake into a 4x4 sheet of
512x512, played clipped to the band's fill (Medals.Drain) so the mist shortens with the buff; Core/Tokens.lua plays it
slower than the flame sheets, so it drifts rather than burns.

    python3 Tools/media/forge/mists.py [--blender PATH] [--work DIR] [--only Name,Name] [--out MEDIA]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy, Pillow and scipy.
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE), str(HERE.parent)]

from auras import FRAMES, MASTER, bake, colours, palette
from finish import to_lin

STILL = 128
MISTS = {"ArmorFrost": "schoolFrost", "ArmorArcane": "schoolArcane", "Runes": "schoolArcane"}
GREY = [[0.0, "000000"], [1.0, "ffffff"]]


def render(blender, env, name, out, colours_, frames):
    subprocess.run([blender, "-b", "--factory-startup", "--python-exit-code", "1", "--python", str(HERE / "mist.py"), "--",
                    name, str(out), "--palette", json.dumps(colours_), "--frames", str(frames), "--size", str(MASTER)],
                   check=True, stdout=subprocess.DEVNULL, env=env)
    return [out / f"{name}_{i:02d}.png" for i in range(frames)]


def still(frame):
    """The first frame's light, reduced in linear light; stored white with the brightness as alpha, as every band's still is."""
    lin = to_lin(np.asarray(Image.open(frame).convert("L"), np.float32) / 255)
    small = np.asarray(Image.fromarray(lin.astype(np.float32), "F").resize((STILL, STILL), Image.LANCZOS))
    alpha = np.clip(small, 0, 1) ** (1 / 2.2)
    rgba = np.dstack([np.ones((STILL, STILL, 3)), alpha])
    return Image.fromarray(np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--work", type=Path)
    parser.add_argument("--only", default="")
    parser.add_argument("--out", type=Path, default=ROOT / "Media/Textures")
    args = parser.parse_args(argv)
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    only = set(filter(None, args.only.split(","))) or set(MISTS)
    unknown = only - set(MISTS)
    if unknown:
        parser.error("unknown band: " + ", ".join(sorted(unknown)))
    with tempfile.TemporaryDirectory(prefix="mists-") as scratch:
        work = args.work or Path(scratch)
        env = dict(os.environ)
        env.setdefault("BLENDER_USER_RESOURCES", str(work / "blender-user"))
        hexes = colours()
        for name, colour in MISTS.items():
            if name not in only:
                continue
            grey = render(args.blender, env, name, work / "still" / name, GREY, 1)
            path = args.out / "Glyphs" / f"{name}.png"
            path.parent.mkdir(parents=True, exist_ok=True)
            still(grey[0]).save(path, optimize=True)
            print(path.relative_to(args.out), hashlib.sha256(path.read_bytes()).hexdigest())
            frames = render(args.blender, env, name, work / "frames" / name, palette(hexes[colour]), FRAMES)
            path = args.out / "Auras" / "Bands" / f"{name}.png"
            seam = bake(frames, False, path)
            print(path.relative_to(args.out), hashlib.sha256(path.read_bytes()).hexdigest(), f"seam {seam:.2f}x largest ordinary step")


if __name__ == "__main__":
    main()
