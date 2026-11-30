"""Draw the crest effects' glyphs into Media/Textures/Glyphs/.

Procedural, no model and no input image. Each glyph is a bold white silhouette or line figure drawn at 8x, given a
soft glow and reduced with a linear-light Lanczos, so the crest tints it in the tracked spell's colour and draws it
ADD (colour unpremultiplied, alpha the brightest channel, as medallions_kit.py stores effects). One glyph per spell
family the mage's crest tracks and the ranged crests share (KstyleUI_ActionBars/SlabRanged.lua), so two spells on one seat
never share a shape: the mage's Intellect and spells (Intellect, ChillShard, PolyCurl), Immolate's and the mage's fire
(FireTongue), the bag gems (Facet) and the bail they hang from (Bail). The hunter's and the warlock's marks are forged in
Blender instead (Tools/media/forge/marks.py). On the crest these glyphs now burn as animated auras
(Tools/media/forge/auras.py); the flat files stay as the tokens' own art: the flare that blooms from a lit mark, the black
figure under a bare mark, and marks with no aura such as the Bail.

    python3 Tools/media/crest_glyphs.py [--out DIR]
"""
import argparse
import hashlib
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE, SCALE = 64, 8
N = SIZE * SCALE
OUT = Path(__file__).resolve().parents[2] / "Media/Textures/Glyphs"
W = 0.085


class Pen:
    def __init__(self):
        self.image = Image.new("L", (N, N), 0)
        self.draw = ImageDraw.Draw(self.image)

    def line(self, points, w=W, erase=False):
        px = [(x * N, y * N) for x, y in points]
        r, fill = w * N / 2, 0 if erase else 255
        self.draw.line(px, fill=fill, width=int(w * N), joint="curve")
        for x, y in (px[0], px[-1]):
            self.draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)

    def arc(self, cx, cy, r, a0, a1, w=W, steps=48):
        self.line([(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / steps)),
                    cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / steps))) for i in range(steps + 1)], w)

    def poly(self, points, erase=False):
        self.draw.polygon([(x * N, y * N) for x, y in points], fill=0 if erase else 255)

    def dot(self, cx, cy, rx, ry=None, erase=False):
        ry = rx if ry is None else ry
        self.draw.ellipse([(cx - rx) * N, (cy - ry) * N, (cx + rx) * N, (cy + ry) * N], fill=0 if erase else 255)

    def spiral(self, cx, cy, r0, r1, turns, w=W, a0=0.0):
        steps = int(60 * turns)
        self.line([(cx + (r0 + (r1 - r0) * i / steps) * math.cos(a0 + 2 * math.pi * turns * i / steps),
                    cy + (r0 + (r1 - r0) * i / steps) * math.sin(a0 + 2 * math.pi * turns * i / steps)) for i in range(steps + 1)], w)

    def star(self, cx, cy, r0, r1, points, a0=-90.0):
        self.poly([(cx + (r1 if i % 2 == 0 else r0) * math.cos(math.radians(a0 + 180 * i / points)),
                    cy + (r1 if i % 2 == 0 else r0) * math.sin(math.radians(a0 + 180 * i / points))) for i in range(2 * points)])


def glyphs():
    g = {}

    def make(name):
        def wrap(fn):
            p = Pen()
            fn(p)
            g[name] = p
            return fn
        return wrap

    @make("FireTongue")
    def _(p):
        p.poly([(0.5, 0.96), (0.2, 0.62), (0.3, 0.3), (0.38, 0.5), (0.44, 0.04), (0.6, 0.4), (0.7, 0.24), (0.8, 0.62)])

    @make("Intellect")
    def _(p):
        for x, top in ((0.26, 0.42), (0.5, 0.14), (0.74, 0.42)):
            p.line([(x, 0.92), (x, top + 0.14)], 0.09)
            p.dot(x, top, 0.08)

    @make("ChillShard")
    def _(p):
        p.poly([(0.5, 0.02), (0.74, 0.3), (0.62, 0.98), (0.38, 0.98), (0.26, 0.3)])
        p.line([(0.5, 0.06), (0.5, 0.94)], 0.035, erase=True)

    @make("PolyCurl")
    def _(p):
        p.spiral(0.46, 0.56, 0.05, 0.3, 1.4, 0.09, a0=math.pi)
        p.star(0.78, 0.2, 0.04, 0.14, 4)

    @make("Bail")
    def _(p):
        p.arc(0.5, 0.82, 0.12, 0, 360, 0.07)
        for y in (0.16, 0.38, 0.6):
            p.arc(0.5, y, 0.07, 0, 360, 0.05)

    @make("Facet")
    def _(p):
        p.poly([(0.5, 0.04), (0.92, 0.5), (0.5, 0.96), (0.08, 0.5)])
        for a, b in (((0.5, 0.04), (0.5, 0.96)), ((0.08, 0.5), (0.92, 0.5)), ((0.3, 0.27), (0.7, 0.73)), ((0.7, 0.27), (0.3, 0.73))):
            p.line([a, b], 0.03, erase=True)

    return g


def light(pen):
    shape = np.asarray(pen.image, np.float64) / 255
    glow = np.clip(np.asarray(pen.image.filter(ImageFilter.GaussianBlur(3 * SCALE)), np.float64) / 255 * 1.7, 0, 1)
    value = np.clip(np.maximum(shape, 0.55 * glow), 0, 1)
    small = np.asarray(Image.fromarray((value ** 2.2 * 255).astype(np.float32), "F").resize((SIZE, SIZE), Image.LANCZOS))
    alpha = np.clip(small / 255, 0, 1) ** (1 / 2.2)
    return np.dstack([np.ones((SIZE, SIZE, 3)), alpha])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=OUT)
    args = parser.parse_args(argv)
    args.out.mkdir(parents=True, exist_ok=True)
    for name, pen in glyphs().items():
        path = args.out / f"{name}.png"
        Image.fromarray(np.clip(light(pen) * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA").save(path, optimize=True)
        print(path.name, hashlib.sha256(path.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
