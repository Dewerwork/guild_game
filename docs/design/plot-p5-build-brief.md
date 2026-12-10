# Plot Build Brief: Ripples (P5)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P5 of `plot-content-requirements.md` (draft 2, 9 December) into work: ripples, the small signs of the villain's work that turn up in the ordinary job. Each week the plot places a few of them, chosen by weight; the more there are waiting to be placed, the clearer they come. They surface as a line in an ordinary job's debrief, a question its client can answer, a find in its loot, talk overheard in the hall, or a notice in the morning, and each teaches its fact.

It was checked against the code at `7f1aaa0` (P4 done). It follows the P4 brief in form, shorter, and its decisions go on from PB88 (section 10). Requirement ids in brackets, such as (RIP-3), point at the requirements. David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so in section 10, and he can overrule any of it afterwards.

**Why now.** P3 and P4 bring a plot's facts to the clerk through its own jobs. A clerk who never takes those jobs learns nothing, and a plot whose routes run unseen has no way to show itself. Ripples are that way, and the requirements' pressure rule (RIP-3) makes a plot the clerk is losing louder, not quieter.

---

## 1. What this delivers

When the pull request is merged:

- **Each week's end, the running plot places ripples** (RIP-2): the active ones not used up or cooling down, as many as the stage's `ripple_cap`, chosen by weight on the plot stream. Never once the finale is set.
- **Pressure sets the clarity** (RIP-3): active ÷ cap up to 1 is faint, up to 2 clear, over 2 plain. Every ripple placed that week comes at that clarity.
- **A ripple's track nudge is applied when it is placed** (RIP-7).
- **A quest ripple waits for an ordinary job** (RIP-4): the next ordinary quest to come to the intake within the week that matches its `attach`. Then it surfaces on that job, every way it is written to: an extra question on the client's sheet, a line volunteered at the debrief, a find in the loot. One that finds no job lapses unused.
- **Hall ripples are overheard and morning ripples are posted** (RIP-5): a hall ripple is a stranger's line at the counter end of the hall from the next morning, as a band's hall talk is; a morning ripple is a notice the next morning.
- **Each surface teaches the ripple's fact** at its clarity's confidence: faint hearsay, clear likely, plain reported (RIP-6). The case notes say how: "Overheard in the hall", "In the morning notices", as heard at the desk, as told at the debrief, or appraised.
- **Nothing else changes without plots.** With no files in `data/plots/`, or with no ripples, nothing is placed and an ordinary job plays as today. The golden masters don't move.

## 2. Where to start

- **Base:** the P4 branch, `claude/hopeful-darwin-aze6oe`.
- **Read first:** `plot-content-requirements.md` section 11 (RIP-1 to RIP-7) and 8 (FCT-2, FCT-3); `docs/content/ripple.md`; the P4 brief's sections 7.5 and 15 (PB75, PB88).
- **In `sim/`:** `plots.gd` (`morning`, `week`, `_add_to_track`, `_flags_hold`), `plot_world.gd`, `plot_results.gd` (`settle`, `observations`, `heard`, `add_passing`, `hear`), `plot_interview.gd` (`questions`, `learn`), `case_notes.gd` (`learn`, `appraised`, `from_words`), `plot_content.gd` (`SURFACES`, `loot_item`), `plot_checks.gd` (`_ripple_problems`, `WAITS`), `desk_visits.gd` (`receive_slips`), `visibility.gd`.
- **In `tests/`:** `test_plot_runner.gd`, `test_passing_talk.gd`, `test_plot_interview.gd`, `test_case_notes.gd`, `test_plot_scramble.gd`, `test_plot_events.gd`, `test_plot_warnings.gd`.

## 3. House rules this work must keep

All of section 3 of the earlier plot briefs holds. In particular:

1. **No content id in code.** The five surfaces, the three clarities and the attach fields are the shape's own words; no plot, ripple, fact or route id is.
2. **Quest and Party gain no saved variable.** Which ripple is on which job is a PlotWorld table (PB100).
3. **New randomness comes from the plot stream** (key `ripple:<day>`), so placing ripples moves no other draw.
4. **Nothing is offered without a plot.** An ordinary client has topics only while a ripple's question is on their sheet.
5. **`sim/simulation.gd` is not touched**: it is four lines under its limit. The hooks go in `Plots`, `PlotResults`, `PlotInterview` and `DeskVisits`.

