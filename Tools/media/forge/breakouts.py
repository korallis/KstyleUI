"""Make the ranged crest's break-out art in Blender: the band pieces, the mage's and the shared glyphs, the bail and the ring.

Replaces the flat procedural drawings these files once were; every file keeps its name, size and registration, so
KstyleUI_ActionBars/SlabRanged.lua seats it where it did.

    light   ArcRight, ArcLeft (its mirror), ArcPet, ArmorFrost, ArmorArcane, Runes, Frost and MarkReticle: thin geometry of
            light built in hub units and rendered with EEVEE (breakout.py), given a soft bloom in linear light, rolled off
            and reduced with a linear-light Lanczos to 128 px (256 for Frost and MarkReticle). Stored as before: white,
            alpha the brightness, drawn ADD and tinted by the crest. The aura-fed ones also burn as animated sheets auras.py bakes from these
            pictures (its #band marks).
    relief  Facet, FireTongue, ChillShard, PolyCurl and Intellect: the figure of the design its animated aura burns
            (designs_casters.py), raised as cast relief and forged in bright neutral metal by forge.py, 64 px. These are the
            tokens' own art: the flare that blooms from a lit mark, the black figure under a bare one, and the steel rest.
    forged  Bail (the chain a bag gem hangs from, 64 px, tinted gilt) and OrbRing (the hammered ring with four points that
            seats the hawk timers and draws the five-second ring and every crest timer's swipe, 512 px, its opening kept at
            70.1% of the texture), forged by forge.py from height maps drawn here.

    python3 Tools/media/forge/breakouts.py [--blender PATH] [--work DIR] [--only Name,Name] [--out MEDIA] [--materials DIR]
    python3 Tools/media/make_media.py --only OrbRing

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy, Pillow and scipy.
"""
import argparse
import hashlib
import math
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE), str(HERE.parent)]

import designs_casters as casters
from finish import load, resize, save
from relief import N, Emblem, ellipse, stroke

SS = 4                       # master pixels per texture pixel
LIGHT = {"ArcRight": (128, 58), "ArcPet": (128, 42), "ArmorFrost": (128, 64), "ArmorArcane": (128, 64), "Runes": (128, 64),
         "Frost": (256, 108), "MarkReticle": (256, 108)}  # name: (texture px, window side in hub units)
MIRRORS = {"ArcLeft": "ArcRight"}
RELIEF = {"Facet": "Gem", "FireTongue": "Flame", "ChillShard": "Shard", "PolyCurl": "Sheep", "Intellect": "Intellect"}
FORGED = {"Bail": 64, "OrbRing": 512}
OPENING = 0.701              # OrbRing's opening as a share of the texture: Medals.Timer and SlabHawks size their swipes by it


def bloom(lin, units_per_px):
    """A near halo and a wide one round the light, in hub units so every window glows alike, then a soft roll-off so
    light brighter than the game shows saturates smoothly instead of clipping."""
    near = ndi.gaussian_filter(lin, 0.9 / units_per_px)
    wide = ndi.gaussian_filter(lin, 3.0 / units_per_px)
    lit = lin + 0.55 * near + 0.35 * wide
    return 1 - np.exp(-1.7 * lit)


def light(name, work, blender, env):
    px, side = LIGHT[name]
    master = px * SS
    exr = work / "light" / f"{name}.exr"
    exr.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([blender, "-b", "--factory-startup", "--python-exit-code", "1", "--python", str(HERE / "breakout.py"), "--",
                    name, str(exr), "--px", str(master)], check=True, stdout=subprocess.DEVNULL, env=env)
    lin = np.load(exr.with_suffix(".npy")).max(axis=2)
    value = bloom(lin, side / master)
    small = np.asarray(Image.fromarray(value.astype(np.float32), "F").resize((px, px), Image.LANCZOS))
    alpha = np.clip(small, 0, 1) ** (1 / 2.2)
    return np.dstack([np.ones((px, px, 3)), alpha])


def relief_emblem(name, design):
    """The design's figure alone, lifted off its socket plate, so the flat is the same shape its aura burns."""
    e = casters.D[design]()
    fig = e.figure if e.figure is not None else e.M
    flat = Emblem(name)
    flat.H = np.where(fig, e.H, 0).astype(np.float32)
    flat.M = fig.copy()
    return flat.fit(0.08) or flat


def bail():
    """Three links of chain over a larger ring, top to bottom down the middle, as the gem's bail always hung."""
    e = Emblem("Bail")
    for cy, r, w in ((0.14, 0.085, 0.05), (0.33, 0.085, 0.05), (0.52, 0.085, 0.05), (0.77, 0.15, 0.065)):
        ring = ellipse(0.5, cy, r) & ~ellipse(0.5, cy, r - w)
        e.add(ring, h=0.8, r=w / 2, base=0.15)
    return e


