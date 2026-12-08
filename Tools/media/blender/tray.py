"""Blender scenes for the cooldown tray's art: the Vigil statue, the tray's body, its centre inlay and the clock's plate.

    blender --background --factory-startup --python-exit-code 1 --python Tools/media/blender/tray.py -- \
        OUT STEEL GILT [SAMPLES]

Tools/media/tray_art.py runs this with Blender 5.3 and bakes what it writes (Statue.png, Body.png, Plate.png and
Inlay.png in OUT) into Media/Textures/Medallions/Tray/. STEEL and GILT are Core/Tokens.lua's steelDim and gilt as hex.
Cycles on the CPU with a fixed seed, an adaptive threshold of 0.02 and the denoiser, a transparent film and the
Standard view, all orthographic along +y. Every part is a primitive, a metaball, a lathe or a shape from a few points;
nothing is sculpted or downloaded. One Blender unit is ten tray units.
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = Path(ARGS[0])
SAMPLES = int(ARGS[3]) if len(ARGS) > 3 else 128

# The statue's frame is generous: the bake crops it to its silhouette and fits that to the cap's quad.
STATUE_RENDER, STATUE_VIEW, STATUE_AIM = 1536, 10.4, (0.2, 3.8)
# The plinth runs from under the wing's tip to under the tray's end, its top at the tray's bottom line (z = 1).
PLINTH = (-4.75, 3.75)
# The tray's body is 4 units tall here (40 on screen); its render covers the left end and a run of the middle.
BODY_HEIGHT, BODY_VIEW = 4.0, 4.0
# The clock's plate is 1.8 tall (18 on screen) with pointed ends half as long.
PLATE_HEIGHT, PLATE_TIP = 1.8, 0.62
# The body and plate run this far right, well past their renders, so glossy bounces near their open right ends never
# reach the columns the camera sees, and every column of the middle matches.
RUN = 40.0


def hex_linear(hexa):
    c = [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


STEEL, GILT = hex_linear(ARGS[1]), hex_linear(ARGS[2])


def scaled(colour, share):
    return tuple(min(1.0, v * share) for v in colour)


def reset(width, height):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.02
    scene.cycles.use_denoising = True
    scene.cycles.seed = 0
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "16"
    scene.view_settings.view_transform = "Standard"
    sky(scene)
    return scene


def sky(scene):
    """A world dark below and cool grey above, so metal facing up catches a soft sheen."""
    world = bpy.data.worlds.new("sky")
    scene.world = world
    nodes, links = world.node_tree.nodes, world.node_tree.links
    coord, split = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ")
    height, ramp = nodes.new("ShaderNodeMapRange"), nodes.new("ShaderNodeValToRGB")
    height.inputs["From Min"].default_value = -1
    ramp.color_ramp.elements[0].position = 0.35
    ramp.color_ramp.elements[0].color = (0.05, 0.055, 0.07, 1)
    ramp.color_ramp.elements[1].color = (0.6, 0.66, 0.78, 1)
    links.new(coord.outputs["Generated"], split.inputs[0])
    links.new(split.outputs["Z"], height.inputs["Value"])
    links.new(height.outputs["Result"], ramp.inputs[0])
    links.new(ramp.outputs[0], nodes["Background"].inputs["Color"])
    nodes["Background"].inputs["Strength"].default_value = 0.35


def material(name, base, rough, edge=0.0, brushed=0.0, occlusion=True):
    """Metal of a base colour: darkened in its crevices, its convex edges lifted, or brushed along x."""
    m = bpy.data.materials.new(name)
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Metallic"].default_value = 1.0
    shader.inputs["Roughness"].default_value = rough
    colour = nodes.new("ShaderNodeRGB")
    colour.outputs[0].default_value = base + (1,)
    out = colour.outputs[0]
    if brushed:
        # A noise read from z alone, so every column is the same and the body's middle stretches without a seam.
        coord, split, noise = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ"), nodes.new("ShaderNodeTexNoise")
        noise.noise_dimensions = "1D"
        noise.inputs["Scale"].default_value = 60
        noise.inputs["Detail"].default_value = 6
        spread = nodes.new("ShaderNodeMapRange")
        spread.inputs["To Min"].default_value = rough - brushed
        spread.inputs["To Max"].default_value = rough + brushed
        links.new(coord.outputs["Object"], split.inputs[0])
        links.new(split.outputs["Z"], noise.inputs["W"])
        links.new(noise.outputs["Fac"], spread.inputs["Value"])
        links.new(spread.outputs["Result"], shader.inputs["Roughness"])
    if occlusion:
        ao, shade = nodes.new("ShaderNodeAmbientOcclusion"), nodes.new("ShaderNodeMix")
        ao.inputs["Distance"].default_value = 0.25
        ao.only_local = True
        shade.data_type, shade.blend_type = "RGBA", "MULTIPLY"
        shade.inputs["Factor"].default_value = 0.85
        links.new(out, shade.inputs[6])
        links.new(ao.outputs["AO"], shade.inputs[7])
        out = shade.outputs[2]
    if edge:
        geometry, ramp, strength, lift = (nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeValToRGB"),
                                          nodes.new("ShaderNodeMath"), nodes.new("ShaderNodeMix"))
        ramp.color_ramp.elements[0].position = 0.52
        ramp.color_ramp.elements[1].position = 0.62
        strength.operation = "MULTIPLY"
        strength.inputs[1].default_value = edge
        lift.data_type, lift.blend_type = "RGBA", "SCREEN"
        lift.inputs[7].default_value = tuple(min(1, v * 2.2 + 0.08) for v in base) + (1,)
        links.new(geometry.outputs["Pointiness"], ramp.inputs[0])
        links.new(ramp.outputs[0], strength.inputs[0])
        links.new(strength.outputs[0], lift.inputs["Factor"])
        links.new(out, lift.inputs[6])
        out = lift.outputs[2]
    links.new(out, shader.inputs["Base Color"])
    return m


def matte(name, base):
    m = bpy.data.materials.new(name)
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = base + (1,)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    return m


def link(scene, ob, parent=None):
    scene.collection.objects.link(ob)
    ob.parent = parent
    return ob


def empty(scene, name, parent=None):
    return link(scene, bpy.data.objects.new(name, None), parent)


def mesh_object(scene, name, bm, mat, parent=None, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        me.shade_smooth()
    me.materials.append(mat)
    return link(scene, bpy.data.objects.new(name, me), parent)


def bevel(ob, width, segments=3):
    b = ob.modifiers.new("bevel", "BEVEL")
    b.width, b.segments, b.limit_method = width, segments, "ANGLE"
    return ob


def block(scene, name, x, z, y, mat, bev=0.0, segments=3, parent=None):
    """A box from its x, z and y spans, bevelled when asked."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co.x = x[0] if v.co.x < 0 else x[1]
        v.co.z = z[0] if v.co.z < 0 else z[1]
        v.co.y = y[0] if v.co.y < 0 else y[1]
    ob = mesh_object(scene, name, bm, mat, parent, smooth=False)
    return bevel(ob, bev, segments) if bev else ob


