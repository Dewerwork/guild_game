# The Drive: the records behind the drafts

10 December 2026. Step 1 of turning plot 1, The Drive, into the files the game loads. The prose is in the project's drafts (the six months, the three parts of wave jobs and the finale). This document holds what the prose doesn't give: the plot and villain records, the facts, the disruption conditions, the numbers for all 87 jobs, who the clients are, a choice on every open question the drafts left, and what the templates can't hold yet. Step 2 (the converter, the files, the townsfolk sheets) waits for David's approval of this.

Checked against `claude/pensive-gauss-91me3q` at `f6f151a`: P3 part 1 (#79, the shape of draft 2) and part 2 (#80, slips at the desk) are merged. P3 parts 3 (the result, the debrief, case notes) and 4 (causes and the custom quest) are not built, so step 2's files will load and their slips will reach the desk, while bands, observations and causes are read and checked but not yet played.

Markers: **[D]** decided by David. **[DC]** decided in `the-drive-decisions-2026-12-09.md` or the gap analysis. **[P]** proposed here; the default until David overrules it. Section 7 lists every [P] that is a real choice.

Sources, and which wins: the decisions document and the gap analysis override the drafts; the drafts override the plan (`plot-1-the-drive.md`, draft 4); the requirements (draft 2) and the P3 brief say what the files can hold.

## Contents

1. The plot record
2. The villain record
3. The facts
4. Disruption conditions and causes
5. Numbers for the 87 jobs
6. People
7. Open decisions
8. What the templates can't hold yet
9. How step 2 uses this

---

## 1. The plot record

`data/plots/the_drive/plot.json`.

### 1.1 The clock (gap analysis 2.1, DES-4a) [DC]

The night is day 164 whatever the player does. The plot has **one track, a clock**:

```json
{"id": "the_night", "name": "The dark of the moon", "threshold": 164,
 "routes": [{"id": "the_moon_wanes", "name": "The moon wanes", "blocked_by": [], "growth": 1, "fallback": true}]}
```

- Its only route is its fallback, so `PlotChecks` treats it as a clock (PB67) and warns if any band, ripple or chase names it. No band in this plot does.
- Growth is 1 a day from the plot's first day, and the Drive starts on day 1, so the track fills on day 164. Step 2 adds a test that the finale is set for day 164; if the runner counts the first day differently, the threshold moves by one, and nothing else changes.
- `deadline_day` is 164. With a single fallback route it changes nothing, but it says what the plot is.
- **The hordes are not tracks.** Each is one or two finale parts (section 1.6), removed by the flag its stone sets when lifted, and weakened by the flags the town's jobs set.

**Where DES-4 doesn't hold for this plot.** DES-4 says stopping a source pushes the finale back and a starved plot ends in a weaker finale. In the Drive, nothing pushes the night back: stopping a horde removes its part and leaves the date. The "weaker finale" half still holds in spirit (every horde stopped leaves the dragon alone, the plan's fallback), but it is carried by finale parts, not by a starved track. DES-4a already says this; the README's "Rules the brief left open" should name the Drive as its first case.

### 1.2 Stages [P]

Stages read the clock's progress, so they turn on fixed days. One a month, each with the plan's world line. `ripple_cap` is 0: no ripples are written.

| Stage id | From | Day | World (for the writer and the inspector) |
| --- | --- | --- | --- |
| `first_signs` | 0% | 1 | Animals sit still round a cave at Forgotten Rook; marsh creatures move toward town. |
| `the_grounds_fill` | 17% | 29 | The Black Bridge trolls stop taking toll. Something with wings is seen at dusk from Kell. |
| `the_high_places_burn` | 34% | 57 | The Brindle tops are emptied; travellers go missing on the Brindle road. |
| `every_road_but_one` | 51% | 85 | The Westdowns run east. Every road but the west has something wrong on it. |
| `the_hordes_walk` | 68% | 113 | Every ground empties at once, a day nearer. The hall drinks to empty roads. |
| `in_sight_of_the_walls` | 85% | 140 | The hordes sit within sight of the walls. The country empties into the town. |

`hall_mood` and `effects` stay `[]` (P10).

### 1.3 Tells, agents, pool, withdrawals

- `tells`: `["creatures_ring_a_marker", "red_stone_draws_creatures"]` (section 3).
- `agents`: `["merrick_sloe", "avice_thrale"]`.
- `pool`: `[[1, 8], [47, 56], [103, 119], [129, 133]]` [DC]. The ordinary intake runs before the first wave (days 1 to 8, the tutorial week and the day after it) and in the three gaps with no wave. Decision 2 runs the plot alone "from day 9"; without `[1, 8]` the desk would have no clients at all for the first eight days (found in step 2).
- `withdraws`: `["q029", "q034", "q039", "q041", "q047"]` [DC].
- `start`: no `after` (it starts the game), `gap_days` 0.
- `calendar.months_in_campaign` 7 comes with the content (PB66).

### 1.4 Dated hall talk (`hall_days`)

The three lines for days 161 to 163 in month six go in `hall_days` as written: the gate watchman (161), the Hennet child at the hall door (162), Dunstan Hale (163). The child's line `requires` `hennet_children_brought_down`, set by m6_hennet_children's done bands: if the children were never brought down, there is no Hennet child at the hall door.

### 1.5 The flags that carry the plot

A beat is linked to another only by flags. These are the ones the plot turns on; each band's full list is in the sidecar.

| Flag | Set by | Read by |
| --- | --- | --- |
| `rook_stone_lifted` | m1_rook, `disrupted`; its cause | closes the cause |
| `marshle_stone_lifted` | m4_marshle, `disrupted`; its cause | removes the giant's finale part; excludes m6_abbey_beds; closes w33's concern variant |
| `gallows_stone_lifted` | m2_gallows, `disrupted`; its cause | removes the ogres and the wyrm; excludes m5_covert_night and the east-side variants |
| `bridge_stone_lifted` | m2_bridge, `disrupted`; its cause | removes the trolls; excludes m5_trolls_gone, m6_farmers_joy, w50 |
| `statue_stone_lifted` | m3_brindle_missing, `disrupted`; its cause | removes the owlbears; excludes m6_hennet_children |
| `openshaw_stone_lifted` | m3_bankers_surveyor or m4_openshaws_ranch, `disrupted`; their causes | removes the gryphons and the manticore; excludes m4_openshaws_ranch, m6_wendle_flour |
| `ash_bend_stone_lifted` | m5_trolls_gone, `disrupted`; its cause | removes the trolls; excludes m6_farmers_joy, w50 |
| `covert_stone_lifted` | m5_covert_night, `disrupted`; its cause | removes the ogres and the wyrm |
| `farmers_joy_stone_lifted` | m6_farmers_joy, `disrupted`; its cause | removes the trolls; excludes w50 |
| `old_grounds_emptied` | every band of m5_proving_ground (section 8, item 3) | closes the five old-ground causes |
| `sloe_taken_with_book` | m5_find_sloe, `disrupted` | excludes m6_farmers_joy, m6_salt_road, w51, w52's date variant; finale ranks (section 1.6) |
| `sloe_fled` | m5_find_sloe, `loud_failure` (he leaves by the window) | excludes m6_farmers_joy's breakfast lines (variant); m6_salt_road's variant |
| `sloe_in_the_cells` | m6_salt_road, `disrupted` | the finale garrison report variant; Sloe's status `caught` |
| `town_knows_the_date` | m6_salt_road, every band but `fell_through` and `ignored`; w52 `disrupted`, `hollow` | forewarned night |
| `town_knows_the_order` | m6_wastes_fire, `hollow` and `costly_hollow` (done); m6_salt_road `disrupted` | forewarned night; the full strike slip |
| `thrale_shot_at` | m2_coldwater and m6_wastes_fire, `went_badly` (`loud_failure`) | villain lesson |
| `musclewood_shut` | m3_moor_cats, every band but the done ones | w24 falls through |
| `goblin_peace` | w34 done; m4_south_goblins done | finale helpers and Tanners' Row |
| `met_<client>` | every band of a recurring client's first job | `client_text` variants for their return |

The finale's town flags (wells, bar, portcullis, temple hall, flour, bread line, mason, stable roof, wyvern calf, message birds, rolls) are listed with its parts in 1.6.

### 1.6 The finale

`finale.json` holds today: parts (place, rank, tags, hazards, `revealed_by`, `removed_by`, `weakened_by`, `by_route`, four result texts), waves and results. The draft's defences, "worse if", helpers, entry scenes and return lines wait for P7 (section 8). What goes in now:

**Waves:** `wave_east` (sundown), `wave_river`, `wave_hennet`, `wave_drove`, `wave_low`, `wave_roofs`. Each wave's `text` is the strike slip's wave line; its hall line between waves waits for P7.

**Parts.** Ranks are the draft's; the defence column is the P7 number, recorded now so the balance check below has something to check. `weakened_by` holds the draft's "weakened if" flags; one defence step each once P7 reads defences. Until P7, the stand-in runner reads `weakened_by` as it does today.

| Part | Place | Rank | Tags | Defence (P7) | Removed by | Weakened by | Worse if (P7) | Revealed by |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `ogres_east_gate` | `homes` | C | heavy_combat, beasts | lost | `gallows_stone_lifted`, `covert_stone_lifted` | `east_gate_barred` (w54), `east_portcullis_stuck` (w43 bad) | `east_gate_open` (w43 not done) | `dragon_drives_the_hordes` |
| `under_the_east_wall` | `anvil_row` | A | heavy_combat, traps | disaster | `gallows_stone_lifted`, `covert_stone_lifted` | `east_cellars_cleared` (w41) | | `something_under_the_ground_east` |
| `trolls_tallow_mill` | `tallow_mill` | B | heavy_combat, beasts | lost | `bridge_stone_lifted`, `ash_bend_stone_lifted`, `farmers_joy_stone_lifted` | `flour_on_trestles` (w46) | `flour_condemned` (w46 bad) | `trolls_at_the_ash_bend`, `five_survey_crosses` |
| `owlbears_temple` | `temple` | C | heavy_combat, beasts | lost | `statue_stone_lifted` | `temple_hall_ordered` (w53) | `temple_hall_stampede` (w53 bad) | `owlbears_on_the_hennet_slope` |
| `gryphons_barley_mow` | `barley_mow` | C | flying, beasts | lost | `openshaw_stone_lifted` | `stable_watched` (w51) | | `gryphons_hunt_the_westdowns` |
| `manticore_garrison` | `garrison` | B | heavy_combat, flying, negotiation | costly | `openshaw_stone_lifted` | `wyvern_calf_dead` (m4_wyvern) | `message_birds_lost` (w6 bad) | `manticore_talks` |
| `giant_tanners_row` | `tanners_row` | B | heavy_combat, negotiation | costly | `marshle_stone_lifted` | `goblin_peace` (w34) | `bread_line_broke` (w52 bad) | `giant_is_driven_not_hungry` |
| `dragon_market` | `market_square` | A | flying, heavy_combat, arcane | **disaster** (draft: lost; see below) | never | `archers_on_the_roofs` (m6_wastes_fire done), `market_wells_lidded` (w49) | (dropped; see below) | `dragon_collared` |

**Hazards** (`hazards`, each `{tag, revealed_by}`): ogres, `heavy_combat` revealed by `east_gate_given_up_first`; the wyrm, `traps` (the ground goes first) revealed by `something_under_the_ground_east`; trolls, `heavy_combat` (they get up unless burned) revealed by `troll_finger_in_the_pike`; owlbears, `traps` (they open latches) revealed by `owlbears_try_latches`; gryphons, `flying` revealed by `something_circled_the_town`; manticore, `flying` (spikes outrange bows) revealed by `manticore_spikes_outrange_bows`; giant, `negotiation` revealed by `giant_is_driven_not_hungry`; dragon, `arcane` (the collar) revealed by `dragon_hide_raw_under_collar`.

