# Dialog direction and migration plan (4 Dec 2026)

Status: direction agreed with David on 4 Dec 2026 (decisions in section 10); build briefs not yet written. Follows `claude/dialog-audit-2026-12-04.md` and the graded Sheet (https://claude.ai/artifact/Xtv7N6Cjb57W8gusPeocC7). Written from the experience the game should give, not from earlier requirements; where it departs from them, section 8 says so.

The design has two layers. The **core** (3.1 to 3.7) rations talk and ties questions to what the clerk knows. The **hybrid layer** (3.8 to 3.10) lets people talk about what has happened in the world and change over the year without every scene being scripted.

## 1. The experience

The same few people walk up to the same desk for a year. The game should reward the clerk who pays attention to them. So talk is rationed and specific: a person arrives with at most one thing on their mind, it is about something that really happened, and they do not say it again for a long while. What the clerk can ask grows out of what the clerk has learned. People react to the world in their own voice and are changed by what happens to them. Everything else is short and plain. The hall is mostly watched, and only sometimes heard.

## 2. A visit, before and after

Before (from a run):

> Wren: I came back from "Holloway House" badly hurt. I keep going over it.
> You: What do you make of Odo?
> Wren: I don't know Odo well enough to say.
> Wren: Odo and I have been through a thing or two. (Wren winces, sitting down.)
> You: Your account of "Ghouls in the Low Crypt", for the file?
> Wren: Can't say much about it now. It was last week. (Wren keeps a hand on the edge of the desk.)

After (same facts, mostly the same written lines):

> (Wren winces, sitting down.)
> Wren: I came back from "Holloway House" badly hurt. I keep going over it.
> You: [What happened out there?] / [Sit. Take your time.] / [say nothing]
> Wren: Odo got me out. It was close.
> *The question sheet now reads: "Odo brought you home." / "How are you keeping?" / "That's all."*
> You: Odo brought you home.
> Wren: Odo came to get me when it counted.
> *A follow-up appears: "And the two of you, now?"*

In the hall, before: "Did you hear? They've marked Wren dead. Just like that." / "Is that so."
After: *(Corvin leans across to Bryn and says something low. You catch Wren's name. Bryn puts his cup down.)* A new question appears on both their sheets: "I heard Wren's name at your table."

## 3. The parts

Terms used below: a **beat** is a short written exchange with clerk choices (the story scenes in each sheet's `arc` are already beats). A **lead** is a question the clerk has earned by learning something. The **index** is the second page of the question sheet, listing subjects the clerk can always raise. A **glimpse** is a line of narration about the hall. A **fragment** is a half-heard piece of gossip. A **stance** is the attitude a person takes to something that happened. A **turning point** is a lasting change in who someone is.

### 3.1 One thing on their mind
- Each visit opens with at most one beat: their strongest untold memory (today's opener), a story scene, a turning point, a request, or a question for the clerk.
- The clerk answers it: two or three replies plus saying nothing. "What happened?" leads into the answer lines already written for that quest, incident or person.
- If nothing is on their mind, they give a plain greeting.

### 3.2 Questions come from what the clerk knows
- The sheet shows a short list: one standing question ("How are you keeping?"), then leads, then "That's all."
- A lead is made from something in the clerk's knowledge that touches this person and has not been asked about: a debrief line, a report, something on file, something seen or overheard.
- Asking spends the lead.
- The index, on the second page, lists the subjects the clerk can always raise with this person. It stays, and is to be grown into a proper feature later (decision 3). Today it holds jobs and people. Candidates to add: places, townsfolk, their kit, the guild and its staff, and rumours the clerk holds. Each entry should show whether there is anything new since it was last asked.

### 3.3 One answer, then follow-ups
- A question gets one line, the most specific that fits. The other pieces the game stitches on today (what they are to each other, a shared memory, who they would not work with) become follow-ups the clerk can choose: "Go on.", "Why?", "And the two of you?".
- A follow-up goes one level deeper. Guarded things sit on the deeper level, so interest is what reaches them. Tone still decides how the question lands and whether a guarded layer opens; no line needs three wordings.

### 3.4 Good lines are spent for a long gap; the rest is plain
- A character's own line, once heard, is spent for a long gap (decision 1). The gap doubles each time the line is heard again, up to two seasons. Starting gap: one season (84 days), so the gaps run 84 days, then 168, and a line can be heard at most three times in a year. The starting gap is a tuning value.
- A line never heard always beats one that has come back.
- Lines marked as repeatable (greetings, goodbyes) are outside this rule.
- When nothing is available, they say something short and plain ("Nothing's changed, clerk."), and the question drops off the sheet until something new happens.
- Shared lines are rewritten plain. A witty shared line is the one that sounds wrong the fourth time.
- A stage direction appears only when something about the person has changed since the last visit, and at most once per conversation.

### 3.5 The hall is watched more than heard
- Written pair scenes follow the same long-gap rule as lines (3.4) and get first call when their pair sits together.
- The 84 generic scenes are retired. In their place, glimpses: one line of narration built from who sat with whom and what passed between them ("Maren and Garrick share a table. Neither says much.").
- Hall gossip is always half-heard (decision 2), as fragments: who told whom, a name caught, and the listener's reaction as body language chosen from how they feel about the subject. A fragment puts a lead on both people's sheets.

### 3.6 They ask the clerk
- Now and then the beat is a question for the clerk: where the clerk is from, what the clerk thinks of a job, whether the clerk has eaten. The answer is remembered and can come back later.

### 3.7 Generated adventurers
- Their own greetings and goodbyes, their two facts, and two quirks each (a verbal habit and a pet subject). They use the same beats, leads and follow-ups.
- For reactions to the world they share stance lines by temperament (3.8), so they have more to say than plain filler. They still do not get the depth of the hand-written cast.

### 3.8 Reactions to the world: stances
The rule for everything in this layer: **the game supplies facts, the writing supplies feelings.** The game picks the topic and the attitude and fills in names, jobs and places. It never builds a sentence and never words an emotion.

- Lines are written per stance, not per kind of event. There are dozens of event kinds and only a handful of attitudes: worry, envy, pride, guilt, relief, told-you-so, grief for someone close, grief at a distance, and a few more.
- The game works out a person's stance on an event from the event, how they stand with the people in it, and their temperament. It already judges whether each memory is good or bad for that person; stance extends that.
- What is said: the fact, stated plainly ("Wren came back from Holloway House on a litter."), then the character's stance line in their own voice (Maren, on a loss: "I count heads every morning. One short isn't a number I get used to.").
- About 15 stance lines per hand-written character cover whatever the world produces. Two people can take the same event differently.
- A neutral stance is not spoken. One thing per visit still holds (3.1), and stance lines follow the long-gap rule (3.4).
- Stance lines are written to follow a plain statement of fact, and never restate it.

### 3.9 Turning points
- Each hand-written character has three or four possible turning points: hardening, opening up, losing their nerve, taking on a pupil, and so on, chosen to suit them.
- Each has conditions on what has happened to the person, one written beat that plays when it occurs, and a small set of lines that replace some of their existing ones afterwards.
- Which turning points happen, and in what order, depends on the run. The year's story is assembled from written pieces rather than played in a fixed order.
- A turning point is rare: at most one per person per season.

### 3.10 Linking events
- When a new event shares a person, place or kind of job with one they remember, a person can tie the two together: "Same as the Holloway job."
- A few written link lines per character, with the earlier event's name filled in by the game.

## 4. What is reused and what is new

| Part | Already there | New |
|---|---|---|
| 3.1 Beats | Story beat format and runner (`sim/story.gd`, `data/dialog/story.json`); opener choice (`HallTalk.opener_memory`); 462 opener lines; 67 story beats | Clerk replies for memory openers, by kind of event; a route from "What happened?" into existing answer lines |
| 3.2 Leads and the index | `ClerkKnowledge` entries with how each was learned; `known_quests_of`, `known_people_of`; the question sheet UI | A lead builder; wordings per kind of knowledge; "asked about" tracking; the index page with a "new since asked" mark and more kinds of subject |
| 3.3 Follow-ups | The pieces `_person`, `_work` and `_quest` already compute; Honesty's open/guarded/secret levels | Hold the extra pieces back as follow-ups; show them on the sheet after an answer |
| 3.4 Spending | The "heard" record and the 7-day rule in `LineBank.choose` and `ExchangeBank.choose` | A per-line gap that starts at one season and doubles to two; a count of times heard; plain "nothing new" lines; aside rule |
| 3.5 Hall | `HallLife` seating and interactions; 93 pair scenes for 25 pairs; `ExchangeBank` | Pair-scene priority; glimpse lines; fragments with reactions; leads from fragments |
| 3.6 Asking the clerk | Beat format; knowledge and gossip about the clerk | A small bank of questions and a record of the clerk's answers |
| 3.8 Stances | The event log; each person's memories with a good-or-bad value; the six temperament traits and the rules in `data/memory/appraisal.json`; relations between people | A stance picker; plain fact sentences per kind of event; stance lines per character and per temperament |
| 3.9 Turning points | Story beats and their conditions; the `milestones` slot on each sheet; voice lines that a milestone can change | Turning-point definitions, conditions and replacement lines; the one-per-season limit |
| 3.10 Links | Memories tagged with people, places and jobs | A link picker; link lines |

## 5. Migration, in stages

Each stage leaves the game playable. After each, replay the same eight campaigns and regrade the affected categories on the Sheet.

**Stage 0. A measuring stick.** Add the transcript dump tool to `tools/`, and a second test player that chats on every visit and follows every lead, so "lines heard" reflects a curious player and shows when each character runs out of fresh lines.

**Stage 1. Stop the worst lines (small code, some data).**
- Hall gossip becomes fragments (plain narration for now, leads come in stage 3).
- One line per answer for people and work questions; the work answer matches the question asked.
- Stage directions only on a change, once per conversation.
- "It's gone hazy" only for memories that are really old, and never to a pressing question.
- The kit offer names the actual fix ("lessons", not "seeing to").
- Fix first-person rumour lines told as news, and take result words ("retreat", "triumph") out of the clerk's mouth.
- Generated adventurers get their own injury lines.
- Expected: overheard gossip, stage directions, kit and pay, and the worst of the people answers.

**Stage 2. One thing on their mind.** Openers become beats with replies. Story scenes, requests and memory openers share one queue, one per visit.

**Stage 3. Leads, follow-ups and the index.** The question sheet is rebuilt around leads; follow-ups appear after answers; fragments and overheard scenes create leads. The jobs-and-people list moves to the index page with its "new since asked" mark.

**Stage 4. Stances and links.** The stance picker, the plain fact sentences, the first stance lines for the cast and the shared sets for generated adventurers, and link lines. This comes before long gaps so that people have something to say about the world when their own lines are spent.

**Stage 5. Long gaps, plain filler, the hall.** The doubling gap for lines and pair scenes, "nothing new" lines, pair-scene priority, glimpses, and the generic scenes retired.

**Stage 6. Turning points.** The definitions and conditions, then the beats and replacement lines, a few characters at a time.

**Stage 7. They ask the clerk.**

**Stage 8. Writing pass.** Use the curious player's report to see who runs dry and when, and write for those gaps first.

Stage 1 stands alone and is worth doing whatever else is decided. Stages 2 to 4 are the heart of the change. Stage 5 should not ship before them, or people will go quiet with nothing to replace the chatter.

## 6. Writing needed (rough)

| What | Rough size |
|---|---|
| Clerk replies to openers, by kind of event | about 40 lines |
| Lead wordings, by kind of knowledge | about 30 to 40 lines |
| Follow-up wordings | about 15 lines |
| Fragments and reactions | about 30 lines |
| Glimpses | about 40 lines |
| Plain "nothing new" and filler lines | about 30 lines |
| Plain fact sentences, by kind of event | about 60 lines |
| Stance lines for the cast | about 15 per character, 180 in all |
| Shared stance lines for generated adventurers, by temperament | about 60 lines |
| Link lines | about 3 per character, plus 10 shared |
| Turning points | 3 or 4 per character: about 40 beats and 300 replacement lines |
| Questions for the clerk | about 10 shared, plus 2 or 3 per cast member |
| Quirks for six generated adventurers | 12 short entries |
| Gap-filling for the cast | unknown until stage 8 measures it |

## 7. What is retired

- The 84 generic hall scenes and the three gossip wrappers ("Did you hear?", "You'll want to know this, whatever you think of me.").
- Rumour sentences spoken in the hall. Rumour lines told to the clerk stay, with the point-of-view fixes.
- The stitched multi-line answers.
- The automatic stage direction on every answer.
- The standing lists of every job and every person as the first page of questions (they move to the index page).
- Shared opener and rumour lines that word a feeling for anyone ("I keep going over it."), as stance lines replace them.

## 8. Where this departs from earlier decisions

- Generated adventurers no longer get the same depth as the hand-written cast.
- Overheard hall talk is mostly narration, with far fewer spoken lines.
- A small-talk line no longer comes round weekly; a character line is spent for a season, then two.
- "People ask about the clerk" moves forward from the last stage of the old plan.

## 9. Risks

- **Running dry.** Long gaps mean a much-visited character can run out of fresh lines before the old ones return. Stances help, because new events keep giving them something to react to. Stage 0's curious player is there to show how soon it happens.
- **Stitching again.** A fact followed by a stance line is two pieces joined, which is how the current answers went wrong. The guard is the rule in 3.8: the fact never carries feeling, and the stance line never restates the fact.
- **Sameness.** Fifteen stance lines per person will start to feel familiar. More kinds of situation help more than more wordings; turning points replace part of the set over the year.
- **Fewer words on screen.** The simulation shows through who turns up and what is on their mind. If the hall feels empty, glimpses are the dial to turn up.
- **Leads need knowledge.** A clerk who never debriefs or listens gets a thin sheet. That is the intended reward structure, but the first week needs enough leads from sign-up and the file to teach it.

## 10. Decisions (David, 4 Dec 2026)

1. **Spent lines.** A heard line is spent for a long gap, and the gap doubles each time it is heard again, to a maximum of two seasons. Starting gap set at one season for now (a tuning value).
2. **Hall gossip** stays half-heard.
3. **The list of jobs and people** stays as the second page of the question sheet, to be grown into a proper feature later.
4. **Hybrid layer adopted:** stances, turning points and linked events on top of the core. Longer written scenes for whole situations were discussed and not taken up. No language model writes lines while the game runs.

Still open: whether stances or turning points get written first (the plan above puts stances first); whether the starting gap should be shorter than a season; and how the index grows.
