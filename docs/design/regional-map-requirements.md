# The Regional Map, Navigation and Custom Missions: Requirements

Draft 1, 1 December 2026. Built from a design conversation with David. It adds a hidden true map of the region, the clerk's own map built from what people say, routes and navigation for parties on the road, the seeding of quests onto the map, and quests the clerk creates. It sits beside `quest-resolution-requirements.md` and changes part of it (section 14 here).

Markers, as in the other requirement docs:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

All numbers are starting tuning values, collected in section 15.

---

## 1. Purpose

Today a quest is a slip with a distance in days, and the tracking book is a ledger of return dates. There is no region. This document gives the game a region that exists whether or not the clerk knows about it, and a map on which the clerk records what they have learned. Asking questions, trusting the right people and reading the map well become skills. Where parties go, how they get there, and whether they get lost all start to matter.

## 2. Principles

- **PRN-1 [D]** There are two maps. The **true map** is hidden and holds everything in the region. The **clerk's map** holds only what the clerk has learned.
- **PRN-2 [D]** Every quest and event exists on the true map first. The clerk learns about it afterwards, or never.
- **PRN-3 [D]** If the clerk does not ask enough questions, things that could have been known stay unknown.
- **PRN-4 [D]** Information is incomplete, never false. Rumours can grow in the telling or blame the wrong person (as in the conversation requirements), and honest mistakes happen, but the game never lies to the clerk through the map itself.
- **PRN-5 [D]** Good abstractions over perfect simulation of travel.
- **PRN-6 [P]** The same seed and the same actions give the same results.

## 3. The region

- **REG-1 [D]** The region is a grid of 64 by 64 square cells.
- **REG-2 [D]** Each cell is a quarter of a day's travel on open ground. (Proposed: the guild sits near the middle, so the edge of the region is about eight days away, and today's one-to-three-day quests sit four to twelve cells out.)
- **REG-3 [D]** Each cell has a terrain type. Terrain sets how long a cell takes to cross and how dangerous it is. (Proposed terrain: plains, farmland, forest, deep forest, hills, mountains, marsh, river, lake, ruins.)
- **REG-4 [D]** Places and ways sit on top of the ground: villages, farms, landmarks, roads, paths, trails, fords and bridges. A road makes the cells it crosses cheap and safe to travel. (Proposed: a cell's cost is its terrain cost, or the way's cost if it holds one, whichever is lower.)
- **REG-5 [D]** A cell's danger comes from its terrain and from what is happening around it on the true map: quests, events and threats nearby. A road with several C-rank troubles along it is a dangerous road.
- **REG-6 [P]** Danger is given as a rank, F to S, so it can be measured against a party's rank as the quest resolution doc does for roads.

## 4. The clerk's map

