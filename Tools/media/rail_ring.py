"""Render the crest rail's icon ring, Media/Textures/Medallions/Auras/RailRing.png, in Blender and bake it into a flipbook.

When the rail shows each medal's spell icon (railRing in Core/Tokens.lua, docs/medallions-effects.md#crest-rail), a ready
medal burns inside this ring instead of its sigil's aura, tinted in the rail's colour: a thin bright band lies on the medal's
metal rim at 62% of the cell's radius (the rail draws the cell 1.3 times the medal across), two brighter arcs run round it, and soft tongues of light lick outward from it, rising
and falling as they turn, so the icon in the centre stays clear and the ring reads as live fire, never as a frame.
Blender (EEVEE, orthographic, black world, emission only) renders 32 frames of one whole loop of a flat disc whose
emission is worked out per point from its radius and angle; every term turns a whole number of times per loop, so the
last frame meets the first. The bake adds a soft glow, box-filters each frame to a 128 px cell, fades 3 texels at each
cell edge and writes an 8x4 sheet for ADD blending (white, alpha is the light).

    python3 Tools/media/rail_ring.py [--blender PATH] [--work DIR] [--out PATH]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import sys

FRAMES, COLUMNS, CELL, RENDER = 32, 8, 128, 256
RING, BAND, INNER, REACH, LICK = 0.62, 0.016, 0.03, 0.04, 0.13


def scene(out):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x = s.render.resolution_y = RENDER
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

    m = bpy.data.materials.new("ring")
    nodes, links = m.node_tree.nodes, m.node_tree.links
    nodes.clear()

    def feed(socket, value):
        if isinstance(value, (int, float)):
            socket.default_value = value
        else:
            links.new(value, socket)

    def op(kind, a, b=0.0, c=None):
        n = nodes.new("ShaderNodeMath")
        n.operation = kind
        feed(n.inputs[0], a)
        feed(n.inputs[1], b)
        if c is not None:
            feed(n.inputs[2], c)
        return n.outputs[0]

    def wave(turns, angle, speed, phase, offset):
        # 0..1 wave of `turns` lobes round the ring, moving `speed` whole loops per cycle.
        x = op("ADD", op("MULTIPLY", angle, turns), op("MULTIPLY", phase, speed))
        return op("MULTIPLY_ADD", op("SINE", op("ADD", x, offset)), 0.5, 0.5)

    geo, sep = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeSeparateXYZ")
    links.new(geo.outputs["Position"], sep.inputs[0])
    x, y = sep.outputs["X"], sep.outputs["Y"]
    r = op("SQRT", op("ADD", op("MULTIPLY", x, x), op("MULTIPLY", y, y)))
    a = op("ARCTAN2", y, x)
    t = nodes.new("ShaderNodeValue")
    t.name = "phase"
    t = t.outputs[0]

    out_d = op("MAXIMUM", op("SUBTRACT", r, RING), 0.0)
    in_d = op("MAXIMUM", op("SUBTRACT", RING, r), 0.0)
    band = op("EXPONENT", op("MULTIPLY", op("POWER", op("DIVIDE", op("SUBTRACT", r, RING), BAND), 2.0), -1.0))
    arcs = op("POWER", wave(2, a, -1, t, 0.0), 4.0)
    band = op("MULTIPLY", band, op("MULTIPLY_ADD", arcs, 2.4, 0.6))
    inside = op("LESS_THAN", r, RING)
    inner = op("MULTIPLY", op("EXPONENT", op("MULTIPLY", op("DIVIDE", in_d, INNER), -1.0)), op("MULTIPLY", inside, 0.35))
    tongues = op("MULTIPLY", op("POWER", wave(7, a, -1, t, 0.0), 2.0), wave(4, a, 2, t, 1.3))
    reach = op("MULTIPLY_ADD", tongues, LICK, REACH)
    flame = op("POWER", op("MAXIMUM", op("SUBTRACT", 1.0, op("DIVIDE", out_d, reach)), 0.0), 2.0)
    flame = op("MULTIPLY", flame, op("MULTIPLY", op("MULTIPLY_ADD", tongues, 1.1, 0.2), op("SUBTRACT", 1.0, inside)))
    light = op("ADD", op("ADD", band, inner), flame)

    emit, sink = nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeOutputMaterial")
    links.new(light, emit.inputs["Strength"])
    links.new(emit.outputs[0], sink.inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=2.0)
    bpy.context.object.data.materials.append(m)
    phase = m.node_tree.nodes["phase"]
    for f in range(FRAMES):
        phase.outputs[0].default_value = 2 * math.pi * f / FRAMES
        s.render.filepath = f"{out}/frame{f:02d}.png"
        bpy.ops.render.render(write_still=True)


def bake(work, out):
    import numpy as np
    from PIL import Image, ImageFilter

    def linear(x):
        return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)

    fade = np.clip(np.minimum(np.arange(CELL), np.arange(CELL)[::-1]) / 3.0, 0, 1)
    window = fade[:, None] * fade[None, :]
    rows = FRAMES // COLUMNS
    sheet = np.zeros((CELL * rows, CELL * COLUMNS))
    for f in range(FRAMES):
        grey = Image.open(f"{work}/frame{f:02d}.png").convert("L")
        lin = linear(np.asarray(grey, np.float64) / 255)
        wide = np.asarray(Image.fromarray(np.uint8(np.clip(lin, 0, 1) * 255)).filter(ImageFilter.GaussianBlur(RENDER / 48)), np.float64) / 255
        lit = np.clip(lin + 0.7 * wide, 0, 1)
        small = np.asarray(Image.fromarray(np.float32(lit), "F").resize((CELL, CELL), Image.BOX), np.float64)
        y, x = divmod(f, COLUMNS)
        sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = np.clip(small, 0, 1) * window
    s = np.where(sheet <= 0.0031308, sheet * 12.92, 1.055 * sheet ** (1 / 2.4) - 0.055)
    alpha = np.round(np.clip(s, 0, 1) * 255).astype(np.uint8)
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
    parser.add_argument("--work", type=Path, help="keep the 256 px renders here")
    parser.add_argument("--out", type=Path, default=root / "Media/Textures/Medallions/Auras/RailRing.png")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    work = args.work or Path(tempfile.mkdtemp(prefix="rail-ring-"))
    work.mkdir(parents=True, exist_ok=True)
    subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", "render", str(work)], check=True)
    bake(work, args.out)
    print(args.out)


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["render"]:
        scene(sys.argv[sys.argv.index("--") + 2])
    else:
        main()
