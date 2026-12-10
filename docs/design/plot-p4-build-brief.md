# Plot Build Brief: The Written Interview (P4)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P4 of `plot-content-requirements.md` (draft 2, 9 December) into work: the client's side of discovery. A plot client's own questions join the posting interview as options on the question sheet, each of which can be asked plainly or, by its Pressing tag, pressed; the answers teach the clerk facts; a few clients lie, and pressing them or knowing better gets the truth. It also brings in INT-8 for every quest: ordinary clients name their patience by how badly they need the help, as plot clients have since P3.

It was checked against the code at `b225785` (pull request #87 merged). It follows the P3 brief (`plot-p3-build-brief.md`) in form, and its decisions continue that brief's numbering from PB69 (section 15). Requirement ids in brackets, such as (INT-5), point at the requirements. Where this brief takes a side on something the requirements leave open, it says so and lists it in section 15, so David can overrule it before the build starts. Section 16 holds his answers to its five questions, and his call on the tone dial (10 December).

**Why now.** The Drive is in the game with 296 interview questions on its 87 jobs: 46 teach a fact, 32 open only after another (every major sign has at least one, INT-9), and four are lies (Aurelian Gold, Constable Ferris, Wat Tully, Amos Weir). Every one of its twelve disruption conditions names a fact a client can tell the clerk before the party goes. Until the questions are played, only one of the twelve can be met at dispatch (the Openshaw boundary stone, through an earlier job's observation): the other eleven always come back hollow, and the clerk's only chance is the custom quest afterwards.

---

## 1. What this delivers

When the three pull requests here are merged:

- **Every client names their patience by need** (INT-8): desperate, urgent, ordinary or brisk, written on each of the 48 ordinary quests as on plot slips. The random draw goes, behind a switch, so the golden masters don't move.
- **A plot client brings their own questions.** The question sheet shows the slip's questions under "About the job", beside the intake's own (how many hands, has anyone tried, the fee). Only the questions open now are shown: one that opens after another appears once that one is asked, or once the clerk knows the fact it waits for (INT-1, INT-2).
- **Any question can be pressed.** At the end of each question's line is a tag, "Pressing": the clerk picks the line to ask plainly, or the tag to press. Pressing costs one more patience, and an answer written for pressing is said in place of the plain one (INT-3, INT-4). There is no tone dial at the intake (David, 10 December).
- **Answers teach facts.** An answer that reveals a fact writes it in the case notes, at the question's confidence, as heard from the client at the desk (INT-6). The clerk who asks the right questions briefs the party with what undoes the villain's work, and the job comes back disrupted, not hollow.
- **Some clients lie.** A lie is said as written and teaches nothing. From the clerk's first promotion it can show, as a chat's lies do: an aside, then italics (INT-5).
- **Pressing gets the truth where the writer allows it.** Pressed, a client who gives way tells the truth, and its fact goes in the notes. A client faced with something the clerk already knows gives way too, however they are asked. A question is asked once, so a lie heard plainly stands.
- **Nothing else changes without plots.** With no files in `data/plots/`, an intake plays as today; with `interview.named_patience` off, as the tests' tuning has it, so does patience.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q`. Branch from it for each pull request.
- **Read first:**
  - `plot-content-requirements.md` (draft 2): sections 8 (facts), 9.1 and 9.2 (the interview), 9.7 (variants), 15 (SCR-1) and 18.
  - `plot-p3-build-brief.md`: sections 3, 5, 9 (facts and the case notes), 16 (PB41 to PB68) and 18 (what the converter writes).
  - `docs/content/beat.md` (the `interview` row), `quest.md` and `writing-a-plot.md`.
  - One Drive job with a gated question and a lie, end to end: the banker's surveyor in `docs/plots/the_drive/drafts/the-drive-month-3-draft.md` (Aurelian Gold), against `data/plots/the_drive/beats/m3_bankers_surveyor.json`.
  - In `sim/`: `interview.gd` (`draw_client`, the context and its hooks), `conversation.gd` (`choices`, `choose`, `_choice_defs`, `_apply`), `debrief_talk.gd` (`more_choices` and `eff_plot_answer`: the model for questions built in code), `hall_talk.gd` (`as_lie`: the model for a marked lie), `honesty.gd` (`mark_for`, `read_score`), `line_bank.gd` (`KINDS`, how a line names its approach), `simulation.gd` (`choose`, `conversation_view`, `_context_for`), `desk_visits.gd` (`receive_slips`, `tire_clients`, `settle_interview`), `clients.gd` (`at_intake`), `onboarding.gd` (its intake), `plot_desk.gd` (`_post`), `case_notes.gd` (`learn`, `from_words`), `plot_content.gd` (`SHAPES`), `plot_checks.gd` (the question checks, `WAITS`, `_line_sites`), `quest.gd` (`OTHER_FIELDS`, `validate`).
  - In `data/`: `dialog/quest_intake.json`, `lines/generic.json` (the `shifty` aside, and where the narration goes).
  - In `ui/`: `talk/question_sheet.gd` (`_show_front`, `_is_topic`, `_line`), `main.gd` (`_on_choose`).
  - In `tools/`: `random_player.gd` (`_interview`), `convert_drive.gd` (the questions, near line 250).
  - In `tests/`: `test_interview.gd`, `test_clients.gd`, `test_plot_desk.gd`, `test_drive_played.gd`, `test_plot_checks.gd`, `test_plot_scramble.gd`, `test_plot_save.gd`, `test_plots_absent.gd`, `test_talk_view.gd`, `test_declaration_loops.gd`.
- **Pull request 1 stands apart** (section 6). It touches no plot code and can be built beside pull request 2 in a second session; the two meet only in `Interview.draw_client`.

## 3. House rules this work must keep

All of section 3 of the P1 and P2 brief, and of the P3 brief, holds. In particular, and new for P4:

1. **No content id in code** (CON-1). The four patience words, the question fields and the choice prefixes `slip:` and `slip_pressing:` are the shape's own words and may be in code; no plot, beat, slip, question, fact or person id may.
2. **Quest and Party gain no saved variable** (PB49). What P4 keeps about an interview is on its `Conversation`, which is saved already: the questions asked are in its `asked` list, as every choice picked is (PB71). No save version change.
3. **Nothing new is offered to the player without a plot** (PB61). The intake's hub gains choices only while the client has a question to offer (PB69), so an ordinary client's sheet, and the random player's draws in the golden campaigns, are as today.
4. **New randomness comes from the conversation's own generator,** as every talk's does: which narration line. The plot stream is not drawn on.
5. **The screen reads only the view functions.** The slip's questions reach the sheet as choices in `conversation_view`; nothing is added to `view()`.
6. **The intake keeps its graph.** The greeting, the stock questions, the rating, the fee and haggling are untouched (INT-1).
7. The README's status table and "Rules the brief left open" are kept in each pull request. The lines and patience words here are approved (section 16); anything else new is marked as a draft for David.

## 4. What the code does differently from the requirements, and how this brief settles it

Numbered on from the P3 brief's R27.

| # | The requirements assumed | The code at `b225785` | This brief |
| --- | --- | --- | --- |
| R28 | The question sheet gains the slip's questions (INT-1) | The intake is a fixed graph (`quest_intake.json`). Choices built in code exist: P3's debrief adds its questions with `more_choices` | The slip's questions are choices built in code for the intake's hub, picked through `Simulation.choose` as the stock questions are (7.1; PB69) |
| R29 | The mood is the existing approach (INT-4) | Approaches exist only for chats in the hall, chosen with the tone dial | No dial at the intake (David, 10 December). Each question is offered plainly, and pressed by its Pressing tag; warm is not offered, and the Drive writes no warm lines (7.2; PB73) |
| R30 | A lie uses the lie system as built: markers by the clerk's rank, resistance by charisma (INT-5) | `Honesty.choose` weighs an adventurer's trust, loyalty and temperament; `Honesty.mark_for` reads an adventurer's charisma. Townsfolk, staff and one-off clients have no attributes | The slip's lie is written, not weighed (PB76). Its mark is read as a chat's, against `interview.liar_charisma` (8.3; PB79) |
| R31 | The client gives the truth when the mood is pressing (INT-5) | The drafts write it as a follow-up: the lie, then **Press him.** The sheet has no follow-ups yet | The truth comes when the question is pressed by its tag; there is no follow-up after the answer (8.2; PB78; David, 10 December) |
| R32 | An answer records its fact at the question's confidence (INT-6) | `CaseNotes.learn` knows `noticed` and `appraised`, from adventurers and the Magic Room | A third way, `heard`, from the client (7.5; PB75) |
| R33 | Every quest names its patience (INT-8) | Ordinary patience is drawn from 5 to 8; quest files have no `patience` | A `patience` word on each quest file, read behind `interview.named_patience` (section 6; PB83) |
| R34 | The workbench's `truth`, `truth_fact`, `gives_pressing` and `gives_fact` (P1 brief, 6.7) | Read by nothing, and nothing says what `gives_fact` does. The converter writes the truth into both `truth` and `pressing` | Settled field by field in 8.1. `truth` becomes a line (PB81); the converter writes `pressing` empty for a lie (PB82) |
| R35 | A question's `topic` and `prompt` | The Drive's `prompt` is a direction ("Ask about the horse.") and its `topic` follows "ask" ("about the horse"); the fixture's are a question ("What did you see?") and a subject ("the graves") | The Drive's shape: the sheet shows `prompt`, and the transcript says "You ask {topic}." (PB70). The fixture is rewritten (section 10) |
| R36 | Questions are asked, and open after others (INT-2) | `Conversation.choose` keeps each choice picked in `asked`, which is saved; it always puts the choice's text in the transcript as the clerk's line | A question asked either way is in `asked`, and its two options go together (PB71). A choice marked `silent` puts no clerk's line in the transcript, so the narration can say it instead (7.3) |
| R37 | Each question costs its patience cost (INT-3) | The intake's stock questions spend `interview.patience_cost.question` through the `spend_patience` effect | A slip question spends its `cost`, and pressing adds `interview.patience_cost.pressing` (7.4; PB72) |

## 5. Shared pieces

### 5.1 Files

| File | Class | PR | What changes |
| --- | --- | --- | --- |
| `sim/plot_interview.gd` | `PlotInterview` (new) | 2, 3 | A plot client's questions: which are open, the choices for them, asking one, pressing, facts heard, lies. Static functions taking `sim: Simulation`, as `Plots` has |
| `sim/interview.gd` | `Interview` | 1 to 3 | `draw_client` takes an ordinary quest's word (PR 1). The context gains `more_choices` and the effects `slip_ask` and `slip_press` (in its hooks' `effects`), which hand a plot quest to `PlotInterview` and give nothing for any other, and a `sim` variable, as `HallTalk` has |
| `sim/conversation.gd` | `Conversation` | 2 | A choice marked `silent` says no clerk's line; `choices` passes a choice's `pair` and `long` to the view, as it does `heading` |
| `sim/simulation.gd` | `Simulation` | 2 | `_context_for` gives `Interview` the simulation. Nothing else: the intake's choices already go through `choose` |
| `sim/case_notes.gd` | `CaseNotes` | 2 | `HEARD`, and `from_words` for it |
| `sim/line_bank.gd` | `LineBank` | 2 | `ask` among the `KINDS` |
| `sim/honesty.gd` | `Honesty` | 3 | `mark_at(sim, charisma)`, which `mark_for` calls with an adventurer's |
| `sim/desk_visits.gd`, `sim/quest.gd` | | 1 | The word read from the quest file; the field checked |
| `sim/plot_content.gd`, `sim/plot_checks.gd` | | 2, 3 | `truth` a line; checks S33 to S37; warnings; `WAITS` |
| `data/lines/generic.json` | | 2 | Two lines of kind `ask` (section 9) |
| `data/tuning.json`, `tests/fixtures/tuning_brief.json` | | 1 to 3 | The keys of section 13 |
| `data/quests/*.json` | | 1 | `patience` on all 48 (Appendix A) |
| `ui/talk/question_sheet.gd` | | 2 | A paired choice printed as a tag at the end of its pair's line; "(long)" |
| `tools/random_player.gd` | | 2 | Picks a plot client's questions, plain or pressed |
| `tools/convert_drive.gd`, `data/plots/the_drive/` | | 3 | `pressing` empty for a lie; the Drive written again |

`Interview` holding the simulation follows `HallTalk`: `Simulation`'s declarations never name `Interview` (it is made in `_context_for`, inside a function body), so no declaration loop forms. `test_declaration_loops.gd` must still pass; if it doesn't, `Interview` takes the parts it needs instead, as that test's notes describe.

### 5.2 The switches

- **`plots.enabled`**, as before. With no plot running, `PlotInterview` gives nothing, the hub gains no choices, and an intake is as today.
- **`interview.named_patience`** (PR 1): on in `data/tuning.json`, off in `tests/fixtures/tuning_brief.json`. Off, patience is drawn as today.

### 5.3 Where `Simulation` and the desk are touched

| What | Where | PR |
| --- | --- | --- |
| Patience by need | `DeskVisits.receive_slips`: the quest file's word to `Interview.draw_client` | 1 |
| A plot client's questions on the sheet | `Interview.more_choices`, from `PlotInterview.choices`; `Conversation._choice_defs` puts them before the hub's last choice | 2 |
| Asking one | `Simulation.choose`, as for the stock questions; the effect `slip_ask` or `slip_press` | 2 |
| A fact heard | `PlotInterview` calls `CaseNotes.learn` with `HEARD` | 2 |
| Walking out on a question | `Simulation.choose` already calls `DeskVisits.settle_interview` after an intake choice | 2 |
| A lie's mark | `Honesty.mark_at` | 3 |

## 6. Pull request 1: every client names their patience (INT-8)

### 6.1 The field

Each file in `data/quests/` gains `"patience": "desperate" | "urgent" | "ordinary" | "brisk"`, after `client_text`. `Quest.OTHER_FIELDS` takes it, and `Quest.validate` refuses any other word:

`Quest q001: patience is "calm"; it is desperate, urgent, ordinary or brisk.`

A file without it is `ordinary` (PB83): "the middle of the old range" (INT-8) is 6.5, and ordinary is 6. `docs/content/quest.md` gets the row, and `test_content_templates` checks the blank.

### 6.2 Reading it

`DeskVisits.receive_slips` passes the word to `Interview.draw_client`, which already takes one for plot slips: the draw is made all the same, and the word's number from `interview.patience_words` replaces it, so everything drawn after it (the purse, the rumour, the beliefs) is as before. With `interview.named_patience` off, no word is passed.

The client's view of the guild still moves it (`Clients.at_intake`), and a client who waits overnight still loses `interview.overnight_patience_loss`.

**The onboarding week is unchanged** (PB84). Wenna's clients have the most patience, `interview.patience_max`, as `Onboarding` sets after the draw, and their files gain no field. `interview.patience_min` and `patience_max` stay, for the onboarding week and for the switch off.

### 6.3 The words

Appendix A gives a word for each of the 48, read from the client's own words: **desperate** when lives are at stake now, **urgent** when harm is spreading or a living has stopped, **brisk** for errands, officials and those after money, and **ordinary** otherwise (PB85). That gives three desperate, fifteen urgent, sixteen ordinary and fourteen brisk: 6.3 points of patience on average, against the draw's 6.5. David approved them (10 December).

### 6.4 Tests

`test_interview.gd`: the word read and its number given, with the switch on and off; a file without a word is ordinary; the draws after patience are the same either way; the client's view of the guild still moves it. `test_data.gd` passes with the 48 words. The onboarding tests: Wenna's clients as before.

## 7. Pull request 2: the slip's questions at the desk

### 7.1 The questions as choices (INT-1; PB69)

`Interview.more_choices(node_id)` gives, at the intake's hub, `PlotInterview.choices(sim, quest, conversation)`; at any other node, or for a quest that is not a plot quest, nothing. `Conversation._choice_defs` already puts choices built in code before the node's last choice, and `choose` keeps the one picked in `asked`, as P3's debrief does with its questions (`DebriefTalk.more_choices`). An ordinary client offers none, so their sheet and their talk are as today, and the golden campaigns draw nothing new.

**There is no tone dial at the intake** (PB73; David, 10 December). The intake's view has no `approaches`, as today, so the dial never shows there. How a question is asked is chosen with the option itself.

### 7.2 Which questions are on the sheet (INT-2)

`PlotInterview.questions(sim, quest)` gives the questions a quest carries: a plot slip's `interview.questions`. P5 adds a ripple's question to an ordinary client's sheet through it (RIP-5; PB88). `PlotInterview.open(sim, quest, conversation)` keeps those:

- not yet asked: neither `slip:<id>` nor `slip_pressing:<id>` is in the conversation's `asked`;
- whose gate is open: no `after_nodes` and no `after_facts`; or, with `after_mode` `any`, at least one named question asked (either way) or named fact known; with `all`, every one. A fact counts at any confidence (FCT-8) and from any source, so a fact from another job's debrief, or another client, opens it too.

Questions not yet open are not shown, and nothing hints that they exist.

`PlotInterview.choices` gives two choices for each open question, in the slip's order:

```
{"id": "slip:<id>", "text": prompt, "heading": "About the job", "long": cost of 2 or more,
 "silent": true, "effects": [{"slip_ask": "<id>"}], "next": "hub"}
{"id": "slip_pressing:<id>", "text": prompt, "heading": "About the job", "pair": "slip:<id>",
 "silent": true, "effects": [{"slip_press": "<id>"}], "next": "hub"}
```

Ids name the question within its quest; nothing names the plot, beat or slip. The heading is the shape's own word, as the sheet's "Others" is.

### 7.3 Asking one (INT-3, INT-4)

`Conversation.choose` says no clerk's line for a choice marked `silent`; otherwise it is as for any choice. The effect `slip_ask` (plain) or `slip_press` (pressed) calls `PlotInterview.ask(sim, quest, conversation, question id, pressed)`:

1. **Patience** (7.4).
2. **The clerk's side:** one line of narration from the line bank, kind `ask`, with the approach `pressing` when pressed, and `{topic}` the question's `topic`: "You ask about the horse." (PB70). Said by the narrator.
3. **The answer** (a lie is section 8): pressed, the question's `pressing` line when it has one; otherwise `answer` (PB74). Said by the client with `PlotLines.say`, against the plot's flags (VAR-1), through `conversation.say`.
4. **The fact:** when `reveals` names one, it is learned (7.5).

The choice's id is now in `asked`, so the question leaves the sheet, both options together, and the hub follows. Every answer is a line, so a repeat client can be written to answer differently (as the Drive's records, P-20, plan for openings).

