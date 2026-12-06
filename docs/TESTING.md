# How to test KstyleUI in game

This guide takes you through the first in-game test of the whole suite: install, first login, a check of each module, the spikes, the restriction and taint settings, and how to hand the results back. Every module was built and tested offline first. This session is the first time the code meets the live Forever client, so expect a few Lua errors. Each one you send back is one the agent can fix.

You need about two hours for the core and modules, plus a dungeon run and, if you can, a battleground for the group checks.

## Before you start

- Quit World of Warcraft. A newly linked addon loads only after a full restart, not after `/reload`.
- Have a level 60 character of a class that pages its action bar (warrior, rogue or druid), a character below level 60 for the XP bar, and a hunter or warlock for the pet bar checks if you have one.
- Install an error catcher such as BugSack and BugGrabber if you do not have one. KstyleUI also logs every error it catches to its devlog.

## Audit finish checklist (Z4-Z6, owner in the live client)

These checks close the finish plan after the harness work; leave each box open
until its client evidence is saved. Record the addon commit, Forever build,
date, hardware, resolution, UI scale, HUD style and motion setting with every
capture or measurement. Harness renders do not complete this checklist.

- [ ] **Z4: current-build captures.** Capture Medallions, Frames, a party, a raid of
  25, three skinned windows, Options and setup, each over dark and bright ground.
  Retake the three effect GIFs at 60 fps. Save the originals and the capture
  settings together.
- [ ] **Z1/A7: real dispel.** Check a
  real Magic dispel in game: its wash must leave the name and health figure
  readable, matching the Options sample's corrected 16% wash. The corrected
  gallery currently exposes a separate opaque live-aura wash; fix and verify
  that path before replacing `docs/media/readme/frame_raid.jpg`.
- [ ] **Z5: repeat the three-family audit.** Give the current in-game capture
  set to all three model families, retain their reports, fix what they find and
  repeat against fresh captures until no model asks for a change.
- [ ] **Z6: client acceptance matrix.** At 1920x1080, 3456x2234 and 5120x1440,
  run Full, Calm and Off, solo, in groups of 5, 25 and 40, and with twenty
  nameplates where feasible. For each feasible combination, perform three
  repeats of 30 seconds of settled idle and 60 seconds of representative
  combat; mark unavailable combinations with the reason.
- [ ] **Z6: measurements and limits.** Record p50, p95 and p99 frame time,
  per-addon memory after garbage collection, lifecycle peaks and addon CPU.
  Name each measuring tool, sampling method and its limits; record unavailable
  metrics rather than substituting average FPS for percentiles. Compare Full
  with Off under matching conditions: the proposed budget on Beast is at most
  0.5 ms added at p95. Report each repeat and the comparison.
- [ ] **Z6: model fallback.** Exercise all nine class model IDs, including an
  unavailable or refused model, and verify that the 2D fallback is immediate.
- [ ] **Z6: owner acceptance.** After real play, re-score the same four lenses:
  aesthetics, effects, player value and performance; retain the scores and any
  remaining changes with the evidence.

## Install the addons

The game runs the addons from your clone at `~/KstyleUI`, on the `staging` branch. A script links each addon folder in the clone into the game's AddOns folder, so the game loads whatever the clone holds. Agents work in their own folders and never change your clone. Run each command in **Terminal**.

1. Fetch the latest code:

	```bash
	git -C ~/KstyleUI fetch origin
	```

2. Switch your clone to `staging`. If it is already on `staging`, git prints `Already on 'staging'` and changes nothing.

	```bash
	git -C ~/KstyleUI switch staging
	```

3. Bring the clone up to date:

	```bash
	git -C ~/KstyleUI pull --ff-only
	```

4. Link the addons into the game:

	```bash
	bash ~/KstyleUI/Tools/dev/link-addons.sh --spike
	```

	You see one `link` or `ok` line per addon, each naming `/_forever_/Interface/AddOns/<addon>`. `--spike` also links the spike addon from `Tools/spikes/KstyleUI_Spike`. Leave it out if you only want KstyleUI. To see what the script would do without changing anything, add `--dry-run`.

5. Start World of Warcraft: Forever.

Later, to get new fixes into the game, run `git -C ~/KstyleUI pull --ff-only` and type `/reload`.

## Enable the addons

On the character screen, click **AddOns**. KstyleUI's addons are grouped under **KstyleUI**. Tick all of them:

| Addon | What it is |
| --- | --- |
| KstyleUI | The core: theme, scale, Layout Mode, first-run setup, `/kstyle` |
| KstyleUI Options | The settings window. It loads when you first open it. |
| KstyleUI Unit Frames, Group Frames, Action Bars, Cooldowns, Auras, Nameplates, Combat Text, Minimap, Chat, Bags, Tooltips, Data Bars, Meters, Skins | One addon per module |
| KstyleUI Spike | Only if you linked it with `--spike`. It answers the open questions about the client. |

A module whose addon is not ticked cannot be switched on. Its switch in the setup shows as unavailable.

## Turn on the logs before you log in

Type these in chat once you are in the world. Each setting is saved, so it stays on until you turn it off.

1. Turn on the taint log, so blocked actions are written to a file:

	```text
	/console taintLog 1
	```

2. For the release-candidate pass only, turn on Blizzard's forced restrictions. They make the client treat the open world like a boss fight: health, casts and auras turn secret, and protected calls are refused. Do the first pass without them, then repeat the module checks with them on.

	```text
	/console addonCombatRestrictionsForced 1
	/console addonEncounterRestrictionsForced 1
	/console addonMapRestrictionsForced 1
	/console addonChatRestrictionsForced 1
	```

	To turn them off again, run the same commands with `0`.

## First login: the setup, the settings window and Layout Mode

### Run the first-run setup

About 2 seconds after your first login with KstyleUI, the setup opens: a glass panel that rises in, with five steps across the top.

