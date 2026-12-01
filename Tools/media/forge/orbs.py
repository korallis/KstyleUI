"""Bake the class centrepieces: the race vessels and the mage's orb into Medallions/Orbs/, the hunter's bow into Medallions/Bow/,
the rogue's vial into Medallions/Vial/, the warrior's shield into Medallions/Shield/, the paladin's hammer into
Medallions/Hammer/, the warlock's soul shard into Medallions/Shard/, the shaman's totem into Medallions/Totem/ and the
druid's antlers into Medallions/Antler/ and the priest's halo into Medallions/Halo/.

The orb replaces the crest's painted emblem in the hub's opening (KstyleUI_ActionBars/SlabOrb.lua). orb.py, the Blender rig,
renders each layer framed on its glass alone; this packs the frames for the game:

- Vessel<Race>: the race's vessel and the empty dark glass on clear film, 256 px, drawn solid.
- Light<School>: the light that fills the glass, a 32-frame loop in 256 px cells of an 8x4 sheet (8 across, 4 down), additive.
- Core<School>: the star's bright heart and the rays it sheds while the cooldown is ready, 128 px cells, additive.
- Meniscus<School>: the bright band at the light's surface while it rises, a 256x32 strip, additive.
- Glass: the glass's rim and highlight over everything, 256 px, additive.
- Clear, Barrage, Heat, Rime1, Rime2: the procs (Clearcasting's glitter, Missile Barrage's three missiles, Heating Up's
  fire, Fingers of Frost's rime for one charge and the second), 128 px cells, additive; each rime is the difference its
  charge makes to the glass, so the two stack.

The hunter's bow (--klass hunter) packs into Media/Textures/Medallions/Bow/ in the same shapes:

- Light<Tree>, Core<Tree>, Meniscus<Tree>: the wind for Beast Mastery, Marksmanship and Survival, its lit broadhead and
  its gust line, additive.
- Frame: the bow and arrow on clear film over the wind, 256 px, drawn solid in place of the glass.
- Rapid: Rapid Killing's three spectral arrows, 128 px cells, additive.

The rogue's vial (--klass rogue) packs into Media/Textures/Medallions/Vial/ in the same shapes:

- Light<Tree>, Core<Tree>, Meniscus<Tree>: the poison for Assassination, Combat and Subtlety, its glowing heart and fumes,
  and its surface band, additive.
- Frame: the glass vial, its stopper and the two daggers crossed behind it, on clear film over the poison, 256 px.
- Mask: the poison's outline in white, 256 px over the glass's diameter, which masks the meniscus to the vial.
- Cold, Venom, Premeditation, Mark: Cold Blood's threads of blood, Venom's boiling, Premeditation's ring of smoke and Death
  Mark's brand, 128 px cells, additive.

The warrior's shield (--klass warrior) packs into Media/Textures/Medallions/Shield/ the same way:

- Light<Tree>, Core<Tree>, Meniscus<Tree>: the battle fire in the shield's face for Arms, Fury and Protection, the crossed
  blades lit when ready, and the fire's hot surface, additive.
- Frame: the iron rim and the two crossed longswords on clear film over the fire, 256 px, drawn solid.
- Gore: Gore Drinker's three trails of blood, 128 px cells, additive, one exact turn.
- Reckless: Reckless Swings' blade arcs, masked to the vessel's rim as Heat is and shown a quarter of the rim per stack.

The paladin's hammer (--klass paladin) packs into Media/Textures/Medallions/Hammer/ in the same shapes:

- Light<Tree>, Core<Tree>, Meniscus<Tree>: the sunburst for Holy, Protection and Retribution, the hammer's lit sun stone
  and its glory, and the sunburst's fill line, additive.
- Frame: the warhammer on clear film over the sunburst, 256 px, drawn solid.
- Favor, Infusion, Shieldsworn, Reckoning: Divine Favor's crown of rays, Infusion of Light's rising motes, Shieldsworn's
  ward and Reckoning's lightning, 128 px cells, additive; Reckoning burns in the band round the glass's edge, as Heating
  Up does, so each stored attack's quarter reads.

The warlock's soul shard (--klass warlock) packs into Media/Textures/Medallions/Shard/ the same way:

- Light<Tree>, Core<Tree>, Meniscus<Tree>: the soul fire for Demonology and Destruction, the shard's lit fault lines and
  the fire's surface line for all three trees, additive. Affliction's violet fill is the mage's LightArcane, shared by colour.
- Frame: the shard and its briars on clear film over the fire, 256 px, drawn solid.
- Amplify, Trance: Amplify Curse's six circling runes and Shadow Trance's three wisps, 128 px cells, additive.

The shaman's totem (--klass shaman) packs into Media/Textures/Medallions/Totem/ the same way:

- Light<Tree>, Core<Tree>, Meniscus<Tree>: the storm for Elemental and Enhancement and the tide for Restoration, the
  totem's burning eyes, element stones and wing-to-beak lightning, and the storm's fill line, additive.
- Frame: the carved thunderbird totem on clear film over the storm, 256 px, drawn solid.
- Static, Globe1, Globe2, Globe3, Maelstrom, Stormstrike, Swift: Clearcasting's static, Water Shield's three globes (one
  layer each, so a globe goes out with each charge spent), Maelstrom Weapon's whirl round the rim, shown a fifth of the
  rim per stack, Improved Stormstrike's crackle along the wings and Nature's Swiftness's ring of wind,
  128 px cells, additive.

The druid's antlers (--klass druid) pack into Media/Textures/Medallions/Antler/ the same way:

- LightBalance, MeniscusBalance: Balance's moonlit mist with its stars and its surface line, additive. Feral's fire and
  Restoration's green are the hunter's LightBeast and LightSurvival with their meniscus strips, shared by colour.
- Core<Tree>: the moon and the antlers' edges lit for Balance, Feral and Restoration, additive.
- Frame: the stag antlers, the crescent moon cradling a full moon, and the oak leaves and acorn at their foot, on clear film
  over the light, 256 px, drawn solid.
- Swift, Clear, Lacerate: Nature's Swiftness's three green streaks, Clearcasting's six drifting oak leaves and Lacerate's claw
  marks, 128 px cells, additive; Lacerate burns in the band round the glass's edge, as Heating Up does, so each stack's fifth reads.

The priest's halo (--klass priest) packs into Media/Textures/Medallions/Halo/ the same way:

- Light<Tree>, Meniscus<Tree>, Core<Tree>: the sunburst and its fill line for Discipline and Shadow, and the star's lit
  jewel and its glory for all three trees, additive. Holy's gold sunburst and fill line are the paladin's LightHoly and
  MeniscusHoly, shared by colour.
- Frame: the silver star and its gilt halo on clear film over the sunburst, 256 px, drawn solid.
- Focus, Purpose: Inner Focus's rings drawing in to the star's heart and Holy Purpose's shafts of gold, 128 px cells,
  additive.

Layers framed on the glass are rendered with the glass at radius 1 and sized in game by the race's glass radius, so one
light serves every vessel. A loop renders twice its frames and cross-fades the second half into the first in linear
light, so it closes without a seam; the missiles circle exactly one turn instead.

    python3 Tools/media/forge/orbs.py [--blender PATH] [--work DIR] [--only Vessel,Light,...] [--out DIR] [--klass hunter|rogue|warrior|paladin|warlock|shaman|druid|priest]

Needs Blender 5.x (BLENDER, --blender or blender on the PATH), numpy and Pillow.
"""
import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE)]

