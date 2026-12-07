"""Render the unit frames' rank marks in Blender and bake them into Media/Textures/Medallions/Rank/.

A thin-line unit frame's portrait disc (KstyleUI_UnitFrames) wears a forged mark behind it when its unit is elite, rare
or a boss. Two collars, not creatures, sharing the blade of the tray cap's wing and the hub's wing:

- Elite.png, the Spur Collar: an open collar from 20 to 215 degrees clockwise of 12 o'clock, tapering to a point at each
  end, with three blade spurs rooted on the outer side at 50, 72 and 95 degrees and swept upward. Its open side faces
  the frame's lane, the health line and name that run left from a right-hand disc. The spurs stand above the level or
  health badge, which sits on the disc's rim at 135 degrees and draws over the mark (on the target, a circle whose
  radius is 0.29 of the half-size); the collar runs under it.
- Boss.png, the Crowned Collar: the collar closed into a ring, a crown of five blades across the top, the middle one
  longest, and two spurs a side swept upward. The spurs stand above the lane, so the box of the line and the name, 0.32
  of the half-size either side of the centre, is clear beyond the ring on both sides; the silhouette is its own mirror.
  The ring itself, with its outline, reaches 0.775 of the half-size, about 8.5 units past a 70-unit disc's edge, so a
  name drawn under the mark must end at least 9 units from the disc.

The mark is drawn on a square quad whose half-size is 1 here; the disc's edge is at 0.625 of it, so the quad is the disc
times 1.6. The collar runs from 0.66 to 0.74, nothing is drawn inside 0.60, and 2 texels are kept clear at every edge.

Blender (Cycles on the CPU, 128 samples with an adaptive threshold of 0.02, denoised, transparent film, Standard view,
8-bit RGBA) renders each mark at 1024 px with an orthographic camera looking down; nothing is sculpted or downloaded:
the collar is a tube swept along its arc and each blade a ridged kite on a curved spine, built from points. The material
is neutral metal, the steelLit colour of Core/Tokens.lua (metallic, roughness 0.38), so the unit frame's tint (gilt for
elite, steelLit for rare, giltLit for a boss) multiplies cleanly. A cool grey world and three tracked area lights (a
warm key from the upper left, toward the screen's centre from a right-hand disc, a cool rim from the lower right and a
soft fill from above) light it. The bake reduces each with premultiplied alpha and Lanczos in linear light to 256 px,
cuts alpha below 6/255 (Lanczos rings), adds a dark outline 3 texels wide in the medOutline colour just outside the
silhouette, so the edge is drawn at the shipped size and stays black under any tint, and stores straight alpha with RGB
zero where alpha is zero. They are drawn BLEND, tinted.

The seed is fixed, but a multithreaded CPU render is not byte-identical every time: a re-bake can differ by 1/255 in a
few texels. Media/PROVENANCE.md records the committed files' SHA-256.

    python3 Tools/media/rank_marks.py [--blender PATH] [--work DIR] [--out DIR] [--only Elite|Boss]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RENDER, SIZE, SAMPLES = 1024, 256, 128
# The outline's width in texels at SIZE.
OUTLINE = 3
# Alpha below this is cut before the outline grows the silhouette: Lanczos rings up to 4/255 beyond a hard edge.
CUT = 6 / 255
# The collar's centre line, its radial half-width and its half-depth (a tube flattened to half its depth).
COLLAR, BAND, DEPTH = 0.70, 0.04, 0.02
# The Elite collar's span, clockwise of 12 o'clock, and how far each end tapers to its point.
SPAN, TAPER = (20, 215), 25
# Blades as (root angle clockwise of 12 o'clock, length, how far the heading leads the root angle toward 12 o'clock,
# bend toward 12 o'clock along the length), all in degrees but the length. Roots sit on the collar's centre line.
SPURS = ((50, 0.32, 8, 24), (72, 0.27, 10, 22), (95, 0.22, 12, 20))
CROWN = ((-30, 0.14, 0, 0), (-15, 0.19, 0, 0), (0, 0.25, 0, 0), (15, 0.19, 0, 0), (30, 0.14, 0, 0))
RAISED = ((47, 0.25, 4, 26), (60, 0.21, 4, 24))
# Each blade's widest half-width as a share of its length (and its floor), where along it the width peaks, and the
# ridge's height over the widest half-width.
WIDTH, WIDEST, FLOOR, RIDGE = 0.21, 0.26, 0.04, 0.55
NAMES = ("Elite", "Boss")
RENDERED = "{}Render.png"


def palette(root=ROOT):
    """The colours the marks are made of, as hex strings read from Core/Tokens.lua's COLORS block."""
    text = (root / "Core" / "Tokens.lua").read_text(encoding="ascii")
    start = text.index("local COLORS = {")
    block = text[start: text.index("\n}", start)]
    found = dict(re.findall(r'\t(\w+) = \{ "([0-9a-fA-F]{6})", [0-9.]+ \}', block))
    return {name: found[name] for name in ("steelLit", "medOutline")}


