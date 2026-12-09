# Plot Build Brief: Loading and the Runner (P1 and P2)

8 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns `plot-content-requirements.md` (draft 1, 6 December) into work for its first two stages: P1, loading and checking the villain and the plots, and P2, the runner that plays a plot underneath the ordinary job without the clerk seeing any of it. It was checked against the code at `f885d80` (pull request #69, Q9). Where the requirements leave a detail open or mark it [P], this brief takes a side and lists it in section 17 (PB1 onward), so David can overrule it before the build starts. Section 18 takes the requirements' open questions that P1 or P2 depend on.

Requirement IDs in brackets, such as (RUN-8), point at `plot-content-requirements.md`. Q1 to Q9 are the quest resolution stages (`quest-resolution-build-brief.md`).

**One change since the requirements were written (David, 8 December):** drawn art is cut. The villain and the agents get a code-drawn figure from `ui/art/figures.gd` and a stand-in portrait made from it, as the staff have, in place of VIS-2's portrait and sprite and WB-7's ids (PB30).

**David's answers (8 December):** he approved the brief. Awareness is a percentage (N1; PB18 is rewritten); a fallen place stays fallen for now (N2; PB25 stands); and the slow fixture is recorded again first, in a pull request of its own (S1; section 20).

---

## 1. What this delivers

When both pull requests here are merged:

- **The game reads the workbench's output.** A villain in `data/villains/`, and plots in `data/plots/<id>/`, each with its facts, beats, ripples and finale, load like the rest of `data/`.
- **Bad content is caught with a message an author can act on.** `GameData.validate()` repeats the workbench's checks (LOD-2), so a hand-edited file is caught too. Content that names a system not built yet loads and is listed by `GameData.warnings()` with what it waits for (LOD-3). A villain or agent whose name is taken by someone in the game is refused (NAM-2).
- **The quest field `threat` is gone.** Quests made from plots will carry `plot`, `beat` and `slip` (P3), and the old threat page is retired (NAM-3).
- **Writers have templates.** Blank records and a how-to for villains, plots, facts, beats, ripples and finales in `docs/content/`.
- **A plot runs underneath, invisibly.** With `plots.enabled` on and a plot in `data/plots/`, the first plot starts on day 1. Its routes change as flags block them and as the deadline passes, its tracks grow each week, its stages turn, its beats appear on their drawn days, and its quest beats resolve as ignored when their windows close, since nobody can take them yet. When its tracks are full the finale is set; a stand-in night plays it as if the clerk sent nobody (P7 replaces it); the plot ends, is written into history, and the next plot starts after its gap.
- **The writer can watch it.** F3 gains a plot page: tracks and their sources, active routes, the stage, beats fired and pending, flags, awareness.
- **Nothing changes for the player.** No view shows a track, a route, awareness, a flag or a fact. With no files in `data/plots/`, the game plays exactly as today and both golden masters are unchanged (LOD-4).

## 2. Where to start

- **Base branch:** the repository's default branch, `claude/pensive-gauss-91me3q` (ignore `main`, which is stale). Branch from it for each pull request.
- **Read first:**
  - `plot-content-requirements.md` (draft 1), all of it; sections 3 to 7, 14, 16 and 18 are this brief's.
  - `docs/design/architecture.md` §2.1 (World tables, owners, hidden fields) and §6 (budgets; no declaration loop reaching `Simulation`).
  - `docs/design/full-build-plan.md` §1.1 (house rules).
  - The README's status table, "Rules the brief left open", "The golden master", "The slow test" and "Saving".
  - In `sim/`: `game_data.gd` (`load_default`, `from_parts`, `read_records`, the `record_files` loop, `validate`, `_validate_record_files`, `warnings`), `roads.gd` and `places.gd` (the model for a validator: `FIELDS`, `OTHER_FIELDS`, plain-word messages), `staff_story.gd` (`WAITS_FOR`, `waiting`), `quest.gd` (`OTHER_FIELDS`, the `cause` and `threat` check), `onboarding.gd` (`laid_out`, `saved`, `loaded`: the pattern for state that exists only in some campaigns), `simulation.gd` (`MORNING_STEPS`, `NIGHT_STEPS`, `WEEK_END_STEPS`, `end_day`, `_write_event`, `save_extra`, `load_extra`, `FIELD_KINDS`, `SAVE_SKIP`), `event_log.gd` (`RECORD_KEYS`, `validate`), `save_file.gd` (`VERSION`, `steps`), `save_state.gd`, `visibility.gd`, `debug_view.gd`, `debrief_layers.gd`.
  - In `ui/`: `debug_overlay.gd`, `debug_text.gd`, and `main.gd` (`toggle_debug`).
  - In `tests/`: `test_no_content_ids.gd`, `test_scramble.gd`, `test_field_kinds.gd`, `test_snapshot_complete.gd`, `test_save_file.gd`, `test_golden_campaigns.gd`, `test_event_types.gd`, `test_content_templates.gd`, `test_data.gd`, `test_modules.gd`, `helpers.gd`, and `tools/golden.gd`.
- **Q9 is merged.** Three-part debriefs are in (`DebriefLayers.parts`). Section 21 says where P3 will write a plot quest's debrief text.
- **Found while reading: the slow fixture is stale today.** `tests/fixtures/golden_year_at_scale.json` was last recorded at town pull request 8. Its settings lack `resolution.*`, `roll.max_drops_tier` and `sheet.field_min`, which `Golden.SETTINGS` has held since Q2 and Q3, whose commits said "The slow year at scale is not recorded again here". Run at `f885d80` (`tools/run_tests.gd -- --file=tests_slow/test_golden_year_at_scale.gd --slow`, 9m38s), 3 of its 6 tests fail: the settings differ, the year ends differently in 51 keys, and it plays differently from day 1. This is not plot work, but it decides whether "both golden masters unchanged" can be shown with `--slow` (section 18, question S1).

## 3. House rules this work must keep

Section 1.1 of `full-build-plan.md` holds, in full. In particular:

1. `sim/` is plain GDScript with no nodes, testable headless.
2. **New randomness has its own generator,** seeded from the simulation seed and a key, never the main generator (CON-4; 5.3).
3. **The switch.** The runner sits behind `plots.enabled`, which `tests/fixtures/tuning_brief.json` leaves off, so every existing test passes unchanged; new tests turn it on through `Helpers.brief_tuning(overrides)`. `data/tuning.json` turns it on in P2; with no plot content that changes nothing, and a test proves it (15.8).
4. **The golden masters do not move.** Neither pull request records `tests/fixtures/golden_campaigns.json` or the year at scale again. Plot state is saved only once a plot has started (11.6), so a game with no plots has the same snapshot, and the same digests, as today.
5. **No content id in code** (CON-1). No villain, agent, plot, beat, slip, fact, flag, track, route, stage, ripple, part, wave, result or lesson id appears in `sim/` or `ui/`. Code reads the shapes and the flags' names as data.
6. **New simulation work goes in new files** (5.1). `Simulation` is 82 lines under `test_simulation_size`'s limit; it gains only two variables, three thin clock steps, a line in `save_extra` and `load_extra`, and a key in `debug_view`.
7. **The screen reads only the view functions** (`test_ui_allowlist.gd`). Plot state reaches only `debug_view()`, read by F3 and tests.
8. **Everything is saved** and survives the round trip; every new variable declares its field kind (CON-5).
9. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`, and in the `tuning` of the module whose tests read them. New source and test files get a place in `tests/modules.json`.
10. Tests are GUT tests, run headless with `tools/run_tests.gd`. Read the summary's totals and its FAILED, DID NOT RUN and PROBLEM lines; do not trust the exit code.
11. The README is kept current: its status table and "Rules the brief left open" in each pull request. Design documents use no em or en dashes. Content written here is marked `"draft": true` for David.

## 4. What the code does differently from the requirements, and how this brief settles it

| # | The requirements assumed | The code at `f885d80` | This brief |
| --- | --- | --- | --- |
| R1 | Folders load "like the other one-record-per-file folders" (LOD-1) | `GameData.read_records` reads one flat folder. A plot is a folder of files with two subfolders | A loader of its own, `PlotContent.read` (6.1), reports each file by its path, as `_validate_record_files` does |
| R2 | "Read-only after load" (LOD-1) | Content dictionaries are plain dictionaries; nothing marks them read-only | The loaded plot records are made read-only all the way down, and a test checks a played plot leaves them as loaded (PB2) |
| R3 | The validator refuses names matching `data/cast/`, `data/staff/` or `data/townsfolk/` (NAM-2) | Names also live in `data/adventurers.json` (the starting six) and `data/desks.json` (the other desks' clerks) | All of them are checked (9.1) |
| R4 | The quest field `threat` is reserved and unread (NAM-3) | All 73 quest files (48 in `data/quests/`, 25 in `data/onboarding/quests/`) carry `"threat": ""`; `Quest.validate` requires it to be `""`; `test_content_templates` requires `threat.md` to say "not loaded yet" | P1 takes the field out of every file and `OTHER_FIELDS`, with a message for anyone who writes it again, and retires the page (9.2) |
| R5 | Threats are not mentioned elsewhere | Three staff beats wait for `"threats"` (`StaffStory.WAITS_FOR`); `data/return_trouble.json` has a `threats` list; roads have `raised_by` and `RoadNotes.raise` for "a threat raising a road" | They stay as they are in P1 and P2: they are hooks for later stages (the staff beats for P3 onward, roads for P10). The stage that first uses each renames it to plots |
| R6 | A visitor gets a portrait and a sprite (VIS-2, WB-7) | Drawn art is cut. People are drawn by code: the `GRIDS` of `ui/art/figures.gd` and a stand-in portrait built from the figure, as the staff's records name a `figure` | Villain and agents name a `figure` (PB30). `sim/` cannot read `ui/`, so the validator checks only that it is a name; a test checks it is one of those `GRIDS` |
| R7 | Every change to a World table writes an event (WLD-2) | `Simulation._write_event` writes events for people; an event with no people forms no memories and, with `clerk_knows` false and no `file`, never reaches the clerk | Plot events have no people and no file (13.3). A flag or awareness change rides in the facts of the event that caused it, rather than an event of its own (PB28) |
| R8 | A golden master test proves "no plot files, no change" (TST-2) | `Golden.SETTINGS` is recorded into each fixture and compared, so adding `plots.enabled` there would force a new recording | The switch stays out of `Golden.SETTINGS`. A test plays a golden campaign with it on and no plots and compares with the recorded fixture (15.8) |
| R9 | The tutorial week is week 1 (RUN-1) | `onboarding.days` is 7, and the tutorial runs only when the game is begun with one; tests and golden campaigns play without it | Beats slide past `onboarding.days` whether or not the tutorial is played (PB10) |
| R10 | Places can fall (FIN-10), as Place state owned by the town | Places are content only (`Places`); nothing records a place's state | Place state is a new table, `fallen_places`, written only through `Places.fall` (11.5) |
| R11 | Facts land on the map "at place" (FCT-4) | `data/places/` holds the town and `country_round`; there is no regional map | A fact's `place` is a place id from `data/places/` (PB31). A country fact lands at `country_round` until the map exists |
| R12 | An F3 "inspector" with pages (EVT-2) | F3 shows one scrolling label of sections (`DebugText.overlay_text`) | F3 gains a second page for the plot (13.4) |
| R13 | Awareness keeps "its percentage" into the next plot (VIL-3) | Nothing | Awareness is a percentage, a whole number from 0 to 100, and carries into the next plot as it is (PB18; David, 8 December) |
| R14 | Results' track changes (RUN-11) | The workbench page's outcome bands list travel, main, ret, flags, world, awareness, standing, aftermath and loot: no track changes | Bands gain `tracks`, `{track id: change}` (PB5); the export writes it (19) |
| R15 | Visits and their scenes (section 10) | The Beat Workbench page shows no visit fields | This brief defines the visit's JSON (6.8); the export maps the workbench's visits onto it |
| R16 | The `Lessons` class means the tutorial (NAM-4) | `sim/lessons.gd` and `docs/content/lesson.md` are the tutorial's | Villain lessons are `villain_lessons` in records; no class or template is named `Lessons` |

## 5. Shared pieces

### 5.1 New files

| File | Class | Built in | Holds |
| --- | --- | --- | --- |
| `sim/plot_content.gd` | `PlotContent` | P1 | Reading `data/villains/` and `data/plots/`; formats; each record's fields (`SHAPES`); lookups (a plot's beat, a fact in scope, a track's routes) |
| `sim/plot_checks.gd` | `PlotChecks` | P1 | `validate(data)`, the checks of section 7 and 9; `warnings(data)`, section 8 |
| `sim/plot_world.gd` | `PlotWorld` | P2 | The World tables of section 11, one holder, with `FIELD_KINDS`, `SAVE_SKIP` and `SAVE_OBJECTS`. Names no `Simulation` in its declarations |
| `sim/plots.gd` | `Plots` | P2 | The runner (section 12): static functions taking `sim: Simulation`, called only from `Simulation`'s step bodies, so no declaration loop forms (CON-7) |
| `data/events/plot_*.json` and the rest of 13.3 | | P2 | The eight event types |
| `tests/fixtures/plot_content/` | | P1 | The sample plot (section 14) |

`GameData` gains `villains: Array[Dictionary]`, `plots: Array[Dictionary]` (each the plot record with its facts, beats, ripples and finale under it, 6.1) and `plot_problems: Array[String]` (what loading found). It calls `PlotContent` and `PlotChecks` and holds no plot logic of its own.

### 5.2 The switch

`plots.enabled` (bool). Off in the brief fixture; on in `data/tuning.json` from P2 (PB1).

- **Off:** plot content is still loaded and checked (P1 is content, not behaviour), but the runner does nothing: no plot starts, no state is made, nothing is saved.
- **On, with no plots in the data:** the same. `Plots.morning` returns at once when `data.plots` is empty.
- **On, with plots:** the runner runs (section 12).

Turning it off in a game whose plot has started pauses the plot: its state is kept and saved, and nothing moves until it is on again.

### 5.3 The plot stream

Every draw the runner makes comes from a generator of its own, seeded with `("%d|plot:%s:%d:%s" % [seed, plot id, start day, key]).hash()`, as `_maybe_press_on` does. The key names the draw (`beat:<beat id>:day`). Nothing about the stream is saved: a draw is the same whenever it is made (PB14). P2 draws only beat days; later stages key their own draws the same way (`ripple:<week>`, `chase:<beat id>`).

### 5.4 Where `Simulation` is touched

| What | Where | Stage |
| --- | --- | --- |
| `var plot_world: Variant = null` | declarations, `FIELD_KINDS` ("meta"), `SAVE_SKIP` (saved by `save_extra` once a plot has started) | P2 |
| `var fallen_places: Dictionary = {}` | declarations, `FIELD_KINDS` ("meta"), `SAVE_SKIP` (saved by `save_extra` once a place has fallen) | P2 |
| `_plot_morning` | `MORNING_STEPS`, just before `_open_desk`, so P3's plot quests can join the day's intake | P2 |
| `_plot_night` | the end of `NIGHT_STEPS` | P2 |
| `_plot_week` | `WEEK_END_STEPS`, just before `_queue_week_summary` | P2 |
| `save_extra`, `load_extra` | one more `merged(Plots.saved(self))`; `Plots.loaded(self, saved)` | P2 |
| `debug_view` | a `"plot"` key from `Plots.debug(self)` | P2 |

Each step is one line calling `Plots`. Day 1's morning runs in `_init`, so the first plot starts there; `from_save` runs no morning.

## 6. P1: the files

### 6.1 Layout and loading

As EXP-2:

```
data/villains/<id>.json              the villain, with its facts and agents
data/plots/<id>/plot.json            the plot: start, deadline, tracks, routes, stages, tells, agents
data/plots/<id>/facts.json           plot-scope facts
data/plots/<id>/beats/<id>.json      one beat each, with its beat-scope facts, slips or visit
data/plots/<id>/ripples/<id>.json    one ripple each
data/plots/<id>/finale.json          the finale
```

- `PlotContent.read(villain_dir, plot_dir) -> {"villains", "plots", "problems"}`. A missing folder is no content. `GameData.load_default` reads `data/villains/` and `data/plots/`; `from_parts` takes `extras["villains"]` and `extras["plots"]` in their loaded shape, so tests may hand in content; the plot tests set the fixture on `data.villains` and `data.plots` (`PlotHelpers.plot_data(overrides)`, 15.1).
- A loaded plot is the `plot.json` record with four keys added: `"facts"` (from `facts.json`), `"beats"` and `"ripples"` (each a list in file-name order) and `"finale"`. Plots are kept in id order.
- Every file is one JSON object. A file that does not parse, or is not an object, is a problem naming its path.
- The loaded records are made read-only all the way down (PB2).
- Plot ids, beat ids and ripple ids come from their folder and file names, and must match the `id` inside (as `_validate_record_files`).

### 6.2 Format versions (EXP-3)

- `PlotContent.FORMAT := 1`. Every file carries `"format"`, a whole number.
- No `format`, or one that is not a whole number from 1: a problem.
- A newer format than the game reads leaves the file's plot out of `data.plots` entirely (a plot cannot run with a piece missing), and `validate()` names the file and the plot. A newer villain file leaves out the villain and so every plot (PB3).

### 6.3 The villain

One file in `data/villains/` (DES-2; PB3).

```json
{
  "format": 1,
  "id": "vesper_marlow",
  "name": "Vesper Marlow",
  "short_name": "Marlow",
  "figure": "Elder",
  "facts": [],
  "agents": [
    {
      "id": "absalom_grieve",
      "name": "Absalom Grieve",
      "short_name": "Grieve",
      "figure": "Merchant",
      "facts": [],
      "if_caught": {"facts": [], "scene": []},
      "returns": true,
      "writer": {}
    }
  ],
  "awareness": {"reactions": [{"level": 30, "text": ""}]},
  "villain_lessons": [
    {"id": "", "after_results": [], "requires": [], "excludes": [], "sets": [], "text": ""}
  ],
  "hunt": {"needs": [], "plot": ""},
  "draft": true,
  "writer": {"purpose": "", "notes": "", "plan": ""}
}
```

| Field | Read by | What it is |
| --- | --- | --- |
| `id`, `name`, `short_name` | P1 (names), inspector | `short_name` is what people call them |
| `figure` | P6 | A code-drawn figure (a key of `GRIDS` in `ui/art/figures.gd`), for the visitor and the stand-in portrait |
| `facts` | P3 on | Villain-scope facts: calling cards and the dossier (6.5) |
| `agents` | P6, P8 | Each with its own facts, `if_caught` (facts given when caught, and the questioning scene, lines as 6.8) and `returns` (whether the villain lets it appear in a later plot, VIL-3) |
| `awareness.reactions` | P2 (inspector only, RUN-12) | Each fires once when awareness, a percentage, first reaches `level` (1 to 100) |
| `villain_lessons` | P8 | VIL-2: triggered at a plot's end when its finale result is in `after_results` and the flags hold; `sets` flags |
| `hunt` | P8 | VIL-4: the fact ids the clerk must know, and the plot that is the hunt. Empty for none |
| `writer` | never by rules | EXP-5: any fields the workbench keeps for the writer; the inspector may show them |

### 6.4 The plot

```json
{
  "format": 1,
  "id": "barrow_rising",
  "name": "The Barrow Rising",
  "start": {
    "after": "",
    "gap_days": 0,
    "requires": [],
    "excludes": [],
    "answers_lessons": [],
    "modifiers": [{"result": "", "flags": [], "awareness_at_least": 0, "days": 0, "worse_percent": 0}]
  },
  "deadline_day": 56,
  "tracks": [
    {
      "id": "risen_dead",
      "name": "The risen dead",
      "threshold": 12,
      "routes": [
        {"id": "hollin_dead", "name": "The Hollin graves", "blocked_by": ["hollin_graves_salted"], "growth": 1, "fallback": false},
        {"id": "dead_livestock", "name": "Dead livestock", "blocked_by": [], "growth": 1, "fallback": true}
      ]
    }
  ],
  "stages": [
    {"id": "first_signs", "name": "First signs", "from_pct": 0, "ripple_cap": 1, "world": "", "effects": [], "hall_mood": []}
  ],
  "tells": [],
  "agents": [],
  "draft": true,
  "writer": {"purpose": "", "notes": "", "plan": ""}
}
```

| Field | Read by | What it is |
| --- | --- | --- |
| `start.after` | P2 | The plot this one follows, or `""` for the first plot (RUN-1) or the hunt |
| `start.gap_days` | P2 | Days between the previous plot's end and this start (RUN-3) |
| `start.requires`, `excludes` | P2 | World flags that must all be set, and none of which may be, for this plot to be chosen |
| `start.answers_lessons` | P8 | Villain lesson ids this plot answers (VIL-2) |
| `start.modifiers` | P2 | Each: conditions (`result` of the plot just ended, `flags` all set, `awareness_at_least`), all of which must hold, then `days` added to the gap (may be negative) and `worse_percent` (RUN-3). `awareness_at_least` is a percentage, 0 to 100 |
| `deadline_day` | P2 | The plot day after which each track's fallback is active (RUN-5); 0 for none (PB32) |
| `tracks` | P2 | What the villain needs. `threshold` is a whole number from 1. `routes` in order; exactly one is the `fallback`, last, blocked by nothing (PB6). `growth` is added each week while the route is active (RUN-6) |
| `stages` | P2 | In order, the first from 0; `from_pct` rising. `ripple_cap` for P5. `world` is the writer's prose (shown by the inspector); `effects` and `hall_mood` wait for P10 (EFF, WB-6) |
| `tells` | inspector | Fact ids (plot or villain scope) that are this plot's signature signs. The requirements name `tells` but not what reads them; P1 checks the ids and nothing else reads them yet (PB35) |
| `agents` | P6, P8 | The villain's agents this plot uses |

### 6.5 Facts

`facts.json`:

```json
{"format": 1, "plot": "barrow_rising", "facts": [], "draft": true}
```

Each fact, at any scope (villain, agent, plot, beat; FCT-1):

```json
{"id": "cold_marks", "text": "", "kind": "key", "lands": "notes", "place": "", "stale_after": "", "warns_days": 0, "writer": {"unlocks": ""}}
```

| Field | What it is |
| --- | --- |
| `kind` | `key`, `supporting` or `thread`. A key fact needs two ways to be found (7, S6) |
| `lands` | `map`, `notes` or `both` (FCT-4). `map` and `both` need a `place` |
| `place` | A place id from `data/places/`, or `""` (PB31) |
| `stale_after` | A flag; once set, the fact is marked stale (FCT-6, P3), or `""` |
| `warns_days` | For a warning fact, the days' warning it gives of the finale night (FIN-1); 0 for none |
| `writer.unlocks` | The workbench's note of what the fact opens up; never read |

Fact ids are unique across a plot (its own facts and every beat's) and its villain (with the agents' facts), and are looked up within that scope: a plot's content may name any of them (PB4). Two plots may use the same fact id; the game keys a fact as `plot/fact` (`villain/fact` for the villain's).

### 6.6 Beats

```json
{
  "format": 1,
  "id": "hollin_graves",
  "kind": "quest",
  "entry": "posted",
  "appear": {"days": [6, 10], "after_flag": "", "at_progress_pct": 0},
  "window_days": 12,
  "route": "hollin_dead",
  "variant_group": "first_sign",
  "priority": 1,
  "requires": [],
  "excludes": [],
  "facts": [],
  "slips": [],
  "visit": {},
  "draft": true,
  "writer": {"purpose": "", "notes": "", "stage": "early", "loudness": "quiet"}
}
```

| Field | What it is |
| --- | --- |
| `kind` | `quest` or `visit` |
| `entry` | For a quest beat: `posted`, `observed` or `ripple` (QST-4). `""` for a visit |
| `appear.days` | `[first, last]`, whole numbers, first no more than last. Counted as plot days (plot day 1 is the start day), or as days after `after_flag` was set, or after progress reached `at_progress_pct` (PB9) |
| `appear.after_flag`, `at_progress_pct` | At most one anchor; `""` and 0 for none, meaning the plot's start |
| `window_days` | For a quest beat: days from its appearance until its unsent slips resolve as ignored (RUN-9; PB11). From 1 |
| `route` | A route of this plot, or `""`. The beat appears only while it is its track's active route |
| `variant_group`, `priority` | Beats sharing a group: only one ever appears; the lowest `priority` wins on a tie of days. Priorities in a group differ (PB7) |
| `requires`, `excludes` | World flags |
| `facts` | Beat-scope facts (6.5) |
| `slips` | For a `posted` or `observed` quest beat, one or more (6.7). None for `ripple` entry or a visit |
| `visit` | For a visit beat (6.8); `{}` otherwise |
| `writer` | EXP-5: `purpose`, `notes`, `stage` (the workbench's early, middle, late or finale_runup) and `loudness` |

### 6.7 Slips

Each slip becomes a quest in P3 (QST-1). P1 checks every field; P2 reads only the `ignored` band.

```json
{
  "id": "graves",
  "client": {"name": "Osric Pye", "about": "the sexton at Hollin"},
  "title": "Disturbed Graves at Hollin",
  "client_text": "",
  "claimed_rank": "E",
  "party_asked": 2,
  "place": "country_round",
  "place_text": "Hollin churchyard, past the Fenn mill",
  "reward": 120,
  "deadline_days": 8,
  "distance_days": 1,
  "rumours": {},
  "truth": {
    "rank": "D",
    "tags": ["undead", "heavy_combat"],
    "visible_tags": [],
    "road": "fenn_road",
    "return_tags": [],
    "retrieve": false,
    "work_days": 1,
    "party_min": 2,
    "party_max": 4,
    "hazards": [{"tag": "undead", "layer": "main", "revealed_by": "from_below"}]
  },
  "disruption": {"facts": [], "tags": [], "item": ""},
  "interview": {"patience": 6, "questions": []},
  "recon": {"exposure": 0, "exposed_flags": [], "days": {"scout": 0, "watch": 1, "ask_around": 0, "sample": 1, "follow": 2}, "checks": []},
  "observations": [],
  "bands": {
    "disrupted": {"travel": "", "main": "", "return": "", "flags": [], "tracks": {}, "awareness": 0, "standing": [], "world": "", "effects": [], "aftermath": "", "loot": []}
  }
}
```

| Field | What it is |
| --- | --- |
| `client` | A townsperson id from `data/townsfolk/`, or for a client passing through, `{"name", "about"}`, as quests (EXP-7). The workbench's `believes` and `hides` go under the slip's `writer` |
| `title`, `client_text`, `claimed_rank`, `party_asked` | What the slip says (the workbench's slip block: title, description, rank, party) |
| `place`, `place_text` | A place id from `data/places/` and the described place, kept for the writer and the slip (WB-3) |
| `reward` | Copper, a whole number (WB-1, EXP-6) |
| `deadline_days`, `distance_days` | Whole numbers; `deadline_days` 0 for none (WB-1) |
| `rumours` | Tag to line, as quests (WB-2) |
| `truth` | True rank, tags, road (a road id from `data/roads/`), return tags, retrieve, work days, party size range, hazards. `visible_tags` empty means derived: the true tags that aren't hazards (WB-4). A hazard's `layer` is `main`, `travel` or `return`; its `revealed_by` is a fact |
| `disruption` | The condition (RES-3): facts the clerk knows, tags the party covers, the item brought home. What the party says on a hollow result (DEB-2) is the slip's `debrief.concern.unfinished` (changed 8 December 2026; see `docs/content/beat.md`) |
| `interview` | P4. The slip's `patience` and its questions, each as the workbench writes them: `id`, `topic`, `prompt`, `cost`, `after_mode` (`any` or `all`), `after_nodes`, `after_facts`, `answer`, `warm`, `pressing`, `reveals`, `conf`, `lie`, `truth`, `truth_fact`, `gives_pressing`, `gives_fact` |
| `recon` | P9. `exposure` (percent), `exposed_flags`, `days` per type (whole days, 0 the same day; WB-5), `checks` (`type`, `fact`, `skill`, `level`) |
| `observations` | P3. Each `fact`, `skill`, `level`, `mode` (`volunteered` or `asked`), `topic`, `line`, and temperament lines `bold`, `cautious`, `chatty`, `reserved` |
| `bands` | All eight: `disrupted`, `costly_disrupted`, `hollow`, `costly_hollow`, `repelled`, `loud_failure`, `turned_back`, `ignored` (RES-1, RES-2) |

Each band:

| Field | Read by | What it is |
| --- | --- | --- |
| `travel`, `main`, `return` | P3 | The debrief's text for each layer reached (DEB-1; section 21) |
| `flags` | P2 | World flags set, with the day |
| `tracks` | P2 | `{track id: change}`, whole numbers, may be negative (PB5) |
| `awareness` | P2 | Percentage points added to the villain's awareness; may be negative; awareness is held between 0 and 100 |
| `standing` | P10 | EFF-4 entries `{"group", "by"}`; `[]` until WB-6 |
| `world` | inspector | The writer's prose for world effects |
| `effects` | P10 | Structured world effects (WB-6); `[]` until then |
| `aftermath` | inspector; P10 | The writer's prose for what follows |
| `loot` | P3 | Each `{"id", "name", "kind": "normal" or "evidence" or "plot", "fact", "value"}` |

### 6.8 Visits

A visit beat's `visit` (section 10; P6 plays it, P1 checks it):

```json
{
  "visitor": "absalom_grieve",
  "when": {"awareness_at_least": 0, "flags": []},
  "scene": [
    {"id": "door", "speaker": "visitor", "text": "", "choices": [], "next": "counter"},
    {"id": "counter", "speaker": "visitor", "text": "", "choices": [{"text": "", "reveals": "", "flags": [], "next": ""}], "next": ""}
  ],
  "exit": {
    "text": "",
    "let_go": {"text": "", "flags": []},
    "chase": {
      "tests": [{"skill": "athletics", "level": 2}],
      "flags": [],
      "results": [{"min_margin": 2, "text": "", "harm": "", "fact": "", "item": "", "flags": [], "tracks": {}, "agent_status": ""}]
    }
  }
}
```

- `visitor` is the villain's id or one of the plot's agents. `speaker` is `visitor`, `clerk` or `narration`. A line's `next` (or a choice's) is another line's id, or `""` for the exit.
- Chase `tests` name field skills or attributes. Results are best first (`min_margin` falling). `harm` is `""`, `hurt`, `badly_hurt` or `dead`. `agent_status` is `""`, `caught`, `dead` or `gone`; never `caught` for the villain (VIS-7).
- An agent's `if_caught.scene` uses the same lines.

### 6.9 Ripples

```json
{
  "format": 1,
  "id": "cold_well",
  "route": "dead_livestock",
  "progress": [0, 100],
  "requires": [],
  "excludes": [],
  "weight": 1,
  "max_times": 2,
  "cooldown_days": 7,
  "attach": {"to": "hall", "tags": [], "place": "", "road": "", "client": ""},
  "fact": "sour_well_water",
  "track_nudge": {},
  "surfaces": {"gossip": {"faint": "", "clear": "", "plain": ""}},
  "draft": true,
  "writer": {}
}
```

- `progress` is the range of progress in which it is active, 0 to 100. `attach.to` is `quest` (with any of `tags`, `place`, `road`, `client` to match), `hall` or `morning` (RIP-4).
- `surfaces`: any of `debrief_line`, `interview_question` and `loot` (needing `attach.to` `quest`), `gossip` (needing `hall`) and `notice` (needing `morning`), each with all three clarities (RIP-5). P5 settles what a clarity holds for loot and questions; P1 needs each to be non-empty.
- `track_nudge`: `{track id: change}` (RIP-7).

### 6.10 The finale

```json
{
  "format": 1,
  "plot": "barrow_rising",
  "parts": [
    {
      "id": "graveyard_host",
      "name": "",
      "track": "risen_dead",
      "wave": "first_wave",
      "place": "temple",
      "rank": "D",
      "tags": ["undead"],
      "hazards": [{"tag": "", "revealed_by": ""}],
      "revealed_by": [],
      "removed_by": [],
      "weakened_by": [],
      "by_route": {"hollin_dead": {"rank_shift": 0, "add_tags": [], "remove_tags": []}},
      "results": {"won": "", "costly": "", "lost": "", "disaster": ""}
    }
  ],
  "waves": [{"id": "first_wave", "name": "", "text": ""}],
  "helpers": [],
  "results": [{"id": "town_held", "name": "", "max_places_lost": 0, "text": "", "flags": [], "awareness": 0}],
  "draft": true,
  "writer": {}
}
```

- A part's `place` lies in the home town (FIN-3, "places in town"). `revealed_by` facts put it on the strike slip; `removed_by` flags take it out; `weakened_by` flags take a rank off; `by_route` keys are routes of its `track`.
- `results` are in order, best first; the first whose `max_places_lost` is not below the places lost is the one (FIN-12). The last must cover every place the finale can take (PB33).
- `helpers` waits for open question 7 (P7): loaded, listed by `warnings()` if not empty.

## 7. P1: the checks (LOD-2)

`PlotChecks.validate(data)` returns problems in plain words, each starting with where: `Plot barrow_rising, beat hollin_graves, slip graves:`. `GameData.validate()` appends them after the other areas'. Each row has a failing fixture in `tests/test_plot_checks.gd` that asserts its message (TST-1). The messages below are filled from the fixture, as the tests expect them.

**Files and fields**

| # | Check | Message |
| --- | --- | --- |
| F1 | A file is JSON and one object | `data/plots/barrow_rising/beats/hollin_graves.json is not a JSON object; export it again or mend it by hand.` |
| F2 | `format` is there | `data/plots/barrow_rising/plot.json has no "format"; every villain and plot file carries "format": 1.` |
| F3 | `format` is not newer | `data/plots/barrow_rising/finale.json is format 2, and this game reads format 1; the plot barrow_rising is left out until the game is updated.` |
| F4 | Files named by id (plot folders by their plot's id; beats, ripples and villains by theirs) | `data/plots/barrow_rising/beats/graves.json holds the beat "hollin_graves"; name each file by the id inside it (hollin_graves.json).` |
| F5 | Every plot folder has its three files | `data/plots/barrow_rising/ has no finale.json; every plot folder holds plot.json, facts.json and finale.json.` |
| F6 | `facts.json` and `finale.json` name their own plot | `data/plots/barrow_rising/facts.json says it belongs to the plot "cold_harvest"; it sits in barrow_rising's folder.` |
| F7 | Nothing else in a plot folder | `data/plots/barrow_rising/notes.txt is not a plot file; a plot folder holds plot.json, facts.json, finale.json, beats/ and ripples/.` |
| F8 | Every needed field is there, of its kind | `Plot barrow_rising, beat hollin_graves needs window_days, a whole number from 0.` |
| F9 | No unknown field | `Plot barrow_rising, beat hollin_graves has an unknown field, windows; the fields are format, id, kind, entry, appear, window_days, route, variant_group, priority, requires, excludes, facts, slips, visit, draft, writer.` |
| F10 | Ids are lower case letters, digits and underscores | `Plot barrow_rising, track risen_dead, route Hollin Dead: id "Hollin Dead" must be lower case letters, digits and underscores.` |
| F11 | One villain, and plots only with one | `data/villains/ holds 2 villains; there is one villain (DES-2).` / `There are plots in data/plots/ but no villain in data/villains/.` |
| F12 | Ids unique where they meet: facts in their scope; tracks, routes, stages, beats, ripples, parts, waves and results within a plot; slips within a beat; agents and lessons within the villain; scene lines within a scene | `Plot barrow_rising: the fact id cold_marks is used twice (facts.json and beat hollin_graves).` |
| F13 | Enumerations hold their words (`kind`, `entry`, `lands`, `mode`, `layer`, `speaker`, `harm`, `agent_status`, `after_mode`, `conf`, loot `kind`, `attach.to`, surface names, band names) | `Plot barrow_rising, beat hollin_graves: entry is "seen"; it is posted, observed or ripple, or "" for none.` |
| F14 | Ranks are letters the game knows; money and days are whole numbers from 0 | `Plot barrow_rising, beat hollin_graves, slip graves: claimed_rank "E+" is not a rank; the ranks are F, E, D, C, B, A and S.` |

**References resolve** (LOD-2, first bullet)

| # | Check | Message |
| --- | --- | --- |
| R1 | Facts are in scope (6.5): disruption, hazards' `revealed_by`, interview, recon, observations, loot, visit choices, chase results, ripples, parts, tells, `if_caught`, the hunt | `Plot barrow_rising, beat hollin_graves, slip graves: disruption names the fact binding_stones, which is not a fact of this plot or its villain.` |
| R2 | Every flag read is set somewhere in all the content (a band, a visit choice, a let-go, a chase, a chase result, a recon's exposed flags, a finale result, a villain lesson's `sets`) | `Plot barrow_rising: route hollin_dead is blocked by the flag hollin_graves_salted, which nothing sets; a flag is set by a band, a visit, a chase, a recon, a finale result or a villain lesson.` |
| R3 | Tracks named in bands, nudges, chase results and parts are the plot's | `Plot barrow_rising, beat hollin_graves, slip graves: the ignored band changes the track bodies, which is not a track of this plot.` |
| R4 | Routes named by beats and ripples are the plot's; a part's `by_route` keys are routes of its own track | `Plot barrow_rising, finale, part graveyard_host: by_route names old_bones, which is not a route of its track, risen_dead.` |
| R5 | Agents: a plot's `agents` are the villain's; a visitor is the villain or one of the plot's agents; a chase result's `agent_status` is for an agent visitor | `Plot barrow_rising, beat quiet_stranger: the visitor edda_quill is not the villain or one of this plot's agents.` |
| R6 | Waves: each part's wave is one of the finale's | `Plot barrow_rising, finale, part bone_circle: the wave third_wave is not one of the finale's waves.` |
| R7 | Places: slips' and facts' places are in `data/places/`; parts' places lie in the home town and are not wild (the country round it lies in the town in `data/places/`, but is not a place in town) | `Plot barrow_rising, finale, part graveyard_host: the place country_round is not in the town; finale parts strike places in town.` |
| R8 | Lessons: `answers_lessons` are the villain's; a lesson's `after_results` are finale results of some plot | `Plot cold_harvest: answers_lessons names guard_the_stones, which is not one of the villain's lessons.` |
| R9 | Clients are townsfolk ids, or a `{name, about}` block | `Plot barrow_rising, beat hollin_graves, slip bells: the client osric_pye is not in data/townsfolk/; give a townsperson's id, or {"name", "about"} for someone passing through.` |
| R10 | Plots: `start.after` and `hunt.plot` name plots; a modifier's `result` is a result of the plot it follows | `Plot cold_harvest: a start modifier names the result town_lost, which is not a result of barrow_rising's finale.` |
| R11 | Roads are in `data/roads/`; tags in `data/classes.json`; skills are field skills or attributes; interview `after_nodes` and scene `next` name questions and lines that exist | `Plot barrow_rising, beat quiet_stranger: scene line door goes on to porch, which is not a line of the scene.` |

**The plot holds together** (LOD-2, bullets 2 to 6)

| # | Check | Message |
| --- | --- | --- |
| S1 | Each track has exactly one fallback | `Plot barrow_rising, track risen_dead has 2 fallback routes; it needs exactly one.` |
| S2 | The fallback comes last and nothing blocks it (PB6) | `Plot barrow_rising, track risen_dead: the fallback route, dead_livestock, must come last and be blocked by nothing.` |
| S3 | The fallback can fill: growth, or a beat on it, or a ripple on it, that adds to its track | `Plot barrow_rising, track binding_power: the fallback route, old_bones, has no way to fill; give it growth, or a beat or ripple on it that adds to binding_power.` |
| S4 | Stages: at least one; the first from 0; `from_pct` rising, up to 100 | `Plot barrow_rising: stage the_rising starts at 40, no later than the stage before it; each stage starts later than the last.` |
| S5 | Track thresholds from 1; growth, gap and deadline from 0; percents 0 to 100 | `Plot barrow_rising, track risen_dead: threshold should be a whole number from 1.` |
| S6 | Every key fact has at least two ways to be found: an interview answer, a recon check, an observation, a loot item, a visit choice, a chase result, a ripple, an agent's `if_caught`, each source counted once (PB36) | `Plot barrow_rising: the key fact cold_marks can be found only one way (beat drowned_bell, slip drowned_bell, the interview); a key fact needs at least two.` |
| S7 | Every slip has all eight bands and a debrief in parts (changed 8 December 2026): four endings, two or three harms without a full stop, both concerns (`unfinished` and `undone`) when there is a disruption condition and exactly one when there is not, a next line for each concern written and one for failure; `ignored` needs an `aftermath` | `Plot barrow_rising, beat hollin_graves, slip graves: the debrief has no driven_off ending; it needs all four: done, driven_off, went_badly and turned_back.` |
| S8 | Every finale part has text for all four results; every finale result has its text | `Plot barrow_rising, finale, part bone_circle has no text for the result costly.` |
| S9 | The last finale result covers every place the finale can take (PB33) | `Plot barrow_rising, finale: the last result, town_broken, allows 1 place lost, but the finale can take 2; the last result must cover them all.` |
| S10 | Visits: every `next` resolves; a run of lines without choices does not loop; there is an exit, a let-go and at least one chase result; chase results best first | `Plot barrow_rising, beat quiet_stranger: the visit's chase has no results; a chase needs at least one.` |
| S11 | Ripples: a route, a fact, and all three clarities for each surface used; the surface suits `attach.to` | `Plot barrow_rising, ripple cold_well, the gossip surface: plain should be words or an object, not empty.` |
| S12 | Beats: a quest beat with `posted` or `observed` entry has slips and a window; a `ripple` entry beat and a visit have no slips; a visit beat has a visit; `appear.days` is a range; at most one anchor | `Plot barrow_rising, beat whispers_at_the_mill: a beat with ripple entry has no slips; its facts are found through ripples and visits.` |
| S13 | Variant groups: priorities differ within a group (PB7) | `Plot barrow_rising: beats hollin_graves and mill_lights share the variant group first_sign and the priority 1; give them different priorities.` |
| S14 | Slips: `visible_tags`, if given, are true tags that aren't hazards; party range 1 to the most a party may be, min no more than max | `Plot barrow_rising, beat hollin_graves, slip graves: undead is both a visible tag and a hazard.` |
| S15 | The chain: exactly one first plot (no `start.after`, not the hunt), with no `requires` (PB8); no plot follows itself, directly or round a loop; the hunt follows nothing | `Plots barrow_rising and cold_harvest both start the game (no start.after); only one may.` / `Plots barrow_rising and cold_harvest follow each other round a loop.` |
| S16 | Start modifiers each have a condition | `Plot cold_harvest: a start modifier has no result, flags or awareness to wait for; put its days in gap_days.` |
| S17 | Awareness reaction levels are whole numbers from 1 to 100, each once; awareness changes and `awareness_at_least` are within -100 to 100 and 0 to 100 | `Villain vesper_marlow: two awareness reactions are at level 2.` |
| S18 | A fact that lands on the map has a place | `Plot barrow_rising, beat hollin_graves: the fact cold_marks lands on the map but has no place.` |

## 8. P1: warnings (LOD-3) and drafts

`PlotChecks.warnings(data)` is added to `GameData.warnings()`.

- **Waiting, one line per plot,** naming what is written and what it waits for, so the list stays short: `Waiting: plot barrow_rising has 5 quest slips (plot quests at the desk, P3), 1 ripple (P5), 1 visit (P6) and its finale (P7).` Each later stage takes its part out of this line as it lands. The table of what waits for what is `PlotChecks.WAITS`, a constant edited by each stage.
- **Waiting, outside the plot build,** one line per kind per plot: recon checks wait for custom quests (REC-6); band `standing` and `effects`, stage `effects` and `hall_mood` wait for world effects (P10, WB-6); finale `helpers` wait for open question 7.
- **A fallback with no growth:** `Plot barrow_rising, track binding_power: the fallback route has no growth, so once its beats have run the plot may never reach its finale.`
- **A shared family name** (9.1).
- **Drafts:** one line for the villain and one per plot with any draft file: `Draft: plot barrow_rising (10 of its 10 files).` With nothing in `data/plots/`, `test_data.gd`'s count of 18 draft lines is unchanged.

`ui/main.gd` calls only `validate()` at start, as today; the warnings are read by tests and by whoever runs the checks.

## 9. P1: names

### 9.1 NAM-2: the villain and agents' names

`PlotChecks` compares the villain's and each agent's `id`, `name` and `short_name`, case ignored, with every person the game already has: the cast (`data/cast/`), the starting six (`data/adventurers.json`), the staff (`data/staff/`, Wenna Coll included), the townsfolk (`data/townsfolk/`) and the other desks' clerks (`data/desks.json`).

- A full name, short name or id that matches is a problem: `Villain vesper_marlow: the agent absalom_grieve is named "Bram Oxley", which is the name of an adventurer (data/cast/bram_oxley.json); a villain or agent needs a name of their own.`
- The villain and agents must differ from each other too.
- A shared family name (the last word of the full name) is a warning, since families are real in the town; the town's and the desks' lists of family names count too: `Villain vesper_marlow: the agent absalom_grieve's family name, Oxley, is also that of an adventurer (data/cast/bram_oxley.json); fine if they are kin, confusing if not.`

### 9.2 NAM-3: the quest field `threat`

- `threat` leaves `Quest.OTHER_FIELDS`, the 73 quest files, `docs/content/quest.md` and the README's `data/quests/` row.
- A quest file that still has it: `Quest q001 has a threat field, which is retired; take it out. Quests made from plots are given their plot, beat and slip by the game.`
- A quest file in `data/quests/` or `data/onboarding/quests/` that names `plot`, `beat` or `slip`: `Quest q001 names a plot; plot, beat and slip are set by the game on quests made from plot slips, and never written in a quest file.`
- `docs/content/threat.md` is deleted; the content README's table loses its row and gains the plot rows (section 10); `test_content_templates` loses its threat test and checks the new templates.
- `threat` is not a field of `Quest` objects, only of the files, so no save and no digest changes.
- The words "threat" and "threats" elsewhere (R5) stay until the stages that use them.

### 9.3 NAM-1 and NAM-4

The workbench's "campaign" is a **plot** everywhere in the game (open question 1, the requirements' default; section 18). The villain's lessons are `villain_lessons`.

