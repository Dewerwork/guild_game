# A lesson of the tutorial week

One thing the outgoing clerk teaches in her last week: when she says it, what she points at, what the clerk has to do for it to count, and the page it leaves in her crib book. The week's whole script is these records; no code names a lesson.

**Where it goes:** `data/onboarding/lessons/<id>.json`, one lesson per file, named by its id. By habit an id starts with its day: `d3_refuse`.

**How a lesson runs.** A lesson waits until its day has come, every lesson in its `after` is settled, and its `trigger` holds. Then it is offered: its `say` line is spoken and its `points_at` are marked on screen. Only one lesson is offered at a time, the lowest `order` first. When its `done_when` holds it is done and its crib page is written. If the clerk does the thing before being asked, the lesson is done early and its `early` line is said instead. An offered lesson that sits for `nudge_after` candles says its `nudge`; after `drop_after` more it is dropped, skipped, and its page is written all the same. Nothing is ever locked.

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
  "crib_page": {"title": "", "text": ""},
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
| `points_at` | Target keys to mark on screen, from `data/onboarding/targets.json`. A key ending in `:*` there takes a role or a quest id here: `person:veteran_at_home`, `slip:ob_t02`. |
| `about` | A role (below). `{name}` in the lines is that person's short name. |
| `quest` | A curated quest's id. `{quest}` in the lines is its title, and `{suits}` someone at home whose rank on file suits it. |
| `in_talk` | `true` lets the line show as narration while the clerk is talking to someone else. Otherwise it waits for the talk to end. |
| `say`, `nudge`, `early`, `done` | The lines, each by the clerk's background. Only `default` is read today. An empty line is not said. |
| `nudge_after`, `drop_after` | Candles before the nudge, and after it before the lesson is dropped. Left out, 2 and 3. |
| `requires_system` | A system not built yet (`"threats"`). A lesson that names one is not loaded. |
| `crib_page` | `{"title", "text"}`: the page written in the crib book when the lesson is done or skipped. New lines in `text` are new paragraphs. Leave it out for no page. |
| `draft` | `true` until David has read the lines. |

## Conditions

A condition is `{"kind": "...", "arg": ...}`. `Lessons.CONDITIONS` in `sim/lessons.gd` lists every kind with what it means; the commonest:

| Kind | Holds when |
| --- | --- |
| `day_start`, `always` | From the first candle of the lesson's day; always. |
| `action` | The clerk took the action `arg` (a name from `Simulation.ACTIONS`) today. `"ever": true` counts any day; `"who"` or `"quest"` narrows it to a role or a quest. |
| `seen` | The clerk looked at `arg` on screen: `desk_top`, `tracking_book`, `cash_box`, `own_room`, `hallway`, `slate`, `recall`. |
| `talked`, `asked_twice`, `asked_about_job` | The clerk talked to the person in the role `arg`; asked them two things today; asked them about work. |
| `client_waiting`, `client_detail`, `posted`, `on_board` | About the quest `arg`: its client is at the counter; the clerk drew out its hidden detail; it is posted; its slip is on the board. |
| `party_returned`, `party_debriefed`, `overdue` | About the party in the role `arg` (`party_a`, `party_b`). |
| `request_open`, `request_answered`, `refused_request` | Someone is waiting with a request; the clerk answered the request of the role `arg`; the clerk turned one down. |
| `no_work_left`, `last_candle`, `slots_spent`, `day_ended` | The state of the day's candles. |
| `all_of`, `any_of`, `not` | `arg` is a list of conditions, or one condition. |

## Roles

A lesson never names a person. It names a role, and a rule picks who that is in this campaign (`Lessons.ROLES`): `veteran_at_home`, `day1_applicant`, `eager_asker`, `overstater`, `hurt_of_party_b`, `quarrel_a`, `quarrel_b`, `rested_at_home`, `ambitious_at_home`, `tired_at_home`, and the parties `party_a` and `party_b`.

## How to add one

1. Copy the blank into `data/onboarding/lessons/<id>.json` and fill it in.
2. If it points at something new, add the key to `data/onboarding/targets.json` and a row for it in `ui/onboarding/guide_targets.gd`, which says how the thing is found on screen.
3. Start the game, or run `tests/test_lessons.gd` and `tests/test_onboarding_week.gd`. The validator says in plain words what is wrong: an unknown condition, role, target, post, lesson in `after`, or a line with a dash in it.
4. Play the day with `--tutorial` and listen to it.
