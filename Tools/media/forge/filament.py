"""filament.py: Forge Demonic Sacrifice's rim line into Media/Textures/Glyphs/RimLeft.png as a strand of fel light.

The art is a square window onto the crest in hub units (the ring is 150 across), 62 across centred at -72, 0, as
Tools/media/forge/breakouts.py seats the other band art, so the status bar KstyleUI_ActionBars/SlabRanged.lua draws over it
drains along the rim. Blender renders the strand: a fine glowing core 75 out from 156 to 204 degrees, two thinner strands
twisting round it and a few embers caught in the twist, its light swelling and thinning along the arc. The render is
reduced in linear light with a soft glow and stored white, alpha the brightness, drawn ADD and tinted by the crest.

    python3 Tools/media/forge/filament.py [--blender PATH] [--out DIR]

Run as a script it drives Blender 5.x (BLENDER, --blender or blender on the PATH) and needs numpy, Pillow and scipy;
Blender runs this same file headless with --render.
"""
import hashlib
import math
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

CX, CY, SIDE = -72.0, 0.0, 62.0  # the window in hub units
R, A0, A1 = 75.0, 156.0, 204.0   # the rim line's radius and its arc in degrees
PX, SS = 128, 8                  # the file's side and the render's oversampling


def point(a, off=0.0, lift=0.0):
    """A point on the rim at angle a, off units out from it and lift units above the crest."""
    r = R + off
    return (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), lift)


def render(out):
    import bpy

    scene = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = scene.render.resolution_y = PX * SS
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "BW"
    scene.render.image_settings.color_depth = "16"
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("black")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0

    def glow(name, strength, wave=None):
        mat = bpy.data.materials.new(name)
        tree = mat.node_tree if mat.node_tree else None
        if tree is None:
            mat.use_nodes = True
            tree = mat.node_tree
        tree.nodes.clear()
        emit = tree.nodes.new("ShaderNodeEmission")
        emit.inputs["Strength"].default_value = strength
        if wave:
            # the light swells and thins along the strand: a noise over the curve's length, so the arc never reads as a ruled line
            coord = tree.nodes.new("ShaderNodeTexCoord")
            noise = tree.nodes.new("ShaderNodeTexNoise")
            noise.inputs["Scale"].default_value = wave
            noise.inputs["Detail"].default_value = 3
            ramp = tree.nodes.new("ShaderNodeValToRGB")
            ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.3, (0.35, 0.35, 0.35, 1)
            ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.7, (1, 1, 1, 1)
            tree.links.new(coord.outputs["Object"], noise.inputs["Vector"])
            tree.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
            tree.links.new(ramp.outputs["Color"], emit.inputs["Color"])
        out_node = tree.nodes.new("ShaderNodeOutputMaterial")
        tree.links.new(emit.outputs["Emission"], out_node.inputs["Surface"])
        return mat

    def strand(name, points, depth, mat):
        curve = bpy.data.curves.new(name, "CURVE")
        curve.dimensions = "3D"
        curve.bevel_depth = depth
        curve.bevel_resolution = 4
        spline = curve.splines.new("POLY")
        spline.points.add(len(points) - 1)
        for p, (x, y, z, w) in zip(spline.points, points):
            p.co = (x, y, z, 1.0)
            p.radius = w
        ob = bpy.data.objects.new(name, curve)
        ob.data.materials.append(mat)
        scene.collection.objects.link(ob)

    steps = 240
    taper = lambda t: math.sin(math.pi * t) ** 0.35  # both ends thin to a point inside the window
    core = []
    for i in range(steps + 1):
        t = i / steps
        core.append((*point(A0 + (A1 - A0) * t)[:2], 0.0, taper(t)))
    strand("core", core, 0.55, glow("core", 6.0, wave=0.18))
    for phase in (0.0, math.pi):
        pts = []
        for i in range(steps + 1):
            t = i / steps
            a = A0 + (A1 - A0) * t
            turn = 3.5 * 2 * math.pi * t + phase + 1.3 * math.sin(5 * t)
            reach = 1.1 * taper(t) * (0.7 + 0.3 * math.sin(9 * t + phase))
            x, y, _ = point(a, reach * math.sin(turn))
            pts.append((x, y, reach * math.cos(turn), 0.4 + 0.6 * taper(t)))
        strand("twist%d" % int(phase), pts, 0.18, glow("twist", 2.5, wave=0.3))
    ember = glow("ember", 8.0)
    for k, (a, off) in enumerate(((164, 1.6), (171, -1.3), (183, 1.8), (192, -1.5), (199, 1.2))):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.45 + 0.15 * (k % 2), location=point(a, off))
        bpy.context.object.data.materials.append(ember)

    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = SIDE
    camera = bpy.data.objects.new("cam", cam)
    camera.location = (CX, CY, 50)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)


def finish(render_path, path):
    import numpy as np
    from PIL import Image
    from scipy import ndimage as ndi

    n = PX * SS
    lin = (np.asarray(Image.open(render_path), np.float64) / 65535) ** 2.2
    if lin.ndim == 3:
        lin = lin[..., 0]
    bloom = ndi.gaussian_filter(lin, 1.5 * n / SIDE)
    value = np.clip(lin + 0.9 * bloom, 0, 1)
    small = np.asarray(Image.fromarray(value.astype(np.float32), "F").resize((PX, PX), Image.LANCZOS))
    alpha = np.clip(small, 0, 1) ** (1 / 2.2)
    rgba = np.dstack([np.ones((PX, PX, 3)), alpha])
    Image.fromarray(np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA").save(path, optimize=True)


def main():
    import argparse

    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--out", type=Path, default=Path(__file__).resolve().parents[3] / "Media/Textures/Glyphs")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    work = Path(tempfile.mkdtemp(prefix="filament-"))
    shot = work / "RimLeft.png"
    subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "--python", __file__, "--", "--render",
                    str(shot)], check=True, stdout=subprocess.DEVNULL)
    args.out.mkdir(parents=True, exist_ok=True)
    path = args.out / "RimLeft.png"
    finish(shot, path)
    shutil.rmtree(work)
    print(path.name, hashlib.sha256(path.read_bytes()).hexdigest())


if __name__ == "__main__":
    if "--render" in sys.argv:
        render(sys.argv[sys.argv.index("--render") + 1])
    else:
        main()
