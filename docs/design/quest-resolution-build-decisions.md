# Quest Resolution Build Brief: Differences, Tuning, Decisions and Scope

6 December 2026. The companion to `quest-resolution-build-brief.md`, holding its sections 4 and 15 to 20 under their own numbers, so every reference in the brief (such as "section 15", "R2" or "B6") points here. Section numbers such as 5.8 or 6.4 point back at the brief.

---

## 4. What the code does differently from the requirements, and how this brief settles it

| # | The requirements assumed | The code at `aeca2dc` | This brief |
| --- | --- | --- | --- |
| R1 | Fit is base, rank, coverage, hazards, hurt members, morale, attributes and field skills (FIT-1) | `Fit.breakdown` also adds party size, named conditions and fatigue (`condition_fit`), the misfiled penalty, chemistry (`cohesion`), talents (`talent_fit`), discipline on long jobs, attributes (Dex for Traps, Int for Arcane), flawed personal kit (`kit`), armoury kit (`armoury`, capped at 15), drills and rivals (`bonus`) | Every term counts in every layer (B5; David, 6 December), read against that layer's own tags where it has tags (5.4). Only the misfiled penalty stays in the main layer, until Q8 removes it. Attributes are replaced by ATR-2 to ATR-5 in Q3 (B11) |
| R2 | Gear is looks only (staging EQP-5) | Armoury gear lent at dispatch adds its `bonus` when its `helps` tag is among the quest's tags or hidden hazards. Personal kit with a `fit` field (Tamsin's militia sword, −5) costs fit. Surgeon's kit and healing draughts `soak` harm | All three stay, and one rule makes gear stronger (5.8; David, 6 December): a carried item counts in every layer its tag comes up in, with no cap (`fit.max_armoury_bonus` is not applied with layers on), and from Q4 counts as cover against hidden hazards (B6, B32 to B34). The surgeon's kit and the draught leave soak for the medicine kit in Q6; shields and armour soak instead, both the armoury's shields and the armour and shields already listed on the cast's sheets (B16). Adventurers' own weapons stay looks only (section 19) |
| R3 | Hidden hazards cost −10 unless discovered (HAZ-3) | A hidden hazard costs −10, less a percent of relief from talents, from an expert (`field_skills.expert_at`) in the matching field skill, and from Wisdom | Q4 replaces percent relief with discovery. A talent's relief becomes discovery points; expert and Wisdom relief retire, replaced by SKL-1 discovery and ATR-3 (B10) |
| R4 | Field skill links as in SKL-1 | `FieldSkills.TAGS` links skills to tags for expert relief only, with different links (Athletics to Heavy combat, Perception to Flying). Stealth does nothing. A Medicine expert heals a day sooner | Q3 replaces it with `data/field_skills.json`, written from SKL-1 (B12). The Medicine day off stays until Q6, then folds into MED-2 |
| R5 | Pushing on is decided by temperament for discovered hazards (TMP) | `_maybe_press_on` turns a main-layer Retreat into a Costly success by the bravest member's courage, and someone is badly hurt | Both stay, for different things: `_maybe_press_on` for a Retreat at the work, the TMP lean for a discovered uncovered hazard. A heroic member presses on from a Retreat whenever people are at risk (B13) |
| R6 | The conditions model is still to come (MED-7) | Built: 49 named conditions, fatigue points with bands, `exhaustion` at 100 | Tea and antidotes are built in full in Q6 (B19). "Tired" is fatigue points, not a condition |
| R7 | Growth and training are still to come (ORD-1 stage 8) | Built (rooms stage 5) | Q8 can be built now. The misfiled fit penalty is removed in Q8, not Q3, so misfiling is never free (B14) |
| R8 | Field skills run −3 to 3 (POL-3) | 0 to 3 on every sheet; David kept 0 to 3 on 6 December, with −3 to 3 left for quest resolution | Q3 moves the range to −3 to 3 (B28). The cast is not re-rated (B35), so negatives come from conditions and from sheets written later |
| R9 | Roads live in `data/roads.json`, then on the regional map | No roads. Quests have `distance_days` 1 to 3 and empty `place` | Roads are one record per file in `data/roads/` (the content rule), read through a `RoadSource` the map replaces (B1) |
| R10 | One roll per quest today; the outcome decided at dispatch | `_resolve_party` decides everything at dispatch, in secret: tier, harm, talents, soak, trip penalties, days away | All three layers are decided at dispatch too, in order, and stored on the party (B2) |
| R11 | Fit has no upper limit (FIT-4) | `fit.max` is 95 | With layers on, there is no maximum; the floor of 5 stays (B29) |
| R12 | A roll of 100 drops a tier (FIT-9) | Not built | Built in Q2, for every layer table |
| R13 | Nothing on onboarding | The tutorial fixes some tiers (`Onboarding.tier_of`), keeps curated jobs gentle, and stops deaths in week 1 | Curated town jobs have no road layers (B7). Party A and Party B have a distance and are built by `Onboarding._send_before`, not the resolver, so it writes their Smooth road layers itself (B43); the no-deaths rail covers every layer |
| R14 | Search parties are not mentioned | `_resolve_search` rolls once for news runs and rescues | Searches keep their single roll in this brief (B23) |
| R15 | Pay by tier | `_pay_multiplier` reads the tier, with talents (`costly_pays_full`) | Pay follows the main layer's tier. Only a retrieval quest's pay depends on the return (B25) |
| R16 | The party's best quest skill per tag, with a field skill bonus (FIT-7) | Coverage uses each member's `effective_skills()`, best in the party | Unchanged, plus FIT-7's field bonus in Q3 |
| R17 | Each member carries two healing items of their own, and the clerk lends more (MED-6) | Each adventurer carries one thing from the armoury, of any kind. Nobody carries healing items of their own | Stays as today: one thing each, healing items included (B17; David, 6 December) |

