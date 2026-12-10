# Plot Build Brief: The Written Interview (P4)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P4 of `plot-content-requirements.md` (draft 2, 9 December) into work: the client's side of discovery. A plot client's own questions join the posting interview, asked warmly, in a businesslike way or pressingly; their answers teach the clerk facts; a few clients lie, and pressing them or knowing better gets the truth. It also brings in INT-8 for every quest: ordinary clients name their patience by how badly they need the help, as plot clients have since P3.

It was checked against the code at `b225785` (pull request #87 merged). It follows the P3 brief (`plot-p3-build-brief.md`) in form, and its decisions continue that brief's numbering from PB69 (section 15). Requirement ids in brackets, such as (INT-5), point at the requirements. Where this brief takes a side on something the requirements leave open, it says so and lists it in section 15, so David can overrule it before the build starts. Section 16 asks him five questions; each has a default, so nothing waits on the answers.

**Why now.** The Drive is in the game with 296 interview questions on its 87 jobs: 46 teach a fact, 32 open only after another (every major sign has at least one, INT-9), and four are lies (Aurelian Gold, Constable Ferris, Wat Tully, Amos Weir). Every one of its twelve disruption conditions names a fact a client can tell the clerk before the party goes. Until the questions are played, only one of the twelve can be met at dispatch (the Openshaw boundary stone, through an earlier job's observation): the other eleven always come back hollow, and the clerk's only chance is the custom quest afterwards.

---

## 1. What this delivers

When the three pull requests here are merged:

- **Every client names their patience by need** (INT-8): desperate, urgent, ordinary or brisk, written on each of the 48 ordinary quests as on plot slips. The random draw goes, behind a switch, so the golden masters don't move.
- **A plot client brings their own questions.** The question sheet shows the slip's questions under "About the job", beside the intake's own (how many hands, has anyone tried, the fee). Only the questions open now are shown: one that opens after another appears once that one is asked, or once the clerk knows the fact it waits for (INT-1, INT-2).
- **How the clerk asks matters.** The tone dial, already on the sheet for chats in the hall, turns for a plot client too: warm, businesslike or pressing. Each question costs its patience, more when pressed; an answer written for the mood is said in place of the plain one (INT-3, INT-4).
- **Answers teach facts.** An answer that reveals a fact writes it in the case notes, at the question's confidence, as heard from the client at the desk (INT-6). The clerk who asks the right questions briefs the party with what undoes the villain's work, and the job comes back disrupted, not hollow.
- **Some clients lie.** A lie is said as written and teaches nothing. From the clerk's first promotion it can show, as a chat's lies do: an aside, then italics (INT-5).
- **Pressing gets the truth where the writer allows it.** Asked pressingly, or pressed after the answer with "Is that the whole of it?", a client who gives way tells the truth, and its fact goes in the notes. A client faced with something the clerk already knows gives way too. A client with nothing more to say holds to what they said, and the press has cost patience for nothing.
- **Nothing else changes without plots.** With no files in `data/plots/`, an intake plays as today; with `interview.named_patience` off, as the tests' tuning has it, so does patience.

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q`. Branch from it for each pull request.
- **Read first:**
  - `plot-content-requirements.md` (draft 2): sections 8 (facts), 9.1 and 9.2 (the interview), 9.7 (variants), 15 (SCR-1) and 18.
  - `plot-p3-build-brief.md`: sections 3, 5, 9 (facts and the case notes), 16 (PB41 to PB68) and 18 (what the converter writes).
  - `dialog-direction-2026-12-04.md`, section 3.3 (one answer, then follow-ups).
  - `docs/content/beat.md` (the `interview` row), `quest.md` and `writing-a-plot.md`.
  - One Drive job with a gated question and a lie, end to end: the banker's surveyor in `docs/plots/the_drive/drafts/the-drive-month-3-draft.md` (Aurelian Gold), against `data/plots/the_drive/beats/m3_bankers_surveyor.json`.
  - In `sim/`: `interview.gd` (`draw_client`, the context), `conversation.gd` (`choices`, `ask`, `has_topics`, `_choice_defs`), `hall_talk.gd` (`topic_choices`, `clerk_line`, `as_lie`: the model for a context with topics), `honesty.gd` (`mark_for`, `read_score`), `simulation.gd` (`ask`, `choose`, `conversation_view`, `_context_for`, `take_approach`, `approach_def`), `desk_visits.gd` (`receive_slips`, `tire_clients`, `settle_interview`), `clients.gd` (`at_intake`), `onboarding.gd` (its intake), `plot_desk.gd` (`_post`), `case_notes.gd` (`learn`, `from_words`), `plot_content.gd` (`SHAPES`), `plot_checks.gd` (the question checks, `WAITS`, `_line_sites`), `quest.gd` (`OTHER_FIELDS`, `validate`).
  - In `data/`: `dialog/quest_intake.json`, `talk/topics.json`, `talk/approaches.json`, `lines/generic.json` (the `shifty` aside).
  - In `ui/`: `talk/question_sheet.gd`, `talk/tone_dial.gd`, `main.gd` (`_on_choose`, `_is_topic`).
  - In `tools/`: `random_player.gd` (`_interview`), `convert_drive.gd` (the questions, near line 250).
  - In `tests/`: `test_interview.gd`, `test_clients.gd`, `test_plot_desk.gd`, `test_drive_played.gd`, `test_plot_checks.gd`, `test_plot_scramble.gd`, `test_plot_save.gd`, `test_plots_absent.gd`, `test_talk_view.gd`, `test_declaration_loops.gd`.
- **Pull request 1 stands apart** (section 6). It touches no plot code and can be built beside pull request 2 in a second session; the two meet only in `Interview.draw_client`.

## 3. House rules this work must keep

All of section 3 of the P1 and P2 brief, and of the P3 brief, holds. In particular, and new for P4:

1. **No content id in code** (CON-1). The four patience words, the three approaches, the question fields and the topic kinds `slip` and `press` are the shape's own words and may be in code; no plot, beat, slip, question, fact or person id may.
2. **Quest and Party gain no saved variable** (PB49). What P4 keeps about an interview lives on its `Conversation`, which is saved already: which questions were asked, and which were answered truly, as the conversation's flags (PB71). No save version change.
3. **Nothing new is offered to the player without a plot** (PB61). The intake's hub has topics only while the client has a question to offer (PB69), so an ordinary client's sheet, the dial, and the random player's draws in the golden campaigns are as today.
4. **New randomness comes from the conversation's own generator,** as every talk's does: which narration line, which press line, which hold. The plot stream is not drawn on.
5. **The screen reads only the view functions.** The slip's questions reach the sheet as topic choices in `conversation_view`; nothing is added to `view()`.
6. **The intake keeps its graph.** The greeting, the stock questions, the rating, the fee and haggling are untouched (INT-1).
7. The README's status table and "Rules the brief left open" are kept in each pull request. New lines and content are marked as drafts for David.

## 4. What the code does differently from the requirements, and how this brief settles it

Numbered on from the P3 brief's R27.

| # | The requirements assumed | The code at `b225785` | This brief |
| --- | --- | --- | --- |
| R28 | The question sheet gains the slip's questions (INT-1) | The intake is a fixed graph (`quest_intake.json`) whose hub has choices and no topics. Choices built in code exist (`more_choices`, used by P3's debrief) but take no approach | The slip's questions are topics of the intake's hub, asked through `Simulation.ask` in an approach (7.1; PB69) |
| R29 | The mood is the existing approach (INT-4) | Approaches exist only for chats in the hall: `Simulation.ask` refuses any key but `adventurer:`, and the tone dial shows when a conversation has topics | `ask` takes an intake key whose client has questions, and the dial shows for them (7.1) |
| R30 | A lie uses the lie system as built: markers by the clerk's rank, resistance by charisma (INT-5) | `Honesty.choose` weighs an adventurer's trust, loyalty and temperament; `Honesty.mark_for` reads an adventurer's charisma. Townsfolk, staff and one-off clients have no attributes | The slip's lie is written, not weighed (PB76). Its mark is read as a chat's, against `interview.liar_charisma` (8.3; PB79) |
| R31 | The client gives the truth when the mood is pressing (INT-5) | The drafts write it as a follow-up: the lie, then **Press him.** The sheet has no follow-ups yet (the dialog direction, 3.3, plans them) | Both: asked pressingly, or pressed after the answer, the press offered after every answer so it never gives a lie away (8.2; PB78) |
| R32 | An answer records its fact at the question's confidence (INT-6) | `CaseNotes.learn` knows `noticed` and `appraised`, from adventurers and the Magic Room | A third way, `heard`, from the client (7.5; PB75) |
| R33 | Every quest names its patience (INT-8) | Ordinary patience is drawn from 5 to 8; quest files have no `patience` | A `patience` word on each quest file, read behind `interview.named_patience` (section 6; PB83) |
| R34 | The workbench's `truth`, `truth_fact`, `gives_pressing` and `gives_fact` (P1 brief, 6.7) | Read by nothing, and nothing says what `gives_fact` does. The converter writes the truth into both `truth` and `pressing` | Settled field by field in 8.1. `truth` becomes a line (PB81); the converter writes `pressing` empty for a lie (PB82) |
| R35 | A question's `topic` and `prompt` | The Drive's `prompt` is a direction ("Ask about the horse.") and its `topic` follows "ask" ("about the horse"); the fixture's are a question ("What did you see?") and a subject ("the graves") | The Drive's shape: the sheet shows `prompt`, and the transcript says "You ask {topic}." (PB70). The fixture is rewritten (section 10) |
| R36 | Questions are asked, and open after others (INT-2) | `Conversation.ask` keeps no record of the topics raised; only `choose` fills `asked` | Asked, pressed and true are the conversation's flags (PB71) |
| R37 | Each question costs its patience cost (INT-3) | A chat's approach spends an adventurer's daily patience (`Simulation.take_approach`); an intake spends its conversation's | The same arithmetic on the conversation's patience, the approach's rules read on the client's temperament (7.4; PB72, PB73) |

## 5. Shared pieces

### 5.1 Files

| File | Class | PR | What changes |
| --- | --- | --- | --- |
| `sim/plot_interview.gd` | `PlotInterview` (new) | 2, 3 | A plot client's questions: which are open, asking one, mood answers, facts heard, lies and pressing. Static functions taking `sim: Simulation`, as `Plots` has |
| `sim/interview.gd` | `Interview` | 1 to 3 | `draw_client` takes an ordinary quest's word (PR 1). The context gains `topic_choices`, `offers`, `clerk_line`, `answer` and `talked_out`, which hand a plot quest to `PlotInterview` and give nothing for any other, and a `sim` variable, as `HallTalk` has |
| `sim/conversation.gd` | `Conversation` | 2 | A node's `topics` may be `"offered"`; `has_topics(ctx)`; an empty clerk's line is not said (7.1) |
| `sim/simulation.gd` | `Simulation` | 2 | `ask` takes `intake:` keys and settles the interview after; `conversation_view` adds `approaches` when the hub has topics now; `_context_for` gives `Interview` the simulation. A few lines, under `test_simulation_size`'s limit |
| `sim/case_notes.gd` | `CaseNotes` | 2 | `HEARD`, and `from_words` for it |
| `sim/honesty.gd` | `Honesty` | 3 | `mark_at(sim, charisma)`, which `mark_for` calls with an adventurer's |
| `sim/desk_visits.gd`, `sim/quest.gd` | | 1 | The word read from the quest file; the field checked |
| `sim/plot_content.gd`, `sim/plot_checks.gd` | | 2, 3 | `truth` a line; checks S33 to S37; a warning; `WAITS` |
| `data/dialog/quest_intake.json` | | 2 | The hub's `"topics": "offered"` |
| `data/talk/topics.json` | | 2, 3 | Two entries, `slip` and `press` (section 9) |
| `data/quests/*.json` | | 1 | `patience` on all 48 (Appendix A) |
| `ui/talk/question_sheet.gd`, `ui/main.gd` | | 2 | "(long)" after a question that costs 2 or more; the intake refreshed after an ask |
| `tools/random_player.gd` | | 2, 3 | Asks a plot client's questions, and presses |
| `tools/convert_drive.gd`, `data/plots/the_drive/` | | 3 | `pressing` empty for a lie; the Drive written again |

`Interview` holding the simulation follows `HallTalk`: `Simulation`'s declarations never name `Interview` (it is made in `_context_for`, inside a function body), so no declaration loop forms. `test_declaration_loops.gd` must still pass; if it doesn't, `Interview` takes the parts it needs instead, as that test's notes describe.

### 5.2 The switches

- **`plots.enabled`**, as before. With no plot running, `PlotInterview` gives nothing, the hub has no topics, and an intake is as today.
- **`interview.named_patience`** (PR 1): on in `data/tuning.json`, off in `tests/fixtures/tuning_brief.json`. Off, patience is drawn as today.

### 5.3 Where `Simulation` and the desk are touched

| What | Where | PR |
| --- | --- | --- |
| Patience by need | `DeskVisits.receive_slips`: the quest file's word to `Interview.draw_client` | 1 |
| A plot client's questions on the sheet | `Conversation.choices` with `"topics": "offered"`; `Interview.topic_choices` | 2 |
| Asking one | `Simulation.ask` for `intake:` keys; `Interview.answer` | 2 |
| The dial | `conversation_view`: `approaches` when `has_topics(ctx)` | 2 |
| A fact heard | `PlotInterview` calls `CaseNotes.learn` with `HEARD` | 2 |
| Walking out on a question | `Simulation.ask` calls `DeskVisits.settle_interview` after an intake ask | 2 |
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

Appendix A proposes a word for each of the 48, read from the client's own words: **desperate** when lives are at stake now, **urgent** when harm is spreading or a living has stopped, **brisk** for errands, officials and those after money, and **ordinary** otherwise (PB85). That gives three desperate, fifteen urgent, sixteen ordinary and fourteen brisk: 6.3 points of patience on average, against the draw's 6.5. Quest files have no `draft` field, so the pull request's description marks the words as content for David.

### 6.4 Tests

`test_interview.gd`: the word read and its number given, with the switch on and off; a file without a word is ordinary; the draws after patience are the same either way; the client's view of the guild still moves it. `test_data.gd` passes with the 48 words. The onboarding tests: Wenna's clients as before.

## 7. Pull request 2: the slip's questions at the desk

### 7.1 Topics at the intake (INT-1; PB69)

The intake's hub gains `"topics": "offered"`. `Conversation.has_topics(ctx)` is true for a node whose `topics` is `true`, as for chats, or `"offered"` while `ctx.topic_choices()` is not empty. The callers that ask it (`choices`, `ask`, `conversation_view`) pass their context. An ordinary client offers none, so their sheet, their view and their talk are as today, and the golden campaigns draw nothing new.

`Interview` becomes a context with topics:

- `topic_choices()`: `PlotInterview.choices(sim, quest, conversation)`, or `[]` for a quest that is not a plot quest;
- `offers(topic_id)`: whether a topic is one of them;
- `clerk_line(topic_id, approach)`: `""` for a slip question, whose narration comes with the answer (PB70); for a press, one of the `press` entry's lines;
- `answer(topic_id, approach)`: `PlotInterview.ask(...)`, the lines said in reply;
- `talked_out()`: patience at 0, so the graph's `walk_out` follows.

`Conversation.ask` leaves out the clerk's line when it is empty, so a slip question's transcript is the narration and then the client.

`Simulation.ask` takes an `intake:` key whose conversation has topics now, with a chat's refusals, and after it calls `RoadNotes.from_client` and `DeskVisits.settle_interview`, as `choose` does at the intake: a client whose patience runs out on a question walks out as on any other. `conversation_view` adds `approaches` when the conversation has topics now, which is when the dial shows (UXD-11).

### 7.2 Which questions are on the sheet (INT-2)

`PlotInterview.questions(sim, quest)` gives the questions a quest carries: a plot slip's `interview.questions`. P5 adds a ripple's question to an ordinary client's sheet through it (RIP-5; PB88). `PlotInterview.open(sim, quest, conversation)` keeps those:

- not yet asked (`slip_asked:<id>` is not among the conversation's flags);
- whose gate is open: no `after_nodes` and no `after_facts`; or, with `after_mode` `any`, at least one named question asked or named fact known; with `all`, every one. A fact counts at any confidence (FCT-8) and from any source, so a fact from another job's debrief, or another client, opens it too.

Questions not yet open are not shown, and nothing hints that they exist.

`PlotInterview.choices` gives, in order:

1. the press, when one is offered (8.2): `{"id": "press:<question id>", "text": the press entry's label, "topic": true}`, with no heading, so the sheet prints it first;
2. each open question, in the slip's order: `{"id": "slip:<question id>", "text": its prompt, "heading": the slip entry's heading, "topic": true, "long": cost of 2 or more}`.

Ids are the question's id within its quest; nothing names the plot, beat or slip.

### 7.3 Asking one (INT-3, INT-4)

`PlotInterview.ask(sim, quest, conversation, "slip:<id>", approach)`:

1. **Patience** (7.4).
2. **Mark it asked:** the flag `slip_asked:<id>`; and `slip_last:<id>`, replacing any earlier `slip_last:`, names the question a press would follow (8.2).
3. **The clerk's side:** one line of narration, drawn on the conversation's generator from the `slip` entry's lines for the approach, with `{topic}` the question's `topic`: "You ask about the horse." (PB70).
4. **The answer** (a lie is section 8): the line written for the mood, `warm` or `pressing`, when there is one; otherwise `answer` (PB74). Said by the client with `PlotLines.say`, against the plot's flags (VAR-1).
5. **The fact:** when `reveals` names one, it is learned (7.5).

Businesslike has no line of its own: it is the plain question, and `answer` is its line. Every answer is a line, so a repeat client can be written to answer differently (as the Drive's records, P-20, plan for openings).

### 7.4 Patience (INT-3; PB72, PB73)

A question costs its `cost`, moved by the approach as a chat's topic is (`Simulation.take_approach`): plus the approach's own `patience` (pressing, 1), plus the `patience` of each of its rules whose trait the client meets (businesslike, -1 for a client of discipline 60 or more). Never below 1, unless the question's cost is 0, when it is free. It is spent with `Conversation.spend_patience`.

The trait is read on the client: a townsperson's or a member of staff's temperament (`Person.temperament`), or `temperament.default` (50) for someone seen only once. Only patience moves. The rules' `liking` and `trust` are a bond with the clerk, and a client has none (PB72); a client's view of the guild moves by how their job goes, as before (DEB-9).

### 7.5 Facts heard (INT-6; PB75)

`CaseNotes.learn(sim, key, CaseNotes.HEARD, source, conf, "")`, where:

- `key` is `CaseNotes.key_for(data, plot id, fact id)`;
- `source` is the client's id (a townsperson's or a member of staff's), or `quest:<quest id>` for someone seen only once, so two strangers are two sources (FCT-3);
- `conf` is the question's: the Drive writes **likely** where the client saw it and **hearsay** where they pass it on (the Drive's records, P-8). Hearsay from a second client makes it likely, as FCT-3 says.

`CaseNotes.from_words` for `heard` is the client's name and "at the desk" ("Anne Fairlie, at the desk"), the name from the town, the staff or the quest's `client_name`.

A fact heard is known at once: it opens a later question's gate, it is among the facts at dispatch (the disruption condition, RES-3), and it brings an observed beat's slips to the desk the next morning (QST-4).

### 7.6 The sheet (SCR-1)

The question sheet already lays out a conversation with topics. The slip's questions print as topics under their heading, and the intake's own choices (the stock questions, the fee, turning the client away) go in the clerk's hand at the foot, as a chat's goodbye does. The one change: a question marked `long` prints "(long)" after it, in faint ink (PB86). The dial turns as in a chat and keeps its setting.

`main.gd` already sends a topic to `ask` (`_is_topic`). After an ask at the intake it refreshes the form and the counter as it does after a choice.

### 7.7 Shape and checks

The `interview` row of `docs/content/beat.md`, and `writing-a-plot.md`, say what P4 plays: that `topic` is said as "You ask {topic}." and `prompt` is what the sheet shows, how gates, costs and moods work, and what a lie needs (8.1).

New checks, numbered on from S32. Each has a failing fixture in `tests/test_plot_checks.gd` asserting its message.

| # | Check | Message |
| --- | --- | --- |
| S33 | A question has a `prompt` and a `topic` | `Plot barrow_rising, beat hollin_graves, slip graves, question what_seen: the topic is empty; it is said as "You ask {topic}.", so write it to follow "ask", as "what he saw".` |
| S34 | No question opens only after itself, directly or through others | `Plot barrow_rising, beat hollin_graves, slip graves, question anything_taken: it opens only after itself (anything_taken, what_seen); it could never be asked.` |
| S35 | A question that teaches a fact (`reveals`, or a lie's `truth_fact`) has a `conf` | `Plot barrow_rising, beat hollin_graves, slip graves, question what_seen: it reveals from_below but has no conf; it is hearsay, likely, reported or confirmed.` |

`PlotChecks.WAITS` drops "interview question (P4)".

### 7.8 Tests

`test_plot_interview.gd` (new, in the `plots` module): an ordinary client's hub has no topics and their view no `approaches`; a plot client's open questions in order, under the heading; a gated question appearing once its question is asked, with `any` and `all`, and once its fact is known from elsewhere; each asked once; the cost in each approach, a disciplined client's businesslike discount, a cost of 0 free; a one-off client's default temperament; mood lines and the plain answer; a variant on an answer; the fact heard, its source and confidence, and two clients raising hearsay to likely; the fact among the facts at dispatch, so the condition is met (the fixture's `standing_stones`, its fact heard, comes back `disrupted` with a party that covers undead); an observed beat posted the morning after a fact is heard; a client walking out on a question. `test_dialog.gd`: `"topics": "offered"`. `test_plot_save.gd`: a plot client saved mid-interview with two questions asked, loaded with the same sheet. `test_talk_view.gd`: the sheet with the dial, the heading and "(long)".

## 8. Pull request 3: lies and pressing (INT-5, INT-9)

### 8.1 The fields of a lie

| Field | What it means in the game |
| --- | --- |
| `lie` | `answer`, and the `warm` and `pressing` lines if written, are a lie |
| `truth` | The true answer, a line (PB81) |
| `truth_fact` | The fact the truth teaches, at `conf` |
| `gives_pressing` | Asked or pressed pressingly, the client gives the truth |
| `gives_fact` | Asked or pressed when the clerk already knows this fact, at any confidence, the client gives the truth whatever the approach: they can't keep the lie up against what the clerk knows |

A lie must have a way to its truth, and teaches nothing itself (CON-2). The checks:

| # | Check | Message |
| --- | --- | --- |
| S36 | A lie has a `truth`, and `gives_pressing` or `gives_fact`; its `reveals` is empty | `Plot barrow_rising, beat hollin_graves, slip bells, question who_rings: the client lies, but nothing gets the truth; set gives_pressing, or gives_fact for a fact that makes them give way.` and `...: a lie teaches nothing; put the fact its truth gives in truth_fact.` |
| S37 | `truth`, `truth_fact`, `gives_pressing` and `gives_fact` appear only on a lie | `Plot barrow_rising, beat hollin_graves, slip graves, question what_seen: it has a truth but isn't a lie; set lie, or clear the truth.` |

**A warning:** a lie that gives way when pressed has a `pressing` line, which is never said (PB82): `Plot the_drive, beat m3_bankers_surveyor, slip m3_bankers_surveyor, question whether_it_has_happened_before: the pressing line is never said; pressed, the client gives the truth.` The converter writes `pressing` as `""` for a lie, and the Drive is written again (`tools/convert_drive.gd`, then `-- --check`): its four lies lose their copy of the truth in `pressing`, and nothing else changes.

`PlotChecks._line_sites` gains `truth` beside the other answers, so its variants are checked (S19, R12).

### 8.2 Answering when the client lies (INT-5; PB76 to PB78)

In `PlotInterview.ask`, step 4 for a lie:

- **The truth,** when the approach is pressing and `gives_pressing` is set, or when the clerk knows `gives_fact`: `truth` is said, `truth_fact` is learned at `conf` (7.5), and the flag `slip_true:<id>` is set.
- **Otherwise the lie:** the line for the mood, or `answer`, said as a lie (8.3).

**The press** (PB78). After a slip question asked in any approach but pressing, unless its truth has already come out, the sheet offers `press:<id>` for the question named by `slip_last:`, until another question is asked. Each question can be pressed once. It costs what asking that question pressingly would (7.4), whatever the dial says, and the flag `slip_pressed:<id>` is set. The clerk says one of the `press` entry's lines ("Is that the whole of it?"), and:

- for a lie that gives way (as above): the truth, its fact, and `slip_true:<id>`;
- for a lie that doesn't: one of the `press` entry's `holds` ("That's all I know."), said as a lie;
- for a true answer with a `pressing` line: that line, and its fact if it reveals one;
- for a true answer without one: a hold, plainly.

The press is offered after true answers as well as lies, so the offer never gives a lie away: what tells the clerk is the mark, the client's own words, and the facts the clerk already has. Pressing a client who has nothing more to give costs patience, which is the price of doubting them.

The flags are the conversation's, so a client kept waiting overnight remembers what was asked and what they gave away. The transcript is let go at the day's end, as today (INT-7).

### 8.3 The mark (PB79, PB80)

`Honesty.mark_at(sim, charisma) -> String` holds what `mark_for` does today, given the liar's charisma; `mark_for(sim, liar)` calls it with the adventurer's. A client's lie is marked with `mark_at(sim, interview.liar_charisma)`, 12, the attribute baseline. At today's read scores (`clerk.read_scores` 0, 12, 14, 15, 17, 18), the clerk reads no client's lie before the first promotion, and every client's from it: an aside from rank 1, italics from rank 4.

The line carries `"lie": true` and its mark, as `HallTalk.as_lie` gives a chat's. The aside is the shared `shifty` line (`data/lines/generic.json`), with `{name}` the client's name. No new lines.

A client's lie is not kept in `Beliefs` (`Honesty.keep_lie`) and is never put to them later (`Contradictions`): it is a line of a written interview, not an event in the client's memory, and a clerk who wants the truth presses, or comes back knowing it.

### 8.4 The random player

`random_player.gd`'s `_interview` asks, when the view has slip topics, up to three of them in a random approach (PR 2), and presses at random when a press is offered (PR 3). With no topics it draws nothing new, so the golden campaigns, which play with plots off, are unchanged.

### 8.5 Tests

`test_plot_interview.gd` adds: a lie said with no mark at rank 0, the aside (the shifty line with the client's name) at rank 1 and italics at rank 4, and no mark when the read score is under `interview.liar_charisma`; with `gives_pressing`, the truth and its fact, asked pressingly and through the press; without it, the hold, as a lie; `gives_fact` known, the truth to a warm question; the press offered after a true answer too, once a question, and gone after the next question; pressing a true answer with and without a `pressing` line; the press's cost whatever the dial; a client kept overnight keeps their flags. `test_plot_checks.gd`: S36, S37 and the warning. `test_drive_played.gd`: the month-one smoke test has the random player ask the plot clients' questions; and a seeded run that asks every question of `m1_rook` before dispatch, with a party that covers beasts, comes back with the condition met. The converter's own test (or its `--check`): the four lies with `pressing` empty.

## 9. Lines

New shared lines in `data/talk/topics.json`, beside the chat's topics. `HallTalk` names the topics it offers one by one, so a chat never shows these. Drafts, for David (section 16, question 4):

```json
"slip": {
  "heading": "About the job",
  "label": "{prompt}",
  "narrated": true,
  "ask": {
    "warm": ["You ask, gently, {topic}."],
    "businesslike": ["You ask {topic}."],
    "pressing": ["You ask {topic}, and don't look away."]
  }
},
"press": {
  "heading": "",
  "label": "Is that the whole of it?",
  "ask": {"pressing": ["Is that the whole of it?", "I think there's more to it than that."]},
  "holds": ["That's all I know.", "I've told you what I know.", "There's no more to it than that."]
}
```

- **The narration** is the clerk's side of a slip question, said by the narrator, as "{client_name} walks out." is. The Drive writes its topics about the client in the third person ("what she will do if he is dead"), which the clerk can't say to her face; "You ask, gently, what she will do if he is dead." can (PB70).
- **The press** is the clerk's own words, said by the clerk.
- **The holds** are the client's, plain, and fit a true answer and a lie alike, on the fourth hearing as on the first.
- A writer may give a question a `pressing` line of its own; the holds are for those without one.

`test_lines.gd`, or a test of the topics, checks that `{topic}` and `{prompt}` are the only placeholders.

## 10. The fixture

`tests/fixtures/plot_content/` changes in pull request 2, and again in 3:

Beat first, then slip.

- **`hollin_graves`, `graves` (Osric Pye):** prompts and topics in the Drive's shape ("Ask what he saw." with the topic "what he saw"; "Ask whether anything was taken." with "whether anything was taken"), `conf` likely; `anything_taken` opens after `what_seen`, as now. `what_seen` reveals `from_below`, which the beat's own disruption condition needs, with undead.
- **`hollin_graves`, `bells` (Jory Brask):** `who_rings` stays a lie, with `gives_pressing` (PR 3), and its `truth` rewritten in his own words, since it is now said ("He found a hand drawn in ash..." is a note about him). A second question, a lie with `gives_fact` `from_below`, so a clerk who has already heard the sexton gets the truth warmly.
- **`standing_stones`, `stones` (Hob Fenwick):** a question revealing `binding_stone`, the fact its disruption condition needs, so the condition can be met at dispatch; its cost is 2, so "(long)" is tested.
- **`drowned_bell`, `drowned_bell` (Tib Arkwright):** it has `pond_cold` already. A second question opening after the fact `from_below` (`after_facts`), learned at Hollin days before, with a `warm` line; and a third with `after_mode` `all` over the other two.
- **`mill_lights`, `lights` (Wat Hesketh):** a question whose answer has a variant on `hollin_graves_salted`.

The P2 and P3 tests keep their days: nothing above moves a beat or a band.

## 11. World state, saving and events

- **No new World state.** What an interview keeps is on its `Conversation`: the flags `slip_asked:<id>`, `slip_last:<id>`, `slip_pressed:<id>` and `slip_true:<id>`, saved and loaded as every conversation's flags are. Facts heard are `PlotWorld.known` entries, as in P3.
- **No save version change.** A save made before P4 has no such flags, and its plot clients' sheets open fresh.
- **No new event types** (PB87). A fact heard writes `plot_fact_learned` with `how` `heard`, as P3's facts do. `test_event_types` keeps its count.
- **Scramble (TST-5):** `test_plot_scramble.gd` adds a plot client mid-interview. Which questions are open rests on what was asked and what the clerk knows, both the clerk's own, so scrambling hidden state changes no sheet. A line's `lie` field is never in a view.
- **With no plots, nothing changes (TST-2):** `test_plots_absent.gd` adds an intake played through: no topics, no `approaches`, the same transcript.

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
| `interview.liar_charisma` | 12 | 12 | 3 |

The `interview` section is already in the `tuning` of the `conversation` module; the `plots` module takes it too, and `clerk` (the read scores and the ranks for the marks) in pull request 3. No key is retired: `interview.patience_min` and `patience_max` stay for the onboarding week and the switch off.

## 14. Screens

In the paperwork style (UI direction, 3 December).

- **The question sheet at the intake:** for a plot client, the dial in its head, the slip's open questions printed under "About the job", "(long)" after a long one, and the press first when it is offered; the intake's own lines in the clerk's hand at the foot. For anyone else, as today.
- **The transcript:** the narration as the narrator's lines are shown; a lie the clerk can read in italics or with its aside, as in a chat.
- **The case notes:** a fact heard reads "Anne Fairlie, at the desk".
- Nothing marks a plot client, a question still to open, or a lie the clerk can't read.

## 15. Decisions this brief takes

Numbered on from the P3 brief.

69. **PB69. A plot client's questions are topics of the intake's hub, asked in an approach; the hub has topics only while a client offers some** (`"topics": "offered"`). The dial is how the game already asks in a mood (INT-4), and an ordinary client's talk stays as it is.
70. **PB70. The clerk's side of a slip question is one line of narration made from its `topic`, worded by the approach; the sheet shows its `prompt`.** The Drive's topics speak of the client in the third person and can't be said to them.
71. **PB71. What was asked, pressed and given away are the conversation's flags** (`slip_asked:`, `slip_last:`, `slip_pressed:`, `slip_true:`). Quest gains no saved variable (PB49), and a client who waits overnight remembers.
72. **PB72. A question's cost is moved by the approach as a chat's is, never below 1 unless it is free; only patience moves.** A client has no bond with the clerk for liking and trust to move.
73. **PB73. Someone seen only once has the default temperament** for the approach's rules.
74. **PB74. A mood line replaces `answer`, never adds to it; businesslike is the plain answer.**
75. **PB75. An answer teaches its fact as `heard`, from the client, at the question's `conf`; a one-off client's source is `quest:<id>`.** Two strangers are two sources.
76. **PB76. A client's lie is written, not weighed.** The writer decided this client lies. Honesty weighs an adventurer's trust and loyalty, which a client doesn't have with the clerk, and `honesty.enabled` doesn't change a written lie.
77. **PB77. The truth comes to pressing when `gives_pressing` is set, and in any approach once the clerk knows `gives_fact`; `truth_fact` is what the truth teaches.** INT-5, read field by field.
78. **PB78. Pressing is also a follow-up, "Is that the whole of it?", offered once after any slip question not asked pressingly, unless its truth is out, until the next question.** It is offered after true answers too, so it never gives a lie away, and it costs patience, so doubting a client has a price. It is the drafts' "Press him." and the dialog direction's follow-ups (3.3).
79. **PB79. The clerk reads every client's lie against `interview.liar_charisma` (12).** Clients have no attributes, and a number on each client would be a field no writer could see the use of.
80. **PB80. A client's lie is marked as a chat's, with the shared shifty aside,** and is not kept as a belief or put to them later.
81. **PB81. `truth` is a line,** as every answer is (VAR-1). A string is already a line, so no file changes.
82. **PB82. A lie that gives way when pressed never says its `pressing` line;** the checks warn of one, and the converter writes it empty.
83. **PB83. Every ordinary quest names its patience, read behind `interview.named_patience`; a file without one is ordinary.** On in the game and off in the tests' tuning, as the quest resolution stages were, so neither golden master moves. The draw is still made.
84. **PB84. The onboarding week keeps its curated patience,** the most there is, and its files gain no field.
85. **PB85. The 48 words are set by need, from the client's own words** (Appendix A): desperate when lives are at stake now, urgent when harm is spreading or a living has stopped, brisk for errands, officials and those after money, ordinary otherwise.
86. **PB86. A question costing 2 or more is marked "(long)" on the sheet.** Patience shows only as a mood; a number would show it.
87. **PB87. P4 writes no new events.** A fact heard writes `plot_fact_learned`; a lie or a truth is in the transcript only.
88. **PB88. A quest's questions come through one function, `PlotInterview.questions`,** which P5 extends with a ripple's question on an ordinary client's sheet (RIP-5).

## 16. Questions for David

Each has a default, taken above, so the build need not wait.

1. **Pressing as a follow-up (PB78).** The default offers "Is that the whole of it?" after every answer not given pressingly, so the player can press after hearing a lie, as the drafts' "Press him." reads. The alternative is the dial alone: press from the start, or never. Is the follow-up right?
2. **How readable clients are (PB79).** At 12, every client's lie shows from the clerk's first promotion. At 14 they would show from the second; at 18, only to a Director.
3. **The 48 patience words** (Appendix A).
4. **The new lines** (section 9): three narrations, two press lines and three holds.
5. **Should pressing a client cost more than patience?** Pressing an adventurer lowers their liking, and they remember it. The default here moves only patience (PB72). A pressed townsperson could instead remember it and think a little less of the guild (`Repute`), which would make pressing someone in town a choice with a cost beyond the moment.

## 17. Pull requests

Three, into `claude/pensive-gauss-91me3q`, each leaving the game playable, every test passing headless, and both golden masters unchanged.

1. **Every client names their patience.** The field and its check, the template, the 48 words, `interview.named_patience`, `DeskVisits.receive_slips`; the tests of 6.4. README: a status row ("Patience by need", INT-8), PB83 to PB85, the tuning table. May be built beside pull request 2.
2. **The slip's questions at the desk.** `PlotInterview` (open questions, choices, asking, facts heard); `Interview` as a context with topics; `Conversation`'s offered topics; `Simulation.ask` at the intake; `CaseNotes.HEARD`; the sheet's "(long)"; the `slip` lines; S33 to S35 and `WAITS`; the templates; the fixture; the random player asking; the tests of 7.8. README: a status row ("Plot stage P4, part 1"), PB69 to PB75 and PB86 to PB88.
3. **Lies and pressing.** Lies, the truth, the press and its lines, `Honesty.mark_at`, `interview.liar_charisma`; `truth` a line, S36, S37 and the warning; the converter and the Drive written again; the random player pressing; the tests of 8.5; the full run with `--all --slow`. README: a status row ("Plot stage P4: done"), PB76 to PB82, the tuning table.

## 18. Not in this brief

Ripples and their interview question (P5). Visits and chases (P6). Recon (P9), for what no client could tell. A client's lie kept in their memory and put to them later, or their view moved by being pressed (question 5). Spoken clerk lines for each question in place of the narration, which is writing for David to ask for if he wants it. Typed questions (conversation stage 7).

## 19. Done when

- Every test passes headless, read from the totals, and both golden fixtures are unchanged.
- With no files in `data/plots/` and `interview.named_patience` off, the game plays exactly as today.
- With the fixture: the Hollin sexton's sheet shows his open questions under "About the job"; asking what he saw writes "The graves were opened from below, not dug from above." in the case notes, as heard from Osric Pye at the desk, and opens the next question. Jory Brask lies about the bells, and the lie shows as an aside once the clerk is promoted; pressed, he tells the truth, and the hand drawn in ash goes in the notes. Asked the long question, the standing stones' shepherd tells of the binding stone, and a party sent after that, covering undead, comes back disrupted, not hollow.
- In the game, with the Drive: Anne Fairlie, desperate, has the patience for all six of her questions, her list opening once she is asked whether anyone else is missing, and the Brindle road job can be sent knowing what undoes it. Aurelian Gold, brisk, has patience for a few of his six, says it has never happened before until he is pressed and tells of the shepherd from Gallows Hill, and the clerk must choose whether to ask what Sloe told him, which undoes the job, or where Sloe lodges.
- Every ordinary client's patience reads as their need: the client from the Pale Mother's Choir has time for every question, the valet at the masquerade for few.

## Appendix A. Patience for the 48 ordinary quests (PB85)

Drafts, for David. The five the Drive withdraws while it runs (RUN-13) are marked with an asterisk.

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
