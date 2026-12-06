# Build Plan: The Character Sheet

6 December 2026, revision 3. For Claude Code sessions working in `Dewerwork/guild_game`, and for David. Revision 2 took in David's first answers of 6 December and the two documents committed in pull request #52; revision 3 takes in his second answers the same day (section 17 lists both). **Approved by David, 6 December 2026.** Every question in section 15 is answered.

This plan turns draft 6 of `rooms-and-testing-requirements.md` (5 December 2026) into work. Requirement IDs in brackets, such as (SHT-7), point at it. IDs such as ATR-2 or MIS-1 point at `quest-resolution-requirements.md`, and TWN-6 and the like at `conversation-system-requirements.md`. Decisions this plan takes are numbered C1, C2 and so on (section 14) so they do not collide with the rooms plan's D1 to D35, which still hold unless a C decision replaces one.

Every stage of `rooms-build-plan.md` is built (README milestones 11, 12 and 23 to 28), against drafts 3 to 5. Draft 6 changes what a test is for: tests become the only source of numbers, every number is exact, and everything else stays in words, on a character sheet. So this is a rework plan. It says what changes in code that already works, in what order, and what stays as it is.

---

## 1. What this delivers

When pull requests 0 to 6 are merged:

- Every adventurer's file opens on a two-page character sheet, laid out like a tabletop sheet: a header, the six attributes, the ten field skills and the eight quest skills, each with its Class, Trained and Tested columns, then conditions, magic, stamped remarks, a short test history and the clerk's notes.
- A blank box carries the latest thing the clerk has heard about it, in words, marked *claimed*, *watched* or *reported*. What someone claims at sign-up is on the sheet from the day they sign, marked *unproven*.
- **Tests have no dice.** Six attribute tests (and the Oral, for those who cannot read), six room trials and the Circle climb a ladder of single scores. The same candidate on the same day always gives the same result. Played to the limit, a test files the exact number; ended early, it files the highest step reached with a plus sign: someone whose true score is 15, stopped after clearing 12, is filed as "12+". Harm, and what a test catches, follow fixed rules the clerk can learn.
- **Biases touch words only.** A proctor's bias colours their advice, their report and their remarks. It never changes a number on the sheet, and never decides when a test ends.
- **Everything hidden can be found.** Every hidden thing a test is about (each attribute and skill, each talent, dread, hidden condition and sheet flag, every temperament trait, potential and growth, and the true class) has at least one test, trial or reading that finds it. A data check keeps it that way.
- **The class is found by elimination.** The first reading at the Font or the Circle confirms whether someone is a caster or martial. Each reading after that rules out two classes of that family that they are not, so the fourth names their true class. Before then, the clerk can read it from class hints in the proctors' words and from the shape of the sheet against the Class column.
- The Trained column fills from the yard log and empties when the box is tested. A box trained since its test, or touched by a condition since, is marked *may have changed*.
- Exams, drills, the Infirmary and the Magic Room write to the same sheet: exact numbers where something was measured, remarks in words where it was not.

## 2. What the review found

Draft 6 and the two new documents checked against the code at `9d12e50`. Each finding says where it lands. Findings David has answered say so.

| # | Finding | Where |
| --- | --- | --- |
| 1 | The decisions of 3 December are committed but not applied: `examiner.visit_days` is still 5 (EXM-19 says 7), the seniority weights are still 3, 4 and 1 (EXM-20 now says 4, 2 and 1), Hester Lune is not yet Mirabel Lune, Odo Fenn not yet Fenn Odo, and the `draft` flags are still set. | PR 0 |
| 2 | Field skills are 0 to 3 on every sheet; draft 6 and POL-3 read −3 to 3. **Decided:** −3 to 3 is a planned feature of quest resolution. This plan keeps 0 to 3. | C4; section 13 |
| 3 | The modifier: quest resolution rounds toward zero (ATR-2: 16 is +3, 9 is 0, 8 is −1). The sheet must show the modifier quests will use. | C2 |
| 4 | Tests are random today: noise by proctor skill, a harm roll on every step pushed too far, catch chances by proctor skill, and the Circle's accident roll. **Decided:** no randomness in a test. | 5.5, 5.6; C5 to C9 |
| 5 | Biases move numbers today (Hugh's `charm_low` and `tidy_high`, half of Jory's `glass`, Mirabel's control and reserve shifts) and decide when tests end (`glass`, and RM-4's "stops warlocks early"). **Decided:** text can be biased; nothing that reaches the sheet can. This replaces RPT-3's "in when the proctor calls the test" for tests. | 8.4, 12; Q1 for exams |
| 6 | The class is named outright today: the Font says "A Sorcerer by the water, whatever the file says", the Lockbox and the Sand Tray say "more Rogue than Fighter, by the look of it", and naming a caster's source names the class (each source belongs to one class). **Decided:** the first reading at the Font or the Circle confirms caster or martial; each reading after rules out two classes they are not, and the fourth names the class. | 5.8 |
| 7 | Twelve of the 29 talents can be caught by no test today, and draft 6 cuts formats that hold others. **Decided:** everything hidden must be findable. | 5.7 |
| 8 | Draft 6's new "can also catch" items are mostly not anything a sheet holds. Seven map onto existing factors. **Decided:** no new hidden factor; squeamishness, added in revision 2, is dropped. | C14 |
| 9 | Milestones raise attributes and quest skills (`sim/growth.gd`, lines 78 and 90) behind a tested number, and RPT-9 names only training and new conditions. **Decided:** a rise the clerk hears of marks the boxes. | 10; C27 |
| 10 | Sign-up claims only a class and a rank. Nothing claims a single box ("had my letters"). | 7.3 |
| 11 | Classes have quest skill tags (`classes.json`) but no field skills. SHT-6's Class column needs both. | 7.2 |
| 12 | SHT-12 already holds (fit shows only on F3), but the dispatch form cannot open anyone's file, and the sheet is now all the clerk has to go on. | 7.6 |
| 13 | Exams are judgements on chances (`Exams.round_chance`), but EXM-5 asks them to file exact scores. **Decided:** exams keep their chances and biased margins; only the boxes they write are exact. | C12; Q1 |
| 14 | `attribute_tested` events carry the reading, and gossip retells events. Gossip must never carry a number (CON-10, SOC-3). | C13 |
| 15 | Saves hold word-band readings (save format 9). | C21 |
| 16 | SHT-10 needs coworkers, who are only names (rooms plan D9). | Waits |
| 17 | Small: the sketch in section 5a files Maren as a Fighter; her sheet says Paladin. | None |

## 3. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at `9d12e50` (pull request #52). 1702 tests pass headless.
- **Read first:** this plan; draft 6; `decisions-2026-12-03.md` section 3 (for PR 0); `quest-resolution-requirements.md` sections 8 and 15 (the modifier and misfiling); the README's "Rules the brief left open", "Writing a test" and "Writing a staff sheet"; and `full-build-plan.md` section 1.1, whose house rules still hold.
- **Godot:** a cloud container may already have 4.7.2 (`godot --version`). If not, the README says how to get it and run GUT headless.
- **Next to other work:** pull requests 3 to 8 of `town-build-brief.md` are not built, nor is quest resolution. Downtime (town PR 4) replaces the daily choice of room in `sim/rooms.gd`, which 7.4 touches. All of them touch `sim/simulation.gd`. Whichever lands second merges the first.
- **Order:** PR 0, PR 1, PR 2. After PR 2, PRs 3, 5 and 6 can be built side by side. PR 4 goes after PR 3, so that skills can go stale too.

