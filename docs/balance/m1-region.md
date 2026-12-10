# Balance report: today, all, map

Written by `tools/balance.gd` with `godot --headless -s tools/balance.gd --path . -- --rules today,all,map --runs 200 --kit none,best,full --cohesion 0,20,-20 --seed 1`.

Roster: 18 adventurers (the starting six and the twelve cast, from their sheets) at their true rank. No relations; chemistry and talents from the sheets only. Quests: 73 (the board's and the tutorial week's). 200 runs for each party, each with its own roll.

Parties, built by fixed rules for each quest. "Nearest" counts the parties that could not meet the rules exactly and are the closest the roster can make.

| Kind | Rule | Parties | Nearest |
| --- | --- | --- | --- |
| fair | mean rank equal to the quest's, every visible tag covered, the slip's size | 73 | 10 |
| weak | as fair, one rank short | 41 | 4 |
| strong | as fair, one rank over | 73 | 18 |
| thin | as fair, but one visible tag uncovered | 73 | 5 |

Hurt and Badly hurt are the share of dispatches where at least one member came home hurt (or badly hurt), and badly hurt. Deaths are per 100 dispatches. Days away count only parties that came home. Turned back on the road and loot lost on the way home happen only with the layers.

## Against today

| Rule set | Kind | Completed | Deaths per 100 | Hurt | Badly hurt | Days away |
| --- | --- | --- | --- | --- | --- | --- |
| all | fair | 81.5% (+4.3) | 1.0 (-0.4) | 24.0% (-21.5) | 1.0% (-8.0) | 3.8 (-0.7) |
| all | weak | 72.4% (+12.2) | 1.3 (-5.0) | 18.9% (-40.6) | 1.4% (-18.7) | 4.8 (-1.3) |
| all | strong | 91.5% (+2.6) | 0.1 (+0.1) | 12.2% (-24.7) | 0.1% (-4.1) | 3.5 (-0.8) |
| all | thin | 63.7% (+4.3) | 4.4 (-1.8) | 27.8% (-29.3) | 1.8% (-18.8) | 3.9 (-0.8) |
| map | fair | 76.5% (-0.7) | 1.2 (-0.2) | 28.1% (-17.4) | 1.0% (-8.1) | 5.4 (+1.0) |
| map | weak | 65.0% (+4.9) | 1.9 (-4.4) | 25.1% (-34.4) | 1.4% (-18.8) | 7.5 (+1.4) |
| map | strong | 88.0% (-0.9) | 0.2 (+0.1) | 20.8% (-16.1) | 0.2% (-4.1) | 5.4 (+1.1) |
| map | thin | 58.3% (-1.1) | 4.9 (-1.2) | 31.4% (-25.7) | 2.1% (-18.4) | 5.3 (+0.6) |

## Where it went wrong

Share of dispatches that never reached the work, reached it and failed, or lost their loot on the way home (worse than a Retreat there).

| Rule set | Kind | Turned back on the road | Failed at the work | Loot lost on the way home |
| --- | --- | --- | --- | --- |
| all | fair | 1.2% | 17.0% | 0.4% |
| all | weak | 3.8% | 23.2% | 0.6% |
| all | strong | 0.7% | 7.7% | 0.2% |
| all | thin | 1.9% | 34.1% | 0.5% |
| map | fair | 5.4% | 17.4% | 0.8% |
| map | weak | 10.7% | 22.9% | 1.5% |
| map | strong | 3.3% | 8.2% | 0.3% |
| map | thin | 7.0% | 33.8% | 1.1% |

### Targets: all

The brief's targets (section 6.4, B31): a rule set passes when it meets every one.

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair party, completed | 77.2 | 81.5 | within 5 points of today | yes |
| Fair party, deaths per 100 dispatches | 1.3 | 1.0 | no more than today plus 0.5 | yes |
| Strong party, completed | 88.9 | 91.5 | at least today's | yes |
| Weak party, deaths per 100 dispatches | 6.3 | 1.3 | no more than 1.5 times today | yes |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | n/a | 0.9 | 8% or less | yes |

### Targets: map

The brief's targets (section 6.4, B31): a rule set passes when it meets every one.

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair party, completed | 77.2 | 76.5 | within 5 points of today | yes |
| Fair party, deaths per 100 dispatches | 1.3 | 1.2 | no more than today plus 0.5 | yes |
| Strong party, completed | 88.9 | 88.0 | at least today's | **no** |
| Weak party, deaths per 100 dispatches | 6.3 | 1.9 | no more than 1.5 times today | yes |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | n/a | 1.8 | 8% or less | yes |

## Hidden hazards: all

Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit none, chemistry 0.

| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 0.52 | 75.2% | 4.5% | 5.7% | 80.3% | 0.0% |
| weak | 8200 | 0.77 | 82.7% | 5.1% | 6.6% | 73.4% | 0.0% |
| strong | 14600 | 0.51 | 88.4% | 4.9% | 5.5% | 86.5% | 0.0% |
| thin | 14600 | 0.54 | 65.6% | 6.2% | 8.2% | 86.1% | 0.0% |

## Hidden hazards: map

Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit none, chemistry 0.

| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 0.51 | 75.6% | 4.0% | 5.2% | 79.6% | 0.0% |
| weak | 8200 | 0.75 | 81.8% | 4.6% | 6.1% | 72.3% | 0.0% |
| strong | 14600 | 0.51 | 89.1% | 4.6% | 5.3% | 83.9% | 0.0% |
| thin | 14600 | 0.51 | 66.6% | 5.9% | 7.4% | 83.5% | 0.0% |

## Trouble on the way home: all

Of the roads home walked: the share something followed home, and the mean chance it would (RET-2). Kit none, chemistry 0.

| Kind | Dispatches | Roads home walked | Followed home | Mean chance |
| --- | --- | --- | --- | --- |
| fair | 14600 | 9793 | 42.8% | 43.1 |
| weak | 8200 | 7271 | 45.9% | 45.4 |
| strong | 14600 | 9900 | 40.5% | 41.3 |
| thin | 14600 | 9592 | 47.2% | 46.3 |

By the job's true rank, and whether the party carried what it went for or notable loot. From the job, the road and the loot share out what followed.

| True rank | Carrying | Roads home walked | Followed home | Mean chance | From the job | From the road | From the loot |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F | yes | 3664 | 41.0% | 41.9 | 55.4% | 7.3% | 37.3% |
| F | no | 3319 | 35.3% | 35.7 | 92.5% | 7.5% | 0.0% |
| E | yes | 5062 | 44.6% | 43.9 | 58.4% | 13.2% | 28.4% |
| E | no | 3510 | 42.3% | 42.2 | 92.5% | 7.5% | 0.0% |
| D | yes | 9699 | 49.4% | 48.4 | 69.0% | 0.0% | 31.0% |
| D | no | 2561 | 49.6% | 48.6 | 100.0% | 0.0% | 0.0% |
| C | yes | 7831 | 41.3% | 42.2 | 73.9% | 0.0% | 26.1% |
| C | no | 910 | 40.4% | 42.1 | 100.0% | 0.0% | 0.0% |

## Trouble on the way home: map

Of the roads home walked: the share something followed home, and the mean chance it would (RET-2). Kit none, chemistry 0.

| Kind | Dispatches | Roads home walked | Followed home | Mean chance |
| --- | --- | --- | --- | --- |
| fair | 14600 | 7003 | 60.6% | 57.6 |
| weak | 8200 | 5111 | 66.6% | 63.0 |
| strong | 14600 | 7322 | 58.1% | 55.7 |
| thin | 14600 | 6690 | 64.6% | 60.7 |

By the job's true rank, and whether the party carried what it went for or notable loot. From the job, the road and the loot share out what followed.

| True rank | Carrying | Roads home walked | Followed home | Mean chance | From the job | From the road | From the loot |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F | yes | 2623 | 52.3% | 50.8 | 51.8% | 11.8% | 36.4% |
| F | no | 2355 | 39.9% | 40.2 | 87.2% | 12.8% | 0.0% |
| E | yes | 2519 | 74.4% | 68.6 | 56.3% | 21.1% | 22.6% |
| E | no | 1314 | 68.8% | 65.3 | 83.2% | 16.8% | 0.0% |
| D | yes | 8463 | 66.4% | 62.9 | 68.2% | 0.0% | 31.8% |
| D | no | 2223 | 67.5% | 64.0 | 100.0% | 0.0% | 0.0% |
| C | yes | 5916 | 61.3% | 57.5 | 73.7% | 0.0% | 26.3% |
| C | no | 713 | 55.3% | 54.7 | 100.0% | 0.0% | 0.0% |

## Field skills: all

The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit none and chemistry 0.

| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Survival expert and a helper, on roads that ask for Wilderness | fair | 17 | 0 for all | 3400 | 74.9% | 6.8% | 10.1% | 84.1% | 49.1% | 29.4% | 0.9 | 5.5 |
|  |  |  | 3 and 1 | 3400 | 84.9% | 1.9% | 10.6% | 92.0% | 48.0% | 20.1% | 0.5 | 5.5 |
| Someone at Athletics -2, on any road | fair | 50 | 0 for all | 10000 | 82.4% | 1.8% | 8.3% | 80.3% | 43.0% | 19.6% | 0.8 | 5.5 |
|  |  |  | -2 | 10000 | 82.3% | 1.8% | 8.3% | 80.3% | 43.0% | 19.6% | 0.8 | 5.7 |
| A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it | thin | 8 | 0 for all | 1600 | 70.3% | 0.0% | 3.2% | 100.0% | 43.7% | 14.8% | 3.9 | 3.3 |
|  |  |  | 3 | 1600 | 72.1% | 0.0% | 12.4% | 95.0% | 44.3% | 9.6% | 1.5 | 3.2 |
| Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing | fair | 4 | 0 for all | 800 | 68.9% | 0.8% | 0.1% | 0.0% | 53.5% | 23.2% | 3.6 | 4.4 |
|  |  |  | perception 2, lore 3 | 800 | 49.9% | 0.8% | 37.8% | 94.7% | 56.1% | 14.8% | 2.2 | 4.2 |
| A cautious party, one member at Perception 3, on quests with a hazard nobody covers | fair | 11 | 0 for all | 2200 | 67.1% | 4.3% | 0.1% | 0.0% | 49.4% | 27.7% | 2.5 | 4.8 |
|  |  |  | 3 | 2200 | 29.3% | 7.3% | 63.1% | 86.7% | 53.4% | 17.8% | 1.1 | 4.4 |
| The same party, lent a silvered blade, on quests with an Undead hazard nobody covers | fair | 4 | perception 3, no kit | 800 | 27.6% | 0.8% | 63.9% | 96.1% | 59.3% | 9.6% | 1.8 | 4.0 |
|  |  |  | perception 3, silvered blade | 800 | 82.4% | 0.8% | 5.4% | 97.7% | 50.4% | 15.0% | 0.9 | 4.4 |
| A Stealth expert and a helper, on any road | fair | 50 | 0 for all | 10000 | 82.6% | 1.8% | 8.5% | 80.0% | 49.7% | 19.7% | 0.8 | 4.8 |
|  |  |  | 3 and 1 | 10000 | 82.7% | 1.8% | 7.6% | 80.7% | 31.9% | 19.6% | 0.8 | 4.8 |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 73 | 0 for all, no kit | 14600 | 80.9% | 1.2% | 5.7% | 77.5% | 43.1% | 32.0% | 1.0 | 3.8 |
|  |  |  | medicine 2, healing draught, healing draught | 14600 | 81.4% | 1.2% | 5.6% | 86.0% | 42.8% | 5.6% | 1.0 | 3.6 |
| The same, in a weak party | weak | 41 | 0 for all, no kit | 8200 | 70.9% | 3.8% | 6.6% | 69.7% | 46.4% | 39.2% | 1.7 | 5.0 |
|  |  |  | medicine 2, healing draught, healing draught | 8200 | 71.9% | 3.8% | 6.6% | 78.5% | 46.0% | 5.3% | 1.4 | 4.6 |

## Field skills: map

The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit none and chemistry 0.

| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Survival expert and a helper, on roads that ask for Wilderness | fair | 17 | 0 for all | 3400 | 59.4% | 22.6% | 9.2% | 75.7% | 71.0% | 42.1% | 1.6 | 10.3 |
|  |  |  | 3 and 1 | 3400 | 75.3% | 9.8% | 10.7% | 87.9% | 70.6% | 32.6% | 0.8 | 11.0 |
| Someone at Athletics -2, on any road | fair | 39 | 0 for all | 7800 | 74.3% | 10.2% | 9.1% | 77.7% | 60.7% | 27.4% | 0.8 | 11.2 |
|  |  |  | -2 | 7800 | 74.1% | 10.4% | 9.1% | 77.6% | 60.8% | 27.4% | 0.9 | 12.8 |
| A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it | thin | 8 | 0 for all | 1600 | 67.5% | 1.8% | 2.1% | 97.1% | 71.6% | 15.1% | 3.9 | 3.5 |
|  |  |  | 3 | 1600 | 69.8% | 1.8% | 9.3% | 91.9% | 70.6% | 10.5% | 1.6 | 3.4 |
| Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing | fair | 4 | 0 for all | 800 | 62.4% | 6.8% | 0.1% | 0.0% | 64.0% | 24.5% | 4.5 | 5.6 |
|  |  |  | perception 2, lore 3 | 800 | 45.2% | 6.8% | 33.9% | 93.4% | 66.7% | 16.8% | 3.2 | 5.3 |
| A cautious party, one member at Perception 3, on quests with a hazard nobody covers | fair | 11 | 0 for all | 2200 | 57.7% | 12.9% | 0.1% | 0.0% | 67.5% | 26.8% | 3.1 | 7.4 |
|  |  |  | 3 | 2200 | 25.1% | 14.3% | 60.0% | 87.0% | 71.6% | 16.9% | 1.5 | 6.9 |
| The same party, lent a silvered blade, on quests with an Undead hazard nobody covers | fair | 4 | perception 3, no kit | 800 | 24.9% | 6.8% | 60.0% | 94.2% | 68.7% | 11.4% | 2.5 | 5.1 |
|  |  |  | perception 3, silvered blade | 800 | 75.0% | 6.8% | 4.0% | 100.0% | 61.0% | 14.9% | 1.5 | 5.5 |
| A Stealth expert and a helper, on any road | fair | 39 | 0 for all | 7800 | 74.9% | 10.0% | 9.2% | 77.9% | 66.4% | 27.4% | 0.8 | 8.7 |
|  |  |  | 3 and 1 | 7800 | 74.9% | 10.0% | 8.6% | 78.3% | 49.8% | 27.4% | 0.8 | 8.6 |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 73 | 0 for all, no kit | 14600 | 75.8% | 5.4% | 5.3% | 73.6% | 60.8% | 37.7% | 1.3 | 5.5 |
|  |  |  | medicine 2, healing draught, healing draught | 14600 | 76.3% | 5.4% | 5.2% | 85.4% | 60.6% | 9.6% | 1.2 | 5.2 |
| The same, in a weak party | weak | 41 | 0 for all, no kit | 8200 | 63.9% | 10.7% | 6.1% | 62.9% | 67.0% | 45.8% | 2.5 | 7.7 |
|  |  |  | medicine 2, healing draught, healing draught | 8200 | 64.7% | 10.7% | 6.2% | 80.0% | 66.7% | 10.0% | 2.0 | 7.3 |

## Medicine and the kit: all

The brief's done when (11.6): the medicine checks' parties, played with nobody's Medicine and no kit, and then with the first member at Medicine 2 and the first two carrying draughts. A bad job is one whose work ends worse than a Retreat; Badly hurt counts the members who come home badly hurt, per dispatch. Items used and Field treatment are per dispatch.

| Check | Kind | Setting | Dispatches | Bad jobs | Badly hurt after a bad job | Badly hurt | Deaths per 100 | Items used | Field treatment |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 0 for all, no kit | 14600 | 2.3% | 0.17 | 0.02 | 1.0 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 14600 | 2.3% | 0.01 | 0.00 | 1.0 | 0.01 | 0.28 |
| The same, in a weak party | weak | 0 for all, no kit | 8200 | 3.9% | 0.42 | 0.04 | 1.7 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 8200 | 3.4% | 0.01 | 0.00 | 1.4 | 0.02 | 0.38 |

## Medicine and the kit: map

The brief's done when (11.6): the medicine checks' parties, played with nobody's Medicine and no kit, and then with the first member at Medicine 2 and the first two carrying draughts. A bad job is one whose work ends worse than a Retreat; Badly hurt counts the members who come home badly hurt, per dispatch. Items used and Field treatment are per dispatch.

| Check | Kind | Setting | Dispatches | Bad jobs | Badly hurt after a bad job | Badly hurt | Deaths per 100 | Items used | Field treatment |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 0 for all, no kit | 14600 | 2.7% | 0.14 | 0.02 | 1.3 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 14600 | 2.7% | 0.00 | 0.00 | 1.2 | 0.01 | 0.30 |
| The same, in a weak party | weak | 0 for all, no kit | 8200 | 5.0% | 0.35 | 0.05 | 2.5 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 8200 | 4.4% | 0.01 | 0.00 | 2.0 | 0.03 | 0.43 |

## Kit

What lent kit adds to a fair and a weak party (not gated).

| Rule set | Kit | Kind | Completed | Deaths per 100 | Hurt | Badly hurt | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- |
| today | none | fair | 77.2% (+0.0) | 1.3 (+0.0) | 45.5% (+0.0) | 9.0% (+0.0) | 4.5 (+0.0) |
| today | none | weak | 60.1% (+0.0) | 6.3 (+0.0) | 59.5% (+0.0) | 20.1% (+0.0) | 6.1 (+0.0) |
| today | best | fair | 83.2% (+6.1) | 0.3 (-1.0) | 39.3% (-6.2) | 5.1% (-4.0) | 4.4 (-0.1) |
| today | best | weak | 67.6% (+7.5) | 2.8 (-3.5) | 52.7% (-6.8) | 13.4% (-6.7) | 5.9 (-0.2) |
| today | full | fair | 85.6% (+8.4) | 0.2 (-1.1) | 36.3% (-9.2) | 3.7% (-5.3) | 4.4 (-0.1) |
| today | full | weak | 72.7% (+12.6) | 1.3 (-5.0) | 46.9% (-12.6) | 8.2% (-12.0) | 5.8 (-0.3) |
| all | none | fair | 81.5% (+0.0) | 1.0 (+0.0) | 24.0% (+0.0) | 1.0% (+0.0) | 3.8 (+0.0) |
| all | none | weak | 72.4% (+0.0) | 1.3 (+0.0) | 18.9% (+0.0) | 1.4% (+0.0) | 4.8 (+0.0) |
| all | best | fair | 88.0% (+6.5) | 0.4 (-0.6) | 19.8% (-4.2) | 0.7% (-0.4) | 3.7 (-0.1) |
| all | best | weak | 79.4% (+7.0) | 0.7 (-0.5) | 17.1% (-1.8) | 1.1% (-0.3) | 4.8 (-0.0) |
| all | full | fair | 90.4% (+8.9) | 0.4 (-0.6) | 19.2% (-4.8) | 0.6% (-0.4) | 3.7 (-0.1) |
| all | full | weak | 87.7% (+15.4) | 0.5 (-0.8) | 15.8% (-3.1) | 0.9% (-0.5) | 4.8 (+0.0) |
| map | none | fair | 76.5% (+0.0) | 1.2 (+0.0) | 28.1% (+0.0) | 1.0% (+0.0) | 5.4 (+0.0) |
| map | none | weak | 65.0% (+0.0) | 1.9 (+0.0) | 25.1% (+0.0) | 1.4% (+0.0) | 7.5 (+0.0) |
| map | best | fair | 82.8% (+6.3) | 0.6 (-0.6) | 23.8% (-4.3) | 0.7% (-0.3) | 5.4 (-0.1) |
| map | best | weak | 71.7% (+6.7) | 1.1 (-0.8) | 23.4% (-1.8) | 1.0% (-0.4) | 7.5 (-0.0) |
| map | full | fair | 85.5% (+9.1) | 0.5 (-0.7) | 23.1% (-5.0) | 0.6% (-0.3) | 5.4 (-0.1) |
| map | full | weak | 79.4% (+14.3) | 0.8 (-1.1) | 22.0% (-3.1) | 0.8% (-0.5) | 7.5 (+0.0) |

## Chemistry

What chemistry added to every party does (not gated). The fit term is held at plus or minus `fit.cohesion_limit`.

| Rule set | Cohesion | Kind | Completed | Deaths per 100 | Hurt | Badly hurt | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- |
| today | 0 | fair | 77.2% (+0.0) | 1.3 (+0.0) | 45.5% (+0.0) | 9.0% (+0.0) | 4.5 (+0.0) |
| today | 0 | weak | 60.1% (+0.0) | 6.3 (+0.0) | 59.5% (+0.0) | 20.1% (+0.0) | 6.1 (+0.0) |
| today | 20 | fair | 85.3% (+8.2) | 0.2 (-1.1) | 36.9% (-8.6) | 4.3% (-4.7) | 4.4 (-0.1) |
| today | 20 | weak | 69.8% (+9.7) | 2.1 (-4.2) | 50.2% (-9.3) | 11.1% (-9.1) | 5.9 (-0.2) |
| today | -20 | fair | 67.7% (-9.5) | 3.7 (+2.3) | 53.6% (+8.0) | 16.5% (+7.5) | 4.6 (+0.1) |
| today | -20 | weak | 49.8% (-10.3) | 15.4 (+9.1) | 67.7% (+8.3) | 29.1% (+8.9) | 6.6 (+0.5) |
| all | 0 | fair | 81.5% (+0.0) | 1.0 (+0.0) | 24.0% (+0.0) | 1.0% (+0.0) | 3.8 (+0.0) |
| all | 0 | weak | 72.4% (+0.0) | 1.3 (+0.0) | 18.9% (+0.0) | 1.4% (+0.0) | 4.8 (+0.0) |
| all | 20 | fair | 87.8% (+6.3) | 0.2 (-0.7) | 19.3% (-4.7) | 0.4% (-0.6) | 3.7 (-0.1) |
| all | 20 | weak | 82.4% (+10.1) | 0.4 (-0.8) | 15.6% (-3.3) | 0.5% (-0.9) | 4.8 (+0.0) |
| all | -20 | fair | 71.6% (-9.9) | 2.3 (+1.4) | 27.2% (+3.2) | 2.0% (+1.0) | 3.8 (-0.0) |
| all | -20 | weak | 60.9% (-11.4) | 3.0 (+1.8) | 22.0% (+3.1) | 3.0% (+1.6) | 4.8 (-0.0) |
| map | 0 | fair | 76.5% (+0.0) | 1.2 (+0.0) | 28.1% (+0.0) | 1.0% (+0.0) | 5.4 (+0.0) |
| map | 0 | weak | 65.0% (+0.0) | 1.9 (+0.0) | 25.1% (+0.0) | 1.4% (+0.0) | 7.5 (+0.0) |
| map | 20 | fair | 84.6% (+8.1) | 0.4 (-0.8) | 24.1% (-4.0) | 0.4% (-0.5) | 5.5 (+0.0) |
| map | 20 | weak | 75.6% (+10.5) | 0.8 (-1.1) | 22.6% (-2.5) | 0.8% (-0.6) | 7.7 (+0.2) |
| map | -20 | fair | 66.6% (-9.9) | 2.7 (+1.6) | 31.3% (+3.2) | 1.7% (+0.8) | 5.3 (-0.1) |
| map | -20 | weak | 54.2% (-10.9) | 4.6 (+2.7) | 27.9% (+2.8) | 2.5% (+1.1) | 7.3 (-0.2) |

## today, kit none, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 77.2% | 31.8% | 25.2% | 20.1% | 18.0% | 4.8% | 0.0% | 0.0% | 45.5% | 9.0% | 1.3 | 4.5 | 0.0% | 0.0% |
| weak | 8200 | 60.1% | 17.0% | 24.7% | 18.4% | 21.7% | 16.1% | 2.0% | 0.0% | 59.5% | 20.1% | 6.3 | 6.1 | 0.0% | 0.0% |
| strong | 14600 | 88.9% | 45.1% | 25.0% | 18.8% | 10.9% | 0.3% | 0.0% | 0.0% | 36.9% | 4.2% | 0.0 | 4.3 | 0.0% | 0.0% |
| thin | 14600 | 59.4% | 15.7% | 25.3% | 18.4% | 20.8% | 18.0% | 1.8% | 0.0% | 57.1% | 20.6% | 6.1 | 4.7 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3000 | 48.9% | 5.4% | 25.4% | 18.1% | 21.3% | 19.8% | 10.1% | 0.0% | 64.6% | 28.1% | 15.9 | 6.0 | 0.0% | 0.0% |
| 50 to 59 | 12200 | 57.7% | 14.2% | 24.7% | 18.8% | 21.4% | 19.9% | 1.0% | 0.0% | 60.1% | 21.6% | 6.0 | 4.8 | 0.0% | 0.0% |
| 60 to 69 | 12600 | 67.9% | 23.7% | 25.2% | 19.0% | 20.3% | 11.8% | 0.0% | 0.0% | 52.5% | 15.0% | 2.9 | 5.0 | 0.0% | 0.0% |
| 70 to 79 | 10800 | 79.5% | 34.1% | 25.5% | 19.9% | 18.8% | 1.6% | 0.0% | 0.0% | 43.7% | 6.5% | 0.4 | 4.3 | 0.0% | 0.0% |
| 80 to 89 | 8600 | 87.4% | 43.8% | 25.0% | 18.6% | 12.6% | 0.0% | 0.0% | 0.0% | 34.4% | 3.7% | 0.0 | 4.0 | 0.0% | 0.0% |
| 90 to 99 | 4800 | 97.4% | 53.9% | 24.6% | 18.9% | 2.6% | 0.0% | 0.0% | 0.0% | 35.1% | 4.1% | 0.0 | 5.5 | 0.0% | 0.0% |

