"""Make KstyleUI's README and store pictures, and splice the master description into the three pages.

    python3 Tools/media/marketing.py            # stills: the Blender stage (hero, steps, link preview) and the HUD
                                                # pictures, then the store gallery
    python3 Tools/media/marketing.py --pages    # also regenerate README.md and the CurseForge/Wago description
                                                # blocks from docs/store/description.md
    python3 Tools/media/marketing.py --clips [NAME ...]   # also render the loops (LuaJIT, Chrome at CHROME);
                                                          # map needs RENDER_MAP_ART, the client's Kalimdor map art

One master text makes every page, and each page gets the formats it can show. GitHub (docs/media/marketing/web)
gets WebP stills and animated AVIF loops; one loop plays on open and every other loop sits behind a small WebP
poster that links to it, because GitHub fetches every README picture when the page opens. CurseForge and Wago
(docs/media/marketing/store) get JPEG stills and GIF loops of at most STORE_SECONDS, because CurseForge warns of a
WebP fault and neither confirms AVIF.

The hero, the How to use it strip and the link preview are Blender renders (Tools/media/blender/stage.py, BLENDER,
default blender) of the addon's OFL fonts, its logo and the colours in Core/Tokens.lua over an in-game screenshot and
the addon's own setup and settings windows. Every other picture is the addon's own test render over the real
plates in docs/media/plates. No AI and no game art is created here.
"""

import argparse
import base64
import importlib.util
import io
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
README_MEDIA = ROOT / "docs" / "media" / "readme"
OUT = ROOT / "docs" / "media" / "marketing"
WEB, STORE = OUT / "web", OUT / "store"
SOCIAL = OUT / "social-preview.jpg"  # uploaded by hand as the repository's link preview picture
FONTS = ROOT / "Media" / "Fonts"
MASTER = ROOT / "docs" / "store" / "description.md"
PLATES = ROOT / "docs/media/plates"
GALLERY_DIR = ROOT / "docs/store/gallery"
RAW_MAIN = "https://raw.githubusercontent.com/korallis/KstyleUI/main/"
RAW_COMMIT = "https://raw.githubusercontent.com/korallis/KstyleUI/{}/"


def media_commit():
    """The full id of the last commit that changed the README's pictures. Poster links name it, so a README read on
    any branch, tag or old commit opens the loops it was made with; commit new art, then rerun --pages."""
    return subprocess.run(["git", "log", "-1", "--format=%H", "--", "docs/media/marketing/web"], cwd=ROOT,
                          check=True, capture_output=True, text=True).stdout.strip()

# Stills: name -> (source, width). A source "stage:" is a Blender render; any other is a picture under docs/media.
STILLS = {
    "hero": ("stage:hero", 1600),
    "steps": ("stage:steps", 1600),
    "medallions": ("readme/hud_1080.jpg", 720),
    "frames": ("readme/hud_frames_1080.jpg", 720),
    "raid": ("readme/frame_raid.jpg", 720),
}
# The in-game screenshot behind the Blender words: the HUD and the cobbles above it, with no name over the words.
HERO_CROP = (1720, 915, 3400, 1440)
# Source labels: LABEL_PX tall as drawn. GitHub's README column is about 830 pixels, so a ::pair still is drawn about
# PAIR_SHOWN wide; the stores' gallery viewers draw a picture about GALLERY_SHOWN wide.
LABEL_PX, PAIR_SHOWN, GALLERY_SHOWN = 13, 390, 1000
STAGE_PPU = 2  # the density the setup and settings windows render at for the Blender strip
WEB_QUALITY, POSTER_QUALITY, LOOP_QUALITY, STORE_QUALITY = 80, 70, 55, 84
OPEN_LOOP = "trackers"
POSTER_WIDTH, STORE_LOOP_WIDTH, STORE_SECONDS = 360, 640, 5.0
# Loops behind a poster, with the second of the loop the poster shows, and each loop's cut for the stores: the
# (start, stop) seconds of the web loop it keeps, so a store GIF tells one whole beat in STORE_SECONDS or less.
POSTERS = {"crowns": 4.3, "effects": 1.3, "casts": 2.0, "rest": 0.0, "raid": None, "map": 0.0}
STORE_CUT = {"trackers": (2.6, 6.5), "crowns": (0.0, 4.6), "effects": (0.0, 3.9), "casts": (0.0, 3.35),
             "rest": (0.0, 4.71), "map": (0.0, 4.94)}
