# The region map

The land round Thornwick: a grid of 64 by 64 cells, a quarter of a day's travel each on open ground, with the guild near the middle. One file holds all of it: terrain, the old survey, named areas, places, ways and river crossings. It is made and edited in the Region Map Maker (https://claude.ai/artifact/6eabtKmeJykXHFz3h6Um7t), not by hand.

**Where it goes:** `data/region/map.json`, one file.

**Nothing loads it yet.** It waits for stage M1 of the regional map (`docs/design/regional-map-requirements.md`, section 16). Until then the eight roads in `data/roads/` stand in for it.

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
| `tags` | Free words. Not read yet |

**Ways** are roads, paths and trails.

| Field | What it is |
| --- | --- |
| `id`, `name` | As for places |
| `kind` | `road`, `path` or `trail` |
| `about` | Notes for writers. **Never shown to the player** |
| `cells` | The cells it runs through, in order. Steps may be diagonal |

**Crossings** are where a way crosses a river cell: `kind` is `bridge` or `ford`, and `ways` lists the ids of the ways that cross there.

## Rules for the loader (stage M1)

- `notes` and `about` are writers' notes, like the hidden facts on a sheet: no view may show them (the scramble test).
- `survey_text` is the only text the clerk's map shows for a place or area.
- Ids are made from names by the tool. Quests will name places by id, so renaming a place in the tool changes its id: check the quests that name it.
- What the validator should check: every row is 64 long and uses known letters; every place and way cell is on the grid; every `key` in `area_rows` belongs to an area; ids are unique; each way's cells run step by step with no gaps; every crossing is a river cell on the ways it names; every `exit` is on the edge.

The places, ways and areas as they stand, with the reasons behind them, are listed in `docs/design/region-gazetteer.md`.
