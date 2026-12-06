# Testing, Training, Magic and the Infirmary: Requirements

Draft 6, 5 December 2026, with its four open questions answered the same day. Amended 6 December: Hugh no longer passes the tidy on a narrow fail (RM-4, David). Built from six rounds of questions with David. Draft 6 reworks testing around a character sheet: tests are now the only way to get numbers, every number is exact, and everything else stays in words (sections 5, 5a, 6, 7 and 7a). Section 17, on field skills and attributes on quests, points to `quest-resolution-requirements.md`, which replaces it. It sits beside `conversation-system-requirements.md` and uses the same markers:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

Requirement numbers are stable between drafts; new ones are added at the end of each section. A requirement that draft 6 replaces keeps its number and says so. IDs such as TWN-6 or LIK-2 refer to the conversation requirements. Open questions are collected in section 18. The five staff are written up in full in the Guild Staff doc (https://claude.ai/artifact/Uzb5v2Jy6UQVPqUg2sPVbM).

---

## 1. Purpose

Replace the single rank test with four rooms off the hall where adventurers are tested, trained, read for magic and treated: the Testing Room, the Training Yard, the Magic Room and the Infirmary. For the clerk, tests are the only way to know something for certain about a person: each one writes exact numbers onto the adventurer's character sheet. Everything else the clerk learns (claims, watching, debriefs, gossip) stays in words. For adventurers, the rooms are places to get better and get well, used on their own initiative as much as on the clerk's. Every test is a short scene the clerk can watch or run.

## 2. Constraints carried over from the existing game

- **CON-1 [D]** Information is incomplete, never false. (Draft 6: tested numbers are true on the day of the test. Uncertainty comes from boxes not yet tested, boxes gone stale, floors from tests called early, and claims and impressions written in words.)
- **CON-2 [D]** Stamping paperwork moves the clock. Talking and watching cost no time.
- **CON-3 [D]** Adventurers keep maximum agency. They use the rooms when they choose and can turn down a request.
- **CON-4 [D]** A test costs the guild money unless the adventurer asks for it, in which case they pay.
- **CON-5 [D]** Relationships are never shown as numbers. Party reports are written in words.
- **CON-6 [D]** Tone: play stays cozy, while what happens to people can be harsh. Tests can maim and kill.
- **CON-7 [P]** The same seed and the same actions give the same results and the same scenes.
- **CON-8 [P]** Tests, trials, conditions, treatments and report lines live in data files that the game validates on start and in tests.
- **CON-9 [P]** Tests measure what the sheets already hold: attributes, field skills, quest skills, talents, temperament, chemistry, dreads and hidden factors. Nothing is invented just to be measured.
- **CON-10 [D]** Tests are the only source of numbers the clerk sees about an adventurer. Claims, watching, debriefs and gossip are written in words and never become numbers.

## 3. The rooms

- **RM-1 [D]** Besides the hall, the guild has a Testing Room, a Training Yard, a Magic Room and an Infirmary.
- **RM-2 [D]** All four are open from day one.
- **RM-3 [D]** Anyone can use the Training Yard or the Magic Room whenever they like.
- **RM-4 [P]** Each room is run by a member of staff whose bias the clerk learns over time, as with coworkers' rating biases. Biases never change a score (RPT-3); they show in the staff member's remarks, in when they call a test, and in their pass and fail calls on rank exams. Their full sheets, including each bias written as rules, are in the Guild Staff doc:

| Where | Staff | Bias, in short |
| --- | --- | --- |
| Infirmary | Sister Margery Thole, seconded from the temple of the Dawn | Keeps people in bed too long; writes hurts of the mind off as "low spirits" |
| Training Yard | Jory Brask, Yardmaster and the D bout's veteran | Never calls a brave fighter's bout; stops casters too early; passes fighters on a narrow fail |
| Testing Room | Hugh Tallis, Examiner | Writes smooth talkers up as glib and tidy, disciplined candidates up as sound |
| Magic Room | Magister Mirabel Lune, Warden (formerly Hester Lune, renamed 3 December) | Writes warlocks and sorcerers up as dangerous and Collegium casters as reliable; stops warlocks early |
| Away exams | Thava Sorn, visiting examiner for the regional Chapter | Adds a margin step for nerve, takes one off for excuses, never calls an A or S exam |

- **RM-5 [P]** Staff join the social simulation like coworkers (PPL-6): memories, relationships, gossip. The clerk can talk to them.
- **RM-6 [P]** Each room is a view the clerk can switch to from the desk, drawn in the hall's pixel style, showing who is there and what they are doing.
- **RM-7 [P]** Every test in this document exists from day one. Rooms gain fixtures over the year (the oral exam table, the Long March route, the scrying mirror, more beds) that add capacity, make things safer or let a trial test more at once. Fixtures are bought from the desk budget or requested from the guild master.
- **RM-8 [P]** Former adventurers can join the staff. Someone retired by a permanent injury can stay on as a yard instructor or an infirmary orderly, keeping them in the hall and in the story.
- **RM-9 [D]** The staff are hand-written characters with names, histories and arcs. Each has a full character sheet to the same depth as the cast, written by David and Claude together, and the visiting examiner is written the same way. First drafts of all five are in the Guild Staff doc.

## 4. Watching and requests

- **WAT-1 [D]** Watching any room costs no time.
- **WAT-2 [D]** Asking an adventurer to go to the Training Yard or the Magic Room costs time.
- **WAT-3 [P]** The same goes for the other two rooms. Ordering a test, a trial, a training focus, an assessment or a treatment is a stamped request that uses one time slot.
- **WAT-4 [P]** Watching shows what is happening at that moment. What the clerk sees becomes something the clerk knows, as with overheard talk (NPC-4), and can be written on the character sheet as a note marked *watched*. Watching never gives a number; only a test does.
- **WAT-5 [P]** There are two ways to steer someone. A recommendation in conversation is free and often ignored (TWN-8). A stamped request is usually followed. Whether it is depends on loyalty, trust in the clerk, temperament and how the person feels about that room.
- **WAT-6 [P]** Requests carry meaning. Being sent to the Magic Room or the Infirmary can read as suspicion. Being tested often reads as distrust to some people and as care to others.
- **WAT-7 [P]** Results of tests the clerk did not order, such as an exam an adventurer paid for, are still filed: the scores go on the sheet and the report reaches the clerk's tray the next morning.

## 5. Results and reports

- **RPT-1 [P]** Every test ends in two things: the scores, written onto the character sheet (section 5a), and a short report in the proctor's voice, delivered to the morning tray. Reports are built from templates, with hand-written moments for the cast.
- **RPT-2 [D]** *Replaced in draft 6.* Tested scores are exact numbers, true on the day of the test: an attribute as its score (3 to 20 and up) with its modifier, a field skill as −3 to 3, a quest skill as 0 to 3. The word bands of earlier drafts are removed.
- **RPT-3 [D]** *Replaced in draft 6.* Nothing changes a score: not the proctor's bias, not nerves, not a condition, not the format. A condition lowers the true value itself, so a test taken with a broken arm records the lower Strength truly, and the sheet notes the condition beside it. Biases and nerves show in the remarks, in when the proctor calls the test (and so whether the result is exact or a floor), and in pass and fail calls on rank exams.
- **RPT-4 [P]** A test called early gives a floor, written as "14+". Taking it to the limit gives the exact number, at the cost of fatigue and the risk of injury (PLY-8).
- **RPT-5 [P]** Tests also catch things that are not scores: a hidden factor, a dread, a concealed injury, a misfiled class, illiteracy, a patron. When a test catches one, it is written on the sheet as a stamped remark describing what happened ("froze at the top of the climb"), which is a fact about that day. Each test lists what it can catch and how likely it is to.
- **RPT-6 [P]** Proctors note rawness ("untrained, will come on with work") in the report. This is the only early hint at someone's growth.
- **RPT-7 [P]** Reports and sheet entries are stamped records in the file, and inquiries read them. A number on the sheet is something the clerk knew. A test that warned of a problem the clerk then ignored counts against the clerk.
- **RPT-8 [D]** *Replaced in draft 6.* Nerves do not lower a score. A candidate who shakes is written up in a remark ("shook throughout"). How someone does in the field compared with the test room shows through debriefs and temperament, not through the numbers.
- **RPT-9 [D]** A tested box goes stale, and is marked *may have changed*, when the adventurer has trained that attribute or skill since the test, or has taken a condition that affects it. The number stays visible beside the mark. Time passing on its own does not make a box stale. Testing again clears the mark.
- **RPT-10 [D]** Temperament, chemistry, dreads, potential and growth are never given numbers. Tests can catch them happening, as remarks, but never score them.

## 5a. The character sheet

- **SHT-1 [D]** Every adventurer's file holds a character sheet, laid out like a tabletop character sheet. It is where test results are kept.
- **SHT-2 [D]** The sheet lists the six attributes, the field skills and the quest skills. For each skill it shows three things: whether their class should know it (Class), whether they have trained in it (Trained), and the tested score (Tested).
- **SHT-3 [D]** Only a test writes a number on the sheet (CON-10). A tested box shows the score (with the modifier, for attributes), the test that gave it and the day.
- **SHT-4 [P]** The header shows name, people, age, the class they claimed, the class confirmed by the Font if they have sat it, and the rank on file with the exam, its margin and the day, or *unexamined* (EXM-4).
- **SHT-5 [P]** An untested box is left blank, with the latest note about it in words, marked by where it came from: *claimed* (what they told the clerk), *watched* (what the clerk saw) or *reported* (a debrief, a coworker, a staff member). The clerk writes these notes, or they are filled in automatically from things the clerk has heard, as the regional map's markers are.
- **SHT-5a [D]** What an adventurer claims at sign-up is written onto the sheet automatically, marked *unproven*. The mark stays until a test fills that box. (Proposed: claims made later in conversation are written the same way, also marked *unproven*.)
- **SHT-6 [P]** The Class column fills in at once from the filed class, using the class's own tags and field skills. For someone misfiled it is wrong until the Font confirms their real class and the clerk refiles them; then it changes. A Class mark is never a score.
- **SHT-7 [D]** The Trained column counts training since the last test of that box only, and empties when the box is tested again. For a box never tested, it counts from sign-up. (Proposed: three pips filled from the yard log: none, some, a lot. It says how much they have worked on it, not how good they are, and it fills whether the training was the clerk's request or their own choice.)
- **SHT-8 [P]** The sheet runs to two pages, turned like any paper in the game. Page one: header, attributes, field skills and quest skills. Page two: conditions (from Infirmary assessments), magic (from the Font and the Circle), stamped remarks, a short test history, and the clerk's own notes.
- **SHT-9 [P]** Gaps between columns are the interesting part: trained hard and tested low; class says yes and the test says −1; claimed a skill and never tested. The sheet puts them side by side so the clerk can see them without being told.
- **SHT-10 [P]** When an adventurer is handed over from a coworker, their sheet comes with them. Numbers from the coworker's tests are still true, but the coworker's notes carry that coworker's rating bias.
- **SHT-11 [P]** Hand-written cast and generated adventurers use the same sheet. Nothing on it is filled in for free beyond the header, the Class column and the *unproven* sign-up claims.
- **SHT-12 [D]** The dispatch form shows no fit estimate. The clerk judges a match from the sheets, the notes and what they know of the people. (Proposed: the current fit readout at dispatch is removed; fit is still worked out in the simulation and shows afterwards only through the debrief.)

A sketch of page one:

```
MAREN VOSS        Human · 27        Fighter (claimed) → Fighter, Font-confirmed day 31
Rank on file: D   Bout & Brief, clear pass, day 40

ATTRIBUTES
STR  15  +2   The Lift · day 31
DEX  —        "quick on her feet" (watched, yard)
CON  13  +1   The Long March · day 33      ◐ may have changed: trained since
INT  —        "had my letters" (claimed at sign-up, unproven)
WIS  11   0   The Watch · day 31
CHA  14+      The Panel · called early, day 34

FIELD SKILLS        Class   Trained   Tested
Athletics            ●       ●●○       2   Yard Trial · day 35
Survival             ●       ●○○       —   "grew up herding" (claimed at sign-up, unproven)
Perception           ○       ○○○       —
Stealth              ○       ○○○      −1   Yard Trial · day 35

QUEST SKILLS        Class   Trained   Tested
Heavy combat         ●       ●●○       3   Yard Trial · day 35
Beasts               ○       ○○○       —
```

## 6. Taking part

- **PLY-1 [D]** The clerk takes part in tests directly, not only ordering them and reading the report.
- **PLY-2 [P]** A test is played as a short run of rounds. Each round shows what is happening and the proctor's comment, and the clerk picks a move. When the clerk is not taking part, the proctor makes the moves, bias and all.
- **PLY-3 [P]** The moves:
  - **Push:** raise the difficulty a step. Each step cleared raises the floor; the step they fail at gives the exact score. Adds fatigue and risk.
  - **Hold:** stay at this level for a round so the candidate can catch their breath. Lowers the risk of the next push; costs time in the test.
  - **Change tack:** switch to the test's alternate (ATT-3), where it has one. Scores come only from the format that finishes.
  - **Ask:** in spoken parts (the Oral, the Panel, the Brief, the Talking Trial), ask a question using topic and approach, as in conversation.
  - **Twist:** in a party drill, set off a complication at the moment of the clerk's choosing.
  - **Call it:** stop the test. Everything cleared so far is filed as a floor.
- **PLY-4 [P]** The candidate has a say. Proud and ambitious people resist being stopped and may push on alone; nervous people may ask to stop. Calling it against their wishes costs morale. Letting them go on risks harm.
- **PLY-5 [P]** The proctor advises each round ("He's done, Clerk."). The advice carries their bias. A proctor remembers when good advice was ignored.
- **PLY-6 [P]** Taking part costs no time beyond the request that booked the test. The clerk can also join a test they did not order.
- **PLY-7 [P]** The clerk cannot watch or take part in exams held away from the guild (C and above). They have the visiting examiner's report and whatever the candidate says when they come back.
- **PLY-8 [P]** Every attribute test and every trial station is a ladder. Each step is a score. The candidate clears every step up to their true value and fails the next, and that failure fixes the exact score. Called before the failure, the result is a floor. The last steps before someone's limit carry the fatigue and the injury risk, so finding an exact number at the top of someone's range costs something.

## 7. Attribute tests

- **ATT-1 [D]** There is a test for each of the six attributes.
- **ATT-2 [D]** *Replaced in draft 6.* One standard test per attribute (the choice of test for each is proposed):

| Attribute | Room | Test | What happens | Time | Cost | Can also catch |
| --- | --- | --- | --- | --- | --- | --- |
| Strength | Yard | The Lift | Rising weights | Half a day | 5 c | Strain, an old back injury |
| Dexterity | Yard | The Bags | Dodging swinging sandbags | Half a day | 5 c | Nerve, old hand wounds |
| Constitution | Yard | The Long March | A full day carrying a load | A day | 15 c | Chronic injuries, old wounds, a sickness starting |
| Intelligence | Testing Room | The Paper | A written exam | Half a day | 5 c | Not being able to read |
| Wisdom | Testing Room | The Watch | An hour in a dim room, then report everything | Half a day | 5 c | Voices nobody else hears |
| Charisma | Testing Room | The Panel | Present yourself to three senior members | Half a day | 10 c | A temper, who freezes before authority |

- **ATT-3 [P]** A test has an alternate only where the standard one cannot work for some people. To start with there is one: the Oral (spoken questions, 10 c) for Intelligence, for anyone the Paper shows cannot read. The Paper gives them the remark "cannot read" and no score. Other alternates can be added later as data, for example for someone who has lost an arm.
- **ATT-4 [P]** Attribute tests can injure (a torn muscle on the Lift, a fall in the Bags, a fever after the Long March) but do not kill.
- **ATT-5 [P]** All costs and times are tuning values.
- **ATT-6 [P]** The other formats of draft 5 are cut. Some live on as stations in the room trials (section 7a): the Lockbox, the Sand Tray, the Angry Client and the Staged Lie. The rest (the Rope, the Wall, the Pin Board, the Short Run, the Cold Night, the Puzzle Box, the Market Errand) are dropped.

## 7a. Room trials

- **TRL-1 [D]** Field skills and quest skills are tested in room trials: one booking that runs a station for each skill in the trial and writes a score for each onto the sheet.
- **TRL-2 [D]** The trials, with the skills grouped as below (the stations, times and costs are proposed and tuning values):

| Trial | Room | Stations | Scores | Time | Cost | Can also catch |
| --- | --- | --- | --- | --- | --- | --- |
| The Yard Trial | Yard | Obstacle course, sneaking past the Yardmaster, a bout with a yard hand, shooting at swung targets | Athletics, Stealth, Heavy combat, Flying | Half a day | 10 c | Fear of heights, a fighter's old wounds |
| The Field Trial | Yard and the guild's pens | The Sand Tray (read the tracks), handling the guild's dogs and mule, a night camp in the yard | Survival, Animal handling, Wilderness, Beasts | A day | 10 c | A countryman's eye, fear of animals |
| The Hand Trial | Testing Room | The Lockbox, a trapped chest | Locks and devices, Traps | Half a day | 10 c | A thief's hands, the shakes |
| The Talking Trial | Testing Room | The Angry Client, the Staged Lie turned round (they tell the lie), haggling with a hired actor | Persuasion, Deception, Negotiation | Half a day | 10 c | A temper, a liar's ease |
| The Reading Trial | Testing Room | Questions on monsters, places and the dead; a room with things out of place | Lore, Perception, Undead | Half a day | 5 c | Not being able to read, book learning against quick wits |
| The Ward Round | Infirmary | Dress a wound, set a splint, judge which patient is worst | Medicine | Half a day | 5 c | Squeamishness |
| The Circle | Magic Room | See MAG-1 | Arcane | Half a day | 20 c | Wild magic |

- **TRL-3 [P]** Each station is a ladder (PLY-8). The clerk can call a station early, giving a floor for that skill, or skip a station, leaving that box untested, without ending the trial.
- **TRL-4 [P]** Trials can injure but do not kill. The Yard Trial's bout is the most dangerous station.
- **TRL-5 [P]** Which skills sit in which trial, and the costs and times, are tuning values held in data.

## 8. Rank exams

- **EXM-1 [D]** There is an exam for each rank, F to S.
- **EXM-2 [D]** Passing an exam is the only way to rank up officially.
- **EXM-3 [P]** The file shows the certified rank. True rank grows out of sight (phase 3) and shows only through fit, debriefs and tests. Quest fit still uses the true rank.
- **EXM-4 [D]** At sign-up the clerk's rating goes on file marked unexamined. The first exam sets the certified rank. After that the rank on file rises only by passing a higher exam. A candidate may sit any rank above their current one, skipping ranks if they pass.
- **EXM-5 [P]** An exam asks whether the candidate is at least that rank, and answers with a margin: clear pass, pass, narrow pass, fail, or clear fail. A clear pass hints they could sit higher; a clear fail hints they are more than a rank short. Exams are judgements, not measurements: the examiner's bias can move the margin by a step, and the rank and margin go in the sheet's header (SHT-4). Scores seen during an exam, such as the Bout's Heavy combat, are also written onto the sheet as exact numbers.
- **EXM-6 [P]** The exams:

| Rank | Exam | Run by | What happens | Time | Guild cost | Danger by nature |
| --- | --- | --- | --- | --- | --- | --- |
| F | The Mark | The clerk, or the Examiner | Sign or make your mark, carry a full pack three laps, answer five questions on guild rules | Half a day | 5 c | None. People still fail it: the frail, the reckless, the liars |
| E | The Cellar | The clerk, or the Examiner | A staged run through the guild cellar, with complications the examiner chooses | A day | 10 c | Scrapes |
| D | The Bout and the Brief | The clerk, or the Examiner | A bout in the yard against the Yardmaster, then plan a mock quest aloud | A day | 20 c | A real fight with a veteran who pulls his blows |
| C | The Quarry | The visiting examiner | A day's scenario at the old quarry | Two days with travel | 40 c | The quarry is real |
| B | The Board | The visiting examiner | A bout against her own second, two days at the quarry, and a panel of the examiner and two senior members of the guild, each with a bias | Four days with travel | 80 c | She pushes harder than at C |
| A | The Proving Ground | The visiting examiner | A scenario at the old proving ground, with the examiner as opponent | Four days with travel | 150 c | She does not hold back |
| S | The S exam | The visiting examiner | See EXM-12 | A day, and the only exam that day | 300 c | She does not hold back, and has a second from the Chapter |

- **EXM-7 [P]** The guild pays when the clerk orders an exam; the candidate pays when they ask for one. Ambitious people ask early, nervous people never ask.
- **EXM-8 [P]** When an adventurer asks to sit an exam, the clerk approves or refuses it, with the usual reactions to a refusal with or without a reason.
- **EXM-9 [P]** A failed exam held in the guild cannot be retaken at the same rank for 28 days. A failed exam with the visiting examiner waits for her next visit.
- **EXM-10 [P]** A pass is celebrated in the hall. A failure is talked about either way.
- **EXM-11 [D]** Exams for C and above are run only by the visiting examiner, once a season.
- **EXM-12 [D]** S rank is examined by the visiting examiner, and an S exam takes her whole day, as an A exam does. A candidate is nominated for it by a petition the clerk builds from the file: debriefs, the character sheet and witnessed deeds, usually a threat's final quest. At an inquiry the file is evidence against the clerk; at a petition it is evidence for the adventurer. A petition the examiner rejects costs the clerk standing.
- **EXM-13 [P]** A rank can go down only by re-examination, ordered by the guild or the clerk, for example after a permanent injury.
- **EXM-14 [P]** The current single rank test (20 c, reveals the true rank) is removed.
- **EXM-15 [D]** The clerk can run the lower exams in the guild. Which ones depends on the clerk's own rank. (Proposed: a new hire can examine for F, the first promotion adds E, and the second adds D. These are tuning values.)
- **EXM-16 [P]** An exam the clerk is allowed to run is played with the taking-part moves (section 6), and the clerk's signature certifies the result. An exam in the guild that is beyond the clerk's rank is run and signed by the Examiner, and the clerk can watch.
- **EXM-17 [P]** A rank the clerk signed is the clerk's responsibility. If someone the clerk passed dies on work at that rank, the inquiry reads the clerk's signature on the exam.
- **EXM-18 [D]** The clerk can send anyone on a quest above their rank on file. No waiver is needed. The dispatch record shows the gap, and an inquiry reads it.
- **EXM-19 [D]** The visiting examiner's visits: four a year, once every three months, seven days each (decided 3 December; draft 5 said five), announced a month ahead. Her exams are held away from the guild, at the old quarry and the old proving ground. Candidates leave with her and come back like a returning party, with her report and their own account. Some do not come back. Exam week is an event in the hall: nerves, wagers, farewells, and then a celebration or a wake.
- **EXM-20 [D]** The visiting examiner takes three candidates a day, or one on a day she gives an A or S exam, so up to 21 seats a visit. The seats are for the whole guild, so the clerk's nominations compete with coworkers'. The candidates with the most experience, time in the guild and quests successfully completed get the seats. (These combine into one seniority score, quests completed times 4, plus years of adventuring before joining times 2, plus weeks in the guild, ties going to the earliest nomination; weights set 3 December. The seat list is posted on the board when nominations close, so the clerk sees where each nominee stands. Anyone without a seat waits for the next visit. All weights are tuning values.)
- **EXM-21 [D]** The clerk can examine only adventurers on their own caseload. (Proposed: adventurers on other caseloads are examined by their own clerk, or by the Examiner when their clerk's rank does not allow it.)

## 9. Danger in exams

- **DNG-1 [D]** Tests can kill. A candidate who sits an exam far above their true rank risks injury or death.
- **DNG-2 [P]** Danger comes from the gap between the exam's rank and the candidate's true rank, and from where the exam is held:

| Gap | F to D, in the guild | C to S, with the visiting examiner |
| --- | --- | --- |
| At or below true rank | Bruises at most | Hurt possible |
| One rank above | Likely hurt | Likely hurt; badly hurt possible |
| Two ranks above | Likely badly hurt | Likely badly hurt; death possible |
| Three or more above | Badly hurt at least; death possible | Death likely |

- **DNG-3 [P]** The clerk or the Examiner can call any exam held in the guild, so a clerk who is watching closely can keep an in-guild exam from killing anyone. Only the visiting examiner can call the exams for C and above. She stops a C or B exam only at badly hurt, and never stops an A or S exam.
- **DNG-4 [P]** Proctors call exams by their own judgement and bias. The Yardmaster lets brave fighters go on longer than he should.
- **DNG-5 [P]** A death in an exam happens in front of witnesses, so nothing needs marking: the family is told, the hall grieves, and the event enters memory and gossip as any death does. If the file showed the exam was far beyond the candidate and the clerk ordered, approved or nominated it anyway, there is an inquiry.
- **DNG-6 [P]** Anyone hurt in an exam goes straight to the Infirmary.

## 10. Party tests

- **PTY-1 [D]** There are tests of how well a party works together.
- **PTY-2 [P]** Party tests are drills in the yard:

| Drill | What happens | What it shows | Cost |
| --- | --- | --- | --- |
| The Carry | Haul a "wounded" straw man in mail around the course | Who carries, who complains, whose pace sets the march | 15 c |
| The Long Watch | An overnight watch rotation in the cellar while the Yardmaster makes noises | Discipline, trust, who sleeps on watch | 15 c |
| The Wrong Map | A staged job whose brief is quietly wrong | Who leads, who notices, who follows a bad plan all the way down | 20 c |
| The Shared Purse | They are given 30 copper to split however they like | Fairness, greed, honesty, debts | 30 c, the purse included |
| Supper | The clerk watches them eat together in the hall | Who sits with whom, who talks to whom | Free |

- **PTY-3 [P]** Twists the clerk can set off during a drill: lose the leader, pull out the healer, add a stranger, rush it, put out the lights.
- **PTY-4 [P]** The report is written under fixed headings: **Who leads** (in practice, against who they say leads), **Who they listen to**, **Where it rubs** (with the incident), **What is missing** ("nobody could read the map once Kesh was pulled"), **Pace**, and the Yardmaster's **verdict** on the rank of work the party could take on.
- **PTY-5 [P]** Drills change people as well as measuring them. Those who carried together come out a little closer; a drill gone wrong can start a grudge; a party that has drilled the Wrong Map follows bad plans less often in the field.
- **PTY-6 [P]** A party exam runs three drills over two days, judged by the Yardmaster and the Examiner, for 50 c. A party that passes is chartered: they choose a name, it goes on the board with a party rank, and breaking them up later costs morale.
- **PTY-7 [P]** Drills can injure but do not kill.
- **PTY-8 [P]** Drills give no numbers (CON-5). They write stamped remarks onto each member's sheet ("carried the straw man alone for the last lap") and a party page in the file, in words.

## 11. The Magic Room

- **MAG-1 [P]** The Magic Room's tests:

| Test | What happens | What it shows | Cost |
| --- | --- | --- | --- |
| The Font | A hand in the basin. The water answers to study, devotion, nature, blood or a bargain | The casting attribute and true caster class; a latent spark in someone who has never cast | 25 c |
| The Circle | Cast until spent while the Warden breaks their concentration | Arcane score; reserve (how long they last on a long quest) and control, as remarks; wild magic | 20 c |
| The Lantern | The mirror under the cloth | Curses, grave-cold, fey marks, bargain-marks: what came home with them | 20 c |
| Appraisal | An item laid in the circle | What it does, before the guild buys it, and whether it is cursed | 10 c an item |

- **MAG-2 [P]** The Lantern is where overarching threats can show in the guild's own people before they show on the board: grave-cold when the Barrow King wakes, a bargain-mark when the Listener is calling in debts.
- **MAG-3 [P]** The Font and the Lantern need the person's consent. A refusal is filed, and is an answer in itself.
- **MAG-4 [P]** The wards need chalk and reagents each week from the desk budget. When upkeep lapses, accidents become more likely.
- **MAG-5 [P]** Accidents: wild magic, burns, a Font reading that frightens or scars. With the wards lapsed, an accident can kill.
- **MAG-6 [P]** Casters train here rather than in the yard. It is slower and riskier.
- **MAG-7 [P]** The Font writes the confirmed class and casting attribute into the sheet's header and magic block; the Circle writes the Arcane score (a ladder, PLY-8); the Lantern writes what it finds into the conditions block on page two.

## 12. Training

- **TRN-1 [D]** Anyone can train whenever they like.
- **TRN-2 [P]** Left to themselves, people train what they enjoy, usually what they are already good at. A stamped request sets a focus: an attribute, a field skill, a quest skill, or a class for someone misfiled.
- **TRN-3 [P]** Training alone is free and slow. An instructor costs 10 c a week and is faster. When the clerk requests training, the desk budget pays.
- **TRN-4 [P]** Progress follows the hidden growth percentage. The yard log describes it in words week by week, so the clerk slowly learns who grows and who has stopped. The log fills the sheet's Trained pips (SHT-7) and marks tested boxes stale (RPT-9); only a new test shows what the training actually did.
- **TRN-5 [P]** Overwork builds fatigue (INF-5).
- **TRN-6 [P]** Pairing sparring partners moves relationships: mentorships, rivalries, romances.
- **TRN-7 [P]** Training is one of the downtime activities (TWN-6) and feeds the same memory and relationship systems.
- **TRN-8 [D]** What training builds shows on quests: trained attributes and field skills change quest fit and outcomes, as set out in `quest-resolution-requirements.md`. Someone misfiled grows at half speed until they are refiled or retrained (MIS-1 there).

## 13. The Infirmary

- **INF-1 [D]** The clerk can assign adventurers to the Infirmary for assessment and for treatment.
- **INF-2 [D]** Conditions run from overly tired to missing limbs.
- **INF-3 [P]** Conditions replace the healthy, hurt and badly hurt steps. Each condition has a kind and a severity; where it is, if anywhere; whether it shows and whether the person is hiding it; its effects on fit, attributes, skills and morale; how it heals; what treatment it needs; what happens if it is left; and whether it is permanent. A person can have several at once.
- **INF-4 [P]** Kinds of condition:

| Kind | Examples | Where it comes from |
| --- | --- | --- |
| Fatigue | Tired, worn out, exhausted | Quests back to back, training, tests, late nights. Rest clears it |
| Wounds | Bruises, sprains, cuts, broken bones, burns, deep wounds, a blow to the head, internal injuries | Quests, exams, brawls, accidents |
| Sickness | Fever, a wound gone bad, bad water, the Wasting | Quests, the town, untreated wounds |
| Lasting harm | Chronic pain, a bone set crooked, weak lungs, failing sight | Old wounds, age, untreated injuries. Hob's knees are this kind |
| Losses | Fingers, an eye, a hand, an arm, a foot, a leg | Quests, exams, surgery to save a life |
| Magical | Curses, grave-cold, bargain-marks, wild-magic burns, fey glamour | Quests, the Magic Room, threats. Found by the Lantern |
| Hurts of the mind | Shaken, nightmares, battle shock, grief | Bad quests, deaths, exams. Can leave a new dread (LIK-2) |

- **INF-5 [P]** Fatigue builds for everyone. Being tired costs a little fit and raises the chance of injury; being exhausted costs more and lowers morale.
- **INF-6 [P]** An assessment is a stamped request. The Infirmarian reports what she finds, and it goes in the sheet's conditions block. Some things only show on a second look or after a night's rest, and her bias means hurts of the mind are often written off as "low spirits".
- **INF-7 [P]** People come in on their own, or do not. Proud, ambitious and brave people hide injuries to stay on the board ("Doesn't matter. When's the next one?"). People who mask their morale hide hurts of the mind. The poor stay away to save money.
- **INF-8 [P]** A returning party says what happened to them. The Infirmary finds what actually did.
- **INF-9 [P]** Treatments:

| Treatment | Who | What it does | Cost |
| --- | --- | --- | --- |
| Rest | A bed | Slow healing; clears fatigue | 2 c a day |
| Care | The Infirmarian | Dressings, splints, draughts. Heals faster and stops wounds going bad | 10 c |
| Temple healing | The temple | Fast, by magic. Cannot restore what is lost | 50 to 200 c by severity |
| Surgery | A visiting surgeon | Sets bones properly, takes off a limb to save a life. Risky | 80 c |
| Wardwork | The Warden | Lifts curses and magical conditions, where they can be lifted | 30 c and up |
| Talking | The clerk, friends | Eases hurts of the mind, through the conversation system | Free |
| Fitted limb | A tradesperson | A hand, hook or leg made by the smith or carpenter. Gives back part of what was lost | The tradesperson's price |

- **INF-10 [P]** Treatment needs consent. People refuse amputation, temple magic against their beliefs, or bed rest with a quest waiting. The clerk can try to persuade them in conversation.
- **INF-11 [P]** Untreated conditions can get worse. A cut goes bad, a break sets crooked and becomes lasting harm, a fever spreads. The worst kill.
- **INF-12 [P]** People can die in the Infirmary. There is time for last words and for friends and family to visit.
- **INF-13 [P]** The Infirmary has four beds to start. Anyone beyond that recovers at home, more slowly, and the clerk sees less of them.
- **INF-14 [D]** The Infirmarian signs people fit for duty, and the clerk can overrule her and send someone out anyway. (Proposed: her caution means she clears people late, which is what makes overruling her tempting. The overrule is on the record for an inquiry.)
- **INF-15 [P]** Permanent losses change people: attributes, skills, sometimes which class suits them. They can retrain, change class, be re-examined at a lower rank, retire, or join the staff (RM-8). How they take it depends on temperament; for the cast it is a written scene. A permanent loss marks every box it touches stale (RPT-9).
- **INF-16 [P]** Friends visit the sick, and the clerk can too, for free. Visits are events for memory and relationships.
- **INF-17 [D]** The guild pays for injuries from quests and exams it ordered. Otherwise the adventurer pays.
- **INF-18 [P]** Conditions feed the fit score through their effects (a broken arm lowers heavy combat; a lost eye lowers perception), replacing the flat hurt penalty. Some conditions still bar dispatch outright. Because attributes and field skills feed fit (`quest-resolution-requirements.md`), a condition that lowers Strength, Athletics or Perception reaches the quest through the same links, and the party's pooled ratings fall with it.
- **INF-19 [D]** If a quest fails after the clerk overruled the Infirmarian, it hurts the adventurers. (Proposed: the person who was overruled loses morale and trust in the clerk, more the worse the failure; the rest of the party loses trust too if the condition played a part; the condition itself gets worse; and the Infirmarian remembers being overruled. If the quest succeeds, nothing is lost, and someone who begged to go may trust the clerk more for letting them.)
- **INF-20 [P]** The Infirmary also hosts the Ward Round, the trial for Medicine (section 7a).

## 14. How tests touch people

- **SOC-1 [P]** Every test, request, result, injury and treatment is an event in the memory system.
- **SOC-2 [P]** Telling someone their result is a conversation: straight, softened, or kept in the file. It uses the existing reactions to explaining a rating honestly.
- **SOC-3 [P]** Results travel as gossip. Passes are celebrated, failures discussed, deaths mourned. Gossip about a score is hearsay to anyone who hears it; only the sheet holds the number.
- **SOC-4 [P]** People read how often they are tested or sent to the Infirmary through their temperament. Linna and Dunmore take thoroughness as care; Isaura and Hal take it as distrust.
- **SOC-5 [P]** Coworkers book the rooms too. Their adventurers' results are seen in the hall and can feed poaching.
- **SOC-6 [P]** A test result that contradicts what someone claimed is a moment: some are caught out and embarrassed, some are relieved, some argue with the number. It goes into memory like any other event.

## 15. Money and booking

- **ECO-1 [P]** Each room hosts a limited number of formal tests and trials a day: Testing Room two, Yard two, Magic Room one, Infirmary one. Coworkers' bookings come out of the same count.
- **ECO-2 [P]** Self-directed use (training alone, reading in the Magic Room, resting) does not take a booking.
- **ECO-3 [P]** All costs, times, capacities and risks are tuning values.

## 16. Build order

- **ORD-1 [P]** Built in stages, each playable:
  1. Conditions, fatigue and the Infirmary, including overruling the Infirmarian. The rest of this document depends on the new injury model.
  2. Rank exams in the guild (F to D): certification, the clerk's authority to examine, approval, danger and calling it. Then the visiting examiner, her seats and seniority, and exams away from the guild. (Fits phase 3's rank-ups.)
  3. Room views, free watching and stamped requests.
  4. The character sheet (header, blank boxes, notes, Class column), then attribute tests and room trials writing exact scores onto it, with ladders and taking part. Staleness arrives with stage 5.
  5. Training and growth (phase 3), including the Trained pips, staleness and half-speed growth for the misfiled. Quest resolution's field skill and attribute stages should land with or before this one, so training pays off in the field from the moment it is built.
  6. Party drills, the party exam and charters (phase 2's chemistry).
  7. The Magic Room.
  8. The staff's character sheets and arcs, turned into data alongside stages 1 to 7 as each room arrives.

## 17. Field skills and attributes on quests

Moved. How field skills and attributes act on quests, along with the three quest layers, pooling, hidden hazard discovery and the misfiled growth rule, is now in `quest-resolution-requirements.md`. The proposal that stood here in draft 4 (FLD-1 to FLD-10) is replaced by that document.

## 18. Open questions

None at present. The three open questions of draft 5 were answered on 3 December (see `decisions-2026-12-03.md`), and draft 6's four were answered on 5 December: the trials are grouped correctly (TRL-2), the Trained column counts since the last test (SHT-7), dispatch shows no fit estimate (SHT-12), and sign-up claims go on the sheet marked *unproven* (SHT-5a).