## 10. P1: templates and the how-to

New pages in `docs/content/`, in the style of `road.md`: a blank record, a field table, and "What checks it".

| Page | Covers |
| --- | --- |
| `villain.md` | The villain, its agents, reactions, lessons, the hunt |
| `plot.md` | `plot.json` and `facts.json`, with the fact shape |
| `beat.md` | Beats, slips, bands, and visits |
| `ripple.md` | Ripples |
| `finale.md` | The finale |
| `writing-a-plot.md` | The how-to: the folder layout; what each stage of the build plays today (P2: the plot runs unseen; nothing reaches the desk until P3); how the runner reads tracks, routes, the deadline, stages and beat days (12.3), with the tutorial slide; the eight bands; flags as the only link between beats; how to watch a plot in F3; ids that are specific (`hollin_graves_salted`, not `salted`), since the guard test fails on an id that matches a word the code uses; running the checks |

The content README's table gains a row each, all pointing at `data/villains/` and `data/plots/<id>/`. `test_content_templates` checks each blank against its shape in `PlotContent.SHAPES`, and that each blank, given its ids, names and words, passes the shape checks.

## 11. P2: the World tables

Section 6 of the requirements, held in one object, `PlotWorld` (`Simulation.plot_world`), made when the first plot starts. Each table has one owner: `Plots` writes all of them but Place state, which `Places.fall` writes.

