# A place

A town, a district, a building or a stretch of country. Places are never drawn; quests and townsfolk name them. Exactly one place is `home`: the town the guild stands in.

**Where it goes:** `data/places/<id>.json`, one place per file.

## Blank record

```json
{
  "id": "",
  "name": "",
  "kind": "district",
  "in": "",
  "home": false,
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
| `about` | yes | A sentence for other writers |

## What checks it

- `Places.validate` (`sim/places.gd`), for example: `Place docks is in thornwik, which is not a place.`