## 4. House rules this work must keep

Those of `full-build-plan.md` 1.1 hold. These are the ones this work runs into most:

1. `sim/` stays plain GDScript, testable headless.
2. Every player action is a method on `Simulation`, in `ACTIONS`, recorded and replayed. Stamped ones go through `_stamp()`.
3. **A test, a trial or a reading draws no random number at all.** Anything random elsewhere (making a generated adventurer, a quest) uses a generator of its own, never the main one.
4. **Views hold no hidden value.** The sheet is built only from what the clerk knows: the file, tested boxes, notes, remarks, the yard log and the class on file. A test checks that no number reaches the sheet except from a tested box.
5. Content lives in `data/`, checked by `GameData.validate()`.
6. New tuning keys go in `data/tuning.json` and `tests/fixtures/tuning_brief.json`.
7. **The golden master.** PRs 0 to 6 all change what the game shows or does: record it again in the same commit and say so. Never record again to make a refactor pass.
8. **Save format.** Each pull request that changes a saved shape adds one step to `SaveFile.steps()`. The fixtures `save_v1` to `save_v8` must still load.
9. Design documents use no em or en dashes; the staff check reads `docs/staff/`.
10. Every new reaction is in `Reactions.EVENTS` with a default in `data/adventurers.json`.
11. New content (claims, hints, remarks, report lines, class field skills, staff wording) is marked `"draft": true` until David reads it, and reported by `GameData.warnings()`. Anything else on a cast or staff sheet is David's to approve.
12. The README is kept current: the status table, How to play, Project layout, "Rules the brief left open", "Writing a test", and the new "Writing a trial", "Writing a claim" and "Writing a class hint".

## 5. Shared pieces

Built in PR 1 or PR 2 and used by everything after.

### 5.1 Boxes (PR 1)

A box is one line of the sheet. Its id is its kind and its name: `attr:strength`, `field:stealth`, `quest:heavy_combat`. New `sim/sheet.gd` (`class_name Sheet`) holds:

- The order of the boxes: the six attributes in `Attributes.NAMES` order, the ten field skills in `FieldSkills.ALL` order, the eight quest skills in the order of `classes.json`'s tags.
- Each box's range, from tuning: attributes `sheet.attribute_min` to `sheet.attribute_max` (3 to 24); field skills `sheet.field_min` to `sheet.field_max` (0 to 3, C4); quest skills 0 to 3.
- `value_now(adventurer, box)`: the true value today, with conditions (`Adventurer.attribute()`, `FieldSkills.rating()`, the effective quest skill). Only the ladder and the exams read it, never a view.
- `modifier(score)`: (score − 10) ÷ 2, rounded toward zero, as ATR-2 has it (C2). 17 is +3, 15 is +2, 11 and 9 are 0, 8 and 7 are −1.
- `boxes_touched(focus)` and `boxes_of_condition(cond)`: which boxes a training focus or a condition's effects reach (PR 4).

### 5.2 The tested box (PR 1, filled from PR 2)

`Adventurer.tested_boxes: Dictionary`, box id to:

```
{"score": 12, "floor": true, "day": 31, "test": "The Lift", "by": "Jory Brask", "run": 12,
 "under": ["Broken arm"]}
```

- `floor` true is written with a plus sign: "12+".
- `under` lists the conditions the clerk knows of, including any the test itself caught, whose effects reach this box at the time (RPT-3, C16). A hidden condition is not listed; the number is still true for the day.
- A newer result replaces the box (C10). `Adventurer.test_history` keeps every result, newest first, for page two.
- Saved under the "clerk" tag, as `readings` are today.

### 5.3 Notes in words (PR 1)

`ClerkKnowledge.box_notes`: person id to box id to a list of notes, oldest first:

```
{"day": 30, "how": "claimed", "words": "had my letters", "from": "maren_voss", "unproven": true, "at_least": 10}
```

- `how` is `claimed` (what they told the clerk), `watched` (what the clerk saw), `reported` (a debrief, a member of staff, an old reading), or `clerk` (what the clerk wrote).
- `unproven` is set on claims and cleared when a test fills the box (SHT-5a). The note stays in the history.
- `at_least` is set on claims only: the value the claim implies (C18).
- The sheet shows the newest note in a blank box (SHT-5). Every note shows on page two.
- A note never holds a number (CON-10). The data check refuses a claim phrase or an observation with a digit in it.

### 5.4 Stamped remarks (PR 2)

`Adventurer.remarks`, newest first: `{"day", "by", "words", "kind", "run", "box"}`. Kinds: `caught`, `trait`, `hint`, `raw`, `bias`, `lie`, `drill`, `magic`, `exam`, `claim`. A remark is a fact about that day in the proctor's words (RPT-5): "froze at the top of the climb". Remarks are text, so a proctor's bias may colour them. Warnings (RPT-7) stay where they are, as now, and point at the remark that raised them.

### 5.5 The ladder (PR 2)

New `sim/ladder.gd`: one engine for attribute tests, trial stations and the Circle (PLY-8). It draws no random number.

- **Steps.** Every whole score in the box's range.
- **Opening.** The proctor sets the first step: the test's or station's `opens_at`, else `tests.opens_at.attribute` (10) or `tests.opens_at.skill` (1). A retest opens one below the number on file, if that is higher (C6).
- **Clearing.** A step is cleared if it is at or under `Sheet.value_now()`. Nothing else moves it: no noise, no fit, no nerves, no bias (RPT-3, RPT-8).
- **A failed opening.** The proctor steps down one a round until a step is cleared: that step is the exact score. The bottom of a range is always cleared. Neither the opening nor stepping down can harm.
- **Push.** Tries the next step up. Cleared, the reached step rises. Failed, the exact score is the step below: a push only ever goes one above a cleared step, so the first failure is always the true value plus one.
- **The top.** Clearing the top of the range files it exact (C11).
- **Strain.** A step cleared within `tests.strain_steps` (2) of the true value adds `fatigue.per_hard_step` (3), and the proctor says so in their advice ("He's straining, Clerk."). The advice is words and may carry bias; the strain itself is fixed.
- **Hold.** A round at the current step that learns nothing. It leaves the candidate *rested* until their next strained step.
- **Harm (C7).** Only a pushed step that fails can harm, and it always does unless the candidate is rested and not worn out. On a body test or a station with a harm list, they take the first condition on the list, or the second if they were worn out. On a mind test they are distressed: the test ends, with the exact score already found, and a remark says so. In the Circle it is a magic accident (12). Tests and trials never kill, but the Circle can (MAG-5).
- **Rounds.** Every round, Hold included, counts toward `tests.most_rounds` (16). When they run out, the test ends as if called.
- **Ending early.** Called by the clerk, or stopped by the candidate, a test files a floor: the highest step cleared, with a plus sign. Nothing is filed if no step was cleared.
- **The candidate's say (PLY-4),** by fixed rules on temperament: someone with Courage under `tests.stop_courage_under` (40) asks to stop at their first strained step; someone with Ambition and Courage both 65 or more, called while straining, pushes one more step alone, unrested. The clerk may refuse a request to stop, at the existing morale cost.
- **The proctor's play-out (C8).** When the clerk does not play a test, the proctor plays it the same way every time: push, hold after each strained step, push again, until the step fails, the candidate asks to stop, or rounds run out. Their bias shows only in their advice and remarks. An unplayed test is exact unless the candidate stopped it.

