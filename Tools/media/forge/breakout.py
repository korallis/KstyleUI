"""breakout.py: Blender 5.3, headless. Render the ranged crest's break-out pieces as thin geometry of light with EEVEE.

Each piece is built in hub units (the crest ring is 150 across) where KstyleUI_ActionBars/SlabRanged.lua seats it, and
an orthographic camera frames its square window, so a status bar over the picture fills along the band. Lines are
curves with a fine bevel, ice is faceted shards lit by their facing, and everything is emission on black: the light is
the picture. Tools/media/forge/breakouts.py runs this, adds the bloom, and reduces each frame to the game's texture; beside OUT.exr this
writes OUT.npy, the same linear frame as a numpy array.

    blender -b --factory-startup --python-exit-code 1 --python breakout.py -- PIECE OUT.exr [--px 512]

PIECE is one of the names in PIECES below.
"""
import argparse
import math
import random
import sys
import time

import bmesh
import bpy
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
ap = argparse.ArgumentParser()
ap.add_argument("piece")
ap.add_argument("out")
ap.add_argument("--px", type=int, default=512)
args = ap.parse_args(argv)

scene = bpy.context.scene
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = scene.render.resolution_y = args.px
scene.render.film_transparent = False
scene.render.image_settings.file_format = "OPEN_EXR"
scene.render.image_settings.color_mode = "RGB"
scene.render.image_settings.color_depth = "32"
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.eevee.taa_render_samples = 32
world = bpy.data.worlds.new("black")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0, 0, 0, 1)
scene.world = world


def polar(r, a):
    return r * math.cos(math.radians(a)), r * math.sin(math.radians(a))


