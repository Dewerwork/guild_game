# Guild Front Desk

A 2D, menu- and dialog-driven prototype about a clerk at an adventurers' guild.
You rate incoming quests, send parties out, track them while they are away,
and learn from their debriefs what each quest really was. Between clients you
deal with tradespeople and keep the guild's armoury, answer adventurers who
come to the counter wanting work or a word, and send people after parties
that are late. The game never shows a success chance.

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
| 6. More to do: tradespeople and the armoury, adventurers at the counter and their spirits, going after parties | **Done** |

The whole prototype is built. 195 tests pass headless.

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
| Top bar, on the ceiling beam | Day and week, a candle for each time slot (lit while it is left), desk budget, purse, quests completed this week against the quota | **Armoury**, **End Day** |
| Quest board | A note for each posted quest: its tags, agreed fee, deadline, and your rating stamped in red. Hover over a note for the whole slip, with your recommended party and what the client told you. | **Dispatch** a party |
| The hall | Every adventurer in town, at the tables or by the walls, with a name tag. Hurt ones wear a plaster and a bandaged arm; badly hurt ones a head bandage and a sling. Hover over someone for their class, claimed rank, and condition. A party back from a quest stands up close at the counter under a bubble. Clients waiting to be seen, a visiting tradesperson, and adventurers who want a word stand at the counter too. Hover over an adventurer for their spirits, in a word. | Click someone to open their **File**. Click **Debrief** in a party's bubble. Click a client to see them, or a tradesperson to trade. |
| Front desk | A card for each adventurer at the counter and what they want, each client waiting to be seen (and their mood once you have spoken), and any tradesperson, with how warmly they speak and what they buy | **See them**, or say no. **See client** to interview them and fill in their posting form, or **Turn away**. **Trade**, or **Send away** |
| Tracking book | Parties away: who, which quest, the day they left, the day they are expected back, and Away, Overdue, or Missing. Any news brought back about them, and anyone you sent after them. | **Send after them**. **Mark missing** an overdue party, then **Mark dead** |
| Day log | What happened today | Nothing |

The hall is alive but never tells you anything the paperwork does not.
People breathe and blink, the fire burns, and the cat sleeps by the hearth.
Clients walk in each morning and wait at the counter until you have dealt
with them. A party you send out walks to the door; one coming back walks in
to the counter. Ending the day brings a quick dusk over the hall.

Buttons in red ink are stamped actions that use a time slot. Buttons in
black ink are free.

1. Each morning one or two clients come in and wait at the counter. Click one,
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
2. On the board, click **Dispatch**, tick one to four adventurers, and click
   **Stamp**. The form gives no advice. Below the roster you can tick gear
   and consumables from the armoury to send with them, one each. Gear is
   lent and comes back with the party; a consumable is used up.
3. When a party comes back it waits at the counter. Click **Debrief** in its
   bubble to hear what happened, what the quest's true rank was, any hidden
   hazard, and what the kit it carried did. If they brought something back,
   they offer it to the guild for half what it is worth. **Buy it** is free,
   but the offer lasts only the day.
4. Click anyone in the hall to open their file: their likeness, past quests,
   and your own notes. **Talk** costs nothing: ask how they are keeping, or
   about their past work, which may tell you something. A **Rank test** costs
   20 copper from the desk budget and shows their true rank for good.
5. A party that is late shows as Overdue. From 4 days overdue, each day it
   draws a complaint until you **Mark missing**. A missing party can be
   marked dead, which takes its members off the roster. If they walk back in,
   the desk owes them back pay.
6. **Send after them** on any party in the tracking book, at any time. One
   runner goes for news and comes back with what they saw, which is written
   into the book. A rescue of one to four goes in to bring them home: if it
   gets there in time and gets through, it saves everyone who would have
   died. Late, it finds the dead; too weak, it can come to grief itself. A
   party the news says is lost can be marked dead straight away.
7. Most mornings a tradesperson comes in and waits at the desk all day. Click
   **Trade** to open a bill of sale: tick their goods to buy and anything in
   the armoury they would buy from you, check the totals, and **Sign the
   bill**. Prices follow how they feel about the guild, which shows only in
   how they greet you (Warm, Friendly, Cool, Wary). Every bill warms them;
   leaving them waiting all day, or sending them away with nothing, cools
   them. A bill that sells something pays your commission. **Armoury** in the
   top bar lists everything the guild owns and where it is.
