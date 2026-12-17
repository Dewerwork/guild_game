# The Regional Map, Navigation and Custom Missions: Requirements

Draft 2, 8 December 2026. Draft 1 (1 December) came from a design conversation with David. Draft 2 brings in what has been decided since:

- **Navigation** (section 9) is rewritten. Trips are worked out at dispatch, step by step, with the day as the point where the party takes stock (David, 8 December, following scope decision S4 in `game-scope.md`).
- **Custom quests always count toward the quota** (CUS-7, from `decisions-2026-12-03.md`).
- **"Close enough to find the site"** waits for the region development phase (ARR-2).
- **The villain's plots** replace the pool of nine threats (SEE-8, and `plot-content-requirements.md`).
- **Seasons** change road and terrain difficulty (REG-7, from `game-scope.md` S8).
- **Quest resolution is built** (Q1 to Q8), with eight roads as data standing in for the map. Sections 14 and 16 now describe how the map replaces them.
- **The region is written** (later on 8 December). David adopted the map made in the Region Map Maker. Section 18 says what it holds; `claude/region-gazetteer.md` lists every place, way and area.

Draft 3, 16 December 2026. Stages M1 to M9 are built. Draft 3 changes the clerk's map:

- **The map is charted from the start** (MAP-6, rewritten). The old survey that filled in from debriefs is gone; the clerk learns what is happening, never the lie of the land. NAV-3, DBT-2, DBT-4, RGN-2 and RGN-3 follow, and section 19 says what changes in the built game.
- **The map looks like a regular map** (MAP-11 and MAP-12, new): drawn, not a grid of coloured cells.
- **The marks get a new look** (MRK-1's table, and MRK-10, new).
- **Plot facts are drawn like any other marker** (MAP-10 stands, David, 16 December). The built map draws them in red; M10 takes the red away (CHT-9).

The mockups are on the design canvas (https://claude.ai/artifact/QuQr1AjWR4tcUczDT6exxA), pictures 12 and 13.

It sits beside `quest-resolution-requirements.md` and changes part of it (section 14 here).

Markers, as in the other requirement docs:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

All numbers are starting tuning values, collected in section 15.

---

## 1. Purpose

Before this work, a quest was a slip with a distance in days, and the tracking book was a ledger of return dates. Quest resolution now gives a quest a road with a hidden danger rank, but there is still no region. This document gives the game a region that exists whether or not the clerk knows about it, and a map on which the clerk records what they have learned. Asking questions, trusting the right people and reading the map well become skills. Where parties go, how they get there, and whether they get lost all start to matter.

## 2. Principles

- **PRN-1 [D]** There are two maps. The **true map** is hidden and holds everything in the region. The **clerk's map** holds only what the clerk has learned.
- **PRN-2 [D]** Every quest and event exists on the true map first. The clerk learns about it afterwards, or never.
- **PRN-3 [D]** If the clerk does not ask enough questions, things that could have been known stay unknown.
- **PRN-4 [D]** Information is incomplete, never false. Rumours can grow in the telling or blame the wrong person (as in the conversation requirements), and honest mistakes happen, but the game never lies to the clerk through the map itself.
- **PRN-5 [D]** Good abstractions over perfect simulation of travel.
- **PRN-6 [P]** The same seed and the same actions give the same results. Navigation draws come from a generator of their own, seeded from the simulation seed, the party id and a key, so adding a rule never moves another rule's draw (house rule 2 in the quest resolution build brief).

## 3. The region

- **REG-1 [D]** The region is a grid of 64 by 64 square cells.
- **REG-2 [D]** Each cell is a quarter of a day's travel on open ground. (Proposed: the guild sits near the middle, so the edge of the region is about eight days away, and today's one-to-three-day quests sit four to twelve cells out.)
- **REG-3 [D]** Each cell has a terrain type. Terrain sets how long a cell takes to cross and how dangerous it is. (Proposed terrain: plains, farmland, forest, deep forest, hills, mountains, marsh, river, lake, ruins.)
- **REG-4 [D]** Places and ways sit on top of the ground: villages, farms, landmarks, roads, paths, trails, fords and bridges. A road makes the cells it crosses cheap and safe to travel. (Proposed: a cell's cost is its terrain cost, or the way's cost if it holds one, whichever is lower.)
- **REG-5 [D]** A cell's danger comes from its terrain and from what is happening around it on the true map: quests, events and the villain's plots nearby. A road with several C-rank troubles along it is a dangerous road.
- **REG-6 [P]** Danger is given as a rank, F to S, so it can be measured against a party's rank as the quest resolution doc does for roads.
- **REG-7 [D]** Seasons change the ground: winter makes roads and high ground harder, the wet season floods marsh and fords. (Proposed: a seasonal multiplier on each terrain's crossing time and follow chance, and a seasonal step up in danger for some terrain, all in tuning. The clerk's map does not show the season's effect; the clerk learns it from debriefs like anything else.)
- **REG-8 [D]** The town is a cell (or a few) near the middle. Town quests have no travel (distance 0), and the town's own places live in `data/places/`, not on the grid.

## 4. The clerk's map

- **MAP-1 [D]** The clerk can see and use the map. It holds everything the clerk has learned from talking with people, debriefs, reports and their own notes.
- **MAP-2 [D]** The map updates by itself when new information comes in.
- **MAP-3 [D]** The clerk can add their own notes and points of interest.
- **MAP-4 [D]** The map has layers the clerk can filter, to make it easier to read. (Proposed layers: terrain, ways, the danger estimate, markers by confidence, by source and by age, open quests, parties away with their routes and expected positions, the clerk's own notes, and plot facts placed on the map.)
- **MAP-5 [D]** An overlay shows the static features of the region as a gradient: how hard each cell is to cross, with rivers, fords and passes marked, so the lie of the land is easy to read.
- **MAP-6 [D]** The clerk's map is fully charted from the start (David, 16 December; replaces draft 2's old survey, charted near town and blank at the edges, which filled in as parties crossed it). Every cell's terrain, every way and crossing, every place with what the survey says of it (RGN-3), and every named area are on it from the first day. Nothing about the ground is learned. What fills the map over time is what the clerk learns of what is happening: markers (section 5), pencil lines (MAP-7) and the clerk's own notes (MAP-3).
  - **[P]** The ground on the map is the ground as it always is: no season (REG-7), no danger but the clerk's estimate (MAP-8), and nothing of the quests, events and plots on the true map (PRN-1). The two maps differ in what is happening, not in the lie of the land.
- **MAP-7 [D]** After each debrief the party's actual path is drawn on the map in pencil. It shows whether they followed the route, and how lost they got. (Was proposed in draft 1; scope decision S4 makes it a requirement.)
- **MAP-8 [P]** The danger shown on the clerk's map is the clerk's estimate, worked out only from what they know: terrain from the map, and the quests, sightings and reports they have heard of. A road nobody has asked about looks safer than it is.
- **MAP-9 [P]** The map hangs on the wall behind the desk and can be rolled out on the desk, opened the way the files are. The same map opens at dispatch. It looks like paper, in the paperwork style, with no computer-interface elements (UI direction, 3 December).
- **MAP-10 [D]** Facts from the villain's plots that land on the map (`lands: map` in `plot-content-requirements.md`, FCT-4) become markers like any other, with the same four confidence levels. The map draws no conclusions from them. Until the map is built they sit on the case notes page in the clerk's journal (FCT-5), and stage M5 moves them across.
  - **[D]** Nothing on the map tells a plot fact from any other: not its colour, not the key, not the words under the pointer (David, 16 December). The built map draws them in red, which tells the clerk which rumours are the villain's before they have worked it out; stage M10 takes the red away (CHT-9).
- **MAP-11 [D]** The map looks like a regular map (David, 16 December): a drawn map of the region, like the map in an atlas or at the front of a fantasy novel, not a grid of coloured cells.
- **MAP-12 [P]** How it is drawn:
  - **Ground:** soft washes of colour that blend from one terrain into the next, with no cell edges showing. Forest is drawn as trees, deep forest as dark pines, hills and mountains as drawn hills and peaks, marsh as reeds, ruins as broken walls. Symbols are drawn from the back of the map to the front, so nearer ones overlap farther ones.
  - **Water:** lakes with a shore line; rivers as winding lines.
  - **Ways:** roads as smooth, edged lines; paths dashed; trails dotted. Bridges and fords are marked.
  - **Places:** a small symbol for each kind (RGN-4), and Thornwick drawn as a town on the guild's cell. Names in the book's serif, larger for larger places. Area names are lettered across their areas in spaced capitals.
  - **The frame:** a double border, a compass rose, and a scale bar of two days on foot.
  - **Sizes:** the same drawing at every size (the map paper, the dispatch form, the map on the desk), with fewer names the smaller it is: the most important places keep theirs, area names show on the map paper alone, and the desk map has none. No name is smaller than the game's smallest text (18 pixels).
  - **The grid stays:** under the drawing the map is still cells. Routes, markers, pencil lines and the clerk's clicks work on cells as before; only the drawing changes.

## 5. Markers and confidence

- **MRK-1 [D]** Everything the clerk learns about the region becomes a marker with one of four levels of confidence:

| Level | When | Look [P] |
| --- | --- | --- |
| Hearsay | Someone mentions it, or the clerk overhears it in conversation | A hollow ring in pencil, with a dashed ring round the area it could be in |
| Likely | Hearsay about the same thing from more than one source | A pencil dot, with a soft wash over its area |
| Reported | Someone reports it in an official capacity: an adventurer in a debrief or status report, a search party, a member of staff, a coworker | An ink dot, with a soft wash over its area if it has one |
| Confirmed | Two different reports, a custom mission that comes back with confirmation, or a client who posts a quest about it | An ink dot in a stamped square, set a little askew |

The looks are draft 3's (MAP-12's map needs marks that read over a drawing). Draft 2's were faint pencil, heavy pencil, ink, and ink and a stamp; the idea stays the same.

- **MRK-2 [D]** A client posting a quest counts as confirmed. If they are willing to pay, it counts for a lot.
- **MRK-3 [D]** Staff and coworkers are official sources.
- **MRK-4 [D]** The clerk can raise a marker's level by hand when they trust whoever told them. (Proposed: hand-raised levels are drawn in the clerk's own colour of ink, so judgement and evidence can always be told apart. An inquiry can read a wrong one: "marked confirmed on the word of Corvin Ashby".)
- **MRK-5 [D]** A marker can be **struck**: crossed through but still readable, when a scout finds nothing, a report says it has moved on, or it is resolved.
- **MRK-6 [D]** Markers show their age, and the map can be filtered by age. (Proposed: a marker records the day it was last heard about and the day it was last seen, and fades as both grow old.)
- **MRK-7 [D]** Things that move show their last known position and when. (Proposed: with the direction they were heading, if the source said.)
- **MRK-8 [D]** Filtering by age shows trends: a cluster of beast sightings in the northern woods over four weeks says something before any quest arrives.
- **MRK-9 [P]** A marker's position is as good as its source. Hearsay gives a rough area a few cells wide; a report narrows it; a confirmation pins it to a cell.
- **MRK-10 [P]** The other marks on the map (draft 3):
  - **Raised by hand** (MRK-4): the same mark in the clerk's blue ink.
  - **Struck** (MRK-5): a slanted line through the mark, which fades.
  - **Old** (MRK-6): faded.
  - **Seen moving** (MRK-7): a dotted trail through the earlier sightings, a small ring at each, and an arrow to the latest.
  - **A job posted:** a bold X. **A party away:** a small blue flag on a staff where it should be (FIX-3). **The clerk's notes:** a small scrap of paper in blue ink. **Pencil lines** (MAP-7): in graphite.
  - Every mark sits on a small halo of paper, so it reads over the drawing.
  - A key, "The marks", on the map paper under the layers: a line for each kind of mark.
  - On the map on the desk the marks are drawn at about half size.

