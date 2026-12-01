# Layout Stage 1 Build Brief: The Window, Scrolling, and the Desk

30 November 2026, revision 2. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns stage 1 of `layout-requirements.md` (ORD-1, draft 4) into work. It is step L1 of `next-build-plan.md`. Requirement IDs in brackets, such as (DSK-2), point at the requirements. Where the requirements left a detail open, this brief decides it and lists the decision in section 12, so David can overrule it before or during the build.

Revision 2 was checked against the code at `a4aabb1`, after Step A. Since the first draft, the rooms and conversation work put more on the screen this stage replaces: the Infirmary and exams, the examiner's visit, new kinds of request at the desk, and overheard talk. Section 15 lists every change from the first draft. It also folds in section 5.2 of `next-build-plan.md`, so this brief is all a session needs.

---

## 1. What stage 1 delivers

When it is done:

- The window always opens fully on the screen, can be resized and put full screen, and remembers its size.
- Every paper, book and list has a scroll bar when it holds more than fits, and no text is ever cut off.
- The top bar and the three panels on the desk are gone. In their place are objects on the desk top:
  - a calendar, which also shows the visiting examiner's days;
  - the candles, a cash box, a coin pouch and a tally slate;
  - the morning tray;
  - the Infirmary's bed board, and a slip for each exam open today;
  - the tracking book, the day book and the stock ledger.
- The front-desk cards are gone. Clicking a person in the hall or at the counter brings up option tags beside them.
- The screen is built around a view manager with one view, the desk, ready for the views that later stages add.

The game's rules do not change at all in this stage. It is the same game on a new base screen.

Later stages, not built here: talking at the counter and the file shelf (2), stamping by hand (3), the board close up (4), dispatch in person (5), the hallway, stores and carrying (6), your room (7). The rooms plan's stage 3 (R3) moves the Infirmary and exams into rooms after stage 6. Section 11 lists what must be left alone for them.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at `a4aabb1` (pull request #14, the end of Step A). 65 test scripts, 700 tests passing headless. Work on a new branch from it.
- **Read first:**
  - `layout-requirements.md` sections 2 to 5 and 14.
  - `next-build-plan.md` sections 2, 3 and 5.
  - The README's "How to play" and "Project layout".
  - In `ui/`: `main.gd`, `modal.gd`, `ui_kit.gd`, `hall_scene.gd`, `top_bar.gd`, `intake_panel.gd`, `infirmary_dialog.gd` and `exam_dialog.gd`.
  - In `tests/`: `test_ui.gd`, `test_ui_exams.gd`, `test_ui_infirmary.gd` and `test_hall.gd`.
- **Add to the repository:** put `layout-requirements.md`, `layout-build-plan.md` and this brief in `docs/design/`. `next-build-plan.md` is there already.
- **Other work in flight:** none at the time of writing. If a rooms or conversation stage lands first and adds anything to the top bar or the front desk, it becomes a desk object or an option tag in the same way as the items in sections 6.4 and 7. Any new dialog must pass the fit test in section 5.3.

## 3. House rules this work must keep

From the existing code and README. Breaking any of them is a bug.

1. **No changes under `sim/`.** This stage needs none. If you find you need one, stop and ask David.
2. The screen reads only `view()`, `adventurer_view()`, `conversation_view()` and the other view functions. Nothing on screen may hold a hidden value. F3 alone reads `debug_view()`.
3. What the player is offered may depend only on what the clerk knows (CON-3).
4. The screen is built in code. There are no image files; art is painted in `ui/art/`, the same every time for the same inputs.
5. Buttons that stamp stay in red ink and free ones in black. Stamping by hand is stage 3.
6. Tests are GUT tests in `tests/`, run headless. Read the totals; do not trust the exit code.
7. The README is kept current: the status table, "How to play", "Project layout" and "Rules the brief left open".
8. Design documents use no em or en dashes.
9. **Node names that tests find stay the same** where the thing still exists in a new form (D14). Section 6.4 and section 7 give the names.

## 4. The window (WIN-1 to WIN-6)

### 4.1 Project settings