A question's `warm` line is not said: nothing is asked warmly at the intake, and the checks warn of one (7.7).

### 7.4 Patience (INT-3; PB72)

A question asked plainly costs its `cost`; pressed, its `cost` and `interview.patience_cost.pressing` (1) more. A question whose cost is 0 is free asked plainly. It is spent with `Conversation.spend_patience`, as the stock questions' `spend_patience` effect spends theirs.

Only patience moves. Pressing an adventurer moves their liking and trust, but a client has no bond with the clerk, and being pressed costs them nothing more: no memory of it, and no change to their view of the guild (David, 10 December). A client's view of the guild moves by how their job goes, as before (DEB-9).

### 7.5 Facts heard (INT-6; PB75)

`CaseNotes.learn(sim, key, CaseNotes.HEARD, source, conf, "")`, where:

- `key` is `CaseNotes.key_for(data, plot id, fact id)`;
- `source` is the client's id (a townsperson's or a member of staff's), or `quest:<quest id>` for someone seen only once, so two strangers are two sources (FCT-3);
- `conf` is the question's: the Drive writes **likely** where the client saw it and **hearsay** where they pass it on (the Drive's records, P-8). Hearsay from a second client makes it likely, as FCT-3 says.

`CaseNotes.from_words` for `heard` is the client's name and "at the desk" ("Anne Fairlie, at the desk"), the name from the town, the staff or the quest's `client_name`.

