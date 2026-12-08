# Rooms Build Plan: Testing, Training, Magic and the Infirmary

30 November 2026, revision 2. For Claude Code sessions working in `Dewerwork/guild_game`. Revised the same day after a check against the code at `7f3e022` and the Guild Staff doc; section 19 lists what changed.

This plan turns `rooms-and-testing-requirements.md` (draft 3) into eight build stages. Requirement IDs in brackets, such as (INF-14), point at that document. IDs such as TWN-6 point at `conversation-system-requirements.md`. Where the requirements left a detail open, or the code lacks a system the design assumes, this plan decides it and lists the decision in section 15 as D1, D2 and so on, so David can overrule it before or during the build.

The five staff are written up in the Guild Staff doc: <https://claude.ai/artifact/Uzb5v2Jy6UQVPqUg2sPVbM> (a Claude Docs doc, id `e2b124e8-4639-4201-aec8-ad0b9b5f4d28`, one tab per person). Read it with the Claude Docs connector. If the session cannot reach it, stop and ask David to export the tabs to Markdown.

---

## 1. How to work through this plan

- Build one stage at a time, in order. Each stage ends playable, with every old and new test passing, and the README current. Section 16 suggests how to split each stage into pull requests.
- At the start of a stage, read its section here, the requirement IDs it lists, the staff tabs it names, and the README.
- Every number this plan gives a starting value for is tuning. Put it in both tuning files.
- When a stage changes one of the decisions in section 15, say so in the pull request and in "Rules the brief left open" in the README.
- Ask David before: removing any player action other than `rank_test`; changing a cast sheet beyond the new fields this plan lists; or building a staff story beat that waits on a system marked "not in the code" in section 2.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q`, commit `7f3e022` (pull request #5). It holds everything merged so far: recruiting phases 1 to 4, tradespeople, the armoury, requests for work and searches. 32 test scripts, 316 tests.
- **The design documents are not in the repository yet.** At `7f3e022` no branch holds `rooms-and-testing-requirements.md`, `conversation-system-requirements.md` or `claude/stage-1-build-brief.md`. Before stage 1 starts, commit the first two, and this plan, under `docs/design/`. A session that cannot find them stops and asks David for them.
- **Running the tests in a cloud session.** Godot is not installed in the container. The 4.7.2 Linux build (`Godot_v4.7.2-stable_linux.x86_64.zip`) downloads from the GitHub releases page. Import the project, then run GUT, as the README says.
- **Next to the conversation work:** stage 1 of the conversation system (`claude/stage-1-build-brief.md`) may be built at the same time on another branch. Both touch `sim/adventurer.gd`, `sim/simulation.gd`, `sim/reactions.gd` and `ui/file_dialog.gd`. Whichever lands second merges the first. Section 14 lists the events this work writes to the event log once it exists.
- **The campaign is six months** (`calendar.months_in_campaign`), so the visiting examiner comes twice: at the end of month 3 and the end of month 6.
- **Not in the code yet,** though the design names them: the clerk's rank and promotions, coworkers, inquiries, the overarching threats, a purse for each adventurer, and the clerk's trust bond (conversation stage 1). Section 15 says what this plan does in place of each.

## 3. House rules this work must keep

From the existing code and README. Breaking any of them is a bug.

1. `sim/` stays plain GDScript with no nodes, testable headless.
2. Every player action is a method on `Simulation`, listed in `ACTIONS`, recorded with `_record()`, and replayed through `apply_action()`. Stamped actions spend `slot_costs.<action>` through `_stamp()`.
3. Tests, exams, drills, readings, treatments, every new nightly roll, and the rolls that turn a fate into a condition use a generator of their own, seeded from the simulation seed and a key, as `Growth.rank_up` does. They never draw from the main generator, so adding a test never changes the outcome of a quest in an existing replay.
4. The screen reads only the view functions. None of them may hold a hidden value. Hidden values go to `debug_view()` for F3 and tests.
5. What the player is offered may depend only on what the clerk knows (CON-3).
6. Content lives in `data/`. `GameData.validate()` checks it on start, and `test_data.gd` fails on any problem (CON-8).
7. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`. In the fixture, a new key that would change existing play gets the value that leaves it as it was, as `refusal.rank_gap` is 99 there: fatigue's fit effects 0, the walk-in, loss, grave-cold and mind chances 0, `conditions.hiding` 0, and so on. The 316 existing tests then pass unchanged, and new tests turn the rules on through `Helpers.brief_tuning(overrides)`. The fixture also runs a one-month campaign, so tests of anything later in the campaign set `calendar.months_in_campaign` themselves.
8. The README is kept current: the status table, How to play, Project layout, "Rules the brief left open", "Writing a character sheet", and the new "Writing a staff sheet" and "Writing a test".
9. Tests are GUT tests in `tests/`, run headless. Read the totals; do not trust the exit code.
10. Stamped buttons are in red ink, free ones in black.
11. Design documents use no em or en dashes. `test_cast_data.gd` checks the cast's; the new staff check does the same for `docs/staff/`.
12. Every reaction the simulation fires is listed in `Reactions.EVENTS`, with a default in `default_reactions` in `data/adventurers.json`. Cast sheets may override the new ones later, with David's say (section 1). Entries are flat changes to loyalty and morale, so where this plan scales a reaction by temperament ("scaled by ambition", "read through temperament"), `_react()` applies the scaling after it reads the entry.

The requirements' own constraints, CON-1 to CON-9, hold throughout: readings say why they are off (CON-1), only stamps move the clock (CON-2), people may refuse (CON-3), the guild pays only for what it orders (CON-4), relationships stay words (CON-5), tests can kill (CON-6), the same seed gives the same results (CON-7), content is data (CON-8), and tests read only what the sheets already hold, plus the few new fields in D21 (CON-9). Every cost, time, capacity and risk is tuning (ECO-3).

## 4. What exists today

| Piece | Where | What this plan does with it |
| --- | --- | --- |
| `Adventurer.Condition` (HEALTHY, HURT, BADLY_HURT), `injure()`, `heal_one_day()`, `heal_days_left`, `injury.*` tuning | `sim/adventurer.gd` | Stage 1 replaces it with a list of conditions. `condition` stays as a derived value for old callers (D1) |
| Fates on return (`FATE_HURT`, `FATE_BADLY_HURT`, `FATE_DEAD`) applied in `_arrive_parties()` | `sim/outcome.gd`, `sim/simulation.gd` | Stage 1 turns each fate into a named condition |
| `fit.per_hurt_member` (-5), `is_available()` barring the badly hurt | `sim/fit.gd`, `sim/adventurer.gd` | Stage 1: each condition carries its own fit effect and a "bars dispatch" flag (INF-18) |
| Figures drawn by condition name: plaster, bandaged arm, sling | `ui/art/figures.gd` `_injuries()` | Stage 1 maps the worst visible condition to these looks and adds looks for losses |
| `rank_test` (20 c, stamped, true rank, can go stale), `tested`, `tested_rank`, `tested_day` | `sim/simulation.gd`, `ui/file_dialog.gd`, `ui/sign_up_dialog.gd`, `test_money.gd` | Stage 2 removes it (EXM-14) |
| `set_file` re-rates anyone freely | `sim/simulation.gd` | Stage 2: only while the rank is unexamined (D6) |
| `rank_on_file`, `claimed_rank`, `form_rating` | `sim/adventurer.gd`, `sim/sign_up.gd` | Stage 2 adds certification |
| Growth: experience lifts the true rank, out of sight | `sim/growth.gd` | Unchanged. The certified rank lags behind it (EXM-3) |
| Refusals: `refusal.rank_gap` measured from `rank_on_file` | `Simulation`, near line 2030 | Unchanged. Sending above the file is allowed (EXM-18) |
| Requests for work at the desk | `sim/work_request.gd` | Stage 2 adds a second kind: asking to sit an exam (EXM-7, EXM-8) |
| Attributes, field skills, temperament, talents, chemistry, dreads, `masks_morale` | Sheets and `sim/` | Read by every test |
| `chemistry_bonus` | `sim/adventurer.gd` | Drills and sparring add to it (stages 5 and 6) |
| Story beats with conditions and effects | `sim/story.gd`, `data/dialog/story.json` | Stage 8 widens beats to the staff |
| Calendar of eight slots a day | `sim/calendar.gd` | Each new stamped action gets a `slot_costs` key |
| Desk budget and purse | `sim/money.gd` | Pay for tests, treatments and wards |
| Loot items | `sim/loot.gd`, `data/items.json` | Stage 7 adds unknown effects and curses |

## 5. Shared pieces

Built once, in the stage that first needs them, and widened later.

### 5.1 Staff records (stage 1 onward)

