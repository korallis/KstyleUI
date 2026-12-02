"""Render the cooldown tray's end cap in Blender and bake it into Media/Textures/Medallions/Tray/Cap.png.

The cap stands at each end of the utility cooldown row's optional tray (KstyleUI_Cooldowns): the Shield Warden, a
sentinel in plate behind a planted kite shield, a flat-topped barrel helm above it and one wing of five blade feathers
fanned up and outward behind the shoulder, on a low plinth whose inner end runs under the tray. It is a winged guardian
that is a knight, not an animal, in dark steel with pale edge catch-lights; gilt is kept to the shield's rim and boss,
the helm's brow, nasal (a T) and fin, a collar and a rule on the plinth. The feathers repeat the blade of the hub's wing.
It is modelled facing right, for the left end; the right end draws the same file mirrored, so both are lit from the
screen's centre.

The cap is drawn on a square 76-unit quad anchored by its bottom edge. The figure, its outline included, fills the
quad's width and its lower 68 units (rows 27 to 253 of 256): the top 27 rows are clear and 2 texels are kept clear at the
other three edges.

Blender (Cycles on the CPU, 128 samples with an adaptive threshold of 0.02, denoised, transparent film, Standard view,
8-bit RGBA) renders the scene at 1024 px with an orthographic camera along +Y; nothing is sculpted or downloaded, every
part is a primitive or a shape from a few points. The materials are metallic: plate is the steelDim colour of
Core/Tokens.lua at 0.6 of its linear value (roughness 0.44), dark steel the same at 0.25 (0.40), gilt the gilt colour
(0.32); the eye slit is near black. A cool grey world at 0.16 and three tracked area lights (a warm key from the front
right, a strong cool rim from behind on the left that makes the edge catch-lights, and a soft fill) light it. The bake
reduces it with premultiplied alpha and Lanczos in linear light to 256 px, cuts alpha below 6/255 (Lanczos rings), adds a dark outline 3
texels wide (one root unit) in the medOutline colour just outside the silhouette, so the edge is drawn at the shipped
size, and stores straight alpha with RGB zero where alpha is zero. It is drawn BLEND, untinted.

The seed is fixed, but a multithreaded CPU render is not byte-identical every time: a re-bake can differ by 1/255 in a
few texels. Media/PROVENANCE.md records the committed file's SHA-256.

    python3 Tools/media/tray_cap.py [--blender PATH] [--work DIR] [--out DIR]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RENDER, SIZE, SAMPLES = 1024, 256, 128
# The outline's width in texels at SIZE: one root unit on the 76-unit quad.
OUTLINE = 3
# The camera's width in scene units and its centre, so the figure lands inside the quad's lower 68 units with the margins.
ORTHO, CAMERA_X, CAMERA_Z = 2.0215, 0.0846, -0.0494
# The plinth's lower course: its centre and half-length along x, before the plinth turns.
PLINTH = (0.09, 0.91)
# The full-size render's name, apart from the shipped Cap.png so neither overwrites the other when --work and --out meet.
RENDERED = "CapRender.png"
# Alpha below this is cut before the outline grows the silhouette: Lanczos rings up to 4/255 beyond a hard edge.
CUT = 6 / 255
# Plate and dark steel as fractions of steelDim's linear value.
PLATE, DARK = 0.6, 0.25


def palette(root=ROOT):
    """The colours the cap is made of, as hex strings read from Core/Tokens.lua's COLORS block."""
    text = (root / "Core" / "Tokens.lua").read_text(encoding="ascii")
    start = text.index("local COLORS = {")
    block = text[start: text.index("\n}", start)]
    found = dict(re.findall(r'\t(\w+) = \{ "([0-9a-fA-F]{6})", [0-9.]+ \}', block))
    return {name: found[name] for name in ("steelDim", "gilt", "medOutline")}