### 11.1 World flags

`flags: Dictionary`, flag to the day it was set. A flag is never unset (the requirements give no way to). Hidden.

### 11.2 Plot state

`running: Dictionary`, `{}` between plots. Hidden.

```
{
  "plot": id, "start_day": int, "worse_percent": int,
  "tracks": {track: {"value": int, "by_route": {route: int}, "route": route id, "route_day": int}},
  "progress": int, "best_progress": int, "stage": stage id, "stage_day": int,
  "beats": {beat: {"anchor_day": int (-1 until anchored), "day": int (-1 until drawn),
                   "appeared": int (-1), "slips": {slip: {"band": "", "day": int}}}},
  "groups": {group: beat id},
  "flags_set": [flag],
  "finale": {} | {"set_day": int, "night": int}
}
```

### 11.3 Plot history

`history: Array[Dictionary]`, one per plot ended: `{"plot", "start_day", "end_day", "result", "places_lost": [ids], "flags": [the flags set while it ran], "lessons": []}`. `lessons` stays empty until P8. Public once the plot ends (no view shows it in P2).

### 11.4 Villain state

`awareness: int` (a percentage, 0 to 100, kept from plot to plot), `reactions_fired: Array[int]` (levels), `lessons: Array[String]` (P8), `agents: Dictionary` (agent id to `unseen`, `active`, `caught`, `dead` or `gone`; all `unseen` at first; P6 and P8 change them), `hunt: String` (`closed` until P8), and `next: Dictionary` (between plots: `{"plot", "day", "worse_percent"}`, or `{}` when none follows). Hidden.

