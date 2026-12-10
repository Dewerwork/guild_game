# A ripple

A small sign of the villain's work that turns up in the ordinary job: a line in a debrief, a question a client can answer, a find in the loot, gossip in the hall, a notice in the morning (stage P5, built: `docs/design/plot-p5-build-brief.md`). Ripples are how a plot's facts reach the clerk when nobody posts a job about them.

**Where it goes:** `data/plots/<plot id>/ripples/<id>.json`, one ripple per file (see [plot.md](plot.md)).

## Blank record

```json
{
  "format": 1,
  "id": "",
  "route": "",
  "progress": [0, 100],
  "requires": [],
  "excludes": [],
  "weight": 1,
  "max_times": 1,
  "cooldown_days": 7,
  "attach": {"to": "hall", "tags": [], "place": "", "road": "", "client": ""},
  "fact": "",
  "track_nudge": {},
  "surfaces": {"gossip": {"faint": "", "clear": "", "plain": ""}},
  "draft": true,
  "writer": {}
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `format` | yes | `1` |
| `id` | yes | The file's name without `.json` |
| `route` | yes | The route it belongs to: it can surface only while its track is using that route |
| `progress` | yes | `[from, to]`: the plot's progress, 0 to 100, in which it can surface |
| `requires`, `excludes` | yes | World flags |
| `weight`, `max_times`, `cooldown_days` | yes | How likely it is against the others (from 1), how often it may surface, and the days between |
| `attach.to` | yes | `quest` (with any of `tags`, `place`, `road`, `client` to match the quest), `hall` or `morning` |
| `fact` | yes | The fact it carries, this plot's or the villain's |
| `track_nudge` | yes | `{track id: change}` when it is placed (RIP-7): on its own route when that is the track's, else on the track's route in use. A clock is never nudged |
| `surfaces` | yes | One or more of `debrief_line`, `interview_question` and `loot` (each needs `attach.to` `quest`), `gossip` (needs `hall`) and `notice` (needs `morning`), each with all three clarities: `faint`, `clear` and `plain`, none empty, each in its surface's shape (below) |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes |

## The surfaces

Each clarity is written in its surface's shape:

| Surface | Each clarity | How it shows |
| --- | --- | --- |
| `debrief_line` | words | Said unasked by the party's lead at the job's debrief, when they reached the job |
| `interview_question` | `{"topic", "prompt", "answer"}`, as a slip's question | On the client's sheet, under "About the job": the sheet prints the `prompt`, the clerk asks `topic`, the client says `answer`. It costs 1 and is never a lie |
| `loot` | words (the find's name), or `{"name", "value"}` | Evidence brought to the desk's stores; appraising it teaches the fact |
| `gossip` | words, or `{"who", "text"}` | A stranger's line at the counter end of the hall, from the next morning. With no `who`, one of the shared ones ("Two drovers by the door, talking low.") |
| `notice` | words, or `{"title", "text"}` | A paper in the next morning's notices, headed by its title or "Posted in town" |

## How it plays

- Each week's end, the plot counts its **active** ripples: on their track's route in use, within their `progress`, their flags holding, surfaced fewer than `max_times` (0 for no limit), at least `cooldown_days` since they last surfaced, and not already waiting for a job. The stage's `ripple_cap` says how many are placed, chosen by `weight`.
- **Pressure:** the more active against the cap, the clearer they come. Up to the cap they are `faint`, up to twice the cap `clear`, beyond that `plain`. A plot the clerk is losing gets louder.
- A **quest** ripple waits a week for the next ordinary job to come to the intake that matches its `attach` (any of its `tags`, and its `place`, `road` and `client` where given), and surfaces on that job, every way it is written. If none comes, it lapses and can be placed again later.
- What it teaches is as sure as its clarity: faint is hearsay, clear likely, plain reported.

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), for example:

- `Plot barrow_rising, ripple cold_well, the gossip surface: plain should be words or an object, not empty.`
- `Plot barrow_rising, ripple cold_well: the notice surface needs attach.to morning; it attaches to hall.`
- `Plot barrow_rising, ripple cold_well: route dead_sheep is not a route of this plot.`
- `Plot barrow_rising, ripple night_carts, the interview_question surface: faint should be an object with topic, prompt and answer.`
- `Plot barrow_rising, ripple night_carts, the loot surface: clear has no name.`
