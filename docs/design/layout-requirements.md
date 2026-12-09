# Layout Rework: Screens, the Desk and Things You Handle: Requirements

Draft 4, 30 November 2026. Built from David's description of the rework and four rounds of questions. It sits beside `conversation-system-requirements.md` and `rooms-and-testing-requirements.md` and uses the same markers:

- **[D]** decided by David.
- **[P]** proposed by Claude and not yet confirmed. Treat as a default until David says otherwise.

Requirement numbers are stable between drafts; new ones are added at the end of each section. IDs such as WAT-1, RM-7 or TLK-3 refer to the other two requirements documents. Section 19 lists any open questions.

The UX rework of 3 December 2026 (`ux-rework-build-brief.md`) replaced some of these requirements. Each one it replaced is marked "Superseded" below with the UXD number that took its place; its old wording is kept for the record.

---

## 1. Purpose

Today the whole game is one screen: the hall in the top half, paperwork panels in the bottom half, and a top bar. This rework turns the guild into a small set of connected views, drawn with depth, where the clerk handles things by hand: pulling a file from the shelf, pinning a slip to the board, pressing a stamp, carrying a new sword to the armoury. The rules of the game change little. What changes is that every list, button and dialog becomes an object or a place.

## 2. Constraints carried over from the existing game

- **CON-1 [D]** Only stamped paperwork moves the clock. Talking, watching, walking, pinning, carrying and tidying cost no time.
- **CON-2 [D]** Tone: play stays cozy. Handling things should feel pleasant, never like a punishment.
- **CON-3 [P]** The screen shows only what the clerk knows. A sign on a door, a figure in a room or a slip on the board never gives away a hidden value.
- **CON-4 [P]** The same seed and the same actions give the same results.
- **CON-5 [P]** Art stays pixel art drawn in code, as in `ui/art/`.
- **CON-6 [P]** Anything the player does often has a fast path (section 3). A six-month campaign is 168 days, so a chore that takes ten seconds is done for the best part of an hour.

## 3. Screens and moving between them

- **SCR-1 [D]** The game is laid out as several screens, with a 2.5D look, in place of one screen.
- **SCR-2 [D]** The base screen is the desk, with a view out over the guild hall: the people in it, the front door and the rest.
- **SCR-3 [P]** The views are:

| View | Reached from the desk by | What it is for |
| --- | --- | --- |
| Desk and hall | Start of each day; the way back from everywhere | Everything at the counter, and the paperwork on the desk |
| Under the desk | Choosing File on a person, or the down arrow | The shelf of files |
| Quest board | Clicking the board in the hall, or carrying a slip to it | Pinning, moving and taking down slips |
| Hallway | The left or right arrow key | The doors to the rooms |
| A room | Clicking its door in the hallway | Looking in, and whatever that room does |

- **SCR-4 [D]** The left or right arrow key turns the clerk from the desk to look down the hallway.
- **SCR-5 [P]** One key (Esc, or the down arrow in the hallway) always steps back toward the desk. From inside a room it goes to the hallway, and from the hallway to the desk.
- **SCR-6 [P]** Each move between views takes half a second or less. Going from the desk to the inside of a room takes a second and a half at most.
- **SCR-7 [P]** Fast paths: holding Shift cuts straight to the next view with no animation, a setting makes that the default, and once a door has been opened once, a number key at the desk goes straight to that room.
- **SCR-8 [P]** While the clerk is away from the desk, the desk bell rings when someone arrives at the counter, and a small bell mark shows in the corner of the view until the clerk goes back.
- **SCR-9 [P]** Nothing happens at the desk while the clerk is away from it, because only stamps move the clock. Nobody loses patience over a walk to the armoury.

## 4. The desk

- **DSK-1 [P]** *Superseded by UXD-1 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The lower part of the base screen is the desk top, seen from above at an angle. The upper part is the hall across the counter.
- **DSK-2 [P]** *Superseded by UXD-1, UXD-3 and UXD-4 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* Every panel and top-bar item in the current build becomes an object:

