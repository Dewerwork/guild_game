# Next Build Plan: Loose Ends, the Layout, then the Rooms

30 November 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David to check the order.

This plan says what to build next and in what order, after a check of the code at `5029832`. It does not restate the layout plan or the rooms plan. Where they still stand, it points at them. Where the code has moved on since they were written, it says what changes. Its own decisions are numbered N1, N2 and so on, so they do not clash with the D numbers in the other two plans. Section 9 lists them for David to overrule.

The documents it leans on:

| Document | Where | Covers |
| --- | --- | --- |
| Rooms build plan, revision 2 | `docs/design/rooms-build-plan.md` | The rules for rooms stages 3 to 8 |
| Rooms and testing requirements, draft 3 | Project doc `claude/rooms-and-testing-requirements.md` | The requirement IDs the rooms plan cites |
| Layout build plan | Project doc `claude/layout-build-plan.md` | Layout stages 2 to 7 in full |
| Layout stage 1 build brief | Project doc `claude/layout-stage-1-build-brief.md` | Layout stage 1 in full |
| Layout requirements, draft 4 | Project doc `claude/layout-requirements.md` | The requirement IDs the layout plan cites |
| Guild Staff | Claude Docs doc `e2b124e8-4639-4201-aec8-ad0b9b5f4d28`, one tab per person | The five staff sheets |

---

## 1. Where things stand

