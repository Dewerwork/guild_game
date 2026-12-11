# A road

A road a party walks to a job and back (quest resolution, stage Q2). The slip and the dispatch form name it and nothing more: its danger rank is never shown, and the desk learns how it is only from what people say of it (the Roads page of the tracking book, or, once the clerk's map grows, markers on the road, regional map M5).

**Where it goes:** `data/roads/<id>.json`, one road per file. A quest names its road in `road`; a quest with a distance that names none takes the default for its distance (`roads.default_by_distance` in `data/tuning.json`). Roads count only with `resolution.layers`.

With the regional map's navigation on (`nav.enabled`, stage M3), a party walks the map cell by cell and its road is made from the cells it crossed. A data road then counts where the party walks along it: its `encounters` and `tags` for those cells, and its `raised_by` raising their danger. Its own `danger_rank` is not read: the danger is the map's. Its `name` is the road's in the debrief when it is the data road walked furthest.

## Blank record

```json
{
  "id": "",
  "name": "",
  "danger_rank": "F",
  "tags": [],
  "encounters": [],
  "raised_by": [],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `name` | yes | As people say it, in lower case unless it is a name: "the north road", "the Fenn road". The debrief starts a line with it, capitalised |
| `danger_rank` | yes | F to S. A party whose mean rank is short of it pays for it on the road. Never shown |
| `tags` | yes | Tags the road asks of a party both ways, from `data/classes.json` (`"wilderness"` for rough country). A quest's `road_tags` and `return_tags` override them one way |
| `encounters` | yes | What the road itself can bring: `[{"tag", "weight"}]`, each weight above 0. Drawn when something follows a party home on a road that outranks the job, and for what a client or tradesperson has heard of it. Each tag needs a line in `data/return_trouble.json`'s `road` |
| `raised_by` | yes | What has made the road worse: `[{"source", "by", "from_day"}]`, `by` in ranks (below 0 brings it down), counted from `from_day`. Leave `[]`: nothing raises a road yet, and a campaign's own raises are kept by the game, not here |
| `draft` | no | `true` while the road awaits approval |
| `about` | no | A sentence for other writers |

A quest can also put a hazard on its road: `road_hazards` on the quest, `[{"tag", "layer": "travel" or "return"}]`, met on that stretch as a hidden hazard.

## What checks it

- `Roads.validate` (`sim/roads.gd`), for example: `Road hill_path has danger rank Q, which is not a rank letter.` and `Road hill_path's beasts encounter needs a weight above 0.`
- `ReturnTrouble.validate` (`sim/return_trouble.gd`): `Road hill_path can bring flying home, and return_trouble.json's road has no line for it.`
- `GameData.validate`: the file is named by its id.
