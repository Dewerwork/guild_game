# Balance report: today, hazards, return

Written by `tools/balance.gd` with `godot --headless -s tools/balance.gd --path . -- --rules today,hazards,return --runs 200 --kit none,best,full --cohesion 0,20,-20 --seed 1`.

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
| hazards | fair | 81.0% (+3.8) | 1.0 (-0.3) | 31.7% (-13.9) | 1.7% (-7.3) | 3.8 (-0.7) |
| hazards | weak | 71.5% (+11.3) | 1.5 (-4.9) | 39.1% (-20.4) | 3.4% (-16.8) | 4.9 (-1.2) |
| hazards | strong | 90.3% (+1.4) | 0.2 (+0.1) | 22.4% (-14.5) | 0.5% (-3.7) | 3.6 (-0.7) |
| hazards | thin | 63.1% (+3.7) | 4.7 (-1.4) | 42.1% (-15.0) | 4.0% (-16.6) | 3.9 (-0.8) |
| return | fair | 80.9% (+3.8) | 1.0 (-0.3) | 31.8% (-13.7) | 1.7% (-7.3) | 3.8 (-0.6) |
| return | weak | 71.4% (+11.3) | 1.5 (-4.9) | 39.2% (-20.3) | 3.5% (-16.7) | 5.0 (-1.1) |
| return | strong | 90.3% (+1.4) | 0.2 (+0.1) | 22.5% (-14.4) | 0.6% (-3.6) | 3.6 (-0.7) |
| return | thin | 63.1% (+3.7) | 4.7 (-1.4) | 42.1% (-15.0) | 4.3% (-16.3) | 4.0 (-0.7) |

## Where it went wrong

Share of dispatches that never reached the work, reached it and failed, or lost their loot on the way home (worse than a Retreat there).

| Rule set | Kind | Turned back on the road | Failed at the work | Loot lost on the way home |
| --- | --- | --- | --- | --- |
| hazards | fair | 1.2% | 17.6% | 0.5% |
| hazards | weak | 3.8% | 24.1% | 0.7% |
| hazards | strong | 0.7% | 8.9% | 0.2% |
| hazards | thin | 1.9% | 34.7% | 0.6% |
| return | fair | 1.2% | 17.6% | 0.5% |
| return | weak | 3.8% | 24.1% | 0.7% |
| return | strong | 0.7% | 8.9% | 0.2% |
| return | thin | 1.9% | 34.7% | 0.6% |

### Targets: hazards

The brief's targets (section 6.4, B31): a rule set passes when it meets every one.

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair party, completed | 77.2 | 81.0 | within 5 points of today | yes |
| Fair party, deaths per 100 dispatches | 1.3 | 1.0 | no more than today plus 0.5 | yes |
| Strong party, completed | 88.9 | 90.3 | at least today's | yes |
| Weak party, deaths per 100 dispatches | 6.3 | 1.5 | no more than 1.5 times today | yes |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | n/a | 0.9 | 8% or less | yes |

### Targets: return

The brief's targets (section 6.4, B31): a rule set passes when it meets every one.

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair party, completed | 77.2 | 80.9 | within 5 points of today | yes |
| Fair party, deaths per 100 dispatches | 1.3 | 1.0 | no more than today plus 0.5 | yes |
| Strong party, completed | 88.9 | 90.3 | at least today's | yes |
| Weak party, deaths per 100 dispatches | 6.3 | 1.5 | no more than 1.5 times today | yes |
| Fair party on a 1 or 2 day road at or below its rank, turned back on the road | n/a | 0.9 | 8% or less | yes |

## Hidden hazards: hazards

Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit none, chemistry 0.

| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 0.23 | 68.0% | 3.9% | 4.3% | 81.5% | 0.0% |
| weak | 8200 | 0.36 | 78.0% | 4.4% | 5.4% | 71.5% | 0.0% |
| strong | 14600 | 0.23 | 89.3% | 4.6% | 4.5% | 84.0% | 0.0% |
| thin | 14600 | 0.23 | 65.6% | 2.8% | 3.4% | 94.6% | 0.0% |

## Hidden hazards: return

Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit none, chemistry 0.

| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |
| --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 0.52 | 75.2% | 4.5% | 5.7% | 78.1% | 0.0% |
| weak | 8200 | 0.76 | 82.6% | 5.2% | 6.5% | 70.2% | 0.0% |
| strong | 14600 | 0.51 | 88.5% | 4.9% | 5.5% | 83.7% | 0.0% |
| thin | 14600 | 0.54 | 65.5% | 6.1% | 8.3% | 73.8% | 0.0% |

## Trouble on the way home: return

Of the roads home walked: the share something followed home, and the mean chance it would (RET-2). Kit none, chemistry 0.

| Kind | Dispatches | Roads home walked | Followed home | Mean chance |
| --- | --- | --- | --- | --- |
| fair | 14600 | 9788 | 42.8% | 43.0 |
| weak | 8200 | 7270 | 45.6% | 45.3 |
| strong | 14600 | 9900 | 40.2% | 41.1 |
| thin | 14600 | 9579 | 47.2% | 46.1 |

By the job's true rank, and whether the party carried what it went for or notable loot. From the job, the road and the loot share out what followed.

| True rank | Carrying | Roads home walked | Followed home | Mean chance | From the job | From the road | From the loot |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F | yes | 3492 | 41.3% | 41.9 | 55.7% | 7.5% | 36.8% |
| F | no | 3491 | 34.5% | 35.4 | 92.4% | 7.6% | 0.0% |
| E | yes | 4704 | 44.0% | 43.8 | 58.2% | 13.7% | 28.1% |
| E | no | 3855 | 41.3% | 41.3 | 91.7% | 8.3% | 0.0% |
| D | yes | 9554 | 49.2% | 48.5 | 69.2% | 0.0% | 30.8% |
| D | no | 2700 | 51.2% | 48.6 | 100.0% | 0.0% | 0.0% |
| C | yes | 7585 | 41.2% | 42.3 | 73.8% | 0.0% | 26.2% |
| C | no | 1156 | 41.4% | 42.3 | 100.0% | 0.0% | 0.0% |

## Field skills: hazards

The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit none and chemistry 0.

| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Survival expert and a helper, on roads that ask for Wilderness | fair | 17 | 0 for all | 3400 | 74.6% | 6.8% | 7.6% | 91.1% | n/a | 36.9% | 1.2 | 5.5 |
|  |  |  | 3 and 1 | 3400 | 84.7% | 1.9% | 7.9% | 97.0% | n/a | 30.7% | 0.7 | 5.5 |
| Someone at Athletics -2, on any road | fair | 50 | 0 for all | 10000 | 81.8% | 1.8% | 6.2% | 81.5% | n/a | 29.7% | 0.9 | 5.5 |
|  |  |  | -2 | 10000 | 81.7% | 1.8% | 6.2% | 81.5% | n/a | 29.8% | 0.9 | 5.7 |
| A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it | thin | 8 | 0 for all | 1600 | 68.4% | 0.0% | 1.9% | 93.3% | n/a | 42.8% | 4.6 | 3.5 |
|  |  |  | 3 | 1600 | 70.8% | 0.0% | 8.2% | 92.4% | n/a | 34.6% | 1.6 | 3.4 |
| Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing | fair | 4 | 0 for all | 800 | 68.9% | 0.8% | 0.0% | 0.0% | n/a | 28.8% | 3.6 | 4.4 |
|  |  |  | perception 2, lore 3 | 800 | 49.9% | 0.8% | 31.6% | 94.9% | n/a | 18.5% | 2.2 | 4.0 |
| A cautious party, one member at Perception 3, on quests with a hazard nobody covers | fair | 11 | 0 for all | 2200 | 67.0% | 4.3% | 0.0% | 0.0% | n/a | 38.8% | 2.7 | 4.8 |
|  |  |  | 3 | 2200 | 29.1% | 7.3% | 58.5% | 86.4% | n/a | 23.4% | 1.2 | 4.2 |
| The same party, lent a silvered blade, on quests with an Undead hazard nobody covers | fair | 4 | perception 3, no kit | 800 | 27.6% | 0.8% | 58.5% | 95.3% | n/a | 12.8% | 1.8 | 3.6 |
|  |  |  | perception 3, silvered blade | 800 | 82.4% | 0.8% | 0.0% | 0.0% | n/a | 18.0% | 0.9 | 4.3 |

## Field skills: return

The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit none and chemistry 0.

| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A Survival expert and a helper, on roads that ask for Wilderness | fair | 17 | 0 for all | 3400 | 74.5% | 6.8% | 10.3% | 82.0% | 48.8% | 37.1% | 1.2 | 5.6 |
|  |  |  | 3 and 1 | 3400 | 84.6% | 1.9% | 10.7% | 89.0% | 47.9% | 30.9% | 0.7 | 5.6 |
| Someone at Athletics -2, on any road | fair | 50 | 0 for all | 10000 | 81.7% | 1.8% | 8.3% | 78.0% | 42.8% | 29.9% | 0.9 | 5.6 |
|  |  |  | -2 | 10000 | 81.7% | 1.8% | 8.3% | 77.9% | 42.9% | 30.0% | 0.9 | 5.8 |
| A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it | thin | 8 | 0 for all | 1600 | 68.4% | 0.0% | 3.2% | 76.9% | 44.1% | 43.1% | 4.6 | 3.6 |
|  |  |  | 3 | 1600 | 70.8% | 0.0% | 12.6% | 79.6% | 44.4% | 34.6% | 1.6 | 3.5 |
| Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing | fair | 4 | 0 for all | 800 | 68.9% | 0.8% | 0.1% | 0.0% | 53.9% | 29.4% | 3.6 | 4.5 |
|  |  |  | perception 2, lore 3 | 800 | 49.9% | 0.8% | 37.8% | 93.4% | 56.9% | 18.5% | 2.2 | 4.2 |
| A cautious party, one member at Perception 3, on quests with a hazard nobody covers | fair | 11 | 0 for all | 2200 | 66.6% | 4.3% | 0.1% | 0.0% | 49.3% | 39.7% | 2.7 | 4.9 |
|  |  |  | 3 | 2200 | 29.1% | 7.3% | 63.0% | 84.9% | 53.7% | 23.2% | 1.1 | 4.4 |
| The same party, lent a silvered blade, on quests with an Undead hazard nobody covers | fair | 4 | perception 3, no kit | 800 | 27.6% | 0.8% | 63.8% | 95.3% | 60.1% | 12.2% | 1.8 | 4.0 |
|  |  |  | perception 3, silvered blade | 800 | 82.4% | 0.8% | 5.4% | 95.3% | 50.9% | 18.2% | 0.9 | 4.4 |
| A Stealth expert and a helper, on any road | fair | 50 | 0 for all | 10000 | 82.0% | 1.8% | 8.6% | 77.7% | 49.6% | 29.3% | 0.9 | 4.9 |
|  |  |  | 3 and 1 | 10000 | 82.0% | 1.8% | 7.7% | 78.6% | 31.7% | 29.2% | 0.9 | 4.9 |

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
| hazards | none | fair | 81.0% (+0.0) | 1.0 (+0.0) | 31.7% (+0.0) | 1.7% (+0.0) | 3.8 (+0.0) |
| hazards | none | weak | 71.5% (+0.0) | 1.5 (+0.0) | 39.1% (+0.0) | 3.4% (+0.0) | 4.9 (+0.0) |
| hazards | best | fair | 87.6% (+6.6) | 0.4 (-0.6) | 25.5% (-6.2) | 1.2% (-0.5) | 3.7 (-0.1) |
| hazards | best | weak | 78.5% (+7.0) | 0.8 (-0.6) | 33.4% (-5.7) | 2.7% (-0.7) | 4.9 (-0.0) |
| hazards | full | fair | 90.2% (+9.2) | 0.4 (-0.6) | 23.9% (-7.7) | 1.0% (-0.7) | 3.7 (-0.1) |
| hazards | full | weak | 86.8% (+15.4) | 0.5 (-0.9) | 28.4% (-10.7) | 2.1% (-1.3) | 4.9 (-0.0) |
| return | none | fair | 80.9% (+0.0) | 1.0 (+0.0) | 31.8% (+0.0) | 1.7% (+0.0) | 3.8 (+0.0) |
| return | none | weak | 71.4% (+0.0) | 1.5 (+0.0) | 39.2% (+0.0) | 3.5% (+0.0) | 5.0 (+0.0) |
| return | best | fair | 87.6% (+6.7) | 0.4 (-0.6) | 25.4% (-6.3) | 1.1% (-0.6) | 3.8 (-0.1) |
| return | best | weak | 78.5% (+7.1) | 0.9 (-0.6) | 33.3% (-5.9) | 2.6% (-0.9) | 4.9 (-0.1) |
| return | full | fair | 90.2% (+9.3) | 0.4 (-0.6) | 23.8% (-8.0) | 0.9% (-0.8) | 3.7 (-0.1) |
| return | full | weak | 86.8% (+15.4) | 0.5 (-0.9) | 28.0% (-11.2) | 1.9% (-1.6) | 4.9 (-0.1) |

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
| hazards | 0 | fair | 81.0% (+0.0) | 1.0 (+0.0) | 31.7% (+0.0) | 1.7% (+0.0) | 3.8 (+0.0) |
| hazards | 0 | weak | 71.5% (+0.0) | 1.5 (+0.0) | 39.1% (+0.0) | 3.4% (+0.0) | 4.9 (+0.0) |
| hazards | 20 | fair | 87.6% (+6.6) | 0.2 (-0.8) | 23.6% (-8.1) | 0.6% (-1.1) | 3.7 (-0.1) |
| hazards | 20 | weak | 81.5% (+10.1) | 0.6 (-0.9) | 30.5% (-8.6) | 1.4% (-2.0) | 4.9 (-0.0) |
| hazards | -20 | fair | 71.0% (-9.9) | 2.5 (+1.5) | 38.5% (+6.9) | 3.2% (+1.5) | 3.8 (+0.0) |
| hazards | -20 | weak | 59.7% (-11.7) | 3.7 (+2.2) | 46.4% (+7.3) | 6.8% (+3.4) | 5.0 (+0.0) |
| return | 0 | fair | 80.9% (+0.0) | 1.0 (+0.0) | 31.8% (+0.0) | 1.7% (+0.0) | 3.8 (+0.0) |
| return | 0 | weak | 71.4% (+0.0) | 1.5 (+0.0) | 39.2% (+0.0) | 3.5% (+0.0) | 5.0 (+0.0) |
| return | 20 | fair | 87.6% (+6.6) | 0.2 (-0.8) | 23.8% (-8.0) | 0.7% (-1.0) | 3.7 (-0.1) |
| return | 20 | weak | 81.5% (+10.1) | 0.6 (-0.9) | 30.6% (-8.6) | 1.5% (-2.0) | 4.9 (-0.0) |
| return | -20 | fair | 71.0% (-10.0) | 2.5 (+1.5) | 38.6% (+6.8) | 3.3% (+1.6) | 3.9 (+0.0) |
| return | -20 | weak | 59.7% (-11.7) | 3.7 (+2.2) | 46.4% (+7.2) | 7.0% (+3.5) | 5.0 (+0.0) |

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

