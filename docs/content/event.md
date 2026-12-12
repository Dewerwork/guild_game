# An event type

A kind of thing that can happen and be remembered: someone was hurt, a party came home, two people married. Each record says who plays a part in it, how each part feels about it, what the clerk's file says of it, and what it does to how the people in it feel about each other.

**Where it goes:** `data/events/<id>.json`, one type per file. The file is named by the type.

**A new record does nothing by itself.** The game's rules decide when an event happens, so a new type also needs code that writes it (`_write_event` in `sim/simulation.gd`). What a record changes without code is how an existing type feels, reads and moves people.

## Blank record

```json
{
  "id": "",
  "about": "",
  "parts": ["", ""],
  "clerk_parts": [],
  "unremembered_parts": [],
  "incident": false,
  "witness_subject": "",
  "other_side": {},
  "reported": false,
  "cannot_open": [],
  "soft_facts": [],
  "hidden_facts": [],
  "tellable": true,
  "juice": 3,
  "gist": "{people} was {condition}",
  "scales": {"": ["", ""]},
  "reasons": ["", ""],
  "file": {
    "subject": "",
    "other": "",
    "wording": "{people} and {other}.",
    "wording_by_place": {}
  },
  "appraisal": {
    "": {"valence": 0, "strength": 0},
    "heard_of": {"valence": 0, "strength": 0, "half_life_percent": 50}
  },
  "relations": [
    {"about": "", "from": "", "to": "", "liking": 0, "trust": 0, "respect": 0}
  ],
  "tastes": "visible",
  "reputation": {"own": 0, "others": 0},
  "repute": {"part": "", "own": 0, "others": 0}
}
```

Only `id` and `parts` are required. Leave out any other field the type does not need; an empty `witness_subject` or `tastes` is an error.

## Fields

