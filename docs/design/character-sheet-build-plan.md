# Build Plan: The Character Sheet

6 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David. **Not yet approved.** Section 15 holds seven questions for David; three of them block part of a pull request.

This plan turns draft 6 of `rooms-and-testing-requirements.md` (5 December 2026) into work. Requirement IDs in brackets, such as (SHT-7), point at it. IDs such as TWN-6 point at `conversation-system-requirements.md`. Decisions this plan takes are numbered C1, C2 and so on (section 14) so they do not collide with the rooms plan's D1 to D35, which still hold unless a C decision replaces one.

Every stage of `rooms-build-plan.md` is built (README milestones 11, 12 and 23 to 28), against drafts 3 to 5. Draft 6 changes what a test is for: tests become the only source of numbers, every number is exact, and everything else stays in words, on a character sheet. So this is a rework plan. It says what changes in code that already works, in what order, and what stays as it is.

---

## 1. What this delivers

When pull requests 1 to 6 are merged:

- Every adventurer's file opens on a two-page character sheet, laid out like a tabletop sheet: a header, the six attributes, the ten field skills and the eight quest skills, each with its Class, Trained and Tested columns, then conditions, magic, stamped remarks, a short test history and the clerk's notes.
- A blank box carries the latest thing the clerk has heard about it, in words, marked *claimed*, *watched* or *reported*. What someone claims at sign-up is on the sheet from the day they sign, marked *unproven*.
- Six attribute tests (and the Oral, for those who cannot read) climb a ladder of single scores and file an exact number with its modifier, or a floor such as "14+" if called early. Finding the exact number at someone's limit costs fatigue and risks harm.
- Six room trials, and the Circle, test every field skill and quest skill, a station at a time, and write a number for each.
- The Trained column fills from the yard log and empties when the box is tested. A box trained since its test, or touched by a condition since, is marked *may have changed*.
- Exams, drills, the Infirmary and the Magic Room write to the same sheet: exact scores where a test measured something, remarks in words where it did not.
- Nothing changes a number: not a proctor's bias, not nerves, not the format. Biases show in remarks and in when a proctor calls it. Nothing outside a test ever becomes a number.

Pull request 7 waits for `quest-resolution-requirements.md`: the field skill range of −3 to 3 on the sheets, half-speed growth for the misfiled, and what training does on quests.

## 2. What the review found

Draft 6 checked against the code at `c8c6d2c`. Each finding says where it lands.

| # | Finding | Why it matters | Where |
| --- | --- | --- | --- |
| 1 | `quest-resolution-requirements.md` and `decisions-2026-12-03.md` are not in the repository, and neither is any draft of `rooms-and-testing-requirements.md`. | Draft 6 points at the first for the field skill scale, MIS-1 and TRN-8, and at the second for EXM-19 and Hester's new name. A session cannot build from what it cannot read. | PR 0; PR 7 waits; Q7 |
| 2 | Field skills are 0 to 3 on every sheet. Draft 6 reads −3 to 3 (RPT-2), and the sketch shows Stealth −1. `FieldSkills.rating` caps at 3 with no floor, training caps at 3, and all twelve cast sheets hold 0 to 3. | Who goes below 0, and why, is a change to every sheet and to quest fit. | C4 (ladders cover −3 now); PR 7; Q1 |
| 3 | A ladder of single scores is long. An attribute runs 3 to 20 and more: up to 18 steps. | Clicking from 3 to 17 a push at a time is tedious, and pushing a weak candidate at a high step is dangerous. | C5, C6 |
| 4 | The Font cannot confirm a martial class. `_finish_reading` names a class only when the water answers; for Hal (filed Fighter, really a Monk) it finds nothing. | Under SHT-6 his Class column could never be put right. | Q2 |
| 5 | Exams are judgements, but EXM-5 asks them to file exact scores. A round is won on a chance (`Exams.round_chance`), so a bout says nothing exact about Heavy combat. | An exact number needs a rule for where it comes from. | C11 |
| 6 | Four bias rules move scores, which RPT-3 now forbids: Hugh's `charm_low` and `tidy_high`, half of Jory's `glass`, and the control and reserve shifts in Hester's `borrowed_power`, `untutored_blood` and `collegium`. `docs/staff/` says "reads one band low" for each, and Hugh's beat on Corvin turns on it. | The code moves to remarks and calling; the staff sheets, which David wrote, have to say the same. | PR 2, PR 6; Q3 |
| 7 | RM-4's short biases add two rules that neither the code nor the staff sheets have: Hugh "passes the tidy on a narrow fail" and Hester "stops warlocks early". | They are new behaviour, not a summary. | Q4 |
| 8 | Eight of draft 6's "can also catch" items are not things any sheet holds: voices nobody else hears, a temper, freezing before authority, the shakes, squeamishness, a countryman's eye, a liar's ease, book learning against quick wits. | CON-9: nothing is invented just to be measured. | C13; the catch table in 8.6 and 9.2; Q5 |
| 9 | Cutting eleven formats strands catches: talents only the Rope, the Puzzle Box and the Market Errand catch; the Oral's talents, which only non-readers would now sit; the Wall's dread; the Pin Board's and the Cold Night's conditions. | Hidden things that can be found today would stop being findable. | Tables in 8.6 and 9.2 re-home every one |
| 10 | Proctor skill is noise today (`tests.noise_by_skill`). Exact scores have no noise. | Proctor skill, and the fixtures that raise it, need a meaning. | C7 |
| 11 | Training is not the only thing that moves a tested value. Milestones raise attributes and quest skills (`sim/growth.gd`, lines 78 and 90), and a condition healing raises a value tested under it. RPT-9 names only training and new conditions. | A number can go out of date with no mark. | C16; Q6 |
| 12 | Sign-up claims only a class and a rank. Nothing claims a single box ("had my letters", "grew up herding"). | SHT-5a needs claims as content. | 7.3 |
| 13 | Classes have quest skill tags (`classes.json`) but no field skills. | SHT-6's Class column needs both. | 7.2 |
| 14 | SHT-12 already holds: fit shows only on the F3 overlay. But the dispatch form cannot open anyone's file. | The sheet is now all the clerk has to go on at dispatch. | 7.6 |
| 15 | SHT-10 needs coworkers, who are only names (rooms plan D9). | Nothing to hand over yet. | Waits |
| 16 | `examiner.visit_days` is 5. EXM-19 (decided 3 December) makes it 7, and EXM-20's 21 seats need 7. | A draft 5 value left in the tuning. | PR 5 |
| 17 | `attribute_tested` events carry the reading in their facts and wording, and gossip retells events. | Gossip must never carry a number (CON-10, SOC-3). | C12 |
| 18 | Saves hold word-band readings (save format 9). | Old campaigns must load, and the bands must not become numbers. | C20 |
| 19 | Small: the sketch in section 5a files Maren as a Fighter; her sheet says Paladin. | Only the example. | None |

