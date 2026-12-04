# The Town: design

3 December 2026. **Approved by David on 4 December 2026,** with its build brief, `town-build-brief.md`.

This document turns the requirements for the town and downtime (TWN-1 to TWN-11 in `conversation-system-requirements.md`) into rules that can be built, and finishes the one part of `gossip-lies-standing.md` that could not be built without a town: the guild's standing (its section 6). It is a design. No code is changed by it. Where the build brief settles a detail this design left open, the brief holds.

**Decided by David for this design:**

- It covers the town only: townspeople, places in and just outside town, downtime, the clerk's advice, clients, and the guild's standing. The wider region, routes and the clerk's map get their own design.
- Townspeople are written where the cast's backstories already name them, and generated to fill the rest.
- Clients are a pool of townspeople who each post several jobs, remember how the last went, and tell others. *Revised after the review by question 10 below: clients are people by where they live (section 7.1). The aims stand.*

**Decided after the review** (section 16, questions 10 to 13):

- **Clients by where they live** (section 7.1): 13 in town, 28 in the country, 7 passing.
- **The clerk cannot talk to someone who has gone out** until they are brought back or tomorrow comes (section 3.1).
- **Country clients are not in the town's standing.** Their view moves their own work (section 8.1).
- **The Pikes are one household:** Brannoc, his wife, who keeps the orchard and takes the name Elspeth, their daughter Hesta, and the son who saw the feathers.

**Decided by David on 4 December:** questions 1 to 9 take their defaults (section 16). The build brief (`town-build-brief.md`) drafts the fifteen activities' numbers, which of them the clerk can advise, and the kin visit's answers and payment, and those drafts are taken as they stand. Three of them refine this design: mending readies gear for the next job (section 3.4), advice is judged by what happened, not by morale or coin (section 5), and the guild's standing is called "repute" in the code.

Every number here is a first draft. They are gathered in section 13.

**Revised the same day, after a review against the code and the content.** The review found that most clients live outside the town, that every client already comes back each month, that the monthly quest pool leaves a weighted daily draw little to do, that two of the twelve places belong to other towns, and that dropping a townsperson's faded memories would break the positions reputation keeps into the list. Each is dealt with where it falls. Sections 3.1, 7.1, 8.3 and 14 change the most. The four questions the review raised are settled (section 16). Appendices A and B are the two lists section 16 promised.

## 0. Where the game stands

### 0.1 What it is built on

| Piece | Where | Used here for |
|---|---|---|
| `Person` | `sim/person.gd` | What a townsperson is. It already holds identity, spirits, temperament, memories, feelings and coin. |
| Townsfolk and place records | `sim/townsfolk.gd`, `sim/places.gd`, `data/townsfolk/`, `data/places/` | Both are validated today and used by nothing. There are no townsfolk records and one place. |
| Gossip | `sim/gossip.gd` | The telling step, run for people who meet in town. |
| The clerk's reputation | `sim/reputation.gd` | The pattern for the guild's standing: a view per person, totalled over what they remember. |
| Where people spend the day | `Rooms.choose`, `Simulation._choose_rooms` | The morning choice between hall, yard and Magic Room, which gains the town. |
| "Something to tell" | the hall row's `has_word` | TWN-10 is already built: someone with an untold memory shows it in the hall. |
| The monthly review | `sim/career.gd` | One place the guild's standing is read. |

### 0.2 What stands in the way

The survey for this design found nine things in the code and the content that a town runs into. The first five are dealt with in section 11, as work to do before or with the first build step; the other four where they fall.

1. **Gossip and hall life take adventurers only.** Every function in `Gossip`, `RumourWords` and the hall's exchanges is typed to `Adventurer` and finds people with `find_adventurer`. A townsperson cannot tell or be told anything today.
2. **Only people on the roster remember.** An event forms memories only for adventurers. A client is not in the event of their own job coming home.
3. **A client is two lines of text.** All 48 quests name a different client, none twice, with no id.
4. **Several loops assume the roster is everyone,** and two assume the opposite. The weekly drift, hall news and the weekly repaying of trust would skip townspeople. The clerk's review would count them, since it averages over everyone `People.everyone` returns.
5. **`sim/simulation.gd` has one line to spare** under its limit.
6. **Most clients do not live in town.** Of the 48 quests, 29 are two or three days out, and most of their clients live out there: a shepherd at Fallow Ford, the mayor of Kell, the harbourmaster at Gull Cove. Thirteen live in Thornwick, and seven are passing through or one-off by nature: an heir, a valet, a peddler, a caravan master (appendix B).
7. **Every client already comes back.** On the first of each month every quest not in play goes back into the pool (`_refill_quest_pool`), and one or two slips a day draw about 42 of them in a 28-day month. Each quest, and so its client, comes to the desk about once a month, and the pool is nearly empty by the month's end.
8. **Hall life runs in the morning,** after the rooms are chosen (`MORNING_STEPS`). The day's count of tells (`Gossip.new_day`) is made inside it and thrown away. Nothing happens of an evening.
9. **"In town" already has a meaning.** `Adventurer.is_in_town()` and `Place.IN_TOWN` mean here rather than away on a job. `talk()` checks only that, so the clerk can talk today to someone in the yard or the Magic Room.

### 0.3 The budget, measured today

At 100 people over a year, after the gossip work:

| What | Limit | Now |
|---|---|---|
| A night, on average | under 100 ms | 51.4 ms |
| A night, at worst | under 250 ms | 178.1 ms |
| `view()`, rebuilt | under 16 ms | 9.4 ms |
| Memory after a year | under 300 MB (150 MB when this was written) | **189 MB** |

Memory is already over its limit, before the town adds 40 to 60 people. Speed has room, but the hall's daily step has doubled since phase 5. Section 14 says what the town may cost and how it is kept there. **The memory figure should be looked into before the town is built** (section 12, step 0). The 189 MB is from a run made for this design and is not yet in `architecture.md`, whose last figure is 136 MB at the end of phase 5. Pull request 0 records it there first.

Pull request 0 brought it to 146 MB, under the limit of 150 MB. After that the limit was doubled to 300 MB (`architecture.md`, section 6).

## 1. Who lives in town

### 1.1 A townsperson

A townsperson is a `Townsperson`, extending `Person`. They have what every person has, and:

