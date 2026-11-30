"""Render the crest's glass bezel (KstyleUI_ActionBars/Slab.lua, BuildRing and BuildMoments) in Blender and bake it.

The bezel replaces the rune ring round the crest's opening for every class. Every texture is 256x256 across the hub's
150 units (75 units to an edge, as Ring256.png), so the bezel keeps the old ring's band, 59 to 75 units from the centre,
and nothing round it moves.

    Bezel.png        BLEND  dark smoked glass (#0b0c11) across the band, a faint sheen from the top, a soft highlight
                            at ten o'clock, a 1-unit black outline at both edges and a 0.6-unit pale catch-light just
                            inside the outer one; no ticks, so the turning ticks of BezelGlyphs never sit beside still ones
    BezelRim.png     ADD    two white hairlines, one unit wide, at 73.5 and 60.5 units: tinted by the class colour, the
                            rim that rests at 0.35 and flashes when a cast lands
    BezelGlyphs.png  ADD    the bezel's ticks, 48 fine (66 to 71 units) and 8 longer (63 to 72.5 units), as a white
                            mask with the hairlines at 0.6: the hub draws it in the class colour at 0.25 and turns it
                            as it turned the runes, and a class effect lights it where it lit the rune band's glyphs
    BezelWave.png    ADD    a white band on the bezel's outer hairline, 73.5 units, softening inward over about 3
                            units: the light that pushes out from the bezel as combat starts (grown to 1.6 times)

Blender (EEVEE, orthographic, black world, emission only) renders a flat plane whose emission is worked out per point
from its radius and angle, one render per layer at 1024 px (Bezel twice, once for its colour and once for its alpha).
The bake converts each render to linear light, box-filters it to 256 px and writes straight RGBA: the colour and alpha
for Bezel, white with the light as alpha for the ADD layers.

    python3 Tools/media/bezel.py [--blender PATH] [--work DIR] [--out DIR]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import sys

RENDER, SIZE, HALF = 1024, 256, 75.0
INNER, OUTER = 59.0, 75.0
LAYERS = ("color", "alpha", "rim", "glyphs", "wave")


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c]


def scene(out):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x = s.render.resolution_y = RENDER
    s.render.film_transparent = False
    s.render.image_settings.color_depth = "16"
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("black")
    s.world.color = (0, 0, 0)
    s.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2 * HALF
    cam.location = (0, 0, 50)
    s.collection.objects.link(cam)
    s.camera = cam
    bpy.ops.mesh.primitive_plane_add(size=2 * HALF)
    plane = bpy.context.object

    for layer in LAYERS:
        m = bpy.data.materials.new(layer)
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

        def ramp(v, a, b):
            # 0 below a, 1 above b, smooth between
            n = nodes.new("ShaderNodeMapRange")
            n.interpolation_type, n.clamp = "SMOOTHSTEP", True
            feed(n.inputs["Value"], v)
            n.inputs["From Min"].default_value, n.inputs["From Max"].default_value = a, b
            return n.outputs[0]

        def band(v, a, b, soft):
            return op("MULTIPLY", ramp(v, a - soft, a + soft), op("SUBTRACT", 1.0, ramp(v, b - soft, b + soft)))

        def gauss(v, c, w):
            d = op("DIVIDE", op("SUBTRACT", v, c), w)
            return op("EXPONENT", op("MULTIPLY", op("MULTIPLY", d, d), -0.5))

        def mix(*terms):
            acc = terms[0]
            for t in terms[1:]:
                acc = op("ADD", acc, t)
            return acc

        geo, sep = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeSeparateXYZ")
        links.new(geo.outputs["Position"], sep.inputs[0])
        x, y = sep.outputs["X"], sep.outputs["Y"]
        r = op("SQRT", op("ADD", op("MULTIPLY", x, x), op("MULTIPLY", y, y)))
        # turns from 12 o'clock, clockwise, in [0, 1)
        a = op("FRACT", op("ADD", op("DIVIDE", op("ARCTAN2", x, y), math.tau), 1.0))

        def ticks(count, half_width, r0, r1):
            # half_width in units at the band's middle; d is the distance to the nearest tick in turns
            d = op("ABSOLUTE", op("SUBTRACT", op("FRACT", op("ADD", op("MULTIPLY", a, count), 0.5)), 0.5))
            w = half_width * count / (math.tau * (r0 + r1) / 2)
            return op("MULTIPLY", op("SUBTRACT", 1.0, ramp(d, w * 0.6, w * 1.4)), band(r, r0, r1, 0.35))

        mark = op("MAXIMUM", ticks(48, 0.45, 66.0, 71.0), ticks(8, 0.7, 63.0, 72.5))
        hairlines = op("MAXIMUM", band(r, 73.0, 74.0, 0.3), band(r, 60.0, 61.0, 0.3))
        glass = band(r, INNER, OUTER, 0.4)
        if layer in ("color", "alpha"):
            outline = op("MAXIMUM", band(r, INNER - 0.4, INNER + 1.0, 0.3), band(r, OUTER - 1.0, OUTER + 0.4, 0.3))
        if layer == "color":
            rgb = []
            for i in range(3):
                base = lin("#0b0c11")[i]
                sheen = op("MULTIPLY", ramp(y, -20.0, OUTER), 0.05)
                spot = op("MULTIPLY", op("MULTIPLY", gauss(a, 0.885, 0.04), gauss(r, 68.0, 3.0)), 0.16)
                catch = op("MULTIPLY", band(r, 72.6, 73.2, 0.25), op("MULTIPLY_ADD", ramp(y, -OUTER, OUTER), 0.10, 0.04))
                lit = mix(base, sheen, spot, catch)
                rgb.append(op("MULTIPLY", lit, op("SUBTRACT", 1.0, outline)))
            comb = nodes.new("ShaderNodeCombineXYZ")
            for i in range(3):
                feed(comb.inputs[i], rgb[i])
            color, strength = comb.outputs[0], 1.0
        else:
            if layer == "alpha":
                light = op("MULTIPLY", glass, 0.96)
            elif layer == "rim":
                light = hairlines
            elif layer == "glyphs":
                light = op("MAXIMUM", mark, op("MULTIPLY", hairlines, 0.6))
            else:
                light = op("MULTIPLY", op("MAXIMUM", gauss(r, 73.5, 1.0), op("MULTIPLY", gauss(r, 73.5, 2.5), 0.4)), op("SUBTRACT", 1.0, ramp(r, OUTER - 0.5, OUTER)))
            color, strength = None, light
        emit, sink = nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeOutputMaterial")
        if color is not None:
            links.new(color, emit.inputs["Color"])
            emit.inputs["Strength"].default_value = strength
        else:
            emit.inputs["Color"].default_value = (1, 1, 1, 1)
            links.new(strength, emit.inputs["Strength"])
        links.new(emit.outputs[0], sink.inputs[0])
        plane.data.materials.clear()
        plane.data.materials.append(m)
        s.render.filepath = f"{out}/{layer}.png"
        bpy.ops.render.render(write_still=True)


def bake(work, out):
    import numpy as np
    from PIL import Image

    def read(layer):
        raw = np.asarray(Image.open(f"{work}/{layer}.png"), np.float64)
        raw = raw / (65535.0 if raw.max() > 255 else 255.0)
        raw = raw[..., :3] if raw.ndim == 3 else raw[..., None].repeat(3, -1)
        linear = np.where(raw <= 0.04045, raw / 12.92, ((raw + 0.055) / 1.055) ** 2.4)
        return np.stack([np.asarray(Image.fromarray(np.float32(linear[..., i]), "F").resize((SIZE, SIZE), Image.BOX), np.float64) for i in range(3)], -1)

    def encode(v):
        v = np.clip(v, 0, 1)
        return np.round(np.where(v <= 0.0031308, v * 12.92, 1.055 * v ** (1 / 2.4) - 0.055) * 255).astype(np.uint8)

    out.mkdir(parents=True, exist_ok=True)
    made = []
    alpha = np.clip(read("alpha")[..., 0], 0, 1)
    color = read("color")
    rgba = np.concatenate([encode(np.where(alpha[..., None] > 0, color, 0)), np.round(alpha * 255).astype(np.uint8)[..., None]], -1)
    Image.fromarray(rgba, "RGBA").save(out / "Bezel.png", optimize=True)
    made.append(out / "Bezel.png")
    for layer, name in (("rim", "BezelRim"), ("glyphs", "BezelGlyphs"), ("wave", "BezelWave")):
        light = encode(read(layer)[..., 0])
        rgba = np.zeros(light.shape + (4,), np.uint8)
        rgba[..., :3] = np.where(light[..., None] > 0, 255, 0)
        rgba[..., 3] = light
        Image.fromarray(rgba, "RGBA").save(out / f"{name}.png", optimize=True)
        made.append(out / f"{name}.png")
    return made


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
    parser.add_argument("--work", type=Path, help="keep the 1024 px renders here")
    parser.add_argument("--out", type=Path, default=root / "Media/Textures/Medallions/Bezel")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    work = args.work or Path(tempfile.mkdtemp(prefix="bezel-"))
    work.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.setdefault("BLENDER_USER_RESOURCES", str(work / "blender-user"))
    subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", "render", str(work)], check=True, env=env)
    for path in bake(work, args.out):
        print(path)


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["render"]:
        scene(sys.argv[sys.argv.index("--") + 2])
    else:
        main()