# What a store cut shows, for its alt text where the cut leaves out beats the master's alt names.
STORE_ALT = {
    "trackers": "KstyleUI test render over an in-game screenshot: a warlock's Curses burning down the crest ring as they tick",
    "crowns": "KstyleUI test render over an in-game screenshot: a rogue's crown of blades filling with combo points, then a finisher spending them",
    "effects": "KstyleUI test render over an in-game screenshot: the crest catching fire on a big cooldown, then the glyph tide filling it",
    "casts": "KstyleUI test render over an in-game screenshot: a target's cast bar naming who the spell is aimed at, then YOU",
}
# Store gallery uploads, in order: (file, source under docs/media, width or None to copy). The first is the in-game
# screenshot, as CurseForge asks for one; stills come at full size and loops as the store GIFs.
GALLERY = [
    ("01-in-game.jpg", "readme/game_medallions_hero.jpg", 2560),
    ("02-hero.jpg", "marketing/store/hero.jpg", None),
    ("03-trackers.gif", "marketing/store/trackers.gif", None),
    ("04-medallions.jpg", "readme/hud_1080.jpg", None),
    ("05-frames.jpg", "readme/hud_frames_1080.jpg", None),
    ("06-crowns.gif", "marketing/store/crowns.gif", None),
    ("07-effects.gif", "marketing/store/effects.gif", None),
    ("08-casts.gif", "marketing/store/casts.gif", None),
    ("09-rest.gif", "marketing/store/rest.gif", None),
    ("10-raid.jpg", "readme/frame_raid.jpg", None),
    ("11-map.gif", "marketing/store/map.gif", None),
    ("12-steps.jpg", "marketing/store/steps.jpg", None),
]

# Core/Tokens.lua colours.
FORGED = (16, 18, 17)        # materialForged 101211
SLAB_TOP = (21, 23, 28)      # slabTop 15171c
GILT = (211, 181, 116)       # gilt d3b574
GILT_LIT = (243, 220, 164)   # giltLit f3dca4
GILT_DIM = (138, 108, 52)    # giltDim 8a6c34
TEXT = (200, 209, 218)       # text c8d1da
EMPHASIS = (242, 245, 248)   # textEmphasis f2f5f8
MUTED = (169, 182, 194)      # muted a9b6c2
EDGE = (70, 78, 88)

CINZEL = "Cinzel-SemiBold.ttf"
CINZEL_CAPS = "CinzelCaps-Medium.ttf"
BODY = "AlegreyaSans-Regular.ttf"
BODY_BOLD = "AlegreyaSansTabular-Bold.ttf"

# Highlight clips (--clips): 1920x1080 class HUD scenes rendered at CLIP_PPU over the real forest plate, cut to a box
# in screen units (x, y, width, height). A shot is (scene, env, clock variable, times in seconds, hold in ms): one
# frame per time, FRAME_MS apart, the last held hold ms longer.
CLIP_PPU, FRAME_MS, CLIP_WIDTH = 2.5, 70, 768
CLIP_ENV = {"RENDER_SCREEN": "1920x1080", "RENDER_SIZE": "auto", "RENDER_LAYOUT": "DPS"}
# The crest box ends between action buttons and clear of every readout, so it sits a button off centre; its
# clips draw no casts, whose labels it would cut.
CREST = (786, 845, 314, 233)
QUIET = {"RENDER_PLAYER_CAST": "off", "RENDER_TARGET_CAST": "off"}


def times(start, stop, step=FRAME_MS / 1000):
    return [round(start + i * step, 3) for i in range(round((stop - start) / step) + 1)]


def climb(scene, top, env=None, gain=0.35, peak=0.56, spend=True):
    """Shots for combo points or stacks from 0 to top one at a time, the maximum, then (spend) back to 0."""
    env, clock = env or {}, "RENDER_PIPS_T"
    shots = [(scene, {**env, "RENDER_PIPS": "0,0"}, clock, [1], 400)]
    shots += [(scene, {**env, "RENDER_PIPS": f"{n - 1},{n}"}, clock, times(0, gain), 100) for n in range(1, top + 1)]
    shots.append((scene, {**env, "RENDER_PIPS": f"{top},{top}"}, clock, times(0, peak), 500))
    if spend:
        shots.append((scene, {**env, "RENDER_PIPS": f"{top},0"}, clock, times(0, 0.49), 600))
    return shots


