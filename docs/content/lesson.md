# A lesson of the tutorial week

One thing the outgoing clerk teaches in her last week: when she says it, what she points at, what the clerk has to do for it to count, and the page it leaves in her crib book. The week's whole script is these records; no code names a lesson.

**Where it goes:** `data/onboarding/lessons/<id>.json`, one lesson per file, named by its id. By habit an id starts with its day: `d3_refuse`.

**How a lesson runs.** A lesson waits until its day has come, every lesson in its `after` is settled, and its `trigger` holds. Then it is offered: its `say` line is spoken and stays up, its `task` and `how` go on her note, and the first of its `points_at` that can be found on screen is marked. Only one lesson is offered at a time, the lowest `order` first. When its `done_when` holds it is done and its crib page is written. If the clerk does the thing before being asked, the lesson is done early and its `early` line is said instead. Nothing is ever locked.

**Steps.** A lesson that takes more than one click is written as `steps`. Each step has its own `task`, `how`, `points_at` and `done_when`. The note and the marks follow the step now asked for; a step whose `done_when` already holds is passed over. The last step stays up until the lesson's own `done_when` holds.

**When the player stops.** The screen keeps a clock. Twenty seconds on a step with nothing done, and she says the step's `how` aloud; again every thirty seconds after. In mode `full` a lesson is never dropped. In mode `essentials` an offered lesson that sits for `nudge_after` candles says its `nudge`, and after `drop_after` more it is skipped and its page written all the same.

**Each morning.** Her scenes are beats on her own record (`data/staff/wenna_coll.json`), each with an `onboarding_day` and an optional `when` condition. The screen opens the talk with her by itself when one is waiting.

## Blank record

```json
{
  "id": "",
  "day": 1,
  "order": 1,
  "after": [],
  "thread": "",
  "essential": false,
  "guide": "outgoing_clerk",
  "trigger": {"kind": "day_start"},
  "done_when": {"kind": "action", "arg": ""},
  "points_at": [],
  "task": "",
  "how": "",
  "steps": [
    {"task": "", "how": "", "points_at": [], "done_when": {"kind": "action", "arg": ""}, "say": ""}
  ],
  "about": "",
  "quest": "",
  "in_talk": false,
  "say": {"default": ""},
  "nudge": {"default": ""},
  "early": {"default": ""},
  "done": {"default": ""},
  "nudge_after": 2,
  "drop_after": 3,
  "requires_system": "",
  "crib_page": {"title": "", "text": "", "steps": []},
  "draft": true
}
```

## Fields

| Field | What it is |
| --- | --- |
| `id` | The lesson's name, and the file's. |
| `day` | The day of the week (1 to 7) it belongs to. It is never offered before that day. |
| `order` | Its place in the day: of the lessons that could be offered, the lowest goes first. |
| `after` | Lessons that must be done or skipped first. |
| `thread` | `"talk"`, `"gossip"` or `""`: the thread of the week it belongs to. For the writer; the game does not read it. |
| `essential` | `true` keeps the lesson in mode `essentials` ("I have worked a desk"). In mode `none` every lesson is skipped. |
| `guide` | Who says it, as a post, never a person: `outgoing_clerk`, or a room keeper's post (`yard_master`, `examiner`, `warden`, `infirmary_keeper`). A keeper says it in their room. |
| `trigger` | A condition (below): the lesson is offered once it holds. |
| `done_when` | A condition: the lesson is done once it holds. |
| `points_at` | Target keys from `data/onboarding/targets.json`, in order of choice: the screen marks only the first one it can find in the view on show, so put the innermost thing first and the way in last (`["tag:see_client", "posting_form", "client:ob_t02"]`). A key ending in `:*` there takes a role or a quest id here: `person:veteran_at_home`, `slip:ob_t02`. A thing in another view is marked by an arrow toward it. See "Target keys" below. |
| `task` | What to do, in a few plain words, for her note. A lesson with no `task` and no `steps` is only something she says: the note asks for nothing. |
| `how` | How to do it, with the controls written out. It must name a click or a key. `{name}`, `{quest}` and `{suits}` are filled as in the lines. |
| `steps` | The lesson in order, one click or one paper at a time: each `{"task", "how", "points_at", "done_when", "say"}`. `say` is optional, said when the step begins. |
| `about` | A role (below). `{name}` in the lines is that person's short name. |
| `quest` | A curated quest's id. `{quest}` in the lines is its title, and `{suits}` someone at home whose rank on file suits it. |
| `in_talk` | `true` lets the line show as narration while the clerk is talking to someone else. Otherwise it waits for the talk to end. |
| `say`, `nudge`, `early`, `done` | The lines, each by the clerk's background. Only `default` is read today. An empty line is not said. |
| `nudge_after`, `drop_after` | Candles before the nudge, and after it before the lesson is dropped. Left out, 2 and 3. |
| `requires_system` | A system not built yet (`"threats"`). A lesson that names one is not loaded. |
| `crib_page` | `{"title", "text", "steps"}`: the page written in the crib book when the lesson is done or skipped. New lines in `text` are new paragraphs. `steps` is the how-to printed under it, a line each. Leave the page out for none. |
| `draft` | `true` until David has read the lines. |