### 5.6 What a test catches (PR 2)

Catches no longer roll. Each catch in the data has a `need`, the proctor skill it takes (0 to 3, default 0), and optionally an `ask`, the question that brings it out (C9).

- A catch fires when its test or station has run its opening round, the proctor's skill (with fixtures) meets its `need`, and, if it has an `ask`, that question was asked.
- When the proctor plays a test out, they ask their `default_question`. The clerk taking part can ask the others: this is what taking part buys (PLY-1).
- `catch_by_skill` leaves `tests.json`. Proctor skill now means which catches a proctor can make, and fixtures that raise it unlock more (C9).
- Whatever is caught becomes a remark (5.4), and a warning where it bears on quests (RPT-7).

### 5.7 Everything hidden can be found (PRs 2 to 6)

Every hidden thing a test is about has at least one route that needs no more than its proctor's own skill, with no fixture bought. The routes, by the pull request that builds them:

| Hidden thing | Found by |
| --- | --- |
| Each attribute | Its attribute test (PR 2) |
| Each field skill and quest skill | Its trial station (PR 3); Arcane in the Circle (PR 6) |
| Each talent | 8.6, 9.3 and 12 give every one of the 29 a route |
| Dreads, by tag | Heavy combat: the Yard Trial's bout. Flying: its climb. Wilderness: the Field Trial's night camp. Beasts: its dogs. Traps: the Hand Trial's chest. Negotiation: the Talking Trial's haggling. Undead: the Reading Trial's dead. Arcane: the Circle |
| Hidden conditions | Lasting harm and wounds: the Lift, the Long March, the Yard Trial. Sickness: the Long March, the night camp. Magical: the Lantern, the Long March. Hurts of the mind: the Watch, the Hand Trial, and an assessment that names them (Sister Thole's `low_spirits`). Losses cannot be hidden (rooms plan D28) |
| Cannot read | The Paper, the Reading Trial |
| A brave face over low spirits (`masks_morale`) | The Talking Trial |
| A latent spark, wild magic | The Font and the Circle (PR 6) |
| A bargain-mark | The Watch, as voices nobody else hears; the Lantern |
| Caster or martial | The first reading at the Font, or at the Circle for anyone who refuses the Font (5.8) |
| The true class | The fourth reading at the Font or the Circle names it (5.8); before that, its class hint and the shape of the sheet |
| Each temperament trait | A trait remark in three words, low, middle or high (C15): Courage at the Bags and the Yard Trial's bout; Discipline and Ambition at the Panel; Honesty at the Talking Trial's Staged Lie; Empathy at the Ward Round; Sociability at the Field Trial's night camp |
| Potential | A remark at the Panel and the Yard Trial: "more in them than they've shown", or "about what they will ever be" |
| Growth | Rawness (RPT-6) on any attribute test; how fast they learn, at the Paper; the yard log |
| True rank | Exam margins (Q1) and debriefs, as built |
| Coin, chemistry, preferences | Drills, supper and requests for work, as built |

Loyalty, morale, trust, feelings, backstory facts and lies are found in talk, by the conversation system, and are not this plan's.

New `tests/test_findable.gd` reads the data and fails on any hidden thing of the kinds above with no route. It carries a `STILL_HIDDEN` list for things whose route a later pull request builds; the list must be empty when PR 6 merges.

### 5.8 Caster or martial, then the class (PRs 2, 3 and 6)

- **Families (C3).** Caster: Bard, Cleric, Druid, Sorcerer, Warlock, Wizard (`Rooms.CASTERS`). Martial: Barbarian, Fighter, Monk, Paladin, Ranger, Rogue. The Rogue, "partly martial" in `class_roles.json`, counts as martial here: no water answers to it. Six classes in each.
- **The first reading confirms the family.** The Font: the water answers (caster) or lies still (martial). It no longer names the source, since each source belongs to one class. For someone who refuses the Font, the Circle: the chalk answers to any caster, whatever their Arcane, and lies dead for anyone martial. The family is always that of the true class: a latent spark is a remark in the magic block, and the data check refuses one on a sheet whose true class is martial (C26). The header reads "caster, by the Font, day 31".
- **Each later reading rules out two classes (C24).** The Font and the Circle share one count for each person. Every reading after the first rules out two classes of the family that they are not; with two left, the next rules out the last wrong one and names the class. So the second reading leaves four, the third two, and the fourth names the class: "Druid, by the Font, day 52". Mirabel says each in her own words ("Not a Bard. Not a Cleric either."). Her biases colour how she says it, never which classes go or how many. A finished reading counts: a refused Font counts for nothing, and a Circle counts once its opening cast is made. The Lantern does not count. Naming a class this way costs four readings: 80 to 100 c and four days of the Magic Room's booking.
- **Which two (C25).** No dice: the wrong classes of their family go in an order fixed for each person, sorted by a hash of the campaign seed, their id and the class name, as `Growth.rank_up()` seeds its own. A hash gives the same answer every time, so a replay, a save and a reload rule out the same classes in the same order, and the first two to go say nothing about which are left. `Adventurer.class_ruled_out` keeps the list, in the order they went.
- **The filed class ruled out.** When a reading rules out the class on file, Mirabel says so ("Not a Wizard, whatever your file says."), and the header shows it struck through.
- **Class hints.** New `data/class_hints.json`: for each class, the test or station where it shows and a line in that proctor's voice that never names it. Shown as a `hint` remark whenever someone of that true class sits that station, filed rightly or not, so the clerk can learn each hint from people whose class they trust, and then read it in someone they do not, without paying for four readings. Martial classes show at the Yard Trial's bout (Fighter, Barbarian, Monk, Paladin), the Field Trial (Ranger) and the Hand Trial (Rogue); casters at the Circle (Sorcerer, Warlock, Wizard), the Ward Round (Cleric), the Field Trial's mule (Druid) and the Talking Trial (Bard).
- **What goes.** The misfile catches on the Lockbox and the Sand Tray, and the Font's `font_source`, `font_class` and `font_misfiled` lines, replaced by lines for the family, for each class ruled out, and for the class named.
- **The header and the Class column (SHT-4, SHT-6).** The header shows the family, then the classes still open, then the class once named, beside the class on file. The Class column follows the class on file. Refiling stays the clerk's action: once a class is named, the clerk can refile to match it, and the Class column changes. Before then, refiling is a deduction from hints, the sheet lining up and the classes still open (and, once quest resolution's MIS-1 is built, the yard log saying they are coming on again).
- **The casting attribute (MAG-7).** Once a caster's class is named, the magic block gives its casting attribute and its source.

## 6. Pull request 0: the decisions of 3 December

Apply `decisions-2026-12-03.md` section 3 as it stands: the tuning (`examiner.visit_days` 7, the seniority weights, living costs), the fixture costs, Fenn Odo, **Mirabel Lune** (names, and the id `mirabel_lune` with a save step if the save holds the id), Maren's Saltmarch history, Jory's informer beat, Hugh's Grey Book, and clearing every `"draft": true`. Record the golden master and the old save fixtures again where names or tuning appear in them, and say so.

It goes first because every later pull request names Mirabel and reads her files.

## 7. Pull request 1: the sheet

**Covers:** SHT-1 to SHT-6, SHT-8, SHT-9, SHT-11, SHT-12, WAT-4, CON-10. **Changes no test, exam or reading.** The sheet is drawn from what exists; its Tested column stays blank until PR 2.