## 6. Sources

- **SRC-1 [D]** Only independent sources raise a marker by themselves. Two people repeating the same story are one source.
- **SRC-2 [D]** Tracking sources must be light, with no heavy computation. Every sighting carries an origin id: the person who saw it, or the event that started the rumour. When a rumour passes from person to person in the social simulation, the id is copied with it. A marker keeps the short list of different origin ids it has heard from, and "Likely" means two or more. Nothing traces back through who told whom.
- **SRC-3 [P]** What the clerk can learn from: talk in the hall, overheard conversation, clients and tradespeople at the desk, staff, coworkers, debriefs, status and search parties, custom missions. Map facts are things people know and can be asked about ("Anything on the north road?") through the conversation system. Today's road notes (the Roads page of the tracking book, built in Q7) already gather some of this; stage M5 turns them into markers.

## 7. Seeding the world

- **SEE-1 [D]** There is a list of plot quests and a list of regular quests.
- **SEE-2 [D]** The cause of each quest is placed on the true map, or at a town place for town quests. The map is seeded actively throughout the game.
- **SEE-3 [D]** Some causes become quests without being observed by anyone. Others must be observed first: a village comes under attack, someone notices strange tracks nearby, a party sees something and reports it.
- **SEE-4 [P]** Each cause has a reporting mode: **walks in** (a client arrives with the job after some days), **must be noticed** (it becomes a quest only once observed), or **either**, whichever happens first.
- **SEE-5 [P]** Each cause has a place, tags, a true rank, a size (how easy it is to notice), whether and how it moves, and stages it moves through: starting, growing, striking, ending. A moving cause's path is set by the seed, day by day.
- **SEE-6 [D]** Causes nobody notices get worse. If nobody spots the goblin band, it reaches the village, and the quest that walks in is a raid's aftermath: a higher rank, death notices, people in the hall with nowhere to go.
- **SEE-7 [P]** Causes can also end on their own. The goblins move on, the flood goes down. Markers about them go stale, which is why age matters.
- **SEE-8 [D]** The villain's plots (`plot-content-requirements.md`) replace the overarching threats of draft 1. A plot's beats and slips name their places; the plot runner places them on the true map when they appear, and the plot's world effects raise the danger of the cells and roads they name (EFF-1 there).
- **SEE-9 [P]** A pacing rule seeds regular causes often enough that there is always more work than the quota needs, weighted toward the areas where a plot is active and toward the town for low-rank work (scope decision S3).