def ring(scene, name, radius, depth, mat, parent, location, thickness=0.03):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=96, radius1=radius, radius2=radius * 0.96, depth=depth)
    ob = mesh_object(scene, name, bm, mat, parent)
    ob.location = location
    ob.modifiers.new("solid", "SOLIDIFY").thickness = thickness
    return ob


def camera(scene, centre, width):
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", width
    cam.location = (centre[0], -20, centre[1])
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.collection.objects.link(cam)
    scene.camera = cam


def area(scene, name, location, energy, colour, size, aim):
    lamp = bpy.data.lights.new(name, "AREA")
    lamp.energy, lamp.color, lamp.size = energy, colour, size
    ob = link(scene, bpy.data.objects.new(name, lamp))
    ob.location = location
    track = ob.constraints.new("TRACK_TO")
    track.target = aim
    track.track_axis, track.up_axis = "TRACK_NEGATIVE_Z", "UP_Y"


def sun(scene, name, rotation, energy, colour):
    lamp = bpy.data.lights.new(name, "SUN")
    lamp.energy, lamp.color, lamp.angle = energy, colour, math.radians(8)
    ob = link(scene, bpy.data.objects.new(name, lamp))
    ob.rotation_euler = tuple(math.radians(a) for a in rotation)


def render(scene, name):
    scene.render.filepath = str(OUT / name)
    bpy.ops.render.render(write_still=True)