| Field | What it is |
|---|---|
| `id` | The type's name, which is also the file's name. Code writes events by this name. |
| `about` | A note for whoever reads the record. The game does not use it. |
| `parts` | The parts people can play, such as `"shielded"` and `"spared"`. A witness who plays no part takes the part `saw`. A part's name means the same in every type. |
| `clerk_parts` | The parts only the clerk plays. The clerk forms no memories, so these need no appraisal. |
| `unremembered_parts` | Parts nobody lives to remember, such as `died`. |
| `incident` | `true` for something that happens on the road and is told when someone is asked about a quest. |
| `witness_subject` | For an event that happens to one person and is seen by others: the part of the one it happened to. A witness's feeling follows how much they like that person. On a tellable type it is also whom the news is about, and someone told of it feels it by how much they like them. |
| `other_side` | For an event between two people: each part, and the part of the other side, as `{"shielded": "spared", "spared": "shielded"}`. |
| `reported` | `true` when the clerk learns of it from a debrief report if it happened on a quest, and not by being there. |
| `cannot_open` | Parts whose player can never be in the hall to open a chat with the memory, such as someone who walked out without signing. |
| `soft_facts` | The facts that can differ between tellers: how big it was, who was to blame, why, in what order. Every fact not listed is hard and never changes in the telling: that it happened, who was there, a death, paperwork, the terms of a promise. An event's size is always soft. |
| `hidden_facts` | Truth the event carries that the clerk is not told with it, such as a quest's true rank. The file wording may not use one. |
| `tellable` | `true` when people pass news of it on to each other at the tables. A tellable type needs a `juice`, a `witness_subject`, and an appraisal for `heard_of`. |
| `juice` | How likely news of it is passed on, from 1 (a signing) to 5 (a death). Only on a tellable type. |
| `gist` | The news in a few words, for the clerk's choices ("Pass on: Mira was hurt"). Blanks: `{people}` (whoever plays the `witness_subject` part), `{other}` (the part across from them, by `other_side`), `{quest}`, `{condition}`, `{tier}`, and any of the facts `{rank}`, `{result}`, `{title}`, `{class}`, `{field}`, `{filed}`, `{words}`, `{road}` (the name of the road in its `road` fact), and `{outcome}` (the type's `tier_words` for its tier). Every tellable type needs one, and only a tellable type has one. A gist is said in the clerk's voice, so it uses `{outcome}` rather than `{tier}`, the file's word for how a job ended. |
| `draft` | The fields written for David's review and not yet approved, as `["gist", "tier_words"]`. They print as drafts and are used as written. |
| `tier_words` | How a job of each tier ended, in words someone would say, as `{"clean_success": "with the job done"}`: what `{outcome}` says in a gist or a line. A line or a gist says these, never the file's word ("Clean success"). |
| `scales` | Soft facts whose values are steps, in order from least to most, as `{"condition": ["Hurt", "Badly hurt"]}`. When a retelling exaggerates, it moves one of these a step up, or the size. Each must be a soft fact. |
| `reasons` | What a retelling may give as the reason instead of the true one, as `["loyalty", "follows", "grief"]`. A tellable type whose `reason` is soft needs it. |
| `file` | What the clerk's file says. Leave it out for a type the clerk is never told of directly. |
| `file.subject`, `file.other` | The parts whose players' names fill `{people}` and `{other}`. |
| `file.wording` | The line in the file. |
| `file.wording_by_place` | Other wording by where it happened (the event's `where` fact), as `{"infirmary": "{people} died in the infirmary, of {condition}."}`. |
| `appraisal` | How each part feels: `valence` from -100 to 100 and `strength` from 0 to 100, with an optional `half_life_percent`. Every part needs one unless it is a clerk's or unremembered. To split by one of the event's facts, write `{"by": "condition", "Hurt": {...}, "default": {...}}`; a split needs a `default`. A tellable type also has one for `heard_of`: how the news lands on someone who was not there and was told of it, by the facts as they were told. Its strength sets how far the news travels, since a memory that starts below 15 is never passed on. |
| `relations` | What the event does to how people feel about each other, as rules applied in the order written. See below. |
| `tastes` | Whether a person's tastes colour the memory: `"visible"` for the tags the clerk could see on the quest, `"all"` for every tag it had. |
| `reputation` | How the event counts toward a person's view of the clerk: `own` for whoever it happened to (any part but `saw`, `in_hall` and `heard_of`), `others` for anyone who saw it, was in the hall for it, or was told of it, as `{"own": -8, "others": -3}`. Only on a type the clerk has a part in. Each counts as strongly as the memory still sits with them, and each event once. Learning of it as one of the others also moves trust by `others` and loyalty by `reputation.loyalty_percent` of that, unless `"moves": false`. To split by one of the event's facts, write `{"by": "direction", "below": {"own": -4, "others": -1}, "default": {"own": 0, "others": 0}}`; a split needs a `default`. Leave it out for a type that says nothing of the clerk. |
| `repute` | How the event counts toward a townsperson's view of the guild (`Repute`), written as `reputation` is: `part` names the part that counts it as their own, such as `client`; `own` is for whoever played that part, and `others` for anyone else who knows of it. It needs no part for the clerk, and has no `moves`. Leave `part` out where nobody in the town plays a part in it, such as `clerk_warned`: then everyone who knows of it counts it at `others`. With `repute.enabled` off, only `quest_returned`, `marked_dead` and `kin_visit` count (`Repute.ALWAYS`). Only townspeople keep it, and nothing shows it but the words they use: a client greets the clerk by it and is more or less patient and open-handed at the desk. For example, `quest_returned` has `{"part": "client", "by": "tier", "triumph": {"own": 4, "others": 1}, ..., "default": {"own": 0, "others": 0}}`. Leave it out for a type the town does not judge the guild by. |

## Blanks in the file wording

`{people}`, `{other}`, `{quest}`, `{tier}`, `{condition}`, `{rank}`, `{class}`, `{field}`, `{filed}`, `{answer}`, `{item}`, `{title}`, `{tag}`, `{words}`, `{band}`, `{result}`. Apart from the two names and the quest, each is filled from the event's fact of the same name.

## Relations rules

Each rule moves how the players of `from` feel toward the players of `to`. Either may be `hall`, for everyone in town who is not in the event.

| Key | What it is |
|---|---|
| `from`, `to` | Parts in the event, or `hall`. |
| `liking`, `trust`, `respect` | How far each moves. A rule needs at least one. |
| `tier` | Only for these outcomes of a quest, as `["triumph", "clean_success"]`. |
| `fact` | Only when the event's facts match, as `{"went_badly": true}`. |
| `from_liking_at_least`, `from_liking_at_most` | Only when `from` already likes `to` this much. |
| `from_holds_grudge` | Only when `from` holds a grudge against `to`. |
| `from_trait`, `from_trait_at_least` | Only when `from` has this much of a temperament trait. |
| `pair_kind` | Only for pairs of this kind, such as `rivals`. |
| `about` | A note. The game does not use it. |

## What checks it

`EventLog.validate` in `sim/event_log.gd`, run with the rest of the data when the game loads and by `tests/test_data.gd`. Temperament rules that span several types stay in `data/memory/appraisal.json`. A line in `data/lines/` that asks for an `event_type` the game lacks is also an error.
