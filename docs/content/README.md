# Adding content

Everything the game is about lives in `data/` as JSON. Adding a quest, a
place or a person is adding a file; no code changes. This folder has a blank
record and a field list for each kind.

| To add | Copy the blank from | Put it in |
| --- | --- | --- |
| A quest | [quest.md](quest.md) | `data/quests/` |
| A place | [place.md](place.md) | `data/places/` |
| A townsperson | [townsperson.md](townsperson.md) | `data/townsfolk/` |
| A household the town is filled with | [household.md](household.md) | `data/town/households.json` |
| Something to do with free time in town | [activity.md](activity.md) | `data/town/activities.json` |
| An adventurer | [adventurer.md](adventurer.md) | `data/cast/` |
| A member of staff | [staff.md](staff.md) | `data/staff/` |
| An event type | [event.md](event.md) | `data/events/` |
| A lesson of the tutorial week | [lesson.md](lesson.md) | `data/onboarding/lessons/` |
| A fallback of the tutorial week | [fallback.md](fallback.md) | `data/onboarding/fallbacks/` |
| A road | [road.md](road.md) | `data/roads/` |
| A creature in the bestiary | [creature.md](creature.md) | `data/bestiary/` |
| A peril in the book of perils | [peril.md](peril.md) | `data/perils/` |
| The region map (made in the Region Map Maker, not by hand) | [region-map.md](region-map.md) | `data/region/map.json` |
| Something that follows a party home | [return_trouble.md](return_trouble.md) | `data/return_trouble.json` |
| A monster remedy | [remedy.md](remedy.md) | `data/remedies/` |
| The clerk's replies to what is on someone's mind | [reply.md](reply.md) | `data/replies/` |
| How the clerk words a lead | [lead.md](lead.md) | `data/leads/` |
| How someone takes news, and the earlier job they tie it to | [stance.md](stance.md) | `data/stances/` |
| A shared voice for stance lines | [voice.md](voice.md) | `data/voices/` |
| The plain sentence that says what happened | [fact.md](fact.md) | `data/facts/` |
| A way people misremember | [misremembering.md](misremembering.md) | `data/misremembering/` |
| What the clerk sees two people at a table do | [glimpse.md](glimpse.md) | `data/glimpses/` |
| A lasting change in one of the cast | [turn.md](turn.md) | `data/turns/` |
| A question someone asks the clerk | [question.md](question.md) | `data/questions/` |
| Something on someone's mind: a kind of event, and its scenes | [mind.md](mind.md) | `data/minds/` |
| The villain | [villain.md](villain.md) | `data/villains/` |
| A plot, and its facts | [plot.md](plot.md) | `data/plots/<id>/plot.json`, `facts.json` |
| A beat of a plot | [beat.md](beat.md) | `data/plots/<id>/beats/` |
| A ripple of a plot | [ripple.md](ripple.md) | `data/plots/<id>/ripples/` |
| A plot's finale | [finale.md](finale.md) | `data/plots/<id>/finale.json` |

How plots fit together, and how to read one exported from the Campaign
Workbench, is in [writing-a-plot.md](writing-a-plot.md).

## The rules

1. **One record per file, named by its id.** `hal_dray.json` holds the record
   whose `id` is `hal_dray`. The game checks this.
2. **JSON has no comments.** The field lists here are the comments. Keep
   notes for other writers in a record's `about`.
3. **Code never names a person, a place or a quest.** If someone needs a
   rule of their own, it goes on a record:
   - a member of staff reacts to something: a `reactions` entry on their
     record (see [staff.md](staff.md));
   - a member of staff does a job: the `posts` on their record;
   - an adventurer's story: a beat on their sheet.
   `tests/test_no_content_ids.gd` fails if an id or a name from `data/`
   turns up in `sim/` or `ui/`.
4. **Swapping a member of staff is moving their posts.** Give the new record
   the old one's `posts`; nothing else names them.

## Checking your work

The game checks all content when it starts and says what is wrong in plain
words. To check without starting it, from the project folder:

```
godot --headless -d -s addons/gut/gut_cmdln.gd --path . -gselect=test_data.gd
godot --headless -d -s addons/gut/gut_cmdln.gd --path . -gselect=test_no_content_ids.gd
```

A changed or added quest, adventurer or member of staff changes how the
recorded campaigns play out, so the golden master is recorded again
(`tools/record_golden.gd`) and the commit says why.
