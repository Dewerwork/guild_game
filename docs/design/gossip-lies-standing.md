# Gossip, lies and standing: design

This document turns the requirements for gossip (GOS-1 to GOS-14) and honesty (HON-1 to HON-10) in `conversation-system-requirements.md` into rules that can be built, and adds the clerk's reputation, the clerk's career and the guild's standing in town. It is a design: no code is changed by it.

**Decided by David for this design:**

- Standing covers three things: the clerk's reputation, the clerk's career, and the guild's standing in town.
- Lie catching is built and switched by the clerk's rank. Until promotions arrive in play, the starting rank is a tuning value.
- The player meets gossip in talk and by overhearing. There is no new screen.
- A promotion is earned at a monthly review of quota, deaths under the clerk's signature, profit, and reputation in the hall.
- The guild's standing changes the work offered and how tradespeople deal.
- Being caught with a rumour is mild: a small loss that fades. This amends GOS-12 (section 2.5).

Every number here is a first draft. They are gathered in section 8.

## 0. What it is built on

All of this exists after architecture phase 5:

| Piece | Where | Used here for |
|---|---|---|
| Beliefs | `sim/beliefs.gd` | A rumour is a belief row: who knows, which event, how, from whom, when, and any soft facts as they have them, with the truth beside. |
| Hard and soft facts | `soft_facts` on each record in `data/events/` | What gossip and lies may change. `Beliefs.add` already refuses anything else. |
| Unreal events | `Beliefs.add_unreal` | A lie, and a rumour the clerk invents. |
| What the clerk knows | `sim/clerk_knowledge.gd` | What the clerk can pass on, and the files the clerk can correct a rumour with. |
| Hall tables | `sim/hall_life.gd` | Where people meet each day. Gossip passes between people at one table. |
| The line bank | `sim/line_bank.gd`, `data/lines/` | The words for all of it. |
| Spirits | `Person.shift` | Every effect on loyalty, morale, trust and liking. |

One rule runs through the whole design, and is the existing hidden-information rule (CON-3): **what the player is offered depends only on what the clerk knows; what other people say may depend on hidden truth.**

## 1. How news travels

### 1.1 What a rumour is

A rumour is a belief about an event, held by someone who was not there. In the code it is one row in `Beliefs`, with `how` set to `gossip` and `from` set to whoever told them. The chain of tellers (GOS-2) is read by following `from` back, row by row, to someone who was there or to the clerk.

