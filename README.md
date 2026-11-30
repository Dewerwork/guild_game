# Guild Front Desk

A 2D, menu- and dialog-driven prototype about a clerk at an adventurers' guild.
You rate incoming quests, sign up the people who come to join, send parties
out, track them while they are away, and learn from their debriefs what each
quest really was. Between clients you deal with tradespeople and keep the
guild's armoury, answer adventurers who come to the counter wanting work or a
word, and send people after parties that are late. The game never shows a
success chance.

You see it all from behind the front desk: the guild hall across the counter,
with its adventurers at the tables and parties back from quests waiting right
in front of you, the quest board on the partition beside you, and your
paperwork on the desk below.

## Status

| Milestone | State |
| --- | --- |
| 1. Simulation core: data, calendar, quests, fit, outcomes, injuries, money | **Done** |
| 2. Playable loop: the main screen, dispatch form, debrief, F3 overlay | **Done.** All 28 days can be played. |
| 3. Files and feedback: adventurer files, missing and dead, summaries, stamp mark | **Done** |
| 4. The look: the hall from the desk, pixel-art adventurers and townsfolk, paper and ink, fonts | **Done** |
| 5. Conversations: clients at the front desk, the posting form, haggling, adventurer chats | **Done** |
| 6. The cast and the sign-up desk: a campaign of months, twelve character sheets, sign-ups, skills, pay, loyalty and morale | **Done** (phase 1 of 4) |
| 7. Who works with whom: chemistry, temperament, talents, requests for work, refusals, leaving the guild | **Done** (phase 2 of 4) |
| 8. Growth and kit: experience, rank-ups, milestones, attributes, field skills, flawed kit, updating the file | **Done** (phase 3 of 4) |
| 9. Stories: each character's story beats, scenes at the desk, letters, and endings | **Done** (phase 4 of 4) |
| 10. More to do: tradespeople, the guild's armoury and loot, going after parties | **Done** |
| 11. Rooms stage 1: named conditions, fatigue, hidden injuries, and Sister Thole's infirmary | **Done** (stage 1 of 8 in `docs/design/rooms-build-plan.md`) |
| 12. Rooms stage 2: rank exams, certification, and the visiting examiner | **Done** (stage 2 of 8) |
| 13. Memory and talk: stage 1 of the conversation system (`docs/design/`) | **Done**, with content in draft: the event record, memories, the bond with the clerk, talking by topic and approach, the screen for it, the line report, and the brief's acceptance scenario. All twelve have drafted backstory facts and lines, marked `draft` for review |
| 14. Back and forth: debriefs you can question, and haggling over loot and bills of sale | **Done** |

581 tests pass headless. The rooms plan's stages 3 to 8 (the room views,
attribute tests, training, drills, the Magic Room, and the staff as
characters) come next.

## What you need

| Tool | Version | Why |
| --- | --- | --- |
| Godot Engine | 4.7.2 stable, **standard** build (not .NET) | Runs and edits the game |
| GUT (Godot Unit Test) | 9.7.1 | Runs the tests. Already included in `addons/gut`, nothing to install |
| Git | any recent version | Gets the code |

GUT 9.7.1 is the GUT release made for Godot 4.7. If you ever move to a newer
Godot, check the table at the top of <https://github.com/bitwes/Gut> for the
matching GUT and replace `addons/gut` with it.

## 1. Install Godot

Godot is a single program with no installer.

1. Go to <https://godotengine.org/download> and pick your operating system.
2. Download **Godot Engine 4.7.2**, the standard version. Do **not** pick the
   ".NET" version. This project uses GDScript, not C#.
