# Quest Resolution: Requirements

Draft 3, 1 December 2026. Built from a design conversation with David about experience, skills and how quests are decided. It replaces the single fit-and-roll a quest uses today with three layers, and it connects field skills and attributes to quests. It supersedes section 17 of `rooms-and-testing-requirements.md`.

Markers, as in the other requirement docs:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

All numbers are starting tuning values, collected in section 17.

---

## 1. Purpose

A quest today is decided by one hidden fit score and one roll. That makes the outcome hard to explain in a debrief and gives field skills and attributes nowhere to act. This document splits every quest into three layers (travel, main, return), each with its own fit and roll. It gives every field skill a job in one or more layers, lets the whole party's skills count, and lets hidden hazards be spotted and dealt with before they hurt anyone.

## 2. Constraints carried over

- **CON-1 [D]** The fit score and the roll stay hidden. The clerk learns how a quest went from the debrief, in words.
- **CON-2 [D]** Information is incomplete, never false.
- **CON-3 [D]** Adventurers keep maximum agency, including how they react to what they find on a quest.
- **CON-4 [P]** The same seed and the same actions give the same results.
- **CON-5 [P]** Every number here is a tuning value. Skill links, encounter tables, item effects and debrief lines live in data files.

## 3. The three layers

- **LAY-1 [D]** Every quest resolves in three layers, each with its own fit score and roll: **travel**, **main** and **return**.
- **LAY-2 [D]** **Travel** is getting from the guild hall to the work: uncharted country, breaking into a locked building, getting past arcane wards. Failing it carries a lower chance of injury, and the party is back sooner.
- **LAY-3 [D]** **Main** is the work itself, as the single roll covers today.
- **LAY-4 [D]** **Return** is the way home. It works like travel, but failing it carries the full risk, with no reduction.
- **LAY-5 [D]** The base for travel and return scales with distance: a job close by is very likely to go smoothly on the road, and a far one less so.
- **LAY-6 [P]** The layers run in order, and each carries into the next: injuries, deaths, fatigue and items used. A party that fails travel never reaches the main layer.
- **LAY-7 [P]** Quest slips gain `road_tags`: zero to two tags for the way there and back (Wilderness for uncharted land, Traps for a locked building, Arcane for wards). Return uses the road tags unless the slip gives its own `return_tags`. Each hidden hazard names the layer it belongs to.
- **LAY-8 [D]** A quest is complete as soon as its main layer succeeds, unless it is a retrieval quest (the slip has `retrieve: true`). A retrieval quest is complete only when the item reaches the guild.
- **LAY-9 [P]** If a non-retrieval quest succeeds and the party never comes home, word reaches the desk from the client that the job was done. The quest counts toward quota and pays, and the party is missing in the tracking book.

## 4. Fit for each layer

- **FIT-1 [P]** Each layer's fit is worked out the same way:

```
raw = layer base
    + rank                                            (FIT-3, section 5)
    + coverage of the layer's tags                    (FIT-7, FIT-8)
    + hidden hazards in this layer                    (section 9)
    − 5 per hurt member
    + 3 per member with high morale, − 5 per member with low morale
    + attributes                                      (section 8)
    + the layer's own field skill effects             (section 7)
```

- **FIT-2 [P]** Bases: the main layer keeps 65. Travel and return are `95 − 5 × distance in days`, so 90 for a one-day trip and 80 for a three-day one.
- **FIT-3 [D]** Rank counts on every layer. In the main layer it is 15 per rank of difference between the party's average true rank and the quest's true rank, both ways, as today. On travel and return it is measured against the road's own danger rank and only ever costs (section 5).
- **FIT-4 [D]** Fit has no upper limit and can go above 100. (Proposed: the floor of 5 stays, so a hopeless party always has a sliver of a chance.)
- **FIT-5 [D]** The penalty for each member filed in the wrong class is removed. Misfiling now costs growth instead (section 15).
- **FIT-6 [P]** Each layer rolls 1 to 100. Margin = fit − roll, and the margin picks a tier from that layer's table (section 13).
- **FIT-9 [D]** A roll of 100 always drops the result one tier below what the margin gives, in any layer. Nothing is ever entirely certain, however good the party.

### Coverage

