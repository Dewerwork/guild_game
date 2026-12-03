# Build Brief: The Town

3 December 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns `town.md` (the design) into work. Read the design first: it holds the rules and the reasons. This brief says what to build, where, in what order, and how to know it is done. Section numbers such as (design 3.1) point into the design. Requirement IDs such as (TWN-5) point into `conversation-system-requirements.md`.

It covers nine pull requests, numbered 0 to 8 as in the design's section 12. The design's questions 10 to 13 are decided; questions 1 to 9 take their defaults (section 19 here).

---

## 1. What this delivers

When the nine are done:

- Thornwick has about 50 people who are never drawn: the families and friends the cast's backstories name, the town's clients, the five tradespeople, the landlady, and their households. Each is tied to someone. Another 28 clients live in the country.
- Every client but those passing through is a person who remembers how their last job went, greets the clerk by it, and in town tells others.
- Adventurers sometimes go out for the day, and every evening most of them go out or stay in. What they do has small, real effects, and now and then something worth telling, which they bring to the desk.
- News crosses the guild's door both ways. "My mother says the reeve won't use us again."
- The clerk can advise someone how to spend their time, and is remembered for how it went.
- When someone dies, their kin or a friend comes to the desk.
- The town holds a view of the guild. A client who has been let down takes their work elsewhere, and the month's summary says, in words, how the town speaks of the guild.

## 2. Where to start

- **Base branch:** the default branch, `claude/pensive-gauss-91me3q`, after the design's pull request is merged. The README says 1327 tests pass.
- **One pull request at a time**, each merged before the next starts, in the order of section 15. Pull requests 6 and 7 may swap.
- Restart the working branch from the base before each one.

## 3. House rules this work must keep

The fifteen rules in `gossip-lies-standing-build-brief.md`, section 3, all hold: own generators, what the clerk is offered depends only on what the clerk knows, the screen reads only the views, hard facts never change, actions are recorded, `Simulation` does not grow, new state is declared, a saved shape bumps `SaveFile.VERSION`, content lives in `data/`, new tuning goes in both files, a feature is switched on where the guards run, game changes re-record the golden masters, checks before each pull request, say who reads it, no dashes. Read them there. The town adds these:

1. **"Out", never "town", in code for a day spent out.** `is_in_town()` and `Place.IN_TOWN` already mean here rather than away (design 0.2, item 9). The room is `out`; the hall row says "out".
2. **No memory is ever removed.** `clerk_memories`, and from pull request 8 `guild_memories`, point into `memories` by position (design 14).
3. **Staff stay as they are** (design question 6). They form no memories, go nowhere, and are never in the day's or evening's steps. Where this work widens a look-up from adventurers to people, it must not widen it to staff by accident.
4. **A townsperson is never on the screen.** They appear only as a name in a line. Every new hidden field on `Townsperson` joins `Visibility.HIDDEN`, and `tests/test_scramble.gd` gains a townsperson.
5. **A country client never enters the day's or the evening's steps,** and is never in the town's standing (design questions 10 and 12).
6. **No two people who can be a rumour's source share a first name** (design 1.2). `GameData.validate()` checks written records; the generator checks its own.
7. **New generators, each keyed so it shifts nothing else:** `"%d|town"` (making the town, once), `"%d|out:%s:%d"` (person, day), `"%d|evening:%d"` (day), `"%d|refill:%d:%s"` (month, quest). Nothing here draws from the main generator.
8. **Each pull request that changes the game has a switch,** on in `data/tuning.json`, off in `tests/fixtures/tuning_brief.json`, and on in `Golden.SETTINGS` (`tools/golden.gd`). Section 16 lists them.

## 4. What exists that this work changes

| Piece | Where | What this work does with it |
| --- | --- | --- |
| `Person`: identity, spirits, temperament, memories, relations, coin | `sim/person.gd` | `Townsperson` extends it (section 7.1). |
| People look-ups: `People.find` (adventurers, then staff), `People.everyone`, `People.name_of` | `sim/people.gd` | Find townspeople; `everyone` is split so each caller says who it means (section 6.3). |
| Townsfolk and place records, validated, used by nothing; one place, no townsfolk | `sim/townsfolk.gd`, `sim/places.gd`, `data/townsfolk/`, `data/places/` | Gain fields and records (section 7). |
| Gossip and rumour lines, typed to `Adventurer`, finding people with `find_adventurer` | `sim/gossip.gd`, `sim/rumour_words.gd` | Take any `Person` (section 6.2). |
| Memories form for adventurers only | `Simulation._write_event` (about line 5016) | For townspeople too, never staff (section 6.4). |
| The day's count of tells, made and thrown away in the morning | `HallLife.run` (`sim/hall_life.gd`, line 70) | Lives on `Simulation` for the day (section 6.5). |
| The morning's room roll | `Rooms.choose`, `Simulation._choose_rooms` | A second roll may send someone out (section 9.1). |
| The night steps | `Simulation.NIGHT_STEPS` | The evening is the first of them (section 9.2). |
| `talk()`, which checks only `is_in_town()` | `Simulation.talk` (about line 1366) | Refuses someone who is out (section 9.1). |
| A quest's client: `{"name", "about"}` on each quest | `data/quests/*.json`, `Quest.from_def` | A client id; the record holds the name and line (section 8). |
| The quest pool, refilled on the first of each month | `Simulation._refill_quest_pool` (about line 3106) | Each quest's return rolls by its client's view (section 13.3). |
| The clerk's reputation: views totalled over memories | `sim/reputation.gd` | The pattern for the guild's view (section 13.1). |
| Backstory facts naming people by display name | `data/cast/*.json`; `HallTalk` (line 448) keeps only adventurers as refs | Name townspeople by id (section 7.5). |
| The scale world: 100 adventurers standing in for the town | `tools/scale_world.gd` | Gains the real town (section 5.3). |

---

## 5. Pull request 0: memory

The design records 189 MB after a year at scale, against a limit of 150. Nothing is added to the game until that is understood.

### 5.1 Find what it is

