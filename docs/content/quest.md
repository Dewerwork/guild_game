# A quest

A job a client brings to the desk. The slip shows what the client says; the truth is in `true_rank`, `hidden_hazards` and `party_size`.

**Where it goes:** `data/quests/<id>.json`, one quest per file. Ids are `q` and three digits; the pool is drawn in file-name order, so add new quests at the end.

## Blank record

```json
{
  "id": "q049",
  "title": "",
  "client": "",
  "client_text": "",
  "patience": "ordinary",
  "claimed_rank": "F",
  "true_rank": "F",
  "visible_tags": [],
  "hidden_hazards": [],
  "party_size": 1,
  "distance_days": 1,
  "road": "",
  "road_hazards": [],
  "work_days": 1,
  "reward": 100,
  "deadline_days": null,
  "rumours": {},
  "place": "",
  "region_place": "hollin",
  "cause": "",
  "season": ""
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `title` | yes | The words on the slip |
| `client` | yes | Who brings it: the id of a townsperson with the role `client` (see [townsperson.md](townsperson.md)), whose record says how the desk knows them, such as `"hob_fenner"`. For a client passing through, who will never be seen again (an heir, a peddler), a block instead: `{"name": "Fenwick Tull", "about": "travelling peddler"}` |
| `client_text` | yes | What the client says, in their own voice |
| `patience` | no | How badly the client needs the help, which sets how long they will talk: `desperate` when lives are at stake now, `urgent` when harm is spreading or a living has stopped, `brisk` for errands, officials and those after money, and `ordinary` otherwise (the default) |
| `claimed_rank` | yes | The rank the client says it is, F to S |
| `true_rank` | yes | The rank it really is. Hidden until a debrief tells it |
| `visible_tags` | yes | Tags the slip shows, from `data/classes.json` |
| `hidden_hazards` | yes | Tags the slip does not show. Never also visible |
| `party_size` | yes | How many the job really needs. Hidden |
| `distance_days` | yes | Days each way. With the region map on (`region.enabled`), a quest placed on the map takes its distance from the map instead, and a job at a town place has none; this number is the distance with the map off |
| `road` | no | The road taken there and back, a road id from `data/roads/` ([road.md](road.md)). Leave `""` for the default for its distance |
| `road_tags`, `return_tags` | no | Tags to ask of the party on the way out, or home, in place of the road's own |
| `road_hazards` | no | Hidden hazards on the road: `[{"tag", "layer": "travel" or "return"}]` |
| `retrieve` | no | `true` when the job is to bring something back: it pays only when the thing reaches the guild |
| `at_risk` | no | `true` when someone's life hangs on the job: a heroic member always presses on |
| `road_draft` | no | `true` while the road chosen awaits approval |
| `work_days` | yes | Days of work there |
| `reward` | yes | The client's fee in copper |
| `deadline_days` | yes | Days until it lapses, or `null` for none |
| `rumours` | no | Tag -> a line the client lets slip about a hidden hazard |
| `place` | no | For a job in town: a place id from `data/places/`, or `""`. With the map on, a job in town has no travel |
| `region_place` | no | For a job outside the walls: the id of a place on the region map (`data/region/map.json`; `docs/design/region-gazetteer.md` lists them), or `""`. Name one of `place` and `region_place`, not both. With the map on, the quest's distance is the shortest way there from the guild, in summer, rounded to whole days |
| `cause` | no | Leave `""`: there are no causes yet |
| `season` | no | `spring`, `summer`, `autumn`, `winter`, or `""` for any. Nothing reads it yet |
| `puzzle` | no | The job's own slip lines for the dispatch puzzle (K1): `{"tags": [{"tag", "level" 0 to 6, "rule": "best", "sum" or "everyone", "stake": "time", "reward", "blood" or "job", "layer": "travel", "main" or "return", "shown": "full", "level_hidden" or "blank"}], "party_min", "party_max"}`, at least one line staking the job. Leave it out and the game builds the lines from the rank and the tags |
| `beat_lines` | no | The job's own words for the debrief's beats (K4), by tag: `{"heavy_combat": {"covered": "...", "near_miss": "...", "failed": "..."}}`, each a line or a list of lines, said by the party's lead with `{name}` (who covered it; the lead is "I"), `{item}` and `{tag}`. They win over the skill's stock lines when someone tried the line; a line nobody could try is told in the shared words. Name only what is particular to this job |
| `facts` | no | What the client says of the trouble, for the dispatch puzzle's missing lines (K5), with `interview.facts` on: `{"creature": a bestiary id or null, "count": "one", "few", "pack" or "many", "signs": [the creature's signs the client gives], "described": the opener once clients stop naming creatures (after `interview.name_creature_until_day`), "wrong_creature": a bestiary id the client names wrongly, "more": the answer to "What does it look like?", "more_signs": [the signs that answer gives], "draft": true}`. The creature's lines are its bestiary tags at their levels, a pack or many adding its `pack_adds`, left blank for the clerk to write; a tag only the wrong name gave is no line. Where the signs given fit another creature too, `more` is needed. Write the client's own words in `client_text` and `described`, naming the creature in the first and only describing it in the second. Not with `puzzle` |

## What checks it

- `Region.validate` (`sim/region.gd`), for example: `Quest q049 is set at atlantis, which is not a place on the region map.` With the map on, `Quest.validate` also checks the deadline leaves time for the trip at the map's distance and the work.
- `Quest.validate` (`sim/quest.gd`), for example: `Quest q049 has season monsoon; a season is one of spring, summer, autumn, winter, or "" for any.`
- `Quest.validate` refuses any other patience word: `Quest q049: patience is "calm"; it is desperate, urgent, ordinary or brisk.`
- `Quest.validate` also refuses the retired field `threat`, and `plot`, `beat` and `slip`, which the game sets on quests made from plots (see [writing-a-plot.md](writing-a-plot.md)): `Quest q001 has a threat field, which is retired; take it out.`
- `GameData.validate`: the file is named by its id.
- `Puzzle.validate` (`sim/puzzle.gd`), for a `puzzle` block, for example: `Quest q049's puzzle stakes the job on no line.`
- `Beats.validate` (`sim/beats.gd`), for `beat_lines`, for example: `Quest q049's beat_lines names an unknown tag: dragons.` or `Quest q049's beat_lines.traps.covered fills in {who}, which a beat does not have.`
- `FactsToTags.validate` (`sim/facts_to_tags.gd`), for `facts`, for example: `Quest q049's facts give the sign "a hum you can hear through a wall", which the bestiary does not give fox.` or `Quest q049's signs fit cockatrice too; give more, to tell them apart.`
