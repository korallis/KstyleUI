"""Blender stage for KstyleUI's README and store pages: the hero, the How to use it strip and the link preview.

    blender --background --factory-startup --python-exit-code 1 --python Tools/media/blender/stage.py -- \
        REPO IN OUT [hero] [steps] [social]

Tools/media/marketing.py prepares IN (hero_plate.png, a crop of an in-game screenshot; setup.png and options.png, the
addon's own setup and settings windows from Tools/render/shoot.sh) and calls this with Blender 5.3. UI pictures are
emission planes under the Standard view transform on an orthographic camera, so their pixels stay as the game and
the addon drew them; only the logo, the words and the plaques are 3D. EEVEE, 64 samples.
"""
import math
import sys
import time
from pathlib import Path

import bmesh
import bpy

args = sys.argv[sys.argv.index("--") + 1:]
REPO, IN, OUT = Path(args[0]), Path(args[1]), Path(args[2])
WANTED = args[3:] or ["hero", "steps", "social"]
OUT.mkdir(parents=True, exist_ok=True)
FONTS = REPO / "Media" / "Fonts"


def lin(hexstr, a=1.0):
    def c(v):
        v = v / 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    h = hexstr.lstrip("#")
    return (c(int(h[0:2], 16)), c(int(h[2:4], 16)), c(int(h[4:6], 16)), a)


# Core/Tokens.lua colours and the logo's own (Tools/media/make_media.py).
GILT, GILT_LIT, GILT_DIM = lin("d3b574"), lin("f3dca4"), lin("8a6c34")
SLAB, FORGED, EMPH, MUTED = lin("15171c"), lin("101211"), lin("f2f5f8"), lin("a9b6c2")
LOGO_EDGE, LOGO_ACCENT = lin("ebebeb"), lin("aad372")


def reset():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 64
    scene.eevee.use_raytracing = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    world = bpy.data.worlds.new("Studio")
    world.use_nodes = True
    nt = world.node_tree
    # A forge-light world: dark overhead (flat faces facing the camera stay dark), a warm band low
    # around the horizon that only bevels and edges catch.
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.5, (0.004, 0.004, 0.005, 1)
    els[1].position, els[1].color = 1.0, (0.006, 0.006, 0.008, 1)
    for pos, col in ((0.62, (0.9, 0.72, 0.45, 1)), (0.72, (0.5, 0.42, 0.3, 1)), (0.85, (0.02, 0.02, 0.025, 1))):
        e = els.new(pos); e.color = col
    bg = nt.nodes["Background"]
    bg.inputs["Strength"].default_value = 1.0
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    scene.world = world
    return scene


def material_emission_image(name, path, strength=1.0, fade=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(path), check_existing=True)
    tex.interpolation = "Cubic"
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Strength"].default_value = strength
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    if fade:
        # Darken toward the top so the words read: multiply by a vertical ramp.
        coord = nt.nodes.new("ShaderNodeTexCoord")
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = fade[0]
        ramp.color_ramp.elements[0].color = (fade[2],) * 3 + (1,)
        ramp.color_ramp.elements[1].position = fade[1]
        ramp.color_ramp.elements[1].color = (fade[3],) * 3 + (1,)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        nt.links.new(coord.outputs["UV"], sep.inputs[0])
        nt.links.new(sep.outputs["Y"], ramp.inputs["Fac"])
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
        nt.links.new(ramp.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], emit.inputs["Color"])
    else:
        nt.links.new(tex.outputs["Color"], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return m


def material_flat(name, color, strength=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = color
    emit.inputs["Strength"].default_value = strength
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return m


def material_metal(name, color, rough=0.28, metallic=1.0, emission=None, estr=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = color
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = rough
    if emission:
        p.inputs["Emission Color"].default_value = emission
        p.inputs["Emission Strength"].default_value = estr
    return m


def plane(name, w, h, mat, z=0.0, x=0.0, y=0.0):
    bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, z))
    o = bpy.context.object
    o.name = name
    o.scale = (w, h, 1)
    o.data.materials.append(mat)
    return o


def octagon(name, reach, cut, depth, mat, z=0.0, x=0.0, y=0.0, bevel=0.02):
    """The logo's chamfered diamond: a square turned 45 degrees with its points cut flat."""
    near, far = cut, reach - cut
    pts = [(-near, far), (near, far), (far, near), (far, -near), (near, -far), (-near, -far), (-far, -near), (-far, near)][::-1]  # counter-clockwise: normal faces the camera
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new((px, py, 0)) for px, py in pts]
    bm.faces.new(vs)
    bm.to_mesh(mesh)
    bm.free()
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    o.location = (x, y, z)
    sol = o.modifiers.new("depth", "SOLIDIFY")
    sol.thickness = depth
    sol.offset = -1.0  # grow away from the camera: the top face stays at z
    bev = o.modifiers.new("bevel", "BEVEL")
    bev.width = bevel
    bev.segments = 4
    bev.limit_method = "ANGLE"
    o.data.materials.append(mat)
    return o


