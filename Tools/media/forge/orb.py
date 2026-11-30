"""orb.py: Blender 5.3, headless. Design render of the power orb that replaces the crest hub's painted crest.

One centrepiece per class, one vessel per race round it. The mage's is a glass orb (an arcane crystal star in its orbit
rings, wrapped in swirling mage light); the hunter's (--klass hunter) is a winged spirit bow, drawn and nocked, with the
tree's wind rising behind it; the warrior's (--klass warrior) is two longswords crossed over a round shield's iron rim,
with the tree's battle fire rising in the shield's face; the paladin's (--klass paladin) is a gilt warhammer standing in the
tree's sunburst; the warlock's (--klass warlock) is a soul shard in purple briars, soul fire rising behind it
and its fault lines lit from within; the shaman's (--klass shaman) is a carved thunderbird totem standing in the tree's storm;
the druid's (--klass druid) is a pair of stag antlers cradling a silver moon over oak leaves and an acorn, moonlight, fire
or green rising behind them; the priest's (--klass priest) is a silver eight-point star in a gilt halo, standing in the
tree's sunburst as the paladin's hammer does. The light is the signature cooldown's charge: full is ready, spent it drains
and rises again as the cooldown recovers. A proc floods it with its school's own effect.

    blender -b --factory-startup --python-exit-code 1 --python orb.py -- RACE OUT --repo REPO [--klass mage|hunter|warrior|paladin|warlock|shaman|druid|priest]
        [--story race|procs] [--school arcane|fire|frost|beast|marks|survival|arms|fury|prot|holy|ret|affliction|demonology|destruction|elemental|enhancement|restoration|balance|feral|disc|shadow]
        [--proc clearcasting|missile|heating|fingers|rapid|gore|reckless|favor|infusion|shieldsworn|reckoning|trance|amplify|static|globe1|maelstrom|stormstrike|swift|omen|lacerate|focus|purpose] [--frames a:b|n,n] [--size 720] [--samples 24]
"""
import argparse
import math
import random
import sys
import time
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
ap = argparse.ArgumentParser()
ap.add_argument("race")
ap.add_argument("out")
ap.add_argument("--repo", required=True)
ap.add_argument("--klass", default="mage", choices=("mage", "hunter", "rogue", "warrior", "paladin", "warlock", "shaman", "druid", "priest"))
ap.add_argument("--story", default="race")
ap.add_argument("--proc", default="clearcasting")
ap.add_argument("--frames", default="")
ap.add_argument("--size", type=int, default=720)
ap.add_argument("--samples", type=int, default=24)
ap.add_argument("--scale", type=float, default=2.9, help="ortho scale: the frame's width in opening radii")
ap.add_argument("--noring", action="store_true", help="the orb alone on black, for the bake")
ap.add_argument("--save", default="")
ap.add_argument("--school", default="", help="arcane, fire, frost, a hunter's, a rogue's, a warrior's, a paladin's, a warlock's or a priest's tree: light it in that tree's colour")
ap.add_argument("--layer", default="", help="bake one in-game layer: " + ", ".join(sorted(["vessel", "light", "glass", "core", "meniscus", "clear", "barrage", "heat", "rime1", "rime2", "bow", "rapid", "vial", "mask", "cold", "venom", "premeditation", "mark", "shield", "gore", "reckless", "hammer", "favor", "infusion", "shieldsworn", "reckoning", "shard", "amplify", "trance", "totem", "static", "globe1", "globe2", "globe3", "maelstrom", "stormstrike", "swift", "antler", "omen", "lacerate", "halo", "focus", "purpose"])))
ap.add_argument("--re", type=float, default=0.0, help="the glass's radius in opening radii, over the race's own")
ap.add_argument("--cells", type=int, default=16, help="frames in a layer's loop")
ap.add_argument("--seconds", type=float, default=1.6, help="a layer loop's length")
args = ap.parse_args(argv)
RACE = args.race
KLASS = args.klass
REPO = Path(args.repo)
OUT = Path(args.out)
OUT.mkdir(parents=True, exist_ok=True)

FPS, DUR = 24, 12.0
NFR = int(FPS * DUR)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def srgb(hexv):
    def lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(lin(int(hexv[i:i + 2], 16) / 255.0) for i in (0, 2, 4)) + (1.0,)


# the class colour the preview's hub wears: the mage's (Core/Appearance.lua), the hunter's jewelHawk, the rogue's gold, the
# warrior's gilt, the paladin's jewelHoly, the warlock's jewelShard, the druid's pipDruidGlow or the priest's pipPriestGlow
# (Core/Tokens.lua)
MAGE = {"mage": "3fc7eb", "hunter": "aad372", "rogue": "ffd36e", "warrior": "c69b6d", "paladin": "f2c14e", "warlock": "a46bff",
        "shaman": "2a8cff", "druid": "ffa62e", "priest": "ffd36e"}[args.klass]
ARCANE = "e07bff"    # schoolArcane (Core/Tokens.lua)
FIRE = "ff7a1a"
FROST = "6fd6ff"     # schoolFrost
SCHOOL = {"clearcasting": ARCANE, "missile": ARCANE, "heat1": FIRE, "heat2": FIRE, "heat3": FIRE, "heating": FIRE,
          "fingers": FROST, "fingers1": FROST}
RACES = {
    "human": dict(re=0.78, ramp=["000000", "04102e", "0d3f86", MAGE, "b4f0ff", "ffffff"], accent="f3dca4",
                  twist=2.2, scale=2.4, rim="9fe6ff", deep="050b18"),
    "gnome": dict(re=0.72, ramp=["000000", "031a2a", "0b5a80", MAGE, "c9f7ff", "ffffff"], accent="fff0a0",
                  twist=2.8, scale=2.8, rim="b8f2ff", deep="040d14"),
    "orc": dict(re=0.74, ramp=["000000", "120a1c", "153d70", MAGE, "d6f5ff", "ffffff"], accent="ff6a20",
                twist=1.8, scale=2.2, rim="9fe6ff", deep="0e0606"),
    "scourge": dict(re=0.76, ramp=["000000", "120626", "26307e", MAGE, "c8f0ff", "ffffff"], accent="8dff6a",
                    twist=2.4, scale=2.3, rim="b8b0ff", deep="0a0612"),
    "troll": dict(re=0.74, ramp=["000000", "021c22", "0a5664", MAGE, "c4fff6", "ffffff"], accent="4dffb8",
                  twist=2.6, scale=2.5, rim="8ff7e8", deep="041012"),
    "skyborne": dict(re=0.74, ramp=["000000", "081428", "2c6aa8", "7fd8f5", "e6faff", "ffffff"], accent="ffffff",
                     twist=3.4, scale=2.1, rim="e6f6ff", deep="08101c"),
    # the three vessels the hunter brought (KSTY-166 piece 1); their ramps only light a mage's glass
    "dwarf": dict(re=0.74, ramp=["000000", "04102e", "0d3f86", MAGE, "b4f0ff", "ffffff"], accent="ffd08a",
                  twist=2.0, scale=2.4, rim="ffe0b0", deep="0e0a06"),
    "nightelf": dict(re=0.76, ramp=["000000", "04102e", "0d3f86", MAGE, "b4f0ff", "ffffff"], accent="e6dcff",
                     twist=2.6, scale=2.3, rim="d8d0ff", deep="0a0814"),
    "tauren": dict(re=0.72, ramp=["000000", "04102e", "0d3f86", MAGE, "b4f0ff", "ffffff"], accent="ffe6b8",
                   twist=2.2, scale=2.5, rim="ffe8c8", deep="0e0806"),
}
R = dict(RACES[RACE])
# the light in each tree's school colour (Core/Tokens.lua schoolArcane, schoolFire, schoolFrost); the race keeps its vessel,
# its swirl and its accent
SCHOOLS = {"arcane": (ARCANE, ["000000", "160428", "4a1a8a", ARCANE, "f2d6ff", "ffffff"], "f3dca4"),
           "fire": (FIRE, ["000000", "260600", "8a2604", FIRE, "ffd890", "fffbf0"], "ffd060"),
           "frost": (FROST, ["000000", "021a2e", "0b5a80", FROST, "d6f8ff", "ffffff"], "e6fbff"),
           # the hunter's three trees' wind: Beast Mastery in schoolFire, Marksmanship in schoolFrost, Survival in schoolNature
           # (Core/Tokens.lua); the accent tints the leaves that ride the wind
           "beast": ("ff8a3d", ["000000", "1a0a02", "6b2a08", "ff8a3d", "ffd4a8", "ffffff"], "ffd4a8"),
           "marks": ("6fd6ff", ["000000", "02141c", "0b4a66", "6fd6ff", "c8f2ff", "ffffff"], "e6fbff"),
           "survival": ("6fdc5a", ["000000", "06160a", "1e5a1a", "6fdc5a", "cff4c4", "ffffff"], "e8ffd8"),
           # the rogue's three poisons: Assassination in schoolNature, Combat in the rogue rail's gold (pipPriestGlow), Subtlety in
           # schoolShadow (Core/Tokens.lua)
           "assassination": ("6fdc5a", ["000000", "041806", "1a6a14", "6fdc5a", "d4ffc0", "ffffff"], "e8ffd8"),
           "combat": ("ffd36e", ["000000", "1e1002", "7a4a08", "ffc23a", "fff0b8", "ffffff"], "fff0b8"),
           "subtlety": ("9d7bff", ["000000", "0e0626", "3a1f8a", "9d7bff", "e2d8ff", "ffffff"], "e2d8ff"),
           # the warrior's three trees' battle fire, the plan's colours: Arms in amber, Fury in blood red, Protection in steel blue
           "arms": ("ffa62e", ["000000", "1c0c00", "6e3604", "ffa62e", "ffe0a0", "ffffff"], "ffe6b0"),
           "fury": ("e8242a", ["000000", "1e0204", "760a10", "e8242a", "ffb0a0", "fff4f0"], "ffc0b0"),
           "prot": ("6ea6ea", ["000000", "02081a", "123c78", "6ea6ea", "d0e6ff", "ffffff"], "e0eeff"),
           # the paladin's sunburst: Holy in gold, Retribution in fire; its Protection follows below
           "holy": ("ffd24a", ["000000", "1a1002", "6b4a08", "ffd24a", "fff0b8", "ffffff"], "fff4d0"),
           "ret": (FIRE, ["000000", "260600", "8a2604", FIRE, "ffd890", "fffbf0"], "ffd060"),
           # the warlock's three trees' soul fire: Affliction in schoolArcane's violet, Demonology in fel green, Destruction in
           # schoolFire; the accent tints the embers
           "affliction": ("e07bff", ["000000", "160428", "4a1a8a", "e07bff", "f2d6ff", "ffffff"], "f2d6ff"),
           "demonology": ("7cff3a", ["000000", "061a02", "1f6a08", "7cff3a", "d8ffb8", "ffffff"], "e0ffc0"),
           "destruction": ("ff7a1a", ["000000", "260600", "8a2604", "ff7a1a", "ffd890", "fffbf0"], "ffd060"),
           # the shaman's three trees' storm, the plan's colours: Elemental in schoolFrost, Enhancement in gold, Restoration in sea teal
           "elemental": (FROST, ["000000", "021a2e", "0b5a80", FROST, "d6f8ff", "ffffff"], "e6fbff"),
           "enhancement": ("ffc23a", ["000000", "1e1002", "7a4a08", "ffc23a", "fff0b8", "ffffff"], "fff0b8"),
           "restoration": ("2ee6c8", ["000000", "021a16", "0a5a50", "2ee6c8", "c8fff4", "ffffff"], "e0fffa"),
           # the druid's Balance in moonlight and Feral in the hunter's Beast Mastery fire, whose light it shares by colour
           "balance": ("dfe6ff", ["000000", "0a0e24", "34447e", "b8c6ff", "eef2ff", "ffffff"], "ffffff"),
           "feral": ("ff8a3d", ["000000", "1a0a02", "6b2a08", "ff8a3d", "ffd4a8", "ffffff"], "ffd4a8")}
# the shaman's and the druid's Restoration share a name; the druid's takes the hunter's Survival green, whose light it shares
if KLASS == "druid":
    SCHOOLS["restoration"] = ("6fdc5a", ["000000", "06160a", "1e5a1a", "6fdc5a", "cff4c4", "ffffff"], "e8ffd8")
# the priest's three trees' sunburst: Discipline in moon white, Holy in the paladin's gold (the same light), Shadow in schoolShadow
SCHOOLS["disc"] = ("dce6ff", ["000000", "0a0e1a", "34405e", "dce6ff", "f4f8ff", "ffffff"], "f4f8ff")
SCHOOLS["shadow"] = ("9d7bff", ["000000", "0e0626", "3a1f8a", "9d7bff", "e2d8ff", "ffffff"], "e2d8ff")
# both Protection trees are named prot; the paladin's sunburst takes a softer steel blue than the warrior's fire
if KLASS == "paladin":
    SCHOOLS["prot"] = ("7fa8d8", ["000000", "060e1a", "1c3a66", "7fa8d8", "d6e6f8", "ffffff"], "eef4ff")
LIGHT = MAGE
if args.school:
    LIGHT, R["ramp"], R["accent"] = SCHOOLS[args.school]
if args.re:
    R["re"] = args.re
for _k in ("rapid", "gore", "reckless", "favor", "infusion", "shieldsworn", "reckoning", "static", "globe1", "maelstrom", "stormstrike", "swift", "omen", "lacerate", "focus", "purpose"):
    SCHOOL[_k] = LIGHT
RE = R["re"]


