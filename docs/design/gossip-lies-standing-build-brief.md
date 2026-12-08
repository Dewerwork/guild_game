# Build Brief: Gossip, Lies and Standing

2 December 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns `gossip-lies-standing.md` (the design) into work. Read the design first: it holds the rules and the reasons. This brief says what to build, where, in what order, and how to know it is done. Section numbers such as (design 1.3) point into the design. Requirement IDs such as (GOS-3) point into `conversation-system-requirements.md`.

It covers five pull requests. A sixth, the guild's standing in town, waits for the Town (section 11).

---

## 1. What this delivers

When the five are done:

- News travels. People know of things they were not at because someone at their table told them, and it can be exaggerated or pinned on the wrong person on the way.
- The clerk hears it under a new chat topic, "What's the talk?", and in overheard hall talk, always with a named source.
- The clerk can pass a rumour on, start one from the files, invent one, and try to quash one. The clerk can be caught.
- Each person has a view of the clerk built from what they know or believe the clerk did. Learning of it moves their trust and loyalty, and a correction moves them back.
- People lie, dodge and hold back. A liar keeps to the same story. The clerk catches lies from contradictions, and by rank.
- The clerk has a rank, a monthly review, promotions, warnings and dismissal.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q`, after the design's pull request (#32) is merged. The README says 1228 tests pass.
- **One pull request at a time**, each merged before the next starts, in the order of section 12.
- Restart the working branch from the base before each one.

## 3. House rules this work must keep

All earlier rules hold. The ones this work is most likely to break:

1. **New dice never draw from the main generator, nor from another system's.** Gossip has its own (`"%d|gossip:%d"`), so adding it shifts none of the hall's draws. Lies and the review use no dice at all.
2. **What the clerk is offered depends only on what the clerk knows** (CON-3). Every choice to pass on, correct, contradict or invent is built from `ClerkKnowledge` and the clerk's rows in `Beliefs`. What people say may depend on anything.
3. **The screen reads only the view functions.** Reputation, the lie score and charisma are hidden. Add each new hidden field to `sim/visibility.gd`; `tests/test_scramble.gd` must still pass. The lie mark (section 9.4) is the one new entry in the list of hidden things that may show, with its reason.
4. **Hard facts never change.** Go through `Beliefs.add`, which refuses a change to a fact the event's type does not mark soft. Never write a belief row by hand.
5. **Every player action** is a method on `Simulation`, listed in `ACTIONS`, recorded with `_record()` and replayed through `apply_action()`.
6. **`sim/simulation.gd` does not grow.** It is at its limit (`tests/test_simulation_size.gd`), with one line to spare. New work goes in new files. A pull request that needs even one new line in `Simulation` first moves code out of it, in a commit of its own that leaves the golden masters' traces unchanged.
7. **New state is declared.** Every new variable on a state class needs an entry in `FIELD_KINDS`, and in `SAVE_SKIP` if it is not saved. A new state class joins the `_cases()` lists in `tests/test_field_kinds.gd` and `tests/test_snapshot_complete.gd`.
8. **A change to saved state's shape bumps `SaveFile.VERSION`** with a step in `SaveFile.steps()`. Record a save fixture at the old version before the change (`tests/fixtures/save_v<N>.save`); the upgrade test picks it up by number.
9. **Content lives in `data/`**, is checked by `GameData.validate()`, and `tests/test_data.gd` fails on any problem. No person, place or quest is named in `sim/` or `ui/`.
10. **New tuning keys** go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`.
11. **A feature that is off in the tests' tuning must be switched on where the guards run.** The golden masters, the scramble test and the year at scale all take their features from `Golden.SETTINGS` (`tools/golden.gd`). Each pull request adds its switch there (section 5.10), or its guards test nothing.
12. **These pull requests change the game on purpose.** Each re-records both golden masters (`tools/record_golden.gd`, and with `-- --scale`) in a commit that says what changed and why. Within a pull request, a commit that is meant to leave the game unchanged must leave the daily traces identical.
13. **Checks before each pull request:** the full suite and the slow test, run in a separate checkout. One scale benchmark at the end of pull request 3 and one at the end of 5, against the limits in `architecture.md` (a night under 100 ms on average).
14. **Say who reads it.** For every new thing stored (a memory, a belief, a flag), the pull request lists every place that reads that kind of thing today and what each does with the new one. Pull request 1's first draft missed this for heard memories.
15. Design documents and lines use no em or en dashes. Asides never use italics; only a caught lie does (section 9.4).

## 4. What exists that this work changes