## today, kit none, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 85.3% | 41.4% | 25.4% | 18.6% | 13.9% | 0.8% | 0.0% | 0.0% | 36.9% | 4.3% | 0.2 | 4.4 | 0.0% | 0.0% |
| weak | 8200 | 69.8% | 26.6% | 25.4% | 17.9% | 21.8% | 8.2% | 0.2% | 0.0% | 50.2% | 11.1% | 2.1 | 5.9 | 0.0% | 0.0% |
| strong | 14600 | 94.8% | 52.4% | 25.0% | 17.4% | 5.2% | 0.0% | 0.0% | 0.0% | 30.1% | 2.5% | 0.0 | 4.2 | 0.0% | 0.0% |
| thin | 14600 | 69.0% | 25.7% | 25.4% | 18.0% | 20.8% | 10.1% | 0.0% | 0.0% | 48.6% | 12.4% | 2.3 | 4.5 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3000 | 58.3% | 15.6% | 25.2% | 17.4% | 22.0% | 19.3% | 0.5% | 0.0% | 57.4% | 20.8% | 5.3 | 5.4 | 0.0% | 0.0% |
| 60 to 69 | 12400 | 67.7% | 24.2% | 25.2% | 18.3% | 21.3% | 11.0% | 0.0% | 0.0% | 51.0% | 13.1% | 2.5 | 4.6 | 0.0% | 0.0% |
| 70 to 79 | 12400 | 77.5% | 33.4% | 25.6% | 18.5% | 20.0% | 2.6% | 0.0% | 0.0% | 43.8% | 6.6% | 0.6 | 4.9 | 0.0% | 0.0% |
| 80 to 89 | 10800 | 87.4% | 44.1% | 25.3% | 18.0% | 12.6% | 0.0% | 0.0% | 0.0% | 34.7% | 3.3% | 0.0 | 4.2 | 0.0% | 0.0% |
| 90 to 99 | 13400 | 96.4% | 54.1% | 25.0% | 17.3% | 3.6% | 0.0% | 0.0% | 0.0% | 28.1% | 2.1% | 0.0 | 4.5 | 0.0% | 0.0% |

## today, kit none, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 67.7% | 21.8% | 25.3% | 20.6% | 19.1% | 12.4% | 0.7% | 0.0% | 53.6% | 16.5% | 3.7 | 4.6 | 0.0% | 0.0% |
| weak | 8200 | 49.8% | 8.0% | 23.8% | 18.0% | 22.2% | 19.7% | 8.2% | 0.1% | 67.7% | 29.1% | 15.4 | 6.6 | 0.0% | 0.0% |
| strong | 14600 | 81.6% | 35.4% | 25.4% | 20.8% | 15.7% | 2.8% | 0.0% | 0.0% | 45.0% | 8.4% | 0.5 | 4.4 | 0.0% | 0.0% |
| thin | 14600 | 49.8% | 6.2% | 24.8% | 18.8% | 20.9% | 19.3% | 10.0% | 0.0% | 62.8% | 25.9% | 15.5 | 5.2 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 2800 | 39.2% | 0.0% | 21.1% | 18.1% | 21.6% | 19.3% | 19.5% | 0.3% | 70.9% | 34.1% | 25.8 | 6.6 | 0.0% | 0.0% |
| 40 to 49 | 12400 | 47.3% | 4.2% | 24.6% | 18.6% | 22.1% | 19.5% | 11.0% | 0.0% | 65.2% | 26.7% | 17.8 | 5.4 | 0.0% | 0.0% |
| 50 to 59 | 12600 | 58.2% | 14.2% | 24.9% | 19.1% | 20.0% | 19.2% | 2.5% | 0.0% | 60.7% | 23.7% | 7.4 | 5.2 | 0.0% | 0.0% |
| 60 to 69 | 10600 | 69.5% | 23.4% | 25.8% | 20.4% | 19.6% | 10.9% | 0.0% | 0.0% | 52.6% | 14.8% | 2.4 | 4.4 | 0.0% | 0.0% |
| 70 to 79 | 8800 | 79.3% | 33.7% | 25.4% | 20.3% | 19.4% | 1.3% | 0.0% | 0.0% | 43.6% | 6.6% | 0.2 | 4.1 | 0.0% | 0.0% |
| 80 to 89 | 3600 | 92.4% | 42.5% | 25.7% | 24.3% | 7.6% | 0.0% | 0.0% | 0.0% | 43.5% | 9.6% | 0.0 | 5.9 | 0.0% | 0.0% |
| 90 to 99 | 1200 | 97.0% | 53.8% | 24.5% | 18.8% | 3.0% | 0.0% | 0.0% | 0.0% | 35.4% | 5.0% | 0.0 | 4.7 | 0.0% | 0.0% |

## today, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 83.2% | 38.7% | 25.5% | 19.0% | 15.7% | 1.1% | 0.0% | 0.0% | 39.3% | 5.1% | 0.3 | 4.4 | 0.0% | 0.0% |
| weak | 8200 | 67.6% | 24.1% | 25.2% | 18.3% | 21.6% | 10.5% | 0.3% | 0.0% | 52.7% | 13.4% | 2.8 | 5.9 | 0.0% | 0.0% |
| strong | 14600 | 93.3% | 50.5% | 25.0% | 17.7% | 6.7% | 0.0% | 0.0% | 0.0% | 31.8% | 2.7% | 0.0 | 4.3 | 0.0% | 0.0% |
| thin | 14600 | 66.3% | 23.2% | 25.3% | 17.8% | 20.9% | 12.7% | 0.1% | 0.0% | 50.7% | 14.7% | 3.1 | 4.5 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 200 | 57.5% | 9.0% | 31.0% | 17.5% | 15.5% | 19.0% | 8.0% | 0.0% | 60.0% | 27.0% | 10.5 | 7.2 | 0.0% | 0.0% |
| 50 to 59 | 4600 | 60.6% | 15.8% | 25.0% | 19.8% | 19.0% | 19.7% | 0.7% | 0.0% | 57.8% | 24.5% | 5.0 | 5.9 | 0.0% | 0.0% |
| 60 to 69 | 16200 | 65.7% | 23.5% | 25.1% | 17.1% | 22.8% | 11.4% | 0.0% | 0.0% | 51.2% | 12.2% | 2.8 | 4.7 | 0.0% | 0.0% |
| 70 to 79 | 9800 | 80.1% | 35.1% | 25.8% | 19.2% | 19.1% | 0.9% | 0.0% | 0.0% | 42.7% | 5.1% | 0.2 | 4.0 | 0.0% | 0.0% |
| 80 to 89 | 9600 | 88.5% | 44.0% | 25.0% | 19.6% | 11.5% | 0.0% | 0.0% | 0.0% | 37.0% | 5.2% | 0.0 | 4.8 | 0.0% | 0.0% |
| 90 to 99 | 11600 | 95.6% | 53.2% | 25.3% | 17.1% | 4.4% | 0.0% | 0.0% | 0.0% | 28.5% | 2.0% | 0.0 | 4.4 | 0.0% | 0.0% |

## today, kit best, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 90.4% | 47.9% | 25.0% | 17.4% | 9.5% | 0.1% | 0.0% | 0.0% | 31.2% | 2.4% | 0.0 | 4.3 | 0.0% | 0.0% |
| weak | 8200 | 76.6% | 33.9% | 26.1% | 16.6% | 20.2% | 3.2% | 0.0% | 0.0% | 42.8% | 5.5% | 0.6 | 5.8 | 0.0% | 0.0% |
| strong | 14600 | 96.4% | 54.7% | 24.7% | 17.0% | 3.6% | 0.0% | 0.0% | 0.0% | 28.2% | 1.9% | 0.0 | 4.2 | 0.0% | 0.0% |
| thin | 14600 | 76.0% | 32.9% | 25.2% | 17.8% | 20.4% | 3.7% | 0.0% | 0.0% | 42.4% | 6.6% | 0.8 | 4.4 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 200 | 61.0% | 20.5% | 31.5% | 9.0% | 21.0% | 18.0% | 0.0% | 0.0% | 48.0% | 18.0% | 2.0 | 6.4 | 0.0% | 0.0% |
| 60 to 69 | 4600 | 71.2% | 25.8% | 24.6% | 20.7% | 18.8% | 10.0% | 0.0% | 0.0% | 48.9% | 15.1% | 2.0 | 5.8 | 0.0% | 0.0% |
| 70 to 79 | 16200 | 75.3% | 33.1% | 25.7% | 16.5% | 22.8% | 1.9% | 0.0% | 0.0% | 42.5% | 3.7% | 0.4 | 4.6 | 0.0% | 0.0% |
| 80 to 89 | 10000 | 88.5% | 45.7% | 25.4% | 17.4% | 11.5% | 0.0% | 0.0% | 0.0% | 32.9% | 3.0% | 0.0 | 3.9 | 0.0% | 0.0% |
| 90 to 99 | 21000 | 96.2% | 54.3% | 24.7% | 17.2% | 3.8% | 0.0% | 0.0% | 0.0% | 27.9% | 2.0% | 0.0 | 4.5 | 0.0% | 0.0% |

## today, kit best, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 74.7% | 29.1% | 25.4% | 20.2% | 18.5% | 6.7% | 0.1% | 0.0% | 47.5% | 10.9% | 2.0 | 4.5 | 0.0% | 0.0% |
| weak | 8200 | 57.5% | 14.7% | 24.6% | 18.2% | 21.8% | 17.6% | 3.0% | 0.0% | 61.4% | 22.6% | 8.0 | 6.2 | 0.0% | 0.0% |
| strong | 14600 | 87.0% | 42.8% | 25.0% | 19.2% | 12.5% | 0.6% | 0.0% | 0.0% | 39.0% | 5.1% | 0.1 | 4.3 | 0.0% | 0.0% |
| thin | 14600 | 56.7% | 13.1% | 25.2% | 18.4% | 20.9% | 18.9% | 3.5% | 0.0% | 58.5% | 22.0% | 8.2 | 4.8 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 4800 | 51.2% | 5.9% | 25.1% | 20.2% | 19.0% | 19.8% | 10.0% | 0.0% | 65.7% | 31.8% | 15.5 | 6.6 | 0.0% | 0.0% |
| 50 to 59 | 16200 | 55.8% | 13.9% | 24.4% | 17.5% | 22.5% | 19.8% | 1.9% | 0.0% | 59.2% | 20.5% | 7.0 | 4.9 | 0.0% | 0.0% |
| 60 to 69 | 9800 | 69.8% | 25.2% | 25.9% | 18.7% | 20.5% | 9.6% | 0.0% | 0.0% | 50.7% | 12.3% | 2.4 | 4.1 | 0.0% | 0.0% |
| 70 to 79 | 9600 | 81.4% | 33.8% | 25.7% | 21.9% | 17.0% | 1.6% | 0.0% | 0.0% | 45.5% | 9.2% | 0.3 | 4.9 | 0.0% | 0.0% |
| 80 to 89 | 7800 | 86.7% | 43.0% | 24.7% | 19.0% | 13.3% | 0.0% | 0.0% | 0.0% | 34.1% | 3.7% | 0.0 | 4.1 | 0.0% | 0.0% |
| 90 to 99 | 3800 | 96.9% | 53.2% | 25.1% | 18.7% | 3.1% | 0.0% | 0.0% | 0.0% | 38.5% | 4.5% | 0.0 | 5.2 | 0.0% | 0.0% |

## today, kit full, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 85.6% | 42.3% | 25.3% | 18.0% | 13.6% | 0.8% | 0.0% | 0.0% | 36.3% | 3.7% | 0.2 | 4.4 | 0.0% | 0.0% |
| weak | 8200 | 72.7% | 29.9% | 25.6% | 17.2% | 21.5% | 5.8% | 0.0% | 0.0% | 46.9% | 8.2% | 1.3 | 5.8 | 0.0% | 0.0% |
| strong | 14600 | 93.9% | 52.0% | 24.9% | 17.1% | 6.1% | 0.0% | 0.0% | 0.0% | 30.7% | 2.1% | 0.0 | 4.2 | 0.0% | 0.0% |
| thin | 14600 | 69.9% | 26.9% | 25.1% | 17.9% | 21.0% | 9.1% | 0.1% | 0.0% | 47.3% | 11.1% | 2.2 | 4.5 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 1800 | 55.4% | 15.8% | 25.6% | 14.1% | 24.3% | 19.7% | 0.6% | 0.0% | 55.2% | 18.1% | 5.1 | 5.3 | 0.0% | 0.0% |
| 60 to 69 | 13600 | 67.2% | 24.2% | 25.3% | 17.6% | 22.1% | 10.8% | 0.0% | 0.0% | 49.6% | 11.7% | 2.6 | 4.4 | 0.0% | 0.0% |
| 70 to 79 | 12200 | 78.9% | 35.2% | 25.2% | 18.6% | 20.4% | 0.8% | 0.0% | 0.0% | 41.7% | 4.8% | 0.2 | 4.6 | 0.0% | 0.0% |
| 80 to 89 | 8800 | 86.7% | 44.4% | 24.9% | 17.3% | 13.3% | 0.0% | 0.0% | 0.0% | 33.6% | 2.9% | 0.0 | 4.2 | 0.0% | 0.0% |
| 90 to 99 | 15600 | 96.1% | 53.6% | 25.1% | 17.4% | 3.9% | 0.0% | 0.0% | 0.0% | 30.5% | 2.4% | 0.0 | 4.8 | 0.0% | 0.0% |

