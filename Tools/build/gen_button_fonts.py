#!/usr/bin/env python3
"""Resolve the normal, highlight and disabled fonts of every stand-in button a skin restyles, from Forever's XML.

A WoW button draws its label in the font object of its state (UI.xsd ButtonType: NormalFont, HighlightFont,
DisabledFont). The skins regression gives each stand-in button the fonts its Forever template gives the real one, so
this script reads Tools/data/skins_button_sources.tsv (where Forever makes each button), follows each template's
inherits, flattens each named font through its own inherits, and writes Tools/data/skins_button_fonts.lua.

Usage:
  python3 Tools/build/gen_button_fonts.py <wow-ui-source>/Interface/AddOns [--check]

The source must be Gethe/wow-ui-source at the commit Tools/data/forever_api_contracts.json pins. --check exits 1 when
the committed file differs from what the source gives.
"""

import argparse
import csv
import importlib.util
import json
import sys
import xml.parsers.expat
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def load_sibling(name):
    """The build script Tools/build/<name>.py, loaded as a module."""
    spec = importlib.util.spec_from_file_location(name, Path(__file__).resolve().parent / (name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


gen_globals = load_sibling("gen_globals")

SOURCES = ROOT / "Tools" / "data" / "skins_button_sources.tsv"
OUTPUT = ROOT / "Tools" / "data" / "skins_button_fonts.lua"
CONTRACTS = ROOT / "Tools" / "data" / "forever_api_contracts.json"
STATES = (("normal", "NormalFont"), ("highlight", "HighlightFont"), ("disabled", "DisabledFont"))
OUTLINES = {"NONE": "", "NORMAL": "OUTLINE", "THICK": "THICKOUTLINE"}
MAX_DEPTH = 16


class Node:
    __slots__ = ("tag", "attrib", "children", "file", "line")

    def __init__(self, tag, attrib, file, line):
        self.tag, self.attrib, self.children, self.file, self.line = tag, attrib, [], file, line

    def child(self, tag):
        return next((c for c in self.children if c.tag == tag), None)


def parse(path, addons):
    root = Node("#doc", {}, path, 0)
    stack = [root]
    parser = xml.parsers.expat.ParserCreate()

    def start(tag, attrib):
        node = Node(tag, attrib, Path(path).relative_to(addons).as_posix(), parser.CurrentLineNumber)
        stack[-1].children.append(node)
        stack.append(node)

    parser.StartElementHandler = start
    parser.EndElementHandler = lambda _tag: stack.pop()
    parser.Parse(Path(path).read_bytes(), True)
    return root


def walk(node):
    yield node
    for child in node.children:
        yield from walk(child)


class Source:
    """The XML the camelot client loads, indexed by element name and by file and line."""

    def __init__(self, addons):
        walker = gen_globals.Walker()
        for folder in sorted(Path(addons).iterdir()):
            if folder.is_dir():
                walker.walk_addon(folder)
        self.by_name, self.by_line = {}, {}
        for path in sorted({str(path) for path, _visible in walker.seen}):
            if not path.endswith(".xml"):
                continue
            for node in walk(parse(path, addons)):
                if node.tag in ("Include", "Script", "#doc"):
                    continue
                self.by_line[(node.file, node.line)] = node
                if "name" in node.attrib:
                    self.by_name.setdefault(node.attrib["name"], []).append(node)

    def named(self, name, tags):
        return next((n for n in self.by_name.get(name, []) if n.tag in tags), None)

    def state_fonts(self, button, depth=0):
        """The state font styles a Button element gives, its own over those of the templates it inherits."""
        found = {}
        for key, tag in STATES:
            child = button.child(tag)
            if child is not None and child.attrib.get("style"):
                found[key] = child.attrib["style"]
        for parent in split(button.attrib.get("inherits")):
            template = self.named(parent, ("Button", "CheckButton"))
            if template is not None and depth < MAX_DEPTH:
                for key, style in self.state_fonts(template, depth + 1).items():
                    found.setdefault(key, style)
        return found

    def font(self, name, depth=0):
        """A named font flattened through its inherits: face, height, flags, colour, shadow and justification."""
        node = self.named(name, ("Font", "FontFamily"))
        if node is None:
            raise SystemExit("font %s is not defined in the XML the camelot client loads" % name)
        where = "%s:%d" % (node.file, node.line)
        if node.tag == "FontFamily":
            roman = next(m for m in node.children if m.tag == "Member" and m.attrib.get("alphabet") == "roman")
            node = roman.child("Font")
        own = font_fields(node)
        parent = node.attrib.get("inherits")
        if parent and depth < MAX_DEPTH:
            inherited = self.font(parent, depth + 1)
            for key, value in inherited.items():
                if key not in ("at", "chain"):
                    own.setdefault(key, value)
            own["chain"] = [name] + inherited["chain"]
        else:
            own["chain"] = [name]
        own["at"] = where
        return own


def split(value):
    return [part.strip() for part in (value or "").split(",") if part.strip()]


def color(node):
    if node is None:
        return None
    if node.attrib.get("color"):
        return node.attrib["color"]
    return [float(node.attrib.get(c, 1 if c == "a" else 0)) for c in ("r", "g", "b", "a")]


def font_fields(node):
    fields = {}
    if node.attrib.get("font"):
        fields["file"] = node.attrib["font"]
    if node.attrib.get("height"):
        fields["height"] = float(node.attrib["height"])
    height = node.child("FontHeight")
    value = height is not None and height.child("AbsValue")
    if value is not None and value is not False:
        fields["height"] = float(value.attrib["val"])
    if node.attrib.get("outline"):
        fields["flags"] = OUTLINES[node.attrib["outline"]]
    for key in ("justifyH", "justifyV"):
        if node.attrib.get(key):
            fields[key] = node.attrib[key]
    if node.attrib.get("spacing"):
        fields["spacing"] = float(node.attrib["spacing"])
    if node.child("Color") is not None:
        fields["color"] = color(node.child("Color"))
    shadow = node.child("Shadow")
    if shadow is not None:
        offset = shadow.child("Offset")
        dimension = offset is not None and offset.child("AbsDimension")
        if dimension is not None and dimension is not False:
            fields["shadowOffset"] = [float(dimension.attrib.get("x", 0)), float(dimension.attrib.get("y", 0))]
        if shadow.child("Color") is not None:
            fields["shadowColor"] = color(shadow.child("Color"))
    return fields


def read_sources(path):
    lines = [line for line in path.read_text().splitlines() if not line.startswith("#")]
    return list(csv.DictReader(lines, delimiter="\t"))


def resolve(source, row):
    if row["kind"] == "element":
        file, line = row["ref"].rsplit(":", 1)
        node = source.by_line.get((file, int(line)))
        if node is None or node.tag not in ("Button", "CheckButton"):
            raise SystemExit("%s %s: no Button at %s in the XML the camelot client loads" % (row["window"], row["label"], row["ref"]))
        at = "%s (inherits %s)" % (row["ref"], node.attrib.get("inherits"))
    elif row["kind"] == "template":
        node = source.named(row["ref"], ("Button", "CheckButton"))
        if node is None:
            raise SystemExit("%s %s: no template %s in the XML the camelot client loads" % (row["window"], row["label"], row["ref"]))
        at = "%s (%s:%d)" % (row["ref"], node.file, node.line)
    elif row["kind"] == "none":
        return None, row["how"]
    else:
        raise SystemExit("unknown kind %r for %s %s" % (row["kind"], row["window"], row["label"]))
    return source.state_fonts(node), at


def lua(value):
    if isinstance(value, str):
        return json.dumps(value)
    if isinstance(value, float):
        return ("%g" % value)
    if isinstance(value, list):
        return "{ " + ", ".join(lua(v) for v in value) + " }"
    raise TypeError(value)


def render(source, rows, pin):
    buttons, names = [], set()
    for row in rows:
        fonts, at = resolve(source, row)
        cells = ["window = %s" % lua(row["window"]), "path = %s" % lua(row["path"]), "label = %s" % lua(row["label"]),
            "source = %s" % lua(at)]
        if fonts is None:
            cells.append("missing = true")
        else:
            for key, _tag in STATES:
                if key in fonts:
                    cells.append("%s = %s" % (key, lua(fonts[key])))
                    names.add(fonts[key])
        buttons.append("\t\t{ " + ", ".join(cells) + " },")
    fonts = []
    for name in sorted(names):
        spec = source.font(name)
        cells = ["%s = %s" % (key, lua(spec[key])) for key in
            ("file", "height", "flags", "color", "shadowColor", "shadowOffset", "justifyH", "justifyV", "spacing")
            if key in spec]
        cells.append("chain = %s" % lua(" < ".join(spec["chain"])))
        cells.append("at = %s" % lua(spec["at"]))
        fonts.append("\t\t%s = { %s }," % (name, ", ".join(cells)))
    header = [
        "-- skins_button_fonts.lua: generated by Tools/build/gen_button_fonts.py from Gethe/wow-ui-source %s; do not edit." % pin,
        "return {",
        "\tsource = %s," % lua(pin),
        "\tbuttons = {",
    ]
    return "\n".join(header + buttons + ["\t},", "\tfonts = {"] + fonts + ["\t},", "}", ""])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("addons", help="Interface/AddOns of Gethe/wow-ui-source at the pinned commit")
    parser.add_argument("--check", action="store_true", help="exit 1 when the committed file is out of date")
    args = parser.parse_args(argv)
    pin = json.loads(CONTRACTS.read_text())["source"]
    text = render(Source(args.addons), read_sources(SOURCES), "%s (%s)" % (pin["commit"], pin["subject"]))
    if args.check:
        if OUTPUT.read_text() != text:
            print("%s is out of date: run python3 Tools/build/gen_button_fonts.py <source>" % OUTPUT.relative_to(ROOT))
            return 1
        return 0
    OUTPUT.write_text(text)
    print("wrote %s" % OUTPUT.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