| Today | Becomes |
| --- | --- |
| Day and week in the top bar | A calendar on the wall beside the desk |
| A candle for each time slot | A row of candles on the desk. One burns down with each stamp |
| Desk budget | The cash box, which opens to show the ledger |
| Purse | The clerk's own coin pouch |
| Quests this week against the quota | A tally slate |
| Tracking book panel | A book on the desk. Click it to open it close up |
| Day log panel | The day book, beside the tracking book |
| Notices and reports | Papers in the morning tray, read one at a time |
| Front-desk cards for clients, applicants, requests and tradespeople | Gone. The people already stand at the counter; clicking them does what the cards did (section 5) |
| Quest board on the partition | The board on the hall wall, shown small, with its own close view (section 8) |
| Armoury button | The Armoury door, plus a stock ledger on the desk (CAR-9) |
| End Day button | Going to bed in your room, or snuffing the last candle (OWN-2) |
| Month summary button | A paper kept in the tray |

- **DSK-3 [P]** Hovering over an object names it. Hover text elsewhere stays as it is today.
- **DSK-4 [P]** *Superseded by UXD-5 and UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* One paper or book is open at a time in the middle of the desk, with the exception that a file and a form can lie side by side (CTR-6).
- **DSK-5 [P]** Things that land on the desk and counter (bought goods, loot, returned kit, slips waiting to be pinned) sit along the edges. An open paper always comes to the front, so a cluttered desk never blocks work.
- **DSK-6 [P]** The F3 overlay stays as it is.

## 5. Clicking people

- **MNU-1 [D]** Clicking an adventurer brings up a small set of options beside them. The first two are Talk and File.
- **MNU-2 [P]** The options depend on who the person is and why they are there:

| Who | Options |
| --- | --- |
| An adventurer on your caseload, in the hall | Talk, File, Call over (while a slip is on the desk, section 9) |
| A party back from a quest, at the counter | Debrief, File |
| Someone asking for work | Answer, File |
| An applicant | See applicant |
| A client | See client |
| A tradesperson | Trade, Send away |
| Staff, coworkers and other clerks' adventurers | Talk |

- **MNU-3 [P]** Later systems add their options here: Send to a room (WAT-2), Order exam, Nominate.
- **MNU-4 [P]** *Superseded by UXD-5 (section 7.7 of the brief) in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The options appear as small paper tags next to the figure. Number keys pick them. Clicking away closes them.

## 6. Talking at the counter

- **CTR-1 [D]** Choosing Talk has the adventurer walk over to the desk to speak with the clerk.
- **CTR-2 [D]** *Superseded by UXD-10 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* What they say appears in speech bubbles to the right of them.
- **CTR-3 [P]** *Superseded by UXD-6 and UXD-11 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The clerk's side is a notepad on the desk: topics under their headings, the three approach tabs (Warm, Businesslike, Pressing), and number keys as now. Typed input (TLK-6) goes on the same pad when it arrives.
- **CTR-4 [P]** *Superseded by UXD-10 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The clerk's own lines show as a bubble rising from the desk edge, so the exchange reads as two voices.
- **CTR-5 [P]** *Superseded by UXD-10 and UXD-13 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The last three bubbles stay on screen and older ones fade. A second page of the notepad holds the whole transcript. Clicking a bubble, or a line in the transcript, is the recall action (REC-1).
- **CTR-6 [P]** The file can lie open on the desk while its owner stands at the counter, so notes can be written during the talk. The chat inside the file dialog is removed, since talk now happens at the counter.
- **CTR-7 [P]** Asides and lie markers (LIN-7, HON-5) appear in the bubbles exactly as they do in the transcript today.
- **CTR-8 [P]** *Superseded by UXD-9 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The counter has one talking spot in front of the clerk. Anyone else at the counter waits to either side. In a debrief, the bubble's tail points at whoever is speaking.
- **CTR-9 [P]** When their patience runs out they excuse themselves and walk back to where they were (TLK-2). "That is all" from the clerk does the same.
- **CTR-10 [P]** Someone with something on their mind walks up on their own and waits, in place of the speech mark over their head.
- **CTR-11 [P]** Anyone in town can be called. Someone in the yard, the Testing Room or the Magic Room walks in from the hallway. Someone in an infirmary bed cannot come; the clerk goes to them.
- **CTR-12 [P]** *Superseded by UXD-12 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* In a room, the same bubbles and notepad are used to talk to whoever is there, without anyone walking anywhere.
- **CTR-13 [P]** Overheard talk (NPC-3) shows as small bubbles over the tables. Where people sit in the hall follows who they get on with (REL-4).
- **CTR-14 [P]** Interviews with clients and applicants, debriefs and trades use the same counter view: the person in front, bubbles to their right, and the form, debrief sheet or bill on the desk.

