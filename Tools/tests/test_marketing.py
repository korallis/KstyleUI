import importlib.util
import hashlib
import json
import os
import re
import subprocess
import unittest
from pathlib import Path
from subprocess import CompletedProcess
from tempfile import TemporaryDirectory
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
MARKETING = ROOT / "docs" / "media" / "marketing"
WEB, STORE = MARKETING / "web", MARKETING / "store"
MASTER = ROOT / "docs" / "store" / "description.md"
RAW = "https://raw.githubusercontent.com/korallis/KstyleUI/main/"
# README poster links open each loop on the raw file host at one full commit id, so a README read on any branch, tag or
# old commit opens the loops it was made with.
POSTER_HOST, COMMIT = r"https://raw\.githubusercontent\.com/korallis/KstyleUI/{}/", "[0-9a-f]{40}"
DISCORD = "https://discord.gg/A5qqGZEXyN"
ICON_RELEASES = "https://github.com/korallis/KstyleUI/releases/latest"  # the one allowed releases link: the icon pack's page, never a file
GIF_CAP = 2_500_000  # CurseForge silently rejects a 3.8 MB GIF; keep well under its 3 MB
SUMMARY = ("One dark forged UI for World of Warcraft: Forever. Pick Medallions or Frames for your HUD, get a class crest "
           "that lights up as you fight, and set it all up in one window.")

try:
    from PIL import Image
except ImportError:  # pragma: no cover - depends on the machine
    Image = None


