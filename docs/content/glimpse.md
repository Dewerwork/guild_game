# Glimpses

A glimpse is one line of narration about two people at a table in the hall, built from who sat with whom and what passed between them (dialog stage D5; `docs/design/dialog-direction-2026-12-04.md`, 3.5): "Maren and Garrick share a table. Neither says much." The hall is watched more than heard: with `dialog.glimpses`, the generic scenes in `data/lines/exchanges.json` are no longer overheard and a glimpse is seen in their place. A scene written for the pair (an `exchanges` entry on a sheet) still gets first call when it fits and has not been heard lately. Gossip is not glimpsed: it stays half-heard, as fragments.

**Where it goes:** `data/glimpses/<interaction>.json`, one interaction a file: `banter`, `shop_talk`, `teasing`, `argument`, `comfort`, `mentoring`, `rivalry`, `courting` or `quiet`. Every interaction but gossip needs one.

## Blank record

```json
{
  "id": "",
  "about": "",
  "lines": [
    {"when": [{"liking_both_at_least": 60}], "text": ["{a} and {b} ..."]},
    {"when": [], "text": ["{a} and {b} ...", "{a} ... {b} ..."]}
  ],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The interaction, and the file's name without `.json` |
| `lines` | yes | The lines: each a `when` (a list of conditions, all of which must hold; empty for any pair) and a `text` (one or more wordings) |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval |

The line whose conditions all hold and that names the most of them is seen, in a wording the clerk has not seen within `talk.repeat_days` if there is one. Give each record a line with no conditions, so every pair has something.

The conditions are those of the pair scenes (`sim/exchange_bank.gd`): `liking_both_at_least` and `liking_both_below` (the lower of the two likings, -100 to 100), `liking_at_most` (how `{a}` likes `{b}`), `kind` and `romance` (what the two are to each other), `compatibility_at_least`, `feud` and `grieving` (true or false), `morale_band` and `condition`.

Its words: `{a}` and `{b}`, the two at the table, by first name. In `teasing`, `comfort` and `mentoring`, `{a}` is the one who acts.

## Writing them

- Narration, plain. Name the two, give one concrete thing they do, and leave it there. No narrator's voice and no clever comparisons.
- Say what can be seen, never what they feel: "{a} sits by {b} a while. Not much is said.", not "{a} is worried about {b}."
- No dashes and no italics (italics are kept for a caught lie).

## What checks it

- `Glimpses.validate` (`sim/glimpses.gd`): the fields, the interaction, the conditions, the words, and a record with a line for any pair for every interaction.
- `test_dialog_d5.gd`: the glimpses are drafts, and there are enough of them.