Merged on `claude/pensive-gauss-91me3q` (the repository's default branch) at `5029832`, pull request #12:

- Rooms stages 1 and 2: conditions, fatigue, the Infirmary, certification, exams in the guild, the visiting examiner, seats and the other desks, the inquiry record.
- Conversation stages 1 and 2: the event log, memory, talk, the bond with the clerk, relationships between adventurers, hall life, overheard talk, promises and farewells.
- Debriefs you can question, and haggling.
- 62 test scripts, 659 tests passing headless.

Not started: layout stages 1 to 7, rooms stages 3 to 8, conversation stages 3 to 8.

`origin/main` is still at pull request #1. Ignore it and work from `claude/pensive-gauss-91me3q`.

## 2. The order, and why

| Step | What it delivers | Changes `sim/` | Needs |
| --- | --- | --- | --- |
| A | Rooms loose ends: trust in place of loyalty, Infirmary events in the event log, grief for deaths in town, Hester Lune's staff record | Yes, small | Nothing |
| L1 | The window, scrolling, desk objects and option tags | No | Nothing (A first is tidier) |
| L2 | Talking at the counter in bubbles, the notepad, the file shelf | One view function | L1 |
| L3 | Stamping by hand with the seal | No | L2 |
| L4 | The quest board close up, pinning, hands | Yes | L3 |
| L5 | Calling a party over and offering the job | Yes | L4 |
| L6 | The hallway, the two stores, carrying, `RoomView` | Yes | L5 |
| R3 | Walking into the rooms: daily places, watching, sending people, the Infirmary and exams played in rooms | Yes | L6, A |
| R4 | Attribute tests and reports | Yes | R3 |
| R5 | Training and growth | Yes | R3 |
| R6 | Party drills, the party exam and charters | Yes | R4 |
| R7 | The Magic Room | Yes | R3 |
| R8 | The staff as characters | Yes | R4 to R7 |
| L7 | Your room | Yes | L6 |

Why this order (N1):

1. **Rooms stage 3 as written would be built twice.** It puts a row of door tabs over the hall and draws each room as its own scene. Layout stage 6 replaces both with the hallway and `RoomView`. Stages 4 to 7 would then each add tests, drills and readings to dialogs that later move into rooms with bubbles and the notepad. Building the layout first means each room's screen is built once, in its final form.
2. **The layout gets harder with every merge.** Since the layout plan was written, the Infirmary dialog, the exam dialog, the overheard note, the examiner's days, the Exam button and three new kinds of request at the desk have all been added to the screen it replaces. Section 5 lists them. The sooner the layout lands, the less it has to move.
3. **Step A is small and unblocked.** It finishes three things the rooms work left for when the conversation system existed. It now does.
4. **Your room goes last.** It adds rent and something to look at, but no new play with the adventurers, and nothing else needs it. It can be slotted in at any point after L6.

### 2.1 Running two sessions at once

This is optional. With one session, ignore it and build each step whole, in order.

With two, split the work into a screen track and a simulation track:

- **Screen track:** L1 to L6, then the screen half of each rooms stage.
- **Simulation track:** A, then the simulation halves of R3, R4 and R5. Section 6 marks each stage's two halves.

Three rules keep the tracks apart:

1. **Each simulation half lands switched off.** A tuning flag in both `data/tuning.json` and the fixture, false, keeps the game playing as before until the screen half switches it on (N13). The flags are `rooms.daily_places`, `tests.enabled` and `training.enabled`. Without this, people would leave the hall each morning for rooms the player cannot yet see.
2. **Merge at stage boundaries.** Merge the simulation track into the screen track at the end of a layout stage, never in the middle. Both edit `ACTIONS`, both tuning files and the README, so expect small conflicts there.
3. **Rejoin after L6.** Once L6 is merged, one session builds the screen halves of R3 to R5, then R6 to R8 whole.

## 3. House rules this work must keep

Every rule in section 3 of the rooms plan and section 3 of the layout plan holds. Breaking any of them is a bug. In short:

1. `sim/` is plain GDScript with no nodes, testable headless.
2. Every player action is a method on `Simulation`, listed in `ACTIONS`, recorded with `_record()` and replayed through `apply_action()`. Stamped actions spend their slot through `_stamp()`, with the cost in `slot_costs`.
3. New randomness uses a generator of its own, seeded from the simulation seed and a key. It never draws from the main generator.
4. The screen reads only the view functions. None may hold a hidden value. F3 alone reads `debug_view()`.
5. What the player is offered may depend only on what the clerk knows (CON-3).
6. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`. In the fixture, new rules are off or set so that existing tests pass unchanged.
7. New event types need an entry in `EventLog.TYPES`, base appraisals in `data/memory/appraisal.json` and an opener in `data/lines/generic.json`. Validation fails without them.
8. New reactions need an entry in `Reactions.EVENTS` and a default in `data/adventurers.json`.
9. Looks are never read by a rule (SIM-1). The one exception is CAR-10: an item must be in the right room to be appraised or fitted.
10. Tests are GUT tests run headless. Read the totals; do not trust the exit code. The README stays current: the status table, "How to play", "Project layout" and "Rules the brief left open".
11. Design documents use no em or en dashes.

---

## 4. Step A: Rooms loose ends

**Simulation and data only.** No screen work.

**Brief:** `docs/design/step-a-build-brief.md`. It names the functions to change and drafts Hester's record. It also fixes something this section missed: a death in the Infirmary or an exam never starts grief, widows a spouse or ends promises about the dead. Where the brief and this section differ, the brief wins.

### 4.1 What it delivers

- People decide whether to go where the clerk sends them by how much they trust the clerk, not by their loyalty to the guild.
- Being assessed, treated, signed fit against advice, getting worse, and dying in town all become events. People remember them and can bring them up when you talk.
- Hester Lune has a staff record, so R3 can put her in the Magic Room.

### 4.2 Trust in place of loyalty (N2, retires rooms D3)

Rooms D3 said loyalty would stand in for trust until conversation stage 1 added the bond. The bond exists now: `Adventurer.trust`, 0 to 100.

**Following a request.** In `sim/requests.gd`, `Requests.follows()` reads `adventurer.trust` where it read `adventurer.loyalty`.

- Rename the tuning key `requests.loyalty_weight_percent` to `requests.trust_weight_percent` in both files, keeping its value (50).
- Rewrite the class comment.
- Any test that sets loyalty to force a refusal now sets trust. No test is dropped.

**Reactions about the clerk's judgement.** These move trust in place of loyalty, by the same amount:

| Reaction | Today | After |
| --- | --- | --- |
| `overrule_failed` | loyalty -3, morale -6 | trust -3, morale -6 |
| `overrule_trusted` | loyalty 3, morale 2 | trust 3, morale 2 |
| `exam_called_against_wish` | loyalty -2, morale -4 | trust -2, morale -4 |

`exam_passed` keeps its loyalty, because passing makes them proud of the guild, not of the clerk. `overrule_failed_party` and `exam_failed` are unchanged.

**The README.** Move D3 out of "Rules the brief left open" with a line saying the bond replaced it.

### 4.3 Infirmary events in the event log

The rooms plan (section 14) listed these events for when the event log existed. It exists now.

| Event | Written when | Parts | Facts | Size | Clerk knows |
| --- | --- | --- | --- | --- | --- |
| `condition_found` | A condition becomes known: by assessment, by a refusal at dispatch (D27), or later by a test | `found` (them), `had_them_seen` (clerk, when the clerk ordered it) | `condition`, `severity`, `how`, `by` (staff id or "") | 1 to 3, by severity | Yes |
| `treated` | A treatment ends | `treated`, `had_them_treated` (clerk, when ordered) | `condition`, `treatment`, `by`, `paid_by` (`guild` or `self`) | 1 | Yes |
| `overruled_infirmary` | The clerk signs someone fit against Sister Thole's advice | `signed_fit`, `signed_them` (clerk) | `conditions`, `advised_by` | 2 | Yes |
| `condition_worsened` | A condition rises in severity | `worsened` | `condition`, `from`, `to` | 2, or 3 at severity 4 and above | Only once the condition is known |
| `died` (existing) | A death in the Infirmary or in an exam | `died`, `saw`, `in_hall` as now | Add `where`: `infirmary` or `exam` | 5, as now | Yes |

Notes:

- **Deaths in town reuse `died` (N3).** The rooms plan named a new `died_in_town` type. Adding a `where` fact to the existing `died` event means grief, memory, appraisals and openers already written for deaths apply as they are. The notice stays `died_in_town`. Witnesses are whoever else was in a bed, or the other candidates in the run.
- **Staff are named in facts, not as people (N4).** Staff are not adventurers and have no memory yet, so Sister Thole is the `by` fact, not a part. They join the event's people when staff join the social simulation.
- **`sat_exam` keeps the name the code gave it.** The rooms plan's table called it `exam_sat`, but the code wins (N14).
- **Openers and appraisals** are drafts for David's review. Mark them in the pull request. Draft each in the voice of the person remembering: "They had me in a bed for two days for a scratch" is the kind of line.

### 4.4 Hester Lune's staff record

New `data/staff/hester_lune.json`, with the same keys as the other four records today:

```
age, bias, id, moves, name, people, post, proctor_skills, room, short_name, signs_as, start, voice
```

- `room` is the Magic Room. Fill the record from her tab in the Guild Staff doc. If the session cannot reach the doc, stop and ask David for a Markdown export of the tab.
- Her four bias rules (`borrowed_power`, `untutored_blood`, `collegium`, `folk_working`) come with R7. If `GameData.validate()` refuses bias ids that have no rule in `sim/bias.gd`, leave `bias` empty for now and say so in the pull request.

### 4.5 Last words (optional)

No cast sheet has `last_words`, so the `died_in_town` notice falls back to generic wording.

- Draft `last_words` for the twelve hand-written adventurers from `docs/cast/*.md`.
- Mark them `"draft": true`, as rooms D21 says, so `GameData.warnings()` lists them for David.
- Skip this if time is short; nothing depends on it.

### 4.6 Tests

- **`tests/test_infirmary_events.gd`:**
  - Each event is written once, with its parts, facts, size and what the clerk knows.
  - `condition_worsened` stays hidden from the clerk until the condition is known.
  - A death in the Infirmary writes `died` with `where`.
  - Replay writes the same events.
  - Someone treated can raise it when talked to: the opener validates and is reachable.
- **`tests/test_requests.gd`** (or the Infirmary tests that cover refusals today): trust decides; loyalty no longer moves the chance.
- **`tests/test_staff_data.gd`** (new if it does not exist): every staff record loads, and Hester's room is the Magic Room.

### 4.7 Done when

- Every test passes headless.
- A random six-month campaign runs without errors. Its figures move, because the new memories pull morale, grief follows deaths in town and requests read trust. The pull request says which moved.
- Played by hand, someone you had treated against their wish brings it up the next time you talk.

---

## 5. Layout stages 1 to 6

Build them as `claude/layout-build-plan.md` and `claude/layout-stage-1-build-brief.md` describe. In L1, commit those two, `claude/layout-requirements.md` and this plan to `docs/design/`. The corrections below come from checking those documents against the code at `5029832`.

### 5.1 For every layout stage

- **Base and counts.** Read `5029832`, 62 test scripts and 659 tests wherever the layout documents say `333cc0b`, 44 and 448. "Keep every simulation test untouched" now covers the rooms and conversation tests too.
- **The campaign check.** `tools/play_month.gd` now reports Infirmary and exam figures. For L1 to L3, those must match the run before the change as well.
- **Stand-ins to move.** Section 12 of the layout plan said that if a rooms or conversation stage landed first, it would use a stand-in for the layout stage to move later. Several did. Each stage below says which stand-ins it moves.

### 5.2 Layout stage 1

The brief stands, with these additions. They are all things the rooms and conversation work put on the screen after the brief was written.

| On the screen today | After L1 |
| --- | --- |
| Top bar: **Infirmary** button | A **bed board** on the desk: a small slate with one peg per bed, pushed in when a bed is taken, from `infirmary_view()`'s `beds` and `bed_count`. Click opens `InfirmaryDialog`. Hover names who is in each bed |
| Top bar: the **examiner's days** line, while a visit is announced | Written on the **calendar**: the visit's days ringed in red, and a line under the month naming the days, from `examiner_view()` |
| Top bar: **Exam** button, while an exam is open today | An **exam slip** propped on the desk for each run open today, naming the candidate and the exam. Click opens `ExamDialog` through the existing `exam_pressed(run_id)` handler |
| Front-desk card for a request, with its reason ("Wants work", "Would like to go out with...", "Would rather not go out with...", "Has come to say goodbye") | Option tags on the person. The reason goes as a small word line under their name tag and in their hover text. The tags are **Answer** (or **Hear them out** for a farewell) and **File** |
| The "..." mark over a table with an overheard exchange | Unchanged in L1. It is a click in the hall, not a card. The note it opens takes the new paper frame |

These stand-ins (N5) last until R3. The bed board and exam slips go on the left of the desk with the morning tray. Positions are the session's to tune.

**Paper frame and fit test.** `InfirmaryDialog`, `ExamDialog` and `OverheardDialog` take the new `Modal` shape. Their stamping buttons go in the fixed foot. Add these rows to the fit test's worst cases in section 5.3 of the brief:

| Paper | Worst case |
| --- | --- |
| Infirmary | Every bed full, each patient with the most conditions the data allows, a visitor at each bed, every treatment offered |
| Exam | The D exam with both parts, every round played, both extra rounds pushed, the longest proctor lines in the data |
| Overheard note | The longest exchange in `data/lines/exchanges.json` |
| Debrief | Add every question asked and the haggle bar open to the brief's row |
| Adventurer file | Add the most conditions, a certification history and an unexamined rank to the brief's row |

**Tests.** Add `tests/test_ui_exams.gd` and `tests/test_ui_infirmary.gd` to the brief's list of tests to rewrite. Both press top-bar buttons today. Every case they cover must still be covered.

### 5.3 Layout stage 2

The layout plan's section 6 stands, with these additions:

- **Overheard talk moves to bubbles (N6).** The layout plan left overheard talk to conversation stage 2, which built it as a mark over the table and a note.
  - In L2, clicking the mark plays the exchange in `ui/bubbles.gd` at table scale, one line at a time, over the two speakers.
  - Clicking a bubble recalls, as at the counter.
  - `ui/overheard_dialog.gd` is deleted. `overhear(day, index)` is unchanged.
- **Debrief questions go on the notepad.** At the counter, the debrief's questions are topics on the notepad. Each answer comes in a bubble from the member who speaks. The loot list and haggle bar lie on the debrief sheet, as the plan says. `ask`, `pick_loot`, `haggle_strike`, `set_bill` and `end_debrief` are unchanged.
- **Farewells, promises and mediation.** These are file-chat choices today. They move to the notepad with the rest of the chat, unchanged. A farewell is answered at the counter like any request, and its one chance to talk them round is the notepad.
- **The file as a desk paper** shows everything the file dialog shows today. That includes Conditions, the certification history and "unexamined" beside a rank never examined. `files_view()` rows add `examined` (true or false), since the file shows it.
- **Sitting with someone** stays in the Infirmary dialog until R3 moves it to the bedside.

### 5.4 Layout stage 3

The layout plan's section 7 stands, with these changes to its table of papers that take the seal:

- **Remove the rank test.** Rooms stage 2 removed it (rooms D5). The sign-up desk offers The Mark in its place.
- **Add the six stamped rooms actions** (N7):

| Action | Paper |
| --- | --- |
| `assess` | An assessment order |
| `treat` | A treatment order naming the treatment and who pays |
| `sign_fit` | A fitness slip. Over Sister Thole's advice it carries her note, "Against advice", before it is sealed |
| `order_exam` | An exam order |
| `nominate` | The nomination form for the visiting examiner |
| `petition` | The petition for an S exam |

- **Where the seal is used.** Until L6 these papers lie inside the Infirmary and exam dialogs, and the seal (STP-9, carried on a cord) stamps them there. From R3 they lie at the bedside and in the rooms.
- **Free actions stay in black ink:** `discharge`, `fit_limb`, `sit_with`, `test_move` and `argue_result`.
- **A dry pad** (STP-8) leaves no mark on these papers either.

### 5.5 Layout stage 4

No corrections. The rooms and conversation work added nothing to the board, and exams are not quests. Requests for work of kind `with` still name a companion when an adventurer asks from the board (layout D4).

### 5.6 Layout stage 5

The layout plan's section 9 stands, with these additions:

- **Conditions come through `offer()`.**
  - Someone with a known condition that bars dispatch is shown greyed at the counter with the condition named, and is not asked.
  - Someone with an unknown barring condition refuses when offered the job, and the refusal makes it known (rooms D27). It writes `condition_found` with `where: "desk"` (from A).
- **Signing fit moves to the counter.** Signing fit from the dispatch form (`_on_dispatch_sign_fit` today) becomes the fitness slip, sealed with the person at the counter, before the offer.
- **Relationship refusals come through `offer()` too.** Not going with someone they hold a grudge against, and not being split from a partner, both arrive as bubbles. Add them to `test_offer.gd`'s check that offers answer as `dispatch` used to.
- **Sending above the rank on file** is still allowed and still noted in the inquiry record (rooms D15).
- **A hook for charters.** The form accepts a list of ids to call over at once. R6 uses it for chartered parties.

### 5.7 Layout stage 6

The layout plan's section 10 stands, with these additions:

- **The four rooms' doors stay shut until R3,** as layout D6 says, and the desk stand-ins from L1 stay until then. `door_state(room)` returns nothing for them yet. R3 opens the doors and fills `door_state`. Build R3 straight after L6 so the gap is short.
- **Fitting a limb needs the limb in the Infirmary.** `fit_limb(adventurer_id, item_uid)` exists already. L6 adds its CAR-10 check: the item's `room` must be `infirmary`. A limb bought from a tradesperson lands on the desk and is carried there. The refusal names where the limb is.
- **The Cellar** takes the overlay hook for exams, as planned. R3 moves the E exam there.
- **People in the hallway** (HAL-8). Build the walk so R3 can reuse it for people going to and from the rooms each morning.

---

## 6. Rooms stages 3 to 8 on the layout

The rules for each stage come from sections 8 to 13 of `docs/design/rooms-build-plan.md` (revision 2). The screen bullets in those sections are replaced by what follows: the door tabs, the `room_art.gd` scenes, the dialogs and the file-chat buttons. Each stage keeps its covered requirement IDs, data, tuning, tests and "done when" from the rooms plan, with the changes below.

### 6.1 For every rooms stage

- **Events.** The event log exists, so each stage writes its events from the rooms plan's section 14 as it lands. Each needs TYPES, appraisals and an opener (house rule 7). Staff go in facts (N4).
- **Feelings.** `chemistry_bonus` no longer exists. Wherever the rooms plan moves it (sparring, drills, charters), change feelings with `Relations.change()` (liking, trust, respect) and read them with `Chemistry.feeling()`. Mentorships and rivalries are the `mentor` and `rivals` kinds in `Relations`, reached through `update_kind()` (N11).
- **Trust.** Consent and requests read trust (A).
- **Stamping.** Every stamped room action is a seal press on a paper (L3). Every free one is a black tag.
- **People in rooms.** Everyone in a room has the hall's tags plus the room's own (ROM-4). Talk in a room uses bubbles and the notepad where they stand (CTR-12).
- **Each stage** updates the README, the random player and `tools/play_month.gd`.

### 6.2 R3: Walking into the rooms

**Simulation half.** As section 8 of the rooms plan, with these changes:

- **Daily places run before hall life.** `_choose_rooms()` runs each morning before `_hall_life()`. Hall life seats only the people it placed in the hall, so the hall's tables and the rooms never disagree.
- **No one is in the Testing Room or the Cellar unbooked (N8).** Daily places choose among the hall, the yard and the Magic Room. People in a bed are in the Infirmary.
- **A view function for the rooms.** New `rooms_view()`: for each room, who is there, a word for what they are doing, the staff on duty, any run in progress, and what its door shows. It holds only what anyone walking in would see.
- **`door_state(room)`** reads `rooms_view()`:

| Door | What it shows |
| --- | --- |
| Testing Room or Cellar | "Exam in progress" while a run is open there |
| Infirmary | A lamp lit outside while any bed is taken |
| Training Yard | Sounds while anyone is training |
| Magic Room | A glow under the door during a reading |

- **Looking in.** `look_in(room)` is free and recorded. The screen calls it from `RoomView.entered()`. It returns the same words all day. Its observations go into each person's file under Seen, never as a band (WAT-4). Keep a count of mornings looked in per room, for Sister Thole's arc in R8.
- **The E exam moves to the Cellar (N9).** `exam_e`'s room in `data/exams.json` becomes `cellar` (ROM-6).
- **Events:** `sent_to_room` and `refused_room`.
- **Flag:** `rooms.daily_places`, on in data and off in the fixture once the screen half lands.

**Screen half.**

- **The doors open.** Four new `RoomView` subclasses in `ui/views/rooms/`: `testing_room_view.gd`, `yard_view.gd`, `magic_room_view.gd` and `infirmary_view.gd`. Their art goes in `ui/art/room_art.gd`, with the fixtures each room has from `data/fixtures.json` drawn in their spots.
- **The Infirmary is a room** (ROM-5).
  - Its beds show whoever is in them. Bedside tags: **Assess**, **Treat**, **Sign fit**, **Discharge**, **Fit limb** and **Sit with**.
  - The first three lay their paper at the bedside for the seal.
  - **Sit with** calls `sit_with()` as now, then opens a talk at the bedside, with bubbles and the notepad (N10). The sitting still counts once a day, and the talk follows the usual rules for talk.
  - Delete `ui/infirmary_dialog.gd` and the bed board from L1.
- **Exams are played in rooms** (ROM-3).
  - The candidate stands in front and the proctor's lines come in bubbles. The moves (`test_move`) are on the notepad, and the margin is kept in chalk on a slate in the room.
  - The exam's own room is the Testing Room for F, the Cellar for E and the yard for D's bout. The D exam's Brief is in the Testing Room.
  - An exam open today shows "Exam in progress" on its door, and a line in the morning tray says where.
  - Delete `ui/exam_dialog.gd` and the exam slips from L1.
- **The visiting examiner.**
  - During a visit, Thava Sorn sits in the Testing Room, and its door says so.
  - The nomination and petition forms are papers from the desk drawer, sealed at the desk.
  - **Argue the result** (`argue_result`) is a free tag on her the day after a result.
  - Her visit's days stay ringed on the calendar.
- **Sending someone.** A **Send to...** tag on anyone in the hall or a room lays a chit naming the room and the purpose. The seal sends them (`send_to_room`). They answer in a bubble, in their own words when they refuse. In this stage the purposes are sitting with Sister Thole and assessment. Later stages add theirs to the chit.
- **Coming to the desk** (CTR-11). A **Come to the desk** tag on someone in a room walks them up the hallway to the counter.
- **Fixtures.** Each room shows its empty fixture spots. Clicking one shows what could go there and its cost, and the seal buys it (`buy_fixture`).
- **People walk** between the hall and the rooms each morning through the hallway (HAL-8).

**Tests.**

- The rooms plan's own: `test_rooms.gd`, `test_requests.gd` and `test_watch.gd`.
- **`tests/test_room_views.gd`:**
  - Each room shows the people `rooms_view()` lists.
  - Entering records one `look_in`.
  - The bedside tags work, and a sealed treatment order treats.
  - An exam can be played to the end through the notepad.
  - A refusal shows in a bubble.
  - The doors' signs match `door_state`.
- **Rewrite** `test_ui_exams.gd` and `test_ui_infirmary.gd` for the rooms. Every case is kept.

**Done when:** the rooms plan's stage 3 test holds by walking. Turn into the hallway, see the lamp lit outside the Infirmary, walk in, sit with whoever is in bed, then go to the yard and send someone to Sister Thole, who refuses you in their own words.

### 6.3 R4: Attribute tests and reports

**Simulation half.** As section 9 of the rooms plan, with these changes:

- **Test catches write events.** A condition caught by a test writes `condition_found` with `where: "test"` (from A), and a `condition_found_test` file template. Every finished test writes `attribute_tested`.
- **Telling them (SOC-2) becomes talk topics.** After a report, the person's next talk offers it on the notepad under their name: "Tell them straight", "Soften it" or "Keep it on file". These fire the same reactions as the plan says.
- **"Ask" keeps fixed question lists** (rooms D11). Using the conversation topics for exam questions is a later change, not part of this plan.
- **Flag:** `tests.enabled`.

**Screen half.**

- **Booking.** Adds "a test" to the **Send to...** chit, listing the formats that suit the person, with their costs and times.
- **Playing a test.** Each test is played in the room its format names. The proctor speaks in bubbles. Push and stop are on the notepad, and for the Oral, the Panel and the Brief, so is Ask.
- **Readings.** The report is a paper laid on the desk, sealed by the proctor's signature, not the clerk's seal.
- **The file** gains a Readings table, as the plan says.

**Done when:** the rooms plan's stage 4 holds, played in the rooms.

### 6.4 R5: Training and growth

**Simulation half.** As section 10 of the rooms plan, with these changes:

- **Sparring moves feelings, not `chemistry_bonus`.** A week sparring together moves both people's liking and respect through `Relations.change()`, by their feeling for each other and their temperaments.
- **Mentorships and rivalries** start through `update_kind()` when the plan's tests hold: a rank gap of 2 or more and the Mentor talent or Empathy 60 or more for a mentorship. This writes the existing `relation_changed` event.
- **Events:** `trained_week`.
- **Flag:** `training.enabled`.

**Screen half.**

- **Training.** Adds "training" to the chit, with a focus and an optional sparring partner.
- **The yard view** shows trainees at their work, with Jory. Jory's yard log is chalked on a board on the yard wall, a line per trainee, and copied to each file.

**Done when:** the rooms plan's stage 5 holds. In addition, two people sparring for a month show it in how they talk about each other.

### 6.5 R6: Party drills, the party exam and charters

As section 11 of the rooms plan, with these changes:

- **Drills change feelings through `Relations.change()`.** Carrying together raises liking and respect. Friction lowers liking.
- **The Long Watch is held in the Cellar** (ROM-6).
- **Watching supper** (`watch_supper`, free) is a tag on a table in the hall in the evening light.
- **Chartered parties.**
  - A chartered party's name and rank go on a strip along the top of the board view (L4).
  - At the counter, a chartered party is called over in one click with L5's hook.
  - Calling over only part of it shows the morale cost (rooms D18) in the hover before anyone is asked.
- **Events:** `drill_run` and `chartered`.

**Done when:** the rooms plan's stage 6 holds, with the Wrong Map played in the Testing Room and its incidents told in bubbles.

### 6.6 R7: The Magic Room

As section 12 of the rooms plan, with these changes:

- **Appraising needs the item in the Magic Room.** `appraise(item_uid)` refuses unless the item's `room` is `magic_room` (CAR-10). The item is laid in the chalk circle and the order sealed there.
- **The wards are paid, not carried (N12).** `set_ward_share` stays the rule. The chalk lines are drawn fresh, worn or broken by the wards' state, and nothing is carried to keep them.
- **Consent** for the Font and the Lantern reads trust (A).
- **Hester's biases** go into `sim/bias.gd`, and her record from A gains them.
- **Readings** are a chit purpose. A refusal to sit for the Font is a bubble and an answer on file.
- **Events:** `reading_taken`.

**Done when:** the rooms plan's stage 7 holds. In addition, a cursed item carried from the desk to the circle is found cursed there.

### 6.7 R8: The staff as characters

As section 13 of the rooms plan, with these changes:

- **Talking to staff** (`talk_staff`) uses the plan's small graph (`data/dialog/staff_talk.json`). It is shown with bubbles and the notepad in the staff member's room: a **Talk** tag on them, like anyone else.
- **The documents.** `docs/staff/<id>.md` holds each tab of the Guild Staff doc. A session that cannot reach the doc asks David for an export.
- **Beats that wait** (rooms D20) stay inert with `waits_for`. These are Jory as the informer, the Grey Book, Hugh's inquiry, Thava on the panel, the Saltmarch question and Hester's leave. The open questions in section 10 decide some of them.
- **Joining the staff** (RM-8). A successor's post puts them in a room as staff, drawn with their adventurer figure.

**Done when:** the rooms plan's stage 8 holds, with each scene played in the staff member's room.

---

## 7. Layout stage 7: Your room

As section 11 of the layout plan. No corrections. The bed calls `end_day()`, which already runs the Infirmary's night.

## 8. Not in this plan

- **Conversation stages 3 to 8** have no brief yet.
  - Stage 3 (gossip, rumour and the clerk's reputation) is mostly simulation. It is a good fit for the simulation track in section 2.1 once A is merged. Write its brief when a session is free for it.
  - Stage 5 (the town and downtime) replaces R3's daily places, so write it after R3.
- **The guild master's office** (layout D13), **the clerk's promotions** (rooms D8) and **the threats.** Several staff beats wait on them.

## 9. Decisions this plan takes

Each is a default for the build. David can change any of them.

1. **N1. The layout comes before rooms stages 3 to 8,** so each room's screen is built once. Your room comes last.
2. **N2. Trust replaces loyalty** in room requests, at the same weight. The three reactions about the clerk's judgement move trust in place of loyalty, by the same amounts. Rooms D3 is retired.
3. **N3. A death in town writes the existing `died` event** with a `where` fact, not a new type, so everything already written for deaths applies.
4. **N4. Staff are named in an event's facts, not as its people,** until staff join the social simulation.
5. **N5. Until R3, the Infirmary and open exams are reached from desk objects:** a bed board and exam slips. The examiner's days are on the calendar.
6. **N6. Overheard talk moves to bubbles at table scale in L2,** and its note is deleted.
7. **N7. The seal takes the six stamped rooms actions** in L3. Before R3 it works inside the Infirmary and exam dialogs.
8. **N8. No one goes to the Testing Room or the Cellar unbooked.** Hall life seats only those daily places left in the hall.
9. **N9. The E exam is held in the Cellar,** as the layout requirements say.
10. **N10. Sitting with someone opens a talk at the bedside.** The sitting still counts once a day, as now. This retires rooms D4's stand-in.
11. **N11. Sparring, drills and charters move feelings through `Relations`,** since `chemistry_bonus` is gone. Mentorships and rivalries are relation kinds.
12. **N12. The wards are paid, not carried.** The chalk is drawn from the wards' state.
13. **N13. In two-track mode, each simulation half lands switched off** behind a tuning flag, until its screen half switches it on.
14. **N14. `sat_exam` keeps its name** from the code.

## 10. Open questions that block nothing

**New:**

1. Is the order right for you? The alternative is rooms stage 3 now, on door tabs, which gets new play in front of you sooner but builds each room's screen twice.

**Still open from the rooms plan's section 17.** Each has a default there.

2. Seniority weights: quests completed most, then years before joining, then weeks in the guild?
3. Visit length: five days, up to fifteen seats a season?
4. Maren's reason for leaving Saltmarch: is it the guildmaster selling passes? (Also a comment on the Guild Staff doc.)
5. Is Jory always the Silver Ledger's informer when that threat is drawn? (Also a comment.)
6. Does Hugh's Grey Book count toward the clerk's promotions? (Also a comment.)
7. The coworker Odo Fenn and the adventurer Odo Pell share a first name. Rename one?
8. May someone sit, or be nominated for, an exam more than one rank above their file? The plan allows it, and the danger table prices it.

## 11. Suggested pull requests

| Step | Pull requests |
| --- | --- |
| A | Trust in requests and reactions. Infirmary events. Hester's record and last words |
| L1 | As its brief lists, with the stand-ins in 5.2 in the desk view's pull request |
| L2 | As the layout plan lists, with overheard bubbles and the debrief notepad in the notepad's pull request |
| L3 | As the layout plan lists, with the rooms papers in the "papers that take stamps" pull request |
| L4 to L6 | As the layout plan lists, with 5.6 and 5.7 folded in |
| R3 | Daily places, `rooms_view`, `look_in` and requests. The Infirmary as a room. Exams in rooms. The other three rooms, sending, fixtures |
| R4 to R8 | As the rooms plan lists, each with its screen in rooms |
| L7 | As the layout plan lists |

## 12. Done when

- Every step is merged, every test passes headless, and the README's status table lists them.
- A random six-month campaign runs without errors. Step A moves its figures. From then through L3, the report matches the one taken after A for the same seed. After that it differs only where a plan changes a rule.
- Played by hand: a day can be played from the desk to the rooms and back without opening a top bar, a front-desk card or a dialog that floats over the hall. In that day you post a job, examine someone in the Cellar, sit with someone in the Infirmary, send someone to the yard and watch them train, and go to bed.
