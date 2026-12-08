# A return-trouble entry

Something that can follow a party home from the work (quest resolution, stage Q5). It becomes one more hidden hazard on the road home: the party may see it coming, cover it, push past it or go the long way round, and the debrief tells it in the entry's line.

**Where it goes:** an entry in `data/return_trouble.json`, under one of its lists. Return trouble counts only with `resolution.return`.

| List | When it can be drawn |
| --- | --- |
| `quest_tags` | Maps each quest tag to its entries: what the job's own tags, visible or hidden, can send after the party |
| `carrying` | The party carries what it went to fetch, or loot worth `return.notable_loot_value` or more |
| `threats` | A threat has raised the road's danger: its `source` matches a `raised_by` entry on the road. Leave `[]`: there are no threats yet |

`road` is not a list of entries but a line for each tag a road's own `encounters` can bring, used when the road outranks the job: `"beasts": "Something on the road picked up our scent on the way home."`

## Blank entry

```json
{"tag": "", "weight": 1, "line": ""}
```

A threat's entry also names its `source`:

```json
{"tag": "", "weight": 1, "line": "", "source": ""}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `tag` | yes | The hazard's tag, from `data/classes.json`. It need not be the tag it is listed under: a negotiation gone wrong can send armed men (`heavy_combat`) |
| `weight` | yes | Its share of the draw among the entries that can be drawn, above 0 |
| `line` | yes | What the party says of it at the debrief, in their own voice, past tense: "The way out had been rigged behind us." With layers it opens the way home's part, before who saw it and how the fight went (`data/reports/debrief_layers.json`'s `fought`) |
| `source` | threats only | The threat whose raise of a road brings this onto that road's way home |

How likely anything is to follow is tuning, not content: `return.*` in `data/tuning.json`.

## What checks it

- `ReturnTrouble.validate` (`sim/return_trouble.gd`), for example: `return_trouble.json's quest_tags.traps traps has no line.` and `return_trouble.json's threats beasts names no source (the threat raising the road).`