def body_metaball(scene, parent, mat):
    """Chest, shoulders, sleeves flaring to the hands on the hilt and a hood whose opening a negative ball cuts."""
    meta = bpy.data.metaballs.new("body")
    meta.resolution = meta.render_resolution = 0.035
    meta.threshold = 0.5
    holder = link(scene, bpy.data.objects.new("body", meta))

    def ball(co, radius, size=(1, 1, 1), kind="ELLIPSOID", negative=False):
        element = meta.elements.new(type=kind)
        element.co, element.radius, element.use_negative = co, radius, negative
        element.size_x, element.size_y, element.size_z = size
        element.stiffness = 2.0

    ball((0.0, 0.0, 2.55), 0.5, (0.85, 1.0, 0.9))
    ball((0.02, 0.0, 3.1), 0.58, (0.8, 1.1, 0.85))
    hands = Vector((0.6, -0.02, 2.86))
    for y in (-0.38, 0.38):
        ball((-0.02, y, 3.2), 0.3, (1.0, 1.0, 0.85))
        shoulder, elbow = Vector((0.0, y, 3.1)), Vector((0.22, y * 0.95, 2.56))
        wrist = hands + Vector((0, y * 0.2, 0))
        for i in range(5):
            t = i / 4
            ball(tuple(shoulder.lerp(elbow, t)), 0.15 * 1.15, kind="BALL")
            ball(tuple(elbow.lerp(wrist, t)), 0.14 * 1.2 * (1.0 + 0.9 * t * t), kind="BALL")
    ball(tuple(hands), 0.2, (1.1, 1.2, 1.0))
    ball((0.02, 0.0, 3.72), 0.4, (1.05, 0.92, 1.15))
    ball((-0.12, 0.0, 3.82), 0.28, (1.0, 0.9, 1.1))
    ball((0.3, -0.02, 3.68), 0.22, (0.9, 0.9, 1.25), negative=True)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(holder.evaluated_get(depsgraph))
    bpy.data.objects.remove(holder)
    me.shade_smooth()
    me.materials.append(mat)
    return link(scene, bpy.data.objects.new("torso", me), parent)


def robe_radius(z, angle):
    """The robe's radius at a height and an angle: a bell from the waist (2.7) to the hem (1.0) with eleven sharp folds
    that deepen toward the hem, fuller in front."""
    u = (2.7 - z) / 1.7
    radius = 0.36 + 0.58 * max(0.0, u) ** 1.5
    fold = 1 - abs(((angle * 11 / (2 * math.pi) + 0.18 * math.sin(angle * 3)) % 1) * 2 - 1)
    front = 1.0 + 0.12 * max(0.0, math.cos(angle)) * u
    return radius * (1 + (0.08 + 0.15 * u) * (fold - 0.5) * min(1.0, u * 1.6)) * front


def robe(scene, parent, mat, segments=132, rings=18):
    bm = bmesh.new()
    loops = []
    for j in range(rings):
        z = 1.0 + 1.7 * j / (rings - 1)
        loop = []
        for i in range(segments):
            angle = 2 * math.pi * i / segments
            r = robe_radius(z, angle)
            loop.append(bm.verts.new((r * math.cos(angle), 1.05 * r * math.sin(angle), z)))
        loops.append(loop)
    for lower, upper in zip(loops, loops[1:]):
        for i in range(segments):
            bm.faces.new((lower[i], lower[(i + 1) % segments], upper[(i + 1) % segments], upper[i]))
    bm.faces.new(tuple(reversed(loops[0])))
    bm.faces.new(tuple(loops[-1]))
    bm.normal_update()
    mesh_object(scene, "robe", bm, mat, parent)
    return sum(robe_radius(1.0, 2 * math.pi * i / segments) for i in range(segments)) / segments


