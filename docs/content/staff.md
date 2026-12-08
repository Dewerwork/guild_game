# A member of staff

Someone who works at the guild. Code never names them: it finds whoever holds a post, tells them what happened, and their record decides how they take it. To replace someone, give the new record their `posts`.

**Where it goes:** `data/staff/<id>.json`, one record per file, with a design sheet of the same name in `docs/staff/`. Sister Thole's (`margery_thole.json`) is the model.

## Blank record

```json
{
  "id": "",
  "name": "",
  "short_name": "",
  "called": "",
  "figure": "Elder",
  "people": "Human",
  "age": 40,
  "post": "",
  "room": "testing",
  "posts": [],
  "start": {
    "loyalty": 50,
    "morale": 50,
    "trust": 50,
    "liking": 50
  },
  "proctor_skills": {},
  "bias": [],
  "voice": {
    "greeting": [
      ""
    ],
    "report": [
      ""
    ],
    "push": [
      ""
    ],
    "stop": [
      ""
    ],
    "overruled": [
      ""
    ],
    "death": [
      ""
    ],
    "goodbye": [
      ""
    ],
    "signature": [
      ""
    ]
  },
  "moves": {},
  "reactions": []
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id, name, short_name` | yes | Who they are. `short_name` is how text names them ("Sister Thole") |
| `called` | no | The name used in passing ("Mirabel"); the short name if left out |
| `figure` | no | How the screen draws them: a class figure such as `Cleric`, or `Elder` |
| `people, age` | yes | As on a character sheet |
| `post` | yes | Their title, in words |
| `room` | yes | `infirmary`, `testing`, `yard`, `magic` or `away` |
| `posts` | yes | The posts they hold, from `sim/staff_posts.gd`: `infirmary_keeper`, `yard_master`, `d_bout_opponent`, `examiner`, `warden`, `visiting_examiner`. Each post has exactly one holder |
| `start` | yes | Loyalty, morale, trust in you and liking, 0 to 100 |
| `proctor_skills` | yes | What they assess or examine, each 0 to 3 |
| `bias` | yes | Their bias rules, such as `[{"rule": "low_spirits"}]`, from `sim/bias.gd` |
| `voice` | yes | Their lines. The eight shown are needed; reports may call on more with `@key` |
| `moves` | yes | Move id -> `{"loyalty", "morale", "trust", "liking"}`: how much something moves them |
| `reactions` | no | What they react to: `{"on": event, "when": {detail: value}, "move": a move id, "count": a tally}`. The events and their details are listed in `sim/staff_reactions.gd` |
| `successors` | no | Kinds of successor they can take on from the retired: post, room, skills, and `stands_in` for a post while a flag is set |
| `bout_weakness` | no | `after_round`, `gives_up`, `cannot_pull`: an opponent who may falter in a long bout |
| `returning_test` | no | The test format someone returning to their paperwork sits |
| `signs_as` | no | How they sign an exam ("H. Tallis"); their name if left out |
| `arc, talk` | no | Their story beats and what the clerk can ask them: see the README, "Writing a staff sheet" |

## What checks it

- `Staff.validate`, `StaffPosts.validate`, `StaffReactions.validate` and `StaffStory.validate`, for example: `No member of staff holds the warden post.` or `Staff hugh_tallis's reaction to mind_named fires a move the record lacks, danced.`
