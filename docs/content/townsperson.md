# A townsperson

Someone in town who is neither an adventurer nor staff: an innkeeper, a rival's sweetheart, someone's mother. Everyone is tied to at least one person the game knows (TWN-2). Nothing uses townsfolk yet; the Town system will.

**Where it goes:** `data/townsfolk/<id>.json`, one person per file.

## Blank record

```json
{
  "id": "",
  "name": "",
  "people": "Human",
  "age": 40,
  "work": "",
  "lives_at": "",
  "works_at": "",
  "ties": [
    {
      "to": "",
      "kind": "",
      "words": ""
    }
  ],
  "temperament": {
    "courage": 50,
    "honesty": 50,
    "ambition": 50,
    "discipline": 50,
    "empathy": 50,
    "sociability": 50
  },
  "about": "",
  "gender": "",
  "drawn_to": []
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json`. Not the id of an adventurer or member of staff |
| `name` | yes | Their name |
| `people` | yes | Human, Dwarf, Elf, and so on |
| `age` | yes | In years |
| `work` | yes | What they do, in a word or two |
| `lives_at` | yes | A place id, or `""` |
| `works_at` | yes | A place id, or `""` |
| `ties` | yes | At least one: `to` is the id of an adventurer, member of staff, trader, townsperson or quest (for its client); `kind` such as `kin`; `words` such as "his uncle" |
| `temperament` | yes | The six traits, each 0 to 100 |
| `about` | yes | A sentence for other writers |
| `gender` | no | As on a character sheet; leave the field out if not given |
| `drawn_to` | no | A list, as on a character sheet; leave the field out if not given |

## What checks it

- `Townsfolk.validate` (`sim/townsfolk.gd`), for example: `Townsperson ada is tied to hal_dry, who is nobody the game knows.`