## 15. Tuning

Every new key, its starting value, and the value the brief fixture holds so existing tests do not move.

| Key | Game | Brief fixture | Stage |
| --- | --- | --- | --- |
| `resolution.layers` | true | false | Q2 |
| `resolution.pooling`, `resolution.hazards`, `resolution.return`, `resolution.medicine`, `resolution.misfiled` | true | false | Q3 to Q6, Q8 |
| `road.base`, `road.per_day`, `road.per_rank_short` | 95, 5, 10 (Q1 sets); Q2 chose 105, 5, 10 | same | Q2 |
| `roads.default_by_distance` | three road ids | same | Q2 |
| `tiers_travel` | 7.4; Q2 chose Swift from a margin of 30, adding 10 at the work | same | Q2 |
| `roll.max_drops_tier` | true | false | Q2 |
| `harm.stacked_death_percent` | 20 | same | Q2 |
| `harm.carried_hurt`, `harm.carried_badly_hurt` | −5, −10 | same | Q2 |
| The default attribute score, for a sheet with none: Q3 names it `attributes.default_score` | 10 | 12 | Q3 |
| `job_done_word_days` | 3 | same | Q2 |
| `travel.swift_bonus` | 3; Q2 keeps it as Swift's own `main_bonus` in `tiers_travel` instead | same | Q2 |
| `fatigue.hard_going` | 20 | same | Q2 |
| `pool.min`, `pool.max` | −3, 3 | same | Q3 |
| `pool.base_shift`, added by Q3: what pooling takes off every layer's fit, so the new terms do not lift every party | Q3 chose −7 | same | Q3 |
| `sheet.field_min` | −3 | 0 | Q3 |
| `fit.field_bonus_cap` | 3 | same | Q3 |
| `fit.gap_softened_percent`, `fit.gap_softened_percent_at_3` | 40, 60 | same | Q3 |
| `attribute.term_cap`, `attribute.layer_cap`: Q3 keeps them in the existing `attributes` section, as `attributes.term_cap` and `attributes.layer_cap` | 4, 8 | same | Q3 |
| `harm.weight_per_con_point`, added by Q3: what each point of Constitution modifier takes off the weight of being the one hurt (ATR-6) | 10 | same | Q3 |
| `road.survival_per_point`, `road.speed_per_athletics` | 3, 0.15 | same | Q3 |
| `persuasion.friction_cut_per_point` | 0.333 | same | Q3 |
| `persuasion.steadies_morale_at`, added by Q3: the pooled Persuasion that halves the low-morale penalty | 2 | same | Q3 |
| `deception.loot_chance_per_point` | 10 | same | Q3 |
| `deception.better_loot_at`, added by Q3: the pooled Deception from which a Triumph's loot is a step better | 3 | same | Q3 |
| `lore.morale_per_point_per_road_layer` | 1 | same | Q3 |
| `hazard.*` | requirements section 17 | same | Q4 |
| `temperament.discipline_weight`, `.heroic_bonus`, `.heroic_courage`, `.heroic_empathy` | 0.25, 20, 75, 75; Q4 chose 0.1 for the weight | same | Q4 |
| `hazard.base_shift`, added by Q4: what every layer's fit gets back with hidden hazards on, since a party that turns back completes nothing | Q4 chose 3 | same | Q4 |
| `return.*` | requirements section 17; Q5 chose 20 for `return.encounter_carrying` and −5 for `return.encounter_per_stealth` | same | Q5 |
| `return.notable_loot_value` | 60 | same | Q5 |
| `kit.uses_per_layer` | 1 | same | Q6 |
| `armour.max_soak_per_member` | 2 | same | Q2 |
| `medicine.save_life_percent` | 25 | same | Q6 |
| `herbs.survival_needed`, `herbs.spoil_days` | 2, 7 | same | Q6 |
| `fit.per_misfiled_member` | −5, counted only with `resolution.misfiled` off: Q8 turns the penalty off with the switch rather than setting 0 here, so `today` and a game with the switch off play as before (QR61) | 0 | Q8 |
| `fit.max_armoury_bonus` | 15, not applied with layers on (5.8) | 15, applied | Q2 |
| `gear.covers_visible_tags` | false | false | Q4 |