1. **Which figure.** `tools/bench.gd` reports memory at the start, after the play, after the replay, and at its peak. `architecture.md`'s last figure (136 MB at the end of phase 5) is "one simulation's memory after play". Find which of the four the 189 is, and measure all four again on the default branch.
2. **That the first simulation is freed.** `measure()` sets `played = null` before the replay. If anything still holds it (a reference cycle through an object that keeps `sim`), "after the replay" holds two simulations. Compare "after the replay" less "after the play" with "after the play" less "at start".
3. **What grew.** `_counts()` gives memories, beliefs, rumours, events, what the clerk knows, pairs and runs. Measure them on the merge before gossip (the year at scale recorded in each pull request's "recorded again" commit is the comparison) and now, and set the memory each kind takes beside its count. The likely suspects are beliefs (gossip adds a row per tell), heard memories (each carries a `felt` map) and conversations kept for the year.

### 5.2 Fix it

- **Waste first:** anything kept that nothing reads, anything copied that could be shared, a leak. Each fix is a commit that leaves the traces unchanged.
- **Shape second,** and only if waste is not enough: `architecture.md` already plans for beliefs and memories behind one store class that can move to packed columns with nothing outside it changing.
- **Never by dropping state** that a later read depends on (rule 2; `gossip-lies-standing.md` section 10 on dropped beliefs).

### 5.3 The scale world

`tools/scale_world.gd` says its 100 adventurers stand in "for the load the town's people will put on the systems everyone shares". From pull request 2 there is a real town. **Decision:** the scale world keeps its 100 adventurers and gains the real town and country clients on top. It is the harsher load, so a limit met there is met in play. If the town's benchmarks (pull requests 5 and 8) fail only because of the stand-ins, say so in the pull request and ask David whether the scale world should shrink to about 50 adventurers beside the town (section 19).

**Done when:** the benchmark is within every limit, `architecture.md`'s budget table has the new figures and what was done, and the traces are unchanged.

---

## 6. Pull request 1: room for the town

Nothing in this pull request changes the game. Every commit leaves both golden masters' traces unchanged.

### 6.1 Make room in `Simulation`

`sim/simulation.gd` has one line to spare. Move the desk's morning visits out to `sim/desk_visits.gd`, in static functions taking `sim`, as `sim/trip_events.gd` and `sim/journal_lookups.gd` do: receiving slips and applicants, requests and farewells, expiring quests, tiring clients and applicants, and the helpers only they use (section 6.6 lists them with their sizes). Pull requests 3, 7 and 8 change this code anyway. Lower `LIMIT` in `tests/test_simulation_size.gd` to the new size.

### 6.2 Gossip takes people

Retype from `Adventurer` to `Person` everything in `Gossip` and `RumourWords` that a pair in town would reach: `closeness`, `form_heard`, `at_table` (renamed `meet`, with `at_table` kept as the hall's caller), `_tell`, `tellable`, `score_of`, `_close_to_home`, `_knows`, `drift`, `hear`, `_take_in`, `feel`, `unfeel`, `_liking`, `told_by_clerk`, `check_caught`, `caught_costs`, `repay_week`, `RumourWords.info`, `say` and `_names`.

- Replace `sim.find_adventurer` with `People.find` in those functions (`gossip.gd` lines 69, 371, 396, 418, 503, 514, 521; `rumour_words.gd` lines 92, 119).
- What only an adventurer has (rank, class, talents, `on_roster`) is asked for only when the person is one: `check_caught` at line 504 keeps its test for an adventurer and passes a townsperson through.
- `repay_week` (line 593) walks `People.everyone`, not `sim.adventurers`.
- `hear` (line 329) casts to `Adventurer` to call `shift`, which is on `Person`: drop the cast.

### 6.3 `People` says who it means

- `People.guild(sim)`: adventurers and staff, as `everyone` returns today.
- `People.everyone(sim)`: the guild and the town (empty until pull request 2).
- Each caller chooses: `Reputation.average` asks for the guild; `Reputation.rebuild` asks for everyone. List every caller in the pull request with its choice (rule 14).

### 6.4 Memories form for anyone but staff

In `_write_event`, the step that forms memories (about line 5016) finds each rememberer with `People.find`, skips staff (rule 3), and keeps `pending_memories` for an adventurer away. A townsperson is never away. `bench.gd`'s `_counts` counts townspeople's memories too.

### 6.5 The day's count of tells lives on `Simulation`

`Gossip.new_day` is called inside `HallLife.run` (`hall_life.gd` line 70) and its result thrown away at the end. Make it each morning in a new `Simulation.telling` (kind `temporary`, not saved), before hall life, and have hall life use it. The evening (pull request 5) reads the same dictionary, so the limit of `gossip.tells_per_day` holds across the day.

### 6.6 The desk's morning visits, as they stand

Start line and length in lines, on the default branch today:

| Function | Line | Lines | Note |
| --- | --- | --- | --- |
| `_receive_slips` | 2986 | 16 | Draws from the main generator: keep every draw in its order |
| `_receive_applicants` | 3004 | 12 | |
| `_tire_applicants` | 3018 | 16 | |
| `_expire_quests` | 3051 | 14 | |
| `_tire_clients` | 3067 | 15 | |
| `_count_complaints` | 3085 | 12 | A night step |
| `_receive_requests` | 3125 | 35 | |
| `_open_request`, `_would_ask_with`, `_would_ask_not_with` | 3162, 3199, 3219 | 58 | |
| `offer_farewell`, `_farewell_due`, `_receive_farewells`, `_settle_farewell` | 3226 to 3257 | 47 | `offer_farewell` is also called from `romance.gd` line 289 |
| `_exam_to_ask_for`, `_wanted_quest`, `_settle_request`, `_grant_exam` | 3443 to 3525 | 95 | |
| `_ignore_requests` | 3546 | 16 | A night step |
| `_write_asked_for_work`, `_request_context` | 5106, 5278 | 24 | |
| `_settle_sign_up`, `_settle_interview` | 5301, 5339 | 35 | |

About 395 lines, 440 with blank lines. What stays in `Simulation`:

- **The actions** (`see_client`, `set_form`, `post_quest`, `reject_quest`, `see_applicant`, `set_sign_up`, `sign_up`, `turn_away_applicant`) and the views (`client_view`, `form_view`, `applicant_view`, `sign_up_form_view`). Actions are methods on `Simulation` (rule 5). Their bodies may call into `DeskVisits`.
- **A thin wrapper for each step,** since `_run_steps` (line 2801) calls steps by name.
- Tests and tools that call the moved functions directly are changed to call `DeskVisits`: `_open_request` (`tests/test_promises.gd` line 247, `tests/test_ui.gd` line 567, `tools/screenshot.gd` line 182 and others), `_would_ask_with` (`tests/test_romance.gd` line 153), `_wanted_quest` (`tests/test_pinning.gd` line 36). Search for the rest.

`LIMIT` falls by about 370. The size test also fails if the file is more than 400 under it, so lower it in the same commit.

### 6.7 Tests

- `tests/test_gossip.gd`: a pair with a made-up `Person` who is neither adventurer nor staff, as teller and as listener: the score, the drift, the hearing and the chain all work, and `check_caught` follows a chain through them.
- `tests/test_people.gd`: `guild` and `everyone` return what they say; `find` finds no townsperson yet and does not find staff for the memory step.
- Every commit: traces unchanged; `tests/test_simulation_size.gd` passes with the lowered limit.

**Done when:** traces unchanged; `Simulation` has room; gossip's tests pass with a non-adventurer in a pair.

---

## 7. Pull request 2: townspeople and places

The town exists, is saved, and does nothing. Traces unchanged.

### 7.1 `Townsperson`

`sim/townsperson.gd`, `class_name Townsperson extends Person`, with its own `FIELD_KINDS`, `MIXED` and `SAVE_SKIP` tables for its own variables (the `Person` tables cover the rest):

| Variable | Kind | Saved | What |
| --- | --- | --- | --- |
| `work` | content | no, from data | "goatherd", "innkeeper" |
| `lives_at`, `works_at` | content | no | Place ids, or "" |
| `ties` | content | no | `[{"to", "kind", "words"}]`, as validated today |
| `roles` | content | no | `client`, `tradesperson`, `landlord`, `family` |
| `reach` | content | no | `town` or `country` |
| `trader_id` | content | no | For a tradesperson: their trader record |
| `made` | now | yes | For a generated person only: the record they were made from (name, people, age, temperament, work, homes, ties). Empty for a written one. |
| `where` | now | yes | Where they are now: a place id. Set by pull request 4. |

A written townsperson's `sheet`, name, people and age come from `data/townsfolk/` as an adventurer's do (`PERSON_SAVE_SKIP`). A generated one's come from `made`, which is saved: on load, `sheet` is rebuilt from `made`. This keeps a saved town the same even if the templates change.

### 7.2 Where they live in the game

`Simulation.town: Dictionary`, id to `Townsperson`, kind `holds`, saved like `staff` (the `"staff": "{Staff}"` entry in the save table becomes the model for `"town": "{Townsperson}"`). `People.find` looks in it after adventurers and staff. `People.everyone` includes it. `tests/test_field_kinds.gd` and `tests/test_snapshot_complete.gd` gain a `Townsperson` case.

### 7.3 Records

**Townsfolk** (`sim/townsfolk.gd`): `FIELDS` gains `roles` and `reach`; `OPTIONAL` gains `trader`. Validation adds:

- each tie's `kind` is one of `kin`, `spouse`, `sweetheart`, `friend`, `workmate`, `employer`, `creditor`, `rival`;
- `reach` is `town` or `country`; a `country` person has the role `client` and lives at a place outside Thornwick, or at "";
- a `tradesperson` names a trader that exists, and no trader is named twice;
- no first name is shared by two people who can be a source (rule 6).

**Places** (`sim/places.gd`): `FIELDS` gains `meets` (a table size, 2 to 6). `offers` comes with the activities in pull request 4.

**Content** (drafts; section 17):

- Twelve places (design 2), each `"in": "thornwick"`, with the Barley Mow as the inn and Tallow Mill as the mill.
- The ten people of the design's appendix A.
- The thirteen town clients of appendix B, as townspeople with the role `client`. Their quests still carry the old block; pull request 3 links them.
- The five tradespeople, each with `trader`. Magister Quell is one man: the mage trader and the client of q032.
- The landlady. The line in `Simulation._living_week` that names her ("Your landlady took...") keeps its words.
- The fixes to names in design 1.2: rename "old Pell" in the quest, Jory Ferrow, and the curate of St Bride's; q035's client becomes Elspeth Pike.

### 7.4 The generated town

`sim/town_maker.gd`, run once when a campaign starts, on `"%d|town"`:

1. Read household templates from `data/town/households.json`: who a household holds around its anchor (a spouse, a child, an apprentice, a neighbour), each with a chance, an age range, a tie kind and words.
2. Anchors, in order: the written townspeople; then each adventurer with nobody in town (design 6), who gains one tie; then the people the quests mention (design 1.2).
3. Fill until the town holds `town.size` people.
4. Each made person takes a name from `data/town/names.json` that breaks no rule 6, an age, a temperament drawn about `temperament.default` by `town.temperament_spread`, the anchor's home or workplace, and a tie to the anchor.

The same seed gives the same town (design question 8).

### 7.5 Ties in place of names

- A tie gives both sides a starting feeling by its kind (`town.tie_liking.*`, design 1.3). The townsperson's side goes in their `relations`; the adventurer's side goes in the adventurer's `relations`, so gossip's "do they know each other" checks (`relations.has`) see it, and the weekly drift (`Relations.drift_week`) moves it home as it does any feeling. A townsperson's own feelings do not drift.
- **No pair records with townspeople** (`Relations.pairs`): `Relations.ensure`, `compatibility` and `kind_for` are typed to `Adventurer` and read rank and time together. A sweetheart tie is feelings only. This narrows the design's 1.4, which made such a tie a pair (section 18).
- Backstory facts name townspeople by id where a record exists: about twenty facts. `GameData`'s fact check (`game_data.gd` about line 614) accepts an id or a name. `HallTalk` (line 448) keeps a townsperson in the refs it hands the clerk's knowledge, through `People.find`.
- `Townsfolk.is_known_person` still accepts a quest id until pull request 3.

### 7.6 Tests

- `tests/test_townsfolk.gd`: every townsperson has a tie; tie kinds, reach, roles and traders are checked; no first name repeats among possible sources.
- `tests/test_town_maker.gd`: the same seed gives the same town; a save and a load give the same town, generated people included; the town holds `town.size` people; every adventurer outside the cast has someone in town.
- `tests/test_scramble.gd`: a townsperson's spirits, coin, `where` and views are scrambled and no view changes.
- Traces unchanged.

**Done when:** everyone has a tie; a save and a load give the same town; nothing on screen moves.

---

## 8. Pull request 3: clients

Switch: `clients.enabled`. Changes the game.

### 8.1 Records

- The 28 country clients of the design's appendix B become townspeople of reach `country`, with the role `client`, a home place (or ""), and no ties needed: TWN-2 is about the town. `Townsfolk` validation lets a `country` client have no tie.
- Every quest but the seven passing names its client by id: `"client": "hob_fenner"`. A passing quest keeps the block it has. `Quest` validation (`quest.gd` lines 222 to 225) accepts either: an id that is a townsperson with the role `client`, or the old block.
- `Townsfolk.is_known_person` stops accepting a quest id (design 10).

### 8.2 The quest reads the same

`Quest.from_def` (`quest.gd` lines 113 to 118) resolves an id to the client's record and fills `client_name` and `client_about` from it, as it fills them from the block today. A new `client_id` holds the id, or "" for a passing client. Every reader of the client (the intake conversation, `client_view`, `form_view`, the slip, the logs, `_client_debug`, the UI) reads `client_name` and `client_about` and needs no change. The debrief sheet and the file's wording never name the client.

### 8.3 The client's part in a job coming home

The job comes home at the debrief: `TripEvents.write` (`sim/trip_events.gd`) writes `quest_returned` with the survivors as `member` and the clerk as `debriefed`. With `clients.enabled`, the quest's client joins it with a part of their own, `client`, so the client learns how it went on the day the clerk does (design 7.2: this settles when).

- `data/events/quest_returned.json`: `parts` gains `client`; `appraisal` gains `client`, by `tier`, from the triumph's warmth to the wipe-out's anger.
- **Who reads `quest_returned`, and what each does with a `client`** (rule 14):
  - `EventLog.rememberers`: the client forms a memory, at once, wherever they live.
  - The gist and file wording name `{people}` from `witness_subject` and the file's `subject`, both `member`: the client is not named.
  - `Simulation._relate_from_event`: every rule is member to member; none fires.
  - `Reputation.on_formed`: `Reputation.owns` must return false for `client`, so the losses count at their `others` value: the client learns of the deaths, they did not suffer them.
  - Gossip: `quest_returned` is tellable, so a town client can pass it on from pull request 5.
  - Career's `deaths_in` reads `died`, not this: unchanged.
- **A party that never comes back** is never debriefed. The clerk marks it dead (`Simulation.mark_dead`, about line 1775), which writes `marked_dead` for the party's quest. The client joins that event too, as `client`, with the appraisal of a wipe-out. `marked_dead.json` gains the part and the appraisal; its relations and grief rules name no `client`.

### 8.4 At the desk

**The view starts here.** `sim/regard.gd` (`Regard`) is made in this pull request, as `Reputation` was: each townsperson's view of the guild, `guild_view`, totalled over the memories that count toward it (section 13.1). Event records gain a `regard` entry beside `reputation`, and in this pull request only `quest_returned` and `marked_dead` carry one, for the client. Pull request 8 adds the rest and the town's figure.

With `clients.enabled`, after `Interview.draw_client` has drawn as it does today, the client's view moves:

- **patience**, by up to `clients.patience_percent` (draft 25) either way at the cap;
- **the ceiling** on what they pay, by up to `clients.ceiling_percent` (draft 25) either way at the cap.

Nothing is drawn differently: the change is applied after the draw. A client with no memories is exactly as today.

**Greetings by view.** The intake's opening node gains a `{greeting}` placeholder before `{client_text}`, filled from `client_greeting` lines in `data/lines/generic.json` by band (`warm`, `friendly`, `cool`, `wary`, as traders' greetings are banded) and empty for a client with no history. A client record may carry its own `greetings` block, as a trader's does, which wins.

### 8.5 Tests (`tests/test_clients.gd`)

- Every quest names a client who exists, or is passing; `from_def` gives the same `client_name` and `client_about` as the old block did, for every quest.
- A client is in their job's `quest_returned`, forms a memory of it, and is never named in its wording.
- A client who was failed is harder at their next intake; a client with no history is exactly as today, draw for draw.
- With `clients.enabled` off, traces are unchanged.

**Done when:** a client who was failed is harder at their next intake; the intake reads as before for a client with no history.

---

## 9. Pull request 4: downtime

Switch: `town.downtime`. Changes the game. The code goes in `sim/downtime.gd` (`Downtime`) and `sim/activities.gd` (`Activities`, the records and their check), with thin step wrappers in `Simulation`.

### 9.1 Going out by day

- In `_choose_rooms`, in the `daily` branch only (after `Rooms.choose`; never for someone in bed, at an exam or training), `Downtime.goes_out` rolls on `"%d|out:%s:%d"`: `town.out_percent` (15), up by `town.out_full_purse` (5) when their coin is at least `town.full_purse`, and by `town.out_low_morale` (5) below morale 40. If it comes up, `room_today = "out"`. `Rooms.choose` is not touched, so everyone who stays in has the room they would have had (design 3.1).
- Someone just back from a job is never in that branch: `_choose_rooms` gives "" to anyone not `IN_TOWN`, and a party waiting for its debrief is `WAITING_DEBRIEF`. The rule that nobody goes out on the day they come back holds already.
- `room_of` returns `"out"`. `Rooms.NAMES` gains `"out": "out in Thornwick"`; `out` is in neither `DAY_ROOMS` nor `LOOKABLE`.
- **`talk()`** refuses someone whose `room_today` is `out`: "Hal has gone out for the day."
- **Bringing them back.** Every order that sets `room_today` already overrides it: `send_to_room`, exams, sparring, the infirmary, dispatch. `DeskVisits.open_request`, for a request or a farewell, sets `room_today = "hall"` for someone out. No draw changes.
- **Who reads `room_today == "out"`** (the gossip brief's rule 14): hall seating (`HallLife`, line 55) seats only `hall`; `_count_yard_days` counts only the training room; `rooms_view` lists only `LOOKABLE`; the hall row's `has_word` (`simulation.gd` line 1967) calls someone to the counter only from the hall (`hall_scene.gd` lines 250 and 251), so it waits for the next day.
- **The screen.** Nothing today says where someone is who is not in the hall or a room: `hall_scene.gd` (lines 249 to 259) leaves them out, and `main.gd` (lines 1924 to 1932) walks only yard and Magic Room people down the hallway. The hall row already carries `room`; show "out" where the clerk looks for someone, so the player is never left searching. Cover it in `tests/test_ui.gd`.

### 9.2 The evening

`Downtime.evening`, the last of `NIGHT_STEPS` (wrapper `_evening`), on `"%d|evening:%d"`, for adventurers in id order:

1. **Who.** Alive, on the roster, `IN_TOWN`, and `can_sit()` (not badly hurt, not resting), not in bed. `resting` stands for "resting on orders": there is no other such field.
2. **The day first.** Someone still `out` (nobody brought them back) has their day's activity drawn and applied now, from those whose `when` includes `day`.
3. **Stay in or go out:** `town.evening_out_percent` (60), moved by the same purse and morale terms, and by sociability. Staying in is the activity `resting`, at the guild.
4. **What and where.** Out, they draw an activity whose `when` includes `evening` (section 9.3), then a place that offers it.
5. **Effects** (section 9.4), then **outcomes** (section 9.5).
6. `evening_at` (a place id, or "") is kept on them for the rest of the night step, for pull request 5. Kind `temporary`, not saved, cleared each morning.

### 9.3 Activities

`data/town/activities.json`, one record per activity (design 3.2), checked by `Activities.validate` from `GameData.validate()`:

| Field | What |
| --- | --- |
| `id`, `name` | |
| `at` | Place ids or place kinds that offer it. Places gain `offers` now, checked against it. |
| `when` | `day`, `evening` or both |
| `chosen` | false for brawling, which is only ever an outcome |
| `needs` | From this list only: `coin` (at least the activity's cost), `kin_in_town` (a living tie of kind `kin` or `spouse` in town), `sweetheart` (a `sweetheart` tie, or a romance partner on the roster who is out the same evening), `loss` (a memory of a `died` or `marked_dead` within `town.mourning_days`, of someone they liked), `kit_to_mend` (a kit item with a `fix` not yet seen to), `well` (not hurt, fatigue band under 2) |
| `weights` | `base`, and terms by temperament trait, morale band, purse, health, ties and tastes, in the shape `rooms.weights` has |
| `effects` | Section 9.4 |
| `outcomes` | `[{"id", "event", "chance"}]`, section 9.5 |

The fifteen of TWN-6, with brawling not chosen. A friend's choice pulls: an adventurer whose friend (pair kind `friend` or better) has already chosen this evening adds `town.friend_pull` to that activity's weight.

**Tastes.** Sheets have no likes or dislikes for free time. A sheet may carry `"downtime": {"likes": [...], "avoids": [...]}` (activity ids); the cast's are written as drafts. `Adventurer.downtime_tastes` (kind `now`, saved) starts from it, and a new taste (section 9.5) adds to it.

### 9.4 Effects

Small, as state, every time, with no event (design 3.4):

| Effect | How, in the code there is |
| --- | --- |
| Morale | `Person.shift` |
| Coin | `Person.coin`. Spent: drinking, gambling, shopping. Earned: side work, helping a tradesperson, hunting. Shopping buys nothing: adventurers own no shopping today; it spends coin and lifts morale. |
| Tiredness | `fatigue`: resting takes off `town.rest_fatigue` (5) beyond the day's own rest in `_heal_injuries`; training, side work and hunting add `town.work_fatigue` (3). |
| Training | A day out training counts as a day in the training room, if their training room is the yard; a day out studying, if it is the Magic Room. An evening's training or study adds a third: `Adventurer.town_thirds["train"]`, and each third third adds one to `yard_days`. Saved. |
| Healing | An evening's rest adds a third to `town_thirds["rest"]`; each third third calls `heal_one_day` once more on their worst condition. |
| Gear | Nothing wears gear down today, and nothing mends it but the kit `fix` blocks (`eff_see_to_kit`, `hall_talk.gd` lines 914 to 926). Mending sees to one such item from their own coin, as the desk does when the clerk pays, without the clerk. With none, mending is not offered (`kit_to_mend`). |
| Feelings | Plus `town.company_liking` (1) toward whoever they spent it with: through `Relations.change` for another adventurer, in `relations` for a townsperson they are tied to. |

### 9.5 Outcomes

Most evenings leave only their effects. An outcome rolls on the evening's generator, `town.outcome_percent` (8) times the outcome's `chance`. Each is an event of a new type, written with `clerk_knows` false, with the people there as witnesses and the place as a fact `where`:

| Type | From | Parts | Also |
| --- | --- | --- | --- |
| `town_brawl` | drinking, gambling | `started`, `hit`, `saw` | A light hurt from `data/conditions.json` for `hit`; liking down between them |
| `dice_turn` | gambling | `gambler`, `against` | Coin; a loss beyond their purse is a debt (section 9.6) |
| `family_visit` | visiting family | `visitor`, `visited` | Facts `went`: `fell_out` or `made_up`; liking moves |
| `good_catch` | hunting or fishing | `caught` | Coin |
| `heard_in_town` | drinking, helping a tradesperson | `heard`, `told` | Waits for pull request 5 (section 10.5) |
| `new_taste` | any, rarely | `took_to` | Facts `taste`, `likes` or `avoids`; adds to `downtime_tastes` |
| `helped_out` | side work, helping | `helped`, `was_helped` | A townsperson's view moves (pull request 8) |

**Strong enough to tell.** `HallTalk.opener_memory` (lines 330 to 350) volunteers a memory only at `memory.volunteer_at` (40) or more. The survey found two event types that never come up for that reason, `trained_week` (10) and `kit_seen_to` (25). Every outcome's appraisal for the one it happened to starts at 45 or more, with a short half-life, so it is told in the next day or two and then fades. That is TWN-4 and TWN-10: an untold outcome lights the hall row's `has_word` with no new code.

### 9.6 Debts

`Person.debts: Array[Dictionary]`, `{"to", "amount", "since"}`, kind `now`, saved, hidden (`Visibility.HIDDEN`; never on the clerk's file). A week-end step in `Downtime` pays debts from coin, oldest first; while one stands, morale moves by `town.debt_morale` (-1) a week and side work weighs more. A debt unpaid for `town.debt_days` (14) writes `debt_unpaid` once (`debtor`, `creditor`), for the creditor's view in pull request 8.

### 9.7 Talking about it

Each new event type needs, for `LineBank`'s coverage probes (`line_bank.gd` lines 422 to 430): generic opener lines at valence -60, 0 and 60, and a `person.shared` answer for each part that can open. `{place}` is already a placeholder: fill it with the place's name. "What did you get up to?" needs no topic: the opener is the memory.

### 9.8 Save and switch

- New on `Adventurer`: `downtime_tastes`, `town_thirds`; on `Person`: `debts`. Bump `SaveFile.VERSION` with a step that gives each its empty value.
- Add `"town.downtime": true` to `Golden.SETTINGS`, and assert in `tests/test_golden_campaigns.gd` that the campaigns hold outcome events and that someone went out by day.

### 9.9 Tests (`tests/test_downtime.gd`)

- With downtime on, everyone who did not go out by day has the room they had with it off.
- `talk()` refuses someone out; each order and a request bring them back.
- Nobody in bed, badly hurt, resting or away goes out; staff never do.
- Over the year at scale every activity is done; over a golden campaign, downtime's coin and morale per person per month stay under `town.effects_cap`, well below a quest's.
- An untold outcome lights `has_word`, and is the opener.
- Debts are paid from coin; one unpaid for a fortnight writes `debt_unpaid` once.
- With downtime off, traces are unchanged.

**Done when:** over a campaign every activity is done; effects stay small beside a quest's; an untold outcome lights the hall row; with downtime off, traces are unchanged.

---

## 10. Pull request 5: gossip in town

Switch: `town.gossip` (needs `gossip.enabled` and `town.downtime`). Changes the game.

### 10.1 Where townspeople are

`Townsperson.where`, set in the evening step: by day at `works_at` (or `lives_at`); of an evening at home, or at a place that is open in the evening, drawn on the evening generator by sociability. Only reach `town`. Country clients never have a `where`.

### 10.2 Meeting

At each place, of an evening: everyone there (adventurers with that `evening_at`, townspeople with that `where`) in id order, shuffled on the evening generator, split into groups of the place's `meets`. By day, townspeople meet at their workplaces in groups of two or three. For each pair in a group, `Gossip.meet` runs the telling step both ways, with `Simulation.telling` (section 6.5), so the two a day each hold across the hall and the town. No exchange is drawn (design 4).

### 10.3 What changes for a townsperson

As the design's table in section 4:

- **The bond** is the teller's liking for the listener: from `relations` if they have feelings, otherwise the stranger's value. `Chemistry.starting_feeling` reads the sheet's `chemistry`, sociability, and `charisma_pull`, which reads attributes a townsperson does not have: for a townsperson it counts 0.
- **Close to home** (`_close_to_home`, `_knows`): a townsperson knows the people they are tied to, and their kin.
- **Feelings** move only toward people they already have feelings for. No record is made for a stranger (design 1.4).
- **Caught** (`check_caught`): a chain may pass through townspeople.

### 10.4 "My mother says"

When a rumour's source is tied to the one saying it, `{source}` is filled with the tie's `words` ("my mother") instead of the name. `RumourWords` looks the source up with `People.find`.

### 10.5 The outcome that waited

`heard_in_town` (section 9.5) now fires: the outcome is one tell from a townsperson at the same place to them, past the score but within the day's limit.

### 10.6 Tests (`tests/test_town_gossip.gd`)

- A job's outcome reaches a townsperson who was not the client, with a chain through the town.
- A rumour told to the clerk names a townsperson as its source, by tie words where there is a tie.
- Nobody tells more than `gossip.tells_per_day` across the hall and the evening.
- A country client never tells or hears.
- Every belief still agrees with its event on every hard fact, over a replayed golden campaign.

**Benchmark here,** on the scale world with the town (section 5.3), against the limits.

---

## 11. Pull request 6: advice

Switch: `advice.enabled`. Changes the game only when the clerk uses it. Model it on promises, which already hold for some days and are judged (`sim/promises.gd`; `Simulation.make_promise`, `_run_out_promises`, `_settle_promise`).

### 11.1 The topic

- `data/talk/topics.json` gains `advice`, heading "Free time", label "How you spend your time", cost 1, with ask lines by approach. `LineBank.TOPICS` gains `advice` and its answers, with coverage.
- **The choices** are flat ids, as `patch:<id>` and `promise:<kind>:<arg>` are: `advice:<activity>:for` and `advice:<activity>:against`, from `HallTalk.topic_choices` (lines 91 to 130). Only activities whose record carries an `advice` block are offered (draft: about ten to recommend and five to warn against). The list is the same for everyone: what the clerk is offered depends only on what the clerk knows (house rule 2), and the clerk does not know who has a sweetheart.
- It goes through `ask`, as promises do: no new action. `tools/random_player.gd` picks topics uniformly from what is offered, so it exercises advice with no change.

### 11.2 Whether they take it

`Adventurer.advice: Dictionary`, `{"activity", "against", "until", "made", "approach", "done"}`, kind `now`, saved. One at a time: new advice replaces old. For `advice.days` (7) the activity's weight in section 9.3 is multiplied (for) or divided (against) by a factor from the design's table 5: trust (nothing at `advice.trust_floor`, double at 100), discipline against how hard the activity is, half strength against a taste of theirs, half strength and `advice.pressed_liking` (-1) when pressed.

Their answer in the chat says whether they mean to: a line by whether the factor is above 1.

### 11.3 How it turned out

The first time they do the activity within the window (for), or do it anyway (against), `Downtime` judges it from what happened that day or evening: `went_well` (morale up, coin earned, a good outcome), `went_badly` (a brawl, a loss at dice, a hurt), or neither. It writes `took_advice` (`advised`, `advised_them`), facts `activity`, `against`, `went`, and moves trust by `advice.went_well_trust` (+2) or `advice.went_badly_trust` (-3); against, and it went badly, `advice.warned_trust` (+1). Neither, or never done: nothing, and the advice lapses quietly.

`took_advice` has `clerk_parts: ["advised_them"]`, a `reputation` entry by `went`, and is tellable. Its appraisal starts at 45 or more for `advised` (section 9.5), so "You told me to get out more" comes up as an opener.

### 11.4 Tests (`tests/test_advice.gd`)

- Advice moves the choice by trust, and does nothing at or below the floor.
- A bad outcome costs trust once; a good one gives it once; advice never acted on costs nothing.
- The choices offered are the same for every adventurer.
- With advice off, traces are unchanged; with it on and unused, traces are unchanged.

---

## 12. Pull request 7: the desk

Switch: `town.kin_visits`. Changes the game.

### 12.1 Who comes after a death

When an entry is added to `deaths_seen` (at the debrief, at `mark_dead`, and when a search confirms the lost: every way the clerk learns of a death), find a visitor: a living townsperson of reach `town` tied to the dead as `kin` or `spouse`; failing that, as `friend`. With none, nobody comes. The next morning a `DeskVisits` step opens the visit.

### 12.2 The visit

Requests are keyed by adventurer id and skip the dead (`_receive_farewells`; `_die_in_town` clears them), so the visit is its own kind:

- A key, `kin_key(dead_id)` (`"kin:<id>"`), in `SCREEN_KEYS`; `_context_for` chooses a new `KinTalk` context (`sim/kin_talk.gd`) by the prefix.
- A dialog, `data/dialog/kin.json`, registered in `GameData.DIALOG_FILES` and `dialog_spec`. Three answers, as a farewell has three: `plain`, `soften`, `pay`. `pay` gives `town.kin_payment` copper from the desk's money and needs it to hand.
- The view gains a `kin` list beside `requests`, and the UI shows the visitor at the desk as it shows a request (`hall_scene.gd` line 237, `option_tags.gd`, `main.gd` line 1714).
- Left unanswered all day, they go, and that is an answer too (`ignored`).

### 12.3 What it does

The visit writes `kin_told` (`told`, `told_them`), facts `dead`, `answer`. That is how the visitor learns of the death: they are not added to `died`, so what the clerk says is what they first believe.

- `soften` tells a version without the blame. `died` has one soft fact, `blame`. Where the truth had blame, the softened version is a lie by the rules built for lies: a `Beliefs` row with `how: "lie"` and the truth beside it. A survivor's account that reaches them in town contradicts it, and the clerk can be caught (`Gossip.check_caught`, `knows_better`). Where there was no blame, softening is only kindness.
- `kin_told` carries `reputation` by `answer`, and in pull request 8 `regard` by `answer`.

### 12.4 The overdue complaint

`_count_complaints` (now in `DeskVisits`) names the complainant: a member's kin in town, else the quest's client if in town, else nobody, as today. With someone named, the carried line names them, and a `complained_overdue` event (`complained`), tellable, carries the complaint into gossip. `WeekStats.complaints` counts as before.

### 12.5 Tests (`tests/test_kin_visits.gd`)

- A death with kin in town brings one to the desk the next morning, by each way the clerk learns of deaths; no tie, nobody.
- Each answer writes `kin_told` and moves their view by its rule; `pay` spends the desk's money and is refused without it.
- A softened telling of a blamed death is a lie that a survivor's account, told in town, contradicts.
- With visits off, traces are unchanged.

---

## 13. Pull request 8: the guild's standing

Switch: `regard.enabled`. Changes the game. In code it is the guild's **regard**, not "standing": a tradesperson's `standing` already means something else (`sim/market.gd`, 0 to 100).

### 13.1 Each person's view

`Regard`, begun in pull request 3, as `Reputation` is:

- `Regard.on_formed`, called from `Memory.form` beside `Reputation.on_formed` (`memory.gd` line 145), for a townsperson only, appends `{"at", "amount"}` to `guild_memories` when the event's `regard` entry counts for their part.
- `Regard.of` works out `guild_view` on the first read of a day, each event once by its strongest memory, scaled by fading, capped at `regard.cap` (50). `guild_view`, `guild_view_day` and `guild_memories` are derived and not saved; `Regard.rebuild` runs after a load from `People.after_load`.
- `EventLog.RECORD_KEYS` gains `regard`, checked like `reputation` (`_reputation_problems`, lines 377 to 415) except that it needs no `clerk_parts`. A heard memory counts at `others`; the one it happened to at `own`; a client at `own`.

### 13.2 What counts

The design's table 8.2, on these events:

| Event | Part counted as own | `regard` |
| --- | --- | --- |
| `quest_returned` | `client` | By `tier`: triumph, clean success +4 / +1; costly success +1 / 0; retreat, bad failure, disaster -5 / -2 |
| `marked_dead` | `client` | -5 / -2 |
| `kin_told` | `told` | By `answer`: plain -2 / -1; soften -2 / -1; pay +2 / +1; ignored -3 / -1 |
| `debt_unpaid` | `creditor` | -3 / -1 |
| `town_brawl` | `hit` | -2 / -1 |
| `helped_out` | `was_helped` | +1 / 0 |
| `rent_owed`, new, written each week-end the clerk is in arrears (`_living_week`) | `owed` (the landlady) | -2 / -1 |
| `left_guild` | none | By `reason`, retired: 0 / +1 |
| `clerk_warned`, the review's warning (`Career.WARNED`) | none | -3 / -2 |

A tradesperson left waiting or sent away keeps moving their market `standing` as today, with no event.

### 13.3 The town's figure, and the refill

- `Regard.town(sim)`: the average of `guild_view` over townspeople of reach `town`, town clients and tradespeople at `regard.client_weight` (2), everyone else at 1. Country clients are left out (design question 12).
- **The refill.** `_refill_quest_pool` rolls each quest on `"%d|refill:%d:%s"` (month, quest id): it goes back in always while its client's view is `regard.refill_full_at` (-10) or more, down in a straight line to `regard.refill_least` (25) in 100 at -50. A passing quest always goes back. The daily draw is not touched.
- **Slips.** Below `regard.slips_below` (-25), one slip fewer a day, never under one.

### 13.4 Tradespeople and the desk

- At each month's end, each trader's `standing` moves `regard.trader_step` (5) toward `regard.trader_home` (35) plus the town's figure, within 0 to 100.
- The clients' intake (section 8.4) now reads `Regard.of`.

### 13.5 What the player sees

Never a number (design 8.5). `Summary.month_figures` gains the town's figure as a band, and `Summary.month_lines` a line in words from `data/reports/regard.json`, five bands, read as `Career.shown` reads `review.json`. `ui/notice_dialog.gd`'s month page shows it. `guild_view` and the town's figure join `Visibility.HIDDEN`.

### 13.6 Tests (`tests/test_regard.gd`)

- The figure equals a total recomputed from memories, and survives a save and a load.
- A client failed again and again sits out months; one never failed never does.
- The figure falls with a run of failures and rises with a run of good work.
- Country clients are not in the figure; they still sit out months by their own view.
- Traders settle toward the figure by the step.
- With regard off, traces are unchanged.

**Benchmark here,** as after pull request 5.

---

## 14. Not in these nine

- **The region:** places beyond the town, country clients meeting anyone, routes, the clerk's map.
- **Pairs across the guild's door:** friendship, feuds, courting and marriage as `Relations.pairs` between an adventurer and a townsperson (section 18).
- **Talking to townspeople.** The clerk never does (TWN-11).
- **Gear that wears.** Mending uses what exists (section 9.4).
- **Shopping that buys.** Adventurers own no shopping today.
- **More work for a good name:** more quests than the pool holds (design 8.3).
- **A `once` mark on passing quests** (design 7.1).

## 15. Suggested pull requests

| # | Title | Depends on | Changes the game |
| --- | --- | --- | --- |
| 0 | Memory | The design merged | No |
| 1 | Room for the town | 0 | No |
| 2 | Townspeople and places | 1 | No |
| 3 | Clients | 2 | Yes: intake by a client's memories |
| 4 | Downtime | 2 | Yes: going out, the evening, effects and outcomes |
| 5 | Gossip in town | 3, 4 | Yes: news crosses the door |
| 6 | Advice | 4 | Only when used |
| 7 | The desk | 2, and 5 for a softened telling to be found out | Yes: kin at the desk |
| 8 | The guild's standing | 3, 5, 7 | Yes: the refill, slips, tradespeople, the summary |

Pull requests 6 and 7 may swap.

## 16. Tuning

Every key in the design's section 13, in `data/tuning.json` and `tests/fixtures/tuning_brief.json`, with the design's `standing.*` renamed `regard.*` (section 18), plus:

| Key | Draft | Section |
| --- | --- | --- |
| `town.size` | 50 | 7.4 |
| `town.temperament_spread` | 15 | 7.4 |
| `town.tie_liking.*` | the design's table 1.3 | 7.5 |
| `clients.patience_percent`, `clients.ceiling_percent` | 25, 25 | 8.4 |
| `town.out_percent`, `town.out_full_purse`, `town.out_low_morale`, `town.full_purse` | 15, 5, 5, 30 | 9.1 |
| `town.evening_out_percent` | 60 | 9.2 |
| `town.friend_pull`, `town.mourning_days` | 20, 14 | 9.3 |
| `town.rest_fatigue`, `town.work_fatigue`, `town.company_liking` | 5, 3, 1 | 9.4 |
| `town.outcome_percent`, `town.effects_cap` | 8, 20 | 9.5, 9.9 |
| `town.debt_morale`, `town.debt_days` | -1, 14 | 9.6 |
| `advice.*` | the design's 5 and 13 | 11 |
| `advice.pressed_liking`, `advice.warned_trust` | -1, 1 | 11.2, 11.3 |
| `town.kin_payment` | 20 | 12.2 |
| `regard.cap`, `regard.client_weight` | 50, 2 | 13.1, 13.3 |
| `regard.refill_full_at`, `regard.refill_least` | -10, 25 | 13.3 |
| `regard.slips_below` | -25 | 13.3 |
| `regard.trader_step`, `regard.trader_home` | 5, 35 | 13.4 |

**Switches,** each on in `data/tuning.json`, off in the tests' fixture, on in `Golden.SETTINGS`: `clients.enabled` (3), `town.downtime` (4), `town.gossip` (5), `advice.enabled` (6), `town.kin_visits` (7), `regard.enabled` (8). Pull requests 0 to 2 change nothing and need none.

## 17. Writing the content

Counts are in the design's section 15. All of it may ship marked `draft`.

| Pull request | Files | What |
| --- | --- | --- |
| 2 | `data/places/`, `data/townsfolk/`, `data/town/households.json`, `data/town/names.json`, `data/cast/*.json`, `data/quests/` | Twelve places; the town's 28 written people; five household templates; names; about twenty facts naming people by id; the renames of design 1.2 |
| 3 | `data/townsfolk/`, `data/quests/`, `data/events/quest_returned.json`, `data/events/marked_dead.json`, `data/lines/generic.json` | 28 country clients; a client id on 41 quests; the `client` appraisals and `regard`; greetings in four bands |
| 4 | `data/town/activities.json`, `data/events/` (seven types), `data/lines/generic.json`, `data/cast/*.json` | Fifteen activities; outcome events; openers and shared answers for each; the cast's downtime tastes |
| 5 | `data/lines/generic.json` | Rumour lines with a tied source ("my mother says") |
| 6 | `data/talk/topics.json`, `data/town/activities.json`, `data/events/took_advice.json`, `data/lines/generic.json` | The topic; advice blocks; taking it, brushing it off, and how it turned out |
| 7 | `data/dialog/kin.json`, `data/events/kin_told.json`, `data/events/complained_overdue.json` | The visit, its three answers and the visitor's lines |
| 8 | `data/events/*.json`, `data/reports/regard.json` | `regard` entries; the summary's five bands |

The coverage check in `LineBank.validate` must pass with generic lines alone.

## 18. Decisions this brief takes

Each is a default the builder may keep without asking. Change any by saying so in the pull request.

1. **"Regard", not "standing", in code.** The design's `standing.*` keys and `standing` record entries are `regard.*` and `regard`: tradespeople already have a `standing`.
2. **The evening is the last night step,** not the first (the design is updated): the day's exams and debriefs settle first.
3. **No pair records with townspeople,** narrowing the design's 1.4: a sweetheart tie is feelings only. `Relations.ensure`, `compatibility` and `kind_for` are typed to `Adventurer` and read rank and time together.
4. **The adventurer's side of a tie is in their `relations`,** so gossip's checks see it, and it drifts home weekly with the rest.
5. **A generated townsperson's made record is saved,** so a saved town does not change when the templates do.
6. **The client learns at the debrief,** through `quest_returned`, or when the party is marked dead, through `marked_dead`.
7. **The guild's view starts in pull request 3** (`Regard`), so the clients' intake is not built twice.
8. **Kin learn of a death from the clerk,** at the visit, not from the `died` event, so softening is a lie that can be found out.
9. **Shopping buys nothing and mending uses the kit `fix` blocks,** since nothing else exists to buy or to wear.
10. **Training and rest in an evening count in thirds,** by counters, not by dice.
11. **The scale world keeps its 100 adventurers and gains the town** (section 5.3).

## 19. Needs David

None blocks pull requests 0 to 2. Each has a default.

1. **The design's questions 1 to 9**, which take their defaults: the people of appendix A, the renames, the clients of appendix B, standing not in the review, courting townspeople as an activity and a tie, staff not in town, a modest share out by day, the town by seed, the twelve places.
2. **The scale world** (section 5.3), if a benchmark fails only because of its stand-ins.
3. **The fifteen activities' numbers,** and which ones the clerk can advise for and against.
4. **The kin visit's three answers,** and how much `pay` gives.
5. **Draft content.** Every line this adds is marked `draft` and waits for review with the rest.

## 20. Done when

- All nine pull requests are merged, each with the full suite and the slow test passing.
- The two benchmarks (after pull requests 5 and 8) are within the limits, or the pull request says what was done about it.
- The README describes each system, its data files and its tuning, and "Rules the brief left open" lists what was decided while building.
- `architecture.md`'s phase table marks the Town as built, and the guild's standing with it.
