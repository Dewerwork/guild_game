# Balance report: today, map, nav

Written by `tools/balance.gd` with `godot --headless -s tools/balance.gd --path . -- --rules today,map,nav --runs 25 --kit best --cohesion 0 --seed 1`.

Roster: 18 adventurers (the starting six and the twelve cast, from their sheets) at their true rank. No relations; chemistry and talents from the sheets only. Quests: 73 (the board's and the tutorial week's). 25 runs for each party, each with its own roll.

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
| map | fair | 83.3% (+0.1) | 0.3 (-0.2) | 23.8% (-15.3) | 1.0% (-3.6) | 5.4 (+1.0) |
| map | weak | 71.6% (+4.1) | 0.9 (-1.7) | 23.8% (-27.5) | 0.7% (-11.8) | 7.4 (+1.6) |
| map | strong | 93.4% (+1.7) | 0.1 (+0.1) | 20.1% (-10.7) | 0.2% (-2.5) | 5.4 (+1.2) |
| map | thin | 67.0% (-1.2) | 1.8 (-0.9) | 25.8% (-25.3) | 1.7% (-13.3) | 5.1 (+0.6) |
| nav | fair | 84.7% (+1.4) | 0.3 (-0.2) | 24.4% (-14.7) | 1.2% (-3.3) | 5.5 (+1.1) |
| nav | weak | 74.4% (+6.9) | 0.5 (-2.0) | 24.7% (-26.6) | 0.4% (-12.1) | 7.7 (+1.8) |
| nav | strong | 95.1% (+3.3) | 0.1 (+0.1) | 20.9% (-9.9) | 0.2% (-2.5) | 5.5 (+1.3) |
| nav | thin | 69.6% (+1.5) | 1.6 (-1.2) | 25.3% (-25.9) | 1.8% (-13.2) | 5.2 (+0.7) |

## Where it went wrong

Share of dispatches that never reached the work, reached it and failed, or lost their loot on the way home (worse than a Retreat there).

| Rule set | Kind | Turned back on the road | Failed at the work | Loot lost on the way home |
| --- | --- | --- | --- | --- |
| map | fair | 5.0% | 10.9% | 1.6% |
| map | weak | 11.0% | 16.2% | 2.5% |
| map | strong | 3.2% | 2.8% | 1.0% |
| map | thin | 6.8% | 25.3% | 2.0% |
| nav | fair | 3.6% | 11.3% | 1.4% |
| nav | weak | 7.0% | 17.4% | 2.0% |
| nav | strong | 1.7% | 2.8% | 0.7% |
| nav | thin | 3.7% | 26.0% | 1.7% |

### Targets: map

The brief's targets (section 6.4, B31): a rule set passes when it meets every one.

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair party, completed | 83.2 | 83.3 | within 5 points of today | yes |
| Fair party, deaths per 100 dispatches | 0.5 | 0.3 | no more than today plus 0.5 | yes |
| Strong party, completed | 91.7 | 93.4 | at least today's | yes |
| Weak party, deaths per 100 dispatches | 2.5 | 0.9 | no more than 1.5 times today | yes |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | n/a | 0.8 | 8% or less | yes |

### Targets: nav

The brief's targets (section 6.4, B31): a rule set passes when it meets every one.

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair party, completed | 83.2 | 84.7 | within 5 points of today | yes |
| Fair party, deaths per 100 dispatches | 0.5 | 0.3 | no more than today plus 0.5 | yes |
| Strong party, completed | 91.7 | 95.1 | at least today's | yes |
| Weak party, deaths per 100 dispatches | 2.5 | 0.5 | no more than 1.5 times today | yes |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | n/a | 4.8 | 8% or less | yes |

## Hidden hazards: map

Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit best, chemistry 0.

| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 1825 | 0.50 | 74.0% | 1.9% | 3.2% | 65.5% | 0.0% |
| weak | 1025 | 0.74 | 78.7% | 2.4% | 5.3% | 74.1% | 0.0% |
| strong | 1825 | 0.51 | 85.9% | 2.2% | 2.2% | 62.5% | 0.0% |
| thin | 1825 | 0.50 | 67.4% | 2.6% | 3.0% | 89.1% | 0.0% |

## Hidden hazards: nav

Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit best, chemistry 0.

| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 1825 | 0.52 | 73.2% | 2.3% | 3.5% | 67.2% | 0.0% |
| weak | 1025 | 0.78 | 78.6% | 3.2% | 6.3% | 69.2% | 0.0% |
| strong | 1825 | 0.53 | 85.6% | 3.1% | 3.1% | 62.5% | 0.0% |
| thin | 1825 | 0.54 | 67.4% | 3.2% | 3.7% | 83.8% | 0.0% |

## Trouble on the way home: map

Of the roads home walked: the share something followed home, and the mean chance it would (RET-2). Kit best, chemistry 0.

| Kind | Dispatches | Roads home walked | Followed home | Mean chance |
| --- | --- | --- | --- | --- |
| fair | 1825 | 882 | 59.3% | 56.8 |
| weak | 1025 | 637 | 65.3% | 63.7 |
| strong | 1825 | 916 | 57.6% | 54.8 |
| thin | 1825 | 848 | 62.9% | 60.6 |

By the job's true rank, and whether the party carried what it went for or notable loot. From the job, the road and the loot share out what followed.

| True rank | Carrying | Roads home walked | Followed home | Mean chance | From the job | From the road | From the loot |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F | yes | 368 | 51.4% | 50.5 | 48.1% | 13.2% | 38.6% |
| F | no | 263 | 38.4% | 35.8 | 94.1% | 5.9% | 0.0% |
| E | yes | 354 | 69.5% | 67.7 | 67.5% | 19.9% | 12.6% |
| E | no | 123 | 65.0% | 65.4 | 86.2% | 13.8% | 0.0% |
| D | yes | 1264 | 64.8% | 62.9 | 71.9% | 0.0% | 28.1% |
| D | no | 79 | 68.4% | 64.6 | 100.0% | 0.0% | 0.0% |
| C | yes | 826 | 61.5% | 57.3 | 75.4% | 0.0% | 24.6% |
| C | no | 6 | 50.0% | 55.0 | 100.0% | 0.0% | 0.0% |

## Trouble on the way home: nav

Of the roads home walked: the share something followed home, and the mean chance it would (RET-2). Kit best, chemistry 0.

| Kind | Dispatches | Roads home walked | Followed home | Mean chance |
| --- | --- | --- | --- | --- |
| fair | 1825 | 908 | 59.9% | 58.0 |
| weak | 1025 | 678 | 65.5% | 64.3 |
| strong | 1825 | 944 | 58.2% | 55.5 |
| thin | 1825 | 905 | 64.1% | 62.2 |

By the job's true rank, and whether the party carried what it went for or notable loot. From the job, the road and the loot share out what followed.

| True rank | Carrying | Roads home walked | Followed home | Mean chance | From the job | From the road | From the loot |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F | yes | 360 | 52.2% | 52.6 | 30.9% | 48.9% | 20.2% |
| F | no | 252 | 40.9% | 38.3 | 43.7% | 56.3% | 0.0% |
| E | yes | 391 | 69.6% | 66.9 | 48.2% | 35.7% | 16.2% |
| E | no | 130 | 63.1% | 66.3 | 72.0% | 28.0% | 0.0% |
| D | yes | 1326 | 65.2% | 63.6 | 65.9% | 7.3% | 26.8% |
| D | no | 85 | 69.4% | 65.3 | 93.2% | 6.8% | 0.0% |
| C | yes | 886 | 61.5% | 57.9 | 76.1% | 0.0% | 23.9% |
| C | no | 5 | 60.0% | 53.0 | 100.0% | 0.0% | 0.0% |

## Field skills: map

The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit best and chemistry 0.

| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Survival expert and a helper, on roads that ask for Wilderness | fair | 17 | 0 for all | 425 | 62.8% | 23.8% | 7.8% | 81.8% | 70.0% | 39.8% | 1.9 | 10.1 |
|  |  |  | 3 and 1 | 425 | 79.5% | 9.2% | 9.4% | 87.5% | 69.1% | 34.1% | 0.5 | 11.0 |
| Someone at Athletics -2, on any road | fair | 39 | 0 for all | 975 | 81.2% | 9.4% | 5.9% | 65.5% | 59.4% | 27.5% | 0.2 | 11.3 |
|  |  |  | -2 | 975 | 80.8% | 9.5% | 5.9% | 65.5% | 59.5% | 27.5% | 0.2 | 12.9 |
| A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it | thin | 8 | 0 for all | 200 | 78.5% | 1.5% | 1.5% | 66.7% | 68.1% | 12.0% | 0.0 | 3.4 |
|  |  |  | 3 | 200 | 83.5% | 1.5% | 3.0% | 66.7% | 72.3% | 10.0% | 0.0 | 3.3 |
| Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing | fair | 4 | 0 for all | 100 | 69.0% | 6.0% | 0.0% | 0.0% | 62.3% | 14.0% | 0.0 | 5.4 |
|  |  |  | perception 2, lore 3 | 100 | 73.0% | 6.0% | 1.0% | 100.0% | 59.4% | 13.0% | 0.0 | 5.4 |
| A cautious party, one member at Perception 3, on quests with a hazard nobody covers | fair | 11 | 0 for all | 275 | 64.4% | 12.7% | 0.0% | 0.0% | 66.1% | 17.8% | 0.4 | 7.2 |
|  |  |  | 3 | 275 | 54.9% | 13.8% | 21.5% | 74.6% | 69.9% | 17.8% | 0.4 | 7.1 |
| The same party, lent a silvered blade, on quests with an Undead hazard nobody covers | fair | 4 | perception 3, no kit | 100 | 29.0% | 6.0% | 53.0% | 94.3% | 71.0% | 14.0% | 2.0 | 5.3 |
|  |  |  | perception 3, silvered blade | 100 | 69.0% | 6.0% | 3.0% | 100.0% | 65.2% | 13.0% | 0.0 | 5.4 |
| A Stealth expert and a helper, on any road | fair | 39 | 0 for all | 975 | 81.4% | 9.4% | 5.9% | 65.5% | 63.0% | 27.5% | 0.2 | 8.7 |
|  |  |  | 3 and 1 | 975 | 81.4% | 9.4% | 5.4% | 69.8% | 49.2% | 27.5% | 0.1 | 8.7 |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 73 | 0 for all, no kit | 1825 | 76.0% | 5.0% | 6.0% | 68.8% | 61.1% | 37.5% | 0.8 | 5.5 |
|  |  |  | medicine 2, healing draught, healing draught | 1825 | 76.9% | 5.0% | 5.9% | 83.3% | 60.8% | 10.1% | 0.7 | 5.3 |
| The same, in a weak party | weak | 41 | 0 for all, no kit | 1025 | 62.4% | 11.0% | 6.2% | 67.2% | 66.9% | 44.2% | 2.6 | 7.6 |
|  |  |  | medicine 2, healing draught, healing draught | 1025 | 63.3% | 11.0% | 6.5% | 79.1% | 66.4% | 10.5% | 2.2 | 7.3 |

## Field skills: nav

The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit best and chemistry 0.

| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Survival expert and a helper, on roads that ask for Wilderness | fair | 17 | 0 for all | 425 | 70.4% | 15.1% | 9.4% | 80.0% | 70.0% | 40.5% | 1.2 | 10.9 |
|  |  |  | 3 and 1 | 425 | 83.5% | 5.6% | 10.4% | 84.1% | 69.2% | 35.8% | 0.5 | 11.0 |
| Someone at Athletics -2, on any road | fair | 39 | 0 for all | 975 | 78.9% | 11.2% | 5.9% | 65.5% | 59.7% | 28.8% | 0.4 | 10.9 |
|  |  |  | -2 | 975 | 75.5% | 14.8% | 5.5% | 63.0% | 59.4% | 28.8% | 0.5 | 11.9 |
| A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it | thin | 8 | 0 for all | 200 | 79.0% | 0.0% | 1.5% | 66.7% | 68.0% | 12.5% | 0.0 | 3.5 |
|  |  |  | 3 | 200 | 84.0% | 0.0% | 3.0% | 66.7% | 72.0% | 10.5% | 0.0 | 3.4 |
| Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing | fair | 4 | 0 for all | 100 | 73.0% | 3.0% | 0.0% | 0.0% | 62.5% | 14.0% | 0.0 | 5.7 |
|  |  |  | perception 2, lore 3 | 100 | 77.0% | 3.0% | 2.0% | 100.0% | 59.7% | 13.0% | 0.0 | 5.8 |
| A cautious party, one member at Perception 3, on quests with a hazard nobody covers | fair | 11 | 0 for all | 275 | 70.9% | 6.5% | 0.0% | 0.0% | 66.0% | 20.0% | 0.4 | 7.8 |
|  |  |  | 3 | 275 | 58.5% | 9.1% | 22.9% | 76.2% | 69.8% | 18.9% | 0.4 | 7.5 |
| The same party, lent a silvered blade, on quests with an Undead hazard nobody covers | fair | 4 | perception 3, no kit | 100 | 32.0% | 3.0% | 54.0% | 94.4% | 70.8% | 14.0% | 2.0 | 5.6 |
|  |  |  | perception 3, silvered blade | 100 | 74.0% | 3.0% | 4.0% | 100.0% | 63.9% | 13.0% | 0.0 | 5.7 |
| A Stealth expert and a helper, on any road | fair | 39 | 0 for all | 975 | 84.0% | 6.8% | 6.7% | 67.7% | 64.0% | 28.5% | 0.3 | 9.0 |
|  |  |  | 3 and 1 | 975 | 84.0% | 6.8% | 6.3% | 70.5% | 50.7% | 28.5% | 0.2 | 9.0 |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 73 | 0 for all, no kit | 1825 | 77.6% | 3.6% | 6.3% | 69.6% | 61.7% | 37.7% | 0.7 | 5.7 |
|  |  |  | medicine 2, healing draught, healing draught | 1825 | 78.4% | 3.6% | 6.2% | 82.5% | 61.5% | 10.4% | 0.7 | 5.4 |
| The same, in a weak party | weak | 41 | 0 for all, no kit | 1025 | 65.0% | 7.0% | 7.4% | 63.2% | 67.0% | 45.6% | 2.0 | 7.8 |
|  |  |  | medicine 2, healing draught, healing draught | 1025 | 65.8% | 7.0% | 7.6% | 78.2% | 66.8% | 11.5% | 1.5 | 7.5 |