## today, kit full, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 91.8% | 49.9% | 24.9% | 17.1% | 8.1% | 0.1% | 0.0% | 0.0% | 29.5% | 2.0% | 0.0 | 4.3 | 0.0% | 0.0% |
| weak | 8200 | 82.0% | 40.1% | 25.1% | 16.8% | 16.9% | 1.1% | 0.0% | 0.0% | 37.9% | 2.8% | 0.2 | 5.8 | 0.0% | 0.0% |
| strong | 14600 | 96.6% | 55.0% | 24.7% | 16.9% | 3.4% | 0.0% | 0.0% | 0.0% | 28.1% | 1.7% | 0.0 | 4.2 | 0.0% | 0.0% |
| thin | 14600 | 79.1% | 36.6% | 24.9% | 17.6% | 18.9% | 2.0% | 0.0% | 0.0% | 39.1% | 4.6% | 0.5 | 4.3 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 1800 | 66.5% | 26.5% | 23.1% | 16.9% | 23.6% | 9.9% | 0.0% | 0.0% | 48.7% | 9.3% | 2.4 | 5.2 | 0.0% | 0.0% |
| 70 to 79 | 13600 | 76.7% | 33.9% | 25.7% | 17.1% | 21.7% | 1.6% | 0.0% | 0.0% | 41.1% | 3.9% | 0.3 | 4.3 | 0.0% | 0.0% |
| 80 to 89 | 12200 | 87.5% | 45.4% | 24.7% | 17.5% | 12.5% | 0.0% | 0.0% | 0.0% | 32.3% | 2.5% | 0.0 | 4.5 | 0.0% | 0.0% |
| 90 to 99 | 24400 | 96.2% | 54.6% | 24.6% | 17.0% | 3.8% | 0.0% | 0.0% | 0.0% | 28.0% | 1.8% | 0.0 | 4.6 | 0.0% | 0.0% |

## today, kit full, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 77.6% | 32.9% | 25.2% | 19.6% | 17.5% | 4.8% | 0.1% | 0.0% | 44.3% | 8.2% | 1.5 | 4.5 | 0.0% | 0.0% |
| weak | 8200 | 63.6% | 20.5% | 24.9% | 18.2% | 21.8% | 13.6% | 1.0% | 0.0% | 55.8% | 16.4% | 4.4 | 6.0 | 0.0% | 0.0% |
| strong | 14600 | 88.5% | 45.7% | 24.9% | 17.9% | 11.2% | 0.2% | 0.0% | 0.0% | 36.6% | 3.3% | 0.0 | 4.3 | 0.0% | 0.0% |
| thin | 14600 | 60.2% | 16.7% | 25.4% | 18.2% | 20.8% | 17.0% | 2.0% | 0.0% | 54.9% | 18.5% | 5.9 | 4.6 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 1600 | 46.1% | 5.6% | 25.7% | 14.9% | 22.8% | 21.1% | 10.0% | 0.0% | 58.8% | 21.2% | 15.5 | 5.5 | 0.0% | 0.0% |
| 50 to 59 | 13800 | 57.2% | 14.4% | 24.9% | 17.9% | 21.9% | 19.3% | 1.6% | 0.0% | 57.5% | 19.6% | 6.3 | 4.6 | 0.0% | 0.0% |
| 60 to 69 | 12200 | 69.3% | 25.3% | 25.3% | 18.7% | 20.8% | 9.9% | 0.0% | 0.0% | 50.1% | 12.8% | 2.4 | 4.7 | 0.0% | 0.0% |
| 70 to 79 | 8800 | 78.3% | 34.3% | 25.2% | 18.7% | 20.3% | 1.4% | 0.0% | 0.0% | 42.9% | 5.5% | 0.4 | 4.3 | 0.0% | 0.0% |
| 80 to 89 | 9800 | 88.1% | 43.3% | 25.4% | 19.5% | 11.9% | 0.0% | 0.0% | 0.0% | 37.0% | 4.6% | 0.0 | 4.4 | 0.0% | 0.0% |
| 90 to 99 | 5800 | 97.5% | 54.7% | 24.5% | 18.3% | 2.5% | 0.0% | 0.0% | 0.0% | 34.8% | 3.0% | 0.0 | 5.7 | 0.0% | 0.0% |

