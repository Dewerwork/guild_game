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

Each slip becomes a quest at the desk (stage P3). It pays the going rate for the rank the client claims: there is no reward to write (QST-6).

```json
{
  "id": "",
  "client": {"name": "", "about": ""},
  "title": "",
  "client_text": "",
  "claimed_rank": "E",
  "party_asked": 2,
  "place": "",
  "region_place": "",
  "place_text": "",
  "deadline_days": 0,
  "distance_days": 0,
  "fell_through": {"chance": 0, "requires": []},
  "rumours": {},
  "truth": {"rank": "E", "tags": [], "visible_tags": [], "road": "", "return_tags": [], "retrieve": false,
    "work_days": 1, "party_min": 1, "party_max": 4, "hazards": []},
  "disruption": {"facts": [], "tags": [], "item": ""},
  "interview": {"patience": "ordinary", "questions": []},
  "recon": {"exposure": 0, "exposed_flags": [], "days": {"scout": 0, "watch": 0, "ask_around": 0, "sample": 0, "follow": 0}, "checks": []},
  "observations": [],
  "debrief": {
    "endings": {"done": "", "driven_off": "", "went_badly": [{"temperament": "any", "text": ""}], "fell_through": "",
      "turned_back": ""},
    "harms": [],
    "concern": {"unfinished": "", "undone": ""},
    "next": {"unfinished": "", "undone": "", "failure": ""},
    "ignored": {"where": "notice", "who": "", "text": ""}
  },
  "cause": {},
  "bands": {}
}
```

