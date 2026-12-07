"""Render the crest's class energy and power gauge in Blender and bake them into Media/Textures/Medallions/Energy/ and Power/.

The class energy is light round a free-standing crest orb (KstyleUI_ActionBars), white and tinted by the talent tree's
colour, drawn ADD. Each of four characters, picked by the tree's colour, has two layers:

- <Name>.png: the moving part, 32 frames (8x4 cells of 128 px) of one seamless 2.4 s loop, soft on purpose.
- <Name>Arcs.png: the crisp structure as one 512 px still, which the engine turns, grows and fades; a surge is a second
  texture showing the same file.

  Embers (fire, physical): tongues of flame on a band, brighter low on the left, with sparks rising on clockwise spirals;
      its still is three broken arcs with a bright node at each head.
  Sparks (arcane, frost): four-point motes twinkling at fixed places over a breathing halo; its still is two ticked rings
      with three small rings seated on the outer one.
  Rays (holy): a corona with 24 rays whose reach follows noise; its still is a twelve-point crown.
  Wisps (shadow, nature): smoke streaming along a spiral; its still is three logarithmic spiral strands.

The light is designed between 0.45 and 0.62 of the quad's half-size, where 79 to 90% of each texture's alpha lies. Its
glow fades in from 0.40, not from the plan's 0.45, so it rises from under the crest's bezel instead of starting on a hard
edge: on the 335-unit quad the bezel (drawn above the energy) is 0.965 opaque from 59 to 72 hub units (0.35 to 0.43) and
falls to 0.074 by 75 (0.448). It fades out to nothing by 0.70 (0.66 for the stills). The thinnest stroke is 0.016 of the
half-size.

- Power/Gauge.png: the power gauge's ring, 256 px, at 0.88 of the half-size with a stroke of 0.045 (two root units on its
  148-unit quad), lit through 280 degrees with round ends and an 80 degree gap centred on 6 o'clock; white coverage in
  alpha with no glow, drawn BLEND twice (track and fill) and filled by the engine.

Blender (EEVEE, orthographic, black world, emission only) renders each flow frame at 256 px and each still at 1024 px in
16-bit grey. The bake works in linear light: a Gaussian glow (RENDER / 40) at 0.9 for the flow and 0.4 for the stills,
none for the gauge; an exact box filter to the shipped size; a radial fade at the keep-outs; a 3 texel fade at each cell
edge. Sheets are white with the light in alpha (display-referred, as Tools/media/proc_aura.py stores it) and RGB zero where
alpha is zero; the gauge's alpha is linear coverage. Each loop is rotated so its first cell, the still Calm and Off show,
is the frame whose mean alpha is nearest the loop's mean.

    python3 Tools/media/crest_energy.py [--blender PATH] [--work DIR] [--out DIR] [--only NAME,...]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import math
import sys

FRAMES, COLUMNS, CELL, RENDER = 32, 8, 128, 256
STILL_RENDER, ARCS, GAUGE = 1024, 512, 256
TAU = math.tau
CHARACTERS = ("Embers", "Sparks", "Rays", "Wisps")
STILLS = tuple(name + "Arcs" for name in CHARACTERS) + ("Gauge",)
# Keep-outs as fractions of the half-size: light fades in from INNER and out to OUTER (flow) or OUTER_STILL (stills).
INNER, OUTER, OUTER_STILL = (0.40, 0.45), (0.645, 0.695), (0.625, 0.655)
# The gauge: centre line, full stroke, half of the lit span in degrees from 12 o'clock, all on the 256 px still.
RING, STROKE, HALF_SPAN = 0.88, 0.045, 140.0
FLOW_GLOW, STILL_GLOW = 0.9, 0.4


def scene(name, out):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.eevee.taa_render_samples = 16
    s.render.resolution_x = s.render.resolution_y = STILL_RENDER if name in STILLS else RENDER
    s.render.film_transparent = False
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "BW"
    s.render.image_settings.color_depth = "16"
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("black")
    s.world.color = (0, 0, 0)
    s.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.0
    cam.location = (0, 0, 5)
    s.collection.objects.link(cam)
    s.camera = cam

    g = Graph(bpy, name)
    bpy.ops.mesh.primitive_plane_add(size=2)
    bpy.context.object.data.materials.append(g.mat)
    motes = globals()["shape_" + name.lower()](g, bpy)
    frames = 1 if name in STILLS else FRAMES
    for f in range(frames):
        t = (f + 0.5) / FRAMES
        g.set(t)
        for move in motes or ():
            move(t)
        s.render.filepath = f"{out}/{name}{f:02d}.png"
        bpy.ops.render.render(write_still=True)


class Graph:
    """An emission material on a 2x2 plane, built from (x, y) and one time value t in [0, 1)."""

    def __init__(self, bpy, name):
        self.mat = bpy.data.materials.new(name)
        self.nt = self.mat.node_tree
        self.nt.nodes.clear()
        tc = self.nt.nodes.new("ShaderNodeTexCoord")
        sep = self.nt.nodes.new("ShaderNodeSeparateXYZ")
        self.nt.links.new(tc.outputs["Object"], sep.inputs[0])
        self.x, self.y = sep.outputs[0], sep.outputs[1]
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

    def sub(self, a, b):
        return self.m("SUBTRACT", a, b)

    def r(self):
        if self._r is None:
            self._r = self.m("SQRT", self.add(self.mul(self.x, self.x), self.mul(self.y, self.y)))
        return self._r

    def a(self):
        # 0 at the top, growing clockwise, in [0, 1). It jumps at 12 o'clock: sample anything by angle on (cos, sin).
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
        # w is a sigma; a stroke of full width W passes W / 2.355, so W is its width at half its peak.
        d = self.m("DIVIDE", self.sub(v, c), w)
        return self.m("EXPONENT", self.mul(d, d, -0.5))

    def clamp(self, v):
        return self.m("MAXIMUM", self.m("MINIMUM", v, 1.0), 0.0)

    def noise(self, scale, w, z=0.0, detail=4.0, rough=0.55, warp=0.0, x=None, y=None):
        # 4D noise at (x, y, z, w); x and y default to the plane's own position.
        vec = self.nt.nodes.new("ShaderNodeCombineXYZ")
        self.link(self.x if x is None else x, vec.inputs[0])
        self.link(self.y if y is None else y, vec.inputs[1])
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
        k = self.sub(self.m("FRACT", self.add(self.mul(self.a(), count), turn)), 0.5)
        return self.mul(k, TAU / count, self.r())

    def emit(self, strength):
        e = self.nt.nodes.new("ShaderNodeEmission")
        rgb = self.nt.nodes.new("ShaderNodeCombineXYZ")
        for i in range(3):
            self.link(strength, rgb.inputs[i])
        self.nt.links.new(rgb.outputs[0], e.inputs["Color"])
        e.inputs["Strength"].default_value = 1.0
        out = self.nt.nodes.new("ShaderNodeOutputMaterial")
        self.nt.links.new(e.outputs[0], out.inputs[0])


def loop(g, t, radius):
    # 4D noise sampled on a circle in (z, W) repeats exactly after one loop.
    turn = g.mul(t, TAU)
    return g.mul(g.m("COSINE", turn), radius), g.mul(g.m("SINE", turn), radius)


def unit(g):
    # (cos a, sin a) of the plane's angle, with no seam at 12 o'clock.
    r = g.m("MAXIMUM", g.r(), 1e-4)
    return g.m("DIVIDE", g.y, r), g.m("DIVIDE", g.x, r)


def stroke(g, d, width):
    return g.gauss(d, 0.0, width / 2.355)


def frac(i, k):
    # A fixed, well-spread value in [0, 1) for the i-th of a set.
    return (i * k) % 1.0


def shape_embers(g, bpy):
    t = g.T()
    r = g.r()
    z, w = loop(g, t, 0.45)
    flame = g.ss(g.noise(5.0, w, z, warp=0.8), 0.53, 0.78)
    band = g.gauss(r, 0.52, 0.03)
    lean = g.add(0.75, g.mul(g.m("COSINE", g.sub(g.mul(g.a(), TAU), math.radians(225))), 0.25))
    seat = g.mul(g.gauss(r, 0.50, 0.022), 0.14)
    g.emit(g.add(g.mul(band, flame, lean, 2.4), seat))

    m = bpy.data.materials.new("ember")
    m.node_tree.nodes.clear()
    e, o = m.node_tree.nodes.new("ShaderNodeEmission"), m.node_tree.nodes.new("ShaderNodeOutputMaterial")
    e.inputs["Color"].default_value = (1, 1, 1, 1)
    e.inputs["Strength"].default_value = 3.0
    m.node_tree.links.new(e.outputs[0], o.inputs[0])
    moves = []
    for i in range(14):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=12, ring_count=6)
        ob = bpy.context.object
        ob.data.materials.append(m)
        start, phase, size = TAU * frac(i, 0.381966), frac(i, 0.618034), 0.012 + 0.008 * frac(i, 0.4142)

        def move(t, ob=ob, start=start, phase=phase, size=size):
            # Each spark rises from the rim on a clockwise spiral and shrinks to nothing at both ends of its climb.
            u = (t + phase) % 1.0
            reach, angle = 0.46 + 0.14 * u, start - 1.1 * u
            ob.location = (reach * math.cos(angle), reach * math.sin(angle), 0.1)
            ob.scale = [max(0.0005, size * math.sin(math.pi * u) ** 0.6)] * 3

        moves.append(move)
    return moves


def shape_embersarcs(g, bpy):
    r, a = g.r(), g.a()
    light = 0.0
    # Radius, head (turns clockwise from 12 o'clock), length in degrees, full width, breaks (fractions of the length).
    for radius, head, length, width, breaks in ((0.47, 0.08, 110, 0.024, (0.38, 0.71)), (0.53, 0.44, 75, 0.020, (0.52,)),
                                                (0.59, 0.77, 45, 0.016, ())):
        span = length / 360.0
        behind = g.m("FRACT", g.sub(head, a))
        along = g.clamp(g.sub(1.0, g.m("DIVIDE", behind, span)))
        body = g.mul(stroke(g, g.sub(r, radius), width), g.m("POWER", along, 1.4))
        for b in breaks:
            body = g.mul(body, g.ss(g.m("ABSOLUTE", g.sub(behind, b * span)), 0.004, 0.009))
        hx, hy = radius * math.sin(TAU * head), radius * math.cos(TAU * head)
        node = g.m("SQRT", g.add(g.mul(g.sub(g.x, hx), g.sub(g.x, hx)), g.mul(g.sub(g.y, hy), g.sub(g.y, hy))))
        light = g.add(light, body, g.mul(g.sub(1.0, g.ss(node, 0.014, 0.022)), 1.1))
    g.emit(g.mul(light, 1.1))


def shape_sparks(g, bpy):
    t = g.T()
    r = g.r()
    z, w = loop(g, t, 0.5)
    cx, sy = unit(g)
    breath = g.ss(g.noise(1.8, w, z, detail=2, x=cx, y=sy), 0.38, 0.68)
    light = g.mul(g.gauss(r, 0.47, 0.02), g.add(0.05, g.mul(breath, 0.30)))
    for i in range(26):
        reach, angle = 0.47 + 0.12 * frac(i, 0.618034), TAU * frac(i, 0.381966)
        k, phase, size = 1 + i % 3, frac(i, 0.7548777), 0.8 + 0.4 * frac(i, 0.5698403)
        mx, my = reach * math.sin(angle), reach * math.cos(angle)
        c, s_ = math.cos(angle), math.sin(angle)
        dx, dy = g.sub(g.x, mx), g.sub(g.y, my)
        # Arms along the radius and across it.
        u = g.add(g.mul(dx, s_), g.mul(dy, c))
        v = g.sub(g.mul(dx, c), g.mul(dy, s_))
        long, thin = 0.034 * size, 0.006

        def arm(p, q):
            return g.m("EXPONENT", g.mul(g.add(g.mul(p, p, 1 / (long * long)), g.mul(q, q, 1 / (thin * thin))), -0.5))

        core = g.m("EXPONENT", g.mul(g.add(g.mul(u, u), g.mul(v, v)), -0.5 / (0.009 * 0.009)))
        star = g.add(arm(u, v), arm(v, u), g.mul(core, 1.2))
        beat = g.m("POWER", g.m("MAXIMUM", g.m("SINE", g.mul(g.add(g.mul(t, k), phase), TAU)), 0.0), 6.0)
        light = g.add(light, g.mul(star, beat, 2.2))
    g.emit(light)


def shape_sparksarcs(g, bpy):
    r = g.r()
    light = g.add(stroke(g, g.sub(r, 0.50), 0.016), stroke(g, g.sub(r, 0.58), 0.016))
    light = g.add(light, g.mul(stroke(g, g.sector(12, 0.0), 0.016), g.sub(1.0, g.ss(g.m("ABSOLUTE", g.sub(r, 0.50)), 0.016, 0.026))))
    light = g.add(light, g.mul(stroke(g, g.sector(8, 0.5), 0.016), g.sub(1.0, g.ss(g.m("ABSOLUTE", g.sub(r, 0.58)), 0.012, 0.022))))
    for turn in (1 / 16, 1 / 16 + 1 / 3, 1 / 16 + 2 / 3):
        cx, cy = 0.58 * math.sin(TAU * turn), 0.58 * math.cos(TAU * turn)
        d = g.m("SQRT", g.add(g.mul(g.sub(g.x, cx), g.sub(g.x, cx)), g.mul(g.sub(g.y, cy), g.sub(g.y, cy))))
        light = g.add(light, stroke(g, g.sub(d, 0.03), 0.016))
    g.emit(g.mul(light, 1.05))


def shape_rays(g, bpy):
    t = g.T()
    r = g.r()
    z, w = loop(g, t, 0.5)
    spoke = g.mul(g.add(g.m("FLOOR", g.mul(g.a(), 24)), 0.5), TAU / 24)
    n = g.noise(1.6, w, z, detail=2, x=g.m("COSINE", spoke), y=g.m("SINE", spoke))
    reach = g.add(0.50, g.mul(g.clamp(g.m("DIVIDE", g.sub(n, 0.36), 0.28)), 0.12))
    climb = g.clamp(g.m("DIVIDE", g.sub(r, 0.46), g.sub(reach, 0.46)))
    width = g.sub(0.024, g.mul(climb, 0.008))
    ray = g.gauss(g.sector(24, 0.0), 0.0, g.m("DIVIDE", width, 2.355))
    ray = g.mul(ray, g.ss(r, 0.44, 0.47), g.sub(1.0, g.ss(r, g.sub(reach, 0.05), reach)), g.sub(1.0, g.mul(climb, 0.45)))
    corona = g.mul(g.gauss(r, 0.46, 0.015), 0.9)
    g.emit(g.add(corona, g.mul(ray, 1.2)))


def shape_raysarcs(g, bpy):
    r, a = g.r(), g.a()
    odd = g.mul(g.m("FRACT", g.mul(g.m("FLOOR", g.mul(a, 12)), 0.5)), 2.0)
    reach = g.sub(0.62, g.mul(odd, 0.08))
    climb = g.clamp(g.m("DIVIDE", g.sub(r, 0.46), g.sub(reach, 0.46)))
    width = g.sub(0.024, g.mul(climb, 0.008))
    ray = g.gauss(g.sector(12, 0.0), 0.0, g.m("DIVIDE", width, 2.355))
    ray = g.mul(ray, g.ss(r, 0.452, 0.468), g.sub(1.0, g.ss(r, g.sub(reach, 0.02), reach)))
    g.emit(g.mul(g.add(ray, stroke(g, g.sub(r, 0.46), 0.016)), 1.1))


def shape_wisps(g, bpy):
    t = g.T()
    r = g.r()
    z, w = loop(g, t, 0.5)
    b = g.add(g.mul(g.a(), TAU), g.mul(g.m("LOGARITHM", g.m("MAXIMUM", r, 1e-3), math.e), 1.6))
    smoke = g.noise(2.2, w, g.add(z, g.mul(r, 3.0)), detail=3, warp=0.3, x=g.m("COSINE", b), y=g.m("SINE", b))
    g.emit(g.mul(g.ss(smoke, 0.45, 0.70), g.gauss(r, 0.53, 0.04), 1.4))


def shape_wispsarcs(g, bpy):
    r = g.r()
    pitch = 3.0
    climb = g.clamp(g.m("DIVIDE", g.sub(r, 0.46), 0.16))
    turn = g.mul(g.m("LOGARITHM", g.m("DIVIDE", g.m("MAXIMUM", r, 1e-3), 0.46), math.e), -3 * pitch / TAU)
    across = g.m("DIVIDE", g.sector(3, turn), math.sqrt(1 + pitch * pitch))
    width = g.sub(0.024, g.mul(climb, 0.008))
    strand = g.gauss(across, 0.0, g.m("DIVIDE", width, 2.355))
    strand = g.mul(strand, g.ss(r, 0.452, 0.468), g.sub(1.0, g.ss(r, 0.60, 0.62)), g.sub(1.0, g.mul(climb, 0.55)))
    g.emit(g.mul(strand, 1.15))


def shape_gauge(g, bpy):
    # Coverage of a ring with round ends: distance to the arc's centre line inside the span, to an end's centre outside it.
    r = g.r()
    cap = STROKE / 2
    end = math.radians(HALF_SPAN) - math.asin(cap / RING) - math.radians(0.25)
    signed = g.m("ABSOLUTE", g.sub(g.m("FRACT", g.add(g.a(), 0.5)), 0.5))
    inside = g.m("LESS_THAN", signed, end / TAU)
    ex, ey = RING * math.sin(end), RING * math.cos(end)
    ax = g.sub(g.m("ABSOLUTE", g.x), ex)
    ay = g.sub(g.y, ey)
    to_end = g.m("SQRT", g.add(g.mul(ax, ax), g.mul(ay, ay)))
    d = g.add(g.mul(inside, g.m("ABSOLUTE", g.sub(r, RING))), g.mul(g.sub(1.0, inside), to_end))
    g.emit(g.clamp(g.add(g.m("DIVIDE", g.sub(cap, d), 2.0 / STILL_RENDER), 0.5)))


def bake(work, out, names):
    import numpy as np
    from PIL import Image

    def read(path):
        with Image.open(path) as image:
            wide = image.mode.startswith("I")
            px = np.asarray(image if wide else image.convert("L"), np.float64)
        return px / (65535.0 if wide else 255.0)

    def linear(x):
        return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)

    def encode(x):
        return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.clip(x, 0, None) ** (1 / 2.4) - 0.055)

    def blur(x, sigma):
        k = np.arange(-int(3 * sigma) - 1, int(3 * sigma) + 2)
        k = np.exp(-0.5 * (k / sigma) ** 2)
        k /= k.sum()
        x = np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 0, x)
        return np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 1, x)

    def shrink(x, size):
        f = x.shape[0] // size
        return x.reshape(size, f, size, f).mean(axis=(1, 3))

    def ramp(v, a, b):
        u = np.clip((v - a) / (b - a), 0, 1)
        return u * u * (3 - 2 * u)

    def keep(size, outer):
        c = (np.arange(size) + 0.5) / size * 2 - 1
        r = np.hypot(*np.meshgrid(c, c))
        return ramp(r, *INNER) * (1 - ramp(r, *outer))

    def light(name, size, glow, outer):
        lin = linear(read(f"{work}/{name}.png"))
        if glow:
            lin = np.clip(lin + glow * blur(lin, lin.shape[0] / 40), 0, 1)
        return shrink(lin, size) * keep(size, outer)

    def save(alpha, path):
        a = np.round(np.clip(alpha, 0, 1) * 255).astype(np.uint8)
        rgba = np.zeros(a.shape + (4,), np.uint8)
        rgba[..., :3] = np.where(a[..., None] > 0, 255, 0)
        rgba[..., 3] = a
        Image.fromarray(rgba, "RGBA").save(path, optimize=True)

    fade = np.clip(np.minimum(np.arange(CELL), np.arange(CELL)[::-1]) / 3.0, 0, 1)
    window = fade[:, None] * fade[None, :]
    for name in names:
        if name == "Gauge":
            save(shrink(linear(read(f"{work}/Gauge00.png")), GAUGE), f"{out}/Power/Gauge.png")
        elif name in STILLS:
            save(encode(light(f"{name}00", ARCS, STILL_GLOW, OUTER_STILL)), f"{out}/Energy/{name}.png")
        else:
            cells = [np.round(np.clip(encode(light(f"{name}{f:02d}", CELL, FLOW_GLOW, OUTER) * window), 0, 1) * 255) / 255
                     for f in range(FRAMES)]
            means = [c.mean() for c in cells]
            first = min(range(FRAMES), key=lambda f: abs(means[f] - sum(means) / FRAMES))
            sheet = np.zeros((CELL * (FRAMES // COLUMNS), CELL * COLUMNS))
            for i in range(FRAMES):
                y, x = divmod(i, COLUMNS)
                sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = cells[(first + i) % FRAMES]
            save(sheet, f"{out}/Energy/{name}.png")


def main():
    import argparse
    import contextlib
    import importlib.util
    import os
    import shutil
    import subprocess
    import tempfile
    from pathlib import Path

    root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--work", type=Path, help="keep the full-size renders here")
    parser.add_argument("--out", type=Path, default=root / "Media/Textures/Medallions", help="writes Energy/ and Power/ here")
    parser.add_argument("--only", help="comma-separated names to render, such as Embers,EmbersArcs,Gauge")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    names = args.only.split(",") if args.only else [*CHARACTERS, *STILLS]
    unknown = sorted(set(names) - set(CHARACTERS) - set(STILLS))
    if unknown:
        parser.error("unknown names: " + ", ".join(unknown))
    # The bake needs NumPy and Pillow; find out before Blender spends minutes rendering.
    missing = [module for module in ("numpy", "PIL") if importlib.util.find_spec(module) is None]
    if missing:
        parser.error("the bake needs " + " and ".join(missing) + " in this Python")
    for folder in ("Energy", "Power"):
        (args.out / folder).mkdir(parents=True, exist_ok=True)
    # The full-size renders stay only where --work names; otherwise they go with their temporary folder, bake or fail.
    with contextlib.nullcontext(args.work) if args.work else tempfile.TemporaryDirectory(prefix="crest-energy-") as temporary:
        work = Path(temporary)
        work.mkdir(parents=True, exist_ok=True)
        for name in names:
            subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", "render", name,
                            str(work)], check=True, stdout=subprocess.DEVNULL)
        bake(work, args.out, names)
    print(args.out)


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["render"]:
        rest = sys.argv[sys.argv.index("--") + 2:]
        scene(rest[0], rest[1])
    else:
        main()