## all, kit none, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 81.5% | 44.7% | 23.2% | 13.6% | 16.3% | 1.9% | 0.4% | 0.0% | 24.0% | 1.0% | 1.0 | 3.8 | 1.2% | 0.4% |
| weak | 8200 | 72.4% | 35.5% | 22.6% | 14.2% | 24.4% | 3.0% | 0.3% | 0.0% | 18.9% | 1.4% | 1.3 | 4.8 | 3.8% | 0.6% |
| strong | 14600 | 91.5% | 62.0% | 20.9% | 8.5% | 8.2% | 0.4% | 0.0% | 0.0% | 12.2% | 0.1% | 0.1 | 3.5 | 0.7% | 0.2% |
| thin | 14600 | 63.7% | 23.5% | 23.8% | 16.4% | 24.5% | 10.2% | 1.4% | 0.3% | 27.8% | 1.8% | 4.4 | 3.9 | 1.9% | 0.5% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 222 | 40.1% | 2.7% | 22.5% | 14.9% | 25.2% | 21.6% | 12.6% | 0.5% | 41.9% | 10.8% | 19.8 | 5.7 | 0.0% | 2.7% |
| 50 to 59 | 5584 | 51.3% | 12.5% | 23.4% | 15.5% | 26.5% | 19.3% | 2.0% | 0.7% | 44.9% | 2.0% | 7.7 | 2.9 | 2.0% | 0.7% |
| 60 to 69 | 6574 | 61.3% | 22.0% | 24.2% | 15.1% | 28.4% | 9.1% | 1.2% | 0.0% | 30.6% | 2.8% | 3.7 | 4.1 | 1.0% | 0.8% |
| 70 to 79 | 10493 | 74.7% | 33.1% | 24.0% | 17.5% | 23.2% | 1.6% | 0.5% | 0.0% | 23.3% | 1.3% | 1.2 | 3.6 | 1.3% | 0.5% |
| 80 to 89 | 8368 | 79.3% | 41.0% | 23.2% | 15.2% | 19.6% | 1.1% | 0.0% | 0.0% | 14.6% | 1.0% | 0.4 | 3.9 | 3.3% | 0.3% |
| 90 to 99 | 8597 | 87.9% | 50.5% | 23.2% | 14.2% | 11.2% | 0.9% | 0.0% | 0.0% | 6.2% | 0.2% | 0.3 | 3.5 | 3.1% | 0.2% |
| 100 to 109 | 5444 | 90.4% | 59.5% | 21.8% | 9.1% | 9.6% | 0.0% | 0.0% | 0.0% | 12.9% | 0.1% | 0.1 | 4.6 | 0.0% | 0.3% |
| 110 to 119 | 3185 | 96.9% | 72.1% | 23.5% | 1.3% | 3.1% | 0.0% | 0.0% | 0.0% | 15.0% | 0.0% | 0.0 | 4.9 | 0.0% | 0.1% |
| 120 to 129 | 2632 | 97.3% | 81.2% | 15.2% | 0.9% | 2.7% | 0.0% | 0.0% | 0.0% | 27.0% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 130 to 139 | 501 | 100.0% | 95.0% | 4.2% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 37.5% | 0.0% | 0.0 | 5.8 | 0.0% | 0.0% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## all, kit none, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 87.8% | 54.8% | 22.5% | 10.6% | 11.5% | 0.7% | 0.0% | 0.0% | 19.3% | 0.4% | 0.2 | 3.7 | 0.6% | 0.0% |
| weak | 8200 | 82.4% | 46.4% | 22.7% | 13.3% | 16.4% | 1.0% | 0.1% | 0.0% | 15.6% | 0.5% | 0.4 | 4.8 | 1.5% | 0.2% |
| strong | 14600 | 94.5% | 71.5% | 17.5% | 5.6% | 5.4% | 0.1% | 0.0% | 0.0% | 11.1% | 0.0% | 0.0 | 3.5 | 0.4% | 0.0% |
| thin | 14600 | 73.1% | 34.0% | 23.7% | 15.4% | 21.2% | 5.1% | 0.5% | 0.0% | 23.0% | 0.7% | 1.8 | 3.7 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 156 | 47.4% | 10.9% | 27.6% | 9.0% | 26.3% | 24.4% | 1.9% | 0.0% | 41.7% | 5.8% | 7.1 | 5.0 | 0.0% | 0.6% |
| 60 to 69 | 5300 | 61.7% | 22.6% | 24.2% | 14.8% | 26.0% | 11.5% | 0.9% | 0.0% | 39.5% | 0.8% | 3.6 | 2.6 | 1.4% | 0.2% |
| 70 to 79 | 6549 | 69.8% | 31.0% | 23.8% | 15.0% | 28.0% | 1.6% | 0.6% | 0.0% | 24.3% | 1.0% | 1.1 | 3.9 | 1.0% | 0.1% |
| 80 to 89 | 10659 | 83.6% | 43.3% | 23.9% | 16.4% | 15.4% | 1.0% | 0.0% | 0.0% | 17.2% | 0.4% | 0.3 | 3.6 | 0.9% | 0.1% |
| 90 to 99 | 8301 | 89.4% | 52.0% | 22.4% | 15.0% | 9.5% | 1.0% | 0.0% | 0.0% | 11.6% | 0.5% | 0.3 | 3.9 | 1.2% | 0.1% |
| 100 to 109 | 8650 | 94.0% | 61.5% | 23.6% | 8.9% | 6.0% | 0.0% | 0.0% | 0.0% | 4.9% | 0.0% | 0.0 | 3.4 | 0.7% | 0.0% |
| 110 to 119 | 5584 | 90.3% | 67.2% | 21.6% | 1.5% | 9.7% | 0.0% | 0.0% | 0.0% | 13.0% | 0.0% | 0.0 | 4.5 | 0.0% | 0.0% |
| 120 to 129 | 3287 | 97.4% | 82.1% | 14.2% | 1.0% | 2.6% | 0.0% | 0.0% | 0.0% | 12.9% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 2574 | 96.9% | 90.6% | 5.4% | 0.9% | 3.1% | 0.0% | 0.0% | 0.0% | 29.7% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 140 to 149 | 540 | 100.0% | 99.3% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 37.0% | 0.0% | 0.0 | 5.7 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## all, kit none, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 71.6% | 33.6% | 22.5% | 15.5% | 22.5% | 5.2% | 0.6% | 0.1% | 27.2% | 2.0% | 2.3 | 3.8 | 4.8% | 0.7% |
| weak | 8200 | 60.9% | 24.6% | 21.5% | 14.8% | 31.2% | 6.9% | 0.9% | 0.1% | 22.0% | 3.0% | 3.0 | 4.8 | 8.5% | 1.0% |
| strong | 14600 | 84.6% | 51.0% | 22.4% | 11.2% | 14.7% | 0.7% | 0.1% | 0.0% | 12.9% | 0.3% | 0.3 | 3.5 | 2.9% | 0.5% |
| thin | 14600 | 52.2% | 13.2% | 22.8% | 16.2% | 28.7% | 13.3% | 5.2% | 0.6% | 30.4% | 3.1% | 9.5 | 4.0 | 6.1% | 0.9% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 238 | 31.9% | 0.0% | 16.8% | 15.1% | 24.4% | 16.8% | 21.8% | 5.0% | 39.5% | 13.0% | 34.5 | 6.3 | 0.0% | 2.9% |
| 40 to 49 | 5592 | 41.1% | 2.7% | 23.4% | 14.9% | 27.6% | 19.0% | 11.4% | 1.0% | 46.9% | 3.6% | 17.0 | 3.2 | 2.5% | 1.1% |
| 50 to 59 | 6243 | 52.7% | 13.4% | 23.4% | 15.8% | 27.6% | 17.7% | 1.6% | 0.5% | 36.9% | 5.4% | 7.8 | 4.3 | 1.1% | 1.4% |
| 60 to 69 | 10116 | 65.3% | 22.9% | 24.4% | 17.9% | 24.6% | 9.2% | 1.0% | 0.0% | 29.8% | 2.8% | 3.7 | 3.8 | 1.9% | 0.8% |
| 70 to 79 | 8276 | 69.7% | 30.6% | 22.5% | 16.7% | 28.5% | 1.3% | 0.5% | 0.0% | 17.4% | 1.7% | 0.9 | 3.9 | 5.1% | 0.5% |
| 80 to 89 | 9319 | 71.2% | 37.0% | 20.5% | 13.8% | 28.0% | 0.8% | 0.0% | 0.0% | 6.4% | 0.4% | 0.4 | 3.3 | 13.5% | 0.6% |
| 90 to 99 | 5813 | 78.1% | 44.3% | 20.4% | 13.5% | 21.2% | 0.7% | 0.0% | 0.0% | 11.9% | 0.2% | 0.3 | 4.3 | 11.0% | 0.4% |
| 100 to 109 | 3099 | 96.4% | 61.4% | 24.8% | 10.1% | 3.6% | 0.0% | 0.0% | 0.0% | 15.9% | 0.0% | 0.0 | 5.0 | 0.0% | 0.4% |
| 110 to 119 | 2451 | 96.9% | 71.6% | 23.3% | 2.0% | 3.1% | 0.0% | 0.0% | 0.0% | 27.3% | 0.0% | 0.0 | 5.2 | 0.0% | 0.3% |
| 120 to 129 | 453 | 100.0% | 85.9% | 13.7% | 0.4% | 0.0% | 0.0% | 0.0% | 0.0% | 38.0% | 0.0% | 0.0 | 5.8 | 0.0% | 0.2% |
| 140 to 149 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## all, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 88.0% | 53.0% | 23.5% | 11.6% | 11.2% | 0.7% | 0.1% | 0.0% | 19.8% | 0.7% | 0.4 | 3.7 | 1.2% | 0.3% |
| weak | 8200 | 79.4% | 43.0% | 22.6% | 13.8% | 19.1% | 1.4% | 0.1% | 0.0% | 17.1% | 1.1% | 0.7 | 4.8 | 3.8% | 0.6% |
| strong | 14600 | 96.7% | 70.8% | 19.4% | 6.4% | 3.2% | 0.2% | 0.0% | 0.0% | 11.6% | 0.0% | 0.1 | 3.5 | 0.7% | 0.2% |
| thin | 14600 | 71.8% | 31.8% | 24.2% | 15.9% | 20.9% | 6.6% | 0.6% | 0.0% | 22.0% | 1.1% | 2.4 | 3.7 | 1.9% | 0.5% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3452 | 56.3% | 17.9% | 24.4% | 14.0% | 26.7% | 15.9% | 1.0% | 0.0% | 41.0% | 1.0% | 5.1 | 2.2 | 3.2% | 0.4% |
| 60 to 69 | 3879 | 64.1% | 24.5% | 23.6% | 16.1% | 26.0% | 8.9% | 0.9% | 0.0% | 28.1% | 2.3% | 3.5 | 3.6 | 1.8% | 0.9% |
| 70 to 79 | 7829 | 75.6% | 33.1% | 25.5% | 16.9% | 22.3% | 1.7% | 0.5% | 0.0% | 25.0% | 1.0% | 1.1 | 3.5 | 1.8% | 0.6% |
| 80 to 89 | 9927 | 82.1% | 42.9% | 23.7% | 15.6% | 16.8% | 1.1% | 0.0% | 0.0% | 14.2% | 1.0% | 0.5 | 3.9 | 2.8% | 0.5% |
| 90 to 99 | 8079 | 88.4% | 51.3% | 22.3% | 14.7% | 10.7% | 0.9% | 0.0% | 0.0% | 11.1% | 0.6% | 0.3 | 3.7 | 3.3% | 0.2% |
| 100 to 109 | 7697 | 97.7% | 62.7% | 24.8% | 10.1% | 2.3% | 0.0% | 0.0% | 0.0% | 6.6% | 0.1% | 0.1 | 3.7 | 0.0% | 0.3% |
| 110 to 119 | 4735 | 94.7% | 69.5% | 23.8% | 1.4% | 5.3% | 0.0% | 0.0% | 0.0% | 16.3% | 0.0% | 0.1 | 4.7 | 0.0% | 0.3% |
| 120 to 129 | 4345 | 99.7% | 84.1% | 14.6% | 1.0% | 0.3% | 0.0% | 0.0% | 0.0% | 14.2% | 0.0% | 0.0 | 4.8 | 0.0% | 0.0% |
| 130 to 139 | 1344 | 94.6% | 89.4% | 4.5% | 0.8% | 5.4% | 0.0% | 0.0% | 0.0% | 39.3% | 0.0% | 0.0 | 5.5 | 0.0% | 0.1% |
| 140 to 149 | 313 | 100.0% | 98.7% | 1.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## all, kit best, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 93.6% | 63.4% | 21.3% | 8.9% | 5.9% | 0.5% | 0.0% | 0.0% | 15.1% | 0.2% | 0.2 | 3.6 | 0.6% | 0.0% |
| weak | 8200 | 88.8% | 53.9% | 22.8% | 12.1% | 10.6% | 0.5% | 0.0% | 0.0% | 13.3% | 0.3% | 0.2 | 4.8 | 1.5% | 0.2% |
| strong | 14600 | 97.9% | 80.4% | 15.0% | 2.6% | 2.1% | 0.0% | 0.0% | 0.0% | 10.6% | 0.0% | 0.0 | 3.4 | 0.4% | 0.0% |
| thin | 14600 | 81.6% | 42.6% | 23.8% | 15.2% | 15.9% | 2.3% | 0.3% | 0.0% | 17.5% | 0.4% | 0.8 | 3.6 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 3276 | 66.5% | 28.1% | 24.5% | 14.0% | 26.4% | 6.1% | 0.9% | 0.0% | 35.7% | 0.4% | 2.3 | 2.0 | 2.3% | 0.2% |
| 70 to 79 | 3772 | 74.0% | 35.1% | 23.1% | 15.9% | 24.1% | 1.6% | 0.3% | 0.0% | 21.6% | 0.9% | 0.8 | 3.4 | 1.7% | 0.2% |
| 80 to 89 | 7644 | 85.1% | 43.1% | 25.6% | 16.5% | 13.8% | 1.0% | 0.0% | 0.0% | 18.5% | 0.3% | 0.3 | 3.4 | 1.3% | 0.1% |
| 90 to 99 | 10115 | 92.9% | 53.7% | 23.2% | 16.0% | 6.0% | 1.1% | 0.0% | 0.0% | 9.6% | 0.4% | 0.3 | 3.9 | 1.0% | 0.1% |
| 100 to 109 | 7831 | 94.3% | 61.9% | 23.0% | 9.4% | 5.7% | 0.0% | 0.0% | 0.0% | 8.4% | 0.2% | 0.1 | 3.7 | 0.7% | 0.1% |
| 110 to 119 | 8096 | 98.3% | 73.0% | 23.7% | 1.6% | 1.7% | 0.0% | 0.0% | 0.0% | 5.2% | 0.0% | 0.0 | 3.6 | 0.0% | 0.0% |
| 120 to 129 | 4987 | 95.0% | 79.3% | 15.0% | 0.8% | 5.0% | 0.0% | 0.0% | 0.0% | 15.2% | 0.0% | 0.0 | 4.7 | 0.0% | 0.0% |
| 130 to 139 | 4128 | 100.0% | 94.5% | 4.5% | 0.9% | 0.0% | 0.0% | 0.0% | 0.0% | 15.4% | 0.0% | 0.0 | 4.8 | 0.0% | 0.0% |
| 140 to 149 | 1411 | 94.3% | 93.5% | 0.9% | 0.0% | 5.7% | 0.0% | 0.0% | 0.0% | 40.0% | 0.0% | 0.0 | 5.5 | 0.0% | 0.0% |
| 150 to 159 | 340 | 100.0% | 98.8% | 1.2% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 170 to 179 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## all, kit best, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 78.5% | 41.6% | 22.5% | 14.3% | 18.5% | 2.6% | 0.4% | 0.0% | 23.2% | 1.6% | 1.3 | 3.7 | 4.8% | 0.6% |
| weak | 8200 | 67.8% | 31.7% | 21.9% | 14.2% | 28.1% | 3.8% | 0.3% | 0.0% | 19.4% | 2.2% | 1.7 | 4.7 | 8.5% | 0.9% |
| strong | 14600 | 90.9% | 59.5% | 22.2% | 9.2% | 8.7% | 0.4% | 0.0% | 0.0% | 12.3% | 0.2% | 0.2 | 3.5 | 2.9% | 0.5% |
| thin | 14600 | 60.4% | 20.6% | 23.4% | 16.5% | 25.9% | 11.2% | 2.2% | 0.3% | 25.6% | 2.4% | 5.6 | 3.7 | 6.0% | 0.8% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3512 | 46.9% | 7.9% | 23.9% | 15.0% | 26.0% | 19.8% | 6.3% | 0.9% | 43.9% | 1.6% | 12.2 | 2.4 | 4.0% | 0.5% |
| 50 to 59 | 3763 | 53.8% | 14.2% | 23.6% | 16.0% | 26.0% | 17.9% | 1.8% | 0.4% | 34.0% | 5.0% | 7.2 | 3.8 | 1.8% | 1.5% |
| 60 to 69 | 7707 | 66.0% | 23.7% | 24.4% | 18.0% | 24.0% | 9.0% | 1.1% | 0.0% | 31.7% | 2.8% | 3.9 | 3.6 | 2.5% | 1.1% |
| 70 to 79 | 9520 | 72.5% | 32.4% | 23.6% | 16.5% | 25.3% | 1.7% | 0.4% | 0.0% | 18.7% | 2.2% | 1.2 | 3.9 | 4.4% | 0.6% |
| 80 to 89 | 8892 | 71.1% | 36.6% | 20.9% | 13.6% | 28.1% | 0.8% | 0.0% | 0.0% | 11.3% | 1.0% | 0.4 | 3.4 | 14.2% | 0.5% |
| 90 to 99 | 7960 | 85.6% | 48.7% | 22.6% | 14.3% | 13.6% | 0.9% | 0.0% | 0.0% | 7.4% | 0.3% | 0.5 | 3.5 | 7.8% | 0.6% |
| 100 to 109 | 4620 | 95.0% | 61.5% | 23.2% | 10.3% | 5.0% | 0.0% | 0.0% | 0.0% | 16.7% | 0.1% | 0.1 | 4.8 | 0.0% | 0.3% |
| 110 to 119 | 4110 | 99.1% | 73.2% | 24.0% | 1.9% | 0.9% | 0.0% | 0.0% | 0.0% | 14.8% | 0.0% | 0.0 | 4.9 | 0.0% | 0.3% |
| 120 to 129 | 1234 | 94.6% | 80.7% | 13.0% | 0.9% | 5.4% | 0.0% | 0.0% | 0.0% | 39.1% | 0.0% | 0.1 | 5.5 | 0.0% | 0.5% |
| 130 to 139 | 282 | 100.0% | 93.6% | 5.7% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.4% | 0.0% | 0.0 | 5.1 | 0.0% | 0.4% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## all, kit full, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 90.4% | 58.9% | 21.4% | 10.1% | 8.9% | 0.7% | 0.1% | 0.0% | 19.2% | 0.6% | 0.4 | 3.7 | 1.1% | 0.3% |
| weak | 8200 | 87.7% | 53.3% | 22.6% | 11.9% | 11.4% | 0.9% | 0.0% | 0.0% | 15.8% | 0.9% | 0.5 | 4.8 | 3.2% | 0.6% |
| strong | 14600 | 97.5% | 75.4% | 16.4% | 5.7% | 2.3% | 0.2% | 0.0% | 0.0% | 11.4% | 0.0% | 0.1 | 3.5 | 0.7% | 0.1% |
| thin | 14600 | 75.8% | 37.1% | 24.1% | 14.6% | 18.0% | 5.7% | 0.5% | 0.0% | 20.8% | 1.0% | 2.0 | 3.7 | 1.6% | 0.4% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3350 | 56.5% | 18.1% | 24.4% | 13.9% | 26.7% | 15.8% | 1.1% | 0.0% | 41.0% | 1.0% | 5.2 | 2.1 | 3.3% | 0.3% |
| 60 to 69 | 3165 | 64.4% | 25.1% | 24.1% | 15.2% | 27.2% | 7.6% | 0.8% | 0.0% | 29.1% | 2.4% | 2.8 | 3.5 | 2.1% | 1.0% |
| 70 to 79 | 6437 | 75.8% | 33.7% | 25.5% | 16.7% | 22.5% | 1.4% | 0.3% | 0.0% | 28.8% | 1.1% | 0.8 | 3.0 | 1.5% | 0.5% |
| 80 to 89 | 5957 | 81.4% | 43.9% | 22.4% | 15.1% | 17.5% | 1.1% | 0.0% | 0.0% | 17.1% | 1.2% | 0.6 | 3.7 | 3.4% | 0.6% |
| 90 to 99 | 9335 | 92.1% | 52.8% | 23.7% | 15.6% | 6.7% | 1.1% | 0.0% | 0.0% | 8.2% | 0.5% | 0.4 | 3.6 | 2.9% | 0.2% |
| 100 to 109 | 8161 | 98.4% | 63.4% | 24.5% | 10.4% | 1.6% | 0.0% | 0.0% | 0.0% | 3.6% | 0.1% | 0.0 | 3.6 | 0.0% | 0.2% |
| 110 to 119 | 5586 | 98.2% | 71.8% | 24.6% | 1.9% | 1.8% | 0.0% | 0.0% | 0.0% | 10.7% | 0.1% | 0.1 | 4.7 | 0.0% | 0.2% |
| 120 to 129 | 3379 | 99.6% | 83.1% | 15.6% | 0.9% | 0.4% | 0.0% | 0.0% | 0.0% | 8.6% | 0.0% | 0.0 | 4.3 | 0.0% | 0.1% |
| 130 to 139 | 4602 | 98.4% | 92.9% | 4.6% | 1.0% | 1.6% | 0.0% | 0.0% | 0.0% | 25.0% | 0.0% | 0.0 | 5.3 | 0.0% | 0.1% |
| 140 to 149 | 1276 | 100.0% | 99.1% | 0.9% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 42.3% | 0.0% | 0.0 | 5.7 | 0.0% | 0.0% |
| 150 to 159 | 191 | 100.0% | 97.9% | 2.1% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 160 to 169 | 561 | 100.0% | 99.1% | 0.9% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 2.2 | 0.0% | 0.0% |