from finish import to_lin, to_srgb

RACES = {"human": "Human", "gnome": "Gnome", "orc": "Orc", "scourge": "Scourge", "troll": "Troll", "skyborne": "Skyborne",
         "dwarf": "Dwarf", "nightelf": "NightElf", "tauren": "Tauren"}
SCHOOLS = ("arcane", "fire", "frost")
TREES = ("beast", "marks", "survival")
POISONS = ("assassination", "combat", "subtlety")
ARMS = ("arms", "fury", "prot")
VIRTUES = ("holy", "prot", "ret")
SHARDS = ("affliction", "demonology", "destruction")
STORMS = ("elemental", "enhancement", "restoration")
GROVES = ("balance", "feral", "restoration")
PRAYERS = ("disc", "holy", "shadow")
CELLS, SECONDS, MASTER, SAMPLES = 32, 1.6, 512, 24
COLUMNS = 8  # 32 frames pack 8 across and 4 down, so a 256 px cell sheet stays 2048x1024
RIME = 1.8  # frost on glass is faint beside the light it covers
# name: (layer, school, cell px, light gain, or a gain per channel); a proc is lit in its own school, and Clearcasting's
# pale mist is tinted arcane and kept faint so the light under it still reads; Heating Up's flames
# burn only in a band round the glass's edge (RIM), where the light is dim, so each stack's third of the rim reads even over a
# full fire orb
SHEETS = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in SCHOOLS},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in SCHOOLS},
    "Clear": ("clear", "arcane", 128, (0.07, 0.03, 0.1)),
    "Barrage": ("barrage", "arcane", 128, 1.0),
    "Heat": ("heat", "fire", 128, (1.6, 0.7, 0.25)),
}
BOW = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in TREES},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in TREES},
    "Rapid": ("rapid", "marks", 128, 1.0),
}
VIAL = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in POISONS},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in POISONS},
    "Cold": ("cold", "assassination", 128, 1.0),
    "Venom": ("venom", "assassination", 128, 1.0),
    "Premeditation": ("premeditation", "subtlety", 128, 1.0),
    "Mark": ("mark", "subtlety", 128, 1.0),
}
SHIELD = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in ARMS},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in ARMS},
    "Gore": ("gore", "fury", 128, 1.0),
    "Reckless": ("reckless", "fury", 128, 1.4),
}
HAMMER = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in VIRTUES},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in VIRTUES},
    "Favor": ("favor", "holy", 128, 1.0),
    "Infusion": ("infusion", "holy", 128, 1.0),
    "Shieldsworn": ("shieldsworn", "prot", 128, 1.0),
    "Reckoning": ("reckoning", "prot", 128, 1.0),
}
SHARD = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in SHARDS if s != "affliction"},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in SHARDS},
    "Amplify": ("amplify", "affliction", 128, 1.0),
    "Trance": ("trance", "affliction", 128, 1.0),
}
TOTEM = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in STORMS},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in STORMS},
    "Static": ("static", "elemental", 128, 1.0),
    **{f"Globe{n}": (f"globe{n}", "restoration", 128, 1.0) for n in (1, 2, 3)},
    "Maelstrom": ("maelstrom", "enhancement", 128, 1.4),
    "Stormstrike": ("stormstrike", "enhancement", 128, 1.0),
    "Swift": ("swift", "restoration", 128, 1.0),
}
ANTLER = {
    "LightBalance": ("light", "balance", 256, 1.0),
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in GROVES},
    "Swift": ("swift", "restoration", 128, 1.0),
    "Clear": ("omen", "restoration", 128, 1.0),
    "Lacerate": ("lacerate", "feral", 128, 1.4),
}
HALO = {
    **{f"Light{s.capitalize()}": ("light", s, 256, 1.0) for s in PRAYERS if s != "holy"},
    **{f"Core{s.capitalize()}": ("core", s, 128, 1.0) for s in PRAYERS},
    "Focus": ("focus", "holy", 128, 1.0),
    "Purpose": ("purpose", "holy", 128, 1.0),
}
FOLDERS = {"mage": "Orbs", "hunter": "Bow", "rogue": "Vial", "warrior": "Shield", "paladin": "Hammer", "warlock": "Shard", "shaman": "Totem",
           "druid": "Antler", "priest": "Halo"}
