# A townsperson

Someone in town who is neither an adventurer nor staff: an innkeeper, a rival's sweetheart, someone's mother, a client in the country. Everyone in town is tied to at least one person the game knows (TWN-2); a client in the country needs no tie. The game makes each one a `Townsperson` when a campaign starts, and makes more around them (`TownMaker`; see [household.md](household.md)). They are never on the screen.

A backstory fact on an adventurer's sheet names a written townsperson by their id, such as `"people": ["mags_dray"]`, not by their name.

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
  "roles": [],
  "reach": "town",
  "household": "none",
  "client": {
    "about": ""
  },
  "about": "",
  "gender": "",
  "drawn_to": [],
  "trader": "",
  "draft": true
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
| `ties` | yes | At least one, except for a client in the country, who may have none (`[]`): `to` is the id of an adventurer, member of staff, trader or townsperson; `kind` is one of `kin`, `spouse`, `sweetheart`, `friend`, `workmate`, `employer`, `creditor` (to the one they owe) or `rival`; `words` say who `to` is to them, such as "his nephew"; and, if `to` is an adventurer, `called` may say how `to` speaks of them, starting "my", such as "my uncle": a rumour `to` had from them names them so ("My uncle says..."). Leave it out where the name reads better, as for a rival. A tie gives both sides a starting liking by its kind (`town.tie_liking`) |
| `temperament` | yes | The six traits, each 0 to 100 |
| `roles` | yes | What they are to the guild: any of `client`, `tradesperson`, `landlord`, `family`. Most have one; it may be empty |
| `reach` | yes | `town`, or `country` for a client who lives outside Thornwick (`lives_at` a place outside it, or `""`) |
| `about` | yes | A sentence for other writers |
| `gender` | no | As on a character sheet; leave the field out if not given |
| `drawn_to` | no | A list, as on a character sheet; leave the field out if not given |
| `trader` | no | For a tradesperson, and only one: the id of their record in `traders.json`. No trader is two people |
| `client` | for a client | How the desk knows a client: `about`, a few words such as "goatherd from Upper Hennet"; `name`, only if the desk knows them by another name than theirs ("Magister Quell"); and `greetings`, their own words at the desk by how they regard the guild, `{"warm": [...], "friendly": [...], "cool": [...], "wary": [...]}`, which win over the shared ones in `client_greetings` in `data/lines/generic.json`. A client greets the clerk only once they have a history with the guild: how their last jobs went. Every client has one, and nobody else |
| `household` | no | The household the town maker makes around them: the `id` of one in `data/town/households.json`, or `"none"` for nobody. Leave it out for one the dice choose |
| `draft` | no | `true` while the words wait for review |

No two people who can be a rumour's source share a first name: adventurers, staff, and townspeople whose reach is `town`. A rumour names its source by first name alone, so "Mags says" must mean one Mags. A title such as Brother or Magister is not a first name.

## What checks it

- `Townsfolk.validate` (`sim/townsfolk.gd`), for example: `Townsperson ada is tied to hal_dry, who is nobody the game knows.`, `Mags Dray and Mags Reedy share the first name Mags, and a rumour names its source by first name alone.`, or `Townsperson gil_kesh's tie to ivo has called "father": how ivo speaks of them, such as "my mother".`
