# Conversation and Social Simulation: Requirements

Draft 4, 30 November 2026. Built from five rounds of questions with David.

Each requirement is marked:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

Requirement numbers are stable between drafts; new ones are added at the end of each section. Section 16 lists any open questions.

---

## 1. Purpose

Replace the three-choice hall chat with a conversation system that draws on who each person was before the game, what has happened to them since, what they like and dislike, and how they feel about everyone else. Dialog is the window onto a small social simulation of the guild and the town. The player never sees a relationship number or a truth flag: they learn about people by talking, listening and watching, and by keeping good files.

## 2. Constraints carried over from the existing game

- **CON-1 [D]** No AI model runs while the game is played. All speech comes from rules, templates and grammars.
- **CON-2 [P]** The game stays deterministic. The same seed and the same actions give the same words. Anything the player types is recorded as an action so a replay reproduces it.
- **CON-3 [P]** The hidden-information rule stays. What the player is offered may depend only on what the clerk knows. Only what other people say may depend on hidden state.
- **CON-4 [D]** Talking costs no time. Stamping paperwork is still what moves the clock.
- **CON-5 [D]** Adventurers keep maximum agency. The player advises and decides paperwork; people choose for themselves.
- **CON-6 [D]** Tone: play stays cozy, while what happens to people can be harsh and tragic.
- **CON-7 [P]** Content stays in data files that the game validates on start and in tests, as the dialog graphs are today.

## 3. People

- **PPL-1 [D]** One model describes everyone: the twelve hand-written adventurers, generated adventurers, and the townsfolk. Hand-written characters get curated scenes on top of it.
- **PPL-2 [P]** The same model also covers tradespeople, clients and families, and the clerk as someone others hold opinions and memories about.
- **PPL-3 [P]** Backstory is stored as facts the game can query, not only prose. A fact records its kind (origin, family, trade, formative event, loss, debt, secret), who and where it concerns, when it happened, how the person feels about it, and how private it is (open, guarded, secret). The prose sheets in `docs/cast/` remain the writers' reference.
- **PPL-4 [D]** Generated adventurers get histories assembled from the same kinds of facts, consistent with their class, people and age.
- **PPL-5 [P]** The six temperament scores already on every sheet (courage, honesty, ambition, discipline, empathy, sociability) drive how a person feels about events, whether they lie, how much they gossip, how long they will talk, and what they do with free time.
- **PPL-6 [D]** Coworkers join the model fully, with memories, relationships and gossip. This replaces the earlier decision that they had personality only.
- **PPL-7 [D]** Every person has a sexual preference, which limits who they can be drawn to (see REL-9). The writers set it for hand-written characters; generated people and townsfolk are given one when they are made.
- **PPL-8 [D]** People ask about the clerk. The player defines the clerk's history, tastes and preference by answering as the questions come up, not on a form at the start. The answers are remembered and gossiped about like anyone's.
- **PPL-9 [P]** What the clerk says about themselves is recorded like any other statement. Telling two people different things can be found out.

## 4. Events and memory

- **MEM-1 [D]** Every event is stored once as what really happened: day, type, who was involved and how, where, the outcome, how big it was, and who saw it.
- **MEM-2 [D]** People remember everything they lived through, saw or were told. Nothing is ever deleted.
- **MEM-3 [D]** Each person keeps their own version of an event: how they came to know it, whether they see it as good or bad, how strongly it sits with them, and any distortion.
- **MEM-4 [D]** Personality shapes the feeling. The same quest can be a proud memory for one member of a party and a sore one for another.
- **MEM-5 [D]** A memory's impact fades with time. A faded memory can still be recalled when asked about, but it stops moving morale and is rarely volunteered.
- **MEM-6 [P]** Fading speed depends on the size of the event and on the person. A few defining memories, such as the death of a close friend, never fade below a floor.
- **MEM-7 [D]** People misremember according to personality: they exaggerate or play down, shift credit or blame, or recast their own part. They believe their version; this is not lying.
- **MEM-8 [D]** Hard facts are never misremembered and never altered as a rumour travels. A death is the standing example.
- **MEM-9 [P]** Events come from every system: quests and their outcomes, injuries, deaths, sign-up and rating decisions, tests, refusals, pay, parties marked missing or dead, returns, things said in conversation (promises, confidences, insults, advice), downtime, relationship changes, gossip, and the overarching threats.
- **MEM-10 [P]** Quest resolution produces a few incidents from the road (who saved whom, who quarrelled, who froze), so that people come back with shared memories and not only a result.
- **MEM-11 [P]** The existing reactions table keeps working for the immediate loyalty and morale change. Memory adds the lasting colour and must not count the same change twice.
- **MEM-12 [P]** The hard facts are:
  1. That an event happened at all. Nothing is erased, and nobody but the clerk invents one (GOS-11).
  2. Deaths, and a person's standing with the guild: on the roster, missing, marked dead, returned.
  3. Who was there. Credit and blame can only move between people who were present.
  4. Anything written on guild paperwork: class and rank on file, pay slips, fees, dates, test results.
  5. Kinship and marriage.
  6. A person's own name and backstory. They can lie about these but never misremember them.
  7. The terms of a promise the clerk made.
