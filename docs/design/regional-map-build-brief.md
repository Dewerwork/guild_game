# Regional Map Build Brief

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns `regional-map-requirements.md` (draft 2, 8 December) into work: the true map, routes, navigation, the clerk's map, markers, discovery on the road, seeding the world and custom missions (stages M1 to M9, ORD-1). It was checked against the code after plot stage P11. David asked for the region map system to be built (10 December): where this brief takes a side, it says so, and he can overrule any of it afterwards. Its decisions are numbered MB1 onwards (section 13).

Stages M1 to M4 are set out in full. M5 to M9 are set out as far as the requirements and the code allow today; each gets a short pass of its own against the code as it stands when its turn comes, as plot stages P3 to P11 did.

---

## 1. What this delivers

- **M1 The true map.** `data/region/map.json` is loaded and checked. Every cell has its terrain, survey state, area and danger; places, ways and crossings sit on it; seasons change it. Every quest is placed: on a place of the map, or at a town place. A quest's trip length comes from the shortest way there on the map, not from its file.
- **M2 Routes and dispatch.** The dispatch form shows the map, with the route there and the route home, their days and the desk's own guess at their danger. The clerk can move a route through waypoints. A party can argue for a way of its own, and one draw decides which way it really goes.
- **M3 Navigation.** The whole trip is walked at dispatch, cell by cell, with the Guide and the Walker: wrong turns, being lost without knowing it, the day's end, doubt and giving up, arriving at the wrong place. The road's danger and tags come from the cells crossed. The tracking book says where a party should be; a search looks there.
- **M4 The clerk's map.** The map hangs behind the desk and rolls out on it: the old survey, filled in from what parties walked; the pencil line of each trip; the lie of the land; the clerk's own notes; layers to filter.
- **M5 to M9.** Markers from debriefs and reports, then from conversation; things seen on the road; causes that grow on the true map; custom missions.

## 2. Where to start

