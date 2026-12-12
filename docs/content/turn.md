# Turning points

A turning point is a lasting change in one of the hand-written cast: hardening after a loss, losing their nerve, opening up, taking on a pupil (dialog stage D6; `docs/design/dialog-direction-2026-12-04.md`, 3.9). Each waits on what has happened to them, plays one written beat when it comes, and from then on some of their lines are said in new words. Which come, and in what order, depends on the run. With `dialog.turns`, a person has at most one in `dialog.turn_gap_days` (a season).

**Where it goes:** `data/turns/<who>.<name>.json`, one turning point a file, where `<who>` is the cast member's id (`tamsin_ferrow`) and the file's name is the record's id. Three or four for each of the cast, chosen to suit them. Don't repeat a beat of their `arc` or a milestone on their sheet.

## Blank record

```json
{
  "id": "<who>.<name>",
  "who": "",
  "title": "",
  "about": "",
  "when": {"been_through": {"type": "hurt", "part": "hurt", "facts": {"condition": "Badly hurt"}}, "morale_below": 50},
  "opening": [
    {"speaker": "narrator", "text": ""},
    {"speaker": "self", "text": ""}
  ],
  "choices": [
    {"text": "", "reply": [{"speaker": "self", "text": ""}], "effects": {"morale": 3}}
  ],
  "effects": {"temperament": {"courage": 45}},
  "lines": [
    {"replaces": "<their line id>", "text": ["", ""]}
  ],
  "voice": {"keeping": [""], "greetings": [""]},
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | `<who>.<name>`, and the file's name without `.json` |
| `who` | yes | The cast member it happens to |
| `title` | yes | A short name, for the notice and the logs |
| `when` | yes | What must have happened: every condition must hold (below) |
| `opening` | yes | The beat's lines, as a story beat's (`speaker` is `self`, `narrator` or `other`) |
| `choices` | no | Up to three things the clerk can say back, each with a `reply` and `effects`, as a story beat's. With choices they come to the desk to have a word; without, the beat arrives as a notice |
| `branches` | no | As a story beat's |
| `effects` | no | What changes for good, as a story beat's effects: most often `temperament`, which sets a trait |
| `lines` | no | Lines said from then on. One with `replaces` is said in place of that line of theirs (an id from their sheet's `lines`), with its kind, topic and conditions unless it gives its own. One without is a new line of theirs and needs an `id` and a `kind` |
| `voice` | no | New wordings for their `greetings`, `goodbyes`, `keeping`, `keeping_low`, `hurt`, `badly_hurt` or `ask_work`, in place of the sheet's |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval |
| `with` | no | Another cast member in the beat, as a story beat's |

A turning point must change some of their lines: `lines`, `voice` or both. Where two turning points replace the same line, the later one's words are said.

### Conditions

Any of a story beat's conditions (`docs/content/adventurer.md`, the README's "Writing a character sheet"), such as `morale_below`, `loyalty_at_least`, `completed_quests_at_least`, `days_signed_at_least`, `after_beat` (a beat of their arc), `grieving` and `flag`, and these of their own:

| Condition | What it means |
| --- | --- |
| `been_through` | `{"type": an event type, "part": their part or a list of parts, "facts": {fact: a value or a list}, "at_least": n}`, or a list of them: they had a part in at least n such events (1 if not given). Event types and their parts are in `data/events/` |
| `turned`, `not_turned` | Another turning point of theirs (by name or id) has happened, or has not |
| `close_died` | `true`: someone close to them (kin, like kin, a friend, a mentor or pupil, a romance) has died since they signed on |
| `mentoring` | `true`: they are someone's mentor |

## Writing them

- The beat is in their own voice, as their arc's beats are. Plain narration: one thing they do, no narrator's voice. No `{placeholders}` in a beat: it cannot name the dead or the pupil.
- The new lines say the same kind of thing as the lines they replace, in words that show the change. Don't explain the change in every line; one or two can, the rest just sound different.
- No dashes and no italics.

## What checks it

- `Turns.validate` (`sim/turns.gd`): the fields, the id and who, the conditions, the beat (as `Story.validate` checks an arc's), and that each replaced line is one of theirs.
- `LineBank.validate`: the new lines, as every line is checked.
- `test_dialog_d6.gd`: when turning points come, the lines they change, and the content.
