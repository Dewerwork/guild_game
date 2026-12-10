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
| P2 (built) | The plot runs unseen: tracks fill, routes change, beats appear, windows close, the finale is set and a stand-in night ends it, and the next plot starts. Only the F3 inspector shows it |
| P3 (part 1 built: the files) | Plot quests at the desk. A posted beat's slips walk in as clients before the ordinary intake, an observed beat's once the clerk learns one of its facts; the client is whoever the slip names, with the slip's patience, and pays the going rate for the rank they claim. A party's result picks the band, which sets flags, moves tracks and awareness and sets agents' status; a job can fall through; a slip nobody took is told as a notice or in the hall. The debrief is the slip's own, its asked observations join the debrief's questions, and what the party noticed goes into the clerk's case notes. Bands and the plot's set days carry hall talk; the ordinary intake keeps to the plot's `pool` days; a cause left open can be reached with a request of the guild's own. Part 1 reads and checks the fields; the rest follow |
| P4 (built) | The written interview. Every ordinary client names their patience by need. A plot client's own questions are on the question sheet under "About the job", asked in the tone the dial is set to: each opens as its gate allows, costs its patience, is asked once and answered in the client's words for the tone, and an answer that reveals a fact writes it in the case notes as heard from the client. A client who lies tells the lie, which the clerk can read once promoted, and gives the truth when asked pressingly or faced with what the clerk knows |
| P5 (built) | Ripples. Each week's end the plot places as many of its active ripples as the stage's `ripple_cap` allows, clearer the more there are. A quest ripple surfaces on the next ordinary job that matches it: a question on its client's sheet, a line at its debrief, a find in its loot. A hall ripple is a stranger's line at the counter end, a morning ripple a notice. Each teaches its fact, as sure as its clarity |
| P6 (built) | Visits and chases. A visit beat's visitor waits at the counter as a stranger; the clerk hears the scene, then lets them go or sends someone from the hall after them, and the chase's result can hurt the pursuer, drop evidence, teach a fact or catch an agent. A caught agent is questioned at the desk the next morning |
| P7 (built) | The finale. Composed the morning it is set; the guild master brings it, at the first candle when the clerk was forewarned and at dusk either way; the clerk sends a party to each part, wave by wave, and places the helpers; each part ends won, costly, lost or disaster from its defence, its flags, the party's tier and the helpers; parties come back to be sent again; a part lost takes its place and hurts its people; dawn chooses the result |
| P8 (built) | The villain across plots. At a plot's end the villain learns its lessons, whose flags later plots can wait for, and an agent who doesn't return is gone. Once the clerk knows what the hunt needs, the hunt is the next plot; its result says whether the villain is caught, killed or escapes. An agent's awareness reactions are heard in the hall |
| P9 (built) | Recon. From the request form, the clerk sends a party to find out more about a plot job on the board: they go the job's distance, spend the recon's days there, bring back the facts of the slip's checks of that kind their pooled skill reaches, and may be seen, which sets the slip's exposed flags and raises the villain's awareness |
| P10 (built) | World effects. A stage, a band or an agent's reaction can raise a road's danger, weight which jobs come in, bring a job to the desk on a set day or put a line in the morning's notices; a stage's hall mood is overheard; a band moves the view of the guild held by the town, a place's people or one townsperson. Prices wait for the market |
| P11 (built) | The clerk's map and field notes. The case notes are the field notes now, with the facts that land in the notes; a fact that lands on the map is a marker at its place, with how sure the clerk is, who said it and when. Until the regional map is drawn, the tracking book writes the map's markers out place by place |

## How the runner reads a plot

The runner (`sim/plots.gd`) works on the plot each morning before the desk opens, at each week's end, and on the finale's night. With `plots.enabled` off in `data/tuning.json` it does nothing, and a plot already running waits where it is.

