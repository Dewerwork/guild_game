# Plot Content: Requirements for the Game

Draft 1, 6 December 2026. What the game needs to load and play the output of the Campaign Workbench once it has been converted to JSON: the villain, the plots (the workbench's "campaigns"), their facts, beats, ripples and finales. It was written against branch `claude/pensive-gauss-91me3q` at `13dbda7`, and comes out of the design conversation of 6 December 2026 about what makes the game fun.

Markers, as in the other requirement docs:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

---

## 1. Purpose

The fun of the game is the job: quests, money, tests, training, kit. Under it runs a story written by hand: one villain trying to destroy the town, one attempt at a time. The player notices it through the job, works out what is happening from facts on the map and in the notes, and can disrupt it. The workbench is where that story is written and tested. This document is everything the game must do to play it.

### 1.1 The design this rests on

- **DES-1 [D]** The core loop is completing quests, earning money, ordering tests, training and buying kit. The plot sits underneath and is noticed once things are rolling.
- **DES-2 [D]** The narrative is written on purpose, not generated. There is one villain. Only one plot runs at a time, and a plot is one attempt by the villain to destroy the town.
- **DES-3 [D]** The first signs show in month one and grow, and the escalation is written into each plot.
- **DES-4 [D]** A plot is built from what the villain needs (tracks). Stopping a source pushes the finale back. Every track has a fallback, so a plot can't be fully starved; a starved plot ends in a weaker finale (the undead deer).
- **DES-5 [D]** The player is left to think: facts go on the map and in the notes, and the game draws no conclusions.
- **DES-6 [D]** A plot can finish without the player ever working it out, and that is never a game over.
- **DES-7 [D]** The finale is one night: a strike with one party per known part, then waves for everything not stopped. A place that falls stays fallen until the plot is over, and a later plot may offer a way to reclaim it.
- **DES-8 [D]** The villain and the agents can come to the guild. They never post quests; they come to show the clerk they aren't safe, leave in a way that works without anyone stopping them, and the clerk can let them go or send someone after them.
- **DES-9 [D]** Agents are mini-bosses, usually dealt with inside one plot, who can spill into a later one.
- **DES-10 [D]** Plots compound and the villain learns.
- **DES-11 [D]** Catching or killing the villain is the endgame.

## 2. Constraints carried over

- **CON-1 [D]** Content is added without code changes. No plot, beat, fact, villain, agent, place or flag id appears in `sim/` or `ui/` (`tests/test_no_content_ids.gd`).
- **CON-2 [D]** Information is incomplete, never false. A fact the clerk learns is true when learned; it can go stale.
- **CON-3** The screen sees only what the clerk knows and public fields (architecture §2.1). Plot state, track values, routes, the villain's awareness and unknown facts are hidden fields, covered by the scramble test.
- **CON-4** The same seed and the same actions give the same game. Plots take their own random stream.
- **CON-5** Every new variable declares its field kind, is saved by the generic serializer, and survives the round-trip test. The save format version goes up once for this work.
- **CON-6** Every new folder is checked by `GameData.validate()`, with messages an author can act on.
- **CON-7** No loop of declarations reaches `Simulation` (architecture §6).
- **CON-8** The performance budgets in architecture §6 hold with a plot running.

## 3. Names

- **NAM-1 [P]** In the code, "campaign" already means one playthrough (`calendar.months_in_campaign`). The workbench's "campaign" is called a **plot** in the game: `data/plots/`, `Plot`, `plot_id`. The export renames it; the workbench can keep its word or change it.
- **NAM-2 [P]** The workbench's sample agent is named Edda Quill, which is a hand-written adventurer. The sample is renamed before anything is exported. The validator refuses an agent or villain whose name or id matches anyone in `data/cast/`, `data/staff/` or `data/townsfolk/`.
- **NAM-3 [P]** The quest field `threat`, reserved and unread today, is replaced by `plot`, `beat` and `slip` on quests made from plots. The old `docs/content/threat.md` shape (a list of quests and a final quest) is retired.
- **NAM-4 [P]** `Lessons` in the code already means the tutorial week's lessons (`sim/lessons.gd`). The villain's lessons are called **villain lessons** in the game (`villain_lessons` in records, no `Lessons` class).

## 4. The export

The workbench writes YAML. The game reads JSON. The workbench does the conversion.

- **EXP-1 [P]** `python workbench.py --export <path to the game repo>` writes the game's files. It refuses to export while the workbench's checks report any problem, and lists them.
- **EXP-2 [P]** Layout, one record per file as elsewhere in `data/`:

```
data/villains/<id>.json              the villain, with its facts and agents
data/plots/<id>/plot.json            the plot: tracks, routes, stages, start, tells
data/plots/<id>/facts.json           plot-scope facts
data/plots/<id>/beats/<id>.json      one beat each, with its beat-scope facts
data/plots/<id>/ripples/<id>.json    one ripple each
data/plots/<id>/finale.json          the finale
```

- **EXP-3 [P]** Every file carries `"format": 1`. The game refuses a newer format with a clear message, and the validator names the file.
- **EXP-4 [P]** Output is stable: keys in schema order, every field written (defaults included, unlike the pruned YAML), lists in authored order, two-space indent, a final newline. Exporting twice with no change changes no file, so git diffs show only real edits.
- **EXP-5 [P]** Writer-only fields (`purpose`, `notes`, `plan`, beat `stage`, `loudness`) are exported under `"writer"` and never read by the rules. The inspector may show them.
- **EXP-6 [P]** Money is written in copper as a whole number, days as whole numbers (recon's half day becomes `0` = same day), and ranks as letters, as in today's quest files.
- **EXP-7 [P]** Ids are checked against the game's content on export when a game path is given: clients and townsfolk against `data/townsfolk/`, places against `data/places/`, tags against `data/classes.json`, skills against the field skills, conditions against `data/conditions.json`.

## 5. Loading and checking

- **LOD-1** `GameData` loads `data/villains/` and `data/plots/` like the other one-record-per-file folders. Files are read-only after load.
- **LOD-2** `GameData.validate()` repeats the workbench's checks, so a hand-edited JSON file is caught too:
  - every reference resolves: facts (in scope), flags (set somewhere), tracks, routes, agents, waves, places, lessons, clients, places in town;
  - each track has exactly one fallback route, and that fallback can fill (passive growth or beats);
  - every key fact has at least two ways to be found;
  - every quest slip has all eight bands and a debrief in parts (four endings, two or three harms, its concern and what should happen next), every finale part text for all four results, every finale result its text;
  - visit scenes have no broken `next`, and every visit has an exit and at least one chase result;
  - ripples have a route, a fact and all three clarity levels for each surface they use.
- **LOD-3 [P]** Content that names a system not built yet (a recon check before custom quests exist, a road before roads exist) loads, and is listed by `GameData.warnings()` with what it waits for, as staff beats with `waits_for` are today.
- **LOD-4 [P]** With no files in `data/plots/`, the game plays exactly as today: the golden masters do not change.

## 6. World state

New World tables, each written by one owner (architecture §2.1). Hidden unless marked public.

| Table | Holds | Owner |
| --- | --- | --- |
| **World flags** | Guild-wide story flags, each with the day it was set. Separate from each person's flags. | Plots |
| **Plot state** | The running plot, its start day, each track's value and its amounts by route, each track's active route and the day it changed, the beats scheduled, fired and resolved (with their bands), the variant groups used, the current stage. | Plots |
| **Plot history** | Each finished plot: its result, the places lost, the flags it set, the lessons it triggered. Public once the plot ends. | Plots |
| **Villain state** | Awareness of the guild, lessons learned, each agent's status (unseen, active, caught, dead, gone), the hunt's state. | Plots |
| **Place state** | Fallen places, with the plot that took them. Public. | Town |

- **WLD-1 [P]** Facts the clerk has learned are clerk records (section 8), not World state.
- **WLD-2 [P]** Every change to these tables writes an event to the Journal (section 14).

## 7. The plot runner

A new area, `sim/plots.gd`, run by the clock.

### 7.1 Starting a plot

- **RUN-1 [P]** The first plot is one with no `start.after`. It starts on day 1, but no beat may appear before the tutorial week ends (onboarding is week 1 and must stay as curated). A beat whose day range falls in week 1 slides to day 8 onward, keeping its spread. (The sample's Hollin beat, days 6 to 10, would become days 8 to 12.)
- **RUN-2 [D]** Only one plot runs at a time.
- **RUN-3 [D]** The next plot is the one whose `start.after` names the plot just ended (if several, the first whose prerequisites hold). It starts after the base gap plus every matching modifier: result, flags and awareness. **Worse** means it starts with each track that percentage full, the amounts given to its first route.
- **RUN-4 [P]** If no plot follows, no plot runs. The hunt (section 13) can still open.

### 7.2 Each day and each week

- **RUN-5** Each day, each track's active route is the first route, in order, that no world flag blocks. After `deadline_day` (counted from the plot's start), or when every other route is blocked, the fallback is active. A change of route writes an event.
- **RUN-6 [D]** At the week's end, the active route of each track adds its passive growth. Only routes with growth grow on their own.
- **RUN-7** Progress is the average over tracks of value ÷ threshold, each capped at 1. The stage is the last whose `from_pct` progress has reached. A change of stage writes an event and applies the stage's world effects (section 7.4).
- **RUN-8** A beat appears when all of these hold:
  - its day has come: a day drawn once from its range, counted from the plot's start, or from the day `appear.after_flag` was set, or from the day progress reached `at_progress_pct`;
  - its prerequisites hold (world flags `requires` all set, `excludes` none);
  - its route, if it names one, is the active route of its track;
  - no other beat of its variant group has appeared (the lowest `priority` wins when several are ready the same day);
  - for a visit, its awareness and flag triggers hold.

  A beat whose day has passed waits until the rest holds. A beat never appears twice.
- **RUN-9** A quest beat's slips become quests (section 9). If no slip of a beat has been dispatched when `window_days` runs out, each unsent slip resolves as **ignored**.
- **RUN-10** When every track has reached its threshold, the finale is set (section 12). No new beat appears after that.

### 7.3 Results

- **RUN-11** A band's result is applied when its quest resolves (when the debrief is given, for a returning party; on the day the client hears, for a quest completed by a party that never came home):
  - world flags set (with the day);
  - track changes, given to the beat's route when the route belongs to that track, otherwise to the track's active route; a track never falls below 0;
  - villain awareness;
  - standing (section 7.4);
  - world effects;
  - aftermath.
- **RUN-12 [P]** Awareness reactions in the villain record fire once each, when awareness first reaches their level. Until reactions are structured (section 16), they are written to the inspector only.

### 7.4 Effects the plot has on the world

The workbench writes world effects, stage effects and aftermath as prose today. The game needs them structured (section 16, WB-6). Once they are, the plot area applies:

- **EFF-1 [P]** Road danger: `{"road": id, "danger": +n}` (needs roads, quest resolution Q7).
- **EFF-2 [P]** Prices: `{"item" or "kind": id, "percent": n}` at the market.
- **EFF-3 [P]** Quest mix: weights on quest tags or places for the intake pool while the stage lasts, so more undead postings come in the late stage.
- **EFF-4 [P]** Standing: `{"group": "town" | place id | townsperson id, "by": n}`, read by the guild standing in town once it exists; until then, by clients' view of the guild (`sim/repute.gd`).
- **EFF-5 [P]** Postings: a beat or quest id to bring to the desk, after a delay.
- **EFF-6 [P]** Notices: a line in the morning notices, and the hall mood's lines for the stage go into what is overheard.

## 8. Facts and what the clerk knows

- **FCT-1 [D]** One fact template at three scopes: villain (calling cards, dossier), plot (tells, threads, warnings), beat.
- **FCT-2** A fact is learned as a clerk record: the fact id, how (`heard` from a client, `report` from recon or a debrief, `saw` at a visit, `file` from an appraisal), from whom, the day, and its confidence. Facts are never learned silently.
- **FCT-3 [D]** Confidence has the regional map's four levels: hearsay, likely, reported, confirmed. A fact heard from two different sources goes up one level (hearsay to likely); reported from two different sources becomes confirmed. Each way of learning names its level in content.
- **FCT-4 [D]** Facts land on the clerk's map (`lands: map`, at `place`), in the field notes (`lands: notes`), or both. The game draws no conclusions from them.
- **FCT-5 [P]** Until the clerk's map and field notes are built, facts go to a **case notes** page in the clerk's journal: grouped by place, each with its confidence, source and age, in the paperwork style. That page becomes the field notes and the map's markers when those land.
- **FCT-6 [P]** A fact with `stale_after` is marked stale (struck through, still readable) once its flag is set.
- **FCT-7** Unknown facts never reach a view: the scramble test covers fact texts.
- **FCT-8 [P]** The rules ask only "does the clerk know fact X" (at any confidence) for disruption conditions, follow-up questions and finale parts. Confidence changes what the clerk sees, not what the rules allow.

## 9. Quest beats at the desk

### 9.1 Making the quest

- **QST-1** Each slip becomes a `Quest`. From the slip: title, client, client text, claimed rank, place. From the truth: true rank, tags (visible tags are the true tags that aren't hazards; the hazards' tags are the hidden hazards), party size, work days, retrieval. From the export: reward, deadline, distance (section 16).
- **QST-2** The quest carries `plot`, `beat` and `slip` ids, hidden.
- **QST-3 [D]** One beat can make more than one quest; each is dispatched and resolved on its own.
- **QST-4** Entry:
  - **posted:** the client arrives at the desk on the beat's day, as clients do today;
  - **observed [P]:** until the regional map exists, the beat becomes posted the first time the clerk learns any of its facts, or a party returns from its place;
  - **ripple only:** it never becomes a quest; its facts are found only through ripples and visits.
- **QST-5 [P]** Hidden hazards use the existing debrief rules for owning up (`hazards_reported`), and the slip's hazards also name a revealing fact (once quest resolution Q4 is built, that fact feeds discovery).

### 9.2 The written interview

- **INT-1** The intake conversation runs the slip's own questions beside the shared graph: greeting, fee and haggling stay as they are; the question sheet gains the slip's questions.
- **INT-2 [D]** A question with nothing in "opens after" is on the sheet from the start. Otherwise it opens when any (or all, as set) of its listed questions have been asked or facts are known. Questions not yet open aren't shown.
- **INT-3 [D]** Each question costs its patience cost; the client's patience is the slip's.
- **INT-4 [D]** Mood answers are optional per question. The mood is the existing approach (warm, businesslike, pressing); a question with no answer for the mood uses its default.
- **INT-5** A question marked as a lie uses the lie system as built: the lie markers by the clerk's rank, resistance by charisma. The client gives the truth (and its fact) when the mood is pressing and the question allows it, or when the clerk already knows the named fact.
- **INT-6** An answer that reveals a fact records it at the question's confidence (section 8).
- **INT-7** Transcripts are kept as interviews are today, and let go at the day's end.

### 9.3 Recon

Recon is a custom quest aimed at a posted slip (regional-map requirements, custom missions).

- **REC-1 [D]** Recon is quick: each type has its own days away from the slip (scout and ask around back the same day by default).
- **REC-2** The clerk picks a slip, a recon type (scout, watch, ask around, sample, follow) and a party. The trip uses the slip's distance. The desk budget pays, as custom quests are paid.
- **REC-3** Each of the slip's checks for that type reveals its fact when the party's pooled skill (POL-2) reaches its level; level 0 always reveals. Facts arrive at **reported** in the recon's debrief.
- **REC-4** The party is spotted with the slip's exposure chance, less 10 points per pooled Stealth point. Spotted sets the slip's exposure flags, adds 1 to awareness, and the debrief says so.
- **REC-5 [P]** Recon parties travel and come home like quests (the travel and return layers, when built), so recon can go wrong on the road.
- **REC-6 [P]** Recon waits for custom quests. Until then, recon checks load with a warning (LOD-3).

### 9.4 Results

- **RES-1** The band comes from the main layer's tier and the disruption condition:

| Tier | Condition met | Condition not met |
| --- | --- | --- |
| Triumph, Clean success | Disrupted | Hollow |
| Costly success | Costly, disrupted | Costly, hollow |
| Retreat, Bad failure | Repelled | Repelled |
| Disaster, Wipe-out | Loud failure | Loud failure |

  Failing the travel layer gives **turned back** (once Q2 exists; until then never). An unsent slip whose window closes is **ignored**.
- **RES-2 [D]** Costly is split into costly-disrupted and costly-hollow.
- **RES-3 [P]** The disruption condition is judged at dispatch for facts (the clerk briefs the party with what is known) and at resolution for tags covered (the party's coverage) and items brought back (a retrieval quest's item reaching the guild).
- **RES-4** An empty condition means every success disrupts.

### 9.5 The debrief

- **DEB-1 [D]** A plot quest's debrief is built from parts in place of the generic gist (decided 8 December 2026; it replaces a block of text for the way there, the work and the way home in each band): which job and how it ended, from the slip's four endings; what it cost the party, said by the game from who was hurt, using one of the slip's harm phrases; what is wrong, if anything; the answers given when asked (DEB-3); and what should happen next. A death is said first.
- **DEB-2 [D]** On a hollow result, the party says the slip's unfinished concern, plainly, so the player is told a disruption condition exists. What should happen next is written for each concern as well as for a failure.
- **DEB-3** Observations:
  - the member with the highest rating in the observation's skill, at or above its level, is the one who noticed; nobody notices if no one qualifies;
  - **volunteered** lines are said with the gist;
  - **asked** observations add their topics to the debrief's questions, asked once each, as today;
  - the line is the member's temperament version if written, else the default;
  - the fact is recorded at reported, from that member.
- **DEB-4 [P]** A member who would hold back (`tells_true`, honesty) may keep a volunteered observation back until asked, as hazards are today.
- **DEB-5** Loot from the band joins the party's loot and goes through haggling as today. Evidence and plot items are not sold by default. Appraising an item with a fact in the Magic Room records the fact at confirmed.
- **DEB-6** The band's flags, track changes, awareness, standing, effects and aftermath are applied (RUN-11).

## 10. Visits to the guild

- **VIS-1 [D]** A visit beat brings the villain or an agent to the desk. They never post a quest.
- **VIS-2 [P]** The visitor is a person the hall can show: the villain and each agent get a portrait and a sprite, and a record the conversation engine can speak as. They walk in through the door like a client, and only the clerk deals with them.
- **VIS-3** The scene plays in the talk view: lines by speaker (visitor, clerk, narration), choices for the clerk where written, each choice able to reveal a fact (at reported, how `saw`) and set flags. A line without choices goes to its `next`, or to the exit.
- **VIS-4 [P]** A visit uses one candle, like a client.
- **VIS-5 [D]** The exit always works if nobody stops them. Then the clerk chooses:
  - **let them go:** the let-go text and flags;
  - **send someone after them:** the clerk picks one adventurer **in the hall at that moment**.
- **VIS-6** The chase margin is the sum, over what the chase tests, of the pursuer's rating minus the level, plus a luck roll of −2 to +2 from the plot stream. The first result, best first, whose minimum margin is reached is used: its text, harm to the pursuer (hurt, badly hurt, dead, through the existing conditions and death paperwork), fact, dropped item (to the counter), flags and track change. The chase's own flags are set whatever the result.
- **VIS-7 [D]** The villain is never caught at a visit. An agent can be (a result that sets the agent's status to caught).
- **VIS-8 [P]** A caught agent is held by the watch and can be questioned once, as a written scene in the agent's record (`if_caught`), which can give dossier facts. Until written as a scene, the agent's `if_caught` facts are recorded at reported.
- **VIS-9** Lessons remember chases (a chase's flags can be a lesson's condition).

## 11. Ripples

- **RIP-1 [D]** A ripple is active only while its route is the active route of its track (fallback ripples start when the fallback opens), within its progress range, and while its flags hold.
- **RIP-2** Each week, the plot area counts the active ripples not used up (max times) or cooling down. The stage's cap says how many are placed that week, chosen by weight on the plot stream.
- **RIP-3 [D]** Pressure is active ÷ cap. Up to 1 the ripples placed are **faint**, over 1 up to 2 **clear**, over 2 **plain**. More pressure means clearer clues, not more of them.
- **RIP-4** A placed ripple attaches to the next ordinary quest posted that matches its `attach` (quest type, tag, place, road or client), or, for gossip and notices, to the hall or the morning. If nothing matches within the week, it lapses without counting as used.
- **RIP-5** Its surfaces at the chosen clarity:
  - **debrief line:** an observation on that quest's debrief (section 9.5);
  - **interview question [D]:** an extra question on that quest's client's sheet;
  - **loot:** an item added to that quest's loot, carrying the fact (found by appraisal);
  - **gossip:** a line overheard in the hall (the overheard talk), as hearsay;
  - **notice:** a line in the morning notices.
- **RIP-6** Facts from ripples are recorded at the clarity's confidence: faint is hearsay, clear likely, plain reported (the sources rule in FCT-3 still applies).
- **RIP-7** A ripple's track nudge is applied when it is placed.

## 12. The finale

### 12.1 The night is set

- **FIN-1** When the tracks are full, the finale is set for a night: the warning facts the clerk knows give the most days' warning, and the night is that many days later. With no warning fact known, it is the coming night.
- **FIN-2 [P]** When a warning fact is known, the morning the finale is set brings a notice ("Whatever is coming, it comes on the new moon"). The clerk is not told the plot is ending, only what the fact says.
- **FIN-3** The parts are composed that day, the way the workbench does:
  - a part is removed if any of its removing flags is set;
  - the track's main source (the route that gave it the most) picks the composition: rank shift and tags added or removed;
  - one rank more per overflow step over the threshold;
  - one rank less per weakening flag set;
  - it is on the strike slip if the clerk knows any of its revealing facts.

### 12.2 The strike

- **FIN-4 [D]** The strike slip lists the known parts, and the clerk assigns one party to each, all dispatched that evening. A party can take only one part.
- **FIN-5 [P]** A strike part resolves through the main layer only: fit from the part's rank, tags and hazards against the party, as a quest; the four results map from the tiers (Triumph and Clean success: won; Costly: costly; Retreat and Bad failure: lost; Disaster and Wipe-out: disaster), with harm as for quests.
- **FIN-6** A part won or costly is over. A part lost, not assigned or not known comes in its wave.

### 12.3 The waves

- **FIN-7 [D]** The waves are one long night, without candles. The night screen plays each wave in order: its text, its parts and the places they hit.
- **FIN-8** For each wave the clerk sends someone to each part: any party not out of the fight (hurt parties fight one rank down), and the helpers available (the watch, volunteers, a coworker's party, each once per wave, when their flags hold).
- **FIN-9** A part lost, met with disaster or met by nobody takes its place.
- **FIN-10 [D]** A fallen place stays fallen until the plot is over: what the place's record loses (activities, its people's work, its postings) is gone for the rest of that plot, and its people may move, be hurt or die as the record says.
- **FIN-11 [D]** A later plot may offer to reclaim a fallen place, written as a beat that clears its fallen state.

### 12.4 The morning after

- **FIN-12** The result is saved, damaged or devastated, by places lost against the result's limits. Its text is the morning's notice and debrief. Its flags are set, its lessons triggered, its awareness applied.
- **FIN-13 [D]** No result ends the game. The town carries its losses, deaths go through the usual notices, and play goes on.
- **FIN-14** The plot ends: plot history is written, the gap to the next plot starts (RUN-3).

## 13. The villain across plots

- **VIL-1** The villain record is loaded once. Its calling cards are villain-scope facts, which any plot's content may reveal.
- **VIL-2 [D]** Lessons: at each plot's end, every lesson whose result and flags match is triggered, sets its flags, and is remembered. Plots answer lessons through their prerequisites (a plot that `answers_lessons` can require their flags).
- **VIL-3** Carry-over: awareness keeps its percentage into the next plot; agents still active may appear in later plots that name them, if the villain allows it.
- **VIL-4 [D]** The hunt opens when the clerk knows every fact the villain's hunt needs. It is a plot like any other, with the guild striking first, and its finale's results are the villain's endings (caught, killed, escaped). Escaped means a later plot.
- **VIL-5 [P]** After the villain is caught or killed, no more plots start, and the game goes on without them (the post-game waits).

## 14. Events, inspector and debugging

- **EVT-1** New event types, as data in `data/events/`: plot started, route changed, stage changed, beat appeared, beat resolved (with band), ripple placed, visit, chase, finale set, part resolved, place fell, plot ended, lesson learned. Each marks its hidden facts (everything about tracks and routes is hidden from the clerk).
- **EVT-2 [P]** The inspector shows the running plot for the writer: tracks and their sources, active routes, stage, beats fired and pending, awareness, which facts the clerk knows. It is off in normal play.
- **EVT-3 [P]** A debug action skips a plot forward, sets a flag, or forces a beat's band, for testing in the game as the workbench does.

## 15. Screens

In the paperwork style, with no computer-interface elements (UI direction, 3 December 2026).

- **SCR-1** The question sheet shows the slip's open questions, with patience costs over 1 marked.
- **SCR-2** The debrief shows its parts in order, volunteered lines, and the ask-about topics among the debrief's questions.
- **SCR-3** Case notes (FCT-5), and later the field notes and the clerk's map, show facts with confidence, source and age.
- **SCR-4** The visit uses the talk split view; the chase choice is a slip on the counter naming who is in the hall.
- **SCR-5** The strike slip is a form with one line per known part and a party written against each.
- **SCR-6** The finale night is its own screen: the town's places, the waves arriving, the parties and helpers to send, the places falling.
- **SCR-7** The morning after is a written notice, then the hall as it now is.

## 16. Changes the workbench needs

The game can't use some of the template as written today.

- **WB-1** Slip: `distance_days` (until roads exist), `reward` in copper as a number, `deadline_days` as a number or none.
- **WB-2** Slip: `rumours` (tag → line), kept beside the written interview, since the intake graph uses them.
- **WB-3** Slip and finale places: `place` as a place id from `data/places/`, with the described place kept as text.
- **WB-4** Slip truth: mark which tags show on the slip, or derive visible tags as the true tags that aren't hazards (QST-1). The export does the second unless told otherwise.
- **WB-5** Recon days as whole days, `0` meaning the same day (EXP-6).
- **WB-6** Structured effects (EFF-1 to EFF-6) for band world effects, aftermath, stage world effects and hall mood lines, keeping the prose beside them for the writer.
- **WB-7** Villain and agents: portrait and sprite ids (VIS-2), and the caught-agent questioning scene (VIS-8).
- **WB-8** Plot: no beat day inside the tutorial week (RUN-1), checked by the workbench.
- **WB-9** Rename the sample agent (NAM-2), and check names against the game's content when a game path is set (EXP-7).
- **WB-10** The export command (section 4).

## 17. Build order

Each stage ships on its own with the game playable, and with no plot files the golden masters are unchanged.

| # | Stage | Needs | Gives |
| --- | --- | --- | --- |
| P1 | **Loading and validation.** The export, `data/villains/` and `data/plots/` loaded and checked; the sample plot as a test fixture. | Workbench WB-1 to WB-5, WB-9, WB-10 | Content the game can read |
| P2 | **World flags, plot state and the runner.** Tracks, routes, fallback, stages, beats appearing and resolving as ignored; plot history, the gap and the next plot; save and load. | P1 | The plot runs underneath, invisibly |
| P3 | **Plot quests at the desk.** Slips as quests, bands and the disruption condition, written debriefs and observations, track changes and flags; case notes. | P2; works on today's single roll, and takes the travel layer when Q2 lands | The plot is playable through ordinary quests |
| P4 | **The written interview.** Slip questions in the intake, follow-ups, mood answers, lies. | P3 | The client side of discovery |
| P5 | **Ripples.** Placing, pressure and clarity, all five surfaces. | P3, P4 | Clues in ordinary work |
| P6 | **Visits and chases.** Visitor people, scenes, exits, chases, caught agents. | P2, portraits | The villain at the door |
| P7 | **The finale.** Composition, the strike slip, the night screen, waves and helpers, fallen places, the morning after. | P3; fallen places need the town's place records | The climax |
| P8 | **The villain across plots.** Lessons, carry-over, returning agents, the hunt and the endings. | P7 | Compounding plots and the endgame |
| P9 | **Recon.** | Custom quests | Scouting a slip |
| P10 | **World effects.** Road danger, prices, quest mix, standing. | WB-6; roads (Q7), standing in town | The town feels the plot |
| P11 | **The clerk's map and field notes.** Case notes move to them. | Regional map | Facts in place |

## 18. Tests

- **TST-1** Validation: each check in LOD-2 has a failing fixture with its message.
- **TST-2** The golden masters are unchanged with no plot files (LOD-4).
- **TST-3** A golden plot: the sample plot played by the random player for a full year, with its own trace.
- **TST-4** Round trip: save and load mid-plot, mid-finale night and between plots give the same game.
- **TST-5** Scramble: randomising tracks, routes, awareness and unknown facts changes no view.
- **TST-6** No content ids: the plot area names no plot, beat, fact, flag or agent.
- **TST-7** The runner's rules each have a unit test: route choice and fallback, deadline, variant groups, windows and ignored, band mapping, chase margins, ripple pressure, finale composition, result limits, the gap and its modifiers.
- **TST-8** The workbench's simulation and the game's runner agree: for the sample plot with forced bands, both give the same routes, stages, finale day and parts.
- **TST-9** The bench budgets hold at scale with a plot running (CON-8).

## 19. Open questions

1. Is **plot** the right name in the game (NAM-1)?
2. Should plot beats wait for the end of the tutorial week (RUN-1), or should the first faint sign show in week 1 as part of the tutorial?
3. Is the disruption condition's fact check at dispatch (RES-3), so the clerk must know before sending, or at the debrief?
4. Does a visit use a candle (VIS-4)?
5. Can a caught agent be questioned at the desk, at the watch house, or not at all (VIS-8)?
6. Do strike parts use the travel and return layers once they exist, or only the main layer (FIN-5)?
7. Who can be called on in the waves when the caseload runs out: the watch, volunteers, coworkers' parties, and anyone else? Are coworkers' parties tied to the clerk's standing with the other desks?
8. After the villain is caught or killed, does the game go on with no plots, or end with an epilogue (VIL-5)?
