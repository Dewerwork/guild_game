# Onboarding Build Brief: Wenna's Last Week

4 December 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns `onboarding-tutorial-week.md` (draft 6) into work. It was checked against the code at `d53fbdb` (pull request #47), where some things work differently from what the design assumed: who is on the roster on day 1, how short a job can be, and what costs a candle. Section 4 lists each difference and how this brief settles it. Where the design left a detail open, this brief decides it and lists the decision in section 15 (B1 onward), so David can overrule it before or during the build.

---

## 1. What this delivers

When it is done, a new campaign starts with Wenna Coll's last week at the desk:

- **Day 1** opens with Wenna asking "Have you worked a desk before?" Her answer sets how much she teaches. The clerk talks to people before stamping anything, signs on a first-timer, posts and sends a few short town jobs, and ends the day early with candles still lit, because Wenna shows how.
- **Two of Wenna's parties are already out.** Party A comes home on day 2 with a clean success. Party B is overdue on day 4 and comes home on day 5 with one member hurt, every run, because Wenna did not ask the client enough.
- **Seventeen short town jobs** arrive on set days. With the other work of the week, there is always enough stamped work from day 2 to day 7 to burn every candle. When the player's choices leave a day short, the **candle guard** brings in more.
- **Lessons** are data. Each one has Wenna (or a room's keeper) say a line, mark the thing she means with a chalk tick, and wait for the player to do it, early or late or not at all. Nothing is locked.
- **Two threads** run through the week: talking to people and getting more out of them, and gossip.
- **A quarrel** breaks out in the hall once in the week, to be settled with the mediation the game already has.
- **Rails for week 1:** nobody can die; the week's quota is met through the curated jobs, or Wenna covers it; the clerk can pay the first week's living.
- **Day 7** ends with Wenna leaving at the last candle, seen off by whoever the simulation sends, and her crib book left in the drawer as the game's reference.
- **From day 8** the game runs exactly as it does today.

A campaign started without the tutorial, every existing test and the golden master play exactly as today.

## 2. Where to start

- **Base branch:** the repository's default branch, `claude/pensive-gauss-91me3q`, at `d53fbdb` (pull request #47). The README reports 1,578 tests passing headless. Work on a new branch from it.
- **Read first:**
  - `onboarding-tutorial-week.md` (in the claude.ai project; copy it into `docs/design/` with this brief).
  - The README's "How to play", "Project layout", "Rules the brief left open" and "The golden master".
  - In `sim/`: `simulation.gd` (`_init`, `_run_morning` and `_run_steps`, `apply_action`, `end_day`, `dispatch`, `offer`, `debrief`, `send_search`, `mediate`, `_arrive_parties`, `_write_event`, `view` and `_build_view`), `desk_visits.gd` (all of it), `outcome.gd`, `party.gd`, `calendar.gd`, `career.gd`, `week_stats.gd`, `money.gd`, `hall_talk.gd`, `hall_life.gd`, `gossip.gd`, `clerk_knowledge.gd` (`fallings_out_of`), `staff.gd`, `staff_posts.gd`, `staff_talk.gd`, `story.gd`, `content_hooks.gd`, `game_data.gd` (`validate`, `warnings`), `save_state.gd`, `save_file.gd`.
  - In `ui/`: `main.gd`, `views/desk_view.gd`, `views/desk_top_view.gd`, `views/shelf_view.gd`, `views/talk_view.gd`, `hall_scene.gd`, `hall_person.gd`, `bubbles.gd`, `option_tags.gd`, `paper/paper.gd`, `desk/stamp_rack.gd`, `art/figures.gd`.
  - In `data/`: `tuning.json`, `adventurers.json`, `cast/`, `quests/`, `staff/`, `dialog/work_request.json`, `dialog/staff_talk.json`, `events/`.
  - In `tests/`: `test_golden_campaigns.gd`, `test_no_content_ids.gd`, `test_save_load.gd`, `test_ui_allowlist.gd`, `helpers.gd`.
- **Other work in flight:** the town build (`docs/design/town-build-brief.md`) has pull requests 3 onward still to come. Pull request 3 makes clients townspeople. Section 7.4 says how the curated jobs name their clients before and after it lands. Nothing else here waits on the town.

## 3. House rules this work must keep

Breaking any of them is a bug.

1. **Tutorial off changes nothing.** `Simulation.new(data, seed)` with no tutorial plays exactly as today: every existing test passes unchanged, and the golden master's fixture does not move.
2. **No content id in code** (`tests/test_no_content_ids.gd`). Code never names Wenna, a cast member, a quest, a townsperson or a lesson. Lessons, curated jobs, fallbacks and the start state are records in `data/onboarding/`; code reads roles, tags and flags. Any id the rules need is a `ContentHooks` entry with its reason, and new rules should not add to that list.
3. **New simulation work goes in new files**: `sim/onboarding.gd` and `sim/lessons.gd`. `Simulation` gains only thin calls into them, each behind `onboarding != null`.
4. The screen reads only the view functions. The guide's state reaches the screen through a new `onboarding_view()`, added to the allowed list (`test_ui_allowlist.gd`). Nothing on screen holds a hidden value: a lesson never points at something the clerk does not know (a hidden hazard, a true rank).
5. **Everything is saved.** The onboarding state goes in `snapshot()` and comes back from `from_save()`; the save-everything test covers it.
6. **Rolls do not move.** Lessons, the guard and Wenna's lines draw from generators of their own, seeded from the campaign seed, day and slot, as `receive_requests` does, so they never move the simulation's rolls.
7. Tests are GUT tests in `tests/`, run headless. Read the totals; do not trust the exit code.
8. The README is kept current.
9. Design documents and lines use no em or en dashes.
10. Lines new to this brief are written as a plain teacher (`docs/content/lesson.md`, How Wenna speaks): second person, short, each line saying what a thing is, why it matters and how to do it.

## 4. What the code does differently from the design, and how this brief settles it

| # | The design assumed | The code at `d53fbdb` | This brief |
| --- | --- | --- | --- |
| D1 | Twelve hand-written adventurers on the roster from day 1, some out on Wenna's jobs | The six in `data/adventurers.json` (`a01` to `a06`) start on the roster. The twelve hand-written cast arrive as applicants on their `arrives_day`, from day 1 (Tamsin Ferrow) to day 34 | Wenna's caseload is the starting six. Party A and Party B take two each, leaving two at home on day 1. The cast arrive as they do now: in week 1 that is three sign-ups, on days 1, 3 and 6, which become lessons (B1) |
| D2 | Talk first to "Hal", a veteran, then a nervous first-timer | Hal Dray arrives on day 8 | The first talk is with whichever of the starting six at home has adventured longest. The nervous first-timer is the day 1 applicant, talked to through the sign-up interview. Lessons pick people by rule, not by id (B2) |
| D3 | Some jobs come back the same day; a party returning at midday | Parties come home only in the morning (`_arrive_parties`). The shortest job is `distance_days` 0 and `work_days` 1, home the next morning | No same-day jobs. Every curated job is home the next morning except T9 (two days). Party B is home on the morning of day 5 (B3) |
| D4 | Buying a party's loot is a separate stamped bill | Loot is bought inside the debrief (`pick_loot`, `buy_loot`); the debrief's candle covers it. `trade` (a tradesperson's bill) is its own candle | The candle plan counts loot as part of the debrief. Selling to a tradesperson is a `trade` (B4) |
| D5 | Party B overdue on day 5 | `Party.is_overdue` is true from the day after `expected_return_day` | Party B is expected on day 3, overdue from day 4 (the runner goes then), home on day 5. Day 4 carries the overdue lesson (B5) |
| D6 | Hall fallbacks: asking to train, asking to sit an exam, feeling poorly | Requests at the desk are `work` (optionally for an exam), `with`, `not_with` and `farewell` | Two request kinds are added: `train` (settled with `send_to_room`) and `unwell` (settled with an Infirmary assessment). Asking for an exam uses `work` with an exam, as now (B6) |
| D7 | A quarrel settled with or without a candle, as built | `mediate` uses no time slot. A quarrel the clerk can mediate is a `hall_exchange` of `interaction` "argument" the clerk overheard (`fallings_out_of`) | The tutorial stages one such argument on day 3 or later. Mediating it is free, and the guard does not count it |
| D8 | The threat's first sign is planted on day 6 | Threats are not built | The first sign is one odd line in Party B's debrief, from the start record, filed as something the clerk was told. When threats are built, each threat record gains a `first_sign` that replaces it (B7) |
| D9 | Background variants of Wenna's lines | Backgrounds are not built | Every line has a `default` and may have `nepo`, `school` and `mop` variants. Until backgrounds exist, `default` is used. The validator only requires `default` |
| D10 | The starting purse covers week 1's living | `money.starting_purse` is 0; rent and food are 5 and 5 a week | With the tutorial on, the purse starts at `onboarding.starting_purse` (10) |
| D11 | The day 1 early end leaves two candles | With D1 to D4, day 1's planned work is five stamps | Day 1 ends with three candles left (B8) |

## 5. The week as it will be built

### 5.1 The starting state

From `data/onboarding/start.json` (section 7.1):

| | Who | Job | Home | Outcome |
| --- | --- | --- | --- | --- |
| **Party A** | Two of the starting six | A short job outside town (`ob_party_a`), sent before day 1 | Day 2 morning, as expected | `clean_success`, fixed |
| **Party B** | Two of the starting six | A longer job outside town (`ob_party_b`), sent before day 1. Its record has a hidden hazard the client knew of and would have told if asked | Expected day 3; home day 5 morning | `costly_success`, fixed: completed, one member hurt (`hurt`, not `badly_hurt`), nobody dead |
| At home | The other two | | | |
| On the board | Slips T1 and T3 (pinned by Wenna), and slip W | | | |

Who goes in which party is set in the record by rule (`"party_a": {"pick": "two_least_experienced"}` and so on) over the starting six, so the record survives changes to `adventurers.json`. W is an ordinary quest from `data/quests/`, chosen in the record, at least two ranks above the least experienced adventurer at home on day 3.

### 5.2 The curated jobs

Seventeen quest records in `data/onboarding/quests/`, ids `ob_t01` to `ob_t17`. All are town jobs (`distance_days` 0), F or E, `work_days` 1 (T9: 2), so they come home the next morning. Each carries an `onboarding` block (section 7.2).

| Job | Arrives | How | Size | Home | What it is for |
| --- | --- | --- | --- | --- | --- |
| T1 | Before day 1 | Pinned by Wenna | 1 | Day 2 | First match and dispatch |
| T2 | Day 1 | Client | 1 | Day 2 | First client; one small detail found by asking |
| T3 | Before day 1 | Pinned by Wenna | 1 | Day 2 | The board as a queue |
| T4 | Day 2 | Client | 1 | Day 3 | Posting again without help |
| T5 | Day 2 | Client | 3 (the client says 1) | Day 3 | "Did they say how many?" Asking turns up that it needs three |
| T6 | Day 2 | Tradesperson | 1 | Day 3 | A materials job; its haul sold back in a `trade` on day 3 |
| T7 | Day 3 | Pinned in the morning | 1 | Day 4 | The right job for the eager adventurer who asked for W |
| T8 | Day 3 | Pinned in the morning | 1 | Day 4 | Fits only someone who can do what they claim; asking about their last job shows the gap |
| T9 | Day 3 | Client | 3 | Day 5 | The first party; everyone must agree |
| T10 | Day 3 | Client | 1 | Day 4 | Ordinary work |
| T11 | Day 4 | Client | 1 | Day 5 | A client who tells the detail only to a warm approach |
| T12 | Day 5 | Client | 1 | Day 6 | Ordinary work |
| T13 | Day 6 | Client | 1 | Day 7 | A first job for one of the week's sign-ups |
| T14 | Day 6 | Client | 2 | Day 7 | Working alone |
| T15 | Day 6 | Client | 1 | Day 7 | Working alone |
| T16 | Day 7 | Client | 1 | Day 8 | Left for the first normal day |
| T17 | Day 7 | Client | 1 | Day 8 | Left for the first normal day |

During days 1 to 7, `DeskVisits.receive_slips` gives way to this schedule: no other slips arrive, except fallbacks. Applicants, requests, traders and everything else in the morning run as now, apart from what section 6 adds.

### 5.3 The candles

Candles counted as the code counts them (`tuning.slot_costs`). Debriefs include buying loot. Talking, asking a party, pinning, looking into rooms, rank stamps and mediating are free.

| Day | Stamped work on offer | Count |
| --- | --- | --- |
| 1 | Sign the day 1 applicant. Dispatch T1. Post and dispatch T2. Dispatch T3 | 5, ends early with 3 left |
| 2 | Debrief Party A, T1, T2, T3. Post and dispatch T4, T5, T6 | 10 |
| 3 | Debrief T4, T5, T6. Sell T6's haul (`trade`). Sign the day 3 applicant. Dispatch T7 and T8. Post and dispatch T9 and T10 | 11 |
| 4 | Send a runner after Party B (`send_search`). Debrief T7, T8, T10. Order the clerk's own exam for the day 1 sign-up (`order_exam`, The Mark). Appraise an item from Party A's loot. Send someone to train (`send_to_room`). Post and dispatch T11 | 10 |
| 5 | Debrief Party B, the runner, T9 and T11. Assess and treat Party B's hurt member. Post and dispatch T12 | 8 |
| 6 | Sign the day 6 applicant. Debrief T12. Sign Party B's member fit, or treat again (`sign_fit` or `treat`). Post and dispatch T13, T14, T15 | 9 |
| 7 | Debrief T13, T14, T15. Post and dispatch T16 and T17. One room order of the player's choosing | 8 |

`tests/test_onboarding_week.gd` (section 11) plays the week by Wenna's suggestions and checks these counts, and that someone fit is at home for every planned dispatch.

## 6. Part 1: the tutorial in the simulation

### 6.1 Turning it on

- `Simulation._init(game_data, new_seed, begin := true, tutorial := false)`. With `tutorial` true and `begin` true, after the existing setup and before `_run_morning()`, `onboarding = Onboarding.new(self)` lays out the start state (6.2).
- `var onboarding: Onboarding` on `Simulation`, null when off. Saved as `"onboarding"` in `snapshot()`; absent in old saves, which load with it null.
- `ui/main.gd`: a new campaign from the start screen passes `tutorial = true` unless the new setting `game/tutorial` (default on, in `settings.gd`) is off. "Continue" loads as now.
- **When it ends.** On the morning of day 8 `Onboarding.finish()` runs: the guard, the schedule and the rails stop, and `onboarding.active` becomes false. The record stays in the save for the crib book (6.9) and the inquiry record. From then on every call into it returns at once.

### 6.2 The start state (`Onboarding.lay_out`)

1. Picks Party A and Party B from the starting six by the rules in `start.json`, and creates both as `Party` objects as `dispatch` would, with `depart_day` before day 1, `expected_return_day` and `return_day` from the record, the fixed tier, and the `sent_out` events dated before day 1 so the tracking book and memories know them.
2. Creates the curated quests from `data/onboarding/quests/` and pins T1, T3 and W on the board (`board`, as `pin_quest` does).
3. Adds Wenna (6.8).
4. Sets the purse to `onboarding.starting_purse`.
5. Writes a `backstory`-style event that Wenna is leaving at the end of the week, known to everyone in the hall, so it is something to talk and gossip about from day 1.

### 6.3 The schedule (`Onboarding.morning`)

Called from `_run_morning` at the start of each tutorial day, before `receive_slips`, which it replaces for days 1 to 7:

- Puts the day's curated clients at the counter (`quest_pool` entries that `see_client` opens, as `receive_slips` does) and pins the day's pinned slips.
- **Day 3:** opens a request at the desk from the most ambitious adventurer at home, for slip W (`DeskVisits.open_request` with a new optional `quest_id` that sets `request_quests` directly). If nobody is at home who could not do W, the lesson is skipped and the guard counts one fewer planned stamp.
- **Day 3 or later, first chance:** stages the quarrel (6.6).
- **Day 4, if Party B is still out:** writes a `party_overdue` event (new event type in `data/events/`) so the hall has a real event to talk about and gossip can grow from it.

### 6.4 Fixed outcomes and the rails

- **Fixed outcome.** A quest whose record has `onboarding.tier` resolves to that tier, whatever the roll; harm then follows the tier's `harm` rule as now, with its own roll for who is hurt. Party B's record also names `"hurt_condition": "hurt"` so the harm is the lighter condition.
- **No deaths in week 1** (`Onboarding.no_deaths()` is true on days 1 to 7). Wherever a fate of death is decided (quest tiers with `some_die`, exams, drills, worsening conditions, death in town), a death becomes `badly_hurt` instead. One check in each place, behind `onboarding != null`.
- **Curated jobs are safe.** A curated job's tier is capped at `retreat` (`onboarding.curated_worst_tier`): a poor match fails or comes back slow, with at most one member lightly hurt. Party B is the only fixed harm.
- **Quota.** Week 1's quota is the clerk's quota as now (3 at the starting rank). Completed curated jobs count as any job does. If week 1 ends short, `WeekStats` for week 1 records `covered_by_guide: true`; `Career` counts the week as met, and Wenna says so in her farewell (lesson `d7_cover`). No warning can come from week 1.
- **Money.** Covered by D10.

### 6.5 The candle guard (`Onboarding.guard`)

Runs on days `onboarding.guard_from_day` (2) to `onboarding.guard_to_day` (7), after the morning and after every action that spends a slot (`apply_action` and the direct calls that spend slots go through `calendar` spending; hook the guard where `slots_left` falls).

- **Open stamped work** (`Onboarding.open_work()`) counts, from what the clerk can see: clients waiting to be seen; posted slips someone fit at home could take (fit by rank on file within one rank, not busy, not in bed); parties waiting for a debrief; applicants waiting; traders with a bill to sign; requests waiting that end in a stamp; and the room orders the day's open lessons suggest. Mediation and talk do not count.
- When open work is less than `slots_left` (`onboarding.min_open_work` is the difference allowed, start 0), a **fallback** comes in at once from `data/onboarding/fallbacks/` (section 7.5), chosen by the guard's own generator among those whose conditions hold, leaning to `hall` fallbacks once the day 4 lessons are done (`onboarding.hall_lean_percent`, start 70).
- A fallback is never needed for a lesson, and none comes on day 1.
- Everything the guard adds is logged in the day book like any arrival.

### 6.6 The quarrel

- A record in `data/onboarding/quarrel.json` names what can start it: two adventurers in the hall who were on the same job this week, or one who was picked over the other, with a cause (`loot_split`, `debrief_slight`, `picked_over`) and the lines.
- On day 3 or later, the first slot when two such people are in the hall at the same table or near it, the onboarding asks `HallTalk` for an exchange between them with `interaction` "argument" and the record's cause, overheard by the clerk. From then on it is an ordinary falling-out: `fallings_out_of` finds it, the hall shows it, and the clerk can talk to each of them and `mediate` as built, free.
- If the week ends with it unsettled, it runs on as any falling-out does.

### 6.6a The wrong story

- `data/onboarding/start.json` gives `wrong_story`: a day (`from_day`) and a party role (`about`). From that day, if nobody in town has the story of that party wrong in a way the file shows, the onboarding takes one person who heard it as gossip and gives them a version with one soft fact changed: another reason, a step up a scale, or bigger. Gossip carries it on as any rumour.
- It is done once: not while someone already has it wrong, and not after the clerk has corrected one. Without it the rumour lesson (`d6_correct`) had nothing to correct on most seeds.
- The one given it is, where there is a choice, someone whose first story when asked what the talk is would be this one, so one ask brings it out. The guide rings What's the talk? only while that person is at the counter (`holder_ask:`).

### 6.7 Two new request kinds (D6)

- **`train`:** "I'd like a week in the yard" (or the Magic Room for a caster). Opens with `open_request(kind = "train")`. Settled by the clerk granting it with a sealed `send_to_room` (one candle), or turning it down (free, remembered as a refusal is).
- **`unwell`:** "I've not been right since..." Settled with an Infirmary assessment (`assess`, one candle), or turned down (free; the tutorial's hall fallback of this kind always has a real, mild condition behind it, made by the fallback as a `tired` or `hurt` condition the clerk can find).
- Both get nodes in `data/dialog/work_request.json` and lines in `data/lines/`. Outside the tutorial nothing opens them yet; they are there for later.

### 6.8 Wenna

- A staff record, `data/staff/wenna_coll.json`, with the post `outgoing_clerk` (added to the posts `staff_posts.gd` knows), `"onboarding": true` and `"leaves_after_day": 7`. Loaded only when the tutorial runs, so the staff list of a campaign without it is unchanged.
- She joins the social simulation as staff do (memories, relations, staff talk), stands at the desk end of the counter, and can be talked to: `staff_talk` topics plus a new heading "The job", whose topics are the crib pages written so far, each answered with that page's text in her voice.
- **Her sheet:** 25 years on the desk, warm to those who earn it, dry with everyone else; she knows every adventurer in the starting six well and the cast not at all. Her full sheet is written with David; the brief's draft lines are marked `"draft": true`.
- **Leaving.** At the last candle of day 7 (or End Day on day 7), she walks to the door, and those who think well of her come to see her off (the existing `farewell` handling, read from the simulation, not scripted). A `left_guild` event with her as the one leaving is written; she is then off the staff, for good. Nothing ever brings her back (no letters, no visits).

### 6.9 Lessons (`sim/lessons.gd`)

- Loads `data/onboarding/lessons/`, one record each (7.3).
- **State per lesson:** `waiting`, `offered` (its line has been said), `nudged`, `done`, `skipped`. Saved.
- **Each slot and after each action,** `Lessons.update()`:
  1. For each `waiting` lesson of today (or with no day) whose `trigger` holds and whose `after` lessons are done or skipped, offers it: queues the guide's line for the screen and sets its `points_at`. At most one lesson is `offered` at a time; the rest wait.
  2. Marks `done` any lesson whose `done_when` holds, whether it was offered yet or not. A lesson done before it was offered is done quietly, with its `early` line if it has one ("Already pinned it? Good."), at most one such line a slot.
  3. Nudges an offered lesson once after `nudge_after` slots, with its `nudge` line. After `drop_after` slots more, marks it `skipped` and moves on.
- **Triggers and `done_when`** are small conditions over what has happened, read from the event log and the actions taken. The kinds this brief needs, in `Lessons.CONDITIONS`:

| Condition | True when |
| --- | --- |
| `day_start` | the day's first slot |
| `action` (arg: action kind) | the clerk has taken that action today, or ever with `"ever": true` |
| `talked` (arg: role) | the clerk has asked at least one topic of someone matching the role |
| `asked_twice` (arg: role) | the clerk asked the same person a second topic in one conversation |
| `ducked_out` | someone ran out of patience in a conversation with the clerk |
| `noted` | the clerk has written in a file today |
| `client_detail` (arg: quest) | the clerk asked the client the question that turns up the quest's hidden detail (7.2) |
| `refused_request` | the clerk turned a work request down |
| `party_returned` (arg: party role or quest) | the party is waiting for a debrief |
| `overdue` (arg: party role) | the party is overdue |
| `no_work_left` | open stamped work is 0 and candles remain |
| `last_candle` | the day's last slot |
| `looked_in` (arg: room) | the clerk looked into the room |
| `overheard` | the clerk opened an overheard exchange |
| `asked_talk` | the clerk asked someone "What's the talk?" |
| `rumour_about` (arg: party role) | someone in the hall holds a version of an event about the party that differs from the clerk's file |
| `corrected` | the clerk corrected a rumour from the file |
| `recalled` | the clerk used recall |
| `quarrel_open` / `quarrel_settled` | the staged quarrel exists / has been mediated |
| `all_of`, `any_of`, `not` | combinations |

- **Mode.** Wenna's first line on day 1 asks "Have you worked a desk before?" The answer (a choice in her opening conversation, `data/dialog/onboarding.json`) sets `onboarding.mode`:
  - `full`: every lesson.
  - `essentials`: only lessons tagged `essential` (days 1, 2 and 5 and the early end); the rest are `skipped` at once.
  - `none`: every lesson is `skipped`; she hands the crib book over and tells the clerk she will be about if wanted. She still leaves on day 7 (B9). The start state, the schedule, the guard and the rails run in every mode.
- **Crib pages.** A lesson that is `done` or `skipped` writes its `crib_page` (if any) to `onboarding.crib`, in order. `onboarding_view()["crib"]` lists them.
- **`onboarding_view()`**, read only by the screen: `{"active", "mode", "guide": {"id", "at": "desk"|"door"|"gone"}, "say": [lines waiting to be said, each with who says it], "points_at": [target keys], "crib": [{"title", "text"}]}`. Lines are taken from the queue by the screen with `take_guide_lines()`, as `take_notices()` works.

## 7. Part 2: the content

### 7.1 `data/onboarding/start.json`

```json
{
  "party_a": {"pick": "two_least_experienced", "quest": "ob_party_a", "expected_return_day": 2, "return_day": 2, "tier": "clean_success"},
  "party_b": {"pick": "two_of_the_rest_most_experienced", "quest": "ob_party_b", "expected_return_day": 3, "return_day": 5, "tier": "costly_success", "hurt_condition": "hurt", "first_sign": "..."},
  "pinned": ["ob_t01", "ob_t03"],
  "slip_w": "q0xx",
  "guide": "wenna_coll"
}
```

`ob_party_a` and `ob_party_b` are quest records in `data/onboarding/quests/` like the others, with `distance_days` and `work_days` that make sense for their return days, and Party B's hidden hazard. `first_sign` is one sentence added to Party B's debrief, filed as told (D8).

### 7.2 A curated quest record

An ordinary quest record (every field `Quest` reads) plus:

```json
"onboarding": {
  "arrives_day": 2,
  "arrives": "client",            // "client", "pinned", "tradesperson"
  "tier_cap": "retreat",          // defaults to onboarding.curated_worst_tier
  "detail": {                     // optional: found only by asking
    "topic": "how_many",          // the interview topic that turns it up
    "approach": "",               // optional: "warm" if only a warm ask works (T11)
    "reveals": "party_size",      // what changes on the form: party_size, a tag, the rank
    "value": 3
  }
}
```

The interview already lets the clerk ask questions whose answers go into the form's notes in the client's words. `detail` makes one of those answers carry a fact that changes the form, and only for the right question (and approach). Check how `interview.gd` and `data/dialog/quest_intake.json` answer today and add the smallest hook that does this; if the intake graph can already gate an answer on a quest field, use that.

### 7.3 A lesson record (`data/onboarding/lessons/<id>.json`)

```json
{
  "id": "d1_follow_up",
  "day": 1,
  "order": 3,
  "after": ["d1_first_talk"],
  "thread": "talk",                // "talk", "gossip" or ""
  "essential": true,
  "guide": "outgoing_clerk",       // a post, never a person's id
  "trigger": {"kind": "talked", "arg": "veteran_at_home"},
  "done_when": {"kind": "asked_twice", "arg": "veteran_at_home"},
  "points_at": ["question_sheet"],
  "say": {"default": "That's what he says to everyone. Ask again."},
  "nudge": {"default": "Ask him again. The second answer's the true one."},
  "early": {"default": ""},
  "nudge_after": 1,
  "drop_after": 2,
  "requires_system": "",
  "crib_page": {"title": "Asking again", "text": "..."}
}
```

`say`, `nudge` and `early` are lines by background (D9). Roles such as `veteran_at_home`, `day1_applicant`, `eager_asker` and `overstater` are defined once in `Lessons.ROLES` as rules (the longest-serving of the starting six at home; the applicant who arrived today; and so on), never as ids.

### 7.4 Clients

Until town pull request 3 lands, curated clients use the quest's `client` field (`{"name", "about"}`) as every quest does now. Name them after townsfolk already in `data/townsfolk/` where one fits, so that pull request 3 can turn each into a townsperson id without new writing. Add a line to `docs/design/town-build-brief.md`'s pull request 3 saying so.

### 7.5 Fallbacks (`data/onboarding/fallbacks/<id>.json`)

```json
{"id": "fb_walk_in_lost_dog", "kind": "counter", "brings": "client", "quest": "ob_fb_q01"}
{"id": "fb_wants_yard", "kind": "hall", "brings": "request", "request": "train", "who": "rested_at_home"}
{"id": "fb_wants_exam", "kind": "hall", "brings": "request", "request": "work", "exam": "next_for_rank", "who": "ambitious_at_home"}
{"id": "fb_unwell", "kind": "hall", "brings": "request", "request": "unwell", "who": "tired_at_home", "condition": "tired"}
{"id": "fb_applicant", "kind": "counter", "brings": "applicant", "from": "generated_or_next_cast"}
{"id": "fb_trader", "kind": "counter", "brings": "trader"}
```

Write at least eight counter fallbacks (six short town jobs, an applicant, a trader) and the three hall kinds. Each counter job is a quest record in `data/onboarding/quests/` with `"onboarding": {"fallback": true}`. A fallback applicant uses the next cast member due to arrive after day 7, brought forward, so no generated adventurer is needed (B10).

### 7.6 The lessons to write

One record each. Lines in quotes are the design's; write the rest in her voice. `E` marks `essential`.

**Day 1: Faces before forms**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d1_mode` E | `day_start` / mode chosen | Wenna | "Have you worked a desk before?" (6.9) |
| `d1_look_down` E | after mode / desk top opened | desk lip | Looking down at the desk, and back up |
| `d1_first_talk` E | after / `talked` veteran | the veteran | "Before any paper. Go and say good morning to..." |
| `d1_follow_up` E | `talked` veteran / `asked_twice` | question sheet | "That's what he says to everyone. Ask again." |
| `d1_dial` E | after / `talked` day 1 applicant with the dial off Pressing | tone dial | The applicant is nervous; the sign-up interview is the talk |
| `d1_patience` | `ducked_out` / at once | | "That's all you'll get today. Come back tomorrow." Teaches it costs nothing |
| `d1_file` E | after talks / `noted` | the file shelf | "Now write down what he told you." "The file is all you'll have when they're three days out." |
| `d1_sign` E | applicant seen / `action` sign_up | sign-up form | First candle |
| `d1_candles` E | first stamp / at once | the candles | "Every stamp burns a candle. Talking doesn't." |
| `d1_first_match` E | after / `action` dispatch of T1 | the board, T1 | Wenna says who would suit it; the player picks |
| `d1_client` E | T2's client waiting / `action` post_quest T2 | the client | Interview, form, rank stamp, seal |
| `d1_pin` E | T2 posted / pinned | the slip | |
| `d1_dispatch_t2` | T2 pinned / dispatched | | |
| `d1_t3` | after / T3 dispatched | T3 | The board as a queue |
| `d1_tracking` E | after / tracking book opened | the drawer | "Two of mine still out. They're yours now." |
| `d1_end_early` E | `no_work_left` / End Day | the snuffer | "Nothing left worth a candle. Pinch them out and go up. A candle you don't need is no loss, but they don't keep till tomorrow." Also fires on `last_candle` with a shorter line if the player found more work |
| `d1_room` | evening / own room opened | the stairs | Bed, strongbox, the rent notice |

**Day 2: Coin**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d2_debrief` E | Party A waiting / debrief opened | Party A | "Ask what they saw, not just what they did." |
| `d2_ask_more` E | in debrief / a second question asked | debrief sheet | One extra question files something |
| `d2_haggle` E | loot on offer / loot bought or passed | the haggle scale | |
| `d2_money` E | after / cash box and pouch opened | under the desk | Desk budget, purse, commission |
| `d2_wait` | two debriefs waiting / at once | | "You don't have to do them all now. They'll wait." |
| `d2_alone` | T4's client / T4 posted | | Wenna says nothing until it is done |
| `d2_how_many` E | T5's client / `client_detail` T5, or posted without | the client | "Did they say how many?" If posted without, the debrief on day 3 says so |
| `d2_trade_job` | T6's tradesperson / T6 posted | | |

**Day 3: Not everyone fits**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d3_refuse` E | W request open / `refused_request` | the asker | "You can say no. How you say it matters." |
| `d3_offer_t7` | after / T7 offered to the asker | T7 | |
| `d3_overstate` E | T8 pinned / the overstater asked about their last job | the overstater | "Everyone's a swordsman at the counter." |
| `d3_party` E | T9 posted / T9 dispatched | the dispatch form | Everyone must agree |
| `d3_sell` | T6 haul in the cellar, trader in / `action` trade | the trader | |
| `d3_sign` | applicant / signed | | Light; the second sign-up |
| `d3_overheard` | talk about Party B in the hall / `overheard` | the table | "What you hear goes in the file. Not all of it's true." |
| `d3_recall` | after a talk / `recalled` | a bubble | Recall on something said on day 1 |
| `d3_quarrel` | `quarrel_open` / `quarrel_settled`, or the end of day 5 | the pair | Talk to each; what each leaves out; mediate. Free |

**Day 4: The rooms, and Party B is late**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d4_overdue` E | `overdue` Party B / tracking book opened | the drawer | Runners and search parties; nobody is dead until marked. Her story of the one she marked |
| `d4_runner` E | after / `action` send_search | search order | |
| `d4_hallway` | after / hallway opened | the arrows | "You'll want to see what they do when they're not at your counter." |
| `d4_look_in` | in hallway / `looked_in` yard | yard door | Jory says a line (guide: `yard_master`) |
| `d4_mark` | day 1 sign-up at home / `exam_run`: the clerk ordered The Mark and ran it to its end | the file, then the exam's sheet | Hugh explains unexamined ratings, rounds, pushing and calling (guide: `examiner`) |
| `d4_appraise` | an unappraised item from Party A / `action` appraise | the item | Carry it to the Magic Room; the warden appraises (guide: `warden`) |
| `d4_train` | after / `action` send_to_room | send chit | Sending costs a candle; looking does not |
| `d4_armoury` | day start / a thing moved into the Armoury or the Cellar | a thing lying on the desk top | Arms to the Armoury, loot to the Cellar |
| `d4_warm_client` | T11's client / `client_detail` T11 | tone dial | The dial matters with clients too |
| `d4_talk` | after / `asked_talk` | anyone at a table | "What's the talk?" People are saying Party B is lost. Passing on that the book still has them on the road lifts spirits |

**Day 5: When it goes wrong**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d5_back` E | Party B waiting / debrief opened | Party B | |
| `d5_why` E | Party B's hazard told / debrief closed | | "I didn't ask. Don't be me." The talk thread's payoff |
| `d5_assess` E | after / `action` assess | Infirmary door | Sister Thole (guide: `infirmary_keeper`) |
| `d5_treat` E | after / `action` treat | Infirmary paper | Her fit call, and that the clerk can overrule it; the guild pays because the guild sent them |
| `d5_party` | T9 waiting / debriefed | | The first party home |
| `d5_crate` | two things loose / a store's plate labelled | the crate, the store, a plate | The crate carries everything at once; things stay where put; labels are for the clerk |

**Day 6: Your desk**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d6_watch` | `day_start` / at once | | She clears her things and only watches. No `points_at` for the rest of the day except on asking her |
| `d6_quota` | after / slate read | the slate | "Your week gets read tomorrow." |
| `d6_correct` | `rumour_wrong` Party B (see 6.6a) / `corrected`, or the day ends | the one who has it wrong | Files hold the facts; correcting from the file builds trust, being caught in a lie costs it |
| `d6_about_you` | someone's greeting shows the clerk's standing / at once | | |
| `d6_evening` | `last_candle` / End Day | | Her comments on the day |

**Day 7: The handover**

| Id | Trigger, then done when | Points at | Notes |
| --- | --- | --- | --- |
| `d7_goodbyes` | slots 2, 4 and 6 / at once | | Goodbyes between stamps, to whoever she is fond of |
| `d7_cover` | `last_candle`, quota short / at once | | She covers the shortfall and says so |
| `d7_leave` E | `last_candle` / she has gone | the door | The farewell (6.8). The crib book is in the drawer |
| `d7_review` | the week's summary / closed | | The review is read as normal |

Crib pages: one for each lesson that teaches a part of the job (about thirty). Each is three to six short lines in her hand: what it is, how to do it, one thing to watch for.

## 8. Part 3: the screen

### 8.1 Wenna in the hall

- A new hall mark `GUIDE_SPOT` at the desk end of the counter, in the base view and the desk-top view's edge. Her figure stands there (stand-in from `Figures` until David draws her) while `onboarding_view()["guide"]["at"]` is `desk`; walks to the door on day 7; is gone after.
- She speaks in scene bubbles (`bubbles.gd`), as staff do in rooms, at the speaker's column above her. Lines from `take_guide_lines()` are shown one at a time, each held for its reading time or until clicked.
- In the talk view her lines go in the bubble column like anyone's. When the player is talking to someone else, her lines wait unless the lesson's record says `"in_talk": true`, in which case they show as a narration line (faint italic) so she can prompt mid-conversation ("Ask again.").
- Clicking her opens option tags: Talk, and the crib book. Talk opens the talk view with her; the question sheet has "The job" (6.8).
- Room keepers' lessons are said by the keeper in their room, as their lines are now.

### 8.2 Pointing at things

- New `ui/onboarding/guide_marks.gd`. For each key in `points_at`, finds the node through `ui/onboarding/guide_targets.gd`, a table from key to how to find it (`"question_sheet"` to the talk view's sheet, `"the_board"` to the hall's board, `"party:<role>"` to that party's figures, `"slip:<quest>"` to the slip, and so on). Keys are data; the table is code, holding no content ids.
- The mark is in the fiction: a small chalk tick drawn beside a thing in the hall, a wax tag tied to a paper or a book, and Wenna turning to face it. It fades in over 0.3 seconds and goes when the lesson is done or skipped, or the view changes. No arrows, no outlines, no dimming, no pop-ups.
- A mark on something in another view (the drawer under the desk) shows on the way to it: on the desk lip, a tick beside the down arrow.

### 8.3 The crib book

- A book in the drawer under the desk, beside the tracking book and day book, drawn as a small worn book with a ribbon. Opened as a `ledger` paper: one page per crib page, in order, in a hand that is not the clerk's (use Vollkorn italic at the clerk's hand's size, so it reads as another person's writing). Turns its pages as every paper does.
- It is there from day 1 and gains pages as lessons finish. After Wenna leaves, it stays for good.

### 8.4 Day 1's early end

The candles' snuffer (already on the desk lip) is what `d1_end_early` points at. Pinching out the candles with it is End Day, as now. No new control.

### 8.5 Settings

`game/tutorial` (on by default) in the settings paper: "Start new campaigns with Wenna's last week." It affects only new campaigns.

## 9. Part 4: lines

- `data/onboarding/lessons/`: every `say`, `nudge` and `early` line, `default` only for now, marked `"draft": true`.
- `data/dialog/onboarding.json`: Wenna's opening conversation with the three answers, and "The job" heading.
- `data/staff/wenna_coll.json`: greetings, goodbyes, reactions and her farewell lines, as other staff have.
- `data/lines/`: lines for the `train` and `unwell` requests; the `party_overdue` event's words for gossip and memory.
- The quarrel's lines and causes in `data/onboarding/quarrel.json`.
- Every curated client's opening words and answers, written to sound like a townsperson, in the house voice.

`GameData.warnings()` lists the drafts, as now.

## 10. The validator

`GameData.validate()` checks `data/onboarding/`: every lesson's trigger and `done_when` use known condition kinds and roles; every `after` names a lesson; every `points_at` key is in the targets table's list (exported as data in `data/onboarding/targets.json` so the validator can read it); every quest named exists; every fallback's `brings` is known; each line has a `default`; the start record's picks are known rules; and `wenna_coll` has the post `outgoing_clerk`.

## 11. Tests

- **Every existing test passes unchanged**, and `tests/fixtures/golden_campaigns.json` does not change. That is the proof that a campaign without the tutorial is the same game.
- **`tests/test_onboarding_start.gd`:** with the tutorial on, day 1 has Party A and Party B out with the right members, return days and tiers; two at home; T1, T3 and W pinned; Wenna at her post; the purse at 10; the leaving event known to all in the hall. With it off, none of this.
- **`tests/test_onboarding_week.gd`:** a scripted clerk follows every lesson in mode `full` for seven days and checks: the stamped work offered each day matches 5.3; every candle is spent on days 2 to 7; day 1 ends with candles left; someone fit is at home for every planned dispatch; Party A comes home clean on day 2, Party B is overdue on day 4 and home on day 5 with exactly one member `hurt` and nobody dead; the quota is met; Wenna leaves at the last candle of day 7; the crib book has a page for every finished lesson; on day 8 the guard and schedule have stopped and slips arrive by the normal rules.
- **`tests/test_onboarding_guard.gd`:** a clerk who refuses everything still has enough stamped work each slot on days 2 to 7; fallbacks lean to the hall after day 4; none come on day 1 or day 8; the guard's draws do not move the simulation's rolls (compare with the same campaign and the guard's generator swapped).
- **`tests/test_onboarding_rails.gd`:** on days 1 to 7 a forced `disaster` kills nobody (each place in 6.4: quests, exams, drills, worsening, death in town); on day 8 it can; curated jobs never go below `retreat`; a short week 1 is covered and gives no warning.
- **`tests/test_lessons.gd`:** each condition kind; ordering with `after`; one offered at a time; done early with the `early` line; nudge and drop; modes `essentials` and `none`; crib pages written for done and skipped lessons; lessons with an unbuilt `requires_system` never load.
- **`tests/test_onboarding_quarrel.gd`:** the quarrel is staged on day 3 or later between two people who fit the record; `fallings_out_of` finds it; mediating it is free and works as built; unsettled, it runs on.
- **`tests/test_requests_train_unwell.gd`:** both new request kinds open, settle with their stamp, and are remembered when turned down.
- **`tests/test_onboarding_save.gd`:** save on each day of the tutorial and load; the rest of the week plays the same as without saving.
- **`tests/test_ui_onboarding.gd`:** Wenna's figure at `GUIDE_SPOT`; her lines as bubbles; a mark appears on the target for a sample of lessons in each view and goes when done; nothing dims, no pop-up or arrow node exists; the crib book opens from the drawer and turns pages; Talk with her shows "The job"; on day 8 she is gone. `test_ui_allowlist.gd` gains `onboarding_view` and `take_guide_lines`.
- **`test_no_content_ids.gd`** passes with the new files.
- **`tools/random_player.gd`:** a `--tutorial` flag plays new campaigns with it on. A random six-month campaign with it on completes, and its report shows week 1's candles used per day.
- **`tools/screenshot.gd`:** with `--tutorial`, shots of day 1's first talk with a mark on the question sheet, the early end at the snuffer, day 4's overdue lesson at the drawer, the Infirmary on day 5, Wenna at the door on day 7, and the crib book open.

## 12. README and documents

- **Status table:** a new row, "Onboarding: Wenna's last week (`docs/design/onboarding-build-brief.md`)".
- **"How to play":** a short section at the top: a new campaign begins with Wenna's last week; what she asks; that nothing is locked; the crib book in the drawer; the setting to start without her.
- **"Project layout":** `sim/onboarding.gd`, `sim/lessons.gd`, `ui/onboarding/`, `data/onboarding/`, `data/staff/wenna_coll.json`, the new design documents.
- **"Rules the brief left open":** the decisions in section 15.
- Add `onboarding-tutorial-week.md` and this brief to `docs/design/`, with a note at the top of the former that this brief settles D1 to D11.
- `docs/content/`: a template and how-to for a lesson record and a fallback.

## 13. Not in this brief

- The three backgrounds, and any line variant beyond `default`.
- The overarching threats; the first sign stays a line in Party B's debrief (D8).
- Lessons for the regional map, field notes, the town's downtime and guild standing: their records can be written with `requires_system` once those systems exist.
- A guide after week 1, the guild master and the office.
- Same-day jobs or midday returns.
- Drawn art for Wenna, the chalk ticks or the crib book: code-drawn stand-ins, as everything else.

## 14. Suggested pull requests

1. **The start state and rails:** the `tutorial` switch, `sim/onboarding.gd` with the start state, the schedule, fixed outcomes, no deaths, safe curated jobs, quota cover and the purse; Wenna's staff record and her leaving; the curated quests and start record; save; tests for start, rails and save. Playable with no lessons yet: the week runs and Wenna stands at the desk.
2. **The candle guard, fallbacks, the quarrel and the two request kinds,** with their tests.
3. **Lessons:** `sim/lessons.gd`, the conditions and roles, modes, crib pages, `onboarding_view()`, all the lesson records with draft lines, the validator.
4. **The screen:** Wenna in the hall and the talk view, bubbles, guide marks and the targets table, the crib book, the setting, UI tests and screenshots.
5. **The rest:** README, documents, templates, the random player's flag.

Each pull request leaves the game playable and every test passing.

## 15. Decisions this brief takes

Each is a default for the build. David can change any of them.

1. **B1. Wenna's caseload is the starting six.** Party A and Party B take two each; the hand-written cast arrive as they do now, giving sign-ups on days 1, 3 and 6.
2. **B2. Lessons pick people by rule.** The first talk is with the longest-serving of the six at home; the nervous first-timer is the day 1 applicant, talked to in the sign-up.
3. **B3. No same-day jobs.** Every curated job is a town job home the next morning (T9 in two days).
4. **B4. Buying a party's loot is part of its debrief's candle.** Only a tradesperson's bill is a separate candle.
5. **B5. Party B is expected on day 3, overdue on day 4, home on day 5.** The overdue lesson and the runner move to day 4.
6. **B6. Two new request kinds, `train` and `unwell`,** so hall fallbacks end in a stamp.
7. **B7. The threat's first sign is a line in Party B's debrief** until threats are built.
8. **B8. Day 1 ends with three candles left,** not two.
9. **B9. In mode "I know the work", Wenna stays at the desk all week** but says nothing unless asked, and still leaves on day 7. (The design had her leave at the end of day 1; staying keeps the week's start state and her farewell the same in every mode, with far less to build.)
10. **B10. A fallback applicant is the next cast member due after day 7, brought forward.**
11. **B11. One lesson is offered at a time;** done-early lines at most one a slot.
12. **B12. The tutorial is on by default for new campaigns,** with a setting to start without it.
13. **B13. Room keepers give their rooms' lessons** in their own voices: Jory in the yard, Hugh for The Mark, the warden for appraisal, Sister Thole in the Infirmary.
14. **B14. Wenna's lines can show mid-conversation as a narration line** only where the lesson asks for it; otherwise they wait until the talk ends.

## 16. Done when

- Every test passes headless: the 1,578 there today unchanged, and the new ones. The golden master's fixture is unchanged. A random six-month campaign with `--tutorial` completes.
- Played by hand from a new campaign at 1920 by 1200, in mode `full`:
  - day 1: Wenna asks about the desk; the clerk talks to a veteran, asks again and gets more; signs on the day's first-timer; posts and sends T2; sends T1 and T3; opens the tracking book and sees Party A and B; ends the day with candles left at Wenna's word;
  - day 2: Party A's debrief, a haggle, the money under the desk, T5's client asked "how many";
  - day 3: the eager adventurer turned down and given T7; the first party sent; talk about Party B overheard; the quarrel mediated;
  - day 4: Party B overdue and a runner sent; the yard looked into; The Mark ordered; an item appraised; "What's the talk?" asked and answered;
  - day 5: Party B home with one member hurt; the cause found; Wenna owns it; assessed and treated in the Infirmary;
  - day 6: a rumour about Party B corrected from the file; the slate read;
  - day 7: Wenna leaves at the last candle and her crib book is in the drawer;
  - every candle used on days 2 to 7; on day 8 the game runs as normal.
- In mode `essentials` the same week plays with the lessons of days 1, 2 and 5 only; in mode `none` with no lessons; in both the start state, Party B's injury and Wenna's farewell happen as in `full`.
