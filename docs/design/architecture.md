# Architecture for Version 1

1 December 2026. **Status: proposed; phases 0 and 0.5 are done** (section 6.4 has their measurements). This is how the simulation should be structured to carry the version-1 scope in the game-scope doc. It covers the benefits, and the expected impact on adding content, on code complexity and on game performance, with a phased way to get there.

Version 1 adds:
- a town of named places, with 40–60 townsfolk living daily lives;
- a regional map, with a hidden true map and the clerk's own map;
- navigation;
- rumours and lies;
- guild standing;
- seasons;
- a full year of 336 days;
- save/load;
- the rule that content is added without code changes.

Today the simulation is one 10,846-line `Simulation` class (`sim/simulation.gd`) holding 88 state variables. It grew feature by feature, and several of its patterns won't scale to that scope.

The figures here come from measurements and code reading at commit `f08f7fb`, checked by an independent review. Estimates are marked as estimates. Phase 0 (section 7) replaces them with measurements before anything large starts.

---

## 1. The recommendation

Build the game around its **information**, not around services:
- one **World**, the truth now;
- one **Journal** of events, the truth of the past;
- one **Knowledge** store of who believes what about which event, how they learned it, and from whom. The clerk is one of the knowers.

**Rules** live in areas of code: Desk, Field, Rooms, Economy, Social, Talk, Town, Region and Career. Each area writes only its own data. One **clock** runs the areas in a fixed order written out in code. One **router** takes every player action and records it for replay.

The screen gets **views**, built from what the clerk knows plus what anyone in the guild could plainly see.

This takes the useful part of data-oriented design: state as plain data, rules as functions, look-ups by id, and compact storage where volume demands it. It skips a full entity-component-system runtime.

It keeps what already works:
- the pure rule libraries (`Exams`, `Outcome`, `Fit` and the rest);
- the conversation engine;
- the content files;
- the tests.

### Why not the alternatives

- **Services, each hiding its own state.** Services are good at owning behaviour and bad at owning information. "Who knows what, from whom, how sure, how old" cuts across every area. Save/load, replay and the inspector want the whole game as one set of data. Twelve hand-written save functions would repeat the 442 lines of hand-written snapshot code there are today.
- **A full entity-component-system.** It exists for thousands of entities per frame. This game advances a day at a time with about 100 people. GDScript has no such runtime, and narrative rules ("does this story beat fire?") get awkward as queries across many tables.

---

## 2. The structure

### 2.1 What lives where

| Layer | Holds | Written by |
|---|---|---|
| **Content** | Everything in `data/`, with one record per file for anything there will be many of: cast, staff, posts, places, routes, townsfolk, quests, threats, event types, items, lines. Checked at load and made read-only. | Authors only |
| **World** | The truth now, in tables keyed by id: people, places, routes, causes, threats, quests, parties, runs, items, money, the calendar. Every field is tagged **public** (the budget, who is in the hall, slots left) or **hidden** (true rank, a hidden condition, loyalty). | Each area writes only its own tables, through its own functions |
| **Journal** | Every event, recorded once and never changed, indexed by person, place, type and quest. Backstory is events before day 1. | One call: `journal.record()` |
| **Knowledge** | Beliefs about events (section 2.4), plus the clerk's **records**: the files, the tracking book, the clerk's map, field notes and the player's notes. | Only the channel areas |
| **Clock and router** | The day's phases (morning, day, evening, night, week end, month end, season change) in a fixed order written in code, with one random stream per area. The router is today's `ACTIONS` list and replay, extended. | |
| **Views** | What the screen gets: knowledge, records and public World fields. Never hidden fields. | |

**Four rules:**
1. **One writer per table.** GDScript can't enforce this by itself, so all writes go through the owning area's functions. A debug test hashes every table before and after each clock step and fails if an area changed a table it doesn't own.
2. **The past is the Journal.** Nothing else stores history, and a person's history is a look-up.
3. **The screen sees knowledge and public fields only.** A *scramble test* randomises every hidden field and checks that no view changes. A second test checks that `ui/` calls only an allowed list of `Simulation` methods. Both exist since phase 1, and `main.gd` no longer reaches real `Adventurer` objects.
4. **No content id in code** (game-scope §5.2). A test enforces it.

### 2.2 People

There is one model for everyone (requirements PPL-1 and PPL-2). A `Person` base class holds identity, temperament, tastes, bonds, conditions and coin, and `Adventurer`, `Staff`, `Townsperson` and `Client` extend it. Memory, gossip, relationships, downtime and conditions work on `Person`, so they work for the miller as they do for Hal. A retired adventurer who stays in town gets an optional town-life record.

This is cheaper and safer than splitting people into components. The change is mechanical, it leaves the golden master unchanged, and the ~345 typed `find_adventurer` callers keep working.