Only the switches, `roll.max_drops_tier`, `sheet.field_min` and the misfiled penalty differ between the two files; everything else, the end of the armoury cap included, sits behind a switch.

Q2's values were chosen with the balance tool against the targets in the brief's 6.4 (`docs/balance/q2-layers.md`). With the draft's `road.base` of 95 a fair party was turned back on an easy road one time in nine, and the roll of 100 alone added 0.7 deaths per 100 fair dispatches, mostly a Retreat dropped to a Bad failure. A base of 105 keeps the road a real risk for a party short of its rank; a Swift road out, reached more often and worth more at the work, gives back what the roll of 100 takes.

Q3's values were chosen the same way (`docs/balance/q3-pooling.md`). Pooling adds three terms to every layer: field skills raise a covered tag's strength and soften gaps at the work, Survival adds on the road, and attributes add on both. With nothing taken off, a fair party completed 87% of the time against today's 77%, outside the 5 points 6.4 allows, so `pool.base_shift` takes 7 off every layer's fit while pooling is on. From −7 to −9 every target is met; −7 leaves the most room on both a fair party's completion and its deaths, and a strong party still completes more often than today. Weighting harm by Constitution moves deaths by less than the runs' own spread (fair deaths 1.7 per 100 at a weight of 0, 5 and 10 a point at −8), so it stays at 10, where a member at +3 is hurt about half as often as one at −3.

The report's field skill checks (8.5) play the same parties with the same rolls with a skill and without. On roads that ask for Wilderness, a Survival expert and a helper cut fair parties turned back from 8.3% to 1.5% and lift completed from 76% to 89%. A Locks and devices expert in a thin party with Traps uncovered, with nothing else softening it, lifts completed from 67% to 72% and cuts deaths from 5.6 to 3.0 per 100. Someone at Athletics −2 beside members at 0 pools to −1, which adds a day each way only on a road of four days or more: their party is home later there, and by 0.1 days on average. That is pooling working as written (the others carry them); if a slow member should hold the party back more, the speed rule is the place to change, not the pool.