def load_marketing():
    spec = importlib.util.spec_from_file_location(
        "marketing", ROOT / "Tools" / "media" / "marketing.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


M = load_marketing()


def image_sources(page):
    """Every picture a page loads when it opens, as a path under the repository: markdown images and <img> tags,
    never a link's target."""
    sources = re.findall(r"!\[[^\]]*\]\(([^)\s]+)\)", page) + re.findall(r'<img src="([^"]+)"', page)
    return [ROOT / source.removeprefix(RAW) for source in sources if not source.startswith("https://img.shields.io/")]


def link_targets(page):
    targets = [target.removeprefix(RAW).split("?")[0] for target in
               re.findall(r"\]\(([^)\s]+)\)\s*$", page, re.M) + re.findall(r'<a href="(?:' + POSTER_HOST.format(COMMIT) + r')?(docs/[^"]+)"', page)]
    return [ROOT / target for target in targets if Path(target).suffix in (".avif", ".gif", ".webp", ".jpg")]


def fenced_description(path):
    text = path.read_text(encoding="utf-8")
    start = text.index("```markdown\n") + len("```markdown\n")
    end = text.index("\n```", start)
    return text[start:end]


class MarketingImages(unittest.TestCase):
    def web_names(self):
        return ({f"{name}.webp" for name in M.STILLS} | {f"{name}.avif" for name in (*M.CLIPS, *M.DRIVEN)}
                | {f"poster-{name}.webp" for name in M.POSTERS})

    def store_names(self):
        return ({f"{name}.jpg" for name in M.STILLS} | {f"{name}.gif" for name in (*M.CLIPS, *M.DRIVEN)}
                | {f"poster-{name}.jpg" for name in M.POSTERS})

    def test_folders_hold_exactly_the_script_outputs(self):
        self.assertEqual({p.name for p in MARKETING.glob("*") if p.is_file()}, {M.SOCIAL.name})
        self.assertEqual({p.name for p in WEB.glob("*")}, self.web_names())
        self.assertEqual({p.name for p in STORE.glob("*")}, self.store_names())
        self.assertEqual({p.name for p in MARKETING.glob("*") if p.is_dir()}, {"web", "store"})

    def test_formats_and_widths(self):
        if Image is None:
            self.skipTest("Pillow")
        for name, (_, width) in M.STILLS.items():
            for path, fmt in ((WEB / f"{name}.webp", "WEBP"), (STORE / f"{name}.jpg", "JPEG")):
                with Image.open(path) as image:
                    self.assertEqual((image.format, image.width), (fmt, width), path.name)
            source = M.STILLS[name][0]
            if not source.startswith("stage:"):  # a test render carries its source label on a band under it
                with Image.open(ROOT / "docs/media" / source) as raw, Image.open(WEB / f"{name}.webp") as image:
                    band = image.height - round(raw.height * width / raw.width)
                    shown = M.PAIR_SHOWN if name in M.paired() else width
                    # The band holds the label's lettering; 20 drawn pixels fits 13-pixel text.
                    self.assertGreaterEqual(band * shown / width, 20, name)
        for name in M.POSTERS:
            for path in (WEB / f"poster-{name}.webp", STORE / f"poster-{name}.jpg"):
                with Image.open(path) as image:
                    self.assertEqual(image.width, M.POSTER_WIDTH, path.name)
        with Image.open(M.SOCIAL) as image:
            self.assertEqual(image.size, (1280, 640), "GitHub's recommended link preview size")
        self.assertLess(M.SOCIAL.stat().st_size, 1_000_000, "GitHub refuses a link preview picture of 1 MB or more")

    def test_loops_are_animated_one_width_and_the_store_ones_short(self):
        for name in (*M.CLIPS, *M.DRIVEN):
            self.assertLessEqual((STORE / f"{name}.gif").stat().st_size, GIF_CAP, name + ": fix: shorten its STORE_CUT")
        if Image is None:
            self.skipTest("Pillow")
        for name in (*M.CLIPS, *M.DRIVEN):
            with Image.open(WEB / f"{name}.avif") as image:
                self.assertEqual(image.format, "AVIF", name)
                self.assertGreater(image.n_frames, 1, name)
                self.assertEqual(image.width, M.CLIP_WIDTH + 32, name)
            with Image.open(STORE / f"{name}.gif") as image:
                self.assertEqual(image.width, M.STORE_LOOP_WIDTH, name)
                self.assertGreater(image.n_frames, 1, name)
                total = 0
                for frame in range(image.n_frames):
                    image.seek(frame)
                    self.assertGreaterEqual(image.info["duration"], 1000 // M.DRIVE_FPS if name in M.DRIVEN else M.FRAME_MS, name)
                    total += image.info["duration"]
                self.assertLessEqual(total, M.STORE_SECONDS * 1000, name + ": fix: shorten its STORE_CUT")

    def test_clip_frames_render_strict_over_a_real_plate(self):
        with TemporaryDirectory() as work, \
                patch.object(M.subprocess, "run", return_value=CompletedProcess([], 3, "", "")) as run:
            with self.assertRaises(SystemExit):
                M.clip_frame(Path(work), "hud_rogue_mac", {}, M.CREST, False)
        cmd, env = run.call_args.args[0], run.call_args.kwargs["env"]
        self.assertIn("--strict", cmd)
        backdrop = cmd[cmd.index("--backdrop") + 1]
        self.assertEqual(Path(backdrop), M.PLATES / "forest-1080.jpg",
                         "Fix: clips render over a real docs/media/plates crop, never the mockup plate")
        self.assertEqual(env["KSTYLEUI_PLATE"], backdrop)

    def test_every_picture_a_page_names_exists_and_every_picture_is_named(self):
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        store = M.render(MASTER.read_text(encoding="utf-8"), "store")
        for page, folder, names in ((readme, WEB, self.web_names()), (store, STORE, self.store_names())):
            named = image_sources(page) + link_targets(page)
            for path in named:
                self.assertTrue(path.is_file(), f"{path} is named but missing")
            self.assertEqual({path.name for path in named if path.parent == folder}, names)

    def test_poster_links_open_their_own_file_and_say_what_a_click_does(self):
        """GitHub's file viewer shows no AVIF, and a ?raw=true link clicked on the README page opens an error page,
        so the README links each poster to its file on raw.githubusercontent.com, where it plays. The poster is the
        link's only content, so its alt names the action for screen readers."""
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        rows = re.findall(r'<a href="' + POSTER_HOST.format(f"({COMMIT})") + r'(docs/media/marketing/web/([a-z]+)\.(avif|webp))"><img '
                          r'src="docs/media/marketing/web/poster-([a-z]+)\.webp" width="\d+" alt="([^"]+)"', readme)
        rows = [(target, ext, poster, alt) for _, _, target, ext, poster, alt in rows]
        store = M.render(MASTER.read_text(encoding="utf-8"), "store")
        rows += [(target, ext, poster, alt) for alt, poster, target, ext in re.findall(
            r"\[!\[([^\]]+)\]\(" + re.escape(RAW) + r"docs/media/marketing/store/poster-([a-z]+)\.jpg\)\]\("
            + re.escape(RAW) + r"docs/media/marketing/store/([a-z]+)\.(gif|jpg)\)", store)]
        self.assertEqual(sorted(poster for _, _, poster, _ in rows), sorted([*M.POSTERS] * 2))
        for target, ext, poster, alt in rows:
            self.assertEqual(target, poster, "Fix: each poster links to its own loop or still")
            loop = M.POSTERS[poster] is not None
            self.assertEqual(ext in ("avif", "gif"), loop, poster)
            self.assertTrue(alt.startswith("Play the clip: " if loop else "Open the full picture: "), alt)

    def test_poster_links_open_the_readmes_own_pictures(self):
        """The owner chose to keep each README's poster clips matched to its own pictures: every link names one
        commit, kept by a readme-media tag, whose files equal the README's."""
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        links = re.findall(r'<a href="' + POSTER_HOST.format(f"({COMMIT})") + r'(docs/media/marketing/web/[a-z]+\.(?:avif|webp))"', readme)
        self.assertEqual(len(links), len(M.POSTERS))
        commit = links[0][0]
        self.assertEqual({c for c, _ in links}, {commit}, "Fix: every poster links to the same commit")
        if subprocess.run(["git", "cat-file", "-e", f"{commit}^{{commit}}"], cwd=ROOT, capture_output=True).returncode:
            shallow = subprocess.run(["git", "rev-parse", "--is-shallow-repository"], cwd=ROOT,
                                     capture_output=True, text=True).stdout.strip() == "true"
            if shallow:
                self.skipTest("a shallow clone holds no history to compare the pinned pictures with")
            self.fail(f"{commit} is missing: fetch the readme-media tags, or tag and push the commit the links name")
        for _, path in links:
            pinned = subprocess.run(["git", "show", f"{commit}:{path}"], cwd=ROOT, capture_output=True).stdout
            self.assertEqual(pinned, (ROOT / path).read_bytes(),
                             f"Fix: tag the commit holding the new {path}, set MEDIA_COMMIT to it and rerun --pages")

    def test_pages_stay_light(self):
        """The owner asked for "highly optimised" pages: GitHub fetches every README picture as the page opens, so
        one loop plays and each other loop waits behind a poster."""
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        shown = image_sources(readme)
        self.assertEqual([path.name for path in shown if path.suffix == ".avif"], [f"{M.OPEN_LOOP}.avif"])
        self.assertLessEqual(sum(path.stat().st_size for path in shown), 600 * 1024)
        self.assertLessEqual((WEB / f"{M.OPEN_LOOP}.avif").stat().st_size, 400 * 1024)
        for path in shown:
            if path.name.startswith("poster-"):
                self.assertLessEqual(path.stat().st_size, 30 * 1024, path.name)
            elif path.suffix == ".webp":
                self.assertLessEqual(path.stat().st_size, 150 * 1024, path.name)
        store = image_sources(M.render(MASTER.read_text(encoding="utf-8"), "store"))
        self.assertEqual([path.name for path in store if path.suffix == ".gif"], [f"{M.OPEN_LOOP}.gif"])
        self.assertLessEqual(sum(path.stat().st_size for path in store), 1536 * 1024)

    def test_published_render_inputs_never_use_the_mockup_plate(self):
        spec = importlib.util.spec_from_file_location("readme_media", ROOT / "Tools/render/readme.py")
        readme = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(readme)
        manifest = json.loads((M.PLATES / "manifest.json").read_text(encoding="utf-8"))
        calls = []
        with patch.object(readme, "run", side_effect=lambda cmd, env=None: calls.append((cmd, env))), \
                patch.dict(os.environ, {"KSTYLEUI_PLATE": "/internal/mockup/clean.png"}):
            readme.render_all(str(M.PLATES), set(readme.picture_names()))
        self.assertEqual(len(calls), len(readme.RENDERS))
        for cmd, env in calls:
            self.assertIn("--out", cmd, "Fix: every published render needs an explicit PNG output path, including galleries")
            self.assertIn("--backdrop", cmd, "Published pictures must use real scenery, not flat or mockup backdrops")
            backdrop = cmd[cmd.index("--backdrop") + 1]
            self.assertIn(backdrop, [readme.bash_path(M.PLATES / name) for name in manifest],
                          "Fix: pass an explicit real docs/media/plates crop for every published picture")
            self.assertEqual(readme.bash_path(env["KSTYLEUI_PLATE"]), backdrop,
                             "Fix: standins.py must receive the same real plate as the published render")
        for name, entry in manifest.items():
            self.assertEqual(hashlib.sha256((M.PLATES / name).read_bytes()).hexdigest(), entry["sha256"], name)
            self.assertIn(entry["source"], ("game_03.png", "game_09.png"))
        # Every picture the pages and the gallery take from docs/media is one of those renders, a preserved game
        # capture, a loop or a Blender render.
        known = ({"readme/" + name + ".jpg" for name in readme.picture_names()}
                 | {"readme/" + p.name for p in M.README_MEDIA.glob("game_*")}
                 | {f"marketing/store/{name}" for name in self.store_names()})
        inputs = {source for source, _ in M.STILLS.values() if not source.startswith("stage:")} | {
            source for _, source, _ in M.GALLERY}
        self.assertTrue(inputs <= known, inputs - known)

    def test_scenery_plate_crops_avoid_recorded_source_ui(self):
        spec = importlib.util.spec_from_file_location("plates", ROOT / "Tools/media/plates.py")
        plates = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(plates)
        manifest = json.loads((M.PLATES / "manifest.json").read_text(encoding="utf-8"))
        for name, entry in manifest.items():
            self.assertEqual(tuple(entry["crop"]), plates.SPECS[name][1],
                             "Fix: regenerate the plate manifest with python Tools/media/plates.py")
            if name == "minimap.png":  # This map stand-in intentionally captures UI, not scenery.
                continue
            left, top, right, bottom = entry["crop"]
            self.assertTrue(0 <= left < right <= 5120 and 0 <= top < bottom <= 1440, name)
            for label, (x1, y1, x2, y2) in plates.UI_REGIONS[entry["source"]].items():
                overlaps = max(left, x1) < min(right, x2) and max(top, y1) < min(bottom, y2)
                self.assertFalse(overlaps,
                                 f"{name} includes {entry['source']} {label}; fix: recrop outside the recorded UI regions and run python Tools/media/plates.py")

    def test_gallery_matches_the_store_pictures(self):
        self.assertEqual({p.name for p in M.GALLERY_DIR.glob("*.*")}, {name for name, _, _ in M.GALLERY})
        for name, source, width in M.GALLERY:
            path = M.GALLERY_DIR / name
            if width is None and source not in M.TEST_RENDERS:
                self.assertEqual(path.read_bytes(), (ROOT / "docs/media" / source).read_bytes(), name)
            if path.suffix == ".gif":
                self.assertLessEqual(path.stat().st_size, GIF_CAP, name)

    def test_picture_alt_text_names_the_source(self):
        master = MASTER.read_text(encoding="utf-8")
        alts = re.findall(r"!\[([^\]]+)\]\((?:pic|loop):([a-z]+)\)", master)
        alts += [(alt, spec.split(":")[1]) for spec, alt in re.findall(r"(?:::row |::pair | \|\| )((?:pic|loop):[a-z]+) \| ([^|]+) \|", master)]
        self.assertEqual(sorted(name for _, name in alts), sorted({*M.STILLS, *M.CLIPS, *M.DRIVEN}))
        for alt, name in alts:
            blender = M.STILLS.get(name, ("",))[0].startswith("stage:")
            label = "blender render" if blender else "test render over an in-game screenshot"
            self.assertIn(label, alt.lower(), name)
        for name, alt in M.STORE_ALT.items():
            self.assertIn(name, M.STORE_CUT)
            self.assertIn("test render over an in-game screenshot", alt.lower(), name)
            self.assertIn(alt, M.render(master, "store"), name)

    def test_pictured_icon_pack_is_disclosed(self):
        notice = "Icons in {} are the optional AI-made icon pack, not art shipped in the addon."
        master = MASTER.read_text(encoding="utf-8")
        top = master.split("\n## ", 1)[0]
        self.assertIn(notice.format("this picture"), top, "Fix: caption the hero with the notice")
        self.assertIn(notice.format("these pictures"), top, "Fix: put the notice in the note above the first test render")
        for store in ("curseforge.md", "wago.md"):
            for line in (MASTER.parent / store).read_text(encoding="utf-8").splitlines():
                if line.startswith("| `gallery/"):
                    self.assertIn(notice.format("this picture"), line, store + ": " + line)


class MasterDescription(unittest.TestCase):
    def test_discord_invite_leads_the_page(self):
        top = MASTER.read_text(encoding="utf-8").split("\n## ", 1)[0]
        self.assertIn(DISCORD, top, "Fix: put the Discord invite " + DISCORD + " right under the hero in "
                      "docs/store/description.md, before the first ## heading, then run marketing.py --pages")

    def test_published_prose_has_no_windows_mojibake(self):
        for path in (MASTER, ROOT / "README.md", ROOT / "Tools/render/README.md",
                     ROOT / "docs/store/curseforge.md", ROOT / "docs/store/wago.md"):
            text = path.read_text(encoding="utf-8")
            for marker in ("\u00c3\u2014", "\u00e2\u20ac", "\u00c2\u00a0"):
                self.assertNotIn(marker, text, str(path) + ": read and write these docs with encoding='utf-8', not Windows cp1252")

    def test_page_has_four_sections_in_order(self):
        """What it is (above the first heading), what it looks like, what you can do and how to use it."""
        headings = re.findall(r"^## (.+)$", MASTER.read_text(encoding="utf-8"), re.M)
        self.assertEqual(headings[:3], ["What it looks like", "What you can do", "How to use it"])

    def test_icon_pack_line_sits_in_how_to_use_it(self):
        master = MASTER.read_text(encoding="utf-8")
        self.assertLess(master.index("## How to use it"), master.index(ICON_RELEASES))
        self.assertLess(master.index(ICON_RELEASES), master.index("## Links"))

    def test_page_stays_short_and_in_the_owners_voice(self):
        master = MASTER.read_text(encoding="utf-8")
        shown = master.split("<details>", 1)[0]
        prose = re.sub(r"!\[[^\]]*\]\([^)]*\)|(?:pic|loop):[a-z]+ \| [^|]+ \|", "", shown)
        self.assertLessEqual(len(prose.split()), 800, "Fix: the owner asked for a short page; fold detail in <details>")
        pictures = len(re.findall(r"!\[|(?:pic|loop):[a-z]+ \|", master))
        self.assertLessEqual(pictures, 16, "Fix: one picture or loop per feature")
        for tell in ("\u2014", "Elevate", "Seamless", "Unleash", "Whether you"):
            self.assertNotIn(tell, master, "Fix: write it the way the owner talks, without " + repr(tell))

    def test_curseforge_and_wago_blocks_are_the_master_for_stores(self):
        store = M.render(MASTER.read_text(encoding="utf-8"), "store")
        self.assertNotIn("<", store, "Fix: the store pages get markdown only; render() turns rows and folds into it")
        for rel in ("docs/store/curseforge.md", "docs/store/wago.md"):
            block = fenced_description(ROOT / rel)
            self.assertEqual(block, store, rel + ": fix: run python3 Tools/media/marketing.py --pages")
            for url in re.findall(r"https?://[^\s)]+", block):
                self.assertTrue("/releases" not in url or url == ICON_RELEASES, url)
                self.assertFalse(url.split("?")[0].lower().endswith(".zip"), url)

    def test_master_has_no_download_link_and_does_not_repeat_the_summary(self):
        master = MASTER.read_text(encoding="utf-8")
        for url in re.findall(r"https?://[^\s)]+", master):
            self.assertTrue("/releases" not in url or url == ICON_RELEASES, url)
            self.assertFalse(url.split("?")[0].lower().endswith(".zip"), url)
        self.assertNotIn(SUMMARY, master)
        first_text = next(line for line in master.splitlines() if line and not line.startswith("!["))
        self.assertNotEqual(first_text.strip("* "), SUMMARY)

    def test_readme_is_the_master_for_github_plus_extras(self):
        github = M.render(MASTER.read_text(encoding="utf-8"), "github")
        expected = M.README_HEADER + github + "\n" + M.README_FOOTER
        self.assertEqual((ROOT / "README.md").read_text(encoding="utf-8"), expected,
                         "Fix: run python3 Tools/media/marketing.py --pages")
        self.assertNotIn("](pic:", github)
        self.assertNotIn("::", github)

    def test_links_and_credits_come_last(self):
        master = MASTER.read_text(encoding="utf-8")
        self.assertLess(master.index("## How to use it"), master.index("## Links"))
        self.assertLess(master.index("## Links"), master.index("<summary>Credits</summary>"))


if __name__ == "__main__":
    unittest.main()
