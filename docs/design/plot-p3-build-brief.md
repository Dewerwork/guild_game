# Plot Build Brief: Plot Quests at the Desk (P3)

9 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P3 of `plot-content-requirements.md` (draft 2, 9 December, pull request #77) into work. P3 is where a plot first reaches the player: its slips come to the desk as quests, a party's result sets the plot's flags and tracks, the debrief is told in the slip's own words, and what the party noticed goes into the clerk's case notes. It also brings in everything draft 2 added for the first written plot, The Drive (87 jobs, in the project's drafts), so that the drafts can be converted into game files once this lands.

It was checked against the code at `143a1ba` (pull requests #75 and #76 merged). It follows the P1 and P2 brief (`plot-build-brief.md`) in form, and its decisions continue that brief's numbering from PB41 (section 16). Requirement ids in brackets, such as (RES-5), point at the requirements. Where this brief takes a side on something the requirements leave open, it says so and lists it in section 16, so David can overrule it before the build starts. Section 17 holds his answers to its four questions (9 December).

---

## 1. What this delivers

When the four pull requests here are merged:

- **A plot's slips come to the desk.** On the morning a posted beat appears, each of its slips walks in as a client, before the ordinary intake. The clerk interviews, rates, haggles, posts and sends them as any quest. An observed beat's slips come in once the clerk learns one of its facts (QST-4).
- **The client is whoever the slip names:** a townsperson, a member of staff (Jory Brask, Thava Sorn) or someone seen only once (QST-1). Their patience is the slip's, in words (desperate, urgent, ordinary or brisk). The reward is the going rate for the rank the client claims (QST-6).
- **A party's result moves the plot.** The tier and the disruption condition pick the band (RES-1); the band's flags, track changes, awareness and agent status are applied when the debrief is given (RUN-11). A slip nobody took has a line the player hears (RUN-9a). A job can fall through (RES-5).
- **The debrief is the slip's own.** The ending for the band, picked by the party's temperament when it went badly (DEB-7); the harm; what is wrong; what should happen next. The slip's "answers when asked" join the debrief's questions, said by whoever in the party could notice, or in a vaguer line when nobody could (DEB-3).
- **The clerk keeps case notes.** Each fact learned goes onto a new page of the tracking book, grouped by place, with how sure it is, who said it and when (FCT-5). Facts go stale when their flag is set (FCT-6).
- **The hall talks about it.** A band may carry hall talk, and a plot may carry talk for set days (DEB-8, EFF-7): a stranger's line, heard at the counter end of the hall.
- **Lines change with what happened earlier** (section 9.7, VAR-1).
- **During a plot, the ordinary intake keeps to the plot's quiet days,** and quests that retell the plot's events are held back (RUN-13).
- **A missed cause can be reached later.** A hollow result leaves its cause open; the clerk can send a party there with a first, small custom quest (CAU-1 to CAU-5).
- **Nothing changes without plots.** With no files in `data/plots/`, the game plays exactly as today and both golden masters are unchanged (LOD-4).

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q`. Branch from it for each pull request.
- **Read first:**
  - `plot-content-requirements.md` (draft 2), all of it; sections 4, 5, 7.3, 7.4, 8, 9 and 15 to 18 are this brief's.
  - `plot-build-brief.md`: sections 3 (house rules), 5 (shared pieces), 6.7 (slips), 11 (`PlotWorld`), 12 (the runner), 14 (the fixture), 17 (PB1 to PB40) and 21 (where the debrief text goes).
  - `docs/content/beat.md`, `plot.md` and `writing-a-plot.md`.
  - The project document `claude/plot-writing-rules.md`, section 6 (the game pass), and one draft job end to end (`claude/the-drive-month-3-draft.md`, job 2, "The missing on the Brindle road"), to see every part this brief must carry.
  - In `sim/`: `plots.gd`, `plot_content.gd`, `plot_checks.gd`, `plot_world.gd`; `quest.gd` (`from_def`, `client_block`, `FIELD_KINDS`, `SAVE_SKIP`); `desk_visits.gd` (`open_desk`, `receive_slips`, `expire_quests`, `tire_clients`, `settle_interview`); `interview.gd` (`draw_client`); `simulation.gd` (`dispatch`, `_resolve_party`, `debrief`, `_load_quest`, `_refill_quest_pool`, `mark_dead`, the hall's overheard exchanges near `hall_exchanges`); `journeys.gd` (`word_from_clients`, `settled_result`); `debrief.gd`, `debrief_layers.gd`, `debrief_talk.gd` (`party_questions`, the `pred_` conditions); `hazards.gd` (`strength`); `road_notes.gd` (the model for a page in the tracking book); `clerk_knowledge.gd`; `trip_events.gd`; `loot.gd`; `visibility.gd`.
  - In `ui/`: `desk/tracking_book.gd`, `hall_scene.gd` (`_show_overheard`), `main.gd`.
  - In `tests/`: `plot_helpers.gd`, `test_plot_runner.gd`, `test_plot_checks.gd`, `test_plot_scramble.gd`, `test_plot_save.gd`, `test_plots_absent.gd`, `test_no_content_ids.gd`, `test_ui_allowlist.gd`.
- **The fixture changes first** (section 12). Every later pull request tests against it.

## 3. House rules this work must keep

All of section 3 of the P1 and P2 brief holds. In particular, and new for P3:

1. **No content id in code** (CON-1). The four temperaments, the four patience words, the band and ending names and the line fields are the shape's own words and may be in code; no plot, beat, slip, fact, flag, place or person id may.
2. **Quest and Party gain no saved variable** (PB49). A plot quest's plot, beat and slip come from its `def_id`; everything else P3 keeps about it lives in `PlotWorld`, saved only once a plot has started. So a game with no plots has the same snapshot as today, and neither golden master moves.
3. **Nothing new is offered to the player without a plot.** The random player that plays the golden campaigns picks from what the views offer. Every new choice (the case notes page, the custom quest form, a slip's questions in a debrief, a passing line in the hall) appears only once a plot has put something in front of the clerk (PB61).
4. **New randomness keys off the plot stream** (plot build brief 5.3): `fell:<quest id>:<attempt>` for falling through, `harm:<party id>` for the harm phrase, `passing:<day>` for which passing lines are up.
5. **The screen reads only the view functions.** Case notes, passing talk and the custom form are new keys of `view()`, each shown on the screen only when not empty.
6. The README's status table and "Rules the brief left open" are kept in each pull request. Content is marked `"draft": true`.

## 4. What the code does differently from the requirements, and how this brief settles it

| # | The requirements assumed | The code at `143a1ba` | This brief |
| --- | --- | --- | --- |
| R17 | Slips become quests like any other (QST-1) | A quest is rebuilt on load from `data.quest_def(def_id)` (`Simulation._load_quest`); a slip is no quest file | A plot quest's `def_id` is `plot:<plot>:<beat>:<slip>`; `_load_quest` builds it with `Quest.from_slip` (7.1) |
| R18 | The reward comes from the export (QST-1), and is the going rate (QST-6) | Ordinary rewards are written per quest: at the median, F 100, E 200, D 400, C 800 | The slip's `reward` is retired; the game pays the going rate for the claimed rank, from `quests.going_rate` (PB48) |
| R19 | Patience is named by every quest (INT-8, P4) | Patience is drawn from `interview.patience_min` to `max` | P3 gives plot slips their named patience, in words; ordinary quests follow in P4 (PB47) |
| R20 | Hall talk is overheard in the hall (DEB-8, EFF-7) | Overheard talk is an exchange between two adventurers at a table (`hall_exchanges`) | A new kind of line, **passing talk**: one stranger's words at the counter end of the hall, heard like an exchange (PB59) |
| R21 | A temperament fits a party (DEB-7) | Temperament is six scores from 0 to 100 (`Person.temperament`) | Undisciplined uses Q4's existing `temperament.undisciplined_at` (40); for the other scores, low is below a new `temperament.low` (35) and high at least `temperament.high` (65); section 8.4 |
| R22 | Observations have temperament versions `bold`, `cautious`, `chatty`, `reserved` (P1 shape) | Nothing says which scores those are | Bold is high courage, cautious low courage, chatty high sociability, reserved low sociability (PB46) |
| R23 | Facts are clerk records (FCT-2) | `ClerkKnowledge.entries` hold event facts by id; plot facts have no event | Known plot facts are a clerk table of their own in `PlotWorld`, `known` (PB57) |
| R24 | A party covers a tag (RES-3) | Q4 measures it: `Hazards.strength(tag, layer, standing, pools, ...)`, 0 for not at all | The disruption's tags are covered when that strength is 1 or more on the main layer (PB55) |
| R25 | The debrief's questions gain the slip's topics (DEB-3) | The debrief's choices are a fixed graph (`data/dialog/debrief.json`) | "Tell me about the job" gains one choice per asked observation, built in code from the slip, as `HallTalk.topic_choices` builds a chat's topics (8.5) |
| R26 | Custom quests exist (CAU-5, regional map M9) | Nothing | A first form: a place, a kind, a party (section 10) |
| R27 | The campaign is seven months (RUN-14) | Six | Not in P3: set with the Drive's content, which needs it (PB66) |

## 5. Shared pieces

### 5.1 New files

| File | Class | Pull request | Holds |
| --- | --- | --- | --- |
| `sim/plot_desk.gd` | `PlotDesk` | 2 | Slips to quests, posting, the ordinary pool during a plot, ignored and falling through |
| `sim/plot_results.gd` | `PlotResults` | 3 | The band, applying it, the debrief in parts, facts learned, passing talk, notices |
| `sim/plot_lines.gd` | `PlotLines` | 1 | A line and its variants: `PlotLines.say(line, world)`, `PlotLines.texts(line)` for the checks |
| `sim/case_notes.gd` | `CaseNotes` | 3 | Facts the clerk knows, their confidence and staleness, the page's view |
| `sim/causes.gd` | `Causes` | 4 | Open causes, the custom quest, its result |
| `data/events/plot_*.json` | | 2 to 4 | The new event types (11) |

`Plots` stays the runner. Each new file takes `sim: Simulation` in static functions called from `Plots`, `DeskVisits`, `Simulation.dispatch` and `Simulation.debrief`, as `Plots` does, so no declaration loop forms (CON-7).

### 5.2 The switch

The existing `plots.enabled`. Everything here runs only while a plot runs or has run (`sim.plot_world != null`); with no plots, every new call returns at once.

### 5.3 Where `Simulation` and the desk are touched

| What | Where | PR |
| --- | --- | --- |
| A plot quest rebuilt on load | `_load_quest`: a `def_id` beginning `plot:` goes to `Quest.from_slip` | 2 |
| Plot clients first | `DeskVisits.open_desk`: `PlotDesk.receive(sim)` before `receive_slips` | 2 |
| The ordinary pool | `_refill_quest_pool` skips withdrawn quests; `receive_slips` skips days that are not pool days | 2 |
| A plot quest leaving unsent | `expire_quests`, `tire_clients`, `settle_interview`: no change; the window decides (7.4) | 2 |
| Falling through | `dispatch`: before `_resolve_party`, `PlotDesk.falls_through(sim, quest)` | 2 |
| Facts at dispatch | `dispatch`: `PlotResults.note_dispatch(sim, quest, party)` | 3 |
| The band and the debrief | `debrief`: `PlotResults.settle(sim, party, quest, outcome)` after `TripEvents.write`; `Debrief.build` takes the plot parts | 3 |
| Word that the job is done | `Journeys.word_from_clients`: `PlotResults.settle_by_word` | 3 |
| Marked dead | `mark_dead`: the band for a party that never came back is applied as `loud_failure` | 3 |
| Appraisal | the Magic Room's appraisal: `CaseNotes.appraised(sim, item)` | 3 |
| Passing talk | the hall's morning, beside the overheard exchanges | 3 |
| Views | `view()` gains `case_notes`, `passing`, and later `custom` | 3, 4 |

## 6. Pull request 1: the shape of draft 2

No behaviour; the content's new fields, their checks, the templates, the fixture. Every new field has a default the export writes, so a file without plots is unchanged.

**Format.** Files stay `"format": 1`. Nothing has been exported, the fixture is the only content, and it changes in this pull request (PB41).

### 6.1 Lines and their variants (VAR-1)

Every field this brief calls a **line** is a string, or an object:

```json
{"text": "", "variants": [{"requires": [], "excludes": [], "text": ""}]}
```

The first variant whose flags hold is said, otherwise `text` (PB42). The lines are: a slip's `client_text`, every ending, harm, concern and next; an observation's `line`, `unnoticed` and temperament versions; the `ignored` line; hall talk; and, ready for P4 and P7, interview answers, finale reports, wave hall lines and finale results. In `PlotContent.SHAPES` they are the kind `line` (one) and `lines` (a list). `PlotLines.say(line, world)` picks the text; `PlotLines.texts(line)` gives every text of it, for the checks.

### 6.2 The slip

Changed and new fields, against the blank in `docs/content/beat.md`:

```json
{
  "client": "townsperson or staff id, or {\"name\", \"about\"}",
  "reward": "(retired)",
  "region_place": "",
  "fell_through": {"chance": 0, "requires": []},
  "interview": {"patience": "ordinary", "questions": []},
  "observations": [{"fact": "", "skill": "", "level": 1, "mode": "asked", "topic": "", "line": "", "unnoticed": "",
    "bold": "", "cautious": "", "chatty": "", "reserved": ""}],
  "debrief": {
    "endings": {"done": "", "driven_off": "", "went_badly": [{"temperament": "any", "text": ""}],
      "fell_through": "", "turned_back": ""},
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
| `client` | As today, and a staff id may stand in for a townsperson (QST-1). One-off clients keep `{"name", "about"}`, whether passing through or living nearby |
| `reward` | Retired (PB48). The checks name it: `the slip has a reward, which is retired; a plot quest pays the going rate for its claimed rank.` |
| `region_place` | A place id from `data/region/map.json`, or `""` (FCT-4a). `place` stays a town place for the desk (`country_round` outside the walls) |
| `fell_through` | `chance`, a percentage drawn at dispatch, and `requires`, flags that make it fall through when all are set at dispatch (RES-5) |
| `interview.patience` | `desperate`, `urgent`, `ordinary` or `brisk` (INT-8; PB47). Questions wait for P4 |
| observation `unnoticed` | What the party says when nobody in it has the skill: the plain facts without the clue, and no fact recorded (DEB-3). Needed on every observation |
| `endings.went_badly` | A list of one or more `{"temperament", "text"}`, `temperament` one of `low_discipline`, `reckless`, `low_empathy`, `any` (DEB-7). Each temperament once |
| `endings.fell_through` | Needed when `fell_through` has a chance or flags; `""` otherwise |
| `endings.turned_back` | Optional now: `""` uses the shared lines for a party the road turned back (DEB-1) |
| `debrief.ignored` | The line the player hears when nobody took the slip (RUN-9a): `where` is `notice` (the next morning's notices) or `hall` (passing talk, by `who`, "A weaver from Tanners' Row, at the counter") |
| `cause` | `{}`, or a cause (section 10.1) |
| `bands` | The eight, and a ninth, optional: `fell_through` (PB44) |

### 6.3 Bands

Each band gains:

```json
{"hall_talk": [{"who": "", "text": ""}], "agent_status": {}}
```

- `hall_talk`: passing talk heard on the days after the band is applied (DEB-8); `text` is a line.
- `agent_status`: `{agent id: "caught" | "dead" | "gone" | "active"}` (RUN-11). The villain is never an agent here, and `caught` is refused for the villain wherever it appears (VIS-7).
- `loot` keeps its shape. A loot item's fact is learned at **confirmed** when the item is appraised in the Magic Room (DEB-5).

The band `fell_through` is optional; when there, it is a band like any other. When it is not, falling through changes nothing in the plot (PB44).

### 6.4 The plot

`plot.json` gains:

```json
{"pool": [[47, 56], [103, 119], [129, 133]], "withdraws": [], "hall_days": [{"day": 161, "who": "", "text": "", "requires": [], "excludes": []}]}
```

- `pool`: ranges of plot days on which the ordinary intake runs while this plot runs (RUN-13). `[]` means every day, as before. The example is the Drive's three gaps with no wave; the Drive starts on day 1, so its plot days are the game's days.
- `withdraws`: quest ids from `data/quests/` held back while the plot runs (RUN-13).
- `hall_days`: passing talk for a set plot day (EFF-7).
- **A clock track** (DES-4a) needs no new field: a track whose only route is its fallback, with growth that fills it on the plot's night, and which no band, ripple or chase changes. The checks warn if anything names it (PB67).

### 6.5 Facts

A fact gains `region_place` (FCT-4a), as the slip. Case notes group by `region_place` first, then `place`.

### 6.6 The checks (LOD-2)

New rows, numbered on from section 7 of the P1 and P2 brief. Each has a failing fixture in `tests/test_plot_checks.gd` asserting its message.

| # | Check | Message |
| --- | --- | --- |
| S19 | A line is a string or `{text, variants}`; each variant has `text` and at least one flag | `Plot barrow_rising, beat hollin_graves, slip graves, ending done: a variant needs requires or excludes; without either it would always be said.` |
| S20 | Every observation has an `unnoticed` line (DEB-3) | `Plot barrow_rising, beat hollin_graves, slip graves: the observation on cold_marks has no unnoticed line; say what a party without perception would tell, without the clue.` |
| S21 | `went_badly` has one to four entries, each temperament once, from the four words | `Plot barrow_rising, beat hollin_graves, slip graves: went_badly names low_discipline twice; each temperament once.` |
| S22 | A slip that can fall through has the `fell_through` ending | `Plot barrow_rising, beat hollin_graves, slip bells: it can fall through (chance 10) but has no fell_through ending.` |
| S23 | `debrief.ignored` has text; `who` when `where` is `hall` | `Plot barrow_rising, beat hollin_graves, slip graves: the ignored line is said in the hall and needs a who.` |
| S24 | Patience is one of the four words | `Plot barrow_rising, beat hollin_graves, slip graves: patience is 6; it is desperate, urgent, ordinary or brisk.` |
| S25 | `reward` is retired | as 6.2 |
| S26 | A client is a townsperson, a member of staff, or `{name, about}` | `Plot barrow_rising, beat hollin_graves, slip bells: the client osric_pye is not in data/townsfolk/ or data/staff/; give an id, or {"name", "about"} for someone seen only once.` |
| S27 | `region_place` names a place in `data/region/map.json` | `Plot barrow_rising, beat hollin_graves, slip graves: region_place hollin is not a place on the region map.` |
| S28 | `agent_status` names agents of this plot with the four words | `Plot barrow_rising, beat hollin_graves, slip graves: the disrupted band sets absalom_grieve to captured; it is caught, dead, gone or active.` |
| S29 | `pool` ranges are plot days, first no more than last, not overlapping | `Plot barrow_rising: pool range [40, 30] runs backwards.` |
| S30 | `withdraws` names quests in `data/quests/` | `Plot barrow_rising: withdraws q999, which is not a quest in data/quests/.` |
| S31 | `hall_days` have a day from 1, a who and a line | `Plot barrow_rising: hall talk on day 0; plot days start at 1.` |
| S32 | A cause is whole (10.1) | `Plot barrow_rising, beat standing_stones, slip stones: the cause has no done ending.` |
| R12 | Flags read by variants, `fell_through.requires`, `hall_days` and a cause's `closes_on` are set somewhere (R2 widened) | as R2 |

The flag rule R2 of the P1 and P2 brief now also reads variants, `fell_through.requires`, `hall_days` and causes.

**Warnings.** `PlotChecks.WAITS` drops "quest slips (P3)" and gains "interview questions (P4)" for a slip with any; a band's `hall_talk` and the plot's `hall_days` no longer wait. A slip whose `observations` has no asked entry is a warning: `the party has nothing to answer when asked.`

### 6.7 Templates

`docs/content/beat.md` and `plot.md` take the fields above; `writing-a-plot.md` says what P3 plays (section 1 of this brief) and how to write a line with variants. `test_content_templates` checks the blanks.

## 7. Pull request 2: slips at the desk

### 7.1 A slip becomes a quest

`Quest.from_slip(plot, beat, slip, data, day)`:

| Quest | From |
| --- | --- |
| `def_id` | `plot:<plot id>:<beat id>:<slip id>` (PB49) |
| `id` | the `def_id`; a beat appears once, so there is no month suffix |
| `title`, `client_text` | the slip's; `client_text` is a line, said with `PlotLines.say` as the quest is made |
| `claimed_rank`, `true_rank` | `claimed_rank` and `truth.rank` |
| `visible_tags`, `hidden_hazards` | `truth.visible_tags` (or the true tags that aren't hazards, WB-4); the main-layer hazards' tags |
| `road_hazards` | the travel and return hazards, as `{"tag", "layer"}` |
| `party_size` | `party_asked` (the client's hint is `truth.party_min` to `party_max`, held for the debrief) |
| `distance_days`, `work_days`, `road`, `retrieve` | the slip's and its truth's |
| `reward` | `quests.going_rate` at the claimed rank (PB48) |
| `deadline_days` | the slip's, `0` meaning none (`-1` on the quest) |
| client | a townsperson by `client_block`; a member of staff by a new `Quest.staff_block`: `{"name": their name, "about": their post}` (PB62); or the block |
| `rumour_lines` | `rumours` |

Nothing of this is saved on the quest: on load, `_load_quest` sees `plot:` and calls `Quest.from_slip` again with the plot, beat and slip it names. A slip whose plot is no longer in the data is dropped on load, with a line in the log.

### 7.2 Posted and observed

- **Posted (QST-4).** On the morning a posted beat appears (`Plots` step 6), each of its slips is made a quest and added to the intake, after the morning's windows have closed and before the ordinary slips (`PlotDesk.receive`). Its client is drawn by `Interview.draw_client` with the slip's patience (PB47), and greets as `Clients.at_intake` says. Plot clients don't count against `intake.max_slips_per_day` (PB50).
- **Observed.** The beat appears and its window starts (PB24). Its slips come to the desk on the first morning after the clerk learns any fact of the beat (section 9), and the window, if it closes first, resolves them as ignored.
- **Ripple entry and visits** are unchanged (P5, P6).

### 7.3 The ordinary pool during a plot (RUN-13)

- **Pool days.** While a plot runs and its `pool` is not empty, `receive_slips` posts ordinary slips only on days inside one of its ranges. Plot clients come whatever the day.
- **Withdrawn quests.** `_refill_quest_pool` leaves out the running plot's `withdraws`. When the plot ends, they come back at the next month's refill (PB63).
- The weekly quota is unchanged; a plot quest counts toward it as any quest does.

### 7.4 Leaving unsent

A plot quest that leaves the desk or the board without being sent (turned away, walked out, expired) waits for its beat's window. When the window closes, every slip of the beat that was never dispatched resolves as ignored, as in P2 (PB52). A slip sent at least once never resolves as ignored.

### 7.5 The ignored line (RUN-9a)

When a slip resolves as ignored, its `debrief.ignored` line is said:

- `notice`: the next morning, a notice of type `plot_word`, with the line and the slip's title, shown with the other morning notices;
- `hall`: passing talk for the next `plots.passing_days` days (8.7).

### 7.6 Falling through (RES-5)

When the clerk dispatches a plot quest, before anything is stamped, it falls through when its `fell_through.requires` flags are all set (and there is at least one), or on its `chance`, drawn on the plot stream (`fell:<quest id>:<attempt>`). The job is called off before the party leaves (David, 9 December; PB54):

- The party is not sent. Nothing is stamped, no kit is lent, and the members stay where they are.
- Word comes to the desk at once: the `fell_through` ending, said in the talk view by whoever brings it (the client, or for a one-off client "a boy with a message from" them), and kept as a `plot_word` notice for the day. `dispatch` returns it in place of a party id.
- The quest closes: status `EXPIRED` for the books, off the board, and the week's `expired` count, as a slip that lapsed (the requirements say it closes and leaves the board).
- The client's view of the guild doesn't move: `Clients` and `Repute` are not told.
- The `fell_through` band, if written, is applied there and then (8.3).

### 7.7 Tests

`test_plot_desk.gd`: a posted beat's two slips at the desk on its morning, before ordinary clients, and not counted against the day's slips; a staff client and a one-off client; patience by word; the going rate; a plot quest saved and loaded at the desk, on the board and away; an observed beat posting the morning after a fact is learned; pool days and withdrawn quests, and their return after the plot; a turned-away slip ignored when its window closes, not before; the ignored line as a notice and as passing talk; falling through by chance and by flags, the party never sent and nothing stamped, the word at the desk, the client's view unchanged.

## 8. Pull request 3: the result, the debrief and the case notes

### 8.1 At dispatch

`PlotResults.note_dispatch` keeps, in `PlotWorld.quests[quest id]`, the plot facts the clerk knows at that moment (RES-3: the clerk briefs the party with what is known) and the attempt.

### 8.2 The band (RES-1, RES-2)

At the debrief, from the main tier and the disruption condition:

| Tier | Condition met | Not met |
| --- | --- | --- |
| Triumph, clean success | `disrupted` | `hollow` |
| Costly success | `costly_disrupted` | `costly_hollow` |
| Retreat, bad failure | `repelled` | `repelled` |
| Disaster, wipe-out | `loud_failure` | `loud_failure` |
| Turned back on the road | `turned_back` | `turned_back` |
| Fell through (at dispatch, 7.6) | `fell_through` | `fell_through` |

The condition holds when all three parts do (RES-4: an empty condition means every success disrupts):

- **facts:** every fact in `disruption.facts` was known at dispatch (8.1);
- **tags:** every tag in `disruption.tags` is covered by the party on the main layer, `Hazards.strength` 1 or more (PB55);
- **item:** when `disruption.item` is not empty, the quest is a retrieval and its way home was done (LAY-8).

A completed trip whose return was late (`late`) keeps its tier's band; the client's not paying is the quest's business, not the plot's.

### 8.3 Applying it (RUN-11)

`PlotResults.settle` at the debrief, `settle_by_word` on the day word comes for a party that never returned, and `mark_dead` for a party marked dead with the job not done (`loud_failure`, PB56). Each applies the band once per dispatch:

- flags, track changes and awareness, as P2's `_resolve_ignored` (moved to `PlotResults.apply_band`, which both call);
- `agent_status`, into `PlotWorld.agents`;
- the band's `loot`, added to the party's loot for haggling, evidence and plot items held back from sale (DEB-5);
- `hall_talk`, as passing talk from the next morning (8.7);
- one `beat_resolved` event, as P2's, with the band.

**Repelled and turned back** send the quest back to the board as today (`back_on_board`); their band applies, and a later party may settle it again with another band (PB53). Every other band closes the slip.

### 8.4 The debrief in parts (DEB-1)

For a plot quest, `Debrief.build` writes its opening from the slip in place of the generic gist, spoken by the party's lead, in order:

1. **A death first,** in the shared wording.
2. **The ending:** `PlotContent.BAND_ENDING`, said with `PlotLines.say`. (A job that falls through has no debrief: its ending is said at dispatch, 7.6.) For `went_badly`, the entry for the party's temperament (below). A turned-back party with no written `turned_back` ending uses the shared lines, as an ordinary quest.
3. **The harm,** if anyone was hurt: the game's shared sentence with one of the slip's `harms`, drawn on `harm:<party id>`.
4. **The concern:** `undone` in the disrupted bands, `unfinished` in the hollow ones, the only one when the slip has one; none after a failure (DEB-2).
5. **What should happen next:** the `next` of the concern's name, or `failure` after any other ending.
6. **Volunteered observations** (8.5).

With `resolution.layers` on, the three parts of Q9 follow as today; the opening replaces only the gist. With them off, the opening is all of it.

**Which bad ending (DEB-7).** Each member is low discipline when `discipline` is below `temperament.undisciplined_at` (40, as Q4 counts it), reckless when also `courage` is at least `temperament.high` (65), and low empathy when `empathy` is below `temperament.low` (35). For each written entry but `any`, count the members it fits; the entry fitting most is said, ties to the first written. When none fits anyone, the `any` entry, else the first (PB45). Words only: nothing about the trip changes.

### 8.5 Observations (DEB-3)

- **Who noticed:** the member alive and back with the highest rating in the skill (field skill or attribute), at or above `level`; ties to the lead, then to the order sent. Nobody qualifying: the `unnoticed` line, said by the lead, and no fact (PB43, DEB-3).
- **The words:** the member's temperament version if written (PB46: bold, then cautious, chatty, reserved, the first that fits), else `line`.
- **Volunteered** ones are said at the end of the opening; **asked** ones become choices under "Tell me about the job", each once, with the observation's `topic` as the clerk's words ("Ask what is on the tops." becomes "What is on the tops?"; the export writes the topic as the question, 18). A party that never reached the job has none.
- **A member who holds back** (DEB-4, `DebriefTalk.tells_true` false) keeps a volunteered observation until it is asked, when its topic is on the list.
- The fact is learned at **reported**, from that member (9).

### 8.6 The client hears

DEB-9: the trip's events are written by `TripEvents.write` as for any quest, so the client remembers, the party remembers, and the hall's news carries it. The plot's ids and facts are never in those events' facts (the scramble test, 13). A townsperson client with a tie to an adventurer (`ties`) makes that adventurer ask for the job (`DeskVisits.wanted_quest`), and a band other than `disrupted`, `costly_disrupted`, `hollow` or `costly_hollow` lowers their morale by `plots.tie_morale` (PB68).

### 8.7 Passing talk

A stranger's line heard in the hall: a band's `hall_talk`, a plot's `hall_days`, or an ignored line said in the hall (PB59).

- `PlotWorld.passing`: `[{"from_day", "until_day", "who", "text", "heard": false}]`. Hall talk from a band is up from the next morning for `plots.passing_days` (3) days; `hall_days` on its plot day only.
- `view()["passing"]`: the lines up today and not yet heard, at most `plots.passing_per_day` (2), oldest first.
- The hall shows a mark at the counter end for each, as `_show_overheard` shows a table's. Clicking it plays the line in the talk view, `who` as narration and `text` as their words, and marks it heard. Recorded in `ClerkKnowledge` as `overheard`, with the words.
- Passing talk is never a fact: a line that should teach a fact does it through an observation or, in P4, an interview answer (DES-5).

### 8.8 Notices

- `plot_word` (7.5).
- **FIN-2:** on the morning the finale is set, if the clerk knows a warning fact, a notice with that fact's text.

### 8.9 Tests

`test_plot_results.gd`: every row of 8.2, each part of the condition alone; flags, tracks, awareness and agent status applied once; repelled back on the board and settled again; word and marked dead; loot with a fact confirmed on appraisal. `test_plot_debrief.gd`: the parts in order with a death first; each ending; the bad ending for a reckless, an undisciplined and a cold party, and `any`; the harm phrase; concerns and next lines by band; an observation noticed by the best member, its temperament version, and the `unnoticed` line with no fact learned; asked observations as choices, once each; a member holding back; variants picked by flags. `test_passing_talk.gd`: band talk for three days, a hall day on its day only, two a day, heard once.

## 9. Facts and the case notes

### 9.1 What the clerk knows (FCT-2, FCT-3)

`PlotWorld.known`: `{fact key: {"how", "from", "day", "confidence", "sources": [from ids], "stale": false}}`, a clerk field (PB57). The fact key is `plot/fact`, or `villain/fact`.

`CaseNotes.learn(sim, key, how, from, confidence)`:

- a new fact is recorded at the confidence given;
- the same fact from a source not yet counted goes up one level from hearsay to likely, and from reported to confirmed when two different sources reported it (FCT-3); a lower confidence never lowers it;
- each learning writes `plot_fact_learned` (11), about the clerk.

In P3 facts come from observations (reported) and appraisal (confirmed). Interview answers come with P4, ripples with P5.

### 9.2 Staleness (FCT-6)

Each morning, a known fact whose `stale_after` flag is set is marked stale. The page strikes it through.

### 9.3 The page (FCT-5, SCR-3)

A new page of the tracking book, **Case notes**, after Roads, built as the Roads page is (`RoadNotes.view`): `view()["case_notes"]`, `[]` until a fact is known, and the page only shown when it isn't.

- Grouped by place: the fact's `region_place` named from the region map, else its town `place`, else "Not placed".
- Each line: the fact's text; how sure (hearsay, likely, reported, confirmed, as words); who from and how ("Tamsin Reed, back from Upper Hennet"); and how long ago ("three days ago"). Stale ones struck through.
- Newest first within a place; places by their newest fact.
- Paperwork style: a ruled page, written in the clerk's hand. No colour bars, no icons.

## 10. Pull request 4: causes and the first custom quest

### 10.1 A cause (CAU-1)

```json
"cause": {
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
| `rank`, `tags`, `distance_days`, `road` | The job of dealing with it, for the resolver |
| `condition` | As the slip's disruption: what dealing with it needs, judged as 8.2 |
| `facts` | Fact ids a party sent to **go and look** brings back, at reported |
| `closes_on` | Flags; once any is set, the cause is gone (CAU-3) |
| `endings`, `harms`, `next` | The debrief for a party sent to it, as a slip's, shorter |
| `bands` | `done` (dealt with, condition met) and `failed` (anything else), each a band |

A slip's cause opens when the slip resolves `hollow` or `costly_hollow`, and stays open until `closes_on` or a party deals with it. `PlotWorld.causes`: `{cause key: {"opened", "closed": "" | "dealt" | "gone"}}`.

### 10.2 The custom quest (CAU-5)

A form on the desk, **A request of the guild's own**, in the drawer with the other forms, offered only once the case notes have a line (PB61).

- **Place:** any place named on the case notes page or on a plot slip the clerk has seen (its `region_place`, or its `place` in town). Nothing marks where a cause is (CAU-4).
- **Kind:** go and look, or deal with it.
- **Party:** as dispatch, with the same checks and kit.
- **Cost:** `custom.fee_per_day` (20) copper a day for the whole party, whatever its size, for the days out, from the desk budget, at dispatch (David, 9 December). No client pays. It counts toward the quota when the party comes back having done it, as the regional map requirements decided (8 December).

The quest it makes is a `Quest` with `def_id` `custom:<n>` (its place, kind and the day in `PlotWorld.custom`, so the quest is rebuilt on load). With an open cause at the place, its rank, tags, distance and road are the cause's; without one, an F-rank job with the place's distance (the slip's that named it).

### 10.3 Its result (CAU-2)

- **Go and look,** at a cause: the cause's facts at reported, from the lead, and the debrief says what they saw in the cause's `done` ending. Without a cause: "Nothing out of the ordinary out there," from the shared lines.
- **Deal with it,** at a cause: resolved through the main layer at the cause's rank; `done` when the condition holds and the tier is a success, else `failed`; that band applied, and the cause closed on `done`. Without a cause: the party finds nothing to deal with, and says so.
- A cause gone (`closes_on`) before the party gets there is like no cause: "There was nothing there to find."

### 10.4 Tests

`test_causes.gd`: a hollow result opens the cause, a disrupted one doesn't; go and look brings its facts; deal with it closes the cause and applies its band; a cause closed by its flag; a place with no cause; the form only once a note exists; its cost from the budget, and the quota.

## 11. World state, saving and events

**`PlotWorld` gains,** all saved by the generic serializer, all hidden but `known`, `passing` and `custom`:

| Field | Kind | Holds |
| --- | --- | --- |
| `quests` | now | Plot quest id to `{"facts_at_dispatch", "attempts", "bands"}` |
| `known` | clerk | 9.1 |
| `passing` | now | 8.7 |
| `causes` | now | 10.1 |
| `custom` | now | Custom quest id to `{"place", "kind", "day", "cause"}` |
| `withdrawn` | now | The quest ids held back while the plot runs |

`Visibility.HIDDEN` gains `quests`, `causes`, `withdrawn`; the scramble test changes them. `known` is what the clerk wrote down, so it may show.

**No save version change** (PB49): a game with no plots saves as before, and a version 16 save has no `PlotWorld` with these keys; `Plots.loaded` fills the missing keys with their empties.

**Events,** each about no one but the clerk where it says, every plot fact hidden, as in P2:

| Type | Facts | Clerk |
| --- | --- | --- |
| `plot_quest_posted` | plot, beat, slip | no |
| `plot_fell_through` | plot, beat, slip | no |
| `plot_fact_learned` | plot, fact, how, confidence | knows (the event's words are the fact text, through `file`) |
| `cause_opened` | plot, cause | no |
| `cause_closed` | plot, cause, how | no |

`test_event_types` goes from 79 to 84.

## 12. The fixture

`tests/fixtures/plot_content/` is brought to draft 2 in pull request 1 and grows with each:

- **Every slip:** patience as a word; `reward` gone; `unnoticed` on every observation, and two asked observations on `hollin_graves`'s `graves` (one Perception 1, one Lore 2, so a party with neither gets both vaguer lines); `went_badly` with `reckless` and `any` on `graves`, `low_discipline` alone on `bells`; `debrief.ignored` as a notice on `graves` and in the hall on `bells`.
- **`bells`** has a staff client (`jory_brask`) and `fell_through` with chance 10 and its ending.
- **`mill_lights`**' slip falls through on a flag (`requires: ["hollin_graves_salted"]`).
- **`standing_stones`**' slip has a disruption condition with a fact and a tag, and a cause at `country_round`, `region_place` a real region place, closing on `stones_all_taken`.
- **`drowned_bell`**' slip has a variant on its done ending (`requires: ["hollin_left_alone"]`) and a band setting `absalom_grieve` to `gone`.
- **`barrow_rising`** has `pool` ranges, `withdraws: ["q029"]`, and two `hall_days`.

The P2 runner tests keep their days: nothing above moves a beat.

## 13. Tests across the pull requests

- **Scramble (TST-5):** `test_plot_scramble.gd` adds a plot quest at the desk, one away and one debriefed. Scrambling `quests`, `causes`, `withdrawn` and every unknown fact changes no view. No view holds a plot, beat, slip, flag, track, route or unknown fact id, nor an unknown fact's text.
- **No content ids (TST-6):** the four new source files are checked like the rest.
- **Save and load (TST-4):** `test_plot_save.gd` adds four points: a plot quest at the desk mid-interview, one away, one waiting for its debrief, and a custom quest away.
- **With no plots, nothing changes (TST-2):** `test_plots_absent.gd` unchanged and passing; and a new check that `view()` with no plots has no `case_notes`, `passing` or `custom` key.
- **TST-10,** draft 2's rules, are covered by the tests named in 7.7, 8.9 and 10.4; each test names the requirement it covers.
- **The golden plot (TST-3)** waits for the Drive's content; it plays the fixture for a campaign with the random player sending parties, in `test_plot_played.gd`, as a smoke test: no errors, the plot ends, the case notes have lines.
- Each pull request runs the touched tests, then `--slow`. Pull request 3 touches the debrief, so it runs everything: `-- --all --slow`.

## 14. Tuning

| Key | Game | Brief fixture | PR |
| --- | --- | --- | --- |
| `quests.going_rate` | `{"F": 100, "E": 200, "D": 400, "C": 800, "B": 1600, "A": 3200, "S": 6400}` | same | 2 |
| `interview.patience_words` | `{"desperate": 10, "urgent": 8, "ordinary": 6, "brisk": 4}` | same | 2 |
| `temperament.low`, `temperament.high` | 35, 65 | same | 3 |
| `plots.passing_days` | 3 | 3 | 3 |
| `plots.passing_per_day` | 2 | 2 | 3 |
| `plots.tie_morale` | -8 | -8 | 3 |
| `custom.fee_per_day` (for the whole party) | 20 | 20 | 4 |

## 15. Screens

In the paperwork style (UI direction, 3 December).

- **The intake:** a plot client is like any other. Nothing marks a plot quest anywhere.
- **The debrief:** the opening and its parts as today; the slip's asked topics among the job's questions (SCR-2).
- **The tracking book:** the Case notes page (9.3).
- **The hall:** a mark for each passing line, at the counter end (8.7).
- **The morning notices:** `plot_word` and the finale's warning, in the notices' own wording.
- **The drawer:** the form for a request of the guild's own (10.2), a fixed-size page: place written in by ringing one of a list, kind ticked, party called over as for dispatch, stamped to send.

## 16. Decisions this brief takes

Numbered on from the P1 and P2 brief.

41. **PB41. The format stays 1.** Nothing has been exported; the fixture is the only content and changes here.
42. **PB42. A line is a string or `{text, variants}`,** and the first variant whose flags hold is said. One shape for every line keeps the checks and the export simple.
43. **PB43. An `unnoticed` line records no fact.** Who the clerk sends decides what the clerk learns (DEB-3).
44. **PB44. Falling through has an optional ninth band.** Without it, nothing in the plot moves: the job went away, for good or ill, and the writer says which by writing the band.
45. **PB45. The bad ending fits the most members, ties to the first written; else `any`, else the first.** Undisciplined is Q4's own line (below 40); otherwise low is below 35 and high 65 or more, on the 0 to 100 scale.
46. **PB46. Bold is high courage, cautious low courage, chatty high sociability, reserved low sociability,** tried in that order.
47. **PB47. Plot slips name patience in words now; ordinary quests in P4.** The words map to 10, 8, 6 and 4, against today's draw of 5 to 8. Every client still loses a point overnight.
48. **PB48. The slip's `reward` is retired; the game pays the going rate for the claimed rank.** QST-6 decided the going rate, and a field that must always match a table is a field that can be wrong. The rates are today's medians, doubling each rank.
49. **PB49. A plot quest's `def_id` names its slip, and Quest and Party gain no saved variable.** What P3 keeps about plot quests lives in `PlotWorld`, so no golden master moves and no save version changes.
50. **PB50. Plot clients come before ordinary ones, and don't count against the day's slips.** The plot's days are written; the intake's count is a random draw.
51. **PB51. An observed beat posts the morning after one of its facts is learned.** "Or a party returns from its place" (QST-4) is left out: before the regional map, every country job's place is `country_round`, so it would post every observed beat at once.
52. **PB52. A plot quest that leaves unsent waits for its window to resolve as ignored.** One rule for every way a slip goes unanswered.
53. **PB53. Repelled and turned back go back on the board, and the slip may be settled again;** every other band closes it. Each band applies when it comes.
54. **PB54. A job that falls through is called off before the party leaves** (David, 9 December). Checked at dispatch; the party is not sent and nothing is stamped, and the clerk hears why at the desk.
55. **PB55. A party covers a disruption tag when `Hazards.strength` on the main layer is 1 or more,** as Q4 counts cover.
56. **PB56. A party marked dead with the job not done settles as `loud_failure`.** The town heard something go badly wrong, and nobody came back to say otherwise.
57. **PB57. Known plot facts are a clerk table in `PlotWorld`, not `ClerkKnowledge` entries.** Those hold event facts by id; plot facts have no event and need their own confidence and sources.
58. **PB58. Case notes are a page of the tracking book, after Roads,** shown once a fact is known.
59. **PB59. Plot hall talk is passing talk: a stranger's line at the counter end of the hall,** heard once, up for three days. Overheard exchanges are between two adventurers at a table and can't carry "a weaver from Tanners' Row".
60. **PB60. The ignored line and the finale's warning are morning notices of type `plot_word`;** an ignored line marked `hall` is passing talk.
61. **PB61. Nothing new is offered before a plot puts something in front of the clerk:** the case notes page, the custom form, passing talk and a slip's questions. The random player that plays the golden campaigns then sees exactly what it sees today.
62. **PB62. A member of staff as client says their post as `about`.**
63. **PB63. Withdrawn quests come back at the first month's refill after the plot ends.** The requirements' "if their events haven't happened" waits for a writer to say how a quest knows; no Drive quest needs it, since the five come back after a night that has changed the region anyway. Flagged for David (section 17).
64. **PB64. `pool` ranges and `hall_days` are plot days,** as beat days are (PB9).
65. **PB65. `caught` is refused for the villain wherever a status is set,** as VIS-7 says for visits.
66. **PB66. The seven-month campaign comes with the Drive's content, not P3.** It changes when the campaign ends, so it belongs with the content that needs it; P3's tests set the month count they need.
67. **PB67. A clock track is a track with only a fallback route, and the checks warn if a band, ripple or chase names it.** No new field (DES-4a).
68. **PB68. A tie's morale moves only after a bad band,** by `plots.tie_morale`. A job done well is thanks enough; the client remembers it through the trip's events already.

## 17. David's answers (9 December)

1. **Patience numbers (PB47):** desperate 10, urgent 8, ordinary 6, brisk 4. Accepted.
2. **A job that falls through (PB54):** called off before the party leaves, not a wasted walk. Section 7.6 is written that way. The drafts' "Fell through" endings are in the party's voice, coming back ("We didn't get to Morning Glory Ranch... when we arrived"), so they are reworded as word brought to the desk when the Drive is converted (section 18).
3. **The custom quest's cost (10.2):** 20 copper a day for the whole party, not for each member.
4. **Withdrawn quests (PB63):** they come back after the plot ends, whatever happened. Accepted.

## 18. What the converter must write (step 5)

The Drive's drafts are prose; the converter turns them into the files of section 6. From each draft job:

| In the draft | In the slip |
| --- | --- |
| The heading | `title` |
| The voice card | `writer.voice` (never read) |
| `*Patience: urgent.*` | `interview.patience` |
| "He comes to the desk." and its words | `client_text` |
| The other interview questions | `interview.questions` (P4 reads them); "Opens after" as `after_nodes`; `*(He lies.)*` and **Press him.** as `lie`, `truth` and `gives_pressing` |
| **Done**, **Driven off** | `endings.done`, `endings.driven_off` |
| **Went badly** with `*Temperament: ...*` | `endings.went_badly`, one entry |
| **Fell through** or **Turned back** | `endings.fell_through` or `endings.turned_back`; a job with a Fell through ending gets a `fell_through.chance` (proposed 10) unless the draft names the flag that causes it. A Fell through ending is reworded first, from the party coming back to word brought to the desk before anyone has left ("Reed sends word not to come: the watch has shut the lane on account of snakes."), since the job is called off at dispatch (17.2) |
| "Ways this job hurts people" | `harms` |
| "What is wrong": one line, or "They only did the job" and "They got to the cause" | `concern.unfinished` alone (symptoms), or `unfinished` and `undone` |
| "Answers when asked": the question, `*(Skill N.)*`, the answer and `*(Nobody in the party has it.)*` | an asked observation: `topic` the question without "Ask", `skill`, `level`, `line`, `unnoticed` |
| "What should happen next" | `next.unfinished`, `next.undone`, `next.failure` |
| Hall talk | `hall_talk` on every band but `fell_through`, unless the draft ties it to an outcome |
| A repeat client who says they've been before | a variant on `client_text` |

Plus, from the plot's notes rather than the jobs: the rank, tags and hazards of each job (`truth`); its place and `region_place`; distances from the region map (decisions, section 4); the disruption condition and cause for the jobs that can be undone at their cause; bands' flags and track changes; the plot's `pool` days (days 47 to 56, 103 to 119 and 129 to 133) and `withdraws` (q029, q034, q039, q041, q047); the 14 new townsfolk sheets (decisions, section 5); and `calendar.months_in_campaign` 7 (PB66).

## 19. Pull requests

Four, into `claude/pensive-gauss-91me3q`, each leaving the game playable, every test passing headless, and both golden masters unchanged.

1. **The shape of draft 2.** `PlotLines`; the new fields in `PlotContent.SHAPES`; checks S19 to S32 and R12; warnings; templates; the fixture. README: the status row ("Plot stage P3, part 1"), PB41 to PB48.
2. **Slips at the desk.** `PlotDesk`; `Quest.from_slip` and `staff_block`; `_load_quest`; posting, observed entry, pool days and withdrawals, leaving unsent, the ignored line, falling through; `quests.going_rate`, `interview.patience_words`; two event types; tests of 7.7. README: PB49 to PB54, PB60, PB62 to PB64.
3. **The result, the debrief and the case notes.** `PlotResults`, `CaseNotes`; the band, applying it, the debrief in parts, observations, ties, passing talk, notices, facts and their page; one event type; tests of 8.9 and 9; the full run. README: PB55 to PB59, PB61, PB65 to PB68, the tuning table.
4. **Causes and the first custom quest.** `Causes`; the form; two event types; tests of 10.4. README: the status row ("Plot stage P3: done").

## 20. Not in this brief

The written interview: questions, follow-ups, mood answers and lies, and patience for ordinary quests (P4). Ripples (P5). Visits and chases (P6). The finale night, its entry scenes and the guild master (P7). Recon (P9). World effects (P10). The clerk's map (P11). The Drive's own files, the 14 townsfolk sheets and the seven-month campaign (step 5).

## 21. Done when

- Every test passes headless, read from the totals, and both golden fixtures are unchanged.
- With no files in `data/plots/`, the game plays exactly as today.
- With the fixture copied into `data/`: the Hollin sexton walks in on a day from 8 to 12 with two slips; a party sent with someone who has Perception comes back and says what it saw, and the case notes page has its first line; a party without it says less, and the page stays empty; the standing stones job done without knowing the fact comes back hollow, says there was more to do, and a request of the guild's own to that place deals with it.