**Staff are found by post** (`yard_master`, `infirmary_keeper`, `examiner`, and so on), never by id. Phase 1 did this: no staff id or name is written in `sim/` or `ui/`, and a successor is a change to data.

### 2.3 The Journal and character histories

**Event types are data.** One record per type declares:
- the parts people can play;
- which facts are **hard** (MEM-12: deaths, who was there, paperwork, kinship, promise terms);
- which facts are **soft** (MEM-13: size, credit, blame, motive, order, timing);
- how each part feels about it (today's appraisal file);
- the immediate reactions (today's reactions table);
- the staff moves it triggers.

This replaces three separate lists of event names: 47 event types, 42 reaction events, and the staff moves.

**Backstory is events before day 1** (PPL-3), each marked open, guarded or secret. Generated adventurers get generated backstory events (PPL-4).

**A history is a look-up** on the Journal's indexes. The copies go: `adventurer.history` duplicates the events of quests returning, and the yard log is stored three times.

**As built in phase 3.** A record in `data/events/` holds the parts, the clerk's parts, each part's feeling, the clerk's file wording and the relations rules. It does not yet mark facts hard or soft (phase 5), and reactions and staff moves stay their own lists by decision. `adventurer.history` turned out not to be a copy: it holds what was admitted at the debrief, which no event has, so it stays as a clerk's record. The yard log, the mediation days, the exchanges heard and the test days are look-ups now.

### 2.4 Knowledge: what anyone, and the player, can and does know

The model is deliberately small. **Every belief is about an event:**

> Belief = (knower, event, how they learned it, from whom, day learned, changes to soft facts)

- **Being there means knowing.** People in an event, or who saw it, know it without a stored row, which is how `Memory` works today. Rows are stored only for hearsay, distortion and lies, and that keeps the store small.
- **Rumours, lies and inventions are unreal events.** Anything the clerk invents (GOS-11), and any lie (HON-4), is kept in Knowledge with the same shape as a real event, with its truth always there for the inspector.
- **Hard facts can't drift** (MEM-8). A belief may only change the fields its event type marks as soft. That is one check, in one place.
- **Memory stays.** Feeling, strength and fading become fields on belief and witness rows.
- **The clerk is the knower `clerk`.** What the player *does* know is the clerk's beliefs plus the clerk's records. What is written on a record is a hard fact; whether it is *right* is not.
- **Only channel areas may add clerk beliefs.** The channels are debriefs, reports (assessments, tests, readings, exams), conversations, overheard talk, and what the clerk sees. What the player *can* know is the set of channels.
- **Lie detection is a channel** (HON-5 to HON-9). When the clerk's read score is enough, it adds the belief "that was a lie".
- **Gossip copies beliefs between people who meet.** It may change soft facts and keeps the chain of tellers, and each person passes on a limited amount a day. Being caught (GOS-13) is a check back along the chain.
- **Reputation and guild standing are totals over beliefs** about the clerk and the guild (GOS-7), kept up to date as beliefs change.

This model would have prevented the debrief-sheet leak fixed in PR #23. Today a hidden condition and its "known" flag share one record, and a `Quest` holds the true rank, the client's claim and the clerk's rating together.

### 2.5 Maps and navigation

**The true map is World data:**
- places, linked by routes;
- routes with terrain, distance and difficulty by season;
- regions carrying the terrain overlay;
- causes and threats sitting at places.

Content sets where things start, and play changes them.

**The clerk's map is built from the clerk's beliefs** about events at places and on routes: sightings, reports and routes walked.
- Each marker's confidence (the four levels) comes from how the clerk learned it.
- Its age comes from the day learned. Age is worked out when the map is drawn, never stored.

**A party's own knowledge counts too:** a ranger knows the woods.

**Navigation (game-scope S4):**
1. The party plans from what it knows and from the clerk's directions.
2. Field works out the trip against the true map, the season and the party's skills, including wrong turns, a wrong arrival or giving up.
3. The Journal records the route actually taken.
4. At the debrief the party *tells* the clerk a route. That can be mistaken, or a lie.
5. What they told updates the clerk's map.

**The screen draws only the clerk's map.**

### 2.6 The town, time, and the rest of the scope

- **Townsfolk's routine is state:** where they are and what they're doing. Only notable outcomes become events, or the Journal fills up with "went to the inn".
- **Quests** are one record per file, with place, cause, season and threat fields.
- **Seasons** are a phase of the clock. Each area adjusts its own tables when the season turns.
- **Career and inquiries** compare the clerk's records with the truth, so case files as evidence are a direct query.
- **Field notes** are clerk records built from reports. Matching reads them to narrow its fuzziness.

### 2.7 Save, load and staying deterministic

**The save** holds the World, the Journal, Knowledge, each area's random state, the clock, and the screen state the build plan already puts in it: the layout record and notices not yet read. (Built in phase 2; the README's "Saving" section says how it works today.)

**The file is written with Godot's binary `var_to_bytes`, compressed.** JSON turns numbers into floats, loses large integers and turns number keys into text. `.tres` files can carry scripts, so they're unsafe for saves.

**Load is generic,** driven by each record's declared fields. It needs care with:
- computed properties;
- shared references that aren't saved (`data`, `tuning`);
- random generators, whose state must be restored after the seed is set;
- inner classes.

**Versioning:**
- A save header carries the format version, a fingerprint of the content, and the seed.
- Migrations run in a chain, from each version to the next.
- Removed content ids leave tombstones, so an old save gives a clear message rather than a crash.
- Fields loaded from content and not saved need a stated policy: edited content changes old saves.

**A round-trip test** plays N days, saves, loads into a fresh simulation, and plays on. The result must match playing straight through.

**Determinism:**
- One fixed clock order, one random stream per area, and no shared changing state across threads.
- The night may run on a worker thread so the screen stays smooth, because the simulation uses no scene nodes.
- `pow()` in memory fading may differ between platforms. Either keep the golden master to one platform, or move to whole-number fading tables.
- Ids stay as text. Numbering them would change sort orders (pair keys compare ids as text), break the golden master, and make debugging harder.

---

## 3. Benefits

1. **Every kind of version-1 content becomes a data file** (section 4).
2. **Information is correct by test.** The screen can't show what the clerk doesn't know, and hard facts can't drift.
3. **Save/load, the inspector and debugging get easy,** because the whole game is plain data with one loader.
4. **One mechanism serves many systems.** Rumours, lies, reputation, the clerk's map, field notes and inquiries all use beliefs about events, rather than six separate systems.
5. **Performance fixes land in one place:** indexes, caching, and compact storage behind one store (section 6).
6. **Every step is guarded** by the golden master, the trace oracle, the snapshot-completeness test and the round-trip test.

## 4. Impact on adding content

| To add | Today | After |
|---|---|---|
| A hand-written adventurer | One JSON sheet; 5 cast ids are special-cased in code | One sheet; special cases become flags or hooks |
| A staff member or successor | Edits across `sim/` and `ui/` (227 ids and names; the room's keeper is a constant) | One staff file naming its post |
| A townsperson | Not possible | One file: identity, temperament, work, ties, lines |
| A place or route | Not possible | One file each |
| A quest | A row in a flat list, with no place, cause or season | One file with place, cause, season and threat |
| A kind of room activity | 14 places in code (measured) | One rule module, one data entry, one report template |
| A kind of conversation | About 12 places in code | One dialog graph plus a small context module, registered once |
| An event type | 3 lists in code, plus the appraisal file and two "main part" tables | One event-type record |
| A story or staff beat | `move("...")` written into code | A trigger in data: event type, conditions, beat id |
| A line, topic or report | Data already | Unchanged |

Every new folder is checked by `GameData.validate()`. There are templates in `docs/content/` (game-scope §5.2).

## 5. Impact on code complexity

**The largest file shrinks.** `simulation.gd` goes from 10,846 lines to a front of about 500–800, with each area in its own files and no file over about 1,500 lines.

**Removed (estimates):**
- the five copied run pipelines (300 to 380 lines);
- 442 lines of hand-written snapshot code, replaced by one serializer of about 150;
- duplicated view builders;
- duplicated conversation glue;
- three event vocabularies, merged into one;
- the copies of history (the yard log stored three times, `adventurer.history`).

**Added (estimates):**
- the World and id indexes, about 300 lines;
- Journal indexes, about 150;
- beliefs and channels, about 500–800;
- the clock and router, about 200 (much of it exists already in `ACTIONS` and replay);
- the loader, versioning and migrations, about 300;
- tests (ownership, scramble, UI allowlist, no ids, round trip, trace oracle), about 400.

**The net size is roughly flat.** What changes is where the complexity sits: adding a new kind of thing touches 1 to 3 places rather than 10 to 14.

**The real cost is learning, paid once.** A contributor needs four ideas (the World with public and hidden fields, the Journal, beliefs about events, views) and three rules (one writer, channels, no ids in code).

**Tests move with the code.** 114 private calls into the simulation, across 35 test files, are updated as their area moves. The front forwards the old calls until then.

## 6. Impact on game performance

### Today (measured)

A 56-day campaign with every feature on takes about 6.5 s, around 115 ms per game day. That includes the test bot, which calls `view()` inside its loops, so it is not the cost of a night. Phase 0 separates the cost of the night, of actions and of views.

Known hot spots, all of which grow with people or days:
- **Linear look-ups:** `find_*` scans are called from about 345 places, and content look-ups are linear too.
- **Tuning reads:** `Tuning.value()` splits its dotted path on every one of 491 reads (`tuning.gd:24`).
- **Memory fading:** every morning each person's memories are re-faded with two `pow()` calls per memory (`memory.gd:136–155`). Memories are never deleted, so this grows all year.
- **The view:** `view()` scans memories for each person in town, and the screen rebuilds it from 73 places.
- **All-pairs loops:** `HallLife.take_sides` checks every pair of adventurers against everyone in the hall, daily (`hall_life.gd:193`). `_drift_relations` checks every pair weekly (`simulation.gd:4457`).

### At version-1 scale

Without changes, at about 100 people over 336 days:
- linear costs grow about 5 times per day;
- all-pairs loops about 25 times;
- `take_sides` about 50 to 125 times;
- the memory work grows through the year on top.

These are risks whichever structure is chosen. Phase 0.5 fixes the worst of them without changing the game (section 6.4).

### Measured in phase 0, and after phases 0.5 and 0.6

`tools/bench.gd` measures these. It plays the campaign with the random player, then replays it with measuring on, so the bot's own work isn't counted. "Today" is today's content with every feature on for 2 months (19 people). "Scale" is `tools/scale_world.gd`: 101 people for a full year of 336 days, whose clerk is never dismissed, so it is always the whole year.

| What | Today, before | Today, after 0.5 | Today, after 0.6 | Scale, before | Scale, after 0.5 | Scale, after 0.6 | Budget |
|---|---|---|---|---|---|---|---|
| A night, mean | 3.8 ms | 3.1 ms | 2.3 ms | 149 ms | 69 ms | **35.6 ms** | |
| A night, 95th percentile | 11.9 ms | 8.9 ms | 6.5 ms | 469 ms | 227 ms | **113 ms** | under 150 ms |
| A night, most | 13.0 ms | 10.2 ms | 7.4 ms | 553 ms | 279 ms | **172 ms** (see below) | under 150 ms |
| Hall life, a day | 1.35 ms | 1.10 ms | 0.83 ms | 82.8 ms | 33.7 ms | 13.6 ms | |
| Relationship drift, a day (weekly) | 0.76 ms | 0.56 ms | 0.32 ms | 49.9 ms | 23.3 ms | 9.2 ms | |
| `view()`, a rebuild | 1.4 ms | 1.4 ms | 0.85 ms | 27.9 ms | 25.6 ms | **5.8 ms** | under 5 ms |
| One simulation's memory after play | 21 MB | 21 MB | 21 MB | 81 MB | 81 MB | 84 MB | under 150 MB |
| Save: snapshot, bytes, compressed | 10 ms, 1.3 MB, 0.1 MB | same | same | 121 ms, 11.8 MB, 0.7 MB | same | 102 ms, same | under 0.5 s |

**What phase 0.5 did:**
- Worked out time together once per weekly drift and once per hall day. It had been copied for every pair looked at, about 4,700 times a week at scale.
- Looked up courting partners with one map per seating, instead of scanning every pair once per person.
- Sorted seating without a linear search inside the comparison.
- Made taking sides in feuds visit only the pairs in a feud.
- Indexed the `find_*` and content look-ups.
- Memoised tuning reads.
- Worked out each memory's strength once, instead of twice.

Hot and cold memories, and the knows-event index, turned out not to be needed yet. Both everyday golden masters and the full year at scale are identical before and after.

**What phase 0.6 did:**
- **Cached `view()` for the screen** behind one revision counter. Every action moves it on, as do `take_notices()`, a new tuning and `changed()`; `Main` turns the cache on, and tests and tools leave it off. In a debug build the kept view is read-only, which caught two places that wrote into a view they were given.
- **Made one rebuild cheap.** Company, what was seen on looking in, and open exams are gathered in one pass for everyone (`_hall_index`), instead of one scan of what the clerk knows per person. The infirmary's rows use the same index. The hall's untold memories pass by any memory too weak to win without working out how far it has faded.
- **The weekly drift skips pairs that cannot have changed.** "Pairs whose feelings moved" turned out to be nearly every pair, since the drift itself moves them. Instead, `update_kind` keeps a fingerprint of everything a pair's kind is worked out from: both people's feelings, ranks, time together, ambition and empathy, the Mentor talent, kinship, the current kind and the tuning. Each person's part is worked out once a week, not once per pair. When nothing has changed the answer cannot change, so it is not worked out again. Fingerprints are derived, never saved.
- **`kind_for` reads once what every kind needs:** the pair's feelings and the tuning's relations lines.
- **The hall looks up who is courting once a day.** It had scanned every pair twice for each pair at a table.

The everyday golden master and the full year at scale are identical before and after. The slow test of the full year at scale now runs in about 4 minutes instead of 15.

**What the numbers say:**
- **Week-end nights are within budget at the 95th percentile** (113 ms against 150). The worst night is one of 336 and varies by about a quarter between runs. This benchmark run put it at 172 ms; two more replays of the same campaign put it at 118 and 129 ms, with no night over 150. The weekly drift is still most of a week-end night.
- **`view()` is just over budget:** 5.8 ms a rebuild at scale, against 5 ms. Between actions the screen now reuses the kept view, so only the first call after a change pays this. What is left is mostly each person's row: their file copied (`adventurer_view`), what they have on their mind (`opener_memory`) and the index pass, about 1 to 1.5 ms each.
- **Memory and save size are comfortably within budget,** so storage shape is not urgent. Beliefs can start as ordinary arrays.
- **The random player loses most of the roster over a year:** 6 of 101 are alive at the end. Later months are therefore lighter than a real game would be, and nights fall from about 90 ms to about 45 ms. A more careful player for the scale world would keep the load honest.

### Memory (estimates; one simulation measured at 81 MB after a year at scale)

- **Storage shape matters for the big tables.** A Godot Dictionary with a handful of keys costs roughly 0.7–1.2 KB, and an object per row costs more.
- **Stored beliefs** (hearsay, distortion and lies only) are roughly 10,000 to 100,000 a year. As Dictionaries that is about 10–120 MB; as packed columns, about 1–6 MB.
- **Today's memories** (Dictionaries, never deleted) could reach 15–50 MB in a year on their own.
- **Beliefs and memories therefore sit behind one store class.** It starts as ordinary arrays and moves to packed columns only if phase 0's benchmark calls for it, with nothing outside the class changing.
- **Compiled scripts cost memory too, and a loop of declarations keeps them.** When Godot compiles a script it parses every script the first one's declarations name (member variables and constants, function and signal signatures, extends lines), and keeps those parses in a cache. Parses whose declarations name each other in a loop hold each other and are never let go, with everything they reach. Once a loop reaches `Simulation`, that is most of `sim/`: 32 MB, for as long as the game runs. So **no loop of declarations reaches `Simulation`**: a class that `Simulation`'s declarations name (`ClerkKnowledge`, `Adventurer`, `EventLog` and the rest) takes the parts it needs, such as the beliefs, the Journal or `Simulation.find_adventurer`, never `sim: Simulation`. A function in a body may name anything. `tests/test_declaration_loops.gd` fails, naming the loop and its lines, if one does.

### Budgets (agreed; measured once at the end of each phase)

At 100 people (`tools/bench.gd -- --scale`). Speed work is done only when one is crossed.

| What | Budget | At the end of phase 5 | Before the town's pull request 0 | After it | Before the town's pull request 5 | After it | Before the town's pull request 8 | After it |
|---|---|---|---|---|---|---|---|---|
| A night, on average | Under 100 ms | 36.8 ms | 78.3 ms | 73.4 ms | 82.8 ms | 87.5 ms | 92.5 ms | **104.1 ms** |
| A night, at worst | Under 250 ms | 132.7 ms | 266.5 ms | 213.0 ms | 251.4 ms | **284.1 ms** | 234.6 ms | 247.9 ms |
| `view()`, rebuilt | Under 16 ms (one frame) | 6.6 ms on average, 17.0 ms at most | 16.5 ms on average, 66.1 ms at most | 11.5 ms on average, 56.7 ms at most | 11.7 ms on average, 62.5 ms at most | 11.8 ms on average, 64.3 ms at most | 10.8 ms on average, 73.9 ms at most | 14.0 ms on average, 48.3 ms at most |
| Save | Under 0.5 s | 0.17 s | 0.21 s | 0.26 s | 0.25 s | 0.33 s | 0.28 s | 0.40 s |
| Memory after a year | Under 300 MB (150 MB until 4 December 2026) | 136 MB | 189 MB | 146 MB, of it 96 MB the simulation's own | 157 MB, of it 103 MB | 226 MB, of it 172 MB | 214 MB, of it 160 MB | 222 MB, of it 167 MB |

The two columns of the town's pull request 0 were measured on a slower machine than phase 5's, and the two of its pull request 5 together on one machine, which may be another: there, the code at the end of phase 5 takes 55.1 ms a night on average, 200.2 ms at worst and 11.6 ms a `view()`. Memory does not depend on the machine: it measures 136 MB there too. Save times vary by a third between runs.

**The memory budget was doubled** to 300 MB on 4 December 2026, after pull request 0 had brought the year at scale under the old 150. The town adds 40 to 60 people, and with 4 MB to spare the old limit would have forced packed columns for beliefs and memories before the town was built.

**What the town's pull request 0 did** (`town-build-brief.md` section 5):
- **The 189 MB** was the reading after the play: the engine, the compiled scripts and one simulation, all together. The first simulation is freed before the replay, which adds 49 MB, not a second 96. `tools/bench.gd` now also gives the simulation's own share: after the play less at the start.
- **What had grown since phase 5:** loading `Simulation`'s script cost 58 MB above an empty engine, where it had cost 23, and the simulation's own state had grown from 89 to 106 MB. Gossip brought 7,065 beliefs (about 8 MB) and heard memories (12,437 memories in all, where there were 8,169). The rest was interviews and debriefs kept all year.
- **A loop of declarations** (above): gossip and lies gave `ClerkKnowledge` two functions taking `sim: Simulation`, while `Simulation` holds a `ClerkKnowledge`. They now take the beliefs, the Journal and `Simulation.find_adventurer`. 32 MB.
- **Finished talks:** a client's interview and a party's debrief take a new key every time, and 819 of them were kept all year with 12,500 lines of transcript, read by nothing once over. `sim/finished_talks.gd` lets them go each new day. 11 MB.
- **Speed:** the hall's row for each person passes by a memory too weak to be what they open with before asking anything else of it; the clerk's hall index is kept until an entry is added or the day turns; a file's yard log is built once; and the weekly drift leaves a feeling already home as it is.
- **Nothing in the game changed:** every trace is the same, and only the conversations digest was recorded again.
- **Memory had 4 MB to spare** against the old limit of 150 MB, and the town's people would have crossed it. Against 300 MB it has 154 MB to spare. Moving beliefs and memories to packed columns behind their store (above) is still the answer if a benchmark ever calls for it.

**What the town's pull request 5 did** (`town-build-brief.md` section 10), measured on one machine, before and after:
- **The town passes news on:** 26,763 rumours over the year where the hall alone passed 3,542, and 37,945 memories and 30,249 beliefs where there were 15,085 and 8,159. As first built it passed 53,332, mostly small bad news second-hand; small news is now passed on only while fresh (`gossip.small_news`), which halved that. The evening step, where the town meets, is 31 ms of a night where it was 11.
- **Speed, with every trace unchanged:** each person's news is kept from day to day, with the day each piece grows too weak to tell found once (`Memory.fades_on`); `Beliefs` answers who knows what, and everything a listener knows, in one look-up; the teller's part of the score is worked out only once something is left to weigh. At day 41 the evening went from 423 ms, as the town's talk was first written, to 159 with the first of these; with the rest, and small news passed on only while fresh, it is about 60 ms a night over days 41 to 50.
- **Memory fading, the hot spot named above:** each morning everyone's morale settles by all their memories, and the town gives everyone more of them. The memories still pulling are now kept from day to day (`Memory.memory_pull`, `Person.pulling`), so settling spirits went from 10.8 ms a night to 2.5.
- **A night on average is within,** at 87.5 ms. **At worst it is over,** at 284.1 ms, as it was before at 251.4: the worst nights are the ends of weeks, when the weekly drift (`_drift_relations`) looks at every pair of adventurers, about 100 ms of the night, and the town's evening comes on top. Looking at each pair's inputs in place instead of building its fingerprint was tried and was no faster.
- **Since, the town is quiet at a week's end** (`town.week_end_talk_percent`, 0): on the night of the weekly drift nobody in town falls into talk, and the news waits for the next day. Three campaigns played side by side, a day of each in turn so the machine's ups and downs fell on all three alike, with the week's-end talk at 100, 25 and 0 in 100: a week's-end night took 202, 173 and 154 ms on average and 294, 264 and 223 ms at worst, and the worst of the other nights was 225, 267 and 191 ms. The rumours over the year hardly change (26,763, 25,519 and 26,057). The benchmark after it ran on a slow spell of the machine, with steps this does not touch a fifth to two fifths slower than for the column above (`view()` 14.9 ms on average where it was 11.8): 106.3 ms a night on average and 259.0 ms at worst there.
- **The year at scale is always a year:** its clerk is never dismissed (`ScaleWorld.WARNINGS_TO_DISMISS`). Whether the random player's careless clerk lasts is chance, and any change to the game moves it: the quiet week's end alone had the benchmark's clerk dismissed at day 168 and the golden year's at day 224.
- **Memory and a save are within,** with 74 MB and 0.17 s to spare. The town's later pull requests add more, so packed columns for beliefs and memories (above) may still be needed.
- **The random clerk at scale is no longer dismissed:** news of a stranger now counts at the share closeness left it in a view (`reputation.heard_by_closeness`), so news of deaths reaching the whole town no longer sinks the view of the clerk. The benchmark's campaign runs the whole year.

**What the town's pull request 8 did** (`town-build-brief.md` section 13), measured on one machine, before and after, one run straight after the other:
- **The town's figure was first worked out each morning,** for the slips: in a first pair of runs the desk's morning (`_open_desk`) took 11.1 ms a day, where it took under 0.7. At day 150 of the year at scale the figure takes 22 ms: 4,554 memories across 157 townspeople, each looked at afresh. There is no exact shortcut: every memory's floor is 0, so each fades a little every day and none settles, and stepping through an entry alone costs about 0.85 microseconds. **The slips now read the figure kept at the last month's end** (`Repute.last_figure`), so it is worked out once a month, and the desk's morning is back under 0.7 ms a day. Neither the golden campaigns nor the year at scale play differently for it.
- **The campaign plays differently:** clients take their work elsewhere, the clerk owes the rent, and the town's talk carries both. Over the year there are 12,633 actions where there were 11,445, 3,192 events where there were 2,752, 493 parties sent where there were 434, and 130 runs where there were 105. The evening (37.6 ms a day, where it was 32.8) and the hall (31.7, where it was 29.1) carry more of them, and with them most of the night's growth.
- **A night on average is over,** at 104.1 ms, where it was 92.5. **At worst it is within,** at 247.9 ms, where it was 234.6. **`view()` is within,** at 14.0 ms on average. The first pair of runs, on a slower spell of the machine, had the base at 102.8 ms on average and 263.9 at worst.
- **Memory and a save are within,** with 78 MB and 0.10 s to spare.

The tightest limit is test time. Three golden campaigns of a full year at 100 ms a day would take about 100 s, so golden campaigns stay at two months, and one long run at scale sits in a separate, slower test.

## 7. Getting there

Each phase ships on its own and is guarded by the tests above.

| # | Phase | What it unlocks | Size |
|---|---|---|---|
| 0 | **Measure and guard.** Done. A benchmark (`tools/bench.gd`) of each clock step, each action, `view()`, memory and save size, on today's game and on a synthetic world of 100 people over 12 months (`tools/scale_world.gd`). A **trace** in the golden master, which hashes each day's action results and its end-of-day view; unlike the snapshot digests, it survives storage changes. A slow full-year golden master at scale (`tests_slow/`). | Real numbers, and a guard that survives restructuring | Small |
| 0.5 | **Speed fixes that leave the game unchanged.** Done (section 6.4). | A mean night at scale cut from 149 to 69 ms; the golden masters identical | Small |
| 0.6 | **Next speed work.** Done (section 6.4): `view()` cached behind one revision counter and cheaper to rebuild, and the weekly drift skips pairs whose kind cannot have changed. | Week-end nights within budget at the 95th percentile; `view()` from 25.6 to 5.8 ms, just over its 5 ms budget | Small |
| 1 | **Content groundwork** (game-scope §5.3). Done: staff are found by post and react by their records (`sim/staff_posts.gd`, `sim/staff_reactions.gd`); one file per quest, place and townsperson; templates in `docs/content/`; and three guard tests: no content id in code, the **UI allowlist**, and the **scramble test** over the hidden truths of people, quests and parties (`sim/visibility.gd`). The scramble found four leaks, now fixed. Sorting the rest of the state into public and hidden is part of phase 3. | Content without code; leaks blocked | Medium |
| 2 | **Generic serializer, load, save versioning and the round-trip test.** Done: one serializer for all state (`sim/save_state.gd`), `Simulation.from_save`, the save file with its header, fingerprint and version steps (`sim/save_file.gd`), autosave each morning and on quit, and a card to continue at the start. The round trip is tested some thirty times across a campaign, in the middle of days too, and across a year at scale. The **World container** was left out on purpose: state stays where it lives until areas move out of `Simulation` (phase 6). Tombstones for removed content were not needed: a save that uses something gone is refused with its name. | Save/load, a version-1 item | Medium |
| 3 | **Field kinds, one history, event types as data.** Done. Every variable of every state class says what it is (`FIELD_KINDS`, `sim/field_kinds.gd`): the world now, what happened, a clerk's record, content, temporary, derived, a holder, or bookkeeping; records that mix two kinds are listed in `MIXED`. Four stored copies of history became look-ups over the Journal and the runs (`sim/journal_lookups.gd`), with indexes by person and by type in the Journal; the save format went to version 2 with the first real upgrade step. Each event type is one record in `data/events/`. **Left for phase 5:** backstory as events, and splitting the mixed records. **Kept separate on purpose:** the reactions and the staff events stay their own lists, so nothing new is remembered or filed. **Kept stored:** the tallies, each checked against the Journal by a test, and the list of deaths the clerk saw, which depends on who was on the roster that day and cannot be read back from the Journal. | One vocabulary; histories as look-ups | Medium to large |
| 4 | **The `Person` base class.** Done for adventurers and staff (`sim/person.gd`): identity, spirits, temperament, flags, tastes, bonds, memories, conditions and coin live on `Person`, and `Memory`, `Reactions`, `Chemistry` and the parts of `Relations` that need no rank take any `Person`. Spirits move through one `Person.shift`; flags are one list (save format version 3). `People.find` finds anyone by id. **Staff carry memories, relations, conditions and coin empty:** nothing gives them any yet. **Left for the Town:** `Townsperson` and `Client`, which become people when something first uses them. Adventurers and staff are still two lists on `Simulation`. The town's pull request 1 readied the rest: `Gossip`, `RumourWords` and the step that forms an event's memories take any `Person` but staff (`People.find_not_staff`), and `People.guild` and `People.everyone` say which a caller means. Its pull request 2 added `Townsperson` (`sim/townsperson.gd`) and `Simulation.town`, saved like the staff (save format version 9): a written townsperson's identity comes from `data/townsfolk/`, and a made one's from the record they were made from, which is saved, so a saved town stays as it was made. `People.find` and `People.everyone` reach the town. Pull request 3 made clients people with no class of their own: a client is a `Townsperson` with the role `client`, whom a quest names by id (`Quest.client_id`), and only those passing through stay a name and an about on the quest. | One model for everyone | Medium |
| 5 | **The base for knowledge.** Done, as a lean base. Event types mark which facts are soft and which are hidden from the clerk; everything else is hard. What the clerk knows has one home (`sim/clerk_knowledge.gd`): nothing else reads its entries, and the clerk's side came out of conditions, exams, readings and memories. `sim/beliefs.gd` keeps what people believe of events they were not at, with the truth beside anything told differently, and refuses a change to a hard fact; it records today's hall news and shaded debriefs. Backstory is events before day 1. **Not built, by decision:** gossip, lie detection, standing, and views built from knowledge; these are designed together next. **Left mixed:** quests and parties still hold the clerk's side beside the truth. **Open:** whether the clerk's knowledge entries merge into the belief store, best decided with gossip. | The base for rumour, lies, the map and standing | Large |
| 6 | **Areas out of `Simulation`**, one at a time, each just before its data is restructured, starting with Rooms. | Small files; 1 to 3 places per new kind of thing | Large, in steps |
| 7+ | **New systems built in this shape:** Region and navigation, Town, Career and standing, gossip (C3), lies (C4), field notes, seasons. Gossip, lies, the clerk's reputation and career, and the guild's standing are designed in `gossip-lies-standing.md`; `gossip-lies-standing-build-brief.md` turns that into five pull requests. The Town (townspeople, places, downtime, advice, clients and the guild's standing) is designed in `town.md`; `town-build-brief.md` turns that into nine pull requests. **Built:** gossip between people, the clerk's part in it, the clerk's reputation, lies, dodges and holding back, and the clerk's career, the brief's five pull requests. **Built of the Town:** all nine pull requests, memory and speed, room for the town, the townspeople and places, made on each campaign's own seed by `sim/town_maker.gd`, the clients, who learn how their jobs went and hold a view of the guild (`sim/repute.gd`) that moves them at the desk (`sim/clients.gd`), and downtime: adventurers go out by day and of an evening, to activities whose records are content (`sim/activities.gd`, `data/town/activities.json`), drawn and applied by `sim/downtime.gd` in the last of the night's steps, with debts paid at the week's end, and gossip in town: townspeople at work by day and at home or out of an evening, everyone at a place falling into talk, and staff talking at their posts (`sim/town_talk.gd`), and advice: the clerk advises someone how to spend their free time, which leans their choice by their trust, and how it turned out is remembered (`sim/advice.gd`), and the desk: the family of the dead come to hear it, and how the clerk tells it is remembered and can be found out (`sim/kin_visits.gd`), and the guild's standing: the town's figure from everyone's view of the guild, which decides whether a client's work comes back each month, how many slips come in, where tradespeople's standing settles, and the line on the month's summary (`sim/repute.gd`). | The version-1 scope | |

## 8. Risks and how to contain them

| Risk | Containment |
|---|---|
| **Over-generalising** | Beliefs are only ever about events (section 2.4). The model grows only when a version-1 feature needs it. |
| **"Read anything" becoming a tangle** | Writes go through owning functions and are checked by the per-step hash test; review watches the reads. |
| **Untyped dictionaries** | Use typed record classes. Typed containers reject untyped data at load, so the loader builds them explicitly. |
| **Restructuring changes the golden master's hashes** | The trace oracle (phase 0), and recording the old and new snapshots in one commit. |
| **Performance at 100 people is unproven** | Phases 0 and 0.5 come first, and nothing large is committed until the numbers are in. |

## 9. Decisions

1. **Scale target:** about 100 people (40–60 townsfolk, plus adventurers, staff and clients) over a 336-day year. Agreed.
2. **Order:** phases 0 and 0.5 (small, the game unchanged) before the content groundwork. Agreed, and done.
3. **Golden-master scope:** the everyday golden master stays at two-month campaigns, with a separate slow test of a full year at scale. Agreed, and done.

## Where the numbers come from

- **Counts:** line and call counts by searching the code at `f08f7fb`.
- **Timings:** from the golden-master runs (about 6.5 s per 56-day campaign) and the full suite (1,106 tests in about 386 s).
- **Hot spots:** read directly in `tuning.gd:24`, `memory.gd:136–155`, `chemistry.gd:15`, `hall_life.gd:193` and `simulation.gd:4457`.
- **Phase 0 and 0.5 measurements** come from `tools/bench.gd`, run headless on Godot 4.7.2 (section 6.4). Run it again with `godot --headless -s tools/bench.gd --path . -- --scale`.
- **Memory sizes for beliefs** are still estimates, since beliefs don't exist yet.