## hazards, kit none, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 81.0% | 43.8% | 23.2% | 14.0% | 16.8% | 1.9% | 0.4% | 0.0% | 31.7% | 1.7% | 1.0 | 3.8 | 1.2% | 0.5% |
| weak | 8200 | 71.5% | 34.3% | 22.8% | 14.4% | 24.9% | 3.3% | 0.3% | 0.0% | 39.1% | 3.4% | 1.5 | 4.9 | 3.8% | 0.7% |
| strong | 14600 | 90.3% | 59.7% | 21.6% | 9.0% | 9.3% | 0.4% | 0.0% | 0.0% | 22.4% | 0.5% | 0.2 | 3.6 | 0.7% | 0.2% |
| thin | 14600 | 63.1% | 22.7% | 23.8% | 16.6% | 24.7% | 10.5% | 1.4% | 0.3% | 42.1% | 4.0% | 4.7 | 3.9 | 1.9% | 0.6% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 222 | 40.1% | 2.7% | 22.5% | 14.9% | 25.2% | 21.6% | 12.6% | 0.5% | 55.4% | 9.0% | 20.7 | 5.5 | 0.0% | 3.2% |
| 50 to 59 | 5693 | 51.7% | 12.6% | 23.5% | 15.6% | 26.2% | 19.3% | 2.1% | 0.7% | 53.5% | 3.8% | 7.9 | 3.0 | 1.9% | 0.9% |
| 60 to 69 | 7270 | 62.0% | 22.3% | 24.3% | 15.4% | 27.9% | 9.0% | 1.2% | 0.0% | 45.4% | 5.6% | 3.9 | 4.1 | 0.9% | 0.8% |
| 70 to 79 | 10992 | 75.2% | 33.5% | 24.3% | 17.4% | 22.8% | 1.6% | 0.5% | 0.0% | 36.4% | 2.5% | 1.2 | 3.7 | 1.3% | 0.5% |
| 80 to 89 | 8791 | 78.9% | 40.8% | 23.0% | 15.2% | 20.0% | 1.0% | 0.0% | 0.0% | 29.8% | 1.9% | 0.4 | 3.8 | 3.1% | 0.3% |
| 90 to 99 | 7894 | 87.3% | 49.9% | 23.1% | 14.3% | 11.8% | 0.9% | 0.0% | 0.0% | 21.8% | 0.9% | 0.3 | 3.8 | 3.4% | 0.3% |
| 100 to 109 | 5217 | 90.0% | 58.8% | 22.6% | 8.7% | 10.0% | 0.0% | 0.0% | 0.0% | 19.2% | 0.6% | 0.1 | 4.8 | 0.0% | 0.3% |
| 110 to 119 | 2764 | 96.4% | 70.8% | 23.5% | 2.1% | 3.6% | 0.0% | 0.0% | 0.0% | 22.9% | 0.1% | 0.0 | 4.9 | 0.0% | 0.1% |
| 120 to 129 | 2408 | 97.0% | 80.6% | 15.4% | 1.0% | 3.0% | 0.0% | 0.0% | 0.0% | 24.9% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 130 to 139 | 349 | 100.0% | 93.7% | 6.0% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 55.9% | 0.0% | 0.0 | 6.1 | 0.0% | 0.0% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit none, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 87.6% | 53.9% | 22.6% | 11.0% | 11.7% | 0.7% | 0.0% | 0.0% | 23.6% | 0.6% | 0.2 | 3.7 | 0.6% | 0.0% |
| weak | 8200 | 81.5% | 45.0% | 22.9% | 13.6% | 17.3% | 1.0% | 0.1% | 0.0% | 30.5% | 1.4% | 0.6 | 4.9 | 1.5% | 0.3% |
| strong | 14600 | 94.2% | 69.4% | 18.2% | 6.5% | 5.7% | 0.2% | 0.0% | 0.0% | 16.7% | 0.1% | 0.1 | 3.5 | 0.4% | 0.0% |
| thin | 14600 | 72.6% | 33.0% | 23.9% | 15.7% | 21.6% | 5.2% | 0.6% | 0.0% | 34.0% | 1.7% | 1.8 | 3.7 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 156 | 48.1% | 10.9% | 28.2% | 9.0% | 25.6% | 24.4% | 1.9% | 0.0% | 55.8% | 6.4% | 7.7 | 4.8 | 0.0% | 0.6% |
| 60 to 69 | 5375 | 61.9% | 22.6% | 24.3% | 14.9% | 25.8% | 11.4% | 0.9% | 0.0% | 46.1% | 1.9% | 3.6 | 2.7 | 1.4% | 0.2% |
| 70 to 79 | 7274 | 70.9% | 31.6% | 24.0% | 15.4% | 26.8% | 1.7% | 0.6% | 0.0% | 35.7% | 2.0% | 1.2 | 3.9 | 0.9% | 0.1% |
| 80 to 89 | 11186 | 83.7% | 43.3% | 24.3% | 16.1% | 15.3% | 1.0% | 0.0% | 0.0% | 27.1% | 1.1% | 0.3 | 3.5 | 0.9% | 0.1% |
| 90 to 99 | 8669 | 88.9% | 51.7% | 21.9% | 15.3% | 10.0% | 1.0% | 0.0% | 0.0% | 21.6% | 0.9% | 0.3 | 3.7 | 1.2% | 0.1% |
| 100 to 109 | 8035 | 94.5% | 61.1% | 23.5% | 10.0% | 5.5% | 0.0% | 0.0% | 0.0% | 14.2% | 0.1% | 0.0 | 3.7 | 0.7% | 0.0% |
| 110 to 119 | 5485 | 90.1% | 67.6% | 21.3% | 1.1% | 9.9% | 0.0% | 0.0% | 0.0% | 17.0% | 0.0% | 0.0 | 4.7 | 0.0% | 0.0% |
| 120 to 129 | 2704 | 96.8% | 80.5% | 15.3% | 1.0% | 3.2% | 0.0% | 0.0% | 0.0% | 14.2% | 0.0% | 0.0 | 4.7 | 0.0% | 0.0% |
| 130 to 139 | 2343 | 96.6% | 89.8% | 5.8% | 1.0% | 3.4% | 0.0% | 0.0% | 0.0% | 26.7% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 140 to 149 | 373 | 100.0% | 99.7% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 53.9% | 0.0% | 0.0 | 6.1 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit none, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 71.0% | 32.6% | 22.6% | 15.9% | 22.9% | 5.3% | 0.6% | 0.1% | 38.5% | 3.2% | 2.5 | 3.8 | 4.8% | 0.7% |
| weak | 8200 | 59.7% | 23.3% | 21.6% | 14.8% | 31.7% | 7.6% | 0.9% | 0.1% | 46.4% | 6.8% | 3.7 | 5.0 | 8.5% | 1.1% |
| strong | 14600 | 83.2% | 48.9% | 22.4% | 11.8% | 16.1% | 0.7% | 0.1% | 0.0% | 29.1% | 1.4% | 0.4 | 3.7 | 2.9% | 0.5% |
| thin | 14600 | 51.5% | 12.4% | 22.8% | 16.3% | 28.8% | 13.8% | 5.3% | 0.6% | 46.9% | 7.2% | 10.4 | 4.0 | 6.1% | 0.9% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 238 | 31.1% | 0.0% | 16.4% | 14.7% | 25.2% | 16.8% | 21.8% | 5.0% | 51.3% | 16.0% | 35.3 | 6.2 | 0.0% | 2.9% |
| 40 to 49 | 5679 | 41.4% | 2.8% | 23.6% | 15.0% | 27.4% | 19.0% | 11.3% | 1.0% | 56.0% | 6.2% | 17.5 | 3.3 | 2.5% | 1.1% |
| 50 to 59 | 6847 | 52.9% | 13.3% | 23.7% | 15.9% | 27.2% | 17.8% | 1.6% | 0.6% | 54.5% | 10.3% | 8.6 | 4.3 | 1.0% | 1.3% |
| 60 to 69 | 10708 | 65.8% | 23.1% | 24.5% | 18.2% | 24.3% | 9.0% | 1.0% | 0.0% | 46.6% | 5.9% | 4.0 | 3.9 | 1.8% | 0.8% |
| 70 to 79 | 8704 | 69.2% | 30.7% | 22.6% | 16.0% | 29.1% | 1.2% | 0.5% | 0.0% | 37.9% | 3.4% | 1.0 | 3.9 | 4.8% | 0.6% |
| 80 to 89 | 8583 | 70.2% | 35.9% | 19.9% | 14.4% | 29.0% | 0.8% | 0.0% | 0.0% | 27.1% | 1.8% | 0.5 | 3.6 | 14.7% | 0.6% |
| 90 to 99 | 5597 | 77.6% | 43.8% | 20.2% | 13.6% | 21.7% | 0.7% | 0.0% | 0.0% | 23.6% | 1.6% | 0.2 | 4.5 | 11.4% | 0.4% |
| 100 to 109 | 2692 | 95.7% | 60.3% | 24.7% | 10.7% | 4.3% | 0.0% | 0.0% | 0.0% | 29.0% | 0.7% | 0.0 | 5.0 | 0.0% | 0.4% |
| 110 to 119 | 2235 | 96.6% | 70.9% | 23.8% | 1.9% | 3.4% | 0.0% | 0.0% | 0.0% | 27.1% | 0.2% | 0.0 | 5.1 | 0.0% | 0.2% |
| 120 to 129 | 317 | 100.0% | 86.4% | 13.6% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 58.4% | 0.3% | 0.0 | 6.1 | 0.0% | 0.3% |
| 140 to 149 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 87.6% | 52.0% | 23.7% | 12.0% | 11.5% | 0.8% | 0.1% | 0.0% | 25.5% | 1.2% | 0.4 | 3.7 | 1.2% | 0.4% |
| weak | 8200 | 78.5% | 41.6% | 22.8% | 14.0% | 20.0% | 1.4% | 0.1% | 0.0% | 33.4% | 2.7% | 0.8 | 4.9 | 3.8% | 0.7% |
| strong | 14600 | 96.1% | 68.6% | 20.1% | 7.5% | 3.6% | 0.3% | 0.0% | 0.0% | 18.0% | 0.2% | 0.1 | 3.6 | 0.7% | 0.2% |
| thin | 14600 | 71.2% | 30.8% | 24.4% | 16.1% | 21.4% | 6.7% | 0.6% | 0.0% | 34.3% | 2.9% | 2.6 | 3.8 | 1.9% | 0.6% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3491 | 56.2% | 17.9% | 24.4% | 14.0% | 26.8% | 15.9% | 1.0% | 0.0% | 44.1% | 1.5% | 5.1 | 2.2 | 3.2% | 0.4% |
| 60 to 69 | 4091 | 64.8% | 24.7% | 24.1% | 16.0% | 25.5% | 8.7% | 1.0% | 0.0% | 42.0% | 5.4% | 3.7 | 3.8 | 1.7% | 1.1% |
| 70 to 79 | 8438 | 75.7% | 33.2% | 25.4% | 17.1% | 22.2% | 1.7% | 0.5% | 0.0% | 36.5% | 2.9% | 1.2 | 3.6 | 1.7% | 0.7% |
| 80 to 89 | 10272 | 82.1% | 42.6% | 23.8% | 15.8% | 16.7% | 1.1% | 0.0% | 0.0% | 26.4% | 2.0% | 0.5 | 3.9 | 2.7% | 0.5% |
| 90 to 99 | 9115 | 88.7% | 51.3% | 22.8% | 14.7% | 10.4% | 0.9% | 0.0% | 0.0% | 21.1% | 1.1% | 0.3 | 3.4 | 2.9% | 0.2% |
| 100 to 109 | 6575 | 96.0% | 61.7% | 23.9% | 10.3% | 4.0% | 0.0% | 0.0% | 0.0% | 16.6% | 0.4% | 0.1 | 4.3 | 0.0% | 0.3% |
| 110 to 119 | 5120 | 98.1% | 72.2% | 24.4% | 1.5% | 1.9% | 0.0% | 0.0% | 0.0% | 20.6% | 0.1% | 0.1 | 4.9 | 0.0% | 0.2% |
| 120 to 129 | 3229 | 99.5% | 85.3% | 13.4% | 0.8% | 0.5% | 0.0% | 0.0% | 0.0% | 17.6% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 1108 | 93.5% | 86.6% | 5.7% | 1.2% | 6.5% | 0.0% | 0.0% | 0.0% | 36.8% | 0.1% | 0.0 | 5.2 | 0.0% | 0.1% |
| 140 to 149 | 161 | 100.0% | 99.4% | 0.6% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 3.7% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit best, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 93.5% | 62.5% | 21.6% | 9.3% | 6.0% | 0.6% | 0.0% | 0.0% | 18.0% | 0.4% | 0.2 | 3.6 | 0.6% | 0.0% |
| weak | 8200 | 87.9% | 52.7% | 23.0% | 12.1% | 11.5% | 0.6% | 0.0% | 0.0% | 24.2% | 1.0% | 0.3 | 4.8 | 1.5% | 0.2% |
| strong | 14600 | 97.9% | 78.2% | 16.1% | 3.6% | 2.1% | 0.0% | 0.0% | 0.0% | 13.3% | 0.0% | 0.0 | 3.5 | 0.4% | 0.0% |
| thin | 14600 | 81.1% | 41.7% | 24.0% | 15.5% | 16.3% | 2.3% | 0.3% | 0.0% | 26.3% | 1.1% | 0.8 | 3.7 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 3303 | 66.5% | 28.1% | 24.4% | 14.0% | 26.5% | 6.1% | 0.9% | 0.0% | 37.6% | 0.6% | 2.2 | 2.0 | 2.3% | 0.2% |
| 70 to 79 | 3966 | 74.5% | 35.1% | 23.5% | 15.9% | 23.6% | 1.5% | 0.3% | 0.0% | 32.3% | 2.1% | 0.9 | 3.6 | 1.7% | 0.2% |
| 80 to 89 | 8295 | 85.3% | 43.4% | 25.3% | 16.6% | 13.6% | 1.0% | 0.0% | 0.0% | 27.2% | 1.1% | 0.3 | 3.5 | 1.2% | 0.1% |
| 90 to 99 | 10467 | 92.8% | 53.4% | 23.4% | 15.9% | 6.1% | 1.1% | 0.0% | 0.0% | 17.6% | 0.8% | 0.3 | 3.9 | 1.0% | 0.1% |
| 100 to 109 | 8831 | 94.4% | 61.7% | 23.6% | 9.1% | 5.6% | 0.0% | 0.0% | 0.0% | 13.3% | 0.3% | 0.1 | 3.2 | 0.6% | 0.1% |
| 110 to 119 | 7010 | 96.3% | 71.5% | 22.9% | 1.9% | 3.7% | 0.0% | 0.0% | 0.0% | 9.5% | 0.0% | 0.0 | 4.1 | 0.0% | 0.0% |
| 120 to 129 | 5181 | 98.2% | 82.2% | 15.2% | 0.8% | 1.8% | 0.0% | 0.0% | 0.0% | 18.1% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 3194 | 100.0% | 95.7% | 3.5% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 18.5% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 140 to 149 | 1180 | 93.2% | 92.0% | 1.2% | 0.0% | 6.8% | 0.0% | 0.0% | 0.0% | 34.9% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 150 to 159 | 173 | 100.0% | 99.4% | 0.6% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.6% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 170 to 179 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit best, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 78.0% | 40.7% | 22.7% | 14.6% | 19.0% | 2.6% | 0.4% | 0.0% | 32.3% | 2.6% | 1.4 | 3.8 | 4.8% | 0.7% |
| weak | 8200 | 66.6% | 30.4% | 22.1% | 14.2% | 28.7% | 4.2% | 0.3% | 0.0% | 39.9% | 5.0% | 2.0 | 4.9 | 8.5% | 1.0% |
| strong | 14600 | 89.6% | 57.2% | 22.5% | 9.9% | 9.9% | 0.4% | 0.0% | 0.0% | 23.5% | 1.0% | 0.3 | 3.6 | 2.9% | 0.5% |
| thin | 14600 | 59.8% | 19.7% | 23.4% | 16.6% | 26.2% | 11.5% | 2.3% | 0.3% | 40.7% | 5.7% | 6.0 | 3.9 | 6.0% | 0.8% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3560 | 46.8% | 7.8% | 23.9% | 15.1% | 26.1% | 19.9% | 6.3% | 0.9% | 47.7% | 2.4% | 12.2 | 2.4 | 4.0% | 0.5% |
| 50 to 59 | 3988 | 54.7% | 14.3% | 24.1% | 16.3% | 25.4% | 17.7% | 1.8% | 0.4% | 50.8% | 10.1% | 7.9 | 4.0 | 1.7% | 1.6% |
| 60 to 69 | 8268 | 66.0% | 23.8% | 24.4% | 17.9% | 24.0% | 9.0% | 1.0% | 0.0% | 45.9% | 6.4% | 4.0 | 3.8 | 2.3% | 1.0% |
| 70 to 79 | 9863 | 72.7% | 32.3% | 23.8% | 16.6% | 25.1% | 1.8% | 0.4% | 0.0% | 34.6% | 3.9% | 1.3 | 4.0 | 4.2% | 0.6% |
| 80 to 89 | 9947 | 72.0% | 37.3% | 21.3% | 13.4% | 27.2% | 0.7% | 0.0% | 0.0% | 25.9% | 2.1% | 0.4 | 3.2 | 12.7% | 0.6% |
| 90 to 99 | 6840 | 83.2% | 47.5% | 21.7% | 14.0% | 15.9% | 0.9% | 0.0% | 0.0% | 22.9% | 1.7% | 0.6 | 4.2 | 9.1% | 0.7% |
| 100 to 109 | 4919 | 97.9% | 63.0% | 24.6% | 10.3% | 2.1% | 0.0% | 0.0% | 0.0% | 25.8% | 0.9% | 0.0 | 5.0 | 0.0% | 0.3% |
| 110 to 119 | 3058 | 98.8% | 75.0% | 22.5% | 1.3% | 1.2% | 0.0% | 0.0% | 0.0% | 19.9% | 0.2% | 0.0 | 4.9 | 0.0% | 0.4% |
| 120 to 129 | 1011 | 93.4% | 78.1% | 14.0% | 1.2% | 6.6% | 0.0% | 0.0% | 0.0% | 39.3% | 0.2% | 0.1 | 5.2 | 0.0% | 0.4% |
| 130 to 139 | 146 | 100.0% | 93.2% | 6.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 9.6% | 0.7% | 0.0 | 5.0 | 0.0% | 0.7% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit full, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 90.2% | 58.0% | 21.6% | 10.5% | 9.1% | 0.7% | 0.1% | 0.0% | 23.9% | 1.0% | 0.4 | 3.7 | 1.1% | 0.4% |
| weak | 8200 | 86.8% | 52.0% | 22.9% | 11.9% | 12.3% | 0.9% | 0.0% | 0.0% | 28.4% | 2.1% | 0.5 | 4.9 | 3.2% | 0.7% |
| strong | 14600 | 97.1% | 73.3% | 17.0% | 6.8% | 2.6% | 0.2% | 0.0% | 0.0% | 17.4% | 0.2% | 0.1 | 3.6 | 0.7% | 0.2% |
| thin | 14600 | 75.4% | 36.3% | 24.2% | 15.0% | 18.4% | 5.8% | 0.5% | 0.0% | 30.7% | 2.1% | 2.0 | 3.8 | 1.6% | 0.5% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3350 | 56.4% | 18.1% | 24.4% | 13.9% | 26.7% | 15.8% | 1.1% | 0.0% | 43.9% | 1.3% | 5.2 | 2.1 | 3.3% | 0.4% |
| 60 to 69 | 3204 | 64.4% | 25.2% | 24.1% | 15.1% | 27.2% | 7.6% | 0.8% | 0.0% | 42.5% | 5.2% | 2.9 | 3.7 | 2.1% | 1.1% |
| 70 to 79 | 6736 | 76.0% | 33.7% | 25.6% | 16.7% | 22.4% | 1.4% | 0.3% | 0.0% | 36.8% | 2.5% | 0.8 | 3.2 | 1.4% | 0.7% |
| 80 to 89 | 6879 | 82.5% | 44.3% | 22.8% | 15.4% | 16.3% | 1.1% | 0.0% | 0.0% | 26.0% | 2.0% | 0.6 | 3.9 | 3.0% | 0.6% |
| 90 to 99 | 10769 | 92.0% | 52.9% | 23.8% | 15.3% | 7.0% | 1.0% | 0.0% | 0.0% | 17.5% | 0.8% | 0.3 | 3.3 | 2.5% | 0.3% |
| 100 to 109 | 7369 | 99.0% | 64.4% | 24.2% | 10.4% | 1.0% | 0.0% | 0.0% | 0.0% | 12.9% | 0.5% | 0.1 | 4.2 | 0.0% | 0.3% |
| 110 to 119 | 4288 | 98.0% | 72.3% | 24.0% | 1.8% | 2.0% | 0.0% | 0.0% | 0.0% | 20.8% | 0.2% | 0.1 | 5.0 | 0.0% | 0.3% |
| 120 to 129 | 3519 | 99.6% | 83.5% | 15.1% | 1.0% | 0.4% | 0.0% | 0.0% | 0.0% | 16.3% | 0.1% | 0.0 | 4.6 | 0.0% | 0.1% |
| 130 to 139 | 4181 | 98.3% | 91.7% | 5.5% | 1.0% | 1.7% | 0.0% | 0.0% | 0.0% | 21.5% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 140 to 149 | 992 | 100.0% | 99.2% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 54.8% | 0.0% | 0.0 | 6.3 | 0.0% | 0.0% |
| 150 to 159 | 313 | 100.0% | 98.7% | 1.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 3.5% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit full, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 95.2% | 67.9% | 19.2% | 8.1% | 4.3% | 0.5% | 0.0% | 0.0% | 16.7% | 0.4% | 0.2 | 3.6 | 0.6% | 0.0% |
| weak | 8200 | 93.8% | 63.2% | 21.8% | 8.8% | 6.0% | 0.2% | 0.0% | 0.0% | 19.5% | 0.7% | 0.1 | 4.8 | 1.3% | 0.1% |
| strong | 14600 | 98.5% | 81.8% | 13.7% | 3.0% | 1.4% | 0.0% | 0.0% | 0.0% | 13.0% | 0.0% | 0.0 | 3.4 | 0.4% | 0.0% |
| thin | 14600 | 84.1% | 46.8% | 24.1% | 13.3% | 13.6% | 2.0% | 0.3% | 0.0% | 23.3% | 0.8% | 0.7 | 3.6 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 3204 | 66.6% | 28.2% | 24.7% | 13.7% | 26.3% | 6.1% | 1.0% | 0.0% | 37.3% | 0.6% | 2.3 | 1.9 | 2.4% | 0.2% |
| 70 to 79 | 3123 | 74.3% | 35.8% | 23.2% | 15.4% | 24.2% | 1.3% | 0.2% | 0.0% | 34.1% | 1.9% | 0.7 | 3.5 | 2.1% | 0.2% |
| 80 to 89 | 6694 | 85.5% | 43.8% | 25.4% | 16.3% | 13.5% | 1.0% | 0.0% | 0.0% | 27.0% | 1.0% | 0.3 | 3.1 | 1.0% | 0.1% |
| 90 to 99 | 6775 | 93.3% | 54.0% | 23.4% | 15.9% | 5.6% | 1.1% | 0.0% | 0.0% | 17.6% | 0.8% | 0.3 | 3.8 | 1.4% | 0.1% |
| 100 to 109 | 10558 | 97.7% | 63.8% | 24.7% | 9.1% | 2.3% | 0.0% | 0.0% | 0.0% | 8.9% | 0.2% | 0.0 | 3.1 | 0.5% | 0.0% |
| 110 to 119 | 7615 | 99.5% | 74.0% | 23.5% | 2.0% | 0.5% | 0.0% | 0.0% | 0.0% | 5.6% | 0.1% | 0.0 | 4.0 | 0.0% | 0.0% |
| 120 to 129 | 4436 | 98.5% | 82.1% | 15.6% | 0.7% | 1.5% | 0.0% | 0.0% | 0.0% | 16.2% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 4265 | 100.0% | 94.8% | 4.1% | 1.1% | 0.0% | 0.0% | 0.0% | 0.0% | 18.3% | 0.0% | 0.0 | 4.7 | 0.0% | 0.0% |
| 140 to 149 | 3791 | 97.9% | 96.9% | 0.9% | 0.0% | 2.1% | 0.0% | 0.0% | 0.0% | 17.1% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 150 to 159 | 799 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 71.0% | 0.0% | 0.0 | 6.6 | 0.0% | 0.0% |
| 160 to 169 | 340 | 100.0% | 98.8% | 1.2% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.3% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 170 to 179 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## hazards, kit full, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 81.4% | 46.1% | 22.6% | 12.7% | 15.9% | 2.3% | 0.3% | 0.0% | 30.3% | 2.4% | 1.2 | 3.8 | 4.5% | 0.6% |
| weak | 8200 | 75.1% | 39.7% | 22.4% | 13.0% | 22.0% | 2.7% | 0.2% | 0.0% | 35.4% | 3.9% | 1.3 | 4.8 | 8.1% | 0.9% |
| strong | 14600 | 91.0% | 62.5% | 20.2% | 8.4% | 8.6% | 0.4% | 0.0% | 0.0% | 22.5% | 0.9% | 0.3 | 3.6 | 2.8% | 0.5% |
| thin | 14600 | 64.0% | 25.0% | 23.2% | 15.7% | 24.2% | 9.6% | 2.0% | 0.3% | 36.5% | 4.3% | 5.0 | 3.8 | 5.4% | 0.7% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3407 | 46.9% | 8.0% | 23.7% | 15.1% | 26.4% | 19.6% | 6.1% | 1.0% | 47.1% | 1.9% | 12.1 | 2.2 | 4.2% | 0.4% |
| 50 to 59 | 3068 | 53.6% | 14.7% | 23.5% | 15.4% | 27.2% | 17.4% | 1.5% | 0.3% | 51.6% | 10.1% | 6.9 | 3.8 | 2.2% | 1.8% |
| 60 to 69 | 6573 | 66.3% | 24.4% | 24.3% | 17.6% | 24.4% | 8.2% | 1.0% | 0.0% | 45.9% | 5.4% | 3.8 | 3.4 | 2.0% | 0.9% |
| 70 to 79 | 6635 | 71.6% | 33.0% | 23.5% | 15.1% | 26.3% | 1.6% | 0.5% | 0.0% | 34.3% | 4.0% | 1.3 | 3.9 | 4.7% | 0.7% |
| 80 to 89 | 11291 | 75.8% | 39.1% | 22.3% | 14.4% | 23.3% | 0.9% | 0.0% | 0.0% | 23.3% | 1.9% | 0.3 | 3.2 | 10.7% | 0.5% |
| 90 to 99 | 7939 | 86.5% | 49.6% | 22.7% | 14.3% | 12.6% | 0.9% | 0.0% | 0.0% | 20.4% | 1.9% | 0.6 | 4.1 | 8.4% | 0.7% |
| 100 to 109 | 3999 | 97.8% | 63.1% | 24.5% | 10.2% | 2.2% | 0.0% | 0.0% | 0.0% | 28.0% | 1.0% | 0.1 | 5.2 | 0.0% | 0.4% |
| 110 to 119 | 3599 | 99.2% | 74.1% | 23.1% | 2.0% | 0.8% | 0.0% | 0.0% | 0.0% | 18.7% | 0.4% | 0.1 | 4.7 | 0.0% | 0.6% |
| 120 to 129 | 3890 | 98.3% | 81.4% | 15.8% | 1.0% | 1.7% | 0.0% | 0.0% | 0.0% | 23.1% | 0.1% | 0.0 | 5.2 | 0.0% | 0.3% |
| 130 to 139 | 917 | 100.0% | 94.9% | 4.1% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 54.2% | 0.4% | 0.0 | 6.3 | 0.0% | 0.4% |
| 140 to 149 | 282 | 100.0% | 99.3% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 7.4% | 0.4% | 0.0 | 5.1 | 0.0% | 0.4% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit none, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 80.9% | 43.8% | 23.2% | 13.9% | 16.8% | 1.9% | 0.4% | 0.0% | 31.8% | 1.7% | 1.0 | 3.8 | 1.2% | 0.5% |
| weak | 8200 | 71.4% | 34.3% | 22.7% | 14.4% | 25.0% | 3.3% | 0.3% | 0.0% | 39.2% | 3.5% | 1.5 | 5.0 | 3.8% | 0.7% |
| strong | 14600 | 90.3% | 59.7% | 21.6% | 9.0% | 9.3% | 0.4% | 0.0% | 0.0% | 22.5% | 0.6% | 0.2 | 3.6 | 0.7% | 0.2% |
| thin | 14600 | 63.1% | 22.7% | 23.8% | 16.6% | 24.7% | 10.5% | 1.4% | 0.3% | 42.1% | 4.3% | 4.7 | 4.0 | 1.9% | 0.6% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 222 | 40.1% | 2.7% | 22.5% | 14.9% | 25.2% | 21.6% | 12.6% | 0.5% | 54.5% | 11.3% | 20.7 | 5.8 | 0.0% | 2.7% |
| 50 to 59 | 5693 | 51.6% | 12.6% | 23.4% | 15.6% | 26.2% | 19.3% | 2.1% | 0.7% | 53.5% | 4.1% | 7.9 | 3.0 | 1.9% | 0.8% |
| 60 to 69 | 7270 | 61.9% | 22.3% | 24.3% | 15.3% | 28.0% | 9.0% | 1.2% | 0.0% | 45.6% | 5.9% | 3.9 | 4.2 | 0.9% | 0.9% |
| 70 to 79 | 10992 | 75.1% | 33.5% | 24.2% | 17.4% | 22.8% | 1.6% | 0.5% | 0.0% | 36.5% | 2.6% | 1.2 | 3.7 | 1.3% | 0.5% |
| 80 to 89 | 8791 | 78.9% | 40.8% | 23.0% | 15.1% | 20.1% | 1.0% | 0.0% | 0.0% | 29.9% | 1.9% | 0.4 | 3.9 | 3.1% | 0.4% |
| 90 to 99 | 7894 | 87.3% | 49.9% | 23.1% | 14.3% | 11.8% | 0.9% | 0.0% | 0.0% | 21.8% | 0.9% | 0.3 | 3.9 | 3.4% | 0.3% |
| 100 to 109 | 5217 | 90.0% | 58.8% | 22.6% | 8.7% | 10.0% | 0.0% | 0.0% | 0.0% | 19.4% | 0.6% | 0.1 | 4.8 | 0.0% | 0.3% |
| 110 to 119 | 2764 | 96.4% | 70.8% | 23.5% | 2.1% | 3.6% | 0.0% | 0.0% | 0.0% | 22.9% | 0.1% | 0.0 | 4.9 | 0.0% | 0.1% |
| 120 to 129 | 2408 | 97.0% | 80.6% | 15.4% | 1.0% | 3.0% | 0.0% | 0.0% | 0.0% | 24.9% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 130 to 139 | 349 | 100.0% | 93.7% | 6.0% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 55.9% | 0.0% | 0.0 | 6.1 | 0.0% | 0.0% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit none, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 87.6% | 53.9% | 22.6% | 11.0% | 11.7% | 0.7% | 0.0% | 0.0% | 23.8% | 0.7% | 0.2 | 3.7 | 0.6% | 0.0% |
| weak | 8200 | 81.5% | 45.0% | 22.9% | 13.6% | 17.3% | 1.0% | 0.1% | 0.0% | 30.6% | 1.5% | 0.6 | 4.9 | 1.5% | 0.3% |
| strong | 14600 | 94.2% | 69.5% | 18.2% | 6.5% | 5.7% | 0.2% | 0.0% | 0.0% | 16.8% | 0.1% | 0.1 | 3.5 | 0.4% | 0.0% |
| thin | 14600 | 72.6% | 33.0% | 23.8% | 15.7% | 21.7% | 5.2% | 0.6% | 0.0% | 34.2% | 1.9% | 1.8 | 3.8 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 156 | 47.4% | 10.9% | 27.6% | 9.0% | 26.3% | 24.4% | 1.9% | 0.0% | 53.8% | 6.4% | 7.7 | 5.1 | 0.0% | 0.6% |
| 60 to 69 | 5375 | 61.9% | 22.6% | 24.3% | 14.9% | 25.8% | 11.4% | 0.9% | 0.0% | 46.2% | 2.1% | 3.6 | 2.7 | 1.4% | 0.2% |
| 70 to 79 | 7274 | 70.8% | 31.5% | 23.9% | 15.4% | 26.9% | 1.7% | 0.6% | 0.0% | 36.0% | 2.4% | 1.2 | 4.0 | 0.9% | 0.1% |
| 80 to 89 | 11186 | 83.7% | 43.3% | 24.3% | 16.1% | 15.3% | 1.0% | 0.0% | 0.0% | 27.3% | 1.1% | 0.3 | 3.6 | 0.9% | 0.1% |
| 90 to 99 | 8669 | 88.9% | 51.7% | 21.9% | 15.3% | 10.0% | 1.0% | 0.0% | 0.0% | 21.8% | 0.9% | 0.3 | 3.8 | 1.2% | 0.1% |
| 100 to 109 | 8035 | 94.5% | 61.1% | 23.5% | 10.0% | 5.5% | 0.0% | 0.0% | 0.0% | 14.3% | 0.1% | 0.0 | 3.8 | 0.7% | 0.0% |
| 110 to 119 | 5485 | 90.1% | 67.6% | 21.3% | 1.1% | 9.9% | 0.0% | 0.0% | 0.0% | 17.1% | 0.0% | 0.0 | 4.8 | 0.0% | 0.0% |
| 120 to 129 | 2704 | 96.8% | 80.5% | 15.3% | 1.0% | 3.2% | 0.0% | 0.0% | 0.0% | 14.2% | 0.0% | 0.0 | 4.7 | 0.0% | 0.0% |
| 130 to 139 | 2343 | 96.6% | 89.8% | 5.8% | 1.0% | 3.4% | 0.0% | 0.0% | 0.0% | 26.7% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 140 to 149 | 373 | 100.0% | 99.7% | 0.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 53.9% | 0.0% | 0.0 | 6.1 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit none, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 71.0% | 32.6% | 22.5% | 15.8% | 23.0% | 5.3% | 0.6% | 0.1% | 38.6% | 3.3% | 2.5 | 3.9 | 4.8% | 0.7% |
| weak | 8200 | 59.7% | 23.3% | 21.6% | 14.8% | 31.7% | 7.6% | 0.9% | 0.1% | 46.4% | 7.0% | 3.7 | 5.0 | 8.5% | 1.3% |
| strong | 14600 | 83.1% | 48.9% | 22.4% | 11.8% | 16.1% | 0.7% | 0.1% | 0.0% | 29.1% | 1.4% | 0.4 | 3.7 | 2.9% | 0.5% |
| thin | 14600 | 51.5% | 12.4% | 22.8% | 16.3% | 28.8% | 13.8% | 5.3% | 0.6% | 47.1% | 7.3% | 10.4 | 4.1 | 6.1% | 1.0% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 238 | 31.9% | 0.0% | 16.8% | 15.1% | 24.4% | 16.8% | 21.8% | 5.0% | 50.4% | 16.0% | 35.7 | 6.4 | 0.0% | 2.9% |
| 40 to 49 | 5679 | 41.3% | 2.8% | 23.5% | 15.0% | 27.5% | 19.0% | 11.3% | 1.0% | 56.1% | 6.3% | 17.5 | 3.3 | 2.5% | 1.3% |
| 50 to 59 | 6847 | 52.8% | 13.3% | 23.6% | 15.9% | 27.2% | 17.8% | 1.6% | 0.6% | 54.8% | 10.6% | 8.6 | 4.5 | 1.0% | 1.5% |
| 60 to 69 | 10708 | 65.7% | 23.0% | 24.5% | 18.2% | 24.3% | 9.0% | 1.0% | 0.0% | 46.6% | 6.0% | 4.0 | 3.9 | 1.8% | 0.9% |
| 70 to 79 | 8704 | 69.2% | 30.7% | 22.6% | 16.0% | 29.1% | 1.2% | 0.5% | 0.0% | 37.9% | 3.5% | 1.0 | 3.9 | 4.8% | 0.7% |
| 80 to 89 | 8583 | 70.2% | 35.9% | 19.9% | 14.4% | 29.0% | 0.8% | 0.0% | 0.0% | 27.0% | 1.8% | 0.5 | 3.7 | 14.7% | 0.6% |
| 90 to 99 | 5597 | 77.6% | 43.8% | 20.2% | 13.6% | 21.7% | 0.7% | 0.0% | 0.0% | 23.6% | 1.6% | 0.2 | 4.5 | 11.4% | 0.4% |
| 100 to 109 | 2692 | 95.7% | 60.3% | 24.7% | 10.7% | 4.3% | 0.0% | 0.0% | 0.0% | 29.0% | 0.7% | 0.0 | 5.0 | 0.0% | 0.4% |
| 110 to 119 | 2235 | 96.6% | 70.9% | 23.8% | 1.9% | 3.4% | 0.0% | 0.0% | 0.0% | 27.1% | 0.2% | 0.0 | 5.2 | 0.0% | 0.2% |
| 120 to 129 | 317 | 100.0% | 86.4% | 13.6% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 58.4% | 0.3% | 0.0 | 6.1 | 0.0% | 0.3% |
| 140 to 149 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit best, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 87.6% | 52.0% | 23.7% | 12.0% | 11.5% | 0.8% | 0.1% | 0.0% | 25.4% | 1.1% | 0.4 | 3.8 | 1.2% | 0.4% |
| weak | 8200 | 78.5% | 41.6% | 22.8% | 14.0% | 20.0% | 1.4% | 0.1% | 0.0% | 33.3% | 2.6% | 0.9 | 4.9 | 3.8% | 0.6% |
| strong | 14600 | 96.2% | 68.6% | 20.1% | 7.5% | 3.6% | 0.3% | 0.0% | 0.0% | 17.9% | 0.3% | 0.1 | 3.6 | 0.7% | 0.2% |
| thin | 14600 | 71.2% | 30.8% | 24.4% | 16.1% | 21.4% | 6.7% | 0.6% | 0.0% | 34.1% | 2.8% | 2.6 | 3.8 | 1.9% | 0.5% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3491 | 56.3% | 17.9% | 24.4% | 14.0% | 26.8% | 15.9% | 1.0% | 0.0% | 43.9% | 1.5% | 5.1 | 2.2 | 3.2% | 0.4% |
| 60 to 69 | 4091 | 64.8% | 24.6% | 24.1% | 16.1% | 25.5% | 8.7% | 1.0% | 0.0% | 41.7% | 5.3% | 3.8 | 3.8 | 1.7% | 0.9% |
| 70 to 79 | 8438 | 75.7% | 33.2% | 25.4% | 17.1% | 22.2% | 1.7% | 0.5% | 0.0% | 36.4% | 2.7% | 1.2 | 3.7 | 1.7% | 0.7% |
| 80 to 89 | 10272 | 82.2% | 42.6% | 23.8% | 15.8% | 16.7% | 1.1% | 0.0% | 0.0% | 26.2% | 1.9% | 0.5 | 4.0 | 2.7% | 0.4% |
| 90 to 99 | 9115 | 88.7% | 51.3% | 22.8% | 14.7% | 10.4% | 0.9% | 0.0% | 0.0% | 21.1% | 1.1% | 0.3 | 3.4 | 2.9% | 0.2% |
| 100 to 109 | 6575 | 96.0% | 61.7% | 23.9% | 10.3% | 4.0% | 0.0% | 0.0% | 0.0% | 16.5% | 0.4% | 0.1 | 4.4 | 0.0% | 0.3% |
| 110 to 119 | 5120 | 98.1% | 72.2% | 24.4% | 1.5% | 1.9% | 0.0% | 0.0% | 0.0% | 20.4% | 0.1% | 0.1 | 4.9 | 0.0% | 0.2% |
| 120 to 129 | 3229 | 99.6% | 85.4% | 13.4% | 0.8% | 0.4% | 0.0% | 0.0% | 0.0% | 17.5% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 1108 | 93.5% | 86.6% | 5.7% | 1.2% | 6.5% | 0.0% | 0.0% | 0.0% | 36.8% | 0.1% | 0.0 | 5.2 | 0.0% | 0.1% |
| 140 to 149 | 161 | 100.0% | 99.4% | 0.6% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 3.7% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit best, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 93.5% | 62.6% | 21.6% | 9.3% | 6.0% | 0.6% | 0.0% | 0.0% | 18.1% | 0.4% | 0.2 | 3.6 | 0.6% | 0.0% |
| weak | 8200 | 87.8% | 52.7% | 23.0% | 12.1% | 11.6% | 0.6% | 0.0% | 0.0% | 24.2% | 0.9% | 0.3 | 4.9 | 1.5% | 0.2% |
| strong | 14600 | 97.9% | 78.2% | 16.1% | 3.6% | 2.1% | 0.0% | 0.0% | 0.0% | 13.3% | 0.0% | 0.0 | 3.5 | 0.4% | 0.0% |
| thin | 14600 | 81.1% | 41.7% | 24.0% | 15.5% | 16.3% | 2.3% | 0.3% | 0.0% | 26.3% | 1.1% | 0.8 | 3.7 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 3303 | 66.5% | 28.1% | 24.4% | 14.0% | 26.5% | 6.1% | 0.9% | 0.0% | 37.5% | 0.6% | 2.2 | 2.0 | 2.3% | 0.2% |
| 70 to 79 | 3966 | 74.6% | 35.2% | 23.5% | 15.9% | 23.6% | 1.5% | 0.3% | 0.0% | 32.3% | 2.1% | 0.9 | 3.6 | 1.7% | 0.2% |
| 80 to 89 | 8295 | 85.3% | 43.4% | 25.2% | 16.6% | 13.7% | 1.0% | 0.0% | 0.0% | 27.3% | 1.1% | 0.3 | 3.5 | 1.2% | 0.1% |
| 90 to 99 | 10467 | 92.8% | 53.4% | 23.4% | 15.9% | 6.1% | 1.1% | 0.0% | 0.0% | 17.6% | 0.7% | 0.3 | 3.9 | 1.0% | 0.1% |
| 100 to 109 | 8831 | 94.4% | 61.7% | 23.6% | 9.1% | 5.6% | 0.0% | 0.0% | 0.0% | 13.3% | 0.2% | 0.1 | 3.3 | 0.6% | 0.1% |
| 110 to 119 | 7010 | 96.3% | 71.5% | 22.9% | 1.9% | 3.7% | 0.0% | 0.0% | 0.0% | 9.6% | 0.0% | 0.0 | 4.2 | 0.0% | 0.0% |
| 120 to 129 | 5181 | 98.2% | 82.2% | 15.2% | 0.8% | 1.8% | 0.0% | 0.0% | 0.0% | 18.1% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 3194 | 100.0% | 95.7% | 3.5% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 18.6% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 140 to 149 | 1180 | 93.2% | 92.0% | 1.2% | 0.0% | 6.8% | 0.0% | 0.0% | 0.0% | 34.8% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 150 to 159 | 173 | 100.0% | 99.4% | 0.6% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.6% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 170 to 179 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit best, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 78.0% | 40.7% | 22.7% | 14.6% | 19.1% | 2.6% | 0.4% | 0.0% | 32.1% | 2.5% | 1.4 | 3.8 | 4.8% | 0.6% |
| weak | 8200 | 66.7% | 30.4% | 22.1% | 14.2% | 28.7% | 4.2% | 0.3% | 0.0% | 39.6% | 4.9% | 2.0 | 4.9 | 8.5% | 1.0% |
| strong | 14600 | 89.7% | 57.3% | 22.6% | 9.8% | 9.9% | 0.4% | 0.0% | 0.0% | 23.3% | 0.9% | 0.3 | 3.6 | 2.9% | 0.5% |
| thin | 14600 | 59.8% | 19.7% | 23.5% | 16.6% | 26.1% | 11.5% | 2.3% | 0.3% | 40.5% | 5.5% | 6.1 | 3.9 | 6.0% | 0.8% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3560 | 46.9% | 7.9% | 23.9% | 15.1% | 26.0% | 19.9% | 6.3% | 0.9% | 47.5% | 2.3% | 12.2 | 2.4 | 4.0% | 0.5% |
| 50 to 59 | 3988 | 54.7% | 14.3% | 24.1% | 16.3% | 25.4% | 17.7% | 1.8% | 0.4% | 50.5% | 9.6% | 7.9 | 4.1 | 1.7% | 1.6% |
| 60 to 69 | 8268 | 66.0% | 23.7% | 24.4% | 17.9% | 24.0% | 9.0% | 1.0% | 0.0% | 45.7% | 6.1% | 4.0 | 3.8 | 2.3% | 1.1% |
| 70 to 79 | 9863 | 72.7% | 32.3% | 23.8% | 16.6% | 25.1% | 1.8% | 0.4% | 0.0% | 34.4% | 3.8% | 1.3 | 4.1 | 4.2% | 0.6% |
| 80 to 89 | 9947 | 72.1% | 37.3% | 21.3% | 13.4% | 27.2% | 0.7% | 0.0% | 0.0% | 25.7% | 2.0% | 0.4 | 3.2 | 12.7% | 0.6% |
| 90 to 99 | 6840 | 83.3% | 47.5% | 21.7% | 14.0% | 15.9% | 0.9% | 0.0% | 0.0% | 22.7% | 1.4% | 0.6 | 4.3 | 9.1% | 0.6% |
| 100 to 109 | 4919 | 97.9% | 63.0% | 24.6% | 10.3% | 2.1% | 0.0% | 0.0% | 0.0% | 25.3% | 0.9% | 0.0 | 5.0 | 0.0% | 0.2% |
| 110 to 119 | 3058 | 98.9% | 75.0% | 22.6% | 1.3% | 1.1% | 0.0% | 0.0% | 0.0% | 19.8% | 0.2% | 0.0 | 5.0 | 0.0% | 0.4% |
| 120 to 129 | 1011 | 93.4% | 78.1% | 14.0% | 1.2% | 6.6% | 0.0% | 0.0% | 0.0% | 39.2% | 0.2% | 0.1 | 5.3 | 0.0% | 0.4% |
| 130 to 139 | 146 | 100.0% | 93.2% | 6.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 9.6% | 0.7% | 0.0 | 5.0 | 0.0% | 0.7% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit full, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 90.2% | 58.0% | 21.6% | 10.5% | 9.1% | 0.7% | 0.1% | 0.0% | 23.8% | 0.9% | 0.4 | 3.7 | 1.1% | 0.3% |
| weak | 8200 | 86.8% | 52.0% | 22.9% | 11.9% | 12.3% | 0.9% | 0.0% | 0.0% | 28.0% | 1.9% | 0.5 | 4.9 | 3.2% | 0.6% |
| strong | 14600 | 97.2% | 73.3% | 17.0% | 6.8% | 2.6% | 0.2% | 0.0% | 0.0% | 17.3% | 0.2% | 0.1 | 3.6 | 0.7% | 0.1% |
| thin | 14600 | 75.4% | 36.2% | 24.2% | 15.0% | 18.4% | 5.8% | 0.5% | 0.0% | 30.5% | 2.0% | 2.0 | 3.8 | 1.6% | 0.4% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 to 59 | 3350 | 56.5% | 18.1% | 24.4% | 13.9% | 26.7% | 15.8% | 1.1% | 0.0% | 43.7% | 1.3% | 5.2 | 2.1 | 3.3% | 0.3% |
| 60 to 69 | 3204 | 64.4% | 25.1% | 24.1% | 15.2% | 27.2% | 7.6% | 0.8% | 0.0% | 42.2% | 5.1% | 3.0 | 3.7 | 2.1% | 1.0% |
| 70 to 79 | 6736 | 76.0% | 33.7% | 25.6% | 16.7% | 22.4% | 1.4% | 0.3% | 0.0% | 36.5% | 2.3% | 0.8 | 3.2 | 1.4% | 0.6% |
| 80 to 89 | 6879 | 82.5% | 44.3% | 22.8% | 15.4% | 16.4% | 1.1% | 0.0% | 0.0% | 25.8% | 1.9% | 0.6 | 3.9 | 3.0% | 0.5% |
| 90 to 99 | 10769 | 92.0% | 52.9% | 23.8% | 15.3% | 7.0% | 1.0% | 0.0% | 0.0% | 17.4% | 0.8% | 0.3 | 3.3 | 2.5% | 0.2% |
| 100 to 109 | 7369 | 99.0% | 64.4% | 24.2% | 10.4% | 1.0% | 0.0% | 0.0% | 0.0% | 12.6% | 0.4% | 0.1 | 4.2 | 0.0% | 0.3% |
| 110 to 119 | 4288 | 98.1% | 72.3% | 24.0% | 1.8% | 1.9% | 0.0% | 0.0% | 0.0% | 20.4% | 0.2% | 0.1 | 5.0 | 0.0% | 0.3% |
| 120 to 129 | 3519 | 99.7% | 83.6% | 15.1% | 1.0% | 0.3% | 0.0% | 0.0% | 0.0% | 16.3% | 0.1% | 0.0 | 4.7 | 0.0% | 0.1% |
| 130 to 139 | 4181 | 98.3% | 91.7% | 5.5% | 1.0% | 1.7% | 0.0% | 0.0% | 0.0% | 21.4% | 0.0% | 0.0 | 5.1 | 0.0% | 0.0% |
| 140 to 149 | 992 | 100.0% | 99.2% | 0.8% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 54.8% | 0.0% | 0.0 | 6.3 | 0.0% | 0.0% |
| 150 to 159 | 313 | 100.0% | 98.7% | 1.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 2.6% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 160 to 169 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit full, chemistry 20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 95.2% | 67.9% | 19.2% | 8.1% | 4.3% | 0.5% | 0.0% | 0.0% | 16.7% | 0.4% | 0.2 | 3.6 | 0.6% | 0.0% |
| weak | 8200 | 93.8% | 63.2% | 21.8% | 8.8% | 6.0% | 0.2% | 0.0% | 0.0% | 19.3% | 0.6% | 0.1 | 4.8 | 1.3% | 0.1% |
| strong | 14600 | 98.6% | 81.9% | 13.7% | 3.0% | 1.4% | 0.0% | 0.0% | 0.0% | 13.0% | 0.0% | 0.0 | 3.5 | 0.4% | 0.0% |
| thin | 14600 | 84.1% | 46.8% | 24.1% | 13.3% | 13.6% | 2.0% | 0.3% | 0.0% | 23.4% | 0.8% | 0.7 | 3.7 | 0.8% | 0.1% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 to 69 | 3204 | 66.7% | 28.2% | 24.7% | 13.8% | 26.2% | 6.1% | 1.0% | 0.0% | 37.2% | 0.6% | 2.3 | 1.9 | 2.4% | 0.2% |
| 70 to 79 | 3123 | 74.4% | 35.8% | 23.1% | 15.4% | 24.1% | 1.3% | 0.2% | 0.0% | 34.0% | 1.9% | 0.7 | 3.5 | 2.1% | 0.2% |
| 80 to 89 | 6694 | 85.4% | 43.8% | 25.3% | 16.3% | 13.5% | 1.0% | 0.0% | 0.0% | 27.1% | 1.0% | 0.3 | 3.1 | 1.0% | 0.1% |
| 90 to 99 | 6775 | 93.2% | 54.1% | 23.4% | 15.8% | 5.6% | 1.1% | 0.0% | 0.0% | 17.5% | 0.8% | 0.3 | 3.8 | 1.4% | 0.0% |
| 100 to 109 | 10558 | 97.7% | 63.8% | 24.7% | 9.1% | 2.3% | 0.0% | 0.0% | 0.0% | 8.9% | 0.2% | 0.0 | 3.2 | 0.5% | 0.0% |
| 110 to 119 | 7615 | 99.5% | 74.0% | 23.5% | 2.0% | 0.5% | 0.0% | 0.0% | 0.0% | 5.7% | 0.1% | 0.0 | 4.0 | 0.0% | 0.0% |
| 120 to 129 | 4436 | 98.5% | 82.1% | 15.6% | 0.7% | 1.5% | 0.0% | 0.0% | 0.0% | 16.2% | 0.0% | 0.0 | 4.9 | 0.0% | 0.0% |
| 130 to 139 | 4265 | 100.0% | 94.8% | 4.1% | 1.1% | 0.0% | 0.0% | 0.0% | 0.0% | 18.3% | 0.0% | 0.0 | 4.8 | 0.0% | 0.0% |
| 140 to 149 | 3791 | 97.9% | 96.9% | 0.9% | 0.0% | 2.1% | 0.0% | 0.0% | 0.0% | 17.0% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 150 to 159 | 799 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 71.0% | 0.0% | 0.0 | 6.6 | 0.0% | 0.0% |
| 160 to 169 | 340 | 100.0% | 98.8% | 1.2% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.3% | 0.0% | 0.0 | 5.0 | 0.0% | 0.0% |
| 170 to 179 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

