"""Make the setup's big pictures: hud_reference renders of each HUD style and layout, and of each ultrawide arrangement.

    CHROME=... python3 Tools/render/setup_pictures.py --plate ~/.cache/kstyleui-backdrops/game_09.png --work TEMP_DIR
    python3 Tools/render/setup_pictures.py --only MedallionsBirg --small

The 16:9 plate is the G4 layout pictures' UI-free crop of the owner's screenshot and the 32:9 plate its UI-free
treetops; both are darkened to 65% so the HUD reads. Without --plate the committed docs/media/plates/forest-1080.jpg
stands in: its (0, 0, 1516, 853) is the same forest crop of the same screenshot, so it makes the 16:9 pictures only.
Each capture drops the caller's RENDER_* values and sets its own, so a render shell cannot change a picture.
Each 1920x1080 capture is resampled to 1024x512 and each 5120x1440 capture to 1024x256 (the game stretches them back
to 16:9 and 32:9) and saved in Media/Textures/Setup/ as an opaque DXT1 BLP2 without mipmaps, the client's own
compressed format (256 KB or 128 KB each), with its PSNR against the resampled capture printed; standins.py decodes
them for the render harness. --only retakes the named pictures and leaves the rest as shipped. --small also writes
each 16:9 picture's 512x256 card picture, Media/Textures/Layout<style><layout>.png and its pixel-identical TGA: the
whole capture padded to 2:1, or Birg's 2:1 centre crop, which still shows its orb, discs, flank and tray at the
card's 169 px. No generated scenery is used.
"""

import argparse
import io
import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Media" / "Textures" / "Setup"
CARDS = ROOT / "Media" / "Textures"
PLATES = {"1920x1080": ((0, 300, 1200, 975), (1920, 1080)), "5120x1440": ((0, 0, 2240, 630), (5120, 1440))}
FOREST = ROOT / "docs" / "media" / "plates" / "forest-1080.jpg"  # game_09.png's (0, 300, 1520, 1155) at 1920x1080
FOREST_BOX = (0, 0, 1516, 853)  # that plate's share of game_09.png's (0, 300, 1200, 975)
SHOTS = [(style, layout, "centred", "1920x1080", layout, (1024, 512)) for style in ("Medallions", "Frames")
         for layout in ("DPS", "Tank", "Healer")]
SHOTS += [(style, "DPS", arrangement, "5120x1440", arrangement.capitalize(), (1024, 256)) for style in ("Medallions", "Frames")
          for arrangement in ("centred", "spread")]
SHOTS += [("Medallions", "Birg", "centred", "1920x1080", "Birg", (1024, 512))]  # the Birg card names it under either style
CARD_CROPS = {"Birg": (522, 626, 1394, 1062)}  # 2:1 round the orb: tracked buffs to clock, player disc to target mark
CARD_SIZE = (512, 256)
WEIGHTS = np.array([[1, 0], [0, 1], [2 / 3, 1 / 3], [1 / 3, 2 / 3]])  # each DXT1 index's share of the two colours