### 11.5 Place state

`Simulation.fallen_places: Dictionary`, place id to `{"plot", "day"}`. Written only by `Places.fall(fallen_places, place, plot, day)`, the town's function, which takes the table rather than the simulation so that `Places` names no `Simulation` (architecture §2.1's one owner). Public; read by nothing in P2 but the inspector, and by P7 for what a fallen place loses. A place stays fallen until something clears it; nothing does in P2 (PB25; question N2).

### 11.6 Field kinds, hiding and saving

- `PlotWorld.FIELD_KINDS`: `flags`, `running`, `next`, `awareness`, `agents`, `hunt` are "now"; `history`, `reactions_fired`, `lessons` are "then".
- `Simulation.FIELD_KINDS` gives both new variables the kind "meta", as it gives `onboarding`: `test_field_kinds` allows a variable the generic save leaves out only to be content, derived, meta or temporary, and these two are saved under their own names instead.
- `Visibility.HIDDEN` gains every `PlotWorld` field but `history`, as "table", "list", "percent" or "word"; the scramble test learns to change a table and a list.
- Saving follows the tutorial's pattern, so a game with no plots saves exactly as today (LOD-4): both new `Simulation` variables are in `SAVE_SKIP`; `Plots.saved(sim)` returns `{}` while `plot_world` is null and `fallen_places` empty, otherwise `{"plot_world": ..., "fallen_places": ...}` by the generic serializer; `Plots.loaded` restores them.
- `SaveFile.VERSION` goes from 15 to 16 in P2, once for the plot work (CON-5; PB27): the step `_from_15` changes nothing, since a version 15 save has no plot state, which is what "no plot has started" means. First, `tests/fixtures/save_v15.save` is recorded from the code before the bump, as `save_v14` was. An older game then refuses a save that holds a plot rather than dropping it.
- `test_field_kinds` and `test_snapshot_complete` gain a `PlotWorld` case, made mid-plot from the fixture.