- **MAP-1 [D]** The clerk can see and use the map. It holds everything the clerk has learned from talking with people, debriefs, reports and their own notes.
- **MAP-2 [D]** The map updates by itself when new information comes in.
- **MAP-3 [D]** The clerk can add their own notes and points of interest.
- **MAP-4 [D]** The map has layers the clerk can filter, to make it easier to read. (Proposed layers: terrain, ways, the danger estimate, markers by confidence, by source and by age, open quests, parties away with their routes and expected positions, threats, and the clerk's own notes.)
- **MAP-5 [D]** An overlay shows the static features of the region as a gradient: how hard each cell is to cross, with rivers, fords and passes marked, so the lie of the land is easy to read.
- **MAP-6 [D]** The guild starts with an old survey map. It is filled in over time. (Proposed: cells start well charted near town, sketchy further out and blank at the edges. A cell a party has crossed becomes charted from their account.)
- **MAP-7 [P]** After each debrief the party's actual path is drawn on the map in pencil. It shows whether they followed the route, and how lost they got.
- **MAP-8 [P]** The danger shown on the clerk's map is the clerk's estimate, worked out only from what they know: terrain from the survey, and the quests, sightings and reports they have heard of. A road nobody has asked about looks safer than it is.
- **MAP-9 [P]** The map hangs on the wall behind the desk and can be rolled out on the desk, opened the way the files are. The same map opens at dispatch.

## 5. Markers and confidence

- **MRK-1 [D]** Everything the clerk learns about the region becomes a marker with one of four levels of confidence:

| Level | When | Look [P] |
| --- | --- | --- |
| Hearsay | Someone mentions it, or the clerk overhears it in conversation | Faint pencil |
| Likely | Hearsay about the same thing from more than one source | Heavy pencil |
| Reported | Someone reports it in an official capacity: an adventurer in a debrief or status report, a search party, a member of staff, a coworker | Ink |
| Confirmed | Two different reports, a custom mission that comes back with confirmation, or a client who posts a quest about it | Ink and a stamp |

- **MRK-2 [D]** A client posting a quest counts as confirmed. If they are willing to pay, it counts for a lot.
- **MRK-3 [D]** Staff and coworkers are official sources.
- **MRK-4 [D]** The clerk can raise a marker's level by hand when they trust whoever told them. (Proposed: hand-raised levels are drawn in the clerk's own colour of ink, so judgement and evidence can always be told apart. An inquiry can read a wrong one: "marked confirmed on the word of Corvin Ashby".)
- **MRK-5 [D]** A marker can be **struck**: crossed through but still readable, when a scout finds nothing, a report says it has moved on, or it is resolved.
- **MRK-6 [D]** Markers show their age, and the map can be filtered by age. (Proposed: a marker records the day it was last heard about and the day it was last seen, and fades as both grow old.)
- **MRK-7 [D]** Things that move show their last known position and when. (Proposed: with the direction they were heading, if the source said.)
- **MRK-8 [D]** Filtering by age shows trends: a cluster of beast sightings in the northern woods over four weeks says something before any quest arrives.
- **MRK-9 [P]** A marker's position is as good as its source. Hearsay gives a rough area a few cells wide; a report narrows it; a confirmation pins it to a cell.

## 6. Sources

- **SRC-1 [D]** Only independent sources raise a marker by themselves. Two people repeating the same story are one source.
- **SRC-2 [D]** Tracking sources must be light, with no heavy computation. Every sighting carries an origin id: the person who saw it, or the event that started the rumour. When a rumour passes from person to person in the social simulation, the id is copied with it. A marker keeps the short list of different origin ids it has heard from, and "Likely" means two or more. Nothing traces back through who told whom.
- **SRC-3 [P]** What the clerk can learn from: talk in the hall, overheard conversation, clients and tradespeople at the desk, staff, coworkers, debriefs, status and search parties, custom missions. Map facts are things people know and can be asked about ("Anything on the north road?") through the conversation system.

## 7. Seeding the world

- **SEE-1 [D]** There is a list of campaign quests and a list of regular quests.
- **SEE-2 [D]** The cause of each quest is placed on the true map. The map is seeded actively throughout the game.
- **SEE-3 [D]** Some causes become quests without being observed by anyone. Others must be observed first: a village comes under attack, someone notices strange tracks nearby, a party sees something and reports it.
- **SEE-4 [P]** Each cause has a reporting mode: **walks in** (a client arrives with the job after some days), **must be noticed** (it becomes a quest only once observed), or **either**, whichever happens first.
- **SEE-5 [P]** Each cause has a place, tags, a true rank, a size (how easy it is to notice), whether and how it moves, and stages it moves through: starting, growing, striking, ending.
- **SEE-6 [D]** Causes nobody notices get worse. If nobody spots the goblin band, it reaches the village, and the quest that walks in is a raid's aftermath: a higher rank, death notices, people in the hall with nowhere to go.
- **SEE-7 [P]** Causes can also end on their own. The goblins move on, the flood goes down. Markers about them go stale, which is why age matters.
- **SEE-8 [D]** Campaign quests are an overarching threat's string of quests. (Proposed: each step's cause is seeded once the step before is resolved, failed or ignored, and a threat raises the danger of the cells it touches as it advances.)
- **SEE-9 [P]** A pacing rule seeds regular causes often enough that there is always more work than the quota needs, weighted toward the areas where threats are active.