| Field | What it is |
|---|---|
| `work` | What they do: goatherd, innkeeper, reeve. |
| `lives_at`, `works_at` | Places (section 2). |
| `ties` | Who they are tied to, and how: kin, friend, creditor, employer, sweetheart. Every townsperson has at least one (TWN-2). |
| `roles` | What they are to the guild: `client`, `tradesperson`, `landlord`, `family`. A list; most have one. |
| `reach` | `town`, or `country` for a client who lives outside Thornwick: a record, memories and a view of the guild, but no part in the day or the evening (section 7.1). |
| `where` | Where they are now. Their routine is state, not events (architecture 2.6). |
| `guild_view` | What they think of the guild (section 8). Worked out, not stored as truth. |

They have no rank, class, skills, file, bed in the infirmary or seat in the hall. They never appear on the screen (TWN-1: unseen) and come to the desk only to post work and for death notices (TWN-11).

### 1.2 Where the 40 to 60 come from

| Source | How many | How |
|---|---|---|
| **Named in the cast's backstories** | 10 | The sheets name 34 people, and the cast documents one more. Eleven are dead. Most of the rest live elsewhere: Saltmarch, Cray's Fen, the western forests, and Lower Wend, two days' walk south, where all of Tamsin's family live. Ten are alive and in Thornwick (appendix A): Hal's mother, sisters and old teacher, Dunmore's brother and niece, Hob's cousin, the Kesh children's father, Edda's old teacher, and the Master who wrote to Isaura. |
| **Clients** | 13 in town, 28 in the country | Written. Section 7.1 and appendix B. Only those in town count toward the 50. |
| **Tradespeople** | 5 | The five who already visit the desk. Each gains a townsperson record with the role `tradesperson`, tied to their trader record by id. |
| **The landlady** | 1 | Collects the clerk's room and board today, unnamed. She becomes a person, with the role `landlord`. |
| **Generated** | the rest, to about 50 (about 22) | Households and workmates of the people above: a spouse, a child, an apprentice, a neighbour. Made from templates at the start of a campaign, on their own generator, so each run's town differs a little. |

