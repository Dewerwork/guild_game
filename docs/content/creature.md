# A creature

An entry in the bestiary (dispatch puzzle, stage K5): what a creature looks like, as a client would tell it, and what it asks of a party. The tracking book's Bestiary page prints every entry from the start, and it is always right: a job's own lines for its creature come from here, with the facts on (`interview.facts`).

**Where it goes:** `data/bestiary/<id>.json`, one creature per file. A quest names its creature in its `facts` (see [quest.md](quest.md)).

## Blank record

```json
{
  "id": "",
  "name": "",
  "signs": [],
  "tags": [{"tag": "beasts", "level": 1}],
  "pack_adds": 1,
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `name` | yes | As the book heads it: "Barrow wight", "Giant rat" |
| `signs` | yes | Short phrases, each something a client could have seen or heard, with a size against something they would know: "rats the size of a cat", "a paper nest the size of a barrel". A sign two creatures share makes them look-alikes, and a client who gives only shared signs is asked what it looks like |
| `tags` | yes | What it asks of a party: `[{"tag", "level"}]`, each a tag from `data/classes.json` at a level from 1 to `skills.max_level` (6). One of them on its own is the usual |
| `pack_adds` | yes | The levels each line rises for a pack or many of them, 0 for a creature that comes alone. Never above the top level |
| `draft` | no | `true` while the entry awaits approval |

## What checks it

- `FactsToTags.validate` (`sim/facts_to_tags.gd`), for example: `Bestiary entry basilisk names an unknown tag: dragons.` and `Bestiary entry boar has beasts at level 9, outside 1 to 6.`
- `GameData.validate`: the file is named by its id.