## Medicine and the kit: map

The brief's done when (11.6): the medicine checks' parties, played with nobody's Medicine and no kit, and then with the first member at Medicine 2 and the first two carrying draughts. A bad job is one whose work ends worse than a Retreat; Badly hurt counts the members who come home badly hurt, per dispatch. Items used and Field treatment are per dispatch.

| Check | Kind | Setting | Dispatches | Bad jobs | Badly hurt after a bad job | Badly hurt | Deaths per 100 | Items used | Field treatment |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 0 for all, no kit | 1825 | 2.8% | 0.21 | 0.03 | 0.8 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 1825 | 2.7% | 0.00 | 0.00 | 0.7 | 0.02 | 0.30 |
| The same, in a weak party | weak | 0 for all, no kit | 1025 | 4.7% | 0.31 | 0.04 | 2.6 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 1025 | 4.1% | 0.00 | 0.00 | 2.2 | 0.03 | 0.41 |

## Medicine and the kit: nav

The brief's done when (11.6): the medicine checks' parties, played with nobody's Medicine and no kit, and then with the first member at Medicine 2 and the first two carrying draughts. A bad job is one whose work ends worse than a Retreat; Badly hurt counts the members who come home badly hurt, per dispatch. Items used and Field treatment are per dispatch.

| Check | Kind | Setting | Dispatches | Bad jobs | Badly hurt after a bad job | Badly hurt | Deaths per 100 | Items used | Field treatment |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Medicine 2 member, and two members carrying draughts, on any job | fair | 0 for all, no kit | 1825 | 2.8% | 0.23 | 0.03 | 0.7 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 1825 | 2.7% | 0.00 | 0.00 | 0.7 | 0.02 | 0.29 |
| The same, in a weak party | weak | 0 for all, no kit | 1025 | 4.7% | 0.27 | 0.04 | 2.0 | 0.00 | 0.00 |
|  |  | medicine 2, healing draught, healing draught | 1025 | 4.1% | 0.00 | 0.00 | 1.5 | 0.04 | 0.40 |