`project.godot` already has the 1280 by 720 viewport, `stretch/mode = "canvas_items"` and `stretch/aspect = "keep"`. Keep them. The picture is always laid out at 1280 by 720 and scaled to the window, with bars when the window is another shape (WIN-2). Set the window resizable.

### 4.2 Choosing the size on start

New file `ui/window_fit.gd`, with one pure function so it can be tested:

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

Work in the pixels `DisplayServer` reports, so display scaling at 125% or 150% needs no special case. Check the result by hand on a screen with scaling on if one is to hand, and say in the pull request whether you could.

This fixes the common failure today: on a 1366 by 768 laptop the usable height is under 720 once the taskbar and title bar are counted, so the bottom of the desk is off the screen.

### 4.3 Resizing, full screen and remembering (WIN-4)

- Minimum size 960 by 540 (`DisplayServer.window_set_min_size`).
- F11 switches between windowed and full screen. Handle it in `Main._input()` beside F3.
- New file `ui/settings.gd`: a small wrapper over `ConfigFile` at `user://settings.cfg`. Keys in this stage: `window/size`, `window/position`, `window/fullscreen`. Save when the window is resized, moved or switched, and on quit.
- On start, a saved size is used only if it still fits the usable rect of a connected screen. Otherwise fall back to 4.2.
- Tests and tools must not read or write the real settings file. `Main` gains `use_settings: bool = true`; tests and `tools/` set it false.

### 4.4 Nothing off the picture (WIN-5, WIN-6)

Every control is placed inside the 1280 by 720 picture, and nothing clickable sits within 16 pixels of its edge. Section 5.3's test checks both.

## 5. Scrolling (SCL-1 to SCL-8)

### 5.1 The paper frame

Today `ui/modal.gd` lets its panel grow as tall as its content, so a long file or debrief runs off the bottom of the screen. `add_heading()` and `add_buttons()` both add to `body`, so the heading and the buttons scroll away with everything else.

Change `Modal` so every dialog has this shape:

- A fixed **head** at the top. `add_heading()` puts its heading and rule there.
- A **scrolling middle**: `body`, inside a vertical `UiKit.paper_scroll()`. Its height is the content's height, capped so the whole sheet is at most 680 pixels tall (D10).
- A fixed **foot** below it, outside the scroll. `add_buttons()` puts its row there, and so does any error line or totals (SCL-5).

Because `add_heading()` and `add_buttons()` change where they put things, most dialogs need no change. The exceptions build their own layout or their own scroll today. Treat them this way, and never put one scroll inside another (D15):

| Dialog | Today | In stage 1 |
| --- | --- | --- |
| `armoury_dialog.gd` | A list in its own scroll, fixed at 380 high | The list moves into `body`; its own scroll goes |
| `infirmary_dialog.gd` | Thole's line, then beds and those kept back in a scroll called `Room`, fixed at 360 | Thole's line goes in the head; the beds and the held list move into `body`; `Room` goes |
| `exam_dialog.gd` | Two columns: the round log in its own scroll (`RoundLog`, 380) on the left, the candidate on the right; a row of moves built by hand | The left column is the round log's scroll, filling the middle's height. The right column scrolls separately. The moves row and Close go in the foot. Keep the log's follow-to-the-bottom behaviour |
| `debrief_dialog.gd` | Two columns: the conversation and the sheet, the sheet in its own scroll (300) | Each column scrolls separately, filling the middle's height. One shared foot |
| `trade_dialog.gd` | Two columns: the conversation and the bill, the bill's lists in a plain `ScrollContainer` (260) | As the debrief. The totals and Sign go in the foot |
| `file_dialog.gd` | Two columns: the file and the chat (`ConversationView`) | As the debrief. The order buttons inside the file (assess, sign fit, sit with, exams, nominate, petition, argue) stay where they are and scroll with the file |
| `interview_dialog.gd`, `sign_up_dialog.gd` | Two columns, built without `add_heading()` or `add_buttons()` | As the debrief. Post or Sign, and Close, go in the foot |
| `notice_dialog.gd` | Thirteen kinds of notice, each with its own heading | Each heading goes in the head; the rest scrolls |
| `dispatch_dialog.gd`, `search_dialog.gd`, `overheard_dialog.gd` | One column | No change beyond `Modal` |