### 7.1 Model

- `sim/sheet.gd` (5.1), `Adventurer.tested_boxes`, `test_history` and `remarks` (empty for now), `ClerkKnowledge.box_notes` (5.3).
- `sheet_view()` (7.5). `Adventurer.font_found` gains `day`, for the header.
- New free action `note_box(adventurer_id, box, words)`: the clerk writes a note in a box (`how: "clerk"`).

### 7.2 The Class column (SHT-6)

- `classes.json` gains `field_skills`, two or three per class, drafted for David: Barbarian athletics, survival; Bard persuasion, lore, deception; Cleric medicine, lore, persuasion; Druid survival, animal handling, medicine; Fighter athletics, perception; Monk athletics, stealth, perception; Paladin athletics, persuasion, medicine; Ranger survival, perception, stealth; Rogue locks and devices, stealth, deception; Sorcerer lore, persuasion; Warlock lore, deception; Wizard lore, locks and devices.
- The column reads the class on file: its tags and its field skills. When the clerk refiles someone, it changes. A Class mark is never a score.

### 7.3 Claims (SHT-5a)

- **The cast.** Each sheet in `data/cast/` gains optional `claims`: `[{"box": "field:survival", "words": "grew up herding", "at_least": 2}]`, drafted from `docs/cast/*.md`. Twelve sheets, one to three claims each, in their voices.
- **Everyone else.** New `data/claims.json`: for each box, phrases in a few registers (plain, modest, boastful), each with the `at_least` it implies. Someone generated claims one to three of their best boxes; anyone ambitious (Ambition 60 or more) or less than honest (Honesty under `temperament.honest_at`) boasts one box a point above the truth (C19). Chosen when the adventurer is made, on their own generator.
- **When.** Claims are written as notes on the day someone signs, marked *claimed, unproven*. An old save gains them on load, dated to the day each person signed.
- **Later claims (SHT-5a, proposed).** Backstory facts gain optional `bears_on` boxes, drafted for the twelve. When someone tells the clerk a fact that bears on a box, a *claimed* note goes on it, marked *unproven* (C20).

### 7.4 Watched and reported notes (WAT-4, SHT-5)

- **Watched.** `Rooms.DOING` gains the box each activity bears on: lifting `attr:strength`; sparring `quest:heavy_combat`; running the wall `field:athletics`; at the butts `quest:flying`; at the circle `quest:arcane`; reading `field:lore`. Looking in writes the observation the clerk already gets (`Rooms.observe`) as a *watched* note on that box. Activities with no box ("drilling", "in bed") write none.
- **Reported.** Read `sim/debrief.gd` first. Where a debrief line already names whoever's field skill eased a hidden hazard, file it as a *reported* note on that field skill. Where it does not, add the line rather than inventing a source. Coworkers' notes (SHT-10) wait.

### 7.5 The sheet view

`Simulation.sheet_view(adventurer_id) -> Dictionary`, part of `file_view()`:

- `header`: name, people, age; the class claimed and the class on file; the family confirmed, by what and when, then the classes still open, or the class once named (5.8); the rank on file, with the exam, its margin and the day, or *unexamined* (SHT-4).
- `boxes`: one row per box, in order: `box`, `label`, `kind`, `class_mark` (bool), `trained` (0, 1 or 2 pips; PR 4), `tested` (the record of 5.2 with `modifier`, `stale` and `stale_why`, or null), `note` (the newest note, or null).
- `page_two`: conditions on file, the magic block, remarks, the test history, every note.

### 7.6 Screen and dispatch

- The file's first two pages are the sheet, in the paper style the UX rework set (fixed pages, turned at the corner). Page one as in the requirements' sketch, with floors written "12+"; page two as in SHT-8. The old "who they are" page folds into the header and page two. The Readings table stays on page two until PR 2 removes it.
- A blank box shows its newest note in hand-written ink with its mark (*claimed, unproven*, *watched*, *reported*). The clerk writes in a box through the paper `Blank`. Hover only names a thing.
- **Dispatch (SHT-12).** The fit stays only on the F3 overlay. A guard test checks that no key of `view()`, `file_view()` or the dispatch rows holds fit, in numbers or in words. Clicking a name on the dispatch form opens that person's file at the sheet.
- **Onboarding,** optional: one lesson on day 2 or 3 in which Wenna turns to a sheet and says what a blank box and *unproven* mean. Add it only if `tools/mark_follower.gd` still plays the week to its end with every essential lesson done.

### 7.7 Save, tests and done when

- **Save:** one new format step. `tested_boxes`, `test_history`, `remarks` and `box_notes` start empty; claims are generated as 7.3 says.
- **Tests:** `test_sheet.gd` (boxes, ranges, modifiers rounded toward zero, header, Class marks, newest note, *unproven*), `test_claims.gd` (cast claims; generated claims are the same on the same seed; boasts follow temperament), `test_sheet_view.gd` (for every cast member on the day they sign and after a played month, no digit on the sheet that is not in a tested box), `test_ui_sheet.gd`.
- **Done when:** Maren's file on the day she signs (day 30) shows her header (Paladin claimed, unexamined), every box blank, her Class marks, her claims in her own words marked *unproven*, and, after looking in on the yard while she lifts, a *watched* note beside Strength. No number appears anywhere on the sheet.

## 8. Pull request 2: exact attribute tests

**Covers:** ATT-1 to ATT-6, RPT-1 to RPT-8, RPT-10 for tests, PLY-3 and PLY-8 for tests, SOC-2, SOC-3, SOC-6, WAT-7, CON-1, CON-9 for tests.

### 8.1 Data

`data/tests.json` keeps seven formats. Each loses `fit` and gains `standard` or `alternate_of`, and its catches gain `need` and `ask` (5.6):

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

`AttributeTests.validate()` now checks: exactly one standard format per attribute; an alternate names a standard format of the same attribute; no `fit` key; every catch has a `need` its proctor can meet or a fixture can raise them to.

### 8.2 The run

- `_test_attempt()` runs the ladder (5.5). `AttributeTests.bounds()`, `bands_of()`, the total of `score_mods()`, `_test_harm()`'s roll and the run's random generator go; so do `tests.steps`, `tests.noise_by_skill` and `tests.risk_per_step_over`.
- **Change tack (ATT-3)** is offered only on the Paper, and only once it has shown they cannot read. The Oral starts at its own opening. Only the format that finishes files a score.
- **Ask** in the Oral and the Panel keeps its fixed question lists (rooms plan D11). Asking brings out the catches tied to that question (5.6). It never moves a number.
- **Unordered runs (WAT-7)** fill the sheet as ordered ones do.

### 8.3 Results

A finished test writes, in `_apply_test()`:

1. The box (5.2): exact, "12+", or nothing.
2. Remarks (5.4): what was caught (8.6); the trait the test reads (5.7); rawness (RPT-6); nerves as "shook throughout" (RPT-8); the proctor's bias remarks (8.4); a lie the file can prove (Hugh's `file_lies`, unchanged); a claim the score contradicts (8.5).
3. Warnings (RPT-7): catches as now, and a weakness when an exact attribute is at or under `tests.weakness_score_at_most` (7), with its weakness tags. A floor never warns.
4. The report (RPT-1), next morning, in `data/reports/test.json`, in the proctor's voice: "Strength 15, plus 2. The Lift, to the limit." or "Charisma 12 and more. We stopped there." Then the remarks.
5. The event `attribute_tested`, whose facts gain `score` and `floor` and lose `band`. Its gossip and file wording uses a word, not the number (C13).

