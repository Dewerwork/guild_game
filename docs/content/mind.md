# Something on their mind

Something on someone's mind is a short scene at the desk that comes from an event: a friend lost, a job gone wrong, a friend hurt, a falling-out, a bad night at dice (dispatch puzzle stage K9; `docs/design/dispatch-puzzle-build-brief.md`, section 14). It comes the morning after they learn of it, if the clerk has not talked with them since, at most one a day across the hall. They say two or three lines, the clerk prompts once or twice, and the scene ends in a choice that leads somewhere: a request, a confession or a lead. With `dialog.minds`, off for now.

**Where it goes:** a scene goes in `data/minds/<kind>.json`, in its `scenes` list, where `<kind>` is a kind's id in `data/minds/kinds.json`. A kind is the event that puts something on someone's mind; its record is below.

## Blank record

```json
{
  "id": "",
  "outcome": "request",
  "lines": [
    {"speaker": "self", "text": ""},
    {"speaker": "clerk", "text": ""},
    {"speaker": "self", "text": ""}
  ],
  "choices": [
    {"answer": "accept", "text": "", "reply": [{"speaker": "self", "text": ""}], "effects": {"loyalty": 2}},
    {"answer": "refuse", "text": "", "reply": [{"speaker": "self", "text": ""}], "effects": {"liking": -3}},
    {"answer": "later", "text": "", "reply": [{"speaker": "self", "text": ""}]}
  ],
  "draft": true
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `id` | yes | Unique among all the scenes |
| `outcome` | yes | `request`, `confession` or `lead`: one of its kind's `outcomes` |
| `lines` | yes | Three to six lines before the choice, at least two of them theirs. `speaker` is `self`, `clerk` (the clerk's prompt, such as "Go on.") or `narrator` (one thing they do). The last line is never the clerk's |
| `choices` | yes | Two or three things the clerk can say, each with an `answer`, its `text`, a `reply` (lines of `self` or `narrator`) and `effects` (`loyalty`, `morale`, `trust`, `liking`) |
| `who` | no | A cast member's id: the scene is theirs alone, and is chosen before the shared ones |
| `draft` | no | `true` while the scene awaits approval |

### Answers

| Outcome | Answers | What they do |
| --- | --- | --- |
| `request` | `accept` and `refuse` needed, `later` | Accepted, the clerk makes the kind's promise; refused, nothing; later, it comes back once, `minds.wait_days` later, without "later" |
| `confession` | `thank`, `rebuke` | Either way the file takes the skill as claimed at its true level, by confession |
| `lead` | `note` needed, `press`, `dismiss` | Noted or pressed, the road sighting goes on the map as hearsay from them; waved off, nothing |

### Blanks

`{name}` is the speaker's short name, `{other}` the one it happened to or the other side (only in a kind about someone else), `{quest}` the job's title and `{tag}` its first tag in lower case. In a confession, `{skill}` is the skill they put down too high, in lower case ("tracking", "locks and devices"). In a lead, `{road}` is the road's name in lower case ("the barrow road") and `{words}` what was seen there, as a sentence ("Wolves in daylight"). A scene whose blanks cannot all be filled is not played.

## A kind

```json
{
  "id": "quarrel",
  "name": "A falling-out",
  "weight": 20,
  "events": ["relation_changed"],
  "parts": ["party"],
  "facts": {"to": ["grudge", "feud", "rivals"]},
  "about": "other",
  "outcomes": ["request"],
  "request": {"promise": "keep_apart", "arg": "other"},
  "draft": true
}
```

| Field | Needed | What it is |
| --- | --- | --- |
| `id`, `name` | yes | The kind's id (its scenes' file name) and a short name |
| `weight` | yes | What is at stake: the weightiest comes first |
| `events`, `parts` | yes | The event types (`data/events/`) and the parts their memory may play: each one an event of the kind has, or `heard_of` |
| `outcomes` | yes | What its scenes may end in |
| `facts` | no | `{fact: [values that fit]}` |
| `about` | no | `self` (the default) or `other`: the event is someone else's |
| `close_at` | no | With `other`: how much they must like them (40 is friends) |
| `request` | with a request | `{"promise": a kind of promise, "arg": "other", "tag" or ""}`, the term the promise takes |
| `lead` | no | `{"skip_words": [a road's words not worth bringing up]}` |

## Writing them

- Write from what happened to them, not what the game needs. The request, confession or lead is said as a thing they want or know, plainly.
- The lines are shared by anyone the kind fits, so word no feeling for them ("I keep going over it."). Say what they want, or what they did.
- Test every blank with a short name, a long one and a plural skill ("weapons", "locks and devices").
- No dashes and no italics; run the wording check on the lines.

## What checks it

`GameData.validate()` (`Minds.validate`): the kinds' fields, event types and parts, the request's promise and term, each scene's outcome, line counts, speakers, answers, effects and blanks, and that no line has a dash.