For two-column dialogs, `Modal` gains a helper that makes a row of scrolling columns filling the middle, so each dialog does not build its own. A `ConversationView` inside a column keeps its own transcript scroll only if the column itself does not scroll. Choose one per column.

### 5.2 The bar (SCL-3, SCL-6)

- Add `UiKit.paper_scroll()`: a `ScrollContainer` with horizontal scrolling off and a bar drawn in the paper's style. It has a narrow ink track and a darker thumb, at least 10 pixels wide so it is easy to grab.
- Replace every `ScrollContainer.new()` and `UiKit.scroll_list()` in `ui/` with it, and fold `scroll_list()` into it. Today they are in `board_panel.gd`, `conversation_view.gd` (two), `day_log_panel.gd`, `debug_overlay.gd`, `tracking_panel.gd`, `trade_dialog.gd` and the dialogs in the table above.
- The bar shows whenever the content is taller than its frame, and is hidden otherwise.
- It answers to:
  - the mouse wheel;
  - dragging the thumb;
  - clicking the track;
  - Page Up and Page Down while the pointer is over the paper;
  - the up and down arrows, only when no text box has the focus.
- A small ink mark shows at the top or bottom edge of the scrolling area when there is more in that direction.
- A list keeps its scroll place when the paper is redrawn while open. Several dialogs rebuild their rows on every refresh; save and restore `scroll_vertical` around the rebuild.

### 5.3 No cut-off text (SCL-4) and the fit test (SCL-8)

- No `Label`, `Button` or `RichTextLabel` in `ui/` may clip or shorten its text. Labels that can be long wrap (`autowrap_mode`). The one `clip_text` today is the top bar's message, which goes with the top bar. `HallScene`'s `clip_contents` clips the painted scene, not text, and stays.
- New test script `tests/test_ui_fit.gd`. For each paper it builds a simulation in the worst case the data allows, opens the paper through the screen, waits for layout, and walks every visible control under it. It checks four things:
  - The control's rectangle is inside the 1280 by 720 picture, or inside a scrolling area whose own frame is inside the picture.
  - No clickable control is within 16 pixels of the picture's edge.
  - No label has clipping or overrun set, and no label's text is wider than its box.
  - Everything in the head and foot is on screen without scrolling.
- Worst cases to build, with helpers in `tests/helpers.gd`:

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
| Option tags | The person with the most options (section 7), at each edge of the picture |
| F3 overlay | Open over the worst-case file |

- The layout is the same at every window size, because the picture is always 1280 by 720 and scaled. So for SCL-8's second size the test does not resize anything. It asserts the three `project.godot` settings in 4.1 instead (D6).

## 6. The view manager and the desk view (SCR-1, SCR-3, SIM-7)

### 6.1 Files

```
ui/views/view_manager.gd   Holds the views, shows one, moves between them
ui/views/view.gd           Base class for a view
ui/views/desk_view.gd      The base screen: the hall above, the desk top below
ui/desk/desk_object.gd     One thing on the desk: its picture, readout, hover text, click
ui/desk/                   One small script per object that needs more than the base
ui/desk/tracking_book.gd   The tracking book as a paper (a Modal)
ui/desk/day_book.gd        The day book as a paper (a Modal)
ui/option_tags.gd          The tags beside a clicked person
ui/art/desk_art.gd         The desk objects, painted in code
ui/window_fit.gd, ui/settings.gd   Section 4
```

Delete `ui/top_bar.gd` and `ui/intake_panel.gd`. `ui/tracking_panel.gd` and `ui/day_log_panel.gd` become the insides of the two papers (section 6.4).

### 6.2 The manager

- `ViewManager` is a `Control` filling the picture. `Main` owns it, owns the dialogs and the F3 overlay above it, and keeps every `_on_*` handler it has now.
- API: `register(id, view)`, `go(id, how := "cut")`, `back()`, `current() -> String`, and `show_view(view: Dictionary)`, which passes the simulation's view to the view on screen.
- `View` has `show_view(view)`, `entered()`, `left()` and a `back_to: String`.
- `go()` takes the name of a move: "cut", "tilt_down", "push_in", "swing", "walk" or "door".
  - In this stage only "cut" is built; the others fall back to it.
  - Shape the code so a move is a function that takes the old view, the new view and a duration, and returns when done. Clicks are blocked meanwhile (SCR-6).
