# Layout Build Plan: Stages 1 to 7

30 November 2026. For Claude Code sessions working in `Dewerwork/guild_game`.

This plan turns `layout-requirements.md` (draft 4) into seven build stages. Requirement IDs in brackets, such as (BRD-5), point at that document. Stage 1 has its own brief, `layout-stage-1-build-brief.md`, which stands as written; this plan summarises it and covers stages 2 to 7 in full. Where the requirements left a detail open, or the code lacks something the design assumes, this plan decides it and lists the decision in section 13 as D1, D2 and so on, so David can overrule it before or during the build.

---

## 1. How to work through this plan

- Build one stage at a time, in order. Each stage ends playable, with every old and new test passing headless and the README current. Section 14 suggests pull requests.
- At the start of a stage, read its section here, the requirement IDs it lists, section 4 (shared pieces), and the README.
- Stages 4, 5, 6 and 7 change the simulation. Stages 1, 2 and 3 do not, apart from one read-only view function in stage 2. If a stage that should not touch `sim/` seems to need to, stop and ask David.
- When a stage changes one of the decisions in section 13, say so in the pull request and in "Rules the brief left open" in the README.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at commit `333cc0b` (pull request #10). 44 test scripts, 448 tests.
- **Other work in flight:** the rooms build plan and the conversation stage briefs. Section 12 says how each meets this plan. In short: this plan owns how the screen is laid out and how things are clicked, carried and stamped; those plans own what the rooms and conversations do.
- **Not in the code yet,** though this plan touches them: rent and food, a save file, any room other than the hall, the clerk's rank, and the guild master. Section 13 says what this plan does about each.

## 3. House rules this work must keep

From the existing code and README. Breaking any of them is a bug.

1. `sim/` stays plain GDScript with no nodes, testable headless.
2. Every player action is a method on `Simulation`, listed in `ACTIONS`, recorded with `_record()`, and replayed through `apply_action()`. Stamped actions spend their slot through `_stamp()`.
3. New randomness uses a generator of its own, seeded from the simulation seed and a key. It never draws from the main generator.
4. The screen reads only the view functions. None may hold a hidden value. F3 alone reads `debug_view()`.
5. What the player is offered may depend only on what the clerk knows (CON-3).
6. Content lives in `data/`, checked by `GameData.validate()` and `test_data.gd`. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`.
7. The screen is built in code and the art painted in `ui/art/`, the same every time for the same inputs.
8. Looks are never read by a rule (SIM-1). Section 4.1.
9. Every paper passes the fit test from stage 1 (`tests/test_ui_fit.gd`). Each stage adds its new papers and views to that test.
10. Every repeated move has a fast path (CON-6, SCR-7).
11. Tests are GUT tests run headless. Read the totals; do not trust the exit code.
12. Design documents use no em or en dashes.

## 4. Shared pieces

Built once, in the stage that first needs them, and widened later.

### 4.1 The layout record (stage 3 onward; SIM-1, SIM-2)

- New file `ui/layout.gd`, class `Layout`. It holds everything that is only looks:

| Key | Holds | First used |
| --- | --- | --- |
| `stamps` | Paper key to a list of `{stamp, x, y, tilt}` | Stage 3 |
| `folders` | Section name to an ordered list of file ids | Stage 2 (order only; start it then) |
| `slips` | Quest id to `{x, y, tilt, pin, order, state}`; `state` is live, lapsed or taken | Stage 4 |
| `items` | Armoury uid to `{spot, slot}` within its room | Stage 6 |
| `labels` | Shelf id to text | Stage 6 |
| `furnishings` | Furnishing id to `{spot}` | Stage 7 |

- `Main` owns one `Layout` beside the simulation. It has `to_dict()` and `from_dict()`. The game has no save file today (D1); when it gains one, the layout rides in it beside the snapshot.
- **Defaults.** Anything without an entry gets a place worked out from its id (a hash, never a random draw), so the random player, tests and a first-time player all see a sensible layout without placing anything.
- **The rule.** Nothing under `sim/` may import, read or be passed a `Layout`. `tests/test_layout.gd` plays a fixed month twice, once with every layout entry shuffled, and asserts the two snapshots are equal.

### 4.2 Moves between views (stage 2 onward; SCR-5 to SCR-7, VIS-2, VIS-3)

- Stage 1's `ViewManager.go(id, how)` accepts a move name and cuts. New file `ui/views/moves.gd` builds the real ones as they are needed:

| Move | Used by | Stage | How it is drawn |
| --- | --- | --- | --- |
| `tilt_down` | Desk to the shelf | 2 | Both views slide up; the desk edge passes last |
| `push_in` | Desk to the board | 4 | The hall scales up about the board until the board view matches it, then swaps |
| `swing` | Desk to the hallway | 6 | The desk view slides off sideways while the hallway slides on, back layers slower than front |
| `walk` | Hallway to a door | 6 | The hallway scales up about the door with a two-pixel bob |
| `door` | Through a door | 6 | Three painted frames of the door opening, then the room |

- Each view is painted as back, middle and front layers so a move can slide them at different speeds. Durations live in one table in `moves.gd`: none over 0.5 seconds, and desk to inside a room no more than 1.5 in all.
- Clicks are blocked during a move. Holding Shift, or the `views/skip_moves` setting, turns every move into a cut. Tests set the skip.
- Esc always steps toward the desk through each view's `back_to`.

### 4.3 Papers on the desk (stage 2; DSK-4, DSK-5, replacing stage 1's D1)

- New base `ui/desk/desk_paper.gd` beside `Modal`. A desk paper lies on the desk top, in the clear middle, with the hall still in view above it. It keeps the heading, scrolling middle and fixed foot from stage 1, and is at most 1,000 wide and 400 tall.
- **Lift.** Tab, or a click on the paper's top edge, lifts the paper to full height (up to 680) over the hall for reading, and puts it back. Long papers are still read with the scroll bar either way.
- One paper is open at a time, except that a file can lie beside a form. Then each takes half the width.
- Move a dialog from `Modal` to `DeskPaper` in the stage that needs the hall visible behind it. Notices, summaries and the F3 overlay stay as `Modal`.

### 4.4 The counter (stage 2; CTR-8)

- `HallScene` gains named places at the counter: one **talking spot** in the middle and waiting places to either side. A figure at the talking spot is drawn at the counter scale the hall already uses for returned parties.
- New file `ui/bubbles.gd`: speech bubbles with a tail, placed to the right of whoever speaks (to the left when they stand near the right edge), at most 380 wide, wrapping, always inside the picture. The last three stay; older ones fade. The clerk's own lines rise from the desk edge in a second colour.
- Used by every conversation from stage 2 on, and by rooms later.

### 4.5 Hands (stage 4 for slips, stage 6 for things; CAR-8)

- New file `ui/hands.gd`, owned by `Main` and drawn above every view at the bottom corners. Two hands. Each holds one slip or one thing; the crate (stage 6) fills both and holds many.
- What is held stays held across views. Esc with something in hand does not drop it.
- Holding something is not simulation state. A held thing still counts as being wherever it was picked up until it is put down.

---

## 5. Stage 1: The window, scrolling and the desk

**Covers:** WIN-1 to WIN-6, SCL-1 to SCL-8, SCR-1, SCR-3, DSK-1 to DSK-6, MNU-1, MNU-2, MNU-4, SIM-7. **Brief:** `layout-stage-1-build-brief.md`.

It delivers a window that always fits the screen, scroll bars on every paper with a test that proves it, desk objects in place of the top bar and panels, option tags in place of the front-desk cards, and the view manager with one view. No rule changes.

Stage 1 leaves these stand-ins, which later stages remove: papers open as dialogs over the screen (stage 2), Talk opens the file's chat (stage 2), red buttons (stage 3), the board on the partition (stage 4), the ticking dispatch form (stage 5), the stock ledger as the only way into the stores (stage 6), and the candle snuffer as the only way to end the day (stage 7).

---

## 6. Stage 2: The counter and the shelf

**Covers:** CTR-1 to CTR-12, CTR-14, FIL-1 to FIL-9, DSK-4, 4.2 (`tilt_down`), 4.3 and 4.4. **Simulation:** one new view function.

### 6.1 What it delivers

- Talk has the adventurer walk to the counter. They speak in bubbles; the clerk picks topics on a notepad on the desk.
- Clients, applicants, returned parties and tradespeople are dealt with the same way, with their form, sheet or bill lying on the desk.
- File tilts the view down to a shelf under the desk, pulls the folder, and lays it open on the desk. The down arrow browses every file the clerk holds.

### 6.2 Talking at the counter

- **Walking over.** Choosing Talk calls `sim.talk()` as now, then walks the figure from their seat to the talking spot with `HallPerson.walk_to`. The first bubble waits for them to arrive, unless moves are skipped.
- **The notepad.** New `ui/desk/notepad.gd`, a desk object that opens when a conversation starts. Page one holds what the lower half of `ConversationView` holds today: topics under their headings, "Others...", the Warm, Businesslike and Pressing tabs, numbered written choices, and keys 1 to 9. Page two is the whole transcript, scrolling. Split `ConversationView` into these two parts; do not write the logic twice.
- **Bubbles** show each new line (4.4). Asides and any markers arrive in the line's text as now and need no special handling (CTR-7).
- **Recall.** Clicking a bubble or a transcript line calls the existing recall, shown as a small paper beside the notepad.
- **Ending.** "That is all" on the notepad, Esc, or their patience running out sends them back to their seat (CTR-9). Their parting line is the last bubble.
- **Coming up on their own.** Someone whose view row says they want a word walks to a waiting place at the counter in the morning (CTR-10). The speech mark goes.
- **The file beside the talk.** With someone at the counter, the File tag lays their folder on the desk without ending the talk (CTR-6). Remove the chat from `ui/file_dialog.gd`; the notes box stays, and typing in it never triggers number-key choices.
- **In a room** (CTR-12) and **calling people in from rooms** (CTR-11) arrive with the rooms themselves. Build the notepad and bubbles so a room view can use them unchanged.
- **Overheard talk and seating by friendship** (CTR-13) wait for conversation stage 2, which makes the exchanges. When it lands, its overheard lines use `ui/bubbles.gd` at table scale.

### 6.3 The other counter dealings (CTR-14)

Move each to the counter view, one at a time, keeping every handler in `Main`:

| Dealing | Person at the talking spot | On the desk |
| --- | --- | --- |
| Seeing a client | The client | The posting form as a `DeskPaper` |
| Seeing an applicant | The applicant | The sign-up form |
| Answering a request or a story beat | The adventurer | Their file, if asked for |
| A debrief | The party, side by side; the tail points at the speaker | The debrief sheet; the loot list and haggle bar on it |
| A trade | The tradesperson | The bill of sale, with the haggle bar |

The mood words (Patient, Restless; Easy, Prickly) show under the person's name tag.

### 6.4 The shelf

- **View function.** New `Simulation.files_view() -> Array[Dictionary]`: one row per file the clerk holds, `{id, name, section, class_on_file, rank_on_file}`, where `section` is `roster`, `away` or `closed`. It holds only what the file itself shows.
- **Closed files (D2).** Check what happens today to someone marked dead or who leaves. If their `Adventurer` is dropped, keep it in a new `closed` list so `adventurer_view()` still works for them, and include that list in `snapshot()`. This is the one simulation change in this stage; it changes no outcome.
- **The view.** New `ui/views/shelf_view.gd`, reached by `tilt_down`: three shelves labelled On the roster, Away and Closed, folder spines with names, painted by a new `ui/art/shelf_art.gd`. More folders than a shelf shows scroll sideways with a bar (SCL-7).
- **Pulling a file.** Choosing File on a person tilts down, slides their folder out, and tilts back with it open on the desk. With moves skipped it simply opens. The down arrow at the desk goes to the shelf with nothing chosen; clicking a spine pulls it.
- **Putting it away.** Closing a folder returns it by itself (FIL-5).
- **Order.** Folders can be dragged within a shelf; the order is kept in `Layout.folders` (start the class now, with this one key).
- **New and closed.** A sign-up shows the new folder sliding onto the roster shelf. Marking dead shows the folder moving to Closed, and a return from the dead shows it moving back (FIL-6, FIL-7). These play once, after the stamp, and are skipped with moves.
- A drawer on the shelf view is drawn now and opens in stage 3.

### 6.5 Tests

- `tests/test_counter.gd`: Talk walks them over and back; bubbles stay in the picture at every counter place; three stay and older ones go; the tail follows the speaker in a debrief; patience running out sends them back.
- `tests/test_notepad.gd`: topics, tabs and number keys behave as the old chat did; the transcript page holds every line; recall opens from a bubble.
- `tests/test_shelf.gd`: every file is on the right shelf; a closed file opens; File on a person and the down arrow both reach it; order survives a refresh.
- `tests/test_files.gd`: `files_view()` holds nothing hidden.
- Rewrite `test_ui_talk.gd` and the interview, sign-up, debrief and trade parts of `test_ui.gd` and `test_ui_counter.gd` for the counter. Add the notepad, each desk paper and the shelf to `test_ui_fit.gd`.

### 6.6 Done when

Played by hand: click Hal, choose Talk, and he walks over and answers in bubbles while you pick topics on the pad. Choose File and his folder is open beside the pad; you write a note; he runs out of patience and goes back to his seat. Press the down arrow and pull the file of someone who is away.

---

## 7. Stage 3: Stamping by hand

**Covers:** STP-1 to STP-10, 4.1. **Simulation:** none.

### 7.1 What it delivers

Every red button is gone. Stamps are picked up and pressed on paper.

### 7.2 How

- **The rack.** New desk object `ui/desk/stamp_rack.gd`: the guild seal and the seven rank stamps, F to S. The drawer on the shelf view holds Missing and Deceased (STP-6).
- **Holding a stamp.** New `ui/stamp_hand.gd`: clicking a stamp picks it up and it follows the pointer; a right click or Esc puts it back. It is separate from `ui/hands.gd`, so a slip can be held at the same time.
- **Papers that take a stamp.** A paper declares `takes: Array[String]` and `stamped(stamp, at)`. A press anywhere on such a paper counts; the paper shows a faint box where a stamp is expected (STP-3). A press on a paper that does not take that stamp does nothing and makes a dull sound.
- **What each press does.** The same `Main` handlers and simulation calls as the buttons they replace:

| Paper | Stamp | Calls |
| --- | --- | --- |
| Posting form | A rank stamp | `set_form(quest, "rank", ...)`, free |
| Posting form | The seal | `post_quest` |
| Sign-up form | A rank stamp | `set_sign_up(..., "rank", ...)`, free |
| Sign-up form | The seal | `sign_up` |
| Adventurer file | A rank stamp | `set_file`, free, as the drop-down does now (the drop-down goes) |
| Dispatch form | The seal | `dispatch` |
| Blank debrief sheet | The seal | `debrief`. Today the slot is spent when the debrief opens, so the seal opens it (D3) |
| Bill of sale | The seal | `trade` |
| Search order | The seal | `send_search` |
| A tracking book row | Missing, then Deceased | `mark_missing`, `mark_dead` |
| Rank test in the file and at sign-up, while it exists | The seal | `rank_test` |

- **The mark.** `StampMark` lands where the press was, with the word it uses today (POSTED, SIGNED and so on). Marks on papers that last (slips, files, tracking rows) are kept in `Layout.stamps` and redrawn when the paper is opened again.
- **No slots left** (STP-8). The ink pad on the rack looks dry, the seal leaves a faint ring and no action happens, and the message slip says why. The rank stamps still work.
- **The seal on a cord** (STP-9). The seal is also offered in a corner of every room view. Nothing uses it there until the rooms have orders to stamp.
- **Fast path** (STP-10). Setting `stamps/key`, off by default: Enter presses the right stamp in the paper's box.
- **Tags.** A tag that used to stamp (Debrief) now opens its paper for free and is in black ink.

### 7.3 Tests

- `tests/test_stamping.gd`: each row of the table; a wrong stamp does nothing; a press off the paper does nothing; the mark is where the press was and is still there on reopening; the dry pad with no slots; the fast-path key; Deceased is reachable only through the drawer.
- A check in `test_ui.gd` that no button in red ink is left anywhere on screen.
- Rewrite "a stamp mark shows before the form closes" and "buttons that stamp switch off when the slots run out" for the rack.

### 7.4 Done when

Played by hand: see a client, press the D stamp and then the seal on the form; open the tracking book, fetch Missing from the drawer and press it on an overdue row; with the candles all out, the seal leaves no mark.

---

## 8. Stage 4: The quest board

**Covers:** BRD-1 to BRD-13, 4.2 (`push_in`), 4.5. **Simulation:** `pin_quest`, `take_down`, and where a posted quest sits.

### 8.1 What it delivers

A stamped slip comes to the desk. The player carries it to the board and pins it where they like. Slips overlap, can be moved, and come down again.

### 8.2 Simulation (SIM-3, BRD-4, BRD-5)

- New list `desk_slips: Array[String]`: quests that are posted but not pinned.
- `post_quest` puts the quest in `desk_slips`, not `board`.
- `pin_quest(quest_id)`: free, recorded. Moves it from `desk_slips` to `board`.
- `take_down(quest_id)`: free, recorded. Moves it from `board` to `desk_slips`.
- Everything that reads `board` to decide what adventurers can ask for keeps reading `board`, so an unpinned slip cannot be asked for.
- `dispatch` accepts a quest in either list (D4), since stage 5 dispatches from the desk.
- Deadlines, complaints and lapsing treat both lists alike.
- `view()` gains `"desk_slips"`, shaped like the board's rows. Both lists go in `snapshot()`.
- `tools/random_player.gd` pins straight after posting (SIM-6). Add `Helpers.post_and_pin()` and use it in the tests that post and then expect the board.

### 8.3 The screen

- **The slip.** After the seal lands on a posting form, the form folds into a slip in the tray of slips on the desk. Clicking it puts it in a hand.
- **The board view.** New `ui/views/board_view.gd`, reached by clicking the board in the hall (`push_in`). A cork board about 1,100 by 600 with a notices corner. `ui/board_panel.gd` is deleted.
- **Pinning.** With a slip in hand, a click on the cork pins it there and calls `pin_quest`. The slip gets a tilt of up to four degrees either way, worked out from its id.
- **Moving and stacking** (BRD-6). Drag to move. A dropped slip goes on top. A right click sends it to the back. Slips stay wholly on the cork.
- **Reading** (BRD-7). Hovering lifts a slip to the front for as long as the pointer is on it and shows the whole slip, as today's hover text does. The rating stamp shows on the slip in red.
- **Pins** (BRD-8). A tin of five pin colours by the board; clicking a pin steps through them.
- **Taking down** (BRD-10). A click on a pinned slip offers Take down. It goes to a hand and `take_down` is called. Back at the desk it sits in the slip tray, where clicking it offers Dispatch (the existing form, until stage 5) and Pin it back.
- **After dispatch.** The slip shows clipped beside its party's row in the tracking book. When the debrief is filed it goes onto a spike on the desk; the spike shows this week's slips and is cleared at the week's summary.
- **Lapsed slips** (BRD-11). When a quest leaves the simulation's board without being dispatched, its entry in `Layout.slips` turns to `lapsed`: drawn grey, still movable, taken down into a basket. This is looks only.
- **The small board** (BRD-9). The board in the hall view is drawn from `Layout.slips` at hall scale: coloured rectangles in the same places and order.
- **Adventurers at the board** (BRD-12). Someone asking for a named quest walks to the board, the slip leaves its place (marked `taken`, place remembered), and they carry it to the counter. Yes leads to dispatch. No walks them back to pin it where it was.
- **Notices** (BRD-13). `BoardView.add_notice(id, title, text)` pins a paper in the notices corner, movable like a slip. The rooms plan calls it for the examiner's visit, the seat list and charter names.

### 8.4 Tests

- `tests/test_pinning.gd` (simulation): a posted quest is not on the board until pinned; it cannot be asked for meanwhile; it can still be dispatched; taking down and pinning back; deadlines run either way; replay.
- `tests/test_board_view.gd`: pinning from a hand; overlap and order; send to back; hover lift; slips stay on the cork; lapsed slips go grey and can be binned; the small board matches; an adventurer takes a slip and pins it back.
- `tests/test_layout.gd` from 4.1 now shuffles slips.

### 8.5 Done when

Played by hand: post three quests, carry the slips to the board and pin them overlapping; move one, send one to the back, read the buried one by hovering; take one down and dispatch it; watch someone walk to the board and bring you a slip.

---

## 9. Stage 5: Dispatch in person

**Covers:** DSP-1 to DSP-9, SIM-4. **Simulation:** `offer`, and refusals leave `dispatch`.

### 9.1 What it delivers

A party is called to the counter, offered the job for free, and sent only if everyone agrees.

### 9.2 Simulation

- `offer(quest_id, member_ids, kit_uids)`: free, recorded, in `ACTIONS`. It runs the same checks `dispatch` runs today (the quest is posted, the party size, each member available, the kit) and then asks each member, using the refusal rules `dispatch` uses now (`_refusal_line` and whatever feeds it).
- It returns `{"answers": [{"id", "agrees", "line"}], "all_agree": bool}` and stores the result in `offers`, keyed by quest.
- **An answer holds for the day** (DSP-8). Keep each answer under the day, the quest, the member, and the sorted ids of the others asked with them. Asking again with the same company returns the stored answer and line. If the refusal rule draws any random number, draw it from a generator seeded from those same four things, never the main one.
- **Refusing is remembered once** (DSP-9). Whatever a refusal does today to morale, memory and the event log happens the first time that person refuses that quest on that day, and not again for a repeated ask.
- `dispatch` no longer asks anyone. It goes through only if today's stored offer for that quest covers exactly these members and kit and everyone agreed; otherwise it is refused with "Ask them first." and spends no slot. It spends its slot as now when it goes through.
- Someone who came asking for that quest agrees without being asked (DSP-4).
- Update the README: a refusal no longer costs a time slot (DSP-3).

### 9.3 The screen

- **Call over.** With a slip from the tray laid in the middle of the desk, the tags on anyone in the hall gain Call over. They walk to the counter, up to four across (4.4). Send back on their tag returns them (DSP-5).
- **The form.** The dispatch form is a `DeskPaper` under the slip. It lists whoever stands at the counter, with a kit tick list beside each, one piece each as now.
- **Offer the job.** A black button on the form calls `offer`. Each answer appears as a bubble, in turn, and a tick or a cross is written by each name. Changing who is at the counter or the kit clears the marks.
- **The seal** takes on the form only when every name has a tick (DSP-7).
- **Leaving.** The party walks out by the front door. From stage 6 they go by way of the hallway first.
- **Searches** (DSP-6). From a tracking book row, Send after them lays a search order on the desk; the runner or rescue party is called over the same way and the order sealed. Searchers are not asked, as now.
- `ui/dispatch_dialog.gd` and `ui/search_dialog.gd` are replaced. The F3 fit preview moves to the new form.

### 9.4 Tests

- `tests/test_offer.gd`: answers match what `dispatch` used to decide; the same ask gives the same answer and line all day; a different companion can change it; a new day asks afresh; the effects of a refusal land once; `dispatch` without an accepted offer is refused and costs nothing; a requester agrees unasked; replay; asking never changes a quest's outcome roll.
- `tests/test_dispatch_counter.gd`: calling over and sending back; the form follows the counter; ticks and crosses; the seal refuses until all agree; the party walks out.
- Rewrite the dispatch and refusal cases in `test_ui.gd`, `test_behaviour.gd` and `test_work_requests.gd`. The random player offers before each dispatch.

### 9.5 Done when

Played by hand: take a slip down, call over three people, tick a shield for one, and offer. One refuses and says why; asking again gets the same words. Send them back, call someone else, offer, and seal the form. Eight candles are still eight until the seal lands.

---

## 10. Stage 6: The hallway, the stores and carrying

**Covers:** SCR-4, SCR-7, SCR-8, HAL-1 to HAL-8, ROM-1, ROM-2, ROM-4, ROM-6, ROM-7, ARM-1 to ARM-6, CAR-1 to CAR-10, SIM-5, SIM-9, 4.2 (`swing`, `walk`, `door`), 4.5. **Simulation:** a room on each item, and `move_item`.

### 10.1 What it delivers

The left or right arrow turns to a hallway of doors. The Armoury and the Cellar are rooms the player walks into and arranges. Bought goods and returned kit land on the desk and counter and are carried away by hand.

### 10.2 Simulation

- Each armoury entry gains `"room"`: `desk`, `counter`, `armoury`, `cellar`, `magic_room`, `infirmary` or `own_room` (SIM-9).
- Starting stock: gear and consumables in `armoury`, loot in `cellar` (D5).
- Goods from a signed bill and loot bought at a debrief get `desk` (CAR-5).
- Gear coming back with a party gets `counter` when the party's debrief opens (CAR-6). Today it is simply marked as back in store.
- `move_item(uid, room)`: free, recorded. Refused for something lent or lost.
- **No rule reads `room`** except the two the rooms plan adds later: `appraise` needs `magic_room` and `fit_limb` needs `infirmary` (CAR-10). In particular the dispatch form offers kit from any room (CAR-4), and a tradesperson buys from any room (CAR-7).
- `armoury_view()` rows gain `room`. The stock ledger shows it in a new column.

### 10.3 The hallway

- New `ui/views/hallway_view.gd` and `ui/art/hallway_art.gd`: one view looking down the hall, four doors a side and stairs at the end (HAL-4), each door with a hanging painted sign and its name on hover.
- Left or right arrow at the desk goes there (`swing`); Esc or the down arrow comes back.
- Clicking a door walks to it and opens it (`walk`, then `door`). Once a door has been opened, keys 1 to 8 at the desk go straight to that room (SCR-7).
- **Doors in this stage (D6):**

| Door | State |
| --- | --- |
| Armoury, Cellar | Open |
| Testing Room, Training Yard, Magic Room, Infirmary | Open if the rooms plan has built that room's view; otherwise shut, with "Not open yet" on hover |
| Guild master's office | Shut, with a "Not to be disturbed" sign (GMO-2) |
| Stairs to your room | Shut until stage 7 |

- **Signs with state** (HAL-7) are drawn from view functions only. This stage builds the hook, `door_state(room) -> Dictionary`, and the rooms plan fills it.
- **People in the hallway** (HAL-8): a dispatched party walks from the counter into the hallway and back out through the hall before leaving, as its kit disappears from the shelves.
- **The bell** (SCR-8): when the view is not the desk and a refresh shows someone at the counter who was not there before, the bell sounds and a bell mark shows in the corner until the clerk is back.

### 10.4 Rooms and the two stores

- New base `ui/views/room_view.gd`: a room seen from just inside its door, with places for a member of staff and for people, the same option tags as the hall, the notepad and bubbles for talk, and the seal in a corner (stage 3). The rooms plan's views are built on it. Entering a room calls `look_in(room)` if the simulation has it (SIM-5).
- New `ui/views/store_view.gd`, used by both stores, with a different painted backdrop and list of **spots** for each: shelves, a weapon rack, pegs and a table in the Armoury; barrels, crates, hooks and a bench in the Cellar. Each spot has a fixed number of slots.
- **Arranging** (ARM-3). Click a thing to pick it up, click a slot to put it down. Things can also be dragged from slot to slot. Nothing has a required place. `Layout.items` keeps the spot and slot.
- **Labels** (ARM-4). Each shelf has a brass plate; clicking it lets the player type up to 24 characters, kept in `Layout.labels`.
- **Lent things** (ARM-5) leave a faint outline in their slot, and return to it when carried back if it is still free.
- **Hover** (ARM-6) shows the ledger's line for the thing.
- **More things than slots** (SCL-7): a store gains further bays, reached with a bar at the side.
- **Item pictures.** New `ui/art/item_art.gd`: a picture for each of the 37 items in `data/items.json`, with worn, sound and fine looks where the item has wear. A test fails if any item has no picture.
- **The Cellar on exam days** (ROM-6): the view takes an optional overlay for a test in progress. The rooms plan supplies it.

### 10.5 Carrying

- Things on the desk and counter are drawn along their edges (DSK-5). Clicking one picks it up (4.5).
- Putting a thing down in a room calls `move_item` with that room. Putting it back on the desk calls it with `desk`.
- **The crate** (CAR-8). A crate under the desk, shown on the desk view, takes everything on the desk and counter in one click and is carried in both hands. In a store, each click on a slot puts down the next thing from it, and "Put the rest on the table" empties it.
- Slips and things share the two hands.
- Kit a party is sent with is taken from wherever it lies (CAR-2, CAR-4). The player never carries anything out.

### 10.6 Tests

- `tests/test_item_rooms.gd` (simulation): starting rooms; bought goods on the desk; returned gear on the counter; `move_item` and its refusals; kit offered and lent from any room; the ledger's room; replay.
- `tests/test_hallway.gd`: the arrows, Esc, number keys after a first visit, shut doors, Shift skipping the moves.
- `tests/test_store_view.gd`: picking up, putting down, dragging, labels, outlines for lent things, extra bays, every item has a picture.
- `tests/test_carrying.gd`: two hands; the crate; what is held survives a change of view; putting down calls `move_item` once; the bell.
- `tests/test_layout.gd` now shuffles item places and labels. Add the hallway and both stores to the fit test and the screenshot tool.

### 10.7 Done when

Played by hand: sign a bill for a sword and two potions and they appear on the desk. Take the crate, press the right arrow, click the Armoury door, hang the sword on the rack and stand the potions on a shelf you have labelled "Draughts". Debrief a party and carry their dented shield back from the counter. Send a party out with that shield and see its outline left on the wall.

---

## 11. Stage 7: Your room

**Covers:** OWN-1 to OWN-8, CAR-11. **Simulation:** rent and food, furnishings.

### 11.1 What it delivers

Stairs at the end of the hallway lead to the clerk's room. Going to bed ends the day, rent is paid there, and the room can be furnished.

### 11.2 Simulation

- **Living costs (D7).** Rent and food are not in the code. Add them simply:
  - Tuning `living.rent_per_week` (6) and `living.food_per_week` (4), in copper, due on the last day of each week. These starting values are small because the clerk's commission is small; David should set them.
  - `pay_living()`: free, recorded. Pays what is due from the purse.
  - At the end of the due day, anything unpaid is taken from the purse if it covers it. If it does not, the purse goes to nothing, the shortfall is added to `arrears`, and a notice says so.
  - `view()` gains `"living": {"due", "due_day", "arrears"}`.
  - Being put out for arrears is a fail state in the design. It is not built here (D8); `arrears` is the figure it will read.
- **Furnishings (D9).** New `data/furnishings.json`: about eight pieces to start (a rug, a lamp, a chair, a picture, a shelf of books, a quilt, a plant, a washstand), each with a name, a price, a description, and the kind of tradesperson who sells it.
  - A visiting tradesperson's stock gains up to two furnishings of their kind, chosen on the visit's own generator.
  - `buy_furnishing(trader_id, furnishing_id)`: recorded, paid from the purse, and it does not use a time slot, since it is the clerk's own shopping. Refused if the purse cannot cover it.
  - Owned furnishings are a list in the simulation, each with a `room` like any item, starting at `desk`. `move_item` works on them.
  - Furnishings have no effect on anything (OWN-8).

### 11.3 The screen

- **The stairs** in the hallway open. New `ui/views/own_room_view.gd` on `RoomView`: a small room with a bed, a strongbox by the door, a window, a shelf, and marked spots on the floor and walls for furnishings.
- **Bed.** Clicking it asks "Turn in for the night?" and calls `end_day()`. The night passes as the hall's dusk does now, and the morning starts at the desk (OWN-3). The candle snuffer on the desk stays as the fast path (OWN-2).
- **Strongbox.** Shows the purse, what is due and when, and any arrears, with a Pay button. A paper on the door says the same in a line.
- **Buying.** Furnishings appear on a tradesperson's bill under their own heading, priced against the purse, and are bought with a black button, not the seal.
- **Carrying up.** A bought furnishing lands on the desk, is carried like anything else (the larger ones take both hands), and is put down on a spot in the room. `Layout.furnishings` keeps the spot.
- **The shelf** (OWN-4) shows the letters the clerk has been sent, if the simulation keeps any that the screen can list. If it does not, the shelf is drawn empty and nothing is added to the simulation for it (D10).
- **The window** shows the season from the calendar's month.

### 11.4 Tests

- `tests/test_living.gd`: what is due and when; paying early; the automatic charge; arrears and the notice; replay.
- `tests/test_furnishings.gd`: data checks; stock on a visit; buying from the purse without a slot; refusal when short; carrying up; no effect on any other value.
- `tests/test_own_room.gd`: the bed ends the day and the next day starts at the desk; the strongbox figures match the view; furnishings sit where they were put after a refresh.

### 11.5 Done when

Played by hand: at the end of a day you press the arrow, climb the stairs, pay the week's rent at the strongbox, set down a rug you bought that morning, and go to bed. The next morning you are at the desk.

---

## 12. Where this meets the other plans

| Plan | What changes |
| --- | --- |
| Rooms build plan, stage 1 | The Infirmary is a `RoomView` behind its door, with beds and bedside tags, not a top-bar button and dialog. Before layout stage 6 exists it is opened from a desk object. `fit_limb` checks the limb's `room` |
| Rooms build plan, stage 2 | Exam scenes are played in the Testing Room and Cellar views with bubbles and the notepad for moves. `order_exam`, `nominate` and `petition` are presses of the seal on their papers |
| Rooms build plan, stage 3 | The door tabs are the hallway. `look_in` is called on entering. `send_to_room` is a tag on a person, sealed. Door signs come from `door_state` |
| Rooms build plan, stages 4 to 7 | Each test, drill and reading is played in its room. `appraise` checks the item's `room`; chalk and reagents are things carried to the Magic Room |
| Conversation stage briefs | Every conversation uses the counter, bubbles and notepad. Overheard talk uses `ui/bubbles.gd` at table scale. People who want a word walk up |
| All of them | New papers pass the fit test; new stamped actions are seal presses; nothing new goes in a top bar or a front-desk card |

If one of those stages is built before the layout stage it leans on, it uses the stand-in named in section 5 and the layout stage moves it later.

## 13. Decisions this plan takes

Each is a default for the build. David can change any of them.

1. **D1. The layout record is kept in memory** with `to_dict()` and `from_dict()`, since the game has no save file. It joins the save when there is one.
2. **D2. Closed files are kept.** If the dead and departed are dropped from the simulation today, they are held in a `closed` list so their files can still be opened.
3. **D3. The seal opens a debrief,** on the blank sheet, because that is when the slot is spent today. The requirements say "filing a debrief"; the code's timing wins until David says otherwise.
4. **D4. A quest can be dispatched from the desk or the board,** but asked for by adventurers only from the board.
5. **D5. Starting stock is split** between the Armoury (gear and consumables) and the Cellar (loot).
6. **D6. Doors to rooms not yet built are shut** and say so.
7. **D7. Rent and food are a weekly charge on the purse,** 6 and 4 copper to start, paid at the strongbox or taken at the end of the due day.
8. **D8. Being put out for arrears is not built here.** The arrears figure is kept for it.
9. **D9. Furnishings are bought from the purse on a tradesperson's bill without a time slot,** and do nothing but look well.
10. **D10. The keepsake shelf shows only what the simulation already keeps.** Nothing is added for it.
11. **D11. An open paper lies on the desk at up to 400 tall and lifts to full height on Tab** (4.3).
12. **D12. Overheard talk, seating by friendship, calling people from rooms and talk inside rooms** are built by the plans that own those systems, on the pieces this plan provides.
13. **D13. The guild master's office is not in this plan** (GMO-2).

## 14. Suggested pull requests

| Stage | Pull requests |
| --- | --- |
| 1 | As its brief lists: the window; scrolling; the desk view; option tags; README |
| 2 | Desk papers, the counter places and bubbles. The notepad and adventurer talk. Client, applicant, debrief and trade at the counter. `files_view`, closed files and the shelf |
| 3 | The layout record with stamp marks. The rack, the held stamp and papers that take stamps. The drawer, the dry pad and the fast-path key |
| 4 | `pin_quest`, `take_down` and the tests that post. The board view, hands and pinning. Taking down, the tracking clip, the spike, lapsed slips and the small board. Adventurers at the board |
| 5 | `offer` and the change to `dispatch`. Calling over and the form at the counter. Searches |
| 6 | Item rooms and `move_item`. The hallway and its moves. The store view, item pictures and labels. Hands, the crate and the bell |
| 7 | Living costs. Furnishings. The room |

Update the README in each, and `tools/screenshot.gd` so it saves every view that exists.

## 15. Done when

- All seven stages are merged, every test passes headless, and the README's status table lists them.
- A random six-month campaign runs without errors. Its report matches the one from before the rework for the same seed through stage 3, and from stage 4 on differs only where this plan changes a rule: pinning, free offers, item rooms and living costs.
- The layout test still shows that shuffling every position changes nothing in the simulation.
- Played by hand, the day in section 18 of the requirements can be played from waking the desk to going to bed, and each stage's own "done when" still holds.
