# A creature

An entry in the bestiary (dispatch puzzle, stages K5 and K5a; `docs/design/bestiary-requirements.md`): what a creature looks like, as a client would tell it, where it lives, and what it asks of a party. It is always right: it can be incomplete, but nothing printed in it is wrong, and a job's own lines for its creature come from here, with the facts on (`interview.facts`). With the books learning (`books.learning`), a new copy prints only what the entry's rarity gives (`books.known_at_start`), and the clerk learns the rest from debriefs, clients, parts and the Collegium.

**Where it goes:** `data/bestiary/<id>.json`, one creature per file, with its signs' words in `data/bestiary/signs.json`. A quest names its creature in its `facts` (see [quest.md](quest.md)).

## Blank record

```json
{
  "id": "",
  "name": "",
  "kind": "beast",
  "rarity": "common",
  "folk_names": [],
  "signs": [],
  "lives_in": [],
  "calls_for": {
    "by_force": [{"tag": "beasts", "level": 1, "count": "best", "stake": "blood"}]
  },
  "group": {"usual": "one"},
  "look_alikes": [],
  "parts": [],
  "lore": "",
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `name` | yes | As the book heads it: "Barrow wight", "Marsh rat". The book runs in order of names |
| `kind` | yes | What sort of thing it is, printed on the page: one of the bestiary's `kinds` in `data/reports/books.json` (`beast`, `water`, `flyer`, `folk`, `giant`, `monster`, `fey`, `undead`, `construct`, `dragon`) |
| `rarity` | yes | `common` (printed in full), `uncommon` (name, kind, where it lives, the first three signs and which tags it calls for, levels as "?") or `rare` (name and hearsay only), as `books.known_at_start` has them |
| `folk_names` | yes | What clients call it locally: "hooter", "cat-rat". Listed in the name index once known |
| `signs` | yes | Sign ids, each in `signs.json` with its words: something a client could have seen or heard, with a size against something they would know ("rats the size of a cat"). The first three are the ones an uncommon entry prints. A sign two creatures share makes them look-alikes, and a client who gives only shared signs is asked what it looks like |
| `lives_in` | yes | Kinds of place from the map: its terrains (`forest`, `hills`, `marsh` and the rest) and kinds of place (`town`, `tomb`, `cave` and the rest), or `anywhere` |
| `calls_for` | yes | `{"by_force": [line, ...], "by_bargain": [line, ...]}`, the second only for a creature that can be bargained with. A line is `{"tag", "level", "count", "stake"}`: a tag from `data/classes.json`, a level from 0 to `skills.max_level` (6), `count` `best` (the best single member) or `whole` (the whole party, `books.whole_rule`), and a stake (`time`, `reward`, `blood`, `job`). The client's want picks the way |
| `group` | yes | `{"usual": count}`, how many there usually are: `one`, `pair`, `few`, `pack` or `many`. A pack adds `books.pack_adds` to each line and many `books.many_adds`, less what the usual group already adds, so a swarm creature (`many`) adds nothing. A count may be given its own figure: `{"usual": "one", "pair": 1}` |
| `look_alikes` | yes | The ids of entries it is not to be confused with. Never the deciding sign |
| `parts` | yes | What it yields: `[{"id", "name"?, "aspect", "form": "raw"}]`, an item id from `data/items.json` where it is one (then the name is the item's), an aspect from `data/aspects.json` |
| `lore` | yes | A short paragraph in the house voice |
| `hearsay` | no | One line of old hearsay, printed for a rare entry |
| `known_at_start` | no | The keys a new copy prints, in place of what its rarity gives: `all`, `name`, `kind`, `hearsay`, `folk_names`, `signs` or `signs:3`, `lives_in`, `tags`, `calls_for`, `group`, `look_alikes`, `parts`, `lore` |
| `draft` | no | `true` while the entry awaits approval |

## What checks it

- `Books.validate` (`sim/books.gd`), for example: `Bestiary entry basilisk calls for an unknown tag: ...`, `Bestiary entry boar has beasts at level 9, outside 0 to 6.` and `Bestiary entry owlbear names a look-alike, moor_kat, that is not another entry in its book.`
- `GameData.validate`: the file is named by its id.
- `Books.sign_pairs` lists every two entries that share three signs or more, for a writer to see which need a deciding sign.