### 8.4 Biases touch words only

`Bias.test_shift()` goes, and no bias rule may end a test. Biases live in the proctor's advice, report and remarks:

| Rule | Today | Now |
| --- | --- | --- |
| `charm_low` (Hugh) | Charisma one band low; "pleasant manner; unverified" | The remark only, on every Charisma test and (PR 3) the Talking Trial |
| `tidy_high` (Hugh) | One band high on the Paper and the Oral | The remark "sound", on the Paper, the Oral and (PR 3) the Reading Trial |
| `glass` (Jory) | Stops a caster's body test a step early; Strength and Constitution a band low | Advice only: "Stop it there, Clerk. Casters are glass." The clerk may take it. Playing it out himself, he goes to the limit like anyone |
| `file_lies` (Hugh) | Records a lie the file can prove | Unchanged, as a remark |

`calls_distress`, `yard_calls` and `never_call_brave` stay as they are for exams (Q1). In tests they become advice.

### 8.5 Telling them, gossip and claims

- **Telling them (SOC-2).** `tell_reading()`: "Tell them straight" gives the number; "Soften it" gives the word; "Keep it on file" says nothing. Reactions unchanged.
- **Hearsay (SOC-3, C13).** The old band names (Feeble, Poor, Below average, Average, Good, Strong, Exceptional, Remarkable, Legendary) become the words for a score in gossip, in the file's wording of events and in "Soften it". Only the sheet and the proctor's report hold the number.
- **A contradicted claim (SOC-6, C18).** When a test files an exact score under an *unproven* claim's `at_least`, the claim is contradicted: a remark in the proctor's voice ("Said she had her letters. She has some."), the event `claim_tested`, and the new reaction `claim_contradicted`, read through temperament. A claim the test bears out clears its *unproven* mark and nothing more.

### 8.6 What the attribute tests catch

Every catch of a cut format moves here or to the trials (9.3). Draft 6's new items are read from what the sheets hold (C14).

| Test | Catches | Trait read (5.7) | From |
| --- | --- | --- | --- |
| The Lift | An old back injury: lasting harm or a wound in the torso or back. Talent `broad_back` | | The Lift, the Rope |
| The Bags | Old hand wounds: lasting harm or a wound in a hand or arm. Talents `first_through_the_door`, `quick_hands` | Courage ("nerve") | The Bags, the Pin Board |
| The Long March | Chronic injuries, old wounds: lasting harm and wounds. A sickness starting: sickness, and magical conditions. Talents `pack_mule`, `a_tune_for_the_road` | | The Long March, the Cold Night |
| The Paper | Not being able to read. Talents `archivist`, `the_plan`, `quick_study` | How fast they learn (growth) | The Paper, the Oral |
| The Oral | Talents `archivist`, `lecturer`, `the_plan`, `quick_study` | How fast they learn | The Oral |
| The Watch | Voices nobody else hears: a bargain-mark or a hurt of the mind, written "heard something nobody else did". Talents `grave_sense`, `lantern_eyes` | | The Watch, the Pin Board |
| The Panel | Talents `steady_voice`, `lecturer`, `mentor`, `stared_at` | Discipline ("a temper"), Ambition, Courage ("freezes before authority"); potential | The Panel |

### 8.7 Staff and fixtures

- Jory's and Hugh's `proctor_skills` lose the keys of cut formats (`lockbox`, `puzzle_box`, `sand_tray`). PR 3 adds the trials' keys.
- The oral exam table and the Long March route keep their effects: they raise a proctor's skill, which now unlocks catches (5.6).
- `docs/staff/hugh_tallis.md` rules 1 and 2 and his Corvin beat, and `docs/staff/jory_brask.md` rule 1, are reworded as Q2 has it. The code can merge before the words; the staff check must still pass.

### 8.8 Save, tests and done when

- **Save:** one new format step. Each old reading becomes a *reported* note on its attribute, in words ("Read Good on the Lift, day 31, signed Jory Brask"), never a number (C21). A run of a cut format still open is closed with nothing filed, and its cost goes back to whoever paid. `readings`, the Readings table and `_readings_view()` go.
- **Tests:** rewrite `test_attribute_tests.gd` (exact on a failed push; "12+" when called after clearing 12; stepping down; the top; the same result on every replay and from every proctor; harm only on an unrested failed push; most rounds; the play-out), `test_bias.gd` (for every cast member and every test, the filed score equals the true value whoever proctors and whatever their bias; each rule writes its remark; no rule ends a test), `test_catches.gd` (each catch fires exactly when its `need` and `ask` are met), `test_findable.gd` (5.7), `test_reports.gd`, `test_ui_tests.gd`.
- **Done when:** Bram pushed up the Lift to his limit files Strength 17, plus 3, every time; pushed past it without a Hold he bruises his ribs, and with a Hold he does not; Corvin's Panel called after clearing 12 files "Charisma 12+" with "pleasant manner; unverified" as a remark; Hob's knees are found on the Long March every time; and Isaura's Strength reads the same whether Jory runs the Lift or the clerk does.

## 9. Pull request 3: room trials

**Covers:** TRL-1 to TRL-5 (the Circle in PR 6), INF-20, ECO-1, the trial half of PLY-3, and CON-9 for trials.

### 9.1 Data and the run

- New `data/trials.json`: each trial's id, name, room, proctor post, time, cost, text, `default_question`, and its stations in order. A station has `id`, `name`, `box`, optional `opens_at`, `harm`, `catches` (with `need` and `ask`), `reads` (a temperament trait) and `questions`.
- A trial is a `TestRun` of kind `trial`, with `stations`, `station_index` and a ladder state for each. One booking, one report.
- **Moves:** push, hold and call act on the current station (call files a floor for it). **Skip** leaves the station's box untested and goes on (TRL-3). Ask works in the Talking Trial and the Reading Trial. When a station ends, the next begins; the trial ends after the last.
- A trial left unfinished is played out by its proctor at the end of the day, station by station, by 5.5's play-out.
- Booked with `send_to_room(id, room, "trial", trial_id)`. The Send to chit lists trials beside tests.
- New tuning: `rooms.infirmary.bookings_per_day` (1), for the Ward Round (ECO-1).

### 9.2 The six trials

Each station scores one box (C17). Draft 6's "handling the guild's dogs and mule" is two stations, and the Reading Trial's questions are two, so that every box has one ladder.

| Trial | Room, proctor | Stations, in order, and the box each scores | Time, cost |
| --- | --- | --- | --- |
| The Yard Trial | Yard, Jory | The obstacle course (Athletics; harm), sneaking past the Yardmaster (Stealth), the bout with a yard hand (Heavy combat; the worst harm, TRL-4), shooting at swung targets (Flying) | Half a day, 10 c |
| The Field Trial | Yard and the pens, Jory | The Sand Tray (Survival), the mule (Animal handling), the dogs (Beasts), a night camp in the yard (Wilderness) | A day and its night, 10 c |
| The Hand Trial | Testing Room, Hugh | The Lockbox (Locks and devices), a trapped chest (Traps) | Half a day, 10 c |
| The Talking Trial | Testing Room, Hugh | The Angry Client (Persuasion), the Staged Lie turned round, they tell it (Deception), haggling with a hired actor (Negotiation) | Half a day, 10 c |
| The Reading Trial | Testing Room, Hugh | Questions on monsters and places (Lore), questions on the dead (Undead), a room with things out of place (Perception) | Half a day, 5 c |
| The Ward Round | Infirmary, Sister Thole | Dress a wound, set a splint, judge which patient is worst: one ladder for Medicine, each task the words of a step | Half a day, 5 c |