## 8. Routes and dispatch

- **RTE-1 [D]** At dispatch the map shows the rough area of the quest, the route the party should take there and the route home.
- **RTE-2 [D]** The first routes offered are the shortest, using roads, paths and trails where possible.
- **RTE-3 [D]** The clerk can change either route to make it easier on the party. (Proposed: by dragging the route through waypoints. The map shows the new route's days and the clerk's danger estimate along it.)
- **RTE-4 [D]** A route can leave the ways and cross open country. A party strong in Wilderness and Survival pays less to cross rough ground, so for them the straight line through the forest can be the fastest way.
- **RTE-5 [D]** A party argues for its own route at the counter when it would rather go another way. Their preferred route is the best one for their own skills and temperament: Wilderness-strong parties favour cutting across country, cautious ones the safe road. The clerk can accept it, insist on their own, or replace someone on the party.
- **RTE-6 [D]** Whether a party actually follows the clerk's route is decided by temperament and trust in the clerk. Trust and Discipline keep them to it; Ambition and a better route they can see for themselves tempt them off it. (Proposed: one draw at dispatch decides which route the party really takes. That route is the plan the Guide follows in section 9.)
- **RTE-7 [P]** A party that agreed to the clerk's route and then took its own says so in the debrief, or does not. The pencil line shows the truth either way.

