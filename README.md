# Guild Front Desk

A 2D, menu- and dialog-driven prototype about a clerk at an adventurers' guild.
You rate incoming quests, send parties out, track them while they are away,
and learn from their debriefs what each quest really was. The game never
shows a success chance.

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

The whole prototype is built. 91 tests pass headless.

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
| Top bar, on the ceiling beam | Day and week, a candle for each time slot (lit while it is left), desk budget, purse, quests completed this week against the quota | **End Day** |
| Quest board | A note for each posted quest: its tags, reward, deadline, and your rating stamped in red. Hover over a note for the whole slip. | **Dispatch** a party |
| The hall | Every adventurer in town, at the tables or by the walls, with a name tag. Hurt ones wear a plaster and a bandaged arm; badly hurt ones a head bandage and a sling. Hover over someone for their class, claimed rank, and condition. A party back from a quest stands up close at the counter under a bubble. | Click someone to open their **File**. Click **Debrief** in a party's bubble. |
| Intake tray | New quest slips | Pick a rating from **F** to **S**, then **Post** it. Or **Reject** it. |
| Tracking book | Parties away: who, which quest, the day they left, the day they are expected back, and Away, Overdue, or Missing | **Mark missing** an overdue party, then **Mark dead** |
| Day log | What happened today | Nothing |

The hall is alive but never tells you anything the paperwork does not.
People breathe and blink, the fire burns, and the cat sleeps by the hearth.
Townsfolk walk in with each morning's slips. A party you send out walks to
the door; one coming back walks in to the counter. Ending the day brings a
quick dusk over the hall.

Buttons in red ink are stamped actions that use a time slot. Buttons in
black ink are free.

1. Each morning one or two slips arrive in the tray. Read the client's words,
   rate the quest, and post it, or reject it for free.
2. On the board, click **Dispatch**, tick one to four adventurers, and click
   **Stamp**. The form gives no advice.
3. When a party comes back it waits at the counter. Click **Debrief** in its
   bubble to hear what happened, what the quest's true rank was, and any
   hidden hazard.
4. Click anyone in the hall to open their file: their likeness, past quests,
   and your own notes. **Talk** costs nothing and may tell you something. A
   **Rank test** costs 20 copper from the desk budget and shows their true
   rank for good.
5. A party that is late shows as Overdue. From 4 days overdue, each day it
   draws a complaint until you **Mark missing**. A missing party can be
   marked dead, which takes its members off the roster. If they walk back in,
   the desk owes them back pay.
6. Posting, dispatching, debriefing, rank tests, and marking missing or dead
   are stamped. Each lands a stamp on its paper and uses one of your eight
   time slots. When the slots run out, those buttons switch off until you
   click **End Day**.
7. After days 7, 14, 21, and 28 a summary of the week appears. After day 28
   the month summary follows, and the **Month summary** button in the top bar
   brings it back.

The F3 overlay lists every adventurer's true rank, each party's fit score,
roll, outcome, and real return day, and the true rank and hazards of every
slip. While it is showing, the dispatch form also shows the fit of the party
you have ticked.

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
Scripts              14
Tests                91
Passing Tests        91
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
saves the dispatch form, an adventurer file, and a debrief. It needs a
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
| `intake` | How many new slips arrive each morning (fewest and most) |
| `quota` | Quests to complete each week |
| `party` | Smallest and largest party |
| `fit` | The fit score: the starting value, each adjustment, and the 5 to 95 limits |
| `roll` | The range of the outcome roll |
| `tiers` | Each outcome tier: its lowest margin, work and pay multipliers, harm, and lateness. Listed best first; the last tier catches everything below. |
| `duration` | Fewest work days, and the extra day for coming back hurt |
| `injury` | Days in town to heal from Hurt and Badly hurt |
| `overdue` | Days overdue before complaints start, and back pay for a party wrongly marked dead |
| `money` | Starting desk budget and purse, guild fee percentage, commission, rank test cost |

**The tests do not read `data/tuning.json`.** They use their own copy of the
brief's starting values, `tests/fixtures/tuning_brief.json`, so tuning the game
never breaks them. If you add a new key to `data/tuning.json`, add it to the
fixture too; a test checks that both files have the same keys.

The other data files hold content:

| File | Holds |
| --- | --- |
| `data/classes.json` | The ranks, the eight tags (with their on-screen label and the debrief line used when a tag was a hidden hazard), and the 12 classes |
| `data/quests.json` | 48 quest slips, ranked F to C |
| `data/adventurers.json` | The six placeholder adventurers and their lines, plus the lines anyone hurt may add when you talk to them |

## Project layout

```
addons/gut/      GUT test framework (third-party, MIT license, do not edit)
data/            JSON content and tuning numbers
sim/             The simulation: plain GDScript, no nodes or UI, testable headless
  simulation.gd    The whole game state and every player action. The screen reads only view().
  calendar.gd      Days, weeks, and time slots
  quest.gd         One quest slip and its status
  adventurer.gd    One adventurer: condition, healing, rank test, past quests
  party.gd         A group sent on a quest, with its hidden outcome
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
  hall_scene.gd    The hall seen from the desk: people, the counter, bubbles, townsfolk
  hall_person.gd   One person in the hall: breathing, blinking, walking, clickable
  top_bar.gd, board_panel.gd, intake_panel.gd,
  tracking_panel.gd, day_log_panel.gd     The other areas of the screen
  modal.gd         Base for dialogs that open over the screen
  dispatch_dialog.gd, debrief_dialog.gd, file_dialog.gd,
  notice_dialog.gd The dispatch form, debrief, adventurer file, and
                   summaries and back-from-the-dead notices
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
                 and tests/fixtures/tuning_brief.json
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

- Each morning's slips are drawn at random from the quests not seen yet, so
  each quest arrives at most once a month.
- The hidden hazard penalty applies even when a member's class happens to cover that tag.
- Rating accuracy counts each debriefed quest once, comparing your rating with
  its true rank. It reports exact matches and ratings within one rank.

**The screen**

- Slips, the dispatch form, and a board note's hover text show "Back in about
  N days", the trip the slip itself describes (there, the work, and back). This
  is the same date the tracking book shows as Expected.
- Buttons for stamped actions switch off when no time slots are left. Reject
  and End Day stay on.
- A debriefed quest that returns to the board shows what the debrief revealed:
  its true rank and any hidden hazard.
- Every stamped action lands a stamp mark on its paper: POSTED on the slip,
  DISPATCHED on the form, DEBRIEFED on the returned party's bubble, TESTED on
  the file, and MISSING or DEAD on the tracking book row. The mark shows for
  0.7 seconds, with clicks held, before the screen moves on.
- A file can be opened for anyone in the hall, including those waiting for a
  debrief. Someone away cannot be looked up until they are back.
- Notes are saved when the file is closed, and before a rank test.
- Talk draws its line from the game's seeded random number generator, like
  everything else, so a replayed month says the same things.
- Talk picks from greetings and hints. The goodbye lines in
  `adventurers.json` are written but not used anywhere yet.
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
- The townsfolk who bring in slips are only for show: one per new slip. They
  cannot be clicked and do not touch the simulation.
- The art, people's breathing and blinking, and where they stand use none of
  the simulation's random numbers, so a seeded month plays out the same.

**Content added beyond the brief's fields**

- Each tag in `classes.json` has an on-screen label and a debrief line for
  when it was a hidden hazard.
- The opening line of each debrief, one per outcome tier, is in `sim/debrief.gd`.
- `adventurers.json` has `injury_lines`: three lines for Hurt and three for
  Badly hurt, one of which Talk adds when the adventurer is injured.