## 7. Under the desk: the files

- **FIL-1 [D]** Choosing File shifts the view as if the clerk were looking under the desk and pulling that adventurer's file from a shelf.
- **FIL-2 [P]** The view tilts down to the shelf, the folder with their name on its spine slides out, and the view comes back up with the folder open on the desk.
- **FIL-3 [P]** The down arrow at the desk looks under it without choosing anyone, so the clerk can pull any file: people who are away, missing, dead or gone from the guild. Today those files cannot be opened at all.
- **FIL-4 [P]** The shelf has three sections: on the roster, away on a quest, and closed. A closed file belongs to someone marked dead or who has left.
- **FIL-5 [P]** Closing a folder puts it back on the shelf by itself. Putting files away is never a chore.
- **FIL-6 [P]** A sign-up ends with a new folder being written up and going onto the shelf.
- **FIL-7 [P]** Marking someone dead moves their folder to the closed section in front of the player. If they walk back in, the folder comes back out.
- **FIL-8 [P]** The player can drag folders into any order within a section. The order is for looks only.
- **FIL-9 [P]** Blank forms and the stamp drawer (STP-6) are also kept under the desk.

## 8. The quest board

- **BRD-1 [D]** The player posts each quest by hand: the board comes up and the slip is pinned to it by the player.
- **BRD-2 [D]** Slips can overlap, so the board can look cluttered.
- **BRD-3 [D]** Where a slip sits, and whether it is covered, is for looks only. Adventurers notice every pinned slip equally.
- **BRD-4 [P]** Posting has two steps. Stamping the posting form uses a time slot, as now, and leaves a slip on the desk. Pinning it is free.
- **BRD-5 [P]** A quest is on the board only once it is pinned. A slip left on the desk cannot be asked for by an adventurer, and that is the only cost of leaving it there. Its deadline runs either way.
- **BRD-6 [P]** On the board, a slip is dragged to move it, sits at a slight tilt, and goes on top of whatever it is dropped on. A right click sends it to the back.
- **BRD-7 [P]** Hovering over a slip lifts it to the front and shows the whole slip, as hovering does today, so a buried slip can always be read.
- **BRD-8 [P]** Pin colours are the player's choice and mean whatever the player wants them to.
- **BRD-9 [P]** *Superseded by UXD-2 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The board in the hall view is a small copy of the real layout.
- **BRD-10 [P]** Slips come down too. The player takes one down to dispatch it (section 9). A dispatched slip is clipped into the tracking book beside its party. When the debrief is filed, the slip goes onto a spike on the desk.
- **BRD-11 [P]** A lapsed or withdrawn slip turns grey and stays where it is until the player takes it down and drops it in the basket. Old slips are one of the ways the board gets cluttered.
- **BRD-12 [P]** An adventurer asking for a particular quest walks to the board, takes the slip, and brings it to the counter. If the answer is no, they pin it back where it was.
- **BRD-13 [P]** Guild notices already planned for the board (the examiner's visit and seat list, EXM-20; chartered party names, PTY-6) are pinned in one corner by the staff. The player can move them.

## 9. Dispatch in person

- **DSP-1 [D]** A party is put together by calling adventurers over to the counter and assigning them in person, in place of ticking names on a form.
- **DSP-2 [P]** The steps:
  1. Take the slip down from the board. It comes back to the desk with the clerk.
  2. Click up to four people and choose Call over. They walk to the counter.
  3. The dispatch form on the desk lists whoever is standing there.
  4. Tick any kit to send with them, from the stock list on the form, one piece each as now.
  5. Offer them the job. Each of them answers in a bubble. Anyone who refuses says why in their own words, by the refusal rules already in the game.
  6. If everyone has agreed, stamp the form.
  7. The party walks off down the hallway to collect its kit, comes back through the hall and leaves by the front door.
- **DSP-3 [D]** Asking is free. A refusal no longer costs a time slot. This replaces today's rule.
- **DSP-4 [P]** Someone asking for work is already at the counter with the slip. Saying yes starts at step 2 with them in place, already agreed.
- **DSP-5 [P]** Sending someone back to their seat before stamping is free.
- **DSP-6 [P]** Search parties and runners (Send after them) are called over and sent the same way, starting from the tracking book.
- **DSP-7 [D]** Everyone at the counter has to agree before the form can be stamped. (Proposed: when someone refuses, the clerk sends them back and calls someone else, or drops the job; the rest keep their answers.)
- **DSP-8 [D]** An answer holds for the day. Asking the same person about the same job gets the same answer, so asking again is no way round a refusal. (Proposed: changing who they would go with can change it, since company is part of why people agree or refuse.)
- **DSP-9 [P]** Being asked and refusing is still remembered by the person, as refusals are today.

## 10. Stamping by hand

- **STP-1 [D]** Stamps are pressed by hand.
- **STP-2 [P]** A stamp rack stands on the desk. Clicking a stamp picks it up and it follows the pointer. Clicking a paper presses it. The mark stays where it was pressed.
- **STP-3 [P]** A paper shows a faint box where a stamp is expected, but a press anywhere on the paper counts. Pressing a stamp on a paper that does not take it does nothing.
- **STP-4 [P]** This replaces every red-ink button. Each action that is stamped today, or is planned as stamped in the other documents, is done by pressing a stamp on its paper.
- **STP-5 [P]** The stamps:

| Stamp | Used for | Uses a time slot |
| --- | --- | --- |
| The guild seal | Posting, signing up, dispatching, filing a debrief, signing a bill, sending a search, and every stamped order to a room | Yes |
| Rank stamps, F to S | Putting a rating on a posting form or a sign-up form | No |
| Missing | Marking an overdue party missing, in the tracking book | Yes |
| Deceased | Marking a party or a person dead | Yes |

- **STP-6 [P]** Missing and Deceased are kept in a drawer under the desk, not on the rack. Fetching the stamp is the confirmation, so there is no "are you sure" box.
- **STP-7 [P]** A stamp cannot be undone.
- **STP-8 [P]** When the last candle is out, the ink pad is dry and the seal leaves no mark until the next day.
- **STP-9 [P]** The clerk carries the seal on a cord, so orders given in a room (a treatment, an exam, a training focus) are stamped there without walking back to the desk.
- **STP-10 [P]** The existing stamp-mark animation is kept. A setting adds a key that stamps the open paper in its box, as a fast path.

## 11. The hallway

- **HAL-1 [D]** The rooms are reached by turning from the desk and walking down a hallway with a door for each room.
- **HAL-2 [D]** A sign hangs from each door showing what is behind it.
- **HAL-3 [D]** Clicking a door moves the clerk to it, opens it, and looks inside.
- **HAL-4 [P]** The hallway is one view, drawn looking down its length, with doors on both sides and stairs at the far end.
- **HAL-5 [D]** The doors are the Armoury, the Cellar, the Testing Room, the Training Yard, the Magic Room, the Infirmary, the guild master's office, and the stairs up to your room.
- **HAL-6 [P]** This replaces the row of door tabs in stage 3 of the rooms build plan (RM-6), and the Infirmary button in its stage 1.
- **HAL-7 [P]** Doors can show what anyone walking past would notice: an "Exam in progress" board on the Testing Room or the Cellar, a lamp lit outside the Infirmary when a bed is taken, sounds from the yard.
- **HAL-8 [P]** People going to and from the rooms are seen walking the hallway.

## 12. The rooms

- **ROM-1 [P]** Each room is one view from just inside its door, showing its fixtures, its member of staff and whoever is there.
- **ROM-2 [P]** Walking into a room is the free "look in" from the rooms requirements (WAT-1, WAT-4). What the clerk sees there becomes something the clerk knows.
- **ROM-3 [P]** Tests, exams and drills the clerk watches or takes part in (PLY-2) are played inside the room, with the candidate in front, the proctor's comments in bubbles and the moves on the notepad.
- **ROM-4 [P]** Clicking a person in a room gives the same options as in the hall.
- **ROM-5 [P]** The Infirmary shows its beds with whoever is in them. Sitting with someone and ordering care are done at the bedside.
- **ROM-6 [D]** The Cellar has its own door and does two jobs: it stores goods, and it is where the E rank exam is held. (Proposed: the goods are loot bought to resell, such as monster parts, salvage and trade goods, while gear and consumables for lending go in the Armoury; which room a thing goes in stays the player's choice and for looks only, CAR-3. The Long Watch drill, PTY-2, is held here too. An exam or drill is run among the stores, which stay where they are and are not harmed.)
- **ROM-7 [P]** The Cellar is organised the same way as the Armoury (ARM-3 to ARM-6), with barrels, crates and hooks in place of racks.

### The Armoury

- **ARM-1 [D]** Inside are shelves and a table holding everything the guild owns.
- **ARM-2 [D]** The player can organise it.
- **ARM-3 [P]** Things are dragged between the shelves, racks, pegs and the table. Nothing has a required place.
- **ARM-4 [P]** The player can write a label on each shelf.
- **ARM-5 [P]** Something lent out leaves a faint outline where it was kept.
- **ARM-6 [P]** Hovering over a thing shows what the stock ledger says about it: name, state and value.

### The guild master's office

- **GMO-1 [D]** The guild master's office is one of the doors.
- **GMO-2 [D]** The office is built, and the guild master is a hand-written character: Godric Stannard (decided 9 December 2026). An old adventurer who has run the hall for twenty years and come to know his ledgers better than his people. He first comes out of the office on the night of the first plot's finale (plot requirements, FIN-15), and is a staff record from then on.
- **GMO-3 [P]** The office is where the clerk is reviewed (the month's summary, promotions, quota warnings, inquiries, dismissal) and where requests for room fixtures beyond the desk budget are made (RM-7). Until it is built, the door is there and shut, with a "Not to be disturbed" sign, and the month's summary stays a paper in the tray.

### Your room

- **OWN-1 [D]** The clerk's own room is one of the doors.
- **OWN-2 [P]** Going to bed ends the day. Snuffing the last candle on the desk does the same, as the fast path.
- **OWN-3 [P]** Each morning starts at the desk, to save the walk down.
- **OWN-4 [P]** The room has a shelf for letters, gifts and keepsakes from the people the clerk has looked after.
- **OWN-5 [D]** The room is upstairs in the guild.
- **OWN-6 [D]** Rent is paid there. (Proposed: from the clerk's purse, at a strongbox by the door, together with food; a paper on the door says what is owed and when.)
- **OWN-7 [D]** The player can buy things for the room.
- **OWN-8 [D]** It is kept simple at first. (Proposed for the first version: a bed, the strongbox, the keepsake shelf, and a short list of furnishings bought from visiting tradespeople with the clerk's own money, such as a rug, a lamp, a chair and a picture. The player carries each one up and places it. Furnishings are for looks only.)

## 13. Carrying and storing

- **CAR-1 [D]** Things the guild buys are put on the desk. The player picks them up, carries them to the room they belong in, and stores them.
- **CAR-2 [D]** Carrying is inbound only. Parties collect their own kit, and the player never fetches anything out of a room for a party or a tradesperson.
- **CAR-3 [D]** Where a thing is kept is for looks only. It has no effect on whether it can be lent, how it wears, or anything else. The one exception is CAR-10.
- **CAR-4 [P]** It follows that something still lying on the desk can be ticked on a dispatch form. The party picks it up from wherever it is.
- **CAR-5 [P]** Things land on the desk from a signed bill of sale and from loot bought at a debrief.
- **CAR-6 [D]** A returning party leaves borrowed kit on the counter, and the player carries it back to where it is kept. (Proposed: it is put down at the debrief, so its state can be seen as it comes back.)
- **CAR-7 [P]** A tradesperson carries off what they buy from the guild.
- **CAR-8 [P]** The clerk carries two things in hand, shown at the bottom corners of the view, or a crate from under the desk that holds everything on the desk and counter at once. Clicking a shelf, rack or table puts down what is held.
- **CAR-9 [P]** A stock ledger on the desk lists everything the guild owns, its state and which room it is in, as the Armoury list does today, so checking stock never needs a walk.
- **CAR-10 [D]** Some things have to be carried to a room before they can be used there. An item must be in the Magic Room to be appraised, and a fitted limb must be in the Infirmary to be fitted. (Proposed: the item is laid in the circle, or on the Infirmarian's table, and the order is then stamped there with the seal. Chalk and reagents for the wards, MAG-4, are carried to the Magic Room the same way.)
- **CAR-11 [P]** Things the clerk buys for their own room are carried upstairs (OWN-8).

## 14. The look

- **VIS-1 [D]** The views have a 2.5D look.
- **VIS-2 [P]** This is done with flat layers, not a 3D scene. Each view is built from back, middle and front layers that slide at different speeds when the view moves, and figures are scaled by how far away they stand, as the hall already does.
- **VIS-3 [P]** The moves between views:

| Move | How it looks |
| --- | --- |
| Desk to under the desk | The view tilts down past the desk edge to the shelf |
| Desk to the board | The view pushes in toward the board on the hall wall |
| Desk to the hallway | The view swings round, the hall sliding off one side |
| Hallway to a door | The view pushes forward with a slight bob, the nearer doors sliding past |
| Through a door | The door swings open in three frames, then the room |

- **VIS-4 [P]** *Superseded by UXD-8 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The game is drawn at 1280 by 720 with art pixels three screen pixels wide. How big the window is on the screen is set out under "The window" below.
- **VIS-5 [P]** New art, all drawn in code: the desk top and its objects, the shelf and folder spines, the board close up with slips and pins, the hallway with its doors and signs, an interior for each room, a small picture for each of the 37 items and each furnishing, the stamps and their marks, bubbles with tails, and option tags.

### The window

- **WIN-1 [D]** The game has a stated window size, so the whole game is always on the screen.
- **WIN-2 [P]** *Superseded by UXD-8 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* Everything is laid out for 1280 by 720, as now. The picture is scaled to fill the window and keeps its shape, with plain bars at the sides or top if the window is a different shape.
- **WIN-3 [P]** *Superseded by UXD-8 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* On start the window opens at the largest of 1280 by 720, 1920 by 1080, 2560 by 1440 or 3840 by 2160 that fits inside the usable part of the screen, leaving room for the taskbar and the window's title bar. On a screen too small for 1280 by 720 it opens smaller and scales down, so no part of the game is ever off the screen.
- **WIN-4 [P]** The window can be resized by dragging, down to 960 by 540. F11 switches to full screen and back. The size and the full-screen choice are remembered for next time.
- **WIN-5 [P]** Every view, paper and book fits inside 1280 by 720. Nothing is ever placed partly outside the picture, and nothing that can be clicked sits within 16 pixels of its edge.
- **WIN-6 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* A paper or book never grows taller than the picture. When it has more on it than fits, it scrolls (SCL-1).

### Scrolling

- **SCL-1 [D]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* Every menu has a scroll bar, so everything on it can be seen.
- **SCL-2 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* "Menu" means every paper, form, book, ledger, list and pad: the file and each of its sections, the posting, sign-up and dispatch forms, the debrief sheet, bills of sale, the tracking book, the day book, the stock ledger, papers in the tray, summaries, the notepad's topics and transcript, option tags when there are many, and the F3 overlay.
- **SCL-3 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The bar shows whenever there is more than fits and is drawn in the paper's own style. It answers to the mouse wheel, dragging the bar, clicking the track, the up and down arrows while the pointer is over it, and Page Up and Page Down.
- **SCL-4 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* Text is never cut off, never shortened with dots and never drawn under another thing. Long lines wrap.
- **SCL-5 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The part of a paper that must always be reachable (its stamp box, its closing button, a form's totals) stays fixed at the foot of the paper, outside the part that scrolls.
- **SCL-6 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* A list that has scrolled keeps its place while the paper stays open, and shows a small mark at the top or bottom edge when there is more in that direction.
- **SCL-7 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* The views themselves (hall, board, hallway, rooms) do not scroll. A store with more things than its shelves show gains another shelf, reached with a bar at the side of the room.
- **SCL-8 [P]** *Superseded by UXD-7 in `ux-direction-2026-12-03.md`, built from `ux-rework-build-brief.md`.* A test opens every paper with the longest content the data allows, at 1280 by 720 and at 960 by 540, and fails if any text or control is outside the picture or cannot be scrolled to.

## 15. Simulation, replay and tests

- **SIM-1 [P]** Looks live in a layout record: where each slip is pinned, its tilt and pin colour, the order of folders, the exact spot each item sits in, shelf labels, furnishings, and where stamp marks were pressed. It is saved with the game, is never read by any rule, and is not in the action log.
- **SIM-2 [P]** A test checks SIM-1: shuffling the layout record never changes the simulation's snapshot.
- **SIM-3 [P]** New recorded actions, all free: `pin_quest(quest_id)`, `take_down(quest_id)`, `offer(quest_id, member_ids, kit_uids)` and `move_item(uid, room)`. `post_quest` stops putting the slip on the board; `pin_quest` does that (BRD-5).
- **SIM-4 [P]** `offer` returns each member's answer and why. It draws on a generator of its own, keyed by the day, the quest and the members, so the answer holds for the day (DSP-8) and asking never changes any other roll. `dispatch` keeps its arguments, costs its slot as now, and goes through only for a party whose offer was accepted by everyone that day (DSP-7). It no longer rolls refusals itself.
- **SIM-5 [P]** Walking into a room calls the free `look_in(room)` from the rooms plan. The simulation does not track where the clerk is standing.
- **SIM-6 [P]** The random player pins every slip straight after posting it and offers before each dispatch. Headless tests call the actions directly and need no views.
- **SIM-7 [P]** The screen is rebuilt around a view manager in place of the single `ui/main.gd` layout. Every view still reads only the view functions.
- **SIM-8 [P]** `test_ui.gd` and the screenshot tool are rewritten for the views, one screenshot per view.
- **SIM-9 [P]** Each armoury entry gains a `room`: desk, armoury, cellar, magic room, infirmary or the clerk's room. It is the only part of where a thing is that a rule reads, and only for CAR-10. `appraise` and `fit_limb` check it.

## 16. What this changes in the other documents

| Document | Change |
| --- | --- |
| Rooms build plan, stage 1 | The Infirmary is a door and a room view, not a button and a dialog. `fit_limb` needs the limb in the Infirmary (CAR-10) |
| Rooms build plan, stage 2 | The E exam is played in the Cellar view (ROM-6). Other exams held in the guild are played in their rooms (ROM-3) |
| Rooms build plan, stage 3 | The door tabs become the hallway (HAL-6). Watching and requests are unchanged |
| Rooms build plan, stages 4, 6 and 7 | Test, drill and reading scenes are played in their rooms (ROM-3). Every stamped order is a press of the seal (STP-4, STP-9). `appraise` needs the item in the Magic Room (CAR-10) |
| Conversation requirements | Talk happens at the counter with bubbles and the notepad (section 6). TWN-10's lingering near the desk becomes walking up (CTR-10) |
| Every document that adds a dialog, list or report | It follows the window and scrolling rules in section 14 |
| README, How to play and "Rules the brief left open" | Rewritten for the views. A refusal no longer costs a time slot (DSP-3) |

## 17. Build order

- **ORD-1 [P]** Built in stages, each playable:
  1. The view manager and the base screen: the window rules (WIN), scroll bars on every paper (SCL), desk objects in place of the panels and the top bar, and the option tags on people.
  2. Talking at the counter: walking over, bubbles, the notepad, the file open on the desk, and the shelf under the desk.
  3. Stamping by hand.
  4. The board close up: pinning, overlap, taking down, and adventurers at the board.
  5. Dispatch in person, with free offers.
  6. The hallway, the Armoury and the Cellar as stores, carrying and storing, and returned kit on the counter. Other room interiors, and the deliveries in CAR-10, arrive with their stages of the rooms plan.
  7. Your room: going to bed, rent, and furnishings.
  8. Later: the guild master's office.

## 18. Done when

- A day can be played end to end without a panel, a top-bar button or a red-ink button: clients seen at the counter, a slip stamped and pinned, a party called over, asked and sent, a debrief taken, returned kit and bought loot carried away and stored, and the day ended in bed.
- On David's screen the whole window is visible on start, and every paper can be read to its end.
- Every test passes headless, and a random campaign runs its six months without errors.

## 19. Open questions

1. **Window size** (WIN-3, WIN-4). What is the resolution of the screen you play on, and is display scaling turned on (125% or 150% in Windows)? The proposed rule picks the size for you, but the smallest allowed size should be checked against your screen.