def orb_ring():
    """A hammered iron band round an opening of 70.1%, a bead along its inner lip, rivets between four points at the
    compass marks, each point a raised diamond reaching the texture's edge."""
    e = Emblem("OrbRing")
    yy, xx = np.mgrid[0:N, 0:N] / N - 0.5
    far = np.hypot(xx, yy)
    inner, outer = OPENING / 2, 0.425
    band = (far >= inner) & (far <= outer)
    e.add(band, h=0.55, r=0.03, base=0.12)
    rng = np.random.default_rng(5)
    dents = ndi.gaussian_filter(rng.standard_normal((N, N)).astype(np.float32), 5)
    dents /= max(float(np.abs(dents).max()), 1e-6)
    e.H = np.where(band, e.H + 0.05 * dents, e.H).astype(np.float32)
    lip = (far >= inner) & (far <= inner + 0.018)
    e.add(lip, h=0.75, r=0.009, base=0.5)
    edge = (far >= outer - 0.012) & (far <= outer)
    e.add(edge, h=0.62, r=0.006, base=0.45)
    for k in range(4):
        a = math.pi / 2 * k
        ux, uy = math.cos(a), math.sin(a)
        vx, vy = -uy, ux
        pts = [(0.5 + ux * 0.37, 0.5 + uy * 0.37)]
        pts += [(0.5 + ux * 0.435 + vx * 0.03, 0.5 + uy * 0.435 + vy * 0.03), (0.5 + ux * 0.495, 0.5 + uy * 0.495),
                (0.5 + ux * 0.435 - vx * 0.03, 0.5 + uy * 0.435 - vy * 0.03)]
        point = stroke([pts[0], pts[2]], 0.05, 0.0, smooth=False, cap=False)
        e.add(point, h=0.9, r=0.012, base=0.4)
        for side in (-1, 1):
            b = a + side * math.pi / 4
            e.add(ellipse(0.5 + math.cos(b) * 0.39, 0.5 + math.sin(b) * 0.39, 0.012), h=0.85, r=0.008, base=0.5)
    e.M = e.H > 0
    return e


def forge(emblems, work, blender, env):
    maps, renders = work / "maps", work / "renders"
    for e in emblems:
        e.save(maps)
    subprocess.run([blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", str(HERE / "forge.py"), "--",
                    str(maps), str(renders), "--only", ",".join(e.name for e in emblems)], check=True, stdout=subprocess.DEVNULL, env=env)
    return {e.name: load(renders / f"{e.name}.png") for e in emblems}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--work", type=Path)
    parser.add_argument("--only", default="")
    parser.add_argument("--out", type=Path, default=ROOT / "Media/Textures")
    parser.add_argument("--materials", type=Path, default=ROOT / "Tools/media/materials")
    args = parser.parse_args(argv)
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    names = list(LIGHT) + list(MIRRORS) + list(RELIEF) + list(FORGED)
    only = set(filter(None, args.only.split(","))) or set(names)
    unknown = only - set(names)
    if unknown:
        parser.error("unknown piece: " + ", ".join(sorted(unknown)))
    work = args.work or Path(tempfile.mkdtemp(prefix="breakouts-"))
    env = dict(os.environ)
    env.setdefault("BLENDER_USER_RESOURCES", str(work / "blender-user"))
    written = {}
    for name in LIGHT:
        if name in only or any(MIRRORS[m] == name and m in only for m in MIRRORS):
            written[name] = light(name, work, args.blender, env)
    for name, base in MIRRORS.items():
        if name in only:
            written[name] = written[base][:, ::-1]
    emblems = [relief_emblem(n, d) for n, d in RELIEF.items() if n in only]
    emblems += [make() for n, make in (("Bail", bail), ("OrbRing", orb_ring)) if n in only]
    forged = forge(emblems, work, args.blender, env) if emblems else {}
    paths = []
    for name, rgba in written.items():
        if name in only:
            path = args.out / "Glyphs" / f"{name}.png"
            Image.fromarray(np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA").save(path, optimize=True)
            paths.append(path)
    for name, img in forged.items():
        size = FORGED.get(name, 64)
        # the ring is a prepared source that Tools/media/make_media.py exports to Media/Textures/OrbRing.png unchanged
        path = args.materials / "OrbRing.png" if name == "OrbRing" else args.out / "Glyphs" / f"{name}.png"
        save(resize(img, size), path)
        paths.append(path)
    for path in paths:
        print(path.name, hashlib.sha256(path.read_bytes()).hexdigest())
    if not args.work:
        shutil.rmtree(work)


if __name__ == "__main__":
    main()
