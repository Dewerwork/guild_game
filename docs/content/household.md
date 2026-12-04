# The town's households

How the game fills Thornwick past its written people. When a campaign starts, the town maker (`sim/town_maker.gd`) makes people around the people the game already has, until the town holds `town.size` (tuning). Each person it makes is tied to the one they are made around, their anchor. The same seed always makes the same town, and a save keeps it as it was made.

Anchors come in this order:

1. The written townspeople (`data/townsfolk/`), each with a household from `households`.
2. Each adventurer with nobody close in town (no `kin`, `spouse`, `sweetheart` or `friend` tie), who gains one person from `for_adventurers`.
3. The people the quests mention, from `named_in_quests`.

Then the town maker goes round the anchors again, making a household for each, until the town is full.

**Where it goes:** `data/town/households.json` for who is made, and `data/town/names.json` for what they are called. Both are single files.

## Blank household

```json
{
  "id": "",
  "anchor_age": [20, 90],
  "members": [
    {
      "as": "",
      "chance": 100,
      "gender": "any",
      "age_by_anchor": [-6, 6],
      "family": true,
      "lives": "with",
      "works": "home",
      "work": [""],
      "kind": "kin",
      "words": {"man": "{their} husband", "woman": "{their} wife", "": "{their} spouse"}
    }
  ]
}
```

## A household's fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | Its own id. A written townsperson's `household` names it |
| `anchor_age` | yes | The youngest and oldest an anchor can be, `[least, greatest]`, for a household chosen by the dice |
| `members` | yes | Who it holds around the anchor: at least one member |

## A member's fields

The same fields describe a member of a household, a tie for an adventurer and a person a quest mentions.

| Field | Needed | What it is |
| --- | --- | --- |
| `as` | yes | What they are, in a word or two, such as "spouse". It becomes their `about` |
| `kind` | yes | The tie's kind, as a townsperson's: `kin`, `spouse`, `sweetheart`, `friend`, `workmate`, `employer`, `creditor` or `rival` |
| `words` | yes | Who the anchor is to them. Either one string, or one for each gender of anchor: `"man"`, `"woman"`, and `""` for anyone else. `{their}` is filled with his or her, and `{they}` with he or she, by the made person's gender |
| `age` or `age_by_anchor` | yes | Their age, `[least, greatest]`. `age` is in years; `age_by_anchor` is added to the anchor's age, for someone of the anchor's own people. Someone who would be younger than one is not made |
| `work` | yes | What they do: a string, or a list to pick from |
| `gender` | no | `man`, `woman`, `any` (the default), `other` (the other gender from the anchor's) or `drawn` (one the anchor is drawn to; for a sweetheart, and only for an adult anchor who is drawn to someone) |
| `people` | no | Their people, such as `Human`. Leave it out for the anchor's own |
| `family` | no | `true` to share the anchor's family name |
| `lives` | no | `with` (the anchor's home), a place id, or leave it out for none |
| `works` | no | `with` (where the anchor works), `home` (where they live), a place id, or leave it out for none |
| `chance` | no | In a household: the percent chance they are there, 100 if left out |
| `count` | no | In a quest's household: how many, 1 if left out |

## The file's lists

| Field | What it is |
| --- | --- |
| `households` | The households. A written townsperson may name one, or `"none"`; one who names nothing gets one by the dice, among those whose `anchor_age` fits them |
| `for_adventurers` | The ties for an adventurer with nobody in town. The dice choose one that suits them. At least one must suit anyone, not only a sweetheart |
| `named_in_quests` | People a quest's words mention, each a member with `quest` (the quest id) and `anchor` (the townsperson they are tied to), and `with`, an optional list of members made around them in turn |

## Names

`names.json` holds `peoples`, a list of names for each people: `man`, `woman` and `family`. A made person takes a first name nobody in the content has, so a rumour that names its source by first name means one person. Someone of a people with no list takes a Human name. Human needs all three lists.

## What checks it

- `TownMaker.validate` (`sim/town_maker.gd`), for example: `Household married needs anchor_age, the anchor's least and greatest age.`, or `Townsperson mags_dray's household is wed, which households.json does not have.`