## 8. Routes and dispatch

- **RTE-1 [D]** At dispatch the map shows the rough area of the quest, the route the party should take there and the route home.
- **RTE-2 [D]** The first routes offered are the shortest, using roads, paths and trails where possible.
- **RTE-3 [D]** The clerk can change either route to make it easier on the party. (Proposed: by dragging the route through waypoints. The map shows the new route's days and the clerk's danger estimate along it.)
- **RTE-4 [D]** A route can leave the ways and cross open country. A party strong in Wilderness and Survival pays less to cross rough ground, so for them the straight line through the forest can be the fastest way.
- **RTE-5 [D]** A party argues for its own route at the counter when it would rather go another way. Their preferred route is the best one for their own skills and temperament: Wilderness-strong parties favour cutting across country, cautious ones the safe road. The clerk can accept it, insist on their own, or replace someone on the party.
- **RTE-6 [D]** Whether a party actually follows the clerk's route is decided by temperament and trust in the clerk. Trust and Discipline keep them to it; Ambition and a better route they can see for themselves tempt them off it.
- **RTE-7 [P]** A party that agreed to the clerk's route and then took its own says so in the debrief, or does not. The pencil line shows the truth either way.

## 9. Navigation

- **NAV-1 [D]** Navigation works with two minds, after the design of Alien: Isolation. The **Guide** knows the true map and exactly where the party is, and at each step offers the correct next cell along the party's route as a clue. The **Walker** is the party: it knows only what the party believes, and chooses its next cell partly from the clue and partly from its own judgement. The Guide never cheats for drama. How useful its clues are depends on the party's skill.
- **NAV-2 [D]** A party moves one cell per step. A step takes the cell's travel time, changed by the party's Athletics, so how long a trip takes comes out of the cells it actually crosses.
- **NAV-3 [D]** The Walker takes the Guide's clue with a follow chance based on the ground and the party's skills. (Proposed:)

```
terrain:  road 99, path 95, trail 85,
          plains 85, hills 75, forest 60, mountains 55, marsh 50
+ 8 per pooled Survival
+ 4 per point of Wilderness strength
+ 3 per pooled Perception                (landmarks)
+ 2 per pooled Wisdom modifier
+ the clerk's map for that cell:         charted +10, sketchy 0, blank −15
held between 30 and 98
```

- **NAV-4 [P]** A missed clue is not a random step. The party still heads roughly the right way, by the sun and the lie of the land, and picks a neighbouring cell weighted toward where they think the target is. They drift sideways and almost never turn back. The less skilled they are, the wider the drift.

### Being lost

- **NAV-5 [D]** The party has a **believed position** as well as its **true position**. While they are on track the two are the same.
- **NAV-6 [D]** Being lost is not knowing they have gone wrong. After a wrong step the party notices with its follow chance. Until it notices, its believed position keeps moving along the plan while its true position drifts, and its follow chance is halved, because it is navigating from the wrong place.
- **NAV-7 [D]** When the party notices, it spends a step finding its bearings, its believed position is corrected, and the Guide plans again from where it really is: back to the route, or straight to the target if that is quicker.
- **NAV-8 [P]** Reaching a known way or landmark corrects the believed position at once.

### Arriving

- **ARR-1 [D]** When the believed position reaches the destination, the party thinks it has arrived, wherever it really is.
- **ARR-2 [D]** If they are at or near the real site (proposed: within two cells), they find it. If not, they have a chance to realize it is the wrong place, from their Perception, Survival and Lore, and from the notes on the slip. Good notes from the client at the desk ("the well is by the burnt oak, past the mill") make a wrong place much easier to recognize.
- **ARR-3 [D]** A party that realizes takes a step to get its bearings and goes on. A party that does not:
  - **finds nothing there**, decides the job was done already or the client was mistaken, comes home and honestly says so. This is an honest mistake: no lie marker. The client comes back when the trouble goes on, and the pencil line shows where the party really went; or
  - **finds something else**: whatever the true map holds in that cell, which may be a different event entirely. The debrief does not match the slip.