def emission(name, strength, facing=0.0, soft=0.0):
    """White light in linear units (1.0 is the brightest the game shows; breakouts.py rolls brighter light off).
    soft > 0 fades a sphere from its middle to its silhouette by that power, so a mote is a soft point of light; facing > 0 lights a solid by how squarely each facet faces a key from the upper left, with bright
    edges, so a shard reads as cut ice rather than a flat cut-out."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (1, 1, 1, 1)
    nt.links.new(em.outputs[0], out.inputs[0])
    if soft > 0:
        lw = nt.nodes.new("ShaderNodeLayerWeight")
        lw.inputs["Blend"].default_value = 0.5
        inv = nt.nodes.new("ShaderNodeMath")
        inv.operation = "SUBTRACT"
        inv.inputs[0].default_value = 1.0
        nt.links.new(lw.outputs["Facing"], inv.inputs[1])
        pw = nt.nodes.new("ShaderNodeMath")
        pw.operation = "POWER"
        pw.inputs[1].default_value = soft
        nt.links.new(inv.outputs[0], pw.inputs[0])
        s = nt.nodes.new("ShaderNodeMath")
        s.operation = "MULTIPLY"
        s.inputs[1].default_value = strength
        nt.links.new(pw.outputs[0], s.inputs[0])
        nt.links.new(s.outputs[0], em.inputs["Strength"])
        return mat
    if facing <= 0:
        em.inputs["Strength"].default_value = strength
        return mat
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = (-0.55, 0.55, 0.63)
    nt.links.new(geo.outputs["Normal"], dot.inputs[0])
    key = nt.nodes.new("ShaderNodeMath")
    key.operation = "MULTIPLY_ADD"
    key.use_clamp = True
    key.inputs[1].default_value = 0.7
    key.inputs[2].default_value = 0.3
    nt.links.new(dot.outputs["Value"], key.inputs[0])
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.35
    rim = nt.nodes.new("ShaderNodeMath")
    rim.operation = "MULTIPLY_ADD"
    rim.inputs[1].default_value = facing
    nt.links.new(lw.outputs["Facing"], rim.inputs[0])
    nt.links.new(key.outputs[0], rim.inputs[2])
    s = nt.nodes.new("ShaderNodeMath")
    s.operation = "MULTIPLY"
    s.inputs[1].default_value = strength
    nt.links.new(rim.outputs[0], s.inputs[0])
    nt.links.new(s.outputs[0], em.inputs["Strength"])
    return mat


def curve(points, width, mat, taper=True, cyclic=False, z=0.0):
    """A tube of light through points (hub units), width across; taper narrows both ends to a point. Light is opaque to
    the camera, so a wide haze sits behind (z below 0) the fine line it surrounds."""
    data = bpy.data.curves.new("line", "CURVE")
    data.dimensions = "3D"
    data.bevel_depth = width / 2
    data.bevel_resolution = 3
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    n = len(points)
    for i, (x, y) in enumerate(points):
        spline.points[i].co = (x, y, 0, 1)
        if taper and not cyclic:
            t = i / (n - 1)
            spline.points[i].radius = max(0.05, min(1.0, math.sin(math.pi * t) * 1.6))
    spline.use_cyclic_u = cyclic
    ob = bpy.data.objects.new("line", data)
    ob.location.z = z
    data.materials.append(mat)
    scene.collection.objects.link(ob)
    return ob


def arc(r, a0, a1, width, mat, taper=True, wobble=None, z=0.0):
    steps = max(24, int(abs(a1 - a0) * 2))
    pts = []
    for i in range(steps + 1):
        t = i / steps
        rr = r + (wobble(t) if wobble else 0.0)
        pts.append(polar(rr, a0 + (a1 - a0) * t))
    return curve(pts, width, mat, taper, z=z)


def shard(x, y, angle, length, girth, mat, sides=6, lean=0.0):
    """A slim ice crystal: a hexagonal prism with a long point outward and a short one inward, along angle."""
    bm = bmesh.new()
    ring_a, ring_b = [], []
    for k in range(sides):
        a = 2 * math.pi * k / sides
        cy, cz = girth * math.cos(a), girth * math.sin(a)
        ring_a.append(bm.verts.new((0.18 * length, cy, cz)))
        ring_b.append(bm.verts.new((0.62 * length, cy * 0.8, cz * 0.8)))
    base = bm.verts.new((0.0, 0, 0))
    tip = bm.verts.new((length, 0, 0))
    for k in range(sides):
        j = (k + 1) % sides
        bm.faces.new((base, ring_a[j], ring_a[k]))
        bm.faces.new((ring_a[k], ring_a[j], ring_b[j], ring_b[k]))
        bm.faces.new((ring_b[k], ring_b[j], tip))
    mesh = bpy.data.meshes.new("shard")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("shard", mesh)
    ob.data.materials.append(mat)
    ob.location = (x, y, 0)
    ob.rotation_euler = (math.radians(35 + 40 * lean), 0, math.radians(angle))
    scene.collection.objects.link(ob)
    return ob


def dot(x, y, r, mat, z=0.0):
    """A sphere of light; z below 0 sinks a glow behind lines drawn over it."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z), segments=16, ring_count=8)
    ob = bpy.context.active_object
    ob.data.materials.append(mat)
    return ob


def camera(cx, cy, side):
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = side
    cam = bpy.data.objects.new("cam", cam_data)
    cam.location = (cx, cy, 50)
    scene.collection.objects.link(cam)
    scene.camera = cam


# -- the pieces -----------------------------------------------------------------------------------------------------
# Each is (window centre x, y, side in hub units, builder). The windows are SlabRanged.lua's BAND table's.

def band(a0, a1):
    """A channel of light along the ring's band, 67 out: a fine hot core in a faint sheath, two strands braided round
    it and a few motes riding it, so a spell burning down reads as live light, not a painted stroke."""
    def build():
        core = emission("core", 2.4)
        sheath = emission("sheath", 0.22, soft=3.0)
        strand = emission("strand", 0.9)
        arc(67, a0, a1, 1.2, core)
        arc(67, a0, a1, 3.6, sheath, z=-8)
        span = abs(a1 - a0)
        turns = span / 14.0
        for phase in (0.0, math.pi):
            arc(67, a0, a1, 0.45, strand, wobble=lambda t, p=phase: 1.25 * math.sin(2 * math.pi * turns * t + p) * math.sin(math.pi * t))
        rng = random.Random(int(a0 * 7 + a1))
        mote = emission("mote", 2.5, soft=2.0)
        for k in range(4):
            t = (k + 0.5) / 4 + rng.uniform(-0.06, 0.06)
            x, y = polar(67 + rng.uniform(-2.2, 2.2), a0 + (a1 - a0) * t)
            dot(x, y, rng.uniform(0.7, 1.1), mote)
    return build