def rounded_box(name, w, h, depth, radius, mat, z=0.0, x=0.0, y=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + depth / 2))
    o = bpy.context.object
    o.name = name
    o.scale = (w, h, depth)
    bpy.ops.object.transform_apply(scale=True)
    bev = o.modifiers.new("round", "BEVEL")
    bev.width = radius
    bev.segments = 6
    bev.limit_method = "ANGLE"
    o.data.materials.append(mat)
    return o


def text(name, body, font, size, mat, x=0.0, y=0.0, z=0.0, extrude=0.0, bevel=0.0, align="LEFT", spacing=1.0):
    cu = bpy.data.curves.new(name, "FONT")
    cu.body = body
    cu.font = bpy.data.fonts.load(str(FONTS / font), check_existing=True)
    cu.size = size
    cu.extrude = extrude
    cu.bevel_depth = bevel
    cu.bevel_resolution = 3
    cu.align_x = align
    cu.space_character = spacing
    o = bpy.data.objects.new(name, cu)
    bpy.context.scene.collection.objects.link(o)
    o.location = (x, y, z)
    o.data.materials.append(mat)
    return o


def width_of(o):
    bpy.context.view_layer.update()
    return o.dimensions.x


def camera(w, h, pixels=1600):
    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = w
    cam = bpy.data.objects.new("Cam", cd)
    cam.location = (0, 0, 20)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    bpy.context.scene.render.resolution_x = pixels
    bpy.context.scene.render.resolution_y = round(pixels * h / w)
    bpy.context.scene.render.resolution_percentage = 100


def light(name, kind, energy, loc, rot, color=(1, 1, 1), size=4.0, specular=1.0):
    ld = bpy.data.lights.new(name, kind)
    ld.energy = energy
    ld.specular_factor = specular
    ld.color = color
    if kind == "AREA":
        ld.size = size
    o = bpy.data.objects.new(name, ld)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    bpy.context.scene.collection.objects.link(o)


def lights():
    light("Key", "AREA", 900, (-6, 5, 8), (-35, -35, 0), (1.0, 0.93, 0.82), 6)
    light("Rim", "AREA", 500, (7, -4, 5), (50, 40, 0), (0.85, 0.9, 1.0), 5)
    light("Fill", "SUN", 1.2, (0, 0, 10), (30, 20, 0), specular=0.0)  # diffuse only: a straight-down sun would mirror into the camera


def logo(x, y, reach, z=0.2):
    edge = material_metal("LogoEdge", LOGO_EDGE, rough=0.3, emission=LOGO_EDGE, estr=0.55)
    glass = material_metal("LogoGlass", lin("101010"), rough=0.12, metallic=0.0)
    hair = material_flat("LogoHair", lin("ffffff"), 0.35)
    accent = material_metal("LogoAccent", LOGO_ACCENT, rough=0.3, metallic=0.2, emission=LOGO_ACCENT, estr=0.85)
    octagon("Edge", reach, reach * 0.128, 0.16, edge, z, x, y, bevel=0.035)
    inner = reach - reach * 0.096
    octagon("Glass", inner, reach * 0.11, 0.1, glass, z + 0.01, x, y, bevel=0.012)
    hr = inner - reach * 0.074
    octagon("HairOut", hr, reach * 0.1, 0.004, hair, z + 0.014, x, y, bevel=0.0)
    octagon("HairIn", hr - reach * 0.047, reach * 0.095, 0.004, glass, z + 0.016, x, y, bevel=0.0)
    octagon("Accent", reach * 0.468, reach * 0.064, 0.1, accent, z + 0.12, x, y, bevel=0.03)


def wordmark(top, word_size=1.55):
    """The forged logo, the eyebrow, the wordmark, a gilt rule and the pitch, centred on x = 0 with the logo's top
    edge near top."""
    gilt = material_metal("Gilt", GILT, rough=0.3, emission=GILT, estr=0.5)
    silver = material_metal("Silver", lin("e8e6df"), rough=0.32, emission=lin("e8e6df"), estr=0.55)
    k = word_size / 1.55
    word = text("Word", "KSTYLEUI", "Cinzel-SemiBold.ttf", word_size, silver, z=0.1, extrude=0.07 * k, bevel=0.018 * k, spacing=1.12)
    brow = text("Brow", "WORLD  OF  WARCRAFT:  FOREVER", "CinzelCaps-Medium.ttf", 0.34 * k, material_flat("BrowInk", GILT, 1.0), z=0.1, spacing=1.25)
    tag = text("Tag", "One dark forged look for the whole game.", "AlegreyaSans-Regular.ttf", 0.42 * k, material_flat("TagInk", GILT_LIT, 1.0), z=0.1)
    reach, gap = 1.05 * k, 0.45 * k
    left = -(2 * reach + gap + width_of(word)) / 2
    tx = left + 2 * reach + gap
    logo(left + reach, top - 0.05 * k, reach)
    word.location = (tx, top - 0.52 * k, 0.1)
    brow.location = (tx + 0.02 * k, top + 0.62 * k, 0.1)
    tag.location = (tx + 0.02 * k, top - 1.18 * k, 0.1)
    rounded_box("Rule", 1.6 * k, 0.035 * k, 0.03, 0.01, gilt, z=0.1, x=tx + 0.82 * k, y=top - 0.72 * k)


