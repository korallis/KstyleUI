"""mist.py: Blender 5.3, headless. Render one of the mage's buff bands as steady spell mist with EEVEE, frame by frame.

The mist lies along its arc of the crest's ring in hub units (the ring is 150 across), where
KstyleUI_ActionBars/SlabRanged.lua seats the band, and an orthographic camera frames the band's square window, so the
status bar over the picture still drains along the arc. Its light is a soft band on the ring's outer edge, a fine line
of rime or arcane light along that edge and noise that drifts slowly along the arc. The loop is seamless: every noise
field is the blend of two fields one period apart, as aura.py blends its flames. Tools/media/forge/mists.py runs this
and bakes the frames into the game's still and flip-book.

    blender -b --factory-startup --python-exit-code 1 --python mist.py -- PIECE OUT --palette JSON [--frames 16] [--size 512]

PIECE is one of the names in PIECES below. --palette is a JSON list of [stop, "rrggbb"] from dark to bright; a palette of
black to white renders the light alone, for the still the crest tints.
"""
import argparse
import json
import math
import sys
import time
from pathlib import Path

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
ap = argparse.ArgumentParser()
ap.add_argument("piece")
ap.add_argument("out")
ap.add_argument("--palette", required=True)
ap.add_argument("--frames", type=int, default=16)
ap.add_argument("--size", type=int, default=512)
args = ap.parse_args(argv)

# name: (window centre x, y and side in hub units, from SlabRanged.lua's BAND table; arc start and end in degrees
# anticlockwise from three o'clock; motes: arcane sparks drifting in the mist, else frost glints on the rime)
PIECES = {
    "ArmorFrost": (-37, 51, 64, 99, 150, False),
    "ArmorArcane": (-37, 51, 64, 99, 150, True),
    # Arcane Intellect on the lower right band stops at 330 degrees, short of the right band's fuse, which reaches to 336
    "Runes": (46, -47, 64, 288, 330, True),
}
EDGE = 75.0   # the ring's outer edge, where the rime lies
CORE = 76.5   # the mist's densest radius, lying on the edge and spilling past it
FEATHER = 9.0  # degrees over which the mist thins out at each end of its arc

cx, cy, side, a0, a1, motes = PIECES[args.piece]
out = Path(args.out)
out.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

bpy.ops.mesh.primitive_plane_add(size=400.0)
card = bpy.context.active_object
cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = side
cam = bpy.data.objects.new("cam", cam_data)
cam.location = (cx, cy, 50)
scene.collection.objects.link(cam)
scene.camera = cam
world = bpy.data.worlds.new("black")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0, 0, 0, 1)
scene.world = world

mat = bpy.data.materials.new("mist")
mat.use_nodes = True
nt = mat.node_tree
N, L = nt.nodes, nt.links
for n in list(N):
    N.remove(n)


def node(kind, **props):
    n = N.new(kind)
    for k, val in props.items():
        setattr(n, k, val)
    return n


def feed(sock, val):
    if isinstance(val, (int, float, tuple)):
        sock.default_value = val
    else:
        L.new(val, sock)


def m(op, a, b=None):
    n = node("ShaderNodeMath", operation=op)
    feed(n.inputs[0], a)
    if b is not None:
        feed(n.inputs[1], b)
    return n.outputs[0]


def xyz(x, y, z=0.0):
    n = node("ShaderNodeCombineXYZ")
    feed(n.inputs[0], x)
    feed(n.inputs[1], y)
    feed(n.inputs[2], z)
    return n.outputs[0]


def smooth(x, lo, hi):
    n = node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP", clamp=True)
    feed(n.inputs["Value"], x)
    n.inputs["From Min"].default_value = lo
    n.inputs["From Max"].default_value = hi
    return n.outputs["Result"]


def gauss(x, c, w):
    d = m("DIVIDE", m("SUBTRACT", x, c), w)
    return m("EXPONENT", m("MULTIPLY", m("MULTIPLY", d, d), -0.5))


def mix(t, a, b):
    n = node("ShaderNodeMix", data_type="FLOAT")
    feed(n.inputs["Factor"], t)
    L.new(a, n.inputs[2])
    L.new(b, n.inputs[3])
    return n.outputs[0]


tnode = node("ShaderNodeValue")
T = tnode.outputs[0]
co = node("ShaderNodeTexCoord").outputs["Object"]
sep = node("ShaderNodeSeparateXYZ")
L.new(co, sep.inputs[0])
X, Y = sep.outputs[0], sep.outputs[1]
R = m("SQRT", m("ADD", m("MULTIPLY", X, X), m("MULTIPLY", Y, Y)))
A = m("FLOORED_MODULO", m("DEGREES", m("ARCTAN2", Y, X)), 360.0)
S = m("MULTIPLY", m("RADIANS", A), CORE)  # hub units along the arc


