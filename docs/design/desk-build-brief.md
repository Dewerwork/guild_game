# Desk Build Brief: Two States, the Lever and the Kits

Draft 2, 16 December 2026; sections 5.1, 6.1, 7.1, 8.1, 9.1, 10.1 and 11.1 record DS1 to DS7 as built. For the Claude Code sessions that build `docs/design/desk-redesign.md` (draft 3), and for David.

This brief turns the desk redesign into work. It was checked against the code at 8691c9c. It also builds the book of enchantments (`docs/design/enchantments-book-requirements.md`, draft 1). It builds the redesign's proposals ([P]) as written unless a decision here gives one a shape; the redesign's decisions ([D]) are fixed. Where the redesign leaves a detail open, this brief decides it and lists the decision in section 14 (DB-1 onward), so David can overrule it before or during the build. Stages are DS1 to DS7, so they are not confused with the dialog stages D1 to D8 or the layout decisions D1 onward.

Draft 2 takes in David's answers to draft 1's three questions (section 17). He accepted its recommendations, so the decisions stand as written and no questions are open.

Line numbers below are as of 8691c9c and will drift; the function names will not.

---

## 1. What this delivers

When it is done:

- The base screen is the hall above and a working desk below, 60% and 40% (DR-3). The desk holds what the lip and the desk-top view held: the candles, the stamp rack, the trays, the spike, the folded map, the two books in bookends, and whatever has arrived. The separate desk-top view is gone.
- Looking down goes straight under the desk (DR-2, DR-4): the files, the drawer, the money, the kits on their shelf, the stockroom and the floor.
- Heavy props slide, bump and can be nudged aside or fall to the floor. Papers stack and can be flicked. All of it is looks: nothing in the simulation reads where a thing lies (DR-10 to DR-17a).
- A brass lever at the desk's right end has three stops: Desk, Reading and Alchemy. Moving it opens a hatch in the desk and raises that stop's kit, and the view leans in (DR-21 to DR-31). The reading kit replaces the reading paper. The alchemy kit comes with alchemy itself (K10).
- The clerk's map lies folded on the desk. Clicking it unfolds it and leans the view in (DR-32 to DR-35).
- Dispatch splits in two (DR-8). The party is built at the desk: the slip with sheets beside it, piece cards dropped on it, and the gauge moving. Then they are called over and asked in the talk view, as now.
- In the talk view, the bestiary and the book of perils lie closed along the bottom edge and open over the papers (DR-9a, DR-9b). What a conversation produces lands at the desk's back edge (DR-7).
- The book of enchantments exists and rises with the reading kit.

The game's rules do not change. The only simulation work is the book of enchantments' view and learning (stage DS7).

## 2. Where to start

- **Base:** the default branch once `claude/blissful-keller-q9sgny` (this brief and its two notes) has merged into it.
- **Read first:**
  - `docs/design/desk-redesign.md` (draft 3) and `docs/design/enchantments-book-requirements.md` (draft 1).
  - `docs/design/ux-rework-build-brief.md`, sections 3, 5 and 7: how today's desk, desk top, shelf and talk view were built, and the house rules they kept.
  - `docs/design/dispatch-puzzle-build-brief.md`: 6.5 and 6.8 (the gauge and the slip as asked), 8 and 8.1 (reading as built), 10.5 and 10.9 (the two books on screen), and 15 (K10, alchemy).
  - `CLAUDE.md` on running the tests.
- **In `ui/`:**
  - `main.gd`: `_build` (about :573 to :644), `_input` and `_step_back` (:1051 to :1116), `_on_read_item` and `_after_reading` (:2190 to :2208), the dispatch form's wiring (:708 to :744, :1180 to :1267), carrying (`pick_up_thing` :3244 to `put_down_on_desk` :3297), `go_to_shelf` and `go_to_desk_top` (:3871 to :3878), `_open_book` to `_place_beside` (:3883 to :3932), `pull_file` (:4083), `_paper_holder` and `_lay_paper` (:4538 to :4562), `_arrange_papers` (:4599).
  - `views/desk_view.gd`, `views/desk_top_view.gd`, `views/shelf_view.gd`, `views/talk_view.gd`, `views/view_manager.gd`, `views/moves.gd`.
  - `hall_scene.gd`, `art/hall_art.gd`, `layout.gd`, `hands.gd`, `picture.gd`.
  - `paper/paper.gd`, `desk/desk_object.gd`, `desk/dispatch_form.gd`, `desk/quest_slip.gd`, `desk/reading_paper.gd`, `desk/clerk_book.gd`, `map/map_paper.gd`, `map/map_view.gd`, `armoury_dialog.gd`.