## 12. P2: the runner

### 12.1 The clock

| Step | When | Does |
| --- | --- | --- |
| `Plots.morning(sim)` | each morning, before `_open_desk` | 12.2, then 12.3 |
| `Plots.week(sim)` | each week's end, before `_queue_week_summary` | 12.4 |
| `Plots.night(sim)` | each night, last | 12.6 and 12.7 on the finale's night |

Each returns at once when `plots.enabled` is off or `data.plots` is empty.

### 12.2 Starting a plot (RUN-1 to RUN-4)

- **The first plot** is the one plot with no `start.after` that is not the hunt (S15). It starts on the first morning the runner runs with no plot state: day 1 in a new game, or the next morning in a game saved before plots were added (PB17). Its `requires` are not read (S15 refuses them).
- **A later plot** starts on the morning of `next.day` (12.7).
- **Starting:** `running` is made; each track's value is `threshold × worse_percent ÷ 100`, rounded down, given to its first route (RUN-3); each track's route is chosen (12.3, step 2); every beat anchored on the start is drawn (12.3, step 5); a `plot_started` event is written.

### 12.3 Each morning, while a plot runs

In this order, so a flag set by a closing window counts for the routes the same morning:

1. **Windows close (RUN-9).** For each beat that appeared on day A with `window_days` W, on the morning of day A + W, each of its slips not yet dispatched resolves as **ignored** (12.5). In P2 nothing is ever dispatched, so every slip of every appeared quest beat is ignored (PB11).
2. **Routes (RUN-5).** For each track, the active route is the first route in order that no set flag blocks; once the plot day is past `deadline_day`, or when every route but the fallback is blocked, it is the fallback. A change writes `route_changed`, with why: `blocked` or `deadline`. The first choice, at the start, is in `plot_started`.
3. **Progress and stage (RUN-7).** Progress is the average over tracks of `min(value, threshold) ÷ threshold`, as a whole percent rounded down. The stage is the last whose `from_pct` the highest progress so far has reached, so it never goes back (PB13). A change writes `stage_changed`. Stage effects wait for P10; the inspector shows the stage's `world` prose.
4. **The finale (RUN-10).** When every track's value has reached its threshold, the finale is set (12.6), and steps 5 and 6 stop for good.
5. **Anchors and days.** A beat anchored on a flag is anchored on the day that flag was set, once it is; on progress, on the first morning progress reached its percent. Its range is then turned into game days: from the start, plot day d is `start_day + d - 1`; from an anchor, `anchor_day + d`. If the range begins before `onboarding.days + 1` (day 8), it slides to begin there, keeping its width (RUN-1; PB10): the sample's days 6 to 10 become 8 to 12. The day is drawn once from the range on the plot stream (5.3).
6. **Beats appear (RUN-8).** A beat appears when its day has come, its `requires` are all set and its `excludes` none, its route (if any) is its track's active route, and no beat of its variant group has appeared. Among beats of one group ready the same morning, the lowest `priority` appears. A beat whose day has passed waits until the rest holds; a beat never appears twice. Each writes `beat_appeared`.
   - A `posted` or `observed` quest beat appears and its window starts; its slips reach the desk in P3.
   - A `ripple` entry beat appears (taking its group) with nothing to post; its facts wait for ripples (P5).
   - A visit beat never appears in P2 (PB22).

