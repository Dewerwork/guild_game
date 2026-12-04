# UX Rework Build Brief: The Hall, Paper, and Talking Face to Face

3 December 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns the whole of `ux-rework-build-plan.md` into work, in one piece. It builds the decisions in `ux-direction-2026-12-03.md` (UXD-1 to UXD-14) and clears every finding in `ux-audit-2026-12-03.md` (UX-A1 to UX-G1). IDs in brackets point at those documents. Where they left a detail open, this brief decides it and lists the decision in section 14 (B1 onward), so David can overrule it before or during the build.

---

## 1. What this delivers

When it is done:

- The game is laid out at 1920 by 1080, with every art pixel 3 screen pixels wide. A 16:10 screen shows more of the scene, never bars (UXD-8).
- The base view is the guild hall, taking about 80% of the screen. Below it is only the lip of the desk with the candles and the stamp rack (UXD-1). The quest board hangs on the hall's left wall, too small to read until the clerk walks up to it (UXD-2).
- Looking down shows the desk top, with only what is in use on it. Looking down again shows under the desk: the files, the cash box, the coin pouch, and a drawer with the tracking book, the day book and the stock ledger (UXD-3, UXD-4).
- Every paper is drawn as paper, at a fixed page size, and turns its pages at the corner. Nothing in the game scrolls. Forms are filled by circling, ticking and writing, never with a computer widget. Nothing dims the screen (UXD-7).
- Talking to anyone moves to a split view: the person large and centred on the left, the conversation in solid bubbles floating above them like text messages (theirs left, the clerk's right), and on the right the desk with a question sheet, a tone dial and whatever paper the dealing needs. In rooms the right side is a clipboard (UXD-5, UXD-6, UXD-9 to UXD-13).
- Every character has a talk portrait slot, 128 by 160 art pixels. Drawn portraits are loaded when they exist; until then a stand-in is built from the sprite (UXD-14).

The game's rules do not change. It is the same game behind a new screen.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q` at `8371754` (pull request #39). 143 test scripts, 1,327 tests passing headless. Work on a new branch from it.
- **Read first:**
  - `ux-audit-2026-12-03.md`, `ux-direction-2026-12-03.md` and `ux-rework-build-plan.md` (all in the claude.ai project; copy them into `docs/design/` with this brief).
  - The README's "How to play", "Project layout" and "Rules the brief left open".
  - In `ui/`: `main.gd` (above all `_build`, `_begin_counter` to `_arrange_papers`, `_lay_paper`, `_on_moved`, `_show_talk_layer`), `views/view_manager.gd`, `views/desk_view.gd`, `views/shelf_view.gd`, `views/room_view.gd`, `hall_scene.gd`, `bubbles.gd`, `desk/notepad.gd`, `conversation_view.gd`, `modal.gd`, `desk/desk_paper.gd`, `paper_scroll.gd`, `desk/stamp_box.gd`, `option_tags.gd`, `window_fit.gd`, `ui_kit.gd`, `art/figures.gd`.
  - In `tests/`: `test_ui.gd`, `test_ui_counter.gd`, `test_ui_talk.gd`, `test_ui_fit.gd`, `test_fit.gd`, `test_paper_scroll.gd`, `test_desk.gd`, `test_views.gd`, `test_window_fit.gd`, `test_overheard_bubbles.gd`, `test_ui_allowlist.gd`.
- **Other work in flight:** none known. Anything that lands first and adds a paper, a dialog or talk follows sections 6 and 7.

## 3. House rules this work must keep

Breaking any of them is a bug.

1. **No changes under `sim/`.** If one seems needed, stop and ask David.
2. The screen reads only `view()`, `adventurer_view()`, `conversation_view()` and the other view functions. Nothing on screen holds a hidden value. F3 alone reads `debug_view()`.
3. What the player is offered depends only on what the clerk knows (CON-3).
4. Art is painted in code in `ui/art/`, the same every time for the same inputs, with one exception this brief adds: talk portraits load from `art/portraits/` when a drawn file exists (section 9). Fonts are files, as now.
5. Tests are GUT tests in `tests/`, run headless. Read the totals; do not trust the exit code.
6. The README is kept current.
7. Design documents use no em or en dashes.
8. **Node names tests find stay the same** where the thing still exists in a new form (as D14 in the layout stage 1 brief). Sections 6.7 and 7.6 list the names to keep.
9. The layout record (`ui/layout.gd`) stays looks only. Nothing under `sim/` reads it.

## 4. Part 1: The picture size (UXD-8; clears UX-A4)

Done first, because everything after places things in the new coordinates.

### 4.1 Project settings

- `project.godot`: `viewport_width=1920`, `viewport_height=1080`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`.
- New `ui/picture.gd`, the one place the picture's size is known:

```gdscript
const BASE := Vector2(1920, 1080)
const S := 3                       # screen pixels per art pixel (Pixel.SCALE)
static func visible_rect(viewport: Viewport) -> Rect2   # at least BASE; taller on 16:10, wider on 21:9
static func height(viewport: Viewport) -> float
```

- Replace every hard-coded `1280`, `720`, `640`-as-centre and `PICTURE` constant under `ui/` with `Picture` (25 uses of `HallScene.HEIGHT` and `DESK_TOP`, and 12 files with the old size). Views lay out against `visible_rect()`, so on a 1920 by 1200 window the extra 120 pixels show more wall, floor or desk. They re-lay on `size_changed`.
- `Pixel.SCALE` stays 3. The art grid is 640 by 360, up to 640 by 400 on 16:10.

### 4.2 The window

- `window_fit.gd`: open at the largest of 3840 by 2160, 2560 by 1440, 1920 by 1200 (only on a 16:10 screen), 1920 by 1080, or 1280 by 720 that fits the usable rect. Minimum 1280 by 720. Remember size and full screen as now.
- New setting `window/whole_scale` (default off): when on, `stretch/scale_mode = "integer"`, accepting bars, for players on 2560 by 1440 who want even pixels.

### 4.3 Text

- `ui_kit.gd` scales every font size by 1.5 so text reads the same size as today. Body text is never below 18 pixels.
- New font: **Caveat** (SIL Open Font License) as `ui/fonts/Caveat.ttf` with `OFL-Caveat.txt`, exposed as `UiKit.hand_font()`. It is the clerk's handwriting (section 6.3). Vollkorn stays the print face; IM Fell English SC stays for headings.

## 5. Part 2: The base view, the desk top and under the desk (UXD-1 to UXD-4; clears UX-A1 to UX-A3, UX-B1 to UX-B5)

### 5.1 The base view: `views/desk_view.gd`

| Band | Height | What is there |
| --- | --- | --- |
| The hall | 80% of the visible height, rounded to whole art pixels (864 at 1080, 960 at 1200) | `HallScene`, redrawn to the new grid |
| The desk lip | The rest (216 or 240) | The counter's near edge and the front of the desk: the row of candles with the snuffer at the left, the stamp rack at the right, and a small form waiting (section 7.8). Nothing else |

- **The hall is redrawn** in `art/hall_art.gd` for the 640-wide grid: back wall with hearth, windows and door; tables in the middle distance; the counter along the bottom. It stays a code-drawn placeholder for David's drawn scene, so keep it simple. Every mark (`SPOTS`, `TABLE_SPOTS`, `WALL_SPOTS`, `DOOR`, `BOARD_SPOT`, `HALLWAY_SPOT`, `COUNTER_*`, `TALK_X`) is placed again for the new scene, not scaled.
- **The board** hangs on a left side wall, drawn receding in perspective at true distance, its cork about 40 by 28 art pixels. `SmallBoard` draws slips there as coloured flecks only, no text. Clicking the board goes to `board_view.gd` with `push_in`, as now. `hall.board_slot` moves with it (UXD-2).
- **The calendar and the tally slate** hang on the hall's back wall beside the door, as wall objects. The calendar shows the month's days with today marked and the examiner's days ringed, with no printed sentence; clicking it opens it as a notice page with the words (D12's text). The slate shows chalk tally marks only, no "0 of 3"; clicking it opens a notice page with the week's figures.
- **Name tags** show only on hover, and on the person whose option tags are open (UX-A3). `HallPerson.show_tag` gains a hover mode.
- **Speech in the hall** uses the restyled bubbles of section 8.

### 5.2 The desk top: new `views/desk_top_view.gd`

- Reached from the base view by the down arrow or a click on the desk lip, with `tilt_down`; up arrow or Esc goes back with `tilt_up`. Registered as `"desk_top"`.
- A whole-screen view of the desk surface from above. On it, and nothing more: the morning tray, the slip tray, the spike, the crate, the things that have landed on the desk (CAR-1), and any paper laid down outside a conversation (notices, the send chit outside a room, orders, the tracking book or day book once taken from the drawer).
- The things lying on the desk are pictures only. Nothing on the desk carries printed text (UX-B2). A tray shows its stack; the slip tray shows the slips as small papers, each showing its rating stamp; past what fits, things pile, never "+3 more" (UX-B4).
- From the desk top, the down arrow goes under the desk.

### 5.3 Under the desk: `views/shelf_view.gd`

- Gains, beside the file shelf: the **cash box** and the **coin pouch** (UXD-4), and a **drawer** holding the **tracking book**, the **day book** and the **stock ledger** (UXD-3).
- Clicking the cash box opens it as a ledger page: the desk budget and what came in and went out this week. Clicking the pouch opens a small notice page: the purse and the commission earned. Neither shows a figure until opened.
- Clicking a book in the drawer opens it as a book (section 6) on the desk top, and the view goes up to the desk top to show it.
- Reached from the desk top by the down arrow, from the base view by the down arrow twice, and from a person's File tag as now (FIL-1).

### 5.4 Things in hand and messages

- **Hands** (`hands.gd`): the "Empty hand" boxes go (UX-B3). A thing in hand is drawn following the pointer, small, as the held stamp is; a second thing in hand sits beside it. Right click puts the last one back where it came from.
- **The message slip** goes (UX-B5). `_report()` sends a refusal to whoever refuses, as a bubble over them (section 8), or, when there is no one, as a line in faint print on the paper concerned (`Page.note()`, section 6.1). A refusal with neither is said by the clerk in a bubble at the right edge.

### 5.5 Moving between the views

| From | Key or click | To | Move |
| --- | --- | --- | --- |
| Base view | Down arrow, or the desk lip | Desk top | `tilt_down` |
| Desk top | Down arrow | Under the desk | `tilt_down` |
| Under the desk | Up arrow or Esc | Desk top | `tilt_up` |
| Desk top | Up arrow or Esc | Base view | `tilt_up` |
| Base view | The board | Board close up | `push_in` |
| Base view | Left or right arrow | Hallway | `swing` (as now) |
| Base view or a room | Talk, or someone stepping up with business | Talk view | `push_in` |
| Talk view | Esc, or the dealing ending | Where it was entered from | `pull_out` |

The desk bell (SCR-8) rings in the desk top, under the desk and the hallway as it does now away from the desk.

## 6. Part 3: Paper and pages (UXD-7; clears UX-E1 to UX-E7, UX-F1, UX-F2)

### 6.1 `ui/paper/page.gd` and `ui/paper/paper.gd`

`Paper` replaces `modal.gd`, `desk/desk_paper.gd` and `paper_scroll.gd` for every paper in the game.

```gdscript
class_name Paper extends Control
signal put_down                       # dragged off, or a click outside it
signal page_turned(index: int)

func _init(kind: String)              # "slip", "form", "file", "ledger", "notice", "sheet", "order"
func add_block(block: Control) -> void        # a heading, a row, a field, a paragraph
func add_text(text: String, style := "print") -> void   # a paragraph that may break across pages
func set_foot(foot: Control) -> void  # stamp boxes, fee lines, totals: printed on every page
func note(text: String) -> void       # a line in faint print above the foot, such as a refusal
func clear() -> void                  # before a redraw; keeps the page the player is on
func page_count() -> int
func turn_to(index: int) -> void
var page: int                         # the page shown, from 0
```

- **Page sizes** (art pixels; on screen times 3):

| Kind | Size | Used for |
| --- | --- | --- |
| `slip` | 90 × 120 | Quest slips |
| `order` | 130 × 180 | The send chit, the search order, the appraisal order, the fixture order |
| `form` | 180 × 250 | Posting form, sign-up form, dispatch form, debrief sheet, bill of sale, Infirmary paper, ward ledger, strongbox paper |
| `file` | 180 × 250 inside a folder | An adventurer's file |
| `ledger` | Two facing pages, 180 × 250 each | Tracking book, day book, stock ledger, cash box |
| `notice` | 160 × 220 | Notices, summaries, the calendar and the slate read close, the coin pouch, exam reports |
| `sheet` | 130 × 210 | The question sheet (section 7.4) |

- **Paging.** Blocks fill a page top to bottom in the space between the page's head margin and its foot. A block that does not fit starts the next page. A block is never split, except text added with `add_text()`, which breaks between lines: the same text is shown on each page as a `Label` with `lines_skipped` and `max_lines_visible` set for that page's share. A block taller than a whole page (it should not happen; the fit test catches it) is scaled to fit and reported as a test failure.
- **The foot** (stamp boxes, fee lines, totals) is printed at the bottom of every page of a paper that has one, so a seal is always in reach whatever page is showing (B3). A stamp pressed anywhere on any page still counts (STP-3).
- **Turning.** When another page follows, the bottom right corner is folded. Clicking it, the right arrow, or Page Down while the pointer is over the paper turns forward with a 0.15 second page-turn (the page lifts at the corner and slides left). When an earlier page exists, the bottom left corner is folded, and the left arrow or Page Up turns back. "2 of 3" in small print sits between the corners. The page shown is kept across a redraw, as scroll positions are kept today.
- **Stamps on pages.** The layout record's `stamps` key gains the page: `"file:<id>#<page>"`. A mark is drawn on the page it was pressed on. Old saves with no page put their marks on page 0.
- **Putting a paper down** is dragging it off its place or clicking outside it, never a button (UX-E5). Esc puts down the top paper.
- **No dimming.** Papers slide in from the bottom (0.2 seconds) onto the view they belong to. Nothing darkens the screen (UX-E6). Only one `ledger` is open at a time; it lies in the middle of the desk top.
- **No lifting.** Tab no longer lifts a paper (UX-E7). Tab is the question sheet's turn-over in the talk view (section 7.5).

### 6.2 The look

- `art/paper_art.gd`: paper painted in code per kind. A faint grain from a fixed noise; a one-art-pixel uneven edge; a soft shadow below; the guild's letterhead (a small crest and "Adventurers' Guild" in IM Fell) on guild forms; printed field labels and rule lines in faded brown; a folder with a tab for files; a stitched spine for books. Slips are rougher, cheaper paper. Orders are half sheets.
- Two hands of text: **print** (Vollkorn, dark brown) for what the form says and what others wrote, and **the clerk's hand** (Caveat, blue-black) for everything the clerk filled in: circled choices, ticks, written blanks, notes, the rating written on a posting form.
- No rounded corners, no `StyleBoxFlat` borders and no panel-in-panel (UX-E3). A paper's heading is printed on the paper itself. What the old dialogs showed outside the document (the sign-up dialog's portrait, name, mood word and status line) moves: the person is in the talk view's left half, their mood shows in how they are drawn and what they say, and the status line becomes the paper's `note()`.

### 6.3 Filling in a form without widgets

New small controls in `ui/paper/`, each drawn on the paper:

| Control | Replaces | How it works |
| --- | --- | --- |
| `Choices` | `OptionButton` (10 uses: `send_chit.gd` 4, `file_dialog.gd` 3, `infirmary_paper.gd` 2, `dispatch_form.gd` 1) | The options printed in a row or a short column. Clicking one draws an ink ring round it in the clerk's hand and emits `chosen(id)`. Clicking another moves the ring. A disabled option is printed faint and cannot be ringed. A list longer than eight goes onto the next page as its own block, with "see over" printed where it starts |
| `TickBox` | `CheckBox` (`send_chit.gd`, `UiKit.check`) | A printed square; a click draws a tick in ink, another click crosses it out |
| `AmountRow` | `SpinBox` (`ward_ledger.gd`) | A printed row of amounts (the steps the ward share allows); ring one |
| `Blank` | `LineEdit` (`store_view.gd` shelf labels) | A printed line. Clicking it takes keys: letters write in the clerk's hand, Backspace rubs out, Enter or a click elsewhere finishes. Built on `_gui_input` with key events, with no `LineEdit` inside. Respects the existing length limits |
| `NotesPage` | `TextEdit` (`file_dialog.gd` notes) | The file's notes pages, ruled, in the clerk's hand; typing as `Blank` with Enter for a new line; text that reaches the foot of a page flows onto a new notes page |

`Main._typing()` returns true while a `Blank` or `NotesPage` has the keys, as it does for text boxes today.

### 6.4 Stamp boxes (UX-E5)

`desk/stamp_box.gd` keeps its API and groups, and changes its look only: a printed box in faded brown with a small printed label under it ("Guild seal", "Rank", "Missing"). No button border, no red outline, and no instruction inside the box. When a box is not ready, the reason is printed faintly beside it ("Needs a class and a rank"), not in it. A fee is a printed line in the foot ("Fee for The Mark: 5 c"). The boxes keep the node names they have now.

### 6.5 Quests read in full (UX-F1)

`desk/quest_slip.gd` becomes a `slip` paper: title, tags, fee, due, then everything the slip's hover text holds today, the client's words included, flowing across as many slip pages as it needs. On the board and in the slip tray a slip shows its first page small; clicking it picks it up and shows it full size, pages and all. `quest_slip.tooltip()` is no longer used for hover.

### 6.6 Tooltips (UX-F2)

Hover names a thing and nothing more: at most 40 characters, one line ("The day book", "Jory Brask"). Everything the 92 tooltips carry today that the player needs goes onto a paper or into speech: the examiner's dates and closing day onto the calendar's notice page, the spike's list onto the spike (clicking it fans the slips out), who is in each bed onto the Infirmary paper, a stamp box's reason beside it. `test_ui_allowlist.gd` gains the check.

### 6.7 Every paper, ported

One commit each, in this order. Keep the node names in the right column.

| Paper (today's file) | Kind | Notes | Names to keep |
| --- | --- | --- | --- |
| Notice (`notice_dialog.gd`) | `notice` | Thirteen kinds; each heading printed on the page | Existing |
| Day book (`desk/day_book.gd`) | `ledger` | Lines run down the left page then the right; turn for more | `DayBook` |
| Tracking book (`desk/tracking_book.gd`) | `ledger` | One party per block. Missing and Deceased boxes per row as now | `Missing_<id>`, `Dead_<id>`, `Search_<id>` |
| Stock ledger (`armoury_dialog.gd`) | `ledger` | One row per thing | `Armoury` |
| Cash box (new) | `ledger` | Section 5.3 | `DeskBudget` |
| Posting form (`interview_dialog.gd`) | `form` | Fills in as the client talks; rating stamp box and seal in the foot | Existing |
| Quest slip (`desk/quest_slip.gd`) | `slip` | Section 6.5 | `Slip_<id>`, `DeskSlip_<id>` |
| Sign-up form (`sign_up_dialog.gd`) | `form` | Class as a `Choices`; rank by the rank stamps; The Mark and Sign boxes in the foot | Existing |
| File (`file_dialog.gd`) | `file` | Sections on their own pages: who they are, record, health, kit, notes. The room orders stay in the file as printed order lines with seal boxes. The chat already left in layout stage 2; remove anything left of it | `FileRank`, `Notes`, `Report`, `Fact_*`, `Kit_*` |
| Dispatch form (`desk/dispatch_form.gd`) | `form` | Kit as `TickBox` rows; the one `OptionButton` becomes `Choices` | `Offer`, existing |
| Debrief sheet (`debrief_dialog.gd`) | `form` | Loot as `TickBox` rows; the haggle bar stays, drawn as a printed scale (`haggle_bar.gd` restyled) | `CloseDebrief`, `Buy_*` |
| Bill of sale (`trade_dialog.gd`) | `form` | Buy and sell as `TickBox` rows; totals in the foot | Existing |
| Send chit (`desk/send_chit.gd`) | `order` | Room, purpose, focus, partner and drill as `Choices`; those to drill with as `TickBox` rows | Existing |
| Infirmary paper (`views/rooms/infirmary_paper.gd`) | `form` | Who and what to look for as `Choices` | Existing |
| Ward ledger (`desk/ward_ledger.gd`) | `form` | Share as an `AmountRow` | Existing |
| Appraisal, search and fixture orders | `order` | As now, on paper | Existing |
| Strongbox paper (`desk/strongbox_paper.gd`) | `form` | As now, on paper | Existing |
| Recall note (`conversation_view.gd` `RecallNote`) | `notice` | Laid on the right side in the talk view | `RecallNote`, `RecallEntry` |

## 7. Part 4: The talk view (UXD-5, UXD-6, UXD-9 to UXD-14; clears UX-C1 to UX-C6, UX-D1 to UX-D4, UX-G1)

### 7.1 `views/talk_view.gd`

A view registered as `"talk"`. `Main._begin_counter()` goes to it with `push_in` once the person has arrived at the counter (after `_on_talker_arrived`, so the walk is still seen in the hall), or at once in a room. `_end_counter()` and `_put_aside()` go back with `pull_out` to the view it was entered from (`_counter["where"]`). `_show_talk_layer()`, the notepad and the counter-talk use of `bubbles` go.

Geometry at 1920 by 1080 (on a taller window the extra height goes to the bubble column and the desk):

| Part | Where | What |
| --- | --- | --- |
| Left half | x 0 to 960 | A backdrop: the hall wall seen close behind the counter, or the room's own backdrop in a room. The counter top across the bottom 180 pixels, drawn in front of the person |
| The person | Centred at x 480, portrait 384 × 480 with its bottom 60 pixels behind the counter (y 480 to 960) | Section 7.2 |
| The bubble column | x 120 to 840, from y 24 down to the top of the portrait less 12 | Section 7.3 |
| Right half | x 960 to 1920 | The desk surface, with the question sheet at the right (x 1514 to 1904, y 40) and the dealing's paper at its left (x 976 to 1516, y 40); the stamp rack along the bottom edge |

### 7.2 The person

- Drawn from `Portraits.talk(id, look, condition)` (section 9). One person: centred.
- **Several people** (a debrief, a dispatch with those called over, an overheard pair): whoever spoke last is centred at full size; the rest stand as busts (the file crop, 64 × 64 at 3 times, 192 pixels) to either side along the counter, in the order they stand in the hall. When someone else speaks, the two swap places with a 0.2 second slide (B6).
- Their mood is shown only by what they say and, when portraits have expressions later, by their face. No mood word (UX-E3).
- Clicking the person opens their option tags (section 7.7).

### 7.3 The bubble column (UXD-10, UXD-10a, UXD-10b)

New `ui/talk/bubble_column.gd`, laid over the left half.

- The newest bubble sits at the bottom of the column, just above the head. Each new bubble pushes the others up with a 0.15 second slide; a bubble that passes the top of the column is gone from the screen (it is on the transcript).
- **Their lines** lean left: the bubble's left edge at x 120, tail at its bottom left pointing down toward the person. **The clerk's lines** lean right: right edge at x 840, tail at its bottom right pointing toward the desk. With several people, their bubble's tail points at whoever said it, and the bubble carries their name in small print above the words.
- **One style per side, fully opaque** (UX-C2, UX-C4): parchment (`SPEECH_PAPER`) with a dark outline for them, tan (`CLERK_PAPER`) for the clerk. Narration is a centred line in faint italic print across the column, with no bubble.
- Width: as wide as the words need, at most 480 pixels. One text size (22 pixels). Asides and lie markers under their line in 18-pixel faint ink, inside the bubble, exactly as `conversation_view` shows them now (CTR-7, LIN-7, HON-5). Italics for a marked lie as now.
- Clicking one of their bubbles is the recall action (REC-1): `recall_requested(line_index)`, as `bubbles.gd` does today. The recall note is laid on the right half over the paper.
- A dealing taken up again shows its last two lines afresh, as `_bubbled` does now.

### 7.4 The question sheet (UXD-6, UXD-11, UXD-11a)

New `ui/talk/question_sheet.gd`, a `sheet` paper on the right of the desk, replacing `desk/notepad.gd` and the choice half of `conversation_view.gd`. It reads `conversation_view()` as they do.

- **Head:** the person's name printed, and the tone dial at the top right.
- **Body:** the topics under their headings, printed. Each topic shows one wording: the line the clerk would say in the dial's tone (the `ask.<approach>` text the simulation already supplies through the choices; no new lines). Clicking a topic says it. Keys 1 to 9 still pick, in reading order, but no numbers are printed (UX-D2).
- A topic that cannot be raised now is printed faint.
- "Others..." becomes the next page: the older quests and people are printed there, and the sheet's corner turns to them.
- A choice made in steps (a rumour to start, an invention) replaces the topics with a short printed form of `Choices` for each pick, then "Say it" as a printed line to click.
- Choices that are not topics (goodbye, answers in an interview, offers) are printed at the foot of the sheet's page as plain lines in the clerk's hand.
- Node names kept: each choice is still `Choice_<id>` (colons to underscores), headings `Heading_<name>`, the step heading `PickHeading`, the container `Choices`.

**The dial** (`ui/talk/tone_dial.gd`): a small brass dial printed into the sheet's head, with three marks, "Warm", "Businesslike" and "Pressing", round its face and a pointer. Clicking it turns the pointer to the next mark (a short click and turn); right click turns it back. It sets `approach` exactly as the tabs did, keeps its setting between conversations, and emits `approach_changed`. The wordings on the sheet change at once to match. Node name `Approaches` stays on the dial; each mark keeps its old tab's name so tests can press it.

### 7.5 The transcript (UXD-13)

The back of the question sheet. Tab, or clicking the sheet's turned-up top corner, turns it over (a 0.2 second flip); Tab again turns it back. It holds every line said in this dealing, theirs in print and the clerk's in the clerk's hand, paged with the sheet's page turning, newest on the last page, which it opens at. Clicking one of their lines is the recall action, as now. Node names `TranscriptPage` and `Line_<index>` stay.

### 7.6 Each kind of dealing

| Dealing | Left half | Right half |
| --- | --- | --- |
| A chat with an adventurer, staff member or coworker | The person | Question sheet |
| A client (`interview`) | The client | Posting form, question sheet |
| An applicant (`sign_up`) | The applicant | Sign-up form, question sheet |
| A returned party (`debrief`) | The party (7.2) | Debrief sheet, question sheet |
| A tradesperson (`trade`) | The trader | Bill of sale, question sheet |
| Dispatch (7.8) | Those called over | Dispatch form, the slip clipped to it |
| Someone asking for work or a word | The person | Question sheet; the slip they brought, if any |
| Overheard at a table (7.9) | The pair or group | The transcript side only |
| In a room | The person, against the room | The clipboard (7.10) |

The file can be opened from the person's tags during a dealing: it is laid on top of the dealing's paper, which stays under it with its edge showing; clicking the edge brings it back to the top. At most the question sheet and two papers are out at once (B5).

### 7.7 Option tags (UX-G1)

`option_tags.gd` keeps its options and node names. The tags lose their numbers ("Talk", not "1. Talk"); number keys still pick in order. In the talk view, clicking the person opens the same tags beside them.

### 7.8 Dispatch in person

Dispatch keeps its rules (DSP-1 to DSP-9). Taking a slip down from the board, or answering someone who brought one, lays the dispatch form on the desk lip as a small waiting form in the base view. Clicking it, or calling someone over (they walk to the counter as now), enters the talk view in dispatch mode: those at the counter on the left, the form on the right. Their answers to the offer come as bubbles. Esc steps back to the base view to call others; the form waits on the desk lip. Sending someone back to their seat is their tag's "Send back", as now.

### 7.9 Overheard talk

At the tables in the base view, overheard lines show as small bubbles (section 8). Clicking a bubble or the table's mark opens the talk view with those talking at the table as busts, the exchange in the column, and the transcript side of a sheet with no topics on the right. Esc goes back.

### 7.10 Rooms and the clipboard (UXD-12)

In a room, the talk view's left half is the room's own backdrop and the right half is a clipboard drawn over the room's right side (no desk): the question sheet and the tone dial on it, and any order the dealing needs (the send chit, the Infirmary paper, a drill or reading order), turned to with tabs printed on the clipboard's edge. The seal is on its cord at the clipboard's foot (STP-9), with the rank stamps beside it when an exam needs them.

## 8. Part 5: Speech in scenes (clears the rest of UX-C)

`bubbles.gd` stays for speech outside the talk view: the hall's tables, refusals and answers in the hall and rooms, the warden, the examiner, and exams played in rooms.

- **Fully opaque**, in the two styles of 7.3. No alpha anywhere, no 0.82 for older bubbles (UX-C2).
- **A column per speaker:** each speaker's bubbles stack above their head, newest lowest, at most three; older ones leave at the top. They never move away from their speaker to dodge another bubble; instead, a bubble that would overlap another speaker's is narrowed and, if it still overlaps, waits until the other has gone (UX-C3).
- **Every bubble keeps its tail** (UX-C3).
- **The clerk in a scene** has no body: the clerk's lines stack at the right edge of the screen, above the stamp rack, with the tail pointing down-right (UX-C1).
- **Name tags** are hidden while a bubble covers them (UX-C5).
- Table bubbles keep a smaller width but the same text size.

**Exams in rooms** keep their scene (`exam_scene.gd`: candidate, proctor, slate). Their lines use these bubbles. The moves that were on the notepad are printed on an exam sheet on the room's clipboard (7.10), as a `sheet` paper with the moves as lines to click; the slate stays chalk.

## 9. Part 6: Talk portraits (UXD-14)

New `ui/art/portraits.gd`:

```gdscript
const SIZE := Vector2i(128, 160)                       # art pixels
static func talk(id: String, look: int, condition: String) -> Texture2D
static func bust(id: String, look: int, condition: String) -> Texture2D   # 64 x 64, for files and side figures
```

- **Drawn portraits:** if `res://art/portraits/<id>.png` exists (128 × 160), `talk()` loads it. An optional `res://art/portraits/<id>.json` gives `{"bust": [x, y, 64, 64]}`, the rectangle `bust()` cuts for the file; without it the cut is `[32, 8, 64, 64]`. `<id>` is the adventurer, staff or townsperson id in `data/`. Condition overlays (bandage, sling) are drawn by code over a drawn portrait at the anchor `{"head": [x, y]}` in the same json, if given; otherwise none.
- **Stand-ins:** with no file, `talk()` builds one from `Figures.image(figure, look, condition)`: the sprite's top 40 rows scaled by a whole number to fit the frame, centred, on transparency, so every character works from the first commit. `bust()` cuts the stand-in the same way.
- `file_dialog.gd`'s `_portrait()` and the hall's busts use `Portraits.bust()`.
- Add `art/portraits/README.md`: the size, the file names, the json keys, and that generated characters get layered portraits later (art asset list groups 4 and 5 to be updated by David's art plan).

## 10. What goes and what stays

| Today | After this brief |
| --- | --- |
| `ui/modal.gd`, `ui/desk/desk_paper.gd`, `ui/paper_scroll.gd` | Deleted. `ui/paper/` replaces them |
| `ui/desk/notepad.gd` | Deleted. `ui/talk/question_sheet.gd` and `tone_dial.gd` |
| `ui/conversation_view.gd` | Reduced to the transcript and recall logic the question sheet and its back use, or folded into them |
| `ui/bubbles.gd` | Restyled for scenes (section 8). Counter talk uses `ui/talk/bubble_column.gd` |
| `ui/hands.gd` | The boxes go; things follow the pointer |
| `ui/views/desk_view.gd` | The hall and the desk lip only |
| `ui/views/desk_top_view.gd`, `ui/views/talk_view.gd`, `ui/picture.gd`, `ui/art/paper_art.gd`, `ui/art/portraits.gd` | New |
| `ui/views/shelf_view.gd` | Gains the cash box, pouch and drawer |
| `ui/hall_scene.gd`, `ui/art/hall_art.gd` | Redrawn for the new grid and the left-wall board |
| `ui/option_tags.gd` | Numbers gone |
| `ui/desk/stamp_box.gd` | New look only |
| Every paper | Ported (6.7) |
| `ui/window_fit.gd`, `project.godot` | Section 4 |
| `sim/` | Unchanged |

## 11. Tests and tools

- **Every simulation test passes unchanged.** That is the proof no rule moved.
- **`tests/test_picture.gd`:** `visible_rect` at 1920 by 1080, 1920 by 1200 and 2560 by 1080; every view lays out inside it with nothing clickable within 16 pixels of its edge, at 1920 by 1080 and at 1920 by 1200.
- **`tests/test_window_fit.gd`:** rewritten for the sizes in 4.2.
- **`tests/test_paper.gd`:** paging (blocks flow, text splits between lines, a split never loses or repeats a line), the foot on every page, turning by corner, arrows and Page keys, the page kept across a redraw, stamps kept per page, an old save's marks on page 0.
- **`tests/test_paper_fit.gd`** replaces `test_ui_fit.gd`, `test_fit.gd` and `test_paper_scroll.gd`: opens every paper in 6.7 with the worst case the data allows (keep the worst-case helpers in `tests/helpers.gd`) and checks that every block is on some page, nothing is outside its page, every page fits its view, and no block is taller than a page.
- **`tests/test_no_widgets.gd`:** plays a scripted week through the screen and, at every step, walks the whole tree: no `ScrollContainer`, `OptionButton`, `CheckBox`, `SpinBox`, `LineEdit`, `TextEdit`, `ItemList` or `PopupMenu`; no `ColorRect` dimming the screen; no `Control` with `modulate.a` or a style colour alpha below 1 on any bubble; no `tooltip_text` over 40 characters or one line.
- **`tests/test_fields.gd`:** `Choices`, `TickBox`, `AmountRow`, `Blank` and `NotesPage` by mouse and keys; `Main._typing()` while writing.
- **`tests/test_talk_view.gd`:** entering on arrival and leaving to where it was entered from; one person centred; several with the speaker centred and swaps; the column (newest lowest, sides, no overlap, opacity, tails, narration line, asides and lie italics, recall by click); the sheet (wordings follow the dial, faint topics, "Others..." on the next page, step choices, keys 1 to 9); the dial (cycle, right click back, kept between conversations); the transcript (Tab, paging, opens at the newest page, recall); each dealing in 7.6; rooms with the clipboard.
- **`tests/test_bubbles.gd`** (scenes): opaque, a column per speaker, never two overlapping, tails kept, name tags hidden under bubbles, the clerk's lines at the right edge.
- **`tests/test_desk.gd`, `tests/test_views.gd`:** rewritten for the base view, desk top, under the desk and the moves table in 5.5; the hall is at least 75% of the visible height; nothing in the base view or on the desk top carries text.
- **`tests/test_portraits.gd`:** a stand-in for every cast member, staff member and a generated adventurer, at the right size; a fixture PNG in `tests/fixtures/portraits/` loads and its json bust rectangle is used.
- **Rewrite** every test that finds `Notepad`, `Pad`, `NotepadTitle`, `Bubble_`, `ChoiceScroll`, an `OptionButton` or `CheckBox`, a dialog's `_dim`, or the old desk objects' readouts (16 test files reach the notepad, 11 the bubbles, 5 an `OptionButton`). Every case they cover today stays covered, the month played through the screen above all. Because names are kept (6.7, 7.4, 7.5), most rewrites are a changed path to the same node.
- **`tools/screenshot.gd`:** run with `xvfb-run -s "-screen 0 1920x1200x24"`. Saves the base view, the desk top, under the desk, the board, the hallway, each room, and with `--dialogs` every paper kind (first and second page of a long one), the talk view for each dealing in 7.6, a room talk with the clipboard, and an exam in a room. Each at 1920 by 1080 and 1920 by 1200.
- **`tools/random_player.gd` and `tools/play_month.gd`:** unchanged. A random six-month campaign gives the same report as before for the same seed.

## 12. README and documents

- **Status table:** milestone 35, "The UX rework: the hall view, paper with pages, and the talk view (`docs/design/ux-rework-build-brief.md`)".
- **"How to play":** rewritten for the base view, looking down to the desk top and under the desk, the board on the left wall, papers and turning pages, filling forms by ringing and ticking, the talk view, the question sheet, the dial and the transcript, and the clipboard in rooms.
- **"Project layout":** the new and removed files, `art/portraits/`, and the new design documents.
- **"Rules the brief left open":** the decisions in section 14.
- **`docs/design/layout-requirements.md`:** mark SCL-1 to SCL-8, WIN-2, WIN-3, WIN-6, VIS-4, DSK-1, DSK-2, DSK-4, BRD-9, CTR-2 to CTR-5, CTR-8, CTR-12 and MNU-4 as superseded, each pointing at its UXD number.
- Add `ux-audit-2026-12-03.md`, `ux-direction-2026-12-03.md`, `ux-rework-build-plan.md` and this brief to `docs/design/`.

## 13. Not in this brief

- Drawn art of any kind beyond loading portraits if they appear: the hall, desk, papers and stand-ins stay code-drawn placeholders for David's art.
- Layered portraits for generated characters, and portrait expressions.
- Any change to what can be said, any new line, or any change to a rule.
- The guild master's office.

## 14. Decisions this brief takes

Each is a default for the build. David can change any of them.

1. **B1. The calendar and the tally slate go on the hall's back wall** as pictures, read close by clicking (they were on the desk, which no longer shows in the base view).
2. **B2. The candles and the stamp rack stay on the desk lip** in the base view, the only things there besides a waiting dispatch form.
3. **B3. A paper's foot is printed on every page,** so stamp boxes, fees and totals are always in reach without turning back.
4. **B4. The question sheet and the dealing's paper lie side by side** on the right half, the sheet at the far right.
5. **B5. At most the question sheet and two papers are out at once** in the talk view; the file goes on top of the dealing's paper with its edge showing.
6. **B6. With several people, whoever spoke last is centred** and the others are busts to either side; they swap when another speaks.
7. **B7. Narration is a line of faint italic print** across the bubble column, not a bubble.
8. **B8. Dispatch waits on the desk lip** while people are called over; the talk view shows those at the counter with the form.
9. **B9. Exams in rooms keep their scene;** their moves go on an exam sheet on the clipboard.
10. **B10. Hover text names a thing and nothing more,** 40 characters at most.
11. **B11. Right click on the dial turns it back;** right click with things in hand puts the last one back.
12. **B12. Typing into a blank or the notes is built without text widgets,** from key events, so the no-widget test can hold.
13. **B13. Stand-in portraits use the sprite's top 40 rows** at a whole-number scale until a drawn portrait exists.
14. **B14. A 16:10 window gives its extra height** to the hall in the base view, the bubble column and the desk in the talk view, and more desk on the desk top.

## 15. Suggested pull requests

1. **The picture:** section 4, `picture.gd`, the window, fonts and Caveat, every view re-laid at the new size with today's layout, tests.
2. **Paper:** `ui/paper/`, paper art, the field controls, stamp boxes, the fit and no-widget tests, and the first three papers (notice, day book, tracking book).
3. **Every other paper:** the rest of 6.7, one commit each, quest slips in full, tooltips cut down.
4. **The base view:** section 5: the hall redrawn at 80% with the board on the left wall, the desk top, under the desk with money and the drawer, hands and messages, name tags.
5. **Portraits:** section 9.
6. **The talk view:** section 7: the view, the column, the question sheet, the dial, the transcript, every dealing, dispatch, overheard, rooms and the clipboard; the notepad deleted.
7. **Scenes:** section 8: bubbles restyled, exams on the clipboard.
8. **The rest:** clean-up of deleted files, the README, the screenshot tool, the design documents.

Each pull request leaves the game playable and every test passing.

## 16. Done when

- Every test passes headless: the 1,327 there today, rewritten where section 11 says with none dropped, and the new ones. A random six-month campaign gives the same report as before for the same seed.
- At 1920 by 1200, played by hand for a week, every check at the end of the audit holds:
  - the hall takes most of the screen, and no name or bubble overlaps another;
  - no paper scrolls, and every long paper has pages to turn;
  - no dropdown, check box, spinner, scroll bar, dimmed overlay, labelled button box or tooltip-only information appears;
  - talking takes no fixed block of the screen, at the desk or in a room;
  - a quest reads in full from its slip.
- In that week: a client is seen and a quest posted, slipped and pinned; an applicant is signed up with The Mark; a party is called over, offered and sent; a debrief is taken with loot bought; a tradesperson is dealt with; a long chat is read back on the transcript's second page; someone is talked to in the yard and sent to the Magic Room from the clipboard; an exam is run in a room; an overheard exchange is opened; the tracking book is read from the drawer; and each day is ended at the candles.