def linear(hexa):
    c = [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def at(angle, radius):
    """A point at an angle clockwise of 12 o'clock, with y up."""
    a = math.radians(angle)
    return radius * math.sin(a), radius * math.cos(a)


def collar(start, end, closed):
    """The collar as a tube swept along its arc: vertices and faces. An open collar tapers to a point at each end."""
    ring = 16
    steps = 180 if closed else max(2, round((end - start) / 2))
    verts, faces = [], []
    count = steps if closed else steps + 1
    for i in range(count):
        angle = start + (end - start) * i / steps
        share = 1.0
        if not closed:
            share = min(1.0, (angle - start) / TAPER, (end - angle) / TAPER)
            share = max(share, 0.0) ** 0.8
        cx, cy = at(angle, 1.0)
        for j in range(ring):
            t = 2 * math.pi * j / ring
            r = COLLAR + BAND * share * math.cos(t)
            verts.append((cx * r, cy * r, DEPTH * share * math.sin(t)))
    for i in range(count if closed else count - 1):
        a, b = i * ring, ((i + 1) % count) * ring
        for j in range(ring):
            k = (j + 1) % ring
            faces.append((a + j, b + j, b + k, a + k))
    return verts, faces


def blade(root, length, lead, bend, mirror=False):
    """A ridged kite on a curved spine rooted on the collar: vertices and faces, its ridge toward the camera."""
    steps = 28
    heading = root - lead
    x, y = at(root, COLLAR)
    widest = max(WIDTH * length, FLOOR)
    spine = []
    for i in range(steps + 1):
        s = i / steps
        h = math.radians(heading - bend * s)
        w = widest * (s / WIDEST if s < WIDEST else ((1 - s) / (1 - WIDEST)) ** 0.85)
        spine.append((x, y, h, w))
        x += length / steps * math.sin(h)
        y += length / steps * math.cos(h)
    verts, faces = [], []
    floor = -DEPTH * 0.6
    for x, y, h, w in spine:
        # Left and right of the spine (looking out along it), the ridge raised over it, and the two floor corners.
        nx, ny = -math.cos(h), math.sin(h)
        verts += [(x + nx * w, y + ny * w, 0.0), (x, y, RIDGE * w + DEPTH * 0.4), (x - nx * w, y - ny * w, 0.0),
                  (x + nx * w, y + ny * w, floor), (x - nx * w, y - ny * w, floor)]
    for i in range(steps):
        a, b = 5 * i, 5 * (i + 1)
        faces += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2),
                  (a + 3, b + 3, b, a), (a + 2, b + 2, b + 4, a + 4), (a + 4, b + 4, b + 3, a + 3)]
    if mirror:
        verts = [(-vx, vy, vz) for vx, vy, vz in verts]
        faces = [tuple(reversed(f)) for f in faces]
    return verts, faces


def parts(name):
    """Every piece of a mark, as (vertices, faces, smooth)."""
    if name == "Elite":
        pieces = [collar(SPAN[0], SPAN[1], False) + (True,)]
        pieces += [blade(*spur) + (False,) for spur in SPURS]
        return pieces
    pieces = [collar(0, 360, True) + (True,)]
    pieces += [blade(*tip) + (False,) for tip in CROWN]
    for spur in RAISED:
        pieces.append(blade(*spur) + (False,))
        pieces.append(blade(*spur, mirror=True) + (False,))
    return pieces


