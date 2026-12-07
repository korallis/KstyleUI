"""Render the crest's dark glass orb and its event effects in Blender and bake them into Media/Textures/Medallions/Glass/.

Every class's centrepiece is one dark glass orb (SlabOrb.lua), dark until something happens, as the KSTY-507 plan chose:

- Orb.png: the glass sphere itself, a real sphere lit by a soft key and a violet rim, drawn with BLEND.
- Sheen.png: only that sphere's highlights, drawn with ADD over whatever light is inside the glass.
- Light.png: a slow nebula inside the glass (64 frames, seamless), white, tinted by the tree's colour.
- Core.png: a twinkling star at the centre (16 frames), white, tinted.
- Meniscus.png: the bright surface line of a draining window, white, tinted.
- Sigil.png: a ring of eight runes turning one eighth of a turn per loop (16 frames), white, tinted by the proc.
- Arc.png: a fine bright ring the great cooldown's violet refill arc is swiped from, white, tinted.
- Corona.png: a ring of light with short rays on the glass's rim, for the great cooldown coming back and combat starting, white, tinted.
- CoronaCalm.png: the same ring without its rays, which Calm motion draws in Corona's place.
- Burst<School>.png: a spell landing in each of the seven schools (16 frames, played once): frost shards and mist,
  a fire ring and sparks, an arcane sigil, holy rays, shadow smoke, nature petals and a physical shockwave. Rays and the
  white flash live in the first five frames only, so Calm motion can hold a later frame without them.

Blender (EEVEE, orthographic, black world, emission only, except the sphere) renders each frame at 256 px; the bake
box-filters it to a 128 px cell (Orb and Sheen keep 256 px), fades 2 texels at each cell edge and writes 4x4 sheets
(Light 8x8).
White sheets keep their light in alpha; coloured bursts keep the colour normalised to its brightest channel and the
brightness in alpha, which is what ADD blending in the client adds.

    python3 Tools/media/glass_orb.py [--blender PATH] [--work DIR] [--out DIR] [--only NAME,...]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import sys

FRAMES, COLUMNS, CELL, RENDER = 16, 4, 128, 256
# The nebula drifts slowly (4.8 s a loop), so it needs more cells than the rest: at 16 it held each one 0.3 s and read as
# stuttering. 64 cells change it 13 times a second.
SHEETS = {"Light": (64, 8)}
TAU = math.tau
SCHOOLS = ("Arcane", "Fire", "Frost", "Holy", "Nature", "Shadow", "Physical")
LOOPS = ("Light", "Core", "Sigil")
STILLS = ("Meniscus", "Corona", "CoronaCalm", "Arc")


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def scene(name, out):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.eevee.taa_render_samples = 16
    s.render.resolution_x = s.render.resolution_y = 512 if name in ("Orb", "Sheen") else RENDER
    s.render.resolution_y = 64 if name == "Meniscus" else s.render.resolution_y
    s.render.film_transparent = name == "Orb"
    s.render.image_settings.color_mode = "RGBA" if name == "Orb" else "RGB"
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("black")
    s.world.color = (0, 0, 0)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.0
    cam.location = (0, 0, 5)
    s.collection.objects.link(cam)
    s.camera = cam

    if name in ("Orb", "Sheen"):
        sphere(bpy, s, name == "Sheen")
        s.render.filepath = f"{out}/{name}.png"
        bpy.ops.render.render(write_still=True)
        return

    g = Graph(bpy, name)
    bpy.ops.mesh.primitive_plane_add(size=2)
    plane = bpy.context.object
    plane.data.materials.append(g.mat)
    sparks = []
    if name in SCHOOLS:
        burst(g, name)
        sparks = embers(bpy, name)
    else:
        globals()["shape_" + name.lower()](g)
    count = SHEETS.get(name, (FRAMES, COLUMNS))[0]
    frames = 1 if name in STILLS else count
    for f in range(frames):
        t = (f + 0.5) / count
        g.set(t)
        for ob, angle, speed, size, lift in sparks:
            reach = 0.12 + speed * (1 - (1 - t) ** 2.2)
            a = angle + lift * t
            ob.location = (reach * math.cos(a), reach * math.sin(a), 0.1)
            ob.scale = [max(0.001, size * (1 - t) ** 1.3)] * 3
        s.render.filepath = f"{out}/{name}{f:02d}.png"
        bpy.ops.render.render(write_still=True)


def sphere(bpy, s, sheen):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.94, segments=96, ring_count=48)
    ball = bpy.context.object
    bpy.ops.object.shade_smooth()
    m = bpy.data.materials.new("glass")
    n = m.node_tree.nodes
    p = n["Principled BSDF"]
    # The body is near black with a violet depth; the sheen pass keeps only the reflections over a black body.
    p.inputs["Base Color"].default_value = (0, 0, 0, 1) if sheen else lin("120c24") + (1,)
    p.inputs["Roughness"].default_value = 0.18
    p.inputs["Coat Weight"].default_value = 1.0
    p.inputs["Coat Roughness"].default_value = 0.04
    p.inputs["Specular IOR Level"].default_value = 0.7
    if not sheen:
        p.inputs["Emission Color"].default_value = lin("1a1030") + (1,)
        p.inputs["Emission Strength"].default_value = 0.35
    ball.data.materials.append(m)
    world = s.world.node_tree.nodes["Background"]
    world.inputs["Strength"].default_value = 0.0

    def light(name, kind, loc, energy, color, size, aim=(0, 0, 0)):
        lamp = bpy.data.lights.new(name, kind)
        lamp.energy, lamp.color = energy, color
        if kind == "AREA":
            lamp.size = size
        ob = bpy.data.objects.new(name, lamp)
        ob.location = loc
        direction = [aim[i] - loc[i] for i in range(3)]
        ob.rotation_euler = vector_to_euler(direction)
        s.collection.objects.link(ob)

    light("key", "AREA", (-1.6, 1.8, 3.2), 160, (1, 1, 1), 1.6)
    light("rim", "AREA", (0.0, -0.2, -2.4), 260, lin("9d7bff"), 4.0)
    light("fill", "AREA", (1.8, -1.6, 2.0), 30, lin("b9a6ff"), 1.5)


def vector_to_euler(d):
    x, y, z = d
    length = math.sqrt(x * x + y * y + z * z) or 1
    x, y, z = x / length, y / length, z / length
    # A light points down its own -Z axis: tilt -Z onto the direction.
    pitch = math.acos(max(-1, min(1, -z)))
    yaw = math.atan2(y, x) + math.pi / 2
    return (pitch, 0, yaw)


class Graph:
    """An emission material on a 2x2 plane, built from (x, y) and one time value t in [0, 1)."""

    def __init__(self, bpy, name):
        self.mat = bpy.data.materials.new(name)
        self.nt = self.mat.node_tree
        self.nt.nodes.clear()
        tc = self.nt.nodes.new("ShaderNodeTexCoord")
        sep = self.nt.nodes.new("ShaderNodeSeparateXYZ")
        self.nt.links.new(tc.outputs["Object"], sep.inputs[0])
        self.x, self.y, self.pos = sep.outputs[0], sep.outputs[1], tc.outputs["Object"]
        self.times = []
        self._r = self._a = None

    def T(self):
        n = self.nt.nodes.new("ShaderNodeValue")
        self.times.append(n)
        return n.outputs[0]

    def set(self, t):
        for n in self.times:
            n.outputs[0].default_value = t

    def link(self, sock, inp):
        if isinstance(sock, (int, float)):
            inp.default_value = float(sock)
        else:
            self.nt.links.new(sock, inp)

    def m(self, op, a, b=None, c=None):
        n = self.nt.nodes.new("ShaderNodeMath")
        n.operation = op
        self.link(a, n.inputs[0])
        if b is not None:
            self.link(b, n.inputs[1])
        if c is not None:
            self.link(c, n.inputs[2])
        return n.outputs[0]

    def add(self, *xs):
        out = xs[0]
        for x in xs[1:]:
            out = self.m("ADD", out, x)
        return out

    def mul(self, *xs):
        out = xs[0]
        for x in xs[1:]:
            out = self.m("MULTIPLY", out, x)
        return out

    def r(self):
        if self._r is None:
            self._r = self.m("SQRT", self.add(self.mul(self.x, self.x), self.mul(self.y, self.y)))
        return self._r

    def a(self):
        # 0 at the top, growing clockwise, in [0, 1).
        if self._a is None:
            self._a = self.m("FRACT", self.m("ADD", self.m("DIVIDE", self.m("ARCTAN2", self.x, self.y), TAU), 1.0))
        return self._a

    def ss(self, v, a, b):
        n = self.nt.nodes.new("ShaderNodeMapRange")
        n.interpolation_type, n.clamp = "SMOOTHSTEP", True
        self.link(v, n.inputs["Value"])
        self.link(a, n.inputs["From Min"])
        self.link(b, n.inputs["From Max"])
        return n.outputs[0]

    def gauss(self, v, c, w):
        d = self.m("DIVIDE", self.m("SUBTRACT", v, c), w)
        return self.m("EXPONENT", self.mul(d, d, -0.5))

    def clamp(self, v):
        return self.m("MAXIMUM", self.m("MINIMUM", v, 1.0), 0.0)

    def noise(self, scale, w, z=0.0, detail=4.0, rough=0.55, warp=0.0):
        vec = self.nt.nodes.new("ShaderNodeCombineXYZ")
        self.link(self.x, vec.inputs[0])
        self.link(self.y, vec.inputs[1])
        self.link(z, vec.inputs[2])
        n = self.nt.nodes.new("ShaderNodeTexNoise")
        n.noise_dimensions = "4D"
        self.nt.links.new(vec.outputs[0], n.inputs["Vector"])
        self.link(w, n.inputs["W"])
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = warp
        return n.outputs["Fac"]

    def sector(self, count, turn):
        # Signed distance along the arc from the nearest of `count` evenly spaced spokes, turned by `turn` of a spoke.
        k = self.m("SUBTRACT", self.m("FRACT", self.add(self.mul(self.a(), count), turn)), 0.5)
        return self.mul(k, TAU / count, self.r())

    def emit(self, strength, color=(1, 1, 1), white=None):
        e = self.nt.nodes.new("ShaderNodeEmission")
        rgb = self.nt.nodes.new("ShaderNodeCombineXYZ")
        for i in range(3):
            part = self.mul(strength, color[i])
            if white is not None:
                part = self.add(part, white)
            self.link(part, rgb.inputs[i])
        self.nt.links.new(rgb.outputs[0], e.inputs["Color"])
        e.inputs["Strength"].default_value = 1.0
        out = self.nt.nodes.new("ShaderNodeOutputMaterial")
        self.nt.links.new(e.outputs[0], out.inputs[0])


def loop(g, t, radius):
    # 4D noise sampled on a circle in (z, W) repeats exactly after one loop.
    turn = g.mul(t, TAU)
    return g.mul(g.m("COSINE", turn), radius), g.mul(g.m("SINE", turn), radius)


def shape_light(g):
    t = g.T()
    z, w = loop(g, t, 0.55)
    wisp = g.noise(2.4, w, z, detail=5, rough=0.6, warp=0.6)
    wisp = g.clamp(g.mul(g.m("SUBTRACT", wisp, 0.47), 2.4))
    body = g.mul(g.m("SUBTRACT", 1.0, g.ss(g.r(), 0.55, 0.93)))
    low = g.add(0.55, g.mul(g.ss(g.m("MULTIPLY", g.y, -1.0), -0.6, 0.8), 0.45))
    g.emit(g.mul(g.add(0.06, g.mul(wisp, 0.8)), body, low))


def shape_core(g):
    t = g.T()
    beat = g.add(0.8, g.mul(g.m("COSINE", g.mul(t, TAU)), 0.2))
    star = g.mul(g.gauss(g.r(), 0, 0.045), 1.6)
    halo = g.mul(g.gauss(g.r(), 0, 0.2), 0.35)
    rays = g.mul(g.m("POWER", g.m("ABSOLUTE", g.m("COSINE", g.mul(g.a(), TAU * 2))), 90.0), g.m("SUBTRACT", 1.0, g.ss(g.r(), 0.0, 0.62)), 0.9)
    tilt = g.mul(g.m("POWER", g.m("ABSOLUTE", g.m("COSINE", g.add(g.mul(g.a(), TAU * 2), TAU / 8))), 160.0),
                 g.m("SUBTRACT", 1.0, g.ss(g.r(), 0.0, 0.32)), 0.45)
    g.emit(g.mul(g.add(star, halo, rays, tilt), beat))


def shape_meniscus(g):
    g.emit(g.add(g.mul(g.gauss(g.y, 0, 0.035), 1.2), g.mul(g.gauss(g.y, 0, 0.12), 0.35)))


def shape_sigil(g):
    t = g.T()
    r = g.r()
    ring = g.add(g.mul(g.gauss(r, 0.84, 0.012), 1.1), g.mul(g.gauss(r, 0.84, 0.05), 0.25))
    tang = g.m("ABSOLUTE", g.sector(8, t))
    rad = g.m("ABSOLUTE", g.m("SUBTRACT", r, 0.84))
    rune = g.clamp(g.mul(g.m("SUBTRACT", 1.0, g.m("DIVIDE", g.add(tang, g.mul(rad, 0.7)), 0.075)), 4.0))
    hole = g.clamp(g.mul(g.m("SUBTRACT", 1.0, g.m("DIVIDE", g.add(tang, g.mul(rad, 0.7)), 0.035)), 4.0))
    rune = g.m("SUBTRACT", rune, g.mul(hole, 0.85))
    ticks = g.mul(g.clamp(g.mul(g.m("SUBTRACT", 0.012, g.m("ABSOLUTE", g.sector(24, g.m("MULTIPLY", t, -1.0)))), 120.0)),
                  g.gauss(r, 0.7, 0.02), 0.9)
    inner = g.mul(g.gauss(r, 0.66, 0.008), 0.5)
    g.emit(g.add(ring, g.mul(rune, 1.4), ticks, inner))


def shape_arc(g):
    r = g.r()
    g.emit(g.add(g.mul(g.gauss(r, 0.92, 0.012), 1.3), g.mul(g.gauss(r, 0.91, 0.035), 0.4)))


def shape_corona(g):
    # A flare on the glass's own rim: the ring at 0.9 of the half-size, short rays just outside it, and nothing past 0.97,
    # so drawn 1.04 times the light the ring lies on the rim and the light stays clear of the level badge under the crest.
    r = g.r()
    ring = g.add(g.mul(g.gauss(r, 0.9, 0.018), 1.4), g.mul(g.gauss(r, 0.88, 0.06), 0.45))
    long = g.mul(g.m("POWER", g.m("ABSOLUTE", g.m("COSINE", g.mul(g.a(), TAU * 8))), 120.0), g.gauss(r, 0.93, 0.025), 0.9)
    short = g.mul(g.m("POWER", g.m("ABSOLUTE", g.m("COSINE", g.add(g.mul(g.a(), TAU * 8), TAU / 4))), 120.0), g.gauss(r, 0.92, 0.015), 0.5)
    g.emit(g.mul(g.add(ring, long, short), g.m("SUBTRACT", 1.0, g.ss(r, 0.94, 0.97))))


def shape_coronacalm(g):
    r = g.r()
    ring = g.add(g.mul(g.gauss(r, 0.9, 0.018), 1.4), g.mul(g.gauss(r, 0.88, 0.06), 0.45))
    g.emit(g.mul(ring, g.m("SUBTRACT", 1.0, g.ss(r, 0.94, 0.97))))


BURSTS = {
    # school: main colour, accent colour
    "Arcane": ("e07bff", "8f6bff"),
    "Fire": ("ff7a2a", "ffd060"),
    "Frost": ("7fdcff", "e8fbff"),
    "Holy": ("ffd86a", "fff3c0"),
    "Nature": ("6fdc5a", "c8ff8a"),
    "Shadow": ("8f5bff", "40206a"),
    "Physical": ("e8d2a8", "ffffff"),
}


def burst(g, school):
    t = g.T()
    r = g.r()
    main, accent = (lin(c) for c in BURSTS[school])
    out = g.m("SUBTRACT", 1.0, g.m("POWER", g.m("SUBTRACT", 1.0, t), 2.6))
    fade = g.m("POWER", g.m("SUBTRACT", 1.0, t), 1.6)
    early = g.clamp(g.m("SUBTRACT", 1.0, g.m("DIVIDE", t, 0.3)))
    flash = g.mul(g.gauss(r, 0, g.add(0.16, g.mul(t, 0.4))), g.m("POWER", early, 1.5), 3.0)
    reach = g.add(0.18, g.mul(out, 0.74))
    ring = g.mul(g.gauss(r, reach, g.add(0.025, g.mul(t, 0.05))), fade, 1.4)
    rays = g.mul(g.m("POWER", g.m("ABSOLUTE", g.m("COSINE", g.mul(g.a(), TAU * 6))), 50.0), g.ss(r, 0.1, 0.3),
                 g.m("SUBTRACT", 1.0, g.ss(r, 0.6, 0.98)), early, 1.2)
    accent_light = None
    if school == "Frost":
        tang = g.m("ABSOLUTE", g.sector(10, 0.0))
        rad = g.m("ABSOLUTE", g.m("SUBTRACT", r, g.add(0.12, g.mul(out, 0.66))))
        shard = g.clamp(g.mul(g.m("SUBTRACT", 1.0, g.add(g.m("DIVIDE", tang, 0.04), g.m("DIVIDE", rad, 0.24))), 3.0))
        z, w = loop(g, t, 0.3)
        mist = g.mul(g.clamp(g.mul(g.m("SUBTRACT", g.noise(3.0, w, z, warp=0.4), 0.38), 2.5)), g.gauss(r, g.mul(reach, 0.8), 0.22), fade, 0.8)
        main_light = g.add(ring, mist)
        accent_light = g.mul(shard, fade, 1.6)
    elif school == "Fire":
        z, w = loop(g, t, 0.4)
        flame = g.clamp(g.mul(g.m("SUBTRACT", g.noise(4.5, w, z, warp=1.2), 0.35), 2.4))
        body = g.mul(g.gauss(r, reach, g.add(0.05, g.mul(t, 0.12))), flame, fade, 1.8)
        main_light = g.add(ring, body)
        accent_light = g.mul(g.gauss(r, g.mul(reach, 0.92), 0.03), fade, 1.0)
    elif school == "Arcane":
        turn = g.mul(t, 0.6)
        at = g.add(0.3, g.mul(out, 0.5))
        tang = g.m("ABSOLUTE", g.sector(6, turn))
        rad = g.m("ABSOLUTE", g.m("SUBTRACT", r, at))
        rune = g.clamp(g.mul(g.m("SUBTRACT", 1.0, g.m("DIVIDE", g.add(tang, rad), 0.06)), 3.0))
        circle = g.mul(g.gauss(r, at, 0.012), 1.2)
        main_light = g.add(ring, g.mul(g.add(circle, rune), fade, 1.2))
        accent_light = g.mul(g.gauss(r, g.mul(at, 0.62), 0.01), fade, 1.2)
    elif school == "Holy":
        beams = g.mul(g.m("POWER", g.m("ABSOLUTE", g.m("COSINE", g.mul(g.a(), TAU * 8))), 24.0), g.ss(r, 0.05, 0.2),
                      g.m("SUBTRACT", 1.0, g.ss(r, g.mul(reach, 0.8), g.add(reach, 0.1))), fade, early, 1.3)
        main_light = g.add(ring, beams)
        accent_light = g.mul(g.gauss(r, 0, 0.3), fade, 0.6)
    elif school == "Shadow":
        z, w = loop(g, t, 0.4)
        smoke = g.clamp(g.mul(g.m("SUBTRACT", g.noise(3.2, w, z, rough=0.7, warp=1.6), 0.4), 2.2))
        main_light = g.add(g.mul(ring, 0.7), g.mul(smoke, g.gauss(r, g.mul(reach, 0.85), 0.25), fade, 1.4))
        accent_light = g.mul(g.gauss(r, 0, 0.35), smoke, fade, 1.2)
    elif school == "Nature":
        spin = g.mul(t, 0.35)
        tang = g.m("ABSOLUTE", g.sector(8, g.add(spin, g.mul(r, 0.35))))
        at = g.add(0.15, g.mul(out, 0.62))
        rad = g.m("ABSOLUTE", g.m("SUBTRACT", r, at))
        petal = g.clamp(g.mul(g.m("SUBTRACT", 1.0, g.add(g.m("DIVIDE", tang, 0.07), g.m("POWER", g.m("DIVIDE", rad, 0.16), 2.0))), 2.0))
        main_light = g.add(ring, g.mul(petal, fade, 1.3))
        accent_light = g.mul(g.gauss(r, at, 0.015), fade, 0.6)
    else:
        slash = g.mul(g.gauss(g.m("ABSOLUTE", g.add(g.mul(g.x, 0.7071), g.mul(g.y, 0.7071))), 0, 0.02), g.m("SUBTRACT", 1.0, g.ss(r, 0.2, 0.9)),
                      g.clamp(g.m("SUBTRACT", 1.0, g.m("DIVIDE", t, 0.5))), 1.6)
        main_light = g.add(g.mul(ring, 1.5), g.mul(g.gauss(r, g.mul(reach, 0.8), 0.06), fade, 0.6))
        accent_light = slash
    rgb = []
    for i in range(3):
        rgb.append(g.add(g.mul(main_light, main[i]), g.mul(accent_light, accent[i])))
    e = g.nt.nodes.new("ShaderNodeEmission")
    comb = g.nt.nodes.new("ShaderNodeCombineXYZ")
    white = g.add(flash, rays)
    # Everything fades out before the cell's edge, so no light is cut square.
    edge = g.m("SUBTRACT", 1.0, g.ss(r, 0.8, 0.99))
    for i in range(3):
        g.link(g.mul(g.add(rgb[i], white), edge), comb.inputs[i])
    g.nt.links.new(comb.outputs[0], e.inputs["Color"])
    out_node = g.nt.nodes.new("ShaderNodeOutputMaterial")
    g.nt.links.new(e.outputs[0], out_node.inputs[0])


def embers(bpy, school):
    # Fire throws sparks, Arcane and Holy motes; each flies out and shrinks over the burst.
    counts = {"Fire": 16, "Arcane": 10, "Holy": 8, "Nature": 6}
    if school not in counts:
        return []
    color = lin(BURSTS[school][1])
    m = bpy.data.materials.new("ember")
    m.node_tree.nodes.clear()
    e, o = m.node_tree.nodes.new("ShaderNodeEmission"), m.node_tree.nodes.new("ShaderNodeOutputMaterial")
    e.inputs["Color"].default_value = color + (1,)
    e.inputs["Strength"].default_value = 4.0
    m.node_tree.links.new(e.outputs[0], o.inputs[0])
    made = []
    for i in range(counts[school]):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=12, ring_count=6)
        ob = bpy.context.object
        ob.data.materials.append(m)
        angle = TAU * (i + 0.37 * (i % 3)) / counts[school]
        speed = 0.55 + 0.3 * ((i * 7) % 5) / 4
        size = 0.018 + 0.012 * ((i * 3) % 4) / 3
        lift = (0.4 if school == "Nature" else 0.15) * (1 if i % 2 else -1)
        made.append((ob, angle, speed, size, lift))
    return made


def bake(work, out, names):
    import numpy as np
    from PIL import Image

    def window(cell, edge):
        fade = np.clip(np.minimum(np.arange(cell), np.arange(cell)[::-1]) / float(edge), 0, 1)
        return fade[:, None] * fade[None, :]

    def light(rgb):
        # Colour normalised to its brightest channel; brightness in alpha (straight alpha for ADD).
        a = rgb.max(axis=2)
        c = np.where(a[..., None] > 1e-4, rgb / np.maximum(a[..., None], 1e-4), 0)
        return c, np.clip(a, 0, 1)

    def save(c, a, path, white):
        rgba = np.zeros(a.shape + (4,), np.uint8)
        rgba[..., :3] = 255 if white else np.round(np.clip(c, 0, 1) * 255)
        rgba[..., 3] = np.round(a * 255)
        rgba[..., :3] = np.where(rgba[..., 3:4] > 0, rgba[..., :3], 0)
        Image.fromarray(rgba, "RGBA").save(path, optimize=True)

    for name in names:
        if name == "Orb":
            img = Image.open(f"{work}/Orb.png").convert("RGBA").resize((256, 256), Image.LANCZOS)
            img.save(f"{out}/Orb.png", optimize=True)
            continue
        if name == "Sheen":
            rgb = np.asarray(Image.open(f"{work}/Sheen.png").convert("RGB").resize((256, 256), Image.BOX), np.float64) / 255
            c, a = light(rgb)
            save(c, a, f"{out}/Sheen.png", False)
            continue
        if name in STILLS:
            src = Image.open(f"{work}/{name}00.png").convert("RGB")
            size = (256, 32) if name == "Meniscus" else (256, 256)
            rgb = np.asarray(src.resize(size, Image.BOX), np.float64) / 255
            c, a = light(rgb)
            save(c, a, f"{out}/{name}.png", True)
            continue
        count, columns = SHEETS.get(name, (FRAMES, COLUMNS))
        sheet = np.zeros((CELL * (count // columns), CELL * columns, 3))
        win = window(CELL, 2)[..., None]
        for f in range(count):
            rgb = np.asarray(Image.open(f"{work}/{name}{f:02d}.png").convert("RGB").resize((CELL, CELL), Image.BOX), np.float64) / 255
            y, x = divmod(f, columns)
            sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = rgb * win
        c, a = light(sheet)
        save(c, a, f"{out}/{'Burst' + name if name in SCHOOLS else name}.png", name not in SCHOOLS)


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
    parser.add_argument("--work", type=Path, help="keep the full-size renders here")
    parser.add_argument("--out", type=Path, default=root / "Media/Textures/Medallions/Glass")
    parser.add_argument("--only", help="comma-separated names to render, such as Orb,Fire")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    names = args.only.split(",") if args.only else ["Orb", "Sheen", *LOOPS, *STILLS, *SCHOOLS]
    work = args.work or Path(tempfile.mkdtemp(prefix="glass-orb-"))
    work.mkdir(parents=True, exist_ok=True)
    args.out.mkdir(parents=True, exist_ok=True)
    for name in names:
        subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", "render", name, str(work)],
                       check=True, stdout=subprocess.DEVNULL)
    bake(work, args.out, names)
    print(args.out)


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["render"]:
        rest = sys.argv[sys.argv.index("--") + 2:]
        scene(rest[0], rest[1])
    else:
        main()