## 3. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at `c8c6d2c` (pull request #51). 1702 tests pass headless.
- **Read first:** this plan; draft 6; the README's "Rules the brief left open", "Writing a test" and "Writing a staff sheet"; and `full-build-plan.md` section 1.1, whose house rules still hold.
- **Godot:** not installed in a cloud container. The README says how to get 4.7.2 and run GUT headless.
- **Next to the town work:** pull requests 3 to 8 of `town-build-brief.md` are not built. Downtime (its PR 4) replaces the daily choice of room in `sim/rooms.gd`, which 7.4 here touches. Both touch `sim/simulation.gd`. Whichever lands second merges the first. Nothing here depends on the town, or the town on this.
- **Order:** PR 1, then PR 2. After PR 2, PRs 3, 5 and 6 can be built side by side (PR 6 uses the ladder from PR 2 but not the trials from PR 3). PR 4 goes after PR 3, so that skills can go stale too. PR 7 waits.

## 4. House rules this work must keep

Those of `full-build-plan.md` 1.1 hold. These are the ones this work runs into most:

1. `sim/` stays plain GDScript, testable headless.
2. Every player action is a method on `Simulation`, in `ACTIONS`, recorded and replayed. Stamped ones go through `_stamp()`.
3. Tests and trials draw from the run's own generator, seeded from the simulation seed and the run id. Adding a trial never changes a quest's outcome.
4. **Views hold no hidden value.** The sheet is built only from what the clerk knows: the file, tested boxes, notes, remarks, the yard log and the class on file. A test checks that no number reaches the sheet except from a tested box.
5. Content lives in `data/`, checked by `GameData.validate()`.
6. New tuning keys go in `data/tuning.json` and `tests/fixtures/tuning_brief.json`.
7. **The golden master.** PR 1 changes what the game shows; if the trace changes, it changes only by new view keys, and is recorded again in the same commit. PRs 2 to 6 change what the game does: record again in the same commit and say so. Never record again to make a refactor pass.
8. **Save format.** Each pull request that changes a saved shape adds one step to `SaveFile.steps()`. The fixtures `save_v1` to `save_v8` must still load.
9. Design documents use no em or en dashes; the staff check reads `docs/staff/`.
10. Every new reaction is in `Reactions.EVENTS` with a default in `data/adventurers.json`.
11. Cast and staff sheets gain only new optional fields, marked `"draft": true` and reported by `GameData.warnings()`. Anything else is David's to approve (rooms plan section 1).
12. The README is kept current: the status table, How to play, Project layout, "Rules the brief left open", "Writing a test", and the new "Writing a trial" and "Writing a claim".

## 5. Shared pieces

Built in PR 1 or PR 2 and used by everything after.

### 5.1 Boxes (PR 1)

A box is one line of the sheet. Its id is its kind and its name: `attr:strength`, `field:stealth`, `quest:heavy_combat`. New `sim/sheet.gd` (`class_name Sheet`) holds:

- The order of the boxes: the six attributes in `Attributes.NAMES` order, the ten field skills in `FieldSkills.ALL` order, the eight quest skills in the order of `classes.json`'s tags.
- Each box's range: attributes from 3 to `sheet.attribute_top` (24), field skills −3 to 3 (C4), quest skills 0 to 3.
- `value_now(adventurer, box)`: the true value today, with conditions (`Adventurer.attribute()`, `FieldSkills.rating()`, the effective quest skill). Only the ladder and the exams read it, never a view.
- `modifier(score)`: `floori((score - 10) / 2.0)` (C2). 15 is +2, 11 is 0, 9 is −1.
- `boxes_touched(focus)` and `boxes_of_condition(cond)`: which boxes a training focus or a condition's effects reach (used in PR 4).

### 5.2 The tested box (PR 1, filled from PR 2)

`Adventurer.tested_boxes: Dictionary`, box id to:

```
{"score": 15, "floor": false, "day": 31, "test": "The Lift", "by": "Jory Brask", "run": 12,
 "under": ["Broken arm"]}
```

- `floor` true is written "15+".
- `under` lists the conditions the clerk knows of, including any the test itself caught, whose effects reach this box at the time of the test (RPT-3, C15). A hidden condition is not listed; the number is still true for the day.
- A newer result replaces the box (C9). `Adventurer.test_history` keeps every result, newest first, for page two.
- Saved under the "clerk" tag, like `readings` today.

### 5.3 Notes in words (PR 1)

`ClerkKnowledge.box_notes`: person id to box id to a list of notes, oldest first:

```
{"day": 3, "how": "claimed", "words": "had my letters", "from": "maren_voss", "unproven": true, "at_least": 10}
```

- `how` is `claimed` (what they told the clerk), `watched` (what the clerk saw), `reported` (a debrief, a member of staff, an old reading), or `clerk` (what the clerk wrote).
- `unproven` is set on claims and cleared when a test fills the box (SHT-5a). The note stays in the history.
- `at_least` is set on claims only: the value the claim implies (C17).
- The sheet shows the newest note in a blank box (SHT-5). Every note shows on page two.
- A note never holds a number (CON-10). The data check refuses a claim phrase or an observation with a digit in it.

### 5.4 Stamped remarks (PR 2)

