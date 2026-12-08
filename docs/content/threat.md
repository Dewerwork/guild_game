# A threat (not loaded yet)

A string of quests that ends in a final quest. This page holds the shape agreed so far so that quests can be written with a threat in mind; the game does not read it, and a quest's `threat` must stay `""` until it does.

**Where it goes:** Nowhere yet. Threats will be one record per file in `data/threats/` when the campaign spine is built.

## Blank record

```json
{
  "id": "",
  "name": "",
  "about": "",
  "quests": [],
  "final_quest": ""
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `name` | yes | As people say it, such as "the Waking" |
| `about` | yes | A sentence for other writers |
| `quests` | yes | Quest ids, in order |
| `final_quest` | yes | The quest that ends it |

## What checks it

- Nothing yet.