CLIPS = {
    "crowns": (CREST, climb("hud_rogue_mac", 5) + climb("hud_druid_mac", 5)),
    "rest": ((468, 792, 984, 270), [
        ("hud_reference", {"RENDER_REST": "rest"}, "RENDER_REST_T", [0], 800),
        ("hud_reference", {"RENDER_REST": "rest"}, "RENDER_REST_T", times(0.07, 0.63), 1400),
        ("hud_reference", {"RENDER_REST": "target"}, "RENDER_REST_T", times(0.07, 0.21), 1600),
    ]),
    "casts": ((1036, 886, 330, 92), [("hud_rogue_mac", {"RENDER_CAST_CUES": cue}, "RENDER_CAST_CUES_T", ts, hold)
                                     for cue, ts, hold in (("aimed", times(0, 0.28), 700), ("you", times(0, 0.28), 900),
                                                           ("locked", times(0, 0.28), 900), ("wait", times(0, 0.63), 1100))]),
    "map": ((280, 275, 698, 531), [("worldmap_roads", {"RENDER_MAP_WIDE": "1", "RENDER_MAP_TRIP": "zeppelin", **env}, None, [0], 2400)
                                   for env in ({}, {"RENDER_MAP_SERVICES": "1"})]),
}

# Crest clips played on one moving clock by Tools/render/clip.lua, so the addon's own animations, timers and rotations
# run between frames: a segment is (class, env, first frame, last frame, hold in ms) at DRIVE_FPS, cut to the crest box.
DRIVE_FPS, ALONE = 10, {"CLIP_TRACKERS": "steel", "RENDER_FX_T": "0"}
DRIVEN = {
    "trackers": [("WARRIOR", {}, 26, 46, 500), ("WARLOCK", {"RENDER_TRACKERS_BUILD": "breakout"}, 8, 40, 500),
                 ("DRUID", {"RENDER_FORM": "cat"}, 3, 31, 700)],
    "effects": [("DRUID", {}, 23, 37, 400),
                ("MAGE", {**ALONE, "RENDER_FX": "tide", "RENDER_TIDE": "62,95", "CLIP_FX_AT": "0.5"}, 1, 16, 300),
                ("WARLOCK", {**ALONE, "RENDER_RINGS": "cast", "RENDER_RINGS_LEFT": "1", "CLIP_LAND": "2.5"}, 13, 29, 400),
                ("WARRIOR", {**ALONE, "RENDER_FX": "kill", "CLIP_FX_AT": "1", "CLIP_HEALTH": "0.3,0.13,1"}, 8, 22, 400),
                ("WARLOCK", {**ALONE, "RENDER_FX": "lock", "RENDER_RANK": "worldboss", "CLIP_FX_AT": "0.5"}, 3, 15, 700)],
}

README_HEADER = """<p align="center">
<a href="https://github.com/korallis/KstyleUI/releases/latest"><img src="https://img.shields.io/github/v/release/korallis/KstyleUI?label=Download%20the%20latest%20release" alt="Download the latest KstyleUI release from GitHub"></a>
<a href="https://www.curseforge.com/wow/addons/kstyleui"><img src="https://img.shields.io/badge/CurseForge-KstyleUI-F16436?logo=curseforge&logoColor=white" alt="KstyleUI on CurseForge"></a>
<a href="https://addons.wago.io/addons/kstyleui"><img src="https://img.shields.io/badge/Wago-KstyleUI-C1272D" alt="KstyleUI on Wago Addons"></a>
<a href="https://discord.gg/A5qqGZEXyN"><img src="https://img.shields.io/badge/Discord-join-5865F2?logo=discord&logoColor=white" alt="Join the KstyleUI Discord"></a>
</p>

"""

README_FOOTER = """
## For developers

The code, the tests and how to build and render everything are in [docs/DEVELOPING.md](https://github.com/korallis/KstyleUI/blob/main/docs/DEVELOPING.md).
"""


def font(name, size):
    from PIL import ImageFont
    return ImageFont.truetype(str(FONTS / name), size)


def gradient(width, height, top, bottom):
    from PIL import Image
    base = Image.new("RGB", (1, height))
    for y in range(height):
        t = y / max(height - 1, 1)
        base.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    return base.resize((width, height))


def gold_rule(draw, width, y, height=4):
    draw.rectangle([0, y, width, y + height], fill=GILT)
    draw.rectangle([0, y + height, width, y + height + 1], fill=GILT_DIM)


def source_label(draw, xy, size):
    draw.text(xy, "KstyleUI test render over an in-game screenshot", font=font(BODY, size), fill=MUTED)


def labelled(image, shown):
    """A test render with the source label on a forged band under it, LABEL_PX tall where the page draws the picture
    shown pixels wide."""
    from PIL import ImageDraw
    size = max(LABEL_PX, round(LABEL_PX * image.width / shown))
    band = round(size * 1.8)
    out = gradient(image.width, image.height + band, FORGED, FORGED)
    out.paste(image.convert("RGB"), (0, 0))
    source_label(ImageDraw.Draw(out), (round(size * 0.7), image.height + round(size * 0.3)), size)
    return out