def drifting(su, ru, drift, wspeed, scale, detail, rough):
    """Noise over the arc (su hub units along it, ru across it) drifting drift noise units along the arc each loop and
    turning wspeed in its fourth dimension, blended with the same field one loop back so frame 16 runs into frame 1."""
    fields = []
    for back in (0.0, -1.0):
        tt = m("ADD", T, back)
        n = node("ShaderNodeTexNoise", noise_dimensions="4D")
        L.new(xyz(m("ADD", m("DIVIDE", S, su), m("MULTIPLY", tt, drift)), m("DIVIDE", R, ru)), n.inputs["Vector"])
        feed(n.inputs["W"], m("MULTIPLY", tt, wspeed))
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        fields.append(n.outputs["Fac"])
    return mix(T, fields[0], fields[1])


def sparks(cells, scale, drift):
    """A Voronoi field of small points scrolling along the arc, one cell per loop, blended one loop back as above."""
    dots = []
    for back in (0.0, -1.0):
        vor = node("ShaderNodeTexVoronoi", voronoi_dimensions="2D", feature="F1")
        vor.inputs["Scale"].default_value = 1.0
        vor.inputs["Randomness"].default_value = 1.0
        L.new(xyz(m("ADD", m("DIVIDE", S, cells), m("MULTIPLY", m("ADD", T, back), drift)), m("DIVIDE", R, cells)), vor.inputs["Vector"])
        dots.append(m("SUBTRACT", 1.0, smooth(vor.outputs["Distance"], 0.0, scale)))
    return mix(T, dots[0], dots[1])


arc = m("MULTIPLY", smooth(A, a0, a0 + FEATHER), m("SUBTRACT", 1.0, smooth(A, a1 - FEATHER, a1)))
# the mist: densest on the ring's edge, a thinner veil spilling out past it, none deep inside the band
body = m("ADD", gauss(R, CORE, 3.8), m("MULTIPLY", gauss(R, EDGE + 7.0, 3.0), 0.5))
body = m("MULTIPLY", body, smooth(R, 64.0, 70.0))
cloud = drifting(9.0, 5.0, 0.55, 0.35, 1.0, 3.0, 0.5)
wisps = drifting(4.0, 2.5, 0.9, 0.6, 1.0, 2.0, 0.45)
mist = m("MULTIPLY", body, m("ADD", 0.1, m("ADD", m("MULTIPLY", smooth(cloud, 0.38, 0.72), 0.6), m("MULTIPLY", smooth(wisps, 0.5, 0.8), 0.25))))
# a fine line along the ring's edge, broken by the slow cloud so it glints rather than draws a stroke
rime = m("MULTIPLY", gauss(R, EDGE, 0.55), m("ADD", 0.35, m("MULTIPLY", smooth(cloud, 0.45, 0.7), 0.65)))
if motes:
    glints = m("MULTIPLY", sparks(5.5, 0.11, 1.0), m("ADD", gauss(R, CORE, 3.0), m("MULTIPLY", gauss(R, EDGE + 4.0, 3.0), 0.6)))
else:
    glints = m("MULTIPLY", sparks(3.2, 0.13, 0.5), gauss(R, EDGE, 1.1))
I = m("MULTIPLY", arc, m("ADD", m("ADD", m("MULTIPLY", mist, 0.75), m("MULTIPLY", rime, 0.75)), m("MULTIPLY", glints, 0.9)))
I = m("MINIMUM", I, 1.0)


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


ramp = node("ShaderNodeValToRGB")
els = ramp.color_ramp.elements
stops = json.loads(args.palette)
while len(els) < len(stops):
    els.new(0.5)
for el, (pos, hexv) in zip(els, stops):
    el.position = pos
    el.color = tuple(srgb_to_linear(int(hexv[i:i + 2], 16) / 255.0) for i in (0, 2, 4)) + (1.0,)  # the ramp works in linear light
L.new(I, ramp.inputs["Fac"])
emit = node("ShaderNodeEmission")
L.new(ramp.outputs["Color"], emit.inputs["Color"])
outn = node("ShaderNodeOutputMaterial")
L.new(emit.outputs[0], outn.inputs["Surface"])
card.data.materials.append(mat)

scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.render.resolution_x = scene.render.resolution_y = args.size
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
t0 = time.time()
for i in range(args.frames):
    T.default_value = i / args.frames
    scene.render.filepath = str(out / f"{args.piece}_{i:02d}.png")
    bpy.ops.render.render(write_still=True)
print("MIST", args.piece, args.frames, "frames", f"{time.time() - t0:.1f}s")
