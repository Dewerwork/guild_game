# A beat

A moment of a plot: a job the villain's work puts on the guild's desk (a quest beat, with its slips), or a visit from the villain or an agent (a visit beat). Beats are linked only by world flags: one beat's band sets a flag, and another beat, a route or a finale part reads it.

**Where it goes:** `data/plots/<plot id>/beats/<id>.json`, one beat per file (see [plot.md](plot.md)).

## Blank record

```json
{
  "format": 1,
  "id": "",
  "kind": "quest",
  "entry": "posted",
  "appear": {"days": [1, 1], "after_flag": "", "at_progress_pct": 0},
  "window_days": 7,
  "route": "",
  "variant_group": "",
  "priority": 0,
  "requires": [],
  "excludes": [],
  "facts": [],
  "slips": [],
  "visit": {},
  "draft": true,
  "writer": {"purpose": "", "notes": "", "stage": "early", "loudness": "quiet"}
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `format` | yes | `1` |
| `id` | yes | The file's name without `.json` |
| `kind` | yes | `quest` or `visit` |
| `entry` | yes | For a quest beat: `posted` (its slips come to the desk), `observed` (someone sees it and it comes in) or `ripple` (nothing is posted; its facts are found through ripples and visits). `""` for a visit |
| `appear.days` | yes | `[first, last]`, whole numbers from 0, first no more than last: the plot days it may appear on (plot day 1 is the plot's first day), or the days after `after_flag` was set or after progress reached `at_progress_pct` |
| `appear.after_flag`, `appear.at_progress_pct` | yes | At most one anchor: `""` and `0` count from the plot's start |
| `window_days` | yes | For a posted or observed quest beat, from 1: the days from its appearing until its slips nobody took are resolved as ignored. `0` for the others |
| `route` | yes | A route of this plot, or `""`. A beat on a route appears only while its track is using that route |
| `variant_group`, `priority` | yes | Beats sharing a group are alternatives: only one ever appears, and on a tie of days the lowest priority wins. Priorities in a group differ. `""` and `0` for none |
| `requires`, `excludes` | yes | World flags that must all be set, and none of which may be |
| `facts` | yes | Beat-scope facts, as in [plot.md](plot.md#a-fact) |
| `slips` | yes | For a posted or observed quest beat, one or more slips, as below. None for a ripple-entry beat or a visit |
| `visit` | yes | For a visit beat, as below; `{}` otherwise |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes: `purpose`, `notes`, `stage` and `loudness` |

## A slip

Each slip becomes a quest at the desk (stage P3).

```json
{
  "id": "",
  "client": {"name": "", "about": ""},
  "title": "",
  "client_text": "",
  "claimed_rank": "E",
  "party_asked": 2,
  "place": "",
  "place_text": "",
  "reward": 0,
  "deadline_days": 0,
  "distance_days": 0,
  "rumours": {},
  "truth": {"rank": "E", "tags": [], "visible_tags": [], "road": "", "return_tags": [], "retrieve": false,
    "work_days": 1, "party_min": 1, "party_max": 4, "hazards": []},
  "disruption": {"facts": [], "tags": [], "item": "", "hint": ""},
  "interview": {"patience": 6, "questions": []},
  "recon": {"exposure": 0, "exposed_flags": [], "days": {"scout": 0, "watch": 0, "ask_around": 0, "sample": 0, "follow": 0}, "checks": []},
  "observations": [],
  "bands": {}
}
```

| Field | What it is |
| --- | --- |
| `id` | Unique in the beat |
| `client` | A townsperson's id from `data/townsfolk/`, or `{"name", "about"}` for someone passing through. The workbench's `believes` and `hides` go in the slip's `writer` |
| `title`, `client_text`, `claimed_rank`, `party_asked` | What the slip says. `party_asked` is at most the largest party |
| `place`, `place_text` | A place id from `data/places/`, and the place in words |
| `reward` | Copper, a whole number from 0 |
| `deadline_days`, `distance_days` | Whole numbers from 0; `deadline_days` 0 for none |
| `rumours` | `{tag: line}`, as a quest's |
| `truth` | The job as it is: `rank`, `tags` (from `data/classes.json`), `visible_tags` (`[]` means the true tags that are not hazards; otherwise true tags that are not hazards), `road` (from `data/roads/`, or `""`), `return_tags`, `retrieve`, `work_days`, `party_min` and `party_max` (1 to the largest party, min no more than max), and `hazards`: `[{"tag", "layer": "main", "travel" or "return", "revealed_by": a fact}]`, each a true tag |
| `disruption` | What undoes the villain's work: the `facts` the clerk knows, the `tags` the party covers, the `item` brought home, and the `hint` said on a hollow result, with `{name}` |
| `interview` | The client's `patience` and `questions`, each `{"id", "topic", "prompt", "cost", "after_mode": "any" or "all", "after_nodes", "after_facts", "answer", "warm", "pressing", "reveals", "conf", "lie", "truth", "truth_fact", "gives_pressing", "gives_fact"}`. `conf` is `hearsay`, `likely`, `reported`, `confirmed` or `""`. `after_nodes` names questions of this slip (stage P4) |
| `recon` | `exposure` (a percentage), `exposed_flags`, `days` for each kind of recon, and `checks`: `[{"type", "fact", "skill", "level"}]` (stage P9) |
| `observations` | `[{"fact", "skill", "level", "mode": "volunteered" or "asked", "topic", "line", "bold", "cautious", "chatty", "reserved"}]`; an asked one needs a `topic` (stage P3) |
| `bands` | All eight, below |

Skills are field skills (`data/field_skills.json`) or attributes.

### The eight bands

How the job ends: `disrupted`, `costly_disrupted`, `hollow`, `costly_hollow`, `repelled`, `loud_failure`, `turned_back` and `ignored` (nobody went before the window closed). Each:

```json
{"travel": "", "main": "", "return": "", "flags": [], "tracks": {}, "awareness": 0, "standing": [], "world": "", "effects": [], "aftermath": "", "loot": []}
```

| Field | What it is |
| --- | --- |
| `travel`, `main`, `return` | The debrief's text for each part of the job reached. `turned_back` needs `travel`; `ignored` needs `aftermath` or `main`; every other band needs `main` |
| `flags` | World flags the band sets |
| `tracks` | `{track id: change}`, whole numbers, below 0 to set the villain back |
| `awareness` | Percentage points added to the villain's awareness, -100 to 100 |
| `standing`, `effects` | Wait for world effects: `[]` for now |
| `world`, `aftermath` | Prose for the writer and the inspector |
| `loot` | `[{"id", "name", "kind": "normal", "evidence" or "plot", "fact", "value"}]` |

## A visit

A visit beat's `visit`: who comes to the desk, the scene, and how it ends (stage P6).

```json
{
  "visitor": "",
  "when": {"awareness_at_least": 0, "flags": []},
  "scene": [{"id": "door", "speaker": "visitor", "text": "", "choices": [], "next": ""}],
  "exit": {
    "text": "",
    "let_go": {"text": "", "flags": []},
    "chase": {"tests": [{"skill": "athletics", "level": 2}], "flags": [],
      "results": [{"min_margin": 0, "text": "", "harm": "", "fact": "", "item": "", "flags": [], "tracks": {}, "agent_status": ""}]}
  }
}
```

- `visitor` is the villain's id or one of the plot's agents.
- A line's `speaker` is `visitor`, `clerk` or `narration`. Its `next`, and each choice's, is another line's id, or `""` to go to the exit. A run of lines without choices may not go round in a loop. A choice may `reveal` a fact and set `flags`.
- The chase `tests` name skills; its `results` go best first, by `min_margin` from highest to lowest. `harm` is `""`, `hurt`, `badly_hurt` or `dead`; `agent_status` is `""`, `caught`, `dead` or `gone`, and never set for the villain, who is never caught at a visit.

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), for example:

- `Plot barrow_rising, beat hollin_graves: entry is "seen"; it is posted, observed or ripple, or "" for none.`
- `Plot barrow_rising, beat hollin_graves, slip graves: the hollow band has no main text; every band but turned_back and ignored needs one.`
- `Plot barrow_rising, beat hollin_graves, slip graves: undead is both a visible tag and a hazard.`
- `Plot barrow_rising: beats hollin_graves and mill_lights share the variant group first_sign and the priority 1; give them different priorities.`
- `Plot barrow_rising, beat quiet_stranger: scene line door goes on to porch, which is not a line of the scene.`