## 4. What the code does differently from the requirements, and how this brief settles it

Numbered on from the P4 brief's R37.

| # | The requirements assumed | The code at `7f1aaa0` | This brief |
| --- | --- | --- | --- |
| R38 | A ripple's surfaces have three clarities, each words (RIP-5) | `ripple.md` and the shape say each clarity is "content": words or an object, not empty, and nothing says what an object holds | Each surface's shape is settled (PB94), and check S38 holds the files to it |
| R39 | The track nudge is applied when placed (RIP-7) | `ripple.md` says "when it surfaces" | When placed, as RIP-7 says; the template is corrected (PB90) |
| R40 | Gossip is learned as hearsay (RIP-5) and at the clarity's confidence (RIP-6) | | At the clarity's confidence: RIP-5's hearsay is the faint one (PB95) |
| R41 | The debrief line is an observation (section 9.5) | Observations come from the slip and are built only for a plot quest | A volunteered line said by the lead, joined to an ordinary job's debrief (PB93) |
| R42 | Loot carries its fact, found by appraisal (RIP-5) | Appraising a plot piece teaches its fact confirmed | Appraising a ripple's find teaches at its clarity's confidence (PB95) |
| R43 | Events: "ripple placed" (EVT-1) | | `ripple_placed`, about no one (PB101) |

## 5. Files

| File | Class | What changes |
| --- | --- | --- |
| `sim/ripples.gd` | `Ripples` (new) | Placing, pressure and clarity, the nudge, waiting for a job, attaching, the morning's notices, and each surface's words. Static functions taking `sim`, as `Plots` has |
| `sim/plots.gd` | `Plots` | `morning` calls `Ripples.morning` before the routes are chosen; `week` calls `Ripples.place` after growth; `_end` drops what waits; `debug` shows the ripples |
| `sim/plot_world.gd` | `PlotWorld` | `ripples`, `ripples_waiting`, `ripples_on` (PB100) |
| `sim/visibility.gd` | `Visibility` | `ripples` and `ripples_waiting` are hidden |
| `sim/desk_visits.gd` | `DeskVisits` | `receive_slips` hands each ordinary quest to `Ripples.attach` |
| `sim/plot_interview.gd` | `PlotInterview` | `questions` adds a ripple's question; `learn` takes the plot from the question when it names one |
| `sim/plot_results.gd` | `PlotResults` | `settle` adds a ripple's debrief line and find to an ordinary job; `heard` learns at the line's confidence; `add_passing` and `hear` carry a fact |
| `sim/case_notes.gd` | `CaseNotes` | `OVERHEARD` and `READ`; `appraised` reads the find's confidence |
| `sim/plot_content.gd` | `PlotContent` | `loot_item` makes a ripple's find |
| `sim/plot_checks.gd` | `PlotChecks` | S38; ripples leave `WAITS`; a warning for ripples no stage places |
| `sim/line_bank.gd` | `LineBank` | The `overheard` kind (PB99) |
| `ui/notice_dialog.gd` | | The `plot_notice` paper |
| `data/events/ripple_placed.json` | | The new event |
| `data/lines/generic.json` | | The `overheard` lines |
| `data/tuning.json`, `tests/fixtures/tuning_brief.json` | | `plots.ripple_days` |

## 6. The rules

### 6.1 Placing (RIP-1 to RIP-3, RIP-7)

At each week's end, after the routes grow, and only while the plot runs with no finale set (PB89):