## all, kit full, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 95.3% | 68.7% | 18.6% | 7.9% | 4.2% | 0.5% | 0.0% | 0.0% | 14.7% | 0.2% | 0.2 | 3.6 | 0.6% | 0.0% |
| weak | 8200 | 94.0% | 64.3% | 21.5% | 8.1% | 5.8% | 0.2% | 0.0% | 0.0% | 11.8% | 0.2% | 0.1 | 4.7 | 1.3% | 0.1% |
| strong | 14600 | 98.6% | 83.6% | 13.0% | 2.0% | 1.4% | 0.0% | 0.0% | 0.0% | 10.6% | 0.0% | 0.0 | 3.4 | 0.4% | 0.0% |
| thin | 14600 | 84.4% | 47.6% | 24.0% | 12.8% | 13.4% | 1.9% | 0.3% | 0.0% | 16.7% | 0.4% | 0.7 | 3.6 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 3204 | 66.7% | 28.2% | 24.7% | 13.8% | 26.2% | 6.1% | 1.0% | 0.0% | 35.6% | 0.4% | 2.3 | 1.9 | 2.4% | 0.2% |
| 70 to 79 | 3096 | 74.5% | 35.9% | 23.2% | 15.4% | 24.0% | 1.3% | 0.2% | 0.0% | 22.7% | 1.0% | 0.6 | 3.4 | 2.1% | 0.2% |
| 80 to 89 | 6444 | 85.2% | 43.6% | 25.3% | 16.3% | 13.7% | 1.0% | 0.0% | 0.0% | 21.1% | 0.3% | 0.3 | 3.0 | 1.1% | 0.1% |
| 90 to 99 | 5769 | 92.7% | 53.3% | 23.5% | 15.9% | 6.3% | 1.1% | 0.0% | 0.0% | 11.6% | 0.5% | 0.3 | 3.6 | 1.7% | 0.1% |
| 100 to 109 | 9223 | 98.1% | 63.9% | 24.7% | 9.5% | 1.9% | 0.0% | 0.0% | 0.0% | 4.5% | 0.1% | 0.0 | 3.5 | 0.6% | 0.0% |
| 110 to 119 | 8204 | 98.6% | 73.5% | 23.7% | 1.5% | 1.4% | 0.0% | 0.0% | 0.0% | 2.7% | 0.0% | 0.0 | 3.5 | 0.0% | 0.0% |
| 120 to 129 | 5872 | 98.8% | 81.9% | 16.0% | 0.9% | 1.2% | 0.0% | 0.0% | 0.0% | 9.8% | 0.0% | 0.0 | 4.7 | 0.0% | 0.0% |
| 130 to 139 | 3740 | 100.0% | 94.4% | 4.5% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 7.4% | 0.0% | 0.0 | 4.2 | 0.0% | 0.0% |
| 140 to 149 | 4735 | 98.3% | 97.4% | 1.0% | 0.0% | 1.7% | 0.0% | 0.0% | 0.0% | 24.4% | 0.0% | 0.0 | 5.3 | 0.0% | 0.0% |
| 150 to 159 | 946 | 100.0% | 98.9% | 1.1% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 59.7% | 0.0% | 0.0 | 6.0 | 0.0% | 0.0% |
| 160 to 169 | 194 | 100.0% | 97.9% | 2.1% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 170 to 179 | 573 | 100.0% | 99.1% | 0.9% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 2.2 | 0.0% | 0.0% |

## all, kit full, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 81.9% | 47.1% | 22.3% | 12.5% | 15.5% | 2.3% | 0.3% | 0.0% | 22.6% | 1.5% | 1.2 | 3.7 | 4.5% | 0.6% |
| weak | 8200 | 76.0% | 41.0% | 22.2% | 12.9% | 21.3% | 2.5% | 0.2% | 0.0% | 18.4% | 1.8% | 1.1 | 4.7 | 8.1% | 0.8% |
| strong | 14600 | 92.2% | 64.6% | 19.5% | 8.2% | 7.4% | 0.3% | 0.0% | 0.0% | 12.2% | 0.1% | 0.2 | 3.5 | 2.8% | 0.4% |
| thin | 14600 | 64.6% | 26.0% | 23.2% | 15.4% | 23.7% | 9.4% | 2.0% | 0.3% | 23.8% | 2.0% | 4.9 | 3.7 | 5.4% | 0.7% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3407 | 47.0% | 8.1% | 23.8% | 15.2% | 26.2% | 19.6% | 6.1% | 1.0% | 43.6% | 1.4% | 12.0 | 2.2 | 4.2% | 0.4% |
| 50 to 59 | 3020 | 53.7% | 14.7% | 23.5% | 15.5% | 27.1% | 17.4% | 1.6% | 0.3% | 36.0% | 5.1% | 6.5 | 3.6 | 2.3% | 1.7% |
| 60 to 69 | 6232 | 66.1% | 24.3% | 24.1% | 17.7% | 24.7% | 8.2% | 1.0% | 0.0% | 36.7% | 2.8% | 3.6 | 3.2 | 2.1% | 0.9% |
| 70 to 79 | 5904 | 70.5% | 32.7% | 23.3% | 14.5% | 27.3% | 1.7% | 0.6% | 0.0% | 22.1% | 2.7% | 1.5 | 3.7 | 5.3% | 0.8% |
| 80 to 89 | 9960 | 74.9% | 38.7% | 21.9% | 14.3% | 24.1% | 1.0% | 0.0% | 0.0% | 9.9% | 0.9% | 0.4 | 3.4 | 12.1% | 0.4% |
| 90 to 99 | 8633 | 86.7% | 49.4% | 22.7% | 14.6% | 12.5% | 0.8% | 0.0% | 0.0% | 4.6% | 0.3% | 0.4 | 3.5 | 7.7% | 0.6% |
| 100 to 109 | 5018 | 97.9% | 62.2% | 24.4% | 11.3% | 2.1% | 0.0% | 0.0% | 0.0% | 11.9% | 0.1% | 0.2 | 4.9 | 0.0% | 0.4% |
| 110 to 119 | 3623 | 99.1% | 73.3% | 23.7% | 2.2% | 0.9% | 0.0% | 0.0% | 0.0% | 10.3% | 0.0% | 0.2 | 4.4 | 0.0% | 0.6% |
| 120 to 129 | 4310 | 98.4% | 82.8% | 14.6% | 1.0% | 1.6% | 0.0% | 0.0% | 0.0% | 25.0% | 0.0% | 0.0 | 5.3 | 0.0% | 0.3% |
| 130 to 139 | 1163 | 100.0% | 94.2% | 4.8% | 0.9% | 0.0% | 0.0% | 0.0% | 0.0% | 41.8% | 0.0% | 0.1 | 5.7 | 0.0% | 0.4% |
| 140 to 149 | 184 | 100.0% | 97.8% | 2.2% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.5% | 0.0% | 0.0 | 5.1 | 0.0% | 0.5% |
| 150 to 159 | 546 | 100.0% | 99.3% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.2% | 0.0% | 0.0 | 2.1 | 0.0% | 0.2% |

