# The region map

The land round Thornwick: a grid of 64 by 64 cells, a quarter of a day's travel each on open ground, with the guild near the middle. One file holds all of it: terrain, the old survey, named areas, places, ways and river crossings. It is made and edited in the Region Map Maker (https://claude.ai/artifact/6eabtKmeJykXHFz3h6Um7t), not by hand.

**Where it goes:** `data/region/map.json`, one file.

**Who reads it.** `Region` (`sim/region.gd`) reads it once and checks it, from stage M1 of the regional map (`docs/design/regional-map-build-brief.md`). With `region.enabled`, a quest placed on it (`region_place`) takes its distance from the shortest way there (`Routes`, `sim/routes.gd`). With `route.enabled` (stage M2), the dispatch form draws the map as the survey shows it and plans routes on it (`RoutePlans`, `sim/route_plans.gd`): the clerk's map shows only charted and sketchy cells' terrain, ways and places, so what the survey says of a cell is what the player sees, and a blank cell shows nothing. With `nav.enabled` (stage M3), each party walks the true map cell by cell (`Navigation`, `sim/navigation.gd`): the terrain, ways and crossings it really crosses set how long it takes and how often it goes astray, a way or a landmark sets a lost party right, and the areas' danger and the terrain crossed make its road. Getting the survey wrong is then something a party can suffer for. With `map.enabled` (stage M4), what a party walked fills in the clerk's map after its debrief (`MapNotes`, `sim/map_notes.gd`): the cells it crossed become charted and those beside them sketchy, so a blank cell's terrain, ways and places show once someone has been there, and the old survey's word is no longer the last one. The clerk takes the map out of the drawer to read it whole, with its layers, and writes their own notes on it; a search sent after a party looks along the route the clerk planned, so a party that strayed far from it may leave no trace. Until stage M3, the eight roads in `data/roads/` still give a trip its danger and tags; each is a way on the map.

**To change it:** edit the map in the Region Map Maker and save it there, then copy the saved `map.json` over this file and commit it. Do not edit the file here by hand: the tool would not see the change, and the next copy would lose it.

## Shape

```json
{
  "format": "guild-region-map",
  "version": 2,
  "size": 64,
  "cell_days": 0.25,
  "seed": "thornwick",
  "highlands": "none",
  "main_river": false,
  "params": {},
  "guild": {"x": 32, "y": 32},
  "terrain_keys": {"p": "plains", "a": "farmland", "f": "forest", "d": "deep_forest", "h": "hills", "m": "mountains", "s": "marsh", "r": "river", "l": "lake", "u": "ruins"},
  "rows": ["64 letters", "... 64 rows"],
  "edited_rows": ["64 of 0 or 1", "..."],
  "survey_keys": {"c": "charted", "s": "sketchy", "b": "blank"},
  "survey_rows": ["64 of c, s or b", "..."],
  "areas": [{"id": "", "name": "", "kind": "", "danger": "F", "notes": "", "survey_text": "", "key": "0"}],
  "area_rows": ["64 of an area key or .", "..."],
  "places": [{"id": "", "name": "", "kind": "", "x": 0, "y": 0, "notes": "", "survey_text": "", "tags": []}],
  "ways": [{"id": "", "name": "", "kind": "road", "about": "", "cells": [[0, 0], [1, 1]]}],
  "crossings": [{"x": 0, "y": 0, "kind": "bridge", "ways": [""]}]
}
```

## Fields

**Cells.** A cell is written `[x, y]` or `x`, `y`. Row 0 is the north edge; each row is read west to east. `rows`, `edited_rows`, `survey_rows` and `area_rows` each hold 64 strings of 64 characters.

| Field | What it is |
| --- | --- |
| `format`, `version` | `guild-region-map`, 2 |
| `size`, `cell_days` | 64, and 0.25 days a cell on open ground |
| `seed`, `highlands`, `main_river`, `params` | How the tool last generated the land. The game does not need them |
| `guild` | The guild's cell. Thornwick is this cell; its own places are in `data/places/` |
| `terrain_keys`, `rows` | Each cell's terrain, one letter per cell |
| `edited_rows` | `1` where the land was painted by hand rather than generated. The game does not need it |
| `survey_keys`, `survey_rows` | What the guild's old survey map shows on day one: charted, sketchy or blank (MAP-6) |
| `area_rows` | Which area each cell belongs to: an area's `key`, or `.` for none |

**Areas** are named stretches of country: a wood, a moor, a fen.

| Field | What it is |
| --- | --- |
| `id` | Made from the name |
| `name` | As people say it, with "the" where it belongs: "the Thornwood" |
| `kind` | `wood`, `forest`, `moor`, `fen`, `marsh`, `hills`, `mountains`, `vale`, `downs`, `coast`, `lake`, `river`, `march`, `farmland` or `other` |
| `danger` | `F` to `S`: the base danger of its cells, before quests and plots add to it (REG-5) |
| `notes` | Notes for writers. **Never shown to the player** |
| `survey_text` | What the old survey says. Shown on the clerk's map |
| `key` | The character that marks its cells in `area_rows` |

**Places** sit on one cell each.

| Field | What it is |
| --- | --- |
| `id` | Made from the name |
| `name` | As people say it |
| `kind` | Settlements: `town`, `village`, `hamlet`, `farm`, `manor`. Sites: `mine`, `tomb`, `abbey`, `chapel`, `shrine`, `tower`, `fort`, `ruin`, `cave`, `camp`, `cove`. Landmarks: `landmark`, `crag`, `cairn`, `pass`, `bridge`, `ford`. And `exit`, a way out of the region, on the map's edge |
| `x`, `y` | Its cell |
| `notes` | Notes for writers: the truth about it, quest hooks, secrets. **Never shown to the player** |
| `survey_text` | What the old survey says: a short, plain line with no secrets and nothing that could go out of date. Shown on the clerk's map from the start if its cell is charted or sketchy, otherwise once the clerk learns of it |
| `tags` | Free words. Not read |

**Ways** are roads, paths and trails.

| Field | What it is |
| --- | --- |
| `id`, `name` | As for places |
| `kind` | `road`, `path` or `trail` |
| `about` | Notes for writers. **Never shown to the player** |
| `cells` | The cells it runs through, in order. Steps may be diagonal |

**Crossings** are where a way crosses a river cell: `kind` is `bridge` or `ford`, and `ways` lists the ids of the ways that cross there.

## What the loader does (stage M1)

`Region.map()` keeps each cell's terrain, survey state, area, quickest way and crossing, and each place, way and area, and drops the writers' notes as it reads, so nothing can show them. What it finds wrong it reports through `GameData.validate()`.

- `notes` and `about` are writers' notes, like the hidden facts on a sheet: no view may show them (the scramble test).
- `survey_text` is the only text the clerk's map shows for a place or area.
- Ids are made from names by the tool. Quests will name places by id, so renaming a place in the tool changes its id: check the quests that name it.
- What the checks name: a row that is not `size` long or uses a letter its keys do not name; a place or way cell off the grid; a `key` in `area_rows` no area has; an id used twice; an unknown kind of place, way, area or crossing, or a danger that is not a rank letter; a way whose cells jump; a crossing that is not a river cell on the ways it names; an `exit` off the edge; the guild's cell on water. Then a road in `data/roads/` that is not a way on the map, and a quest's `region_place` that is not a place on it.
- How long a cell takes to cross, and how the seasons change it, is tuning (`region.terrain_days`, `region.way_days`, `region.seasons`), not the map's.

The places, ways and areas as they stand, with the reasons behind them, are listed in `docs/design/region-gazetteer.md`.
