# Plot Content: Requirements for the Game

Draft 2, 9 December 2026. Draft 1 was 6 December; draft 2 brings it in line with the first full plot, The Drive (the drafts in the Adventurer Guild Game project, its gap analysis and the decisions of 9 December). What the game needs to load and play the output of the Campaign Workbench once it has been converted to JSON: the villain, the plots (the workbench's "campaigns"), their facts, beats, ripples and finales. It was written against branch `claude/pensive-gauss-91me3q` at `13dbda7`, and comes out of the design conversation of 6 December 2026 about what makes the game fun.

**What changed in draft 2:** a plot can fix its night (DES-4); the finale is rewritten (DES-7, section 12); the guild master (FIN-15); "fell through" (RES-5); patience set by every quest (INT-8); temperaments on bad endings (DEB-7); a line for a party that noticed nothing (DEB-3); hall talk on a band (DEB-8); lines that change with earlier results (section 9.7); causes and second chances (section 9.6); a line when nobody takes a job (RUN-9); agent status from a band (RUN-11); the ordinary pool during a plot (RUN-13); money (EXP-6, QST-6); staff as clients (QST-1); the villain's agents reacting (VIL-6); a seven-month campaign (RUN-14).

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
- **DES-4a [P]** A plot may instead fix its night. The Drive's night is day 164 whatever the player does: stopping a horde removes its part of the finale, not the date. Written with no new code: one **clock** track that fills on the plot's night, that no band, ripple or flag can set back, with the hordes as finale parts that flags remove or weaken. DES-4's push-back holds for plots without a clock track.
- **DES-5 [D]** The player is left to think: facts go on the map and in the notes, and the game draws no conclusions.
- **DES-6 [D]** A plot can finish without the player ever working it out, and that is never a game over.
- **DES-7 [D]** The finale is one long night in waves (rewritten 9 December 2026; there is no strike). The watch holds every part; the clerk sends at most one party to each, and helpers. Parties can come back and be sent again. A place that falls stays fallen until the plot is over, and a later plot may offer a way to reclaim it. Section 12.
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
- **EXP-6 [D]** One copper is one penny: twelve to the shilling, 240 to the pound (decided 9 December 2026). What a client says about money in their own speech is their reckoning, never the reward. Money is written in copper as a whole number, days as whole numbers (recon's half day becomes `0` = same day), and ranks as letters, as in today's quest files.
- **EXP-7 [P]** Ids are checked against the game's content on export when a game path is given: clients and townsfolk against `data/townsfolk/`, places against `data/places/`, tags against `data/classes.json`, skills against the field skills, conditions against `data/conditions.json`.

## 5. Loading and checking

- **LOD-1** `GameData` loads `data/villains/` and `data/plots/` like the other one-record-per-file folders. Files are read-only after load.
- **LOD-2** `GameData.validate()` repeats the workbench's checks, so a hand-edited JSON file is caught too:
  - every reference resolves: facts (in scope), flags (set somewhere), tracks, routes, agents, waves, places, lessons, clients, places in town;
  - each track has exactly one fallback route, and that fallback can fill (passive growth or beats);
  - every key fact has at least two ways to be found;
  - every quest slip has all its bands and a debrief in parts (the endings in DEB-1, two or three harms, its concern and what should happen next), a temperament on its `went_badly` ending (DEB-7), and an `unnoticed` line on every observation (DEB-3);
  - every finale part has a defence, text for all four results, and every finale result its text; every finale wave has a hall line; the finale has its entry scenes (FIN-15);
  - every line variant names flags that are set somewhere (section 9.7);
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
- **RUN-9a [D]** An ignored slip has a line the player hears: its `ignored` text, said in the next morning's notices or as hall talk (the slip says which), and its band sets flags as any band does. Nobody taking the Upper Hennet children must cost something the player sees.
- **RUN-10** When every track has reached its threshold, the finale is set (section 12). No new beat appears after that.

### 7.3 Results

- **RUN-11** A band's result is applied when its quest resolves (when the debrief is given, for a returning party; on the day the client hears, for a quest completed by a party that never came home):
  - world flags set (with the day);
  - track changes, given to the beat's route when the route belongs to that track, otherwise to the track's active route; a track never falls below 0;
  - villain awareness;
  - standing (section 7.4);
  - world effects;
  - aftermath;
  - **agent status [P]:** a band may set an agent's status (caught, dead, gone, active), as a chase can (VIS-7). This is how a quest catches an agent: the Drive takes Sloe on a quest twice (month five, job 6; month six, job 5), never at a visit. A finale result may set it too (FIN-12).
- **RUN-12 [P]** Awareness reactions in the villain record fire once each, when awareness first reaches their level. Until reactions are structured (section 16), they are written to the inspector only.
- **RUN-13 [D]** **The ordinary pool during a plot.** A plot may name `pool` days: while it runs, the ordinary intake posts only on those days (the Drive: the gaps with no wave, days 47 to 56, 103 to 119 and 129 to 133). The quota stays three a week; plot jobs and ordinary jobs count the same. A plot may also name `withdraws`: ordinary quests that retell its events, held back while it runs and returned after it if their events haven't happened (the Drive withdraws q029, q034, q039, q041 and q047).
- **RUN-14 [D]** The campaign is seven months (`calendar.months_in_campaign` 7), so the first plot's night (day 164) has a fortnight and a month's end after it. It grows again when the second plot is written.

### 7.4 Effects the plot has on the world

The workbench writes world effects, stage effects and aftermath as prose today. The game needs them structured (section 16, WB-6). Once they are, the plot area applies:

- **EFF-1 [P]** Road danger: `{"road": id, "danger": +n}` (needs roads, quest resolution Q7).
- **EFF-2 [P]** Prices: `{"item" or "kind": id, "percent": n}` at the market.
- **EFF-3 [P]** Quest mix: weights on quest tags or places for the intake pool while the stage lasts, so more undead postings come in the late stage.
- **EFF-4 [P]** Standing: `{"group": "town" | place id | townsperson id, "by": n}`, read by the guild standing in town once it exists; until then, by clients' view of the guild (`sim/repute.gd`).
- **EFF-5 [P]** Postings: a beat or quest id to bring to the desk, after a delay.
- **EFF-6 [P]** Notices: a line in the morning notices, and the hall mood's lines for the stage go into what is overheard.
- **EFF-7 [D]** Dated hall talk: a plot may carry lines for set days (`hall_days`: day, speaker, line, `requires` and `excludes` flags), overheard in the hall on that day. The Drive uses them for days 161 to 163, when nothing else moves.

## 8. Facts and what the clerk knows

- **FCT-1 [D]** One fact template at three scopes: villain (calling cards, dossier), plot (tells, threads, warnings), beat.
- **FCT-2** A fact is learned as a clerk record: the fact id, how (`heard` from a client, `report` from recon or a debrief, `saw` at a visit, `file` from an appraisal), from whom, the day, and its confidence. Facts are never learned silently.
- **FCT-3 [D]** Confidence has the regional map's four levels: hearsay, likely, reported, confirmed. A fact heard from two different sources goes up one level (hearsay to likely); reported from two different sources becomes confirmed. Each way of learning names its level in content.
- **FCT-4 [D]** Facts land on the clerk's map (`lands: map`, at `place`), in the field notes (`lands: notes`), or both. The game draws no conclusions from them.
- **FCT-4a [D]** A fact's `place`, and a slip's `region_place`, may name a region-map place (`data/region/map.json`) as well as a town place, so case notes group by real places before the clerk's map exists, and the map has nothing to redo (decided 9 December 2026). A slip outside the walls still names `country_round` as its `place` for the desk until P11.
- **FCT-5 [P]** Until the clerk's map and field notes are built, facts go to a **case notes** page in the clerk's journal: grouped by place, each with its confidence, source and age, in the paperwork style. That page becomes the field notes and the map's markers when those land.
- **FCT-6 [P]** A fact with `stale_after` is marked stale (struck through, still readable) once its flag is set.
- **FCT-7** Unknown facts never reach a view: the scramble test covers fact texts.
- **FCT-8 [P]** The rules ask only "does the clerk know fact X" (at any confidence) for disruption conditions, follow-up questions and finale parts. Confidence changes what the clerk sees, not what the rules allow.

## 9. Quest beats at the desk

### 9.1 Making the quest

- **QST-1** Each slip becomes a `Quest`. From the slip: title, client, client text, claimed rank, place. The client is a townsperson id, a staff id (Jory Brask, Thava Sorn), or a name for someone seen only once; a one-off client may live nearby (decided 9 December 2026). From the truth: true rank, tags (visible tags are the true tags that aren't hazards; the hazards' tags are the hidden hazards), party size, work days, retrieval. From the export: reward, deadline, distance (section 16).
- **QST-2** The quest carries `plot`, `beat` and `slip` ids, hidden.
- **QST-3 [D]** One beat can make more than one quest; each is dispatched and resolved on its own.
- **QST-4** Entry:
  - **posted:** the client arrives at the desk on the beat's day, as clients do today;
  - **observed [P]:** until the regional map exists, the beat becomes posted the first time the clerk learns any of its facts, or a party returns from its place;
  - **ripple only:** it never becomes a quest; its facts are found only through ripples and visits.
- **QST-5 [P]** Hidden hazards use the existing debrief rules for owning up (`hazards_reported`), and the slip's hazards also name a revealing fact (once quest resolution Q4 is built, that fact feeds discovery).
- **QST-6 [D]** A plot quest pays the going rate for its rank, like any quest. Where the client is poor, the draft has someone else make it up (a collection, the watch's purse, the constable), and that is what pays. Goods and a third party's money are colour in the `done` ending only.

### 9.2 The written interview

- **INT-1** The intake conversation runs the slip's own questions beside the shared graph: greeting, fee and haggling stay as they are; the question sheet gains the slip's questions.
- **INT-2 [D]** A question with nothing in "opens after" is on the sheet from the start. Otherwise it opens when any (or all, as set) of its listed questions have been asked or facts are known. Questions not yet open aren't shown.
- **INT-3 [D]** Each question costs its patience cost; the client's patience is the slip's.
- **INT-4 [D]** Mood answers are optional per question. The mood is the existing approach (warm, businesslike, pressing); a question with no answer for the mood uses its default.
- **INT-5** A question marked as a lie uses the lie system as built: the lie markers by the clerk's rank, resistance by charisma. The client gives the truth (and its fact) when the mood is pressing and the question allows it, or when the clerk already knows the named fact.
- **INT-6** An answer that reveals a fact records it at the question's confidence (section 8).
- **INT-7** Transcripts are kept as interviews are today, and let go at the day's end.
- **INT-8 [D]** **Every quest names its patience,** ordinary quests as well as slips (decided 9 December 2026). It is set by how badly the client needs the help, not drawn: desperate (enough to ask everything), urgent (most questions), ordinary (about half), brisk (a few). The random draw (`interview.patience_min`, `patience_max`) goes. The client's view of the guild still nudges it (`clients.patience_percent`), and a client who comes back the next day still loses a point overnight (`interview.overnight_patience_loss`). Ordinary quest files gain `patience`; a file without one uses the middle of the old range until it is written.
- **INT-9 [D]** Each major sign has at least one question that opens only after another (INT-2). A few clients lie (INT-5), and their truth gives something the player can use; the Drive has four.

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

  Failing the travel layer gives **turned back** (once Q2 exists; until then never). An unsent slip whose window closes is **ignored**. A slip can also **fall through** (RES-5).
- **RES-2 [D]** Costly is split into costly-disrupted and costly-hollow.
- **RES-3 [P]** The disruption condition is judged at dispatch for facts (the clerk briefs the party with what is known) and at resolution for tags covered (the party's coverage) and items brought back (a retrieval quest's item reaching the guild).
- **RES-4** An empty condition means every success disrupts.
- **RES-5 [D]** **Fell through** (decided 9 December 2026). The job ends without the party: the client changed their mind, someone else did it, the watch shut the gate. It happens on the slip's `fell_through.chance` at dispatch, or when its `fell_through.requires` flags are set. The quest closes and leaves the board; the party comes home unhurt and unpaid; the client's view doesn't move. Turned back is different: the party failed on the road and the quest goes back on the board.

### 9.5 The debrief

- **DEB-1 [D]** A plot quest's debrief is built from parts in place of the generic gist (decided 8 December 2026; it replaces a block of text for the way there, the work and the way home in each band): which job and how it ended, from the slip's endings (`done`, `driven_off`, `went_badly`, `fell_through`, and an optional written `turned_back`; without one, turned back uses the shared lines); what it cost the party, said by the game from who was hurt, using one of the slip's harm phrases; what is wrong, if anything; the answers given when asked (DEB-3); and what should happen next. A death is said first.
- **DEB-2 [D]** On a hollow result, the party says the slip's unfinished concern, plainly, so the player is told a disruption condition exists. What should happen next is written for each concern as well as for a failure.
- **DEB-3** Observations:
  - the member with the highest rating in the observation's skill, at or above its level, is the one who noticed;
  - **[D]** if no one qualifies, the party says the observation's `unnoticed` line: shorter and vaguer, the plain facts without the clue, and no fact is recorded. Who the clerk sends decides what the clerk learns;
  - **volunteered** lines are said with the gist;
  - **asked** observations add their topics to the debrief's questions, asked once each, as today;
  - the line is the member's temperament version if written, else the default;
  - the fact is recorded at reported, from that member.
- **DEB-4 [P]** A member who would hold back (`tells_true`, honesty) may keep a volunteered observation back until asked, as hazards are today.
- **DEB-5** Loot from the band joins the party's loot and goes through haggling as today. Evidence and plot items are not sold by default. Appraising an item with a fact in the Magic Room records the fact at confirmed.
- **DEB-6** The band's flags, track changes, awareness, standing, effects and aftermath are applied (RUN-11).
- **DEB-7 [D]** **Temperament on a bad ending** (decided 9 December 2026). Each `went_badly` ending names the temperament it comes from: `low_discipline`, `reckless` (high courage, low discipline), `low_empathy`, or `any` (an accident). A slip may have more than one; the game uses the one that best fits the party sent, by its members' temperaments, else the `any` one, else the first. A reckless party's mistakes then look like that party's.
- **DEB-8 [D]** **Hall talk on a band.** A band may carry hall talk (speaker, line), overheard in the hall on the days after the debrief. Every major sign in the Drive has one.
- **DEB-9 [D]** **Plot quests are about people.** A plot quest's coming home is an event about its client and its party, as an ordinary quest's is, with the plot's hidden facts still hidden. Clients remember how it went and tell others (`clients.enabled`); the party remembers it. A client tied to an adventurer (`ties`) makes that adventurer ask for the job, and the band moves their morale. The plot runner's own events (routes, stages) stay about no one.

### 9.6 Causes and second chances

A hollow result tells the player where the cause is (DEB-2), at the moment they lose the chance to reach it. The custom quest is the second chance (decided 9 December 2026).

- **CAU-1 [D]** A slip whose disruption condition can be met may carry a `cause`: its place, the same condition, and its own short bands (the endings and next lines for a party sent to it). The cause stays open at its place after the slip resolves hollow.
- **CAU-2 [D]** A custom quest to that place resolves against the cause, not as a generic job: **deal with it** uses the cause's condition and bands; **go and look** returns the cause's facts at reported.
- **CAU-3 [D]** A cause closes when its `closes_on` flags are set (the Drive's old grounds close when Sloe lifts their stones in week 18), so the window is real without a timer.
- **CAU-4 [D]** "What should happen next" is the hint. Nothing else tells the player a custom quest is possible there.
- **CAU-5 [D]** A first, small custom quest is built with P3: pick a place, pick a kind (go and look, or deal with it), pick a party; the desk budget pays. Recon (section 9.3) extends it later.

### 9.7 Lines that change with what happened earlier

- **VAR-1 [D]** Any written line (a question's answer, an ending, a report, hall talk, a finale result) may have `variants`: a list of `{"requires", "excludes", "text"}`. The first whose flags hold is used; otherwise the line itself. Whole beats still switch with `requires` and `excludes` on the beat.
- **VAR-2** Uses in the Drive: repeat clients who say they've been before; jobs written assuming a side not yet cleared; the finale's flour, rolls and Sloe in the cells.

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

Rewritten 9 December 2026 to the Drive's finale draft. It replaces the strike and the old waves (draft 1's FIN-4 to FIN-9).

### 12.1 The night is set

- **FIN-1** When the tracks are full, the finale is set for a night: the warning facts the clerk knows give the most days' warning, and the night is that many days later. With no warning fact known, it is the coming night. A plot with a clock track (DES-4a) has its night on the clock's day; warning facts decide only whether the clerk is **forewarned**.
- **FIN-2 [P]** When a warning fact is known, the morning the finale is set brings a notice ("Whatever is coming, it comes on the new moon"). The clerk is not told the plot is ending, only what the fact says.
- **FIN-3** The parts are composed that day, the way the workbench does:
  - a part is removed if any of its removing flags is set;
  - the track's main source (the route that gave it the most) picks the composition: rank shift and tags added or removed;
  - one rank more per overflow step over the threshold;
  - one rank less per rank-lowering flag set;
  - it shows in full on the watch's list if the clerk knows any of its revealing facts; otherwise it shows as its `unknown` line ("Trouble expected at the east gate") or not at all.

### 12.2 The guild master brings it

- **FIN-15 [D]** The finale is brought to the desk by the guild master, Godric Stannard, as an emergency request from the town watch, with the watch's sergeant. It is the first time the player sees him. He is a staff record, with a figure and portrait, and his office is a room of the guild (layout requirements, GMO-2).
- **FIN-16 [D]** Two entry scenes, each a talk scene with two speakers:
  - **forewarned** (the clerk knows a warning fact): he comes at the first candle on the night's day, and the clerk has the day to call parties in;
  - **taken by surprise:** he comes at dusk, with the bell ringing.
- **FIN-17 [D]** On either, anyone in town and not out on a job can be sent; parties on the road can't be called back.

### 12.3 The night

- **FIN-4 [D]** The night is one long night in waves, without candles. Waves come in the plot's order. **Every part of a wave is settled before the next begins.**
- **FIN-5 [D]** **Each part has a defence:** the result if nobody is sent (what the watch, the gate and the townsfolk already put there). Results run disaster, lost, costly, won. Each `weakened_by` flag set moves the defence one step better, each `worse_by` flag one step worse.
- **FIN-6 [D]** The clerk sends **at most one party** to each part. A party resolves against the part's rank, tags and hazards through the main layer, as a quest. Its tier moves the part's result: triumph two steps better, clean success one, costly success none, retreat one worse, disaster one worse. The result can't pass won or disaster.
- **FIN-7 [D]** **Helpers** add one step each at the part they suit (none elsewhere, except coworkers' parties, which suit any part). A helper may carry a condition that makes it a step worse instead (the Drive's south-side men without the goblin peace). Helpers need a number, not a rating sheet. Each is placed at one part a wave, and some go home after their first (`once`).
- **FIN-8 [D]** **Parties come back.** A party whose tier was triumph, success, costly or retreat returns to the desk at the wave's end, reports, and can be sent to a later wave. It carries its harm; a part is no harder the second time. Nobody heals between waves; the badly hurt drop out to the infirmary. A party with no one able to stand can't be sent. A party met with disaster doesn't come back, and the plot's runner (the Drive: Rosie Dray) brings its report, as for a part nobody went to.
- **FIN-9 [D]** A part ending **lost** or **disaster** takes its place. A place is settled when its wave ends; no party stays to guard it.
- **FIN-10 [D]** A fallen place stays fallen until the plot is over: what the place's record loses (activities, its people's work, its postings) is gone for the rest of that plot. Its people (`lives_at`) are hurt or killed by a draw on the plot stream, harder in a disaster, and the existing death notices, kin visits and grief follow.
- **FIN-11 [D]** A later plot may offer to reclaim a fallen place, written as a beat that clears its fallen state.
- **FIN-18 [D]** Between waves, the wave's hall line is shown (one line of what the hall is doing). Reports use the shared lines for a party coming back, being sent again and refusing, before the part's own report.

### 12.4 The morning after

- **FIN-12** The result comes from places lost against each result's limit (the first whose `max_places_lost` covers the night). Its text is the morning's scene, with the guild master at the desk. Its flags are set, its lessons triggered, its awareness applied, and it may set an agent's status (RUN-11).
- **FIN-13 [D]** No result ends the game. The town carries its losses, deaths go through the usual notices, and play goes on.
- **FIN-19 [D]** The night was ordered by the guild master at the watch's request. Its deaths and failed parts go in the inquiry record as his order and don't count against the clerk's month review.
- **FIN-14** The plot ends: plot history is written, the gap to the next plot starts (RUN-3).

## 13. The villain across plots

- **VIL-1** The villain record is loaded once. Its calling cards are villain-scope facts, which any plot's content may reveal.
- **VIL-2 [D]** Lessons: at each plot's end, every lesson whose result and flags match is triggered, sets its flags, and is remembered. Plots answer lessons through their prerequisites (a plot that `answers_lessons` can require their flags).
- **VIL-3** Carry-over: awareness keeps its percentage into the next plot; agents still active may appear in later plots that name them, if the villain allows it.
- **VIL-4 [D]** The hunt opens when the clerk knows every fact the villain's hunt needs. It is a plot like any other, with the guild striking first, and its finale's results are the villain's endings (caught, killed, escaped). Escaped means a later plot.
- **VIL-5 [P]** After the villain is caught or killed, no more plots start, and the game goes on without them (the post-game waits).
- **VIL-6 [D]** An agent can react inside a plot. Each agent's record may carry awareness reactions that act in the world: Thrale, at a set awareness, burns somewhere the guild helped (a farm or fold from an earlier job), and the hall hears of it. Sloe does not react: a lifted stone stays lifted. Reactions are structured as world effects (EFF-1 to EFF-7) with a line for the hall.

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
- **SCR-5 [D]** The watch's list is a paper on the desk by lamplight: one line per part, in wave order, known parts in full and unknown ones as their `unknown` line. The clerk lays a party's file against a line to send it, and a helper's name to place it.
- **SCR-6 [D]** The finale night is the desk at night: reports come back in person or as a note in the runner's hand, one hall line between waves, and the next wave starts when every line of this one has its report.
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
- **WB-11** Slip: `fell_through` (`chance`, `requires`) and its ending; `turned_back` ending optional; `ignored` text and where it is said (RUN-9a).
- **WB-12** Slip: a temperament on each `went_badly` ending (DEB-7), an `unnoticed` line on each observation (DEB-3), `region_place` (FCT-4a), `hall_talk` on bands (DEB-8), `agent_status` on bands (RUN-11), and a `cause` block (CAU-1).
- **WB-13** `variants` on lines (VAR-1).
- **WB-14** Plot: a clock track (DES-4a), `pool` days and `withdraws` (RUN-13), `hall_days` (EFF-7).
- **WB-15** Finale: each part's `defence`, `weakened_by`, `worse_by` and `unknown` line; waves' order and hall lines; helpers (`suits`, `once`, conditions that worsen); the two entry scenes; the shared lines for coming back, going again and refusing; the runner who reports.

## 17. Build order

Each stage ships on its own with the game playable, and with no plot files the golden masters are unchanged.

| # | Stage | Needs | Gives |
| --- | --- | --- | --- |
| P1 | **Loading and validation.** The export, `data/villains/` and `data/plots/` loaded and checked; the sample plot as a test fixture. | Workbench WB-1 to WB-5, WB-9, WB-10 | Content the game can read |
| P2 | **World flags, plot state and the runner.** Tracks, routes, fallback, stages, beats appearing and resolving as ignored; plot history, the gap and the next plot; save and load. | P1 | The plot runs underneath, invisibly |
| P3 | **Plot quests at the desk.** Slips as quests, bands and the disruption condition, written debriefs and observations (with `unnoticed` lines and temperaments), fell through and ignored lines, hall talk on bands, line variants, agent status from bands, staff clients, the ordinary pool's `pool` days and `withdraws`, track changes and flags; case notes; causes and a first custom quest (section 9.6). | P2; works on today's single roll, and takes the travel layer when Q2 lands | The plot is playable through ordinary quests, with a second chance at a cause |
| P4 | **The written interview.** Slip questions in the intake, follow-ups, mood answers, lies; patience named by every quest (INT-8). | P3 | The client side of discovery |
| P5 | **Ripples.** Placing, pressure and clarity, all five surfaces. | P3, P4 | Clues in ordinary work |
| P6 | **Visits and chases.** Visitor people, scenes, exits, chases, caught agents. | P2, portraits | The villain at the door |
| P7 | **The finale.** Composition, the guild master's entry scenes, the watch's list, defences, parties coming back, helpers, the night screen, fallen places and the people in them, the morning after. | P3; the guild master's staff record and figure; fallen places need the town's place records | The climax |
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
- **TST-10** Draft 2's rules each have a unit test: fell through by chance and by flag, the ignored line, `unnoticed` lines when nobody qualifies, the temperament chosen for a bad ending, line variants, agent status from a band, a cause reached by a custom quest and closed by its flag, the ordinary pool's days and withdrawn quests, the clock track never set back, and on the finale night: defences and their steps, helpers at their own part only, a party coming back and going again with its harm, a destroyed party not returning, and the next wave waiting for every report.

## 19. Open questions

1. Is **plot** the right name in the game (NAM-1)?
2. Should plot beats wait for the end of the tutorial week (RUN-1), or should the first faint sign show in week 1 as part of the tutorial?
3. ~~Is the disruption condition's fact check at dispatch?~~ Yes, at dispatch; a cause missed then is reached by a custom quest (section 9.6).
4. Does a visit use a candle (VIS-4)?
5. Can a caught agent be questioned at the desk, at the watch house, or not at all (VIS-8)?
6. ~~Do strike parts use the travel layers?~~ There is no strike; finale parts are in town and use the main layer only (FIN-6).
7. ~~Who can be called on in the waves?~~ Helpers, as steps of defence (FIN-7). Still open: are coworkers' parties tied to the clerk's standing with the other desks? Coworkers are still to be designed.
8. After the villain is caught or killed, does the game go on with no plots, or end with an epilogue (VIL-5)?