## map, kit none, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 76.5% | 41.1% | 21.9% | 13.5% | 20.7% | 2.4% | 0.4% | 0.0% | 28.1% | 1.0% | 1.2 | 5.4 | 5.4% | 0.8% |
| weak | 8200 | 65.0% | 30.5% | 21.1% | 13.5% | 30.3% | 4.4% | 0.3% | 0.0% | 25.1% | 1.4% | 1.9 | 7.5 | 10.7% | 1.5% |
| strong | 14600 | 88.0% | 58.3% | 20.8% | 8.8% | 11.7% | 0.4% | 0.0% | 0.0% | 20.8% | 0.2% | 0.2 | 5.4 | 3.3% | 0.3% |
| thin | 14600 | 58.3% | 20.5% | 22.2% | 15.7% | 29.2% | 10.4% | 1.6% | 0.4% | 31.4% | 2.1% | 4.9 | 5.3 | 7.0% | 1.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 186 | 0.0% | 0.0% | 0.0% | 0.0% | 78.5% | 21.5% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.6 | 100.0% | 0.0% |
| 40 to 49 | 672 | 40.2% | 3.3% | 22.2% | 14.7% | 31.4% | 17.6% | 10.4% | 0.4% | 27.8% | 5.1% | 14.9 | 4.0 | 10.4% | 1.0% |
| 50 to 59 | 7242 | 48.4% | 12.0% | 21.7% | 14.8% | 31.1% | 18.0% | 1.7% | 0.7% | 44.3% | 1.6% | 7.2 | 3.2 | 5.7% | 0.9% |
| 60 to 69 | 5787 | 58.2% | 21.0% | 23.1% | 14.1% | 32.0% | 8.8% | 1.1% | 0.0% | 29.4% | 2.7% | 3.9 | 5.7 | 7.1% | 1.6% |
| 70 to 79 | 10685 | 69.7% | 30.7% | 22.2% | 16.8% | 28.3% | 1.5% | 0.5% | 0.0% | 24.0% | 1.5% | 1.3 | 5.3 | 8.4% | 0.9% |
| 80 to 89 | 9809 | 73.0% | 37.3% | 21.6% | 14.1% | 26.0% | 1.0% | 0.0% | 0.0% | 15.3% | 0.9% | 0.5 | 5.0 | 10.1% | 0.7% |
| 90 to 99 | 7148 | 87.4% | 50.2% | 22.6% | 14.5% | 11.7% | 0.9% | 0.0% | 0.0% | 10.3% | 0.3% | 0.4 | 5.1 | 2.8% | 0.8% |
| 100 to 109 | 4508 | 91.0% | 60.3% | 21.9% | 8.9% | 9.0% | 0.0% | 0.0% | 0.0% | 25.6% | 0.1% | 0.0 | 8.3 | 0.0% | 0.5% |
| 110 to 119 | 3118 | 95.7% | 71.5% | 22.8% | 1.4% | 4.3% | 0.0% | 0.0% | 0.0% | 44.1% | 0.0% | 0.1 | 9.2 | 0.0% | 0.6% |
| 120 to 129 | 2028 | 96.8% | 80.4% | 15.5% | 0.8% | 3.2% | 0.0% | 0.0% | 0.0% | 52.8% | 0.0% | 0.0 | 11.5 | 0.0% | 0.5% |
| 130 to 139 | 417 | 100.0% | 95.7% | 4.1% | 0.2% | 0.0% | 0.0% | 0.0% | 0.0% | 71.7% | 0.0% | 0.0 | 10.3 | 0.0% | 0.0% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## map, kit none, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 84.6% | 51.4% | 21.9% | 11.2% | 14.4% | 0.9% | 0.1% | 0.0% | 24.1% | 0.4% | 0.4 | 5.5 | 2.8% | 0.4% |
| weak | 8200 | 75.6% | 41.4% | 21.5% | 12.7% | 22.6% | 1.7% | 0.1% | 0.0% | 22.6% | 0.8% | 0.8 | 7.7 | 6.7% | 1.0% |
| strong | 14600 | 93.0% | 68.6% | 18.1% | 6.2% | 6.8% | 0.2% | 0.0% | 0.0% | 20.7% | 0.1% | 0.1 | 5.5 | 1.6% | 0.2% |
| thin | 14600 | 68.7% | 31.0% | 22.8% | 14.9% | 24.8% | 5.8% | 0.7% | 0.0% | 27.0% | 1.2% | 2.1 | 5.3 | 3.8% | 0.6% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 142 | 0.0% | 0.0% | 0.0% | 0.0% | 87.3% | 12.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.4 | 100.0% | 0.0% |
| 50 to 59 | 667 | 48.0% | 11.8% | 22.0% | 14.1% | 32.5% | 16.0% | 3.4% | 0.0% | 26.1% | 3.9% | 7.0 | 3.5 | 10.2% | 1.2% |
| 60 to 69 | 7056 | 58.0% | 21.3% | 22.7% | 14.0% | 30.7% | 10.2% | 1.0% | 0.0% | 37.8% | 1.0% | 3.4 | 2.9 | 4.4% | 0.5% |
| 70 to 79 | 5761 | 67.2% | 30.4% | 22.3% | 14.5% | 30.5% | 1.7% | 0.5% | 0.0% | 23.4% | 1.4% | 1.3 | 5.7 | 5.2% | 1.1% |
| 80 to 89 | 10790 | 79.6% | 41.1% | 22.7% | 15.9% | 19.5% | 0.9% | 0.0% | 0.0% | 18.9% | 0.7% | 0.4 | 5.3 | 5.7% | 0.6% |
| 90 to 99 | 9528 | 86.6% | 49.6% | 22.6% | 14.4% | 12.4% | 1.0% | 0.0% | 0.0% | 13.8% | 0.6% | 0.4 | 5.3 | 3.4% | 0.4% |
| 100 to 109 | 7162 | 93.9% | 61.2% | 23.7% | 9.1% | 6.1% | 0.0% | 0.0% | 0.0% | 9.8% | 0.1% | 0.1 | 5.2 | 0.0% | 0.3% |
| 110 to 119 | 4700 | 91.1% | 68.5% | 21.2% | 1.4% | 8.9% | 0.0% | 0.0% | 0.0% | 25.7% | 0.0% | 0.0 | 8.3 | 0.0% | 0.2% |
| 120 to 129 | 3282 | 96.6% | 80.9% | 14.8% | 0.9% | 3.4% | 0.0% | 0.0% | 0.0% | 47.7% | 0.0% | 0.0 | 9.4 | 0.0% | 0.3% |
| 130 to 139 | 2039 | 96.9% | 89.8% | 6.0% | 1.0% | 3.1% | 0.0% | 0.0% | 0.0% | 48.0% | 0.0% | 0.0 | 11.4 | 0.0% | 0.3% |
| 140 to 149 | 473 | 100.0% | 99.6% | 0.4% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 71.2% | 0.0% | 0.0 | 10.2 | 0.0% | 0.2% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## map, kit none, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 66.6% | 30.4% | 21.2% | 15.0% | 27.0% | 5.4% | 0.8% | 0.1% | 31.3% | 1.7% | 2.7 | 5.3 | 9.0% | 1.3% |
| weak | 8200 | 54.2% | 20.6% | 19.7% | 13.9% | 36.0% | 8.2% | 1.6% | 0.1% | 27.9% | 2.5% | 4.6 | 7.3 | 15.8% | 2.9% |
| strong | 14600 | 79.8% | 46.6% | 21.7% | 11.5% | 19.4% | 0.7% | 0.1% | 0.0% | 20.6% | 0.3% | 0.4 | 5.2 | 6.6% | 0.7% |
| thin | 14600 | 46.9% | 10.7% | 21.2% | 15.0% | 33.0% | 13.8% | 5.7% | 0.6% | 34.0% | 3.8% | 10.4 | 5.3 | 11.4% | 2.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 20 to 29 | 218 | 0.0% | 0.0% | 0.0% | 0.0% | 70.6% | 21.1% | 8.3% | 0.0% | 0.0% | 0.0% | 1.8 | 7.6 | 100.0% | 0.0% |
| 30 to 39 | 675 | 31.4% | 0.0% | 15.6% | 15.9% | 29.6% | 19.3% | 16.7% | 3.0% | 30.1% | 5.8% | 24.9 | 4.5 | 10.7% | 1.9% |
| 40 to 49 | 7328 | 38.3% | 3.1% | 21.4% | 13.8% | 31.6% | 19.0% | 10.1% | 1.0% | 46.7% | 2.7% | 16.2 | 3.5 | 7.2% | 1.5% |
| 50 to 59 | 5760 | 48.9% | 12.3% | 22.1% | 14.5% | 32.6% | 16.6% | 1.4% | 0.4% | 34.6% | 5.5% | 7.5 | 5.7 | 9.5% | 2.6% |
| 60 to 69 | 10563 | 59.2% | 20.8% | 21.9% | 16.6% | 31.6% | 8.2% | 0.9% | 0.0% | 29.8% | 2.9% | 3.8 | 5.3 | 11.6% | 1.9% |
| 70 to 79 | 9839 | 62.0% | 27.3% | 19.7% | 15.0% | 36.4% | 1.1% | 0.5% | 0.0% | 16.8% | 1.5% | 1.0 | 4.8 | 14.9% | 1.4% |
| 80 to 89 | 7611 | 72.3% | 37.6% | 20.9% | 13.8% | 26.9% | 0.7% | 0.0% | 0.0% | 9.9% | 0.5% | 0.5 | 4.8 | 11.0% | 1.2% |
| 90 to 99 | 4501 | 81.7% | 45.7% | 21.6% | 14.5% | 17.7% | 0.6% | 0.0% | 0.0% | 25.0% | 0.2% | 0.2 | 7.8 | 7.8% | 1.4% |
| 100 to 109 | 2952 | 94.9% | 60.4% | 24.8% | 9.6% | 5.1% | 0.0% | 0.0% | 0.0% | 44.1% | 0.1% | 0.1 | 9.2 | 0.0% | 1.4% |
| 110 to 119 | 1796 | 96.3% | 70.7% | 23.6% | 2.0% | 3.7% | 0.0% | 0.0% | 0.0% | 53.7% | 0.1% | 0.1 | 11.5 | 0.0% | 0.7% |
| 120 to 129 | 357 | 100.0% | 86.3% | 13.4% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 74.2% | 0.0% | 0.0 | 10.3 | 0.0% | 0.3% |
| 140 to 149 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## map, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 82.8% | 48.8% | 22.4% | 11.7% | 16.0% | 1.1% | 0.1% | 0.0% | 23.8% | 0.7% | 0.6 | 5.4 | 5.4% | 0.7% |
| weak | 8200 | 71.7% | 37.8% | 20.9% | 13.1% | 25.7% | 2.4% | 0.1% | 0.0% | 23.4% | 1.0% | 1.1 | 7.5 | 10.6% | 1.3% |
| strong | 14600 | 93.5% | 67.0% | 19.5% | 7.0% | 6.2% | 0.2% | 0.0% | 0.0% | 20.2% | 0.1% | 0.1 | 5.4 | 3.3% | 0.3% |
| thin | 14600 | 66.1% | 28.2% | 22.6% | 15.3% | 25.9% | 7.3% | 0.6% | 0.0% | 25.5% | 1.7% | 2.7 | 5.1 | 6.9% | 0.9% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 186 | 0.0% | 0.0% | 0.0% | 0.0% | 78.5% | 21.5% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.6 | 100.0% | 0.0% |
| 40 to 49 | 70 | 0.0% | 0.0% | 0.0% | 0.0% | 94.3% | 5.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.2 | 100.0% | 0.0% |
| 50 to 59 | 4265 | 52.7% | 16.8% | 22.6% | 13.3% | 31.2% | 15.1% | 1.0% | 0.0% | 36.5% | 1.4% | 4.6 | 2.7 | 9.6% | 0.5% |
| 60 to 69 | 5305 | 59.3% | 21.6% | 21.5% | 16.2% | 30.6% | 9.2% | 0.9% | 0.0% | 30.7% | 2.2% | 3.8 | 4.0 | 7.7% | 1.4% |
| 70 to 79 | 7750 | 67.9% | 30.7% | 22.3% | 14.8% | 30.5% | 1.2% | 0.4% | 0.0% | 23.0% | 0.8% | 1.0 | 4.7 | 11.4% | 0.9% |
| 80 to 89 | 9822 | 76.3% | 39.9% | 21.9% | 14.5% | 22.8% | 0.9% | 0.0% | 0.0% | 14.9% | 1.3% | 0.5 | 5.8 | 9.7% | 0.8% |
| 90 to 99 | 8733 | 89.2% | 50.6% | 23.4% | 15.2% | 9.7% | 1.0% | 0.0% | 0.0% | 14.9% | 0.7% | 0.4 | 4.9 | 2.5% | 0.7% |
| 100 to 109 | 6198 | 97.0% | 62.8% | 24.4% | 9.8% | 3.0% | 0.0% | 0.0% | 0.0% | 9.6% | 0.2% | 0.2 | 5.4 | 0.0% | 0.8% |
| 110 to 119 | 4196 | 94.7% | 69.8% | 23.5% | 1.4% | 5.3% | 0.0% | 0.0% | 0.0% | 30.8% | 0.0% | 0.1 | 9.1 | 0.0% | 0.6% |
| 120 to 129 | 3834 | 98.4% | 82.9% | 14.5% | 1.0% | 1.6% | 0.0% | 0.0% | 0.0% | 39.6% | 0.0% | 0.1 | 9.3 | 0.0% | 0.3% |
| 130 to 139 | 998 | 94.9% | 89.4% | 4.7% | 0.8% | 5.1% | 0.0% | 0.0% | 0.0% | 80.4% | 0.0% | 0.0 | 11.5 | 0.0% | 0.6% |
| 140 to 149 | 243 | 100.0% | 99.6% | 0.4% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 51.4% | 0.0% | 0.0 | 11.2 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## map, kit best, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 90.5% | 59.7% | 21.3% | 9.5% | 8.9% | 0.6% | 0.0% | 0.0% | 19.7% | 0.3% | 0.3 | 5.4 | 2.8% | 0.4% |
| weak | 8200 | 81.9% | 48.6% | 21.4% | 11.9% | 17.3% | 0.7% | 0.1% | 0.0% | 20.6% | 0.5% | 0.4 | 7.7 | 6.5% | 0.9% |
| strong | 14600 | 96.6% | 77.7% | 15.5% | 3.3% | 3.4% | 0.0% | 0.0% | 0.0% | 20.1% | 0.0% | 0.0 | 5.4 | 1.6% | 0.2% |
| thin | 14600 | 77.0% | 39.0% | 23.1% | 14.9% | 20.0% | 2.7% | 0.4% | 0.0% | 21.1% | 0.8% | 1.1 | 5.2 | 3.8% | 0.5% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 142 | 0.0% | 0.0% | 0.0% | 0.0% | 87.3% | 12.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.4 | 100.0% | 0.0% |
| 50 to 59 | 68 | 0.0% | 0.0% | 0.0% | 0.0% | 100.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.0 | 100.0% | 0.0% |
| 60 to 69 | 4103 | 62.8% | 26.4% | 23.2% | 13.2% | 30.3% | 5.9% | 0.9% | 0.0% | 30.9% | 0.7% | 2.1 | 2.4 | 7.5% | 0.1% |
| 70 to 79 | 5251 | 69.5% | 30.9% | 23.2% | 15.5% | 28.2% | 1.9% | 0.4% | 0.0% | 23.8% | 0.9% | 1.1 | 3.8 | 5.7% | 0.6% |
| 80 to 89 | 7440 | 78.7% | 40.6% | 22.8% | 15.3% | 20.2% | 1.1% | 0.0% | 0.0% | 17.6% | 0.4% | 0.4 | 4.7 | 8.2% | 0.8% |
| 90 to 99 | 9690 | 90.2% | 52.5% | 22.3% | 15.4% | 8.8% | 1.0% | 0.0% | 0.0% | 11.4% | 0.6% | 0.4 | 5.9 | 3.2% | 0.5% |
| 100 to 109 | 8816 | 95.5% | 61.6% | 23.9% | 10.0% | 4.5% | 0.0% | 0.0% | 0.0% | 14.0% | 0.2% | 0.1 | 5.1 | 0.0% | 0.4% |
| 110 to 119 | 6496 | 97.5% | 72.6% | 23.6% | 1.4% | 2.5% | 0.0% | 0.0% | 0.0% | 10.7% | 0.0% | 0.1 | 5.5 | 0.0% | 0.3% |
| 120 to 129 | 4485 | 95.0% | 80.2% | 14.1% | 0.6% | 5.0% | 0.0% | 0.0% | 0.0% | 28.4% | 0.0% | 0.0 | 9.0 | 0.0% | 0.2% |
| 130 to 139 | 3724 | 99.2% | 93.4% | 4.7% | 1.0% | 0.8% | 0.0% | 0.0% | 0.0% | 38.7% | 0.0% | 0.0 | 9.5 | 0.0% | 0.2% |
| 140 to 149 | 1106 | 94.6% | 93.8% | 0.8% | 0.0% | 5.4% | 0.0% | 0.0% | 0.0% | 79.3% | 0.0% | 0.0 | 11.5 | 0.0% | 0.4% |
| 150 to 159 | 279 | 100.0% | 99.3% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 51.3% | 0.0% | 0.0 | 11.1 | 0.0% | 0.4% |
| 170 to 179 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## map, kit best, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 73.4% | 37.9% | 21.4% | 14.1% | 23.0% | 3.1% | 0.5% | 0.0% | 27.2% | 1.5% | 1.6 | 5.3 | 8.9% | 1.2% |
| weak | 8200 | 60.6% | 26.6% | 20.7% | 13.4% | 33.1% | 5.7% | 0.4% | 0.1% | 26.0% | 1.4% | 2.6 | 7.2 | 15.7% | 2.4% |
| strong | 14600 | 86.3% | 55.0% | 21.7% | 9.7% | 13.3% | 0.4% | 0.0% | 0.0% | 20.1% | 0.2% | 0.2 | 5.2 | 6.5% | 0.6% |
| thin | 14600 | 54.9% | 17.3% | 21.9% | 15.8% | 30.2% | 11.9% | 2.6% | 0.4% | 29.2% | 2.9% | 6.3 | 5.1 | 11.2% | 1.6% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 20 to 29 | 218 | 0.0% | 0.0% | 0.0% | 0.0% | 70.6% | 21.1% | 8.3% | 0.0% | 0.0% | 0.0% | 1.8 | 7.6 | 100.0% | 0.0% |
| 30 to 39 | 72 | 0.0% | 0.0% | 0.0% | 0.0% | 83.3% | 16.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.5 | 100.0% | 0.0% |
| 40 to 49 | 4379 | 42.9% | 7.1% | 22.0% | 13.9% | 30.2% | 20.2% | 5.8% | 0.9% | 40.4% | 2.0% | 10.9 | 3.0 | 12.0% | 0.8% |
| 50 to 59 | 5346 | 48.3% | 12.0% | 21.0% | 15.2% | 32.4% | 17.0% | 1.8% | 0.5% | 36.1% | 3.6% | 7.7 | 4.1 | 10.2% | 1.8% |
| 60 to 69 | 8051 | 57.6% | 20.8% | 21.5% | 15.4% | 34.1% | 7.3% | 1.0% | 0.0% | 28.7% | 2.1% | 3.6 | 4.8 | 15.1% | 1.5% |
| 70 to 79 | 9674 | 65.3% | 28.8% | 21.4% | 15.1% | 32.8% | 1.5% | 0.4% | 0.0% | 18.5% | 2.2% | 1.4 | 5.7 | 14.7% | 1.5% |
| 80 to 89 | 9018 | 75.0% | 38.0% | 22.2% | 14.8% | 24.1% | 1.0% | 0.0% | 0.0% | 15.0% | 1.0% | 0.5 | 4.5 | 9.4% | 1.2% |
| 90 to 99 | 6256 | 87.6% | 50.3% | 22.5% | 14.8% | 11.7% | 0.8% | 0.0% | 0.0% | 10.0% | 0.4% | 0.5 | 5.2 | 5.2% | 1.2% |
| 100 to 109 | 3982 | 94.5% | 60.5% | 23.4% | 10.6% | 5.5% | 0.0% | 0.0% | 0.0% | 32.3% | 0.2% | 0.2 | 9.1 | 0.0% | 1.7% |
| 110 to 119 | 3508 | 97.8% | 72.3% | 23.9% | 1.6% | 2.2% | 0.0% | 0.0% | 0.0% | 39.7% | 0.0% | 0.0 | 9.2 | 0.0% | 0.7% |
| 120 to 129 | 901 | 95.1% | 81.9% | 12.4% | 0.8% | 4.9% | 0.0% | 0.0% | 0.0% | 80.7% | 0.1% | 0.2 | 11.5 | 0.0% | 1.1% |
| 130 to 139 | 195 | 100.0% | 94.9% | 4.6% | 0.5% | 0.0% | 0.0% | 0.0% | 0.0% | 52.3% | 0.0% | 0.0 | 11.3 | 0.0% | 0.0% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## map, kit full, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 85.5% | 54.4% | 20.7% | 10.4% | 13.4% | 0.9% | 0.1% | 0.0% | 23.1% | 0.6% | 0.5 | 5.4 | 5.0% | 0.6% |
| weak | 8200 | 79.4% | 47.1% | 20.8% | 11.5% | 18.8% | 1.7% | 0.1% | 0.0% | 22.0% | 0.8% | 0.8 | 7.5 | 9.9% | 1.1% |
| strong | 14600 | 94.7% | 71.6% | 16.7% | 6.4% | 5.1% | 0.2% | 0.0% | 0.0% | 20.2% | 0.1% | 0.1 | 5.4 | 3.0% | 0.3% |
| thin | 14600 | 70.1% | 33.4% | 22.4% | 14.2% | 23.0% | 6.3% | 0.5% | 0.0% | 24.1% | 1.4% | 2.2 | 5.1 | 6.3% | 0.8% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 186 | 0.0% | 0.0% | 0.0% | 0.0% | 78.5% | 21.5% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.6 | 100.0% | 0.0% |
| 40 to 49 | 70 | 0.0% | 0.0% | 0.0% | 0.0% | 94.3% | 5.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.2 | 100.0% | 0.0% |
| 50 to 59 | 3959 | 54.8% | 17.7% | 23.5% | 13.7% | 28.8% | 15.3% | 1.1% | 0.0% | 37.1% | 1.3% | 4.8 | 2.3 | 6.0% | 0.4% |
| 60 to 69 | 4523 | 58.6% | 22.0% | 21.4% | 15.2% | 32.9% | 7.6% | 0.9% | 0.0% | 31.4% | 2.1% | 3.1 | 3.6 | 10.5% | 1.2% |
| 70 to 79 | 5973 | 67.7% | 30.8% | 22.4% | 14.5% | 30.9% | 1.2% | 0.2% | 0.0% | 25.4% | 0.8% | 0.7 | 3.7 | 11.8% | 0.6% |
| 80 to 89 | 6806 | 70.2% | 37.7% | 19.3% | 13.2% | 28.8% | 1.0% | 0.0% | 0.0% | 17.1% | 1.5% | 0.6 | 5.2 | 15.4% | 1.1% |
| 90 to 99 | 9827 | 92.8% | 53.2% | 23.9% | 15.7% | 6.2% | 1.0% | 0.0% | 0.0% | 8.4% | 0.6% | 0.4 | 5.0 | 1.9% | 0.5% |
| 100 to 109 | 7322 | 98.0% | 62.3% | 24.9% | 10.8% | 2.0% | 0.0% | 0.0% | 0.0% | 8.0% | 0.2% | 0.2 | 5.2 | 0.0% | 0.5% |
| 110 to 119 | 4471 | 97.8% | 72.3% | 23.7% | 1.8% | 2.2% | 0.0% | 0.0% | 0.0% | 17.4% | 0.1% | 0.1 | 7.8 | 0.0% | 0.4% |
| 120 to 129 | 3073 | 98.5% | 82.9% | 14.7% | 0.8% | 1.5% | 0.0% | 0.0% | 0.0% | 24.7% | 0.0% | 0.2 | 8.8 | 0.0% | 1.0% |
| 130 to 139 | 4155 | 98.5% | 92.7% | 4.8% | 1.0% | 1.5% | 0.0% | 0.0% | 0.0% | 49.6% | 0.0% | 0.0 | 10.3 | 0.0% | 0.2% |
| 140 to 149 | 944 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 95.0% | 0.0% | 0.0 | 12.3 | 0.0% | 0.4% |
| 150 to 159 | 166 | 100.0% | 98.8% | 1.2% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 28.9% | 0.0% | 0.0 | 10.3 | 0.0% | 1.2% |
| 160 to 169 | 525 | 100.0% | 99.2% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 23.8% | 0.0% | 0.0 | 3.9 | 0.0% | 0.0% |