### 12.4 Each week (RUN-6)

At the week's end, each track's active route adds its `growth` to the track's value and to its own amount. Progress, stage and the finale follow next morning.

### 12.5 Resolving as ignored (RUN-11, in part)

A slip's `ignored` band is applied on the morning its window closes:

- its flags are set, with the day, and added to `flags_set`;
- its track changes go to the beat's route when that route belongs to the track, otherwise to the track's active route, in the value and the route's amount; neither falls below 0;
- its awareness is added, held between 0 and 100, and any reaction whose level is newly reached fires: recorded in `reactions_fired` and shown by the inspector (RUN-12);
- standing, effects and aftermath wait for P10; the inspector shows the prose (PB12).

One `beat_resolved` event per slip carries the band, the flags, the track changes and the awareness.

### 12.6 The finale set, and the stand-in night

- **Set (FIN-1).** The night is that day's, plus the most `warns_days` among warning facts the clerk knows. The clerk knows no facts in P2, so it is the coming night. A `finale_set` event. FIN-2's notice waits for P3, when facts can be known.
- **The stand-in night (PB15).** P7 builds the strike and the waves. Until then, `Plots.night` on the finale's night plays it as P7 would if the clerk sent nobody:
  1. every part none of whose `removed_by` flags is set comes in its wave, is met by nobody, and takes its place (FIN-9);
  2. each place taken falls once (`Places.fall`), with a `place_fell` event;
  3. the result is the first whose `max_places_lost` is not below the places lost (FIN-12); its flags are set and its awareness added.
  P7 replaces this with the night screen; the parts' composition (FIN-3) is P7's.

### 12.7 The plot ends; the next plot (RUN-3, RUN-4, FIN-14)

On the finale's night, after the stand-in:

