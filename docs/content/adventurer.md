# An adventurer

Someone who comes to the desk to sign up. The blank below has the fields every sheet needs; the README's "Writing a character sheet" covers each in full, with backstory facts, talents and story beats.

**Where it goes:** `data/cast/<id>.json`, one character sheet per file, with a design document of the same name in `docs/cast/`. Tamsin Ferrow's is the model.

## Blank record

```json
{
  "id": "",
  "name": "",
  "people": "Human",
  "age": 20,
  "arrives_day": 3,
  "class_claimed": "Fighter",
  "class_best": "Fighter",
  "true_rank": "F",
  "claimed_rank": "F",
  "potential": "D",
  "growth": "steady",
  "loyalty": 50,
  "morale": 50,
  "skills": {},
  "about": {
    "description": ""
  },
  "temperament": {
    "courage": 50,
    "honesty": 50,
    "ambition": 50,
    "discipline": 50,
    "empathy": 50,
    "sociability": 50
  },
  "greetings": [
    ""
  ],
  "goodbyes": [
    ""
  ],
  "facts": [],
  "voice": {},
  "sign_up": {
    "pitch": [
      ""
    ],
    "experience": [
      ""
    ],
    "motivation": [
      ""
    ],
    "limits": [
      ""
    ]
  },
  "reactions": {},
  "chemistry": {}
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id, name` | yes | Who they are; the id is the file's name |
| `people, age` | yes | Their people and age in years |
| `arrives_day` | yes | The day they walk in. Above 0 for the cast |
| `class_claimed, class_best` | yes | What they say they are, and what truly suits them |
| `true_rank, claimed_rank, potential` | yes | Rank letters: the truth, their claim, and the highest they can reach |
| `growth` | yes | `slow`, `steady` or `fast` |
| `loyalty, morale` | yes | 0 to 100 at the start |
| `skills` | yes | Tag -> 0 to 3 |
| `about` | yes | An object; `description` is what the file shows |
| `temperament` | yes | The six traits, each 0 to 100 |
| `greetings, goodbyes` | yes | Lines in their voice |
| `facts` | yes | Their backstory, as facts the game can ask about |
| `voice` | yes | Their own lines by key |
| `sign_up` | yes | `pitch`, `experience`, `motivation` and `limits` lines for the desk |
| `reactions` | yes | How events move them |
| `chemistry` | yes | Id -> how they take to someone, to start |
| `downtime` | no | `{"likes": [...], "avoids": [...]}`: activity ids from `data/town/activities.json` (see [activity.md](activity.md)), how they like to spend free time in town and what they would rather not |

## What checks it

- `GameData.validate`, for example: `Cast member x is missing sign_up.`
- Never name them in code. A rule for one person is a reaction on a staff record (`{"on": "refiled", "when": {"who": "<id>"}}`), a story beat, or a flag on their sheet.
