# Dispatch Puzzle Build Brief: K0 to K10

12 December 2026; draft 3, 15 December. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns `docs/design/dispatch-puzzle-redesign.md` (draft 3, "the redesign") into work, stage by stage, K0 to K10. It was written against the code at `5c93218` (pull request #106), where 2,870 tests in 243 scripts pass headless (the feature status of 12 December). The session that starts K0 must check the code first and list every difference it finds in the pull request, as the quest resolution brief did in its section 4.

**Draft 2** settles six problems found by checking draft 1 against that code:

1. The redesign is now in the repository, and every path in this brief names a file that exists (section 2).
2. K0 no longer changes `Adventurer.skills`. The old tag ratings stay for the old fit and the new levels are a new field, so K0 really leaves play unchanged (4.3, section 5).
3. Every sheet gets skill levels: written sheets by hand, any other by a rule in `GameData._complete_sheet` (4.3, K-17).
4. The default puzzle is built from the loaded `Quest`, not written into files: the 48 quests and The Drive's slips are different shapes, and The Drive's files are written whole by `tools/convert_drive.gd` (6.4).
5. Skills and tags share one level scale, 0 to 6, tied to rank, so a B line can be covered before items exist (K-1).
6. The switches and new tuning sections are in one table (4.5), and the house rules name the test runner and `tests/modules.json` (section 3).

**Draft 3** (15 December) brings K5 in line with `bestiary-requirements.md` (draft 2) and `perils-book-requirements.md` (draft 1), both of which belong in `docs/design/` beside this brief, and adds stage K10, alchemy, from redesign section 20. It is laid over the brief as built: the "As built" notes of K0 to K7 and decisions K-18 to K-27 stand, and draft 3's own decisions are K-28 to K-31.

Where the redesign leaves a detail open, this brief decides it and lists the decision in section 17 (K-1 onward), so David can overrule it before or during the build. Section numbers such as "redesign 8.1" point at the redesign.

---

## 1. What this delivers

When every pull request here is merged:

- **Dispatch is a matching puzzle.** A slip lists tags with a level, a counting rule and a stake. The dispatch form shows, line by line, whether the party covers each tag, and a gauge of levels short. Full cover succeeds. Each short tag rolls on its own, and what it costs is printed beside it.
- **Skills replace ratings.** Twenty-four skills, three per tag, granted by class and learnable in the rooms. A sheet's skill is proven, claimed or blank, and the gauge says which.
- **Items grant or improve one skill**, assigned to the party as a whole, one per member. Magic items come home unidentified and are read at the desk with reagents, stress and a durability bar, in a Phasmophobia-shaped mini game. Four curses, hidden until the reading is finished.
- **The debrief is a story**, one beat per tag in order, naming who covered it and what went wrong.
- **Clients give facts, not tags.** Later slips have a missing line the player fills from two books at the desk, the bestiary and the book of perils, and the map. The books fill in as quests are done.
- **The day is three segments.** Dispatching, reading and custom quests spend one. Everything else is free.
- **Infirmary and rooms run themselves.** Training is one choice. The Magic Room trains casters.
- **Alchemy at the desk** turns materials into reagents and healing items by aspect and form.
- **"Something on their mind" fires only from events, at most once a day, and always ends in a choice.**

The clerk still never sees a roll. Every shortfall chance is implied by the gauge and the stake, never printed as a percentage.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at `5c93218` or later. One branch per pull request.
- **Read first:** the redesign; `docs/design/quest-resolution-build-brief.md` sections 3 and 5 (house rules, `Resolver`, the context and result shapes, `Gear`); `docs/design/quest-resolution-build-decisions.md` section 4; `docs/design/character-sheet-build-plan.md` (its PRs 1 to 6 are partly superseded, section 16 here); `docs/design/onboarding-build-brief.md` sections 5.3 and 6.5, the candle plan and the candle guard as built (the tutorial week's own design, `onboarding-tutorial-week.md`, is still only in the claude.ai project); `docs/design/dialog-direction-2026-12-04.md` section 3.1 and the D2 code; `CLAUDE.md` on running the tests; the README's house rules, "Writing a test" and "The golden master".
- **In the code:** `sim/resolver.gd`, `sim/layer_fit.gd`, `sim/fit.gd` (`skill_of`), `sim/gear.gd`, `sim/pooling.gd`, `sim/hazards.gd`, `sim/field_skills.gd`, `sim/adventurer.gd` (`skills`, `skill()`, `is_misfiled()`, `from_def`), `sim/game_data.gd` (`_complete_sheet`, `validate`), `sim/quest.gd` (`from_def`, and `from_slip`, which turns a plot slip's `truth` into a `Quest`), `sim/plot_content.gd` (the slip's `truth` shape), `sim/calendar.gd` (`slots_left`, `spend`, `slot()`), `sim/simulation.gd` (`dispatch`, `_stamp`, `end_day`, `debrief`, `send_to_room`, `appraise`), `sim/loot.gd`, `sim/debrief.gd`, `sim/requests.gd`, `sim/conditions.gd`, `sim/growth.gd`, `sim/on_mind.gd` (D2's "on their mind"), `sim/onboarding.gd`, `tools/balance.gd`, `tools/convert_drive.gd`.
- **In `data/`:** `tuning.json`, `classes.json`, `field_skills.json`, `items.json`, `quests/`, `plots/the_drive/` (written by `tools/convert_drive.gd` from `tools/the_drive/sidecar.json` and the drafts; never edit it by hand), `cast/`, `adventurers.json` (the starting six), `staff/` (Hugh Tallis's `returning` sheet), `onboarding/`, `conditions.json`, `traders.json`. There is no bestiary yet (the only field notes record is `data/turns/isaura_vell.field_notes.json`), so K5 adds one.
- **In `tests/`:** `fixtures/tuning_brief.json` (the tests' tuning, where every switch starts off), `fixtures/resolver_cases.json`, `fixtures/golden_campaigns.json`, `modules.json`, `test_resolution_hidden.gd`.
- **Other work in flight.** The character sheet PRs 1 to 6 and staging ST1 to ST6 are briefed, not built. K0 and K6 take over the sheet plan's skill columns and tests (section 16). Staging's per-slot work (its stage 4) assumes eight slots; K7 changes that to three and the staging brief must be re-read against it before it is built.

## 3. House rules this work must keep

All of quest resolution brief section 3, and:

1. **Switches.** Every stage that changes play sits behind a tuning key (4.5). The tests' fixture, `tests/fixtures/tuning_brief.json`, keeps each off until its stage's tests turn it on; `data/tuning.json` turns it on in the stage's pull request. With all switches off the game plays as at `5c93218`.
2. **Golden masters move on purpose**, recorded again in the pull request that turns a switch on, with the reason in the pull request.
3. **No content id in code.** Skills, aspects, runes, reagents, curses, stakes and stock debrief lines are data.
4. **The screen reads views only.** No view holds a true skill level the clerk has not proven, a roll, a shortfall chance, an item's unread runes, or a quest's true tags before the debrief. Extend `tests/test_resolution_hidden.gd` at every stage.
5. **New simulation work goes in new files.** `Simulation` gains thin calls.
6. **Everything is saved**, with a `SaveFile.steps()` entry per changed shape.
7. **Draft content.** Every new line and record is `"draft": true` until David reviews it.
8. House voice, no em or en dashes, `anthropic-skills:wording` on every user-visible line.
9. **The test runner** (`CLAUDE.md`). Every new source file and test script gets a place in `tests/modules.json` (4.1 names the module), and every new tuning section goes in the `tuning` list of each module whose tests read it (4.5); `tests/test_modules.gd` fails until it does. The check for a pull request is `godot --headless -s tools/run_tests.gd --path . -- --slow`, read to the summary at the end (`FAILED`, `DID NOT RUN`, `PROBLEM`), not just the exit code. K1 and K7 restructure the simulation, and the cleanup pull request ends the plan, so those three run everything: `-- --all --slow`. Where this brief says every test passes, it means this check.

## 4. Shared pieces

### 4.1 New files

| File | Class | Built in | Module | Holds |
| --- | --- | --- | --- | --- |
| `sim/skills.gd` | `Skills` | K0 | quests | The skill table: skill to tag, aspect pair, class grants; a member's level in a skill; a member's best level for a tag; knowledge states; the levels given to a sheet nobody wrote them for (K-17) |
| `sim/puzzle.gd` | `Puzzle` | K1 | quests | A quest's slip lines: its own `puzzle` block, or the default built from the loaded quest (6.4) |
| `sim/cover.gd` | `Cover` | K1 | quests | A party's cover of a slip: per tag, the level reached under its counting rule, from members and items; levels short; unproven count; the gauge |
| `sim/shortfall.gd` | `Shortfall` | K1 | quests | Per-tag shortfall chance, the roll, and the stake's consequence |
| `sim/segments.gd` | | K7 | quests | What spends a segment (a table), read by `Simulation` |
| `sim/enchant.gd` | `Enchant` | K2 | quests | An item's enchantment: skill, grants, boost, mark; runes derived from it; the effect on cover; Tithe's mirror; Hunger's countdown |
| `sim/reading.gd` | `Reading` | K3 | quests | A reading in progress: runes shown by the glass, which are lit, the sheet's candidates, stress, the durability bar, calls |
| `sim/reagents.gd` | `Reagents` | K3 | quests | The tray: counts per aspect, alignment and opposition, costs |
| `sim/beats.gd` | `Beats` | K4 | quests | The debrief's beats from the resolver's per-tag result |
| `sim/facts_to_tags.gd` | `FactsToTags` | K5 | conversation | The bestiary, perils and map rules that turn a client's facts into tags and levels; the creature-plus-peril rule |
| `sim/books.gd` | `Books` | K5 | conversation | The two books: what each entry prints at the start, what the clerk has learned and from where, the indexes, tabs and bookmarks |
| `sim/alchemy.gd` | `Alchemy` | K10 | quests | Processes, stocks and recipes as constraints; the bench |
| `sim/minds.gd` | `Minds` | K9 | conversation | "On their mind": event-driven candidates, the one a day, the choice |

The module is the one in `tests/modules.json` that already holds the nearest file (`sim/calendar.gd`, `sim/resolver.gd`, `sim/loot.gd` and `sim/debrief.gd` are in quests; `sim/interview.gd` and `sim/on_mind.gd` in conversation). Each new file goes in its module's `sources` and each new test script in its `tests`. `sim/simulation.gd`, `sim/game_data.gd`, `sim/save_file.gd` and `sim/adventurer.gd` are hubs: a changed line there picks modules by keyword, and each new file's `class_name` counts as one.

### 4.2 The slip, as data

Quest records gain `puzzle`:

```json
"puzzle": {
  "tags": [
    {"tag": "beasts", "level": 3, "rule": "best", "stake": "job", "layer": "main"},
    {"tag": "wilderness", "level": 2, "rule": "everyone", "stake": "blood", "layer": "travel"},
    {"tag": "traps", "level": 2, "rule": "best", "stake": "reward", "layer": "main", "shown": "blank"}
  ],
  "party_min": 2, "party_max": 4
}
```

- `rule` is `best`, `sum` or `everyone`. `stake` is `time`, `reward`, `blood` or `job`. `layer` is `travel`, `main` or `return`, and orders the beats; return tags are drawn from the route as travel tags are (K1).
- `shown` is `full` (default), `level_hidden` (the tag with "?") or `blank` (a missing line). K5 reads it.
- The block sits in a quest record as `puzzle` and in a plot slip as `truth.puzzle`. A quest with neither is given one when it is loaded (6.4), so every quest plays from day one of K1. A default block is never written to a file; a hand-written one is marked draft.

### 4.3 The sheet, as data

`Adventurer.skills` (tag to rating, 0 to 3) does not change. While `resolution.puzzle` is off, the old fit reads it through `skill(tag)` and `Fit.skill_of`, and the golden masters depend on it. With the switch on nothing in play reads it, and the cleanup pull request removes it. Two new fields sit beside it:

- `skill_levels`: skill id to level, on K-1's scale. A sheet in `data/` carries it under the same name, because a sheet's `skills` key already holds the tag ratings (Bram Oxley's is `{"beasts": 2, "wilderness": 2, "heavy_combat": 1}`).
- `skill_knowledge`: the clerk's view per skill: `{"state": "proven" | "claimed", "level": int, "day": int, "by": "stone" | "bout" | "card" | "trial" | "claim"}`. A skill with no entry is blank. (Built in K0 as `skill_knowledge`, not `knowledge`: an adventurer already holds many kinds of knowledge, and `knowledge` alone says nothing of which.)

`Skills.best_for_tag(adventurer, tag)` reads `skill_levels`, and `Cover` uses it. `skill(tag)` stays as it is.

**Every sheet has levels.** The twelve and the starting six carry `skill_levels` written by hand (K0). Any other sheet gets them by rule when `Adventurer.from_def` builds it (`Skills.true_levels`), which every adventurer passes through, a loaded one included. Today that means Hugh Tallis's `returning` sheet; later, the generated adventurers the character sheet plan adds. The rule (K-17): the class's highest grant (the first listed, on a tie) at the true rank's level, every other grant one level below it, none below what the class grants and none above `skills.max_level`. (As built in K0. The draft's "one level per rank step, round the granted skills" put a C Fighter's two skills at 3 and 3, so their best sat a level under their rank.) `_complete_sheet` is unchanged: it is static and has only the classes' tags.

**What the clerk starts with** (K-3, K-18). Each skill a sheet claims, claimed on the day it comes to the desk; each skill its `skills_proven` names (skill to how the guild saw it: `card`, `bout`, `stone` or `trial`), proven at the true level on that day; the rest blank. What a sheet claims: its own `skills_claimed`, if its writer gave it one; otherwise, if it gives its true class and rank, its true levels; otherwise what the class it gives has at the rank it gives, by K-17. So Hal Dray, a Monk filed as a Fighter, claims a Fighter's Weapons and Shield work and the clerk's sheet shows nothing of his Tactics.

`GameData.validate()` (through `Skills.validate`) checks a sheet's `skill_levels`, `skills_claimed` and `skills_proven`: known skills, levels from 0 to `skills.max_level`, and a way of seeing that is not `claim`. A save from before K0 needs nothing done to it: a loaded adventurer is built from their sheet and the save laid over it, so a field the save lacks keeps the sheet's. Save format 17's step from 16 changes nothing and says so.

### 4.4 The item, as data

Items in `data/items.json` and loot records gain:

```json
"enchant": {"skill": "weapons", "grants": 1, "boost": 2,
            "mark": {"kind": "tithe"} | {"kind": "unlucky", "level": 2} | {"kind": "maker", "text": "..."} | null,
            "name": "..."}
```

Runes are derived from `enchant` by `Enchant.runes()` (two domain runes from the skill's aspect pair, one Boost per boost point, one Grant per grant, the mark's runes) and never stored. Per item instance: `condition` (durability left), `read` (which rune indices are lit), `hunger_left`.

### 4.5 Switches and tuning

Each switch is a boolean, false in `tests/fixtures/tuning_brief.json` until its stage's tests set it, and true in `data/tuning.json` from its stage's pull request. A new section's numbers go in both tuning files, and the section goes in the `tuning` list of each module in `tests/modules.json` whose tests read it.

| Stage | Switch | New tuning |
| --- | --- | --- |
| K0 | None: nothing in play reads the new fields until `resolution.puzzle` | `skills`: `max_level` 6, `rank_levels` (K-1's table; in K0 because K-17 reads it) |
| K1 | `resolution.puzzle` | `shortfall`: `percent_per_level` 8.33, `cap_percent` 25, `gap_levels` 3. `stake`: `time_days` 2, `reward_factor` 0.5, `gap_death_percent` 25 |
| K2 | `items.enchant` (new section `items`) | `items`: `unlucky` (the extra percent per level short and per gap, by curse level), `dawdle_days` 1. `money.temple_curse` 200 (K-13) |
| K3 | `items.reading` | `reading`: `segment` 3, `wrong_call` 3 (K-12), `stress`: `aligned` 1, `neutral` 0, `opposed` 2 |
| K4 | `debrief.beats` (new section `debrief`) | None |
| K5 | `interview.facts` | `interview.name_creature_until_day` 56 (K-15), `books.peril_stack_adds` 1, `books.pack_adds` 1, `books.many_adds` 2, `books.collegium_page` (K-30) |
| K6 | `sheet.knowledge` | `trials`: `fee` 10, `days` 1 (K-24). `slot_costs.read_stone` 1. The stones are data (`data/stones.json`), and so are the bout and the trials' rooms (`data/trials.json`) |
| K7 | `calendar.segments` | `calendar.slots_per_day` 3 in `data/tuning.json` (the fixture keeps 8); every `slot_costs` key but the three is 0 with the switch on |
| K8 | `rooms.automatic` | `cover.hurt_penalty` 1, `training.days_per_level` 5 (K-14), `money.temple_heal` 30 (K-33) |
| K9 | `dialog.minds` | `minds.wait_days` 3 |
| K10 | `items.alchemy` | None: processes and recipes are data |

## 5. Stage K0: skills, classes and the sheet

**Covers:** redesign 2.1, 4, 9, 15. **Simulation:** data and model, no change in play (the fit still reads the old tag ratings, 4.3). No switch.

- `data/skills.json`: 24 skills, each `{"id", "name", "tag", "aspects": ["fire", "body"], "draft": true}`, from redesign section 9. `data/aspects.json`: the seven, with `opposite`. `GameData.validate()`: every skill's tag is a known tag, every aspect pair is a cell of the grid, no two skills share a cell, every class's grants are known skills.
- `data/classes.json`: each class gains `grants: [{"skill", "level"}]` from redesign section 15. The old two-tag list stays for anything that still reads it until K1.
- **Cast sheets:** each of the twelve and the starting six gets `skill_levels` (4.3), proposed in one table in the pull request, marked draft. Each is drawn from the class grants, true rank, current tag ratings (the starting six have none, so they rate 1 in each class tag) and field skills (Lore to Ritual lore or Grave lore by character, Athletics to Climbing, and so on), on K-1's scale, so that a member's best skill sits near their true rank's level. Hunting and Falconry go where the history earns them (K-2).
- **Sheets nobody wrote levels for:** `GameData._complete_sheet` gives them by K-17's rule (4.3).
- **Knowledge** (4.3): on day 1 every cast skill is `claimed` at its sign-up level, except what the backstory says the guild has seen (K-3). A sheet given levels by rule starts with every skill claimed.
- **Learning out of class** (redesign 2.1): any skill can rise through training; time is the only cost. Built in K0 as the model only, `Skills.raise`, which nothing in play calls: a new focus for the yard would change which focus it picks and move the golden masters. The yard, Magic Room and the rest train a chosen skill from K8, which makes it one choice.
- **Tests:** `tests/test_skills.gd`: the grid has 24 skills in 24 cells and four spare; each tag has exactly three; every class grant is in its tags; every sheet in play has `skill_levels` and `skill_knowledge`; a sheet with no levels gets its class grants and rank steps; `best_for_tag` gives the best mapped skill; `skill(tag)` gives what it gave at `5c93218` for every sheet; skill levels and knowledge round-trip through save, and a save from before K0 loads with levels.
- **Left for K1:** a rank-up's `milestone_effects` still raise tag ratings (19 rises across ten of the cast, Bram Oxley's `{"D": {"skills": {"beasts": 3}}}` among them), and nothing raises a skill level at a rank-up. Under `resolution.puzzle` the tag ratings are not read, so K1 decides what a milestone gives in skills, and whether a rank-up raises the lead skill to the new rank's level.
- **Done when:** every existing test passes with the old ratings untouched; `tests/fixtures/resolver_cases.json` unchanged; both golden masters play every day as before (the per-day trace unchanged). As built, the final snapshot's `adventurers` part is recorded again in both, because it holds the two new fields: the README's "if only the snapshot's layout changed".

## 6. Stage K1: the puzzle resolver

**Covers:** redesign 2, 2.2, 3. **Simulation:** yes. Switch `resolution.puzzle`.

### 6.1 Cover

`Cover.of(slip, members, items, knowledge) -> Dictionary`, per tag:

- Each member's level for the tag is their best mapped skill, after items (K2; 0 before). A badly hurt member counts 0.
- `best`: the highest member level. `sum`: all members' levels added. `everyone`: the lowest member level.
- `short` = max(0, level required minus level reached). `gap` = true when no member (and no item) has any mapped skill at all; a gap counts as three short.
- `unproven` = true when the level reached rests on a claimed or blank skill. The gauge counts them.
- The gauge: `{"short": total levels short (gaps as 3), "unproven": count, "lines": [...]}`. The dispatch form reads only this.

### 6.2 Resolution

With the switch on, `Resolver.resolve` no longer builds a fit. For each tag in layer order:

1. If `short` is 0: the tag passes. Its beat is the covered line (K4).
2. Else chance = min(25, 8.33 × short) (`shortfall.cap_percent`, `shortfall.percent_per_level`), with a gap at 25, plus Unlucky (K2). Roll from the party's generator (`"%d|tag:%d:%s"`). Pass: the near-miss line. Fail: the stake's consequence (6.3).
3. **Unproven claims resolve at dispatch** from the truth: the real level is used in `short`, so a false claim is a real gap. The gauge the player saw stays on the dispatch record for the debrief ("you were told 3; it was 1").

The three layers stay as the order of tags and the moment harm lands; `LayerFit`, pooling, hazard discovery, push-on and return encounters are off with the switch on (K-6). Navigation (M3) still walks the route; its travel tags (Wilderness and the rest, by terrain) become travel-layer tags at a level from the route's danger rank (K-7), appended to the slip's own travel tags.

### 6.3 Stakes

| Stake | On a failed roll |
| --- | --- |
| Time | `+stake.time_days` (2) to the layer's days |
| Reward | Pay and loot × `stake.reward_factor` (0.5); any found item is lost |
| Blood | One member hurt, chosen by the layer's harm weights. If the tag was a gap, badly hurt, with `stake.gap_death_percent` (25) death. Shields, armour and healing items apply as today |
| Job | The quest fails from this layer: travel, turned back; main, retreat; return, the job stands but loot is lost |

Tiers: full cover is Clean success; a Reward or Time failure is Costly; a Job failure is Retreat; a Blood failure with a death is Disaster. Memories, relations and existing lines keep working from the tier (K-8).

### 6.4 The default puzzle

A quest with no hand-written block gets one when it is loaded: `Puzzle.of(quest, data)` builds it from the `Quest`, and it is never written to a file. Draft 1 had a tool write the blocks into the data files instead, which cannot work, for two reasons:

- **Two shapes.** The 48 quests in `data/quests/` carry `true_rank`, `visible_tags`, `hidden_hazards` and `party_size`. The Drive's 87 slips carry a `truth` with `rank`, `tags` (the hidden ones included), `hazards`, `return_tags`, `party_min` and `party_max`, and every one has an empty `truth.visible_tags`. Reading `visible_tags` would give every Drive job an empty puzzle (`w05_hares` has `tags: ["beasts"]`). `Quest.from_def` and `Quest.from_slip` already turn both into one shape, so the default is built from that.
- **The Drive's files are generated.** `tools/convert_drive.gd` writes every file in `data/plots/the_drive/` whole, from the drafts and `tools/the_drive/sidecar.json`, and its `--check` fails if any file would change. A second tool writing into them would be undone by the next run.

The default:

- **Lines:** each of the quest's `visible_tags` at the level of its true rank on K-1's scale (the slip asks at the client's estimate, K-19), rule `best`, stake `job` for the first and `blood` for the rest, layer main. Each of `hidden_hazards` as `shown: "blank"`, same level, stake `blood`, layer main. Each of `road_hazards` the same, in its own layer (travel or return). Travel tags otherwise come from the route (6.2, K-7).
- **Party limits** (K-4): a plot slip's `truth.party_min` and `party_max`, which `Quest.from_slip` reads from K1 on (today nothing reads them); otherwise `party.min_size` and `party.max_size` (1 and 4). A quest's `party_size` stays what the client suggests and the slip shows; it is not a limit.
- **A hand-written block wins:** `puzzle` in a quest record, or `truth.puzzle` in a plot slip. For The Drive, `tools/convert_drive.gd` writes `truth.puzzle` from the sidecar for the jobs David re-tags (K-5); `PlotContent.SHAPES` and `sim/plot_checks.gd` gain it, and `--check` still passes.
- The same quest gives the same block every time.

### 6.5 Screen

- **The slip and the dispatch form:** the tag lines, each with its level, rule word ("best", "all", "together"), stake word and cover state (a tick, "short 1", "nobody", with "?" where unproven). The gauge at the foot. No percentages.
- **Later.** The cover state and the gauge left the slip and the form with the quest slip brief's QS5 (`docs/design/quest-slip-build-brief.md`): a gauge at the desk, behind the job's slip, shows them, its words as hovers.
- **The character sheet** shows skills with their state: proven in ink, claimed in pencil, blank as an empty box.

### 6.6 Balance tool

`tools/balance.gd` gains `--rules puzzle` and reports, per party kind: completed, each stake failed, hurt, deaths, days; the fair party is built by covering every tag at its level, thin by leaving one short by one, weak by one gap. Targets: a fair party completes 100%; thin within 8 points of today's fair; weak deaths no more than today's weak.

### 6.7 Tests

`tests/test_cover.gd` (each rule, gaps, items placeholder, unproven), `tests/test_shortfall.gd` (the chance table, the cap, per-tag rolls, each stake's consequence, the claim resolved from truth), `tests/test_puzzle_defaults.gd` (a quest record and a plot slip each give the lines 6.4 lists, The Drive's party limits, a hand-written block wins, the same quest gives the same block, no file in `data/` changes), `tests/test_puzzle_switch.gd` (off: identical to today), golden fixtures recorded again.

### 6.8 As built

Where K1's code fills in what the text above leaves open, or departs from it:

- **Route lines** (6.2, K-7): the road out and the road home each add the road's own tags at its danger rank's level, rule `best`, stake `time` (`puzzle.route_stake`), shown `blank`, so the slip never lists them (`Puzzle.route_lines`). A quest with no road meets every line at the work.
- **Blank lines are not on the slip or the dispatch form** in K1, neither as a line nor in the gauge's short count. How the desk learns of a missing line is K5's.
- **The tiers** (6.3): a failed Blood line with nobody dead is Costly, like Time and Reward. Any death on the trip is Disaster (under the puzzle harm comes only from Blood lines, so a death is always one). A Job line failed on the way home on a retrieval is a Retreat with the retrieval undone (LAY-8), not a job that stands. A road layer's tier is `tiers_travel`'s, by the same rule (`puzzle.tier_road_*`). Every tier id is in tuning `puzzle`.
- **Costly pay:** a job done is paid and looted as a Clean success, times `stake.reward_factor` for each Reward line failed, loot rounded down, so one failed Reward line on a one-item job loses the item.
- **The roll's seed:** `"%d|tag:%d:%s:%d:%s"` (the game's seed, the party, the layer, the line's place in it, the tag), so two lines of one tag roll apart. The main roll is still drawn and unused, so the main generator moves as it always has.
- **The gauge** is `{"short", "unproven", "missing", "unknown"}` (`Cover.gauge`); the lines are beside it in the view (`PuzzleView.cover`), not in it. A line whose level the client did not give (`level_hidden`) shows "?", and how short anyone is of it is never shown.
- **Rank-ups** (left for K1 by K0): with the switch on, a rank-up raises the lead skill (the highest, the first in the table on a tie) to the new rank's level, and each tag the milestone names (its `skills`, and `when_filed`'s when the class matches) raises the member's best skill for that tag by one, or gives the tag's first skill at 1. The clerk's view is unchanged. The tag ratings still rise as before, for the old fit.
- **Off under the puzzle** (K-6): the fit, the roll, hazard discovery, pushing on, pooling, return trouble, road lore and herbs by the road. Kept: navigation, talents, armour and shield soak, medicine and the healing items, and the tutorial week's rails (a curated job with every line covered counts as a fair match; nobody dies).
- **The party's record** gains `puzzle`: what the clerk saw (`seen`, `gauge`) and every line as the truth covered and rolled it (`rolled`, in `test_resolution_hidden.gd`'s never shown). The save's layout changes, so the golden masters' `parties` digest moves.
- **Balance** (6.6): the roster's parties are built from the old tag ratings, so `--rules puzzle` plays parties made for the run (`tools/balance_puzzle.gd`): a member per place of the slip's party size, with nothing but skill levels. Fair covers every line, the road's included; thin holds the job's line one level short (a gap where that line asks 1); weak leaves a gap where the first Blood line the slip shows was, or the job's if none. "Within 8 points" is read both ways, as the old targets are. With the brief's values, at 200 runs: fair 100%, thin 84.6% against today's fair 77.2%, weak 3.4 deaths per 100 against today's weak 6.3 (`docs/balance/k1-puzzle.md`). No value was changed to meet them; thin sits 7.4 points over today, near the edge.
- **The golden masters**, recorded again with the switch on: the random player's three campaigns end day 56 with 18, 18 and 19 alive, against 14, 11 and 16; the year at scale ends day 336 with 87 alive and 1,519 in the purse, against 28 and 830. `Golden.old_save_settings` erases the switch, so the old save fixtures play on under their own rules.
- **No Triumph** comes of the puzzle: every line covered is a Clean success. Two things leaned on one. `test_beliefs.gd` also plays a campaign with the switch off, where someone still shades a debrief; and the tutorial's lesson on asking about a last job (`d3_overstate`) marks the line under Work, where it marked the sheet's first line, which was the overstater's own talk about a Triumph.
- **The slip asks at the client's estimate** (K-19, decided after K1). As first built, the default lines asked each tag at the true rank's level (6.4) and the slip listed them, so a posted slip gave the true rank away (`test_scramble.gd` listed `Quest.true_rank` as a known leak). Now a default line asks at the level of the client's estimate (`claimed_rank`), or of the true rank once a debrief has told the clerk it (`Puzzle.asked_rank`), and carries that as `asked` where it differs from its `level`. The party still meets `level`. The clerk's side reads the lines as asked (`Puzzle.as_asked`): the slip, the dispatch form's cover and gauge, and what the clerk saw at dispatch (`seen`). A job its client underrates looks covered at the counter and falls short on the job. A hand-written block asks at its own levels. The leak is gone from the list.
- **The debrief** tells the tier as it did; the lines as beats are K4's.

## 7. Stage K2: items that grant and improve

**Covers:** redesign 7, 10, 11. **Simulation:** yes. Switch `items.enchant`.

- `Enchant` (4.4). `Cover` applies the best item for each skill: grants to the members it helps most (those with the lowest level for that tag who lack the skill), then the boost to everyone with the skill. Items never stack.
- **One item per member, assigned to the party.** The dispatch form's kit page lists the party's items without a carrier. `Gear`'s per-layer bonus retires with the switch on; soak stays on shields and armour.
- **Curses** (redesign 11): Tithe through `Enchant.mirror()`; Unlucky adds to the shortfall chance (level 2: +1 per level short; level 3: +5 per level short and +5 per gap, under the cap) and cuts loot; Hunger counts down after each job; Dawdle adds days. An unread mark still applies.
- **The armoury:** a set price per item (`Enchant.value()`, by boost, grants and mark), no haggling; "keep for the armoury" or "let them sell it" at the debrief.
- **Content:** `data/items.json` gains about 20 enchanted items with names and one-line origins, marked draft, plus the plot items on the four spare cells; the loot generator draws from them by rank.
- **Tests:** `tests/test_enchant.gd` (grants to the right members, boost after grant, no stacking, each curse, mirror cases including Soul and spare cells, runes derived), `tests/test_armoury_price.gd`.

### 7.1 As built

Where K2's code fills in what the text above leaves open, or departs from it:

- **The switch needs the puzzle.** `Enchant.on` is `items.enchant` and `resolution.puzzle` together: the old fit never reads an enchantment. Off, a kit is empty to `Cover`, the armoury row and the debrief are as they were, and the temple lifts nothing.
- **The best item** is chosen line by line (`Cover.line_cover`): every way of using none or one of the kit's items for each of the tag's skills is counted, and the way kept is the one fewest levels short, then the highest level reached, then the one resting least on a claim, then the one using the fewest items. The line's `items` names them. A grant goes to members who lack the skill, those with the least for the tag first (the party's order on a tie), and is proven: the item gives it. The badly hurt are helped by nothing.
- **`Gear`'s per-layer bonus** was already gone under the puzzle with the fit (K-6); soak still comes from shields and armour. The old flat `bonus` and `helps` on an item are left for the switch-off game.
- **Tithe** applies whether or not the item is used on the line, before any item is: one level off as many members as it has Grant runes, those with the most of the mirrored skill first, then its boost off everyone. Several tithes all apply. On its own cell, or a spare one, it takes nothing, and the card says so.
- **Levelled curses** count at the highest level any item in the kit has, not added up. **Unlucky** also cuts the loot to `items.unlucky_loot_factor` (0.5, rounded down) at every level; its `per_gap` (level 3) changes nothing while a gap already rolls at the cap. **Dawdle** adds `items.dawdle_days` a level to each leg of the road, there and back, and to the day the desk expects them; a job with no road loses nothing to it. **Hunger** eats the boost, or a grant-only item's grants, by one after each job the item went on; at nothing it breaks and is gone, with a line in the day's log. An armoury item keeps `hunger_left` and, once the temple has been, `lifted`; old saves need no step.
- **The temple** lifts a curse for `money.temple_curse` (200) from the desk budget, from the armoury ledger, and takes none of the day (K-13). The rest of the enchantment stays. At that price it is out of reach in the random player's campaigns, whose desk seldom holds 100 copper: none of the three everyday golden campaigns lifts a curse, though cursed pieces lie in store for 30 and 9 days of two of them. Whether 200 is too high is for David.
- **The R7 carrier's curse** (a cursed relic laid a hidden curse on whoever carried it) is not laid with the switch on: a curse is the item's mark now.
- **The price** (`Enchant.value`): `items.price` base 20, 30 a Boost, 40 a Grant, 20 more for a maker's mark, and a curse takes it to half; then the wear, as the market's values are. The found items' `value` is that figure. At the debrief, with the switch on, there is no haggle: "Keep it for the armoury" buys the ticked pieces at the set price, and "Sell it yourselves, in town" lets them go, as declining did. The old ask, haggle and decline are kept for the switch off.
- **Cards show at once** in K2: the armoury ledger, the dispatch form's kit and the debrief's loot list show each piece's card, mark included ("Shield work. Grants 1. Cursed: Unlucky 2."). Reading the runes is K3's, which will hide what has not been read. The debrief does not yet tell a curse at work; that is K3's and K4's.
- **The kit page.** With the switch on, the dispatch form lists the armoury's lendable pieces once for the whole party, up to one a member, with each piece's card; the per-person pickers are not shown. A line the kit helps says so ("covered, with the rowan wand").
- **Content.** 24 found pieces, one for each skill, rank E to B, each in its tag's loot table and drawn only by a job of that rank or above, so an F job finds none; 4 plot pieces on the spare cells, in no table; and 13 of the traders' and old relics given an enchantment, since the market sells them. All draft, names and origins included.
- **Order.** K2 was built before K7 and K4, against section 18's order, as asked; nothing in it leans on either.
- **The golden masters**, recorded again with the switch on: the random player's three campaigns end day 56 with 15, 17 and 18 alive, against K1's 18, 18 and 19; the year at scale ends day 336 with 88 alive and 1,124 in the purse, against 87 and 1,519, and its desk budget at 178 copper below nothing, through spending that was never checked against it (a courier home, kit seen to, back pay), which K1's year happened not to need. `Golden.old_save_settings` erases the switch, so the old save fixtures play on under their own rules.

## 8. Stage K3: reading at the desk

**Covers:** redesign 8, 8.1 to 8.4, 16. **Simulation:** the reading model. **Screen:** the mini game. Switch `items.reading`.

- **Unidentified on arrival.** Any item with an `enchant` comes home `read: []`. Plain gear is not affected.
- **The glass:** `Reading.open(item)` returns N placeholders (N = runes minus the mark's), each a shape seeded from the item instance, in a fixed order that is not the rune order.
- **A test:** `Reading.test(slot, aspect)` spends one measure of that reagent and returns `lit`, `neutral` or `flare`, adding stress: `reading.stress.aligned` (1), `neutral` (0), `opposed` (2). Impact and mark runes light to any reagent once every domain rune is lit (K-9).
- **Durability:** `condition` starts at `reading.segment` (3) × rune count (the mark's runes included). Stress comes off it. When a segment boundary is crossed, the rune in the slot under test is destroyed: `Enchant` drops a boost, a grant, a domain rune (the skill becomes the single aspect's double, K-10) or the mark.
- **The hidden mark** lights only once every other rune is lit. The glass never counts it.
- **The call:** `Reading.call(skill, grants, boost, mark)`; wrong costs one segment of stress (`reading.wrong_call`); right fills the card.
- **The sheet:** `Reading.candidates()` lists what still fits: skills (by lit aspects), boost and grant counts, marks. The screen crosses off from it.
- **Arcane on the road:** after a job, members' Spellcraft, Warding or Ritual lore (the Arcane tag's skills, best level) light runes on carried unread items by the table in redesign 8.
- **Reagents:** `data/reagents.json`, seven, with `aspect`, `rarity`, `price`, `opposed` from redesign 16. Tradespeople sell common ones. Until K10, uncommon and rare ones come only from tradespeople too, at a price; from K10 the player makes them at the bench from materials.
- **Segment:** a reading spends one (K7; before K7 it is free).
- **Screen:** a paper on the desk top: the item, the glass, the tray of seven, the strip of rune slots, the durability bar, the sheet of candidates. One reading at a time.
- **Tests:** `tests/test_reading.gd` (placeholders carry no information, each reagent result, stress and segments, destroying the rune under test and what it does to the enchant, the mark hidden until last, the wrong call, Arcane on the road), `tests/test_reagents.gd`.
- **Done when:** played by hand, a four-rune Weapons +2 Grant 1 item is read in four tests; a cursed item's fifth rune appears only after the four; overworking a boost rune drops the boost.

### 8.1 As built

Built after K4. K7 was in, so a reading spends a segment from the start.

- **Who comes home unread.** A magical piece with an `enchant`: the found pieces, the plot pieces and the relics. The traders' enchanted goods are not magical, and the seller says what each does, so a bought piece is known (the brief's "any item with an `enchant`" would have hidden them). Nothing is unread with the switch off.
- **One action.** `read_item(uid, step, args)`, with steps `open`, `test` (a position on the strip and an aspect) and `call` (the guess), so the action log replays every step. `open` spends a segment (`slot_costs.read_item`, 0, with segments off) once a day for a piece, and a second piece opened that day puts the first away. `Reading.open`, `Reading.test` and `Reading.call` are its steps; `call` is `_call_card` in the code, since a static `call` would hide `Object.call`.
- **The arithmetic.** At 1 stress for a lit rune and 3 to a segment, every third light would burn the rune it lit, so a careful reading of a three-rune piece would destroy one. As built, the test that first lights a rune never burns it, though it still puts its stress on; burning is what working a lit rune again does. A careful reading burns nothing. A decision for David.
- **The wrong call** costs `reading.wrong_call` and burns nothing: no rune is under test.
- **Destroying a rune** writes `gone` on the armoury entry, and `Enchant.of_entry` reads what is left (`Enchant.present`): a Boost or Grant fewer, the other aspect's double for a domain rune (plain gear when that is a spare cell), a level off a mark and the last its curse. K2's Hunger is read the same way; its eaten runes count only while the curse is on, so lifting it still gives them back.
- **The sheet** is every card consistent with the lit runes, each slot's notes (the reagents that did nothing and those that flared) and the burnt slots. It never crosses off the truth.
- **The price.** An unread piece is priced as if every rune the glass shows beyond its two aspects were a Boost, then the wear, with no curse discount (`Reading.unread_price`). Once read, the armoury prices a piece by what it is now, so one Hunger has eaten into, or with runes burnt off, is worth less than its record. A decision for David.
- **Arcane on the road** reads only the unread pieces the party carried, not those at home. Its table and its tag are in `data/reagents.json` (`road`), not tuning.
- **Reagents.** Seven records with redesign 16's rarity and opposites. The hedge mage sells the four common ones and the enchanter Mind's and Body's, `stock` (3) of each a visit with the switch on; Soul's (grave wax) has no seller and is had from ectoplasm and river amber. Ten existing monster parts gained `reagent`. A test uses the cheapest measure in the stores, a part included. The stores start with ten measures. A reagent is never offered as kit. Names, prices, pictures and the stock are drafts.
- **Appraisal.** Section 13 retires it in K8. Until then Mirabel refuses only an unread piece, and appraises everything else as before. `appraise` moved out of `Simulation` into `Appraisal` (`sim/appraisal.gd`) to make room for `read_item`, and `simulation.gd`'s limit came down to 10272.
- **The screen.** A paper on the desk (`ui/desk/reading_paper.gd`), opened from the armoury ledger's "Read it under the glass": the piece, its condition as a bar of segments, the strip (unread runes as one of eight rough shapes, lit ones as their rune's own), the tray with the measures in store, the call's rows from the sheet (a row with one choice left is filled in), and what the last test did. It puts itself away when the piece is read or broken. A paper's note no longer squeezes its pages the first time it shows (`ui/paper/paper.gd`).
- **Done when.** `tests/test_reading.gd` lights the lockpicks' four runes (Locks and devices, Mind and Body, +2) with nothing burnt and shows their Tithe rune only after the four, and burns the falchion's lit Boost by working it past a segment; `tests/test_ui_reading.gd` reads and calls the falchion through the ledger and the paper.
- **The random player** reads now and then: on about a day in three with a segment to spare, up to five random tests, and a call when the sheet leaves one card, or on a coin. With reading on it keeps its reagents rather than sell them. Two of the three golden campaigns read.
- **The goldens.** Both were recorded again with the switch on: the campaigns end day 56 with 17, 16 and 17 alive, against 19, 16 and 17, and the year at scale ends day 336 with 87 alive and 1,353 in the purse, against 91 and 1,171. `Golden.old_save_settings` erases the switch.
- **Words.** The glass's words (`data/reports/glass.json`) are drafts for David, written without a sample approved first.

## 9. Stage K4: the debrief as beats

**Covers:** redesign 6. **Simulation:** words. Switch `debrief.beats`.

- `Beats.build(party)` writes one beat per tag in layer order from the resolver's per-tag result: covered (who, or which item), near miss, or the stake's failure. A death is said first, as the plot writing rules say.
- `data/reports/beats/<skill>.json`: for each of the 24 skills, a covered line, a failed line and a near-miss line, with `{name}`, `{item}`, `{tag}`; written in the house voice, draft. Hand-written quests may carry `beat_lines` per tag that take precedence.
- **The guild card:** after the debrief, every skill that covered a tag becomes `proven` at its true level, and a claim that failed becomes proven at its true level too.
- **The true tags** are shown on the slip after the debrief (K5 depends on it).
- **Tests:** `tests/test_beats.gd` (one beat per tag, order, who is named, custom lines win, proven after use, a death first).

### 9.1 As built

Built after K7, as section 18 orders them. K2, which section 18 puts after K4, was built before both, so the beats name the pieces that helped from the start.

- **Beats come from the rolled lines.** `Beats.build(party, quest, members, data, seed)`, not `Beats.build(party)`: the words need the quest's own lines, the members' names and the debrief's seed. A beat is a line said by the lead in its layer's part, after the road and before any treatment, so the Q9 parts and the beats are one account. `Cover` now records the skill each member was counted in (`skills`, beside `by`), which the beats and the card read; that changed every party's record, and the goldens were recorded again.
- **Near miss and failure.** A near miss is a line short that passed its roll; a failure adds a stake line from the shared words (`data/reports/debrief_beats.json`): days, the fee, blood by whether anyone in that layer came to harm, and the job by its layer. A gap, where nobody could try at all, is told by its tag in the shared words, since no skill's words fit. A line that asked for nothing, with nobody counted, has no beat.
- **Who is named.** Everyone counted, by first name, with the lead as "I", last. On an `everyone` line that came up short, only those below its level (all of them, when a piece or a curse made the difference).
- **`{item}`** is the first piece the line used, named in the beat that follows a covered line; the stock skill lines do not use it.
- **`beat_lines`** win for a line someone tried. A plot slip carries none yet: `PlotContent`'s slip shapes have no field for them, so plot slips use the stock lines until a plot stage adds one.
- **A death first** is the opening's shared line, moved: with beats, "We lost ..." comes before the ending and not after the parts (`told_in_beats`).
- **Honesty.** A lead who would lie still tells every beat, since the slip shows the true lines after the debrief either way (below). A beat of a hidden hazard at the work marks its part as having told it, so the clerk learns of the hazard as from an honest lead's part.
- **The guild card** runs as the debrief is stamped (`Simulation.debrief`, one line), for those who came home: each skill counted on a covered line becomes proven at its true level, by `card`; and so does each claim the clerk leaned on at dispatch (the record's `seen`, on someone's word alone) where the matching slip line came up short. A road's own lines are not slip lines, so they prove nothing as a claim. A skill already proven at its level keeps its day and source.
- **The true tags on the slip.** With the switch on, once a party has reached the work and debriefed it (`quest.debriefed`), the slip, the dispatch form's cover and the record of what the clerk saw at a later dispatch read every line at its true level, hidden ones included (`Beats.as_known`), under "As the party found it" (`data/reports/puzzle.json`, `found`). A party turned back on the road shows nothing new.
- **Content.** 72 stock lines, a covered, a near-miss and a failed line for each of the 24 skills, and the shared words; all are drafts for David, written without a sample approved first.
- **The goldens.** Both were recorded again with the switch on. Nothing in play moves: the campaigns end as they did, and only the words, the files and the parties' records differ.

## 10. Stage K5: facts, the two books and missing lines

**Covers:** redesign 5; `docs/design/bestiary-requirements.md` (draft 2) and `docs/design/perils-book-requirements.md` (draft 1), which this stage builds and which win over this section where they differ. **Simulation:** yes. **Screen:** two books. Switch `interview.facts`. Two pull requests: K5a (records, rules, filling in) and K5b (the books on screen).

### 10.1 Records (K5a)

- **Bestiary:** `data/bestiary/<id>.json` in the shape of bestiary 3.1, 88 entries from bestiary section 8 (53 common, 27 uncommon, 8 rare), with `data/bestiary/signs.json`. **Perils:** `data/perils/<id>.json` in the shape of perils 4.1, 30 entries from perils section 6, with `data/perils/signs.json`. All draft.
- `GameData.validate()`: every tag known, every level 0 to 6, every `lives_in` and `found_in` a kind the map has, every look-alike and sign id real, every part's aspect one of the seven, and every creature and peril named by a quest or Drive slip has an entry. The build lists every pair of entries sharing three or more signs (bestiary 7).
- **The Drive is always right about itself:** where a Drive job's tags disagree with its creature's entry, the entry is changed to fit the job (bestiary 7).
- **What the clerk knows:** `books_known[<book>][<id>] = {field: {"day", "source"}}` on the simulation, saved. A new copy prints each entry's `known_at_start` fields; everything else is blank until learned.

### 10.2 Rules (K5a)

`FactsToTags.lines(facts, books, map) -> Array`:

- A creature's `calls_for` (the *By force* or *By bargain* line by the client's want, or the quest's override) gives tags, levels, counting and stake. A peril's `calls_for` likewise.
- **Count:** *few* adds nothing, *pack* adds `books.pack_adds` (1), *many* adds `books.many_adds` (2), unless the entry is a swarm creature. **Runs:** *through* adds 1, *everywhere* adds 2.
- **Creature plus peril on one tag:** the higher level plus `books.peril_stack_adds` (1), capped at 6, as one line (perils 2).
- The place adds travel tags from the map (K1, K-7). A peril adds only the job's own Traps or Arcane.
- A quest's hand-written `puzzle` line overrides any of this; the slip shows the quest's value.
- **Before day 56** (`interview.name_creature_until_day`), ordinary jobs draw only common creatures and perils, and clients name them. Plot jobs are exempt. After it, clients give signs; the player matches them in the sign index. A rare creature after day 56 matches nothing, by design.

### 10.3 Facts in the interview (K5a)

- Plot clients' written interviews (P4) already carry facts. Ordinary clients' openers and answers gain `facts`: `{"creature": id | null, "signs": [...], "peril": id | null, "runs": "spot" | "through" | "everywhere", "place": id, "count": "one" | "few" | "pack" | "many"}`. The generator writes the opener from them. A client can be wrong (`facts.wrong_creature`), written per quest.
- **Missing lines and "?" levels:** a slip line with `shown: "blank"` shows an empty line; an uncommon entry whose level is not yet known shows "?". The player writes a tag and level from a short form with the book open beside it. The slip accepts what is written, the gauge counts it, and the debrief shows the true line.

### 10.4 Filling in (K5a)

After a debrief confirms the creature or peril, by bestiary 5 and 6 and perils 5: the debrief fills levels, counting, stake and two signs; the interview's folk names and count (or runs); a job done with every tag covered fills the look-alike and parts (or salvage); a part brought home fills its line. The Collegium sells a copied page (`books.collegium_page` by rarity, rare pages from a set clerk rank); a traders' part fills a part and a sign; a scouting custom quest fills signs, group and where, never levels; hall talk fills a folk name. A rare entry becomes uncommon after one debrief and complete after two. Nothing is written until the debrief confirms which it was.

### 10.5 The books on screen (K5b)

Two books at the desk beside the field notes, each a physical book: alphabetical pages with an empty plate at the top, book type for what was printed and the clerk's hand for what was learned (with day and source in small writing), letter tabs down the edge, an index of names and an index of signs (the book of perils also an index of places), every index line a link, two ribbon bookmarks per book, saved with the game. Same size, different bindings. The slip's form for a missing line opens the book beside it.

### 10.6 Tests

`tests/test_books.gd` (validation, known-at-start per rarity, each source fills exactly its fields, nothing written before the debrief confirms, rare to uncommon to complete), `tests/test_facts_to_tags.gd` (force and bargain lines, count and runs adds, creature plus peril, a quest override, travel from the map, the 56-day rule and plot exemption, a wrong name), `tests/test_missing_lines.gd` (the slip takes the player's line, "?" levels, the gauge uses it, the debrief shows the truth), `tests/test_book_views.gd` (no view shows a field the clerk has not learned).

### 10.7 As built, to draft 2

K5 was built and switched on to draft 2's version of this stage, before the two books were written down: a bestiary of 62 creatures in draft 2's record (`{"id", "name", "signs", "tags", "pack_adds"}`, signs as text), complete from day one, and no book of perils. Sections 10.1 to 10.6 rework it. Below, "the brief" means draft 2's section 10.

Built and tested with the switch off in the game while David approved a sample (decided at the start of K5); then the rest of the content was written and the switch went on, with both golden masters recorded again.

- **The bestiary drives the lines** (K-20, decided at K5). With facts, each of the creature's tags is a line at the bestiary's level, plus `pack_adds` for a pack or many (none for one or a few), capped at `skills.max_level`, in place of the rank's level. A creature's tag the quest lacks is added (staking `puzzle.other_stake`); a quest's tag that only the wrongly named creature has is dropped, so q014's rats leave no Beasts line. Other lines are K1's. `FactsToTags.with_facts` lays this over `Puzzle.default_lines`; a quest with facts may not also write its own `puzzle`.
- **Named or not, the creature's lines are blank** (K-21). The brief left open whether a named creature's lines are given. As built, the client gives facts and the clerk turns them into lines with the bestiary even when the creature is named, which is the redesign's "the player turns facts into tags"; naming only spares the clerk matching signs. A blank line given in full would leave the bestiary nothing to do before day 56.
- **Every blank line shows empty**, a hidden hazard's and a road hazard's too, with its rule and stake. The cover and the gauge count a written line as written; an unwritten one is not counted short, and the gauge says how many are not written. (Since K-61, only the facts' blank lines show empty: 10.10.)
- **Facts' fields.** `creature`, `count` and `signs` as the brief has them, and `described` (the opener after `interview.name_creature_until_day`), `wrong_creature`, `more` and `more_signs` (the answer to "What does it look like?") and `draft`. There is no `place`: the quest's own `region_place` stands. No generator writes openers yet: each quest's `client_text` and `described` are written by hand.
- **Map rules.** No `data/travel_rules.json`: the travel lines a road gives already come from `region.terrain_tags`, `region.tag_min_cells` and `skills.rank_levels` (K1, K-7), so the Bestiary page prints those, and a second table could only drift from them.
- **Look-alikes** are entries that share a sign. Where every sign a client gave fits another creature, the intake offers "What does it look like?" (`has_more_signs`, `more_signs`), and the answer goes on the form's notes. The checks want `more` and `more_signs` that rule the look-alikes out.
- **Writing a line** is the action `write_line(quest_id, index, tag, level)`, free and without a segment, while the slip is at the desk or on the board; tag `""` rubs it out. A quest saves its written lines as `lines_written` only when it has some (`Quest.save_extra`), so saves and the golden masters are unchanged. `Beats.found` holds with the facts on as with the beats, so the debrief's slip shows the true line.
- **Screen.** The dispatch form prints an empty line with a short form under it (the tags, then levels 1 to 6, rung like the kit). The tracking book's last page is the Bestiary.
- **Sample.** Nine entries (fox, giant rat, giant wasp, boar, ghoul, barrow wight, drowned spirit, basilisk, cockatrice; two look-alike pairs) and facts for q003, q006, q009, q014, q018, q027, q033 and q037, each at the level its true rank already asks, so switching on moves no balance for these eight.
- **The rest.** The sample was approved. The bestiary now holds 62 creatures (every one in the ordinary quests and The Drive's jobs; the roads' encounters are tags, with no creature to enter), and 24 quests have facts, all at the level their rank asked. Quests whose trouble is people, no creature, a creature the client cannot know of, or a mystery the bestiary would give away keep their own lines. The Drive's slips keep the plot's lines; their entries match most of their jobs, and the README lists the ones that ask more or less. The count rule is fixed at two or three for a few and four or more for a pack.
- **Tests:** as the brief lists, plus `tests/test_ui_missing_lines.gd`, and `tests/test_resolution_hidden.gd` plays a month with the facts on and finds no slip naming a creature the clerk has not written.

### 10.8 As built, K5a

K5a is built behind a new switch, `books.learning` (tuning section `books`), on in the game once the books were on screen (K5b) and off in the tests' fixture. With it off, every entry is printed in full from the start and nothing is learned, as K5 had it; with it on, each entry prints by its rarity and the clerk learns the rest. It needs `interview.facts`, and so the puzzle.

- **Records.** The bestiary holds 90 creatures in bestiary 3.1's shape (`Books`, `sim/books.gd`; `docs/content/creature.md`): the 62 built, and the 28 of bestiary 8 and 8.8 it lacked (54 common, 28 uncommon and 8 rare, with the built bear and drowned spirit). The book of perils holds the 30 of perils 6 (`data/perils/`, `docs/content/peril.md`). Every entry has lore and, where it gives any, parts or salvage (a reagent where one fits, else a named part); every uncommon one five signs; the dragon, the sand wyrm, the Lady under the Fen and the rare perils their hearsay. Signs are ids into each book's `signs.json`, and every new sign is the entry's own, so no quest's "What does it look like?" changes. The quests' facts give signs as ids. All drafts. The words of both books are `data/reports/books.json`. `GameData.validate()` checks both books (`Books.validate`): every field known and every needed one there, kinds, rarities, signs, places from the map (`Region.TERRAINS` and `Region.PLACE_KINDS`, and `anywhere`), lines (tag, level 0 to 6, counting, stake, no tag twice in one way), the group or how far it runs, look-alikes, parts (aspect, form, a name where the part is no item) and every sign some entry gives. `Books.sign_pairs` lists the entries that share signs.
- **Ids and levels** (K-45). Every id stays. Names take the requirements' fuller name for the same creature (the giant rat is the marsh rat, the fox the red fox, the griffin the gryphon). A creature that an ordinary quest's facts use keeps its built tags and levels, so every such quest still asks its true rank's level (`tests/test_facts_to_tags.gd` checks it); the others take the requirements' levels. Where the two disagree it is listed for David. The ghoul is Undead 3, as q027's rank asks.
  Kept as built, against the requirements' section 8:

  | Entry | As built (by force) | The requirements |
  | --- | --- | --- |
  | Barrow wight | Undead 3 | Undead 3, Arcane 1 |
  | Basilisk | Beasts 3 | Beasts 3, Arcane 2 |
  | Dragon | Flying 4 | Flying 6, Heavy combat 6, Arcane 4 |
  | Restless spirit (ghost) | Undead 1 | Undead 1, Arcane 1 |
  | Siege golem | Arcane 4, Heavy combat 4 | Heavy combat 5, Arcane 3 |
  | Harpy | Flying 2 | Flying 2, Arcane 1 |
  | Manticore | Flying 3, Beasts 3 | Flying 3, Heavy combat 4, Beasts 3 |
  | Troll | Heavy combat 3 | Heavy combat 4 |
  | Vampire | Undead 4 | Undead 4, Negotiation 3, Arcane 2 |
  | Wyvern | Flying 4, Beasts 4 | Flying 4, Heavy combat 4, Beasts 3 |

  The brown bear and the drowned spirit are in the built bestiary and not the requirements' (q035; q014 and q036).
- **Rules.** `FactsToTags.fact_lines` gives the creature's lines (by force, or by bargain where the client wants one and the creature takes one) and the peril's, and stacks the two on a shared tag (K-28). The count rule is K-43; "whole" is K-44. With `books.learning` on, a line's counting and stake come from the entry (K-50). A slip still always has a line staking the job (K1).
- **What the clerk knows.** `books_known` on the simulation, saved under its own name once something is learned. `Books.printed` gives what a new copy prints (`books.known_at_start` by rarity, or an entry's own `known_at_start`); `Books.knows`, `learn` and `complete` read and write it. Each learned key keeps its day, its source and, where there is one, who it came from.
- **The view.** `BookViews` gives the screen both books as the clerk's copy shows them: entries in order of name, each row in print or in the clerk's hand with its day and source, a blank for each field not yet known, the "?" levels of an uncommon entry, the indexes of names (with folk names), signs and (for perils) places, and the Bestiary's rules. The two books at the desk show them (K5b, 10.9). `tests/test_book_views.gd` checks no row shows a field the copy has not printed or learned. Building both books is most of what a view costs, so `BookViews` keeps them on the simulation until what they show changes: what the clerk knows and, with the books learning, a copied page's offer.
- **Filling in** (`BookLearning`, `sim/book_learning.gd`). At the debrief, once the party reached the job: the levels and `books.debrief_signs` signs (the client's first), in the lead's party's name; the client's folk name, if they used one, and the count or how far it ran; with the job done and every line covered, the look-alikes and the parts; a part brought home, its line. A rare entry has an uncommon copy's print after its first debrief and everything after `books.rare_debriefs`. Nothing is written before the debrief, and nothing for a creature the client wrongly named. A bill with a trader fills a part's line and a sign (K-49). The Collegium's page is the action `buy_page` (K-48).
- **Perils on the quests** (K-51). With the books learning, a quest's facts may name a peril and how far it runs, and the client's signs may be the peril's. Eleven quests have one, each at the level its rank asks: q004 the cursed clasp (one spot), q022 witch-light (through), q023 and q027 grave-robbers' traps (through), q025 tripwires and deadfalls (everywhere), q030 a hedge curse (through), q032 master's wards (through), q036 a drowned building (through), q038 restless writing (through), q040 unhallowed ground (everywhere) and q042 vault works (one spot). To fit, four entries ask more or less than perils 6 proposes: the cursed clasp Traps 2 (was 1), master's wards Traps 3 (was 2), the drowned building Wilderness 2 (was 1) and unhallowed ground Undead 2 (was 1). q017 keeps its own lines, since the old warding mechanism's Arcane is not q017's tag, and so does q044, since tripwires run everywhere would ask Traps 3 of a C job. q027's facts are a draft again for their peril.
- **The day 56 rule** (K-46): up to `interview.name_creature_until_day`, the month's pool takes only ordinary jobs whose creature and peril are common.
- **Switched on** in the game after K5b, with the content still drafts for David. `Golden.old_save_settings` erases the switch, so the old save fixtures play on under their own rules. Both golden masters were recorded again with it on, after K8 and K9: the everyday campaigns end day 56 with 18, 19 and 19 alive, against 16, 19 and 19, and the campaign at scale with 99 alive, against 95. Up to day 56 the month's pool holds 27 of the 48 ordinary jobs, as 21 name an uncommon or rare creature or peril (K-46; q004, q032, q038, q040 and q042 only by their peril), so fewer clients come: the first everyday campaign sees 38 against 60 and sends 37 parties against 57. The rule stays, as a ramp: the jobs it holds back are 2 of the 11 E jobs, 10 of the 15 D and 9 of the 11 C, and none of the F.
- **Not yet:** scouting and hall talk (K-47).

### 10.9 As built, K5b

The two books are on screen with the facts on (`interview.facts`), so in the game now, each entry printed by its rarity now that `books.learning` is on (10.8). Nothing in the simulation changes with learning off: the view gains only the Collegium's offer, and only with learning on.

- **In the drawer** (K-52). The Bestiary and the Book of Perils stand in the drawer under the desk after the tracking book, the day book and the stock ledger, the same size as they are, in other bindings: the Bestiary in tanned hide with raised bands, the Book of Perils in black with brass corners. To fit five, every book in the drawer is a little narrower, and the cash box and the coin pouch stand further along. Each opens on the desk top, as the other books do, and putting it down goes back under the desk. The tracking book's stand-in pages are gone.
- **A book** (`ClerkBook`, `ui/desk/clerk_book.gd`), a paper of facing pages. The first page is the book's title and its contents, each line a link: the indexes and, in the Bestiary, the rules. Then a page for each entry, in order of name: an empty plate at the top, the name, and its rows as `BookViews` gives them, print for what was printed, the clerk's hand for what was learned with the day and where from in small writing under it, and a ruled blank for each field not yet known. A row that names other entries (look-alikes) has each as a link. Then each index on a page of its own, every line a link to the entries it names (one link for a name, a link for each entry under a sign or a place). Long entries and indexes turn over onto the next page.
- **Letter tabs** stand down the right margin, one for each letter an entry's name starts with; each turns to that letter's first page.
- **Two ribbons** lie in the top margin of each book (K-53). One not in the book is laid in at the pages shown; one in the book turns to its pages; one in the pages shown is taken out. Where they lie is kept in the layout record (`ribbons`), saved with the game, as the name of the block the pages start with, so a ribbon stays with its entry as the book grows.
- **Beside the form** (K-54). Under the dispatch form's lines, where any line has the short form, "Look it up in" names both books. Each opens beside the form over the counter, a little smaller (`BOOK_BESIDE_SCALE`, 0.86) to fit, and stays open while the form is written on; pressing its name again, Esc, or putting the form away puts it down. One book lies beside the form at a time. Superseded by the desk build brief's DR-9b (stage DS6): the books lie closed along the talk view's edge and the "Look it up in" row is gone.
- **The Collegium's page** (K-55). While a trader who copies pages is in town and the copy is not complete, the entry's page ends with "Magister Ambrose Quell has a copy of this page to sell: 60 copper." for an uncommon entry and "Buy the page" (`BookLearning.page_offer`, in the view as the entry's `page`, only with learning on), or why it cannot be bought now. Pressing it is the action `buy_page`.
- **Tests:** `tests/test_ui_books.gd` (the drawer with the facts on and off, contents and links, a page and a plate for each entry, print and hand, tabs, ribbons laid in, turned to, taken out and saved, the book beside the form, a page bought), `tests/test_ui_missing_lines.gd` (the Bestiary has the creature's page) and `tests/test_paper_fit.gd` (both books with every entry in full, and the drawer).

### 10.10 As built, after K10: only the facts' lines are empty

`tests/test_scramble.gd` failed from the day the facts went on, with "Quest.hidden_hazards shows in view: board". K5 showed every blank line as an empty line (10.7), so a slip on the board had one more empty line for each hidden hazard its job had, and the clerk could count them. No tag or level showed, but how many there were is hidden truth: changing a quest's hidden hazards, and nothing else, changed the board. The test runs with the saves module (`tests/modules.json`), so no puzzle stage ran it.

- **Only the facts' lines are empty** (K-61). An empty line is a blank line the client's facts call for, at the work (`FactsToTags.to_write` and `writable`): one the clerk can work out from the interview and the books. A hidden hazard's blank line and a road's are no line the client told of, so they are not on the slip, as with the facts off (K1). The cover and the gauge do not count them, `write_line` refuses them ("That line is not an empty one."), and what an old save wrote on one is not laid over it.
- **The client's lines come first.** `FactsToTags.with_facts` puts the lines the clerk sees first (the visible tags', then the facts' own), then the hidden ones, so an empty line's place (its `index`, which `write_line` takes) never hangs on how many hidden lines there are. A hidden hazard the facts call for gives way to the facts' own line, after the visible ones; before, the facts' line took the hidden hazard's place. Only quests with facts change, since without them the hidden lines already came last. The party meets the same lines; only the order of a job's main lines moves, and with it the order of its beats and of the rolls for lines short.
- **The job's stake.** Where no line stakes the job, the first line does (K1). With facts and no visible tag, that was a hidden hazard's line when the job had one, so no line on the slip said "for the job"; now it is the slip's first line.
- **The golden masters** were recorded again: the random player writes on fewer empty lines, so each campaign goes differently within its first week. The third everyday campaign plays with player seed 1 in place of 3, since with 3 no campaign ran a party exam (as at M1 and M3, README rows 77 and 79). The campaign at scale was recorded again too.
- **Tests:** `tests/test_scramble.gd` passes, with nothing on `KNOWN_LEAKS`. `tests/test_missing_lines.gd` adds a job with two hidden hazards, whose slip, cover and gauge are as they are without them and whose hidden lines cannot be written on, and a hidden hazard the facts call for, which is the facts' line.

## 11. Stage K6: what the clerk knows

**Covers:** redesign 4. **Simulation:** yes. Switch `sheet.knowledge`. Takes over the character sheet plan's PRs 1, 2 and 4 (section 16).

- **Stones:** `data/stones.json`: three, with `cost`, `rank_needed`, and which attributes they read (the plain stone all six at sign-up for free; better ones reread later). Reading writes exact attributes to the sheet.
- **The trial bout** at sign-up proves the Heavy combat skills' levels (the yard master's room, no segment, no fee).
- **Room trials** prove a chosen skill's level for a fee and days, replacing the eighteen attribute tests' role for skills.
- **The odd reading:** a sheet flag `odd_reading` with its text; the stone returns it instead of a number.
- **Screen:** the sheet from 6.5 with the state marks and the day each was proven.
- **Tests:** `tests/test_knowledge.gd` (stone, bout, trial, card each move a skill to proven; a claim stays claimed until then; odd readings).

### 11.1 As built

Built and tested with the switch off (`SheetKnowledge`, `sim/sheet_knowledge.gd`), then switched on in the game once K5's was, with both golden masters recorded again; the tests' fixture keeps it off. It needs nothing of K5's and was built beside it.

- **A stone reads attributes, never skills** (K-22). The test list above has a stone move a skill to proven; redesign 4 has the stones read attributes. As built, a stone writes each attribute it reads to the clerk's knowledge (`Adventurer.attribute_knowledge`: the score, the day, the stone) and proves no skill. A skill is proven by the bout, a trial or the guild card (K4), so the test has the stone leave a claim a claim.
- **The stones** (`data/stones.json`, drafts). The plain stone, held at sign-up, free. The grey stone, hired from the Collegium, 20 copper from the desk budget. The guild lodestone, free, for a clerk of rank 2 (Senior clerk) or above (K-27). Each reads all six. Reading someone again is the action `read_stone(adventurer_id, stone_id)`, from the file's orders with the guild seal; it needs them in town, costs a stamp (`slot_costs.read_stone` 1) and no segment.
- **When** (K-23). The plain stone and the bout come as the sign-up is stamped, not before the form is filed: the clerk files on what the applicant says, and the file holds the truth from then on. The starting roster has the plain stone's reading on day 1 and no bout, so K-3 stands for their skills.
- **The bout.** `data/trials.json`'s `bout` names its tag and room (Heavy combat, the yard). As the sign-up is stamped, the room's keeper, the yard master, proves each skill of the tag at its true level, by `bout`, and their report goes to the desk with each level above 0 ("Weapons 1. Tactics 3."), or that there was nothing to write. With nobody keeping the room there is no bout.
- **Trials** (K-24). The Send to chit has a section, "Or a trial, to prove a skill", with each skill not yet proven, claims first; the detail line gives the room, its keeper and the fee. A trial is a purpose of `send_to_room` ("trial", the skill): the room for the skill's tag (`data/trials.json`'s `rooms`: Heavy combat, Wilderness, Beasts and Flying in the yard; Arcane and Undead in the Magic Room; Negotiation and Traps in the Testing Room), run by its keeper, one of its bookings, `trials.fee` (10) from the desk budget, and `trials.days` (1) in the room. They may refuse, as for any room. The night it ends (a night step, `_end_trials`), the skill is proven at its true level, by `trial`, a skill they lack at 0, and the keeper's report goes to the desk. Someone gone by then has nothing filed. One trial at a time.
- **The eighteen attribute tests stay** (K-25), unchanged: a test still tells the clerk how an attribute serves, and a trial proves a skill.
- **Odd readings** (K-26). A sheet's `odd_reading` names attributes and a text; for those, a stone gives the text, in the clerk's hand, and no number. Drafts for three: Isaura Vell's and Nessa Pryce's Charisma, and Bram Oxley's Wisdom.
- **The file.** An Attributes block after the skills: each read score in ink, an unread one by its name beside an empty box, an odd one as "?" in the clerk's hand with its text on a line below, then which stone read them and on what day. Beside each proven skill, faint, the day and the way ("day 1, the bout"). The last of the orders is "Read again with a stone": the stones the desk may use, each with its cost, and the guild seal, which says why when it will not take.
- **Saved.** `attribute_knowledge` and `trial` save only when not empty (`Adventurer.save_extra`), so a save needs no step and, with the switch off, nothing saved changes.
- **The random player** sends someone free to a trial every fourth day when the desk holds 40 copper, and every ninth day may read someone in the hall again with a stone.
- **Room refusals** are shared (`Simulation._turned_away`, `Requests.refusal_reason`) to make room in `Simulation` for the thin calls.
- **Tests:** `tests/test_knowledge.gd` and `tests/test_ui_knowledge.gd`; and `tests/test_resolution_hidden.gd` plays a month with the knowledge on and finds every file shows only what was proven or read.

## 12. Stage K7: the day in three segments

**Covers:** redesign 12. **Simulation:** yes. Switch `calendar.segments`.

- `calendar.slots_per_day` 3, named morning, afternoon, evening in the view. `sim/segments.gd` lists what spends one: `dispatch`, `read_item`, `custom_quest`. Every other stamp's `slot_costs.*` becomes 0 with the switch on.
- `Simulation._stamp()` spends only for those. End Day plays out the rest as today.
- **Onboarding:** `Onboarding` and its lessons rewritten for three segments: day 1 ends after two dispatches; days 2 to 7 offer at least three segment-spending actions; the candle guard becomes a segment guard counting only those. Wenna's candle lines become segment lines (`d1_candles`, `d1_end_early`). Draft.
- **Staging's per-slot steps** (if built before this) run per segment.
- **Tests:** `tests/test_segments.gd` (only the three spend; a day can end with segments left; End Day plays the rest), onboarding tests updated, golden fixtures recorded again.

### 12.1 As built

Where K7's code fills in what the text above leaves open, or departs from it:

- **Only a dispatch spends one, for now.** `Segments.SPENDING` lists `dispatch`, `read_item` and `custom_quest`, but neither reading an item nor a quest of the desk's own is built yet (K3 and later), so a dispatch is the only thing that spends a segment until they are. Writing a request (`write_request`) was free already and stays so. With the switch on a spending action costs one segment whatever its `slot_costs` entry says; every other stamp costs nothing (`Segments.cost`). With it off every stamp costs its `slot_costs` entry, as before.
- **Nothing new is saved.** The calendar is unchanged: `slots_per_day` is the number of segments and `slots_left` counts those left, so a save holds what it held. A save made with eight candles and opened with three shows the first segment until the day ends.
- **The view.** `segments` (only with the switch on): the names, the one the day is in (`now`, or `spent` once none is left), how many are spent (`index`), what spends one (`spends`), the candles' tooltip and the words for a dispatch refused with none left (`none_left`), from `data/reports/segments.json` (draft). `Segments.validate` holds `slots_per_day` to the number of names while the switch is on.
- **The screen.** The candles stay, one a segment, and their tooltip names the segment ("Candles: Afternoon. ..."). A stamp box says which action it stamps (`StampBox.action`, set only on the dispatch form's seal), and only that box finds the pad dry; the rack's pad never looks dry while the day is in segments, as every other stamp still works. The hall, the interview and the sign-up desk ask `Segments.left_for(view, action)`, as does the random player.
- **The tutorial week** is laid over by `data/onboarding/segments.json` (draft), read with the rest and applied by `Onboarding.content_of` only while the switch is on: each field it gives replaces that field of `start.json`, of a curated quest's `onboarding` block or of a lesson, and the lessons are put in order again. It pins only T1 before day 1 and T3 on the morning of day 2 (with its lesson, now on day 2), so day 1 ends after two dispatches with a segment left; it rewrites the candle words in 14 lessons (`d1_candles` and `d1_end_early` among them) and the guide's standing note; and it keeps two people at home for the lessons to come (`keep_home`), not four. `Onboarding.validate` checks the week as laid over as it checks the week as written, and the overlay's own parts.
- **The segment guard.** With the switch on the guard counts only what ends in a dispatch: slips someone at home could take, clients waiting and applicants waiting (each someone more to send). Short of that, it brings a client when someone at home would have nothing to take (`Onboarding.spare_hands`), and an applicant brought forward when nobody would; no tradesperson and no request in the hall. The week's cast is small (six on day 1, nine by day 7), so some days send fewer than three: the guard can bring work, not people. Played by the tutorial clerk, days 1 to 7 send 2, 2, 1, 0, 3, 3 and 3 parties; day 4 is the runner, training and exam day and its people are in the rooms.
- **The lessons' clock** (`Lessons.tick`) counts the stamps pressed in the week while the day is in segments (`Onboarding.stamps`), free or not, as it counted candles before: on a day whose every candle was spent the two counts are the same. A `slots_spent` trigger counts today's stamps. A step that ends in a stamp finds the pad dry only if it is a dispatch.
- **The tutorial clerk** counts stamps pressed rather than candles burnt (the same with the switch off). With the switch on it sends only the slips the guide's note offers (`spare_slips`) and trades once a tradesperson's visit.
- **Staging** is not built, so there were no per-slot steps to change.
- **Two lessons the screen could not lead to.** Followed by marks alone (`test_ui_onboarding_follow.gd`), the week in segments met two holes the candle week did not. Listening at a table: with fewer people at home on the morning of day 3 the hall may have no talk, so under segments the lesson waits for some (`talk_to_hear`, a new condition). Mending the quarrel: one side may come to the desk telling their side, which waits on a reply before "Patch it up" is offered, so under segments the lesson also marks the next line on the sheet, after a request's refusals and before the person again. Both are in the overlay; the candle week is as it was.
- **The golden masters**, recorded again with the switch on: the random player's three campaigns end day 56 with 19, 16 and 17 alive, against 15, 17 and 18; the year at scale ends day 336 with 91 alive and 1,171 in the purse, against 88 and 1,124. `Golden.old_save_settings` erases both settings, so the old save fixtures play on under eight candles.
- **The order.** K7 was built after K2, not third as section 18 has it. Nothing in it needs K3 to K6, and nothing in K2 needed it.

## 13. Stage K8: infirmary, rooms and training

**Covers:** redesign 14. **Simulation:** yes. Switch `rooms.automatic`.

- **Infirmary:** a wound is assessed and treated the morning it is seen, with no order; `heal_days_left` as today. Paid options at the counter: the temple (`money.temple_heal`, halves the days), a healing item (as today), or dispatch while hurt (one level lower in every skill, `cover.hurt_penalty`).
- **Training:** `train(adventurer, skill)` is one free action; they are away `training.days_per_level` and the skill rises one level, proven. The yard, the Magic Room (casters' skills) and the rest are where they go, chosen by the skill's tag; no room order form.
- **Exams** stay as they are (an exam is already one request).
- **Staff:** `send_to_room` orders for assessment, treatment, appraisal and readings retire with the switch on; staff keep their lines, gossip and the things they tell the clerk. Magic Room appraisal (`appraise`) retires; its curse model is replaced by K2's.
- **Tests:** `tests/test_automatic_rooms.gd`.

### 13.1 As built

Where K8's code fills in what the text above leaves open, or departs from it:

- **In parts.** The first built the simulation, the second the screen and the third the tutorial week, with `rooms.automatic` off. The fourth switched it on in `data/tuning.json` and in `Golden.SETTINGS` (`Golden.old_save_settings` takes it off again); the tests' fixture keeps it off. The golden master was recorded again: the random player's campaigns end day 56 with 16, 19 and 19 alive, against 19, 18 and 18. The year at scale was not, as the testing rules record it once a build plan, with the plan's last pull request. Two tests of orders the switch retires (`test_stamping.gd`'s assessment order, `test_fix_p.gd`'s bedside treatment order) play on the fixture, and `test_fix_p.gd` opens the temple at a bedside in the game as it is.
- **The tutorial week** is laid over by `data/onboarding/automatic_rooms.json` (draft) while the switch is on, as `segments.json` is while the day is in segments, and after it when both are on. `Onboarding.content_of` lays each overlay whose switch is on in turn (`overlays_on`, `with_overlays`), and `Onboarding.validate` checks each overlay's parts and the week as each lays it and as both do. Four lessons used the orders it retires. `d5_assess` becomes "Go to the Infirmary", where Sister Thole says she sees to the hurt herself the morning after their debrief (the late party's hurt is on file from its debrief, so she does); `d5_treat` becomes a look at the late party's hurt's card in her order book, where the temple order is. The screen notices the book opened (`order_book`), and sending for the temple (`temple_heal`) ends it too, but is not asked for, as the desk may be short of the fee (followed by marks alone it has 25 copper on day 5, and the temple costs 30). `d4_train` is done by `train` on the chit, and comes after `d4_mark`, since training keeps someone away `training.days_per_level` days and the exam's candidate is the one person a lesson needs that day. `d4_appraise` is retired: nothing the week brings is Mirabel's to appraise. A lesson an overlay marks `retired` does not load (`Lessons.records`). None of the four asks for a stamp (`stamps` 0). The tutorial clerk trains a skill, sends for the temple when the card offers it, and answers a request to train with a skill; `Lessons._idle_all` counts someone who could train a skill. Followed by marks alone, the week finishes with no new hole. Tests: `tests/test_onboarding_automatic_rooms.gd`.
- **The screen.** It reads only the views. The infirmary's view gives `automatic`, Sister Thole's `note` and `temple_heal`, and marks a treatment she gives or the temple replaces not `enabled`. Her order book shows the note in place of the assessment order, no order for those treatments, and on each card the temple order (the guild seal, stamped "PAID") or, faint, why not; the bedside tags offer Temple in place of Assess and Treat. The Send to chit lists `train_options` under "Or training, to raise a skill a level", in place of training at a focus (`training_options` is empty with the switch on, which also keeps the random player from the old order), and its seal calls `train`; a keeper's refusal shows in a bubble as for any room. The file shows the training under way. An armoury row carries `no_appraisal` when Mirabel will not appraise it, and the appraisal order gives it with its seal box shut. Tests: `tests/test_ui_automatic_rooms.gd`.
- **Room made.** The infirmary's morning round (beds, walk-outs, walk-ins, visitors) moved out of Simulation into `Infirmary.round` (`sim/infirmary.gd`), unchanged; `tests/test_simulation_size.gd`'s limit is lowered by 72.
- **What she sees to** (K-32). Each morning, after the beds, walk-outs and walk-ins, Sister Thole looks over anyone on the roster in town with a wound, sickness or fatigue on file that heals and that nothing treats yet: her assessment, on the file, with no stamp and no fee. Each such hurt gets the first of its treatments that `data/treatments.json` marks `automatic` (bed rest; care where rest does nothing, as for a septic wound), free, with no refusal and no `treated` event, since it is nobody's order (as bed rest after a walk-in is not). In a bed if one is free, paid by the night as before by whoever pays for the hurt; at home at `infirmary.home_rest_percent` of what it saves if not. A hurt nobody has filed is left to them until it is. Hurts of the mind, magical ones and lasting ones are not hers to see to: Wardwork is still ordered.
- **The temple at the counter** (K-33). `temple_heal(adventurer_id)`, free of stamps and segments: the desk pays `money.temple_heal` (30) and each hurt on file that heals, not already halved or being cured, takes half the days it has left, rounded up (`Infirmary.days_left` counts a treatment's days still to save). Once a hurt. It writes the `treated` event, the guild paying, as the old order did. The infirmary's view gives `temple_heal`: the cost, the words and, for each person in town with something on file, "" or why not. "A healing item, as today" needed nothing.
- **Sent out hurt** (K-34). Someone whose condition is hurt, not badly, counts `cover.hurt_penalty` (1) lower in every skill (`Cover.line_cover`'s `hurt`; `Infirmary.hurt_ids`). The resolver counts the truth (`ctx.hurt`); what the clerk saw at dispatch and the dispatch form count what is on file (`ctx.hurt_known`), and the gauge names them ("Bryn hurt, so a level lower in every skill."). Badly hurt counts nothing, as before. "Send them out early" is the fitness slip, which stays.
- **Training** (K-35). `train(adventurer_id, skill_id)`: no stamp, fee, segment or booking. The room is the skill's tag's in `data/trials.json` (K6's trials), run by its keeper, who may be refused as for any room. They are away `training.days_per_level` (5) days (`Adventurer.skill_training`, `booked_room()`), and the night it ends (`_end_trials`) the skill rises a level (`Skills.raise`), in class or out, a skill they lack to 1, proven by `training` (a new way in `Skills.BY`), and the keeper reports. Someone gone by then has nothing filed. One at a time, and not while on a trial. A skill already at `skills.max_level` is trained and proven where it is, not raised: refusing it would tell the clerk a level nothing has proven. `train_options(adventurer_id)` lists every skill with a room, at its level as the file has it (-1 blank); the file shows the training under way as `skill_training` (the file's `training` is R5's focus).
- **The old training order.** With the switch on, `send_to_room` "train" at a focus is refused. R5's weekly yard training, on what they enjoy, carries on while `training.enabled` is on.
- **Appraisal** (K-36). Mirabel appraises only what nothing else tells: a plot's evidence (`plot_fact`, which the plots learn by appraisal) and an old working with no enchantment (`Appraisal.still_appraised`). Anything else is refused with the switch on; K2's card and K3's glass tell the rest.
- **The readings stay** (K-37). Section 13 above retires the readings; section 16 keeps the Font, the Circle and the Lantern as room trials. As built they stay as they are, a decision for David.
- **Refused orders.** With the switch on: `assess`, and `treat` with any treatment marked `automatic` (she gives it) or `retired` (the old temple and surgery, which the temple at the counter replaces). Sitting with someone, a fitted limb, Wardwork, discharge and the fitness slip stay.
- **Saved.** `skill_training` saves only when there is one, so a save needs no step and a save with the switch off holds nothing new.
- **The words** are in `data/reports/automatic_rooms.json`, a draft; `GameData` checks them (`Infirmary.validate`, `SkillTraining.validate`), and that every wound, sickness and fatigue that heals has a treatment marked `automatic`.
- **The guard test.** `tests/test_resolution_hidden.gd` plays a month with the switch on and checks that the choice of what to train shows only the file's levels and that the temple is offered only for a hurt on file. Its slip check now leaves out K5's list of tags to write on an empty line, which names every tag, so a road hazard is never "on the slip" for being in that list.
- **The random player**, with the switch on, sends someone to train every fourth day and now and then sends someone to the temple; with it off it draws nothing new.

## 14. Stage K9: "something on their mind"

**Covers:** redesign 13. **Simulation:** words and a choice. Switch `dialog.minds`.

- `Minds.candidates(person, day)`: events in the log about them since the clerk last talked, of the kinds in `data/minds/kinds.json` (friend hurt, friend dead, job gone wrong, quarrel, rumour about them, downtime event, item wanted), each with a weight for what is at stake.
- One a day across the hall: the highest-weighted candidate; the rest wait `minds.wait_days` (3) and are dropped after.
- Each kind has a scene of three or four exchanges in `data/minds/<kind>.json` with `{names}`, ending in a choice: a request (accept, refuse, later), a confession (writes to the sheet's knowledge), or a lead (a fact to the map or field notes). Cast members' big moments are hand-written scenes keyed by event and person. Draft.
- D2's generic "on their mind" (memory openers) is off with the switch on.
- **Tests:** `tests/test_minds.gd` (fires only from an event, one a day, every scene ends in a choice, a confession lands on the sheet, a lead lands on the map).

### 14.1 As built

Built and tested with the switch off in the game while David reads a sample, as K5 was. K8 is not built yet; K9 does not need it, except for a request to train, which waits for it.

- **Room first.** `sim/simulation.gd` had a line to spare, so the story beats' conditions moved to `BeatConditions` (`sim/beat_conditions.gd`), and the limit came down by 102 lines. `Simulation` keeps one-line calls: the morning (`Minds.morning`, after the story beats), a chat (`Minds.talked`), the end of a scene (`Minds.settle`), the desk closing (`Minds.close_desk`) and the view's mark on a story row.
- **Candidates** (K-38). "Since the clerk last talked" is a mark on the adventurer (`mind_mark`, the length of the event log), set by a chat in the hall or a scene. A candidate is a memory learned after the mark and within `minds.wait_days`, of a kind whose event types, parts and facts fit; a kind about someone else needs the one it happened to (or the other side) to be named in the event, and `close_at` liking for them where it is given. Order: the kind's weight, then the event's size, then the memory's strength.
- **The kinds** (K-39). Five, drafts: a friend lost (`died`, `marked_dead`; 50; a request for rest), a job gone wrong (`quest_returned` from Costly success down, and turned back; 40; a request to be kept off the job's first tag, a confession or a lead), a friend hurt (30; a request to be sent out with them, or a confession), a falling-out (`relation_changed` to grudge, feud or rivals; 20; a request to be kept apart) and a bad night at dice (10; a request for work soon). "Rumour about them" and "item wanted" have no event in the log to listen for, so they wait; "downtime event" is the dice for now.
- **The scene** (K-40) is played at the desk through the story dialog (`data/dialog/story.json`), under the beat id `mind:<scene id>`, so the desk, the hall's "Would like a word" row (as "Something on their mind") and the random player need nothing new. Three to six lines before the choice, at least two of them theirs, with one or two prompts from the clerk; a scene never ends on the clerk. Then two or three choices, each with a reply and small effects (loyalty, morale, trust, liking). A scene with `who` is that cast member's own and is chosen before the shared ones; the sample has none.
- **Outcomes** (K-41). A request's answers are accept, refuse and later; accepted, it is the kind's promise (`Promises`), with the other person or the tag as its term, and a scene is not played if the same promise is already open. Later comes back once, `minds.wait_days` after, without "later". A confession's answers are thank and rebuke, and both write the skill: the one they claimed furthest above their true level (for a job, one of its visible tags'), as claimed at the true level, by `confession` (a new way in `Skills.BY`; proven still needs the guild to see it). A lead's answers are note, press and dismiss; noted or pressed, a road sighting of theirs the clerk has not heard goes on the map as hearsay from them (`Gossip.clerk_believes`), and a stretch that was quiet is not worth a scene (`lead.skip_words`). The field notes are not used: the bestiary is whole from day 1.
- **Unheard scenes** (K-42). A scene not heard by closing is put away; the candidate may come back the next morning while it waits. Nobody has more than one a day (`mind_day`, as D2's).
- **D2's opener** is off with the switch on (`HallTalk.mind_memory` and the hall's `has_word`).
- **Saved** on the adventurer, each only when set: the scene waiting at the desk (`mind_scene`), the mark and a request put off (`mind_later`). No save step.
- **The sample.** Eight scenes for the five kinds, checked in play over two months on two seeds: six and two scenes, every one a job gone wrong. Friends (liking 40) are few in a first month, and those runs had no falling-out and no dice. Turning it on needs the onboarding lessons that lean on D2's opener to be looked at, and both golden masters recorded again.

## 15. Stage K10: alchemy

**Covers:** redesign section 20. **Simulation:** yes. Switch `items.alchemy`. Built after K3, since it is where reagents come from.

- **Materials:** every material record (the 22 loot materials in `data/items.json`, herbs, salvage from perils, parts from the bestiary) gains `aspect` and `dry`. Parts and salvage already carry `aspect` and `form: "raw"` in their book entries; `Alchemy` reads them.
- **Processes** (`data/processes.json`): grind (mortar, powder, one dry material), steep (kettle, tincture, one material), distil (still, essence, two of the same aspect), burn (crucible, ash, any). All four tools are present from day one; nothing fails or spoils.
- **Stocks:** `stocks[form][aspect] = count` on the simulation, saved.
- **Recipes** (`data/recipes.json`): each a product and a list of constraints `{"form", "aspect"}`, where `"aspect": "opposite"` means the product aspect's opposite. The table in redesign 20.3. A recipe is met by any stocks that satisfy its constraints; it never names a material.
- **Products:** the seven reagents at three rarities (common from powder, uncommon from essence, rare from essence plus the opposite's ash), and the healing and consumable items in redesign 20.3. Everything made is also sold by tradespeople as now (but grave wax, which stays unsold: 15.3).
- **No segment.** Alchemy is free; materials are the limit.
- **Screen:** *Superseded by the alchemy kit in `desk-redesign.md` (section 7, DR-24 to DR-30b). Build the screen into the kit, not as a bench paper; the simulation side of this stage need not wait for it.* A bench paper on the desk top beside the reading paper: the four tools, the stocks, the recipe book (the same book as the rune sheet), and what the guild holds. Pick a process and the materials, or a recipe, and it is done.
- **Tests:** `tests/test_alchemy.gd` (each process and its form, two aspects needed to distil, a recipe met by any matching stock, the opposite rule with Soul, nothing fails, stocks round-trip through save).

### 15.1 As built, the simulation

K10 is built in parts, as K5 and K8 were. The first is the simulation, behind `items.alchemy`, off in the game and in the tests' fixture: the bench has no screen yet, and the healing items' recipes wait for redesign 20.3.

**Checked against the code first** (at `e2f73aa`, pull request #116), as section 2 asks:

1. **Redesign section 20 is not in the repository.** `docs/design/dispatch-puzzle-redesign.md` is still draft 2, with 19 sections, as pull request #110 noted. This section's own text gives the processes, the stocks, the recipes' shape and the reagents' rule, so those are built. The table in redesign 20.3 (the healing and consumable items alchemy makes, and their recipes; K-29) is not, and is the next thing the bench needs.
2. **Seventeen materials, not 22.** The 22 loot records that are not relics include five found pieces with an enchantment (the Ashford falchion, the bloodied buckler, the Fenn lockpicks, the griffin-fletched arrows and the fowler's net), which are gear. The materials are the other seventeen: four hides, seven monster parts, four salvage and two herbs. "Herbs" is taken to mean those two; gathered herbs are a healing item that spoils, not a material.
3. **The books' parts are mostly not things.** The bestiary's parts and the book of perils' salvage are 90 lines with 73 ids, and only seven of those ids are items (venom sacs, ectoplasm, wing membrane, crystal shards, harpy talons, troll blood, wyvern gall). No loot table yields the other 66, so the bench never sees them. The seven agree with their items.
4. **Nine materials already had an aspect**, as K3's `reagent`: the aspect a part serves for under the glass. `aspect` is added beside it, and the checks hold the two together.
5. **Grave wax was no item**, having no price. The bench makes it, so a reagent a recipe makes is an item too, sold by nobody. Every item must be worth something (`GameData.validate`), so a reagent with no price gives a `value` in `data/reagents.json`: grave wax 30, a draft, a little under the ectoplasm it takes three of.
6. **Nothing makes a powder of Water or Soul.** No material of either is dry, so spring water cannot be made at the bench (the hedge mage still sells it), and nothing else needs one yet.
7. **No reagent is made from tincture.** Steeping works, and its tincture waits for 20.3's healing items.
8. **`sim/simulation.gd` was 4 lines under its limit.** The armoury's rows moved out (`ItemRows`, `sim/item_rows.gd`, unchanged) to make room, and the limit came down to 10085.

**As built:**

- **Materials** (K-57): each of the seventeen carries `aspect` and `dry` in `data/items.json`, drafts. Hides: wolf pelts and bear hide Body, boar tusks Earth, griffin feathers Wind; all dry. Parts: as their `reagent`; wing membrane, harpy talons and crystal shards dry, the rest wet. Salvage: clockwork parts Mind, old lockwork and dented arms Earth, bandit steel Fire; all dry. Herbs: rare herbs Earth, deepwood mushrooms Mind; both wet. `data/processes.json`'s `categories` names where materials are: every loot record there with no enchantment must be one.
- **Processes** (`data/processes.json`): as above, each making one measure (K-60): grind one dry, steep one, distil two of one aspect, burn one. The stocks are `alchemy_stocks` on the simulation, form to aspect to count; they are saved under their own name once there are any (`Alchemy.saved`), so a save needs no step and the golden masters do not move.
- **Recipes** (`data/recipes.json`): `{"id", "makes", "aspect", "needs": [{"form", "aspect"}]}`, where a need's aspect is one named, `opposite` (of the recipe's own) or none, for any (K-58). The seven reagents, by rarity: ember salts, hawk down, spring water and red clay from their powder; sage ink and bone meal from their essence; grave wax from Soul's essence and Soul's ash. What is made goes into the stores on the desk.
- **One action**, `use_bench(step, args)`: `process` with the process's id and the materials' uids, or `make` with the recipe's id. No stamp, no segment, no fee and no roll (K-31). Refused with the switch off, for what is not in the stores, for what is no material, for a wet material at the mortar, for two aspects at the still, and for stocks that do not answer a recipe.
- **Under the glass** (K-56): with the bench on, a material no longer serves as a measure by itself (`Reading.measures`); the bench makes the reagent. With it off, K3 is as it was.
- **The switch needs reading at the desk** (K-59): `Alchemy.on` is `items.alchemy` and `Reading.on`.
- **Not yet:** the bench on screen (a paper beside the reading paper) and its view, the random player at the bench, the healing items, and the switch on with the golden masters recorded again.
- **Tests:** `tests/test_alchemy.gd`, as listed above, and that a part serves under the glass only with the bench off, the reagents follow their rarity, the bench replays from the action log, and the checks name a broken file's problems. `tests/test_reagents.gd` now expects grave wax to be an item.

### 15.2 As built, the kit and the switch on

The second part puts the bench on screen as the alchemy kit (`desk-build-brief.md` section 12; desk redesign section 7), gives the book of enchantments its Alchemy section, and turns `items.alchemy` on in the game (K-64). It stays off in the tests' fixture. Redesign 20.3's healing items are still not in the repository, so the bench makes only the seven reagents.

- **The view.** `Simulation.bench_view()` (`Alchemy.view`), a screen view kept out of `view()` as `enchantments_view()` is: the aspects, the processes (with `picture`, the drawing of each one's tool, now in `data/processes.json`), the materials in the stores by kind with their uids, the stocks, and each recipe with what it needs (the opposite worked out), whether the stocks answer it, and how many of what it makes the stores hold. `{}` with the bench off. `Simulation.kits_view()` frees the Alchemy stop when `Alchemy.on`.
- **The kit** (`ui/kits/alchemy_kit.gd`, K-62). A bench board of light oak over the hatch, with the four tools on it (`KitArt.tool()`: the mortar and pestle, the kettle over its fire, the copper still with its flask, the crucible in its brazier); under each tool a place for each material it takes, and a dish with a heap for each aspect of the form it makes, with its count. The reagent rack stands where the reading kit's does, a jar for each recipe as full as the stores hold of it, dim while the stocks do not answer it. The tray at the right holds each kind of material in the stores, with how many lie in no tool. A note under it says what was made, or why not.
- **By hand.** A kind dragged from the tray to a tool, or picked and the tool clicked, puts one in; the tool refuses a wet material at the mortar and a second aspect at the still before it is worked, with the bench's own words. A material in a tool clicked comes back out. A full tool clicked is worked (`use_bench("process", ...)`), and its heap glows; a jar clicked is made (`use_bench("make", ...)`). What lies in the tools stays while the kit is down (DR-30), and anything no longer in the stores drops out of them.
- **The book** (requirements 3.1, 4). With the bench on, `EnchantmentsBook.sections_of()` adds the Alchemy section after the reagents: each process with its tool, what goes in and what comes out (`process_<id>`), a line on what a material is, then the recipes as a table, the product (a link to its reagent), its aspect and its needs (`recipe_<id>`), and that nothing fails. The index of names gains the processes and the recipes, and the section has a tab. An empty tool clicked turns the book to its process, and a jar the stocks do not answer turns it to its recipe. The materials index waits (K-63).
- **The test shelf** (`--reading-test`) stocks no material as a measure with the bench on, since one no longer serves (K-56).
- **The random player** works the bench on about one day in three: a kind of material twice over by a process it suits, then each recipe the stocks answer, on a coin. Nothing is drawn with the bench off.
- **The golden masters** were recorded again with the switch on (`Golden.SETTINGS`): the campaigns end day 56 with 17, 17 and 18 alive, against 17, 19 and 19, and the year at scale with 98 alive and 54 in the purse, against 100 and 37. A guard checks that some campaign works a material and makes a recipe.
- **Screenshots** `alchemy_kit` (a material worked, one lying in the still) and `alchemy_book` (the book at the first process), after `reading_kit`.
- **Tests:** `tests/test_ui_alchemy.gd` (a material ground and red clay made from the powder; the mortar refusing a wet one and the still a second aspect; a material taken back out, and kept in its tool while the kit is down; a jar not answered saying what it needs; a real drag from the tray; an empty tool and a jar turning the book, and its tab; the stop pinned with the bench off), the bench view in `tests/test_alchemy.gd`, and the Alchemy section in `tests/test_enchantments_book.gd` (after the reagents, every process and recipe printed from the data, the index's links).

### 15.3 As built, the healing recipes

The third part builds redesign 20.3's healing and consumable items. Redesign draft 3 (`c33e07a`) added section 20, and checking it against what 15.1 and 15.2 built found seventeen places where the two disagree, or where 20 leaves something open. David chose for each on 17 December 2026; the choices are below, with the decisions they make (K-65 to K-69).

**David's choices:**

1. **Troll blood is Body**, as redesign 20.1 says, and serves for Body under the glass (K-65). It was Water, the only Water material.
2. **Deepwood mushrooms stay Mind**, and **old lockwork stays Earth**, against 20.1's examples (K-57 stands for both).
3. **River amber stays a relic** for now. David asked what leaving it so means; the answer is in the pull request, and the choice is open.
4. **One material is Water and dry** (K-66), so Water's powder can be made: spring water, the antivenom and the purging salts need it.
5. **Steep's water is free** and always to hand, as built (20.2's "one material and water").
6. **Every recipe in 20.3 is built**, and each product is worth what its materials cost and a quarter on top, the seven reagents included (K-67). Before, everything the bench made was worth less than what went into it.
7. **The antivenom's second powder is of any aspect**, the one with the most left (K-58).
8. **Grave wax stays unsold**: section 16's rule (rare reagents come only from parts) wins over 20's line that everything the bench makes can also be bought.
9. **Herbs picked by the road are a material** (K-68), as 20.4 has it.
10. **The recipes stay in the book of enchantments and the alchemy kit** (K-69), as the desk redesign settled, though 20 says "the same book as the bestiary" and "a bench paper beside the reading paper".

**As built:**

- **Materials.** Troll blood is Body and serves for Body (`data/items.json`, and the troll's part in `data/bestiary/troll.json`). Crayfish shell, the river crayfish's part the bestiary already named as Water, is a new loot item: Water, dry, worth 15, a reagent part that serves for Water under the glass, found on jobs for beasts, and only with the bench on (`"needs": "items.alchemy"`), with a drawing of its own (`ui/art/item_pictures.json`). Gathered herbs carry `aspect` Earth and `dry` false, so the herbs a party brings home can go on the bench before they spoil. There are nineteen materials; every aspect has one, and every aspect but Soul a dry one.
- **Recipes** (`data/recipes.json`), after the seven reagents: field dressings from Body's tincture; the healing draught from Body's essence and Water's tincture; restorative tea from Wind's tincture; the antivenom from Water's powder and a powder of any aspect; the antidote and purging salts from Water's powder and Earth's ash; holy water from Soul's tincture; fire oil from Fire's essence. The monster remedies stay with the tradespeople (K-29).
- **Worth** (K-67). `Alchemy.measure_cost` is the least one measure costs: the cheapest material its process can take (a dry one for the mortar), as many as the process takes. `Alchemy.cost` adds a recipe's needs, a need for any aspect at the cheapest. `Alchemy.worth` is that cost and `items.alchemy_worth_percent` (125) of it, rounded half up. `Alchemy.validate` holds every product to it, and says when a recipe needs a measure no material makes. The products' values, and the common and uncommon reagents' prices (in place of K-11's 2 and 10 copper), were set to match:

  | Product | Least cost | Worth | Was |
  | --- | --- | --- | --- |
  | Ember salts | 30 | 38 | 2 |
  | Hawk down | 25 | 31 | 2 |
  | Spring water | 15 | 19 | 2 |
  | Red clay | 15 | 19 | 2 |
  | Sage ink | 30 | 38 | 10 |
  | Bone meal | 40 | 50 | 10 |
  | Grave wax | 105 | 131 | 30 |
  | Field dressings | 20 | 25 | 2 |
  | Healing draught | 55 | 69 | 40 |
  | Restorative tea | 25 | 31 | 1 |
  | Antivenom | 30 | 38 | 25 |
  | Antidote and purging salts | 15 | 19 | 15 |
  | Holy water | 35 | 44 | 30 |
  | Fire oil | 60 | 75 | 30 |

  Gathered herbs are worth nothing, so Earth's tincture, essence and ash cost nothing at the least, which is why the purging salts are cheap.
- **With the bench off, as before.** Each product keeps what it was worth as its `value_without` under `items.alchemy`, as the healing draught keeps its worth from before medicine (MED-4): the draught's is now `{"resolution.medicine": 25, "items.alchemy": 40}`. A reagent's record in `data/reagents.json` carries K-11's price the same way, and `Reading.item_of` passes it to the item. Medicine's choice between two items that do as much takes the cheaper by `Market.value_of`, so by the worth of the day. With the bench off, nothing a tradesperson charges or pays has moved, and the save fixtures, played on, still end as the campaign does.
- **The kit.** The rack holds fourteen jars now, on two shelves of seven: the reagents on the first and the rest under it, clear of the note. The book's opening line for Alchemy says a recipe makes a reagent, a remedy or a healing item; a product that is no reagent links nowhere.
- **What it changes, with the bench on.** A tradesperson charges and pays from these values, so the hedge mage's common reagents cost about ten times what they did, and the apothecary's dressings and tea about twenty times. Reading at the desk costs more, unless the bench makes the measures. `town.effects_cap`, which only `tests/test_downtime.gd` reads, is 30, since a golden campaign's Ivo Kesh now spends 26 copper in a month of downtime. Both golden masters were recorded again: the campaigns end day 56 with 19, 18 and 19 alive and 19, 40 and 5 in the purse, against 17, 17 and 18 and 0, 19 and 0, and the year at scale with 100 alive and 23 in the purse, against 98 and 54.
- **Tests:** `tests/test_alchemy.gd` (the seven new recipes made from stocks of the new aspects; every product worth what goes into it and a quarter, and the checks naming a product that is not, and a recipe no material can make), `tests/test_reagents.gd` (the reagents' prices are the bench's worth, in place of K-11's), and updated expectations in `tests/test_medicine.gd` and `tests/test_enchantments_book.gd`.

## 16. What this supersedes

- Quest resolution Q2 to Q5's fit, pooling, discovery, push-on and return encounters are off under `resolution.puzzle`. The files stay until a later cleanup; the switch is the seam.
- The character sheet plan: PR 1's columns become the skill list with states (K0, K6); PR 2's dice-free tests become room trials (K6); PR 4's Trained column becomes the training action (K8). PRs 3, 5 and 6 are re-read after K6.
- The Magic Room's readings and appraisal (rooms stage 7) are replaced by K3 and K8. The Font, Circle and Lantern stay as room trials for casters' skills and conditions.
- The eight candles and the candle guard (K7).
- D2's generic openers (K9).

## 17. Decisions for David

| # | Decision | This brief's default |
| --- | --- | --- |
| K-1 | The level scale for skills and tags | One scale, 0 to 6, tied to rank: F 1, E 2, D 3, C 4, B 5, A and S 6 (`skills.rank_levels`). A tag's default level is its quest's true rank on it; a member's best skill sits near their true rank's level; class grants start at 1 or 2, training adds a level at a time up to 6, and items add on top. Draft 1 capped skills at 4 under tags up to 6, which left every B line short for any party until K2's items and gave 6.6 no fair party for The Drive's eight B jobs |
| K-2 | Who among the cast gets Hunting and Falconry | Proposed in K0's pull request: Hunting to Hob Garrity (2), a Ranger of long winters on the hills; Falconry to Bram Oxley (1), near whom birds land |
| K-3 | Which cast skills start proven on day 1 | Only what the backstory says the guild has seen; the rest claimed. As proposed in K0: each of the starting six's lead class skill, by `card` (their work before day 1); Maren Voss's Holy rites, Weapons and Shield work, by her Saltmarch card; Corvin Ashby's Persuasion, by his Saltmarch guild work. Nobody else's |
| K-4 | Party size limits per quest | A plot slip's own `party_min` and `party_max` (every Drive job sets them); otherwise `party.min_size` 1 and `party.max_size` 4. A quest's `party_size` stays the client's suggestion, not a limit |
| K-5 | Who re-tags The Drive's 87 jobs by hand | The defaults built at load stand (6.4); David marks the ones to rewrite, and they go in the sidecar, from which `tools/convert_drive.gd` writes `truth.puzzle` |
| K-6 | Hidden hazards, discovery and push-on are off under the puzzle | Yes; a hidden hazard is a `blank` line now |
| K-7 | Travel tag levels from the route | Route danger rank F 1 to B 5, on the terrain's tag |
| K-8 | Tier mapping for memories and relations | As 6.3 |
| K-9 | Impact and mark runes light to any reagent once the domain runes are lit | Yes |
| K-10 | Destroying one domain rune makes the skill the other aspect's double | Yes; if that cell is spare, the item loses its skill and is plain gear |
| K-11 | Reagent prices and rarity | Common 2 copper, uncommon 10, rare from parts only. The prices are now the bench's worth (K-67); the rarities and the rare one from parts only stand |
| K-12 | Segment size and wrong-call cost | 3 stress per segment; a wrong call costs 3 |
| K-13 | The temple's price to lift a curse | 200 copper |
| K-14 | Days per training level | 5 |
| K-15 | The day clients stop naming creatures | 56 |
| K-16 | Onboarding's rewrite scope | Rewritten for segments only; lessons otherwise unchanged |
| K-17 | Skill levels for a sheet nobody wrote them for | The class's highest grant (the first listed, on a tie) at the true rank's level, the other grants one below, none below the grant or above the top (refined in K0 from "one level per rank step on the granted skills in the class's order") |
| K-18 | What a sheet claims when it comes to the desk | Its own `skills_claimed` if written; otherwise its true levels if it gives its true class and rank; otherwise what the class it gives has at the rank it gives (K-17). Claims never leak what a misfiled or misranked sheet really is |
| K-19 | What level a default line asks on the slip | The client's estimate of the rank, or the true rank once a debrief has told it; the party meets the true rank's level. Decided after K1, which asked at the true rank and so showed it on every slip |
| K-20 | Whose level a creature's line takes, with facts | The bestiary's, with the pack rule, in place of the true rank's level. Decided at K5 |
| K-21 | Whether a creature the client names gives its lines | No: its lines are blank whether named or not, and the clerk writes them from the bestiary; naming only spares matching the signs. K5's default, for David |
| K-22 | What a stone reads | Attributes only, as redesign 4 has it; a skill is proven by the bout, a trial or the guild card. Section 11's test list had a stone prove a skill. K6's default, for David |
| K-23 | When the plain stone and the bout come | As the sign-up is stamped, so the clerk files on what the applicant says. The starting roster has the stone's reading on day 1 and no bout (K-3 stands). K6's default |
| K-24 | A trial's price, time and room | 10 copper from the desk budget, one day in the room, one of its bookings, run by its keeper, who may be refused; the room by the skill's tag (`data/trials.json`). K6's default |
| K-25 | The eighteen attribute tests, now trials prove skills | They stay as they are. K6's default |
| K-26 | Whose stones read odd | Isaura Vell's and Nessa Pryce's Charisma, Bram Oxley's Wisdom, with their texts, as drafts. K6's default |
| K-27 | The better stones | The grey stone, 20 copper from the desk; the guild lodestone, free from clerk rank 2 (Senior clerk). K6's default |
| K-28 | Creature plus peril on one tag | The higher level plus 1, capped at 6, as one line (perils 2) |
| K-29 | Which healing items alchemy can make, and their recipes | The table in redesign 20.3; monster remedies stay with tradespeople. Built in 15.3 |
| K-30 | Collegium page prices | 20, 60 and 150 copper for common, uncommon and rare; rare from clerk rank C |
| K-31 | Alchemy spends no segment | Yes |
| K-32 | What the infirmary sees to without an order | Every wound, sickness and fatigue on file that heals and that nothing treats: bed rest, or care where rest does nothing, free, in a bed if one is free. Hidden hurts wait to be filed; the mind's, magical and lasting ones are still ordered. K8's default |
| K-33 | The temple at the counter | 30 copper from the desk; every hurt on file takes half the days it has left, rounded up, once each. K8's default |
| K-34 | Who counts a level lower | Someone hurt, not badly: by the truth on the job, by the file on the form. Badly hurt counts nothing, as before. K8's default |
| K-35 | Training | Free, no booking; the room by the skill's tag, as K6's trials, whose keeper may be refused; any skill, in class or out; one at `skills.max_level` is proven there, not refused. K8's default |
| K-36 | What Mirabel still appraises | A plot's evidence and an old working with no enchantment, as nothing else tells them. K8's default |
| K-37 | The Font, the Circle and the Lantern | They stay, as section 16 has it, though section 13 retires them. K8's default, for David |
| K-38 | What "since the clerk last talked" means | Since the last chat in the hall or scene on their mind: a mark on the adventurer at the event log's length. Only memories learned within `minds.wait_days` count. K9's default |
| K-39 | The kinds, their weights and outcomes | A friend lost 50 (rest), a job gone wrong 40 (keep off its tag, a confession or a lead), a friend hurt 30 (go out with them, or a confession), a falling-out 20 (keep apart), a bad night at dice 10 (work soon); a friend is liking 40. Rumour and item wanted wait for events. K9's default, for David |
| K-40 | Where a scene is played | At the desk, through the story dialog, as "Something on their mind" in the hall; three to six lines with a prompt or two from the clerk, then two or three choices. K9's default |
| K-41 | What each answer does | Request: accept makes the promise, refuse nothing, later back once without later. Confession: thanked or rebuked, the file takes the skill as claimed at its true level, by confession, not proven. Lead: noted or pressed, the sighting goes on the map; waved off, nothing. K9's default, for David |
| K-42 | A scene not heard by closing | Put away; it may come back next morning while it waits. K9's default |
| K-43 | What a count adds | A pack adds `books.pack_adds` (1) and many `books.many_adds` (2), less what the creature's usual group already adds, so a creature usually in a pack adds nothing for a pack and 1 for many, and a swarm creature nothing; an entry's `group` may give its own figure for a count. K5a's default |
| K-44 | What "the whole party" counts | `books.whole_rule`, the puzzle's `everyone`. K5a's default |
| K-45 | The built bestiary against the requirements' | Ids kept; the requirements' fuller names; a creature the quests' facts use keeps its built levels, the rest take the requirements', and the differences are listed for David. K5a's default |
| K-46 | Where the day 56 rule applies | To the month's pool of ordinary jobs, drawn at each month's start: up to the day, only jobs whose creature and peril are common. Plot jobs are never in it. K5a's default |
| K-47 | Scouting and hall talk | Write nothing yet: no custom quest is aimed at a creature, and the hall's talk names none. K5a's default, to build when they can |
| K-48 | The Collegium's page | Bought from a trader whose record sells pages (Magister Quell), while they are at the desk, from the desk budget, for a stamp; a rare page from clerk rank `books.rare_page_rank` 2, Senior clerk, since the clerk's ranks have no C (K-30). K5a's default |
| K-49 | Which entry a traders' part fills | Every entry that lists the part, its line and `books.trader_signs` (1) sign. K5a's default |
| K-50 | When the entry's counting and stake apply | Only with `books.learning`; before it, K5's rule and `puzzle.other_stake` stand. K5a's default |
| K-51 | When a quest's peril counts | Only with `books.learning`: before it, facts that name only a peril are none, and beside a creature the peril adds nothing, so the facts already on in the game play as before. K5a's default |
| K-52 | Where the two books are kept | In the drawer under the desk, after the three ledgers and so beside the tracking book's field notes, opened on the desk top like them. K5b's default |
| K-53 | How a ribbon is used | Clicks alone: in at the pages shown, then turning to them, and out from them; kept in the layout record by the block its pages start with, not a page number. K5b's default |
| K-54 | Which book the dispatch form opens | Either: the form offers both, since the slip cannot say whether the trouble is a creature or a peril. It lies beside the form, a little smaller, over the counter. K5b's default. Superseded by DR-9b (desk build brief, DS6) |
| K-55 | Where the Collegium's page is bought | From the entry's own page, while the trader who copies pages is in town, rather than from a list at the counter. K5b's default |
| K-56 | Whether a part still serves under the glass with the bench on | No: the bench makes the reagent, which is the point of it (two venom sacs distil into one bone meal, where under K3 they were two measures). With the bench off, K3 stands. K10's default, kept on 17 December 2026 |
| K-57 | Which loot is a material, and each one's aspect and dryness | The seventeen hides, parts, salvage and herbs, not the five found pieces the brief's 22 counted; their aspects and dryness as 15.1 lists, drafts. Parts keep the aspect they serve for. Nothing is a dry Water or Soul material, so neither powder can be made. K10's default, kept on 17 December 2026; the aspects and dryness stay drafts in the data. Troll blood is now Body (K-65), and crayfish shell (K-66) and gathered herbs (K-68) are materials too, so there is Water powder; still no Soul powder |
| K-58 | A recipe's need for any aspect | Takes the aspect with the most left, then the first in `data/aspects.json`; the player does not choose. K10's default, kept on 17 December 2026. The antivenom's second powder uses it (David, 17 December 2026) |
| K-59 | What the bench needs on | Reading at the desk, since what it makes are the glass's reagents. K10's default, kept on 17 December 2026 |
| K-60 | What a process yields | One measure of its form: grind, steep and burn turn one material into one, and distil two into one. K10's default, kept on 17 December 2026 |
| K-61 | Which blank lines show as empty lines | Only those the client's facts call for. A hidden hazard's and a road's are not on the slip, and come after the client's lines, so the screen does not tell how many a job has (`tests/test_scramble.gd`). Decided after K10 (10.10); it replaces K5's "every blank line shows empty". Kept on 17 December 2026 |
| K-62 | How the alchemy kit is worked | On a bench board over the hatch: a material dragged from the tray to a tool, or picked and the tool clicked; a full tool clicked works it, an empty one turns the book to its process; a jar clicked makes its reagent, or, if the stocks do not answer it, says what it needs and turns the book to the recipe. What lies in a tool stays while the kit is down. K10's default (15.2), kept on 17 December 2026 |
| K-63 | The book's materials index (requirements 5.3) | Waits. Its line says where the guild first held a material ("from Dunmore's party"), and the stores do not keep where a thing came from; the Alchemy section says what a material is instead. K10's default (15.2), kept on 17 December 2026 |
| K-64 | When the bench goes on | Now, on 17 December 2026, before redesign 20.3's healing items: the reagents alone are worth the bench, though spring water cannot be made there (K-57). K10's default (15.2), kept on 17 December 2026 |
| K-65 | Troll blood's aspect | Body, as redesign 20.1 says, and it serves for Body under the glass, so the two still agree. David, 17 December 2026 (15.3) |
| K-66 | Which material is the dry Water one | Crayfish shell: the river crayfish's part, which the bestiary already names as Water, made a loot item (worth 15, found on jobs for beasts and only with the bench on, serving for Water under the glass). David chose to have one; crayfish shell is K10's default (15.3) |
| K-67 | What the bench's products are worth | What their materials cost and a quarter on top (`items.alchemy_worth_percent`, 125), the reagents' prices included, in place of K-11's. With the bench off, everything keeps its old worth (`value_without`). David, 17 December 2026; the old worth with the bench off is K10's default. "What the materials cost" as the least, the cheapest material each process can take, is K10's default (15.3) |
| K-68 | Gathered herbs as a material | They are one, as redesign 20.4 has it. David, 17 December 2026. Earth, like the rare herbs, and wet, is K10's default (15.3) |
| K-69 | Where the recipes are | In the book of enchantments and the alchemy kit, as the desk redesign settled; it supersedes section 20's "the same book as the bestiary" and "a bench paper beside the reading paper". David, 17 December 2026 (15.3) |

## 18. Pull requests, in order

1. **K0** skills, classes, sheets (data and model, no play change).
2. **K1** the puzzle resolver and the default puzzle, with the balance report.
3. **K7** three segments and the onboarding rewrite (early, because every later playtest needs it).
4. **K4** beats and the guild card.
5. **K2** enchanted items and curses.
6. **K3** reading at the desk.
7. **K10** alchemy.
8. **K5a** the two books' records, the rules and filling in; **K5b** the books on screen.
9. **K6** stones, bouts and trials.
10. **K8** automatic rooms and training.
11. **K9** "on their mind".
12. A cleanup pull request removing the dead fit path once David has played K1 to K10 and the switches have stayed on for a week.

## 19. Done when

David plays a month of The Drive and: every job is a decision he can explain in a sentence; a client's description sends him to the right page of the right book; a death traces to a Blood line he knowingly left short; a day is a few minutes; an item he found is worth reading and the reading is fun; a debrief tells him what happened and why. The balance report for `puzzle` meets 6.6. The cleanup pull request's run of everything (`-- --all --slow`) passes, the golden masters after recording.