- `regional-map-requirements.md`, all of it; `docs/content/region-map.md` (the file's format and the loader's rules); `region-gazetteer.md` (every place, way and area).
- `quest-resolution-build-brief.md` section 5.3 (roads) and section 7 (layers); `sim/roads.gd`, `sim/resolver.gd`, `sim/layer_fit.gd`, `sim/journeys.gd`, `sim/search.gd`.
- `plot-p11-build-brief.md` (the clerk's map as plot facts, `sim/clerk_map.gd`), `sim/plot_content.gd` (`region_map`), `sim/causes.gd`, `sim/recon.gd`.

## 3. House rules

As the plot stages:

- **Thin `Simulation`.** New rules live in new files: `sim/region.gd`, `sim/routes.gd`, `sim/navigation.gd`, `sim/map_notes.gd` and so on. `simulation.gd` gains calls, not bodies.
- **No content ids in code.** Terrain, way and place kinds are words the map's format defines; place ids live only in data.
- **Each stage has a switch, off in the tests' fixed tuning** (`tests/fixtures/tuning_brief.json`) and on in `data/tuning.json`, so the resolver's cases and every test that does not ask for the map play exactly as before. A stage switched on in `Golden.SETTINGS` records the golden masters again in the same commit, and says so (ORD-3). The save fixtures play with it off (`Golden.old_save_settings`).
- **Determinism (PRN-6).** Every draw a stage adds comes from a generator of its own, seeded from the simulation's seed, the party id and a key (`Resolver._generator`), so adding a rule never moves another rule's draw.
- **The scramble test.** Writers' notes (`notes`, `about`) and anything the true map holds that the clerk has not learned are never in a view.

## 4. What the code does differently, and how this brief settles it

| # | Requirement | What the code has | How this brief settles it |
| --- | --- | --- | --- |
| R1 | "The guild starts with an old survey map" (MAP-6); the map file is the source of truth (RGN-1, RGN-5) | `PlotContent.region_map()` reads the guild's cell and each place's cell and survey line; nothing else | `Region` loads all of it once; `PlotContent.region_map()` reads through it (MB1) |
| R2 | "Quest distance comes from the map" (ORD-1 M1, RGN-5, RGN-6) | `distance_days` in each quest file, read everywhere | A placed quest's `distance_days` is set from the map when it is made, so everything that reads it reads the map (MB6). The file's number stays as the distance with the map switched off |
| R3 | Quests take places from the map at M1 (P11 brief, R77) | Quest files have `place`, always `""`; plot slips have `region_place` | Quest files gain `region_place`, as slips have; a town job names its town `place` instead (MB4, section 6.5) |
| R4 | "Town quests have no travel (distance 0)" (REG-8) | Eleven town jobs (rats in the brewery, the vault beneath the Exchange) are one or two days out | With the map on, a quest at a town place has distance 0 (MB5) |
| R5 | Seasons (REG-7, section 15.1, waiting on David) | `Calendar.SEASONS` names them; nothing follows them. The clerk's room shows spring for months 1 to 3, summer 4 to 6, autumn 7 | The campaign starts in spring, as the window shows; section 15.1's table is taken as proposed (MB2, MB3) |
| R6 | "The travel tier Lost is removed" (CHG-1) | The built table has no Lost tier: Swift, Smooth, Hard going, Turned back, Turned back hurt, Ambushed, Disaster on the road | Nothing to do |
| R7 | "The eight data roads are drawn onto it as ways" (ORD-1 M1) | All eight road ids in `data/roads/` are ways on the map already | A check keeps it so (MB8). Until M3 the road's record still gives its danger and tags |
| R8 | The road's danger and tags from the cells crossed (CHG-2) | `Roads.for_quest` reads the road's record | At M3, with navigation on, `Roads.for_quest` builds the road from the trip (section 8.6) |
| R9 | "Close enough to find the site" (ARR-2; open question 1) | Nothing | Two cells, as proposed (MB30) |
| R10 | A member hurt adds doubt (DBT-2) | Navigation runs before the layers (CHG-4), so nobody is hurt yet | Members who set out hurt count; hurts on the way do not, in version 1 (MB28) |
| R11 | "Finds something else" at the wrong place (ARR-3) | Nothing is on the true map but plot causes until M8 | A wrong place finds nothing until M8 seeds the map (MB32) |

## 5. Files

- **M1 new:** `sim/region.gd` (`Region`), `sim/routes.gd` (`Routes`), `tests/test_region.gd`, `tests/test_routes.gd`, `tests/fixtures/region/*.json` (small maps for the tests).
- **M1 changed:** `sim/quest.gd` (`region_place`; distance from the map; checks), `sim/calendar.gd` (seasons), `sim/plot_content.gd` (`region_map` through `Region`), `sim/plot_desk.gd`, `sim/causes.gd`, `sim/recon.gd` (a slip's or a request's distance from the map), `sim/game_data.gd` (`Region.validate`), `data/quests/*.json` (each placed), `data/tuning.json` and `tests/fixtures/tuning_brief.json` (`region`), `tools/golden.gd`, the golden masters, `tests/modules.json`, the README, `docs/content/quest.md`, `docs/content/region-map.md`.
- **M2:** `sim/routes.gd` (party costs, the clerk's plan, the party's own route), `sim/route_plans.gd` (`RoutePlans`: plans on the desk, the argument, the draw), `ui/map/map_view.gd` (`MapView`, the paper map drawn, shared with M4), `ui/desk/dispatch_form.gd`, `sim/party.gd`, `tests/test_route_plans.gd`.
- **M3:** `sim/navigation.gd` (`Navigation`), `sim/roads.gd` (`from_trip`), `sim/resolver.gd`, `sim/layer_fit.gd`, `sim/journeys.gd`, `sim/search.gd`, `data/reports/debrief_layers.json`, `tests/test_navigation.gd`.
- **M4:** `sim/map_notes.gd` (`MapNotes`: the survey filled in, pencil lines, the clerk's notes), `ui/map/*`, `ui/views/desk_view.gd` (the map on the wall), `tests/test_map_notes.gd`.

## 6. M1: the true map

### 6.1 The region (MB1)

`Region.map(path := "res://data/region/map.json") -> Region` reads the file once and keeps it. Its cells are kept in packed arrays, indexed `y * size + x`:

- `terrain(cell)`: `plains`, `farmland`, `forest`, `deep_forest`, `hills`, `mountains`, `marsh`, `river`, `lake` or `ruins` (the file's `terrain_keys`).
- `survey(cell)`: `charted`, `sketchy` or `blank`, as the old survey has it on day one (MAP-6).
- `area(cell)`: the area's index, or -1. Each area: `{"id", "name", "kind", "danger", "survey"}`. Its `notes` are not kept.
- `way(cell)`: the quickest way kind through the cell (`road`, then `path`, then `trail`), or `""`; `ways_at(cell)`: the ids of every way through it. Each way: `{"id", "name", "kind", "cells"}`. Its `about` is not kept.
- `crossing(cell)`: `bridge`, `ford` or `""`.
- `places`: id to `{"name", "kind", "x", "y", "survey", "area"}`; `places_at(cell)`. Their `notes` and `tags` are not kept.
- `guild`: the guild's cell.

Writers' notes are dropped as the file is read, so no view can reach them (the scramble test). `PlotContent.region_map()` and `region_places()` keep their shapes and read through `Region`.

### 6.2 What a cell costs to cross (MB2)

A step into a cell takes its crossing days: the cell's terrain cost, or its way's cost when it holds a way, whichever is lower (REG-4), times the season's factor (6.3), times `cell_days` (0.25, from the map), times 1.414 for a diagonal step. Tuning, in multiples of a cell of open ground:

| `region.terrain_days` | | `region.way_days` | |
| --- | --- | --- | --- |
| plains, farmland | 1 | road | 0.8 |
| forest, hills | 1.5 | path | 0.9 |
| ruins | 1.25 | trail | 1 |
| deep forest, marsh | 2 | | |
| mountains | 2.5 | | |
| river | 3 (wading, away from a crossing) | | |
| lake | 0: cannot be crossed | | |

A bridge or a ford is a river cell on a way, so it costs the way's cost. A route may always end on its destination, whatever the cell (the drowned chapel sits in the lake: a party goes to the shore above it). On open ground a day is four cells (DAY-1); on a road, five.

### 6.3 Seasons (MB3)

`Calendar.season_on(day)`: months 1 to 3 of the campaign are spring, 4 to 6 summer, 7 to 9 autumn, 10 to 12 winter, and round again; the same rule the window in the clerk's room already shows. The campaign is seven months, so it runs from spring into autumn, and winter's rules are there for a longer one.

Each season's entry in `region.seasons` holds `days` (factors on crossing time), `follow` (points on the follow chance, M3), `danger` (ranks added) and `closed` (place kinds whose cells cannot be crossed). A key in `days`, `follow` and `danger` is a terrain, a way kind or a crossing kind; a cell takes every factor that names its terrain, its way kind or its crossing. Section 15.1's table, as proposed:

| Season | `days` | `follow` | `danger` | `closed` |
| --- | --- | --- | --- | --- |
| spring | ford 2, marsh 1.25 | marsh −5 | river +1, ford +1 | |
| summer | | | | |
| autumn | marsh 1.25 | forest −5, deep forest −5 | | |
| winter | hills 1.25, mountains 1.5, plains 1.1, forest 1.1, road 1.1 | every terrain but river and lake −10; ways 0 | hills +1, mountains +1, deep forest +1 | pass |

The slip and the clerk's map never show a season's effect (REG-7). A trip is worked out with the season of each day it crosses (SEA-2) from M3; until then a quest's distance is reckoned in summer, the baseline (MB6).

### 6.4 Danger (MB7)

A cell's danger is its area's rank, or F outside any area, plus the season's steps, held at S. M3 adds what raises a road (`RoadNotes.raise`, world effects) to the cells of the way it names, and M8 adds the causes around a cell (REG-5).

### 6.5 Places for quests (MB4, MB5)

A quest file names `region_place` (a place on the map) or, for a job in town, its town `place` (`data/places/`). The places, from the writers' notes on the map and the clients' homes:

| Quest | Placed at | Quest | Placed at |
| --- | --- | --- | --- |
| q001 goats on the chapel roof | upper_hennet (Hob's goats) | q025 | smugglers_cove |
| q002 | hennet_bridge | q026 | fallow_ford |
| q003 foxes in the hen house | brindle (Ada Wick, on the Brindle road) | q027 | st_aldos |
| q004 the lockbox | town: homes | q028 | glass_monastery |
| q005 | mossback_hollow | q029 | high_pasture |
| q006 rats in the brewery | town: barley_mow | q030 | sallow (Sela Brann's alehouse) |
| q007 the ghost in the privy | town: homes (Mill Lane) | q031 | highmoor |
| q008 the cheese cart | brindle (the fair) | q032 the sealed library | town: reading_room |
| q009 wasps in the bell tower | town: temple | q033 | barrow_on_gallows_hill |
| q010 | westcombe | q034 | black_bridge |
| q011 beavers at the mill weir | town: tallow_mill | q035 the orchard | town: country_round (the Pike orchard) |
| q012 the cooper | town: lower_quay | q036 | drowned_chapel |
| q013 | lady_ambrys_house | q037 the basilisk trail | cairn_on_the_old_salt_road |
| q014 the mill cellar | town: tallow_mill | q038 | lord_ashcombes_house |
| q015 spiders in the weaving shed | town: tanners_row | q039 the hill giant's toll | kell (the mayor of Kell) |
| q016 | wardens_cairn | q040 | old_signal_tower |
| q017 | hill_shrine | q041 | high_pass |
| q018 the boar of Ashen Wood | mossback_hollow (in Ashen Wood) | q042 the vault | town: market_square |
| q019 | abbey_at_corrow | q043 | holloway_house |
| q020 | marsh_end | q044 | kestrel_mine |
| q021 the peddler's mule | forgotten_rook (the wood south of town) | q045 | border_office |
| q022 | pellow | q046 the siege golem | south_watch (the old works on the town's south side) |
| q023 | lord_fennicks_tomb | q047 | coldwater |
| q024 | calder_crag | q048 | ruined_abbey |

Eleven town jobs lose their road: with the map on they are worked in town, as plot jobs in town are (REG-8). q046's castle yard is not on the map; the nearest works of the kind are South Watch, which David may move.

### 6.6 Distance from the map (MB6)

`Routes.distance_days(data, region_place, place, written)`: with `region.enabled`, a region place's distance is the shortest way from the guild in summer with no party's skills, rounded half up, at least 1; a town place's is 0; a quest with neither keeps `written`. Ordinary quests (`Quest.from_def`), plot slips (`PlotDesk`), requests of the guild's own (`Causes`) and recon (`Recon`) all go through it, so the slip, the interview, the expected return, the fit's road terms and the fee all read the map. The distances are worked out once per map from the guild (one search over the whole grid) and kept.

The map makes trips longer (RGN-6): with this brief's costs, the 36 country quests come to 1 to 10 days out, where their files say 1 to 3. No deadline falls short of its trip and its work at the map's distances; a check keeps it so.

### 6.7 Checks (MB8)

`Region.validate()`, from `GameData.validate()`, as `docs/content/region-map.md` asks: each row is `size` long and uses known letters; every place and way cell is on the grid; every key in `area_rows` belongs to an area; ids are unique; place kinds, way kinds, crossing kinds and danger ranks are known; each way's cells run step by step with no gaps; every crossing is a river cell on the ways it names; every `exit` is on the edge; the guild's cell is on the grid and not water. Then: every road in `data/roads/` is a way on the map; every quest's `region_place` is a place on the map; with the map on, a quest's deadline is no shorter than its trip there and its work.

### 6.8 Tests

`tests/test_region.gd`: the real map loads with the guild at 32, 32, its counts (92 places, 31 ways, 21 areas, 5 crossings), terrain, survey, areas, ways and crossings at known cells, no writers' notes kept, and no problems; a small fixture map with each problem the checks name. `tests/test_routes.gd`: on a fixture, roads are quicker than open ground, a lake is never crossed, a river is crossed at a bridge rather than waded, diagonals cost more, the destination is always reached; spring doubles a ford, winter closes a pass; the season of each day; quest distances from the real map with the switch on and the file's with it off; a town job at 0; slips, requests and recon from the map.

## 7. M2: routes and dispatch

### 7.1 What a party pays off the ways (MB10)

Off the ways, a cell's terrain cost is multiplied by `1 − route.per_survival × pooled Survival − route.per_wilderness × Wilderness strength`, held between `route.cross_least` (0.6) and `route.cross_most` (1.3) (RTE-4). Wilderness strength is the party's members' ratings in the `wilderness` tag (`Fit.skill_of`) pooled the way field skills are (best plus half the rest, held at ±3). Ways cost every party the same.

### 7.2 The clerk's plan (MB11)

At dispatch the desk plans the route there and the route home on what the clerk's map shows: the survey's terrain and ways on charted and sketchy cells, and `route.blank_days` (1.5) for a blank cell, with no ways on it; no season and no party. The first plan is the shortest (RTE-2); home is the shortest way back. The clerk can lay either through waypoints (RTE-3): each leg is the shortest between its points. The form shows each route's days and the desk's guess at its danger, in words (MB12), from the terrain the survey shows (`route.estimate_by_terrain`) and the road notes and markers the desk has (MAP-8), never the true danger.

### 7.3 The party's own route and the argument (MB13)

A party plans on the same survey with its own costs (7.1), through no waypoints. A cautious party (mean Courage below `temperament.low`) pays `route.cautious_off_way` (1.25) more off the ways and on blank cells. Its route is weighed against the clerk's over the trip there and home, on the party's own reckoning: what it saves in days, and whether it is safer (the party is cautious and its route leaves the ways for fewer cells). When it saves `route.argue_days` (half a day) or more, or is safer, the member with the most Survival (the first named, on a tie) argues for it at the counter when the job is offered (RTE-5), in a line of their voice (`route_shorter` or `route_safer`). The clerk can take their route (`plan_route` with `theirs`), keep their own, or change the party.

### 7.4 Which route they take (MB14)

One draw on the party's own generator (`"route"`) at dispatch, when the party prefers its own route: it saves `route.prefer_days` (a quarter of a day) or more, or is safer. Routes that differ by less are the same route to a party, so most skilled parties have nothing to argue and nothing to draw. The party keeps to the clerk's route with `route.keep_base` (60) plus `route.keep_per_trust` for each point of mean trust in the clerk above the trust a stranger starts with, plus `route.keep_per_discipline` for each point of mean Discipline above the middle, less `route.keep_per_ambition` for Ambition the same way, less `route.keep_per_day_saved` for each day their own would save, held between `route.keep_least` (5) and `route.keep_most` (95) (RTE-6). A party whose route the clerk took takes it, with no draw. The party stores the plan shown (`route_out`, `route_back`, `route_days`, `route_theirs`, the clerk's record) and the route taken (`taken_out`, `taken_back`, `route_kept`, hidden) (RTE-7). The draw is the party's own, so the game's other draws are the same with routes on or off.

### 7.5 The map at dispatch

`MapView` draws the clerk's map on paper: blank cells bare, sketchy cells in faint wash, charted cells inked; terrain as hatching; ways as lines (a road solid, a path dashed, a trail dotted); crossings; places as small marks with their names, landmarks as triangles; the guild as a square; the quest's place ringed in red. It frames the known country, the routes and the place, so a job close by is drawn large. On the dispatch form, under "The way there and home", it shows the route there in ink and the route home dashed, with the days of each written beside them, and below the map each route's days and the desk's guess at its danger. A party's own route, when it argues, is drawn in pencil, with a button to take it. Clicking a cell adds a waypoint to the route there (with Shift, the route home), placed in the order the route passes; clicking a waypoint again takes it out. No computer-interface elements (MAP-9). The sim gives the form `route_view(quest_id, member_ids)`, which never carries terrain the survey does not show.

## 8. M3: navigation

### 8.1 The walk (NAV-1 to NAV-4)

`Navigation.walk(ctx) -> trip`, at dispatch, before the layers (CHG-4), on the party's generator `"nav"`. Out along the route taken: the Guide offers the next cell of the plan from the party's true position (when lost, the first step of the shortest way from where it really is to the site); the Walker takes it with the follow chance of NAV-3 (tuning `nav.*`), halved while lost; otherwise it drifts to a neighbour of where it really is, toward where it believes the site lies: the cell straight ahead or one to either side, the sides weighted more for a party with less Survival (`nav.drift_side_weight`), never back, never into a cell that cannot be crossed (MB20). A step takes the cell's crossing days in the season of that day, for this party (7.1), less `road.speed_per_athletics` per point of pooled Athletics (NAV-2, CHG-3).

### 8.2 Lost, the day's end, doubt (NAV-5 to NAV-7, DAY-1 to DAY-5, DBT)

The believed position moves along the plan; the true position moves where the party really steps. A way cell or a landmark (a place of kind landmark, crag, cairn, pass, bridge or ford, RGN-4) sets the believed position right at once (NAV-7). A day ends when the day's steps reach one day; a lost party then rolls to notice at its follow chance for the worst ground crossed that day, before halving; noticing costs `nav.bearings_days` and the Guide plans again from where it really is. Doubt adds up as DBT-2 has it (tuning `doubt.*`, MB27, MB28) and is weighed at each day's end against a limit raised by Courage, Ambition and Discipline (DBT-3); a heroic member on a job where lives hang ignores it. Past it, the party turns for home the next morning (DBT-4).

### 8.3 Arriving (ARR-1 to ARR-3)

When the believed position reaches the site, the party thinks it has arrived. Within `arrive.found_within_cells` (2) of the site, it finds it. Otherwise it realizes with `arrive.realize_base` plus points for pooled Perception, Survival and Lore, plus `arrive.per_note` for each thing the clerk learned of the place at the desk (MB31); realizing costs `nav.bearings_days` and the walk goes on. Not realizing, it finds nothing, comes home, and says so honestly: no lie marker (MB32).

### 8.4 Home

From the site, or from wherever it turned, the party walks home on the route home, or on the shortest way from where it is when it did not reach the site. Home is found when the true position reaches the guild. A walk that runs past `nav.most_days` turns, and one that cannot get home in `nav.most_days` more arrives anyway, so no trip runs forever (MB33).

### 8.5 The trip

`{"cells": [[x, y, day], ...], "out_days", "back_days", "reached": "site" | "wrong_place" | "turned_back", "wrong_cell", "lost_times", "noticed_times", "planned_out_days", "planned_back_days"}`, `day` the fraction of days from setting out. It is stored on the party, hidden (DAY-5).

### 8.6 The road from the trip (CHG-2, CHG-3, CHG-4)

With `nav.enabled`, `Roads.for_quest` builds the road from the trip: the danger out is the highest danger among the cells crossed on the way out, on the day each was crossed, and the same back; the tags are the terrain's (`region.terrain_tags`) where at least `region.tag_min_cells` off-way cells of it were crossed; the encounters come from the terrain crossed, weighted by cells (`region.terrain_encounters`); a road the campaign has raised raises the cells of its way. The travel layer's days are the days walked out, the road home's the days walked back, with the tiers' late days added; the fit's road terms count the days walked. A trip that turned back on doubt, or reached the wrong place, rolls the road out on the cells it crossed and never reaches the work; the main tier is "Turned back" or "Found nothing there", both counting as a retreat, with the debrief saying which.

### 8.7 Where the desk thinks they are, and searches

*Moved to M4, as built: it needs the map on the wall to show the place, and nothing in M3 reads it.*

The tracking book shows where the party should be on the clerk's route that day, by the nearest place the survey names (FIX-3, ROD-4). The party keeps the true cell where its trip went worst (the most dangerous cell of the layer whose harm was worst). A search sent after it looks along the clerk's route; when that cell is more than `search.off_route_cells` (3) from the route, the search finds no trace (ROD-5, MB34).

### 8.8 As built

- The season's change to the follow chance is added in points, as `region.seasons` gives them.
- Drift: ahead weighs 1, each side `nav.drift_side_weight` (0.5) less `nav.drift_side_per_survival` (0.1) for each point of pooled Survival, at least `nav.drift_side_least` (0.1). The clue itself is never a drift.
- A plan that runs into a cell nobody can cross on the true map (a blank lake, a pass closed in winter) is planned again around it; the party remembers the cell for the rest of the trip.
- Doubt: `farther_per_cell` 3 for each cell (octile) a step takes them further from the job, `closer_per_cell` 1 off for each nearer, `realize_jump` 8 times the number of times they have had to get their bearings, `per_day_over` 6 at each day's end past the days planned, `blank_cell` 1, `low_morale_step` 1 while mean morale is below `morale.low_at`; never below 0. The limit is `limit_base` 50 plus 0.5, 0.3 and 0.3 for each point of mean Courage, Ambition and Discipline above the middle.
- Realizing the wrong place: `arrive.realize_base` 40, plus 8 for each point of pooled Perception, 5 for Survival, 5 for Lore and 10 for each note the clerk wrote of the job (three at most), held between 5 and 95.
- The jobs of the tutorial week's own are not walked.
- A test can fix the trip as it fixes the layers' rolls (`layer_rolls["trip"]`).
- Played in the golden campaigns, about one trip in eighteen turns back on doubt and one in ninety finds the wrong place.

## 9. M4: the clerk's map

- **Where they should be, and searches (8.7).** Moved here from M3.
- **Survey filled in (MAP-6).** `MapNotes` keeps the survey state of every cell, starting from the file's. After a debrief, each cell the party crossed becomes charted and each cell beside it at least sketchy (MB40). A place becomes known when its cell is charted or sketchy, or when the clerk learns of it.
- **Pencil lines (MAP-7).** After a debrief the party's trip is drawn in pencil, kept by party id, with the planned route faint beside it.
- **The lie of the land (MAP-5).** A layer shading each cell by crossing days on the survey, with rivers, fords, bridges and passes marked.
- **The clerk's notes (MAP-3).** A note at a cell: a line in the clerk's hand, with its day.
- **Layers (MAP-4).** Terrain, ways, the lie of the land, the danger guess, plot markers (from `ClerkMap`), open quests' places, parties away at where they should be, pencil lines, the clerk's notes.
- **Where it is (MAP-9).** The map hangs on the wall behind the desk in the hall view; clicking it rolls it out on the desk, opened the way the files are. The dispatch form's map is the same drawing.

### 9.1 As built

- `MapNotes` (`sim/map_notes.gd`) keeps only what the map shows beyond the old survey, in `Simulation.map_notes` (saved, the clerk's): `survey` by cell index, and `trips`, the pencil lines.
- The cells crossed are those walked there and home. Each of the eight cells beside one is at least sketchy, even where the survey had it blank. Nothing is ever made less known.
- `RoutePlans.known` reads it, so the dispatch form's map and both routes go by it.
- Pencil lines: the last `map.pencil_most` (20) trips debriefed, each the cells walked and the route there planned. The form's map draws the walk in pencil and the plan faint and dashed. They are kept by trip, newest last, rather than by party id, since a party is heard once.
- Where they should be: the tracking book's "on the road out" and "on the way home" add "near <place>": the point of the route planned (there or home) at the fraction of the slip's days gone, and the place nearest it as the crow flies among those on cells the map shows. A place the clerk only heard of waits for M5's markers.
- Searches (8.7's second half): the cell where the trip went worst is worked out when a search is sent (`MapNotes.trouble_cell`), from the trip and the layers the party keeps, rather than stored. The worst layer is the one with the worst fate, then the most people harmed; where nobody was hurt it is the cell the party turned at. "More than three cells" counts steps, a diagonal one, to the nearest cell of the clerk's route there or home. A party already home is still found gone home. A search that finds no trace confirms no deaths and saves nobody (`Search.SEEN_NO_TRACE`, a rescue's result `no_trace`).
- The map (MAP-9): lying small on the desk top below the slip tray, the whole map as it now stands, and opened out big by a click on a sheet of its own (`ui/map/map_paper.gd`, paper kind `"map"`), the whole map 720 across with the layer boxes in a column beside it. (First built rolled in the drawer under the desk; David asked for it small on the desk, opening bigger.) Not on the wall behind the desk: the base view looks across the counter, so that wall is never seen. David can overrule.
- The layers (MAP-4), each with a box to tick: the ground, the ways, the lie of the land, the pencil lines, the jobs posted (board and desk), the parties away where they should be, and the plot's facts heard of (`ClerkMap`'s places). The danger guess as a layer, and markers by source and age, wait for M5's markers.
- The lie of the land (MAP-5): each cell the map shows, by its days to cross on the clerk's map (`Routes.cell_days` on `RoutePlans.costs`), in half-steps from open ground ("0") to three times it ("4"), drawn as a brown wash; off until ticked.
- The clerk's notes (MAP-3): a click on the opened map picks a cell, and a line under the boxes takes the note, one line of 60 letters at most, one to a cell, written over or rubbed out (`note_on_map`, free). Kept in `map_notes["notes"]` with the day.
- The danger guess (MAP-8) as a layer: each cell the map shows, by the rank its terrain suggests (`route.estimate_by_terrain`), as a red wash; off until ticked. Road notes stay in the dispatch form's words until M5's markers.
- The search's resolution moved from `Simulation` to `Search.resolve`, to make room for the note action under the size limit.

## 10. M5 to M9, in outline

*M5 as built:* road notes become markers (`MapNotes.hear_road`, `map_notes["markers"]`), one per road and words, with a report for each origin (`party:<id>`, `search:<id>`, `client:<quest id>`, `trader:<id>`; SRC-1, SRC-2). Levels: two official reports confirm (a debrief, the searchers, staff, a coworker: MRK-3), one reports, two other sources make it likely, one is hearsay; raised by hand one level at a time to confirmed at most, drawn in the clerk's own blue ink; struck and unstruck by hand (`mark_on_map`). A client's posted job is a confirmed marker at its place with the fee and the rank stamped (MRK-2), struck when the job is done; a job's rank is the danger guess at its place, at least. Things that move (`road_notes.json`'s `moving`: what followed a party home, by tag, and bandits after the loot) go where they were seen last, with the day, keeping the last three places seen before (MRK-7); a reported one raises the danger guess a rank over the terrain's. A marker heard of only by word of mouth goes where it is first seen. Old after `map.marker_old_days` (28), drawn faint; the map shows markers heard of within a week, four weeks or any time (MRK-8); the last `map.markers_most` (60) kept. A debrief's marker sits where the trip went worst, a client's or trader's at the middle of the road. The tracking book's Roads page goes with the map on (CHG-5), and so does its page of the plot's facts on the map, which the map draws with how sure, from whom and how long ago (MAP-10). Waiting: anyone on the staff or a coworker to hear from (M6's talk), a source that says which way a thing was heading, and marking the plot's markers by hand on the map.


- **M5 Markers from debriefs and reports.** `ClerkMap`'s markers widen from plot facts to sightings and road notes: each marker `{"x", "y", "text", "confidence", "origins", "first_day", "heard_day", "seen_day", "struck", "raised_by_hand", "heading"}`, kept by `MapNotes`. A debrief's road note becomes a Reported marker on the stretch it names; two independent reports confirm (MRK-1, SRC-1). The clerk can raise a level by hand, drawn in the clerk's own ink (MRK-4, MB50), and strike a marker (MRK-5). Markers fade with age (MRK-6), and the tracking book's Roads page goes (CHG-5).
- **M6 Markers from conversation.** Every sighting carries an origin id, copied when it passes in gossip (SRC-2). Map facts become conversation topics ("Anything on the north road?"), giving Hearsay and, from two origins, Likely.

*M6 as built:* a debrief writes what the party saw on each stretch of its road, out and home, as a `road_seen` event (`MapNotes.sightings`, `RoadNotes.stretches`): the road, the words a debrief would use for that stretch, the cell where that stretch went worst (`MapNotes.stretch_cell`), whether it moves, and the origin `party:<id>`. The survivors remember it as small news (juice 1); gossip passes the event itself, so the origin goes with it and nothing traces back (SRC-2). The stretch the debrief told counts as told the clerk. Whenever the clerk comes to hold a sighting as told (`Gossip.clerk_believes`: asked in the hall, or an exchange overheard), it is a report on the map (`MapNotes.heard_in_talk`) from the teller, source `talk`: hearsay, counted by origin (SRC-1), where it was seen and placed by the day it was seen (`seen_on`), ringed as hearsay's rough area (MRK-9); a member of staff who saw it would be `staff`, official (MRK-3). An origin counted from hearsay that later reports officially counts as the report. The hall chat asks "Anything on the roads?" and "Anything on {road}?" for each road (`roads`, `road:<id>`, under a Roads heading), answered from the newest sighting they remember and have not told the clerk, with rumour lines in draft; `roads.nothing` otherwise. Waiting: townspeople's own sightings (M8), and staff and coworkers who see things themselves.
- **M7 On the road.** Whatever the true map holds near the trip on the day it is passed can be noticed (ROD-1, ROD-2, FIX-2), from closeness, size and the party's Survival, Perception, Wilderness and Stealth. The debrief hints ("we saw something on the way home") and asking gives the detail and the marker (ROD-3).
*M7 as built:* the trip is looked over at the debrief (`RoadSights.look`), cell by cell against the true map as it stood on the day each cell was crossed, which the true map's own days make possible without a daily step (FIX-2). What is on the true map until M8 is the plot's open causes at their region places (`RoadSights.things`), each the size its rank gives. A thing within `notice.within_cells` of the trip on a day it was there, not at the job itself, is noticed on one roll of the party's own, from the trip's nearest pass: `notice.base`, plus its size, less each cell off, plus the party's pooled Survival, Perception and Stealth and its Wilderness (ROD-2). The survivor with the best Perception saw it, clearly at `notice.clear_at` (the words of its tag, the marker at the thing) or vaguely ("something not right", the marker where they passed). In the debrief they hint at it after the party's voices if they tell true and are not reserved, otherwise after "How was the road?"; the clerk then asks what it was, and the answer puts a debrief's report on the map (`MapNotes.hear_sight`, about `sight:<thing id>`), which a second party confirms and which raises the danger guess a rank (ROD-3). Waiting: sightings passing in gossip, and things that move (M8).
- **M8 Seeding the world.** Causes sit on the true map with a reporting mode, stages, a size and a path; unnoticed causes grow (SEE-6) or end (SEE-7); a pacing rule keeps more work than the quota needs (SEE-9). The plot runner places its beats on the map (SEE-8). The wrong place can then hold something else (ARR-3).

*M8 as built:* a regular job drawn from the pool puts its cause on the true map (`Seeding.plant`, kept in `Simulation.seeded`) at the job's place, or its town place (SEE-2), and does not walk in at once. Its reporting mode is the quest's own `reporting`, else `walks_in` in town, else by the kind of its place (`seed.mode_by_kind`: the peopled kinds `either`), else `noticed` (SEE-3, SEE-4). Walks in after `seed.walk_in_days`; either after `seed.either_days` or the day after it is noticed; noticed only the day after it is noticed. A party's sighting told in a debrief notices it (M7's sightings, now of these causes too), and so does someone passing: within `seed.passing_cells` of a way, `seed.passing_base` plus `seed.passing_per_size` for each step of its size, percent a day. Unnoticed, it grows a rank after `seed.grow_days` and its job comes in that much harder (SEE-6); one that must be noticed strikes on its own after `seed.strike_days`; `seed.end_percent` of those end first (SEE-7). Its stages: starting, growing, struck (its client walked in; ends when the job is done with), ended. One with a moving tag at a peopled place comes from `seed.move_cells` away to arrive the day its client walks in (SEE-5), so a marker of it moves. The pacing rule tops the desk, tray and board up to `seed.work_least` jobs each morning, and every draw from the pool leans toward plot areas and low work in town (SEE-9). The walk's state carries the troubles on the true map, the plot's jobs in play at their places among them (SEE-8), and a trip's cell near them is the more dangerous (REG-5, `Seeding.danger_near`). A party at the wrong place finds the trouble nearest where it stopped (ARR-3, `Seeding.found`): "Found something else", told unasked, and it notices it. Waiting: townspeople's own sightings in the hall, seasonal weighting (SEA-3), and causes of their own design, since a cause is its job's.
- **M9 Custom missions.** Investigate and resolve, built on the request of the guild's own; then scout, patrol and escort (CUS-1 to CUS-8).

*M9 as built:* with `mission.enabled` and the clerk's map, the request of the guild's own (`Causes`) offers each marker on the clerk's map not struck and not a client's job, as `marker:<id>`, named by its words and the nearest place the map shows (CUS-1, `Missions.rows`); the request goes to that place. "Go and look" is scouting (CUS-2): rank F, keeping clear. "Deal with it" is investigate and resolve: the nearest seeded cause within `mission.search_cells` of the place on the day a party should get there (`Missions.trouble_at`), kept on the request, sets its true rank and its tags are hidden hazards, so the clerk cannot know it (CUS-4) and the quest is built the same on a load (`Missions.shape`). Back, at the first debrief with someone home (`Missions.settle`): looked or failed confirms the marker (`MapNotes.mission_back`, a source as sure as a posting) and notices the cause; done confirms and strikes it and ends the cause (`Seeding.resolve`), and a peopled place (`mission.thanks_kinds`) sends thanks after `mission.thanks_days`, paying `mission.pays_by_rank` at `mission.pays_percent` (CUS-6, `Missions.morning`, in the day's log); nothing or gone strikes it (CUS-5). Every request counts toward the quota whatever comes of it (CUS-7), its loot goes at its appraised value with the price final (CUS-3, `Missions.appraised`, the debrief's `talk_worth`), and a member sent into danger `mission.beyond_ranks` above their file goes in the inquiry record (CUS-8). Patrol (CUS-2): with missions on, a road the desk has heard of is a row, `road:<id>`, with "Patrol it" among the kinds; the party walks it as far as the place within `mission.patrol_cells` farthest from the guild, short of an exit (`Missions.along`), and meets every seeded cause within those cells of it (`Missions.troubles_along`), the worst setting its rank. At a success those end and their markers are struck, and whatever raised the road's danger is held off for `mission.patrol_days` (`Missions.calm`, two `RoadNotes.raise` entries); beaten, they are noticed. Waiting: escort (section 12).

### 10.1 M10: the map redrawn, as built

Draft 3 of the requirements (section 19, CHT-1 to CHT-9; MAP-6, MAP-10 to MAP-12; MRK-1's looks and MRK-10) as one stage, built after the desk redesign. It replaces what section 9 says of the survey and of how the map is drawn.

- **Charted from the start (CHT-1 to CHT-8).** `Region` no longer reads the file's survey rows, and the survey states, `Region.survey`, `RoutePlans.known` and `MapNotes`' `survey` are gone. The dispatch form's map, both routes, the party's own way and the walk plan on the whole map, and every place and every way is shown from day one (CHT-1, CHT-2, CHT-3); the tracking book's "near Westcombe" names the nearest of any place. A debrief no longer charts cells: it draws the trip in pencil and strikes the jobs done (CHT-1); what a party learns on the road stays in its markers. `route.blank_days` and `doubt.blank_cell` are gone, `nav.follow_by_chart` is one number, `nav.follow_by_map` (10), the old charted cell's, added for every cell, and any landmark sets a lost party right (CHT-4). The danger guess, the lie of the land, the jobs posted and the parties away are drawn on every cell (CHT-5). An old save's `survey` is kept and never read (CHT-6). The golden campaigns were recorded again (CHT-7). The balance tool's `docs/balance/m10-charted.md` (`--rules today,map,nav --runs 25 --kit best --cohesion 0 --seed 1`) against M3's `m3-nav.md`: a fair party walking its trip completes 84.7% against 83.4%, turns back on the road 3.6% against 5.2% and is away 5.5 days against 5.8; every target met. With every cell charted, a timid party argues for its own way at other places than before: at Wendle among others, and no longer at Coldwater.
- **The map's view (MAP-11).** `RoutePlans.map_view` adds `town`, the home town's name (Thornwick, drawn on the guild's cell), and `areas`, each area's name, kind and the middle of its cells, never its danger or a writer's note.
- **Drawn as a regular map (MAP-11, MAP-12).** `ui/map/map_drawing.gd` (`MapDrawing`) draws under the marks, the same at every size: soft washes of each terrain's colour that blend with no cell edges, made once a map as a texture of a pixel a cell and scaled up smoothly; fields, reeds and grass in small strokes; trees, dark pines, hills, peaks and broken walls drawn from the back of the map to the front; lakes with a shore and rivers that wind; roads smooth, paths dashed and trails dotted, with bridges and fords; a small picture for each kind of place and the town drawn on the guild's cell; names in the book's serif beside the pictures, larger for larger places, kept clear of each other and of the marks and routes over them; areas lettered across in spaced capitals; a double border, and on maps of 400 pixels or more a compass rose and a scale of two days on foot. Less is drawn the smaller the map: below 6 pixels a cell (the desk's small map, about 2.3) only villages and towns as plain pictures and no names; at 6 the larger places named, at 9 more and the areas, at 14 all. The desk's small map has no frame.
- **The marks (MRK-1, MRK-10).** `ui/map/map_marks.gd` (`MapMarks`): each mark on a small halo of paper. Hearsay a hollow pencil ring with a dashed ring round its area; likely a pencil dot and reported an ink dot, each with a soft wash over an area; confirmed an ink dot in a stamped square set 8 degrees askew. Raised by hand in the clerk's blue ink; struck with a slanted line, and faded; old marks faded more and drawn under. Seen moving: a dotted trail through the earlier sightings, a small ring at each and an arrow to the latest. A job posted is a bold X, a party away a small blue flag on a staff, the clerk's note a scrap of paper in blue ink, and the pencil lines graphite, the walk a little aside from the faint dashed plan. On the desk's small map the marks are at 0.55 of their size. The plot's facts are drawn as any other marker, with no red (MAP-10, CHT-9).
- **The key (MRK-10).** "The marks", on the map paper, a line for each kind of mark drawn small with its words. It stands beside the layer boxes rather than under them: under them it would push the note line onto a second page.
- **Tests.** `test_route_plans.gd` (the desk plans on the map charted from the start; the map view's town and areas), `test_map_notes.gd` (a trip changes no ground), `test_navigation.gd` (`follow_chance` with the map), `test_region.gd`, and `test_map_view.gd` (the opened map names the town, its places and its areas; the desk's map names nothing and draws its marks small; the key has a line for each kind of mark; the sheet is one page; the plot's facts are drawn like any other).


## 11. Tuning

`region.enabled` (M1), `route.enabled` (M2), `nav.enabled` (M3), `map.enabled` (M4), each off in the tests' fixed tuning. The rest as sections 6 to 9 give them. `region.*`: `terrain_days`, `way_days`, `seasons`, `terrain_tags`, `terrain_encounters`, `tag_min_cells`. `route.*`: `per_survival` 0.05, `per_wilderness` 0.03, `cross_least` 0.6, `cross_most` 1.3, `cautious_off_way` 1.25, `argue_days` 0.5, `prefer_days` 0.25, `keep_base` 60, `keep_per_trust` 0.5, `keep_per_discipline` 0.4, `keep_per_ambition` 0.4, `keep_per_day_saved` 10, `keep_least` 5, `keep_most` 95, `estimate_by_terrain`. `nav.*`: `follow_by_terrain` and `follow_by_way` as NAV-3, `follow_by_map` 10 (M10; it was `follow_by_chart`, by survey state), `follow_per_survival` 8, `follow_per_wilderness` 4, `follow_per_perception` 3, `follow_per_wisdom` 2, `follow_min` 30, `follow_max` 98, `lost_follow_factor` 0.5, `bearings_days` 0.25, `drift_side_weight` 0.5, `drift_side_per_survival` 0.1, `drift_side_least` 0.1, `most_days` 30, `tiers`. `arrive.*` and `doubt.*` as section 8.8. `region.terrain_tags`, `region.terrain_encounters` and `region.tag_min_cells` (4) for the road from the trip. `map.*`: `pencil_most` 20, `markers_most` 60, `marker_old_days` 28. `search.off_route_cells` 3. `notice.*` (M7, `notice.enabled` off in the tests' fixed tuning): `within_cells` 3, `base` 25, `per_size` 10, `per_cell_off` 15, `per_survival` 4, `per_perception` 6, `per_wilderness` 3, `per_stealth` 3, `least` 2, `most` 90, `clear_at` 1, `size_by_rank` F and E 1, D 2, C 3, B 4, A and S 5. `seed.*` (M8, `seed.enabled` off in the tests' fixed tuning): `mode_by_kind` (every peopled kind `either`), `walk_in_days` 0 to 1, `either_days` 2 to 5, `strike_days` 8 to 16, `grow_days` 6, `end_percent` 20, `moving_tags` (beasts, undead, heavy_combat, flying), `move_cells` 6, `passing_cells` 2, `passing_base` 3, `passing_per_size` 3, `work_least` 3, `plot_area_cells` 6, `plot_area_weight` 200, `town_low_rank` E, `town_low_weight` 200, `danger_cells` 2, `danger_less` 1, `keep_days` 30; `nav.tiers`' `found_other`. `mission.*` (M9, `mission.enabled` off in the tests' fixed tuning): `search_cells` 3, `beyond_ranks` 2, `thanks_days` 3, `thanks_kinds` (village, hamlet, farm, abbey, mine, manor, fort, town), `pays_percent` 50, `pays_by_rank` F 20, E 40, D 80, C 160, B 320, A 640, S 1280, `patrol_cells` 2, `patrol_days` 14.

## 12. Stand-ins

- **Until M3**, and with `nav.enabled` off, a trip's danger and tags come from the quest's road record, and its days from the slip's distance.
- **Staff and coworkers** are official sources (MRK-3), but nothing official is heard from either: no member of staff walks the roads, so M6's talk counts what a member of staff passes on as hearsay, and coworkers are still to be designed.
- **Townspeople's sightings.** The sightings that travel by talk are the parties' own: townspeople see nothing on the roads to talk of. Since M8 someone passing can notice a seeded cause, as a chance of the world's, and its client walks in, but nobody in the hall talks of it.
- **The map lies on the desk top**, not on the wall behind the desk (MAP-9), since the base view never shows that wall.
- **Until M8**, and with `seed.enabled` off, nothing but plot causes is on the true map: a wrong place finds nothing, and what a party can notice off its road (M7) is a plot's cause left open at a place of the region.
- **Waypoints are clicked**, not dragged (RTE-3's proposal), until play shows dragging is needed.
- **Escort** (CUS-2) waits. Nothing travels the roads that a party could walk beside, so there is nobody to escort.
- **A mission needs the plots running**, as any request of the guild's own does: the form is the plot world's.

## 13. Decisions this brief takes

- **MB1.** `Region` reads the whole map once and drops writers' notes as it reads. `PlotContent.region_map()` reads through it.
- **MB2.** Crossing costs as section 6.2: terrain in multiples of open ground, ways quicker (road 0.8), a river waded at 3 away from a crossing, a lake never crossed, diagonals 1.414; the destination always reachable.
- **MB3.** The campaign starts in spring (months 1 to 3), as the clerk's window already shows; section 15.1's seasons are taken as proposed.
- **MB4.** Quests name `region_place`, or a town `place` for a job in town, placed as section 6.5's table.
- **MB5.** With the map on, a job at a town place has no travel (REG-8).
- **MB6.** A placed quest's distance is the shortest way from the guild in summer for no party in particular, rounded half up, at least 1; the file's number stays as the distance with the map off. Plot slips, requests and recon take theirs from their region place the same way; one with no region place keeps the distance written, even at a town place.
- **MB7.** A cell's danger is its area's rank (F outside any area) plus the season's steps.
- **MB8.** The map is checked as `region-map.md` asks, and every data road is a way on it.
- **MB10 to MB14.** Routes as section 7.
- **MB20, MB27, MB28, MB30 to MB34.** Navigation as section 8: drift ahead or aside, never back; doubt's points as DBT-2 with numbers set against the balance tool; hurts on the way do not add doubt in version 1; near is two cells; the clerk's notes on the place help a party know it; a wrong place finds nothing until M8, and then whatever the true map holds there; no walk runs forever; a search looks along the clerk's route.
- **MB40.** A debriefed trip charts the cells crossed and sketches those beside them.
- **MB50.** Hand-raised levels in the clerk's own ink.

## 14. Done when

Each stage: its tests and the tests it touches pass, its switch is on in `data/tuning.json` and in `Golden.SETTINGS` with the golden masters recorded again, the balance tool's report is run at M1 and M3 (ORD-2), and the README and content pages say what it built.