## map, kit full, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 92.3% | 65.2% | 18.8% | 8.3% | 7.1% | 0.5% | 0.0% | 0.0% | 19.4% | 0.3% | 0.2 | 5.4 | 2.7% | 0.4% |
| weak | 8200 | 87.6% | 58.7% | 20.2% | 8.6% | 12.1% | 0.3% | 0.0% | 0.0% | 19.0% | 0.3% | 0.3 | 7.7 | 6.1% | 0.7% |
| strong | 14600 | 97.4% | 81.1% | 13.8% | 2.4% | 2.6% | 0.0% | 0.0% | 0.0% | 20.2% | 0.0% | 0.0 | 5.4 | 1.5% | 0.1% |
| thin | 14600 | 80.4% | 44.3% | 23.6% | 12.5% | 17.1% | 2.2% | 0.3% | 0.0% | 20.0% | 0.6% | 0.9 | 5.2 | 3.1% | 0.4% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 142 | 0.0% | 0.0% | 0.0% | 0.0% | 87.3% | 12.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.4 | 100.0% | 0.0% |
| 50 to 59 | 68 | 0.0% | 0.0% | 0.0% | 0.0% | 100.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.0 | 100.0% | 0.0% |
| 60 to 69 | 3853 | 64.9% | 27.3% | 24.2% | 13.4% | 28.1% | 6.1% | 1.0% | 0.0% | 31.2% | 0.7% | 2.2 | 2.2 | 4.6% | 0.1% |
| 70 to 79 | 4441 | 69.2% | 31.5% | 22.9% | 14.7% | 29.4% | 1.2% | 0.2% | 0.0% | 24.8% | 0.8% | 0.6 | 3.5 | 7.9% | 0.5% |
| 80 to 89 | 5776 | 78.6% | 40.8% | 22.8% | 15.0% | 20.4% | 1.0% | 0.0% | 0.0% | 19.4% | 0.4% | 0.4 | 3.7 | 8.4% | 0.6% |
| 90 to 99 | 6204 | 88.0% | 51.0% | 22.2% | 14.9% | 10.9% | 1.0% | 0.0% | 0.0% | 13.3% | 0.7% | 0.5 | 5.3 | 5.3% | 0.6% |
| 100 to 109 | 10061 | 98.2% | 64.0% | 24.7% | 9.5% | 1.8% | 0.0% | 0.0% | 0.0% | 5.8% | 0.2% | 0.2 | 5.1 | 0.0% | 0.4% |
| 110 to 119 | 7368 | 98.2% | 72.2% | 24.5% | 1.6% | 1.8% | 0.0% | 0.0% | 0.0% | 7.5% | 0.1% | 0.1 | 5.1 | 0.0% | 0.3% |
| 120 to 129 | 4875 | 98.6% | 82.4% | 15.4% | 0.8% | 1.4% | 0.0% | 0.0% | 0.0% | 17.5% | 0.0% | 0.0 | 7.9 | 0.0% | 0.2% |
| 130 to 139 | 3343 | 99.2% | 94.3% | 4.1% | 0.9% | 0.8% | 0.0% | 0.0% | 0.0% | 26.8% | 0.0% | 0.1 | 9.0 | 0.0% | 0.4% |
| 140 to 149 | 4430 | 98.6% | 97.5% | 1.0% | 0.0% | 1.4% | 0.0% | 0.0% | 0.0% | 51.6% | 0.0% | 0.0 | 10.5 | 0.0% | 0.2% |
| 150 to 159 | 709 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 92.9% | 0.0% | 0.0 | 12.0 | 0.0% | 0.3% |
| 160 to 169 | 187 | 100.0% | 97.9% | 2.1% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 27.3% | 0.0% | 0.0 | 10.1 | 0.0% | 0.5% |
| 170 to 179 | 543 | 100.0% | 99.3% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 26.3% | 0.0% | 0.0 | 4.2 | 0.0% | 0.2% |

## map, kit full, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 76.8% | 43.1% | 21.4% | 12.3% | 20.0% | 2.8% | 0.4% | 0.0% | 26.5% | 1.4% | 1.4 | 5.3 | 8.4% | 1.0% |
| weak | 8200 | 68.9% | 35.5% | 21.1% | 12.4% | 27.3% | 3.6% | 0.3% | 0.0% | 25.0% | 1.1% | 1.6 | 7.3 | 14.4% | 1.9% |
| strong | 14600 | 88.1% | 60.3% | 19.4% | 8.5% | 11.5% | 0.4% | 0.0% | 0.0% | 20.2% | 0.2% | 0.2 | 5.3 | 6.0% | 0.5% |
| thin | 14600 | 58.8% | 22.2% | 21.9% | 14.7% | 28.3% | 10.3% | 2.2% | 0.3% | 27.4% | 2.4% | 5.3 | 5.0 | 10.5% | 1.2% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 20 to 29 | 218 | 0.0% | 0.0% | 0.0% | 0.0% | 70.6% | 21.1% | 8.3% | 0.0% | 0.0% | 0.0% | 1.8 | 7.6 | 100.0% | 0.0% |
| 30 to 39 | 72 | 0.0% | 0.0% | 0.0% | 0.0% | 83.3% | 16.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.5 | 100.0% | 0.0% |
| 40 to 49 | 4016 | 45.3% | 7.6% | 23.0% | 14.7% | 28.2% | 19.7% | 5.9% | 0.9% | 40.6% | 1.6% | 11.2 | 2.6 | 7.5% | 0.7% |
| 50 to 59 | 4590 | 47.3% | 12.7% | 20.4% | 14.2% | 35.0% | 16.1% | 1.2% | 0.3% | 37.0% | 3.3% | 6.4 | 3.7 | 13.8% | 1.5% |
| 60 to 69 | 6149 | 57.0% | 21.1% | 21.0% | 14.9% | 35.3% | 6.9% | 0.9% | 0.0% | 32.2% | 2.1% | 3.2 | 3.8 | 15.7% | 1.0% |
| 70 to 79 | 7182 | 58.0% | 26.5% | 18.9% | 12.6% | 40.2% | 1.3% | 0.6% | 0.0% | 20.5% | 2.5% | 1.4 | 5.1 | 21.6% | 1.5% |
| 80 to 89 | 9937 | 78.6% | 40.4% | 23.5% | 14.7% | 20.4% | 1.0% | 0.0% | 0.0% | 10.3% | 1.0% | 0.5 | 4.7 | 8.1% | 1.0% |
| 90 to 99 | 7385 | 89.6% | 50.4% | 23.6% | 15.5% | 9.5% | 0.9% | 0.0% | 0.0% | 8.4% | 0.4% | 0.5 | 5.1 | 3.5% | 1.0% |
| 100 to 109 | 3927 | 97.4% | 62.7% | 24.1% | 10.6% | 2.6% | 0.0% | 0.0% | 0.0% | 19.5% | 0.4% | 0.3 | 7.9 | 0.0% | 1.6% |
| 110 to 119 | 3244 | 98.2% | 73.3% | 23.0% | 1.8% | 1.8% | 0.0% | 0.0% | 0.0% | 25.6% | 0.2% | 0.3 | 8.7 | 0.0% | 1.5% |
| 120 to 129 | 3786 | 98.3% | 82.7% | 14.6% | 1.0% | 1.7% | 0.0% | 0.0% | 0.0% | 50.1% | 0.0% | 0.0 | 10.3 | 0.0% | 0.3% |
| 130 to 139 | 840 | 100.0% | 94.4% | 4.8% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 93.3% | 0.1% | 0.1 | 12.2 | 0.0% | 0.4% |
| 140 to 149 | 152 | 100.0% | 98.7% | 1.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 38.8% | 0.0% | 0.0 | 10.8 | 0.0% | 1.3% |
| 150 to 159 | 502 | 100.0% | 99.2% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 20.3% | 0.0% | 0.0 | 3.4 | 0.0% | 0.0% |