### 9.3 What the trials catch

| Trial | Catches | Trait read | Class hints |
| --- | --- | --- | --- |
| The Yard Trial | Fear of heights: a dread of `flying`, at the course's climb. A dread of `heavy_combat`, at the bout. A fighter's old wounds: lasting harm and wounds. Talents `hold_the_line`, `shield_wall` (the bout), `shoulder_to_the_door` (the course), `steady_bow` (the shooting), `quick_hands` (the bout) | Courage (the bout); potential | Fighter, Barbarian, Monk, Paladin, at the bout |
| The Field Trial | Fear of animals: a dread of `beasts`, at the dogs. A dread of `wilderness`, at the night camp. Sickness and magical conditions at the night camp (from the Cold Night). Talents `beast_speaker` (the dogs), `calm_the_herd` (the mule), `old_campaigner` (the night camp) | Sociability (the night camp) | Ranger at the Sand Tray; Druid at the mule |
| The Hand Trial | A dread of `traps`, at the chest. The shakes: a remark when worn out or carrying a hurt of the mind. Talents `quick_fingers` (the Lockbox), `sappers_eye` (the chest) | | Rogue at the Lockbox |
| The Talking Trial | A dread of `negotiation`, at the haggling. A brave face over low spirits (from the Staged Lie and the Angry Client). Talents `silver_tongue` (the Angry Client), `inside_man` (the Staged Lie), `patter` (the haggling). `charm_low`'s remark | Honesty, as a liar's ease or its want (the Staged Lie) | Bard, at the Angry Client |
| The Reading Trial | Not being able to read: the questions are on paper, and Hugh puts them aloud to someone who cannot read, filing the remark. A dread of `undead`, at the dead. Talents `archivist`, `grave_sense`, `last_rites` (the dead). Book learning against quick wits: a remark when Lore and Perception come out two or more apart. `tidy_high`'s remark | | |
| The Ward Round | Talent `last_rites` | Empathy | Cleric |

### 9.4 Staff, screen and art

- `proctor_skills` gain `yard_trial`, `field_trial` (Jory), `hand_trial`, `talking_trial`, `reading_trial` (Hugh) and `ward_round` (Sister Thole).
- New `data/class_hints.json` (5.8), drafted: one line per class, in the voice of the proctor where it shows.
- Trials are played in their rooms, as tests are, a station at a time, with the station's name on the slate.
- The yard gains a pen in `ui/art/room_art.gd`: two dogs and a mule, there from day one (RM-7).
- The report lists each station's box, its number or "12+" or "skipped", then the remarks.

### 9.5 Tests and done when

- **Tests:** `test_trials.gd` (station order; skip; a called station files a floor and the trial goes on; one booking; play-out; the same result on every replay; never kills), `test_class_hints.gd` (a hint shows for the true class whatever the file says, and never names a class), `test_ui_trials.gd`. Empty the trial entries from `STILL_HIDDEN`. Extend the random player and `tools/play_month.gd`.
- **Done when:** Hal's Yard Trial, played to each limit, files Athletics 3, Stealth 2, Heavy combat 2 and Flying 0, and its bout writes the Monk's hint, not the Fighter's, though nothing on the sheet says "Monk"; skipping the shooting leaves Flying blank; calling the bout after its opening files "Heavy combat 1+"; Hob's Field Trial files Survival 3, Animal handling 3, Beasts 2 and Wilderness 3; Bram's mule writes the Druid's hint; Corvin's Talking Trial carries "pleasant manner; unverified" while his Persuasion files a true 3; and Edda's Ward Round writes the Cleric's hint.

## 10. Pull request 4: the Trained column and staleness

**Covers:** SHT-7, RPT-9, TRN-4, the staleness part of INF-15.

- **What was trained.** `Adventurer.trained_since`: box id to weeks. `_train_one()` adds a week to every box its focus touches, whether or not anything rose and whoever chose the focus (SHT-7): an attribute or skill focus touches its box; a class focus touches the class's tags and field skills (`Sheet.boxes_touched`). Training in the Magic Room counts the same. Any test that writes a box empties its count. For a box never tested, the count runs from sign-up.
- **The pips.** None at 0 weeks; some up to `sheet.pips_some_weeks_most` (2); a lot beyond. The pips say how much they worked, never how good they are.
- **The event.** `trained_week`'s facts gain the focus id, so the count can be rebuilt from the journal later.
- **Staleness (RPT-9).** Worked out in the view, from what the clerk knows. A tested box is *may have changed* when, since its test:
  - its `trained_since` count is above 0 ("trained since");
  - a condition the clerk knows of, whose effects reach the box, was added ("hurt since: broken arm"), losses included (INF-15);
  - a condition in its `under` list has healed ("the broken arm has healed") (C16);
  - they have grown since, as far as the clerk has heard (C27): a debrief that carries their `grown` line marks every tested attribute and quest skill box of theirs ("grown since"). It marks them all, not only those that moved, so the mark tells no more than the debrief did.
  The number stays beside the mark. Time alone never makes a box stale. Testing it again clears the mark.
- **Save:** one new format step. `trained_since` starts empty; the old `trained_week` events have no focus id to rebuild from.
- **Tests:** `test_sheet_staleness.gd` (each reason; the mark clears on a retest; a hidden condition does not mark; a rise with no `grown` line in the debrief does not mark), and the pips in `test_training.gd`.
- **Done when:** two weeks of Linna in the yard on Dexterity fill two pips and mark her tested Dexterity *may have changed: trained since*; testing it again empties the pips, clears the mark and shows what the training did.

## 11. Pull request 5: exams, drills and the Infirmary on the sheet

**Covers:** EXM-5, PTY-8, INF-6's place on the sheet, SHT-4 for exams.

- **Scores seen in exams (EXM-5, C12).** A part in `data/exams.json` may name boxes in `writes`. When that part runs all its rounds without being called, each box it names files the candidate's true value that day, exact, signed by whoever ran the exam. A called part files nothing. To start: the D exam's Bout, the A exam's Proving Ground and the S exam's Second Proving write `quest:heavy_combat`. More can be added in data. Exam rounds keep their chances and their biased margins (Q1); only the boxes an exam writes are exact and unbiased.
- **Away exams.** The visiting examiner's exams file what they file when her report comes home (WAT-7, PLY-7).
- **The header (SHT-4)** reads the exam record already kept (`certified_rank`, `certified_day`, `exams`): the rank, the exam, its margin and the day, or *unexamined*.
- **Drills (PTY-8).** Each incident a drill reads for someone (who carried, who noticed the wrong map, who slept on watch, how the purse was split) becomes a remark on their sheet in Jory's words. A party page in the file keeps each drill's report under its fixed headings. Drills never write a number: a test checks that `tested_boxes` is untouched by any drill.
- **The Infirmary.** Page two's conditions block is the conditions on file, with Sister Thole's words and her bias as now (`low_spirits`).
- **Tests:** extend `test_exams.gd`, `test_examiner.gd` and `test_drills.gd`.
- **Done when:** Hal's D exam, not called, files his Heavy combat on the sheet with the exam's name; called in the bout, it files nothing; a Carry drill writes "carried the straw man alone for the last lap" on whoever did.