def saved(path):
    print(f"{path.relative_to(OUT).as_posix()} {path.stat().st_size} bytes")
    return path


def save_still(image, name, width, label):
    """One picture as a WebP for GitHub and a JPEG for the stores, at width, with the source label when label: a
    paired still is drawn PAIR_SHOWN wide, any other at its own width."""
    from PIL import Image
    image = image.convert("RGB")
    if image.width != width:
        image = image.resize((width, round(image.height * width / image.width)), Image.LANCZOS)
    if label:
        image = labelled(image, PAIR_SHOWN if name in paired() else image.width)
    WEB.mkdir(parents=True, exist_ok=True)
    STORE.mkdir(parents=True, exist_ok=True)
    image.save(WEB / f"{name}.webp", "WEBP", quality=WEB_QUALITY, method=6)
    image.save(STORE / f"{name}.jpg", "JPEG", quality=STORE_QUALITY, optimize=True, progressive=True)
    saved(WEB / f"{name}.webp")
    saved(STORE / f"{name}.jpg")


def stage(work):
    """The Blender renders: hero.png, steps.png and social.png in work, from the inputs stage.py reads."""
    from PIL import Image
    inputs = work / "in"
    inputs.mkdir()
    with Image.open(README_MEDIA / "game_medallions_hero.jpg") as image:
        image.crop(HERO_CROP).save(inputs / "hero_plate.png")
    spec = importlib.util.spec_from_file_location("gallery", ROOT / "Tools/render/gallery.py")
    gallery = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(gallery)
    for scene, frame, name in (("gallery_setup", "setup_welcome", "setup"), ("gallery_options", "options_window", "options")):
        # The window the gallery scene names, cut at the rect it records, as gallery.py cuts it. --report, not
        # --strict: the settings preview names two pieces of client art a render cache may lack, which the strip is
        # too small to show.
        shot = work / f"{scene}.png"
        run = subprocess.run(["bash", "Tools/render/shoot.sh", scene, "--report", "--ppu", str(STAGE_PPU), "--out", shot.as_posix()],
                             cwd=ROOT, capture_output=True, text=True, env={**os.environ, "RENDER_OUTDIR": work.as_posix()})
        if run.returncode:
            raise SystemExit(f"{scene}: shoot.sh exited {run.returncode}\n{run.stdout[-3000:]}{run.stderr[-3000:]}")
        entry = next(f for f in json.loads((work / f"{scene}.json").read_text(encoding="utf-8"))["frames"] if f["name"] == frame)
        with Image.open(shot) as image:
            box = gallery.crop_box(entry["rect"], entry.get("pad", 14), STAGE_PPU, image.width, image.height)
            image.convert("RGB").crop(box).save(inputs / f"{name}.png")
    run = subprocess.run([os.environ.get("BLENDER", "blender"), "--background", "--factory-startup", "--python-exit-code", "1",
                          "--python", (ROOT / "Tools/media/blender/stage.py").as_posix(), "--",
                          ROOT.as_posix(), inputs.as_posix(), work.as_posix()],
                         capture_output=True, text=True, env={**os.environ, "BLENDER_USER_RESOURCES": (work / "blender").as_posix()})
    if run.returncode:
        raise SystemExit(f"stage.py exited {run.returncode}\n{run.stdout[-3000:]}{run.stderr[-3000:]}")


def make_stills():
    from PIL import Image
    with tempfile.TemporaryDirectory() as work:
        work = Path(work)
        stage(work)
        for name, (source, width) in STILLS.items():
            path = work / (source.split(":")[1] + ".png") if source.startswith("stage:") else ROOT / "docs/media" / source
            with Image.open(path) as image:
                save_still(image, name, width, label=not source.startswith("stage:"))
        with Image.open(work / "social.png") as image:
            image.convert("RGB").save(SOCIAL, "JPEG", quality=90, optimize=True, progressive=True)
        saved(SOCIAL)
    make_still_poster("raid")