## 9. Navigation

Draft 1's two-mind model ran parties forward a day at a time when the clerk ended the day. Draft 2 keeps the step-by-step walk but works out the whole trip at dispatch, and uses the end of each day of travel as the point where the party takes stock (David, 8 December). Moving parties day by day is gone.

### 9.1 The walk

- **NAV-1 [D]** Navigation works with two minds, after the design of Alien: Isolation. The **Guide** knows the true map and exactly where the party is, and at each step offers the correct next cell along the party's plan as a clue. The **Walker** is the party: it knows only what the party believes, and chooses its next cell partly from the clue and partly from its own judgement. The Guide never cheats for drama. How useful its clues are depends on the party's skill.
- **NAV-2 [D]** The whole trip, out and back, is worked out at dispatch, one cell at a time. A step takes the cell's travel time (with the season, REG-7), changed by the party's Athletics, so how long the trip takes comes out of the cells it actually crosses.
- **NAV-3 [D]** The Walker takes the Guide's clue with a follow chance based on the ground and the party's skills:

```
terrain:  road 99, path 95, trail 85,
          plains 85, hills 75, forest 60, mountains 55, marsh 50
+ 8 per pooled Survival
+ 4 per point of Wilderness strength
+ 3 per pooled Perception                (landmarks)
+ 2 per pooled Wisdom modifier
+ 10 for the clerk's map                 (every cell is charted, MAP-6)
× the season's factor for the terrain    (REG-7)
held between 30 and 98
```

- **NAV-3a [P]** With every cell charted (MAP-6, draft 3), the map's term is +10 on every cell; draft 2 had 0 for a sketchy cell and −15 for a blank one. Near town nothing changes. Trips through country the old survey had sketchy or blank get easier, and the balance tool's report shows by how much (section 19).

- **NAV-4 [D]** A missed clue is not a random step. The party still heads roughly the right way, by the sun and the lie of the land, and picks a neighbouring cell weighted toward where it believes the target is. It drifts sideways and almost never turns back. The less skilled the party, the wider the drift.

### 9.2 Being lost

- **NAV-5 [D]** The party has a **believed position** as well as its **true position**. While it is on track the two are the same.
- **NAV-6 [D]** Being lost is not knowing it has gone wrong. After a wrong step the believed position keeps moving along the plan while the true position drifts, and the follow chance is halved, because the party is navigating from the wrong place.
- **NAV-7 [D]** Reaching a known way or landmark corrects the believed position at once, in the step it happens.

### 9.3 The day's end

