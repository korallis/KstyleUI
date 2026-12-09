"""Render the cooldown tray's art in Blender and bake it into Media/Textures/Medallions/Tray/.

The tray is the utility cooldown row's optional frame (KstyleUI_Cooldowns/Tray.lua), with the bare clock's plate under
it (KstyleUI_DataBars/Plate.lua). Tools/media/blender/tray.py builds and renders four pieces in one Blender run, all in
the same dark brushed steel and gilt, from Core/Tokens.lua's steelDim and gilt:

- Cap.png (256x256, trayCap): the Vigil, a hooded winged guardian in a bell robe with both hands on a sword held point
  down, one wing raised and swept back, on a long moulded plinth whose top is the tray's bottom line and whose inner end
  runs under the tray. Modelled facing right for the left end; the right end draws it mirrored. Drawn on a square
  76-unit quad anchored by its bottom edge: the render is cropped to its silhouette and fitted, bottom right, into the
  quad's lower 68 units less a 3-texel outline in medOutline and a 2-texel margin, so the top 27 rows stay clear. The
  outline is the silhouette grown by a 3.5-texel disc at four times the size and averaged down, laid under the figure,
  so the figure sits a texel further in to keep the outline's soft edge inside the margins.
- Body.png (128x128, trayBody): the tray's body, 40 units square: the left half is the left end (a post lined with
  gilt) and the right half a run of the middle, whose every column is the same so it stretches. Tray.lua draws the
  first 0.3 as each end (the right mirrored) and stretches 0.75 to 1 between them.
- Inlay.png (128x32, trayInlay): the empty tray's centre mark, a gilt lozenge with a fading rule each side, 40 by 10.
- Plate.png (64x64, trayPlate): the clock's plate, 18 units square: the left half is its pointed left end and the right
  half a run of the middle.

Every piece is reduced with premultiplied alpha and Lanczos in linear light, cut below 6/255 of alpha (Lanczos rings)
and stored with straight alpha, RGB zero where alpha is zero; all are drawn BLEND and untinted. The seed is fixed, but
a multithreaded CPU render is not byte-identical every time, so Media/PROVENANCE.md records each committed file's
SHA-256.

    python3 Tools/media/tray_art.py [--blender PATH] [--work DIR] [--out DIR] [--samples N]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCENES = ROOT / "Tools/media/blender/tray.py"
SIZE = 256
# The statue's outline in texels at SIZE: one root unit on the 76-unit quad; its margins and the rows kept clear above.
OUTLINE, MARGIN, CLEAR_TOP = 3, 2, 27
# The outline is grown by a disc half a texel wider, so a convex tip keeps a full outline across its diagonals too, and
# the figure is inset a texel more than the outline, so the outline's soft edge stays inside the margins.
GROW, INSET = OUTLINE + 0.5, OUTLINE + 1
# Alpha below this is cut: Lanczos rings up to 4/255 beyond a hard edge.
CUT = 6 / 255
# The outline is grown at this many times the texture's size, so its outer edge is round and anti-aliased.
FINE = 4
# Each baked piece: the render it comes from and its size.
PIECES = {"Body.png": (128, 128), "Inlay.png": (128, 32), "Plate.png": (64, 64)}


def palette(root=ROOT):
    """The colours the art is made of, as hex strings read from Core/Tokens.lua's COLORS block."""
    text = (root / "Core" / "Tokens.lua").read_text(encoding="ascii")
    start = text.index("local COLORS = {")
    block = text[start: text.index("\n}", start)]
    found = dict(re.findall(r'\t(\w+) = \{ "([0-9a-fA-F]{6})", [0-9.]+ \}', block))
    return {name: found[name] for name in ("steelDim", "gilt", "medOutline")}


def to_linear(v):
    import numpy as np

    return np.where(v > 0.04045, ((v + 0.055) / 1.055) ** 2.4, v / 12.92)


def to_display(v):
    import numpy as np

    return np.where(v > 0.0031308, 1.055 * np.power(np.maximum(v, 0), 1 / 2.4) - 0.055, v * 12.92)


def load(path):
    import numpy as np
    from PIL import Image

    with Image.open(path) as image:
        return np.asarray(image.convert("RGBA"), np.float64) / 255


def shrink(rgba, size):
    """Premultiplied linear colour and alpha, each reduced with Lanczos to size (width, height)."""
    import numpy as np
    from PIL import Image

    def reduce(channel):
        return np.asarray(Image.fromarray(channel.astype(np.float32), "F").resize(size, Image.LANCZOS), np.float64)

    alpha = rgba[..., 3]
    colour = np.stack([reduce(to_linear(rgba[..., i]) * alpha) for i in range(3)], -1)
    return colour, np.clip(reduce(alpha), 0, 1)