def clip_frame(work, scene, env, box, standins):
    """One clip frame, rendered fresh and strict over the real forest plate, cut to box."""
    out, plate = Path(tempfile.mkdtemp(dir=work)), (PLATES / "forest-1080.jpg").as_posix()
    cmd = ["bash", "Tools/render/shoot.sh", scene, "--strict", "--ppu", str(CLIP_PPU), "--backdrop", plate,
           "--out", (out / "frame.png").as_posix()] + ([] if standins else ["--no-standins"])
    run = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True,
                         env={**os.environ, **CLIP_ENV, **env, "RENDER_OUTDIR": out.as_posix(), "KSTYLEUI_PLATE": plate})
    if run.returncode:
        raise SystemExit(f"{scene} {env}: shoot.sh exited {run.returncode}\n{run.stdout[-3000:]}{run.stderr[-3000:]}")
    from PIL import Image
    x, y, w, h = (round(v * CLIP_PPU) for v in box)
    with Image.open(out / "frame.png") as image:
        return image.convert("RGB").crop((x, y, x + w, y + h))


def write_gif(path, frames, durations):
    """One palette for the whole clip, so colours hold still from frame to frame."""
    from PIL import Image
    sample = frames[::max(1, len(frames) // 24)]
    stack = Image.new("RGB", (frames[0].width, frames[0].height * len(sample)))
    for i, frame in enumerate(sample):
        stack.paste(frame, (0, i * frame.height))
    palette = stack.quantize(colors=255, method=Image.Quantize.FASTOCTREE)  # median cut turns a few frames' red bar brown
    indexed = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
    indexed[0].save(path, save_all=True, append_images=indexed[1:], duration=durations, loop=0, optimize=True, disposal=1)


def driven_crops(work, cls, env, first, last):
    """Frames first..last of a clip.lua clip, drawn by render.js in one headless Chrome page over the real forest plate
    and cut to the crest box."""
    out = Path(tempfile.mkdtemp(dir=work))
    run = subprocess.run(["luajit", "Tools/render/clip.lua", cls, out.as_posix(), str(DRIVE_FPS), str(first), str(last)],
                         cwd=ROOT, capture_output=True, text=True,
                         env={**os.environ, **CLIP_ENV, **QUIET, "RENDER_PPU": str(CLIP_PPU), "RENDER_TRINKETS": "1", **env})
    if run.returncode:
        raise SystemExit(f"clip.lua {cls} {env} exited {run.returncode}\n{run.stderr[-3000:]}")
    x, y, w, h = (round(v * CLIP_PPU) for v in CREST)
    x0, y0 = (x - 64) / CLIP_PPU, (y - 64) / CLIP_PPU
    x1, y1 = (x + w + 64) / CLIP_PPU, (y + h + 64) / CLIP_PPU

    def reaches(item):  # a turned quad reaches half its diagonal further
        left, top, width, height = item["rect"]
        m = (width ** 2 + height ** 2) ** 0.5 / 2 if item.get("turn") else 0
        return left + width + m > x0 and left - m < x1 and top + height + m > y0 and top - m < y1
    scenes = []
    for i in range(first, last + 1):
        scene = json.loads((out / f"{i:04d}.json").read_text(encoding="utf-8"))
        scenes.append({"screen": scene["screen"], "items": [item for item in scene["items"] if reaches(item)]})
    options = {"ppu": CLIP_PPU, "base": ROOT.as_uri() + "/", "backdrop": (PLATES / "forest-1080.jpg").as_uri()}
    page = out / "clip.html"
    page.write_text(f"""<!doctype html><html><head><meta charset="utf-8"><title>clip</title></head><body><script>
window.FRAMES={json.dumps(scenes)};window.RENDER_OPTIONS={json.dumps(options)};</script>
<script src="{ROOT.as_uri()}/Tools/render/render.js"></script><script>(async () => {{
  const full = document.createElement('canvas'), crop = document.createElement('canvas'), lines = [];
  crop.width = {w}; crop.height = {h};
  for (const scene of window.FRAMES) {{
    await window.renderScene(scene, Object.assign({{ canvas: full }}, window.RENDER_OPTIONS));
    const c = crop.getContext('2d'); c.clearRect(0, 0, {w}, {h}); c.drawImage(full, -{x}, -{y});
    lines.push(crop.toDataURL('image/png'));
  }}
  const out = document.createElement('pre'); out.id = 'frames'; out.textContent = lines.join('\\n');
  document.body.appendChild(out); document.title = 'rendered';
}})().catch(e => {{ document.title = 'error ' + e; }});</script></body></html>""", encoding="utf-8")
    dom = subprocess.run([os.environ.get("CHROME", "google-chrome"), "--headless=new", "--disable-gpu", "--allow-file-access-from-files",
                          "--force-device-scale-factor=1", "--virtual-time-budget=900000", "--dump-dom", page.as_uri()],
                         capture_output=True, text=True, timeout=1800).stdout
    data = re.search(r'<title>rendered</title>.*<pre id="frames">(.*?)</pre>', dom, re.S)
    if not data:
        raise SystemExit(f"clip.lua {cls} {env}: the page did not draw: {re.search(r'<title>(.*?)</title>', dom) or dom[:300]}")
    from PIL import Image
    return [Image.open(io.BytesIO(base64.b64decode(line.split(",", 1)[1]))).convert("RGB") for line in data.group(1).split("\n")]


def make_clip(name):
    """Render a loop's frames (two at a time) and write its web loop, store loop and poster."""
    from concurrent.futures import ThreadPoolExecutor
    if name in DRIVEN:
        with tempfile.TemporaryDirectory() as work:
            clip_frame(work, f"hud_{DRIVEN[name][0][0].lower()}_mac", QUIET, CREST, True)  # writes the stand-ins clips draw
            with ThreadPoolExecutor(2) as pool:
                parts = list(pool.map(lambda s: driven_crops(work, *s[:4]), DRIVEN[name]))
        durations = [1000 // DRIVE_FPS + (hold if i == last else 0) for _, _, first, last, hold in DRIVEN[name]
                     for i in range(first, last + 1)]
        return write_loop(name, [crop for part in parts for crop in part], durations, round(CREST[3] * CLIP_WIDTH / CREST[2]))
    box, shots = CLIPS[name]
    if name == "map" and not os.environ.get("RENDER_MAP_ART"):
        raise SystemExit("map: set RENDER_MAP_ART to the client's Kalimdor map art")
    jobs = [(scene, {**(QUIET if box == CREST else {}), **env, **({clock: str(t)} if clock else {})})
            for scene, env, clock, ts, _ in shots for t in ts]
    with tempfile.TemporaryDirectory() as work:
        crops = [clip_frame(work, *jobs[0], box, True)]
        with ThreadPoolExecutor(2) as pool:
            crops += pool.map(lambda job: clip_frame(work, *job, box, False), jobs[1:])
    durations = [FRAME_MS + (hold if i == len(ts) - 1 else 0) for _, _, _, ts, hold in shots for i in range(len(ts))]
    return write_loop(name, crops, durations, round(box[3] * CLIP_WIDTH / box[2]))


def framed(crops, height):
    """Frame crops on the forged ground at CLIP_WIDTH, with the source label under them."""
    from PIL import Image, ImageDraw
    pad, label = 16, 34
    ground = gradient(CLIP_WIDTH + 2 * pad, height + pad + label, SLAB_TOP, FORGED)
    draw = ImageDraw.Draw(ground)
    gold_rule(draw, ground.width, 0, 2)
    gold_rule(draw, ground.width, ground.height - 4, 2)
    source_label(draw, (pad, height + pad + 5), 18)
    frames = []
    for crop in crops:
        frame = ground.copy()
        rounded_paste(frame, crop.resize((CLIP_WIDTH, height), Image.LANCZOS), (pad, pad), radius=10)
        frames.append(frame)
    return frames


def write_loop(name, crops, durations, height):
    """The web loop (animated AVIF), the store loop (a GIF of the STORE_CUT beat at STORE_LOOP_WIDTH) and, for a
    loop behind a poster, its poster, all from the same fresh frames."""
    from PIL import Image
    frames = framed(crops, height)
    WEB.mkdir(parents=True, exist_ok=True)
    STORE.mkdir(parents=True, exist_ok=True)
    frames[0].save(WEB / f"{name}.avif", save_all=True, append_images=frames[1:], duration=durations, loop=0,
                   quality=LOOP_QUALITY)
    saved(WEB / f"{name}.avif")
    start, stop = STORE_CUT[name]
    at, cut, cut_ms = 0, [], []
    for frame, ms in zip(frames, durations):
        if start <= at / 1000 < stop:
            cut.append(frame.resize((STORE_LOOP_WIDTH, round(frame.height * STORE_LOOP_WIDTH / frame.width)), Image.LANCZOS))
            cut_ms.append(ms)
        at += ms
    write_gif(STORE / f"{name}.gif", cut, cut_ms)
    saved(STORE / f"{name}.gif")
    if name in POSTERS:
        at, shown = 0, crops[-1]
        for crop, ms in zip(crops, durations):
            if at / 1000 >= POSTERS[name]:
                shown = crop
                break
            at += ms
        write_poster(name, shown)
    print(f"{name}: {len(frames)} frames {sum(durations) / 1000:.1f} s, store {len(cut)} frames {sum(cut_ms) / 1000:.1f} s")


def write_poster(name, crop):
    """A POSTER_WIDTH still that links to its loop: the picture, a play mark and a source label sized to read."""
    from PIL import Image, ImageDraw
    pad, label = 8, 22
    inner = POSTER_WIDTH - 2 * pad
    shown = crop.convert("RGB")
    shown = shown.resize((inner, round(shown.height * inner / shown.width)), Image.LANCZOS)
    poster = gradient(POSTER_WIDTH, shown.height + pad + label, SLAB_TOP, FORGED)
    rounded_paste(poster, shown, (pad, pad), radius=6)
    draw = ImageDraw.Draw(poster)
    gold_rule(draw, poster.width, poster.height - 2, 1)
    source_label(draw, (pad, shown.height + pad + 3), 13)
    if POSTERS.get(name) is not None:  # a play mark on the label line, clear of the picture: this still opens a loop
        r, cx, cy = 8, poster.width - pad - 8, shown.height + pad + 12
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=GILT, width=1)
        draw.polygon([(cx - 3, cy - 5), (cx - 3, cy + 5), (cx + 5, cy)], fill=GILT_LIT)
        play = font(BODY_BOLD, 13)
        draw.text((cx - r - 6 - draw.textlength("Play", font=play), shown.height + pad + 3), "Play", font=play, fill=GILT_LIT)
    poster.save(WEB / f"poster-{name}.webp", "WEBP", quality=POSTER_QUALITY, method=6)
    poster.save(STORE / f"poster-{name}.jpg", "JPEG", quality=STORE_QUALITY, optimize=True, progressive=True)
    saved(WEB / f"poster-{name}.webp")
    saved(STORE / f"poster-{name}.jpg")


def make_still_poster(name):
    from PIL import Image
    with Image.open(ROOT / "docs/media" / STILLS[name][0]) as image:
        write_poster(name, image)


def rounded_paste(img, thumb, xy, radius=14):
    from PIL import Image, ImageDraw
    mask = Image.new("L", thumb.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, thumb.width, thumb.height], radius=radius, fill=255)
    img.paste(thumb, xy, mask)
    ImageDraw.Draw(img).rounded_rectangle(
        [xy[0], xy[1], xy[0] + thumb.width, xy[1] + thumb.height], radius=radius, outline=EDGE, width=2)


