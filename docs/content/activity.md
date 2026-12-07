# An activity

Something an adventurer does with free time in town: by day, if they went out, or of an evening (town design 3.2, town-build-brief 9.3). Downtime (`sim/downtime.gd`) draws one for each person who goes out, weighed by who they are and how they are, then a place that offers it. Every time, it has small effects as state. Now and then an outcome comes of it: an event the person remembers and may tell.

An activity's own numbers live in its record. Only the terms every activity shares are tuning (`town.*` in `data/tuning.json`).

**Where it goes:** `data/town/activities.json`, in its `activities` list. A place offers it by naming its id in the place's `offers` (see [place.md](place.md)).

## Blank record

```json
{
  "id": "",
  "name": "",
  "about": "",
  "at": [],
  "when": ["evening"],
  "chosen": true,
  "needs": {},
  "weights": {"base": 10},
  "effects": {},
  "outcomes": [],
  "advice": {"for": true, "against": false, "hard": false}
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | Its id, used in places' `offers` and in sheets' `downtime` |
| `name` | yes | As a line says it: "hunting or fishing", "helping a tradesperson" |
| `about` | no | A note for other writers |
| `stay_in` | no | `true` for the one activity that is staying in for the evening. It is never drawn; anyone who does not go out does it |
| `at` | yes | Place ids or kinds of place that offer it. Each place named must list it in `offers`, and no other may |
| `when` | yes | `day`, `evening` or both |
| `chosen` | yes | `false` for something that is only ever an outcome (brawling), or for staying in |
| `needs` | yes | What it needs, from this list only: `coin` (at least this many copper, and at least what it spends), `kin_in_town` (kin or a spouse in town), `sweetheart` (a sweetheart in town, or a romance partner on the roster going out the same evening), `loss` (a memory, from the last `town.mourning_days`, of the death of someone they liked), `well` (not hurt, and not worn out) |
| `with` | no | Whom it is done with, besides others there doing the same: `kin`, `sweetheart` or `worker` (someone who works where it is done). Company and outcomes reach them |
| `weights` | yes | How much they lean toward it: `base`, plus `traits` (a lean of +15 on a trait adds `(trait - 50) * 15 / 50`), `classes` (a class's name, or `martial` or `caster`), and a number for each state that holds: `low_morale`, `thin_purse`, `full_purse`, `loss`, `flawed_kit`, `debt`. Every weight is at least 1. A taste and a friend's choice add to it (`town.taste_lean`, `town.friend_pull`) |
| `effects` | yes | What it does every time: `coin` (spent or earned), `morale`, `loss_morale` (in place of `morale` with a loss), `fatigue` (a number, `"work"` or `"rest"`), `company` (`true`: a little liking toward whoever they spent it with), `train` (`"yard"` or `"magic"`: a day there by day, a third of one of an evening, toward the room they train in), `rest` (a third of a day's healing), `tend_kit` (their kit counts as tended for `town.tended_days`) |
| `outcomes` | yes | `[{"id", "event", "chance"}]`: each rolls `town.outcome_percent` times its `chance` in 100. `event` is one of `town_brawl`, `dice_turn`, `family_visit`, `good_catch`, `heard_in_town`, `new_taste`, `helped_out`. A brawl may name a `condition` from `data/conditions.json` for an adventurer who is hit |
| `advice` | no | `{"for", "against", "hard"}`: whether the clerk may advise it, or against it, and whether it is hard. Leave it out where the clerk would be meddling. Read from pull request 7 |

## What checks it

- `Activities.validate` (`sim/activities.gd`), called from `GameData.validate()`, for example: `Activity drinking spends 2 copper but needs only 1.`, `Place homes offers courting, but the activity's "at" does not.`
- A sheet's `downtime` is checked against the activities too: `Adventurer hal_dray likes fishing, which is no activity.`