ART = {"hunter": "bow", "rogue": "vial", "warrior": "shield", "paladin": "hammer", "warlock": "shard", "shaman": "totem", "druid": "antler",
       "priest": "halo"}


def render(blender, env, work, race, layer, school="", re=0.0, klass="mage"):
    out = work / f"{klass}-{race}-{layer}-{school or 'none'}"
    shutil.rmtree(out, ignore_errors=True)
    cmd = [blender, "-b", "--factory-startup", "--python-exit-code", "1", "--python", str(HERE / "orb.py"), "--", race, str(out),
           "--repo", str(ROOT), "--layer", layer, "--size", str(MASTER), "--samples", str(SAMPLES), "--cells", str(CELLS),
           "--seconds", str(SECONDS), "--klass", klass]
    if school:
        cmd += ["--school", school]
    if re:
        cmd += ["--re", str(re)]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, env=env)
    return sorted(out.glob(f"{layer}_*.png"))


def linear(path):
    return to_lin(np.asarray(Image.open(path).convert("RGB"), np.float32) / 255)


def loop(frames):
    """Cross-fade frames N..2N-1 into 0..N-1: frame i is (1 - i/N) of frame N+i and i/N of frame i, so the last runs on into the first."""
    n = len(frames) // 2
    if n * 2 != len(frames):
        return frames
    return [(1 - i / n) * frames[n + i] + (i / n) * frames[i] for i in range(n)]


