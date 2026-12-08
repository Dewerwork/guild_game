# A monster remedy

A healing item a tradesperson makes from a part of a monster (quest resolution, stage Q6b). It is offered only once the guild holds the part, and the armoury lends it like any healing item. A party reaches for it only when nothing ordinary would help.

**Where it goes:** `data/remedies/<id>.json`, one remedy per file. The game makes each an item of the healing kind. Remedies count only with `resolution.medicine`.

## Blank record

```json
{
  "id": "",
  "draft": true,
  "name": "",
  "picture": ["jar", "STONE_2", "GREEN_2"],
  "category": "healing",
  "part": "",
  "maker": "",
  "cost": 50,
  "effect": "heal_badly",
  "with_medicine": "heal_badly",
  "side_effect": {"condition": "", "percent": 0},
  "description": "",
  "used_line": ""
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json`. Not an id already in `data/items.json` |
| `draft` | no | `true` while it awaits approval |
| `name` | yes | As the bill and the armoury show it: "Troll-blood salve" |
| `picture` | yes | How the item is drawn: a shape and two colours, as in `data/items.json` |
| `category` | yes | An item category from `data/items.json`; `"healing"` |
| `part` | yes | The loot item it is made from: a party must bring one home first |
| `maker` | yes | The trader id who makes it, from `data/traders.json` |
| `cost` | yes | Its price in copper, above 0 |
| `effect` | yes | What it does: one of `dress`, `heal_hurt`, `ease_badly`, `heal_badly`, `save_life`, `rest`, `rest_two`, `purge_half`, `purge`, `regrow` (`Medicine.EFFECTS`) |
| `with_medicine` | yes | What it does when someone with Medicine applies it; often the same |
| `restores` | with `regrow` | The loss conditions it grows back, such as `["lost_fingers"]` |
| `side_effect` | no | What it can leave behind: `{"condition": id, "percent"}` for a condition, or `{"mark": id, "percent"}` for a lasting one, the percent from 0 to 100 |
| `description` | yes | A sentence or two for the bill and the armoury |
| `used_line` | yes | What the party says of using it at the debrief: `{on}` is who it was used on (said as "me" or "my" by the teller), `{where}` where on the trip ("at the job"), `{last}` "the last" or "a" |

## What checks it

- `Remedies.validate` (`sim/remedies.gd`), for example: `Remedy troll_blood_salve is made from troll_blood, which is not a loot item.` and `Remedy wyvern_gall_tonic's side effect gives shakn, which is not a condition.`
- `Medicine.validate` (`sim/medicine.gd`): the effect is one Medicine knows, and the `used_line` names only `{on}`, `{where}` and `{last}`.