- **DAY-1 [D]** The trip is cut into days of travel: a day ends once the steps taken that day add up to a full day's travel time. On open ground that is about four cells; on rough ground, or for a slow party, fewer.
- **DAY-2 [D]** At the end of each day a party that is lost rolls to notice it, at its follow chance for the worst ground crossed that day (before halving). Missing it, the next day starts from the wrong place.
- **DAY-3 [D]** A party that notices spends a quarter day getting its bearings. Its believed position is corrected, and the Guide plans again from where it really is: back to the route, or straight to the target if that is quicker.
- **DAY-4 [D]** At the end of each day the party weighs its doubt (9.5). If the tally is past its limit, it turns for home the next morning.
- **DAY-5 [D]** The trip is stored as the list of cells crossed, each with the day it was crossed. That list is the pencil line (MAP-7), the cells the travel and return layers are scored on (CHG-2), and what discovery checks against (ROD-2).

### 9.4 Arriving

- **ARR-1 [D]** When the believed position reaches the destination, the party thinks it has arrived, wherever it really is.
- **ARR-2 [D]** If it is at or near the real site, it finds it. If not, it has a chance to realize it is the wrong place, from its Perception, Survival and Lore, and from the notes on the slip. Good notes from the client at the desk ("the well is by the burnt oak, past the mill") make a wrong place much easier to recognize. How near counts as "near" is set in the region development phase (proposed starting value: two cells).
- **ARR-3 [D]** A party that realizes takes a quarter day to get its bearings and goes on. A party that does not:
  - **finds nothing there**, decides the job was done already or the client was mistaken, comes home and honestly says so. This is an honest mistake: no lie marker. The client comes back when the trouble goes on, and the pencil line shows where the party really went; or
  - **finds something else**: whatever the true map holds in that cell on that day, which may be a different event entirely. The debrief does not match the slip.

### 9.5 Doubt and giving up

- **DBT-1 [D]** The party turns back on more than time. Doubt is a tally of points that builds step by step, and the party weighs it at each day's end (DAY-4). A party that sets off the wrong way gives up much sooner than one that is merely slow.
- **DBT-2 [P]** What adds to the tally:

| Source | Points |
| --- | --- |
| A step that takes them farther from the target | High, more the farther |
| Realizing they are lost | A jump, larger each time it happens |
| Each day over the planned trip | Steady |
| A member hurt | Medium |
| Low morale in the party | Small, every step |
| A step that brings them closer | Takes a little away |

- **DBT-3 [P]** The limit rises with Courage, Ambition and Discipline. A heroic member (TMP-4 in the quest resolution doc) ignores it while lives are at stake.
- **DBT-4 [P]** Turning back, the Guide plans the way home from where the party really is. The quest goes back on the board. (Draft 2 said the way home was easier because the ways near town were well charted; with every cell charted, that difference is gone.)
- **DBT-5 [P]** Draft 2's doubt for crossing cells blank on the map goes, with the blank cells (MAP-6, draft 3).

### 9.6 What stays fixed

- **FIX-1 [D]** Once worked out at dispatch, the path does not change. What the party meets on the way (encounters, hurts) comes from the travel and return layers, which are also decided at dispatch.
- **FIX-2 [D]** What the path passes is checked against the true map as it stands on the day each cell is crossed (DAY-5), so a party can spot something that moved into its way after it left. Spotting it does not change the trip in version 1. Fights on the road stay with the return-encounter tables.
- **FIX-3 [P]** The tracking book shows where the party should be on its planned route that day, not where it is (ROD-4). The game knows the truth from dispatch, and no view may show it (the scramble test).

## 10. On the road

