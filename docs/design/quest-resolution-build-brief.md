# Quest Resolution Build Brief: Three Layers (Q1 to Q9)

6 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns `quest-resolution-requirements.md` (draft 3) into work, stage by stage, Q1 to Q9. It was checked against the code at `aeca2dc` (pull request #54), where 1,705 tests pass headless. The code has grown a good deal since draft 3 was written: talents, chemistry, drills, rivals, attributes, expert field skills, named conditions, fatigue, flawed personal kit and armoury kit all feed the fit score today, and none of them is in the requirements' fit formula. Section 4 lists every such difference and how this brief settles it. Where the requirements leave a detail open, this brief decides it and lists the decision in section 17 (B1 onward), so David can overrule it before or during the build. Sections 4 and 15 to 20 are kept in the companion document `quest-resolution-build-decisions.md`.

Requirement IDs in brackets, such as (FIT-7), point at `quest-resolution-requirements.md`. IDs such as CHG-2 or NAV-2 point at `regional-map-requirements.md`.

**Later decision (6 December 2026, David):** equipment is to be stronger and to count at every stage of a quest, without a new equipment system, and with no cap on what a party's gear adds: one item per adventurer is limit enough. Section 5.8 says how; B6, B16 and B32 to B34 record it.

**David's answers (6 December 2026):** he answered decisions B1 to B31 (section 17). All stand, with three changes made here: today's party terms count in every layer, not only the main one (B5; 5.4); shields and armour soak harm (B16; 5.8); and each member carries one thing from the armoury, as today, healing items included (B17; 11.1). The balance targets are confirmed (B31; 6.4). A second round the same day, his answers to the build session's questions and its findings in the code, is B35 to B46; his answers to its three remaining questions are B47 to B49.

---

## 1. What this delivers

When every pull request here is merged:

- **Every quest resolves in three layers**, travel, main and return, each with its own fit and roll, run in order at dispatch and carried from one to the next: injuries, fatigue, items used. A party that fails the road out never reaches the work. A party that finishes the work can still come to grief on the way home, without undoing the job.
- **Roads have a danger rank of their own.** A safe F job at the end of a bad road is a hard trip for greenhorns and an easy one for veterans.
- **The whole party's skills count.** Field skills and attributes are pooled across the party. Every field skill has a job in at least one layer, and some can be negative.
- **Hidden hazards can be spotted before they bite.** Perception, Lore and the specialists find them; covering a hazard's tag handles it. A party that finds a danger it cannot cover decides by temperament whether to push on or turn back, and a heroic member goes on alone if lives are at stake.
- **Trouble can follow a party home.** What follows depends on the job they did and the road they took.
- **Medicine matters.** Eight healing items, lent as the one thing a member carries and used once when someone is hurt, in whichever layer that is; field treatment by the party's Medicine; herbs found on the road; monster remedies from tradespeople.
- **Equipment counts at every stage.** What the clerk lends from the armoury helps on the road out, at the work, against hidden hazards and on the way home, wherever its tag comes up, with no cap. Gear lasts the whole trip; a consumable is spent the first time it helps. Shields and armour take the edge off harm for whoever wears them.
- **The desk keeps a note on each road**, from what debriefs and clients said, with the day it was heard.
- **Misfiled adventurers no longer cost fit;** they grow at half speed until refiled or retrained.
- **Debriefs come in three parts**, the way there, the work and the way home, and say in words when a skill, an item or the road made the difference.
- **A balance tool** runs the roster against the quest list thousands of times and reports what every rule does to success, injury and death, so every number here can be tuned against today's game.

The clerk still never sees a fit score or a roll (CON-1). Everything new reaches the screen as words.

## 2. Where to start

- **Base branch:** the repository's default branch, `claude/pensive-gauss-91me3q`, at `aeca2dc` (pull request #54). Work on a new branch from it for each pull request.
- **Read first:**
  - `quest-resolution-requirements.md` (draft 3; already in `docs/design/`).
  - `quest-resolution-build-decisions.md`, the companion to this brief: the differences from the requirements (section 4), tuning, content to write, decisions B1 to B49, the pull requests, what is left out, and done when.
  - `regional-map-requirements.md` sections 3, 9 and 14 (copy it into `docs/design/` with this brief).
  - `docs/design/full-build-plan.md` section 1.1 (house rules), and `docs/design/character-sheet-build-plan.md` section 13 ("Left for quest resolution").
  - The README's "Rules the brief left open", "Writing a test" and "The golden master".
  - In `sim/`: `simulation.gd` (`dispatch`, `_resolve_party`, `_fit_extras`, `_fit_members`, `_fit_quest`, `_next_roll`, `_maybe_press_on`, `_apply_harm_talents`, `_apply_trip_penalties`, `_arrive_parties`, `_conditions_from_fate`, `debrief`, `_pay_multiplier`, `debug_fit_preview`, `_resolve_search`), `fit.gd`, `outcome.gd`, `party.gd`, `loot.gd`, `field_skills.gd`, `attributes.gd`, `talents.gd`, `chemistry.gd`, `conditions.gd`, `growth.gd`, `debrief.gd`, `debrief_talk.gd`, `onboarding.gd`, `save_file.gd`, `debug_view.gd`, `game_data.gd` (`validate`, `warnings`).
  - In `data/`: `tuning.json` (`fit`, `tiers`, `fatigue`, `field_skills`, `attributes`, `loot`), `items.json`, `quests/`, `cast/`, `classes.json`, `conditions.json`, `traders.json`, `onboarding/`.
  - In `tests/`: `test_fit.gd`, `test_outcome.gd`, `test_kit.gd`, `test_golden_campaigns.gd`, `helpers.gd` (`force_margin`), and `tests/fixtures/tuning_brief.json`.
- **Other work in flight.** Town pull requests 3 to 8 (`town-build-brief.md`) and character sheet pull requests 1 to 6 (`character-sheet-build-plan.md`) are not merged. All of them touch `sim/simulation.gd`; whichever lands second merges the first. Two touch points matter here:
  - Town pull request 3 brings town quests with `distance_days` 0. This brief gives them no road layers (B7), so they need nothing from it.
  - The character sheet plan leaves field skills at 0 to 3 and makes the range tuning (its C4). Q3 here moves `sheet.field_min` to −3. If the sheet plan has not merged when Q3 starts, Q3 adds the key itself.
- **The regional map is not built.** The map's CHG-2 replaces roads with the cells a route crosses, and its ORD-2 asks for map stages M1 to M3 first. This brief does not wait: roads are data now, behind one small interface the map replaces later (B1, section 5.3).

## 3. House rules this work must keep

Section 1.1 of `full-build-plan.md` holds, in full. In particular, and adding what this work needs:

1. `sim/` is plain GDScript with no nodes, testable headless.
2. **Rolls do not move.** The main layer keeps today's single draw from the main generator, `_next_roll()`. Every new draw (travel and return rolls, discovery, push on or turn back, encounters, who gets treated, herbs) comes from a generator of its own, seeded from the simulation seed, the party id and a key, as `_maybe_press_on` does today. Adding a rule never changes a draw another rule makes. Today the main layer's harm also draws from the main generator, a varying number of times; from Q2, with layers on, it moves to a keyed generator of its own, so the main generator gives exactly one draw per dispatch whatever happens on the road (B44).
3. **The switch.** New behaviour sits behind tuning keys (section 15). `tests/fixtures/tuning_brief.json` gets the value that leaves play as it is, so every existing test passes unchanged; new tests turn a rule on through `Helpers.brief_tuning(overrides)`. `data/tuning.json` turns each rule on in the pull request that builds it.
4. **The golden master moves on purpose.** Each pull request that turns a rule on in `data/tuning.json` changes outcomes, so it records `tests/fixtures/golden_campaigns.json` and the year-at-scale fixture again, in the same commit, and says in the pull request which rule moved them. A pull request that only refactors (Q1) leaves both fixtures unchanged, and that is its proof.
5. **No content id in code** (`test_no_content_ids.gd`). Roads, return tables, field skill links, recipes and debrief lines are data. Code reads tags, flags and roles.
6. **New simulation work goes in new files** (section 5.1). `Simulation` gains only thin calls.
7. **The screen reads only the view functions** (`test_ui_allowlist.gd`). No view holds a fit, a roll, a margin, a road layer's tier (beyond B47's one exception), a road's true danger rank or an undiscovered hazard. Hidden values go to `debug_view()`, read only by F3 and tests. A guard test checks it (section 14.6).
8. **What the player is offered depends only on what the clerk knows** (CON-3).
9. **Everything is saved.** Every new field is in `snapshot()` and `from_save()`; each pull request that changes a saved shape adds one step to `SaveFile.steps()`; `save_v1` to `save_v9` must still load.
10. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`. New event types need all three of `EventLog.TYPES`, appraisals and an opener. New reactions need `Reactions.EVENTS` and a default.
11. Tests are GUT tests in `tests/`, run headless. Read the totals; do not trust the exit code.
12. The README is kept current. Design documents and lines use no em or en dashes. Lines are written in the house voice (`dialog-direction-2026-12-04.md`).

## 4. What the code does differently from the requirements

The seventeen differences between draft 3 and the code at `aeca2dc` (R1 to R17), and how this brief settles each, are in section 4 of the companion document `quest-resolution-build-decisions.md`. Read it before starting: the fit score, hazard relief, field skill links, gear and the kit all work differently in the code from what the requirements assumed.

## 5. Shared pieces

Built once, in the stage that first needs them.

### 5.1 New files

| File | Class | Built in | Holds |
| --- | --- | --- | --- |
| `sim/resolver.gd` | `Resolver` | Q1 | Resolving a party: today's single roll moved out of `_resolve_party`, then the layers (Q2). Pure functions over a context (5.2) |
| `sim/layer_fit.gd` | `LayerFit` | Q2 | Each layer's fit, built from `Fit.breakdown`'s terms plus the layer's own (5.4) |
| `sim/roads.gd` | `Roads` | Q2 | The road source, the road rank term, road tags (5.3) |
| `sim/gear.gd` | `Gear` | Q2 | What carried items do in a layer: matching, bonus, cover, soak, consumables spent (5.8). Takes over `Loot.kit_bonus`, `helps_with` and `soak` |
| `sim/pooling.gd` | `Pooling` | Q3 | POL-2 for field skills and attribute modifiers |
| `sim/hazards.gd` | `Hazards` | Q4 | Discovery, the four outcomes, push on or turn back |
| `sim/return_trouble.gd` | `ReturnTrouble` | Q5 | Return encounter chance and draw |
| `sim/medicine.gd` | `Medicine` | Q6 | Field treatment, the kit, item use per layer, herbs, remedies |
| `sim/road_notes.gd` | `RoadNotes` | Q7 | What the desk last heard about each road |
| `tools/balance.gd` | | Q1 | The balance tool (section 6) |

`Simulation` gains thin calls into these. `Fit.breakdown` stays the one place the main layer's terms are added up.

### 5.2 The resolution context and result

`Resolver.resolve(ctx: Dictionary) -> Dictionary`. The context is everything the decision may read, gathered by `Simulation`:

```
{
  "quest": Quest, "members": Array[Adventurer], "kit": Array[String] (item ids),
  "healing": Array[String] (healing item ids carried, Q6),
  "talents": Dictionary (Talents.combine), "extras": Dictionary (_fit_extras),
  "road": Dictionary (Roads.for_quest, Q2), "day": int,
  "seed": int, "party_id": int, "main_roll": int (from _next_roll),
  "onboarding": Onboarding or null, "data": GameData
}
```

The result holds everything `_resolve_party` sets today (`fit`, `roll`, `margin`, `tier`, `fates`, `work_days`, `returns`, `return_day`, `spared`, `soaked`, `pressed_on_by`) plus, with layers on, `layers`: an ordered list, one entry per layer reached:

```
{
  "layer": "travel" | "main" | "return",
  "fit": {...breakdown...}, "roll": int, "margin": int, "tier": {...},
  "hazards": [{"tag", "discovered": bool, "covered": bool, "choice": "" | "pushed_on" | "turned_back",
               "pushed_by": [ids], "held_back": [ids]}],
  "encounter": {} | {"tag", "from": "quest" | "road" | "loot"},
  "harm": {id: fate},           # this layer's new harm, before medicine
  "treated": [{"id", "by": "medicine" | item id, "from": fate, "to": fate}],
  "gear_used": [{"item", "tag", "did": "bonus" | "cover" | "soak", "spent": bool}],   # 5.8
  "found": [item ids],          # herbs
  "days": int,                  # days this layer took
  "skill_notes": [{"skill", "who": [ids], "did": key}]   # for the debrief (Q9)
}
```

`Party` gains `layers: Array[Dictionary]` (saved, `"now"`). `party.tier` stays the main layer's tier. When the party never reached the work, it is the main tier its travel tier counts as (7.4, B45), because memories, relations and the debrief dialog know only the seven main tier names; the travel tier itself is on the layer. `party.fates` stays the final fate of each member after all layers.

### 5.3 Roads

- **Records.** `data/roads/<id>.json`, one per road:

```json
{
  "id": "fenn_road",
  "name": "the Fenn road",
  "danger_rank": "E",
  "tags": ["wilderness"],
  "encounters": [{"tag": "beasts", "weight": 3}, {"tag": "heavy_combat", "weight": 1}],
  "raised_by": [],
  "draft": true
}
```

- **On quests.** Quest records gain `road` (a road id). A quest with `distance_days` 0 needs none. Optional `road_tags` and `return_tags` override the road's `tags` (LAY-7). Missing `road` on a quest with distance falls back to the road named in `tuning.roads.default_by_distance` (one per distance 1, 2, 3), so a quest written before roads still plays. Hazards on the road go in a new list, `road_hazards`: `[{"tag", "layer": "travel" | "return"}]`. `hidden_hazards` stays a list of tags, read in about 49 places, and means the main layer (B9).
- **`Roads.for_quest(quest, data, state) -> Dictionary`**: `{"id", "name", "danger_rank", "tags_out", "tags_back", "encounters"}`, with `danger_rank` raised by any active entry in `raised_by` (section 12). This is the `RoadSource`: when the regional map lands, M1 swaps the body for the cells the route crosses (CHG-2), and nothing else changes.
- **The road rank term** (RD-2): `−road.per_rank_short × max(0, road danger − party's mean true rank)`, using the same mean as `Fit.breakdown`'s rank gap.

### 5.4 Which terms each layer takes

| Term | Travel | Main | Return | From |
| --- | --- | --- | --- | --- |
| Base | `road.base − road.per_day × distance` (the slip's distance, not the days walked; B49) | `fit.base` | as travel | FIT-2 |
| Rank | road rank term (only costs) | `fit.per_rank_gap` both ways, as today | road rank term | FIT-3, RD-2 |
| Coverage | road's `tags_out` | quest's visible tags | road's `tags_back` | FIT-7, FIT-8 |
| Hidden hazards | `road_hazards` for travel | `hidden_hazards` | `road_hazards` for return, plus an encounter | Q4, Q5 |
| Conditions and fatigue (`condition_fit`) | yes | yes, plus harm from the road out (5.5) | yes, plus harm so far (5.5) | today, B38 |
| Morale | yes | yes | yes | today |
| Attributes | Con and Wis pooled (ATR-3) | linked attribute per tag (ATR-4) | Con and Wis pooled | Q3 |
| Field skill effects | Survival +3 per point (SKL-3) | none beyond coverage | Survival | Q3 |
| Party size | yes | yes | yes | today (B5) |
| Misfiled | no | yes, until Q8 removes it | no | today |
| Chemistry, discipline on long jobs, drills, rivals | yes | yes | yes | today (B5) |
| Talents (`Talents.fit_bonus`) | tag bonuses against the road's tags; work-day bonuses as today | as today | as travel | today (B5) |
| Flawed personal kit | yes | yes | yes | today (B5) |
| Armoury kit, no cap | items that help a road tag or a travel hazard | items that help a quest tag or a main hazard | items that help a road tag, a return hazard or what followed them home | 5.8 (B6) |
| Swift bonus | | +3 when travel was Swift | | TIR-1 |

David, 6 December (B5): today's party terms count in every layer. Each is worked out as today and added to every layer's fit; the long-job terms (discipline, the map drill) keep today's condition, the job's work days. A well or badly matched party is therefore helped or hurt three times over, which the balance tool has to show (6.4).

Before Q3 lands, attributes and field skills on the road count nothing, and the main layer keeps today's `attribute_fit`.

### 5.5 Harm across layers

- Each layer draws harm from its tier as today (`Outcome.roll_harm`, with `_harm_weights`), then talents (`_apply_harm_talents`), then shields' and armour's soak (5.8), then medicine (Q6). Harm talents work once in each layer (David; B37): Hold the line, Shield wall and the injury guards, the guards against that layer's tags.
- **Harm carried into the next layer** (B38). Named conditions are only made at arrival, so a layer charges earlier harm directly: −5 for each member hurt so far and −10 for each badly hurt (`harm.carried_hurt`, `harm.carried_badly_hurt`). A badly hurt member is being carried and does not count toward coverage or pools. They still count in the party's mean rank, the item they were lent still counts (someone picks it up), their own armour still soaks for them, and they have no say in pushing on or turning back (B48).
- **Stacking** (B8). A member already hurt who is hurt again becomes badly hurt. A member badly hurt who is harmed again rolls `harm.stacked_death_percent` (20): death, or stays badly hurt. Dead members are out of later layers. The onboarding rail turns any death into badly hurt in week 1, in every layer.
- **Named conditions** are still made at arrival (`_conditions_from_fate`), from each member's final fate, using the tags of the layer where their worst harm happened (road tags for a road layer). Medicine marks (Q6) change heal days at that moment.
- **Fatigue.** Hard going adds `fatigue.hard_going` (20) to the member the layer picks (Con-weighted, ATR-6). The existing per-day fatigue at arrival is unchanged.

### 5.6 Time

- Days out: `distance × (1 − road.speed_per_athletics × pooled Athletics)`, rounded, at least 1 (TIM-1; Athletics from Q3, 0 before). Days back the same.
- Tier days: Hard going +1; the return's Retreat +2. A party turned back on the road is away for the one-way distance, at least 1 day, plus its tier's extra days: none for Turned back, +3 for Ambushed (TIM-2, B39).
- Work days and injury days as today.
- The expected return date the clerk sees is unchanged (TIM-4).

### 5.7 Test helpers

`tests/helpers.gd` gains `force_layer_rolls(sim, {"travel": n, "main": n, "return": n})` and `force_margins(sim, quest_id, ids, {"travel": m, "main": m, "return": m})`, which queue rolls on `Simulation.forced_layer_rolls`. The main roll still comes from `forced_rolls`, so `force_margin` and every existing test work as now. `force_discovery`, `force_push_on` and `force_encounter` queue the other draws the same way.

### 5.8 Gear in every layer

David, 6 December: equipment needs to be stronger, and should be able to count at every stage of a quest without a new equipment system. So items keep the fields they have (`helps`, `bonus`, `soak`, `kind`), each member still carries one thing from the armoury, and one rule does the rest: **wherever a layer asks whether the party is ready for a tag, a carried item that helps that tag answers too.** `sim/gear.gd` holds it.

- **Matching.** An item matches a layer when one of its `helps` tags is among that layer's tags (the road's tags on the road, the quest's visible tags at the work) or its hidden hazards, including whatever follows the party home (Q5).
- **Things with no tag work anywhere** (David, on B6). Some equipment is used whatever the layer: a healing item is used once, when someone is hurt, wherever that happens (section 11), and soak works in any layer.
- **Bonus, with no cap.** Every matching item adds its `bonus` to that layer's fit. Nothing limits the total: one item per adventurer is limit enough (David). `fit.max_armoury_bonus` is not applied with layers on. A party of four that each carry a matching item can add about 30 to one layer, so the balance tool reports gear by itself (6.3).
- **Cover against hidden hazards** (from Q4, B32). When nobody in the party covers a hazard's tag but someone carries an item that helps it, the party counts as covering it at strength 1: undiscovered, it costs −5 and not −10; discovered, it is handled, with no choice to push on or turn back. Gear adds nothing to the chance of discovery: a blade notices nothing. Before Q4, an item that helps a hidden hazard adds its bonus, as today.
- **Not cover for a visible tag.** A visible tag nobody covers still costs its −10, less the item's bonus. `gear.covers_visible_tags` (off) would let an item stand in at strength 1; the balance tool can try it if gear still reads weak.
- **Gear lasts, a consumable is spent** (B33). `kind: "gear"` works in every layer it matches, there and back. `kind: "consumable"` works in the first layer it matches and is then used up. As today, a consumable handed out leaves the armoury at dispatch whether or not it was needed.
- **Shields and armour soak** (B16, B34; David: "I want shields and armor to have soak"). Soak belongs to whoever wears or carries the piece. It takes steps off that person's own harm, never a death, in whichever layer they are first harmed, after talents and before medicine. Each point is good once a trip. It comes from two places, both data that exists today:
  - the armoury's shields (`guild_shield`, `heavy_shield`), for whoever the clerk handed them to. Q2 makes `offer` and `dispatch` keep the member-to-item pairing: today the form drops members who carry nothing, so the carrier is picked by position and can be the wrong person, for a cursed item too (B46);
  - armour and shields on a sheet's `inventory` (nine of the twelve cast list armour, two of them good; two list a shield, counting Dunmore's dented round shield, which is retyped from basic armour to a shield, B41). Those entries gain a `soak` field, read by a new `Adventurer.kit_soak()` beside `kit_fit()`.

  Proposed values, as drafts for David: a shield 1; good armour 1; basic armour 1 that only turns badly hurt into hurt. At most `armour.max_soak_per_member` (2) for one person. The starting six have no kit; they get it with their sheets in Q3 (B36). Until Q6 the surgeon's kit and the healing draught soak as today: once a trip, for the worst hurt.
- **What it did** goes on the layer as `gear_used`, for the debrief (Q9; before then, today's `Debrief.kit_lines`).
- **Flawed kit on a sheet** (`Adventurer.kit_fit`) costs fit in every layer (B5). Adventurers' own weapons are otherwise looks only (section 19).

A worked example: a hidden Undead hazard at the work, a party with no Undead skill, and a lent silvered blade (`bonus` 8). Today it nets −2. Here it nets +3 if they miss the hazard, and +8 with no retreat if they spot it; and if something follows them out, the blade counts again on the way home. Holy water would have done the first and been gone for the second.

---

## 6. Stage Q1: the balance tool

**Covers:** ORD-1 stage 1. **Simulation:** a refactor with no change in play.

### 6.1 What it delivers

A headless tool that plays the roster against the quest list many thousands of times and reports success, injury and death rates, side by side for today's rules and each new rule set. Every later stage is tuned with it before its pull request merges.

### 6.2 The refactor

- Move the body of `_resolve_party` into `Resolver.resolve` (5.2) with no change in behaviour. `_resolve_party` gathers the context, calls it, and copies the result onto the `Party`. `debug_fit_preview` calls the same path.
- Proof: every existing test passes and both golden fixtures are unchanged.

### 6.3 The tool

`godot --headless -s tools/balance.gd --path . -- [options]`

- **Roster.** The starting six and the twelve cast, each played at their true rank and, with `--ranks`, at one rank below and above (their skills unchanged). No relations, chemistry or talents beyond the sheet's own, so results show the rules, not one campaign's history. `--cohesion N` adds a flat chemistry term to every party, since chemistry now counts in every layer (B5).
- **Quests.** Every quest in `data/quests/` and `data/onboarding/quests/`.
- **Parties.** For each quest, four parties built by fixed rules from the roster: **fair** (mean rank equal to the quest's, every visible tag covered, the slip's size), **weak** (one rank short), **strong** (one rank over) and **thin** (fair, but one tag uncovered). Kit: none; with `--kit best`, the one armoury item that helps most; with `--kit full`, a matching item for every member, the most gear can do now that it has no cap (5.8).
- **Runs.** `--runs` seeds per party and quest (default 200). Each run builds a `Resolver` context directly, with no `Simulation`, so 50,000 runs take seconds.
- **Rule sets.** `--rules today,layers` (any list). Each later stage adds its switch to the names the tool knows: `layers` (Q2), `pooling` (Q3), `hazards` (Q4), `return` (Q5), `medicine` (Q6), `misfiled` (Q8), and `all`.
- **Report.** `docs/balance/<date>-<rules>.md` and a matching CSV: for each rule set, by fit band (10 points wide) and by party kind: completed, each tier, at least one hurt, at least one badly hurt, deaths per 100 dispatches, days away, turned back on the road; and for layers, where the failures happened. A short "against today" table at the top shows each figure's change.

### 6.4 Targets

Confirmed by David, 6 December (B31). A rule set passes when, against today:

| Measure | Target |
| --- | --- |
| Fair party, completed | Within 5 points of today |
| Fair party, deaths per 100 dispatches | No more than today plus 0.5 |
| Strong party, completed | At least today's |
| Weak party, deaths per 100 dispatches | No more than 1.5 times today |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | 8% or less |

Reported beside these and not gated: what `--kit best` and `--kit full` add to a fair party's and a weak party's completion and deaths, so David can see how strong gear is and whether it needs a dial turned; and what chemistry at its limit, good and bad (`--cohesion`), does now that it counts three times.

The main risk: three rolls compound. With the draft's bases a fair party that passes the main layer three times in four also has to pass a road layer near 90 twice, and its completion rate falls by several points. Q2 tunes `road.base` and the travel tier boundaries against these targets before its pull request merges, and records the values chosen.

### 6.5 Tests

- `tests/test_resolver.gd`: `Resolver.resolve` on a fixed context gives exactly what `_resolve_party` gave before the move, for every tier, with talents, soak, trip penalties and the onboarding override.
- `tests/test_balance_tool.gd`: the tool's party builder makes the four kinds as defined; two runs with the same options give identical reports.

### 6.6 Done when

Every test passes; both golden fixtures are unchanged; `tools/balance.gd --rules today` writes a report, committed as `docs/balance/baseline.md`.

---

## 7. Stage Q2: three layers and roads

**Covers:** LAY-1 to LAY-9, FIT-1 to FIT-4, FIT-6, FIT-9, RD-1 to RD-3, RD-6 (the road table only), TIR-1 (as changed by CHG-1), TIR-2 to TIR-4, TIM-1 to TIM-4 (speed waits for Q3). **Simulation:** yes.

### 7.1 What it delivers

Every quest with a distance resolves in travel, main and return. Roads have danger ranks. Retrieval quests and "job done, party missing" exist. Fit has no ceiling and a roll of 100 drops a tier.

### 7.2 Simulation

- **The switch.** `resolution.layers` (true in `data/tuning.json`, false in the brief fixture). Off, `Resolver.resolve` is Q1's single roll.
- **Order** (B2). At dispatch, in secret:
  1. **Travel**, if `distance_days` > 0. Its fit (5.4), its roll from the party's generator (`"%d|travel:%d"`), its tier from `tiers_travel` (7.4). Turned back or worse: the party never reaches the work; the quest goes back on the board when they come home; skip to the end.
  2. **Main.** Its fit, the main roll (`main_roll`, today's draw), today's tiers. Then `_maybe_press_on`, talents and harm as now.
  3. **Return**, if `distance_days` > 0 and anyone is alive and the main tier `returns`. Its fit with harm so far counted, its roll (`"%d|return:%d"`), today's tier table (TIR-3). It never undoes a completed main layer (LAY-8), except for a retrieval quest.
- **A roll of 100** (FIT-9) drops the tier one place in every table, after the margin picks it (`roll.max_drops_tier`).
- **No ceiling** (FIT-4). With layers on, `fit.max` is not applied; `fit.min` (5) is.
- **Return tiers** (TIR-3): Retreat on the way home is the long way round, +2 days, one member hurt. Bad failure or worse: loot is lost, and a retrieval quest's item too. Wipe-out on the return: the party does not come home.
- **Retrieval quests** (LAY-8). Quest records gain `retrieve: bool`. A retrieval quest is completed only if its return layer is Costly success or better. Otherwise it fails as a Retreat would, with the return's harm.
- **Job done, party missing** (LAY-9). A non-retrieval quest whose main layer succeeded and whose party does not come home is completed when word comes: `job_done_word_days` (3) after the expected return day, a notice and a new event `job_done_word` ("Word from <client>: the job's done. Nobody's seen the party since.") The quest pays and counts toward that week's quota. The party is missing in the tracking book as any overdue party is. If a rescue is out, the word still comes and the quest pays once; the rescue only brings people home (B40).
- **Days** (5.6). `party.return_day` is the sum of the layers' days and today's extras (injury days, trip penalties, talents' `days_away_less`).
- **Harm** across layers (5.5).
- **Gear** (5.8). Every matching item adds its bonus in every layer it matches, with no cap; a consumable is spent in the first; shields and armour soak for their wearers. Cover against hazards waits for Q4.
- **Party terms in every layer** (B5, 5.4).
- **Onboarding** (B7, B43). A quest with `distance_days` 0 has no road layers, which covers the curated town jobs. Party A and Party B do have a distance, and are built before day 1 by `Onboarding._send_before`, not by the resolver: it writes Smooth travel and return entries into `party.layers` itself and keeps its scripted return day. In week 1 the no-deaths rail applies to every layer's tier, so a road disaster or a wipe-out on the way home still comes home.
- **Loot** stays rolled at the debrief from the main tier (`Loot.roll` is deterministic), and is empty when the return lost it.

### 7.3 Data

- `data/roads/`: about eight roads, written with David as drafts (`"draft": true`). Proposed: the north road (F), the Fenn road (E, Wilderness), the barrow road (D, Undead on the return table), the toll road (D, Negotiation and Heavy combat), the low road (E, Wilderness, marsh), the hill path (D, Wilderness), the river way (F), the old mine track (C, Traps). Names and ranks are for David.
- Every quest in `data/quests/` gains `road` and, where it fits, `retrieve: true`. Hazards that belong on the road go in `road_hazards` (5.3, B9). The session proposes every assignment in one table in the pull request for David to check; the values are marked draft.
- `tuning.roads.default_by_distance`.
- Soak (5.8): on the two shields in `data/items.json`, and a `soak` field on each armour and shield entry in the cast's `inventory`, set out in one table in the pull request for David. Dunmore's dented round shield is retyped as a shield (B41).
- `GameData.validate()`: every `soak` is a whole number of 0 or more; every road's rank is a rank letter; every tag is a known tag; every quest's `road` names a road; every road hazard's `layer` is travel or return.

### 7.4 Tuning (starting values; Q1's tool sets the final ones)

- `road.base` 95, `road.per_day` 5, `road.per_rank_short` 10.
- `tiers_travel`, after CHG-1:

| Id | Name | Min margin | Effect | Counts as (B45) |
| --- | --- | --- | --- | --- |
| `swift` | Swift | 40 | +3 to the main layer's fit | |
| `smooth` | Smooth | 15 | | |
| `hard_going` | Hard going | 0 | +1 day; one member gains `fatigue.hard_going` | |
| `turned_back` | Turned back | −25 | home early, unhurt; quest back on the board | `retreat` |
| `turned_back_hurt` | Turned back hurt | −45 | as above, one member hurt | `retreat` |
| `ambushed` | Ambushed | −65 | one member badly hurt, the rest hurt, +3 days; quest back on the board | `bad_failure` |
| `road_disaster` | Disaster on the road | null | everyone badly hurt; 25% one dies | `disaster` |

  "Counts as" is the main tier whose name the party's memories, relations and debrief lines use for a trip that ended on the road, until Q9 writes lines of its own. Harm, days and pay come from the travel tier.
- **A trip that ended on the road** (B47). The party never saw the work, so its debrief tells nothing of the job: no true rank, no hidden hazards, no party size, and the clerk's rating of the quest is not scored on it. Road tiers bring no loot (the "counts as" tier's loot is not used). Where the screen names an outcome (the debrief, the day log, each member's file history) it uses the road tier's own name, "Turned back"; the "counts as" tier works only behind the scenes.
- The rest of Q2's keys are in section 15.

### 7.5 Screen

- **Tracking book** (TIM-3): each party's line says "on the road out", "at the work" or "on the way home", worked out from the expected dates only, so a slow party never shows itself early.
- **Debrief**: until Q9, today's debrief, plus one sentence for a party that turned back on the road ("We never got there. The Fenn road turned us back.") and one for trouble on the way home. A trip that ended on the road tells nothing of the job and is named by its road tier (B47).
- **The quest slip and the dispatch form** name the road ("By the Fenn road"), nothing about its danger.

### 7.6 Tests

- `tests/test_layers.gd`: order; travel failure skips main and return and puts the quest back on the board; return failure never undoes a completed main layer; a retrieval quest fails on a bad return; harm stacks as 5.5; days add up as 5.6; fit above 100 is kept; a roll of 100 drops a tier in each table; town quests have one layer; chemistry, talents, discipline, drills, rivals, party size and flawed kit count in every layer; a turned-back party's days; harm talents once in each layer; earlier harm charged −5 and −10, and a badly hurt member left out of coverage and pools; the main generator gives one draw per dispatch whatever the road does; the member-to-item pairing survives `offer` and `dispatch`; a trip that ended on the road reveals nothing of the job, brings no loot and is named by its road tier (B47); a badly hurt member keeps their rank, lent item and armour but has no say (B48); with the switch off, everything is as Q1.
- `tests/test_gear.gd`: an item adds its bonus in each layer its tag comes up in and nowhere else; four matching items add all four bonuses, with no cap; a consumable counts once and gear every time; a shield or armour takes a step off its wearer's own harm once a trip, in any layer, and never undoes a death; basic armour only softens badly hurt; the cap for one person; with layers off, the cap of 15 holds as today.
- `tests/test_roads.gd`: road rank term only costs; road tags override; default roads by distance; the validator's checks.
- `tests/test_job_done_word.gd`: the word comes on the right day, pays, counts toward the right week's quota, and the party stays missing.
- `tests/test_onboarding_rails.gd` gains: Party A and B's road layers are Smooth; no death in any layer in week 1.
- Golden fixtures recorded again (house rule 4).

### 7.7 Done when

Played by hand: a three-day quest on a D road sent with an E party comes back turned back, or hurt, more often than a one-day quest on the north road; a C party on the same road does no better than a D party on it. A retrieval quest can be lost on the way home. A party wiped out on the way home after doing the job is reported done by the client three days after it was due. The balance report for `layers` meets the targets in 6.4. Every test passes.

---

## 8. Stage Q3: pooling, field skills and attributes

**Covers:** POL-1 to POL-4, SKL-1 to SKL-9 (discovery parts wait for Q4, SKL-8 for Q5, Medicine for Q6), FIT-7, FIT-8, ATR-1 to ATR-6, TIM-1. **Simulation:** yes.

### 8.1 Simulation

- **Pooling** (POL-2), `Pooling.pool(values: Array[int]) -> int`: the highest plus half the sum of the rest, rounded toward zero, held between `pool.min` and `pool.max`. One function for field skills and attribute modifiers. A member's field skill is `FieldSkills.rating()`, now able to go below 0, and lowered by conditions (POL-4, read from each condition's existing effects).
- **The field skill table.** `data/field_skills.json`, one entry per skill, from SKL-1: `supports` (tag and layers), `softens` (tags), `discovers` (tags and points, Q4), `road_fit_per_point` (Survival 3), `speed` (Athletics), `friction`, `loot`, `morale_per_road_layer`, `medicine` and `encounters` (read by later stages). `FieldSkills.TAGS` and expert relief retire (B12).
- **Coverage** (FIT-7). A covered tag's strength is the best quest skill plus the pooled rating of the field skill that supports it in this layer (the better of two), capped at `fit.field_bonus_cap` (3); a negative pool lowers it but never below 1.
- **Softening** (FIT-8). An uncovered tag's −10 is cut by `fit.gap_softened_percent` (40) when the party pools 2 in a skill that softens it, by 60 at 3. Nothing softens Arcane or Flying (SKL-2).
- **Attributes** (ATR-2 to ATR-5). Each member's modifier is (score − 10) ÷ 2, rounded toward zero, the same function the character sheet uses. Pooled, each term capped at `attribute.term_cap` (4), each layer's total at `attribute.layer_cap` (8). Road layers: Constitution and Wisdom. Main: each visible tag's linked attribute (Strength for Heavy combat, Constitution for Wilderness, Charisma for Negotiation, the casting attribute of the true class for Arcane, Wisdom for Undead and Beasts, Dexterity for Traps and Flying). `Attributes.fit_bonus` retires (B11).
- **Who is hurt** (ATR-6): `_harm_weights` gains a weight for low Constitution.
- **Survival** adds `road.survival_per_point` per pooled point to both road layers (SKL-3).
- **Speed** (TIM-1, 5.6) from pooled Athletics.
- **Persuasion** (SKL-5): negative chemistry between members is cut by a third per pooled point (never turning positive), inside `Chemistry.party_cohesion`; at 2 or more the low-morale penalty is halved.
- **Deception** (SKL-6): when the main layer succeeds, +10 per pooled point to the chance of one extra piece of loot, drawn with loot's own generator; at 3, a Triumph's loot is a step better (`fine` wear).
- **Lore** (SKL-7): each member gains morale per pooled point for each road layer completed, applied at arrival.
- **Negative pools** in a discovery skill work in reverse once Q4 reads them (SKL-9).

### 8.2 Data

- `sheet.field_min` −3 (B28), but **the cast is not re-rated** (David; B35). Every field skill on the twelve sheets stays as it is; negatives come from conditions (POL-4) and from sheets written later. Hob keeps his trip penalty, his `old_knees` and Athletics 1: they may work against each other, and that is fine (B42).
- **The starting six get sheets** (B36): field skills, attributes and kit with armour, proposed by class in one table in the pull request, marked draft. The default attribute score moves from 12 to 10, so a missing score counts as zero under ATR-2.
- **Perception is not scarce for now** (David, 6 December; B35). With the cast as rated, POL-2 pools Perception to 3 in every cast party of three and in 74% of pairs, so HAZ-4 (Perception wanted everywhere and too scarce for that) does not hold. David is content with that at this stage of development: POL-2 stays as written, and scarcity can be looked at again later. Lore reaches 3 in 87% of threes and Athletics in 77%.
- `data/field_skills.json`, validated: every tag known, every layer one of the three.
- Tuning: section 15.

### 8.3 Screen

Nothing new. Negative ratings show on the character sheet once the sheet plan's range allows them; the sheet already shows the modifier quests use.

### 8.4 Tests

- `tests/test_pooling.gd`: POL-3's table, row by row; the hold at ±3; conditions lowering a member's rating lower the pool.
- `tests/test_field_skill_effects.gd`: each SKL row: coverage bonus, softening (and none for Arcane and Flying), Survival on the road, speed, friction, loot, morale.
- `tests/test_layer_attributes.gd`: ATR-2's rounding; each tag's attribute; the caps; harm weighted by Constitution.
- Golden fixtures recorded again.

### 8.5 Done when

A party with a Survival expert and a helper crosses rough roads visibly better in the balance report; a party carrying someone with Athletics −2 comes home later; a thin party with a Locks and devices expert loses less on an uncovered Traps tag. The `pooling` report meets 6.4's targets. Every test passes.

---

## 9. Stage Q4: hidden hazards and pushing on

**Covers:** HAZ-1 to HAZ-4, SKL discovery parts, SKL-9, TMP-1 to TMP-5. **Simulation:** yes.

### 9.1 Simulation

- **Discovery** (HAZ-2), rolled at the start of the hazard's layer from the party's generator (`"%d|discover:%d:%s"`):

```
chance = (20 + 10 per strength point above 1, if the party covers the tag)
       + Perception: 10 / 40 / 75 at a pooled 1 / 2 / 3
       + Lore: 5 per pooled point
       + Animal handling: 15 per pooled point, Wilderness and Beasts
       + Locks and devices: 15 per pooled point, Traps, Arcane and Undead
       + a talent's hazard relief for the tag, as points (B10)
       held at hazard.discover_max (95)
```

  A negative pool takes points off (SKL-9). The links and points are read from `data/field_skills.json`.
- **Outcomes** (HAZ-3), each a fit term on the layer:

| Discovered | Covered | Term | Note |
| --- | --- | --- | --- |
| Yes | Yes | 0 | Handled |
| Yes | No | Push on: −5; turn back: the layer ends | 9.2 |
| No | Yes | −5 / −3 / −1 by strength 1 / 2 / 3+ | |
| No | No | −10 | As today |

- **Gear counts as cover** (5.8, B32). When nobody covers a hazard's tag but someone carries an item that helps it, the Covered column reads Yes at strength 1: −5 undiscovered, handled when discovered. The item's bonus still counts. Gear adds nothing to the discovery chance.
- **Push on or turn back** (9.2) for each discovered hazard that neither skill nor gear covers, before the layer's roll.
- **Expert relief and Wisdom relief retire** (B10). `_fit_extras` no longer builds `hazard_relief`.

### 9.2 Pushing on

- Each member's lean (TMP-3): the average of Courage and Ambition, less a quarter of Discipline, held 0 to 100. The party's lean is the mean, plus `temperament.heroic_bonus` (20) for each heroic member. That is the chance to push on, drawn from `"%d|push:%d:%s"`.
- **Heroic** (TMP-4). `heroic: true` on a sheet, or for generated adventurers when Courage and Empathy are both 75 or more. A quest has people at risk when its record says `"at_risk": true` (a missing child, a besieged farm). With people at risk, a heroic member pushes on whatever the party's roll. If the party would have turned back, each other member decides by their own lean whether to follow.
- **Splitting.** Those who turned back come home safe (the travel layer's Turned back, the main layer's safe Retreat, with no harm). Those who went on carry on as the party, with the fit of the members who remain.
- **Turning back** in the main layer is a safe Retreat: the quest goes back on the board, nobody is hurt (HAZ-3). In the travel layer it is Turned back. In the return layer they take the long way round: +2 days, no harm.
- **What it leaves behind** (TMP-5). Who pushed on, who held back, and why, goes on the layer (5.2), into the debrief (Q9; before then, one line), and into memory: a new event type `pushed_on` with roles `led`, `followed`, `held_back`. Appraisals make leaving someone behind sting for those who held back, and following someone into harm sting for those who followed. Reactions use the existing `Reactions` path.
- `_maybe_press_on` stays for a main-layer Retreat (B13), and a heroic member with people at risk always presses on from it.

### 9.3 Data

- Cast sheets: the session proposes `heroic` for the cast where it fits their history, marked draft. Tamsin is the obvious first candidate (Empathy 85, the sluice gate).
- Quest records: `at_risk` where a person is in danger, proposed in the pull request for David.
- Tuning: the `hazard.*` and `temperament.*` keys in section 15, and `resolution.hazards`.

### 9.4 Tests

- `tests/test_discovery.gd`: each term of the chance; the cap; negative pools; a party with neither coverage nor a noticing skill never discovers; gear covering a hazard nobody is skilled in (−5 undiscovered, handled and no choice when discovered) and adding nothing to the chance.
- `tests/test_push_on.gd`: the lean; the heroic bonus; a heroic member with people at risk goes on alone and the rest follow by lean; a split party's fit; turning back in each layer; the `pushed_on` event and its memories.
- Golden fixtures recorded again.

### 9.5 Done when

Sending Nessa (Perception 2, Lore 3) with a party onto a quest with an Undead hazard visibly softens it in the balance report; a cautious party that finds a hazard it cannot cover often comes home safe with the quest back on the board; the same party lent a silvered blade deals with a discovered Undead hazard and carries on; a heroic member on an at-risk quest goes on even when the rest turn back, and those who held back remember it. Every test passes.

---

## 10. Stage Q5: trouble on the way home

**Covers:** RET-1 to RET-5, SKL-8, RD-6. **Simulation:** yes.

### 10.1 Simulation

- **Chance** (RET-2), before the return layer's fit, from `"%d|encounter:%d"`:

```
return.encounter_base (25)
+ 5 per day of distance
+ 5 per rank the road's danger is above the quest's rank
+ by main tier: Triumph −10, Clean 0, Costly +10, Retreat +20
+ 10 if carrying a retrieved item or notable loot (B21)
− 10 per pooled point of Stealth
held 0 to 90
```

- **What follows** (RET-3). Drawn from the quest's own tags through `data/return_trouble.json`, plus the road's `encounters` when the road outranks the quest (RD-6), plus "bandits on the road" when carrying. The draw becomes a hidden hazard of the return layer with that tag, and goes through discovery and push on or turn back like any other (RET-4).
- **Notable loot**: the main tier's loot, rolled now with `Loot.roll`'s own seed, is worth at least `return.notable_loot_value` (60 copper).

### 10.2 Data

`data/return_trouble.json`: RET-3's table, one entry per quest tag, each with a hazard line for the debrief and a weight. Threat entries are a list any later system can add to (RET-5); none yet. Tuning: every `return.*` key in requirements section 17, `return.notable_loot_value`, `resolution.return`.

### 10.3 Tests

`tests/test_return_trouble.gd`: each term of the chance and the hold; the tag drawn from the quest, the road, or loot; an encounter goes through discovery; Stealth lowers it; nothing follows a party whose main layer did not reach the work. Golden fixtures recorded again.

### 10.4 Done when

In the balance report, parties coming home with loot from C jobs meet trouble more often than those coming home from an F job, and a stealthy party meets less. Every test passes.

---

## 11. Stage Q6: medicine and the kit

**Covers:** MED-1 to MED-9, SKL Medicine. **Simulation:** yes. Two pull requests: Q6a (the kit, field treatment, the eight items but monster remedies, herbs) and Q6b (monster remedies).

### 11.1 Simulation (Q6a)

- **The kit** (B17; David: as today). Each member carries one thing from the armoury, as today, and a healing item is one of the things it can be: lending a draught means not lending a blade. Nobody carries healing items of their own. A healing item handed out leaves the armoury at dispatch, as consumables do today. Herbs found on the road are extra.
- **Use** (MED-3, MED-6). At the end of each layer, after harm and talents: field treatment by pooled Medicine (MED-2), on one member (two at Medicine 3), then one item on one member (`kit.uses_per_layer`). Who chooses: the member with the best Medicine, or the most hurt if nobody has any. They treat the worst hurt first. A temple blessing is not chosen: it works by itself when someone would die, and is spent.
- **Field treatment** (MED-2):
  - Medicine 1: anyone hurt is marked `dressed` (their heal days are halved at arrival).
  - Medicine 2: one badly hurt member becomes hurt, or one hurt member is healed.
  - Medicine 3: as 2 on two members, and once per quest a member who would die has `medicine.save_life_percent` (25) to come home badly hurt instead.
- **Items** (MED-4). With Medicine 1 or more in the party, the stronger effect:

| Item | Effect | With Medicine 1+ |
| --- | --- | --- |
| Field dressings | `dressed` | One hurt member healed |
| Splints and salve | One hurt member healed | One badly hurt member healed |
| Healing draught | One badly hurt member becomes hurt | One badly hurt member healed |
| Temple blessing | A death becomes badly hurt, once | The same |
| Gathered herbs | As field dressings | As field dressings, doubled |
| Restorative tea | Takes `fatigue.hard_going` off one member | Takes it off two |
| Antidote and purging salts | A poisoning or sickness condition gained this trip heals in half the time (B19) | Not gained at all |

- **Herbs** (MED-5): a party pooling Survival 2 or more on a road layer with the Wilderness tag finds one bundle, used or carried home. Herbs carried home spoil after `herbs.spoil_days`.
- **Healing leaves soak** (B16). The surgeon's kit becomes gear that gives its carrier's party +1 pooled Medicine (`medicine_bonus: 1`), and the old healing draught record becomes MED-4's draught, so neither soaks any more. Soak itself stays, for shields and armour (5.8). A Medicine expert's day off healing (today's `has_medic`) is replaced by MED-2.
- **What was used** (MED-9) goes on each layer's `treated` list and the dispatch record, for the debrief and the armoury's accounts.

### 11.2 Monster remedies (Q6b)

- `data/remedies/<id>.json`: `{"id", "part": item id, "maker": trader id, "cost", "effect", "with_medicine", "side_effect": {"condition" or "mark", "percent"}}`. Two to start: troll-blood salve (regrows a lost finger, leaves a mark) and wyvern-gall tonic (a badly hurt member healed, with a chance of `shaken`).
- A remedy appears in a trader's goods only once the guild holds the part (MED-8): the trader offers to make it when they visit and see the part in the cellar.
- Used like any healing item, after the others.

### 11.3 Data

- `data/items.json`: the new items with `kind: "healing"`, `heals` (the effect key), `heals_with_medicine`, and value as MED-4 (field dressings 2, splints and salve 8, healing draught 40, temple blessing 100, tea 1, antidote 15, herbs 0). The starting armoury gains a few of the cheap ones.
- Where each can be bought: general store, apothecary, temple, the Infirmary (from `traders.json` and staff records), so the clerk can stock the armoury.
- Tuning: `kit.uses_per_layer`, `medicine.save_life_percent`, `herbs.survival_needed`, `herbs.spoil_days`, `resolution.medicine`.

### 11.4 Screen

- **The dispatch form**: unchanged. Each member carries one thing, and healing items are among the things to pick.
- **The armoury**: healing items have their own shelf, and what came back used is gone from it.
- **The debrief**: before Q9, one line for each item used ("We used the last draught on Tamsin at the ford").

### 11.5 Tests

`tests/test_medicine.gd` (each Medicine level; each item with and without Medicine; the blessing's moment; one use per layer; who chooses; herbs found and spoiling; one thing per member, healing items included), `tests/test_remedies.gd` (a remedy offered only after its part is held; its side effect), `tests/test_kit.gd` updated for soak moving from healing items to shields and armour. Golden fixtures recorded again.

### 11.6 Done when

A party with a Medicine 2 member and two members carrying draughts comes home from a bad job with fewer badly hurt than one without, in the balance report and by hand; the dispatch record shows what was used. Every test passes.

---

## 12. Stage Q7: what the desk knows of the roads

**Covers:** RD-4, RD-5, DEB-5, RET-5's hook. **Simulation:** yes. The regional map is not built, so this stage keeps the desk's knowledge in a ledger the map later turns into markers (B22).

### 12.1 Simulation

- `RoadNotes`: for each road the desk has heard of, `{"words", "heard_day", "source"}`. Updated after a debrief from what the party says of the road (Q9 writes the words; before then, a line from the road's tier: "quiet", "hard going", "wolves in daylight"); from a client who mentions it at the desk; from a tradesperson's talk.
- **Threats raise danger** (RD-4). A road's `raised_by` holds `{"source", "by": ranks, "from_day"}` entries. `Roads.for_quest` adds them. No threat system pushes entries yet; a test pushes one by hand to show it works.
- The clerk never sees a danger rank (RD-5). A road can have grown worse since it was last heard of.

### 12.2 Screen

- **The tracking book** gains a "Roads" page: each road with the desk's last words on it and the day they were heard, in the clerk's hand.
- **The dispatch form** shows the road's last note under its name ("The Fenn road: wolves in daylight, heard day 12").

### 12.3 Tests

`tests/test_road_notes.gd`: a debrief updates the note; a client's mention does; the page shows only what was heard; a `raised_by` entry raises the road's danger; no view holds a danger rank.

### 12.4 Done when

After a party comes back from a bad road, its page and the dispatch form say so, with the day; a road nobody has been down shows nothing. Every test passes.

---

## 13. Stage Q8: misfiled growth

**Covers:** MIS-1 to MIS-3, FIT-5. **Simulation:** yes. Can be built any time after Q3.

### 13.1 Simulation

- **The fit penalty goes** (FIT-5): `fit.per_misfiled_member` becomes 0 in `data/tuning.json` in this pull request and no earlier (B14).
- **Growth halves** while misfiled (MIS-1): the ranks between true rank and potential halved, rounded down; growth speed one step slower (fast to steady, steady to slow, slow to half of slow); attribute growth percentages halved. `Growth` reads `is_misfiled()`. Refiling, or retraining into the class on file, restores all of it at once (MIS-2).
- **Signs** (MIS-3): the yard log says they have stopped coming on, the character sheet's tests sit against the Class column, and the Font says the family and then the class, as the character sheet plan built (its 5.8).

### 13.2 Tests

`tests/test_misfiled_growth.gd`: Bram's ceiling stops at D while misfiled and returns to C when refiled; growth speed; attribute growth; no fit cost; the yard log line. Golden fixtures recorded again.

---

## 14. Stage Q9: three-part debriefs

**Covers:** DEB-1 to DEB-5. **Simulation:** words only.

### 14.1 What it delivers

A debrief tells the way there, the work and the way home, one part for each layer the party reached, and says in words when a skill, an item, a choice or the road made the difference.

### 14.2 How

- `Debrief.build` reads `party.layers` and writes three parts. Each part draws on the layer's `skill_notes`, `hazards`, `encounter`, `treated` and `found`, and on the speaker's sheet history where a line asks for it ("Hal had the lock open before the second bolt fired"; "Bram saw to Linna's leg on the road").
- **Skill notes.** Each stage records, as it decides, which member's skill made a difference: the top contributor to a pooled rating that changed the tier band, the one who discovered a hazard, the one who treated someone, the one who found herbs, the one whose Athletics slowed the party.
- **Discovered hazards** are told as a story of noticing; undiscovered ones as a surprise, with the tag's `hazard_line` (DEB-3).
- **Gear** in words, from each layer's `gear_used`: what earned its keep and where, what was used up, what was never needed (today's `Debrief.kit_lines`, told layer by layer).
- **The road** in words (DEB-5), which also writes the road's note (Q7).
- **Who pushed on and who held back**, each in their own voice.
- Lines live in `data/reports/debrief_layers.json`: one bank per kind of note, with `{name}`, `{skill}`, `{item}`, `{road}` and the like, several lines each. Written in the house voice, marked draft.
- The debrief's questions (`debrief_talk.gd`) gain "How was the road?" and "Did anyone see it coming?", each answered from the layer, by whoever saw it, coloured by honesty as answers are today.

### 14.3 Tests

`tests/test_debrief_layers.gd`: a party that turned back on the road has one part; a full trip has three; each kind of note appears when its event happened and never when it did not; no line names a fit, a roll or a rank the clerk has not certified; the new questions answer from the right layer.

### 14.4 Done when

Played by hand: a debrief from a three-day quest says how the road was, who spotted the trap, who patched whom with what, and what followed them home, in three short parts. Every test passes.

### 14.5 The README and documents (with Q9)

The status table, "How quests are decided" rewritten for the layers, "Project layout" for the new files, "Rules the brief left open" with section 17's decisions, `docs/content/` templates for a road, a return-trouble entry and a remedy.

### 14.6 The guard test (from Q2, extended each stage)

`tests/test_resolution_hidden.gd`: with every rule on, no key of `view()`, `file_view()`, the tracking book's part of `view()`, the dispatch rows or `debrief_view()` holds a fit, a roll, a margin, a road layer's tier id or name, a road's danger rank or an undiscovered hazard's tag, in numbers or in words. The main tier's name shows as it does today, and a trip that ended on the road shows its road tier's name (B47); the travel and return tiers of a trip that reached the work are never named, only told in words. A party that turned back on the road reveals no true rank, hidden hazard or party size.

---

## 15 to 20. Tuning, content, decisions, pull requests, scope and done when

These sections are in the companion document `quest-resolution-build-decisions.md`, under the same numbers: section 15 (every new tuning key, with the value the brief fixture holds), section 16 (the content to write, by stage), section 17 (decisions B1 to B49), section 18 (the ten pull requests, in order), section 19 (what is not in this brief) and section 20 (done when). It travels with this brief; both belong in `docs/design/`.