- **FIT-7 [D]** A tag's strength is the party's best quest skill rating in it plus a field skill bonus, so a tag that could only reach 3 can reach 6. (Proposed: the bonus is the party's pooled rating (section 6) in the field skill that supports the tag in that layer, taking the better one when two do, up to +3. A negative pooled rating drags the strength down, but a covered tag never falls below 1.)

```
covered tag:    5 + 3 × (strength − 1)        a strength of 6 is worth +20
uncovered tag:  −10, softened by FIT-8
```

- **FIT-8 [P]** Softening a gap: when nobody covers a tag but the party pools 2 or more in a field skill that softens it, the −10 is cut by 40%, or by 60% at 3. The gap still costs something.

## 5. Roads and their danger

- **RD-1 [D]** Every road has its own danger rank, F to S, separate from the rank of the quest at the end of it. Travel and return measure the party against the road, not the quest. A safe F job can sit at the end of a dangerous road.
- **RD-2 [D]** Rank on the road only punishes. A party whose average true rank is below the road's danger rank loses fit for each rank short. A party at or above it gains nothing: veterans are no better at walking, but greenhorns get lost.

```
road rank term = − 10 × max(0, road danger rank − party's average true rank)
```

- **RD-3 [P]** Roads live on the regional map. Each quest's site sits on a road, given on the slip as `road` (an id in `data/roads.json`). The road holds its danger rank, its usual tags (which become the slip's `road_tags` unless the slip names its own) and its distance from town.
- **RD-4 [P]** Overarching threats raise the danger rank of the roads they touch as they advance: the barrow roads when the Barrow King wakes, the toll roads under the Toll Road League, the low roads in the Long Rain. Completing a threat's quests can bring a road's rank back down.
- **RD-5 [P]** The clerk does not see a road's danger rank directly. The regional map shows the last thing the desk heard about each road, from debriefs, clients, rumours and tradespeople, with the day it was heard. A road can have grown worse since. Return encounters (section 11) and debriefs are how the clerk finds out.
- **RD-6 [P]** Return encounters on a road whose danger rank is above the quest's rank are drawn from the road's own table as well as the quest's (RET-3).

## 6. Pooling

- **POL-1 [D]** Every field skill is pooled across the party, and they all use the same calculation.
- **POL-2 [P]** The party's rating in a field skill is the highest member's rating plus half of everyone else's added together, rounded toward zero, held between −3 and +3. One expert counts for more than one helper, but helpers count.
- **POL-3 [D]** Field skills can be negative. An adventurer like Dunmore can have Athletics −2, which drags the party down. (Proposed: ratings run from −3 to 3. Sheets give a negative only where the history earns it: bad knees, heavy boots, a voice that carries.)

| Members' ratings | Party rating |
| --- | --- |
| 3 | 3 |
| 3, 2 | 3 |
| 2, 2, 1 | 3 |
| 1, 1, 1 | 2 |
| 3, Dunmore's −2 | 2 |
| 1, Dunmore's −2 | 0 |
| Dunmore's −2 alone | −2 |

- **POL-4 [P]** Conditions lower a member's own ratings (a broken leg takes Athletics down), and the pool follows.

## 7. Field skills

- **SKL-1 [D]** Every field skill is tied to one or more layers. What each one does:

| Field skill | Supports | Softens a gap in | Also |
| --- | --- | --- | --- |
| Survival | Wilderness (all layers) | Wilderness | Travel and return: adds to the layer's fit; finds herbs on wilderness roads (MED-5) |
| Athletics | Heavy combat, Flying | | Travel and return: the party's speed on the road |
| Persuasion | Negotiation | Negotiation | Eases friction between members who dislike each other; steadies morale |
| Deception | Negotiation | Heavy combat | A better chance of more or better loot |
| Lore | Arcane | Undead | Better chance of discovering any hidden hazard; stories on the road lift morale a little |
| Medicine | Undead | | Doubles healing items; treats injuries in the field (section 12) |
| Animal handling | Beasts | Beasts | High chance of discovering Wilderness and Beasts hazards |
| Locks and devices | Traps | Traps | High chance of discovering Traps, Arcane and Undead hazards |
| Perception | Flying | Traps | Better chance of discovering every hidden hazard: +10 / +40 / +75 points at 1 / 2 / 3 |
| Stealth | Traps and Beasts, on travel and return only | Heavy combat and Beasts, in any layer | Lowers the chance of encounters on the way home |