## return, kit full, chemistry -20

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 81.4% | 46.1% | 22.6% | 12.7% | 15.9% | 2.3% | 0.3% | 0.0% | 29.9% | 2.3% | 1.2 | 3.8 | 4.5% | 0.6% |
| weak | 8200 | 75.1% | 39.7% | 22.4% | 13.0% | 22.0% | 2.7% | 0.2% | 0.0% | 35.0% | 3.7% | 1.3 | 4.8 | 8.1% | 0.9% |
| strong | 14600 | 91.0% | 62.5% | 20.2% | 8.3% | 8.6% | 0.4% | 0.0% | 0.0% | 22.2% | 0.8% | 0.3 | 3.6 | 2.8% | 0.4% |
| thin | 14600 | 64.0% | 25.0% | 23.3% | 15.7% | 24.2% | 9.6% | 2.0% | 0.3% | 36.3% | 4.1% | 5.0 | 3.8 | 5.4% | 0.7% |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road | Loot lost on the way home |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 to 49 | 3407 | 47.0% | 8.1% | 23.8% | 15.2% | 26.2% | 19.6% | 6.1% | 1.0% | 46.8% | 1.8% | 12.1 | 2.2 | 4.2% | 0.4% |
| 50 to 59 | 3068 | 53.7% | 14.7% | 23.5% | 15.4% | 27.1% | 17.4% | 1.5% | 0.3% | 51.5% | 9.6% | 6.9 | 3.8 | 2.2% | 1.8% |
| 60 to 69 | 6573 | 66.2% | 24.4% | 24.3% | 17.6% | 24.5% | 8.2% | 1.0% | 0.0% | 45.7% | 5.1% | 3.8 | 3.4 | 2.0% | 0.9% |
| 70 to 79 | 6635 | 71.6% | 33.0% | 23.5% | 15.1% | 26.3% | 1.6% | 0.5% | 0.0% | 33.9% | 3.9% | 1.3 | 3.9 | 4.7% | 0.8% |
| 80 to 89 | 11291 | 75.8% | 39.1% | 22.3% | 14.3% | 23.3% | 0.9% | 0.0% | 0.0% | 23.0% | 1.7% | 0.3 | 3.2 | 10.7% | 0.4% |
| 90 to 99 | 7939 | 86.5% | 49.5% | 22.7% | 14.3% | 12.6% | 0.9% | 0.0% | 0.0% | 20.0% | 1.8% | 0.6 | 4.1 | 8.4% | 0.7% |
| 100 to 109 | 3999 | 97.8% | 63.1% | 24.5% | 10.2% | 2.2% | 0.0% | 0.0% | 0.0% | 27.4% | 1.0% | 0.1 | 5.2 | 0.0% | 0.4% |
| 110 to 119 | 3599 | 99.2% | 74.1% | 23.1% | 2.0% | 0.8% | 0.0% | 0.0% | 0.0% | 18.4% | 0.3% | 0.1 | 4.7 | 0.0% | 0.5% |
| 120 to 129 | 3890 | 98.3% | 81.4% | 15.8% | 1.0% | 1.7% | 0.0% | 0.0% | 0.0% | 22.9% | 0.1% | 0.0 | 5.2 | 0.0% | 0.3% |
| 130 to 139 | 917 | 100.0% | 94.9% | 4.1% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 54.0% | 0.3% | 0.0 | 6.3 | 0.0% | 0.3% |
| 140 to 149 | 282 | 100.0% | 99.3% | 0.7% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 7.4% | 0.4% | 0.0 | 5.1 | 0.0% | 0.4% |
| 150 to 159 | 400 | 100.0% | 99.0% | 1.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0 | 1.0 | 0.0% | 0.0% |