- Esc calls `back()`. With one view it does nothing yet. Do not bind the arrow keys (SCR-4 is stage 6).
- `Settings` gains `views/skip_moves` (SCR-7), read by the manager, with nothing to skip yet.

### 6.3 The desk view

- The top of the picture is the hall, as now: `HallScene`, `HallScene.HEIGHT` tall, with `BoardPanel` still in its slot on the partition. The board is stage 4; leave it alone.
- With the top bar gone, the ceiling beam it sat on is plain art.
- Below the hall is the desk top, painted by `HallArt.desk()` as now. The objects stand on it, with a clear space in the middle for later stages' open papers.

Where things go on the desk (positions are yours to tune; nothing may overlap):

| Place | Objects |
| --- | --- |
| Back edge, left to right | Calendar, the row of candles, tally slate, cash box, coin pouch |
| Left | The morning tray; in front of it, the Infirmary's bed board and any exam slips |
| Middle | Clear |
| Right | Tracking book, day book, stock ledger |
| Front edge | The message slip |

### 6.4 The objects (DSK-2, DSK-3)

Each is a `DeskObject`: a painted picture, an optional readout in ink on or beside it, hover text, and a click. Every readout below is visible without clicking, so nothing the top bar and panels showed at a glance is lost. The node name column is what tests find (D14).

| Object | Reads from `view()` | Readout always showing | Click | Node name |
| --- | --- | --- | --- | --- |
| Calendar | `month`, `day_of_month`, `days_in_month`, `week_of_month`, `examiner` | "Month 2, Day 9 of 28" and "Week 2" on the page. While a visit is announced, the visit's days are ringed in red, with "Examiner, days 12 to 16" under them, or "Examiner, month 3, days 2 to 6" when the visit is in another month (D12) | Nothing | `Calendar` |
| Candles | `slots_left`, `slots_per_day` | One candle per slot, lit while it is left, burnt down once used | The last object in the row is a snuffer: **End Day** (free, black ink label on hover). Hidden once `campaign_over` | `EndDay` |
| Tally slate | `completed_this_week`, `quota` | Chalk tally marks and "2 of 3" | Nothing | `Quota` |
| Cash box | `desk_budget` | "Desk 240 c" on a brass plate | Nothing yet | `DeskBudget` |
| Coin pouch | `purse` | "Purse 35 c" on its tag | Nothing yet | `Purse` |
| Morning tray | Notices waiting, and the month summary once `campaign_over` | The number of papers, shown as a stack | Opens the next notice. Once the campaign is over, opens the campaign summary | `MorningTray`; the summary is `MonthSummary` |
| Bed board | `infirmary` (`beds`, `bed_count`, `held`) | A small slate with one peg per bed, pushed in when a bed is taken, and a chalk tick for each person kept back (D11) | Opens `InfirmaryDialog`, as the top bar's Infirmary button does now | `Infirmary` |
| Exam slips | `open_runs` | One slip propped up for each exam open today, naming the candidate and the exam. None when there are none. Hidden once `campaign_over` (D13) | Opens `ExamDialog` for that run, through the handler the top bar's Exam button uses now | `OpenExam_<run id>` |
| Tracking book | `tracking` | A ribbon with the count of parties away; a red ribbon when any is overdue or missing | Opens the tracking book as a paper | `TrackingBook` |
| Day book | `log` | The last line written, in small ink | Opens the day book as a paper | `DayBook` |
| Stock ledger | `armoury` | The count of things in store | Opens `ArmouryDialog`, titled "Stock ledger" | `Armoury` |
| Message slip | The text `top_bar.show_message()` showed | The message, on a strip of paper; nothing when there is none | Dismisses it | `Message` |

Details:

- **Hover text** carries what the top bar's tooltips said and names each object:
  - what the desk budget and purse are for;
  - "Time slots left today. Each stamp uses one.";
  - the examiner's full dates and when nominations close;
  - who is in each bed.