There is no separate rumour store. Hall news (today's `hearsay` rows) is the first link of many chains.

**What can be told:**

| Kind | The event behind it | Example |
|---|---|---|
| Something that happened | Any event in the Journal that is tellable (below) | "Bram froze on the Mill Road job." |
| A relationship | `courting`, `became_couple`, `broke_up`, `relation_changed` | "Linna and Hob are walking out." |
| An opinion of the clerk | An event the clerk had a part in (section 3) | "The clerk filed Isaura below what she is." |
| A secret | A backstory fact its owner has told someone | "Garrick left the army under a cloud." |

Secrets wait for the second build step. A backstory event's id can differ from one game to the next, so a rumour about one is kept by whose it is and the fact's id, never by the event's id.

**Tellable** is a new mark on each event type's record: `tellable: true`, with a `juice` from 1 to 5. Paperwork such as `sent_to_room` and `attribute_tested` is not tellable. A death, a wedding, a rescue, a quarrel and a broken promise are. A tellable type must name whom the news is about (`witness_subject`), so that how much the listener cares can be measured.

### 1.2 Second-hand is never read as first-hand

Someone told of an event forms a memory of it, and that memory must never be mistaken for having been there. This one rule covers every place a memory is read.

- **A heard memory is marked:** `via: "heard"`, beside today's `lived` and `saw`, with the part `heard_of`.
- **The event as they believe it:** one function gives the true event with the person's own belief laid over its soft facts. Every reader of a heard memory uses it. None reads the true event's soft facts.

| Where a memory is read | With a heard memory |
|---|---|
| Opening a chat with something on their mind | Never. Second-hand news comes up only under "What's the talk?", worded as a rumour. |
| Wording a memory in talk | The believed event, in a rumour line with its source; never a line written for someone who was there. |
| Grievances that start arguments | Never. Second-hand news of someone pressing on, a break-up or jealousy is not a grievance. |
| How much they care | Measured against the people the news is about, by the type's `witness_subject`. |
| The pull on morale | As any memory: by its valence and strength. |

### 1.3 When it passes

Once a day, in the hall, for each pair at a table, before the pair's exchange for the day is drawn. Later, when the Town has places where people meet, the same step runs for each place.

A rumour with juice 4 or more that passes becomes the pair's exchange for the day (section 1.7), unless one of them makes a courtship approach, which still comes first. Otherwise their exchange is the one drawn as usual.

**Limits, which also keep it cheap:**

- Each person passes on at most `gossip.tells_per_day` rumours a day (draft 2).
- A person tells only what they remember: an unfaded memory of something they lived, saw or heard of. A memory that has faded is no longer passed on, so no separate rule for stale news is needed.
- Nobody is told what they already know.

Gossip draws on a generator of its own, and every pair still makes its usual draws even when a rumour takes the exchange's place. So with gossip switched off the hall is exactly what it was. With it on, later exchanges can differ, and should: gossip moves feelings, and feelings decide what a pair does.

### 1.4 Whether it passes (GOS-3)

For a teller, a listener and a rumour, a score is worked out and compared with a roll.

| Part | Raises the chance | Draft weight |
|---|---|---|
| Bond | The teller's liking of the listener | up to +30 |
| Sociable | The teller's sociability | up to +20 |
| Discreet | The teller's discipline lowers it | up to -20 |
| Juice | The event type's `juice` | +8 a point |
| Size | The event's size, as the teller believes it | +4 a point |
| Fresh | The teller's memory of it, by how little it has faded | up to +15 |
| Close to home | It is about someone both know, or about the listener's friend, rival or partner | +15 |
| About the listener | Bad news is not said to the face of the one it is about | never, unless they are friends |

Base chance `gossip.base_percent` (draft 10). The total is capped between 0 and 85.

A teller picks, from what they remember and the listener does not know, the rumours with the highest scores, up to their daily limit.

### 1.5 How it changes (GOS-4)

When a rumour is passed on, the listener's row copies the teller's `changes`, and then may drift. Only the facts the event's type marks soft can drift. Hard facts (that it happened, who was there, a death, paperwork, the terms of a promise) are copied as they are; the store refuses anything else.

A teller who was there tells it as it was, unless they have a reason to lie about it (section 4). Drift only happens on a retelling.

| Drift | What it does | Chance per telling (draft) |
|---|---|---|
| Exaggeration | The believed size goes up by one, to 5 at most. A soft fact that is a scale moves one step up it. | 15%, +10% if the teller is undisciplined |
| Wrong reason | A soft `reason` is replaced by another from that type's list of reasons. | 10% |
| Wrong person | The blame for a hurt or a death on a job moves to another of the party. | 5%, +10% if the teller holds a grudge against the new target |

**Two things the records must say for this to work:**

- **Scales.** An event type lists which of its facts are scales, and their steps in order: `"scales": {"condition": ["Hurt", "Badly hurt"]}`. Exaggeration moves only size and facts with a scale.
- **Blame.** Nothing records blame today. A hurt or a death on a job gains a soft fact, `blame`, written when it happens: whoever pressed on, when the party pressed on and it went badly; otherwise nobody. Drift may move it, or give it to someone when there was none, only among the party's survivors. It never reaches someone who was not on the job. A hurt or a death in town carries no blame. Who pressed on is not soft: it is a part in `pressed_on`, and parts are hard.

Lists of reasons are needed only on tellable types that mark a reason soft.

### 1.6 What hearing it does (GOS-5, GOS-6)

| Effect | Rule | Draft |
|---|---|---|
| Sharing lifts both | Teller and listener each gain morale, and a little liking for each other, once a day per pair. This is the only lift, whether or not the rumour is also the pair's exchange for the day. | morale +1, liking +1 |
| The news itself | The listener forms a heard memory (section 1.2). How it feels is the type's own `heard_of` appraisal, scaled by how much they like the people it is about. | per type |
| How they feel about the people in it | Only the type's rules written for onlookers apply (from `saw` or `in_hall`), at `gossip.feelings_percent`, using the believed facts. A listener is not treated as having been on the job. Rules for the whole hall do not apply either: they already moved everyone in town when it happened. | 50% |
| Loyalty | News of how the guild treated someone moves the listener by the reputation rules in section 3. | see section 3 |

Each tellable type's `heard_of` appraisal is the one place that says how strongly second-hand news lands. There is no second scaling of the memory.

### 1.7 What the player sees (GOS-10)

- **A new topic in the chat: "What's the talk?"** (`talk`). The person tells one rumour they remember that they would tell the clerk, chosen by the same score with the clerk as listener, using their trust in and liking of the clerk for the bond. They leave out only what they themselves have already told the clerk. Something the clerk has on file, or has heard from someone else, is still told: that is how a rumour comes to sit beside the file's version.
- **They say where it came from.** The line names the teller: "Hob says Bram froze on the Mill Road job." Someone who was there says so: "I was there. He froze."
- **The clerk now knows it.** The clerk gets a belief row with `how: gossip` and `from` the speaker, and a knowledge entry, so it appears in recall and can be asked about under "person".
- **Overheard talk.** A new hall exchange, `gossip`, joins the nine. Its two parts are `teller` and `listener`. When the clerk overhears it, its lines carry the rumour, and the clerk learns it as from the teller.
- **Nothing marks a rumour true or false.** The clerk's own files are the only check. A rumour that contradicts something on file shows the two side by side in recall.

Nothing here reads hidden truth for what is offered: the topic is offered to everyone; what they say depends on what they believe.

## 2. The clerk's part (GOS-8 to GOS-14)

All of it happens in the chat, with choices built from what the clerk knows.

### 2.1 Passing on

Under the "talk" topic the clerk gets "I heard something" and picks from the rumours and events the clerk knows that are tellable. The listener gets a belief row with `from: clerk`. Whether they pass it on is the usual score; the clerk's word counts as a teller with bond equal to the listener's trust in the clerk.

### 2.2 Starting one

The same choice, for something the clerk knows first-hand from the files: a filing, an exam result, a condition on file, what a party said at its debrief. Telling what is on someone's file is a breach if the fact is private: a known condition or a confided backstory fact. This is where secrets begin to travel: a rumour about a backstory fact is kept by whose it is and the fact's id. The one it is about loses trust if it is traced (section 2.5).

### 2.3 Inventing (GOS-11)

Nothing is typed, so an invention is built from parts, in three picks:

1. **About whom:** someone on the roster or staff.
2. **What:** one of a short list of inventions, each a template tied to an event type: was seen drinking before a job (`hurt`-adjacent, blame), is leaving for another guild (`left_guild`), froze on a job (`pressed_on`), is walking out with someone (`courting`), did well and was not thanked (favourable), carried the party home (favourable).
3. **With or on what:** a person or a quest from what the clerk knows, where the template needs one.

It is kept as an unreal event, `stands_for: 0`, and the listener's belief points at it with `from: clerk`. From there it travels and drifts like any other.

The list of inventions is content (`data/talk/inventions.json`), with the wording for telling and retelling each. First draft: eight, four unkind and four favourable.

### 2.4 Quashing (GOS-9)

When someone tells the clerk a rumour, or the clerk raises one they know the person holds, three answers are offered:

| Answer | Works when | If it works | If it fails |
|---|---|---|---|
| Deny it | Their trust in the clerk is at least `gossip.deny_trust_at` (draft 55), less 5 for each other person they heard it from | They stop believing it and stop passing it on | Nothing; a second failed denial of the same rumour costs 1 trust |
| Correct it from the files | The clerk has a file record that contradicts it: an exam on file, a debrief sheet, a filing, a condition | Their belief is replaced by the file's version, with `from: clerk`; they pass on the correction | Not offered without a record |
| Ask them to drop it | Their liking of the clerk is at least `gossip.drop_liking_at` (draft 50), and they are not undisciplined | They keep believing it but stop passing it on | They pass it on once more, with "the clerk doesn't want this said" |

Quashing works on one person at a time. How far a rumour has spread is why it is hard, with no extra rule: there are more people to reach, and each denial is weaker the more sources they have.

### 2.5 Being caught (GOS-12 to GOS-14, amended)

**The test (GOS-13).** A person catches the clerk when all three hold:

1. They hold a belief whose chain of tellers leads back to `clerk`.
2. They have direct knowledge that contradicts it: they were at the true event, or it is an unreal event about themselves or about something they were at.
3. The chain is short enough to follow: at most `gossip.trace_links` tellers (draft 3). Each teller in the chain must still be on the roster or staff.

It is checked when the rumour reaches them. Being caught writes an event, `clerk_caught`, with the catcher and the person it was about. It is tellable, with high juice, so word of it spreads as gossip and reaches people at different times.

**The cost, as amended.** GOS-12 says everyone who learns of it "loses morale, loyalty, or both". David has chosen mild, so:

| Who | Effect (draft) | Fades? |
|---|---|---|
| The one it was about, if it was unkind | trust -6, liking -4, loyalty -2 | Trust and liking come back at 1 a week; loyalty does not |
| The one it was about, if it favoured them | morale +3 | |
| Anyone else who learns the clerk was caught | trust -2 | Comes back at 1 a week |
| Anyone else, if it favoured its subject | 20% chance of morale +1 | |
| The clerk's next review | One mark against, however many learn of it (section 5) | Cleared at that review |

Morale and loyalty are not touched for bystanders. The loss of trust is personal to the clerk, apart from loyalty to the guild (GOS-14).

**How a loss fades.** Nothing in the game today brings trust or liking back by itself: only morale drifts. So a fading loss is new: each is kept on the person as an amount still owed back, and one point returns each week until it is repaid. It is used only for these losses.

Telling a private fact from someone's file (section 2.2) is caught by the same test with one change: the person it is about always has direct knowledge.

## 3. The clerk's reputation (GOS-7)

### 3.1 What it is

Each person's view of the clerk is a total over what they know the clerk has done: events they were at, and beliefs they hold, where the clerk played a part. It is worked out from the Journal and the belief store, never stored as truth, and kept up to date as beliefs are added.

Each event type that the clerk has a part in gains a `reputation` entry on its record: how it counts for the person it happened to (`own`) and for anyone else who knows of it (`others`).

| What the clerk did | Own | Others | Notes |
|---|---|---|---|
| Filed someone below their claim, unexplained | -4 | -1 | Explained: -1, 0 |
| Filed someone at or above their claim | +2 | 0 | |
| Kept a promise | +4 | +1 | |
| Broke a promise | -8 | -3 | |
| Sent a party on a job that killed someone | -6 to each survivor | -2 | Doubled if the clerk's rating was below the true rank and that is known |
| Signed someone fit over the infirmary's advice, and it went badly | -6 | -2 | |
| Turned down a request for work without a reason | -2 | 0 | |
| Carried someone's pay home, saw to their kit | +2 | 0 | |
| Was caught with an unkind rumour | section 2.5 | -2 | |
| Sat with someone in the infirmary | +3 | +1 | |

A rumour's version counts as the person believes it, so an exaggerated or false story moves reputation as much as a true one, until it is corrected.

Each entry fades with the memory or belief it comes from, by the usual half-lives. The total is capped at -50 to +50.

### 3.2 What it does

- **It moves trust and loyalty as it is learned.** The person an event happened to already reacts to it (the existing reactions). What is new is everyone else: when someone comes to know of something the clerk did, by seeing it or by hearing of it, their trust in the clerk moves by the entry's `others` value, and their loyalty by `reputation.loyalty_percent` of that (draft 50%). It happens once per person and event. If the belief is later corrected or dropped, the move is undone. So a clerk's name travels with the gossip, and a false story costs trust until it is put right.
- **What people say.** Greetings and asides gain conditions on the view: warm, wary or cold. A person with a cold view may refuse the "talk" topic.
- **The review.** The average view across the roster and staff is one of the four things the monthly review weighs (section 5).

### 3.3 What the player sees

Never a number. The clerk learns their reputation from greetings, from asides, and from what comes back under "What's the talk?" when the rumour is about the clerk. People say it to the clerk's face only if their trust is high or their discipline low.

## 4. Lies, dodges and holding back (HON-1 to HON-10)

### 4.1 The choice

Whenever someone is asked something, the answer is one of four: the truth, holding back (saying less), a dodge (changing the subject), or a lie. Most questions get the truth. The choice is only made where there is something to protect.

**What can be protected:**

| Matter | What a lie or dodge covers |
|---|---|
| A guarded or secret backstory fact | That it happened, or its details |
| A hidden condition | That they are hurt |
| How a quest went | Their own part, a friend's, a hazard, worn loot (today's debrief shading) |
| A relationship | That they are courting, that they have fallen out |
| Something they did | Blame for a death, pressing on, a broken rule |

