# Stances

How someone takes news (dialog stage D4; `docs/design/dialog-direction-2026-12-04.md`, 3.8). The game supplies facts and the writing supplies feelings: what is on someone's mind is said as a plain fact sentence ([fact.md](fact.md)), then a stance line that says how they take it, in their own voice. A stance is written per attitude (worry, envy, pride, guilt, relief, told-you-so, grief), not per event, so one line fits any event that stirs it. It never restates the fact. Only with `dialog.stances`.

The game works out the situation, picks the stance and fills in the name; it never builds a sentence. Of the stances whose conditions all hold, the heaviest wins, then the one with the most conditions, then the first. None holds: the stance is neutral, and neutral news is not said.

**Where it goes:** `data/stances/<id>.json`, one stance a file. Its shared lines are spoken by anyone who speaks by a voice type ([voice.md](voice.md)): one line or more for each type, with `{"voice": "<type>"}` in the line's `when`. The hand-written cast speak only their own stance lines, on their sheets (kind `stance`, topic the stance's id, id `<name>.stance.<id>`); a stance they have no line for is not spoken by them.

## Blank record

```json
{
  "id": "",
  "about": "",
  "weight": 1,
  "when": [],
  "lines": [
    {"id": "stance.<id>.steady", "when": [{"voice": "steady"}], "text": [""], "draft": true}
  ],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json`, and the topic of every stance line for it |
| `when` | yes | One-key conditions on the situation, all of which must hold: see below. `[]` holds always |
| `weight` | no | Which stance wins when several hold: the heaviest (1 if left out) |
| `lines` | no | The shared lines, as in `data/lines/` (`id`, `when`, `text`, `draft`); `{person}` is the short name of whom it happened to |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval; its lines inherit it |

The conditions:

| Condition | Holds when |
| --- | --- |
| `whose` | `self` (it happened to the speaker) or `other` |
| `fortune` | how it went for whoever it happened to: `good`, `bad` or `even` (from how they felt it, or how anyone would) |
| `bond` | how close the speaker is to them: `close` (kin, friends, a mentor, a romance, or a feeling of `dialog.stance_close_at` or more), `rival` (a feud, a grudge, rivals, or a feeling of `dialog.stance_rival_at` or less) or `distant` |
| `via` | how the speaker knows it: `lived`, `saw` or `heard` |
| `event_type`, `not_event_type` | the kind of event is, or is not, one of these (`data/events/`) |
| `alive` | whoever it happened to is alive (`true`) or dead (`false`) |
| `was_there` | the speaker was in it, not just in the hall when the news came |
| `on_job` | it happened on a job |
| `dreads_it` | the job was one the speaker dreads or avoids |
| `my_part`, `their_part` | the part the speaker, or whoever it happened to, played in the event is one of these (the event's `parts`: `rescued`, `spared`, `came_back` and so on) |
| `strength_at_least` | it sits with the speaker at least this strongly |
| `trait_at_least`, `trait_at_most` | the speaker's temperament, as `{"trait": score}` |

## Links

With `dialog.links`, when the news shares a person or a kind of job with an earlier job the speaker remembers strongly (`dialog.link_at`), they tie the two together in place of the stance line: a line of kind `link`, topic `person` or `job`, in `data/lines/generic.json` or a sheet's `lines`. `{earlier}` is the earlier job's title; `{person}` the one in both.

## What checks it

- `Stances.validate` (`sim/stances.gd`), for example: `Stance worry uses unknown condition kin.`, `Stance pride asks fortune to be great; it may be good, bad, even.`, `Stance envy names trait greed, which is not one of ...`.
- `LineBank.validate`: a stance line's topic is a stance; a link line's topic is `person` or `job`.
- `GameData.validate`: the file is named by its id.
- `test_dialog_d4.gd`: the picker, and every record is a draft.