`Adventurer.remarks`, newest first: `{"day", "by", "words", "kind", "run", "box"}`. Kinds: `caught`, `nerves`, `raw`, `bias`, `lie`, `drill`, `magic`, `exam`, `claim`. A remark is a fact about that day in the proctor's words (RPT-5): "froze at the top of the climb". Warnings (RPT-7) stay where they are, as now, and point at the remark that raised them.

### 5.5 The ladder (PR 2)

New `sim/ladder.gd`: one engine for attribute tests, trial stations and the Circle (PLY-8).

- **Steps.** Every whole score in the box's range.
- **Opening (C5).** The proctor sets the first step by eye: the test's or station's `opens_at`, else `tests.opens_at.attribute` (10), `.field` (0) or `.quest` (1). A retest opens one below the number on file, if that is higher (C6).
- **Clearing.** A step is cleared if it is at or under `Sheet.value_now()`. Nothing else moves it: no noise, no fit, no nerves, no bias (RPT-3, RPT-8).
- **A failed opening.** The proctor steps down one a round until a step is cleared. That step is the exact score. Neither the opening nor stepping down can harm: the proctor chose them.
- **Push.** Tries the next step up. Cleared, the floor rises. Failed, the exact score is the step below: a push only ever goes one above a cleared step, so the first failure is always the true value plus one.
- **The top.** Clearing the top of the range files it exact (C10).
- **Strain.** A step cleared within `tests.strain_steps` (2) of the true value adds `fatigue.per_hard_step` (3) and the proctor says so in their advice ("He's straining, Clerk."). It tells the clerk, in words, that the limit is near.
- **Harm.** Only a pushed step that fails can harm. Its chance is `tests.harm_percent_at_limit` (20), plus `tests.harm_percent_per_fatigue_band` (10) for each band of fatigue, halved after a Hold. A body test or a station with a harm list leaves a condition from the list; a mind test leaves distress, which ends it with the exact score already found. Tests and trials never kill (ATT-4, TRL-4).
- **Hold (C8).** A round at the current step that learns nothing. It halves the next push's harm chance and takes back that round's strain fatigue. Every round, Hold included, counts toward `tests.most_rounds` (12); when they run out, the proctor calls it.
- **Call.** Files a floor at the highest step cleared, or nothing if none was.
- **The candidate's say (PLY-4)** stays as built: the nervous ask to stop once they strain; the proud may push one more step alone when called.

### 5.6 The sheet view (PR 1)

`Simulation.sheet_view(adventurer_id) -> Dictionary`, part of `file_view()` (not `view()`, so the day trace changes as little as it can):

- `header`: name, people, age; the class claimed; the class confirmed and by what, with the day (SHT-4); the rank on file, with the exam, its margin and the day, or *unexamined*.
- `boxes`: one row per box, in order: `box`, `label`, `kind`, `class_mark` (bool), `trained` (0, 1 or 2 pips; PR 4), `tested` (the record of 5.2 with `modifier`, `stale` and `stale_why`, or null), `note` (the newest note, or null).
- `page_two`: conditions on file, the magic block, remarks, the test history, every note.

## 6. Pull request 0: papers and answers

No code.

1. Commit `quest-resolution-requirements.md` and `decisions-2026-12-03.md` under `docs/design/`. Draft 6 of `rooms-and-testing-requirements.md` is committed beside this plan.
2. David answers Q1 to Q7 in section 15, or lets the defaults stand.
3. Mark this plan approved, with the date, as the town brief was.

## 7. Pull request 1: the sheet

**Covers:** SHT-1 to SHT-6, SHT-8, SHT-9, SHT-11, SHT-12, WAT-4, CON-10. **Changes no test, exam or reading.** The sheet is drawn from what exists; its Tested column stays blank until PR 2.

### 7.1 Model

- `sim/sheet.gd` (5.1), `Adventurer.tested_boxes`, `test_history` and `remarks` (empty for now), `ClerkKnowledge.box_notes` (5.3).
- `sheet_view()` (5.6). `Adventurer.font_found` gains `day`, for the header.
- New free action `note_box(adventurer_id, box, words)`: the clerk writes a note in a box (`how: "clerk"`).

### 7.2 The Class column (SHT-6)

- `classes.json` gains `field_skills`: two or three per class, drafted and marked for David. A starting draft: Barbarian athletics, survival; Bard persuasion, lore, deception; Cleric medicine, lore, persuasion; Druid survival, animal handling, medicine; Fighter athletics, perception; Monk athletics, stealth, perception; Paladin athletics, persuasion, medicine; Ranger survival, perception, stealth; Rogue locks and devices, stealth, deception; Sorcerer lore, persuasion; Warlock lore, deception; Wizard lore, locks and devices.
- The column reads the class on file: its tags and its field skills. When the clerk refiles someone, it changes. A Class mark is never a score.

### 7.3 Claims (SHT-5a)

- **The cast.** Each sheet in `data/cast/` gains optional `claims`: `[{"box": "field:survival", "words": "grew up herding", "at_least": 2, "draft": true}]`, drafted from `docs/cast/*.md`. Twelve sheets, one to three claims each, in their voices.
- **Everyone else.** New `data/claims.json`: for each box, phrases in a few registers (plain, modest, boastful), each with the `at_least` it implies. Someone generated claims one to three of their best boxes; anyone ambitious (Ambition 60 or more) or less than honest (Honesty under `temperament.honest_at`) boasts one box a point above the truth (C18). Drawn from a generator keyed by their id, never the main one.
- **When.** Claims are written as notes on the day someone signs, marked *claimed, unproven*. An old save gains them on load, dated to the day each person signed.
- **Later claims (SHT-5a, proposed).** Backstory facts gain optional `bears_on` boxes (drafted for the twelve). When someone tells the clerk a fact that bears on a box, a *claimed* note goes on it, marked *unproven* (C19).

### 7.4 Watched and reported notes (WAT-4, SHT-5)