- `data/staff/<id>.json`, one per person, loaded by `GameData` beside the cast. Ids: `margery_thole`, `jory_brask`, `hugh_tallis`, `hester_lune`, `thava_sorn`.
- Each stage adds the fields its room needs; stage 8 completes them. From stage 1: `id`, `name`, `people`, `age`, `post`, `room`, `proctor_skills` (test or kind to 0 to 3), `bias` (the ids of the rules that apply, with any parameters), `voice` (greeting, report opening, push, stop, overruled, death, goodbye, signature), and `report_lines`.
- `sim/staff.gd`: one member of staff and their live state: loyalty, morale, trust, liking, flags, and a list of the rules switched off (`bias_off`). Included in `snapshot()`.
- `sim/bias.gd`: every bias rule, by id, as code. Data says which rules a person has; an arc can switch one off without a code change (stage 8).
- `docs/staff/<id>.md`: the design sheet, copied from that person's tab in the Guild Staff doc. A test checks each sheet's "At a glance" table against its JSON, as `test_cast_data.gd` does for the cast.

### 5.2 The test-run engine (stage 2 onward)

New file `sim/test_run.gd`. One run is one exam, attribute test, drill or magic reading.

- **Fields:** `id`, `kind`, `def_id`, `room`, `day_booked`, `candidates`, `proctor` (a staff id or `"clerk"`), `clerk_may_play`, `ordered_by` (`"clerk"` or `"self"`), `paid_by` (`"desk"` or the adventurer's id), `round`, `step`, `extra_rounds`, `log` (lines in the order they happened), `state` (booked, running, done, called), `result`, and `report`.
- **Rounds.** Each round offers moves (PLY-2, PLY-3): `push`, `hold`, `change_tack`, `ask`, `twist`, `call`. A kind's data says which moves it allows. The proctor's advice for the round comes from their bias rules.
- **The action.** `test_move(run_id, move, arg)` is free and recorded. A clerk may play a run only if `clerk_may_play` is true. `call` is the one exception: the clerk may call any run held in the guild, whoever proctors it (DNG-3).
- **The candidate's say (PLY-4).** After a `push` or before a `call`, the candidate may object or ask to stop, by a rule on courage and ambition. Calling it against their wish fires the reaction `test_called_against_wish`.
- **Unplayed runs.** A run the clerk has not finished by the end of the day is played out by its proctor, by their rules, in `end_day()` (D10). When the clerk is the proctor, Hugh Tallis plays it out and signs it (D30). Away exams are always played by the examiner (PLY-7).
- **Who pays.** The run's `paid_by` pays its cost, and also pays for treating any harm it does (D29).
- **Busy.** A booked candidate cannot be dispatched until the run's time is over: until next morning for a half-day, day or overnight run; for the listed days for longer ones (D22).
- **Randomness.** Each run has its own generator, seeded from `"%d|run:%d" % [rng_seed, run_id]`.
- **Output.** A report (5.3), changes to the file, any harm as conditions (stage 1), reactions, and events (section 14).

### 5.3 Reports (stage 1 onward)

- `data/reports/<kind>.json`: templates in each proctor's voice, with blanks such as `{name}`, `{band}`, `{reason}` and `{observation}`, ending in the proctor's signature line.
- Reports arrive as a notice the next morning and are kept in the adventurer's file under Reports, newest first.
- Any reading pulled by bias, format, a condition or nerves carries its reason (CON-1, RPT-3). A test fails if any biased reading is written without one.

### 5.4 Requests to rooms (stage 1 for the Infirmary, widened in stage 3)

- Every stamped order that sends someone to a room goes through `Requests.follows(adventurer, room, purpose)`. The base chance comes from loyalty, which stands in for trust until the conversation bond exists (D3). Temperament and their regard for the room's staff move it (WAT-5).
- A refusal costs the slot already spent and nothing else, as a dispatch refusal does. The refusal is filed, and says why in their voice.
- Each room has `rooms.<room>.bookings_per_day` (ECO-1). The other desks take some of them (D9).

### 5.5 The adventurer's own coin (stage 1 onward)

New `Adventurer.coin` (D2). It starts at the value of the Coin item in their sheet's inventory (or `coin.default_start`). It grows by each quest share less what they send home, and pays for anything they choose for themselves: an exam they ask for, a treatment for an injury the guild did not cause, an instructor. It is hidden, and in `debug_view()`.

### 5.6 The inquiry record (stage 1 onward)

New `Simulation.inquiry_record: Array[Dictionary]`, each `{"day", "kind", "who", "detail", "refs"}`, in `snapshot()` and `debug_view()`. No view reads it until inquiries exist (D15). Its kinds, by the stage that first writes them:

| Kind | Stage | Written when |
| --- | --- | --- |
| `overrule` | 1 | The clerk signs someone fit over Sister Thole's advice (INF-14) |
| `above_file` | 2 | A dispatch sends someone two or more ranks above their file (EXM-18) |
| `exam_far_above` | 2 | A death in an exam two or more ranks above true rank that the clerk ordered or approved (DNG-5) |
| `certified_death` | 2 | A death on a quest at a rank the clerk certified (EXM-17) |
| `warning_ignored` | 4 | A quest that a filed warning bore on fails (RPT-7) |

### 5.7 Draft fields and warnings (stage 1 onward)

`GameData` gains `warnings()` beside `validate()`. Fields marked `"draft": true` (D21) and staff beats that wait for a missing system (D20) are reported there, not as errors. `test_data.gd` prints the warnings and fails only on errors.

---

## 6. Stage 1: Conditions, fatigue and the Infirmary

**Covers:** INF-1 to INF-19, RM-1, RM-2 (the Infirmary), WAT-3 (Infirmary orders), 5.1, 5.3, 5.4, 5.5, 5.6 and 5.7. **Staff:** Sister Margery Thole, her "In the infirmary" section.

### 6.1 What it delivers

- Every injury is a named condition with a place, a severity and its own effects, and someone can carry several.
- Everyone tires, and fatigue costs them.
- People hide injuries, and the debrief reports only what they admit.
- The clerk can have someone assessed and treated, and can sign them fit over Sister Thole's advice, with consequences if the quest fails.
- Untreated conditions can get worse and can kill. People can die in the Infirmary.
- Hob's knees, Maren's shield arm and Dunmore's leg are hidden lasting harm from the day each of them signs on. All three are applicants, arriving on days 6, 30 and 25.

### 6.2 Conditions

New file `data/conditions.json`. One entry per condition:

```json
{
  "id": "cracked_ribs",
  "name": "Cracked ribs",
  "kind": "wound",
  "severity": 2,
  "places": ["torso"],
  "visible": false,
  "heal_days": 6,
  "effects": {"fit": -5, "attributes": {"constitution": -2}, "skills": {"heavy_combat": -1}},
  "bars_dispatch": false,
  "pain": 2,
  "treatments": {"rest": {"days_saved": 1}, "care": {"days_saved": 3}, "temple": {"cures": true}},
  "untreated": {"after_days": 4, "chance_percent": 20, "becomes": "punctured_lung"},
  "from": {"tags": ["heavy_combat", "beasts", "traps"], "fates": ["hurt", "badly_hurt"]}
}
```

- **Kinds** (INF-4): `fatigue`, `wound`, `sickness`, `lasting`, `loss`, `magical`, `mind`.
- **Severity:** 1 minor, 2 moderate, 3 serious, 4 grave. `heal_days` null means permanent.
- **Pain:** 0 to 3. Pain 0 means the holder is not in pain.
- **Felt:** optional `felt`, default true. False for conditions the holder would not notice: grave-cold, curses and fey glamour. A bargain-mark is felt; its holder made the bargain.
- **The validator** refuses a `bars_dispatch` condition below severity 3.
- Write about 40 conditions to start, covering every row of INF-4. Losses: fingers, an eye, a hand, an arm, a foot, a leg. Mind: shaken, nightmares, battle shock, grief. Magical: grave-cold and wild-magic burns in this stage; curses, bargain-marks and fey glamour arrive with the Lantern in stage 7, but their entries go in now.

On `Adventurer`:

- `conditions: Array[Dictionary]`, each `{"uid", "id", "place", "since_day", "heal_left", "treated": [], "aware": bool, "hidden": bool, "known": bool, "source"}`. `source` is `"quest:<party id>"`, `"exam:<run id>"` or `"own"` (INF-17). Three separate facts:
  - `aware`: the holder knows they have it. It starts as the entry's `felt`, and turns true when anyone names the condition to them.
  - `hidden`: the holder is keeping it from the guild.
  - `known`: it is on the clerk's file. **Only known conditions appear in any view**, including the dispatch form and the hall.
- `fatigue: int`, 0 to 100.
- `condition` becomes a derived value: the worst severity mapped to HEALTHY (none), HURT (1 or 2) or BADLY_HURT (3 or 4), so existing callers keep working while they move (D1). `injure(HURT)` and `injure(BADLY_HURT)` stay as shims that add a generic `hurt` or `badly_hurt` condition, aware and known and never hidden, so old tests pass unchanged.
- **Dispatch (D27).** What the dispatch form offers reads known conditions only: someone with a known `bars_dispatch` condition is not offered. Inside the simulation, anyone with a `bars_dispatch` condition cannot go. If the clerk dispatches someone whose barring condition is not known, they refuse at the desk, through `_refusal_line()`. The refusal says what is wrong in their voice, and the condition becomes known. This is a safety net: barring conditions cannot be hidden (D28).
- Cast sheets gain an optional `conditions` list at start: Hob's knees, Maren's shield arm and Dunmore's leg, all aware, all hidden, all lasting harm. Draft them from `docs/cast/*.md` and mark them `"draft": true`.

**From a fate to a condition.** `Conditions.from_fate(fate, quest, generator)` replaces the two `injure()` calls in `_arrive_parties()`. Its generator is seeded `"%d|conditions:%d:%s" % [rng_seed, party.id, member_id]`, never the main one (house rule 3). A hurt fate gives a severity 1 or 2 condition, chosen by the quest's tags and hidden hazards through each entry's `from`. A badly hurt fate gives a severity 3, with `conditions.loss_percent` of a loss. Undead quests add `conditions.grave_cold_percent` of grave-cold. After a death or a badly hurt partner, each survivor may gain a mind condition, by courage and empathy. Store the condition's id in any event, as the stage 1 brief asks.

Keep today's two shortcuts from `_arrive_parties()` (`sim/simulation.gd:1747`): a hardy Constitution and a medic in the party each take a day off each new condition's `heal_left`, to no less than 1.

**Fit (INF-18).** `Fit.breakdown` stops counting `hurt` members and sums each member's condition fit effects and fatigue band instead. Attribute and skill effects apply wherever attributes and skills are read. Keep `fit.per_hurt_member` only for members passed in the old shape, so `test_fit.gd` examples still pass.

**Healing.** Each morning in town, except the day they come back, `heal_left` falls by one for each healing condition, more in a bed or with care. Lasting harm and losses never heal.

**Fatigue (INF-5).** It rises with each day of quest work, each test, and (in stage 5) training. It falls each day in town, faster in a bed. Bands:

| Band | Fatigue | Effect |
| --- | --- | --- |
| Rested | Under 30 | None |
| Tired | 30 to 59 | Fit -2 |
| Worn out | 60 to 79 | Fit -5. Harm chances in runs rise by `fatigue.worn_out_harm_percent` of themselves. When a quest's tier hurts one member, a worn-out member is that much more likely to be the one |
| Exhausted | 80 and over | Fit -10; morale `fatigue.exhausted_morale` a day; refuses work at morale up to `fatigue.exhausted_refusal_morale` above `refusal.morale_at` |

**Hiding (INF-7, INF-8).** When a condition is gained on a quest, its holder hides it if `conditions.hiding` is 1 and `Conditions.hides()` says so: a rule on courage and ambition, or `masks_morale` for a mind condition, against the condition's pain. Some conditions cannot be hidden (D28): any with `bars_dispatch`, and any visible one of severity 3 or more, because it shows. A hidden condition is not known, so it is in no view and is not drawn in the hall. The debrief lists only what was admitted, as they describe it. If a hidden or unfelt condition worsens into one that cannot be hidden, it becomes known that morning, with a line in the day log.

### 6.3 The Infirmary

- **Beds:** `infirmary.beds` (4). Rest and care need a bed; temple healing and surgery need one for their listed days. With no bed free, rest happens at home, at `infirmary.home_rest_percent` of the speed (INF-13).
- **Actions:**

| Action | Stamped | What it does |
| --- | --- | --- |
| `assess(adventurer_id, look_for := "")` | Yes | Sister Thole examines them. `look_for` may name a kind, such as `"mind"`, which is how the clerk gets past her bias (INF-6) |
| `treat(adventurer_id, condition_uid, treatment_id)` | Yes | Admits them for a treatment, if they agree and a bed is free (INF-10) |
| `sign_fit(adventurer_id)` | Yes | The clerk signs them fit over her advice (INF-14). Refused for anyone with a known condition that bars dispatch. The signature holds until they next leave town (D33), and writes an `overrule` entry to the inquiry record (5.6) |
| `discharge(adventurer_id)` | No | Frees a bed; they rest at home. Not `send_home`, which would read like sending money home (`sends_home_percent`) |
| `fit_limb(adventurer_id, item_uid)` | No | Fits an armoury item bought from a tradesperson: a hand, a hook or a leg |
| `sit_with(adventurer_id)` | No | The talking treatment until conversation stage 1 exists: eases a known mind condition by one step, once a day (D4) |

- **Assessment** uses Sister Thole's proctor skills from her sheet. At skill 3 she finds every condition, except one hidden by someone with Deception 3 who is not in pain (pain 0), which she finds on a second assessment. She finds lasting harm on the first look. Magical conditions she notes as "cold to the touch, not mine". What she finds becomes known, and the holder becomes aware of it. Bias rules (5.1): `low_spirits`, `late_clearing`, `no_temple_healing`, `walkout_report`, as written in her sheet.
- **Fit for duty.** Each adventurer has a `cleared_day`: the day their last known condition heals, plus her `late_clearing` days. A condition found later moves it. Unknown conditions never move it, so the dispatch form gives nothing away (D27). The dispatch form marks anyone not cleared. Ticking them asks "Sign them fit over Sister Thole's advice?" Yes calls `sign_fit`, which spends its own slot; then the dispatch stamps as usual. There is one way to overrule, from the Infirmary or the form. The party records who went out under a signature.
- **When an overruled quest fails (INF-19).** At the debrief, the overruled member gets the reaction `overrule_failed`. Other members get `overrule_failed_party` if the overruled member's condition took 5 or more off the fit. The condition worsens one severity step. Sister Thole's trust and morale move as her sheet says. If the quest succeeds, an overruled member with Ambition 60 or more gets `overrule_trusted`.
- **Getting worse (INF-11).** Each night, a condition with an `untreated` rule and no treatment rolls, on its own generator, to become its `becomes`. A grave condition left untreated past its `untreated.after_days` kills with `conditions.grave_untreated_death_percent` a night.
- **Dying in town (INF-12).** A new path, `_die_in_town(adventurer, cause)`, does what a death at a debrief does now: notice, `deaths_seen`, off the roster, reactions. In the Infirmary the notice carries last words, from an optional sheet field `last_words` or generic lines.
- **Coming in alone (INF-7).** Each morning, anyone in town with a condition they are aware of, severity 2 or more, may walk in. The chance rises with pain and falls with courage, ambition, and coin below the cost. They pay. A walk-in is assessed without a stamp, so what she finds becomes known.
- **Who pays (INF-17).** The desk pays for anything whose `source` is a guild-ordered quest, whoever asks. For harm from a run, whoever paid for the run pays (D29): the desk for an exam the clerk ordered, the adventurer for one they asked for. The adventurer pays for the rest, even when the clerk orders it, and may refuse for the cost.
- **Losses (INF-15).** A loss applies its effects for good. Retraining arrives in stage 5, re-examination in stage 2. Fitted limbs restore part of a loss's effects: the blacksmith (`t_smith` in `data/traders.json`) gains them as stock.
- **Visits (INF-16).** Each day, anyone in a bed may be visited by someone in town whose feeling toward them (`Chemistry.feeling()`) is 4 or more, which lifts their morale by `infirmary.visit_morale`. The clerk can talk to anyone in a bed for free, as in the hall.

### 6.4 Screen

- **Top bar:** an Infirmary button in brass, like Armoury, until stage 3 turns the rooms into views.
- **Infirmary dialog:** four beds as cards, each with name, known conditions, days to clearance and treatment, and buttons for Assess, Treat (a list with costs), Sign fit (red) and Send home.
- **File:** Conditions (known ones only), a fatigue word, and the clearance line.
- **Hall:** the worst known visible condition chooses the existing look. Add looks for a pinned sleeve, a crutch and an eyepatch.
- **Debrief:** injuries by name and place, as admitted.
- **F3:** every condition with its aware, hidden and known flags, fatigue numbers, clearance days, the inquiry record, and Sister Thole's state.

### 6.5 Data and tuning

| File | Holds |
| --- | --- |
| `data/conditions.json` | The conditions (6.2) |
| `data/treatments.json` | rest, care, temple, surgery, fitted_limb, talking; wardwork waits for stage 7 |
| `data/staff/margery_thole.json` | Her room fields (5.1) |
| `data/reports/assessment.json` | Her report templates |
| Cast sheets | `conditions` at start, optional `last_words` |

| Key | Start | Meaning |
| --- | --- | --- |
| `infirmary.beds` | 4 | INF-13 |
| `infirmary.home_rest_percent` | 50 | Healing speed at home |
| `infirmary.late_clearing_days` | 2 | Her bias, 3 after anything badly hurt |
| `infirmary.late_clearing_bad_days` | 3 | |
| `infirmary.walk_in_percent` | 20 | Base chance of coming in alone |
| `infirmary.visit_morale` | 2 | INF-16 |
| `conditions.loss_percent` | 5 | A loss on a badly hurt fate |
| `conditions.grave_cold_percent` | 25 | On undead quests |
| `conditions.mind_after_death_percent` | 30 | Before courage and empathy |
| `conditions.grave_untreated_death_percent` | 5 | A night, once a grave condition is past `untreated.after_days` |
| `conditions.hiding` | 1 | 0 turns hiding off; the fixture uses 0 so old tests see every injury |
| `fatigue.per_quest_day` | 6 | |
| `fatigue.recover_per_day` | 10 | In town |
| `fatigue.recover_in_bed` | 20 | |
| `fatigue.bands` | `[30, 60, 80]` | Tired, worn out, exhausted |
| `fatigue.fit` | `[0, -2, -5, -10]` | By band |
| `fatigue.worn_out_harm_percent` | 10 | Worn out: harm chances up by a tenth of themselves |
| `fatigue.exhausted_morale` | -1 | A day, while exhausted |
| `fatigue.exhausted_refusal_morale` | 15 | Exhausted: refuses work at morale up to this far above `refusal.morale_at` |
| `money.assess_cost`, `money.care_cost`, `money.surgery_cost` | 5, 10, 80 | INF-9 |
| `money.temple_cost` | `[50, 90, 140, 200]` | By severity |
| `money.bed_cost_per_day` | 2 | |
| `slot_costs.assess`, `.treat`, `.sign_fit` | 1 each | |
| `coin.default_start` | 20 | 5.5 |

### 6.6 Tests

- `test_conditions.gd`: fates become conditions by tag; severities map to the old three; effects reach fit, attributes and skills; healing, with the hardy and medic days off; lasting harm and losses never heal; the shims keep old calls working; turning fates into conditions never changes a later quest roll.
- `test_hiding.gd`: aware, hidden and known stay separate; no view (file, hall, dispatch form, debrief) shows an unknown condition; barring and visible severity 3 conditions cannot be hidden; a hidden condition that worsens past hiding becomes known; an unknown barring condition shows up as a refusal at the desk.
- `test_fatigue.gd`: rises, falls, bands and their effects.
- `test_infirmary.gd`: assessment by skill; `look_for` gets past `low_spirits`; Deception 3 with no pain hides until a second look; lasting harm found on the first look; beds and home rest; clearance from known conditions only, with late days; `sign_fit` from the Infirmary and from the dispatch form, and both outcomes; worsening; death in town; walk-ins; who pays.
- `test_inquiry_record.gd`: an overrule writes its entry. Later stages add their kinds here.
- Update `test_injuries.gd` and `test_fit.gd` to the new model without losing any case they cover.

### 6.7 Done when

- All tests pass headless.
- Played by hand: Hal comes back from a hard quest and says it was a scratch. The debrief lists nothing. An assessment finds cracked ribs. Sister Thole clears him two days after they heal. You sign him fit early and send him out. The quest fails: Hal and his party lose morale, the ribs get worse, and her trust drops.
- The random campaign reports Infirmary occupancy, deaths in town, and how many conditions were hidden at debrief.

---

## 7. Stage 2: Rank exams and certification

**Covers:** EXM-1 to EXM-21, DNG-1 to DNG-6, PLY-1 to PLY-7 for exams, 5.2. **Staff:** Hugh Tallis (the Examiner's exam rules), Jory Brask (the D bout), Thava Sorn (away exams and seats).

Build it in two parts. Part A is everything in the guild (F to D). Part B is the visiting examiner (C to S).

### 7.1 Certification

- `Adventurer` gains `examined: bool`, `exams: Array[Dictionary]` (`{"run", "day", "rank", "margin", "signed_by", "reexam"}`), and `exam_wait: Dictionary` (rank letter to the first day they may sit it again).
- At sign-up the rating goes on file with `examined` false (EXM-4). The starting roster begins examined at the rank on file (D7).
- `set_file` refuses a rank change once someone is examined: "Only an exam changes a certified rank." (D6)
- The file shows "D, unexamined" or "D, certified day 12, signed H. Tallis".
- **Remove `rank_test`** (EXM-14). All of these go, or move to exams:
  - The action, its `ACTIONS` entry, `slot_costs.rank_test` and `money.rank_test_cost` (in both tuning files).
  - `tested`, `tested_rank` and `tested_day` on `Adventurer`, in its `snapshot()`, and in `adventurer_view()` and `sign_up_form_view()` (`sim/simulation.gd:1197` and `:1307`).
  - The sign-up conversation's knowledge of it: `pred_tested`, `lookup_tested_rank`, and `"tested"` and `"tested_rank"` in the fact lists at the top of `sim/sign_up.gd`; the `"tested"` node in `data/dialog/sign_up.json`; and the `interject("tested", …)` call at `sim/simulation.gd:718`. Sitting The Mark at the desk takes their place.
  - The buttons in the file and sign-up dialogs, and the `TestedRank` label in `ui/sign_up_dialog.gd:157`.
  - `_on_rank_test` and `_on_sign_up_rank_test` in `ui/main.gd`, and the README.
  - The calls in `tools/random_player.gd`, `tools/screenshot.gd`, and the tests in `test_behaviour.gd`, `test_growth.gd`, `test_money.gd`, `test_sign_up.gd` and `test_ui.gd`.
- **The sign-up desk** offers The Mark instead: an applicant may sit the F exam before signing, the one exception to EXM-21 (D5).
- Dispatch records `above_file_by` on the party (EXM-18). Two or more ranks above writes an `above_file` entry to the inquiry record (5.6).

### 7.2 Part A: exams in the guild

**Data.** `data/exams.json` holds every exam from EXM-6: rank, name, who runs it, venue (guild or away), parts, rounds per part, what each round tests (attributes, field skills, quest tags, talents), days, cost and danger level.

| Exam | Parts and rounds |
| --- | --- |
| F, The Mark | Sign or make your mark (reads), the pack laps (one round of Strength, one of Constitution), five questions (Intelligence, Wisdom). 4 rounds, so a clear pass is possible (D25) |
| E, The Cellar | Perception, traps and Dexterity, nerve, beasts. 4 rounds |
| D, The Bout and the Brief | The bout against Jory: 4 rounds, and up to 2 more by a push (heavy combat, Strength or Dexterity, Constitution). The Brief: 2 rounds (Intelligence, Wisdom, and talents such as The Plan), judged by whoever signs. The exam's margin is the lower of the two parts' margins (D26) |

**A round.** The candidate wins a round if a roll of 1 to 100 is at or under:

```
exams.base
+ exams.per_rank_gap × (true rank − exam rank)
+ exams.per_skill_point × the part's skill
+ exams.per_attribute_step × (attribute − 10) / 2
+ conditions' and fatigue's fit effects
− exams.nerves when Courage is under 40 and Ambition is 60 or more (RPT-8)
```

**Margin (EXM-5).** Rounds won minus rounds needed (half the part's set rounds, rounded up): +2 or more is a clear pass, +1 a pass, 0 a narrow pass, -1 a fail, -2 or less a clear fail. A bias step moves the margin one place. In an exam with more than one part, each part has its own margin, and the exam's margin is the lowest (D26).

**Pushing (D24).** In an exam, `push` after a part's last round asks for one more round of that part, up to `exams.extra_rounds` (2) per exam. An extra round won adds one to the part's margin. A lost one takes nothing off it, but rolls for harm like any lost round. The candidate has their say after a push (5.2, PLY-4). A proctor playing a run out pushes by their sheet's rules.

**Danger (DNG-2).** Each lost round rolls for harm on the run's generator, by venue and gap:

| Gap | In the guild: hurt, badly hurt, death % | Away: hurt, badly hurt, death % |
| --- | --- | --- |
| At or below true rank | 5, 0, 0 | 15, 3, 0 |
| One above | 25, 5, 0 | 35, 12, 0 |
| Two above | 40, 20, 0 | 45, 30, 4 |
| Three or more above | 50, 35, 3 | 40, 45, 15 |

Harm becomes conditions through `Conditions.from_fate`, with source `"exam:<run id>"`.

**Who runs it.** The clerk runs it if their rank allows (EXM-15) and the candidate is on their caseload (EXM-21). Otherwise Hugh Tallis runs and signs it (EXM-16). Jory fights every D bout. His shoulder rule from his sheet applies past round 4, so only in rounds a push has added: the shoulder may lock, with the chance rising each round (`exams.shoulder_lock_percent`, then `exams.shoulder_lock_rise` more each round). A run the clerk proctors and leaves unfinished is played out and signed by Hugh (D30).

**Calling it (DNG-3).** The clerk can call any exam held in the guild, whoever proctors it (5.2). Proctors call by their rules: Hugh at distress or hurt; Jory as his sheet says (`never_call_brave`). Hugh's `claim_on_file` rule and Jory's `generous_bout` rule apply as written in their sheets. Hugh's rule compares the claim with "the rank they were first certified at"; until someone has a first certification, it reads the rank on file in its place (D31). A called exam certifies nothing and starts the waiting period, but never lowers a certified rank (D35).

**Actions.**

| Action | Stamped | What it does |
| --- | --- | --- |
| `order_exam(adventurer_id, rank)` | Yes | Books an exam today. Checks caseload, authority for clerk-run exams, the waiting period (EXM-9), the desk budget, and a free booking. The desk pays (EXM-7) |
| `test_move(run_id, move, arg)` | No | 5.2 |

**Asking to sit an exam (EXM-7, EXM-8).** `WorkRequest` gains a kind: someone comes to the desk asking to sit the next rank's exam. Ambition drives it (`exams.ask_ambition_at`). Hal Dray will ask often. Granting it books the exam at their cost from their coin (`ordered_by` `"self"`, `paid_by` their id), so treating any harm it does is theirs to pay for too (D29). Refusing works as refusals do now.

**The clerk's rank (D8).** New `Simulation.clerk_rank`, set from `clerk.start_rank`. `exams.clerk_authority` lists the highest rank the clerk may sign at each clerk rank. Promotions are not in this plan; until they exist, Hugh signs E and D.

**Re-examination (EXM-13).** An exam at or below someone's certified rank is a re-examination. Failing it lowers the certified rank by one (D12).

**Death (DNG-5)** uses `_die_in_town` from stage 1. If the gap was two or more and the clerk ordered or approved the exam, it writes an `exam_far_above` entry to the inquiry record (5.6).

**Hurt in an exam (DNG-6).** Anyone hurt goes straight to the Infirmary: into a free bed if there is one, and assessed there without a stamp.

**The clerk's signature (EXM-17).** `signed_by` stays on every exam. If someone dies on a quest at a rank the clerk certified, that death writes a `certified_death` entry to the inquiry record, naming the exam.

**Reactions:** `exam_passed` and `exam_failed`, each scaled by ambition; `exam_called_against_wish`. Until gossip exists (conversation stage 3), a pass or a failure puts a line in the day log for the hall to see (EXM-10, SOC-3).

### 7.3 Part B: the visiting examiner

- **Visits (EXM-19).** Every `examiner.months_between` months, on the last `examiner.visit_days` days of the month. A notice announces the visit `examiner.notice_days` days ahead. Nominations close the day before it starts.
- **Nominating.** `nominate(adventurer_id, rank)` is stamped: own caseload, C, B or A, one nomination each per visit. The cost falls due on the exam day: the desk pays for the clerk's nominations, the candidate for their own requests.
- **The other desks (D9).** New `data/desks.json` lists the coworkers: Odo Fenn, and two placeholder names for David to change. At each visit each desk fields `desks.nominees_min` to `desks.nominees_max` nominees, generated on the visit's own generator, with a rank to sit and a seniority. They are names on the seat list, not people, until coworkers join the social simulation.
- **Seniority (EXM-20):** `quests completed × 3 + weeks in the guild + years adventuring before joining × 4`. Cast sheets gain an optional `years_adventuring`, drafted from their timelines and marked `"draft": true`. Ties go to the earliest nomination.
- **Seats (EXM-20).** Three a day, one on a day with an A or S exam. A and S exams take the first days, one a day; C and B fill the rest, three a day, by seniority (D13). When nominations close, a notice posts the seat list: who sits, on which day, and who waits for next time.
- **Away (PLY-7).** Seated candidates leave town for their exam's days. The tracking book shows them "at the quarry", with a return day. The clerk cannot play these runs. They return with the examiner's report, read like a debrief.
- **The last visit.** With a six-month campaign, the second visit takes the campaign's last five days, so some candidates will still be away when it ends. On the last day, before the campaign summary, every run still away is played out, and its report and any harm arrive (D32).
- **Thava's rules** from her sheet: `nerve` (Courage 75 or more gains a step), `no_excuses` (a candidate who explains loses a step), `never_calls` (C and B only at badly hurt, A and S never). Cast sheets gain an optional `explains`, default false. Set it true for Linna, Isaura and Corvin, as her sheet names.
- **Arguing.** `argue_result(run_id)` is free. It costs her trust and never changes the result.
- **S rank (EXM-12).** `petition(adventurer_id)` is stamped. Until the threats exist, a petition needs an A-rank certification and `exams.s_petition_quests` completed quests at A or above (D14). The examiner reads it on her next visit and seats an S exam if it holds.

### 7.4 Screen

- **File:** the rank line with certification, an Exams section, Order exam (red, ranks F to D; any rank above the clerk's authority says Hugh will run it), and Nominate (red) while nominations are open.
- **Exam scene:** a dialog like the conversation dialogs. The round log on the left, the candidate's figure, the proctor's comment, and numbered moves. It ends with the result stamped.
- **Tracking book:** candidates away at the quarry.
- **Top bar:** "Examiner: days 24 to 28" while a visit is announced.
- **Notices:** the visit announced, the seat list, each examiner's report.
- **F3:** each run's scores, rolls and harm rolls; seniority scores; the other desks' nominees.

### 7.5 Data and tuning

| File | Holds |
| --- | --- |
| `data/exams.json` | Every exam (EXM-6) |
| `data/desks.json` | The other desks |
| `data/staff/hugh_tallis.json`, `jory_brask.json`, `thava_sorn.json` | Their exam rules and voices |
| `data/reports/exam.json` | Report templates by proctor |
| Cast sheets | Optional `years_adventuring` and `explains` |

| Key | Start | Meaning |
| --- | --- | --- |
| `exams.base` | 50 | |
| `exams.per_rank_gap` | 15 | |
| `exams.per_skill_point` | 5 | |
| `exams.per_attribute_step` | 2 | |
| `exams.nerves` | 10 | |
| `exams.extra_rounds` | 2 | Rounds a push may add, per exam (D24) |
| `exams.shoulder_lock_percent`, `exams.shoulder_lock_rise` | 25, 25 | Jory's shoulder in round 5, and how much more each round after |
| `exams.wait_days` | 28 | EXM-9 |
| `exams.cost` | `{"F": 5, "E": 10, "D": 20, "C": 40, "B": 80, "A": 150, "S": 300}` | EXM-6 |
| `exams.harm_guild`, `exams.harm_away` | The danger table above | DNG-2 |
| `exams.ask_ambition_at` | 65 | |
| `exams.clerk_authority` | `["F", "E", "D"]` | Highest rank signed at clerk rank 0, 1, 2 |
| `clerk.start_rank` | 0 | D8 |
| `exams.s_petition_quests` | 3 | D14 |
| `examiner.months_between` | 3 | |
| `examiner.visit_days` | 5 | |
| `examiner.notice_days` | 28 | |
| `examiner.seats_per_day` | 3 | |
| `examiner.seniority` | `{"per_quest": 3, "per_week": 1, "per_year_before": 4}` | |
| `desks.nominees_min`, `desks.nominees_max` | 1, 4 | |
| `slot_costs.order_exam`, `.nominate`, `.petition` | 1 each | |

### 7.6 Tests

- `test_test_run.gd`: moves allowed per kind; the clerk may call a run they may not play; the candidate's say; end-of-day play by the proctor, and by Hugh for a clerk-run exam; busy candidates; who pays; own generators (a run never changes a quest's roll).
- `test_exams.gd`: margins, including a clear pass on The Mark and the D exam taking its lower part; pushes and extra rounds; each danger row; calling it; Hugh's and Jory's rules, with the shoulder only past round 4 and the claim on file before a first certification; authority; caseload; waiting periods; re-examination; death and the inquiry record; exam requests and who pays for their harm.
- `test_certification.gd`: unexamined sign-ups, the examined starting roster, `set_file` refusals, The Mark at the sign-up desk, `above_file_by`.
- `test_examiner.gd`: visit dates and notices; nominations; seniority and ties; seats on A and S days; the other desks; away runs and returns; runs settled on the campaign's last day; Thava's three rules; arguing; petitions. Set `calendar.months_in_campaign` to 6 in these tests; the fixture's is 1.
- Remove or rewrite every test that called `rank_test`, and the sign-up tests that read `tested`.

### 7.7 Done when

- All tests pass headless.
- Played by hand: Bram signs on unexamined at F. You run The Mark yourself; he passes clearly. You order his E exam and Hugh runs it. Hal asks to sit D; you grant it, Jory fights the bout and will not call it, and you call it in round 3, although Hugh runs the exam. Hal sits D again later and passes. At the end of month 3 you nominate Maren for A and Hal for C, and the seat list shows them among Odo Fenn's nominees. Hal's nerve buys him a step; Maren comes back certified, or hurt.
- The random campaign reports exams sat by rank, deaths in exams, and seats filled.

---

## 8. Stage 3: Room views, watching and requests

**Covers:** RM-3, RM-6, WAT-1 to WAT-7, ECO-1, ECO-2, SOC-4, and 5.4 in full. **Staff:** all four in-house staff appear in their rooms.

- **Room views (RM-6).** A row of door tabs above the hall: Hall, Testing Room, Yard, Magic Room, Infirmary. Each room is a pixel scene in new `ui/art/room_art.gd`, with its member of staff and whoever is there, drawn with the existing hall figures and a word for what they are doing ("lifting", "reading", "in bed"). Clicking a person opens their file. Clicking a run in progress opens its scene: read-only, or with moves if the clerk may play. The Infirmary dialog from stage 1 becomes the Infirmary view.
- **Where people are (RM-3, D16).** Each morning, `_choose_rooms()` puts everyone in town somewhere for the day: the hall, the yard, the Magic Room or the Infirmary. Weights come from temperament, class, fatigue, conditions and regard for the staff, on each person's own daily generator. A request from the clerk overrides the choice. Conversation stage 5's downtime replaces this later.
- **Watching (WAT-1, WAT-4).** `look_in(room)` is free and recorded. It returns what each person there is doing, in words built from the truth (CON-1), such as "Hal sparred three at once and did not tire". What is seen goes into the file under Seen. It never gives a band.
- **Requests (WAT-2, WAT-3, WAT-5).** `send_to_room(adventurer_id, room, purpose, arg)` is stamped. It covers sitting with Sister Thole, an attribute test (stage 4, with the test's id as `arg`), training (stage 5) and a reading (stage 7). It is the only way to book an attribute test; there is no `order_test` (D34). It follows or is refused by 5.4.
- **What requests mean (WAT-6, SOC-4).** New reactions `sent_to_infirmary_unasked` and `tested_often` (three or more tests in 14 days), read through temperament: Discipline 75 or more takes it as care, high Ambition with low Discipline as distrust.
- **Unordered results (WAT-7).** Runs the clerk did not order still report to the tray.
- **Bookings (ECO-1, ECO-2).** Formal runs take a booking; self-directed use does not. The other desks take `desks.bookings_per_day` of each room's bookings.
- **Fixtures (RM-7).** New `data/fixtures.json`: each fixture names its room, its cost, and what it does: raise a proctor's skill for some formats, add a bed or a booking, or cut a risk. `buy_fixture(fixture_id)` is stamped and paid from the desk budget. Start with the oral exam table, the Long March route, the scrying mirror, two more beds, and new chalk lines for the Magic Room.

| Key | Start | Meaning |
| --- | --- | --- |
| `rooms.testing.bookings_per_day` | 2 | |
| `rooms.yard.bookings_per_day` | 2 | |
| `rooms.magic.bookings_per_day` | 1 | |
| `desks.bookings_per_day` | `[0, 1]` | Range per room, per day |
| `slot_costs.send_to_room`, `.buy_fixture` | 1 each | |

**Tests:** `test_rooms.gd` (daily places, overrides, determinism), `test_requests.gd` (follow and refuse, the reactions), `test_watch.gd` (observations are true and never graded). Extend `test_ui.gd` and the hall tests for the door tabs.

**Done when:** you can click into each room on any day, see who is there and why, look in for free, and send someone who refuses you in their own words.

---

## 9. Stage 4: Attribute tests, readings and reports

**Covers:** ATT-1 to ATT-5, RPT-1 to RPT-8, PLY-1 to PLY-6 for tests, SOC-2. **Staff:** Hugh Tallis (the mind tests), Jory Brask (the body tests).

- **Data.** `data/tests.json` holds the 18 formats in ATT-2. Each has an attribute, a room, a time (half day, day or overnight), a cost, a ladder of step thresholds (`[8, 10, 12, 14, 16, 18, 20]` by default), whether it is a body or a mind test, a proctor, what it needs to suit someone (such as `reads`), and what it can catch.
- **A step.** Each `push` attempts the next step. It is passed if the attribute plus the format's fit plus noise reaches the threshold. Noise comes from the proctor's skill: none at 3, one either way at 2, two at 1. Passed and failed steps bound the score, and the reading is the band (RPT-2) the bounds allow. Stopping early gives a floor, such as "at least Good" (RPT-4).
- **Risk.** Each step pushed past the true score adds risk: a condition for body tests (strain, a fall from the Wall, a fever after the Cold Night), distress for mind tests, which ends the test. Attribute tests can injure but never kill (ATT-4).
- **Format fit (ATT-3).** Cast sheets gain an optional `reads`, default true. The Paper for someone who cannot read ends at once with "could not read the paper".
- **Biases** from the sheets: Hugh's `charm_low`, `tidy_high` and `file_lies`; Jory's `glass` and `never_call_brave`. Each writes its reason line.
- **What tests catch (RPT-5).** Each format lists what it can find, with a chance by proctor skill: hidden conditions (stage 1, so the Long March finds Hob's knees), dreads, a misfiled class, `reads`, `masks_morale`, and talents that show under pressure. A condition a test catches becomes known.
- **Rawness (RPT-6).** When the attribute's growth on the sheet is 50 or more and the score under 14, the proctor writes "untrained, will come on with work".
- **Nerves (RPT-8).** Courage under 40 with Ambition 60 or more takes a step off, with the reason "nervous".
- **Ask (PLY-3).** In the Oral, the Panel and the Brief, `ask` picks from a fixed list of questions per test, each probing a field skill or lore, until conversation stage 1 topics can be used (D11).
- **Warnings ignored (RPT-7).** A report that found a condition, a dread or a weakness writes it to the file as a warning. Sending that person on a quest the warning bears on, which then fails, writes a `warning_ignored` entry to the inquiry record (5.6), naming the report.
- **Telling them (SOC-2).** After a report, their file's chat offers "Tell them straight", "Soften it" and "Keep it on file", firing the existing `rating_explained` or new reactions.
- **File:** a Readings table of attribute, band, day, proctor and reasons, with a note once a rank-up may have made a reading stale.

| Key | Start |
| --- | --- |
| `tests.steps` | `[8, 10, 12, 14, 16, 18, 20]` |
| `tests.noise_by_skill` | `[2, 2, 1, 0]` |
| `tests.risk_per_step_over` | 15 |
| `tests.raw_growth_at`, `tests.raw_score_under` | 50, 14 |

Booking a test spends `slot_costs.send_to_room` (D34).

**Tests:** `test_attribute_tests.gd` (steps, bands, floors, noise by skill, risk, format fit), `test_bias.gd` (every rule writes its reason), `test_catches.gd` (Hob's knees on the Long March and not the Short Run), `test_reports.gd`.

**Done when:** you can push Bram up the Lift until he strains, watch Hugh read Corvin a band low and say why, and find Hob's knees on the Long March.

---

## 10. Stage 5: Training and growth

**Covers:** TRN-1 to TRN-7, the retraining part of INF-15, and the yard log (RPT-6, TRN-4). **Staff:** Jory Brask as instructor.

- **Weekly training.** At each week's end, anyone who spent `training.days_for_week` days in the yard that week trains their focus once. Left alone they train what they enjoy, usually their best attribute or a liked skill (TRN-2). `send_to_room` with purpose `train` sets a focus for `training.focus_weeks` weeks.
- **Gains.** An attribute focus rises by 1 with a chance of the sheet's growth percent times `training.attribute_factor` (more with an instructor), up to 20. Field and quest skills gain progress points toward the next rating, up to 3. Training does not give experience, so it does not move true rank (D23).
- **Retraining (TRN-2, INF-15).** A class focus, held for `training.retrain_weeks` weeks, makes the class on file their best class (D19). This is how a one-handed fighter, or a misfiled Hal, can become what the file says.
- **Instructors (TRN-3).** Jory teaches martial classes at skill 3 and anyone else at 1. `training.instructor_cost` a week: the desk pays when the clerk set the focus, otherwise their coin.
- **Fatigue and overwork (TRN-5).** Each yard day adds fatigue. Training while worn out risks a strain.
- **Sparring (TRN-6).** The train request may name a partner. Each week together moves `chemistry_bonus` by the pair's feeling and temperaments, and can start a mentorship (a rank gap of 2 or more, and the Mentor talent or Empathy 60 or more) or a rivalry.
- **The yard log (TRN-4).** Each week Jory writes a line about each trainee, in words, shown in the yard view and their file.

| Key | Start |
| --- | --- |
| `training.days_for_week` | 3 |
| `training.focus_weeks` | 2 |
| `training.attribute_factor`, `training.attribute_factor_instructed` | 0.25, 0.5 |
| `training.skill_points_to_rise` | 10 |
| `training.retrain_weeks` | 6 |
| `training.instructor_cost` | 10 |
| `fatigue.per_training_day` | 5 |

**Tests:** `test_training.gd`.

**Done when:** a month of sending Linna to the yard with Jory shows in her Dexterity, the yard log says so in his words, and Bram, kept on file as a Barbarian and retrained for six weeks, stops being misfiled. (Refiling him as a Druid, his best class, would end the misfile at once with no training, so it does not test retraining.)

---

## 11. Stage 6: Party drills, the party exam and charters

**Covers:** PTY-1 to PTY-7, SOC-3. **Staff:** Jory Brask runs drills; Hugh Tallis co-judges the party exam.

- **Data.** `data/drills.json`: the five drills and five twists from PTY-2 and PTY-3, each with beats and what each beat reads.
- **Running a drill.** `order_drill(drill_id, member_ids)` is stamped. Supper is `watch_supper(member_ids)`, free (WAT-1). A drill is a run (5.2) with several candidates. Its beats turn chemistry, temperament, talents, skills and conditions into incidents: who carries, who complains, whose pace sets the march (lowest Constitution or Athletics), who notices the wrong map (Perception, Lore, Intelligence), who follows it down (high Discipline, low Wisdom), how the purse is split (Honesty, Ambition, funds and debts). The clerk's `twist` moves set off complications when they choose; otherwise Jory sets them off by his rules.
- **The report (PTY-4)** uses the fixed headings, in words only: Who leads, Who they listen to, Where it rubs, What is missing, Pace, and the verdict, with Jory's bias toward fighter-led parties.
- **Drills change people (PTY-5).** Carrying together adds to `chemistry_bonus`; friction takes from it. Having drilled the Wrong Map in the last 28 days adds `fit.per_drilled_member` on long jobs. Drills can injure, never kill (PTY-7).
- **The party exam (PTY-6).** `order_party_exam(member_ids)` is stamped: three drills over two days, judged by Jory and Hugh. A pass charters the party: they pick a name (from `data/charter_names.json`, on the run's generator), and it goes on the board with a party rank. The dispatch form offers chartered parties as a quick pick. Sending part of a chartered party without the rest costs those members morale, unless the missing ones are hurt or dead (D18).

| Key | Start |
| --- | --- |
| `drills.cost` | `{"carry": 15, "long_watch": 15, "wrong_map": 20, "shared_purse": 30}` |
| `drills.party_exam_cost` | 50 |
| `fit.per_drilled_member` | 2 |
| `charters.split_morale` | -3 |
| `slot_costs.order_drill`, `.order_party_exam` | 1 each |

**Tests:** `test_drills.gd` (each drill reads what it should, twists, words only, chemistry changes), `test_charters.gd`.

**Done when:** the Wrong Map with Linna, Ivo and Dunmore produces a report in which Linna finds the error, Dunmore follows the old plan, and Ivo opens the chest, without any of it being scripted for them.

---

## 12. Stage 7: The Magic Room

**Covers:** MAG-1 to MAG-6, the wardwork treatment in INF-9, MAG-2's threat signs. **Staff:** Hester Lune.

- **Readings.** `send_to_room` with purpose `reading` and an arg of `font`, `circle` or `lantern`, and `appraise(item_uid)`, all stamped.
- **Consent (MAG-3).** The Font and the Lantern need agreement, by loyalty, temperament and secrets. Cast sheets gain an optional `refuses_font` with its conditions. A refusal is filed as an answer.
- **The Font.** Names the source: study (Intelligence), devotion or nature (Wisdom), blood or song (Charisma), or a bargain. For casters it shows their best class. For non-casters with an optional sheet flag `latent_spark` (Bram), it finds the spark.
- **The Circle.** Reads arcane rating, reserve (how a long quest's fatigue lands on them), control, and an optional sheet flag `wild_magic`.
- **The Lantern.** Finds magical conditions at Hester's skill: grave-cold from stage 1, curses, fey glamour, and bargain-marks. Nessa's sheet gains a hidden starting `bargain_mark`. Until the threats exist, threat signs come from quest hazards in their regions (D17).
- **Appraisal.** Loot in `data/items.json` gains optional `cursed` and an unknown effect until appraised. Cursed loot lent out gives its carrier a curse.
- **Hester's rules** from her sheet: `borrowed_power`, `untutored_blood`, `collegium`, `folk_working`.
- **The wards (MAG-4, MAG-5).** Each week the wards cost `wards.weekly_cost`. The desk pays `wards.desk_share`; Hester pays the rest from `wards.hester_purse` until it runs dry, around month 5. `set_ward_share(copper)` is free. With the wards lapsed, accidents are twice as likely and can kill (`wards.lapsed_death_percent`).
- **Caster training (MAG-6).** Stage 5's model in the Magic Room, slower and with accident risk. Hester teaches wizards at 3 and other casters at 1.
- **Wardwork.** Turn on the treatment for magical conditions (INF-9).

| Key | Start |
| --- | --- |
| `money.font_cost`, `.circle_cost`, `.lantern_cost`, `.appraise_cost` | 25, 20, 20, 10 |
| `wards.weekly_cost`, `wards.desk_share` | 20, 10 |
| `wards.hester_purse` | 200 |
| `wards.accident_percent`, `wards.lapsed_death_percent` | 5, 5 |
| `training.magic_factor` | 0.6 |
| `slot_costs.appraise` | 1 |

**Tests:** `test_magic_room.gd`, `test_wards.gd`, `test_appraisal.gd`.

**Done when:** the Font tells you Isaura is a sorcerer in Hester's cruel margin, the Lantern finds grave-cold on someone back from the west, and the Magic Room has an accident in month 5 unless you pay for the chalk.

---

## 13. Stage 8: The staff as characters

**Covers:** RM-4, RM-5, RM-8, RM-9, and each staff member's story. **Staff:** all five, from the Guild Staff doc.

- **Full sheets.** Each `data/staff/<id>.json` gains everything in its tab: at a glance, description, history facts, temperament, attributes, field skills, fighting skills (Jory, Thava), belongings, what moves them as reactions, regard for the cast and the staff, voice, and arc. `docs/staff/<id>.md` holds the tab's text. `test_staff_data.gd` checks them against each other.
- **Staff beats.** Widen `Story` and `_beat_holds()` so a beat can belong to a member of staff. New conditions their arcs need: `room_watched_mornings_at_least`, `mind_eased_at_least`, `bouts_called_right_at_least`, `examined_by`, `visit_number`, `rank_of_at_least` (another person's rank), and `flag_of` (another person's flag). New effects: `bias_off`, `add_fixture`, `staff_leave`, `take_on_successor`.
- **Bias breaks.** Each arc's last beat switches its rule off, as the sheets say: Margery's quiet room ends `low_spirits` and gives her mind skill 2; Jory stops `never_call_brave`; Hugh eases `charm_low`; Hester's talk with Nessa ends `borrowed_power` for Nessa alone.
- **Talking to staff.** `talk_staff(staff_id)` is free, on a small graph, `data/dialog/staff_talk.json` (greeting, how is the room, any beat waiting, goodbye), until conversation stage 1's topics are widened to staff (RM-5).
- **Joining the staff (RM-8).** When someone retires from adventuring, by a loss or a story, a successor beat can offer them a post: orderly (Medicine 2 or more) or the D bout's veteran (a martial class, once Jory has been beaten). They become a staff record built from their adventurer data.
- **Beats that wait (D20).** Some beats need systems not in the code: Jory as the Silver Ledger's informer (threats), the Grey Book and promotions (the clerk's rank), Hugh's inquiry and Thava on the panel (inquiries), Thava's Saltmarch question (Maren's reason for leaving is not decided), and Hester's leave for the Waking (threats). Build them as data with a `waits_for` field, so they stay inert and `GameData.warnings()` lists them (5.7).
- **Lark Penhallow.** She returns under the "marked dead walks back in" rules, but she was never on your caseload. Add a path for someone else's dead returning, with no back pay from your desk.

**Tests:** `test_staff_data.gd`, `test_staff_story.gd` (each arc's beats fire on their conditions; bias breaks; waiting beats stay inert), `test_staff_talk.gd`.

**Done when:** across a played campaign, Sister Thole's hand is seen on the third morning you watch the Infirmary, Jory tells you about Ned at the Bull after you call one of his bouts rightly, and Hester offers Linna patronage when she reaches C.

---

## 14. Events for the conversation system

Every test, request, result, injury and treatment is an event (SOC-1). When the conversation system's event log exists (its stage 1), each stage here writes these events. If this work lands first, add them when the event log arrives.

| Event | Written when | People and parts | Size | Clerk knows |
| --- | --- | --- | --- | --- |
| `condition_found` | An assessment finds a condition | them `assessed`, Sister Thole `assessor` | 1 to 3 by severity | Yes |
| `treated` | A treatment ends | them, the healer | 1 | Yes |
| `overruled_infirmary` | The clerk signs someone fit | them, clerk, Sister Thole | 2 | Yes |
| `condition_worsened` | A condition becomes worse | them | 2 or 3 | Only once known |
| `died_in_town` | Death in the Infirmary or an exam | them `died`, witnesses `saw` | 5 | Yes |
| `exam_sat` | An exam ends. Facts: rank, margin, signer, called | them, proctor, clerk if ordered | 2, or 3 at B and above | Yes |
| `sent_to_room`, `refused_room` | A request | them, clerk | 1 | Yes |
| `attribute_tested` | A test ends. Facts: attribute, band, reasons | them, proctor | 1 | Yes |
| `drill_run`, `chartered` | A drill or party exam ends | members, Jory | 1, or 3 for a charter | Yes |
| `reading_taken` | A Font, Circle or Lantern reading | them, Hester | 2 | Yes |
| `trained_week` | A week's training ends | them, instructor, partner | 1 | Through the yard log |

## 15. Decisions this plan takes

Each is a default for the build. David can change any of them.

1. **D1. Conditions replace the enum,** but `condition` stays as a derived value and `injure()` as a shim, so old code and tests keep working while they move.
2. **D2. Adventurers get their own coin,** hidden, for what they pay for themselves.
3. **D3. Loyalty stands in for trust** in every check that wants trust in the clerk, until conversation stage 1 adds the bond.
4. **D4. Sitting with someone** is the talking treatment until conversation stage 1 exists: free, once a day, one step.
5. **D5. The rank test goes** (EXM-14), and the sign-up desk offers The Mark, the F exam, in its place.
6. **D6. The clerk may re-rate only an unexamined rank.**
7. **D7. The starting roster begins examined** at the rank on file.
8. **D8. The clerk's rank is a number set from tuning.** No promotion rules here; until they exist the Examiner signs E and D.
9. **D9. The other desks are names,** with generated nominees and bookings, until coworkers join the social simulation. Until then the whole roster is your caseload, and poaching on the strength of test results (SOC-5) waits for them.
10. **D10. An exam or test the clerk does not finish** is played out by its proctor at the end of the day.
11. **D11. "Ask" uses fixed question lists** until conversation stage 1 topics can be used.
12. **D12. Failing a re-examination** lowers the certified rank by one.
13. **D13. The examiner gives A and S exams first,** one a day, then C and B three a day by seniority.
14. **D14. Until the threats exist,** an S petition needs an A certification and three completed quests at A or above.
15. **D15. With no inquiry system yet,** overrules, exams far above rank, signatures, sending people far above their file, and ignored warnings write to the inquiry record (5.6), for inquiries to read later.
16. **D16. A simple daily choice of room** stands in for downtime until conversation stage 5.
17. **D17. Until the threats exist,** threat signs on the Lantern come from quest hazards.
18. **D18. Sending part of a chartered party** costs those members morale, unless the others are hurt or dead.
19. **D19. Retraining** makes the class on file their best class after six weeks.
20. **D20. Staff beats that need missing systems** are written as data with `waits_for` and stay inert.
21. **D21. New optional cast fields** (`conditions`, `last_words`, `years_adventuring`, `explains`, `reads`, `refuses_font`, `latent_spark`, `wild_magic`, `bargain_mark`) are drafted from `docs/cast/*.md`, marked `"draft": true` for David's review, and reported as warnings, not failures (5.7).
22. **D22. A booked candidate is busy** until the next morning, or for the exam's listed days.
23. **D23. Training moves attributes and skills, not experience,** so it never lifts a true rank by itself.
24. **D24. In an exam, `push` adds a round** to the part just ended, up to two per exam. A round won adds one to the margin; a round lost only rolls for harm. This is how a bout runs past round 4, where Jory's shoulder rule lives.
25. **D25. The Mark has four rounds:** the pack laps count as one round of Strength and one of Constitution. With three rounds the best margin was +1, so no one could pass it clearly.
26. **D26. An exam with two parts takes the lower margin,** so the D exam needs both the bout and the Brief.
27. **D27. The dispatch form reads known conditions only.** Clearance comes from known conditions. Someone dispatched with an unknown condition that bars dispatch refuses at the desk, and the refusal makes it known.
28. **D28. Some conditions cannot be hidden:** any that bars dispatch, and any visible one of severity 3 or more.
29. **D29. Whoever pays for a run pays for the harm it does.** An exam the adventurer asked for and paid for is theirs to pay for at the Infirmary too.
30. **D30. An exam the clerk runs and leaves unfinished** is played out and signed by Hugh Tallis.
31. **D31. Until someone's first certification,** Hugh's claim-on-file rule reads the rank on file.
32. **D32. Runs still away when the campaign ends** are played out on the last day and reported before the campaign summary.
33. **D33. A signature over Sister Thole's advice** holds until that person next leaves town.
34. **D34. Attribute tests are booked through `send_to_room`.** There is no `order_test` action.
35. **D35. A called exam certifies nothing** and starts the waiting period as a fail does, but never lowers a certified rank.

## 16. Suggested pull requests

| Stage | Pull requests |
| --- | --- |
| 1 | Conditions and fatigue, with the shims and their tests. The Infirmary and Sister Thole's room rules. The screen. |
| 2 | Certification and removing the rank test. The run engine and exams in the guild. The visiting examiner, the other desks and seats. The screen. |
| 3 | Daily places and requests. The room views and watching. |
| 4 | The test data and engine steps. Biases, catches and reports. The screen. |
| 5 | Training, retraining, sparring and the yard log. |
| 6 | Drills and reports. The party exam and charters. |
| 7 | Readings and appraisal. The wards and caster training. |
| 8 | Staff data and documents. Staff beats and bias breaks. Staff talk and successors. |

Update the README in each, and the random player and `tools/play_month.gd` so a random campaign exercises what the stage added.

## 17. Open questions that block nothing

From the requirements and the Guild Staff doc. Each has a default above.

1. Seniority weights (EXM-20): quests completed most, then years before joining, then weeks in the guild?
2. Visit length (EXM-19): five days, up to fifteen seats a season?
3. Maren's reason for leaving Saltmarch: is it the guildmaster selling passes?
4. Is Jory always the Silver Ledger's informer when that threat is drawn?
5. Does Hugh's Grey Book count toward the clerk's promotions?
6. The coworker Odo Fenn and Odo Pell on the starting roster share a first name. Rename one?
7. May someone sit, or be nominated for, an exam more than one rank above their file? Maren signs on unexamined at B and stage 2 has her nominated for A. The plan allows it, and the danger table prices it.

## 18. Done when

- All eight stages are merged, every test passes headless, and the README's status table lists them.
- A random campaign of six months runs without errors and reports: infirmary occupancy, conditions hidden and found, exams sat and passed by rank, deaths in exams, seats filled and lost to the other desks, tests run, drills and charters, readings, and ward accidents.
- Played by hand, each stage's own "done when" still holds at the end.

## 19. Changes in revision 2

The first draft was checked against the code at `7f3e022` and the Guild Staff doc. These are the changes.

| Change | Why | Where |
| --- | --- | --- |
| The design documents are to be committed under `docs/design/`, with a note on getting Godot in a cloud session | No branch held them, and every stage reads them | 2 |
| Fixture values that leave existing play as it was | Keeps the 316 tests passing unchanged, as `refusal.rank_gap` 99 already does | 3, rule 7 |
| New reactions need `Reactions.EVENTS` and a default | The code rejects unknown events | 3, rule 12 |
| Fates become conditions on a keyed generator; the hardy and medic days off are kept | The first draft named no generator, and dropped both shortcuts | 3, rule 3; 6.2 |
| `aware`, `hidden` and `known` kept apart; only known conditions in any view; clearance from known conditions; some conditions cannot be hidden | Clearance from all conditions would have shown hidden injuries on the dispatch form; walk-ins need the holder's own knowledge | 6.2, 6.3, D27, D28 |
| One way to overrule, through `sign_fit` | The first draft had two | 6.3, D33 |
| `send_home` renamed `discharge` | It read like sending money home | 6.3 |
| Sister Thole's exception is someone not in pain (pain 0), and she finds lasting harm on the first look | Her sheet says so; the first draft said pain 1 | 6.3 |
| Keys for the worn-out harm rise, the exhausted morale and refusal, and death from a grave condition left untreated | They were numbers without keys (ECO-3) | 6.2, 6.3, 6.5 |
| The inquiry record is a shared piece built in stage 1 | Stage 1's overrules write to it, but it first appeared in stage 2 | 5.6 |
| `GameData.warnings()` | D21 and D20 need warnings, and `validate()` returns only errors | 5.7 |
| The full list of what removing `rank_test` touches | The first draft missed the sign-up conversation, its dialog node and two views | 7.1 |
| The clerk may call any run in the guild | `clerk_may_play` would have stopped the stage 2 scene in which you call Hal's bout | 5.2, 7.2 |
| `push` in exams adds rounds | Jory's shoulder applies past round 4, and the bout had exactly 4 | 7.2, D24 |
| The Mark has four rounds | With three, no one could pass it clearly | 7.2, D25 |
| The D exam takes the lower of its two parts | How the parts combined was not said | 7.2, D26 |
| Who pays for harm from a run | A self-paid exam would have sent its treatment to the desk | 5.2, 6.3, D29 |
| Hugh finishes an exam the clerk leaves unfinished | D10's proctor would have been the clerk | 5.2, D30 |
| Hugh's claim on file before a first certification | His rule reads a rank that does not exist yet | 7.2, D31 |
| Runs away at the campaign's end | The second visit is the last five days | 7.3, D32 |
| A called exam starts the wait but never lowers a rank | Its result was not said | 7.2, D35 |
| Attribute tests booked through `send_to_room` | Stage 4 had a slot cost for an `order_test` action that did not exist | 8, 9, D34 |
| Bram's retraining scene keeps him filed as a Barbarian | Refiling him as a Druid ends the misfile with no training | 10 |
| Hob, Maren and Dunmore carry their harm from the day they sign | They are applicants, not on the roster on day one | 6.1 |
| Two open questions: the two Odos, and sitting far above the file | | 17 |
