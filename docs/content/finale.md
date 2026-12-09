# A finale

The night a plot comes to a head: the villain's forces strike places in town, in waves, and what the town is left with afterwards (stage P7). A plot's finale is set when every track is full.

**Where it goes:** `data/plots/<plot id>/finale.json`, one per plot (see [plot.md](plot.md)).

## Blank record

```json
{
  "format": 1,
  "plot": "",
  "parts": [],
  "waves": [],
  "helpers": [],
  "results": [],
  "draft": true,
  "writer": {}
}
```

A part, a wave and a result:

```json
{"id": "", "name": "", "track": "", "wave": "", "place": "", "rank": "D", "tags": [], "hazards": [], "revealed_by": [], "removed_by": [], "weakened_by": [], "by_route": {}, "results": {"won": "", "costly": "", "lost": "", "disaster": ""}}
{"id": "", "name": "", "text": ""}
{"id": "", "name": "", "max_places_lost": 0, "text": "", "flags": [], "awareness": 0}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `format` | yes | `1` |
| `plot` | yes | The folder's plot id |
| `parts` | yes | What strikes, at least one. Each comes from a `track` of this plot, in a `wave` of this finale, at a `place` in town (a district or building of the home town, not the country round it), with a `rank`, `tags` and `hazards` (`[{"tag", "revealed_by": a fact}]`). `revealed_by` facts put it on the strike slip; `removed_by` flags take it out; `weakened_by` flags take a rank off; `by_route` changes it by the route its track used (`{route: {"rank_shift", "add_tags", "remove_tags"}}`, routes of its own track). `results` has the text for each way it can go, each a [line](beat.md#lines-and-their-variants) |
| `waves` | yes | In order, at least one |
| `helpers` | yes | Who may help on the night; waits for the waves (stage P7). `[]` for now |
| `results` | yes | In order, best first: the first whose `max_places_lost` is not below the places lost is the night's result. The last must cover every place the finale can take. Each has its `text` (a line), sets its `flags`, and adds `awareness` (-100 to 100) |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes |

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), for example:

- `Plot barrow_rising, finale, part graveyard_host: the place country_round is not in the town; finale parts strike places in town.`
- `Plot barrow_rising, finale, part graveyard_host: by_route names old_bones, which is not a route of its track, risen_dead.`
- `Plot barrow_rising, finale: the last result, town_broken, allows 1 place lost, but the finale can take 2; the last result must cover them all.`