def straight(colour, alpha):
    """Linear premultiplied colour and alpha to 8-bit straight RGBA, alpha cut below CUT and RGB zero where it is zero."""
    import numpy as np

    alpha = np.where(alpha < CUT, 0.0, alpha)
    rgb = np.zeros(colour.shape)
    lit = alpha > 0
    rgb[lit] = np.clip(colour[lit] / alpha[lit][:, None], 0, 1)
    pixels = np.zeros(alpha.shape + (4,), np.uint8)
    pixels[..., :3] = np.round(np.clip(to_display(rgb), 0, 1) * 255)
    pixels[..., 3] = np.round(alpha * 255)
    pixels[pixels[..., 3] == 0, :3] = 0
    return pixels


def save(pixels, target):
    from PIL import Image

    Image.fromarray(pixels, "RGBA").save(target, optimize=True)
    return target


def bake_piece(render, target, size):
    return save(straight(*shrink(load(render), size)), target)


def grow(mask, radius):
    """The mask grown by a disc of the radius, in texels."""
    import numpy as np

    height, width = mask.shape
    span = int(radius)
    padded = np.pad(mask, span)
    grown = np.zeros_like(mask)
    for dy in range(-span, span + 1):
        rows = padded[span + dy: span + dy + height]
        reach = int((radius * radius - dy * dy) ** 0.5)
        for dx in range(-reach, reach + 1):
            grown |= rows[:, span + dx: span + dx + width]
    return grown


def outline(alpha):
    """The outline's coverage: everything the figure touches grown by GROW texels, worked at FINE times the size and
    averaged back down, so it lies wholly outside the figure's soft edge and its own edge is anti-aliased."""
    import numpy as np
    from PIL import Image

    height, width = alpha.shape
    fine = Image.fromarray(alpha.astype(np.float32), "F").resize((width * FINE, height * FINE), Image.BILINEAR)
    grown = grow(np.asarray(fine) > CUT, GROW * FINE).astype(np.float64)
    return grown.reshape(height, FINE, width, FINE).mean(axis=(1, 3))


def bake_statue(render, target, outline_hex):
    """Crop the render to its silhouette, fit it bottom right into the quad's lower 68 units less the outline and
    margin, and lay the medOutline outline under it."""
    import numpy as np

    src = load(render)
    rows, cols = np.nonzero(src[..., 3] > CUT)
    crop = src[rows.min(): rows.max() + 1, cols.min(): cols.max() + 1]
    right = bottom = SIZE - MARGIN - INSET
    room = (right - (MARGIN + INSET), bottom - (CLEAR_TOP + INSET))
    scale = min(room[0] / crop.shape[1], room[1] / crop.shape[0])
    width, height = round(crop.shape[1] * scale), round(crop.shape[0] * scale)
    colour, alpha = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE))
    fitted_colour, fitted_alpha = shrink(crop, (width, height))
    colour[bottom - height: bottom, right - width: right] = fitted_colour
    alpha[bottom - height: bottom, right - width: right] = fitted_alpha
    # A cut texel takes its premultiplied colour with it, or its faint light would show through the outline.
    kept = alpha >= CUT
    colour, alpha = colour * kept[..., None], alpha * kept
    halo = outline(alpha) * (1 - alpha)
    edge = to_linear(np.array([int(outline_hex[i:i + 2], 16) / 255 for i in (0, 2, 4)]))
    return save(straight(colour + edge * halo[..., None], alpha + halo), target)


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
    parser.add_argument("--out", type=Path, default=ROOT / "Media/Textures/Medallions/Tray", help="writes the PNGs here")
    parser.add_argument("--samples", type=int, default=128, help="Cycles samples per pixel")
    args = parser.parse_args()
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    # The bake needs NumPy and Pillow; find out before Blender spends minutes rendering.
    missing = [module for module in ("numpy", "PIL") if importlib.util.find_spec(module) is None]
    if missing:
        parser.error("the bake needs " + " and ".join(missing) + " in this Python")
    colours = palette()
    args.out.mkdir(parents=True, exist_ok=True)
    # The full-size renders stay only where --work names; otherwise they go with their temporary folder, bake or fail.
    with contextlib.nullcontext(args.work) if args.work else tempfile.TemporaryDirectory(prefix="tray-art-") as temporary:
        work = Path(temporary)
        work.mkdir(parents=True, exist_ok=True)
        subprocess.run([args.blender, "-b", "--factory-startup", "--python-exit-code", "1", "-P", str(SCENES), "--",
                        str(work), colours["steelDim"], colours["gilt"], str(args.samples)],
                       check=True, stdout=subprocess.DEVNULL)
        print(bake_statue(work / "Statue.png", args.out / "Cap.png", colours["medOutline"]))
        for name, size in PIECES.items():
            print(bake_piece(work / name, args.out / name, size))


if __name__ == "__main__":
    main()