1. A ripple is **active** when its route is its track's route in use (a fallback ripple from the day the fallback opens), the plot's progress is within its `progress`, its `requires` are all set and its `excludes` none, it has surfaced fewer than `max_times` times (0 is no limit), the days since it last surfaced are at least `cooldown_days`, and it is not already placed and waiting for a job (PB89).
2. The stage's `ripple_cap` says how many are placed. A cap of 0 places none.
3. **Pressure** is active ÷ cap: up to 1 faint, up to 2 clear, over 2 plain (PB91). Every ripple placed this week takes that clarity.
4. They are chosen by weight without replacement, on the plot stream (`ripple:<day>`).
5. Each placed ripple's `track_nudge` is applied at once: to a track's amount on the ripple's own route when that route is the track's, else on the track's route in use, as a band's track changes are (PB90). A track never falls below 0.
6. Each writes `ripple_placed`.
7. Then, by where it attaches:
   - **hall:** its gossip is a stranger's line from tomorrow, for `plots.passing_days` days. It counts as surfaced now.
   - **morning:** its notice waits for tomorrow's morning. It counts as surfaced now.
   - **quest:** it waits for a job (6.2).

### 6.2 Waiting for a job (RIP-4; PB92)

A placed quest ripple attaches to the next **ordinary** quest that comes to the intake from the morning after it was placed, for `plots.ripple_days` days (7), and matches every attach field that is not empty:

- `tags`: any of the quest's visible tags or hidden hazards;
- `place`: the quest's place;
- `road`: the quest's road;
- `client`: the quest's client.

Plot quests, the guild's own requests and the onboarding week's quests are not ordinary. A quest takes at most one ripple; the one placed first attaches first. A ripple that attaches counts as surfaced on that day. One that finds no job by its last day lapses, counting nothing, and can be placed again.

### 6.3 The surfaces (RIP-5; PB93, PB94)

| Surface | Attaches to | Each clarity is | Where it shows | Teaches | From |
| --- | --- | --- | --- | --- | --- |
| `interview_question` | quest | `{"topic", "prompt", "answer"}` | The client's sheet, under "About the job", as a slip's question: cost 1, never a lie, asked once | When asked | The client, heard at the desk |
| `debrief_line` | quest | words | Said unasked by the lead at the debrief, after the opening, when the party reached the job | When said | The lead, noticed |
| `loot` | quest | words (its name) or `{"name", "value"}` | Evidence, brought to the desk's stores with the debrief when the party reached the job and kept its loot | When appraised | The Magic Room |
| `gossip` | hall | words, or `{"who", "text"}` | A stranger's line at the counter end of the hall | When heard | The ripple |
| `notice` | morning | words, or `{"title", "text"}` | A paper in the morning's notices | When posted | The ripple |

- A quest ripple's surfaces all come on the job it attached to. The debrief line and the find come once, at the first debrief from a party that reached the job (PB93).
- A gossip line with no `who` is said by one of the shared `overheard` lines ("Two drovers by the door, talking low."), drawn on the plot stream (PB99).
- A notice with no title is headed "Posted in town".

### 6.4 Confidence and sources (RIP-6; FCT-3; PB95 to PB97)

Faint is hearsay, clear likely, plain reported, on every surface. The source rule holds as it does for any fact: a second source raises hearsay to likely and reported to confirmed. A ripple's gossip and notice are from the ripple itself (`ripple:<plot>:<id>`), so the same ripple heard twice is one source; its question is from the client, its line from the lead, its find from the appraisal.

Two new ways a fact comes to the clerk (PB96): `overheard`, said "Overheard in the hall", and `read`, said "In the morning notices".

## 7. State, saving and events

`PlotWorld` gains three tables (PB100). Each may be missing from an older save and is then empty; the save version doesn't change.

- `ripples`: ripple key (`<plot>:<ripple>`) -> `{"times", "last_day"}`. Hidden.
- `ripples_waiting`: `[{"plot", "ripple", "clarity", "day", "attach"}]`, the quest ripples placed and the notices not yet posted. Hidden.
- `ripples_on`: quest id -> `{"plot", "ripple", "clarity", "settled"}`. Not hidden: the clerk sees each of it through its surfaces, as `passing` is seen.

When a plot ends, what waits for it is dropped (PB102). One new event, `ripple_placed` (`plot`, `ripple`, `clarity`, `attach`), about no one, every fact hidden. F3's plot page lists the ripples placed, waiting and on jobs.