- **MEM-13 [P]** Everything else is soft and can drift: how big or dangerous something was, who deserves the credit or blame among those present, a person's own part in it, why someone did what they did, how someone behaved or felt, the order things happened in, and how long ago it was.

## 5. Relationships

- **REL-1 [D]** Every pair of people has a relationship that changes over time. It covers adventurers, townsfolk, coworkers and the clerk.
- **REL-2 [P]** Feelings are one-directional and can be unequal. Each direction tracks several things separately: liking, trust, respect and attraction.
- **REL-3 [D]** Relationships can become friendships, grudges, rivalries, mentorships and romances.
- **REL-4 [D]** The player never sees relationship values. They show only through what people say and do: remarks about each other, overheard talk, who sits with whom in the hall, requests, refusals, free-time choices and debrief comments.
- **REL-5 [P]** Starting values for the twelve come from the chemistry numbers and relationship notes already on their sheets. Generated people start from temperament, shared tastes and background.
- **REL-6 [P]** Relationships change through shared quests and what happened on them, time spent together in town, gossip heard, conversations, the clerk's decisions, and deaths.
- **REL-7 [D]** Relationships drive behaviour the player has to manage: asking to work with or avoid someone, refusing a party, a couple or siblings leaving together, feuds dividing the hall, and grief.
- **REL-8 [D]** The clerk can be befriended and romanced.
- **REL-9 [D]** Any two people can become a couple unless they are kin or the pairing falls outside either one's sexual preference. This applies to the clerk as well.
- **REL-10 [D]** Each pair has a compatibility. Less compatible couples are more likely to break up.
- **REL-11 [D]** Couples can marry.
- **REL-12 [D]** The guild has no rule about a clerk courting an adventurer. (People may still talk about it; see LIK-6.)
- **REL-13 [D]** Loyalty to the guild and feeling toward the clerk are two separate things. Loyalty stays with the guild when someone is handed to another clerk; the personal bond stays with the clerk who earned it.
- **REL-14 [P]** Compatibility comes from temperament, shared tastes and values. Break-ups and marriages are events like any others: they are remembered, gossiped about, and change who will work with whom.
- **REL-15 [D]** The split between the two: trust in the clerk decides how a person takes the clerk's decisions, so a refusal hurts morale less as trust rises. Loyalty to the guild decides whether they stay or leave.
- **REL-16 [D]** Marriage can change things at the desk in any of three ways: the pair ask to quest together, they refuse to be split, or one of them retires from adventuring. (Proposed: which one happens follows the couple's temperaments.)
- **REL-17 [P]** The rule for every other effect: what the guild does to a person moves loyalty, and what the clerk chose or said moves trust. Loyalty answers "do I stay with this guild?" Trust answers "do I believe this clerk?" Applied to the effects already in the design:

  | Effect | Governed by |
  |---|---|
  | How hard a refusal or a low rating lands | Trust |
  | Whether they confide, and whether they lie to the clerk | Trust |
  | Whether they take the clerk's advice | Trust |
  | How long they will talk | Liking for the clerk |
  | Being sent on something they dread, or being misfiled | Trust |
  | Pay, short pay, and guild fees | Loyalty |
  | Leaving the guild or giving up adventuring | Loyalty and morale |
  | A friend's death | Loyalty, plus trust when the clerk's decision is blamed |
  | A family's stance toward the guild after a death | Loyalty of the one who died |
  | How a family treats the clerk in person | The bond the one who died had with the clerk |
  | Someone marked dead who walks back in | Mostly trust across the caseload, with a smaller loyalty loss |
  | Resisting being poached or handed to another clerk | The bond with the clerk |
  | Arc scenes gated on loyalty (such as Bram's flock) | Loyalty, unless the scene is a personal confidence |
  | Gossip about the guild | Loyalty |
  | Gossip about the clerk | Trust |

- **REL-18 [P]** Someone about to leave the guild who has a strong bond with the clerk comes to say so first, which gives the clerk one conversation to change their mind.

## 6. Gossip and rumour

- **GOS-1 [D]** News travels. People know about things they did not witness because someone told them.
- **GOS-2 [P]** A rumour is a tellable version of an event, a relationship, a secret or an opinion. It remembers the chain of who told whom.
- **GOS-3 [P]** Whether a rumour is passed on depends on the bond between teller and listener, how sociable and discreet the teller is, and how juicy the news is (size, recency, whether it concerns someone they both know).
- **GOS-4 [D]** A rumour that other people start always begins from a real event. As it travels it can be exaggerated or pinned on the wrong person. Hard facts are never changed. The clerk is the one exception to the real-event rule (GOS-11).
- **GOS-5 [D]** Sharing gossip lifts morale. What the gossip says can then raise or lower the listener's morale and loyalty.
- **GOS-6 [P]** A rumour also changes how the listener feels about the people in it.
- **GOS-7 [D]** People gossip about the clerk. The clerk's decisions are events like any others, and the clerk's reputation is whatever each person has come to believe.
- **GOS-8 [D]** The clerk can start gossip, pass it on, and try to quash it.
- **GOS-9 [P]** Quashing can be attempted by denying it, correcting it with evidence from the files, or asking someone to drop it. Success depends on how much they trust the clerk, the evidence, and how far it has spread.
- **GOS-10 [P]** People say where they heard things ("Hob says..."), so the player can judge a source.
- **GOS-11 [D]** The clerk can invent a rumour from nothing. Once told, it travels and changes like any other.
- **GOS-12 [D]** The clerk can be caught. *Amended by David (see `gossip-lies-standing.md`, section 2.5): the cost is mild. The person an unkind rumour was about loses some trust, liking and loyalty; anyone else who learns of it loses a little trust in the clerk, which returns in time; morale and loyalty are not touched for bystanders.* As first written: everyone who knows the rumour and knows the clerk was caught loses morale, loyalty, or both. The exception is a rumour that favoured the person it was about: that person gains morale, and each other person who knew it has a small chance of gaining morale too.
- **GOS-13 [P]** The clerk is caught when someone with direct knowledge contradicts the rumour and the chain of tellers leads back to the desk. Being caught is itself an event, so word of it spreads as gossip and reaches people at different times.
- **GOS-14 [P]** Being caught also costs trust in the clerk personally, separately from loyalty to the guild.

## 7. The town and downtime

- **TWN-1 [D]** The town holds 40 to 60 unseen people with lives of their own, running on the same systems.
- **TWN-2 [D]** Every townsperson is tied to at least one adventurer, trade or client: families, the innkeeper, a rival's sweetheart.
- **TWN-3 [P]** The town is a list of places that are never drawn: an inn, a temple, a market, a smithy, a training yard, homes, the country nearby.
- **TWN-4 [D]** Adventurers in town have free time, do things with it, and then want to talk about what they did.
- **TWN-5 [P]** Each day, everyone in town chooses what to do for the day and for the evening. The choice follows their tastes, temperament, morale, purse, health, relationships, and any advice from the clerk.
- **TWN-6 [P]** Activities include resting, training, drinking, gambling, visiting family, courting, side work, praying, shopping, mending gear, hunting or fishing, studying, helping a tradesperson, brawling and mourning.
- **TWN-7 [D]** Downtime has real effects: skill progress, money spent or earned, morale, healing, relationships, injuries, debts, new tastes. (Proposed: effects are small beside quest outcomes.)
- **TWN-8 [D]** The clerk can recommend how someone spends their time. They are free to ignore it.
- **TWN-9 [P]** People remember advice and how it turned out. Good advice builds trust; advice that went badly costs it.
- **TWN-10 [P]** Someone with something to tell shows it in the hall, for example by lingering near the desk.
- **TWN-11 [D]** Family and townsfolk come to the desk only to post quests and for death notices. Everything else about them reaches the clerk through what other people say.

## 8. Honesty

- **HON-1 [D]** People can lie, dodge, or hold back.
- **HON-2 [P]** Which they choose depends on their honesty, how private the matter is, how much they trust the clerk, what they stand to gain or lose, the approach the clerk used, and how much patience they have left.
- **HON-3 [D]** Deeper matters open up as trust and loyalty rise.
- **HON-4 [P]** A lie is recorded with the truth beside it, so the liar keeps telling the same story. Contradictions come from other people's accounts and from the files.
- **HON-5 [D]** The clerk gets better at catching lies as they are promoted, in three steps:
  1. No sign at all.
  2. An aside after the lie, such as "(They look shifty.)"
  3. The lie itself is set in italics.
- **HON-6 [P]** The "shifty" aside arrives with the clerk's first promotion. The italics arrive at the rank just below director. Both are tuning values.
- **HON-7 [D]** The aside and the italics appear only when the person is deliberately lying. Honest mistakes, misremembering and distorted rumour are never marked, so the clerk's notes still matter at the highest rank.
- **HON-8 [D]** Skilled liars are harder to catch, and the skill is based on charisma. A charismatic liar can get past the "shifty" step.
- **HON-9 [P]** Each clerk rank has a read score on the same scale as charisma. A lie is caught when the read score is at least the liar's charisma, with no dice. It starts at 12 with the first promotion and rises with each promotion to 18 at director, where it catches everyone. A caught lie is shown the way the clerk's rank allows (aside or italics); a lie that is not caught shows nothing, so the absence of a sign is never proof of honesty.
- **HON-10 [P]** Only outright lies are marked. Dodges and holding back are not.

## 9. Talking to people

- **TLK-1 [D]** Each visit has a patience allowance. It is set by how sociable the person is, their morale, and how they feel about the clerk, and it refills each day.
- **TLK-2 [D]** When patience runs out the person excuses themselves in their own voice. There is never a penalty for talking too much.
- **TLK-3 [D]** The normal way to speak is to pick a topic and an approach.
- **TLK-4 [P]** Topics come from what the clerk knows: people, quests, places, the person's past, rumours heard, what they have been doing, how they are, what work they want, the guild, the clerk personally, advice, promises, gifts and favours.
- **TLK-5 [P]** Approaches start as warm, businesslike and pressing. An approach changes the patience cost, how honest the answer is, and how the person feels afterwards, and different temperaments take each approach differently.
- **TLK-6 [D]** The player can also type what they want to say. The game works out the topic, the sentiment and the kind of remark by fuzzy matching, and the person answers as well as they can.
- **TLK-7 [P]** Typed input is read by rules only: word lists, synonyms, name matching that forgives spelling, question and negation detection. It can do exactly what topic-and-approach can do and nothing more.
- **TLK-8 [D]** When the game is unsure what was typed, the person answers with in-character confusion and the game offers its nearest guesses.
- **TLK-9 [D]** Fully written choices remain for curated scenes.
- **TLK-10 [D]** Talk both informs and has consequences. What the clerk says moves loyalty, morale and relationships. Promises are recorded, and keeping or breaking one is an event.
- **TLK-11 [P]** People take the lead too. They raise what is on their mind (a night out, a grievance, a request, a rumour) and ask the clerk questions.
- **TLK-12 [P]** Every conversation keeps its transcript, and the clerk can write what they learn into the person's file as now.
- **TLK-13 [D]** The clerk's background (noble hire, guild school, mop hand) changes what the clerk can say and how people take it.
- **TLK-14 [P]** The game always shows a small tag of how it read typed input, such as "asked about Hal, warmly".
- **TLK-15 [P]** Each background has its own flavour: the noble hire can pull rank and meets deference or resentment; the guild-school graduate can cite procedure and is taken as by-the-book; the former mop hand already knows hall gossip and townsfolk, and people speak more freely to them.

## 10. People talking to each other

- **NPC-1 [D]** People interact with each other using the same system: gossip, banter, argument, comfort, courtship.
- **NPC-2 [P]** Most of these happen unseen and only their results are kept: memories, changed feelings, rumours passed.
- **NPC-3 [D]** Exchanges in the hall can be overheard.
- **NPC-4 [P]** An overheard exchange is short, shows the same thing the simulation decided, and counts as something the clerk now knows.

## 11. Likes and dislikes

- **LIK-1 [D]** Tastes cover quest types, monsters, places, people, food and drink, pastimes, and values such as honesty or money.
- **LIK-2 [D]** Tastes change with experience. A bad quest can leave a new dread; a good evening can start a new habit.
- **LIK-3 [D]** The clerk can give gifts and do favours.
- **LIK-4 [P]** Each taste has a strength and an origin, so a person can say why they feel that way.
- **LIK-5 [P]** Tastes feed quest reactions (the existing seeks, avoids and dreads), free-time choices, what people talk about, who gets on with whom, and how events are felt.
- **LIK-6 [P]** How a gift or favour lands depends on the person's tastes, their bond with the clerk, and who notices. Favouring someone on the caseload can itself become gossip.

## 12. How lines are chosen and written

- **LIN-1 [D]** Speech mixes curated and procedural writing.
- **LIN-2 [P]** Three tiers of content:
  1. **Curated scenes.** Hand-written, in the existing graph format, gated by conditions on facts. They take priority.
  2. **Reactive lines.** Hand-written lines tagged with who may say them, what kind of remark they are, the topic, and the conditions under which they fit. Blanks are filled from facts.
  3. **Assembled speech.** Built from each voice's fragments and sentence patterns.
- **LIN-3 [P]** The most specific line that fits wins. Ties go to the line used least recently, then to a seeded pick.
- **LIN-4 [P]** Everything the simulation can produce has a fallback wording. No fact, memory, opinion or rumour is ever unsayable.
- **LIN-5 [P]** Each hand-written character has their own voice. Generated people and townsfolk draw on voice types shaped by temperament, people and background, with personal quirks so two of a type do not sound alike.
- **LIN-6 [P]** Mood colours delivery: morale, patience left, health, and feeling toward the listener.
- **LIN-7 [P]** Behaviour is shown in asides, such as "(She glances at the door.)", which is one of the ways relationships and unease become visible.
- **LIN-8 [D]** A small-talk line may come round again once a week: the player does not hear the same line from the same person twice within seven days.

## 13. Recall and the inspector

- **REC-1 [D]** In play, the clerk can try to remember what lies behind something that was said. The game shows what the clerk knows that bears on it: earlier conversations, file entries, who else mentioned it. It never shows hidden truth.
- **REC-2 [D]** For development there is an inspector that shows why a line was chosen: which facts matched, what was true, and what was said.

## 14. Authoring and checking

- **AUT-1 [D]** David and Claude write the line pools and scenes together.
- **AUT-2 [P]** The game checks content on start and in tests: unknown conditions, unknown blanks, lines that can never be reached, facts with no wording, voices missing required fragments.
- **AUT-3 [P]** The random-campaign tool reports which lines were never used and how often lines repeated.
- **AUT-4 [P]** Tests check the rules of the simulation: every rumour not started by the clerk traces to a real event, hard facts are never altered, a liar's story stays consistent.

## 15. Build order

- **ORD-1 [D]** Everything above is in scope.
- **ORD-2 [P]** It is built in stages, each of which is playable:
  1. The event record, memory, feeling and fading, fed by what the simulation already does. Topic-and-approach conversation with reactive lines and fallbacks for the twelve. Recall and the inspector.
  2. Changing relationships and the behaviour they drive. People talking to each other. Overheard talk.
  3. Gossip and rumour, the clerk's part in it, and the clerk's reputation.
  4. Lies, dodges and holding back. Misremembering. Catching lies by rank.
  5. The town: townsfolk, places, downtime with effects, advice.
  6. Friendship and romance with the clerk. Gifts and favours.
  7. Typed input.
  8. Generated adventurers at full depth: histories and voices.

## 16. Open questions

None. Every [P] item stands as the default until David changes it.