| Piece | Where | What this work does with it |
| --- | --- | --- |
| `Beliefs`: rows with `knower`, `event`, `how`, `from`, `day`, `changes`, `truth`; `add`, `add_once`, `add_unreal`, `of`, `about`, `knows` | `sim/beliefs.gd` | Gains `how: "gossip"` and `"lie"`, a chain look-up, and pruning. Stays the only store. |
| Hall news: everyone in the hall gets a `hearsay` row | `Beliefs.note_hall_news`, called from `Simulation._write_event` | Becomes the first link of many chains. Unchanged. |
| The day in the hall: seating, one exchange per pair at a table | `HallLife.run` in `sim/hall_life.gd` | A telling step runs for each pair before its exchange is drawn, and a juicy rumour replaces the draw (section 5.4). |
| Nine hall interactions | `HallLife.INTERACTIONS`, `data/relations/interactions.json`; `ExchangeBank.fill` fills `{a}` and `{b}` only | A tenth, `gossip`, and two more placeholders (section 5.7). |
| Event type records: `parts`, `soft_facts`, `hidden_facts`, `appraisal`, `relations`, `file` | `data/events/`, `EventLog.RECORD_KEYS` | Gain `tellable`, `juice`, `scales`, `reasons` and `reputation`. Tellable types gain an appraisal for `heard_of`. |
| Memory: formed for people in an event and its witnesses, with `via` `lived` or `saw`; every reader looks up the true event | `Memory.form`, `Simulation._write_event`, `HallTalk`, `HallLife.has_grievance` | Also formed for someone told of it, with `via: "heard"`. Every reader is changed so a heard memory is never read as first-hand (section 5.2). |
| Chat topics: keeping, yourself, work, quest, person, patch, promise | `data/talk/topics.json`, `HallTalk.answer` | A new topic, `talk`, with sub-choices as `patch:<id>` and `promise` have today. |
| The line bank's kinds, topics, conditions and placeholders | `LineBank.KINDS`, `TOPICS`, `CONDITIONS`, `PLACEHOLDERS` | New topics, conditions and placeholders, each listed where it is introduced. |
| What the clerk knows | `sim/clerk_knowledge.gd` | New questions for what can be passed on and corrected. Nothing else reads its entries. |
| Debrief shading | `DebriefTalk.shade`, `claimed_wear`, `eff_tell`, `_told_otherwise` | Moves onto the shared lie choice (section 9.5), behaving as now. |
| Spirits | `Person.shift`; only morale drifts back, in `Simulation._settle_spirits` | Trust and loyalty move when someone learns of what the clerk did (section 8.3). A fading loss is new (section 6.5). |
| `clerk_rank`, `clerk.start_rank`, `exams.clerk_authority` | `Simulation`, `data/tuning.json` | The rank becomes earned (section 10). |
| The month's summary | `Simulation.month_summary`, the `month_summary` notice | Gains the review. |

## 5. Pull request 1: gossip between people

### 5.0 Make room first

`sim/simulation.gd` is one line under its limit, and this pull request needs two changes there:

- **Blame** needs `went_badly`, which today exists only inside the pressed-on block of `_write_trip_events`. It has to be worked out before the hurts and deaths are written, and passed to them.
- **Overhearing** a `gossip` exchange teaches the clerk the rumour, and that belongs in `overhear`.

So the first commit moves code out of `Simulation` to make room: a commit of its own, with the golden masters' traces unchanged. `_write_trip_events` and the events it writes are a natural piece to move, since blame changes that code anyway.

### 5.1 Event types

Add to `EventLog.RECORD_KEYS` and `EventLog.validate`:

| Field | Type | Check |
| --- | --- | --- |
| `tellable` | bool | A tellable type has a `juice`, names a `witness_subject`, and has an appraisal for `heard_of`. |
| `juice` | 1 to 5 | Only on tellable types. |
| `scales` | fact name to its values in order | Each named fact is in `soft_facts`. Exaggeration moves only these and size. |
| `reasons` | list of words | Needed only on a tellable type that marks `reason` soft. Drift picks only from it. |

**The part for someone who was told is `heard_of`.** Not `heard`: that is already the clerk's part in `confided`, `farewell` and `story_scene`, and the validator rejects a part that is the clerk's in one type and not in another. `heard_of` is not listed in a type's `parts` (nobody plays it in the event); it is the part on a heard memory, and the key of the type's appraisal for one. Teach `EventLog.validate` and `Memory` that an appraisal may be keyed `heard_of` on a tellable type. Add it to `EventLog.SEEN_PARTS`.

Add `EventLog.is_tellable(type)`, `EventLog.juice(type)`, `EventLog.scale_of(type, fact)`.

**First draft of what is tellable** (design 1.1), with juice:

| Juice | Types |
| --- | --- |
| 5 | `died`, `marked_dead`, `came_back`, `married`, `broke_up` |
| 4 | `left_guild`, `took_the_blow`, `rescued`, `pressed_on`, `promise_broken`, `became_couple` |
| 3 | `hurt`, `courting`, `jealous`, `retired`, `quest_returned`, `overruled_infirmary` |
| 2 | `rose_a_rank`, `filed`, `sat_exam`, `chartered`, `promise_kept`, `turned_away` |
| 1 | `signed_on`, `relation_changed` |

Several of these name no `witness_subject` today (for example `pressed_on`, `rescued`, `filed`). Each needs one: the part of whoever the news is about.

`backstory` is not tellable in this pull request (section 6.1).

**Blame** (design 1.5). Nothing records blame today, so there is nothing for it to drift from. Add it:

- `hurt` and `died` gain `blame` in `soft_facts`.
- Where a quest's hurts and deaths are written (`_write_trip_events`), set `facts["blame"]` to `party.pressed_on_by` when the party pressed on and it went badly. Work `went_badly` out once, above the pressed-on block, so the hurts and deaths below can read it. Otherwise leave `blame` out. Hurts and deaths in town, in exams and in the rooms carry none.
- `pressed_on` does not get `blame`: who pressed on is a part, and parts are hard.

Adding the fact changes those events, so the golden masters' `events` digests move in that commit. Their traces must not.

**Scales.** `hurt` gains `"scales": {"condition": ["Hurt", "Badly hurt"]}`. Add others only where a soft fact really is a scale.

Update `docs/content/event.md` and its test.

### 5.2 Second-hand is never read as first-hand

This is the rule the rest of the pull request depends on (design 1.2). Build it before the telling step.

**The memory.** `Memory.form` gains a way to form a heard memory: `via: "heard"`, `part: "heard_of"`. `EventLog.via_for` must check for `heard_of` first and return `heard`: it tests `SEEN_PARTS` today, and with `heard_of` in that list it would answer `saw`.