8. Adventurers in the hall come to the counter: with a slip off the board
   they want, asking for work, wanting to talk when their spirits are low, or
   handing in their papers. **See them** opens their file with the request at
   the top. **Send them** opens the dispatch form with them ticked; **Offer**
   a slip and they take it or tell you why not; **Talk** to hear them out or
   to talk them round, once. Saying no is free, and how they take it depends
   on how loyal they are. Leaving someone waiting all day stings.
9. Their file shows their spirits as a word: Eager, Content, Restless, or Low.
   Spirits rise with good work and kind words, and fall with wounds, lost
   friends, idling, and being ignored. Low spirits make for slightly worse
   work. Let them sink too far and they quit adventuring; let their loyalty
   sink and they leave for another guild.
10. Posting, dispatching, debriefing, rank tests, signing a bill, sending
   someone after a party, and marking missing or dead are stamped. Each lands
   a stamp on its paper and uses one of your eight time slots. When the slots
   run out, those buttons switch off until you click **End Day**.
11. After days 7, 14, 21, and 28 a summary of the week appears. After day 28
   the month summary follows, and the **Month summary** button in the top bar
   brings it back.

The F3 overlay lists every adventurer's true rank, morale, loyalty, and idle
days, each party's fit score (with what kit and spirits added), roll,
outcome, real return day, and kit, what each search will find, every
tradesperson's standing, the true rank, party size, and hazards of every
quest, and each waiting client's patience, purse, and beliefs. While it is
showing, the dispatch form also shows the fit of the party and kit you have
ticked.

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
Scripts              20
Tests               195
Passing Tests       195
...
---- All tests passed! ----
```

Check that the number of tests is what you expect, that nothing is listed as
failing, and that no `ERROR` or `WARNING` lines appear above the results.

## 5. Watch a random month

`tools/play_month.gd` plays all 28 days with random legal actions, like a
careless clerk, and prints each week's summary and the month's:

```bash
godot --headless -s tools/play_month.gd --path . -- --seed=42
```

Change the seed for a different month. The same seed always gives exactly
the same month.

### Take screenshots

`tools/screenshot.gd` plays a few random days, waits for everyone to reach
their places, and saves a picture of the screen. With `--dialogs` it also
saves an interview, the dispatch form, an adventurer file, a debrief, and the
armoury, and, when that day has them, a bill of sale, a request at the
counter, and a search order. It needs a
display, so not `--headless`:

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
| `calendar` | Days in the month, days per week, time slots per day |
| `slot_costs` | Slots used by each stamped action |
| `intake` | How many new clients arrive each morning (fewest and most) |
| `quota` | Quests to complete each week |
| `party` | Smallest and largest party |
| `fit` | The fit score: the starting value, each adjustment, and the 5 to 95 limits |
| `roll` | The range of the outcome roll |
| `tiers` | Each outcome tier: its lowest margin, work and pay multipliers, harm, and lateness. Listed best first; the last tier catches everything below. |
| `duration` | Fewest work days, and the extra day for coming back hurt |
| `injury` | Days in town to heal from Hurt and Badly hurt |
| `overdue` | Days overdue before complaints start, and back pay for a party wrongly marked dead |
| `money` | Starting desk budget and purse, guild fee percentage, commission, rank test cost |
| `interview` | Clients' patience and what each question costs, the overnight loss, how far the rank moves the price, and how often a client knows the truth |
| `haggle` | How far above their opening a client will go, the size of a small and a big push, how far they meet you, and rounding |
| `loot` | Extra loot for harder quests, and what adventurers ask for it (a percentage of its value) |
| `trade` | How often a tradesperson visits and how much they carry, what they pay and charge at standing 0 and 100, how bills, waiting, and being sent away move standing, the commission on a sale, and where each greeting begins |
| `spirits` | Starting morale and loyalty, where each mood word begins, how each event moves them, and where someone quits or leaves |
| `requests` | How often adventurers come to the counter (more often when low), how many a day, how often with a slip, and when they want to talk instead or reach higher |
| `search` | The news runner's risk and wound chance, how late a rescue may be and still save lives, its fit bonus, and its work days |

`fit` also caps the kit bonus and holds the spirits adjustment; each row of
`tiers` has a `loot` count and a `morale` change.

**The tests do not read `data/tuning.json`.** They use their own copy of the
brief's starting values, `tests/fixtures/tuning_brief.json`, so tuning the game
never breaks them. If you add a new key to `data/tuning.json`, add it to the
fixture too; a test checks that both files have the same keys.

The other data files hold content:

| File | Holds |
| --- | --- |
| `data/classes.json` | The ranks, the eight tags (with their on-screen label, the debrief line used when a tag was a hidden hazard, and three rumours a client may pass on), and the 12 classes |
| `data/quests.json` | 48 quests, ranked F to C, each with its client and, for some, the client's own rumour about a hidden hazard |
| `data/adventurers.json` | The six placeholder adventurers: greetings, goodbyes, and stories of past work, plus the lines anyone hurt says when asked how they are |
| `data/dialog/quest_intake.json` | The conversation at the front desk |
| `data/dialog/adventurer_talk.json` | The chat in an adventurer's file |
| `data/items.json` | The item categories, every piece of gear, consumable, and loot (its value, what it helps against and by how much, and any wounds it soaks), which loot each tag gives, and the armoury at the start of the month |
| `data/traders.json` | The five tradespeople: their starting standing, what they buy and at what share, what they sell (some only to friends), and their greetings by how they feel about the guild |
| `data/requests.json` | What adventurers say at the counter, and their answers to an offer, a no, or being let go |

## Project layout

```
addons/gut/      GUT test framework (third-party, MIT license, do not edit)
data/            JSON content and tuning numbers
sim/             The simulation: plain GDScript, no nodes or UI, testable headless
  simulation.gd    The whole game state and every player action. The screen reads only view()
                   and conversation_view().
  dialog_script.gd A conversation graph from data/dialog/, and its validator
  conversation.gd  One conversation as it happens: the transcript, choices, and patience
  interview.gd     The front desk: the client's beliefs, the posting form, the price, haggling
  adventurer_chat.gd  Chatting with an adventurer in the hall
  calendar.gd      Days, weeks, and time slots
  quest.gd         One quest, its client, its posting form, and its status
  adventurer.gd    One adventurer: condition, healing, rank test, past quests, spirits, requests
  party.gd         A group sent on a quest or after another party, with its hidden outcome
  market.gd        Tradespeople: standing, how they greet you, and their prices
  loot.gd          Loot from a quest, and what kit adds to the fit and soaks of the harm
  spirits.gd       Morale and loyalty: leaving, answering an offer, refusals, picking a slip
  search.gd        What a news run or rescue finds
  fit.gd           The fit score
  outcome.gd       Tiers, work days, days away, and harm
  money.gd         Client payments, guild fees, desk budget, purse
  debrief.gd       The report a returning party gives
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
  dispatch_dialog.gd, debrief_dialog.gd, file_dialog.gd,
  notice_dialog.gd The dispatch form (with kit), debrief (with loot), adventurer file
                   (with its chat and any request), and summaries, back-from-the-dead
                   and departure notices
  trade_dialog.gd, armoury_dialog.gd, search_dialog.gd
                   The bill of sale, the armoury ledger, and the search order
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
tools/           play_month.gd and the random player it uses, and screenshot.gd
project.godot    Godot project settings (1280x720 window, nearest-neighbour textures)
.gutconfig.json  GUT settings used by both the editor panel and the command line
```

The `.uid` file next to each script is Godot's id for that script. Keep them
in Git alongside the scripts.

## Rules the brief left open

Where the design brief was silent, the simulation uses the simplest
behaviour. Each choice is listed here.

**Money**

- Guild fees are paid into the desk budget. Rank tests and back pay come out of it.
- Back pay can push the budget below zero. A rank test is refused if the budget cannot cover it.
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
  party is debriefed. They can still sit a rank test.
- Healing counts days in town from the morning after arrival. Someone who
  comes back Hurt on day 10 is healthy on day 13; Badly hurt, on day 17.
- Healing pauses while an adventurer is away. A new injury restarts the count,
  and a lighter injury never replaces a worse one.
- The extra day for coming back hurt applies to anyone hurt when the party
  returns, including someone who was already Hurt when sent out.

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
- A debriefed quest that returns to the board shows what the debrief revealed:
  its true rank and any hidden hazard.
- Every stamped action lands a stamp mark on its paper: POSTED on the posting form,
  DISPATCHED on the form, DEBRIEFED on the returned party's bubble, TESTED on
  the file, SIGNED on the bill of sale, SENT on the search order, and MISSING
  or DEAD on the tracking book row. The mark shows for
  0.7 seconds, with clicks held, before the screen moves on.
- A file can be opened for anyone in the hall, including those waiting for a
  debrief. Someone away cannot be looked up until they are back.
- Notes are saved when the file is closed, and before a rank test.
- Every conversation, and each client's beliefs, draw from a random number
  generator of their own, seeded from the month's seed and the conversation.
  A replayed month says the same things, and talking never changes the rolls
  that decide outcomes.
- A chat in the hall opens with a greeting and ends with a goodbye. Each
  story of past work is told once a month.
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

**The armoury, kit, and loot**

- The guild starts the month with an old shield and two healing draughts.
  Everything it owns has a number of its own, so two draughts are two things.
- Each adventurer carries at most one thing. Gear is lent: it comes back when
  the party walks in, or is lost if the party is marked dead. Consumables
  leave the armoury when the party does. Anyone sent with something gains a
  little morale.
- Kit adds to the fit when it helps against one of the quest's real demands,
  its visible tags or its hidden hazards, so the right kit can cover a hazard
  nobody knew about. The total is capped at `fit.max_kit_bonus` (15). A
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
- The party asks the guild half the loot's value (`loot.asking_percent`).
  Buying it is free, paid from the desk budget, counts as a purchase in the
  summaries, and gives everyone who came back a little loyalty. The offer
  lasts until the end of the debrief day.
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
- Sending them away is free, and costs 1 standing if you signed nothing. Left
  waiting all day without a bill, they lose 3.

**Spirits and the counter**

- Every adventurer has morale (how they feel about the work) and loyalty (how
  they feel about the guild), from 0 to 100. Neither is ever shown as a
  number. The file and the hall show morale as Eager (from 75), Content
  (from 50), Restless (from 30), or Low; loyalty shows only in what they say.
- Morale changes the fit a little: −5 below 30, +3 from 75, averaged over
  the party.
- After a debrief, each survivor's morale moves with the outcome tier (+8 for
  a triumph down to −15 for a disaster), and falls for their own wounds, for
  a comrade lost (loyalty too), and for a job two or more ranks beneath their
  true rank. A completed quest lifts loyalty. So does having been searched
  for, and being rescued lifts both.
- A party you marked dead walking back in costs every adventurer some
  loyalty, and the ones who came back more.
- An adventurer who is healthy, in town, and free loses 1 morale a day after
  four idle days. Being sent out resets the count.
- Each morning up to two adventurers who are free may come to the counter:
  25% of the time each, or 60% when their morale is below 35. Low ones want
  to talk. The rest bring a slip off the board (half the time, when anything
  is posted) or ask for work of a kind their class covers. They choose a slip
  by your rating against the rank they claim, not their true rank, so someone
  who overstates their rank asks for jobs that are too hard.
- Offering a slip is free. They take a job rated from a rank below their
  claimed rank to a rank above it (two above if they are Eager), and say
  why not otherwise. Dispatching anyone who asked for work settles it and
  lifts their morale.
- Saying no is free. How it lands depends on loyalty: from −12 morale at
  none to +4 at full, in a straight line, so a loyal adventurer can take a no
  well. It also costs 2 loyalty. Brushing off someone who wants to talk costs
  3 morale; hearing them out in their file lifts it by 12.
- A request still unanswered at the end of the day costs 4 morale and 3
  loyalty.
- Each morning, anyone in town whose morale is below 15 hands in their papers
  to quit adventuring; anyone whose loyalty is below 15 to leave for another
  guild. Talking them round in their file works once a month: it adds 15
  morale and 10 loyalty, and if that lifts them past the line, they stay.
  Otherwise, let go or left until the night, they go, with a notice. Their
  file closes and they leave the roster.

**Going after a party**

- Anyone free can be sent after any party in the tracking book, but only one
  search at a time per party. Sending is stamped.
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

**Content added beyond the brief's fields**

- Each tag in `classes.json` has an on-screen label and a debrief line for
  when it was a hidden hazard.
- The opening line of each debrief, one per outcome tier, is in `sim/debrief.gd`.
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
  `SPEC`: `sim/interview.gd` for the front desk, `sim/adventurer_chat.gd` for
  the hall.
- A choice's `requires` and its text may use only the public names in the
  `SPEC`. What the other person says may also use private ones, such as what
  the client believes. This keeps hidden facts out of the choices you see.

The game checks every graph when it starts, and `test_data.gd` fails on any
problem: a missing node, an unknown name, a private condition on a choice, or
a line that tries to carry an effect.