## Target keys

Besides the plain things (`guide`, `the_board`, `drawer`, `person:<role>`, `client:<quest>`, `slip:<quest>` and the rest of `targets.json`), these keys work out the next thing to click from what is on screen:

| Key | What it marks |
| --- | --- |
| `tag:<option>` | A tag in the list that opens when something is clicked: `talk`, `file`, `send_to`, `hear`, `answer`, `debrief`, `see_client`, `see_applicant`, `trade`, `pick_up`, `dispatch_slip`, `take_down`, `bed_assess`, `bed_treat`, `guide_talk`, `crib_book`. Tried first while a list is open. |
| `question_sheet` | The first line on the question sheet that can still be asked. |
| `sheet:<role>` | The same, but only while that person is the one at the counter. |
| `ask:<choice>` | One line on the sheet, by its choice id. A line on a page not shown is reached by ringing the page corner that turns toward it. `node:Choice_<id>` does the same. |
| `holder:<party role>` | Someone in town who has the story of that party wrong, as `chat:` marks them: first one the clerk already heard it from, then whoever would tell it soonest when asked what the talk is. |
| `holder_ask:<party role>` | What the talk is, asked of that same person: the line is rung only while they are at the counter. With someone else at the counter, That's all, thanks is rung instead, so the talk ends and the clerk can go to them. |
| `crate` | The crate on the desk top, with the way there, until it is carried. |
| `store_plate` | A brass plate under a shelf in the store the clerk is in (the Armoury, if in neither). |
| `loose_thing` | A thing lying on the counter or the desk top, not in hand, the ones not yet appraised first. |
| `appraise_circle` | With a thing in hand, the circle in the Magic Room, with the way there from anywhere; a thing lying in the circle unappraised, to open its order. |
| `store_place` | With a thing in hand, an empty place in a store: the Cellar for loot, the Armoury for the rest, with the way there. |
| `file:<role>` | That person's folder on the shelf under the desk, with the arrows that lead there from anywhere. |
| `chat:<role>` | That person, to talk to, but never while they wait on an answer: then the Answer tag is marked instead, where a list is open. |
| `posting_form`, `sign_up_form`, `dispatch_form` | The next blank on that paper: the line to ask, the number to ring, the stamp on the rack, the box it goes in, the seal. |
| `debrief_sheet` | The next line of a debrief. |
| `press:<stamp>[:<Box>]` | A stamp (`seal`, `rank`, or a rank letter) on the rack until it is in hand, then the box; nothing while the box cannot be pressed. A named box on a page not shown is reached first by the page corner that turns toward it. |
| `node:<Name>` | Any control on screen by its node name (`*` matches anything), unless it is greyed or already ticked: `node:CloseDebrief`, `node:Room_yard`, `node:Roster_*`. One on an open paper's page not shown is reached by the page corner. |
| `put_down` | The Esc arrow, while a paper, a book or a text field is open. |
| `bare_cork` | An empty place on the board to pin a slip. |
| `anyone` | Someone in the hall, for choice one who is not waiting on an answer. |

## Between lessons

When no lesson is on offer the note reads the `standing` list in `data/onboarding/start.json`, top to bottom, and shows the first record whose `when` holds. A record has an `id`, a `when` (any condition below), a `task`, a `how`, and `points_at` (the same keys as a lesson, plus three placeholders: `@client@` for the first client waiting, `@slip@` for the first posted job enough people are free for, `@idle@` for the first person free to train). The order is: a party home to debrief, or a debrief begun and not yet put away (`debrief_open`); spending the rest of the candles, on a job people are free for (`staffable`) and then, once training has been taught, on training (`trainable`); a client; an applicant; the end of the day. A job is offered only while `keep_home` people (start.json) stay free for the lessons still to come. A record whose marks end in a stamp is passed over once the candles are burnt down. The last record should always hold: it ends the day. Its optional `later` line is added while a lesson of today's is still waiting on the candles.

## The day in segments