### Giving up

- **DBT-1 [D]** The party turns back on more than time. Doubt builds as they go, and they turn for home when it passes a threshold set by their temperament. A party that sets off the wrong way gives up much sooner than one that is merely slow.
- **DBT-2 [P]** What builds doubt, each step:

| Source | Doubt |
| --- | --- |
| A step that takes them farther from the target | High, more the farther |
| Realizing they are lost | A jump, larger each time it happens |
| Each day over the planned trip | Steady |
| Crossing cells blank on the map | Small |
| A member hurt | Medium |
| Low morale in the party | Small, every step |
| A step that brings them closer | Takes a little away |

- **DBT-3 [P]** The threshold rises with Courage, Ambition and Discipline. A heroic member (TMP-4 in the quest resolution doc) ignores it while lives are at stake.
- **DBT-4 [P]** Turning back, the Guide plans the way home, which is easier than the way out because the ways near town are well charted. The quest goes back on the board.

### Timing

- **NAV-9 [P]** Parties are moved day by day when the clerk ends the day, a few cells each, rather than having the whole trip worked out at dispatch. The true map moves on the same day, so a party and the goblin band can meet. Only the Guide's planned path is kept between days, and it is worked out again when the party leaves it.

## 10. On the road

- **ROD-1 [D]** A party can learn of things happening in the region from where it travels. Something on the true map near its path, that nobody knows of, can be noticed and reported in the debrief.
- **ROD-2 [D]** The chance scales with anything that handles wilderness or perception. (Proposed: from how close the path passes, how big the thing is (an army or a lone wolf), and the party's pooled Survival and Perception, its Wilderness strength, and its Stealth, since a party that is not seen sees more.)
- **ROD-3 [D]** The debrief hints and asking gives detail. The party mentions "something unusual", and the clerk learns more by asking. How much there is to learn depends on who saw it: their Perception, their honesty, and how talkative they are. A quiet adventurer may say nothing unless asked about the road.
- **ROD-4 [D]** Getting lost changes the quest:
  - the travel and return layers are scored on the cells the party actually crossed, so wandering into marsh or a dangerous area makes the trip worse;
  - discovery is checked against the cells the party actually passed, so a lost party can stumble on something nobody was looking for;
  - the tracking book shows where the party should be on its route, not where it is.
- **ROD-5 [P]** A search party searches around the expected position. If the missing party wandered off the route, the search may find nothing there.

## 11. Custom missions

- **CUS-1 [D]** The clerk can create quests of their own. The first type is **investigate and resolve**: go to this place, find out what is there, and deal with whatever you can handle.
- **CUS-2 [D]** Later types: **scout** (look and report, avoid contact), **patrol** (clear or calm a stretch of road for a while) and **escort**.
- **CUS-3 [D]** Custom missions are paid from the desk budget. Any loot they bring back is bought at its appraised value, with no haggling.
- **CUS-4 [D]** The clerk does not know the true rank of what is there, so sending the right party is a judgement call. A party that finds something beyond it decides by temperament whether to push on or turn back, as for any hidden hazard.
- **CUS-5 [D]** A custom mission that comes back with confirmation confirms the marker (MRK-1). One that finds nothing strikes it.
- **CUS-6 [P]** Whoever was helped may reward the guild afterwards: a village pays something back, or sends thanks and nothing else.
- **CUS-7 [P]** A custom mission counts toward quota only if it resolves something.
- **CUS-8 [P]** A custom mission sent into danger beyond the party is on the record for an inquiry, like any other dispatch.

## 12. The worked example

A slip comes in for a haunted well in the north-east, three days away. At dispatch the clerk sees on the map that the road there runs through hard country with several C-rank troubles along it, so they drag the route onto a longer way that takes four days. The party argues for nothing and leaves. On the return, the path passes near a band of goblins on their way to a village, unknown to the clerk. The party is lucky and spots them. In the debrief someone mentions seeing something unusual on the way home. The clerk asks, and learns of the goblins and where they were heading. The map marks their last known position as Reported. The clerk creates an investigate-and-resolve mission to help the village, chooses a party and sends them. If the clerk had not asked, the goblins would have reached the village.

## 13. Later

- **LAT-1 [D]** Food and supplies on long trips come later.
- **LAT-2 [D]** Night and weather come later.
- **LAT-3 [D]** A party leader system comes later. The leader settles disagreements in the party, such as which way to go.

## 14. Changes to the quest resolution doc

- **CHG-1 [D]** The travel tier **Lost** is removed. Navigation now decides where a party goes and how long it takes; the roll decides what happens to them on the way. The travel table becomes:

| Margin | Tier |
| --- | --- |
| 40 or more | Swift |
| 15 to 39 | Smooth |
| 0 to 14 | Hard going |
| −1 to −25 | Turned back |
| −26 to −45 | Turned back hurt |
| −46 to −65 | Ambushed: one member badly hurt, the rest hurt, delayed |
| −66 or worse | Disaster on the road |

- **CHG-2 [P]** Section 5 of the quest resolution doc (roads and their danger) is replaced by cells: a route's danger rank is the highest danger among the cells it actually crosses, and its road tags come from the terrain it crosses. The rule that rank on the road only punishes still holds. The clerk's "last heard" note for each road becomes the markers and danger estimate on the clerk's map.
- **CHG-3 [P]** Travel and return bases use the days actually walked, not the distance on the slip. Athletics speed (TIM-1 there) is applied per step (NAV-2 here).

## 15. Tuning

| Key | Start |
| --- | --- |
| `region.size` | 64 × 64 |
| `region.cell_days` | 0.25 |
| `nav.follow_by_terrain` | road 99, path 95, trail 85, plains 85, hills 75, forest 60, mountains 55, marsh 50 |
| `nav.follow_per_survival`, `nav.follow_per_wilderness`, `nav.follow_per_perception`, `nav.follow_per_wisdom` | 8, 4, 3, 2 |
| `nav.follow_by_chart` | charted +10, sketchy 0, blank −15 |
| `nav.follow_min`, `nav.follow_max` | 30, 98 |
| `nav.lost_follow_factor` | 0.5 |
| `arrive.found_within_cells` | 2 |
| `doubt.*` | To be set against the balance simulation |
| `marker.hearsay_radius_cells` | 3 |
| `marker.fade_days` | To be set in play |

## 16. Build order

- **ORD-1 [P]** Built in stages, each playable:
  1. **The true map**: the 64 × 64 grid, terrain, places and ways, the guild's location, quest causes placed on cells. Quest distance comes from the map.
  2. **Routes and dispatch**: the map at dispatch, shortest routes, dragging routes, cross-country costs by skill.
  3. **Navigation**: the Guide and the Walker, day-by-day stepping, believed and true positions, getting lost, wrong arrivals, doubt and turning back. The tracking book shows expected positions; search parties search there.
  4. **The clerk's map**: the survey map, charting from debriefs, pencil paths, the terrain overlay, the clerk's notes, layers and filters.
  5. **Markers from debriefs and reports**: the four levels, struck markers, hand-raised levels, age and fading.
  6. **Markers from conversation**: origin ids, hearsay and likely, map facts as conversation topics.
  7. **On the road**: discovering unknown things near the path, hints in debriefs and detail on asking.
  8. **Seeding the world**: causes with reporting modes and stages, escalation, the pacing rule, threats on the map.
  9. **Custom missions**: investigate and resolve, then scout, patrol and escort.
- **ORD-2 [P]** Stages 1 to 3 should come before the quest resolution doc's three layers, since the travel and return layers are scored on the cells a party crosses.

## 17. Open questions

1. **Quota** (CUS-7). Should a custom mission count toward quota only if it resolves something?
2. **The region itself.** The towns, villages, roads and landmarks need writing: names, where they sit, and which threats live where. That is a writing job for David and Claude together, like the cast.
3. **Wrong arrivals** (ARR-2). Is two cells the right distance for "close enough to find the site"?