- **SKL-2 [D]** Nothing softens a gap in Arcane or Flying. Magic and things in the air cannot be faked or slipped past.
- **SKL-3 [P]** Survival adds 3 fit per pooled point to travel and return.
- **SKL-4 [D]** Athletics sets the party's speed on the road (section 14). A negative pool, such as Dunmore's, slows everyone.
- **SKL-5 [D]** Persuasion eases friction. (Proposed: negative chemistry between members is reduced by a third for each pooled point, so 3 cancels it, but it never turns positive. At 2 or more, the fit penalty for low-morale members is halved.)
- **SKL-6 [D]** Deception improves loot. (Proposed: when the main layer succeeds, each pooled point adds 10 points to the chance of extra loot, and at 3 a triumph's loot is a step better in quality.)
- **SKL-7 [D]** Lore lifts morale on the road. (Proposed: each member gains 1 morale per pooled point for each road layer completed.)
- **SKL-8 [D]** Stealth lowers the chance of return encounters (RET-2).
- **SKL-9 [P]** A negative pooled rating in a discovery skill works in reverse: each point below 0 takes off what one point would add.

## 8. Attributes

- **ATR-1 [D]** Attributes count on quests alongside field skills.
- **ATR-2 [P]** Each member's modifier is (score − 10) ÷ 2, rounded toward zero, so 16 is +3 and 8 is −1. Modifiers are pooled like field skills (POL-2), and each attribute's pooled value adds that many fit points, up to ±4.
- **ATR-3 [P]** On travel and return: Constitution (endurance) and Wisdom (finding the way).
- **ATR-4 [P]** In the main layer, each tag adds its linked attribute: Strength for Heavy combat, Constitution for Wilderness, Charisma for Negotiation, the caster's own casting attribute for Arcane (as the Font reads it), Wisdom for Undead and Beasts, Dexterity for Traps and Flying.
- **ATR-5 [P]** Attributes add at most ±8 fit to any one layer.
- **ATR-6 [P]** When a tier hurts one member, the one hurt is picked with more weight on low Constitution.

## 9. Hidden hazards

- **HAZ-1 [D]** A hidden hazard can be discovered before it bites, through coverage or through skills that notice things. A party with neither cannot discover it.
- **HAZ-2 [P]** The chance of discovery is rolled at the start of the hazard's layer:

```
chance = 0
       + if the party covers the hazard's tag:  20, plus 10 per point of strength above 1
       + Perception: +10 / +40 / +75 at a pooled 1 / 2 / 3
       + Lore: +5 per pooled point, any hazard
       + Animal handling: +15 per pooled point, Wilderness and Beasts hazards
       + Locks and devices: +15 per pooled point, Traps, Arcane and Undead hazards
       held at 95 at most
```

- **HAZ-3** What happens next:

| Discovered? | Party covers it? | Result |
| --- | --- | --- |
| Yes | Yes | **[D]** Resolved, with a high chance. (Proposed: no penalty, and a debrief line about how they handled it.) |
| Yes | No | **[D]** They know it is there, and the party's temperament decides whether they push on or turn back (section 10). Pushing on halves the penalty to −5 [P]. Turning back is a safe retreat, and the quest goes back on the board [P] |
| No | Yes | **[D]** A minor penalty by the party's strength in the tag: −5 at 1, −3 at 2, −1 at 3 or more |
| No | No | **[P]** −10, as today |

- **HAZ-4 [D]** Perception is meant to be wanted on every party and too scarce for that, so the clerk has to make hard choices about who goes where.

## 10. Pushing on or turning back

- **TMP-1 [D]** Whether a party pushes on into a danger it cannot cover, or turns back, is always decided by the temperament of the people in it. The quest itself does not force the choice, for now.
- **TMP-2 [D]** Someone whose nature is to be the hero, even to the point of harming themselves to save others, pushes forward when someone could be saved.
- **TMP-3 [P]** Each member leans one way. Their lean is the average of their Courage and Ambition, less a quarter of their Discipline, between 0 and 100. The party's lean is the average of its members' leans, and that is the chance it pushes on. The roll is seeded like every other.
- **TMP-4 [P]** A sheet can carry the hidden factor `heroic`. It is set by the writer for the cast, and for generated adventurers when Courage and Empathy are both 75 or more. A heroic member adds 20 to the party's lean, and when the quest has people at risk (a missing child, a besieged farm, a trapped party) they push on regardless. If the rest of the party would have turned back, the heroic member goes on alone, and the others decide by their own leans whether to follow.
- **TMP-5 [P]** Who pushed on and who held back, and why, goes in the debrief in their own words, and into memory. A party that left someone behind, or followed someone into harm, carries it afterwards.
- **TMP-6 [D]** Quest factors that force the choice (a deadline, a captive) can be added later.

## 11. Return encounters

- **RET-1 [D]** The way home can bring trouble of its own, and the kind of quest decides what can follow a party home.
- **RET-2 [P]** The chance of an encounter on the return:

```
25
+ 5 per day of distance
+ 5 per rank the road's danger rank is above the quest's rank
+ main layer tier: Triumph −10, Clean success 0, Costly success +10, Retreat +20 (they are being chased)
+ 10 if carrying a retrieved item or notable loot
− 10 per pooled point of Stealth
held between 0 and 90
```

- **RET-3 [P]** An encounter becomes a hidden hazard of the return layer, with a tag drawn from the quest's own tags, or from the road's table (RD-6):

| The quest had | What can follow them home | Tag |
| --- | --- | --- |
| Beasts | Scavengers drawn by the blood, or the mate of what they killed | Beasts |
| Undead | Something followed them out | Undead |
| Heavy combat | Survivors regroup and lie in wait | Heavy combat |
| Negotiation | The losing side sends someone after them | Heavy combat or Negotiation |
| Arcane | A ward or a curse catches up | Arcane |
| Traps | The way out was rigged behind them | Traps |
| Wilderness | The weather turns, the ford has risen | Wilderness |
| Flying | The nest follows | Flying |
| Any, carrying loot | Bandits on the road | Heavy combat or Negotiation |

- **RET-4 [P]** An encounter goes through discovery like any hazard (section 9).
- **RET-5 [P]** The tables live in data. Overarching threats add their own entries as they advance, so the roads get worse as the Barrow King wakes.

## 12. Medicine and healing items

- **MED-1 [D]** Medicine doubles the effect of healing items.
- **MED-2 [D]** Field treatment by the party's pooled Medicine:
  - **1:** treats the lightest injuries. (Proposed: fatigue, bruises and small cuts once the conditions model exists. Until then, it halves the healing days of anyone hurt.)
  - **2:** a badly hurt member becomes hurt, and a hurt member is healed.
  - **3:** as 2, and there is a chance to save a life. (Proposed: once per quest, a member who would die has a 25% chance of coming home badly hurt instead.)
- **MED-3 [D]** Treatment happens once at the end of each layer, on one member, or two at Medicine 3.
- **MED-4 [D]** All eight healing items exist:

| Item | Source | Cost | Effect | With Medicine 1+ |
| --- | --- | --- | --- | --- |
| Field dressings | Armoury, general store | 2 c | Halves healing days for one hurt member | Heals a hurt member |
| Splints and salve | Infirmary, apothecary | 8 c | A hurt member is healed | A badly hurt member is healed |
| Healing draught | Apothecary or temple | 40 c | A badly hurt member becomes hurt, no Medicine needed | A badly hurt member is healed |
| Temple blessing | Temple, a gift or a donation | 100 c | Once, a member who would die is badly hurt instead | Not doubled: a miracle, not medicine |
| Gathered herbs | Found on the road (MED-5) | Free | As field dressings | As field dressings, doubled |
| Restorative tea | General store | 1 c | Clears tiredness on the road | Clears worn out |
| Antidote and purging salts | Apothecary | 15 c | Stops a sickness or poison getting worse | Cures it |
| Monster remedies | Made by tradespeople from monster parts the guild buys (troll-blood salve, wyvern-gall tonic) | Varies | Strong and odd: troll-blood regrows a finger but leaves a mark | Doubled, with a chance of side effects |

- **MED-5 [P]** Gathered herbs: a party with a pooled Survival of 2 or more on a road with the Wilderness tag finds one bundle per road layer, used or carried home. Herbs spoil after a week.
- **MED-6 [P]** The kit. Each member carries up to two healing items from their own inventory. The clerk can lend more from the armoury at dispatch, and the desk budget pays for what is used. At the end of each layer, one item can be used on one member, chosen by whoever pools the most Medicine, or by the most hurt if nobody does. A temple blessing is not chosen: it works by itself, at the moment someone would die, and is then spent.
- **MED-7 [P]** Tea and antidotes have their full use once the conditions model (rooms stage 1) arrives: tiredness and worn out are fatigue conditions, and sickness and poison are sickness conditions. Before then, tea removes the hurt penalty for being tired after Hard going, and antidotes are sold but have no target.
- **MED-8 [P]** Monster remedies are made by tradespeople. Each recipe names the monster part it needs, the tradesperson who can make it, its effect and its side effect. Parts come from what the guild buys from returning parties, so remedies appear in the shops only after the right quests have been done.
- **MED-9 [P]** What was used, on whom and with what effect goes into the debrief ("We used the last draught on Tamsin at the ford") and onto the dispatch record for the armoury's accounts.

## 13. Tiers for each layer

- **TIR-1 [P]** Travel has a softer table of its own:

| Margin | Tier | What happens |
| --- | --- | --- |
| 40 or more | Swift | Arrive fresh. +3 fit to the main layer |
| 15 to 39 | Smooth | Nothing |
| 0 to 14 | Hard going | One day late arriving. One member tired |
| −1 to −25 | Turned back | Back early, unhurt. The quest goes back on the board |
| −26 to −45 | Turned back hurt | As above, and one member hurt |
| −46 to −65 | Lost | One member badly hurt, the rest hurt, three days late |
| −66 or worse | Disaster on the road | Everyone badly hurt; 25% chance one dies |

- **TIR-2 [P]** The main layer uses today's table unchanged: Triumph, Clean success, Costly success, Retreat, Bad failure, Disaster, Wipe-out.
- **TIR-3 [D]** Return uses the same harsh table as main, but it does not undo a completed quest (LAY-8). (Proposed: a retreat on the way home means the long way round, two days late with one member hurt. At Bad failure or worse, loot is lost, and a retrieval quest's item is lost too, which fails it. A wipe-out on the return leaves the party missing, as LAY-9 describes.)
- **TIR-4 [D]** A roll of 100 drops any of these tables one tier (FIT-9).

## 14. Time on the road

- **TIM-1 [D]** Athletics changes how fast the party travels. (Proposed: each way takes `distance × (1 − 0.15 × pooled Athletics)` days, rounded, never under 1. A three-day trip with Athletics 3 takes two days; with Dunmore's −2 it takes four.)
- **TIM-2 [D]** A party that fails travel is back sooner. (Proposed: they turned back partway, so they are home after the days they have already spent on the road.)
- **TIM-3 [P]** The tracking book shows which layer a party is in: on the road out, at the work, on the way home.
- **TIM-4 [P]** The expected return date the clerk sees is still distance there and back plus the slip's work days. Speed, delays and detours show only when the party comes back.

## 15. Adventurers in the wrong class

- **MIS-1 [D]** An adventurer filed in a class that does not suit them loses no fit. Instead, their growth is cut in half while they stay misfiled:
  - the ranks between their true rank and their potential are halved, rounded down (Bram, at true rank E with potential C, stops at D);
  - their growth speed drops a step (fast to steady, steady to slow, and slow to half of slow);
  - their attribute growth percentages are halved.
- **MIS-2 [D]** Refiling them in the right class, or retraining them into the class on file (TRN-2), restores all of it.
- **MIS-3 [P]** The clerk never sees this as a number. It shows in a yard log that says they have stopped coming on, in test readings, and in what the Font says.

## 16. Debriefs and feedback

- **DEB-1 [P]** A debrief has three parts, one for each layer the party reached: the way there, the work, the way home.
- **DEB-2 [D]** Debriefs say in words when a skill made the difference ("Hal had the lock open before the second bolt fired"; "Bram saw to Linna's leg on the road"). This is how the clerk learns that training paid off.
- **DEB-3 [P]** A discovered hazard is told as a story of noticing. An undiscovered one is told as a surprise, with the hazard line from the tag.
- **DEB-4 [D]** Tests probe field skills (the spoken parts of tests ask about them); injuries lower them (POL-4); training raises them, and quests do not; each sheet's backstory explains where a rating came from, and debriefs can use it.
- **DEB-5 [P]** A debrief says how the road was, in words ("The Fenn road's turned bad. Wolves in daylight."), and the map's note on that road updates (RD-5).

## 17. Tuning

| Key | Start |
| --- | --- |
| `fit.base` (main) | 65 |
| `road.base`, `road.per_day` | 95, 5 |
| `fit.per_rank_gap` (main, both ways) | 15 |
| `road.per_rank_short` (only when the party is below the road) | 10 |
| `fit.min` | 5 (no maximum) |
| `roll.max_drops_tier` | true |
| `fit.per_covered_tag`, `fit.per_extra_skill_point`, `fit.per_uncovered_tag` | 5, 3, −10 |
| `fit.field_bonus_cap` | 3 |
| `fit.gap_softened_percent`, `fit.gap_softened_percent_at_3` | 40, 60 |
| `pool.min`, `pool.max` | −3, 3 |
| `road.survival_per_point` | 3 |
| `road.speed_per_athletics` | 0.15 |
| `persuasion.friction_cut_per_point` | one third |
| `deception.loot_chance_per_point` | 10 |
| `lore.morale_per_point_per_road_layer` | 1 |
| `attribute.term_cap`, `attribute.layer_cap` | 4, 8 |
| `hazard.covered_discover`, `hazard.covered_discover_per_point` | 20, 10 |
| `hazard.perception_discover` | 10, 40, 75 |
| `hazard.lore_per_point`, `hazard.specialist_per_point`, `hazard.discover_max` | 5, 15, 95 |
| `hazard.undiscovered_covered` | −5, −3, −1 |
| `hazard.undiscovered_uncovered`, `hazard.pushed_on` | −10, −5 |
| `temperament.discipline_weight`, `temperament.heroic_bonus` | 0.25, 20 |
| `temperament.heroic_courage`, `temperament.heroic_empathy` | 75, 75 |
| `return.encounter_base`, `return.encounter_per_day` | 25, 5 |
| `return.encounter_per_road_rank_above` | 5 |
| `return.encounter_by_tier` | −10, 0, 10, 20 |
| `return.encounter_carrying`, `return.encounter_per_stealth` | 10, −10 |
| `return.encounter_max` | 90 |
| `medicine.save_life_percent` | 25 |
| `kit.items_per_member`, `kit.uses_per_layer` | 2, 1 |
| `herbs.survival_needed`, `herbs.spoil_days` | 2, 7 |
| Item costs | As MED-4 |
| `travel.swift_bonus` | 3 |

## 18. Build order

- **ORD-1 [P]** Built in stages, each playable:
  1. **A balance simulation.** A headless script that runs the roster against the quest list thousands of times and reports success, injury and death rates by fit band, under today's rules and the new ones side by side. Every later stage is tuned against it.
  2. **Three layers and roads**: road tags, distance-based road bases, roads with danger ranks in `data/roads.json`, the road rank penalty, the travel tier table, retrieval quests and missing-after-success. Fit can go above 100, and a roll of 100 drops a tier.
  3. **Pooling, field skills and attributes**, including negative ratings, speed on the road, and removal of the misfiled penalty.
  4. **Hidden hazard discovery** and the push-on or turn-back choice by temperament, with the heroic factor.
  5. **Return encounters** from the quest and road tables.
  6. **Medicine and the kit**: field dressings, splints and salve, healing draughts, temple blessings and gathered herbs. Tea and antidotes come in with the conditions model; monster remedies with tradesperson recipes.
  7. **Roads on the regional map**: the clerk's last-heard note for each road, and threats raising road danger as they advance.
  8. **Misfiled growth.** Waits on growth and training (rooms stage 5).
  9. **Three-part debriefs** with skill, item and road lines and backstory.
- **ORD-2 [P]** Sheets and slips need new data before stage 3: negative ratings where earned, the `heroic` factor where it belongs, and `road`, `retrieve` and hazard layers on every quest slip.

## 19. Open questions

None at present.
