# Stage 2 Build Brief: Relationships and the Hall

30 November 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns stage 2 of `conversation-system-requirements.md` (ORD-2) into work: changing relationships and the behaviour they drive, people talking to each other, and overheard talk. It also picks up the two items stage 1 passed on: promises (TLK-10) and farewell visits (REL-18). Requirement IDs in brackets, such as (REL-7), point at the requirements. Where they leave a detail open, this brief decides it and lists the decision in section 22 as R1, R2 and so on, so David can overrule it.

---

## 1. What stage 2 delivers

When it is done:

- Every adventurer has their own feelings toward every other: how much they like, trust, respect and are drawn to them. These change with what happens.
- From those feelings come friendships, rivalries, grudges, feuds, mentorships, courtships, couples and marriages, and break-ups.
- Each day the people in the hall sit together, talk, argue, comfort and court each other. Most of it happens unseen and leaves only its effects. Some of it the clerk overhears.
- The hall shows who sits with whom.
- Relationships change what happens at the desk: people ask to work with someone or not to, refuse a party, ask not to be split, grieve, and leave together.
- The clerk can try to patch up a quarrel, make promises and be held to them, and gets one chance to talk round someone who has come to say goodbye.

It covers the twelve hand-written adventurers and the six generic ones. Townsfolk wait for stage 5, coworkers and staff for later, and gossip for stage 3 (section 21).

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at commit `e27b2e9` (pull request #9), which merged stage 1. The README says 394 tests pass.
- **Merge the open branches first.** Neither of these has stage 1 yet, and both touch files stage 2 changes:
  - `claude/clever-goldberg-jurhjm` (debriefs you can question, and haggling). Its `sim/debrief_talk.gd` decides friends and grudges at a debrief from `Chemistry.feeling()`, so it picks up stage 2's relationships for free if that function keeps its meaning (section 5.1).
  - `claude/beautiful-keller-scu3vx` (rooms stages 1 and 2: conditions, the Infirmary, exams). Its Infirmary visits also read `Chemistry.feeling()`. Section 20 lists where the later rooms stages must call the relationship code.
- If either is still open when stage 2 starts, build on the base and leave a note in the pull request for whoever merges second.

## 3. House rules this work must keep

Stage 1's rules all hold. In short:

1. `sim/` is plain GDScript, testable headless.
2. Every player action is a method on `Simulation`, listed in `ACTIONS`, recorded with `_record()`, replayed through `apply_action()`.
3. New dice never draw from the main generator. Hall life, romance and every new roll use a generator of their own, seeded from the simulation seed and a key, as `_receive_requests()` does with `"%d|requests:%d"`.
4. The screen reads only the view functions. Relationship values are hidden, and appear only in `debug_view()` (REL-4).
5. What the clerk is offered depends only on what the clerk knows (CON-3). What people say and do may depend on anything.
6. Content lives in `data/`, is checked by `GameData.validate()`, and `test_data.gd` fails on any problem.
7. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`.
8. The README stays current, including "Rules the brief left open" and the writing guides.
9. Design documents and lines use no em or en dashes. Asides never use italics.
10. Everyone involved in romance is an adult (section 7.1).

## 4. What stage 1 built that stage 2 changes

| Piece | Where | What stage 2 does with it |
| --- | --- | --- |
| `chemistry` on each sheet: how they feel about each of the others, about -5 to 10 | Cast sheets | Becomes the starting point for liking (section 5.1) |
| `Chemistry.feeling(a, b)`, `chemistry_bonus` | `sim/chemistry.gd`, `Adventurer` | `feeling()` keeps its name and scale but reads from relationships. `chemistry_bonus` goes |
| `quests_together` and the warmth it adds (`chemistry.per_quest_together`, `max_from_quests`) | `Simulation`, `_feeling_toward()` | The count stays for story beats (`quests_with`). The warmth goes; finishing quests together moves liking instead (section 5.4) |
| `party_cohesion()` and fit | `sim/chemistry.gd`, `sim/fit.gd` | Unchanged in form. Since feelings now change, so does cohesion |
| `paired_with:<id>` reactions | `sim/reactions.gd`, sheets | Kept. They fire as now |
| `leaves_with` (Linna follows Ivo) | `_departures()` | Kept, and widened to couples and the grieving (section 8) |
| The event log, memories and their appraisal | `sim/event_log.gd`, `sim/memory.gd`, `data/memory/appraisal.json` | New event types (section 5.6). Relationship changes are driven from the same writes |
| The clerk's knowledge | `sim/clerk_knowledge.gd` | Gains seating seen and exchanges overheard (sections 6.1, 10) |
| People on offer in a chat: those sent out with them, or named in a chat | `known_people_of()` | Also those seen sitting with them and those overheard with them |
| The People and Work topics | `sim/hall_talk.gd` | Gain answers about relationships, and the clerk's offer to patch things up (section 11) |
| Requests for work | `sim/work_request.gd`, `_receive_requests()` | Gain asking to work with someone, or not with someone (section 9.1) |
| Dispatch refusals | `_refusal_line()` | Gain refusing a party because of someone in it (section 9.2) |
| The weekly departures check | `_departures()` | Gains farewell visits (section 13) and leaving together (section 8) |
| Story beats: conditions and effects | `sim/story.gd` | Gain conditions and effects about relationships; the `chemistry` effect moves liking (section 14) |
| The hall: twelve spots, fixed by arrival | `ui/hall_scene.gd` `SPOTS`, `_hall_feet()` | People sit by the day's groups (section 6.1) |

## 5. Relationships

### 5.1 Feelings (REL-1, REL-2, REL-5)

New file `sim/relations.gd`. Each adventurer gains `relations`: other person's id to a Dictionary of four values, one direction only:

```json
{"liking": 60, "trust": 55, "respect": 70, "attraction": 0}
```

- **Liking**, -100 to 100: how much they like them. Starts at the sheet's `chemistry` number times `relations.liking_per_chemistry` (10). Bram's 6 toward Tamsin becomes 60. Someone the sheet does not mention starts where `Chemistry.feeling()` would put a stranger today, times 10.
- **Trust**, 0 to 100: whether they would rely on them out there. Starts at `relations.trust_start` (50), plus a sheet's `trust_in` value if it has one.
- **Respect**, 0 to 100: whether they rate them. Starts at `relations.respect_start` (50), plus the other's rank on file above or below theirs times `relations.respect_per_rank` (5), plus a sheet's `respect_for` value.
- **Attraction**, 0 to 100: starts at 0, or at a sheet's `drawn_to_person` value. Only grows between people who could be a couple (section 7.1).

Feelings are kept for everyone on the roster, created on sign-up. The model takes ids, not Adventurer objects alone, so townsfolk (stage 5) and staff can join it later without changes to its shape.

**`Chemistry.feeling(a, b)` keeps its meaning:** it returns `a`'s liking for `b` divided by `relations.liking_per_chemistry`, so a liking of 60 reads as 6, the scale fit, story beats, the debrief talk and the Infirmary already use. Talent adjustments stay. `chemistry_bonus` and the quests-together warmth go: their effects now arrive as changes to liking.

### 5.2 What a relationship is (REL-3)

What the pair is to each other is worked out from their feelings and kept on the Simulation in `pairs`, keyed by `Chemistry.pair_key()`:

```json
{"kind": "friends", "since": 41, "compatibility": 62, "romance": "", "romance_since": 0, "mode": "", "promises": []}
```

`kind` is the strongest that holds, in this order:

| Kind | Holds when |
| --- | --- |
| `kin` | Written on both sheets (`kin`). Ivo and Linna |
| `like_kin` | Written on a sheet (`like_kin`): Hob toward Tamsin. Counts as kin for romance (R3) |
| `feud` | Both have liking at or below `relations.grudge_at` (-50) |
| `grudge` | One has liking at or below `relations.grudge_at`. One-directional: the record says who holds it |
| `mentor` | A rank gap of `relations.mentor_rank_gap` (2) or more; the elder has the Mentor talent or Empathy of `relations.mentor_empathy_at` (60) or more; the younger's respect is `relations.mentor_respect_at` (60) or more; and they have finished `relations.mentor_quests` (2) quests together |
| `rivals` | Both Ambition `relations.rival_ambition_at` (60) or more, both respect each other at `relations.rival_respect_at` (50) or more, liking above the grudge line and under `relations.friends_at`, and ranks within one of each other |
| `close_friends` | Both liking `relations.close_at` (70) or more, and trust 60 or more both ways |
| `friends` | Both liking `relations.friends_at` (40) or more |
| `none` | Otherwise |

- A kind changes only when its test has passed or failed by `relations.hysteresis` (10) beyond the line, so a pair does not flicker between kinds.
- `romance` is separate from `kind`: `""`, `courting`, `couple` or `married` (section 7). A courting couple can also be friends or rivals.
- A change of kind into or out of `friends`, `close_friends`, `grudge`, `feud`, `mentor` or `rivals` writes a `relation_changed` event (section 5.6). Nobody announces it; it shows in what they say and do.

### 5.3 Compatibility (REL-10, REL-14)

Every pair has a compatibility from 0 to 100, worked out once when the second of them signs on, and kept in `pairs`:

```
50
- for each of honesty, discipline, sociability and ambition: the gap between them / 10
+ 5 for each tag both seek, at most 15
+ 3 for each tag both avoid or dread, at most 9
+ (the pair's average Empathy - 50) / 5
- 2 for each year of life-stage gap beyond 8 (R4)
```

clamped to 0 to 100. A sheet's `compatibility` entry for an id overrides it. Compatibility sets how fast attraction grows, how likely a couple is to marry, and how likely they are to break up (section 7). It never shows.

**Life stage (R4).** Ages are compared as human years: `age × romance.age_factor[people]`, with Human 1, Half-orc 1.2, Dwarf 0.6 and Elf 0.2 to start. Isaura at 140 counts as 28; Dunmore at 52 as 31.

### 5.4 What moves feelings (REL-6)

Feelings move in three ways: from events, from hall life (section 6), and from the clerk (sections 11 to 13). Event changes live in `data/relations/events.json`, applied when the event is written, beside the memories it forms. Starting rules:

| Event | Who toward whom | Liking | Trust | Respect |
| --- | --- | --- | --- | --- |
| `quest_returned`: triumph or clean success | Each member toward each other member | +3 | +2 | +2 |
| `quest_returned`: costly success | Each toward each | +2 | +3 | +1 |
| `quest_returned`: retreat | Each toward each | 0 | +1 | 0 |
| `quest_returned`: bad failure, disaster | Each toward each | -2 | -2 | -2 |
| `took_the_blow` | The one spared toward the one who shielded them | +15 | +15 | +10 |
| `took_the_blow` | The shield toward the one spared | +5 | 0 | 0 |
| `pressed_on`, when anyone was hurt or the quest failed | Each member toward the one who pressed on | -8 | -15 | 0 |
| `pressed_on`, otherwise | Each member toward the one who pressed on | 0 | 0 | +5 |
| `rescued` | The rescued toward each rescuer | +15 | +15 | +5 |
| `hurt` (saw) | Those who saw, with Empathy 50 or more, toward the hurt one | +2 | 0 | 0 |
| `sent_out` with someone they hold a grudge against | The one holding it toward the other | -3 | 0 | 0 |
| `came_back` | Each friend toward the one who came back | +5 | 0 | 0 |
| `rose_a_rank` (seen in the hall) | Rivals toward the one who rose | -3 | 0 | +5 |

- A pair's changes from one quest are capped at `relations.quest_cap` (20) a value, so a single debrief cannot make or end a friendship by itself.
- With no gossip yet (stage 3), only people who were there have their feelings moved, plus the hall for events the whole hall sees, as stage 1 does for memories.
- Changes are applied in roster order, so the result never depends on Dictionary ordering.

### 5.5 Drift

Each week, liking that has not been moved by anything that week drifts `relations.drift_per_week` (1) toward where it started, and trust and respect toward 50. Attraction falls by `romance.attraction_fade_per_week` (2) between people who did not sit together that week. Feelings that are fed stay; feelings that are left go back to what the sheet wrote (R5).

### 5.6 New events

Each new event type needs an entry in `EventLog.TYPES`, base appraisals in `data/memory/appraisal.json`, and an opener in `data/lines/generic.json`, because stage 1's validation requires one for every event someone can remember.

| Event | Written when | People and parts | Size | Clerk knows |
| --- | --- | --- | --- | --- |
| `relation_changed` | A pair's kind changes (5.2). Facts: from, to, who holds it (grudges) | both `party` | 2, 3 for a feud | No |
| `hall_exchange` | A notable exchange in the hall (6.3). Facts: interaction, outcome | both by role, the table `saw` | 1 or 2 | If overheard |
| `courting` | Someone makes an approach and it is welcomed (7.2) | `approached`, `approached_by` | 3 | If overheard |
| `became_couple` | 7.2 | both `partner` | 3 | No. Seen in the hall |
| `married` | 7.2 | both `spouse`, the hall `in_hall` | 4 | Yes, and a notice |
| `broke_up` | 7.4 | `left_them`, `was_left` | 4 | No |
| `jealous` | 7.3 | `jealous`, `of`, `with` | 2 | If overheard |
| `retired` | 7.5 | `retired`, `spouse` | 4 | Yes |
| `mediated` | The clerk tries to patch things up (11.3). Facts: with whom, whether it worked | `asked`, `about`, clerk `mediated` | 2 | Yes |
| `promise_made`, `promise_kept`, `promise_broken` | Section 12. Facts: the promise's kind and terms | `promised`, clerk `promised_them` | 2, 3 when broken | Yes |
| `farewell` | Someone comes to say they are leaving (13). Facts: reason, whether they stayed | `leaving`, clerk `heard` | 3 | Yes |

The terms of a promise are hard facts (MEM-12): they are written once in the event and never misremembered.

## 6. Hall life (NPC-1, NPC-2)

New file `sim/hall_life.gd`. Each morning, after `_settle_spirits()` and before `_receive_requests()`, `_hall_life()` decides the day in the hall for everyone in town who is not resting or in bed. It uses its own generator, seeded with `"%d|hall:%d" % [rng_seed, day]`. Everything it decides holds for the whole day, so the hall the clerk sees and the effects already applied are the same thing (NPC-4).

### 6.1 Who sits with whom (REL-4)

- The hall has `hall.tables` (4) tables of `hall.table_size` (3) seats, which match the twelve `SPOTS` in `ui/hall_scene.gd`: the front left, front right, back left and back right groups. Anyone not at a table stands by the walls.
- Seating is chosen in order of Sociability, highest first. Each person takes the table whose sitters they like best on average, if that average is at least `hall.join_at` (-10) and nobody there is someone they hold a grudge against. Couples and courting pairs sit together if both are in. Someone with Sociability under `hall.alone_below` (30), or nowhere they want to sit, stands alone.
- The result is written to `hall_groups` and shown in `view()`: each group as a list of ids. The clerk's knowledge gains a `seen_sitting` entry per group each day; this is what the hall showed, so it is not hidden.
- The file shows, under "Keeps company with", the two or three people the clerk has seen them sit with most over the last `hall.company_days` (14) days, in words. Never a number.

### 6.2 What happens at a table

Each pair at a table has one exchange a day. Which kind is chosen by weights from `data/relations/interactions.json`, which also says what each does. Starting rules:

| Exchange | Likely when | What it does |
| --- | --- | --- |
| Banter | Both Sociability 50 or more, liking 0 or more | Liking +2 each |
| Shop talk | Same class, or a skill both rate 2 or more, or a tag both seek | Respect +2, liking +1 each |
| Teasing | The teaser has Sociability 70 or more and Empathy under 50 | Teaser liking +1. Teased: liking -2, or +1 if their Sociability is 60 or more |
| Argument | Liking under 0, or a grievance memory between them (a `pressed_on` that went badly, a break-up), more with low Discipline | Liking -4 each, trust -1 |
| Comfort | One has low morale or an unfaded loss; the other has Empathy 60 or more and liking 20 or more | Comforted: liking +6, trust +4, morale +2 |
| Mentoring | A `mentor` pair | Younger: respect +2, liking +2 |
| Rivalry | A `rivals` pair | Respect +1 each; on a roll, an argument instead |
| Courting | A courting pair or couple | Attraction +3 and liking +3 each |

A grudge holder never sits with the one they hold it against (6.1), so grudges show in seating, not in exchanges.

- Anyone at a table who is eligible to be drawn to another there (7.1) gains attraction of `romance.attraction_per_day` (3), times compatibility / 50, whatever the exchange.
- All changes from hall life for one pair are capped at `hall.daily_cap` (8) a value a day.

### 6.3 Notable exchanges

Most exchanges leave only their effects (NPC-2). An exchange is **notable** when it is an argument, comfort, teasing that lowered liking, courting, a first approach (7.2), or jealousy (7.3), or when it changes the pair's kind. A notable exchange writes a `hall_exchange` event (or the more specific event), so it is remembered.

### 6.4 Feuds and taking sides (REL-7)

- While a pair is in a `feud`, everyone with liking `feud.side_at` (40) or more for one side and less for the other takes that side. Each day, a side-taker's liking for the other side falls by `feud.side_liking_per_day` (1), and they sit away from them.
- A feud ends when either side's liking climbs back over `relations.grudge_at` plus the hysteresis: through a quest that went well, a shield on the road, or the clerk patching it up (11.3).
- A feud between people who must work together is the hall dividing. It shows in seating, in who sides with whom, in requests and refusals (9.1, 9.2), and in fit, since cohesion follows liking.

### 6.5 Mentors and rivals on the road

- **Mentors.** The younger of a `mentor` pair gains `mentor.xp_percent` (20) more experience from quests they finish with their mentor, on top of the Mentor talent's 25.
- **Rivals.** Each `rivals` pair in a party adds `rivals.fit` (2) to fit, and adds `rivals.press_on_percent` (10) to the chance of pressing on. They push each other, for good and ill.

## 7. Romance (PPL-7, REL-9, REL-10, REL-11, REL-14, REL-16)

Romance is told in the game's cozy register: courting, walking out, quarrels, weddings, and the end of things. Nothing explicit, in lines or in data.

### 7.1 Who can be drawn to whom

Each sheet gains:

| Field | What it is |
| --- | --- |
| `gender` | `"man"`, `"woman"` or another word the writers choose |
| `drawn_to` | The genders they can be drawn to, such as `["women"]` or `["men", "women"]`, or `[]` for nobody |
| `kin` | Ids of family on the roster |
| `like_kin` | Ids they treat as family. Counts as kin for romance |
| `drawn_to_person` | Optional starting attraction toward named people, such as Corvin toward Tamsin ("fonder of her than he lets on") |

Two people can be drawn to each other only when all of these hold (REL-9):

1. Both are adults: an age of `romance.adult_age` (18) or more on the sheet. A sheet with no age cannot take part. The six generic adventurers gain an `age`, drafted at 18 or over.
2. Neither is kin or like kin to the other.
3. Each one's gender is in the other's `drawn_to`.
4. Neither is courting, in a couple or married to someone else (R6).

The writers set `gender`, `drawn_to`, `kin` and `like_kin` for the twelve (PPL-7). Section 23 lists what David needs to decide. Until a sheet has `drawn_to`, that person takes no part in romance.

### 7.2 From courting to marriage

| Step | Happens when | What it writes |
| --- | --- | --- |
| **An approach** | At a table together, each has attraction of `romance.approach_at` (50) or more toward the other and liking of `romance.approach_liking_at` (40) or more, on a roll of `romance.approach_percent` (20) a day. The one with more Courage, or Sociability on a tie, makes it | `courting`, and a notable exchange |
| **A couple** | After `romance.courting_days` (21) days of courting with both likings at `romance.couple_liking_at` (50) or more | `became_couple` |
| **A proposal** | Once a couple for `romance.marriage_after_days` (56) days, a weekly roll of `romance.proposal_percent` (15) times compatibility / 100 | `married`, a notice, and morale +3 for everyone in the hall who likes either of them |

If the likings fall below the line while courting, the courting ends quietly, as a `broke_up` of size 2.

### 7.3 Jealousy

When a pair starts courting, anyone else with attraction of `romance.approach_at` or more toward either of them writes a `jealous` event, loses `romance.jealousy_liking` (10) liking toward the new partner, and may argue with them in the hall.

### 7.4 Break-ups (REL-10)

Each week, a courting pair or couple rolls `romance.breakup_percent` (6) times (100 - compatibility) / 50. Each of these that week adds `romance.breakup_stress_percent` (5):

- an argument between them;
- one was hurt on a quest the other pressed on;
- one has been away from town more than `romance.apart_days` (14) days;
- one's grudge or feud with a friend of the other.

A married couple rolls at `romance.married_breakup_percent` (25) percent of that (R7). A break-up writes `broke_up`, takes `romance.breakup_liking` (30) off both likings, and leaves a memory with a floor. With compatibility under `romance.bitter_below` (30), it also sets both likings to at most `relations.grudge_at`, so they hold a grudge.

### 7.5 Marriage at the desk (REL-16)

At the wedding, the couple settle how they will work, by their temperaments:

| Mode | Chosen when | At the desk |
| --- | --- | --- |
| `together` | The default | Each asks to go with the other (9.1) |
| `never_split` | Either has Empathy 80 or more, or Discipline under 40 | Neither will go out without the other (9.2) |
| `one_retires` | The one with lower Ambition has Ambition under 40, and the other's rank is C or above | The one with lower Ambition leaves the roster in a `retired` event: a warm notice, no loss of loyalty for anyone, and they still appear in town. They may come back if their spouse dies |

The mode is kept on the pair. The clerk learns it from what they do and say, never from a label.

## 8. Grief and leaving together (REL-7)

- **Grief.** When someone dies, or is marked dead, everyone with liking of `grief.friend_at` (40) or more toward them is grieving for `grief.days` (7) days, doubled for close friends, kin, like kin, couples and married. A grieving person refuses quests in their own words (a `grieving` refusal line), and comfort in the hall works on them first. Their stage 1 memory of the death already has a floor and pulls morale.
- **Leaving after a death.** A grieving spouse, partner, kin or like kin rolls `grief.leave_percent` (20) at the week's departures check to leave the guild, reason `grief`.
- **Leaving together.** At the departures check, anyone whose spouse has left the guild leaves too. A partner (a couple) or kin follows if their liking is `leave.follow_liking_at` (60) or more. Linna's `leaves_with` stays and is now one case of this.
- Every departure goes through the farewell visit first when the bond allows (section 13).

## 9. Behaviour at the desk (REL-7)

### 9.1 Asking to work with someone, or not to

`_receive_requests()` gains two kinds of request beside asking for work. The conversation in `data/dialog/work_request.json` gains a branch for each, and `WorkRequest.SPEC` its predicates and lookups.

| Request | Who asks | What they say | What the clerk can answer |
| --- | --- | --- | --- |
| **With** | A couple (`together` or `never_split`), a mentor's pupil, or someone with a close friend; on a roll of `work_requests.with_percent` (15) | They would like to go out with that person next time | Yes, as a promise (`send_with`, 12); no with a reason; no without one |
| **Not with** | Someone holding a grudge, in a feud, or whose trust in that person is at or below `relations.distrust_at` (35); on a roll of `work_requests.not_with_percent` (15) | They would rather not go out with that person | Yes, as a promise (`keep_apart`); no with a reason; no without one |

The answers fire the existing `request_granted`, `refused_with_reason` and `refused_no_reason` reactions, and write `asked_for_work` with facts `{"kind": "with" or "not_with", "person": id}`.

### 9.2 Refusing a party

`_refusal_line()` gains these reasons, checked after the existing ones:

- **A grudge:** someone with liking of `refusal.grudge_at` (-60) or less toward anyone in the party refuses: "Not with him."
- **Never split:** someone married in `never_split` mode refuses to go without their spouse, unless the spouse is hurt, away or dead.
- **Grieving:** section 8.

Each refusal names its reason in their words, from new `wont_go` lines with a `reason` condition.

### 9.3 Couples and dispatch

- Sending someone on a quest with their spouse, partner or a close friend fires a new `sent_with_dear` reaction (morale +2 by default).
- Sending a `together` couple out apart fires `split_up` (morale -2, trust -1 by default).
- Both have defaults in `adventurers.json` and can be set on any sheet, as stage 1's reactions are.

## 10. Overheard talk (NPC-3, NPC-4)

- Up to `hall.overheard_per_day` (3) of the day's exchanges at tables are **audible**: notable ones first (6.3), then those between a pair with a written exchange in the bank, then any, each group in roster order. A small speech bubble shows over that table in the hall all day.
- Clicking the bubble opens a small note with the exchange: two to four lines between the two of them, from the exchange bank (section 10.1). Reading it is free and not a stamped action. It is recorded as `overhear(day, index)` so a replay reads the same exchanges (NPC-4).
- Once read, the exchange goes into the clerk's knowledge as `overheard`, with both people, the words, and its event if it wrote one. Both people become topics in each other's chats (section 11), and recall works on the lines.
- What an exchange says is chosen from the truth: the same interaction, outcome and feelings that hall life decided. Overheard talk never invents.
- Exchanges the clerk does not open are gone at the end of the day.

### 10.1 The exchange bank

New file `data/lines/exchanges.json`, and an `exchanges` list on any sheet for pairs the writers want to voice themselves. An exchange:

```json
{
  "id": "corvin_ivo.banter.loud",
  "interaction": "banter",
  "people": ["corvin_ashby", "ivo_kesh"],
  "when": [{"liking_both_at_least": 50}],
  "lines": [
    {"by": "a", "text": ["Two silver says the dwarf frowns before we sit down."]},
    {"by": "b", "text": ["He's frowning now. Pay up."]},
    {"by": "a", "aside": "(Dunmore, three tables off, does not look up.)"}
  ]
}
```

- `people` names a pair for written exchanges. Leave it out for generic ones; then `a` and `b` are whoever the interaction cast in each part (the teaser and the teased, the comforter and the comforted).
- `when` uses stage 1's conditions where they fit, plus new ones: `liking_both_at_least`, `liking_at_most` (a toward b), `kind` (the pair's kind), `romance`, `compatibility_at_least`, `feud`, `grieving`.
- Choosing an exchange follows stage 1's line rules: the most specific wins, written pairs score two over generic, nothing is repeated to the clerk within `talk.repeat_days`.
- `generic.json`'s fallback rule widens: every interaction must have a generic exchange for each liking band (warm, cool, cold), so no exchange is unsayable.

## 11. Talking about people

Stage 1's topics stay. Stage 2 widens three of them.

### 11.1 People

- People on offer widen to anyone the clerk has seen them sit with or overheard them with.
- The answer gains a part, `person.relation`, said before the shared memory when the pair's kind or romance is anything but `none`. New conditions for it: `kind`, `romance`, `holds_grudge`, `feud`, `mentor_of`, `pupil_of`, `kin`.
- Talk about a romance is guarded: a courting pair or couple says so only to a clerk they trust (`talk.romance_trust_at`, 55); below that they deflect, in voice ("We get on.").

### 11.2 Work

After seek, avoid and dread, the Work answer gains two parts: `work.with` (who they would like to go out with: their highest liking among those on the roster) and, with trust of `talk.dread_trust_at` or more, `work.not_with` (anyone they hold a grudge against or distrust, as in 9.1). This is how the clerk learns of a falling-out without overhearing it.

### 11.3 Patching things up

When the clerk knows of a falling-out (an overheard argument, a `not_with` request, or a `work.not_with` answer), the People topic for that person offers **"Patch it up with {person}"**, through `ask()` like any topic, with an approach.

- It works on a roll of `mediate.base_percent` (30), plus trust in the clerk above 50 divided by 2, plus their Empathy above 50 divided by 4, less the grudge's depth below `relations.grudge_at`, with the approach's own adjustment in `data/talk/approaches.json` (warm +10, businesslike 0, pressing -10).
- If it works, their liking for that person rises by `mediate.liking` (20), and they will sit with them that day.
- If it fails, trust in the clerk falls by 2, and they say why.
- Either way it writes `mediated`. It can be tried once a day per pair, and the other person can be asked too: a feud needs both.

## 12. Promises (TLK-10)

Promises are offered at moments where something is asked of the clerk: a request to work with or not with someone, a dread or grief refusal, a farewell visit, and patching things up. Each is a choice in that conversation, worded in the clerk's voice.

New file `data/talk/promises.json`. Stage 2's kinds, each checked by the simulation against what the clerk does:

| Kind | Terms | Kept when | Broken when |
| --- | --- | --- | --- |
| `send_with` | A person, a number of days | They are sent out together within the days | They are sent out without them, or the days run out |
| `keep_apart` | A person, days | The days run out with them never sent out together | They are sent out together |
| `keep_together` | Their spouse or partner, days | The days run out | One is sent out without the other, unless hurt, away or dead |
| `work_soon` | Days | They are sent out within the days | The days run out |
| `no_tag` | A tag, days | The days run out | They are sent on a quest showing that tag |
| `rest` | Days | The days run out | They are sent out before |

- A promise is written as `promise_made` with its terms, and kept on the adventurer and in the clerk's knowledge. The file lists open promises under **Promises**, in plain words, with the day each runs to.
- Keeping one writes `promise_kept`: trust +`promise.kept_trust` (5). Breaking one writes `promise_broken`: trust `promise.broken_trust` (-12), liking `promise.broken_liking` (-5). A death or departure that makes a promise impossible ends it without either.
- The dispatch form warns, in red ink, when a party would break a promise: "You promised Linna you would keep her from Corvin until day 60." The clerk can still stamp it.
- Days default per kind in the file, between 7 and 28.

## 13. Farewell visits (REL-18)

- At the weekly departures check, someone about to leave for any reason but a story beat comes to the desk the next morning instead, if their trust in the clerk is `farewell.trust_at` (65) or more or their liking for the clerk `farewell.liking_at` (65) or more.
- They say why, in their own words, by reason: loyalty run out, grief, following someone, a feud, or retiring on marriage. The conversation is `data/dialog/farewell.json`, run like a request at the desk, and costs no slot.
- The clerk can:
  - **Let them go well.** They leave, and their liking for the clerk is kept for a later return (not in this stage).
  - **Ask them to stay.** Works on a roll of `farewell.appeal_percent` (30), plus trust above 65 divided by 2.
  - **Promise something.** One promise fitting the reason: `rest` for grief, `keep_apart` for a feud, `work_soon` for loyalty run out. Works on a roll of `farewell.promise_percent` (60), plus the same.
- If they stay, their loyalty rises to `farewell.stay_loyalty` (30), so they are not back next week. Retiring on marriage and following a spouse cannot be talked round; the clerk can only see them off.
- Either way it writes `farewell`.

## 14. Story beats

`sim/story.gd` gains conditions and effects, so phase 4's beats and later ones can use relationships:

- **Conditions:** `kind_with` (`{"with": id, "kind": "friends"}`), `romance_with`, `liking_at_least_for` and `liking_below_for` (`{"with": id, "value": n}`), `married`, `in_feud`, `grieving`.
- **Effects:** `relation` (`{"with": id, "liking": n, "trust": n, "respect": n, "attraction": n}`, one direction), `relation_both`.
- The existing `chemistry` effect stays for the sheets that use it, and now moves liking by its value times `relations.liking_per_chemistry`.
- Check every arc on the twelve's sheets that reads `quests_with`, `in_hall_with` or `debrief_with` still fires as it did before stage 2, using the acceptance tests in `tests/test_story.gd`.

## 15. Screen

All in the existing paper style.

- **The hall.** People sit by the day's groups: each group at the spots of one table, so friends sit together, a feud's two sides sit at opposite ends, and the lonely stand by the walls. The day's audible exchanges show a small speech bubble over their table (distinct from stage 1's mark for someone with something to tell).
- **The overheard note.** Clicking a bubble opens the exchange as a short transcript, with recall on each line, like a chat.
- **The file.** New sections: "Keeps company with" (6.1) and "Promises" (12). Both in words.
- **The dispatch form.** The promise warning (12), and each member's refusal shown in their words when stamped, as now.
- **Notices.** A wedding, a retirement, and a farewell.
- **F3.** For the person whose file is open: their four feelings toward everyone, each pair's kind, romance, mode and compatibility, active feuds, grief days, open promises, and today's exchanges with their rolls.

## 16. Data files and checks

| File | Holds | Checked for |
| --- | --- | --- |
| `data/relations/events.json` | Section 5.4's rules | Every event type and part named exists |
| `data/relations/interactions.json` | Section 6.2's exchanges: weights, traits, effects | Traits, effects and kinds known |
| `data/lines/exchanges.json` | The exchange bank | Conditions known; every interaction covered by liking band; no italics or dashes |
| `data/talk/promises.json` | Promise kinds: clerk's words, terms, default days | Kinds match the code's checks |
| `data/dialog/farewell.json`, `work_request.json` | The farewell and the two new requests | Stage 1's graph checks |
| `data/memory/appraisal.json`, `data/lines/generic.json` | Entries and openers for section 5.6's events | Stage 1's coverage rules |
| Cast sheets: `gender`, `drawn_to`, `kin`, `like_kin`, `drawn_to_person`, `trust_in`, `respect_for`, `compatibility`, `exchanges`, and `relation` lines | Each character's own | Ids exist; kin both ways; `drawn_to` uses known genders; anyone with `drawn_to` has an age of 18 or more |
| `data/adventurers.json` | The generic six gain `age`, `gender` and `drawn_to`, drafted | As for sheets |

## 17. Tuning

| Key | Start | Meaning |
| --- | --- | --- |
| `relations.liking_per_chemistry` | 10 | Sheet chemistry to liking, and back for `Chemistry.feeling()` |
| `relations.trust_start`, `relations.respect_start` | 50, 50 | |
| `relations.respect_per_rank` | 5 | |
| `relations.friends_at`, `relations.close_at`, `relations.grudge_at` | 40, 70, -50 | At -50, day 1 has two grudges, both in the prose (Hal toward Corvin, Isaura toward Odo Pell), and no feuds |
| `relations.hysteresis` | 10 | |
| `relations.mentor_rank_gap`, `relations.mentor_empathy_at`, `relations.mentor_respect_at`, `relations.mentor_quests` | 2, 60, 60, 2 | |
| `relations.rival_ambition_at`, `relations.rival_respect_at` | 60, 50 | |
| `relations.distrust_at` | 35 | Trust at or below which they would rather not go out with someone (9.1, 11.2) |
| `relations.quest_cap` | 20 | Most one quest can move a pair's value |
| `relations.drift_per_week` | 1 | |
| `compatibility.trait_divisor`, `compatibility.per_shared_seek`, `compatibility.per_shared_avoid`, `compatibility.empathy_divisor` | 10, 5, 3, 5 | Section 5.3 |
| `compatibility.life_stage_free`, `compatibility.per_year` | 8, 2 | |
| `romance.adult_age` | 18 | |
| `romance.age_factor` | `{"Human": 1, "Half-orc": 1.2, "Dwarf": 0.6, "Elf": 0.2}` | Ages in human years |
| `romance.attraction_per_day`, `romance.attraction_fade_per_week` | 3, 2 | |
| `romance.approach_at`, `romance.approach_liking_at`, `romance.approach_percent` | 50, 40, 20 | |
| `romance.courting_days`, `romance.couple_liking_at` | 21, 50 | |
| `romance.marriage_after_days`, `romance.proposal_percent` | 56, 15 | |
| `romance.jealousy_liking` | -10 | |
| `romance.breakup_percent`, `romance.breakup_stress_percent`, `romance.married_breakup_percent` | 6, 5, 25 | |
| `romance.apart_days`, `romance.breakup_liking`, `romance.bitter_below` | 14, 30, 30 | |
| `hall.tables`, `hall.table_size`, `hall.join_at`, `hall.alone_below` | 4, 3, -10, 30 | |
| `hall.daily_cap`, `hall.overheard_per_day`, `hall.company_days` | 8, 3, 14 | |
| `feud.side_at`, `feud.side_liking_per_day` | 40, 1 | |
| `mentor.xp_percent` | 20 | |
| `rivals.fit`, `rivals.press_on_percent` | 2, 10 | |
| `grief.friend_at`, `grief.days`, `grief.leave_percent` | 40, 7, 20 | |
| `leave.follow_liking_at` | 60 | |
| `work_requests.with_percent`, `work_requests.not_with_percent` | 15, 15 | |
| `refusal.grudge_at` | -60 | |
| `talk.romance_trust_at` | 55 | |
| `mediate.base_percent`, `mediate.liking` | 30, 20 | |
| `promise.kept_trust`, `promise.broken_trust`, `promise.broken_liking` | 5, -12, -5 | |
| `farewell.trust_at`, `farewell.liking_at`, `farewell.appeal_percent`, `farewell.promise_percent`, `farewell.stay_loyalty` | 65, 65, 30, 60, 30 | |

Remove `chemistry.per_quest_together` and `chemistry.max_from_quests` once nothing reads them.

## 18. Writing the content (AUT-1)

As in stage 1, the build session drafts and David reviews. Drafts are marked `"draft": true` and reported as warnings.

| Content | Total |
| --- | --- |
| Starting feelings beyond chemistry, from each sheet's `relationships` prose: `trust_in`, `respect_for`, `drawn_to_person`, `kin`, `like_kin` | About 30 entries |
| Written exchanges for the pairs the sheets describe: Corvin and Ivo, Hal and Corvin, Hob and Dunmore, Isaura and Nessa, Edda and Linna, Edda and Isaura, Maren and Tamsin, Ivo and Tamsin, Hal and Maren, Bram and Nessa, Dunmore and Corvin, Linna and Corvin, and others the sheets name; two to four each | About 50 |
| Generic exchanges: each interaction by liking band, three each | About 80 |
| `person.relation` answers for each of the twelve: friend, close friend, rival, grudge, mentor or pupil, courting, couple, married, kin | About 100 |
| `work.with` and `work.not_with`, two each per character | About 50 |
| Refusals with a reason (grudge, never split, grieving), per character | About 36 |
| Mediation replies (works, fails), promise lines, farewell lines by reason, per character | About 100 |
| Openers for the new events, and wedding, retirement and farewell notices | About 40 |

About 450 lines and 50 exchanges. Every line from the prose sheets, in each character's voice.

## 19. Tests and tools

New test files:

- `test_relations.gd`: starting values from chemistry; `Chemistry.feeling()` returns the old numbers on day 1 for every pair of the twelve; each rule in 5.4; the quest cap; drift; kinds and hysteresis; compatibility.
- `test_hall_life.gd`: seating follows liking and never seats a grudge holder with the one they hold it against; loners stand; each exchange's effects and the daily cap; notable exchanges become events; feuds and side-taking; mentors and rivals on the road; the same seed gives the same hall.
- `test_romance.gd`, on generic fixtures: the four eligibility rules (an adult under 18 never takes part; kin and like kin never); approach, couple, marriage; jealousy; break-ups and their stresses; each marriage mode at the desk; retiring.
- `test_grief.gd`: grieving refusals and their length; leaving after a death; leaving together.
- `test_overheard.gd`: audible exchanges match what hall life decided; reading one adds knowledge and topics; unread ones are gone next day; replay reads the same words.
- `test_promises.gd`: each kind kept and broken; the dispatch warning; ending without either.
- `test_farewell.gd`: who comes; each choice; who cannot be talked round.
- Extend `test_talk.gd` (relation answers, `work.with`, `work.not_with`, patching up, romance guarded by trust), `test_work_requests.gd`, `test_story.gd` (new conditions and effects, and every existing arc still fires), and `test_ui*.gd` (seating, bubbles, the note, the new file sections, the warning).

Tools:

- `tools/random_player.gd` reads overheard notes, answers the new requests, makes and sometimes breaks promises, and tries patching things up.
- New `tools/relation_report.gd`, run by `tools/play_month.gd`, reports over a random campaign: friendships, rivalries, grudges and feuds formed and ended; courtships, couples, marriages, break-ups and retirements; refusals for each new reason; departures by reason; promises kept and broken; farewells and how many stayed; the share of exchanges from the generic bank; and average fit before and after stage 2 on the same seeds.

## 20. For the rooms work

The rooms plan (`claude/rooms-build-plan.md`) predates this brief. When its later stages are built after stage 2:

- **Stage 3, daily places.** `_choose_rooms()` and hall life must agree: hall life seats only the people in the hall, and runs the same exchanges among people in the yard (shop talk and rivalry more likely) and at Infirmary bedsides (comfort only, which also covers the plan's visits).
- **Stage 5, sparring** and **stage 6, drills** add to `chemistry_bonus` in the plan. They should call `Relations.change()` with liking, trust and respect instead.
- **Stage 1's visits** read `Chemistry.feeling()`, which keeps its meaning, so they need no change.
- Staff can join relationships with no change to the model's shape (5.1). Give them relations when the plan's stage 8 makes them full characters.

## 21. Not in stage 2

| Waits for | What |
| --- | --- |
| Stage 3 | Gossip: news about relationships travelling, people's feelings moved by what they hear, the clerk's reputation |
| Stage 4 | Lying about a relationship, hiding a romance on purpose, misremembering who was at fault |
| Stage 5 | Townsfolk with relationships, courting someone in town, families' views of a match |
| Stage 6 | Friendship and romance with the clerk, gifts and favours |
| Not yet scheduled | Coworkers and staff in relationships; poaching and handoffs |

## 22. Decisions this brief takes

Each is a default for the build. David can change any of them.

1. **R1. Feelings come from chemistry.** A sheet's chemistry is the starting liking, times 10. `Chemistry.feeling()` keeps its scale, so fit, beats and the open branches read the same numbers on day 1. The grudge line is -50, so the only grudges on day 1 are the two the prose describes.
2. **R2. Quests together move liking directly.** The fixed warmth per quest together goes.
3. **R3. Hob treats Tamsin as family**, so the brief adds a `like_kin` mark that counts as kin for romance. The writers can add others.
4. **R4. Life stage.** Compatibility falls with age gap, measured in human years by people. It makes a match unlikely, never impossible, keeping David's rule that only kin and preference rule a pairing out.
5. **R5. Feelings left alone drift back** to what the sheet wrote, a point a week.
6. **R6. One romance at a time.** Nobody courts while courting, in a couple or married. No affairs.
7. **R7. Marriages can end**, at a quarter of a couple's rate.
8. **R8. The marriage modes** follow the rules in 7.5.
9. **R9. Seating.** Four tables of three, matching the hall's spots; the rest stand.
10. **R10. Overheard talk is read by clicking**, up to three exchanges a day, and is known only once read.
11. **R11. Romance talk is guarded by trust.**
12. **R12. Six promise kinds**, each checked against dispatches, with a warning before one is broken.
13. **R13. Farewell visits** come only when the bond is strong, and retirement and following a spouse cannot be talked round.
14. **R14. Grief** stops work for a week or two, and can end a career.

## 23. Needs David before romance goes live

The build can do everything else first. Romance stays off for anyone without `drawn_to`.

- For each of the twelve: their gender, and who they can be drawn to.
- Whether Hob toward Tamsin is right as like kin, and whether anyone else is.
- Any pair the writers want ruled out or made likely: for example, whether Corvin's fondness for Tamsin, or Hal's wish for Maren to notice him, should start as attraction.

## 24. Suggested pull requests

1. **Relationships:** the model, starting values, compatibility, event rules, drift, kinds, `Chemistry.feeling()` rewired, story conditions and effects, F3, tests.
2. **Hall life:** groups and seating, exchanges, notable events, feuds, mentors and rivals, the hall's seating on screen, tests.
3. **Overheard talk and talk about people:** the exchange bank, bubbles and the note, knowledge, the People and Work answers, patching things up, tests.
4. **Romance and grief:** eligibility, courting to marriage, jealousy, break-ups, marriage modes, grief, leaving together, tests on fixtures.
5. **Promises and farewells:** promise kinds and checks, the two new requests, refusals by reason, the dispatch warning, farewell visits, tests.
6. **Content:** drafted lines, exchanges and sheet fields for David's review.
7. **Tools:** the random player and the relation report.

Update the README in each.

## 25. Done when

- All tests pass headless, old and new.
- On day 1, every pair's `Chemistry.feeling()` is what it was before stage 2, within rounding (0.1), and so is fit for any party.
- Played by hand:
  - Over the first fortnight, Corvin and Ivo share a table most days, as do Hob and Dunmore. Hal never sits with Corvin, and Isaura never sits with Odo Pell. The clerk overhears Corvin and Ivo's banter.
  - On a seed where Hal presses on and Corvin comes back hurt, Corvin's trust in Hal falls. Asked about work, Corvin names Hal as someone he would rather not go out with, and later comes to the desk asking not to be. The clerk promises to keep them apart, then sends them out together anyway: the dispatch form warns first, and Corvin's trust in the clerk drops.
  - Patching it up needs both of them. Asking Corvin alone is not enough; on a day when it has worked with both, they sit at the same table.
  - Someone with a strong bond whose loyalty runs out comes to the desk to say goodbye, and a promise keeps them.
- On fixtures: two generic adventurers court, become a couple, marry in `together` mode, and ask to go out together. One dies; the other grieves, refuses work for a fortnight, and may leave.
- The relation report runs on 40 random campaigns and its numbers are in the pull request, with fit and departures compared to before stage 2.
- Every decision in section 22 the build changed is noted in "Rules the brief left open".