def linear(hexa):
    c = [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def scene(out, steel_hex, gilt_hex):
    import bmesh
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = SAMPLES
    s.cycles.use_adaptive_sampling = True
    s.cycles.adaptive_threshold = 0.02
    s.cycles.use_denoising = True
    s.cycles.seed = 0
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = RENDER
    s.render.resolution_percentage = 100
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.render.image_settings.color_depth = "8"
    s.view_settings.view_transform = "Standard"

    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", ORTHO
    cam.location = (CAMERA_X, -6, CAMERA_Z)
    cam.rotation_euler = (math.radians(90), 0, 0)
    s.collection.objects.link(cam)
    s.camera = cam

    def metal(name, base, rough):
        m = bpy.data.materials.new(name)
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = base + (1,)
        p.inputs["Metallic"].default_value = 1.0
        p.inputs["Roughness"].default_value = rough
        return m

    steel_linear = linear(steel_hex)
    plate = metal("plate", tuple(v * PLATE for v in steel_linear), 0.44)
    steel = metal("steel", tuple(v * DARK for v in steel_linear), 0.40)
    gilt = metal("gilt", linear(gilt_hex), 0.32)
    dark = bpy.data.materials.new("dark")
    dark.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.002, 0.002, 0.003, 1)
    dark.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0

    def empty(name, parent=None):
        ob = bpy.data.objects.new(name, None)
        s.collection.objects.link(ob)
        ob.parent = parent
        return ob

    figure = empty("figure")
    aim = empty("aim")

    def finish(ob, mat, bevel=0.014, parent=figure):
        ob.data.materials.append(mat)
        if bevel:
            b = ob.modifiers.new("bevel", "BEVEL")
            b.width, b.segments, b.limit_method = bevel, 2, "ANGLE"
        ob.parent = parent
        return ob

    def box(loc, scale, mat, rot=(0, 0, 0), bevel=0.014, parent=figure, top=None):
        bpy.ops.mesh.primitive_cube_add(size=2, location=loc, rotation=rot)
        ob = bpy.context.object
        ob.scale = scale
        if top:
            # Narrow the top face, for a torso that tapers or a fin that leans back.
            bm = bmesh.new()
            bm.from_mesh(ob.data)
            for v in bm.verts:
                if v.co.z > 0:
                    v.co.x *= top[0]
                    v.co.y *= top[1]
            bm.to_mesh(ob.data)
            bm.free()
        bpy.ops.object.transform_apply(scale=True)
        return finish(ob, mat, bevel, parent)

    def prism(name, outline, thick, mat, ridge=None, bevel=0.006, parent=figure):
        """A flat plate in the local XZ plane from an outline, its front raised to a ridge point when given."""
        n = len(outline)
        t = thick / 2
        verts = [(x, -t, z) for x, z in outline] + [(x, t, z) for x, z in outline]
        # Every face is wound outward: each shared edge runs one way in one face and the other way in its neighbour,
        # so the bevel sees a consistent solid. The outlines run clockwise as the camera sees them.
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        faces.append(tuple(range(n, 2 * n)))
        if ridge:
            verts.append((ridge[0], -t - ridge[2], ridge[1]))
            faces += [((i + 1) % n, i, 2 * n) for i in range(n)]
        else:
            faces.append(tuple(range(n - 1, -1, -1)))
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts, [], faces)
        mesh.update()
        ob = bpy.data.objects.new(name, mesh)
        s.collection.objects.link(ob)
        return finish(ob, mat, bevel, parent)

    # Plinth: two courses with a gilt rule on the front; its inner (right) end runs under the tray and its lower course
    # runs out under the wing's tips, so the figure fills the quad's width.
    plinth = empty("plinth")
    box((PLINTH[0], 0, -0.91), (PLINTH[1], 0.30, 0.09), steel, parent=plinth)
    box((0.16, 0, -0.775), (0.58, 0.24, 0.05), plate, parent=plinth, top=(0.94, 0.9))
    box((PLINTH[0], -0.305, -0.83), (PLINTH[1], 0.006, 0.012), gilt, bevel=0, parent=plinth)

    # Wing: five blade feathers, each a long kite with a ridge, fanned up and outward from behind the shoulder.
    root = (0.02, 0.22, -0.02)
    for i, (angle, length) in enumerate(((30, 0.83), (46, 0.95), (62, 1.00), (78, 0.97), (95, 0.86))):
        w = 0.115
        k = 0.26 * length
        ob = prism("feather%d" % i, [(0, 0), (-w, k), (0, length), (w, k * 0.8)], 0.03, plate, ridge=(0, k, 0.035))
        ob.location = (root[0], root[1] + 0.04 * i, root[2] - 0.035 * i)
        ob.rotation_euler = (0, -math.radians(angle), 0)

    # Body: a torso narrowing to the top, a gorget, and a pauldron over a gilt collar.
    box((0.20, 0.06, -0.38), (0.24, 0.17, 0.36), steel, top=(0.82, 0.9))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.2, segments=24, ring_count=12, location=(-0.02, -0.02, 0.02))
    pauldron = bpy.context.object
    pauldron.scale = (1.0, 0.9, 0.75)
    bpy.ops.object.shade_smooth()
    finish(pauldron, plate, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.19, minor_radius=0.018, major_segments=32, minor_segments=8,
                                     location=(-0.02, -0.02, -0.06))
    finish(bpy.context.object, gilt, 0)
    bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=0.2, radius2=0.15, depth=0.1, location=(0.24, 0, 0.06))
    finish(bpy.context.object, steel, 0.006)

    # Helm: a flat-topped barrel helm under a low cap, a dark eye slit, a gilt brow bar with the nasal hanging from it
    # (a T, not a cross) and a gilt fin on top.
    helm = empty("helm", figure)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.175, depth=0.36, location=(0, 0, 0))
    finish(bpy.context.object, plate, 0.012, helm)
    bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=0.175, radius2=0.09, depth=0.07, location=(0, 0, 0.215))
    finish(bpy.context.object, steel, 0.006, helm)
    box((0.0, -0.165, 0.045), (0.14, 0.02, 0.022), dark, bevel=0, parent=helm)
    box((0.0, -0.178, 0.085), (0.15, 0.012, 0.016), gilt, bevel=0.003, parent=helm)
    box((0.0, -0.178, -0.035), (0.017, 0.012, 0.12), gilt, bevel=0.003, parent=helm)
    box((0.0, 0.02, 0.27), (0.018, 0.17, 0.045), gilt, bevel=0.004, parent=helm, top=(1, 0.75))
    helm.location = (0.24, 0, 0.30)
    helm.rotation_euler = (0, 0, math.radians(8))

    # Shield: a kite planted point-down on the plinth, over a gilt copy as its rim, with a gilt boss.
    shield = empty("shield", figure)
    kite = [(0, -0.50), (-0.21, -0.12), (-0.25, 0.30), (-0.12, 0.38), (0, 0.34), (0.12, 0.38), (0.25, 0.30), (0.21, -0.12)]
    prism("rim", [(x * 1.09, z * 1.07) for x, z in kite], 0.03, gilt, parent=shield)
    prism("face", kite, 0.05, plate, ridge=(0, 0.05, 0.05), bevel=0.004, parent=shield)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, segments=16, ring_count=8, location=(0, -0.075, 0.06))
    boss = bpy.context.object
    boss.scale = (1, 0.6, 1)
    bpy.ops.object.shade_smooth()
    finish(boss, gilt, 0, shield)
    shield.location = (0.44, -0.22, -0.22)
    shield.rotation_euler = (math.radians(-6), 0, math.radians(-12))

    figure.rotation_euler = (0, 0, math.radians(-26))
    figure.location = (-0.06, 0, 0)
    plinth.rotation_euler = (0, 0, math.radians(-10))

    world = bpy.data.worlds.new("sky")
    s.world = world
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.62, 0.75, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.16

    def light(name, loc, energy, color, size):
        lamp = bpy.data.lights.new(name, "AREA")
        lamp.energy, lamp.color, lamp.size = energy, color, size
        ob = bpy.data.objects.new(name, lamp)
        ob.location = loc
        s.collection.objects.link(ob)
        c = ob.constraints.new("TRACK_TO")
        c.target = aim
        c.track_axis, c.up_axis = "TRACK_NEGATIVE_Z", "UP_Y"

    light("key", (2.2, -3.4, 2.4), 300, (1.0, 0.94, 0.84), 2.4)
    light("rim", (-2.6, 2.4, 2.2), 1500, (0.66, 0.78, 1.0), 2.0)
    light("fill", (-1.8, -3.0, 0.2), 70, (0.8, 0.86, 1.0), 3.0)

    s.render.filepath = str(Path(out) / RENDERED)
    bpy.ops.render.render(write_still=True)