**Two things that follow from the existing memory rules, both intended:**

- **A friend's death never fades below 40**, by the floor that already exists for one. So second-hand news of a friend's death stays above the faded line and keeps being told.
- **A memory below `memory.faded_below` (15) is never retold**, since faded memories are what replaced a cutoff in days. So a type's `heard_of` strength decides how far its news travels: one that lands under 15 stops with the first listener.

**The event as someone believes it.** New in `sim/gossip.gd`:

`Gossip.believed(sim, person_id, event) -> Dictionary`: a copy of the event with the person's latest belief's `changes` laid over its facts, and size from `changes` if set. For someone with no belief about it, the event itself.

**Every reader of a memory, and what it does with a heard one.** Change each, and add a test for each:

| Reader | Where | With `via: "heard"` |
| --- | --- | --- |
| The opener | `HallTalk.opener_memory` | Skip it. It decides the hall row's `has_word` too, so second-hand news never lights it. |
| Wording a memory | `HallTalk._memory_info`, `_memory_line`, `_person`, `_quest` | Use `Gossip.believed`, and say it with `RumourWords` (section 5.8). Never pick a line by the speaker's `role` as if they were there. |
| Grievances | `HallLife.has_grievance` | Skip it. |
| Who needs comfort | `HallLife.needs_comfort` | Keep it: knowing of a loss is enough to need comfort. |
| The pull on morale | `Memory.memory_pull` | Keep it, as the design says. |
| The inspector (F3) and what the clerk learns from lines | `Simulation._memory_rows`, `_learn_from_lines` | Fine as they are. |
| Closeness | `Simulation._closeness` | `EventLog.subjects_for` finds nobody for someone not in the event. Add `EventLog.subjects_of(event)`: the people who played the type's `witness_subject` part. Closeness for a heard memory is measured against them. Put the new code in `sim/gossip.gd`; `Simulation` has no room. |
| What was told to the clerk | `ClerkKnowledge.told_by` | Unchanged: keyed by event id. |
| Grief and promises | | Neither reads memories. |

That is every reader in `sim/` today. If the pull request finds another, it joins this table.

**Guard:** `tests/test_gossip.gd` forms a heard memory with a drifted fact, then changes the true event's soft fact and checks that nothing the person says changes. The scramble test cannot show this, because the true event is not a hidden field.

### 5.3 Beliefs

In `sim/beliefs.gd`:

- `HOWS` gains `"gossip"`.
- `chain(knower, event_id) -> Array[String]`: the tellers from this knower back to someone who was there, the clerk, or the maker of an unreal event. Follows `from` through the rows about that event.
- `latest(knower, event_id) -> Dictionary`: the knower's newest row about it, for `Gossip.believed`.
- `tell(teller, listener, event, day, changes, truth)`: the one way a rumour passes. It calls `add` with `how: "gossip"`.
- **No pruning in this pull request.** `Gossip.believed` falls back to the true event when a person has no row, and a faded memory is still worded when the clerk asks about it. Dropping a row would quietly turn that person's drifted story into the true one. If the end-of-phase benchmark asks for pruning, only rows with no `changes` may ever go, and never one another row's chain passes through.

What a person can pass on is **not** read from `Beliefs` or from the Journal's index by person, which leaves out onlookers. It is read from the person's own memories (section 5.4).

### 5.4 The telling step

New file `sim/gossip.gd` (`Gossip`).

**Order in `HallLife.run`, for each pair at a table:**

1. `Gossip.at_table(sim, a, b, gossip_rng, tells)` runs first.
2. `Romance.approach` and `pick` then run exactly as today, on the hall's generator, **whether or not a rumour passed.** The pair always makes its draws.
3. A courtship approach wins: it is the day's exchange, as today.
4. Otherwise, if a rumour with juice 4 or more passed, the `gossip` option (built as `_option` builds `courting`) is the pair's exchange, and the exchange that was drawn is thrown away.
5. Otherwise the drawn exchange stands.

**The generators.** `gossip_rng` is seeded from `"%d|gossip:%d"` and is used only by gossip. The hall's generator is drawn from the same number of times for every pair, in the same order, whatever gossip does. That is why step 2 draws and discards: if a pair skipped its draw, every later pair that day would get different dice.

Gossip still changes later exchanges, and rightly: it moves feelings, and what a pair is likely to do depends on how they feel. So the only promise is the one tested: **with gossip off, the hall is exactly what it was.**

**The daily count** of tells per person is a local dictionary in `HallLife.run`, passed in. Nothing is saved and nothing is added to `Simulation`.

**For each direction, teller to listener:**

1. Take the teller's memories that are not faded (`Memory.is_faded`), of tellable types, of events the listener does not know: the listener has no memory of it and `Beliefs.knows` is false.
2. Score each with `Gossip.score` (design 1.4). "Fresh" is the memory's effective strength over its strength when formed. Each weight is a tuning key under `gossip.score`.
3. Take the highest, up to what the teller has left of `gossip.tells_per_day`. For each, roll once against its score.
4. On a pass: `Gossip.drift` (section 5.5), then `Beliefs.tell`, then `Gossip.hear` (section 5.6).

Someone away from town is told nothing; they hear it when they are next at a table.

### 5.5 Drift

`Gossip.drift(sim, teller, event, changes, rng) -> Dictionary` returns the changes the listener receives. A teller whose memory is `lived` or `saw` passes none. On a retelling (`heard`), each kind is rolled once:

- **Exaggeration:** `size` up by one, to 5. One fact with a scale (`EventLog.scale_of`) moves one step up it.
- **Wrong reason:** another entry from the type's `reasons`.
- **Wrong person:** only on `hurt` and `died` that happened on a quest. `blame` moves to another of the party's survivors: the people in the event with the part `saw` who are not in the hall. It may be set where there was none. Never to someone who was not on the job.

Drift only ever sets keys for which `EventLog.is_soft` is true. `Beliefs.add` is the backstop.

### 5.6 Hearing it

`Gossip.hear(sim, teller, listener, event, changes)`:

- Once a day per pair: both gain `gossip.share_morale` morale and `gossip.share_liking` liking for each other, through `Person.shift` and `Relations.change`. **This is the only lift for sharing gossip.** The `gossip` exchange's own effects in `data/relations/interactions.json` are all zero, so nothing is counted twice when the rumour becomes the day's exchange.
- The listener forms a heard memory (section 5.2), appraised from the type's `heard_of` appraisal over `Gossip.believed`, with closeness measured against `EventLog.subjects_of`. That appraisal is the only scale on the memory.
- **Feelings toward the people in it.** Apply only the type's relations rules whose `from` is `saw` or `in_hall`, with the listener as `from`, at `gossip.feelings_percent`, using the believed facts. Two kinds of rule do not apply:
  - Rules for those who took part (`from: "member"` and the like): a listener was not on the job.
  - Rules `from: "hall"`: those already moved everyone in town when it happened, and such people keep no memory of it, so gossip would tell them later and move them a second time. A rival's rise in rank is the case today.

### 5.7 The exchange

- Add `gossip` to `HallLife.INTERACTIONS`, `PARTS` (`"gossip": ["teller", "listener"]`) and `data/relations/interactions.json`, with weight 0 (it is never drawn, only put in place of a draw) and no effects (section 5.6 gives the lift). Not `told`: in `story_scene` that part is the one who tells.
- Add the two parts to the `hall_exchange` event type, with appraisals, and openers if they can open.
- `data/lines/exchanges.json` gains generic `gossip` exchanges.
- **`ExchangeBank.fill` fills only `{a}` and `{b}` today.** Extend it to take extra values, and pass `{rumour}` (from `RumourWords`) and `{source}`. Extend the exchange validator to allow those two placeholders in `gossip` exchanges only.

### 5.8 Saying a rumour

New file `sim/rumour_words.gd` (`RumourWords`). `RumourWords.say(sim, speaker, believed_event, source_id) -> Dictionary` picks a line and fills it.

- A new line kind, `rumour`, in `LineBank.KINDS`, chosen by `event_type`, `valence` band, and two new conditions: `first_hand` (bool) and `drifted` (bool).
- New placeholders: `{source}`, the short name of who the speaker had it from; `{about}`, the people the event is about; `{blamed}`; `{reason}`.
- **It is given the believed event and nothing else.** It has no way to reach the true one.
- Coverage: `LineBank.coverage_probes` gains a probe per tellable type and valence band, first-hand and not.

### 5.9 The clerk hears it

In `sim/hall_talk.gd`:

- A new topic, `talk`, in `data/talk/topics.json`, offered to everyone.
- `_talk(approach)`: the speaker tells the clerk one rumour they remember, chosen by `Gossip.score` with the clerk as listener, using their trust in and liking of the clerk as the bond. With nothing to tell, a line of the new topic `talk.nothing`.
- **What the clerk "already knows".** The telling step's check is by memory, and the clerk has none. For the clerk, leave out only what **this speaker** has already told the clerk: the clerk holds a belief row about the event with `from` this speaker. Something on file, or heard from someone else, is still told. That is what lets a rumour sit beside the file's version in recall, and lets a second source weaken a later denial.
- The clerk gets a belief row (`knower: "clerk"`, `how: "gossip"`, `from` the speaker) and a knowledge entry through a new `ClerkKnowledge.add_rumour`, with the line as its words, so recall shows it.
- Overhearing a `gossip` exchange does the same, `from` the teller.

`ClerkKnowledge.HOWS` gains `"rumour"`.

### 5.10 Switching it on where the guards run

`gossip.enabled` is off in `tests/fixtures/tuning_brief.json`, so older tests are not disturbed. But the golden masters, the scramble test and the year at scale all take their features from `Golden.SETTINGS` (`tools/golden.gd`).

- **Add `"gossip.enabled": true` to `Golden.SETTINGS`.** Without this, every "over a replayed campaign" test below passes while testing nothing.
- Add an assertion to `tests/test_golden_campaigns.gd`, beside the ones that check each room was used: the campaigns contain beliefs with `how: "gossip"`, and at least one with non-empty `changes`.

### 5.11 Save, tools, docs

- **Save:** memories gain `via: "heard"`, a new value in an existing field, and events gain `blame`. Neither needs a version step. Record a fixture before starting, as the rules say, in case one turns out to be needed.
- **`tools/bench.gd`** already counts beliefs. Add tells per day.
- **README:** the `sim/` list, the data table, "Rules the brief left open" for anything decided while building, and a short "Writing a rumour line" pointer.

### 5.12 Tests (`tests/test_gossip.gd`)

