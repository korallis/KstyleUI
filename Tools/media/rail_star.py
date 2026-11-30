"""Render the crest rail's ready starburst and gold hairline in Blender: Media/Textures/Medallions/Auras/RailStar.png and
Media/Textures/Medallions/Auras/RailHairline.png.

When a rail medal's cooldown ends (railStar in Core/Tokens.lua, docs/medallions-effects.md#crest-rail), the medal flashes a
gold starburst once: a white-hot core, eight thin rays shooting out from the edge of the medal's icon and never across it
(the four upright and level ones longer than the diagonals) and a gold ring pushing out from that edge to 1.82 times its
radius, snapping in over the first twelfth and fading fast, then softly, to nothing on the last frame. The rail draws the
cell 1.8 times the medal across, so the icon's edge (the icon is 0.74 of the medal across) sits at 0.41 of the cell's radius,
and nothing past 0.9 of the cell's radius is drawn strongly enough to count as content: the flash then stays inside the
crest's own room on every screen the reach tests check (Tools/regression/ranged_reach.lua). Blender (EEVEE,
orthographic, black world, emission only) renders 16 frames of one flash, played once over 0.5 s; the bake adds a soft
glow, box-filters each frame to a 128 px cell and writes a 4x4 sheet for ADD blending whose colour is the light's own
(gold rays and ring, white core) and whose alpha is its strength, so the rail tints it white.

The hairline is one still: a thin gold line on the medal's outer edge (95% of the cell's radius, the rail drawing it the
medal's own size), white so the rail tints it gilt, its alpha the line.

    python3 Tools/media/rail_star.py [--blender PATH] [--work DIR] [--star PATH] [--hairline PATH]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import sys

FRAMES, COLUMNS, CELL, RENDER = 16, 4, 128, 256
RIM = 0.74 / 1.8
REACH, SPOKES, PEAK = 0.82, 8, 0.08
RAY, LONG, SHORT = (1.0, 0.8, 0.42), (0.18, 0.38), 0.6
GOLD, WIDTH = (1.0, 0.76, 0.34), 0.022
HAIR, HAIR_WIDTH, HAIR_RENDER = 0.95, 0.022, 512


def ease_out(p):
    return 1 - (1 - p) ** 3


def envelope(p):
    # Snaps in by PEAK, then falls fast-then-soft to zero at the last frame.
    if p < PEAK:
        return p / PEAK
    return (1 - (p - PEAK) / (1 - PEAK)) ** 2


def setup(size):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x = s.render.resolution_y = size
    s.render.film_transparent = False
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("black")
    s.world.color = (0, 0, 0)
    s.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.0
    cam.location = (0, 0, 5)
    s.collection.objects.link(cam)
    s.camera = cam
    return s


class Graph:
    def __init__(self, name):
        import bpy

        self.m = bpy.data.materials.new(name)
        self.nodes, self.links = self.m.node_tree.nodes, self.m.node_tree.links
        self.nodes.clear()
        geo, sep = self.nodes.new("ShaderNodeNewGeometry"), self.nodes.new("ShaderNodeSeparateXYZ")
        self.links.new(geo.outputs["Position"], sep.inputs[0])
        x, y = sep.outputs["X"], sep.outputs["Y"]
        self.r = self.op("SQRT", self.op("ADD", self.op("MULTIPLY", x, x), self.op("MULTIPLY", y, y)))
        self.a = self.op("ARCTAN2", y, x)

    def feed(self, socket, value):
        if isinstance(value, (int, float)):
            socket.default_value = value
        else:
            self.links.new(value, socket)

    def op(self, kind, a, b=0.0):
        n = self.nodes.new("ShaderNodeMath")
        n.operation = kind
        self.feed(n.inputs[0], a)
        self.feed(n.inputs[1], b)
        return n.outputs[0]

    def value(self, name):
        n = self.nodes.new("ShaderNodeValue")
        n.name = name
        return n.outputs[0]

    def gauss(self, x, centre, width):
        d = self.op("DIVIDE", self.op("SUBTRACT", x, centre), width)
        return self.op("EXPONENT", self.op("MULTIPLY", self.op("MULTIPLY", d, d), -1.0))

    def emit(self, parts):
        # parts: (colour, strength socket); the emission colour is their sum.
        channels = []
        for c in range(3):
            total = 0.0
            for colour, strength in parts:
                term = self.op("MULTIPLY", strength, colour[c])
                total = term if total == 0.0 else self.op("ADD", total, term)
            channels.append(total)
        rgb = self.nodes.new("ShaderNodeCombineXYZ")
        for c in range(3):
            self.feed(rgb.inputs[c], channels[c])
        emit, sink = self.nodes.new("ShaderNodeEmission"), self.nodes.new("ShaderNodeOutputMaterial")
        self.links.new(rgb.outputs[0], emit.inputs["Color"])
        emit.inputs["Strength"].default_value = 1.0
        self.links.new(emit.outputs[0], sink.inputs[0])

    def plane(self):
        import bpy

        bpy.ops.mesh.primitive_plane_add(size=2.0)
        bpy.context.object.data.materials.append(self.m)


def star(out):
    import bpy

    s = setup(RENDER)
    g = Graph("star")
    r, a, op = g.r, g.a, g.op
    ring_r, ray_len, turn = g.value("ring"), g.value("length"), g.value("turn")
    ray_on, ring_on, core_on = g.value("rays"), g.value("ringOn"), g.value("core")

    outside = op("MAXIMUM", op("SUBTRACT", r, RIM), 0.0)
    spin = op("ADD", a, turn)
    narrow = op("POWER", op("ABSOLUTE", op("COSINE", op("MULTIPLY", spin, SPOKES / 2))), 60.0)
    upright = op("POWER", op("ABSOLUTE", op("COSINE", op("MULTIPLY", spin, SPOKES / 4))), 8.0)
    length = op("MULTIPLY", ray_len, op("ADD", SHORT, op("MULTIPLY", upright, 1 - SHORT)))
    fall = op("DIVIDE", outside, length)
    rays = op("MULTIPLY", narrow, op("EXPONENT", op("MULTIPLY", op("MULTIPLY", fall, fall), -1.0)))
    rays = op("MULTIPLY", rays, op("MINIMUM", op("MAXIMUM", op("DIVIDE", op("SUBTRACT", r, RIM * 0.85), RIM * 0.15), 0.0), 1.0))
    ring = g.gauss(r, ring_r, WIDTH)
    core = g.gauss(r, 0.0, RIM * 0.8)
    edge = op("MINIMUM", op("MAXIMUM", op("DIVIDE", op("SUBTRACT", 1.0, r), 0.2), 0.0), 1.0)
    g.emit([
        (RAY, op("MULTIPLY", op("MULTIPLY", rays, ray_on), edge)),
        (GOLD, op("MULTIPLY", op("MULTIPLY", ring, ring_on), edge)),
        ((1.0, 1.0, 1.0), op("MULTIPLY", core, core_on)),
    ])
    g.plane()
    nodes = g.m.node_tree.nodes
    for f in range(FRAMES):
        p = (f + 0.5) / FRAMES
        e = envelope(p)
        nodes["ring"].outputs[0].default_value = RIM * (1 + REACH * ease_out(p))
        nodes["length"].outputs[0].default_value = LONG[0] + (LONG[1] - LONG[0]) * ease_out(p)
        nodes["turn"].outputs[0].default_value = math.radians(6) * p
        nodes["rays"].outputs[0].default_value = 1.5 * e
        nodes["ringOn"].outputs[0].default_value = 1.2 * e
        nodes["core"].outputs[0].default_value = 0.8 * e * e
        s.render.filepath = f"{out}/star{f:02d}.png"
        bpy.ops.render.render(write_still=True)


def hairline(out):
    import bpy

    s = setup(HAIR_RENDER)
    g = Graph("hairline")
    g.emit([((1.0, 1.0, 1.0), g.gauss(g.r, HAIR, HAIR_WIDTH))])
    g.plane()
    s.render.filepath = f"{out}/hairline.png"
    bpy.ops.render.render(write_still=True)


def linear(x):
    import numpy as np

    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)


def encode(x):
    import numpy as np

    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.clip(x, 0, None) ** (1 / 2.4) - 0.055)


def bake_star(work, out):
    import numpy as np
    from PIL import Image, ImageFilter

    rows = FRAMES // COLUMNS
    sheet = np.zeros((CELL * rows, CELL * COLUMNS, 3))
    for f in range(FRAMES):
        lin = linear(np.asarray(Image.open(f"{work}/star{f:02d}.png").convert("RGB"), np.float64) / 255)
        wide = np.stack([
            np.asarray(Image.fromarray(np.uint8(np.clip(lin[..., c], 0, 1) * 255)).filter(ImageFilter.GaussianBlur(RENDER / 48)), np.float64) / 255
            for c in range(3)
        ], -1)
        lit = np.clip(lin + 0.6 * wide, 0, 1)
        small = np.stack([
            np.asarray(Image.fromarray(np.float32(lit[..., c]), "F").resize((CELL, CELL), Image.BOX), np.float64)
            for c in range(3)
        ], -1)
        y, x = divmod(f, COLUMNS)
        sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = np.clip(small, 0, 1)
    strength = sheet.max(-1)
    hue = np.where(strength[..., None] > 0, sheet / np.maximum(strength, 1e-6)[..., None], 0)
    rgba = np.zeros(strength.shape + (4,), np.uint8)
    rgba[..., :3] = np.round(np.clip(encode(hue), 0, 1) * 255)
    rgba[..., 3] = np.round(np.clip(encode(strength), 0, 1) * 255)
    rgba[rgba[..., 3] == 0, :3] = 0
    Image.fromarray(rgba, "RGBA").save(out, optimize=True)


def bake_hairline(work, out):
    import numpy as np
    from PIL import Image

    lin = linear(np.asarray(Image.open(f"{work}/hairline.png").convert("L"), np.float64) / 255)
    small = np.asarray(Image.fromarray(np.float32(lin), "F").resize((CELL, CELL), Image.BOX), np.float64)
    alpha = np.round(np.clip(encode(np.clip(small, 0, 1)), 0, 1) * 255).astype(np.uint8)
    rgba = np.zeros(alpha.shape + (4,), np.uint8)
    rgba[..., :3] = np.where(alpha[..., None] > 0, 255, 0)
    rgba[..., 3] = alpha
    Image.fromarray(rgba, "RGBA").save(out, optimize=True)


def main():
    import argparse
    import os
    import shutil
    import subprocess
    import tempfile
    from pathlib import Path

    root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--work", type=Path, help="keep the renders here")
    parser.add_argument("--star", type=Path, default=root / "Media/Textures/Medallions/Auras/RailStar.png")
    parser.add_argument("--hairline", type=Path, default=root / "Media/Textures/Medallions/Auras/RailHairline.png")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    work = args.work or Path(tempfile.mkdtemp(prefix="rail-star-"))
    work.mkdir(parents=True, exist_ok=True)
    for part in ("star", "hairline"):
        subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", part, str(work)], check=True)
    bake_star(work, args.star)
    bake_hairline(work, args.hairline)
    print(args.star)
    print(args.hairline)


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] in (["star"], ["hairline"]):
        part, out = sys.argv[sys.argv.index("--") + 1:][:2]
        (star if part == "star" else hairline)(out)
    else:
        main()