## 8. Checks

- Ripples leave `WAITS`: the waiting warning no longer counts them.
- **S38**: each surface's clarities in its shape (6.3). "Plot %s, ripple %s, the interview_question surface: faint should be an object with topic, prompt and answer." and "Plot %s, ripple %s, the loot surface: clear has no name."
- A warning: "Plot %s has 2 ripples, but no stage places any: every ripple_cap is 0."
- `ripple.md` is brought up to date: the shapes, the nudge on placement, the examples.

## 9. Tests

New `tests/test_ripples.gd`: placing by cap and weight; nothing placed with a cap of 0, once the finale is set, or before the plot runs; active by route, progress, flags, max times and cooldown; pressure and clarity at each band; the nudge on placement and on the route in use; a quest ripple attaching by tag, place, road and client, only to an ordinary quest, once per quest, and lapsing unused; each surface showing and teaching at its confidence and from its source; gossip heard and a notice posted the next morning; what waits dropped when the plot ends; save and load mid-ripple; nothing at all without plots.

Updated: `test_plot_warnings.gd` (the waiting line), `test_plot_events.gd` (`ripple_placed`), `test_plot_content.gd` (the fixture's ripples), `test_plot_checks.gd` (S38), `test_paper_fit.gd` (the notice), `test_plot_scramble.gd` (unchanged in code; it scrambles the two new hidden tables).

**The fixture.** Two new ripples on `barrow_rising`, written so that played with nobody at the desk nothing the other tests read moves: `night_carts` on the route in use from the start, attaching to a job about undead or beasts, with all three quest surfaces; and `barrow_notice`, a morning notice on the same route from 40% progress. Neither nudges a track or teaches a warning fact, so the stage days and the finale's night are as before. `cold_well` stays the hall ripple.

## 10. Decisions this brief takes

- **PB89.** Ripples are placed at the week's end, after growth, never once the finale is set. Active is RIP-1, plus not used up, not cooling down and not already waiting; cooling counts from the day it last surfaced.
- **PB90.** The nudge is applied when placed (RIP-7), on the ripple's route when it is the track's, else on the track's route in use. `ripple.md`'s "when it surfaces" was wrong.
- **PB91.** Pressure's bands are RIP-3's, and every ripple placed in a week shares its clarity.
- **PB92.** A quest ripple attaches to an ordinary quest at the intake within `plots.ripple_days` (7) of the morning after placing; every attach field given must match; one ripple a quest, first placed first. It counts as surfaced when it attaches; one that never does lapses unused.
- **PB93.** Every surface of a quest ripple comes on its job. The debrief line and the find need the party to reach the job, come once, and are the lead's.
- **PB94.** The surface shapes in 6.3, checked by S38.
- **PB95.** Every surface teaches at its clarity's confidence, the find appraised and the gossip heard included.
- **PB96.** Two new hows, `overheard` and `read`.
- **PB97.** A gossip line and a notice are from the ripple, so one ripple is one source however often it is heard.
- **PB98.** A notice is learned when it is posted: it is on the desk that morning.
- **PB99.** The stranger who says a gossip line, when the writer names none, is a shared line of the new `overheard` kind. The lines are drafts for David.
- **PB100.** Three PlotWorld tables; `ripples_on` is shown through its surfaces, the other two hidden.
- **PB101.** One new event, `ripple_placed`.
- **PB102.** What waits for a plot is dropped when it ends.
- **PB103.** A morning notice of a ripple's is its own paper, `plot_notice`, so a slip's ignored word (`plot_word`) reads as before.

## 11. Lines (drafts for David)

The `overheard` lines, plain narration of who is talking, place first:

- "Two drovers by the door, talking low."
- "A carter at the counter end, waiting on his change."
- "A woman at the counter end, a basket on her arm."
- "An old man by the fire, telling whoever sits near."

## 12. Done when

- The touched tests pass (when David allows them to be run), and the golden masters are unchanged.
- The README's status table, PB89 to PB103 and the rules left open are written; `ripple.md` and `writing-a-plot.md` say P5 is built.