A fact heard is known at once: it opens a later question's gate, it is among the facts at dispatch (the disruption condition, RES-3), and it brings an observed beat's slips to the desk the next morning (QST-4).

### 7.6 The sheet (SCR-1)

The question sheet already prints a choice with a heading under its heading, and the intake's own choices (the stock questions, the fee, turning the client away) then go in the clerk's hand at the foot (`_show_front`, `_is_topic`). Two changes:

- A choice with a `pair` is not printed as a line of its own: it is a tag, "Pressing", at the end of its pair's line, a button of its own that the number keys reach as they reach any line on the page.
- A question marked `long` prints "(long)" after it, in faint ink (PB86).

`main.gd` sends both options to `choose`, as it sends every choice that isn't a topic, and refreshes the form and the counter after, as it does now.

### 7.7 Shape and checks

The `interview` row of `docs/content/beat.md`, and `writing-a-plot.md`, say what P4 plays: that `topic` is said as "You ask {topic}." and `prompt` is what the sheet shows, how gates and costs work, that a `pressing` line is said when the question is pressed, that `warm` is not said, and what a lie needs (8.1).

New checks, numbered on from S32. Each has a failing fixture in `tests/test_plot_checks.gd` asserting its message.

| # | Check | Message |
| --- | --- | --- |
| S33 | A question has a `prompt` and a `topic` | `Plot barrow_rising, beat hollin_graves, slip graves, question what_seen: the topic is empty; it is said as "You ask {topic}.", so write it to follow "ask", as "what he saw".` |
| S34 | No question opens only after itself, directly or through others | `Plot barrow_rising, beat hollin_graves, slip graves, question anything_taken: it opens only after itself (anything_taken, what_seen); it could never be asked.` |
| S35 | A question that teaches a fact (`reveals`, or a lie's `truth_fact`) has a `conf` | `Plot barrow_rising, beat hollin_graves, slip graves, question what_seen: it reveals from_below but has no conf; it is hearsay, likely, reported or confirmed.` |

**A warning:** `Plot barrow_rising, beat drowned_bell, slip drowned_bell, question pond_cold: the warm line is never said; a question is asked plainly or pressed.`

`PlotChecks.WAITS` drops "interview question (P4)".

### 7.8 Tests

`test_plot_interview.gd` (new, in the `plots` module): an ordinary client's hub has no slip choices and their view no `approaches`; a plot client's open questions in order, under the heading, each with its pressing pair; a gated question appearing once its question is asked, either way, with `any` and `all`, and once its fact is known from elsewhere; a question gone from the sheet, both options, once asked either way; the cost plain and pressed, and a cost of 0; the narration plain and pressed; the `pressing` line pressed and `answer` otherwise; a variant on an answer; no clerk's line for a silent choice; the fact heard, its source and confidence, and two clients raising hearsay to likely; the fact among the facts at dispatch, so the condition is met (the fixture's `standing_stones`, its fact heard, comes back `disrupted` with a party that covers undead); an observed beat posted the morning after a fact is heard; a client walking out on a question. `test_dialog.gd`, or the conversation's own tests: a silent choice, and `pair` and `long` passed to the view. `test_plot_save.gd`: a plot client saved mid-interview with two questions asked, loaded with the same sheet. `test_talk_view.gd`: the intake sheet with the heading, the Pressing tags, "(long)" and no dial.

