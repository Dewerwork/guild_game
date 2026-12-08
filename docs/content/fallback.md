# A fallback of the tutorial week

Something to do when the clerk has candles left and nothing to spend them on. Through the tutorial week the candle guard looks at the desk before each candle: if no stamped work is on offer it brings in a fallback, so no candle of days 2 to 7 has to be wasted. A fallback is one small thing that ends in a stamp: a walk-in client, an applicant, a tradesperson, or someone in the hall with a request.

**Where it goes:** `data/onboarding/fallbacks/<id>.json`, one per file, named by its id.

## Blank records

A walk-in with a job:

```json
{"id": "", "kind": "counter", "brings": "client", "quest": ""}
```

An applicant or a tradesperson:

```json
{"id": "", "kind": "counter", "brings": "applicant", "from": "next_cast"}
{"id": "", "kind": "counter", "brings": "trader"}
```

Someone in the hall with a request:

```json
{"id": "", "kind": "hall", "brings": "request", "request": "train", "who": "rested_at_home"}
{"id": "", "kind": "hall", "brings": "request", "request": "work", "exam": "next_for_rank", "who": "ambitious_at_home"}
{"id": "", "kind": "hall", "brings": "request", "request": "unwell", "who": "tired_at_home", "condition": ""}
```

## Fields

| Field | What it is |
| --- | --- |
| `id` | The fallback's name, and the file's. |
| `kind` | `counter` for someone who walks in, `hall` for someone already in town. The guard leans to the hall kinds late in the week (tuning `onboarding.hall_lean_percent`, from `hall_lean_from_day`). |
| `brings` | `client`, `applicant`, `trader` or `request`. |
| `quest` | For a client: the quest they bring, a record in `data/onboarding/quests/` with `"onboarding": {"fallback": true}`. Each is used once. |
| `from` | For an applicant: `next_cast`, the next written adventurer due to arrive after the week, brought forward. |
| `request` | For a request: `train` (asks for a day in the yard, settled by sending them), `work` with `exam` (asks to sit their next rank exam), or `unwell` (asks to be seen, settled by an assessment). |
| `who` | For a request: the role that picks who asks (`Lessons.ROLES`), never a person. |
| `condition` | For `unwell`: the condition from `data/conditions.json` they turn out to have. |

## How to add one

1. For a walk-in job, write the quest first: copy [quest.md](quest.md)'s blank into `data/onboarding/quests/<id>.json`, keep it a short town job that is home the next morning, and give it `"onboarding": {"fallback": true}`. Name its client after a townsperson in `data/townsfolk/` where one fits.
2. Copy the blank for its kind into `data/onboarding/fallbacks/<id>.json`.
3. Start the game, or run `tests/test_onboarding_guard.gd`. The validator says what is wrong: an unknown kind, quest, role, request or condition.

The guard needs at least six walk-in jobs, an applicant, a trader and the three hall kinds to cover a week in which the clerk does everything fast.