- A rumour passes only between people at one table, only from someone who remembers it to someone who does not know it.
- Nobody tells more than `gossip.tells_per_day`. A faded memory is not passed on.
- The score rises with bond, sociability, juice and freshness, and falls with discipline. Bad news is not told to the face of the one it is about.
- A first-hand teller never drifts. A retelling can, and only in soft facts. Blame never reaches someone who was not on the job. Exaggeration moves a fact only along its scale.
- **Second-hand stays second-hand** (section 5.2): one test per reader in its table.
- A listener's feelings move only by the `saw` and `in_hall` rules. A rival who was in town when someone rose a rank is not moved again on hearing of it.
- With gossip off, the hall's exchanges are exactly what they were. (There is no such promise with it on: gossip moves feelings, which can change a later pair's exchange.)
- Every pair draws from the hall's generator the same number of times whether or not a rumour replaced its exchange.
- **Over a replayed golden campaign, with gossip on:** every belief agrees with its event on every hard fact; every chain ends at someone who was there or at hall news; a replay gives the same rows in the same order.
- The clerk hears a rumour with its source; recall shows it; nothing marks it true or false.
- A person whose memory of a drifted rumour has faded still tells the drifted version when asked.

## 6. Pull request 2: the clerk's part

### 6.1 Before anything else

- **Make room.** Move code out of `Simulation` if this pull request needs a line there (rule 6).
- **Secrets.** Backstory begins to travel here, when the clerk tells a confided fact (section 6.5) or a person tells one of their own to someone at their table. A backstory event's id is not stable across content changes, so a belief or memory about one is keyed by owner and fact id: store `"backstory": {"of": id, "fact": id}` on the row and resolve the event when read. Never save the event's id.

### 6.2 Actions

All under the `talk` topic, as sub-choices of `ask`, the way `patch:<id>` works. No new entries in `ACTIONS` are needed if they go through `ask`; if any needs its own action, add it there with `_record`.

| Choice id | Offered when | Does |
| --- | --- | --- |
| `tell:<event id>` | The clerk knows the event (a knowledge entry or a belief) and it is tellable | `Beliefs.tell("clerk", listener, ...)` with the clerk's version |
| `invent:<template>:<about>:<with>` | Always, built in three picks | `Beliefs.add_unreal`, then `Beliefs.tell` |
| `deny:<event id>` | The person told the clerk this rumour, or the clerk knows they hold it | Section 6.4 |
| `correct:<event id>` | As `deny`, and the clerk holds a file record that contradicts it | Section 6.4 |
| `drop:<event id>` | As `deny` | Section 6.4 |

`ClerkKnowledge` gains the questions that build these lists: `tellable_events()`, `rumours_held_by(person_id)` (those the clerk knows the person holds: they told the clerk, or the clerk told them), and `record_against(event, changes)` (section 6.4).

### 6.3 Inventions

New data file `data/talk/inventions.json`, read into `GameData` and checked by a new `Inventions.validate`:

```json
{"inventions": [
  {"id": "froze", "type": "pressed_on", "kind": "unkind", "needs": ["quest"],
   "facts": {"went_badly": true}, "label": "froze on a job", "told": ["..."], "retold": ["..."]}
]}
```

- `type` is a real, tellable event type. `facts` are facts of that type.
- `kind` is `unkind` or `favourable`.
- `needs` lists what the third pick fills: `person`, `quest`, or nothing.
- Eight to start: four unkind, four favourable (design 2.3).

The three picks are offered from what the clerk knows: people on the roster and staff, and quests the clerk has sent people on (`ClerkKnowledge.quests_sent_on`).

Template ids are content. `tests/test_no_content_ids.gd` must not find one in code: add inventions to its list of content kinds.

### 6.4 Quashing

New file `sim/quash.gd` (`Quash`), three static functions, each returning `{"worked": bool, "line": Dictionary}` (design 2.4):