**Sloe taken with his field book** should lower every horde part's rank by one. `by_route` is keyed by route and the Drive has one route, so there is no field for a rank shift on a flag. Until P7: `sloe_taken_with_book` goes in every horde part's `weakened_by` (one step better instead of a rank lower). Listed in section 8.

**Results** (the draft's, ids prefixed): `drive_town_held` (0 places, +40 awareness), `drive_held_at_cost` (2, +30), `drive_broken_in_places` (4, +15), `drive_broken` (6, +5), `drive_fallen` (8, 0), each with the draft's flags and the dawn scene as `text`. Sloe's status from the garrison disaster (he walks out of the cells) waits for P7's results setting `agent_status`.

### 1.7 The finale against a caseload

**Target assumed:** "a careful player stops two or three hordes and holds the dragon at a cost" (gap analysis 8.5); nobody sent and nothing done leaves the town broken.

**The roster I assumed at day 164 for a careful player** [P]: B 2, C 4, D 6, E 4, F 2, from the starting F 4, E 6, D 5, C 2, B 1. The examiner, needed for C and above, comes on days 78 to 84 and 162 to 168 (a seeded six-month run of `tools/play_month.gd`, seed 7), so promotions to C and B can happen in week 12, and again on days 120 to 126 if P-3 moves the second visit; the random player, for comparison, ends worse than it began (15 deaths, 5 of 12 exams passed). That makes one B party and three or four C parties the most a careful player can field on the night.

**How a party moves a part,** worked from `data/tuning.json` (`fit.base` 65, `fit.per_rank_gap` 15, +5 a covered tag, the roll 1 to 100, the tier margins), assuming two covered tags and the hazards known. Steps: triumph +2, clean success +1, costly 0, retreat or bad failure −1, disaster −1 and the party lost.

| Party against part | Fit | Triumph | Clean | Costly | Worse | Party lost | Expected steps |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Same rank | 75 | 35% | 25% | 15% | 25% | 0% | +0.70 |
| One rank short | 60 | 20% | 25% | 15% | 40% | 0% | +0.25 |
| Two ranks short | 45 | 5% | 25% | 15% | 45% | 10% | −0.20 |
| Three ranks short | 30 | 0% | 15% | 15% | 45% | 25% | −0.55 |

So a party helps only within one rank of its part, and a C party sent at the dragon or the wyrm does more harm than good. That is the lesson the night teaches about whom to send.

**Three cases,** against the draft's defences:

| Case | Hordes stopped | Town jobs | Places lost | Result |
| --- | --- | --- | --- | --- |
| Nothing done, nobody sent | 0 | none | 6 (ogres, wyrm, trolls, owlbears, gryphons, dragon) | Broken. As the draft intends |
| Careless | 0 | the last-days jobs only (54, 53, 46, 49) | 3 (the wyrm, the gryphons, the dragon), 4 if a party sent too high is beaten | Broken in places |
| Careful | 3 (Marshle, the statue, Openshaw's, all by month four) | 54, 41, 46, 49, the Wastes job | 1 (the wyrm, with a B party sent: lost) | Held, at a cost. **On target** |

**One change to hit the target** [P]: the dragon's defence goes from lost to **disaster**, and its "worse if the wells are fouled" is dropped. As drafted, archers on the roofs and lidded wells lift "lost" two steps to "won" with nobody sent, so the dragon is beaten by paperwork. With disaster as its defence, the two jobs bring it to costly, and a B party then holds it at a cost most nights and wins it one night in five, which is the target. Dropping the "worse if" stops the wells counting twice (missing the job already leaves the step untaken).

Step 2 checks this with `tools/balance.gd` against the finale parts as quests, and with a seeded careful-player run once P7's stand-in reads defences. Until then the table above is arithmetic, not play.

---

## 2. The villain record

`data/villains/lazar_scarle.json`.

### 2.1 The necromancer [P]

- **Name: Lazar Scarle.** `short_name` "Scarle". Neither name, nor anything close, is in `data/townsfolk/`, `data/staff/`, `data/cast/`, the adventurers, the charter names or any draft. I avoided the surnames and first names already used (Ashby, Vane, Venn, Vell, Crane, Thorn, Morrow, Moor, Os-, Tha-). "Lazar" points at raising the dead without saying it; the player never hears it in this plot (VIL-1: never named on screen until learned).
- **Figure:** `Warlock`, the existing code-drawn figure (drawn art is cut).
- **Calling cards** (villain-scope facts): `scarle_keeps_count` and `scarle_promises_the_dead_back` (section 3.1). Both reach the clerk only through Sloe.
- **Awareness reactions** (0 to 100, inspector-only until reactions are structured, RUN-12):

| Level | Text |
| --- | --- |
| 10 | The stones' maker hears that a red stone was lifted out of the ground near Thornwick, and asks Sloe which hands lifted it. |
| 20 | **Thrale's burning** (gap analysis 9.6, VIL-6). See 2.3. |
| 40 | Scarle writes one line in a letter Sloe will never read: the guild at Thornwick keeps a good desk. |
| 60 | Scarle counts the guild among the things to be dealt with before the next stones are cut. |

- **What raises awareness in the plot** [P]: each stone lifted +5 (seven possible); Sloe caught +10; a shot at Thrale (`thrale_shot_at`) +5; the party seen at Thrale's camp (m6_wastes_fire done) +5. A careful player who lifts three stones and takes Sloe reaches about 25 before the night, so the burning lands in month five or six. The night's result then adds its +40 to 0.
- **Villain lessons** (`villain_lessons`):

| Id | After results | Requires | Sets | Text |
| --- | --- | --- | --- | --- |
| `count_the_guild` | `drive_town_held`, `drive_held_at_cost` | | `scarle_counts_the_guild` | Beaten at the walls, Scarle counts the guild as a thing to be planned for. |
| `no_more_surveyors` | any | `sloe_taken_with_book` or `sloe_in_the_cells` | `scarle_trusts_no_hireling` | Scarle will not trust his stones to a hired man again. |
| `thrale_remembers` | any | `thrale_shot_at` | `thrale_bears_the_guild_a_grudge` | Thrale remembers who shot at her. |

- **The hunt:** `{"needs": [], "plot": ""}` for now. The hunt plot isn't written. When it is, its needs should be `scarle_keeps_count`, `scarle_promises_the_dead_back` and facts from plots 2 and 3.

### 2.2 Merrick Sloe

`id` `merrick_sloe`, short "Sloe", figure `Merchant`, `returns: false` [D: only Sloe can be caught or killed here].

- **Facts** (agent scope): the Sloe facts in 3.1.
- **`if_caught`:** `facts`: `scarle_promises_the_dead_back`, `scarle_keeps_count`, `thrale_named`, `sloe_stone_ledger`, `red_stone_draws_creatures`, `night_is_the_dark_of_the_moon`, `night_order_east_first`; `scene`: one node, his line from the salt road, "I have put them where she asked. What she does with them is hers." His questioning is otherwise written as debrief answers (m5_find_sloe, m6_salt_road), as the gap analysis (2.4) noted.
- **Reactions:** none [D]. A lifted stone stays lifted.
- **Status:** `caught` from m5_find_sloe `disrupted` and m6_salt_road `disrupted` (`agent_status`, S28). `gone` on day 156 isn't expressible (no dated status); he simply stops appearing, because every Sloe-present job `excludes` the salt road's flags or lies before day 156.

### 2.3 Avice Thrale

`id` `avice_thrale`, short "Thrale", figure `Ranger`, `returns: true` [D: she carries on into plot 2].

- **Facts:** the Thrale and dragon facts in 3.1.
- **`if_caught`:** empty: she can't be caught here, and no band sets her status.
- **Her reaction (gap analysis 9.6, VIL-6) [D in principle, P in detail].** At awareness 20 she burns somewhere the guild helped: the farm or fold of the latest **done** major-sign job outside the walls, from this list in order, skipping any already lost: Crown Meadow Farm (m4_crown_meadow), Ned Gallow's fold (m2_gallows), Agatha Penn's top fold at Coldwater (m2_coldwater), Hob Fenner's farm at Upper Hennet (m3_upper_hennet_goats), Steve's Place (w13). The hall hears it the next day, from a carter: "...burned to the ground at [place], the night before last. Not a beast taken. The farmer says something stood on the roof ridge first and looked at the house a long while, the way you'd read a name off a door." Agent reactions are not in the template (they wait for world effects, P10); until then it goes in the villain's reactions at level 20, inspector only. Section 8.

---

## 3. The facts

Every clue in the drafts, as a fact. 61 facts: 2 calling cards for the villain, 15 for Sloe, 9 for Thrale and the dragon, 25 plot facts and 10 beat facts. 25 are **key**, and each has two ways or more.

**How each way is written** (`ways` below):

- **I** an interview answer (P4 plays it; the data goes in now). The confidence is **likely** where the client saw it themselves and **hearsay** where they pass on what someone told them. **Ig** is a question that opens after another.
- **O** an observation, by skill and level; **reported**. A party without the skill says the `unnoticed` line and records nothing.
- **L** a loot item, learned at **confirmed** when appraised in the Magic Room (DEB-5).
- **C** Sloe caught (`if_caught`), **reported**.

Two sources raise confidence a level (FCT-3). Where a fact is outside the walls, `region_place` names the nearest place on the region map; `place` is a town place or `""`. All land in `notes` (the case notes page, FCT-5) until the clerk's map exists; none is `map` yet.

### 3.1 Villain and agent scope

| Id | Scope | Kind | Region / place | The fact | Ways |
| --- | --- | --- | --- | --- | --- |
| `scarle_keeps_count` | villain | thread | | The one who makes the stones keeps count of the bone in each. | O m5_find_sloe "who is paying him" (Persuasion 3); C |
| `scarle_promises_the_dead_back` | villain | thread | | Whoever pays Sloe has promised him his wife back, nine years dead. | O m5_find_sloe "what Sloe said" (Persuasion 2); O m6_salt_road "where he was going" (Persuasion 3); C |
| `surveyor_before_the_trouble` | Sloe | supporting | | A polite young surveyor came to each troubled place before the trouble began. | I m1_rook "whether anyone has been out there" (likely); I m2_bridge (hearsay); I m4_marshle (likely); Ig m4_openshaws_ranch (likely); Ig m6_hennet_children (hearsay) |
| `sloe_named` | Sloe | **key** | `barley_mow` | The surveyor is Merrick Sloe, engaged by the Exchange, lodging at the Barley Mow. | I m3_bankers_surveyor "what Sloe is like" (likely); I m4_surveyors_chain "why this surveyor" (likely) |
| `sloe_out_at_night` | Sloe | supporting | `barley_mow` | Sloe has his own key to the Barley Mow's yard gate and is out most nights. | Ig m3_bankers_surveyor "where Sloe lodges" (hearsay); O w43 "about the tracks" (Survival 2); I w51 "why it will happen again" (likely) |
| `sloe_buries_stones_at_markers` | Sloe | **key** | | Sloe kneels at cairns, boundary stones and milestones, and leaves something under them. | Ig m2_gallows "how he built it" (likely); O m3_bankers_surveyor "what Sloe did there" (Perception 2); Ig m4_openshaws_ranch (likely); I m5_find_sloe "where Sloe might be" (hearsay); Ig m5_proving_ground "what she saw on the road" (likely) |
| `sloe_parcels_from_kell` | Sloe | supporting | `kell` | Three small, very heavy parcels sewn in lead, "survey weights", were collected for Sloe at Kell. | I m5_find_sloe "what he has found", Ig "about the receipt" (likely) |
| `sloe_has_the_gate_drawings` | Sloe | **key** | `garrison` | Sloe kept a copy of every gate drawing he made for the watch. | I m4_surveyors_chain, pressed (likely); O m4_surveyors_chain "what he measured" (Perception 2) |
| `east_gate_given_up_first` | Sloe | **key** | `homes` | The constable told Sloe the east gate is the one he would give up first. | I m4_surveyors_chain, pressed (likely); I w43 "why forest hornets would nest in a gate" (hearsay) |
| `sloe_asked_about_the_clerk` | Sloe | supporting | | Sloe asked the clerk's people how many parties are out, on which roads, and which gate the guild would go to first. | O m4_surveyors_chain "what he is like" (Persuasion 2), "what he asked them" (Persuasion 1) |
| `sloe_has_a_wife` | Sloe | supporting | | Sloe said he had a wife; then that he has. | O m4_surveyors_chain "whether he spoke about himself" (Persuasion 2) |
| `sloe_studied_waymark_sheets` | Sloe | supporting | `reading_room` | Sloe asked for the old survey's waymark sheets on his second day and kept them out all spring. | I w40 "which papers", "what the waymark sheets are" (likely) |
| `five_grounds_on_the_waymark_sheets` | plot | **key** | `reading_room` | The waymark sheets have pinholes at the five grounds, with rows of smaller ones leading in toward the town. | O w40 "about the waymark sheets" (Lore 2); L w40 the waymark sheets (`done` band) |
| `sloe_stone_ledger` | Sloe | **key** | | Sloe's field book: three trial stones, five large at the grounds, fifteen small, three to a road, each a day nearer. | O m5_find_sloe "about the book" (Lore 1); L m5_find_sloe the field book (`disrupted` band); C |
| `five_survey_crosses` | Sloe | **key** | | The gate drawings mark five "survey points": Farmer's Joy, Hennet Watch, Old Normak's Hill, Gothda's Rest, West Watch. | I m6_farmers_joy "who the man is", Ig "where the other two are" (likely); L the field book |
| `sloe_rode_west` | Sloe | supporting | `cairn_on_the_old_salt_road` | Sloe paid his bill on day 156 and rode west on the old salt road, a day ahead, at a walk. | I m6_salt_road opening, "where Sloe is now" (likely) |
| `sloe_routed_round_villages` | Sloe | thread | `wendle` | The hordes were walked round the villages on purpose. | O m6_wendle_flour "about Wendle" (Persuasion 1); Ig m6_wendle_flour "about the well" (hearsay); O m6_salt_road "why he left one road clear" (Persuasion 2) |
| `night_is_the_dark_of_the_moon` | plot | **key**, `warns_days` 8 | | The night is the dark of the moon, eight nights after Sloe left. | I m6_salt_road "exactly what Sloe said" (likely); O w52 "what the line talks about" (Persuasion 1; hearsay in the fiction, recorded as reported); O m6_salt_road "what Sloe said about the night" (Persuasion 2); C |
| `salt_road_kept_clear` | Sloe | thread | `cairn_on_the_old_salt_road` | The old salt road has nothing wrong on it: Sloe kept it clear as the one way out. | O m6_salt_road "about the road" (Survival 1); O m6_wendle_flour "about the river way" (Survival 1) |
| `dragon_empties_the_dens` | Thrale | thread | `coldwater` | Something burns out each den in turn and waits for what lives there to run. | O m2_coldwater "about the dens" (Survival 2); O m1_kell_giant "what he said" (Persuasion 2); O m3_manticore "about its crag" (Survival 2); Ig m1_kell_giant "the miners' sheep" (hearsay) |
| `a_rider_on_the_dragon` | Thrale | thread | | Someone tall rides the dragon and whistles to it. | O m2_coldwater "about the hill goblins" (Persuasion 1); Ig m3_manticore "the smoke on the crag" (hearsay); O m5_covert_night "what drove them" (Perception 2) |
| `dragon_collared` | Thrale | **key** | | The dragon is young and dark red, with an iron collar and a red stone that flares when it turns. | O m2_coldwater "about the dragon" (Lore 2); O m5_covert_night "what drove them" (Perception 2); Ig m2_coldwater "about the miners" (hearsay) |
| `dragon_hide_raw_under_collar` | Thrale | supporting | | The hide under the collar is rubbed raw; the dragon obeys her out of fear. | O m6_wastes_fire "about the dragon" (Lore 2) |
| `dragon_drives_the_hordes` | Thrale | **key** | `newtons_barrow` | The dragon drives the gathered creatures from behind, like cattle; it rehearsed in Huge Covert. | Ig m5_covert_night "about the red light" (likely); O m5_covert_night "what she did" (Perception 2) |
| `thrale_named` | Thrale | supporting | | The woman on the dragon is Avice. She believes in it; Sloe only thought it worth it. | O m5_find_sloe "whether he is working alone" (Persuasion 2); C |
| `thrale_camp_on_the_wastes` | Thrale | supporting | `newtons_barrow` | Thrale is camped with the dragon in a hollow a day east, packed to move. | I m6_wastes_fire (likely); O m6_wastes_fire "whether she saw them" (Persuasion 1) |
| `night_order_east_first` | plot | **key**, `warns_days` 3 | | She begins in the east at sundown, then north, west and south, then the town. | O m6_wastes_fire "about the stones on the ground" (Perception 2); O m6_salt_road "what Sloe said about the night" (Persuasion 2); C |
| `thrale_not_paid` | Thrale | thread | | Nobody is paying Thrale. | O m6_wastes_fire "what she is like" (Persuasion 2) |
| `something_circled_the_town` | Thrale | supporting | `barley_mow` | Something flew once round the whole town, high, looking. | O w51 "what was seen from the roof" (Perception 2) |

### 3.2 Plot scope (`facts.json`)

| Id | Kind | Region / place | The fact | Ways |
| --- | --- | --- | --- | --- |
| `creatures_ring_a_marker` | **key** (tell) | | The gathered creatures lie in a ring round one marker, a cairn, a boundary stone, a milestone or a post, and won't leave it. | I m2_gallows "what the ogres do" (likely); O m3_brindle_missing (Lore 1); O m4_marshle (Lore 2); O m5_trolls_gone (Survival 2); I m6_hennet_children (likely); O m6_farmers_joy (Lore 1) |
| `red_stone_draws_creatures` | **key** (tell) | | A warm red stone buried under a marker draws creatures to it; boxed in lead, they scatter. | L each red stone (nine loot items, one per `disrupted` band and cause); C |
| `creatures_starving_and_bitten` | thread | | The creatures coming in are starving, and bitten by something much bigger. | O m1_morning_glory, m1_east_foxes, w1, w3, w8, w9 and others (Animal handling 1 to 2) |
| `creatures_pass_toward_town` | thread | `morning_glory_ranch` | They don't stop: they pass through toward the town. | Ig m1_morning_glory "about the boy" (hearsay); O m1_morning_glory "what she means" (Perception 1); O w1, w4 (Perception) |
| `creatures_burned` | thread | | The big creatures are burned. | O m1_kell_giant (Medicine 1), m2_gallows (Lore 1), m3_brindle_missing (Survival 2), w13 (Animal handling 2), w15 (Medicine 1), w21 (Perception 2) |
| `creatures_watch_the_sky` | thread | | They watch the sky, and lie flat for a shadow. | O m1_kell_giant (Perception 1), w13, w15, w23; Ig m4_crown_meadow (likely) |
| `each_wave_from_one_side` | thread | | Each wave comes from one side, after something bigger settled there. | O m1_east_foxes "what is beyond the gate" (Survival 2); O w4 (Perception 1); O w24 (Survival 2) |
| `high_creatures_climb` | thread | | High creatures come down and climb the nearest high thing. | O w21 (Perception 2), w23 (Animal handling 1) |
| `goblins_fleeing_the_giant` | supporting | `marshle_conquest` | The goblins are fleeing a giant at the stone house in the marsh, not raiding. | O m4_south_goblins (Persuasion 2, twice); O w31 (Persuasion 1), w32 (Persuasion 2), w33 (Perception 2), w34 (Persuasion 1) |
| `giant_is_driven_not_hungry` | **key** | `marshle_conquest` | The hill giant was burned out of his cave and is afraid; he doesn't want what he's sent to. | O m1_kell_giant "what he said" (Persuasion 2); I m6_abbey_beds "what the giant is doing" (likely); O m6_abbey_beds "about the giant" (Perception 1) |
| `something_under_the_ground_east` | **key** | `briar_glen_co_lead_mine` | Something huge goes under the ground east of the town, west toward it, leaving sand. | O w41 (Survival 2), w44 (Lore 2), m5_briar_glen "the round tunnel" (Lore 2), m5_covert_night "the furrow" (Survival 1); L m5_briar_glen the scale (`hollow` band) |
| `sand_wyrm_from_the_sandfall` | supporting | `the_sandfall` | The tunnel comes down from a dry basin of sand in the high mountains. | O m5_briar_glen "where the tunnel leads" (Survival 2); L the scale |
| `hordes_moving_nearer` | **key** | | Each gathering has moved a day nearer the town since the old grounds emptied. | I m5_covert_night "how near the town" (likely); O m5_trolls_gone "how far" (Survival 1); O m5_proving_ground (Perception 2); O m6_farmers_joy (Survival 1) |
| `trolls_at_the_ash_bend` | **key** | `river_watch` | The trolls have waded a day down the Ash to a wide bend. | I w36 "why they left the river" (hearsay); I m5_proving_ground "why she is late" (likely); O m5_trolls_gone "where the trolls are now" (Survival 2) |
| `troll_finger_in_the_pike` | supporting | `lower_quay` | A pike off the quay had swallowed a grey finger with a nail like a slate: a troll's. | O w9 "what was in it" (Lore 2) |
| `owlbears_try_latches` | supporting | `upper_hennet` | The owlbears try the latches. | I m6_hennet_children "what the owlbears do" (likely); O m6_hennet_children "the tanner's door" (Perception 1) |
| `owlbears_on_the_hennet_slope` | supporting | `upper_hennet` | The owlbears lie a day from the north-west gate, across the Hennet road. | I m6_hennet_children (likely) |
| `owlbears_sleep_by_day` | supporting | `upper_hennet` | Owlbears sleep hard from mid-morning until the light goes. | O m6_hennet_children "about the owlbears" (Animal handling 2) |
| `gryphons_hunt_the_westdowns` | supporting | `crown_meadow_farm` | Gryphons hunt the Westdowns from the air, dropping what they carry. | O m4_crown_meadow (Survival 2, Perception 2); O m3_manticore (Lore 1) |
| `manticore_talks` | supporting | `high_pass` | The manticore talks, and can be talked to. | O m3_manticore "whether it spoke" (Persuasion 2) |
| `manticore_spikes_outrange_bows` | supporting | `high_pass` | The manticore throws its spikes further than a bow shoots. | I m3_manticore "what a manticore is like" (likely) |
| `animals_go_west` | thread | | Every animal turned loose goes west. | O w28 (Animal handling 2), w45 (Animal handling 1), w47 (Animal handling 1), w48 (Survival 1) |

### 3.3 Beat scope

| Id | Beat | Kind | Region / place | The fact | Ways |
| --- | --- | --- | --- | --- | --- |
| `rook_cave_hums` | m1_rook | **key** | `forgotten_rook` | The cave at Forgotten Rook hums, from a crack in its floor. | I "what is in the cave" (likely); O "about the cave" (Perception 2) |
| `rook_camp_pegs` | m1_rook | supporting | `forgotten_rook` | Someone camped there in spring and pegged out how near the animals came. | O "whether anyone had been there" (Survival 2) |
| `gallows_cairn_built_round_one_stone` | m2_gallows | **key** | `barrow_on_gallows_hill` | The surveyor rebuilt the Gallows Hill cairn round one stone set first. | Ig "how he built it" (likely); O "about the cairn" (Perception 2) |
| `new_mortar_under_east_arch` | m2_bridge | **key** | `black_bridge` | There is fresh mortar in the east footing of the Black Bridge, where the surveyor worked. | I "whether anyone has been at the bridge" (hearsay); O "about the east arch" (Perception 2); Ig m5_trolls_gone "about the chisel marks" (hearsay) |
| `brindle_missing_at_the_statue` | m3_brindle_missing | **key** | `broken_statue` | Everyone lost on the Brindle road reached the Broken Statue at about noon. | I "which way he rides", Ig "about her list" (likely); O "how Fairlie died" (Medicine 1) |
| `sloe_cleared_openshaw_home_paddock` | m3_bankers_surveyor | **key** | `openshaws_ranch` | Sloe told Openshaw to move his stock off the home paddock for a month. | I "what Sloe told him" (hearsay); O "exactly what Sloe said" (Persuasion 1) |
| `sloe_knelt_at_openshaw_boundary_stone` | m3_bankers_surveyor | **key** | `openshaws_ranch` | Sloe knelt a long time at the home paddock's corner boundary stone. | O "what Sloe did there" (Perception 2); Ig m4_openshaws_ranch "the man who came" (likely) |
| `giant_sits_against_boundary_stone` | m4_marshle | **key** | `marshle_conquest` | The giant sits with his back to the old boundary stone in the ruins. | I "what Brother Wystan saw" (hearsay); O "about the boundary stone" (Lore 2) |
| `horde_round_the_split_oak_milestone` | m5_covert_night | **key** | `newtons_barrow` | The east horde sits round the milestone by the split oak on the barrow road. | I "where they stopped" (likely); O "what is on the barrow road" (Perception 2); I m5_kell_letter "what is on the roads" (hearsay) |
| `trolls_face_a_boundary_post` | m5_trolls_gone | supporting | `river_watch` | At the bend the trolls face one old boundary post. | O "where the trolls are now" (Survival 2) |

The loot items (3.5) aren't facts; appraising one records its fact.

### 3.4 Warnings

| Fact | `warns_days` | From | Earliest the clerk can hear it |
| --- | --- | --- | --- |
| `night_is_the_dark_of_the_moon` | 8 | the ostler (m6_salt_road), the bread line (w52), Sloe | day 156 |
| `night_order_east_first` | 3 | Thrale's camp (m6_wastes_fire), Sloe | day 161 (the party back) |

Either one known makes the night **forewarned** (FIN-1): the guild master comes at the first candle. Neither: taken by surprise, at dusk.

### 3.5 Loot

| Item | From | Fact when appraised |
| --- | --- | --- |
| A red stone in a lead box (nine: Rook, Gallows, Bridge, Statue, Openshaw, Marshle, the Ash bend, Huge Covert, Farmer's Joy) | each `disrupted` band, and each cause's `done` band | `red_stone_draws_creatures` |
| Sloe's field book | m5_find_sloe `disrupted` | `sloe_stone_ledger` |
| The waymark sheets | w40 `done` (`hollow`) | `five_grounds_on_the_waymark_sheets` |
| A scale like a cartwheel of horn | m5_briar_glen `hollow` | `sand_wyrm_from_the_sandfall` |

All `kind: "plot"`, `value` 0: evidence, not goods.

---

## 4. Disruption conditions and causes

Twelve jobs can be undone at their cause (the gap analysis counted "about ten"; the drafts give twelve, counting the two Openshaw jobs and the two chances at Sloe). Each slip's `disruption` and its `cause.condition` are the same. Every condition names a fact the clerk can learn **before dispatch**, from this job's own interview unless the table says otherwise. FCT-8: any confidence will do.

| Job | Condition: facts | Tags the party must cover | Findable before dispatch from | Cause: region place, rank, distance, road | Cause closes on |
| --- | --- | --- | --- | --- | --- |
| m1_rook | `rook_cave_hums` | beasts (moving the stag without killing it) | its interview | `forgotten_rook`, E, 1, `low_road` | `rook_stone_lifted`, `old_grounds_emptied` |
| m2_gallows | `gallows_cairn_built_round_one_stone` | | its interview (gated) | `barrow_on_gallows_hill`, C, 3, `barrow_road` | `gallows_stone_lifted`, `old_grounds_emptied` |
| m2_bridge | `new_mortar_under_east_arch` | negotiation (the old troll lets them under for salt beef) | its interview | `black_bridge`, C, 3, `toll_road` | `bridge_stone_lifted`, `old_grounds_emptied` |
| m3_brindle_missing | `brindle_missing_at_the_statue` | heavy_combat (six owlbears, if one wakes) | its interview | `broken_statue`, C, 3, `north_road` | `statue_stone_lifted`, `old_grounds_emptied` |
| m3_bankers_surveyor | `sloe_cleared_openshaw_home_paddock` | negotiation (Openshaw's leave) | its interview | `openshaws_ranch`, D, 3, `hill_path` | `openshaw_stone_lifted`, `old_grounds_emptied` |
| m4_openshaws_ranch | `sloe_knelt_at_openshaw_boundary_stone` | | its interview (gated), or m3_bankers_surveyor's observation | `openshaws_ranch`, B, 3, `hill_path` | `openshaw_stone_lifted`, `old_grounds_emptied` |
| m4_marshle | `giant_sits_against_boundary_stone` | wilderness (another way in than the causeway) | its interview | `marshle_conquest`, B, 2, `low_road` | `marshle_stone_lifted`, `old_grounds_emptied` |
| m5_trolls_gone | `trolls_at_the_ash_bend` | wilderness | w36's interview (day 121) or m5_proving_ground's (day 120). Not Varga's own: she doesn't know where they went | `river_watch`, C, 2, `toll_road` | `ash_bend_stone_lifted`, `sloe_taken_with_book` |
| m5_covert_night | `horde_round_the_split_oak_milestone` | | its interview; also m5_kell_letter's | `newtons_barrow`, B, 1, `barrow_road` | `covert_stone_lifted`, `sloe_taken_with_book` |
| m5_find_sloe | `sloe_buries_stones_at_markers` | wilderness (four roads, at night) | its interview; m2_gallows, m3_bankers_surveyor and m4_openshaws_ranch before it | none (see below) | |
| m6_farmers_joy | `five_survey_crosses` | | its interview | `farmers_joy`, B, 1, `north_road` | `farmers_joy_stone_lifted` |
| m6_salt_road | `sloe_rode_west` | | its interview | none (see below) | |

- **The noon trick** (gap analysis 8.4) is in the cause's `done` ending as a fact the party used, not a choice the clerk made. Where a fact says they sleep (`owlbears_sleep_by_day`), it isn't part of a condition, because it is learned only after the stone moved.
- **The two Sloe jobs have no cause block.** A cause is a place that stays open; Sloe is a man on the road. Taking him is one dispatch, as written.
- **The old grounds close on day 120 or so.** Sloe lifts the five large stones in week 18 (plan); `old_grounds_emptied` closes those causes (section 8, item 3, on how it is set).
- **Each cause's own debrief** (`endings`, `harms`, `next`) is the slip's "They got to the cause" text recast: `done` is the slip's `concern.undone` turned into an ending ("We're back from…"), `driven_off` and `went_badly` the slip's own, `next.done` the slip's `next.undone`. The converter assembles it; no new words but the opening clause, which the shared lines supply.
- **Bands:** a slip's `disrupted` and `costly_disrupted`, and a cause's `done`, set the stone's flag, add +5 awareness and carry the red stone loot; `hollow` and `costly_hollow` set nothing for the stone. Sloe's: `sloe_taken_with_book` (+10 awareness, `agent_status` `caught`) and `sloe_in_the_cells` (`caught`).

---

## 5. Numbers for the 87 jobs

One row a job. Ids: `m<month>_<name>` for the 32 major signs (the month draft's order) and `wNN` for the 55 wave jobs (the wave drafts' numbers); the converter names each beat and its one slip by the id, and the wave files `wNN_<slug>` from the heading.

**How the numbers were set** [P]:

- **Claimed and true rank.** Wave jobs claim F or E, as the wave notes say; majors claim what the client thinks it is, and the truth is what the "really going on" paragraph shows. A job is never more than two ranks above its claim (`interview.max_rank_steps_above_claim`).
- **Reward** is the going rate for the claimed rank (`quests.going_rate`: F 100, E 200, D 400, C 800, B 1600): PB48 retired the slip's own reward, so this column is what the game will pay, not a field. Paid on the tier's multiplier as any quest.
- **Distance** is the straight line from the guild (32, 32) to the region place on `data/region/map.json`, at `cell_days` 0.25 a cell, rounded, at least 1 outside the walls; 0 in town. That matches every distance the drafts give (Coldwater 5.4, Briar Glen 5.3, the Black Bridge 3.4, the high pass 7.7).
- **Work days** from the draft's own account ("two days", "five nights"); 1 where it says nothing.
- **Deadline** from the fixed clocks in gap analysis 9.7 where there is one (marked •), else from what the client says will happen and when; for the rest, twice the distance plus the work plus a margin by patience.
- **Party**: asked, then the truth's `party_min` to `party_max` (the game's party is 1 to 4, so the drafts' "six people" and "eight people" become 4; section 7).
- **Appear**: the first day the beat can post, and the last day of the window the draft gives (`appear.days` [first, first], `window_days` last − first + 1). Majors in months one to five from the plan's weeks and the clocks in their interviews; month six and the waves as written.
- **Road**: a `data/roads/` id. The Hennet, Brindle, drove, Kell and salt roads have no road file; they take the nearest (section 7, decision P-6).
- **Fell through**: TB means the draft wrote a Turned back ending and the job can't fall through; a number is `fell_through.chance` (the brief's proposed 10; 15 where the client is plainly shopping around); "flag" names the flag that makes it fall through.

| Job | Title | Claimed / true | Reward | Place / region place | Dist | Work | Deadline | Party | Patience | Appear (window) | Road | Visible tags | Hidden | Fell through |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| m1_rook | Dog in the cave | E / E | 200 | `country_round` / `forgotten_rook` | 1 | 1 | 8 | 3 (2 to 4) | urgent | 12 to 16 (5) | `low_road` | beasts, wilderness |  | TB |
| m1_morning_glory | Snakes at the ranch | E / E | 200 | `country_round` / `morning_glory_ranch` | 1 | 2 | 6 | 2 (2 to 4) | urgent | 9 to 13 (5) | `low_road` | beasts |  | 10 |
| m1_kell_giant | Giant on the Kell road | D / C | 400 | `country_round` / `kell` | 2 | 1 | 5 • | 3 (2 to 4) | ordinary | 22 to 26 (5) | `toll_road` | negotiation | heavy_combat | TB |
| m1_east_foxes | Foxes in the east lanes | F / E | 100 | `homes` | 0 | 2 | 7 • | 2 (2 to 3) | urgent | 17 to 21 (5) |  | beasts |  | 10 |
| m2_gallows | Ogres on Gallow's grazing | D / C | 400 | `country_round` / `barrow_on_gallows_hill` | 3 | 1 | 6 | 4 (3 to 4) | urgent | 36 to 40 (5) | `barrow_road` | heavy_combat, wilderness | beasts | TB |
| m2_bridge | Quiet at the Black Bridge | C / B | 800 | `country_round` / `black_bridge` | 3 | 2 | 10 | 3 (3 to 4) | ordinary | 33 to 37 (5) | `toll_road` | negotiation | heavy_combat | TB |
| m2_lampreys | Lampreys in the race | F / E | 100 | `tallow_mill` | 0 | 2 | 3 • | 2 (2 to 4) | brisk | 31 to 35 (5) |  | beasts |  | 15 |
| m2_coldwater | Smoke over Coldwater | D / C | 400 | `country_round` / `coldwater` | 5 | 1 | 14 | 3 (2 to 4) | ordinary | 47 to 51 (5) | `hill_path` | flying, wilderness |  | TB |
| m2_gothdas_wolves | Wolves at Gothda's Rest | E / D | 200 | `country_round` / `gothdas_rest` | 1 | 2 | 8 • | 3 (3 to 4) | urgent | 40 to 44 (5) | `barrow_road` | beasts | heavy_combat | TB |
| m3_upper_hennet_goats | Goats at Upper Hennet | E / D | 200 | `country_round` / `upper_hennet` | 2 | 2 | 7 | 3 (3 to 4) | urgent | 59 to 63 (5) | `north_road` | beasts |  | TB |
| m3_brindle_missing | Missing on the Brindle road | D / C | 400 | `country_round` / `broken_statue` | 3 | 1 | 10 | 3 (3 to 4) | desperate | 66 to 70 (5) | `north_road` | beasts, wilderness | heavy_combat | TB |
| m3_bankers_surveyor | The banker's surveyor | E / D | 200 | `country_round` / `openshaws_ranch` | 3 | 1 | 9 | 2 (2 to 3) | brisk | 66 to 70 (5) | `hill_path` | negotiation | flying | TB |
| m3_manticore | Manticore in the high pass | C / B | 800 | `country_round` / `high_pass` | 8 | 2 | 21 | 4 (3 to 4) | urgent | 80 to 84 (5) | `hill_path` | beasts, heavy_combat | negotiation | TB |
| m3_moor_cats | Cats in Musclewood | E / D | 200 | `country_round` | 1 | 2 | 7 | 3 (2 to 4) | ordinary | 73 to 77 (5) | `north_road` | beasts |  | 10 |
| m4_crown_meadow | Deer at Crown Meadow | E / D | 200 | `country_round` / `crown_meadow_farm` | 1 | 2 | 6 | 3 (3 to 4) | urgent | 86 to 90 (5) | `hill_path` | beasts | flying | TB |
| m4_south_goblins | Goblins on the south side | E / D | 200 | `homes` | 0 | 1 | 3 | 3 (2 to 4) | urgent | 95 to 99 (5) |  | heavy_combat | traps | 10 |
| m4_marshle | Ruins at Marshle Conquest | D / B | 400 | `country_round` / `marshle_conquest` | 2 | 2 | 8 | 4 (3 to 4) | ordinary | 98 to 102 (5) | `low_road` | heavy_combat, wilderness | beasts | TB |
| m4_wyvern | Wyvern at the high pasture | D / C | 400 | `country_round` / `high_pasture` | 7 | 2 | 18 | 3 (3 to 4) | brisk | 86 to 90 (5) | `hill_path` | flying, beasts | heavy_combat | TB |
| m4_openshaws_ranch | Openshaw's Ranch | C / B | 800 | `country_round` / `openshaws_ranch` | 3 | 1 | 6 | 4 (3 to 4) | desperate | 101 to 105 (5) | `hill_path` | flying, beasts | heavy_combat | TB |
| m4_surveyors_chain | The surveyor's chain | F / F | 100 | `thornwick` | 0 | 3 | 5 | 2 (2 to 2) | brisk | 106 to 110 (5) |  | negotiation |  | 10 |
| m5_trolls_gone | Where the trolls went | D / C | 400 | `country_round` / `river_watch` | 3 | 2 | 10 | 3 (3 to 4) | ordinary | 124 to 128 (5) | `toll_road` | wilderness | heavy_combat, beasts | TB |
| m5_proving_ground | The proving ground | E / E | 200 | `country_round` / `old_quarry_and_proving_ground` | 1 | 2 | 7 | 3 (3 to 4) | brisk | 120 to 124 (5) | `low_road` | beasts, flying |  | 10 |
| m5_briar_glen | Men under Briar Glen | C / B | 800 | `country_round` / `briar_glen_co_lead_mine` | 5 | 2 | 10 • | 4 (4 to 4) | desperate | 128 to 131 (4) | `old_mine_track` | wilderness, traps | heavy_combat | TB |
| m5_kell_letter | The letter from Kell | D / C | 400 | `country_round` / `kell` | 3 | 2 | 16 | 3 (2 to 4) | desperate | 129 to 133 (5) | `toll_road` | wilderness | beasts, heavy_combat | 10 |
| m5_covert_night | The night in Huge Covert | D / B | 400 | `country_round` / `newtons_barrow` | 2 | 2 | 5 • | 2 (2 to 3) | desperate | 136 to 139 (4) | `barrow_road` | wilderness, beasts | heavy_combat | TB |
| m5_find_sloe | Find Mr Sloe | D / C | 400 | `country_round` / `newtons_barrow` | 2 | 3 | 8 | 2 (2 to 3) | urgent | 138 to 142 (5) | `barrow_road` | wilderness, negotiation | beasts | 10 |
| m6_hennet_children | Children of Upper Hennet | C / C | 800 | `country_round` / `upper_hennet` | 2 | 1 | 4 | 4 (3 to 4) | desperate | 143 to 146 (4) | `north_road` | beasts, wilderness |  | 10 |
| m6_wendle_flour | Flour for Wendle | D / C | 400 | `country_round` / `wendle` | 2 | 2 | 9 | 3 (3 to 4) | urgent | 146 to 149 (4) | `river_way` | flying, beasts | heavy_combat | 10 |
| m6_farmers_joy | Lantern at Farmer's Joy | D / B | 400 | `country_round` / `farmers_joy` | 1 | 1 | 5 | 3 (3 to 4) | urgent | 150 to 153 (4) | `north_road` | heavy_combat | beasts | 10 |
| m6_abbey_beds | Beds at Unearned Peace | E / D | 200 | `country_round` / `unearned_peace` | 1 | 1 | 1 | 4 (3 to 4) | desperate | 155 to 155 (1) | `low_road` | beasts | heavy_combat | 10 |
| m6_salt_road | The salt road | E / E | 200 | `country_round` / `cairn_on_the_old_salt_road` | 2 | 2 | 8 | 3 (2 to 4) | urgent | 156 to 157 (2) | `river_way` | wilderness, negotiation |  | 10 |
| m6_wastes_fire | Fire on the Wastes | D / B | 400 | `country_round` / `newtons_barrow` | 1 | 2 | 3 | 2 (2 to 3) | urgent | 159 to 159 (1) | `barrow_road` | wilderness, flying | heavy_combat | TB |
| w01 | Rats in the undercroft | F / E | 100 | `country_round` / `unearned_peace` | 1 | 1 | 5 | 2 (2 to 3) | ordinary | 9 to 14 (6) | `low_road` | beasts |  | 10 |
| w02 | Eels in the tan pits | F / F | 100 | `tanners_row` | 0 | 1 | 4 • | 2 (2 to 3) | brisk | 10 to 15 (6) |  | beasts |  | 10 |
| w03 | Herons on the stalls | F / E | 100 | `lower_quay` | 0 | 2 | 5 | 2 (2 to 3) | ordinary | 12 to 17 (6) |  | flying, beasts |  | 10 |
| w04 | Toads in the wash house | F / F | 100 | `homes` | 0 | 1 | 4 | 2 (2 to 3) | urgent | 14 to 18 (5) |  | beasts |  | 10 |
| w05 | Hares in the east gardens | F / F | 100 | `thornwick` | 0 | 2 | 5 • | 2 (2 to 4) | ordinary | 15 to 20 (6) |  | beasts |  | 10 |
| w06 | Stoats in the pigeon loft | F / F | 100 | `garrison` | 0 | 1 | 4 | 2 (2 to 2) | urgent | 17 to 21 (5) |  | beasts |  | 10 |
| w07 | Badgers under the east wall | F / E | 100 | `thornwick` | 0 | 2 | 10 | 3 (2 to 4) | ordinary | 19 to 24 (6) |  | beasts | traps | 10 |
| w08 | Vultures at the butcher's | F / E | 100 | `market_square` | 0 | 1 | 4 | 2 (2 to 3) | brisk | 21 to 26 (6) |  | flying, beasts |  | 10 |
| w09 | Pike at the quay steps | F / E | 100 | `lower_quay` | 0 | 1 | 3 • | 3 (2 to 4) | urgent | 29 to 34 (6) |  | beasts |  | 10 |
| w10 | Crayfish on the slipway | F / F | 100 | `lower_quay` | 0 | 2 | 5 | 2 (2 to 3) | ordinary | 30 to 35 (6) |  | beasts |  | 10 |
| w11 | Rats in Mill Lane | F / F | 100 | `tallow_mill` | 0 | 3 | 5 • | 2 (2 to 3) | ordinary | 32 to 37 (6) |  | beasts |  | 10 |
| w12 | Swans on the mill pool | F / E | 100 | `tallow_mill` | 0 | 1 | 5 • | 3 (2 to 4) | urgent | 33 to 38 (6) |  | flying, beasts |  | 10 |
| w13 | Hyenas at Steve's Place | E / D | 200 | `country_round` / `steves_place` | 1 | 2 | 5 | 3 (2 to 4) | urgent | 36 to 41 (6) | `barrow_road` | beasts | heavy_combat | 10 |
| w14 | Cart on the barrow road | E / E | 200 | `country_round` | 1 | 1 | 3 | 4 (3 to 4) | desperate | 38 to 42 (5) | `barrow_road` | beasts |  | 10 |
| w15 | Dog under the bench | F / E | 100 | `temple` | 0 | 1 | 5 | 2 (2 to 2) | ordinary | 40 to 44 (5) |  | beasts |  | 10 |
| w16 | The night-soil round | F / E | 100 | `homes` | 0 | 5 | 4 | 2 (2 to 3) | ordinary | 42 to 46 (5) |  | beasts |  | 10 |
| w17 | Ada Wick's hens | F / E | 100 | `country_round` | 1 | 1 | 5 | 2 (2 to 3) | brisk | 57 to 62 (6) | `north_road` | flying, beasts | arcane | 10 |
| w18 | The cheese loft | F / F | 100 | `thornwick` | 0 | 2 | 7 | 2 (2 to 2) | ordinary | 58 to 63 (6) |  | beasts |  | 10 |
| w19 | Marta Clew's teams | E / D | 200 | `country_round` / `hennet_bridge` | 1 | 2 | 6 | 3 (3 to 4) | ordinary | 60 to 65 (6) | `north_road` | beasts, heavy_combat |  | 10 |
| w20 | Strays at Dogwood | E / E | 200 | `country_round` / `dogwood_pastures` | 1 | 2 | 5 | 3 (3 to 4) | urgent | 62 to 66 (5) | `north_road` | beasts, flying |  | 10 |
| w21 | Eagle on St Bride's | F / E | 100 | `temple` | 0 | 1 | 4 | 2 (2 to 3) | urgent | 71 to 76 (6) |  | flying, beasts |  | 10 |
| w22 | Adders in the kindling | F / F | 100 | `homes` | 0 | 1 | 4 | 2 (2 to 3) | urgent | 72 to 77 (6) |  | beasts |  | 10 |
| w23 | Goats on the roof | F / F | 100 | `homes` | 0 | 1 | 5 | 2 (2 to 3) | ordinary | 74 to 78 (5) |  | beasts |  | 10 |
| w24 | The feverwort banks | E / E | 200 | `country_round` | 1 | 2 | 4 | 2 (2 to 3) | brisk | 76 to 80 (5) | `north_road` | beasts | arcane | `musclewood_shut` |
| w25 | Stallion in the market | F / E | 100 | `market_square` | 0 | 1 | 1 | 3 (2 to 4) | urgent | 85 to 89 (5) |  | beasts |  | 10 |
| w26 | Landing at Bren Ferry | E / D | 200 | `country_round` | 1 | 1 | 6 | 3 (3 to 4) | ordinary | 86 to 91 (6) | `river_way` | flying | arcane | 10 |
| w27 | Boar in the drying meadow | E / E | 200 | `thornwick` | 0 | 2 | 5 | 3 (2 to 4) | ordinary | 87 to 92 (6) |  | beasts |  | 10 |
| w28 | The drovers' strays | E / D | 200 | `country_round` / `eastern_watch` | 2 | 3 | 4 | 4 (3 to 4) | urgent | 89 to 94 (6) | `river_way` | beasts, flying |  | 10 |
| w29 | Road home from the sheds | F / E | 100 | `tanners_row` | 0 | 5 | 7 | 3 (2 to 4) | urgent | 91 to 95 (5) |  | beasts |  | 10 |
| w30 | Root store by South Watch | F / E | 100 | `country_round` / `south_watch` | 1 | 1 | 6 | 2 (2 to 3) | ordinary | 92 to 97 (6) | `low_road` | negotiation |  | 10 |
| w31 | The one in the cellar | F / F | 100 | `barley_mow` | 0 | 1 | 2 | 2 (2 to 2) | ordinary | 94 to 96 (3) |  | negotiation |  | 10 |
| w32 | The salt store | F / E | 100 | `lower_quay` | 0 | 1 | 4 | 2 (2 to 3) | brisk | 96 to 100 (5) |  | negotiation | traps | 10 |
| w33 | Carden's coppice | E / D | 200 | `country_round` / `forgotten_rook` | 1 | 2 | 6 | 3 (3 to 4) | ordinary | 97 to 101 (5) | `low_road` | negotiation | heavy_combat | 10 |
| w34 | Annie Sutter | E / E | 200 | `homes` | 0 | 1 | 1 • | 3 (2 to 4) | desperate | 99 to 102 (4) |  | negotiation |  | 15 |
| w35 | The Pike orchard | F / F | 100 | `thornwick` | 0 | 2 | 4 | 3 (2 to 4) | urgent | 120 to 125 (6) |  | beasts |  | 10 |
| w36 | Otters at Fielddale | F / E | 100 | `country_round` / `fielddale_camp` | 1 | 2 | 6 | 3 (2 to 4) | ordinary | 121 to 126 (6) | `toll_road` | beasts |  | 10 |
| w37 | Day Break's east pasture | F / D | 100 | `country_round` / `day_break_farm` | 1 | 1 | 5 | 3 (3 to 4) | urgent | 122 to 127 (6) | `toll_road` |  | beasts, heavy_combat | 10 |
| w38 | The low gate well | F / E | 100 | `homes` | 0 | 1 | 3 | 2 (2 to 3) | urgent | 123 to 127 (5) |  | beasts | traps | 10 |
| w39 | Rust monster in the stores | F / E | 100 | `guild_hall` | 0 | 1 | 2 | 2 (2 to 2) | brisk | 124 to 126 (3) |  | beasts |  | 10 |
| w40 | Mice in the reading room | F / F | 100 | `reading_room` | 0 | 3 | 7 | 2 (2 to 2) | ordinary | 125 to 128 (4) |  | beasts |  | 10 |
| w41 | Moles in the east cellars | F / E | 100 | `homes` | 0 | 2 | 5 | 2 (2 to 3) | urgent | 134 to 138 (5) |  | beasts | traps | 10 |
| w42 | Ants on the barrow road | F / F | 100 | `homes` | 0 | 1 | 5 | 2 (2 to 3) | ordinary | 135 to 139 (5) |  | beasts |  | 10 |
| w43 | Hornets in the gate | F / E | 100 | `homes` | 0 | 1 | 2 | 2 (2 to 3) | urgent | 136 to 139 (4) |  | flying, beasts |  | 10 |
| w44 | The hole at Steve's Place | E / D | 200 | `country_round` / `steves_place` | 1 | 2 | 2 | 4 (3 to 4) | desperate | 137 to 140 (4) | `barrow_road` | beasts | traps | 10 |
| w45 | Deer in the temple yard | F / E | 100 | `temple` | 0 | 2 | 3 | 4 (3 to 4) | urgent | 148 to 151 (4) |  | negotiation | heavy_combat | 10 |
| w46 | Rats in the Tallow Mill | F / E | 100 | `tallow_mill` | 0 | 4 | 7 | 3 (2 to 4) | urgent | 149 to 153 (5) |  | beasts |  | 10 |
| w47 | Foxes under the bed | F / F | 100 | `homes` | 0 | 1 | 5 | 2 (2 to 3) | ordinary | 150 to 153 (4) |  | beasts |  | 10 |
| w48 | Litter under the forge | F / E | 100 | `anvil_row` | 0 | 1 | 3 • | 2 (2 to 2) | urgent | 151 to 154 (4) |  | beasts |  | 10 |
| w49 | The market wells | F / E | 100 | `market_square` | 0 | 4 | 6 | 4 (3 to 4) | urgent | 152 to 155 (4) |  | beasts | traps | 10 |
| w50 | Fetch the pig | F / D | 100 | `country_round` / `farmers_joy` | 1 | 1 | 4 | 2 (2 to 3) | ordinary | 152 to 155 (4) | `north_road` | beasts | heavy_combat | 10 |
| w51 | Horses at the Barley Mow | F / E | 100 | `barley_mow` | 0 | 2 | 2 | 4 (3 to 4) | ordinary | 150 to 152 (3) |  | beasts | flying | 10 |
| w52 | The bread line | F / E | 100 | `homes` | 0 | 3 | 3 | 4 (2 to 4) | urgent | 157 to 159 (3) |  | negotiation | heavy_combat | 10 |
| w53 | The temple hall | E / E | 200 | `temple` | 0 | 2 | 2 | 4 (3 to 4) | urgent | 159 to 160 (2) |  | negotiation | heavy_combat | 10 |
| w54 | The bar for the east gate | F / F | 100 | `homes` | 0 | 1 | 2 | 4 (4 to 4) | urgent | 161 to 162 (2) |  | heavy_combat |  | 10 |
| w55 | Carry the rolls down | F / F | 100 | `temple` | 0 | 1 | 1 | 3 (2 to 4) | desperate | 163 to 163 (1) |  | heavy_combat |  | 10 |

**Which jobs depend on earlier results** (`requires` and `excludes` on the beat):

| Job | Excludes (not offered if set) | Requires |
| --- | --- | --- |
| m4_openshaws_ranch | `openshaw_stone_lifted` | |
| m5_trolls_gone | `bridge_stone_lifted` | |
| m5_covert_night | `gallows_stone_lifted` | |
| m5_briar_glen | | (the wyrm's tunnel is under the mine whatever happened) |
| m6_hennet_children | `statue_stone_lifted` | |
| m6_wendle_flour | `openshaw_stone_lifted` | |
| m6_farmers_joy | `bridge_stone_lifted`, `ash_bend_stone_lifted`, `sloe_taken_with_book` | |
| m6_abbey_beds | `marshle_stone_lifted` | |
| m6_salt_road | `sloe_taken_with_book` | |
| w50 | `bridge_stone_lifted`, `ash_bend_stone_lifted`, `farmers_joy_stone_lifted` (the draft's own note) | |
| w51 | `sloe_taken_with_book` | |

Month six's draft says the month "needs other work in their place" when these drop out. That is new writing, and waits (section 8). Until then a dropped job leaves its days to the jobs around it; the pool doesn't open, because `pool` is by day, not by need.

**Money.** All 87 jobs at the going rate come to 18,400 copper (majors 11,700, waves 6,700): about 800 a week against the rent and food of 10 a week, and well above the ordinary pool's 80 to 850 a job. Plot jobs are never the poor choice for a player playing for money (gap analysis 8.9).

**The weekly count.** By first appearance, weeks 2 to 23 average 3.8 jobs; weeks 4, 7, 12 and 16 have one, and weeks 8 and 17 none. Weeks 7 to 8 and 15 to 17 are pool gaps, so the ordinary intake fills them. Weeks 4 and 12 lean on the windows of the jobs before them (w07, w08; w21 to w24) and will look thin to the player. Step 2's seeded month shows whether the quota can be met; if not, the fix is to widen those windows, not to add jobs.

---

## 6. People

### 6.1 Every client

| Client | Jobs | As |
| --- | --- | --- |
| Wilf Carden | m1_rook, w33 | new sheet `wilf_carden` |
| Tobias Reed | m1_morning_glory | new sheet `tobias_reed` |
| Mayor Dorrit | m1_kell_giant | `mayor_dorrit` |
| Joan Tully | m1_east_foxes, w41 | new sheet `joan_tully` |
| Ned Gallow | m2_gallows, m6_wastes_fire | `ned_gallow` |
| Mistress Varga | m2_bridge, m5_trolls_gone | one-off `{name: "Mistress Varga", about: "a caravan master on the toll road to Carrow"}`, as q034 has her (decision P-11) |
| Amos Weir | m2_lampreys, w46 | `amos_weir` |
| Agatha Penn | m2_coldwater | `agatha_penn` |
| Peg Sorrel | m2_gothdas_wolves | one-off, "who keeps the shrine at Gothda's Rest" |
| Hob Fenner | m3_upper_hennet_goats, m6_hennet_children | `hob_fenner` |
| Anne Fairlie | m3_brindle_missing | one-off, "whose husband buys wool at Brindle for Tanners' Row" |
| Aurelian Gold | m3_bankers_surveyor, m5_find_sloe | `aurelian_gold` |
| Ned Larch | m3_manticore | `ned_larch` |
| Dickon Rudge | m3_moor_cats | one-off, "woodward of Lonely Musclewood" |
| Giles Harcott | m4_crown_meadow | one-off, "who farms Crown Meadow" |
| Walt Pyne | m4_south_goblins, w52 | new sheet `walt_pyne` |
| Prior Osmund | m4_marshle, m6_abbey_beds | new sheet `prior_osmund` |
| Eda Rook | m4_wyvern | `eda_rook` |
| Kit Openshaw | m4_openshaws_ranch | new sheet `kit_openshaw` |
| Constable Ferris | m4_surveyors_chain, m6_farmers_joy | `constable_ferris` |
| Thava Sorn | m5_proving_ground | staff `thava_sorn` (`about`: "examiner for the Chapter at Carrow", PB62) |
| Silas Crane | m5_briar_glen | one-off, "agent for the Briar Glen Company" |
| Tom Reeve | m5_kell_letter | one-off, "a boy from Kell, sent by the mayor" |
| Rafe Colley | m5_covert_night | one-off, "who burns charcoal in Huge Covert" |
| Jem Sturt | m6_wendle_flour | one-off, "who carries between Wendle and the town" |
| Wat Tully | m6_salt_road, w51 | new sheet `wat_tully` |
| Brother Jude | w01 | new sheet `brother_jude` |
| Gil Kesh | w02 | `gil_kesh` |
| Tib Dray | w03 | `tib_dray` |
| Widow Garth | w04 | one-off, "who keeps the wash house by the low gate" |
| Perrin Lask | w05 | one-off, "a market gardener outside the east gate" |
| Sergeant Brew | w06, w43, w53 (and the finale) | new sheet `sergeant_brew` |
| Peter Stile | w07 | one-off, "mason to the town" |
| Hilde Vorn | w08 | `hilde_vorn` |
| Brother Teague | w09 | `brother_teague` |
| Mags Dray | w10 | `mags_dray` |
| Ruth Callow | w11 | `ruth_callow` |
| Gideon Halloran | w12 | `gideon_halloran` |
| Steve Harl | w13, w44 | new sheet `steve_harl` |
| Old Corry | w14 | one-off, "a wool carter" |
| Brother Anselm | w15, w55 | `brother_anselm` |
| Hugh Dace | w16 | one-off, "the night-soil man for the east side" |
| Ada Wick | w17 | `ada_wick` |
| Osric Pym | w18 | `osric_pym` |
| Marta Clew | w19 | `marta_clew` |
| Abel Thorn | w20 | one-off, "a shepherd at Dogwood Pastures" |
| Brother Cuthbert | w21, w45 | `brother_cuthbert` |
| Nan Ostry | w22 | `nan_ostry` |
| Prue Hatchard | w23 | `prue_hatchard` |
| Mistress Dunn | w24 | `hesper_dunn` |
| Pascoe | w25, w49 | new sheet `pascoe` |
| Noll Brand | w26 | one-off, "the ferryman at Bren" |
| Tilly Brook | w27 | `tilly_brook` |
| Col Varney | w28 | one-off, "a drover for Ned Larch" |
| Agnes Loom | w29 | `agnes_loom` |
| Bet Harrow | w30 | one-off, "who keeps bees below South Watch" (name clash, P-13) |
| Dunstan Hale | w31 | `dunstan_hale` |
| Salter Bramwell | w32 | `salter_bramwell` |
| Meg Sutter | w34 | one-off, "of the south side, by the low gate" |
| Elspeth Pike | w35 | `elspeth_pike` |
| Ben Mallow | w36 | one-off, "foreman at Fielddale Camp" |
| Jos Tranter | w37 | one-off, "a dairyman at Day Break Farm" |
| Ham Sedge | w38 | one-off, "a water carrier on the south side" |
| Jory Brask | w39 | staff `jory_brask` (`about`: "who keeps the guild's yard") |
| Magister Quell | w40 | `ambrose_quell` |
| Simon Rudd | w42 | one-off, "corn chandler by the east gate" |
| Hesta Pike | w48 | `hesta_pike` |
| Mother Marlow | w47 | one-off, "of the east lanes" |
| Sal Wetherby | w50 | one-off, "who farmed at Farmer's Joy" |
| Doran Kettle | w54 | `doran_kettle` |

Count: 32 existing townsfolk, 2 staff, 11 of the 14 new sheets, and 25 one-off names, across 87 jobs.

**Named in the drafts but never a client:** Jack Openshaw (rescued in m4, rides to Gold in m5, finale), Mistress Hay (Wendle, Dunmore's hall talk, m6_wendle_flour), Brother Wystan (quoted by the prior, w01 bitten). They are in the 14 because they come back across several jobs, and a sheet lets them be remembered and tied.

### 6.2 The 14 new townsfolk (decision 5)

Each a sheet in `data/townsfolk/`, from its voice card; the cap rises to 70 (56 today + 14 = 70, exactly at the cap).

| Id | Name | Lives at | Voice card (one line) |
| --- | --- | --- | --- |
| `sergeant_brew` | Sergeant Brew | `garrison` | The watch's report form, read out loud, until it frays and the honest man under it shows; "Matter for the guild." |
| `pascoe` | Pascoe | `market_square` | The market reeve: harried, minutes everything in order as if for the book, and says so; out of his depth by the end. |
| `joan_tully` | Joan Tully | `homes` | Angry, clipped, counting her losses twice over; behind the chandler's in the east lanes. |
| `wat_tully` | Wat Tully | `barley_mow` | The Barley Mow's ostler: steady with horses, less so with people, judges everything by how the horses take it; "you'll think me soft". |
| `steve_harl` | Steve Harl | `country_round` | A slow, tired, decent farmer east of the walls who says what he saw and leaves it there. |
| `walt_pyne` | Walt Pyne | `homes` | The baker by the low gate: decent, talks a lot when frightened, thinks in loaves, keeps things fair. |
| `wilf_carden` | Wilf Carden | `country_round` | A woodcutter, slow and awkward with people, says the least he can; trusts his dog Bess over himself. |
| `tobias_reed` | Tobias Reed | `country_round` | Plain, practical, too busy to stop and look; short decisions ("I'll let her"); keeps Morning Glory Ranch. |
| `prior_osmund` | Prior Osmund | `country_round` | Prior of Unearned Peace: formal, scriptural, unhurried even when afraid; quotes Brother Wystan word for word. |
| `brother_wystan` | Brother Wystan | `country_round` | The abbey brother who went to look and couldn't sleep after; speaks little and exactly, mostly through the prior. |
| `brother_jude` | Brother Jude | `country_round` | The abbey's cellarer: mild, careful, gives the figure and then apologises for it. |
| `jack_openshaw` | Jack Openshaw | `country_round` | A rancher on the Westdowns who frightens hard and laughs at what he shouldn't; "That man knew." |
| `kit_openshaw` | Kit Openshaw | `country_round` | Seventeen, keeps it short to keep herself together; says what she wants and stops; keeps a slate. |
| `mistress_hay` | Mistress Hay | `country_round` | Eighty-one, alone at the end of Wendle's lane with a deer in her wash house; gave a son to a thing out of the sky. |

`lives_at` is a town place (`data/places/`); the country folk take `country_round` until the region map lets people live at a region place.

**Ties** (`ties`, so kin take an interest; gap analysis 9.5): Joan and Wat Tully are not kin (the drafts never say so; P-14 asks). Kit and Jack Openshaw: daughter and father. Brother Jude, Brother Wystan and Prior Osmund: the abbey. Mistress Hay to Dunmore Pike (the Hay family "gave one son to a thing out of the sky"; Dunmore walks out to her every month).

---
## 7. Open decisions

Every question the drafts left for David, and every choice this document makes, with what I chose. **Each choice is the default from now on** and step 2 builds on it unless David overrules the row. The ones I most want checked are marked ★.

### 7.1 Choices this document makes

| # | Question | Default | Why |
| --- | --- | --- | --- |
| P-1 [D] | The necromancer's name | **Lazar Scarle** ("Scarle"), figure `Warlock` | Clashes with nobody in the game or the drafts; never said on screen in this plot |
| P-2 [D] | The dragon's defence on the night | **Disaster**, not lost; drop "worse if the wells are fouled" | As drafted, two town jobs win the dragon with nobody sent. This puts the careful case on David's target (1.7) |
| P-3 [D] | The examiner. Month five's proving ground has Thava Sorn arrive about day 120 for seven days; the game's examiner comes on days 78 to 84 and 162 to 168 | Keep the job on day 120 as written, and **move the examiner's second visit to days 120 to 126 for the Drive** (a tuning change in step 2, `examiner` schedule) | The job is the plot reaching the exams, and day 162 is the night's week. Without the move, the "three seats a day" in her interview is never true. It changes every campaign's examiner days, so the golden masters move with it (they move anyway, step 2) |
| P-4 [D] | Every slip needs `debrief.ignored` (check S23); none of the 87 has one | Two tiers. **Written** for the 32 major signs and the 4 desperate wave jobs (36 lines, drafted in `docs/design/the-drive-ignored-lines.md`): a morning notice in the town's voice saying what happened because nobody came, drawn from what the client said would happen ("Kell's next cart was late; the giant threw the boulder again"). **Patterned** for the other 51 wave jobs: one shared shape filled from the slip ("Word from the low gate: nobody came about the toads in the wash house, and Widow Garth has shut it."), with the last clause taken from the job's `next.failure`. All marked draft; the 36 go to David to read before step 2 ends | The check refuses a slip without it, and the gap analysis (2.7) wants the player to hear it. It is new writing, so it goes to David before it is final |
| P-5 | Roster at day 164 for a careful player | B 2, C 4, D 6, E 4, F 2 | Starting roster, the exam schedule and about five to eight jobs a rank; checked in step 2 |
| P-6 | Roads with no road file (Hennet, Brindle, drove, Kell, salt) | Nearest road file: Hennet and Brindle `north_road`; drove road `hill_path`; Kell `toll_road`; salt road `river_way` | No new road records in this job; adding the five is small later work, and the salt road matters most |
| P-7 | Parties of six or eight in the drafts' "next" lines and w54's "six people" | The game's party is 1 to 4; slips ask 4 at most. The spoken lines stay | Advice in a debrief can ask for more than the guild can send; that's honest |
| P-8 | Confidence of each way | Client saw it: likely; passed on: hearsay; observation: reported; loot: confirmed; Sloe caught: reported | FCT-3's four levels, applied the same way everywhere |
| P-9 | Facts at places that are areas, not places (Huge Covert, the Ash bend, Thrale's camp, Musclewood, Bren Ferry) | `region_place` names the nearest place (`newtons_barrow`, `river_watch`); `""` for Musclewood, Bren Ferry and the east gardens | `region_place` must be a place on the map (S27); areas aren't |
| P-10 | Jory Brask's yard job (w39) is offered for no fee | Pays the going rate (F, 100), "from the hall's own purse" | QST-6 pays every plot quest the going rate; there is no unpaid quest |
| P-11 | Mistress Varga isn't in `data/townsfolk/` and isn't in decision 5's fourteen | One-off name both times, as q034 has her. Her month-five opening ("You'll remember the bridge") becomes a variant that `requires` `met_varga` | Decision 5 lists the fourteen; she would be the fifteenth and over the cap |
| P-12 | Thrale's burning | At awareness 20, the latest done farm or fold outside the walls from a fixed list (2.3) | 9.6 asks for "somewhere the guild helped"; a list keeps it written, not generated |
| P-13 | Name clashes the drafts bring: Bet Harrow (w30) with Nell Harrow; Tam Arden (w20's collar) with Bess Arden at Wardens' End; Carden's dog Bess with Bess Arden | Leave them: Bet Harrow is a one-off; Tam Arden is kin to Bess Arden if anyone asks (Wardens' End and Brindle Top are a day apart); a dog may share a name | None is a client twice or a sheet; renaming is changing draft words |
| P-14 | Are Joan and Wat Tully kin? | No tie | The drafts never say they are |
| P-15 | How the old grounds' causes close in week 18 | Every band of m5_proving_ground sets `old_grounds_emptied` (the job appears day 120, the week the stones are lifted) | There is no dated flag (section 8). The slip always resolves, ignored or not, within its window |
| P-16 | Sloe taken with his field book lowers each horde part a rank | Until P7: `sloe_taken_with_book` in each horde part's `weakened_by` | There is no rank shift on a flag; one defence step is the nearest the file holds |
| P-17 | Fell-through chance | 10%; 15% for Weir (m2_lampreys) and Annie Sutter (w34); 0 where the draft wrote Turned back; w24 on the flag `musclewood_shut` | The brief's proposed 10, and the drafts' own reasons |
| P-18 | Hall talk on bands | On every band but `fell_through` and `ignored`, as the brief's converter table says; the "good news" pieces of month five on every band, since they are about other places | The brief's rule; none of the 32 is tied to one ending in the drafts |
| P-19 | The order of the night: Thrale's stones say "about an hour apiece"; the finale says two hours apart | Two hours on the night (finale). Her line stays: an hour by her count, round a ring of stones | She's counting under her breath, not timing the waves; the finale's two hours lets parties come back |
| P-20 | A recurring client's "I've been before" opening | A variant on `client_text` that `requires` `met_<client>`, set on every band of their first job | P3's variants hold it without new fields |

### 7.2 The drafts' own lists

| Draft, item | Question | Default | Why |
| --- | --- | --- | --- |
| Month 1, 1 | A third "next" line for a job done with the cause undone | Done: draft 2's `next.unfinished` / `undone` / `failure` | Settled by #76 |
| Month 1, 2 | The concern filed under `disrupted` | Done: `concern.unfinished` | Settled by #76 |
| Month 2, 1 | A rider on the dragon, seen in month two | Keep | It's a boy's claim thrashed as a lie, and goblins' word; deniable until month five |
| Month 2, 2 | The collar seen plainly at Coldwater | Keep, behind Lore 2 | Only a party with a good eye sees it, so the skill gate does the hiding |
| Month 2, 3 | Hill goblins at Coldwater | Keep | They say where the big things went, and they never return as a job |
| Month 2, 4 | Giant lampreys | Keep | River creatures, SRD-safe as giant animals |
| Month 2, 5 | A man dead at the ford, and the boot | Keep | The first human death should come before the first human client grieves (month 3) |
| Month 2, 6 | Gold named by Gallow | Keep | Sets up month three's banker |
| Month 2, 7 | Sloe's cairn round one stone; the driver's roads | Keep | Both are now the gated questions and the facts behind a condition |
| Month 3, 1 | Sloe named by the banker, who fears a land buyer | Keep | A reasonable wrong theory the player can hold |
| Month 3, 2 | "I'd move your family too" | Keep | Sloe's decency, said twice (Kit repeats it) |
| Month 3, 3 | The potboy's unslept bed | Keep | Hall talk only; no fact rests on it |
| Month 3, 4 | The manticore speaks | Keep | SRD manticores speak; it becomes the garrison part's hazard |
| Month 3, 5 | Owlbears sleep at noon | Keep, as a fact learned, not a choice | Gap analysis 8.4 |
| Month 3, 6 | Fairlie found dead; the went-badly ending kills two Hennet men | Keep | Its temperament (low discipline) puts the blame on the party sent |
| Month 3, 7 | Moor cats | Keep. Check: not an SRD creature by that name; it is a large cat (use the SRD panther's numbers) | Folklore-safe as a wild cat |
| Month 3, 8 | Turned finger-posts and a missing marker stone | Keep | Sloe's work seen through its effect; they are the Turned back lines |
| Month 3, 9 | Gold lies; Anne Fairlie's list | Keep | Decision 6 |
| Month 3, 10 | Sloe's key to the yard gate | Keep | Fact `sloe_out_at_night` |
| Month 4, 1 | Pitiable goblins; the harshest ending | Keep | It's the low-empathy party's ending only (smoke), and the goblin peace leads to a better night (Tanners' Row) |
| Month 4, 2 | Sloe's wife ("had", "has") | Keep | The only hint of the motive before month five |
| Month 4, 3 | Sloe asks about the clerk by name | Keep | Not a threat; a fact (`sloe_asked_about_the_clerk`) |
| Month 4, 4 | "Not staying past the autumn" | Keep | True to the plan |
| Month 4, 5 | The gate drawings in his coat; Ferris lies | Keep | Two key facts rest on it |
| Month 4, 6 | Openshaw alive in the cellar; Kit is seventeen and walked alone | Keep | |
| Month 4, 7 | The horses wouldn't run | Keep | The stone at work, seen by the owner |
| Month 4, 8 | The giant calm and fed; walks home if the stone goes | Keep | Feeds `giant_is_driven_not_hungry` |
| Month 4, 9 | Good news told in hall talk by people who don't ask | Keep | The false relief David asked for |
| Month 4, 10 | Sloe at compline; axe beaks watch the sky | Keep | Both gated answers |
| Month 4, fix | Hob Fenner's farm in month three | Done | |
| Month 5, 1 | The week of good news | Keep | David asked for it |
| Month 5, 2 | Thava Sorn and the lost exam seats | Keep, with P-3 | |
| Month 5, 3 | The wyrm never seen whole | Keep | Its part's hazard and the scale carry it |
| Month 5, 4 | Thrale seen plainly for the first time | Keep | |
| Month 5, 5 | The rehearsal recognised | Keep | Fact `dragon_drives_the_hordes` |
| Month 5, 6 | The boy from Kell, "Please see that he is fed" | Keep | |
| Month 5, 7 | Sloe caught with proof, or questioned and let go | Keep: `disrupted` catches him; `hollow` is the banker letting him go | The condition is knowing he buries stones at markers |
| Month 5, 8 | What Sloe says when caught | Keep, each behind its skill level | Persuasion 3 for who pays him |
| Month 5, 9 | Sloe walks through the ogres with an open box | Keep, on `repelled` | |
| Month 5, 10 | Thava passes Sloe; "survey weights" | Keep | Second way for `sloe_buries_stones_at_markers` |
| Month 5, note | How much weaker the night is if Sloe is caught | Each horde part one step better (P-16); a rank lower once P7 can | |
| Month 6, 1 | The owlbear tried the latch | Keep | The temple part's hazard |
| Month 6, 2 | The toll families share the bridge | Keep | Hall talk, colour |
| Month 6, 3 | Kit's slate | Keep | Fact `sloe_routed_round_villages` |
| Month 6, 4 | Mistress Hay's message | Keep | Ties Wendle to Dunmore |
| Month 6, 5 | Dunmore asks to be sent to Wendle | Keep as hall talk; his own line in the party waits (section 8) | Requests for work can carry it once a beat can make an adventurer ask |
| Month 6, 6 | Ferris watches Sloe butter his bread | Keep. `sloe_fled` swaps it out (variant) | |
| Month 6, 7 | "No. Quite right." | Keep | |
| Month 6, 8 | The giant at the abbey gate; the goblin on his knee | Keep | |
| Month 6, 9 | The baker passes loaves to the goblins | Keep, as a variant on the observation that `requires` `goblin_peace` | It needs month four to have left them outside the wall |
| Month 6, 10 | Sloe gives the ostler the date | Keep | The first warning fact |
| Month 6, 11 | Sloe kept the salt road clean | Keep | |
| Month 6, 12 | The agents' quarrel said aloud | Keep | Behind Persuasion 2, only if taken |
| Month 6, 13 | "She has been dead nine years" | Keep | Calling card `scarle_promises_the_dead_back` |
| Month 6, 14 | Thrale's two lines | Keep, no more | Plot 2 is hers |
| Month 6, 15 | The five heaps | Keep | Fact `night_order_east_first` |
| Month 6, 16 | The dragon thin and afraid | Keep | The dragon part's hazard |
| Month 6, 17 | Cats in the doorways, day 162 | Keep | `hall_days` |
| Month 6, 18 | Wat Tully lies; the bootprint at Wendle | Keep | |
| Waves, 1 | A troll's finger in the pike | Keep | The trolls' hazard |
| Waves, 2 | The red light on the ridge, day 44 | Keep | |
| Waves, 3 | Tess and the glove | Keep | |
| Waves, 4 | The landlady as client | Keep, goats on her own house | Decision 4 |
| Waves, 5 | Goblins' eel traps, salt, the cave drawing | Keep | |
| Waves, 6 | The child in the cellar and at the grating | Keep | |
| Waves, 7 | Brask's job for no fee | Paid (P-10) | |
| Waves, 8 | The pinholes, day 126 | Keep | Second way to Sloe's proof |
| Waves, 9 | The constable's flour and deer | Keep | |
| Waves, 10 | Davy Marlow and the poker | Keep | |
| Waves, 11 | The two smiths | Keep | They become the Anvil Row helpers in P7 |
| Waves, 12 | The last job has no monster | Keep | |
| Waves, 13 | The date in the bread line | Keep | Second way for `night_is_the_dark_of_the_moon` |
| Waves, 14 | Weir lies | Keep | Decision 6 |
| Waves, fixes 1 to 2 | Fly / Tess; the Tasker girl | Done in the drafts | |
| Waves, fix 3 | Jobs 50 to 55 that read a cleared side | Variants on their lines that `excludes` the side's flag (variants need writing; section 8) | |
| Waves, fix 4 | Repeat clients' openings | Variants (P-20) | |
| Waves, fix 5 | Day ranges assume one or two plot jobs a week | Spread in section 5; the weekly count is there | |
| Waves, fix 6 | Staff as client | Done in P3 part 1 | |
| Finale, 1 | Stannard's voice | Keep | |
| Finale, 2 | Two ways in | Keep | Decision 7 |
| Finale, 3 | Brew comes with him | Keep | |
| Finale, 4 | Eight places can fall; hall, quay, reading room aren't struck | Keep | |
| Finale, 5 | The wyrm under Anvil Row; the dragon on the Exchange | Keep | |
| Finale, 6 | The giant doesn't want to come in | Keep | |
| Finale, 7 | Sloe walks out of the cells | Keep, as a report variant; his status waits for P7 | |
| Finale, 8 | Rosie Dray runs the reports | Keep | |
| Finale, 9 | Awareness runs backward | Keep | A town that holds teaches the necromancer most |
| Finale, 10 | Ranks are guesses | Keep the draft's ranks; checked in 1.7 | |
| Finale, 11 | Two hours apart | Keep (P-19) | |
| Finale, 12 | A destroyed party never comes back | Keep | |
| Finale, 13 | The defences | Keep, but the dragon's (P-2) | |
| Finale, 14 | Helpers only where they suit | Keep | |
| Finale, 15 | People in a fallen place hurt by a draw | Keep | P7's |

### 7.3 Draft lines that contradict a decision

The converter follows the decision and keeps the words; these are the lines.

| Line | Decision | What the files do |
| --- | --- | --- |
| w39: "There's no fee. It's our own house." | QST-6: the going rate | The slip pays F (P-10); the line stays as his reckoning (EXP-6) |
| m5_proving_ground: "I'm here seven days with twenty-one seats" | The examiner's schedule | P-3 moves the visit to match |
| m6_abbey_beds and m6 notes: the abbey "a mile and a half from your low gate" | Distances from the map (decision 4): 0.9 days | `distance_days` 1; the words stay |
| m6_wastes_fire: "About an hour apiece, by the count" | The finale's two hours | P-19 |
| m2_gallows next: "It wants six people"; m3_brindle_missing next: "send eight people"; w54: "six people" | Party of 1 to 4 | Slips ask 4 at most (P-7) |

---

## 8. What the templates can't hold yet

Nothing here gets a field in this work. Each is listed with the stage it waits for; until then the content that needs it is kept in the sidecar under `waits` and the files load with a warning where the requirements allow it (LOD-3).

| What | In the drafts | Waits for |
| --- | --- | --- |
| A finale part's **defence**, and its "worse if" flags | every part | P7 (FIN-4 to FIN-9 rewritten in draft 2) |
| The **guild master's entry scenes**, forewarned and surprise, two speakers | finale | P7 (FIN-15) |
| **Lines when a party comes back, is sent again, or can't go** | finale | P7 |
| **Helpers** with their places and lines; the south-side men going home | finale | P7 (`finale.helpers` exists, without places, steps or lines) |
| **Hall line between waves** (six) and the **morning-after hall talk** (two) | finale | P7 (LOD-2 asks for a wave's hall line; the file has none) |
| A finale result that **sets an agent's status** (Sloe out of the cells) | finale | P7 (FIN-12) |
| A **rank shift on a flag** (Sloe's field book) | finale | P7; stand-in P-16 |
| **Agent awareness reactions** as world effects with a hall line (Thrale's burning) | 9.6, VIL-6 | P10 (EFF) and VIL-6's structure; stand-in in the villain's reactions, inspector only |
| A **dated world flag** (the old grounds emptied in week 18) | plan, 9.1 | No stage owns it; stand-in P-15 |
| **Interview questions** played: gated, lies, pressing | all 87 | P4, built: played at the desk, and each of the four lies gives the truth when pressed |
| **Work in place of a job a result removes** | month 6 notes | New writing, then nothing new in the template: a variant beat with `requires` |
| **Second wordings for a cleared side** (w50 to w55, finale reports: the flour, the rolls, Sloe in the cells) | waves fix 3, finale | Writing only; variants hold them (P3). The finale's are in the draft; the waves' second wordings aren't written |
| **An adventurer asking for a slip** (Dunmore and Wendle) and his own line in the party | month 6, 5 | Requests for work (built) reading a plot beat: a later plot stage, not named in the requirements |
| **Goods and third-party pay** as reward kinds | decision 3 | Not planned; colour in "done" endings only |
| **Harms with no condition behind them**: turned to stone (w17), a throat swollen shut (w43), bad air (w49), a sword turned to dust (w39) | waves | P3 part 3 maps harm phrases to the shared injury lines; the four need a condition each or a nearest one (step 2 picks the nearest and lists it) |
| **A road file** for the salt, drove, Hennet, Brindle and Kell roads | many | Content, not a field (P-6) |
| **The examiner's visit** moved for a plot | m5_proving_ground | Tuning (P-3) |
| `lives_at` **a region place** for country folk | 6.2 | P11 |
| **Ripples, visits, recon** | none written | P5, P6, P9 |

---

## 9. How step 2 uses this

- **The sidecar** (`tools/the_drive/sidecar.json`, or one file per month if it grows past reading) holds, by job id, every number in section 5, the client of section 6, the flags, track changes (none: the clock), awareness and loot of each band, the condition and cause of section 4, `requires` and `excludes`, the variants' flags, and every fact of section 3 with its ways tied to a question or observation by its heading text. The plot, villain and finale records of sections 1 and 2 are in it too. Nothing in it is prose the player reads except the ignored lines (P-4), which are new and marked.
- **The converter** (`tools/convert_drive.gd`, or a Python script if the repo's tools allow one; the brief says a script in `tools/`) reads the draft markdown from a copy of the project docs in `docs/plots/the_drive/drafts/` (so the source of the words is in the repository and versioned), and the sidecar, and writes `data/villains/lazar_scarle.json` and `data/plots/the_drive/`. Keys in schema order, every field, two-space indent, a final newline (EXP-4): running it twice changes nothing.
- **Order**: month one and wave one as the test case, `GameData.validate()` clean, a seeded month with the random player to see the slips reach the desk; then the rest; then the 14 townsfolk and the cap.
- **Every file `"draft": true`**, the README status table updated, the golden masters recorded again in the same commit with the reason (a plot in `data/plots/` and the seven-month campaign).
