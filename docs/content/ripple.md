# A ripple

A small sign of the villain's work that turns up in the ordinary job: a line in a debrief, a question a client can answer, a find in the loot, gossip in the hall, a notice in the morning (stage P5). Ripples are how a plot's facts reach the clerk when nobody posts a job about them.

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
| `track_nudge` | yes | `{track id: change}` when it surfaces |
| `surfaces` | yes | One or more of `debrief_line`, `interview_question` and `loot` (each needs `attach.to` `quest`), `gossip` (needs `hall`) and `notice` (needs `morning`), each with all three clarities: `faint`, `clear` and `plain`, none empty |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes |

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), for example:

- `Plot barrow_rising, ripple cold_well, the gossip surface: plain should be words or an object, not empty.`
- `Plot barrow_rising, ripple cold_well: the notice surface needs attach.to morning; it attaches to hall.`
- `Plot barrow_rising, ripple cold_well: route dead_sheep is not a route of this plot.`