def bake(work, out, outline_hex):
    import numpy as np
    from PIL import Image, ImageFilter

    def to_linear(v):
        return np.where(v > 0.04045, ((v + 0.055) / 1.055) ** 2.4, v / 12.92)

    def to_display(v):
        return np.where(v > 0.0031308, 1.055 * np.power(np.maximum(v, 0), 1 / 2.4) - 0.055, v * 12.92)

    def shrink(channel):
        image = Image.fromarray(channel.astype(np.float32), "F").resize((SIZE, SIZE), Image.LANCZOS)
        return np.asarray(image, np.float64)

    with Image.open(Path(work) / RENDERED) as image:
        src = np.asarray(image.convert("RGBA"), np.float64) / 255
    # Premultiplied, in linear light, so the soft edges carry no dark or light fringe.
    alpha = src[..., 3]
    premultiplied = [shrink(to_linear(src[..., i]) * alpha) for i in range(3)]
    alpha = np.clip(shrink(alpha), 0, 1)
    alpha[alpha < CUT] = 0
    colour = np.zeros((SIZE, SIZE, 3))
    lit = alpha > 0
    for i in range(3):
        colour[..., i][lit] = np.clip(premultiplied[i][lit] / alpha[lit], 0, 1)

    # The outline: the silhouette grown by OUTLINE texels, under the figure, in medOutline.
    halo = Image.fromarray(np.round(alpha * 255).astype(np.uint8), "L").filter(ImageFilter.MaxFilter(2 * OUTLINE + 1))
    halo = np.asarray(halo, np.float64) / 255
    edge = np.array(linear(outline_hex))
    total = alpha + halo * (1 - alpha)
    rgb = np.zeros((SIZE, SIZE, 3))
    shown = total > 0
    for i in range(3):
        mixed = colour[..., i] * alpha + edge[i] * halo * (1 - alpha)
        rgb[..., i][shown] = mixed[shown] / total[shown]
    pixels = np.zeros((SIZE, SIZE, 4), np.uint8)
    pixels[..., :3] = np.round(np.clip(to_display(rgb), 0, 1) * 255)
    pixels[..., 3] = np.round(np.clip(total, 0, 1) * 255)
    pixels[pixels[..., 3] == 0, :3] = 0
    target = Path(out) / "Tray" / "Cap.png"
    Image.fromarray(pixels, "RGBA").save(target, optimize=True)
    return target


