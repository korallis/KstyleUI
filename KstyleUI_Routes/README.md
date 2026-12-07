# KstyleUI_Routes

## Why

Road geometry must stay out of login. This load-on-demand data addon exports
`KstyleUI_RouteData`, with one deferred constructor per world continent (0 is
Eastern Kingdoms, 1 is Kalimdor), a deferred `overlays` constructor and a
`travel` table. Skins constructs and indexes each graph once
on its first route, then releases that constructor. The other continent remains
unconstructed. Neither file runs at login.

The simplified ASCII points come from the owner's Forever 1.60.1.70959 client.
These wrappers use the corrected `~/.cache/kstyleui-navmesh/out/graph/` outputs
from `Tools/nav/build_graph.py` at `23dcea6ef6e9710161417f9e441f93fee4b3253a`
(PR #563, merged into staging), including duplicate travel-edge removal.
No client art, meshes, Wowhead, wclbox or third-party addon data are included.
Regenerate with that tool and wrap its returned table in the existing deferred
constructor. Run `python Tools/dev/crlf.py KstyleUI_Routes`.

Edges use world yards. Flights are directed and offered only when both endpoint
names match discovered, same-faction (or neutral) client taxi nodes. Boat/lift
seconds include the graph's fixed wait estimate. Remote transport endpoints
belong to another coordinate system and are excluded from continent searches.
Off-road connectors over 60 yards are dashed and carry the ground warning.

`C_Map.GetWorldPosFromMapPos` returns the world continent ID used by the graphs.
The client extract's `Map.csv` identifies 0 as Azeroth / Eastern Kingdoms and
1 as Kalimdor; these are not UI map IDs. Taxi queries use the player's
`C_Map.GetMapInfo` parent chain up to `Enum.UIMapType.Continent`, with no fixed
UI map IDs. At UI source `9dc84f0`, `MapDocumentation.lua` defines `GetMapInfo`,
`UiMapDetails.mapType` and `parentMapID`; `Blizzard_WorldMapTemplates.lua` follows
that parent chain and `ZoneLabelDataProvider.lua` uses the Continent enum.

Movement re-snaps the player's connector. The existing path and its map dots
stay cached until the nearest start node changes (or the destination or travel
settings change); canvas changes only reproject the path. Both road and direct
lines use a bright three-unit fill and a dark five-unit outline compensated for
canvas scale, below zone labels. The movement-tick check lives in
`test-perf-worldmap-roads.lua` beside the real-graph query budget.

## Files

`Routes.xml` loads them in this order:

| File | What it holds |
| --- | --- |
| `Init.lua` | `KstyleUI_RouteData`, the table the data files fill |
| `EasternKingdoms.lua` | `KstyleUI_RouteData[0]`: the deferred constructor for continent 0's road graph ([Why](#why)) |
| `Kalimdor.lua` | `KstyleUI_RouteData[1]`: the deferred constructor for continent 1's road graph |
| `Overlays.lua` | The deferred `overlays` constructor: map overlay tiles by UI map ([Overlays and travel stops](#overlays-and-travel-stops)) |
| `Travel.lua` | The `travel` table: zeppelin paths, the Deeprun Tram's ends and road place area ids |

## Overlays and travel stops

`Overlays.lua` and `Travel.lua` come from the owner's Forever 1.60.1.71037
client (build key `0acab1e6aa41b46165d2ca66853b417b`) through
`Tools/nav/build_travel.py` (git blob `fe624428a383c480828430077b29aa55c072d948`),
which uses the same TACTTool and DBC2CSV export as the graph tool. Copy its two
cache outputs here and run `python Tools/dev/crlf.py KstyleUI_Routes`.

- `overlays()` returns `{[uiMapID]={{width,height,offsetX,offsetY,fileID,...},...}}`:
  579 `WorldMapOverlay` rows whose art `UiMapXMapArt` assigns to a UI map, with
  their layer-0 `WorldMapOverlayTile` file ids in row-major order. One row whose
  tile count does not match its size is left out. Skins builds it only when
  Reveal unexplored areas is on and the map is open, then releases the constructor.
  `Routes.xml` loads `Overlays.lua` with the road graphs, so the first route
  compiles this 18 KB constructor even with Reveal off. It never runs at login,
  since this addon loads on demand, and moving it into a separate addon would add
  more than that one compile saves.
- `travel.zeppelins` lists the `TaxiPath` ids of `Transport,` paths that rise
  above 30 yards between stops; boat docks whose path id is listed are zeppelin
  towers. The road graphs' dock ids are `b<TaxiPath>_<stop>`.
- `travel.tram` holds the Deeprun Tram's two ends on continent 0: the centre of
  each capital's straight gnome tunnel WMO group (`Straight06` in Stormwind,
  `straight01` in Ironforge; Stormwind's lies 55 yards from `Map.db2`'s Deeprun
  Tram corpse point, and the tool refuses more than 80), and 118.5 seconds: the
  tram car's `TransportAnimation` one-way travel of 58.6 seconds plus the fixed
  60-second wait the boats use. Skins joins each end to the nearest town or
  flight master node (`Stormwind, Elwynn` and `Ironforge, Dun Morogh`, 502 and
  230 yards away) and charges those yards at walking or riding speed on top of
  the ride.
- `travel.areas` maps the 855 `AreaTable` ids on continents 0 and 1 whose English
  name, or that name without a trailing ` City` (only Stormwind City needs it), is
  a shipped road place's name or its part before a comma, to that place name.
  `GetBindLocation` returns the bind area's name in the client's language, so
  Skins compares it with `C_Map.GetAreaInfo(id)` when no English place matches.

No portal ships. The client names portal spells (`SpellName` lists `Portal to
Darnassus` 1217949 and `Portal to Auberdine` 1330423), but a name does not prove
a fixed endpoint in either direction: `SpellTargetPosition` is server data and
not in the client, and DBC2CSV has no 1.60.1.71037 definition for `UiMapLink`
(the 70959 extract held no rows). No edge is invented, so a trip that needs a
portal, such as Darnassus to Rut'theran Village, has no connected road route.
Class teleport arrivals are shipped graph places named by each spell
(`Teleport: Stormwind` arrives at the `Stormwind` AreaPOI).
