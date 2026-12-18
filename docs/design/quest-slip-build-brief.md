# Quest Slip Build Brief: the Two-Sided Slip, Dispatch Leaned In and the Gauge

Draft 4, 18 December 2026; David answered all three of draft 1's questions (section 16). For the Claude Code sessions that build the quest slip's redesign, and for David.

This brief turns David's choices on the quest slip mockups into work. It was checked against the code at 4866baf. The mockups are on the Design canvas "Quest slip redesign mockups"; the six decisions taken there are QD-1 to QD-6, and David's answers to draft 1's three questions are QD-7 to QD-9 (section 4). They are fixed. Where they leave a detail open, this brief decides it and lists the decision in section 12 (QB-1 onward), so David can overrule it before or during the build. Stages are QS1 to QS6, so they are not confused with the desk stages DS1 to DS7.

Drafts 2 to 4 take in David's answers to draft 1's three questions. The counter's dispatch form drops its cover words and its gauge line too (QD-7, built with QS5). The board's small slip takes the canvas's changes, in a stage of its own (QD-8, stage QS6). The words stand as written (QD-9). No questions are open.

Line numbers below are as of 4866baf and will drift; the function names will not.

---

## 1. What this delivers

When it is done:

- **The read slip** (a slip picked up from the board, the tray or the desk) is one sheet of 130 by 180 art pixels with two sides. The front is what the clerk dispatches by: the title and rating, the fee, when it is due, the party it takes, the lines, a key to the lines, and the trip. The back holds the client's request in their own words, the clerk's notes from the counter, and both ratings.
- **Each line says plainly** who must meet it and what a shortfall costs: "Arcane 3, one member" over "if short, risks the job". The key under the lines explains only the rules that slip uses. A level the client did not give reads "Arcane, level not given, one member".
- **Each line carries its tag's mark**, a small picture painted in code and printed beside it.
- **Dispatch happens leaned in.** The job's slip is 130 by 240: the read sheet's front, with the party and the kit written in the clerk's hand as folders go down and pieces are dropped, and the buttons at its foot. Four files lie beside it, two each side, overlapping a little to clear the lever.
- **The gauge** is a brass instrument that slides up out of a slot in the desk's back edge, directly above the job's slip and centred on it, covering the middle of the hall's strip while it is up. Its needle swings left to right over a band from red through yellow to green; every line met puts it at the right. Under the dial, a window for each line shows what is lacking: green met, yellow short with a pip for each level, red when nobody has it.
- **Nothing printed changes by itself.** The cover words and the gauge line leave the job's slip and the counter's dispatch form.
- **The small slip on the board** shows its fee in full ("210 copper") and when it is due in words, in red with 3 days or fewer left, so a slip running out shows from across the room. "debriefed" takes the place of the lone "!", and a lapsed slip says "lapsed day 9" as well as going grey.

The game's rules do not change. The only work under `sim/` is in `PuzzleView`: what it shows, in new fields and new words.

## 2. Where to start

- **Base:** the default branch once this brief, with `docs/design/quest-slip-pictures/`, has merged into it.
- **Read first:**
  - **The canvas**, "Quest slip redesign mockups" (https://claude.ai/artifact/Ufjdeo2EJ49xupfP4pkkys). It is private to David; a session working for him can open it with the artifact tools. The boards built here are "Option B", "Wording", "States", "Dispatch, leaned in, 130 wide" and "The gauge on the desk". The boards marked "set aside" (Option A, dispatch at 90 wide, the gauge on the slip) are not built. Everything the build needs is written in this brief; the canvas shows the look.
  - **`docs/design/quest-slip-pictures/`**: the gauge at four readings (`gauge_nobody_yet.png`, `gauge_bryn_and_corvin.png`, `gauge_all_three.png`, `gauge_every_line_met.png`, at 3 screen pixels a pixel), the gauge over the slip's place at true size on the leaned-in desk (`gauge_over_the_slip.png`, 600 by 1080, the slip's place left blank), the rise in three frames (`rise_1_down.png` to `rise_3_up.png`), the tag marks and a window's states (`marks_and_windows.png`), and `gauge_sketch.py`, the Python sketch they were drawn with, which gives every size, colour and angle exactly.
  - `docs/design/desk-build-brief.md`, sections 8.1 (leaning in, as built), 9.1 (the lever, the hatch and a kit rising) and 10.1 (dispatch at the desk, as built).
  - `docs/design/dispatch-puzzle-build-brief.md`, 6.5 (the cover words and the gauge as asked) and 10.10 (missing lines, K-61).
  - `CLAUDE.md` on running the tests.
- **In `sim/`**, the view only:
  - `puzzle_view.gd`: `slip()` (:30), `cover()` (:62), `_row()` (:170), `_line_view()` (:188).
  - `cover.gd`: `line_cover()` and `gauge()` (:176), read and not changed.
  - `simulation.gd`: `cover_view()` (:959) and `quest_view()` (:2954).
