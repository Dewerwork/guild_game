# Balance report: today, puzzle

Written by `tools/balance.gd` with `godot --headless -s tools/balance.gd --path . -- --rules today,puzzle --runs 200 --kit none --cohesion 0 --seed 1`.

Roster: 18 adventurers (the starting six and the twelve cast, from their sheets) at their true rank. No relations; chemistry and talents from the sheets only. Quests: 73 (the board's and the tutorial week's). 200 runs for each party, each with its own roll.

Parties, built by fixed rules for each quest. "Nearest" counts the parties that could not meet the rules exactly and are the closest the roster can make.

| Kind | Rule | Parties | Nearest |
| --- | --- | --- | --- |
| fair | mean rank equal to the quest's, every visible tag covered, the slip's size | 73 | 10 |
| weak | as fair, one rank short | 41 | 4 |
| strong | as fair, one rank over | 73 | 18 |
| thin | as fair, but one visible tag uncovered | 73 | 5 |

Hurt and Badly hurt are the share of dispatches where at least one member came home hurt (or badly hurt), and badly hurt. Deaths are per 100 dispatches. Days away count only parties that came home. Turned back on the road and loot lost on the way home happen only with the layers.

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

## The dispatch puzzle

Parties made for the run, a member for each place of the slip's party size, with nothing but skill levels; every quest's lines are its default puzzle (or its own block), and the road's lines are covered too. Each stake column is the share of dispatches where a line of that stake failed. Deaths are per 100 dispatches; days away count only parties that came home.

| Kind | Rule | Dispatches | Completed | Time | Reward | Blood | Job | Hurt | Badly hurt | Deaths | Days away |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | every line covered at its level, the road's included | 14600 | 100.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.00 | 3.9 |
| thin | as fair, the first line that stakes the job one level short | 14600 | 84.6% | 1.5% | 0.0% | 0.0% | 15.4% | 0.0% | 0.0% | 0.00 | 3.9 |
| weak | as fair, a gap where the first line that stakes blood was (the job's if none) | 14600 | 84.1% | 8.6% | 0.0% | 11.5% | 12.4% | 8.1% | 8.1% | 3.42 | 4.2 |

### Targets: puzzle

The brief's targets (section 6.6), against today's rules (the roster's fair and weak parties).

| Measure | Today | Now | Target | Met |
| --- | --- | --- | --- | --- |
| Fair: completed | 77.2 | 100.0 | 100% | yes |
| Thin: completed | 77.2 | 84.6 | within 8 points of today's fair | yes |
| Weak: deaths per 100 | 6.3 | 3.4 | no more than today's weak | yes |