def main():
    import argparse
    import contextlib
    import importlib.util
    import os
    import shutil
    import subprocess
    import tempfile

    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--work", type=Path, help="keep the full-size render here")
    parser.add_argument("--out", type=Path, default=ROOT / "Media/Textures/Medallions", help="writes Tray/Cap.png here")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    # The bake needs NumPy and Pillow; find out before Blender spends a minute rendering.
    missing = [module for module in ("numpy", "PIL") if importlib.util.find_spec(module) is None]
    if missing:
        parser.error("the bake needs " + " and ".join(missing) + " in this Python")
    colours = palette()
    (args.out / "Tray").mkdir(parents=True, exist_ok=True)
    # The full-size render stays only where --work names; otherwise it goes with its temporary folder, bake or fail.
    with contextlib.nullcontext(args.work) if args.work else tempfile.TemporaryDirectory(prefix="tray-cap-") as temporary:
        work = Path(temporary)
        work.mkdir(parents=True, exist_ok=True)
        subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", "render",
                        str(work), colours["steelDim"], colours["gilt"]], check=True, stdout=subprocess.DEVNULL)
        print(bake(work, args.out, colours["medOutline"]))


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["render"]:
        scene(*sys.argv[sys.argv.index("--") + 2:][:3])
    else:
        main()