## 8. Pull request 3: lies and pressing (INT-5, INT-9)

### 8.1 The fields of a lie

| Field | What it means in the game |
| --- | --- |
| `lie` | `answer`, and the `pressing` line if written, are a lie |
| `truth` | The true answer, a line (PB81) |
| `truth_fact` | The fact the truth teaches, at `conf` |
| `gives_pressing` | Pressed, the client gives the truth |
| `gives_fact` | Asked either way when the clerk already knows this fact, at any confidence, the client gives the truth: they can't keep the lie up against what the clerk knows |

A lie must have a way to its truth, and teaches nothing itself (CON-2). The checks:

| # | Check | Message |
| --- | --- | --- |
| S36 | A lie has a `truth`, and `gives_pressing` or `gives_fact`; its `reveals` is empty | `Plot barrow_rising, beat hollin_graves, slip bells, question who_rings: the client lies, but nothing gets the truth; set gives_pressing, or gives_fact for a fact that makes them give way.` and `...: a lie teaches nothing; put the fact its truth gives in truth_fact.` |
| S37 | `truth`, `truth_fact`, `gives_pressing` and `gives_fact` appear only on a lie | `Plot barrow_rising, beat hollin_graves, slip graves, question what_seen: it has a truth but isn't a lie; set lie, or clear the truth.` |