TEST_RENDERS = {source for source, _ in STILLS.values() if not source.startswith("stage:")}


def make_gallery():
    from PIL import Image
    GALLERY_DIR.mkdir(parents=True, exist_ok=True)
    for old in GALLERY_DIR.glob("*.*"):
        old.unlink()
    for name, source, width in GALLERY:
        if width or source in TEST_RENDERS:
            with Image.open(ROOT / "docs/media" / source) as image:
                image = image.convert("RGB")
                if width:
                    image = image.resize((width, round(image.height * width / image.width)), Image.LANCZOS)
                if source in TEST_RENDERS:
                    image = labelled(image, GALLERY_SHOWN)
                image.save(GALLERY_DIR / name, quality=87, optimize=True, progressive=True)
        else:
            shutil.copyfile(ROOT / "docs/media" / source, GALLERY_DIR / name)
        print("gallery/" + name)
    for store in ("curseforge.md", "wago.md"):
        path = ROOT / "docs/store" / store
        text = path.read_text(encoding="utf-8")
        for name, _, _ in GALLERY:
            with Image.open(GALLERY_DIR / name) as image:
                size = f"{image.width}×{image.height}"
            text = re.sub(r"(\| `gallery/" + re.escape(name) + r"` \| )[^|]+", r"\g<1>" + size + " ", text)
        path.write_text(text, encoding="utf-8", newline="\n")


