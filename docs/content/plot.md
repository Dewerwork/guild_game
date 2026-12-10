# A plot

One of the villain's schemes, running underneath the ordinary job: what the villain needs (its tracks), the ways it can get it (routes), how far along it is (stages), and when it starts. Its beats, ripples and finale are files of their own in the same folder.

**Where it goes:** a folder per plot, `data/plots/<id>/`, named by the plot's id, holding:

```
plot.json            this page
facts.json           this page, below
beats/<id>.json      one beat each: beat.md
ripples/<id>.json    one ripple each: ripple.md
finale.json          finale.md
```

Nothing else goes in the folder. The workbench exports it; [writing-a-plot.md](writing-a-plot.md) says how a plot plays.

## Blank record

```json
{
  "format": 1,
  "id": "",
  "name": "",
  "start": {"after": "", "gap_days": 0, "requires": [], "excludes": [], "answers_lessons": [], "modifiers": []},
  "deadline_day": 0,
  "tracks": [],
  "stages": [],
  "tells": [],
  "agents": [],
  "pool": [],
  "withdraws": [],
  "hall_days": [],
  "draft": true,
  "writer": {"purpose": "", "notes": "", "plan": ""}
}
```

A track, a route, a stage, a start modifier and a day's hall talk:

```json
{"id": "", "name": "", "threshold": 1, "routes": []}
{"id": "", "name": "", "blocked_by": [], "growth": 0, "fallback": false}
{"id": "", "name": "", "from_pct": 0, "ripple_cap": 1, "world": "", "effects": [], "hall_mood": []}
{"result": "", "flags": [], "awareness_at_least": 0, "days": 0, "worse_percent": 0}
{"day": 1, "who": "", "text": "", "requires": [], "excludes": []}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `format` | yes | `1`. A file of a newer format leaves the whole plot out until the game is updated |
| `id` | yes | The folder's name |
| `name` | yes | What the writer calls it. Never shown to the clerk |
| `start.after` | yes | The plot this one follows, or `""`. Exactly one plot, the first, follows none; the hunt (see [villain.md](villain.md)) follows none either |
| `start.gap_days` | yes | Days between the end of the plot before and this one's start |
| `start.requires`, `start.excludes` | yes | World flags that must all be set, and none of which may be, for this plot to start. The first plot requires nothing |
| `start.answers_lessons` | yes | Villain lesson ids this plot answers |
| `start.modifiers` | yes | Each waits for the `result` of the plot before, for `flags` all set, and for awareness of at least `awareness_at_least` (a percentage), all that it names; when they hold, `days` is added to the gap (below 0 is sooner) and the plot starts `worse_percent` further on. Each needs at least one thing to wait for |
| `deadline_day` | yes | The plot day after which every track turns to its fallback route; `0` for none |
| `tracks` | yes | What the villain needs, each with a `threshold` (from 1) and its `routes` in order |
| `routes` | yes | Each route is `blocked_by` any of its flags; the first route not blocked is the one the villain is using. `growth` is added to the track each week the route is in use. Exactly one route of a track is the `fallback`: the last, blocked by nothing, with a way to fill (its own growth, or a beat or ripple on it that adds to the track). A track whose only route is its fallback, with growth that fills it on the plot's night, is a **clock** (DES-4a): it grows each morning rather than each week, from the plot's first morning, and the night comes on the day it fills whatever the clerk does (a warning fact only warns). Nothing should change a clock, and the checks warn when a band, ripple or chase does |
| `stages` | yes | In order, the first from 0, each `from_pct` (a percentage of progress) later than the last. `ripple_cap` is for ripples (stage P5); `world` is prose for the writer and the inspector; `effects` are [world effects](#world-effects) that come when the stage begins (a road or a mix lasts while the stage does); `hall_mood` is lines overheard in the hall from the day after the stage begins, from "Someone in the hall" |
| `tells` | yes | Fact ids (this plot's or the villain's) that are this plot's signature signs |
| `agents` | yes | The villain's agents this plot uses |
| `pool` | yes | The plot days on which the ordinary intake runs while this plot runs (RUN-13): `[[first, last], ...]`, from day 1, first no more than last, not overlapping. `[]` means every day. Plot clients come whatever the day |
| `withdraws` | yes | Quest ids from `data/quests/` held back while this plot runs, because they retell its events; they come back at the first month's refill after it ends |
| `hall_days` | yes | Hall talk for set plot days (EFF-7): each a `day` from 1, `who` is heard ("A carter, at the counter"), the `text` (a [line](beat.md#lines-and-their-variants)), and `requires` and `excludes` flags |
| `draft` | no | `true` while the plot awaits approval |
| `writer` | no | The workbench's notes. The rules never read it |

## World effects

What a plot does to the town (EFF-1 to EFF-6): a stage's `effects`, a band's `effects` (in a [beat](beat.md#the-bands)) and an agent's awareness reaction's `effects` (in the [villain](villain.md)) are lists of these, each with its `kind`:

```json
{"kind": "road", "road": "north_road", "danger": 1}
{"kind": "mix", "tag": "undead", "weight": 200}
{"kind": "posting", "quest": "q007", "days": 3}
{"kind": "notice", "text": "The ford on the Hollin road is shut."}
{"kind": "price", "item_kind": "food", "percent": 20}
```

| Kind | What it does |
| --- | --- |
| `road` | Raises a road in `data/roads/` by `danger` ranks (below 0 lowers it), as a job on it is read |
| `mix` | Weights the ordinary jobs coming in: each is weighted 100, plus `weight` when one of its tags or hazards is the `tag`, or its place is the `place`; below 0 makes it rarer, and at 0 or less it never comes |
| `posting` | Brings a quest from `data/quests/` to the desk `days` later, as if from the pool, unless that job is in play already |
| `notice` | A line (`text`) in the morning's notices |
| `price` | `item` or `item_kind`, by `percent`, at the market. Waits for the market, with a warning |

A `road` or a `mix` lasts while its source does: a stage's while the stage lasts, a band's or a reaction's until the plot running ends (a reaction between plots, until the next plot ends). The others happen once.

A band's `standing` is a list of `{"group", "by"}`: `group` is `town`, a place id (everyone who lives or works there) or a townsperson id, and `by` moves their view of the guild 1 to 5 either way, as the jobs the guild does for them do.

## facts.json

```json
{"format": 1, "plot": "", "facts": [], "draft": true}
```

`plot` is the folder's plot id. `facts` are the plot-scope facts.

### A fact

```json
{"id": "", "text": "", "kind": "supporting", "lands": "notes", "place": "", "region_place": "", "stale_after": "", "warns_days": 0, "writer": {"unlocks": ""}}
```

| Field | What it is |
| --- | --- |
| `id` | Unique across the plot (its facts.json and every beat's facts) and its villain (with the agents'). A plot's content may name any of them |
| `text` | The fact, as the clerk would write it down |
| `kind` | `key`, `supporting` or `thread`. A key fact needs at least two ways to be found: an interview answer, a recon check, an observation, a loot item, a visit choice, a chase result, a ripple or an agent caught, each counted once |
| `lands` | `notes`, `map` or `both`. `notes` and `both` are written in the field notes; `map` and `both` are markers on the clerk's map, at the `region_place`, or at the town `place` on the guild's cell, so they need one of the two |
| `place` | A place id from `data/places/`, or `""` |
| `region_place` | A place id from the region map (`data/region/map.json`), or `""`. The field notes group facts by it first, then by `place`; on the clerk's map a marker sits on its cell |
| `stale_after` | A flag; once set, the fact is marked stale. Or `""` |
| `warns_days` | For a fact that warns of the finale night, the days' warning it gives; 0 for none |
| `writer.unlocks` | The workbench's note of what the fact opens up |

## What checks it

`PlotChecks` (`sim/plot_checks.gd`) and `PlotContent.read` (`sim/plot_content.gd`), called by `GameData.validate`, for example:

- `data/plots/barrow_rising/ has no finale.json; every plot folder holds plot.json, facts.json and finale.json.`
- `Plot barrow_rising, track risen_dead has 2 fallback routes; it needs exactly one.`
- `Plot barrow_rising: route hollin_dead is blocked by the flag hollin_graves_salted, which nothing sets; a flag is set by a band, a visit, a chase, a recon, a finale result or a villain lesson.`
- `Plot barrow_rising: stage the_rising starts at 40, no later than the stage before it; each stage starts later than the last.`
- `Plots barrow_rising and cold_harvest both start the game (no start.after); only one may.`
- `Plot barrow_rising: pool range [40, 30] runs backwards.`
- `Plot barrow_rising: withdraws q999, which is not a quest in data/quests/.`
- `Plot barrow_rising: hall talk on day 0; plot days start at 1.`
- `Plot barrow_rising, stage first_signs, effect 1 raises the road nowhere_road, which is not a road in data/roads/.`
- `Plot barrow_rising: the key fact cold_marks can be found only one way (beat drowned_bell, slip drowned_bell, the interview); a key fact needs at least two.`