- **Notices** today open by themselves, one after another, when something happens. Keep that. The tray is where they sit if closed unread, and where the last week and month summaries can be read again (D8).
- **The tracking book and day book papers** are new `Modal` subclasses whose bodies are the old panels' rows.
  - **Mark missing**, **Mark dead** and **Send after them** stay as buttons in the tracking book's rows, red where they stamp. Keep their node names (`Missing_<id>`, `Dead_<id>`, `Search_<id>`).
  - `Main._on_mark_missing` and its fellows stamp the row inside the open book.
- **The stamp on a time slot.** `_stamp_then()` updates the top bar first so the slot is seen to go. It now updates the candles, and the candle that burns down gives a short puff of smoke.
- **Messages.** `_report()` sends refusals to the message slip in place of `top_bar.show_message()`. When the campaign is over, the slip says so.
- **Art** goes in `ui/art/desk_art.gd`, in the palette and style of `ui_art.gd`, which already has a tray, a ledger, a notepad and a candle to reuse. Each object reads clearly at three screen pixels to the art pixel.

## 7. Option tags (MNU-1, MNU-2, MNU-4)

### 7.1 How they work

- Clicking a person in the hall or at the counter no longer acts at once. It opens tags beside them: small paper labels, one per option, numbered. Number keys pick one; Esc or a click elsewhere closes them.
- Tags open to the person's right, or to their left when they stand near the right edge, and always wholly inside the picture.
- `HallScene` replaces its five request signals (`file_requested`, `client_requested`, `trader_requested`, `applicant_requested`, and the bubble's `debrief_requested`) with one, `person_clicked(kind, id, at)`. `overheard_requested` stays (D17).
- `Main` asks a new pure function for the options and shows `OptionTags`:

```gdscript
## The options for a clicked person, from the public view only.
static func options_for(kind: String, id: String, view: Dictionary) -> Array[Dictionary]
# each: {"id": "file", "label": "File", "stamps": false, "enabled": true, "why": "", "node": "OpenFile_a"}
```

### 7.2 The options

Each option is wired to the handler `Main` already has. A tag that replaces a card button keeps that button's node name (D14).

| Who | Tags | Handler today | Node names |
| --- | --- | --- | --- |
| An adventurer in the hall | **Talk**, **File** | Both open the file. Talk opens it with the chat started (`_on_talk`); File opens it without (D2) | `Talk_<id>`, `OpenFile_<id>` |
| Someone asking for work | **Answer**, **File** | `_on_answer_request` | `AnswerRequest_<id>`, `OpenFile_<id>` |
| Someone asking to go out with someone, or not to | **Answer**, **File** | `_on_answer_request` | As above |
| Someone come to say goodbye | **Hear them out**, **File** | `_on_answer_request` | As above |
| Someone wanting a word (a story beat) | **Hear them out**, **File** | `_on_answer_request` | `HearStory_<id>`, `OpenFile_<id>` |
| A returned party's bubble | **Debrief** (red) | `_on_debrief` | `Debrief_<party id>`, as now (D5) |
| A client | **See client** (or **Carry on** once seen), **Turn away** | `_on_see_client`, `_on_reject` | `SeeClient_<quest id>`, `Reject_<quest id>` |
| An applicant | **See applicant** (or **Carry on**), **Turn away** | `_on_see_applicant`, `_on_turn_away_applicant` | `SeeApplicant_<id>`, `TurnAway_<id>` |
| A tradesperson | **Trade**, **Send away** | `_on_trade`, `_on_send_trader_away` | `Trade_<id>`, `SendAway_<id>` |

- A tag that stamps is in red ink. It is greyed, with its reason as hover text, when no slot is left, as red buttons are now.
- Every tag is greyed once `campaign_over`, as the cards' buttons are now.
- The hall's figures keep their node names (`File_<id>`, `Client_<quest id>`, `Applicant_<id>`, `Trader_<id>`); clicking one now opens its tags.

### 7.3 What the cards showed

Everything the cards told the player must still be on show. Put it in the person's hover text and, where the card showed a word, as a small word under their name tag at the counter:

| Who | Word under the name tag | Hover text |
| --- | --- | --- |
| Someone asking | "Wants work", "Would like to go out with Ivo", "Would rather not go out with Ivo" or "Has come to say goodbye", as the card said | The same |
| Someone wanting a word | "Would like a word" | The same |
| A client | Their mood once seen (Patient, Restless), in its colour | Who they are, and the job's title once seen |
| An applicant | Their mood once seen | "Wants to sign up" |
| A tradesperson | Their greeting's warmth (Warm, Friendly, Cool, Wary), in its colour | Their trade, their greeting line, and what they buy |

The speech mark over someone with something on their mind stays (CTR-10 is stage 2).

### 7.4 Everyone waiting can be reached

The front-desk cards listed everyone waiting, however crowded the counter. Without them, a person hidden behind another figure could not be dealt with. Today `HallScene` squeezes parties, clients, applicants and traders along the counter, but everyone asking for work or a word is placed at `queue_left - 100 * (i + 1)`, clamped to the counter's left end. With several waiting, they stack on one spot.

- Place those asking alongside the rest, squeezed the same way, so no two waiting figures share a spot (D18).
- `tests/test_option_tags.gd` builds the most crowded counter the data allows and clicks each waiting person, checking that each opens their own tags:
  - every client and applicant who can wait;
  - every tradesperson;
  - everyone asking for work or a word;
  - as many returned parties as the test can arrange at once, at least two of four.

## 8. What goes and what stays

| Today | After this stage |
| --- | --- |
| `ui/top_bar.gd` | Deleted. Its readouts and buttons are desk objects (6.4) |
| `ui/intake_panel.gd` | Deleted. Its cards are option tags (7) |
| `ui/tracking_panel.gd`, `ui/day_log_panel.gd` | Their rows live inside two papers opened from the desk |
| `ui/board_panel.gd` | Unchanged, apart from `UiKit.paper_scroll()` |
| `ui/hall_scene.gd` | Emits `person_clicked` in place of its five request signals, and places everyone waiting without stacking (7.4). Otherwise unchanged, overheard marks included |
| `ui/modal.gd` and every dialog | The head, scrolling middle and fixed foot (5.1) |
| `ui/main.gd` | Builds the manager, the desk view and the dialogs. Handlers unchanged |
| `ui/armoury_dialog.gd` | Unchanged in content; opened from the stock ledger and titled "Stock ledger" |
| `ui/infirmary_dialog.gd` | Unchanged in content; opened from the bed board. Moves into the Infirmary's room in R3 |
| `ui/exam_dialog.gd` | Unchanged in content; opened from an exam slip, the file or the sign-up form as now. Moves into the rooms in R3 |
| `ui/overheard_dialog.gd` | Unchanged in content. Becomes bubbles in stage 2 |
| `ui/file_dialog.gd` | Unchanged in content, room orders included. The chat leaves it in stage 2 |

## 9. Tests and tools

- **Keep every test of the simulation untouched.** They must pass unchanged, which is the proof that no rule moved.
- **`tests/test_window_fit.gd`:** `choose()` for usable sizes 3840 by 2100, 2560 by 1400, 1920 by 1040, 1366 by 728, 1280 by 680 and 1024 by 728, with and without a frame. The result always fits and is always 16:9.
- **`tests/test_settings.gd`:** saving and loading to a temporary path; a saved size too big for the screen is ignored.
- **`tests/test_ui_fit.gd`:** section 5.3.
- **`tests/test_views.gd`:** registering, `go`, `back`, `current`; clicks are blocked during a move; an unknown move falls back to a cut.
- **`tests/test_desk.gd`:**
  - each object's readout matches the view after a refresh;
  - the candles follow the slots, and the snuffer ends the day;
  - the tray counts notices;
  - the ribbon goes red when a party is overdue;
  - the calendar shows the examiner's days only while a visit is announced;
  - the bed board's pegs follow the beds;
  - an exam slip appears for an open run, opens it, and goes when the run ends;
  - the message slip shows a refusal and clears;
  - no object shows any text that is not derived from `view()`.
- **`tests/test_option_tags.gd`:**
  - `options_for` for each row of the table in 7.2;
  - number keys;
  - tags stay inside the picture for someone at each edge;
  - a stamping tag is greyed with no slots left;
  - every tag is greyed once the campaign is over;
  - the crowded counter in 7.4.
- **Rewrite** `tests/test_ui.gd`, `tests/test_ui_counter.gd`, `tests/test_ui_talk.gd`, `tests/test_ui_exams.gd`, `tests/test_ui_infirmary.gd` and `tests/test_hall.gd` wherever they do any of these:
  - press a top-bar button or a front-desk card;
  - expect a click on a person to act at once;
  - read the top bar's message.

  Every case they cover today must still be covered, the month played through the screen above all. Keep the test names where the meaning has not changed. Because tags and desk objects keep the old node names (D14), most rewrites are one added step: click the person, then press the tag by the name the card button had.
- **`tools/screenshot.gd`:** sets `use_settings = false`; saves `desk.png` in place of `main.png`. With `--dialogs` it also saves the tracking book, the day book, the stock ledger, the Infirmary, an exam in progress, and a person with their tags open.
- **`tools/random_player.gd` and `tools/play_month.gd`** talk to the simulation and need no change. Run a random six-month campaign and confirm its report is the same as before the change for the same seed, Infirmary and exam figures included.

## 10. README

- **Status table:** add milestone 17, "The desk: the window, scroll bars, desk objects and option tags (layout stage 1, step L1 of `docs/design/next-build-plan.md`)".
- **"How to play":** rewrite the table of areas and the numbered steps for the desk objects and the tags. Add a line on resizing and F11. Say where the Infirmary, open exams and the examiner's days are now.
- **"Project layout":** the new files and the removed ones. `docs/design/` now also holds the layout requirements, the layout build plan and this brief.
- **"Rules the brief left open":** the decisions in section 12.
- **The line under the table:** the new test count.

## 11. Not in stage 1

Leave each of these as it is. Do not build toward them beyond what section 6.2 asks.

- **Stage 2:** walking to the counter to talk, bubbles beside the speaker, the notepad, and the file shelf under the desk.
  - Talk still happens in the file's chat.
  - Overheard talk is still the "..." mark and its note.
  - Debrief questions and haggling stay in their dialogs.
- **Stage 3:** pressing stamps by hand, the stamp rack, and the Missing and Deceased stamps. Red buttons stay, in the Infirmary and exam dialogs too.
- **Stage 4:** the board close up, pinning, and `pin_quest`. Posting still puts the note straight on the board.
- **Stage 5:** calling a party over and free offers. The dispatch form still ticks names, signs fit from the form, and a refusal still costs the slot.
- **Stage 6:** the hallway, rooms, carrying, the bell, and the arrow keys.
- **Stage 7:** your room and going to bed. The snuffer ends the day.
- **R3:** the Infirmary and exams in their rooms. The bed board and exam slips stand in until then.
- **The layout record** (SIM-1). Nothing in this stage has a position the player chooses.

## 12. Decisions this brief takes

Each is a default for the build. David can change any of them.

1. **D1. Papers still open as dialogs over the screen,** dimming it, as now. Opening a paper in the middle of the desk with the hall still in view (DSK-4) comes with stage 2, which needs it.
2. **D2. Talk and File both open the file** until stage 2: Talk with the chat started, File without.
3. **D3. The calendar stands on the desk,** not on the wall as DSK-2 says. The hall's wall has no room for text that can be read at this pixel size.
4. **D4. The cash box and coin pouch show their figures and do nothing when clicked** in this stage. A ledger of what came in and went out can come later.
5. **D5. A returned party is debriefed from its bubble,** which shows the one Debrief tag. Members' files are opened from the hall once the debrief is filed, as now.
6. **D6. The fit test checks the layout once, at 1280 by 720,** and checks the stretch settings in place of a second size, since the layout cannot differ.
7. **D7. If no listed size fits the screen,** the window opens at the largest 16:9 size that does, and the picture is scaled down. Text may be soft on such a screen; that is accepted in exchange for the whole game being visible.
8. **D8. Notices still open by themselves.** The tray holds those closed unread and keeps the last week and month summaries.
9. **D9. Ending the day is a click on the candle snuffer** until your room exists.
10. **D10. A sheet is at most 680 pixels tall,** leaving 20 above and below it in the picture.
11. **D11. The Infirmary is opened from a bed board on the desk** until R3 puts it behind its door (next-build-plan N5).
12. **D12. The examiner's visit is shown on the calendar,** ringed in red, while it is announced.
13. **D13. An exam open today is a slip propped on the desk,** one per run, until R3 plays exams in their rooms.
14. **D14. Desk objects and tags keep the node names of the buttons they replace,** so the screen tests change as little as possible.
15. **D15. No scroll inside a scroll.** A dialog with one scrolling list makes that list its scrolling middle; a two-column dialog scrolls each column.
16. **D16. The file's room orders stay in the file** (assess, sign fit, sit with, order an exam, nominate, petition, argue). Stage 3 turns the stamped ones into papers for the seal, and R3 moves them to the rooms.
17. **D17. The overheard marks over the tables stay as they are** until stage 2 turns them into bubbles.
18. **D18. No two people waiting at the counter share a spot,** so everyone the cards listed can still be clicked.

## 13. Suggested pull requests

1. **The window:** `window_fit.gd`, `settings.gd`, F11, and their tests.
2. **Scrolling:** the new `Modal` shape, the column helper, `UiKit.paper_scroll()`, wrapped text everywhere, and `test_ui_fit.gd` with its worst-case helpers.
3. **The view manager and the desk view:** the desk objects and their art, the bed board and exam slips, the tracking book and day book as papers, the top bar and panels removed, tests rewritten.
4. **Option tags:** `HallScene.person_clicked`, `options_for`, the counter spacing, the front desk removed, tests rewritten.
5. **The rest:** the README, the screenshot tool, and the design documents in `docs/design/`.

## 14. Done when

- Every test passes headless: the 700 there today, rewritten where section 9 says with none dropped, and the new ones.
- A random six-month campaign gives the same report as before for the same seed.
- Played by hand on a 1366 by 768 screen, or with the window dragged to its smallest:
  - the whole desk is visible;
  - a file with a long history, a full dispatch form, a full Infirmary, a long exam and the campaign summary can each be read to the end with the scroll bar;
  - their buttons are always in reach.
- Played by hand for a week, no top bar, no front-desk cards and no panels are on the screen, and nothing the player could see or do before is missing. In that week:
  - clients are seen and quests posted;
  - parties are sent and debriefed;
  - a tradesperson is dealt with;
  - someone asking to go out with a friend is answered;
  - someone is assessed and treated from the bed board;
  - The Mark is run from an exam slip;
  - an overdue party is marked missing;
  - each day is ended from the desk.

## 15. Changes in revision 2

The first draft was written against `333cc0b`, with 448 tests. These are the changes after checking it against `a4aabb1`.

| Change | Why | Where |
| --- | --- | --- |
| Base commit, test counts, milestone 17 | Merges since the first draft: rooms stages 1 and 2, conversation stage 2, debriefs and haggling, and Step A in two pull requests | 2, 10, 14 |
| The bed board, the exam slips, and the examiner on the calendar | The rooms work added an Infirmary button, an Exam button and the examiner's days to the top bar | 1, 6.3, 6.4, 12 (D11 to D13) |
| Three new kinds of request at the desk | Conversation stage 2 added going out with someone, not going out with someone, and farewells | 7.2, 7.3 |
| The overheard marks stay | Conversation stage 2 built overheard talk as marks over the tables; stage 2 of the layout turns them into bubbles | 7.1, 8, 11, 12 (D17) |
| A table of what each dialog does with the new frame | Six dialogs have two columns or their own scroll, and two build their layout without the `Modal` helpers | 5.1, 12 (D15) |
| New worst cases for the fit test | The Infirmary, exams, overheard notes, haggling, and the longer file | 5.3 |
| Node names kept for tests | The screen tests find controls by name; keeping them keeps the rewrite small | 3, 6.4, 7.2, 9, 12 (D14) |
| Everyone waiting can be reached | Without the cards, people asking for work could stack on one spot at the counter and be unclickable | 7.4, 9, 12 (D18) |
| The file's room orders stay put | The file gained assess, sign fit, sit with, exams, nominations, petitions and arguing a result | 5.1, 8, 12 (D16) |
| Two more tests to rewrite, and screenshots of the Infirmary and an exam | `test_ui_exams.gd` and `test_ui_infirmary.gd` press top-bar buttons | 9 |