- **The start.** The plot with no `start.after` starts on day 1 (or, in a game saved before it was added, the next morning). Each track starts at 0, or at its share of the threshold when the plot starts worse, on its first route.
- **Routes.** Each morning a track takes the first of its routes that no set flag blocks. Once the plot is past its `deadline_day` (counted from its start, plot day 1 being the day it starts), every track takes its fallback; with `deadline_day` 0 a track reaches its fallback only when every other route is blocked.
- **Growth.** At each week's end, the route a track is on adds its `growth`.
- **Progress and stages.** Progress is the average, over the tracks, of how full each is (no more than full), as a whole percent rounded down. The stage is the last one whose `from_pct` the highest progress so far has reached, so it never goes back.
- **Beat days.** `appear.days` is a range of plot days: days 6 to 10 of a plot starting on day 1 are days 6 to 10 of the game. With `after_flag` the range counts days after the day that flag was set; with `at_progress_pct`, days after the morning progress reached it. A range that would begin in the first week (the tutorial's) slides to begin on day 8, keeping its width, so days 6 to 10 come out as 8 to 12. The day is drawn once, from the range, and is the same every time for the same seed.
- **Appearing.** A beat appears on its day, or later, once its `requires` are set, none of its `excludes` are, its `route` (if it has one) is the route its track is on, and no beat of its `variant_group` has appeared. If two of a group are ready the same morning, the lower `priority` appears. A beat appears once. A visit also waits for its `when`; a ripple entry appears with nothing to post.
- **Windows.** A beat's window runs `window_days` from the day it appears. When it closes, each slip nobody took resolves as `ignored`: its flags are set, its track changes are made (to the beat's own route when it is on that track, otherwise to the route the track is on; never below 0), and its awareness is added. A reaction fires the first time awareness reaches its level.
- **The finale.** The morning every track is full, the finale is set and no more beats appear: for that night, or as many days later as the warning facts the clerk knows give. On the night's day, ending the day brings the guild master and the night, played at the desk wave by wave ([finale.md](finale.md), "How it plays"). A part nobody meets ends as its `defence` (lost when not written), moved a step by each `weakened_by` and `worse_by` flag set; a part lost or a disaster takes its place, which falls and stays fallen. The result is the first whose `max_places_lost` covers the places lost, and its flags, awareness and agents' statuses apply. Open slips then resolve as ignored without their track changes.
- **The next plot.** The first plot, by id, whose `start.after` names the one that ended and whose flags hold, starts the day after the finale plus its `gap_days` plus the `days` of every modifier that holds (never sooner than that next day), worse by the matching modifiers' `worse_percent` added up, at most 90. Before it is chosen the villain learns its lessons (their flags are set by then), and once the hunt is open the hunt comes first (see [villain.md](villain.md#the-hunt)).

## Watching a plot in F3