While `calendar.segments` is on (dispatch puzzle K7) the day is three candles, and only sending a party out burns one. `data/onboarding/segments.json` is laid over the week for that day: each field it gives under `start`, under `quests` (a curated quest's `onboarding` block) or under `lessons` takes the place of the same field as written, and nothing else changes. `Onboarding.validate` checks the week as laid over as it checks the week as written. A line that speaks of candles costing something belongs in the overlay, not in the lesson. With the switch on, `slots_spent` counts the stamps pressed today, and a step that ends in a stamp finds the pad dry only if it sends a party out.

## Conditions

A condition is `{"kind": "...", "arg": ...}`. `Lessons.CONDITIONS` in `sim/lessons.gd` lists every kind with what it means; the commonest:

| Kind | Holds when |
| --- | --- |
| `day_start`, `always` | From the first candle of the lesson's day; always. |
| `action` | The clerk took the action `arg` (a name from `Simulation.ACTIONS`) today. `"ever": true` counts any day; `"who"` or `"quest"` narrows it to a role or a quest. |
| `seen` | The clerk looked at `arg` on screen: `desk_top`, `tracking_book`, `cash_box`, `own_room`, `hallway`, `slate`, `recall`; or did a thing only the screen knows: `crate` (took the crate), `label` (wrote on a store's plate), `rearranged` (moved a thing between places in a store). |
| `talked`, `asked_twice`, `asked_about_job` | The clerk talked to the person in the role `arg`; asked them two things today; asked them about work. |
| `client_waiting`, `client_detail`, `posted`, `on_board` | About the quest `arg`: its client is at the counter; the clerk drew out its hidden detail; it is posted; its slip is on the board. |
| `party_returned`, `party_debriefed`, `overdue` | About the party in the role `arg` (`party_a`, `party_b`). |
| `request_open`, `request_answered`, `refused_request` | Someone is waiting with a request; the clerk answered the request of the role `arg`; the clerk turned one down. |
| `rumour_about`, `rumour_wrong` | Someone holds a rumour about the party in the role `arg`; someone in town has it wrong in a way the file shows. |
| `exam_run` | The clerk's own last move finished an exam of the person in the role `arg`. An exam played out at night does not count. |
| `staffable`, `trainable` | A posted job has enough people free to send; someone free could be sent to train. |
| `things_loose` | At least `arg` of the guild's things lie on the desk or the counter. |
| `tried_patch` | The clerk asked someone to patch things up today, whether it took or not. |
| `talk_to_hear` | Someone at a table is talking today and the clerk has not yet listened in. |
| `no_work_left`, `last_candle`, `slots_spent`, `day_ended` | The state of the day's candles. |
| `all_of`, `any_of`, `not` | `arg` is a list of conditions, or one condition. |

## How Wenna speaks

Wenna is a person leaving her post, but every line she says teaches. Write her as a plain teacher: second person, present tense, short sentences, no more than three in a line. A `say` line names the thing, says what it is for in the guild's work, and gives the one action. `nudge`, `early` and `done` say what is still needed, or what just happened and why it mattered. `task` and `how` are exact clicks and keys. A crib page states the rule and what follows from it. No riddles, no anecdotes that hide the rule, no dashes. The room keepers' lessons follow the same rules in their own names.

| Before | After |
| --- | --- |
| Every stamp burns a candle. Talking doesn't. | Each press of the guild seal burns one candle, and you have eight a day. Talking costs nothing. |
| Mine are late. Nobody is dead until you mark them so. I marked one, once, a day early. He walked in at supper. Look in the book. | My second party is late. Late does not mean dead: nobody counts as dead until you stamp them so. Check the tracking book. |
| The box is the desk's budget. Fees in, costs out. The pouch is yours. Never lend one to the other. | The cash box is the desk's budget. Fees come in and costs go out. The coin pouch is your own money. Keep the two separate. |

## Roles

A lesson never names a person. It names a role, and a rule picks who that is in this campaign (`Lessons.ROLES`): `veteran_at_home`, `day1_applicant`, `eager_asker`, `overstater`, `hurt_of_party_b`, `quarrel_a`, `quarrel_b`, `rested_at_home`, `ambitious_at_home`, `tired_at_home`, and the parties `party_a` and `party_b`.

## How to add one

1. Copy the blank into `data/onboarding/lessons/<id>.json` and fill it in.
2. If it points at something new, add the key to `data/onboarding/targets.json` and a row for it in `ui/onboarding/guide_targets.gd`, which says how the thing is found on screen.
3. Start the game, or run `tests/test_lessons.gd` and `tests/test_onboarding_week.gd`. The validator says in plain words what is wrong: an unknown condition, role, target, post, lesson in `after`, or a line with a dash in it.
4. Play the day with `--tutorial` and listen to it.