## today, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 1825 | 83.2% | 39.1% | 25.4% | 18.7% | 15.5% | 1.3% | 0.0% | 0.0% | 39.2% | 4.5% | 0.5 | 4.4 | 0.0% | 0.0% |
| weak | 1025 | 67.5% | 23.7% | 26.6% | 17.2% | 22.1% | 10.2% | 0.1% | 0.0% | 51.3% | 12.5% | 2.5 | 5.9 | 0.0% | 0.0% |
| strong | 1825 | 91.7% | 50.9% | 25.6% | 15.2% | 8.2% | 0.1% | 0.0% | 0.0% | 30.8% | 2.7% | 0.0 | 4.2 | 0.0% | 0.0% |
| thin | 1825 | 68.1% | 24.0% | 24.6% | 19.5% | 19.8% | 11.9% | 0.2% | 0.0% | 51.1% | 15.0% | 2.7 | 4.5 | 0.0% | 0.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 25 | 60.0% | 12.0% | 36.0% | 12.0% | 8.0% | 28.0% | 4.0% | 0.0% | 52.0% | 32.0% | 12.0 | 6.8 | 0.0% | 0.0% |
| 50 to 59 | 575 | 64.7% | 19.5% | 26.1% | 19.1% | 17.6% | 17.2% | 0.5% | 0.0% | 53.9% | 22.6% | 3.3 | 5.9 | 0.0% | 0.0% |
| 60 to 69 | 2025 | 65.8% | 23.4% | 24.8% | 17.6% | 22.7% | 11.5% | 0.0% | 0.0% | 51.5% | 12.4% | 3.0 | 4.7 | 0.0% | 0.0% |
| 70 to 79 | 1225 | 80.3% | 35.3% | 26.1% | 18.9% | 18.9% | 0.7% | 0.0% | 0.0% | 42.0% | 4.8% | 0.2 | 4.0 | 0.0% | 0.0% |
| 80 to 89 | 1200 | 87.0% | 42.8% | 24.7% | 19.6% | 13.0% | 0.0% | 0.0% | 0.0% | 38.7% | 5.0% | 0.0 | 4.8 | 0.0% | 0.0% |
| 90 to 99 | 1450 | 95.2% | 54.3% | 25.9% | 14.9% | 4.8% | 0.0% | 0.0% | 0.0% | 27.0% | 1.7% | 0.0 | 4.3 | 0.0% | 0.0% |