def rime(motif):
    """The mage's armor on the ring's upper left band: a hairline of rime 75 out from 96 to 154 degrees and, 69 out, either
    clusters of slim ice crystals (Frost and Ice Armor) or small arcane runes on floating motes (Mage Armor)."""
    def build():
        line = emission("line", 1.6)
        arc(75, 96, 154, 0.7, line)
        arc(75, 96, 154, 2.4, emission("haze", 0.2, soft=3.0), z=-8)
        rng = random.Random(7 if motif == "frost" else 11)
        if motif == "frost":
            ice = emission("ice", 0.9, facing=1.6)
            needle = emission("needle", 1.1)
            for i, a in enumerate((101, 114, 126, 139, 151)):
                x, y = polar(70, a)
                big = 11 + 3 * (i % 2)
                shard(x, y, a, big, 1.5, ice, lean=rng.uniform(-1, 1))
                shard(x, y, a + 24, big * 0.55, 1.0, ice, lean=rng.uniform(-1, 1))
                shard(x, y, a - 22, big * 0.45, 0.9, ice, lean=rng.uniform(-1, 1))
            for k in range(22):
                a = 97 + 56 * (k + rng.random()) / 22
                x0, y0 = polar(75, a)
                tip = a + rng.uniform(-18, 18)
                x1, y1 = x0 + 2.6 * math.cos(math.radians(tip)), y0 + 2.6 * math.sin(math.radians(tip))
                curve([(x0, y0), (x1, y1)], 0.35, needle)
        else:
            stroke = emission("rune", 2.2)
            glow = emission("motes", 0.22, soft=4.0)
            for i, a in enumerate((101, 114, 126, 139, 151)):
                x, y = polar(69, a)
                dot(x, y, 5.0, glow, z=-8)
                rune(x, y, a, 3.8 + 0.4 * (i % 2), i, stroke)
            for k in range(9):
                a = 98 + 54 * (k + rng.random()) / 9
                x, y = polar(75 + rng.uniform(-3, 3), a)
                dot(x, y, rng.uniform(0.5, 0.8), emission("spark", 2.0, soft=2.0))
    return build


RUNES = [
    [[(-0.6, -1), (0, 1), (0.6, -1)], [(-0.35, -0.2), (0.35, -0.2)]],
    [[(0, -1), (0, 1)], [(0, 0.4), (0.7, 1)], [(0, -0.1), (0.7, 0.5)]],
    [[(-0.6, 1), (0.6, 1), (-0.6, -1), (0.6, -1)]],
    [[(0, -1), (0, 1)], [(-0.7, 0.2), (0, 1), (0.7, 0.2)]],
    [[(-0.6, -1), (-0.6, 1), (0.6, -1), (0.6, 1)]],
    [[(0, 1), (0.6, 0), (0, -1), (-0.6, 0), (0, 1)]],
    [[(-0.6, 1), (0, 0), (0.6, 1)], [(0, 0), (0, -1)]],
]


def rune(x, y, angle, size, which, mat):
    """One rune of strokes, its foot toward the ring's centre."""
    c, s = math.cos(math.radians(angle - 90)), math.sin(math.radians(angle - 90))
    for stroke in RUNES[which % len(RUNES)]:
        pts = [(x + size * 0.5 * (u * c - v * s), y + size * 0.5 * (u * s + v * c)) for u, v in stroke]
        curve(pts, 0.75, mat, taper=False)


def runes():
    """Arcane Intellect on the ring's lower right band: seven runes 69 out from 290 to 326 degrees on a hairline 75 out,
    each on a faint mote, lit while the buff is up; they stop short of the right band's fuse, which reaches down to 336."""
    def build():
        line = emission("line", 1.3)
        arc(75, 286, 330, 0.6, line)
        arc(63, 292, 324, 0.4, emission("inner", 0.5))
        stroke = emission("rune", 2.2)
        glow = emission("motes", 0.2, soft=4.0)
        for i in range(7):
            a = 290 + 36 * i / 6
            x, y = polar(69, a)
            dot(x, y, 4.0, glow, z=-8)
            rune(x, y, a, 3.6, i, stroke)
    return build