- **Watched.** `Rooms.DOING` gains the box each activity bears on: lifting `attr:strength`; sparring `quest:heavy_combat`; running the wall `field:athletics`; at the butts `quest:flying`; at the circle `quest:arcane`; reading `field:lore`. Looking in writes the observation the clerk already gets (`Rooms.observe`) as a *watched* note on that box. Activities with no box ("drilling", "in bed") write none.
- **Reported.** Read `sim/debrief.gd` first. Where a debrief line already names whoever's field skill eased a hidden hazard, file that line as a *reported* note on the field skill. Where it does not, add the line (draft) rather than inventing a source. Coworkers' notes (SHT-10) wait.

### 7.5 Screen

- The file's first two pages are the sheet, in the paper style the UX rework set (fixed pages, turned at the corner). Page one as in the requirements' sketch; page two as in SHT-8. The old "who they are" page folds into the header and page two. The Readings table stays on page two, unchanged, until PR 2 removes it.
- A blank box shows its newest note in hand-written ink with its mark (*claimed, unproven*, *watched*, *reported*). The clerk writes in a box through the paper `Blank`.
- Nothing on the sheet is a button but the clerk's writing. Hover only names a thing (UX rework).

### 7.6 Dispatch (SHT-12)

- The fit stays only on the F3 overlay. Add a guard test: no key of `view()`, `file_view()` or the dispatch rows holds fit, in numbers or in words.
- Clicking a name on the dispatch form opens that person's file at the sheet.

### 7.7 Onboarding

Optional, as one draft lesson: on day 2 or 3, Wenna turns to someone's sheet and says what a blank box means and what *unproven* means. Add it only if `tools/mark_follower.gd` still plays the week to its end with every essential lesson done.

### 7.8 Save, tests and done when

- **Save:** format 10. `tested_boxes`, `test_history`, `remarks` and `box_notes` start empty; claims are generated as 7.3 says.
- **Tests:** `test_sheet.gd` (boxes, ranges, modifiers, header, Class marks, newest note, *unproven*), `test_claims.gd` (cast claims, generated claims are the same on the same seed, boasts follow temperament), `test_sheet_view.gd` (for every cast member on day 1 and a played month, no digit on the sheet that is not in a tested box), `test_ui_sheet.gd`.
- **Done when:** Maren's file on the day she signs (day 30) shows her header (Paladin claimed, unexamined), every box blank, her Class marks, her claims in her own words marked *unproven*, and, after looking in on the yard while she lifts, a *watched* note beside Strength. No number appears anywhere on the sheet.

## 8. Pull request 2: exact attribute tests

**Covers:** ATT-1 to ATT-6, RPT-1 to RPT-8, RPT-10 for tests, PLY-3 and PLY-8 for tests, SOC-2, SOC-3, SOC-6, WAT-7, CON-1, CON-9 for tests.

### 8.1 Data

`data/tests.json` keeps seven formats. Each loses `fit` and gains `standard` or `alternate_of`:

| Format | Attribute | Room | Proctor | Time | Cost | Kind |
| --- | --- | --- | --- | --- | --- | --- |
| The Lift | Strength | Yard | Jory | Half a day | 5 c | Standard, body |
| The Bags | Dexterity | Yard | Jory | Half a day | 5 c | Standard, body |
| The Long March | Constitution | Yard | Jory | A day | 15 c | Standard, body |
| The Paper | Intelligence | Testing Room | Hugh | Half a day | 5 c | Standard, mind |
| The Oral | Intelligence | Testing Room | Hugh | Half a day | 10 c | Alternate of the Paper |
| The Watch | Wisdom | Testing Room | Hugh | Half a day | 5 c | Standard, mind |
| The Panel | Charisma | Testing Room | Hugh | Half a day | 10 c | Standard, mind |

Cut: the Rope, the Wall, the Pin Board, the Lockbox, the Short Run, the Cold Night, the Puzzle Box, the Staged Lie, the Sand Tray, the Angry Client and the Market Errand. The Lockbox, the Sand Tray, the Angry Client and the Staged Lie come back as trial stations in PR 3. The market is no longer a test room.

`AttributeTests.validate()` now checks: exactly one standard format per attribute; an alternate names a standard format of the same attribute; no `fit` key. The weakness tags stay.

### 8.2 The run

- `_test_attempt()` runs the ladder (5.5). `AttributeTests.bounds()`, `bands_of()` and the total of `score_mods()` go; `tests.steps` and `tests.noise_by_skill` leave the tuning.
- **Change tack (ATT-3)** is offered only on the Paper, and only once it has shown they cannot read. The Oral starts at its own opening step. Only the format that finishes files a score. The widening on a change of tack goes.
- **Ask** in the Oral and the Panel keeps its fixed question lists (rooms plan D11). An answer is a remark and raises the chance of the catches its question bears on. It never moves a number (C21).
- **Unordered runs (WAT-7)** fill the sheet as ordered ones do.

### 8.3 Results

A finished test writes, in `_apply_test()`:

1. The box (5.2): exact, a floor, or nothing (called before anything was cleared, or the Paper for someone who cannot read).
2. Remarks (5.4): what was caught (8.6); nerves as "shook throughout" (RPT-8); rawness as "untrained, will come on with work" (RPT-6); the proctor's bias remarks (8.4); a lie the file can prove (Hugh's `file_lies`, unchanged); a claim the score contradicts (8.5).
3. Warnings (RPT-7): catches as now, and a weakness when an exact attribute is at or under `tests.weakness_score_at_most` (7), with its weakness tags. A floor never warns.
4. The report (RPT-1), next morning, in `data/reports/test.json`: "Strength 15, plus 2. The Lift, to the limit." or "Charisma 14 and more. I stopped it there." Then the remarks.
5. The event `attribute_tested`, whose facts gain `score` and `floor` and lose `band`. Its gossip and file wording uses a word, not the number (C12).

### 8.4 Biases (RPT-3)

`Bias.test_shift()` goes. `Bias.test_remarks()` and the existing calling rules take its place:

| Rule | Today | Now |
| --- | --- | --- |
| `charm_low` (Hugh) | Charisma one band low; "pleasant manner; unverified" | The remark only, on every Charisma test and (PR 3) the Talking Trial |
| `tidy_high` (Hugh) | One band high on the Paper and the Oral | A remark, "sound", on the Paper, the Oral and (PR 3) the Reading Trial |
| `glass` (Jory) | Stops a caster's body test a step early; Strength and Constitution a band low | Stops it at the first strain, so it files a floor, with the remark "casters are glass" |
| `file_lies` (Hugh) | Records a lie the file can prove | Unchanged, as a remark |