- **Tests that pin today's desk**, and will change:
  - `test_views.gd`, `test_desk.gd` (the hall at four fifths, :151; the lip to the desk top; Down, Up and Esc), `test_shelf.gd`, `test_fix_d.gd`, `test_fix_s.gd` and `test_map_view.gd` (the map small on the desk top).
  - `test_carrying.gd` (things, the crate and the desk edge on the desk top) and `test_board_view.gd` (slips in the desk top's tray).
  - `test_ui.gd`, `test_ui_books.gd` (a book beside the form), `test_ui_counter.gd`, `test_own_room.gd`, `test_paper_fit.gd`, `test_no_widgets.gd`, `test_ui_onboarding.gd` and `test_option_tags.gd` (tags inside `DeskView.LIP_TOP`).
  - `test_ui_reading.gd` (the reading paper).
  - The talk view's placement tests: `test_counter.gd`, `test_talk_view.gd`, `test_dispatch_counter.gd` and `test_fix_p.gd`.
- **Other work in flight:** K10, alchemy, was not built when this brief was written. Its screen is the alchemy kit (section 12), built with K10 after the last stage here (section 12.1).

## 3. House rules this work must keep

Breaking any of them is a bug.

1. **No changes under `sim/`**, except stage DS7's view and learning for the book of enchantments, which its requirements note sets out. If anything else seems to need one, stop and ask David.
2. The screen reads only the view functions, as now. The gauge at the desk comes from `Simulation.cover_view(quest_id, member_ids, kit_uids)`, which the dispatch form already uses.
3. **The motion decides nothing.** A thing joins the party, is ticked as kit, goes under the glass or into a tool only because the player put it there: a drop or a click. A prop nudged by another prop, or by the hatch opening, changes nothing but where it lies.
4. The layout record (`ui/layout.gd`) stays looks only, and nothing under `sim/` reads it. Every new key joins the shuffle in `tests/test_layout.gd`.
5. Art is painted in code in `ui/art/`, the same every time for the same inputs. Positions are kept as numbers and snapped to the art grid (3 screen pixels) when drawn (DR-16). Nothing rotates.
6. **Click shortcuts stay** (redesign section 1). Every handling has a click that does the same: clicking a person still brings their file to hand, stamping still works, a stop on the lever can be clicked, a jar can be picked and then a rune.
7. Node names that tests find stay the same where the thing still exists in a new form (as rule 8 of the UX rework brief).
8. Tests are GUT tests, run as `CLAUDE.md` says. A new source or test file goes in `tests/modules.json`. Read the summary, not the exit code.
9. The README is kept current. Design documents use no em or en dashes.

## 4. The screen in numbers (DR-3, DR-22)

| State | Hall | Desk |
| --- | --- | --- |
| State 1, at rest | y 0 to 648, 216 art rows | y 648 to 1080, 144 art rows |
| Leaned in (a kit or the map) | A strip, y 0 to 324, 108 art rows | y 324 to 1080, 252 art rows |
| State 2, under the desk | None | The whole screen: the underside of the desk top along the top, then the space under it |

- On a 16:10 window the 120 extra pixels show above the stage, as now (`Picture.EXTRA_TOP`): more ceiling at rest, more hall in the strip.
- **Desk places** (DB-2). A thing on the desk has a place in state 1's desk space: x from 0 to 1920, y from 0 (the back edge, where the desk meets the counter) to 432 (the front edge). Leaning in draws the same places spread over the taller desk (y times 7/4), snapped to the art grid. Nothing on the desk moves while the view is leaned in; the kit or the map lies over the middle.
- **Where things stand on the desk** (state 1; targets, the builder places them exactly):
  - Along the back edge, a band about 90 pixels deep: arrivals (DR-19), and the things left on the counter (DB-8). At its left end, the bestiary and the book of perils in bookends (DR-19a).
  - The front left: the snuffer and the candles, as on the lip now. The back left, under the books: the morning tray, the slip tray and the spike.
  - The front right: the stamp rack, as now. The right end: the lever (DS5).
  - The middle: the hatch, a brass ring set in the boards (DS5), and the player's workspace around it. The folded map lies left of the hatch.
- **What a desk this size holds** (DR-3): a slip (90 by 120 art pixels) and up to four sheet cards (DB-5, 120 by 136) side by side, with room for a piece's card on the slip.

## 5. Stage DS1: the motion and the desk's record (DR-10 to DR-17a)

Built and tested on its own, before anything uses it.

- **`ui/desk/desk_motion.gd`** (a `RefCounted`). It keeps bodies, each with a key, a footprint (a rectangle in desk space: the sprite's box less its shadow), a velocity and a kind: `heavy`, `paper` or `fixture`.
  - `step(delta)` advances them at a fixed 60 steps a second. The desk view calls it from `_process` with an accumulator, and tests call it directly, so the result is the same on every run whatever the frame rate.
  - **Friction.** Each kind slows by its own factor a second (a heavy prop slides further than a paper; both in `ui/desk/desk_motion.gd` as constants, not tuning, since they are looks).
  - **Heavy props** (DR-11) push apart where they overlap, along the shorter way out, and bump off fixtures. Fixtures never move: the candles, the snuffer, the stamp rack, the lever, the bookends, the trays, the spike and the hatch's rim.
  - **Papers** (DR-12) never collide. They lie in layers: the one last put down or lifted is on top.
  - **Held things** (DR-13) leave the motion until they are put down, then rejoin where they were let go and are pushed clear.
  - **Throws** (DR-14). A thing let go while moving keeps the speed of the last tenth of a second of the drag, up to a cap, and slides to a stop.
  - **Edges.** The side edges and the back band stop everything. A paper stops at the front edge. A heavy prop whose middle crosses the front edge falls (DR-15): the desk view plays a short drop, and it lies on the floor under the desk (DS3).
- **The layout record** gains `desk`: a thing's key to `{x, y, layer, under}`, where `under` is `""` on the desk, `"floor"` or `"drawer"`. Keys: `item:<uid>`, `slip:<quest id>`, `file:<adventurer id>`, `card:<uid>`, `paper:<kind>:<id>` and `prop:<name>`. A thing with no entry gets a place worked out from what it is and the order it came in, never a random draw (the layout record's own rule).
- **Tests:** `tests/test_desk_motion.gd`:
  - a slide comes to a stop;
  - two heavy props let go overlapping end apart;
  - a fixture never moves;
  - a paper never collides and never falls;
  - a heavy prop over the front edge falls, once;
  - the same pushes give the same places.

  `tests/test_layout.gd` shuffles the `desk` key.

### 5.1 As built

Where DS1's code fills in what the text above leaves open:

- **`step(delta)`** keeps the accumulator itself: it runs the whole ticks `delta` holds and carries the rest to the next call, so the desk view only passes its frame's time. `tick()` runs one.
- **Friction** is what is left of a thing's speed after a second: 0.05 for a heavy prop, 0.01 for a paper, and under 10 pixels a second a thing has stopped. Thrown at the cap, 2400 pixels a second, a prop slides about 820 pixels and a paper about 540. A firm flick, 1200, sends a paper about 270.
- **Pushing apart** moves two heavy props half each along the shorter way out, four times a tick, and a prop out of a fixture whole. A prop moving into another shares its speed with it, with a quarter turned back; into a fixture, a quarter of it turned back. Two let go exactly together part by their keys, the same way every time.
- **The back edge** is the desk's own, y 0. Things may lie in the back band; nothing slides past the back edge.
- **A throw** is the drag's last tenth of a second. The desk view passes the seconds since the last move with each move and with the letting go, so a hand held still before letting go throws nothing.
- **The layout record's `desk`** keeps each thing's footprint corner, as `slips` does. A first place comes from the key's first word: slips and papers along the back edge from x 600, overlapping like a pile; files and cards three across the middle; things and props along the back band from the right. DS2 moves these once the desk is drawn. Read back from a save, a layer is a whole number again.
- **The motion knows nothing of the layout record.** `places()` gives the entries for it, and the view (DS2) writes them in.

## 6. Stage DS2: state 1, the hall and the desk (DR-1, DR-3, DR-18 to DR-20, DR-19a)

- **The hall at 216 rows.** `HallArt.STAGE_ROWS` becomes 216 and the hall's marks are laid again for it: the ceiling, the wainscot, the floor line, the counter, the door, the board on the left wall, and every spot in `hall_scene.gd` (`SPOTS`, `WALL_SPOTS`, `DOOR`, `BOARD_SPOT`, `COUNTER_FEET_Y`). `moves.gd`'s `BOARD_FOCUS` and `FACE_FOCUS` follow. People must stay easy to click (DR-3): the figures keep their size, and the tables come forward rather than shrink. **For the strip** (DS4), the counter and the lower half of the door must lie in the hall's bottom 108 rows (DB-3).
- **The desk replaces the lip.** `desk_view.gd` gains the desk surface, a `DeskSurface` node over the bottom 432 pixels. It holds everything that was on the lip and in `desk_top_view.gd`, placed as section 4 says:
  - the candles and snuffer, and the stamp rack, which Main still lays over every paper;
  - the morning tray, the month summary, the slip tray and the spike;
  - the things lying at the desk (`room` "desk") and those on the counter (`room` "counter", DB-8);
  - the folded map, which DS4 wires;
  - the bestiary and the book of perils in bookends (DR-19a; fixed, not moving props; a click opens one lifted, as the shelf's drawer opens it today);
  - a form put aside while people are called over (B8), which now rests on the desk like any paper.
- **The crate** goes under the desk, beside the drawer (DS3). It still takes up everything lying at the desk and on the counter.
- **`views/desk_top_view.gd` is removed**, and `"desk_top"` is no longer a view. `DeskLip` goes. `go_to_desk_top` and the down arrow's first step go; Down from the desk goes under it (DS3).
- **Papers on the desk** (DR-12, DR-18; DB-4):
  - A paper whose page fits the desk lies readable: the slip, the sheet card, a stub.
  - Any other paper rests as a small picture of its page: its heading in ink and its lines as strokes, half size, no words to read.
  - Clicking a resting paper, or picking it up, **lifts** it. A lifted paper is drawn full size over the hall and works as papers do now: pages turn, blanks are written in, boxes are stamped. Putting it down (Esc, or a click outside it) lays it back where it was.
  - At most two papers are lifted at once, side by side: a file beside a form, or a book beside the slip.
  - `_paper_holder` lays a paper on the desk surface outside a conversation. Notices, summaries and the F3 overlay stay as they are.
- **Props: resting and lifted** (DR-18). Every heavy prop has a resting picture and a lifted one, a little larger with its shadow lower, drawn by `ui/art/desk_art.gd` and `item_art.gd`.
- **Arrivals** (DR-19, DB-8) land along the back band in the order they come, left to right from the books. When the band is full they pile at its right end. Nothing new ever lands in the middle.
- **Candlelight** (DR-20). In the evening segment (`calendar.segments`), the props' shadows lengthen away from the candles and the hall above darkens a step.
- **A file to hand.** "File" on a person still works (rule 6). With moves on, the shelf slides up briefly, as `pull_file` does today; the folder comes to hand (`Hands` gains a `file` kind); a click on the desk lays it there. A folder on the desk is closed, with the person's sheet card clipped to its front (DB-5), and lifting it opens the file.
- **The sheet card** (DB-5): new `ui/desk/sheet_card.gd`, page kind `card`, 120 by 136 art pixels. It shows the person's name, class and rank, and their skills with levels as the file's sheet writes them (claimed skills in the other hand, K0). It reads `adventurer_view()`. It is the face of a folder lying on the desk, and the thing that joins a party (DS6).
- **Tests:**
  - `test_desk.gd`: the hall is 0.6 of the stage and the desk 0.4; nothing from the desk top is missing from the desk; arrivals land in the back band and pile at its end; a resting form shows no words and lifts on a click.
  - `test_option_tags.gd`: tags stay inside the hall (y under 648).
  - `test_carrying.gd` and `test_board_view.gd`: their desk-top checks move to the desk.
  - `test_ui_onboarding.gd`: its list of views.

### 6.1 As built

Where DS2's code fills in or differs from the text above:

- **The hall's marks.** `HallArt.STAGE_ROWS` is 216 and `COUNTER_TOP` is 200: the counter and the door's lower half are inside the bottom 108 rows (DB-3). The tables come forward to row 178, and every spot in `hall_scene.gd` moves with them. `FACE_FOCUS` is (960, 470).
- **One view.** `desk_view.gd` takes in all of `desk_top_view.gd` and keeps the desk top's signals, so Main wires one view. `DeskLip` and `lip_pressed` are gone. A click on the empty desk (`DeskEdge`) puts the thing in hand down where it was clicked; with no place, in the back band.
- **The places**, in the desk's own space (y 0 is the far edge): the bookends at (18, 3), the back band from (228, 21), a place every 60 pixels for 26 places and 90 pixels deep; the morning tray at (18, 102), the slip tray at (312, 102), the spike at (606, 117), the map at (672, 108); the resting files from (1536, 3) leftward; the waiting form at (1140, 27); the snuffer and the candles from (18, 342); the stamp rack in `Rect2(1480, 354, 424, 62)`; the guide's bust at the right. Each tray, the spike, the map, the bookends, the candles and the rack is a fixture in the motion.
- **A piece** (`ui/desk/desk_piece.gd`) is one prop: a button drawing its shadow and then its picture. A drag of more than 6 pixels holds it in the motion and moves it snapped to the grid; letting go throws it. **Lifted, a prop is drawn 6 pixels higher with its shadow lower, not larger**, so no pixel art is scaled. Things are 48 pixels square (16 art pixels at 3).
- **Arrivals** take the first back-band place nothing lies on. With none free they go to the last place, and the motion pushes the pile's neighbours aside, so the band's right end crowds rather than stacks.
- **Papers.** A paper opened at the desk is laid on the desk view, full size over the hall, as the brief's lifted paper; the waiting form rests as a small picture of its page (`DeskArt.resting_paper`), with no words. **Not built yet:** the rule of two lifted papers, and the waiting form lifting like any other paper. A click on it still opens its tags (back to the form, put it away).
- **A file to hand.** "File" on a person still opens the file at once; there is no `file` kind in `Hands`. A file put down at the desk, outside a talk, rests there closed as its folder with the sheet card on its front, where it lay before or at the workspace's next free place from the right. A click lifts it again. The desk keeps four: a fifth sends the oldest back to the shelf. While a folder rests on the desk its spine on the shelf is faint.
- **The sheet card** (`ui/desk/sheet_card.gd`) is a drawn card, not a page kind: the name, the class and rank on file (red when examined, "unrated" before), and each skills row of the file's sheet, proven skills in print and claimed ones in the clerk's hand. It reads the same row the shelf's files read.
- **Candlelight.** In the evening a warm wash lies over the hall (`EveningLight`) and every prop's shadow moves 9 pixels away from the candles' flame, snapped to the grid.
- **The crate** is under the desk (section 7.1); the bell keeps quiet under the desk too (DB-7).
- **The click surface** (`DeskEdge`) leaves 18 pixels at the sides and the front, where nothing takes a click (the screen's edge rule).
- **The guide.** A book or paper lying open now covers the hall, where the desk top used to hide it. When one lies over what a lesson marks in the hall or on the desk, the mark points at Esc to put it down first.
- **The front tables** sit closer to the counter, so someone seated can show behind the chest of someone standing at it. A click there goes to the one in front unless the head or chest of the one behind is drawn at that point, as before; `HallScene.figure_at`, which the tests use, now takes the nearest figure first, as the screen does.

## 7. Stage DS3: under the desk (DR-2, DR-4, DR-36 to DR-39)

- **`views/shelf_view.gd` becomes state 2.** It keeps the three shelves of folders and their order (`folders` in the layout record). It gains or keeps, below and beside them:
  - the drawer: the tracking book, the day book and the stock ledger (DR-36a), the Missing and Deceased stamps, and stored loot (DR-36b);
  - the cash box and the coin pouch (DR-36);
  - the kits' shelf, with the reading kit, the alchemy kit and the book of enchantments between them (DR-38). They are drawn from this stage on, and reached only through the lever;
  - the stockroom shelf (DR-37): the reagents in store, from the same view the armoury ledger reads, and with K10 what alchemy makes;
  - the crate (DS2), and the floor (DR-39).
- **The look down** (DR-4). `tilt_down` and `tilt_up` are reworked: the desk view slides up until the desk's front edge has become the underside of the desk top along the top of state 2, then stops. Down from the desk goes here; Up or Esc goes back. `shelf_view.back_to` is `"desk"`.
- **The ledgers** (DR-36a). Clicking one returns the view to the desk with the ledger lifted. Putting it down puts it back in the drawer; the view stays on the desk. (Today `_on_book_put_down` goes back to the shelf.)
- **The two books** leave the drawer for the bookends (DS2). Their drawer places go, and the drawer's books stand wider again.
- **Stored loot** (DR-36b). A thing at the desk put down on the open drawer lies in it (`under: "drawer"`); clicking it there takes it to hand. It is still `room` "desk" to the simulation.
- **The floor** (DR-39). Whatever fell lies there (`under: "floor"`). Clicking it puts it back on the desk, in the back band.
- **Tests:** `test_shelf.gd` and `test_fix_d.gd` (Down goes straight under the desk; a ledger opens on the desk and goes back in the drawer); a thing that fell is on the floor and comes back to the back band; a thing put in the drawer is still `room` "desk" in `view()`.

### 7.1 As built

Where DS3's code fills in or differs from the text above:

- **The tilt.** `Moves.TILT` is the picture's height less the cupboard's underside (`Moves.UNDERSIDE`, 36 pixels, 12 art rows painted by `ShelfArt`). Tilting down, the desk view goes in front and slides up by `TILT`, so its front edge ends at the underside's foot; tilting up, it comes back down in front.
- **The layout.** The three shelves of folders keep the left 1200 pixels. At the right, from x 1290: the kits' shelf at the top, with the reading kit, the book of enchantments and the alchemy kit as pictures that name themselves on hover and do nothing yet (DS5 opens them); below it the stockroom's two boards, with up to three of each reagent in store standing in a pile and its count on hover. The cash box, the pouch and the crate stand along the bottom, the floor (`Rect2(36, 990, 1350, 60)`) below the files.
- **The drawer** holds the three ledgers and, after them, 288 pixels of stored loot, five across. With a thing in hand, a click on that room (`DrawerLoot`) puts it there; a furnishing is refused, as it belongs upstairs. A stored thing is out of the crate, which takes everything else at the desk, on the counter and on the floor.
- **The floor.** A prop that falls is drawn dropping, and lies on the floor under the desk. A click on it there forgets its place, so it lands in the back band again as an arrival.
- **The ledgers** open on the desk and, put down, go back in the drawer with the view left on the desk. The two books stand in the bookends; the drawer keeps three books' width, plus the crib book's when there is one.
- **The bell** rings only away from the desk and from under it (DB-7).

## 8. Stage DS4: leaning in, and the map (DR-21 to DR-23, DR-32 to DR-35, DR-40, DR-41)

- **Leaning in is inside the desk view**, not a move between views. The view manager's current view stays `"desk"`. `desk_view.leaning` is `""`, `"map"`, `"reading"` or `"alchemy"`, and only one at a time (DR-23). `lean_in()` and `lean_out()` take the same 0.4 seconds every time, along the same curve (DR-21): the hall slides up to its strip while the desk spreads over 252 rows (section 4). With moves skipped they are cuts.
- **Esc** while leaned in steps back first: it folds the map, or moves the lever to Desk (DS5), before anything else.
- **The strip** shows the hall's bottom 108 rows: the counter, who waits at it, and the door (DR-41, DB-3). Nothing changes the view, prompts or sounds when someone walks up (DR-40). A click on someone in the strip levels the view (folding the map, or the lever to Desk) and then opens their tags (DB-6).
- **The bell.** The bell that rings for someone at the counter while the clerk is away in the hallway or a room (L6) stays: it is outside the desk. At the desk, leaned in or under it, nothing rings (DB-7).
- **The map** (DR-32 to DR-35). The folded map lies on the desk (`DeskMap`, from the desk top). A click unfolds it and leans in; a click on it again, or Esc, folds it and levels the view. The hatch stays shut and the lever does not move. Opening lays the map over everything without moving a thing; folding leaves the desk as it was.
  - The map sheet must fit the leaned-in desk: the `map` page kind becomes at most 248 art rows tall (it is 312 now), with the map drawn as large as fits beside its column of layers.
  - `map_paper.gd` is laid on the desk surface, not on Main.
  - Moving the lever to a kit while the map is open folds it first (DR-34).
- **Tests:** `test_map_view.gd` (the map on the desk, opening leans in, folding levels, layers kept); leaning takes the same time each way; Esc folds the map before anything else; the strip's people can be clicked; nothing rings at the desk when someone arrives.

### 8.1 As built

Where DS4's code fills in or differs from the text above:

- **The lean.** `desk_view.lean_amount` runs from 0 (level) to 1 (leaned in) over `LEAN_SECONDS` (0.4) along one cubic ease in and out, whichever way; `lean_in(what)` and `lean_out()` return once there, and `lean_settled()` waits for a lean under way. With moves skipped, or Shift held as for any move, they are cuts. The hall rises by 324 pixels from its own place (120 pixels above the stage, for the ceiling a taller window shows) and the desk's surface with it, while the surface deepens from 432 to 756. Until a fix after DS7 the lean dropped those 120 pixels: after the first lean the hall stood that much too low against the desk, with only heads above it, and the strip showed the wall above the counter. The boards are painted 252 rows deep once; level, their top 144 show.
- **The places.** Every fixture, piece, resting paper and folder is drawn at `on_desk(place)`: its x, and its y times 1 to 7/4 as the lean goes, on the 3 pixel grid. The motion and the layout record keep the level places throughout. The stamp rack, which Main lays, goes to its own spread place (y 945 leaned in). The spike's fan is gathered when the view leans in.
- **Two catchers.** Leaned in, a clear `LeanedDesk` over the desk, under the open map, takes any click on the desk outside the map: the map's own rule (a click outside a paper puts it down) folds it, and nothing under the click is taken or pushed. A clear `HallStrip` lies over the hall's backdrop and under everything in it that takes a click; it counts as a paper's tool, so a click in the strip does not fold the map at once. Instead whatever is clicked in the hall (a person, a table's talk, a debrief card, the board, the calendar, the slate, or the strip's bare floor) first levels the view through `Main.level_view()`, which folds the map and waits for the lean, and then does what it does. That is how a person's tags open beside where they stand level (DB-6).
- **The map** (`map_paper.gd`) is a child of the desk's surface, laid at `MAP_OPEN_AT` (381, 6) on the leaned-in desk: over the middle, from the candles' right to 18 pixels short of the stamp rack, y 330 to 1074 on the stage. The `map` page kind is 360 by 248. The heading moves to the top of the column of layers, so the map's side is 621 pixels, the most that leaves room for the note line under it on one page. The sheet is not dragged; a press and release on the sheet itself, not on the map, a box or the line, folds it ("a click on it again", DR-33). While it is unfolded the small map does not lie on the desk.
- **Esc** while leaned in at the desk folds the map and levels the view before any other Esc rule, the book beside a form and the papers open over the screen included.
- **Leaving the desk** while leaned in (a view move made by the game, since the arrows and number keys wait while the map is open) folds the map and levels the view at once.
- **Nothing rings** at the desk, leaned in or not, as DS3 left it; the strip changes nothing when someone walks up.
- **The screenshot** `leaned_in_map` is taken after `desk_in_use`, over the same desk in the evening.

## 9. Stage DS5: the lever, the hatch and the reading kit (DR-24 to DR-31, DR-30a, DR-30b)

- **The lever** (DR-26, DR-27, DR-31): new `ui/desk/lever.gd`, a fixture at the desk's right end.
  - A brass plate with three engraved stops, Desk, Reading and Alchemy, and a handle that clunks into its notch with a small bell. Dragging the handle to a stop, or clicking a stop's name, moves it.
  - **Keys** D, R and A move it (DB-9). The player sees it move.
  - **A switched-off stop.** A stop whose switch is off (`items.reading` for Reading; `items.alchemy` for Alchemy) has a pin in its notch: the handle stops short, and the stop's hover says why (DB-10).
- **The hatch** (DR-28): new `ui/desk/hatch.gd`, a panel in the middle of the desk inside its brass ring.
  - Before it opens, the motion pushes anything lying on it off to the sides; papers slide off too.
  - The sequence to a kit: the map folds if it is open (DR-34), the hatch opens, the view leans in, and the kit rises through it.
  - Kit to kit (DR-29): the first sinks and the second rises while the view stays leaned in; the book of enchantments stays up (DR-30b).
  - To Desk: the kit sinks, the hatch closes, and the view levels.
- **Work travels with its kit** (DR-30). A kit keeps its own state on the desk view: the piece on the mat, the slot picked and the call's picks. The simulation already keeps a piece open under the glass for the day.
- **The reading kit**: new `ui/kits/reading_kit.gd`, built from `desk/reading_paper.gd`'s parts. The reading paper is removed. Its parts:
  - **The mat.** An unread piece lying at the desk, or in hand, is dropped on it. From the armoury ledger, "Read it under the glass" moves the lever to Reading and lays that piece on the mat (DB-11). A piece laid on the mat is not opened yet.
  - **The glass.** Swung over the piece by a click, it opens the reading: `read_item(uid, "open")`, which spends a segment the first time that day, as now, and the candles show it. It shows the strip of rough shapes. Opening is the one step that costs, so it is the player's own click, like a stamp.
  - **The rack.** The seven jars, each showing the measures in store (the `tray` in the open piece's `reading` row, as the paper reads it now). A jar dragged onto a rune is a test (`read_item(uid, "test", [position, aspect])`). The click shortcut is a rune, then a jar, as on the paper now.
  - **Effects.** A lit rune glows with its own shape, a flare spits, a used-up segment cracks the piece across, and a piece that breaks falls in two. The condition bar is a row of segments along the mat's edge.
  - **The rune sheet.** A small paper in the kit: what the piece could still be, crossed off (`Reading.candidates`, as the paper's sheet), and the call's rows. The call is made as now (`read_item(uid, "call", [guess])`).
  - **The book's place**, at the kit's left. Empty until DS7.
  - Node names `tests/test_ui_reading.gd` finds on the paper are kept on the kit's parts.
- **Tests:**
  - `tests/test_lever.gd`: three stops; the keys; a pinned stop with its switch off; kit to kit stays leaned in; to Desk levels; the map folds when a kit is chosen.
  - `test_ui_reading.gd`, through the kit: a piece dropped on the mat is not opened until the glass is swung; a segment is spent once a day; a jar on a rune tests it; the call; a piece left half read comes back as it was after Desk and Reading again.
  - The hatch pushes things off before opening, and none of them joins anything (rule 3).

### 9.1 As built

Where DS5's code fills in or differs from the text above:

- **The lever** (`ui/desk/lever.gd`) is a fixture at (1830, 96) on the desk, a brass plate 24 by 76 art pixels with Alchemy at the top, Reading in the middle and Desk at the bottom, the letters A, R and D engraved beside the slot. Each stop is a clear button over its notch; the handle is dragged up and down the slot and, let go, settles in the nearest notch. It slides 0.12 seconds a notch and clunks (a short sound made in code) as it lands; with moves skipped, or Shift held, it cuts. `move_to(stop)` emits `moved` at once, and Main runs the sequence. A pinned stop has a pin in its notch: the handle starts toward it, stops 8 art pixels short and comes back, the hover says "Reading (R): pinned, nothing is read yet" or "Alchemy (A): pinned, no kit yet", and the clerk's line says the same. Reading is pinned while `Reading.on` is off (`items.reading` with enchantments); Alchemy while `items.alchemy` is off or missing (K10's bench, section 12). The screen does not read the switches: `Simulation.kits_view()`, a view listed for the screen, says which stops are free. It is the one change in `sim/`, and it is kept out of `view()`, which the golden masters trace day by day.
- **The keys.** D, R and A work at the desk, level or leaned in, with no paper open over the screen, no tags open, no box being typed in, and no dialog open but the map. D with the lever already at Desk folds the map if it is open.
- **The hatch** (`ui/desk/hatch.gd`) is 56 by 46 art pixels at (876, 147) on the level desk, in the middle between the map and the trays' right end. Its lid drops 2 art pixels and fades in 0.2 seconds. Before it opens, `DeskView.clear_hatch()` gives everything lying over it, props and resting papers, a push to the nearer side, enough to carry it 9 pixels clear as the motion slows it at its own rate, and lets the motion run until all is still (at once, with moves skipped). A prop that would land on the map or off the desk goes the other way. Anything a bump stopped short is then set clear of the rim. Once open, the hatch is a fixture (`fixture:hatch`) until it closes.
- **The sequence** is in `Main._lever_step()`, one stop at a time; a key pressed while the lever is busy is queued, and only the last one counts. To a kit: the map folds, the hatch clears and opens (or the kit that is up sinks), the view leans in, the book's place rises if it is down, and the kit rises (0.3 seconds, 8 art pixels from below with a fade). To Desk: the book and the kit sink, the hatch closes, and the view levels. Leaving the desk with a kit up puts everything away at once. Esc, a click in the strip, and opening the map while a kit is up all send the lever to Desk first.
- **Clicks beside a kit.** The leaned-in desk's catcher only folds the map; with a kit up, a click on the desk beside it does nothing. The lever stays clickable over the catcher.
- **The kits** (`ui/kits/kit.gd`) are each a clear layer over the leaned-in desk, laid on the desk's surface. The book's place is its own kit (`BookKit`, an empty book-shaped well, "Where the book of enchantments will lie"), up with either kit, so the book stays up from kit to kit. The alchemy kit was an empty `Kit` named `AlchemyKit` until K10 filled it (section 12.1). The pictures (`ui/art/kit_art.gd`) are painted in code at the 3 pixel grid: the plate, the handle, the pin, the hatch, the mat, the glass parked and over the piece, the jars and their rack, and the book's place.
- **The reading kit** (`ui/kits/reading_kit.gd`, `ReadingKit`):
  - **The mat** (`Mat`) is a felt button. Clicked with an unread piece in hand, it lays the piece there and puts it down at the desk; with nothing in hand, it lays the first unread piece lying at the desk. A piece in hand that is already read is refused ("Only a piece still unread goes under the glass."). "Read it under the glass" in the armoury ledger closes the ledger, comes up to the desk if under it, moves the lever to Reading and lays the piece.
  - **The glass** (`Glass`) lies parked beside the mat until the piece is open; a click swings it over the piece (`read_item(uid, "open")`) and it becomes the lens (`Lens`) with the strip of slots (`Strip`, `Slot_N`) inside it. Opened a second time the same day, it costs nothing.
  - **The rack** (`Tray`, `Reagent_<aspect>`): seven jars in a row, each filled to the measures in store, its hover the reagent and its count ("Ember salts: 3 in store"). A jar dragged onto a slot tests it; a click on a slot and then a jar does the same. The jars are dim until the piece is open.
  - **Effects.** A lit slot glows; a flare throws sparks; each used segment draws a crack across the piece, seeded by the piece so it is the same each time; a piece that breaks falls in two halves. A used segment shakes the piece. The condition bar (`Condition`) runs along the mat's front edge.
  - **The rune sheet** (`ui/kits/rune_sheet.gd`, `RuneSheet`) is a paper of a new kind, `runes`, 180 by 186 art pixels, fixed at the kit's right and not moved or put down by a click outside it. Its rows and buttons keep the names the paper's had (`Skill_<id>`, `MakeCall`).
  - **The words** after a test are the test's own; after a piece is read or broken, they are the line the day book gained for it, with the card once read.
  - **Work travels.** The kit keeps the piece's uid and the slot picked while it sinks and rises; the open reading comes from the simulation, so a piece half read is as it was when Reading comes up again. A piece read or broken leaves the mat once the kit shows how.
- **The folders' slots** moved 90 pixels left, to (1446, 3) and on, to clear the lever.
- **Tests.** `tests/test_lever.gd` (11 tests) adds: the player sees the handle move; click and drag; leaving the desk takes the kit down; a click beside a kit does nothing. `test_ui_reading.gd` (7 tests) turns on `calendar.segments` with three a day, so the open's segment is counted; the reagent that does nothing, and the dispatch form offering none, are kept.
- **The screenshot** `reading_kit` is taken after `leaned_in_map`: a stocked unread piece on the mat, opened, a slot tested with its own aspect and another with one that does nothing.

## 10. Stage DS6: talking and dispatch (DR-5 to DR-9b)

- **The talk view's right half** stays the separate, cleaner surface it is (DR-5, DR-6): the question sheet and the dealing's papers, with no props and no motion.
- **The two books in the talk view** (DR-9a, DR-9b). The bestiary and the book of perils lie closed along the bottom edge of the right half. A click opens one over the papers, at today's `BOOK_BESIDE_SCALE` (0.86) so it fits the half. A click on it again, or Esc, closes it. One is open at a time. The dispatch form's "Look it up in" row goes, since the books are always there (K-54 superseded). The clerk's map is not in the talk view. The dispatch form's own route map stays: it is part of the form.
- **Results land on the desk** (DR-7). When a conversation ends, the view turns away to the desk, and what it produced is in the back band:
  - a posting's slip (today it goes into the slip tray: it now lands in the band, and the slip tray keeps the slips the clerk lays in it);
  - what a party hands over (`room` "counter", DB-8);
  - an applicant's papers: the new file's folder. It lies in the band until the clerk puts it under the desk or the day ends, and its place on the shelf shows empty meanwhile.
- **Building the party at the desk** (DR-8):
  - **The slip.** The job's slip lies in the workspace: taken from the slip tray, or brought back from the board. With the puzzle on, `quest_slip.gd` gains, while it lies on the desk, each line's cover mark and the gauge at its foot, from `cover_view`.
  - **The party row.** A sheet card or a folder put down against the slip's left or right side joins the party row, two places each side (`party.max_size`, 4), and snaps into place. Dragged away, it leaves. Only the player's drop changes the row (rule 3).
  - **Piece cards** (DB-12). A piece's card dropped on the slip ticks that piece as the party's kit, under the form's rule of a piece each at most. A card comes from the armoury ledger, lifted, by dragging a piece's line out of it, or is a piece lying at the desk dropped itself. A card dragged off the slip unticks it. The pieces stay where they are kept until the party leaves, as now.
  - **The gauge moves** as the row and the kit change: `cover_view(quest_id, member_ids, kit_uids)`.
  - **"Call them over"**, in black ink at the slip's foot: those in the row walk to the counter, and the talk view opens with the dispatch form filled from the desk (the names and the kit). From there it goes as now: Offer the job, the ticks and crosses, the route, the seal.
  - **The tag path stays** (rule 6). Calling someone over from their tags still works, and adds their sheet card to the desk's row. The row and the form are one list.
  - **After the seal**, the slip is clipped in the tracking book, as now. The folders go back under the desk, and the piece cards are gone.
- **Missing lines at the desk** (DR-9). The short form for a missing line or a "?" level moves from the dispatch form to the slip on the desk. The book it needs is opened from the bookends, lifted beside the slip.
- **Tests:**
  - `test_dispatch_counter.gd`, `test_counter.gd` and `test_talk_view.gd`: the form filled from the desk's row; the tag path adds to the row; the books along the talk view's edge.
  - A new `tests/test_desk_dispatch.gd`: a card dropped beside the slip joins; one nudged there by the motion does not; a piece's card ticks and unticks; the gauge follows `cover_view`; "Call them over" brings them to the counter with the form filled in.
  - `test_ui_books.gd`: the books in the bookends and along the talk view's edge, in place of beside the form.

### 10.1 As built

Where DS6's code fills in or differs from the text above:

- **The books along the talk view's edge** are a row of two closed covers (`TalkBooks`, `TalkBook_bestiary` and `TalkBook_perils`, 40 by 26 art pixels each, 132 pixels apart from (984, 990)), shown only at the desk and only for the books the copy has (`view()["books"]`). A click opens the book at `BOOK_BESIDE_SCALE` (0.86) over the right half; a click on its cover again, Esc, or opening the other closes it, and leaving the talk view closes it too. `DispatchForm` lost `book_requested` and its "Look it up in" row.
- **Dispatch starts at the desk.** `Main._open_dispatch()` opens the form, keeps it in the talk view, and lays the job's slip at the desk; it turns to the counter only when people are named already, which is a request said yes to. The slip (`ui/desk/desk_slip.gd`, `DeskSlip`) is a paper of a new kind, `job`, 90 by 140 art pixels, taller than a slip so the lines, the short form and the buttons fit, laid at `WORK_AT` (786, 6) on the desk, over the trays and the map. It is not moved or put down by a click outside it, and is hidden while the view is leaned in. Its head is the title (15 point) and the rating; with the puzzle on, each line follows as "line: cover" in ink by its state, the short form under a line not written or written by the clerk, and the gauge in the slip's foot, so it shows on every page; then "The party", with the kit when the party kit is on, and a pick for each chartered party (`Charter_<id>`, as on the form, R6); and in the foot, **Put it back** and **Call them over**. It replaces the waiting form, which now waits only for a search order. **Put it back**, or Esc at the desk, puts the form away with it, and those called over go back; the slip goes back in the tray.
- **The party row.** `ROW_PLACES` are the four folder places, (30, 3), (408, 3), (1062, 3) and (1440, 3), two each side of the slip; the folders' resting places (`FOLDER_SLOTS`) are the same four, filled from the right. A folder let go with its corner within 90 pixels of a place (`ROW_SNAP`) joins the row there and is snapped to it, if its person is in the hall. Let go by a place already taken, a folder of the row is snapped back to its own place, and any other lies where it was let go, with the clerk's line; let go anywhere else, a folder of the row leaves it and rests where it is. The desk view emits `piece_dropped` after the clerk lets go of a dragged piece, and only that changes the row, so the motion's nudges never do. Called over from the roster or from their tags, someone's folder takes the first free place, in the order left inner, right inner, left outer, right outer; sent back from the counter, they leave the row and their file goes back on the shelf. The row's folders are kept while other folders resting on the desk go back to the shelf to keep four on it in all. A folder put in the row is laid at its place, so it can lie over a folder resting there already; papers never collide.
- **The kit on the slip** works only with the party kit (`items.enchant`); without it, a piece let go on the slip is refused with the clerk's line to ring it on the form. A piece lying on the desk, let go on the slip, is ticked and stays where it was let go; let go off the slip, it is unticked. The armoury ledger's lines for pieces that can go out (`ArmouryDialog.can_go_out()`) drag out as cards (`ArmouryDialog.card_of()`, `DeskArt.piece_card()`, 22 by 26 art pixels with the piece's picture); a card dropped on the slip is laid on it, clamped inside it, and is a `card:<uid>` key on the desk; dragged off it, it is unticked and gone. The kit is at most one piece for each in the row; one more is refused with the clerk's line. Ticks rung on the dispatch form come back to the slip (`party_kit_changed`), and **Call them over** sets the form's kit from the slip (`DispatchForm.set_party_kit()`).
- **The gauge and the cover marks** are `cover_view(quest_id, row, kit)`, redrawn only when what the slip shows changes. A row emptied of people who left the hall, and a kit no longer able to go out, are trimmed at each refresh.
- **Call them over** puts the row's people at the counter in the row's order (`Main.call_row_over()`). With nobody in the row it still goes to the counter, to the roster: the play fault the roster fixed (a party put together without stepping back to the hall for each one) stays fixed, and the tutorial's "click the squares beside three names" still holds. A charter's pick calls its members over, each folder taking a place in the row, and goes to the counter. After the seal (`_end_job(true)`, as soon as `dispatch` succeeds), the folders of those sent go back on the shelf, the cards go, and the slip leaves the desk to be clipped as before.
- **Results land on the desk.** A posted slip is laid in the back band as `slip:<id>` (`band_place`), and says "Posted. The slip lies at the back of the desk." It lies loose there (`DeskSlip_<id>`, small, with its rating stamp), and a click on it reads it. Dragged over the slip tray, it goes in it; taken in hand and put down on the desk, it lies where it is put. The tray shows only slips with no place on the desk. A new file's folder rests on the desk at the next resting place, not in the band, and goes back on the shelf when the day ends (`_new_files`); this keeps the folders at the four places of the row.
- **Missing lines.** `DispatchForm` lost `line_written` and its short form; the slip has it, and the form redraws its lines from the same `write_line` after the slip's. The book a line needs is opened from the bookends as before.
- **The tests.** `tests/test_desk_dispatch.gd` (10 tests) presses the real buttons and moves the real mouse, with GUT's panel hidden: the slip in the workspace; a folder joins, is refused at a taken place, and leaves; one the motion nudges does not join; a piece and a ledger card tick the kit, a piece each at most, and untick; the gauge follows `cover_view`; Call them over fills the form, the tag path adds to the row and send back takes from it, and the seal clears the desk; Put it back; Esc back to the slip and then away; a posted slip in the band, into the tray, taken and put down; a new file's folder until the day ends. `test_dispatch_counter.gd`, `test_talk_view.gd`, `test_play_faults.gd` and `test_ui.gd` go by the desk's slip and **Call them over**, and `test_ui_drills.gd` calls a chartered party from the slip; `test_counter.gd` needed no change. `test_ui_books.gd` has the books along the talk view's edge, and `test_ui_missing_lines.gd` rings the short form on the desk's slip.
- **The tutorial.** The guide counts the job's slip on the desk as the dispatch form being seen (`form:dispatch`), and with the slip out it points at **Call them over** before the roster. Five lessons say to click **Call them over** after **Dispatch**, and the pinning lesson finds the new slip at the back of the desk, not in the slip tray (drafts for David).
- **The screenshot** `desk_dispatch` is taken after `reading_kit`: the slip with two folders in the row, a shield ticked from the desk and a potion's card from the ledger.
- **Later.** The quest slip brief (`docs/design/quest-slip-build-brief.md`) builds the job's slip, its places and the gauge as they now are: the view leans in over a slip 130 by 240 with the row's places moved out to make room (QS4), and how the row covers the job is shown by a gauge that rises behind the slip, not printed on it (QS5).

## 11. Stage DS7: the book of enchantments

- As `enchantments-book-requirements.md` section 6 sets out:
  - `BookViews` gains the third book;
  - `BookLearning` keeps its filled-in lines;
  - `ClerkBook` gains section tabs, the table row and the rune row;
  - the rune shapes move from the reading kit into `ui/art/runes.gd`;
  - `data/reports/enchantments_book.json` holds its words, as drafts.
- It lies in the reading kit's book place, and on the kits' shelf between the kits (DS3).
- **The links from the rune sheet** (requirements 3.1): a lit rune, a skill, a count or a mark turns the book to its line.
- The Alchemy section waits for redesign section 20 to be in the repository (requirements question 1). Without it, the book is built without that section and the materials index. (K10 built the section from its own data, section 12.1; the materials index still waits.)
- **Tests:** as the requirements note's section 6 lists.

### 11.1 As built

Where DS7's code fills in or differs from the text above:

- **Its own view, not `BookViews`.** The book is `EnchantmentsBook` (`sim/enchantments_book.gd`), read through `Simulation.enchantments_view()`, a screen view as `kits_view()` is. It is not part of `view()`: the golden traces hash `view()` day by day, and a third book there would move them for nothing the game does. Its shape follows the other books' where it can: sections in place of entries, each with its rows, and the indexes. A row is a heading, a text, a rune or a table; a table's cell has its words and may have runes, a link, the clerk's hand with its note, or be faint. Every block the book can turn to has an id: `aspect_<aspect>`, `rune_<rune>`, `skill_<skill>`, `cell_<aspect>_<aspect>` for a spare cell, `tag_<tag>`, `curse_<kind>` (and `curse_maker`), `reagent_<id>`, `does_grant` and `does_boost`, and the headings `grid`, `domain`, `impact` and `mark`. The view is kept on the simulation until what the clerk has written in changes.
- **The sections** are aspects, runes, skills, "What a piece does", curses, reading and reagents, then the index of names and the makers' marks. The alchemy section and the materials index waited for redesign section 20 (requirements question 1); the section came with K10 (12.1).
- **What it learns.** After a right call, `Reading._call_card` calls `EnchantmentsBook.read()`: a piece on a spare cell writes `cell_<a>_<b>` under the key `piece`, and a maker's mark writes `maker_<item>` under `mark`, each `{"day", "source": "reading", "from": the item}`, in `books_known["enchantments"]`. That is saved whole with the other books' learning, so a save gains one key and needs no step. The cell then reads "Dragon's ember: No skill. +3." in the clerk's hand with "Read at the desk, day 4." under it; the makers' index line is the mark's text, with the piece and the day under it. Nothing else is ever written in.
- **Every number is filled in**, from tuning (`reading.segment`, `reading.wrong_call`, `reading.stress`, `items.price.maker`, `items.unlucky_loot_factor`, `items.unlucky`, `items.dawdle_days`, `money.temple_curse`), from the data (the road's table in `data/reagents.json`), or from `Enchant.GRANT_LEVEL`, a name for the level a Grant rune gives the skill at (1, as before). The words have no digit but in their `about`. Unlucky's levels are printed from the first that makes a short line likelier to go wrong; "a day" and "N days" are both words.
- **On the page.** `ClerkBook.new("enchantments")` (`BookOfEnchantments`) reads the view handed in as `{"books": {"enchantments": ...}}`. Each section starts a new page. A rune row draws its rune in a 36 pixel box, with the strokes and width the glass draws with (`ui/art/runes.gd`), its name in bold and its line. A table is its columns' heads, ruled, kept with its first line, then a block for each line, so the grid and the ring run on over a page; a cell's runes are drawn in 21 pixel boxes and a link in it is a word in the hand. Every block with an id is named `Entry_<id>`, so the links, the indexes and the rune sheet find it as they find an entry. The makers' index lines name nothing in the book, so they are written in the hand with their note.
- **Section tabs**, 30 by 84 pixels with the word reading down the tab, stand in the right margin for Aspects, Runes, Skills, Curses, Reading, Reagents and the Index. "What a piece does" has none, as requirements 3.1 lists none. The ribbons are kept in the layout record under `enchantments`.
- **In the kit.** `BookKit` holds the well (`BookPlace`, with no hover now) and the closed book on it (`EnchantmentsBook`, `KitArt.enchantments_book()`, 60 by 98 art pixels: blue cloth, the seven aspect runes in silver down the spine and in a ring on the board, the pages' edge). A click lifts it at `BOOK_BESIDE_SCALE` (0.86) to `KIT_BOOK_AT` (12, 330), over the kit's left, clear of the rune sheet; it covers the glass's left end, the mat and three jars. It goes back to its place at a click on anything but a paper (the glass, a jar, the mat, the desk; the click still does what it does there), at Esc before the view steps back, and when the kit goes down. The rune sheet is a paper, so picks on it keep the book open. Put back, it keeps the block its pages started with and opens there again. Kit to kit it stays as it is. It is not one of `_dialogs()`, so the lever's keys work with it open.
- **The links** (`ReadingKit.book_turned`). A click on a lit rune that is not burnt out picks it and turns the book to `rune_<rune>`; a click on an unlit one only picks it. A pick on the rune sheet (`RuneSheet.looked_up`) turns it to the skill's cell (`skill_<skill>`, or `grid` for no skill), to `rune_boost` or `rune_grant` for a count, and to `curse_<kind>` for a mark (`mark` for none). Each opens the book if it is closed, so it takes one click.
- **The shelf.** The book stands between the kits in the same blue, 24 by 42 art pixels, with the seven runes in silver down its spine (`DeskArt.standing_book(24, 42, "enchantments")`).
- **Moved.** `ui/art/runes.gd` holds the rough shapes and each rune's shape, with `shape()`, `rough()`, `draw()` and `pixels()` (a shape at the art's grid, for the bindings); the reading kit draws its strip with it. `plain_button()` moved from the reading kit to `Kit`, so the book's kit uses it too.
- **The tests.** `tests/test_enchantments_book.gd` (17): the switch; the sections in reading order, no alchemy yet; the view is not part of `view()`; every skill's pair is the one in `data/skills.json`, the grid has all 28 pairs and the spare cells are the unskilled ones; every reagent's opposed aspects are the ones in `data/reagents.json`, and every aspect's opposite the one in `data/aspects.json`; the mirror table is Tithe's; every rune and curse has its block, and every link turns to a block the book has; the words hold no number, and the numbers follow tuning; a spare cell stays blank until a piece on it is called right (a wrong call writes nothing); a maker's line appears only after a right call; a piece with a skill and no maker writes nothing; what is written is saved; the view is kept until something is written. `tests/test_ui_enchantments_book.gd` (12) presses the real buttons: the book in its place and open beside the kit, clear of the sheet; the section tabs; a lit rune and each pick on the rune sheet turn it to their blocks; a click away puts it back but a click on the sheet does not; it opens again where it was left; Esc; the lever's keys with it open, and it goes down with the kit; its ribbons; a spare cell in the clerk's hand; nothing with reading off; the blue binding on the shelf. The requirements' material line waits for alchemy.
- **The screenshots** `enchantments_book` (at the grid, as a skill picked on the sheet turns it) and `enchantments_curses` are taken after `reading_kit`.
- **The run.** Every test, the slow one among them, was run together with this stage, the last of the plan: 3365 tests in 276 scripts, all passing but `test_scramble.gd`, which fails the same way on the default branch. The golden masters stand, and the campaign at scale, recorded again with this stage as the last of the plan, came out the same.

## 12. The alchemy kit, with K10

Not a stage of this brief. K10 builds alchemy's simulation, and its screen is this kit (the brief's K10 screen bullet points here). The kit holds the mortar, kettle, still and crucible, a reagent rack and the book of enchantments (desk-redesign section 7). Each process is done by hand: a material dropped in a tool and worked (the pestle ground, the kettle steeped, the still run, the crucible fired). What is made goes to the stockroom shelf (DS3). Until K10 is on, the Alchemy stop is pinned (DB-10).

### 12.1 As built, with K10

Built with K10's second part (`dispatch-puzzle-build-brief.md` 15.2, K-62 to K-64), with `items.alchemy` on in the game:

- **`AlchemyKit`** (`ui/kits/alchemy_kit.gd`) takes the bare kit's place in `Main`, and rises at the Alchemy stop as the reading kit does at Reading, with the book's place at its left. It shows `Simulation.bench_view()` when it comes up and at every refresh while up, and keeps only what lies in each tool and the kind picked.
- **The parts.** A bench board (`Bench`, `KitArt.bench()`, 258 by 108 art pixels of light oak) at (678, 96), over the hatch. On it, from (696, 108) a tool every 198 pixels, 48 art pixels square (`Tool_<process>`, `KitArt.tool()`); under each, its places (`Content_<process>_<n>`) and its dish of heaps (`Heap_<form>_<aspect>`, `KitArt.heap()`) with a count. The reagent rack (`Rack`, `Recipe_<recipe>`) at the reading kit's `JARS_AT`, in the jars' own colours. The tray (`Tray`, `Material_<item>`, `KitArt.material_tray()`) at (1476, 72), four kinds across and as many rows as it needs, two to five. The note (`BenchNote`) at (1218, 522).
- **The hand.** A kind dragged to a tool or picked and the tool clicked goes in; a full tool clicked is worked, an empty one turns the book to `process_<id>`; a jar clicked is made, or turns the book to `recipe_<id>` with what it needs on the note. A worked heap and a made jar glow (`MAGIC_1`, cut with moves skipped).
- **The book** gains its Alchemy section and tab with the bench on (15.2). The materials index still waits (K-63).
- **Tests and screenshots:** `tests/test_ui_alchemy.gd`; `alchemy_kit` and `alchemy_book` in `tools/screenshot.gd`.
- **With the healing recipes** (`dispatch-puzzle-build-brief.md` 15.3): the rack holds a jar for each of the fourteen recipes, on shelves of seven (`RACK_COLUMNS`), each shelf 90 pixels under the last (`SHELF_STEP`; `RackBoard`, then `RackBoard2`): the reagents on the first, the healing and other items under it, clear of the note.

## 13. Onboarding, the README and the screenshots

- **The tutorial week.** Six lessons wait for or speak of the desk top: `d1_look_down`, `d1_pin`, `d3_party`, `d4_armoury`, `d4_appraise` and `d5_crate` in `data/onboarding/lessons/`. Their `seen` checks and their words are rewritten for the new desk with DS2 and DS3; the screen stops reporting `"desk_top"` as seen. Words are drafts for David.
  - `d1_look_down` becomes looking under the desk and back.
  - `d3_party` follows the new dispatch with DS6.
  - `d5_crate` finds the crate under the desk.
  - No new lesson for the lever (DB-13): its hover names each stop and its key.
- **The README:** "How to play", "Project layout", the status rows and the data files, with each stage.
- **`tools/screenshot.gd`:** the hall and desk at rest; under the desk; leaned in on the map; the reading kit mid-reading; the desk mid-dispatch with a slip, cards and a piece; the talk view with a book open. Each at 1080 and 1200 high, as now.
- **Documents**, with the last stage:
  - `layout-requirements.md` marks DSK-5 superseded by DR-19 (desk-redesign 11);
  - `desk-redesign.md` notes what was built and where it differs;
  - `dispatch-puzzle-build-brief.md` marks K-54 (the book beside the form) superseded by DR-9b.

## 14. Decisions this brief takes

| # | Question | Decision |
| --- | --- | --- |
| DB-1 | Rows for each state | At rest: hall 216 art rows, desk 144. Leaned in: strip 108, desk 252. Under the desk: the whole screen. The extra rows of a taller window go above, as now |
| DB-2 | How the desk "grows" when leaned in (DR-22) with no scaling of pixel art | Things keep their places in state 1's desk space. Leaning in spreads those places over the taller desk (y times 7/4), snapped to the grid, with sprites unchanged. Nothing on the desk moves while leaned in |
| DB-3 | What the strip shows | The hall's own bottom 108 rows, not a second painting. The hall at 216 rows keeps the counter and the lower half of the door inside them |
| DB-4 | Papers taller than the desk (a form is 250 art rows, the desk 144) | Papers that fit lie readable (slip, sheet card, stub). Taller papers rest as a small picture of their page and are read lifted, full size, over the hall. Two lifted at most |
| DB-5 | The "sheets" laid beside a slip (DR-3, DR-8) | A sheet card, 120 by 136 art pixels: name, class, rank, skills and levels. It is the face of a folder on the desk. Four and a slip fit across the desk |
| DB-6 | Clicks on people in the strip | They work: the view levels first (the map folded, the lever to Desk), then their tags open |
| DB-7 | The bell (L6) against DR-40 | The bell rings only while the clerk is away from the desk (hallway, rooms), as now. At the desk, leaned in or under it, nothing rings |
| DB-8 | Things the simulation puts on the counter (`room` "counter"), and DR-7's loot that lands on the desk | They are drawn in the desk's back band, where the counter meets the desk. The simulation is unchanged |
| DB-9 | Keys for the lever (DR-31), since 1 to 8 at the desk already go to rooms (SCR-7) | D, R and A, engraved under each stop |
| DB-10 | A stop whose switch is off | Pinned: the handle stops short, and the hover says why |
| DB-11 | Which piece goes on the mat | An unread piece at the desk or in hand, dropped on it; or one picked in the armoury ledger, which moves the lever and lays it there. Swinging the glass over it opens the reading and spends the segment |
| DB-12 | Where the items dropped on the slip come from | A piece's card, dragged from a line of the armoury ledger, or a piece lying at the desk. The pieces stay in the stores until the party leaves |
| DB-13 | A tutorial lesson for the lever | None: the hover names each stop and its key. A lesson can be added if the playtest shows the need |
| DB-14 | Which props move | Heavy props: things at the desk (pieces, goods), an ink pot (new, drawn for the desk), the coin pouch when brought up, and the reagent jars in a kit. Fixtures: candles, snuffer, stamp rack, lever, bookends, trays, spike, the hatch's rim. Stamps go back to their rack after use, as now |
| DB-15 | What can fall off the front edge (DR-15) | Heavy props only. A paper slides to a stop at the edge, so no slip is lost under the desk |
| DB-16 | Where the crate goes, with the desk top gone | Under the desk, beside the drawer |

## 15. Pull requests, in order

1. **DS1:** the motion and the `desk` key. No change on screen.
2. **DS2 and DS3 together:** the hall at 60%, the desk, papers resting and lifted, the sheet card, the desk top gone, under the desk reworked, and the tutorial lessons that spoke of the desk top. They go together because removing the desk top leaves its things with nowhere to be until both are in.
3. **DS4:** leaning in and the map.
4. **DS5:** the lever, the hatch and the reading kit.
5. **DS6:** the talk view's books, results on the desk, and dispatch at the desk.
6. **DS7:** the book of enchantments. It can be built alongside DS6 once DS5 is in.

Each pull request runs the tests it touches, as `CLAUDE.md` says. The last one runs everything with `--slow`. Since no stage but DS7 changes the simulation, the golden masters should stand. If they move, find out why before recording them again.

## 16. Done when

Played by hand at 1920 by 1080 and 1920 by 1200:

- The hall and the desk share the screen 60 to 40. Everyone at the counter and the tables can be clicked.
- Down goes under the desk and Up comes back, the desk's front edge becoming the underside of the desk top.
- A piece pushed into another nudges it. A piece pushed off the front edge is found on the floor under the desk and comes back to the desk.
- A posting's slip lands at the back edge. A slip laid in the workspace, with two sheet cards beside it and a piece's card on it, shows the gauge moving. "Call them over" brings both to the counter, and the job is offered and sealed as before.
- The lever on R raises the reading kit. A piece is read by jars dragged onto runes, left half read on D, and found as it was on R. The book of enchantments turns to a rune clicked on the sheet.
- The map unfolds with the view leaning in, and folds back with the desk as it was.
- Nothing rings, moves or prompts at the desk when someone walks in. The strip shows them.

## 17. Questions answered

David answered draft 1's three questions on 16 December 2026, taking its recommendations.

1. **DB-12, the pieces on the slip.** A piece's card from the armoury ledger, as the brief has it, so no trip to the stores is needed to build a party. The pieces stay in the stores until the party leaves.
2. **DB-4, tall papers.** Lifted over the hall, as the brief has it. The desk keeps its 40%, and a lifted paper hides the hall only while it is up.
3. **The hall at 216 rows.** The code-painted hall, laid again, stands in. Drawn art for the hall, when it comes, keeps the marks DS2 lists.

No questions are open.