def shrink(lin, size):
    chans = [Image.fromarray(lin[..., k].astype(np.float32)).resize((size, size), Image.LANCZOS) for k in range(3)]
    return np.clip(np.stack([np.asarray(c) for c in chans], -1), 0, None)


def straight(rgb):
    # Additive light stored as straight RGBA, as the other Medallions additive sheets are: alpha is the brightest channel and
    # the colour is divided by it, so the game's ADD blend (colour times alpha) draws the same light and black is clear.
    alpha = rgb.max(-1)
    safe = np.maximum(alpha, 1)[..., None].astype(np.float32)
    colour = np.clip(rgb.astype(np.float32) * 255 / safe + 0.5, 0, 255).astype(np.uint8)
    return np.concatenate([colour, alpha[..., None]], -1)


def write_rgb(lin, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    rgb = (to_srgb(lin) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(straight(rgb), "RGBA").save(path, optimize=True)
    return path


def fade(lin, inner, outer=1.0):
    """Fade the light to black between two radii, as shares of the half cell, so no bloom reaches the cell's square edge."""
    n = lin.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    r = np.hypot(x - (n - 1) / 2, y - (n - 1) / 2) / (n / 2)
    k = np.clip((outer - r) / (outer - inner), 0, 1)
    return lin * (k * k * (3 - 2 * k))[..., None]


RIM = (0.74, 0.9, 0.975)  # inner, full and outer radius of Heating Up's band, as shares of the half cell


def rim(lin):
    n = lin.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    r = np.hypot(x - (n - 1) / 2, y - (n - 1) / 2) / (n / 2)
    k = np.clip(np.minimum((r - RIM[0]) / (RIM[1] - RIM[0]), (RIM[2] - r) / (RIM[2] - RIM[1])), 0, 1)
    return lin * (k * k * (3 - 2 * k))[..., None]


def sheet(frames, cell, gain):
    rows = -(-len(frames) // COLUMNS)
    out = np.zeros((cell * rows, cell * COLUMNS, 3), np.float32)
    for i, f in enumerate(frames):
        y, x = divmod(i, COLUMNS)
        out[y * cell:(y + 1) * cell, x * cell:(x + 1) * cell] = shrink(f, cell) * np.asarray(gain, np.float32)
    return out


def vessel(blender, env, work, race, path, layer="vessel", klass="mage"):
    f = render(blender, env, work, race, layer, "", 1.0 if layer != "vessel" else 0.0, klass)[0]
    img = np.asarray(Image.open(f).convert("RGBA"), np.float32) / 255
    lin = to_lin(img[..., :3]) * img[..., 3:4]
    rgb = shrink(lin, 256)
    a = np.clip(np.asarray(Image.fromarray(img[..., 3]).resize((256, 256), Image.LANCZOS)), 0, 1)
    rgb = to_srgb(rgb / np.maximum(a[..., None], 1e-6))
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.concatenate([rgb, a[..., None]], -1) * 255 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)
    return path


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blender", default=os.environ.get("BLENDER") or shutil.which("blender"))
    parser.add_argument("--work", type=Path, help="keep the rendered frames here")
    parser.add_argument("--only", default="", help="comma-separated texture names (VesselHuman, LightArcane, Glass, Meniscus, Rime...)")
    parser.add_argument("--out", type=Path, help="default Media/Textures/Medallions/Orbs, or .../Bow for the hunter, .../Vial for the rogue, .../Shield for the warrior, .../Hammer for the paladin, .../Shard for the warlock, .../Totem for the shaman, .../Antler for the druid, .../Halo for the priest")
    parser.add_argument("--klass", default="mage", choices=tuple(FOLDERS), help="mage: the vessels and the orb; hunter: the bow; rogue: the vial; warrior: the shield; paladin: the hammer; warlock: the soul shard; shaman: the totem; druid: the antlers; priest: the halo")
    args = parser.parse_args(argv)
    other = args.klass != "mage"
    args.out = args.out or ROOT / "Media/Textures/Medallions" / FOLDERS[args.klass]
    if not args.blender:
        parser.error("no Blender found; set BLENDER or pass --blender")
    only = set(filter(None, args.only.split(",")))
    work = args.work or Path(tempfile.mkdtemp(prefix="orbs-"))
    env = dict(os.environ)
    env.setdefault("BLENDER_USER_RESOURCES", str(work / "blender-user"))

    def wanted(name):
        return not only or name in only or any(name.startswith(o) for o in only)

    made = []
    for race, title in ({} if other else RACES).items():
        name = "Vessel" + title
        if wanted(name):
            made.append(vessel(args.blender, env, work, race, args.out / f"{name}.png"))
    if other and wanted("Frame"):
        made.append(vessel(args.blender, env, work, "human", args.out / "Frame.png", ART[args.klass], args.klass))
    if args.klass == "rogue" and wanted("Mask"):
        # white with the outline in alpha, as Textures/OrbMask.png is, so the game's mask reads the outline from alpha
        white = linear(render(args.blender, env, work, "human", "mask", "", 1.0, "rogue")[0])
        a = np.clip(np.asarray(Image.fromarray(white[..., 0].astype(np.float32)).resize((256, 256), Image.LANCZOS)), 0, 1)
        rgba = np.concatenate([np.full((256, 256, 3), 255, np.uint8), (a[..., None] * 255 + 0.5).astype(np.uint8)], -1)
        args.out.mkdir(parents=True, exist_ok=True)
        Image.fromarray(rgba, "RGBA").save(args.out / "Mask.png", optimize=True)
        made.append(args.out / "Mask.png")
    for name, (layer, school, cell, gain) in {"mage": SHEETS, "hunter": BOW, "rogue": VIAL, "warrior": SHIELD, "paladin": HAMMER, "warlock": SHARD, "shaman": TOTEM, "druid": ANTLER, "priest": HALO}[args.klass].items():
        if wanted(name):
            # the glass's edge sits at 1/1.025 of the half cell (orb.py frames 2.05 glass radii); the core's rays fade out
            inner = 0.55 if layer == "core" else 0.95
            frames = [fade(linear(f), inner) for f in render(args.blender, env, work, "human", layer, school, 1.0, args.klass)]
            # the barrage, Rapid Killing, Gore Drinker, Shadow Trance, Amplify Curse and the druid's Nature's Swiftness and
            # Clearcasting leaves render one exact turn or its share (orb.py); every other layer crossfades its two halves
            once = layer in ("barrage", "rapid", "gore", "trance", "amplify") or (args.klass == "druid" and layer in ("swift", "omen"))
            frames = frames if once else loop(frames)
            frames = [rim(f) for f in frames] if layer in ("heat", "reckless", "reckoning", "maelstrom", "lacerate") else frames
            made.append(write_rgb(sheet(frames, cell, gain), args.out / f"{name}.png"))
    if not other and wanted("Glass"):
        glass = linear(render(args.blender, env, work, "human", "glass", "", 1.0)[0])
        made.append(write_rgb(shrink(glass, 256), args.out / "Glass.png"))
    for school in {"mage": SCHOOLS, "hunter": TREES, "rogue": POISONS, "warrior": ARMS, "paladin": VIRTUES, "warlock": SHARDS, "shaman": STORMS, "druid": ("balance",),
                   "priest": ("disc", "shadow")}[args.klass]:
        name = "Meniscus" + school.capitalize()
        if wanted(name):
            band = linear(render(args.blender, env, work, "human", "meniscus", school, 1.0, args.klass)[0])
            mid = band.shape[0] // 2
            strip = band[mid - MASTER // 16:mid + MASTER // 16]
            chans = [Image.fromarray(strip[..., k].astype(np.float32)).resize((256, 32), Image.LANCZOS) for k in range(3)]
            made.append(write_rgb(np.clip(np.stack([np.asarray(c) for c in chans], -1), 0, None), args.out / f"{name}.png"))
    if not other and wanted("Rime"):
        glass = linear(render(args.blender, env, work, "human", "glass", "frost", 1.0)[0])
        one = [linear(f) for f in render(args.blender, env, work, "human", "rime1", "frost", 1.0)]
        two = [linear(f) for f in render(args.blender, env, work, "human", "rime2", "frost", 1.0)]
        first = loop([np.clip(f - glass, 0, None) for f in one])
        second = loop([np.clip(b - a, 0, None) for a, b in zip(one, two)])
        made.append(write_rgb(sheet(first, 128, RIME), args.out / "Rime1.png"))
        made.append(write_rgb(sheet(second, 128, RIME), args.out / "Rime2.png"))
    for path in made:
        print(path.relative_to(args.out), hashlib.sha256(path.read_bytes()).hexdigest())
    if not args.work:
        shutil.rmtree(work)


if __name__ == "__main__":
    main()
