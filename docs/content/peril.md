# A peril

An entry in the book of perils (dispatch puzzle, stage K5a; `docs/design/perils-book-requirements.md`): what a place does to people, with no creature behind it. The book follows the bestiary's rules ([creature.md](creature.md)): always right, printed by rarity, filled in as the clerk learns.

**Where it goes:** `data/perils/<id>.json`, one peril per file, with its signs' words in `data/perils/signs.json`. A quest names its peril in its `facts` (see [quest.md](quest.md)).

## Blank record

```json
{
  "id": "",
  "name": "",
  "kind": "traps",
  "rarity": "common",
  "folk_names": [],
  "signs": [],
  "found_in": [],
  "calls_for": [{"tag": "traps", "level": 1, "count": "best", "stake": "blood"}],
  "runs": "spot",
  "look_alikes": [],
  "salvage": [],
  "lore": "",
  "draft": true
}
```

## Fields

As a creature's, with these changes:

| Field | Needed | What it is |
| --- | --- | --- |
| `kind` | yes | One of the book's `kinds` in `data/reports/books.json`: `traps` (works made to hurt), `ground` (ground and works, things that give way), `wards` (wards and curses), `strange` (strange places) |
| `found_in` | yes | In place of `lives_in`: the kinds of place it is found in, which feed the index of places |
| `calls_for` | yes | A plain list of lines: a peril cannot be bargained with |
| `runs` | yes | In place of `group`: `spot` (one spot), `through` (through the place, `books.through_adds` more) or `everywhere` (`books.everywhere_adds` more) |
| `salvage` | yes | In place of `parts`: what can be brought out |

Where a job's creature and peril both call for a tag, it is one line, the higher level and `books.peril_stack_adds` more (K-28).

## What checks it

- `Books.validate` (`sim/books.gd`), as for a creature.
- `GameData.validate`: the file is named by its id.
