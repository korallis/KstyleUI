# Medallions extra-bar presets

The Action Bars page offers Off, Two rows on the slab (C), Beside the slab (D) and Three rows of five (F) in Medallions. Under Frames it shows the selector only while a preset is applied, with Off and that preset, so the player can undo it; Frames stacks bar 5 above bar 4 on the right rail meanwhile. `extraBarsLayout` is the requested value; `extraBarsApplied` is the last value applied out of combat. `Settings.lua` owns the one-shot settings table and previous-settings snapshot; `Module.lua` uses the existing combat queue and bar apply path.

```mermaid
stateDiagram-v2
    [*] --> Off
    Off --> Waiting : choose C, D or F in combat
    Off --> Preset : choose C, D or F out of combat, snapshot bars and positions
    Preset --> Preset : player edits buttons per row, rows, size, buttons or position
    Preset --> Preset : choose another preset, keep original snapshot, restore bars 1 and 2 when leaving F
    Preset --> Off : choose Off out of combat, restore snapshot
    Preset --> Preset : switch to Frames, bars 4 and 5 stack on the right rail
    Preset --> Off : choose Off under Frames out of combat, restore snapshot
    Preset --> Waiting : choose another value in combat
    Waiting --> Waiting : another selection replaces requested value
    Waiting --> Off : combat ends, latest request is Off
    Waiting --> Preset : combat ends, apply latest C, D or F request
```

C writes bars 4 and 5 as one row of 12 (12 per row); D writes 8 buttons at 4 per row in 2 rows; F writes bars 4 and 5 as 10 buttons at 5 per row in 2 rows growing up, and bars 1 and 2 as 5 buttons at the crest's height, adding bars 1 and 2 to the snapshot. Applying C, D, F or Off out of combat also re-runs Setup's Edit Mode restyle for Blizzard's tracked buff viewers, moving only viewers still in their default or KstyleUI-stamped place. Applying a preset refreshes Layout defaults for the additional rows and their clearance. Layout still resolves saved player positions on top. C's and F's upper rows join the main slab only while their actual rectangles align with its sockets; reshaping or moving either row releases it to its own slab plate. D moves a conflicting default chat and loot-feed position; a saved chat position is never written, and a conflicting left bar moves above it instead, without a saved place of its own, so it keeps following bar 1, and it is placed again as soon as the chat window moves or changes size. Under C, bar 4 raised wider than bar 1 lines its crest-side edge up with bar 1's and grows outward, and a saved chat window in its path lifts it the same way; at 21:9 and wider the pet and stance bars stand over bar 4 where it is drawn, so they rise with it when that chat window moves or changes size, and nothing is saved for any of them. The normal [arrangement and layout-class flow](arrangement-layout-class.md) continues to preserve saved positions.