1. **Welcome.** Click **Next**.
2. **HUD style.** **Medallions** is picked. Each card shows a picture of its style. Pick one and click **Next**.
3. **Layout.** Pick **DPS**, **Tank** or **Healer**. The picked card lights in your class colour. Click **Next**. **Birg**, the fourth card, has its own checks in [Birg layout](#birg-layout); **Light** is the fifth.
4. **Modules.** Every module whose addon loaded is switched on, each with a one-line note. Leave them all on for this test. Click **Next**.
5. **Summary.** It names the HUD style, the layout and how many modules are on. Click **Apply**, then **Reload**.

After the reload, KstyleUI's frames replace Blizzard's and sit where the layout puts them. The setup does not open again. `/kstyle setup` reopens it.

Check:

- [ ] **Back**, **Next** and the step strip move between steps, and steps you have not reached cannot be clicked.
- [ ] With a supported addon enabled (such as Questie or Details) so **Your addons** appears, on a fresh login open `/kstyle setup` and press **Next** through all six steps. Each step draws whole the first time it shows, before any scroll or click: the pictures and text on **Welcome**, **HUD style**, **Layout** and **Summary**, and on **Modules** and **Your addons** every switch's whole track, fill and knob, not a bare knob. On a German (deDE) client too, **Welcome** shows its logo, pictures and text, not only **Keep my UI** and **Next**, and **Modules** shows a switch for every module, not only its note and **All on** / **All off**; **Welcome** still does after **Next** to **HUD style** and **Back**, and **Modules** after **Back** to **Layout** and **Next**; the mouse wheel scrolls **Modules** and **Your addons** when they are taller than the window.
- [ ] **Reload** reloads with no "Interface action blocked" message.
- [ ] If you are in combat when you press **Apply**, **Reload** stays disabled until combat ends.

### Open the settings window

Type `/kstyle`. The window opens with a short rise. You can also open it from Esc > Options > AddOns > **KstyleUI**, or from the minimap's addon compartment.

- [ ] The rail on the left lists General, Elements, one page per module, Profiles and About. The selected entry has an accent bar and wash in your class colour.
- [ ] Each module page shows a live preview on the right, and changing a setting changes the preview and the real frames at once.
- [ ] Type `opacity` in the search field: rows from several pages are listed, and changing one there works. The clear button returns to the page.
- [ ] General > Appearance: change the accent to a custom colour, the font, the interface size (it applies when you let go of the slider), the text size and Motion. The window follows each change.
- [ ] General > Size with Auto and Follow the game's UI scale off, on a high-resolution laptop screen with most modules on: the Interface size slider reaches 145% to 150% and the HUD grows to the size you pick, above 80% too. Elements can overlap at large sizes; no Lua error. Turn Auto back on: the HUD returns to the size that fits.
- [ ] Fonts load at login: after a `/reload`, run `/run for _,f in ipairs(KstyleUI.Tokens.MediaList("font")) do print(KstyleUI.Fonts.IsLoaded(f.path),f.label) end`. All three print `true`. Pick a LibSharedMedia font in Appearance: if the game refuses it, chat says it shows after a `/reload`, and it does.
- [ ] Profiles: create a profile, switch to it, copy, rename and delete one. Export a profile (the string is selected, so Ctrl+C copies it) and import it back. Importing `hello` shows a clear reason.
- [ ] Escape and `/kstyle` both close the window. In combat it stays usable and your movement keys still work.

### Move and resize everything in Layout Mode

Click **Layout Mode** in the settings window, or type `/kstyle layout`.

- [ ] Every element you can see has a mover plate with its name. A frame you switched off has none.
- [ ] Drag a plate: accent guides show near the screen centre and other elements, and the element snaps.
- [ ] Turn on **Grid** in the toolbar: lines every 16 units, and drags snap to them.
- [ ] Click a plate and press the arrow keys: it moves one physical pixel at a time, ten with Shift. Your character does not turn.
- [ ] Drag the corner and edge handles of a resizable element (a unit frame, the minimap, the chat): size limits hold and the borders stay crisp.
- [ ] Scroll over the plate of a scalable element (an action bar, a dialog): it grows and shrinks, and its borders stay crisp.
- [ ] **Undo**, **Redo** and **Reset** work, and so do Ctrl+Z and Ctrl+Y. Right-click a plate to reset that element.
- [ ] Move something, then pull a mob: Layout Mode closes, the element goes back to its saved place, chat says why, and no "action blocked" message appears.
- [ ] **Done** closes Layout Mode. After `/reload`, everything stays where you put it.
- [ ] On the Elements page, set an element to **In combat only**: it hides out of combat and shows in combat. Set one to **On mouseover**: it fades in under the pointer.
- [ ] The Elements page shows no **Shown** row for the settings window, the dialogs, the Layout Mode toolbar or the setup window, and their opacity stops at 25%.
- [ ] If you have a second screen at another resolution, move the game window there: elements keep their places and their borders stay crisp.

## Check each module

Work through the modules in any order. Every module has the same three checks at the end, so they are listed once here:

- Its settings page changes the live frames and the preview at once.
- Layout Mode moves and resizes or scales each of its elements.
- Turning it off in its settings page gives Blizzard's frames back. A module that restyles Blizzard's windows (Skins, Chat, Minimap, Tooltips, Cooldowns in reskin mode) asks for a reload instead.

### Unit Frames

- [ ] Blizzard's player, target, focus, pet and boss frames and the player cast bar are gone. KstyleUI's frames sit in the HUD band, as in the v3 mockups.
- [ ] Target a mob and a player: health bar, percent text, name in capitals, level badge, reaction or class colour, round portrait. Switch the portrait to the class icon and to off.
- [ ] Left-click targets, right-click opens the unit menu, and hovering shows the unit tooltip, on every frame including boss frames.
- [ ] Target another player in restricted content (or with the forced restrictions on): their health bar keeps its class colour, not grey.
- [ ] Get healed: the incoming heal shows past the health fill.
- [ ] Pull a mob: the target frame glows neutral yellow, then orange, then hostile red as you take aggro. The player frame glows with your own threat.
- [ ] A raid marker, the leader crown, role icons, the PvP badge, crossed swords in combat and Zz while resting show and hide correctly.
- [ ] As a rogue, combo pips fill and follow your target. As a druid, mana shows in bear and cat form and pips in cat form. As a hunter or warrior, there is no class resource and no mover for it.
- [ ] Cast, channel, get interrupted and fail a cast. Check the target, focus and boss cast bars too, including a grey non-interruptible cast. A failed second spell during a cast does not end the running cast bar.
- [ ] Under Medallions with Cast bars on unit frames on, pull a casting mob, target it, type `/reload` and cast while the fight goes on: the player and target frames show their cast bars in that fight. If the frames only update once the fight ends, say so in your report; a cast still going at that moment shows on both frames.
- [ ] Debuff a focus target and a boss: your debuffs show right of their frames with swipe, timer, stacks and dispel border.
- [ ] Switch the focus frame off: it disappears, and Layout Mode and the Elements page have nothing for it.

### Group Frames

- [ ] With no group, nothing shows. Turn on **Show when solo** and your own frame appears at the top left.
- [ ] In a party, five frames stack downward with your own first: portrait with a class ring and level badge, class-coloured bar, name and percent health. Blizzard's party frames are gone.
- [ ] Walk away from a member: their frame fades to 40% and comes back when you return. A dead member shows "Dead"; an offline member shows "Offline".
- [ ] Left-click targets the member (accent outline), right-click opens the unit menu, hovering shows the tooltip. The hover outline eases in rather than snapping.
- [ ] In a raid, the party frames hide and eight group columns appear. Switch **Sort by** between Group, Role and Class out of combat: the raid reorders.
- [ ] Have people join and leave quickly: the frames end up with the right names, classes and health.
- [ ] Change width, height, spacing and growth in combat: the change applies when combat ends, with no "Interface action blocked" message.
- [ ] As a damage dealer in a raid, on the Forged look with Group Frames' raid and party frame heights below 44 (their defaults), type `/run KstyleUI.Callbacks.Register("ScaleChanged", "TextCheck", function() print("HUD rescaled") end)` so any HUD rescale prints a line. Type `/run KstyleUI.Setup.Looks.Apply("Readable", nil, {"Readability.preset"})`, which changes only the text setting: the raid frames grow taller at once. Type `/run KstyleUI.Setup.Looks.Apply("Forged", nil, {"Readability.preset"})`: they return to their earlier height at once. Neither change prints "HUD rescaled"; if one does, the HUD's own rescale redrew the frames and the check proves nothing, so try another window size. Repeat both in a party, and once in combat, where the change applies when combat ends with no "Interface action blocked" message. Type `/run KstyleUI.Callbacks.Unregister("ScaleChanged", "TextCheck")` when done.
- [ ] Role icons, the leader crown, raid markers and ready-check marks show. Pull aggro onto a member: a yellow, orange or red border, in the same colours as the unit frames and nameplates.
- [ ] A heal with a cast time shows a lighter segment on the member's bar; Power Word: Shield shows a pale one.
- [ ] A debuff shows its icon with a swipe; clicking through it targets the member. A debuff you can dispel outlines the frame in the debuff type's colour.
- [ ] Switch to the gamepad interface (Options, Controls) out of combat: Blizzard's party frames return and gamepad targeting works. Switch back: KstyleUI's return.

### Action Bars

- [ ] Bars 1 and 2 show as two rows of 12 under the HUD band. Blizzard's main, multi, pet and stance bars are gone.
- [ ] Your keybinds (1 to =, Shift keys, mouse buttons) cast from KstyleUI's buttons and show short keybind text such as `S1` or `M4`.
- [ ] Warrior: change stance in and out of combat; bar 1 pages. Rogue: stealth pages bar 1. Druid: cat, bear and moonkin forms page bar 1, and prowl follows the Stealth switch.
- [ ] Mind Control or another possess: bar 1 shows the possessed unit's actions and the pet bar shows its abilities.
- [ ] Hunter or warlock: the pet bar shows only with a pet. Right-click toggles autocast (accent dot).
- [ ] Cooldown sweeps and numbers run, including the global cooldown. A spell with charges shows its count and a recharge edge.
- [ ] A proc such as Overpower or Clearcasting glows. Out of range tints the icon red, lacking power tints it blue, and an unusable action greys out.
- [ ] Shift-drag a spell off a bar and drop another on. Nothing moves in combat.
- [ ] A flyout such as mage portals opens above its button, casts the spell you click and closes.
- [ ] In a vehicle or on a flight path, the leave button beside bar 1 gets you out or lands early. Scale bar 1 in Layout Mode: the leave button scales with it.
- [ ] Switch bar 3 on and off: its mover comes and goes in Layout Mode.
- [ ] Under Medallions, turn off Action Bars > Join bars 1 and 2 in the slab: no button moves or grows, each bar wears its own panel and the crest stays. Set bar 1 to two rows of six, then turn the switch back on: the slab returns, one row each, in its place with the crest in the gap. Turn it off once in combat: nothing changes until combat ends, with no "action blocked" message. Make a copy of the profile with the slab joined, detach the other, and switch between them: each keeps its own layout, and the detached profile under Frames keeps its Frames bar sizes.
- [ ] Under Medallions with the slab joined, drag bar 2 in toward bar 1 until the crest is under half its size, then turn off Join bars 1 and 2 in the slab: the crest stays as small and where it was. With Backing strip on for bar 1, detach: the setting stays on. Assign the specialization a named layout with the slab moved, detach and join again: the slab returns to the named place, and choosing Profile's layout shows the profile's own places unchanged. Turn the switch off in combat, then pick another profile before combat ends: that profile stays joined. On a profile saved with the slab off before this switch, reload in combat: nothing changes until combat ends, then bar 2 no longer covers the crest; with bars 1 and 2 hidden, or only empty buttons over the crest and Show empty buttons off, nothing is rewritten. Export a detached profile and import it: it imports and stays detached. Detach under a named layout, choose Profile's layout, then join: the profile's own places are unchanged. Detach under a named layout, reload, apply the same layout and join: the slab returns to the named place. Detach under a named layout, delete it, save a new one under that name with bar 2 out of line, and join: the slab draws joined and that layout's saved places are unchanged; moving bar 2 then places it where you drop it.
- [ ] Under Medallions with Join bars 1 and 2 in the slab off, set bar 1's Panel to Free size: nothing moves. In Layout Mode, drag the Action bar 1 panel's handles to stretch it behind bars 1 and 2, set bar 2's Panel to None, and reload: the one backdrop stays at its size behind both bars and the crest stays. Give bar 1 a `[combat] show; hide` visibility rule: out of combat its panel hides with it, in combat both come back, with no Lua error. Set the pet bar's Panel to None: only its backdrop goes. Attach the Action bar 1 panel to bar 2 with Match width on, then change bar 2's Buttons: the panel follows bar 2's width. Set bar 1 back to Fits the buttons: the panel hugs the buttons and leaves Layout Mode. Check at 1920x1080, 2560x1440 and 5120x1440, and switch profile with a free panel set.
- [ ] Under Medallions, set bar 3's Panel to Fits the buttons, then move Action Bars > Backdrop opacity to 0: the slab, bar 3's panel and any backing strip fade out completely, the buttons and the crest stay as they were and nothing moves. Move it to 0.5 in combat: the backdrops change at once, with no Lua error and no "action blocked" message. Reload: the opacity stays. Switch to Frames: the tray card behind bars 1 and 2 follows it. Set it back to 1: everything looks as before.
- [ ] Under Medallions with the slab joined and Interface size on Auto, raise bars 1 and 2 Button size to 55, then 64: the whole HUD stays near its usual size, at most a step or two smaller as the wider bars reach the chat, never about half. The crest may touch the resource bar above it. On a 1280x1024 screen under DPS or Tank, Button size 64 makes the HUD two steps smaller and bar 1 and the slab's plate stand clear of the chat window.
- [ ] Under Medallions at 1920x1080 with Join bars 1 and 2 in the slab off and Interface size on Auto, raise bars 1 and 2 Button size to 49, then 64: both bars grow away from the crest, which stays clear in the gap between them, bar 1 stays clear of the chat window, and the whole HUD gets smaller as bar 1 reaches the chat, under DPS to about 81% at 49 and 69% at 64. Turn on Beside the slab: bars 4 and 5 stay outside bars 1 and 2. Then turn Join on, set Button size 40, turn Join off and raise it to 64: the bars again grow away from the crest.
- [ ] Under Medallions at 3440x1440 with Join bars 1 and 2 in the slab on, set bars 1 and 2 Button size to 40, turn Join off, then raise the Button size to 49 and 64: both bars grow away from the crest, which stays clear in the gap between them. Reload at 64: the bars stay where they were.
- [ ] Under Frames at 1920x1080 with Interface size on Auto, set bars 1 and 2 Button size to 50, then 64, on a warlock with a pet and on a character with a stance bar: the whole HUD keeps its usual size both times, bar 2 sits above bar 1 with a small gap, the pet and stance bars sit beside the tray card, not over its ends, and bar 2 stays clear of the player and target frames. At 64, turn Tray on the centre column off and on again: the pet and stance bars move out and back at once, still clear of bars 1 and 2. Repeat at 1280x720 with Button size 49, 51, 58 and 58.5. At 1280x1024 with Button size 60, and at 1024x768 with Button size 55.6, the warlock's pet bar stands clear of the chat window, with no pixel of its outer button over it. At 2560x1440 with Button size 64, in a raid of 21 to 25 with a focus set, the focus frame and its debuffs stand clear of the raid frames. Put Button size back to its default and set bars 1 and 2 to two rows: at 2560x1440, in a raid of 21 and again of 25, the focus frame and its debuffs stand clear of the raid frames as an assigned healer on the DPS, Tank and Healer layouts and as a damage dealer on Healer. As a Restoration druid with no assigned role, have the raid leader assign you healer: the raid frames widen and the HUD takes its smaller size once combat allows, with the focus still clear. Still at 2560x1440 with two-row bars, as an assigned healer pick the Readable look, then as a damage dealer pick Group Frames' Healer raid preset: the taller raid frames stay clear of the focus frame and its debuffs, with bars 1 and 2 in two rows and again in one, and going back to the Forged look or the Compact preset gives back the earlier HUD size. At 2560x1600 and 3456x2234 the focus stays clear on every layout, with the HUD a step or two smaller where the wide raid frames meet it. With bars 1 and 2 back in one row, turn bar 3 on at 1920x1080 in a raid of 25: bar 3 stands clear of the raid frames, with the HUD a step smaller than with bar 3 off.
- [ ] Under Medallions, set bar 1 to two rows, then run `/kstyle setup` again, pick Frames and Apply: bar 1 is back in one row, bar 2 sits right above it inside the tray card, and the unit frames, cast bars, swing timer and combat text are in their usual places (on a rogue, the combo points above the cast bars, not over the player frame). In Layout Mode none of them shows as moved. Set bar 1 to two rows again: bar 2 and the frames above move up with it. Repeat picking Medallions: the HUD looks as it did before the setup.
- [ ] Below the level cap under Medallions, run `/kstyle setup` again, pick Frames and Apply: the experience bar under the tray card is as wide as the card's buttons and as tall as on a fresh Frames setup, not the long thin Medallions strip. Do the same with General > HUD style instead of the setup. A size you set for it in Layout Mode under Frames comes back after a trip to Medallions and back.
- [ ] Below the level cap under Medallions, right after login open Layout Mode and the experience bar's Strata: it reads Low. Pick High: the strip draws over the slab's frames. Split and join bars 1 and 2 in Action Bars, then Reset the experience bar: Strata reads Low again and the strip sits under the slab's frames. Switch General > HUD style to Frames: Strata reads Medium.
- [ ] Under Medallions DPS at 2560x1080 with the slab joined and Interface size on Auto, set bars 1 and 2 Button size to 59: the whole HUD stays a step or two under its usual size, never about a third smaller. While you cast, the cast bars under the player and target frames end on the top edge of bars 1 and 2, never over them. Repeat at 3840x1600.
- [ ] Under Medallions DPS at 2560x1080 with the slab joined, set bars 1 and 2 Button size to 64: the player and target frames sit a few pixels higher. While you and your target cast, both cast bars end above bars 1 and 2 and never cover their top row, and the focus frame stays where it was. Repeat under Healer at 3840x1600, and at 2560x1440 with Follow the game's UI scale on and Button size 62.6. At Button size 64, turn Action Bars off: the player and target frames move back down; turn it on again: they move back up and both cast bars end above bars 1 and 2. Turn Action Bars off in combat while casting: both cast bars stay above bars 1 and 2 until combat ends, then the bars go and the frames move down. Turn Action Bars back on out of combat with Button size at 64. In combat, change Button size from 64 to 59 while casting, then turn Data Bars > Show the data bar off and on: both cast bars stay above bars 1 and 2 until combat ends. With Button size at 64, reload the interface in combat; in that fight change Button size to 59, then turn Show the data bar off and on: the player and target frames stay where they were until combat ends.
- [ ] Under Medallions DPS at 3840x1600 with the slab joined, turn Follow the game's UI scale on with the game's UI scale at 0.66 and set bars 1 and 2 Button size to 59. While you and your target cast, both cast bars end above bars 1 and 2 and never cover their top row. Turn Follow the game's UI scale off: the HUD takes its Auto size and both cast bars end on the top edge of bars 1 and 2, never over them. Turn it on again in combat: nothing moves until combat ends, then both cast bars end above bars 1 and 2. Repeat at 2560x1080 with the game's UI scale at 0.875, and under Healer at 3840x1600 at Button size 58.5 with Cooldowns > Attach cooldowns to the HUD on: Blizzard's buff bars move with the frames each time, and the buff icons over the cast bars stay where they are.
- [ ] Under Medallions DPS at 1920x1080 with the slab joined, on a druid in bear form with Cooldowns > Attach cooldowns to the HUD on, set bars 1 and 2 Button size to 59, then 64: the crest rises with the bars, and the druid mana bar above it rises with it and never touches the crest's ring, with Blizzard's essential cooldowns still standing over it. Turn Unit Frames > Cast bars on unit frames off and cast: the cast bar above the crest stands clear of the mana bar and the ring. In combat, change Button size from 64 to 59: nothing moves until combat ends, then the crest and the column above it move down together.
- [ ] Under Medallions, note the action bars' memory (`/run UpdateAddOnMemoryUsage() print(GetAddOnMemoryUsage("KstyleUI_ActionBars"))`) with the crest showing. Turn off Action Bars > Show the crest: the crest hides, bars 1 and 2 and the strips under them close the gap, the player and target frames lose their arms, and a Reload needed prompt appears. Crest > Show the crest now reads Off. Reload and read the memory again: it is lower. In combat, turn it back on: nothing changes until combat ends, then the crest and its Hearthstone click come back with no Lua error.
- [ ] Under Medallions, set Crest > Show the crest to Minimal: the whole crest draws smaller, bars 1 and 2 and the strips under them move in around it, nothing on the crest overlaps or is cut off, and its Hearthstone click covers it. Set it to Off: the crest hides, the bars and strips meet in the middle, the player and target frames lose the arms that ran under the crest, and Action Bars > Show the crest is off. Pick Minimal in combat: nothing moves until combat ends, then it takes effect, with no Lua error and no "action blocked" message. Type `/reload`: the choice stays. With Where the crest sits on Free to move, Minimal stands the smaller crest just above the bars, and the cast bars stay where they stand for a full crest.
- [ ] Warlock under Medallions with the Cooldown rail on: conjure a Soulstone (its second-rail medal does not dip), then use it on a party member. The medal dips, turns steel with a 30-minute sweep and stays steel through a boss pull. With `/run print(C_Item.GetItemCooldown(16896))` (or the rank you carry) the start and duration print as numbers, not secret. Cast Ritual of Doom: its second-rail medal shows a one-hour sweep.
- [ ] Any class with a buffed long cooldown on the second rail (Blood Fury or Berserking, a mage's Ice Block when the seats are full): press it. The medal shrinks to a spark, runs under the seats into the crown without passing over another medal or a unit frame, and grows there; when the buff ends it runs home the same way. Repeat with Cast bars on unit frames off, where it runs under the flat row.
- [ ] Warrior, paladin and rogue under Medallions with the Cooldown rail on: the rail above the armory crest shows your tree's long cooldowns, each medal showing its spell's icon in a ring of light (with Action Bars > Spell icons on the rail off, a sigil burning in the class's colour instead), with the trinket fifth and the rest and your racial on the second rail. Press Recklessness, Divine Shield or Adrenaline Rush: the seat rises to the crown while the buff runs and folds home in steel as it ends. The cooldown rim shows none of the rail's sigils, and a Holy paladin without Holy Shock sees Holy Strike's cooldown in the lower-left groove rather than Divine Favor's. Press Bloodrage: it rises to the crown with its rage buff. In Stealth a rogue's right shoulder keeps Rupture or Garrote, not Vanish's cooldown. A low-level character with free seats sees Sweeping Strikes, Concussion Blow, Consecration or Kidney Shot fill them (a warrior turns Crest > What the crest shows > Power orb to Never first: with it on, the default, the crest's shield takes Sweeping Strikes, or Recklessness before any tree's cooldown is known, and [the warrior's shield check](medallions-effects.md#warriors-shield) covers that); With Spell icons on the rail off, Concussion Blow and Kidney Shot burn a violet swirl, not a night elf's Elune's Light star. Switch the rail off: the rim's sigils, the crest's trinket socket, the Divine Favor groove and the Vanish shoulder come back. A Holy paladin sees Divine Favor's groove come back only with Crest > What the crest shows > Power orb on Never too, because the hammer holds Divine Favor while it shows.
- [ ] Priest, druid and shaman under Medallions with the Cooldown rail on: the rail above the crest shows your tree's long cooldowns, each medal showing its spell's icon in a ring of light (with Action Bars > Spell icons on the rail off, sigils burning in the class's colour instead, Nature's Swiftness in nature green), with the trinket fifth and the rest and your racial on the second rail. Press Elune's Grace or Feedback, Barkskin, or Lightning Mastery: it rises to the crown while its buff runs and folds home in steel. Press Power Infusion, Inner Focus, Innervate or Nature's Swiftness: the seat dips and cools, no crown rises, and the pop-off plays the moment. A druid's seats stay put through a shapeshift. The cooldown rim shows none of the rail's sigils, a druid's top gem leaves Nature's Swiftness and Innervate to the rail, and a shaman's ankh keeps Reincarnation, charging over its cooldown and greying without an Ankh in the bags. A tauren's War Stomp stands on the second rail and does not rise when pressed. A crowned cooldown's countdown sits under the crown, beside it on a druid's or priest's crest, and inside it on the flat row. A low shaman with free seats sees Fire Nova, Stormstrike or Riptide fill them. With Spell icons on the rail off, each new sigil (Desperate Prayer, Chastise, Confounding Flash, Rebirth, Tranquility, Challenging Roar, Mana Tide Totem, Fire Nova, Stormstrike, Riptide) burns its animated aura at Full and stands still at Calm and Off. Switch the rail off: the rim's sigils, the trinket socket and the top gem come back.
- [ ] Switch to the gamepad interface and back, once out of combat and once in combat: KstyleUI's bars hide and the gamepad bars work, then everything comes back, with no Lua error and no "action blocked" message.
- [ ] Mage, with Blizzard's Cooldown Manager turned off (Options > Gameplay > Advanced Options): cast Arcane Intellect, Polymorph and Arcane Power. Each crest mark burns as an animated aura in its spell's colour at Full motion, holds one still frame at Calm and shows only its end state at Off. On a frost mage, each Winter's Chill stack fills one burning ember.
- [ ] Warlock: summon each demon you know in turn. The left band's sigil burns that demon in green; dismiss it and the band light and sigil hide while Demon Skin or Armor perches on the left band. Use Demonic Sacrifice: the sacrificed demon burns in violet along the band. Learn a new curse, Torment or summon: its mark burns at once, with no reload.
- [ ] Warlock under Medallions at Full motion: put Corruption, Curse of Agony or Bane, Immolate and Siphon Life on a target. Each torment spire burns in its own light (earth green, violet, fire, blood red) and moves, and the light drains with the spire as the spell runs down. Switch to Calm and Off: each spire holds one still frame. In a boss pull at Full each lit spire's light holds one still frame, even for a spell first cast during the pull, while its last seconds still blink, then moves again once the pull ends, with no Lua error and no "action blocked" message. Under Frames the upright spires burn the same way.
- [ ] Shaman under Medallions at Full motion, out of combat with a target: drop a totem of each element. Each spire burns in its element's light and moves, and the light drains with the spire over the totem's life. Switch to Calm and Off: each spire holds one still frame. In combat the spires hold one still frame and move again once combat ends. Under Frames the upright spires move without a target.
- [ ] Under Medallions with Crest > What the crest shows > Cast ring on Always, pull a mob, type `/reload` while the fight goes on and start a cast: the crest's ring shows it, and it flashes when the cast lands. If the ring only appears once the fight ends, say so in your report, and check that a cast still going at that moment shows on the ring and lands with its flash. Switch to Frames, start a long cast or channel and switch back to Medallions before it ends: the ring shows it.
- [ ] Mage or warlock, in a boss pull with a cooldown sigil lit: switch between Full, Calm and Off. The sigil keeps showing its burning or still face, with no Lua error and no "action blocked" message.
- [ ] How the game chains size steps, out of combat: paste `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(80,80)f:SetPoint("CENTER")local t=f:CreateTexture()t:SetAllPoints()t:SetColorTexture(1,0,0)local g=f:CreateAnimationGroup()g:SetScript("OnFinished",function()f:Hide()end)KSG=g` into chat, then `/run for i,v in ipairs({{1,2,1},{2,1,3}})do local s=KSG:CreateAnimation("Scale")s:SetScaleFrom(v[1],v[1])s:SetScaleTo(v[2],v[2])s:SetDuration(v[3])s:SetOrder(i)end KSG:Play()`. If the game multiplies the steps, as the crest's motions assume, a red square grows to twice its size in a second, jumps to four times, shrinks to twice over three seconds and disappears. If it shrinks smoothly back to its first size instead, the game replaces the steps: report it, because the crest's size chains then need rewriting the other way.
- [ ] Under Medallions at Full motion, watch each crest motion made of several size steps: a rail medal's dip when pressed, a buffed medal's rise to the crown and its fold home, the crest's pulse on a proc and the emblem lift on a warrior's Recklessness. Each grows and settles smoothly, with no jump where one step hands over to the next and no snap when it ends.

### Cooldowns

- [ ] Turn on Blizzard's Cooldown Manager (Options > Gameplay > Advanced Options). The essential row appears above the action bars with the utility row under it, and Blizzard's essential and utility viewers disappear.
- [ ] Cast spells with cooldowns in the open world and in a dungeon boss fight: icons sweep and count down, grey while cooling, glow when ready, show charges and pulse on procs.
- [ ] Reorder cooldowns in Blizzard's Cooldown Manager settings: the KstyleUI rows follow within about a second.
- [ ] Hover a KstyleUI icon: its spell tooltip shows. Hovering where Blizzard's viewer used to be shows nothing.
- [ ] Blizzard's tracked buff icons and bars show restyled. Set **Display** to **KstyleUI icons**: KstyleUI buff icons and bars appear and follow your buffs. In a boss fight, note whether they keep updating.
- [ ] `/kstyle test` lists `cooldowns` with `essential=mirror(n) utility=mirror(n)`. If any group says `reskin` with "the mirror failed" in the devlog, send that line.

### Auras

- [ ] Blizzard's buff and debuff frames disappear and KstyleUI's panels show under the minimap, with timers under each icon.
- [ ] A weapon oil, poison or imbue shows first in the buff row; right-click removes it.
- [ ] Right-click a buff, in and out of combat: it is cancelled. Hovering shows the aura tooltip.
- [ ] A magic, curse, poison or disease debuff takes its type's border colour.
- [ ] Pull a dungeon boss: the panels keep updating with no Lua error, and private boss debuffs appear.
- [ ] Set Buffs to **On mouseover** on the Elements page: the panel fades in when the pointer moves straight onto an icon, also in combat.
- [ ] In the gamepad interface, Blizzard's buff frames come back.

### Nameplates

- [ ] Enemy plates show the KstyleUI plate and no Blizzard plate under it, also after `/reload`. Friendly plates inside a dungeon stay Blizzard's.
- [ ] Health and percent update in combat; enemy names show in a dungeon even when they are secret.
- [ ] A player whose class is hidden still gets their class colour on the bar and name.
- [ ] The target's plate has the accent glow; the focus's plate has a blue edge. Other plates dim only while you have a target, if you set their opacity below 100%.
- [ ] Raid markers show. Elites show a gold diamond; rares a blue one.
- [ ] In a group: as damage, a mob on you glows red; as the tank, mobs you hold glow green.
- [ ] Casters' plates show cast bars with name, icon and time left. Interrupt one: red, "Interrupted", fade. A stun or root during a cast does not restart the cast bar.
- [ ] Your debuffs show above the name with swipe, time and stacks. Clicking through them targets the mob.
- [ ] Under Game nameplate settings: if **Distance** and **Height difference** show, run `/dump C_CVar.GetCVarInfo("nameplateMaxDistance")` and `/dump C_CVar.GetCVarInfo("nameplateMaxVerticalDistance")` and send the output. If either dump prints nothing, that row must be hidden.
- [ ] With a gamepad, the interact prompt icon still shows above an NPC's plate.

### Combat Text

- [ ] Log out to the character screen and back in (a `/reload` is not enough), then hit a target dummy: the game's own damage numbers use Source Sans 3.
- [ ] Take damage: numbers make a short rise and fade in the field above your character, white for a normal hit; critical hits are gold and 1.6 times larger. Set **Damage colour** to By spell school and hits take their school's colour. Heals show as green `+` numbers; dodges and parries in grey.
- [ ] With Unit Frames on, numbers rise from the target frame. Set **Your numbers** to the player frame: they move there, and the field's mover disappears from Layout Mode.
- [ ] In a party with Group Frames, numbers rise from members' frames. With Nameplates, numbers rise from plates if the game sends them. The `combat text` devlog line says how many came from nameplate units.
- [ ] Defaults: in a group or open world where other players hit your target, only your own hits show over the target (the game's numbers, in KstyleUI's font). KstyleUI draws no numbers on nameplates until **Nameplates** under Where numbers show is turned on, and then it shows every player's hits on the plate.
- [ ] Before you turn the module on, turn on Esc > Options > Combat > **Scrolling Combat Text for Self**, and **Damage** and **Healing** under its target text menu. With the module on and **Blizzard's numbers over targets** set to **Hide**, fight with your pet out: no Blizzard text over you and no Blizzard numbers over the target, also for pet hits and damage over time.
- [ ] Run `/dump C_CVar.GetCVarInfo("enableFloatingCombatText")`, and the same for `floatingCombatTextCombatDamage_v2`, `floatingCombatTextCombatHealing_v2`, `floatingCombatTextPetMeleeDamage_v2` and `floatingCombatTextPetSpellDamage_v2`. Send the output: each value should be 0.
- [ ] Set **Blizzard's text over you** to **Keep**: Blizzard's text over you comes back. Do the same with **Blizzard's numbers over targets**. Set both back to **Hide**: both go again.
- [ ] In Esc > Options > Combat, turn **Scrolling Combat Text for Self** on: **Blizzard's text over you** changes to **Keep**. Type `/console floatingCombatTextCombatDamage_v2 1`: Blizzard's numbers stay hidden.
- [ ] `/reload`: everything stays hidden. Log in on an alt that uses the same profile, then turn the module off there: Blizzard's text and numbers come back as you had them.
- [ ] Two characters, numbers over targets. You need two characters, A and B. On B, type `/kstyle profile new Plain`, then `/kstyle profile use Plain`: B now uses a profile with Combat Text off. On A, keep a profile with Combat Text on and **Blizzard's numbers over targets** on **Hide**. Log in on A and hit a target dummy: no Blizzard numbers over the target. Log out to the character screen, log in on B and hit a target dummy: Blizzard's damage numbers show over the target, without opening any options.
- [ ] Log out, then log in on A again: Blizzard's numbers over targets are hidden again. Set **Blizzard's numbers over targets** to **Keep**: they come back, so A still knows your value.
- [ ] Two characters, text over you. On B, type `/kstyle profile use` and A's profile name, so both use one profile with Combat Text on. Log out, log in on A and take damage: no Blizzard text over you. Log out, log in on B and turn Combat Text off. Log out, log in on A and take damage: Blizzard's scrolling text shows over your character, without opening any options.
- [ ] Type `/reload` and send the devlog: it has a `CVars` line for each value that came back at login.

### Minimap

- [ ] The square map sits top right: square corners, a thin gilt rim and a round N plate on the middle of its top edge. Blizzard's round border, header, zoom buttons, day and night orb and coordinates are gone.
- [ ] Scroll over the map, including its corners: it zooms. Clicks still ping and blips still show tooltips.
- [ ] The zone name in capitals shows under the map at the left, with the coordinates under it and the clock at the right; nothing draws inside the map. The clock rolls over at the minute. Coordinates change as you walk and hide in instances.
- [ ] Round buttons for tracking, the calendar and the addon drawer stand down the inside of the map's right edge, shown without the pointer over the map; mail and the queue eye appear when they apply. Each opens what Blizzard's does. With **Buttons only on hover** on in the Minimap settings, the three show only while the pointer is over the map.
- [ ] With addons that add minimap buttons (BigWigs, Details), the four-squares button opens a drawer with every addon button, and each still works.

### Chat

- [ ] The chat sits bottom left in a glass panel: tabs in capitals with an accent underline, messages, and the edit box at the bottom.
- [ ] Guild, party and `/1` lines show `[14:31] [G] Name: text`, with names in class colours.
- [ ] Post `https://www.wowhead.com` in `/s`: it becomes a link; clicking it opens a dialog with the address selected.
- [ ] Chat lines show one timestamp, in brackets and in the timestamp colour. Loot, XP and system lines have none: the game adds the timestamp, and it stamps only chat messages.
- [ ] On the Chat settings page, change **Timestamp format** and **Timestamp colour**: the next chat line uses them. Pick **None**: new lines have no timestamp.
- [ ] Open Esc > Options > Social and change **Chat Timestamps**: KstyleUI's **Timestamp format** follows, and new lines keep KstyleUI's brackets and colour.
- [ ] Note your timestamp choice in Options > Social before the first login with KstyleUI. Turn the Chat module off: that choice comes back.
- [ ] Two characters on one profile with Chat on: log in on B and turn Chat off. Log out, log in on A: chat lines show A's own timestamp choice from Options > Social again, without opening any options.
- [ ] If chat lines show `|cff` text or no timestamp at all, send the devlog. It says whether the game refused KstyleUI's format.
- [ ] Coins in money text, compared with the Chat module off. First, on KstyleUI's General page under **Game text**, turn **Use your font for game text** off and set **Game text size** to 100 percent, so the game's own fonts draw the chat. Keep the chat window the same width for every screenshot. Turn Chat off and `/reload`. Print two money lines: stock money text with `/run print(GetMoneyString(1059999, true))`, and a price from an auction house addon such as Auctionator (post one item). Take a screenshot. Turn Chat on, `/reload`, set its text size to match the game's chat font size, print the same two lines and take a second screenshot. Read each line on its own:
  - The stock line: if it sits high with Chat off too, the game's own markup or font raises it, not KstyleUI and not an addon. If it sits level with Chat off, any difference with Chat on comes from KstyleUI's chat.
  - The auction house line: if it sits high with Chat off while the stock line sits level, the addon's own markup raises it.
  - With Chat on, each coin sits level with its digits, as with Chat off, and each line wraps where it did. A level Chat-off picture alone shows only that the game draws coins level; this Chat-on picture is what shows the fix is right.
  - With Chat on, check the game's money line after selling to a vendor and a guide addon's sell line, such as Zygor's, too.
  - Turn Chat off without a reload and sell something to a vendor. The window keeps Chat's line spacing until the reload. If the coins sit level then, the spacing does not raise them: report it, because the fix lowers coins by that spacing.
  - Repeat with Chat on at a small and a large Chat text size. Raid marks such as `{rt1}` and role icons are not moved by the coin fix: if they sit higher with Chat on than off, report that too.
- [ ] **Copy** at the end of the tab strip opens the copy window with the chat as plain text.
- [ ] Open and close Blizzard's Edit Mode: the chat returns to its panel.
- [ ] `/cast` and `/use` typed in chat still work in combat.

### Bags

- [ ] Press B: the KstyleUI bag window opens bottom right and Blizzard's bags stay closed. Press B again: it closes. Escape closes it too.
- [ ] Right-click a potion, in and out of combat: it is used. Drag items between slots and shift-click a stack to split it.
- [ ] Item levels, stack counts, quality borders, a gold dot on grey items and a glow on new items show. The search field dims other items. **Sort** sorts.
- [ ] At a merchant, right-click a grey item to sell it, and **Sell junk** sells every grey.
- [ ] At a banker, the KstyleUI bank window opens with your bags beside it. Deposit, withdraw, sort, and buy a tab if one is free.
- [ ] Switch to the gamepad interface: Blizzard's bags and bank come back and the D-pad works. Switch back: B opens KstyleUI's window.

### Tooltips

- [ ] Hover a bag item, an action button and a creature: frosted Lumen glass with rounded corners and no Blizzard border. Green, blue and purple items glow in their quality colour.
- [ ] Players show their class colour and `<Guild>`; a unit targeting you shows `Target  You`. A health bar sits under unit tooltips and works in combat.
- [ ] Turn on Item ID, Spell ID and Icon ID: they show.
- [ ] Set the position to the mouse cursor: world tooltips follow it. Back on the anchor, drag the Tooltip anchor in Layout Mode: tooltips follow it. The anchor's rows on the Elements page are only position and scale.

### Data Bars

- [ ] On a character below level 60, the XP bar sits under the action bars with ten ticks and a rested overlay. Kill a mob: the fill eases to the new value. At level 60 the XP bar is hidden, as it should be.
- [ ] A watched faction shows in its standing's colour. In a battleground, the honour bar shows rank progress.
- [ ] The data strip shows frame rate, latency, gold, durability and time. Frame rate, latency and the clock update every second; gold and durability change when you loot, spend, take damage or repair.
- [ ] Click gold (bags), durability (character pane) and the clock (calendar) out of combat. In combat, nothing opens and nothing is blocked.
- [ ] KstyleUI's micro menu and bag bar sit bottom right on glass. Every micro button opens its window; bag buttons open your bags, also in combat.

### Meters

- [ ] The damage meter sits at the right above the data strip, with the threat meter above it. Turn on Blizzard's Damage Meter (Options, Advanced): while KstyleUI's shows, Blizzard's is gone.
- [ ] Alone, hit a dummy: the card is headed DAMAGE with your damage per second at the right, and lists your own spells as bars coloured by school (nature green, fire orange, physical tan), each with its damage and share ("412 · 46%") and no icons. Click the title to change the meter type; the Now, Last, All switch shows only while your pointer is on the cap's right end, and a click there steps to the next fight (the picture wins over the old always-on switch, owner ruling LEE-20).
- [ ] In a group, the card lists the group's sources in class colours; hover your own row and its top spells open under it, and click a source to see all of its spells. In a group fight, say whether the damage meter keeps updating in combat. If it shows "Hidden in combat", report what happens after combat.
- [ ] In a party in combat, the threat meter lists the group highest first. Near aggro as damage, the count at the right of THREAT turns yellow at 80% and red at 95%; the card itself never changes.
- [ ] With Blizzard's swing timer on (Options, Combat), melee: KstyleUI's bar fills once per swing. Dual-wield shows two bars; a hunter shows a ranged bar.
- [ ] Switch the threat meter or swing timer off: its mover disappears from Layout Mode.
- [ ] After a Medallions setup, switch General > HUD style to Frames: the swing timer is as wide as after a fresh Frames setup, with no reload. Run `/kstyle setup` again from Medallions and pick Frames: the same.

### Skins

- [ ] Each window below wears the glass panel with no Blizzard frame art, and still works: character sheet (C), spellbook (P) and talents (N), world map and quest log (M), objective tracker, game menu (Escape), group finder, mail, merchant, class and profession trainers, professions, friends (O), guild (J), Legacy, loot and loot rolls, popups, ready check and the AddOns list.
- [ ] Equipment slots and loot show quality rims; reputation and profession bars are flat on a dark track.
- [ ] Open the spellbook or the map in combat, then leave combat: the skin applies after combat, with no "action blocked" message.
- [ ] Press Escape several times: the game menu buttons keep their hover glow every time.
- [ ] `/kstyle test`: each window you opened logs `applied`. Note any `is missing on this client` lines.

### Skins: RestedXP Guides

Needs RestedXP Guides installed and on. Before you start, note your RestedXP theme: `/rxp`, then the **Look and Feel** tab, **Choose Theme**.

- [ ] Log in with Skins on. The guide window has no blue banner or blue border: the header and the step list sit on KstyleUI's dark glass, the guide's title is in your class colour, and the text is in KstyleUI's font. The footer is a dark tile.
- [ ] RestedXP's **Choose Theme** now reads **KstyleUI by KstyleUI**.
- [ ] Hover a step in the list: it lights in your class colour. The step list's scroll bar is KstyleUI's thin bar.
- [ ] The current step box above or below the header sits on glass, its number on a dark tile, and its check boxes are KstyleUI check boxes. Tick one.
- [ ] Click the cog or right-click the guide's name: the guide menu sits on glass in KstyleUI's font, and so do its submenus. Close it, then open another addon's dropdown menu if you have one: that menu keeps its own look.
- [ ] Map pins and route lines are in your class colour. The navigation arrow stays bright white with a dark edge; its destination and distance have an outline and shadow. Check it on dark ground and bright snow, and turn to confirm the arrow still rotates normally.
- [ ] The **Active Items** and **Active Targets** frames sit on glass with a dark title tile in your class colour; their buttons sit on KstyleUI rims and light in your class colour under the mouse. In RestedXP's settings, turn on the option that hides the active targets background: the glass goes too. Turn it off again.
- [ ] Open the character sheet, then the RestedXP menu's **Leveling report**: the report beside the character sheet sits on glass with a KstyleUI close button, scroll bar and level button.
- [ ] Turn on level splits in RestedXP's settings: the splits window sits on glass with a dark title tile.
- [ ] Run the guide configurator (RestedXP menu, **Run Guide Configurator**) and the guide importer (`/rxp import`): both sit on glass, their buttons are KstyleUI buttons, the importer's text box is a KstyleUI edit box, and its close button is KstyleUI's cross.
- [ ] Open the feedback form (`/rxp bug`): it sits on glass with a title in your class colour. Close it.
- [ ] Open the quest log: RestedXP's clean-up button under it is a KstyleUI button.
- [ ] Change the accent (General > Appearance, or Skins > Accent colour): the RestedXP titles, highlights and pins change at once, while the arrow stays white with its dark edge, including with a near-black custom accent. Change the font: RestedXP's text changes and the arrow's distance keeps its outline and shadow.
- [ ] Switch **RestedXP** off in the Skins settings: RestedXP's **Choose Theme** shows the theme you noted, and RestedXP redraws with it. A reload prompt says RestedXP keeps its KstyleUI look until you reload, for the glass and buttons.
- [ ] Switch it on again, then pick another theme in RestedXP and switch **RestedXP** off: your pick stays. Switch it on again.
- [ ] Turn the Skins module off: RestedXP's theme goes back to yours.
- [ ] In combat, change a quest step so a new active item button appears: no "action blocked" message, and the button gets its rim when combat ends.
- [ ] `/kstyle test`: `restedXP` is in the `applied` list. Note any devlog lines that start with `restedXP:`.
- [ ] Disable RestedXP in the AddOns list and reload: no errors, and `restedXP` shows as waiting.

### Skins: Zygor Guides Viewer

Needs Zygor Guides Viewer installed. Before you start, note where the guide window sits and its size (drag it and resize it once if it has never been moved).

- [ ] Load a guide. The window has no Zygor artwork: dark glass with a KstyleUI edge, the tab bar and title bar on the same glass, the step text in KstyleUI's face and body size with monsters and items in the theme's hues rather than Zygor's red and blue, and the progress bar in your class colour.
- [ ] The window sits in the guide card in the top left corner, above the party frames: the card's width, hanging from its top, with the quest card keeping its own column and height on the right rail.
- [ ] With **Fit guide to its steps** on, the window is as tall as its steps but never runs past the card's foot, even with a step longer than the card; turn Fit off in **Skins** and the window fills the card.
- [ ] The window's action bar (`ZygorGuidesViewer_ActionBar`) still sits above it and still takes its icons from the current step; drag it, and it keeps the place you drop it.
- [ ] Wheel over the step list, click a step, take the next step: the window stays in the card and keeps the card's width.
- [ ] Drag the window away: it stays where you drop it, a printed line says KstyleUI leaves the guide where you put it, and the window is clamped to the screen again. **Guide card** in the Skins settings now reads off. Turn it back on: the window returns to the card.
- [ ] Close and reopen the guide, switch guides from the tab bar, then reload the game: the window comes back to the card each time.
- [ ] Switch **Zygor** off in the Skins settings: the window's own colours and its glass come back where you last had it. Turn it on again.
- [ ] With RestedXP Guides loaded too, show one guide and then the other: the one shown last takes the card, and the other goes back where it was.
- [ ] `/kstyle test`: `zygor` is in the `applied` list. Note any devlog lines that start with `zygor`.

### Icon pack

The repainted icons are not an addon: they are loose texture files the client loads from `_forever_/Interface/Icons` ([`docs/icons.md`](icons.md)). Test them with the game closed between steps.

- [ ] Quit the game. Run `python3 Tools/icons/iconset.py pack` (with `~/.local/share/wow-dev/venv/bin/python`, which has Pillow), then `python3 Tools/icons/iconset.py install --wow "/Applications/World of Warcraft/_forever_" --dry-run` and read what it would copy, then the same without `--dry-run`. Start the game.
- [ ] A buff tile under the minimap shows the repaint (for example Battle Shout), not Blizzard's art. This is the one place no addon could change.
- [ ] An action button, the spellbook and the talents show the repaints; a bag item and the character sheet's equipment show the repainted item icons; a merchant's wares and the loot window too.
- [ ] A tooltip's icon and the Cooldown Manager's icons show the repaints.
- [ ] A store or event icon the pack skipped as encrypted keeps Blizzard's art, with no error.
- [ ] `/reload` changes nothing: the pack is loaded at start only.
- [ ] Quit the game, run the install command with `--uninstall`, start the game: Blizzard's icons are back everywhere.

### Birg layout

Birg is the fourth layout card: one line across the middle of the screen, with you on the left, an orb holding your power in the centre and your target on the right. The action bars stay hidden until you point at them, and spells on cooldown wait in a tray at the bottom. Each piece is a setting on its module's page that Birg switches on. Pick it on step 3 of `/kstyle setup`. Test on a level 60 character with a pet (hunter or warlock) and on one below level 60 for the experience line, with the taint log on ([Turn on the logs before you log in](#turn-on-the-logs-before-you-log-in)). Every line stays unticked until a tester has run it in the client on `staging`; no render proves the absence of taint.

Setup and its settings:

- [ ] 1. Step 3 shows five cards (DPS, Tank, Healer, Birg, Light). On a fresh login, open `/kstyle setup` twice: once with Medallions picked on step 2, once with Frames.
  - General > Big pictures in setup on (the default): the cards have no pictures. One big picture under them shows the card you pick or point at. Birg's is always the Medallions one. Picking or pointing at Light shows a drawn diagram there instead.
  - Big pictures off: the DPS, Tank, Healer and Birg cards each show a small picture, and the Light card a small drawn diagram. There is no big preview.
  - Every picture and diagram draws whole the first time it shows.
  - At 1280x720 the taller window fits on the screen.
- [ ] 2. Birg picked from Frames lands on Medallions, out of combat and in it:
  - Out of combat: pick Frames on step 2 and Birg on step 3, then Apply. You land on Medallions.
  - Now try it once in combat and once on a boss pull. Before each try, out of combat, apply Frames with DPS and Keyboard, then reload. That way the change to Medallions and Birg's settings are both still to come.
  - For each try, pick Frames and Gamepad on step 2 and Birg on step 3. Press Apply in combat, or as the boss is pulled.
  - When combat ends it applies once, landing on Medallions with Birg's looks. There is no "Interface action blocked" message and no new line in the taint log.
  - Point at bars 1 and 2: each has eight buttons, split into two groups of four. General > Controls shows Gamepad.
- [ ] 3. Edit Mode (Esc > Edit Mode) has the layout **KstyleUI Birg**: the quest tracker top left, on the screen and clear of the raid frames; Blizzard's buff viewer above the left half of the cooldown row; the damage meter under the map, 218 by 128 units with five rows; the raid warnings lane clear.
- [ ] 4. Change one Birg setting by hand first, to a value that is neither Birg's nor the setting's default (for example Auras > Buffs > Icon size 40). Then switch Birg to DPS and back, Birg to Frames (General > HUD style) and back, and the Light setup, then Birg, then DPS. Every look comes back each time and your hand-set value survives. A setting turned back to its default by hand, such as Unit Frames > Thin-line frames off, survives the trip to Frames and back, but not a trip to another layout: that trip forgets it, and picking Birg again switches it on. A `/reload`, a relog and a profile switch change nothing.
- [ ] 5. A Birg profile under Frames draws the DPS layout, with its action bars showing and no Lua error.

The setup window's fixes. These are numbered 27 to 30 because 1 to 26 keep the build specification's numbers. Set the setup window's scale in Layout Mode.

- [ ] 27. Your Controls choice (Keyboard or Gamepad bars) survives Birg:
  - Pick Gamepad. Apply Birg, then DPS, then Birg. Then switch General > HUD style to Frames and back.
  - After each step, General > Controls shows Gamepad, and bars 1 and 2 have eight buttons each, split in two.
  - Repeat with each Apply pressed in combat, and check after combat ends.
  - With Birg and Gamepad on, switch Action Bars off. Apply DPS from setup with Action Bars left off. `/reload`, then switch Action Bars on: the bars come back as Gamepad.
  - On a profile that never picked Birg, the Light setup under Medallions still turns both splits off, as it did before.
- [ ] 28. Birg's drawn diagram is complete. Turn General > Layout pictures in setup off and go to step 3:
  - Pointing at Birg shows the power orb in the centre, the essential cooldowns as two blocks with a gap between them, the tray at the bottom, and the story space outlined top left.
  - Point at every card from every other card. Every block draws the first time: the bars and consumables after Birg, Tank's threat block, the story outline after Light.
  - Known limit: set Centre gap to 0 by hand under Birg, and the diagram still draws two blocks, though Apply keeps your 0. The diagram cannot tell a setting you put back to its default from one you never touched.
- [ ] 29. Captions fit beside the big picture. Use an ultrawide screen (5120x1440), Interface size Auto, Big pictures on and the setup window's scale at 0.65:
  - On step 3, point at each layout card, then Centred and Spread.
  - Each caption (such as "Showing: Centred with the DPS layout") wraps inside its column and stays clear above the hint.
  - The hint says Birg always uses Medallions, and does not move from card to card. The Centred and Spread cards sit under it.
  - Repeat with the client in German.
- [ ] 30. Long words in the setup cards stay in their cards. With the client in German, French or Spanish, open step 3 with the setup window's scale at 0.8, then 0.65:
  - No word in a card's note runs past the card's edge. A word too wide for its card is split with a hyphen ("Bedrohungs-" over "anzeige"), near a syllable where one fits; every other word stays whole.
  - Back at scale 1 with Interface size Auto, the default fonts and Text size 100%, German notes have no split words. At a smaller interface size, a wider font or larger text they can.
  - Change the body font (General) with step 3 open: the splits follow the new font.
  - With the client in Chinese, the notes are complete and wrap inside their cards. The headless renderer does not wrap Chinese, so only the game shows this.

Orb and bars:

- [ ] 6. The action bars are invisible, and your keybinds cast in and out of combat. Pointing at a bar, dragging a spell, Layout Mode, quick keybind mode (`/kb`) and a vehicle or possess page show them. The vehicle leave button and a shaman's totems work. The orb has no travel button.
- [ ] 7. Clicks over the tray or the cast bar, where hidden bars sit, press no hidden button.
- [ ] 8. The power line round the orb starts near 7 o'clock, fills clockwise, never lights the gap at the orb's foot, and keeps filling in combat while your power is secret. The number reads over a lit orb. The five-second ring sits in the gap. Note how the line draws against the cap ring and the class medals.
- [ ] 9. The class energy round the orb at Motion Full, Calm and Off (General > Appearance): at Off the state still reads. A proc, your tree's great cooldown and the start of combat make it surge, and the surge stops short of the cooldown medals beside the orb. No edge of a neighbouring frame of the energy art shows at 1080, 1440 and 2160 lines.
- [ ] 10. The power line, the number and the energy draw the first time they show: at login, after a `/reload` in combat, and after switching the crest off and on. The level badge stays hidden through a level-up.

Unit frames:

- [ ] 11. The 2-unit health lines are crisp at 720, 1080 and 1440 lines and on an ultrawide screen, with no keyline.
- [ ] 12. On the first hit the target's portrait shows its health percent and darkens; both go once its health is back at 99% or more, so the number never reads 100. The target's badge reads its health shortened (such as 36K) or its level. A name the game keeps secret in combat shows with no error.
- [ ] 13. A target picked up mid-fight draws its portrait, its darkening, its badge and, on an elite, rare or boss, its mark the first time it shows. A freshly summoned pet draws its portrait the first time it shows, and the darkening once it is hurt; the pet's line has no badge, and an ordinary pet no mark.
- [ ] 14. Switch Unit Frames > Thin-line frames in combat: it applies when combat ends, with no taint. The death fade and the flip-in play at Motion Full and stay still at Calm and Off. The threat glow is round.
- [ ] 15. The target's debuffs, in a row outside its portrait, keep working when auras turn secret on a boss pull, and stay clear of the focus frame and the boss column. The thin cast bar follows casts and channels. The line, the portrait and the pet's portrait take clicks.

Cooldowns:

- [ ] 16. A spell joins the tray when you cast it, not after the global cooldown, and leaves the moment it is ready. Nothing flashes during a global cooldown. A spell with charges keeps steady numbers while a charge recharges. Spells already cooling at login join at their first cooldown update.
- [ ] 17. The hidden icons, the rings, the proc auras, the tray and its end caps draw the first time they show: at login, after a loading screen, after Alt-Z, after a `/reload` mid-fight, and when an element's Shown rule reveals the tray mid-fight.
- [ ] 18. With a potion and a trinket in the tray, enter and leave the cooldown restriction and the aura restriction (a boss pull, or the forced restrictions in [Turn on the logs before you log in](#turn-on-the-logs-before-you-log-in)): the tray, the split row beside the orb and their numbers keep working, with no error.
- [ ] 19. At 1280x720 and 5120x1440 the timers clear the end caps. The caps, the tray and the bare clock read over bright and dark ground. A ready or parked tray icon shows nothing on hover.
- [ ] 20. With Cooldowns > Display set to Restyle Blizzard's, Blizzard's essential row sits left of the orb, not on it.
- [ ] 21. At rest (out of combat, no target, power full) the cooldown medals, the tray, its caps, the experience line, the clock and the pet's portrait fade to 35% and wake together. At the maximum level the line hides and the clock keeps its place.

Around the edges:

- [ ] 22. The square map has filled corners and no trace of a ring, and draws whole the first time it shows. Blips, tracking, zoom, pings and other addons' buttons work. Changing Minimap > Minimap frame in combat gives no error.
- [ ] 23. Your buffs in the bottom right corner grow left, then up, show no timers, and cancel on a right-click out of combat. Your debuff rows keep working through the secrecy change on a boss pull.
- [ ] 24. In a party of two to five, the rows read with you in the bottom row, and click-casting works. Raid frames sit in the top band, also with a guide addon loaded. The bare chat shows its tabs and edit box when you point at it.

The whole layout:

- [ ] 25. With the profiler ([`PROFILING.md`](PROFILING.md)), compare Birg with DPS in a fight. With each new setting off, its piece costs nothing.
- [ ] 26. Birg reads at 1280x720 and 5120x1440, Centred and Spread, and on a screen narrower than 16:9. With the client in Chinese (zhCN, the game's font), and with names in a script the Barlow font lacks, the text draws without clipping.

Birg look fixes (the owner, 2026-12-04):

- [ ] 31. The damage meter shows while you play alone. On a profile that picked Birg before this change, `/reload` once: Meters > Damage meter > Only in a group now reads off, and the meter stands under the map while you quest solo. If you had switched Only in a group on yourself, it stays on.
- [ ] 32. The consumables bar shows under Birg and never fades. On a profile that picked Birg before this change (Lee's own, for one), the first login switches the bar on once; switch it off by hand, `/reload`, and it stays off. With potions, food, bandages and other consumables in your bags, the bar stands left of the tray under bar 1, fully visible without pointing at it, and touches nothing at 1920x1080, 2560x1440, 5120x1440 and 3840x2160, Centred and Spread. Its buttons use their items out of combat and in combat.
- [ ] 33. Nameplates under Birg draw 2-unit lines (Nameplates > Health bar > Thin-line bars is on). At 1080 and 1440 lines and on an ultrawide screen, an enemy's and a friend's health line is crisp, as thin as the unit frames' line, with no edge or shine, and runs through the middle of where the 9-unit bar was. The name, the level and the target's ticks stand where they stood. Clicking just above or below the line still targets the unit; a pull of eight or more stacks with the same spacing as before. A cast shows as a 2-unit line under the health line with the spell's name under it and, with Show the time on, the time under its right end; with Spell name position set to Centre, then Right, the name keeps clear of the time; an interrupt still turns it, and the target highlight and the target's ticks still read. Pick DPS on step 3 of `/kstyle setup`: the 9-unit bars and the 6-unit cast bar come back. With Thin-line bars switched off by hand under Birg, it stays off when you leave Birg and come back.
- [ ] 34. The damage meter under Birg draws each row as a 2-unit line under the name and amount (Meters > Thin-line bars is on), the rows 22 units apart, so the card under the map shows more of the group than before; a pull's numbers stay readable over bright and dark ground. Point at a row: the breakdown's rows are lines too. With the threat meter on in a group, its rows match and a click on a threat row still reaches the world. The swing timer is a 2-unit line at the foot of its place with the time above its right end, through melee, a ranged shot, an off-hand and a weapon swap. Pick DPS on step 3 of `/kstyle setup`: the 12-unit rows and the full swing bar come back.
- [ ] 35. Your cast bar under Birg is a 2-unit line, as thin as the unit frames' health line, with the spell's name in capitals under it and no spark. Cast, channel, get interrupted and fail a cast: the name, the red of a failure and the tint of an uninterruptible cast still read. Target a caster: its cast is a line too, under the target's frame, with its name under the line, clear of the target of target (a boss's collar included: target a mob whose target is a boss, such as a boss's add) and the tracked buff bars, at 1280x720 and 5120x1440. Move the target cast bar in Layout Mode and make it shorter than about 21 units: the name goes back inside a 14-unit bar.
- [ ] 36. The quest card and the guide card under Birg are bare (Skins > Cards > Thin-line cards is on): no glass, edge or gilt, only a soft dark backing that keeps the text readable over bright snow, water and dark caves. Their headers (QUESTS, the guide's name) are in the unit frames' name face in capitals, outlined, and the quest lines, objectives and guide steps in the same face, outlined, with counts in the number face. Scroll the quest card, collapse it, and step through a RestedXP guide (and a Zygor guide, if you use one): nothing overlaps and the text stays sharp at 1080 and 1440 lines and on an ultrawide screen. Bags, the character sheet and the world map keep their faces. `/reload` under Birg and log in again: the quest card's backing draws the first time the card shows. Hide the guide (RestedXP's or Zygor's), switch Thin-line cards off and on, and show it: its backing draws. Pick DPS on step 3 of `/kstyle setup`: the glass and the old faces come back.
- [ ] 37. The damage meter's card under Birg is bare like the quest and guide cards (Meters > Bare card is on): no glass or edge, a soft dark backing behind the rows, which stay where they were and read over bright and dark ground. With the threat meter on in a group, and with Blizzard's own meter restyled (Meters > Damage meter > Style set to Restyle Blizzard's window), their cards are bare too. With the threat card down out of combat, switch Bare card off and on, then pull: the threat card's backing draws on its first show. Pick DPS on step 3 of `/kstyle setup`: the glass comes back.
- [ ] 38. The tracked buff bars beside the target under Birg (Rapid Fire, Mend Pet, a trinket proc) are 2-unit lines with the buff's name and its countdown under the line, like the cast bars (Cooldowns > Tracked buff bars > Thin-line bars is on, Bar height 22, Name size and Timer size 8), the icon at the left, the names in the unit frames' name face. Check it with Blizzard's own bars restyled (the default on this client) and with Cooldowns > Display set to KstyleUI icons. The line runs down as the buff runs out; a bar that refreshes fills again; two or three bars stack with the same gaps, no text crosses the next bar's line, and nothing touches the target frame, the buff icons or the focus target above (Birg puts the focus and its target 6 units over the bars' place). At 1280x1024 (or 1452x1089), where Edit Mode puts the bars straight above the focus frame, the last bar's name and time stay inside the bar, clear of the focus frame. At 1280x1024, 1366x768, 1452x1089, 1920x1080 and 2560x1440 (Auto size) the bars are lines, the name and time sit just under the line, and neither is cut at the bar's foot. With Blizzard's bars restyled, set Edit Mode's Bar Content to Name Only, then Icon Only, then back: the line starts at the slot's left with no icon, then after the icon, and nothing doubles or jumps; then pick DPS while Name Only is set: Blizzard's Name Only bars come back, starting at the slot's left. Set General > Appearance > Text size to 130%: at 1920x1080 and up the lines stay, as the text floor already sets the caption's size; at a smaller screen the square bars may come back, never a cut caption; back at 100% the lines return. Set Bar height to 12: the square bars come back. Pick DPS on step 3 of `/kstyle setup`: the 12-unit square bars with the subtle fill come back.
- [ ] 39. Under Birg the experience bar is a 2-unit line in its purple, as thin as the unit frames' health line, with no black frame (DataBars > Experience bar > Thin line is on); gaining experience moves it, rested experience still shows, and the dock under it stays where it was. Set a focus and let it cast: its cast is a 2-unit line under the focus frame with the spell under it; the focus frame itself is the same size as before and nothing touches the focus target. Pick DPS on step 3 of `/kstyle setup`: the framed experience strip and the focus's slab cast come back.
- [ ] 40. Under Birg the chat is in the unit frames' name and number face (Barlow, outlined, as on the quest card's lines; Chat > Font is Barlow Semi Condensed SemiBold): party, guild and whisper lines, system and loot lines, links, class-coloured names and the lines that come back after a `/reload`. They read at 1080 and 1440 lines and on an ultrawide screen, and long lines wrap without clipping. Press Enter: the text you type is in the same face. Point at the chat: the tab names are in it too, in capitals. Loot an item and some money: the loot feed's names and the money are in the same face. The clock under the tray is in the same face as the tray's cooldown numbers. Track a faction and point at the reputation bar: its caption is in that face. Type in chat in a fight and after it: no Lua error and no blocked-action message. Pick DPS on step 3 of `/kstyle setup`: the chat, the edit box, the tabs, the feed and the clock take their old faces back. Set Chat > Font to a font of your own, then pick Birg: Birg keeps your font, and the loot feed's names follow it, under Birg and under DPS.
- [ ] 41. Under Birg the party rows are thin lines like the player and target frames (Party and Raid > Party > Thin-line party frames is on): each member's medallion disc, the name in capitals in the unit frames' name face, outlined, over a 2-unit health line from the disc to the row's end, the percent at the end of the name line, and no dark backing or box behind the name. In a party of five at 1080 and 1440 lines and on an ultrawide screen, nothing touches: the role pip, your heals, the indicators under the line's end, the leader crown, the marker and ready check on the disc, and the debuffs beside the row. Click the disc, the name and the line: each targets the member, and click-casting works on all three. Take a heal and an absorb on a member: the heal and absorb show as segments on the line, and the shield as a hairline under it. Pull aggro on a member: a round halo glows around their disc in the threat colour. A dead member reads Dead and an offline one Offline at the row's end; a member out of range fades. Turn Party > Power bar on: a short 2-unit power line sits under the health line. `/reload`, and have a member join after login: every row draws its disc, name and line the first time it shows. Switch Thin-line party frames off and on in combat: nothing changes until combat ends, with no "Interface action blocked" message, and then the rows switch. Pick DPS on step 3 of `/kstyle setup`: the slab rows with their backing come back.

## Run the smoke checks

Type `/kstyle test`. Chat prints `Test finished: N passed, N failed, N warnings.` The test checks that each module you switched on is running, that no Lua error was caught since login, that the APIs KstyleUI needs exist, that a profile export round-trips, and each module's own check.

- `PASS` is fine.
- `WARN` names an optional API that is missing and the fallback KstyleUI uses. Send it.
- `FAIL` is a bug. Send it.

Type `/reload` afterwards so the results are written to disk.

## Run the spikes

The spike addon answers the questions the code had to guess about in build mode. Its full guide is [`Tools/spikes/KstyleUI_Spike/README.md`](../Tools/spikes/KstyleUI_Spike/README.md). In short:

1. Out of combat in a city, type `/kspike basic` and wait 20 seconds. It shows the fonts panel, the scale card and the textures panel one after another and takes a screenshot of each.
2. Type `/kspike presets`, switch the experience preset in Options, and type `/kspike presets` again.
3. On a warrior, druid or rogue, type `/kspike paging`, change stance or form, and click the test button. Then `/kspike stop`.
4. Type `/kspike header`, target something and clear it, and join a party. Then `/kspike stop`.
5. Before the boss, switch the Cooldowns module off in `/kstyle`, so Blizzard's essential cooldowns show again. KstyleUI's mirror hides them.
6. Next to the dungeon boss, out of combat, type `/kspike pull`, then pull the boss. Type `/kspike shot` once in combat while the spike's cooldown row and Blizzard's are both on screen.
7. Type `/reload`, then switch the Cooldowns module on again.

`/kspike status` shows what is still running, and `/kspike list` names every spike.

## Send the results back

Type `/reload` (or log out) after your last check, so the game writes everything to disk. Then tell the agent the session is done. The agent reads these files:

| What | Where |
| --- | --- |
| KstyleUI's saved data and devlog: every caught error, every fallback taken, the `/kstyle test` results | `/Applications/World of Warcraft/_forever_/WTF/Account/<ACCOUNT>/SavedVariables/KstyleUI.lua` |
| The spike results | `/Applications/World of Warcraft/_forever_/WTF/Account/<ACCOUNT>/SavedVariables/KstyleUI_Spike.lua` |
| The taint log | `/Applications/World of Warcraft/_forever_/Logs/taint.log` |
| Screenshots | `/Applications/World of Warcraft/_forever_/Screenshots/` |

`<ACCOUNT>` is the folder named after your account, in capitals. With them, send:

- Each checklist item that failed, with what you saw instead.
- BugSack's text for any Lua error, if you use it.
- Which screens and resolutions you tested.
- Your font choice from the fonts screenshots.

When every module passes, including the pass with the forced restrictions on, `staging` can move to `main`. Before the tag is pushed, the `nightly` workflow passes on the exact commit to be tagged, or, only when GitHub cannot run `nightly`, `bash scripts/gate.sh release` passes on that commit ([`DEVELOPING.md`](DEVELOPING.md), Releases and testing).
