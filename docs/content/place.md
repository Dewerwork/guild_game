# A place

A town, a district, a building or a stretch of country. Places are never drawn; quests and townsfolk name them. Exactly one place is `home`: the town the guild stands in. Thornwick's twelve places each lie `in` it.

**Where it goes:** `data/places/<id>.json`, one place per file.

## Blank record

```json
{
  "id": "",
  "name": "",
  "kind": "district",
  "in": "",
  "home": false,
  "meets": 3,
  "offers": [],
  "about": ""
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `name` | yes | As people say it |
| `kind` | yes | `town`, `district`, `building` or `wild` |
| `in` | yes | The id of the place it lies in, or `""` |
| `home` | yes | `true` for the one town the guild stands in |
| `meets` | yes | How many people can fall into talk there at once: its table size, from 2 to 6. An inn 4, a temple 2, a home 3 |
| `offers` | no | What can be done there with free time: activity ids from `data/town/activities.json` (see [activity.md](activity.md)). It must list exactly the activities whose `at` names it or its kind |
| `about` | yes | A sentence for other writers |

## What checks it

- `Places.validate` (`sim/places.gd`), for example: `Place docks is in thornwik, which is not a place.`
- `Activities.validate` checks `offers` against the activities' `at`.