- **ROD-1 [D]** A party can learn of things happening in the region from where it travels. Something on the true map near its path, that nobody knows of, can be noticed and reported in the debrief.
- **ROD-2 [D]** The chance scales with anything that handles wilderness or perception. (Proposed: from how close the path passes on the day it passes, how big the thing is (an army or a lone wolf), and the party's pooled Survival and Perception, its Wilderness strength, and its Stealth, since a party that is not seen sees more.)
- **ROD-3 [D]** The debrief hints and asking gives detail. The party mentions "something unusual", and the clerk learns more by asking. How much there is to learn depends on who saw it: their Perception, their honesty, and how talkative they are. A quiet adventurer may say nothing unless asked about the road.
- **ROD-4 [D]** Getting lost changes the quest:
  - the travel and return layers are scored on the cells the party actually crossed, so wandering into marsh or a dangerous area makes the trip worse;
  - discovery is checked against the cells the party actually passed, so a lost party can stumble on something nobody was looking for;
  - the tracking book shows where the party should be on its route, not where it is.
- **ROD-5 [P]** A search party searches around the expected position. If the missing party wandered off the route, the search may find nothing there.

## 11. Custom missions

- **CUS-1 [D]** The clerk can create quests of their own. The first type is **investigate and resolve**: go to this place, find out what is there, and deal with whatever you can handle.
- **CUS-2 [D]** Later types: **scout** (look and report, avoid contact), **patrol** (clear or calm a stretch of road for a while) and **escort**. Recon on a plot slip (P9 in `plot-content-requirements.md`) is built on scouting.
- **CUS-3 [D]** Custom missions are paid from the desk budget. Any loot they bring back is bought at its appraised value, with no haggling.
- **CUS-4 [D]** The clerk does not know the true rank of what is there, so sending the right party is a judgement call. A party that finds something beyond it decides by temperament whether to push on or turn back, as for any hidden hazard.
- **CUS-5 [D]** A custom mission that comes back with confirmation confirms the marker (MRK-1). One that finds nothing strikes it.
- **CUS-6 [P]** Whoever was helped may reward the guild afterwards: a village pays something back, or sends thanks and nothing else.
- **CUS-7 [D]** A custom mission counts toward the quota whatever its outcome (3 December; replaces draft 1's "only if it resolves something").
- **CUS-8 [P]** A custom mission sent into danger beyond the party is on the record for an inquiry, like any other dispatch.

## 12. The worked example

A slip comes in for a haunted well in the north-east, three days away. At dispatch the clerk sees on the map that the road there runs through hard country with several C-rank troubles along it, so they drag the route onto a longer way that takes four days. The party argues for nothing and leaves.

The trip is worked out there and then. On the second day out the party misses a clue in the forest and drifts two cells north; at the campfire it notices, loses a quarter day getting its bearings, and goes on. On the way home, on the day it crosses the hills, a band of goblins is passing a few cells off its path on the way to a village, unknown to the clerk. The party is lucky and spots them.

In the debrief someone mentions seeing something unusual on the way home, and the pencil line shows the kink in the forest. The clerk asks, and learns of the goblins and where they were heading. The map marks their last known position as Reported. The clerk creates an investigate-and-resolve mission to help the village, chooses a party and sends them. If the clerk had not asked, the goblins would have reached the village.

## 13. Later

- **LAT-1 [D]** Food and supplies on long trips come later.
- **LAT-2 [D]** Night and detailed weather come later. (Seasons are in, REG-7.)
- **LAT-3 [D]** A party leader system comes later. The leader settles disagreements in the party, such as which way to go.
- **LAT-4 [D]** A party meeting something on the road and the trip changing because of it comes later (FIX-2).

## 14. Changes to the quest resolution doc

Quest resolution is built (Q1 to Q8). Roads are data in `data/roads.json`, read through `Roads.for_quest(quest, data, state)`, which returns the road's danger rank, its tags out and back, and its encounters. The map replaces the body of that function and nothing else (B1 in the build brief).

- **CHG-1 [D]** The travel tier **Lost** is removed. Navigation decides where a party goes and how long it takes; the roll decides what happens to them on the way. The travel table becomes the one below. Stage M3 checks the built table and removes Lost if it is still there.

| Margin | Tier |
| --- | --- |
| 40 or more | Swift |
| 15 to 39 | Smooth |
| 0 to 14 | Hard going |
| −1 to −25 | Turned back |
| −26 to −45 | Turned back hurt |
| −46 to −65 | Ambushed: one member badly hurt, the rest hurt, delayed |
| −66 or worse | Disaster on the road |

- **CHG-2 [D]** Roads become cells. `Roads.for_quest` works from the path navigation produced (DAY-5): the danger rank is the highest danger among the cells crossed, out and back separately, and the tags come from the terrain crossed. The rule that rank on the road only punishes still holds.
- **CHG-3 [P]** Travel and return bases use the days actually walked, not the distance on the slip. Athletics speed (TIM-1 there) is applied per step (NAV-2 here), not to the trip as a whole.
- **CHG-4 [P]** Order at dispatch: navigation runs first and produces the path, then the three layers are decided from it. A trip that turns back on doubt (DBT-4) or arrives at the wrong place (ARR-3) never reaches the main layer.
- **CHG-5 [P]** The desk's road notes (Q7) become markers on the clerk's map (M5). The tracking book's Roads page goes once the map shows the same.

## 15. Tuning

| Key | Start |
| --- | --- |
| `region.size` | 64 × 64 |
| `region.cell_days` | 0.25 |
| `region.season.*` | Crossing time, follow chance and danger by terrain and season; proposed below |
| `nav.follow_by_terrain` | road 99, path 95, trail 85, plains 85, hills 75, forest 60, mountains 55, marsh 50 |
| `nav.follow_per_survival`, `nav.follow_per_wilderness`, `nav.follow_per_perception`, `nav.follow_per_wisdom` | 8, 4, 3, 2 |
| `nav.follow_by_chart` | charted +10, on every cell (NAV-3a); sketchy and blank go |
| `nav.follow_min`, `nav.follow_max` | 30, 98 |
| `nav.lost_follow_factor` | 0.5 |
| `nav.bearings_days` | 0.25 |
| `arrive.found_within_cells` | 2, to be confirmed in region development |
| `doubt.*` | To be set against the balance tool |
| `marker.hearsay_radius_cells` | 3 |
| `marker.fade_days` | To be set in play |

### 15.1 Seasons, proposed [P]

Four seasons of three months each. Each changes some terrain's crossing time, follow chance (NAV-3) and danger rank (REG-5); everything not listed is unchanged. Roads change less than open ground because they stay passable. The clerk's map does not show any of this (REG-7).

| Season | Crossing time | Follow chance | Danger | Why |
| --- | --- | --- | --- | --- |
| Spring | River fords ×2; marsh ×1.25 | Marsh −5 | Rivers and fords +1 rank | Snowmelt: fords run deep, the fens spread |
| Summer | Unchanged | Unchanged | Unchanged | The baseline; the high pass is open |
| Autumn | Marsh ×1.25 | Forest and deep forest −5 | Unchanged | Rain and fallen leaves hide trails; the southern lake drops (the drowned chapel shows) |
| Winter | Hills ×1.25, mountains ×1.5, plains and forest ×1.1; roads ×1.1; the high pass closed | Open ground −10; roads unchanged | Hills, mountains and deep forest +1 rank | Snow hides paths; cold and hungry beasts |

- **SEA-1 [P]** A closed pass costs as a lake: no route crosses it. A party already past it on the way out comes home the long way round.
- **SEA-2 [P]** Seasons change at the month boundary, and a trip is worked out with the season of each day it crosses (NAV-2), so a trip that runs into winter slows down partway.
- **SEA-3 [P]** Seasonal quests (wolves in winter, floods in spring) come from the pacing rule (SEE-9) weighting causes by season, not from the terrain table.

## 16. Build order

- **ORD-1 [P]** Built in stages, each playable:
  1. **M1 The true map**: the 64 × 64 grid, terrain, places and ways, seasons, the guild's location, quest causes placed on cells. Quest distance comes from the map. The eight data roads are drawn onto it as ways.
  2. **M2 Routes and dispatch**: the map at dispatch, shortest routes, dragging routes, cross-country costs by skill, parties arguing for a route, the draw for which route they really take.
  3. **M3 Navigation**: section 9 in full, worked out at dispatch; `Roads.for_quest` reads the path (CHG-2); Lost removed from the travel table. The tracking book shows expected positions; search parties search there.
  4. **M4 The clerk's map**: the survey map, charting from debriefs, pencil paths, the terrain overlay, the clerk's notes, layers and filters.
  5. **M5 Markers from debriefs and reports**: the four levels, struck markers, hand-raised levels, age and fading. Road notes and plot case notes move onto the map.
  6. **M6 Markers from conversation**: origin ids, hearsay and likely, map facts as conversation topics. Hearsay from gossip waits on conversation stage C3.
  7. **M7 On the road**: discovering unknown things near the path on the day it is passed, hints in debriefs and detail on asking.
  8. **M8 Seeding the world**: causes with reporting modes and stages, escalation, the pacing rule, plot beats placed on the map.
  9. **M9 Custom missions**: investigate and resolve, then scout, patrol and escort.
- **ORD-2 [P]** The balance tool from Q1 is run at M1 and M3, against the committed report, since both change the trip every quest makes.
- **ORD-3 [P]** Each stage keeps the golden masters unchanged until it switches on, as the quest resolution stages did.
- **ORD-4 [P]** Stages M1 to M9 are built. Draft 3's changes are a stage of their own, **M10 The map redrawn**: charted from the start (MAP-6, section 19), drawn as a regular map (MAP-11, MAP-12), the new marks with their key (MRK-1, MRK-10), and plot facts drawn like any other (MAP-10). When it comes relative to the desk redesign is David's call; the desk redesign moves where the map lies (its DR-32 to DR-35), not how it is drawn.

## 17. Open questions

1. **Close enough to find the site** (ARR-2). Now that the region exists, check the proposed two cells against how close its places sit.
2. **Seasons** (REG-7). Claude's proposal is in section 15.1, waiting on David.

## 18. The region as drawn

- **RGN-1 [D]** The region is the map David adopted on 8 December, made in the Region Map Maker artifact (https://claude.ai/artifact/6eabtKmeJykXHFz3h6Um7t). Its `map.json` (format `guild-region-map`, version 2) is the source of truth, and the repository holds the copy the game uses (RGN-5). `region-gazetteer.md` is a readable copy taken the same day.
- **RGN-2** What the file holds: the guild's cell (32, 32); terrain for every cell; which cells the old survey charts, sketches or leaves blank (draft 2's MAP-6; no longer used, section 19); 21 named areas, each with a kind and a danger rank (REG-5, REG-6); 86 places and 5 ways out of the region, each with a kind; 31 ways (road, path or trail) as lists of cells; and the river crossings, each a bridge or a ford. Every region name in the cast, quests, staff and tutorial is placed.
- **RGN-3 [D]** Every place and area carries two texts. **Notes for writers** hold the truth and are never shown to the player. **What the old survey says** is what the clerk's map shows of it, from the start for every place and area (MAP-6, draft 3). It holds no secrets and nothing that could go out of date (PRN-4).
- **RGN-4 [P]** Place kinds: town, village, hamlet, farm, manor; mine, barrow or tomb, abbey, chapel, shrine, tower, fort, ruin, cave, camp, cove; landmark, crag, cairn, pass, bridge, ford; and a way out of the region, which sits on the map's edge. Landmarks, crags, cairns, passes, bridges and fords count as landmarks for NAV-7.
- **RGN-5 [D]** The map is in the repository as `data/region/map.json` (8 December), with its format in `docs/content/region-map.md`. Nothing loads it yet. The Region Map Maker stays the editor: after a change there, a build session copies the saved map over this file and commits it. Stage M1 adds the loader and checks, and gives each quest a `place` id from it; a quest's distance then comes from the route to its place, not from `distance_days`.
- **RGN-6 [D]** The longer trips stand (David, 8 December). Many quest places sit three to six days out where their slips say one to three; quests keep their places, and their trip length comes from the map. M1 updates `distance_days` where it is still read, and the balance tool's report at M1 shows the effect (ORD-2).
- **RGN-7 [D]** The area danger ranks are approved as drawn (David, 8 December).
- **RGN-8 [D]** Tamsin's backstory changes to fit the map (David, 8 December). Lower Wend stands on **the Wend**, the river of the south-west, about six days' walk south-west of Thornwick; the river Ash is Thornwick's own river and no longer reaches Lower Wend. Content edits for the next build session:
  - `data/cast/tamsin_ferrow.json`, `history`: "on the river Ash at Lower Wend" becomes "on the Wend at Lower Wend".
  - `docs/cast/tamsin_ferrow.md`: "on the river Ash at Lower Wend, two days' walk south of Thornwick" becomes "on the Wend at Lower Wend, six days' walk south-west of Thornwick".
  - `docs/design/town.md`: "Lower Wend, two days' walk south" (sections 1.2 and 1.2's list) becomes "Lower Wend, six days' walk south-west".
  - The map's survey line for Lower Wend: "A mill village on the Wend, in the south-west."
  - Nothing else names the distance: Hob's letters, Tamsin's letters home and her promise to be home by harvest all still read true.

## 19. Stage M10: what changes in the built game

Stages M1 to M9 built the old survey and its filling in, and drew the plot's facts in red. Stage M10 (ORD-4) changes these. Each is **[P]** unless it says otherwise.

- **CHT-1** The clerk's map shows every cell as charted from the first day. A debrief no longer charts the cells a party crossed (M4's MB40); its pencil line stays (MAP-7).
- **CHT-2** Every place is on the map from the start, with what the survey says of it. The tracking book's "near Westcombe" (FIX-3) can name any place, not only those on cells the map shows today.
- **CHT-3** Routes at dispatch are planned on the real terrain and ways everywhere. No cell is blank, so `route.blank_days` (a day and a half for a blank cell) and a cautious party's extra cost on blank cells go. Routes to far places may change.
- **CHT-4** Navigation: the map's term is +10 on every cell (NAV-3a), and the doubt for crossing blank cells goes (DBT-5, `doubt.blank_cell`). A landmark on a cell the old survey left blank now corrects a lost party's position (NAV-7), as any other landmark does.
- **CHT-5** The danger estimate (MAP-8), the lie of the land (MAP-5), jobs posted and parties away are drawn on every cell, where today they leave blank cells empty.
- **CHT-6** The survey states stay in `data/region/map.json` and in the Region Map Maker, and the game stops reading them, so neither the file's format nor the map maker changes. The `survey` a save keeps in `map_notes` is no longer needed.
- **CHT-7** Trips change, so the golden masters and the campaign at scale are recorded again, and the balance tool is run against its committed report (ORD-2).
- **CHT-8** The regional map build brief and the README describe the survey filling in. They change with the build, not before.
- **CHT-9 [D]** Plot facts lose their red (MAP-10): the same marks as any other fact, at the same four levels, in the same layer.