**Generated people** take a name from a list by people (as the desks' nominees do), an age, a temperament drawn around the default, a home and workplace from their anchor's, and a tie to their anchor. They are saved with the campaign, since they are made by dice. Written people are content: only their state is saved.

Their first anchors are the people the quests already mention: the cooper and his three large sons who owe the wine merchant (q012), Tilly Brook's grandmother (q007), the sexton of St Bride's (q009), the son who saw the owlbear's feathers (q035). **A generated name never repeats a first name** held by anyone in town or on the roster, since a rumour names its source by first name (`HallTalk.short_name`): "Mags says" must mean one Mags.

**Names and places to settle before records are written** (found by the survey and the review; section 16):

- "Pell" in Maren's backstory, the adventurer Odo Pell, and "old Pell" in a quest. **Renamed:** the quest's old man is old Mossop.
- "Aldric" in Tamsin's and "Aldric Ferrow" in Hob's: one man. The cast documents agree: Tamsin's grandfather and Hob's old corporal, five years dead.
- Jory Ferrow, Jory Brask on the staff, and Jory Penhale, a client (q025). **Renamed:** Tamsin's father is Rafe Ferrow.
- Two backstory facts list a person by id (`ivo_kesh`, `linna_kesh`) where the rest use names. **Settled:** a fact names anyone the game holds by id, adventurer or written townsperson, and anyone else by name (build brief 7.5).
- **The Gull and Anchor is in Saltmarch.** Corvin grew up on the Saltmarch waterfront passing the hat there, and writes to his mother, who still sings there. Thornwick's inn needs another name. Proposed: the Barley Mow, whose brewer already posts a quest (q006).
- **Ferrow's Mill is at Lower Wend,** two days' walk south, not in Thornwick. Thornwick's mill is Tallow Mill, whose miller posts q011 and whose daughter posts q014.
- **Brother Anselm** is Edda's blind old teacher in the temple almshouse, and also the curate of St Bride's who posts q009. Rename the curate. **Renamed:** Brother Cuthbert.
- **Magister Quell** of the college posts q032, and Magister Ambrose Quell is the mage trader. Make them one man: a tradesperson who is also a client.
- **Hester Pike** keeps the Pike orchard and posts q035; **Hesta Pike**, 19, is Dunmore's niece. **Decided:** one household. The orchard keeper is Brannoc's wife and Hesta's mother, and is renamed Elspeth Pike, since Hester Lune is on the staff and "Hester says" must mean one person.
- Lesser echoes, to leave or rename: Brother Teague and Marshal Teague (q045); Master Corran Hale, Linna's old master, and Dunstan Hale (q006); Corvin's Ashbys and Walt Ashby (q018); Mags Dray and Mags Reedy (q020); Hob Garrity and Hob Fenner (q001).

### 1.3 Ties replace names

Today a backstory fact lists people by display name, and only cast members can be matched. With records, a fact's `people` may name a townsperson by id. Talk then knows who is meant: "my mother" resolves to a person who has opinions and can be told things.

A tie is one-directional in the record and gives both sides a starting feeling toward each other, by its kind:

| Tie | Starting liking, each way (draft) |
|---|---|
| kin | 8 |
| sweetheart, spouse | 9 |
| friend | 6 |
| employer, workmate | 3 |
| creditor | -2 from the one who owes |
| rival | -4 |

### 1.4 Feelings are kept only where they exist

An adventurer today has feelings toward every other adventurer. Doing that for 50 townspeople and 30 adventurers would be thousands of pairs, most of them strangers, and section 0.3 has no memory for it.

**A townsperson has feelings only toward people they are tied to or have met.** Toward anyone else there is no record, and a rule that needs a feeling reads a default: the stranger's value, which is what `Chemistry.starting_feeling` gives today from sociability and charisma. A record is made the first time something would change it.

Townspeople do not form the pair records that make friends, rivals, feuds and couples (`Relations.pairs`) with each other or with adventurers in this design, with one exception: a tie of kind sweetheart or spouse to an adventurer is a real pair, since romance already reads it. Friendship and feuds across the guild's door wait.

## 2. Places

The town is a list of places that are never drawn (TWN-3). One exists today: Thornwick. The cast's backstories and the quests already name most of the rest.

**First draft, twelve places:**

| Place | Kind | What happens there | Named in the content as |
|---|---|---|---|
| The Barley Mow | building | Drinking, gambling, talk, brawls | its brewer, Dunstan Hale (q006). Not the Gull and Anchor, which is in Saltmarch |
| The temple and its almshouse | building | Praying, mourning, charity | the temple almshouse |
| The market | district | Shopping, side work | |
| Anvil Row | district | Mending gear, helping a tradesperson | Anvil Row |
| Tanners' Row | district | Homes, side work | Tanners' Row |
| The docks and Lower Quay | district | Side work, gambling, brawls | Thornwick docks, Lower Quay |
| Tallow Mill | building | Side work, family | its miller and his daughter (q011, q014); Mill Lane (q007). Not Ferrow's Mill, which is at Lower Wend |
| The garrison | building | Training, old comrades | Thornwick garrison |
| The Collegium's reading room | building | Studying | the Collegium, which sits its examination in Thornwick |
| Homes | district | Visiting family, resting, courting | |
| The country nearby | wild | Hunting, fishing, walking | |
| The guild | building | The hall, the yard, the rooms: as today | |

A place record gains two fields:

| Field | What it is |
|---|---|
| `offers` | The activities that can be done there (section 3.2). |
| `meets` | How many people can fall into talk there of an evening: its table size. An inn 4, a temple 2, a home 3. |

Places beyond the town (Saltmarch, Brindle, Cray's Fen) stay as names in backstory until the region is designed.

## 3. Downtime

### 3.1 The shape of a day

Today each person in town picks one place for the day each morning: the hall, the yard or the Magic Room. Nothing happens in the evening.

**The day gains a fourth choice, going out into Thornwick, and the day gains an evening** (TWN-5). In the code the choice is the room `out`, never `town`, because "in town" already means here rather than away (section 0.2, item 9). The hall row says "out".

| When | Today | With the town |
|---|---|---|
| The day | Hall, yard or Magic Room | Hall, yard, Magic Room, **or out** |
| The evening | Nothing | **Everyone here chooses again:** stay in, or go out |

- **Going out is a second roll.** The morning's roll between hall, yard and Magic Room (`Rooms.choose`) stays exactly as it is. Then, on a generator of its own keyed by person and day, they may go out instead: draft 15 in 100, rising with a full purse, low morale and nothing booked. Adding `out` to the first roll's weights would move everyone's draw, not only the draws of those who go out. As a second roll, with downtime off, no draw changes.
- **Someone who is out is not at a hall table, and the clerk cannot talk to them until they are brought back** (decided: question 11). `talk()` gains that one check. Anything that puts them somewhere brings them back: being sent on a job, booked, sent to a room or put to bed, each of which overrides going out as it overrides the hall today. Once back they can be talked to. So the clerk can always reach someone, at the price of an order they did not choose.
- **Coming to the desk brings them back too.** Someone who goes out and is then drawn to bring a request or a farewell comes in for it, and is in the hall for the rest of the day. The request and farewell draws are not changed.
- **Nobody goes out on the day they come back from a job:** the party is waiting to be debriefed.
- **The evening is a night step,** the last of `NIGHT_STEPS`, after the clerk's day is over and the day's exams and debriefs are settled, so it never takes anyone from the clerk. What happens there is a memory by morning, so the next morning's hall life can pass it on, and the hall row shows "something to tell" at once: "last night" is literal.
- Someone in a bed, on a quest, booked for an exam or resting on orders does not go out.

The evening has a generator of its own too.

### 3.2 Activities

An activity is a record in `data/town/activities.json`. The requirements list fifteen (TWN-6):

resting, training, drinking, gambling, visiting family, courting, side work, praying, shopping, mending gear, hunting or fishing, studying, helping a tradesperson, brawling, mourning.

Each record says:

| Field | What it is |
|---|---|
| `at` | The kinds of place that offer it. |
| `when` | `day`, `evening` or both. |
| `needs` | What must be true: coin to spend, family in town, someone they are courting, a loss to mourn, gear to mend. |
| `weights` | What makes it likely (section 3.3). |
| `effects` | What it does, always (section 3.4). |
| `outcomes` | What may happen, each with a chance, that is worth remembering (section 3.5). |

Brawling is not chosen. It is an outcome of drinking and gambling.

### 3.3 The choice (TWN-5)

For each person, each activity they can do gets a weight, and one is drawn.

| What moves the weight | How |
|---|---|
| Tastes | A sheet may list what they like to do and what they avoid, as it lists work they seek and avoid. |
| Temperament | Sociable people go where people are; disciplined ones train, study and mend; the undisciplined drink and gamble. |
| Morale | Low morale raises drinking, resting and praying, and lowers training. |
| Purse | No coin, no drinking, gambling or shopping. A thin purse raises side work. |
| Health | Hurt or tired raises resting, and rules out training, hunting and brawls. |
| Relationships | Family in town raises visiting. A sweetheart raises courting. A friend's choice pulls them along. A recent loss raises mourning. |
| The clerk's advice | Section 5. |

The weights are tuning, in a table by activity, in the shape `rooms.weights` has today.

### 3.4 Effects (TWN-7)

Small beside a quest's. Applied as state, with no event, every time.

| Effect | Activities | Draft size |
|---|---|---|
| Morale | Most. Up for rest, family, a win, prayer; down for a loss at dice | 1 to 2 |
| Coin spent | Drinking, gambling, shopping, mending | 1 to 5 copper |
| Coin earned | Side work, helping a tradesperson, a win at dice, hunting | 2 to 6 copper |
| Tiredness | Down for resting; up for training, side work, hunting | as a day in the yard, or less |
| Skill progress | Training, studying | a third of a day in the yard |
| Healing | Resting adds to it | one extra day's worth in three |
| Gear | Mending readies gear: a little fit on a job begun within the week. Nothing wears gear down today, and the four kit fixes stay the clerk's to offer | half a drill |
| Feelings | Toward whoever they spent it with | 1 |

### 3.5 What is worth remembering

Most evenings leave only their effects. An activity's `outcomes` are the exceptions, each with a chance:

| Outcome | From | What it is |
|---|---|---|
| A brawl | Drinking, gambling | A hurt, a grievance, and something the town talks about |
| A big win or loss | Gambling | Coin, and for a loss a **debt** to a townsperson |
| A falling-out or a making-up | Visiting family | A feeling moves; a memory |
| A good day's catch | Hunting, fishing | Coin and a story |
| Found something out | Drinking, helping a tradesperson | They hear a rumour from a townsperson (section 4) |
| A new taste | Any, rarely | They come to seek or avoid an activity (TWN-7) |
| Help given | Side work, helping | A townsperson's view of the guild moves (section 8) |

Each is an event of a new type, written to the Journal with the people who were there, at the place. They are tellable, so they travel as gossip. They are memories, so the person **wants to talk about what they did** (TWN-4): an untold one lights the hall row's "has something to tell", which already exists (TWN-10), and comes out as the opener when the clerk talks to them.

A debt is new state on a person: who it is owed to and how much. It raises side work, lowers morale while it stands, and is paid from coin when they have it. An unpaid debt of an adventurer's lowers the creditor's view of the guild.

## 4. Meeting, and gossip in town

Of an evening, the people at one place fall into talk in groups, by the place's `meets`, as the hall seats tables. For each pair in a group, the gossip telling step runs, exactly as it does at a hall table: the same score, the same drift, the same limit of two a day each, counted across the hall and the town together.

For that last part, the day's count of tells moves out of `HallLife` onto `Simulation`: made each morning before hall life, read again by the evening, and never saved, like `hall_tables`. Today it is made and thrown away inside the morning's hall life (section 0.2, item 8).

**This is how news crosses the guild's door.**

- A townsperson tells an adventurer what the town is saying, and the adventurer may tell the clerk under "What's the talk?", naming them: "My mother says the reeve won't use us again."
- An adventurer tells a townsperson what happened on a job, and it spreads among townspeople in the places they meet.
- Townspeople who are not out with adventurers also meet each other: at work by day, at the inn or temple of an evening, by the same step. This is what lets a client's opinion reach people who never hired the guild.
- Staff hear and tell news at their posts, with the people spending the day there: the Infirmarian with those in beds, the Yardmaster with those in the yard, and so on (decided by David on 4 December). They still never go into town.

**What changes for a townsperson in the telling step:**

| In the hall today | For a pair that includes a townsperson |
|---|---|
| The bond is the teller's liking of the listener | The same, read through the default for strangers (section 1.4) |
| "Close to home" asks whether both know the people in it | A townsperson knows the people they are tied to, and their kin |
| A listener's feelings move by the event's onlooker rules | Only toward people they already have feelings for; no record is made for a stranger |
| The clerk can be caught if the chain leads back through people on the roster or staff | A chain may pass through townspeople too |
| A teller's name is looked up among adventurers | Among everyone |

**Exchanges are not drawn in town.** Banter, teasing, arguments and courting stay in the hall. In town, a pair only gossips. Courting a townsperson is the activity in section 3, not an exchange.

## 5. Advice (TWN-8, TWN-9)

A new topic in the chat: "How you spend your time" (`advice`). The clerk picks one activity to recommend, or to warn against, from the list. Nothing is typed.

**Whether they take it.** They are free to ignore it. For the next `advice.days` days (draft 7) the advised activity's weight is raised or lowered by:

| What | Draft |
|---|---|
| Their trust in the clerk | up to double the weight at trust 100; nothing at 40 or less |
| Discipline | Disciplined people follow advice to do something hard; undisciplined ones follow advice to enjoy themselves |
| Their own tastes | Advice against something they seek is taken at half strength |
| A pressing approach | Half strength, and a point of liking lost |

**How it turned out.** The first time they do the advised thing in that week, how it went is remembered as an event, `took_advice`, with the clerk's part in it:

- It went well (a good outcome: a catch, a win, a making-up, help given): trust +2.
- It went badly (a brawl, a loss, a falling-out): trust -3, and they say so next time: "You told me to get out more."
- Morale and coin move nearly every time, so they do not count, or advice would earn trust every week for nothing.
- They never did it: nothing.

Advice against something is judged the other way: if they did it anyway and it went badly, trust +1 ("you did warn me").

`took_advice` carries a `reputation` entry, so advice that goes well or badly is part of the clerk's name, and is tellable.

## 6. At the desk (TWN-11)

Family and townsfolk come to the desk for two things only.

**To post work.** As today, but the client is a person (section 7).

**For a death.** When an adventurer dies or is marked dead and has kin or a friend in town, one of them comes to the desk the next morning. This is a new kind of visit, beside requests and farewells.

- The clerk has three answers, as a farewell has: tell them plainly, soften it, or tell them plainly and pay 20 copper from the desk toward the burying. Leaving them waiting all day is a fourth, and the worst. The build brief, section 12.3, gives each one's effect.
- What the clerk says, against what the kin already believe from gossip, moves their view of the guild and of the clerk. Telling them a softened version that a returning party later contradicts is a lie that can be found out, by the rules already built for lies.
- When a party is overdue, the family's complaint (a counted line in the log today) comes from a named person, and is something they tell others.

**Who comes.** Kin first; failing kin, a friend in town, as Edda's old teacher is. As appendix A stands, a death brings someone for 6 of the 18 adventurers: Hal, Dunmore, Hob, Ivo, Linna and Edda. Tamsin's family are two days away, and the six adventurers outside the cast name nobody. Proposed: at the start of a campaign, each adventurer with nobody in town gains one generated tie (a landlady, a drinking friend, a sweetheart), which is also a first anchor for the generated households.

Everything else about townspeople reaches the clerk through what other people say.

## 7. Clients

### 7.1 Who the clients are

The first draft regrouped the 48 clients into a pool of 15 to 20 townspeople, each posting several jobs. The quests do not fit that. Most of their clients live in the country, a day to three out, and each already comes back about once a month (section 0.2, items 6 and 7). Regrouping would mean rewriting who brings each job: the goatherd from Upper Hennet would become someone else.

**Instead, each client becomes a person, by where they live** (decided: question 10, which revises the decision at the top of this document):

| Reach | Who | How many | What they are |
|---|---|---|---|
| **Town** | They live in Thornwick: the brewer at the Barley Mow, the miller at Tallow Mill and his daughter, the wine merchant, the master weaver, the constable, the banker | 13 people, 13 quests | Townspeople, with everything in section 1: a home, ties, the day and the evening, gossip. They count double in the town's standing. |
| **Country** | They live a day or more out: the goatherd at Upper Hennet, the ferrywoman at Marsh End, the mayor of Kell | 28 people, 28 quests | Townspeople of reach `country`: a record, memories, a view of the guild. No day, no evening, and no gossip until the region gives them somewhere to meet. Not in the town's standing: their view moves their own work (section 8.1). |
| **Passing** | One-off by nature: an heir, a valet, a peddler, a caravan master | 7 quests | Text, as today. No record and no memory. |

The decision's aims are kept. **Several jobs:** every client comes back each month with theirs, and a household may post two (the miller and his daughter). **Remembering:** every client but those passing remembers how the last went. **Telling others:** town clients tell, in the places of section 2.

Each quest file names its client by id, except a passing one. A client's record carries what the quest file's `client` block holds today (name, and a line about them), so the intake conversation reads the same.

| Quest file today | With clients as people |
|---|---|
| `"client": {"name": "Hob Fenner", "about": "goatherd from Upper Hennet"}` | `"client": "hob_fenner"` |

A passing quest also comes back each month today, so the sole heir is a sole heir every month. A `once` mark on a quest would end that. It belongs to the quests, not to this design.

### 7.2 A client remembers

A client is added to the event of their job coming home, with a part of their own, `client`, and an appraisal by how it went. So:

- **They remember it,** by the usual fading.
- **Their view of the guild moves** (section 8).
- **Town clients tell others,** by gossip, where they meet people. Country clients keep it until the region gives them somewhere to meet.
- **Their next visit shows it.** At intake a client's patience, and the most they will pay, start higher or lower by their view. A client with a very low view takes their work elsewhere: their job sits out some months (section 8.3).
- **What they say at the desk changes.** Greetings by their view, as tradespeople already greet by standing.

A client knows what anyone in their place would: whether the job was done, and whether anyone died doing it. They learn nothing else about how it went unless someone tells them. How a client comes to know the result (the day the party is debriefed, or the day the board shows it) is for the build brief to settle against the code.

### 7.3 What does not change

The intake conversation, the haggle, the client's rumour about the job, and what the client believes about its difficulty are as today. They are drawn per quest on the quest's generator.

## 8. The guild's standing in town

### 8.1 What it is

Each townsperson holds a view of the guild, from -50 to +50, built the way a person's view of the clerk is built: a total over what they remember, own and second-hand, that the guild had a hand in, each fading with its memory.

The town's standing is the average over the townspeople who live in town, weighted so that town clients and tradespeople count double, and everyone else once. It is one figure.

**Country clients are not in it** (decided: question 12). Each one's own view already moves their own work: whether their job comes back each month, and their patience and pay at intake. Counting them in the town's figure as well would make a failure in the country cost twice, and the figure is what tradespeople settle toward, and they hear only the town. The region gets figures of its own when it is designed. Districts each get their own later, if the region needs it.

Event types gain a `standing` entry beside `reputation`: how it counts for the townsperson it happened to, and for one who hears of it.

### 8.2 What moves it

| What happened | To them | Hearing of it | Who knows first |
|---|---|---|---|
| A job done well | +4 | +1 | The client |
| A costly success | +1 | 0 | The client |
| A job failed or abandoned | -5 | -2 | The client |
| A death on a job | -2 | -1 | The dead person's kin |
| A death, told plainly and paid for at the desk | +2 | +1 | The kin |
| An adventurer's debt unpaid for a fortnight | -3 | -1 | The creditor |
| A brawl an adventurer started | -2 | -1 | Who was there |
| An adventurer helped a tradesperson, or did side work well | +1 | 0 | Them |
| The clerk's room and board in arrears | -2 a week | -1 | The landlady |
| A tradesperson left waiting or sent away | as their standing moves today | 0 | Them |
| A member retires into town life | +1 | 0 | Their neighbours |
| The clerk warned at the monthly review | -3 | -2 | Whoever hears |

This replaces the draft table in `gossip-lies-standing.md` section 6.2. Two rows there had nothing behind them: tradespeople's bills are paid at once, so none is ever unpaid, and "a scandal" was not defined. The arrears that exist are the clerk's own, to the landlady. A dismissal ends the campaign (`Career.dismissed`), so it has no row.

A false story moves standing as a true one does, until it is corrected: the same rule as the clerk's reputation.

### 8.3 What it does

| Effect | Rule | Draft |
|---|---|---|
| The work offered | **At the monthly refill.** Each quest goes back into the pool with a chance by its client's view, rolled on a generator of its own. A client who sits out a month has taken the work elsewhere. The daily draw stays uniform. | Always at -10 or above; 50 in 100 at -30; 25 in 100 at -50; in a straight line between |
| How much work | Below the low mark, one slip fewer a day. Nothing more above the high mark: the pool is the limit. | -1 below -25, never under one |
| Tradespeople | Each tradesperson's standing with the guild settles, once a month, a step toward where the town's standing puts it. | 5 points a month |
| Clients at the desk | Starting patience and the ceiling on what they pay. | up to a quarter either way |
| The review | Section 8.4 |

**Why the refill and not the daily draw.** One or two slips a day draw about 42 quests a month from a pool of 48, less those in play, so the pool is nearly empty by the month's end (section 0.2, item 7). Weighting the daily draw would mostly change the order the quests arrive in, and touch only the few left at the month's end. An extra slip a day would only empty the pool sooner. At the refill, a client who sits out a month is a visit the clerk does not get, which is what "work going elsewhere" means.

So a good name is not more work. It shows in better terms: patience and pay at intake, and tradespeople's prices. More work for a good name needs more quests than the pool holds, which is a question for the quests.

The refill changes which quests come in, so it changes the game from the first month it is switched on.

### 8.4 The review

The monthly review weighs four parts. **Default: the guild's standing does not become a fifth.** It already reaches the review through profit (better work) and quota (more of it). This is an open question for David (section 16).

### 8.5 What the player sees

Never a number. The clerk learns the town's regard from:

- how clients greet them and how long they will wait;
- what adventurers bring back from town under "What's the talk?";
- one line in words on the month's summary: "The town speaks well of the guild", or "Work is going elsewhere".

## 9. What the player sees, in sum

Nothing is drawn. No new screen.

| Where | What is new |
|---|---|
| The hall | Some days someone is "out" where they would have been at a table, and cannot be talked to until tomorrow. |
| The chat | A topic for advice. Openers about what they did last night. Rumours that name townspeople as the source. Backstory that names real people. |
| The desk | Clients who come back and remember. Kin after a death. |
| The month's summary | A line on the town's regard. |
| The clerk's files | Debts and new tastes are **not** on file. The clerk learns of them by being told. |

## 10. Who reads each new thing

For everything newly stored, every place that reads that kind of thing today, and what it does with the new one. The gossip brief's first draft missed this, and it cost two rounds of review.

| New thing | Who reads that kind of thing today | What each does |
|---|---|---|
| **A townsperson** (a `Person` who is not an adventurer or staff) | `People.find`, `People.everyone` | Found by id. `everyone` gains a way to ask for the guild only, and the clerk's review (`Reputation.average`) asks for that. |
| | `find_adventurer`, used throughout to resolve a person | Still adventurers only. Code that must reach townspeople uses `People.find`. |
| | The hall rows and every view | Never listed. A townsperson appears on screen only by name, in what someone says. |
| | The weekly drift, hall news, the weekly repaying of trust, taking sides in a feud, the backstory rebuild | Each is checked: drift and hall news stay roster-only; repaying and the backstory rebuild cover everyone. |
| | The scramble test | A townsperson's spirits, coin, view and whereabouts are hidden truths, and join the list. |
| **A memory held by a townsperson** | The opener, wording in talk | Never: the clerk does not talk to townspeople. |
| | Gossip's "what can I tell" | Yes: this is how they pass things on. |
| | The clerk's reputation | A townsperson's view of the clerk is kept as an adventurer's is, but is not in the review. |
| | Grievances, who needs comfort, the pull on morale | Grievances and comfort are hall matters: no. Morale: yes. |
| **A client's part in a job coming home** | `EventLog.rememberers`, which forms memories | The client forms one. They must be found by `People.find`, not `find_adventurer`. |
| | The clerk's file wording for the event | Unchanged: the wording names the party, not the client. |
| | The relations rules for the event | No rule names `client`, so none fires. |
| | Reputation and career, which read this event's losses | Unchanged. |
| **`room_today` set to `out`** | Hall seating | Not seated. |
| | Counting yard days and training | Not counted. |
| | The room views and "look in on a room" | Not in any room. The hall row says "out". |
| | Send to a room, exams, sparring, the infirmary | Each overrides going out, as it overrides the hall today. |
| | `talk()`, which checks only `is_in_town()` | Refuses someone who is out: "Hal has gone out for the day." |
| | Requests and farewells at the desk | Each brings them back, as an order does. Their draws are unchanged. |
| | A party just back, waiting to be debriefed | Its members do not go out that day. |
| **Where someone is of an evening** | Nothing today | The evening step only. Cleared each morning. |
| **A debt** | Nothing today | The activity choice, morale, the creditor's view. Not on the clerk's file. |
| **A tie from a backstory fact to a townsperson id** | Talk's wording of a fact; `sim.find_adventurer` on each name in it | Resolves through `People.find`. |
| **A townsperson in a rumour's chain** | `Gossip.check_caught`, which drops a chain that leaves the roster and staff | Follows it through townspeople too. |
| | `RumourWords`, which names the source | Looks the name up among everyone. |
| **A quest's client as an id** | Intake, the board's slip, the debrief sheet, the file wording | Each shows the client's name, from their record. |
| | `Townsfolk.is_known_person`, which accepts a quest id as a tie | Ties to clients are to the person now; quest ids are no longer accepted. |
| **The guild's standing** | Nothing today | The monthly refill, the slips a day, the monthly settling of tradespeople, the month's summary. |
| **A generated townsperson** | `PERSON_SAVE_SKIP`, which leaves name, sheet, facts and the rest out of a save as content | A generated person has no content record, so their made record (name, age, temperament, ties) is saved with them. A written person's is not. |
| **A country client** | `People.everyone` | Asked for with the town. Never in the day's or the evening's steps, and left out of the town's standing. |
| **The day's count of tells** | `HallLife`, which makes it and throws it away | Made on `Simulation` each morning, read by hall life and the evening. |
| **The quest pool's refill** | `_refill_quest_pool`, on the first of the month | Rolls each quest's chance by its client's view. |

## 11. What must change first

Work that makes room for the town without changing the game. Each is its own commit with the golden masters' traces unchanged.

1. **Gossip takes people.** Retype `Gossip`, `RumourWords` and the parts of `Relations` they call from `Adventurer` to `Person`, with the adventurer-only parts (class, rank, talents) asked for only when the person is one. Look people up with `People.find`.
2. **Memories form for anyone.** The step that forms memories when an event is written finds people with `People.find`.
3. **Make room in `Simulation`.** Architecture phase 6 begins here: the desk's morning visits (slips, applicants, requests, farewells) move out to a file of their own, since death notices and client visits change that code anyway.
4. **`People.everyone` says who it means.** A way to ask for the guild only; every caller chooses.
5. **The day's count of tells lives on `Simulation`** (section 4).

## 12. Build order

Each is one pull request, playable, in order. Those that change the game re-record the golden masters in a commit that says so.

| # | Pull request | Changes the game | Done when |
|---|---|---|---|
| 0 | **Memory.** Find why memory after a year rose to 189 MB and bring it under 150, before anything is added. | No | The benchmark is within every limit. |
| 1 | **Room for the town** (section 11). | No | Traces unchanged; `Simulation` has room; gossip's tests pass with a made-up non-adventurer in a pair. |
| 2 | **Townspeople and places.** `Townsperson`, the records for those the backstories name, the tradespeople and the landlady, the generated rest, the twelve places, ties in place of names, and the fixes to names and places in section 1.2. They exist, are saved, and do nothing. | No | Everyone has a tie; a save and a load give the same town; nothing on screen moves. |
| 3 | **Clients.** Town and country clients as people (section 7.1); quest files name a client by id; the client's part in a job coming home; greetings by their view. | Yes | A client who was failed is harder at their next intake; the intake reads as before for a client with no history. |
| 4 | **Downtime.** Going out as a day's choice, the evening as a night step, the fifteen activities, their effects and outcomes, debts, and talking about it. | Yes | Over a campaign every activity is done; effects stay small beside a quest's; an untold outcome lights the hall row; with downtime off, traces are unchanged. |
| 5 | **Gossip in town.** People who meet of an evening tell each other; townspeople meet each other. | Yes | A job's outcome reaches a townsperson who was not the client, with a chain; a rumour told to the clerk names a townsperson as its source. |
| 6 | **Advice.** The topic, whether it is taken, how it turned out. | Only when used | Advice moves the choice by trust; a bad outcome costs trust once. |
| 7 | **The desk.** Kin after a death; the overdue complaint from a named person. | Yes | A death with kin in town brings one to the desk; each answer moves their view by its rule. |
| 8 | **The guild's standing.** Views, the town's figure, the monthly refill, slips a day, tradespeople settling, the summary's line. | Yes | The figure equals a total recomputed from memories; a client failed again and again sits out months; the figure falls with a run of failures and rises with a run of good work. |

Benchmarks: one after pull request 5 and one after 8.

## 13. Numbers

All first drafts, under `town`, `advice` and `standing` in `data/tuning.json`.

| Key | Draft | Meaning |
|---|---|---|
| `town.size` | 50 | Townspeople, written and generated together |
| `town.out_percent` | 15 | Base chance someone goes out for the day instead of where the room roll put them |
| `town.evening_out_percent` | 60 | Base chance someone goes out of an evening |
| `town.outcome_percent` | 8 | Base chance an activity has a notable outcome |
| `town.effects.*` | section 3.4 | Sizes of the everyday effects |
| `town.debt_morale` | -1 | Morale each week a debt stands |
| `town.stranger_liking` | from `Chemistry.starting_feeling` | The default feeling where none is kept |
| `town.tie_liking.*` | section 1.3 | Starting feeling by kind of tie |
| `advice.days` | 7 | How long advice holds |
| `advice.trust_floor` | 40 | Trust at or below which advice does nothing |
| `advice.went_well_trust`, `advice.went_badly_trust` | +2, -3 | |
| `standing.cap` | 50 | Bounds of a view, and of the town's figure |
| `standing.client_weight` | 2 | How much a town client or tradesperson counts in the average; anyone else in town counts 1, and country clients not at all |
| `standing.refill.*` | section 8.3 | The chance a quest goes back into the pool, by its client's view |
| `standing.slips_below` | -25 | Below this, one slip fewer a day |
| `standing.trader_step` | 5 | Points a month a tradesperson settles toward the town |

## 14. Speed and memory

The limits are in section 0.3. Estimates for 50 townspeople beside 100 adventurers:

| Cost | Estimate | How it is kept there |
|---|---|---|
| The evening step | 4 to 8 ms a night | One choice per person; groups by place; the telling step is the same one the hall runs, capped at two tells each across the whole day. |
| Townspeople meeting by day | 2 to 4 ms | Only at their workplace and home; groups of two or three. |
| The monthly refill | none | One roll per quest, once a month. |
| Standing | none daily | Kept up as memories form, like reputation. |
| Memory: feelings | about 1 MB | Kept only for ties and people met (section 1.4), not for every pair. |
| Memory: memories and beliefs | 15 to 25 MB | Measured, not dropped. If pull request 5's benchmark calls for less, a townsperson forms fewer: only of what the guild had a hand in, or what happened to someone they know. |

**This design drops no state.** The first draft dropped a townsperson's faded memories. That would have broken things. A memory is never removed today (`Memory`), and each person's `clerk_memories` points into the list by position, as their view of the guild will, so dropping one shifts every later one. A faded memory also still counts toward a view at its floor, so dropping it would have moved views and the standing. Forming fewer avoids both. Country clients cost little: they form a memory only when their own job comes home.

Memory was over its limit when this was written. Pull request 0 came first for that reason and brought it to 146 MB, and the limit is now 300 MB. The town's own cost is measured at pull requests 5 and 8.

## 15. Content needed

| For | What | Rough count |
|---|---|---|
| Townspeople | Records for those the backstories name (10), town clients (13), tradespeople (5, one of them a client) and the landlady | 28 |
| Country clients | Short records: a name, a home, a line about them | 28 |
| Generated people | Name lists by people, and household templates | 5 templates |
| Places | Records | 12 |
| Activities | Records, with weights, effects and outcomes | 15 |
| Quests | A client id on each but the 7 passing | 41 edits |
| Backstory | People named by id where a record exists | about 20 facts |
| Talking about downtime | An opener and an answer per outcome, by how it went | 30 |
| The town as a source | "My mother says" variants for rumour lines | 10 |
| Advice | The clerk's lines, taking it, ignoring it, how it turned out | 25 |
| Clients | Greetings by their view | 15 |
| A death at the desk | The kin's lines and the clerk's three answers | 15 |
| The month's summary | The town's regard, in five bands | 5 |

Everything can ship as drafts. The writing is the larger part of this work.

## 16. Open questions for David

All nine were settled on their defaults by David on 4 December.

| # | Question | Default |
|---|---|---|
| 1 | Who among the people named in backstories is alive and in Thornwick? | The ten in appendix A. |
| 2 | The name clashes in section 1.2. | Rename the fewest: "old Pell" in the quest, Jory Ferrow, and the curate of St Bride's. Aldric is one man; so is Quell. Hester Pike's renaming is decided (question 13). The lesser echoes stay. |
| 3 | Which clients live in town, which in the country, and which are passing? | Appendix B. |
| 4 | Does the guild's standing become a fifth part of the review? | No (section 8.4). |
| 5 | Can an adventurer court or marry a townsperson? | Yes, as an activity and a tie; no hall exchange. |
| 6 | Do staff go into town? | No. They stay out of town. **Changed by David on 4 December:** they take part in gossip at their posts (section 4). |
| 7 | Should going out by day take people from the hall at all, or should the town be evenings only? | A modest share by day (section 3.1). Evenings only is the safe fallback if the hall feels thin. |
| 8 | Does a generated townsperson differ run to run, or is the town fixed by the campaign's seed alone? | By seed: the same seed gives the same town. |
| 9 | The twelve places. | As listed in section 2, with the Barley Mow as the inn and Tallow Mill as the mill. |

**Decided after the review.** The four questions the review raised, settled so the build brief can start.

| # | Question | Decided | Why |
|---|---|---|---|
| 10 | Clients by where they live, or a pool of 15 to 20 regrouped from the 48? | **By where they live** (section 7.1). | The content puts most clients in the country, and every client already comes back each month. A pool would mean rewriting who brings each job, for no gain the monthly return does not already give. |
| 11 | Can the clerk talk to someone who has gone out for the day? | **No, until they are brought back.** Any order brings them back, and so does coming to the desk. | Going out has to cost the clerk something, or the town is only flavour, and advice ("get out more") has to be a trade-off. Being able to send for them keeps the cost small and the player never stuck. |
| 12 | Do country clients count in the town's standing? | **No.** Their view moves their own work only. | It is the town's regard, and tradespeople settle toward it. Counting the country as well would charge a country failure twice. The default was yes; the review of section 8 changed it. |
| 13 | Is the orchard keeper Hesta's mother and Brannoc's wife? | **Yes, renamed Elspeth Pike.** | It ties a client to the cast at no cost: fail her and Dunmore hears it from family. The new name ends the echo with Hester Lune. |

## 17. Requirements covered

| Requirement | Section |
|---|---|
| TWN-1 40 to 60 unseen people on the same systems | 1 |
| TWN-2 everyone is tied to someone | 1.1, 1.3 |
| TWN-3 a list of places, never drawn | 2 |
| TWN-4 free time, and wanting to talk about it | 3, 3.5 |
| TWN-5 a choice for the day and the evening | 3.1, 3.3 |
| TWN-6 the activities | 3.2 |
| TWN-7 real, small effects | 3.4, 3.5 |
| TWN-8 the clerk can recommend | 5 |
| TWN-9 advice is remembered | 5 |
| TWN-10 something to tell shows in the hall | 3.5, already built |
| TWN-11 townsfolk at the desk only for work and deaths | 6 |
| `gossip-lies-standing.md` section 6, the guild's standing | 8, replacing its tables |

## Appendix A. Who in the backstories lives in Thornwick

From the facts on the sheets and the people listed in `docs/cast/`. For open question 1.

**Alive and in Thornwick: ten, written as records.**

| Person | Tied to | Tie | Where | Note |
|---|---|---|---|---|
| Mags Dray, 47 | Hal Dray | kin: mother | Lower Quay, a fish stall | Thinks the guild a waste of a good pair of legs |
| Tib Dray, 15 | Hal Dray | kin: sister | Lower Quay | In the cast document, not in a fact |
| Rosie Dray, 12 | Hal Dray | kin: sister | Lower Quay | Runs messages, and wants to be a courier |
| Brother Teague, seventy-odd | Hal Dray | friend: his old teacher | the quay, every morning | |
| Brannoc Pike, 61 | Dunmore Pike | kin: elder brother | Anvil Row, the family forge | Thinks guild work is beneath a Pike |
| Hesta Pike, 19 | Dunmore Pike | kin: niece | Anvil Row | Brings him pies; sent him to the guild. Her mother keeps the Pike orchard (q035) |
| Nan Ostry, 58 | Hob Garrity | kin: cousin | Homes | He lodges in her back room |
| Gil Kesh, 55 | Ivo and Linna Kesh | kin: father | Tanners' Row, the tannery | |
| Brother Anselm | Edda Quill | friend: her old teacher | the temple almshouse | Blind; she reads to him on Sundays |
| Master Ambrel | Isaura Vell | rival | the Collegium | Signed the letter asking her to leave |

**Dead: eleven.** Agnes Oxley, Tobiah Marle, Corporal Hay, Oswin Quill, Bet Garrity, Aldric Ferrow, Lady Orrin, Rosa Kesh, Corin, Pell and Agnes Pryce. They stay names in facts.

**Alive and elsewhere: thirteen, waiting for the region.** In Saltmarch: Lys Ashby, Mother Grell, Tilde Quill, Ansel and Hedda Voss, and Master Corran Hale. At Lower Wend: Rafe, Maud, Pip and Wat Ferrow. In Cray's Fen: Tobin Pryce, and the Lady under the Fen. In the western forests: Caelith Vell. Corporal Hay's mother, unnamed, lives at Wendle, a walk out; Dunmore takes her what he can spare each month.

## Appendix B. The clients, by where they live

By each quest's `about` line and text. For open questions 3 and 10.

**Town: 13.**

| Quest | Client | Note |
|---|---|---|
| q006 | Dunstan Hale, brewer at the Barley Mow | The inn (section 2) |
| q007 | Tilly Brook, of Mill Lane | Her grandmother is a first anchor for a household |
| q009 | Brother Cuthbert, curate of St Bride's | Renamed from Brother Anselm (section 1.2) |
| q011 | Amos Weir, miller at Tallow Mill | One household with q014 |
| q014 | Ruth Callow, the miller's daughter | One household with q011 |
| q012 | Cedric Vane, wine merchant | The cooper and his sons owe him |
| q015 | Agnes Loom, master weaver | |
| q028 | Gideon Halloran, glass merchant | |
| q032 | Magister Quell, of the college | One man with the mage trader |
| q035 | Elspeth Pike, of the Pike orchard | Renamed from Hester. Brannoc's wife and Hesta's mother (question 13) |
| q037 | Salter Bramwell, salt merchant | |
| q042 | Aurelian Gold, banker of the Exchange | |
| q046 | Constable Ferris, of the town watch | |

**Country: 28.** Hob Fenner (q001, Upper Hennet), Marta Clew (q002, Hennet), Ada Wick (q003, the Brindle road), Mother Ilse (q005, Hollin), Osric Pym (q008, cheesemaker), Nell Harrow (q010, Westcombe), Ellis Marr (q013, steward to Lady Ambry), Bess Arden (q016, Wardens' End), Father Colm (q017, the hill parishes), Walt Ashby (q018, Ashen Wood), Brother Tomas (q019, the bishop's secretary), Mags Reedy (q020, Marsh End), Deacon Hollis (q022, Pellow), Jory Penhale (q025, Gull Cove), Tam Shearling (q026, Fallow Ford), Abbot Wyn (q027, St Aldo's), Eda Rook (q029, the high pasture), Sela Brann (q030, Sallow), Gareth Moor (q031, Highmoor), Ned Gallow (q033, Gallows Hill), Brother Aldous (q036, the lake priory), Mayor Dorrit (q039, Kell), Captain Ysolde Barr (q040, the border watch), Ned Larch (q041, the drovers' guild), Mistress Kestrel (q044, the Kestrel mine), Marshal Teague (q045, the border office), Agatha Penn (q047, Coldwater), Abbot Simeon (q048, the ruined abbey).

**Passing: 7.** Piers Lomond (q004, nephew and sole heir), Fenwick Tull (q021, travelling peddler), Rowan Fennick (q023, a distant cousin of the late lord), Kit Sorrel (q024, agent for a city fletcher), Mistress Varga (q034, caravan master), Mister Crane (q038, valet to Lord Ashcombe), Lucan Holloway (q043, the lady's nephew).

The close calls: Osric Pym and the two merchants could each go either way, and the steward and the bishop's secretary could be passing. Moving one changes a count by one and nothing else.