def sword(scene, parent, steel, gilt, grip_mat):
    """Point down before the robe, the hands on its hilt: a ridged blade, a curved gilt guard, a grip and a pommel."""
    root = empty(scene, "sword", parent)
    bm = bmesh.new()
    outline = [(0, 0.0), (0.075, 0.12), (0.07, 1.25), (0.0, 1.34), (-0.07, 1.25), (-0.075, 0.12)]
    front = [bm.verts.new((x, -0.02, z)) for x, z in outline]
    back = [bm.verts.new((x, 0.02, z)) for x, z in outline]
    ridge_front, ridge_back = bm.verts.new((0, -0.05, 0.7)), bm.verts.new((0, 0.05, 0.7))
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((front[i], front[j], ridge_front))
        bm.faces.new((back[j], back[i], ridge_back))
        bm.faces.new((front[j], front[i], back[i], back[j]))
    mesh_object(scene, "blade", bm, steel, root, smooth=False)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co.x, v.co.y, v.co.z = v.co.x * 0.5, v.co.y * 0.06, v.co.z * 0.05 + 0.06 * (v.co.x * 1.0) ** 2
    guard = bevel(mesh_object(scene, "guard", bm, gilt, root), 0.012)
    guard.location, guard.rotation_euler = (0, 0, -0.02), (0, math.radians(180), 0)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=0.035, radius2=0.03, depth=0.22)
    mesh_object(scene, "grip", bm, grip_mat, root).location = (0, 0, -0.16)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=0.06)
    mesh_object(scene, "pommel", bm, gilt, root).location = (0, 0, -0.3)
    root.location = (0.66, -0.02, 3.0)
    root.rotation_euler = (0, math.radians(188), 0)
    root.scale = (1.15, 1.15, 1.05)


def feather(scene, name, length, width, mat, parent, bend, segments=12):
    """Two vanes about a raised shaft, full from a third along and rounding to a point at the tip."""
    bm = bmesh.new()
    rows = []
    for i in range(segments + 1):
        t = i / segments
        w = max(0.004, width * math.sin(math.pi * min(1.0, t ** 0.6)) ** 0.45 if t < 1 else 0.004)
        x, rise, thick = length * t, bend * t * t, 0.012 * (1 - 0.6 * t)
        rows.append([bm.verts.new((x, -0.004, rise - w * 0.85)), bm.verts.new((x, -thick - 0.01, rise)),
                     bm.verts.new((x, -0.004, rise + w)), bm.verts.new((x, thick, rise))])
    for a, b in zip(rows, rows[1:]):
        for k in range(4):
            bm.faces.new((a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4]))
    bm.faces.new(tuple(reversed(rows[0])))
    bm.faces.new(tuple(rows[-1]))
    bm.normal_update()
    return mesh_object(scene, name, bm, mat, parent)


def wing_curve(scene, name, root, points, depth, lift, mat, taper=None):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(1)
    (p0, p1, p2), (a, b) = points, spline.bezier_points
    a.co, a.handle_left = (p0.x, depth, p0.y + lift), (p0.x, depth, p0.y - 0.3 + lift)
    a.handle_right = (p1.x * 0.66, depth, p1.y * 0.66 + lift)
    b.co = (p2.x + 0.25, depth, p2.y - 0.05 + lift)
    b.handle_left = (p1.x * 0.66 + p2.x * 0.34, depth, p1.y * 0.66 + p2.y * 0.34 + lift)
    b.handle_right = (p2.x + 0.5, depth, p2.y - 0.1 + lift)
    curve.bevel_resolution, curve.resolution_u = 4, 24
    if taper:
        curve.bevel_depth = 0.09
        shape = bpy.data.curves.new(name + ".taper", "CURVE")
        line = shape.splines.new("POLY")
        line.points.add(2)
        for point, co in zip(line.points, ((0, 1.4, 0, 1), (0.6, 1.0, 0, 1), (1, 0.15, 0, 1))):
            point.co = co
        curve.taper_object = link(scene, bpy.data.objects.new(name + ".taper", shape))
    else:
        curve.bevel_depth = 0.028
    curve.materials.append(mat)
    return link(scene, bpy.data.objects.new(name, curve), root)


