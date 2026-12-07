# Balance report: today

Written by `tools/balance.gd` with `godot --headless -s tools/balance.gd --path . -- --rules today --runs 200 --kit none --cohesion 0 --seed 1`.

Roster: 18 adventurers (the starting six and the twelve cast, from their sheets) at their true rank. No relations; chemistry and talents from the sheets only. Quests: 73 (the board's and the tutorial week's). 200 runs for each party, each with its own roll.

Parties, built by fixed rules for each quest. "Nearest" counts the parties that could not meet the rules exactly and are the closest the roster can make.

| Kind | Rule | Parties | Nearest |
| --- | --- | --- | --- |
| fair | mean rank equal to the quest's, every visible tag covered, the slip's size | 73 | 10 |
| weak | as fair, one rank short | 41 | 4 |
| strong | as fair, one rank over | 73 | 18 |
| thin | as fair, but one visible tag uncovered | 73 | 5 |

Hurt and Badly hurt are the share of dispatches where at least one member came home hurt (or badly hurt), and badly hurt. Deaths are per 100 dispatches. Days away count only parties that came home. Turned back on the road needs the layers (Q2).

## today, kit none, chemistry 0

### By party kind

| Kind | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fair | 14600 | 76.4% | 31.2% | 25.1% | 20.2% | 18.2% | 5.3% | 0.2% | 0.0% | 46.1% | 9.4% | 1.6 | 4.5 | n/a |
| weak | 8200 | 58.7% | 15.9% | 24.6% | 18.2% | 21.9% | 16.6% | 2.8% | 0.0% | 60.2% | 20.8% | 7.3 | 6.1 | n/a |
| strong | 14600 | 88.7% | 45.0% | 24.9% | 18.9% | 11.0% | 0.3% | 0.0% | 0.0% | 37.1% | 4.2% | 0.0 | 4.3 | n/a |
| thin | 14600 | 59.1% | 15.5% | 25.2% | 18.5% | 20.8% | 18.0% | 2.1% | 0.0% | 57.2% | 20.7% | 6.4 | 4.7 | n/a |

### By fit band, every kind

| Fit | Dispatches | Completed | Triumph | Clean | Costly | Retreat | Bad failure | Disaster | Wipe-out | Hurt | Badly hurt | Deaths per 100 | Days away | Turned back on the road |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 to 39 | 200 | 37.5% | 0.0% | 19.0% | 18.5% | 29.0% | 18.5% | 15.0% | 0.0% | 81.0% | 33.5% | 20.0 | 5.8 | n/a |
| 40 to 49 | 3600 | 47.3% | 4.9% | 25.0% | 17.5% | 22.1% | 19.4% | 11.1% | 0.0% | 63.1% | 25.8% | 16.8 | 6.4 | n/a |
| 50 to 59 | 11800 | 57.9% | 14.4% | 24.6% | 18.9% | 21.2% | 19.8% | 1.0% | 0.0% | 60.1% | 21.9% | 6.0 | 4.6 | n/a |
| 60 to 69 | 12400 | 67.3% | 23.0% | 25.3% | 19.0% | 20.2% | 12.5% | 0.0% | 0.0% | 52.9% | 15.4% | 3.0 | 5.0 | n/a |
| 70 to 79 | 10600 | 79.3% | 33.9% | 25.4% | 20.0% | 19.0% | 1.7% | 0.0% | 0.0% | 44.1% | 6.7% | 0.4 | 4.3 | n/a |
| 80 to 89 | 8600 | 87.3% | 43.7% | 24.9% | 18.6% | 12.7% | 0.0% | 0.0% | 0.0% | 34.6% | 3.7% | 0.0 | 4.0 | n/a |
| 90 to 99 | 4800 | 97.4% | 53.9% | 24.6% | 18.9% | 2.6% | 0.0% | 0.0% | 0.0% | 35.1% | 4.1% | 0.0 | 5.5 | n/a |