def frost():
    """Frost Nova's frost over the inner ring's lower half, 55 out from 205 to 335 degrees: a soft band of mist on a fine
    rime line, with slim ice needles pointing in at five places and a scatter of frost glints, none past 57 out so the
    frost stays clear of the level badge under the ring."""
    def build():
        rng = random.Random(3)
        arc(55, 205, 335, 0.8, emission("line", 1.6))
        arc(55, 205, 335, 5.0, emission("mist", 0.16, soft=3.0), z=-10)
        arc(55.5, 207, 333, 2.4, emission("mist2", 0.3, soft=2.0), wobble=lambda t: 0.9 * math.sin(2 * math.pi * 5 * t), z=-5)
        ice = emission("ice", 0.9, facing=1.6)
        for a in (222, 246, 270, 294, 318):
            x, y = polar(56, a)
            shard(x, y, a + 180, 11 if a != 270 else 8, 1.3, ice, lean=rng.uniform(-1, 1))
            shard(x, y, a + 180 + 22, 5.5, 0.8, ice, lean=rng.uniform(-1, 1))
            shard(x, y, a + 180 - 22, 5.0, 0.8, ice, lean=rng.uniform(-1, 1))
        glint = emission("glint", 2.2, soft=2.0)
        for k in range(26):
            a = 207 + 126 * (k + rng.random()) / 26
            x, y = polar(55 + rng.uniform(-3.5, 2.0), a)
            dot(x, y, rng.uniform(0.45, 0.8), glint)
    return build


def reticle():
    """Hunter's Mark over the emblem: a hairline ring 42 out, four slim blades closing in on the diagonals from 51 to 30,
    an inner ring of ticks and a small lit eye at the centre."""
    def build():
        curve([polar(42, a) for a in range(0, 361, 3)], 0.8, emission("ring", 1.6), taper=False, cyclic=True)
        curve([polar(42, a) for a in range(0, 361, 3)], 3.0, emission("halo", 0.18, soft=3.0), taper=False, cyclic=True, z=-8)
        blade = emission("blade", 0.9, facing=1.6)
        for a in (45, 135, 225, 315):
            x, y = polar(51, a)
            shard(x, y, a + 180, 21, 1.4, blade, sides=4)
        tick = emission("tick", 0.9)
        for a in range(0, 360, 30):
            if a % 90:
                curve([polar(36, a), polar(33, a)], 0.5, tick, taper=False)
        eye = emission("eye", 1.6)
        curve([(-7 + 14 * t / 20, 3.6 * math.sin(math.pi * t / 20)) for t in range(21)], 0.7, eye, taper=False)
        curve([(-7 + 14 * t / 20, -3.6 * math.sin(math.pi * t / 20)) for t in range(21)], 0.7, eye, taper=False)
        dot(0, 0, 2.2, emission("pupil", 3.0, soft=1.5))
    return build


PIECES = {
    "ArcRight": (64, 0, 58, band(-24, 24)),
    "ArcPet": (42, -46, 42, band(290, 335)),
    "ArmorFrost": (-37, 51, 64, rime("frost")),
    "ArmorArcane": (-37, 51, 64, rime("arcane")),
    "Runes": (46, -47, 64, runes()),
    "Frost": (0, -39, 108, frost()),
    "MarkReticle": (0, 0, 108, reticle()),
}

cx, cy, side, build = PIECES[args.piece]
camera(cx, cy, side)
build()
scene.render.filepath = args.out
t0 = time.time()
bpy.ops.render.render(write_still=True)
# the frame as linear float rows, top row first, for breakouts.py (Pillow reads no EXR)
img = bpy.data.images.load(args.out)
px = np.empty(args.px * args.px * 4, np.float32)
img.pixels.foreach_get(px)
np.save(args.out.rsplit(".", 1)[0] + ".npy", px.reshape(args.px, args.px, 4)[::-1, :, :3].copy())
print(f"breakout {args.piece} {args.px}px {time.time() - t0:.1f}s")
