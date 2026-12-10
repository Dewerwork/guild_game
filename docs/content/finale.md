# A finale

The night a plot comes to a head: the villain's forces strike places in town, in waves, and what the town is left with afterwards (stage P7, built). A plot's finale is set when every track is full.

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

A helper, and an entry line:

```json
{"id": "", "name": "", "requires": [], "suits": [], "once": false, "worse_without": []}
{"speaker": "master", "text": ""}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `format` | yes | `1` |
| `plot` | yes | The folder's plot id |
| `parts` | yes | What strikes, at least one. Each comes from a `track` of this plot, in a `wave` of this finale, at a `place` in town (a district or building of the home town, not the country round it), with a `rank`, `tags` and `hazards` (`[{"tag", "revealed_by": a fact}]`). `revealed_by` facts show it in full on the watch's list; `removed_by` flags take it out; each `weakened_by` flag set moves its defence a step better; `by_route` changes it by the route that fed its track most (`{route: {"rank_shift", "add_tags", "remove_tags"}}`, routes of its own track). `results` has the text for each way it can go, each a [line](beat.md#lines-and-their-variants), said by the runner. A part may also give `defence` (`won`, `costly`, `lost` or `disaster`: how it ends if nobody is sent; `lost` when left out), `worse_by` (flags that each move the defence a step worse) and `unknown` (how the watch's list shows it while the clerk knows none of its facts; its wave's `text` when left out) |
| `waves` | yes | In order, at least one. Each has a `name` (said as the wave begins), a `text` (the watch's list's line for its parts the clerk doesn't know) and may have a `hall` line, said when it is over |
| `helpers` | yes | Who may help on the night, or `[]`. Each can be put at one part a wave, while its `requires` flags are set: at a part it `suits` (any part when `[]`) it moves the result a step better, or a step worse when one of its `worse_without` flags is not set. One that is `once` goes home after its first wave |
| `results` | yes | In order, best first: the first whose `max_places_lost` is not below the places lost is the night's result. The last must cover every place the finale can take. Each has its `text` (a line, said at dawn), sets its `flags`, adds `awareness` (-100 to 100), and may set agents' statuses (`agent_status`, as a band's). The hunt's results only may carry an `ending`: `caught`, `killed` or `escaped` (the villain's story; see [villain.md](villain.md#the-hunt)); left out, the villain escapes |
| `master`, `sergeant`, `runner` | no | Who brings the night and who reports it, by name ("The guild master", "The sergeant" and "A runner from the watch" when left out) |
| `figure` | no | The guild master's figure at the counter |
| `entry` | no | The guild master's scenes: `forewarned` (at the first candle, when the clerk knew a warning fact) and `surprise` (at dusk, with the bell), each a list of lines by `master`, `sergeant` or `narration`. Drafts are said when left out |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes |

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), for example:

- `Plot barrow_rising, finale, part graveyard_host: the place country_round is not in the town; finale parts strike places in town.`
- `Plot barrow_rising, finale, part graveyard_host: by_route names old_bones, which is not a route of its track, risen_dead.`
- `Plot barrow_rising, finale: the last result, town_broken, allows 1 place lost, but the finale can take 2; the last result must cover them all.`
- `Plot barrow_rising, finale, helper reserve: suits the_bridge, which is not a part of this finale.`
- `The finale's night: ...`: a name or line with `{braces}` the talk would try to fill (S40).

## How it plays

- **Composed** the morning the finale is set: each part's rank and tags follow the route that gave its track the most (`by_route`), and a track that stands a full half of its threshold over it (`plots.overflow_step_percent`) makes its parts a rank harder for each such step.
- **The guild master brings it.** When the clerk knew a warning fact that morning, he is at the counter at the first candle of the night's day with the forewarned scene. Either way, ending that day brings him and the night instead: the forewarned return, or the surprise scene with the bell.
- **The watch's list** shows each part that comes: in full when the clerk knows any of its `revealed_by` facts, otherwise by its `unknown` line or its wave's `text`.
- **Each wave**, the clerk may send one party to each part (up to `plots.finale_party_most`, from everyone in town free to go) and put the helpers, then waits for word. A party fights the part as a job with no road: triumph moves its result two steps better, a clean success one, a costly success none, a retreat, bad failure, disaster or wipe-out one worse. A party that didn't meet disaster or a wipe-out comes back to the desk and can be sent again; the badly hurt and the dead drop out.
- **A part lost or a disaster takes its place** when its wave ends; the townsfolk who live there may be hurt or killed.
- **Dawn**: the result by the places lost, said with the names of the town's dead and hurt. Deaths on the night are the guild master's order, and the month review doesn't count them.
- A night not played to the end is played out at the day's end with nobody more sent.