Q4's values were chosen the same way (`docs/balance/q4-hazards.md`). Hidden hazards take nothing away from a party's fit on average: a hazard the party covers now costs less than the old flat −10, and one it sees and handles costs nothing. What they take is completions. A party that sees a hazard it cannot cover and turns back comes home safe, with the quest back on the board, and completes nothing; a strong party sees most of what is waiting (89%), so it meets the choice most often. With the brief's values (Discipline taking a quarter off the lean, nothing given back) a strong party completed 87.7% of the time against today's 88.9%, short of 6.4. Giving fit back alone was a poor lever: it lifts every party and only nudges the strong, so 4 points were needed to scrape past. Easing Discipline's hold on the lean works on the choice itself. Q4 chose both, a little of each: Discipline takes a tenth off the lean (`temperament.discipline_weight` 0.1; a member at 50 in everything now leans 45, not 38), and every layer's fit gets 3 back with hazards on (`hazard.base_shift`), so pooling's −7 nets −4. Then a strong party completes 90.3%, a fair one 81.0% (today 77.2%) with 1.0 deaths per 100 (today 1.3), and every target is met. About one fair dispatch in twelve meets a hazard it saw and could not cover; it goes on a little less than half the time, and 82% of those that turn back come home with nobody hurt.

The report's hazard checks (9.5) play the same parties with the same rolls. Nessa's eyes (Perception 2 and Lore 3 on one member) on quests with an Undead hazard cut the share of fair dispatches that come home hurt from 29% to 19% and deaths from 3.6 to 2.2 per 100, chiefly by turning back (32% of dispatches, 95% of them safe); completion falls from 69% to 50%, since every turn back is a job not done. A cautious party (Courage and Ambition 30, Discipline 70: a lean of 23) with one member at Perception 3, on quests with a hazard nobody in it covers, turns back from it on 59% of dispatches, 86% of them safe, against none when it sees nothing. Lent a silvered blade on quests with an Undead hazard, that party turns back from none of them and completes 82%, against 28% without it. No quest is `at_risk` yet and nobody in the cast is heroic, so no party split in the report; `tests/test_push_on.gd` plays the split.

Q5's values were chosen the same way (`docs/balance/q5-return.md`). Trouble on the way home takes little from completions or lives: what follows is a hidden hazard of the road home like any other, most parties cover its tag or see it coming, and a party that turns back from it takes the long way round with nothing lost. Every target in 6.4 still holds with the brief's values. Its own target (10.4) did not: a party coming home with loot from a C job was followed home less often than a party coming home from an F job. The cast who take C jobs pool more Stealth (1.7 against 1.0 on average), worth 7 points at −10 a point against the 4 their longer roads add; a party carrying loot has mostly done well (a Triumph takes 10 off), while an F job's parties include those chased home from a Retreat (20 on); and F jobs more often take a road above their rank. Doubling what carrying adds, or halving what Stealth takes off, was not enough alone. Q5 chose a little of each: carrying adds 20 (`return.encounter_carrying`), and each pooled point of Stealth takes 5 off (`return.encounter_per_stealth`). Then a party coming home with loot from a C job is followed more often than one coming home from an F job, and the Stealth check (a Stealth expert and a helper, 3 and 1, in fair parties on any road) still shows a stealthy party followed home far less.