## 12. Pull request 6: the Magic Room on the sheet

**Covers:** MAG-1's Font and Circle, MAG-7, RPT-10 for magic, the Circle row of TRL-2, and the confirmed class of SHT-4 and SHT-6.

- **The Font** is read at once, as now. The first reading writes the family into the header (5.8): "caster, by the Font, day 31", or "martial". Each later reading rules out two classes, and the fourth names the class (C24). A spark in someone who has never cast is a remark in the magic block: the water stirred in someone who has never cast. The source is named only with the class. Consent and Nessa's refusal stay as built (MAG-3).
- **The Circle.** A ladder on `quest:arcane` (5.5), opening at 1. Each step is a cast while Mirabel breaks their concentration; the warm chalk is the strain. On a first reading, whether the chalk answers at all confirms the family (5.8), whatever the Arcane number: a Cleric with Arcane 0 is still a caster, and a martial scholar with some Arcane still leaves the chalk dead. A later reading rules out two classes, on the same count as the Font. The caster's class hint is written here (Sorcerer, Warlock, Wizard).
- **What the Circle catches:** a dread of `arcane`; talents `blood_magic` and `counter_ward`; wild magic; a latent spark.
- **Accidents, without dice (MAG-5).** An unrested failed push in the Circle is an accident: a scare, as a remark, while the wards hold; a burn when they have lapsed; and death when they have lapsed and the candidate was worn out. Mirabel warns of each in her advice. Accidents in weekly Magic Room training are not a test and keep their chance.
- **Reserve, control and wild magic** are remarks in her words, never numbers (RPT-10), from `_circle_scores()` as now.
- **Mirabel's biases touch words only.** `borrowed_power` keeps "borrowed; unreliable" and writes control one word harsher; `untutored_blood` writes a sorcerer up as "untutored, and dangerous with it" (no longer naming blood, which would name the class); `collegium` writes reserve one word kinder. RM-4's "stops warlocks early" is advice: "Stop. I don't like where that comes from." No bias changes which classes are ruled out.
- **The Lantern** writes what it finds into page two's conditions block. A bargain-mark she writes as a danger.
- **The staff sheet:** `docs/staff/mirabel_lune.md` rules 1 to 3 reworded as Q2 has it.
- **Save:** one new format step. `class_ruled_out` starts empty; whoever has sat the Font in an old save has had their first reading, and has their family.
- **Tests:** update `test_magic_room.gd` and `test_ui_magic_room.gd`; new `test_class_elimination.gd` (the second reading leaves four, the third two, the fourth names the class; the Font and the Circle share the count; the true class is never ruled out; the same order on every replay and after a reload, and a different one on another campaign seed; no bias changes which go; a refused Font counts for nothing); `STILL_HIDDEN` must be empty.
- **Done when:** Bram's first Font reading says caster while his file says Barbarian, and his fourth names him a Druid; Isaura's first says caster, her next three rule out the other casters two, two and one at a time, her filed Wizard among them, in the same order on every replay, and the fourth names her a Sorcerer whether she sat the Font or the Circle; Nessa refuses the Font, her first Circle confirms her a caster and files her true Arcane 2 with "borrowed; unreliable" beside it, and her fourth names her a Warlock; Linna's Circle pushed to her limit files Arcane 2.

## 13. Left for quest resolution

Revision 1 held a seventh pull request for −3 to 3 field skills. That is a planned feature of quest resolution and is built with it. These are built with `quest-resolution-requirements.md`, not here, and this plan leaves each ready:

- **Field skills from −3 to 3 (POL-3).** This plan leaves it a data change: `sheet.field_min` goes to −3, claims and hints already avoid numbers, and the ladder steps down to whatever the range allows.
- **MIS-1 and MIS-3:** half-speed growth for the misfiled. Their signs, as MIS-3 asks, are already here: the yard log, the test results against the Class column, and what the Font and the Circle say: the family first, the class by the fourth reading (5.8).
- **ATR-4's casting attribute** for Arcane is read from the true class, whether or not the Font has named it.
- **TRN-8 and INF-18's quest part.**

## 14. Decisions this plan takes

Each is a default for the build. David can change any of them.

1. **C1.** A box's id is its kind and name (`attr:`, `field:`, `quest:`); the sheet's order comes from the data.
2. **C2.** The modifier is (score − 10) ÷ 2 rounded toward zero, as ATR-2 has it, so the sheet shows what quests will use. 9 is 0, not −1.
3. **C3.** Rogues count as martial: no water answers to them.
4. **C4.** Field skills stay 0 to 3 (David, 6 December). The range is tuning, ready for quest resolution.
5. **C5.** No test, trial or reading draws a random number (David, 6 December).
6. **C6.** A retest opens one below the number on file, when that is above the default opening.
7. **C7.** Harm is fixed: an unrested failed push always harms; a rested one never does unless they are worn out. The harm list's first entry, or its second when worn out.
8. **C8.** A proctor playing a test out pushes, holds after each strained step and pushes again, so an unplayed test is exact unless the candidate stops it.
9. **C9.** A catch fires on a fixed rule: the proctor's skill meets its `need`, and its `ask` was asked. Proctor skill and fixtures decide which catches a proctor can make.
10. **C10.** The newest result replaces a box; the test history keeps the older ones.
11. **C11.** Clearing the top of a box's range files it exact.
12. **C12.** An exam part that names a box in `writes` and runs all its rounds files that box's true value; a called part files nothing. Only the bouts write, to start.
13. **C13.** The old band names become hearsay words: gossip, event wording and "Soften it" use them. Only the sheet and the proctor's report carry numbers.
14. **C14.** Draft 6's new catches are read from factors the sheets already hold, or are trait remarks. No new hidden factor is added (David, 6 December: squeamishness dropped).
15. **C15.** Every temperament trait has a test that reads it, written as a remark in one of three words (low under 35, middle, high 65 or more); never a number (RPT-10).
16. **C16.** A box tested under a condition goes stale when the condition heals; the conditions listed beside a box are only those the clerk knows.
17. **C17.** Each station scores one box. "Dogs and mule" is two stations; the Reading Trial's questions are two.
18. **C18.** A claim carries the level it implies; a test that files an exact score under it contradicts it, with a remark, the event `claim_tested` and the reaction `claim_contradicted`.
19. **C19.** Generated adventurers claim one to three of their best boxes; the ambitious or less than honest boast one a point above the truth.
20. **C20.** Facts gain `bears_on`; telling one writes a *claimed* note.
21. **C21.** Old readings become *reported* notes in words. No old band becomes a number.
22. **C22.** Trials raise no weakness warnings of their own; only their catches warn.
23. **C23.** Tests the clerk did not order fill the sheet as ordered ones do (WAT-7).
24. **C24.** The first reading at the Font or the Circle confirms the family; each later one, on a count the two share, rules out two classes of that family the person is not, and the fourth names the class (David, 6 December).
25. **C25.** Which classes go is fixed for each person by a hash of the campaign seed, their id and the class, never by a draw, so the first to go say nothing about the rest.
26. **C26.** The family a reading confirms is always the true class's; a latent spark is allowed only on a true caster.
27. **C27.** A rise the clerk hears of in a debrief marks every tested attribute and quest skill box *may have changed: grown since* (David, 6 December: Q3).
28. **C28.** Hugh does not pass the tidy on a narrow fail: RM-4's new Testing Room bias is left out and struck from the requirements, and his exam biases stay as built (David, 6 December: Q1).

