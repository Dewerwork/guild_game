# Ways of misremembering

How someone's memory of something they were at drifts with time, by their temperament (conversation requirements MEM-7, MEM-8, MEM-12, MEM-13 and HON-7). They tell it bigger or play it down, shift the blame off themselves, or recast their own part, and they believe their version: it is what they say of it, what they pass on, and what the clerk is told, beside the truth, and it is never marked as a lie. Only with `memory.misremember`.

Only soft facts drift (an event type's `soft_facts`, and its size). That it happened, who was there, deaths, standing, paperwork, kinship and the terms of a promise never do, and nothing before day 1, which is their backstory. Blame moves only between people who were there. Nothing is written here as lines: the drifted facts fill the lines already written (`{condition}`, `{blamed}`, how a stance is taken).

**Where it goes:** `data/misremembering/<id>.json`, one way a file. The records are tried in file-name order, and a fact one has changed no later one changes. Whether a record takes hold for someone and an event is fixed, so once it has drifted they keep the same version; it can take hold once they have had the memory `memory.misremember_after_days` (7).

## Blank record

```json
{
  "id": "",
  "about": "",
  "when": [],
  "change": "up",
  "percent": 50,
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `when` | yes | Conditions on their temperament, all of which must hold: `trait_at_least` and `trait_at_most`, as `{"trait": score}`. `[]` holds for anyone |
| `change` | yes | `up` (each fact on a scale a step up, hurt to badly hurt, and the size one bigger), `down` (a step down, and one smaller), `blame_away` (blame that was theirs moves to someone else who was there) or `set` (the facts in `set`) |
| `set` | for `set` | `{fact: value}`: soft facts and what they come to remember them as (`{"went_badly": false}`) |
| `parts` | no | Only for something they played one of these parts in (`hurt`, `led`, `shielded`; the event's `parts`) |
| `percent` | no | How often it takes hold, for a person and an event (100 if left out) |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval |

## What checks it

- `Misremember.validate` (`sim/misremember.gd`), for example: `Misremembering exaggerate changes by sideways; it may be up, down, blame_away, set.`, `Misremembering recast_lead sets rank, which is soft for no event type (see soft_facts in data/events/).`
- `GameData.validate`: the file is named by its id.
- `test_misremember.gd`: each way, hard facts never drift, and every record is a draft.