**The score.** A pressure to conceal is worked out, and a pull to tell, and the answer follows from the two:

| Raises concealment | Draft | Raises telling | Draft |
|---|---|---|---|
| Privacy of the matter: guarded +20, secret +40 | | Trust in the clerk | up to +40 |
| What they stand to lose (being barred, shame, a friend's standing) | +10 to +30 | Loyalty to the guild | up to +15 |
| The clerk pressed, and they dislike being pressed | +10 | A warm approach | +10 |
| Low patience left | +10 | A businesslike approach, for matters of work | +10 |

- **Tell** when telling is at least concealment.
- Otherwise, **what kind of concealment** depends on honesty: an honest person (at or above `temperament.honest_at`) holds back or dodges and never lies. Anyone else lies when the gap is large (draft 20 or more) or when holding back would give it away (a direct yes-or-no question), and dodges otherwise.

HON-3 falls out of this: as trust and loyalty rise, telling overtakes concealment for deeper matters.

### 4.2 Keeping the story straight (HON-4)

A lie is an unreal event in the belief store, standing for the true event, with the liar as its first believer-teller. Three things follow:

- **The same lie next time.** Asked again, the liar finds their own unreal event and repeats it. They do not make a new one.
- **It travels.** The clerk, and anyone else told, holds a belief pointing at the unreal event. It can be passed on as gossip and drift.
- **The truth is always beside it,** for the inspector and for contradiction.

### 4.3 Contradictions

The clerk catches a lie without any rank when two things the clerk knows disagree:

- **Another account.** Someone else who was there tells it differently. Recall shows both, with who said each.
- **The files.** An exam on file, a debrief sheet, a condition on file, a filing.

When the clerk holds a contradiction, a choice appears in the chat with that person: "That's not what I heard" (naming the source, which costs the source's trust if they find out) or "The file says otherwise". The person then tells the truth, or holds to the lie. If they hold to a lie the files contradict, the clerk stops taking their word: from then on, the clerk's corrections of any rumour that person started always work.

### 4.4 Catching by rank (HON-5 to HON-9)

No dice. A deliberate lie is caught when the clerk's read score is at least the liar's charisma.

| Clerk's rank | Read score | What a caught lie shows |
|---|---|---|
| 0, as the game starts | none | Nothing |
| 1 | 12 | An aside after the line: "(They look shifty.)" |
| 2 | 14 | The aside |
| 3 | 15 | The aside |
| 4, just below director | 17 | The lie itself in italics |
| 5, director | 18 | Italics; catches everyone |

- Only outright lies are marked. Dodges, holding back, honest mistakes, misremembering and a rumour that drifted are never marked (HON-7, HON-10). So the absence of a sign is never proof.
- The read scores and the ranks at which the aside and italics arrive are tuning values. `clerk.start_rank` already exists; setting it tries each step before promotions are in play.
- The scramble test must still pass: a mark depends on the liar's charisma, which is hidden. That is allowed because it is how a person speaks, not what the player is offered; the test's list of hidden fields that may show gains this one entry, with the reason.

### 4.5 What moves over

Today's debrief shading (`DebriefTalk.shade`, `claimed_wear`, the hazard left out) is this system's first user. It already records a belief with the truth beside it. It moves to the shared choice in 4.1, with numbers chosen so the three behave as they do now. The golden master's traces are the check.

## 5. The clerk's career

### 5.1 Ranks

| Rank | Title (draft) | May examine | Read score | Quota a week | Commission |
|---|---|---|---|---|---|
| 0 | Junior clerk | F to D | none | 3 | as now |
| 1 | Clerk | F to C | 12 | 3 | +1 point |
| 2 | Senior clerk | F to C | 14 | 4 | +1 point |
| 3 | Chief clerk | F to B | 15 | 4 | +2 points |
| 4 | Deputy director | F to A | 17 | 5 | +2 points |
| 5 | Director | all | 18 | 5 | +3 points |

`exams.clerk_authority` already reads the clerk's rank. The quota and commission columns are new tuning by rank.

### 5.2 The monthly review

At the month's end, with the month's summary. Four parts, each scored good, fair or poor:

| Part | Good | Poor | From |
|---|---|---|---|
| Quota | Met in 3 or more of the month's 4 weeks | Met in 1 or none | The week summaries |
| Deaths | None under the clerk's signature on work rated below its true rank; at most 1 otherwise | 2 or more on under-rated work, or 4 or more in all | The Journal and the inquiry record |
| Profit | The desk ended the month above where it began | It ended in arrears | Money |
| Reputation | The average view of the clerk across roster and staff is +5 or more | -5 or less | Section 3 |

A mark against (caught with a rumour, section 2.5) turns one fair into a poor.

**The result:**

| Review | When |
|---|---|
| Good | No poors and at least two goods |
| Poor | Two or more poors |
| Fair | Anything else |

- **A promotion** after `career.goods_to_rise` good reviews (draft 2) since the last change of rank, not necessarily in a row.
- **A warning** after a poor review. Two warnings standing is a formal notice; a third is dismissal, which ends the campaign. A good review clears one warning.

With six months in a campaign, a careful player reaches rank 2 or 3. The year-long campaign in the scale plan reaches rank 5.

### 5.3 Where it happens

On the month's summary notice for now, as a new section: the four parts with their marks in words, and the result. When the guild master's office is built (GMO-3) the review moves there.

### 5.4 Open questions, each with a default

| Question | Default |
|---|---|
| Does Hugh's Grey Book count toward promotions? | No. It is his private view. A staff member's view of the clerk already counts through reputation. |
| Do inquiries feed the review? | Yes, when inquiries are built: an upheld inquiry is a mark against. Until then the deaths part stands in. |
| Can a rank be lost? | No. Warnings and dismissal are the penalty. |
| The three backgrounds | Out of scope here; each would set a starting rank or a starting reputation. |

## 6. The guild's standing in town

**This section is on paper only.** The town has no people in play: `data/townsfolk/` is empty and clients are two fields on a quest. It cannot be built until the Town gives townspeople who hold beliefs and meet each other.

### 6.1 What it is

The town's view of the guild is a total over what townspeople and clients believe about it, worked out as the clerk's reputation is. One figure for the town, from -50 to +50, and one per district when districts exist.

### 6.2 What moves it

| What happened | Effect (draft) | Who knows first |
|---|---|---|
| A job done well | +2 | The client |
| A job failed or abandoned | -3 | The client |
| A death on a job | -1 | The client, and the dead person's ties |
| A bill of sale unpaid, or the desk in arrears | -2 a week | The tradesperson |
| A scandal: the clerk dismissed, a guild member in the stocks | -5 | The whole district |
| A member retires into town life | +1 | Their neighbours |

It spreads among townspeople by the gossip rules of section 1, in the places where they meet. Adventurers carry guild news into town in their downtime, and town news back.

### 6.3 What it does

- **The work offered.** Each morning's quests are drawn from the pool with weights by standing: a high standing favours better-paid and higher-ranked work, a low one the dregs. The number of slips a day moves by one at the extremes.
- **How tradespeople deal.** A tradesperson's own `standing` with the guild already sets prices and how they haggle (`sim/market.gd`). The town's view becomes where that standing settles each month.

### 6.4 What the Town must provide first

- Townspeople as people (`Townsperson` extending `Person`), with ties to adventurers and staff.
- Clients as townspeople, so a job's outcome is something a person knows.
- Places where townspeople and adventurers meet, with a daily step like the hall's.

## 7. Build order

Each is one PR, playable, and changes the game on purpose, so its golden masters are re-recorded in a commit that says so.

| # | PR | Done when |
|---|---|---|
| 1 | **Gossip between people.** `tellable`, `juice`, `scales` and blame on event types, heard memories and the rule that they are never read as first-hand, the daily telling step, drift, effects on the listener. The "What's the talk?" topic and the overheard `gossip` exchange. | In a replayed campaign with gossip switched on, people hold beliefs about events they were not at, with chains; a hard fact never differs along any chain; a heard memory is never worded from the true event; the clerk can hear a rumour and its source. |
| 2 | **The clerk's part.** Passing on, starting, inventing, quashing, and being caught. Secrets from backstory begin to travel. | Each of the three quashes works and fails by its rule; an invented rumour that reaches someone with direct knowledge writes `clerk_caught` once; the mild costs apply and fade. |
| 3 | **The clerk's reputation.** `reputation` on event types, the view per person, the move in trust and loyalty when someone learns of what the clerk did, and the lines that show it. | The view equals a sum recomputed from the Journal and beliefs in a test; a false rumour moves it and a correction moves it back. |
| 4 | **Lies, dodges and holding back.** The shared choice, lies as unreal events, contradictions, and catching by rank. Debrief shading moves onto it. | A liar repeats the same lie; a contradiction from the files is offered only when the clerk holds one; at each rank the right mark appears and never on a dodge. |
| 5 | **The career.** Ranks, what each changes, the monthly review, warnings and dismissal. | A scripted run of good months earns a rank; a run of poor months ends the campaign; the read score follows the rank. |
| 6 | **The guild's standing.** After the Town. | Section 6. |

PRs 1 to 3 are stage 3 of the conversation system's build order (ORD-2), and PR 4 is stage 4.

## 8. Numbers

All first drafts, to be tuned in play. They go in `data/tuning.json` under `gossip`, `reputation`, `honesty` and `career`.

| Key | Draft | Meaning |
|---|---|---|
| `gossip.tells_per_day` | 2 | Rumours one person passes on in a day |
| `gossip.base_percent` | 10 | Base chance a rumour is told |
| `gossip.feelings_percent` | 50 | How far an onlooker's rules move a listener's feelings |
| `gossip.exaggerate_percent` | 15 | Chance of exaggeration on a retelling |
| `gossip.wrong_reason_percent` | 10 | Chance the reason changes |
| `gossip.wrong_person_percent` | 5 | Chance blame moves to someone else who was there |
| `gossip.deny_trust_at` | 55 | Trust needed for a denial to work |
| `gossip.drop_liking_at` | 50 | Liking needed for "drop it" to work |
| `gossip.trace_links` | 3 | Longest chain that can be followed back to the desk |
| `gossip.caught.subject` | trust -6, liking -4, loyalty -2 | An unkind rumour's subject |
| `gossip.caught.others_trust` | -2 | Anyone else who learns of it |
| `reputation.cap` | 50 | Bounds of a person's view |
| `reputation.loyalty_percent` | 50 | The share of a move in trust that loyalty also moves |
| `gossip.caught.return_per_week` | 1 | How fast a fading loss comes back |
| `honesty.lie_gap` | 20 | Gap at which a dishonest person lies, not dodges |
| `clerk.read_scores` | none, 12, 14, 15, 17, 18 | By rank |
| `clerk.aside_from_rank`, `clerk.italics_from_rank` | 1, 4 | HON-6 |
| `career.goods_to_rise` | 2 | Good reviews for a promotion |
| `career.warnings_to_dismiss` | 3 | |

## 9. Content needed

| For | What | Rough count |
|---|---|---|
| Telling a rumour | A line per tellable event type and valence band, with a slot for the source, in `data/lines/generic.json` | 25 types x 3 |
| "I was there" | A first-hand variant for each | 25 |
| Drift | Wording for exaggerated, and for a changed reason | 10 |
| The overheard exchange | Generic `gossip` exchanges in each voice | 6 |
| The clerk's choices | Passing on, the three quashes and their answers | 15 |
| Inventions | Eight templates, each told and retold | 16 |
| Caught | What the catcher says; what others say on hearing | 6 |
| Reputation | Warm, wary and cold greetings and asides | 12 |
| Dodges and holding back | Per kind of matter | 15 |
| Lies | Mostly reuse the telling lines with false facts; a few denials | 8 |
| The aside | "(They look shifty.)" and variants | 4 |
| The review | Words for each part's mark and each result | 20 |
| Reasons | The lists drift can draw from, per event type | 8 lists |

Everything can ship as drafts marked `draft`, as the rest of the content does. The twelve cast members can have their own lines for any of it later.

## 10. Speed

Limits agreed for 100 people: a night under 100 ms on average and 250 ms at worst; `view()` under 16 ms. At the end of phase 5 they stood at 36.8 ms, 132.7 ms and 6.6 ms.

- **The telling step** is the only new daily cost. With 4 tables of 3 today, it is 12 pairs. At scale, with tables in proportion, about 100 pairs a day, each scoring the teller's unfaded memories against one listener. A person holds a few dozen. Estimate: 3 to 6 ms a day.
- **Reputation** is kept up to date as beliefs are added, not recomputed each day.
- **Beliefs grow.** About 150 hearsay rows in a two-month campaign today. With gossip, an estimate of 20 to 40 thousand rows over a year at scale, around 4 MB. Nothing is dropped at first. A faded memory is still told when the clerk asks, from its row, so dropping a row would turn a drifted story back into the true one. If the benchmark calls for it, only rows that changed nothing may go.
- The one benchmark at the end of the gossip PRs confirms or corrects these.

## 11. Tests

| Guard | What it proves |
|---|---|
| Hard facts along every chain | In a replayed campaign, every belief agrees with its event on every hard fact. |
| Chains end | Every `from` chain reaches someone who was there, or the clerk, or an unreal event's maker. |
| Deterministic | A replay gives the same beliefs in the same order. |
| Second-hand stays second-hand | A heard memory with a drifted fact is worded from the belief; changing the true event's soft fact changes nothing said. A heard memory never opens a chat and never makes a grievance. The scramble test cannot show this, so it has its own test. |
| The guards run with it on | The golden masters and the scramble test switch gossip on, so each guard above tests a campaign in which rumours really travel. |
| The scramble test | No hidden truth reaches the screen. A rumour's wording comes from the belief, never from the true event. The one allowed exception, the lie mark, is listed with its reason. |
| Offered from what the clerk knows | Every choice to pass on, correct or contradict is built from the clerk's knowledge and beliefs only. |
| Reputation is a total | The stored view equals the sum recomputed from the Journal and beliefs. |
| Marks only on lies | Across a campaign at each rank, a mark appears only on a line recorded as a deliberate lie, and never on a caught liar whose charisma is above the read score. |
| The review | Each part's mark follows its table. |

## 12. Requirements covered

| Requirement | Section |
|---|---|
| GOS-1 news travels | 1.3 |
| GOS-2 a rumour and its chain | 1.1 |
| GOS-3 whether it passes | 1.4 |
| GOS-4 it changes; hard facts never | 1.5 |
| GOS-5 sharing lifts morale; the news moves it | 1.6 |
| GOS-6 feelings about the people in it | 1.6 |
| GOS-7 the clerk's reputation | 3 |
| GOS-8 the clerk starts, passes on, quashes | 2.1, 2.2, 2.4 |
| GOS-9 three ways to quash | 2.4 |
| GOS-10 sources are named | 1.7 |
| GOS-11 the clerk invents | 2.3 |
| GOS-12 the cost of being caught | 2.5, amended to mild |
| GOS-13 how the clerk is caught | 2.5 |
| GOS-14 trust apart from loyalty | 2.5 |
| HON-1 lie, dodge or hold back | 4.1 |
| HON-2 what decides | 4.1 |
| HON-3 deeper matters open with trust | 4.1 |
| HON-4 a lie with its truth | 4.2, 4.3 |
| HON-5, HON-6 three steps by rank | 4.4 |
| HON-7 only deliberate lies | 4.4 |
| HON-8, HON-9 charisma against the read score | 4.4 |
| HON-10 dodges are not marked | 4.4 |
