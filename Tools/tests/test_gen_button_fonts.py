"""Tests for Tools/build/gen_button_fonts.py."""

import importlib.util
import tempfile
import textwrap
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "build" / "gen_button_fonts.py"


def load():
    spec = importlib.util.spec_from_file_location("gen_button_fonts", SCRIPT)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


gen_button_fonts = load()

FONTS = textwrap.dedent(
    """\
    <Ui>
    \t<FontFamily name="SystemFont_Shadow_Med1" virtual="true">
    \t\t<Member alphabet="roman">
    \t\t\t<Font font="Fonts\\FRIZQT__.TTF" height="12">
    \t\t\t\t<Shadow><Offset><AbsDimension x="1" y="-1"/></Offset><Color r="0" g="0" b="0"/></Shadow>
    \t\t\t</Font>
    \t\t</Member>
    \t\t<Member alphabet="russian">
    \t\t\t<Font font="Fonts\\FRIZQT___CYR.TTF" height="12"/>
    \t\t</Member>
    \t</FontFamily>
    \t<Font name="GameFontNormal" inherits="SystemFont_Shadow_Med1" virtual="true">
    \t\t<Color color="NORMAL_FONT_COLOR"/>
    \t</Font>
    \t<Font name="GameFontHighlight" inherits="GameFontNormal" virtual="true">
    \t\t<Color r="1" g="1" b="1"/>
    \t</Font>
    \t<Font name="GameFontDisableLarge" inherits="GameFontNormal" outline="NORMAL" justifyH="LEFT" virtual="true">
    \t\t<FontHeight><AbsValue val="16"/></FontHeight>
    \t\t<Color r="0.5" g="0.5" b="0.5"/>
    \t</Font>
    </Ui>
    """
)

TEMPLATES = textwrap.dedent(
    """\
    <Ui>
    \t<Button name="BaseButtonTemplate" virtual="true">
    \t\t<NormalFont style="GameFontNormal"/>
    \t\t<HighlightFont style="GameFontHighlight"/>
    \t\t<DisabledFont style="GameFontDisableLarge"/>
    \t</Button>
    \t<Button name="WhiteButtonTemplate" inherits="BaseButtonTemplate" virtual="true">
    \t\t<NormalFont style="GameFontHighlight"/>
    \t</Button>
    \t<Frame name="TestWindow">
    \t\t<Frames>
    \t\t\t<Button parentKey="Okay" inherits="WhiteButtonTemplate"/>
    \t\t</Frames>
    \t</Frame>
    </Ui>
    """
)

SOURCES = textwrap.dedent(
    """\
    # kind = element (file:line), template, or none
    window\tpath\tlabel\tkind\tref\thow
    test\tTestWindow.Okay\tOkay\telement\tBlizzard_Test/Test.xml:12\tthe window's own button
    test\tTestWindow.<child>\tPooled\ttemplate\tBaseButtonTemplate\ta pooled button
    test\tTestWindow.Gone\tGone\tnone\t\tonly in Mainline
    """
)


class GenButtonFontsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addons = Path(self.tmp.name) / "Interface" / "AddOns"
        self.write("Blizzard_Fonts/Blizzard_Fonts.toc", "Fonts.xml\n")
        self.write("Blizzard_Fonts/Fonts.xml", FONTS)
        self.write("Blizzard_Test/Blizzard_Test.toc", "Test.xml\n")
        self.write("Blizzard_Test/Test.xml", TEMPLATES)
        self.sources = Path(self.tmp.name) / "sources.tsv"
        self.sources.write_text(SOURCES)

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, rel, text):
        path = self.addons / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def render(self):
        source = gen_button_fonts.Source(self.addons)
        return gen_button_fonts.render(source, gen_button_fonts.read_sources(self.sources), "pin")

    def test_element_takes_its_own_state_font_over_its_templates(self):
        out = self.render()
        self.assertIn('label = "Okay", source = "Blizzard_Test/Test.xml:12 (inherits WhiteButtonTemplate)", '
                      'normal = "GameFontHighlight", highlight = "GameFontHighlight", disabled = "GameFontDisableLarge" }', out)

    def test_template_row_resolves_the_template(self):
        out = self.render()
        self.assertIn('normal = "GameFontNormal", highlight = "GameFontHighlight", disabled = "GameFontDisableLarge" }', out)

    def test_row_the_xml_does_not_make_is_marked_missing(self):
        self.assertIn('label = "Gone", source = "only in Mainline", missing = true }', self.render())

    def test_font_flattens_its_inherits_and_family(self):
        out = self.render()
        self.assertIn('GameFontDisableLarge = { file = "Fonts\\\\FRIZQT__.TTF", height = 16, flags = "OUTLINE", '
                      'color = { 0.5, 0.5, 0.5, 1 }, shadowColor = { 0, 0, 0, 1 }, shadowOffset = { 1, -1 }, justifyH = "LEFT", '
                      'chain = "GameFontDisableLarge < GameFontNormal < SystemFont_Shadow_Med1"', out)
        self.assertIn('GameFontNormal = { file = "Fonts\\\\FRIZQT__.TTF", height = 12, color = "NORMAL_FONT_COLOR"', out)

    def test_unknown_element_line_stops_the_run(self):
        self.sources.write_text(SOURCES.replace("Test.xml:12", "Test.xml:3"))
        with self.assertRaises(SystemExit):
            self.render()


if __name__ == "__main__":
    unittest.main()