def scene(name, out, steel_hex):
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
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.0
    cam.location = (0, 0, 6)
    s.collection.objects.link(cam)
    s.camera = cam

    steel = bpy.data.materials.new("steel")
    p = steel.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = linear(steel_hex) + (1,)
    p.inputs["Metallic"].default_value = 1.0
    p.inputs["Roughness"].default_value = 0.38

    for i, (verts, faces, smooth) in enumerate(parts(name)):
        mesh = bpy.data.meshes.new("part%d" % i)
        mesh.from_pydata(verts, [], faces)
        mesh.update()
        if smooth:
            for poly in mesh.polygons:
                poly.use_smooth = True
        ob = bpy.data.objects.new("part%d" % i, mesh)
        ob.data.materials.append(steel)
        s.collection.objects.link(ob)

    aim = bpy.data.objects.new("aim", None)
    s.collection.objects.link(aim)
    world = bpy.data.worlds.new("sky")
    s.world = world
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.62, 0.75, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.16

    def light(label, loc, energy, color, size):
        lamp = bpy.data.lights.new(label, "AREA")
        lamp.energy, lamp.color, lamp.size = energy, color, size
        ob = bpy.data.objects.new(label, lamp)
        ob.location = loc
        s.collection.objects.link(ob)
        c = ob.constraints.new("TRACK_TO")
        c.target = aim
        c.track_axis, c.up_axis = "TRACK_NEGATIVE_Z", "UP_Y"

    light("key", (-2.4, 2.2, 3.4), 300, (1.0, 0.94, 0.84), 2.4)
    light("rim", (2.6, -2.4, 1.4), 900, (0.66, 0.78, 1.0), 2.0)
    light("fill", (0.0, 0.0, 5.0), 120, (0.8, 0.86, 1.0), 4.0)

    s.render.filepath = str(Path(out) / RENDERED.format(name))
    bpy.ops.render.render(write_still=True)


def bake(work, out, name, outline_hex):
    import numpy as np
    from PIL import Image, ImageFilter

    def to_linear(v):
        return np.where(v > 0.04045, ((v + 0.055) / 1.055) ** 2.4, v / 12.92)

    def to_display(v):
        return np.where(v > 0.0031308, 1.055 * np.power(np.maximum(v, 0), 1 / 2.4) - 0.055, v * 12.92)

    def shrink(channel):
        image = Image.fromarray(channel.astype(np.float32), "F").resize((SIZE, SIZE), Image.LANCZOS)
        return np.asarray(image, np.float64)

    with Image.open(Path(work) / RENDERED.format(name)) as image:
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

    # The outline: the silhouette grown by OUTLINE texels, under the mark, in medOutline.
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
    target = Path(out) / "Rank" / (name + ".png")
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
    parser.add_argument("--work", type=Path, help="keep the full-size renders here")
    parser.add_argument("--out", type=Path, default=ROOT / "Media/Textures/Medallions", help="writes Rank/<Name>.png here")
    parser.add_argument("--only", choices=NAMES, action="append", help="bake only this mark (repeatable)")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    # The bake needs NumPy and Pillow; find out before Blender spends a minute rendering.
    missing = [module for module in ("numpy", "PIL") if importlib.util.find_spec(module) is None]
    if missing:
        parser.error("the bake needs " + " and ".join(missing) + " in this Python")
    colours = palette()
    (args.out / "Rank").mkdir(parents=True, exist_ok=True)
    # The full-size renders stay only where --work names; otherwise they go with their temporary folder, bake or fail.
    with contextlib.nullcontext(args.work) if args.work else tempfile.TemporaryDirectory(prefix="rank-marks-") as temporary:
        work = Path(temporary)
        work.mkdir(parents=True, exist_ok=True)
        for name in args.only or NAMES:
            subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--",
                            "render", name, str(work), colours["steelLit"]], check=True, stdout=subprocess.DEVNULL)
            print(bake(work, args.out, name, colours["medOutline"]))


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["render"]:
        scene(*sys.argv[sys.argv.index("--") + 2:][:3])
    else:
        main()
