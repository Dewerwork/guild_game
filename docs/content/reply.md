# The clerk's replies

What the clerk can say back when someone opens a chat with what is on their mind (dialog stage D2; `docs/design/dialog-direction-2026-12-04.md`, 3.1). A person brings the clerk one thing a day: a story scene, a request at the desk, or the strongest memory they have not told the clerk. That memory opens the chat in the hall, and the clerk answers it with one of two or three replies, or says nothing, before the question sheet. Only with `dialog.one_thing`.

Replies are written by kind of event, not per event: one record covers every event type of its kind ("job" covers how a job ended, a hard call on the road, a dread faced).

**Where it goes:** `data/replies/<id>.json`, one kind per file. Each event type is in at most one record; the one record with `"default": true` answers any event no other names.

## Blank record

```json
{
  "id": "",
  "about": "",
  "events": [],
  "ask": [],
  "replies": [
    {"text": "", "approach": "warm", "then": "nod", "draft": true}
  ],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `events` | yes | The event types this kind answers (`data/events/`); `[]` for the default |
| `replies` | yes | What the clerk may say: see below. The clerk is offered at most three that fit, those that ask first, then "[Say nothing.]" |
| `ask` | no | What a reply that asks is answered as, the first that fits: `quest` (the job the memory is of: its answer lines), `person` (someone else in it, alive: what they think of them), `keeping` (how they are). `[]` or left out: no reply of this kind can ask |
| `default` | no | `true` for the one record that answers any event the others do not name |
| `news` | no | `true` for the one record that answers news of someone else, seen or heard of, when `dialog.stances` is on (dialog D4); its `ask` is `person`, the one it happened to |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval |

A reply:

| Field | Needed | What it is |
| --- | --- | --- |
| `text` | yes | The clerk's words, plain, as a person across a counter says them |
| `approach` | yes | `warm`, `businesslike` or `pressing`: how it lands, as a question in that approach does |
| `then` | yes | `ask`: they answer it with the lines already written for the job, the person or how they are, at `dialog.reply_patience` of their patience. `nod`: an acknowledgement; they say a short line of kind `reply` back |
| `valence` | no | Only for a memory that is `good` (20 or more for them), `bad` (-20 or less) or `even` |
| `events` | no | Only for some of the record's events ("I said I would." for a promise kept) |
| `aspect` | no | For a reply asking about a person, what it asks: `feeling`, `work_with` or `trouble` |
| `ask` | no | For a reply that asks, targets of its own in place of the record's ("Are you fit for work?" asks after how they are, not the job) |
| `draft` | no | `true` while the reply awaits approval |

Their answer to a reply that nods is a line of kind `reply` in `data/lines/generic.json` or a sheet's `lines`, chosen as any line is (by `valence_at_least` and `valence_at_most`, the approach, and their own over the shared).

## What checks it

- `OnMind.validate` (`sim/on_mind.gd`), for example: `Replies job names an unknown event type quest_done.`, `Replies job and hurt both answer hurt.`, `Replies town: "Is that so?" asks, and the record has nothing to ask about.`
- `GameData.validate`: the file is named by its id.
- `test_dialog_d2.gd`: every event someone can open with has replies.