# The master's own lines, which render() turns into each page's markup:
#   ![alt](pic:NAME) or ![alt](loop:NAME)          a still, or the loop that plays on open
#   ::row loop:NAME | alt | text                   a poster that links to its loop (pic:NAME: to its still), beside text
#   ::pair pic:A | alt | text || pic:B | alt | text  two stills side by side, each with a line under it
# and <details><summary>TITLE</summary> ... </details>, which GitHub folds and the stores show as a ## TITLE section.
PICTURE = re.compile(r"!\[([^\]]*)\]\((pic|loop):([a-z]+)\)")


def address(page, kind, name, poster=False):
    """Where a page finds a picture: GitHub reads the branch's own files by relative path, the stores read main."""
    if page == "github":
        ext = "webp" if kind == "pic" or poster else "avif"
        return f"docs/media/marketing/web/{'poster-' if poster else ''}{name}.{ext}"
    ext = "jpg" if kind == "pic" or poster else "gif"
    return f"{RAW_MAIN}docs/media/marketing/store/{'poster-' if poster else ''}{name}.{ext}"


def inline(text):
    """The markdown a row's text uses, as HTML for GitHub's table cells, which read no markdown."""
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", text)


def html_attr(text):
    return text.replace("&", "&amp;").replace('"', "&quot;")