## map, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 1825 | 83.3% | 49.4% | 22.5% | 11.3% | 15.5% | 1.2% | 0.1% | 0.0% | 23.8% | 1.0% | 0.3 | 5.4 | 5.0% | 1.6% |
| weak | 1025 | 71.6% | 37.3% | 20.7% | 13.7% | 26.4% | 1.9% | 0.1% | 0.0% | 23.8% | 0.7% | 0.9 | 7.4 | 11.0% | 2.5% |
| strong | 1825 | 93.4% | 67.2% | 18.6% | 7.6% | 6.4% | 0.2% | 0.0% | 0.0% | 20.1% | 0.2% | 0.1 | 5.4 | 3.2% | 1.0% |
| thin | 1825 | 67.0% | 28.3% | 23.3% | 15.4% | 25.7% | 6.7% | 0.6% | 0.0% | 25.8% | 1.7% | 1.8 | 5.1 | 6.8% | 2.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 26 | 0.0% | 0.0% | 0.0% | 0.0% | 84.6% | 15.4% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.5 | 100.0% | 0.0% |
| 40 to 49 | 8 | 0.0% | 0.0% | 0.0% | 0.0% | 100.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 7.0 | 100.0% | 0.0% |
| 50 to 59 | 540 | 53.0% | 16.1% | 21.1% | 15.7% | 31.7% | 14.3% | 1.1% | 0.0% | 37.8% | 1.5% | 3.3 | 2.7 | 10.6% | 0.4% |
| 60 to 69 | 654 | 59.5% | 22.6% | 19.7% | 17.1% | 31.7% | 8.1% | 0.8% | 0.0% | 31.0% | 1.7% | 2.1 | 3.8 | 8.1% | 2.0% |
| 70 to 79 | 1006 | 68.7% | 32.5% | 24.5% | 11.7% | 30.1% | 0.9% | 0.3% | 0.0% | 20.7% | 0.5% | 0.9 | 4.8 | 11.5% | 2.9% |
| 80 to 89 | 1210 | 76.3% | 39.5% | 22.4% | 14.4% | 22.6% | 1.2% | 0.0% | 0.0% | 15.9% | 1.8% | 0.2 | 5.7 | 9.2% | 1.7% |
| 90 to 99 | 1085 | 90.9% | 49.8% | 23.9% | 17.2% | 8.2% | 0.9% | 0.0% | 0.0% | 14.9% | 0.7% | 0.4 | 5.0 | 1.7% | 1.4% |
| 100 to 109 | 771 | 96.8% | 63.6% | 22.8% | 10.4% | 3.2% | 0.0% | 0.0% | 0.0% | 10.4% | 0.8% | 0.0 | 5.4 | 0.0% | 1.9% |
| 110 to 119 | 520 | 94.8% | 70.8% | 23.3% | 0.8% | 5.2% | 0.0% | 0.0% | 0.0% | 31.2% | 0.0% | 0.0 | 9.1 | 0.0% | 1.5% |
| 120 to 129 | 477 | 98.3% | 83.9% | 13.0% | 1.5% | 1.7% | 0.0% | 0.0% | 0.0% | 39.8% | 0.0% | 0.0 | 9.3 | 0.0% | 1.0% |
| 130 to 139 | 125 | 96.0% | 90.4% | 5.6% | 0.0% | 4.0% | 0.0% | 0.0% | 0.0% | 80.8% | 0.0% | 0.0 | 11.5 | 0.0% | 2.4% |
| 140 to 149 | 28 | 100.0% | 100.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 53.6% | 0.0% | 0.0 | 11.3 | 0.0% | 0.0% |
| 160 to 169 | 50 | 100.0% | 94.0% | 6.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## nav, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 1825 | 84.7% | 50.6% | 22.7% | 11.3% | 14.2% | 1.0% | 0.1% | 0.0% | 24.4% | 1.2% | 0.3 | 5.5 | 3.6% | 1.4% |
| weak | 1025 | 74.4% | 38.8% | 21.5% | 14.1% | 23.9% | 1.6% | 0.1% | 0.0% | 24.7% | 0.4% | 0.5 | 7.7 | 7.0% | 2.0% |
| strong | 1825 | 95.1% | 68.5% | 19.0% | 7.6% | 4.7% | 0.2% | 0.0% | 0.0% | 20.9% | 0.2% | 0.1 | 5.5 | 1.7% | 0.7% |
| thin | 1825 | 69.6% | 30.0% | 24.0% | 15.6% | 23.2% | 6.6% | 0.5% | 0.0% | 25.3% | 1.8% | 1.6 | 5.2 | 3.7% | 1.7% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 11 | 0.0% | 0.0% | 0.0% | 0.0% | 100.0% | 0.0% | 0.0% | 0.0% | 54.5% | 0.0% | 0.0 | 6.1 | 100.0% | 0.0% |
| 50 to 59 | 509 | 56.2% | 17.5% | 22.2% | 16.5% | 27.9% | 14.7% | 1.2% | 0.0% | 38.3% | 1.8% | 3.5 | 2.5 | 4.7% | 1.2% |
| 60 to 69 | 654 | 61.0% | 23.1% | 20.8% | 17.1% | 30.4% | 8.0% | 0.6% | 0.0% | 29.2% | 1.7% | 1.8 | 4.1 | 6.4% | 1.4% |
| 70 to 79 | 935 | 72.5% | 33.6% | 25.9% | 13.0% | 26.3% | 1.0% | 0.2% | 0.0% | 22.2% | 1.0% | 0.4 | 4.8 | 5.8% | 2.4% |
| 80 to 89 | 1232 | 78.0% | 41.9% | 22.6% | 13.5% | 20.8% | 1.2% | 0.0% | 0.0% | 14.8% | 1.5% | 0.2 | 5.9 | 6.9% | 1.4% |
| 90 to 99 | 1114 | 90.4% | 49.3% | 24.1% | 17.1% | 8.9% | 0.7% | 0.0% | 0.0% | 15.6% | 0.8% | 0.4 | 5.1 | 1.9% | 1.2% |
| 100 to 109 | 798 | 97.7% | 63.3% | 23.4% | 11.0% | 2.3% | 0.0% | 0.0% | 0.0% | 10.7% | 0.6% | 0.0 | 5.5 | 0.0% | 1.3% |
| 110 to 119 | 530 | 93.8% | 71.1% | 21.7% | 0.9% | 6.2% | 0.0% | 0.0% | 0.0% | 33.8% | 0.0% | 0.0 | 9.3 | 0.0% | 1.7% |
| 120 to 129 | 492 | 99.2% | 83.5% | 14.0% | 1.6% | 0.8% | 0.0% | 0.0% | 0.0% | 39.4% | 0.0% | 0.0 | 9.3 | 0.0% | 0.6% |
| 130 to 139 | 138 | 94.9% | 89.9% | 5.1% | 0.0% | 5.1% | 0.0% | 0.0% | 0.0% | 78.3% | 0.0% | 0.0 | 11.6 | 0.0% | 0.7% |
| 140 to 149 | 37 | 100.0% | 100.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 51.4% | 0.0% | 0.0 | 11.3 | 0.0% | 0.0% |
| 160 to 169 | 50 | 100.0% | 94.0% | 6.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