Calling rules (`calls_distress`, `yard_calls`, `never_call_brave`) are unchanged. They decide whether a result is exact or a floor, which is where a bias is allowed to bite.

### 8.5 Telling them, gossip and claims

- **Telling them (SOC-2).** `tell_reading()`: "Tell them straight" gives the number; "Soften it" gives the word; "Keep it on file" says nothing. Reactions unchanged.
- **Hearsay (SOC-3, C12).** The old band names become the words for a score in gossip, in the file's wording of events, and in "Soften it": Feeble, Poor, Below average, Average, Good, Strong, Exceptional, Remarkable, Legendary. They live on in `AttributeTests` for that alone. Only the sheet and the proctor's report hold the number.
- **A contradicted claim (SOC-6, C17).** When a test files an exact score under an *unproven* claim's `at_least`, the claim is contradicted: a remark in the proctor's voice ("Said she had her letters. She has some."), the event `claim_tested`, and the new reaction `claim_contradicted`, read through temperament: the honest are relieved, the proud argue with the number, the boastful are embarrassed. A claim the test bears out clears its *unproven* mark and nothing more.

### 8.6 What the attribute tests catch

The catches of the cut formats move here or to the trials (9.2), so nothing that can be found today stops being findable. Draft 6's new items are mapped onto what the sheets hold (C13). Chances by proctor skill as now (`catch_by_skill`).

| Test | Catches (draft 6 words, then what it reads) | From |
| --- | --- | --- |
| The Lift | Strain: its harm list. An old back injury: lasting harm or a wound in the torso or back | The Lift |
| The Bags | Nerve: a remark when Courage is under 40 (temperament caught happening, RPT-10). Old hand wounds: lasting harm, a loss or a wound in a hand or arm. Talents `first_through_the_door`, `quick_hands` | The Bags, the Pin Board |
| The Long March | Chronic injuries, old wounds: lasting harm and wounds. A sickness starting: sickness, and magical conditions | The Long March, the Cold Night |
| The Paper | Not being able to read. Talents `archivist`, `lecturer`, `the_plan`, `quick_study` | The Paper, the Oral |
| The Oral | Talents `archivist`, `lecturer`, `the_plan`, `quick_study` | The Oral |
| The Watch | Voices nobody else hears: a bargain-mark or a hurt of the mind, written as "heard something nobody else did". Talents `grave_sense`, `lantern_eyes` | The Watch, the Pin Board |
| The Panel | A temper: a remark when Discipline is under 30. Freezing before authority: a remark when Courage is under 40. Talents `steady_voice`, `lecturer`, `mentor` | The Panel |

### 8.7 Staff and fixtures

- Jory's and Hugh's `proctor_skills` lose the keys of cut formats (`lockbox`, `puzzle_box`, `sand_tray`). PR 3 adds the trials' keys.
- Proctor skill now sets catch chances only (C7). The oral exam table and the Long March route keep their effects; their "does" lines stay true.
- `docs/staff/hugh_tallis.md` rules 1 and 2 and his Corvin beat, and `docs/staff/jory_brask.md` rule 1, are reworded as Q3 drafts them. The code can merge before the words if David has not answered; the staff check must still pass.

### 8.8 Save, tests and done when

