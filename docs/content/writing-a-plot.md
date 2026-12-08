# Writing a plot

A plot is one of the villain's schemes, running underneath the ordinary job. The villain needs things (its tracks); it has ways to get them (routes); it makes progress week by week, and the clerk's jobs set it back or let it run. When it has all it needs, the plot comes to its finale. Then, after a gap, the next plot begins.

The plots are written in the Campaign Workbench and exported into the game. This page is for the writer reading an export, mending one by hand, or watching a plot run.

## The files

```
data/villains/<id>.json              the villain: villain.md
data/plots/<id>/plot.json            the plot: plot.md
data/plots/<id>/facts.json           its facts: plot.md
data/plots/<id>/beats/<id>.json      one beat each: beat.md
data/plots/<id>/ripples/<id>.json    one ripple each: ripple.md
data/plots/<id>/finale.json          its finale: finale.md
```

Every file is one JSON object carrying `"format": 1`, named by the id inside it. A file of a newer format leaves its whole plot out until the game is updated, since a plot with a piece missing could not run. Files the writer is still working on carry `"draft": true`. Anything under `"writer"` is the workbench's notes and is never read by the rules.

## What plays today

The plot system is built in stages. Each stage that lands takes its part out of the "Waiting" warnings.

| Stage | What it adds |
| --- | --- |
| P1 (built) | The files are read and checked. Nothing plays |
| P2 | The plot runs unseen: tracks fill, routes change, beats appear, windows close, the finale is set and a stand-in night ends it, and the next plot starts. Only the F3 inspector shows it |
| P3 | Plot quests at the desk: slips posted, sent, and debriefed with their band's text |
| P4 | The written interview |
| P5 | Ripples |
| P6 | Visits and chases |
| P7 | The finale's strike, waves and night |
| P8 | The villain across plots: lessons and the hunt |
| P9, P10 | Recon; world effects |

## Linking beats: flags

Beats never name each other. They talk through **world flags**: a band sets a flag (`hollin_left_alone`), and anything else may read it: a route's `blocked_by`, a beat's `requires`, `excludes` or `appear.after_flag`, a finale part's `removed_by` or `weakened_by`, the next plot's `start`. A flag that is read but set by nothing is a problem, so a typo is caught.

Flags are set by a band, a visit choice, a let-go, a chase or one of its results, a recon that is seen, a finale result, or a villain lesson.

## The eight bands

Every slip says what follows each way its job can end:

| Band | When |
| --- | --- |
| `disrupted` | The party undid the villain's work |
| `costly_disrupted` | Undid it, at a cost |
| `hollow` | Did the job they were sent for, but the villain's work went on |
| `costly_hollow` | The same, at a cost |
| `repelled` | Driven off |
| `loud_failure` | Failed, and everyone heard |
| `turned_back` | Never got there: the road turned them back |
| `ignored` | Nobody went before the window closed |

A band's `tracks` moves the villain's tracks (below 0 sets it back), its `flags` are set, and its `awareness` is added to how aware the villain is of the guild (a percentage). `ignored` is the band that plays first: from P2, a slip nobody takes is resolved as ignored when its beat's window closes.

## Ids

Ids are lower case letters, digits and underscores. Make them specific: `hollin_graves_salted`, not `salted`; `cold_marks`, not `marks`. The code never names a plot's content, and `tests/test_no_content_ids.gd` fails if an id from a plot matches a word the code uses, so a short common id may need renaming.

## Checking your work

The game checks every villain and plot file when it starts, and says what is wrong in plain words, each starting with where: `Plot barrow_rising, beat hollin_graves, slip graves: ...`. To check without starting the game, from the project folder:

```
godot --headless -d -s addons/gut/gut_cmdln.gd --path . -gselect=test_data.gd
```

`GameData.warnings()` lists what is not wrong but waits: the parts of a plot whose stage is not built, a fallback route with no growth, a family name shared with someone in town, and the draft files.

The checks are in `sim/plot_checks.gd`; the sample plot the tests use is in `tests/fixtures/plot_content/`, and is a good place to see every field filled in.
