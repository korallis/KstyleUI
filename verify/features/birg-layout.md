# The Birg layout

This is the **Birg layout** row in [the feature map](../../docs/feature-map.md), with the rows of the looks it switches on, from **Thin-line unit frames** to **Pet frame at rest**. The statecharts are [setup.md](../../docs/statecharts/setup.md#the-birg-bundle) for its settings bundle and [hud-style.md](../../docs/statecharts/hud-style.md#a-layout-with-a-style-of-its-own-birg) for Birg under Frames. [`Core/Setup/README.md`](../../Core/Setup/README.md#own-layouts-birg) holds its places and rules.

## Sub-features

- The fourth layout card in setup step 3, and the same preset in Profiles > New profile from a preset. Picking it also picks Medallions.
- Birg's own places under Medallions: one centre line with the crest standing alone as a power orb, thin-line player and target frames either side of it, the pet and target of target under them, cooldown medals split either side of the orb, a slim cast bar under it, a tray of the spells on cooldown at the bottom between two forged end caps, the experience line and a bare clock under the tray, a square map with the meter under it, buffs in the bottom right corner, bare chat, the party left of centre and the quest card top left.
- Auto aimed at 15/16 of a pixel per unit, inside Birg's own fit.
- The settings bundle: 74 module settings Birg writes over their defaults and marks, and gives back on leaving, keeping any value the player set.
- Birg under Frames: DPS in every place, size, slot and story card.
- The Edit Mode layout **KstyleUI Birg**.

## How to get to it (user POV)

`/kstyle setup`, step 3, the Birg card, then Apply and Reload. Each look stays a setting on its module's page: Unit Frames > Thin-line frames, Crest > What the crest shows (Power readout, Class energy, Level badge), Cooldowns > Essential cooldowns > Centre gap, Cooldowns > Utility cooldowns > Only while cooling and Tray frame, Minimap > Minimap frame > Square, no frame, and the rest in the feature map rows. A value you set by hand stays through a reload, a profile switch and a round trip through Frames. A round trip to another layout keeps it only when it differs from the setting's default: a look switched off where off is the default (Thin-line frames, Power readout, Class energy, Only while cooling, Tray frame) is forgotten, and picking Birg again switches it on. Picking DPS, Tank, Healer or the Light setup gives every look back.

## Driving it with the render and regression harnesses

The scene `hud_reference` draws Birg's own reference fight (a level 36 hunter and pet against an elite, in a party of five) when `RENDER_LAYOUT=Birg`:

```bash
RENDER_SCREEN=1920x1080 RENDER_SIZE=auto RENDER_LAYOUT=Birg RENDER_HUD_STYLE=Medallions \
  bash Tools/render/shoot.sh hud_reference --ppu 1 --strict \
  --out "$HOME/.cache/kstyleui-verify/hud_reference_birg_1920x1080.png"
echo "exit=$?"
```

The observable end state: exit 0. The PNG shows the orb in the middle of the screen with your power as a number and the energy light round it, the player's line and portrait left of it with the level badge, the target's line and portrait right of it with its health badge and its debuffs outside the disc, two cooldown medals each side of the orb, the cast bar under it, and at the bottom the tray between its two caps over the clock. No action bar shows. Add `RENDER_REST=rest` for the clean screen at rest, `RENDER_EXTRA_BARS=rows` for bars 4 and 5 stacked on bars 1 and 2, and screens from 1280x720 to 5120x1440 with `RENDER_ARRANGEMENT=centred` or `spread`; `--ppu` is the screen's height over 1080. `RENDER_HUD_STYLE=Frames` draws DPS's places, by design.

The setup card:

```bash
RENDER_SUBJECT=setup RENDER_SETUP_STEP=3 RENDER_SETUP_PICK=Birg \
  bash Tools/render/shoot.sh options_setup --strict \
  --out "$HOME/.cache/kstyleui-verify/options_setup_birg.png"
echo "exit=$?"
```

It shows five cards (DPS, Tank, Healer, Birg, Light) with Birg picked, and under them Birg's big Medallions picture captioned **Showing: Birg**.

Prove behaviour without pixels. The feature map row names the full set. Start with:

```bash
lua5.1 Tools/regression/test-layout-birg.lua
echo "exit=$?"
lua5.1 Tools/regression/test-setup-bundle.lua
echo "exit=$?"
lua5.1 Tools/regression/test-birg-switch.lua
echo "exit=$?"
lua5.1 Tools/regression/test-layout-roles-frozen.lua
echo "exit=$?"
```

Each prints its own ok line and exits 0. `test-layout-birg` holds the places, the fit and Auto on the ten test screens, Centred and Spread. `test-setup-bundle` holds the bundle's rows, marks and journeys. `test-birg-switch` and its twins hold DPS, Tank, Healer and Light whole after Birg is picked and left, in and out of combat. `test-layout-roles-frozen` holds every role answer as it was before Birg was built. `test-birg-inert` holds a fresh DPS, Tank, Healer or Light profile, under each style, with every bundle key at its default (Light under Medallions excepted: it sets Join bars 1 and 2 in the slab off and the crest Free to move, as it did before Birg) and the files the Birg steps added (the bundle, the crest's power readout and class energy, the tray, the line frames) owning no object, script, event, hook, ticker or extra callback. It does not cover a setting added to an existing file, nor a look turned off after Birg was worn; check 25 in [the in-game checklist](../../docs/TESTING.md#birg-layout) covers those. `test-birg-frames*` hold Birg under Frames to DPS. `test-setup-birg-controls` and its twins hold the Keyboard or Gamepad set through Birg; `test-setup-birg-window` and `-captions` hold the setup window's diagram, hint and captions.

## Gotchas

- Writing `Layout.preset = "Birg"` into a profile does not wear the bundle: only Setup's Apply does. A journey that seeds the profile by hand must run `Setup.Apply` with Birg picked, or it proves Birg's places without its looks, which overlap.
- `RENDER_HUD_STYLE=Frames` with `RENDER_LAYOUT=Birg` draws DPS. That is Birg under Frames, not a broken harness.
- A strict render that exits 3 only on "not in the atlas cache" guards needs the atlas cache filled from the game client (`python3 Tools/render/atlas.py fetch --scan`, [the render README](../../Tools/render/README.md)); it is not a Birg defect.
- Headless renders draw every texture, so they cannot show a texture left undrawn on first show, nor taint. Those checks are the client checks in [the in-game checklist](../../docs/TESTING.md#birg-layout), untested until the testers' pass on `staging`.