Q6's values are the brief's (`docs/balance/q6-medicine.md`): with medicine on every target in 6.4 holds (a fair party completes 81.0% against today's 77.2%, with 1.0 deaths per 100 against 1.3; a strong party 90.3% against 88.9%; a weak party loses 1.3 per 100 against 6.3), so nothing was tuned. Medicine leaves completions as Q5 had them and is felt in who comes home hurt: a fair party comes home with someone hurt on 24% of dispatches against 32% with Q5's rules, a weak party on 19% against 39%, chiefly from field treatment by the cast's own Medicine. The done when (11.6) holds by a wide margin: with a Medicine 2 member and two members carrying draughts, a fair party brings home 0.01 members badly hurt from a bad job (the work ending worse than a Retreat) against 0.18 with nobody's Medicine and no kit, and a weak party 0.01 against 0.42; the draughts are seldom needed (0.01 and 0.02 used a dispatch), since field treatment comes first (0.28 and 0.39 a dispatch).

Q7 adds no rule that moves a dispatch, so it has no balance report: the road the resolver reads is the one it read before unless something has raised it, and nothing raises a road yet. The client's road question costs a question's patience, and the draws for what a client or tradesperson has heard come from generators of their own.

Q8's values are the brief's (`docs/balance/q8-misfiled.md`, against medicine and today). The tool plays single dispatches, so it sees only the fit penalty going, not the halved growth between them. Three of the cast are misfiled as they come (Bram, Hal and Isaura), and every party that takes one of them gains back 5. A fair party completes 81.5% against medicine's 81.0% and today's 77.2%, with deaths unchanged at 1.0 per 100; a strong party 91.5% against 90.3%; a weak party 72.4% against 71.4%. Every target in 6.4 still holds, a fair party's completion 4.3 points over today's against the 5 allowed. The medicine rows match Q6's report exactly, so nothing else moved. The fit penalty is turned off with `resolution.misfiled` rather than by setting `fit.per_misfiled_member` to 0 as the brief says, so `today` keeps it (QR61).

Q9 adds words only, so it adds no switch; the balance tool's `all` rule set turns every switch on, the game as this brief leaves it. Its report (`docs/balance/q9-all.md`, against today, written with `--rules today,all --runs 200 --kit none,best,full --cohesion 0,20,-20 --seed 1`) meets every target in 6.4: a fair party completes 81.5% against today's 77.2%, with 1.0 deaths per 100 against 1.3; a strong party 91.5% against 88.9%; a weak party loses 1.3 per 100 against 6.3; and a fair party on a short road at or below its rank is turned back on 0.9% of dispatches against the 8% allowed. Every row of `all` matches Q8's `misfiled` exactly, so the words move no draw.

## 16. Content to write

Drafts by the session, marked `"draft": true`, for David to approve:

| What | Stage | Notes |
| --- | --- | --- |
| About eight roads | Q2 | Names, ranks, tags, encounter tables. The region's real roads are a writing job for David with the regional map |
| `road`, `retrieve` and hazard layers on all 48 quests | Q2 | One table in the pull request |
| Soak on the two armoury shields, and on the armour and shields on the cast's sheets | Q2 | Proposed: shield 1, good armour 1, basic armour 1 against badly hurt only. The values are David's to approve |
| Talent text that says "once per quest" (Tamsin's Shoulder to the Door, Edda's Last Rites) | Q2 | Harm talents now work once in each layer (B37); reword to match |
| Sheets for the starting six: field skills, attributes, kit with armour | Q3 | They have none today; proposed by class (B36). The cast's own ratings are not changed (B35) |
| `heroic` on the cast; `at_risk` on quests | Q4 | Proposed, not set, until David agrees: the two tables below |
| Return trouble table and lines | Q5 | Drafted in `data/return_trouble.json`, marked `"draft": true`: an entry for each of the eight tags, a line for each tag a road can bring, and bandits for a party carrying something. No threat entries yet (RET-5) |
| Eight healing items, where they are sold | Q6 | Drafted in `data/items.json` and `data/traders.json`: names, descriptions and the debrief's `used_line` for each. There is no general store or temple trader, so the apothecary sells the dressings, splints, tea and antidote, and the enchanter the temple blessing; all only with `resolution.medicine`. The armoury starts with two dressings, splints and a tea |
| Two monster remedies | Q6b | Drafted in `data/remedies/`, marked `"draft": true`: troll-blood salve (made by the apothecary from troll blood, a new beasts loot item; grows back lost fingers and leaves a mark, `troll_mark`, a new lasting condition) and wyvern-gall tonic (made by the hedge mage from wyvern gall, a new flying loot item; heals a badly hurt member, with a 25% chance of `shaken`) |
| Road notes words | Q7 | Drafted in `data/road_notes.json`, marked `"draft": true`: what a party says of a road by the road out's tier and the road home's ("quiet", "hard going", "bad enough to turn a party back"), by the tag of what followed it home ("wolves in daylight", "snares laid across it") and for bandits after what it carried; what a client or tradesperson has heard, by the tag of one thing met on the road ("talk of wolves") or "worse than it was"; and the client's and tradesperson's line around them. Q9 replaces the debrief's with the party's own words |
| Yard log signs of misfiled growth | Q8 | Drafted in `data/reports/yard_log.json`, each log's `stalled`: Jory's " Stopped coming on, though. Fights like they're wearing someone else's boots." and Mirabel's " They have stopped coming on. The work sits on them wrong.", added to a misfiled trainee's line |
| Debrief layer lines and two new questions | Q9 | Drafted in `data/reports/debrief_layers.json`, marked `"draft": true`: a heading for each part; the road by each tier each way and how a fight on the way home went by its tier (`fought`); each tag's words for a hazard ("the armed men"); and banks for a hazard seen (by someone, or together), turning back, pushing on, a split, who went on and who held back in their own voice, a skill that covered a tag or softened a gap, the road found, the tales told, someone who slowed the party, herbs found, each field treatment, armour that took a blow, kit that helped and kit never needed; and the answers to "How was the road?" and "Did anyone see it coming?". About 40 banks of 2 or 3 lines each, short of the 4 to 6 the brief hoped for: room for David to add. A sheet's `voice` can give someone their own lines for a bank (`debrief_led`, `debrief_held_back`, and so on); none of the cast has any yet |

Q4's proposals. Nobody in the cast reaches Courage and Empathy 75 together, so without `heroic` on a sheet nobody in the cast is heroic; generated adventurers can be.

| Who | Courage, Empathy | Why heroic | Proposed |
| --- | --- | --- | --- |
| Tamsin Ferrow | 65, 85 | She held the mill's sluice gate for two hours the night of the flood | Yes |
| Maren Voss | 85, 60 | She held the causeway at Gull Point against the barrow-dead | Yes |
| Hob Garrity | 60, 75 | He carried his wounded corporal to the surgeon the night they held the north gate at Harrow Fort | Perhaps: it reads as loyalty to his own more than to strangers |
| Bram Oxley | 50, 95 | He found the lost Hennet boy on the tops | Perhaps: the kindest of the cast, but not the bravest |

| Quest | Who is at risk | Proposed |
| --- | --- | --- |
| q028 Escort to the Glass Monastery | The client's daughter, on a pass said to be hunted | Yes |
| q031 Raiders at Highmoor | Farmers whose farms are burning one by one | Yes |
| q038 The Masquerade Letters | The master the party guards | Yes |
| q046 The Siege Golem | The town the golem is walking towards | Yes |
| q048 The Pale Mother's Choir | People who walk out to the abbey and do not come home | Yes |

## 17. Decisions this brief takes

David answered B1 to B31 on 6 December 2026. All stand as written except B5, B16 and B17, which he changed and which are rewritten below, and B6, which he confirmed with a condition now in 5.8. B32 to B34 were added after his answers: B32 is still a proposal, B33 follows from his answer on B6, and B34 is rewritten from his answer on B16, with values still to approve. B35 to B42 are his answers, the same day, to the build session's questions. B43 to B46, and the rewritten B9, are that session's findings in the code, which he let stand. B47 to B49 are his answers to that session's three remaining questions: he took its suggestion each time.

1. **B1. Roads are data now,** one record per file, read through `Roads.for_quest`. The regional map replaces the source with cells later (CHG-2). Quest resolution does not wait for the map.
2. **B2. All three layers are decided at dispatch,** in secret and in order, as the single roll is today.
3. **B3. The main layer keeps today's draw;** every new draw has a generator of its own.
4. **B4. Each stage sits behind a tuning switch** the brief fixture leaves off, so existing tests stay unchanged and the golden master moves once per stage, on purpose.
5. **B5. Today's party terms count in every layer** (David, 6 December; the brief had proposed the main layer only): chemistry, talents, discipline, drills, rivals, party size and flawed personal kit, beside conditions, fatigue and morale. Only the misfiled penalty stays in the main layer, until Q8 removes it.
6. **B6. Armoury gear counts in every layer its tag comes up in, with no cap** (David, 6 December: one item per adventurer is limit enough). Items keep the fields they have, and no new equipment system is built (5.8). Things with no tag, such as healing items and soak, work in any layer (David).
7. **B7. Quests with no distance have no road layers.** Town jobs and the tutorial's curated jobs resolve as one main layer.
8. **B8. Harm stacks:** hurt twice is badly hurt; badly hurt and harmed again has a 20% chance to die.
9. **B9. Road hazards live in a list of their own.** `hidden_hazards` stays a list of tags for the main layer, since about 49 places read it; quests gain `road_hazards` for travel and return. (The brief had proposed objects in the one list.)
10. **B10. Discovery replaces percent relief.** A talent's relief becomes discovery points; expert field skill relief and Wisdom relief retire.
11. **B11. ATR-2 to ATR-5 replace today's attribute bonus** (Dex for Traps, Int for Arcane).
12. **B12. `data/field_skills.json`, from SKL-1, replaces `FieldSkills.TAGS`.**
13. **B13. Pressing on from a Retreat stays,** separate from the hazard lean; a heroic member with people at risk always presses on.
14. **B14. The misfiled fit penalty goes in Q8,** with the halved growth, not in Q3.
15. **B15. Q8 can be built any time after Q3.**
16. **B16. Shields and armour soak** (David, 6 December). From Q2 soak belongs to shields and armour (5.8, B34). In Q6 the surgeon's kit becomes +1 pooled Medicine and the old draught becomes MED-4's, so healing leaves soak.
17. **B17. Each member carries one thing from the armoury, as today,** and a healing item is one of the things it can be (David, 6 December: only if that is what happens today. It is not: the brief had proposed two healing items on top of the one thing, and two of their own). Nobody carries healing items of their own.
18. **B18. Healing items cost as MED-4.**
19. **B19. Tea and antidotes are built in full now:** tea takes Hard going's fatigue off; an antidote halves or prevents a poisoning or sickness from the trip.
20. **B20. Monster remedies are their own pull request,** with two to start.
21. **B21. Notable loot is loot worth 60 copper or more.**
22. **B22. Without the map, the desk's road notes live on a page of the tracking book** and a line on the dispatch form. Threats can raise a road's danger through `raised_by`; nothing does yet.
23. **B23. Searches and rescues keep their single roll.**
24. **B24. Speed and delays change real days only;** the expected date is unchanged.
25. **B25. A retrieval quest pays only when the item reaches the guild.**
26. **B26. A job done by a party that never came home is reported by the client three days after it was due,** and pays.
27. **B27. Pay follows the main layer's tier.**
28. **B28. Field skills go to −3 to 3 in Q3.** The cast is not re-rated (B35), so negatives come from conditions and from sheets written later.
29. **B29. With layers on, fit has a floor of 5 and no ceiling.**
30. **B30. The tracking book's layer comes from the expected dates,** never the real ones.
31. **B31. The balance targets in 6.4** gate Q2 and every later stage.
32. **B32. Gear counts as cover against a hidden hazard nobody is skilled in,** at strength 1, and adds nothing to discovery. It does not stand in for a visible tag (`gear.covers_visible_tags`, off).
33. **B33. Gear works in every layer it matches; a consumable is spent in the first.**
34. **B34. Soak protects its wearer, once a trip for each point, in any layer, and never undoes a death.** It is read from the armoury's shields and from the armour and shields on sheets. Proposed values: shield 1, good armour 1, basic armour 1 against badly hurt only; at most 2 for one person.
35. **B35. The cast's sheets are not re-rated** (David). Their field skills stay as written. With those ratings POL-2 pools Perception to 3 in every cast party of three and 74% of pairs, so HAZ-4 (Perception scarce) does not hold; Lore and Athletics reach 3 in 87% and 77% of threes. David is content with that at this stage of development: POL-2 stays as written. If scarcity is wanted later, the lever is the formula, for example that a pooled 3 takes someone who rates 3.
36. **B36. The starting six get full sheets in Q3,** with field skills, attributes and kit, and the default attribute score moves from 12 to 10 (David).
37. **B37. Harm talents work once in each layer** (David): Hold the line, Shield wall and the injury guards, the guards against that layer's tags.
38. **B38. Harm from an earlier layer costs the next:** hurt −5, badly hurt −10, and a badly hurt member does not count toward coverage or pools (David).
39. **B39. A party turned back on the road is away for the one-way distance,** at least 1 day, plus its tier's extra days (David).
40. **B40. Word that the job is done comes even when a rescue is out.** The quest pays once; the rescue only brings people home (David).
41. **B41. Dunmore's dented round shield is a shield,** and is retyped on his sheet (David).
42. **B42. Hob keeps his trip penalty, his old knees and Athletics 1** (David: they can counteract each other, and that is fine).
43. **B43. Party A and Party B's road layers are written by `Onboarding._send_before`,** which builds them before day 1 and keeps its scripted return day. In week 1 the no-deaths rail applies to every layer's tier.
44. **B44. From Q2 the main layer's harm has a generator of its own,** so the main generator gives exactly one draw per dispatch.
45. **B45. Each travel tier names the main tier it counts as** for memories, relations and debrief lines, until Q9: turned back as a retreat, ambushed as a bad failure, a road disaster as a disaster.
46. **B46. `offer` and `dispatch` keep the member-to-item pairing,** so soak and curses land on the person the clerk handed the item to.
47. **B47. A trip that ended on the road tells nothing of the job** (David). Its debrief gives no true rank, hidden hazards or party size, and the clerk's rating of the quest is not scored on it. Road tiers bring no loot. The screen names the road tier ("Turned back") in the debrief, the day log and the file history; B45's "counts as" tier works only behind the scenes. The main tier is named as today; the travel and return tiers of a trip that reached the work are never named, only told in words (Q9). The guard test (14.6) checks all of it.
48. **B48. Being carried** (David, extending B38). A badly hurt member still counts in the party's mean rank, the item they were lent still counts (someone picks it up), their own armour still soaks for them, and they have no say in pushing on or turning back.
49. **B49. Road layers are scored on the slip's distance,** not the days actually walked (David). The map's CHG-3 waits for the map. A fast party gets home sooner, but its road is no easier.

## 18. Pull requests

1. **Q1: the resolver and the balance tool.** No change in play.
2. **Q2: three layers and roads.** With road data, the quest data pass, retrieval, job done word, the tracking book's layer line, and gear in every layer with no cap.
3. **Q3: pooling, field skills and attributes.**
4. **Q4: hidden hazards and pushing on,** with gear as cover.
5. **Q5: trouble on the way home.**
6. **Q6a: medicine and the kit.**
7. **Q6b: monster remedies.**
8. **Q7: road notes.**
9. **Q8: misfiled growth.** Any time after Q3.
10. **Q9: three-part debriefs,** the README and the documents.

Each pull request leaves the game playable and every test passing, and from Q2 on commits a balance report for its rule set beside the golden fixtures it records again.

## 19. Not in this brief

- **Adventurers' own weapons.** Equipment here is what the clerk lends from the armoury, plus the armour and shields already on sheets, which soak (5.8). An adventurer's own weapons stay looks only (staging EQP-5), apart from flawed kit on a sheet. Soak is read from the sheet's inventory, never from the looks loadout (staging stage 6), so the rule that looks are never read by a rule still holds. Making weapons count would be the new equipment system David chose not to build.
- The regional map, routes, navigation and wrong arrivals (M1 to M9). Roads here are what M1 replaces.
- Threats, which only have a hook (`raised_by`, return table entries).
- Adventurers carrying or buying healing items of their own (B17).
- Food, night and weather, and the party leader.
- Searches and rescues in layers.
- Drawn art for new items: code-drawn icons, as everything else.

## 20. Done when

- Every test passes headless: the 1,705 there today, each new one, and the golden fixtures as recorded by the last pull request.
- `tools/balance.gd --rules today,all` meets the targets in 6.4, and the report is committed.
- Played by hand over a month: parties turn back on bad roads, spot traps or walk into them, push on or turn back by temperament, patch each other up with what the clerk lent them, meet trouble on the way home, and tell all of it in three-part debriefs; the road ledger fills in; a misfiled adventurer stops coming on until refiled. No fit, roll or danger rank shows anywhere outside F3.
