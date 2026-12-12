# Leads

How the clerk words a lead (dialog stage D3; `docs/design/dialog-direction-2026-12-04.md`, 3.2). A lead is a question the clerk has earned by learning something that touches this person and has not asked them about since: a debrief report, something the clerk saw, something someone said to the clerk, two people seen or overheard at a table. It goes on the first page of the question sheet, under "Lately", in the clerk's words ("The report says you were hurt.", "Odo brought you home."), and is answered as the subject it asks about: the job, the person, how they are. Asking spends it, and so does asking about the same subject from the index. Only with `dialog.leads`.

Leads are written by kind of thing learned, not per event: the game picks the record, fills in the job and the person, and never builds a sentence.

**Where it goes:** `data/leads/<id>.json`, one wording a file. When several records fit what the clerk learned, the one that names the most (events, parts, other, caught) words the lead.

## Blank record

```json
{
  "id": "",
  "about": "",
  "knowledge": [],
  "target": "person",
  "text": [""],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json` |
| `knowledge` | yes | The kinds of thing learned it words: `report` (in a debrief report), `saw` (the clerk saw it or did it), `sat` (the clerk saw them at a table with someone), `heard` (someone else told the clerk of something with them in it, that they have not told the clerk themselves), `mentioned` (they named someone to the clerk), `told` (someone passed the clerk news of them), `overheard` (the clerk listened in at their table), `fragment` (the clerk caught half of gossip at their table) |
| `target` | yes | What the lead asks about, and so how it is answered: `quest` (the event's job), `person` (the one it names, alive and in the guild's books), `keeping`, `work`, `yourself` or `talk` |
| `text` | yes | The clerk's words, one or more; which one is picked by the entry, so the same lead keeps its words. `{quest}` is the job's name, `{person}` the short name of the one it names |
| `events` | no | Only for an entry about one of these event types (`data/events/`) |
| `parts` | no | Only when their part in the event is one of these (the event's `parts`) |
| `other` | no | Whose name `{person}` is, and who a `person` lead asks about: the one with this part in the event. Left out: the first other person in it |
| `caught` | no | For `fragment`: only when the clerk caught `name`, `clerk`, `job` or `nothing` of it |
| `aspect` | no | What it asks of the target: for `person`, `feeling`, `work_with` or `trouble`; for `work`, `seek` or `avoid` |
| `weight` | no | Which leads come first, the heaviest, then the newest (1 if left out). The sheet shows `dialog.leads_shown` (3), one a subject and one of each record, from the last `dialog.lead_days` (28) days |
| `about` | no | A sentence for other writers |
| `draft` | no | `true` while the record awaits approval |

What the clerk learned of them that they have since told the clerk themselves is no lead.

## What checks it

- `Leads.validate` (`sim/leads.gd`), for example: `Lead report_hurt is made from guessed; the kinds are report, saw, ...`, `Lead report_rescuer: no event it names has the part rescuer_of.`, `Lead report_job names {person}, but nothing says who.`
- `GameData.validate`: the file is named by its id.
- `test_dialog_d3.gd`: every record is checked and a draft.