- **In `data/`:** `reports/puzzle.json` (every word on the slip's lines and the gauge), and `reports/automatic_rooms.json` (`hurt_gauge`).
- **In `ui/`:**
  - `desk/quest_slip.gd`: `fill()` (:63), which fills the read slip, and `words()` (:106). `make()` (:18), the small slip on the board, is QS6's, and `due_short()` (:136), which nothing calls today, becomes its due words.
  - `desk/desk_slip.gd`: `show_job()` (:57), the lines as `PuzzleLine%d` (:85), the `Gauge` label (:91), `_line_form()` (:141).
  - `desk/dispatch_form.gd`: its lines (`PuzzleLine%d`, :183), its `Gauge` (:187), `refresh_lines()` (:700) and `_show_cover()` (:817), which reads `cover_for` (:77, set at `main.gd:404`). It prints the new words from QS1, and QS5 takes its cover and its gauge off it (QD-7).
  - `views/desk_view.gd`: the places (`RACK` :145 to `HATCH_AT` :187, with `FOLDER_SLOTS` :159, `WORK_AT` :165, `ROW_PLACES` :166, `STRIP` :178, `SPREAD` :180, `LEAN_SECONDS` :181, `LEVER_AT` :186); `leaning` (:223); the strip's catcher (:307); the job's slip (`_job_holder`, :441 to :448); the lean (`lean_in` :754, `lean_out` :772, `_lean_to` :796, `on_desk` :811, `_lay_lean` :819, where `_job_holder.visible` is set at :830); `job_rect()` (:1005) and `on_job_slip()` (:1023).
  - `main.gd`: the slip reader (`slip_reader`, :990, filled at :3642), the job's wiring (:730 to :734), `_on_stamp_dispatch` (:1312), `_open_dispatch` (:1401), `job_row` (:1482), `job_kit` (:1491), `_show_job` (:1568, the cover at :1609), `_end_job` (:1623), `call_row_over` (:1638), `_on_dispatch_requested` (:2599), `_lever_step` (:2758), `level_view` (:4641), `_step_back` (:5012).
  - `paper/paper.gd`: `SIZES` (:33), `SMALL_KINDS`, `start_page()` (:295), and the page count, "1 of 2" (:436).
  - `desk/hatch.gd` and `desk/lever.gd`: how a thing rises through the desk, and the lever's clunk, a short sound made in code.
  - `art/kit_art.gd`, `art/pixel.gd`, `art/palette.gd`: how a fixture is painted at art size.
  - For QS6: `views/board_view.gd` (`make()` for a slip at :170, and for a notice at :263, which hides its `Fee` and `RatingStamp`); `layout.gd` (the slips' states, :10 to :18, and `slip()`, :119); `main.gd:3711`, where a slip still on the board goes `"lapsed"`.
  - `ui_kit.gd`: `HAND_FONT` and `HAND_INK` (:53, :55), `deadline_text()` (:521), `known_truth()` (:533), and the hover's cut at 40 characters (:436).
- **Tests that pin today's slip**, and will change:
  - The words: `test_puzzle_view.gd` (a line as "%s 3, best, for the job"; the gauge's sentences) and `test_missing_lines.gd` (:41, :99, :160).
  - The job's slip: `test_desk_dispatch.gd` (`PuzzleLine`, `Gauge`, `ROW_PLACES`, `WORK_AT`) and `test_ui_missing_lines.gd` (`PuzzleLine`); and, through `job_slip`, `test_ui_drills.gd`, `test_talk_view.gd`, `test_dispatch_counter.gd`, `test_ui.gd` and `test_play_faults.gd`.
  - The read slip: `test_map_view.gd`, `test_board_view.gd`, `test_ui.gd` and `test_paper_fit.gd`.
  - `cover_view` and the gauge's words: `test_automatic_rooms.gd` (someone hurt), `test_enchant.gd` and `test_missing_lines.gd`.
  - The rule and line words, to check: `test_books.gd`, `tests/helpers.gd` and `tests/book_fixtures.gd`.
  - The hatch and the lever: `test_lever.gd` and `test_repute.gd`.
  - The small slip: `test_board_view.gd` (a lapsed slip, :157) and `test_layout.gd` (the layout's shuffle, :52).
  - The golden master digests `sim.view()` at the end of every day (`tools/golden.gd:302`), and a slip's lines are in it.
- **Other work in flight:** none on these files when this brief was written.

## 3. House rules this work must keep

Breaking any of them is a bug.

1. **No change to the game's rules.** Under `sim/`, only `puzzle_view.gd` changes, and only in what it shows: new fields and new words, and, with QS5, the sentences nothing prints any more (QB-20). The cover, the shortfall, the resolution and the risks stay as they are. If anything else seems to need a change, stop and ask David.
2. The screen reads only the view functions, as now: the slip from `quest_view`, the cover and the gauge from `Simulation.cover_view(quest_id, member_ids, kit_uids)`. The screen does no sums of its own on the cover.
3. **Only what the clerk knows** (CON-3). The gauge shows only what `cover_view` shows: a blank line has no window and leaves no sign of how many there are, and a line whose level was not given shows no shortfall.
4. **Nothing printed changes by itself** (QD-5). Print is set when a paper is filled. What changes while the clerk works is shown by the gauge, or written in the clerk's hand by the clerk's own act: a folder put down, a piece dropped, a line written.
5. **The motion decides nothing** (desk brief, rule 3). The gauge rising and sinking, the needle swinging and a window turning change nothing in the game.
6. Art is painted in code in `ui/art/`, at art size, shown at `Pixel.SCALE` (3 screen pixels to an art pixel), the same every time for the same inputs. **Nothing rotates**: the needle is painted afresh at each angle it is drawn at.
7. **Nothing on the desk carries printed words** (UX-B2), the gauge included. Its marks are pictures; its words are hovers of at most 40 characters.
8. **Click shortcuts stay** (desk brief, rule 6): clicking a person still brings their file, and every drop has a click that does the same.
9. Node names that tests find stay where the thing still exists: `SlipReader`, `JobSlip`, `PuzzleLine%d`, `PutBack`, `CallThemOver`, `Charter_<id>`.
10. Tests are GUT tests, run as `CLAUDE.md` says. A new source or test file goes in `tests/modules.json`. Read the summary, not the exit code.
11. The README is kept current. Design documents and the game's words use no em or en dashes, and no colon in place of one. The words this brief gives are David's, approved as written (QD-9); a word a builder must add beyond them is a draft for David.
12. The layout record (`ui/layout.gd`) stays looks only, and nothing under `sim/` reads it. A new key joins the shuffle in `tests/test_layout.gd`.

## 4. The decisions it builds

David's: QD-1 to QD-6 on the canvas, QD-7 to QD-9 in answer to draft 1. They are fixed.

| # | Decision |
| --- | --- |
| QD-1 | The read slip is one sheet of 130 by 180 with two sides. The front is for dispatch. The back has the client's request, in their words, and the notes. The slip on the board stays small, as now |
| QD-2 | Each line names who must meet it: one member, every member, or the party's total. Under the lines a printed key explains only the rules that slip uses |
| QD-3 | Each line says what a shortfall risks: "if short, risks the job", "if short, risks injury", "if short, risks delay" or "if short, risks the fee" |
| QD-4 | Dispatch leans the view in. The job's slip is 130 by 240. The four files overlap a little to clear the lever |
| QD-5 | The gauge is a thing on the desk, not print; nothing printed changes by itself. It slides up from the back of the desk and stands directly above the slip, in the middle. While it is up it covers the middle of the hall, and that is fine. Its needle runs left to right, red to yellow to green, every line met at the right |
| QD-6 | Under the dial, a window for each line shows what is lacking: green met, yellow short with a pip for each level, red when nobody has it. Each line's tag mark is printed beside it on the slip, and shown in its window |
| QD-7 | The counter's dispatch form drops each line's cover and its gauge line too, by QD-5 (draft 1's question 1, answered 18 December 2026) |
| QD-8 | The board's small slip shows the fee in full ("210 copper"), when it is due in words and in red at 3 days or fewer, "debriefed" in place of the "!", and "lapsed day 9" on a lapsed slip, as the canvas's "Board" drew it (draft 1's question 2, answered 18 December 2026) |
| QD-9 | The words this brief gives, in section 5 and in its stages, stand as written (draft 1's question 3, answered 18 December 2026) |

## 5. Stage QS1: the words and the view (QD-2, QD-3)

- **`data/reports/puzzle.json`** takes the new words, approved as written (QD-9). The file's `draft` stays true for the words in it this brief does not touch (`party`, `skills`, and the Bestiary's rules under `facts`), and its `about` says which words David approved, and when.
  - `line`: "{tag} {level}, {rule}"; `line_hidden`: "{tag}, level not given, {rule}", in place of the "?" a line has now, so `level_hidden` goes.
  - `rules`: `best` "one member", `everyone` "every member", `sum` "party total".
  - `risk`: "if short, {stake}", with `stakes`: `job` "risks the job", `blood` "risks injury", `time` "risks delay", `reward` "risks the fee".
  - `was_hidden`: "was hidden, {stake}", the second row of a line the debrief found that the slip did not show (QB-11).
  - `key`: `best` "One member: the highest level counts.", `everyone` "Every member: the lowest level counts.", `sum` "Party total: all levels added up."
  - `text`: "{head}; {risk}", the line in one row for what reads it without the paper (`QuestSlip.words()`, the counter form, the debug text).
  - `facts.empty_line`: "________, {rule}".
  - `window` (the gauge's hovers, QB-6): `covered` "{tag} {level}, met"; `short` "{tag} {level}, {short} short"; `nobody` "{tag} {level}, nobody has it"; `unknown` "{tag}, level not given"; `empty` "A line not yet written"; `unproven` ", on their word" (added after the state).
  - `dial`: `levels` "{covered} of {levels} levels met"; `none` "No line it can measure yet".
  - `found` stays "As the party found it".
- **`PuzzleView`**:
  - Every row, written or not and empty or not, gains `tag_id` (the tag's id; "" on an empty line), `rule_id` and `stake_id` (the ids, beside the words already there), `head` (the first row, `line` or `line_hidden` filled in) and `risk` (the second row). An empty line's `head` is `facts.empty_line`. The row's `text` is `head` and `risk` put into the `text` words.
  - A row found by the debrief that `Puzzle.as_asked` had blank gains `was_hidden: true`, and its `risk` is `was_hidden`'s words.
  - `slip()`'s `puzzle` gains `key`: the key's words for the rules the slip's rows use, in the order each rule first appears, each once.
  - `cover()`'s gauge gains `levels` and `covered` (QB-1) and `hurt` (the short names of the members on file as hurt, QB-7). Its `text`, and each row's `cover`, stay until QS5, while the job's slip and the counter form still print them.
- **What prints a line** prints `text` until its own stage changes it: the read slip (QS3), the job's slip (QS4), the counter form (from QS1 on, QB-19). The bestiary and the book of perils may print rule words from the same file; `test_books.gd` says which, and they follow.
- **Worked example** for `levels` and `covered`, from the canvas's mockup (a made-up slip with Arcane 3, one member, and Negotiation 3, one member; Bryn Ashdown with neither skill, Corvin Ashby with Negotiation 2 and Arcane 1, Isaura Vell with Arcane 3). Two judged lines, so `levels` is 6.
  - Nobody called: both lines nobody, 3 each, `covered` 0. The needle at the left.
  - Bryn and Corvin: Arcane 2 short, Negotiation 1 short, `covered` 3. Half way.
  - All three: Arcane met, Negotiation 1 short, `covered` 5. Five sixths.
  - Someone with Negotiation 3 added: `covered` 6. The right end.
- **Tests:** `test_puzzle_view.gd` for every field, the key holding only the rules used, `was_hidden` after a debrief, and the worked example; `test_missing_lines.gd` for the new `text`; a test that every row has a `tag_id`, an empty line's being "".
- **The golden master.** The words are in `sim.view()`, so `test_golden_campaigns.gd` will fail on them. Check that only the words moved (each campaign ends as before: the same days, the same alive, the same money), then record it again with `tools/record_golden.gd` in this stage's pull request and say why. The campaign at scale is recorded again with the last pull request (section 14).

### 5.1 As built

Where QS1's code differs from the text above, or fills in what it leaves open:

- **`stakes` stay** as the books and the beats name them ("time", "the fee", "blood", "the job"): the bestiary prints "for {stake}" with them. The new words are a map of their own, `risks` (`job` "risks the job", `blood` "risks injury", `time` "risks delay", `reward` "risks the fee"), and `risk` reads "if short, {risk}", `was_hidden` "was hidden, {risk}".
- **The golden master** was recorded again: only the daily digests moved, and each everyday campaign ends as before (seeds 1234/99 with 19 alive, 7/3 with 18, 2026/1 with 19, all at day 56).

## 6. Stage QS2: the tag marks (QD-6)

- **New `ui/art/tag_marks.gd`**: the eight marks, 9 by 9 art pixels each, painted from the grids in appendix A, one for each tag in `data/skills.json`. `TagMarks.mark(tag_id, ink: Color) -> Texture2D` paints one in any ink; the slip prints them in `UiKit.INK`, the windows in their own inks (appendix B).
- A tag with no grid (one added to the data later) paints an empty ring, so nothing breaks, and a test fails until it has a mark.
- **On paper** a mark is shown at `Pixel.SCALE`, 27 by 27 screen pixels, at the left of its line and centred on the line's two rows. The mark has a hover with the tag's name.
- **Tests** (new `tests/test_tag_marks.gd`): every tag in the data has a mark; the same tag and ink paint the same picture; no two marks are alike.

### 6.1 As built

- Besides `mark()`, `TagMarks.image(tag_id, ink)` gives the mark at art size and `paint(image, tag_id, x, y, ink)` paints it into another picture, for the gauge's windows (QS5). `picture(tag_id, ink, label)` gives the mark on paper: a `TextureRect` named `Mark`, 27 by 27, with the tag's name as its hover.

## 7. Stage QS3: the read sheet, front and back (QD-1, QD-2, QD-3)

- **A new paper kind**, `quest`, 130 by 180 art pixels, in `Paper.SIZES` and `SMALL_KINDS` (QB-10). `main.gd`'s `slip_reader` becomes `Paper.new("quest")`. A notice read in it (`main.gd:3638`) takes the new size too.
- **`QuestSlip.fill()`** is rewritten in two pages, with `paper.start_page()` between them, so the page count reads "1 of 2" and the folded corner turns the slip over.
- **The front**, top to bottom (the canvas's "Option B"):
  1. The title, as a heading, with the rating stamp (`rating_stamp()`, the clerk's rating) at its right. After a debrief that told the true rank, "really D-rank" in amber (`UiKit.INK_WARN`) beside the stamp (QB-11).
  2. A strip of three small boxes, each a label over a value with a word under it. **Fee**: "570" over "copper". **Due**: "day 20" over "12 days left" (or "Due today", or "none" with no deadline; "Lapsed" on a grey slip). **Party**: the party size recommended, over "allows 1 to 4" with the puzzle on (the slip's `party_min` and `party_max`). After a debrief that told it, "a job for 3" in amber under the Party box.
  3. **"The job needs"** (or `found`'s words after a debrief), then each line: its mark at the left; `head` in print; `risk` under it in small print, `UiKit.INK_FAINT`, or in amber when it is `was_hidden`. Each line keeps the name `PuzzleLine%d`.
  4. **The key**, under a thin rule: each of `key`'s lines in small faint print.
  5. **The trip**: "By the low road" (the road's words, or nothing without a road), then three cells, "6 days there", "2 days' work" and "6 back", then "Home in about 14 days."
  6. "Sent out once before." (or "twice", or "{n} times") in faint print, when the job has been sent out before.
  - With the puzzle off there are no lines and no key: in their place, the tags, each as its mark and its name.
  - With the puzzle off, what a debrief said of hidden hazards (`known_truth()`'s "hidden hazard: …", "no hidden hazard" or "nothing said about any hazard") goes under the tags, in amber. With it on, a hidden hazard the debrief found is its own line, marked `was_hidden`; "no hidden hazard" and "nothing said about any hazard" go under the lines, in amber.
- **The back:**
  1. "{client} asks", as a section heading, then the client's request (`client_text`) in quotes, in print.
  2. "Noted at the counter", then each note in quotes, in small print. With no notes the heading is left off.
  3. Two stamps side by side: "Client's rating" over the client's estimate (`claimed_rank`) and "Your rating" over the clerk's, both as `rating_stamp()`.
- **`QuestSlip.words()`** gives the same, in the order printed, with each line's `text`.
- **`UiKit.known_truth()`** stays for `words()`; a new `UiKit.truth_parts(slip) -> Dictionary` gives each part on its own (`rank`, `party`, `hazards`) so each is printed beside what it corrects.
- **Tests:** `test_paper_fit.gd` fits the front and the back of the busiest slips in the data (the most lines, the longest request, the most notes) in one page each, at 130 by 180; a slip with the puzzle off; a slip after a debrief (the amber words where QB-11 puts them, a hidden line's `was_hidden`); the key holds only the rules used; turning the page. `test_map_view.gd`, `test_board_view.gd` and `test_ui.gd` read the new sheet.

### 7.1 As built

Where QS3's code differs from the text above, or fills in what it leaves open:

- **The sheet is 130 by 250**, not 130 by 180. The busiest front the data gives (q048's three lines found by a debrief, every amber word beside them, a title over three lines, a road, sent out before) needs about 210 art rows. The busiest back, the longest request a quest's own file gives (q044's) with four of the longest note a client gives at the counter (the most notes a campaign wrote on one slip), needs about 245. At 250 rows each is one page. A plot slip's request runs to 592 letters, and with four notes its back runs on to a third page. That is rare, and the page count says so. The sheet still lies on the board's picture, from row 90 to row 840.
- **The view gains `tag_ids`**, the slip's tags by id in the order of `visible_tags`, so with the puzzle off each tag prints its mark. The everyday golden campaigns were recorded again for it; only the daily digests moved.
- **The strip's words are in small letters**, as "copper" and "day 20" are: "due today", "lapsed". `QuestSlip.due_short()` gives the word under Due ("12 days left", "1 day left", "due today", or "no deadline"), and the board's small slip (QS6) uses it too.
- **`QuestSlip.front()` and `back()`** fill one side each; `fill()` is the two with `start_page()` between. The job's slip at the desk (QS4) prints `front()`.
- **With the puzzle off**, the tags sit two to a row under a faint "Tags", each its mark and its name.
- **`words()`** reads `truth_parts()`, like the sheet. `known_truth()` stays for the counter form until QS5.
- **Names the tests find:** `Heading` (`HeadingText`, the `RatingStamp`, `ReallyRank`); `Strip` with `FeeBox`, `DueBox` and `PartyBox` (values `Fee`, `Due`, `Party`; the words under them `FeeUnder`, `DueUnder`, `PartyUnder`; `JobFor`); `PuzzleLines` with `Line%d` (its `Mark`, `PuzzleLine%d`, `PuzzleRisk%d`); `Key`; `Tags`; `KnownHazards`; `Trip`; `SentBefore`. Overleaf: `Asks`, `Request`, `Noted`, and `Ratings` with `ClientRating` and `YourRating`.
- **Tests:** new `tests/test_quest_sheet.gd` (the two sides, the strip, the due words, the key, the amber after a debrief, the puzzle off, a written line and an empty one, the words in order); `test_paper_fit.gd` fits the busiest sheet, and the longest plot request; `test_board_view.gd` reads the new sheet.

## 8. Stage QS4: dispatch leaned in (QD-4)

- **The job's paper**, kind `job`, becomes 130 by 240 art pixels (390 by 720 on screen). The leaned-in desk is 252 rows, so it fits with 6 art rows above it and 6 below.
- **A fourth leaning.** `desk_view.leaning` can be `"dispatch"` (QB-13). `Main._open_dispatch()` lays the job's slip and calls `lean_in("dispatch")`; **Put it back**, Esc and the seal (`_end_job`) call `lean_out()` once the slip is away. `_job_holder` is shown while `leaning` is `"dispatch"`, from the start of the lean in, riding it like everything on the desk, in place of only while level (:830).
- **The places** (QB-12), in level desk pixels, spread on the leaned-in desk by `on_desk()` as everything else is:
  - `WORK_AT` becomes (729, 10): the slip's left at 729, its top 18 pixels below the back edge leaned in.
  - `ROW_PLACES` become (18, 3), (354, 3), (1122, 3) and (1455, 3), and `FOLDER_SLOTS` the same four, filled from the right as now: (1455, 3), (1122, 3), (354, 3), (18, 3).
  - Each file lies over the one to its left: the left inner over the left outer by 36 pixels, the right outer over the right inner by 39. The slip lies over neither. The right outer file ends at 1827, an art pixel short of the lever at 1830, which does not move.
  - A file covers only the right margin of the file under it, never its name or its skills. If the sheet card's words reach into its right 13 art pixels, narrow its text column by that much.
  - `ROW_SNAP` stays 90.
- **What the job's slip shows** (the canvas's "Dispatch, leaned in, 130 wide"): the read sheet's front, as QS3 fills it, with these changes:
  - The short form (`_line_form`) under a line not written or written by the clerk, as now. A line the clerk wrote shows its tag and level in the clerk's hand (`UiKit.HAND_FONT`, `UiKit.HAND_INK`), the rest in print.
  - After the trip: **"The party"**, each member's name in the clerk's hand, written as their folder goes down in the row, in the row's order; a member on file as hurt as "Bryn Ashdown, hurt" (QB-7). With the party kit on, **"Kit, one piece each"**, each piece's name in the clerk's hand as it is dropped. Then the charter picks (`Charter_<id>`) as now.
  - In the foot: **Put it back**, the page count and **Call them over**. The back page is the read sheet's back.
  - In this stage each line still shows its cover words and the foot still holds the `Gauge` label, so dispatch is never without its reading. QS5 takes them off.
- **The map and the lever during dispatch** (QB-13). Opening the map or moving the lever to a kit hides the job's slip and the folders of the row stay where they lie; `leaning` becomes `"map"` or the kit's, and the view stays leaned in. Folding the map, or the lever back to Desk, with dispatch still open, sets `leaning` back to `"dispatch"` and shows the slip again; the view does not level in between. The hatch (876 to 1044 level) lies under the slip's place, not under a file, so `clear_hatch()` moves nothing of the row.
- **The strip during dispatch** (QB-14). A click on a person in the strip calls them to the row: their folder takes the first free place, as calling them over from their tags does, and the view does not level. If they cannot join (the row is full, they are out, the job is not for them), the clerk's line says why, as their tags would. A click on anything else in the hall waits until the slip is put back or sealed, with the clerk's line "Put the slip back first.".
- **Leaving the desk** (QB-15). Going under the desk, to the counter (**Call them over**) or to any other view with dispatch open levels the view at once, as leaving with the map open does. Coming back to the desk with dispatch still open leans in again (at the lean's own pace, so the player sees it).
- **Esc** while leaned in steps back in this order: the map or the kit (as now), then the slip (**Put it back**, as now).
- **Tests:** `test_desk_dispatch.gd`: Dispatch leans in and Put it back and the seal level the view; the slip at its place and inside the leaned-in desk; the four places, their overlaps, and the lever clear; a folder snapped to each place; a person clicked in the strip joins the row with the view still leaned in; the map and a kit during dispatch and back again; leaving the desk and coming back. `test_paper_fit.gd` fits the busiest job's slip at 130 by 240 with four in the row and four pieces. `test_ui_missing_lines.gd` writes a line on the leaned-in slip. The other tests that go through `job_slip` keep their node names.
- **The screenshot** `desk_dispatch` (`tools/screenshot.gd`) is taken leaned in.

### 8.1 As built

Where QS4's code differs from the text above, or fills in what it leaves open:

- **The job's paper is 130 by 240**, as above: 390 by 720 on screen, from row 342 to row 1062 leaned in, 6 art rows clear of each edge. `job_rect()` gives it in the desk's own space, as tall as it is drawn divided by the spread.
- **The places** are as above, and a test holds each overlap (36 and 39 pixels), the slip clear of both inner files, and the last file an art pixel short of the lever. The sheet card's words reached 5 art pixels into the strip the next file covers, so its text column is 5 art pixels narrower on the right (`SheetCard.UNDER`); a test lays two files and checks that the words end where the file over them begins.
- **Dragging leaned in.** A piece is dragged in drawn pixels, so its corner goes to the motion divided by the spread (`DeskView.spread()`, public now), and a card let go on the slip lies with its middle where it was let go (`_on_card_dropped` takes off half the card's height in the desk's space). Before, a card let go leaned in lay about 30 pixels higher.
- **The lines.** The whole head of a line the clerk wrote is in the clerk's hand, not only its tag and level, because the head is one label. The cover words sit under each line as `PuzzleCover%d`, beside the mark, until QS5.
- **The party** is the `PartyNames` label in the clerk's hand, one name a line in the row's order, each "{name}, hurt" for someone on file as hurt. The view's gauge gives those marks by id: `hurt` is now `{adventurer_id: "Bryn Ashdown, hurt"}` (`hurt_mark` in `data/reports/automatic_rooms.json`), and `hurt_gauge`'s sentence stays in the gauge text until QS5. **The kit** is the `Kit` label under "Kit, one piece each".
- **Charter picks** no longer cut their names: the slip is wide enough for "Call" and the longest charter name in the data.
- **The leaning.** `_settle_lean()` in `Main` is where the view rests at the desk with nothing else leaned in for: over the slip while a job is out, level otherwise. Folding the map, the lever back to Desk and `level_view()` all go through it, so none of them levels in between. `_lean_for_job()` leans in when the view comes back to the desk (`_on_moved`) or a job starts with nobody called. `_end_job()` levels it. The small map stays on the desk while leaned in over the slip, so it can still be unfolded.
- **The strip.** A click on a person in the hall goes to `_on_strip_click_for_job()`, which puts them in the row's first free place (`_place_row` says why when it cannot: the row full, or they are not in the hall). The board's button, a click on the strip's empty part and any other person in the hall (the guide included) say "Put the slip back first.".
- **Esc** at the desk with the map or a kit up levels to the slip first; with only the slip, Esc puts the job away as before.
- **Unchanged:** opening the hatch for a kit still pushes the pieces and cards lying on it off to the sides, as before this stage; the hatch lies under the slip's place, so it moves no file of the row.
- **Two things to look at in play.** The small map lies under the slip's left side (columns 224 to 288; the slip starts at 243), and a file in the left inner place covers what is left of it, so with that place taken the map cannot be clicked during dispatch. The map is also a fixture under the slip, so a piece let go over it (the slip's left third, below its head) slides right, off the map, though still on the slip and still ticked. Both were so before this stage over a narrower strip. The stock ledger, opened to drag out a card, lies over most of the taller slip, so a card is let go on what shows below it.
- **The busiest job's slip**, three lines each written by the clerk with the short form under it and the cover words, four in the row all hurt, four pieces with cards and two charters, fits at 130 by 240 on 8 pages, its front on 6. QS5 takes the cover words and the gauge text off. An everyday job with two lines and two in the row has its front on two pages, the party and the kit on the second (the `desk_dispatch` picture).
- **Tests**, in `test_desk_dispatch.gd`: dispatch leans in, the slip at its place inside the leaned-in desk, and Put it back levels the view; the seal and the counter leave the desk level, and Esc back to the desk leans in again; the places, the overlaps and the card's words clear of the file over them; a person clicked in the strip joins the row with the view still leaned in, and anything else waits; the map and the reading kit during dispatch and back again, the view never levelling in between; leaving the desk and coming back; Esc folds the map before it puts the job away; someone hurt written so in the party. The drag helper aims at the drawn point, and a piece let go lies within a pixel of its corner. `test_paper_fit.gd` fits the busiest job's slip. `test_automatic_rooms.gd` and `test_puzzle_view.gd` read the gauge's `hurt` marks. Leaned in, a click on a person in the strip lays their file in the row rather than calling them over, so `test_dispatch_counter.gd` calls people over from the roster at the counter (Call them over first), and `test_ui.gd`'s month of button presses clicks people in the strip and then **Call them over**.

## 9. Stage QS5: the gauge (QD-5, QD-6)

- **The art**, new `ui/art/gauge_art.gd`, painted at art size from `gauge_sketch.py`'s numbers (appendix B gives them in words). The gauge is 158 by 100 art pixels:
  - A wooden plinth along the bottom (rows 90 to 97) with its shadow under it.
  - The brass housing, a half disc of radius 58 about the centre (79, 60), with a lighter and a darker arc for its curve, and the face inside it, radius 51.
  - **The band**, radius 35 to 47, from 165 degrees at the left to 15 degrees at the right (angles counted from the right, upward), in 15 steps of a ramp: red (168, 38, 31), orange (204, 100, 31), yellow (217, 180, 58), yellow green (150, 168, 58), green (78, 138, 62).
  - Ticks at the quarters, a red cross engraved under the band's left end and a green tick under its right end, a rest pin at 170 degrees, and a small glint on the glass.
  - **The needle**, from 6 art pixels behind the centre to 46 beyond it, 3 wide at the tail, painted at the angle given and drawn before the panel, so the panel hides its foot. It is painted afresh for each whole degree it is drawn at, and kept once painted (rule 6).
  - **The panel**, dark wood (#3b2a1e) from the centre's row to row 90, with a brass edge along its top, and the brass boss over the needle's pivot.
  - **A window** for each line, set in the panel at row 66: brass rims, and a plate inside, as the windows below describe.
- **The slot**: a brass-lipped slit in the desk's back edge, art columns 231 to 385, the desk's top 2 rows, painted into the desk's boards (`DeskArt`), so it is there level too. It is not a thing on the desk: anything may lie over it (QB-16).
- **The thing**, new `ui/desk/desk_gauge.gd` (`DeskGauge`), with `show_cover(cover: Dictionary, skip: bool)`, `rise(skip: bool)` and `sink(skip: bool)`. It lives in the desk view in a holder (`GaugeHolder`) that clips at the desk's back edge, over the hall's strip and the people in it, under any paper lifted over the screen, the tags and the dialogs.
- **Where it stands** (QB-16): art columns 229 to 387 of the screen (687 to 1161 pixels), its middle at 924, which is the middle of the job's slip (729 plus 195). Up, its foot stands on the desk's back edge, its top 8 art rows below the top of the strip on a 16:9 window; on a 16:10 window it stands on the back edge in the same way, with more hall above it.
- **Rising and sinking** (QB-17). Once the lean to `"dispatch"` has settled, the gauge rises out of the slot: 100 art rows in 0.35 seconds, easing out, overshooting by 2 art pixels and settling, with a soft clunk as it seats (a lower pitch of the lever's clunk). It sinks in 0.25 seconds before the view levels, and whenever the job's slip is hidden (the map, a kit, leaving the desk). With moves skipped, or Shift held, both are cuts.
- **The needle** (QB-1). It stands at the fraction `covered / levels` of the band, from 165 degrees at nothing covered to 15 degrees at every line met: angle = 165 minus 150 times the fraction. With no line it can measure (`levels` is 0) it lies on the rest pin at 170 degrees. A change swings it in 0.3 seconds, easing out, past the new angle by 3 degrees and back. With moves skipped, a cut.
- **The windows** (QD-6, QB-3, QB-4). One for each line on the job's slip, in the slip's order, the same tag twice showing the same mark twice (QB-5):
  - Up to four lines: four windows 29 by 22, 35 apart from column 12; a window with no line has its brass shutter closed. Five or six lines: that many windows, 24 or 19 wide, spread over the same width.
  - **Covered**: a green plate (#4e8a3e) with the mark in cream.
  - **Short**: a yellow plate (#efc94a) with the mark in ink near its top, and under it a pip (2 by 2) for each level short, at most `shortfall.gap_levels` pips.
  - **Nobody**: a red plate (#a8261f) with the mark in cream.
  - **Level not given** (`unknown`): a grey plate with the mark in a darker grey, no pips.
  - **Not yet written** (`empty`): a plain cream plate.
  - **On their word alone** (`unproven`, with covered or short): the plate hatched with thin diagonal lines in its darker edge colour, every third pixel.
  - A change turns the window: the new plate slides down over the old in 0.12 seconds with a small click. The windows turn first and the needle swings as they finish. With moves skipped, a cut.
- **Hovers** (QB-6), from `puzzle.json`'s `window` and `dial`, at most 40 characters: each window its line's words ("Arcane 3, 2 short", "Negotiation 3, met, on their word"); the dial "5 of 6 levels met". A click on the gauge does nothing, and is not passed to the strip behind it.
- **The cover it shows** is the one `_show_job` already takes from `cover_view` (`main.gd:1609`), passed to `DeskGauge.show_cover()`, and redrawn only when it changes.
- **Off the job's slip and the counter form** (QD-7): each line's cover words and the `Gauge` label.
  - `DeskSlip.show_job()` no longer prints the cover.
  - `DispatchForm` loses `_gauge`, `_show_cover()` and `cover_for` (and `main.gd:404`, which sets it). Its lines print each line's `text` when the form is filled and stay as printed while people are ticked and crossed at the counter. When the clerk writes a line on the job's slip, the clerk's own act, `refresh_lines()` prints the lines again from the slip as it now reads (`quest_view`).
  - The clerk who wants the reading at the counter goes back to the desk (Esc, as now), where the gauge rises with the row as it stands.
- **The sentences nothing prints any more** (QB-20). `PuzzleView.cover()` drops each row's `cover` and the gauge's `text`; `puzzle.json` drops `cover` and `gauge`; `automatic_rooms.json` drops `hurt_gauge`, whose place `hurt_mark` takes (QB-7). The view keeps each row's `state`, `short`, `unproven` and `items`, and the gauge's numbers and `hurt`.
- **With the puzzle off** no gauge rises, since there is nothing to measure.
- **Tests**, new `tests/test_desk_gauge.gd`:
  - It rises on Dispatch once the lean has settled, sinks before the view levels, sinks for the map and a kit and rises after; with moves skipped it cuts.
  - The needle's angle for the worked example in section 5 (165, 90, 40 and 15 degrees), and on the rest pin with no line it can measure.
  - A window for each line's state, the shutters, five and six windows, the pips capped, the hatching.
  - A blank line has no window and changes nothing in the count of windows (rule 3).
  - Every hover is the right words and at most 40 characters.
  - A click on the gauge reaches nobody behind it.
  - The same cover paints the same picture.
  - Nothing in the simulation changes while the gauge moves (rule 5).
  - `test_desk_dispatch.gd`'s gauge test reads the gauge, not the label.
  - The counter form: its lines stay as printed while someone is called over, ticked, crossed and sent back, and it has no `Gauge`; a line written on the job's slip is printed on it again (`test_ui_missing_lines.gd`, :72, which today finds "short 1" on the form).
  - `test_automatic_rooms.gd` (:251) finds the hurt in the gauge's `hurt`, not its `text`; `test_puzzle_view.gd` loses the gauge's sentences; `test_enchant.gd` (:361) still finds a row's `items`.
- **The screenshot** `desk_dispatch` shows the gauge up with two in the row.

### 9.1 As built

Where QS5's code differs from the text above, or fills in what it leaves open:

- **The view.** Each row of `cover()` carries `window`, its hover filled in, and the gauge carries `dial`, its hover filled in, and `cap`, the most pips a window shows (`shortfall.gap_levels`), so the screen does no sums of its own. A row's `cover`, the gauge's `text` and `puzzle.json`'s `cover` and `gauge` are gone, and `automatic_rooms.json`'s `hurt_gauge` with them. A row keeps `items`, the kit that helped, which `test_enchant.gd` reads.
- **One word the brief did not give.** A line nobody has whose level was not given would read "Arcane -1, nobody has it", so it reads `window.nobody_hidden`, "{tag}, nobody has it". It is a draft for David.
- **The art** (`GaugeArt`) paints the body (plinth, housing, face, band, ticks, the cross and the tick, the pin and the glint) and the panel once, and each needle angle and each window once, kept by a key (`texture()`), so the same cover gives the same textures. The windows' places come from `window_rects()`: four, five or six windows 29, 24 or 19 wide, spread evenly from column 12 over 134 columns.
- **A window turns as a whole.** Its picture is its brass rim and its plate together, so the rim comes down with the new plate inside the window's clip; at 0.12 seconds the eye reads it as the plate turning.
- **Where it lives.** `GaugeHolder` in the desk view is 474 by 306 (the gauge and its overshoot), clips, ignores the mouse, and stands with its foot on the desk's back edge, moved with the desk as the view leans. It is added after the desk is built, so it is over the strip and the people in it and under the papers, the tags and the dialogs. The slot is painted into the boards by `GaugeArt.paint_slot()`.
- **Rising and sinking.** `DeskView.lean_in()` sinks the gauge as soon as anything other than the slip takes the view (the map, a kit), without waiting, since the view stays leaned in; it rises once the lean to `"dispatch"` has settled with the slip showing and a cover to measure. `lean_out()` waits for it to sink before it levels, and `is_leaning_moving()` counts that wait, so `lean_settled()` waits for it too.
- **What a click finds.** The gauge stops a click on its own picture (`_has_point()` takes only the opaque art); the clear corners beside the dial pass a click to the strip behind.
- **The cover it shows** comes from `_show_job()`, as above; `show_cover()` keeps the cover's hash and draws nothing when it is the same. A change of the window count (a slip of five lines after one of four) lays new windows at once, a cut.
- **The counter form.** `_on_line_written()` finds the slip as `view()` now has it (on the board or among the desk's slips) and gives it to `DispatchForm.refresh_lines()`, which prints every line's `text` again.
- **The sounds.** The clunk is the lever's (`Lever.clunk_sound()`, public now) at 0.7 of its pitch; the window's click is made in code.
- **Most lines in the data:** three, before and after a debrief, across the 48 quests and the 87 plot slips (QB-4 holds; a test counts them).
- **The busiest job's slip** fits at 130 by 240 on 6 pages, against 8 while it had the cover words.
- **Tests**, new `tests/test_desk_gauge.gd`: it rises once the lean has settled and sinks before the view levels (with moves, frame by frame), and cuts with moves skipped; it stands over the middle of the job's slip with its foot on the back edge; it sinks for the map and the reading kit and rises after; with the puzzle off nothing rises; nothing in `snapshot()` changes while it rises, sinks, swings and turns; a click on its face goes to the gauge and a click in a clear corner does not; the needle at 165, 90, 40 and 15 degrees for the worked example, on the pin with nothing to measure, and past its new angle and back; each state's window and fill, the shutters, five and six windows, the pips capped, the hatching, a blank line leaving no sign, a written line turning its window; every hover the view's words, and every hover the words can make at most 40 characters; the same cover the same textures; and no slip in the data over six lines. `test_dispatch_counter.gd` holds the form's lines as printed while someone is called over, ticked, crossed and sent back. `test_desk_dispatch.gd`'s gauge test reads the gauge's needle and windows; `test_ui_missing_lines.gd` reads the written line in the gauge's window and on the form.

## 10. Stage QS6: the small slip on the board (QD-8)

Numbered QS6 so the stages already named keep their names. It needs nothing from the other stages; it goes in after QS3 (section 14).

- **`QuestSlip.make()`**, the small slip (45 by 60 art pixels, 135 by 180 on screen) wherever it is drawn small (the board, the slip tray, loose on the desk), keeps its size, its title and its stamp, and changes as the canvas's "Board" drew it:
  - **The fee in full**: "210 copper" in place of "210 c" (`Fee`).
  - **When it is due, in words** (`Due`, new), under the fee: "12 days left", "1 day left", "due today" or "no deadline" (QB-22). With 3 days or fewer left, "due today" included, it is in red (`UiKit.INK_DANGER`). `due_short()` gives these words.
  - **"debriefed"**, small, in amber (`UiKit.INK_WARN`), at the stamp's right, in place of the lone "!" and on the same condition (QB-23). The node keeps its name, `Known`.
  - **A lapsed slip** says "lapsed day 9" in place of when it is due, in faint ink, as well as going grey; "lapsed" alone when no day was kept (QB-21).
  - Nothing a hidden value could give away: the fee agreed, the deadline the clerk was told, and what a debrief has said.
  - The title keeps at most four lines. The fee, the due words and the stamp fit under it, with "no deadline" and "debriefed" beside the longest title in the data.
- **The day a slip lapsed** (QB-21). Where a slip still on the board goes `"lapsed"` (`main.gd:3711`), the day is kept in its layout entry as `lapsed_day` (rule 12).
- **A notice pinned on the board** (`board_view.gd:263`) is drawn by `make()` with no fee and no rating. It hides `Due` as it hides `Fee` and `RatingStamp`, and `make()` reads the deadline with `get()`, since a notice has none.
- **Tests**, in `test_board_view.gd`: the fee in full; the due words with no deadline, with plenty of days, with 3 days left (red) and due today (red); "debriefed" after a debrief, and no "!"; a lapsed slip grey and reading "lapsed day N" (:157 lapses one); a notice with no fee, due words or stamp. `test_layout.gd`'s shuffle moves `lapsed_day` too, and nothing in the game changes.

### 10.1 As built

- **The foot of the slip**, from the bottom up: the stamp where it was (30 by 30, 39 pixels from the foot), the due words 62 pixels from the foot at size 11, and the fee 84 pixels from the foot at size 12, as the canvas's "Board" drew them. "debriefed" is at size 11, 46 pixels in, level with the stamp.
- **The title shows three lines**, as it did before this stage: its label is as tall as three, so a fourth is cut with "…", and so is a word wider than the slip ("Musclewoo…" in the longest title in the data). The fit test has always allowed for it. The foot sits clear of three lines.
- **Inks.** The fee is faint, as before. The due words are in ink, red (`UiKit.INK_DANGER`) with three days or fewer, faint with no deadline and on a lapsed slip.
- **`make()`** takes the lapsed day as a fourth argument, which the board passes from the layout entry; "lapsed" alone without one. `lapsed_day` is the day of the view in which the slip was first seen gone from the board.
- **Tests**, in `test_board_view.gd`: the fee in full, the due words and their inks, "debriefed" at the stamp's right, the foot under the longest title in the data, a lapsed slip's day, a notice's hidden fee, due words and stamp. `test_layout.gd`'s shuffle sets `lapsed_day` on every slip each day.

## 11. The README and the documents

- **The README**, with each stage: "How to play" (dispatching leaned in, the gauge), the status rows, "Project layout" for the new files, and the data files' row for `puzzle.json`'s new words.
- **Documents**, with the last stage:
  - `desk-build-brief.md`, a note under 10.1 that the job's slip, its places and the gauge are as this brief builds them.
  - `dispatch-puzzle-build-brief.md`, a note under 6.5 that the gauge at the desk is QS5's.
  - This brief's stages each gain an "As built" subsection, as the desk brief's did.
- **The tutorial.** No lesson speaks of the gauge's words. Check that the lessons around dispatch (`d3_party` and those that say to click **Call them over**) still find what they point at with the view leaned in, and that the guide's rings stand on the leaned-in slip.

## 12. Decisions this brief takes

| # | Question | Decision |
| --- | --- | --- |
| QB-1 | What the needle measures | `levels` is `shortfall.gap_levels` (3) times the lines it can judge: those covered, short or nobody. `covered` is `levels` less each line's shortfall, capped at 3, a line nobody has counting 3. The needle stands at `covered / levels`. It is the same 3 levels at which the shortfall's cost stops rising (25% at 8.33% a level), so the needle reads what the shortfall costs. Every job starts at the left with nobody called; the face has no numbers. A line whose level was not given, an empty line and a blank line are not judged |
| QB-2 | Where the sum is made | In `PuzzleView.cover()`, as the gauge's `levels` and `covered`, so the screen adds nothing up (rule 2) |
| QB-3 | Windows for the states the canvas did not draw | Level not given: a grey plate with its mark. Not yet written: a plain cream plate. On their word alone: the plate hatched. No line: the shutter closed |
| QB-4 | More than four lines | Five or six windows, narrower (24 or 19 art pixels). A test counts the most lines any slip in the data can show at the desk, before and after a debrief. If that can pass six, stop and ask David |
| QB-5 | The same tag on two lines | The same mark on both; the windows keep the slip's order |
| QB-6 | The gauge's words | Hovers only, at most 40 characters: a window's line and its state; the dial "{covered} of {levels} levels met". The pieces a line uses are not named on the gauge; the window turning shows what a piece did |
| QB-7 | Members on file as hurt, whom the gauge's words named | The gauge counts them a level lower, as the cover does. The job's slip names them in the party list as "Bryn Ashdown, hurt" (new words, `hurt_mark`, in place of `hurt_gauge`) |
| QB-8 | The kit's pieces per line ("with the shield") | Off the job's slip and the counter form, with the cover words (QD-7). The view keeps `items` |
| QB-9 | The party and the kit on the job's slip, which change as files go down | Written in the clerk's hand as each folder goes down or piece is dropped: the clerk's own act, so QD-5 holds |
| QB-10 | The read sheet's paper kind | A new kind, `quest`, 130 by 180, not `order`, so the two can change apart |
| QB-11 | After a debrief (the canvas's "States", not "Wording"'s list of what was found) | The heading "As the party found it"; each truth beside what it corrects, in amber: "really D-rank" by the stamp, "a job for 3" under the Party box, and a line the slip did not show reading "was hidden, risks injury" |
| QB-12 | The places for dispatch | The job's slip at (729, 10); the row and the folders' slots at 18, 354, 1122 and 1455; each file over the one to its left; the lever unmoved |
| QB-13 | Dispatch as a leaning | A fourth value of `leaning`, `"dispatch"`. The map or a kit takes its place for a while and gives it back, without levelling in between |
| QB-14 | Clicks in the strip during dispatch (DB-6 levels the view first) | A person clicked joins the row and the view stays leaned in. Anything else in the hall waits until the slip is put back or sealed |
| QB-15 | Leaving the desk during dispatch | Levels at once, the gauge down with it; coming back leans in again and the gauge rises |
| QB-16 | Where the gauge stands and comes from | Art columns 229 to 387, centred on the slip; its foot on the desk's back edge. The slot is columns 231 to 385 of the desk's top 2 rows, painted with the boards |
| QB-17 | The gauge's motion | Rise 0.35 seconds with a 2 pixel overshoot, once the lean has settled; sink 0.25 seconds, before the view levels; the needle 0.3 seconds with 3 degrees past; a window 0.12 seconds with a click. Cuts with moves skipped or Shift held |
| QB-18 | The tags field on the read slip | Off with the puzzle on, since the lines carry the marks; with it off, the tags as marks with their names |
| QB-19 | The counter form's lines | It prints each line's `text`, in the new words from QS1, when the form is filled. From QS5 they stay as printed while people are ticked and crossed (QD-7), and are printed again only when the clerk writes a line |
| QB-20 | The cover words and the gauge's sentences, once nothing prints them | Taken out of the view and the words with QS5, so no word is kept that nothing shows. The view keeps the states and the numbers |
| QB-21 | "lapsed day 9", when nothing keeps the day a slip lapsed | The slip's layout entry keeps it (`lapsed_day`) when the slip goes grey: looks only, like the rest of the layout record. A slip that lapsed before then reads "lapsed" |
| QB-22 | The small slip's due words | "{n} days left", "1 day left", "due today" or "no deadline", as the read sheet's "12 days left"; red at 3 days or fewer, due today included |
| QB-23 | Where "debriefed" goes, and when | At the stamp's right, in amber, on the same condition as today's "!". The node keeps the name `Known` |

## 13. Not in this brief

- **The tracking book** clips the slip as now.

## 14. Pull requests, in order

1. **QS1 and QS2:** the words, the view's new fields and the tag marks. On screen only the words change. The golden master is recorded again, words only (section 5).
2. **QS3:** the read sheet, front and back.
3. **QS6:** the board's small slip.
4. **QS4:** dispatch leaned in. The job's slip still shows its cover words and the gauge line.
5. **QS5:** the gauge, and the cover words and the gauge line off the job's slip and the counter form. The last pull request: it runs everything with `--slow` and records the campaign at scale again, as `CLAUDE.md` says.

Each pull request runs the tests it touches, as `CLAUDE.md` says. Since nothing here changes the game's rules, the outcomes in the golden masters should stand; if anything but the words moves, find out why before recording them again.

## 15. Done when

Played by hand at 1920 by 1080 and 1920 by 1200:

- A slip picked up from the board is one sheet of 130 by 180. Its front has the title and stamp, the fee, the due day, the party, the lines with their marks, a key with only the rules it uses, and the trip. Turned over, it has the client's own words, the notes, and both ratings.
- On the board, every slip shows its fee in full and when it is due in words. One with 3 days or fewer left is red from across the room, a debriefed slip says so, and a lapsed slip is grey and says the day it lapsed.
- Every line reads like "Arcane 3, one member" over "if short, risks the job". A level the client did not give reads "Arcane, level not given, one member".
- After a debrief the slip is headed "As the party found it", with "really D-rank", "a job for 3" and any hidden line in amber where they belong.
- **Dispatch** leans the view in. The job's slip lies in the middle, with four files beside it; none covers another's name or skills, and none touches the lever.
- The gauge slides up from the back edge, directly above the slip. With nobody called, its needle is at the left and its windows red. As folders go down the windows turn and the needle swings right; with every line met it stands in the green at the right. A line short by two shows a yellow window with two pips.
- The names in the party and the kit appear in the clerk's hand as they are added. Nothing printed on the slip changes by itself.
- The map, or the lever to Reading, during dispatch puts the gauge down; coming back raises it again, with the view leaned in throughout.
- Put it back, or the seal, sinks the gauge and levels the view.
- At the counter, the form's lines stay as printed while people are ticked, crossed and sent back, and it has no gauge line. Esc back to the desk shows the gauge for the row as it now stands.

## 16. Questions for David

The numbers are draft 1's, so the references above still hold.

### 16.1 Answered

1. **The counter's dispatch form** printed each line's cover and a gauge line, which change as people are ticked and crossed. David answered on 18 December 2026: drop them from the form too. It is QD-7, built with QS5 (section 9, QB-19 and QB-20).

2. **The board's small slip.** The canvas's "Board" drew it with the fee as "210 copper", the due day in words and in red at 3 days or fewer, "debriefed" in place of the "!", and "lapsed day 9". David answered on 18 December 2026: build them, as a stage after QS3. It is QD-8, stage QS6 (section 10).

3. **The words** in section 5 and in the stages, among them "party total", "if short, risks delay", the key's three sentences and the gauge's hovers. David answered on 18 December 2026: they are fine as written. It is QD-9.

### 16.2 Open

1. **One hover the brief did not give** (QS5, rule 11). A line nobody has whose level the client did not give reads "{tag}, nobody has it" (`window.nobody_hidden` in `puzzle.json`), so the hover never shows a level the slip does not. Keep it, or reword it?

---

## Appendix A: the tag marks

Each mark is 9 by 9 art pixels, `#` painted, `.` clear, top row first. They are the grids in `gauge_sketch.py`, drawn in `marks_and_windows.png`.

```
heavy_combat   wilderness     negotiation    arcane
.......##      ....#....      .#######.      ....#....
......###      ...###...      #########      ....#....
.....###.      ..#####..      ##.#.#.##      ...###...
#...###..      ...###...      #########      ..#####..
##.###...      ..#####..      .#######.      #########
.####....      .#######.      ..##.....      ..#####..
..##.....      #########      ..#......      ...###...
.#.##....      ....#....      .........      ....#....
#...#....      ...###...      .........      ....#....

undead         beasts         traps          flying
..#####..      ..##.##..      ..#####..      ..#......
.#######.      ..##.##..      .##...##.      ..##.....
#########      ##.....##      .#.....#.      ...##....
#..#.#..#      ##.###.##      .#.....#.      ...###.##
#..#.#..#      ..#####..      #########      #########
####.####      .#######.      ###...###      .#######.
.#######.      .#######.      ####.####      ...###...
..#.#.#..      ..##.##..      ####.####      ..#......
..#####..      .........      #########      .........
```

A sword, a fir tree, a speech bubble, a four-pointed star, a skull, a paw, a padlock and a bird in flight.

## Appendix B: the gauge's colours and sizes

From `gauge_sketch.py`; the builder may take the nearest colours already in `ui/art/palette.gd`.

| Part | Colour or size |
| --- | --- |
| Brass, light, dark, outline | #c99a3a, #e8c66e, #9c7426, #4f3810 |
| The face | #f3ead3 |
| Ink (needle, ticks, the short plate's mark and pips) | #281f17 |
| The plinth, its light edge, its outline | #5a3a22, #7a5230, #2b1a10 |
| The panel, its outline | #3b2a1e, #1e140d |
| Met plate, its edge, its mark | #4e8a3e, #24461b, #f3ead3 |
| Short plate, its edge, its mark | #efc94a, #8a6614, #281f17 |
| Nobody plate, its edge, its mark | #a8261f, #4f0f0a, #f3ead3 |
| The cross under the left end; the tick under the right | #a8261f; #2f5f25 |
| The whole gauge | 158 by 100 art pixels; centre (79, 60) |
| Housing, face, band | radius 58, 51, and 35 to 47 |
| Band ends | 165 degrees (nothing covered), 15 degrees (every line met); rest pin at 170 |
| Windows | 29 by 22, at column 12 plus 35 for each, row 66; a pip 2 by 2, 4 apart, its top 6 rows above the window's foot |