def render(scene, name):
    scene.render.filepath = str(OUT / name)
    t = time.time()
    bpy.ops.render.render(write_still=True)
    print("RENDERED", scene.render.filepath, f"{time.time() - t:.1f}s")


def hero():
    """1600 x 500: the wordmark over an in-game screenshot, darkened toward the top where the words sit."""
    scene = reset()
    W, H = 16.0, 5.0
    camera(W, H, 1600)
    lights()
    plane("Plate", W, H, material_emission_image("Plate", IN / "hero_plate.png", 1.0, fade=(0.3, 0.6, 0.9, 0.12)), z=0)
    wordmark(1.4)
    render(scene, "hero.png")


def social():
    """1280 x 640, GitHub's link preview size: the wordmark on forged ground over the same screenshot's lower half.
    GitHub crops nothing, but chat apps show it small, so the words are larger than the hero's."""
    scene = reset()
    W, H = 16.0, 8.0
    camera(W, H, 1280)
    lights()
    plane("Back", W, H, material_flat("Back", SLAB, 1.0), z=-0.01)
    plate_h = W / 3.2
    plane("Plate", W, plate_h, material_emission_image("Plate", IN / "hero_plate.png", 1.0, fade=(0.45, 1.0, 1.0, 0.1)),
          z=0, y=-H / 2 + plate_h / 2)
    seam = -H / 2 + plate_h
    rounded_box("Seam", W + 0.2, 0.05, 0.03, 0.01, material_metal("Seam", GILT, rough=0.3, emission=GILT_DIM, estr=0.6), z=0.02, y=seam)
    wordmark(2.55, word_size=1.75)
    render(scene, "social.png")


def steps():
    scene = reset()
    W, H = 16.0, 5.2
    camera(W, H, 1600)
    lights()
    plane("Back", W, H, material_flat("Back", SLAB, 1.0), z=0)
    gilt = material_metal("Gilt", GILT, rough=0.3, emission=GILT_DIM, estr=0.45)
    forged = material_metal("Forged", lin("121418"), rough=0.5, metallic=0.5)
    ink = material_flat("Ink", EMPH, 1.0)
    sub = material_flat("Sub", MUTED, 1.0)
    numeral_ink = material_metal("NumInk", lin("14161a"), rough=0.4, metallic=0.4)
    pw, ph, gapx = 4.9, 4.6, 0.35
    xs = [-(pw + gapx), 0.0, pw + gapx]
    pics = [None, IN / "setup.png", IN / "options.png"]
    titles = ["Install", "Run the setup", "Make it yours"]
    subs = ["CurseForge, Wago or WowUp", "Pick Medallions or Frames, then a layout", "/kstyle  settings    /kstyle layout    /kb  keys"]
    for i, x in enumerate(xs):
        rounded_box(f"Rim{i}", pw + 0.08, ph + 0.08, 0.08, 0.16, gilt, z=0.02, x=x, y=0)
        rounded_box(f"Plaque{i}", pw, ph, 0.12, 0.14, forged, z=0.03, x=x, y=0)
        face_top, face_h = 2.0, 2.9
        if pics[i]:
            img = bpy.data.images.load(str(pics[i]), check_existing=True)
            iw, ih = img.size
            fw = pw - 0.5
            fh = fw * ih / iw
            if fh > face_h:
                fh = face_h
                fw = fh * iw / ih
            plane(f"Pic{i}", fw, fh, material_emission_image(f"Pic{i}", pics[i], 1.0), z=0.16, x=x, y=face_top - fh / 2)
        else:
            logo(x, face_top - face_h / 2, 1.05, z=0.16)
        # Numeral medallion inline before the title, so no part of the window picture is covered.
        t = text(f"T{i}", titles[i], "Cinzel-SemiBold.ttf", 0.42, ink, z=0.16, align="LEFT", spacing=1.05)
        tw = width_of(t)
        r = 0.3
        start = x - (2 * r + 0.22 + tw) / 2
        t.location = (start + 2 * r + 0.22, -1.32, 0.16)
        bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=r, depth=0.12, location=(start + r, -1.18, 0.22))
        med = bpy.context.object
        b = med.modifiers.new("b", "BEVEL"); b.width = 0.035; b.segments = 4
        med.data.materials.append(gilt)
        n = text(f"N{i}", str(i + 1), "Cinzel-SemiBold.ttf", 0.4, numeral_ink, z=0.29, extrude=0.02, align="CENTER")
        n.location = (start + r, -1.18 - 0.145, 0.29)
        text(f"S{i}", subs[i], "AlegreyaSans-Regular.ttf", 0.3, sub, x=x, y=-1.88, z=0.16, align="CENTER")
    render(scene, "steps.png")


for name in WANTED:
    {"hero": hero, "steps": steps, "social": social}[name]()