| Field | What it is |
| --- | --- |
| `id` | Unique in the beat |
| `client` | A townsperson's id from `data/townsfolk/`, a member of staff's id from `data/staff/` (Jory Brask, Thava Sorn), or `{"name", "about"}` for someone seen only once, passing through or living nearby. The workbench's `believes` and `hides` go in the slip's `writer` |
| `title`, `client_text`, `claimed_rank`, `party_asked` | What the slip says. `client_text` is a [line](#lines-and-their-variants). `party_asked` is at most the largest party |
| `place`, `place_text` | A place id from `data/places/` (`country_round` for anywhere outside the walls), and the place in words |
| `region_place` | A place id from the region map (`data/region/map.json`), or `""`. The case notes group by it |
| `deadline_days`, `distance_days` | Whole numbers from 0; `deadline_days` 0 for none |
| `fell_through` | Whether the job can be off when the party gets there (RES-5): `chance`, a percentage drawn when the party is sent, and `requires`, flags that make it fall through when all are set. The party walks there and back for nothing, and the debrief opens with the `fell_through` ending. `{"chance": 0, "requires": []}` for a job that cannot |
| `rumours` | `{tag: line}`, as a quest's |
| `truth` | The job as it is: `rank`, `tags` (from `data/classes.json`), `visible_tags` (`[]` means the true tags that are not hazards; otherwise true tags that are not hazards), `road` (from `data/roads/`, or `""`), `return_tags`, `retrieve`, `work_days`, `party_min` and `party_max` (1 to the largest party, min no more than max), and `hazards`: `[{"tag", "layer": "main", "travel" or "return", "revealed_by": a fact}]`, each a true tag |
| `disruption` | What undoes the villain's work: the `facts` the clerk knows, the `tags` the party covers, and the `item` brought home. What the party says when the condition was not met is the debrief's `concern.unfinished` |
| `interview` | The client's `patience`, in words (`desperate`, `urgent`, `ordinary` or `brisk`), and their own `questions`, each `{"id", "topic", "prompt", "cost", "after_mode": "any" or "all", "after_nodes", "after_facts", "answer", "warm", "pressing", "reveals", "conf", "lie", "truth", "truth_fact", "gives_pressing", "gives_fact"}`. The question sheet shows `prompt`, a direction ("Ask what he saw."); asked, the transcript says "You ask what he saw.", made from `topic`, so write the topic to follow "ask". A question is asked once. With no `after_nodes` and no `after_facts` it is open from the start; with `after_mode` `any`, once one of the questions of this slip it names is asked or one of the facts it names is known, however the clerk learned it; with `all`, once every one is. It costs `cost` patience, one more asked pressingly and one less asked plainly of a client of discipline 60 or more, never below 1 unless it is 0; one costing 2 or more shows "(long)". The client says the `warm` or `pressing` line when one is written for the tone, else `answer`. An answer that `reveals` a fact writes it in the case notes at `conf` (`hearsay`, `likely`, `reported` or `confirmed`; `""` only for a question that teaches nothing), heard from the client. `answer`, `warm`, `pressing` and `truth` are lines. With `lie`, the answer lines are a lie, which teaches nothing (`reveals` stays empty) and shows as one once the clerk is promoted; `truth` is said instead, teaching `truth_fact` at `conf`, when asked pressingly with `gives_pressing`, or in any tone once the clerk knows `gives_fact`. A lie needs a `truth` and one of the two, and one that gives way pressed never says its `pressing` line |
| `recon` | `exposure` (a percentage), `exposed_flags`, `days` for each kind of recon (scout, watch, ask_around, sample, follow; 0 the same day, which the game counts as one), and `checks`: `[{"type", "fact", "skill", "level"}]`. The clerk sends a recon to a job on the board from the request form. A party that gets there learns each check of its kind whose `level` their pooled `skill` reaches (0 always), at reported; it is seen on `exposure`, less 10 for each point of pooled Stealth, and then the `exposed_flags` are set and the villain's awareness goes up 1 (stage P9) |
| `observations` | `[{"fact", "skill", "level", "mode": "volunteered" or "asked", "topic", "line", "unnoticed", "bold", "cautious", "chatty", "reserved", "bands"}]`; an asked one needs a `topic`, the question without "Ask". These are the answers the party gives when asked, part four of the debrief. The member of the party best at the skill says `line`, or the version for their temperament when written (`bold`, `cautious`, `chatty`, `reserved`, tried in that order); when nobody has the skill at `level`, the party's lead says `unnoticed`: the plain facts without the clue, and nothing is learned. Every observation needs an `unnoticed` line. All of them are lines. `bands` is `[]` for an observation any party that reached the job has, or the bands of this slip it waits for: only a party whose trip settled one of them has it (what a captured man said, which only the party that took him heard) |
| `debrief` | What the party says when it comes back, in parts, below |
| `cause` | `{}`, or where the trouble comes from, which a party can be sent to deal with after the job comes back hollow (CAU-1; below) |
| `bands` | All eight, and `fell_through` if written, below |

Skills are field skills (`data/field_skills.json`) or attributes.

### The debrief, in parts

A band holds what the job changes. What the party says about it is the slip's `debrief`, and it is not one fixed speech: the game fills in what really happened to the people who went, and the writer writes only what is particular to the job (decided 8 December 2026).

| Part | From | Field |
| --- | --- | --- |
| 1. Which job, and how it ended | Written here, one line for each way it can end | `endings` |
| 2. What it cost the party | The game, from who was hurt and how badly, using one of this slip's phrases | `harms` |
| 3. What is wrong, if anything | Written here | `concern` |
| 4. Answers when asked | Written here, for whoever in the party could notice | the slip's `observations` |
| 5. What should happen next | Written here | `next` |

| Field | What it is |
| --- | --- |
| `endings` | Each a line that names the job and says how it ended: `done` (the four bands in which the job was done; a costly one uses this too, since the cost is said in part two), `driven_off` (`repelled`), `went_badly` (`loud_failure`), `fell_through` (needed when the job can fall through, `""` otherwise) and `turned_back` (optional: `""` uses the game's own lines for a party the road turned back) |
| `went_badly` | One to four entries, `{"temperament", "text"}`, each temperament once: `low_discipline`, `reckless`, `low_empathy` or `any`. The entry that fits most of the party is said, ties to the first written; when none fits, the `any` entry, else the first (DEB-7) |
| `harms` | Two or three short phrases for how this job hurts people, each able to follow "was": `"bitten on the hand by one of the rats"`. No full stop. The sentences around them ("Nobody's hurt.", how bad it is) are written once for the whole game, and a death is said first, before anything about the job |
| `concern` | `undone`: what the party found and dealt with. `unfinished`: said plainly when the job was done and the cause was not, so the player is told there was more to do (DEB-2). A slip with a disruption condition needs both: the hollow bands say `unfinished`, the disrupted bands `undone`. A slip with no condition has one, whichever is true of the job: `unfinished` when nothing at this job can reach the cause (pests driven into town by something days away), `undone` when every success undoes the villain's work |
| `next` | What the party thinks should happen now, and what it costs if nobody does it. `unfinished` and `undone` each go with the concern of the same name, since a party that dealt with the cause and one that did not would not say the same thing. `failure` follows any other ending |
| `ignored` | What the player hears when nobody took the job (RUN-9a): `where` is `notice` (the next morning's notices) or `hall` (heard at the counter end of the hall, by `who`: "A weaver from Tanners' Row, at the counter"); `text` is a line |

Every ending, harm, concern and next is a line.

How each part is written:

1. Open with which job it was and how it ended: done or not, paid or not. The clerk has other jobs out; say which this is.
2. If something is wrong, say so plainly. No hinting.
3. Describe what they saw the way a tired person would: what it looked like, how big, what it did to them.
4. They are reporting to the person who sent them. Direct, with no performance.

The rules for interviews, debriefs and hall talk, with an approved sample of each, are in the project document `claude/plot-writing-rules.md`.

### Lines and their variants

A line is words, or words that change with what happened earlier (VAR-1):

```json
{"text": "We're back from Hollin.", "variants": [{"requires": ["hollin_left_alone"], "excludes": [], "text": "We're back from Hollin, no thanks to anyone."}]}
```

The first variant whose `requires` flags are all set and whose `excludes` flags are all unset is said; when none holds, `text` is. Each variant needs a `text` and at least one flag. Use one for a repeat client who says they have been before, or a job written on the assumption that something earlier did or did not happen.

### A cause

Where a job's trouble comes from, when doing the job does not reach it (CAU-1). It opens when the slip comes back `hollow` or `costly_hollow`, and stays open until one of its `closes_on` flags is set or a party deals with it. Only a slip with a disruption condition has one.

```json
{
  "place": "country_round",
  "region_place": "",
  "rank": "C",
  "tags": [],
  "distance_days": 3,
  "road": "",
  "condition": {"facts": [], "tags": [], "item": ""},
  "facts": [],
  "closes_on": [],
  "endings": {"done": "", "driven_off": "", "went_badly": [{"temperament": "any", "text": ""}]},
  "harms": [],
  "next": {"done": "", "failure": ""},
  "bands": {"done": {}, "failed": {}}
}
```

| Field | What it is |
| --- | --- |
| `place`, `region_place` | Where it is, as the slip's |
| `rank`, `tags`, `distance_days`, `road` | The job of dealing with it |
| `condition` | What dealing with it needs, as the slip's `disruption` |
| `facts` | Facts a party sent to go and look brings back |
| `closes_on` | Flags; once any is set, the cause is gone (CAU-3) |
| `endings`, `harms`, `next` | The debrief for a party sent to it, as a slip's, shorter: every ending, at least one harm, and both `next` lines |
| `bands` | `done` (dealt with, the condition met) and `failed` (anything else), each a band |

### The bands

How the job ends: `disrupted`, `costly_disrupted`, `hollow`, `costly_hollow`, `repelled`, `loud_failure`, `turned_back` and `ignored` (nobody went before the window closed), all eight on every slip; and `fell_through`, optional, for a job that was off when the party got there. Without it, falling through changes nothing in the plot. Each:

```json
{"flags": [], "tracks": {}, "awareness": 0, "standing": [], "world": "", "effects": [], "aftermath": "", "loot": [],
  "hall_talk": [], "agent_status": {}}
```

| Field | What it is |
| --- | --- |
| `flags` | World flags the band sets |
| `tracks` | `{track id: change}`, whole numbers, below 0 to set the villain back |
| `awareness` | Percentage points added to the villain's awareness, -100 to 100 |
| `standing` | `[{"group", "by"}]`: whose view of the guild moves, and how far, 1 to 5 either way ([world effects](plot.md#world-effects)) |
| `effects` | [World effects](plot.md#world-effects) that come with the band; a road or a mix lasts until the plot ends |
| `world`, `aftermath` | Prose for the writer and the inspector. `ignored` needs an `aftermath`: nobody went, so there is no debrief |
| `loot` | `[{"id", "name", "kind": "normal", "evidence" or "plot", "fact", "value"}]`. An item's fact is learned when it is appraised in the Magic Room |
| `hall_talk` | `[{"who", "text"}]`: what a stranger says at the counter end of the hall on the days after (DEB-8); `text` is a line |
| `agent_status` | `{agent id: "caught", "dead", "gone" or "active"}`, for this plot's agents (RUN-11). Never the villain |

## A visit

A visit beat's `visit`: who comes to the desk, the scene, and how it ends (stage P6, built).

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
- Write no `{braces}` in a line's text: the game would try to fill them (check S39).

### How it plays

- **Coming in.** On the beat's day, once `when` holds (the villain's awareness at least `awareness_at_least`, every flag in `flags` set), the visitor walks in and waits at the counter as "A stranger", drawn as their `figure`. Their lines up to the first choice are already said when the clerk comes over. An agent coming for the first time becomes active. Nobody comes once the finale is set.
- **The scene.** Each line is said by its speaker; the clerk's choices are shown as you write them. A choice's fact goes in the case notes at reported, "Seen at the desk".
- **The exit.** After the exit's `text`, the clerk lets them go (the `let_go` text is said and its flags set) or, for a candle, sends someone sitting in the hall after them.
- **The chase.** The margin is, over the `tests`, the pursuer's rating less the `level`, plus a luck roll of −2 to +2. The first result whose `min_margin` the margin reaches is used, or the last when none is. Its `text` is told; its `harm` comes to the pursuer (`dead` is a death in town); its `fact` is learned at reported, seen by the pursuer; its `item` is left at the counter as evidence, named by the text, teaching the result's fact when appraised; its `flags` and the chase's `flags` are set; its `tracks` change the tracks' routes in use; its `agent_status` is the visiting agent's. A caught agent is questioned the next morning (see [villain.md](villain.md)).
- **Nobody hears them.** At the day's end they leave as let go: the `let_go` flags are set, without its text.

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), for example:

- `Plot barrow_rising, beat hollin_graves: entry is "seen"; it is posted, observed or ripple, or "" for none.`
- `Plot barrow_rising, beat hollin_graves, slip graves: the debrief has no driven_off ending; it needs done, driven_off and went_badly.`
- `Plot barrow_rising, beat hollin_graves, slip graves, ending done: a variant needs requires or excludes; without either it would always be said.`
- `Plot barrow_rising, beat hollin_graves, slip graves: the observation on cold_marks has no unnoticed line; say what a party without perception would tell, without the clue.`
- `Plot barrow_rising, beat hollin_graves, slip bells: it can fall through (chance 10) but has no fell_through ending.`
- `Plot barrow_rising, beat hollin_graves, slip graves: the slip has a reward, which is retired; a plot quest pays the going rate for its claimed rank.`
- `Plot barrow_rising, beat hollin_graves, slip graves: the debrief has 1 harms; it needs two or three ways this job hurts people.`
- `Plot barrow_rising, beat hollin_graves, slip graves: undead is both a visible tag and a hazard.`
- `Plot barrow_rising: beats hollin_graves and mill_lights share the variant group first_sign and the priority 1; give them different priorities.`
- `Plot barrow_rising, beat quiet_stranger: scene line door goes on to porch, which is not a line of the scene.`