1. Every slip of an appeared beat still in its window resolves as ignored, its flags and awareness applied, its track changes dropped, since the tracks are done with (PB16).
2. `history` gains the plot's entry. Awareness stays as it is (PB18).
3. The next plot is the first, in id order, whose `start.after` names this plot and whose `requires` and `excludes` hold now (PB21). Its day is the next day plus `start.gap_days` plus the `days` of every modifier whose conditions hold (this plot's result, the flags, the awareness), never before the next day (PB20). Its worse percent is the matching modifiers' `worse_percent` summed, held at `plots.most_worse_percent` (PB19). If none follows, `next` is `{}` and no plot runs (RUN-4).
4. `running` is cleared and `plot_ended` written.

## 13. P2: the stream, saving, events and the inspector

### 13.1 The stream

5.3. P2's only draws are beat days.

### 13.2 Saving

11.6. Tests in 15.6.

### 13.3 Events (EVT-1, the part P2 needs)

Eight records in `data/events/`:

| Type | Facts |
| --- | --- |
| `plot_started` | `plot`, `worse_percent`, `routes` (each track's first active route) |
| `route_changed` | `plot`, `track`, `from`, `to`, `why` |
| `stage_changed` | `plot`, `stage`, `progress` |
| `beat_appeared` | `plot`, `beat`, `entry` |
| `beat_resolved` | `plot`, `beat`, `slip`, `band`, `flags`, `tracks`, `awareness` |
| `finale_set` | `plot`, `night` |
| `place_fell` | `plot`, `place`, `part` |
| `plot_ended` | `plot`, `result`, `places_lost` |

- Each record: `"parts": ["villain"]`, `"unremembered_parts": ["villain"]`, every fact in `hidden_facts`, no `file`, no appraisal, and an `about` saying it is the plot runner's.
- `Plots` writes them with `sim._write_event(type, 1, {}, facts, [], "", false)`: no people, so no memories and no hall news; `clerk_knows` false and no file, so the clerk is never told.
- `test_event_types` moves from 71 records to 79, and `UNREMEMBERED_PARTS` gains `villain`.
- The rest of EVT-1 (ripple placed, visit, chase, part resolved, lesson learned) comes with P5, P6, P7 and P8.

### 13.4 The inspector's plot page (EVT-2)

- `DebugView.of(sim)` gains `"plot"` from `Plots.debug(sim)`: the running plot and its day; each track's value, threshold, active route since when, and amounts by route (its main source first); progress and stage, with the stage's `world` prose; beats drawn with their days, appeared, waiting (and why), and resolved with their bands; groups used; windows open and when they close; flags with their days; awareness and the reactions fired, with their text; agents' states; the next plot and its day; history; fallen places; and "facts the clerk knows: none until P3".
- F3 cycles through three states: hidden, the page shown today, and the plot page (only when the data has plots); the header says which. `DebugText.plot_text(debug)` writes the page; `debug_overlay.gd` keeps which page is up.
- It is off in normal play, as F3 is.

## 14. The sample plot (test fixture)

`tests/fixtures/plot_content/`, written by hand in the exported shape, every file `"draft": true`. It is the workbench's sample, `barrow_rising` with its Hollin graves beat, made small, renamed where names clash, and given what P2 needs to show every rule.

**Names (NAM-2).** The sample agent "Edda Quill" becomes **Absalom Grieve** (`absalom_grieve`); the villain is **Vesper Marlow** (`vesper_marlow`); the Hollin sexton is **Osric Pye**, passing through. None is anyone in the game's content (checked by the names test, 15.2). These are placeholders for David to replace.

**The villain.** Two calling-card facts, one agent, reactions at awareness 2 and 4 (percent), one lesson, no hunt.

**`barrow_rising`**, the first plot, `deadline_day` 56:

| Track | Threshold | Routes, in order |
| --- | --- | --- |
| `risen_dead` | 12 | `hollin_dead` (blocked by `hollin_graves_salted`, growth 1); `dead_livestock` (fallback, growth 1) |
| `binding_power` | 8 | `stolen_stones` (blocked by `standing_stones_guarded` or `stones_all_taken`, growth 0); `old_bones` (fallback, growth 1) |

Stages: `first_signs` from 0, `the_dead_walk` from 40, `the_rising` from 75.

| Beat | Kind, entry | Appears | Route | Group, priority | Window | Exercises |
| --- | --- | --- | --- | --- | --- | --- |
| `hollin_graves` | quest, posted; slips `graves` and `bells` | days 6 to 10 | `hollin_dead` | `first_sign`, 1 | 12 | The slide to 8 to 12; a group won; two slips ignored; its ignored band sets `hollin_left_alone` and adds 2 to `risen_dead` and 1 to awareness |
| `mill_lights` | quest, posted; one slip | days 12 to 14 | none | `first_sign`, 2 | 10 | Losing its group, never appearing: `hollin_graves` comes no later than day 12, and wins a tie on priority |
| `drowned_bell` | quest, observed; one slip | 2 to 4 days after `hollin_left_alone` | none | none | 7 | A flag anchor; observed treated as appearing |
| `standing_stones` | quest, posted; one slip | 0 to 3 days after progress reached 25 | `stolen_stones` | none | 7 | A progress anchor; a route beat; its ignored band adds 3 to `binding_power` (to its own route) and sets `stones_all_taken`, blocking that route; its disrupted band sets `standing_stones_guarded` |
| `quiet_stranger` | visit, Absalom Grieve | days 20 to 24 | none | none | | Every visit check; inert in P2 |
| `whispers_at_the_mill` | quest, ripple entry | days 12 to 14 | none | none | | Appearing with nothing to post |

Plot facts include a warning fact (`warns_days` 3), the key facts with their two ways each, and the Hollin sample's own (`from_below`, `binding_stone`, `plague_year_only`, `nothing_taken`, `stranger_paid_masses`, `cold_marks`, `hand_sigil`). One ripple, `cold_well`, on the fallback `dead_livestock`, with gossip at three clarities. The finale has two waves, two parts (`graveyard_host` at the temple; `bone_circle` at the market square, removed by `stones_broken`) and three results (`town_held` at 0 places, `town_scarred` at 1, `town_broken` at 2).

Played with no one at the desk, whatever the seed: `hollin_graves` appears on a day from 8 to 12 and is ignored 12 days later, setting `hollin_left_alone`, which brings `drowned_bell`; progress reaches 25 near day 29, bringing `standing_stones`, whose ignored band blocks `stolen_stones` (a route change by a flag, to `old_bones`); after plot day 56 `risen_dead` moves to its fallback (a route change by the deadline); the stages turn at 40 and 75; both tracks are full near day 70 and the finale is set; the stand-in takes both places (`stones_broken` is never set), so the result is `town_broken`. The runner tests pin the exact days for one seed.

**`cold_harvest`**, the plot after: `start.after` `barrow_rising`, `gap_days` 14, two modifiers (after `town_broken`, 7 days sooner and 20% worse; with `hollin_left_alone` set, 3 days later); one track with a fallback, one stage, one beat, a finale of one part. It shows the gap, the modifiers, the worse start, and the chain.

**Mutated copies.** `tests/test_plot_checks.gd` breaks the loaded fixture one way per row of section 7 (`PlotHelpers.plot_content_with(change, data)`), so the fixture itself stays valid. One file pair on disk, `tests/fixtures/plot_formats/`, holds a newer and a missing format for F2 and F3.

The fixture is loaded only by tests (`PlotHelpers.plot_data`), never by the game, so it changes no golden master.

## 15. Tests

All new scripts go in a `plots` module in `tests/modules.json`: sources `sim/plot_content.gd`, `sim/plot_checks.gd`, `sim/plot_world.gd`, `sim/plots.gd`, `tests/fixtures/plot_content/**`, `tests/fixtures/plot_formats/**`; tuning `plots`; keywords plot, villain, beat, ripple, finale.

### 15.1 Helpers

In `tests/plot_helpers.gd` (`PlotHelpers`), since `tests/helpers.gd` is in the module map's `run_everything` and a change to it would run every test.

- `PlotHelpers.plot_data(overrides := {})`: today's content plus the fixture, brief tuning with `plots.enabled` on and the overrides.
- `PlotHelpers.plot_content_with(change: Callable, data: GameData = null)`: a fresh fixture, changed, for one check, set on `data` (a test may share one). `copy_to_disk(name)` copies the fixture under `user://` for the file checks (F1, F4 to F7).
- `PlotHelpers.plot_sim(seed, overrides := {})`: a simulation on `plot_data`, with `calendar.months_in_campaign` at 6 (the brief fixture's 1 would end the campaign on day 28), and `PlotHelpers.play_days(sim, n)` with nobody sent.

### 15.2 P1 (TST-1, TST-6)

- `test_plot_content.gd`: the fixture loads into `data.plots` and `data.villains` in its shape; plots in id order, beats and ripples in file order; a missing folder is no content; loaded records are read-only; the formats (F2, F3, and a newer villain leaving out every plot).
- `test_plot_checks.gd`: the fixture is valid; then one test per row of section 7 and 9.2, each asserting its message.
- `test_plot_names.gd`: each NAM-2 clash, for name, short name and id, against each source of names (9.1); the family name warning; the fixture's names clash with nobody; every villain and agent `figure` in the fixture is a key of `GRIDS` in `ui/art/figures.gd`.
- `test_plot_warnings.gd`: the waiting line, the outside-the-build lines, the no-growth fallback, the draft line.
- `test_content_templates.gd`: the five new pages' blanks against `PlotContent`'s field lists; the threat test removed.
- `test_data.gd`: `data/` still validates with no plots, with 18 draft lines; no quest has `threat`.
- `test_no_content_ids.gd` (TST-6): ids and names from the villain and plots in `data/`, and from the fixture, are added to the words the code may not use: villain, agent, plot, beat, slip, fact, flag, track, route, stage, ripple, part, wave, result and lesson ids, and the villain and agent names with their first words.

### 15.3 The runner (TST-7, the rules P2 runs)

`test_plot_runner.gd`, on `PlotHelpers.plot_sim`:

- **Start:** the first plot starts on day 1; its tracks are at 0 and their routes chosen; a game with plot content added after day 1 starts it the next morning.
- **Routes and the fallback:** the first unblocked route is active; setting a block moves to the next; with every other route blocked the fallback is active; each change writes `route_changed` with its why.
- **The deadline:** the fallback becomes active on the morning after plot day 56, not before.
- **Growth:** at the week's end only the active route grows, by its growth, into the value and its amount; a route with growth 0 does not grow.
- **Progress and stage:** the average of capped fractions, rounded down; stages turn at 40 and 75 with `stage_changed`; a track falling does not turn the stage back.
- **Beat days:** drawn within the range; the same for the same seed; different seeds spread across the range; a week-1 range slides to day 8, keeping its width; flag and progress anchors count from their day.
- **Beats appearing:** prerequisites, route, and a beat waiting past its day until its route is active.
- **Variant groups:** only one of a group ever appears; on the same morning the lowest priority wins.
- **Windows and ignored:** on the morning a window closes, each slip resolves as ignored; its flags, track changes (to the beat's route, or the active route) and awareness apply; tracks don't fall below 0; reactions fire once.
- **Visits** never appear; a ripple-entry beat appears with nothing to post.
- **The finale:** set the morning every track is full; no beat appears after; the stand-in takes the places of parts not removed; a removing flag spares its place; the result follows the limits; flags and awareness apply.
- **The gap and its modifiers:** the next plot starts on the day the gap and the matching modifiers give, never before the next day; a modifier whose condition fails does nothing; worse percents sum and are held at the cap; the worse start fills each track to that share on its first route; with no plot to follow, none runs.
- **Plot end:** open slips resolve as ignored without track changes; history is written; awareness carries over as it is, and is held between 0 and 100 throughout.
- **The switch:** with `plots.enabled` off, nothing happens and `plot_world` stays null.
- **Read-only content:** the loaded plots are the same after a whole plot is played.

### 15.4 Scramble (TST-5)

`test_plot_scramble.gd` plays the fixture to mid-plot (a route changed, a window open, a stage turned) and on the finale's day. For each, it takes every screen view (`SCREEN_VIEWS`), scrambles every hidden `PlotWorld` field (tracks, amounts, routes, stage, beat days, flags, awareness, agents) and compares: every view is the same. It also searches every view's text for each fact text, flag, track and route name, and the villain's and agents' names, and finds none.

### 15.5 Events and the inspector

- `test_event_types.gd`: 79 records; `villain` among the unremembered parts.
- `test_plot_events.gd`: each of the eight types is written when its rule says, with its facts; none reaches the clerk's knowledge, anyone's memories or the hall's news; `DebugView.of(sim)["plot"]` holds the tables; `DebugText.plot_text` lists the tracks and beats.

### 15.6 Save and load (TST-4, mid-plot)

`test_plot_save.gd`: save and load, then play on both games and compare their snapshots and day traces, at four points: mid-plot with a window open; on the day the finale is set, before its night; in the gap between plots; and after the second plot has started worse. Also: a game with no plots saves exactly as before (no `plot_world` key), and `save_v15.save` loads.

### 15.7 Field kinds and snapshot

`test_field_kinds.gd` and `test_snapshot_complete.gd` gain the `PlotWorld` case; `Simulation`'s two new variables are declared and skipped with reasons.

### 15.8 With no plots, nothing changes (TST-2, LOD-4)

`test_plots_absent.gd` plays golden campaign 0 with `Golden.SETTINGS` plus `plots.enabled` on, on today's content (no plots), and asserts its day trace and per-key digests equal the recorded fixture's. `Golden.trace` takes the data to replay on, for this. The golden campaigns and the year at scale themselves run unchanged, as every other test does.

### 15.9 Running them

Each pull request runs the touched tests (`tools/run_tests.gd`), then `-- --slow`. P2 restructures the clock, so it runs everything: `-- --all --slow`. Read the summary.

## 16. Tuning

| Key | Game | Brief fixture | Stage |
| --- | --- | --- | --- |
| `plots.enabled` | true | false | P2 |
| `plots.most_worse_percent` | 90 | 90 | P2 |

The tutorial slide reads the existing `onboarding.days`.

## 17. Decisions this brief takes

Each takes the requirements' [P] default unless it says otherwise.

1. **PB1. Plot content is loaded and checked whatever the switch;** `plots.enabled` turns the runner on. A broken hand edit is caught before anyone turns plots on, and `test_data` keeps `data/` clean. It is on in `data/tuning.json` from P2, which changes nothing until there is content.
2. **PB2. Loaded plot records are read-only** (LOD-1), and the runner keeps all its state in `PlotWorld`.
3. **PB3. One villain; a newer format anywhere in a plot leaves the whole plot out,** and a newer villain file leaves out every plot. A plot with a piece missing could not run as written (EXP-3).
4. **PB4. A fact's scope is its plot and its villain.** Any of a plot's content may name any of its facts, its beats' facts, or the villain's. The workbench's own scope may be narrower; the game is never stricter.
5. **PB5. Bands carry track changes as `tracks: {track: change}`.** RUN-11 needs them and the workbench page doesn't show them (R14).
6. **PB6. The fallback comes last in its track and nothing blocks it.** A route after the fallback could never be active, and a blocked fallback would let a plot starve (DES-4).
7. **PB7. Priorities differ within a variant group.** A tie is where the workbench's simulation and the game could disagree (TST-8).
8. **PB8. Exactly one first plot, with no `requires`.** On day 1 no flag can be set.
9. **PB9. Plot day 1 is the start day; anchors count days after.** RUN-1's example (days 6 to 10 sliding to 8 to 12 for a plot starting on day 1) fixes the first; "days after" is the plain reading of the second.
10. **PB10. Beats slide past the tutorial week whether or not the tutorial is played** (open question 2's default). The same content then gives the same days in every game.
11. **PB11. A window runs from the day its beat appears, for every entry, and each slip resolves on its own:** a slip not dispatched when the window closes is ignored, whether or not a sibling slip was sent. RUN-9's wording ("if no slip has been dispatched ... each unsent slip") reads both ways; QST-3 says each slip is dispatched and resolved on its own.
12. **PB12. P2 applies a band's flags, track changes and awareness.** Standing is EFF-4, which needs the town's standing or `sim/repute.gd`, both visible to the player, so it waits for P10 with the other effects. Aftermath and world prose go to the inspector.
13. **PB13. The stage follows the highest progress reached and never goes back.** A town that has seen the dead walk does not forget it, and stage effects apply once.
14. **PB14. A keyed draw per beat, with nothing saved.** As the house rule; a draw cannot shift when another rule is added.
15. **PB15. A stand-in finale night in P2:** as if the clerk sent nobody. Without it no plot could end, and the gap and the next plot (which the brief asks of P2) could not run. P7 replaces it.
16. **PB16. At a plot's end, open slips resolve as ignored,** their flags and awareness applying and their track changes dropped. P3 decides what becomes of such a quest on the board.
17. **PB17. A game with no plot state starts the first plot at its next morning,** so content added to a running campaign plays.
18. **PB18. Awareness is a percentage, a whole number from 0 to 100, and carries into the next plot as it is** (David, 8 December: VIL-3's "keeps its percentage" means awareness is a percentage). Changes are percentage points, held at 0 and 100; reaction levels and modifiers' `awareness_at_least` are percentages.
19. **PB19. Worse percents sum, held at `plots.most_worse_percent` (90),** so a plot never starts with its finale already due.
20. **PB20. A plot's start day is the next day plus the gap plus its modifiers, never sooner than the next day.**
21. **PB21. The next plot is chosen when the last ends,** by id order among those whose prerequisites hold then, and starts on its day whatever is set in the gap.
22. **PB22. Visit beats never appear in P2.** A visit with no visitor at the door would only take its group from a quest beat.
23. **PB23. A ripple-entry beat appears and takes its group,** with nothing to post, as QST-4 says it never becomes a quest.
24. **PB24. An observed beat appears and its window runs from then;** it becomes posted in P3 when the clerk learns one of its facts.
25. **PB25. Place state is a table of its own, `fallen_places`, written only by `Places.fall`,** saved like the plot's state. A place stays fallen until something clears it (David, 8 December: keep it fallen for now; N2).
26. **PB26. The World tables live in one holder, saved only once a plot has started.** The snapshot of a game with no plots is unchanged, so neither golden master moves (LOD-4).
27. **PB27. The save version goes up once, in P2,** with a step that changes nothing, after recording `save_v15.save`.
28. **PB28. Eight event types, with no people and no file; a flag or awareness change rides in the facts of the event that made it** (WLD-2).
29. **PB29. F3 gets a plot page,** cycling hidden, the page of today, the plot page.
30. **PB30. Villain and agents name a code-drawn `figure`,** in place of portraits and sprites (drawn art is cut; R6).
31. **PB31. A fact's `place` is a place id from `data/places/`,** and a fact that lands on the map must have one. The regional map will refine places.
32. **PB32. `deadline_day` 0 means no deadline;** the fallback is then active only when every other route is blocked.
33. **PB33. The last finale result must cover every place the finale can take,** so every night has a result without a special "no limit" value.
34. **PB34. Quest files never carry `plot`, `beat` or `slip`;** the game sets them on quests made from slips (P3).
35. **PB35. `tells` are fact ids, checked and shown by the inspector; nothing else reads them yet.** The requirements name the field without saying what reads it.
36. **PB36. A key fact's ways are counted per source** (one slip's observation and the same slip's loot are two; the same ripple at three clarities is one), including recon and visits though they wait.
37. **PB37. Names are checked against every person the game has** (9.1), not only the three folders NAM-2 names; a shared family name is only a warning.
38. **PB38. Reserved fields (`standing`, `effects`, `hall_mood`, `helpers`) are lists, loaded, and listed as waiting when not empty,** since their shapes come with WB-6 and P7.
39. **PB39. Waiting warnings are one line per plot,** so a full plot does not flood the list.
40. **PB40. Plot history's `lessons` stay empty until P8,** and P2 triggers no villain lesson.

## 18. Open questions

**The requirements' section 19.** P1 and P2 depend on two; each takes the default and is flagged here.

1. **Is "plot" the right name (NAM-1)?** P1 depends on it: folders, classes, fields. **Default taken: plot.** Renaming later is a search and replace over `data/plots/`, `sim/plot*.gd` and the docs, plus the export.
2. **Do beats wait for the end of the tutorial week (RUN-1)?** P2 depends on it. **Default taken: they wait,** and slide (PB10).
3. to 8. Not needed by P1 or P2: the disruption check (P3), the visit's candle and the caught agent (P6), strike layers and wave helpers (P7; P1 only reserves `helpers`), and after the villain is caught (P8). P1 checks the fields these touch, whatever the answer.

**New questions.**

- **N1. What does "awareness keeps its percentage" mean (VIL-3)?** Answered (David, 8 December): awareness is a percentage, 0 to 100, and carries over as it is (PB18).
- **N2. When does a fallen place come back (FIN-10, FIN-11)?** FIN-10 says a place stays fallen "until the plot is over"; FIN-11 says a later plot may offer to reclaim one, which suggests it stays fallen after. Answered for now (David, 8 December): keep it fallen (PB25). P7, which first reads it, should ask again.
- **S1. The stale slow fixture** (section 2). Answered (David, 8 December): record the year at scale again first, in a pull request of its own (section 20).

## 19. The workbench export

Don't wait on it: P1 and P2 are built and tested against the hand-written fixture. What `python workbench.py --export <game path>` must produce:

- **EXP-1 and WB-10.** The command writes the files of 6.1 and refuses to export while the workbench's checks report a problem, listing them.
- **EXP-2.** The layout of 6.1, one record per file. The workbench's "campaign" is written as a plot (NAM-1).
- **EXP-3.** `"format": 1` in every file.
- **EXP-4.** Stable output: keys in the order of the blanks in sections 6.3 to 6.10, every field written with its default (`""`, `0`, `[]`, `{}`, `false`), lists in authored order, two-space indent, a final newline.
- **EXP-5.** `purpose`, `notes`, `plan`, a beat's `stage` and `loudness`, a client's `believes` and `hides`, and a fact's `unlocks`, under `"writer"`.
- **EXP-6.** Copper as whole numbers; days as whole numbers (recon's half day is `0`); ranks as letters.
- **EXP-7.** When a game path is given: clients against `data/townsfolk/`, places against `data/places/`, roads against `data/roads/`, tags against `data/classes.json`, skills against the field skills and attributes, harm against the four words of 6.8.
- **WB-1.** Each slip's `distance_days`, `reward` in copper, `deadline_days` (0 for none).
- **WB-2.** Each slip's `rumours`, tag to line.
- **WB-3.** Slip and finale `place` as a place id, the described place kept as `place_text`.
- **WB-4.** `truth.visible_tags` left empty, for the game to derive, unless the writer marks them.
- **WB-5.** Recon days as whole days.
- **WB-8.** The workbench warns of a beat day inside the tutorial week; the game slides it anyway (PB10), and the writer should see the real days.
- **WB-9.** The sample agent renamed (14 uses Absalom Grieve; any name will do that clashes with nobody), and names checked against the game's people when a game path is set (9.1).
- **Also needed, from this brief:** bands' `tracks` (PB5); the slip's `debrief` in parts in place of the bands' `travel`, `main` and `ret` texts and the `hint` (changed 8 December 2026); slip fields flattened as in 6.7 (the workbench's `slip.description` as `client_text`, `slip.rank` as `claimed_rank`, `slip.party` as `party_asked`, `client.who` as `client`, `client.patience` as `interview.patience`); facts' `place`, `stale_after` and `warns_days`; beats' `kind`, `appear` (the workbench's "day 6-10" as `"days": [6, 10]`, and its flag or progress anchors), `window_days` as a number; visits in the shape of 6.8; villain and agents' `figure`; awareness as percentages (reaction levels, band changes, `awareness_at_least`); finale results' `max_places_lost`.
- **Not yet:** WB-6 (structured effects; the export writes `[]`) and WB-7 (replaced by `figure`).

## 20. Pull requests

Two, into `claude/pensive-gauss-91me3q`, each leaving the game playable, every test passing headless, and both golden masters unchanged.

1. **P1: plot content and its checks.**
   - Retire the quest field `threat` (9.2): the 73 files, `Quest`, `quest.md`, `threat.md`, the content README, `test_content_templates`.
   - `PlotContent` and the loader, formats, `GameData` fields; the fixture.
   - `PlotChecks`: the checks of section 7, names (9.1), warnings (section 8).
   - The templates and the how-to (section 10).
   - Tests of 15.2; the `plots` module in `tests/modules.json`.
   - README: status table row ("Plot stage P1"), "Rules the brief left open" for PB1 to PB8, PB30 to PB39, and the `data/quests/` row.
2. **P2: the plot runner.**
   - The eight event types and `test_event_types`.
   - `PlotWorld`, `fallen_places` and `Places.fall`; field kinds, hiding; save version 16 after recording `save_v15.save`.
   - `Plots` and the three clock steps; `plots.enabled` and `plots.most_worse_percent` in both tuning files.
   - The F3 plot page.
   - Tests of 15.3 to 15.8; the full run with `--all --slow`.
   - README: status table row ("Plot stage P2"), the rules PB9 to PB29 and PB40, the tuning table, and "Saving" (version 16).

Ahead of both (S1; David, 8 December): **the slow fixture recorded again,** a small pull request touching nothing else, so `--slow` passes on the base before P1 and P2 are checked with it. P1's branch takes it in by a merge until it lands.

## 21. For P3: where the debrief text goes

Q9 is merged, so P3 writes a plot quest's band text into the three-part debrief:

- `Debrief.build` calls `DebriefLayers.parts(party, quest, members, data, seed)`, which returns one part per layer the party reached, each `{"layer", "heading", "lines": [{"who", "text"}], "told_hazard"}`, with headings from `data/reports/debrief_layers.json`.
- For a quest made from a slip, the debrief is built from the slip's `debrief` (DEB-1, changed 8 December 2026), spoken by the party's lead: the ending for the band (`PlotContent.BAND_ENDING`), then what it cost the party in the game's shared wording with one of the slip's `harms`, then the `concern` for a job done (`undone` in the disrupted bands and `unfinished` in the hollow ones per DEB-2; a slip with no condition has only one, and says it), then the `next` line of the same name, or `failure`. A death is said first.
- With `resolution.layers` off, a trip has no parts; P3 then writes the band's `main` text in place of the generic gist.
- Volunteered observations (DEB-3) join the main part; asked ones join the debrief's questions as today.

## 22. Not in this brief

P3 onward: plot quests at the desk, case notes, the written interview, ripples, visits and chases, the finale's strike, waves and night screen, the villain across plots, recon, world effects and the clerk's map. TST-3 (a golden plot), TST-8 (the workbench agreeing with the game) and TST-9 (budgets with a plot running) need P3 or later. EVT-3's debug actions, unless David wants them in P2.

## 23. Done when

- Every test passes headless, read from the totals: every test there today, each new one, and both golden fixtures unchanged.
- With no files in `data/plots/`, the game plays exactly as today.
- With the fixture copied into `data/` and F3 on, a writer can watch `barrow_rising` run: the Hollin beat appearing on a day from 8 to 12, its window closing, the routes moving at the block and the deadline, the stages turning, the finale set and the stand-in night, then `cold_harvest` starting after its gap. Nothing of it shows anywhere but F3.
