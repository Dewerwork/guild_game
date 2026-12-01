# Step A Build Brief: Rooms Loose Ends

30 November 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns Step A of `next-build-plan.md` into work. It was written against the code at `5029832`, and names the functions to change. Where the plan left a detail open, or the code turned up something the plan missed, this brief decides it and lists the decision in section 9 as A1, A2 and so on, so David can overrule it. Where this brief and section 4 of the plan differ, this brief wins.

---

## 1. What Step A delivers

When it is done:

- People decide whether to go where the clerk sends them by how much they trust the clerk, not by their loyalty to the guild.
- Being assessed, treated, signed fit against advice, getting worse, being hurt in an exam and dying in town are all events. People remember them, the clerk's file records them in words, and they can come up when you talk.
- A death in the Infirmary or in an exam is grieved like a death on a quest. Today it is not: a widow stays married to the dead, and promises about the dead stay open (section 5.2).
- Hester Lune has a staff record, ready for the Magic Room in R3.

The screen code does not change. The only visible differences are new lines in files and talk, and different choices people make.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at `5029832` (pull request #12). 62 test scripts, 659 tests passing headless. Work on a new branch from it.
- **Read first:**
  - `docs/design/rooms-build-plan.md`, section 14 (events) and decisions D3, D21 and D27.
  - The README's rules for rooms stages 1 and 2, and "Writing a staff sheet".
  - In `sim/`: `requests.gd`, `event_log.gd`, `clerk_knowledge.gd`, `grief.gd`, `memory.gd`, `line_bank.gd` and `staff.gd`.
  - In `sim/simulation.gd`: `_write_event()`, `_worsen_conditions()`, `_worsen_one()`, `_die_in_town()`, `assess()` and `_assess()`, `treat()`, `sign_fit()`, `_refusal()`, `_exam_harm()`, and the end of an exam where `sat_exam` is written.
  - Tests: `tests/test_infirmary.gd`, `tests/test_exams.gd` and `tests/test_event_log.gd`.
- **Add to the repository:** commit `next-build-plan.md` and this brief to `docs/design/`.
- **Other work in flight:** none at the time of writing. Layout stage 1 does not touch `sim/` and can run alongside this. If it merges first, rebase onto it; the only shared file is the README.

## 3. House rules this work must keep

From the code and the README. Breaking any of them is a bug.

1. `sim/` is plain GDScript with no nodes, testable headless.
2. No new player actions are needed. If one seems to be, stop and ask David.
3. New randomness uses a generator of its own. This step should need none.
4. The screen reads only the view functions. Nothing hidden may reach a view.
5. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`.
6. New event types need all three: an entry in `EventLog.TYPES`, base appraisals in `data/memory/appraisal.json`, and an opener in `data/lines/generic.json`. Validation fails without them.
7. Clerk-only parts go in `EventLog.CLERK_PARTS`. Everyone else's parts need an appraisal.
8. Tests are GUT tests run headless. Read the totals; do not trust the exit code.
9. Keep the README current: the status table, "Project layout" and "Rules the brief left open".
10. Design documents use no em or en dashes.

---

## 4. Trust in place of loyalty

This retires rooms D3, which had loyalty stand in for trust until the bond existed. It exists now: `Adventurer.trust`, 0 to 100, starting at `bond.trust_start` (50) unless a sheet sets it.

### 4.1 Following a request

`sim/requests.gd`, `Requests.follows()`:

- Read `adventurer.trust` where it reads `adventurer.loyalty`.
- Rename `requests.loyalty_weight_percent` to `requests.trust_weight_percent` in both tuning files, keeping 50 (A1).
- Rewrite the class comment: trust in the clerk and discipline decide; loyalty to the guild does not.

The only callers are `assess()` and `treat()`. Nothing else in the rooms code reads loyalty as a stand-in for trust.

### 4.2 Reactions about the clerk's judgement

Change the defaults in `data/adventurers.json` under `default_reactions` (A2):

| Reaction | Today | After |
| --- | --- | --- |
| `overrule_failed` | loyalty -3, morale -6 | trust -3, morale -6 |
| `overrule_trusted` | loyalty 3, morale 2 | trust 3, morale 2 |
| `exam_called_against_wish` | loyalty -2, morale -4 | trust -2, morale -4 |

Leave `exam_passed`, `exam_failed`, `overrule_failed_party` and `friend_died_in_town` as they are. Cast sheets that override these reactions keep their own figures.

`tests/test_infirmary.gd` already sets its own reactions for the overrule cases (lines 230 to 266), so those tests need no change.

---

## 5. Infirmary and exam events

### 5.1 The events

Four new types, and two existing types written in new places.

| Event | Written in | People (part) | Facts | Size | Clerk knows |
| --- | --- | --- | --- | --- | --- |
| `condition_found` (new) | `_assess()`, `_refusal()`, `_worsen_conditions()` (5.3) | them `found`; clerk `had_them_seen` when it came from an assessment | `condition`, `condition_id`, `severity`, `where`, `hiding`, `by` | 1 at severity 1 or 2, 2 at 3, 3 at 4 | Yes |
| `treated` (new) | `treat()`, once the treatment is accepted and paid | them `treated`; clerk `had_them_treated` | `condition`, `words` (the treatment's name), `paid_by` (`guild` or `self`), `at_home` | 1 | Yes |
| `overruled_infirmary` (new) | `sign_fit()`, after the stamp | them `signed_fit`; clerk `signed_them_fit` | `words` (the known conditions, as the inquiry record lists them), `by: "margery_thole"` | 2 | Yes |
| `condition_worsened` (new) | `_worsen_conditions()` and `_worsen_one()`, after `Conditions.become()` or the reopening | them `worsened` | `condition` (what it became), `words` (what it was), `severity`, `where` (`untreated` or `trip`) | 2, or 3 when it becomes severity 4 | Only if the condition is known after the change |
| `died` (existing) | `_die_in_town()` | them `died`; others in a bed `saw`; everyone else in town `in_hall` | `where` (`infirmary`, `exam` or `town`), `condition` (the cause), `title` (the exam's name, in an exam) | 5 | Yes |
| `hurt` (existing) | The end of an exam, where `sat_exam` is written, when `run.worst_harm` is 1 or 2 | them `hurt` | `where: "exam"`, `condition` (`Hurt` or `Badly hurt`, as quests write it), `title` | 2, or 3 when badly hurt | Yes |

Notes on each:

- **`condition_found`** is written once per condition, the first time it becomes known, whatever made it known (A8).
  - `where` is `infirmary` for an assessment, `desk` for a refusal at dispatch (rooms D27), and `town` for a hidden condition that worsens past hiding.
  - `hiding` is true when the condition was hidden and they knew of it: they were caught out, not helped.
  - `by` is `margery_thole` for an assessment and "" otherwise. Staff are named in facts, not as people (A9).
  - Several conditions found in one assessment write one event each. A condition that was already known writes nothing.
- **`treated`** is written when a treatment begins, not when it ends (A7). Ordering it and going along with it is the moment worth remembering, and a cure finishes in several places in the code. A refusal, or being unable to pay, writes nothing. Those become `refused_room` in R3.
- **`overruled_infirmary`** stands beside the inquiry record entry `sign_fit()` already writes. It does not replace it.
- **`condition_worsened`** for a hidden condition is still remembered by the person, who feels it. Only the clerk does not know.
- **`died` in town** reuses the existing type, so the memory floors, hall comfort and openers already written for deaths apply (N3 in the plan). See 5.2 for the rest.
  - An exam has one candidate, so an exam death has no adventurer who saw it. The rest of the town has it `in_hall`.
  - Keep the `died_in_town` notice and the `friend_died_in_town` reaction as they are (A3).
- **`hurt` in an exam** is written once at the end of the run, not per lost round. `condition` uses the old names `Hurt` and `Badly hurt` so the existing appraisal split, and the `own_badly_hurt` memory floor, apply as they do for quests (A4). Harm 3 is a death and writes `died` instead.

### 5.2 Grief for deaths in town

`Grief.on_deaths()` is called only at a debrief and when a party is marked dead. A death in the Infirmary or in an exam never calls it. So today, nobody grieves a death in town, a spouse or partner is never widowed (`Romance.widowed()`), and promises about the dead never end (`_end_promises_about()`).

In `_die_in_town()`, after writing the `died` event, call `Grief.on_deaths(self, [adventurer.id])`. That is the same order as the debrief.

### 5.3 Where each write goes

| Function | Change |
| --- | --- |
| `_assess()` | At `_reveal(cond)`, if the condition was not known before, write `condition_found` with `where: "infirmary"`. Read `known` before `_reveal()` changes it |
| `_refusal()` | In the D27 branch, for each barring condition it marks known that was not known before, write `condition_found` with `where: "desk"`. `_refusal()` is only called from `dispatch()` today. If L5 later calls it from `offer()`, the write moves with it. It must never run from a view or a preview |
| `_worsen_conditions()` | After `Conditions.become()`, write `condition_worsened` with `clerk_knows` set to whether the condition is known now. When it worsens past hiding and is revealed, also write `condition_found` with `where: "town"`, after the worsening |
| `_worsen_one()` | After the change, write `condition_worsened` with `where: "trip"`. The condition was known already |
| `treat()` | After `_pay()` and before `_log()`, write `treated` |
| `sign_fit()` | After the inquiry record entry, write `overruled_infirmary` |
| `_die_in_town()` | After `_reveal(cause)` and the notice, write `died`, then call `Grief.on_deaths()`. Take the bed's other occupants from `beds` as `saw`, and `_in_hall()` for the rest |
| End of an exam | After `sat_exam`, if the candidate is alive and `run.worst_harm` is 1 or 2, write `hurt` |

### 5.4 What the clerk is told, and how

**How the clerk learned it** (A6). `ClerkKnowledge.add_event()` marks an event "report" when its type is in `REPORTED`, which includes `died` and `hurt`. That is right for a quest, where the clerk hears it at the debrief. It is wrong for a death in a bed or an injury in an exam, which happen in the guild.

- Change the rule to "report" only when the type is in `REPORTED` and the event has a quest. Otherwise it is "saw".
- Every event in `REPORTED` today is written with a quest, so nothing that exists changes.

**File wording** (A5). `ClerkKnowledge.describe()` takes one template per type from `generic.json`'s `file` section. `died` reads `{people} died on "{quest}".`, which would print "died on "a job"" for a death in a bed.

- Make `describe()` look first for a template named `<type>_<where>` when the event has a `where` fact, then fall back to `<type>`.
- Add the template keys to `MAIN_PART` in `clerk_knowledge.gd` for the new types: `found`, `treated`, `signed_fit` and `worsened`.

New `file` templates, as drafts:

| Key | Template |
| --- | --- |
| `condition_found` | `{people} could not hide {condition} any longer.` |
| `condition_found_infirmary` | `Sister Thole found {condition} on {people}.` |
| `condition_found_desk` | `{people} owned up to {condition} at the desk.` |
| `treated` | `{people} was given {words} for {condition}.` |
| `overruled_infirmary` | `You signed {people} fit over Sister Thole's advice, with {words}.` |
| `condition_worsened` | `{people}'s {words} got worse: {condition}.` |
| `died_infirmary` | `{people} died in the infirmary, of {condition}.` |
| `died_town` | `{people} died in town, of {condition}.` |
| `died_exam` | `{people} died sitting {title}.` |
| `hurt_exam` | `{people} came out of {title} {condition}.` |

`condition_found` with `where: "town"` uses the plain template, so no `condition_found_town` is needed.

### 5.5 Remembering and talking about them

**Event types.** Add to `EventLog.TYPES`:

```gdscript
"condition_found": ["found", "had_them_seen"],
"treated": ["treated", "had_them_treated"],
"overruled_infirmary": ["signed_fit", "signed_them_fit"],
"condition_worsened": ["worsened"],
```

Add `had_them_seen`, `had_them_treated` and `signed_them_fit` to `CLERK_PARTS`.

**Base appraisals** in `data/memory/appraisal.json`, as drafts. A split by a fact needs a default; boolean facts read as `"true"` and `"false"`.

| Type and part | Appraisal |
| --- | --- |
| `condition_found` / `found` | By `hiding`: `true` valence -20, strength 40 (caught out); `false` valence 10, strength 25 (someone noticed); default valence 0, strength 25 |
| `treated` / `treated` | By `paid_by`: `guild` valence 20, strength 30; `self` valence -5, strength 30; default valence 5, strength 30 |
| `overruled_infirmary` / `signed_fit` | Valence 15, strength 35 |
| `condition_worsened` / `worsened` | Valence -35, strength 50 |

Temperament and tastes colour these as they colour every appraisal. No new temperament rules are needed.

**A line condition for where it happened.** Two existing quest lines assume a quest:

- `generic.opener.hurt_hurt.1`: "I came back from "{quest}" {condition}..."
- `generic.opener.hurt_saw.1`

Add a `where` condition to `sim/line_bank.gd`. It matches the event's `where` fact, and an event with a quest and no `where` counts as `quest`. Then:

- Add `{"where": "quest"}` to those two lines, so they never fill an exam injury.
- If a test pins which line wins for a quest injury, check that it still does. The extra condition raises their specificity.

**Openers** in `data/lines/generic.json`, kind `opener`, marked `"draft": true`. One per type and part at least. Draft the text in the speaker's own words, as these do:

| When | Draft text |
| --- | --- |
| `condition_found`, `found` | "Sister Thole found it. I'd hoped she wouldn't." |
| `condition_found`, `found`, `where: desk` | "I should have told you before you had me at the counter." |
| `treated`, `treated` | "A bed and broth. I'd forgotten what sleep was." |
| `overruled_infirmary`, `signed_fit` | "You signed me out over her. I'll not forget that." |
| `condition_worsened`, `worsened` | "It's worse. I feel it when I stand." |
| `hurt`, `hurt`, `where: exam` | "{title}. I'm still feeling it." |
| `died`, `saw`, `where: infirmary` | "I was in the next bed. I heard it." |

The existing `died` openers ("I keep thinking about {person}. I was there when it happened.") already read well for a death in town.

---

## 6. Hester Lune's staff record

New `data/staff/hester_lune.json`, from her tab in the Guild Staff doc (Claude Docs doc `e2b124e8-4639-4201-aec8-ad0b9b5f4d28`). The draft below follows the shape of the other four records. Check it against the tab if you can reach it; if not, use it as it stands.

```json
{
  "id": "hester_lune",
  "name": "Magister Hester Lune",
  "short_name": "Magister Lune",
  "signs_as": "H. Lune",
  "people": "Gnome",
  "age": 168,
  "post": "Warden",
  "room": "magic",
  "start": {"loyalty": 75, "morale": 55, "trust": 50, "liking": 40},
  "proctor_skills": {
    "font": 3,
    "circle": 3,
    "lantern": 3,
    "lantern_bargain": 2,
    "appraisal": 3,
    "wards": 3,
    "training_wizard": 3,
    "training_other": 1
  },
  "bias": [],
  "voice": {
    "greeting": ["Clerk. The wards are holding. You may come in. Shoes."],
    "report": ["Reading, as performed. My conclusions are in the margin, where conclusions belong."],
    "push": ["Again. Slower. I want to see where it comes from."],
    "stop": ["Enough. The circle is warming."],
    "overruled": ["As you wish. Stand outside the chalk."],
    "death": ["The wards did not fail. I did."],
    "goodbye": ["Mind the line on your way out. Do not step on it."],
    "signature": ["H. Lune, Warden. Read, not guessed."],
    "borrowed_power": ["Borrowed power always sends a bill."]
  },
  "moves": {
    "wards_paid_in_full": {"loyalty": 5, "morale": 3, "trust": 4},
    "wards_lapsed": {"morale": -8, "trust": -3},
    "magic_room_accident": {"morale": -10},
    "caster_improved": {"morale": 3},
    "warlock_training_ordered": {"morale": -2, "trust": -2},
    "isaura_filed_sorcerer": {"morale": -3, "trust": 2},
    "linna_passed_exam": {"morale": 2},
    "curse_lifted_in_time": {"morale": 3},
    "note_kept": {"trust": 4},
    "isaura_told_of_note": {"loyalty": -5, "morale": -10, "trust": -10}
  }
}
```

Notes:

- **`bias` is empty** (A10). `Staff.validate()` refuses any rule not in `Bias.RULES`. Her four rules (`borrowed_power`, `untutored_blood`, `collegium`, `folk_working`) come with R7, and the record gains them then.
- **Her moves are inert** until R7 and R8 fire them. Nothing calls `move()` with these keys yet.
- **Her regard for the cast and staff,** her history and her arc wait for R8, as for the other four.
- If nothing reads a staff record whose room nobody visits, say so in the pull request. She should load, validate and show in F3's staff list if the other four do.

## 7. Last words (optional)

No cast sheet has `last_words`, so the `died_in_town` notice falls back to the default voice's line. `GameData` already validates the field as a list of lines.

- Draft one or two lines for each of the twelve, from `docs/cast/*.md`, in their voice.
- Mark them `"draft": true`, as rooms D21 says, so `GameData.warnings()` lists them for David.
- Skip this if time is short. Nothing depends on it.

---

## 8. Tests and tools

**New `tests/test_infirmary_events.gd`:**

1. An assessment that finds a hidden condition writes one `condition_found`, with both parts, `where: "infirmary"`, `hiding` right, the size for its severity, and the clerk knowing. A second assessment writes nothing new.
2. Dispatch with an unknown barring condition writes `condition_found` with `where: "desk"` and no clerk part. The refusal is otherwise as before.
3. A hidden condition that worsens past hiding writes `condition_worsened`, then `condition_found` with `where: "town"`.
4. A known condition that worsens writes `condition_worsened` that the clerk knows. A hidden one that worsens and stays hidden writes one the clerk does not know, but the person remembers.
5. A treatment writes `treated`, with `paid_by` for the guild and for themselves. A refused treatment and an unaffordable one write nothing.
6. Signing fit writes `overruled_infirmary`, and the inquiry record entry is still there.
7. A death in a bed writes `died` with `where: "infirmary"`, others in beds as `saw` and the rest in town as `in_hall`. The clerk's knowledge entry says "saw", not "report".
8. A death in a bed starts grief for a close friend, widows a spouse and ends promises about them.
9. A death in an exam writes `died` with `where: "exam"`. An injury in an exam writes one `hurt` with `where: "exam"` and `Badly hurt` for harm 2.
10. Every new event's file line has no blank left unfilled and never says "a job".
11. Replaying the actions writes the same events with the same ids.
12. Someone treated, talked to the next day, can be offered the new opener. Ask the line bank directly if driving a whole conversation is awkward.

**Requests.** In `tests/test_infirmary.gd`, or a new `tests/test_requests.gd`:

- Trust moves the chance by the weight; loyalty no longer moves it.
- `follow_min` still holds at trust 0.
- The same person, room, purpose and day get the same answer.

**Staff.** In `tests/test_staff_data.gd`, new if it does not exist:

- All five records load and validate.
- Hester's room is `magic`.
- Every record has every voice key `Staff.VOICE_KEYS` needs.

**Existing tests.** `tests/test_event_log.gd` and `tests/test_data.gd` may walk every type in `TYPES` and require an appraisal and an opener for each; they should pass once 5.5 is done. No existing test may be dropped.

**`tools/play_month.gd`:** report how many of each new event a campaign wrote, and how many deaths in town were grieved.

---

## 9. Decisions this brief takes

Each is a default for the build. David can change any of them.

1. **A1. Trust replaces loyalty in room requests,** at the same weight, 50 percent. This retires rooms D3.
2. **A2. The three reactions about the clerk's judgement move trust,** by the amount they moved loyalty. Passing an exam still moves loyalty, since that pride is in the guild.
3. **A3. A death in town keeps its notice and the `friend_died_in_town` reaction,** and now also writes `died` and starts grief. If play shows friends taking a death in town clearly harder than one on a quest, drop the reaction and let the memory carry it.
4. **A4. An injury in an exam writes the existing `hurt` event** with `where: "exam"`, using the quest's condition names, once per run.
5. **A5. File wording looks for `<type>_<where>` first** when the event has a `where` fact.
6. **A6. The clerk learns an event "by report" only when it came from a quest.** Anything that happened in the guild, the clerk saw.
7. **A7. `treated` is written when a treatment begins,** not when it ends.
8. **A8. `condition_found` is written once per condition,** the first time it becomes known.
9. **A9. Staff are named in an event's facts, not as its people,** until staff join the social simulation.
10. **A10. Hester's record has no bias rules until R7,** since validation refuses rules that do not exist.
11. **A11. All new openers, appraisals and file templates are drafts** for David's review, marked `"draft": true` where the format allows.

## 10. Suggested pull requests

1. **Trust:** `Requests.follows()`, the tuning key, the three reactions, the request tests, and the README's D3 line.
2. **Events and grief:** the four event types, the two new uses of `died` and `hurt`, the grief call, the knowledge rule, the file wording, the line condition, the drafts, the new test script, and `play_month`.
3. **Staff and cast data:** Hester's record and test, last words if done, the README, and the two documents in `docs/design/`.

## 11. Done when

- Every test passes headless: the 659 there today, with none dropped, and the new ones.
- A random six-month campaign runs without errors. Its figures will move, because memories of the new events pull morale, grief now follows deaths in town, and requests now read trust. Note in the pull request which figures moved and roughly by how much.
- Played by hand:
  - Have someone treated who did not want to be, and talk to them the next day. They bring it up.
  - Let someone die in a bed while a friend is in town. The friend grieves, and refuses work in their own words for the days the grief lasts.
  - Hester Lune shows in F3's staff list.

## 12. Noticed on the way, for later

None of these block Step A.

- **A client shares Hester's name.** `data/quests.json` has a client called Hester Pike, keeper of the Pike orchard. She shares a first name with Hester Lune and a surname with Dunmore Pike. Rename her when David answers the Odo question, which is the same kind of clash.
- **The wards run out in month 5 or month 6.** The Guild Staff doc says Hester's money runs out around month 6. The rooms plan's R7 tuning (`wards.hester_purse` 200) has it run out around month 5. Settle it in R7.