- `deny`: works when trust in the clerk is at least `gossip.deny_trust_at`, less `gossip.deny_per_source` for each other person the listener heard it from (count the listener's rows about the event).
- `correct`: `ClerkKnowledge.record_against` looks for a file record that contradicts the believed facts: an exam on file against a believed result, a debrief sheet against a believed band or tier, a filing against a believed rank or class, a condition on file against a believed hurt. On success the listener's belief is replaced by the file's version, `from: "clerk"`.
- `drop`: works when liking is at least `gossip.drop_liking_at` and the listener's discipline is at least `temperament.undisciplined_at`.

A belief that is quashed is not deleted: add a row field `dropped: day` (stops passing on) or `disbelieved: day` (stops both). The telling step leaves out a memory whose belief is marked either way. A disbelieved one also has its heard memory's strength **and floor** set to 0 (a floor alone would keep it pulling on morale and being retold), and anything it moved is undone (section 8.3). This changes the saved row's shape only by adding optional fields.

### 6.5 Being caught

In `sim/gossip.gd`, `Gossip.check_caught(sim, listener, event)` runs whenever a rumour reaches someone (design 2.5). All three must hold:

1. `Beliefs.chain` leads back to `clerk`.
2. The listener has direct knowledge that contradicts it: they have a part in the true event (`Beliefs.truth_of` for an unreal one), or the unreal event names them in `people`.
3. The chain is at most `gossip.trace_links` long, and each teller in it is still on the roster or staff.

Then, once per rumour and catcher: write a new event, `clerk_caught`, with parts `caught_them` (the catcher), `about` (who the rumour was about), and the clerk's part `caught`. It is tellable, juice 5, with the fact `kind` (`unkind` or `favourable`).

**Costs, from tuning under `gossip.caught`,** applied through `Person.shift` when someone comes to know of `clerk_caught` (by being there or by hearing of it):

- The one it was about, unkind: trust, liking, loyalty.
- The one it was about, favourable: morale up.
- Anyone else: trust. If favourable, a chance of morale up, rolled on the gossip generator.

**A fading loss.** Nothing brings trust or liking back today; only morale drifts. Add `Person.owed_back` (`{"trust": n, "liking": n}`, saved, kind `now`): each loss marked as fading is added to it, and once a week one point of each returns through `Person.shift` until it is repaid. Use it for these losses only.

Add a count of marks against for the month on `Simulation` (state kind `now`), read by the review in section 10.

Telling a private fact from a file (a known condition, a confided backstory fact) uses the same check, where the person it is about always has direct knowledge.

### 6.6 Tests (`tests/test_clerk_gossip.gd`)

- Each choice is offered only from what the clerk knows; a scrambled hidden truth changes none of them.
- An invention is an unreal event with no true event behind it; it travels and drifts like any other.
- Each quash works and fails by its rule. `correct` is not offered without a record.
- A quashed belief stops passing on; a disbelieved one stops moving feelings.
- The clerk is caught once per rumour and catcher, only when all three conditions hold. A chain one link too long is not followed.
- The costs match the tuning. A favourable rumour's subject gains. A fading loss comes back at one a week and stops when repaid.

## 7. Speed check after pull request 2

Not a benchmark: run `tools/bench.gd -- --scale` once and read the belief count and the hall step. If a night's average is over 70 ms, stop and look before pull request 3; the limit is 100.

## 8. Pull request 3: the clerk's reputation

### 8.1 Event types

First, make room in `Simulation` if needed (rule 6), and add nothing to `Golden.SETTINGS`: reputation has no switch of its own and rides on `gossip.enabled`.

Add `reputation` to `EventLog.RECORD_KEYS`: `{"own": n, "others": n}`, optionally split by a fact as appraisals are (`{"by": "explained", "true": {...}, "false": {...}}`). Valid only on a type where the clerk has a part. Fill in the design's table (3.1) across `filed`, `promise_kept`, `promise_broken`, `sent_out` with a death on that quest, `overruled_infirmary`, `asked_for_work`, `pay_carried_home`, `kit_seen_to`, `clerk_caught`, and sitting with someone in the infirmary.

### 8.2 The view

New file `sim/reputation.gd` (`Reputation`).

- `Reputation.of(sim, person) -> int`: the total, from -`reputation.cap` to +`reputation.cap`, over the person's memories of events with a `reputation` entry. For a heard memory it reads `Gossip.believed`, never the true event, so a false story counts as it is believed. `own` when they have a part in it, `others` otherwise. Each entry is scaled by the memory's effective strength over its strength when formed, so it fades with the memory. A believed version counts as believed.
- It is kept per person as derived state (`Person.clerk_view`, kind `derived`, not saved), updated when a memory or belief about such an event is added, and rebuilt after a load. A test recomputes it from scratch and compares.
- `Reputation.average(sim) -> float` across roster and staff, for the review.

Staff do not form memories today. For them, count only what they are told by the game's own staff events and `clerk_caught`; say so in the README. Do not give staff memories in this pull request.

### 8.3 What it does

- **Learning of it.** When someone other than the person it happened to comes to know of a reputation-bearing event (a memory formed as a witness, or a belief added), their trust moves by the entry's `others` value and their loyalty by `reputation.loyalty_percent` of it, once per person and event. Keep what was applied on the belief row or memory (`moved`), so a correction or a disbelief undoes exactly that. The person it happened to is left to the existing reactions, so nothing is counted twice.
- **Words.** A new line condition, `clerk_view` (`warm`, `wary`, `cold`), from bands in tuning. Greetings and asides gain lines for each. A person whose view is cold answers the `talk` topic with a decline.
- **About the clerk.** Under `talk`, a person whose trust is at least `reputation.say_trust_at`, or whose discipline is low, may tell the clerk a rumour about the clerk.

### 8.4 Tests (`tests/test_reputation.gd`)

- The kept view equals the total recomputed from the Journal and the beliefs, for everyone, at several days of a replayed campaign.
- A false rumour moves the view; correcting it from the files moves it back.
- Learning of something the clerk did moves trust and loyalty once, by the tuning; correcting the belief undoes exactly that move.
- The view never reaches a view function as a number; the scramble test passes with `clerk_view` listed hidden.

**Benchmark here:** one scale run, reported against the limits.

## 9. Pull request 4: lies, dodges and holding back

### 9.1 The choice

Add `"honesty.enabled": true` to `Golden.SETTINGS` (rule 11).

New file `sim/honesty.gd` (`Honesty`).

`Honesty.answer(sim, person, matter, approach) -> String` returns `tell`, `hold_back`, `dodge` or `lie`, by the two scores in the design (4.1). `matter` is `{"kind", "privacy", "stake", "direct"}`:

- `kind`: `backstory`, `condition`, `quest`, `relationship`, `deed`.
- `privacy`: `open`, `guarded`, `secret`.
- `stake`: 0 to 30, set by the caller: what they stand to lose.
- `direct`: a yes-or-no question, where holding back would give it away.

An honest person (at or above `temperament.honest_at`) never returns `lie`. Every weight is tuning under `honesty`.

**Callers, each replacing a rule that exists today:**

| Where | Today | Becomes |
| --- | --- | --- |
| `HallTalk._yourself` | A guarded fact needs trust at `talk.guarded_trust_at` | `Honesty.answer` with `kind: backstory` |
| The `person` topic, on a courtship | Needs trust at `talk.romance_trust_at` | `kind: relationship` |
| The `keeping` topic, on a hidden condition | Check what it says today before changing it | `kind: condition`; a lie is "I'm fine" |
| The debrief | `shade`, `claimed_wear`, the hazard left out | Section 9.5 |

Set the numbers so each of these behaves as it does today at the trust levels today's tests use, then let the tests for the new cases drive the rest.

### 9.2 A lie is kept

`Beliefs.HOWS` gains `"lie"`. `Honesty.lie(sim, liar, true_event, false_facts) -> Dictionary`:

- Looks for the liar's own unreal event standing for `true_event`; makes one with `Beliefs.add_unreal` if there is none. So the same lie is told next time (HON-4).
- Gives the liar a row with `how: "lie"`, and the clerk (or whoever was told) a row with `from` the liar.
- A lie told to another adventurer goes through `Beliefs.tell` and `Gossip.hear`, so the listener's memory is a heard one and section 5.2 covers every reader. Nothing new is needed for that.

A lie can only change soft facts of the event's type, or deny the event outright. A denial is an unreal event of a new type, `nothing_happened`, standing for the true one.

### 9.3 Contradictions

`ClerkKnowledge.contradictions_for(person_id) -> Array[Dictionary]`: pairs where the clerk holds two accounts of one event that differ, or an account and a file record that differ (reuse `record_against`). Each `{event, said_by, other_source}`.

Under the topic that the lie was told in, two choices appear when the clerk holds one:

- `heard_otherwise:<event id>`: names the other source. If the liar learns who, that source loses `honesty.named_source_trust` trust in the clerk.
- `file_says:<event id>`: offered only with a file record.

The person then tells the truth (a line, and the clerk's belief is corrected) or holds to the lie, by `Honesty.answer` again with the stake raised. Someone who holds to a lie the files contradict gets a flag, `caught_out`; from then on `Quash.correct` always works on a rumour they started.

### 9.4 Catching by rank

`Honesty.read_score(sim) -> int` from `clerk.read_scores` by `clerk_rank`. A line recorded as a lie is marked when the read score is at least the liar's charisma (`Adventurer.attribute("charisma", tuning)`; `attribute` is on `Adventurer`, not `Person`). Staff do not lie in this pull request.

- The line record gains `lie: true` in the transcript's hidden part, and `mark: "aside"` or `"italics"` in what the view shows, set only when caught.
- The view never carries `lie`. It carries `mark`.
- `ui/` shows the aside after the line, or sets the line in italics. This is the only use of italics in speech.
- `clerk.aside_from_rank` and `clerk.italics_from_rank` are tuning.

`sim/visibility.gd`: charisma stays hidden. The scramble test gains one allowed place where a hidden field may show, `the mark on a lie`, with the reason; scrambling charisma may change only `mark` fields and nothing else.

### 9.5 The debrief moves over

`DebriefTalk.shade`, `claimed_wear` and the hazard in `eff_tell` call `Honesty.answer` with `kind: quest`, with stakes chosen so that a teller below `honest_at` shades exactly as today. `_told_otherwise` becomes `Honesty.lie`. Do this in its own commit; the golden masters' traces must not move in it.

### 9.6 Lines

- New topics: `dodge.<kind>` and `hold_back.<kind>` for each kind of matter.
- A caught lie's aside: a new line kind, `shifty`.
- Lies mostly reuse the telling lines with the false facts filled in.

### 9.7 Tests (`tests/test_honesty.gd`)

- The four answers follow the scores; an honest person never lies; deeper matters open as trust rises.
- A liar asked twice tells the same lie; there is one unreal event for it.
- A contradiction is offered only when the clerk holds two accounts or a record; scrambling the truth changes nothing offered.
- **At each rank, over a campaign:** a mark appears only on a line recorded as a deliberate lie, only when the read score is at least the liar's charisma, and never on a dodge, a held-back answer or a drifted rumour.
- Debrief shading behaves as before (the existing `tests/test_debrief_talk.gd` passes unchanged).

## 10. Pull request 5: the career

### 10.1 Ranks

First, make room in `Simulation` (rule 6): the review's state and its call at the month's end need lines there. Add `"career.enabled": true` to `Golden.SETTINGS` (rule 11).

Tuning under `career.ranks`: a list of six, each `{"title", "authority", "quota", "commission_points"}`, and `clerk.read_scores` beside them (design 5.1). `exams.clerk_authority` moves into it. Everything that reads the quota or commission reads it by rank through one new function each in a new file, `sim/career.gd` (`Career`).

### 10.2 The review

`Career.review(sim, month) -> Dictionary`, run where the month's summary is made, returns each part's mark, the result, and what follows:

| Part | Read from |
| --- | --- |
| Quota | `month_summary`'s `weeks_quota_met` |
| Deaths | The Journal's `died` events on quests the clerk rated, against the quest's true rank; the inquiry record |
| Profit | `Money` at the month's start and end; arrears |
| Reputation | `Reputation.average` |

A mark against from section 6.5 turns one fair into a poor, then is cleared.

State on `Simulation`, all saved: `good_reviews` since the last change of rank, `warnings`, and the reviews so far (kind `then`). A promotion at `career.goods_to_rise`; dismissal at `career.warnings_to_dismiss`, which ends the campaign through the existing `campaign_over`. A promotion and a warning are events (`clerk_promoted`, `clerk_warned`), tellable, each with a `reputation` entry.

### 10.3 What the player sees

The `month_summary` notice gains a `review` section: each part's mark in words, the result, and any promotion or warning. `ui/` shows it on the existing summary. Words come from `data/reports/review.json`.

### 10.4 Tests (`tests/test_career.gd`)

- Each part's mark follows its table.
- A scripted run of good months earns a rank after `career.goods_to_rise`; the authority, quota, commission and read score follow.
- A run of poor months gives warnings, then ends the campaign. A good review clears one warning.
- A mark against costs one step at the next review only.

**Benchmark here:** one scale run, reported against the limits.

## 11. Not in these five

- **The guild's standing in town** (design 6). It needs townspeople as people, clients as townspeople, and places where they meet. Build it with the Town.
- **Gossip in town.** `Gossip.at_table` is written to take any pair who meet, so the Town can call it.
- **Staff as full gossips.** Staff hear `clerk_caught` and count toward reputation, and nothing more.
- **Misremembering** (requirements, stage 4). The design does not cover it. It would be drift applied to a person's own memory over time.
- **Typed input, and friendship or romance with the clerk.** Later stages.
- **The three backgrounds, inquiries, the guild master's office.**

## 12. Suggested pull requests

| # | Title | Depends on | Changes the game |
| --- | --- | --- | --- |
| 1 | Gossip between people | The design merged | Yes: memories, feelings and morale move from what people hear |
| 2 | The clerk's part in gossip | 1 | Only when the player uses it; the random player must learn the new choices |
| 3 | The clerk's reputation | 2 | Yes: trust and loyalty move as word of the clerk's doings spreads |
| 4 | Lies, dodges and holding back | 1 | Yes: what people tell the clerk |
| 5 | The career | 3, and 4 for the read score | Yes: the month's end |

For 2, teach `tools/random_player.gd` to use each new choice now and then, so the golden masters exercise them.

## 13. Tuning

Add every key in the design's section 8 to `data/tuning.json` and `tests/fixtures/tuning_brief.json`, plus the ones this brief names:

| Key | Draft | Section |
| --- | --- | --- |
| `gossip.score.*` | the design's table 1.4 | 5.4 |
| `gossip.share_morale`, `gossip.share_liking` | 1, 1 | 5.6 |
| `gossip.feelings_percent` | 50 | 5.6 |
| `gossip.deny_per_source` | 5 | 6.4 |
| `gossip.caught.*` | the design's table 2.5 | 6.5 |
| `reputation.warm_from`, `reputation.cold_below` | 10, -10 | 8.3 |
| `reputation.say_trust_at` | 60 | 8.3 |
| `honesty.*` | the design's table 4.1 | 9.1 |
| `honesty.named_source_trust` | -3 | 9.3 |
| `career.ranks` | the design's table 5.1 | 10.1 |
| `career.review.*` | the design's table 5.2 | 10.2 |

Each pull request ships with a switch, as earlier systems did: `gossip.enabled`, `honesty.enabled`, `career.enabled`, on in `data/tuning.json` and off in the tests' fixture, so older tests are not disturbed and new tests turn on what they need.

## 14. Writing the content

Counts are in the design's section 9. All of it may ship marked `draft`. Per pull request:

| Pull request | Files | What |
| --- | --- | --- |
| 1 | `data/lines/generic.json`, `data/lines/exchanges.json`, `data/events/*.json`, `data/talk/topics.json` | `rumour` lines for each tellable type and band, first-hand and not; drifted variants; `gossip` exchanges; `heard_of` appraisals; scales and reasons lists |
| 2 | `data/talk/inventions.json`, `data/lines/generic.json` | Eight inventions; the clerk's lines for telling, denying, correcting and asking to drop, and the answers |
| 3 | `data/lines/generic.json`, `data/events/*.json` | Warm, wary and cold greetings and asides; `reputation` entries |
| 4 | `data/lines/generic.json` | Dodges and holding back per kind of matter; `shifty` asides; the contradiction choices and answers |
| 5 | `data/reports/review.json`, `data/tuning.json` | The review's words; rank titles |

The coverage check in `LineBank.validate` must pass with generic lines alone, so the game never has nothing to say.

## 15. Decisions this brief takes

Each is a default the builder may keep without asking. Change any by saying so in the pull request.

1. Gossip passes once a day, at hall tables only, before each pair's exchange is drawn. A rumour with juice 4 or more that passes is the pair's exchange for the day.
2. Second-hand news never opens a chat and never makes a grievance.
3. A quashed belief is kept and marked, not deleted, so chains stay whole.
4. Staff count toward the clerk's reputation only through `clerk_caught` and the staff events they already react to.
5. The clerk's choices go through `ask` as sub-choices, not as new actions.
6. A denial is an unreal event of a new type, `nothing_happened`.
7. Each system has an `enabled` switch, off in the tests' tuning fixture.
8. Promotions and warnings are events, so they are gossiped about.
9. The read score uses the charisma attribute as it stands, with no separate "lying" skill. Deception as a field skill already affects the infirmary and is left alone.

## 16. Needs David

None blocks the first pull request. Each has a default in the design or above.

1. **The inventions.** Eight templates are proposed in the design (2.3). Which eight, and their wording.
2. **What is tellable, and how juicy** (section 5.1), and how strongly each lands second-hand (its `heard_of` appraisal). The strength also sets how far the news travels: a heard memory that starts below 15 is never passed on again, and each retelling starts from the same appraisal, so a strength well above 15 travels for weeks and one near it dies in days.
3. **The reputation table** (design 3.1): what counts, and by how much.
4. **Rank titles** (design 5.1).
5. **The career's open questions** (design 5.4): the Grey Book, inquiries, losing a rank.
6. **Draft content.** Every line this adds is marked `draft` and waits for review with the rest.

## 17. Done when

- All five pull requests are merged, each with the full suite and the slow test passing.
- The guards in the design's section 11 exist as tests and pass.
- The two benchmarks are within the limits, or the pull request says what was done about it.
- The README describes each system, its data files and its tuning, and "Rules the brief left open" lists what was decided while building.
- `architecture.md`'s phase table marks gossip and lies as built, and what waits for the Town.
