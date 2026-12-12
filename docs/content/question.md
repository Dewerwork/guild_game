# Questions for the clerk

Now and then the one thing on someone's mind is a question for the clerk: where the clerk is from, what the clerk made of a job, whether the clerk has eaten (dialog stage D7; `docs/design/dialog-direction-2026-12-04.md`, 3.6). It opens their chat in the hall. The clerk answers it with one of two or three answers, or says nothing. The answer is kept on the one who asked, with what it was about, and some answers come back once in a later chat, in place of their greeting.

With `dialog.questions` (and `dialog.one_thing`): a person asks each question once, and nothing more for `dialog.question_gap_days`. A shared question is not asked again in the hall within `dialog.question_shared_gap_days`. An answer comes back `dialog.question_later_days` or more after it was given. How an answer lands moves how they like the clerk: `dialog.question_warm_liking`, `_plain_liking`, `_cold_liking`, and `_silence_liking` for saying nothing.

**Where it goes:** `data/questions/<id>.json`, one question a file, named by its id. A shared question has a plain id (`eaten`) and is asked by anyone who speaks in a voice type (the generated adventurers), in their voice type. One of the cast's own has the id `<who>.<name>` and a `who`, and is asked only by them, in their own voice. Two or three for each of the cast, and about ten shared.

## Blank record

```json
{
  "id": "",
  "who": "",
  "about": "",
  "when": {"days_signed_at_least": 12},
  "ask": {"default": [""], "timid": [""], "warm": [""], "proud": [""], "bold": [""]},
  "silence": {"default": [""]},
  "answers": [
    {"id": "", "text": "", "lands": "warm", "reply": {"default": [""]}, "later": {"default": [""]}},
    {"id": "", "text": "", "lands": "plain", "reply": {"default": [""]}},
    {"id": "", "text": "", "lands": "cold", "reply": {"default": [""]}}
  ],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | The file's name without `.json`: a plain name for a shared question, `<who>.<name>` for one of the cast's own |
| `who` | no | The cast member who asks it. Leave it out for a shared question |
| `about` | no | What of the clerk it asks after (`home`, `meals`, `a job`), kept with the answer so what the clerk told two people can be set side by side |
| `when` | no | What must hold: every condition (below) |
| `ask` | yes | How they ask it: wordings |
| `silence` | yes | What they say when the clerk says nothing: wordings |
| `answers` | yes | Two or three answers for the clerk (below) |
| `draft` | no | `true` while the record awaits approval |

Wordings are a list of variants. In a shared question they may instead be keyed by voice type: `{"default": [...], "timid": [...], ...}`, with the voice types in `data/voices/`. The voice type's wording is said when it has one, else the default (which is the steady voice). One of the cast's own takes a plain list.

### An answer

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | A short name, unique in the question, with no dot |
| `text` | yes | The clerk's words. Or `{"default": "...", "<background>": "..."}`, for the clerk's background when that is built (TLK-13 to TLK-15); only `default` is said today |
| `lands` | yes | How it lands with them: `warm`, `plain` or `cold` (a brush-off) |
| `reply` | yes | What they say back: wordings |
| `later` | no | What they say when it comes back, once, in a later chat: wordings |

### Conditions

Any of a story beat's conditions (`docs/content/adventurer.md`), such as `days_signed_at_least`, `loyalty_at_least` and `flag`, and these of their own:

| Condition | What it means |
| --- | --- |
| `last_job` | `{"within_days": n, "tier": a way a job ends, or a list}`: the last job they came back from came back within n days, and ended so. Its title fills `{quest}` in every line of the question |
| `days_signed_at_most` | They signed on at the counter n days ago or fewer: never the roster the clerk found on arriving |
| `asked` | They have asked that question (by id, or by name for one of the cast's own) |

## Writing them

- The question is about the clerk, asked across the counter. It answers nothing for them; it is what they want to know.
- The clerk's answers are short and plain, and different in kind: one warm, one plain, one a brush-off is a good spread. Don't put a feeling in the clerk's mouth that the player may not want.
- A shared line words no feeling for anyone, and has no wit. The cast keep their own voices.
- A `later` line is said in place of a greeting, days or weeks on. It should stand on its own and not assume what happened in between. No question in it: the clerk cannot answer a greeting.
- `{quest}` only in a question with `last_job`; `{name}` is the speaker's own name. No dashes and no italics.

## What checks it

- `Questions.validate` (`sim/questions.gd`): the fields, the id and who, the conditions, the wordings and voice types, and the answers.
- `LineBank.validate`: the lines, as every line is checked.
- `test_dialog_d7.gd`: when questions come, what the clerk can answer, what is kept, and the content.