# Feather layers from the flight feathers to the smallest coverts: how many, where along the arm, how long, how wide,
# the angle each points (degrees above straight back, from the shoulder's to the tip's) and how far in front.
WING_LAYERS = (
    (16, (0.0, 1.0), (2.1, 1.6), 0.24, (-96, 42), 0.00),
    (13, (0.03, 0.95), (1.3, 0.95), 0.22, (-90, 24), -0.035),
    (11, (0.06, 0.92), (0.75, 0.5), 0.2, (-80, 8), -0.07),
    (9, (0.1, 0.88), (0.4, 0.28), 0.17, (-70, -8), -0.10),
)


def wing(scene, name, parent, mat, gilt):
    """A raised wing in its own plane (x back, z up): layered feathers hang from an arm that rises over the shoulder
    and sweeps back, its leading edge a gilt line."""
    root = empty(scene, name, parent)
    arm = (Vector((0.0, 0.0)), Vector((-0.6, 2.0)), Vector((-2.3, 2.75)))
    k = 0
    for count, (t0, t1), (l0, l1), width, (a0, a1), depth in WING_LAYERS:
        for i in range(count):
            f = i / (count - 1)
            t = t0 + (t1 - t0) * f
            at = arm[0] * (1 - t) ** 2 + arm[1] * 2 * (1 - t) * t + arm[2] * t * t
            length = l0 + (l1 - l0) * f
            angle = math.radians(a0 + (a1 - a0) * f ** 1.3)
            ob = feather(scene, "%s.%d" % (name, k), length, width * (0.7 + 0.3 * length / 2.1), mat, root, -0.06 * length)
            ob.location = (at.x, depth - 0.012 * i, at.y)
            ob.rotation_euler = (0, angle + math.pi, 0)
            k += 1
    wing_curve(scene, name + ".arm", root, arm, -0.11, 0.0, mat, taper=True)
    wing_curve(scene, name + ".edge", root, arm, -0.17, 0.07, gilt)
    return root


def statue():
    """The Vigil: a hooded winged guardian in a bell robe, both hands on a sword held point down before it, one wing
    raised and swept back and the other behind it, on a long moulded plinth whose top is the tray's bottom line. It
    faces right, for the tray's left end."""
    scene = reset(STATUE_RENDER, STATUE_RENDER)
    silver = material("silver", scaled(STEEL, 1.7), 0.46, edge=0.5)
    plume = material("plume", scaled(STEEL, 1.45), 0.44, edge=0.5)
    plume_far = material("plumeFar", scaled(STEEL, 0.7), 0.62, edge=0.3)
    plinth_steel = material("plinth", scaled(STEEL, 0.22), 0.42, edge=0.9)
    blade = material("blade", scaled(STEEL, 0.9), 0.22, occlusion=False)
    gilt = material("gilt", GILT, 0.28)
    hollow = matte("hollow", (0.003, 0.003, 0.004))
    aim = empty(scene, "aim")
    aim.location = (0, 0, 3.0)
    figure = empty(scene, "figure")
    body_metaball(scene, figure, silver)
    hem = robe(scene, figure, silver)
    ring(scene, "hem", hem * 1.1, 0.08, gilt, figure, (0.0, 0.0, 1.05)).scale = (1.0, 1.05, 1.0)
    ring(scene, "belt", 0.385, 0.06, gilt, figure, (0.0, 0.0, 2.55))
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=0.2)
    face = mesh_object(scene, "face", bm, hollow, figure)
    face.location, face.scale = (0.12, -0.02, 3.68), (1.0, 0.9, 1.15)
    sword(scene, figure, blade, gilt, silver)
    near = wing(scene, "near", figure, plume, gilt)
    near.location, near.rotation_euler = (-0.22, -0.36, 3.15), (0, math.radians(-7), math.radians(14))
    near.scale = (0.8, 0.8, 0.8)
    far = wing(scene, "far", figure, plume_far, gilt)
    far.location, far.rotation_euler = (0.02, 0.36, 3.4), (math.radians(-4), math.radians(-24), math.radians(-6))
    far.scale = (0.8, 0.8, 0.8)
    figure.rotation_euler = (0, 0, math.radians(-30))
    figure.location, figure.scale = (0.7, 0, -0.32), (1.32, 1.32, 1.32)
    left, right = PLINTH
    block(scene, "base", (left + 0.05, right), (0.0, 0.26), (-0.575, 0.575), plinth_steel, 0.03)
    block(scene, "torus", (left + 0.12, right), (0.26, 0.36), (-0.525, 0.525), plinth_steel, 0.045)
    block(scene, "die", (left + 0.25, right), (0.36, 0.84), (-0.475, 0.475), plinth_steel, 0.02)
    block(scene, "band", (left + 0.22, right), (0.58, 0.63), (-0.485, 0.485), gilt, 0.008)
    block(scene, "cornice", (left + 0.12, right), (0.84, 1.0), (-0.54, 0.54), plinth_steel, 0.03)
    area(scene, "key", (5.0, -7.0, 7.0), 1000, (1.0, 0.93, 0.82), 4.0, aim)
    area(scene, "rim", (-5.5, 5.0, 6.0), 2600, (0.62, 0.76, 1.0), 3.0, aim)
    area(scene, "back", (5.0, 5.5, 4.0), 250, (0.8, 0.86, 1.0), 2.5, aim)
    area(scene, "fill", (-4.0, -7.0, 1.5), 220, (0.8, 0.86, 1.0), 5.0, aim)
    camera(scene, STATUE_AIM, STATUE_VIEW)
    render(scene, "Statue.png")