Copy a plot into `data/plots/` (the sample in `tests/fixtures/plot_content/` will do: its villain into `data/villains/`, its plot folders into `data/plots/`) and play. F3 shows the hidden values of today; F3 again shows the plot page: the plot and its day, each track with its route and what each route has added, progress and the stage with its world prose, every beat with its day and range and whether it is out, waiting (and why) or resolved (with its band's aftermath), the groups used, the flags with the days they were set, the villain's awareness and reactions, the agents, the next plot and its day, the plots that have ended and the places fallen. F3 a third time hides it. Nothing of a plot shows anywhere else until P3.

## Linking beats: flags

Beats never name each other. They talk through **world flags**: a band sets a flag (`hollin_left_alone`), and anything else may read it: a route's `blocked_by`, a beat's `requires`, `excludes` or `appear.after_flag`, a finale part's `removed_by` or `weakened_by`, the next plot's `start`. A flag that is read but set by nothing is a problem, so a typo is caught.

Flags are set by a band, a visit choice, a let-go, a chase or one of its results, a recon that is seen, a finale result, or a villain lesson.

## Lines that change

Any line a writer writes for a plot (a slip's `client_text`, an ending, a harm, a concern, a next, an observation, the ignored line, hall talk, an interview answer, a finale result) may be words, or words with variants:

```json
{"text": "I've come about the graves at Hollin.", "variants": [
  {"requires": ["hollin_left_alone"], "excludes": [], "text": "I came before, about the graves. Nobody went. Now there are more."}
]}
```

The first variant whose `requires` flags are all set and whose `excludes` flags are all unset is said; when none holds, `text` is. A variant needs a `text` and at least one flag, and its flags must be set somewhere, like any flag read. Whole beats still switch with `requires` and `excludes` on the beat; a variant is for a line that changes inside a beat that plays either way.

## The bands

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
| `fell_through` | Optional: the job was off when the party got there. Without it, falling through changes nothing in the plot |

A band's `tracks` moves the villain's tracks (below 0 sets it back), its `flags` are set, and its `awareness` is added to how aware the villain is of the guild (a percentage). `ignored` is the band that plays first: from P2, a slip nobody takes is resolved as ignored when its beat's window closes.

A band holds what the job changes, not what the party says about it. The words are the slip's `debrief`, written in parts so that it fits whoever went and whatever happened to them: its endings (the bad one by the party's temperament), two or three ways the job hurts people, what is wrong, and what should happen next. `docs/content/beat.md` has the fields and how to write them.

## The interview

A plot client is seen at the desk as any client is, and the slip's `interview.questions` are on the question sheet with the intake's own, under "About the job". The clerk asks each in the tone the dial is set to.

- **What shows.** The sheet prints a question's `prompt`, a direction ("Ask what he saw."). Asked, the transcript says "You ask what he saw.", made from its `topic`, so write the topic to follow "ask". A question is asked once.
- **When it opens.** A question with no `after_nodes` and no `after_facts` is on the sheet from the start. With `after_mode` `any`, it opens once one of the questions it names is asked or one of the facts it names is known; with `all`, once every one is. A fact counts however the clerk learned it: from another client, a party, or something appraised. Nothing hints at a question that hasn't opened, and the checks refuse one that could only open after itself.
- **What it costs.** Its `cost` in patience: one more asked pressingly, one less asked plainly of a client of discipline 60 or more, never below 1 unless it is 0. A question costing 2 or more says "(long)" on the sheet. A client who runs out of patience on a question answers it, then walks out.
- **The answer.** The client says the `warm` or `pressing` line when one is written for the tone, and `answer` otherwise; asked plainly, always `answer`. Each is a line, so it can change with the flags.
- **What it teaches.** An answer that `reveals` a fact writes it in the case notes at the question's `conf`, as heard from the client at the desk. Hearsay from a second client makes it likely.
- **Lies.** Set `lie` when the client lies: `answer`, and `warm` and `pressing` if written, are the lie, and it teaches nothing, so `reveals` stays empty. Write `truth`, a line, for when they give way, and put the fact it teaches in `truth_fact`, learned at `conf`. Set `gives_pressing` when being asked pressingly makes them give way, and `gives_fact` for a fact that makes them give way however they are asked, once the clerk knows it from anywhere; a lie needs one or both. A question is asked once, so a lie heard warmly or plainly stands, and a lie that gives way pressed never says its `pressing` line. Once the clerk is promoted, a lie shows in the transcript with an aside ("(Jory Brask answers a little too quickly.)"), and later in italics.

## Ids

Ids are lower case letters, digits and underscores. Make them specific: `hollin_graves_salted`, not `salted`; `cold_marks`, not `marks`. The code never names a plot's content, and `tests/test_no_content_ids.gd` fails if an id from a plot matches a word the code uses, so a short common id may need renaming.

## Checking your work

The game checks every villain and plot file when it starts, and says what is wrong in plain words, each starting with where: `Plot barrow_rising, beat hollin_graves, slip graves: ...`. To check without starting the game, from the project folder:

```
godot --headless -d -s addons/gut/gut_cmdln.gd --path . -gselect=test_data.gd
```

`GameData.warnings()` lists what is not wrong but waits: the parts of a plot whose stage is not built, a fallback route with no growth, a family name shared with someone in town, and the draft files.

The checks are in `sim/plot_checks.gd`; the sample plot the tests use is in `tests/fixtures/plot_content/`, and is a good place to see every field filled in.