3. Unzip it somewhere permanent:
   - **Windows:** unzip to a folder such as `C:\Godot\`. You get two files:
     `Godot_v4.7.2-stable_win64.exe` (the editor) and
     `Godot_v4.7.2-stable_win64_console.exe` (the same editor, but it also
     shows a text console, which you need for running tests from the command line).
   - **macOS:** drag `Godot.app` into `Applications`.
   - **Linux:** unzip and keep `Godot_v4.7.2-stable_linux.x86_64`, then mark it executable
     (`chmod +x`).
4. Optional, but it makes the commands below easier: put Godot on your path as
   `godot`, so `godot --version` prints `4.7.2.stable.official...`.
   - **macOS:** `alias godot="/Applications/Godot.app/Contents/MacOS/Godot"` in your shell profile.
   - **Windows:** add the Godot folder to your `PATH`, and use the `_console.exe` file.
   - **Linux:** symlink the binary into a folder on your `PATH`, named `godot`.

## 2. Open the project

1. Get the code: `git clone` the repository, or pull the latest changes.
2. Start Godot. The **Project Manager** window opens.
3. Click **Import**, browse to this folder, select `project.godot`, and click
   **Import & Edit**. (In some versions the button is "Open" or "Import".)
4. The first time, Godot spends a few seconds importing files and creates a
   hidden `.godot/` cache folder. That folder is ignored by Git and is safe to delete.
5. The **GUT** panel should appear along the bottom of the editor. If it does
   not, open **Project → Project Settings → Plugins** and tick **Gut**.

## 3. Run the game

In the editor, press **F5**, or click the ▶ play button in the top-right.
Everything is played with the mouse. Press **F3** at any time to show or hide
the debug overlay.

To run it without opening the editor:

```bash
godot --path .
```

Each run picks a random seed. The F3 overlay shows it. To replay a month
exactly, start with that seed:

```bash
godot --path . -- --seed=42
```

### How to play

The top half of the screen is the view from the desk: the quest board on the
partition at the left, and the guild hall across the counter. The bottom half
is the desk itself, with your paperwork on it.

| Area | What it shows | What you can do |
| --- | --- | --- |
| Top bar, on the ceiling beam | Day and week, a candle for each time slot (lit while it is left), desk budget, purse, quests completed this week against the quota, and the visiting examiner's days while a visit is announced | **Exam** (while an exam in the guild is open today), **Armoury**, **Infirmary**, **End Day** |
| Quest board | A note for each posted quest: its tags, agreed fee, deadline, and your rating stamped in red. Hover over a note for the whole slip, with your recommended party and what the client told you. | **Dispatch** a party |
| The hall | Every adventurer in town, at the tables or by the walls, with a name tag. Hurt ones wear a plaster and a bandaged arm; badly hurt ones a head bandage and a sling. A condition you know of can show its own way: a bandaged arm, a head bandage, a sling, a crutch, an eyepatch, or a pinned-up sleeve. Hover over someone for their class, claimed rank, condition, and how tired they look. A party back from a quest stands up close at the counter under a bubble. Clients waiting to be seen, applicants, anyone asking for work, and a visiting tradesperson stand at the counter too. | Click someone to open their **File**. Click **Debrief** in a party's bubble. Click a client to see them, or a tradesperson to trade. |
| Front desk | A card for each client waiting to be seen, each applicant who wants to sign up, anyone from the hall asking for work, and any tradesperson, with how warmly they speak and what they buy | **See client** to interview them and fill in their posting form, **See applicant** to fill in their sign-up form, **Answer** someone asking for work, or **Turn away**. **Trade** with a tradesperson, or **Send away** |
| Tracking book | Parties away: who, which quest, the day they left, the day they are expected back, and Away, Overdue, or Missing. Any news brought back about them, and anyone you sent after them. Anyone sitting an exam with the visiting examiner, at the quarry, with the day they are back. | **Send after them**. **Mark missing** an overdue party, then **Mark dead** |
| Day log | What happened today | Nothing |

The hall is alive but never tells you anything the paperwork does not.
People breathe and blink, the fire burns, and the cat sleeps by the hearth.
Clients walk in each morning and wait at the counter until you have dealt
with them. A party you send out walks to the door; one coming back walks in
to the counter. Ending the day brings a quick dusk over the hall.

Buttons in red ink are stamped actions that use a time slot. Buttons in
black ink are free.

1. Now and then someone walks in to sign up with the guild. Tamsin Ferrow is
   the first, on day 1; eleven more follow over the first two months. They
   wait at the counter, in the kit of the class they say they are. Click one,
   or **See applicant** on their card.
   - They tell you who they are, the class they say suits them, and the rank
     they put themselves at. That goes on the sign-up form.
   - Ask what work they have done, why they want the guild, and whether there
     is work they will not take. Their answers go in the form's notes, in their
     own words. Some are honest. Some are not.
   - Put a **Class on file** and a **Rank** on the form. They react to both.
     The class need not be the one they claim: people misjudge themselves, and
     someone filed in a class that does not suit them does a little worse on
     every quest.
   - Rate them below their claim and you can explain why. Some take that better.
   - **The Mark** (5 copper from the desk, and a time slot) has them sit the
     F exam there and then, and you run it (see exams, step 12). The result
     goes on the form. Signed at F after passing it, their F is certified;
     at any other rank, the rank on file is unexamined.
   - **Sign** is stamped. Their file starts with what is on the form, and they
     walk into the hall, ready to be sent out. **Turn away** sends them off for
     good, and so does keeping them waiting too long.
2. Each morning one or two clients come in and wait at the counter. Click one,
   or **See client** on their card at the front desk. They tell you what they
   want, and the basics (distance, work, deadline, what it involves, and their
   own guess at the rank) go straight onto the posting form on the right.
   - Ask questions if you like: how many hands it will take, whether anyone
     has tried it, and whether there is anything else you ought to know. What
     they say goes into the form's notes in their own words. They can be wrong.
   - Put a **Rank** and a recommended **Party** size on the form. Rate it above
     their estimate and they will pay more, but they argue; rate it below and
     the price drops.
   - Say "Let's talk about the fee." They name a figure. Push for more, or agree.
   - Every question and every push tries their patience, shown as a mood word
     (Patient, Restless, Losing patience). Run it out and they walk out.
   - When the form has a rank, a party size and an agreed fee, click **Post**.
     **Step away** leaves them waiting; **Turn away** sends them off for free.
   - Number keys 1 to 9 pick the numbered lines, here and in a file's chat.
3. On the board, click **Dispatch**, tick one to four adventurers, and click
   **Stamp**. The form gives no advice. Below the roster you can tick gear
   and consumables from the guild's armoury to send with them, one each. Gear
   is lent and comes back with the party; a consumable is used up. Who you
   send together matters: some
   people work well together and some do not, and each person's talents and
   temperament play their part. Someone in low spirits, facing a job they
   dread, or sent far above their rank without the nerve for it may refuse,
   which costs nothing but the time it took to ask. Someone Sister Thole is
   keeping back is marked "not cleared"; ticking them asks whether to sign
   them fit over her advice (see the infirmary, below).
   - Some mornings someone from the hall comes to the desk asking for work,
     sometimes for a particular quest. **Answer** opens their file with the
     request. Say yes and the dispatch form opens with them on it; say no with
     a reason, or without one. Most people take a reason better, and nobody
     likes being left without an answer all day.
4. When a party comes back it waits at the counter. Click **Debrief** in its
   bubble. They give you the gist: how it went, who is hurt or dead, and the
   pay. Injuries are told by name and place, such as cracked ribs (torso),
   but only what each of them owns up to: the brave and the ambitious keep a
   wound quiet if it does not hurt too much, and nobody mentions nightmares
   at a debrief. Survivors split the client's payment, less the guild's fee,
   and anyone with something to say says it. Then ask them what you want to
   know, on the right-hand debrief sheet as it fills in. Every question is
   free, and each is asked once.
   - **The job**: how hard it really was (the true rank), whether they had
     enough hands, anything the slip did not tell them (a hidden hazard),
     whether the client was straight, and what it is like out there now. Talk
     from the road can turn up a hidden hazard on another job; it goes on that
     job's slip. Until you ask, the sheet and the board say "ask them".
   - **The party**: how each of them did, how they got on, how they are
     holding up, and what the kit you sent did. Only an honest teller says it
     as it was. Anyone else speaks up for themselves, talks up a friend and
     talks down someone they cannot stand, keeps quiet about a hidden hazard,
     and calls worn goods sound. An honest one may tell you the rank on file
     flatters someone, or sells them short.
   - **What they brought back**: where it came from and what state it is in,
     as they tell it. Tick the pieces you want and ask their price. Then
     haggle, Potion Craft style. Each round, make your case in words; how it
     lands with them sets the zones on the bar. A needle sweeps across the
     bar, faster each round. Click it, or press Space, to stop it: the narrow
     red zone takes the most off, the wide amber ones a little, and a miss
     tries their temper, shown as a mood word (Easy, Prickly, Fed up). Run it
     out and they go back to their first price. Shake on the price, or let it
     go. **Buy it** buys what is ticked at the price as it stands. A hard
     bargain costs the seller some goodwill; turning them down disappoints them.
   - **File it** when you are done. Anything unsold goes elsewhere, and so
     does anything still on offer when the day ends.
5. Click anyone in the hall to open their file: their likeness, past quests,
   and your own notes. **Talk** costs nothing. Pick a topic: how they are
   keeping, their past, what work suits them, a quest you sent them on, or
   someone you have seen them work with or heard them name. Topics sit under
   their headings; older quests and people wait behind **Others...**. The
   three tabs above them choose how you ask (**Warm**, **Businesslike**,
   **Pressing**), and the choice stays until you change it. How they take it
   depends on who they are. Someone with something on their mind shows a
   small speech mark over their head in the hall, and opens with it. Each
   person has only so much patience for talk in a day; when it runs out they
   excuse themselves, at no cost. Click one of their lines to remember what
   you know about it: what they said before, the debrief, what you saw. The
   rank on file says whether an exam certified it, when, and who signed it,
   and the Exams section lists every exam they have sat. People grow with
   experience, so a certified rank can fall behind; only another exam changes
   it. The file lets you re-file someone in another class for free, and
   re-rate them while their rank is unexamined, and lists the kit they carry.
   Their health shows what is on file: each condition you know of, a word for
   how tired they look (Rested, Tired, Worn out, Exhausted), whether Sister
   Thole is keeping them back, and her reports. **Assess** and **Sign fit**
   work from here too. How
   they say they are keeping shows their spirits, unless they are the sort
   who hides them. Anyone sending pay home can ask the guild to carry it, once
   a month, for 5 copper from the desk. Some carry kit that holds them back;
   say so in a chat, and if they are willing the guild sees to it, sometimes
   at a cost to the desk.
   Each of the cast has a story. As it unfolds, they come to the desk wanting
   a word (a card says so, and they wait at the counter), or a notice tells
   you what happened. Answer a word in their file's chat. What you say, and
   how they stand with the guild when the moment comes, decides how their
   story goes, and whether they stay.
6. A party that is late shows as Overdue. From 4 days overdue, each day it
   draws a complaint until you **Mark missing**. A missing party can be
   marked dead, which takes its members off the roster. If they walk back in,
   the desk owes them back pay.
7. **Send after them** on any party in the tracking book, at any time. One
   runner goes for news and comes back with what they saw, which is written
   into the book. A rescue of one to four goes in to bring them home: if it
   gets there in time and gets through, it saves everyone who would have
   died. Late, it finds the dead; too weak, it can come to grief itself. A
   party the news says is lost can be marked dead straight away.
8. Most mornings a tradesperson comes in and waits at the desk all day. Click
   **Trade** to open a bill of sale: tick their goods to buy and anything in
   the armoury they would buy from you, check the totals, and **Sign the
   bill**. Prices follow how they feel about the guild, which shows only in
   how they greet you (Warm, Friendly, Cool, Wary). Once something is ticked
   you can ask them to do better, once a visit, and haggle over the bill on
   the same bar as for loot: what you win comes off what you pay and onto
   what you are paid. Each of them haggles their own way, soft on some cases
   and hard on others, and gives more to a guild they like. Every bill warms
   them, a hard bargain less so; leaving them waiting all day, sending them
   away with nothing, or haggling until they lose patience, cools them. A bill
   that sells something pays your commission. Worn goods fetch less. **Armoury**
   in the top bar lists everything the guild owns, its state, and where it is.
9. Posting, signing up, dispatching, debriefing, ordering an exam,
   nominating or petitioning for the visiting examiner, signing a bill,
   sending someone after a party, marking missing or dead, and an
   assessment, a treatment or a signature in the infirmary are stamped.
   Each lands a stamp on its paper and uses one of your eight time slots.
   When the slots run out, those buttons switch off until you click **End Day**.
10. After the last day of each week a summary of the week appears, and after
   the last day of each month, the month's. The campaign lasts six months
   (`calendar.months_in_campaign`); after its last day the campaign summary
   follows, and the **Month summary** button in the top bar brings it back.
11. **Infirmary** in the top bar opens Sister Thole's room: four beds, who is
   in them, who she is keeping back at home, and anyone else with something
   on file.
   - **Assess** someone (5 copper, stamped) and she examines them: her report
     says what is wrong, and catches what they kept quiet, except from a
     practised liar who is not in pain, whom she catches on a second look.
     She will not name a hurt of the mind: she writes "low spirits; rest and
     broth" unless you ask her to look for hurts of the mind. Magical
     conditions she notes only as "cold to the touch, not mine".
   - Once she has found something that has to heal, she keeps them back and
     signs them fit two days after it heals (three after anything serious).
     **Sign fit** (stamped) sends them out sooner, over her advice. It goes
     on record. If the quest fails, they and their party take it hard, the
     injury gets worse, and she loses faith in you.
   - Each condition lists what treats it, in red: bed rest, nursing care
     (10 copper), temple healing (by severity) and surgery (80 copper), and
     a bed is 2 copper a night. With no bed free, rest happens at home at half
     the speed. The desk pays for what a guild quest did; they pay for the
     rest from their own coin, and may refuse. **Send home** frees a bed.
   - **Sit with them** is free, once a day: it eases a hurt of the mind a
     step. A fitted hand, hook or leg from the blacksmith gives back half of
     what a lost hand, foot or leg took.
   - Left alone, some injuries get worse, and a grave one can kill. People in
     pain sometimes come in on their own; the restless walk out of their
     beds, and she tells you who. Friends visit, which lifts spirits.
   - Everyone tires on the road and recovers in town, faster in a bed.
     Worn out, they are likelier to be the one hurt; exhausted, their spirits
     sink each day and they refuse work sooner.
12. Exams certify a rank. The guild holds F, E and D itself; the visiting
   examiner gives C, B and A, and S by petition. Everyone on the roster at
   the start is certified at the rank on file. Anyone who signs up is not,
   unless they passed The Mark at the desk.
   - **Order exam** in someone's file (stamped, paid from the desk: 5, 10
     and 20 copper for F, E and D). You run and sign the exams your rank
     allows (F at first); above that, Hugh Tallis runs it and signs it.
     Either way it opens as a scene: the rounds as they go on the left, won
     or lost, any harm, and what was said; the candidate, where the exam has
     got to, and the proctor's word on the right. No chances show.
   - The moves are numbered (keys 1 to 9 pick them, and every move is
     free). In an exam you run: **Next round**, **One more round** at the end
     of a part (up to two in an exam: a won round lifts the result, a lost
     one can hurt them), and **Call it**. Watching Hugh's, **Watch** lets him
     decide. You may **Call it** in any exam held in the guild, whoever runs
     it; someone who wanted to go on takes that hard, and Jory Brask minds
     you calling a bout he would have let run. A candidate short of courage
     may ask to stop, or refuse another round.
   - The result is stamped on the paper with the report: a clear pass, pass
     or narrow pass certifies the rank; a fail, or a clear fail, means 28
     days before they may sit it again, and failing a re-examination lowers
     the certified rank by one. **Step away** leaves it open; **Exam** in the
     top bar goes back to it, and whoever runs it finishes it tonight. Anyone
     hurt goes straight to the infirmary, and an exam can kill.
   - Ambitious adventurers come to the desk asking to sit their next exam,
     at their own cost, harm included. Saying yes opens it.
   - Every three months the visiting examiner, Thava Sorn, comes for the last
     five days of the month. A notice says so four weeks ahead, and the top
     bar shows her days. Until the day before she comes, **Nominate** in a
     file (stamped) puts someone forward for C, B or A; someone certified A
     can be petitioned for S. When nominations close she posts a seat list:
     three a day by seniority, with the other desks' nominees, and an A or S
     exam alone on its day. Those not seated wait for her next visit.
   - On their day, your candidates leave for the quarry; the tracking book
     shows them there. You cannot play her exams. They come home with her
     report as a notice. **Argue it** in their file tells her she was wrong,
     once; it never changes her result, and costs her trust in you.

With a file open, the F3 overlay starts with that person: their trust,
liking, patience and where their morale settles, each memory as it sits
today, and, for the last lines they said, every line that could have been
chosen with its score, which were dropped for being heard that week, and the
words filled in. It also counts the lines still marked as drafts.

The F3 overlay lists every adventurer's true rank, best class, skills,
loyalty, morale and pay, each applicant's patience, each party's fit score
(with what kit from the armoury added), roll, outcome, real return day and
armoury kit, what each search will find, every tradesperson's standing, the
true rank, party size, and hazards of every quest, and each waiting client's
patience, purse, and beliefs. It also lists every condition each person
carries, known or not (hidden, unfelt, or not yet admitted), their fatigue
and own coin, who Sister Thole is keeping back, her own spirits and trust in
you, and what the infirmary has seen: bed-nights, deaths in town, and
conditions kept quiet at debriefs. Under EXAMS it lists every exam: who ran
and signed it, each round's roll against its chance and any harm roll, and the
result's margins and reasons; and each of the examiner's visits, with your
nominations and their seniority, the other desks' nominees, the seats, and who
waits. While it is showing, the dispatch form also shows the fit of the party
and armoury kit you have ticked.

## 4. Run the tests

### In the editor

Open the **GUT** panel at the bottom of the editor and click **Run All**.
Settings come from `.gutconfig.json`, which points GUT at the `tests/` folder.

### From the command line

Run these from the project folder, the one containing `project.godot`.
Import the project first, so Godot knows about every script. Do this again
whenever scripts have been added or renamed (after a `git pull`, say):

```bash
godot --headless --import --path .
```

Then run every test:

```bash
godot --headless -d -s addons/gut/gut_cmdln.gd --path .
```

**Read the output; do not rely on the exit code alone.** GUT exits with code 0
even when it found no tests at all. The end of the output should look like this:

```
Totals
------
Scripts              55
Tests               581
Passing Tests       581
...
---- All tests passed! ----
```

Check that the number of tests is what you expect, that nothing is listed as
failing, and that no `ERROR` or `WARNING` lines appear above the results.

## 5. Watch a random campaign

`tools/play_month.gd` plays the campaign with random legal actions, like a
careless clerk, and prints each week's summary, each month's, and the
campaign's. `--months=N` plays a shorter or longer campaign than tuning.json says:

```bash
godot --headless -s tools/play_month.gd --path . -- --seed=42 --months=3
```

Change the seed for a different campaign. The same seed always gives exactly
the same campaign. At the end it reports the infirmary: bed-nights and beds
taken a night, deaths in town, and how many conditions were kept quiet at
debriefs. Then the exams: how many were sat at each rank and where, passed,
stopped, and deaths in exams; and for each of the examiner's visits, the seats
filled, how many were yours, and who was left waiting.

Add `--lines` for the line report: how many lines were said in chats, the
share of each of the cast's answers that came from the generic fallbacks
(the aim is under 30% once all twelve have their own lines), any line heard
again within 7 days (there should be none, apart from times when every line
that fitted had been heard that week), lines heard again within 28 days,
and the lines never said:

```bash
godot --headless -s tools/play_month.gd --path . -- --seed=42 --lines
```

### Take screenshots

`tools/screenshot.gd` plays a few random days, waits for everyone to reach
their places, and saves a picture of the screen. With `--dialogs` it also
saves an interview, the dispatch form, an adventurer file, a debrief (a few
questions in, and haggling over the haul), and the armoury; if anyone is
waiting to sign up, the sign-up form and the new recruit's file (`--days=0`
catches Tamsin on day 1); and, when that day has them, a bill of sale (with a
haggle under way), a request at the counter, and a search order; and the
infirmary with a bed taken and her report, that person's file, and the
dispatch form asking to sign them fit. Then the exams: The Mark at the
sign-up desk (with `--days=0`), a file with its exam controls, an exam Hugh
runs, mid-way and finished, the file after, the examiner's visit announced,
a file with **Nominate**, the seat list, the tracking book with someone at
the quarry, F3's exams, and her report. It needs
a display, so not `--headless`:

```bash
godot -s tools/screenshot.gd --path . -- --seed=42 --days=4 --out=shots --dialogs
```

On Linux without a screen, put `xvfb-run -s "-screen 0 1280x720x24"` in
front. `--wait=SECONDS` changes how long it lets people walk first (default 4).

## 6. Change tuning values

Every number the simulation uses lives in `data/tuning.json`, under a
descriptive name. Edit a value, save the file, and run the game or the month
script again. No code needs changing.

| Section | What it controls |
| --- | --- |
| `calendar` | Days in the month, days per week, time slots per day, months in the campaign (0 for no end) |
| `slot_costs` | Slots used by each stamped action |
| `intake` | How many new clients arrive each morning (fewest and most) |
| `quota` | Quests to complete each week |
| `party` | Smallest and largest party |
| `fit` | The fit score: the starting value, each adjustment (including each skill point above 1, someone filed in the wrong class, and high or low morale), and the 5 to 95 limits |
| `roll` | The range of the outcome roll |
| `tiers` | Each outcome tier: its lowest margin, work and pay multipliers, harm, and lateness. Listed best first; the last tier catches everything below. |
| `duration` | Fewest work days, and the extra day for coming back hurt |
| `injury` | Days in town to heal from the general Hurt and Badly hurt |
| `conditions` | Whether fates give named conditions (`named`) and whether people hide them (`hiding`, `hide_at`, `hide_pain_weight`), the chances of a loss, grave-cold and a hurt of the mind, and of dying of a grave condition left untreated |
| `fatigue` | How much a day away tires them, how much a day in town or in a bed restores, the bands, what each band costs the fit, and what being worn out or exhausted does |
| `infirmary` | Beds, home rest at a share of the speed, Sister Thole's clearing days, and the chances of walking in, walking out and being visited |
| `requests` | How likely someone is to do as you ask when you send them to a room, by loyalty and discipline |
| `coin` | What an adventurer's own coin starts at when their sheet's inventory has none |
| `overdue` | Days overdue before complaints start, and back pay for a party wrongly marked dead |
| `money` | Starting desk budget and purse, guild fee percentage, commission, and what the infirmary charges |
| `exams` | A round's chance (`base`, `per_rank_gap`, `per_skill_point`, `per_attribute_step`, `nerves`, and the 5 to 95 limits), the extra rounds a push may add, Jory's shoulder (`shoulder_lock_percent`, `shoulder_lock_rise`), the wait after a fail, each exam's cost, the harm rows in the guild and away (by how far the exam is above their true rank), when the ambitious ask to sit one, the highest rank the clerk signs at each clerk rank, and what an S petition needs |
| `clerk` | The clerk's rank, which sets what they may sign |
| `examiner` | How many months between visits, how many days she stays, how far ahead she is announced, seats a day, and the seniority weights (per quest, per week in the guild, per year before joining) |
| `desks` | How many nominees each of the other desks puts forward at a visit |
| `interview` | Clients' patience and what each question costs, the overnight loss, how far the rank moves the price, and how often a client knows the truth |
| `haggle` | How far above their opening a client will go, the size of a small and a big push, how far they meet you, and rounding |
| `loyalty` | Starting loyalty for anyone whose sheet does not give one, and the loyalty at or below which someone leaves the guild at the end of a week |
| `morale` | Starting morale for anyone whose sheet does not give one, the high and low thresholds, and how far it drifts back each morning |
| `sign_up` | Applicants' patience at the desk (unless their sheet sets it), what each question costs, and the overnight loss |
| `chemistry` | How strangers get on (from sociability), and how far and fast a pair warms up from quests finished together |
| `temperament` | The score for a trait a sheet leaves out, how likely a brave party is to press on from a Retreat, what counts as undisciplined and a long job, the empathy that scales a friend's injury, and the honesty needed to own up to a hidden hazard |
| `work_requests` | How often someone asks for work, how many a day, how long before they ask again, and the ambition that makes them ask for harder work |
| `refusal` | The spirits, dread, rank gap and courage that make someone refuse a job |
| `growth` | Experience for a completed or failed job, how much a job above their rank counts, each growth speed, and the experience to reach each next rank |
| `attributes` | The baseline score, and what each point above it does: Strength's loot, Dexterity's and Intelligence's fit (and its cap), the Constitution that heals faster, Wisdom's hazard relief (and its cap), Charisma's pull on strangers |
| `field_skills` | The rating that makes someone an expert, and how much an expert takes off a hidden hazard on their skill's tags |
| `stories` | The most story beats that can happen in one morning |
| `loot` | Extra loot for harder quests, what adventurers ask for it (a percentage of its value), how much more a grasping seller asks, how often a piece is worn or fine, and what each state is worth against a sound one |
| `trade` | How often a tradesperson visits and how much they carry, what they pay and charge at standing 0 and 100, how bills, waiting, and being sent away move standing, the commission on a sale, and where each greeting begins |
| `bargain` | The haggle itself: rounds, the terms a big and a small zone win, how many zones of each, their widths for a case that lands strong, fair, weak or backfires, what a miss and a weak or backfiring case cost in temper, where the mood words begin, the most terms before a bargain counts as hard, and how fast the needle sweeps (and how much faster each round) |
| `loot_bargain` | Haggling with a party: the least they take (a percentage of what the haul is truly worth, less for a loyal seller, more for one saving toward something), how a seller's Persuasion narrows the zones, their temper, and the loyalty, courage, ambition and morale that make each case land |
| `trade_bargain` | Haggling with a tradesperson: how much more they give per point of standing, the size of order that counts as big, and the standing a hard bargain or a walk-off costs |
| `debrief_talk` | How each member is judged at a debrief (skill on the job's real tags, rank against the job's, courage when a hazard was hidden, pressing on) and the bands that makes, the feelings that make friends and grudges, the Deception that makes a liar smooth, and how often talk from the road turns up a rumour |
| `search` | The news runner's risk and wound chance, how late a rescue may be and still save lives, its fit bonus, and its work days |
| `memory` | How memories fade: half-life by an event's size, the stretch for strong feelings, when a memory counts as faded or is strong enough to bring up, how hard fresh memories pull where morale settles (and the cap), the floors for defining memories, who counts as a friend, the strength of backstory, and each outcome tier's size |
| `bond` | Trust and liking toward the clerk: where they start, the trust lost when someone blames the clerk for a friend's harm, the trust at which a refusal with a reason is welcome, and the trust gained by confiding |
| `talk` | Patience for talk: the daily allowance and what moves it, and when it counts as low; the days before a line may be heard again; the most trust and liking talk can raise in a day; the trust a guarded fact or a dread needs, and what pressing takes off; how many quests and people show before "Others..." |

`fit.max_armoury_bonus` caps what kit from the armoury adds, and each row of
`tiers` has a `loot` count.

**The tests do not read `data/tuning.json`.** They use their own copy of the
brief's starting values, `tests/fixtures/tuning_brief.json`, so tuning the game
never breaks them. If you add a new key to `data/tuning.json`, add it to the
fixture too; a test checks that both files have the same keys.

The other data files hold content:

| File | Holds |
| --- | --- |
| `data/classes.json` | The ranks, the eight tags (with their on-screen label, the debrief line used when a tag was a hidden hazard, where loot from that kind of job comes from, and three rumours a client may pass on), and the 12 classes |
| `data/quests.json` | 48 quests, ranked F to C, each with its client and, for some, the client's own rumour about a hidden hazard |
| `data/adventurers.json` | The six adventurers on the roster from day 1: greetings, goodbyes, and their backstory facts. Also the lines anyone says when their sheet has none of its own (`injury_lines`, `default_voice`), and how anyone takes what happens to them (`default_reactions`) |
| `data/cast/*.json` | The twelve characters who come to the desk to sign up, one full character sheet each |
| `data/talents.json` | What each talent does, as effects the game knows (see below) |
| `data/dialog/quest_intake.json` | The conversation at the front desk |
| `data/dialog/sign_up.json` | The conversation at the sign-up desk |
| `data/dialog/work_request.json` | Someone from the hall asking for work |
| `data/dialog/adventurer_talk.json` | The chat in an adventurer's file: a hub of topics, Business, and lines drawn from the line bank |
| `data/dialog/debrief.json` | A returning party's debrief: the gist, the questions about the job, the party and the haul, and the haggle |
| `data/dialog/trade_talk.json` | Talking terms with a tradesperson over a bill of sale |
| `data/talk/topics.json`, `data/talk/approaches.json` | The chat's topics (heading, label, patience cost, and what the clerk says to raise each in each approach) and its three approaches (patience, liking and trust, and the temperament rules for how each lands) |
| `data/lines/generic.json` | The lines anyone may say: the fallbacks for every topic and every remembered event, and mood asides. Also the clerk's file wording for each event (`file`), used by recall |
| `data/memory/appraisal.json` | How people feel about what happens to them: a base feeling for each event and part, temperament rules, tastes, and closeness (see `sim/memory.gd`) |
| `data/items.json` | The item categories, every piece of gear, consumable, and loot (its value, what it helps against and by how much, and any wounds it soaks), which loot each tag gives, and the armoury at the start of the month |
| `data/traders.json` | The five tradespeople: their starting standing, how they haggle (`bargain`: their temper, the most they give at standing 0 in percent, how much narrower they make the zones, and the cases they are soft and hard on), what they buy and at what share, what they sell (some only to friends), and their greetings by how they feel about the guild |
| `docs/cast/*.md` | The same twelve characters as design documents, for reading. A test checks that each one's "At a glance" table agrees with its JSON |
| `data/exams.json` | Every rank's exam: its venue (the guild or away), days, the moves allowed, and its parts and rounds, each testing a skill, attributes, a temperament or talents |
| `data/desks.json` | The other desks that nominate for the examiner (Odo Fenn, and two placeholder names), and the names their nominees are drawn from |
| `data/staff/*.json` | The staff: Sister Thole, and for exams Hugh Tallis, Jory Brask and Thava Sorn |
| `data/reports/exam.json` | Exam report templates, for the clerk, Hugh and Thava |
| `docs/design/*.md` | The rooms build plan, and the conversation system's requirements and the build brief for its first stage |

## Project layout

```
addons/gut/      GUT test framework (third-party, MIT license, do not edit)
data/            JSON content and tuning numbers, including conditions.json and
                 treatments.json, staff/ (one record per member of staff) and
                 reports/ (report templates, by kind and by who writes them)
sim/             The simulation: plain GDScript, no nodes or UI, testable headless
  simulation.gd    The whole game state and every player action. The screen reads only view()
                   and conversation_view().
  dialog_script.gd A conversation graph from data/dialog/, and its validator
  conversation.gd  One conversation as it happens: the transcript, choices, and patience
  interview.gd     The front desk: the client's beliefs, the posting form, the price, haggling
  sign_up.gd       The sign-up desk: the applicant's words and the sign-up form
  hall_talk.gd     Chatting with an adventurer in the hall: topics, approaches, and their answers
  line_bank.gd     Every line someone may say in a chat, and how one is chosen
  clerk_knowledge.gd  Everything the clerk has seen, been told, or written down
  debrief_talk.gd  A returning party's debrief: what they say, how they shade it, and their price
  bargain.gd       One haggle: cases, the bar's zones, strikes, temper, and the hidden limit
  trade_talk.gd    Talking terms with a tradesperson over a bill of sale
  reactions.gd     How loyalty, morale, trust and liking move when things happen to someone
  event_log.gd     Everything that has happened, written once as it really happened
  memory.gd        Each person's memory of an event: how they feel about it, how it fades,
                   and where it makes their morale settle
  chemistry.gd     How well a pair, and a party, work together
  talents.gd       What a party's talents add up to
  work_request.gd  Someone asking for work at the desk
  growth.gd        Experience, rank-ups, attribute gains and milestones
  attributes.gd    What the six attributes do
  field_skills.gd  What an expert's field skills do
  story.gd         A story beat: its schema, its checks, and the scene at the desk
  calendar.gd      Months, weeks, days, and time slots
  quest.gd         One quest, its client, its posting form, and its status
  adventurer.gd    One adventurer or applicant: the truth (best class, skills, loyalty,
                   morale), the file (class and rank on file, notes), conditions,
                   fatigue, their own coin, pay
  conditions.gd    Named conditions: what a fate brings, hiding, effects, and the checks
                   on data/conditions.json
  staff.gd         One member of the guild's staff, such as Sister Thole, and how they stand
  bias.gd          Every staff bias rule, by id, as code
  test_run.gd      One run in a room, for now an exam: its rounds, log, result and generator
  exams.gd         A round's chance, harm rows, margins and bands, and the checks on exams.json
  requests.gd      Whether someone does as you ask when you send them to a room
  party.gd         A group sent on a quest or after another party, with its hidden outcome
  market.gd        Tradespeople: standing, how they greet you, how they haggle, and their prices
  loot.gd          Loot from a quest and its wear, and what kit adds to the fit and soaks of the harm
  search.gd        What a news run or rescue finds
  fit.gd           The fit score
  outcome.gd       Tiers, work days, days away, and harm
  money.gd         Client payments, guild fees, desk budget, purse
  debrief.gd       A debrief's paperwork, its words for the truth, and a search's report
  week_stats.gd    One week's figures
  summary.gd       Text for the weekly and monthly summaries
  game_data.gd     Loads and checks the JSON files
  tuning.gd        Reads numbers from tuning.json
  sim_math.gd      Rounding rules
ui/              The screen, all built in code. Panels only read sim.view().
  main.tscn        The one scene: a bare Control with main.gd attached
  main.gd          Builds the screen, sends clicks to the simulation, redraws
  hall_scene.gd    The hall seen from the desk: people, the counter, bubbles, clients
  hall_person.gd   One person in the hall: breathing, blinking, walking, clickable
  top_bar.gd, board_panel.gd, intake_panel.gd (the front desk),
  tracking_panel.gd, day_log_panel.gd     The other areas of the screen
  modal.gd         Base for dialogs that open over the screen
  conversation_view.gd  A conversation on screen: lines, numbered choices, keys 1 to 9
  interview_dialog.gd   Seeing a client: the conversation beside the posting form
  sign_up_dialog.gd     Seeing an applicant: the conversation beside the sign-up form
  haggle_bar.gd, bargain_box.gd
                   The haggle's bar with its sweeping needle, and the box around it
  dispatch_dialog.gd, debrief_dialog.gd, file_dialog.gd,
  notice_dialog.gd The dispatch form (with kit), debrief (a talk beside its sheet), adventurer file
                   (with its chat, any request, and exams), and summaries,
                   back-from-the-dead, departure and examiner notices
  trade_dialog.gd, armoury_dialog.gd, search_dialog.gd
                   The bill of sale, the armoury ledger, and the search order
  infirmary_dialog.gd  Sister Thole's room: beds, who she is keeping back, orders, reports
  exam_dialog.gd   An exam as it happens: the round log, the candidate, numbered moves,
                   and the result stamped with the report
  stamp_mark.gd    The stamp that lands on stamped paperwork
  debug_overlay.gd, debug_text.gd         The F3 overlay
  ui_kit.gd        Colours, fonts, the theme, and small builders
  art/             Pixel art painted in code at start-up; there are no image files
    pixel.gd         Painting helpers: rectangles, dithering, outlines, scaling
    palette.gd       The colours the art uses
    figures.gd       A figure for each class and for townsfolk, drawn as rows of letters
    hall_art.gd      The hall, the tables, the counter, the desk top, the fire, the cat
    ui_art.gd        The tray, ledger, and notepad frames, top-bar icons, pins, tick boxes
  fonts/           Vollkorn (text) and IM Fell English SC (headings), with their
                   SIL Open Font License files
tests/           GUT tests for everything in sim/, a test that plays a month
                 through the screen's buttons, tests for the hall and its art,
                 and tests/fixtures/ (the brief's tuning, and a small
                 conversation graph for the engine's tests)
docs/cast/       The cast's character sheets, as design documents
docs/design/     Build plans: rooms-build-plan.md (the eight stages of rooms and testing),
                 and the conversation system's requirements and stage 1 build brief
tools/           play_month.gd and the random player it uses, line_report.gd (the line
                 report for play_month.gd --lines), and screenshot.gd
project.godot    Godot project settings (1280x720 window, nearest-neighbour textures)
.gutconfig.json  GUT settings used by both the editor panel and the command line
```

The `.uid` file next to each script is Godot's id for that script. Keep them
in Git alongside the scripts.

## Rules the brief left open

Where the design brief was silent, the simulation uses the simplest
behaviour. Each choice is listed here.

**Money**

- Guild fees are paid into the desk budget. Exams the clerk orders or nominates for, and back pay, come out of it.
- Back pay can push the budget below zero. An exam is refused if the budget cannot cover it.
- Client payments and guild fees are rounded to whole copper, halves up.
- Back pay is charged once per returning party, not per member.

**When results count**

- A party's results count when you stamp its debrief, not when it walks in.
  That covers pay, commission, the weekly quota, completed, failed, and
  expired counts, injuries, deaths, and rating accuracy. Counting on arrival
  would give away the outcome in the top bar before the debrief.
- The deadline check for a success uses the day the party arrived, not the debrief day.
- A failed quest goes back on the board at its debrief. If its deadline has
  passed by then, it counts as failed only, not as expired as well.

**Time and healing**

- A quest expires the morning after its deadline day, where the deadline day is
  the arrival day plus `deadline_days`. A quest that is out with a party never
  expires in the morning; its deadline is checked when the party arrives.
- Returned adventurers wait in the hall and cannot be sent out until their
  party is debriefed. They can still sit an exam.
- Healing counts days in town from the morning after arrival. Someone who
  comes back Hurt on day 10 is healthy on day 13; Badly hurt, on day 17.
- Healing pauses while an adventurer is away. A new injury restarts the count,
  and a lighter injury never replaces a worse one.
- The extra day for coming back hurt applies to anyone hurt when the party
  returns, including someone who was already Hurt when sent out.
- Since rooms stage 1, each named condition heals on its own count, and
  someone's healing time is that of the slowest. Lasting harm and losses never
  heal. A hardy Constitution and a medic in the party each take a day off
  every condition gained on the trip, as before.

**Conditions and the infirmary (rooms stage 1)**

The rooms plan (`docs/design/rooms-build-plan.md`) decides most of these, by
the numbers in its section 15. The rest are this build's.

- Conditions replace Hurt and Badly hurt (D1). `condition` and
  `heal_days_left` are worked out from them, and `injure()` adds a general
  Hurt or Badly hurt, so older code keeps working. Only wounds, sickness and
  fatigue count toward Hurt and Badly hurt, or slow a party home: lasting
  harm, losses, hurts of the mind and magical conditions work through their
  effects alone, so Hob's knees never mark him Hurt.
- Each condition keeps apart whether its holder knows of it, hides it, and
  whether it is on file. Only what is on file reaches the screen (D27).
  Someone hides a new condition if their courage and ambition, less 15 for
  each point of pain, come to 0 or more above the middle; a hurt of the mind
  is hidden by those who mask their spirits. Nobody hides what they do not
  feel, what stops them going out, or a visible condition of severity 3 or
  more (D28). Nobody mentions a hurt of the mind at a debrief.
- The dispatch form offers people by what is on file. Someone sent out with a
  condition you did not know of that stops them going says so at the desk;
  it costs no slot, and it goes on file.
- Sister Thole keeps someone back only once she has assessed or treated
  them. Someone who came back hurt and was never assessed can be sent out as
  before, at a cost to the fit. She signs them fit her clearing days after
  every condition she knows of that heals has healed; nothing unknown moves
  the date.
- There is one way to overrule her: **Sign fit** (stamped), from her room,
  the file, or the dispatch form. It lasts until they next leave town and goes
  in the inquiry record (D33). A quest counts as going well only if it was
  completed on time.
- An assessment's report comes back at once: she examines them while you
  wait. Later reports, from tests run during the day, arrive the next morning.
- Low spirits: she lists a hurt of the mind only if you ask her to look for
  hurts of the mind, or name that one. A patient telling her outright, at
  trust 70 or more in her, waits for the conversation system.
- A magical condition she finds but cannot name shows on file as something
  cold to the touch, with no treatment offered, until the Magic Room can name it.
- Loyalty stands in for trust in the clerk (D3): someone sent to be assessed
  or treated goes with a chance of 80, plus half of every point of loyalty
  above 50, plus a quarter of every point of discipline above 50, at least 10
  in 100. Their regard for the staff joins in when staff become characters.
- Adventurers have their own coin (D2), from the Coin in their inventory or
  20 copper, plus their share of each completed quest less what they send
  home. The desk pays for assessments you order and for treating anything a
  guild quest did; they pay for the rest, and may refuse for the cost.
- A bed is paid for each night by whoever pays for the treatment. They go
  home when nothing being treated is left; temple healing cures the next
  morning, surgery after its bed days. With no bed free, bed rest happens at
  home and saves half the days, rounded down.
- Fatigue rises by `fatigue.per_quest_day` for each day away, and falls each
  morning in town. Worn out, a member counts a tenth more when the tier picks
  who is hurt; exhausted, their spirits sink by a point a day instead of
  drifting back, and they refuse work at morale up to 15 above the usual line.
- After a death or a partner badly hurt, a survivor may come home with a hurt
  of the mind: grief if they were fond of the dead, battle shock if their
  courage is under 40, otherwise nightmares; shaken after a partner badly hurt.
  Grave-cold comes only to those hurt on an undead quest.
- Someone in pain may walk in on their own; they are assessed free and put to
  bed for rest if one is free. Anyone ambitious and undisciplined (ambition 60
  or more, discipline under 50) may walk out of a bed, and she reports it by
  name. The first friend in town who is fond of someone in a bed visits each
  day.
- Sitting with someone (D4) eases their worst hurt of the mind a step, free,
  once a day. A fitted limb gives back half of what its loss took. Limbs are
  for the infirmary and cannot be sent out as kit.
- Every new roll (fates into conditions, hurts of the mind, worsening,
  walk-ins, walk-outs, whether someone does as asked) uses a generator of its
  own, so the main rolls of an old campaign do not move.
- The events the conversation system will read (the rooms plan's section 14)
  wait for its event log.
- In the tests' fixture, named conditions, hiding, fatigue's costs, walk-ins,
  walk-outs and the new chances are all off, so the older tests play as they
  did. The tests for this stage turn them on.

**Exams and the examiner (rooms stage 2)**

The rooms plan decides most of these (D5 to D14, D22, D24 to D26, D29 to
D32). The rest are this build's.

- The rank test is gone (D5). Only an exam changes a certified rank (D6), and
  the starting roster begins certified (D7). The clerk's rank comes from
  `clerk.start_rank` (D8) and `exams.clerk_authority` sets what each rank may
  sign; at rank 0 that is F, so Hugh Tallis runs E and D.
- A round is won on a roll at or under its chance (see `sim/exams.gd`): the
  gap between true rank and the exam's, the round's skill and best attribute,
  conditions and fatigue, nerves (courage under 40 with ambition 60 or more),
  a temperament the round tests, and a talent it names. A part needs half its
  set rounds, rounded up; its margin is rounds won less that, and an exam with
  two parts takes the lower margin (D26). A push adds a round (D24): won, it
  adds one; lost, it only rolls for harm. The signer's bias steps move the
  margin, each with its reason in the report.
- Harm comes only from a lost round that can hurt, by venue and by how far
  the exam is above their true rank. It gives named conditions everyone saw,
  so on file at once. Anyone hurt in the guild goes straight to the
  infirmary. A death two or more ranks above their true rank goes in the
  inquiry record.
- A candidate with courage under 40 asks to stop after losing two rounds of a
  part, and will not take another round. One with courage or ambition of 60
  or more who is called before the end takes it hard.
- An exam left open at the end of the day is played out by whoever runs it
  (D10); one the clerk was running, by Hugh, who signs it (D30). A booked
  candidate is busy until the next morning, or for the exam's days (D22),
  and cannot be dispatched or sit another exam.
- Whoever pays for an exam pays for the harm it does (D29). Someone who asked
  to sit one pays from their own coin, and asks only if they can.
- Someone sent on a quest rated two or more ranks above their rank on file
  goes in the inquiry record. A death at a rank the clerk certified goes there
  too.
- The other desks' nominees are names with a rank (6 in 10 for C, 3 for B,
  1 for A) and a seniority of 10 to 60, drawn on the visit's own generator
  (D9). Seats go to A and S first, one a day, then C and B three a day by
  seniority, ties to the earliest nomination (D13). Someone not in town on
  their day misses their seat.
- A seated candidate's cost falls due on their day: the desk's for the
  clerk's nominations, theirs for their own. The examiner plays the exam out
  when they leave; nothing follows until they come home with her report.
  Anyone still away at the campaign's end is settled on the last day (D32).
- Asking to be nominated works like asking to sit an exam: saying yes puts
  them forward, at their cost.
- `years_adventuring` counts paid work a guild would count before joining:
  a guild hall, a garrison or militia, or laying the dead for pay. It is
  drafted from each cast document and listed as a warning for review.
- Every exam and visit uses a generator of its own, so the main rolls of an
  old campaign do not move. In the tests' fixture the examiner's visits are
  every three months, so a one-month test campaign sees none unless a test
  asks for one.

**Deaths and the tracking book**

- If every member of a party dies, it never returns, like a wipe-out. This can
  happen to a lone adventurer in a Disaster, or in a Bad failure's 25% death roll.
- Deaths in the summaries are the ones the desk knows about: those reported at
  a debrief, and the members of a party you mark dead, counted when you mark them.
- Marking a party dead settles its quest as failed. The quest goes back on the
  board if its deadline has not passed.
- If a party you marked dead comes back, the desk pays 50 copper in back pay and the
  survivors rejoin the roster. Their debrief tells the story, but the quest was
  already settled, so it pays nothing and does not count again.
- Complaints are counted at the end of each day, one for each party more than
  3 days overdue and not marked missing. The next morning's log mentions each one.

**Quests and ratings**

- Each morning's clients are drawn at random from the quests not seen yet, so
  each quest arrives at most once a month.
- The hidden hazard penalty applies even when a member's class happens to cover that tag.
- Rating accuracy counts each debriefed quest once, comparing your rating with
  its true rank. It reports exact matches and ratings within one rank.

**Clients at the front desk**

- Talking at the desk uses no time slots. Posting uses one, as before.
- A client's patience is drawn when they arrive, between `patience_min` and
  `patience_max`. Each question costs `patience_cost.question`, a small push
  for more money `haggle_small`, a big one `haggle_big`, and pushing past
  what they can pay costs `over_ceiling` on top. Arguing a rank above their
  own estimate costs `patience_per_rank_above` for each rank step not argued
  before, so changing your mind back and forth is free.
- Patience is shown only as a word: Patient from 60% of their starting
  patience, Restless from 30%, then Losing patience. At none, they say so
  and walk out, and the quest is lost. It counts as walked out in the summaries.
- Each night, everyone still waiting loses `overnight_patience_loss`. Someone
  with none left goes home overnight, which also counts as walked out. This
  keeps a client with no deadline from waiting all month.
- Seeing a client again picks up the same conversation.
- What a client says about trouble, about how hard the job is, and about how
  many hands it needs comes from what they believe, drawn once when they
  arrive. A client knows of a real hidden hazard `rumour_true_percent` of the
  time, and otherwise sometimes (`false_rumour_percent`) frets about trouble
  that is not there. A client is right about the job being harder or easier
  than they claimed `difficulty_true_percent` of the time; a client who does
  not know sounds just like one whose estimate is right. They guess the party
  size right `party_hint_true_percent` of the time, and are otherwise one off.
- The choices on offer never depend on the hidden truth, only on what has
  been said and what is on the form. Only the client's words can.
- The client opens at the quest's `reward`, which is what they would pay at
  their own estimate of the rank. Each rank you rate it above that multiplies
  the price by 1.4 (`rank_price_percent`), for at most two ranks
  (`max_rank_steps_above_claim`); each rank below divides it. Prices are
  rounded to 5 copper.
- A push asks for 10% (small) or 25% (big) more than their current offer. Up
  to their hidden ceiling (10% to 40% above their opening), they meet you
  halfway, and agree outright if halfway is within 5 copper of what you
  asked. Past it they refuse, but edge a third of the way toward their
  limit. At their limit, they say it is their last word. The push lines stay
  on offer until the fee is agreed, so they never give the ceiling away.
- Agreeing the fee settles the rank. The client pays the agreed fee, times
  the outcome's pay multiplier.
- The recommended party size is shown on the board and the dispatch form.
  With the brief's tuning it has no effect on the outcome (the fit's size
  adjustments are 0). The debrief says how many the job really needed.
- Turning a client away is free, from the desk or in the conversation.

**The screen**

- The posting form, the dispatch form, and a board note's hover text show
  "Back in about N days", the trip the client described (there, the work, and
  back). This is the same date the tracking book shows as Expected.
- Buttons for stamped actions switch off when no time slots are left. Talking,
  Turn away, and End Day stay on.
- A debriefed quest that returns to the board shows what the debrief told you,
  each fact once asked: its true rank, the party it needed, and any hidden
  hazard someone owned up to.
- Every stamped action lands a stamp mark on its paper: POSTED on the posting form,
  DISPATCHED on the form, DEBRIEFED on the returned party's bubble, ORDERED on
  the file or the sign-up form for an exam, NOMINATED and PETITIONED on the
  file, SIGNED on the sign-up form and on the bill of sale, SENT on the search
  order, and MISSING or DEAD on the tracking book row. An exam's result
  (PASSED, FAILED, STOPPED or DIED) is stamped on the exam's paper, though its
  moves are free. The mark shows for
  0.7 seconds, with clicks held, before the screen moves on.
- A file can be opened for anyone in the hall, including those waiting for a
  debrief. Someone away cannot be looked up until they are back.
- Notes are saved when the file is closed, and before an exam is ordered.
- Every conversation, and each client's beliefs, draw from a random number
  generator of their own, seeded from the month's seed and the conversation.
  A replayed month says the same things, and talking never changes the rolls
  that decide outcomes.
- A chat in the hall opens with what is on their mind, or a greeting, and
  ends with a goodbye, or an excuse when their patience runs out. Each story
  of their past (an open backstory fact) is told once; once told, it stays
  told, and asking again brings a reminder that they have told you.
- Each summary, and each back-from-the-dead notice, shows once in its own
  dialog. The month summary can be opened again from the top bar.

**The hall**

- The hall shows only what `sim.view()` gives: who is in town, their class
  and condition, and which parties wait for a debrief. The view lists each
  waiting party's survivors by id as well as by name, so they can stand
  together at the counter.
- A person's skin and hair come from their id, so they always look the same.
  A class the art has no figure for is drawn as a Fighter.
- Each adventurer keeps their place in the hall for as long as they are in
  town. There are twelve seats and spots by the walls; anyone past twelve
  stands along the back wall.
- A party at the counter can hide people at the tables behind it until it is
  debriefed. Its bubble lists everyone in it.
- Each client waiting at the front desk stands at the counter as one of the
  townsfolk, to the right of any returned parties, until their quest is
  posted or they leave. Clicking them is the same as See client. A client's
  face comes from their quest's id, so their figure, their card on the desk,
  and the interview all show the same person. When the counter is crowded,
  everyone there stands closer together.
- The art, people's breathing and blinking, and where they stand use none of
  the simulation's random numbers, so a seeded month plays out the same.

**The campaign**

- `calendar.day` counts across the whole campaign: day 29 is the first day of
  month 2. Weeks are counted within each month, so a week never runs across two
  months; the top bar and the summaries say "Month 2, week 1".
- Each month starts with every quest back in the pool, except those at the
  desk, on the board, or away. A quest that comes in again gets a new id
  (`q001-m2`), and its client is drawn afresh. Each story of past work can be
  told again.
- A month's summary counts its own weeks, and rates only the quests debriefed
  that month. A one-month campaign ends with its month summary alone.

**Signing up**

- Applicants arrive on the morning of their `arrives_day` and wait at the desk.
  Their patience is set by their sheet, or drawn between `sign_up.patience_min`
  and `patience_max`. Each question costs `sign_up.patience_cost.question`, and
  each night costs `sign_up.overnight_patience_loss`. Run out, and they leave
  for good. Turning them away is free and also for good. Both count as
  applicants lost in the summaries.
- Writing a class or a rank on the form is free. Signing is stamped and needs both.
- The rank on file is the clerk's own judgement and changes nothing in the
  simulation, which always uses the true rank. It shows in the file and on
  the hall tooltip. The Mark at the desk is the same F exam as one ordered from a file.
- The class on file decides how they are drawn. If it is not their best class,
  every party they join loses `fit.per_misfiled_member`.
- Everyone on the roster from day 1 is filed in the class that suits them,
  rated at their claim, and rates 1 in each of their class's tags, so they
  play exactly as before.
- Everything an applicant says comes from their own sheet. The choices on
  offer never depend on their true rank, best class, skills or spirits.

**Pay, loyalty and morale**

- When a completed quest is debriefed, the client's payment less the guild's
  fee is split evenly between the survivors, rounded down. This is the money
  the desk never kept, now recorded. Someone with a fund (Tamsin's mill fund)
  puts their `sends_home_percent` of each share toward it.
- Loyalty, morale, trust and liking run from 0 to 100. What moves them is
  named in `Reactions.EVENTS`: being signed, rated below or above their claim,
  filed in another class, sent on a tag they dread, sent out with someone,
  paid, paid less than the slip promised, hurt, a friend hurt, and so on. Each
  sheet says how its character takes each one; anyone else takes it as
  `default_reactions` says.
- A reaction marked `once` counts only the first time.
- Each morning, morale drifts `morale.daily_drift` back toward where it
  settles: where it started, moved by fresh memories (see "Memory and the
  bond" below). Morale at or above `morale.high_at` adds
  `fit.per_high_morale_member` to the fit; at or below `morale.low_at` it costs
  `fit.per_low_morale_member`.
- Loyalty is loyalty to the guild: it decides whether they stay. Trust and
  liking are their bond with the clerk, kept apart from it.
- Asked how they are keeping, someone in low spirits says so, unless their
  sheet says they hide it (`masks_morale`).

**Who works with whom**

- A pair's chemistry is the average of how each feels about the other, from
  their sheets. Someone a sheet does not mention is judged by both people's
  sociability. Talents such as Patter and Lecturer adjust it by the partner's
  temperament, and every pair warms up by `chemistry.per_quest_together` for
  each quest they complete together, up to `chemistry.max_from_quests`.
  Nessa's Stared at doubles both.
- A party's cohesion is the average over its pairs; the fit adds
  `fit.per_cohesion_point` for each point, within `fit.cohesion_limit`.
- A trait a sheet leaves out counts as `temperament.default`, so the six
  starting adventurers play as before.
- Courage: when the roll comes out a Retreat, the party presses on with a
  chance of `(bravest courage - 50) * temperament.press_on_percent_per_point`
  percent, drawn with a generator of the party's own. It becomes a Costly
  success, and the one injury is Badly hurt.
- Discipline: each member at or below `temperament.undisciplined_at` costs
  `fit.per_undisciplined_member_long_job` on a job of `temperament.long_job_days`
  or more.
- Empathy: a friend's injury, as `default_reactions` has it, hits
  `empathy / temperament.empathy_norm` times as hard. A sheet's own numbers are
  used as written.
- Honesty: asked about anything the slip left out, the most honest survivor
  answers. If they have less than `temperament.honest_at` honesty, they say
  nothing about hidden hazards, and the slip does not show them; one whose
  Deception is below `debrief_talk.smooth_liar_at` cannot meet your eye. The
  true rank still comes out, and rating accuracy is unaffected. Someone
  dishonest also calls worn loot sound, and shades what they say about the
  others: one band up for themselves or anyone they feel at least
  `debrief_talk.friends_at` toward, one band down at or below `grudge_at`. An
  honest teller says how each did as it was, and whether their true rank is
  above or below the rank on file.
- Talents act where the table in "Writing a character sheet" says. A talent
  that changes who is hurt or killed does so after the harm is drawn, and
  never draws again.

**Asking for work, refusing, and leaving**

- Each morning, each available adventurer who has not asked in
  `work_requests.cooldown_days` asks for work with a chance of
  `work_requests.chance_percent` plus half their ambition above 50, drawn with
  a generator of the day's own; at most `work_requests.max_per_day` a day.
- Someone with `work_requests.ambitious_at` ambition asks for the
  highest-rated quest on the board that uses their skills, even above their
  rank on file. Anyone else asks for the lowest-rated quest within it, or for
  nothing in particular.
- Answering is free. Yes fires `request_granted`; no fires
  `refused_with_reason` or `refused_no_reason`. A request still open at the
  end of the day counts as a no without a reason.
- A dispatch is refused, for free, if anyone in the party has morale at or
  below `refusal.morale_at`; or a dreaded tag on the slip and morale at or
  below `refusal.dread_morale_at`; or a quest rated `refusal.rank_gap` or more
  above their rank on file and courage below `refusal.brave_at`. Someone whose
  sheet says `never_refuses` always goes. There is no randomness in it.
- At the end of each week, anyone in town with loyalty at or below
  `loyalty.leave_at` leaves the guild, as does anyone whose `leaves_with`
  names someone gone (Linna, if Ivo goes). Someone away on a quest stays
  until they are back.
- The courier costs `money.courier_cost` from the desk, once a month for
  each person with a fund who has earned something.

**Growth and kit**

- Each survivor of a debrief gains `growth.xp_completed` or `growth.xp_failed`
  experience, times 1 plus `growth.per_rank_above` for each rank the quest
  stood above them (within `least_factor` and `most_factor`), times their
  growth speed. Quick study adds half again for themselves; a Mentor adds a
  quarter for everyone else in the party.
- At `growth.xp_to_next` for their rank, their true rank rises by one, up to
  their potential; the surplus carries over. Someone whose sheet gives no
  potential stays as they are, so the six starting adventurers never grow.
- A rank-up raises each attribute by 1 with its sheet's growth chance, drawn
  with a generator of its own, and applies the sheet's `milestone_effects` for
  the new rank. Nothing writes to the shared sheet; changes live on the
  adventurer.
- A debrief in which someone grows has them say so in their own words,
  without naming a rank. The rank on file never changes by itself.
- The certified rank is the rank on the day of the exam. Growth never moves
  it; only another exam does.
- Attributes count above `attributes.baseline`; a sheet without them scores
  the baseline. See the tuning table for what each does. Dexterity and
  Intelligence count on a quest whose tags show or hide traps or arcane.
- For each hidden hazard, the party's relief is the best of a talent and an
  expert's field skill for its tag, plus Wisdom's, up to 100%. An expert in
  Medicine, and a hardy Constitution, each heal an injury a day sooner, but
  never below one day.
- A flawed item's `fit` counts against every party its owner joins until it is
  seen to. Asking in a chat is free; they agree if its `willing` rule holds,
  and the desk pays its `cost`.
- Re-filing reacts (`filed_other_class`) only when it moves someone away from
  the class they claim; re-rating reacts only when it crosses their claim.
- Hob's knees: on a quest `from_distance` days out or more, his party is
  `extra_days` later, and he comes back hurt if nothing worse happened.

**Stories**

- Each morning, after the requests for work, the game looks through the cast's
  arcs. A beat happens once, when everything in its `when` holds, while they
  are on the roster and in town. At most one beat happens to each person in a
  morning, and at most `stories.max_per_day` in all. Someone already at the
  desk waits until they are answered.
- Conditions about a debrief hold only the morning after it.
- A beat with choices brings them to the desk; answering is free. A beat
  without choices arrives as a notice. Its first branch whose `when` holds
  plays, picked by how things stand that morning.
- A beat that ends with someone leaving shows what they said, then a
  departure notice. Their story's own words say where they went.
- Story beats draw no random numbers.

**The armoury and loot**

- The guild starts the campaign with an old shield and two healing draughts.
  Everything it owns has a number of its own, so two draughts are two things.
- This is the guild's own kit, apart from what each adventurer carries
  (milestone 8's flawed kit). Each adventurer takes at most one thing from
  the armoury. Gear is lent: it comes back when
  the party walks in, or is lost if the party is marked dead. Consumables
  leave the armoury when the party does. Anyone sent with something gains a
  little morale.
- Kit adds to the fit when it helps against one of the quest's real demands,
  its visible tags or its hidden hazards, so the right kit can cover a hazard
  nobody knew about. The total is capped at `fit.max_armoury_bonus` (15). A
  healing draught or a surgeon's kit soaks harm instead: each point lifts the
  worst-hurt living member one step after the outcome is rolled. It never
  undoes a death.
- The debrief says what each piece of kit did: earned its keep, never needed,
  or saved someone a worse wound.
- Loot comes from the quest's tags and hidden hazards. Each tier has a loot
  count (3 for a triumph down to none for a bad failure), and harder quests
  add one more piece for every two ranks of true rank. A party of the dead
  brings nothing. A quest already settled (a party marked dead that walks
  back) brings nothing either.
- Each piece of loot is worn (`loot.worn_percent`), fine (`loot.fine_percent`)
  or sound, drawn on a generator of its own after the pieces, so the pieces
  never change. A worn piece is worth `loot.wear_value_percent.worn` of a
  sound one, to the party and later to a tradesperson; a fine one more.
- The party's most ambitious survivor sells. They ask `loot.asking_percent` of
  what they say the ticked pieces are worth, plus
  `loot.ambition_percent_per_point` for each point of ambition above 50.
  Their least is `loot_bargain.floor_percent` of what the pieces are truly
  worth, less for a loyal seller, more for one saving toward something. How
  each case lands: "Some of this has seen better days" is strong if a ticked
  piece is worn and they called it sound, weak if they owned up, and backfires
  otherwise; "Think of the guild" by their loyalty; "Take it or leave it" is
  strong on someone timid or low and backfires on someone ambitious; "Keep the
  desk sweet" by their ambition; "Meet me halfway" is always fair.
- Buying is free, paid from the desk budget, counts as a purchase in the
  summaries, and gives everyone who came back a little loyalty. Terms of
  `bargain.hard_bargain_percent` or more cost the seller `loot_haggled_hard`;
  turning down a price they named costs them `loot_declined`. The offer lasts
  while the debrief is open, on its day.
- A haggle: each round a case, then a strike. How a case lands sets the
  zones' widths (`bargain.zone_width`); a backfire leaves no big zone, and the
  other side's sharpness narrows them. The zones are drawn on a generator
  seeded from the haggle and the round, and a strike draws nothing, so a
  haggle replays exactly and never moves the rolls that decide outcomes. Terms
  never pass the other side's limit. When their temper runs out they stop and
  go back to their first price.
- Loot, kit, and tradespeople's visits draw from random number generators of
  their own, so none of them moves the rolls that decide outcomes.

**Tradespeople**

- Each morning, `trade.visit_chance_percent` (60%) of the time, one of the
  five tradespeople comes in, never the same one two days running. They bring
  one or two of each thing they sell; some things only to a guild they like.
  They wait at the desk all day and leave at the end of it.
- Standing runs from 0 to 100 and is never shown. It shows only in their
  greeting (Warm from 70, Friendly from 40, Cool from 20, then Wary) and their
  prices. They charge 150% of an item's value at standing 0, falling to 110%
  at 100, and pay 50% rising to 90%, times their own share for the category.
  A tradesperson buys only the categories they deal in, and never gear that
  is out with a party.
- A bill can buy and sell at once. It is refused if the desk budget, plus
  what they pay, cannot cover what you buy. Each signed bill lifts their
  standing by 2, plus 1 for every 50 copper it moves, at most 6. A bill that
  sells anything pays you a 5 copper commission, once per bill.
- Once something is ticked, the clerk may ask for better terms on that bill,
  once a visit. Each tradesperson's limit is their own `limit_percent` plus
  `trade_bargain.limit_per_standing_point` for each point of standing. A case
  they are soft on is strong and one they are hard on backfires; otherwise
  "We're good customers" goes by how they greet you, "It's a big order" is
  strong from `trade_bargain.bulk_at` copper, and "Meet me halfway" is fair.
  The terms come off what the guild pays and onto what it is paid, only for
  the bill they were agreed on, and the ticks hold still until it is signed
  or let go. A hard bargain also costs `trade_bargain.standing_hard_bargain`;
  losing their patience costs `trade_bargain.standing_walked_off`.
- Sending them away is free, and costs 1 standing if you signed nothing. Left
  waiting all day without a bill, they lose 3.

**Going after a party**

- Anyone free can be sent after any party in the tracking book, but only one
  search at a time per party. Sending is stamped. Anyone who would refuse the
  quest itself will not go after the party either, and says why, for free.
- A search reaches the quest site after the quest's distance, and what it
  finds depends on where the party is that day: already gone home, still at
  the work (going well or badly), on the road home, or all dead. Like a
  quest, the result is decided when it is sent and stays hidden until its
  debrief.
- A news run is one runner. They go there and straight back, and are hurt
  35% of the time if the quest's true rank is two or more above their own.
- A rescue is rolled like a quest, with a +10 bonus to its fit and one day of
  work. If it succeeds and reaches a party with dead in it no more than four
  days after that party was expected back, everyone who would have died comes
  home badly hurt, with the rescue. If it fails it can suffer harm like any
  party, and saves nobody.
- The search's debrief writes what it found into the tracking book: the news,
  who is known dead, and when the rest are likely back. A party found with
  nobody alive can be marked dead without first being marked missing. A
  party that has been searched for draws no more complaints.
- Rescuers who saved someone gain morale; a rescue that was not needed costs
  a little.
- Being sent with kit, having your loot bought (or bought on hard terms, or
  turned down), being searched for or
  rescued, saving lives on a rescue or making a wasted trip, and a party you
  marked dead walking back in (−4 trust and −1 loyalty for everyone, −7 trust
  and −3 loyalty more for those who came back) are events in
  `Reactions.EVENTS`, with defaults in `adventurers.json`, so any sheet can
  take them its own way.

**Memory and the bond (conversation system, stage 1)**

The conversation system's requirements and its stage 1 brief are in
`docs/design/`. Where they left a detail open, or the build changed one:

- Everything that happens is written to the event log once, as it really
  happened, and never changed. Each person in it forms their own memory: how
  good or bad it was to them and how strongly it sits, from
  `data/memory/appraisal.json`. Their sheet's own `appraisal` entry wins
  outright, the way a sheet's own reactions do.
- Bram's sheet has one: he is glad to be filed as anything but a Barbarian,
  and sorry to be filed back as one. Tamsin's makes the guild carrying her
  pay home sit strongly enough with her that she mentions it.
- News the whole hall sees reaches everyone in town, since stage 1 has no
  gossip: a death at a debrief, a party marked dead, someone marked dead
  walking back in, and someone leaving the guild. They remember it as having
  seen it.
- How much someone is moved by what happens to another follows how much they
  like them. A stranger (chemistry 0) counts for half
  (`closeness.at_zero_percent`), and each point of chemistry adds 15%. News
  heard in the hall fades twice as fast as what they lived
  (`half_life_percent` 50).
- A friend's death (or a friend marked dead) never fades below its floor; so
  does their own bad injury. Those memories go on pulling where morale settles.
- Search parties write the same setting-out, injury, death and return events
  as quests. A rescue that saved lives writes a `rescued` event for the
  rescued and the rescuers.
- A story beat that happens is written as a `story_scene` event. Its feeling
  is neutral unless a sheet's `appraisal` gives one for that beat.
- When a talent takes a blow for someone (Shield wall, Hold the line,
  Shoulder to the Door and the like) the party records it as the harm is
  drawn, with no new dice. The debrief report never says so, and never says
  that a hidden hazard was someone's dread, so the clerk does not learn either
  from the report.
- A quest's return is size 1 (a clean success) to 4 (a disaster or wipe-out),
  by tier, from `memory.quest_size_by_tier`.
- A file change is written every time the class or rank on file changes, not
  only when it crosses their claim. At sign-up it is written only when the
  file differs from their claim.
- Seeing to someone's kit is written only when they agree to it.
- A sheet's `morale` is where they settle on day 1, backstory included: the
  game works out the base so that their backstory's pull lands them there.
- Every reaction to a clerk's decision (rated below or above their claim,
  filed in another class, a rating explained, sent on a dread, refused with or
  without a reason, a request granted) now moves trust instead of loyalty, on
  every sheet and in the defaults. Defaults that moved nothing but morale gained
  a trust change: rated below −3, above +2, filed in another class −2, sent on
  a dread −3, refused with a reason −1, granted +2.
- A refusal's morale change is scaled by `(100 − trust) / 50`; at trust of
  `bond.welcome_reason_at` or more, a refusal with a reason gives
  `bond.welcome_reason_morale` instead.
- Someone blames the clerk (`bond.blame_trust`) when a friend (chemistry at
  least `memory.friend_at`) is badly hurt or killed on a quest the debrief
  shows was harder than the rank the clerk posted. It counts once per debrief.
- Leaving the guild still follows loyalty alone.
- Each of the twelve has `seeks` and `avoids` tags, drafted from the prose in
  their `preferences`, for how they feel about the quests they go on.
- With all twelve drafted, 15% of the cast's answers came from the generic
  fallbacks over five random campaigns, against the brief's aim of under 30%.
- Over 40 random campaigns (seeds 21 to 60), moving refusals to trust took
  loyalty departures from 5 to 0. Memories holding morale down after bad
  quests raised refusals by about a fifth (274 to 328): dread refusals went
  from 1 to 59 and low-spirit refusals from 0 to 16, while refusals for a job
  too far above them did not change. Average morale at the end of a campaign
  fell from 60.5 to 53.9. The random clerk gets people badly hurt often, and
  each bad injury's floor keeps pulling.

**Talking in the hall (conversation system, stage 1)**

- Patience for talk is refilled each morning from that morning's spirits,
  liking and sociability, so looking at the F3 overlay never changes it.
  `talk.patience_low_at` (2) or less left counts as low, for their lines and
  asides.
- A topic's cost is moved by the approach, never below 1. Greetings,
  goodbyes and Business cost nothing.
- The approach a topic is asked in is recorded with it (`ask`), and the
  screen keeps the chosen approach between topics and between chats.
- An answer is one or two lines: How are you keeping is their condition and
  spirits, then anything strong on their mind not yet told. Work is what they
  look for, then a dread (with trust of `talk.dread_trust_at` or more) or else
  what they avoid. A quest is how it sits with them, then the strongest
  thing that happened on the road they have not yet told. A person is how
  they feel about them, then the strongest memory they share.
- Tell me about yourself tells open facts in sheet order, then guarded ones,
  then reminds them they have told it all. Someone with nothing to tell says so.
- Pressing that lowers their liking writes a `pressed_hard` event; the other
  approaches never do. Trust or liking talk raises, confiding included, is
  capped per day.
- Quests on offer are the ones the clerk sent them on. People on offer are
  those on the roster the clerk sent out with them, or heard them name. The
  five most recent of each show; the rest wait behind "Others...".
- A line said in a chat is written into the clerk's knowledge once, with
  everything it referred to, not once per thing. Lines that refer to nothing
  (greetings, work, the weather) are not written down.
- Recall on a line lists what the clerk knows that shares an event or a fact
  with it, or a person heard about in a chat, newest first, leaving out the
  line itself.
- A mood aside (patience low, low spirits, an injury) is added to an answer
  only when none of its lines has an aside of its own, and only from lines
  with a condition.
- The hall marks someone who would open with a memory, until they have told it.
- A faded memory is answered as a faded one: how it felt no longer counts
  when choosing a line, so the lines written for faded memories fit it.
- A mood aside is left out, never repeated, when every aside that fits was
  heard that week. A line someone must say still falls back on the one
  heard longest ago.
- Placeholders with nothing to fill them say something neutral ("someone",
  "that job"), and a line always starts with a capital.
- Beyond the brief's lists: each part of an answer has a topic of its own
  (`quest.incident`, `person.shared`, `work.seek`, `work.avoid`, `work.dread`,
  `work.open`, `yourself.reminder`, `yourself.nothing`; the memory in How are
  you keeping is an `opener`), there is one more kind of line, `not_today`,
  and two more placeholders, `{tag}` and `{item}`.

**Content added beyond the brief's fields**

- Each tag in `classes.json` has an on-screen label and a debrief line for
  when it was a hidden hazard.
- The opening lines of each debrief, by outcome tier, are in `data/dialog/debrief.json`.
- Each tag in `classes.json` says where loot from that kind of job comes from
  (`loot_from`), in a debriefing party's words.
- `adventurers.json` has `injury_lines`: three lines for Hurt and three for
  Badly hurt, one of which an injured adventurer says when asked how they are.
- Each quest has a `client` with a `name` and an `about`, and may have
  `rumours`, its client's own words about a hidden hazard.

## Writing conversations

Each conversation is a graph of nodes in `data/dialog/`. Entering a node says
its lines (`say`), applies its effects (`effects`), then follows `next` or
waits at its `choices`. A node with neither goes back to the hub. `next` can
also be `end:<reason>`.

```json
"hands": {
  "say": [{"speaker": "client", "one_of": [
    {"when": [{"party_hint": 1}], "note": true, "text": ["One good pair of hands ought to do it."]},
    {"note": true, "text": ["Send a whole band. Four, if you've got them."]}
  ]}]
}
```

- A line's `text` is a string, or a list of variants to pick from. `@name` is
  a list the game looks up (an adventurer's greetings, say), and `{name}` is
  a value filled in (`{offer}`, `{client_name}`).
- `one_of` says the first entry whose `when` conditions all hold.
- `note: true` writes the line on the posting form.
- A choice is the clerk's line: `{"id", "text", "once", "requires", "effects", "next"}`.
  `once` hides it after it is picked.
- Conditions and effects are one-key objects, such as `{"asked": "ask_hands"}`
  or `{"spend_patience": "question"}`. Every graph has `asked`, `not_asked`,
  `flag`, `not_flag`, and the effects `flag` and `spend_patience`. The rest
  belong to the code that runs the conversation, and are listed in its
  `SPEC`: `sim/interview.gd` for the front desk, `sim/hall_talk.gd` for
  the hall, `sim/debrief_talk.gd` for a debrief and `sim/trade_talk.gd` for a
  tradesperson.
- A `{name}` is lower-case letters and underscores only: `{first_member}`, not
  `{member_1}`.
- A choice goes back to the hub after its answer unless the answer's node says
  `next`; the debrief's menus send each answer back to their own menu. A node
  that code interjects (a strike on the bar, say) has no `next`, and returns
  to the choices that were showing.
- A choice's `requires` and its text may use only the public names in the
  `SPEC`. What the other person says may also use private ones, such as what
  the client believes. This keeps hidden facts out of the choices you see.

The game checks every graph when it starts, and `test_data.gd` fails on any
problem: a missing node, an unknown name, a private condition on a choice, or
a line that tries to carry an effect.

## Writing lines

Lines for chats in the hall live in `data/lines/generic.json` (anyone may say
them) and in each sheet's `lines` (theirs alone):

```json
{"id": "bram.quest.dread.sore", "kind": "answer", "topic": "quest",
 "approach": ["warm", "businesslike"],
 "when": [{"tag": "heavy_combat"}, {"valence_at_most": -20}],
 "text": ["I did what was needed. I'd sooner not do it again, if there's other work."],
 "aside": "({name} turns his crook over in his hands.)"}
```

- `kind`: `greeting`, `opener` (what is on their mind), `answer`, `decline`,
  `excuse`, `goodbye`, `not_today`, or `aside`.
- `topic`, for answers and declines: `keeping`, `yourself`,
  `yourself.reminder`, `yourself.nothing`, `work.seek`, `work.avoid`,
  `work.dread`, `work.open`, `quest`, `quest.incident`, `person`, `person.shared`.
- `approach` limits a line to some approaches; leave it out for all.
- `when`: conditions, all of which must hold. About a memory: `valence_at_least`,
  `valence_at_most`, `strength_at_least`, `faded`, `tier`, `tag`, `role` (their
  part), `event_type`, `incident`, `days_since_at_most`,
  `clerk_posted_below_true`. About someone: `person`, `feeling_at_least`,
  `feeling_at_most`. About themselves: `morale_band`, `condition`,
  `trust_at_least`, `liking_at_least`, `patience_band`. About a fact:
  `fact_kind`, `told_before`.
- Placeholders: `{name}` (theirs), `{quest}`, `{person}`, `{tier}`,
  `{days_ago}`, `{share}`, `{condition}`, `{place}`, `{fact}`, `{tag}`, `{item}`.
- `aside` is shown in brackets after the line. Never italics: those are kept
  for caught lies.
- `draft: true` marks a line waiting for review. Drafts are counted (F3), not failed.

The most specific line that fits wins: one point per condition, two for
being their own, one for naming the approach. Nobody says the same line
(or variant) to the clerk twice within `talk.repeat_days`. The voice fields
already on a sheet are lines too: `greetings`, `goodbyes`, `voice.keeping`
(healthy, steady or high), `keeping_low`, `hurt`, `badly_hurt`, and
`ask_work` (as `work.seek`).

The game checks every line on start, and `test_lines.gd` fails on an unknown
kind, topic, approach, condition or placeholder, conditions that contradict,
italics, or a gap in the fallbacks: `generic.json` must have a line for every
topic and valence band, and an opener for every event someone can remember.

## Writing a character sheet

Each character who comes to the desk is one file in `data/cast/`, named by
their id, with a design document of the same name in `docs/cast/`. Tamsin
Ferrow's is the model. The JSON holds:

| Field | What it is |
| --- | --- |
| `id`, `name`, `people`, `age` | Who they are |
| `class_claimed`, `claimed_rank` | What they say they are |
| `class_best`, `true_rank`, `skills` | The truth. Skills rate each tag 0 to 3; a missing tag is 0 |
| `loyalty`, `morale` | Where they start |
| `arrives_day` | The morning they walk in to sign up |
| `about` | Tagline, description (shown in their file), history, motivation, personality |
| `temperament` | Courage, honesty, ambition, discipline, empathy, sociability, 0 to 100 |
| `greetings`, `goodbyes` | Their lines in the hall |
| `facts` | Their backstory, as facts (below) |
| `voice` | `keeping`, `keeping_low`, `hurt`, `success`, `failure`, `ask_work`, `refused` (their reply to a no), and optionally `wont_go` (refusing a job) |
| `sign_up` | `patience` (optional), and the lines for the sign-up desk: `pitch`, `experience`, `motivation`, `limits` (all required), `react_class_same`, `react_class_other`, `react_rank_same`, `react_rank_above`, `react_rank_below`, `explained`, `signed`, `turned_away`, `leave` |
| `reactions` | Event name -> `{"loyalty", "morale", "trust", "liking", "once"}`. See `Reactions.EVENTS`. `paired_with:<id>` names someone. What the clerk decides moves trust; what the guild does moves loyalty |
| `dreads`, `masks_morale`, `never_refuses` | Tags they dread, whether they hide low spirits, whether they ever refuse a job |
| `seeks`, `avoids` | Tags of work they look for, and would rather not do |
| `trust`, `liking` | Optional: where their bond with the clerk starts (otherwise `bond.trust_start`, and `bond.liking_start` nudged by sociability) |
| `lines` | Their own lines for chats in the hall (see "Writing lines") |
| `appraisal` | Optional: how they feel about an event their own way, as in `data/memory/appraisal.json`'s `base`: `{"filed": {"filed": {"away": {"valence": 50, "strength": 60}}}}` |
| `holds_on` | Optional: how long they hold on to things, as a percent of a memory's usual half-life (default 100) |
| `leaves_with` | Optional: the id of someone they would leave the guild with |
| `fund`, `sends_home_percent` | Optional: what their pay goes toward, such as `{"id": "mill_fund", "label": "The mill fund", "target": 3000}` |
| `chemistry` | Other id -> how well they work together |
| `talents` | Ids from `data/talents.json` |
| `potential`, `growth`, `attributes` | How far and fast they rise, and their six scores with each one's growth chance |
| `milestones`, `milestone_effects` | Each rank's milestone in words, and as effects: `skills`, `talents`, `temperament`, `voice`, `dreads_remove`, and `when_filed` (`{"class", ...}` applied only if filed in that class) |
| `field_skills` | All ten, rated 0 to 3; an expert's relieve hidden hazards (see `sim/field_skills.gd`) |
| `inventory` | Their kit. An item may have `fit` (what it costs every party), and `fix`: `{"called", "how", "cost", "willing": {"loyalty_at_least", "or_quested_with"}, "accept", "refuse"}` |
| `trip_penalty` | Optional: `{"from_distance", "extra_days", "comes_back"}` |
| `conditions` | Optional: old harm they arrive with, such as `[{"id": "old_knees", "place": "leg", "hidden": true, "draft": true}]`. Ids from `data/conditions.json`. `"draft": true` marks it for review: the game lists it as a warning, not a problem |
| `last_words` | Optional: what they say if they die in a bed in the infirmary |
| `years_adventuring` | Optional: years of paid work a guild would count before they joined, for the examiner's seniority |
| `explains` | Optional: true if they explain a poor showing, which the visiting examiner holds against them |
| `draft_fields` | Optional: fields drafted for review, such as `["years_adventuring"]`. The game lists each as a warning, not a problem |
| `relationships`, `preferences`, `dream` | For writing |
| `arc` | Their story beats (see below) |

Lines are said exactly as written: no `{placeholders}`. The pitch must say the
class and rank in `class_claimed` and `claimed_rank`, because the form fills
them in from there. The game checks every sheet when it starts, and
`test_cast_data.gd` fails on any problem, or if a design document's "At a
glance" table disagrees with its JSON.

### Backstory facts

Each fact in a sheet's `facts` is something the game can ask about:

| Field | What it is |
| --- | --- |
| `id` | Unique across the game, such as `bram.wolf_winter` |
| `kind` | `origin`, `family`, `trade`, `formative`, `loss`, `debt`, `habit` or `secret` |
| `privacy` | `open` (told to anyone who asks), `guarded` (told only with enough trust), or `secret` (not told yet) |
| `feeling` | Optional: how they feel about it now, −100 to 100. A `formative` fact or a `loss` with a feeling counts toward where their morale settles, and never fades |
| `people`, `places` | Who and where it concerns |
| `brief` | What it is, in the clerk's words, in the third person: "turned a wolf from the fold one winter by talking to it" |
| `tell` | How they say it: one or more versions |
| `draft` | `true` while it waits for review |

### Talents

Each talent in `data/talents.json` is a label, a line of text, and effects:

| Effect | What it does |
| --- | --- |
| `loot_percent` | Survivors' shares grow by this percent. Party members' add up |
| `tag_fit` | `{tag: points}`: fit added when the quest shows the tag |
| `hazard_relief` | `{"tags": [...], "percent": n}`: a hidden hazard on those tags costs this much less |
| `costly_pays_full` | A Costly success is paid in full |
| `party_morale_cushion` | Percent off every morale loss at the debrief, for the whole party |
| `work_multiplier_cap` | The work never runs past this multiple of the slip's days |
| `days_away_less` | Days sooner home, never sooner than the trip plus one day's work |
| `takes_one_hurt` | On a "one hurt" result, they take the injury |
| `prevents_one_death` | One fewer death, if the party comes home; that one comes back badly hurt |
| `prevents_one_injury` | One ally avoids an injury; `{"tags": [...]}` limits it to quests showing or hiding those tags |
| `fit_by_work_days` | `{"max_work_days", "fit"}`: fit added on a short job |
| `cohesion_by_trait` | `{"trait", "at_least", "above", "below"}`: their chemistry with each partner, by that partner's trait |
| `warm_up_multiplier` | Their pairs warm up this many times as fast, and as far |
| `growth` | `{"xp_percent"}` for themselves, `{"partner_xp_percent"}` for the rest of the party |

### Story beats

Each beat in a sheet's `arc` is:

| Field | What it is |
| --- | --- |
| `id`, `title`, `text` | Its name, its heading on screen, and what happens, in words |
| `when` | Conditions, all of which must hold (below). A beat without one never happens |
| `with` | Optional: the id of someone else in the scene |
| `opening` | Lines said first, each `{"speaker", "text"}`; the speaker is `self`, `other` or `narrator` |
| `branches` | Optional: `[{"when", "lines", "effects"}]`; the first that holds plays |
| `choices` | Optional, up to three: `[{"text" (the clerk's line), "reply": [lines], "effects"}]` |
| `effects` | Applied when the beat happens |

Conditions: `fund_at_least`, `completed_quests_at_least`, `loyalty_at_least`,
`loyalty_below`, `morale_at_least`, `morale_below`, `rank_at_least`,
`filed_as`, `not_filed_as`, `days_signed_at_least`, `after_beat` (another beat
in the same arc), `quests_with` (`{"id", "at_least"}`, quests completed
together), `in_hall_with`, `roster_death`, `board_quest` (`{"tag",
"distance_at_least"}`), `flag`, `not_flag`, and, the morning after a debrief,
`debrief_tag`, `debrief_hidden`, `debrief_completed`, `debrief_self_hurt`,
`debrief_others_hurt`, `debrief_badly_hurt` and `debrief_with`.

Effects: `loyalty`, `morale`, `trust`, `liking` (changes), `flag`, `clear_flag`, `rest_days` (in
town but not free to go out), `leave` (their words for where they went),
`fix_kit`, `refile`, `fund`, `sends_home_percent`, `fund_closed`, `fund_add`,
`desk_pays`, `chemistry` (`{id: points}`), `temperament`, `masks_morale`,
`dreads_remove`, and `other` (the same effects for the `with` person). Two
flags mean something to the game: `solo_only` (they refuse to go out with
anyone else) and `kit_willing` (they agree to have their kit seen to).

`test_data.gd` and the game's start-up check every beat.

## Writing a staff sheet

Each member of the guild's staff is one file in `data/staff/`, named by their
id. Sister Thole's (`margery_thole.json`) is the model; her full design sheet
is her tab in the Guild Staff doc. Stage 1 of the rooms plan needs only the
fields her room uses; later stages add the rest. Stage 2 adds Hugh Tallis
(the Testing Room), Jory Brask (the yard, who fights the D bout) and Thava
Sorn (the visiting examiner).

| Field | What it is |
| --- | --- |
| `id`, `name`, `short_name`, `people`, `age`, `post` | Who they are. `short_name` is how the screen names them, such as "Sister Thole" |
| `signs_as` | Optional: how they sign an exam, such as "H. Tallis" |
| `room` | `infirmary`, `testing`, `yard`, `magic` or `away` |
| `start` | Their `loyalty`, `morale`, `trust` (in you) and `liking`, 0 to 100 |
| `proctor_skills` | What they assess, treat or examine, rated 0 to 3: for the infirmary `fatigue`, `wounds`, `sickness`, `lasting`, `losses`, `magical`, `mind`, `care`, `surgery`, `talking`; for exams such as `exams_f_to_d`, `d_bout` or `exam_c` |
| `bias` | The bias rules that apply to them, such as `[{"rule": "low_spirits"}]`. Every rule is written in `sim/bias.gd`; their story can switch one off |
| `voice` | `greeting`, `report`, `push`, `stop`, `overruled`, `death`, `goodbye` and `signature`, and any others their reports call on with `@key`, such as Thava's `pass` and `fail`. `{blanks}` such as `{full}` are filled in |
| `moves` | Event -> `{"loyalty", "morale", "trust", "liking"}`: what moves them, such as `overrule_failed` |

Report templates live in `data/reports/<kind>.json`, keyed by who writes them,
with `{blanks}` such as `{condition}`, `{place}`, `{severity}` and `{note}`; an
exam report's lines may use `{name}`, `{exam}`, `{rank}`, `{part}`, `{won}`,
`{rounds}`, `{reason}`, `{harm}`, `{wait}` and `{by}`, and a line that is
`"@key"` is that member of staff's own voice line.
The game checks every staff record and report when it starts.

## Writing a condition

Each condition is one entry in `data/conditions.json`. Cracked ribs is a good
model.

| Field | What it is |
| --- | --- |
| `id`, `name`, `note` | What it is called, and a line about it for her report |
| `kind` | `fatigue`, `wound`, `sickness`, `lasting`, `loss`, `magical` or `mind` |
| `severity` | 1 minor, 2 moderate, 3 serious, 4 grave. 1 or 2 counts as Hurt, 3 or 4 as Badly hurt |
| `places` | Where it can be: `body`, `head`, `torso`, `arm`, `hand`, `leg`, `foot`, `eye`, `mind` |
| `visible`, `look` | Whether it shows, and how it is drawn in the hall: `bandaged_arm`, `head_bandage`, `sling`, `crutch`, `eyepatch`, `pinned_sleeve` or `plaster` |
| `heal_days` | Days in town to heal, or `null` for never (lasting harm and losses) |
| `effects` | `{"fit", "attributes": {...}, "skills": {...}}`: what it takes off |
| `bars_dispatch` | True if nobody can be sent out with it. Only at severity 3 or more, and such a condition can never be hidden |
| `pain`, `felt` | 0 to 3, and false if the holder would not notice it (grave-cold, curses). Pain makes it harder to hide and likelier to bring them in on their own |
| `treatments` | Treatment id -> `{"days_saved"}`, `{"cures": true}` (with `"bed_days"` for surgery), `{"eases": true}` for talking, or `{"restores_percent"}` for a fitted limb |
| `untreated` | Optional: `{"after_days", "chance_percent", "becomes"}`. A grave condition left untreated can also kill |
| `from` | Optional: `{"tags", "fates"}`. A hurt or badly hurt fate on a quest with one of the tags can bring it |
| `eases_to` | For a hurt of the mind: what sitting with them eases it to, or `""` for gone |