def blp(image):
    """The image as an opaque DXT1 BLP2 without mipmaps. Each 4x4 block's two colours start at the ends of its
    principal axis and are refitted by least squares to the pixels that pick them; Pillow's DXT1 encoder shifts
    icon colours visibly (30.8 dB against 35.1 dB at worst on these pictures)."""
    width, height = image.size
    px = np.asarray(image, float).reshape(height // 4, 4, width // 4, 4, 3).transpose(0, 2, 1, 3, 4).reshape(-1, 16, 3)
    centred = px - px.mean(1, keepdims=True)
    cov = np.einsum("nki,nkj->nij", centred, centred)
    axis = np.ones((len(px), 3))
    for _ in range(8):
        axis = np.einsum("nij,nj->ni", cov, axis)
        axis /= np.linalg.norm(axis, axis=1, keepdims=True) + 1e-9
    t = np.einsum("nki,ni->nk", centred, axis)
    ends = px.mean(1, keepdims=True) + np.stack([t.max(1), t.min(1)], 1)[..., None] * axis[:, None]
    for step in range(4):
        q = np.rint(np.clip(ends, 0, 255) * [31 / 255, 63 / 255, 31 / 255]).astype(int)
        ends = (q * [8, 4, 8] | q >> [2, 4, 2]).astype(float)
        index = ((px[:, :, None] - np.einsum("pk,nki->npi", WEIGHTS, ends)[:, None]) ** 2).sum(3).argmin(2)
        if step < 3:
            a = WEIGHTS[index]
            m = np.einsum("nka,nkb->nab", a, a)
            ok = np.abs(np.linalg.det(m)) > 1e-6
            m[~ok] = np.eye(2)
            ends = np.where(ok[:, None, None], np.linalg.solve(m, np.einsum("nka,nki->nai", a, px)), ends)
    colours = q[..., 0] << 11 | q[..., 1] << 5 | q[..., 2]
    swap = colours[:, 0] < colours[:, 1]
    colours[swap] = colours[swap][:, ::-1]
    index = np.where(swap[:, None], np.array([1, 0, 3, 2])[index], index)
    index[colours[:, 0] == colours[:, 1]] = 0
    blocks = np.stack([colours[:, 0] | colours[:, 1] << 16, (index << 2 * np.arange(16)).sum(1)], 1).astype("<u4").tobytes()
    return (b"BLP2" + struct.pack("<I4B2I", 1, 2, 0, 0, 0, width, height) + struct.pack("<16I", 1172, *[0] * 15)
            + struct.pack("<16I", len(blocks), *[0] * 15) + bytes(1024) + blocks)


def plate(source, screen, work):
    with Image.open(source) as image:
        if image.width == 1920:
            if screen != "1920x1080":
                raise SystemExit(f"{source} is 16:9: pass the owner's 5120x1440 game_09.png for the {screen} pictures")
            box, size = FOREST_BOX, (1920, 1080)
        else:
            box, size = PLATES[screen]
        path = work / f"plate_{screen}.png"
        ImageEnhance.Brightness(image.crop(box).convert("RGB").resize(size, Image.Resampling.LANCZOS)).enhance(0.65).save(path)
    return path


def psnr(picture, data):
    """The BLP's peak signal-to-noise ratio in dB against the picture it encodes, decoded as standins.py decodes it."""
    with Image.open(io.BytesIO(data)) as decoded:
        error = np.mean((np.asarray(decoded.convert("RGB"), float) - np.asarray(picture, float)) ** 2)
    return 10 * np.log10(255 ** 2 / error)


def card(shot, layout):
    """The setup card's 512x256 picture: the layout's crop of the capture, else the whole capture padded to 2:1."""
    if layout in CARD_CROPS:
        return shot.crop(CARD_CROPS[layout]).resize(CARD_SIZE, Image.Resampling.LANCZOS)
    width = round(shot.width * CARD_SIZE[1] / shot.height)
    picture = Image.new("RGB", CARD_SIZE)
    picture.paste(shot.resize((width, CARD_SIZE[1]), Image.Resampling.LANCZOS), ((CARD_SIZE[0] - width) // 2, 0))
    return picture


def main(argv=None):
    names = [style + name for style, _, _, _, name, _ in SHOTS]
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--plate", type=Path, default=FOREST,
                        help="the owner's 5120x1440 game screenshot (default: the committed 16:9 forest-1080.jpg, 16:9 pictures only)")
    parser.add_argument("--work", type=Path, help="scratch folder for plates and captures (default: a new temporary folder)")
    parser.add_argument("--only", nargs="+", choices=names, metavar="NAME", help="retake only these pictures: " + ", ".join(names))
    parser.add_argument("--small", action="store_true", help="also write each 16:9 picture's 512x256 card picture as PNG and TGA")
    args = parser.parse_args(argv)
    if args.small:
        sys.path.insert(0, str(ROOT / "Tools" / "media"))
        import make_media  # its uncompressed TGA writer, as the HUD style pictures use
    work = args.work or Path(tempfile.mkdtemp(prefix="setup_pictures_"))
    work.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    with Image.open(args.plate) as image:
        screens = {"1920x1080"} if image.width == 1920 else set(PLATES)  # a 16:9 plate makes the 16:9 pictures
    shots = [shot for shot in SHOTS if (shot[0] + shot[4] in args.only if args.only else shot[3] in screens)]
    plates = {screen: plate(args.plate, screen, work) for screen in sorted({shot[3] for shot in shots})}
    subprocess.run([sys.executable, "Tools/render/standins.py", "--quiet"], cwd=ROOT, check=True)
    for style, layout, arrangement, screen, name, size in shots:
        shot = work / f"{style}{name}.png"
        env = {key: value for key, value in os.environ.items() if not key.startswith("RENDER_")}
        env.update(RENDER_SCREEN=screen, RENDER_SIZE="auto", RENDER_LAYOUT=layout, RENDER_HUD_STYLE=style,
                   RENDER_ORNAMENTS="Full", RENDER_ARRANGEMENT=arrangement, RENDER_BAR3="0",
                   RENDER_MEDALLIONS_STATE="calm" if style == "Medallions" else "")
        ppu = str(int(screen.split("x")[1]) / 1080)
        subprocess.run(["bash", "Tools/render/shoot.sh", "hud_reference", "--ppu", ppu, "--no-standins", "--strict",
                        "--backdrop", plates[screen].as_posix(), "--out", shot.as_posix()], cwd=ROOT, env=env, check=True)
        with Image.open(shot) as image:
            capture = image.convert("RGB")
        picture = capture.resize(size, Image.Resampling.LANCZOS)
        data = blp(picture)
        (OUT / f"{style}{name}.blp").write_bytes(data)
        print(f"wrote Media/Textures/Setup/{style}{name}.blp ({psnr(picture, data):.1f} dB PSNR)")
        if args.small and screen == "1920x1080":
            small = card(capture, layout).convert("RGBA")
            small.save(CARDS / f"Layout{style}{name}.png")
            (CARDS / f"Layout{style}{name}.tga").write_bytes(make_media.encode_tga(*small.size, small.tobytes()))
            print(f"wrote Media/Textures/Layout{style}{name}.png and .tga")


if __name__ == "__main__":
    main()