def tray_materials():
    return (material("rail", scaled(STEEL, 0.85), 0.4, brushed=0.08),
            material("floor", scaled(STEEL, 0.1), 0.5, brushed=0.12),
            material("gilt", GILT, 0.38, occlusion=False))


def suns(scene, fill=0.0):
    # Suns light every x alike, so the middle columns of a render stretch without a seam. The front light, from behind
    # the camera, lifts every flat face toward it, so the rails read as steel bands against the dark floor.
    sun(scene, "key", (40, 0, 0), 3.2, (1.0, 0.94, 0.84))
    sun(scene, "front", (90, 0, 0), 0.35, (0.96, 0.96, 1.0))
    sun(scene, "rim", (-140, 0, 0), 2.0, (0.66, 0.78, 1.0))
    if fill:
        sun(scene, "fill", (140, 0, 0), fill, (1.0, 0.94, 0.84))


def rod(scene, name, start, end, radius, mat):
    """A gilt line from one point to another in the xz plane, just in front of the floor."""
    a, b = Vector(start), Vector(end)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=radius, radius2=radius, depth=(b - a).length)
    ob = mesh_object(scene, name, bm, mat)
    ob.location = (a + b) / 2
    ob.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return ob


def body():
    """The tray's body: a dark brushed floor between two bevelled steel rails, each lined with gilt on its inner edge,
    closed at the left by an end post lined the same way; 40 units square, the end and a run of the middle."""
    scene = reset(1024, 1024)
    rail, floor, gilt = tray_materials()
    block(scene, "floor", (0.2, RUN), (0.3, 3.7), (0.12, 0.4), floor)
    block(scene, "top", (0.0, RUN), (3.58, BODY_HEIGHT), (-0.16, 0.4), rail, 0.09, 4)
    block(scene, "bottom", (0.0, RUN), (0.0, 0.42), (-0.16, 0.4), rail, 0.09, 4)
    block(scene, "end", (0.0, 0.46), (0.0, BODY_HEIGHT), (-0.18, 0.4), rail, 0.09, 4)
    rod(scene, "giltTop", (0.5, 0.02, 3.52), (RUN, 0.02, 3.52), 0.045, gilt)
    rod(scene, "giltBottom", (0.5, 0.02, 0.48), (RUN, 0.02, 0.48), 0.045, gilt)
    rod(scene, "giltEnd", (0.53, 0.02, 0.48), (0.53, 0.02, 3.52), 0.045, gilt)
    suns(scene)
    camera(scene, (BODY_VIEW / 2, BODY_HEIGHT / 2), BODY_VIEW)
    render(scene, "Body.png")