- **Save:** format 11. Each old reading becomes a *reported* note on its attribute, in words ("Read Good on the Lift, day 31, signed Jory Brask"), never a number (C20). A run of a cut format still open is closed with nothing filed, and its cost goes back to whoever paid. `readings`, the Readings table and `_readings_view()` go.
- **Tests:** rewrite `test_attribute_tests.gd` (exact on a failed push; floors; stepping down; the top; harm only on a pushed failure; Hold; most rounds), `test_bias.gd` (for every cast member and every test, the filed score equals the true value whoever proctors; each rule writes its remark), `test_catches.gd` (Hob's knees on the Long March; every re-homed catch), `test_reports.gd`, `test_ui_tests.gd`. Record the golden master again.
- **Done when:** you push Bram up the Lift to his limit and file Strength 17, plus 3; Corvin's Panel called early files "Charisma 14+" with "pleasant manner; unverified" as a remark; Hob's knees are still found on the Long March; and Bram's Strength reads the same whoever proctors it.

## 9. Pull request 3: room trials

**Covers:** TRL-1 to TRL-5 (the Circle in PR 6), INF-20, ECO-1, the trial half of PLY-3, CON-9 for trials.

### 9.1 Data and the run

- New `data/trials.json`: each trial's id, name, room, proctor post, time, cost, text, and its stations in order. A station has `id`, `name`, `box`, optional `opens_at`, `harm`, `catches` and `questions`.
- A trial is a `TestRun` of kind `trial`, with `stations`, `station_index` and a ladder state for each. One booking, one report.
- **Moves:** push, hold and call act on the current station (call files a floor for it). **Skip** leaves the station's box untested and goes on (TRL-3). Ask works in the Talking Trial and the Reading Trial. When a station ends, the next begins; the trial ends after the last.
- A trial left unfinished is played out by its proctor at the end of the day, station by station (rooms plan D10).
- Booked with `send_to_room(id, room, "trial", trial_id)`. The Send to chit lists trials beside tests.
- New tuning: `rooms.infirmary.bookings_per_day` (1), for the Ward Round (ECO-1).

### 9.2 The trials

Each station scores one box (C14). Draft 6's "handling the guild's dogs and mule" becomes two stations, and the Reading Trial's questions two, so that every box has one ladder.

| Trial | Room, proctor | Stations, in order, and the box each scores | Time, cost | Catches |
| --- | --- | --- | --- | --- |
| The Yard Trial | Yard, Jory | The obstacle course (Athletics; harm), sneaking past the Yardmaster (Stealth), the bout with a yard hand (Heavy combat; the worst harm, TRL-4), shooting at swung targets (Flying) | Half a day, 10 c | Fear of heights: a dread of `flying`, at the course's climb. A fighter's old wounds: lasting harm and wounds. Talents `hold_the_line`, `shield_wall`, `broad_back` (from the Rope); proposed new: `shoulder_to_the_door`, `steady_bow` |
| The Field Trial | Yard and the pens, Jory | The Sand Tray (Survival), the mule (Animal handling), the dogs (Beasts), a night camp in the yard (Wilderness) | A day and its night, 10 c | Fear of animals: a dread of `beasts`. A countryman's eye: talents `pack_mule`, `beast_speaker`, `calm_the_herd` (proposed new). Classes Ranger and Druid (from the Sand Tray). The night camp: sickness and magical conditions (from the Cold Night) |
| The Hand Trial | Testing Room, Hugh | The Lockbox (Locks and devices), a trapped chest (Traps) | Half a day, 10 c | A thief's hands: talents `quick_fingers`, `quick_hands` (from the Lockbox and the Puzzle Box). Class Rogue (from the Lockbox). The shakes: a remark when worn out or carrying a hurt of the mind. Proposed new: `sappers_eye` |
| The Talking Trial | Testing Room, Hugh | The Angry Client (Persuasion), the Staged Lie turned round, they tell it (Deception), haggling with a hired actor (Negotiation) | Half a day, 10 c | A temper: a remark when Discipline is under 30. A liar's ease: talents `patter`, `silver_tongue` (from the Market Errand). A brave face over low spirits (from the Staged Lie and the Angry Client). `charm_low`'s remark |
| The Reading Trial | Testing Room, Hugh | Questions on monsters and places (Lore), questions on the dead (Undead), a room with things out of place (Perception) | Half a day, 5 c | Not being able to read: the questions are on paper; Hugh puts them aloud to someone who cannot read, and files the remark. Book learning against quick wits: a remark when Lore and Perception come out two or more apart. `tidy_high`'s remark. Proposed new: `last_rites` |
| The Ward Round | Infirmary, Sister Thole | Dress a wound, set a splint, judge which patient is worst: one ladder for Medicine, each task the words of a step | Half a day, 5 c | Squeamishness: see Q5. Until answered, nothing |

The new talent catches are proposals for David to keep or drop with the station list; nothing depends on them.

### 9.3 Staff, screen and art

- `proctor_skills` gain `yard_trial`, `field_trial` (Jory), `hand_trial`, `talking_trial`, `reading_trial` (Hugh) and `ward_round` (Sister Thole), drafted and marked for David.
- Trials are played in their rooms, as tests are, a station at a time, with the station's name on the slate.
- The yard gains a pen in `ui/art/room_art.gd`: two dogs and a mule. It is there from day one (RM-7: every test exists from day one).
- The report lists each station's box, its number or floor (or "skipped"), then the remarks.

### 9.4 Tests and done when

- **Tests:** `test_trials.gd` (station order; skip; a called station files a floor and the trial goes on; one booking; play-out; never kills; every re-homed catch), `test_ui_trials.gd`. Extend the random player and `tools/play_month.gd`. Record the golden master again.
- **Done when:** Hal's Yard Trial, played to each limit, files Athletics 3, Stealth 2, Heavy combat 2 and Flying 0; skipping the shooting leaves Flying blank; calling the bout early files "Heavy combat 1+"; Hob's Field Trial, played to each limit, files Survival 3, Animal handling 3, Beasts 2 and Wilderness 3; and Corvin's Talking Trial carries Hugh's "pleasant manner; unverified" while his Persuasion files a true 3.

## 10. Pull request 4: the Trained column and staleness

**Covers:** SHT-7, RPT-9, TRN-4, the staleness part of INF-15.

- **What was trained.** `Adventurer.trained_since`: box id to weeks. `_train_one()` adds a week to every box its focus touches, whether or not anything rose and whoever chose the focus (SHT-7): an attribute or skill focus touches its box; a class focus touches the class's tags and field skills (`Sheet.boxes_touched`). Training in the Magic Room counts the same. Any test that writes a box empties its count. For a box never tested, the count runs from sign-up.
- **The pips.** None at 0 weeks; some up to `sheet.pips_some_weeks_most` (2); a lot beyond. The pips say how much they worked, never how good they are.
- **The event.** `trained_week`'s facts gain the focus id, so the count can be rebuilt from the journal later.
- **Staleness (RPT-9).** Worked out in the view, from what the clerk knows. A tested box is *may have changed* when, since its test:
  - its `trained_since` count is above 0 ("trained since");
  - a condition the clerk knows of, whose effects reach the box, was added ("hurt since: broken arm"), losses included (INF-15);
  - a condition in its `under` list has healed ("the broken arm has healed") (C16).
  The number stays beside the mark. Time alone never makes a box stale. Testing it again clears the mark.
- **Milestones:** see Q6. Until David says otherwise, a milestone does not mark a box.
- **Save:** format 12. `trained_since` starts empty; the old `trained_week` events have no focus id to rebuild from.
- **Tests:** `test_sheet_staleness.gd` (each reason; the mark clears on a retest; a hidden condition does not mark), and the pips in `test_training.gd`.
- **Done when:** two weeks of Linna in the yard on Dexterity fill two pips and mark her tested Dexterity *may have changed: trained since*; testing it again empties the pips, clears the mark and shows what the training did.

## 11. Pull request 5: exams, drills and the Infirmary on the sheet

**Covers:** EXM-5, EXM-19's visit length, PTY-8, INF-6's place on the sheet, SHT-4 for exams.

- **Scores seen in exams (EXM-5, C11).** A part in `data/exams.json` may name boxes in `writes`. When that part runs all its rounds without being called, each box it names files the candidate's true value that day, exact, signed by whoever ran the exam. A called part files nothing. The examiner's margin and bias are untouched: they act on the pass or fail, not on the box. To start: the D exam's Bout, the A exam's Proving Ground and the S exam's Second Proving write `quest:heavy_combat`. David can add more in data.
- **Away exams.** The visiting examiner's exams file what they file when her report comes home (WAT-7, PLY-7).
- **The header (SHT-4)** reads the exam record already kept (`certified_rank`, `certified_day`, `exams`): the rank, the exam, its margin and the day, or *unexamined*.
- **The visit (EXM-19).** `examiner.visit_days` goes from 5 to 7 in `data/tuning.json`. The fixture keeps 5 if any test leans on it.
- **Drills (PTY-8).** Each incident a drill reads for someone (who carried, who noticed the wrong map, who slept on watch, how the purse was split) becomes a remark on their sheet in Jory's words. A party page in the file keeps each drill's report under its fixed headings. Drills never write a number: a test checks that `tested_boxes` is untouched by any drill.
- **The Infirmary.** Page two's conditions block is the conditions on file, with Sister Thole's words and her bias as now (`low_spirits`).
- **Tests:** extend `test_exams.gd`, `test_examiner.gd`, `test_drills.gd`. Record the golden master again.
- **Done when:** Hal's D exam, not called, files his Heavy combat on the sheet with the exam's name; called in the bout, it files nothing; a Carry drill writes "carried the straw man alone for the last lap" on whoever did.

## 12. Pull request 6: the Magic Room on the sheet

**Covers:** MAG-1's Circle, MAG-7, RPT-10 for magic, the Circle row of TRL-2.

- **The Font.** Writes the confirmed class into the header ("Sorcerer, Font-confirmed day 31") and the source and casting attribute into the magic block: study, Intelligence; devotion or nature, Wisdom; blood, song or a bargain, Charisma. A spark found in a non-caster is written there too. Hester's `untutored_blood` keeps its words ("untutored blood-casting"). How a martial class is confirmed is Q2.
- **The Circle.** A ladder on `quest:arcane` (5.5), opening at 1. Each step is a cast while Hester breaks their concentration. The warm chalk, worked out as now in `_circle_scores()`, is where she would call it. A push past it rolls the Magic Room's accident (MAG-5) in place of body harm. Reserve and control become remarks in her words, never numbers (RPT-10): "will last on a long road", "steady hands". Wild magic is a remark.
- **Hester's biases (RPT-3).** They colour the words, never a number: `borrowed_power` keeps "borrowed; unreliable" and writes control one word harsher; `untutored_blood` writes control one word harsher; `collegium` writes reserve one word kinder. If David answers yes to Q4, she calls a warlock's Circle one cast early, filing a floor.
- **The Lantern** writes what it finds into page two's conditions block (it is already on file). A bargain-mark she writes as a danger.
- **The staff sheet:** `docs/staff/hester_lune.md` rules 1 to 3 reworded as Q3 drafts them.
- **Save:** format 13 if `font_found.day` or the Circle's run shape changes in a save; otherwise none.
- **Tests:** update `test_magic_room.gd` and `test_ui_magic_room.gd`. Record the golden master again.
- **Done when:** Isaura's Font confirms a Sorcerer in the header; Linna's Circle pushed to her limit files Arcane 2; Nessa's reading says "borrowed; unreliable" while her Arcane files her true 2.

## 13. Pull request 7: what waits for quest resolution

Not to be started until `quest-resolution-requirements.md` is in the repository and Q1 is answered.

- **Field skills from −3 to 3 (RPT-2).** Which sheets go below 0 and why (a change to the cast sheets, so David's), how generated adventurers roll them, `FieldSkills.rating()`'s floor, training's floor and cap, and how a negative reaches fit. The ladder, the sheet and the claims already cover −3, so this is data and the quest side.
- **MIS-1:** someone misfiled grows at half speed until refiled or retrained (TRN-8).
- **TRN-8 and INF-18's quest part:** what trained attributes and field skills do on quests, through quest resolution's own plan.

## 14. Decisions this plan takes

Each is a default for the build. David can change any of them.

1. **C1.** A box's id is its kind and name (`attr:`, `field:`, `quest:`); the sheet's order comes from the data.
2. **C2.** The modifier is `floor((score − 10) / 2)`, as the sketch implies.
3. **C3.** Tested boxes, remarks and the test history live on the adventurer, saved with the clerk's knowledge; notes live in `ClerkKnowledge`.
4. **C4.** Ladders and the sheet cover draft 6's full range now, field skills from −3, though no sheet goes below 0 until PR 7.
5. **C5.** The proctor sets the opening step by eye and steps down after a failed opening. Neither can harm; only a pushed step can.
6. **C6.** A retest opens one below the number on file, when that is above the default opening.
7. **C7.** Proctor skill no longer adds noise; it sets catch chances. Fixtures that raise it keep that meaning.
8. **C8.** Hold no longer tries a step again: it rests, halving the next push's harm chance, and uses a round of `tests.most_rounds`.
9. **C9.** The newest result replaces a box; the test history keeps the older ones.
10. **C10.** Clearing the top of a box's range files it exact.
11. **C11.** An exam part that names a box in `writes` and runs all its rounds files that box's true value; a called part files nothing. Only the bouts write, to start.
12. **C12.** The old band names become hearsay words: gossip, event wording and "Soften it" use them. Only the sheet and the proctor's report carry numbers.
13. **C13.** Draft 6's new catches are read from factors the sheets already hold, or are remarks on temperament caught happening (RPT-10). Nothing is added to a sheet to be caught.
14. **C14.** Each station scores one box. "Dogs and mule" is two stations; the Reading Trial's questions are two.
15. **C15.** The conditions listed beside a tested box are only those the clerk knows, including any the test caught.
16. **C16.** A box tested under a condition goes stale when the condition heals.
17. **C17.** A claim carries the level it implies; a test that files an exact score under it contradicts it, with a remark, the event `claim_tested` and the reaction `claim_contradicted`.
18. **C18.** Generated adventurers claim one to three of their best boxes; the ambitious or less than honest boast one a point above the truth.
19. **C19.** Facts gain `bears_on`; telling one writes a *claimed* note.
20. **C20.** Old readings become *reported* notes in words. No old band becomes a number.
21. **C21.** Ask never moves a number. It raises the chance of the catches its question bears on, and its answer is a remark. Fixed question lists stay until topic and approach are wired to tests.
22. **C22.** Trials raise no weakness warnings of their own; only their catches warn.
23. **C23.** Tests the clerk did not order fill the sheet as ordered ones do (WAT-7).

## 15. Questions for David

1. **Q1. Where do negative field skills come from?** (Blocks PR 7.) Draft 6 reads −3 to 3; every sheet holds 0 to 3. Is this decided in `quest-resolution-requirements.md`? Please commit it. *Default: PR 7 waits; PRs 1 to 6 work on 0 to 3 and are ready for −3.*
2. **Q2. How is a martial class confirmed?** (Blocks the Class column's refiling for non-casters, not PR 1.) The Font only answers to casters; Hal, a Monk filed as a Fighter, could never be confirmed. *Recommended: the trials' class catches confirm it. The Hand Trial confirms a Rogue; the Field Trial a Ranger or Druid; the Yard Trial a Fighter, Barbarian, Monk or Paladin. The header reads "Monk, confirmed by the Yard Trial, day 35". The Font still confirms casters.*
3. **Q3. The staff sheets' bias rules.** (Blocks the staff text in PRs 2 and 6, not the code.) Proposed wording:
   - Hugh, rule 1: "**Charm is evidence of nothing.** Every report he writes on anyone with Deception 2 or more carries the words 'pleasant manner; unverified'."
   - Hugh, rule 2: "**Tidy answers.** Anyone with Discipline 75 or more is written up as 'sound' on the Paper, the Oral and the Reading Trial. Neat, ordered answers look like a good mind to him, and often are."
   - Hugh's Corvin beat: "Corvin sits a Charisma test and Hugh writes 'pleasant manner; unverified' beside a good number. Once Corvin's claims start matching the truth, Hugh either drops the words or does not."
   - Jory, rule 1: "**Casters are glass.** He stops a caster's body test at the first sign of strain, so their Strength and Constitution are filed as floors."
   - Hester, rules 1 to 3: as now, with "reads one band low (high)" replaced by "is written one word harsher (kinder)".
4. **Q4. Two rules from RM-4.** Hugh "passes the tidy on a narrow fail" and Hester "stops warlocks early" are not in the code or the staff sheets. Build them? *Default: not until you say yes.*
5. **Q5. Squeamishness.** No sheet holds anything it could be. Add a hidden factor (a dread of blood, say, which would be a new tag), read it from a hurt of the mind, or drop it from the Ward Round? *Default: drop it.*
6. **Q6. Milestones.** A milestone raises an attribute or a quest skill behind a tested number. RPT-9 names only training and conditions, so the box would show the old number with no mark. Should a milestone mark the boxes it touches *may have changed: grown since*? *Default: as written, no mark; the clerk learns of growth from debriefs and the next test.*
7. **Q7. The decisions of 3 December.** Hester's new name and anything else in `decisions-2026-12-03.md` that the code does not have yet. Please commit it, so a session can check.

## 16. Requirements, and where each lands

| Requirements | State |
| --- | --- |
| CON-1 to CON-8 | Built; CON-1's new reading holds through C15 and C20 |
| CON-9 | PR 2 and PR 3 (C13, the catch tables) |
| CON-10 | PR 1 (notes never hold a number), PR 2 (C12) |
| RM-1 to RM-3, RM-5, RM-8, RM-9 | Built |
| RM-4 | PRs 2 and 6 move biases into remarks and calling; Q3, Q4 |
| RM-6, RM-7 | Built; PR 3 adds the pens to the yard |
| WAT-1 to WAT-3, WAT-5, WAT-6 | Built |
| WAT-4 | PR 1 (*watched* notes) |
| WAT-7 | PR 2 (C23) |
| RPT-1 to RPT-8 | PR 2 |
| RPT-9 | PR 4; Q6 |
| RPT-10 | PRs 2, 3, 5, 6 |
| SHT-1 to SHT-6, SHT-8, SHT-9, SHT-11, SHT-12 | PR 1; SHT-6's refiling for martial classes, Q2 |
| SHT-5a | PR 1 |
| SHT-7 | PR 4 |
| SHT-10 | Waits for coworkers (rooms plan D9) |
| PLY-1, PLY-2, PLY-4 to PLY-7 | Built |
| PLY-3, PLY-8 | PR 2 (tests), PR 3 (trials) |
| ATT-1, ATT-4, ATT-5 | Built |
| ATT-2, ATT-3, ATT-6 | PR 2 |
| TRL-1 to TRL-5 | PR 3; the Circle in PR 6 |
| EXM-1 to EXM-4, EXM-6 to EXM-18, EXM-20, EXM-21 | Built |
| EXM-5 | PR 5 (C11) |
| EXM-19 | Built but for the visit's length: PR 5 |
| DNG-1 to DNG-6 | Built |
| PTY-1 to PTY-7 | Built |
| PTY-8 | PR 5 |
| MAG-1 to MAG-6 | Built; MAG-1's Circle reworked in PR 6 |
| MAG-7 | PR 6 |
| TRN-1 to TRN-7 | Built; TRN-4's pips and staleness in PR 4 |
| TRN-8 | PR 7 |
| INF-1 to INF-14, INF-16, INF-17, INF-19 | Built |
| INF-15 | Built; its staleness in PR 4 |
| INF-18 | Built; its quest part in PR 7 |
| INF-20 | PR 3 |
| SOC-1, SOC-4, SOC-5 | Built |
| SOC-2, SOC-3, SOC-6 | PR 2 |
| ECO-1 | PR 3 adds the Infirmary's booking |
| ECO-2, ECO-3 | Built |
| ORD-1 | This plan's order replaces stages 4 and 5 for the rework |

## 17. Done when

- Pull requests 1 to 6 are merged, every test passes headless, and the README's status table lists them.
- A random campaign of six months runs without errors and reports: tests and trials sat, results exact and floors, boxes stale, claims borne out and contradicted, and no number filed from anything but a test.
- `tools/mark_follower.gd` still plays Wenna's week to its end with every essential lesson done.
- Played by hand, each pull request's own "done when" still holds at the end.