def ease(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def lerp(a, b, x):
    return a + (b - a) * x


# ----------------------------------------------------------------------------------------------- the story
BASE = dict(level=1.0, power=0.34, speed=0.05, star=0.35, sharp=5.0, accent=0.2, glyph=0.0, spin=0.015, men=0.0, light=0.6,
            clear=0.0, bolts=0.0, fire=0.0, fh=1.0, rime=0.0, arcs=0.0, rays=0.0, favor=0.0, infusion=0.0, shieldsworn=0.0, reckoning=0.0,
            trance=0.0, amplify=0.0, static=0.0, globe1=0.0, globe2=0.0, globe3=0.0, maelstrom=0.0, stormstrike=0.0, swift=0.0,
            omen=0.0, lacerate=0.0,
            focus=0.0, purpose=0.0)
IDLE = dict(BASE)
CHARGE = dict(BASE, level=0.04, power=0.58, speed=0.10, star=0.22, sharp=5.0, accent=0.35, glyph=0.15, spin=0.22, men=1.0, light=0.7)
READY = dict(BASE, power=0.64, speed=0.13, star=1.3, sharp=5.5, accent=0.45, glyph=0.6, spin=0.05, light=1.0, rays=0.22, arcs=0.05)
PROC_BASE = dict(READY, power=0.68, speed=0.30, star=1.6, sharp=7.0, accent=0.8, glyph=1.0, spin=0.3, light=1.4, rays=0.55, arcs=0.6)
PROCS = {
    "rapid": dict(PROC_BASE, bolts=1.0),  # the hunter's Rapid Killing: spectral arrows streaking round inside the wind
    "gore": dict(PROC_BASE, bolts=1.0),  # the warrior's Gore Drinker: drops of blood drawn round inside the shield
    "reckless": dict(PROC_BASE, fire=1.0),  # the warrior's Reckless Swings: blade arcs sweeping the vessel's rim
    "favor": dict(PROC_BASE, favor=1.0),  # the paladin's procs, each its own layer over the hammer
    "infusion": dict(PROC_BASE, infusion=1.0),
    "shieldsworn": dict(PROC_BASE, shieldsworn=1.0),
    "reckoning": dict(PROC_BASE, reckoning=1.0),
    "trance": dict(PROC_BASE, trance=1.0),  # the warlock's Shadow Trance: shadow wisps winding round the shard
    "amplify": dict(PROC_BASE, amplify=1.0),  # Amplify Curse waiting: curse runes circling the shard
    "static": dict(PROC_BASE, static=1.0),  # the shaman's procs, each its own layer over the totem
    "globe1": dict(PROC_BASE, globe1=1.0, globe2=1.0, globe3=1.0),
    "maelstrom": dict(PROC_BASE, maelstrom=1.0),
    "stormstrike": dict(PROC_BASE, stormstrike=1.0),
    # Nature's Swiftness waiting: the shaman's ring of wind round the totem, or the druid's green streaks round the antlers
    "swift": dict(PROC_BASE, swift=1.0),
    "omen": dict(PROC_BASE, omen=1.0),  # the druid's Clearcasting: pale oak leaves drifting round the moon
    "lacerate": dict(PROC_BASE, lacerate=1.0),  # Lacerate on the target: claw marks bleeding round the rim
    "focus": dict(PROC_BASE, focus=1.0),  # the priest's Inner Focus waiting: rings drawing in to the star's heart
    "purpose": dict(PROC_BASE, purpose=1.0),  # Holy Purpose: shafts of gold between the star's points
    "clearcasting": dict(PROC_BASE, clear=1.0),
    "missile": dict(PROC_BASE, bolts=1.0, clear=0.25),
    "heat1": dict(PROC_BASE, power=0.6, fire=0.95, fh=0.36, arcs=0.15, rays=0.25, speed=0.18, star=1.3),
    "heat2": dict(PROC_BASE, power=0.58, fire=1.0, fh=0.66, arcs=0.3, rays=0.4, speed=0.24, star=1.45),
    "heat3": dict(PROC_BASE, fire=1.0, fh=1.0, power=0.55),
    "fingers": dict(PROC_BASE, rime=1.0, power=0.6, speed=0.16),
    "fingers1": dict(PROC_BASE, rime=0.5, power=0.62, speed=0.14, rays=0.35, arcs=0.3),
}


def mix(a, b, x):
    return {k: lerp(a[k], b[k], x) for k in a}


def wave(t, start, length, r0, r1, amp, key):
    if start <= t < start + length:
        u = (t - start) / length
        return [(lerp(r0, r1, 1 - (1 - u) ** 2), amp * (1 - u) ** 1.5, key)]
    return []


def flash_at(t, start, length, amp):
    return amp * (1 - (t - start) / length) ** 2 if start <= t < start + length else 0.0


def stepped(t, steps, prev):
    """Walk a list of (start, state) steps, easing 0.25 s into each."""
    s, last = dict(prev), prev
    for start, st in steps:
        if t >= start:
            s = mix(last, st, ease((t - start) / 0.25))
            last = st
    return s, last


def proc_steps(proc, t0):
    if proc == "heating":  # Heating Up: one third of fire per stack, the orb erupts at three
        return [(t0, PROCS["heat1"]), (t0 + 0.6, PROCS["heat2"]), (t0 + 1.2, PROCS["heat3"])], t0 + 1.2
    if proc == "fingers":  # Fingers of Frost: two charges of rime, one spent
        return [(t0, PROCS["fingers"]), (t0 + 1.3, PROCS["fingers1"])], t0
    return [(t0, PROCS[proc])], t0


def story_race(t, proc):
    steps, big = proc_steps(proc, 9.0)
    P = steps[-1][1]
    if t < 2.0:
        s = dict(IDLE)
    elif t < 2.5:  # the signature cooldown is cast: the light discharges
        x = (t - 2.0) / 0.5
        s = mix(IDLE, CHARGE, ease(x))
        s["level"] = lerp(1.0, CHARGE["level"], ease(x))
        s["power"] = lerp(1.4, CHARGE["power"], ease(x))
        s["men"] = ease(x)
        s["arcs"] = 0.8 * (1 - x)
    elif t < 6.5:  # charging: the cooldown recovers linearly, as the engine's duration does
        x = (t - 2.5) / 4.0
        s = dict(CHARGE)
        s["level"] = lerp(CHARGE["level"], 1.0, x)
        s["star"] = lerp(0.22, 0.5, x)
        s["glyph"] = lerp(0.1, 0.4, x)
        s["men"] = 1.0 if x < 0.97 else (1 - x) / 0.03
    elif t < 9.0:  # ready
        s = mix(CHARGE, READY, ease((t - 6.5) / 0.5))
        s["level"] = 1.0
        s["men"] = 0.0
        s["star"] = READY["star"] + 0.8 * max(0.0, 1 - (t - 6.5) / 0.6)
    elif t < 11.0:  # the proc
        s, _ = stepped(t, steps, READY)
    else:  # spent: settle to rest
        s = mix(P, IDLE, ease((t - 11.0) / 1.0))
    sc = SCHOOL.get(proc, ARCANE)
    s["waves"] = (wave(t, 2.0, 0.45, 0.25, 1.0, 0.6, MAGE) + wave(t, 6.5, 0.7, 0.3, 1.32, 1.0, MAGE)
                  + wave(t, big, 0.55, 0.2, 1.45, 1.3, sc) + wave(t, big + 0.2, 0.65, 0.2, 1.38, 0.7, "ffffff"))[:2]
    s["flash"] = (flash_at(t, 2.0, 0.35, 0.7) + flash_at(t, 6.5, 0.45, 0.8) + flash_at(t, 9.0, 0.4, 0.8)
                  + (flash_at(t, big, 0.4, 1.0) if big > 9.0 else 0.0))
    s["school"] = sc
    return s


GALLERY = [("clearcasting", 0.2, [(0.2, "clearcasting")], 2.2), ("missile", 2.6, [(2.6, "missile")], 4.6),
           ("heating", 5.0, [(5.0, "heat1"), (5.6, "heat2"), (6.2, "heat3")], 7.6),
           ("fingers", 8.0, [(8.0, "fingers"), (9.2, "fingers1")], 10.2)]


def story_procs(t):
    """Every proc in turn over a ready orb."""
    s = dict(READY)
    sc = ARCANE
    waves, flash = [], 0.0
    for kind, a, steps, b in GALLERY:
        sc_k = SCHOOL[kind]
        st = [(x, PROCS[k]) for x, k in steps]
        if a <= t < b + 0.3:
            s, last = stepped(t, st, READY)
            if t >= b:
                s = mix(last, READY, ease((t - b) / 0.3))
            sc = sc_k
        for x, k in steps:
            big = k in ("clearcasting", "missile", "heat3", "fingers")
            waves += wave(t, x, 0.55, 0.2, 1.45, 1.2 if big else 0.6, sc_k)
            flash += flash_at(t, x, 0.4, 0.9 if big else 0.35)
    s["waves"] = waves[:2]
    s["flash"] = flash
    s["school"] = sc
    return s


def story(t):
    return story_procs(t) if args.story == "procs" else story_race(t, args.proc)


# the preview's 12 s timeline; a layer bake (--layer) renders its own fixed states and never reads it
STATES = []
phase = spin = turn = 0.0
for f in range(0 if args.layer else NFR):
    t = f / FPS
    s = story(t)
    phase += s["speed"] / FPS
    spin += s["spin"] / FPS
    turn += (0.011 + 0.03 * s["glyph"]) / FPS
    s.update(t=t, phase=phase, spinA=spin * 2 * math.pi, turn=turn * 2 * math.pi)
    STATES.append(s)

# ----------------------------------------------------------------------------------------------- node helpers
class Graph:
    def __init__(self, mat):
        mat.use_nodes = True
        self.nt = mat.node_tree
        self.N = self.nt.nodes
        self.L = self.nt.links
        for n in list(self.N):
            self.N.remove(n)
        self.values = {}

    def node(self, kind, **props):
        n = self.N.new(kind)
        for k, v in props.items():
            setattr(n, k, v)
        return n

    def feed(self, sock, v):
        if isinstance(v, (int, float)):
            sock.default_value = v
        elif isinstance(v, tuple):
            sock.default_value = v
        else:
            self.L.new(v, sock)

    def m(self, op, a, b=None, clamp=False):
        n = self.node("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.feed(n.inputs[0], a)
        if b is not None:
            self.feed(n.inputs[1], b)
        return n.outputs[0]

    def v(self, op, a, b=None, scale=None):
        n = self.node("ShaderNodeVectorMath", operation=op)
        self.feed(n.inputs[0], a)
        if b is not None:
            self.feed(n.inputs[1], b)
        if scale is not None:
            self.feed(n.inputs["Scale"], scale)
        return n.outputs["Value" if op in ("LENGTH", "DOT_PRODUCT", "DISTANCE") else "Vector"]

    def xyz(self, x, y, z=0.0):
        n = self.node("ShaderNodeCombineXYZ")
        self.feed(n.inputs[0], x)
        self.feed(n.inputs[1], y)
        self.feed(n.inputs[2], z)
        return n.outputs[0]

    def sep(self, vec):
        n = self.node("ShaderNodeSeparateXYZ")
        self.feed(n.inputs[0], vec)
        return n.outputs

    def smooth(self, x, lo, hi):
        n = self.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP", clamp=True)
        self.feed(n.inputs["Value"], x)
        self.feed(n.inputs["From Min"], lo)
        self.feed(n.inputs["From Max"], hi)
        return n.outputs["Result"]

    def value(self, name, v=0.0):
        n = self.node("ShaderNodeValue")
        n.outputs[0].default_value = v
        self.values[name] = n
        return n.outputs[0]

    def rgb(self, hexv):
        n = self.node("ShaderNodeRGB")
        n.outputs[0].default_value = srgb(hexv)
        return n.outputs[0]

    def mixc(self, fac, a, b):
        n = self.node("ShaderNodeMix", data_type="RGBA", blend_type="MIX")
        self.feed(n.inputs["Factor"], fac)
        self.feed(n.inputs[6], a)
        self.feed(n.inputs[7], b)
        return n.outputs[2]

    def addc(self, a, b):
        n = self.node("ShaderNodeMix", data_type="RGBA", blend_type="ADD")
        n.inputs["Factor"].default_value = 1.0
        self.feed(n.inputs[6], a)
        self.feed(n.inputs[7], b)
        return n.outputs[2]

    def scalec(self, c, f):
        n = self.node("ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
        n.inputs["Factor"].default_value = 1.0
        self.feed(n.inputs[6], c)
        g = self.node("ShaderNodeCombineColor")
        self.feed(g.inputs[0], f)
        self.feed(g.inputs[1], f)
        self.feed(g.inputs[2], f)
        self.L.new(g.outputs[0], n.inputs[7])
        return n.outputs[2]

    def ramp(self, fac, stops):
        n = self.node("ShaderNodeValToRGB")
        els = n.color_ramp.elements
        while len(els) < len(stops):
            els.new(0.5)
        for el, (pos, hexv) in zip(els, stops):
            el.position = pos
            el.color = srgb(hexv)
        self.feed(n.inputs["Fac"], fac)
        return n.outputs["Color"]

    def additive(self, color, strength=1.0):
        e = self.node("ShaderNodeEmission")
        self.feed(e.inputs["Color"], color)
        self.feed(e.inputs["Strength"], strength)
        tr = self.node("ShaderNodeBsdfTransparent")
        add = self.node("ShaderNodeAddShader")
        self.L.new(e.outputs[0], add.inputs[0])
        self.L.new(tr.outputs[0], add.inputs[1])
        out = self.node("ShaderNodeOutputMaterial")
        self.L.new(add.outputs[0], out.inputs["Surface"])

    def emissive(self, color, strength=1.0):
        e = self.node("ShaderNodeEmission")
        self.feed(e.inputs["Color"], color)
        self.feed(e.inputs["Strength"], strength)
        out = self.node("ShaderNodeOutputMaterial")
        self.L.new(e.outputs[0], out.inputs["Surface"])


GRAPHS = []


def material(name, blended=True, cull=True):
    mat = bpy.data.materials.new(name)
    mat.surface_render_method = "BLENDED" if blended else "DITHERED"
    mat.use_backface_culling = cull
    g = Graph(mat)
    GRAPHS.append(g)
    return mat, g


def metal(name, base, rough=0.35, metallic=1.0, noise=0.0, emit=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(base)
    b.inputs["Metallic"].default_value = metallic
    b.inputs["Roughness"].default_value = rough
    if noise:
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = 18.0
        tex.inputs["Detail"].default_value = 6.0
        rmp = nt.nodes.new("ShaderNodeMapRange")
        rmp.inputs["To Min"].default_value = rough - noise
        rmp.inputs["To Max"].default_value = rough + noise
        nt.links.new(tex.outputs["Fac"], rmp.inputs["Value"])
        nt.links.new(rmp.outputs["Result"], b.inputs["Roughness"])
    if emit:
        b.inputs["Emission Color"].default_value = srgb(emit[0])
        b.inputs["Emission Strength"].default_value = emit[1]
    return mat


# ----------------------------------------------------------------------------------------------- mesh helpers
def link(ob):
    scene.collection.objects.link(ob)
    return ob


def mesh_obj(name, build, mat=None, smooth=True):
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    ob = link(bpy.data.objects.new(name, me))
    if mat:
        ob.data.materials.append(mat)
    return ob


def uvsphere(name, r, mat, segs=96, rings=48):
    return mesh_obj(name, lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=r), mat)


def torus(name, Rm, rm, mat, segs=160, rsegs=20, loc=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    def build(bm):
        verts = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring = []
            for j in range(rsegs):
                b = 2 * math.pi * j / rsegs
                x = (Rm + rm * math.cos(b)) * math.cos(a)
                y = (Rm + rm * math.cos(b)) * math.sin(a)
                z = rm * math.sin(b)
                ring.append(bm.verts.new((x, y, z)))
            verts.append(ring)
        for i in range(segs):
            for j in range(rsegs):
                bm.faces.new((verts[i][j], verts[(i + 1) % segs][j], verts[(i + 1) % segs][(j + 1) % rsegs], verts[i][(j + 1) % rsegs]))
    ob = mesh_obj(name, build, mat, smooth)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def disc(name, r, mat, segs=128, z=0.0, inner=0.0):
    def build(bm):
        if inner <= 0:
            bmesh.ops.create_circle(bm, cap_ends=True, segments=segs, radius=r)
        else:
            outer = [bm.verts.new((r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), 0)) for i in range(segs)]
            inn = [bm.verts.new((inner * math.cos(2 * math.pi * i / segs), inner * math.sin(2 * math.pi * i / segs), 0)) for i in range(segs)]
            for i in range(segs):
                bm.faces.new((inn[i], outer[i], outer[(i + 1) % segs], inn[(i + 1) % segs]))
    ob = mesh_obj(name, build, mat, True)
    ob.location.z = z
    return ob


def plane(name, size, mat, z):
    def build(bm):
        uv = bm.loops.layers.uv.new("UVMap")
        bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=size / 2)
        for f in bm.faces:
            for lp in f.loops:
                co = lp.vert.co
                lp[uv].uv = (co.x / size + 0.5, co.y / size + 0.5)
    ob = mesh_obj(name, build, mat, True)
    ob.location.z = z
    return ob


def tube(name, pts, mat, bevel=0.02, res=24, closed=False, taper=None):
    """A bevelled curve through pts [(x,y,z[,radius])]."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = bevel
    cu.bevel_resolution = 6
    cu.resolution_u = res
    cu.use_fill_caps = True
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(pts) - 1)
    for bp, p in zip(sp.bezier_points, pts):
        bp.co = p[:3]
        bp.handle_left_type = bp.handle_right_type = "AUTO"
        bp.radius = p[3] if len(p) > 3 else 1.0
    sp.use_cyclic_u = closed
    ob = link(bpy.data.objects.new(name, cu))
    ob.data.materials.append(mat)
    return ob


def cone(name, r1, r2, depth, mat, segs=24, loc=(0, 0, 0), direction=(0, 0, 1), smooth=True):
    def build(bm):
        bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r1, radius2=r2, depth=depth)
    ob = mesh_obj(name, build, mat, smooth)
    d = Vector(direction).normalized()
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    ob.location = Vector(loc) + d * depth / 2
    return ob


def ico(name, r, mat, loc=(0, 0, 0), sub=2, smooth=True):
    ob = mesh_obj(name, lambda bm: bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r), mat, smooth)
    ob.location = loc
    return ob


def no_shadow(*obs):
    for o in obs:
        o.visible_shadow = False


SPINNERS = []  # (object, axis, rate, base Euler)
# ----------------------------------------------------------------------------------------------- the hub around the orb
def image_plane(name, file, size, z, mode, colour=None, base=1.0):
    mat, g = material(name)
    img = bpy.data.images.load(str(REPO / file))
    tex = g.node("ShaderNodeTexImage", image=img, interpolation="Cubic", extension="CLIP")
    g.L.new(g.node("ShaderNodeTexCoord").outputs["UV"], tex.inputs["Vector"])
    a = tex.outputs["Alpha"]
    if mode == "over":
        e = g.node("ShaderNodeEmission")
        if colour:
            g.L.new(g.mixc(1.0, tex.outputs["Color"], g.rgb(colour)), e.inputs["Color"])
            a = g.m("MULTIPLY", a, base)
        else:
            g.L.new(tex.outputs["Color"], e.inputs["Color"])
        tr = g.node("ShaderNodeBsdfTransparent")
        mx = g.node("ShaderNodeMixShader")
        g.feed(mx.inputs[0], a)
        g.L.new(tr.outputs[0], mx.inputs[1])
        g.L.new(e.outputs[0], mx.inputs[2])
        out = g.node("ShaderNodeOutputMaterial")
        g.L.new(mx.outputs[0], out.inputs["Surface"])
    else:  # the texture added in a colour, as the hub's ADD layers draw
        amt = g.value("amt", base)
        c = g.scalec(g.mixc(0.0, g.rgb(colour), g.rgb(colour)), g.m("MULTIPLY", g.m("MULTIPLY", a, tex.outputs["Color"]), amt))
        g.additive(c)
    ob = plane(name, size, mat, z)
    no_shadow(ob)
    return ob, g


HUB = 150.0 / 118.0  # the ring's outer radius in opening radii (Slab.lua: ring 150, opening 118)
backdrop_mat, bg = material("Backdrop", blended=False)
tc = bg.node("ShaderNodeTexCoord").outputs["Object"]
rr = bg.v("LENGTH", tc)
bg.emissive(bg.mixc(bg.smooth(rr, 0.5, 2.4), bg.rgb("1a1d24"), bg.rgb("07080a")))
backdrop = plane("Backdrop", 8.0, backdrop_mat, -4.0)
no_shadow(backdrop)
hub_glow_mat, hg = material("HubGlow")
tcg = hg.node("ShaderNodeTexCoord").outputs["Object"]
rg = hg.v("LENGTH", tcg)
hub_glow_amt = hg.value("amt", 0.3)
hg.additive(hg.scalec(hg.rgb(MAGE), hg.m("MULTIPLY", hg.m("EXPONENT", hg.m("MULTIPLY", hg.m("MULTIPLY", rg, rg), -1.6)), hub_glow_amt)))
hub_glow = plane("HubGlow", 4.4, hub_glow_mat, -3.0)
no_shadow(hub_glow)
# the crest's ring, enamel and rune glyphs frame the preview only; a layer bake draws the orb alone
if not (args.noring or args.layer):
    ring, _ = image_plane("Ring", "Media/Textures/Medallions/Ring256.png", 2 * HUB, -0.3, "over")
    enamel, _ = image_plane("Enamel", "Media/Textures/Medallions/Enamel256.png", 2 * HUB, -0.29, "over", MAGE, 0.35)
    glyphs, glyph_g = image_plane("RuneGlyphs", "Media/Textures/Medallions/RuneGlyphs.png", 2 * HUB, -0.28, "add", MAGE, 0.25)
else:
    ring = enamel = glyphs = glyph_g = None
    backdrop.hide_render = True
    hub_glow.hide_render = True

# ----------------------------------------------------------------------------------------------- the orb
back_mat, bk = material("Back", blended=False, cull=False)
tcb = bk.node("ShaderNodeTexCoord").outputs["Object"]
rb = bk.v("LENGTH", tcb)
bk.emissive(bk.mixc(bk.smooth(rb, 0.0, 1.0), bk.rgb(R["deep"]), bk.rgb("010203")))
back = disc("BackGlass", RE * 1.005, back_mat, z=-1.6)
no_shadow(back)

# the light: a surface shader that marches six slices through the sphere behind each front point
energy_mat, eg = material("Energy")
P = eg.node("ShaderNodeTexCoord").outputs["Object"]
px, py, pz = eg.sep(P)
level = eg.value("level", 1.0)
power = eg.value("power", 1.0)
phs = eg.value("phase", 0.0)
sharp = eg.value("sharp", 5.0)
acc_amt = eg.value("accent", 0.3)
men = eg.value("men", 0.0)
clear = eg.value("clear", 0.0)
fire = eg.value("fire", 0.0)
fh = eg.value("fh", 1.0)  # how high the fire stands: one third per Heating Up stack
t_abs = eg.value("time", 0.0)
lvl_y = eg.m("SUBTRACT", eg.m("MULTIPLY", level, 2.08), 1.04)  # 0..1 to the sphere's -1..1
ang = eg.m("MULTIPLY", phs, 2 * math.pi)
surf = eg.m("MULTIPLY", eg.m("SINE", eg.m("ADD", eg.m("MULTIPLY", px, 7.0), eg.m("MULTIPLY", ang, 3.0))), 0.018)
yy = eg.m("ADD", py, surf)
fillm = eg.m("SUBTRACT", 1.0, eg.smooth(eg.m("SUBTRACT", yy, lvl_y), -0.02, 0.02))
fh_y = eg.m("SUBTRACT", eg.m("MULTIPLY", fh, 2.3), 1.15)
fmask = eg.m("SUBTRACT", 1.0, eg.smooth(eg.m("SUBTRACT", eg.m("ADD", yy, eg.m("MULTIPLY", surf, 3.0)), fh_y), -0.12, 0.06))
NS = 6
acc_d = acc_a = acc_f = None
for k in range(NS):
    zk = eg.m("MULTIPLY", pz, 1 - 2 * (k + 0.5) / NS)
    pk = eg.xyz(px, py, zk)
    r = eg.v("LENGTH", pk)
    inner = eg.m("SUBTRACT", 1.0, r)
    rot = eg.node("ShaderNodeVectorRotate", rotation_type="Y_AXIS")
    eg.feed(rot.inputs["Vector"], pk)
    eg.feed(rot.inputs["Angle"], eg.m("ADD", ang, eg.m("MULTIPLY", inner, R["twist"])))
    rot2 = eg.node("ShaderNodeVectorRotate", rotation_type="Z_AXIS")
    eg.L.new(rot.outputs[0], rot2.inputs["Vector"])
    eg.feed(rot2.inputs["Angle"], eg.m("ADD", eg.m("MULTIPLY", ang, 0.35), eg.m("MULTIPLY", inner, R["twist"] * 0.6)))
    n = eg.node("ShaderNodeTexNoise", noise_dimensions="4D")
    eg.L.new(rot2.outputs[0], n.inputs["Vector"])
    eg.feed(n.inputs["W"], eg.m("MULTIPLY", phs, 0.6))
    n.inputs["Scale"].default_value = R["scale"]
    n.inputs["Detail"].default_value = 3.0
    n.inputs["Roughness"].default_value = 0.55
    n.inputs["Distortion"].default_value = 0.35
    ridge = eg.m("SUBTRACT", 1.0, eg.m("ABSOLUTE", eg.m("SUBTRACT", eg.m("MULTIPLY", n.outputs["Fac"], 2.0), 1.0)))
    fil = eg.m("POWER", ridge, sharp)
    body = eg.smooth(n.outputs["Fac"], 0.42, 0.85)
    core = eg.m("EXPONENT", eg.m("MULTIPLY", eg.m("MULTIPLY", r, r), -14.0))
    dens = eg.m("ADD", eg.m("MULTIPLY", fil, 1.25), eg.m("ADD", eg.m("MULTIPLY", body, 0.32), eg.m("MULTIPLY", core, 0.7)))
    lvl_k = eg.m("SUBTRACT", 1.0, eg.smooth(eg.m("SUBTRACT", yy, lvl_y), -0.02, 0.02))
    dens = eg.m("MULTIPLY", dens, eg.m("ADD", eg.m("MULTIPLY", lvl_k, 0.95), 0.05))
    # accent: a second, finer field, sparks or wisps in the race's colour
    n2 = eg.node("ShaderNodeTexNoise", noise_dimensions="4D")
    eg.L.new(rot2.outputs[0], n2.inputs["Vector"])
    eg.feed(n2.inputs["W"], eg.m("ADD", eg.m("MULTIPLY", phs, 1.1), 7.3))
    n2.inputs["Scale"].default_value = R["scale"] * 2.4
    n2.inputs["Detail"].default_value = 2.0
    ad = eg.m("MULTIPLY", eg.smooth(n2.outputs["Fac"], 0.64, 0.74), lvl_k)
    # fire: tongues rising through the orb, a flame noise scrolling upward
    fv = eg.v("ADD", eg.v("MULTIPLY", pk, (2.2, 1.3, 2.2)), eg.xyz(0.0, eg.m("MULTIPLY", t_abs, -1.6), 0.0))
    fn = eg.node("ShaderNodeTexNoise", noise_dimensions="4D")
    eg.L.new(fv, fn.inputs["Vector"])
    eg.feed(fn.inputs["W"], eg.m("MULTIPLY", t_abs, 0.7))
    fn.inputs["Scale"].default_value = 2.2
    fn.inputs["Detail"].default_value = 4.0
    fn.inputs["Distortion"].default_value = 0.8
    rise = eg.smooth(eg.m("SUBTRACT", eg.m("MULTIPLY", fn.outputs["Fac"], 1.6), eg.m("MULTIPLY", eg.m("ADD", py, 1.0), 0.3)), 0.3, 0.72)
    acc_d = dens if acc_d is None else eg.m("ADD", acc_d, dens)
    acc_a = ad if acc_a is None else eg.m("ADD", acc_a, ad)
    acc_f = rise if acc_f is None else eg.m("ADD", acc_f, rise)
avg = eg.m("DIVIDE", acc_d, NS)
total = eg.m("MULTIPLY", avg, power)
band = eg.m("EXPONENT", eg.m("MULTIPLY", eg.m("POWER", eg.m("DIVIDE", eg.m("SUBTRACT", yy, lvl_y), 0.03), 2.0), -1.0))
total = eg.m("ADD", total, eg.m("MULTIPLY", band, eg.m("MULTIPLY", men, 0.75)))
stops = R["ramp"]
col = eg.ramp(eg.m("MINIMUM", total, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), stops)))
acol = eg.scalec(eg.rgb(R["accent"]), eg.m("MULTIPLY", eg.m("DIVIDE", acc_a, NS), eg.m("MULTIPLY", acc_amt, 1.8)))
col = eg.addc(col, acol)
# clearcasting: the light turns clear, white and arcane violet, glittering
spark = eg.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="F1")
eg.L.new(P, spark.inputs["Vector"])
eg.feed(spark.inputs["W"], eg.m("MULTIPLY", t_abs, 2.5))
spark.inputs["Scale"].default_value = 22.0
glit = eg.m("MULTIPLY", eg.m("SUBTRACT", 1.0, eg.smooth(spark.outputs["Distance"], 0.0, 0.06)), fillm)
clr = eg.addc(eg.scalec(eg.ramp(eg.m("MINIMUM", eg.m("MULTIPLY", avg, 1.15), 1.0), [(0.0, "000000"), (0.3, "4a1a7a"), (0.6, ARCANE), (0.85, "f4dcff"), (1.0, "ffffff")]), 1.0),
              eg.scalec(eg.rgb("ffffff"), glit))
col = eg.mixc(eg.m("MULTIPLY", clear, 0.7), col, clr)
col = eg.addc(col, eg.scalec(clr, eg.m("MULTIPLY", clear, 0.15)))
# hot streak: fire floods up through the light
fcol = eg.ramp(eg.m("MINIMUM", eg.m("MULTIPLY", eg.m("DIVIDE", acc_f, NS), 1.3), 1.0),
               [(0.0, "000000"), (0.25, "4a0800"), (0.5, "d43a06"), (0.72, FIRE), (0.88, "ffd060"), (1.0, "fff6e0")])
fire_m = eg.m("MULTIPLY", fire, fmask)
col = eg.mixc(eg.m("MULTIPLY", fire_m, 0.7), col, fcol)
col = eg.addc(col, eg.scalec(fcol, eg.m("MULTIPLY", fire_m, 0.3)))
eg.additive(col)
energy = uvsphere("Energy", 1.0, energy_mat)
energy.scale = (RE, RE, RE)
no_shadow(energy)

# the glass: a rim in the class colour, a crisp window and a crescent, a caustic at the foot, frost when Fingers of Frost is up
glass_mat, gg = material("Glass")
Nw = gg.node("ShaderNodeNewGeometry").outputs["Normal"]
Pg = gg.node("ShaderNodeTexCoord").outputs["Object"]
lw = gg.node("ShaderNodeLayerWeight")
lw.inputs["Blend"].default_value = 0.35
rim_amt = gg.value("rim", 0.5)
rime = gg.value("rime", 0.0)
gt = gg.value("time", 0.0)
facing = lw.outputs["Facing"]
fres = gg.m("POWER", facing, 2.6)
hl_dir = Vector((-0.42, 0.55, 0.72)).normalized()
d1 = gg.v("DOT_PRODUCT", Nw, tuple(hl_dir))
hl = gg.m("ADD", gg.m("MULTIPLY", gg.smooth(d1, 0.9955, 0.998), 0.95), gg.m("MULTIPLY", gg.smooth(d1, 0.8, 0.995), 0.05))
cres = gg.m("MULTIPLY", gg.m("MULTIPLY", gg.smooth(facing, 0.55, 0.7), gg.m("SUBTRACT", 1.0, gg.smooth(facing, 0.78, 0.9))), gg.smooth(d1, 0.55, 0.8))
hl = gg.m("ADD", hl, gg.m("MULTIPLY", cres, 0.35))
d2 = gg.v("DOT_PRODUCT", Nw, tuple(Vector((0.35, -0.62, 0.70)).normalized()))
caus = gg.m("MULTIPLY", gg.smooth(d2, 0.86, 0.985), 0.35)
c = gg.addc(gg.scalec(gg.rgb(R["rim"]), gg.m("MULTIPLY", fres, rim_amt)), gg.scalec(gg.rgb("ffffff"), hl))
c = gg.addc(c, gg.scalec(gg.rgb(LIGHT), gg.m("MULTIPLY", caus, rim_amt)))
crystal = gg.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
crystal.inputs["Scale"].default_value = 7.0
gg.L.new(gg.v("MULTIPLY", Pg, (1.0, 1.0, 1.0)), crystal.inputs["Vector"])
veins = gg.m("SUBTRACT", 1.0, gg.smooth(crystal.outputs["Distance"], 0.0, 0.07))
grow = gg.m("SUBTRACT", 1.0, gg.m("MULTIPLY", rime, 0.62))
rmask = gg.smooth(gg.m("ADD", facing, gg.m("MULTIPLY", veins, 0.12)), grow, gg.m("ADD", grow, 0.12))
frost = gg.scalec(gg.mixc(veins, gg.rgb("4fb8e8"), gg.rgb("f2fcff")), gg.m("MULTIPLY", rmask, gg.m("ADD", 0.35, gg.m("MULTIPLY", veins, 0.65))))
glint = gg.node("ShaderNodeTexNoise", noise_dimensions="4D")
gg.L.new(Pg, glint.inputs["Vector"])
gg.feed(glint.inputs["W"], gg.m("MULTIPLY", gt, 0.9))
glint.inputs["Scale"].default_value = 9.0
shimmer = gg.m("ADD", 0.7, gg.m("MULTIPLY", gg.smooth(glint.outputs["Fac"], 0.45, 0.75), 0.7))
c = gg.addc(c, gg.scalec(frost, gg.m("MULTIPLY", rime, shimmer)))
gg.additive(c)
glass = uvsphere("Glass", RE * 1.012, glass_mat)
no_shadow(glass)

# the class at the heart: an arcane crystal star in two orbit rings, as the painted crests carry it
def star_mesh(bm):
    spikes = [((1, 0, 0), 1.0), ((-1, 0, 0), 1.0), ((0, 1, 0), 1.0), ((0, -1, 0), 1.0), ((0, 0, 1), 1.0), ((0, 0, -1), 1.0)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                spikes.append(((sx, sy, sz), 0.55))
    for d, ln in spikes:
        d = Vector(d).normalized()
        tip = d * ln
        side = d.orthogonal().normalized()
        up = d.cross(side).normalized()
        w = 0.16 if ln > 0.9 else 0.12
        base = [bm.verts.new(tuple(d * 0.12 + (side * math.cos(a) + up * math.sin(a)) * w)) for a in (0, math.pi / 2, math.pi, 1.5 * math.pi)]
        t = bm.verts.new(tuple(tip))
        for i in range(4):
            bm.faces.new((base[i], base[(i + 1) % 4], t))
        bm.faces.new(tuple(reversed(base)))


star_mat, sg = material("Star", blended=False, cull=False)
lws = sg.node("ShaderNodeLayerWeight")
lws.inputs["Blend"].default_value = 0.5
sb = sg.value("star", 1.0)
face = sg.m("POWER", lws.outputs["Facing"], 0.8)
scol = sg.ramp(sg.m("MINIMUM", sg.m("MULTIPLY", sg.m("ADD", sg.m("MULTIPLY", sg.m("SUBTRACT", 1.0, face), 0.7), 0.3), sb), 1.0),
               [(0.0, "02141c"), (0.35, "167fa8"), (0.6, LIGHT), (0.85, "c9f7ff"), (1.0, "ffffff")])
sstr = sg.m("ADD", 1.0, sg.m("MULTIPLY", sg.m("MAXIMUM", sg.m("SUBTRACT", sb, 0.8), 0.0), 1.6))
sg.emissive(scol, sstr)
star = mesh_obj("Star", star_mesh, star_mat, smooth=False)
star.scale = (0.2, 0.2, 0.2)
no_shadow(star)

orbit_mat, og = material("Orbit", blended=False)
ob_amt = og.value("amt", 1.0)
og.emissive(og.scalec(og.rgb("f3dca4"), ob_amt), 1.0)
orbits = [torus("OrbitA", 0.3, 0.0055, orbit_mat, rsegs=8, rot=(math.radians(72), 0, math.radians(20))),
          torus("OrbitB", 0.3, 0.0055, orbit_mat, rsegs=8, rot=(math.radians(-64), math.radians(30), math.radians(-35)))]
no_shadow(*orbits)

# motes in the light
mote_mat, mg = material("Mote", blended=True)
mote_amt = mg.value("amt", 1.0)
mg.additive(mg.scalec(mg.rgb(R["accent"]), mote_amt), 1.0)
rng = random.Random(7)
MOTES = []
for i in range(36):
    o = ico(f"Mote{i}", rng.uniform(0.007, 0.015), mote_mat, sub=1)
    no_shadow(o)
    MOTES.append((o, rng.uniform(0.15, 0.95), rng.uniform(0, 2 * math.pi), rng.uniform(-1, 1), rng.uniform(0.4, 1.4), rng.random()))

# Missile Barrage: five arcane missiles circling inside the glass, each with its trail
bolt_mat, bg2 = material("Bolt", blended=True)
bolt_amt = bg2.value("amt", 0.0)
bg2.additive(bg2.scalec(bg2.rgb("f4c0ff"), bolt_amt), 3.0)
BOLTS = []
for i in range(3):
    trail = []
    for j in range(14):
        o = ico(f"Bolt{i}_{j}", 0.05 * (1 - j / 15.0), bolt_mat, sub=2)
        no_shadow(o)
        trail.append(o)
    BOLTS.append(trail)

# shockwaves and the core flash, in front of everything
waves_mat, wg = material("Waves")
Pw = wg.node("ShaderNodeTexCoord").outputs["Object"]
rw = wg.v("LENGTH", Pw)
wc = None
for i in range(2):
    wr = wg.value(f"r{i}", 0.0)
    wa = wg.value(f"a{i}", 0.0)
    ringw = wg.m("EXPONENT", wg.m("MULTIPLY", wg.m("POWER", wg.m("DIVIDE", wg.m("SUBTRACT", rw, wr), 0.04), 2.0), -1.0))
    inner_glow = wg.m("MULTIPLY", wg.m("SUBTRACT", 1.0, wg.smooth(rw, 0.0, wr)), 0.2)
    wcol = wg.node("ShaderNodeRGB", name=f"c{i}")
    wcol.outputs[0].default_value = srgb(MAGE)
    term = wg.scalec(wcol.outputs[0], wg.m("MULTIPLY", wg.m("ADD", ringw, inner_glow), wa))
    wc = term if wc is None else wg.addc(wc, term)
fl = wg.value("flash", 0.0)
core_flash = wg.m("MULTIPLY", wg.m("EXPONENT", wg.m("MULTIPLY", wg.m("MULTIPLY", rw, rw), -7.0)), fl)
wc = wg.addc(wc, wg.scalec(wg.rgb("e8fbff"), core_flash))
# rays and arcs: light streaming out over the ring when ready, lightning when a proc lands
th = wg.m("ARCTAN2", wg.sep(Pw)[1], wg.sep(Pw)[0])
wt = wg.value("time", 0.0)
rays_amt = wg.value("rays", 0.0)
arcs_amt = wg.value("arcs", 0.0)
circ = wg.xyz(wg.m("MULTIPLY", wg.m("COSINE", th), 2.2), wg.m("MULTIPLY", wg.m("SINE", th), 2.2), wg.m("MULTIPLY", wt, 0.25))
rn = wg.node("ShaderNodeTexNoise")
wg.L.new(circ, rn.inputs["Vector"])
rn.inputs["Scale"].default_value = 2.0
rn.inputs["Detail"].default_value = 1.0
rays = wg.m("MULTIPLY", wg.m("POWER", wg.smooth(rn.outputs["Fac"], 0.45, 0.8), 2.0),
            wg.m("MULTIPLY", wg.smooth(rw, RE * 0.9, RE * 1.05), wg.m("EXPONENT", wg.m("MULTIPLY", wg.m("SUBTRACT", rw, RE), -3.2))))
arcv = wg.xyz(wg.m("MULTIPLY", wg.m("COSINE", th), 3.0), wg.m("MULTIPLY", wg.m("SINE", th), 3.0), wg.m("MULTIPLY", rw, 4.0))
an = wg.node("ShaderNodeTexNoise", noise_dimensions="4D")
wg.L.new(arcv, an.inputs["Vector"])
wg.feed(an.inputs["W"], wg.m("MULTIPLY", wt, 3.0))
an.inputs["Scale"].default_value = 1.6
an.inputs["Detail"].default_value = 3.0
an.inputs["Distortion"].default_value = 0.6
aridge = wg.m("SUBTRACT", 1.0, wg.m("ABSOLUTE", wg.m("SUBTRACT", wg.m("MULTIPLY", an.outputs["Fac"], 2.0), 1.0)))
gate = wg.node("ShaderNodeTexNoise", noise_dimensions="4D")
wg.L.new(wg.xyz(wg.m("COSINE", th), wg.m("SINE", th), 0.0), gate.inputs["Vector"])
wg.feed(gate.inputs["W"], wg.m("MULTIPLY", wt, 1.7))
gate.inputs["Scale"].default_value = 1.8
arcs = wg.m("MULTIPLY", wg.m("POWER", aridge, 22.0), wg.smooth(gate.outputs["Fac"], 0.52, 0.62))
arcs = wg.m("MULTIPLY", arcs, wg.m("MULTIPLY", wg.smooth(rw, RE * 0.55, RE * 0.95), wg.m("SUBTRACT", 1.0, wg.smooth(rw, HUB * 0.95, HUB * 1.08))))
sch = wg.node("ShaderNodeRGB", name="school")
sch.outputs[0].default_value = srgb(ARCANE)
wc = wg.addc(wc, wg.scalec(wg.mixc(0.5, wg.rgb(MAGE), sch.outputs[0]), wg.m("MULTIPLY", rays, rays_amt)))
wc = wg.addc(wc, wg.scalec(wg.mixc(0.45, sch.outputs[0], wg.rgb("ffffff")), wg.m("MULTIPLY", arcs, wg.m("MULTIPLY", arcs_amt, 2.2))))
wg.additive(wc)
waves = disc("Waves", 1.75, waves_mat, z=1.5)
no_shadow(waves)

# the orb's own light on its vessel
orb_light = bpy.data.lights.new("OrbLight", "POINT")
orb_light.color = srgb("bfeeff")[:3]
orb_light.shadow_soft_size = 0.35
olo = link(bpy.data.objects.new("OrbLight", orb_light))
olo.location = (0, 0, 0.55)


def area(name, energy, loc, size, colour="ffffff"):
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy = energy
    ld.size = size
    ld.color = srgb(colour)[:3]
    o = link(bpy.data.objects.new(name, ld))
    o.location = loc
    o.rotation_euler = Vector(loc).to_track_quat("Z", "Y").to_euler()
    return o


area("Key", 110, (-2.4, 3.0, 3.6), 2.0, "fff1dc")
area("Fill", 26, (3.2, -1.0, 2.6), 3.0, "cfe6ff")
area("Rim", 70, (0.6, 3.8, 0.4), 1.6, "dff4ff")

# ----------------------------------------------------------------------------------------------- the vessels
GILT = "d3b574"
GILT_LIT = "f3dca4"


def vessel_human():
    gold = metal("Gilt", "e0b860", 0.22, noise=0.08)
    blue = metal("Enamel", "1a3fa8", 0.18, metallic=0.0)
    sapph = metal("Sapphire", "2050ff", 0.05, metallic=0.0, emit=("3060ff", 0.6))
    torus("Bezel", 0.885, 0.05, gold, rsegs=24)
    torus("BezelLip", 0.805, 0.018, gold, rsegs=12, loc=(0, 0, 0.02))
    torus("BezelOuter", 0.965, 0.022, gold, rsegs=12)
    disc("EnamelBand", 0.95, blue, z=-0.02, inner=0.82)
    for i in range(16):
        a = 2 * math.pi * i / 16
        ico(f"Stud{i}", 0.022 if i % 4 else 0.0, gold, loc=(0.885 * math.cos(a), 0.885 * math.sin(a), 0.05))
    for i, a in enumerate((90, 0, 180, 270)):
        aa = math.radians(a)
        ico(f"Gem{i}", 0.042, sapph, loc=(0.885 * math.cos(aa), 0.885 * math.sin(aa), 0.06), sub=1, smooth=False)
    # a small crown riding the bezel's crown
    for i, (x, h) in enumerate(((-0.17, 0.08), (-0.085, 0.11), (0.0, 0.14), (0.085, 0.11), (0.17, 0.08))):
        cone(f"Crown{i}", 0.03, 0.0, h, gold, loc=(x, 0.86, 0.16), direction=(x * 0.5, 1, 0.1))
        ico(f"CrownPearl{i}", 0.02, gold, loc=(x + x * 0.5 * h, 0.86 + h, 0.16 + 0.1 * h))
    tube("CrownBand", [(-0.2, 0.84, 0.15), (0.0, 0.875, 0.17), (0.2, 0.84, 0.15)], gold, bevel=0.026)
    ico("CrownGem", 0.034, sapph, loc=(0, 0.88, 0.2), sub=1, smooth=False)
    a = torus("ArmillaryA", 0.84, 0.011, gold, rsegs=10)
    b = torus("ArmillaryB", 0.84, 0.011, gold, rsegs=10)
    SPINNERS.append((a, Euler((math.radians(76), 0, 0)), (0, 1, 0), 1.0))
    SPINNERS.append((b, Euler((math.radians(76), 0, math.radians(90))), (0, 1, 0), -0.7))


def gear_mesh(bm, r_in, r_out, r_tip, teeth, depth):
    """A flat gear outline (annulus plus trapezoid teeth); the caller solidifies it."""
    m = teeth * 8
    inn = [bm.verts.new((r_in * math.cos(2 * math.pi * i / m), r_in * math.sin(2 * math.pi * i / m), 0)) for i in range(m)]
    out = [bm.verts.new((r_out * math.cos(2 * math.pi * i / m), r_out * math.sin(2 * math.pi * i / m), 0)) for i in range(m)]
    for i in range(m):
        j = (i + 1) % m
        bm.faces.new((inn[i], out[i], out[j], inn[j]))
    for k in range(teeth):
        i0 = k * 8 + 2
        i1 = k * 8 + 5
        a0 = 2 * math.pi * (i0 + 0.6) / m
        a1 = 2 * math.pi * (i1 - 0.6) / m
        t0 = bm.verts.new((r_tip * math.cos(a0), r_tip * math.sin(a0), 0))
        t1 = bm.verts.new((r_tip * math.cos(a1), r_tip * math.sin(a1), 0))
        bm.faces.new((out[i0], out[i0 + 1], out[i0 + 2], out[i1], t1, t0))


def solid(ob, depth):
    mod = ob.modifiers.new("Solid", "SOLIDIFY")
    mod.thickness = depth
    mod.offset = 0.0
    mod.use_even_offset = True
    bev = ob.modifiers.new("Bevel", "BEVEL")
    bev.width = 0.006
    bev.segments = 2
    bev.limit_method = "ANGLE"
    return ob


def vessel_gnome():
    brass = metal("Brass", "c8953e", 0.28, noise=0.1)
    copper = metal("Copper", "c2683a", 0.3, noise=0.1)
    dark = metal("DarkIron", "2a2a2e", 0.5)
    glassm = metal("GaugeGlass", "f4efe0", 0.15, metallic=0.0, emit=("fff6d8", 0.35))
    cog = solid(mesh_obj("Cog", lambda bm: gear_mesh(bm, 0.775, 0.90, 0.985, 22, 0.08), brass, smooth=False), 0.07)
    SPINNERS.append((cog, Euler((0, 0, 0)), (0, 0, 1), 1.0))
    torus("CogBoss", 0.775, 0.035, copper, rsegs=16, loc=(0, 0, 0.03))
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        ico(f"Rivet{i}", 0.018, copper, loc=(0.84 * math.cos(a), 0.84 * math.sin(a), 0.05))
    # the pressure gauge at the top: its needle reads the charge
    torus("GaugeRim", 0.105, 0.016, brass, rsegs=12, loc=(0, 0.83, 0.14))
    disc("GaugeFace", 0.1, glassm, z=0.0).location = (0, 0.83, 0.135)
    needle = cone("GaugeNeedle", 0.008, 0.0, 0.085, dark, segs=8, loc=(0, 0.83, 0.15), direction=(0, 1, 0))
    for i in range(7):
        a = math.radians(-120 + 240 * i / 6) + math.pi / 2
        cone(f"Tick{i}", 0.004, 0.004, 0.02, dark, segs=6, loc=(0.075 * math.cos(a), 0.83 + 0.075 * math.sin(a), 0.14),
             direction=(math.cos(a), math.sin(a), 0))
    # copper coils clasping both sides
    for side in (-1, 1):
        pts = []
        for i in range(60):
            u = i / 59
            ang = u * 2 * math.pi * 4
            y = lerp(-0.45, 0.45, u)
            x = side * (0.755 + 0.035 * math.cos(ang))
            z = 0.035 * math.sin(ang) + 0.1
            pts.append((x, y, z))
        tube(f"Coil{side}", pts, copper, bevel=0.009, res=6)
    return needle


def vessel_orc():
    iron = metal("Iron", "3a3735", 0.55, noise=0.15)
    ivory = metal("Tusk", "d9c9a2", 0.38, metallic=0.0, noise=0.1)
    band = torus("IronBand", 0.875, 0.075, iron, rsegs=20)
    # glowing seams in the iron: emissive noise in ember
    seam_mat, sm = material("Seams")
    Ps = sm.node("ShaderNodeTexCoord").outputs["Object"]
    vor = sm.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    vor.inputs["Scale"].default_value = 9.0
    sm.L.new(Ps, vor.inputs["Vector"])
    crack = sm.m("SUBTRACT", 1.0, sm.smooth(vor.outputs["Distance"], 0.0, 0.05))
    sa = sm.value("amt", 0.4)
    sm.additive(sm.scalec(sm.rgb("ff5a1a"), sm.m("MULTIPLY", crack, sa)))
    sob = torus("Seams", 0.875, 0.0765, seam_mat, rsegs=20)
    no_shadow(sob)
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        ico(f"Rivet{i}", 0.026, iron, loc=(0.875 * math.cos(a), 0.875 * math.sin(a), 0.075), sub=1)
    # four iron claws grip the orb
    for i, a in enumerate((45, 135, 225, 315)):
        aa = math.radians(a)
        d = Vector((math.cos(aa), math.sin(aa), 0))
        pts = [tuple(d * 0.93) + (0.06, 1.4), tuple(d * 0.80 + Vector((0, 0, 0.32))) + (0.9,), tuple(d * 0.62 + Vector((0, 0, 0.5))) + (0.25,)]
        tube(f"Claw{i}", pts, iron, bevel=0.04, res=16)
    # war horns rising from the band's crown, as the orc crest wears them
    for side in (-1, 1):
        pts = [(side * 0.5, 0.74, 0.18, 1.6), (side * 0.8, 0.5, 0.26, 1.2), (side * 0.93, 0.15, 0.24, 0.7), (side * 0.8, -0.12, 0.2, 0.1)]
        tube(f"Horn{side}", pts, ivory, bevel=0.065, res=24)
    for i in range(9):
        a = math.radians(200 + 140 * i / 8)
        d = (math.cos(a), math.sin(a), 0.0)
        cone(f"Spike{i}", 0.035, 0.0, 0.09, iron, segs=10, loc=(0.9 * math.cos(a), 0.9 * math.sin(a), 0.05), direction=d)
    return sm


def vessel_scourge():
    bone = metal("Bone", "d8d2b8", 0.6, metallic=0.0)
    iron = metal("BlackIron", "26222c", 0.45, noise=0.1)
    torus("ThornRing", 0.905, 0.04, iron, rsegs=16)
    for i in range(16):
        a = 2 * math.pi * (i + 0.25) / 16
        d = (math.cos(a + 0.25), math.sin(a + 0.25), 0)
        cone(f"Thorn{i}", 0.03, 0.0, 0.085, iron, segs=8, loc=(0.91 * math.cos(a), 0.91 * math.sin(a), 0.0), direction=d)
    # a skeletal hand cradles the orb from below: four fingers and a thumb
    wrist = Vector((0.0, -0.98, 0.15))
    fingers = [(-0.62, 1.0), (-0.22, 1.15), (0.22, 1.12), (0.6, 0.95)]
    for i, (x, ln) in enumerate(fingers):
        knuckle = Vector((x * 0.55, -0.80, 0.42))
        mid = Vector((x * 1.05, -0.45 + 0.1 * ln, 0.55))
        tip = Vector((x * 1.05, -0.05 + 0.25 * ln - abs(x) * 0.25, 0.42))
        tube(f"Finger{i}", [tuple(wrist) + (1.3,), tuple(knuckle) + (1.0,), tuple(mid) + (0.85,), tuple(tip) + (0.5,)], bone, bevel=0.035, res=16)
        for j, p in enumerate((knuckle, mid)):
            ico(f"Joint{i}{j}", 0.042, bone, loc=tuple(p), sub=2)
    tube("Thumb", [(0.2, -0.95, 0.2, 1.3), (0.75, -0.75, 0.35, 1.0), (0.88, -0.38, 0.38, 0.7), (0.78, -0.12, 0.32, 0.4)], bone, bevel=0.035)
    ico("Palm", 0.1, bone, loc=(0, -0.92, 0.22), sub=3)


def vessel_troll():
    wood = metal("Wood", "5a3a22", 0.7, metallic=0.0, noise=0.1)
    ivory = metal("Ivory", "efe6cc", 0.4, metallic=0.0)
    jade = metal("Jade", "1fae8a", 0.2, metallic=0.0, emit=("2fd6a8", 0.25))
    bonebead = metal("BoneBead", "e6dcc4", 0.5, metallic=0.0)
    red = metal("Feather", "c0392b", 0.6, metallic=0.0)
    teal = metal("FeatherTeal", "1b9aa0", 0.6, metallic=0.0)
    torus("WoodRing", 0.89, 0.06, wood, rsegs=16)
    for i in range(28):
        a = 2 * math.pi * i / 28
        ico(f"Bead{i}", 0.034, jade if i % 2 else bonebead, loc=(0.89 * math.cos(a), 0.89 * math.sin(a), 0.07), sub=2)
    for side in (-1, 1):
        pts = [(side * 0.1, -0.96, 0.18, 1.6), (side * 0.66, -0.8, 0.3, 1.3), (side * 0.95, -0.25, 0.3, 0.9), (side * 0.80, 0.28, 0.24, 0.35), (side * 0.6, 0.48, 0.2, 0.05)]
        tube(f"Tusk{side}", pts, ivory, bevel=0.065, res=24)
    for i, (x, m) in enumerate(((-0.14, teal), (0.0, red), (0.14, teal))):
        tube(f"Feather{i}", [(x * 0.5, 0.8, 0.12, 0.6), (x, 0.9, 0.14, 1.0), (x * 1.4, 0.99, 0.12, 0.3)], m, bevel=0.035, res=12)
    ico("Mask", 0.06, ivory, loc=(0, 0.86, 0.16), sub=2)


def vessel_skyborne():
    silver = metal("Silver", "dfe6ee", 0.18, noise=0.05)
    pearl = metal("Pearl", "f4f1ea", 0.25, metallic=0.0, emit=("eaf6ff", 0.2))
    feather = metal("Vane", "e9eef4", 0.35, metallic=0.4)
    torus("SilverRing", 0.835, 0.03, silver, rsegs=16, loc=(0, 0, 0.04))
    vanes = []
    for i in range(14):
        a = 2 * math.pi * i / 14

        def build(bm, a=a):
            # a flat feather: a quill and a vane, swept along the ring
            pts = []
            for j in range(9):
                u = j / 8
                r = lerp(0.84, 1.0, u)
                w = 0.11 * math.sin(math.pi * min(1, u * 1.1)) + 0.01
                ang = a + u * 0.35
                pts.append((r, ang, w))
            left = [bm.verts.new(((r) * math.cos(ang + w / r), (r) * math.sin(ang + w / r), 0.02 + 0.03 * j / 8)) for j, (r, ang, w) in enumerate(pts)]
            right = [bm.verts.new(((r) * math.cos(ang - w / r * 0.4), (r) * math.sin(ang - w / r * 0.4), 0.05 + 0.03 * j / 8)) for j, (r, ang, w) in enumerate(pts)]
            for j in range(8):
                bm.faces.new((left[j], left[j + 1], right[j + 1], right[j]))
        v = mesh_obj(f"Vane{i}", build, feather, smooth=True)
        vanes.append(v)
    for v in vanes:
        SPINNERS.append((v, Euler((0, 0, 0)), (0, 0, 1), 1.0))
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        ico(f"Pearl{i}", 0.022, pearl, loc=(0.835 * math.cos(a), 0.835 * math.sin(a), 0.07))
    # a four-point star at the top
    def star4(bm):
        c = bm.verts.new((0, 0, 0.03))
        ring = []
        for k in range(8):
            a = 2 * math.pi * k / 8 + math.pi / 2
            r = 0.11 if k % 2 == 0 else 0.03
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), 0)))
        for k in range(8):
            bm.faces.new((c, ring[k], ring[(k + 1) % 8]))
    s = mesh_obj("SkyStar", star4, metal("StarSilver", "ffffff", 0.1, emit=("eaf8ff", 1.2)), smooth=False)
    s.location = (0, 0.86, 0.14)


# ----------------------------------------------------------------------------------------------- flat shapes
def _ccw(pts):
    a = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return pts if a > 0 else list(reversed(pts))


def prism(bm, pts, depth, xf=None, z=0.0):
    xf = xf or Matrix.Identity(4)
    pts = _ccw(pts)
    front = [bm.verts.new(xf @ Vector((x, y, z + depth / 2))) for x, y in pts]
    back = [bm.verts.new(xf @ Vector((x, y, z - depth / 2))) for x, y in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], back[i], back[j], front[j]))


def strip(path, widths):
    """A polyline with a width per point, as a polygon."""
    if not isinstance(widths, (list, tuple)):
        widths = [widths] * len(path)
    left, right = [], []
    for i, (x, y) in enumerate(path):
        a = path[max(0, i - 1)]
        b = path[min(len(path) - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / ln, dx / ln
        w = widths[i] / 2
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    return left + list(reversed(right))


def arcpath(cx, cy, r, a0, a1, n=24):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / (n - 1))), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / (n - 1)))) for i in range(n)]


def taper(n, w, ends=0.0):
    return [w * (ends + (1 - ends) * math.sin(math.pi * i / (n - 1))) for i in range(n)]


def hexring(bm, r_in, r_hex, segs=96):
    inn, out = [], []
    for i in range(segs):
        th = 2 * math.pi * i / segs
        d = math.degrees(th - math.pi / 2) % 60 - 30
        rh = r_hex * math.cos(math.radians(30)) / math.cos(math.radians(d))
        inn.append(bm.verts.new((r_in * math.cos(th), r_in * math.sin(th), 0)))
        out.append(bm.verts.new((rh * math.cos(th), rh * math.sin(th), 0)))
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new((inn[i], out[i], out[j], inn[j]))


def vessel_dwarf():
    stone = metal("Stone", "6f6b66", 0.85, metallic=0.0, noise=0.12)
    bronze = metal("Bronze", "c08a40", 0.3, noise=0.1)
    ruby = metal("Ruby", "c01818", 0.08, metallic=0.0, emit=("ff3020", 0.5))
    snow = metal("Snow", "f2f5f8", 0.6, metallic=0.0)
    rock = metal("Rock", "8a8680", 0.8, metallic=0.0, noise=0.1)
    solid(mesh_obj("HexStone", lambda bm: hexring(bm, 0.8, 1.0), stone, smooth=False), 0.09)
    torus("BronzeLip", 0.8, 0.022, bronze, rsegs=12, loc=(0, 0, 0.04))
    for k, ph in enumerate((0.0, math.pi)):
        pts = []
        for i in range(120):
            th = 2 * math.pi * i / 120
            r = 0.87 + 0.022 * math.cos(14 * th + ph)
            pts.append((r * math.cos(th), r * math.sin(th), 0.07 + 0.02 * math.sin(14 * th + ph)))
        tube(f"Braid{k}", pts, bronze, bevel=0.014, res=4, closed=True)
    for i in range(1, 6):
        a = math.radians(90 + 60 * i)
        ico(f"Ruby{i}", 0.042, ruby, loc=(0.93 * math.cos(a), 0.93 * math.sin(a), 0.08), sub=1, smooth=False)
    for x, h, r in ((-0.13, 0.15, 0.1), (0.13, 0.13, 0.09), (0.0, 0.22, 0.13)):
        cone(f"Peak{x}", r, 0.0, h, rock, segs=6, loc=(x, 0.9, 0.1), direction=(0, 1, 0.15), smooth=False)
        cone(f"Snow{x}", r * 0.38, 0.0, h * 0.38, snow, segs=6, loc=(x, 0.9 + h * 0.62, 0.1 + h * 0.09), direction=(0, 1, 0.15), smooth=False)


def leafmesh(bm, length, width, xf):
    pts = []
    for i in range(13):
        u = i / 12
        pts.append((width * math.sin(math.pi * u) * (1 - 0.3 * u), length * u))
    for i in range(11, 0, -1):
        u = i / 12
        pts.append((-width * math.sin(math.pi * u) * (1 - 0.3 * u), length * u))
    prism(bm, pts, 0.012, xf)


def vessel_nightelf():
    silver = metal("MoonSilver", "d8dcf0", 0.2, noise=0.05)
    amethyst = metal("Amethyst", "7a3ad0", 0.08, metallic=0.0, emit=("9a5aff", 0.6))
    leafm = metal("SilverLeaf", "c4cae0", 0.3, metallic=0.7)
    moon = metal("Moon", "f4f0ff", 0.2, metallic=0.0, emit=("e8e0ff", 1.0))
    torus("MoonRing", 0.845, 0.032, silver, rsegs=16, loc=(0, 0, 0.03))
    torus("MoonRingOuter", 0.93, 0.012, silver, rsegs=10, loc=(0, 0, 0.02))

    def leaves(bm):
        for sgn in (1, -1):
            for i in range(8):
                a = math.radians(78 - 18 * i)
                x, y = sgn * 0.9 * math.cos(a), 0.9 * math.sin(a)
                leafmesh(bm, 0.17, 0.05, Matrix.Translation((x, y, 0.06 + 0.004 * i)) @ Matrix.Rotation(math.atan2(y, x) - math.pi / 2 - sgn * 0.5, 4, "Z"))
    mesh_obj("Leaves", leaves, leafm, smooth=True)
    p = arcpath(0, 0.98, 0.1, 190, 350, 28)
    mesh_obj("Crescent", lambda bm: prism(bm, strip(p, taper(28, 0.06, 0.05)), 0.04, z=0.1), moon, smooth=False)
    for a in (0, 180, 270):
        aa = math.radians(a)
        ico(f"Amethyst{a}", 0.04, amethyst, loc=(0.845 * math.cos(aa), 0.845 * math.sin(aa), 0.08), sub=1, smooth=False)


def vessel_tauren():
    wood = metal("HoopWood", "6a4428", 0.7, metallic=0.0, noise=0.1)
    hide = metal("Hide", "b8946a", 0.85, metallic=0.0, noise=0.1)
    lace = metal("Lace", "3e2414", 0.7, metallic=0.0)
    ivory = metal("HornIvory", "e3d6b4", 0.4, metallic=0.0, noise=0.08)
    tip = metal("HornTip", "3a3026", 0.4, metallic=0.0)
    turq = metal("Turquoise", "1fb8a8", 0.2, metallic=0.0, emit=("30e0c8", 0.3))
    feather = metal("TFeather", "eee8dc", 0.6, metallic=0.0)
    disc("HideBand", 0.95, hide, z=-0.02, inner=0.8)
    torus("Hoop", 0.955, 0.045, wood, rsegs=16)
    torus("HoopIn", 0.8, 0.03, wood, rsegs=12)
    pts = []
    for i in range(97):
        th = 2 * math.pi * i / 96
        r = 0.83 if i % 2 == 0 else 0.93
        pts.append((r * math.cos(th), r * math.sin(th), 0.03))
    tube("Lacing", pts, lace, bevel=0.008, res=2)
    for sgn in (1, -1):
        h = [(sgn * 0.42, 0.82, 0.12, 1.6), (sgn * 0.78, 0.88, 0.16, 1.15), (sgn * 0.98, 1.02, 0.15, 0.65), (sgn * 0.96, 1.16, 0.12, 0.12)]
        tube(f"Horn{sgn}", h, ivory, bevel=0.062, res=24)
        cone(f"HornTip{sgn}", 0.016, 0.0, 0.05, tip, segs=10, loc=(sgn * 0.962, 1.13, 0.12), direction=(sgn * -0.1, 1, 0))
        tube(f"Thong{sgn}", [(sgn * 0.68, -0.66, 0.08), (sgn * 0.74, -0.78, 0.1)], lace, bevel=0.01)
        ico(f"Bead{sgn}", 0.03, turq, loc=(sgn * 0.75, -0.8, 0.1), sub=2)
        tube(f"Feather{sgn}", [(sgn * 0.76, -0.84, 0.1, 0.5), (sgn * 0.8, -0.93, 0.1, 1.0), (sgn * 0.84, -1.04, 0.08, 0.3)], feather, bevel=0.035, res=12)
    for y in (0.955, -0.955):
        ico(f"Turq{y}", 0.045, turq, loc=(0, y, 0.07), sub=1, smooth=False)


BEFORE = set(bpy.data.objects)
EXTRA = {"human": vessel_human, "gnome": vessel_gnome, "orc": vessel_orc, "scourge": vessel_scourge,
         "troll": vessel_troll, "skyborne": vessel_skyborne, "dwarf": vessel_dwarf, "nightelf": vessel_nightelf,
         "tauren": vessel_tauren}[RACE]()
VESSEL = set(bpy.data.objects) - BEFORE


# ----------------------------------------------------------------------------------------------- the hunter's bow
def tint(hexv, f):
    """hexv carried f of the way to white."""
    return "".join(f"{int(int(hexv[i:i + 2], 16) + (255 - int(hexv[i:i + 2], 16)) * f):02x}" for i in (0, 2, 4))


HUNT = {}


def hunter_build():
    """The hunter's centrepiece in place of the glass orb; HUNT keeps its materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    before = set(bpy.data.objects)
    # the wind behind the bow: streaks swirling round the opening, a ragged gust edge at the fill line, leaves in it
    wmat, w = material("Wind")
    Pw = w.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = w.sep(Pw)
    lv = w.value("level", 1.0)
    pw = w.value("power", 0.6)
    ph = w.value("phase", 0.0)
    men = w.value("men", 0.0)
    tm = w.value("time", 0.0)
    r = w.m("DIVIDE", w.v("LENGTH", Pw), RE)
    th = w.m("ARCTAN2", y, x)
    bend = w.m("MULTIPLY", w.m("SINE", w.m("ADD", w.m("MULTIPLY", y, 3.0), w.m("MULTIPLY", ph, 6.0))), 0.12)
    v = w.xyz(w.m("MULTIPLY", w.m("ADD", x, bend), 3.2), w.m("SUBTRACT", w.m("MULTIPLY", y, 0.9), w.m("MULTIPLY", ph, 9.0)), w.m("MULTIPLY", r, 1.5))
    n = w.node("ShaderNodeTexNoise", noise_dimensions="4D")
    w.L.new(v, n.inputs["Vector"])
    w.feed(n.inputs["W"], w.m("MULTIPLY", ph, 2.0))
    n.inputs["Scale"].default_value = 1.6
    n.inputs["Detail"].default_value = 5.0
    n.inputs["Distortion"].default_value = 0.9
    ridge = w.m("SUBTRACT", 1.0, w.m("ABSOLUTE", w.m("SUBTRACT", w.m("MULTIPLY", n.outputs["Fac"], 2.0), 1.0)))
    streak = w.m("POWER", ridge, 6.0)
    body = w.smooth(n.outputs["Fac"], 0.4, 0.8)
    edge = w.m("MULTIPLY", w.m("EXPONENT", w.m("MULTIPLY", w.m("POWER", w.m("DIVIDE", w.m("SUBTRACT", r, 0.95), 0.05), 2.0), -1.0)), 0.9)
    deep = w.m("SUBTRACT", 1.0, w.m("MULTIPLY", w.smooth(r, 0.55, 0.95), 0.45))
    dens = w.m("ADD", w.m("MULTIPLY", w.m("ADD", w.m("MULTIPLY", streak, 1.1), w.m("MULTIPLY", body, 0.4)), deep), edge)
    # the fill line, its gust edge waving
    gust = w.node("ShaderNodeTexNoise")
    w.L.new(w.xyz(w.m("MULTIPLY", x, 3.0), w.m("MULTIPLY", tm, 0.9), 0.0), gust.inputs["Vector"])
    gust.inputs["Scale"].default_value = 1.5
    yy = w.m("ADD", w.m("DIVIDE", y, RE), w.m("MULTIPLY", w.m("SUBTRACT", gust.outputs["Fac"], 0.5), 0.12))
    ly = w.m("SUBTRACT", w.m("MULTIPLY", lv, 2.08), 1.04)
    fill = w.m("SUBTRACT", 1.0, w.smooth(w.m("SUBTRACT", yy, ly), -0.03, 0.03))
    tot = w.m("MULTIPLY", w.m("MULTIPLY", dens, w.m("MULTIPLY", pw, 0.78)), w.m("ADD", w.m("MULTIPLY", fill, 0.94), 0.06))
    band = w.m("EXPONENT", w.m("MULTIPLY", w.m("POWER", w.m("DIVIDE", w.m("SUBTRACT", yy, ly), 0.035), 2.0), -1.0))
    tot = w.m("ADD", tot, w.m("MULTIPLY", band, w.m("MULTIPLY", men, w.m("ADD", 0.4, w.m("MULTIPLY", streak, 1.2)))))
    inside = w.m("SUBTRACT", 1.0, w.smooth(r, 0.97, 1.0))
    col = w.ramp(w.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    w.additive(w.scalec(col, inside))
    HUNT["wind"] = w
    wind = disc("Wind", RE, wmat, z=-0.5)
    no_shadow(wind)
    HUNT["light"] = {wind}
    before = set(bpy.data.objects)

    # the bow: dark yew limbs with silver inlay, a leather grip, horn tips that recurve forward
    yew = metal("Yew", "3b2414", 0.45, metallic=0.0, noise=0.12)
    inlay = metal("Inlay", "e6e2d2", 0.2, noise=0.05)
    leather = metal("Grip", "5a3a22", 0.75, metallic=0.0, noise=0.1)
    horn = metal("BowHorn", "e8dcc0", 0.35, metallic=0.0, noise=0.06)
    thread = metal("String", "f4efe0", 0.4, metallic=0.0)
    S = RE / 0.76
    for sg_ in (1, -1):
        limb = [(0, 0.2, 0.06, 1.25), (sg_ * 0.14, 0.205, 0.06, 1.2), (sg_ * 0.32, 0.16, 0.06, 1.0), (sg_ * 0.48, 0.05, 0.06, 0.82),
                (sg_ * 0.58, -0.1, 0.06, 0.65), (sg_ * 0.62, -0.24, 0.06, 0.5), (sg_ * 0.66, -0.31, 0.06, 0.42), (sg_ * 0.72, -0.3, 0.06, 0.34)]
        tube(f"Limb{sg_}", [(p[0] * S, p[1] * S, p[2], p[3]) for p in limb], yew, bevel=0.052 * S, res=24)
        inl = [(sg_ * 0.16, 0.226, 0.09), (sg_ * 0.32, 0.186, 0.09), (sg_ * 0.46, 0.09, 0.09), (sg_ * 0.555, -0.05, 0.1)]
        tube(f"Inlay{sg_}", [(p[0] * S, p[1] * S, p[2]) for p in inl], inlay, bevel=0.011 * S, res=16)
        tip = [(sg_ * 0.62, -0.25, 0.07, 1.0), (sg_ * 0.67, -0.315, 0.07, 0.9), (sg_ * 0.735, -0.29, 0.07, 0.6), (sg_ * 0.76, -0.24, 0.07, 0.25)]
        tube(f"Tip{sg_}", [(p[0] * S, p[1] * S, p[2], p[3]) for p in tip], horn, bevel=0.034 * S, res=16)
        torus(f"Ferrule{sg_}", 0.036 * S, 0.008 * S, inlay, rsegs=8, loc=(sg_ * 0.15 * S, 0.205 * S, 0.06), rot=(0, math.radians(90), 0))
        HUNT.setdefault("ends", []).append((sg_ * 0.655 * S, -0.3 * S))
    # gilt wings swept back from the riser, the hunter crest's winged bow
    gilt = metal("WingSilver", "e4e8f0", 0.3, metallic=0.8, noise=0.06, emit=("5a6070", 0.5))

    def wings(bm):
        for sg_ in (1, -1):
            for i in range(6):
                a = math.radians(12 + 8.5 * i)
                ln = (0.5 - 0.035 * i) * S
                base = (sg_ * 0.09 * S, (0.25 + 0.008 * i) * S)
                pts = []
                for k in range(13):
                    u = k / 12
                    pts.append((0.045 * S * math.sin(math.pi * u) * (1 - 0.45 * u), ln * u))
                for k in range(11, 0, -1):
                    u = k / 12
                    pts.append((-0.045 * S * math.sin(math.pi * u) * (1 - 0.45 * u), ln * u))
                rot = sg_ * -(math.pi / 2 - a)
                xf = Matrix.Translation((base[0], base[1], 0.01 - 0.006 * i)) @ Matrix.Rotation(rot, 4, "Z")
                prism(bm, pts, 0.012, xf)
                prism(bm, strip([(0, 0.02 * S), (0, ln * 0.9)], [0.008 * S, 0.003 * S]), 0.004, xf, 0.009)
            for i in range(4):
                a = math.radians(16 + 11 * i)
                ln = (0.2 - 0.02 * i) * S
                pts = [(0.05 * S * math.sin(math.pi * k / 12) * (1 - 0.3 * k / 12), ln * k / 12) for k in range(13)]
                pts += [(-0.05 * S * math.sin(math.pi * k / 12) * (1 - 0.3 * k / 12), ln * k / 12) for k in range(11, 0, -1)]
                xf = Matrix.Translation((sg_ * 0.1 * S, 0.25 * S, 0.035)) @ Matrix.Rotation(sg_ * -(math.pi / 2 - a), 4, "Z")
                prism(bm, pts, 0.012, xf)
    mesh_obj("Wings", wings, gilt, smooth=False)
    tube("GripWrap", [(-0.07 * S, 0.2 * S, 0.06, 1.0), (0.07 * S, 0.2 * S, 0.06, 1.0)], leather, bevel=0.072 * S, res=8)
    for i in range(7):
        xx = (-0.06 + 0.02 * i) * S
        torus(f"Wrap{i}", 0.072 * S, 0.008 * S, leather, segs=40, rsegs=6, loc=(xx, 0.2 * S, 0.06), rot=(0, math.radians(90), math.radians(12)))
    # the string, drawn to the nock
    nock = (0.0, -0.5 * S)
    for (ex, ey) in HUNT["ends"]:
        tube(f"String{ex > 0}", [(ex, ey, 0.07), (nock[0], nock[1], 0.08)], thread, bevel=0.008 * S, res=2)
    # the arrow: ash shaft, broadhead, three fletchings
    ash = metal("Ash", "b08a5a", 0.55, metallic=0.0, noise=0.08)
    steel = metal("Steel", "b8bec8", 0.22, noise=0.05)
    feather = metal("Fletch", "8a5a32", 0.6, metallic=0.0, noise=0.1)
    tube("Shaft", [(0, -0.55 * S, 0.14), (0, 0.4 * S, 0.14)], ash, bevel=0.019 * S, res=2)
    torus("Nock", 0.02 * S, 0.008 * S, horn, segs=24, rsegs=6, loc=(0, -0.55 * S, 0.14), rot=(math.radians(90), 0, 0))

    def head(bm):
        pts = [(0, 0.66), (0.085, 0.47), (0.05, 0.43), (0.02, 0.45), (0.02, 0.38), (-0.02, 0.38), (-0.02, 0.45), (-0.05, 0.43), (-0.085, 0.47)]
        pts = [(px_ * S, py_ * S) for px_, py_ in pts]
        top = [bm.verts.new((px_, py_, 0.16)) for px_, py_ in pts]
        bot = [bm.verts.new((px_, py_, 0.12)) for px_, py_ in pts]
        ridge_ = bm.verts.new((0, 0.5 * S, 0.2))
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((top[i], top[j], ridge_))
            bm.faces.new((bot[j], bot[i], top[i], top[j]))
        bm.faces.new(list(reversed(bot)))
    # the broadhead glows in the tree's light when the shot is ready
    hmat, hg_ = material("Head", blended=False)
    lw_ = hg_.node("ShaderNodeLayerWeight")
    hb = hg_.value("star", 0.3)
    face = hg_.m("POWER", lw_.outputs["Facing"], 0.8)
    hc = hg_.ramp(hg_.m("MINIMUM", hg_.m("MULTIPLY", hg_.m("ADD", hg_.m("MULTIPLY", hg_.m("SUBTRACT", 1.0, face), 0.6), 0.25), hb), 1.0),
                  [(0.0, "1a1e24"), (0.3, "5a626e"), (0.55, LIGHT), (0.85, tint(LIGHT, 0.7)), (1.0, "ffffff")])
    hg_.emissive(hc, hg_.m("ADD", 1.0, hg_.m("MULTIPLY", hg_.m("MAXIMUM", hg_.m("SUBTRACT", hb, 0.8), 0.0), 2.0)))
    HUNT["head"] = hg_
    broadhead = mesh_obj("Broadhead", head, hmat, smooth=False)

    def fletch(bm, side):
        pts = [(0.0, -0.3), (side * 0.05, -0.33), (side * 0.1, -0.44), (side * 0.105, -0.53), (side * 0.07, -0.5), (0.0, -0.47)]
        prism(bm, [(px_ * S, py_ * S) for px_, py_ in pts], 0.008, None, 0.14)
    mesh_obj("FletchL", lambda bm: fletch(bm, -1), feather, smooth=False)
    mesh_obj("FletchR", lambda bm: fletch(bm, 1), feather, smooth=False)
    # the fletching's tips and the string's glow take the tree's light while drawn
    gmat, gl = material("ShotGlow")
    Pg_ = gl.node("ShaderNodeTexCoord").outputs["Object"]
    gx, gy, _ = gl.sep(Pg_)
    ga = gl.value("amt", 0.0)
    line = gl.m("EXPONENT", gl.m("MULTIPLY", gl.m("MULTIPLY", gx, gx), -2600.0))
    along = gl.m("MULTIPLY", gl.smooth(gy, -0.55 * S, -0.3 * S), gl.m("SUBTRACT", 1.0, gl.smooth(gy, 0.4 * S, 0.62 * S)))
    tipg = gl.m("EXPONENT", gl.m("MULTIPLY", gl.v("LENGTH", gl.v("SUBTRACT", Pg_, (0, 0.53 * S, 0))), -14.0))
    gl.additive(gl.scalec(gl.rgb(tint(LIGHT, 0.4)), gl.m("MULTIPLY", gl.m("ADD", gl.m("MULTIPLY", line, along), gl.m("MULTIPLY", tipg, 0.9)), ga)))
    HUNT["glow"] = gl
    HUNT["bow"] = set(bpy.data.objects) - before
    shot = plane("ShotGlow", 2.0 * RE, gmat, 0.2)
    no_shadow(shot)
    HUNT["core"] = {broadhead, shot}
    # Rapid Killing: spectral arrows streaking round inside the wind
    smat, sgl = material("Spectral")
    sa = sgl.value("amt", 0.0)
    sgl.additive(sgl.scalec(sgl.rgb(tint(LIGHT, 0.55)), sa), 3.0)
    HUNT["spectral"] = (sgl, [])
    for i in range(3):
        trail = []
        for j in range(40):
            o = ico(f"Spec{i}_{j}", 0.02 * S * (1 - j / 41.0) + 0.003, smat, sub=1)
            no_shadow(o)
            trail.append(o)
        HUNT["spectral"][1].append(trail)
    HUNT["rapid"] = {o for trail in HUNT["spectral"][1] for o in trail}
    for o, *_ in MOTES:
        o.scale = (1.0, 2.2, 0.4)


def hunter_apply(s):
    w = HUNT["wind"]
    for k in ("level", "power", "phase", "men"):
        w.values[k].outputs[0].default_value = s[k]
    w.values["time"].outputs[0].default_value = s["t"]
    HUNT["head"].values["star"].outputs[0].default_value = s["star"]
    HUNT["glow"].values["amt"].outputs[0].default_value = max(0.0, (s["star"] - 0.6)) * 0.9 + 0.6 * s["flash"]
    sgl, trails = HUNT["spectral"]
    amt = s.get("bolts", 0.0)
    sgl.values["amt"].outputs[0].default_value = amt
    for i, trail in enumerate(trails):
        for j, o in enumerate(trail):
            a = s["t"] * 5.2 + i * 2 * math.pi / 3 - j * 0.022
            rr = RE * (0.7 + 0.05 * math.sin(a * 3 + i))
            o.location = (rr * math.cos(a), rr * math.sin(a), 0.0 - 0.2 * (j / 40))
            o.hide_render = amt < 0.02


# ----------------------------------------------------------------------------------------------- the warrior's shield
WAR = {}


def blade_outline(length, base, ricasso=0.0):
    """A longsword blade along +y from its root: straight edges narrowing to a point over its last fifth."""
    pts = [(base / 2, 0.0), (base / 2, ricasso), (base * 0.42, length * 0.8), (0.0, length), (-base * 0.42, length * 0.8), (-base / 2, ricasso), (-base / 2, 0.0)]
    return pts


def warrior_build():
    """The warrior's centrepiece in place of the glass orb; WAR keeps its materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail] + [m[0] for m in MOTES]:
        o.hide_render = True
    S = RE / 0.76
    # the battle fire in the shield's face: tongues of flame rising through a forge glow, embers riding them, a hot
    # surface at the fill line; the light is the tree's own and fills from the bottom as the cooldown returns
    fmat, fg = material("BattleFire")
    Pf = fg.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = fg.sep(Pf)
    lv = fg.value("level", 1.0)
    pw = fg.value("power", 0.6)
    ph = fg.value("phase", 0.0)
    men = fg.value("men", 0.0)
    tm = fg.value("time", 0.0)
    r = fg.m("DIVIDE", fg.v("LENGTH", Pf), RE)
    # tongues: a noise stretched upright and drifting up, so it reads as flame rather than wind
    v = fg.xyz(fg.m("MULTIPLY", x, 4.2), fg.m("SUBTRACT", fg.m("MULTIPLY", y, 1.5), fg.m("MULTIPLY", ph, 14.0)), fg.m("MULTIPLY", r, 1.2))
    n = fg.node("ShaderNodeTexNoise", noise_dimensions="4D")
    fg.L.new(v, n.inputs["Vector"])
    fg.feed(n.inputs["W"], fg.m("MULTIPLY", ph, 3.0))
    n.inputs["Scale"].default_value = 1.4
    n.inputs["Detail"].default_value = 3.0
    n.inputs["Distortion"].default_value = 0.6
    ridge = fg.m("SUBTRACT", 1.0, fg.m("ABSOLUTE", fg.m("SUBTRACT", fg.m("MULTIPLY", n.outputs["Fac"], 2.0), 1.0)))
    tongue = fg.m("POWER", ridge, 4.0)
    # the flame thins towards its tips: brighter low in the shield, licking upward
    rise = fg.m("SUBTRACT", 1.0, fg.m("MULTIPLY", fg.smooth(fg.m("DIVIDE", y, RE), -0.9, 1.0), 0.55))
    forge = fg.m("SUBTRACT", 1.0, fg.smooth(r, 0.0, 1.0))
    # embers: fine bright specks carried up with the flame
    ev = fg.xyz(fg.m("MULTIPLY", x, 9.0), fg.m("SUBTRACT", fg.m("MULTIPLY", y, 9.0), fg.m("MULTIPLY", ph, 60.0)), 0.0)
    ember = fg.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="F1")
    fg.L.new(ev, ember.inputs["Vector"])
    fg.feed(ember.inputs["W"], fg.m("MULTIPLY", ph, 4.0))
    ember.inputs["Scale"].default_value = 2.2
    sparks = fg.m("MULTIPLY", fg.m("SUBTRACT", 1.0, fg.smooth(ember.outputs["Distance"], 0.0, 0.07)), 1.4)
    edge = fg.m("MULTIPLY", fg.m("EXPONENT", fg.m("MULTIPLY", fg.m("POWER", fg.m("DIVIDE", fg.m("SUBTRACT", r, 0.95), 0.05), 2.0), -1.0)), 0.4)
    dens = fg.m("ADD", fg.m("ADD", fg.m("MULTIPLY", fg.m("ADD", fg.m("MULTIPLY", tongue, 1.15), fg.m("MULTIPLY", forge, 0.55)), rise), sparks), edge)
    # the fill line, its surface flickering
    flick = fg.node("ShaderNodeTexNoise")
    fg.L.new(fg.xyz(fg.m("MULTIPLY", x, 4.0), fg.m("MULTIPLY", tm, 1.4), 0.0), flick.inputs["Vector"])
    flick.inputs["Scale"].default_value = 1.8
    yy = fg.m("ADD", fg.m("DIVIDE", y, RE), fg.m("MULTIPLY", fg.m("SUBTRACT", flick.outputs["Fac"], 0.5), 0.1))
    ly = fg.m("SUBTRACT", fg.m("MULTIPLY", lv, 2.08), 1.04)
    fill = fg.m("SUBTRACT", 1.0, fg.smooth(fg.m("SUBTRACT", yy, ly), -0.03, 0.03))
    tot = fg.m("MULTIPLY", fg.m("MULTIPLY", dens, fg.m("MULTIPLY", pw, 0.8)), fg.m("ADD", fg.m("MULTIPLY", fill, 0.94), 0.06))
    band = fg.m("EXPONENT", fg.m("MULTIPLY", fg.m("POWER", fg.m("DIVIDE", fg.m("SUBTRACT", yy, ly), 0.035), 2.0), -1.0))
    tot = fg.m("ADD", tot, fg.m("MULTIPLY", band, fg.m("MULTIPLY", men, fg.m("ADD", 0.45, fg.m("MULTIPLY", tongue, 1.2)))))
    inside = fg.m("SUBTRACT", 1.0, fg.smooth(r, 0.97, 1.0))
    col = fg.ramp(fg.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    fg.additive(fg.scalec(col, inside))
    WAR["fire"] = fg
    face = disc("BattleFire", RE, fmat, z=-0.5)
    no_shadow(face)
    WAR["light"] = {face}

    # the shield: a round iron rim, a riveted inner band, the face open on the fire, a domed boss behind the cross
    before = set(bpy.data.objects)
    iron = metal("Iron", "5c5f66", 0.38, noise=0.12)
    dark = metal("DarkIron", "2e3036", 0.5, noise=0.1)
    gilt = metal("WarGilt", GILT, 0.26, noise=0.06)
    steel = metal("BladeSteel", "d4dae2", 0.14, noise=0.04)
    grip = metal("WarGrip", "4a2a18", 0.75, metallic=0.0, noise=0.12)
    ruby = metal("PommelRuby", "a8101a", 0.08, metallic=0.0, emit=("ff2a20", 0.4))
    torus("ShieldRim", 0.955 * RE, 0.045 * RE, iron, rsegs=16, loc=(0, 0, 0.02))
    torus("ShieldLip", 0.885 * RE, 0.018 * RE, dark, rsegs=10, loc=(0, 0, 0.03))
    torus("ShieldBead", 1.0 * RE, 0.014 * RE, gilt, rsegs=8, loc=(0, 0, 0.05))
    for i in range(16):
        a = 2 * math.pi * (i + 0.5) / 16
        o = uvsphere(f"Rivet{i}", 0.026 * RE, gilt, segs=16, rings=8)
        o.location = (0.955 * RE * math.cos(a), 0.955 * RE * math.sin(a), 0.07)
        o.scale.z = 0.6
    boss = uvsphere("Boss", 0.2 * RE, iron, segs=48, rings=24)
    boss.location = (0, 0, -0.08)
    boss.scale.z = 0.55
    torus("BossRing", 0.2 * RE, 0.02 * RE, gilt, rsegs=8, loc=(0, 0, -0.06))
    # two longswords crossed: steel blades with a fuller, gilt quillons that curl, leather grips wound with gilt wire,
    # gilt pommels set with a ruby; the right-leaning sword lies over the other at the crossing
    blades = []
    for k, ang in enumerate((-45.0, 45.0)):
        z0 = 0.12 + 0.05 * k
        rot = Matrix.Translation((0, 0, z0)) @ Matrix.Rotation(math.radians(ang), 4, "Z")
        root = -0.4 * RE  # the blade's root along the sword, the crossguard sits there
        blen, bw = 1.34 * RE, 0.16 * RE
        xf = rot @ Matrix.Translation((0, root, 0))
        outline = blade_outline(blen, bw, 0.08 * RE)
        mesh_obj(f"Blade{k}", lambda bm, xf=xf, outline=outline: prism(bm, outline, 0.018, xf), steel, smooth=False)
        fuller = strip([(0, 0.1 * RE), (0, blen * 0.74)], [bw * 0.2, bw * 0.1])
        mesh_obj(f"Fuller{k}", lambda bm, xf=xf, fuller=fuller: prism(bm, fuller, 0.006, xf, 0.011), dark, smooth=False)
        blades.append((xf, outline))
        guard = [(-0.27 * RE, 0.045 * RE), (-0.19 * RE, 0.0), (0.19 * RE, 0.0), (0.27 * RE, 0.045 * RE)]
        tube(f"Guard{k}", [(*(xf @ Vector((gx, gy, 0.02)))[:2], z0 + 0.02, 1.0 if abs(gx) < 0.25 * RE else 0.7) for gx, gy in guard], gilt, bevel=0.036 * RE, res=12)
        for sg in (1, -1):
            c = xf @ Vector((sg * 0.29 * RE, 0.065 * RE, 0.02))
            uvsphere(f"Quillon{k}{sg}", 0.044 * RE, gilt, segs=16, rings=8).location = (c.x, c.y, z0 + 0.02)
        tip = xf @ Vector((0, -0.34 * RE, 0))
        tube(f"Grip{k}", [(*(xf @ Vector((0, -0.02 * RE, 0)))[:2], z0 + 0.01), (tip.x, tip.y, z0 + 0.01)], grip, bevel=0.046 * RE, res=4)
        for w in range(6):
            c = xf @ Vector((0, -(0.06 + 0.05 * w) * RE, 0))
            torus(f"Wire{k}{w}", 0.048 * RE, 0.008 * RE, gilt, segs=32, rsegs=6, loc=(c.x, c.y, z0 + 0.01), rot=(math.radians(90), 0, math.radians(ang)))
        pc = xf @ Vector((0, -0.39 * RE, 0))
        pommel = uvsphere(f"Pommel{k}", 0.075 * RE, gilt, segs=24, rings=12)
        pommel.location = (pc.x, pc.y, z0 + 0.01)
        pommel.scale.z = 0.6
        ico(f"Ruby{k}", 0.033 * RE, ruby, loc=(pc.x, pc.y, z0 + 0.05), sub=2)
    WAR["shield"] = set(bpy.data.objects) - before

    # ready: the blades' edges and the crossing take the tree's light, a glint running up each edge
    gmat, gg_ = material("BladeGlow")
    Pg = gg_.node("ShaderNodeTexCoord").outputs["Object"]
    ga = gg_.value("amt", 0.0)
    gt = gg_.value("time", 0.0)
    gx, gy, _ = gg_.sep(Pg)
    rr = gg_.m("DIVIDE", gg_.v("LENGTH", Pg), RE)
    # the two blade lines, x = y and x = -y, as distance in glass radii
    d1 = gg_.m("DIVIDE", gg_.m("ABSOLUTE", gg_.m("SUBTRACT", gx, gy)), 1.4142 * RE)
    d2 = gg_.m("DIVIDE", gg_.m("ABSOLUTE", gg_.m("ADD", gx, gy)), 1.4142 * RE)
    def line(d, along):
        core = gg_.m("EXPONENT", gg_.m("MULTIPLY", gg_.m("MULTIPLY", d, d), -500.0))
        halo = gg_.m("MULTIPLY", gg_.m("EXPONENT", gg_.m("MULTIPLY", gg_.m("MULTIPLY", d, d), -160.0)), 0.18)
        # a glint running from the guard to the point, once a loop
        u = gg_.m("DIVIDE", along, RE)
        run = gg_.m("FRACT", gg_.m("MULTIPLY", gt, 1.0 / 1.6))
        pos = gg_.m("SUBTRACT", gg_.m("MULTIPLY", run, 1.4), 0.3)
        glint = gg_.m("EXPONENT", gg_.m("MULTIPLY", gg_.m("POWER", gg_.m("SUBTRACT", u, pos), 2.0), -60.0))
        span = gg_.m("MULTIPLY", gg_.smooth(u, -0.38, -0.22), gg_.m("SUBTRACT", 1.0, gg_.smooth(u, 0.86, 0.96)))
        return gg_.m("MULTIPLY", gg_.m("ADD", gg_.m("ADD", core, halo), gg_.m("MULTIPLY", glint, gg_.m("ADD", core, gg_.m("MULTIPLY", halo, 2.5)))), span)
    # along each blade towards its point: the 45-degree sword points up-right, the -45 one up-left
    a1 = gg_.m("DIVIDE", gg_.m("ADD", gx, gy), 1.4142)
    a2 = gg_.m("DIVIDE", gg_.m("SUBTRACT", gy, gx), 1.4142)
    lines = gg_.m("ADD", line(d1, a1), line(d2, a2))
    cross = gg_.m("ADD", gg_.m("EXPONENT", gg_.m("MULTIPLY", gg_.m("MULTIPLY", rr, rr), -60.0)),
                  gg_.m("MULTIPLY", gg_.m("EXPONENT", gg_.m("MULTIPLY", rr, -6.0)), 0.25))
    glow = gg_.m("MULTIPLY", gg_.m("ADD", lines, gg_.m("MULTIPLY", cross, 0.22)), gg_.m("MULTIPLY", ga, 0.7))
    gg_.additive(gg_.scalec(gg_.ramp(gg_.m("MINIMUM", glow, 1.0), [(0.0, "000000"), (0.35, LIGHT), (0.8, tint(LIGHT, 0.6)), (1.0, "ffffff")]), 1.0), 0.85)
    WAR["glow"] = gg_
    gp = plane("BladeGlow", 2.9 * RE, gmat, 0.3)
    no_shadow(gp)
    WAR["core"] = {gp}

    # Gore Drinker: drops of blood drawn round inside the shield and in to the crossing
    bmat, bgl = material("Gore")
    ba = bgl.value("amt", 0.0)
    # a hot pale heart in each drop, so it reads over Fury's own blood-red light
    lw = bgl.node("ShaderNodeLayerWeight")
    heart = bgl.m("POWER", lw.outputs["Facing"], 2.0)
    bgl.additive(bgl.scalec(bgl.mixc(bgl.m("SUBTRACT", 1.0, heart), bgl.rgb("ff2a1e"), bgl.rgb("ffe0d0")), ba), 2.6)
    WAR["drops"] = (bgl, [])
    for i in range(3):
        trail = []
        for j in range(30):
            o = ico(f"Gore{i}_{j}", 0.05 * S * (1 - j / 31.0) ** 1.5 + 0.004, bmat, sub=2)
            no_shadow(o)
            trail.append(o)
        WAR["drops"][1].append(trail)
    WAR["gore"] = {o for trail in WAR["drops"][1] for o in trail}

    # Reckless Swings: blade arcs sweeping round the rim, four strokes a turn; orbs.py masks it to the vessel's rim
    smat, sw = material("Swings")
    Ps = sw.node("ShaderNodeTexCoord").outputs["Object"]
    sx, sy, _ = sw.sep(Ps)
    sa = sw.value("amt", 0.0)
    st = sw.value("time", 0.0)
    sr = sw.m("DIVIDE", sw.v("LENGTH", Ps), RE)
    th = sw.m("DIVIDE", sw.m("ADD", sw.m("ARCTAN2", sy, sx), math.pi), 2 * math.pi)
    # four strokes, each a bright head with a fading tail, turning once a loop
    u = sw.m("FRACT", sw.m("MULTIPLY", sw.m("ADD", th, sw.m("MULTIPLY", st, 1.0 / 1.6)), 4.0))
    head = sw.m("MULTIPLY", sw.m("POWER", u, 5.0), sw.m("SUBTRACT", 1.0, sw.smooth(u, 0.95, 1.0)))
    ring_ = sw.m("EXPONENT", sw.m("MULTIPLY", sw.m("POWER", sw.m("DIVIDE", sw.m("SUBTRACT", sr, 0.92), 0.06), 2.0), -1.0))
    ns_ = sw.node("ShaderNodeTexNoise")
    sw.L.new(sw.xyz(sw.m("MULTIPLY", sx, 6.0), sw.m("MULTIPLY", sy, 6.0), sw.m("MULTIPLY", st, 1.2)), ns_.inputs["Vector"])
    ns_.inputs["Scale"].default_value = 2.0
    streak = sw.m("ADD", 0.6, sw.m("MULTIPLY", ns_.outputs["Fac"], 0.8))
    amt = sw.m("MULTIPLY", sw.m("MULTIPLY", sw.m("MULTIPLY", head, ring_), streak), sa)
    sw.additive(sw.ramp(sw.m("MINIMUM", amt, 1.0), [(0.0, "000000"), (0.3, "8a1206"), (0.6, "ff5a1a"), (0.85, "ffd27a"), (1.0, "ffffff")]), 1.4)
    WAR["swings"] = sw
    sd = disc("Swings", RE, smat, z=0.4)
    no_shadow(sd)
    WAR["reckless"] = {sd}


def warrior_apply(s):
    f = WAR["fire"]
    for k in ("level", "power", "phase", "men"):
        f.values[k].outputs[0].default_value = s[k]
    f.values["time"].outputs[0].default_value = s["t"]
    WAR["glow"].values["amt"].outputs[0].default_value = max(0.0, s["star"] - 0.6) * 0.9 + 0.6 * s["flash"]
    WAR["glow"].values["time"].outputs[0].default_value = s["t"]
    WAR["swings"].values["amt"].outputs[0].default_value = s["fire"]
    WAR["swings"].values["time"].outputs[0].default_value = s["t"]
    bgl, trails = WAR["drops"]
    amt = s.get("bolts", 0.0)
    bgl.values["amt"].outputs[0].default_value = amt
    for i, trail in enumerate(trails):
        for j, o in enumerate(trail):
            gore_place(o, s["t"] / 1.6, i, j, len(trail))
            o.hide_render = amt < 0.02


def gore_place(o, turn, i, j, n):
    """A drop of trail i, j behind its head, `turn` turns into the loop: three drops a third of a turn apart spiral in from
    the rim towards the crossing and back out, one turn per loop, so the loop closes."""
    a = 2 * math.pi * turn + i * 2 * math.pi / 3 - j * 0.03
    rr = RE * (0.5 + 0.28 * math.cos(a * 2 + i))
    o.location = (rr * math.cos(a), rr * math.sin(a), 0.3 - 0.2 * j / n)


# ----------------------------------------------------------------------------------------------- the warlock's soul shard
WARL = {}


def crystal(bm, cx, cy, length, width, angle, z, seed, rings=((-0.3, 1.0), (0.42, 0.72))):
    """A soul shard's crystal: a hull of two uneven hexagonal rings between a point above and below, along angle (degrees from up)."""
    rng_ = random.Random(seed)
    xf = Matrix.Translation((cx, cy, z)) @ Matrix.Rotation(math.radians(angle), 4, "Z")
    pts = [Vector((rng_.uniform(-0.04, 0.04) * width, length * 0.58, 0)), Vector((0, -length * 0.42, 0))]
    for y, w in rings:
        twist = rng_.uniform(0, math.pi / 3)
        for k in range(6):
            a = twist + k * math.pi / 3 + rng_.uniform(-0.18, 0.18)
            rr = width * w * rng_.uniform(0.86, 1.08)
            pts.append(Vector((rr * math.cos(a), y * length + rng_.uniform(-0.03, 0.03) * length, 0.55 * rr * math.sin(a))))
    verts = [bm.verts.new(xf @ p) for p in pts]
    bmesh.ops.convex_hull(bm, input=verts)


def warlock_build():
    """The warlock's centrepiece in place of the glass orb; WARL keeps its materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    S = RE
    # the soul fire behind the shard: tongues of flame licking upward, a ragged surface at the fill line, embers in it
    fmat, f = material("SoulFire")
    Pf = f.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = f.sep(Pf)
    lv = f.value("level", 1.0)
    pw = f.value("power", 0.6)
    ph = f.value("phase", 0.0)
    men = f.value("men", 0.0)
    tm = f.value("time", 0.0)
    r = f.m("DIVIDE", f.v("LENGTH", Pf), RE)
    bend = f.m("MULTIPLY", f.m("SINE", f.m("ADD", f.m("MULTIPLY", y, 4.0), f.m("MULTIPLY", ph, 7.0))), 0.08)
    v = f.xyz(f.m("MULTIPLY", f.m("ADD", x, bend), 2.6), f.m("SUBTRACT", f.m("MULTIPLY", y, 0.7), f.m("MULTIPLY", ph, 11.0)), f.m("MULTIPLY", r, 1.2))
    n = f.node("ShaderNodeTexNoise", noise_dimensions="4D")
    f.L.new(v, n.inputs["Vector"])
    f.feed(n.inputs["W"], f.m("MULTIPLY", ph, 2.5))
    n.inputs["Scale"].default_value = 1.8
    n.inputs["Detail"].default_value = 5.0
    n.inputs["Distortion"].default_value = 1.1
    ridge = f.m("SUBTRACT", 1.0, f.m("ABSOLUTE", f.m("SUBTRACT", f.m("MULTIPLY", n.outputs["Fac"], 2.0), 1.0)))
    tongue = f.m("POWER", ridge, 5.0)
    body = f.smooth(n.outputs["Fac"], 0.38, 0.78)
    yn = f.m("DIVIDE", y, RE)
    hot = f.m("SUBTRACT", 1.15, f.m("MULTIPLY", f.smooth(yn, -1.0, 1.0), 0.55))
    column = f.m("MULTIPLY", f.m("EXPONENT", f.m("MULTIPLY", f.m("MULTIPLY", x, x), -5.0 / (RE * RE))), 0.45)
    dens = f.m("MULTIPLY", f.m("ADD", f.m("ADD", f.m("MULTIPLY", tongue, 1.15), f.m("MULTIPLY", body, 0.42)), column), hot)
    lick = f.node("ShaderNodeTexNoise")
    f.L.new(f.xyz(f.m("MULTIPLY", x, 3.4), f.m("MULTIPLY", tm, 1.1), 0.0), lick.inputs["Vector"])
    lick.inputs["Scale"].default_value = 1.7
    yy = f.m("ADD", yn, f.m("MULTIPLY", f.m("SUBTRACT", lick.outputs["Fac"], 0.5), 0.14))
    ly = f.m("SUBTRACT", f.m("MULTIPLY", lv, 2.08), 1.04)
    fill = f.m("SUBTRACT", 1.0, f.smooth(f.m("SUBTRACT", yy, ly), -0.03, 0.03))
    tot = f.m("MULTIPLY", f.m("MULTIPLY", dens, f.m("MULTIPLY", pw, 0.8)), f.m("ADD", f.m("MULTIPLY", fill, 0.94), 0.06))
    band = f.m("EXPONENT", f.m("MULTIPLY", f.m("POWER", f.m("DIVIDE", f.m("SUBTRACT", yy, ly), 0.035), 2.0), -1.0))
    tot = f.m("ADD", tot, f.m("MULTIPLY", band, f.m("MULTIPLY", men, f.m("ADD", 0.45, f.m("MULTIPLY", tongue, 1.2)))))
    inside = f.m("SUBTRACT", 1.0, f.smooth(r, 0.96, 1.0))
    col = f.ramp(f.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    f.additive(f.scalec(col, inside))
    WARL["fire"] = f
    fire_disc = disc("SoulFire", RE, fmat, z=-0.5)
    no_shadow(fire_disc)
    WARL["light"] = {fire_disc}
    before = set(bpy.data.objects)

    # the shard: a tall dark amethyst crystal with two smaller ones at its foot, polished facets catching the studio light
    amethyst = metal("Amethyst", "2c1046", 0.1, metallic=0.25, emit=("2a0c48", 0.55))
    deep = metal("AmethystDeep", "1c0a2e", 0.16, metallic=0.2, emit=("1e0836", 0.45))
    mesh_obj("Shard", lambda bm: crystal(bm, 0.0, 0.06 * S, 1.24 * S, 0.27 * S, -6, 0.16, 11), amethyst, smooth=False)
    mesh_obj("ShardL", lambda bm: crystal(bm, -0.28 * S, -0.36 * S, 0.52 * S, 0.14 * S, 38, 0.1, 23), deep, smooth=False)
    mesh_obj("ShardR", lambda bm: crystal(bm, 0.29 * S, -0.4 * S, 0.44 * S, 0.13 * S, -42, 0.1, 37), deep, smooth=False)
    # the thorns: two purple briars climbing from the vessel's foot round the shard, one crossing in front of its base
    thorn = metal("Thorn", "4a2560", 0.42, metallic=0.15, noise=0.1, emit=("220a34", 0.5))

    def catmull(pts, n):
        out = []
        for i in range(len(pts) - 1):
            p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
            for k in range(n):
                u = k / n
                out.append(tuple(0.5 * ((2 * p1[c]) + (-p0[c] + p2[c]) * u + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * u * u
                                         + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * u ** 3) for c in range(3)))
        out.append(pts[-1])
        return out

    vines = [
        [(-0.2, -0.95, 0.05), (-0.46, -0.66, 0.08), (-0.56, -0.28, 0.1), (-0.44, 0.08, 0.12), (-0.52, 0.42, 0.12), (-0.36, 0.72, 0.14), (-0.16, 0.66, 0.2)],
        [(0.22, -0.95, 0.05), (0.5, -0.62, 0.08), (0.58, -0.2, 0.1), (0.46, 0.16, 0.12), (0.54, 0.5, 0.12), (0.32, 0.76, 0.14), (0.14, 0.7, 0.2)],
        [(-0.62, -0.52, 0.06), (-0.3, -0.62, 0.26), (0.0, -0.5, 0.34), (0.3, -0.6, 0.26), (0.62, -0.46, 0.06)],
    ]
    rng_ = random.Random(5)
    spikes = []
    for i, path in enumerate(vines):
        pts = catmull([(px_ * S, py_ * S, pz_) for px_, py_, pz_ in path], 6)
        m = len(pts)
        thick = 0.06 if i < 2 else 0.046
        tube(f"Briar{i}", [(p[0], p[1], p[2], 1.0 - 0.65 * k / (m - 1)) for k, p in enumerate(pts)], thorn, bevel=thick * S, res=4)
        for k in range(2, m - 2, 3):
            a, b = Vector(pts[k - 1]), Vector(pts[k + 1])
            d = (b - a)
            d.z = 0
            d.normalize()
            side = 1 if (k // 3) % 2 else -1
            nrm = Vector((-d.y * side, d.x * side, 0.0))
            ln = rng_.uniform(0.11, 0.16) * S * (1.0 - 0.4 * k / m)
            base = Vector(pts[k])
            spikes.append(cone(f"Thorn{i}_{k}", 0.034 * S * (1.0 - 0.4 * k / m), 0.0, ln, thorn, segs=10, loc=tuple(base), direction=tuple((nrm + d * 0.55).normalized()), smooth=False))
    WARL["shard"] = set(bpy.data.objects) - before
    # the cracks: the shard's own hull lit from within along its fault lines in the tree's light while the spell is ready
    cmat, cg = material("Cracks")
    Pc = cg.node("ShaderNodeTexCoord").outputs["Object"]
    hb = cg.value("star", 0.3)
    ct = cg.value("time", 0.0)
    vor = cg.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    vor.inputs["Scale"].default_value = 3.2
    cg.L.new(cg.v("MULTIPLY", Pc, (1.0 / S, 0.55 / S, 1.0 / S)), vor.inputs["Vector"])
    lines = cg.m("SUBTRACT", 1.0, cg.smooth(vor.outputs["Distance"], 0.0, 0.04))
    # only some of the cell edges are faults: a broad noise picks which, so the shard reads cracked, not tiled
    pick = cg.node("ShaderNodeTexNoise")
    cg.L.new(Pc, pick.inputs["Vector"])
    pick.inputs["Scale"].default_value = 1.6 / S
    lines = cg.m("MULTIPLY", lines, cg.smooth(pick.outputs["Fac"], 0.45, 0.6))
    flow = cg.node("ShaderNodeTexNoise", noise_dimensions="4D")
    cg.L.new(Pc, flow.inputs["Vector"])
    cg.feed(flow.inputs["W"], cg.m("MULTIPLY", ct, 0.7))
    flow.inputs["Scale"].default_value = 3.0
    pulse = cg.m("ADD", 0.45, cg.m("MULTIPLY", cg.smooth(flow.outputs["Fac"], 0.35, 0.7), 0.9))
    lw_ = cg.node("ShaderNodeLayerWeight")
    lw_.inputs["Blend"].default_value = 0.5
    heart = cg.m("POWER", lw_.outputs["Facing"], 1.4)
    amt = cg.m("MULTIPLY", cg.m("ADD", cg.m("MULTIPLY", lines, pulse), cg.m("MULTIPLY", heart, 0.16)), hb)
    cg.additive(cg.ramp(cg.m("MINIMUM", amt, 1.0), [(0.0, "000000"), (0.25, tint(R["ramp"][2], 0.0)), (0.6, LIGHT), (1.0, tint(LIGHT, 0.5))]))
    WARL["cracks"] = cg
    cracks = mesh_obj("ShardCracks", lambda bm: crystal(bm, 0.0, 0.06 * S, 1.24 * S, 0.27 * S, -6, 0.16, 11), cmat, smooth=False)
    cracks.scale = (1.012, 1.012, 1.012)
    cracksL = mesh_obj("ShardCracksL", lambda bm: crystal(bm, -0.28 * S, -0.36 * S, 0.52 * S, 0.14 * S, 38, 0.1, 23), cmat, smooth=False)
    cracksR = mesh_obj("ShardCracksR", lambda bm: crystal(bm, 0.29 * S, -0.4 * S, 0.44 * S, 0.13 * S, -42, 0.1, 37), cmat, smooth=False)
    for o in (cracks, cracksL, cracksR):
        o.location.z += 0.02
        no_shadow(o)
    # a soft glow round the shard's heart, and the tips of the thorns catching it
    gmat, gl = material("ShardGlow")
    Pg_ = gl.node("ShaderNodeTexCoord").outputs["Object"]
    gx, gy, _ = gl.sep(Pg_)
    ga = gl.value("amt", 0.0)
    oval = gl.m("ADD", gl.m("MULTIPLY", gx, gx), gl.m("MULTIPLY", gl.m("MULTIPLY", gl.m("SUBTRACT", gy, 0.06 * S), gl.m("SUBTRACT", gy, 0.06 * S)), 0.45))
    halo = gl.m("EXPONENT", gl.m("MULTIPLY", oval, -18.0 / (S * S)))
    gl.additive(gl.scalec(gl.rgb(tint(LIGHT, 0.25)), gl.m("MULTIPLY", halo, ga)))
    WARL["glow"] = gl
    halo_plane = plane("ShardGlow", 2.0 * RE, gmat, 0.05)
    no_shadow(halo_plane)
    WARL["core"] = {cracks, cracksL, cracksR, halo_plane}
    # Shadow Trance: three shadow wisps winding round the shard
    tmat, tg = material("Trance")
    ta = tg.value("amt", 0.0)
    tg.additive(tg.scalec(tg.rgb("c4a2ff"), ta), 2.4)
    WARL["trance"] = (tg, [])
    for i in range(3):
        trail = []
        for j in range(48):
            o = ico(f"Wisp{i}_{j}", 0.03 * S * (1 - j / 49.0) + 0.004, tmat, sub=1)
            no_shadow(o)
            trail.append(o)
        WARL["trance"][1].append(trail)
    # Amplify Curse waiting: six curse runes circling the shard
    rmat, rg_ = material("Runes")
    ra = rg_.value("amt", 0.0)
    rg_.additive(rg_.scalec(rg_.rgb("f2a6ff"), ra), 2.6)
    WARL["runes"] = (rg_, [])

    def rune(bm, k):
        w = 0.012 * S
        shapes = [
            [[(0, -0.06), (0, 0.06)], [(-0.04, 0.02), (0, 0.06), (0.04, 0.02)]],
            [[(-0.04, -0.06), (0, 0.06), (0.04, -0.06)], [(-0.03, -0.01), (0.03, -0.01)]],
            [[(-0.035, 0.06), (0.035, 0.0), (-0.035, -0.06)], [(0.03, 0.06), (0.03, -0.06)]],
        ]
        for line in shapes[k % 3]:
            prism(bm, strip([(px_ * S, py_ * S) for px_, py_ in line], w), 0.01)
    for k in range(6):
        o = mesh_obj(f"Rune{k}", lambda bm, k=k: rune(bm, k), rmat, smooth=False)
        no_shadow(o)
        WARL["runes"][1].append(o)
    WARL["trance_set"] = {o for trail in WARL["trance"][1] for o in trail}
    WARL["amplify_set"] = set(WARL["runes"][1])
    for o, *_ in MOTES:
        o.scale = (0.8, 1.6, 0.4)


def warlock_trance(t_turn):
    tg, trails = WARL["trance"]
    for i, trail in enumerate(trails):
        for j, o in enumerate(trail):
            a = t_turn + i * 2 * math.pi / 3 - j * 0.03
            rr = RE * (0.62 + 0.12 * math.sin(a * 2 + i * 1.3))
            o.location = (rr * math.cos(a), rr * math.sin(a) * 0.92, 0.3 + 0.1 * math.sin(a))


def warlock_runes(t_turn, pulse):
    for k, o in enumerate(WARL["runes"][1]):
        a = t_turn + k * math.pi / 3
        rr = RE * 0.8
        o.location = (rr * math.cos(a), rr * math.sin(a), 0.3)
        o.rotation_euler = (0, 0, a - math.pi / 2)
        o.scale = (pulse, pulse, 1.0)


def warlock_apply(s):
    f = WARL["fire"]
    for k in ("level", "power", "phase", "men"):
        f.values[k].outputs[0].default_value = s[k]
    f.values["time"].outputs[0].default_value = s["t"]
    WARL["cracks"].values["star"].outputs[0].default_value = s["star"]
    WARL["cracks"].values["time"].outputs[0].default_value = s["t"]
    WARL["glow"].values["amt"].outputs[0].default_value = max(0.0, (s["star"] - 0.6)) * 0.4 + 0.6 * s["flash"]
    tg, trails = WARL["trance"]
    amt = s.get("trance", 0.0)
    tg.values["amt"].outputs[0].default_value = amt
    warlock_trance(s["t"] * 3.4)
    for o in WARL["trance_set"]:
        o.hide_render = amt < 0.02
    ra = s.get("amplify", 0.0)
    WARL["runes"][0].values["amt"].outputs[0].default_value = ra
    warlock_runes(s["t"] * 0.65, 1.0 + 0.08 * math.sin(s["t"] * 4.0))
    for o in WARL["amplify_set"]:
        o.hide_render = ra < 0.02


# ----------------------------------------------------------------------------------------------- the druid's antlers
DRU = {}


def oakleaf(bm, length, width, xf, lobes=4.0, depth=0.016):
    """An oak leaf along +y from the origin: a lobed outline, its widest third from the stalk."""
    n = 28
    right = []
    for i in range(n + 1):
        u = i / n
        w = width * (math.sin(math.pi * u) ** 0.7) * (1 + 0.5 * math.cos(2 * math.pi * lobes * u - 0.6)) * (1 - 0.2 * u)
        right.append((w, length * u))
    left = [(-x, y) for x, y in right[n - 1:0:-1]]
    prism(bm, right + left, depth, xf)


# the left antler in glass radii: its beam from the foot to the crown, then each tine from its root on the beam; the right
# antler mirrors it
ANTLER_BEAM = [(-0.12, -0.4, 0.1, 1.0), (-0.3, -0.25, 0.12, 0.92), (-0.52, -0.02, 0.13, 0.8), (-0.66, 0.26, 0.14, 0.64),
               (-0.68, 0.52, 0.14, 0.46), (-0.58, 0.76, 0.14, 0.2)]
ANTLER_TINES = [[(-0.36, -0.18, 0.13, 0.8), (-0.26, -0.05, 0.15, 0.5), (-0.17, 0.0, 0.16, 0.15)],
                [(-0.57, 0.06, 0.13, 0.75), (-0.5, 0.26, 0.14, 0.45), (-0.42, 0.36, 0.15, 0.12)],
                [(-0.67, 0.36, 0.14, 0.62), (-0.58, 0.53, 0.15, 0.38), (-0.5, 0.61, 0.15, 0.1)],
                [(-0.68, 0.48, 0.14, 0.55), (-0.75, 0.54, 0.14, 0.32), (-0.8, 0.6, 0.14, 0.1)]]
MOON = dict(cx=0.0, cy=0.2, r=0.27, a0=150, a1=390, w=0.11, face=0.19)


def antler_paths(S):
    paths = []
    for sgn in (1, -1):
        for path, bevel in [(ANTLER_BEAM, 0.072)] + [(t, 0.048) for t in ANTLER_TINES]:
            paths.append(([(sgn * x * S, y * S, z, rad) for x, y, z, rad in path], bevel * S))
    return paths


def crescent(bm, S, z=0.18, depth=0.06):
    """The crescent as a band of quads: one ngon over 240 degrees of arc is too concave to fill cleanly."""
    n = 44
    p = arcpath(MOON["cx"] * S, MOON["cy"] * S, MOON["r"] * S, MOON["a0"], MOON["a1"], n)
    outline = strip(p, taper(n, MOON["w"] * S, 0.08))
    left, right = outline[:n], list(reversed(outline[n:]))
    rows = [[bm.verts.new((x, y, z + h)) for x, y in side] for side in (left, right) for h in (depth / 2, -depth / 2)]
    lf, lb, rf, rb = rows
    for i in range(n - 1):
        for quad in ((lf[i], rf[i], rf[i + 1], lf[i + 1]), (lb[i + 1], rb[i + 1], rb[i], lb[i]),
                     (lb[i], lf[i], lf[i + 1], lb[i + 1]), (rf[i], rb[i], rb[i + 1], rf[i + 1])):
            bm.faces.new(quad)
    bm.faces.new((lf[0], lb[0], rb[0], rf[0]))
    bm.faces.new((rf[-1], rb[-1], lb[-1], lf[-1]))
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])


def druid_build():
    """The druid's centrepiece in place of the glass orb: stag antlers cradling a silver crescent moon over oak leaves and an
    acorn, the tree's light rising behind them; DRU keeps its materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    S = RE
    # the light behind the antlers: a slow drifting mist with stars twinkling in it, a soft line at the fill
    lmat, f = material("Moonlight")
    Pf = f.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = f.sep(Pf)
    lv = f.value("level", 1.0)
    pw = f.value("power", 0.6)
    ph = f.value("phase", 0.0)
    men = f.value("men", 0.0)
    tm = f.value("time", 0.0)
    r = f.m("DIVIDE", f.v("LENGTH", Pf), RE)
    sway = f.m("MULTIPLY", f.m("SINE", f.m("ADD", f.m("MULTIPLY", y, 3.0), f.m("MULTIPLY", ph, 5.0))), 0.12)
    v = f.xyz(f.m("MULTIPLY", f.m("ADD", x, sway), 1.6), f.m("SUBTRACT", f.m("MULTIPLY", y, 1.6), f.m("MULTIPLY", ph, 4.0)), f.m("MULTIPLY", r, 0.8))
    n = f.node("ShaderNodeTexNoise", noise_dimensions="4D")
    f.L.new(v, n.inputs["Vector"])
    f.feed(n.inputs["W"], f.m("MULTIPLY", ph, 1.5))
    n.inputs["Scale"].default_value = 1.4
    n.inputs["Detail"].default_value = 6.0
    n.inputs["Roughness"].default_value = 0.6
    n.inputs["Distortion"].default_value = 0.4
    mist = f.smooth(n.outputs["Fac"], 0.35, 0.85)
    wisp = f.m("POWER", f.m("SUBTRACT", 1.0, f.m("ABSOLUTE", f.m("SUBTRACT", f.m("MULTIPLY", n.outputs["Fac"], 2.0), 1.0))), 3.0)
    yn = f.m("DIVIDE", y, RE)
    heart = f.m("EXPONENT", f.m("MULTIPLY", f.m("ADD", f.m("MULTIPLY", x, x), f.m("MULTIPLY", f.m("SUBTRACT", y, 0.22 * RE), f.m("SUBTRACT", y, 0.22 * RE))), -4.0 / (RE * RE)))
    dens = f.m("ADD", f.m("ADD", f.m("MULTIPLY", mist, 0.36), f.m("MULTIPLY", wisp, 0.62)), f.m("MULTIPLY", heart, 0.14))
    dens = f.m("MULTIPLY", dens, f.m("ADD", 0.8, f.m("MULTIPLY", f.smooth(yn, -1.0, 1.0), 0.35)))
    # the stars: sparse Voronoi cell points drifting up with the mist, each twinkling at its own phase
    vor = f.node("ShaderNodeTexVoronoi", feature="F1")
    vor.inputs["Scale"].default_value = 7.0
    f.L.new(f.xyz(f.m("DIVIDE", x, RE), f.m("SUBTRACT", f.m("DIVIDE", y, RE), f.m("MULTIPLY", ph, 1.2)), 0.0), vor.inputs["Vector"])
    seed, _, _ = f.sep(vor.outputs["Color"])
    point = f.m("SUBTRACT", 1.0, f.smooth(vor.outputs["Distance"], 0.0, 0.07))
    pick = f.smooth(seed, 0.55, 0.6)
    twinkle = f.m("ADD", 0.5, f.m("MULTIPLY", f.m("SINE", f.m("ADD", f.m("MULTIPLY", tm, 3.9), f.m("MULTIPLY", seed, 40.0))), 0.5))
    stars = f.m("MULTIPLY", f.m("MULTIPLY", f.m("POWER", point, 3.0), pick), twinkle)
    lick = f.node("ShaderNodeTexNoise")
    f.L.new(f.xyz(f.m("MULTIPLY", x, 3.0), f.m("MULTIPLY", tm, 0.8), 0.0), lick.inputs["Vector"])
    lick.inputs["Scale"].default_value = 1.6
    yy = f.m("ADD", yn, f.m("MULTIPLY", f.m("SUBTRACT", lick.outputs["Fac"], 0.5), 0.08))
    ly = f.m("SUBTRACT", f.m("MULTIPLY", lv, 2.08), 1.04)
    fill = f.m("SUBTRACT", 1.0, f.smooth(f.m("SUBTRACT", yy, ly), -0.03, 0.03))
    tot = f.m("MULTIPLY", f.m("ADD", f.m("MULTIPLY", dens, 0.8), f.m("MULTIPLY", stars, 1.3)), f.m("MULTIPLY", pw, f.m("ADD", f.m("MULTIPLY", fill, 0.94), 0.06)))
    band = f.m("EXPONENT", f.m("MULTIPLY", f.m("POWER", f.m("DIVIDE", f.m("SUBTRACT", yy, ly), 0.035), 2.0), -1.0))
    tot = f.m("ADD", tot, f.m("MULTIPLY", band, f.m("MULTIPLY", men, f.m("ADD", 0.5, f.m("MULTIPLY", wisp, 0.9)))))
    inside = f.m("SUBTRACT", 1.0, f.smooth(r, 0.96, 1.0))
    col = f.ramp(f.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    f.additive(f.scalec(col, inside))
    DRU["mist"] = f
    light_disc = disc("Moonlight", RE, lmat, z=-0.5)
    no_shadow(light_disc)
    DRU["light"] = {light_disc}
    before = set(bpy.data.objects)

    # the antlers in aged antler brown, so they read against the white moonlight, the moon in polished silver, the oak leaves in gilt with a darker rib, the acorn at their stalks
    bone = metal("Antler", "735638", 0.5, metallic=0.0, noise=0.15)
    silver = metal("MoonSilver", "e8ecff", 0.18, metallic=0.85, emit=("dfe6ff", 0.35))
    oak = metal("OakGilt", "c8902e", 0.32, metallic=0.85, noise=0.08)
    rib = metal("OakRib", "7a5218", 0.4, metallic=0.7)
    nut = metal("Acorn", "9a6430", 0.4, metallic=0.2)
    cap = metal("AcornCap", "5e3e1e", 0.7, metallic=0.0, noise=0.15)
    for i, (pts, bevel) in enumerate(antler_paths(S)):
        tube(f"Antler{i}", pts, bone, bevel=bevel, res=16)
    mesh_obj("Moon", lambda bm: crescent(bm, S), silver, smooth=False)
    # the full moon in the crescent's cradle: a pale stone with darker seas
    face = bpy.data.materials.new("MoonFace")
    face.use_nodes = True
    fb = face.node_tree.nodes["Principled BSDF"]
    seas = face.node_tree.nodes.new("ShaderNodeTexNoise")
    seas.inputs["Scale"].default_value = 3.5
    seas.inputs["Detail"].default_value = 4.0
    tone = face.node_tree.nodes.new("ShaderNodeValToRGB")
    tone.color_ramp.elements[0].position, tone.color_ramp.elements[1].position = 0.42, 0.62
    tone.color_ramp.elements[0].color, tone.color_ramp.elements[1].color = srgb("9aa2c0"), srgb("f2f4ff")
    face.node_tree.links.new(seas.outputs["Fac"], tone.inputs["Fac"])
    face.node_tree.links.new(tone.outputs["Color"], fb.inputs["Base Color"])
    fb.inputs["Roughness"].default_value = 0.6
    fb.inputs["Emission Color"].default_value = srgb("dfe6ff")
    fb.inputs["Emission Strength"].default_value = 0.25
    moon_face = uvsphere("MoonFace", MOON["face"] * S, face, segs=48, rings=24)
    moon_face.location = (MOON["cx"] * S, MOON["cy"] * S, 0.1)
    moon_face.scale = (1.0, 1.0, 0.5)
    leaves = [(0.0, -0.38, 180, 0.42, 0.13), (-0.06, -0.38, 112, 0.42, 0.13), (0.06, -0.38, -112, 0.42, 0.13)]

    def oaks(bm):
        for k, (lx, ly_, ang, ln, wd) in enumerate(leaves):
            oakleaf(bm, ln * S, wd * S, Matrix.Translation((lx * S, ly_ * S, 0.16 + 0.01 * k)) @ Matrix.Rotation(math.radians(ang), 4, "Z")
                    @ Matrix.Rotation(0.35 if k else -0.25, 4, "Y"))
    mesh_obj("OakLeaves", oaks, oak, smooth=False)
    for k, (lx, ly_, ang, ln, wd) in enumerate(leaves):
        a = math.radians(ang + 90)
        tube(f"OakRib{k}", [(lx * S, ly_ * S, 0.18 + 0.01 * k, 1.0), ((lx + 0.85 * ln * math.cos(a)) * S, (ly_ + 0.85 * ln * math.sin(a)) * S, 0.18 + 0.01 * k, 0.3)],
             rib, bevel=0.008 * S, res=4)
    acorn = ico("Acorn", 0.085 * S, nut, loc=(0, -0.42 * S, 0.24), sub=3)
    acorn.scale = (1.0, 1.25, 1.0)
    cone("AcornCap", 0.094 * S, 0.06 * S, 0.07 * S, cap, segs=24, loc=(0, -0.37 * S, 0.24), direction=(0, 1, 0.2))
    cone("AcornStem", 0.014 * S, 0.007 * S, 0.06 * S, cap, segs=8, loc=(0, -0.31 * S, 0.25), direction=(0.3, 1, 0.2))
    DRU["antler"] = set(bpy.data.objects) - before

    # the core: the moon and the antlers' edges lit in the tree's light while the spell is ready, and a halo round the moon
    def glowing(name, flat, gain=0.9):
        mat, cg = material(name)
        hb = cg.value("star", 0.3)
        ct = cg.value("time", 0.0)
        Pc = cg.node("ShaderNodeTexCoord").outputs["Object"]
        flow = cg.node("ShaderNodeTexNoise", noise_dimensions="4D")
        cg.L.new(Pc, flow.inputs["Vector"])
        cg.feed(flow.inputs["W"], cg.m("MULTIPLY", ct, 0.7))
        flow.inputs["Scale"].default_value = 3.0
        pulse = cg.m("ADD", 0.55, cg.m("MULTIPLY", cg.smooth(flow.outputs["Fac"], 0.35, 0.7), 0.8))
        lw_ = cg.node("ShaderNodeLayerWeight")
        lw_.inputs["Blend"].default_value = 0.5
        edge = cg.m("POWER", lw_.outputs["Facing"], 1.5)
        amt = cg.m("MULTIPLY", cg.m("MULTIPLY", cg.m("ADD", flat, cg.m("MULTIPLY", edge, gain)), pulse), hb)
        cg.additive(cg.ramp(cg.m("MINIMUM", amt, 1.0), [(0.0, "000000"), (0.25, R["ramp"][2]), (0.6, LIGHT), (1.0, tint(LIGHT, 0.5))]))
        return mat, cg
    moon_mat, moon_g = glowing("MoonCore", 0.12, 0.6)
    tine_mat, tine_g = glowing("AntlerCore", 0.0, 0.35)
    DRU["cores"] = (moon_g, tine_g)
    core = set()
    lit_moon = mesh_obj("MoonLit", lambda bm: crescent(bm, S, z=0.2, depth=0.065), moon_mat, smooth=False)
    core.add(lit_moon)
    lit_face = uvsphere("MoonFaceLit", MOON["face"] * S * 1.01, moon_mat, segs=48, rings=24)
    lit_face.location = (MOON["cx"] * S, MOON["cy"] * S, 0.11)
    lit_face.scale = (1.0, 1.0, 0.5)
    core.add(lit_face)
    for i, (pts, bevel) in enumerate(antler_paths(S)):
        core.add(tube(f"AntlerLit{i}", [(p[0], p[1], p[2] + 0.01, p[3]) for p in pts], tine_mat, bevel=bevel * 1.04, res=16))
    gmat, gl = material("MoonGlow")
    Pg_ = gl.node("ShaderNodeTexCoord").outputs["Object"]
    gx, gy, _ = gl.sep(Pg_)
    ga = gl.value("amt", 0.0)
    oval = gl.m("ADD", gl.m("MULTIPLY", gx, gx), gl.m("MULTIPLY", gl.m("SUBTRACT", gy, MOON["cy"] * S), gl.m("SUBTRACT", gy, MOON["cy"] * S)))
    halo = gl.m("EXPONENT", gl.m("MULTIPLY", oval, -14.0 / (S * S)))
    gl.additive(gl.scalec(gl.rgb(tint(LIGHT, 0.25)), gl.m("MULTIPLY", halo, ga)))
    DRU["glow"] = gl
    halo_plane = plane("MoonGlow", 2.0 * RE, gmat, 0.05)
    core.add(halo_plane)
    for o in core:
        no_shadow(o)
    DRU["core"] = core

    # Nature's Swiftness waiting: three green streaks racing round the antlers
    smat, sg_ = material("Swift")
    sa = sg_.value("amt", 0.0)
    sg_.additive(sg_.scalec(sg_.rgb("c8ffb0"), sa), 2.4)
    DRU["swift"] = (sg_, [])
    for i in range(3):
        trail = []
        for j in range(40):
            o = ico(f"Streak{i}_{j}", 0.026 * S * (1 - j / 41.0) + 0.004, smat, sub=1)
            no_shadow(o)
            trail.append(o)
        DRU["swift"][1].append(trail)
    # Clearcasting: six pale oak leaves drifting round the moon
    omat, og_ = material("Omen")
    oa = og_.value("amt", 0.0)
    og_.additive(og_.scalec(og_.rgb("b8f5a0"), oa), 1.3)
    DRU["omen"] = (og_, [])
    for k in range(6):
        o = mesh_obj(f"OmenLeaf{k}", lambda bm: oakleaf(bm, 0.3 * S, 0.11 * S, Matrix.Translation((0, -0.15 * S, 0))), omat, smooth=False)
        no_shadow(o)
        DRU["omen"][1].append(o)
    # Lacerate on the target: claw marks raked into the band round the glass's edge, bleeding in a slow flicker
    cmat, cl = material("Lacerate")
    la = cl.value("amt", 0.0)
    lt = cl.value("time", 0.0)
    Pl = cl.node("ShaderNodeTexCoord").outputs["Object"]
    flick = cl.node("ShaderNodeTexNoise", noise_dimensions="4D")
    cl.L.new(cl.v("MULTIPLY", Pl, (3.0, 3.0, 3.0)), flick.inputs["Vector"])
    cl.feed(flick.inputs["W"], cl.m("MULTIPLY", lt, 0.9))
    hot_ = cl.m("ADD", 0.6, cl.m("MULTIPLY", cl.smooth(flick.outputs["Fac"], 0.35, 0.7), 0.8))
    cl.additive(cl.scalec(cl.rgb("ff2a1a"), cl.m("MULTIPLY", hot_, la)), 2.2)
    DRU["lacerate"] = cl

    def claws(bm):
        for g in range(8):
            base = math.radians(90 + 45 * g + 22.5)
            for c in (-1, 0, 1):
                a = base + c * 0.12
                pts = []
                for i in range(12):
                    u = i / 11
                    rr = (0.78 + 0.2 * u) * S
                    aa = a + 0.22 * (u - 0.5)
                    pts.append((rr * math.cos(aa), rr * math.sin(aa)))
                prism(bm, strip(pts, taper(12, 0.032 * S, 0.12)), 0.01, z=0.3)
    DRU["lacerate_set"] = {mesh_obj("Claws", claws, cmat, smooth=False)}
    for o in DRU["lacerate_set"]:
        no_shadow(o)
    DRU["swift_set"] = {o for trail in DRU["swift"][1] for o in trail}
    DRU["omen_set"] = set(DRU["omen"][1])


def druid_swift(t_turn):
    for i, trail in enumerate(DRU["swift"][1]):
        for j, o in enumerate(trail):
            a = t_turn + i * 2 * math.pi / 3 - j * 0.04
            rr = RE * (0.7 + 0.08 * math.sin(3 * a + i))
            o.location = (rr * math.cos(a), rr * math.sin(a), 0.3 + 0.1 * math.sin(a + i))


def druid_leaves(t_turn):
    for k, o in enumerate(DRU["omen"][1]):
        a = t_turn + k * math.pi / 3
        rr = RE * 0.72
        o.location = (rr * math.cos(a), rr * math.sin(a), 0.3)
        o.rotation_euler = (0.35 * math.sin(6 * a), 0, a + math.pi)


def druid_apply(s):
    f = DRU["mist"]
    for k in ("level", "power", "phase", "men"):
        f.values[k].outputs[0].default_value = s[k]
    f.values["time"].outputs[0].default_value = s["t"]
    for g in DRU["cores"]:
        g.values["star"].outputs[0].default_value = s["star"] * 0.6
        g.values["time"].outputs[0].default_value = s["t"]
    DRU["glow"].values["amt"].outputs[0].default_value = max(0.0, (s["star"] - 0.6)) * 0.08 + 0.6 * s["flash"]
    for key, place, rate in (("swift", druid_swift, 3.4), ("omen", druid_leaves, 0.6)):
        g, _ = DRU[key]
        amt = s.get(key, 0.0)
        g.values["amt"].outputs[0].default_value = amt
        place(s["t"] * rate)
        for o in DRU[key + "_set"]:
            o.hide_render = amt < 0.02
    la = s.get("lacerate", 0.0)
    DRU["lacerate"].values["amt"].outputs[0].default_value = la
    DRU["lacerate"].values["time"].outputs[0].default_value = s["t"]
    for o in DRU["lacerate_set"]:
        o.hide_render = la < 0.02


if KLASS == "hunter":
    hunter_build()
if KLASS == "warrior":
    warrior_build()
if KLASS == "warlock":
    warlock_build()
if KLASS == "druid":
    druid_build()


# ----------------------------------------------------------------------------------------------- the rogue's vial
# The vial's shape in glass radii: a round bulb on a short neck, stoppered, with two daggers crossed hilt-up behind it. The
# liquid's own outline (VIAL_IN) is a little inside the glass's (VIAL_OUT); SlabOrb.lua masks the meniscus with the same
# outline (Mask.png), so a change here is a change to both.
VIAL_OUT = dict(cy=-0.28, r=0.52, w=0.13, top=0.62)
VIAL_IN = dict(cy=-0.28, r=0.48, w=0.095, top=0.6)
ROGUE = {}


def vial_inside(g, P, shape, soft=0.012):
    """1 inside the vial's outline at object point P, 0 outside, for an outline in glass radii."""
    x, y, _ = g.sep(P)
    cy, r, w, top = (shape[k] * RE for k in ("cy", "r", "w", "top"))
    bulb = g.m("SUBTRACT", 1.0, g.smooth(g.v("LENGTH", g.v("SUBTRACT", P, (0.0, cy, 0.0))), r - soft * RE, r + soft * RE))
    neck = g.m("MULTIPLY", g.m("SUBTRACT", 1.0, g.smooth(g.m("ABSOLUTE", x), w - soft * RE, w + soft * RE)),
               g.m("MULTIPLY", g.smooth(y, cy, cy + r * 0.6), g.m("SUBTRACT", 1.0, g.smooth(y, top - soft * RE, top + soft * RE))))
    return g.m("MAXIMUM", bulb, neck)


def rogue_build():
    """The rogue's centrepiece in place of the glass orb; ROGUE keeps its materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    # the poison: a slow swirl of the tree's colour with bubbles rising through it, darker where the glass is thick, with a
    # bright band at its surface while it refills
    lmat, g = material("Poison")
    P = g.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = g.sep(P)
    lv, pw, ph, men, tm = g.value("level", 1.0), g.value("power", 0.6), g.value("phase", 0.0), g.value("men", 0.0), g.value("time", 0.0)
    inside = vial_inside(g, P, VIAL_IN)
    swirl = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
    g.L.new(g.xyz(g.m("MULTIPLY", x, 2.4), g.m("SUBTRACT", g.m("MULTIPLY", y, 2.0), g.m("MULTIPLY", tm, 0.35)), 0.0), swirl.inputs["Vector"])
    g.feed(swirl.inputs["W"], g.m("MULTIPLY", tm, 0.45))
    swirl.inputs["Scale"].default_value = 1.4
    swirl.inputs["Detail"].default_value = 4.0
    swirl.inputs["Distortion"].default_value = 1.1
    ridge = g.m("SUBTRACT", 1.0, g.m("ABSOLUTE", g.m("SUBTRACT", g.m("MULTIPLY", swirl.outputs["Fac"], 2.0), 1.0)))
    dens = g.m("ADD", g.m("MULTIPLY", g.m("POWER", ridge, 4.0), 0.9), g.m("MULTIPLY", g.smooth(swirl.outputs["Fac"], 0.35, 0.8), 0.45))
    rb = g.m("DIVIDE", g.v("LENGTH", g.v("SUBTRACT", P, (0.0, VIAL_IN["cy"] * RE, 0.0))), VIAL_IN["r"] * RE)
    dens = g.m("MULTIPLY", dens, g.m("SUBTRACT", 1.15, g.m("MULTIPLY", g.smooth(rb, 0.45, 1.0), 0.6)))
    # bubbles: cells rising up the liquid, each a bright rim round a clear middle
    bub = g.node("ShaderNodeTexVoronoi", voronoi_dimensions="3D", feature="F1")
    g.L.new(g.xyz(g.m("MULTIPLY", x, 7.0), g.m("SUBTRACT", g.m("MULTIPLY", y, 7.0), g.m("MULTIPLY", tm, 2.2)), g.m("MULTIPLY", tm, 0.3)), bub.inputs["Vector"])
    bub.inputs["Scale"].default_value = 1.0
    d = bub.outputs["Distance"]
    rim_ = g.m("MULTIPLY", g.smooth(d, 0.1, 0.17), g.m("SUBTRACT", 1.0, g.smooth(d, 0.17, 0.22)))
    sizes = g.smooth(bub.outputs["Color"], 0.55, 0.75)  # only some cells hold a bubble
    bubbles = g.m("MULTIPLY", rim_, sizes)
    lvl_y = g.m("MULTIPLY", g.m("SUBTRACT", g.m("MULTIPLY", lv, 2.08), 1.04), RE)
    wave_ = g.m("MULTIPLY", g.m("SINE", g.m("ADD", g.m("MULTIPLY", x, 30.0), g.m("MULTIPLY", tm, 5.0))), 0.008 * RE)
    yy = g.m("ADD", y, wave_)
    fill = g.m("SUBTRACT", 1.0, g.smooth(g.m("SUBTRACT", yy, lvl_y), -0.01 * RE, 0.01 * RE))
    tot = g.m("ADD", g.m("MULTIPLY", dens, g.m("MULTIPLY", pw, 0.9)), g.m("MULTIPLY", bubbles, g.m("MULTIPLY", pw, 0.9)))
    tot = g.m("MULTIPLY", tot, g.m("ADD", g.m("MULTIPLY", fill, 0.96), 0.04))
    band = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", yy, lvl_y), 0.025 * RE), 2.0), -1.0))
    tot = g.m("ADD", tot, g.m("MULTIPLY", band, g.m("MULTIPLY", men, 0.9)))
    col = g.ramp(g.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    g.additive(g.scalec(col, inside))
    ROGUE["poison"] = g
    ROGUE["light"] = {disc("Poison", RE, lmat, z=-0.4)}

    # the heart: the poison glowing from the middle of the bulb while the cooldown is ready, motes winking in it and fumes
    # curling from the stopper
    hmat, h = material("VialHeart")
    P = h.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = h.sep(P)
    amt, tm = h.value("star", 1.0), h.value("time", 0.0)
    rc = h.v("LENGTH", h.v("SUBTRACT", P, (0.0, VIAL_IN["cy"] * RE, 0.0)))
    pulse = h.m("ADD", 0.85, h.m("MULTIPLY", h.m("SINE", h.m("MULTIPLY", tm, 2 * math.pi / args.seconds)), 0.15))
    heart = h.m("MULTIPLY", h.m("EXPONENT", h.m("MULTIPLY", h.m("MULTIPLY", rc, rc), -22.0 / (RE * RE))), pulse)
    tw = h.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="F1")
    h.L.new(P, tw.inputs["Vector"])
    h.feed(tw.inputs["W"], h.m("MULTIPLY", tm, 1.6))
    tw.inputs["Scale"].default_value = 16.0 / RE
    motes = h.m("MULTIPLY", h.m("SUBTRACT", 1.0, h.smooth(tw.outputs["Distance"], 0.0, 0.07)), vial_inside(h, P, VIAL_IN))
    fume = h.node("ShaderNodeTexNoise", noise_dimensions="4D")
    h.L.new(h.xyz(h.m("MULTIPLY", x, 3.2 / RE), h.m("SUBTRACT", h.m("MULTIPLY", y, 2.2 / RE), h.m("MULTIPLY", tm, 1.1)), 0.0), fume.inputs["Vector"])
    h.feed(fume.inputs["W"], h.m("MULTIPLY", tm, 0.5))
    fume.inputs["Scale"].default_value = 1.6
    fume.inputs["Detail"].default_value = 3.0
    fume.inputs["Distortion"].default_value = 0.9
    up = h.m("SUBTRACT", h.m("DIVIDE", y, RE), 0.86)
    column = h.m("SUBTRACT", 1.0, h.smooth(h.m("ABSOLUTE", h.m("DIVIDE", x, RE)), h.m("ADD", 0.04, h.m("MULTIPLY", up, 0.45)), h.m("ADD", 0.1, h.m("MULTIPLY", up, 0.9))))
    rise = h.m("MULTIPLY", h.smooth(up, -0.02, 0.06), h.m("SUBTRACT", 1.0, h.smooth(up, 0.15, 0.5)))
    wisps = h.m("MULTIPLY", h.m("MULTIPLY", h.smooth(fume.outputs["Fac"], 0.45, 0.75), column), rise)
    tot = h.m("MULTIPLY", h.m("ADD", h.m("ADD", h.m("MULTIPLY", heart, 0.42), h.m("MULTIPLY", motes, 0.9)), h.m("MULTIPLY", wisps, 0.8)), amt)
    col = h.ramp(h.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    h.additive(col)
    ROGUE["heart"] = h
    ROGUE["core"] = {plane("VialHeart", 3.0 * RE, hmat, 0.6)}

    # the procs inside the poison, each its own shader over the liquid and inside its outline
    def proc(name, build):
        mat, p = material(name)
        Pp = p.node("ShaderNodeTexCoord").outputs["Object"]
        a = p.value("amt", 0.0)
        t = p.value("time", 0.0)
        col = build(p, Pp, t)
        p.additive(p.scalec(col, p.m("MULTIPLY", a, vial_inside(p, Pp, VIAL_IN))))
        ROGUE.setdefault("procs", {})[name] = p
        return {disc(name, RE, mat, z=0.1)}

    def cold(p, Pp, t):
        # Cold Blood: crimson threads of blood winding up through the poison
        x, y, _ = p.sep(Pp)
        n = p.node("ShaderNodeTexNoise", noise_dimensions="4D")
        p.L.new(p.xyz(p.m("MULTIPLY", x, 2.0 / RE), p.m("SUBTRACT", p.m("MULTIPLY", y, 1.4 / RE), p.m("MULTIPLY", t, 0.6)), 0.0), n.inputs["Vector"])
        p.feed(n.inputs["W"], p.m("MULTIPLY", t, 0.4))
        n.inputs["Scale"].default_value = 1.3
        n.inputs["Detail"].default_value = 3.0
        n.inputs["Distortion"].default_value = 1.4
        ridge = p.m("SUBTRACT", 1.0, p.m("ABSOLUTE", p.m("SUBTRACT", p.m("MULTIPLY", n.outputs["Fac"], 2.0), 1.0)))
        v = p.m("POWER", ridge, 7.0)
        return p.ramp(p.m("MINIMUM", v, 1.0), [(0.0, "000000"), (0.3, "4a0008"), (0.6, "d0182e"), (0.85, "ff6070"), (1.0, "ffe0e4")])

    def venom(p, Pp, t):
        # Venom: the poison boiling, bright bubbles racing up
        x, y, _ = p.sep(Pp)
        b = p.node("ShaderNodeTexVoronoi", voronoi_dimensions="3D", feature="F1")
        p.L.new(p.xyz(p.m("MULTIPLY", x, 11.0 / RE), p.m("SUBTRACT", p.m("MULTIPLY", y, 11.0 / RE), p.m("MULTIPLY", t, 6.0)), p.m("MULTIPLY", t, 0.6)), b.inputs["Vector"])
        d = b.outputs["Distance"]
        ring = p.m("MULTIPLY", p.smooth(d, 0.06, 0.14), p.m("SUBTRACT", 1.0, p.smooth(d, 0.14, 0.2)))
        dot = p.m("SUBTRACT", 1.0, p.smooth(d, 0.0, 0.05))
        v = p.m("MULTIPLY", p.m("ADD", ring, p.m("MULTIPLY", dot, 0.6)), p.smooth(b.outputs["Color"], 0.35, 0.6))
        glow = p.m("MULTIPLY", p.m("SUBTRACT", 1.0, p.smooth(p.m("DIVIDE", y, RE), -0.8, 0.5)), 0.08)
        return p.ramp(p.m("MINIMUM", p.m("ADD", v, glow), 1.0), [(0.0, "000000"), (0.3, "0c4a06"), (0.6, "4ee03a"), (0.85, "c8ff9a"), (1.0, "ffffff")])

    def premeditation(p, Pp, t):
        # Premeditation: a ring of violet smoke circling inside the bulb
        x, y, _ = p.sep(Pp)
        c = p.v("SUBTRACT", Pp, (0.0, VIAL_IN["cy"] * RE, 0.0))
        cx, cy_, _ = p.sep(c)
        r = p.m("DIVIDE", p.v("LENGTH", c), RE)
        th = p.m("ADD", p.m("ARCTAN2", cy_, cx), p.m("MULTIPLY", t, 2 * math.pi / (2 * args.seconds)))
        n = p.node("ShaderNodeTexNoise", noise_dimensions="4D")
        p.L.new(p.xyz(p.m("MULTIPLY", p.m("COSINE", th), 1.5), p.m("MULTIPLY", p.m("SINE", th), 1.5), p.m("MULTIPLY", r, 4.0)), n.inputs["Vector"])
        p.feed(n.inputs["W"], p.m("MULTIPLY", t, 0.5))
        n.inputs["Scale"].default_value = 1.8
        n.inputs["Detail"].default_value = 3.0
        band = p.m("EXPONENT", p.m("MULTIPLY", p.m("POWER", p.m("DIVIDE", p.m("SUBTRACT", r, 0.3), 0.09), 2.0), -1.0))
        v = p.m("MULTIPLY", band, p.smooth(n.outputs["Fac"], 0.35, 0.75))
        return p.ramp(p.m("MINIMUM", p.m("MULTIPLY", v, 0.95), 1.0), [(0.0, "000000"), (0.3, "1e0a4a"), (0.6, "9d7bff"), (0.85, "dcd0ff"), (1.0, "ffffff")])

    def mark(p, Pp, t):
        # Death Mark: a crimson brand, crossed blades in a ring, burning on the bulb and pulsing as the stored damage waits
        c = p.v("DIVIDE", p.v("SUBTRACT", Pp, (0.0, VIAL_IN["cy"] * RE, 0.0)), (RE, RE, RE))
        cx, cy_, _ = p.sep(c)
        r = p.v("LENGTH", c)
        ring = p.m("EXPONENT", p.m("MULTIPLY", p.m("POWER", p.m("DIVIDE", p.m("SUBTRACT", r, 0.3), 0.022), 2.0), -1.0))
        k = math.sqrt(0.5)
        l1 = p.m("ABSOLUTE", p.m("ADD", p.m("MULTIPLY", cx, k), p.m("MULTIPLY", cy_, -k)))
        l2 = p.m("ABSOLUTE", p.m("ADD", p.m("MULTIPLY", cx, k), p.m("MULTIPLY", cy_, k)))
        blade = p.m("SUBTRACT", 1.0, p.smooth(r, 0.22, 0.27))
        cross = p.m("MULTIPLY", p.m("MAXIMUM", p.m("SUBTRACT", 1.0, p.smooth(l1, 0.0, 0.03)), p.m("SUBTRACT", 1.0, p.smooth(l2, 0.0, 0.03))), blade)
        glow = p.m("MULTIPLY", p.m("EXPONENT", p.m("MULTIPLY", p.m("MULTIPLY", r, r), -10.0)), 0.12)
        pulse = p.m("ADD", 0.7, p.m("MULTIPLY", p.m("SINE", p.m("MULTIPLY", t, 2 * math.pi / args.seconds)), 0.3))
        v = p.m("MULTIPLY", p.m("ADD", p.m("ADD", ring, cross), glow), pulse)
        return p.ramp(p.m("MINIMUM", v, 1.0), [(0.0, "000000"), (0.3, "50000a"), (0.6, "e0203a"), (0.85, "ff8a96"), (1.0, "fff0f2")])

    ROGUE["cold"] = proc("Cold", cold)
    ROGUE["venom"] = proc("Venom", venom)
    ROGUE["premeditation"] = proc("Premeditation", premeditation)
    ROGUE["mark"] = proc("Mark", mark)

    # the outline the game masks the meniscus with: the liquid's shape in white
    mmat, mk = material("VialMask")
    mk.additive(mk.scalec(mk.rgb("ffffff"), vial_inside(mk, mk.node("ShaderNodeTexCoord").outputs["Object"], VIAL_IN, 0.004)))
    ROGUE["mask"] = {disc("VialMask", RE * 1.2, mmat, z=0.0)}

    before = set(bpy.data.objects)
    # the glass: clear, with a pale rim and a window highlight, so the empty vial reads as glass over the dark vessel
    gmat, gl = material("VialGlass", blended=True)
    lwv = gl.node("ShaderNodeLayerWeight")
    lwv.inputs["Blend"].default_value = 0.3
    Nv = gl.node("ShaderNodeNewGeometry").outputs["Normal"]
    fres = gl.m("POWER", lwv.outputs["Facing"], 3.0)
    d1 = gl.v("DOT_PRODUCT", Nv, tuple(Vector((-0.45, 0.5, 0.74)).normalized()))
    hl = gl.m("ADD", gl.m("MULTIPLY", gl.smooth(d1, 0.95, 0.985), 0.9), gl.m("MULTIPLY", gl.smooth(d1, 0.6, 0.95), 0.12))
    d2 = gl.v("DOT_PRODUCT", Nv, tuple(Vector((0.55, -0.45, 0.7)).normalized()))
    hl = gl.m("ADD", hl, gl.m("MULTIPLY", gl.smooth(d2, 0.9, 0.97), 0.35))
    alpha = gl.m("MINIMUM", gl.m("ADD", gl.m("ADD", gl.m("MULTIPLY", fres, 0.85), hl), 0.07), 1.0)
    col = gl.addc(gl.scalec(gl.rgb("cfe0d6"), gl.m("ADD", 0.25, gl.m("MULTIPLY", fres, 0.8))), gl.scalec(gl.rgb("ffffff"), hl))
    e = gl.node("ShaderNodeEmission")
    gl.feed(e.inputs["Color"], col)
    tr = gl.node("ShaderNodeBsdfTransparent")
    mx = gl.node("ShaderNodeMixShader")
    gl.feed(mx.inputs[0], alpha)
    gl.L.new(tr.outputs[0], mx.inputs[1])
    gl.L.new(e.outputs[0], mx.inputs[2])
    out = gl.node("ShaderNodeOutputMaterial")
    gl.L.new(mx.outputs[0], out.inputs["Surface"])
    cy, r, w, top = (VIAL_OUT[k] * RE for k in ("cy", "r", "w", "top"))
    bulb = uvsphere("VialBulb", r, gmat)
    bulb.location = (0, cy, 0)
    attach = cy + math.sqrt(r * r - w * w)
    neck = cone("VialNeck", w, w, top - attach + 0.02 * RE, gmat, segs=48, loc=(0, attach - 0.01 * RE, 0), direction=(0, 1, 0))
    # silver: the lip, a collar where the neck meets the bulb, a band round the bulb's waist
    silver = metal("VialSilver", "d8dce4", 0.25, noise=0.06)
    torus("VialLip", w + 0.012 * RE, 0.026 * RE, silver, segs=64, rsegs=12, loc=(0, top, 0.0), rot=(math.radians(90), 0, 0))
    torus("VialCollar", w + 0.008 * RE, 0.018 * RE, silver, segs=64, rsegs=10, loc=(0, attach + 0.02 * RE, 0.0), rot=(math.radians(90), 0, 0))
    torus("VialBand", r + 0.004 * RE, 0.014 * RE, silver, segs=96, rsegs=10, loc=(0, cy, 0.0), rot=(math.radians(90), 0, 0))
    # the stopper: dark cork, a silver cap and a garnet set in it
    cork = metal("VialCork", "5a3a24", 0.8, metallic=0.0, noise=0.12)
    cone("VialCork", w * 0.9, w * 0.82, 0.17 * RE, cork, segs=48, loc=(0, top, 0.02), direction=(0, 1, 0))
    cap = ico("VialCap", 0.085 * RE, silver, loc=(0, top + 0.2 * RE, 0.02), sub=3)
    cap.scale = (1.3, 0.75, 1.0)
    garnet = metal("VialGarnet", "a0102a", 0.08, metallic=0.0, emit=("c0182e", 0.8))
    ico("VialGarnet", 0.032 * RE, garnet, loc=(0, top + 0.2 * RE, 0.11 * RE + 0.02), sub=2, smooth=False)

    # two daggers crossed hilt-up behind the bulb: steel blades with a gilt guard, leather grip and pommel
    steel = metal("DaggerSteel", "c4cad4", 0.2, noise=0.05)
    edge = metal("DaggerEdge", "eef2f8", 0.12, noise=0.03)
    giltm = metal("DaggerGilt", "d8b060", 0.25, noise=0.06)
    grip = metal("DaggerGrip", "3a2418", 0.7, metallic=0.0, noise=0.12)
    cross = (0.0, cy)
    for sgn in (1, -1):
        ang = math.radians(-38 * sgn)
        xf = Matrix.Translation((cross[0], cross[1], -0.5)) @ Matrix.Rotation(ang, 4, "Z")

        def blade(bm, xf=xf):
            pts = [(0.0, -0.68), (0.03, -0.6), (0.048, -0.3), (0.052, 0.0), (0.05, 0.3), (0.046, 0.6), (-0.046, 0.6), (-0.05, 0.3),
                   (-0.052, 0.0), (-0.048, -0.3), (-0.03, -0.6)]
            prism(bm, [(px * RE, py * RE) for px, py in pts], 0.02, xf)

        def fuller(bm, xf=xf):
            prism(bm, strip([(0.0, -0.5 * RE), (0.0, 0.56 * RE)], [0.004 * RE, 0.016 * RE]), 0.006, xf, 0.012)

        def guard(bm, xf=xf):
            pts = [(-0.14, 0.6), (-0.15, 0.625), (-0.12, 0.645), (0.12, 0.645), (0.15, 0.625), (0.14, 0.6), (0.04, 0.61), (-0.04, 0.61)]
            prism(bm, [(px * RE, py * RE) for px, py in pts], 0.04, xf)

        mesh_obj(f"Blade{sgn}", blade, steel, smooth=False)
        mesh_obj(f"Fuller{sgn}", fuller, edge, smooth=False)
        mesh_obj(f"Guard{sgn}", guard, giltm, smooth=False)
        a = Vector((math.sin(-ang), math.cos(ang), 0.0))
        base = Vector((cross[0], cross[1], -0.5))
        tube(f"Grip{sgn}", [tuple(base + a * 0.65 * RE), tuple(base + a * 0.83 * RE)], grip, bevel=0.03 * RE, res=4)
        for k in range(4):
            torus(f"Wrap{sgn}{k}", 0.031 * RE, 0.006 * RE, giltm, segs=24, rsegs=6, loc=tuple(base + a * (0.68 + 0.045 * k) * RE),
                  rot=Vector((0, 0, 1)).rotation_difference(a).to_euler())
        ico(f"Pommel{sgn}", 0.045 * RE, giltm, loc=tuple(base + a * 0.87 * RE), sub=2)
    # the daggers stop at the glass: a holdout in the vial's outline between them and the glass clears what is behind it
    hmat_ = bpy.data.materials.new("VialHoldout")
    hmat_.use_nodes = True
    hn = hmat_.node_tree.nodes
    for n in list(hn):
        hn.remove(n)
    ho = hn.new("ShaderNodeHoldout")
    hmat_.node_tree.links.new(ho.outputs[0], hn.new("ShaderNodeOutputMaterial").inputs["Surface"])

    def outline(bm):
        bmesh.ops.create_circle(bm, cap_ends=True, segments=96, radius=r, matrix=Matrix.Translation((0, cy, 0)))
        prism(bm, [(-w, attach - 0.05 * RE), (w, attach - 0.05 * RE), (w, top), (-w, top)], 0.001)
    hold = mesh_obj("VialHoldout", outline, hmat_)
    hold.location.z = -0.2
    ROGUE["vial"] = set(bpy.data.objects) - before
    for o in ROGUE["vial"] | ROGUE["light"] | ROGUE["core"] | ROGUE["mask"]:
        no_shadow(o)
    for k in ("cold", "venom", "premeditation", "mark"):
        no_shadow(*ROGUE[k])


def rogue_apply(s):
    g = ROGUE["poison"]
    for k in ("level", "power", "phase", "men"):
        g.values[k].outputs[0].default_value = s[k]
    g.values["time"].outputs[0].default_value = s["t"]
    h = ROGUE["heart"]
    h.values["star"].outputs[0].default_value = s["star"]
    h.values["time"].outputs[0].default_value = s["t"]
    for name, p in ROGUE["procs"].items():
        p.values["time"].outputs[0].default_value = s["t"]
        p.values["amt"].outputs[0].default_value = s.get(name.lower(), 0.0)


if KLASS == "rogue":
    rogue_build()
# ----------------------------------------------------------------------------------------------- the paladin's hammer
PAL = {}


def proc_plane(name, size, build):
    """An additive plane over the hammer for one proc; build(g, x, y, r, th, t) returns its light."""
    mat, g = material(name)
    P_ = g.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = g.sep(P_)
    r = g.m("DIVIDE", g.v("LENGTH", P_), RE)
    th = g.m("ARCTAN2", y, x)
    amt = g.value("amt", 0.0)
    t = g.value("time", 0.0)
    g.additive(g.scalec(build(g, x, y, r, th, t), amt))
    ob = plane(name, size, mat, 0.6)
    no_shadow(ob)
    return ob, g


def sunburst():
    """The sunburst behind the paladin's hammer and the priest's halo: rays turning slowly round the opening, a flicker climbing
    through them, a bright heart; one light per colour serves both."""
    smat, w = material("Sunburst")
    Ps = w.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = w.sep(Ps)
    lv = w.value("level", 1.0)
    pw = w.value("power", 0.6)
    ph = w.value("phase", 0.0)
    men = w.value("men", 0.0)
    tm = w.value("time", 0.0)
    r = w.m("DIVIDE", w.v("LENGTH", Ps), RE)
    th = w.m("ARCTAN2", y, x)
    wide = w.m("POWER", w.m("ADD", 0.5, w.m("MULTIPLY", w.m("COSINE", w.m("ADD", w.m("MULTIPLY", th, 12.0), w.m("MULTIPLY", ph, 2.4))), 0.5)), 6.0)
    thin = w.m("POWER", w.m("ADD", 0.5, w.m("MULTIPLY", w.m("COSINE", w.m("SUBTRACT", w.m("MULTIPLY", th, 36.0), w.m("MULTIPLY", ph, 4.0))), 0.5)), 14.0)
    fl = w.node("ShaderNodeTexNoise", noise_dimensions="4D")
    w.L.new(w.xyz(w.m("MULTIPLY", x, 2.6), w.m("SUBTRACT", w.m("MULTIPLY", y, 2.0), w.m("MULTIPLY", tm, 1.4)), w.m("MULTIPLY", r, 1.2)), fl.inputs["Vector"])
    w.feed(fl.inputs["W"], w.m("MULTIPLY", tm, 0.5))
    fl.inputs["Scale"].default_value = 2.2
    fl.inputs["Detail"].default_value = 4.0
    fl.inputs["Distortion"].default_value = 0.6
    flick = w.smooth(fl.outputs["Fac"], 0.35, 0.8)
    heart = w.m("EXPONENT", w.m("MULTIPLY", w.m("MULTIPLY", r, r), -5.0))
    fade_out = w.m("SUBTRACT", 1.15, w.m("MULTIPLY", r, 0.6))
    raysum = w.m("ADD", w.m("MULTIPLY", wide, 0.9), w.m("MULTIPLY", thin, 0.55))
    dens = w.m("ADD", w.m("MULTIPLY", w.m("MULTIPLY", raysum, w.m("ADD", 0.45, w.m("MULTIPLY", flick, 0.9))), fade_out), w.m("ADD", w.m("MULTIPLY", heart, 0.85), w.m("MULTIPLY", flick, 0.18)))
    edge = w.m("MULTIPLY", w.m("EXPONENT", w.m("MULTIPLY", w.m("POWER", w.m("DIVIDE", w.m("SUBTRACT", r, 0.95), 0.05), 2.0), -1.0)), 0.6)
    dens = w.m("ADD", dens, edge)
    wav = w.node("ShaderNodeTexNoise")
    w.L.new(w.xyz(w.m("MULTIPLY", x, 3.0), w.m("MULTIPLY", tm, 0.8), 0.0), wav.inputs["Vector"])
    wav.inputs["Scale"].default_value = 1.5
    yy = w.m("ADD", w.m("DIVIDE", y, RE), w.m("MULTIPLY", w.m("SUBTRACT", wav.outputs["Fac"], 0.5), 0.08))
    ly = w.m("SUBTRACT", w.m("MULTIPLY", lv, 2.08), 1.04)
    fill = w.m("SUBTRACT", 1.0, w.smooth(w.m("SUBTRACT", yy, ly), -0.03, 0.03))
    tot = w.m("MULTIPLY", w.m("MULTIPLY", dens, w.m("MULTIPLY", pw, 0.8)), w.m("ADD", w.m("MULTIPLY", fill, 0.94), 0.06))
    band = w.m("EXPONENT", w.m("MULTIPLY", w.m("POWER", w.m("DIVIDE", w.m("SUBTRACT", yy, ly), 0.035), 2.0), -1.0))
    tot = w.m("ADD", tot, w.m("MULTIPLY", band, w.m("MULTIPLY", men, w.m("ADD", 0.4, w.m("MULTIPLY", raysum, 1.0)))))
    inside = w.m("SUBTRACT", 1.0, w.smooth(r, 0.97, 1.0))
    col = w.ramp(w.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    w.additive(w.scalec(col, inside))
    sun = disc("Sunburst", RE, smat, z=-0.5)
    no_shadow(sun)
    return w, sun


def paladin_build():
    """The paladin's centrepiece in place of the glass orb: a warhammer standing in a sunburst; PAL keeps its materials and
    its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    PAL["sun"], sun = sunburst()
    PAL["light"] = {sun}
    before = set(bpy.data.objects)

    # the hammer: a silver double head with gilt faces, a sun boss on its collar, a spike above, a wrapped haft and a pommel
    S = RE / 0.76
    silver = metal("HammerSteel", "9aa2b0", 0.3, noise=0.08)
    gilt = metal("HammerGilt", "e0b860", 0.22, noise=0.08)
    haft_m = metal("Haft", "3a2618", 0.5, metallic=0.0, noise=0.12)
    grip = metal("HammerGrip", "5e2a1c", 0.7, metallic=0.0, noise=0.1)

    def block(bm, pts, depth, z, bevel):
        prism(bm, [(px_ * S, py_ * S) for px_, py_ in pts], depth * S, None, z)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel * S, segments=3, affect="EDGES", profile=0.5)

    head = [(-0.12, 0.33), (-0.1, 0.26), (0.1, 0.26), (0.12, 0.33), (0.34, 0.345), (0.34, 0.545), (0.12, 0.56), (0.1, 0.61), (-0.1, 0.61),
            (-0.12, 0.56), (-0.34, 0.545), (-0.34, 0.345)]
    mesh_obj("HammerHead", lambda bm: block(bm, head, 0.2, 0.1, 0.014), silver)
    for sg_ in (1, -1):
        face = [(sg_ * 0.33, 0.32), (sg_ * 0.42, 0.295), (sg_ * 0.42, 0.595), (sg_ * 0.33, 0.57)]
        mesh_obj(f"HammerFace{sg_}", lambda bm, f=face: block(bm, f, 0.24, 0.1, 0.012), gilt)
        for yy_ in (0.375, 0.515):
            ico(f"Rivet{sg_}{yy_}", 0.016 * S, gilt, loc=(sg_ * 0.29 * S, yy_ * S, 0.1 + 0.105 * S), sub=2)
        # gilt inlay running the length of each head, a scroll at its end
        for yy_ in (0.365, 0.525):
            tube(f"Inlay{sg_}{yy_}", [(sg_ * 0.13 * S, yy_ * S, 0.1 + 0.102 * S), (sg_ * 0.24 * S, (yy_ + (0.45 - yy_) * 0.12) * S, 0.1 + 0.102 * S),
                                      (sg_ * 0.3 * S, 0.45 * S, 0.1 + 0.102 * S)], gilt, bevel=0.007 * S, res=12)
    mesh_obj("Collar", lambda bm: block(bm, [(-0.115, 0.26), (0.115, 0.26), (0.115, 0.61), (-0.115, 0.61)], 0.215, 0.1, 0.01), gilt)
    cone("Spike", 0.05 * S, 0.0, 0.14 * S, gilt, segs=4, loc=(0, 0.6 * S, 0.1), direction=(0, 1, 0), smooth=False)
    torus("BossRing", 0.07 * S, 0.012 * S, gilt, segs=64, rsegs=10, loc=(0, 0.435 * S, 0.1 + 0.11 * S))
    for i in range(8):
        a = math.pi / 2 + 2 * math.pi * i / 8
        d = (math.cos(a), math.sin(a), 0)
        cone(f"BossRay{i}", 0.012 * S, 0.0, 0.045 * S, gilt, segs=4, loc=(0.08 * S * d[0], 0.435 * S + 0.08 * S * d[1], 0.1 + 0.11 * S), direction=d, smooth=False)
    tube("Haft", [(0, -0.62 * S, 0.1), (0, 0.27 * S, 0.1)], haft_m, bevel=0.034 * S, res=2)
    tube("Grip", [(0, -0.56 * S, 0.1), (0, -0.2 * S, 0.1)], grip, bevel=0.04 * S, res=2)
    for i in range(9):
        torus(f"GripWrap{i}", 0.04 * S, 0.007 * S, grip, segs=32, rsegs=6, loc=(0, (-0.54 + 0.04 * i) * S, 0.1), rot=(math.radians(90 - 14), 0, 0))
    for yy_ in (-0.58, -0.19, 0.1, 0.24):
        torus(f"Band{yy_}", 0.04 * S, 0.011 * S, gilt, segs=40, rsegs=8, loc=(0, yy_ * S, 0.1), rot=(math.radians(90), 0, 0))
    ico("Pommel", 0.055 * S, gilt, loc=(0, -0.65 * S, 0.1), sub=3)
    cone("PommelTip", 0.025 * S, 0.0, 0.06 * S, gilt, segs=8, loc=(0, -0.69 * S, 0.1), direction=(0, -1, 0))
    PAL["hammer"] = set(bpy.data.objects) - before

    # the core: the boss's sun stone, lit in the tree's light while the cooldown is ready, and the glory round the head
    cmat, cg = material("SunStone", blended=False)
    lw_ = cg.node("ShaderNodeLayerWeight")
    cb = cg.value("star", 0.3)
    face_ = cg.m("POWER", lw_.outputs["Facing"], 0.8)
    cc = cg.ramp(cg.m("MINIMUM", cg.m("MULTIPLY", cg.m("ADD", cg.m("MULTIPLY", cg.m("SUBTRACT", 1.0, face_), 0.6), 0.3), cb), 1.0),
                 [(0.0, "1a1408"), (0.3, "6a5020"), (0.55, LIGHT), (0.85, tint(LIGHT, 0.7)), (1.0, "ffffff")])
    cg.emissive(cc, cg.m("ADD", 1.0, cg.m("MULTIPLY", cg.m("MAXIMUM", cg.m("SUBTRACT", cb, 0.8), 0.0), 2.0)))
    PAL["stone"] = cg
    stone = ico("SunStone", 0.052 * S, cmat, loc=(0, 0.435 * S, 0.1 + 0.115 * S), sub=3)
    stone.scale = (1.0, 1.0, 0.55)
    gmat, gl = material("Glory")
    Pg_ = gl.node("ShaderNodeTexCoord").outputs["Object"]
    gx, gy, _ = gl.sep(Pg_)
    ga = gl.value("amt", 0.0)
    gt = gl.value("time", 0.0)
    rel = gl.v("SUBTRACT", Pg_, (0, 0.435 * S, 0))
    rg_ = gl.v("LENGTH", rel)
    gth = gl.m("ARCTAN2", gl.sep(rel)[1], gl.sep(rel)[0])
    spokes = gl.m("POWER", gl.m("ADD", 0.5, gl.m("MULTIPLY", gl.m("COSINE", gl.m("ADD", gl.m("MULTIPLY", gth, 8.0), gl.m("MULTIPLY", gt, 0.6))), 0.5)), 16.0)
    # held tight round the stone and faint over the steel, so the additive glory never washes out the head it sits on
    glow = gl.m("ADD", gl.m("MULTIPLY", gl.m("EXPONENT", gl.m("MULTIPLY", gl.m("MULTIPLY", rg_, rg_), -200.0 / (S * S))), 0.55),
                gl.m("MULTIPLY", spokes, gl.m("MULTIPLY", gl.m("EXPONENT", gl.m("MULTIPLY", rg_, -10.0 / S)), 0.35)))
    gl.additive(gl.scalec(gl.rgb(tint(LIGHT, 0.35)), gl.m("MULTIPLY", glow, ga)))
    PAL["glory"] = gl
    glory = plane("Glory", 2.6 * RE, gmat, 0.45)
    no_shadow(glory)
    PAL["core"] = {stone, glory}

    # Divine Favor: a crown of rays round the sunburst's rim, clear of the hammer, pulsing while the favour waits to be spent
    def favor(g, x, y, r, th, t):
        rays_ = g.m("POWER", g.m("ADD", 0.5, g.m("MULTIPLY", g.m("COSINE", g.m("ADD", g.m("MULTIPLY", th, 16.0), g.m("MULTIPLY", t, 1.2))), 0.5)), 10.0)
        span = g.m("MULTIPLY", g.smooth(r, 0.66, 0.8), g.m("SUBTRACT", 1.0, g.smooth(r, 0.9, 0.99)))
        pulse = g.m("ADD", 0.7, g.m("MULTIPLY", g.m("SINE", g.m("MULTIPLY", t, 2 * math.pi / args.seconds)), 0.3))
        halo = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", r, 0.86), 0.05), 2.0), -1.0))
        v = g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", rays_, span), g.m("MULTIPLY", halo, 0.7)), pulse)
        return g.scalec(g.mixc(g.m("MINIMUM", v, 1.0), g.rgb("d89a20"), g.rgb("fff4c8")), v)

    # Infusion of Light: motes of holy light rising through the sunburst, with no column over the hammer's haft
    def infusion(g, x, y, r, th, t):
        vo = g.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="F1")
        g.L.new(g.xyz(g.m("MULTIPLY", x, 1.0), g.m("SUBTRACT", y, g.m("MULTIPLY", t, 0.55)), 0.0), vo.inputs["Vector"])
        g.feed(vo.inputs["W"], g.m("MULTIPLY", t, 0.6))
        vo.inputs["Scale"].default_value = 5.0
        spark = g.m("POWER", g.m("SUBTRACT", 1.0, g.smooth(vo.outputs["Distance"], 0.0, 0.32)), 3.0)
        inside_ = g.m("SUBTRACT", 1.0, g.smooth(r, 0.85, 0.97))
        v = g.m("MULTIPLY", g.m("MULTIPLY", spark, 2.4), inside_)
        return g.scalec(g.mixc(g.m("MINIMUM", v, 1.0), g.rgb("ffd860"), g.rgb("ffffff")), v)

    # Shieldsworn: a ward of steel-blue panes round the hammer, brightest at its edge
    def shieldsworn(g, x, y, r, th, t):
        hexes = g.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
        g.L.new(g.xyz(x, y, 0.0), hexes.inputs["Vector"])
        hexes.inputs["Scale"].default_value = 4.0
        hexes.inputs["Randomness"].default_value = 0.7
        lines = g.m("SUBTRACT", 1.0, g.smooth(hexes.outputs["Distance"], 0.0, 0.05))
        wave_ = g.m("ADD", 0.55, g.m("MULTIPLY", g.m("SINE", g.m("SUBTRACT", g.m("MULTIPLY", r, 9.0), g.m("MULTIPLY", t, 2 * math.pi / args.seconds))), 0.45))
        ring_ = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", r, 0.9), 0.05), 2.0), -1.0))
        inside_ = g.m("SUBTRACT", 1.0, g.smooth(r, 0.97, 1.0))
        v = g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", g.m("MULTIPLY", lines, wave_), g.m("MULTIPLY", g.smooth(r, 0.3, 0.95), 0.8)), g.m("MULTIPLY", ring_, 1.1)), inside_)
        return g.scalec(g.mixc(g.m("MINIMUM", v, 1.0), g.rgb("3a6aa8"), g.rgb("e6f2ff")), v)

    # Reckoning: lightning crackling round the rim, a band of it per stored attack
    def reckoning(g, x, y, r, th, t):
        arcv = g.xyz(g.m("MULTIPLY", g.m("COSINE", th), 3.0), g.m("MULTIPLY", g.m("SINE", th), 3.0), g.m("MULTIPLY", r, 4.0))
        an = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
        g.L.new(arcv, an.inputs["Vector"])
        g.feed(an.inputs["W"], g.m("MULTIPLY", t, 1.8))
        an.inputs["Scale"].default_value = 1.6
        an.inputs["Detail"].default_value = 3.0
        an.inputs["Distortion"].default_value = 0.6
        ridge = g.m("SUBTRACT", 1.0, g.m("ABSOLUTE", g.m("SUBTRACT", g.m("MULTIPLY", an.outputs["Fac"], 2.0), 1.0)))
        gate_ = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
        g.L.new(g.xyz(g.m("COSINE", th), g.m("SINE", th), 0.0), gate_.inputs["Vector"])
        g.feed(gate_.inputs["W"], g.m("MULTIPLY", t, 1.2))
        gate_.inputs["Scale"].default_value = 1.8
        on = g.smooth(gate_.outputs["Fac"], 0.45, 0.6)
        bolt = g.m("MULTIPLY", g.smooth(ridge, 0.955, 0.995), on)
        glow_ = g.m("MULTIPLY", g.m("MULTIPLY", g.smooth(ridge, 0.75, 0.97), on), 0.15)
        v = g.m("ADD", g.m("MULTIPLY", bolt, 2.4), glow_)
        return g.scalec(g.mixc(g.m("MINIMUM", g.m("MULTIPLY", bolt, 1.2), 1.0), g.rgb("ffb040"), g.rgb("fffaf0")), v)

    PAL["procs"] = {}
    for key, fn in (("favor", favor), ("infusion", infusion), ("shieldsworn", shieldsworn), ("reckoning", reckoning)):
        PAL["procs"][key] = proc_plane("Proc" + key, 2.1 * RE, fn)
    for o, *_ in MOTES:
        o.scale = (1.0, 1.0, 1.0)


def paladin_apply(s):
    w = PAL["sun"]
    for k in ("level", "power", "phase", "men"):
        w.values[k].outputs[0].default_value = s[k]
    w.values["time"].outputs[0].default_value = s["t"]
    PAL["stone"].values["star"].outputs[0].default_value = s["star"]
    PAL["glory"].values["amt"].outputs[0].default_value = max(0.0, (s["star"] - 0.6)) * 0.9 + 0.6 * s["flash"]
    PAL["glory"].values["time"].outputs[0].default_value = s["t"]
    for key, (ob, g) in PAL["procs"].items():
        amt = s.get(key, 0.0)
        g.values["amt"].outputs[0].default_value = amt
        g.values["time"].outputs[0].default_value = s["t"]
        ob.hide_render = amt < 0.02


if KLASS == "paladin":
    paladin_build()
# ----------------------------------------------------------------------------------------------- the priest's halo
PRI = {}


def priest_build():
    """The priest's centrepiece in place of the glass orb: a silver eight-point star in a gilt halo, standing in the tree's
    sunburst; PRI keeps its materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    PRI["sun"], sun = sunburst()
    PRI["light"] = {sun}
    before = set(bpy.data.objects)

    # the star: four long points on the axes and four short ones between, each ridged down its middle so its two facets
    # catch the softboxes apart, over a gilt rim; a halo ring and its beads behind the points, a gilt boss at the heart
    S = RE
    silver = metal("HaloSilver", "dfe5ee", 0.34, noise=0.06)
    gilt = metal("HaloGilt", "e0b860", 0.22, noise=0.08)
    dark = metal("HaloShade", "2a2e38", 0.45, noise=0.08)
    Z = 0.1

    def points(long_, short, valley, k=0.0):
        pts = []
        for i in range(16):
            a = math.pi / 2 - 2 * math.pi * i / 16
            r_ = (long_ if i % 4 == 0 else short) if i % 2 == 0 else valley
            pts.append((math.cos(a) * (r_ + k), math.sin(a) * (r_ + k)))
        return pts

    def faceted(bm, pts, h, z):
        apex = bm.verts.new((0, 0, z + h))
        rim_ = [bm.verts.new((x_ * S, y_ * S, z)) for x_, y_ in pts]
        floor = [bm.verts.new((x_ * S, y_ * S, z - 0.02 * S)) for x_, y_ in pts]
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((apex, rim_[j], rim_[i]))
            bm.faces.new((rim_[i], rim_[j], floor[j], floor[i]))
        bm.faces.new(list(reversed(floor)))

    LONG, SHORT, VALLEY = 0.86, 0.56, 0.13
    mesh_obj("StarRim", lambda bm: faceted(bm, points(LONG, SHORT, VALLEY, 0.035), 0.05 * S, Z - 0.012 * S), gilt, smooth=False)
    mesh_obj("Star", lambda bm: faceted(bm, points(LONG, SHORT, VALLEY), 0.16 * S, Z), silver, smooth=False)
    torus("HaloRing", 0.6 * S, 0.03 * S, gilt, segs=160, rsegs=14, loc=(0, 0, Z - 0.02 * S))
    torus("HaloInner", 0.54 * S, 0.011 * S, gilt, segs=160, rsegs=8, loc=(0, 0, Z - 0.02 * S))
    for i in range(8):
        a = math.pi / 8 + 2 * math.pi * i / 8
        ico(f"HaloBead{i}", 0.026 * S, gilt, loc=(0.6 * S * math.cos(a), 0.6 * S * math.sin(a), Z + 0.01 * S), sub=2)
    for i in range(16):
        # thin gilt rays out from the ring between the points, leaving the light inside the ring clear
        a = math.pi / 16 + 2 * math.pi * i / 16
        d = (math.cos(a), math.sin(a), 0)
        cone(f"HaloRay{i}", 0.012 * S, 0.0, (0.2 if i % 2 else 0.13) * S, gilt, segs=4, loc=(0.62 * S * d[0], 0.62 * S * d[1], Z - 0.03 * S),
             direction=d, smooth=False)
    torus("BossRing", 0.11 * S, 0.018 * S, gilt, segs=80, rsegs=10, loc=(0, 0, Z + 0.15 * S))
    disc("BossWell", 0.1 * S, dark, segs=64, z=Z + 0.145 * S)
    PRI["halo"] = set(bpy.data.objects) - before

    # the core: the boss's jewel, lit in the tree's light while the cooldown is ready, and the glory round the star's heart
    cmat, cg = material("HaloJewel", blended=False)
    lw_ = cg.node("ShaderNodeLayerWeight")
    cb = cg.value("star", 0.3)
    face_ = cg.m("POWER", lw_.outputs["Facing"], 0.8)
    cc = cg.ramp(cg.m("MINIMUM", cg.m("MULTIPLY", cg.m("ADD", cg.m("MULTIPLY", cg.m("SUBTRACT", 1.0, face_), 0.6), 0.3), cb), 1.0),
                 [(0.0, "0e1018"), (0.3, "40485e"), (0.55, LIGHT), (0.85, tint(LIGHT, 0.7)), (1.0, "ffffff")])
    cg.emissive(cc, cg.m("ADD", 1.0, cg.m("MULTIPLY", cg.m("MAXIMUM", cg.m("SUBTRACT", cb, 0.8), 0.0), 2.0)))
    PRI["jewel"] = cg
    jewel = ico("HaloJewel", 0.085 * S, cmat, loc=(0, 0, Z + 0.17 * S), sub=3)
    jewel.scale = (1.0, 1.0, 0.55)
    gmat, gl = material("HaloGlory")
    Pg_ = gl.node("ShaderNodeTexCoord").outputs["Object"]
    gx, gy, _ = gl.sep(Pg_)
    ga = gl.value("amt", 0.0)
    gt = gl.value("time", 0.0)
    rg_ = gl.v("LENGTH", Pg_)
    gth = gl.m("ARCTAN2", gy, gx)
    spokes = gl.m("POWER", gl.m("ADD", 0.5, gl.m("MULTIPLY", gl.m("COSINE", gl.m("ADD", gl.m("MULTIPLY", gth, 8.0), gl.m("MULTIPLY", gt, 0.6))), 0.5)), 16.0)
    # held tight round the jewel and faint along the points, so the additive glory never washes out the silver it sits on
    glow = gl.m("ADD", gl.m("MULTIPLY", gl.m("EXPONENT", gl.m("MULTIPLY", gl.m("MULTIPLY", rg_, rg_), -90.0 / (S * S))), 0.6),
                gl.m("MULTIPLY", spokes, gl.m("MULTIPLY", gl.m("EXPONENT", gl.m("MULTIPLY", rg_, -6.0 / S)), 0.35)))
    gl.additive(gl.scalec(gl.rgb(tint(LIGHT, 0.35)), gl.m("MULTIPLY", glow, ga)))
    PRI["glory"] = gl
    glory = plane("HaloGlory", 2.6 * RE, gmat, 0.45)
    no_shadow(glory)
    PRI["core"] = {jewel, glory}

    # Inner Focus waiting: rings of pale light drawing in toward the star's heart, a steady glow inside the halo ring
    def focus(g, x, y, r, th, t):
        rings = g.m("POWER", g.m("ADD", 0.5, g.m("MULTIPLY", g.m("COSINE", g.m("ADD", g.m("MULTIPLY", r, 26.0), g.m("MULTIPLY", t, 2 * math.pi / args.seconds * 2))), 0.5)), 6.0)
        span = g.m("MULTIPLY", g.smooth(r, 0.08, 0.2), g.m("SUBTRACT", 1.0, g.smooth(r, 0.5, 0.62)))
        heart = g.m("EXPONENT", g.m("MULTIPLY", g.m("MULTIPLY", r, r), -14.0))
        pulse = g.m("ADD", 0.75, g.m("MULTIPLY", g.m("SINE", g.m("MULTIPLY", t, 2 * math.pi / args.seconds)), 0.25))
        v = g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", rings, g.m("MULTIPLY", span, 0.9)), g.m("MULTIPLY", heart, 0.8)), pulse)
        return g.scalec(g.mixc(g.m("MINIMUM", v, 1.0), g.rgb("ffd870"), g.rgb("fffbea")), v)

    # Holy Purpose: eight shafts of gold between the points, running outward from the halo ring to the rim
    def purpose(g, x, y, r, th, t):
        shafts = g.m("POWER", g.m("ADD", 0.5, g.m("MULTIPLY", g.m("COSINE", g.m("MULTIPLY", g.m("ADD", th, math.pi / 8), 8.0)), 0.5)), 16.0)
        run = g.m("POWER", g.m("ADD", 0.5, g.m("MULTIPLY", g.m("COSINE", g.m("SUBTRACT", g.m("MULTIPLY", r, 14.0), g.m("MULTIPLY", t, 2 * math.pi / args.seconds * 2))), 0.5)), 2.0)
        span = g.m("MULTIPLY", g.smooth(r, 0.45, 0.6), g.m("SUBTRACT", 1.0, g.smooth(r, 0.88, 0.98)))
        halo_ = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", r, 0.6), 0.06), 2.0), -1.0))
        v = g.m("ADD", g.m("MULTIPLY", g.m("MULTIPLY", shafts, g.m("ADD", 0.7, g.m("MULTIPLY", run, 0.8))), g.m("MULTIPLY", span, 1.4)), g.m("MULTIPLY", halo_, 0.5))
        return g.scalec(g.mixc(g.m("MINIMUM", v, 1.0), g.rgb("e8a020"), g.rgb("fff2c0")), v)

    PRI["procs"] = {}
    for key, fn in (("focus", focus), ("purpose", purpose)):
        PRI["procs"][key] = proc_plane("Proc" + key, 2.1 * RE, fn)
    for o, *_ in MOTES:
        o.scale = (1.0, 1.0, 1.0)


def priest_apply(s):
    w = PRI["sun"]
    for k in ("level", "power", "phase", "men"):
        w.values[k].outputs[0].default_value = s[k]
    w.values["time"].outputs[0].default_value = s["t"]
    PRI["jewel"].values["star"].outputs[0].default_value = s["star"]
    PRI["glory"].values["amt"].outputs[0].default_value = max(0.0, (s["star"] - 0.6)) * 0.9 + 0.6 * s["flash"]
    PRI["glory"].values["time"].outputs[0].default_value = s["t"]
    for key, (ob, g) in PRI["procs"].items():
        amt = s.get(key, 0.0)
        g.values["amt"].outputs[0].default_value = amt
        g.values["time"].outputs[0].default_value = s["t"]
        ob.hide_render = amt < 0.02


if KLASS == "priest":
    priest_build()


# ----------------------------------------------------------------------------------------------- the shaman's storm totem
SHAM = {}


def shaman_build():
    """The shaman's centrepiece in place of the glass orb: a carved thunderbird totem standing in the tree's storm; SHAM keeps its
    materials and its objects by in-game layer."""
    for o in [energy, glass, star, *orbits] + [o for trail in BOLTS for o in trail]:
        o.hide_render = True
    # the storm behind the totem: billowing cloud lit from within and forks of lightning flickering through it, or on
    # Restoration a tide of rolling swells and caustic light; it fills from the bottom as the cooldown returns
    tide = args.school == "restoration"
    smat, w = material("Storm")
    Ps = w.node("ShaderNodeTexCoord").outputs["Object"]
    x, y, _ = w.sep(Ps)
    lv = w.value("level", 1.0)
    pw = w.value("power", 0.6)
    ph = w.value("phase", 0.0)
    men = w.value("men", 0.0)
    tm = w.value("time", 0.0)
    r = w.m("DIVIDE", w.v("LENGTH", Ps), RE)
    cloud = w.node("ShaderNodeTexNoise", noise_dimensions="4D")
    w.L.new(w.xyz(w.m("MULTIPLY", x, 2.0), w.m("SUBTRACT", w.m("MULTIPLY", y, 2.0), w.m("MULTIPLY", ph, 5.0)), w.m("MULTIPLY", r, 0.8)), cloud.inputs["Vector"])
    w.feed(cloud.inputs["W"], w.m("MULTIPLY", tm, 0.35))
    cloud.inputs["Scale"].default_value = 1.6
    cloud.inputs["Detail"].default_value = 5.0
    cloud.inputs["Roughness"].default_value = 0.55
    billow = w.smooth(cloud.outputs["Fac"], 0.3, 0.85)
    if tide:
        # swells rolling upward, bent by the cloud noise, and caustic light dancing where they cross
        sw = w.m("SINE", w.m("SUBTRACT", w.m("ADD", w.m("MULTIPLY", y, 9.0), w.m("MULTIPLY", cloud.outputs["Fac"], 5.0)), w.m("MULTIPLY", tm, 2 * math.pi / args.seconds)))
        swell = w.m("POWER", w.m("ADD", 0.5, w.m("MULTIPLY", sw, 0.5)), 3.0)
        ca = w.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="DISTANCE_TO_EDGE")
        warp = w.m("MULTIPLY", w.m("SUBTRACT", cloud.outputs["Fac"], 0.5), 0.5)
        w.L.new(w.xyz(w.m("MULTIPLY", w.m("ADD", x, warp), 1.6), w.m("MULTIPLY", w.m("SUBTRACT", y, warp), 1.6), 0.0), ca.inputs["Vector"])
        w.feed(ca.inputs["W"], w.m("MULTIPLY", tm, 0.6))
        ca.inputs["Scale"].default_value = 2.0
        caustic = w.m("MULTIPLY", w.m("SUBTRACT", 1.0, w.smooth(ca.outputs["Distance"], 0.0, 0.035)), w.smooth(cloud.outputs["Fac"], 0.4, 0.7))
        bright = w.m("ADD", w.m("MULTIPLY", swell, 0.85), w.m("MULTIPLY", caustic, 0.45))
    else:
        # forks: a ridged noise turned into thin bright lines, gated so a few flicker at a time
        an = w.node("ShaderNodeTexNoise", noise_dimensions="4D")
        w.L.new(w.xyz(w.m("MULTIPLY", x, 1.6), w.m("MULTIPLY", y, 1.1), 0.0), an.inputs["Vector"])
        w.feed(an.inputs["W"], w.m("MULTIPLY", tm, 1.1))
        an.inputs["Scale"].default_value = 1.5
        an.inputs["Detail"].default_value = 4.0
        an.inputs["Distortion"].default_value = 0.5
        ridge = w.m("SUBTRACT", 1.0, w.m("ABSOLUTE", w.m("SUBTRACT", w.m("MULTIPLY", an.outputs["Fac"], 2.0), 1.0)))
        gate = w.node("ShaderNodeTexNoise", noise_dimensions="4D")
        w.L.new(w.xyz(w.m("MULTIPLY", x, 0.8), w.m("MULTIPLY", y, 0.8), 0.0), gate.inputs["Vector"])
        w.feed(gate.inputs["W"], w.m("MULTIPLY", tm, 1.6))
        gate.inputs["Scale"].default_value = 1.2
        on = w.smooth(gate.outputs["Fac"], 0.48, 0.62)
        fork = w.m("MULTIPLY", w.smooth(ridge, 0.93, 0.99), on)
        bright = w.m("ADD", w.m("MULTIPLY", fork, 1.6), w.m("MULTIPLY", w.m("MULTIPLY", w.smooth(ridge, 0.7, 0.95), on), 0.25))
    heart = w.m("EXPONENT", w.m("MULTIPLY", w.m("MULTIPLY", r, r), -2.5))
    edge = w.m("MULTIPLY", w.m("EXPONENT", w.m("MULTIPLY", w.m("POWER", w.m("DIVIDE", w.m("SUBTRACT", r, 0.95), 0.05), 2.0), -1.0)), 0.5)
    dens = w.m("ADD", w.m("ADD", w.m("MULTIPLY", billow, w.m("ADD", 0.35, w.m("MULTIPLY", heart, 0.5))), bright), edge)
    wav = w.node("ShaderNodeTexNoise")
    w.L.new(w.xyz(w.m("MULTIPLY", x, 3.0), w.m("MULTIPLY", tm, 0.9), 0.0), wav.inputs["Vector"])
    wav.inputs["Scale"].default_value = 1.6
    yy = w.m("ADD", w.m("DIVIDE", y, RE), w.m("MULTIPLY", w.m("SUBTRACT", wav.outputs["Fac"], 0.5), 0.1))
    ly = w.m("SUBTRACT", w.m("MULTIPLY", lv, 2.08), 1.04)
    fill = w.m("SUBTRACT", 1.0, w.smooth(w.m("SUBTRACT", yy, ly), -0.03, 0.03))
    tot = w.m("MULTIPLY", w.m("MULTIPLY", dens, w.m("MULTIPLY", pw, 0.8)), w.m("ADD", w.m("MULTIPLY", fill, 0.94), 0.06))
    band = w.m("EXPONENT", w.m("MULTIPLY", w.m("POWER", w.m("DIVIDE", w.m("SUBTRACT", yy, ly), 0.035), 2.0), -1.0))
    tot = w.m("ADD", tot, w.m("MULTIPLY", band, w.m("MULTIPLY", men, w.m("ADD", 0.45, w.m("MULTIPLY", bright, 1.0)))))
    inside = w.m("SUBTRACT", 1.0, w.smooth(r, 0.97, 1.0))
    col = w.ramp(w.m("MINIMUM", tot, 1.0), list(zip((0.0, 0.1, 0.28, 0.5, 0.76, 1.0), R["ramp"])))
    w.additive(w.scalec(col, inside))
    SHAM["storm"] = w
    sky = disc("Storm", RE, smat, z=-0.5)
    no_shadow(sky)
    SHAM["light"] = {sky}

    # the totem: a carved cedar pole on a squat plinth, a grim face low on it with bone tusks, a gilt band set with the four
    # element stones, a thunderbird above with its wings spread and painted, its hooked beak and crest feathers at the top
    before = set(bpy.data.objects)
    S = RE
    def cedar(name, light, deep):
        mat = metal(name, light, 0.7, metallic=0.0, noise=0.12)
        nt = mat.node_tree
        b = nt.nodes["Principled BSDF"]
        wv = nt.nodes.new("ShaderNodeTexWave")
        wv.bands_direction = "X"
        wv.inputs["Scale"].default_value = 6.0
        wv.inputs["Distortion"].default_value = 3.0
        wv.inputs["Detail"].default_value = 3.0
        cr = nt.nodes.new("ShaderNodeValToRGB")
        cr.color_ramp.elements[0].color = srgb(deep)
        cr.color_ramp.elements[1].color = srgb(light)
        cr.color_ramp.elements[0].position = 0.2
        nt.links.new(wv.outputs["Fac"], cr.inputs["Fac"])
        nt.links.new(cr.outputs["Color"], b.inputs["Base Color"])
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.25
        nt.links.new(wv.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
        return mat

    wood = cedar("Cedar", "8a5532", "4a2a16")
    dark = cedar("DarkCedar", "4e2e18", "26140a")
    gilt = metal("TotemGilt", GILT, 0.26, noise=0.06)
    bone = metal("Bone", "e8dcc0", 0.45, metallic=0.0, noise=0.08)
    teal = metal("PaintTeal", "1f9e94", 0.55, metallic=0.0, noise=0.1)
    red = metal("PaintRed", "a02a18", 0.55, metallic=0.0, noise=0.1)
    sock = metal("Socket", "120a06", 0.9, metallic=0.0)

    def block(name, pts, depth, z, mat, bevel=0.012):
        def build(bm):
            prism(bm, [(px_ * S, py_ * S) for px_, py_ in pts], depth * S, None, z)
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel * S, segments=2, affect="EDGES", profile=0.5)
        return mesh_obj(name, build, mat)

    def box(x0, y0, x1, y1):
        return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]

    # the pole and plinth
    block("Plinth", [(-0.24, -0.86), (0.24, -0.86), (0.2, -0.7), (-0.2, -0.7)], 0.22, -0.05, dark, 0.016)
    block("Pole", box(-0.15, -0.72, 0.15, 0.5), 0.2, 0.0, wood, 0.03)
    for yy_ in (-0.7, -0.17, 0.12):
        block(f"Band{yy_}", box(-0.165, yy_ - 0.035, 0.165, yy_ + 0.035), 0.235, 0.0, gilt, 0.01)
    # the low face: brow, sunken eyes, a broad nose, a grim mouth with two tusks
    block("Brow", [(-0.17, -0.31), (0.17, -0.31), (0.13, -0.26), (-0.13, -0.26)], 0.08, 0.12, dark, 0.008)
    for sg in (-1, 1):
        o = mesh_obj(f"EyeSocket{sg}", lambda bm: bmesh.ops.create_circle(bm, cap_ends=True, segments=24, radius=0.045 * S), sock)
        o.location = (sg * 0.068 * S, -0.355 * S, 0.105)
        o.scale.y = 0.62
    block("Nose", [(-0.035, -0.37), (0.035, -0.37), (0.05, -0.47), (-0.05, -0.47)], 0.07, 0.12, wood, 0.01)
    block("Mouth", box(-0.1, -0.56, 0.1, -0.51), 0.06, 0.1, sock, 0.006)
    for sg in (-1, 1):
        cone(f"Tusk{sg}", 0.022 * S, 0.0, 0.11 * S, bone, segs=12, loc=(sg * 0.075 * S, -0.56 * S, 0.12), direction=(sg * 0.25, 1.0, 0.0))
    block("Chin", box(-0.11, -0.64, 0.11, -0.58), 0.05, 0.11, red, 0.008)
    # the element stones on the band under the bird: earth, fire, water and air
    for i, hexv in enumerate(("8cc152", "ff8a3d", "4aa8ff", "b79cff")):
        stone_m = metal(f"Stone{i}", hexv, 0.12, metallic=0.0, emit=(hexv, 0.6))
        o = ico(f"ElementStone{i}", 0.026 * S, stone_m, loc=((-0.105 + 0.07 * i) * S, -0.17 * S, 0.135), sub=2)
        o.scale.z = 0.6
    # the thunderbird: a painted breast, wings spread with feathered trailing edges, a front-facing head, beak and crest
    block("Breast", [(-0.15, -0.12), (0.15, -0.12), (0.17, 0.3), (-0.17, 0.3)], 0.08, 0.11, teal, 0.012)
    for k in range(3):
        yy_ = -0.04 + 0.11 * k
        block(f"Chevron{k}", [(-0.13, yy_), (0.0, yy_ - 0.05), (0.13, yy_), (0.13, yy_ + 0.03), (0.0, yy_ - 0.02), (-0.13, yy_ + 0.03)], 0.04, 0.155, red, 0.005)
    for sg in (-1, 1):
        # the arm of the wing rising to its tip, five carved feathers hanging from it, each tipped in paint
        arm = [(0.14, 0.47), (0.38, 0.52), (0.58, 0.565), (0.72, 0.585)]
        block(f"WingArm{sg}", strip([(sg * px_, py_) for px_, py_ in arm], [0.13, 0.1, 0.075, 0.04]), 0.1, 0.03, wood, 0.012)
        tube(f"WingEdge{sg}", [(sg * px_ * S, (py_ + 0.035) * S, 0.08) for px_, py_ in arm[:-1]] + [(sg * 0.72 * S, 0.6 * S, 0.08)], gilt,
             bevel=0.01 * S, res=12)
        for k in range(5):
            fx = 0.22 + 0.115 * k
            fy = 0.47 + (fx - 0.14) * 0.2
            ln_ = 0.24 - 0.028 * k
            dx_, dy_ = 0.3 + 0.08 * k, -1.0
            dl = math.hypot(dx_, dy_)
            dx_, dy_ = dx_ / dl, dy_ / dl
            path = [(fx + dx_ * ln_ * u, fy + dy_ * ln_ * u) for u in (0.0, 0.4, 0.8, 1.0)]
            z_ = -0.01 * k
            block(f"Feather{sg}{k}", strip([(sg * px_, py_) for px_, py_ in path], [0.075, 0.08, 0.05, 0.004]), 0.06, z_, dark if k % 2 else wood, 0.008)
            tip = [(fx + dx_ * ln_ * u, fy + dy_ * ln_ * u) for u in (0.62, 0.8, 0.97)]
            block(f"FeatherTip{sg}{k}", strip([(sg * px_, py_) for px_, py_ in tip], [0.06, 0.045, 0.006]), 0.02, z_ + 0.035, red if k % 2 else teal, 0.003)
            tube(f"FeatherVane{sg}{k}", [(sg * px_ * S, py_ * S, z_ + 0.033) for px_, py_ in path[:3]], dark, bevel=0.004 * S, res=4)
    block("Head", [(-0.15, 0.48), (0.15, 0.48), (0.16, 0.66), (0.08, 0.76), (-0.08, 0.76), (-0.16, 0.66)], 0.14, 0.06, wood, 0.02)
    for sg in (-1, 1):
        o = mesh_obj(f"BirdEye{sg}", lambda bm: bmesh.ops.create_circle(bm, cap_ends=True, segments=24, radius=0.04 * S), bone)
        o.location = (sg * 0.075 * S, 0.65 * S, 0.135)
        p_ = mesh_obj(f"BirdPupil{sg}", lambda bm: bmesh.ops.create_circle(bm, cap_ends=True, segments=16, radius=0.022 * S), sock)
        p_.location = (sg * 0.075 * S, 0.65 * S, 0.14)
    block("Beak", [(-0.07, 0.6), (0.07, 0.6), (0.0, 0.43)], 0.08, 0.15, gilt, 0.008)
    for k, (cx, ang) in enumerate(((-0.08, 18.0), (0.0, 0.0), (0.08, -18.0))):
        cone(f"Crest{k}", 0.035 * S, 0.0, 0.17 * S, red if k != 1 else teal, segs=4, loc=(cx * S, 0.74 * S, 0.05),
             direction=(math.sin(math.radians(-ang)), math.cos(math.radians(ang)), 0.0), smooth=False)
    SHAM["totem"] = set(bpy.data.objects) - before

    # ready: the totem's eyes and the element stones burn in the tree's light and lightning arcs from each wing tip to the beak
    cmat, cg = material("TotemSpirit")
    Pc = cg.node("ShaderNodeTexCoord").outputs["Object"]
    cx_, cy_, _ = cg.sep(Pc)
    ca = cg.value("amt", 0.0)
    ct = cg.value("time", 0.0)

    def spot(px_, py_, k):
        d2 = cg.m("ADD", cg.m("POWER", cg.m("SUBTRACT", cx_, px_ * S), 2.0), cg.m("POWER", cg.m("SUBTRACT", cy_, py_ * S), 2.0))
        return cg.m("EXPONENT", cg.m("MULTIPLY", d2, -k / (S * S)))

    eyes = cg.m("ADD", cg.m("ADD", spot(-0.068, -0.355, 900.0), spot(0.068, -0.355, 900.0)), cg.m("ADD", spot(-0.075, 0.65, 900.0), spot(0.075, 0.65, 900.0)))
    halo = cg.m("ADD", cg.m("ADD", spot(-0.068, -0.355, 90.0), spot(0.068, -0.355, 90.0)), cg.m("ADD", spot(-0.075, 0.65, 90.0), spot(0.075, 0.65, 90.0)))
    band_ = cg.m("MULTIPLY", cg.m("EXPONENT", cg.m("MULTIPLY", cg.m("POWER", cg.m("DIVIDE", cg.m("ADD", cy_, 0.17 * S), 0.02 * S), 2.0), -1.0)),
                 cg.m("SUBTRACT", 1.0, cg.smooth(cg.m("ABSOLUTE", cx_), 0.13 * S, 0.17 * S)))

    def arc(sg):
        # the arc between the wing tip and the beak, as a parabola bowed upward, its distance jittered by noise so it crackles
        u = cg.m("DIVIDE", cg.m("MULTIPLY", cx_, sg), 0.74 * S)
        base_y = cg.m("ADD", cg.m("MULTIPLY", u, 0.12 * S), cg.m("MULTIPLY", cg.m("MULTIPLY", u, cg.m("SUBTRACT", 1.0, u)), 0.45 * S))
        base_y = cg.m("ADD", base_y, 0.48 * S)
        jn = cg.node("ShaderNodeTexNoise", noise_dimensions="2D")
        cg.L.new(cg.xyz(cg.m("ADD", cg.m("MULTIPLY", cx_, 9.0), cg.m("MULTIPLY", ct, 7.0 * sg)), 0.0, 0.0), jn.inputs["Vector"])
        jn.inputs["Scale"].default_value = 1.0
        jn.inputs["Detail"].default_value = 3.0
        off = cg.m("MULTIPLY", cg.m("SUBTRACT", jn.outputs["Fac"], 0.5), 0.16 * S)
        d = cg.m("ABSOLUTE", cg.m("SUBTRACT", cy_, cg.m("ADD", base_y, off)))
        span = cg.m("MULTIPLY", cg.smooth(u, 0.08, 0.2), cg.m("SUBTRACT", 1.0, cg.smooth(u, 0.92, 1.0)))
        line = cg.m("ADD", cg.m("EXPONENT", cg.m("MULTIPLY", cg.m("MULTIPLY", d, d), -6000.0 / (S * S))),
                    cg.m("MULTIPLY", cg.m("EXPONENT", cg.m("MULTIPLY", cg.m("MULTIPLY", d, d), -400.0 / (S * S))), 0.25))
        # the arc flickers: on for most of a beat, off for a little, the two wings out of step
        beat = cg.smooth(cg.m("SINE", cg.m("ADD", cg.m("MULTIPLY", ct, 2 * math.pi * 2 / args.seconds), 1.3 * (sg + 1))), -0.6, -0.2)
        return cg.m("MULTIPLY", cg.m("MULTIPLY", line, span), beat)

    glow = cg.m("ADD", cg.m("ADD", cg.m("MULTIPLY", eyes, 1.6), cg.m("MULTIPLY", halo, 0.3)), cg.m("ADD", cg.m("MULTIPLY", band_, 0.12), cg.m("ADD", arc(1), arc(-1))))
    cg.additive(cg.scalec(cg.ramp(cg.m("MINIMUM", cg.m("MULTIPLY", glow, ca), 1.0), [(0.0, "000000"), (0.35, LIGHT), (0.8, tint(LIGHT, 0.6)), (1.0, "ffffff")]), 1.0), 1.0)
    SHAM["spirit"] = cg
    sp = plane("TotemSpirit", 2.9 * RE, cmat, 0.3)
    no_shadow(sp)
    SHAM["core"] = {sp}

    # Clearcasting: static sparks crackling up through the storm round the totem
    def static(g, x, y, r, th, t):
        vo = g.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="F1")
        g.L.new(g.xyz(x, g.m("SUBTRACT", y, g.m("MULTIPLY", t, 0.7)), 0.0), vo.inputs["Vector"])
        g.feed(vo.inputs["W"], g.m("MULTIPLY", t, 1.5))
        vo.inputs["Scale"].default_value = 7.0
        spark = g.m("POWER", g.m("SUBTRACT", 1.0, g.smooth(vo.outputs["Distance"], 0.0, 0.32)), 3.0)
        ri = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
        g.L.new(g.xyz(g.m("MULTIPLY", x, 3.0), g.m("MULTIPLY", y, 3.0), 0.0), ri.inputs["Vector"])
        g.feed(ri.inputs["W"], g.m("MULTIPLY", t, 2.2))
        ri.inputs["Scale"].default_value = 1.4
        ri.inputs["Detail"].default_value = 3.0
        ridge = g.m("SUBTRACT", 1.0, g.m("ABSOLUTE", g.m("SUBTRACT", g.m("MULTIPLY", ri.outputs["Fac"], 2.0), 1.0)))
        gt = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
        g.L.new(g.xyz(x, y, 0.0), gt.inputs["Vector"])
        g.feed(gt.inputs["W"], g.m("MULTIPLY", t, 1.4))
        gt.inputs["Scale"].default_value = 2.5
        crack = g.m("MULTIPLY", g.m("MULTIPLY", g.smooth(ridge, 0.96, 0.995), g.smooth(r, 0.25, 0.5)), g.smooth(gt.outputs["Fac"], 0.55, 0.65))
        inside_ = g.m("SUBTRACT", 1.0, g.smooth(r, 0.85, 0.97))
        v = g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", spark, 2.6), g.m("MULTIPLY", crack, 1.2)), inside_)
        return g.scalec(g.mixc(g.m("MINIMUM", v, 1.0), g.rgb("4aa8ff"), g.rgb("f0fbff")), v)

    # Water Shield: a globe of water for each charge, bobbing in its place beside or below the totem, a bright rim and a
    # caustic swirl inside
    GLOBES = ((-0.56, -0.42), (0.56, -0.42), (0.0, -0.8))

    def globe(n):
        gx_, gy_ = GLOBES[n]

        def build(g, x, y, r, th, t):
            bob = g.m("MULTIPLY", g.m("SINE", g.m("ADD", g.m("MULTIPLY", t, 2 * math.pi / args.seconds), n * 2.1)), 0.025 * RE)
            dx = g.m("SUBTRACT", x, gx_ * RE)
            dy = g.m("SUBTRACT", y, g.m("ADD", gy_ * RE, bob))
            d = g.m("DIVIDE", g.m("SQRT", g.m("ADD", g.m("MULTIPLY", dx, dx), g.m("MULTIPLY", dy, dy))), 0.15 * RE)
            rim_ = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", d, 0.92), 0.12), 2.0), -1.0))
            body = g.m("MULTIPLY", g.m("SUBTRACT", 1.0, g.smooth(d, 0.85, 1.0)), 0.35)
            sw = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
            g.L.new(g.xyz(g.m("MULTIPLY", dx, 14.0), g.m("MULTIPLY", dy, 14.0), 0.0), sw.inputs["Vector"])
            g.feed(sw.inputs["W"], g.m("MULTIPLY", t, 1.3))
            sw.inputs["Scale"].default_value = 1.2
            swirl = g.m("MULTIPLY", g.smooth(sw.outputs["Fac"], 0.55, 0.75), g.m("SUBTRACT", 1.0, g.smooth(d, 0.6, 0.9)))
            shine = g.m("EXPONENT", g.m("MULTIPLY", g.m("ADD", g.m("POWER", g.m("ADD", g.m("DIVIDE", dx, 0.15 * RE), 0.35), 2.0),
                                                            g.m("POWER", g.m("SUBTRACT", g.m("DIVIDE", dy, 0.15 * RE), 0.4), 2.0)), -40.0))
            a_ = g.m("ADD", g.m("MULTIPLY", t, 2 * math.pi / args.seconds), n * 2.1)
            ddx = g.m("SUBTRACT", g.m("DIVIDE", dx, 0.15 * RE), g.m("MULTIPLY", g.m("COSINE", a_), 1.3))
            ddy = g.m("SUBTRACT", g.m("DIVIDE", dy, 0.15 * RE), g.m("MULTIPLY", g.m("SINE", a_), 0.5))
            drop = g.m("EXPONENT", g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", ddx, ddx), g.m("MULTIPLY", ddy, ddy)), -60.0))
            v = g.m("ADD", g.m("ADD", g.m("MULTIPLY", rim_, 1.6), g.m("MULTIPLY", body, 1.5)),
                    g.m("ADD", g.m("ADD", g.m("MULTIPLY", swirl, 1.2), g.m("MULTIPLY", shine, 2.0)), g.m("MULTIPLY", drop, 1.4)))
            return g.scalec(g.mixc(g.m("MINIMUM", g.m("ADD", g.m("MULTIPLY", shine, 1.5), g.m("MULTIPLY", swirl, 0.5)), 1.0), g.rgb("3aa0ff"), g.rgb("e8fbff")), v)
        return build

    # Maelstrom Weapon: wind and lightning whirling round the rim; orbs.py masks it to the vessel's rim and the game lights a
    # fifth of it per stack
    def maelstrom(g, x, y, r, th, t):
        u = g.m("FRACT", g.m("MULTIPLY", g.m("ADD", g.m("DIVIDE", g.m("ADD", th, math.pi), 2 * math.pi), g.m("MULTIPLY", t, 1.0 / args.seconds)), 5.0))
        head = g.m("MULTIPLY", g.m("POWER", u, 3.0), g.m("SUBTRACT", 1.0, g.smooth(u, 0.9, 1.0)))
        ring_ = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", r, 0.92), 0.07), 2.0), -1.0))
        an = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
        g.L.new(g.xyz(g.m("MULTIPLY", g.m("COSINE", th), 3.0), g.m("MULTIPLY", g.m("SINE", th), 3.0), g.m("MULTIPLY", r, 5.0)), an.inputs["Vector"])
        g.feed(an.inputs["W"], g.m("MULTIPLY", t, 2.0))
        an.inputs["Scale"].default_value = 1.8
        an.inputs["Detail"].default_value = 3.0
        ridge = g.m("SUBTRACT", 1.0, g.m("ABSOLUTE", g.m("SUBTRACT", g.m("MULTIPLY", an.outputs["Fac"], 2.0), 1.0)))
        bolt = g.m("MULTIPLY", g.smooth(ridge, 0.94, 0.99), ring_)
        v = g.m("ADD", g.m("MULTIPLY", g.m("MULTIPLY", head, ring_), 1.2), g.m("MULTIPLY", bolt, 1.8))
        return g.scalec(g.mixc(g.m("MINIMUM", g.m("MULTIPLY", bolt, 1.2), 1.0), g.rgb("ffb21e"), g.rgb("fffbe8")), v)

    # Improved Stormstrike: lightning crackling along both wings and down through the totem from the beak
    def stormstrike(g, x, y, r, th, t):
        an = g.node("ShaderNodeTexNoise", noise_dimensions="4D")
        g.L.new(g.xyz(g.m("MULTIPLY", x, 2.4), g.m("MULTIPLY", y, 2.4), 0.0), an.inputs["Vector"])
        g.feed(an.inputs["W"], g.m("MULTIPLY", t, 1.8))
        an.inputs["Scale"].default_value = 1.6
        an.inputs["Detail"].default_value = 4.0
        an.inputs["Distortion"].default_value = 0.4
        ridge = g.m("SUBTRACT", 1.0, g.m("ABSOLUTE", g.m("SUBTRACT", g.m("MULTIPLY", an.outputs["Fac"], 2.0), 1.0)))
        wings = g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", g.m("SUBTRACT", y, g.m("ADD", 0.45 * RE, g.m("MULTIPLY", g.m("ABSOLUTE", x), 0.22))), 0.13 * RE), 2.0), -1.0))
        spine = g.m("MULTIPLY", g.m("EXPONENT", g.m("MULTIPLY", g.m("POWER", g.m("DIVIDE", x, 0.2 * RE), 2.0), -1.0)), g.smooth(y, -0.8 * RE, 0.5 * RE))
        zone = g.m("MINIMUM", g.m("ADD", wings, spine), 1.0)
        pulse = g.m("ADD", 0.6, g.m("MULTIPLY", g.m("SINE", g.m("MULTIPLY", t, 2 * math.pi * 2 / args.seconds)), 0.4))
        bolt = g.m("MULTIPLY", g.m("MULTIPLY", g.smooth(ridge, 0.93, 0.99), zone), pulse)
        glow_ = g.m("MULTIPLY", g.m("MULTIPLY", g.smooth(ridge, 0.7, 0.95), zone), 0.18)
        inside_ = g.m("SUBTRACT", 1.0, g.smooth(r, 0.9, 0.99))
        v = g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", bolt, 2.2), glow_), inside_)
        return g.scalec(g.mixc(g.m("MINIMUM", g.m("MULTIPLY", bolt, 1.2), 1.0), g.rgb("6fb8ff"), g.rgb("ffffff")), v)

    # Nature's Swiftness waiting: a ring of green wind spiralling round the storm's edge, leaves riding it, pulsing until spent
    def swift(g, x, y, r, th, t):
        sp_ = g.m("POWER", g.m("ADD", 0.5, g.m("MULTIPLY", g.m("COSINE", g.m("SUBTRACT", g.m("ADD", g.m("MULTIPLY", th, 3.0), g.m("MULTIPLY", r, 14.0)), g.m("MULTIPLY", t, 2 * math.pi / args.seconds))), 0.5)), 6.0)
        span = g.m("MULTIPLY", g.smooth(r, 0.6, 0.76), g.m("SUBTRACT", 1.0, g.smooth(r, 0.9, 0.99)))
        vo = g.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature="F1")
        g.L.new(g.xyz(g.m("MULTIPLY", g.m("ADD", th, g.m("MULTIPLY", t, 2 * math.pi / args.seconds)), 1.2), g.m("MULTIPLY", r, 4.0), 0.0), vo.inputs["Vector"])
        g.feed(vo.inputs["W"], g.m("MULTIPLY", t, 0.4))
        vo.inputs["Scale"].default_value = 2.0
        leaf = g.m("MULTIPLY", g.m("POWER", g.m("SUBTRACT", 1.0, g.smooth(vo.outputs["Distance"], 0.0, 0.22)), 3.0), span)
        pulse = g.m("ADD", 0.7, g.m("MULTIPLY", g.m("SINE", g.m("MULTIPLY", t, 2 * math.pi / args.seconds)), 0.3))
        v = g.m("MULTIPLY", g.m("ADD", g.m("MULTIPLY", sp_, span), g.m("MULTIPLY", leaf, 1.6)), pulse)
        return g.scalec(g.mixc(g.m("MINIMUM", leaf, 1.0), g.rgb("3ad06a"), g.rgb("e8ffd8")), v)

    SHAM["procs"] = {}
    for key, fn in (("static", static), ("globe1", globe(0)), ("globe2", globe(1)), ("globe3", globe(2)), ("maelstrom", maelstrom),
                    ("stormstrike", stormstrike), ("swift", swift)):
        SHAM["procs"][key] = proc_plane("Proc" + key, 2.1 * RE, fn)
    for o, *_ in MOTES:
        o.hide_render = True


def shaman_apply(s):
    w = SHAM["storm"]
    for k in ("level", "power", "phase", "men"):
        w.values[k].outputs[0].default_value = s[k]
    w.values["time"].outputs[0].default_value = s["t"]
    SHAM["spirit"].values["amt"].outputs[0].default_value = max(0.0, s["star"] - 0.6) * 0.9 + 0.6 * s["flash"]
    SHAM["spirit"].values["time"].outputs[0].default_value = s["t"]
    for key, (ob, g) in SHAM["procs"].items():
        amt = s.get(key, 0.0)
        g.values["amt"].outputs[0].default_value = amt
        g.values["time"].outputs[0].default_value = s["t"]
        ob.hide_render = amt < 0.02


if KLASS == "shaman":
    shaman_build()

# ----------------------------------------------------------------------------------------------- camera, world, render, bloom
cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = args.scale
cam = link(bpy.data.objects.new("cam", cam_data))
cam.location = (0, 0, 8)
scene.camera = cam

# a studio world the metal reflects: a dark room with a warm softbox up left and a cool one to the right
world = bpy.data.worlds.new("w")
world.use_nodes = True
wn = world.node_tree.nodes
wl = world.node_tree.links
for n in list(wn):
    wn.remove(n)
wtc = wn.new("ShaderNodeTexCoord")
wnorm = wn.new("ShaderNodeVectorMath")
wnorm.operation = "NORMALIZE"
wl.new(wtc.outputs["Generated"], wnorm.inputs[0])


def wdot(d):
    n = wn.new("ShaderNodeVectorMath")
    n.operation = "DOT_PRODUCT"
    wl.new(wnorm.outputs[0], n.inputs[0])
    n.inputs[1].default_value = tuple(Vector(d).normalized())
    mr = wn.new("ShaderNodeMapRange")
    mr.interpolation_type = "SMOOTHSTEP"
    wl.new(n.outputs["Value"], mr.inputs["Value"])
    return mr


k1 = wdot((-0.5, 0.6, 0.65))
k1.inputs["From Min"].default_value, k1.inputs["From Max"].default_value = 0.86, 0.95
k1.inputs["To Max"].default_value = 5.0
k2 = wdot((0.8, -0.2, 0.5))
k2.inputs["From Min"].default_value, k2.inputs["From Max"].default_value = 0.9, 0.97
k2.inputs["To Max"].default_value = 2.0
amb = wdot((0, 1, 0.2))
amb.inputs["From Min"].default_value, amb.inputs["From Max"].default_value = -1.0, 1.0
amb.inputs["To Min"].default_value, amb.inputs["To Max"].default_value = 0.03, 0.25
a1 = wn.new("ShaderNodeMath")
a1.operation = "ADD"
wl.new(k1.outputs["Result"], a1.inputs[0])
wl.new(k2.outputs["Result"], a1.inputs[1])
a2 = wn.new("ShaderNodeMath")
a2.operation = "ADD"
wl.new(a1.outputs[0], a2.inputs[0])
wl.new(amb.outputs["Result"], a2.inputs[1])
wbg = wn.new("ShaderNodeBackground")
wbg.inputs["Color"].default_value = srgb("fff4e6")
wl.new(a2.outputs[0], wbg.inputs["Strength"])
wout = wn.new("ShaderNodeOutputWorld")
wl.new(wbg.outputs[0], wout.inputs["Surface"])
scene.world = world

scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = args.samples
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.render.resolution_x = scene.render.resolution_y = args.size
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA" if args.noring else "RGB"
scene.render.film_transparent = bool(args.noring)
scene.render.fps = FPS

if not args.noring:
    tree = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
    tree.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = tree.nodes.new("CompositorNodeRLayers")
    glare = tree.nodes.new("CompositorNodeGlare")
    glare.inputs["Type"].default_value = "Bloom"
    glare.inputs["Threshold"].default_value = 0.6
    glare.inputs["Strength"].default_value = 0.6
    glare.inputs["Size"].default_value = 0.6
    go = tree.nodes.new("NodeGroupOutput")
    tree.links.new(rl.outputs["Image"], glare.inputs["Image"])
    tree.links.new(glare.outputs["Image"], go.inputs[0])
    scene.compositing_node_group = tree
    scene.render.use_compositing = True


def apply(s):
    t = s["t"]
    for k in ("level", "power", "phase", "sharp", "accent", "men", "clear", "fire", "fh"):
        eg.values[k].outputs[0].default_value = s[k]
    eg.values["time"].outputs[0].default_value = t
    sg.values["star"].outputs[0].default_value = s["star"]
    gg.values["rim"].outputs[0].default_value = 0.35 + 0.45 * s["power"]
    gg.values["rime"].outputs[0].default_value = s["rime"]
    gg.values["time"].outputs[0].default_value = t
    og.values["amt"].outputs[0].default_value = 0.3 + 0.55 * min(s["star"], 1.4)
    if glyph_g:
        glyph_g.values["amt"].outputs[0].default_value = 0.25 + 0.75 * s["glyph"]
    hg.values["amt"].outputs[0].default_value = 0.10 + 0.22 * s["power"] * (0.4 + 0.6 * s["level"]) + 0.3 * s["flash"]
    mg.values["amt"].outputs[0].default_value = 0.5 + 0.9 * s["accent"]
    bg2.values["amt"].outputs[0].default_value = s["bolts"]
    for i in range(2):
        r, a, key = s["waves"][i] if i < len(s["waves"]) else (0.0, 0.0, MAGE)
        wg.values[f"r{i}"].outputs[0].default_value = r
        wg.values[f"a{i}"].outputs[0].default_value = a
        wg.N[f"c{i}"].outputs[0].default_value = srgb(key)
    wg.values["flash"].outputs[0].default_value = s["flash"]
    wg.values["time"].outputs[0].default_value = t
    wg.values["rays"].outputs[0].default_value = s["rays"]
    wg.values["arcs"].outputs[0].default_value = s["arcs"]
    wg.N["school"].outputs[0].default_value = srgb(s["school"])
    orb_light.energy = 10.0 * s["light"] * (0.4 + 0.6 * s["level"]) + 30 * s["flash"]
    orb_light.color = srgb("bfeeff")[:3] if s["fire"] < 0.3 else srgb("ffc890")[:3]
    star.rotation_euler = (0.35 + s["phase"] * 1.3, 0.6 + s["phase"] * 2.1, s["phase"] * 0.7)
    orbits[0].rotation_euler = (math.radians(72), 0, math.radians(20) + s["phase"] * 2.5)
    orbits[1].rotation_euler = (math.radians(-64), math.radians(30), math.radians(-35) - s["phase"] * 2.0)
    if glyphs:
        glyphs.rotation_euler.z = -s["turn"]
    for ob, base, axis, rate in SPINNERS:
        q = Matrix.Rotation(s["spinA"] * rate, 4, Vector(axis)) @ base.to_matrix().to_4x4()
        ob.rotation_euler = q.to_euler()
    lvl_y = (s["level"] * 2.08 - 1.04) * RE
    for o, rad, a0, z0, sp, seed in MOTES:
        a = a0 + s["phase"] * 2 * math.pi * sp
        rr = rad * RE
        y = ((z0 + s["phase"] * 0.3 * sp + 1) % 2 - 1) * RE * 0.9
        o.location = (rr * math.cos(a) * math.sqrt(max(0, 1 - (y / RE) ** 2)), y, rr * math.sin(a) * 0.5 + 0.2)
        o.hide_render = not (y < lvl_y)
    for i, trail in enumerate(BOLTS):
        for j, o in enumerate(trail):
            a = t * 4.6 + i * 2 * math.pi / 3 - j * 0.075
            tilt = 0.5 * math.sin(i * 1.7 + 0.4)
            rr = RE * (0.66 + 0.06 * math.sin(a * 2 + i))
            o.location = (rr * math.cos(a), rr * math.sin(a) * math.cos(tilt), 0.45 + rr * math.sin(a) * math.sin(tilt) * 0.3)
            o.hide_render = s["bolts"] < 0.02
    if RACE == "gnome" and EXTRA is not None:
        ang = math.radians(120 - 240 * s["level"])
        d = Vector((math.sin(-ang), math.cos(ang), 0))
        EXTRA.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        EXTRA.location = Vector((0, 0.83, 0.15)) + d * 0.0425
    if RACE == "orc" and EXTRA is not None:
        EXTRA.values["amt"].outputs[0].default_value = 0.25 + 0.9 * s["accent"] + 0.6 * s["fire"]
    if KLASS == "hunter":
        hunter_apply(s)
    if KLASS == "rogue":
        rogue_apply(s)
    if KLASS == "warrior":
        warrior_apply(s)
    if KLASS == "paladin":
        paladin_apply(s)
    if KLASS == "warlock":
        warlock_apply(s)
    if KLASS == "shaman":
        shaman_apply(s)
    if KLASS == "druid":
        druid_apply(s)
    if KLASS == "priest":
        priest_apply(s)


if args.layer:
    # one in-game layer (KstyleUI_ActionBars/SlabOrb.lua), framed on the glass alone: the vessel on clear film with its dark
    # glass, every light on black for the game's additive blend; Tools/media/forge/orbs.py packs the frames
    L = args.layer
    ORB = [back, energy, glass, star, *orbits, waves] + [m[0] for m in MOTES] + [o for trail in BOLTS for o in trail]
    SHOW = {"vessel": VESSEL | {back}, "light": {energy, star, *orbits} | {m[0] for m in MOTES}, "glass": {glass},
            "core": {star, waves}, "meniscus": {energy}, "clear": {energy}, "heat": {energy},
            "barrage": {o for trail in BOLTS for o in trail}, "rime1": {glass}, "rime2": {glass}}.get(L)
    if KLASS == "hunter":
        # the bow on clear film, lit as the vessel is, drawn solid over the wind; everything else on black for ADD
        ORB += [o for k in ("light", "bow", "core", "rapid") for o in HUNT[k]]
        SHOW = {"vessel": VESSEL | {back}, "light": HUNT["light"] | {m[0] for m in MOTES}, "meniscus": HUNT["light"],
                "core": HUNT["core"], "bow": HUNT["bow"], "rapid": HUNT["rapid"]}[L]
    if KLASS == "rogue":
        # the vial on clear film over the poison, its daggers cut at the glass; everything else on black for ADD
        PROC_LAYERS = ("cold", "venom", "premeditation", "mark")
        ORB += [o for k in ("light", "core", "vial", "mask") + PROC_LAYERS for o in ROGUE[k]]
        SHOW = {"vessel": VESSEL | {back}, "light": ROGUE["light"], "meniscus": ROGUE["light"], "core": ROGUE["core"],
                "vial": ROGUE["vial"], "mask": ROGUE["mask"], **{k: ROGUE[k] for k in PROC_LAYERS}}[L]
    if KLASS == "warrior":
        # the shield and swords on clear film, lit as the vessel is, drawn solid over the fire; everything else on black for ADD
        ORB += [o for k in ("light", "shield", "core", "gore", "reckless") for o in WAR[k]]
        SHOW = {"vessel": VESSEL | {back}, "light": WAR["light"], "meniscus": WAR["light"], "core": WAR["core"],
                "shield": WAR["shield"], "gore": WAR["gore"], "reckless": WAR["reckless"]}[L]
    if KLASS == "paladin":
        # the hammer on clear film, drawn solid over the sunburst; the light, core and procs on black for ADD
        procs = {k: {ob} for k, (ob, _) in PAL["procs"].items()}
        ORB += [o for k in ("light", "hammer", "core") for o in PAL[k]] + [o for v in procs.values() for o in v]
        SHOW = {"vessel": VESSEL | {back}, "light": PAL["light"] | {m[0] for m in MOTES}, "meniscus": PAL["light"],
                "core": PAL["core"], "hammer": PAL["hammer"], **procs}[L]
    if KLASS == "warlock":
        # the shard and briars on clear film, drawn solid over the soul fire; everything else on black for ADD
        ORB += [o for k in ("light", "shard", "core", "trance_set", "amplify_set") for o in WARL[k]]
        SHOW = {"vessel": VESSEL | {back}, "light": WARL["light"] | {m[0] for m in MOTES}, "meniscus": WARL["light"],
                "core": WARL["core"], "shard": WARL["shard"], "trance": WARL["trance_set"], "amplify": WARL["amplify_set"]}[L]
    if KLASS == "shaman":
        # the totem on clear film, drawn solid over the storm; the light, core and procs on black for ADD
        procs = {k: {ob} for k, (ob, _) in SHAM["procs"].items()}
        ORB += [o for k in ("light", "totem", "core") for o in SHAM[k]] + [o for v in procs.values() for o in v]
        SHOW = {"vessel": VESSEL | {back}, "light": SHAM["light"], "meniscus": SHAM["light"], "core": SHAM["core"],
                "totem": SHAM["totem"], **procs}[L]
    if KLASS == "druid":
        # the antlers, moon and oak leaves on clear film, drawn solid over the light; everything else on black for ADD
        ORB += [o for k in ("light", "antler", "core", "swift_set", "omen_set", "lacerate_set") for o in DRU[k]]
        SHOW = {"vessel": VESSEL | {back}, "light": DRU["light"] | {m[0] for m in MOTES}, "meniscus": DRU["light"],
                "core": DRU["core"], "antler": DRU["antler"], "swift": DRU["swift_set"], "omen": DRU["omen_set"],
                "lacerate": DRU["lacerate_set"]}[L]
    if KLASS == "priest":
        # the star and its halo on clear film, drawn solid over the sunburst; the light, core and procs on black for ADD
        procs = {k: {ob} for k, (ob, _) in PRI["procs"].items()}
        ORB += [o for k in ("light", "halo", "core") for o in PRI[k]] + [o for v in procs.values() for o in v]
        SHOW = {"vessel": VESSEL | {back}, "light": PRI["light"] | {m[0] for m in MOTES}, "meniscus": PRI["light"],
                "core": PRI["core"], "halo": PRI["halo"], **procs}[L]
    solid = L in ("vessel", "bow", "vial", "shield", "hammer", "shard", "totem", "antler", "halo")
    for o in set(ORB) | VESSEL:
        o.hide_render = o not in SHOW
    for o in (backdrop, hub_glow, ring, enamel, glyphs):
        if o:
            o.hide_render = True
    if solid:
        scene.render.use_compositing = False
        scene.render.film_transparent = True
        scene.render.image_settings.color_mode = "RGBA"
    # the mask spans the glass's diameter (SlabOrb.lua sizes it 2 glass radii); every other layer but the vessel 2.05
    cam_data.ortho_scale = 2.9 * RE if L == "core" else 2.0 * RE if L == "mask" else 2.05 * RE if L != "vessel" else 2.1
    if not solid:
        scene.render.film_transparent = False
        scene.render.image_settings.color_mode = "RGB"
        wl.remove(wbg.inputs["Strength"].links[0])
        wbg.inputs["Strength"].default_value = 0.0
    FIXED = dict(READY, school=LIGHT, waves=[], flash=0.0, turn=0.0, spinA=0.0, men=0.0, rays=0.0, arcs=0.0)
    LOOK = {"vessel": dict(), "light": dict(), "glass": dict(power=0.5), "core": dict(star=1.6, rays=0.7),
            "meniscus": dict(level=0.5, power=0.0, accent=0.0, men=1.0), "clear": dict(power=0.0, accent=0.0, clear=1.0),
            "heat": dict(power=0.0, accent=0.0, fire=1.0, fh=1.0), "barrage": dict(bolts=1.0), "rime1": dict(power=0.5, rime=0.5),
            "rime2": dict(power=0.5, rime=1.0), "bow": dict(star=0.3), "rapid": dict(bolts=1.0), "vial": dict(), "mask": dict(),
            "cold": dict(cold=1.0), "venom": dict(venom=1.0), "premeditation": dict(premeditation=1.0), "mark": dict(mark=1.0),
            "shield": dict(star=0.3), "gore": dict(bolts=1.0), "reckless": dict(power=0.0, fire=1.0),
            "hammer": dict(star=0.3), "favor": dict(favor=1.0), "infusion": dict(infusion=1.0), "shieldsworn": dict(shieldsworn=1.0),
            "reckoning": dict(reckoning=1.0), "shard": dict(star=0.3), "trance": dict(trance=1.0), "amplify": dict(amplify=1.0),
            "totem": dict(star=0.3), "static": dict(static=1.0), "globe1": dict(globe1=1.0), "globe2": dict(globe2=1.0),
            "globe3": dict(globe3=1.0), "maelstrom": dict(maelstrom=1.0), "stormstrike": dict(stormstrike=1.0), "swift": dict(swift=1.0),
            "antler": dict(star=0.3), "omen": dict(omen=1.0), "lacerate": dict(lacerate=1.0), "halo": dict(star=0.3),
            "focus": dict(focus=1.0), "purpose": dict(purpose=1.0)}[L]
    still = L in ("vessel", "glass", "meniscus", "bow", "vial", "mask", "shield", "hammer", "shard", "totem", "antler", "halo")
    # the druid's Nature's Swiftness and Clearcasting turn exactly once per loop; the shaman's Swift crossfades its halves
    looped = L in ("barrage", "rapid", "gore", "trance", "amplify") or (KLASS == "druid" and L in ("swift", "omen"))
    n = 1 if still else args.cells if looped else 2 * args.cells
    t0 = time.time()
    for f in range(n):
        t = f * args.seconds / args.cells
        s = dict(FIXED, **LOOK)
        s.update(t=t, phase=READY["speed"] * t)
        apply(s)
        for o in ORB:
            if o not in SHOW:
                o.hide_render = True
        if L == "rapid":
            # three spectral arrows a third of a turn apart: one turn per loop closes it
            for i, trail in enumerate(HUNT["spectral"][1]):
                for j, o in enumerate(trail):
                    a = 2 * math.pi * f / args.cells + i * 2 * math.pi / 3 - j * 0.022
                    rr = RE * (0.7 + 0.05 * math.sin(a * 3 + i))
                    o.location = (rr * math.cos(a), rr * math.sin(a), -0.2 * j / len(trail))
        elif L == "gore":
            for i, trail in enumerate(WAR["drops"][1]):
                for j, o in enumerate(trail):
                    gore_place(o, f / args.cells, i, j, len(trail))
        elif L == "trance":
            # three wisps a third of a turn apart: one turn per loop closes it
            warlock_trance(2 * math.pi * f / args.cells)
        elif L == "amplify":
            # six runes a sixth of a turn apart whose three shapes repeat every half turn: half a turn per loop brings each
            # rune onto the next one of its own shape, so the loop closes without a glyph changing at the wrap
            warlock_runes(math.pi * f / args.cells, 1.0 + 0.08 * math.sin(2 * math.pi * f / args.cells))
        elif L == "swift" and KLASS == "druid":
            # three streaks a third of a turn apart: one turn per loop closes it
            druid_swift(2 * math.pi * f / args.cells)
        elif L == "omen":
            # six like leaves a sixth of a turn apart: a sixth of a turn per loop brings each onto the next
            druid_leaves(math.pi / 3 * f / args.cells)
        elif looped:
            # three missiles a third of a turn apart: one turn per loop closes it
            for i, trail in enumerate(BOLTS):
                for j, o in enumerate(trail):
                    a = 2 * math.pi * f / args.cells + i * 2 * math.pi / 3 - j * 0.075
                    tilt = 0.5 * math.sin(i * 1.7 + 0.4)
                    rr = RE * (0.66 + 0.06 * math.sin(a * 2 + i))
                    o.location = (rr * math.cos(a), rr * math.sin(a) * math.cos(tilt), 0.45 + rr * math.sin(a) * math.sin(tilt) * 0.3)
        if L in ("glass", "rime1", "rime2"):
            gg.values["rim"].outputs[0].default_value = 0.5
        scene.render.filepath = str(OUT / f"{L}_{f:02d}.png")
        bpy.ops.render.render(write_still=True)
    print("ORB", RACE, args.school or "-", L, n, "frames", f"{time.time() - t0:.1f}s")
    sys.exit(0)

if args.frames:
    if ":" in args.frames:
        a, b = args.frames.split(":")
        frames = list(range(int(a), int(b)))
    else:
        frames = [int(x) for x in args.frames.split(",")]
else:
    frames = list(range(NFR))

if args.save:
    apply(STATES[frames[0]])
    bpy.ops.wm.save_as_mainfile(filepath=args.save, compress=True)

t0 = time.time()
tag = RACE if args.story == "race" else f"{RACE}_procs"
for f in frames:
    apply(STATES[f])
    scene.render.filepath = str(OUT / f"{tag}_{f:04d}.png")
    bpy.ops.render.render(write_still=True)
print("ORB", tag, len(frames), "frames", f"{time.time() - t0:.1f}s")
