# Voice types

The shared voices that generated adventurers speak stance lines in (dialog stage D4; `docs/design/dialog-direction-2026-12-04.md`, 3.8 and 6). Someone without stance lines of their own speaks the lines of their voice type: the one named on their sheet (`"voice_type"`), or else the first type, by `order`, whose conditions their temperament meets. The hand-written cast keep their own voices and have none.

Shared lines in `data/lines/generic.json` may ask for a voice type too, with `{"voice": "<id>"}` in their `when`: the plain "nothing new" lines (stage D5), the questions for the clerk (stage D7), and, with `dialog.voiced_answers`, the answers in a hall chat (stage D8, `generic.voiced.<topic>.<voice>`). Such a line comes first while it is fresh, and the line with no voice comes next, so a voice type adds words rather than replacing the default.

**Where it goes:** `data/voices/<id>.json`, one type a file. Every stance ([stance.md](stance.md)) should have a shared line for each type, with `{"voice": "<id>"}` in its `when`; a type with no line for a stance does not speak it. Keep one type with no conditions, last, so everyone has one.

## Blank record

```json
{
  "id": "",
  "about": "",
  "order": 1,
  "when": [],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json`, and the `voice` a shared stance line asks for |
| `when` | yes | Conditions on temperament, all of which must hold: `trait_at_least` and `trait_at_most`, as `{"trait": score}`. `[]` holds for anyone |
| `order` | no | Which type is tried first, the lowest |
| `about` | no | A sentence for other writers: how this voice sounds |
| `draft` | no | `true` while the record awaits approval |

## What checks it

- `Stances.validate` (`sim/stances.gd`): the conditions, and that a sheet's `voice_type` names a type here.
- `GameData.validate`: the file is named by its id.
- `test_dialog_d4.gd`: who speaks in which type.
