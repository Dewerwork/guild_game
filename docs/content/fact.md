# Fact sentences

The plain sentence that says what happened before a stance line says how they take it (dialog stage D4; `docs/design/dialog-direction-2026-12-04.md`, 3.8). A fact carries no feeling: "Wren came back from "Holloway House" badly hurt." The game picks the line and fills in the name, the job and how it ended. Only with `dialog.stances`.

**Where it goes:** `data/facts/<event type>.json`, one event type a file, named after a type in `data/events/`. Its lines are of kind `fact`; the most specific that fits is said.

## Blank record

```json
{
  "id": "",
  "about": "",
  "lines": [
    {"id": "fact.<type>.other", "when": [{"about_self": false}], "text": ["{person} ..."], "draft": true},
    {"id": "fact.<type>.self", "when": [{"about_self": true}], "text": ["I ..."], "draft": true}
  ],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The event type, and the file's name without `.json` |
| `lines` | yes | The fact lines, as in `data/lines/` (`id`, `when`, `text`, `draft`) |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval; its lines inherit it |

A fact line's `when` may ask: `about_self` (it happened to the speaker: say it in the first person, with no `{person}`; to anyone else: by name), `role` (the part played by whoever it is about), `first_hand` (the speaker was in it), `tier` (how a job ended), `where` (`quest` for a job whose name is known, or the event's own place: `training`, `exam` and so on; give a line with `{quest}` the condition `where: quest`, and a plain one without it for news that names no job). Its words: `{person}` (the short name of whom it happened to), `{quest}`, `{outcome}` (how the job ended, in plain words), `{condition}` (hurt or badly hurt), `{title}`, `{days_ago}`.

The news is told as the speaker believes it: news they heard is their version of it.

## What checks it

- `Stances.validate` (`sim/stances.gd`): the id is an event type.
- `LineBank.validate`: each line, its conditions and its words.
- `test_dialog_d4.gd`: every line is a draft, and says their own news in the first person and anyone else's by name.
