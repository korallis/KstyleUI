# Wago Addons page

Paste the blocks below on [the create-project page](https://addons.wago.io/developers/projects/create). The research, the proposed TOC lines, and the owner's steps are in [RESEARCH.md](RESEARCH.md) and [CHECKLIST.md](CHECKLIST.md).

Wago's public project stores a display name, a summary, a markdown description, categories, a thumbnail, gallery images with a description each, and source, website and issues URLs. [docs.wago.io](https://docs.wago.io/) documents the version-upload API, not these page fields. The description format below is the markdown Wago already renders (see [BigWigs](https://addons.wago.io/addons/bigwigs)). There is no published character limit. A page the length of this description is inside what that site already shows.

The first gallery picture is in-game. The logo hero and the How to use it strip are Blender renders over an in-game screenshot and the addon's own windows. The loops and the HUD pictures are test renders of this addon over in-game screenshots.

## Project name

KstyleUI

## Summary

```
One dark forged UI for World of Warcraft: Forever. Pick Medallions or Frames for your HUD, get a class crest that lights up as you fight, and set it all up in one window.
```

## Description

The description field is markdown. Paste this. The block is [description.md](description.md) in its store form (store pictures, folds opened), regenerated with `python3 Tools/media/marketing.py --pages`; edit that file, not this block.

```markdown
![Blender render of the KstyleUI logo and wordmark over an in-game screenshot of the Medallions HUD](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/hero.jpg)

*Blender render of the logo over an in-game screenshot. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon.*

**Come say hi on Discord: [discord.gg/A5qqGZEXyN](https://discord.gg/A5qqGZEXyN).** That's the place for help or a bug report, and new stuff shows up there before it ships.

KstyleUI swaps the default UI for one dark forged style, the same on your bars, frames, bags and windows. It's made for World of Warcraft: Forever only, and setup is one window the first time you log in.

*The other pictures, apart from the How to use it strip, are test renders of the addon over my own in-game screenshots. Icons in these pictures are the optional AI-made icon pack, not art shipped in the addon.*

## What it looks like

![KstyleUI test render over an in-game screenshot of the Medallions HUD on a 1920 by 1080 screen](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/medallions.jpg)

**Medallions** puts you and your target in round medallions, with your class crest between your action bars.

![KstyleUI test render over an in-game screenshot of the Frames HUD on a 1920 by 1080 screen](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/frames.jpg)

**Frames** is the classic layout cleaned up, with your target stacked over you above the bars.

## What you can do

![KstyleUI test render over an in-game screenshot: a warlock's Curses burning down the crest ring as they tick](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/trackers.gif)

*No more little icons. Your buffs, procs, debuffs and cooldowns are part of the crest now: a war horn for warriors, Curses burning down the ring for warlocks, rakes tearing across it for cats.*

[![Play the clip: KstyleUI test render over an in-game screenshot: a rogue's crown of blades filling with combo points, then a finisher spending them](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/poster-crowns.jpg)](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/crowns.gif)

**Class crowns.** Combo points, stacks and charges fill a crown on the crest: blades for rogues, claws for cats, banners for warriors. I put way too much effort into shamans.

[![Play the clip: KstyleUI test render over an in-game screenshot: the crest catching fire on a big cooldown, then the glyph tide filling it](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/poster-effects.jpg)](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/effects.gif)

**Crest effects.** A big cooldown sets the crest on fire, your cast runs round the edge and the rim burns red in Execute range.

[![Play the clip: KstyleUI test render over an in-game screenshot: a target's cast bar naming who the spell is aimed at, then YOU](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/poster-casts.jpg)](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/casts.gif)

**Enemy casts.** The cast bar says who a spell is aimed at, or YOU, and shows whether you can kick it.

[![Play the clip: KstyleUI test render over an in-game screenshot: the action bars and player frame fading back out of combat, then back for a target](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/poster-rest.jpg)](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/rest.gif)

**Quiet at rest.** Out of combat your bars fade back so you can see the game. Target something and they're straight back.

[![Open the full picture: KstyleUI test render over an in-game screenshot of the raid frames: twenty tiles with missing health, debuffs, a dead and an offline member](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/poster-raid.jpg)](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/raid.jpg)

**Party and raid.** The same look, with the debuffs you can dispel up front.

[![Play the clip: KstyleUI test render over an in-game screenshot, with the game's own map art: a route to the Undercity by road and zeppelin, then the Nearest picker](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/poster-map.jpg)](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/map.gif)

**Map routes.** The map plans your route, zeppelins and the tram included, and finds the nearest innkeeper, bank or trainer.

Also: nameplates, a damage and threat meter, bags, tooltips, chat and skins for most of Blizzard's windows. Every piece can be switched off in `/kstyle`.

## How to use it

![Blender render of three steps: install, then the KstyleUI test renders of its setup window and its settings window](https://raw.githubusercontent.com/korallis/KstyleUI/main/docs/media/marketing/store/steps.jpg)

*Blender render of three forged plaques around test renders of the setup and settings windows.*

1. Install it with the CurseForge app, the Wago app or WowUp. By hand, unzip it into `World of Warcraft/_forever_/Interface/AddOns`.
2. Log in. Pick Medallions or Frames, then a layout: DPS, Tank, Healer, Birg or Light. Birg always uses Medallions. Choose your modules, then click **Apply** and **Reload**.
3. `/kstyle` opens the settings, `/kstyle layout` lets you move stuff and `/kb` binds your keys.

Using an AI assistant? `PLAYER_AGENT_GUIDE.md` in the addon's folder tells it how to change your settings safely.

The icon pack is optional and isn't an addon, so it's only on [GitHub](https://github.com/korallis/KstyleUI/releases/latest). The [icon pack guide](https://github.com/korallis/KstyleUI/blob/main/docs/icons.md) has the steps.
## Every module

Each module has its own switch in `/kstyle` and a README on GitHub with all its settings.

- [Unit frames](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_UnitFrames): player, target, focus, pet and boss frames, with portraits, cast bars and class resources.
- [Action bars](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_ActionBars): every bar with keybinds, cooldown sweeps, proc glows and mouseover fade.
- [Cooldowns](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Cooldowns): Blizzard's cooldown tracker, over your vitals.
- [Group frames](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_GroupFrames): party and raid frames up to 40, with roles, range fade and your dispels first.
- [Buffs and debuffs](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Auras): your own, in rows beside the map.
- [Nameplates](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Nameplates): health, cast bar, threat and your debuffs on each plate.
- [Combat text](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_CombatText): damage and heal numbers on your frames.
- [Minimap](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Minimap): a round or square map with zone and clock.
- [Chat](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Chat): tabs, copy chat and class colours.
- [Bags](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Bags): one combined bag and bank with search and sorting.
- [Tooltips](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Tooltips): quality and class colours, with optional spell and item IDs.
- [Data bars](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_DataBars): XP, reputation, the micro menu and a data strip.
- [Meters](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Meters): damage meter, threat meter and swing timer.
- [Window skins](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_Skins): the character sheet, spellbook, quest log, map and most other windows.
- [Quality of life](https://github.com/korallis/KstyleUI/tree/main/KstyleUI_QoL): fast loot, auto repair, quest hand-ins and the farthest camera.

`SETTINGS_REFERENCE.md` in the addon's folder lists every setting.

## Links

- Help, bug reports and news: [Discord](https://discord.gg/A5qqGZEXyN). For a bug, paste the report from About > Status in `/kstyle`.
- Source code: https://github.com/korallis/KstyleUI
## Credits

- Fonts, all under the SIL Open Font License 1.1, with their licence files in the addon's `Media/Fonts` folder: Cinzel, Alegreya Sans, Barlow Semi Condensed, Source Sans 3, Inter, PT Serif, EB Garamond and IM Fell. Some are adapted for the game's renderer and renamed, as the licence allows.
- The portraits, crests and textures are KstyleUI's own art. Some were made with AI image tools and the rest is drawn by the addon's code. Nothing is extracted or traced from the game. The scenery in the pictures is cropped from my own Forever screenshots, and none of it is AI-generated. The logo and the How to use it plaques are rendered in Blender from the addon's own fonts and colours.
- Zygor support and the hawk perches idea: Baine.
- By the KstyleUI authors. All rights reserved.
```

## Game version

Forever, patch 1.60.1. That is the only Forever patch [the game-data API](https://addons.wago.io/api/data/game) lists (`patches.forever` and `live_patches.supported_forever_patches`). Do not tick Retail or Classic. The packager sets `supported_forever_patches` on each upload. You only pick the flavor when the project is created, if the form asks.

## Categories

Wago has no separate tag field on a public project. It has categories, from [the category API](https://addons.wago.io/api/data/categories). Pick these. Unit Frames is the one to lead with. The others are the same four CurseForge is given, and the project model stores a list, so more than one is allowed.

- Unit Frames
- Action Bars
- Map & Minimap
- Bags & Inventory
- Quests & Leveling

## Licence

Same as the TOC: All Rights Reserved. [Plater's Wago page](https://addons.wago.io/addons/plater-nameplates) stores that as the licence URL `https://en.wikipedia.org/wiki/All_rights_reserved`. Use that URL if the form wants a link, or leave the URL empty and keep the sentence in the description. The sentence in the repository is "Copyright 2026 the KstyleUI authors. All rights reserved." Do not pick a permissive licence.

## Links to set on the project

- Source: https://github.com/korallis/KstyleUI
- Website: https://github.com/korallis/KstyleUI
- Issues (the support URL): https://discord.gg/A5qqGZEXyN

## Logo

`logo/wago-icon.png`

64×64 PNG, the same diamond, transparent outside it. [docs.wago.io](https://docs.wago.io/) does not publish an icon size. The thumbnail Wago serves for a project, measured from Plater's `thumbnail_image` on 2026-11-17, is 64×64 PNG, and the listing draws it at 64×64 CSS on a dark card (`bg-background-700`). A transparent diamond sits on that dark card the way the in-game icon sits on the UI. If the form refuses a file this small, upload `logo/curseforge-avatar.png` (400×400, the same drawing) and let Wago scale it.

## Gallery

[docs.wago.io](https://docs.wago.io/) does not publish a gallery pixel size. A live gallery, [LearnItAll](https://addons.wago.io/addons/learnitall/gallery), stores PNG and GIF files and a description on each, ten to a page. Use the same files as CurseForge, with the 5120-wide in-game screenshot halved to 2560×720.

Upload in this order. The gallery description is the caption.

| File | Pixels | Title | Caption |
| --- | --- | --- | --- |
| `gallery/01-in-game.jpg` | 2560×720 | Medallions on an ultrawide screen | In-game screenshot: the Medallions HUD on a 5120 by 1440 screen, in Shen'dar Village. Other players' names and chat are blurred. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/02-hero.jpg` | 1600×500 | KstyleUI | Blender render of the KstyleUI logo and wordmark over an in-game screenshot of the Medallions HUD. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/03-trackers.gif` | 640×496 | The crest comes alive | KstyleUI test render over an in-game screenshot: a warlock's Curses burn down the crest ring as they tick. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/04-medallions.jpg` | 1920×1125 | Medallions | KstyleUI test render over an in-game screenshot of the Medallions HUD on a 1920 by 1080 screen. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/05-frames.jpg` | 1200×704 | Frames | KstyleUI test render over an in-game screenshot of the Frames HUD on a 1920 by 1080 screen. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/06-crowns.gif` | 640×496 | Class crowns | KstyleUI test render over an in-game screenshot: a rogue's crown of blades fills with combo points, then a finisher slashes them out. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/07-effects.gif` | 640×496 | Crest effects | KstyleUI test render over an in-game screenshot: the crest catches fire on a big cooldown, then the glyph tide fills. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/08-casts.gif` | 640×211 | Who a cast is aimed at | KstyleUI test render over an in-game screenshot: the cast bar names who the spell is aimed at, then says YOU when it is aimed at you. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/09-rest.gif` | 640×209 | Quiet at rest | KstyleUI test render over an in-game screenshot: out of combat the bars fade back, then a target brings them straight back. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/10-raid.jpg` | 720×375 | Party and raid | KstyleUI test render over an in-game screenshot of the raid frames: missing health, debuffs, a dead and an offline member. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/11-map.gif` | 640×507 | Routes and nearest services | KstyleUI test render over an in-game screenshot with the game's map art: a route to the Undercity, then the Nearest picker. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |
| `gallery/12-steps.jpg` | 1600×520 | How to use it | Blender render of three steps: install, then KstyleUI test renders of its setup window and its settings window. Icons in this picture are the optional AI-made icon pack, not art shipped in the addon. |

The upload page for a project, once it exists, is `https://addons.wago.io/developers/projects/<slug>/gallery/create`.