def prism(scene, name, outline, depth, mat, bev):
    bm = bmesh.new()
    front = [bm.verts.new((x, depth[0], z)) for x, z in outline]
    back = [bm.verts.new((x, depth[1], z)) for x, z in outline]
    bm.faces.new(front)
    bm.faces.new(tuple(reversed(back)))
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((front[j], front[i], back[i], back[j]))
    bm.normal_update()
    return bevel(mesh_object(scene, name, bm, mat, smooth=False), bev, 4)


def plate_outline(inset):
    """The plate's left end, a point at mid-height, and its run to the right, shrunk by an inset."""
    half = PLATE_HEIGHT / 2 - inset
    tip = PLATE_TIP - inset * 0.9
    mid = PLATE_HEIGHT / 2
    return [(inset * 1.2, mid), (tip, mid + half), (RUN, mid + half), (RUN, mid - half), (tip, mid - half)]


def plate():
    """The clock's plate: a raised steel rim round a dark field, a gilt line between them, pointed at the left end;
    18 units square, the end and a run of the middle."""
    scene = reset(1024, 1024)
    rail, floor, gilt = tray_materials()
    prism(scene, "rim", plate_outline(0.0), (-0.12, 0.3), rail, 0.07)
    prism(scene, "field", plate_outline(0.2), (-0.16, 0.3), floor, 0.03)
    line = plate_outline(0.13)
    for i, (a, b) in enumerate(zip(line, line[1:] + line[:1])):
        rod(scene, "gilt%d" % i, (a[0], -0.15, a[1]), (b[0], -0.15, b[1]), 0.03, gilt)
    suns(scene)
    camera(scene, (PLATE_HEIGHT / 2, PLATE_HEIGHT / 2), PLATE_HEIGHT)
    render(scene, "Plate.png")


def inlay():
    """The empty tray's centre mark: a gilt lozenge with a rule each side that thins and fades out, alone on the
    film (the floor under it a holdout); 40 by 10 units."""
    scene = reset(2048, 512)
    _, _, gilt = tray_materials()
    holdout = bpy.data.materials.new("holdout")
    nodes = holdout.node_tree.nodes
    nodes.clear()
    holdout.node_tree.links.new(nodes.new("ShaderNodeHoldout").outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    block(scene, "floor", (-3, 3), (-1, 1), (0.12, 0.4), holdout)
    bm = bmesh.new()
    size = 0.24
    corners = [(0, size), (size * 0.62, 0), (0, -size), (-size * 0.62, 0)]
    front = [bm.verts.new((x, -0.04, z)) for x, z in corners]
    back = [bm.verts.new((x, 0.12, z)) for x, z in corners]
    apex = bm.verts.new((0, -0.07, 0))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((front[i], front[j], apex))
        bm.faces.new((front[j], front[i], back[i], back[j]))
    mesh_object(scene, "lozenge", bm, gilt, smooth=False)
    for side in (-1, 1):
        bm, sides, rows = bmesh.new(), 12, []
        for i in range(41):
            t = i / 40
            x, radius = side * (0.3 + 1.6 * t), 0.028 * (1 - t) ** 1.6 + 0.003
            rows.append([bm.verts.new((x, radius * math.cos(2 * math.pi * k / sides) - 0.02,
                                       radius * math.sin(2 * math.pi * k / sides))) for k in range(sides)])
        for a, b in zip(rows, rows[1:]):
            for k in range(sides):
                quad = (a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k])
                bm.faces.new(quad if side > 0 else tuple(reversed(quad)))
        mesh_object(scene, "rule", bm, gilt)
    # A low warm light from below, so the lozenge's lower facets read too and it stays a diamond at 40 units.
    suns(scene, fill=1.6)
    camera(scene, (0.0, 0.0), 4.0)
    render(scene, "Inlay.png")


statue()
body()
plate()
inlay()