**A warning:** a lie that gives way when pressed has a `pressing` line, which is never said (PB82): `Plot the_drive, beat m3_bankers_surveyor, slip m3_bankers_surveyor, question whether_it_has_happened_before: the pressing line is never said; pressed, the client gives the truth.` The converter writes `pressing` as `""` for a lie, and the Drive is written again (`tools/convert_drive.gd`, then `-- --check`): its four lies lose their copy of the truth in `pressing`, and nothing else changes.

`PlotChecks._line_sites` gains `truth` beside the other answers, so its variants are checked (S19, R12).

### 8.2 Answering when the client lies (INT-5; PB76 to PB78)

In `PlotInterview.ask`, step 3 for a lie:

- **The truth,** when the question is pressed and `gives_pressing` is set, or when the clerk knows `gives_fact`: `truth` is said, and `truth_fact` is learned at `conf` (7.5).
- **Otherwise the lie:** pressed, the `pressing` line if written; otherwise `answer`; said as a lie (8.3).

**Pressing is chosen with the question** (PB78; David, 10 December). There is no follow-up after an answer. A question is asked once, so a lie heard plainly stands for that client, and the drafts' **Press him.** is the Pressing tag. A clerk who doubts a client presses from the start and pays the patience for it. A clerk who learns the `gives_fact` fact only after asking can't go back to the question: the truth's own fact must come some other way.

The conversation keeps what was asked, so a client kept waiting overnight remembers it. The transcript is let go at the day's end, as today (INT-7).

### 8.3 The mark (PB79, PB80)

`Honesty.mark_at(sim, charisma) -> String` holds what `mark_for` does today, given the liar's charisma; `mark_for(sim, liar)` calls it with the adventurer's. A client's lie is marked with `mark_at(sim, interview.liar_charisma)`, 12, the attribute baseline. At today's read scores (`clerk.read_scores` 0, 12, 14, 15, 17, 18), the clerk reads no client's lie before the first promotion, and every client's from it: an aside from rank 1, italics from rank 4.

The line carries `"lie": true` and its mark, as `HallTalk.as_lie` gives a chat's. The aside is the shared `shifty` line (`data/lines/generic.json`), with `{name}` the client's name. No new lines.

A client's lie is not kept in `Beliefs` (`Honesty.keep_lie`) and is never put to them later (`Contradictions`): it is a line of a written interview, not an event in the client's memory, and a clerk who wants the truth presses, or comes back knowing it.

### 8.4 The random player

`random_player.gd`'s `_interview` picks, when the view has slip choices, up to three of them, plain or pressed at random (PR 2), so once lies land it meets them both ways. With no slip choices it draws nothing new, so the golden campaigns, which play with plots off, are unchanged.

### 8.5 Tests