def paired():
    """The stills the master shows side by side in a ::pair line."""
    lines = [line for line in MASTER.read_text(encoding="utf-8").splitlines() if line.startswith("::pair ")]
    return set(re.findall(r"pic:([a-z]+)", "\n".join(lines)))


def picture_alt(page, alt, kind, name):
    return STORE_ALT.get(name, alt) if page == "store" and kind == "loop" else alt


def render(master, page):
    """The master description as page "github" (README) or "store" (CurseForge and Wago)."""
    out, rows = [], []
    raw = RAW_COMMIT.format(media_commit()) if page == "github" else None

    def flush():
        if rows:
            out.append("<table>\n" + "\n".join(rows) + "\n</table>\n" if page == "github" else "\n\n".join(rows) + "\n")
            rows.clear()

    for line in master.strip("\n").split("\n"):
        if line.startswith("::row "):
            spec, alt, text = (part.strip() for part in line[len("::row "):].split(" | ", 2))
            kind, name = spec.split(":")
            # The poster is the link's only content, so its alt names what a click does.
            alt = ("Play the clip: " if kind == "loop" else "Open the full picture: ") + picture_alt(page, alt, kind, name)
            poster, target = address(page, "pic", name, poster=True), address(page, kind, name)
            if page == "github":
                # The file itself on raw.githubusercontent.com, where the browser plays it. A relative link opens
                # GitHub's file viewer, which shows no AVIF, and with ?raw=true the README page's own navigation
                # answers an error page; only a link to another host leaves that navigation.
                rows.append(f'<tr><td width="{POSTER_WIDTH}"><a href="{raw}{target}"><img src="{poster}" width="{POSTER_WIDTH}" '
                            f'alt="{html_attr(alt)}"></a></td><td>{inline(text)}</td></tr>')
            else:
                rows.append(f"[![{alt}]({poster})]({target})\n\n{text}")
            continue
        flush()
        if line.startswith("::pair "):
            halves = [[part.strip() for part in half.split(" | ", 2)] for half in line[len("::pair "):].split(" || ")]
            if page == "github":
                cells = "".join(f'<td width="50%"><img src="{address(page, *spec.split(":"))}" alt="{html_attr(alt)}"></td>'
                                for spec, alt, _ in halves)
                lines = "".join(f"<td>{inline(text)}</td>" for _, _, text in halves)
                out.append(f"<table>\n<tr>{cells}</tr>\n<tr>{lines}</tr>\n</table>")
            else:
                out.append("\n\n".join(f"![{alt}]({address(page, *spec.split(':'))})\n\n{text}" for spec, alt, text in halves))
            continue
        if page == "store":
            summary = re.fullmatch(r"<summary>(.+)</summary>", line)
            if line in ("<details>", "</details>"):
                if out and out[-1] == "":
                    out.pop()
                continue
            if summary:
                line = "## " + summary.group(1)
        out.append(PICTURE.sub(lambda m: f"![{picture_alt(page, *m.groups())}]({address(page, m.group(2), m.group(3))})", line))
    flush()
    return re.sub(r"\n{3,}", "\n\n", "\n".join(out)).strip("\n")


def build_pages():
    master = MASTER.read_text(encoding="utf-8")
    (ROOT / "README.md").write_text(README_HEADER + render(master, "github") + "\n" + README_FOOTER,
                                    encoding="utf-8", newline="\n")
    for rel in ("docs/store/curseforge.md", "docs/store/wago.md"):
        path = ROOT / rel
        text = path.read_text(encoding="utf-8")
        start = text.index("```markdown\n") + len("```markdown\n")
        end = text.index("\n```", start)
        path.write_text(text[:start] + render(master, "store") + text[end:], encoding="utf-8", newline="\n")
    print("pages regenerated from docs/store/description.md")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--pages", action="store_true", help="also regenerate the three pages")
    parser.add_argument("--clips", nargs="*", metavar="NAME", help="render these loops (all when none is named)")
    parser.add_argument("--no-stills", action="store_true", help="leave the stills and the Blender renders as they are")
    args = parser.parse_args(argv)
    if args.clips is not None:
        for name in args.clips or [*CLIPS, *DRIVEN]:
            make_clip(name)
    if not args.no_stills:
        make_stills()
    make_gallery()
    if args.pages:
        build_pages()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
