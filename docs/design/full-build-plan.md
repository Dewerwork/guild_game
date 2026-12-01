# Full Build Plan: the Layout and the Rooms, Every Phase

30 November 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This is the one document to build from. It covers every phase still to build in the layout rework and the rooms work, in order, with each phase written out in full. It replaces these for building purposes:

- `next-build-plan.md`
- `layout-build-plan.md`
- `layout-stage-1-build-brief.md`
- stages 3 to 8 of `rooms-build-plan.md`

Those stay in `docs/design/` as history. Where they and this document differ, this document wins. Where this document and the code differ, the code wins: say so in the pull request.

Requirement IDs in brackets, such as (WAT-2) or (BRD-5), point at `layout-requirements.md` and `rooms-and-testing-requirements.md`. You never need those to build; they say why. Everything a phase needs to build is written here, including the data lists the requirements hold.

---

## Part 0. Using this plan

### 0.1 What is built and what is left

Built and merged on `claude/pensive-gauss-91me3q`, the repository's default branch:

- The core game: quests, fit, outcomes, the calendar, money, files, debriefs, the hall seen from the desk.
- The cast and the sign-up desk, chemistry and temperament, growth, stories, tradespeople, the armoury, searches.
- Rooms stages 1 and 2: named conditions, fatigue, the Infirmary, certification, rank exams in the guild, the visiting examiner, seats and the other desks, the inquiry record.
- Conversation stages 1 and 2: the event log, memory, talk, the bond with the clerk, relationships, hall life, overheard talk, promises and farewells.
- Debriefs you can question, and haggling.
- Step A: room requests read trust, Infirmary and exam events in the event log, grief for deaths in town, Hester Lune's staff record, last words.