## 15. Questions for David

David answered all four on 6 December.

1. **Q1. Exams. Answered: keep both.** Rank exams keep their chances and their biased margins, as RPT-3 and EXM-5 have them: a margin is a judgement in words. The boxes an exam writes (C12) are never biased. Hugh's new "passes the tidy on a narrow fail" (RM-4) is **not built** (David, 6 December): his exam biases stay the ones built, and his staff sheet does not gain it (C28).
2. **Q2. The staff sheets' wording. Answered: change the words.** PRs 2 and 6 reword the staff sheets so:
   - Hugh, rule 1: "**Charm is evidence of nothing.** Every report he writes on anyone with Deception 2 or more carries the words 'pleasant manner; unverified'."
   - Hugh, rule 2: "**Tidy answers.** Anyone with Discipline 75 or more is written up as 'sound' on the Paper, the Oral and the Reading Trial. Neat, ordered answers look like a good mind to him, and often are."
   - Hugh's Corvin beat: "Corvin sits a Charisma test and Hugh writes 'pleasant manner; unverified' beside a good number. Once Corvin's claims start matching the truth, Hugh either drops the words or does not."
   - Jory, rule 1: "**Casters are glass.** He tells you to stop a caster's body test at the first sign of strain. Run by him alone, the test goes to the limit like any other; the words stay in his report."
   - Mirabel, rules 1 to 3: "reads one band low (high)" becomes "is written one word harsher (kinder)", and untutored blood is written "untutored, and dangerous with it", without naming the source.
3. **Q3. Milestones. Answered: yes.** A rise the clerk hears of marks boxes *may have changed: grown since* (section 10, C27).
4. **Q4. Squeamishness in the cast. Answered: remove squeamishness.** It is not added at all (C14).

## 16. Requirements, and where each lands

| Requirements | State |
| --- | --- |
| CON-1 to CON-8 | Built; CON-1's new reading holds through C16 and C21 |
| CON-9 | PRs 2 and 3 (C14) |
| CON-10 | PR 1 (notes never hold a number), PR 2 (C13) |
| RM-1 to RM-3, RM-5, RM-8, RM-9 | Built |
| RM-4 | PR 0 (Mirabel); PRs 2 and 6 move biases into words, worded as Q2 has it; Hugh's new rule not built (Q1, C28) |
| RM-6, RM-7 | Built; PR 3 adds the pens to the yard |
| WAT-1 to WAT-3, WAT-5, WAT-6 | Built |
| WAT-4 | PR 1 (*watched* notes) |
| WAT-7 | PR 2 (C23) |
| RPT-1, RPT-2, RPT-4 to RPT-8 | PR 2 |
| RPT-3 | PR 2; tests' calling now unbiased (David, 6 December); exams keep theirs (Q1) |
| RPT-9 | PR 4, grown since included (C27) |
| RPT-10 | PRs 2, 3, 5, 6 (C15) |
| SHT-1 to SHT-5, SHT-8, SHT-9, SHT-11, SHT-12 | PR 1; SHT-4's confirmed class in PR 6 |
| SHT-5a | PR 1 |
| SHT-6 | PR 1; the family, then the class by elimination, in PR 6 (5.8, C24) |
| SHT-7 | PR 4 |
| SHT-10 | Waits for coworkers (rooms plan D9) |
| PLY-1, PLY-2, PLY-5 to PLY-7 | Built; taking part now buys questions (5.6) |
| PLY-3, PLY-4, PLY-8 | PR 2 (tests), PR 3 (trials) |
| ATT-1, ATT-5 | Built |
| ATT-2, ATT-3, ATT-4, ATT-6 | PR 2 |
| TRL-1 to TRL-5 | PR 3; the Circle in PR 6 |
| EXM-1 to EXM-4, EXM-6 to EXM-18, EXM-21 | Built |
| EXM-5 | PR 5 (C12); exam margins stay (Q1) |
| EXM-19, EXM-20 | Built but for the 3 December values: PR 0 |
| DNG-1 to DNG-6 | Built |
| PTY-1 to PTY-7 | Built |
| PTY-8 | PR 5 |
| MAG-1 to MAG-6 | Built; MAG-1's Font and Circle and MAG-5's accidents reworked in PR 6 |
| MAG-7 | PR 6; the casting attribute once the class is named |
| TRN-1 to TRN-7 | Built; TRN-4's pips and staleness in PR 4 |
| TRN-8 | Quest resolution |
| INF-1 to INF-14, INF-16, INF-17, INF-19 | Built |
| INF-15 | Built; its staleness in PR 4 |
| INF-18 | Built; its quest part with quest resolution |
| INF-20 | PR 3 |
| SOC-1, SOC-4, SOC-5 | Built |
| SOC-2, SOC-3, SOC-6 | PR 2 |
| ECO-1 | PR 3 adds the Infirmary's booking |
| ECO-2, ECO-3 | Built |
| ORD-1 | This plan's order replaces stages 4 and 5 for the rework |

## 17. Changes in revisions 2 and 3

David's answers of 6 December came in two sets. Where the second replaced the first, only the second stands.

### 17.1 First answers (revision 2)

| Answer | What changed | Where |
| --- | --- | --- |
| Field skills stay 0 to 3; −3 to 3 is a planned feature | Ranges are 0 to 3; revision 1's PR 7 removed; what is left for quest resolution listed | C4; 5.1; 13 |
| Confirm caster or martial, never the true class outright | The Font and the Circle confirm a family; class hints in the proctor's words replace every line that named a class. Revision 3 adds ruling out | 5.8; 9.3; 12 |
| No randomness in a test; ended early, file the highest value reached with a plus sign | The ladder, harm, catches, the play-out and the Circle's accidents are fixed rules; floors written "12+" | 5.5; 5.6; C5 to C9 |
| Text can be biased; what reaches the sheet cannot | No bias moves a number or ends a test; `glass` and "stops warlocks early" become advice | 8.4; 12 |
| Add squeamishness | Added as a new hidden factor. Removed again in revision 3 | None |
| Everything hidden possible to find | A route for every hidden thing, every talent and dread tag included, and a data check that keeps it so | 5.7; 8.6; 9.3 |
| The two documents are in the repository | PR 0 applies the 3 December decisions; Mirabel Lune throughout; the modifier follows ATR-2 | 6; C2; 13 |

### 17.2 Second answers (revision 3)

| Answer | What changed | Where |
| --- | --- | --- |
| Repeat uses of the Font and the Circle remove two classes the adventurer is not, until the player is told the true class | The first reading confirms the family; each later one, Font or Circle on one count, rules out two wrong classes in an order fixed for each person; the fourth names the class, which the clerk can then refile to | 5.8; 12; C24 to C26 |
| Get rid of squeamishness (and Q4) | Removed: no new hidden factor. The Ward Round keeps Medicine, `last_rites`, Empathy and the Cleric's hint | C14; 9.3 |
| Q1: keep both | Exams keep their chances and their biased margins | 11; 15 |
| Q1: don't build Hugh's rule | "Passes the tidy on a narrow fail" is not built; no questions remain | 15; C28 |
| Q2: change the words | The proposed staff wording is now the plan's | 8.7; 12; 15 |
| Q3: yes | A rise the clerk hears of marks attribute and quest skill boxes *grown since* | 10; C27 |