`test_plot_interview.gd` adds: a lie said with no mark at rank 0, the aside (the shifty line with the client's name) at rank 1 and italics at rank 4, and no mark when the read score is under `interview.liar_charisma`; with `gives_pressing`, the truth and its fact when pressed, and the lie when asked plainly; without it, the lie when pressed, its `pressing` line where one is written; `gives_fact` known, the truth asked plainly; a question answered with a lie gone from the sheet; a client kept overnight keeps what was asked. `test_plot_checks.gd`: S36, S37 and the warning. `test_drive_played.gd`: the month-one smoke test has the random player ask the plot clients' questions; and a seeded run that asks every question of `m1_rook` before dispatch, with a party that covers beasts, comes back with the condition met. The converter's own test (or its `--check`): the four lies with `pressing` empty.

## 9. Lines

Two new shared lines in `data/lines/generic.json`, of a new kind, `ask` (`LineBank.KINDS`): the clerk's side of a question asked from the sheet, said by the narrator. Approved by David (10 December):

```json
{"id": "generic.ask.1", "kind": "ask", "text": ["You ask {topic}."]},
{"id": "generic.ask.pressing.1", "kind": "ask", "approach": ["pressing"], "text": ["You ask {topic}, and don't look away."]}
```

- `PlotInterview` asks the bank for kind `ask`, with the approach `pressing` when pressed; the bank already prefers a line that names the approach, and leaves out one whose approach doesn't suit.
- The Drive writes its topics about the client in the third person ("what she will do if he is dead"), which the clerk can't say to her face; "You ask what she will do if he is dead." can (PB70).
- A writer may give a question a `pressing` line of its own; pressed, a question without one has its plain `answer` (PB74).
- The warm narration David approved isn't needed, since nothing is asked warmly at the intake.

The line checks learn `{topic}` for kind `ask`, and that it is the only placeholder there.

## 10. The fixture

`tests/fixtures/plot_content/` changes in pull request 2, and again in 3. Beat first, then slip.

- **`hollin_graves`, `graves` (Osric Pye):** prompts and topics in the Drive's shape ("Ask what he saw." with the topic "what he saw"; "Ask whether anything was taken." with "whether anything was taken"), `conf` likely; `anything_taken` opens after `what_seen`, as now. `what_seen` reveals `from_below`, which the beat's own disruption condition needs, with undead.
- **`hollin_graves`, `bells` (Jory Brask):** `who_rings` stays a lie, with `gives_pressing` (PR 3), and its `truth` rewritten in his own words, since it is now said ("He found a hand drawn in ash..." is a note about him). A second question, a lie with `gives_fact` `from_below`, so a clerk who has already heard the sexton gets the truth without pressing.
- **`standing_stones`, `stones` (Hob Fenwick):** a question revealing `binding_stone`, the fact its disruption condition needs, so the condition can be met at dispatch; its cost is 2, so "(long)" is tested.
- **`drowned_bell`, `drowned_bell` (Tib Arkwright):** it has `pond_cold` already. A second question opening after the fact `from_below` (`after_facts`), learned at Hollin days before, with a `pressing` line; and a third with `after_mode` `all` over the other two. `pond_cold`'s check fixture gains a `warm` line, for the warning.
- **`mill_lights`, `lights` (Wat Hesketh):** a question whose answer has a variant on `hollin_graves_salted`.

The P2 and P3 tests keep their days: nothing above moves a beat or a band.

## 11. World state, saving and events

- **No new World state.** What an interview keeps is on its `Conversation`: the questions asked, in its `asked` list, saved and loaded as every conversation's are. Facts heard are `PlotWorld.known` entries, as in P3.
- **No save version change.** A save made before P4 has asked no slip questions, and its plot clients' sheets open fresh.
- **No new event types** (PB87). A fact heard writes `plot_fact_learned` with `how` `heard`, as P3's facts do. `test_event_types` keeps its count.
- **Scramble (TST-5):** `test_plot_scramble.gd` adds a plot client mid-interview. Which questions are open rests on what was asked and what the clerk knows, both the clerk's own, so scrambling hidden state changes no sheet. A line's `lie` field is never in a view.
- **With no plots, nothing changes (TST-2):** `test_plots_absent.gd` adds an intake played through: no slip choices, no `approaches`, the same transcript.

## 12. Tests across the pull requests

- Each test names the requirement it covers (INT-1 to INT-9, SCR-1).
- **No content ids (TST-6):** `plot_interview.gd` is checked like the rest of `sim/`.
- **The golden masters don't move.** Pull request 1 is behind a switch the tests' tuning leaves off, and pull requests 2 and 3 act only with a plot running, which the golden campaigns don't have.
- `sim/plot_interview.gd` and `tests/test_plot_interview.gd` go in the `plots` module of `tests/modules.json`.
- Pull requests 1 and 2 run the touched tests, then `--slow`. Pull request 3, the last of P4, runs everything: `-- --all --slow`.

## 13. Tuning

| Key | Game | Brief fixture | PR |
| --- | --- | --- | --- |
| `interview.named_patience` | true | false | 1 |
| `interview.patience_cost.pressing` | 1 | 1 | 2 |
| `interview.liar_charisma` | 12 (David, 10 December: for now) | 12 | 3 |

The `interview` section is already in the `tuning` of the `conversation` module; the `plots` module takes it too, and `clerk` (the read scores and the ranks for the marks) in pull request 3. No key is retired: `interview.patience_min` and `patience_max` stay for the onboarding week and the switch off.

## 14. Screens

In the paperwork style (UI direction, 3 December).

- **The question sheet at the intake:** for a plot client, the slip's open questions printed under "About the job", each with its Pressing tag at the end of the line and "(long)" after a long one; the intake's own lines in the clerk's hand at the foot. No dial. For anyone else, as today.
- **The transcript:** the narration as the narrator's lines are shown; a lie the clerk can read in italics or with its aside, as in a chat.
- **The case notes:** a fact heard reads "Anne Fairlie, at the desk".
- Nothing marks a plot client, a question still to open, or a lie the clerk can't read.

## 15. Decisions this brief takes

Numbered on from the P3 brief.

69. **PB69. A plot client's questions are choices built in code for the intake's hub, picked through `Simulation.choose` as the stock questions are.** The debrief already adds its questions this way, and an ordinary client's intake gains nothing.
70. **PB70. The clerk's side of a slip question is one line of narration from the line bank, made from its `topic`; the sheet shows its `prompt`, and the choice itself is silent.** The Drive's topics speak of the client in the third person and can't be said to them.
71. **PB71. What was asked is the conversation's `asked` list, as for every choice; a question's two options go together.** Quest gains no saved variable (PB49), and a client who waits overnight remembers.
72. **PB72. A question costs its `cost` asked plainly, and `interview.patience_cost.pressing` more pressed; only patience moves.** A client has no bond with the clerk for liking and trust to move, and being pressed costs them nothing more: no memory of it, and no change to their view of the guild (David, 10 December).
73. **PB73. No tone dial at the intake: each open question is offered plainly and, by a Pressing tag at the end of its line, pressed** (David, 10 December). Warm is not offered; the Drive writes no warm lines, and the checks warn of one.
74. **PB74. Pressed, a question's `pressing` line replaces `answer`, never adds to it; asked plainly, `answer` is said.**
75. **PB75. An answer teaches its fact as `heard`, from the client, at the question's `conf`; a one-off client's source is `quest:<id>`.** Two strangers are two sources.
76. **PB76. A client's lie is written, not weighed.** The writer decided this client lies. Honesty weighs an adventurer's trust and loyalty, which a client doesn't have with the clerk, and `honesty.enabled` doesn't change a written lie.
77. **PB77. The truth comes when the question is pressed and `gives_pressing` is set, and either way once the clerk knows `gives_fact`; `truth_fact` is what the truth teaches.** INT-5, read field by field.
78. **PB78. Pressing is chosen with the question** (David, 10 December). There is no follow-up after an answer: a question is asked once, and the drafts' "Press him." is the Pressing tag. A clerk who doubts a client presses from the start and pays its patience.
79. **PB79. The clerk reads every client's lie against `interview.liar_charisma` (12), so from the first promotion** (David, 10 December: for now). Clients have no attributes, and a number on each client would be a field no writer could see the use of.
80. **PB80. A client's lie is marked as a chat's, with the shared shifty aside,** and is not kept as a belief or put to them later.
81. **PB81. `truth` is a line,** as every answer is (VAR-1). A string is already a line, so no file changes.
82. **PB82. A lie that gives way when pressed never says its `pressing` line;** the checks warn of one, and the converter writes it empty.
83. **PB83. Every ordinary quest names its patience, read behind `interview.named_patience`; a file without one is ordinary.** On in the game and off in the tests' tuning, as the quest resolution stages were, so neither golden master moves. The draw is still made.
84. **PB84. The onboarding week keeps its curated patience,** the most there is, and its files gain no field.
85. **PB85. The 48 words are set by need, from the client's own words** (Appendix A; approved by David, 10 December): desperate when lives are at stake now, urgent when harm is spreading or a living has stopped, brisk for errands, officials and those after money, ordinary otherwise.
86. **PB86. A question costing 2 or more is marked "(long)" on the sheet.** Patience shows only as a mood; a number would show it.
87. **PB87. P4 writes no new events.** A fact heard writes `plot_fact_learned`; a lie or a truth is in the transcript only.
88. **PB88. A quest's questions come through one function, `PlotInterview.questions`,** which P5 extends with a ripple's question on an ordinary client's sheet (RIP-5).

## 16. David's answers (10 December)

1. **Pressing (PB78):** no follow-up after an answer. The brief had proposed one, "Is that the whole of it?"; it is gone, with its lines, the client's replies to it and the flags it needed.
2. **How readable clients are (PB79):** `interview.liar_charisma` stays at 12, so every client's lie can be read from the clerk's first promotion, for now.
3. **The 48 patience words** (Appendix A): accepted.
4. **The new lines** (section 9): accepted. The plain and pressing narrations stand; the warm one, the press lines and the replies are no longer needed.
5. **Should pressing a client cost more than patience?** No (PB72). A pressed client doesn't remember it, and their view of the guild doesn't move.
6. **The tone dial (PB73):** taken out of the interview, as friction the desk doesn't need. Each question is an option of its own, with a Pressing tag beside it.

## 17. Pull requests

Three, into `claude/pensive-gauss-91me3q`, each leaving the game playable, every test passing headless, and both golden masters unchanged.

1. **Every client names their patience.** The field and its check, the template, the 48 words, `interview.named_patience`, `DeskVisits.receive_slips`; the tests of 6.4. README: a status row ("Patience by need", INT-8), PB83 to PB85, the tuning table. May be built beside pull request 2.
2. **The slip's questions at the desk.** `PlotInterview` (open questions, choices, asking, pressing, facts heard); `Interview`'s choices and effects; silent choices in `Conversation`; `CaseNotes.HEARD`; the `ask` lines; `interview.patience_cost.pressing`; the sheet's tags and "(long)"; S33 to S35, the warm warning and `WAITS`; the templates; the fixture; the random player; the tests of 7.8. README: a status row ("Plot stage P4, part 1"), PB69 to PB75 and PB86 to PB88.
3. **Lies and the truth.** Lies, the truth, `Honesty.mark_at`, `interview.liar_charisma`; `truth` a line, S36, S37 and the warning; the converter and the Drive written again; the tests of 8.5; the full run with `--all --slow`. README: a status row ("Plot stage P4: done"), PB76 to PB82, the tuning table.

## 18. Not in this brief

Ripples and their interview question (P5). Visits and chases (P6). Recon (P9), for what no client could tell. A client's lie kept in their memory and put to them later, or their view moved by being pressed (David, 10 December: no). Follow-ups after a client's answer, which the dialog direction plans (3.3), and which the interview leaves for now (PB78). The tone dial in chats in the hall, which this brief leaves as it is. Spoken clerk lines for each question in place of the narration, which is writing for David to ask for if he wants it. Typed questions (conversation stage 7).

## 19. Done when

- Every test passes headless, read from the totals, and both golden fixtures are unchanged.
- With no files in `data/plots/` and `interview.named_patience` off, the game plays exactly as today.
- With the fixture: the Hollin sexton's sheet shows his open questions under "About the job", each with its Pressing tag, and no dial; asking what he saw writes "The graves were opened from below, not dug from above." in the case notes, as heard from Osric Pye at the desk, and opens the next question. Jory Brask lies about the bells, and the lie shows as an aside once the clerk is promoted; pressed, he tells the truth, and the hand drawn in ash goes in the notes. Asked the long question, the standing stones' shepherd tells of the binding stone, and a party sent after that, covering undead, comes back disrupted, not hollow.
- In the game, with the Drive: Anne Fairlie, desperate, has the patience for all six of her questions, her list opening once she is asked whether anyone else is missing, and the Brindle road job can be sent knowing what undoes it. Aurelian Gold, brisk, has patience for a few of his six, says it has never happened before unless the question is pressed, when he tells of the shepherd from Gallows Hill, and the clerk must choose whether to ask what Sloe told him, which undoes the job, or where Sloe lodges.
- Every ordinary client's patience reads as their need: the client from the Pale Mother's Choir has time for every question, the valet at the masquerade for few.

## Appendix A. Patience for the 48 ordinary quests (PB85)

Approved by David (10 December). The five the Drive withdraws while it runs (RUN-13) are marked with an asterisk.

| Quest | Title | Patience | From what the client says |
| --- | --- | --- | --- |
| q001 | Goats on the Chapel Roof | brisk | A nuisance; "I say it is goats" |
| q002 | The Toll Bridge Squabble | ordinary | Wants it settled before market day |
| q003 | Foxes in the Hen House | ordinary | Six hens this week, and a plain answer in mind |
| q004 | The Lockbox Nobody Can Open | brisk | An heir who wants what is inside |
| q005 | Greyleaf from Mossback Hollow | ordinary | Before the frost, and in no hurry today |
| q006 | Rats in the Brewery | brisk | A landlord with a cellar to run |
| q007 | The Ghost in the Privy | urgent | "It is getting urgent" |
| q008 | Escort the Cheese Cart | urgent | "I am a nervous man", and the fair won't wait |
| q009 | Wasps in the Bell Tower | ordinary | A nest to clear, and nobody hurt |
| q010 | The Scarecrow That Moves | ordinary | Half thinks it is the Pell boys |
| q011 | Beavers at the Mill Weir | urgent | The mill wheel has stopped |
| q012 | A Gentle Word with the Cooper | brisk | A creditor after forty silver |
| q013 | The Bandit Who Writes Letters | ordinary | So far only hats |
| q014 | Something in the Mill Cellar | ordinary | Worried, but the miller calls it simple |
| q015 | Spiders in the Weaving Shed | urgent | The looms are stuck |
| q016 | Lights on Wardens' Cairn | brisk | Thinks it is the Tavish lad courting |
| q017 | The Collapsed Hill Shrine | ordinary | The offerings can wait a little |
| q018 | The Boar of Ashen Wood | urgent | Three fields, and the hunters have stopped going |
| q019 | The Bishop's Letter | brisk | An errand for the abbey |
| q020 | Wisps on the Marsh Path | ordinary | Amused more than afraid |
| q021 | The Peddler's Stolen Mule | urgent | His mule and every pot he owns |
| q022 | The Graves at Pellow | urgent | The sexton has quit |
| q023 | Lord Fennick's Tomb | brisk | A cousin after the silver |
| q024 | Feathers from Calder Crag | brisk | An agent for a buyer in the city |
| q025 | The Smugglers' Cove | ordinary | Has terms to set, not a loss to stop |
| q026 | The Ogre at Fallow Ford | urgent | "The flock is running out" |
| q027 | Ghouls in the Low Crypt | urgent | Ghouls under the church |
| q028 | Escort to the Glass Monastery | ordinary | A father who wants it done right |
| q029* | The Wyvern Calf | urgent | Sheep taken from the high pasture |
| q030 | The Witch of Sallow Fen | ordinary | A quarrel with two sides to it |
| q031 | Raiders at Highmoor | desperate | Two farms burned, and they come at night |
| q032 | The Sealed Library | brisk | The college's errand, and its patience is spent |
| q033 | The Barrow on Gallows Hill | urgent | It has started coming out at night |
| q034* | The Trolls' Bridge Dispute | brisk | A caravan master paying twice |
| q035 | Something in the Orchard | ordinary | Not sure what it is |
| q036 | The Drowned Chapel | ordinary | The brothers want their relics back |
| q037 | The Basilisk Trail | urgent | Stone sheep along the verge |
| q038 | The Masquerade Letters | brisk | A valet who says only what he must |
| q039* | The Hill Giant's Toll | urgent | "The beef is running out" |
| q040 | The Necromancer's Tower | desperate | The dead of three villages gone |
| q041* | Manticore over the Pass | ordinary | Heard it from a drunk drover |
| q042 | The Vault beneath the Exchange | brisk | A banker; a vault shut for a century can wait a week |
| q043 | Holloway House | brisk | A family that wants it handled quietly |
| q044 | The Wyrmling's Lair | urgent | Before it grows |
| q045 | The Thornwood Treaty | brisk | A marshal's errand |
| q046 | The Siege Golem | urgent | "It is walking towards the town" |
| q047* | Smoke over Coldwater | ordinary | Worried, and calm about it |
| q048 | The Pale Mother's Choir | desperate | People walk out to listen and don't come home |
