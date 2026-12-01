# Published picture inventory

One master description ([docs/store/description.md](../store/description.md)) makes the README, CurseForge and Wago pages through `python3 Tools/media/marketing.py --pages`. Every picture on them is listed here. Each picture comes in two formats: `marketing/web/` holds the README's WebP stills and animated AVIF loops: the pictures shown on the README load from the branch being read, while each poster opens its loop from one pinned commit (below), and `marketing/store/` holds the same pictures as JPEG stills and GIF loops for CurseForge and Wago, which read them from `main`. Filenames are relative to `docs/media/`.

| Picture | What it is | Made by |
| --- | --- | --- |
| marketing/{web,store}/hero | Blender render: the forged 3D logo and wordmark over a real in-game screenshot (a crop of readme/game_medallions_hero.jpg) | `Tools/media/blender/stage.py`, `marketing.py` |
| marketing/{web,store}/steps | Blender render: three forged plaques holding the logo and the addon's own setup and settings windows (`Tools/render/shoot.sh gallery_setup` and `gallery_options`), mapped unlit | `Tools/media/blender/stage.py`, `marketing.py` |
| marketing/social-preview.jpg | Blender render: the logo and wordmark over the same screenshot, at GitHub's 1280 by 640 link preview size; uploaded by hand in the repository settings, not shown on a page | `Tools/media/blender/stage.py`, `marketing.py` |
| marketing/{web,store}/medallions | Test render over the real forest plate (readme/hud_1080.jpg): the whole Medallions HUD at 1920 by 1080 | `readme.py`, `marketing.py` |
| marketing/{web,store}/frames | Test render over the real forest plate (readme/hud_frames_1080.jpg): the Frames HUD at 1920 by 1080 | `readme.py`, `marketing.py` |
| marketing/{web,store}/raid | Test render over the real forest-mac plate (readme/frame_raid.jpg): the raid frames | `readme.py`, `marketing.py` |
| marketing/{web,store}/trackers | Test render over the real forest plate: warrior, warlock and cat druid crests playing their stories; the loop that plays when the page opens | `marketing.py --clips` (`Tools/render/clip.lua`) |
| marketing/{web,store}/effects | Test render over the real forest plate: cooldown fire, glyph tide, cast ring, kill window and target lock | `marketing.py --clips` (`Tools/render/clip.lua`) |
| marketing/{web,store}/crowns | Test render over the real forest plate: rogue blades and cat druid claws, gain to spend | `marketing.py --clips` |
| marketing/{web,store}/casts | Test render over the real forest plate: the target's cast bar naming its target, YOU, a shield and the interrupt mark | `marketing.py --clips` |
| marketing/{web,store}/rest | Test render over the real forest plate: the bars fading back at rest, then back for a target | `marketing.py --clips` |
| marketing/{web,store}/map | Test render over the real forest plate, with the client's own map art: a route by road and zeppelin, then the Nearest picker | `marketing.py --clips` (`RENDER_MAP_ART`) |
| marketing/{web,store}/poster-* | A small still of each loop (and of the raid frames) with a source label and, for a loop, a Play mark; the README and store rows show it and link it to its loop | `marketing.py` |

The map loop needs the client's Kalimdor map art (`RENDER_MAP_ART`), which the machine that made this set lacked, so its two frames were taken from the earlier 800-pixel GIF render, which this set replaced.

The README's poster links open each loop at raw.githubusercontent.com, because GitHub's file viewer shows no AVIF. They name the full id of the last commit that changed `marketing/web/`, so a README read on any branch, tag or old commit opens the loops it was made with. After changing the README's pictures, commit them, then run `--pages` again so the links name that commit; `Tools/tests/test_marketing.py` fails until they do. The store GIFs keep one beat of each loop (`STORE_CUT`, five seconds at most) at 640 pixels wide; the AVIF loops keep the whole story. `Tools/tests/test_marketing.py` holds the size budgets: the README loads at most 600 KB of pictures when it opens.

The store gallery (`docs/store/gallery/`) holds the in-game screenshot, the store pictures and the full-size HUD renders, in upload order.

Rebuild everything with `python3 Tools/render/readme.py && RENDER_MAP_ART=<map art> python3 Tools/media/marketing.py --clips --pages`; `--clips` with no names renders every loop, and stops at the map without `RENDER_MAP_ART`. Without the map art, name the other loops instead, `python3 Tools/media/marketing.py --clips trackers effects crowns casts rest --pages`, which leaves the map loop and its poster as they are. The stills need Blender 5.3 (set `BLENDER` to its binary when it is not on the path); the loops need LuaJIT and Chrome (set `CHROME` to its binary). Every run renders every frame it names fresh from the tree it runs in, so nothing stale is reused. `python3 Tools/media/marketing.py --clips trackers effects --no-stills` retakes the two crest stories alone: `Tools/render/clip.lua` plays each segment in `marketing.DRIVEN` on one moving clock.
Every test render carries a visible source label inside the picture and in its alt text; every Blender render says so in its alt text and caption. The stills of test renders, and the gallery's copies of them, carry the same label on a band under the picture. The page's note above the loops and every gallery caption disclose the optional AI-made icon pack.
Plate crops and the in-game capture wish list are in [PROVENANCE.md](plates/PROVENANCE.md).