The base for this plan is `a4aabb1` (pull request #14): 65 test scripts, 700 tests passing headless. If the pull request that adds the design documents and the Hester F3 test has merged since, its merge is the base, with 701 tests.

`origin/main` is still at pull request #1. Ignore it.

### 0.2 The phases, in order

| Phase | What it delivers | Changes `sim/` | Needs |
| --- | --- | --- | --- |
| L1 | A window that fits the screen, scroll bars on every paper, desk objects in place of the top bar and panels, option tags in place of the front-desk cards | No | The base |
| L2 | Talking at the counter in speech bubbles, the notepad, the file shelf under the desk | One view function, closed files | L1 |
| L3 | Stamping by hand with the seal and the rank stamps | No | L2 |
| L4 | The quest board close up: pinning, moving and taking down slips; hands | Yes | L3 |
| L5 | Calling a party to the counter and offering the job for free | Yes | L4 |
| L6 | The hallway, the Armoury and the Cellar, carrying things, and the base room view | Yes | L5 |
| R3 | Walking into the rooms: where people spend the day, looking in, sending people, the Infirmary and exams played in their rooms, fixtures | Yes | L6 |
| R4 | Attribute tests, readings and reports | Yes | R3 |
| R5 | Training and growth | Yes | R3 |
| R6 | Party drills, the party exam and charters | Yes | R4 |
| R7 | The Magic Room: readings, appraisal, the wards | Yes | R3 |
| R8 | The staff as full characters | Yes | R4 to R7 |
| L7 | Your room upstairs: bed, rent and food, furnishings | Yes | L6 |

Why this order (G1):

1. **Each room's screen is built once.** The rooms plan's stage 3 would have put door tabs over the hall and drawn each room as its own scene, which L6's hallway and room view replace. Every later rooms stage would then have added tests, drills and readings to dialogs that later move into rooms. Building the layout first means each room is built once, in its final form.
2. **The layout gets harder with every merge.** Every rooms or conversation stage that lands first adds more screen for the layout to move.
3. **Your room goes last.** It adds rent and something to look at, but no new play with the adventurers, and nothing else needs it. It can be built at any point after L6.

### 0.3 How to work through it

- Build one phase at a time, in order. Each ends playable, with every old and new test passing headless and the README current.
- At the start of a phase, read its section, Part 1, and the README.
- Every phase updates:
  - the README: the status table (one new row per phase), "How to play", "Project layout" and "Rules the brief left open";
  - `tools/random_player.gd` and `tools/play_month.gd`, so a random campaign exercises what the phase added;
  - `tools/screenshot.gd`, so it saves every view that exists;
  - `tests/test_ui_fit.gd` (from L1), with every new paper and view.
- Each phase lists its decisions, numbered by phase (L2-1, R4-3 and so on). Each is a default David can overrule. When a phase changes one, say so in the pull request and in "Rules the brief left open".
- Each phase ends with suggested pull requests. Keep each pull request playable.
- Stop and ask David before:
  - removing any player action this plan does not name;
  - changing a cast sheet beyond the new fields a phase lists;
  - building a staff story beat that waits on a system not in the code (R8).

### 0.4 Running two sessions at once

Optional. With one session, ignore this and build each phase whole, in order.

With two, split the work:

- **Screen track:** L1 to L6, then the screen half of R3, R4 and R5.
- **Simulation track:** the simulation halves of R3, R4 and R5, while the screen track does L1 to L6. Each of those phases marks its two halves.

Three rules keep the tracks apart (G5):

1. **Each simulation half lands switched off.** A tuning flag, false in both `data/tuning.json` and the fixture, keeps the game playing as before until the screen half switches it on. The flags are `rooms.daily_places` (R3), `tests.enabled` (R4) and `training.enabled` (R5). Without them, people would leave the hall each morning for rooms the player cannot see yet.
2. **Merge at phase boundaries.** Merge the simulation track into the screen track at the end of a layout phase, never in the middle. Both edit `ACTIONS`, both tuning files and the README, so expect small conflicts there.
3. **Rejoin after L6.** Once L6 is merged, one session builds the screen halves of R3 to R5, then R6 onward whole.

### 0.5 Where to start

- **Branch:** work on a new branch from the base in 0.1 for each phase.
- **Godot in a cloud session.** Godot is not installed in the container. Download the 4.7.2 Linux build (`Godot_v4.7.2-stable_linux.x86_64.zip`) from the Godot GitHub releases page, import the project, then run GUT as the README says.
- **Design documents.** `docs/design/` holds this plan, the requirements and the earlier plans. The five staff are written up in the Guild Staff doc, a Claude Docs doc (`e2b124e8-4639-4201-aec8-ad0b9b5f4d28`, one tab per person). A session that needs a tab and cannot reach the doc stops and asks David for a Markdown export.

---

## Part 1. Rules for every phase

### 1.1 House rules

From the code and the README. Breaking any of them is a bug.

1. `sim/` is plain GDScript with no nodes, testable headless.
2. Every player action is a method on `Simulation`, listed in `ACTIONS`, recorded with `_record()`, and replayed through `apply_action()`. Stamped actions spend `slot_costs.<action>` through `_stamp()`.
3. New randomness uses a generator of its own, seeded from the simulation seed and a key (as `Growth.rank_up` and the test-run engine do). It never draws from the main generator, so adding a feature never changes a quest's outcome in an existing replay.
4. The screen reads only the view functions. None may hold a hidden value. Hidden values go to `debug_view()`, which only F3 and tests read.
5. What the player is offered may depend only on what the clerk knows (CON-3).
6. Content lives in `data/`. `GameData.validate()` checks it on start, and `test_data.gd` fails on any problem. Fields marked `"draft": true`, and staff beats that wait for a missing system, are reported by `GameData.warnings()`, not as errors.
7. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`. In the fixture, a key that would change existing play gets the value that leaves play as it was, so existing tests pass unchanged; new tests turn the rule on through `Helpers.brief_tuning(overrides)`. The fixture runs a one-month campaign, so tests of anything later set `calendar.months_in_campaign` themselves.
8. New event types need all three: an entry in `EventLog.TYPES`, base appraisals in `data/memory/appraisal.json`, and an opener in `data/lines/generic.json`. Clerk-only parts go in `EventLog.CLERK_PARTS`. File wording goes in `generic.json`'s `file` section; `ClerkKnowledge.describe()` looks for `<type>_<where>` first when the event has a `where` fact.
9. New reactions need an entry in `Reactions.EVENTS` and a default in `default_reactions` in `data/adventurers.json`.
10. Feelings between adventurers change only through `Relations.change()` (liking, trust, respect) and are read through `Chemistry.feeling()`. There is no `chemistry_bonus`. Mentorships and rivalries are the `mentor` and `rivals` kinds in `Relations`, reached through `update_kind()` (G4).
11. Requests to rooms go through `Requests.follows()`, which reads trust in the clerk and discipline.
12. Looks are never read by a rule (SIM-1). The only exception: an item must be in the right room to be appraised or fitted (CAR-10, from L6).
13. The screen is built in code and the art painted in `ui/art/`, the same every time for the same inputs. No image files.
14. Every repeated move has a fast path (CON-6).
15. Tests are GUT tests in `tests/`, run headless. Read the totals; do not trust the exit code.
16. Design documents use no em or en dashes.

### 1.2 Shared pieces

Each is built in the phase that first needs it, and widened later. Some exist already.

#### The layout record (L3 onward; SIM-1, SIM-2)

New file `ui/layout.gd`, class `Layout`. It holds everything that is only looks:

| Key | Holds | First used |
| --- | --- | --- |
| `stamps` | Paper key to a list of `{stamp, x, y, tilt}` | L3 |
| `folders` | Section name to an ordered list of file ids | L2 (start the class then, with this one key) |
| `slips` | Quest id to `{x, y, tilt, pin, order, state}`; `state` is `live`, `lapsed` or `taken` | L4 |
| `items` | Armoury uid to `{spot, slot}` within its room | L6 |
| `labels` | Shelf id to text | L6 |
| `furnishings` | Furnishing id to `{spot}` | L7 |

- `Main` owns one `Layout` beside the simulation, with `to_dict()` and `from_dict()`. The game has no save file; when it gains one, the layout rides in it beside the snapshot (L3-1).
- **Defaults.** Anything without an entry gets a place worked out from its id (a hash, never a random draw), so the random player, tests and a first-time player all see a sensible layout without placing anything.
- **The rule.** Nothing under `sim/` may import, read or be passed a `Layout`. `tests/test_layout.gd` plays a fixed month twice, once with every layout entry shuffled, and asserts the two snapshots are equal. Each phase that adds a key adds it to the shuffle.

#### Views and moves between them (L1 onward; SCR-1 to SCR-7, VIS-2, VIS-3)

L1 builds `ui/views/view_manager.gd` and `ui/views/view.gd` (L1, section 6). From L2, `ui/views/moves.gd` builds the moves as they are needed:

| Move | Used by | Phase | How it is drawn |
| --- | --- | --- | --- |
| `cut` | Everything until a move exists | L1 | No animation |
| `tilt_down` | Desk to the shelf | L2 | Both views slide up; the desk edge passes last |
| `push_in` | Desk to the board | L4 | The hall scales up about the board until the board view matches it, then swaps |
| `swing` | Desk to the hallway | L6 | The desk view slides off sideways while the hallway slides on, back layers slower than front |
| `walk` | Hallway to a door | L6 | The hallway scales up about the door with a two-pixel bob |
| `door` | Through a door | L6 | Three painted frames of the door opening, then the room |

- Each view is painted as back, middle and front layers so a move can slide them at different speeds. Durations live in one table in `moves.gd`: none over 0.5 seconds, and desk to inside a room no more than 1.5 in all (SCR-6).
- Clicks are blocked during a move. Holding Shift, or the `views/skip_moves` setting, turns every move into a cut. Tests set the skip.
- Esc always steps toward the desk through each view's `back_to` (SCR-5).

#### Papers on the desk (L2; DSK-4, DSK-5)

- New base `ui/desk/desk_paper.gd` beside `Modal`. A desk paper lies on the desk top, in the clear middle, with the hall still in view above it. It keeps L1's head, scrolling middle and fixed foot, and is at most 1,000 wide and 400 tall.
- **Lift.** Tab, or a click on the paper's top edge, lifts it to full height (up to 680) over the hall for reading, and puts it back (L2-3). Long papers are read with the scroll bar either way.
- One paper is open at a time, except that a file can lie beside a form. Then each takes half the width.
- A dialog moves from `Modal` to `DeskPaper` in the phase that needs the hall visible behind it. Notices, summaries and the F3 overlay stay as `Modal`.

#### The counter and bubbles (L2; CTR-8)

- `HallScene` gains named places at the counter: one **talking spot** in the middle and waiting places to either side. A figure at the talking spot is drawn at the counter scale the hall already uses for returned parties.
- New `ui/bubbles.gd`: speech bubbles with a tail, to the right of whoever speaks (to the left near the right edge), at most 380 wide, wrapping, always inside the picture. The last three stay; older ones fade. The clerk's own lines rise from the desk edge in a second colour.
- Used by every conversation from L2 on, by overheard talk at table scale (L2), and by the rooms (R3 on).

#### The notepad (L2; CTR-3, CTR-5)

New `ui/desk/notepad.gd`, the clerk's side of every conversation from L2 on: topics, approaches, written choices and number keys on page one; the whole transcript on page two. Rooms use it unchanged for talk, exam moves, test moves and drill twists.

#### Hands (L4 for slips, L6 for things; CAR-8)

- New `ui/hands.gd`, owned by `Main` and drawn above every view at the bottom corners. Two hands. Each holds one slip or one thing; the crate (L6) fills both and holds many.
- What is held stays held across views. Esc with something in hand does not drop it.
- Holding is not simulation state. A held thing still counts as being wherever it was picked up until it is put down.

#### The seal (L3; STP-9)

The guild seal, picked up from the rack and pressed on a paper, is how every stamped action is done from L3 on. The clerk carries it on a cord, so every room view offers it in a corner. Every stamped room action is a seal press on a paper; every free one is a tag or button in black ink (G3).

#### Staff records (exist; widened in R7 and R8)

- `data/staff/<id>.json`, one per person: `margery_thole`, `jory_brask`, `hugh_tallis`, `hester_lune`, `thava_sorn`. Today's keys: `id`, `name`, `short_name`, `signs_as`, `people`, `age`, `post`, `room`, `start`, `proctor_skills`, `bias`, `voice`, `moves`.
- `sim/staff.gd` holds one member's live state (loyalty, morale, trust, liking, flags, `bias_off`), in `snapshot()`.
- `sim/bias.gd` holds every bias rule, by id, as code. Rules today: `low_spirits`, `late_clearing`, `no_temple_healing`, `walkout_report`, `calls_distress`, `pushes_incomplete`, `claim_on_file`, `yard_calls`, `never_call_brave`, `generous_bout`, `pushes_brave`, `nerve`, `no_excuses`, `never_calls`. `Staff.validate()` refuses a record naming a rule not in `Bias.RULES`.
- Who is where: Sister Thole in the Infirmary, Jory Brask in the yard, Hugh Tallis in the Testing Room, Hester Lune in the Magic Room, Thava Sorn away (and in the Testing Room during a visit, from R3).

#### The test-run engine (exists; reused by R4, R6 and R7)

`sim/test_run.gd`. One run is one exam, attribute test, drill or reading.

- **Fields:** `id`, `kind`, `def_id`, `room`, `day_booked`, `candidates`, `proctor` (a staff id or `"clerk"`), `clerk_may_play`, `ordered_by` (`"clerk"` or `"self"`), `paid_by` (`"desk"` or the adventurer's id), `round`, `step`, `extra_rounds`, `log`, `state` (booked, running, done, called), `result`, `report`.
- **Moves:** `push`, `hold`, `change_tack`, `ask`, `twist`, `call`. A kind's data says which it allows. The proctor's advice each round comes from their bias rules.
- **The action:** `test_move(run_id, move, arg)`, free and recorded. A clerk may play a run only if `clerk_may_play`; anyone may `call` a run held in the guild (DNG-3).
- **The candidate's say:** after a `push` or before a `call`, the candidate may object or ask to stop, by courage and ambition.
- **Unplayed runs:** a run not finished by the end of the day is played out by its proctor in `end_day()`; when the clerk was proctor, Hugh Tallis plays it out and signs it.
- **Who pays:** `paid_by` pays the run's cost, and for treating any harm it does.
- **Busy:** a booked candidate cannot be dispatched until next morning for a half-day, day or overnight run, or for the listed days for longer ones.
- **Generator:** each run's own, seeded from `"%d|run:%d" % [rng_seed, run_id]`.

#### Reports (exist)

- `data/reports/<kind>.json`: templates in each proctor's voice, with blanks such as `{name}`, `{band}`, `{reason}` and `{observation}`, ending in the proctor's signature line.
- Reports arrive as a notice the next morning and are kept in the file under Reports, newest first.
- Any reading pulled by bias, format, a condition or nerves carries its reason (CON-1, RPT-3). A test fails if any biased reading is written without one.

#### Requests to rooms (exist; widened in R3)

- Every stamped order that sends someone somewhere goes through `Requests.follows(adventurer, room, purpose, ...)`: a base chance, moved by trust in the clerk and by discipline, on a generator keyed by person, room, purpose and day, so asking twice a day gets the same answer. R3 adds their regard for the room's staff (WAT-5).
- A refusal costs the slot already spent and nothing else. It is filed, and says why in their own voice.

#### The adventurer's own coin, and the inquiry record (exist)

- `Adventurer.coin` is hidden and pays for whatever they choose for themselves: an exam they ask for, a treatment for an injury the guild did not cause, an instructor they hire.
- `Simulation.inquiry_record` collects `overrule`, `above_file`, `exam_far_above` and `certified_death` entries for inquiries to read later. R4 adds `warning_ignored`. No view reads it yet.

### 1.3 Decisions for every phase

Each is a default. David can change any of them.

1. **G1. The layout phases come before rooms phases R3 to R8,** so each room's screen is built once. Your room comes last.
2. **G2. Staff are named in an event's facts, not as its people,** until staff join the social simulation.
3. **G3. Every stamped action is a press of the seal on a paper** from L3 on, in rooms too. Before L6, papers for the Infirmary and exams lie inside their dialogs and are sealed there.
4. **G4. Feelings move through `Relations`,** since `chemistry_bonus` is gone: sparring, drills and charters included.
5. **G5. In two-track mode, each simulation half lands switched off** behind a tuning flag, until its screen half switches it on.
6. **G6. The code wins** wherever it and this plan differ. Say so in the pull request.

---

## Part 2. The phases

---

## L1. The window, scrolling and the desk

**Covers:** WIN-1 to WIN-6, SCL-1 to SCL-8, SCR-1, SCR-3, DSK-1 to DSK-6, MNU-1, MNU-2, MNU-4, SIM-7. **Simulation:** none.

### L1.1 What it delivers

- The window always opens fully on the screen, can be resized and put full screen, and remembers its size.
- Every paper, book and list has a scroll bar when it holds more than fits, and no text is ever cut off.
- The top bar and the three panels on the desk are gone. In their place are objects on the desk top: a calendar (which also shows the visiting examiner's days), the candles, a cash box, a coin pouch, a tally slate, the morning tray, the Infirmary's bed board, a slip for each exam open today, the tracking book, the day book and the stock ledger.
- The front-desk cards are gone. Clicking a person in the hall or at the counter brings up option tags beside them.
- The screen is built around a view manager with one view, the desk.

The rules do not change at all. It is the same game on a new base screen.

It leaves these stand-ins, which later phases remove: papers open as dialogs over the screen (L2), Talk opens the file's chat (L2), red buttons (L3), the board on the partition (L4), the ticking dispatch form (L5), the stock ledger as the only way into the stores (L6), the bed board and exam slips (R3), and the candle snuffer as the only way to end the day (L7).

### L1.2 Rules for this phase

1. **No changes under `sim/`.** If you find you need one, stop and ask David.
2. Buttons that stamp stay in red ink and free ones in black.
3. **Node names that tests find stay the same** where the thing still exists in a new form (L1-14). Sections L1.6 and L1.7 give the names.
4. Read first: in `ui/`, `main.gd`, `modal.gd`, `ui_kit.gd`, `hall_scene.gd`, `top_bar.gd`, `intake_panel.gd`, `infirmary_dialog.gd` and `exam_dialog.gd`; in `tests/`, `test_ui.gd`, `test_ui_exams.gd`, `test_ui_infirmary.gd` and `test_hall.gd`.

### L1.3 The window (WIN-1 to WIN-6)

**Project settings.** `project.godot` already has the 1280 by 720 viewport, `stretch/mode = "canvas_items"` and `stretch/aspect = "keep"`. Keep them. The picture is always laid out at 1280 by 720 and scaled to the window, with bars when the window is another shape (WIN-2). Set the window resizable.

**Choosing the size on start.** New file `ui/window_fit.gd`, with one pure function so it can be tested:

```gdscript
## The window size to open at: the largest of SIZES that fits inside `usable`
## once `frame` (title bar and borders) is taken off. If none fits, the largest
## 16:9 size that does, down to nothing smaller than 480 by 270.
static func choose(usable: Vector2i, frame: Vector2i) -> Vector2i

const SIZES := [Vector2i(3840, 2160), Vector2i(2560, 1440), Vector2i(1920, 1080), Vector2i(1280, 720)]
```

On start, when not headless and no size is saved:

- `usable` is `DisplayServer.screen_get_usable_rect()` for the window's screen, which already leaves out the taskbar.
- `frame` is the difference between the window's size with decorations and its client size. If the platform reports nothing, allow 16 wide and 48 high.
- Set the window to `choose(usable, frame)` and centre it in the usable rect.

Work in the pixels `DisplayServer` reports, so display scaling at 125% or 150% needs no special case. Check by hand on a scaled screen if one is to hand, and say in the pull request whether you could. This fixes today's common failure: on a 1366 by 768 laptop the usable height is under 720 once the taskbar and title bar are counted, so the bottom of the desk is off the screen.

**Resizing, full screen and remembering (WIN-4).**

- Minimum size 960 by 540 (`DisplayServer.window_set_min_size`).
- F11 switches between windowed and full screen. Handle it in `Main._input()` beside F3.
- New file `ui/settings.gd`: a small wrapper over `ConfigFile` at `user://settings.cfg`. Keys in this phase: `window/size`, `window/position`, `window/fullscreen`, and `views/skip_moves` (nothing to skip yet). Save when the window is resized, moved or switched, and on quit.
- On start, a saved size is used only if it still fits the usable rect of a connected screen. Otherwise fall back to `choose()`.
- Tests and tools must not touch the real settings file. `Main` gains `use_settings: bool = true`; tests and `tools/` set it false.

**Nothing off the picture (WIN-5, WIN-6).** Every control is inside the 1280 by 720 picture, and nothing clickable sits within 16 pixels of its edge. The fit test checks both.

### L1.4 Scrolling (SCL-1 to SCL-8)

**The paper frame.** Today `ui/modal.gd` lets its panel grow as tall as its content, so a long file or debrief runs off the screen, and `add_heading()` and `add_buttons()` both add to `body`, so the heading and buttons scroll away with everything else. Change `Modal` so every dialog has:

- a fixed **head** at the top, where `add_heading()` puts its heading and rule;
- a **scrolling middle**: `body`, inside a vertical `UiKit.paper_scroll()`, as tall as its content but capped so the whole sheet is at most 680 pixels tall (L1-10);
- a fixed **foot** below it, outside the scroll, where `add_buttons()` puts its row, with any error line or totals (SCL-5).

Most dialogs then need no change. Treat the rest this way, and never put one scroll inside another (L1-15):

| Dialog | Today | In L1 |
| --- | --- | --- |
| `armoury_dialog.gd` | A list in its own scroll, fixed at 380 high | The list moves into `body`; its own scroll goes |
| `infirmary_dialog.gd` | Thole's line, then beds and those kept back in a scroll called `Room`, fixed at 360 | Thole's line goes in the head; the beds and the held list move into `body`; `Room` goes |
| `exam_dialog.gd` | Two columns: the round log in its own scroll (`RoundLog`, 380), the candidate on the right; a row of moves built by hand | The left column is the round log's scroll, filling the middle's height, still following the newest round. The right column scrolls separately. The moves and Close go in the foot |
| `debrief_dialog.gd` | Two columns: the conversation and the sheet, the sheet in its own scroll (300) | Each column scrolls separately, filling the middle's height. One shared foot |
| `trade_dialog.gd` | Two columns: the conversation and the bill, the bill's lists in a plain `ScrollContainer` (260) | As the debrief. The totals and Sign go in the foot |
| `file_dialog.gd` | Two columns: the file and the chat (`ConversationView`) | As the debrief. The order buttons in the file (assess, sign fit, sit with, exams, nominate, petition, argue) stay where they are and scroll with the file (L1-16) |
| `interview_dialog.gd`, `sign_up_dialog.gd` | Two columns, built without `add_heading()` or `add_buttons()` | As the debrief. Post or Sign, and Close, go in the foot |
| `notice_dialog.gd` | Thirteen kinds of notice, each with its own heading | Each heading goes in the head; the rest scrolls |
| `dispatch_dialog.gd`, `search_dialog.gd`, `overheard_dialog.gd` | One column | No change beyond `Modal` |

For two-column dialogs, `Modal` gains a helper that makes a row of scrolling columns filling the middle. A `ConversationView` inside a column keeps its own transcript scroll only if the column itself does not scroll; choose one per column.

**The bar (SCL-3, SCL-6).**

- Add `UiKit.paper_scroll()`: a `ScrollContainer` with horizontal scrolling off and a bar in the paper's style, a narrow ink track and a darker thumb at least 10 pixels wide.
- Replace every `ScrollContainer.new()` and `UiKit.scroll_list()` in `ui/` with it, and fold `scroll_list()` into it. Today they are in `board_panel.gd`, `conversation_view.gd` (two), `day_log_panel.gd`, `debug_overlay.gd`, `tracking_panel.gd`, `trade_dialog.gd` and the dialogs in the table.
- The bar shows when the content is taller than its frame, and is hidden otherwise.
- It answers to the mouse wheel, dragging the thumb, clicking the track, Page Up and Page Down while the pointer is over the paper, and the up and down arrows when no text box has the focus.
- A small ink mark shows at the top or bottom edge when there is more in that direction.
- A list keeps its scroll place when the paper is redrawn while open: save and restore `scroll_vertical` around every rebuild.

**No cut-off text (SCL-4).** No `Label`, `Button` or `RichTextLabel` in `ui/` may clip or shorten its text; labels that can be long wrap. The one `clip_text` today is the top bar's message, which goes with the top bar. `HallScene`'s `clip_contents` clips the painted scene, not text, and stays.

**The fit test (SCL-8).** New `tests/test_ui_fit.gd`. For each paper it builds a simulation in the worst case the data allows, opens the paper through the screen, waits for layout, and walks every visible control under it, checking that:

- the control is inside the 1280 by 720 picture, or inside a scrolling area whose own frame is;
- nothing clickable is within 16 pixels of the picture's edge;
- no label has clipping or overrun set, and no label's text is wider than its box;
- everything in the head and foot is on screen without scrolling.

Worst cases, with helpers in `tests/helpers.gd`:

| Paper | Worst case |
| --- | --- |
| Adventurer file | 40 past quests; the longest description in the cast; notes of 2,000 characters; full kit; a request waiting; the most conditions the data allows; a certification history and an unexamined rank; every order button showing |
| File chat and every other conversation | A transcript of 60 lines and the most topics any one person can have |
| Posting form and sign-up form | The longest client and applicant answers in `data/`, every question asked |
| Dispatch form | 20 adventurers in town and all 37 items in the armoury |
| Debrief | A party of four, every question asked, six pieces of loot, the haggle bar open |
| Bill of sale | The trader with the most stock, all 37 items to sell, the haggle bar open |
| Stock ledger | All 37 items, some lent and some lost |
| Infirmary | Every bed full, each patient with the most conditions the data allows, a visitor at each bed, everyone else kept back, every treatment offered |
| Exam | The D exam with both parts, every round played, both extra rounds pushed, the longest proctor lines in the data |
| Tracking book | 10 parties away, each with news and a search out |
| Day book | 60 lines |
| Search order | 20 adventurers in town |
| Overheard note | The longest exchange in `data/lines/exchanges.json` |
| Notices | The campaign summary, the examiner's seat list with every seat taken, a death in town, and the longest story scene in `data/dialog/` |
| Option tags | The person with the most options, at each edge of the picture |
| F3 overlay | Open over the worst-case file |

The layout is the same at every window size, because the picture is always 1280 by 720 and scaled. So for SCL-8's second size the test asserts the three `project.godot` settings instead of resizing (L1-6).

### L1.5 The view manager and the desk view (SCR-1, SCR-3, SIM-7)

**Files.**

```
ui/views/view_manager.gd   Holds the views, shows one, moves between them
ui/views/view.gd           Base class for a view
ui/views/desk_view.gd      The base screen: the hall above, the desk top below
ui/desk/desk_object.gd     One thing on the desk: its picture, readout, hover text, click
ui/desk/tracking_book.gd   The tracking book as a paper (a Modal)
ui/desk/day_book.gd        The day book as a paper (a Modal)
ui/option_tags.gd          The tags beside a clicked person
ui/art/desk_art.gd         The desk objects, painted in code
ui/window_fit.gd, ui/settings.gd
```

Delete `ui/top_bar.gd` and `ui/intake_panel.gd`. `ui/tracking_panel.gd` and `ui/day_log_panel.gd` become the insides of the two papers.

**The manager.**

- `ViewManager` is a `Control` filling the picture. `Main` owns it, owns the dialogs and the F3 overlay above it, and keeps every `_on_*` handler it has now.
- API: `register(id, view)`, `go(id, how := "cut")`, `back()`, `current() -> String`, and `show_view(view: Dictionary)`, which passes the simulation's view to the view on screen.
- `View` has `show_view(view)`, `entered()`, `left()` and a `back_to: String`.
- `go()` takes a move name. Only "cut" is built in L1; the others fall back to it. Shape the code so a move is a function that takes the old view, the new view and a duration and returns when done, with clicks blocked meanwhile (SCR-6).
- Esc calls `back()`, which does nothing with one view. Do not bind the arrow keys yet.

**The desk view.**

- The top of the picture is the hall, as now: `HallScene`, `HallScene.HEIGHT` tall, with `BoardPanel` in its slot on the partition.
- With the top bar gone, the ceiling beam it sat on is plain art.
- Below the hall is the desk top, painted by `HallArt.desk()` as now, with the objects on it and a clear space in the middle for later phases' papers.

Where things go (positions are yours to tune; nothing may overlap):

| Place | Objects |
| --- | --- |
| Back edge, left to right | Calendar, the row of candles, tally slate, cash box, coin pouch |
| Left | The morning tray; in front of it, the bed board and any exam slips |
| Middle | Clear |
| Right | Tracking book, day book, stock ledger |
| Front edge | The message slip |

### L1.6 The desk objects (DSK-2, DSK-3)

Each is a `DeskObject`: a painted picture, an optional readout in ink, hover text and a click. Every readout is visible without clicking, so nothing the top bar and panels showed at a glance is lost.

| Object | Reads from `view()` | Readout always showing | Click | Node name |
| --- | --- | --- | --- | --- |
| Calendar | `month`, `day_of_month`, `days_in_month`, `week_of_month`, `examiner` | "Month 2, Day 9 of 28" and "Week 2". While a visit is announced, its days ringed in red, with "Examiner, days 12 to 16", or "Examiner, month 3, days 2 to 6" for a visit in another month (L1-12) | Nothing | `Calendar` |
| Candles | `slots_left`, `slots_per_day` | One candle per slot, lit while left, burnt down once used | The last object in the row is a snuffer: **End Day** (free, black label on hover). Hidden once `campaign_over` | `EndDay` |
| Tally slate | `completed_this_week`, `quota` | Chalk tally marks and "2 of 3" | Nothing | `Quota` |
| Cash box | `desk_budget` | "Desk 240 c" on a brass plate | Nothing yet (L1-4) | `DeskBudget` |
| Coin pouch | `purse` | "Purse 35 c" on its tag | Nothing yet | `Purse` |
| Morning tray | Notices waiting; the campaign summary once `campaign_over` | The number of papers, as a stack | Opens the next notice; once the campaign is over, the campaign summary | `MorningTray`; the summary is `MonthSummary` |
| Bed board | `infirmary` (`beds`, `bed_count`, `held`) | A slate with one peg per bed, pushed in when a bed is taken, and a chalk tick for each person kept back (L1-11) | Opens `InfirmaryDialog` | `Infirmary` |
| Exam slips | `open_runs` | One slip propped up for each exam open today, naming the candidate and the exam. Hidden once `campaign_over` (L1-13) | Opens `ExamDialog` for that run, through the handler the top bar's Exam button uses now | `OpenExam_<run id>` |
| Tracking book | `tracking` | A ribbon with the count of parties away; red when any is overdue or missing | Opens the tracking book | `TrackingBook` |
| Day book | `log` | The last line written, in small ink | Opens the day book | `DayBook` |
| Stock ledger | `armoury` | The count of things in store | Opens `ArmouryDialog`, titled "Stock ledger" | `Armoury` |
| Message slip | What `top_bar.show_message()` showed | The message on a strip of paper; nothing when there is none | Dismisses it | `Message` |

Details:

- **Hover text** carries what the top bar's tooltips said and names each object: what the desk budget and purse are for; "Time slots left today. Each stamp uses one."; the examiner's full dates and when nominations close; who is in each bed.
- **Notices** still open by themselves when something happens (L1-8). The tray holds those closed unread, and the last week and month summaries.
- **The tracking book and day book** are new `Modal` subclasses whose bodies are the old panels' rows. Mark missing, Mark dead and Send after them stay as buttons in the book's rows, red where they stamp, keeping their node names (`Missing_<id>`, `Dead_<id>`, `Search_<id>`). `Main._on_mark_missing` and its fellows stamp the row inside the open book.
- **The stamp on a slot.** `_stamp_then()` updated the top bar first so the slot was seen to go. It now updates the candles, and the candle that burns down gives a short puff of smoke.
- **Messages.** `_report()` sends refusals to the message slip in place of `top_bar.show_message()`. When the campaign is over, the slip says so.
- **Art** goes in `ui/art/desk_art.gd`, in the palette and style of `ui_art.gd`, which already has a tray, a ledger, a notepad and a candle to reuse. Each object reads clearly at three screen pixels to the art pixel.

### L1.7 Option tags (MNU-1, MNU-2, MNU-4)

**How they work.**

- Clicking a person in the hall or at the counter opens tags beside them: small paper labels, one per option, numbered. Number keys pick one; Esc or a click elsewhere closes them.
- Tags open to the person's right, or to their left near the right edge, always wholly inside the picture.
- `HallScene` replaces its five request signals (`file_requested`, `client_requested`, `trader_requested`, `applicant_requested`, and the bubble's `debrief_requested`) with one, `person_clicked(kind, id, at)`. `overheard_requested` stays (L1-17).
- `Main` asks a new pure function for the options and shows `OptionTags`:

```gdscript
## The options for a clicked person, from the public view only.
static func options_for(kind: String, id: String, view: Dictionary) -> Array[Dictionary]
# each: {"id": "file", "label": "File", "stamps": false, "enabled": true, "why": "", "node": "OpenFile_a"}
```

**The options.** Each is wired to the handler `Main` already has. A tag that replaces a card button keeps that button's node name (L1-14).

| Who | Tags | Handler today | Node names |
| --- | --- | --- | --- |
| An adventurer in the hall | **Talk**, **File** | Both open the file: Talk with the chat started (`_on_talk`), File without (L1-2) | `Talk_<id>`, `OpenFile_<id>` |
| Someone asking for work, or to go out with someone, or not to | **Answer**, **File** | `_on_answer_request` | `AnswerRequest_<id>`, `OpenFile_<id>` |
| Someone come to say goodbye | **Hear them out**, **File** | `_on_answer_request` | `AnswerRequest_<id>`, `OpenFile_<id>` |
| Someone wanting a word (a story beat) | **Hear them out**, **File** | `_on_answer_request` | `HearStory_<id>`, `OpenFile_<id>` |
| A returned party's bubble | **Debrief** (red) | `_on_debrief` | `Debrief_<party id>`, as now (L1-5) |
| A client | **See client** (or **Carry on** once seen), **Turn away** | `_on_see_client`, `_on_reject` | `SeeClient_<quest id>`, `Reject_<quest id>` |
| An applicant | **See applicant** (or **Carry on**), **Turn away** | `_on_see_applicant`, `_on_turn_away_applicant` | `SeeApplicant_<id>`, `TurnAway_<id>` |
| A tradesperson | **Trade**, **Send away** | `_on_trade`, `_on_send_trader_away` | `Trade_<id>`, `SendAway_<id>` |

- A tag that stamps is in red ink, greyed with its reason as hover text when no slot is left.
- Every tag is greyed once `campaign_over`.
- The hall's figures keep their node names (`File_<id>`, `Client_<quest id>`, `Applicant_<id>`, `Trader_<id>`); clicking one now opens its tags.

**What the cards showed** must still be on show: in the person's hover text, and as a small word under their name tag at the counter where the card showed a word.

| Who | Word under the name tag | Hover text |
| --- | --- | --- |
| Someone asking | "Wants work", "Would like to go out with Ivo", "Would rather not go out with Ivo" or "Has come to say goodbye" | The same |
| Someone wanting a word | "Would like a word" | The same |
| A client | Their mood once seen (Patient, Restless), in its colour | Who they are, and the job's title once seen |
| An applicant | Their mood once seen | "Wants to sign up" |
| A tradesperson | Their greeting's warmth (Warm, Friendly, Cool, Wary), in its colour | Their trade, their greeting line, and what they buy |

The speech mark over someone with something on their mind stays until L2.

**Everyone waiting can be reached (L1-18).** The cards listed everyone waiting, however crowded the counter. Today `HallScene` squeezes parties, clients, applicants and traders along the counter, but everyone asking for work or a word is placed at `queue_left - 100 * (i + 1)`, clamped to the counter's left end, so several stack on one spot. Place them alongside the rest, squeezed the same way, so no two waiting figures share a spot.

### L1.8 What goes and what stays

| Today | After L1 |
| --- | --- |
| `ui/top_bar.gd` | Deleted. Its readouts and buttons are desk objects |
| `ui/intake_panel.gd` | Deleted. Its cards are option tags |
| `ui/tracking_panel.gd`, `ui/day_log_panel.gd` | Their rows live inside two papers opened from the desk |
| `ui/board_panel.gd` | Unchanged, apart from `UiKit.paper_scroll()` |
| `ui/hall_scene.gd` | Emits `person_clicked` in place of its five request signals, and places everyone waiting without stacking. Overheard marks unchanged |
| `ui/modal.gd` and every dialog | The head, scrolling middle and fixed foot |
| `ui/main.gd` | Builds the manager, the desk view and the dialogs. Handlers unchanged |
| `ui/armoury_dialog.gd` | Unchanged in content; opened from the stock ledger, titled "Stock ledger" |
| `ui/infirmary_dialog.gd`, `ui/exam_dialog.gd` | Unchanged in content; opened from the bed board and exam slips (and the file and sign-up form, as now) |
| `ui/overheard_dialog.gd`, `ui/file_dialog.gd` | Unchanged in content |

### L1.9 Tests and tools

- **Every simulation test passes unchanged.** That is the proof no rule moved.
- `tests/test_window_fit.gd`: `choose()` for usable sizes 3840 by 2100, 2560 by 1400, 1920 by 1040, 1366 by 728, 1280 by 680 and 1024 by 728, with and without a frame. The result always fits and is always 16:9.
- `tests/test_settings.gd`: saving and loading to a temporary path; a saved size too big for the screen is ignored.
- `tests/test_ui_fit.gd`: L1.4.
- `tests/test_views.gd`: registering, `go`, `back`, `current`; clicks blocked during a move; an unknown move falls back to a cut.
- `tests/test_desk.gd`: each readout matches the view after a refresh; the candles follow the slots and the snuffer ends the day; the tray counts notices; the ribbon goes red for an overdue party; the calendar shows the examiner's days only while a visit is announced; the bed board's pegs follow the beds; an exam slip appears for an open run, opens it, and goes when it ends; the message slip shows a refusal and clears; no object shows text not derived from `view()`.
- `tests/test_option_tags.gd`: `options_for` for each row of the table; number keys; tags inside the picture for someone at each edge; a stamping tag greyed with no slots; every tag greyed once the campaign is over; the most crowded counter the data allows, clicking each waiting person and checking each opens their own tags.
- **Rewrite** `test_ui.gd`, `test_ui_counter.gd`, `test_ui_talk.gd`, `test_ui_exams.gd`, `test_ui_infirmary.gd` and `test_hall.gd` wherever they press a top-bar button or a card, expect a click on a person to act at once, or read the top bar's message. Every case they cover must still be covered, the month played through the screen above all. Because tags and desk objects keep the old node names, most rewrites are one added step: click the person, then press the tag by the card button's old name.
- `tools/screenshot.gd`: sets `use_settings = false`; saves `desk.png` in place of `main.png`; with `--dialogs` also the tracking book, the day book, the stock ledger, the Infirmary, an exam in progress, and a person with tags open.
- A random six-month campaign gives the same report as before for the same seed, Infirmary and exam figures included.

### L1.10 Done when

- Every test passes headless: those on the base, rewritten where L1.9 says with none dropped, and the new ones.
- On a 1366 by 768 screen, or with the window at its smallest: the whole desk is visible; a long file, a full dispatch form, a full Infirmary, a long exam and the campaign summary each read to the end with the scroll bar, with their buttons always in reach.
- Played for a week with no top bar, cards or panels, and nothing missing that could be seen or done before: clients seen and quests posted, parties sent and debriefed, a tradesperson dealt with, someone asking to go out with a friend answered, someone assessed and treated from the bed board, The Mark run from an exam slip, an overdue party marked missing, each day ended from the desk.

### L1.11 Decisions

1. **L1-1. Papers still open as dialogs over the screen,** dimming it. Papers on the desk come with L2.
2. **L1-2. Talk and File both open the file** until L2: Talk with the chat started, File without.
3. **L1-3. The calendar stands on the desk,** not on the wall as DSK-2 says; the wall has no room for readable text at this pixel size.
4. **L1-4. The cash box and coin pouch only show their figures.**
5. **L1-5. A returned party is debriefed from its bubble,** which shows one Debrief tag.
6. **L1-6. The fit test checks the layout once, at 1280 by 720,** and checks the stretch settings in place of a second size.
7. **L1-7. If no listed size fits the screen,** the window opens at the largest 16:9 size that does, scaled down; soft text is accepted for the whole game being visible.
8. **L1-8. Notices still open by themselves.** The tray keeps those closed unread and the last summaries.
9. **L1-9. Ending the day is the candle snuffer** until L7.
10. **L1-10. A sheet is at most 680 pixels tall.**
11. **L1-11. The Infirmary is opened from a bed board on the desk** until R3 puts it behind its door.
12. **L1-12. The examiner's visit is shown on the calendar,** ringed in red, while announced.
13. **L1-13. An exam open today is a slip propped on the desk,** one per run, until R3.
14. **L1-14. Desk objects and tags keep the node names of the buttons they replace.**
15. **L1-15. No scroll inside a scroll.**
16. **L1-16. The file's room orders stay in the file** until L3 makes the stamped ones papers and R3 moves them to the rooms.
17. **L1-17. The overheard marks over the tables stay as they are** until L2.
18. **L1-18. No two people waiting at the counter share a spot.**

### L1.12 Pull requests

1. The window: `window_fit.gd`, `settings.gd`, F11, and their tests.
2. Scrolling: the new `Modal` shape, the column helper, `UiKit.paper_scroll()`, wrapped text, and `test_ui_fit.gd` with its helpers.
3. The view manager and the desk view: the desk objects and art, the bed board and exam slips, the two books as papers, the top bar and panels removed, tests rewritten.
4. Option tags: `person_clicked`, `options_for`, the counter spacing, the front desk removed, tests rewritten.
5. The README and the screenshot tool.

---

## L2. The counter and the shelf

**Covers:** CTR-1 to CTR-14, FIL-1 to FIL-9, DSK-4. **Simulation:** one view function, and closed files kept. **Builds:** desk papers, the counter and bubbles, the notepad, `tilt_down`, the start of `Layout` (Part 1.2).

### L2.1 What it delivers

- Talk has the adventurer walk to the counter. They speak in bubbles; the clerk picks topics on a notepad on the desk.
- Clients, applicants, returned parties and tradespeople are dealt with the same way, with their form, sheet or bill lying on the desk.
- Overheard talk plays in bubbles over the table.
- File tilts the view down to a shelf under the desk, pulls the folder, and lays it open on the desk. The down arrow browses every file the clerk holds, including those of people away, dead or gone.

### L2.2 Talking at the counter

- **Walking over.** Choosing Talk calls `sim.talk()` as now, then walks the figure from where they are to the talking spot with `HallPerson.walk_to`. The first bubble waits for them to arrive, unless moves are skipped.
- **The notepad.** Split `ConversationView` into two parts; do not write the logic twice. Page one of the notepad holds what its lower half holds today: topics under their headings, "Others...", the Warm, Businesslike and Pressing tabs, numbered written choices, and keys 1 to 9. Page two is the whole transcript, scrolling.
- **Bubbles** show each new line. Asides and markers arrive in the line's text as now (CTR-7).
- **Recall.** Clicking a bubble or a transcript line calls the existing recall, shown as a small paper beside the notepad.
- **Ending.** "That is all" on the notepad, Esc, or their patience running out sends them back to where they were (CTR-9). Their parting line is the last bubble.
- **Coming up on their own.** Someone whose view row says they want a word walks to a waiting place at the counter in the morning (CTR-10). The speech mark over their head goes.
- **The file beside the talk.** With someone at the counter, the File tag lays their folder on the desk without ending the talk (CTR-6). Remove the chat from `ui/file_dialog.gd`; the notes box stays, and typing in it never triggers number-key choices.
- **What moves to the notepad unchanged.** Everything the file's chat offers today: promises, mediation, talking about people, and a farewell's one chance to talk someone round. A farewell is answered at the counter like any request.
- **Built so rooms can use it.** The notepad and bubbles are used unchanged by R3 for talk in a room (CTR-12) and for calling people in from rooms (CTR-11).

### L2.3 The other counter dealings (CTR-14)

Move each to the counter, one at a time, keeping every handler in `Main`:

| Dealing | At the talking spot | On the desk |
| --- | --- | --- |
| Seeing a client | The client | The posting form as a `DeskPaper` |
| Seeing an applicant | The applicant | The sign-up form, with The Mark offered on it as now |
| Answering a request or a story beat | The adventurer | Their file, if asked for |
| A debrief | The party, side by side; the bubble's tail points at the speaker | The debrief sheet, with the loot list and haggle bar on it |
| A trade | The tradesperson | The bill of sale, with the haggle bar |

- **Debrief questions** are topics on the notepad. Each answer comes in a bubble from the member who speaks. `ask`, `pick_loot`, `haggle_strike`, `set_bill` and `end_debrief` are unchanged.
- The mood words (Patient, Restless; Easy, Prickly) show under the person's name tag.

### L2.4 Overheard talk in bubbles (CTR-13; L2-2)

Conversation stage 2 built overheard talk as a "..." mark over a table and a note. Now:

- Clicking the mark plays the exchange in `ui/bubbles.gd` at table scale, one line at a time, over the two speakers.
- Clicking a bubble recalls, as at the counter.
- `ui/overheard_dialog.gd` is deleted. `overhear(day, index)` is unchanged.
- Seating by friendship is already built: hall life seats people at tables, and the hall draws them there.

### L2.5 The shelf

- **View function.** New `Simulation.files_view() -> Array[Dictionary]`: one row per file the clerk holds, `{id, name, section, class_on_file, rank_on_file, examined}`, where `section` is `roster`, `away` or `closed`. It holds only what the file itself shows.
- **Closed files (L2-1).** Check what happens today to someone marked dead or who leaves. If their `Adventurer` is dropped, keep it in a new `closed` list so `adventurer_view()` still works for them, and include that list in `snapshot()`. This changes no outcome.
- **The view.** New `ui/views/shelf_view.gd`, reached by `tilt_down`: three shelves labelled On the roster, Away and Closed, with folder spines and names, painted by new `ui/art/shelf_art.gd`. More folders than a shelf shows scroll sideways with a bar (SCL-7).
- **Pulling a file.** Choosing File on a person tilts down, slides their folder out, and tilts back with it open on the desk. With moves skipped it simply opens. The down arrow at the desk goes to the shelf with nothing chosen; clicking a spine pulls that file.
- **Putting it away.** Closing a folder returns it by itself (FIL-5).
- **Order.** Folders can be dragged within a shelf; the order is kept in `Layout.folders`.
- **New and closed.** A sign-up shows the new folder sliding onto the roster shelf. Marking dead shows it moving to Closed, and a return from the dead shows it moving back (FIL-6, FIL-7). These play once, after the stamp, and are skipped with moves.
- **The drawer.** A drawer on the shelf view is drawn now and opens in L3.

### L2.6 The file as a desk paper

The file becomes a `DeskPaper`. It shows everything the file dialog shows today: the likeness, class and rank on file with "unexamined" where no exam has certified it, conditions, Sister Thole's clearance and reports, past quests and exams, the certification history, notes, and the order buttons. **Sitting with someone** stays in the Infirmary dialog until R3 moves it to the bedside.

### L2.7 Tests

- `tests/test_counter.gd`: Talk walks them over and back; bubbles stay in the picture at every counter place; three stay and older ones go; the tail follows the speaker in a debrief; patience running out sends them back.
- `tests/test_notepad.gd`: topics, tabs and number keys behave as the old chat did; the transcript page holds every line; recall opens from a bubble; promises and a farewell work from the pad.
- `tests/test_overheard_bubbles.gd`: the exchange plays over the right two people; recall works; replay reads the same exchange.
- `tests/test_shelf.gd`: every file on the right shelf; a closed file opens; File on a person and the down arrow both reach it; order survives a refresh.
- `tests/test_files.gd`: `files_view()` holds nothing hidden.
- Rewrite `test_ui_talk.gd` and the interview, sign-up, debrief and trade parts of `test_ui.gd` and `test_ui_counter.gd` for the counter. Add the notepad, each desk paper and the shelf to the fit test.

### L2.8 Done when

Click Hal, choose Talk: he walks over and answers in bubbles while you pick topics on the pad. Choose File and his folder lies open beside the pad; you write a note; he runs out of patience and goes back. Press the down arrow and pull the file of someone who is away. Click a "..." over a table and hear the exchange in bubbles.

### L2.9 Decisions

1. **L2-1. Closed files are kept,** in a `closed` list if the simulation drops the dead and departed today, so their files can still be opened.
2. **L2-2. Overheard talk is bubbles at table scale,** and its note is deleted.
3. **L2-3. An open paper lies on the desk at up to 400 tall and lifts to full height on Tab.**

### L2.10 Pull requests

1. Desk papers, the counter places and bubbles.
2. The notepad and adventurer talk, overheard bubbles.
3. Client, applicant, debrief and trade at the counter.
4. `files_view`, closed files and the shelf.

---

## L3. Stamping by hand

**Covers:** STP-1 to STP-10, SIM-1, SIM-2. **Simulation:** none. **Builds:** the layout record's `stamps`, the seal (Part 1.2).

### L3.1 What it delivers

Every red button is gone. Stamps are picked up from a rack and pressed on paper, and the mark stays where it was pressed.

### L3.2 How

- **The rack.** New desk object `ui/desk/stamp_rack.gd`: the guild seal and the seven rank stamps, F to S. The drawer on the shelf view holds Missing and Deceased (STP-6); fetching one is the confirmation, so there is no "are you sure" box.
- **Holding a stamp.** New `ui/stamp_hand.gd`: clicking a stamp picks it up and it follows the pointer; a right click or Esc puts it back. It is separate from `ui/hands.gd`, so a slip can be held at the same time.
- **Papers that take a stamp.** A paper declares `takes: Array[String]` and `stamped(stamp, at)`. A press anywhere on such a paper counts, and the paper shows a faint box where the stamp is expected (STP-3). A paper with two seal actions has two boxes, and a press counts for the box it lands in (L3-4). A press on a paper that does not take that stamp does nothing and makes a dull sound.
- **What each press does.** The same `Main` handlers and simulation calls as the buttons they replace:

| Paper | Stamp | Calls |
| --- | --- | --- |
| Posting form | A rank stamp | `set_form(quest, "rank", ...)`, free |
| Posting form | The seal | `post_quest` |
| Sign-up form | A rank stamp | `set_sign_up(..., "rank", ...)`, free |
| Sign-up form | The seal, in the Mark box | `order_exam` for The Mark, as today's button |
| Sign-up form | The seal, in the Sign box | `sign_up` |
| Adventurer file | A rank stamp | `set_file`, free, as the drop-down does now (the drop-down goes). It is refused once the rank has been examined, as now |
| Dispatch form | The seal | `dispatch` |
| Blank debrief sheet | The seal | `debrief`. The slot is spent when the debrief opens, so the seal opens it (L3-2) |
| Bill of sale | The seal | `trade` |
| Search order | The seal | `send_search` |
| A tracking book row | Missing, then Deceased | `mark_missing`, `mark_dead` |
| Assessment order | The seal | `assess` |
| Treatment order, naming the treatment and who pays | The seal | `treat` |
| Fitness slip. Over Sister Thole's advice it carries her note, "Against advice" | The seal | `sign_fit` |
| Exam order | The seal | `order_exam` |
| Nomination form for the visiting examiner | The seal | `nominate` |
| S petition | The seal | `petition` |

- **Where the rooms' papers lie (L3-3).** Until R3, the assessment order, treatment order and fitness slip lie inside the Infirmary dialog, the exam order, nomination and petition in the file, and the seal is pressed on them there. In the dispatch form, the fitness slip lies beside the name it concerns until L5.
- **Free actions stay buttons or tags in black ink:** `discharge`, `fit_limb`, `sit_with`, `test_move`, `argue_result`, and everything else that does not spend a slot.
- **The mark.** `StampMark` lands where the press was, with the word it uses today (POSTED, SIGNED and so on). Marks on papers that last (slips, files, tracking rows) are kept in `Layout.stamps` and redrawn when the paper is opened again.
- **No slots left (STP-8).** The ink pad on the rack looks dry, the seal leaves a faint ring and no action happens, and the message slip says why. The rank stamps still work.
- **The seal on a cord (STP-9).** From L6 every room view offers the seal in a corner.
- **Fast path (STP-10).** Setting `stamps/key`, off by default: Enter presses the right stamp in the paper's box.
- **Tags.** A tag that used to stamp (Debrief) now opens its paper for free and is in black ink.

### L3.3 Tests

- `tests/test_stamping.gd`: each row of the table; a wrong stamp does nothing; a press off the paper does nothing; on a two-box paper, each box does its own action; the mark is where the press was and is still there on reopening; the dry pad with no slots; the fast-path key; Deceased reachable only through the drawer.
- `tests/test_layout.gd` (new): a fixed month played twice, once with every layout entry shuffled, gives equal snapshots.
- A check in `test_ui.gd` that no button in red ink is left anywhere on screen.
- Rewrite "a stamp mark shows before the form closes" and "buttons that stamp switch off when the slots run out" for the rack.

### L3.4 Done when

See a client, press the D stamp and then the seal on the form. Open the tracking book, fetch Missing from the drawer and press it on an overdue row. Seal a treatment order in the Infirmary. With the candles all out, the seal leaves no mark.

### L3.5 Decisions

1. **L3-1. The layout record is kept in memory** with `to_dict()` and `from_dict()`, since the game has no save file.
2. **L3-2. The seal opens a debrief,** on the blank sheet, because that is when the slot is spent today. The requirements say "filing a debrief"; the code's timing wins until David says otherwise.
3. **L3-3. The rooms' papers lie in their dialogs and the file until R3,** and the seal is pressed on them there.
4. **L3-4. A paper with two seal actions has two boxes;** a press counts for the box it lands in.

### L3.6 Pull requests

1. The layout record with stamp marks, and `test_layout.gd`.
2. The rack, the held stamp, and papers that take stamps.
3. The drawer, the dry pad and the fast-path key.

---

## L4. The quest board

**Covers:** BRD-1 to BRD-13, SIM-3, SIM-6. **Simulation:** `pin_quest`, `take_down`, and where a posted quest sits. **Builds:** `push_in`, hands (Part 1.2).

### L4.1 What it delivers

A sealed posting form becomes a slip on the desk. The player carries it to the board and pins it where they like. Slips overlap, can be moved, and come down again. Adventurers walk to the board for the slips they want.

### L4.2 Simulation (SIM-3, BRD-4, BRD-5)

- New list `desk_slips: Array[String]`: quests posted but not pinned.
- `post_quest` puts the quest in `desk_slips`, not `board`.
- `pin_quest(quest_id)`: free, recorded. Moves it from `desk_slips` to `board`.
- `take_down(quest_id)`: free, recorded. Moves it from `board` to `desk_slips`.
- Everything that reads `board` to decide what adventurers can ask for keeps reading `board`, so an unpinned slip cannot be asked for. Requests of kind `with` still name a companion.
- `dispatch` accepts a quest in either list (L4-1).
- Deadlines, complaints and lapsing treat both lists alike.
- `view()` gains `"desk_slips"`, shaped like the board's rows. Both lists go in `snapshot()`.
- `tools/random_player.gd` pins straight after posting (SIM-6). Add `Helpers.post_and_pin()` and use it in the tests that post and then expect the board.

### L4.3 The screen

- **The slip.** After the seal lands on a posting form, the form folds into a slip in the tray of slips on the desk. Clicking it puts it in a hand.
- **The board view.** New `ui/views/board_view.gd`, reached by clicking the board in the hall (`push_in`): a cork board about 1,100 by 600 with a notices corner. `ui/board_panel.gd` is deleted.
- **Pinning.** With a slip in hand, a click on the cork pins it there and calls `pin_quest`. The slip gets a tilt of up to four degrees either way, worked out from its id.
- **Moving and stacking (BRD-6).** Drag to move. A dropped slip goes on top. A right click sends it to the back. Slips stay wholly on the cork.
- **Reading (BRD-7).** Hovering lifts a slip to the front while the pointer is on it and shows the whole slip, as today's hover text does. The rating stamp shows on the slip in red.
- **Pins (BRD-8).** A tin of five pin colours by the board; clicking a pin steps through them.
- **Taking down (BRD-10).** A click on a pinned slip offers Take down. It goes to a hand and `take_down` is called. On the desk it sits in the slip tray, where clicking it offers Dispatch (the existing form, until L5) and Pin it back.
- **After dispatch.** The slip shows clipped beside its party's row in the tracking book. When the debrief is filed it goes onto a spike on the desk; the spike shows this week's slips and is cleared at the week's summary.
- **Lapsed slips (BRD-11).** When a quest leaves the board without being dispatched, its entry in `Layout.slips` turns `lapsed`: drawn grey, still movable, taken down into a basket. Looks only.
- **The small board (BRD-9).** The board in the hall view is drawn from `Layout.slips` at hall scale: coloured rectangles in the same places and order.
- **Adventurers at the board (BRD-12).** Someone asking for a named quest walks to the board, the slip leaves its place (marked `taken`, place remembered), and they carry it to the counter. Yes leads to dispatch. No walks them back to pin it where it was.
- **Notices (BRD-13).** `BoardView.add_notice(id, title, text)` pins a paper in the notices corner, movable like a slip. From L4 the examiner's visit and seat list are also pinned there, while their notices still open as now. R6 uses it for charter names.

### L4.4 Tests

- `tests/test_pinning.gd` (simulation): a posted quest is not on the board until pinned; it cannot be asked for meanwhile; it can still be dispatched; taking down and pinning back; deadlines run either way; replay.
- `tests/test_board_view.gd`: pinning from a hand; overlap and order; send to back; hover lift; slips stay on the cork; lapsed slips go grey and can be binned; the small board matches; an adventurer takes a slip and pins it back; the examiner's notices are pinned.
- `tests/test_layout.gd` now shuffles slips.

### L4.5 Done when

Post three quests, carry the slips to the board and pin them overlapping. Move one, send one to the back, read the buried one by hovering. Take one down and dispatch it. Watch someone walk to the board and bring you a slip.

### L4.6 Decisions

1. **L4-1. A quest can be dispatched from the desk or the board,** but asked for by adventurers only from the board.

### L4.7 Pull requests

1. `pin_quest`, `take_down` and the tests that post.
2. The board view, hands and pinning.
3. Taking down, the tracking clip, the spike, lapsed slips and the small board.
4. Adventurers at the board, and notices.

---

## L5. Dispatch in person

**Covers:** DSP-1 to DSP-9, SIM-4. **Simulation:** `offer`, and refusals leave `dispatch`.

### L5.1 What it delivers

A party is called to the counter, offered the job for free, and sent only if everyone agrees. A refusal no longer costs a time slot.

### L5.2 Simulation

- `offer(quest_id, member_ids, kit_uids)`: free, recorded, in `ACTIONS`. It runs the checks `dispatch` runs today (the quest is posted or on the desk, the party size, each member available, the kit), then asks each member with the refusal rules `dispatch` uses now (`_refusal()` and whatever feeds it).
- It returns `{"answers": [{"id", "agrees", "line", "reason"}], "all_agree": bool}` and stores the result in `offers`, keyed by quest.
- **The refusal rules that come through it,** all as they work today:
  - **Conditions.** Someone with a known condition that bars dispatch is shown greyed at the counter with the condition named, and is not asked. Someone with an unknown barring condition refuses, and the refusal makes it known (rooms D27). It writes `condition_found` with `where: "desk"`, as today.
  - **Relationships.** Not going with someone they hold a grudge against, not being split from a partner, and grief.
  - **Everything else** `_refusal()` covers today: rank gap, low spirits, exhaustion, dreads, a story's `solo_only`.
- **An answer holds for the day (DSP-8).** Keep each answer under the day, the quest, the member, and the sorted ids of the others asked with them. Asking again with the same company returns the stored answer and line. Any random number the refusal rule draws comes from a generator seeded from those four things, never the main one.
- **Refusing is remembered once (DSP-9).** Whatever a refusal does today to morale, memory and the event log happens the first time that person refuses that quest that day, and not again for a repeated ask.
- **`dispatch` no longer asks anyone.** It goes through only if today's stored offer for that quest covers exactly these members and kit and everyone agreed; otherwise it is refused with "Ask them first." and spends no slot. It spends its slot as now when it goes through.
- Someone who came asking for that quest agrees without being asked (DSP-4).
- **Sending above the rank on file** is still allowed and still noted in the inquiry record.
- Update the README: a refusal no longer costs a time slot (DSP-3).

### L5.3 The screen

- **Call over.** With a slip from the tray laid in the middle of the desk, the tags on anyone in the hall gain **Call over**. They walk to the counter, up to four across. **Send back** on their tag returns them (DSP-5).
- **The form.** The dispatch form is a `DeskPaper` under the slip. It lists whoever stands at the counter, with a kit tick list beside each, one piece each as now. It also accepts a list of ids to call over at once, for chartered parties in R6.
- **Signing fit.** Someone kept back by Sister Thole shows her note beside their name. The fitness slip lies there, and the seal on it calls `sign_fit` before the offer (replacing `_on_dispatch_sign_fit`).
- **Offer the job.** A black button on the form calls `offer`. Each answer appears as a bubble, in turn, and a tick or a cross is written by each name. Changing who is at the counter or the kit clears the marks.
- **The seal** takes on the form only when every name has a tick (DSP-7).
- **Leaving.** The party walks out by the front door. From L6 they go by way of the hallway first.
- **Searches (DSP-6).** From a tracking book row, Send after them lays a search order on the desk; the runner or rescue party is called over the same way and the order sealed. Searchers are not asked, as now.
- `ui/dispatch_dialog.gd` and `ui/search_dialog.gd` are replaced. The F3 fit preview moves to the new form.

### L5.4 Tests

- `tests/test_offer.gd`: answers match what `dispatch` used to decide, conditions and relationship refusals included; the same ask gives the same answer and line all day; a different companion can change it; a new day asks afresh; a refusal's effects land once; `dispatch` without an accepted offer is refused and costs nothing; a requester agrees unasked; an unknown barring condition is revealed once and writes one `condition_found`; replay; asking never changes a quest's outcome roll.
- `tests/test_dispatch_counter.gd`: calling over and sending back; the form follows the counter; ticks and crosses; the seal refuses until all agree; signing fit at the counter; the party walks out.
- Rewrite the dispatch and refusal cases in `test_ui.gd`, `test_behaviour.gd`, `test_work_requests.gd` and `test_infirmary.gd`. The random player offers before each dispatch.

### L5.5 Done when

Take a slip down, call over three people, tick a shield for one, and offer. One refuses and says why; asking again gets the same words. Send them back, call someone else, offer, and seal the form. Eight candles are still eight until the seal lands.

### L5.6 Pull requests

1. `offer` and the change to `dispatch`.
2. Calling over and the form at the counter, with signing fit.
3. Searches.

---

## L6. The hallway, the stores and carrying

**Covers:** SCR-4, SCR-7, SCR-8, HAL-1 to HAL-8, ROM-1, ROM-2, ROM-4, ROM-6, ROM-7, ARM-1 to ARM-6, CAR-1 to CAR-10, SIM-5, SIM-9. **Simulation:** a room on each item, and `move_item`. **Builds:** `swing`, `walk`, `door`, the room view, carrying with hands and the crate (Part 1.2).

### L6.1 What it delivers

The left or right arrow turns to a hallway of doors. The Armoury and the Cellar are rooms the player walks into and arranges. Bought goods and returned kit land on the desk and counter and are carried away by hand. The base room view is ready for R3.

### L6.2 Simulation

- Each armoury entry gains `"room"`: `desk`, `counter`, `armoury`, `cellar`, `magic_room`, `infirmary` or `own_room` (SIM-9).
- Starting stock: gear and consumables in `armoury`, loot in `cellar` (L6-1).
- Goods from a signed bill and loot bought at a debrief get `desk` (CAR-5).
- Gear coming back with a party gets `counter` when the party's debrief opens (CAR-6).
- `move_item(uid, room)`: free, recorded. Refused for something lent or lost.
- **No rule reads `room` in this phase.** Two will (CAR-10): `fit_limb` needs the limb in `infirmary` from R3, once its door is open, and `appraise` needs `magic_room` in R7 (L6-3). Nothing else ever does: the dispatch form offers kit from any room (CAR-4), and a tradesperson buys from any room (CAR-7).
- `armoury_view()` rows gain `room`. The stock ledger shows it in a new column.

### L6.3 The hallway

- New `ui/views/hallway_view.gd` and `ui/art/hallway_art.gd`: one view looking down the hall, four doors a side and stairs at the end (HAL-4), each door with a hanging painted sign and its name on hover.
- The left or right arrow at the desk goes there (`swing`); Esc or the down arrow comes back.
- Clicking a door walks to it and opens it (`walk`, then `door`). Once a door has been opened, keys 1 to 8 at the desk go straight to that room (SCR-7).
- **Doors in this phase (L6-2):**

| Door | State |
| --- | --- |
| Armoury, Cellar | Open |
| Testing Room, Training Yard, Magic Room, Infirmary | Shut, with "Not open yet" on hover, until R3 builds their views. The bed board and exam slips stay on the desk until then |
| Guild master's office | Shut, with a "Not to be disturbed" sign (GMO-2) |
| Stairs to your room | Shut until L7 |

- **Signs with state (HAL-7).** Build the hook `door_state(room) -> Dictionary`, drawn from view functions only. It returns nothing for the four rooms until R3 fills it.
- **People in the hallway (HAL-8).** A dispatched party walks from the counter into the hallway and back out through the hall before leaving, as its kit leaves the shelves. Build the walk so R3 can reuse it for people going to and from the rooms each morning.
- **The bell (SCR-8).** When the view is not the desk and a refresh shows someone at the counter who was not there before, the bell sounds and a bell mark shows in the corner until the clerk is back.

### L6.4 The room view and the two stores

- **The base room view.** New `ui/views/room_view.gd`: a room seen from just inside its door, with places for a member of staff and for people, the same option tags as the hall (ROM-4), the notepad and bubbles for talk, and the seal in a corner. Its `entered()` calls `look_in(room)` if the simulation has it (R3 adds it). R3's four rooms are built on it.
- **The stores.** New `ui/views/store_view.gd`, used by both stores, with a different painted backdrop and list of **spots** for each: shelves, a weapon rack, pegs and a table in the Armoury; barrels, crates, hooks and a bench in the Cellar. Each spot has a fixed number of slots.
- **Arranging (ARM-3).** Click a thing to pick it up, click a slot to put it down, or drag from slot to slot. Nothing has a required place. `Layout.items` keeps the spot and slot.
- **Labels (ARM-4).** Each shelf has a brass plate; clicking it lets the player type up to 24 characters, kept in `Layout.labels`.
- **Lent things (ARM-5)** leave a faint outline in their slot, and return to it when carried back if it is still free.
- **Hover (ARM-6)** shows the ledger's line for the thing.
- **More things than slots (SCL-7):** a store gains further bays, reached with a bar at the side.
- **Item pictures.** New `ui/art/item_art.gd`: a picture for each of the 37 items in `data/items.json`, with worn, sound and fine looks where the item has wear. A test fails if any item has no picture.
- **The Cellar on exam days (ROM-6).** The store view takes an optional overlay for an exam or drill in progress. R3 supplies it for the E exam, and R6 for the Long Watch.

### L6.5 Carrying

- Things on the desk and counter are drawn along their edges (DSK-5). Clicking one picks it up.
- Putting a thing down in a room calls `move_item` with that room. Putting it back on the desk calls it with `desk`.
- **The crate (CAR-8).** A crate under the desk, shown on the desk view, takes everything on the desk and counter in one click and is carried in both hands. In a store, each click on a slot puts down the next thing from it, and "Put the rest on the table" empties it.
- Slips and things share the two hands.
- Kit a party is sent with is taken from wherever it lies (CAR-2, CAR-4). The player never carries anything out.

### L6.6 Tests

- `tests/test_item_rooms.gd` (simulation): starting rooms; bought goods on the desk; returned gear on the counter; `move_item` and its refusals; kit offered and lent from any room; the ledger's room; replay.
- `tests/test_hallway.gd`: the arrows, Esc, number keys after a first visit, shut doors, Shift skipping the moves.
- `tests/test_store_view.gd`: picking up, putting down, dragging, labels, outlines for lent things, extra bays, every item has a picture.
- `tests/test_carrying.gd`: two hands; the crate; what is held survives a change of view; putting down calls `move_item` once; the bell.
- `tests/test_room_view.gd`: a test room built on `RoomView` shows its staff and people, gives the hall's tags, and calls `look_in` on entering when it exists.
- `tests/test_layout.gd` now shuffles item places and labels. Add the hallway, the room view and both stores to the fit test and the screenshot tool.

### L6.7 Done when

Sign a bill for a sword and two potions, and they appear on the desk. Take the crate, press the right arrow, click the Armoury door, hang the sword on the rack and stand the potions on a shelf you have labelled "Draughts". Debrief a party and carry their dented shield back from the counter. Send a party out with that shield and see its outline left on the wall. The Infirmary door is shut, and the bed board on the desk still opens the Infirmary.

### L6.8 Decisions

1. **L6-1. Starting stock is split** between the Armoury (gear and consumables) and the Cellar (loot).
2. **L6-2. Doors to rooms not yet built are shut** and say so.
3. **L6-3. The room an item is in becomes a rule only when its door opens:** for fitting a limb in R3, and for appraising in R7. Before that, nobody could carry the item to where the rule wants it.

### L6.9 Pull requests

1. Item rooms and `move_item`.
2. The hallway and its moves, the bell, and the room view.
3. The store view, item pictures and labels.
4. Hands for things, and the crate.

---

## R3. Walking into the rooms

**Covers:** RM-3, RM-6, RM-7, WAT-1 to WAT-7, ECO-1, ECO-2, CTR-11, CTR-12, ROM-1 to ROM-5, HAL-7, SOC-4. **Staff:** Sister Thole, Jory Brask, Hugh Tallis and Hester Lune in their rooms; Thava Sorn during her visits.

### R3.1 What it delivers

- Each morning everyone in town goes somewhere for the day: the hall, the yard, the Magic Room, or a bed in the Infirmary. People are seen walking the hallway.
- The four rooms' doors open. Walking into a room is a free look: who is there and what they are doing, written into their files.
- The Infirmary is a room with beds and bedside tags. Exams are played in their rooms, with the proctor in bubbles and the moves on the notepad.
- The clerk can send anyone to the yard or the Magic Room for the day, for a slot. They may refuse, in their own words.
- Rooms have a limited number of bookings a day, and fixtures to buy.

### R3.2 Simulation half

- **Daily places (RM-3; R3-1).** Each morning `_choose_rooms()` puts everyone in town somewhere for the day:
  - People in a bed are in the Infirmary.
  - Everyone else chooses among the hall, the yard and the Magic Room. No one goes to the Testing Room or the Cellar unbooked (R3-2).
  - Weights come from temperament, class (casters lean to the Magic Room, martial classes to the yard), fatigue, conditions, and regard for the room's staff, on each person's own daily generator, seeded from `"%d|rooms:%s:%d" % [rng_seed, id, day]`.
  - A request from the clerk overrides the choice for that day.
  - `_choose_rooms()` runs before `_hall_life()`, and hall life seats only those it placed in the hall, so the hall's tables and the rooms never disagree.
  - Training in the yard and reading in the Magic Room without a request is self-directed use (ECO-2): it takes no booking and, until R5 and R7, has no effect beyond where they are seen.
- **A view function for the rooms.** New `rooms_view()`: for each room, who is there with a word for what they are doing ("lifting", "reading", "in bed"), the member of staff on duty, any run in progress, and what its door shows. It holds only what anyone walking in would see.
- **`door_state(room)`** reads `rooms_view()`:

| Door | What it shows |
| --- | --- |
| Testing Room or Cellar | "Exam in progress" while a run is open there |
| Infirmary | A lamp lit outside while any bed is taken |
| Training Yard | Sounds while anyone is there |
| Magic Room | A glow under the door during a reading (R7) |

- **Looking in (WAT-1, WAT-4).** `look_in(room)`: free, recorded. It returns what each person there is doing, in words built from the truth, such as "Hal sparred three at once and did not tire". It returns the same words all day. What is seen goes into each file under Seen, as something the clerk knows; it never gives a band. Keep a count of the mornings each room was looked in on, for Sister Thole's arc in R8.
- **Sending someone (WAT-2, WAT-3, WAT-5).** `send_to_room(adventurer_id, room, purpose, arg)`: stamped (`slot_costs.send_to_room`).
  - In R3 the purpose is `day`: spend today in the yard or the Magic Room. R4 adds `test`, R5 `train`, R7 `reading` (R3-6).
  - Assessment and treatment stay their own actions, `assess` and `treat`.
  - It goes through `Requests.follows()`, which now also reads their regard for the room's staff.
  - A refusal costs the slot already spent and nothing else, and is filed with their reason in their voice.
  - Someone sent is busy for the day, as a booked candidate is.
- **What requests mean (WAT-6, SOC-4).** New reaction `sent_to_infirmary_unasked`, fired when the clerk orders an assessment or treatment for someone who did not ask. It is read through temperament: Discipline 75 or more takes it as care (a small rise in trust), high Ambition with low Discipline as distrust (a small fall). Add it to `Reactions.EVENTS` with a default, and scale it in `_react()`.
- **Unordered results (WAT-7).** Runs the clerk did not order still report to the tray, as exams already do.
- **Bookings (ECO-1, ECO-2).** Formal runs (exams in the guild now; tests, drills and readings later) take a booking in their room. Each room has `rooms.<room>.bookings_per_day`. The other desks take `desks.bookings_per_day` of each room's bookings each day, on the day's generator (R3-5). A run that finds no booking left is refused with "The room is booked for today", before the slot is spent.
- **The E exam moves to the Cellar (R3-3).** `exam_e`'s room in `data/exams.json` becomes `cellar`. The Cellar's bookings are the Testing Room's.
- **Fitted limbs need the Infirmary (CAR-10).** `fit_limb(adventurer_id, item_uid)` now refuses unless the limb's `room` is `infirmary`, and the refusal says where it is. Update the fitted-limb cases in `test_infirmary.gd`.
- **Fixtures (RM-7).** New `data/fixtures.json`. Each fixture names its room, its cost, and what it does: raise a proctor's skill for some formats, add beds or a booking, or cut a risk. `buy_fixture(fixture_id)`: stamped, paid from the desk budget, refused if the budget cannot cover it. Starting list (R3-7), costs as starting values:

| Fixture | Room | Cost | Does |
| --- | --- | --- | --- |
| The oral exam table | Testing Room | 60 c | Hugh's skill 3 for the Oral and the Panel (R4) |
| The Long March route | Yard | 40 c | Jory's skill 3 for the Long March (R4); one more yard booking a day |
| The scrying mirror | Magic Room | 120 c | Hester's skill 3 for bargain-marks on the Lantern (R7) |
| Two more beds | Infirmary | 60 c | `infirmary.beds` plus 2 |
| New chalk lines | Magic Room | 40 c | Halves the accident chance in the Magic Room (R7) |

  Fixtures whose effect belongs to a later phase can be bought now and do nothing until then; their hover text says so.
- **Events:** `sent_to_room` (them `sent`, clerk `sent_them`; facts `room`, `purpose`; size 1; clerk knows) and `refused_room` (them `refused`, clerk `was_refused`; facts `room`, `purpose`, `reason`; size 1; clerk knows). `was_refused` is a new clerk part; do not reuse `asked`, which is an adventurer's part in `asked_for_work`.
- **Flag:** `rooms.daily_places` (G5).

### R3.3 Screen half

- **The doors open.** Four new `RoomView` subclasses in `ui/views/rooms/`: `testing_room_view.gd`, `yard_view.gd`, `magic_room_view.gd` and `infirmary_view.gd`. Their art goes in new `ui/art/room_art.gd`, each with its member of staff, the people there drawn with the hall's figures and the word for what they are doing, and the fixtures it has in their spots. Entering calls `look_in`, and each person's observation shows in their hover text.
- **The Infirmary is a room (ROM-5).**
  - Its beds show whoever is in them, and Sister Thole at her table. Bedside tags: **Assess**, **Treat**, **Sign fit**, **Discharge**, **Fit limb**, **Sit with**.
  - Assess, Treat and Sign fit lay their paper at the bedside for the seal.
  - **Fit limb** wants the limb on Sister Thole's table: carry it from the desk and put it down there (`move_item` to `infirmary`), then the tag works.
  - **Sit with** calls `sit_with()` as now, then opens a talk at the bedside, with bubbles and the notepad (R3-4). The sitting still counts once a day, and the talk follows the usual rules for talk.
  - Someone in a bed cannot be called to the counter (CTR-11); the clerk comes to them.
  - Delete `ui/infirmary_dialog.gd` and the bed board.
- **Exams are played in rooms (ROM-3).**
  - The candidate stands in front and the proctor speaks in bubbles. The moves (`test_move`) are on the notepad, and the margin is chalked on a slate in the room.
  - F is played in the Testing Room, E in the Cellar (the store view's overlay), D in the yard.
  - An exam open today shows "Exam in progress" on its door, and a line in the morning tray says where.
  - Delete `ui/exam_dialog.gd` and the exam slips. The file and the sign-up form still order exams; opening one goes to its room.
- **The visiting examiner.** During a visit, Thava Sorn sits in the Testing Room, and its door says so. The nomination and petition forms come from the desk drawer and are sealed at the desk. **Argue the result** (`argue_result`) is a free tag on her the day after a result. Her visit's days stay ringed on the calendar, and her notices are pinned on the board.
- **Sending someone.** A **Send to...** tag on anyone in the hall or a room lays a chit naming the room and the purpose. The seal sends them. They answer in a bubble, in their own words when they refuse. Later phases add their purposes to the chit.
- **Coming to the desk (CTR-11).** A **Come to the desk** tag on someone in a room walks them up the hallway to the counter.
- **Talk in a room (CTR-12).** **Talk** on someone in a room opens bubbles and the notepad where they stand. Nobody walks anywhere.
- **Fixtures.** Each room shows its empty fixture spots. Clicking one shows what could go there and its cost, and the seal buys it.
- **People walk** between the hall and the rooms each morning through the hallway (HAL-8).

### R3.4 Data and tuning

| Key | Start | Fixture value |
| --- | --- | --- |
| `rooms.daily_places` | true | false until a test turns it on |
| `rooms.testing.bookings_per_day` | 2 | 99 |
| `rooms.yard.bookings_per_day` | 2 | 99 |
| `rooms.magic.bookings_per_day` | 1 | 99 |
| `desks.bookings_per_day` | `[0, 1]` | `[0, 0]` |
| `slot_costs.send_to_room`, `slot_costs.buy_fixture` | 1 each | 1 each |

### R3.5 Tests

- `tests/test_rooms.gd`: daily places for a month are the same on replay; a request overrides the choice; hall life seats only those in the hall; nobody is in the Testing Room unbooked; bookings run out and the other desks take theirs.
- `tests/test_send_to_room.gd`: following and refusing by trust, discipline and regard; the reaction read through temperament; the refusal is filed in their voice; the slot is spent either way.
- `tests/test_watch.gd`: `look_in` is free and recorded; observations are true and never a band; the same words all day; they reach the file.
- `tests/test_fixtures.gd`: buying, paying, refusal when short, each effect applied when its phase exists.
- `tests/test_room_views.gd`: each room shows the people `rooms_view()` lists; entering records one `look_in`; the bedside tags work and a sealed treatment order treats; a limb on the table can be fitted and one on the desk cannot; an exam can be played to the end through the notepad; a refusal shows in a bubble; the doors' signs match `door_state`.
- Rewrite `test_ui_exams.gd` and `test_ui_infirmary.gd` for the rooms. Every case is kept.

### R3.6 Done when

Turn into the hallway and see the lamp lit outside the Infirmary. Walk in and sit with whoever is in bed. Go to the yard, see who is lifting, and send someone to the Magic Room for the day; they refuse you in their own words. Run The Mark in the Testing Room and an E exam in the Cellar from the notepad.

### R3.7 Decisions

1. **R3-1. A simple daily choice of room stands in for downtime** until conversation stage 5 (rooms D16).
2. **R3-2. No one goes to the Testing Room or the Cellar unbooked.**
3. **R3-3. The E exam is held in the Cellar,** as ROM-6 says.
4. **R3-4. Sitting with someone opens a talk at the bedside;** the sitting still counts once a day. This retires rooms D4's stand-in.
5. **R3-5. The other desks are names,** with generated bookings, until coworkers join the social simulation (rooms D9).
6. **R3-6. In R3, sending someone means a day in the yard or the Magic Room.** Assessment and treatment keep their own actions; tests, training and readings join the chit in their phases.
7. **R3-7. The starting fixtures and prices** in R3.2 are defaults for David to set.

### R3.8 Pull requests

1. Daily places, `rooms_view`, `door_state`, `look_in`, and `send_to_room` with its reaction.
2. The Infirmary as a room, with fitted limbs on the table.
3. Exams in rooms, the examiner in the Testing Room.
4. The yard and Magic Room views, sending, calling in, talk in rooms, fixtures.

---

## R4. Attribute tests, readings and reports

**Covers:** ATT-1 to ATT-5, RPT-1 to RPT-8, PLY-1 to PLY-6 for tests, SOC-2. **Staff:** Hugh Tallis for the mind tests, Jory Brask for the body tests.

### R4.1 What it delivers

A test for each attribute, in two or three formats each, played in its room with the proctor's advice in bubbles. Each ends in a report in the proctor's voice: a word band, a reason for anything that pulled it, and anything else the test caught.

### R4.2 The formats

New `data/tests.json`, the 18 formats (ATT-2). Each entry has an attribute, a room, a time, a cost, a ladder of step thresholds, whether it is a body or a mind test, its proctor, what it needs to suit someone, and what it can catch.

| Attribute | Room | Format | What happens | Time | Cost | Can also catch |
| --- | --- | --- | --- | --- | --- | --- |
| Strength | Yard | The Lift | Rising weights | Half a day | 5 c | Strain, an old back injury |
| Strength | Yard | The Rope | A tug against the yard team | Half a day | 5 c | Who will not let go |
| Strength | Yard | The Wall | A climb in armour | Half a day | 10 c | Fear of heights |
| Dexterity | Yard | The Bags | Dodging swinging sandbags | Half a day | 5 c | Nerve |
| Dexterity | Yard | The Pin Board | Fiddly tasks against a sand-glass | Half a day | 5 c | Old hand wounds, the shakes |
| Dexterity | Yard | The Lockbox | Open it before the glass runs out | Half a day | 10 c | A thief's hands |
| Constitution | Yard | The Short Run | Laps of the yard | Half a day | 5 c | Little. Misses chronic problems |
| Constitution | Yard | The Long March | A full day carrying a load | A day | 15 c | Chronic injuries, old wounds, illness |
| Constitution | Yard | The Cold Night | A night in the unheated loft | Overnight | 10 c | Illness, frailty, a sickness starting |
| Intelligence | Testing Room | The Paper | A written exam | Half a day | 5 c | Not being able to read |
| Intelligence | Testing Room | The Oral | Spoken questions | Half a day | 10 c | Book learning against quick wits |
| Intelligence | Testing Room | The Puzzle Box | No words at all | Half a day | 5 c | Clever hands |
| Wisdom | Testing Room | The Watch | An hour in a dim room, then report everything | Half a day | 5 c | Voices nobody else hears |
| Wisdom | Testing Room | The Staged Lie | An actor tells a story with a flaw in it | Half a day | 10 c | Gullibility |
| Wisdom | Testing Room | The Sand Tray | Read the tracks | Half a day | 5 c | A countryman's eye |
| Charisma | Testing Room | The Angry Client | Calm a hired actor | Half a day | 10 c | A temper |
| Charisma | Testing Room | The Panel | Present yourself to three senior members | Half a day | 10 c | Who freezes before authority |
| Charisma | The market | The Market Errand | Get a tradesperson to give a discount | Half a day | 5 c | A liar's ease, what the tradespeople think of them |

- Yard formats are body tests proctored by Jory; Testing Room formats are mind tests proctored by Hugh. The Market Errand is played out by Hugh in the market and reported; the clerk cannot watch it (R4-4).
- The ladder defaults to `tests.steps`. Costs and times are data.

### R4.3 Simulation half

- **Booking (R4-1).** `send_to_room(id, room, "test", format_id)`. There is no `order_test`. It takes a booking in the format's room, and the desk pays the format's cost.
- **A test is a run** (Part 1.2) of kind `test`, with the moves `push`, `hold`, `change_tack`, `ask` (in the Oral, the Panel and the Angry Client) and `call`.
- **A step.** Each `push` attempts the next step. It passes if the attribute, plus the format's fit, plus noise, reaches the step's threshold. Noise comes from the proctor's skill for that format: none at 3, one either way at 2, two either way at 1. `hold` repeats a step to narrow the reading. `change_tack` switches to another format for the same attribute and widens the reading by a band.
- **The reading.** Passed and failed steps bound the score; the reading is the band (or bands) those bounds allow:

| Score | Band |
| --- | --- |
| 3 to 5 | Feeble |
| 6 to 7 | Poor |
| 8 to 9 | Below average |
| 10 to 11 | Average |
| 12 to 13 | Good |
| 14 to 15 | Strong |
| 16 to 17 | Exceptional |
| 18 to 19 | Remarkable |
| 20 and up | Legendary |

  Stopping early gives a floor, such as "at least Good" (RPT-4).
- **Risk (ATT-4).** Each step pushed past the true score adds `tests.risk_per_step_over` percent of harm, on the run's generator: a condition for body tests (a strain on the Lift, a fall from the Wall, a fever after the Cold Night), distress for mind tests, which ends the test. Attribute tests can injure but never kill. Harm goes to the Infirmary as exam harm does.
- **Format fit (ATT-3).** Cast sheets gain an optional `reads`, default true. The Paper for someone who cannot read ends at once with "could not read the paper", and `reads` becomes known.
- **Biases.** New rules in `sim/bias.gd`, each writing its reason line, from the staff sheets: Hugh's `charm_low` (smooth talkers read a band low), `tidy_high` (tidy, disciplined answers read a band high) and `file_lies`; Jory's `glass` (he stops casters too early). Jory's existing `never_call_brave` applies to tests too. Read each rule's exact wording from the Guild Staff doc.
- **What tests catch (RPT-5).** Each format lists what it can find, with a chance by proctor skill: hidden conditions, dreads, a misfiled class, `reads`, `masks_morale`, and talents that show under pressure. A condition caught becomes known and writes `condition_found` with `where: "test"`; add the file template `condition_found_test`, "{people}'s {condition} showed in a test." The Long March finds Hob's knees; the Short Run does not.
- **Rawness (RPT-6).** When the attribute's growth on the sheet is `tests.raw_growth_at` or more and the score under `tests.raw_score_under`, the proctor writes "untrained, will come on with work".
- **Nerves (RPT-8).** Courage under `tests.nerve_courage_under` with Ambition `tests.nerve_ambition_at` or more takes a step off, with the reason "nervous".
- **Ask (PLY-3).** `ask` picks from a fixed list of questions per format, each probing a field skill or lore (R4-2).
- **Warnings ignored (RPT-7).** A report that found a condition, a dread or a weakness writes it to the file as a warning. Sending that person on a quest the warning bears on, which then fails, writes a `warning_ignored` entry to the inquiry record, naming the report.
- **Tested often (WAT-6, SOC-4).** New reaction `tested_often`, fired at the `tests.often_count`th test in `tests.often_days` days, read through temperament as `sent_to_infirmary_unasked` is.
- **Telling them (SOC-2).** After a report, their next talk offers it on the notepad: "Tell them straight", "Soften it" or "Keep it on file", firing the existing `rating_explained` or new reactions.
- **The file** gains a Readings table: attribute, band, day, proctor and reasons, with a note once a rank-up may have made a reading stale.
- **Event:** `attribute_tested` (them `tested`, clerk `ordered_test` when ordered; facts `attribute`, `band`, `reasons`, `format`; size 1; clerk knows).
- **Flag:** `tests.enabled` (G5).

### R4.4 Screen half

- **Booking.** The **Send to...** chit gains "a test", listing the formats that suit the person, with their costs and times.
- **Playing a test.** Each test is played in its room. The proctor speaks in bubbles and advises each round. Push, hold, change tack and stop are on the notepad, and Ask where the format allows it.
- **The report** is a paper laid on the desk the next morning, signed by the proctor, not sealed by the clerk.

### R4.5 Data and tuning

| Key | Start |
| --- | --- |
| `tests.enabled` | true (fixture false) |
| `tests.steps` | `[8, 10, 12, 14, 16, 18, 20]` |
| `tests.noise_by_skill` | `[2, 2, 1, 0]`, by skill 0 to 3 |
| `tests.risk_per_step_over` | 15 |
| `tests.raw_growth_at`, `tests.raw_score_under` | 50, 14 |
| `tests.nerve_courage_under`, `tests.nerve_ambition_at` | 40, 60 |
| `tests.often_count`, `tests.often_days` | 3, 14 |

### R4.6 Tests

- `tests/test_attribute_tests.gd`: steps, bands, floors, noise by skill, change of tack widening, risk, never a death, format fit and `reads`.
- `tests/test_bias.gd`: every new rule writes its reason.
- `tests/test_catches.gd`: Hob's knees found on the Long March and not the Short Run; a caught condition writes `condition_found` with `where: "test"` and its file line.
- `tests/test_reports.gd`: rawness, nerves, warnings and `warning_ignored`, the Readings table, telling them.
- Screen: a test played to the end in the yard through the notepad; the chit lists only formats that suit.

### R4.7 Done when

Push Bram up the Lift until he strains. Watch Hugh read Corvin a band low and say why. Find Hob's knees on the Long March.

### R4.8 Decisions

1. **R4-1. Attribute tests are booked through `send_to_room`;** there is no `order_test` (rooms D34).
2. **R4-2. "Ask" uses fixed question lists** (rooms D11). Using conversation topics for test questions is a later change.
3. **R4-3. A condition caught by a test writes `condition_found` with `where: "test"`.**
4. **R4-4. The Market Errand is played out by Hugh and reported;** there is no market view.

### R4.9 Pull requests

1. The test data and the engine's steps, readings and risk.
2. Biases, catches and reports.
3. The screen: the chit, tests in rooms, report papers.

---

## R5. Training and growth

**Covers:** TRN-1 to TRN-7, the retraining part of INF-15, RPT-6. **Staff:** Jory Brask as instructor.

### R5.1 What it delivers

People who spend their days in the yard get better at something each week, slowly on their own and faster with Jory. The clerk can set a focus, pair sparring partners, and retrain someone misfiled into the class on their file. Jory's yard log says how each trainee is coming on, in words.

### R5.2 Simulation half

- **Weekly training.** At each week's end, anyone who spent `training.days_for_week` days or more in the yard that week trains their focus once. Left alone they train what they enjoy, usually their best attribute or a liked skill (TRN-2).
- **Setting a focus.** `send_to_room(id, "yard", "train", focus)`: an attribute, a field skill, a tag skill, or a class. It holds for `training.focus_weeks` weeks and overrides their daily place on enough days to train.
- **Gains.** An attribute focus rises by 1 with a chance of the sheet's growth percent times `training.attribute_factor` (`training.attribute_factor_instructed` with an instructor), up to 20. Field and tag skills gain progress points toward the next rating, `training.skill_points_to_rise` a rating, up to 3. Training gives no experience, so it never lifts a true rank (R5-2).
- **Retraining (INF-15; R5-1).** A class focus held for `training.retrain_weeks` weeks makes the class on file their best class. This is how a one-handed fighter, or a misfiled Hal, becomes what the file says.
- **Instructors (TRN-3).** Jory teaches martial classes at his `training_martial` skill (3) and anyone else at `training_other` (1). He costs `training.instructor_cost` a week: the desk pays when the clerk set the focus, otherwise their own coin, and they may decline to pay.
- **Fatigue and overwork (TRN-5).** Each yard day adds `fatigue.per_training_day`. Training while worn out risks a strain, on the week's training generator.
- **Sparring (TRN-6).** The train request may name a partner. Each week together moves both people's liking and respect through `Relations.change()`, by their feeling for each other and their temperaments. A mentorship starts through `update_kind()` when the rank gap is 2 or more and one has the Mentor talent or Empathy 60 or more; a rivalry when both are ambitious and close in rank. Each writes the existing `relation_changed` event.
- **The yard log (TRN-4).** Each week Jory writes a line about each trainee, in words, from the true progress (CON-1): "Linna's hands are quicker. She'll not thank me for saying it."
- **Event:** `trained_week` (them `trained`, instructor in facts, partner `sparred`; size 1; the clerk knows through the yard log).
- **Flag:** `training.enabled` (G5).

### R5.3 Screen half

- The chit gains "training", with a focus and an optional sparring partner.
- The yard view shows trainees at their work, with Jory. His yard log is chalked on a board on the yard wall, a line per trainee, and copied to each file.

### R5.4 Data and tuning

| Key | Start |
| --- | --- |
| `training.enabled` | true (fixture false) |
| `training.days_for_week` | 3 |
| `training.focus_weeks` | 2 |
| `training.attribute_factor`, `training.attribute_factor_instructed` | 0.25, 0.5 |
| `training.skill_points_to_rise` | 10 |
| `training.retrain_weeks` | 6 |
| `training.instructor_cost` | 10 |
| `fatigue.per_training_day` | 5 |

### R5.5 Tests

`tests/test_training.gd`: weekly gains by growth and instructor; the cap at 20 and 3; no experience; retraining after six weeks; who pays the instructor; overwork strains; sparring moves feelings and can start a mentorship; the yard log is true; replay.

### R5.6 Done when

A month of sending Linna to the yard with Jory shows in her Dexterity, and the yard log says so in his words. Bram, kept on file as a Barbarian and retrained for six weeks, stops being misfiled. (Refiling him as a Druid, his best class, would end the misfile at once with no training, so it does not test retraining.) Two people sparring for a month show it in how they talk about each other.

### R5.7 Decisions

1. **R5-1. Retraining makes the class on file their best class** after six weeks (rooms D19).
2. **R5-2. Training moves attributes and skills, not experience,** so it never lifts a true rank by itself (rooms D23).

### R5.8 Pull requests

1. Weekly training, focus, gains and instructors.
2. Retraining, sparring and the yard log, with the screen.

---

## R6. Party drills, the party exam and charters

**Covers:** PTY-1 to PTY-7, SOC-3. **Staff:** Jory Brask runs drills; Hugh Tallis co-judges the party exam.

### R6.1 What it delivers

Drills that show how a party works together, written up in words under fixed headings. Drills change the people in them. A party that passes the party exam is chartered: it takes a name, goes on the board with a party rank, and is called to the counter in one click.

### R6.2 The drills and twists

New `data/drills.json`. Each drill has beats, and each beat says what it reads.

| Drill | Where | What happens | What it shows | Cost |
| --- | --- | --- | --- | --- |
| The Carry | Yard | Haul a "wounded" straw man in mail around the course | Who carries, who complains, whose pace sets the march | 15 c |
| The Long Watch | Cellar, overnight | A watch rotation while the Yardmaster makes noises | Discipline, trust, who sleeps on watch | 15 c |
| The Wrong Map | Yard | A staged job whose brief is quietly wrong | Who leads, who notices, who follows a bad plan all the way down | 20 c |
| The Shared Purse | Yard | They are given 30 copper to split however they like | Fairness, greed, honesty, debts | 30 c, the purse included |
| Supper | The hall | The clerk watches them eat together | Who sits with whom, who talks to whom | Free |

Twists the clerk can set off during a drill (PTY-3): lose the leader, pull out the healer, add a stranger, rush it, put out the lights.

### R6.3 Simulation

- **Ordering.** `order_drill(drill_id, member_ids)`: stamped, takes a booking in its room, paid by the desk. Supper is `watch_supper(member_ids)`: free (WAT-1).
- **A drill is a run** with several candidates. Its beats turn feelings, temperament, talents, skills and conditions into incidents:
  - who carries and who complains;
  - whose pace sets the march (the lowest Constitution or Athletics);
  - who notices the wrong map (Perception, Lore, Intelligence), and who follows it down (high Discipline, low Wisdom);
  - how the purse is split (Honesty, Ambition, and their own coin and debts).
- **Twists.** The clerk's `twist` move sets off a complication when they choose. Otherwise Jory sets them off by his rules.
- **The report (PTY-4)** is written in words only, under fixed headings: **Who leads** (in practice, against who they say leads), **Who they listen to**, **Where it rubs** (with the incident), **What is missing** ("nobody could read the map once Kesh was pulled"), **Pace**, and Jory's **verdict** on the rank of work the party could take on. New bias rule `fighter_led`: Jory's verdict leans a rank higher for a party led by a martial class.
- **Drills change people (PTY-5).** Carrying together raises liking and respect through `Relations.change()`; friction lowers liking and can start a grudge through `update_kind()`. Having drilled the Wrong Map in the last 28 days adds `fit.per_drilled_member` per member on quests of `drills.long_job_days` days or more.
- **Harm (PTY-7).** Drills can injure, never kill.
- **The party exam (PTY-6).** `order_party_exam(member_ids)`: stamped, three drills over two days, judged by Jory and Hugh, for `drills.party_exam_cost`. A pass charters the party:
  - It takes a name from `data/charter_names.json`, chosen on the run's generator (R6-2).
  - It goes on the board's notices corner with a party rank.
  - Calling over only part of a chartered party costs the members called `charters.split_morale` morale, unless the ones left out are hurt or dead (R6-1).
- **Events:** `drill_run` (members `drilled`; facts `drill`, the report's headings; size 1; clerk knows) and `chartered` (members `chartered`; facts `name`, `rank`; size 3; clerk knows).

### R6.4 Screen

- Drills are played in their room: the party in front, Jory's comments in bubbles, the twists on the notepad. The Long Watch uses the Cellar's overlay.
- **Watch supper** is a tag on a table in the hall. It plays the supper in bubbles over the table.
- **Charters.** A chartered party's name and rank are pinned on the board. At the counter, the dispatch form's quick pick calls the whole party over in one click. Calling only part of it shows the morale cost in the hover before anyone is asked.
- The report is a paper on the desk, under its headings.

### R6.5 Data and tuning

| Key | Start |
| --- | --- |
| `drills.cost` | `{"carry": 15, "long_watch": 15, "wrong_map": 20, "shared_purse": 30}` |
| `drills.party_exam_cost` | 50 |
| `drills.long_job_days` | 5 |
| `fit.per_drilled_member` | 2 |
| `charters.split_morale` | -3 |
| `slot_costs.order_drill`, `slot_costs.order_party_exam` | 1 each |

### R6.6 Tests

- `tests/test_drills.gd`: each drill reads what it should; twists from the clerk and from Jory; the report is words only under its headings; feelings move; the Wrong Map fit bonus and its 28 days; no deaths.
- `tests/test_charters.gd`: a pass charters; the name is the same on replay; the quick pick; the split cost and its exceptions.

### R6.7 Done when

The Wrong Map with Linna, Ivo and Dunmore produces a report in which Linna finds the error, Dunmore follows the old plan, and Ivo opens the chest, without any of it being scripted for them.

### R6.8 Decisions

1. **R6-1. Calling over part of a chartered party costs those called morale,** unless the others are hurt or dead (rooms D18).
2. **R6-2. A chartered party's name is chosen on the run's generator** from a list, not typed by the player.
3. **R6-3. A "long job" for the Wrong Map bonus** is a quest of five days or more.

### R6.9 Pull requests

1. Drill data, the drill run and its report.
2. Twists, supper, and drills changing people.
3. The party exam and charters, with the quick pick.

---

## R7. The Magic Room

**Covers:** MAG-1 to MAG-6, the Wardwork treatment in INF-9, CAR-10 for appraisal. **Staff:** Hester Lune.

### R7.1 What it delivers

Three readings that show what someone's magic is and what came home with them, appraisal of loot before the guild buys or lends it, the wards that keep the room safe and cost money every week, and slower, riskier training for casters.

### R7.2 The readings

| Reading | What happens | What it shows | Cost |
| --- | --- | --- | --- |
| The Font | A hand in the basin. The water answers to study, devotion, nature, blood or a bargain | The casting attribute and true caster class; a latent spark in someone who has never cast | 25 c |
| The Circle | Cast until spent while the Warden breaks their concentration | Arcane rating, reserve (how a long quest's fatigue lands on them), control, wild magic | 20 c |
| The Lantern | The mirror under the cloth | Curses, grave-cold, fey marks, bargain-marks: what came home with them | 20 c |
| Appraisal | An item laid in the circle | What it does, before the guild buys or lends it, and whether it is cursed | 10 c an item |

### R7.3 Simulation

- **Booking.** `send_to_room(id, "magic", "reading", "font" | "circle" | "lantern")`, stamped, takes the Magic Room's booking. `appraise(item_uid)`: stamped, and refused unless the item's `room` is `magic_room` (CAR-10).
- **Consent (MAG-3).** The Font and the Lantern need agreement, by trust, temperament and secrets. Cast sheets gain an optional `refuses_font` with its conditions. A refusal is filed as an answer, and is a `refused_room` event.
- **The Font.** Names the source: study (Intelligence), devotion or nature (Wisdom), blood or song (Charisma), or a bargain. For casters it shows their best class. For non-casters with an optional sheet flag `latent_spark` (Bram), it finds the spark.
- **The Circle.** A run with rounds (`push`, `hold`, `call`). Reads arcane rating, reserve, control, and an optional sheet flag `wild_magic`.
- **The Lantern.** Finds magical conditions at Hester's skill: grave-cold, curses, fey glamour and bargain-marks. Nessa's sheet gains a hidden starting `bargain_mark` condition. Until the threats exist, threat signs come from the hazards of the quests someone has been on (R7-1). A condition found writes `condition_found` with `where: "lantern"` and a matching file template.
- **Appraisal.** Loot in `data/items.json` gains an optional `cursed` and an unknown effect until appraised. Cursed loot lent out gives its carrier a curse.
- **Hester's rules.** Add to `sim/bias.gd`, and to her record, the four from her sheet:
  - `borrowed_power`: every reading on a warlock carries "borrowed; unreliable", and their control on the Circle reads a band low. She trains a warlock only on a stamped request, and then at skill 1. A bargain-mark on the Lantern she writes as a danger, not a finding.
  - `untutored_blood`: on the Font she names a sorcerer's source exactly, then writes it up as a defect, "untutored blood-casting". Their control reads a band low.
  - `collegium`: anyone who studied at the Collegium reads a band high for reserve on the Circle.
  - `folk_working`: druids, clerics and bards she reads fairly, then dismisses in the margin, "folk working; sound enough". This changes no reading.
- **The wards (MAG-4, MAG-5).**
  - Each week the wards cost `wards.weekly_cost`. The desk pays its share (`wards.desk_share` to start); Hester pays the rest from `wards.hester_purse`, which runs dry around month 6 (R7-2).
  - `set_ward_share(copper)`: free, recorded.
  - The wards are paid, not carried; their chalk is drawn from their state (R7-3).
  - With the wards lapsed, accidents (`wards.accident_percent` a reading or training week) are twice as likely and can kill (`wards.lapsed_death_percent`). The new chalk lines fixture halves the accident chance.
- **Caster training (MAG-6).** R5's model in the Magic Room, at `training.magic_factor` of the yard's rate, with accident risk. Hester teaches wizards at her `training_wizards` skill (3) and other casters at `training_other_casters` (1).
- **Wardwork.** Turn on the Wardwork treatment for magical conditions (INF-9), done by Hester.
- **Hester's moves.** Fire the moves her record lists when their events happen: the desk paying the wards in full, the wards lapsing, an accident, a caster she trains improving, a stamped request to train a warlock, a curse she found lifted in time.
- **Event:** `reading_taken` (them `read`, clerk `ordered_reading` when ordered; facts `reading`, what it showed in words; size 2; clerk knows).

### R7.4 Screen

- The Magic Room view shows the basin, the chalk circle and the mirror under its cloth, with Hester. A reading lights a glow under the door.
- Readings are played in the room, with Hester's comments in bubbles; the Circle's moves are on the notepad. Her report, margin and all, is a paper on the desk the next morning.
- **Appraisal.** Carry the item from the desk or a store and lay it in the circle, then seal the appraisal order there.
- **The wards.** The chalk lines are drawn fresh, worn or broken by the wards' state. Hester's chalk ledger hangs on the wall: clicking it shows what the desk and she have paid, and lets the clerk set the desk's share.
- The chit gains "a reading".

### R7.5 Data and tuning

| Key | Start |
| --- | --- |
| `money.font_cost`, `money.circle_cost`, `money.lantern_cost`, `money.appraise_cost` | 25, 20, 20, 10 |
| `wards.weekly_cost`, `wards.desk_share` | 20, 10 |
| `wards.hester_purse` | 240 |
| `wards.accident_percent`, `wards.lapsed_death_percent` | 5, 5 |
| `training.magic_factor` | 0.6 |
| `slot_costs.appraise` | 1 |

New optional cast fields, drafted from `docs/cast/*.md` and marked `"draft": true`: `refuses_font`, `latent_spark`, `wild_magic`, and Nessa's `bargain_mark`.

### R7.6 Tests

- `tests/test_magic_room.gd`: consent and refusal; each reading shows what it should, through Hester's rules with their reasons; the Lantern catches what it should at her skill; caster training.
- `tests/test_wards.gd`: weekly costs; her purse running dry around month 6; accidents doubling and turning deadly when lapsed; the chalk lines fixture.
- `tests/test_appraisal.gd`: refused outside the Magic Room; a cursed item found; a cursed item lent out curses its carrier.

### R7.7 Done when

The Font tells you Isaura is a sorcerer, in Hester's cruel margin. The Lantern finds grave-cold on someone back from the west. The Magic Room has an accident in month 6 unless you pay for the chalk. A cursed item carried from the desk to the circle is found cursed there.

### R7.8 Decisions

1. **R7-1. Until the threats exist, threat signs on the Lantern come from quest hazards** (rooms D17).
2. **R7-2. Hester's purse starts at 240,** so it runs dry around month 6, as her sheet says.
3. **R7-3. The wards are paid, not carried.**
4. **R7-4. The desk's share of the wards is set at Hester's chalk ledger** in the Magic Room.

### R7.9 Pull requests

1. Readings, consent and Hester's rules.
2. Appraisal and curses.
3. The wards, accidents, caster training and Wardwork, with the screen.

---

## R8. The staff as characters

**Covers:** RM-4, RM-5, RM-8, RM-9, and each staff member's story. **Staff:** all five, from the Guild Staff doc.

### R8.1 What it delivers

The five staff become full characters with stories that unfold over a campaign, biases that can break, things to say when you talk to them, and successors drawn from retired adventurers.

### R8.2 Simulation and data

- **Full sheets.** Each `data/staff/<id>.json` gains everything in its tab: at a glance, description, history facts, temperament, attributes, field skills, fighting skills (Jory, Thava), belongings, what moves them as reactions, regard for the cast and the staff, voice, and arc. `docs/staff/<id>.md` holds the tab's text. `tests/test_staff_data.gd` checks each against the other, and that the documents use no em or en dashes.
- **Staff beats.** Widen `Story` and `_beat_holds()` so a beat can belong to a member of staff.
  - New conditions: `room_watched_mornings_at_least`, `mind_eased_at_least`, `bouts_called_right_at_least`, `examined_by`, `visit_number`, `rank_of_at_least` (another person's rank), `flag_of` (another person's flag).
  - New effects: `bias_off`, `add_fixture`, `staff_leave`, `take_on_successor`.
- **Bias breaks.** Each arc's last beat switches its rule off, as the sheets say: Margery's quiet room ends `low_spirits` and gives her mind skill 2; Jory stops `never_call_brave`; Hugh eases `charm_low`; Hester's talk with Nessa ends `borrowed_power` for Nessa alone.
- **Talking to staff (RM-5).** `talk_staff(staff_id)`: free, on a small graph, `data/dialog/staff_talk.json` (greeting, how is the room, any beat waiting, goodbye), until the conversation system's topics are widened to staff (R8-2).
- **Joining the staff (RM-8).** When someone retires from adventuring, by a loss or a story, a successor beat can offer them a post: orderly (Medicine 2 or more) or the D bout's veteran (a martial class, once Jory has been beaten). They become a staff record built from their adventurer data.
- **Beats that wait (R8-1).** Some beats need systems not in the code: Jory as the Silver Ledger's informer (the threats), the Grey Book and promotions (the clerk's rank), Hugh's inquiry and Thava on the panel (inquiries), Thava's Saltmarch question (Maren's reason for leaving is not decided), and Hester's leave for the Waking (the threats). Build them as data with a `waits_for` field, so they stay inert and `GameData.warnings()` lists them.
- **Lark Penhallow.** She returns under the "marked dead walks back in" rules, but she was never on your caseload. Add a path for someone else's dead returning, with no back pay from your desk.

### R8.3 Screen

- **Talk** on a member of staff, in their room, opens bubbles and the notepad there, like anyone else.
- Staff beats are played as scenes in their room, in bubbles.
- A successor appears in their room with their adventurer figure.

### R8.4 Tests

- `tests/test_staff_data.gd`: every sheet against its JSON.
- `tests/test_staff_story.gd`: each arc's beats fire on their conditions; bias breaks switch the right rule off for the right people; waiting beats stay inert and are listed as warnings; a successor's record is built.
- `tests/test_staff_talk.gd`: the graph, and a waiting beat offered in talk.

### R8.5 Done when

Across a played campaign: Sister Thole's hand is seen on the third morning you watch the Infirmary; Jory tells you about Ned at the Bull after you call one of his bouts rightly; Hester offers Linna patronage when she reaches C.

### R8.6 Decisions

1. **R8-1. Staff beats that need missing systems are written as data with `waits_for`** and stay inert (rooms D20).
2. **R8-2. Talking to staff uses a small graph of its own** until the conversation system's topics are widened to staff.

### R8.7 Pull requests

1. Staff data and documents.
2. Staff beats and bias breaks.
3. Staff talk and successors.

---

## L7. Your room

**Covers:** OWN-1 to OWN-8, CAR-11. **Simulation:** rent and food, furnishings. Can be built at any point after L6.

### L7.1 What it delivers

Stairs at the end of the hallway lead to the clerk's room. Going to bed ends the day, rent and food are paid there, and the room can be furnished.

### L7.2 Simulation

- **Living costs (L7-1).**
  - Tuning `living.rent_per_week` (6) and `living.food_per_week` (4), in copper, due on the last day of each week. The values are small because the clerk's commission is small; David should set them.
  - `pay_living()`: free, recorded. Pays what is due from the purse.
  - At the end of the due day, anything unpaid is taken from the purse if it covers it. If it does not, the purse goes to nothing, the shortfall is added to `arrears`, and a notice says so.
  - `view()` gains `"living": {"due", "due_day", "arrears"}`.
  - Being put out for arrears is a fail state in the design, not built here (L7-2). `arrears` is the figure it will read.
- **Furnishings (L7-3).** New `data/furnishings.json`: about eight pieces to start (a rug, a lamp, a chair, a picture, a shelf of books, a quilt, a plant, a washstand), each with a name, a price, a description, and the kind of tradesperson who sells it.
  - A visiting tradesperson's stock gains up to two furnishings of their kind, chosen on the visit's own generator.
  - `buy_furnishing(trader_id, furnishing_id)`: recorded, paid from the purse, and it uses no time slot, since it is the clerk's own shopping. Refused if the purse cannot cover it.
  - Owned furnishings are a list in the simulation, each with a `room` like any item, starting at `desk`. `move_item` works on them.
  - Furnishings have no effect on anything (OWN-8).

### L7.3 The screen

- **The stairs** in the hallway open. New `ui/views/own_room_view.gd` on `RoomView`: a small room with a bed, a strongbox by the door, a window, a shelf, and marked spots on the floor and walls for furnishings.
- **Bed.** Clicking it asks "Turn in for the night?" and calls `end_day()`. The night passes as the hall's dusk does now, and the morning starts at the desk (OWN-3). The candle snuffer stays as the fast path (OWN-2).
- **Strongbox.** Shows the purse, what is due and when, and any arrears, with a Pay button. A paper on the door says the same in a line.
- **Buying.** Furnishings appear on a tradesperson's bill under their own heading, priced against the purse, and are bought with a black button, not the seal.
- **Carrying up.** A bought furnishing lands on the desk, is carried like anything else (the larger ones take both hands), and is put down on a spot in the room. `Layout.furnishings` keeps the spot.
- **The shelf (OWN-4)** shows the letters the clerk has been sent, if the simulation keeps any the screen can list. If not, it is drawn empty and nothing is added to the simulation for it (L7-4).
- **The window** shows the season from the calendar's month.

### L7.4 Tests

- `tests/test_living.gd`: what is due and when; paying early; the automatic charge; arrears and the notice; replay.
- `tests/test_furnishings.gd`: data checks; stock on a visit; buying from the purse without a slot; refusal when short; carrying up; no effect on any other value.
- `tests/test_own_room.gd`: the bed ends the day and the next day starts at the desk; the strongbox figures match the view; furnishings stay where they were put after a refresh.
- `tests/test_layout.gd` now shuffles furnishings.

### L7.5 Done when

At the end of a day, press the arrow, climb the stairs, pay the week's rent at the strongbox, set down a rug you bought that morning, and go to bed. The next morning you are at the desk.

### L7.6 Decisions

1. **L7-1. Rent and food are a weekly charge on the purse,** 6 and 4 copper to start, paid at the strongbox or taken at the end of the due day.
2. **L7-2. Being put out for arrears is not built here.** The arrears figure is kept for it.
3. **L7-3. Furnishings are bought from the purse on a tradesperson's bill without a time slot,** and do nothing but look well.
4. **L7-4. The keepsake shelf shows only what the simulation already keeps.**

### L7.7 Pull requests

1. Living costs.
2. Furnishings.
3. The room.

---

## Part 3. Reference

### 3.1 New player actions, by phase

| Phase | Action | Stamped | Notes |
| --- | --- | --- | --- |
| L4 | `pin_quest(quest_id)`, `take_down(quest_id)` | No | |
| L5 | `offer(quest_id, member_ids, kit_uids)` | No | `dispatch` now needs an accepted offer |
| L6 | `move_item(uid, room)` | No | |
| R3 | `look_in(room)` | No | |
| R3 | `send_to_room(adventurer_id, room, purpose, arg)` | Yes | Purposes: `day` (R3), `test` (R4), `train` (R5), `reading` (R7) |
| R3 | `buy_fixture(fixture_id)` | Yes | Desk budget |
| R6 | `order_drill(drill_id, member_ids)`, `order_party_exam(member_ids)` | Yes | |
| R6 | `watch_supper(member_ids)` | No | |
| R7 | `appraise(item_uid)` | Yes | Item must be in the Magic Room |
| R7 | `set_ward_share(copper)` | No | |
| R8 | `talk_staff(staff_id)` | No | |
| L7 | `pay_living()`, `buy_furnishing(trader_id, furnishing_id)` | No | Purse |

Each stamped action has a `slot_costs` key, 1 to start.

### 3.2 Events, by phase

Each new type needs `EventLog.TYPES`, appraisals and an opener (Part 1.1, rule 8). Staff go in facts (G2).

| Phase | Event | People and parts | Facts | Size | Clerk knows |
| --- | --- | --- | --- | --- | --- |
| L5 | `condition_found` (exists), `where: "desk"` | As today | As today | As today | Yes |
| R3 | `sent_to_room` | them `sent`, clerk `sent_them` | `room`, `purpose` | 1 | Yes |
| R3 | `refused_room` | them `refused`, clerk `was_refused` | `room`, `purpose`, `reason` | 1 | Yes |
| R4 | `attribute_tested` | them `tested`, clerk `ordered_test` when ordered | `attribute`, `band`, `reasons`, `format` | 1 | Yes |
| R4 | `condition_found` (exists), `where: "test"` | them `found` | As today | By severity | Yes |
| R5 | `trained_week` | them `trained`, partner `sparred` | `focus`, instructor | 1 | Through the yard log |
| R6 | `drill_run` | members `drilled` | `drill`, the report's headings | 1 | Yes |
| R6 | `chartered` | members `chartered` | `name`, `rank` | 3 | Yes |
| R7 | `reading_taken` | them `read`, clerk `ordered_reading` when ordered | `reading`, what it showed | 2 | Yes |
| R7 | `condition_found` (exists), `where: "lantern"` | them `found` | As today | By severity | Yes |

### 3.3 New reactions

| Phase | Reaction | When | Read through |
| --- | --- | --- | --- |
| R3 | `sent_to_infirmary_unasked` | The clerk orders an assessment or treatment for someone who did not ask | Discipline 75 or more takes it as care; high Ambition with low Discipline as distrust |
| R4 | `tested_often` | The third test in 14 days | As above |
| R4 | Telling a result straight, softened, or kept on file | After a report | The existing `rating_explained`, or new entries |

### 3.4 Files added and removed, by phase

| Phase | New | Removed |
| --- | --- | --- |
| L1 | `ui/views/view_manager.gd`, `ui/views/view.gd`, `ui/views/desk_view.gd`, `ui/desk/desk_object.gd`, `ui/desk/tracking_book.gd`, `ui/desk/day_book.gd`, `ui/option_tags.gd`, `ui/art/desk_art.gd`, `ui/window_fit.gd`, `ui/settings.gd` | `ui/top_bar.gd`, `ui/intake_panel.gd` |
| L2 | `ui/desk/desk_paper.gd`, `ui/bubbles.gd`, `ui/desk/notepad.gd`, `ui/views/moves.gd`, `ui/views/shelf_view.gd`, `ui/art/shelf_art.gd`, `ui/layout.gd` | `ui/overheard_dialog.gd` |
| L3 | `ui/desk/stamp_rack.gd`, `ui/stamp_hand.gd` | |
| L4 | `ui/views/board_view.gd`, `ui/hands.gd` | `ui/board_panel.gd` |
| L5 | The dispatch and search forms as desk papers | `ui/dispatch_dialog.gd`, `ui/search_dialog.gd` |
| L6 | `ui/views/hallway_view.gd`, `ui/art/hallway_art.gd`, `ui/views/room_view.gd`, `ui/views/store_view.gd`, `ui/art/item_art.gd` | |
| R3 | `ui/views/rooms/*.gd`, `ui/art/room_art.gd`, `data/fixtures.json` | `ui/infirmary_dialog.gd`, `ui/exam_dialog.gd` |
| R4 | `data/tests.json` | |
| R6 | `data/drills.json`, `data/charter_names.json` | |
| R8 | `data/dialog/staff_talk.json`, `docs/staff/*.md` | |
| L7 | `data/furnishings.json`, `ui/views/own_room_view.gd` | |

### 3.5 Not in this plan

Designed, but with no build plan yet. Each needs its own plan when its time comes.

- **The rest of the conversation system** (`conversation-system-requirements.md`, ORD-2): stage 3, gossip, rumour and the clerk's reputation; stage 4, lies, dodges and misremembering; stage 5, the town and downtime, which replaces R3's daily places; stage 6, friendship and romance with the clerk; stage 7, typed conversation; stage 8, generated adventurers at full depth. Stage 3 is mostly simulation and fits the simulation track in 0.4.
- **The clerk's progression:** rank and promotions (which change who the clerk may examine), the quota and commission scaling with rank, and the three backgrounds.
- **Ways to lose:** fired for missed quotas, unable to pay rent and food (L7 keeps the arrears figure for it), the guild shut down, jailed for deaths. And inquiries, which read the inquiry record and the files.
- **The threats:** nine per run, each a string of quests ending in a three-party final quest; and the endings and post-game. Several staff beats wait on them (R8).
- **Scale:** a campaign of a year in place of six months, a caseload cap of about twenty with a profit target, and coworkers in the social simulation who book rooms, poach and hand off adventurers.
- **The guild master's office** (GMO-2). Its door is shut until then.

### 3.6 Open questions for David

None blocks a phase; each has a default.

1. **The order** (G1). The alternative is rooms work sooner on stand-in screens, building each room's screen twice.
2. **Your screen** (WIN-3): its resolution, and whether display scaling is on. L1's rule picks the size, but the smallest size should be checked on your screen.
3. **Seniority weights** for examiner seats: quests completed most, then years before joining, then weeks in the guild?
4. **Visit length:** five days, up to fifteen seats a season?
5. **Maren's reason for leaving Saltmarch:** the guildmaster selling passes?
6. **Is Jory always the Silver Ledger's informer** when that threat is drawn?
7. **Does Hugh's Grey Book count toward the clerk's promotions?**
8. **Names:** the coworker Odo Fenn and the adventurer Odo Pell share a first name, and the client Hester Pike shares Hester Lune's first name and Dunmore Pike's surname. Rename any?
9. **May someone sit, or be nominated for, an exam more than one rank above their file?** The code allows it, and the danger table prices it.
10. **Prices:** the fixtures in R3, and rent and food in L7.
11. **Draft content:** every line and sheet field marked `draft` is waiting for review.

### 3.7 Done when

- Every phase is merged, every test passes headless, and the README's status table lists them.
- A random six-month campaign runs without errors. Through L3 its report matches the base's for the same seed. From L4 on it differs only where a phase changes a rule: pinning, free offers, item rooms, daily places and bookings, tests, training, drills, the wards, and living costs.
- The layout test still shows that shuffling every position changes nothing in the simulation.
- Played by hand, a whole day without a top bar, a front-desk card, a red button or a dialog floating over the hall:
  - wake at the desk;
  - see a client at the counter, stamp the posting form and pin the slip;
  - call a party over, offer the job and seal the form;
  - debrief a returning party and carry their kit back to the Armoury;
  - examine someone in the Cellar;
  - sit with someone in the Infirmary;
  - send someone to the yard and watch them train;
  - have the Lantern read on someone back from the west;
  - climb the stairs, pay the rent and go to bed.
