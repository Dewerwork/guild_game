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
| 13. Memory and talk: stage 1 of the conversation system (`docs/design/`) | **Done:** the event record, memories, the bond with the clerk, talking by topic and approach, the screen for it, the line report, and the brief's acceptance scenario. All twelve have backstory facts and lines, approved on 3 December |
| 14. Back and forth: debriefs you can question, and haggling over loot and bills of sale | **Done** |
| 15. Relationships and the hall: stage 2 of the conversation system | **Done.** Stage 2 built: how each person feels about each other, what moves it, what each pair are to each other, the day in the hall (who sits with whom and what passes between them), overheard talk, talking about people (what they are to each other, whom they would go out with and whom not, and the clerk patching things up), romance and grief (courting, couples, weddings and break-ups, grief, and leaving together), promises and farewells (six kinds of promise checked against what the clerk does, requests to go out with someone or not to, and the goodbye visit the clerk can talk round), and the content: every sheet now carries `gender`, `drawn_to`, kin and starting feelings, so romance is on; each of the twelve has about fifty new lines and the desk words for requests and farewells, there are about a hundred written exchanges for the pairs the sheets describe and eighty-one generic ones, approved on 3 December. The relation report and the acceptance scenarios close it; the numbers are in the pull request |
| 16. Rooms loose ends: step A of `docs/design/next-build-plan.md`, as `docs/design/step-a-build-brief.md` decides it | **Done.** Room requests go by trust in the clerk, not loyalty (A1), and a quest that fails under your signature, one that goes well for the ambitious, and an exam called against their wish move trust (A2). Being assessed, treated, signed fit against advice, getting worse, being hurt in an exam and dying in town are events people remember, the clerk's file words, and talk can bring up. A death in town or in an exam is grieved like a death on a quest: friends grieve, a spouse is widowed, promises about the dead end. Mirabel Lune has a staff record. The twelve have last words. Openers, appraisals, file wording and last words were approved on 3 December |
| 17. The desk: the window, scroll bars, desk objects and option tags (layout stage 1, step L1 of `docs/design/next-build-plan.md`) | **Done.** The window opens at the largest size that fits the screen, can be resized and put full screen (F11), and remembers itself. Every long paper scrolls on a paper frame with its heading and buttons fixed, and a fit test opens each at its fullest. The top bar and the side panels are gone: their figures and buttons are things on the desk (calendar, candles, slate, cash box, pouch, tray, bed board, exam slips, books). Clicking a person in the hall opens numbered tags with what you can do; the front desk's cards are gone. Nothing in `sim/` changed |
| 18. The counter and the shelf (layout phase L2 of `docs/design/full-build-plan.md`) | **Done.** Whoever you deal with walks to the talking spot at the counter and speaks in speech bubbles, while you pick what to say on a notepad on the desk; a returned party stands side by side, and each answer comes from whoever gives it. The posting form, sign-up form, debrief sheet, bill of sale and file lie on the desk with the hall in view, and lift over it on Tab. Overheard talk plays in bubbles over the table. The down arrow tilts to a shelf of every file kept (on the roster, away, closed), whose order you arrange. The simulation gained one view function, `files_view()` |
| 19. Stamping by hand (layout phase L3 of `docs/design/full-build-plan.md`) | **Done.** Every red button is gone. The guild seal and the rank stamps stand in a rack at the front of the desk; Missing and Deceased are in the drawer under it. A stamp is picked up and pressed on the paper, in the faint box where it is expected, and does what the button did; the mark stays where it was pressed, and on a file or a tracking book entry it is there again next time. The ink pad goes dry with no time slot left. Enter can seal the open paper. Nothing in `sim/` changed |
| 20. The quest board (layout phase L4 of `docs/design/full-build-plan.md`) | **Done.** A sealed posting form becomes a slip in the slip tray; the clerk carries it to the board and pins it where they like. Slips overlap, move, go to the back, lift on hover, change pin colour, and come down again; lapsed ones go grey and into the basket. The hall's board shows the same slips small. Someone asking for a quest takes its slip to the counter and pins it back if refused. Dispatched slips are clipped in the tracking book; filed ones go on the spike. The simulation gained `desk_slips`, `pin_quest` and `take_down`; adventurers ask only for what is pinned |
| 21. Dispatch in person (layout phase L5 of `docs/design/full-build-plan.md`) | **Done.** The dispatch form lies on the desk under the slip. People are called over to the counter from their tags, up to four, and sent back the same way, with kit picked beside each name. **Offer the job** is free: each answers in a bubble, a tick or a cross goes by their name, and the same ask gets the same answer all day. The seal sends them only once everyone has a tick, and they walk out by the front door. Sister Thole's fitness slip is sealed at the counter. Search orders lie on the desk too, with their runner or rescue party called over. The simulation gained `offer`; `dispatch` sends only a party that agreed |
| 22. The hallway, the stores and carrying (layout phase L6 of `docs/design/full-build-plan.md`) | **Done.** The left or right arrow turns to a hallway of doors with signs; the Armoury and the Cellar open, the other doors are shut and say why, and a number key goes back to a room once its door is opened. Both stores have furniture with slots, brass plates to label, outlines for things lent out, and bays when full. Goods bought land on the desk and kit brought back on the counter; the clerk carries them in two hands or the crate, and puts each where they like. A party sent out goes by the hallway for its kit. The bell rings for someone at the counter while the clerk is away. A base room view is ready for the rooms. The simulation gained a room on each item and `move_item` |
| 23. Walking into the rooms (rooms phase R3 of `docs/design/full-build-plan.md`) | **Done.** Each morning everyone in town goes to the hall, the yard, the Magic Room or a bed, and the hall seats only those in it. Every door opens on its room: walking in looks in for free, and what is seen goes into each file. The Infirmary is a room with beds, bedside tags and Sister Thole's order book; limbs are fitted once on her table. Exams are played in their rooms, with the moves on the notepad and the margin on a slate; the E exam is in the Cellar. Anyone can be sent to the yard or the Magic Room for the day with a sealed chit, and may refuse in their own words. Talk happens where people stand, and Come to the desk brings them up. Rooms take a few bookings a day, and fixtures can be bought. The bed board, exam slips, Infirmary dialog and exam dialog are gone |
| 24. Attribute tests, readings and reports (rooms phase R4 of `docs/design/full-build-plan.md`) | **Done.** Eighteen tests, two or three for each attribute, in the yard with Jory Brask, the Testing Room with Hugh Tallis, or the market. The Send to chit lists the ones that suit someone, with their costs and times; sealed, they go and the test opens in its room. Push climbs a ladder of steps, Hold tries a step again, Change tack moves to another test of the same attribute, Ask puts a question in the Oral, the Panel and the Angry Client, and Stop ends it; the proctor advises in bubbles. Pushing past someone's true score can hurt them but never kills. The reading is a word band, or a floor if stopped early, with a reason for anything that pulled it: the proctors' biases, nerves, a format's fit. Tests catch hidden conditions, dreads, a misfiled class and talents, and a report that finds a weakness files a warning that the inquiry record remembers if ignored. The report comes to the desk the next morning, the file has a Readings table, and the next talk offers to tell them straight, soften it or keep it on file |
| 25. Training and growth (rooms phase R5 of `docs/design/full-build-plan.md`) | **Done.** Anyone with three days in the yard in a week trains once at the week's end: what they enjoy, or a focus the clerk sets on the Send to chit, with an optional sparring partner. Jory Brask teaches when someone pays him (the desk, for a focus you set; otherwise their own coin, if they will spend it). Attributes rise by chance from their growth, faster with Jory, up to 20; skills gain points toward their next rating, up to 3; training never gives experience. Six weeks retraining toward the class on file makes it their best class. Training worn out risks a strain. Sparring moves how two people feel about each other and can start a mentorship or a rivalry. Jory's yard log, a line per trainee, is chalked on a board in the yard and copied to each file |
| 26. Party drills, the party exam and charters (rooms phase R6 of `docs/design/full-build-plan.md`) | **Done.** The Send to chit orders a drill for someone and those ticked: the Carry, the Long Watch in the Cellar, the Wrong Map or the Shared Purse. It is played in its room, the party in front of the slate, Jory's words in bubbles and twists on the notepad (lose the leader, pull out the healer, add a stranger, rush it, put out the lights); Jory sets off his own if you do not. Each beat reads the people in it, nothing scripted: who carries, who complains, who notices the wrong map and who follows it down, who opens the chest, how the purse is split. The report is words only, under fixed headings. Drills move feelings, can hurt but never kill, and a recent Wrong Map helps on long jobs. Watch supper is a free tag on a hall table. The party exam, judged by Jory and Hugh over two days, charters a party with a name; it goes on the board, the dispatch form calls it over in one click, and sending part of it costs those sent morale |
| 27. The Magic Room (rooms phase R7 of `docs/design/full-build-plan.md`) | **Done.** The Send to chit sends someone to Mirabel Lune for a reading. The Font names what their magic answers to and the class it belongs to, and finds a spark in someone who has never cast; the Circle is cast until spent, Mirabel stopping it when the chalk warms unless you push on, and reads arcane work, reserve and control; the Lantern finds curses, grave-cold, fey marks and bargain-marks, and the signs of where they have been. The Font and the Lantern need their agreement, and Nessa refuses the Font in her own words. Mirabel's four rules colour every reading, each with its reason or margin. A thing carried to the Magic Room and laid in the circle can be appraised; a cursed one lent out curses whoever carries it. The wards cost money each week; Mirabel pays what the desk does not until her purse runs dry around month six, and then accidents are twice as likely and can kill. Her chalk ledger on the wall sets the desk's share. Casters can train with Mirabel, slower and riskier than the yard, and Wardwork lifts magical conditions |
| 28. The staff as characters (rooms phase R8 of `docs/design/full-build-plan.md`) | **Done.** The five staff have full sheets, kept as documents in `docs/staff` and checked against their records. Each has a story of seven or so beats that happen as a campaign goes, and wait as a scene in their room until the clerk hears them: Sister Thole's hand on the third morning you watch the Infirmary, Jory's story of Ned at the Bull once you have called one of his bouts rightly, Mirabel's offer to be Linna's patron once she reaches C, and more. The last beat of each arc can break their bias, for everyone or for one person. Talk to any of them where they work, with a waiting scene first, then the room and what they can be asked. Someone retired from adventuring can be taken on as an orderly or as the D bout's veteran, and stands in the room as they looked. Lark Penhallow, marked dead by another desk, can walk back in. Beats that need the threats, inquiries or the clerk's rank wait, and are listed as warnings |
| 29. Your room (layout phase L7 of `docs/design/full-build-plan.md`) | **Done.** The stairs at the end of the hallway open on the clerk's room: a bed, a strongbox by the door, a window, a shelf, and marked spots for furnishings. Clicking the bed asks "Turn in for the night?" and ends the day, and the morning starts at the desk; the snuffer stays as the quick way. Room and board cost 6 and 4 copper a week, due on the week's last day: paid at the strongbox, for free, or taken from the purse at the end of that day, with what the purse cannot cover owed as arrears and a notice. A paper on the door says what is owed. A visiting tradesperson brings up to two furnishings of their kind, on their bill under a heading of their own, bought from your purse with a black button and no time slot. They land on the desk, are carried like anything else (the larger ones in both hands), and stand where you put them; they do nothing but look well. The window shows the season. The shelf waits for letters; nothing sends any yet |
| 30. Gossip between people (pull request 1 of `docs/design/gossip-lies-standing-build-brief.md`) | **Done.** People at a table pass on what they remember to those who do not know it, the juiciest and freshest first, more readily between friends and from the sociable than the disciplined. A retelling can grow, give the wrong reason or blame the wrong person, in soft facts only; someone who was there tells it as it was. Whoever hears it remembers having heard it, never as having been there, and feels about the people in it as an onlooker would, more faintly. A juicy rumour becomes the pair's overheard exchange. The clerk can ask "What's the talk?", hears whom it came from, and holds it as told, true or not. Hurts and deaths on a job someone pressed on carry the blame. The lies, inquiries and standing of the later pull requests are not built |
| 31. The clerk's part in gossip (pull request 2 of `docs/design/gossip-lies-standing-build-brief.md`) | **Done.** In a chat, under Gossip, the clerk can pass on news the clerk knows, in the clerk's own version, or start a rumour in three picks: about whom, which of eight inventions (four unkind, four favourable), and with whom or on which job. A rumour the clerk knows someone holds can be denied (on trust, harder the more people they had it from), corrected from the file (where the file says otherwise), or they can be asked to drop it (on liking and discipline). Whoever a rumour from the clerk reaches within three tellers, and who knows better, catches the clerk out: news of that travels too, costs trust (and from whom it was about, liking and loyalty, or lifts them if it was kind), and counts a mark against the clerk for the review to come. Lost trust and liking come back a point a week. Telling a private fact from someone's file waits for a later pull request |
| 32. The clerk's reputation (pull request 3 of `docs/design/gossip-lies-standing-build-brief.md`) | **Done.** Everyone holds a view of the clerk, never shown as a number: a total over what they remember the clerk doing, to them or to others, fading as the memory fades and capped either way. A broken promise, a filing below what they claimed, a job underrated that cost a life, or one they went on signed fit against the infirmary's advice that went badly count against the clerk; a kept promise, a fair filing, pay carried home, kit seen to and sitting with someone in the infirmary count for. A false story counts as it is believed, until it is disbelieved or set right. Learning of something the clerk did to someone else also moves trust and loyalty, once, and is taken back if the story is. The clerk hears the view in greetings and asides, warm, wary or cold; someone cold will not say what the talk is, and the trusting or undisciplined may tell the clerk what is said about the clerk |
| 33. Lies, dodges and holding back (pull request 4 of `docs/design/gossip-lies-standing-build-brief.md`) | **Done.** Asked about something they would protect (a guarded or secret fact of their past, a romance, a condition they are hiding), someone tells it, holds back, changes the subject or lies, weighing how private it is and what they stand to lose against their trust in the clerk, their loyalty and how they were asked. The honest never lie. A lie is kept and told the same way again. Where someone else told the clerk otherwise, or the file says otherwise, the clerk can put it to them: they own up, or hold to it, and someone who holds to a lie the file contradicts is caught out, so a rumour from them can always be corrected. From the clerk's first promotion, a lie from someone the clerk can read shows as an aside, and from the fourth in italics. Nothing promotes the clerk until the career is built |
| 34. The clerk's career (pull request 5 of `docs/design/gossip-lies-standing-build-brief.md`) | **Done.** The clerk holds one of six ranks, from Junior clerk to Director, each with the exams the clerk may sign, a weekly quota and a commission. At each month's end a review marks the quota, deaths, profit and the clerk's reputation good, fair or poor, in words on the month's summary. Two good reviews since the last change of rank earn a promotion. A poor review is a warning, a good one strikes one off, and a third warning standing is dismissal, which ends the campaign. Being caught out with a rumour costs one part a step at the next review. Promotions and warnings are news in the hall, and from the first promotion the clerk can read some lies |
| 35. The UX rework: the hall view, paper with pages, and the talk view (`docs/design/ux-rework-build-brief.md`) | **Done.** The game is laid out at 1920 by 1080. The base view is the hall, with the quest board on its left wall and only the candles and the stamp rack on the lip of the desk; looking down shows the desk top, and again under the desk, where the files, the money and the drawer of books are. Every paper is a page of fixed size that turns at its corner: nothing scrolls, and forms are filled by ringing, ticking, writing and stamping. Talking to anyone turns the screen to face them: they stand on the left with their words in bubbles above them, and the question sheet, the tone dial and the dealing's paper lie on the desk at the right, or on a clipboard in a room. Hover text only names a thing. Talk portraits are loaded from `art/portraits/` when drawn, and stand-ins are built from the sprites until then. |
| 36. Memory and speed (pull request 0 of `docs/design/town-build-brief.md`) | **Done.** The year at scale ends at 146 MB, where it ended at 189, against a limit of 150 MB (since doubled to 300): loading the scripts no longer keeps every parse of `sim/` (32 MB), and interviews and debriefs that are over are let go of each day (11 MB). A night at worst takes 213 ms, against 250, and `view()` 11.5 ms on average, against 16. Nothing in the game changes |
| 37. Room for the town (pull request 1 of `docs/design/town-build-brief.md`) | **Done.** Nothing in the game changes. The desk's morning visits move out of `Simulation` to `sim/desk_visits.gd`, leaving room for the town's thin functions. Gossip, its words and the memories an event leaves now reach anyone who is not staff, not only adventurers, so the town's people can hear, tell and remember. `People` says whether a caller means the guild or everyone, and the day's count of tells is kept on the simulation from the morning, so the town's evening can share the day's limit |
| 38. Townspeople and places (pull request 2 of `docs/design/town-build-brief.md`) | **Done.** Thornwick has twelve places and fifty people: the 28 written in `data/townsfolk/` (the families of the cast, the thirteen town clients, five tradespeople and the landlady), and more the town maker makes around them on a campaign's own seed, so that every adventurer has someone in town and the people the quests mention are there. Everyone is tied to someone the game knows, and a tie gives both sides a starting feeling by its kind. The town is saved, and an older save gains the town a new campaign on its seed would have. Backstory facts name a townsperson by id, so the clerk's recall of a told fact links it with others that name the same person, as it does for an adventurer. Nothing in the town moves yet, and nothing else on screen changes but four names in the content (old Mossop, Rafe Ferrow, Brother Cuthbert and Elspeth Pike) |
| 39. Onboarding: Wenna's last week (`docs/design/onboarding-build-brief.md`) | **Done.** A new campaign begins with the outgoing clerk's last week: Wenna Coll stands at the desk end of the counter for seven days, teaches the desk one thing at a time, and leaves at the last candle of day 7 with her crib book in your drawer. The week has its own start state (ten silver, two of her parties already out, the starting six as her caseload), 25 curated town jobs that arrive on a schedule, a guard that makes sure no candle of days 2 to 7 lacks stamped work, a staged quarrel, and rails: nobody dies, a fair match on a curated job comes home clean, and nobody leaves the guild. 63 lessons are records in `data/onboarding/lessons/`, each offered when its trigger holds and done when the clerk does the thing (early or late); the longer ones are written as steps, one click or one paper at a time. The week starts itself with a letter of appointment and a talk with her, every morning opens with her, a note in her hand on screen says what to do now and how with the controls written out, and the next thing to click is ringed in chalk, with an arrow and its key when the thing is in another view. Sit still and she says how; nothing is dropped in the full mode; nothing is ever locked. A player who knows nothing but the screen (`tools/mark_follower.gd`) plays the whole week by clicking only what is marked, and every essential lesson ends done. She asks first whether you have worked a desk: every lesson, the essentials only, or none. Two new requests end in a stamp: a day in the yard, and feeling unwell. With the tutorial off (the `game/tutorial` setting, or a campaign begun before it) the game is exactly as it was: the golden master is unchanged. |
| 40. The decisions of 3 December (pull request 0 of `docs/design/character-sheet-build-plan.md`) | **Done.** `docs/design/decisions-2026-12-03.md` section 3, applied. The visiting examiner stays seven days; her seats go by seniority with a completed quest worth 4, a year adventuring before joining 2 and a week in the guild 1; rent and food are 5 copper a week each; the oral exam table costs 50, the Long March route 30, the scrying mirror 150 and two more beds 80. The Warden is Mirabel Lune and the coworker at the other desk Fenn Odo, in ids, files and words; save format 10 renames them in an older save. Why Maren left Saltmarch is written: a secret on her sheet that she tells only with high trust, and Thava's question on her second visit, with what she does with the answer waiting for inquiries. Jory is the Silver Ledger's informer whenever it is drawn, and Hugh's Grey Book counts toward the clerk's promotions once the review reads it. Every draft mark in the content is cleared, since David approved it all; the only drafts are Maren's new secret and Thava's new Saltmarch beats, written for this. |
| 41. Clients (pull request 3 of `docs/design/town-build-brief.md`) | **Done**, with the country clients, the greetings and the numbers in draft. Every quest but the seven whose client is passing through names its client by id: one of the thirteen town clients, or one of 28 new clients in the country, who live outside Thornwick and need no tie. Each reads at the desk exactly as before. With `clients.enabled`, the client learns how their job went the day the clerk does: they have a part in its coming home, or in its party being marked dead, and remember it. What they remember of the guild's work for them makes their view of the guild (`Repute`, begun here), never shown as a number. When their next job comes to the desk, the view moves their patience and the most they will pay, either way, after the desk has drawn them as ever, and they greet the clerk warmly, in a friendly way, coolly or warily. A client with no history is exactly as before. Seven of the tutorial week's curated jobs name their client by id too, since their words match the client's record, so those clients remember their tutorial jobs; the week's counter draws them as it always did. The other curated clients keep their blocks |
| 42. Downtime (pull request 4 of `docs/design/town-build-brief.md`) | **Done**, with the activities, their numbers, the tastes, the outcomes and their lines in draft. With `town.downtime`, someone in town may go out for the day on a roll of their own, so everyone who stays in has the room they would have had; the roster says "out in town", and the clerk cannot talk to them until an order or a visit to the desk brings them back. Every evening, everyone here stays in and rests or goes out to one of fourteen activities at a place in Thornwick that offers it, drawn by their temperament, class, purse, spirits, kin and sweetheart in town, a recent loss, friends going the same way and their own tastes. Each has small effects as state (coin, morale, tiredness, a third of a day's training or rest, kit tended, a little liking for the company), and now and then an outcome the person remembers and may open with in the hall: a brawl, a turn at dice, a visit home, a good catch, a new taste, a hand lent. Debts from dice are paid at the week's end. With it off, every trace is as it was |
| 43. Gossip in town (pull request 5 of `docs/design/town-build-brief.md`) | **Done**, with the words a tie is called by and the new rumour lines in draft; at scale the worst nights were the ends of weeks, over their limit as on the base, and the town is now quiet at a week's end: played side by side, the worst night came to 223 ms, under its limit of 250 (the benchmark after it ran on a slow spell of the machine: `docs/design/architecture.md`, section 6). Small news is passed on only while fresh, and a stranger's news counts half in a view (see "The town: gossip in town"). With `town.gossip`, townspeople are somewhere all day: at work by day, where they fall into talk in twos and threes, and at home or out at a place open of an evening, where everyone there, adventurers and townspeople, talks in groups as the hall seats tables. News crosses the guild's door both ways, so a job's outcome reaches people who were not its client, and a rumour told to the clerk names a townsperson source by the tie where there is one ("My uncle says..."). Something heard in town is one tell from a townsperson there. With `gossip.staff`, staff remember as anyone does and talk with whoever spends the day in their rooms: the Infirmarian with those in beds, the Yardmaster in the yard, the Warden in the Magic Room, the Examiner in the Testing Room. The two a day each hold across the hall, the posts and the town. With both off, and `gossip.small_news` and `reputation.heard_by_closeness` off as in the tests' fixture, every trace is as it was |
| 44. Advice (pull request 6 of `docs/design/town-build-brief.md`) | **Done**, with the clerk's words, their answers and what they say of how it turned out in draft. With `advice.enabled` (and `town.downtime`), a chat offers "Free time": ten choices, the same for everyone, to advise more resting, training, studying, visiting family, praying, mending gear, side work or hunting and fishing, or less drinking or gambling. For a week their own choice of an evening leans that way by how far they trust the clerk: not at all at trust 40 or below and twice as much at 100, more for the disciplined when it is something hard and for the undisciplined when it is something easy, and half as much against their own tastes or when pressed. The first time they do it in that week, or do it anyway, and something comes of it, good or bad, it is remembered (`took_advice`), moves their trust, and comes up when they next talk ("You did warn me about the gambling"). With it off, every trace is as it was |
| 45. The desk (pull request 7 of `docs/design/town-build-brief.md`) | **Done**, with what the family and the clerk say, and the rumours of the visit and the complaint, in draft. With `town.kin_visits`, when the clerk learns of a death (at the debrief, on marking a party dead, when someone sent after a party dies, or a death in town), a townsperson tied to the dead as kin or a spouse, or failing that a friend, comes to the desk the next morning and stands at the counter. The clerk tells it plainly, softens it ("It was quick. Nobody could have done more."), or tells it plainly and pays 20 copper for the burying, offered only while the desk can afford it; left unanswered all day, they go home. Each writes `kin_visit` and moves their view of the guild; told, they learn of the death from the clerk, in the clerk's version. Softening a death someone was blamed for is a lie: when someone who was there tells them how it was, or they already knew, the clerk is caught out. An overdue party's complaint names who made it, a member's kin or the client, and travels in talk (`complained_overdue`). With it off, every trace is as it was |
| 46. The guild's standing (pull request 8 of `docs/design/town-build-brief.md`) | **Done**, with the summary's words and the rent's rumour lines in draft. With `repute.enabled`, every townsperson's view of the guild is moved by more of what they remember: being caught out by the clerk, a debt an adventurer left unpaid, a brawl an adventurer started, a hand lent, the clerk behind with the rent (`rent_owed`, each week in arrears, the landlady's), a member retiring into town life and the clerk's warning at the review. The town's figure is the average of the views of those living in town, its clients and tradespeople counting double; country clients are left out. At each month's refill a job goes back into the pool only by chance once its client's view is below -10, down to 25 in 100 at -50, so a client who has had enough takes the work elsewhere; while the figure at the last month's end is below -25, one slip fewer comes in a day; at each month's end each tradesperson's standing settles 5 points toward 35 plus the figure; and the month's summary says in words how the town regards the guild, in five bands, never the number. With it off, every trace is as it was |
| 47. Quest resolution stage Q1: the balance tool (`docs/design/quest-resolution-build-brief.md`) | **Done.** Nothing in the game changes. Deciding how a dispatch turns out moves out of `Simulation` to `sim/resolver.gd`: `Resolver.resolve` takes everything it needs in one context and gives back the outcome, so it runs without a `Simulation`, and the fit preview goes the same way. 446 dispatches recorded on the code before the move (every tier, talents, soak, a trip penalty, pressing on, deaths, and the tutorial week's rails) come out the same, and both golden masters are unchanged. `tools/balance.gd` plays the starting six and the twelve cast against all 73 quests, a fair, a weak, a strong and a thin party for each, many times over, and reports how often each kind completes, comes home hurt or dies, by kind and by fit band, with lent kit and chemistry to compare and the brief's targets checked against today. `docs/balance/baseline.md` is today's rules. The brief's decisions B47 to B49 are recorded. |
| 48. Quest resolution stage Q2: three layers and roads (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the roads, the road each quest takes and the soak of the cast's armour in draft. With `resolution.layers`, a quest with a distance resolves at dispatch in three layers, the road out, the work and the road home, each with its own fit, roll, tier and harm, and what each layer did carried into the next. Eight roads (`data/roads/`) each have a danger rank of their own, which costs a party short of it and is never shown; the slip and the dispatch form name the road and nothing more. A party turned back on the road never reaches the work: it comes home named by its road tier ("Turned back"), tells nothing of the job and brings nothing back, and the quest goes back on the board. A bad way home never undoes a job done, but loses the loot, and undoes a retrieval. Harm stacks from layer to layer, earlier harm costs a later layer's fit, and someone badly hurt is carried: no help, no say, but still counted. Fit has no ceiling, and a roll of 100 drops a tier in every table. Whatever a member carries from the armoury counts wherever its tag comes up, with no cap, a consumable where it first helps; armour and shields soak for their wearer once a trip. A party that did the job and was never seen again is reported done by the client three days after it was due, and the guild is paid. The tracking book says whether a party is on the road out, at the work or on the way home, from the expected dates. The balance tool's `layers` rule set, with `road.base` 105 and a Swift road out from a margin of 30 adding 10 at the work, meets every target in the brief's 6.4 (`docs/balance/q2-layers.md`). With it off, every trace is as it was |
| 49. Quest resolution stage Q3: pooling, field skills and attributes (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the starting six's attributes, field skills and kit in draft. With `resolution.pooling` (and the layers), a party's field skills and attributes are pooled, the best member's rating plus half of everyone else's, held at plus or minus 3, from the members still on their feet, each member's rating lowered by their conditions. Ten field skills (`data/field_skills.json`) add to the strength of a tag the party covers, soften the cost of one it does not (never Arcane or Flying), and each has its own effect: Survival on the road, Athletics the pace each way (someone at -2 brings the party home later), Persuasion easing dislike and low spirits, Deception one more piece of loot and better wear on a Triumph, and Lore morale for each road done. Attributes count in every layer, Constitution and Wisdom on the road and each tag's own at the work (a caster's own for Arcane), held at 4 a term and 8 a layer, and a low Constitution is likelier to be the one hurt. The old expert relief and Intelligence and Dexterity bonus retire with pooling on. Field skills may be rated from -3, but the twelve cast are as written. The balance tool's `pooling` rule set, with `pool.base_shift` -7, meets every target in the brief's 6.4, and its field skill checks show a Survival expert and a helper turned back less, a party with someone at Athletics -2 home later on long roads (the others carry them), and a Locks and devices expert saving thin parties on an uncovered Traps tag (`docs/balance/q3-pooling.md`). With it off the rules are as they were, though the starting six's new scores and kit count either way |
| 50. Quest resolution stage Q4: hidden hazards and pushing on (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the `pushed_on` event's lines in draft, and `heroic` for the cast and `at_risk` for the quests proposed for David, not set. With `resolution.hazards` (and pooling), at the start of each layer the party may see each hidden hazard waiting in it coming: covering its tag helps, and Perception, Lore, Animal handling and Locks and devices notice what their records in `data/field_skills.json` say they do, a pool below 0 taking points off. Each hazard then costs the layer a term by whether it was seen and whether the party covers it, by skill or, when nobody has the skill, by an item someone carries that helps it. One seen and not covered, the party's temperament decides: it pushes on at a smaller cost, or turns back, and the layer ends safely: Turned back on the road out, a safe Retreat at the work with the quest back on the board, the long way round on the road home. On a job with lives at stake (`at_risk`), a heroic member goes on whatever the rest decide, the others follow or hold back each by their own lean, and those who held back come home safe; a heroic member also always presses on from a Retreat there. Who went on and who held back is a new event, `pushed_on`, remembered and told, and the debrief has a line for it. The old relief for hidden hazards retires. The balance tool's `hazards` rule set, with Discipline taking a tenth off the lean and 3 given back to every layer's fit, meets every target in the brief's 6.4, and its three hazard checks show Nessa (Perception 2, Lore 3) bringing a party home hurt far less often from an Undead hazard, a cautious party that sees one it cannot cover turning back safe most of the time, and the same party lent a silvered blade going on and finishing (`docs/balance/q4-hazards.md`). With it off, every trace is as it was |
| 51. Quest resolution stage Q5: trouble on the way home (`docs/design/quest-resolution-build-brief.md`) | **Done**, with what can follow a party home and the lines it tells of it in draft (`data/return_trouble.json`). With `resolution.return` (and hidden hazards), something may follow a party home from the work. The chance comes from the length of the road, how far the road's danger is above the job's true rank, how the work went (a party that triumphed slips away, one that retreated is chased), whether the party carries what it went to fetch or loot worth 60 copper or more, and the pooled Stealth of those with a say. What follows is drawn from the job's own tags (beasts after the blood, the losing side of a negotiation sending men or someone to argue), the road's own encounters when the road outranks the job, and bandits when the party carries something worth taking. It becomes one more hidden hazard of the road home: seen coming or not, covered or not, pushed past or turned back from, like any other. The lead tells of it at the debrief. The balance tool's `return` rule set still meets every target in the brief's 6.4; with carrying worth 20 and each pooled point of Stealth 5 (the brief had 10 and 10), a party coming home with loot from a C job meets trouble more often than one coming home from an F job, and its Stealth check shows a stealthy party followed home far less (`docs/balance/q5-return.md`). With it off, every trace is as it was |
| 52. Quest resolution stage Q6: medicine and the kit (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the healing items' words, where they are sold and the two monster remedies in draft. With `resolution.medicine` (and pooling), a party treats its own at the end of each layer, after harm and talents. First field treatment by its pooled Medicine: at 1 it dresses one hurt member (they heal in half the time at home), at 2 it eases one badly hurt member to hurt or heals one hurt member, and at 3 it does that for two, and once a quest a member who would die has a 25% chance to come home badly hurt instead. Then it uses one healing item (`kit.uses_per_layer`), chosen by its best at Medicine, or the most hurt if nobody has any, on the worst hurt first. The armoury lends healing items as it lends gear, one thing to a member: field dressings, splints and salve, the healing draught, a temple blessing (which saves the first life by itself), restorative tea and an antidote, each stronger with Medicine 1 or more in the party; what was used is gone from the armoury at arrival, and the rest comes back. A party pooling Survival 2 finds herbs on a wilderness road, to use or bring home, where they spoil after a week. The antidote works at arrival on a sickness the trip brought home. Healing no longer soaks: the surgeon's kit adds 1 to the party's Medicine instead, and field treatment replaces the medic's day off at home. Monster remedies (`data/remedies/`): once the guild holds a troll's blood or a wyvern's gall, the apothecary or the hedge mage offers to make a troll-blood salve (it grows back lost fingers, and leaves a mark) or a wyvern-gall tonic (it heals a badly hurt member, and may leave them shaken); a party reaches for one only when nothing ordinary would help. The debrief says what was used, on whom and where ("We used the last draught on Tamsin at the job"), and the dispatch record keeps it. The balance tool's `medicine` rule set still meets every target in the brief's 6.4 with the brief's values, and a fair party with a Medicine 2 member and two draughts brings home 0.01 members badly hurt from a bad job against 0.18 without (`docs/balance/q6-medicine.md`). With it off, every trace is as it was |
| 53. Quest resolution stage Q7: what the desk knows of the roads (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the words in draft (`data/road_notes.json`). With `resolution.layers`, the desk keeps a note on each road it has heard of: the last words said of it, the day, and who said them. A debrief writes it from how the last stretch of road the party walked went (by its tier, or by what followed them home: "wolves in daylight"); a client asked "How was the road, coming in?" says what they heard of it on the way, at the cost of a question's patience; and a visiting tradesperson tells of a road they came by after their greeting. The tracking book gains a Roads page, each road heard of with its words in the clerk's hand and the day, and the dispatch form shows the road's last note under its name ("The Fenn road: wolves in daylight, heard day 12"). A road nobody has spoken of shows nothing, and no view holds a road's danger. Threats can raise a road's danger (`Simulation.road_raises`, `RoadNotes.raise`, and a road's own `raised_by`), from a day on; a raised road is met as it is, its last note stays until someone tells otherwise, a client or tradesperson who came by it says it is worse than it was, and a threat's own entries in `data/return_trouble.json` can follow a party home on the roads it raises. No threat raises one yet. With it off, every trace is as it was |
| 54. Quest resolution stage Q8: misfiled growth (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the yard log's words in draft. With `resolution.misfiled`, someone filed in a class that does not suit them no longer costs a party fit; they grow at half instead. They rise only half the ranks from where they started to their potential, rounded down (Bram, an E with potential C, stops at D while he is filed a Barbarian); their growth speed is a step slower (fast to steady, steady to slow, slow to half of slow); and their attributes grow at half their chance, at a rank-up and in the yard. Experience earned past where they stop waits for them. Refiling them in the class that suits them, or retraining them into the class on file, gives all of it back at once. Jory's and Mirabel's yard logs say they have stopped coming on, beside the test readings and the Font, which already told. The F3 overlay shows where each person stops. The balance tool's `misfiled` rule set adds it to Q6's and still meets every target in the brief's 6.4: with three of the cast misfiled and no longer costing fit, a fair party completes 81.5% against medicine's 81.0% (`docs/balance/q8-misfiled.md`). With it off, every trace is as it was |
| 55. Quest resolution stage Q9: three-part debriefs (`docs/design/quest-resolution-build-brief.md`) | **Done**, with the words in draft (`data/reports/debrief_layers.json`). With `resolution.layers`, a debrief tells the trip in parts after the gist, one for each layer the party reached, each under its heading: "The way there", "The work" and "The way home". The lead tells each in words: the road by how it went; each hazard met, as noticing (and by whom) or as a surprise with its line; what the party chose before one it could not deal with, and whoever went on or held back says so in their own voice; the skill that made the difference, only when without it the layer would have gone otherwise, by whoever did most (and whose Athletics slowed the party); herbs found; who patched up whom; the kit that earned its keep, armour that took a blow and, at the end, what was never needed; and what followed them home, with how the fight went. The lead speaks of themselves as "I". A lead who would lie about the job leaves its hidden hazards out; one who tells them has told the clerk. The hub asks two new questions, once each: "How was the road?", which the lead answers stretch by stretch (or, lying about a job that failed, blames the road), and "Did anyone see it coming?", which whoever saw it answers, coloured by their honesty when it was the job's. No part names a fit, a roll, a rank or a road tier. That completes quest resolution: the balance tool's `all` rule set, every switch on, meets every target in the brief's 6.4 (`docs/balance/q9-all.md`). With the layers off, every trace is as it was |
| 56. Plot stage P1: the villain and the plots, read and checked (`docs/design/plot-build-brief.md`) | **Done.** Nothing in the game changes: `data/` has no villain and no plots yet. The villain (`data/villains/`) and each plot (a folder in `data/plots/`: `plot.json`, `facts.json`, `beats/`, `ripples/`, `finale.json`) are read in the Campaign Workbench's exported shape, format 1, and checked when the game starts: every field, every id a record names, how the plot holds together (one fallback route per track, last and able to fill; stages rising; key facts with two ways to be found; all eight bands with their text; the chain of plots), and the villain's and agents' names against everyone in the game. `GameData.warnings()` lists what waits for later stages and the drafts. The quest field `threat` is retired. The templates are in `docs/content/` (`villain.md`, `plot.md`, `beat.md`, `ripple.md`, `finale.md`) with the how-to, `writing-a-plot.md`; the sample plot the tests use, in draft, is in `tests/fixtures/plot_content/`. |
| 57. Plot stage P2: the plot runs unseen (`docs/design/plot-build-brief.md`) | **Done.** Nothing in play changes yet: `data/` has no plots, and nothing of a plot reaches the desk until stage P3. With `plots.enabled` (on) and plots in the data, the villain's first plot starts on day 1, or the next morning in a game saved before there were plots, and runs underneath the job. Each morning, before the desk opens, the windows of beats nobody answered close and their slips resolve as ignored (their flags set, their track changes and awareness applied); each track takes the first route no flag blocks, or its fallback once the plot's deadline has passed; progress and the stage follow the tracks, and the stage never goes back; beat days are drawn once from their ranges, slid past the first week, and beats appear on their days when their flags, route and variant group allow. Each week's end, the routes in use grow their tracks. When every track is full the finale is set for that night, and a stand-in plays it as if the clerk sent nobody: every part no flag removed takes its place, which falls (`Simulation.fallen_places`, written only by `Places.fall`), and the result follows the places lost. The next plot starts after its gap and its modifiers, worse by theirs. Everything is in one hidden holder (`PlotWorld`), saved only once a plot has started (save format 16), written up in eight events about no one, and shown only on F3's new plot page (F3 turns from hidden to today's page to the plot page). Played with nobody at the desk, the sample `barrow_rising` is lost with both its places on day 57, and `cold_harvest` starts 20% worse on day 68 |
| 58. Plot stage P3, part 1: the shape of draft 2 (`docs/design/plot-p3-build-brief.md`) | **Done.** Nothing in play changes: `data/` has no plots. The plot files take draft 2's fields, and the checks know them: any written line may be words or words with `variants` chosen by flags (`PlotLines`); a slip names a member of staff as its client if it likes, its patience in words, its `region_place` on the region map, whether it can `fell_through` (and the ending that says so), an `unnoticed` line on every observation, `went_badly` endings by temperament, the line heard when nobody takes it (`ignored`), and a `cause` that stays open after a hollow result; its `reward` is retired, since a plot quest pays the going rate. A band may carry `hall_talk` and set `agent_status`, and there is a ninth band, `fell_through`, written only when wanted. A plot names its `pool` days, the quests it `withdraws`, and `hall_days`. Checks S19 to S32 and R12 say what is wrong with each; the waiting warning now counts interview questions (P4) instead of slips, and new warnings name a slip with nothing to answer when asked and a clock track that something changes. The sample plot and the templates are brought to draft 2 |
| 59. Plot stage P3, part 2: slips at the desk (`docs/design/plot-p3-build-brief.md`) | **Done.** Nothing in play changes: `data/` has no plots. With plots, a posted beat's slips walk in as clients on the morning it appears, before the ordinary intake and beside the day's count; an observed beat's, the morning after the clerk learns one of its facts (the clerk learns plot facts from part 3). A plot quest is made from its slip (`Quest.from_slip`), its plot, beat and slip in its `def_id` and nothing new saved on it; the client is whoever the slip names (a member of staff says their post), with the slip's patience in words, and the job pays the going rate for the claimed rank (`quests.going_rate`). While a plot runs, ordinary slips come only on its `pool` days and the quests it `withdraws` stay out of the pool until it ends. A slip nobody sent resolves as ignored when its window closes, whatever became of it at the desk, and the clerk hears its `ignored` line as a morning notice or as passing talk (heard in the hall from part 3). A job can fall through at dispatch, on its flags or its chance: the party walks there and back for nothing, the debrief opens with the slip's `fell_through` ending, the slip closes as lapsed, the client is not told, and the `fell_through` band applies if written. Two new events, `plot_quest_posted` and `plot_fell_through` |
| 60. Plot stage P3, part 3: the result, the debrief and the case notes (`docs/design/plot-p3-build-brief.md`) | **Done.** Nothing in play changes: `data/` has no plots. With plots, a party sent on a plot quest is briefed with the plot facts the clerk knows, and its trip settles one of the slip's bands, from the main tier and the slip's disruption condition (`PlotResults`): the band's flags, track changes, awareness, agents' status and hall talk are applied once, whether word comes by the debrief, from the client, or by the party being marked dead (as a loud failure). Repelled and turned back put the slip back on the board, to be settled again; any other band closes it. The debrief opens in the slip's own parts in place of the gist: a death first, the ending (the bad one picked by the party's temperament), the harm in one of the slip's phrases, what is wrong and what should happen next. What the party noticed is said by whoever noticed it best, in their own words, or in vaguer words and with nothing learned when nobody could; the asked ones join "Tell me about the job" as the clerk's questions, and a member who would not tell true keeps theirs until asked. Each fact told goes into the clerk's case notes (`CaseNotes`), a new page of the tracking book after Roads, grouped by place, with how sure, who from and how long ago, and struck through once stale; a second source raises how sure. A band's evidence comes home to the desk, and appraising it confirms its fact. Strangers' lines (a band's hall talk, a plot's hall days, a slip nobody took) are heard at the counter end of the hall. A known warning fact sets the finale's night that many days later and brings a notice the morning it is set. An adventurer tied to a plot job's client asks for it, and takes a bad result to heart. One new event, `plot_fact_learned` |
| 61. Plot stage P3: causes and the first custom quest (`docs/design/plot-p3-build-brief.md`) | **Done, and with it stage P3.** Nothing in play changes: `data/` has no plots. With plots, a slip that comes back hollow leaves its `cause` open at its place (`Causes`), until the cause's `closes_on` flags are set or a party deals with it. Once the case notes have a line, their page offers a form, a request of the guild's own: ring a place the notes or a plot slip have named and go and look or deal with it, and press the seal. The request lands on the desk as a slip (`custom:<n>`, rebuilt on load from `PlotWorld.custom`) and is sent from there as any slip is; nothing on it says whether a cause waits there. Sending a party costs 20 copper a day out for the whole party from the desk budget (`custom.fee_per_day`); no client pays, and it counts toward the quota when the party comes back having done it. At an open cause, the request is the cause's job: going to look brings its facts home, reported, and says what the party saw in the cause's `done` ending; dealing with it applies the cause's `done` band and closes it when the cause's condition holds and the trip succeeds, else its `failed` band. With no cause there, or one gone before they got there, the party says so. A request nobody was sent on is torn up the next morning. Two new events, `cause_opened` and `cause_closed`. Saves with plot quests and requests now load from the file (`SaveFile.missing` knew neither) |
| 62. The Drive, step 1: the records behind the drafts (`docs/design/the-drive-records.md`) | **Design, for David's approval.** Nothing in the game changes: no files are converted yet. The plot and villain records, the 61 facts, the twelve disruption conditions, the numbers for all 87 jobs, the clients and the 14 new townsfolk, a default for every open question, and what the templates can't hold yet. Step 2 converts the drafts once this is approved. |
| 63. The Drive, step 2, the first part: the converter and month one (`docs/design/the-drive-records.md`, section 9) | **Done, in draft.** The first plot is in the game. `tools/convert_drive.gd` reads the drafts (copied into `docs/plots/the_drive/drafts/`) and `tools/the_drive/sidecar.json`, and writes the villain, Lazar Scarle (`data/villains/`), and The Drive (`data/plots/the_drive/`): the clock that fills on day 164, the eight finale parts and five results, and month one's four major signs with wave one's four jobs, every file `"draft": true`. Running it twice changes nothing (`-- --check`). A key fact found fewer than two ways so far is written as supporting, and a flag nothing converted yet sets is left out where it is read; both print, and both go once the rest is converted. The 14 townsfolk The Drive brings back are in `data/townsfolk/` (70 now), and `town.size` goes from 50 to 70 to hold them. The plot's `pool` keeps the ordinary intake on days 1 to 8 as well as in the three gaps, so the desk has clients before the first wave. The slips reach the desk on their days; their results, case notes and causes wait for P3's last two parts. Both golden masters were recorded again, because the town is bigger and holds the fourteen (the golden campaigns play with plots off). Tests that assumed no plot in `data/` now take The Drive out first, F3 turns to the plot page, and an old save's town keeps the people it made. |
| 64. The Drive, step 2, the rest: months two to six and wave jobs 5 to 55 (`docs/design/the-drive-records.md`) | **Done, in draft.** All 87 of The Drive's jobs are in the game: the 28 major signs of months two to six and the 51 wave jobs after wave one, converted from the drafts (all ten now copied whole into `docs/plots/the_drive/drafts/`) with their numbers, clients, facts, flags, conditions and causes from the records into the sidecar. The flags the plot turns on are all set now: the nine red stones, the old grounds emptied by the proving ground, Sloe taken with his book (caught, his field book as evidence) or fled, Sloe in the cells, the town knowing the date and the order, and the town's own jobs that weaken the finale's parts; nothing is left out of the finale, beats or causes any more. The plot's hall talk for days 161 to 163 is read from month six, the Hennet child's line only once the children were brought down. Three answers in the salt road job can only be given by a party that took Sloe, and an observation can't yet ask for a band, so they are left out and printed; three key facts have one way each so far (Sloe's gate drawings, the five survey crosses, the order of the night) and are written as supporting. **The clock now fills on its day.** A clock track (PB67) grows each morning, not each week, and a plot with a clock has its night on the day the clock fills, with a warning fact only warning (FIN-1): a weekly growth could only fill on a week's end, so the Drive's night could never be day 164. A test plays to day 164 and finds the night set for that night, and the month-one smoke test (`test_drive_played.gd`) has the random player ask a debrief's plot questions. The seven-month campaign (PB66) and the examiner's moved visit (P-3) follow in row 65. |
| 65. The Drive, step 2, last: seven months and the examiner (`docs/design/the-drive-records.md`, PB66 and P-3) | **Done.** The campaign lasts seven months (`calendar.months_in_campaign` 7), so The Drive's night on day 164 comes with two weeks to spare. The visiting examiner's second visit moves from days 162 to 168 to days 120 to 126, when the proving ground job has Thava Sorn arrive: `examiner.visit_end_days` lists the days her visits end (84 and 126), and with the list empty she comes at the end of every `months_between`-th month as before. The golden masters did not move: the tests' own tuning leaves the list empty, so she keeps the every-third-month days there (the year at scale runs twelve months). |
| 66. The Drive: answers only one result can give | **Done, in draft.** An observation may name the bands it waits for (`bands`, `[]` for any party that reached the job): only a party whose trip settled one of them has it to tell, and the checks name a band the slip doesn't have. The salt road job's three answers about what Sloe said, which only a party that took him can give, are in the game now (`observation_bands` in the sidecar, with a band or a group such as `took_him`; it replaces `skip_observations`). With them the order of the night has its second way and is a key fact; Sloe's gate drawings and the five survey crosses still have one way each and stay supporting. The files gain the field, so the workbench's export needs it too. |
| 67. Plot stage P4, part 1: patience by need (`docs/design/plot-p4-build-brief.md`) | **Done**, with the words approved by David. Every ordinary quest names how badly its client needs the help (`patience`: desperate, urgent, ordinary or brisk; INT-8), as plot slips have since P3, and with `interview.named_patience` (on) the client's patience is that word's number from `interview.patience_words` in place of the draw from 5 to 8. A quest with no word is ordinary. The draw is still made, so everything drawn after it is as before; the client's view of the guild still moves it, and a night's wait still takes one. The onboarding week keeps its curated patience. The golden masters did not move: the tests' own tuning leaves the switch off. |
| 68. Plot stage P4, part 2: the client's questions at the desk (`docs/design/plot-p4-build-brief.md`) | **Done.** With a plot, a plot client's own questions are on the question sheet at the intake, under "About the job", with the tone dial in its head (`PlotInterview`); an ordinary client's sheet, view and talk are as before (the intake's hub offers topics only while a client has some). The sheet prints a question's prompt; asked, it is narrated as "You ask what he saw.", worded by the dial, and the client answers with the line written for the mood, or the plain answer. A question is asked once, and opens once the questions or facts it waits on are asked or known, a fact counting however the clerk learned it. It costs its patience, one more pressed and one less asked plainly of a disciplined client, and one costing 2 or more says "(long)"; a client whose patience runs out on a question walks out after answering it. Being pressed moves only patience. An answer that reveals a fact writes it in the case notes as heard from the client at the desk ("Osric Pye, at the desk"), at the question's confidence, and it counts at dispatch like any fact. The random player asks up to three of a plot client's questions in a random tone. Checks S33 to S35, and the waiting warning no longer counts interview questions. Lies are said as any answer until part 3. The golden masters did not move. |
| 69. Plot stage P4, part 3: lies and the truth (`docs/design/plot-p4-build-brief.md`) | **Done, and with it stage P4.** With a plot, a question its writer marked as a lie is answered with the lie, which teaches nothing. The client gives the truth instead when asked pressingly a question that `gives_pressing`, or in any tone once the clerk knows the fact it `gives_fact`, and the truth writes its `truth_fact` in the case notes as heard. Pressing is the dial alone: a question is asked once, so a lie heard warmly or plainly stands. A client's lie shows as a chat's does, read against `interview.liar_charisma` (12): nothing before the clerk's first promotion, the shifty aside ("(Jory Brask answers a little too quickly.)") from rank 1, italics from rank 4. It is not kept in the client's memory or put to them later. A `truth` is a line. Checks S36 and S37, and a warning for a pressing line that a lie which gives way pressed would never say. The Drive is converted again: its four lies give the truth pressed, and no longer copy it into their pressing line. The golden masters did not move. |
| 70. Plot stage P5: ripples (`docs/design/plot-p5-build-brief.md`) | **Done.** With a plot running, each week's end places as many of its active ripples as the stage's `ripple_cap` allows, chosen by weight on the plot stream (`Ripples`). A ripple is active on its track's route in use, within its progress, its flags holding, not used up, not cooling down and not already waiting. The more are active against the cap, the clearer they come: faint, clear or plain. A ripple's track nudge is applied when it is placed. A hall ripple is a stranger's line at the counter end from the next morning, said by whoever it names or by one of the shared `overheard` lines; a morning ripple is a paper in the next morning's notices. A quest ripple waits a week (`plots.ripple_days`) for the next ordinary job to come to the intake that matches its tags, place, road and client, and surfaces on that job: a question on its client's sheet under "About the job" (with the dial), a line the lead volunteers at the debrief, and evidence brought to the stores; one that finds no job lapses unused. Each teaches the ripple's fact at its clarity's confidence (hearsay, likely, reported), the case notes saying "Overheard in the hall" or "In the morning notices" for the two new ways; a ripple heard twice is one source. Check S38 holds each surface to its shape, the waiting warning no longer counts ripples, and a plot whose stages place none is named. One new event, `ripple_placed`. Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 71. Plot stage P6: visits and chases (`docs/design/plot-p6-build-brief.md`) | **Done.** A visit beat brings the villain or an agent to the desk on its drawn day, once its `when` holds (awareness and flags) and before the finale is set (`PlotVisits`). They wait at the counter as "A stranger", drawn as their record's figure; an agent seen for the first time becomes active. "Hear them out" plays the writer's scene in the talk view: visitor, clerk and narration, and the clerk's choices, each teaching its fact (reported, "Seen at the desk") and setting its flags. At the exit the clerk lets them go (the let-go text and flags) or, for a candle (`slot_costs.chase`), sends someone in the hall after them. The chase adds the pursuer's ratings less the levels and a luck roll of −2 to +2 on the plot stream; the first result reached says what happens: its text, harm to the pursuer (hurt, badly hurt, or a death in town), its fact ("Seen by Tamsin Reed, giving chase"), a piece left at the counter as evidence, flags, track changes and the agent's status. A caught agent, by a chase or a band, is brought by the watch the next morning to be questioned once, and gives their `if_caught` facts ("Questioned at the desk"); with no scene written, the facts come at once. A visitor nobody hears leaves at the day's end, as let go. The scenes are one dialog graph, `plot_visits`, made from the content; check S39 holds it to the dialog checks. Two new events, `plot_visit` and `plot_chase`. Stand-ins: no portrait, the chase slip is two steps of choices, and no sergeant. Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 72. Plot stage P7: the finale (`docs/design/plot-p7-build-brief.md`) | **Done.** The finale is composed the morning it is set: each part's rank and tags follow the route that fed its track most, and a track well over its threshold makes its parts harder (`plots.overflow_step_percent`). When the clerk knew a warning fact then, the guild master is at the counter at the first candle of the night's day; either way, ending that day brings him and the night instead of the morning (`PlotFinale`, `FinaleTalk`). The night is a talk at the desk: the watch's list (a part in full when the clerk knows its facts, else its `unknown` line or its wave's text), then wave by wave the clerk sends one party to each part (up to `plots.finale_party_most`, anyone free to go) and puts the helpers, and waits for word. Each part ends won, costly, lost or disaster: its `defence` (lost when not written), a step for each `weakened_by` and `worse_by` flag, the party's tier (fought as a job with no road on the plot stream: triumph two steps better, clean success one, costly none, worse tiers one worse) and a step for each helper. Parties come back to be sent again, unless met with disaster. A part lost takes its place when its wave ends, and its townsfolk may be hurt or killed (`plots.finale_*_percent`); dawn chooses the result, says it and the town's dead, and applies its flags, awareness and agents' statuses. Deaths on the night go in the inquiry record as the guild master's order and the month review leaves them out. A night not played to the end is played out at the day's end with nobody more sent; the P2 stand-in is gone. Optional finale fields (`PlotContent.OPTIONAL`), typed helpers, check S40 and a new event, `finale_part`. Stand-ins: no staff record or portrait for the guild master, the night in the talk view, dawn said at the end of the night, the town's dead not yet gone from town life, and nothing yet lost with a fallen place. Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 73. Plot stage P8: the villain across plots (`docs/design/plot-p8-build-brief.md`) | **Done.** At a plot's end, after the night, the villain learns each lesson not learned yet whose `after_results` names the result (any result when empty) and whose flags hold: its `sets` flags are set, and the plot's history lists it (`VillainArc`). An active agent whose record says `returns: false` is gone at the plot's end, and a visit never brings an agent who is caught, dead or gone. The hunt opens the morning the clerk knows every fact the villain's `hunt.needs`; it then starts the morning after the running plot ends (or the next morning, between plots) at worse share 0, and the plot it displaced waits in it. At the hunt's end its result's `ending` is the villain's: caught or killed, no plot starts again and the game goes on; escaped (the default), the plot written to follow the hunt comes next, else the one that waited. The hunt never reopens. An agent may carry awareness `reactions`: each fires once, the first time awareness reaches its level while the agent is free, and the hall hears its `hall_talk`. Optional fields `ending` (a result) and `reactions` (an agent), checks for both, and three events: `lesson_learned`, `hunt_opened`, `agent_reacted`. Stand-ins: nothing marks the post-game, and an agent reaction's `effects` wait for P10 (a warning says so). Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 74. Plot stage P9: recon (`docs/design/plot-p9-build-brief.md`) | **Done.** The request of the guild's own has a second part: a plot job on the board and a kind of recon (scout, watch, ask around, bring back a sample, follow; `Recon`). The request lands on the desk and is sent as any slip, the desk budget paying `custom.fee_per_day` a day out: an F-rank job with no tags, at the job's distance and on its road, its kind's `days` at the place (at least one). A party that gets there learns each of the slip's checks of that kind their pooled skill reaches (level 0 always), at reported, noticed by the one best at it; and is seen on the slip's `exposure`, less `plots.recon_stealth_percent` (10) a point of pooled Stealth, which sets its `exposed_flags` and adds `plots.recon_spotted_awareness` (1). The debrief says where they went, what they found or that there was nothing more, and that they were seen. It counts toward the quota as go and look does. The waiting warning for recon checks is gone; one new event, `plot_recon`. Stand-in: a recon back the same day takes a day. The party's words are drafts for David. Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 75. Plot stage P10: world effects (`docs/design/plot-p10-build-brief.md`) | **Done.** A stage's, a band's and an agent reaction's `effects` are structured now (`WorldEffects`): a road raised or lowered by ranks through `RoadNotes.raise`; a mix that weights the ordinary jobs coming in by tag or place (each 100 plus the weights it matches, one roll; with none in force the draw is as before); a posting that brings an ordinary job to the desk a set number of days later, unless it is in play; and a line in the morning's notices. A road or a mix lasts while its source does: a stage's until the stage turns, a band's or a reaction's until the plot ends. A stage's hall mood is overheard when it begins. A band's `standing` moves the view of the guild held by the town, a place's people or one townsperson, 1 to 5 either way, as a `plot_standing` event they remember (with `repute.enabled`). Each kind is checked. Prices load and wait for a hook in the market, the one waiting warning left. The F3 inspector lists the effects in force. Stand-ins: prices; a posting names an ordinary quest, not a beat; the hall mood is heard from "Someone in the hall", a draft for David. Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 76. Plot stage P11: the clerk's map and field notes (`docs/design/plot-p11-build-brief.md`) | **Done, and with it the plot system.** Where a fact lands counts now (FCT-4). The tracking book's Case notes page is the Field notes page, with the facts that land in the notes. A fact that lands on the map is a marker on the clerk's map (`ClerkMap`, `view()["clerk_map"]`): at its region place's cell of `data/region/map.json`, or at a town place on the guild's cell, with how sure the clerk is, who it came from and how long ago, struck through when stale, and how far from the place it may be (3 cells for hearsay down to 0 confirmed). It is worked out from what the clerk knows each time, with no new saved state. A map fact may be placed by its region place alone. Stand-in: until the regional map's stage M4 draws the map, the tracking book writes its markers out on a page of their own, "The clerk's map", place by place, with what the old survey says of each. Its tests were first run on 11 December 2026, with every other test and the slow year at scale, and pass. |
| 77. The regional map, stage M1: the true map (`docs/design/regional-map-build-brief.md`) | **Done.** `data/region/map.json` is loaded and checked (`Region`): each cell's terrain, what the old survey shows of it, its area and danger, the quickest way through it and any river crossing, with the writers' notes dropped as it is read. Crossing a cell takes its terrain's days, or its way's when quicker, a road a fifth faster than open ground, a lake never crossed, a river waded slowly away from a bridge or ford (`Routes`, tuning `region`). The campaign starts in spring; the seasons change the ground as the requirements' section 15.1 proposes (fords run deep in spring, winter closes the high pass), for the stages that walk trips. Every quest is placed: 37 on the map (`region_place`), 11 at a town place. With `region.enabled` (on), a placed quest's distance is the shortest way from the guild in summer, so country jobs are 1 to 10 days out where their slips said 1 to 3, and a job in town has no travel; plot slips, requests of the guild's own and recon at a region place go by the map too. Until stage M3 a trip's danger and tags still come from its road record. The golden masters are recorded again with the map on; the third everyday campaign plays with player seed 8 in place of 21, since with the longer trips no campaign ran a party exam or heard a lie, and the guards that every room and every kind of belief is covered failed. |
| 78. The regional map, stage M2: routes and dispatch (`docs/design/regional-map-build-brief.md`) | **Done.** The dispatch form has a page, "The way there and home", with the clerk's map drawn on paper (`MapView`): what the survey shows, framed on the country around the job, the route there in ink and the route home dashed, the days of each, and the desk's guess at each route's danger in words, from the terrain the survey shows and the road notes the desk has. The desk plans on what the clerk's map shows, never the true map: a blank cell costs a day and a half of open ground, with no ways on it. Clicking the map lays waypoints, Shift for the way home (`plan_route`). A party plans its own route on the same map, quicker off the ways for Survival and the wilderness tag, slower for a cautious party; when its own would save half a day or more, or a cautious party's would keep to the ways more, the member with the most Survival argues for it at the counter, and the clerk can take their way. At dispatch a party that prefers its own route keeps to the clerk's on one draw of its own, more often for trust, Discipline and a small saving, less for Ambition and a large one (`RoutePlans`, tuning `route`). The party keeps the route planned and the route taken; until stage M3 walks it, the route taken changes nothing about the trip. The golden masters are recorded again with `route.enabled` on; the random player takes a party's way half the times one argues. The two arguing lines (`route_shorter`, `route_safer` in the default voice) are a draft for David. |
| 79. The regional map, stage M3: navigation (`docs/design/regional-map-build-brief.md`) | **Done**, with the debrief's two new kinds of line in draft. With `nav.enabled` (on), a party sent to a job on the map walks its trip at dispatch, cell by cell, on a generator of its own (`Navigation`): the Guide offers the next cell of the route it took, and it takes it at a follow chance from the ground, its Survival, wilderness, Perception and Wisdom, and what the clerk's map shows of the cell, halved while it is lost; missing it, it drifts ahead or aside, toward where it believes the job is. It can be lost without knowing it, until a known way or landmark sets it right or it notices at a day's end; doubt adds up as it strays, notices it was lost and runs over the days planned, and past a limit raised by Courage, Ambition and Discipline it turns for home (a heroic member goes on where lives hang). Where it believes the job is, it finds it within two cells, or may see it is the wrong place, more often for Perception, Survival, Lore and what the clerk wrote of the job; not seeing it, it finds nothing there and comes home and says so, honestly. The road is then the cells it crossed (`Roads.from_trip`): the danger out and home is the worst cell crossed each way, in its season, the tags the terrain's where four cells of it were crossed off the ways, the encounters from the cells crossed home; the days on the road are the days walked, Athletics in every step, and so is the road's base. A walk that never reached the work counts as a retreat and is named "Turned back" or "Found nothing there", and the way there in the debrief says which. The trip is kept on the party and never shown. About one trip in eighteen turns back and one in ninety finds nothing in the golden campaigns. Not yet: the tracking book's place for a party on its route and a search along the clerk's route (the brief's 8.7) wait for stage M4's map. The golden masters are recorded again with `nav.enabled` on; the third everyday campaign plays with player seed 3 in place of 8, since with the walks no campaign ran a party exam or heard a lie. |
| 80. The regional map, stage M4: the clerk's map (`docs/design/regional-map-build-brief.md`) | **Done**, with the map on the desk top as a stand-in for the wall and the searchers' new line in draft. With `map.enabled` (on), what a debriefed party walked fills in the clerk's map (`MapNotes`, kept with the save): every cell it crossed is charted and every cell beside one at least sketchy, so its terrain, ways and places show on the dispatch form's map and the routes are planned on them; the last twenty trips are drawn on it in pencil, with the route the clerk planned faint beside each. Nothing it shows was not crossed or stood beside. The tracking book says where a party away should be on the clerk's route that day, by the nearest place the map names ("on the road out, near Westcombe"). A news run or rescue looks along the clerk's route: where the party's trip went worst more than three cells off it, it finds no trace, and the tracking book says so; the searchers' line for it is a draft for David. The map lies small on the desk top, below the slip tray, drawn as it now stands; clicked, it opens out big on a sheet of its own, the whole map, with a box to tick for each layer in a column beside it: the ground, the ways, the lie of the land (a wash darker for harder ground), the pencil lines, the jobs posted, the parties away where they should be, and the plot's facts the clerk has heard of, the desk's guess at the danger from the terrain, and the clerk's own notes: a click on the map picks a cell, and the line under it takes a note there in the clerk's hand, with the day (`note_on_map`, free). The map lies on the desk top rather than hanging on the wall behind the desk, which the base view never shows; David can overrule. Markers by source and age wait for stage M5. The golden masters are recorded again with `map.enabled` on; the random player writes a note on the map for one job in five, chosen by the job's id so its other draws go as before. |
| 81. The regional map, stage M5: markers on the clerk's map (`docs/design/regional-map-build-brief.md`) | **Done**, with staff and coworkers as sources waiting for someone to hear them from. With the clerk's map growing, everything the desk hears of a road is a marker on the map as well as in the old ledger (`MapNotes.hear_road`): what a party back from it says, at the cell where its trip went worst; what the searchers sent after a party say of it, at the same cell; what a client or a tradesperson says, at the middle of the road until someone sees it. The same words of the same road add a report; each report carries where it came from (the party, the searchers, the client's job, the tradesperson), and the same source twice counts once (SRC-1). A marker is hearsay from one, likely from two who only heard, reported from one official source (a party back from the road, the searchers, staff or a coworker: MRK-3), and confirmed from two (MRK-1): faint pencil, heavy pencil, ink, ink boxed as stamped, ringed as far as it may be off. A client's job posted at the desk is a confirmed marker at its place, with the fee they shook on (MRK-2), struck once the job is done. Wolves, the dead, armed men, something in the sky and bandits after the loot move: seen again elsewhere, their marker goes where they were seen last, with the day, and the places they were seen before stay in faint pencil (MRK-7). The danger guess is raised by what the desk was told for certain: a job's place to at least the rank stamped on it, and a thing that moves, reported, one rank over the terrain's guess. The clerk can raise a marker a level by hand, drawn in the clerk's own blue ink, or strike it through (`mark_on_map`, free; MRK-4, MRK-5). A marker not heard of for four weeks is old and drawn faint (MRK-6), and the map shows the markers heard of within a week, four weeks or any time, one ticked at a time (MRK-8). The last sixty are kept. With the map, the tracking book's Roads page goes (CHG-5), and so does its page of the plot's facts that land on the map: the map draws them, with how sure, from whom and how long ago under the pointer (MAP-10). The golden masters are recorded again. Stand-ins: nobody on the staff walks the roads and coworkers are still to be designed, so nothing official is heard from either yet (stage M6 hears the hall's talk); no source says which way a thing was heading; the plot's markers are marked in the case notes, not by hand on the map. |
| 82. The regional map, stage M6: markers from conversation (`docs/design/regional-map-build-brief.md`) | **Done**, with its lines in draft and townspeople's own sightings waiting for stage M8. With the clerk's map growing, what a party saw on each stretch of its road, the road out and the road home, is something its survivors remember (`road_seen`, written at the debrief), and gossip passes it on like any small news, carrying the party it came from wherever it goes (SRC-2). The debrief tells the clerk only the last stretch, so the rest reaches the desk by talk. The hall chat has "Anything on the roads?" and, on the next page, "Anything on the barrow road?" for each road: asked, someone tells the newest thing they remember of it, seen or heard, that they have not told the clerk, and it goes on the clerk's map as hearsay, where it was seen, ringed as a rough area (MRK-9); overheard in the hall, the same. One party's sighting is one origin however many mouths it passed through (SRC-1), so a second party's makes it likely; heard first as talk, a party's own debrief later counts as the report. A sighting heard of late is placed by the day it was seen: an older one moves nothing. Asked about a road they know nothing of, they say so. A member of staff who saw a thing themselves would report it (MRK-3); none walk the roads yet. The golden masters are recorded again. |
| 83. The regional map, stage M7: on the road (`docs/design/regional-map-build-brief.md`) | **Done**, with its lines in draft and nothing but the plot's open causes on the true map until stage M8. With `notice.enabled` (on, and only with the clerk's map growing), a party back from a trip may have noticed something near its road: whatever the true map held within three cells of a cell it crossed, on the day it crossed it, and not at the job itself (ROD-1, FIX-2). For now that is a plot's cause left open at a place of the region, from the day it opened to the day it closed. One roll a thing, the party's own, from where the trip came closest: likelier for a bigger thing (by rank), a nearer one, and the party's pooled Survival, Perception and Stealth and its Wilderness (ROD-2). Whoever back has the best Perception saw it: clearly at Perception 1 or better ("something big laired up", by the thing's tags), otherwise only "something not right". In the debrief they hint at it ("Going out, we passed something I didn't like the look of, over by Forgotten Rook."), unasked if they would tell the truth and are not reserved, otherwise only when the clerk asks how the road was. The clerk can then ask what it was: the answer is as clear as they saw it, and it goes on the clerk's map as a debrief's report, at the thing when seen clearly and where they passed it when not, named by the nearest place the map shows (ROD-3). Two parties confirm it; a clear report moves a marker only guessed at; a reported one raises the danger guess a rank. Noticing changes nothing about the trip. |
| 84. The regional map, stage M8: seeding the world (`docs/design/regional-map-build-brief.md`) | **Done**, with its lines in draft, and townspeople's own sightings and seasonal weighting waiting. With `seed.enabled` (on, and only with the region map), a regular job drawn from the pool does not walk in at once: its cause goes on the true map at the job's place, or a town place for a job in town (SEE-2), and how it reaches the desk is its reporting mode, by the kind of its place (SEE-3, SEE-4). A job in town walks in after a day or so. At a village, a hamlet, a farm, an abbey, a mine, a manor or a fort, its client walks in after two to five days, or the day after somebody notices it, whichever is first. Anywhere nobody lives (a cave, a tomb, a cairn), it becomes a job only once somebody notices it: a party passing on the road (stage M7), or someone passing by on a way nearby, at a small chance a day that grows with its size. Nobody noticing makes it worse (SEE-6): after six days it grows a rank, and one that must be noticed and never is strikes on its own after eight to sixteen days, its client walking in with a job a rank harder than it was written. One in five of those ends on its own first (SEE-7). The dead, beasts, armed bands and flying things at a peopled place come from six cells off and reach it the day its client walks in (SEE-5), so a party can see one on the move and a second report moves its marker. Whenever fewer than three jobs wait at the desk, on the desk or on the board, one more walks in that day (SEE-9), and every draw from the pool leans twice over toward places within six cells of a plot at work and toward work in town at rank E or under. The plot's jobs in play stand on the true map at their places as they appear (SEE-8), with its causes left open. What is on the true map makes the country about it dangerous (REG-5): within two cells of a trouble, a trip's cell is as dangerous as the trouble's rank less one, a rank more for each other trouble there, not counting the job's own place. A party at the wrong place that does not see it finds whatever the true map holds within two cells of where it stopped (ARR-3): it comes home with "Found something else", says the job was not what the client told of, and tells what it found unasked, clearly, with the marker at the thing; telling it brings that client in the next day. In the three golden campaigns about as many jobs come in over the two months (69 against 77 a campaign) but fewer are finished (11 against 15): they come in later, some causes end unknown, and grown ones are harder. Setting the `seed.*` numbers waits on the balance tool. The golden masters are recorded again with `seed.enabled` on. |
| 85. The regional map, stage M9: custom missions (`docs/design/regional-map-build-brief.md`) | **Done** for investigate and resolve, scouting and patrol, with its lines in draft; escort waits. With `mission.enabled` (on, and only with the clerk's map growing), the request of the guild's own offers each marker on the clerk's map, not struck and not a client's job, by its words and the place the map shows nearest it ("something big laired up, near Forgotten Rook") (CUS-1). "Go and look" scouts it: they look, report and keep clear, so only the road is dangerous (CUS-2). "Deal with it" finds out what is there and deals with whatever they can. What is there is the true map's, hidden from the clerk: a seeded cause within three cells of the place on the day they should get there, its rank the job's and its tags hidden hazards, so sending the right party is a judgement call, and a party that meets something beyond it pushes on or turns back by temperament (CUS-4). Back home, something there confirms the marker (CUS-5) and counts as noticed, so its client comes in. Dealt with, it ends and the marker is struck, and a peopled place sends word of thanks three days later, with money for the desk half the time (20 copper for an F-rank trouble, doubling each rank) (CUS-6). Nothing there, or gone before they came, strikes the marker. A road the desk has heard of can be patrolled ("Patrol it"): the party walks it as far as the place along it farthest from the guild, and takes on whatever the true map holds within two cells of it, the worst of them setting the job's rank. Back at a success, it has put an end to those and holds off whatever has raised the road's danger for two weeks; beaten, those count as noticed. Every request of the guild's own counts toward the quota whatever comes of it (CUS-7), its loot is bought at what it is truly worth with no haggling ("What's it worth, what I've ticked?", CUS-3), and anyone sent into danger two ranks or more above their file goes in the inquiry record (CUS-8). A request needs the plots running, and the golden campaigns run without them, so they play no missions: the golden masters change only by the switch. |
| 86. Dialog stage D0: a measuring stick (`docs/design/dialog-direction-2026-12-04.md`, section 5) | **Done.** Nothing in the game changes. `tools/transcript_dump.gd` plays the eight campaigns the dialog audit read (four months, seeds 3, 7, 11 and 21 to 25) with the random player and with a second, curious player (`tools/curious_player.gd`) that talks to everyone in the hall every day and asks after everything, longest unasked first, until they tire. It listens in on every exchange that can be overheard, keeps each campaign's whole transcript to grade by hand, and reports by the audit's categories (lines heard, the share heard three times or more in one campaign, the share from the generic bank, the share of what is written ever heard) and, for each person, their fresh lines by month and the day they run dry. Section 5, "The transcript report", says how to run it. The baseline is `docs/dialog/transcripts-D0.md`: with the curious player every one of the twelve runs dry between day 19 and day 59, and the generated adventurers between day 10 and 24; "nothing on the roads" lines are said hundreds of times a campaign. |
| 87. Dialog stage D1: the worst lines stopped (`docs/design/dialog-direction-2026-12-04.md`, section 5) | **Done, in draft.** Every bullet of stage 1, each behind a switch in `dialog` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns): gossip in the hall is half-heard narration (who told whom, the name or job caught, how the listener took it) and teaches the clerk no rumour (`Fragments`); a question about someone or about work gets one answer, the one that wording asks for; a stage direction only when something about them has changed since the clerk last saw them, once a conversation; "gone hazy" only for a job a season old, never to a pressing question; the kit offer is the fix's own words; how a job ended is said in words ("without finishing it"), not as a tier's name, and lines told by someone who only saw it are no longer in the first person; the six generated adventurers have their own words for being hurt. With it, a plot job's name is no longer cut at its first colon, and a cast member hurt in the yard no longer talks of "that job". Every new or rewritten line is marked a draft for David. The report (`docs/dialog/transcripts-D1.md`, against `transcripts-D0.md`): overheard gossip lines heard 3+ times fall from 41% to 0% (curious player), asides from 4,980 lines to 430, answers about people from 10,560 lines to 5,376, "gone a bit hazy" from 1,121 times to 27, `"that job"` from 431 to 0 and `Tell me about ""` from 487 to 0. When people run dry is unchanged: that is stages D2 to D5 and D8. "Rules the brief left open" has the details. |
| 88. Dialog stage D2: one thing on their mind (`docs/design/dialog-direction-2026-12-04.md`, 3.1 and section 5) | **Done, in draft.** With `dialog.one_thing` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), a person brings the clerk at most one thing a day: a story scene, a request at the desk, or the strongest memory they have not told the clerk. A story scene due that morning comes first, so they do not also ask for work that day. The memory opens a chat in the hall as a beat: what is on their mind, then two or three replies written by kind of event (`data/replies/`, 45 in eleven kinds, all drafts) and "[Say nothing.]", before the question sheet. A reply that asks ("What happened out there?", "Were you close?", "Are you fit for work?") is answered with the lines already written for that job, the other person or how they are; one that nods ("I'm sorry.", "Good work.") gets a short plain line back. "Were you close?" is never asked about the dead. Whoever has brought their one thing greets the clerk plainly for the rest of the day. The test players answer it: the curious one with the first reply, the random one with any reply or nothing. The report (`docs/dialog/transcripts-D2.md`, against `transcripts-D1.md`): openers heard by the curious player fall from 1,224 to 1,120, as each person brings one a day; 1,050 replies are made (679 of them "What happened out there?"); with the random player, answers about jobs rise from 56 lines to 103 and story scenes from 395 to 455. The replies' own answers are a small shared set and come round often (88% heard 3+ times, curious player): stage D5's plain filler and stage D8's writing pass are for that. When people run dry hardly moves: that is stages D3 to D5 and D8. "Rules the brief left open" has the details. |
| 89. Dialog stage D3: leads, follow-ups and the index (`docs/design/dialog-direction-2026-12-04.md`, 3.2, 3.3 and section 5) | **Done, in draft.** With `dialog.leads` and `dialog.follow_ups` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), the question sheet opens on how they are keeping, up to three leads under "Lately" and business; themselves, work, the talk, the roads and every job and person are the index on the second page (David's decision 3), each job and person marked "(new)" in faint ink when the clerk has learned something of it since last asking. A lead (`Leads`, `data/leads/`, 24 records and 28 wordings, all drafts) is made from one thing the clerk learned of them in the last four weeks: a report, the infirmary, sitting with someone, someone else's word, news passed on, a table listened in at or gossip half-heard there. It is in the clerk's words ("The report says you were hurt.", "Odo brought you home.") and is answered as its subject. Asking spends it (`ClerkKnowledge.asked`, saved), and so does asking the same subject from the index. After an answer, a follow-up goes one level deeper: "Go on." (the incident behind a job, or something lived through with a person), "And the two of you?", and the other side of work. Each is offered only when the clerk knows there is something behind it. The report (`docs/dialog/transcripts-D3.md`, against `transcripts-D2.md`): the curious player asks 1,062 leads and 4,372 follow-ups; the share of fresh lines rises for 17 of 19 people, and the hand-written cast run dry later (Hob day 21 to 29, Tamsin 21 to 27, Edda 34 to 45). The generated people still run dry within three weeks: their answers are shared lines, which is stages D4, D5 and D8. "Rules the brief left open" has the details. |
| 90. Dialog stage D4: stances and links (`docs/design/dialog-direction-2026-12-04.md`, 3.8, 3.10 and section 5) | **Done, in draft.** With `dialog.stances` and `dialog.links` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), what is on someone's mind is said as a plain fact sentence and then how they take it: "Tomas got badly hurt. I'll look in on Tomas tonight." The game picks the event, works out the speaker's stance from the situation (whose it is, how it went, how close they are, how they know it, their part and their temperament) and fills in names; the writing supplies the feeling. News of someone else, seen or heard of, is on their mind too, and their own news is said this way when no opener of their own fits. Thirteen stances (`Stances`, `data/stances/`: pleased, shaken, worry, relief, grateful, pride, envy, admiration, unease, told-you-so, guilt, grief close and at a distance), fact sentences for 20 event types (`data/facts/`), five voice types for generated people (`data/voices/`) and 155 stance and link lines for the hand-written cast in their own voices, all drafts. A neutral stance is not said. With links, news that shares a person or a kind of job with an earlier job they remember strongly is tied to it in place of the stance ("First "Spiders in the Weaving Shed", now this. Edda again."). The clerk's replies to news of someone else are their own (`data/replies/news.json`). The report (`docs/dialog/transcripts-D4.md`, against `transcripts-D3.md`): the curious player hears 534 stance turns and 38 links (the random player 83 and 1), none of them the same words three times in a campaign; openers fall from 1,108 to 770 as fact and stance take their place; the share of fresh lines rises for 16 of 19 people and holds for 3, and Hob, Nessa, Linna and Garrick run dry later. Shared stance lines come round often for the generated people ("Next one'll go better."): stage D5's long gaps are for that. "Rules the brief left open" has the details. |
| 91. Misremembering (`docs/design/conversation-system-requirements.md`, MEM-7, MEM-8, MEM-12, MEM-13 and HON-7) | **Done, in draft.** With `memory.misremember` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), a week after something they were at, someone may remember it their own way, by temperament (`Misremember`, `data/misremembering/`, six ways, all drafts): the undisciplined tell it bigger, the brave play their own hurts down, the hard-hearted put the blame on someone else who was there, the ambitious recast their part (a push on they led did not go badly; a blow they took for someone saved a life), and the kind and unassuming play that blow down (no life hung on it). Only soft facts drift; who died, who was there, which job and every hard fact stay as they were (MEM-8, MEM-12). Whether a way takes hold for a person and an event is fixed, so they keep the same version and believe it: it is what they say in stances, links and answers, what they pass on in gossip, and what the clerk is told and holds as their account, never marked as a lie at any clerk rank (HON-7). Someone who was there and remembers it otherwise is not caught out by their own version. The report (`docs/dialog/transcripts-misremembering.md`, against `transcripts-D4.md`): 351 of 6,686 memories drift with the random player (175 of 5,686 with the curious one), 28 accounts are told the clerk in someone's own version and 104 are passed on that way; the line counts hardly move. "Rules the brief left open" has the details. |
| 92. Dialog stage D5: long gaps, plain filler, the hall (`docs/design/dialog-direction-2026-12-04.md`, 3.4, 3.5 and section 5) | **Done, in draft.** With `dialog.long_gaps` and `dialog.glimpses` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), a character's own line, and any stance or link line, once heard is spent for a season (`talk.spent_days`, 84), the gap doubling with each hearing up to two seasons (`talk.spent_max_days`, 168); a line never heard beats one that has come back (`SpentLines`). Shared lines, greetings, goodbyes and excuses keep the week. Asked again about a job, a person or work with nothing new since, they say something plain (24 `plain` lines by voice type, all drafts: "Nothing's changed with Tomas since you asked."), and that question, or the talk, the roads or themselves with nothing to tell, drops off their sheet until something new comes in; how they are keeping never does. The hall is watched more than heard: the generic scenes are retired, a scene written for the pair gets first call while it is not spent, and otherwise the clerk sees a glimpse, one line of narration about who sat with whom (`Glimpses`, `data/glimpses/`, 40 lines in nine interactions, all drafts), which can be clicked to recall what the clerk knows of the two; gossip stays half-heard. The report (`docs/dialog/transcripts-D5.md`, against `transcripts-misremembering.md`): with the curious player, no line of a character's own (excuses aside), stance or link is heard twice within a season (2,620 times before); the most-said line in a campaign falls from 688 times ("Nothing I've heard. Ask someone who's been out that way lately.") to 108; the share of fresh lines rises for all 19 people and 18 run dry later (Hal day 26 to 52, Maren 47 to 82); the generic scenes overheard fall from 529 and 373 to none, with 189 and 112 glimpses seen. What repeats now is the plain filler, the excuses and how they are keeping: stage D8's writing pass is for those. "Rules the brief left open" has the details. |
| 93. Dialog stage D6: turning points (`docs/design/dialog-direction-2026-12-04.md`, 3.9 and section 5) | **Done for all twelve of the cast, in draft.** With `dialog.turns` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), each of the hand-written cast can change for good when something has happened to them (`Turns`, `data/turns/`, one turning point a file). A turning point waits on a story beat's conditions and on its own: what they had a part in (`been_through`, counted from the event log), another turning point of theirs taken or not, someone close dying, having a pupil. It plays as a beat when it comes, after any beat of their arc that is due: at the desk with choices, or as a notice. Its effects change them (most often a temperament trait), and from then on some of their lines and voice are said in new words in place of the old, which are not said again; where two replace the same line, the later one's words are said. At most one a person a season (`dialog.turn_gap_days`, 84). The first batch is three each for Tamsin, Hob, Corvin and Edda, the four who ran dry soonest (12 turning points and 107 new wordings); the second is three each for Hal, Dunmore, Bram and Nessa (12 more and 133 new wordings); the third is three each for Isaura, Maren, Linna and Ivo (12 more and 120 new wordings), all drafts. The first batch's report (`docs/dialog/transcripts-D6.md`, against `transcripts-D5.md`): 20 turning points come in the 16 campaigns, and the curious player hears 136 lines in their new words. They come between day 28 and day 105, half of them after the second month, so when people run dry hardly moves (Edda day 43 to 63; Hob, Tamsin and Corvin as they were). With the second batch (`transcripts-D6b.md`, against `transcripts-D6.md`): 51 of both batches come (Dunmore's "Speaking up" in five of the curious player's campaigns, Nessa's "Her mother's work" in four), and the curious player hears 167 lines in new words; the four's fresh lines in the last month rise (Dunmore 96 to 172, Bram 39 to 69), and when they run dry moves little (Dunmore day 85 to 77, the others within a day). With the third batch (`transcripts-D6c.md`, against `transcripts-D6b.md`): 78 come in all, 9 of the third batch's 12 at least once, and the curious player hears 277 lines in new words; Maren and Isaura have more fresh lines in the last month (Maren 102 to 137, Isaura 135 to 180). When people run dry moves both ways by up to a month from one report to the next, for people the batch did not touch (Dunmore day 77 to 94) as for those it did (Maren 73 to 103, Ivo 70 to 52), so eight campaigns cannot show a turning point moving it. "Rules the brief left open" has the details. |
| 94. Dialog stage D7: they ask the clerk (`docs/design/dialog-direction-2026-12-04.md`, 3.6 and section 5) | **Done, in draft.** With `dialog.questions` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), now and then the one thing on someone's mind is a question for the clerk (`Questions`, `data/questions/`, one a file): where the clerk is from, whether the clerk has eaten, what the clerk made of the job they just came back from. It opens their chat in the hall; the clerk is offered two or three answers and "[Say nothing.]", and they say something back before the question sheet. Each person asks a question once, and nothing more for four weeks (`dialog.question_gap_days`). The cast ask two each of their own, in their own voices (24); the generated people ask ten shared ones in their voice types. An answer lands warm, plain or cold and moves how they like the clerk; it is kept on the one who asked, with what it was about (`asked_clerk`, saved, never shown), and some come back once in a later chat in place of their greeting ("I brought you an apple. The board's not clear yet."). An answer's words may be keyed by the clerk's background, as the lessons are, so TLK-13 to TLK-15 have room; only the default is said. 34 questions and 352 wordings, all drafts. The report (`docs/dialog/transcripts-D7.md`, against `transcripts-D6c.md`): the curious player is asked 237 questions in the eight campaigns, every one of the 34 at least once, and 79 answers come back later; of the 553 question lines heard, 1% come up three times in a campaign. The random player is asked 110 and says nothing to 26. The share of fresh lines rises for 16 of 19 people and holds for 3. When people run dry moves both ways, as from one report to the next before (Nessa day 77 to 90, Maren 103 to 89). The answers are not yet passed on as gossip, and nothing yet sets what the clerk told two people side by side (PPL-8, PPL-9). "Rules the brief left open" has the details. |
| 95. Dialog stage D8: the writing pass (`docs/design/dialog-direction-2026-12-04.md`, section 5, stage 8) | **Done, in draft.** Lines written for the gaps the curious player's report showed (`docs/dialog/transcripts-D7.md`): who ran dry first, and the shared lines they fell back on. With `dialog.voiced_answers` (on in `data/tuning.json`, off in the tests' fixture, on for the golden campaigns), every line of a hall chat is chosen knowing the speaker's voice type, and the shared answers the generated people repeated most (how they are keeping, someone they think neither well nor ill of, excuses, work they want and will not do, nothing to tell, how a job went) have two or three wordings in each of the five voice types, the steady one included, said ahead of the default while fresh (`generic.voiced.*`, 105 wordings). The plain "nothing new" lines have two more in each voice type (30), and what someone has been through with another three more for anyone. Hob, Tamsin and Corvin, the cast who ran dry first, have their own words for the same gaps (57 wordings), each fitting whatever turning point comes to them, with Corvin's three turning points saying his new dodges in their own words (7); Garrick Stone, who speaks of himself by name, has his own for the same gaps (26). All 228 new wordings are drafts. The report (`docs/dialog/transcripts-D8.md`, against `transcripts-D7.md`), with the curious player: the share of fresh lines rises for all 19 people (Bryn Ashdown 41% to 52%, Sister Maelis 38% to 50%, Tamsin 36% to 43%, Hob 40% to 45%); the generated people run dry later (Bryn day 16 to 28, Sister Maelis 25 to 35, Kit Reed 31 to 54, Wren 36 to 57), and Hob 44 to 53, Tamsin 33 to 36, Corvin as he was (40); the most-said line in a campaign falls from 88 times to 59; lines heard three times or more in a campaign fall for people answers (90% to 74%), jobs (80% to 74%), work (82% to 77%) and the plain filler (86% to 68%). Their own lines are spent for a season, so a clerk who asks the cast about everyone every day still hears the shared answers once theirs are said; the rest of the cast, who ran dry later, are for a later pass. "Rules the brief left open" has the details. |
| 96. Dispatch puzzle stage K0: skills, classes and the sheet (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** Nothing in play changes. 24 skills, three to each quest tag, each a pair of the seven aspects (`data/skills.json`, `data/aspects.json`), with four pairs spare; each class grants two or three of them at 1 or 2 (`data/classes.json`, `grants`); `Skills` (`sim/skills.gd`) reads them, and `GameData.validate()` checks them. Every adventurer has true `skill_levels` on a scale of 0 to 6 that follows rank (tuning `skills`: F 1 up to A and S 6) and the clerk's view of them, `skill_knowledge`: claimed on the day they come, proven where the guild has seen it, blank otherwise. The starting six and the twelve have levels written by hand; any other sheet gets the class's grants at its rank (K-17). A sheet claims its true levels only if it gives its true class and rank; otherwise it claims what its file says it is (K-18), so the claim gives nothing away. `Skills.raise` lets any skill rise, in class or out, but nothing calls it until K8. The tag ratings the fit reads are untouched. Save format 17, a step that changes nothing, after recording `tests/fixtures/save_v16.save`. Both golden masters play every day as before; their final `adventurers` digests were recorded again, as the snapshot holds the two new fields. The levels, the grants at 2 and what the guild has seen are drafts for David (K-2, K-3). |
| 97. Dispatch puzzle stage K1: the puzzle resolver (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** With `resolution.puzzle`, on in the game, a party no longer goes out on a fit and a roll. Every quest asks a list of lines, each a tag at a level from 0 to 6, with a rule (the best member's level, the party's levels added up, or everyone's), a stake (time, the fee, blood or the job) and the layer it is met in. A quest record or a plot slip may write its own (`puzzle`, `truth.puzzle`); otherwise `Puzzle.of` builds one when the quest is loaded and writes nothing: the visible tags at the true rank's level, the first for the job and the rest for blood, the hidden hazards as lines the slip does not show, and the road's own tags each way at its danger's level, for time. A party covers a line or falls short of it by levels; nobody at all is a gap, three levels short. Each line short rolls once, 8.33 in 100 for each level short, never more than 25 (`shortfall`), and a line that fails costs its stake (`stake`): two more days, half the fee and loot, someone hurt (badly hurt on a gap, and one in four of those dies), or the job: a Retreat at the work, turned back on the road out, the loot lost on the way home. Every line covered is a Clean success, another stake failed a Costly one, the job failed a Retreat, and a death a Disaster. The slip lists its lines and the party it takes ("A party of 2 to 3."); the dispatch form shows each line covered, short, nobody or "?" for the people at the counter, as the clerk's files have them, with a claim marked "?"; a file shows its skills by tag, proven in ink, claimed in pencil. No chance or roll is ever shown. A rank-up raises the lead skill to the new rank's level, and each tag a milestone named raises the best skill for it by one. Hidden hazards, pressing on, pooling, trouble on the way home, road lore and herbs are off under it; navigation, talents, armour, medicine and the tutorial week's rails work as before. The balance tool's `puzzle` rule set meets the brief's 6.6 (`docs/balance/k1-puzzle.md`). Both golden masters were recorded again with the switch on: the random player's campaigns end with more of the guild alive (18, 18 and 19 at day 56, against 14, 11 and 16), and the year at scale ends with 87 alive against 28. The tutorial's lesson on asking about a last job marks the line under Work, since without a Triumph the overstater no longer comes to the desk with it. The slip asks each default line at the client's estimate of the rank, or at the true rank once a debrief has told it, and the party meets the true rank's level; the dispatch form and what the clerk saw at dispatch read the slip's ask, so a job its client underrates looks covered at the counter (decided after K1, which showed the true rank on every slip). The words (`data/reports/puzzle.json`) are a draft for David. |
| 98. Dispatch puzzle stage K2: items that grant and improve (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** With `items.enchant` (and the puzzle), on in the game, a magical piece helps one skill: it grants it at level 1 to as many members as it has Grant runes, to those with the least for the tag who lack it, and raises everyone with the skill by its Boost. The armoury lends the kit to the party, one piece a member at most, with no carrier, and on each line the one piece for each skill that does it the most good counts: pieces never stack. A piece may carry a maker's mark or a curse: Tithe takes from the skill its aspects mirror to; Unlucky (1 to 3) halves the loot and, from level 2, raises a short line's chance under the cap; Hunger eats a level after each job and breaks the piece at nothing; Dawdle (1 to 3) adds a day a level to each leg of the road. The temple lifts a curse for 200 copper from the armoury ledger. The armoury pays a set price for found pieces (`items.price`: by Boost, Grant and mark, a curse halving it, then the wear), and the debrief offers "Keep it for the armoury" or "Sell it yourselves, in town", with no haggle. The armoury ledger, the dispatch form's kit and the debrief's loot show each piece's card at once ("Shield work. Grants 1."); with reading on (K3), a found piece shows it only once it is read. 24 found pieces, one to a skill, drawn by jobs of rank E and up; 4 plot pieces on the spare cells; 13 of the traders' goods and relics enchanted. The old carrier's curse (R7) is not laid with the switch on. The golden masters were recorded again with the switch on: the random player's campaigns end day 56 with 15, 17 and 18 alive, against 18, 18 and 19, and the year at scale ends with 88 alive and 1,124 in the purse, against 87 and 1,519. The pieces, their words and their prices are a draft for David. |
| 99. Dispatch puzzle stage K7: the day in three segments (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** With `calendar.segments`, on in the game with `calendar.slots_per_day` 3, the day is morning, afternoon and evening, a candle each, and only sending a party out burns one (`Segments`, `sim/segments.gd`), and from K3 opening a piece under the glass; a quest of the desk's own will too, once it is built. Every other stamp is free: posting, signing, debriefs, trade, the rooms, the infirmary, searches. End the day when you like; the snuffer plays the rest out as before. The candles' tooltip names the part of the day, and only the dispatch form's seal finds the pad dry, saying why. Nothing new is saved. The tutorial week is laid over by `data/onboarding/segments.json` while the switch is on: the candle words are reworded in 14 lessons and the standing note, day 1 ends after two dispatches with the evening left, the guard counts only work that ends in a dispatch and brings a job for someone spare or an applicant when nobody is, and two people are kept at home for the lessons to come, not four. The week's cast is small, so played by the tutorial clerk days 1 to 7 send 2, 2, 1, 0, 3, 3 and 3 parties; day 4's people are in the rooms. Followed by marks alone, the week finishes with no new hole. Both golden masters were recorded again with the switch on: the random player's campaigns end day 56 with 19, 16 and 17 alive, against 15, 17 and 18, and the year at scale ends with 91 alive and 1,171 in the purse, against 88 and 1,124. The words are a draft for David. |
| 100. Dispatch puzzle stage K4: the debrief as beats (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** With `debrief.beats` (and the puzzle), on in the game, the lead tells the trip one beat for each line the party met, in order, out, at the job and home, in that layer's part after the road (`Beats`, `sim/beats.gd`): who covered it, in the words of the skill they covered it with ("Sister Maelis said the rites, and the dead lay still."), and the piece that helped; a near miss, a line short that still passed; or a failure, with what its stake cost ("That was the end of the job."). A line nobody could even try is told by its tag ("None of us knew that country, and it beat us."). The lead is "I", named last. A quest record may carry its own `beat_lines`, by tag, which win. A death is said first, before the ending, and once. A beat of a hidden hazard at the work has told the clerk of it. After the debrief, the guild card proves each skill that covered a line, and each claim the clerk leaned on where its line came up short, at its true level, by `card`; the slip, the dispatch form and what the clerk sees at the next dispatch show the job as the party found it: every line at its true level, the hidden ones too, under "As the party found it". The party's record keeps the skill each member was counted in (`skills`). Both golden masters were recorded again with the switch on; nothing in play moves (the campaigns end day 56 with 19, 16 and 17 alive, and the year at scale with 91 alive and 1,171 in the purse, as before), only the words, the files and the parties' records. The lines, 72 for the 24 skills and the shared ones (`data/reports/beats/`, `data/reports/debrief_beats.json`), are a draft for David. |
| 101. Dispatch puzzle stage K3: reading at the desk (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** With `items.reading` (and the enchantments), on in the game, a magical piece found on a job comes home unread (`Reading`, `sim/reading.gd`): the armoury ledger, the dispatch form's kit and the debrief's loot show only how many runes the glass shows, and its price counts each beyond two as a Boost. The traders' goods are not magical, and the seller says what each does. From the ledger a piece goes under the glass, which spends a segment of the day: pick a rune on the strip and lay a measure of a reagent on it, and it lights, flares or does nothing, at a cost to the piece's condition. A test that takes the condition past a segment's end burns out the rune under test, except the test that first lights it, and at nothing the piece breaks. The mark shows only once every other rune is lit. The sheet lists what the piece could still be; the call names the card, and a wrong one costs a segment's worth of condition. After a job, the party's best in the Arcane tag lights a rune or two on the unread pieces it carried. Seven reagents (`data/reagents.json`): the stores start with ten measures, the hedge mage and the enchanter bring three of each common and uncommon one, and ten monster parts serve for one. Mirabel will not appraise an unread piece; everything else she appraises as before, until K8. A reagent is never lent as kit. The random player reads now and then. Nothing new needs a save step. Both golden masters were recorded again with the switch on: the random player's campaigns end day 56 with 17, 16 and 17 alive, against 19, 16 and 17, and the year at scale ends with 87 alive and 1,353 in the purse, against 91 and 1,171. The reagents, their prices and pictures, the glass's words and the rough shapes are a draft for David. |
| 102. Dispatch puzzle stage K5: facts, the bestiary and missing lines (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, switched on.** With `interview.facts` (and the puzzle), on in the game and off in the tests' fixture, a client gives facts, not tags (`FactsToTags`, `sim/facts_to_tags.gd`): the creature, how many, and its signs. The bestiary (`data/bestiary/`) drives the slip: each of the creature's tags is a line at the creature's level, a pack or many adding its pack rise, left blank. A blank line of the facts' is an empty one on the slip and the dispatch form, its stake printed (a hidden hazard's or a road's is not on the slip at all, nor how many there are: K-61, the brief's 10.10); the clerk rings a tag and a level on the form's short form (`write_line`, free), the slip takes whatever is written, and the cover and the gauge count it, but the party meets the truth, and the debrief shows it. Up to day 56 a client names the creature, after it only describes it; a client may name the wrong one; where the signs given fit another creature, "What does it look like?" is asked at the intake. The tracking book's last page is the Bestiary, with the rules for counts and the map. David approved the sample, and the rest is written as drafts: 62 creatures (the ordinary quests' and The Drive's) and the facts of 24 quests, each at the level its rank already asked. Both golden masters were recorded again with it on; nothing new needs a save step. |
| 103. Dispatch puzzle stage K6: what the clerk knows (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, switched on.** With `sheet.knowledge`, on in the game and off in the tests' fixture, the stones read attributes and the guild proves skills (`SheetKnowledge`, `sim/sheet_knowledge.gd`). As a sign-up is stamped, the plain stone reads the six onto the file, and the yard master's bout proves the Heavy combat skills at their true levels and reports to the desk; the starting roster has the stone's reading from day 1. The file shows each attribute as read (an odd reading in the clerk's hand, with no number), and beside a proven skill the day and the way ("day 1, the bout"). From the file's orders the desk reads someone again with the grey stone (20 copper) or, from Senior clerk, the guild lodestone. From the Send to chit, a trial in the skill's room, run by its keeper, proves a skill not yet proven, for 10 copper, a booking and a day; they may refuse. A stone proves no skill, and the attribute tests stay. The stones, the rooms by tag, the words and three odd readings (Isaura Vell, Nessa Pryce, Bram Oxley) are a draft for David. Both golden masters were recorded again with it on: the random player's campaigns end day 56 with 19, 18 and 18 alive, against 18, 18 and 19, and the year at scale ends with 86 alive and 1,141 in the purse, against 90 and 1,244. Nothing new needs a save step. |
| 104. Dispatch puzzle stage K8: infirmary, rooms and training (`docs/design/dispatch-puzzle-build-brief.md`) | **Done, in draft.** With `rooms.automatic`, on in the game (off in the tests' fixture, and on in `Golden.SETTINGS`), the rooms run themselves (`Infirmary`, `sim/infirmary.gd`; `SkillTraining`, `sim/skill_training.gd`). Each morning Sister Thole looks over anyone in town with a wound, sickness or fatigue on file that heals and that nothing treats yet, and gives it bed rest, or care where rest does nothing, with no order and no fee: in a bed if one is free, at home at half what it saves if not, the bed paid by the night as before. A hurt nobody has filed is left to them. At the counter the temple (`temple_heal`, `money.temple_heal` 30 from the desk) halves the days each hurt on file has left, once each. Someone sent out hurt, not badly, counts `cover.hurt_penalty` (1) lower in every skill: the job counts the truth and the dispatch form what is on file, naming them under the gauge. `train(adventurer, skill)` is free, with no stamp, fee or booking: they spend `training.days_per_level` (5) in the room for the skill's tag (`data/trials.json`) and come back a level better, proven by `training`, with the keeper's report; they may refuse. With the switch on the assessment, bed rest, care, the old temple and surgery are refused as orders, as is training at a focus; Mirabel appraises only a plot's evidence and an old working with no enchantment. Wardwork, a fitted limb, sitting with someone, the fitness slip, the readings and the exams stay. The infirmary's morning round moved out of Simulation into `Infirmary.round`, unchanged. Nothing new needs a save step. On screen, Sister Thole's order book has her note in place of the assessment order, no order for what she gives herself, and the temple order on each card; the bedside tags offer the temple in place of Assess and Treat; the Send to chit offers a skill to train a level in place of a focus; the file says what they are training; the appraisal order says why Mirabel will not. The tutorial week is laid over by `data/onboarding/automatic_rooms.json` while the switch is on, after `segments.json` when the day is in segments too. Sister Thole's lessons become a look at the Infirmary and at her order book, where the temple order is (sending for the temple ends the lesson too, but the desk may not have the fee); the training lesson is done on the chit, after the exam lesson, since training keeps someone away some days; and Mirabel's appraisal lesson is retired (a lesson's `retired`), as nothing the week brings is hers to appraise. Followed by marks alone, the week finishes with no new hole. The golden master was recorded again with the switch on: the random player's campaigns end day 56 with 16, 19 and 19 alive, against 19, 18 and 18. The campaign at scale was recorded again with it on, with the books' learning (row 106). The words (`data/reports/automatic_rooms.json`, `data/onboarding/automatic_rooms.json`) and the temple's price are a draft for David. |
| 105. Dispatch puzzle stage K9: something on their mind (`docs/design/dispatch-puzzle-build-brief.md`) | **Built, switched off, for David's approval.** With `dialog.minds`, off in the game and in the tests' fixture, something on someone's mind comes only from an event (`Minds`, `sim/minds.gd`): each morning, what each person in town has learned since the clerk last talked with them, of a kind in `data/minds/kinds.json` (a friend lost, a job gone wrong, a friend hurt, a falling-out, a bad night at dice), each with a weight for what is at stake. At most one a day across the hall, the weightiest, comes to the counter with "Something on their mind" for a short scene (`data/minds/<kind>.json`): two or three lines of theirs and the clerk's prompt, then a choice. A request asks for a promise (rest, to be kept apart from someone, sent out with them, kept off a tag, or work soon), and the clerk accepts, refuses or puts it off; put off, it comes back once, `minds.wait_days` (3) later. A confession owns up to a skill claimed above what they have, and the file takes it as claimed at the true level, by confession. A lead tells of something seen on a road the clerk has not heard of, and goes on the map if the clerk notes it. The rest wait `minds.wait_days` and are dropped; a scene not heard by closing is put away. With the switch on, D2's opener from memory is off. Three fields on the adventurer, saved only when set, so no save step. To make room, the story beats' conditions moved from `Simulation` to `BeatConditions` (`sim/beat_conditions.gd`). With the switch off nothing in play moves, and the golden masters were not recorded again. The five kinds, their weights and eight scenes are a draft for David; "rumour about them" and "item wanted" wait for an event to listen for, and "let me train" waits for K8. |
| 106. Dispatch puzzle stage K5a: the two books' records, rules and filling in (`docs/design/dispatch-puzzle-build-brief.md`, 10.8) | **Done, switched on.** Behind `books.learning`, on in the game and off in the tests' fixture. The bestiary holds 90 creatures and the book of perils 30, in the requirements' records, with lore, parts and signs as ids (`data/bestiary/signs.json`, `data/perils/signs.json`), all drafts (`Books`, `sim/books.gd`). Both books are checked at load. Eleven quests' facts name a peril, counted only with the switch on. With the switch on, a new copy prints each entry by its rarity, and the clerk learns the rest (`books_known`, saved): at the debrief once the job confirms the creature or peril, from the client, from a job done well, from a part brought home, from a trader's part, and from a page bought from Magister Quell (`buy_page`; `BookLearning`, `sim/book_learning.gd`). Up to day 56 the month's pool takes only jobs about common creatures and perils. The books' view (`BookViews`) shows only what the copy has printed or learned; the two books at the desk show it (K5b, row 107). Scouting and hall talk fill nothing yet. The content is still drafts for David. Both golden masters were recorded again with it on: the everyday campaigns end day 56 with 18, 19 and 19 alive, against 16, 19 and 19, and the campaign at scale with 99 alive, against 95, with fewer clients, as up to day 56 the month's pool holds 27 of the 48 ordinary jobs, and none of the harder ones the books hold back: 2 of the 11 E jobs, 10 of the 15 D and 9 of the 11 C. |
| 107. Dispatch puzzle stage K5b: the two books on screen (`docs/design/dispatch-puzzle-build-brief.md`, 10.9) | **Done.** With the facts on, so in the game now, the Bestiary and the Book of Perils stand in the drawer under the desk beside the tracking book, in their own bindings, and open on the desk top as books of facing pages (`ClerkBook`, `ui/desk/clerk_book.gd`): contents, a page for each entry with an empty plate, its name and its rows (print for what was printed, the clerk's hand with the day and where from for what was learned, a ruled blank for the rest), indexes whose every line is a link, letter tabs down the edge, and two ribbons each, saved in the layout record. The dispatch form's short form offers "Look it up in" either book, which opens beside the form. With the books learning, an entry's page sells its copied page while Magister Quell is in town (`buy_page`). The tracking book's stand-in pages are gone. Nothing in the simulation changes with learning off, and the golden masters stand. |
| 108. Item pictures (`docs/design/item-pictures-build-brief.md`) | **Done.** Every item, every furnishing and grave wax has a drawing of its own, 16 art pixels square in the palette's colours, kept as rows of letters in `ui/art/item_pictures.json`, with one for every piece a plot's band brings back and the crate: 95 in all. Where 84 items shared 34 shapes in two colours, no two now look alike. `ItemArt` paints a drawing and outlines it, in three looks: worn darkens and greys every colour and nicks the thing on its painted pixels nearest three places; fine lightens every colour and puts a glint on the painted pixel nearest the top left, so every item now looks different fine (18 did not). A plot find is drawn as a parcel tied with cord and tagged, where it fell back to a crate before; an id with no drawing is the crate. The 41 painted shapes are gone, and the data's `picture` fields are no longer drawn from, though they stay in the data. Nothing in the simulation changed. |
| 109. Desk stage DS1: the desk's motion and its record (`docs/design/desk-build-brief.md`) | **Done, not yet on screen.** `ui/desk/desk_motion.gd` moves things on the desk in its own arithmetic, not Godot's physics, a sixtieth of a second at a time, so it comes out the same whatever the frame rate. Heavy props slide, slow, push apart along the shorter way and bump off fixtures; papers never collide and lie in layers, the last put down or lifted on top; fixtures never move; a thing held leaves the motion and, let go, keeps the speed of the last tenth of a second of its drag, up to a cap; the side and back edges stop everything, a paper stops at the front edge, and a heavy prop whose middle crosses it falls to the floor, once. The layout record gains `desk`, where each thing at the desk lies (its corner, layer, and whether it is on the desk, on the floor or in the drawer), with a first place for anything never put down, and the layout test shuffles it. Nothing uses either yet: stage DS2 lays the desk out with them. The brief's three questions are answered (draft 2). Nothing in the simulation changed. |
| 110. Desk stages DS2 and DS3: the desk on screen, and under it (`docs/design/desk-build-brief.md`) | **Done.** The hall is laid again in its top 648 rows (216 art rows), and the desk fills the bottom 432, seen from above: the lip and the desk top are one view now, in sight from the hall. The bestiary and the book of perils stand in bookends at the far left; goods and loot land in the back band beside them; the trays, the spike and the map lie nearer; up to four files rest closed at the right with a sheet card on each (`ui/desk/sheet_card.gd`); the candles and the stamp rack are at the front. Every prop is a piece (`ui/desk/desk_piece.gd`) moved by the desk's motion: it casts a shadow, lifts while held, slides when let go, and falls off the front edge to the floor. In the evening the candlelight warms the hall and lengthens the shadows. Under the desk, reached by the down arrow from the hall, the desk's front edge becoming the cupboard's underside, are the files, the shelf of kits, the stockroom, the drawer of ledgers and stored loot, the crate and the floor. The tutorial's lessons point under the desk where they pointed at the lip. The layout record keeps where everything lies. Nothing in the simulation changed. |
| 111. Desk stage DS4: leaning in, and the map (`docs/design/desk-build-brief.md`) | **Done.** Clicking the clerk's map on the desk unfolds it on the desk itself and leans the view in, inside the desk view: the hall slides up to a strip of its bottom 108 art rows, with the counter, who waits there and the door, and the desk spreads over the 252 below, everything on it at its own place spread down the deeper desk, nothing scaled and nothing moving. Leaning in and out take 0.4 seconds each way on the same curve, and are cuts with moves skipped. The map's sheet is 248 rows tall now, the map drawn as large as fits beside its layers. A click on the sheet, Esc (before anything else) or a click off it folds the map and levels the view; a click on someone in the strip levels the view and then opens their tags; leaving the desk leaves it level. Nothing changes the view or rings at the desk when someone walks up. Nothing in the simulation changed. |
| 112. Desk stage DS5: the lever, the hatch and the reading kit (`docs/design/desk-build-brief.md`) | **Done.** A brass lever at the desk's right end has three stops, Desk, Reading and Alchemy (`ui/desk/lever.gd`), moved by dragging its handle, clicking a stop, or the keys D, R and A, and the player sees it move and hears it clunk into its notch. A stop whose switch is off is pinned: the handle stops short and the hover says why (Alchemy is pinned until K10). To a kit, the map folds, the hatch in the middle of the desk (`ui/desk/hatch.gd`) pushes what lies on it off to the sides and opens, the view leans in, and the kit rises through it; kit to kit, the view stays leaned in and the book's place stays up; to Desk, the kit sinks, the hatch closes and the view levels. The reading kit (`ui/kits/reading_kit.gd`) replaces the reading paper: a mat to lay an unread piece on, a glass that a click swings over it to open the reading (the one step that spends a part of the day), the strip of runes in the lens, a rack of seven jars to drag onto a rune, the condition bar along the mat, a glow, sparks, cracks and a break in two, and the rune sheet with the call. "Read it under the glass" in the armoury ledger moves the lever and lays the piece on the mat. The book of enchantments' place is empty until DS7. The only change in the simulation is a view for the screen, `Simulation.kits_view()`, which says which stops are free, so the screen need not read the switches; it is not part of `view()`, so the golden masters stand. |
| 113. Desk stage DS6: talking and dispatch (`docs/design/desk-build-brief.md`) | **Done.** In the talk view at the desk, the bestiary and the book of perils lie closed along the bottom edge and open beside the papers, one at a time, and the dispatch form's "Look it up in" row is gone. **Dispatch** now starts at the desk: the job's slip is laid in the middle (`ui/desk/desk_slip.gd`), with the dispatch puzzle's lines, their cover marks, the short form for a line not yet written, which moves here from the form, and the gauge. The player builds the party there: a file's folder let go beside the slip joins the party row, two places each side, and snaps in, while a folder only nudged there by the desk's motion does not; with the party kit on, a piece on the desk or a line of the armoury ledger dragged onto the slip ticks it for the party, a piece each at most. **Call them over** takes the row to the counter with the dispatch form filled in, or with nobody in it to the roster there, and calling someone over or sending them back there changes the row too; a chartered party is one click on the slip. The tutorial's lessons say to click **Call them over** after **Dispatch** (drafts for David). After the seal the folders go back on the shelf and the cards go. A posted slip lands loose in the back band, the slip tray keeps only what is laid in it, and a new file's folder lies on the desk until the day ends. Nothing in the simulation changed. |
| 114. Desk stage DS7: the book of enchantments (`docs/design/desk-build-brief.md`, `docs/design/enchantments-book-requirements.md`) | **Done; its Alchemy section came with K10 (row 115).** The clerk's third book lies closed in the reading kit's book place, deep blue cloth with the seven aspect runes in silver down its spine, and stands in the same binding on the kits' shelf. A click lifts it open beside the kit, a little smaller, clear of the rune sheet. It prints the game's own rules, built from the records the game plays by, so it cannot drift from them: the aspects and their opposites, the runes in three kinds with their shapes, the grid of 28 pairs and the skills under each tag, what a piece does, the curses with their numbers from tuning and what Tithe takes, the rules of the glass, and the ring of reagents with their sellers and parts; then the index of names and the makers' marks. Section tabs stand down its edge, every name is a link, and a lit rune clicked in the glass or a pick on the rune sheet turns it to that line in one click. Two kinds of line fill in, in the clerk's hand with the day: a spare cell of the grid, once a piece on it is called right, and a maker's mark, once its piece is. A click on the kit or Esc puts it back, open where it was left. The words are drafts for David. The alchemy section and the materials index wait for alchemy. The book is its own screen view, `Simulation.enchantments_view()` (`sim/enchantments_book.gd`), not part of `view()`; what the clerk writes in is kept with the other books' learning. The golden masters stand, and the campaign at scale, recorded again as the plan's last stage, came out the same. |
| 115. Dispatch puzzle stage K10: alchemy (`docs/design/dispatch-puzzle-build-brief.md`, 15.1 to 15.3) | **Done, in draft.** With `items.alchemy` (and reading at the desk), on in the game and off in the tests' fixture, the alchemy bench (`Alchemy`, `sim/alchemy.gd`) turns the materials a party brings home into reagents for the glass: four processes (`data/processes.json`) make powder, tincture, essence and ash of a material's aspect into the bench's stocks, and fourteen recipes (`data/recipes.json`) make the seven reagents from them by rarity and redesign 20.3's seven healing and other items, each worth what its materials cost at the least and a quarter on top (K-67), the reagents' prices included, and its old worth with the bench off. Troll blood is Body, crayfish shell (from jobs for beasts) is the dry Water material, and herbs picked on the road go on the bench too. The action is `use_bench`; nothing fails, and it spends no segment. With the bench on, a part no longer serves under the glass by itself. The lever's Alchemy stop brings up the alchemy kit (`ui/kits/alchemy_kit.gd`): the mortar, kettle, still and crucible on a bench board over the hatch, each with a dish of what it has made, the rack of jars on two shelves, and a tray of the materials in the stores. A material dragged to a tool, or picked and the tool clicked, goes in; the tool clicked works it; a jar clicked makes what it holds. The book of enchantments gains its Alchemy section, the processes and the recipes, with a tab, and an empty tool or a jar the stocks do not answer turns it there. The random player works the bench now and then. Both golden masters were recorded again with the switch on, and again with the healing recipes and the new values: the random player's campaigns end day 56 with 19, 18 and 19 alive (17, 17 and 18 before the recipes; 17, 19 and 19 with the bench off), and the year at scale ends with 100 alive and 23 in the purse (98 and 54; 100 and 37). The book's materials index is still to do (K-63) |
| 116. The regional map, stage M10: the map redrawn (`docs/design/regional-map-requirements.md` section 19, `docs/design/regional-map-build-brief.md` 10.1) | **Done.** The clerk's map is charted from the first day: every cell, place and way shows, the routes and the walks plan on the whole map, and a debrief adds only its pencil line; the blank country's costs and doubt are gone, and the map's term in the follow chance is the same 10 on every cell (CHT-1 to CHT-8). It is drawn as a regular map (`ui/map/map_drawing.gd`): the ground in soft colours with no cell edges, trees, hills and peaks, winding rivers, roads, a small picture and a name for each place, Thornwick on the guild's cell, the areas lettered across, a border, a compass and a scale; less of it the smaller the map, so the small map on the desk has no names. The marks have new looks, each on a halo of paper (`ui/map/map_marks.gd`), with a key beside the layer boxes, about half size on the desk, and the plot's facts drawn like any other, with no red (CHT-9). The golden masters are recorded again; with the balance tool a fair party walking its trip completes 84.7% against M3's 83.4% (`docs/balance/m10-charted.md`). |
| 117. The quest slip, stages QS1 to QS6: the words, the tag marks, the read sheet, dispatch leaned in, the gauge and the board's small slip (`docs/design/quest-slip-build-brief.md`) | **Done.** A slip's line reads in two rows, what it asks over what a shortfall risks ("Arcane 2, one member" over "if short, risks the job"), with words David approved on 18 December 2026: the rules are "one member", "every member" and "party total", a level the client did not give reads "level not given", and a key under the lines says what each rule the slip uses means. Each of the eight tags has a mark of its own, 9 by 9 art pixels (`ui/art/tag_marks.gd`). A slip picked up from the board is one sheet of two sides, 130 by 250 art pixels (paper kind `quest`). The front has the title and your rating, the fee, when it is due and the party it allows, the lines each with its tag's mark, the key and the trip; the back has the client's own words, the notes from the counter, and the client's rating beside yours. What a debrief told is in amber beside what it corrects ("really D-rank" under the stamp, "a job for 3" under the party, "was hidden" under a line it found). The view gives each line's ids and two rows, the key, the slip's tags by id, and the levels a party meets for the gauge to come. The small slip on the board, in the tray and on the desk gives its fee in full and when it is due in words, red with three days or fewer left; "debriefed" in amber by the stamp replaces the lone "!", and a lapsed slip reads "lapsed day 9", the day kept in the layout record (`lapsed_day`). The golden master was recorded again for the words; the campaigns end as before. Dispatch leans the view in over the job's slip, 130 by 240 art pixels, laid at (729, 10) with the party row's four places at 18, 354, 1122 and 1455, each file over the right margin of the one to its left and the lever where it was; the sheet card's words keep 5 art pixels clear of that margin. The slip's front is the read sheet's, with the short form under its lines, the party and the kit in the clerk's hand ("Bryn Ashdown, hurt", the new `hurt_mark` words), and its back is the read sheet's. The map and the kits take the view and give it back without levelling; a person clicked in the strip joins the row; leaving the desk levels it and coming back leans in again. How the row covers the job is no longer printed on the slip or the counter form: once the view has leaned in, a brass gauge rises out of a slot in the desk's back edge behind the slip (`ui/desk/desk_gauge.gd`, painted by `ui/art/gauge_art.gd`), its needle at the levels the row meets from red at the left to green at the right, on a rest pin with no line it can measure, and a window for each line, green met, yellow short with a pip a level, red nobody, grey a level not given, cream not yet written, hatched on their word alone, shuttered where there is no line. Its words are hovers only, from `puzzle.json`'s `window` and `dial`. It sinks for the map and the kits and before the view levels, and with moves skipped every move is a cut. The counter form prints each line's words when it is filled and again only when the clerk writes a line. The view drops the sentences nothing prints any more, and `puzzle.json` gains `nobody_hidden`, a draft for David, for a line nobody has whose level was not given. Nothing in the simulation changed; the campaign at scale was recorded again with this stage. |

3456 tests in 281 scripts run headless, the slow year at scale among them
(every test run together on 18 December 2026, with the quest slip's last
stage, QS5, the gauge at the desk), and all pass. Every phase of `docs/design/full-build-plan.md`
is now built, and so is quest resolution
(`docs/design/quest-resolution-build-brief.md`): stages Q1 to Q9 are done.
"How quests are decided", at the end of section 3, says how it plays. The
plots have begun (`docs/design/plot-build-brief.md`): stage P1 reads and
checks the villain and the plots, and stage P2 runs them unseen. Stage P3
(`docs/design/plot-p3-build-brief.md`) brings plot quests to the desk; its
first part reads and checks the files' new fields, its second brings
the slips to the desk as quests, its third settles their results and keeps
the case notes, and its fourth leaves causes open for a request of the
guild's own. Stage P3 is done. `data/` has no plots yet.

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

For now, while reading at the desk is being tried out, every new campaign
begins with nine unread pieces in the Armoury, one of each kind of card the
glass reads differently (a Boost alone, Grants alone, both, a maker's mark,
each of the four curses, and a spare cell's), and six measures of every
reagent, Soul's included (`Reading.stock_test_shelf`). Find them in the stock
ledger, in the drawer of books under the desk, and press "Read it under the
glass" on one. A saved campaign continued from the start card keeps what it
had. This is to come out once the testing is done: `READING_TEST_SHELF` in
`ui/main.gd` turns it off. Until then `--no-reading-test` starts without it,
and `--reading-test` gives it to a tool or test that starts the screen. It
does nothing with `items.reading` off:

```bash
godot --path . -- --no-reading-test
```

### How to play

**Wenna's last week.** A new campaign begins on the first of Wenna Coll's
last seven days. She kept this desk for twenty-five years and stands at its
end, by the counter, until the last candle of day 7.

- **It starts itself.** The campaign opens on your letter of appointment,
  lying on the desk. Press Esc to put it down and Wenna speaks to you: who
  she is, why she is going, whose desk this is now. Then she asks whether
  you have worked a desk before. "Never. Show me all of it." gives every
  lesson; "A little. Only what matters." gives the essentials (days 1, 2
  and 5); "I know the work." gives none, and she keeps to herself unless
  you talk to her. Click an answer, or press its number.
- **Every morning opens with her.** She says what yesterday came to and
  what today is for. The late party on day 4, their return on day 5, what
  she owns of it after the debrief, and her goodbye on day 7 are all talks
  with her, not passing lines.
- **Her note.** A note in her hand is on screen in every view. It says
  what to do now ("Call the client up"), how to do it with the controls
  written out ("Press Esc until you are at the hall. Click the client
  waiting at the counter, then click See client in the list."), which step
  of the lesson you are on, and how many of today's lessons are done. A
  line beginning **Now:** says what the chalk mark on screen is asking for
  at this moment ("Now: press Esc. The chalk arrow shows the way."), so
  the note and the mark always agree. When a step is finished it is ticked
  off above the next one for a few seconds.
- **Show me, and skipping.** **Show me** on the note says the step again
  and flashes the mark. It never moves the lesson on; only doing the thing
  does. The small **Skip this lesson** asks "Skip it?" first, and only
  **Yes, skip** leaves the lesson undone.
- **Between lessons.** When no lesson is on, the note still says what the
  desk needs: a party home to be heard; then, while the day has a part
  left, to use it by sending a party out on a posted job people are free
  for; then someone to train (once training has been taught), a client or
  an applicant waiting; and only then that the snuffer ends the day. A
  part of the day left at its end is lost. The same chalk marks lead
  there, from any room.
- **Her words.** Wenna teaches plainly: each line says what a thing is,
  why it matters to the guild, and what to click.
- **You can always get back.** Esc steps toward the hall from anywhere.
  After a goodbye the screen turns back to where the talk began by itself.
- **What she points at.** The next thing to click has a ring of chalk
  round it that breathes: the person, the tag in their list, the line to
  ask, the box to ring on the form, the stamp on the rack, then the box
  the stamp goes in. A paper or a book has a wax tag on its corner. When
  the thing is in another view, a chalk arrow at the edge of the screen
  shows the way, with the key to press drawn beside it (Down, Up, Right,
  Esc).
- **What she says stays.** Her line stays above her head until she says
  the next thing. Leave the hall and it is there when you come back. Click
  her to hear it again.
- **If you stop.** Sit still for twenty seconds with a step undone and she
  tells you how, in the same words as the note. In "Show me all of it" no
  lesson is ever dropped: it waits for you. In "Only what matters" she
  asks twice and lets it go.
- **Ending a day early.** Click the snuffer with one of the day's
  essential lessons undone and she stops you once to say which. Click it
  again and the day ends.
- **Nothing is locked.** Every part of the desk works from the first
  morning. Do a thing before she asks and she ticks it off and moves on.
  The week keeps you busy all the same: on days 2 to 7 there is work on
  offer for each part of the day, and on day 1 she sends you to bed after
  two parties are out, with the evening left.
- **Her week.** Two of her parties are already out. One comes home on day
  2. The other is late, and how that ends is the week's lesson. Nobody dies
  in her week.
- **The crib book.** A small worn book in the drawer under the desk, beside
  the ledgers. Each lesson, done or let go, leaves a page in her hand: her
  saying, and under it the steps with the controls written out. It stays
  when she has gone. Click her and choose **Crib book**, or open it
  from the drawer. Talking to her also offers **The job**: any page, in her
  own words.
- **To start without her.** Set `tutorial=false` under `[game]` in
  `user://settings.cfg` (the setting `game/tutorial`, on by default), or
  start with `godot --path . -- --no-tutorial`. It affects new campaigns
  only. `-- --tutorial` forces it on.

You sit behind the front desk and look out at the guild hall. The hall
takes the top three fifths of the screen: people stand and sit in it, the
quest board hangs on its left wall, and the calendar and the tally slate
hang on the back wall beside the door. Below it, the rest of the screen is
the desk itself, seen from above: the bestiary and the book of perils
between bookends at the far left edge, and along the far edge the things
that have landed on the desk; the morning tray, the slip tray, the spike
and your map nearer you; the files you have put down, resting closed at
the right; the snuffer and the candles at the front left and the stamp
rack at the front right; and a small form while a dispatch or a search
waits. There is no top bar and there are no panels. Nothing in the hall or lying on the desk
carries printed words: resting the pointer on a thing names it (40
characters at most), and clicking it reads it or picks it up. People are
clicked for what you can do with them.

**The picture and the window.** The picture is a stage of 1920 by 1080,
scaled to the window. A window of another shape shows more of the scene
round the stage: a 16:10 window gives its extra height to the hall. The
window opens at the largest of 3840 by 2160, 2560 by 1440, 1920 by 1200
(on a 16:10 screen only), 1920 by 1080 or 1280 by 720 that fits your
screen, title bar and taskbar included, and can be dragged to any size
down to 1280 by 720. F11 switches to full screen and back. The size is
remembered for next time.

**Looking about.** The down arrow looks under the desk: the shelves of
files, the shelf of kits and the stockroom, the drawer of books and stored
loot, the cash box, the coin pouch, the crate, the stamp drawer and the
floor. The up arrow or Esc comes back up to the desk. A click on the board walks up to it, and Esc walks back. The left or
right arrow turns to the hallway of doors; Esc or the down arrow turns
back. The left or right arrow also steps back out, as Esc does: from a
room to the hallway, and from the hallway or the board to the hall. With
a paper open, the arrows only turn its pages. Once you have been in a room, its number key (1 to 8) in the hall
goes straight to that room. Holding Shift makes any move between views a
cut. If someone new comes to the counter while you are looking elsewhere,
a bell rings, and its mark shows until you are back at the hall.

**Leaning in.** Clicking the clerk's map on the desk unfolds it, and you
lean in over the desk: the hall slides up until only a strip of it shows
along the top, the counter, whoever waits there and the door, and the desk
spreads down the rest of the screen, everything on it where it lay, a
little further apart. Nothing calls you back when someone walks up, and no
bell rings at the desk. A click on the map's sheet, Esc, or a click
anywhere off it folds the map and levels the view; a click on someone in
the strip levels the view and then opens their tags. Leaning in and out
take the same short moment each way, and are cuts with Shift held.
**Dispatch** leans you in too, over the job's slip (below): the map and
the kits take the view from it for a while and give it back, and it
levels only once the slip is put back or sealed.

**The lever and the kits.** The brass lever at the desk's right end has
three stops, Desk at the bottom, Reading and Alchemy above, with their keys
D, R and A engraved beside them. Drag the handle to a stop, click the stop,
or press its key: the map folds if it is open, the hatch in the middle of
the desk pushes whatever lies on it off to the sides and opens, you lean
in, and that stop's kit rises through it. Moving from one kit to the other
keeps you leaned in. Desk (D, Esc, or a click on someone in the strip)
sinks the kit, shuts the hatch and levels the view. A stop with a pin in
its notch is not ready yet: the handle stops short, and its hover says why.
Whatever you were doing in a kit is there when it comes up again.

**Reading a piece.** In the reading kit, lay an unread piece on the felt
mat: click the mat with the piece in hand, or with nothing in hand to take
the first unread piece lying at the desk, or pick one in the armoury
ledger with "Read it under the glass", which moves the lever for you.
Click the glass to swing it over the piece and open the reading: that is
the step that takes a part of the day, the first time each day for that
piece. The runes show in the lens as rough shapes. Drag a jar from the
rack onto a rune, or click a rune and then a jar, to lay a measure on it:
the rune glows if it lights, sparks fly if it flares, and the piece cracks
as its condition runs down, shown by the bar along the mat's edge; at
nothing it falls in two. The rune sheet at the right says what the piece
could still be, and makes the call.

**Papers.** Every form, slip, file, book and notice is a paper with pages
of a fixed size. Nothing scrolls, and nothing dims the screen behind a
paper. When there is more than fits on a page, the bottom right corner is
turned up: click it to turn the page, and click the bottom left corner to
turn back. With the pointer over the paper, the right arrow or Page Down
turns on and the left arrow or Page Up turns back; with the pointer over
no paper, the keys turn the paper lying on top. "2 of 3" in small print
between the corners says where you are. A book lies open at two facing
pages. A paper's foot, with its stamp boxes, fee lines, totals and the
words you can click, is printed on every page, so the seal is in reach
whatever page shows. Drag a paper to move it: it stays where you let go,
and moving it never puts it away. To put a paper down, click
outside it (a paper that belongs to a dealing stays while you click
elsewhere), or press Esc, which puts down the paper on top.

**Filling in a form.** There are no drop-down lists, tick lists or text
boxes: a form is filled in with ink, in the clerk's own handwriting.
- Where choices are printed in a row or a column, click one to ring it.
  Clicking another moves the ring. A choice printed faint cannot be
  ringed.
- A printed square is ticked with a click; another click crosses the tick
  out.
- A printed row of amounts works like choices: ring one.
- A printed line is a blank. Click it and type: letters write, Backspace
  rubs out, and Enter or a click elsewhere finishes. The notes page in a
  file is ruled the same way; there Enter starts a new line, and Esc or a
  click elsewhere finishes.
- A stamp box is a printed box with its label under it ("Guild seal",
  "Rank", "Missing"). Carry a stamp from the rack and press it there.
  When a box is not ready, the reason is printed faintly beside it.
- Words in black ink at a paper's foot, such as **Offer the job** or
  **File it**, are clicked, and are free.

**Talking.** Talk is face to face. Whoever you deal with walks to the
middle of the counter, and the screen turns to them: this is the talk
view.
- They stand on the left half, close, behind the counter. One person
  stands in the middle. Of several (a party, those called over, a pair
  overheard), whoever spoke last stands in the middle at full size and
  the rest are busts along the counter; when someone else speaks, the two
  swap places. Click anyone there for their tags.
- What is said rises above them in a column of bubbles, the newest at the
  bottom. Their bubbles lean left, with a tail pointing at whoever spoke
  (and their name, when several are there); yours lean right, in tan.
  Narration is a line of faint italic print with no bubble. A bubble
  pushed off the top is gone from the screen, and is still on the
  transcript. Click one of their bubbles to remember what you know about
  it, on a note laid over the paper.
- On the right half is the desk. At its right lies the question sheet:
  the person's name at its head, the topics you can raise printed under
  their headings, older quests and people on its next page, and at its
  foot, in your own hand, the other things you can say (an answer, an
  offer, a goodbye). Click a line to say it. Number keys 1 to 9 pick the
  lines on the page showing, in reading order, though no numbers are
  printed. A topic printed faint cannot be raised now.
- The brass dial at the head of the sheet sets how you ask: **Warm**,
  **Businesslike** or **Pressing**. A click turns it on to the next mark,
  a right click turns it back, and a mark can be clicked too. The wording
  of each topic changes at once to match, and the dial stays where you
  left it between conversations.
- Tab, or the turned corner at the sheet's top left, turns the sheet
  over. Its back is the transcript: every line said in this dealing,
  theirs in print and yours in your own hand, opened at its newest page.
  Clicking one of their lines there remembers what you know about it too.
  Tab turns it back.
- The dealing's paper (the posting form, the sign-up form, the debrief
  sheet, the bill of sale, the dispatch form or the search order) lies
  beside the sheet, at the left of the desk. A file opened from the
  person's tags lies on top of it, a little down and to the right, with
  the first paper's edge still showing.
- Esc says goodbye if a goodbye can be said. Otherwise it puts the
  dealing aside: they go back to wait, and you can take it up again
  later, with its last lines shown afresh. Putting down the dealing's
  paper puts the dealing aside too. When a talk ends, their last words
  stay a moment and the screen turns back to where you were.

**In a room**, talk happens where the person stands: the left half of the
talk view is the room itself, there is no desk, and the question sheet
and its dial are on a clipboard at the right. An exam, a test, a drill or
a reading keeps its own scene in its room, with its moves printed on an
exam sheet at the right.

**Things in hand.** What you carry is drawn small beside the pointer and
goes with you from view to view: a slip or a thing in each hand, or the
crate in both. The thing taken last is the one used next. A right click
puts it back where it came from. A stamp you have picked up follows the
pointer in the same way, and a right click or Esc puts it back.

**When something is refused**, whoever refuses says so in a bubble, or
the reason is printed faintly on the paper concerned. With nobody to say
it, the clerk says it in a tan bubble at the right edge, above the stamp
rack; it goes after a few seconds, or when clicked.

| Area | What it shows | What you can do |
| --- | --- | --- |
| The hall | Every adventurer in town, at the tables or by the walls. Who sits with whom follows who likes whom, and changes as feelings do; someone with nobody they care to sit with stands by the walls. Talk at a table is heard by itself while you look at the hall: the words rise in bubbles over whoever says them, one table after another. Afterwards a small "..." over the table plays it again. Hurt ones wear a plaster and a bandaged arm; badly hurt ones a head bandage and a sling. A condition you know of can show its own way: a bandaged arm, a head bandage, a sling, a crutch, an eyepatch, or a pinned-up sleeve. A name shows only while the pointer is over someone, or while their tags are open; their class, rank, condition and how tired they look are in their file | Click someone for their tags: **Talk** calls them over to the counter, and the screen turns to them; **File** opens their file (the view tilts down under the desk, pulls their folder, and tilts back); **Send to...**, for anyone free, lays the chit that sends them to a room. With a dispatch form or a search order waiting, **Call over** brings them to the counter for it, and **Send back** returns them. Click a "..." to **listen in**: the exchange plays in small bubbles over the table. Click one of those bubbles, or the "..." again while they show, to open it in the talk view: those talking stand as busts, and the sheet shows only the transcript, where clicking a line recalls what you know about it. **Esc** goes back |
| The counter, along the bottom of the hall | Kit a returning party has brought back, at its left end. The talking spot in the middle, where whoever you deal with walks to before the screen turns to them. Either side of it, those waiting: a party back from a quest, up close under a bubble; clients waiting to be seen, applicants who want to sign up, anyone asking for work (or to go out with someone next time, or not to), anyone wanting a word or come to say goodbye, and any tradesperson. Someone with something on their mind comes to the counter in the morning to wait for a word. A small word over each of them says why they are there ("Wants work", "Has come to say goodbye"), or their mood once seen, or how warmly a tradesperson greets you | Click **Debrief** in a party's bubble. Click anyone else for their tags: **See client** (or **Carry on**) and **Turn away**; **See applicant** and **Turn away**; **Answer** or **Hear them out**, and **File**; **Trade** and **Send away**. Click a thing on the counter to pick it up |
| The quest board, on the hall's left wall | From the desk it is too small to read: each slip pinned on it is a fleck of colour, grey once lapsed. Click it to walk up to the board: a cork board with your slips where you pinned them, overlapping, each shown small with its title, its fee in full, when it is due in words ("12 days left", red with three days or fewer) and your rating stamped in red, with "debriefed" beside the stamp once a debrief has told you something, and "lapsed day 9" on a grey one; a corner for notices such as the examiner's visit; a tin of pins and a basket | With a slip in hand, click the cork to pin it there. Drag a slip to move it (it goes on top); right click to send it to the back; click its pin to change the colour. Click a slip to pick it up and read it in full: one sheet of two sides. On the front, its title and your rating, the fee, when it is due, the party it takes, what the job needs line by line (each with its tag's mark and what a shortfall risks) with a key to the rules, and the trip; turn it over at the folded corner for the client's own words, what you noted at the counter, and their rating beside yours. What a debrief has shown is in amber beside what it corrects. Its tags open beside it: **Take down** or **Dispatch**; a lapsed slip, grey, goes **Into the basket**. Click a notice to read it. **Esc** walks back to the desk |
| The calendar and the tally slate, on the hall's back wall | The calendar: a mark for each day of the month, with the days gone crossed off, today in red, and the visiting examiner's days ringed in red while her visit is announced. The slate: a chalk mark for each quest completed this week. Neither carries words | Click the calendar to read it: the day and the week, the examiner's days and when nominations close, and a line for each exam held in the guild today, saying who sits it and in which room. Click the slate for the week's figures against the quota |
| The desk, below the hall | Seen from above, wood from edge to edge. At the far edge, the bestiary and the book of perils between two bookends, and after them the back band, where goods from a signed bill and loot bought at a debrief land, one beside the next, piling at the right end once the band is full. Nearer you, the morning tray, with a paper for each notice waiting and the last week's and month's summaries to read again; the slip tray, with the slips you have posted and not pinned, each a small paper showing its rating stamp; the spike, with this week's filed slips; and the clerk's map, small. At the right, up to four files you have put down, each resting closed with its sheet card on the front: name, class and rank, and the skills, proven in print and claimed in the clerk's hand. At the right end, the lever, with its three stops: Desk, Reading and Alchemy. In the middle, the hatch, shut. At the front left the snuffer, and a candle for each part of the day (morning, afternoon, evening), lit while it is left, which burns down when a party is sent out; its tooltip names the part of the day. In the evening the candlelight warms the room and the shadows lengthen away from the flames. At the front right the stamp rack. A small form, while a search order waits for people to be called over. While you build a party, the job's slip in the middle, the party's files two each side of it, and the pieces and cards laid on it for their kit. A slip you have just posted lies loose in the back band until you lay it in the tray. Every thing on the desk casts a small shadow and lifts a little while held. A book taken from the bookends or from the drawer lies open here | **End Day**: the snuffer at the end of the candles, or the bed in your room. Click a book in the bookends to open it. Click the morning tray to read what is in it. Click a slip in the slip tray, or lying loose, to read it in full, with **Take in hand** or **Dispatch**; click the tray with a slip in hand to lay it down, and drag a loose slip into the tray to put it there. With a job's slip out, drag a resting file's folder beside it to put them in the party, and away to take them out; drag a piece, or a line of the armoury ledger, onto it for their kit; click **Call them over** to go to the counter with them (with nobody beside it, to the roster there), or **Put it back**. Click the spike to fan its slips out. Click the map to unfold it over the desk and lean in (see Leaning in), and tick or cross the boxes beside it to show or hide its layers and how far back its markers go; folded, it lies small again as ticked. Click a resting file to lift it open. Click a thing to pick it up, or drag it: let go, it slides on with the speed you gave it, pushes other things aside and stops against the trays and the edges; pushed over the front edge it falls to the floor under the desk. With a thing in hand, click the desk to put it down there. Click the waiting search order to take it up again. Drag the lever's handle to a stop, click the stop, or press **D**, **R** or **A** to bring up that stop's kit (see The lever and the kits) |
| The reading kit, the lever at **Reading** | Leaned in over the open hatch: the book of enchantments lying closed in its place at the left, the felt mat with the piece on it and the condition bar along its edge, the glass parked beside it or, once open, the lens over it with the strip of runes, the rack of seven jars below, each as full as the measures in store, and the rune sheet at the right | Click the mat to lay an unread piece on it. Click the glass to open the reading. Drag a jar onto a rune, or click a rune and then a jar, to test it. Pick the call's rows on the rune sheet and **Make the call**. **D** or **Esc** for the desk; **A** for the alchemy kit, once there is one |
| The alchemy kit, the lever at **Alchemy** | Leaned in over the open hatch: the book of enchantments at the left; the mortar, kettle, still and crucible on a bench board, each with a place for each material it takes and below it a dish, with a heap of what it has made for each aspect; the rack of jars below the bench, the reagents on one shelf and the healing and other items on the next, each as full as the stores hold of it; the tray of the materials in the stores at the right, and a note under it | Drag a material from the tray to a tool, or click it and then the tool. Click a material in a tool to take it out. Click a full tool to work it, and a jar to make what it holds. An empty tool, or a jar you cannot make yet, turns the book to its page |
| The stamp rack, at the front right of the desk | The guild seal, the seven rank stamps F to S, and the ink pad, which looks dry to the dispatch form's seal once no part of the day is left. It is in reach at the desk, in a talk and in every room | Click a stamp to pick it up; it follows the pointer. Click on a paper to press it; a right click or Esc puts it back |
| Under the desk, **down arrow** from the hall | The underside of the desk along the top. At the left, a folder for every file you keep, on three shelves: **On the roster**, **Away** and **Closed** (anyone gone, retired or known dead). More folders than a shelf has room for stand closer together, overlapping; a file resting on the desk leaves its place faint. At the right, the shelf of kits (the reading kit, the book of enchantments and the alchemy kit) and below it the stockroom, where the reagents in store stand. Below the files: the drawer of books, with the tracking book (it wears a red ribbon while any party is overdue or missing), the day book and the stock ledger, and after them the room for stored loot; the cash box; the coin pouch; the crate beside the drawer; and the small stamp drawer. On the floor, anything that fell off the desk. None of them shows a figure until it is opened | Click a folder to pull it: the view comes back up with the file open. Drag a folder along its shelf to put it where you like. Click a book to open it on the desk. With a thing in hand, click the drawer's loot room to store it there: it is still at the desk to the guild's books, out of the way. Click a stored thing to take it up again. Click a thing on the floor to put it back on the desk. Click the crate to carry everything on the desk, the counter and the floor in it, in both hands (stored loot stays in the drawer); click it again to put it back. Click the cash box for the desk budget and what came in and went out this week. Click the coin pouch for your own purse and the commission earned this week. Click the stamp drawer to pull it out and pick up the **Missing** or **Deceased** stamp. **Up arrow** or **Esc** to go back |
| The hallway, left or right arrow from the hall | Four doors on the left (Armoury, Cellar, Testing Room, Training Yard), three and a window on the right (Magic Room, Infirmary, the guild master's office), and the stairs to your room at the end, each with its sign. A door's sign also says, under its name, what anyone passing would notice today: "Exam in progress", a lamp lit outside the Infirmary while a bed is taken, sounds from the yard, the visiting examiner in the Testing Room. A party sent out walks through on its way to fetch its kit | Click a door to walk to it and go in. Every room opens; the office says "Not to be disturbed", and the stairs lead up to your room. **Esc** or the **down arrow** turns back to the hall |
| The Training Yard, the Magic Room and the Testing Room | Jory Brask, Mirabel Lune and Hugh Tallis (or Thava Sorn during her visit), and whoever spends the day there, each with a word under them for what they are doing. A spot for each fixture the room could have, marked with its name | Walking in looks in, for free: what you see goes into their files. Click someone for the hall's tags. **Talk** happens where they stand: the screen turns to them against the room, with the question sheet on a clipboard. **Come to the desk** brings them up the hallway to the counter. Click a fixture's spot for its order, which gives its price, and seal it to buy it |
| The Infirmary | Its beds, with the name of whoever lies in each, and Sister Thole at her table. What is on file for them is on the papers, not on a hover | Click a bed for **Assess**, **Treat** and **Sign fit** (each lays the orders at the bedside, for the seal), **Send home**, **Fit limb** (once the limb lies on her table) and **Sit with**, which talks with them at the bedside. Click her for her order book: everyone in her beds, everyone she is keeping back at home, anyone else with something on file, and the assessment order for anyone in town |
| The Armoury and the Cellar | Everything the guild keeps there, each thing in a slot: shelves, a weapon rack, pegs and a table in the Armoury; barrels, crates, hooks and a bench in the Cellar. Each spot has a brass plate for a label. Something lent out leaves a faint outline where it was kept. More things than slots: a bar at the side shows further bays. Hover over a thing for its name; the stock ledger says the rest | Click a thing to pick it up, and an empty slot to put down what you hold (or the next thing out of the crate); or drag a thing from slot to slot. Click a plate and type to write on it, up to 24 characters. Carrying the crate, **Put the rest on the table** empties it, each thing back in its old slot if that is free. **Esc** to the hallway |
| Your room, up the stairs | A bed, a strongbox by the door, a window showing the season, a shelf for letters (empty: nothing sends any yet), a paper on the door saying what is owed for room and board and when, and six marked spots on the floor and walls, with each furnishing where you put it | Click the bed: **Turn in** ends the day and the morning starts at the desk; **Not yet** stays. Click the strongbox for your purse, what is due and when, and any arrears, with **Pay**, which is free. With a furnishing in hand, click a spot to put it down; click one standing on a spot to pick it up again. **Esc** to the hallway |
| The talk view, while you deal with someone | Them on the left half, with what is said in a column of bubbles above them. On the right half, the desk, with the question sheet and the dealing's paper; in a room, the room and a clipboard (see **Talking**, above). At the desk, the bestiary and the book of perils lie closed along the bottom edge, once you have them | Click a line on the sheet, or press its number key, to say it. Click a book along the bottom edge to open it beside the papers, and click it again, or press **Esc**, to close it; one is open at a time. Click the dial to change how you ask. **Tab** turns the sheet over to the transcript. Click one of their bubbles or lines to remember what you know about it. **Esc** says goodbye, or puts a client, applicant, party or tradesperson aside to wait |
| Tracking book, from the drawer under the desk | Parties away: who, which quest, the day they left, the day they are expected back, and Away, Overdue, or Missing. Any news brought back about them, and anyone you sent after them. Anyone sitting an exam with the visiting examiner, at the quarry, with the day they are back. The marks pressed on each entry | **Send after them**: the book is put away and a search order waits for people to be called over. Press the **Missing** stamp on an overdue party's entry, then the **Deceased** stamp; both are in the stamp drawer under the desk |
| Day book, from the drawer under the desk | What happened today, down the left page and then the right, opened at its newest lines | Turn its pages |
| Stock ledger, from the drawer under the desk | Everything the guild owns, its state, and where it is: the room it lies in, or the party it is out with | Turn its pages |

Tags open beside the person, with no numbers printed: the number keys
still pick one, in order, and Esc or a click anywhere else closes them.
Every tag is free.

The hall is alive but never tells you anything the paperwork does not.
People breathe and blink, the fire burns, and the cat sleeps by the hearth.
Clients walk in each morning and wait at the counter until you have dealt
with them. A party you send out walks to the door; one coming back walks in
to the counter. Ending the day brings a quick dusk over the hall.

There are no red buttons. What is stamped is done with a stamp: pick up the
guild seal from the rack and press it on the paper, in the printed box
where it is expected, and it posts, signs, sends or orders. A paper with
one seal action takes the seal anywhere on it; a paper with two has a box
for each, and the press counts for the box it lands in. Each press of the
seal that sends a party out uses a part of the day; with none left the ink
pad is dry for a dispatch, and the seal leaves only a faint ring. Every
other press is free. A rank stamp, pressed on a form or a file, puts
that rank on it for free. A stamp pressed where nothing takes it makes a
dull thud and does nothing. The mark stays where you pressed it, on the
page you pressed it on, and on a file or a tracking book entry it is still
there next time. Words to click on a paper are free, in black ink.

1. Now and then someone walks in to sign up with the guild. Tamsin Ferrow is
   the first, on day 1; eleven more follow over the first two months. They
   wait at the counter, in the kit of the class they say they are. Click one
   and choose **See applicant**: they step up to the counter, the screen
   turns to them, and the sign-up form lies on the desk beside the question
   sheet.
   - They tell you who they are, the class they say suits them, and the rank
     they put themselves at. That goes on the sign-up form.
   - Ask what work they have done, why they want the guild, and whether there
     is work they will not take. Their answers go in the form's notes, in their
     own words. Some are honest. Some are not.
   - Ring a **Class on file** on the form, and press a rank stamp anywhere on
     it for the **Rank**. They react to both.
     The class need not be the one they claim: people misjudge themselves, and
     someone filed in a class that does not suit them does a little worse on
     every quest.
   - Rate them below their claim and you can explain why. Some take that better.
   - The guild seal in **The Mark**'s box (5 copper from the desk, and a time
     slot) has them sit the F exam there and then, and you run it (see exams,
     step 12). The result
     goes on the form. Signed at F after passing it, their F is certified;
     at any other rank, the rank on file is unexamined.
   - The seal in the **Sign** box signs them. Their file starts with what is
     on the form, and they
     walk into the hall, ready to be sent out. **Turn away** sends them off for
     good, and so does keeping them waiting too long.
2. Each morning one or two clients come in and wait at the counter. Click one
   and choose **See client**: they step up to the counter, the screen turns
   to them, and they tell you what they want. The basics (distance, work,
   deadline, what it involves, and their own guess at the rank) go straight
   onto the posting form on the desk. Ask from the question sheet.
   - Ask questions if you like: how many hands it will take, whether anyone
     has tried it, and whether there is anything else you ought to know. What
     they say goes into the form's notes in their own words. They can be wrong.
   - Press a rank stamp on the form for the **Rank**, and ring a recommended
     **Party** size. Rate it above
     their estimate and they will pay more, but they argue; rate it below and
     the price drops.
   - Say "Let's talk about the fee." They name a figure. Push for more, or agree.
     The fee line waits until a rank is stamped: settling the fee fixes the
     rank, so the rank comes first.
   - Every question and every push tries their patience. Face to face it
     shows only in what they say; once you have seen them, a mood word
     (Patient, Restless, Losing patience) stands over them while they wait
     at the counter. Run it out and they walk out.
   - When the form has a rank, a party size and an agreed fee, press the
     guild seal on it to **post** it. The form folds into a slip in the slip
     tray on the desk. Click the slip and choose **Take in
     hand**, click the board in the hall to walk up to it, and click the
     cork where you want it pinned. Adventurers only ask for what is on the
     board.
     **Esc** puts the client aside to wait; **Turn away**, on their tags in
     the hall, sends them off for free.
   - Number keys 1 to 9 pick the lines on the question sheet, but never
     while you are writing in a file's notes or in a blank.
3. Click a slip, on the board, in the slip tray or lying on the desk, and
   choose **Dispatch**: you lean in over the desk, and the job's slip lies
   in the middle of it, its front as the slip read in full has it (the
   title and rating, the fee, when it is due and the party, and with the
   dispatch puzzle on its lines, each with its mark). Once you have leaned
   in, a brass gauge rises out of the desk's back edge behind the slip.
   Its needle stands over a band from red at the left to green at the
   right at how much of what the job asks the row meets, and a window for
   each line shows that line met (green), short (yellow, a pip for each
   level short), nobody's (red), its level not given (grey) or not yet
   written (cream), hatched where it rests on someone's word alone. Hover
   over a window or the dial for it in words. The gauge sinks for the map
   or a kit and before the view levels. Under the lines you write the party as
   their folders go down ("Bryn Ashdown, hurt" for someone on file as
   hurt) and the kit as each piece is dropped; the client's own words are
   on its back. Build the party there. A click on someone in the strip
   lays their file in the row's first free place; a click on anything else
   in the hall says "Put the slip back first.". The map and the lever's
   kits take the view and give it back to the slip; going under the desk
   or to the counter levels the view, and coming back leans you in again.
   Lift a file from the shelf under the desk, put
   it down on the desk, and drag its folder beside the slip: two places
   each side of it, the folder snapping into the nearest. Only your drop
   counts; a folder the desk's motion nudges there does not join. Drag a
   folder away and they leave the party. With the party kit on, drag a
   piece lying on the desk, or a line of the armoury ledger (which lays a
   card for it), onto the slip to send it with the party, one piece for
   each person at most; drag it off the slip to take it back. Then click
   **Call them over**: the screen turns to the counter, with the dispatch
   form, what the slip says copied at its head, the kit ticked as on the
   slip, and the roster on a clipboard beside it. With nobody beside the
   slip, it takes you to the counter all the same, to call them over from
   the roster; a chartered party is called over from the slip in one
   click. Tick a name on the
   roster to call someone else over, and their folder joins the row in the
   first free place (left of the slip, then right, then the outer two);
   cross the tick out to send them back, and their file goes back on the
   shelf. Esc steps back to the desk, where the slip waits with the row;
   at the desk it folds the map or sends the lever to Desk first;
   **Put it back** on the slip puts it back in the slip tray and the form
   away, and those called over go back. **Call over** on
   someone's tags in the hall works too. Once the seal lands, the party
   leave at once, their folders go back on the shelf and the cards go. Up
   to four stand at the counter and are written on the form (**Send back**
   on their tag returns them). Under each name the armoury's kit is
   printed: ring one piece of gear or a consumable at most. Gear is lent and comes back with the party;
   a consumable is used up. The form gives no advice, though it warns in red
   ink when the party at the counter would break a promise, and you can
   still seal it. Click **Offer the job**: each answers in turn,
   in a bubble, and a tick or a cross goes by their name. Asking is free, and
   the same question gets the same answer all day. Change who is at the
   counter, or the kit, and the marks are cleared: ask again. Once every
   name has a tick, press the guild seal on the form to send them; they walk
   out by the front door. Who you send together matters: some people work
   well together and some do not, and each person's talents and temperament
   play their part. Someone in low spirits, facing a job they dread, sent far
   above their rank without the nerve for it, made to go with someone they
   hold a grudge against or without their spouse, or grieving, says no.
   Someone who cannot go out at all (a known injury that bars it, a bed in
   the Infirmary, a test booked) is greyed on the form with the reason, and
   is not asked. Someone Sister Thole is keeping back shows her note, with
   a fitness slip beside them: the seal on it signs them fit over her
   advice before you ask (see the infirmary, below). Esc at the desk, with
   the slip waiting, does as **Put it back** does.
   - Some mornings someone from the hall comes to the desk asking for work,
     sometimes for a particular quest; then they go to the board first and
     take its slip down to bring it to you. Click them and choose **Answer**:
     they step up and ask, and you answer from the question sheet. Say no,
     and they pin the slip back where it was. Say yes and the dispatch
     form opens with them already at the counter: they asked for it, so they
     agree without being asked. Or say no with
     a reason, or without one. Most people take a reason better, and nobody
     likes being left without an answer all day.
4. When a party comes back it waits at the counter. Click **Debrief** in its
   bubble, or anywhere on its card: the debrief opens at once, and costs
   none of the day. They step up to the counter and the
   screen turns to them: whoever speaks stands in the middle, and the others
   are busts beside them. Each answer comes in a bubble from whoever gives
   it, with their name on it.
   They give you the gist: who died, first, then how it went, who is hurt,
   and the pay. In between, the one telling it goes through the job line by
   line, out, at the job and home: who covered each, the piece that helped,
   the line they only just got through and the one that cost them. Each
   skill they saw at work goes on that person's file as proven, and the slip
   shows the job as they found it, every line at its true level. Injuries are told by name and place, such as cracked ribs (torso),
   but only what each of them owns up to: the brave and the ambitious keep a
   wound quiet if it does not hurt too much, and nobody mentions nightmares
   at a debrief. Survivors split the client's payment, less the guild's fee,
   and anyone with something to say says it. Then ask them what you want to
   know, from the question sheet; the debrief sheet, on the desk beside it,
   fills in as they answer. Every
   question is free, and each is asked once.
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
   - **What they brought back**: on a loose sheet of its own beside the
     debrief sheet, the bill of materials: where it came from and what
     state it is in, as they tell it. Tick the pieces you want and ask their price. Then
     haggle, Potion Craft style. Each round, make your case in words; how it
     lands with them sets the zones on the bar. A needle sweeps across the
     bar, faster each round. Click it, or press Space, to stop it: the narrow
     red zone takes the most off, the wide amber ones a little, and a miss
     tries their temper. Run it
     out and they go back to their first price. Shake on the price, or let it
     go. **Buy it** buys what is ticked at the price as it stands. A hard
     bargain costs the seller some goodwill; turning them down disappoints them.
   - **File it** when you are done. Anything unsold goes elsewhere, and so
     does anything still on offer when the day ends.
5. Click anyone in the hall and choose **File** to open their file. It is
   pages in a folder, each part starting a page of its own: who they are,
   with their likeness and who they keep company with; their record of
   past quests; their health; their kit and reports; the orders that can
   be sealed; and your own notes, a ruled page you write on. Files of
   people away or gone are on the shelves under the desk.
   Choose **Talk** to call them over to the counter; talking costs nothing,
   and their file, opened from their tags during the talk, lies on the desk
   beside the question sheet. Pick a topic: how they are
   keeping, their past, what work suits them, a quest you sent them on, or
   someone you have seen them work with or heard them name. Topics sit under
   their headings; older quests and people are on the sheet's next page. The
   dial at the head of the sheet sets how you ask (**Warm**, **Businesslike**,
   **Pressing**), and it stays until you turn it. How they take it
   depends on who they are. Someone with something on their mind comes to
   the counter in the morning, with "Something on their mind" over their
   head, and opens with it. Each
   person has only so much patience for talk in a day; when it runs out they
   excuse themselves, at no cost. Click one of their bubbles, or one of
   their lines on the transcript, to remember what
   you know about it: what they said before, the debrief, what you saw. The
   rank on file says whether an exam certified it, when, and who signed it,
   and the Exams section lists every exam they have sat. People grow with
   experience, so a certified rank can fall behind; only another exam changes
   it. The file lets you re-file someone in another class for free, by
   ringing it, and
   re-rate them with a rank stamp while their rank is unexamined, and lists
   the kit they carry.
   Their health shows what is on file: each condition you know of, a word for
   how tired they look (Rested, Tired, Worn out, Exhausted), whether Sister
   Thole is keeping them back, and her reports. How
   they say they are keeping shows their spirits, unless they are the sort
   who hides them. Anyone sending pay home can ask the guild to carry it, once
   a month, for 5 copper from the desk. Some carry kit that holds them back;
   say so in a chat, and if they are willing the guild sees to it, sometimes
   at a cost to the desk.
   Each of the cast has a story. As it unfolds, they come to the desk wanting
   a word (they wait at the counter, and the word over their head says so),
   or a notice tells
   you what happened. Hear them out at the counter. What you say, and
   how they stand with the guild when the moment comes, decides how their
   story goes, and whether they stay.
6. A party that is late shows as Overdue. From 4 days overdue, each day it
   draws a complaint until you mark it missing: fetch the **Missing** stamp
   from the stamp drawer under the desk and press it on the party's entry in
   the tracking book, which is kept in the drawer of books beside it and
   opens on the desk. Fetching it is the confirmation. A missing party
   can be marked dead with the **Deceased** stamp, which takes its members
   off the roster. The Missing mark and the Deceased box have their own
   places on the entry. An entry stamped Deceased stays in the book for the
   rest of the day, struck through, and says so if a rescue or a runner is
   still out for them. A book opened from under the desk goes back there
   when you close it. If they walk back in,
   the desk owes them back pay.
7. **Send after them** on any party in the tracking book, at any time. The
   book is put away, the view comes back to the hall, and a search order
   waits on the desk; call the runner or the rescue party over to the
   counter as for a dispatch, and press the seal in the news box or the
   rescue box. Searchers are not asked. One
   runner goes for news and comes back with what they saw, which is written
   into the book. A rescue of one to four goes in to bring them home: if it
   gets there in time and gets through, it saves everyone who would have
   died. Late, it finds the dead; too weak, it can come to grief itself. A
   party the news says is lost can be marked dead straight away.
8. Most mornings a tradesperson comes in and waits at the counter all day.
   Click them and choose **Trade**: they step up, the screen turns to them, and
   three loose sheets lie on the desk: the bill of sale, **Their wares**
   under it, and **The guild's, to sell** under the question sheet. Tick
   their wares to buy and anything of the guild's they would buy from you:
   each tick writes a line on the bill. Check the totals there and press the
   guild seal on the bill to sign it; the bill then lists what changed hands
   under "Signed today". Prices follow how they feel about the guild, which shows only in
   how they greet you (Warm, Friendly, Cool, Wary). Once something is ticked
   you can ask them to do better, once a visit, and haggle over the bill on
   the same bar as for loot: what you win comes off what you pay and onto
   what you are paid. Each of them haggles their own way, soft on some cases
   and hard on others, and gives more to a guild they like. Every bill warms
   them, a hard bargain less so; leaving them waiting all day, sending them
   away with nothing, or haggling until they lose patience, cools them. A bill
   that sells something pays your commission. Worn goods fetch less. The stock
   ledger, in the drawer under the desk, lists everything the guild owns, its
   state, and where it is.
   What you buy lands on the desk: carry it to the Armoury or the Cellar
   and put it where you like. A tradesperson takes what they buy from wherever it
   lies, and a party takes its kit the same way, so where a thing is kept is
   only looks.
9. Posting, signing up, dispatching, debriefing, ordering an exam,
   nominating or petitioning for the visiting examiner, signing a bill,
   sending someone after a party, marking missing or dead, and an
   assessment, a treatment or a signature in the infirmary are stamped:
   the guild seal (or the Missing or Deceased stamp) pressed on the paper.
   The day has three parts, morning, afternoon and evening, a candle each.
   Sending a party out uses one and burns its candle down; every other
   stamp is free. Once the three are spent the ink pad is dry for a
   dispatch until you end the day with the snuffer, or by going to bed in
   your room (item 18). End the day whenever you like.
10. After the last day of each week a summary of the week appears, and after
   the last day of each month, the month's. The campaign lasts seven months
   (`calendar.months_in_campaign`), long enough for The Drive's night on
   day 164 and the weeks after it; after its last day the campaign summary
   follows. The morning tray keeps the last week's and month's summaries to
   read again, and once the campaign is over, its summary.
11. The Infirmary is a room off the hallway (key 6 in the hall once you have
   been): four beds with whoever is in them, and Sister Thole at her table.
   Click a bed for the bedside tags, or her for her order book, which lists
   who is in her beds, who she is keeping back at home, and anyone else with
   something on file.
   - On the **assessment order**, ring who it is for and what she should
     look for, and seal it (5 copper). She examines
     them: her report
     says what is wrong, and catches what they kept quiet, except from a
     practised liar who is not in pain, whom she catches on a second look.
     She will not name a hurt of the mind: she writes "low spirits; rest and
     broth" unless you ask her to look for hurts of the mind. Magical
     conditions she notes only as "cold to the touch, not mine".
   - Once she has found something that has to heal, she keeps them back and
     signs them fit two days after it heals (three after anything serious).
     The seal on a **fitness slip**, marked "Against advice", sends them out
     sooner, over her advice. It goes
     on record. If the quest fails, they and their party take it hard, the
     injury gets worse, and she loses faith in you.
   - Each condition lists a treatment order for what treats it: bed rest, nursing care
     (10 copper), temple healing (by severity) and surgery (80 copper), and
     a bed is 2 copper a night. With no bed free, rest happens at home at half
     the speed. The desk pays for what a guild quest did; they pay for the
     rest from their own coin, and may refuse. **Send home** frees a bed.
   - **Sit with** is free, once a day: it eases a hurt of the mind a step,
     and you talk with them at the bedside. A fitted hand, hook or leg from
     the blacksmith gives back half of what a lost hand, foot or leg took;
     carry it from the desk and put it down on her table first.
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
   - The seal on the **exam order** in someone's file orders it (paid from the desk: 5, 10
     and 20 copper for F, E and D). You run and sign the exams your rank
     allows (F at first); above that, Hugh Tallis runs it and signs it.
     Either way it is played in its room: F in the Testing Room, E in the
     Cellar, D in the yard. The candidate stands in front and the proctor
     speaks in bubbles; the rounds as they go, won or lost, any harm, where
     the exam has got to and the proctor's word are chalked on a slate. No
     chances show. Each room takes a few bookings a day, and the other desks
     take some: a room with none left is "booked for today".
   - The moves are printed on an exam sheet at the right of the room (keys
     1 to 9 pick them in order, and every move is free). In an exam you
     run: **Next round**, **One more round** at the end
     of a part (up to two in an exam: a won round lifts the result, a lost
     one can hurt them), and **Call it**. Watching Hugh's, **Watch** lets him
     decide. You may **Call it** in any exam held in the guild, whoever runs
     it; someone who wanted to go on takes that hard, and Jory Brask minds
     you calling a bout he would have let run. A candidate short of courage
     may ask to stop, or refuse another round.
   - The result is stamped on the paper with the report: a clear pass, pass
     or narrow pass certifies the rank; a fail, or a clear fail, means 28
     days before they may sit it again, and failing a re-examination lowers
     the certified rank by one. **Step away** leaves it open; walking back
     into its room goes back to it, and whoever runs it finishes it tonight. Anyone
     hurt goes straight to the infirmary, and an exam can kill.
   - Ambitious adventurers come to the desk asking to sit their next exam,
     at their own cost, harm included. Saying yes opens it.
   - The visiting examiner, Thava Sorn, comes twice in the campaign: days 78
     to 84 and days 120 to 126 (`examiner.visit_end_days`; with that list
     empty, the last seven days of every third month). A notice says so four
     weeks ahead, and the
     calendar rings her days in red. Until the day before she comes, the seal
     on the **nomination** in a file puts someone forward for C, B or A;
     someone certified A can be petitioned for S, with the seal on the
     **petition**. When nominations close she posts a seat list:
     three a day by seniority, with the other desks' nominees, and an A or S
     exam alone on its day. Those not seated wait for her next visit.
   - On their day, your candidates leave for the quarry; the tracking book
     shows them there. You cannot play her exams. They come home with her
     report as a notice. **Argue it** in their file tells her she was wrong,
     once; it never changes her result, and costs her trust in you.

13. Attribute tests read what someone is made of, in words. **Send to...**
   on anyone free lays a chit, a half sheet whose pages list what they can
   be sent for, each to be ringed. Among them are the tests that suit them,
   by attribute, each with its cost and time: Strength (the Lift, the Rope, the
   Wall), Dexterity (the Bags, the Pin Board, the Lockbox) and Constitution
   (the Short Run, the Long March, the Cold Night) in the yard with Jory
   Brask; Intelligence (the Paper, the Oral, the Puzzle Box), Wisdom (the
   Watch, the Staged Lie, the Sand Tray) and Charisma (the Angry Client, the
   Panel) in the Testing Room with Hugh Tallis; and the Market Errand, which
   Hugh plays out in the market and reports. The seal sends them, if they
   will go; the desk pays, and the test opens in its room.
   - On the exam sheet: **Push** tries the next step up a ladder (Below average
     or better, Average or better, and so on to Legendary), **Hold** tries
     the same step again to settle it, **Change tack** moves to another test
     of the same attribute in the same room (the reading widens by a band),
     **Ask** puts a question in the Oral, the Panel and the Angry Client, and
     **Stop here** ends it. The proctor says what they would do in a bubble:
     Jory lets a brave fighter go on and stops a caster early; Hugh asks
     again when the answer is not yet clear. A proctor's skill at a test sets
     how much luck is in each step.
   - Pushing past what someone has in them can hurt them (a strain on the
     Lift, a fall from the Wall, a fever after the Cold Night) or, in a mind
     test, distress them, which ends it. Tests never kill. Jory stops a
     fighter at hurt, but a brave one only when badly hurt.
   - The reading is a word band, from Feeble to Legendary, or "at least Good"
     if you stopped before a step failed. Anything that pulled it carries a
     reason: Hugh reads a smooth talker a band low on Charisma and tidy
     answers a band high on the Paper and the Oral; Jory reads a caster's
     Strength and Constitution a band low; nerves take a step off.
   - Tests catch things: hidden conditions (the Long March finds bad knees;
     the Short Run does not), a fear of heights on the Wall, someone filed in
     the wrong class, talents, a brave face over low spirits. A report that
     finds a condition, a dread or a weakness files a warning; send them on
     work it bears on, and if it fails, the inquiry record says so.
   - The report comes to the desk as a notice the next morning, signed by the
     proctor, and kept in their file, whose Readings table notes when a rise
     in rank may have made a reading stale. Their next talk offers **Tell
     them straight**, **Soften it** or **Keep it on file**. Being tested three
     times in two weeks is taken as care by the disciplined and as distrust
     by the ambitious and wayward.

14. The Training Yard is where people get better. Anyone who spends three
   days there in a week trains once at the week's end, at what they enjoy,
   usually their best attribute. **Send to...** also offers training with
   Jory Brask: choose a focus (an attribute, a field skill, a quest skill, or
   the class on file, for someone misfiled) and, if you like, a sparring
   partner. The seal sends them, if they will go, and for two weeks they
   spend enough days in the yard to train.
   - Jory costs 10 copper a week: the desk pays for a focus you set; anyone
     training on their own pays from their own coin if they are ambitious
     enough, or trains alone. He teaches fighters better than casters.
   - An attribute rises a point, now and then, by how much it can grow (up to
     20); a skill gains a little each week toward its next rating (up to 3).
     Training never makes anyone a higher rank. Six weeks training toward the
     class on file makes someone misfiled into what the file says.
   - Every day in the yard tires them a little, and training worn out can
     strain something, which Jory sends to Sister Thole.
   - Two people sparring week after week come to like each other more, or
     less if they are ill-suited, and respect each other more; an older hand
     with patience may become the other's mentor, and two ambitious people
     close in rank may become rivals.
   - At each week's end Jory chalks his yard log on the board on the yard's
     wall, a line per trainee in his own words, and copies each line to their
     file.

15. Drills show how a party works together. **Send to...** on someone free
   offers a drill: choose it, tick who drills with them, and seal it (paid
   from the desk). The Carry (haul a straw man round the course), the Wrong
   Map (a staged job with a quietly wrong brief) and the Shared Purse (thirty
   copper to split) are in the yard; the Long Watch is overnight in the
   Cellar.
   - The drill plays in its room: the party in front of the slate, Jory by
     them. **Next** plays each beat, and what Jory saw comes in his bubble
     and is chalked up: who took the weight, who complained, whose pace set
     the march, who found the error in the map and who followed the old plan
     all the way down, who opened the chest, who slept on watch, how the
     purse was split. Nothing is scripted: it is read from who they are.
   - **Twists** on the exam sheet set off a complication when you choose: lose
     the leader, pull out the healer, add a stranger, rush it, put out the
     lights. If you set none, Jory sets off his own partway through.
   - The report is words only, under **Who leads** (in practice, and who
     they say leads), **Who they listen to**, **Where it rubs**, **What is
     missing**, **Pace** and Jory's **Verdict** on the work they could take
     on. It is chalked up at the end and comes to the desk the next morning.
   - Carrying together warms people to each other; friction cools them and
     can start a grudge. A Wrong Map in the last four weeks helps a party on a
     long job. Drills can hurt, never kill.
   - **Watch supper** is a tag on any hall table where two or more sit:
     free, and what they say comes in bubbles over the table, a line at a
     time, each left up long enough to read.
   - The **party exam** (on the chit, 50 copper) is the Carry, the Wrong Map
     and the Long Watch over two days, judged by Jory and Hugh. A pass
     charters the party: it takes a name, goes on the board with its rank,
     and **Call** with its name, on the dispatch form, calls them all over
     at once.
     Sending only part of a chartered party costs those sent some morale,
     said on the form before anyone is asked, unless the rest are hurt or
     dead.

16. The Magic Room is Mirabel Lune's. **Send to...** offers a reading: the
   Font (25 copper), the Circle or the Lantern (20 each). Sealed, the
   reading opens in the Magic Room, with a glow under its door meanwhile.
   - **The Font**: a hand in the basin. Mirabel names what the water answers
     to (study, devotion, nature, blood, song or a bargain) and the class it
     belongs to, whatever the file says, and finds the spark in someone who
     has never cast.
   - **The Circle**: cast until spent. **Again, as Mirabel judges** casts
     once more; she stops it when the chalk warms. **Push** casts past that,
     at more risk. It reads arcane work, then reserve (how a long job's
     fatigue lands on them) and, with enough casts, control, and shows wild
     magic.
   - **The Lantern**: the mirror under the cloth. It shows what came home
     with them: curses, grave-cold, fey marks, bargain-marks, found at
     Mirabel's skill, and the signs of where they have been.
   - The Font and the Lantern need their agreement: someone keeping
     something to themselves who trusts you little will not sit for them,
     and says so. Nessa will not sit for the Font until she trusts you.
   - Mirabel's report, with her margin, is chalked up and comes to the desk
     the next morning. Her four rules: a warlock's power is borrowed and
     unreliable (control a band low, and a bargain-mark written as a
     danger); a sorcerer is untutored blood (control a band low, and that in
     the margin); the Collegium-taught read a band high for reserve; druids,
     clerics and bards are "folk working; sound enough".
   - **Appraisal**: carry something to the Magic Room and click the circle
     to lay it there; seal the appraisal order (10 copper) and Mirabel says
     what it does and whether it is cursed. Until then nobody knows. A
     magical thing can go out as kit like gear; a cursed one curses whoever
     carries it, and nobody knows that either.
   - **The wards**: their chalk runs along the foot of the walls, fresh
     while the desk pays in full, worn while Mirabel pays from her own
     purse, broken once they lapse. Click her chalk ledger on the wall to
     see who paid what each week and set the desk's share (free). Lapsed,
     accidents in readings and training are twice as likely and can kill.
     The new chalk lines fixture halves the chance.
   - A caster can be sent to train in the Magic Room with Mirabel (pick the
     room on the chit): slower than the yard, and with a chance of an
     accident. She trains a warlock only when you ask, and then poorly.
   - **Wardwork** in the Infirmary lifts a curse or another magical
     condition, done by Mirabel.

17. The staff have their own stories. Click any member of staff where they
   work and choose **Talk**: the screen turns to them against their room,
   with the question sheet on the clipboard, as with anyone talked to in a
   room. Ask how the room is, ask what they can be asked (Hugh about Lark
   Penhallow, Jory's tally-stick at the Bull once he has told you about
   Ned), or let them get on.
   - When a beat of their story comes, they would like a word: the clerk
     says so in a bubble, and so does their door. Walk into their room and
     it plays as a scene, face to face, in bubbles; if it asks something of
     you, your answers are on the question sheet, and nothing else is until
     you answer.
   - Sister Thole's hand shows on the third morning you watch the
     Infirmary. Jory tells you about Ned at the Bull once you have called
     one of his bouts while the candidate was losing or hurt. Mirabel offers
     to be Linna's patron when Linna reaches C. Hugh sharpens your pencils
     and says nothing. Thava says the name of anyone who dies on her visit.
   - Some beats break a bias: Thole's quiet room (once you have eased two
     hurts of the mind in her beds) ends "low spirits"; Jory's bell (two
     bouts called rightly, after Ned) has him call brave fighters at hurt;
     Mirabel's talk with Nessa, alone in the Magic Room, ends "borrowed;
     unreliable" for Nessa alone.
   - Someone who retires from adventuring (keeping house, by their story,
     or with a loss) can be taken on: an orderly for Thole if they have
     Medicine 2 or more, or the D bout's veteran in Jory's place once his
     shoulder has gone. They stand in the room as they looked, and can be
     talked to like the others.
   - In the second half of the year, Lark Penhallow, marked dead by another
     desk years ago, can walk back into the hall; no back pay is owed, and
     Hugh examines her at once.

18. Your room is up the stairs at the end of the hallway. Click the bed to
   turn in for the night: the day ends as the snuffer ends it, and the
   morning starts at the desk.
   - Room and board cost 10 copper a week (6 rent, 4 food), due on the
     week's last day. Click the strongbox for your purse, what is due and
     any arrears, and **Pay**, which is free. The paper on the door says
     the same in a line. Unpaid at the end of the due day, it is taken from
     your purse; what the purse cannot cover is owed as arrears, and a
     notice says so. Nothing more comes of arrears yet.
   - A visiting tradesperson may bring furnishings for your room. They are
     on the bill under **For your own room, from your purse**, each with
     its price and **Buy** in black ink, and buying takes no time slot.
     What you buy lands on the desk. Carry it up (a rug, a chair, a quilt,
     a shelf of books or a washstand takes both hands) and click a spot to
     set it down. It stays where you put it, and does nothing but look
     well.
   - The window shows the season, and the shelf is for letters; nothing
     sends any yet.

With a file open, the F3 overlay starts with that person: their trust,
liking, patience and where their morale settles, their view of the clerk
(with gossip on, the reputation of pull request 3), each memory as it sits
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
conditions kept quiet at debriefs. Under EXAMS AND TESTS it lists every exam: who ran
and signed it, each round's roll against its chance and any harm roll, and the
result's margins and reasons; every attribute test, each step's score against
its threshold with its noise and any harm roll, and the reading with its
reasons and what it caught; every drill's twists and incidents, and the
party exam's marks; every reading, what it showed, Mirabel's reasons and any
accident; and each of the examiner's visits, with your
nominations and their seniority, the other desks' nominees, the seats, and who
waits. Under WARDS it shows their state, Mirabel's purse, the desk's share
and the chance of an accident. Under STAFF each member of staff's story
shows: the beats so far, the scene waiting, the counts their beats read,
and any rule switched off for some people only. While it is showing, the dispatch form also shows the fit of the party
and armoury kit you have ticked.

### How quests are decided

Everything is decided the moment you dispatch a party, in secret, and
learned only at the debrief. The rules are quest resolution's
(`docs/design/quest-resolution-build-brief.md`), each behind a switch in
`data/tuning.json`'s `resolution` section; all of them are on in the game
and off in the tests' fixture, where a quest is one roll as it was before.

**Fit and the roll.** Each stretch of a trip has a fit score: the party's
rank against the job's, the tags it covers, hidden hazards, the hurt, morale,
chemistry, talents, discipline, drills, rivals, party size, conditions,
fatigue and the kit from the armoury. A roll of 1 to 100 is taken from it;
what is left, the margin, picks the tier, best first. A roll of 100 drops a
tier. None of these numbers is ever shown outside F3.

**Where the job is.** Every quest is placed on the region map
(`data/region/map.json`), or at a place in town. With `region.enabled`, its
distance is the shortest way there from the guild, so a job at Westcombe is
three days out and one at the glass monastery nine; a job in town has no
travel at all.

**Three layers.** A quest with a distance is walked on a road
(`data/roads/`), and decided in three layers, each with its own fit, roll,
tier and harm:

- **The road out.** Scored on the road's own danger rank and the slip's
  distance. Swift gets the party there fresh (a margin of 30 adds 10 at the
  work), Hard going tires someone, and Turned back, Ambushed and a disaster
  on the road stop it short: it never reaches the work, comes home named by
  the road ("Turned back"), tells nothing of the job and brings nothing
  back.
- **The work.** The job itself, with today's tiers, from Triumph to
  Wipe-out. Pay, loot and whether the job is done follow it alone.
- **The road home.** A bad one never undoes a job done, but can lose the
  loot. Something may follow the party home from the work: the more likely
  the longer the road, the worse the work went, the more it carries and the
  less Stealth it has.

Harm stacks from layer to layer (hurt twice is badly hurt), and earlier
harm costs a later layer. Someone badly hurt is carried: no help and no
say, but still counted. Shields and armour soak a blow for their wearer.

**Pooling.** A party's field skills and attributes are pooled: the best
rating plus half of everyone else's, from those still on their feet. They
add to a tag the party covers, soften one it does not, find the road
(Survival), set the pace (Athletics), and keep spirits up (Lore).

**Hidden hazards.** At the start of each layer the party may see each
hazard waiting in it coming: covering its tag helps, and so do Perception,
Lore, Animal handling and Locks and devices. One it sees and covers costs
nothing. One it sees and cannot cover, it pushes on into or turns back
from, by its members' courage, ambition and discipline; a heroic member
with lives at stake goes on alone if need be. One it never saw costs it in
full.

**Medicine.** At the end of each layer the party treats its own with its
pooled Medicine and the healing items it was lent, and may gather herbs on
the road.

**Misfiled growth.** Someone filed in a class that does not suit them costs
no fit, but grows at half until refiled.

**What the clerk learns.** The debrief tells the trip in parts, one for each
layer reached (stage Q9): the road in words, each hazard noticed or walked
into, who chose what, which skill or piece of kit made the difference, and
who patched up whom. "How was the road?" and "Did anyone see it coming?" ask
for more. Whether the clerk hears the truth about the job depends on who
tells it. The desk keeps a note on each road from what it hears (the Roads
page of the tracking book).

The balance tool (section 6, "Weigh a change with the balance tool") plays
these rules against today's: `docs/balance/q9-all.md` has every switch on.

## 4. Run the tests

### In the editor

Open the **GUT** panel at the bottom of the editor and click **Run All**.
Settings come from `.gutconfig.json`, which points GUT at the `tests/` folder.

### From the command line

Run these from the project folder, the one containing `project.godot`.

**While you work, run the tests your change touches:**

```bash
godot --headless -s tools/run_tests.gd --path .
```

It compares your branch with the default branch, from where the branch left
it, counting uncommitted and untracked files too. It works out which tests
those changes touch (see "Which tests a change runs", below) and runs them in
several Godot processes at once, as many as the machine has processors, up to
eight. A change to one part of the game usually runs 30 to 60 of the 235
scripts, in one to three minutes on four processors; a whole feature, which
touches the simulation, the tuning and the screens at once, runs more of
them. To see what it would run, and why, without running anything:

```bash
godot --headless -s tools/run_tests.gd --path . -- --list
```

| Option | What it does |
| --- | --- |
| `--list` | Says what would run, and why each script was picked, and runs nothing |
| `--since=REF` | Compares with `REF` instead: `--since=HEAD` for uncommitted work only |
| `--module=town,saves` | Runs these modules (the table below) |
| `--file=test_repute.gd` | Runs these scripts |
| `--all` | Runs every script in `tests/` |
| `--slow` | Also runs the slow test (below) when the change touches it, or always with `--all` |
| `--jobs=N` | Runs N processes at once |
| `--record-times` | Keeps each script's time in `tests/test_times.json`, which shares the scripts out evenly between processes. Do it now and then with `--all` |
| `--import` | Imports the project first. It does this by itself when a script declares a class Godot has not seen, or a new picture, font or sound has not been imported |

**Read the summary at the end.** It gives the totals, then a `FAILED` line for
every failing test with what it expected, a `DID NOT RUN` line for every script
that was meant to run and did not, and a `PROBLEM` line for a process that
ended without its results. A test script that does not parse is skipped by
GUT with only a warning, so GUT alone would still say every test passed; the
runner names it and quotes the parse error. The exit code is 1 if anything is
wrong. Each process's whole output is in `tests/results/shard_N.log`.

**Before a pull request**, run the same. The tests a pull request's changes
touch must pass; that is the check for a pull request. Add `--slow` only
when the change is meant to leave what the game does as it was, a refactor
(see "The slow test", below). Run every test, the slow one too, when a
change restructures the simulation,
when the runner says it is running every test anyway, and with the last pull
request of a build plan:

```bash
godot --headless -s tools/run_tests.gd --path . -- --all --slow
```

On four processors every script in `tests/` ran in nine and a half minutes
this way, and the scripts' own times added up to about half an hour (in a
cloud container with four processors). The slow test takes about a minute
and a half more, beside the others.

GUT's own command still runs every test in one process. Import the project
first, so Godot knows about every script, whenever scripts have been added or
renamed (after a `git pull`, say):

```bash
godot --headless --import --path .
```

```bash
godot --headless -d -s addons/gut/gut_cmdln.gd --path .
```

Read its output too: GUT exits with code 0 even when it found no tests at all,
or skipped a script that does not parse. The end should look like this:

```
Totals
------
Scripts             177
Tests              1802
Passing Tests      1802
...
---- All tests passed! ----
```

Check that the number of tests is what you expect, that nothing is listed as
failing, and that no `ERROR` or `WARNING` lines appear above the results.
Do not run it with `-d` from another program: with the debugger on and no
terminal to type into, a script error stops GUT before it reports, and it
still exits with 0.

### Which tests a change runs

`tests/modules.json` splits the tests into modules, and says which files
belong to each. `tools/test_selection.gd` reads it. A change to a file runs:

- the tests of every module whose `sources` include the file;
- the tests that name the file, or name a helper or tool that does
  (`preload("res://...")`), and tests that name its class;
- for a test script, the script itself and the tests that preload it;
- for a tuning file (`data/tuning.json`, `tests/fixtures/tuning_brief.json`),
  the modules whose `tuning` lists a section whose numbers changed;
- for a hub, a file too central to map whole (`sim/simulation.gd`,
  `sim/game_data.gd`, `sim/save_file.gd`, `sim/adventurer.gd`), the modules
  whose `keywords` or classes appear in the changed lines of code or the
  first lines of the functions they are in. A change to `simulation.gd`
  inside the downtime runs `town`. Comments count for nothing: a change to
  a hub's comments alone runs only the modules that cover it and the tests
  that name it. The function is read from the file, not from the name git
  writes after `@@`, which for a function added whole is the one above it;
- every test, when the map has no place for a file, a hub's changed code
  names no module, or a tuning section is in no module. The runner says which.

Some modules also have `catch_all` globs: any change to the simulation or the
content runs `golden`, any change to a script in `sim/` or `ui/` runs
`guards`, and any change to `ui/` runs `ui_smoke`. Documents run nothing,
unless a test reads them (`test_cast_data.gd` reads `docs/cast/`).

| Module | Its tests |
| --- | --- |
| `guards` | Checks that read the code: loops of declarations, the size of Simulation, content ids in code |
| `golden` | The golden master, the snapshot, the view cache, random campaigns |
| `saves` | Saving and loading, the old save files, replays |
| `slow` | The golden campaign at scale, a year's first 56 days (only with `--slow`) |
| `content` | The content in `data/` loads and holds together |
| `quests` | Quests, dispatch, outcomes, kit, trade, money, the clerk's career, the summaries |
| `conversation` | The dialog engine, chats, interviews, sign-ups, debriefs, haggling, recall, lines |
| `people` | Feelings, relations, memory, temperament, romance, the hall's life, stories, honesty |
| `town` | Townspeople, downtime, gossip, kin at the desk, advice, clients, the guild's standing |
| `infirmary` | Conditions, injuries, the infirmary, fatigue |
| `rooms` | Training, drills, exams, tests, the magic room, wards, fixtures |
| `onboarding` | Wenna's last week, and its screens |
| `plots` | The villain and the plots: reading and checks, the runner, its events, its save and its inspector page |
| `ui_smoke` | A week played through the screen, for any change to `ui/` |
| `ui_core`, `ui_paper`, `ui_desk`, `ui_talk`, `ui_hall`, `ui_rooms` | The screen, by the part of `ui/` each covers |
| `test_runner` | The map itself: `test_modules.gd` |

A new test script or source file needs a place in the map: put a test in a
module's `tests`, and any other file in a module's `sources`. A new tuning
section goes in the `tuning` of every module whose tests read it.
`tests/test_modules.gd` fails until everything has a place, and until then
the runner runs every test whenever that file changes. Keep scratch files out
of the project folder for the same reason.

### The golden master

`tests/test_golden_campaigns.gd` plays three two-month campaigns with every
feature on and checks they play out exactly as recorded in
`tests/fixtures/golden_campaigns.json`. It is what makes a refactor safe: a
refactor rearranges the code and must leave it passing. It checks two things:

- **How each campaign ended**, part by part. A failure names the parts of the
  game that ended differently.
- **Each day's trace:** every action's result and the view at the day's end,
  replayed. A failure names the first day that went differently. The trace
  does not depend on how the simulation stores its state, so it still holds
  when a refactor changes the snapshot's layout. Then record again, in the
  same commit as the change, and say so.

If you meant to change what the game does (a rule, the content in `data/`,
or the random player), record it again and say so in your commit:

```bash
godot --headless -s tools/record_golden.gd --path .
```

Never record again just to make a refactor's test pass. The campaigns and
their settings are in `tools/golden.gd`. They use the tests' fixed tuning,
so changing numbers in `data/tuning.json` does not touch them.

The old save fixtures (see "Saving") were written with the settings of their
time, so a feature switched on in `Golden.SETTINGS` is switched off again in
`Golden.old_save_settings()`, which their test plays on. Gossip was the first;
honesty, with the game's own `temperament.honest_at`, the second; the
career the third; the clients the fourth; downtime the fifth; quest
resolution's layers and its roll of 100, its pooling and its hidden hazards
the latest.

### The slow test: the golden campaign at scale

`tests_slow/test_golden_at_scale.gd` does the same for the first two months
(56 days) of a year with about 100 people (`tools/scale_world.gd`, version
1's planned scale). Its calendar is still a year's, and the campaign stops
after day 56: the length of a campaign changes how its days play, and a
campaign of two months plays differently from the year's first two. Its clerk
is never dismissed (`ScaleWorld.WARNINGS_TO_DISMISS`, more warnings than a
year can give), so it always plays all 56 days: the random player's clerk is
careless, and whether they would last is chance, moved by any change to the
game. It takes about a minute and a half (in a cloud container with four
processors), so it is not in the everyday suite. `tools/run_tests.gd` runs it
with `--slow` when a change touches the simulation or the content. Run it
before merging a refactor, anything meant to leave what the game does as it
was, and with the last pull request of a build plan:

```bash
godot --headless -s tools/run_tests.gd --path . -- --module=slow
```

or with GUT's own command:

```bash
godot --headless -d -s addons/gut/gut_cmdln.gd --path . -gconfig=res://.gutconfig_slow.json
```

It changes with almost any change to the game, and then there is nothing to
do but record it again, so it is recorded again once a build plan, with the
plan's last pull request, not with each pull request that changes the game.
In between, its recording may be out of date. A refactor in the middle of a
plan first runs it on the commit before the refactor; if it fails there,
record it again in a commit of its own, and then the refactor must leave it
passing. Record it again with:

```bash
godot --headless -s tools/record_golden.gd --path . -- --scale
```

Until 15 December 2026 it played the whole year, which took about eighteen
minutes and to record about as long again: some sixteen hours of waiting in
all, over the 64 runs on record and 58 recordings. In that time it found one bug in
the game, and two problems of its own: one in the test, and one in its year
(examiner days the game's seven months do not have). The bug needed a party
the desk marked dead coming home later with its dead (on day 51; the deaths
the desk has seen are not the Journal's deaths), which the everyday campaigns
never play and the rest of the year never played again. The first 56 days
kept it until the rooms ran themselves (K8), which played that party away,
and sixteen pairs of seeds at scale found it in none. `tests/test_missing.gd`
now plays it on purpose: a party marked dead comes home with its dead, and
the desk counts those deaths once, on the day it marked them; with the bug
put back, that test fails.
The benchmark at scale (`tools/bench.gd -- --scale`) still plays the whole
year.

### The resolver's cases

`tests/test_resolver.gd` checks that deciding a dispatch gives what it gave
before it moved out of `Simulation` (quest resolution stage Q1). It replays
446 fixed dispatches (`tests/resolver_cases.gd`: parties, quests, kit, rolls
and tired members, on two plain campaigns, the tutorial week, and one with
courage pressing parties on) and compares each with
`tests/fixtures/resolver_cases.json`. Like the golden master, it is a
refactor's proof, and it uses the tests' fixed tuning. If you meant to
change how a dispatch is decided, or changed the people, quests or items it
uses, record it again in the same commit and say so:

```bash
godot --headless -s tools/record_resolver_cases.gd --path .
```

### The screen keeps its view

The screen asks the simulation for `view()` several times between actions,
so the simulation it uses keeps the last view until the game changes
(`cache_views`, turned on by `Main`). Every action tells it so. The random
player (`tools/random_player.gd`) asks for it dozens of times a day, so it
turns the cache on while it plays a day and puts the setting back after: a
golden campaign plays in about a third of the time. A test that changes
the game directly, rather than through an action (setting a field,
calling a private method), and then refreshes the screen must call
`sim.changed()` first, or it will see the view from before. The test
helpers that change the game directly (`H.stock`, `C.give`) already do.
`tests/test_view_cache.gd` covers the cache. In a debug build the kept view
is read-only, so code that edits a view it was given fails at once: take a
copy first (`duplicate(true)` to change what is inside it).

### The screen checks the content once a process

When the screen opens, it checks the content (`GameData.validate()`) and
reports each problem as an error, which fails a test. The check takes a
second and a half, and a test run opens the screen some four hundred times,
so it is made once a process for each content: `Main.content_problems`
keeps what it found by the content's digest (`GameData.digest()`, of
everything the data holds, its tuning and the conversations' graphs
included), and says it again each time a screen opens on that content. A
test that changes the data before it opens the screen gets another digest,
and its content is checked afresh.

### Saving

The game saves the campaign by itself: each morning, and when the window
closes, to `campaign.save` in the game's user folder (`user://`). There is
one save. When the game starts and finds it, a card offers "Continue, day N"
or "New campaign"; a new campaign replaces the save at the next morning, so
the card asks once more first. A loaded game opens at the desk, with the
board, the files' stamps, the shelves and the tray as they were left.

What a save is (`sim/save_file.gd`): a short header (format version, seed,
day, a fingerprint of the content) and then the whole state of the game and
of the screen's layout, as Godot's binary values, compressed. The state is
written and read by one serializer (`sim/save_state.gd`): every variable of
every state class is saved under its own name unless the class's `SAVE_SKIP`
says why not, so a new variable is saved the day it is added.

- **Content changed since the save** (an edited quest, a new number in
  `tuning.json`): it loads, and the card says so. Content and tuning always
  come from the game as it is now, so edited numbers apply from then on.
- **Content the save uses has gone** (an adventurer, a quest or an item
  removed): it does not load. The card names what is missing, and the file
  is set aside as `campaign.save.unreadable`, not deleted.
- **A damaged file, or one from a newer game:** the same, with the reason.
- **A new format later:** bump `SaveFile.VERSION` and add a step to
  `SaveFile.steps()` that brings the old shape up to the new one. The format
  is at version 17. The step from version 1 drops four copies of history that
  are now looked up; the step from 2 renames an adventurer's `story_flags`
  to `flags`; the step from 3 drops a stale flag on each event that said
  whether the clerk knew of it; the step from 4 moves the clerk's side out
  of conditions and memories; the step from 5 rebuilds what the hall knows
  by hearsay; the step from 6 adds nothing owed back and no marks against
  the clerk; the step from 7 adds no reviews and no warnings; the step
  from 8 changes nothing, and the town, which version 8 did not have, is
  made on load as a new campaign on the save's seed would make it; the step
  from 9 renames the Warden, Hester Lune, to Mirabel Lune, and the coworker
  Odo Fenn to Fenn Odo (the decisions of 3 December), in ids and in words
  already written, keeping the client Hester Pike's name. The old and new
  names are in `data/renamed.json`, not in the code. The step from 10 gives
  every quest no greeting from its client. The step from 11 gives everyone
  no thirds of training or rest put by, no tended kit and no debts; an
  adventurer keeps the downtime tastes on their sheet, as in a new campaign.
  The steps from 12, 13 and 14 are in "Rules the brief left open" (advice,
  the desk, the guild's standing). The step from 15 changes nothing: a
  version 15 save has no plot state, which is what "no plot has started"
  means, and a game that has plots starts the first one the next morning.
  An older game refuses a save that holds a plot rather than dropping it.
  The step from 16 changes nothing either: an adventurer loads from their
  sheet, which gives their skill levels and the clerk's view of them, and a
  version 16 save has neither to lay over it.
  `tests/fixtures/save_v1.save` to `save_v16.save` are real
  saves from those versions that a test loads, brings up to date and plays
  on, with the golden master's settings of their time
  (`Golden.old_save_settings()`, which also keeps the examiner's visit,
  her seniority weights and the clerk's rent and food as they were before
  3 December), and the staff in the order their files had then: a save
  keeps its staff in the order it was written, a new campaign takes them
  in file order, and the Warden's file now sorts fourth, not first. Gossip changed no saved shape: a heard
  memory is a new `via` value, a rumour a belief with a new `how`, a rumour
  exchange a new key on the day's exchange, and blame a new fact on an
  event.

Everyone's backstory is also events before day 1: each fact on a sheet is a
`backstory` event with a negative id, built from the content at the start
and after a load, and never saved (`Person.make_backstory`,
`EventLog.add_backstory`). To keep one in saved state, keep whose it is and
the fact's id, since the event's id may differ between games.

An adventurer and a member of staff are both a `Person` (`sim/person.gd`),
which holds what everyone has: identity, the four spirits, temperament,
flags, tastes, how they feel about others, memories, conditions and coin.
Staff carry the last five empty until the game gives them a use. Rules that
need only what a Person has (`Memory`, `Reactions`, `Chemistry`) take any
Person. A class that extends another lists only its own variables in its
tables; the base class's are named with a prefix (`PERSON_FIELD_KINDS`,
`PERSON_SAVE_SKIP`) and merged in.

Every variable of every state class also says what kind of thing it is, in
the class's `FIELD_KINDS` (`sim/field_kinds.gd`): the world as it is now
(`now`), a record of what happened (`then`), what the clerk wrote or was
told (`clerk`), set from the data (`content`), work in progress
(`temporary`), worked out from the rest (`derived`), a holder of other state
(`holds`), or bookkeeping such as the seed (`meta`). `MIXED` lists the
records that still mix two kinds. `tests/test_field_kinds.gd` fails when a
new variable has no kind, and `tests/test_tallies.gd` checks each stored
tally against the Journal.

`tests/test_save_load.gd` is the proof that nothing is missing from a save:
it plays campaigns with every feature on, saving and loading some thirty
times at the ends of days and in the middle of them, and every later action
and view must match playing straight through. Tests and tools save nowhere
unless a test sets `Main.save_path`.

### Measuring speed

`tools/bench.gd` measures each night and morning step, each kind of action,
each `view()`, memory (all of it, and the simulation's own: after the play
less at the start, which is the engine and the scripts), and how big a save
would be. It replays the campaign
with measuring on, so the random player's own work is not counted. It also
counts the beliefs the campaign ends with, and of them the rumours passed on,
a day.

```bash
godot --headless -s tools/bench.gd --path .
```

```bash
godot --headless -s tools/bench.gd --path . -- --scale
```

The first plays today's content for two months; the second the full year at
scale. `--out=PATH` also writes the figures as JSON.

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
filled, how many were yours, and who was left waiting. Last, the events of
step A: conditions found (by where), treatments, signatures over Sister
Thole's advice, conditions getting worse (by where), how many of those you do
not know of, deaths in town by where and how many someone grieved, and hurts
in exams.

Add `--lines` for the line report: how many lines were said in chats, the
share of each of the cast's answers that came from the generic fallbacks
(the aim is under 30% once all twelve have their own lines), any line heard
again within 7 days (there should be none, apart from times when every line
that fitted had been heard that week), lines heard again within 28 days,
and the lines never said:

```bash
godot --headless -s tools/play_month.gd --path . -- --seed=42 --lines
```

`tools/relation_report.gd` plays many random campaigns and reports what the
relationships did: parties sent with their fit and cohesion, refusals and
departures by reason, deaths and completed quests, what every pair came to
be, romances, grief, promises made, kept and broken, farewells, exchanges
listened in on, and patching up. The same seeds always print the same report.

```bash
godot --headless -s tools/relation_report.gd --path . -- --first=21 --seeds=40 --months=3
```

With `--tutorial` the campaign begins with Wenna's last week, played by the
same careless clerk, and the report adds two lines: the candles used on each
day of that week, and how the week ended (the answer she was given, the
dead, which is always none, the hurt, the pages in the crib book, and
whether she has gone). `tools/tutorial_clerk.gd` is the other clerk, who
does as she says: the week's tests and the screenshots play with it.

```bash
godot --headless -s tools/play_month.gd --path . -- --seed=42 --months=6 --tutorial
```

### The transcript report

`tools/transcript_dump.gd` is the measuring stick for the dialog work
(`docs/design/dialog-direction-2026-12-04.md`, stage 0). It plays the eight
campaigns the dialog audit read, four months each with seeds 3, 7, 11 and 21
to 25, once with the random player and once with the curious player
(`tools/curious_player.gd`). The curious player plays as the random one does
except in the hall: every day it talks to everyone there and asks after
everything on offer, the topics it has asked that person about longest ago
first, until they tire, answering first anything they raise. It never makes
promises, gives advice or passes on gossip; it only listens. Every exchange
that can be overheard is listened in on, and every line said is written
down: in chats, at the desk, overheard, and in story notices.

```bash
godot --headless -s tools/transcript_dump.gd --path . -- --label="D1" --report=docs/dialog/transcripts-D1.md
```

It plays the campaigns four at a time (about twelve minutes on four
processors) and writes, for each, the whole transcript to grade by hand
(`PLAYER_SEED.txt`, outside the project, in `user://transcripts` unless
`--out` says otherwise), and a report: by the audit's categories, the lines
heard, the share heard three times or more in one campaign, the share from
the generic bank, and the share of what is written that was ever heard; for
each person, their lines in chats, how many were fresh, by month, and the
day they ran dry (more than half of their lines over two weeks heard
before); and the lines said most often. `--players`, `--seeds` and
`--months` play fewer, and `--report-only` builds the report again from the
transcripts kept. The report after each dialog stage is in `docs/dialog/`,
beginning with `transcripts-D0.md`, before any stage.

### Take screenshots

`tools/screenshot.gd` plays a few random days through the screen, waits
for everyone to reach their places, and saves pictures of what the player
sees. Each picture is saved twice, at 1920 by 1080 and at 1920 by 1200, as
`<name>_1080.png` and `<name>_1200.png`, so both window shapes can be
checked side by side.

Without `--dialogs` it saves the views: the hall and the desk, under the
desk, the board, the hallway, the desk in use in the evening, leaned in
on the clerk's map over it, the reading kit mid-reading, and under the desk in use, a chat in the talk view and the back of its
question sheet, a talk in a room with the clipboard, and an exam in a room
when that day allows one. With `--dialogs` it also saves every kind of
paper (the first and second page of any that runs over), and each kind of
dealing in the talk view. It needs a display, so not `--headless`:

```bash
godot -s tools/screenshot.gd --path . -- --seed=42 --days=3 --out=shots --dialogs
```

On Linux without a screen, put `xvfb-run -a -s "-screen 0 1920x1200x24"`
in front. The flags: `--seed=N` (default 42); `--days=N` random days to
play first (default 3; 0 catches the first morning); `--out=DIR` (default
`user://shots`); `--wait=SECONDS` to let people walk to their places first
(default 3); `--dialogs`; and `--only=a,b` to save only the pictures so
named.

With `--tutorial` it plays Wenna's last week instead, with the player who
knows nothing but the screen (`tools/mark_follower.gd`), and saves that
week's pictures as that player comes to them: the letter of appointment,
her first scene, the arrow down under the desk, the first talk, the
sign-up and posting forms part filled, the bare cork to pin to, the
dispatch form, the early end, the second morning, a debrief, day 4's
overdue party marked on the way to the drawer and at it, the hallway and
the Infirmary on day 5, her farewell on day 7, and the crib book in the
drawer and open. It needs a display (under `xvfb-run` on a server).

## 6. Change tuning values

Every number the simulation uses lives in `data/tuning.json`, under a
descriptive name. Edit a value, save the file, and run the game or the month
script again. No code needs changing.

| Section | What it controls |
| --- | --- |
| `calendar` | Days in the month, days per week, time slots per day, months in the campaign (0 for no end), and whether the day is in segments (`segments`, dispatch puzzle K7: `slots_per_day` is then the number of segments, three, and only `Segments.SPENDING` spends one) |
| `slot_costs` | Slots used by each stamped action (`chase`: sending someone after a plot's visitor, P6; `read_item`, opening a piece under the glass, K3, 0; `read_stone`, reading someone again with a stone, K6, 1). With `calendar.segments` on these are not read: a dispatch and opening a piece under the glass cost one segment each, and the rest nothing |
| `intake` | How many new clients arrive each morning (fewest and most) |
| `party` | Smallest and largest party |
| `fit` | The fit score: the starting value, each adjustment (including each skill point above 1, someone filed in the wrong class, high or low morale, and each member who tended their kit in town lately, `per_tended_member`), and the 5 to 95 limits. With pooling, the most a field skill adds to a covered tag's strength (`field_bonus_cap`, 3), and how much of an uncovered tag's cost a field skill pooled at 2 takes off (`gap_softened_percent`, 40) and at 3 (`gap_softened_percent_at_3`, 60) |
| `roll` | The range of the outcome roll, and whether its top roll drops the tier one place in every table (`max_drops_tier`, off in the tests' fixture) |
| `tiers` | Each outcome tier: its lowest margin, work and pay multipliers, harm, and lateness. Listed best first; the last tier catches everything below. |
| `duration` | Fewest work days, and the extra day for coming back hurt |
| `injury` | Days in town to heal from the general Hurt and Badly hurt |
| `conditions` | Whether fates give named conditions (`named`) and whether people hide them (`hiding`, `hide_at`, `hide_pain_weight`), the chances of a loss, grave-cold and a hurt of the mind, and of dying of a grave condition left untreated |
| `fatigue` | How much a day away (and, from R5, a day in the yard) tires them, how much a day in town or in a bed restores, the bands, what each band costs the fit, what being worn out or exhausted does, and what a Hard going road adds to the one it tires (`hard_going`) |
| `infirmary` | Beds, home rest at a share of the speed, Sister Thole's clearing days, and the chances of walking in, walking out and being visited |
| `requests` | How likely someone is to do as you ask when you send them to a room, by their trust in you, their discipline and their regard for the room's staff |
| `rooms` | Whether everyone chooses a room for the day (`daily_places`), the bookings a day in the Testing Room (the Cellar's too), the yard and the Magic Room, and the weights of the daily choice: the hall, the yard and the Magic Room, a class's lean, tiredness and hurts toward the hall, sociability, discipline and regard for the room's staff. With the dispatch puzzle (stage K8): whether the rooms run themselves (`automatic`, on in the game, off in the tests' fixture) |
| `watch` | How being sent to the infirmary unasked is taken: as care at this much discipline, as distrust at this much ambition with discipline below this |
| `drills` | Party drills (R6): whether they are on (`enabled`, off in the tests' fixture), each drill's cost, the party exam's cost and the marks it takes to pass, how long a job must be and how recent a Wrong Map for its fit, the chances of harm (more when rushed), the lines for noticing, following a bad plan, opening the chest, complaining, sleeping on watch, startling and leading, the liking under which a pair rubs, and what carrying together and friction do to feelings |
| `charters` | Chartered parties (R6): the morale it costs each one sent when part of a chartered party goes without the rest |
| `magic` | The Magic Room (R7): whether it is on (`enabled`, off in the tests' fixture), the trust under which someone keeping a secret will not sit for the Font or the Lantern, the Lantern's chance of finding something by Mirabel's skill 0 to 3, and the casts the Circle needs to read control |
| `wards` | The wards (R7): their weekly cost, the desk's share to start, Mirabel's purse, the chance of an accident in a reading or a training week, and the chance one kills while the wards are lapsed |
| `training` | Training (R5): whether it is on (`enabled`, off in the tests' fixture), the days in the yard a week needs, how many weeks a focus holds, the chance factors for an attribute alone and with Jory, the points a skill needs to rise and gains each week, the weeks retraining takes, Jory's weekly cost and the ambition it takes to pay him from one's own coin, how often someone left alone trains a skill, the chance of a strain when worn out, and what a week of sparring does to liking and respect, with the compatibility a pair needs to like each other more. With the rooms running themselves (dispatch puzzle K8), the days training a skill a level takes (`days_per_level`, 5) |
| `tests` | Attribute tests (R4): whether they are on (`enabled`, off in the tests' fixture), the ladder of step thresholds, noise by the proctor's skill 0 to 3, the percent of harm for each step pushed past the true score, rawness (growth at least, score under), nerves (courage under, ambition at least), how many tests in how many days count as tested often, the honesty under which someone bluffs an answer, and the highest band that is a weakness |
| `coin` | What an adventurer's own coin starts at when their sheet's inventory has none |
| `overdue` | Days overdue before complaints start, back pay for a party wrongly marked dead, and the days after a party was due before the client sends word that a job was done by a party nobody has seen since (`job_done_word_days`) |
| `money` | Starting desk budget and purse, guild fee percentage, commission, what the infirmary charges, from R7 the Font, the Circle, the Lantern, an appraisal and Wardwork, from stage K2 the temple lifting a curse (`temple_curse`, 200), and from stage K8 the temple at the counter halving the days a hurt has left (`temple_heal`, 30) |
| `living` | The clerk's room (L7): whether room and board are charged (`enabled`, off in the tests' fixture), the rent and the food a week in copper, due on the week's last day, and the most furnishings a visiting tradesperson brings |
| `exams` | A round's chance (`base`, `per_rank_gap`, `per_skill_point`, `per_attribute_step`, `nerves`, and the 5 to 95 limits), the extra rounds a push may add, Jory's shoulder (`shoulder_lock_percent`, `shoulder_lock_rise`), the wait after a fail, each exam's cost, the harm rows in the guild and away (by how far the exam is above their true rank), when the ambitious ask to sit one, and what an S petition needs |
| `career` | The clerk's career: whether the monthly review runs (`enabled`, off in the tests' fixture); the six ranks (`ranks`), each with its `title`, the highest exam rank the clerk may sign (`authority`), the quests to complete each week (`quota`) and the copper added to each commission (`commission_points`); the good reviews that earn a promotion (`goods_to_rise`) and the warnings that are dismissal (`warnings_to_dismiss`); and each part's marks (`review`): the weeks the quota was met for good and for poor, the deaths for good, under-rated and in all for poor, the average view of the clerk for good and for poor, and the goods and poors that make a good or a poor review |
| `clerk` | The clerk's rank at the start (`start_rank`), and how well the clerk reads a liar: the read score at each rank (`read_scores`, against the liar's charisma), and the ranks from which a lie read shows as an aside (`aside_from_rank`) and in italics (`italics_from_rank`) |
| `examiner` | How many months between visits, or the days her visits end (`visit_end_days`, which wins when not empty), how many days she stays, how far ahead she is announced, seats a day, and the seniority weights (per quest, per week in the guild, per year before joining) |
| `desks` | How many nominees each of the other desks puts forward at a visit, and how many of each room's bookings they take a day |
| `interview` | Clients' patience (drawn, or named by need with `named_patience`, from `patience_words`) and what each question costs, the overnight loss, how far the rank moves the price, how often a client knows the truth, and the charisma a plot client's lie is read against (`liar_charisma`). With the dispatch puzzle (stage K5): whether clients give facts and the clerk writes the missing lines (`facts`, on in the game, off in the tests' fixture), and the last day clients name the creature (`name_creature_until_day`, 56) |
| `haggle` | How far above their opening a client will go, the size of a small and a big push, how far they meet you, and rounding |
| `loyalty` | Starting loyalty for anyone whose sheet does not give one, and the loyalty at or below which someone leaves the guild at the end of a week |
| `leave` | The liking at which someone follows a partner or kin who has left the guild |
| `grief` | The liking that makes someone grieve a death, for how many days, and the chance a week that someone who lost a spouse, partner or kin leaves |
| `morale` | Starting morale for anyone whose sheet does not give one, the high and low thresholds, and how far it drifts back each morning |
| `sign_up` | Applicants' patience at the desk (unless their sheet sets it), what each question costs, and the overnight loss |
| `chemistry` | How strangers get on, from sociability |
| `relations` | Feelings between people: chemistry to liking, where trust and respect start and what rank adds, the lines for friends, close friends and grudges and the hysteresis around them, what makes a mentor pair or rivals, the trust below which someone is distrusted, the most one quest can move a pair, and the weekly drift |
| `compatibility` | How well suited a pair are: the divisor on each trait gap, what shared tastes add and their caps, the empathy divisor, and the free years of life-stage gap and the cost per year beyond |
| `romance` | The age that counts as adult, each people's years in human years, how fast attraction grows at a shared table and fades apart; what an approach needs (attraction, liking, the daily chance), how long courting runs and the liking a couple needs, how long before a proposal and its chance, what a wedding does for the hall's spirits, what jealousy costs, the weekly chance of a break-up and what strain adds to it, how much lower a marriage's is, the days apart that count as strain, what a break-up costs and the compatibility under which it turns bitter, and what settles how a married couple work (the empathy and discipline that make them inseparable, the ambition and the spouse's rank that make one retire) |
| `hall` | The day in the hall: tables and seats, the liking at which someone will join a table and the sociability below which they stand alone, the most hall life can move a pair's value in a day, how many exchanges can be overheard, how many days "keeps company with" looks back, and how often rivalry turns into an argument |
| `mediate` | Patching things up: the base chance, what it adds to their liking when it works, and the trust in the clerk it costs when it does not |
| `feud` | The liking at which someone takes a side in a feud, and what a side-taker loses for the other side each day |
| `mentor` | The extra experience a pupil gains on a quest with their mentor |
| `rivals` | What a pair of rivals add to a party's fit, and to its chance of pressing on |
| `temperament` | The score for a trait a sheet leaves out, how likely a brave party is to press on from a Retreat, with hidden hazards how much Discipline holds back someone's lean toward pushing on (`discipline_weight`, a tenth, where the brief began at a quarter), what each heroic member adds to the party's (`heroic_bonus`, 20) and the Courage and Empathy that make someone heroic when their sheet does not say (`heroic_courage` and `heroic_empathy`, 75), what counts as undisciplined and a long job, the empathy that scales a friend's injury, and the honesty at which someone counts as honest (`honest_at`): they own up to a hidden hazard and never lie. What a plot's words call low and high in a trait (`low`, below 35; `high`, 65 or more): a reckless or cold party's bad ending, and a bold, cautious, chatty or reserved member's own words for what they noticed |
| `work_requests` | How often someone asks for work, how many a day, how long before they ask again, the ambition that makes them ask for harder work, and how often someone asks to go out with a partner, mentor or close friend, or not to go out with someone they hold a grudge against or distrust |
| `promise` | What keeping a promise earns in trust, and what breaking one costs in trust and liking |
| `advice` | The clerk's advice on how someone spends their free time (`enabled`, off in the tests' fixture; it needs `town.downtime`): the days it holds (`days`, 7), the trust at or below which it moves nothing (`trust_floor`, 40), the trust it earns when it went well and costs when it went badly (`went_well_trust`, 2; `went_badly_trust`, -3), what a warning borne out earns (`warned_trust`, 1), and the liking pressing it costs (`pressed_liking`, -1) |
| `farewell` | The trust or liking that brings someone to say goodbye before leaving, the chance that asking them to stay works, the chance a promise does, and the loyalty they settle at when they stay |
| `refusal` | The spirits, dread, rank gap and courage that make someone refuse a job, and the liking at or below which they refuse to go with someone |
| `growth` | Experience for a completed or failed job, how much a job above their rank counts, each growth speed, and the experience to reach each next rank |
| `attributes` | The baseline score, and what each point above it does: Strength's loot, Dexterity's and Intelligence's fit (and its cap; retired with pooling), the Constitution that heals faster, Wisdom's hazard relief (and its cap), Charisma's pull on strangers. The score of an attribute a sheet leaves out (`default_score`, 10; 12 in the tests' fixture). With pooling, the most one pooled attribute adds to a layer's fit either way (`term_cap`, 4), and all of them together (`layer_cap`, 8) |
| `field_skills` | Without pooling, or with pooling but not hidden hazards: the rating that makes someone an expert, and how much an expert takes off a hidden hazard on their skill's tags |
| `pool` | Pooling (`resolution.pooling`): the floor and ceiling of a pooled rating (`min`, -3; `max`, 3), and what pooling takes off every layer's fit (`base_shift`, -7), so the terms it adds do not lift every party |
| `sheet` | The lowest a field skill may be rated on a sheet or brought to by conditions (`field_min`, -3; 0 in the tests' fixture). With the dispatch puzzle (stage K6): whether the stones read attributes onto the file and the guild proves skills by the bout and trials (`knowledge`, on in the game, off in the tests' fixture) |
| `books` | The two books (dispatch puzzle K5a): whether they start part-printed and the clerk learns the rest (`learning`, on in the game, off in the tests' fixture), what a pack, many, a peril running through the place or everywhere, and a peril on a creature's tag add (`pack_adds`, `many_adds`, `through_adds`, `everywhere_adds`, `peril_stack_adds`), the rule "the whole party" counts by (`whole_rule`), what a new copy prints by rarity (`known_at_start`), the signs a debrief and a trader's part write (`debrief_signs`, `trader_signs`), the debriefs that complete a rare entry (`rare_debriefs`), and the Collegium's page prices by rarity and the clerk's rank for a rare one (`collegium_page`, `rare_page_rank`) |
| `trials` | Room trials (dispatch puzzle K6): the fee from the desk budget (`fee`, 10) and the days in the room (`days`, 1) |
| `cover` | Sent out hurt (dispatch puzzle K8): how many levels lower someone hurt, not badly, counts in every skill (`hurt_penalty`, 1) |
| `skills` | The dispatch puzzle's skills (stage K0): the highest level (`max_level`, 6), and the level each rank stands for (`rank_levels`: F 1, E 2, D 3, C 4, B 5, A and S 6), which a sheet with no levels written gets in its class's lead skill |
| `shortfall` | The dispatch puzzle (stage K1): the chance in 100 that a line fails for each level a party is short of it (`percent_per_level`, 8.33), the most it can be (`cap_percent`, 25), and how many levels short a line nobody covers counts as (`gap_levels`, 3) |
| `stake` | The dispatch puzzle (stage K1): what a failed line costs by its stake: the days a Time stake adds (`time_days`, 2), what each failed Reward stake multiplies the fee and loot by (`reward_factor`, 0.5), and the chance in 100 that a Blood stake failed on a gap kills the one it strikes (`gap_death_percent`, 25) |
| `puzzle` | The dispatch puzzle (stage K1): the default lines' rule (`rule`, `best`) and stakes (the first line's, `first_stake`, `job`; the rest, `other_stake`, `blood`; a hidden hazard's, `hidden_stake`, `blood`; the road's own, `route_stake`, `time`), and the tier each outcome is at the work and home (`tier_covered`, `tier_costly`, `tier_job`, `tier_death`) and on the road (`tier_road_clear`, `tier_road_costly`, `tier_road_job`, `tier_road_death`) |
| `debrief` | The debrief as beats (dispatch puzzle stage K4): the switch (`beats`, off in the tests' fixture; it needs `resolution.puzzle`) |
| `reading` | Reading at the desk (dispatch puzzle stage K3): the condition a piece has for each rune it was made with, which is also the size of a segment of it (`segment`, 3), what a wrong call costs (`wrong_call`, 3), and the stress a test puts on by its result (`stress`: `aligned` 1 when it lights, `neutral` 0, `opposed` 2 when it flares) |
| `items` | Items that grant and improve (dispatch puzzle stage K2): the switch (`enchant`, off in the tests' fixture; it needs `resolution.puzzle`), reading at the desk's (`reading`, K3, off in the tests' fixture; it needs `enchant`), the alchemy bench's (`alchemy`, K10, on in the game and off in the tests' fixture; it needs `reading`), what the bench's products are worth against the least their materials cost (`alchemy_worth_percent`, 125: a quarter on top; K-67), Unlucky's extra chance in 100 on a short line by its level (`unlucky`: for each level short, `per_level`, and on a gap, `per_gap`; nothing at level 1, 1 a level at 2, 5 and 5 at 3), what Unlucky cuts the loot to (`unlucky_loot_factor`, 0.5), the days Dawdle adds to each leg of the road for each level (`dawdle_days`, 1), and the armoury's set price (`price`: `base` 20, `per_boost` 30, `per_grant` 40, a maker's mark `maker` 20, and a curse down to `curse_percent` 50) |
| `persuasion` | How much of the dislike between two members each pooled point of Persuasion takes off (`friction_cut_per_point`, a third; never turning it to liking), and the pooled rating that halves what low spirits cost (`steadies_morale_at`, 2) |
| `deception` | What each pooled point of Deception adds to the chance in 100 of one more piece of loot when the work succeeds (`loot_chance_per_point`, 10), and the pooled rating from which a Triumph's loot is a step better (`better_loot_at`, 3) |
| `lore` | The morale each pooled point of Lore gives every member for each road layer done, at arrival (`morale_per_point_per_road_layer`, 1) |
| `stories` | The most story beats that can happen in one morning |
| `loot` | Extra loot for harder quests, what adventurers ask for it (a percentage of its value), how much more a grasping seller asks, how often a piece is worn or fine, and what each state is worth against a sound one |
| `trade` | How often a tradesperson visits and how much they carry, what they pay and charge at standing 0 and 100, how bills, waiting, and being sent away move standing, the commission on a sale, and where each greeting begins |
| `bargain` | The haggle itself: rounds, the terms a big and a small zone win, how many zones of each, their widths for a case that lands strong, fair, weak or backfires, what a miss and a weak or backfiring case cost in temper, where the mood words begin, the most terms before a bargain counts as hard, and how fast the needle sweeps (and how much faster each round) |
| `loot_bargain` | Haggling with a party: the least they take (a percentage of what the haul is truly worth, less for a loyal seller, more for one saving toward something), how a seller's Persuasion narrows the zones, their temper, and the loyalty, courage, ambition and morale that make each case land |
| `trade_bargain` | Haggling with a tradesperson: how much more they give per point of standing, the size of order that counts as big, and the standing a hard bargain or a walk-off costs |
| `debrief_talk` | How each member is judged at a debrief (skill on the job's real tags, rank against the job's, courage when a hazard was hidden, pressing on) and the bands that makes, the feelings that make friends and grudges, the Deception that makes a liar smooth, and how often talk from the road turns up a rumour |
| `search` | The news runner's risk and wound chance, how late a rescue may be and still save lives, its fit bonus, and its work days |
| `memory` | How memories fade: half-life by an event's size, the stretch for strong feelings, when a memory counts as faded or is strong enough to bring up, how hard fresh memories pull where morale settles (and the cap), the floors for defining memories (a bad injury, a friend's death, coming back from the dead, a first finished quest, a break-up), who counts as a friend, the strength of backstory, and each outcome tier's size; whether people misremember what they were at, by temperament (`misremember`), once they have had the memory `misremember_after_days` (7) |
| `bond` | Trust and liking toward the clerk: where they start, the trust lost when someone blames the clerk for a friend's harm, the trust at which a refusal with a reason is welcome, and the trust gained by confiding |
| `talk` | Patience for talk: the daily allowance and what moves it, and when it counts as low; the days before a line may be heard again; with `dialog.long_gaps`, how long a character's own line (or a stance or link line) is spent once heard, `spent_days` (84, a season), doubling with each hearing up to `spent_max_days` (168); the most trust and liking talk can raise in a day; the trust a guarded fact, a dread or a romance needs, and what pressing takes off (with `honesty.enabled` on, a guarded fact and a romance are weighed by `honesty` instead); how many quests and people show before "Others..." |
| `gossip` | Rumours at the hall's tables: whether they pass (`enabled`, off in the tests' fixture), whether staff remember and talk at their posts (`staff`, off in the tests' fixture), how many a person tells a day across the hall, the posts and the town, the base chance and what bond, sociability, discretion, juice, size, freshness and closeness add to it (and its cap), the juice an exchange overheard needs to be a rumour, the chances a retelling grows (more from the undisciplined), gets the reason wrong or the person wrong (more for someone held a grudge against), what sharing news does for spirits and liking, and how much of what the news does to feelings reaches a listener. Then the clerk's part: the trust a denial needs and what each other source adds to it, the trust a second failed denial costs, the liking asking them to drop it needs, how much news to pass on and how many rumours to quash a chat offers at most (`offered`), how many tellers back the clerk can be traced (`trace_links`), how strongly small news must sit with someone for them to pass it on (`small_news`: the juice under which news is small, the strength it needs, and the strength small bad news needs; off in the tests' fixture), and under `caught` what being caught out costs whom it was about and anyone else, and how much of a fading loss comes back a week |
| `reputation` | The clerk's reputation, on with `gossip.enabled`: how far a view of the clerk can go either way (`cap`), how much of a trust move learning of something moves loyalty (`loyalty_percent`), the views from which someone is warm (`warm_from`) and below which cold (`cold_below`), the trust at which someone tells the clerk what is said about the clerk (`say_trust_at`), and whether news of someone they hardly know counts in a view by the share closeness left of it, as the town's view of the guild does too (`heard_by_closeness`, off in the tests' fixture) |
| `repute` | The guild's repute: how far a townsperson's view of the guild, and the town's figure, can go either way (`cap`). Its standing (`enabled`, off in the tests' fixture): how much a town client or tradesperson counts in the town's figure (`client_weight`); the view from which a job always goes back into the pool at the month's refill (`refill_full_at`), and its chance in 100 at the bottom (`refill_least`); the figure at a month's end below which one slip fewer comes a day through the next month (`slips_below`); how far a tradesperson's standing settles each month (`trader_step`) toward where (`trader_home`, plus the figure); and the figures from which the month's summary words the town's regard as high (`high_from`), good (`good_from`), fair (`fair_from`) and poor (`poor_from`), and below which as low |
| `clients` | Clients as people: whether a client learns how their job went and is moved by it at the desk (`enabled`, off in the tests' fixture); how far a view at the cap moves a client's patience (`patience_percent`) and the most they will pay (`ceiling_percent`), either way, in percent; and the views from which a client greets the clerk warmly (`warm_from`), in a friendly way (`friendly_from`) and coolly (`cool_from`), and below which warily |
| `town` | The town: how many people it holds once the town maker has filled it (`size`), how far a made person's traits stray from the default (`temperament_spread`), and the liking a tie starts both sides at, by its kind (`tie_liking`). Downtime (`downtime`, off in the tests' fixture): the chance in 100 of going out by day (`out_percent`), more with a full purse (`out_full_purse`, from `full_purse` copper) or low morale (`out_low_morale`); a thin purse (`thin_purse`); the chance of going out of an evening (`evening_out_percent`), moved by sociability (`evening_sociable`) and less for the worn out (`evening_tired`) and the hurt (`evening_hurt`); how much a friend's choice (`friend_pull`) and a taste (`taste_lean`) weigh; how long a loss is mourned (`mourning_days`); what resting takes off tiredness (`rest_fatigue`) and work puts on (`work_fatigue`); the liking company gives (`company_liking`); how long tended kit counts (`tended_days`); a brawl's liking (`brawl_liking`), the stake at dice (`dice_stake`), a visit home's feeling and morale (`family_feeling`, `family_morale`) and a catch's coin (`catch_coin`); the chance in 100 behind every outcome (`outcome_percent`); the most a month of downtime should move coin or morale (`effects_cap`, 30, for the tests); and a debt's weekly morale (`debt_morale`) and the days before it is written down as unpaid (`debt_days`). Gossip in town (`gossip`, off in the tests' fixture): the chance in 100 a townsperson goes out of an evening (`townsfolk_out_percent`), moved by sociability as an adventurer's is; and on the night a week ends, the chance in 100 each group in town falls into talk, by day and of an evening (`week_end_talk_percent`, 0, so nobody; 100 in the tests' fixture). The family at the desk after a death (`kin_visits`, off in the tests' fixture), and what the guild pays for a burying when the clerk offers it (`kin_payment`, 20) |
| `onboarding` | Wenna's last week: how long it is (`days`), the clerk's purse at its start (`starting_purse`), the days the candle guard works (`guard_from_day` to `guard_to_day`) and how much stamped work it wants on offer before it brings a fallback (`min_open_work`; with the day in segments, only work that ends in a dispatch counts), how far it leans to requests in the hall late in the week (`hall_lean_percent`, from `hall_lean_from_day`), the worst a curated job can come home (`curated_worst_tier`), the fit from which it comes home at least `curated_safe_tier` (`curated_safe_fit`), and the loyalty at which someone comes to see her off (`see_off_loyalty`) |
| `dialog` | The dialog rework (`docs/design/dialog-direction-2026-12-04.md`), stage D1, each part off in the tests' fixture: gossip overheard in the hall as half-heard narration (`fragments`); one answer to a question about someone or about work, the one asked for (`one_answer`); an aside only when something about them has changed since the clerk last saw them, once a conversation (`asides_on_change`); a job "gone hazy" only when it was at least `hazy_after_days` (84, a season) ago, and never to a pressing question (`hazy_rule`). Stage D2: one thing a day on their mind, a memory they open with answered by the clerk (`one_thing`), and what a reply to it costs of their patience (`reply_patience`, 0). Stage D3: the question sheet's first page is how they are keeping, leads and business, and the rest is the index on the second page (`leads`), with at most `leads_shown` (3) leads from what the clerk learned in the last `lead_days` (28); follow-ups after an answer (`follow_ups`, with `one_answer`). Stage D4: news of someone else, and their own when no opener of their own fits, said as a plain fact then how they take it (`stances`), news on their mind from `stance_at` (25), someone close from a feeling of `stance_close_at` (4) and a rival from `stance_rival_at` (-3); an earlier job tied to it in place of the stance (`links`), remembered at `link_at` (40) or more. Stage D5: a heard line spent for a long gap, something plain said when there is nothing new, and the question off the sheet until there is (`long_gaps`); a glimpse of narration in the hall in place of a generic scene (`glimpses`). Stage D6: the cast's turning points (`turns`), at most one a person in `turn_gap_days` (84, a season). Stage D7: questions people ask the clerk (`questions`, with `one_thing`), one a person in `question_gap_days` (28), a shared one not again in the hall within `question_shared_gap_days` (7), an answer back once after `question_later_days` (10), and how an answer lands with them, as liking: `question_warm_liking` (2), `question_plain_liking` (0), `question_cold_liking` (-2) and `question_silence_liking` (-1). Stage D8: the shared answers in a chat said in the speaker's voice type as well as the default (`voiced_answers`). Dispatch puzzle stage K9: something on their mind as a short scene at the desk, from an event, in place of D2's opener (`minds`, off in the game and in the tests' fixture); see `minds` |
| `minds` | Something on their mind (dispatch puzzle K9, with `dialog.minds`): the days something waits to be brought up before it is dropped, and a request put off waits before it comes back (`wait_days`, 3) |
| `honesty` | Lies, dodges and holding back: whether they are on (`enabled`, off in the tests' fixture). Concealment: each privacy's weight (`privacy`), each kind of matter's stake (`stakes`), being pressed by someone with courage under `dislikes_pressing_below` (`pressed_dislike`), and being short of patience (`low_patience`). Telling: the most trust (`trust_most`) and loyalty (`loyalty_most`) add, and what a warm approach, a businesslike one about work, and pressing add. The gap at which the honest dodge and anyone else lies (`lie_gap`), what having a lie put to them adds to the stake (`contradiction_stake`), and the trust in the clerk someone named as a source loses (`named_source_trust`) |
| `resolution` | Quest resolution's switches: whether a quest with a distance resolves in three layers, the road out, the work and the road home, each with its own fit, roll, tier and harm (`layers`, off in the tests' fixture), and whether, with the layers, the party's field skills and attributes are pooled and count in every layer (`pooling`, off in the tests' fixture), and whether, with pooling, the party may see a hidden hazard coming and choose to push on or turn back (`hazards`, off in the tests' fixture), and whether, with hidden hazards, something may follow a party home (`return`, off in the tests' fixture), and whether, with pooling, the party treats its own on the road with its Medicine and the healing items it was lent (`medicine`, off in the tests' fixture), and whether someone misfiled grows at half rather than costing their party fit (`misfiled`, off in the tests' fixture), and whether a party meets its slip's lines with no fit and no roll (`puzzle`, the dispatch puzzle, stage K1; off in the tests' fixture) |
| `road` | A road layer's fit: its base (`base`, 105), what each day of the slip's distance takes off it (`per_day`, 5), and what each rank of the road's danger above the party's mean true rank costs (`per_rank_short`, 10; never a gain). With pooling, what each pooled point of Survival adds to both road layers (`survival_per_point`, 3), and how much each pooled point of Athletics shortens (or, below 0, lengthens) each way (`speed_per_athletics`, 0.15 of the distance) |
| `roads` | The road a quest takes when its file names none, for one day out, two, and anything further (`default_by_distance`) |
| `tiers_travel` | The road out's tiers, best first, the last catching everything below: each one's lowest margin, whether the party reaches the work (`reaches_work`), its harm and death chance, its extra days, whether it tires someone (`hard_going`), what it adds to the work's fit (`main_bonus`: Swift's 10, from a margin of 30), and, for a tier that stops the party short, the main tier it counts as (`counts_as`) |
| `travel` | The days a Retreat on the way home adds (`return_retreat_days`, 2) |
| `harm` | Harm across layers: the chance that someone badly hurt and harmed again dies (`stacked_death_percent`, 20), and what each member hurt (`carried_hurt`, -5) or badly hurt (`carried_badly_hurt`, -10) so far costs a later layer's fit. With pooling, what each point of Constitution modifier takes off the weight of 100 of being the one a tier hurts, or adds below 0 (`weight_per_con_point`, 10) |
| `armour` | The most soak armour and shields give one person on a trip (`max_soak_per_member`, 2) |
| `hazard` | Hidden hazards (`resolution.hazards`): the chance in 100 of seeing one coming for covering its tag (`covered_discover`, 20) and each point of strength above 1 (`covered_discover_per_point`, 10); what Perception adds at a pooled 1, 2 and 3 (`perception_discover`, 10, 40 and 75), Lore for each pooled point (`lore_per_point`, 5) and Animal handling or Locks and devices for each pooled point on their own tags (`specialist_per_point`, 15); the most the chance can be (`discover_max`, 95); and what a hazard costs the layer's fit: unseen and covered at strength 1, 2 and 3 or more (`undiscovered_covered`, -5, -3 and -1), unseen and not covered (`undiscovered_uncovered`, -10), and seen, not covered and pushed on (`pushed_on`, -5); and what every layer's fit gets back with hidden hazards on (`base_shift`, 3), since a party that turns back completes nothing |
| `return` | Trouble on the way home (`resolution.return`): the chance in 100 that something follows a party home, from a base (`encounter_base`, 25), each day of the slip's distance (`encounter_per_day`, 5), each rank the road's danger is above the job's true rank (`encounter_per_road_rank_above`, 5), how the work went (`encounter_by_tier`: Triumph -10, Clean 0, Costly 10, Retreat 20; a tier it does not name, worse than a Retreat, counts as the nearest above it), carrying what the party went to fetch or notable loot (`encounter_carrying`, 20, where the brief began at 10), and each pooled point of Stealth (`encounter_per_stealth`, -5, where the brief began at -10), held at 0 to `encounter_max` (90); and the worth in copper from which the loot a party brings is notable (`notable_loot_value`, 60) |
| `plots` | The villain's plots: whether the runner plays them (`enabled`, on; off in the tests' fixture; with no plots in `data/` it does nothing either way), and the most a plot can start worse than written, however its start modifiers add up (`most_worse_percent`, 90). Beats slide past the first `onboarding.days`. How long a stranger's line is heard in the hall (`passing_days`, 3), how many a day at most (`passing_per_day`, 2), how many days a placed ripple waits for an ordinary job to surface on (`ripple_days`, 7), what a bad result costs the morale of an adventurer tied to the job's client (`tie_morale`, -8), and the finale's night (P7): a rank harder for each `overflow_step_percent` (50) of a track's threshold over it, at most `finale_party_most` (4) sent to a part, and for each townsperson living in a fallen place one draw: killed under `finale_killed_percent` (10; `finale_disaster_killed_percent`, 35, in a disaster), else hurt under `finale_hurt_percent` (40); and recon (P9): the chance of being seen lowered `recon_stealth_percent` (10) for each point of the party's pooled Stealth, and `recon_spotted_awareness` (1) added to the villain's awareness when they are |
| `custom` | A request of the guild's own (plot P3 brief, 10.2): what sending a party costs the desk budget for each day out, for the whole party whatever its size (`fee_per_day`, 20) |
| `kit` | With `resolution.medicine`, how many healing items a party uses at the end of each layer, after field treatment (`uses_per_layer`, 1) |
| `medicine` | With `resolution.medicine`, the chance in 100 that a party at Medicine 3 brings home badly hurt, once a quest, someone who would die (`save_life_percent`, 25) |
| `herbs` | With `resolution.medicine`, the pooled Survival a party needs to find a bundle of herbs on a road layer whose tags Survival supports (`survival_needed`, 2), and how many days herbs carried home keep before they spoil (`spoil_days`, 7) |
| `gear` | Whether, with hidden hazards, an item someone carries that helps a visible tag nobody covers stands in for it at strength 1 (`covers_visible_tags`, off: B32 gives gear cover against hidden hazards only; the balance tool can try it) |

`fit.max_armoury_bonus` caps what kit from the armoury adds, and each row of
`tiers` has a `loot` count.

**The tests do not read `data/tuning.json`.** They use their own copy of the
brief's starting values, `tests/fixtures/tuning_brief.json`, so tuning the game
never breaks them. If you add a new key to `data/tuning.json`, add it to the
fixture too; a test checks that both files have the same keys.

The other data files hold content:

| File | Holds |
| --- | --- |
| `data/classes.json` | The ranks, the eight tags (with their on-screen label, the debrief line used when a tag was a hidden hazard, where loot from that kind of job comes from, three rumours a client may pass on, and the `attribute` the tag brings on a quest with pooling, `casting` for Arcane), the 12 classes, the attribute each casting class casts with (`casting`), and the skills each class grants and at what level (`grants`, stage K0, the grants at 2 in draft) |
| `data/field_skills.json` | The ten field skills, under `skills`, each with what it does on a quest with `resolution.pooling` on: the tags it `supports` and in which layers (adding its pooled rating to a covered tag's strength), the tags whose gap it `softens`, the tags it `discovers` (`any` for every tag) and, if it does, what it adds to the chance of seeing a hidden hazard coming (`discover_points`, a tuning key: a number for each pooled point, or a list for a pooled 1, 2 and 3), the attributes whose fall from a condition lowers it (`lowered_by`), and its own effect, which names a tuning key (`road_fit_per_point`, `speed`, `friction`, `loot`, `morale_per_road_layer`, `encounters`) or is `true` (`herbs`, `medicine`, for a later stage). Checked by `FieldSkills.validate` |
| `data/skills.json` | The dispatch puzzle's 24 skills (stage K0), in draft: each with its `name`, the quest `tag` it covers (three to a tag), and its two `aspects` (no two skills share a pair). `data/aspects.json`: the seven aspects, each with its `opposite` |
| `data/return_trouble.json` | What can follow a party home (stage Q5), in draft: for each of a job's tags (`quest_tags`), what it can send after the party, each `{"tag", "weight", "line"}` with the tag of the hazard it becomes on the road home and the line the lead tells at the debrief; the line for each tag a road's own `encounters` can bring (`road`); what a party carrying something can meet (`carrying`, bandits); and `threats`, for overarching threats to add to as they advance (none yet), each with the `source` whose raise of a road (Q7) brings it onto that road's way home. Checked by `ReturnTrouble.validate` |
| `data/road_notes.json` | What the desk hears said of a road (stage Q7), in draft: what a party back from it says (`debrief`: by the road out's tier when it turned them back, by the road home's tier, by the tag of what followed them home, and `carrying` for bandits), what a client or a tradesperson has heard of one (`heard`, by the tag of one thing met on it, and `worse`, for a road a threat has made worse), and the line each says (`client`, `trader`, with `{road}` and `{words}`), and the tags of what followed a party home that move about, with `carrying` for bandits after the loot (`moving`: with the clerk's map, regional map M5, a marker of one goes where it was seen last), and what a party says of something it noticed off its road (`seen`, regional map M7: `clear` words by tag, `vague` words, the `hint` out and home, the clerk's `question`, and the `detail`, clear or vague, with `{place}`, `{words}` and `{Words}`; and with the world seeded, regional map M8, the `hint` and `detail` for what a party `found` at the wrong place), and what a party back from a mission of the guild's own says of it (`mission`, regional map M9: `looked`, `done`, `failed` and `nothing`, with `{place}`, `{words}` and `{Words}`, and the day's `thanks`, `paid` or `thanked`, with `{place}` and `{amount}`). Checked by `RoadNotes.validate` |
| `data/quests/` | 48 quests, one file each named by its id (`q001.json`), ranked F to C, each with its client and, for some, the client's own rumour about a hidden hazard. The client is the id of a townsperson who is a client; seven whose client is passing through give a name and an about instead. The pool is drawn in file-name order. Each also has `place`, `cause` and `season`, `""` for none: nothing reads them yet, and `Quest.validate` checks them. The old `threat` field is retired (plot stage P1): quests made from plots are given their `plot`, `beat` and `slip` by the game, and `Quest.validate` refuses any of the four in a quest file. Each quest out of town names its `road` (one of `data/roads/`), and may also give `road_tags` and `return_tags` (what its road asks each way, in place of the road's own tags), `road_hazards` (`[{"tag", "layer": "travel" or "return"}]`, a hidden hazard waiting on the road; with the layers off it is one of the job's hidden hazards), `retrieve` (true when the job is to bring something home, so a bad way home undoes it), `at_risk` (true when people's lives are at stake, a missing child or a besieged farm, so a heroic member goes on past a hidden hazard; no quest sets it yet) and `road_draft` (true while its road is a first guess) |
| `data/roads/` | The eight roads out of Thornwick, one file each named by its id: its `name` as a sentence has it ("the Fenn road"), its `danger_rank` (a rank letter, never shown), its `tags` (what it asks of a party both ways), `encounters` (`[{"tag", "weight"}]`, what can follow a party home when the road's danger is above the job's true rank), `raised_by` (what makes it worse: `{"source", "by": ranks, "from_day"}` entries, which the campaign's own raises join; none yet) and `draft`. A quest that names no road takes `roads.default_by_distance` for its distance. Checked by `Roads.validate` |
| `data/remedies/` | Monster remedies (stage Q6b), in draft, one file each named by its id: its `name` and `picture` (no longer drawn from: the drawings are in `ui/art/item_pictures.json`), its shelf (`category`), the monster `part` it is made from (a loot item), the tradesperson who makes it (`maker`) and its `cost`, what it does without Medicine and with it (`effect`, `with_medicine`: `regrow` grows back one of the losses in `restores`), its `side_effect` (`{"condition" or "mark", "percent"}`, a mark being a lasting condition), `description` and `used_line`. Each is an item as well, a healing item worth its cost. A tradesperson offers to make one, beside their goods, when they visit with `resolution.medicine` and the guild holds the part. Checked by `Remedies.validate` |
| `data/villains/`, `data/plots/` | Not there yet. The one villain (`data/villains/<id>.json`) and the plots (a folder each: `data/plots/<id>/plot.json`, `facts.json`, `beats/`, `ripples/`, `finale.json`), as the Campaign Workbench exports them, format 1. Read by `PlotContent.read` and checked by `PlotChecks` whenever they are there; see `docs/content/writing-a-plot.md` |
| `data/places/` | The places of the world, one file each named by its id: the town the guild stands in (Thornwick, marked `home`) and its twelve places in town, each with how many sit at a table there (`meets`) and what can be done there of an evening or a day out (`offers`, activity ids). Checked by `Places.validate` and `Activities.validate` |
| `data/townsfolk/` | The town's 56 written people who are neither adventurers nor staff, one file each named by its id: each in town tied to someone the game knows, and 28 of them clients in the country, who need no tie, with what they are to the guild (`roles`: client, tradesperson, landlord or family), whether they live in town or the country (`reach`), and the household made around them. Checked by `Townsfolk.validate`; see `docs/content/townsperson.md` |
| `data/town/` | What the town maker fills Thornwick with: `households.json` (the households around a townsperson, the ties for an adventurer with nobody in town, and the people the quests mention) and `names.json` (names for each people). Checked by `TownMaker.validate`; see `docs/content/household.md`. Also `activities.json`: what adventurers do with free time, one record per activity, with where and when, what it needs, how it is weighed, what it does every time and what may come of it. Checked by `Activities.validate`; see `docs/content/activity.md` |
| `data/adventurers.json` | The six adventurers on the roster from day 1: greetings, goodbyes, and their backstory facts, and, in draft (`draft_fields`), their attributes, field skills and kit with armour. Also the lines anyone says when their sheet has none of its own (`injury_lines`, `default_voice`), and how anyone takes what happens to them (`default_reactions`) |
| `data/cast/*.json` | The twelve characters who come to the desk to sign up, one full character sheet each |
| `data/talents.json` | What each talent does, as effects the game knows (see below) |
| `data/dialog/quest_intake.json` | The conversation at the front desk |
| `data/dialog/sign_up.json` | The conversation at the sign-up desk |
| `data/dialog/work_request.json` | Someone from the hall asking for work, or to go out with someone next time, or not to |
| `data/dialog/adventurer_talk.json` | The chat in an adventurer's file: a hub of topics, Business, and lines drawn from the line bank |
| `data/dialog/debrief.json` | A returning party's debrief: the gist, the questions about the job, the party and the haul, and the haggle, or for the guild's own work its worth (regional map M9) |
| `data/dialog/trade_talk.json` | Talking terms with a tradesperson over a bill of sale |
| `data/replies/` | The clerk's replies to what is on someone's mind (dialog D2), in draft, one kind of event per file named by its id: the event types it answers, what a reply that asks is answered as, and the replies, each with its approach and whether it asks or nods. See `docs/content/reply.md` |
| `data/minds/` | Something on their mind (dispatch puzzle K9), in draft: `kinds.json`, the kinds of event that put something on someone's mind, and a file per kind with its scenes, each ending in a request, a confession or a lead. See `docs/content/mind.md` |
| `data/leads/` | How the clerk words a lead (dialog D3), in draft, one wording per file named by its id: the kind of thing learned it words, the events and parts it is for, what it asks about, and the words. See `docs/content/lead.md` |
| `data/stances/` | How someone takes news (dialog D4), in draft, one stance per file named by its id (worry, pride, envy, grief and so on): the situation it holds in, its weight, and its shared lines by voice type. See `docs/content/stance.md` |
| `data/voices/` | The shared voices generated adventurers speak stance lines in (dialog D4), in draft, one per file: the temperament that gives it, and the order they are tried in. See `docs/content/voice.md` |
| `data/facts/` | The plain sentence that says what happened (dialog D4), in draft, one event type per file named by the type: its fact lines, for the speaker's own news and anyone else's. See `docs/content/fact.md` |
| `data/misremembering/` | The ways people misremember what they were at (MEM-7), in draft, one per file: the temperament it takes, the parts it is for, what it changes (a step up or down a scale, blame moved off them, facts set) and how often. See `docs/content/misremembering.md` |
| `data/glimpses/` | What the clerk sees two people at a table do (dialog D5), in draft, one interaction per file: a line of narration by what is true of the pair, seen in place of a generic scene. See `docs/content/glimpse.md` |
| `data/turns/` | The cast's turning points (dialog D6), in draft, one per file named `<who>.<name>`: what must have happened to them, the beat that plays, what changes for good, and the lines and voice said from then on in place of some of theirs. See `docs/content/turn.md` |
| `data/questions/` | The questions people ask the clerk (dialog D7), in draft, one per file: shared ones asked by the generated people in their voice types, and the cast's own (`<who>.<name>`) in their own voices; when each is asked, the clerk's two or three answers, how each lands, what they say back, and what some say when the answer comes back. See `docs/content/question.md` |
| `data/talk/topics.json`, `data/talk/approaches.json` | The chat's topics (heading, label, patience cost, and what the clerk says to raise each in each approach) and its three approaches (patience, liking and trust, and the temperament rules for how each lands). The `talk` topic ("What's the talk?") also holds the words for each soft reason a rumour may give (`reasons`). The `work` and `person` topics say what each of their wordings asks (`aspects`, one for each line in `ask` by approach: `seek` or `avoid` for work; `feeling`, `work_with` or `trouble` for a person), so the answer is to the question asked (dialog D1). Under the Roads heading, with the clerk's map growing (regional map M6): `roads` ("Anything on the roads?") and `road`, one for each road, with `{road}`. Under the Gossip heading: `pass`, `invent`, `deny`, `correct` and `drop`, whose labels and words fill `{gist}` |
| `data/lines/generic.json` | The lines anyone may say: the fallbacks for every topic and every remembered event, mood asides, and a `rumour` line for every tellable event as heard, as seen, and about oneself. Some are written by voice type (a `voice` condition), for the generated people: the plain lines and, with `dialog.voiced_answers`, the answers in a chat (`generic.voiced.*`). Also the words for the desk's answers to a request for work (`answers`), used in the clerk's file, and how a client with a history greets the clerk, by band (`client_greetings`), checked by `Clients.validate` |
| `data/lines/exchanges.json` | What two people say to each other at a table when the clerk listens in: a generic exchange for every interaction in every liking band, so nothing is unsayable. A sheet's `exchanges` adds ones written for a pair (see `sim/exchange_bank.gd`) |
| `data/talk/inventions.json` | What the clerk can make up about someone: eight templates, four unkind and four favourable, each a tellable event type with the part whom it is about plays, the other person's part or the job it needs, its facts, its label, its gist, and the clerk's words for telling it and others' for passing it on (see `sim/inventions.gd`) |
| `data/talk/promises.json` | The six promises the clerk can make: the clerk's words, how the file lists each, the dispatch form's warning, and how many days each runs (see `sim/promises.gd`) |
| `data/dialog/farewell.json` | Someone come to say goodbye: why, and the clerk's three answers |
| `data/dialog/kin.json` | Someone come about a death: who they are, and the clerk's three answers |
| `data/dialog/staff_talk.json` | Talking to a member of staff (R8): a waiting scene and its answers, how the room is, what they can be asked, goodbye |
| `data/events/` | The 71 event types, one file each named by its type: the parts people play, which are the clerk's, how each part feels (the base feeling), what the clerk's file says of it, and what it does to how the people in it feel about each other. A record also marks which facts are soft (they can differ between tellers) and which are hidden from the clerk; every other fact is hard and never drifts. A tellable type (43 of them) is passed on as gossip: it has a `juice` from 1 to 5, a `witness_subject` (whom the news is about), how hearing of it feels (`heard_of`), the news in a few words for the clerk's choices (`gist`), and may give a soft fact a `scale` to grow along or a list of wrong `reasons`. A type the clerk has a part in may have a `reputation`: how it counts toward the view of the clerk of whoever it happened to and of anyone else who knows of it. A type may also have a `repute`, how it counts toward a townsperson's view of the guild (10 of them). Checked by `EventLog.validate`; see `docs/content/event.md` |
| `data/memory/appraisal.json` | How people feel about what happens to them, beyond each event type's own base feeling: temperament rules, tastes, and closeness (see `sim/memory.gd`) |
| `data/relations/interactions.json` | What can pass between two people at a table: each exchange's weight and what it does to how they feel (see `sim/hall_life.gd`). `gossip` has weight 0: it is never picked, only put in place of the pair's exchange when a rumour is told |
| `data/items.json` | The item categories, every piece of gear, consumable, healing item and loot (its value, what it helps against and by how much, and any wounds it soaks, for the party or, with `"soak_for": "wearer"` (the shields), only for whoever carries it; from R7, whether it is magical, what it does and whether it is cursed; from stage Q6, for a healing item, what it does without Medicine and with it (`heals` and `heals_with_medicine`, effects `Medicine` knows), the debrief's line when it is used (`used_line`, with `{on}`, `{where}` and `{last}`), and `found` for the herbs a party finds on the road; for the surgeon's kit, what it adds to a party's pooled Medicine, `medicine_bonus`; for the healing draught, what it was worth before, while `resolution.medicine` is off, `value_without`, and for whatever the alchemy bench makes, what it was worth before, while `items.alchemy` is off; and for the monster parts the remedies are made from, and crayfish shell, the alchemy bench's dry Water material, `needs`, the switch without which they are never found; from stage K2, an enchanted piece's `enchant` (its skill, or a pair of `aspects` on a spare cell, its `grants`, `boost` and `mark`), the `rank` of a found piece, below which a job never finds it, and `plot` for a piece no loot table holds; from stage K3, for a monster part that serves under the glass, the aspect of the reagent it serves for, `reagent`; from stage K10, for a material the alchemy bench takes (the hides, parts, salvage and herbs a party brings home, and the herbs picked on the road), its `aspect` and whether it is `dry`), which loot each tag gives, the armoury at the start of the month, and the healing items it holds as well with `resolution.medicine` (`starting_armoury_medicine`). Checked by `GameData`, `Medicine.validate` and `Enchant.validate` |
| `data/traders.json` | The five tradespeople: their starting standing, how they haggle (`bargain`: their temper, the most they give at standing 0 in percent, how much narrower they make the zones, and the cases they are soft and hard on), what they buy and at what share, what they sell (some only to friends, and some, the new healing items, only with the resolution switch they name in `needs`), and their greetings by how they feel about the guild |
| `docs/cast/*.md` | The same twelve characters as design documents, for reading. A test checks that each one's "At a glance" table agrees with its JSON |
| `docs/staff/*.md` | The five staff as design documents, from the Guild Staff doc (R8). A test checks each against its record: at a glance, temperament, attributes, field skills, regard, what moves them, and the arc's beats |
| `data/exams.json` | Every rank's exam: its venue (the guild or away), days, the moves allowed, and its parts and rounds, each testing a skill, attributes, a temperament or talents |
| `data/desks.json` | The other desks that nominate for the examiner (Fenn Odo, and two placeholder names), and the names their nominees are drawn from |
| `data/fixtures.json` | The fixtures the rooms can be fitted with (R3): each one's room, cost, what it does, and the rooms phase its effect belongs to; one marked `story` comes only with a story (Thole's quiet room, R8) |
| `data/renamed.json` | Names changed after saves were written (the Warden, once Hester Lune, and the coworker once called Odo Fenn), old and new, and the text that keeps an old name; the save step from version 9 applies them |
| `data/furnishings.json` | The furnishings for the clerk's room (L7): each piece's name, price in copper, size (a large one takes both hands), the tradesperson who sells it, and its description |
| `data/staff/*.json` | The staff: Sister Thole, for exams Hugh Tallis, Jory Brask and Thava Sorn, and Mirabel Lune, the Warden, who keeps the Magic Room. From R8 each is a full sheet, mirroring its document: at a glance, description, history, temperament, attributes, field skills (and fighting or arcane skills), belongings, what moves them (each row with the move the code fires), regard for the cast and the staff, voice, hidden factors, and the arc as beats with their conditions, scenes, choices and effects; what they can be asked in talk; and, for Hugh, Lark Penhallow's record |
| `data/staff/wenna_coll.json` | Wenna Coll, the outgoing clerk: a member of staff who holds the post `outgoing_clerk`, with her voice, her first question as a scene, and her farewell. She is in a campaign only when it begins with the tutorial |
| `data/onboarding/start.json` | The tutorial week's start state: the two parties already out and what each is on, the day the staged quarrel breaks, and the rest of what `Onboarding.lay_out` reads |
| `data/onboarding/quests/` | The week's 25 curated quests, one per file: the scheduled town jobs (each with the day it arrives and how) and the fallbacks' walk-in jobs. A client is a town client's id where the words match their record, as in `data/quests/`, or a block |
| `data/onboarding/lessons/` | The 59 lessons, one per file (`docs/content/lesson.md`) |
| `data/onboarding/fallbacks/` | The eleven fallbacks the candle guard draws on (`docs/content/fallback.md`) |
| `data/onboarding/quarrel.json`, `targets.json` | The staged quarrel's sides and lines; and every key a lesson may point at |
| `data/onboarding/segments.json` | The tutorial week with the day in segments (dispatch puzzle K7), in draft: fields laid over `start.json` (`start`), curated quests' `onboarding` blocks (`quests`) and lessons (`lessons`), read only while `calendar.segments` is on |
| `data/onboarding/automatic_rooms.json` | The tutorial week with the rooms running themselves (dispatch puzzle K8), in draft: lessons' fields laid over the week, after `segments.json` when that is laid too, read only while `rooms.automatic` is on. A lesson it marks `retired` does not load |
| `data/reports/exam.json` | Exam report templates, for the clerk, Hugh and Thava |
| `data/tests.json` | The eighteen attribute test formats (R4): each one's attribute, room, body or mind, proctor, time, cost, what it needs to suit someone, what moves its score (fit), what it can catch and on what chance by the proctor's skill, the conditions a body test can leave, and the Oral's, the Panel's and the Angry Client's questions; with the default catch chances and the tags each attribute's weakness bears on |
| `data/reports/test.json` | Attribute test report templates, in Hugh's and Jory's voices |
| `data/drills.json` | The drills (R6): each one's room, beats and what each reads, Jory's twist and the beat he sets it off at, and what it can leave; the twists; the report's headings; and the words for incidents, the report and supper |
| `data/charter_names.json` | The names a chartered party can take (R6-2) |
| `data/reports/yard_log.json` | Jory's yard log lines (R5): a gain in each attribute, progress and a new rating in a skill, retraining, a capped focus, a strain, working alone and sparring; and Mirabel's, for casters training in the Magic Room, with an accident (R7); and each one's `stalled`, added to a misfiled trainee's line with `resolution.misfiled` (stage Q8, in draft) |
| `data/reports/debrief_layers.json` | A quest party's debrief told in parts (stage Q9), in draft: each part's heading; the road by each tier each way, and how a fight on the way home went (`fought`); each tag's words for a hazard ("the armed men"); a bank of lines for a hazard seen, turning back, pushing on and a split, whoever went on or held back, a skill that covered a tag or softened a gap, the road found, the tales told, someone who slowed the party, herbs found, each field treatment, armour that took a blow, kit that helped and kit never needed; a party that lost heart on the way and turned for home (`lost_heart`) and one that found nothing where it thought the job was (`found_nothing`, regional map M3) or something other than the job (`found_other`, M8); and the answers to "How was the road?" and "Did anyone see it coming?". A sheet's `voice` may give someone their own lines for a bank, as `debrief_<bank>` |
| `data/reports/puzzle.json` | The dispatch puzzle's words (stage K1; quest slip brief QS1). Approved by David on 18 December 2026: a line's two rows, what it asks (`line`, "{tag} {level}, {rule}"; `line_hidden` for a level the client did not give) over what a shortfall risks (`risk`, "if short, {risk}", from `risks`; `was_hidden` for a line a debrief found), the two in one row (`text`), each rule in words (`rules`) and the key to them (`key`), and the gauge's hovers (`window`, each line's, and `dial`, its levels met). In draft: the hover for a line nobody has whose level was not given (`window.nobody_hidden`, quest slip QS5), each stake as the books name it (`stakes`), the party a slip takes (`party`), the file's heading for skills (`skills`) and the slip's heading once a party has debriefed the job (`found`, K4). Each line's cover at the counter and the gauge's line under them (`cover`, `gauge`) went with QS5, which shows them on the gauge at the desk. With the facts on (K5): an empty line (`facts.empty_line`), and the Bestiary page's heading, pack words, count rule and map rules, with the terrains' names |
| `data/reports/enchant.json` | An item's card (stage K2), in draft: its skill, or `no_skill` for a piece on a spare cell, its grants and boost, each mark (`marks`, a Tithe that takes nothing as `tithe_nothing`), and the day's log lines when the temple lifts a curse (`lifted`) and when Hunger breaks a piece (`broke`) |
| `data/reports/segments.json` | The day in segments (dispatch puzzle K7), in draft: the segments' names (Morning, Afternoon, Evening), the word once all are spent, the candles' tooltip and the words when a dispatch finds none left |
| `data/reports/beats/<skill>.json` | The debrief's beats for one skill (dispatch puzzle K4), in draft: `skill`, and a list each of `covered`, `near_miss` and `failed` lines, said by the lead with `{name}` (who was counted on the line, the lead as "I"), `{item}` and `{tag}`. One file for each of the 24 skills |
| `data/reagents.json` | Reading at the desk's reagents (dispatch puzzle K3), in draft: seven, one for each aspect, each with its `aspect`, `name`, `rarity`, `price` (or, for one with none that the alchemy bench makes, its `value` in the stores), who sells it (`sold_by`, a trader's id, or none), the two aspects it flares against (`opposed`), a `picture` (no longer drawn from: the drawings are in `ui/art/item_pictures.json`) and a `description`; how many of each a seller brings a visit (`stock`), the measures the stores start with (`starting`, by aspect), and Arcane on the road (`road`: the `tag`, and by the best level in it, how many unread pieces it reads on and how many runes on each). A reagent with a price, or one the alchemy bench makes, is also an item, of kind `reagent`. Checked by `Reading.validate` |
| `data/processes.json` | The alchemy bench's processes (dispatch puzzle K10), in draft: the item categories its materials come from (`categories`), and four processes, each with its `name`, `tool`, the drawing of its tool (`picture`), the `form` it makes and its `form_name`, how many materials it `takes`, whether each must be `dry`, and whether they must share an aspect (`same_aspect`). Checked by `Alchemy.validate` |
| `data/recipes.json` | The alchemy bench's recipes (dispatch puzzle K10), in draft: each with the item it `makes`, its own `aspect`, and what it `needs`, each a `form` and an `aspect` (`opposite` for the opposite of its own, or none for any). The seven reagents, one each, and redesign 20.3's seven healing and other items. Checked by `Alchemy.validate`, which also holds each product to what its materials cost and a quarter (K-67) |
| `data/reports/glass.json` | The words of reading at the desk (dispatch puzzle K3), in draft: an unread piece's card (`unread`, `unread_some`, with `{count}` and `{lit}`), what a test did (`results`: `lit`, `neutral`, `flare`), a rune burnt out (`destroyed`), a piece broken (`broke`), a call right or wrong (`right`, `wrong`), a piece with nothing left on it (`plain`, `plain_card`), Arcane on the road (`road`, `road_one`, `road_more`), the sheet's headings (`sheet`) and the names of the rune kinds (`kinds`) |
| `data/stones.json` | The appraisal stones (dispatch puzzle K6), in draft: each one's `name`, `text`, the attributes it `reads`, whether it is held at sign-up (`at_sign_up`, one is), its `cost` from the desk budget and the clerk's rank it needs (`rank_needed`) |
| `data/trials.json` | How the guild proves a skill (dispatch puzzle K6), in draft: the bout at sign-up (`bout`, its tag and room) and the room each tag's trial is held in (`rooms`) |
| `data/reports/knowledge.json` | The words of what the clerk knows (dispatch puzzle K6), in draft: the file's attributes and the day and way a skill was proven, the bout's and a trial's reports, a trial's option and detail on the Send to chit, the stones' options, and the desk's refusals |
| `data/reports/automatic_rooms.json` | The words of the rooms that run themselves (dispatch puzzle K8), in draft: the day's log when Sister Thole sees to someone and when the temple is sent for, the temple's offer, how the job's slip writes someone sent out hurt in its party ("Bryn Ashdown, hurt", `hurt_mark`, which took the place of the gauge's note, `hurt_gauge`, with the quest slip's QS5; QB-7), training's options, details and reports, and the desk's refusals. `data/treatments.json` marks the treatments she gives herself (`automatic`) and those the temple replaces (`retired`) |
| `data/bestiary/` | The bestiary (dispatch puzzle K5, K5a), in draft, one creature per file (`docs/content/creature.md`): its `name`, `kind`, `rarity`, `folk_names`, `signs` (ids into `signs.json`, which holds their words), where it `lives_in`, what it `calls_for` by force and by bargain, its usual `group`, `look_alikes`, `parts` and `lore`. 90 creatures |
| `data/perils/` | The book of perils (dispatch puzzle K5a), in draft, one peril per file (`docs/content/peril.md`), with `signs.json`: where it is `found_in`, what it `calls_for`, how far it `runs` and its `salvage`. 30 perils |
| `data/reports/books.json` | The two books' words (dispatch puzzle K5a, K5b), in draft: each book's heading, title, kinds, how it says where an entry lives and how many or how far, its labels and index headings, and what both share: a line, the counts, folk names, look-alikes, parts, hearsay, the day and source of what the clerk learned, the places' names, and the Collegium page's words: its offer on an entry's page (K5b), why it is refused, and the day book's line |
| `data/reports/debrief_beats.json` | The words every beat shares (dispatch puzzle K4), in draft: the line after a covered one a piece helped (`with_item`), what a failed line's stake cost (`stakes`: `time`, `reward`, `blood` as `hurt` or `spared` by whether anyone came to harm there, and the job's by the layer), and a line nobody could try, by tag (`nobody`, each `near_miss` and `failed`) |
| `data/reports/repute.json` | The town's regard for the guild on the month's summary: the line's name and words for each of five bands |
| `data/reports/review.json` | The monthly review's words: each part's name and a line for good, fair and poor, each result, and what follows (a mark against, a promotion, a warning struck off, a warning, formal notice, dismissal, and the clerk's rank) |
| `data/reports/reading.json` | Mirabel's reading reports (R7): the Font, the Circle and the Lantern, her reasons and margin, an accident, her signature; the sources, the signs of where someone has been, and the words for arcane work |
| `docs/design/*.md` | The next build plan and step A's brief, the rooms build plan, and the conversation system's requirements and the build brief for its first stage |

### Weigh a change with the balance tool

`tools/balance.gd` plays the starting six and the twelve cast against every
quest (the board's and the tutorial week's) many times over, and reports how
often each kind of party completes the job, comes home hurt or badly hurt,
or dies. Each stage of quest resolution
(`docs/design/quest-resolution-build-brief.md`) is tuned with it before it
merges. It plays the game's own tuning, `data/tuning.json`, so run it again
after changing a number there to see what the change does:

```bash
godot --headless -s tools/balance.gd --path . -- --rules today
```

It takes a few seconds and writes `docs/balance/<date>-<rule sets>.md`, with
the same figures in a CSV beside it. For each quest it builds four parties
from the roster by fixed rules: **fair** (their mean rank is the quest's,
every visible tag is covered, and they are the slip's size), **weak** (one
rank short), **strong** (one rank over) and **thin** (fair, but one tag
uncovered). Nobody has relations, and chemistry and talents come only from
the sheets, so the figures show the rules and not one campaign's history.
The same options always give the same report.

| Option | What it does |
| --- | --- |
| `--rules today` | The rule sets to compare, by name, separated by commas. `today` is the game with every rule the brief adds turned off; each later stage adds its own (`RULE_SETS` in `tools/balance_sim.gd`): `layers` (stage Q2) turns on the three layers and the roll of 100, `pooling` (stage Q3) pooling as well, `hazards` (stage Q4) hidden hazards a party may see coming, and `return` (stage Q5) trouble on the way home, and `medicine` (stage Q6) the party treating its own, and `misfiled` (stage Q8) misfiled growth in place of the fit penalty, and `all` (stage Q9, which adds words only) every switch. With more than one, the report opens with each against today, where each kind's trips went wrong (turned back on the road, failed at the work, or lost the loot on the way home), and whether it meets the brief's targets. A rule set with pooling also gets the field skill checks (below), one with hidden hazards the hazard checks and a "Hidden hazards" section, one with trouble on the way home the Stealth check and a "Trouble on the way home" section, and one with medicine the medicine checks and a "Medicine and the kit" section |
| `--runs 200` | How many times each party goes out on each quest, each with its own roll |
| `--ranks` | Lets anyone be played a rank below or above their own, skills unchanged, so more parties meet the rules exactly |
| `--kit none,best,full` | The lent kit to compare: none, the one armoury item that helps most, or a helping item for everyone |
| `--cohesion 0,20,-20` | Chemistry added to every party, to compare |
| `--seed 1` | The seed the runs' rolls come from |
| `--name baseline` | The report's file name, in place of the date and the rule sets |

Each option may also be written `--runs=200`. `docs/balance/baseline.md` is
today's rules, written with `--rules today --name baseline`, and
`docs/balance/q2-layers.md` the layers against today, with the values stage
Q2 chose (`road.base` 105, and a Swift road from a margin of 30 adding 10 at
the work), written with `--rules today,layers --kit none,best,full
--cohesion 0,20,-20 --name q2-layers`. `docs/balance/q3-pooling.md` adds
pooling, with the value stage Q3 chose (`pool.base_shift` -7), written the
same way with `--rules today,layers,pooling --name q3-pooling`, and
`docs/balance/q4-hazards.md` hidden hazards against pooling and today,
with `--rules today,pooling,hazards --name q4-hazards`, and
`docs/balance/q5-return.md` trouble on the way home against hidden hazards
and today, with `--rules today,hazards,return --name q5-return`.
`docs/balance/q6-medicine.md` is medicine against today, with `--rules
today,medicine --name q6-medicine`, and `docs/balance/q8-misfiled.md`
misfiled growth against medicine and today, with `--rules
today,medicine,misfiled --name q8-misfiled`. `docs/balance/q9-all.md` is
every rule against today, with `--rules today,all --name q9-all`, the check
that quest resolution is done. `docs/balance/m1-region.md` is the regional
map's stage M1 against every rule and today, with `--rules today,all,map
--runs 200 --kit none,best,full --cohesion 0,20,-20 --seed 1 --name
m1-region`: with every quest's distance from the map, a fair party completes
76.5% against every rule's 81.5%, and is away 5.4 days against 3.8, the
longer trips the map gives. `docs/balance/m3-nav.md` is stage M3's walks
against the map alone and today, with `--rules today,map,nav --runs 25
--kit best --cohesion 0 --seed 1 --name m3-nav` (25 runs a party, to
finish in ten minutes): walking each trip cell by cell on the old
survey's shortest way, a fair party completes 83.4% against the map's
83.3%, turns back on the road 5.2% of the time against 5.0%, and is away
5.8 days against 5.4. `docs/balance/m10-charted.md` is the same run once
stage M10 charted the whole map from the start (`--name m10-charted`):
with no blank country to cost a day or a doubt, a fair party walking its
trip completes 84.7%, turns back on the road 3.6% of the time and is away
5.5 days, against M3's 83.4%, 5.2% and 5.8; the map alone is as it was.
The balance tool walks a quest's plain route, with no clerk's plan and no
argument.

For each rule set with pooling, the report's "Field skills" section plays
the brief's checks for stage Q3 (`SKILL_CHECKS` in `tools/balance_sim.gd`):
the same parties with the same rolls, once with one field skill at 0 for
every member and once with the first members given it. A Survival expert
and a helper (3 and 1) in fair parties on roads that ask for Wilderness;
someone at Athletics -2 in fair parties on any road; and a Locks and devices
expert (3) in thin parties whose uncovered tag is one Locks and devices
softens, with every other skill that softens it (Perception) at 0 both
times, since most of the cast pool Perception to 3. Someone at -2 beside
members at 0 pools to -1, which adds a day each way only on a road of four
days or more, so on average their party is home only a little later: the
others carry them, as pooling means.

A rule set with hidden hazards adds the brief's three checks for stage Q4,
each counting how many trips turned back from a hazard they saw and how
many of those came home with nobody hurt: Nessa's eyes (Perception 2 and
Lore 3 on one member) in fair parties on quests with an Undead hazard, the
other skills that notice Undead at 0 both times; a cautious party (Courage
and Ambition 30, Discipline 70) with one member at Perception 3, on quests
with a hazard nobody in it covers, against the same party noticing nothing;
and that party, still at Perception 3, on quests with an Undead hazard,
once with no kit and once with a silvered blade. Its "Hidden hazards"
section gives, for each kind, how many hazards a dispatch met, how many
were seen, and how often the party pushed on, turned back (and came home
safe) or split.

A rule set with trouble on the way home adds the brief's check for stage
Q5: a Stealth expert and a helper (3 and 1) in fair parties on any road,
counting the share of the roads home walked that something followed. Its
"Trouble on the way home" section gives, for each kind, the roads home
walked, the share something followed and the mean chance it would; then the
same by the job's true rank and whether the party carried something, with
where what followed came from (the job, the road or the loot). The brief's
check reads it: a party coming home with loot from a C job against every
party coming home from an F job.

A rule set with medicine adds the brief's done when for stage Q6: fair and
weak parties on any job, played once with nobody's Medicine and no kit,
and once with the first member at Medicine 2 and the first two carrying
healing draughts. Its "Medicine and the kit" section gives, for each, the
share of bad jobs (the work ending worse than a Retreat), how many members
come home badly hurt from a bad job and from any, deaths, and the items
used and field treatments given per dispatch.

## Project layout

```
addons/gut/      GUT test framework (third-party, MIT license, do not edit)
data/            JSON content and tuning numbers, including conditions.json and
                 treatments.json, quests/ (one quest per file), roads/ (one
                 road per file), remedies/ (one monster remedy per file),
                 staff/ (one record per member of staff), places/ and
                 townsfolk/ (one place and one townsperson per file), town/
                 (the households and names the town is filled with) and
                 reports/ (report templates, by kind and by who writes them)
sim/             The simulation: plain GDScript, no nodes or UI, testable headless
  simulation.gd    The whole game state and every player action. The screen reads only view()
                   and conversation_view().
  dialog_script.gd A conversation graph from data/dialog/, and its validator
  conversation.gd  One conversation as it happens: the transcript, choices, and patience
  finished_talks.gd  Closing the day's open debriefs, and letting go each new day of
                   interviews and debriefs that are over
  interview.gd     The front desk: the client's beliefs, the posting form, the price, haggling
  sign_up.gd       The sign-up desk: the applicant's words and the sign-up form
  desk_visits.gd   Who comes to the desk each morning (clients, applicants, requests and
                   farewells), who tires of waiting overnight, settling each visit, and
                   who complains of a party overdue
  kin_visits.gd    The family at the desk after a death: who comes, what they are told,
                   and what each answer does
  kin_talk.gd      Someone come about a death: runs data/dialog/kin.json
  onboarding.gd    Wenna's last week: the start state, the schedule of curated jobs, the
                   candle guard and its fallbacks, the staged quarrel, the rails (nobody
                   dies, fair matches come home clean), her leaving, and onboarding_view()
  lessons.gd       The week's lessons: the conditions and roles a record may use, which
                   lesson is offered, done early, nudged or dropped, the modes, and the
                   crib pages; all functions, the state is saved with Onboarding
  hall_talk.gd     Chatting with an adventurer in the hall: topics, approaches, and their answers
  line_bank.gd     Every line someone may say in a chat, and how one is chosen
  clerk_knowledge.gd  Everything the clerk has seen, been told, or written down, and the
                   questions the rest of the game asks of it; nothing else reads its entries
                   Also the clerk's file of conditions (which are on file, which it can
                   name) and which memories the clerk has been told of
  debrief_talk.gd  A returning party's debrief: what they say, how they shade it, and their price
  bargain.gd       One haggle: cases, the bar's zones, strikes, temper, and the hidden limit
  trade_talk.gd    Talking terms with a tradesperson over a bill of sale
  reactions.gd     How loyalty, morale, trust and liking move when things happen to someone
  event_log.gd     Everything that has happened, written once as it really happened; the
                   event types, read from data/events/, and their validator
  journal_lookups.gd  The yard log, test days and what was overheard, looked up from
                   the one place each is written
  debug_view.gd    The hidden values for the F3 overlay and tests (Simulation.debug_view)
  field_kinds.gd   The kinds of state: every variable of every state class says which it is
  beliefs.gd       What people believe about events they were not at, or were told
                   differently: hearsay in the hall, rumours, and lies (each kept as a story
                   standing for the truth), each with the truth beside it. Hard facts cannot
                   be believed otherwise
  gossip.gd        Rumours: who tells whom what at a table, how a retelling drifts, and
                   what hearing it does to the listener; also what the clerk overhears,
                   what the clerk tells, being caught out, and what that costs
  inventions.gd    What the clerk can make up: the templates' checks, and making one up
  quash.gd         Denying a rumour, correcting it from the file, or asking them to drop it
  honesty.gd       Telling, holding back, dodging or lying about a protected matter; lies kept
                   and told again, and how a lie shows at the clerk's rank
  contradictions.gd  Putting a lie to the liar: what someone else said, or what the file says
  career.gd        The clerk's rank and what it sets, and the monthly review: its marks,
                   promotions, warnings and dismissal, and its words
  reputation.gd    Each person's view of the clerk: what counts, how it fades, what learning
                   of it moves, and the warm, wary or cold it is heard as
  repute.gd        Each townsperson's view of the guild, totalled over what they remember of
                   its work, fading as the memory does; the town's figure, and what it does
                   to the refill, the slips, tradespeople and the month's summary
  clients.gd       Clients as people: the client hearing how their job went, their view of
                   the guild moving them at the desk, and how they greet the clerk
  downtime.gd      Going out by day, the evening (stay in or go out, what and where), its
                   small effects and rare outcomes, and debts at the week's end
  town_talk.gd     Gossip beyond the hall: where townspeople are by day and of an
                   evening, who meets whom there, and staff talking at their posts
  activities.gd    The activities' records: looking them up, weighing one for someone, and
                   checking them and the places' offers
  rumour_words.gd  How someone says a rumour, worded only from the event as they believe it
  person.gd        What everyone has: identity, spirits, temperament, flags, tastes, bonds,
                   memories, conditions and coin. Adventurer and Staff extend it
  people.gd        Finding anyone by id, whichever list they are in, and who is meant:
                   the guild (adventurers and staff), or everyone (the guild and the town)
  townsperson.gd   Someone in town who is neither an adventurer nor staff: their work,
                   home, ties and roles, from their record or, if made, from what they were made from
  town_maker.gd    Filling Thornwick when a campaign starts: households around the written
                   townspeople, someone for each adventurer with nobody in town, and the
                   people the quests mention, on the campaign's own seed; and its checks
  memory.gd        Each person's memory of an event: how they feel about it, how it fades,
                   and where it makes their morale settle
  relations.gd     How each person feels about each other, what moves it, and what each
                   pair are to each other
  hall_life.gd     The day in the hall: who sits with whom, what passes between them, and
                   the sides people take in a feud
  exchange_bank.gd What two people say when overheard: choosing an exchange, and filling it
  romance.gd       Courting, couples, weddings, the modes a marriage settles, jealousy and break-ups
  grief.gd         Grief after a death: who grieves, for how long, and who may leave
  promises.gd      The six promises: their terms, and what keeps or breaks each
  farewell.gd      Someone come to say goodbye: the reasons, the rolls, and the promise that fits
  chemistry.gd     How well a pair, and a party, work together; Persuasion's easing of dislike
  talents.gd       What a party's talents add up to
  work_request.gd  Someone asking for work at the desk, or to go out with someone, or not to
  growth.gd        Experience, rank-ups, attribute gains and milestones
  attributes.gd    What the six attributes do; on quests with pooling, the attribute each tag
                   brings, each caster's own, and each layer's pooled modifiers
  field_skills.gd  What field skills do: an expert's relief without pooling; with it, the
                   table's coverage, softening, noticing, Survival, pace and the other
                   effects, a member's rating less their conditions, and the checks on
                   the table
  story.gd         A story beat: its schema, its checks, and the scene at the desk
  calendar.gd      Months, weeks, days, and time slots
  quest.gd         One quest, its client, its posting form, and its status
  adventurer.gd    One adventurer or applicant: the truth (best class, skills, loyalty,
                   morale), the file (class and rank on file, notes), conditions,
                   fatigue, their own coin, pay
  conditions.gd    Named conditions: what a fate brings, hiding, effects, and the checks
                   on data/conditions.json
  staff.gd         One member of the guild's staff, such as Sister Thole, and how they stand:
                   their story's beats, scene, raised skills and rules off (R8)
  staff_story.gd   The staff's stories (R8): beat conditions and effects, scenes waiting
                   in their rooms, successors from the retired, waiting beats, the checks
  staff_talk.gd    Talking to a member of staff (R8): runs data/dialog/staff_talk.json
  bias.gd          Every staff bias rule, by id, as code
  test_run.gd      One run in a room, an exam or an attribute test: its rounds or steps,
                   log, result and generator
  attribute_tests.gd  Attribute tests (R4): word bands, the reading steps allow, which
                   formats suit someone, fit and nerves, rawness, and the checks on tests.json
  drills.gd        Party drills (R6): who leads, carries, complains, sets the pace, notices,
                   follows, opens the chest, sleeps on watch, how a purse is split, and Jory's verdict
  exams.gd         A round's chance, harm rows, margins and bands, and the checks on exams.json
  requests.gd      Whether someone does as you ask when you send them to a room
  rooms.gd         Where each person in town spends the day, a word for what they are
                   doing, and what the clerk sees on looking in (R3)
  party.gd         A group sent on a quest or after another party, with its hidden outcome
  market.gd        Tradespeople: standing, how they greet you, how they haggle, and their prices
  loot.gd          Loot from a quest and its wear, and what kit adds to the fit and soaks of the harm
  search.gd        What a news run or rescue finds
  fit.gd           The fit score
  outcome.gd       Tiers, work days, days away, and harm
  resolver.gd      How a dispatch turns out: one context in (the quest, the party, their
                   kit, talents and chemistry, the roll), the outcome back, with no Simulation;
                   with resolution.layers, in three layers: the road out, the work, the road home
  layer_fit.gd     Each layer's fit: the terms every layer shares, the road's own base and
                   danger, what the party carries, and the harm taken so far
  roads.gd         The road a quest's party takes, what its danger costs, and the checks on
                   data/roads/ and the travel tiers
  region.gd        The true map, read once from data/region/map.json: each cell's terrain,
                   area, way and crossing, the places, ways and areas, and
                   the checks on the file; writers' notes are dropped as it is read
  routes.gd        What crossing a cell costs, in a season and for a party, the shortest
                   way between two cells, and a quest's distance from the map
  route_plans.gd   The routes planned at dispatch, on the clerk's map: the
                   clerk's, through waypoints, the party's own and its argument, the draw
                   for which one the party takes, the danger guess, and the map the form draws
  navigation.gd    The trip a party walks at dispatch, cell by cell: the Guide's clue and
                   the follow chance, drift, being lost and setting it right, the day's end,
                   doubt, arriving at the right place or the wrong one, and the walk home
  map_notes.gd     What the clerk adds to the map: the trips in pencil, the markers, the
                   notes, and where a party away should be on it
  road_sights.gd   What the true map holds near a trip, on the day it passed, that a party
                   can notice, who saw it and how clearly, and the marker once it is told
  seeding.gd       The regular jobs' causes on the true map before anyone hears of them:
                   how each reaches the desk, growing, striking or ending, a mover's
                   path, the pacing rule, the danger about them and the wrong place
  missions.gd      The guild's own requests aimed at a marker on the clerk's map, or a
                   road to patrol: what is truly there, what the party finds, the
                   marker confirmed or struck, the road held quiet, thanks from a
                   place helped, and the desk's side of it
  gear.gd          What carried things do in each layer: every bonus that meets the layer's
                   tags, consumables spent, and armour and shields soaking for their wearer
  journeys.gd      A party sent, its outcome decided at dispatch, and what the desk keeps of
                   a trip in layers: who carries what, where a party is, the road a slip
                   names, the client's word of a job done by a party nobody has seen
                   since, and what Deception and Lore bring home
  pooling.gd       A party's rating in a field skill or an attribute: the highest member's
                   plus half of everyone else's, held between a floor and a ceiling
  hazards.gd       Hidden hazards a party may see coming at the start of a layer, what each
                   costs the layer, and whether the party pushes on, turns back or splits
  return_trouble.gd  Trouble on the way home: the chance something follows a party home,
                   what follows, and the hidden hazard of the road home it becomes
  medicine.gd      Medicine and the kit: the party treating its own at the end of each
                   layer, the healing items it uses, herbs, the blessing, and what
                   waits for arrival; the debrief's lines for what was used
  remedies.gd      Monster remedies: each an item, offered by its maker once the guild
                   holds its part
  plot_content.gd  The villain and the plots: reading data/villains/ and data/plots/
                   in the workbench's exported shape, each record's fields, and lookups
  plot_checks.gd   The checks on the villain and the plots, their names against
                   everyone in the game, and what waits for later stages
  plot_lines.gd    A plot's written line and its variants: what it says with the
                   world's flags, and every text of it for the checks
  plot_world.gd    The plots' World tables, in one hidden holder: world flags, the
                   running plot, the next, the history, and the villain's awareness
  plots.gd         The plot runner: each morning, week's end and finale night, the
                   stand-in finale, the plot's save, and the inspector's plot page
  road_notes.gd    What the desk knows of the roads: the note on each road from
                   debriefs, clients and tradespeople, the Roads page, and what raises
                   a road's danger
  money.gd         Client payments, guild fees, desk budget, purse
  debrief.gd       A debrief's paperwork, its words for the truth, and a search's report
  debrief_layers.gd  A debrief told in parts, one for each layer reached: who made the
                   difference on each, the words, and the answers to "How was the road?"
                   and "Did anyone see it coming?"
  trip_events.gd   What happened on the road and the return, written to the Journal at a debrief
  overrules.gd     Signing someone fit over the infirmary's advice, as it plays out on a job
  week_stats.gd    One week's figures
  summary.gd       The weekly, monthly and campaign summaries: figures and text
  game_data.gd     Loads and checks the JSON files
  tuning.gd        Reads numbers from tuning.json
  sim_math.gd      Rounding rules
ui/              The screen, all built in code. Views and papers only read sim.view().
  main.tscn        The one scene: a bare Control with main.gd attached
  main.gd          Builds the view manager, the papers on the desk, the dialogs and
                   F3, runs the dealings at the counter, sends clicks to the
                   simulation, redraws
  layout.gd        The layout record: where things are put (folder order, the marks
                   pressed on files and tracking entries, every slip on the board,
                   where each thing is kept in a store, the stores' labels, and
                   where each thing lies at the desk), which the simulation never
                   reads
  stamp_hand.gd    The stamp in the clerk's hand: picked up, pressed, put back
  window_fit.gd    The window's size on start: the largest that fits the screen
  picture.gd       The picture: 1920 by 1080, three screen pixels to the art pixel,
                   and the extra rows a 16:10 window shows above it
  settings.gd      The player's settings (window size, place, full screen) in user://settings.cfg
                   and game/tutorial: whether a new campaign begins with Wenna's last week
  onboarding/      The tutorial week on screen: guide.gd (her line, which stays; the
                   idle clock; which mark is up), task_slip.gd (her note: the task,
                   how, the step and the count), guide_marks.gd (the chalk ring, the
                   wax tag, the arrow with its key), guide_targets.gd (from a target
                   key to the next thing to click on screen, or the way to it) and
                   crib_book.gd (her book, a ledger in her hand)
  views/           view_manager.gd (shows one view at a time, moves between them),
                   moves.gd (the moves: tilt down under the desk and up, push in to
                   the board and out, swing to the hallway and back, walk to a door
                   and through it),
                   view.gd (the base for a view), desk_view.gd (the base view: the
                   hall, and below it the desk seen from above, with the bookends,
                   the back band where things land, the trays, the spike, the map,
                   the resting files, the candles, the stamp rack and a waiting
                   dispatch form, each prop moved by desk_motion.gd),
                   shelf_view.gd (under the desk: the files, the kits and the
                   stockroom, the cash box, the coin pouch, the drawer of books
                   and stored loot, the crate and the floor), talk_view.gd (the talk
                   view: whoever is spoken to on the left, the desk or a room's
                   clipboard and its papers on the right), board_view.gd
                   (the quest board close up: the cork, the pins, notices, basket),
                   hallway_view.gd (the hallway of doors, their signs and who walks
                   it), room_view.gd (the base for a room seen from its door: staff,
                   people, look_in on entering, an overlay for an exam), and
                   store_view.gd (the Armoury and the Cellar: spots, slots, plates,
                   outlines and bays), and own_room_view.gd (your room up the
                   stairs: the bed, the strongbox, the window, the shelf, and the
                   spots for furnishings)
  views/rooms/     infirmary_view.gd (beds, Sister Thole's table, the bedside tags),
                   infirmary_paper.gd (her order book, or the orders at a bedside),
                   testing_room_view.gd, yard_view.gd, magic_room_view.gd (the
                   basin, the mirror, the circle that takes things to appraise,
                   the wards' chalk and Mirabel's ledger), and exam_scene.gd (an
                   exam, test, drill or reading played in its room: the
                   candidate, the proctor, and the slate)
  paper/           paper.gd (every paper in the game: a fixed page size for its
                   kind, a head, a foot printed on every page, corners that turn,
                   no scrolling), page.gd (flows blocks onto pages), choices.gd
                   (a printed list, one ringed), tick_box.gd (a box ticked in
                   ink), blank.gd (a line written on from the keys), notes_page.gd
                   (lined paper typed on), and amount_row.gd (a sum raised and
                   lowered by its printed steps)
  talk/            bubble_column.gd (what is said, in bubbles rising over whoever
                   said it: theirs to the left, the clerk's to the right),
                   question_sheet.gd (the clerk's side: topics under headings on
                   the front, the transcript on the back) and tone_dial.gd (the
                   dial that sets the approach)
  desk/            desk_object.gd (one thing on the desk: picture, readouts, hover,
                   click), desk_motion.gd (the desk's own motion: props slide,
                   bump and fall off the front, papers lie in layers, fixtures
                   stay put, the same on every run), desk_piece.gd (a prop lying
                   on the desk: its picture over its shadow, lifted while held,
                   clicked or dragged), sheet_card.gd (the card on a resting
                   file's front: name, standing and skills), lever.gd (the
                   lever at the desk's right end: its stops, keys and pins),
                   hatch.gd (the hatch in the middle of the desk, its lid),
                   desk_slip.gd (the job's slip laid on the desk at dispatch:
                   its lines, the party and the kit, the picks to call),
                   desk_gauge.gd (the gauge behind the job's slip: it rises
                   and sinks, its needle swings and its windows turn, words
                   only as hovers),
                   tracking_book.gd and day_book.gd (the two books, opened as papers),
                   stamp_rack.gd (the seal, the rank stamps and the ink pad),
                   stamp_box.gd (the faint box on a paper where a stamp goes), and
                   stamp_holder.gd (a lasting paper with its marks), quest_slip.gd
                   (a posted quest's slip, on the board, in the tray or in hand,
                   and read in full as one sheet of two sides),
                   dispatch_form.gd (the dispatch form at the counter, with kit
                   beside each name, a tick or a cross for each answer, and
                   the way there and home on the clerk's map),
                   search_order.gd (the search order, at the counter), roster.gd
                   (the roster on a clipboard beside either, to tick people
                   over from), send_chit.gd
                   (the chit that sends someone to a room), fixture_order.gd (a
                   room's fixture, for the seal), appraisal_order.gd (a thing in
                   the Magic Room's circle, for the seal), ward_ledger.gd
                   (Mirabel's chalk ledger, and the desk's share of the wards), and
                   strongbox_paper.gd (your strongbox: the purse, what is due,
                   arrears, and Pay)
  kits/            kit.gd (a kit that rises through the hatch and sinks again),
                   reading_kit.gd (the mat, the glass, the strip, the rack of
                   jars, the condition bar and what a test does),
                   rune_sheet.gd (the rune sheet: what the piece could still
                   be, and the call) and alchemy_kit.gd (the bench board, the
                   four tools with what lies in them and their dishes, the
                   reagent rack, the tray of materials and the note)
  map/             map_view.gd (the clerk's map on paper, with its marks and the
                   routes in ink and pencil; a click lays a waypoint; the layers),
                   map_drawing.gd (the map drawn as a regular map, less of it the
                   smaller), map_marks.gd (how each mark looks) and
                   map_paper.gd (the clerk's map unfolded on the leaned-in desk,
                   with a box to tick for each layer and the key to the marks; a
                   click on it folds it)
  bubbles.gd       Speech bubbles in scenes: over the tables and in the rooms, a
                   column for each speaker
  option_tags.gd   The numbered tags beside a clicked person, and what each is offered
  hall_scene.gd    The hall seen from the desk: people, the counter and its talking
                   spot, the returned parties' bubbles, clients, and the word under
                   each name at the counter
  hall_person.gd   One person in the hall: breathing, blinking, walking, clickable
  small_board.gd   The quest board on the hall's left wall, drawn small from the
                   layout record: slips as flecks of colour, too small to read
  hands.gd         The clerk's two hands, which carry slips and things from view to
                   view, or the crate in both
  interview_dialog.gd   The posting form, lying on the desk while a client is seen
  sign_up_dialog.gd     The sign-up form, lying on the desk while an applicant is seen
  haggle_bar.gd, bargain_box.gd
                   The haggle's bar with its sweeping needle, and the box around it
  debrief_dialog.gd, file_dialog.gd, notice_dialog.gd
                   The debrief sheet and the adventurer file (both on the desk),
                   and summaries, back-from-the-dead, departure, examiner,
                   wedding and farewell notices
  trade_dialog.gd, armoury_dialog.gd
                   The bill of sale (on the desk; its two lists to tick are
                   loose sheets of ui/desk/trade_list.gd), and the stock
                   ledger; ui/desk/loot_bill.gd is the bill of materials
                   beside a debrief
  stamp_mark.gd    The stamp that lands on stamped paperwork
  debug_overlay.gd, debug_text.gd         The F3 overlay: today's page, and the plot page
  ui_kit.gd        Colours, fonts, the theme, and small builders
  art/             Pixel art painted in code at start-up; there are no image files
    pixel.gd         Painting helpers: rectangles, dithering, outlines, scaling
    palette.gd       The colours the art uses
    figures.gd       A figure for each class and for townsfolk, drawn as rows of letters
    hall_art.gd      The hall, the tables, the counter, the desk seen from above, the fire, the cat
    desk_art.gd      The things on the desk: calendar, candles and snuffer, slate, cash
                     box, pouch, tray, books, message slip, and
                     the stamps, their rack and the ink pad, the spike, the crate, and
                     the ticks and crosses on the dispatch form; the bookends and
                     the books in them, resting papers and folders, and the kit
                     cases
    shelf_art.gd     The cupboard under the desk, its underside, its shelves, a folder, the drawer
    hallway_art.gd   The hallway of doors in perspective, their signs, the stairs, and
                     the three frames of a door opening
    room_art.gd      The rooms: the Armoury and the Cellar with their furniture where the
                     slots are, the Infirmary's beds and her table, the Testing Room,
                     the Training Yard, the Magic Room and your room
    kit_art.gd       The lever's plate, handle and pins, the hatch, and the kits:
                     the mat, the glass and its lens, the jars and their rack,
                     the book's place, and the alchemy kit's tools, heaps,
                     bench board and tray
    item_art.gd      A small picture of every item, worn, sound or fine, and of
                     every furnishing
    item_pictures.json
                     The drawing of every item and furnishing, of a plot's finds
                     and of the crate, as rows of letters
    tag_marks.gd     A mark for each of the eight tags, 9 by 9, from rows of
                     letters, in any ink: on the slip's lines and in the gauge
    gauge_art.gd     The gauge at the desk: its plinth, housing and face with
                     the band from red to green, the needle at any angle, the
                     panel, a window's plate for each state and its shutter,
                     and the slot in the desk's back edge it rises out of
    ui_art.gd        Frames, icons, pins, tick boxes and the bubble's tail
    paper_art.gd     Paper for each kind: grain, an uneven edge, a shadow, the
                     guild's letterhead, a folder's tab, a book's spine
    talk_art.gd      The talk view's wall and counter, and the clipboard in rooms
    portraits.gd     A talk portrait for anyone: a drawn one from art/portraits/
                     when it exists, or a stand-in built from the sprite
  fonts/           Vollkorn (text), IM Fell English SC (headings) and Caveat (the
                   clerk's handwriting), with their SIL Open Font License files
art/portraits/   Drawn talk portraits, 128 by 160, named by character id, each
                 with an optional .json for where the face is; its README says how
tests/           GUT tests for everything in sim/, a test that every variable
                 is in its class's snapshot or listed with the reason it need not
                 be (test_snapshot_complete.gd), a test that no loop of
                 declarations between scripts reaches Simulation, which would
                 keep every script's parse in memory (test_declaration_loops.gd),
                 a test that plays a month
                 through the screen's tags and buttons, tests for the hall and its
                 art, the desk, the views, the tags, the window, the counter, the
                 talk view, speech bubbles, the shelf, stamping, pinning and the
                 board, and the layout record, the paper and its fields
                 (test_paper.gd, test_fields.gd), portraits, the picture at both
                 window shapes (test_picture.gd), the fit test (test_paper_fit.gd:
                 every paper at its fullest, nothing off its page or cut short),
                 the test that a week played through the screen never shows a
                 text box, scroll bar, drop-down or check box
                 (test_no_widgets.gd), the test that the module map places every
                 file (test_modules.gd), the resolver's fixed dispatches
                 (resolver_cases.gd, for test_resolver.gd), the layers, roads,
                 gear and the client's word (test_layers.gd, test_roads.gd,
                 test_gear.gd, test_job_done_word.gd), pooling, field skills and
                 attributes on quests (test_pooling.gd,
                 test_field_skill_effects.gd, test_layer_attributes.gd), hidden
                 hazards and pushing on (test_discovery.gd, test_push_on.gd),
                 trouble on the way home (test_return_trouble.gd),
                 medicine and the kit (test_medicine.gd), monster remedies
                 (test_remedies.gd), what the desk knows of the roads
                 (test_road_notes.gd), debriefs in parts and their two
                 questions (test_debrief_layers.gd), the villain and the plots
                 read and checked (test_plot_content.gd, test_plot_checks.gd,
                 test_plot_names.gd, test_plot_warnings.gd, with plot_helpers.gd
                 and the sample plot in tests/fixtures/plot_content/), the
                 plot runner (test_plot_runner.gd), its events and plot page
                 (test_plot_events.gd), its save (test_plot_save.gd), the
                 guard that keeps the plot off the screen
                 (test_plot_scramble.gd), a golden campaign with plots on and
                 none in the data (test_plots_absent.gd),
                 the guard that keeps what the layers decide off the screen
                 (test_resolution_hidden.gd), and tests/fixtures/ (the brief's
                 tuning, a small conversation graph for the engine's tests, and
                 what the resolver gave for each fixed dispatch); modules.json
                 (the module map: which tests cover which files) and
                 test_times.json (each script's time, to share them out between
                 processes)
docs/cast/       The cast's character sheets, as design documents
docs/balance/    The balance tool's reports; baseline.md is today's rules. Its
                 .gdignore keeps Godot from reading the CSVs as translations
docs/design/     Build plans: full-build-plan.md (every phase still to build, in order,
                 written out in full: the one to build from), next-build-plan.md (the
                 order before it: rooms loose ends, the layout, then rooms stages 3 to
                 8), step-a-build-brief.md (the rooms
                 loose ends in detail), layout-requirements.md, layout-build-plan.md
                 (the layout's seven stages) and layout-stage-1-build-brief.md,
                 rooms-build-plan.md (the eight stages of rooms and testing), and
                 the conversation system's requirements and stage 1 build brief,
                 ux-rework-build-brief.md (the UX rework: the hall view, paper
                 with pages, and the talk view);
                 onboarding-build-brief.md (Wenna's last week, the tutorial);
                 and architecture.md (proposed: how the simulation should be
                 structured for version 1, and the phases to get there)
tools/           play_month.gd and the random player it uses, line_report.gd (the line
                 report for play_month.gd --lines), relation_report.gd (stage 2's
                 numbers over many campaigns), screenshot.gd, golden.gd with
                 record_golden.gd (the golden master's campaigns, and the script
                 that records them), bench.gd (measures speed, memory and save
                 size) and scale_world.gd (a world of about 100 people: the
                 benchmark plays its year, the slow test the first two months)
                 and tutorial_clerk.gd (a clerk who does as Wenna says, for the
                 week's tests and screenshot.gd --tutorial) and mark_follower.gd
                 (a player who knows nothing but the screen: it clicks what is
                 marked and presses the key an arrow shows, to prove the week
                 can be followed); run_tests.gd (runs the tests a change touches,
                 in several processes), test_selection.gd (which tests a change
                 touches, from tests/modules.json) and gut_timing_hook.gd (times
                 each test script for run_tests.gd); transcript_dump.gd (the
                 dialog work's transcript report) with curious_player.gd (a
                 player who talks to everyone in the hall every day)
                 can be followed), balance.gd with balance_sim.gd (the balance
                 tool, and its workings) and record_resolver_cases.gd (records
                 the resolver's fixed dispatches)
tests_slow/      The slow tests, outside the everyday suite: the golden campaign at
                 scale (run with run_tests.gd --slow, or .gutconfig_slow.json)
project.godot    Godot project settings (a 1920 by 1080 picture, nearest-neighbour textures)
.gutconfig.json  GUT settings used by both the editor panel and the command line
CLAUDE.md        Notes for Claude: which tests to run when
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
  would give away the outcome on the desk before the debrief.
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
  every condition gained on the trip, as before; with `resolution.medicine`
  the medic's day off gives way to treatment on the road (MED-2).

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
- There is one way to overrule her: the seal on a fitness slip, in her room
  or on the dispatch form (from L3 no longer in the file). It lasts until they next leave town and goes
  in the inquiry record (D33). A quest counts as going well only if it was
  completed on time.
- An assessment's report comes back at once: she examines them while you
  wait. Later reports, from tests run during the day, arrive the next morning.
- Low spirits: she lists a hurt of the mind only if you ask her to look for
  hurts of the mind, or name that one. A patient telling her outright, at
  trust 70 or more in her, waits for the conversation system.
- A magical condition she finds but cannot name shows on file as something
  cold to the touch, with no treatment offered, until the Magic Room can name it.
- Someone sent to be assessed or treated goes with a chance of 80, plus half
  of every point of their trust in the clerk above 50, plus a quarter of every
  point of discipline above 50, at least 10 in 100. Their regard for the staff
  joins in when staff become characters. (Loyalty stood in for trust here
  until the bond with the clerk existed; the bond replaced it, and rooms D3 is
  retired. A quest that fails under your signature, one that goes well for
  the ambitious, and an exam called against their wish now move their trust
  in you rather than their loyalty.)
- Adventurers have their own coin (D2), from the Coin in their inventory or
  20 copper, plus their share of each completed quest less what they send
  home. The desk pays for assessments you order and for treating anything a
  guild quest did; they pay for the rest, and may refuse for the cost.
- An injury from an attribute test, a drill, a Magic Room reading or training
  is theirs to pay for, even when the desk ordered it. Only quests, and exams
  the desk paid for, bill the desk. This is a decision, not an oversight.
- Anyone hurt in one of the guild's rooms (an exam, a test, a drill, a reading
  or training) is carried to the infirmary and gets bed rest if a bed is free.
  The bed is billed by that injury, not by any older one they carry.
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
- The Infirmary's events are in the event log: see "The Infirmary in the
  event log" below.
- In the tests' fixture, named conditions, hiding, fatigue's costs, walk-ins,
  walk-outs and the new chances are all off, so the older tests play as they
  did. The tests for this stage turn them on.

**The Infirmary and exams in the event log (step A)**

`docs/design/step-a-build-brief.md` decides these (A1 to A11, in its section
9), and wins where `docs/design/next-build-plan.md` section 4 differs. The
rest are this build's.

| Event | Written when | People | Size |
| --- | --- | --- | --- |
| `condition_found` | A condition becomes known, the first time only (A8): at an assessment (`where` is `infirmary`, `by` Sister Thole), when someone you send out owns up at the desk (`desk`, rooms D27), or when one they were hiding gets too bad to hide (`town`). `hiding` is true when they knew of it and kept it quiet | Them (`found`); the clerk (`had_them_seen`) when the clerk ordered the assessment | 1 at severity 1 or 2, 2 at 3, 3 at 4 |
| `treated` | A treatment you order is accepted and paid for: when it begins, not when it ends (A7). `words` names it, `paid_by` is `guild` or `self`, `at_home` says it is bed rest at home. A refusal, or not being able to pay, writes nothing | Them (`treated`); the clerk (`had_them_treated`) | 1 |
| `overruled_infirmary` | You sign someone fit over Sister Thole's advice, beside the inquiry record's entry. `words` lists the conditions as the record does | Them (`signed_fit`); the clerk (`signed_them_fit`) | 2 |
| `condition_worsened` | A condition gets worse: left untreated (`where` is `untreated`) or after a quest under your signature (`trip`), whether it turns into something worse or opens again. `condition` is what it is now, `words` what it was | Them (`worsened`) | 2, or 3 at severity 4 |
| `died` | A death in a bed, at home or in an exam, with `where` (`infirmary`, `town` or `exam`) and, in an exam, its `title` (N3) | Them; the others in a bed (`saw`); the rest of town (`in_hall`) | 5 |
| `hurt` | Someone comes out of an exam hurt or badly hurt, once for the run, after `sat_exam`, with `where` `exam` and the exam's `title` (A4) | Them | 2, or 3 badly hurt |

- Everyone in these events remembers them, by the drafts on each type's
  record in `data/events/`, and can open a chat with them, by the draft
  openers in `data/lines/generic.json`. An exam injury uses the quest's
  condition names, `Hurt` and `Badly hurt`, so the quest's appraisals and the
  floor for a bad injury apply.
- The clerk knows every one of them except a condition that got worse and
  can still be hidden: they remember it, and the clerk does not learn of it.
- How the clerk learned it (A6): an event the clerk would hear of at a
  debrief (`ClerkKnowledge.REPORTED`) is "by report" only when it happened on
  a quest. A death in a bed or a hurt in an exam happened in the guild, and
  the clerk saw it.
- The file's wording (A5) looks first for a template named
  `<type>_<where>`, such as `died_infirmary` or `condition_found_desk`, then
  for `<type>`.
- Lines can ask where the remembered event happened with the `where`
  condition. An event on a quest with no `where` counts as `quest`, so the
  openers that name the quest keep to quests. `{title}` fills with the exam.
- Staff are named in facts (`by`), not among the people, until staff join
  the social simulation (A9).
- A death in town is a `died` event like a death on a quest, and starts
  grief the same way (`Grief.on_deaths`): friends grieve and refuse work for
  the days it lasts, a spouse or partner is widowed, and promises about the
  dead end. Before this step a death in town did none of these. The notice
  and the `friend_died_in_town` reaction are kept (A3).
- Appraisals as drafted in the brief: a condition found is -20 when they
  were hiding it (caught out) and +10 when they were not (someone noticed);
  a treatment is +20 when the guild pays and -5 when they pay; being signed
  fit is +15; getting worse is -35. One change from the brief: a treatment
  they pay for themselves sits at strength 50, not 30, so that someone made
  to pay for a bed still has it on their mind the next day (40 is where a
  memory is strong enough to bring up). The ambitious mind being kept in a
  bed: half a point less for every point of ambition above 50, and it sits
  stronger. Ambition makes a condition put on file sting a little and makes
  being signed fit welcome; discipline is uneasy going against advice.
  Courage softens a condition getting worse, as it softens being hurt.
- Bed rest after a walk-in or an exam is nobody's order and writes no
  `treated` event.
- In lines, `{condition}` is the condition's name, such as "cracked ribs", or
  "something cold to the touch" for one Sister Thole could not name. One that
  opened again reads "sprained ankle, opened again", so the openers for
  getting worse do not name it.
- The twelve have `last_words`, drafted and approved on 3 December.
- Mirabel Lune has a staff record, for the Magic Room in rooms stage 7. Its
  figures match her tab in the Guild Staff doc. Her four bias rules
  (`borrowed_power`, `untutored_blood`, `collegium`, `folk_working`) come with
  that stage: the game refuses a rule that `sim/bias.gd` does not know, so
  her `bias` is empty until then (A10). Her `proctor_skills` and `moves` keys
  are named for that stage to read; nothing reads them yet.
- File templates cannot carry a `draft` mark; the new ones were drafts all
  the same (A11), as were the openers and appraisals, until they were
  approved on 3 December.

**Exams and the examiner (rooms stage 2)**

The rooms plan decides most of these (D5 to D14, D22, D24 to D26, D29 to
D32). The rest are this build's.

- The rank test is gone (D5). Only an exam changes a certified rank (D6), and
  the starting roster begins certified (D7). The clerk's rank comes from
  `clerk.start_rank` (D8) and `exams.clerk_authority` (now each rank's
  `authority` in `career.ranks`) sets what each rank may sign; at rank 0 that is F, so Hugh Tallis runs E and D.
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
  drafted from each cast document, and approved on 3 December.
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
- A posted quest lies on the desk as a slip until it is pinned to the board
  (`pin_quest`), and can be taken down again (`take_down`). Both are free.
  Adventurers ask only for quests on the board; you can dispatch from either.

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
- Every stamped action lands a stamp mark on its paper, where the stamp was
  pressed: POSTED on the posting form, DISPATCHED on the form, DEBRIEFED on the
  blank debrief sheet, ORDERED on the file or the sign-up form for an exam,
  NOMINATED and PETITIONED on the file, SIGNED on the sign-up form and on the
  bill of sale, SENT on the search order, and MISSING and DECEASED on the
  tracking book entry. An exam's result
  (PASSED, FAILED, STOPPED or DIED) is stamped on the exam's paper, though its
  moves are free. The mark shows for
  0.7 seconds, with clicks held, before the screen moves on.
- A file can be opened for anyone in the hall, including those waiting for a
  debrief, and, from the shelf, for anyone away or gone.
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
  dialog. The morning tray keeps the last week's and month's summaries to
  read again.

**The window, the desk and the tags (layout stage 1)**

The stage 1 brief (`docs/design/layout-stage-1-build-brief.md`) takes these
as defaults, and the build keeps them:

- Papers still open as dialogs over the screen, dimming it (D1). Talk and
  File both open the file: Talk with the chat started, File without (D2).
  L2 replaced both: see the counter and the shelf, below.
- The calendar stands on the desk, not on the wall (D3). The examiner's visit
  is shown on it, her days ringed in red, while it is announced (D12).
- The cash box and the coin pouch show their figures and do nothing when
  clicked (D4).
- A returned party is debriefed from its bubble, which shows the one Debrief
  tag (D5). Members' files open from the hall once the debrief is filed.
- The fit test lays everything out once, at 1280 by 720, and checks the
  stretch settings in place of a second size (D6).
- If no listed size fits the screen, the window opens at the largest 16:9
  size that does, never smaller than 480 by 270, and the picture is scaled
  down (D7).
- Notices still open by themselves (D8). The tray holds those waiting and
  keeps the last week's and month's summaries; once the campaign is over it
  opens the campaign's summary.
- The day ends with a click on the candle snuffer (D9).
- A sheet is at most 680 pixels tall (D10).
- The Infirmary opens from the bed board on the desk (D11). An exam open
  today is a slip propped on the desk, one per run (D13). From R3 both are
  rooms off the hallway instead.
- Desk objects and tags keep the node names of the buttons they replace
  (D14): `EndDay`, `OpenFile_<id>`, `SeeClient_<id>`, `Debrief_<id>`, and the
  rest.
- No scroll inside a scroll (D15). A paper with one long list scrolls that
  list as its middle; a two-column paper scrolls each column on its own.
- The file's room orders stay in the file (D16), and the overheard marks over
  the tables stay as they are (D17); from L2 a mark plays its talk in bubbles.
- No two people waiting at the counter share a spot (D18).

Where the brief was silent:

- The window's size, place and full screen are kept in `user://settings.cfg`
  when the window changes size and when the game closes. A saved size is used
  only if it still fits on one of the screens; otherwise the window is
  chosen afresh. Tests and the screenshot tool use no settings file.
- Page Up and Page Down scroll the area under the pointer. The up and down
  arrows do too, unless the cursor is in a text box. A paper reopened while
  it is open keeps its places; a paper opened fresh starts at the top.
- Tags open to the person's right, or to their left near the right edge, and
  always 16 pixels or more inside the picture. A click anywhere else closes
  them and still reaches what it was on.
- The word under a name at the counter (what they ask, a client's or
  applicant's mood once seen, a tradesperson's manner) is written on a slip
  over the hall, staggered so no two slips cover each other.
- Each candle is a slot: lit for each left today, burnt down for each used,
  with a puff of smoke when one goes out.
- The tracking book's spine says how many parties are away, in red once one
  is overdue. The day book's spine shows the day and today's last line.
- With the road layers on, the tracking book's last page is Roads: each road
  the desk has heard of, its last words in the clerk's hand, and the day and
  who said them. The dispatch form writes the road's last note under its
  name, also in the clerk's hand.
- A refusal is written on a message slip on the desk; a click puts it aside.

**The counter and the shelf (layout phase L2)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Closed files are kept (L2-1). Nobody is dropped from the simulation, so the
  dead and the departed keep their Adventurer, and `files_view()` lists every
  file with its shelf; no new list was needed.
- Overheard talk plays in bubbles at table scale over the two who said it,
  and the overheard note is gone (L2-2).
- A paper lies on the desk at most 400 pixels tall, and lifts to full height
  on Tab (L2-3).

Where the plan was silent:

- The talking spot is the middle of the counter. Returned parties wait to its
  left and the queue to its right, by the door; a long queue carries on past
  the spot to its left, and everyone stands closer when there is no room.
- One dealing at a time. Starting another puts the last aside: they go back
  to wait, their paper is put away, and the conversation stays open to take
  up again (Carry on). Closing their paper does the same.
- On the shelf, Esc steps back to the desk. At the desk, Esc at the counter
  says goodbye if a goodbye can be said, and otherwise puts the dealing
  aside; with nobody at the counter, it puts away the top paper.
- Their first words wait until they reach the talking spot; the notepad is
  ready at once. Their parting words stay in a bubble for three seconds as
  they walk back.
- The clerk's own lines rise from the desk edge, left of the talking spot.
  A narrator's line sits over the counter without a tail.
- Someone with something on their mind (what they would open a chat with)
  comes to the counter in the morning, with "Something on their mind" under
  their name, and goes back to their seat once they have told it.
- Talk overheard between people who have since gone up to the counter is
  heard from their table.
- A file lies beside a form on the right, each taking half the desk. A paper
  given half the desk keeps narrower margins, and the file's orders and the
  forms' hints wrap.
- Tab lifts every paper on the desk together. It does nothing while you are
  typing in a file's notes.
- The shelf lists the retired with the closed files, an applicant has no
  file until signed, and someone dead whom nobody has reported stays on the
  Away shelf. A folder nobody has moved sits in order of name; once a shelf
  has been arranged by hand, a new file joins its end.
- A file arriving on the roster, closing, or coming back is shown once on
  the shelf, right after the stamp, as soon as the desk is clear of dialogs.
  Moving between the roster and away happens every day and is not shown.
- The file of someone not in town shows no orders, and its class and rank
  cannot be changed.

**Stamping by hand (layout phase L3)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- The layout record is kept in memory, with `to_dict()` and `from_dict()`,
  since the game has no save file (L3-1).
- The seal opens a debrief, on the blank sheet, because that is when the
  slot is spent (L3-2). (Changed after play: Debrief now opens the debrief
  at once and spends the slot, with no blank sheet to seal.)
- The rooms' papers lie in their dialogs and the file until R3 (L3-3): the
  assessment order, the treatment orders and the fitness slip in the
  Infirmary; the exam order, the nomination and the petition in the file;
  and a fitness slip on the dispatch form.
- A paper with two seal actions has two boxes, and a press counts for the
  box it lands in (L3-4): The Mark and Sign on the sign-up form, news and
  rescue on the search order.

Where the plan was silent:

- The rack lies along the front of the desk, and draws over any paper or
  dialog, so it is always in reach. Dialogs are now at most 600 pixels tall
  and stand above it; a paper on the desk is at most 326 tall lying and 616
  lifted; the notepad stops above it too.
- A stamp goes back on the rack after a press that did something; after a
  press that did nothing it stays in hand. A right click or Esc puts it back.
- A paper with one seal action takes the seal anywhere on it; one with two
  takes it only in its boxes. A rank stamp counts anywhere on a form or a
  file. While a dialog is open, only its own boxes can be pressed.
- A box not ready says why in its own words (the form needs a fee, the desk
  cannot cover it), and a press on it does nothing.
- The Missing and Deceased stamps spend a slot as the seal does, so a dry
  pad stops them too. Rank stamps never find the pad dry.
- The rank buttons on the posting and sign-up forms and the file's rank
  drop-down are gone: a rank stamp does their work. The class and party size
  stay as buttons. The file's Assess and Sign fit went to the Infirmary.
- Debrief and the board's Dispatch are free and in black ink: they lay out
  a paper, and the seal on it is what is stamped. From L5, Offer the job is
  free and in black ink too.
- Marks kept on a lasting paper (a file, a tracking book entry) are drawn
  where they were pressed, kept inside the paper. A mark's tilt comes from
  the paper and how many marks it has, never from a random draw.
- Enter is the fast path, with the `stamps/key` setting on: it presses the
  seal in the open paper's box that stands for the whole paper, or in its
  only seal box, and does nothing where two boxes would leave it unclear.

**The quest board (layout phase L4)**

`docs/design/full-build-plan.md` takes this as a default, and the build
keeps it:

- A quest can be dispatched from the desk or the board, but asked for by
  adventurers only from the board (L4-1).

Where the plan was silent:

- `pin_quest` and `take_down` are free, and log nothing in the day book.
- A slip lying on the desk lapses on its deadline as one on the board does,
  but it is simply gone; only a slip left on the board turns grey and goes
  in the basket.
- A slip in a hand still counts as lying in the tray (or on the board) until
  it is put down; both hands full, nothing more can be picked up.
- A slip nobody has placed by hand (one the random player pinned, or one
  pinned back by someone refused) sits where its id puts it: a place, a
  tilt and a pin colour from a hash, never a random draw.
- Someone asking for a named quest takes its slip from the board, keeping
  its place, while they ask; the board says how many are taken to the
  counter. When they no longer ask, the slip goes back where it was.
- A dispatched quest's slip is clipped to its party's entry in the tracking
  book; a filed debrief's goes on the spike, which the week's summary
  clears.
- The examiner's visit and seat list are pinned in the notices corner the
  first time their notices are read, and stay; they move like slips.
- The random player pins every slip straight after posting, and once a
  week takes the last slip down and puts it straight back, so the board's
  order, and so every campaign, is as before; only the count of actions
  taken goes up, since pinning and taking down are actions.
- The hands sit at the bottom right of every view, clear of the stamp rack.

**Dispatch in person (layout phase L5)**

`docs/design/full-build-plan.md` asks for these, and the build has them:

- `offer(quest_id, member_ids, kit_uids)`: free, recorded, with dispatch's
  checks, then each member answers by the refusal rules dispatch used. It
  returns each answer (`id`, `agrees`, `line`, `reason`, `person`, `tag`)
  and `all_agree`, and keeps them in `offers`, by quest (DSP-1, SIM-4).
- An answer holds for the day: kept by the day, the quest, the one asked and
  the others asked with them, sorted. Its words come from a generator
  seeded from those four, never the main one (DSP-8).
- A refusal's effects (the day book line, what the clerk saw for a later
  promise) land the first time that person refuses that quest that day,
  and not again (DSP-9).
- Someone who asked for the quest agrees without being asked (DSP-4).
- The seal takes on the form only when every name has a tick (DSP-7).

Where the plan was silent, or the code had it otherwise:

- A refusal already cost no time slot before L5 (DSP-3 was the code's
  rule), so nothing changed there.
- Everyone at the counter is asked, not only up to the first no.
- "Someone who asked" means they asked for that quest today; the next day
  they are asked like anyone. A condition is not a choice: an unknown one
  that bars going out still stops them, and they own up to it (D27).
- Someone greyed at the counter (a known barring condition, a bed, a booked
  test, resting) or kept back by Sister Thole stops the offer and the seal
  until they are sent back or signed fit.
- Kit is chosen from a list beside each name. A piece given to someone else
  moves to them. Changing the kit clears the marks, since an offer covers
  its kit.
- Searchers are not asked through `offer`; `send_search` keeps its own check
  as before, so anyone who would refuse the job refuses the search, for free.
- Yes is said aloud too, from the sheet's `will_go` voice or the default
  lines in `adventurers.json`; someone who asked for the job says nothing.
- The random player offers before each dispatch, and sends the party only
  if all agree. Six-month campaigns for seeds 42 and 7 give the same report
  as before except the count of actions; seed 1234 differs from its first
  month, because a requester it sent alone now goes where before they
  refused (DSP-4).

**The hallway, the stores and carrying (layout phase L6)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- The starting stock is split: gear and consumables in the Armoury, loot in
  the Cellar (L6-1).
- Doors to rooms not built yet are shut and say so (L6-2).
- No rule reads where a thing is (CAR-3); fitting a limb and appraising will
  once their doors open (L6-3).

Where the plan was silent, or the code had it otherwise:

- Kit a party brings back is left on the counter when the party walks in,
  not when its debrief opens, so it never shows back in its slot while the
  party still has it.
- `move_item` is called only when a thing goes to a new room: rearranging a
  store is layout only. It is refused once the campaign is over.
- Things on the desk lie along its front edge, right of the stamp rack; the
  message slip lies over them while it shows. Things on the counter lie at
  its left end.
- The crate takes both hands, so both must be empty to take it up; it goes
  back under the desk once empty, or when clicked again. Its things come out
  in the order they lay: the desk's first, then the counter's.
- A thing put down where something was kept that is now away takes that
  slot, and the outline goes. Putting the rest of a crate on the table puts
  each thing back in its old slot if that is free.
- A store's first free slot is spot by spot, bay by bay; new places are kept
  in the layout, so things stay put. There is always one free slot: a full
  store gains a bay.
- Every spot in both stores has a plate, not only the shelves.
- The data has 40 items, not 37; each has a picture.
- The hallway has seven doors and the stairs, as HAL-5 lists them: four
  doors on the left, three and a window on the right.
- The bell rings when someone new is at the counter (a client, an
  applicant, anyone asking, a tradesperson, a party back) and the clerk is
  away from the desk; its mark shows in the top corner until the desk.
- A dispatched party walks from the counter into the hallway, out of sight
  by the counter's left end, and back out through the hall; in the hallway
  view they are seen walking to the Armoury's door.
- The random player carries whatever lies on the desk or the counter to its
  store each morning (loot to the Cellar, the rest to the Armoury), with no
  roll. Six-month campaigns for seeds 42, 7 and 1234 give the same report as
  before but for the count of actions.

**Walking into the rooms (rooms phase R3)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- A simple daily choice of room stands in for downtime (R3-1): each morning
  everyone in town out of bed chooses the hall, the yard or the Magic Room,
  by temperament, class, tiredness, hurts and regard for the room's staff, on
  their own daily generator. Hall life seats only those in the hall.
- Nobody goes to the Testing Room or the Cellar unbooked (R3-2), and the E
  exam is held in the Cellar (R3-3).
- Sitting with someone opens a talk at the bedside; the sitting still counts
  once a day (R3-4).
- The other desks are names, with bookings drawn each day (R3-5).
- Sending someone means a day in the yard or the Magic Room (R3-6).
- The starting fixtures and prices are the plan's (R3-7).

Where the plan was silent, or the code had it otherwise:

- Being sent to the infirmary unasked is every assessment and treatment the
  clerk orders, since nobody asks for one (walk-ins come by themselves).
- Regard for the staff is new: a sheet may set `staff_regard`, and otherwise
  it is 50, which changes nothing. Nothing moves it yet.
- A refusal to be sent says what weighed most against it: trust,
  discipline or regard, and writes `refused_room` with that reason.
- The other desks take `desks.bookings_per_day` of each room's bookings
  between them, not each.
- Every exam under way shows "Exam in progress" on its door, the yard's D
  exam included. During her visit the Testing Room's door says the examiner
  is in.
- Someone coming to the desk to ask, or with a word, spends the day in the
  hall. Someone in a room is drawn in the hall only while called to the
  counter.
- Walking into a room where an exam was left open goes back to it; the tray
  says which room.
- The Armoury is not looked in on: it is a store. The Cellar is, since the
  E exam is held there.
- Sitting with someone with nothing on file to ease still opens the talk.
- The notepad and bubbles now lie over every view, under every dialog, and
  show only in the view where the talk or exam is going on.
- Fixtures whose effect belongs to a later phase can be bought and wait for
  it; two more beds and the Long March route's extra yard booking work now.
- The random player looks in on a room a day, sends someone to the yard
  every fifth day, and buys two more beds once the desk can spare it after
  the first week. With daily places on, six-month campaigns differ from
  before throughout: who sits with whom changes, bookings limit exams, and
  rooms are visited and fixtures bought.

**Attribute tests, readings and reports (rooms phase R4)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Tests are booked through `send_to_room(id, room, "test", format)`; there
  is no `order_test` (R4-1).
- Ask uses fixed question lists, each probing a field skill (R4-2).
- A condition caught by a test writes `condition_found` with `where: "test"`
  (R4-3), and the file reads "Hob Garrity's bad knees showed in a test."
- The Market Errand is played out by Hugh and reported; there is no market
  view (R4-4).

Where the plan was silent, or the code had it otherwise (the code wins,
G6):

- A test is a run of kind `test` in the existing engine, alongside exams:
  `def_id` is the format booked, and the run gains `attribute`, `format_id`
  (the format now played), `step`, `tacks`, `formats_used`, `asked` and the
  morning its report is laid on the desk. Moves go through `test_move`.
- Steps are two points apart and match the bands' edges, so a pass and a
  fail one step above read as one band; failing the first step reads
  "Feeble to Poor". Holding a step counts its verdict by the majority of its
  tries, the latest breaking a tie.
- A change of tack carries on from the same step in another format for the
  same attribute in the same room, and lowers the bottom of the reading by a
  band for each change.
- Risk is `tests.risk_per_step_over` percent for each two points (or part)
  the step stands above the true attribute. A body test that harms leaves
  one condition from the format's list, seen by all; tests hurt but never
  badly hurt or kill, so Jory never calls a brave fighter in a test. The Pin
  Board and the Lockbox cannot harm. Distress in a mind test ends it with no
  condition.
- The proctor's skill is the staff record's for the format if it names one
  (the Guild Staff doc: Hugh at 2 on the Puzzle Box and 1 on the Sand Tray,
  Jory at 1 on the Lockbox), else for its attribute. Bought fixtures raise
  it: the oral exam table to 3 at the Oral and the Panel, the Long March
  route to 3 at the Long March. Fixtures of R3 and R4 work now.
- Each format's "can also catch" is one of the plan's kinds: hidden
  conditions by kind and place, dreads, a misfiled class, talents, or a brave
  face over low spirits. Gullibility on the Staged Lie and a temper on the
  Angry Client show as a brave face over low spirits; "who will not let go"
  on the Rope as talents such as Hold the line. The chance by skill defaults
  to 10, 35, 65 and 90 percent; the Long March finds chronic harm at 100 at
  skill 2, and the Wall always sees a fear of heights.
- Fit: a dread of flying takes two off on the Wall (with its reason); locks,
  survival, persuasion and deception add on the Lockbox, the Sand Tray, the
  Angry Client and the Market Errand. Nerves take two off, a step.
- Biases, in the Guild Staff doc's words: Hugh reads anyone with Deception 2
  or more a band low on Charisma ("Pleasant manner; unverified.", on every
  report he writes on them), and Discipline 75 or more a band high on the
  Paper and the Oral. Jory reads a caster's (by the class on file)
  Strength and Constitution a band low, and would stop a caster after a step
  they only just made. A bluff happens when someone with little of the skill
  asked about, and honesty under `tests.lie_honesty_under`, answers well
  anyway, claiming the rank they claimed at sign-up; Hugh writes it as a lie
  only when the file's rank is lower than that claim.
- Warnings: a condition bears on any quest, a dread on its tag, and a
  weakness (a reading no better than Poor) on `weakness_tags` in
  `data/tests.json`. `warning_ignored` is written at the debrief of a quest
  that failed or was written off, once for each member warned about it.
- Tested often is the third test booked in fourteen days; by default trust
  moves by two, up for the disciplined and down for the ambitious and
  wayward, as being sent to the infirmary unasked does.
- Telling them is a new free action, `tell_reading(id, how)`: straight fires
  `rating_explained`; softened fires the new `reading_softened` (liking up
  by two by default); kept on file fires `reading_kept` (trust down by one).
  The notepad offers it in the next talk at the counter or in a room.
- The report is chalked up at the end and on file at once; the paper comes
  to the desk the next morning as a notice. The Readings table notes a
  reading as possibly stale once their true rank has risen since.
- `tests.enabled` is on in `data/tuning.json`, the screen half having
  landed, and off in the tests' fixture.
- The random player books a test that suits someone free every third day,
  plays a few random moves or leaves it to the proctor, and tells untold
  reports one way or another. Six-month campaigns for seeds 42, 7 and 1234
  differ from before throughout, since its draws and who is free change:
  they sit 11, 6 and 15 tests, 3 hurt in them in all, and complete 53, 26
  and 41 quests (36, 42 and 36 before) with 14, 17 and 15 deaths (17, 14
  and 17 before).

**Training and growth (rooms phase R5)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Retraining makes the class on file their best class after six weeks of a
  class focus (R5-1).
- Training moves attributes and skills, never experience, so it never lifts
  a true rank (R5-2).

Where the plan was silent, or the code had it otherwise (the code wins,
G6):

- The focus is the `send_to_room` argument: `attribute:dexterity`,
  `field:athletics`, `skill:beasts` (a quest skill) or `class:<the class on
  file>`, with `|` and a partner's id to spar. A class focus must be the
  class on file. The partner is asked too, and may refuse; the trainee goes
  anyway.
- A focus holds for `training.focus_weeks` weeks from the week it is set,
  and sends them to the yard each morning until they have
  `training.days_for_week` days there that week. Sending someone to train
  does not make them busy: they can still be offered a job.
- A yard day counts whenever someone ends the day in the yard, sent or by
  their own choice, and adds `fatigue.per_training_day`. Both happen only
  with training on.
- Left alone, someone trains their best attribute short of 20, or, now and
  then (`training.enjoy_skill_percent`), their best field skill short of 3.
- With Jory, an attribute's chance is its growth times
  `training.attribute_factor_instructed` (0.5) for anyone; his skill with
  them (3 for fighters by the class on file, 1 for anyone else) adds to the
  points a skill gains each week, on top of `training.skill_points_per_week`
  (2). Ten points make a rating. Field skills gained by training count
  wherever field skills do.
- Someone training on their own pays Jory from their own coin when they
  have it and Ambition `training.pay_ambition_at` or more; the desk pays only
  for a focus the clerk set, and if it cannot, they work alone.
- Worn out (fatigue band 2 or more) at the week's end, a trainee strains
  something on `training.strain_percent`: bruised ribs, a sprained ankle or
  a twisted knee, seen by all, written as `hurt` with `where: "training"`,
  and taken to the Infirmary. No gain that week.
- Sparring: each week both trained, each moves the other's liking by
  `training.spar_liking`, up when their compatibility is
  `training.spar_compatible_at` or more and down when it is not, and respect
  up by `training.spar_respect`. Weeks sparring count as time together for
  a mentorship, alongside quests, so the existing mentor and rival tests
  apply.
- `trained_week` is written for each trainee each week, with the partner as
  `sparred`, the instructor and the result in facts, and Jory's line as the
  file's words. The yard board shows the latest week's lines.
- `training.enabled` is on in `data/tuning.json` and off in the tests'
  fixture.
- The random player sends someone to train every fourth day, at a focus
  that suits them and now and then with a partner, and leaves anyone
  training out of parties. Six-month campaigns for seeds 42, 7 and 1234
  differ from before throughout: they log 18, 26 and 26 trainee-weeks with
  1, 3 and 2 gains, one strain and three sparring pairs, and complete 25, 49
  and 25 quests (53, 26 and 41 before) with 12, 14 and 19 deaths (14, 17 and
  15 before).

**Party drills, the party exam and charters (rooms phase R6)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Calling over part of a chartered party costs those sent morale, unless
  the others are hurt or dead (R6-1).
- A chartered party's name is chosen on the run's generator from a list
  (R6-2).
- A long job, for the Wrong Map's fit, is five work days or more (R6-3).

Where the plan was silent, or the code had it otherwise (the code wins,
G6):

- A drill is a run of kind `drill` with several candidates, and the party
  exam one of kind `party_exam`, in the existing engine. Moves go through
  `test_move`: `hold` (the next beat), `twist` with the twist's id, `call`.
  New actions: `order_drill`, `watch_supper` and `order_party_exam`.
- Each beat's reads are rules in `sim/drills.gd`, over those still in the
  drill: who leads (Charisma, Persuasion, courage and ambition, rank on
  file), who they say leads (the highest rank on file), who carries
  (Strength and Athletics), who complains (low discipline and courage, or
  worn out), the pace (lowest Constitution and Athletics), who notices
  (Perception, Lore, Intelligence), who follows a bad plan (Discipline
  against Wisdom), who opens the chest (the least disciplined who knows a
  lock), who sleeps on watch, who startles, whom they listen to and trust
  (the others' respect and trust), and how a purse splits (evenly among the
  honest, else to the greediest, more for anyone short of coin). Each has
  its line in `drills.*`.
- Jory's own twist for each drill is in `drills.json`: rush the Carry, put
  out the Long Watch's lights, lose the Wrong Map's leader after the chest,
  add a stranger to the Shared Purse. He sets it off at its beat only if the
  clerk has set none.
- The verdict is the party's true ranks on average, a rank off for a pair
  who rub, a bad plan nobody saw, or sleeping on watch; with the new bias
  rule `fighter_led`, Jory adds a rank when a martial class (by the file)
  leads. It is written as "C work", and "Not fit for work together yet"
  below F. Nothing else in the report is a number.
- Where it rubs is the pair who like each other least, under
  `drills.rub_liking_under`, or else whoever caused friction and whoever
  likes them least; with the incident.
- Drills change people: carrying together moves liking and respect up by
  `drills.carry_liking` and `drills.carry_respect` each way; each friction
  incident (complaining, the chest, a greedy split, sleeping on watch,
  following a bad plan) moves everyone else's liking for whoever caused it
  by `drills.friction_liking`. Then each pair's kind is looked at again.
- Harm: on `drills.harm_percent`, or `drills.rush_harm_percent` when
  rushed, the one whose pace sets the march takes a condition from the
  drill's list, written as `hurt` with `where: "drill"`, and goes to the
  Infirmary. The Long Watch and the Shared Purse cannot hurt.
- The Shared Purse's thirty copper is its cost, and the shares go into each
  member's own coin.
- Supper is free and not stamped, for people at supper in the hall; it
  reads who sits with whom (the one each likes best) and who does the
  talking, writes `drill_run` with the drill "Supper", and plays a line or
  two in bubbles. It moves no feelings.
- The party exam is played out at the end of its second day: each drill
  with Jory's twist, marked one for each incident that counts for a party
  (carrying, noticing, trust, listening, leading) and one against (a
  complaint, sleeping, the chest, nobody noticing, startling, a rub). It
  passes at `drills.party_exam_pass_marks`, at the lower of Jory's verdict
  and Hugh's, who has no fighter's lean. Jory and Hugh both sign it.
- A drill's report, and the party exam's, come to the desk the next
  morning, and are kept in each member's file.
- `drills.enabled` is on in `data/tuning.json` and off in the tests'
  fixture.
- The random player orders a drill every third day for a few free people,
  plays a beat or two with now and then a twist, sits a free party for the
  party exam every eighth day, and now and then watches supper.
  Six-month campaigns for seeds 42, 7 and 1234 differ from before
  throughout: they drill 7, 11 and 5 times (2 hurt in all), watch supper 1,
  7 and 3 times, sit the party exam 0, 1 and 1 times and charter one party
  (The Weathered Shield), and complete 37, 35 and 30 quests (25, 49 and 25
  before) with 15, 13 and 15 deaths (12, 14 and 19 before).

**The Magic Room (rooms phase R7)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Until the threats exist, the Lantern's signs come from the hazards of the
  quests someone has been on (R7-1): the visible tags and the hidden
  hazards of every quest a returned party of theirs went on, worded in
  `data/reports/reading.json` (the barrows' cold for `undead`, a tang of
  spellwork for `arcane`).
- Mirabel's purse starts at 240 copper (R7-2), so at the desk's starting
  share it runs dry around month six.

Where the plan was silent, or the code had it otherwise (the code wins,
G6):

- A reading is a run of kind `reading` in the existing engine, proctored and
  signed by Mirabel. Moves go through `test_move`: `hold` begins it (the Font
  and the Lantern are read at once) and, in the Circle, casts again as
  Mirabel judges; `push` casts past the warm chalk (the Circle only); `call`
  stops it. New actions: `appraise` and `set_ward_share`. Readings take the
  Magic Room's bookings, are stamped, and are paid from the desk.
- Consent (MAG-3): the Font and the Lantern are refused by anyone keeping a
  condition to themselves whose trust in the clerk is under
  `magic.consent_trust_under`, and the Font by a sheet's `refuses_font`
  below the trust it names, in their own words. The Circle needs no consent.
  A refusal costs the slot, is filed, and writes `refused_room` with
  `purpose: "reading"`.
- The Font's source is by their best class: study (Wizard), devotion
  (Cleric), nature (Druid), blood (Sorcerer), song (Bard), a bargain
  (Warlock). It names the best class whatever the file says. A sheet's
  `latent_spark` is found in someone whose class on file is not a caster,
  with the spark's own source; Bram's names nature, and the Druid in him.
  What it found is kept on them (`font_found`) and shows in their file.
- The Circle: reserve is the mean of Constitution and Wisdom, control the
  mean of Intelligence and a tenth of discipline, each plus twice arcane
  work. The chalk warms at a quarter of reserve casts, from 2 to 6 (a cast
  later with the wards lapsed: she stops too late). Reserve is read from
  the second cast, control from `magic.circle_read_rounds`; stopped
  sooner, the report says so. A sheet's `wild_magic` shows from the second
  cast. Each reads as a word band.
- The Lantern finds each magical condition not yet known on
  `magic.lantern_by_skill` at Mirabel's skill: `lantern` (3), and
  `lantern_bargain_marks` (2) for a bargain-mark, which the scrying mirror
  raises to 3 (its fixture data now names that skill). A find is written as
  `condition_found` with `where: "lantern"`.
- Mirabel's rules are in `sim/bias.gd` and her record. `borrowed_power`
  writes "borrowed; unreliable" in the margin of every reading of a warlock
  by file or best class, reads their control a band low, writes a
  bargain-mark as a danger, and leaves a warlock to train untaught unless
  the clerk asks, and then at skill 1. `untutored_blood` names a sorcerer's
  source on the Font and adds "untutored blood-casting" in the margin, and
  reads their control a band low. `collegium` reads reserve a band high for
  a sheet with `collegium`. `folk_working` adds "folk working; sound enough"
  to the margin for a Druid, Cleric or Bard on file and changes nothing
  else. Each band moved carries its reason.
- Accidents (MAG-5): every reading, and every training week in the Magic
  Room, rolls `wards.accident_percent`, doubled while the wards are lapsed
  and halved by the new chalk lines, plus ten for each cast pushed past the
  warm chalk. An accident leaves wild-magic burns and sends them to the
  Infirmary (`hurt` with `where: "magic"`). While the wards are lapsed,
  `wards.lapsed_death_percent` of accidents kill instead.
- The wards (MAG-4): at each week's end the desk pays its share (all it has
  if it cannot), and Mirabel the rest from her purse while it lasts. Paid in
  full they hold; short, they lapse. The chalk is fresh while the desk pays
  in full, worn while Mirabel pays any of it, broken once lapsed. Setting the
  share is free and recorded, and no more than the weekly cost. Mirabel's
  moves fire when the desk starts paying in full and when the wards lapse.
  Nothing is paid while `magic.enabled` is off.
- Appraisal (CAR-10): loot in `data/items.json` gains `magical`, `does`
  and `cursed`. The wight's ring (cursed, helps against the undead), grave
  goods (cursed), spell scrolls (help with arcane work) and silver trinkets
  (help against the undead) are magical. The armoury row shows what a
  magical thing does only once appraised, and "Unknown until appraised."
  before; it helps on the road either way. An appraisal costs
  `money.appraise_cost` and a slot, once per thing, and is refused unless
  the thing lies in `magic_room`. On screen, clicking the circle with a
  thing in hand carries it there.
- A magical thing is lent like gear. At dispatch, a cursed thing gives
  whoever it was picked for a curse nobody knows of, not even them.
- Wardwork (INF-9) is on: `money.wardwork_cost`, a day in bed, done by
  Mirabel, for magical conditions. Lifting a curse the Lantern found fires her
  move for a curse lifted in time.
- Caster training (MAG-6): someone whose class on file is a caster can be
  sent to train in the Magic Room, at any focus but a class, with no
  sparring partner. Their days there count toward the week. The chance is
  the yard's times `training.magic_factor`; Mirabel teaches wizards at her
  `training_wizards` (3) and other casters at `training_other_casters` (1);
  her move fires when one improves, and when the clerk orders a warlock
  trained. Her log lines go in each file; the yard's board shows only the
  yard's.
- `reading_taken` is written with them `read` and the clerk
  `ordered_reading`, size 2, and what it showed in words; it has file
  wording, an opener and an appraisal. `trained_week` gains the room.
- Both of the Magic Room's fixtures work now.
- `magic.enabled` is on in `data/tuning.json` and off in the tests'
  fixture.
- New optional cast fields, drafted (and marked `"draft": true` until they
  were approved on 3 December): Bram's
  `latent_spark` (nature), Nessa's `refuses_font` and her hidden starting
  `bargain_mark`; Isaura's `collegium` and `wild_magic` flags, and Odo
  Pell's `collegium`, are plain flags.
- The random player sends someone free for a reading every fifth day and
  casts the Circle a few times, carries anything magical to the circle and
  has it appraised when the desk can spare it, resets the desk's share of
  the wards once a month, sends a caster to train with Mirabel half the
  time, and lends magical things as kit.
  Six-month campaigns for seeds 42, 7 and 1234 differ from before
  throughout: they take 3, 4 and 4 readings (2 refused), appraise 9, 0 and
  5 things (3 of them cursed), lend 4, 0 and 2 cursed things out unknowing,
  log 5, 6 and 3 weeks of training with Mirabel with one accident in all,
  and the wards lapse in weeks 15, 17 and 16: sooner than at the starting
  share, since the random player sometimes sets the desk's share as low as
  5 copper, and a desk short of money pays what it has. They complete 57,
  41 and 41 quests (37, 35 and 30 before) with 12, 13 and 19 deaths (15, 13
  and 15 before).

**The staff as characters (rooms phase R8)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Staff beats that need systems not in the code are written as data with
  `waits_for` and stay inert; `GameData.warnings()` lists them (R8-1):
  Jory as the informer, whenever the Silver Ledger is drawn, and Mirabel's
  leave for the Waking (the threats), Hugh's "The desk" (the clerk's rank:
  the Grey Book counts toward promotions, and a good entry will count as a
  good mark in the review once the review reads it), Thava on the inquiry
  panel and Thava taking Saltmarch to the Chapter (inquiries), and the S
  exam (the threats). Thava's Saltmarch question itself now happens on her
  second visit, and Maren's answer is a secret on her sheet (the decisions
  of 3 December).
- Talking to staff uses a small graph of its own,
  `data/dialog/staff_talk.json`, until the conversation system's topics
  are widened to staff (R8-2).

Where the plan was silent, or the code had it otherwise (the code wins,
G6):

- The sheets in `docs/staff` are transcribed from the Guild Staff doc, and
  each record gains everything in its sheet; what the code already read
  (start, proctor skills, bias rules, voice, moves) is unchanged. Each row
  of "What moves" names the move the code fires; the new ones are fired
  where their events happen (a fixture for their room, exam week, a bout
  called right, a caster passing a body test Jory said they would fail, Hal
  or Bram re-filed, Isaura filed as a Sorcerer, Linna passing an exam, a
  charmer coming home with the work done, a visit with no result argued,
  Hugh's reports with a nomination, what is asked in talk). Two of Hugh's
  wait for the clerk's rank and two for inquiries. Hugh's "You ask about
  Lark" is two moves, below and at trust 70.
- A staff beat lives in the record's `arc`, as a cast beat does, and is in
  `sim/staff_story.gd`. When its conditions hold it happens: its effects
  apply, and its scene waits in their room (the Testing Room for the
  visiting examiner) until the clerk hears it, one at a time per member of
  staff. Stories are checked each morning, after looking in, after an exam,
  test or reading, after a re-filing, and when a scene has been heard. A
  `once_per: "visit"` beat can happen again each visit (Thava's name).
- Beyond the plan's seven new conditions (`room_watched_mornings_at_least`
  counts days the clerk looked in on their room; `bouts_called_right_at_least`;
  `examined_by`, from exams, tests and readings they ran or fought;
  `visit_number`; `rank_of_at_least`, by true rank; `flag_of`;
  `mind_eased_at_least`), the sheets need `after_beat`, `days_after_beat`,
  `trust_at_least`, `day_at_least`, `second_half`, `flag`, `not_flag`,
  `count_at_least`, `count_below`, `beaten_at_least`, `in_town`,
  `alone_with` (the only one from the hall in their room today),
  `filed_as_of`, `wards_lapsed`, `retiree`, `charmer_rated_high`,
  `mind_hurt_in_beds`, `candidate_died_on_visit`, `examiner_here` and
  `told_fact` (`{"id", "fact"}`: that adventurer has told the clerk that
  backstory fact; Thava's Saltmarch beat asks it of Maren).
  Beyond the plan's four effects (`bias_off`, for everyone or for one
  person; `add_fixture`; `staff_leave`; `take_on_successor`), they use the
  spirits, `move`, `flag`, `clear_flag`, `flag_of`, `skill`, `ward_share`,
  `refile` and `returns`.
- A bout is called right when the clerk calls one of Jory's that he would
  not have, while the candidate had lost the last round or was hurt.
- Bias breaks: Thole's quiet room (two hurts of the mind eased in her beds)
  switches off `low_spirits`, raises her `mind` skill to 2, and adds the
  quiet room, a fixture that comes only with the story. Jory's bell (after
  Ned, two bouts called right) switches off `never_call_brave`. Mirabel's
  talk with Nessa (after the Font, alone in the Magic Room) switches off
  `borrowed_power` for Nessa alone (`Bias.has_for`). Hugh's "The desk"
  switches off `charm_low` but waits for the clerk's rank.
- Thole's recall by the bishop also waits: it needs his physician, a new
  member of staff with the opposite bias, who is not built.
- Successors (RM-8): someone alive and off the roster for good (keeping
  house, gone by their story, or gone with a loss on them) can be taken on,
  as an orderly when they have Medicine 2 or more, or as the D bout's
  veteran once Jory's shoulder has gone. Their staff record is built from
  their adventurer data: name, people, age, the post and its room, their
  spirits and trust, skills from their own (Medicine for an orderly), no
  bias, and their greetings and goodbyes. The veteran fights the bout in
  Jory's place, with no shoulder to lock.
- Lark Penhallow's record is in Hugh's. She walks back in during the
  second half of the year, joins the roster with no back pay from this
  desk (`came_back` with `back_pay` 0), and sits the Panel with Hugh at
  once. Until the threats exist, she has been in Saltmarch.
- Someone who leaves the staff (Mirabel taking the chair) is gone: nothing
  in their room runs, readings are refused without a Warden, and their
  talk is closed.
- A "would like a word" notice is a message on the desk and a word on
  their door, not a paper.
- The random player hears every scene waiting, answering at random, and
  now and then talks to someone and asks what it can.
  It also sits someone martial for the D exam every tenth day, and calls a
  bout the candidate has just lost a round of, now and then. Six-month
  campaigns for seeds 42, 7 and 1234 differ from before throughout. Thole's
  hand is seen in all three, and Lark walks back in in all three. Jory
  tells of Ned in two (seeds 7 and 1234) and rings the bell in one, and is
  beaten in the third. Mirabel's talk with Nessa comes in one. Linna ends at
  E, E and D, so Mirabel's offer does not come. Nobody retired qualifies as
  a successor. They complete 46, 35 and 43 quests (57, 41 and 41 before)
  with 11, 16 and 13 deaths (12, 13 and 19 before).

**Your room (layout phase L7)**

`docs/design/full-build-plan.md` takes these as defaults, and the build
keeps them:

- Room and board are a weekly charge on the purse, 6 copper rent and 4
  food to start (`living.rent_per_week`, `living.food_per_week`), due on
  the week's last day: paid at the strongbox with `pay_living()`, free and
  recorded, or taken from the purse at the end of the due day (L7-1).
- Being put out for arrears is not built. `arrears` is kept for it (L7-2).
- Furnishings are bought from the purse on a tradesperson's bill with
  `buy_furnishing(trader_id, furnishing_id)`, recorded, with no time slot,
  and do nothing but look well (L7-3).
- The shelf shows only what the simulation keeps. It keeps no letters, so
  the shelf says "No letters yet." and nothing was added for it (L7-4).

Where the plan was silent, or the code had it otherwise (the code wins,
G6):

- Room and board are switched on by `living.enabled`, true in the game and
  false in the tests' fixture, so tests written before L7 keep their
  purses. While it is off nothing is due, `pay_living()` is refused, and
  no tradesperson brings furnishings.
- The charge falls at the end of the week's last day, before the wards'.
  What is due is this week's rent and food, if not yet paid, and any
  arrears; paying pays all of it, or is refused when the purse cannot
  cover it. A week paid early is not charged again. A purse short at the
  week's end goes to nothing, the rest is added to `arrears`, and an
  `arrears` notice says how much is owed.
- `view()["living"]` also gives whether it is on, the week's rent, food
  and total, whether this week is paid, and the purse, for the strongbox.
- The eight pieces are a wolf-pelt rug (Hilde Vorn, the butcher), a brass
  lamp, an iron-framed chair and a washstand and basin (Doran Kettle, the
  smith), a painted view of the Ash and a patched quilt (Sabine Orrel, the
  enchanter), a shelf of old books (Magister Quell) and a pot of rosemary
  (Mistress Dunn), from 3 to 16 copper. Each is small or large; the rug,
  the chair, the quilt, the books and the washstand are large, and take
  both hands as the crate does.
- A visiting tradesperson brings up to `living.furnishings_per_visit` (2)
  of the pieces they sell that the clerk does not own yet, drawn on a
  generator of its own, so the rest of the visit is drawn as before. Each
  piece is owned once.
- Owned furnishings are their own list, `view()["furnishings"]`, not the
  armoury: they are never lent, sold or counted in the stock. Each has a
  room as an item does, `desk` when bought, and `move_item` moves it. The
  screen keeps them out of the guild's stores, and keeps the guild's things
  out of your room.
- `Layout.furnishings` keeps each spot by the furnishing's uid, as `items`
  does, not by its id. One with no spot, or on a spot already taken, stands
  on the first free one. The room has six spots: the wall, the sill, the
  corner, two on the floor (the middle one larger, for a rug) and the foot
  of the bed.
- The stairs are the hallway's door `stairs`, and the room keeps the room
  view's look-in off: nobody else is there.
- Turning in ends the day as the snuffer does, then cuts to the desk.
- The window's season is the month: spring for months 1 to 3, then summer,
  autumn and winter.
- The random player pays room and board early now and then, buys a
  furnishing it can afford now and then, and carries what it has bought
  upstairs. Six-month campaigns for seeds 42, 7 and 1234 differ from before
  throughout, since the random player draws more. They complete 43, 36 and
  41 quests (46, 35 and 43 before) with 10, 17 and 12 deaths (11, 16 and
  13 before). All three end with six or seven pieces in the room. The
  clerk ends with 16, 0 and 1 copper, and 0, 52 and 38 owed in arrears.
  Before L7 the purse ended at 325, 255 and 295: the commission comes to
  about 10 to 12 copper a week, so room and board take nearly all of it.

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
  townsfolk, right of the talking spot, until their quest is
  posted or they leave. Clicking them offers See client and Turn away. A
  client's face comes from their quest's id, so their figure and the
  interview show the same person. When the counter is crowded, everyone
  there stands closer together, and nobody shares a spot.
- The art, people's breathing and blinking, and where they stand use none of
  the simulation's random numbers, so a seeded month plays out the same.

**The campaign**

- `calendar.day` counts across the whole campaign: day 29 is the first day of
  month 2. Weeks are counted within each month, so a week never runs across two
  months; the calendar and the summaries say "Month 2, week 1".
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
  every party they join loses `fit.per_misfiled_member`; with
  `resolution.misfiled`, they cost no fit and grow at half instead (see
  Growth and kit).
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
  sent out with someone dear or apart from a partner (`sent_with_dear`,
  `split_up`), paid, paid less than the slip promised, hurt, a friend hurt, and so on. Each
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

- A pair's chemistry is the average of how each feels about the other: their
  liking for them, which starts from their sheets and changes with what
  happens (see "Relationships" below). Someone a sheet does not mention
  starts where both people's sociability puts them. Talents such as Patter
  and Lecturer adjust it by the partner's temperament. Quests finished
  together warm a pair by moving liking; Nessa's Stared at doubles that.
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
- A job offered (`offer`) is turned down, for free, by anyone with morale at
  or below `refusal.morale_at`; or a dreaded tag on the slip and morale at or
  below `refusal.dread_morale_at`; or a quest rated `refusal.rank_gap` or more
  above their rank on file and courage below `refusal.brave_at`. Someone whose
  sheet says `never_refuses` always goes. There is no randomness in it.
  `dispatch` asks nobody: it sends only a party that was offered the job
  today, with that kit, and all agreed; otherwise it is refused with "Ask
  them first.", for free.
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
- With `resolution.misfiled`, someone filed in a class that is not their best
  grows at half (stage Q8): they rise only half the ranks from the true rank
  on their sheet to their potential, rounded down; their growth speed is a
  step slower (fast to steady, steady to slow, slow to half of slow); and
  each attribute grows at half its chance, at a rank-up and in training.
  Experience past where they stop waits for them. Refiling them, or six
  weeks retraining them into the class on file, gives it all back.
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
- Each thing lies in a room: on the desk, on the counter, in the Armoury,
  the Cellar, the Magic Room, the Infirmary or your own room. Goods bought by
  bill or at a debrief land on the desk; gear a party brings back is left on
  the counter. `move_item` carries a thing to a room, for free, unless it is
  out with a party or lost. No rule reads the room yet.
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
  good or bad it was to them and how strongly it sits, from the event type's
  record in `data/events/` and the rules in `data/memory/appraisal.json`. Their sheet's own `appraisal` entry wins
  outright, the way a sheet's own reactions do.
- Bram's sheet has one: he is glad to be filed as anything but a Barbarian,
  and sorry to be filed back as one. Tamsin's makes the guild carrying her
  pay home sit strongly enough with her that she mentions it.
- News the whole hall sees reaches everyone in town: a death at a debrief,
  a party marked dead, someone marked dead walking back in, and someone
  leaving the guild. They remember it as having seen it. Everything else
  travels by gossip (see "Gossip" below).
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

**Relationships (conversation system, stage 2)**

The stage 2 brief is in `docs/design/`. Where it left a detail open, or the
build changed one:

- Feelings live on each person, one way: liking (-100 to 100), trust,
  respect and attraction (0 to 100), toward everyone on the roster. They are
  made when the second of a pair signs on. Liking starts at the sheet's
  chemistry times `relations.liking_per_chemistry` (Bram's 6 toward Tamsin is
  60); a stranger starts where sociability and Charisma put them, times ten.
  Trust starts at `relations.trust_start` plus a sheet's `trust_in`; respect
  at `relations.respect_start`, plus `relations.respect_per_rank` for each
  rank the other is above them on file, plus a sheet's `respect_for`;
  attraction at 0, or a sheet's `drawn_to_person`.
- `Chemistry.feeling()` reads liking over ten, so on day 1 the fit, story
  beats, the debrief talk and anything else that reads it see the numbers
  the sheets wrote, within 0.1. A test checks every pair of the eighteen and
  the cohesion of several parties.
- The fixed warmth per quest together is gone. Finishing a quest together
  moves liking, trust and respect by the rules on the event types' records
  (`relations`, in `data/events/`): +3, +2, +2 for a job that went well; +2, +3,
  +1 for a costly one; trust +1 for a retreat; -2 all round for a bad failure
  or a disaster. A blow taken, pressing on, a rescue, a friend seen hurt,
  being sent out with someone they hold a grudge against, a friend walking
  back in, and a rival rising a rank each have a rule. One quest moves any
  of a pair's values by at most `relations.quest_cap`. Nessa's Stared at,
  which doubled the old warmth, now doubles what a quest adds to liking
  toward and from her, and the cap with it.
- Pressing on "went badly" when anyone came home hurt or the quest was not
  completed. The event carries it as a fact.
- What a pair are to each other is the strongest kind whose test holds:
  kin, like kin, feud, grudge, mentor, rivals, close friends, friends, or
  none. On day 1 the lines are read as written, which gives exactly the two
  grudges the prose describes (Hal toward Corvin, Isaura toward Odo Pell)
  and no feuds. After that a kind changes only when its test passes or fails
  by `relations.hysteresis` beyond the line, and the whole test must pass by
  it: a pair that stopped being friends are friends again when both likings
  reach 50, not when one does.
- Kin and like kin are read from either sheet; `kin` must be written on
  both. A grudge's holder, and a mentor pair's mentor, are kept with the pair.
- The mentor test reads ranks on file, like respect. The rank gap, the
  Mentor talent or empathy, and the quests together are hard lines; only the
  pupil's respect has hysteresis.
- A change into or out of friends, close friends, grudge, feud, mentor or
  rivals is a `relation_changed` event. Both remember it as it is, not scaled
  by how much they like the other, and nobody else knows of it: the clerk
  learns of it only from what they say and do.
- Each week, liking nothing moved drifts `relations.drift_per_week` back
  toward where it started, trust and respect toward 50, and attraction fades
  by `romance.attraction_fade_per_week` between people who did not sit
  together (nobody does until hall life arrives).
- Compatibility is worked out when the second of a pair signs on, by the
  brief's formula, with ages in human years by `romance.age_factor`; a
  sheet's `compatibility` entry wins. Someone with no age on their sheet
  takes no life-stage penalty. It does nothing until romance arrives.
- Story beats: the `chemistry` effect moves liking by its value times ten.
  New conditions `kind_with`, `romance_with`, `liking_at_least_for`,
  `liking_below_for`, `married`, `in_feud` and `grieving`; new effects
  `relation` and `relation_both`.
- All of it is hidden. With a file open, F3 shows that person's four
  feelings toward everyone, and what each pair is.

**Hall life (conversation system, stage 2)**

- Each morning, after spirits settle and before anyone comes to the desk,
  the day in the hall is decided for everyone free to sit: in town,
  debriefed, not badly hurt and not resting. Someone waiting for a debrief is
  at the counter; someone badly hurt stands. It uses a generator of its own,
  seeded from the campaign's seed and the day.
- On the campaign's first morning people take their seats but exchange
  nothing, so day 1 reads exactly as the sheets wrote it. Exchanges start on
  day 2.
- People choose a table in order of sociability, highest first (roster order
  on a tie), each taking the table whose sitters they like best on average,
  if that is at least `hall.join_at`. A table is barred to them if anyone
  there is in a grudge or feud with them either way, if they like anyone
  there `relations.grudge_at` or less, or if they have taken sides against
  anyone there. An empty table is the last resort, taken only when no table
  with people will do. Someone with sociability under `hall.alone_below`
  stands unless their partner is already seated.
- The hall's twelve spots are four tables of three, by their places: front
  left, front right, back left and back right of the hearth. Those at no
  table stand by the walls.
- Each pair at a table has one exchange a day. What could pass between them
  is decided in `sim/hall_life.gd` from who they are; the weights among
  those, and what each does, are in `data/relations/interactions.json`. When
  nothing fits they simply sat together. Rivalry becomes an argument on a
  roll of `hall.rivalry_argument_percent`; an argument is twice as likely
  when either is undisciplined. The teaser is the more sociable of two who
  would tease; the comforted is whoever is in low spirits or grieving.
- Everything hall life does to a pair in a day is capped at `hall.daily_cap`
  a value, through the same cap quests use.
- An argument, a comfort, courting, teasing that stung, or any exchange that
  changed what the pair are to each other is remembered as a `hall_exchange`
  event: by both, and by the others at the table as something seen.
  Arguments are size 2, the rest size 1. The clerk learns of none of them
  from the event itself, only by overhearing.
- Sides in a feud are taken each morning before seating, the first morning
  included: everyone in town who likes one side `feud.side_at` or more and
  the other less loses `feud.side_liking_per_day` toward the other side and
  will not sit with them that day.
- Two people at a table who could be a couple grow drawn to each other by
  `romance.attraction_per_day`, scaled by their compatibility. Nobody can be
  until sheets carry `drawn_to` (see "Romance").
- A pupil gains `mentor.xp_percent` more experience from a quest finished
  with their mentor in the party, on top of what the Mentor talent gives.
  Each pair of rivals in a party adds `rivals.fit` to the fit, as a flat
  bonus, and `rivals.press_on_percent` to the chance of pressing on.
- The clerk sees who sits with whom: each table of two or more becomes an
  entry in the clerk's knowledge each day. The file's "Keeps company with"
  names the two or three people seen with them most over the last
  `hall.company_days` days, in words. Anyone seen sitting with them is a
  person the clerk can ask them about.

**Overheard talk (conversation system, stage 2)**

- Up to `hall.overheard_per_day` of the day's exchanges are audible: notable
  ones first, then pairs with an exchange written for them, then the rest,
  each group in roster order. A "..." shows over each such table all day.
  The bubble gives away only the table; who spoke and what they said are
  known only once read.
- Listening in is free and not stamped, but it is recorded, so a replay
  reads the same words. Reading an exchange writes it into the clerk's
  knowledge as `overheard`, with both people, the words and the exchange's
  event if it wrote one. Both become topics in each other's chats, and
  recall works on each line. The note can be read again later by its key.
- What is said is chosen when the hall decides the day, from the truth:
  the same interaction and the pair's real feelings. The exchange bank
  (`sim/exchange_bank.gd`) picks like the line bank: the most specific
  exchange wins, one written for the pair scores two over a generic one,
  nothing the clerk has read repeats within `talk.repeat_days`, and the
  generator is seeded from the campaign's seed and the day. An exchange's
  conditions: `liking_both_at_least`, `liking_both_below`, `liking_at_most`
  (a toward b), `kind`, `romance`, `compatibility_at_least`, `feud`,
  `grieving`, `morale_band` and `condition` (a's). Lines are by `a` or `b`,
  with `text` and or an `aside` in brackets; `{a}` and `{b}` fill with short
  names. Teasing, comfort and mentoring cast `a` as the teaser, comforter or
  mentor. Every interaction must have a generic exchange for each liking
  band (warm, 60 or more both ways; cool, 20 to 59; cold, below 20), checked
  at load.
- Exchanges the clerk does not open are gone at the end of the day.

**Talking about people (conversation system, stage 2)**

- People on offer in a chat widen to anyone the clerk has seen them sit
  with or overheard them with.
- Asked about someone they are anything to (a kind other than none, or a
  romance), the answer gains a part, `person.relation`, before the shared
  memory, with conditions `kind`, `romance`, `holds_grudge`, `feud`,
  `mentor_of`, `pupil_of` and `kin`. Talk of a romance is for a clerk they
  trust `talk.romance_trust_at` or more; below that they deflect, in voice
  (`romance_guarded`).
- Asked about work, after seek, avoid and dread they name whom they would
  go out with (`work.with`: the person on the roster they like best, if
  they like anyone at all) and, with trust of `talk.dread_trust_at` or
  more, whom they would rather not (`work.not_with`: a feud, a grudge they
  hold, or someone they trust `relations.distrust_at` or less; the one they
  like least). Naming someone this way tells the clerk of a falling-out.
- When the clerk knows of a falling-out (an overheard argument, or someone
  they named), the People heading offers "Patch it up with {person}", asked
  like any topic, once a day per pair. It works on a roll of
  `mediate.base_percent`, plus their trust in the clerk above 50 over 2,
  plus their empathy above 50 over 4, less how far their liking sits below
  `relations.grudge_at`, with the approach's own `mediate` adjustment from
  `data/talk/approaches.json` (warm +10, businesslike 0, pressing -10). The
  roll comes from the chat's own generator. If it works their liking rises
  by `mediate.liking` and they sit with the other next morning, once every
  side that holds something has let it go (a grudge is its holder's to let
  go; a feud needs both). If it fails, their trust in the clerk falls by
  `mediate.failed_trust`. Either way it writes a `mediated` event the clerk
  knows, and the answer, `mediate`, says how it went (`worked`). A
  falling-out the clerk has seen patched from that side is offered no more.

**Romance (conversation system, stage 2)**

Told in the game's cozy register: courting, walking out, quarrels,
weddings, and the end of things. Nothing explicit, in lines or in data.

- Two people can be drawn to each other only when both are adults
  (`romance.adult_age` on the sheet; no age, no part), neither is kin or
  like kin to the other, each one's `gender` is among the other's
  `drawn_to`, and neither is courting, a couple with or married to someone
  else. One romance at a time; no affairs. A sheet without `drawn_to` takes
  no part, so romance is off until part 6 writes the fields.
- An approach happens at a table: when both are drawn to the other
  `romance.approach_at` or more and fond `romance.approach_liking_at` or
  more, on a roll of `romance.approach_percent` a day. It is the pair's
  exchange that day (courting, notable), the one with more Courage makes it
  (more Sociability on a tie), and both remember it (`courting`, size 3).
  The roll comes from the hall's generator, and only pairs who qualify roll,
  so every other pair's day is as it would have been.
- Jealousy: anyone else drawn to either of them `romance.approach_at` or
  more remembers it (`jealous`, size 2), likes the new partner
  `romance.jealousy_liking` less, in full and outside the day's cap, and
  holds it against them in the hall as a grievance until the memory fades,
  so they may argue.
- Each morning after the hall: courting that has run `romance.courting_days`
  with both likings at `romance.couple_liking_at` or more becomes a couple
  (`became_couple`, size 3). Courting where either liking has fallen under
  `romance.approach_liking_at` ends quietly, as a `broke_up` of size 2 with
  the cooler one leaving.
- Each week, before departures, every couple and marriage rolls to break up
  at `romance.breakup_percent` times (100 - compatibility) / 50, plus
  `romance.breakup_stress_percent` for each strain that week: an argument
  between them (both arguing, not one looking on), a pressing-on that went
  badly with both there, one of them away more than `romance.apart_days`,
  or a grudge or feud with a friend of the other. A marriage rolls at
  `romance.married_breakup_percent` percent of that. A break-up (`broke_up`,
  size 4, with a floor of `memory.floor.broke_up`) is the colder one's
  leaving; both likings fall by `romance.breakup_liking`, in full. Under
  `romance.bitter_below` compatibility both fall at least the hysteresis
  under `relations.grudge_at`, so the pair becomes a feud rather than merely
  cool (the brief says "a grudge"; at the line itself the kind would not
  change).
- A couple for `romance.marriage_after_days` rolls each week for a proposal
  at `romance.proposal_percent` times compatibility / 100. The wedding is a
  `married` event of size 4 the clerk knows, with the hall looking on, a
  notice, and `romance.wedding_morale` for everyone in the hall who likes
  either of them (liking above 0). The couple settle how they will work, by
  their temperaments, kept on the pair as its mode: `one_retires` when the
  less ambitious of the two has Ambition under `romance.retire_ambition_below`
  and the other is ranked `romance.retire_spouse_rank` or above (checked
  first, being the larger change); otherwise `never_split` when either has
  Empathy of `romance.never_split_empathy_at` or more or Discipline under
  `romance.never_split_discipline_below`; otherwise `together`. The clerk
  learns the mode from what they do and say, never from a label.
- `never_split`: neither goes out without the other, unless the other is
  hurt, away or dead. `one_retires`: the less ambitious leaves the roster
  (`retired`, size 4, the clerk knows; it counts in the week's departures,
  costs nobody loyalty, and the notice is a warm one) but is still about the
  hall, sits at the tables and can be talked to. They come back to the
  roster if their spouse dies.
- Sending someone out with their spouse, partner or a close friend fires
  `sent_with_dear`; sending someone out while their partner or spouse, who
  could have come, stays behind fires `split_up`. Both have defaults in
  `adventurers.json`.
- A death ends a romance (a party only marked dead may yet walk in, so
  theirs is kept). A romance with someone who has left the guild ends once
  the week's departures have had their say, so a partner can follow them.
- Asked about someone, a courting pair or a couple says so only to a clerk
  they trust `talk.romance_trust_at` or more (see "Talking about people").

**Grief and leaving together (conversation system, stage 2)**

- When someone dies, or is marked dead, everyone who liked them
  `grief.friend_at` or more grieves for `grief.days` days, doubled for a
  close friend, kin, like kin, a partner or a spouse. Someone grieving
  refuses quests in their own words, and comfort in the hall comes to them
  first. Someone marked dead who walks back in is grieved no more.
- At the week's departures, someone grieving who lost a spouse, partner,
  kin or like kin leaves on a roll of `grief.leave_percent` (reason `grief`).
  Then, in a second pass so a couple go the same week, anyone whose spouse
  has left the guild leaves too, and a partner (a couple) or kin follows if
  their liking is `leave.follow_liking_at` or more. A sheet's `leaves_with`
  stays and is one case of this (reason `follows`). The notice says who.
- Refusing a job gains three reasons, checked after the old ones: a grudge
  (liking of `refusal.grudge_at` or less toward anyone in the party), a
  spouse they will not go without (`never_split`), and grief. These are said
  from the line bank's `wont_go` lines with a `reason` condition and a
  `{person}` (a sheet's own first, then `generic.json`); the old reasons keep
  the sheet's `wont_go` voice. Each answer to an offer carries `reason` and
  `person`, so tools can count refusals by cause.

**Promises (conversation system, stage 2)**

- Six kinds, in `data/talk/promises.json`, each with a person, a tag or
  nothing besides its days: `send_with` (kept when they are sent out
  together in time; broken when they are sent out without them, or the
  days run out), `keep_apart` (kept by the days running out; broken by
  sending them out together), `keep_together` (kept by the days; broken
  when one is sent out without the other, unless the other is hurt, away
  or dead), `work_soon` (kept by sending them out in time; broken by the
  days), `no_tag` (kept by the days; broken by a quest showing the tag) and
  `rest` (kept by the days; broken by sending them out before).
- A promise is offered where something is asked of the clerk, in the
  clerk's words from the file: in a request to go out with someone or not
  to (the yes is the promise), in a request for work turned down with a
  promise of work soon, at a farewell visit (rest for grief, work soon for
  loyalty run out), and in a chat under a Promises heading, from what the
  clerk knows: to keep them from someone they fell out with (a known
  falling-out), to keep them and a known partner together (a wedding the
  clerk saw, or a romance they told the clerk of), no work of a tag they
  refused for dread this week, rest after a refusal for grief this week,
  and work soon after turning down their request for work this week.
  Making one is part of the recorded ask or choice, never an action of its
  own, and the same promise is not made twice.
- Its terms are written once, in a `promise_made` event the clerk knows
  (size 2), and kept on the adventurer. The file lists open promises under
  Promises, in words, with the day each runs to.
- Every dispatch checks every open promise, of the party's members and of
  everyone else (`send_with` is also broken when the other is sent out
  without them). Each morning, promises whose days have run out are kept
  or broken by it. Keeping one is `promise.kept_trust` and a `promise_kept`
  of size 2; breaking one is `promise.broken_trust` and
  `promise.broken_liking` and a `promise_broken` of size 3. A death or a
  departure ends every promise made to or about them without either.
- The dispatch form shows, in red ink, each promise the ticked party would
  break (`work_soon` has no warning: nothing on the form breaks it). The
  clerk can still stamp it. The dispatch result carries `reason` and
  `person` for a refusal, and the clerk's record of the last refusal seen
  is what offers a promise against it.
- Two new requests at the desk, rolled before asking for work and under
  the same daily cap and cooldown: to go out with someone next time
  (`work_requests.with_percent`: a partner, their mentor, or a close
  friend, whichever they like best) and not to (`work_requests.not_with_percent`:
  a grudge they hold, a feud, or someone they trust `relations.distrust_at`
  or less). The clerk promises it (`send_with` or `keep_apart`), refuses
  with a reason, or curtly. They take a promise as a yes and a refusal as
  a refusal, and `asked_for_work` records the kind and the person. All
  requests are off when `work_requests.chance_percent` is 0.

**Farewell visits (conversation system, stage 2)**

- Someone about to leave for any reason but a story beat comes to the desk
  the next morning instead, when their trust in the clerk is
  `farewell.trust_at` or more or their liking `farewell.liking_at` or more.
  So does someone who retired on marriage. It costs no slot. A partner who
  would follow them follows the week after, once they have gone.
- They say why, in their own words (the sheet's `farewell_<reason>` lines,
  or anyone's): loyalty run out, grief, following someone, or retiring. The
  clerk can let them go well, ask them to stay (`farewell.appeal_percent`,
  plus their trust above `farewell.trust_at` over 2), or promise what fits
  the reason (`farewell.promise_percent`, plus the same): rest for grief,
  work soon for loyalty run out. Following someone and retiring cannot be
  talked round. The roll is the conversation's own.
- If they stay, their loyalty rises to `farewell.stay_loyalty`, the promise
  is made, and grief no longer makes them roll to leave over that loss. If
  not, they go that day. Left unheard all day, they go as they meant to.
  Either way it writes `farewell` (size 3), which the clerk knows.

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

**Gossip (gossip, lies and standing, pull request 1)**

The design is `docs/design/gossip-lies-standing.md` and its build brief
`docs/design/gossip-lies-standing-build-brief.md`. This pull request builds
gossip between people. Where the brief left a detail open:

- `gossip.enabled` is on in `data/tuning.json`, off in the tests' fixture,
  and on in the golden master's settings. The golden campaigns, the scramble
  test and the year at scale were recorded again with it on.
- Each day, for each pair at a table, the first tells the second, then the
  second tells the first. A teller ranks what they could tell by its score
  (an older memory first on a tie), takes as many from the top as they have
  tells left that day (`gossip.tells_per_day`) and rolls each against its
  score. A failed roll is not made up from further down the list.
- What someone could tell: their memories of tellable events, not faded,
  that the listener neither knows of (a belief) nor was in. A heard memory
  fades twice as fast as a lived one (`half_life_percent` 50 on every
  `heard_of` appraisal), so news stops travelling sooner than it is lived.
- The score is `base_percent`, plus the teller's liking for the listener (out
  of 100) times `score.bond`, their sociability times `score.sociable`, less
  their discipline times `score.discreet`, plus `juice_per_point` a point of
  juice and `size_per_point` a point of size as the teller believes it, plus
  `fresh` times how much of the memory's strength is left, plus
  `close_to_home`; capped at `score.cap`, and never below 0. Close to home
  means the news is about someone both of them know, or about the listener's
  friend, close friend, rival, mentor, pupil, kin or like kin, or someone in
  a romance with them. Knowing someone is having been on a job with them or
  being anything to them: everyone on the roster has feelings toward
  everyone else, so that alone is not knowing them.
- Bad news is not told to someone's face: news the teller feels badly about
  (valence below 0) scores 0 with someone it is about, unless the two are
  friends or close friends. Whom news is about is its type's
  `witness_subject`.
- Someone who was there tells it as it was. A retelling passes on the
  teller's own version, and three things are rolled once each. It grows
  (`exaggerate_percent`, plus `exaggerate_undisciplined_percent` for someone
  below `temperament.undisciplined_at` discipline): the size goes up one, to
  at most 5, and one fact with a scale goes a step up it; a fact at the top
  of its scale, or with a value not on it (a condition with its own name, for
  a hurt), is left alone. The reason goes wrong (`wrong_reason_percent`):
  another of the type's `reasons`. The wrong person is blamed
  (`wrong_person_percent`, plus `wrong_person_grudge_percent` when the teller
  holds a grudge against them): for a hurt or a death on a job, the blame
  moves to another of the party who came back, never to anyone who was not
  on the job. Changes to anything but a soft fact are dropped.
- A hurt or a death on a job carries `blame` when the job went badly after
  someone pressed on: whoever pressed on. No golden campaign had such a job,
  so moving the trip events out of `Simulation` left the golden masters as
  they were.
- A version counts as drifted, for choosing its lines, whenever it has
  changes, even one that has put a fact back as it was.
- `left_guild` gets its reason wrong as loyalty, following someone or grief,
  never as a story's own reason.
- On being told: the pair each gain `share_morale` and `share_liking` toward
  each other once a day, however much passes between them. The listener
  forms a heard memory (part `heard_of`, `via` "heard") from the type's
  `heard_of` appraisal over the event as they were told it, as close to them
  as whoever it is about. A friend's death heard of keeps the floor a friend's
  death has. Then the type's rules from `saw` or `in_hall` move how they feel
  about the people in it, at `feelings_percent` of each rule's value,
  rounded, toward people they already know only. Rules toward the whole hall
  do not apply again.
- A break-up is defining only for the two in it: news of one has no floor,
  however bitter, and fades like any other.
- A heard memory is never read as lived. An opener is never a heard memory,
  and the quest topic's incidents are what they lived. Asked about someone,
  a shared memory they only heard is said as a rumour, with its source. A
  heard memory never makes a grievance in the hall; a loss heard of, not yet
  faded, still makes someone want comfort.
- The type of every rumour exchange is `gossip` (weight 0 in
  `data/relations/interactions.json`, so never picked). When the day's
  telling passes something of `exchange_juice_at` juice or more between a
  pair with no romance approach, the juiciest one is their exchange, from
  `generic.gossip` (warm, cool or cold) with `{rumour}` and `{source}`. Its
  draws come from the gossip's own generator, so each pair draws from the
  hall's generator the same number of times either way. The exchange keeps
  the version the listener was given (after any drift), and that is the one
  the clerk holds, from the teller, on reading it.
- `HallLife.run` returns `rng_state`, the hall generator's state at the end,
  so a test can check that rumours do not change its draws.
- The chat has "What's the talk?" under People (`talk`, cost 1), offered
  only with gossip on. They tell the clerk the best of what they could, by
  the same score with their bond to the clerk (trust and liking, averaged),
  no roll, no close-to-home and no bad-news rule. It is never drifted for the
  clerk and does not count toward their tells. Nothing they have told the
  clerk before, in a chat or as a rumour, is offered again. With nothing to
  tell, `talk.nothing`.
- The clerk holds what they hear, in the version told, as a belief from
  the teller, beside whatever is on file; hearing it again from the same
  person adds nothing. A rumour line in a chat is one entry in the clerk's
  knowledge (`rumour`, with its source), whatever it refers to, and recall
  says "Mira passed it on". The words of an overheard rumour are not marked
  as heard lines, so the line bank's repeat rule does not count them.
- The words of a soft reason are in the `talk` topic's `reasons`
  (`data/talk/topics.json`), with "had their reasons" for any other.
- New tuning beyond the brief's: `exchange_juice_at`, `share_morale`,
  `share_liking`, `wrong_person_grudge_percent` and
  `exaggerate_undisciplined_percent`.
- The witness subjects added for this: `broke_up` the one left, `took_the_blow`
  the one shielded, `rescued` the rescued, `pressed_on` whoever pressed on,
  `promise_broken` and `promise_kept` the one promised, `became_couple` the
  partner, `courting` the one approached, `jealous` the jealous one,
  `retired` the one retiring, `quest_returned` the members, `overruled_infirmary`
  the one signed fit, `rose_a_rank` the one who grew, `filed` the one filed,
  `sat_exam` the one who sat, `chartered` the party, `turned_away` the one
  turned away, `signed_on` the one signed, and `relation_changed` the pair.

**Gossip (gossip, lies and standing, pull request 2: the clerk's part)**

Where the brief left a detail open:

- Passing news on is `pass:<event id>`, not the brief's `tell:`, because
  `tell:` already passes on a test report in a chat. All five are chat
  topics raised through `ask`, each with a patience cost of 1, under a new
  Gossip heading; no new action was needed.
- What the clerk can pass on: tellable events the clerk has an entry for, in
  any way, and what the clerk made up, newest learned first, at most
  `gossip.offered` of them, with the older ones behind "Others...". The
  rumours to quash are capped the same way, newest first. Left out: what the person told the clerk or was
  told by the clerk, what the clerk knows they were in (on file, or made up
  about them), and the clerk's own being caught out. Something the clerk has
  only by rumour may be passed on even to someone who was there.
- The clerk's version is the truth when the clerk knows the event other than
  by rumour (seen, on file, or told by someone who was there), and otherwise
  the newest version the clerk was told. What the clerk made up is told as
  made.
- Told something new, they hold it from the clerk, form a heard memory, and
  feel about its people as an onlooker, as at a table, but with no lift for
  sharing. Someone who already knows it is told nothing new (`pass.knew`);
  someone who was there is told nothing (`pass.there`) and catches the
  clerk out if the clerk's version is not what happened (`pass.false`).
- Starting a rumour is one `invent` choice carrying its picks; the screen
  shows them a step at a time and sends `invent:<template>:<about>:<with>`,
  which `HallTalk.offers` checks against the picks. About whom: anyone else
  on the roster, alive (not the staff, who sit at no table and so could
  never hear it back). With whom: anyone else on the roster but whom it is
  about. On which job: those the clerk sent them on that are still in the
  game. A template whose third pick has nothing to offer is not shown.
- An invention is an unreal event in `Beliefs`, with `stands_for` 0 and its
  template, about and with on it. People passing it on say it in the
  template's `retold` words, whom they had it from as `{source}`, and "the
  desk" for the clerk; the clerk says its `told` words. A favourable
  invention is favourable to whom it is about: `kind` on the template.
  `quiet_pass` names the rank above theirs on file.
- Someone named in a true event knows it, so is never told it; someone named
  in an unreal one does not, so can be told it, which is how they catch it.
- Deny counts the distinct people they had it from, other than the clerk,
  hall news counting as one; each beyond the first raises the trust needed.
  A failed denial's count is kept on their rows (`denied_failed`); every one
  after the first costs `deny_failed_trust`.
- Correct is offered where the clerk's file says otherwise, and then always
  works. For a true event: the version the clerk knows they hold (what they
  told the clerk, or what the clerk told them) has any change, and the clerk
  has the event other than by rumour. For an unreal one: an exam not on
  file as told, a filing that still has whoever left on the roster, no
  condition on file for whoever was hurt, or a debrief sheet for the job
  that does not show it. Nothing on file speaks to who is walking out with
  whom, or to a rescue or a blow taken away from any job. A true event
  corrected is a new row from the clerk, marked `corrected`, in the file's
  version, with a fresh heard memory in place of the old; an unreal one is
  disbelieved.
- Drop works on liking of `drop_liking_at` or more and discipline at or
  above `temperament.undisciplined_at`. If it fails they are marked `urged`:
  the next time they weigh it, it scores the cap, they tell it once more,
  saying the clerk did not want it said (a rumour line with `urged`), and
  are then marked `urged_told` and pass it on no more. They never tell it
  back to the clerk.
- Deny, correct and drop are offered for every rumour the clerk knows a
  person holds, until the clerk has got them to disbelieve it or set them
  right; drop until they have dropped it. Only marks the clerk put on their
  rows decide this, so hearing it again from someone else changes nothing on
  offer. Hearing it again does make them pass it on again.
- A disbelieved belief's heard memory keeps its place with strength and
  floor 0. What it moved in how they feel about its people is undone from
  pull request 3 (below).
- Being caught is checked whenever news reaches someone, at a table or from
  the clerk. The chain counts tellers up to and including the clerk; each
  before the clerk must be on the roster or staff. Knowing better: for a
  true event, being in it and holding a version with changes; for an unreal
  one, being named in it, in the true event it stands for, or sent on its
  job. Once per rumour and catcher: no second `clerk_caught` for the same
  rumour with them in it.
- `clerk_caught` has size 3 and is about whom the rumour was about (part
  `about`, the type's witness subject), with the catcher as `caught_them`;
  when they are the same, they play `about` only. Its facts are `kind`,
  `rumour` and `about`. Whom a true event is about is the first of its
  witness subjects; it is favourable when that part's base feeling is above
  0. The clerk's file has it: "You were caught out in what you had put about
  Mira."
- The costs apply when it is written, to the catcher and to whom it was
  about, and to everyone told of it after. Others' chance of morale is rolled
  on the gossip generator at a table and on the chat's generator in a chat.
  Only trust and liking actually lost are owed back, and a week's end gives
  `return_per_week` of each back until repaid (`_owed_back_week`, after the
  romance step).
- `Simulation.marks_against` counts one for each `clerk_caught` written. The
  review that reads and clears it is pull request 5's.
- Telling a private fact from a file (a known condition, a confided backstory
  fact), and backstory beginning to travel, are not built here: nothing yet
  lets the clerk pass one on, so the change to keep a belief about a
  backstory fact by owner and fact id waits for the pull request that does.
- The random player raises one of the gossip topics, where there are any,
  one time in ten (`GOSSIP_CHANCE`), drawn apart from the other topics, so a
  chat with none on offer (gossip off, as in the old saves' settings) draws
  as it always did.
- Saves are version 7: version 6 had no `owed_back` on anyone and no
  `marks_against`, and upgrades with none.

Who reads what this stores (rule 14):

- Heard memories and beliefs of unreal events: everything that looks up the
  event of a memory or a belief goes through `Gossip.event_of`: the telling
  step and the clerk's "What's the talk?", the words of an overheard
  rumour, asking about a person (`HallTalk._person`), wanting comfort, and
  the F3 overlay. The readers that look in the Journal itself (an opener,
  the quest topic's incidents, a grievance) skip heard memories, which are
  the only memories of unreal events. The clerk's knowledge holds an unreal
  event's id on a rumour entry; its questions that look entries' events up
  in the Journal either skip rumour entries or read a missing event as no
  match.
- The marks on belief rows: the telling step (`Beliefs.is_quashed`, and
  `urged` in `Gossip.tellable`, `score_of` and `_tell`), and the chat's
  choices (`ClerkKnowledge.rumours_held_by`, `Beliefs.ever_marked`).
- `clerk_caught`: memory (appraised by `kind`), the clerk's file, the line
  bank (openers and rumour lines), the telling step and its costs, the
  check that it is written once per rumour and catcher, and the clerk's
  choices, which leave it out.
- `Person.owed_back`: `Gossip.caught_costs` adds to it and
  `Gossip.repay_week` pays it back. Nothing else reads it.
- `Simulation.marks_against`: written by `Gossip.check_caught`; nothing reads
  it until the review.

**The clerk's reputation (gossip, lies and standing, pull request 3)**

Where the brief left a detail open:

- The reputation rides on `gossip.enabled` and has no switch of its own, so
  the golden master's settings are unchanged. The amounts in each type's
  `reputation` entry are the design's table, approved on 3 December:

  | Type | Split by | Own | Others |
  |---|---|---|---|
  | `promise_kept` | | +4 | +1 |
  | `promise_broken` | | -8 | -3 |
  | `filed` | `direction`: below, below explained, at, above | -4, -1, +2, +2 | -1, 0, 0, 0 |
  | `asked_for_work` | `answer`: refused with no reason, ignored | -2, -2 | 0, 0 |
  | `pay_carried_home`, `kit_seen_to` | | +2 | 0 |
  | `quest_returned` | `losses`: deaths, deaths underrated | -6, -12 | -2, -2 |
  | `overrule_went_badly` | | -6 | -2 |
  | `sat_with` | | +3 | +1 |
  | `clerk_caught` | `kind`: favourable, unkind | -2, -6 | -2, -2 |

- `own` is for every part but `saw`, `in_hall` and `heard_of`, which take
  `others`. The view counts each event once, by whichever of their memories
  of it counts most now, so hearing it twice is not two broken promises, and
  skips a memory let go (strength 0).
- `Person.clerk_view` is `temporary` rather than the brief's `derived`,
  because a hidden field may not be derived (`FieldKinds`). It is today's
  view, worked out again on the first read of a day from
  `Person.clerk_memories` (derived: each memory of such an event and its
  amount, kept as memories form and rebuilt after a load), since a view
  fades every day without anything being written.
- Staff form no memories, so a member of staff's view is how far their trust
  in the clerk has moved from where their sheet starts it: the staff events'
  reactions and being told the clerk was caught out.
- Two event types are new. `overrule_went_badly` (size 3, tellable, juice 3)
  is written at the debrief of a job that failed, with gossip on, for each
  member who went out signed fit over the infirmary's advice, alive or dead,
  seen by the rest who came back. `sat_with` (size 1, tellable, juice 1) is
  written when the clerk sits with someone in an infirmary bed, seen by
  whoever else is in a bed; sitting with someone out of bed is no event.
- `quest_returned` gains a hidden fact, `losses`: `none`, `deaths`, or
  `deaths_underrated` when the clerk rated the job below its true rank. It is
  written only with gossip on, so an old save played on writes what it
  always did.
- Learning of something the clerk did (any memory formed as one of the
  others: a witness, the hall, or told) moves trust by `others` and loyalty
  by `reputation.loyalty_percent` of it, rounded, once per person and event,
  and keeps what actually moved on the memory (`moved`). `clerk_caught` has
  `"moves": false`: being told of it already costs trust (`Gossip.caught_costs`).
- Told of something at a table or by the clerk, what it moves in how they
  feel about its people is kept on the heard memory (`felt`). When the
  memory is let go (disbelieved after a denial, or a true event set right
  from the file), both are taken back and the pair's kind worked out again.
  A true event corrected forms a fresh memory in the file's version, which
  counts, moves and is felt anew. A memory from a version 7 save has
  neither, so letting it go takes nothing back.
- The bands: `warm` from `reputation.warm_from`, `cold` below
  `reputation.cold_below`, `wary` between, which is where everyone starts.
  Someone warm or cold greets the clerk with their band's greeting before
  their own sheet's; wary falls back to their sheet's, as before. A wary
  aside is one of the mood asides, said only when nothing else is.
- Someone cold answers "What's the talk?" with a decline and tells nothing.
- News of something the clerk did is held back from the clerk's own "What's
  the talk?" unless the teller trusts the clerk at least
  `reputation.say_trust_at` or is undisciplined
  (`temperament.undisciplined_at`). At a table it travels like any other.
- `Reputation.average` is over the roster, alive, and the staff who have not
  gone. Nothing reads it until the review.

Who reads what this stores (rule 14):

- A type's `reputation`: `Reputation.on_formed` and
  `Reputation.clerk_memories_of`, through `EventLog.reputation_of` and
  `EventLog.reputation_moves`; `EventLog.validate` checks it.
- `Person.clerk_memories`, `clerk_view` and `clerk_view_day`:
  `Reputation.of`, and through it `Reputation.band` (greetings, asides, the
  talk decline, the line condition `clerk_view`) and `Reputation.average`.
  The F3 overlay works the view out afresh from `clerk_memories`
  (`Reputation.worked_out`). `Quash` marks the day stale when it lets a
  memory go.
- A memory's `moved`: `Reputation.has_moved` (once per event) and
  `Reputation.undo`. A memory's `felt`: `Gossip.unfeel`. Both are written
  only by `Reputation.on_formed` and `Gossip.feel`, and undone only by
  `Quash`.
- `overrule_went_badly` and `sat_with`: memory (appraised by part), the
  clerk's file, the line bank (openers and rumour lines), the telling step,
  and the reputation.
- `quest_returned`'s `losses`: the reputation only. It is hidden from the
  clerk, and the file wording does not use it.

**Lies, dodges and holding back (gossip, lies and standing, pull request 4)**

- `honesty.enabled` switches it on: off in the tests' fixture, on in
  `Golden.SETTINGS`. With it off, each caller decides as it did before
  (`Honesty.as_before`), so a campaign without it plays as it did.
- The scores (design 4.1), approved on 3 December. Concealment is the matter's privacy
  (`honesty.privacy`: open 0, guarded 20, secret 40) and its stake
  (`honesty.stakes`: backstory 20, condition 25, quest 20, relationship 20,
  deed 20), plus `pressed_dislike` (10) when someone whose courage is under
  `dislikes_pressing_below` (30) is pressed, and `low_patience` (10). Telling
  is trust up to `trust_most` (40), loyalty up to `loyalty_most` (15), and
  `warm` (10), `businesslike_work` (10, for a job or a deed) or `pressed`
  (16). They tell when telling is at least concealment. The honest hold
  back, or dodge at a gap of `lie_gap` (20) or more; anyone else lies at
  that gap or when asked straight out, and dodges below it.
- Low patience is read as it stood when the question was put, before the
  question took its share. Read after, every second question about
  themselves would meet low patience, and the trust levels the talk tests
  use would no longer open a guarded fact.
- The numbers keep today's gates at the trust levels the talk tests use: a
  guarded fact is held back at trust 50 taken warmly (37.5 against 40), and
  told at 60 (41.5) or pressed at 50 (43.5); a romance is held back at 52 and
  told at 60. `tests/test_honesty.gd` plays those cases with honesty on.
- The callers:
  - "Tell me about yourself": an open fact they have not told, then their
    first untold guarded fact, then a secret. Holding back a guarded fact is
    the decline it always was; holding back a secret says nothing of it, as
    before. A lie is "There's not much to tell" (`yourself.nothing`).
  - A person, when the pair are courting, a couple or married: holding back
    is the guarded line, a dodge is `dodge.relationship`, and a lie denies it
    (`romance_denied`). While they keep it from the clerk, a memory of the
    romance is not what they bring up about the two of them either.
  - "How are you keeping?", when they hide a condition they know they have:
    owning up makes it known, written as `condition_found` at `hall`.
    Holding back and lying both say the keeping line as the clerk's file has
    them; the lie is recorded as one.
  - The debrief, in its own commit: a matter of kind quest, secret, asked
    straight out with no approach. Its concealment (60) is more than trust
    and loyalty can pull (55), so the answer is exactly whether they are
    honest. The golden masters did not move in that commit.
- Holding back reuses the lines that already held back (the decline, the
  guarded romance lines the cast have in their own voices, the keeping line)
  rather than new `hold_back.<kind>` topics, which would have left those
  voiced lines unsaid. Dodges have new lines. A job and a deed have no
  caller in the hall yet, so no dodge lines.
- A lie is kept (`Honesty.keep_lie`) as an unreal event standing for the
  true one. A denial is the new type `nothing_happened`, with the liar as
  `denied`. Any other lie is the true event with the facts it changes
  (`said`, and for a table of facts `said_parts`), soft facts only. The liar
  has a row with `how: "lie"`, the clerk a row from them, and the truth is
  kept beside both. Asked again, they find their lie and tell it again
  (HON-4). The event also keeps the kind and privacy of what it hides
  (`matter`), for when it is put to them.
- A romance denied stands for the pair's newest `courting`, `became_couple`
  or `married` event; a romance they arrived with has none, so only the words
  are a lie. A backstory lie is not kept: a backstory event's id can differ
  after a load (`EventLog.add_backstory`), and saying there is nothing to
  tell says nothing that could differ next time. A condition has no event to
  stand for, so that lie is the line alone.
- Contradictions (`ClerkKnowledge.contradictions_for`) are the clerk's rows
  from the liar about their own lie, still believed, set against two
  sources:
  - another account: any other row of the clerk's, from someone named, about
    the true event or another story standing for it, that has it happen
    where the lie denies it (or the reverse), or tells a fact the lie
    speaks to otherwise;
  - the file (`record_against`): for a lie, the true event on file, and
    either a denial or a fact the lie speaks to that the file has otherwise.
    A debrief lie speaks to the party's bands, the hazards and the loot's
    wear, none of which is on the event, so the file never contradicts one.
- `heard_otherwise:` names the newest such source, in the choice and in what
  the clerk says, and the source loses `named_source_trust` (3) at once. The
  liar answers by Honesty again, asked straight out, with the stake raised by
  `contradiction_stake` (10).
  - Owning up: the clerk's rows on the lie are marked disbelieved and the
    liar's dropped, and their line refers to the true event, now on file,
    and to a romance as told.
  - Holding to it: `contradiction.held`, recorded as a lie when it is one.
    Held against the file, they are flagged `caught_out`, a person flag, so
    there is no new save field.
- Caught out: `correct` is offered for a rumour the clerk had from them, or
  that someone told the clerk they had from them, and it works. With
  nothing on file to set it right by, they stop believing it, as for
  something made up.
- Catching by rank: `clerk.read_scores` is 0, 12, 14, 15, 17, 18 by
  `clerk_rank`, so nobody is read before the first promotion. A line said as
  a lie carries `lie` in the transcript. When the read score is at least the
  liar's charisma it also carries `mark`: `aside` from
  `clerk.aside_from_rank` (1), with a `shifty` aside after the line in place
  of any other, or `italics` from `clerk.italics_from_rank` (4). The view
  carries `mark`, never `lie`. Nothing promotes the clerk until pull
  request 5, so for now no lie is read in play.
- The scramble test needs no allowed place for the mark: the mark is set as
  the line is said, and the clerk's rank is 0 in its campaign, so scrambling
  charisma changes nothing it can see. `test_honesty.gd` checks the mark at
  every rank over a month played with half the cast below the honest mark
  and the lie gap at 0.
- The debrief's own lines are not marked: they are said by its dialog
  graph, not the hall's. Its lies are kept.
- `Golden.SETTINGS` gains `temperament.honest_at` 50, the game's own. The
  tests' tuning has it at 0, which makes everyone honest, and the golden
  masters would not have moved. With it, campaign 1234/99 keeps a debrief
  lie; nobody in the three campaigns is asked about themselves often
  enough to reach a guarded fact. `Golden.old_save_settings()` takes both
  out again.

Who reads what this stores (rule 14):

- A lie's unreal event (`lie_by`, `said`, `said_parts`, `matter`) and its
  rows (`how: "lie"`, and the listener's): `Honesty.own_lie` (the same lie
  told again); `ClerkKnowledge.contradictions_for`, `other_account` and
  `record_against` (the choices); `ClerkKnowledge.own_account`, which keeps
  someone's own account out of the rumours to quash; and `Contradictions`
  (the answer), which marks them when they own up.
- `nothing_happened`: the same. It is not tellable, and nobody remembers
  being `denied`.
- The `caught_out` flag: `Quash.from_caught_out`, for `correct`.
- A transcript line's `lie`: the tests only. Its `mark`:
  `Simulation.conversation_view`, and through it the chat window and the
  hall's speech bubbles.
- `condition_found` at `hall`: as any `condition_found`.

**The clerk's career (gossip, lies and standing, pull request 5)**

Where the brief left a detail open:

- The career is on with `career.enabled`: on in the game and in
  `Golden.SETTINGS`, off in the tests' fixture. With it off there is no
  review and the rank stays at `clerk.start_rank`, which still sets the
  authority, the quota and the commission.
- `career.ranks` holds the six ranks, each with a `title`, the highest exam
  rank the clerk may sign (`authority`), the weekly `quota`, and
  `commission_points`, the copper added to each commission paid into the
  purse, for a job and for a sale. `exams.clerk_authority` and
  `quota.completed_per_week` moved into it. Everything reads them by rank
  through `Career.authority`, `Career.quota` and `Career.commission`.
- The authority keeps the game's own F, E and D at ranks 0 to 2. The
  design's table has F to D at rank 0 and F to C at ranks 1 and 2, which
  would have taken the E and D exams from Hugh at the start. Ranks 3 to 5
  have the design's B, A and S. Exams from C up are run away by the
  visiting examiner, so those three change nothing yet.
- The quota is 3, 3, 4, 4, 5 and 5 a week, and the commission as now, then
  1, 1, 2, 2 and 3 copper more, as the design has them.
- A week's quota is the one at the rank the clerk held that month, worked
  out from the reviews (`Career.rank_in_month`), so a promotion does not
  change the figures of weeks already past.
- The review runs at each month's end, before the month's summary
  (`Career.month_end`), and is kept in `Simulation.reviews`. Its parts:
  - Quota: met in `quota_good_weeks` (3) weeks or more is good, in
    `quota_poor_weeks` (1) or fewer poor.
  - Deaths: the Journal's `died` events in the month. Under-rated are those
    on a job the clerk rated below its true rank, and the deaths the
    inquiry record keeps (someone dead at a rank the clerk certified, or in
    an exam far above them), each person once. Good is none under-rated and
    at most `deaths_good_most` (1) in all; poor is `deaths_poor_underrated`
    (2) under-rated, or `deaths_poor_all` (4) in all. Deaths in town count
    toward the total.
  - Profit: good when the desk's earnings in the month beat its spending
    (the week sheets count every change to the desk), poor when the desk
    budget ends the month below zero. The clerk's own room and board does
    not count.
  - Reputation: `Reputation.average`, good from `reputation_good_from` (5),
    poor at `reputation_poor_at` (-5) or below.
- A mark against (`Simulation.marks_against`, one for each `clerk_caught`)
  lowers one part a step at the next review, however many there are: the
  first fair part to poor, or if none, the first good part to fair. Then
  they are cleared.
- The result is good with no poors and `good_goods` (2) goods, poor with
  `poor_poors` (2) poors, and fair otherwise.
- A good review strikes off one warning and counts toward a promotion:
  `goods_to_rise` (2) since the last change of rank, not necessarily in a
  row. A poor review is a warning. Warnings standing at
  `warnings_to_dismiss` (3) is dismissal: the month's summary comes, then
  the campaign's, and the campaign is over. Two standing is formal notice.
  A rank is never lost, and there is no rank above Director.
- A promotion and a warning are events: `clerk_promoted`, with the new
  `title`, and `clerk_warned`, with the `warnings` standing and whether it
  `dismissed` the clerk. Everyone in town is in the hall for them. Both are
  tellable (juice 3 and 4) and on the clerk's file, and count toward the
  view of the clerk (others +1 and -1), without moving trust or loyalty.
- The month's summary gains `review` when the month had one: each part's
  mark in words, the result, and what follows, from
  `data/reports/review.json`. The reputation shows as a mark, never a
  number. The screen shows it below the month's figures, and the
  plain-text summary has it too. A month with no review has a summary
  exactly as before.
- The summaries' figures moved from `Simulation` to `Summary`, to make room.
- Saves are version 8: version 7 had no `good_reviews`, `warnings` or
  `reviews`, and upgrades with none. `tests/fixtures/save_v7.save` was
  recorded before the change. `Golden.old_save_settings()` takes
  `career.enabled` out.
- In the golden campaigns, every review is fair or good, and nobody is
  promoted or warned in their two months, so their daily traces are as they
  were. Over the year at scale the random player is warned once, at month
  6, has it struck off by a good review at month 7, and is never promoted:
  the other ten reviews are fair. The year plays differently from day 169.

Who reads what this stores (rule 14):

- `Simulation.reviews`: `Career.rank_in_month`, for the quota of a week
  already past, and `Career.shown`, for the month's summary.
- `Simulation.good_reviews` and `warnings`: `Career.review`, and
  `Career.dismissed`, which `end_day` reads to end the campaign.
- `Simulation.clerk_rank`, now raised by the review: as before, the exam
  authority and the read score (`Honesty`); now also the quota and the
  commission.
- `Simulation.marks_against`: read and cleared by the review.
- `clerk_promoted` and `clerk_warned`: as any tellable event the clerk has a
  part in. Memory (`in_hall`, `heard_of`), the clerk's file, the line bank
  (openers and rumour lines), the telling step and "What's the talk?", which
  holds news of the clerk back unless the teller trusts the clerk or is
  undisciplined, and the view of the clerk (`Reputation`).

**The dialog rework, stage D1: the worst lines stopped** (`docs/design/dialog-direction-2026-12-04.md`, section 5; each is a default David can change, and every new or rewritten line is a draft)

- Hall gossip is half-heard (`dialog.fragments`). An exchange that passes a
  rumour is one line of narration, not a spoken scene: who told whom, what
  the clerk caught (`Fragments.caught_of`: a third person's name, the job's
  name when it is the teller's own news from one, the clerk when it is about
  the clerk, or nothing) and how the listener took it, by how they feel
  about the news (lines in `data/lines/generic.json` of kind `fragment`,
  with the condition `caught` and a valence band of 20 either side). The
  clerk learns no rumour from a fragment: only that the two talked. The
  record keeps who, whom, about whom and the event (`fragment` on the
  overheard record), for leads in stage D3. The written pair exchanges
  (`data/lines/exchanges.json`) are not used for gossip while it is on.
- One answer to a question (`dialog.one_answer`). Asked about someone, they
  answer what that wording asks (`aspects` in `data/talk/topics.json`):
  "how do they seem to you" is how they feel about them; "would you work
  with them" is whether they would (someone they shun first, then the one
  they hold dearest, then a relationship, then a job they shared, then how
  they feel); "any trouble" is a grudge, feud or rivalry if there is one,
  else how they feel. Asked about work, "what should I keep you off?" is
  answered with what they dread (when they trust the clerk enough) or will
  not take, or with a plain "nothing" (`work.none`); the other wordings
  with what they want.
- An aside only on a change (`dialog.asides_on_change`): the clerk sees how
  they are, their mood and how they take the clerk (`Adventurer.seen_at_desk`,
  as first met: healthy, steady and wary), and a stage direction comes only
  when one of those has changed since, at most once a conversation.
- A job is "gone hazy" (`dialog.hazy_rule`) only when it was at least
  `dialog.hazy_after_days` ago (84, a season), and never to a pressing
  question; until then a faded memory is answered as it felt.
- How a job ended is said in words, not as its tier's name: `{outcome}` in
  the event's gist and the rumour lines, from `tier_words` on
  `data/events/quest_returned.json` ("with the job done", "without
  finishing it", "having lost everyone"). Lines told by someone who only saw
  it are no longer in the first person (a `role` condition on them, and a
  witness line for each).
- The kit offer is the fix's own words: each `fix` on a sheet's kit has an
  `offer` with its `text` ("The guild will pay for proper lessons with that
  rapier, if you'll take them."), and GameData.validate() requires one.
- The six generated adventurers have their own words for being hurt and
  badly hurt (`voice.hurt`, `voice.badly_hurt` on their sheets), in the
  voices their sheets already have. Lark Penhallow, a staff member's
  returning adventurer, still uses the shared ones.
- A cast opener that names a job (`{quest}`) about being hurt needs one
  (`{"where": "quest"}`), so a hurt from the yard or an exam is not "that
  job".
- A plot job's name is read whole in talk (`HallTalk.subject_of`): it was cut
  at its first colon, so "Tell me about" a plot job named nothing.
- Each line written or rewritten is marked `"draft": true`; a fix's offer
  has its own `draft`; an event record lists its drafted fields in `draft`
  (`GameData.warnings()` names them); the six sheets list `voice` in
  `draft_fields`.

**The dialog rework, stage D2: one thing on their mind** (`docs/design/dialog-direction-2026-12-04.md`, 3.1 and section 5; each is a default David can change, and the replies are drafts)

- One thing a day (`dialog.one_thing`). A person brings the clerk at most
  one thing a day (`Adventurer.mind_day`): a story scene, a request at the
  desk (asking for work, to go with someone or not, or to say goodbye), or
  the strongest memory they have not told the clerk, which opens a chat in
  the hall. A story scene due that morning comes first: they do not also
  ask for work (`Simulation.due_beat`). Whoever has brought the clerk their
  one thing greets them plainly in the hall that day, however many times
  the clerk talks to them.
- The opener is a beat (`OnMind`, the `on_mind` node of
  `data/dialog/adventurer_talk.json`). After what is on their mind, the
  clerk is offered two or three replies, written by kind of event in
  `data/replies/` (45, in eleven kinds), and "[Say nothing.]", before
  the question sheet. Those that ask come first, then those that nod; at
  most three.
- A reply that asks ("What happened out there?") is answered with the
  lines already written for that job, the other person in it, or how they
  are (the record's `ask`, or the reply's own), one line, with the reply's
  approach landing as a question would. A reply to their own news costs
  `dialog.reply_patience` of their patience (0).
- A reply that nods ("Good work.", "I'm sorry.") gets a short line back
  (kind `reply`: "Thank you, clerk.", "Aye. Thank you.", "If you say so."
  to a pressing word), and its approach lands.
- Saying nothing says nothing: the clerk's line is not written
  (a `silent` choice), and the question sheet follows.
- "Were you close?" is never asked about the dead: a reply that asks
  about a person is offered only when someone else in it is alive.
- The test players answer it: the curious player takes the first reply (an
  asking one when there is one), the random player any reply or nothing.
- In the tutorial week, a reply that asks about their job ("What happened
  out there?") counts as asking them about it.

**The dialog rework, stage D3: leads, follow-ups and the index** (`docs/design/dialog-direction-2026-12-04.md`, 3.2, 3.3 and section 5; each is a default David can change, and the lead wordings and follow-ups are drafts)

- The first page (`dialog.leads`). The question sheet opens on the
  follow-ups to the last answer, "How are you keeping?", the leads under
  "Lately", and business (the kit, pay, patching up, promises, advice,
  gossip, what someone told otherwise). The rest is the index, on the
  second page: themselves, work, the talk, the roads, and every job and
  person the clerk knows of with them, each job and person marked "(new)"
  in faint ink when the clerk has learned something of it since last
  asking them about it (never asked counts as new).
- A lead (`Leads`, `data/leads/`, 24 wordings in draft) is made from
  something the clerk learned of them: a debrief report (the job, being
  hurt, someone brought home, a blow taken for someone, a death seen), the
  infirmary, a rank gained, a marriage, sitting with someone, someone else
  telling the clerk of something with them in it, their naming someone,
  news of them passed on, a table listened in at, or gossip half-heard
  there, which puts a lead on both their sheets. It is in the clerk's
  words ("The report says you were hurt.", "Odo brought you home.", "I
  heard Cass's name at your table.") and is answered as the subject it
  asks about: the job, the person, how they are, work or the talk.
- At most three leads (`dialog.leads_shown`), the weightiest then the
  newest, one a subject and one of each wording, from what was learned in
  the last four weeks (`dialog.lead_days`). What they have told the clerk
  of themselves is no lead, and how someone feels about them is none
  either: only something that happened, or a falling-out. Someone else's
  word on them, or news of them passed on, is a lead only when the clerk
  first had the thing from it (`ClerkKnowledge.first_learned`): a job told
  over again, or one already on file from the report, is not.
- Asking spends a lead, and so does asking about its subject from the
  index or through a reply to what was on their mind: once their answer is
  heard, what the clerk learns of it from then on is new
  (`ClerkKnowledge.asked`).
- Follow-ups (`dialog.follow_ups`, with one answer on): after an answer
  about a job, a person or work, the pieces one answer leaves out are
  follow-ups at the top of the sheet, each once, gone once the clerk asks
  something else. "Go on." after a job tells the incident behind it,
  offered when the clerk knows something befell them on it that they have
  not told; after a person, something they lived through together, offered
  when the clerk knows of something both were in and they still carry a
  memory with the other to tell. "And the two of you?"
  tells what the two of them are, or how they feel, offered when the clerk
  has seen or heard them together. "Anything you'd rather not do?" and
  "And what would suit you?" are the other side of work. A follow-up costs
  a question's patience, and tone still decides how it lands and whether a
  romance is told. With nothing more behind it, a plain line
  (`follow.none`).
- Offered only from what the clerk knows: a follow-up never shows that
  something hidden is there.
- A line the clerk could raise from the top ("Tell me about ...", what
  they just named) is not printed when a lead asks the same.
- The curious player follows every follow-up and lead first.

**The dialog rework, stage D4: stances and links** (`docs/design/dialog-direction-2026-12-04.md`, 3.8, 3.10 and section 5; each is a default David can change, and every stance, voice type, fact sentence and stance or link line is a draft)

- The game supplies facts and the writing supplies feelings
  (`dialog.stances`). What is on someone's mind is said as one turn: a
  plain fact sentence (`data/facts/`, by event type: "Tomas got badly
  hurt.", "Wren's party came back from "The Basilisk Trail" beaten."),
  then a stance line that says how they take it, never restating it.
- News of someone else is on their mind too (`Stances.news_memory`): the
  strongest memory they have not told the clerk, seen or heard of, at
  `dialog.stance_at` (25) or more, that they take a stance on and have a
  line for. It is said in place of their own when it sits more strongly
  with them. News they heard is told as they believe it, and the clerk has
  it as a rumour.
- Their own news (a job, being hurt) is said this way only when no opener
  of their own fits: a hand-written opener comes first, and the shared
  openers, which word a feeling for anyone, give way to it.
- The stance (`Stances.pick`, `data/stances/`, 13) is worked out from the
  situation: whose it is, how it went for them, how close the speaker is
  (close: kin, friends, a mentor, a romance or a feeling of
  `dialog.stance_close_at`, 4, or more; a rival: a feud, a grudge, rivals
  or `dialog.stance_rival_at`, -3, or less; otherwise distant), how they
  know it, the kind of event, whether they were there, whether it was on
  a job, the parts each played, and their temperament. The heaviest stance
  that holds wins. For their own: pleased or shaken (not for walking back
  in after being given up for dead). For whoever brought them home or took
  a blow for them: grateful. For someone close: worry, relief (they were
  the one brought home), pride, grief. For anyone else: admiration (the less ambitious), envy (the
  ambitious), unease, told-you-so (the hard-hearted, about a job they were
  not on), guilt (the kind-hearted, about a job they were on), grief at a
  distance. Nothing holds: neutral, and neutral news is not said.
- Who speaks which lines: the hand-written cast only their own (on their
  sheets, 155 lines, in their voices; a stance they have no line for is
  not spoken by them). Everyone else speaks the shared lines of a voice
  type (`data/voices/`: timid, warm, proud, bold and steady, by courage,
  empathy and ambition), or the one named on their sheet (`voice_type`;
  the starting six have one each, and Garrick his own lines, in the third
  person).
- Links (`dialog.links`): when the news has in it someone from an earlier
  job of theirs, or is the same kind of job, and they remember that job at
  `dialog.link_at` (40) or more, they tie the two together in place of the
  stance ("First "Spiders in the Weaving Shed", now this. Edda again.",
  "It's "The Sealed Library" all over again.").
- The clerk's replies to news of someone else are their own
  (`data/replies/news.json`): "Were you close?" (answered as that person),
  "I'm sorry to hear it.", "Good news, that.", "I'll bear it in mind."

**Misremembering** (conversation requirements MEM-7, MEM-8, MEM-12, MEM-13 and HON-7; each is a default David can change, and the ways are drafts)

- As time goes on, someone's memory of something they were at drifts with
  their temperament (`Misremember`, `memory.misremember`): once they have
  had it a week (`memory.misremember_after_days`), a way of
  misremembering (`data/misremembering/`) may take hold. Whether it does is
  fixed for the person and the event, so they keep the same version.
- The ways: the undisciplined tell it bigger (a step up the scale, hurt to
  badly hurt, and bigger all round); the brave play their own hurts down;
  the hard-hearted come to remember blame that was theirs as someone
  else's, among those who were there; the ambitious recast their own part
  (a push on they led went well enough; the blow they took saved a life);
  the kind and unassuming play their own part down. Each takes hold half
  the time.
- Only soft facts drift. That it happened, who was there, deaths,
  standing, paperwork, kinship and the terms of a promise never do (MEM-8,
  MEM-12), nor their backstory. News they heard drifts by gossip's rules,
  not these.
- They believe their version (`Gossip.believed`): it fills what they say
  of it (an opener, a fact sentence, a rumour line), it is what they pass
  on to others, and the clerk is told it, as a belief from them with the
  truth kept beside it. Told their own version back, they do not catch the
  clerk out.
- It is never marked as a lie, at any clerk rank (HON-7): only a lie gets
  the aside or the italics. The clerk's notes, set against the file, are
  how the clerk can tell.

**The dialog rework, stage D5: long gaps, plain filler, the hall** (`docs/design/dialog-direction-2026-12-04.md`, 3.4 and 3.5; each is a default David can change, and every glimpse and plain line is a draft)

- A heard line is spent for a long gap (`dialog.long_gaps`, `SpentLines`):
  a character's own line, and any stance or link line, once heard is not
  said again for `talk.spent_days` (84, a season). The gap doubles with
  each hearing, up to `talk.spent_max_days` (168), so a line is heard at
  most three times a year. Each wording counts on its own, and how often
  it has been heard is kept with the person.
- Shared lines keep the short gap (`talk.repeat_days`), and so do
  greetings, goodbyes, excuses, "not today", plain lines, fact sentences
  and any line marked `repeatable`.
- A line never heard beats one that has come back. When every line that
  fits is spent, a shared line is said before one of their own comes round
  early.
- Nothing new: asked again about a job, a person or work when the clerk has
  learned nothing of it since last asking them, they say something plain
  (`plain` lines, by voice type: "Nothing's changed with Tomas since you
  asked.") and there is nothing to follow up. That, or a "nothing" answer
  about the talk, the roads or themselves, takes the question off their
  sheet until something new comes in: for a job or a person, anything the
  clerk learns of it; for the roads, a sighting they have to tell (nothing
  on one road takes every road off with it); for the rest, a debrief, or
  something the clerk saw, heard or was told of them. How they are keeping
  never goes.
- A spent stance is not brought up: what is on their mind, already said in
  those words, waits. Their backstory, once told, is not told again.
- The hall is watched more than heard (`dialog.glimpses`, `Glimpses`): the
  generic scenes are no longer overheard. A scene written for the pair gets
  first call among what the clerk can overhear that day, when what passes
  between them fits it and it has not been heard within the long gap
  (counted from what the clerk overheard). Otherwise the clerk sees a
  glimpse (`data/glimpses/`, 40 lines across nine interactions): one line
  of narration from who sat with whom and what passed between them
  ("Maren and Garrick share a table. Neither says much."). Gossip stays
  half-heard, as fragments. A glimpse can be clicked, as a line said can,
  to recall what the clerk knows of the two (and so can any narration that
  bears on something the clerk knows).

**The dialog rework, stage D6: turning points** (`docs/design/dialog-direction-2026-12-04.md`, 3.9; each is a default David can change, and every turning point is a draft)

- A turning point is a beat of the cast's (`Turns`, `data/turns/`, one a
  file). It waits on what has happened to them: a story beat's conditions,
  and `been_through` (they had a part in so many events of a type, with
  given facts, counted from the event log, not from what the clerk knows),
  `turned` and `not_turned`, `close_died` (kin, like kin, a friend, a mentor
  or pupil, or a romance has died since they signed on) and `mentoring`.
- It plays as their arc's beats do, and after them: one with choices brings
  them to the desk to have a word; one without comes as a notice. What it
  changes for good is in its effects, most often a temperament trait.
- From then on some of their lines are said in new words. A line of a
  turning point replaces one of theirs, taking its kind, topic and
  conditions; a changed voice field (greetings, goodbyes, how they are
  keeping, asking for work) replaces that field. A replaced line is not
  said again. Where two turning points replace the same line, the later
  one's words are said. The new lines are their own, so they are spent for
  long as theirs are (stage D5).
- At most one a person in `dialog.turn_gap_days` (84, a season), counted
  from the last. Which come, and in what order, depends on the run.
- What has happened to them is kept with the person (`turned`, the turning
  point and its day), saved and never shown.
- The first batch is three each for Tamsin, Hob, Corvin and Edda, the four
  who ran dry soonest: losing her nerve, holding the door and the empty
  chair for Tamsin; one too many, one more year and taking a pupil for Hob;
  dropping the act, souring and no songs for Corvin; off the page, the
  second name and taking a pupil for Edda. None repeats a beat of their arc
  or a milestone on their sheet.
- The second batch is three each for Hal, Dunmore, Bram and Nessa, the next
  four by how much they are heard: too far ahead (he led a party on and it
  went badly), what it's for (his sister's letter) and passing through (his
  loyalty stays low) for Hal; speaking up (two jobs gone wrong), a new post
  (loyalty) and left standing (asked for work and turned down three times)
  for Dunmore; standing in front (he saw someone hurt beside him), his own
  chair and slow to mend (badly hurt) for Bram; done waiting (two jobs gone
  wrong), her mother's work (a death in the guild) and known at the gate
  (four jobs done well) for Nessa. Each waits on things that happen in a
  four-month run in some campaigns and not others: a check of four
  campaigns found nobody took a blow for Hal and Bram had almost no talk in
  the hall, so neither waits on those.
- The third batch is three each for Isaura, Maren, Linna and Ivo, which
  makes three for every one of the cast: field notes (two jobs done well),
  nobody listening (her loyalty stays low) and short lives (a death in the
  guild) for Isaura; goats included (a season of good work), turning back
  (she led a party on and it went badly) and worth training (she has a
  pupil) for Maren; a second plan (a job gone wrong), her own reasons
  (loyalty and time) and not an error (she was hurt) for Linna; somebody
  stepped in (a blow meant for him), paying her back (five jobs done well,
  and nobody close has died) and the joke he kept (a death in the guild)
  for Ivo. Isaura and Linna often leave the guild within the four months,
  so theirs wait on less.

**The dialog rework, stage D7: they ask the clerk** (`docs/design/dialog-direction-2026-12-04.md`, 3.6; each is a default David can change, and every question is a draft)

- A question for the clerk is the one thing on someone's mind (stage D2):
  it opens their chat in the hall, ahead of a memory, and spends their day.
  The clerk is offered its two or three answers and "[Say nothing.]"; they
  say something back, then the question sheet opens (`Questions`,
  `data/questions/`, one a file).
- Each person asks a question once, and nothing more for
  `dialog.question_gap_days` (28). The cast ask only their own, two each,
  in their own voices, in file order: the first after twelve days signed
  on, the second after forty. Anyone who speaks in a voice type (the
  generated people) asks the shared ones, ten of them, in an order of their
  own so the hall does not all ask the same first; a shared one is not
  asked again in the hall within `dialog.question_shared_gap_days` (7). Two
  of the shared ones wait on the last job they came back from, within three
  days, gone well or badly, and name it.
- An answer lands warm, plain or cold (a brush-off), and moves how they like
  the clerk by `dialog.question_warm_liking` (2), `_plain_liking` (0) and
  `_cold_liking` (-2); saying nothing by `_silence_liking` (-1). It costs no
  patience.
- The answer is kept on the one who asked (`asked_clerk`: the question, the
  day, the answer or none, what it was about), saved and never shown. What
  it was about is kept so that what the clerk told two people can be set
  side by side later (PPL-9); nothing does so yet, and the answers are not
  yet passed on as gossip (PPL-8, GOS-7).
- Some answers come back once, in a later chat, in place of their greeting,
  `dialog.question_later_days` (10) or more after: "I brought you an
  apple. The board's not clear yet."
- The clerk's words for an answer may be keyed by the clerk's background,
  with a `default`, as the lessons are (TLK-13 to TLK-15, not built). Only
  the default is said today, and all are written as defaults.
- The question's lines are lines of the bank (kind `question`), so they are
  chosen, spent and counted as every other line is.
- The test players answer them: the curious player each answer in turn, so
  every answer is heard; the random player any answer, or nothing.

**The dialog rework, stage D8: the writing pass** (`docs/design/dialog-direction-2026-12-04.md`, section 5, stage 8; each is a default David can change, and every new line is a draft)

- The pass writes for the gaps the curious player's report showed
  (`docs/dialog/transcripts-D7.md`): who ran dry first, and the lines they
  fell back on once their own were spent. Those were the shared answers:
  what they think of someone they feel neither warm nor cool towards ("Wren's
  all right."), how they are keeping, excuses, what work they want and will
  not do, nothing to tell of themselves, how a job went, and the plain
  "nothing new" lines.
- The generated people, who ran dry first (Bryn Ashdown by day 16), answer
  in their voice types as well as the default: with
  `dialog.voiced_answers`, every line of a hall chat is chosen knowing their
  voice type, and the shared answers above have two or three wordings in
  each of the five (`generic.voiced.*` in `data/lines/generic.json`). A
  wording in their voice comes first while it is fresh; once all of them are
  heard within the week, the default comes next, so each has twice the
  words. The steady voice has its own as well as the default. The cast speak
  no voice type, so they are not heard in them.
- The plain "nothing new" lines have two more wordings in each voice type,
  and what someone has been through with another three more for anyone.
- Hob, Tamsin and Corvin, the cast who ran dry first, have their own words
  where they fell back on shared lines: someone they think neither well nor
  ill of, what they have been through with someone, how they are keeping
  (Hob and Tamsin), work, nothing to tell, a job half done, the plain lines,
  excuses (Hob and Tamsin), Tamsin on Hob as family, and Corvin's dodge
  about his past. Each fits whatever turning point has come to them; where
  one would not, the turning point says it in its own words (Corvin's dodges
  after each of his three, and someone he thinks neither well nor ill of
  once he has soured).
- Garrick Stone speaks of himself by name and has stance lines of his own,
  so he speaks no voice type: he has his own words for the same gaps, in
  place of shared lines in the first person.
- The rest of the cast, who ran dry later, are for a later pass.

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

**The UX rework** (`docs/design/ux-rework-build-brief.md`, section 14; each is a default David can change)

- B1. The calendar and the tally slate hang on the hall's back wall as
  pictures, and are read close by clicking them.
- B2. The candles and the stamp rack stay on the lip of the desk in the base
  view, the only things there besides a waiting dispatch form.
- B3. A paper's foot is printed on every page, so stamp boxes, fees and
  totals are in reach without turning back.
- B4. The question sheet and the dealing's paper lie side by side on the
  right half of the talk view, the sheet at the far right.
- B5. At most the question sheet and two papers are out at once in the talk
  view. A file lies on top of the dealing's paper with its edge showing.
- B6. With several people, whoever spoke last is centred and the others are
  busts to either side. They swap when another speaks.
- B7. Narration is a line of faint italic print across the bubble column,
  not a bubble.
- B8. The dispatch form waits on the lip of the desk while people are called
  over. The talk view shows those at the counter with the form. (Changed
  after play: see the play faults below. The form now opens at the counter
  with a roster to tick.)
- B9. Exams in rooms keep their scene. Their moves go on an exam sheet on
  the clipboard.
- B10. Hover text names a thing and nothing more, 40 characters at most. A
  test reads every tooltip in the code and fails on a longer one.
- B11. Right click on the dial turns it back. Right click with things in
  hand puts the last one back.
- B12. Typing into a blank or the notes is built without text widgets, from
  key events, so the no-widget test can hold.
- B13. Stand-in portraits use the sprite's top 40 rows at a whole-number
  scale until a drawn portrait exists.
- B14. A 16:10 window gives its extra height to the hall in the base view,
  to the bubble column and the desk in the talk view, and to more desk on
  the desk top.

The rework replaces what earlier entries in this section say about the
1280 by 720 picture, scroll bars on papers, and the notepad: the picture is
1920 by 1080, papers turn pages, and the question sheet took the notepad's
place. Those entries are kept as the record of what was decided then.

Changed after David played it:

- A dispatch form or a search order opens at the counter at once, with a
  roster on a clipboard where the question sheet would lie. A tick calls
  someone over and crossing it out sends them back, so a party is put
  together without stepping back to the hall for each one. The form still
  waits on the desk lip when Esc steps back.
- A paper that is dragged moves and stays. Dragging used to put it away,
  which ended an interview by accident.
- A rank stamp leaves its mark in the Rank box of the posting and sign-up
  forms. A stamp pressed on a box that is not ready says why.
- A dispatched party leaves as soon as the seal lands: a view being turned
  to is shown what changed during the turn.
- Talk in the hall is heard by itself (`overheard_by_itself`), one table
  after another, while the hall is quiet. The mark over a table plays it
  again. Listening is still free and still recorded.
- An exam belongs to its room: walked out on, it is put down there, and
  walking back in takes it up. A staff scene waiting in that room plays
  first.
- The left and right arrows step out of a room, the hallway and the board.
- Esc in a party's debrief does not say goodbye and does not put it aside:
  goodbye there gives up what was not asked or bought, and the simulation
  has no way back into a debrief put aside. The clerk is told to say
  goodbye on the sheet or to seal the sheet.
- Esc while writing only ends the writing. Esc in a choice made in steps
  (starting a rumour) goes back to the topics.
- With a paper open at the desk or in a room, the arrow and number keys do
  not walk away from it.
- The last words of a talk stay longer the longer the line is, up to six
  seconds.
- The question sheet keeps the page it was turned to while the same talk
  goes on, and turns to the next step of a choice made in steps.
- Taking a stamp from the rack is not a click away from a paper, so it no
  longer puts an order away. A seal box that stands for its whole paper
  and is not ready leaves the paper's lines to be clicked.
- Right click with things in hand puts the last one back anywhere, and a
  second thing can be picked up in a store while a hand is free.
- A form left out is put away when the day ends.

Decided by David after the audit, and built:

- The snuffer still ends the day at once. Its hover text says so
  ("Snuffer: ends the day"), and a click that puts a paper away does not
  also end the day.
- A client or applicant about to walk out gives a sign first: one line of
  narration, "(They glance at the door.)", with no mood word and no meter.
  It shows on reaching the last of the three mood bands the conversation
  view gives. An exact sign would need the patience left from `sim/`,
  which was not changed.
- What a party brought back is on a loose sheet of its own, the bill of
  materials, beside the debrief sheet: a ruled table with a tick, the kind
  and what they say of each thing, the price asked, Buy and the haggle.
  The debrief sheet holds the job, the party, the pay and what was noted,
  and turns to the page where a new note lands.
- The bill of sale is three loose sheets: the bill, their wares, and the
  guild's things to sell. A row and its description are never split, and a
  signed bill shows what changed hands.
- The search order is a full form with its two seal boxes one under the
  other, and turns to those called over. The send chit is a full form of
  three pages, each heading with its list.
- At a bedside the infirmary paper opens on the person's card, at the box
  for the tag that was clicked, with no greeting.
- A file ends on its notes page; a spare ruled page appears only when the
  notes run past the first. A file keeps one rank mark.
- The tracking book: separate places for the Missing mark and the Deceased
  box, and a Deceased entry kept for the day, struck through. The screen
  keeps that entry, so it is not there after a save and load the same day.
- A dispatch form or search order waits through a talk started while it is
  out, and comes back when the talk ends. A second Dispatch is refused
  while one form is out.
- Every kept paper in the morning tray can be read again, newest first,
  with "Earlier paper" and "Later paper" at the foot. The examiner's seat
  list is kept while her visit applies.
- A book opened from under the desk returns there when closed.
- The roster greys those who cannot go, with the reason.
- The clerk's message never takes a click.
- Number keys 1 to 8 work in the hallway, and a shut or unopened door says
  why.
- In the hall a click goes to the figure drawn under the pointer, so
  someone seated behind a person at the counter can be clicked. The
  counter's standing spots could not be moved clear of the seats.
- An exam's slate ends before the exam sheet, the candidate is drawn once,
  and bystanders stand to the left. Door signs wrap and lift clear of each
  other. The Magic Room has its own places around the circle. Narration in
  a talk is on a dark band. Paper edges are no longer nibbled at the
  bottom and right, where the shadow showed through as specks.

From David's second round of play:

- Someone who refuses to be sent to a room says so in a bubble over their
  own head, and the bubble goes once there has been time to read it.
- Lines said in the hall (supper, talk at a table) stay for a time that
  grows with their length, 1.8 to 6 seconds, before the next.
- Talk at a table is not played over an empty seat. If either of the two
  has left the table since, it is not played by itself; its mark opens it
  in the talk view, with both of them at the counter.
- In an interview the fee cannot be opened until a rank is on the form.
  The simulation fixes the rank once a fee is agreed and the seal needs a
  rank, so a fee settled first left a quest that could never be posted.
  A quest already in that state in a saved game can only be turned away.
- Debrief opens the debrief at once. The blank sheet and its seal are gone
  from the way in; the time slot is spent on the click.
- When someone names a quest or a person in what they have just said, the
  question sheet's first line, in the clerk's hand, asks about it ("Tell
  me about ..."). The topic keeps its own line under its heading too.

Decided while building it, where the brief was silent:

- A block taller than a page (a long list in one column) is unrolled, and
  its rows flow onto the following pages one by one.
- A printed list of choices longer than twelve is split into parts that
  share one ring, so it can run over a page. On the dispatch form a long
  kit list is printed under its row, and the row says "Kit: see over".
- The yard's log has no scroll: a click on its board shows the next
  boardful. An exam's round log keeps its newest lines in view.
- Each topic on the question sheet is printed with its label. The dial sets
  the approach it is asked with; the wording of a topic does not change
  with the dial, because the simulation's view gives one label a topic.
- The table's mark plays overheard talk in small bubbles over the table.
  Clicking one of those bubbles, or the mark again while they show, opens
  the exchange in the talk view. There a bubble is clicked to recall.
- Names show over people in the hall only under the pointer, and over
  whoever's option tags are open. Whoever waits at the counter keeps the
  slip with their name and what they came for.
- Esc puts down the paper on top first (a notice, a book, a slip being
  read, the cash box), then ends the talk, then steps back toward the hall.
- When a caller walks out during an interview or a sign-up, their form is
  put away with them.
- Clicking someone in a room says what is seen of them in a note in the
  room, and a door's sign in the hallway carries a second line for what the
  door shows (a lamp lit, a bed taken), since hover text may no longer.
- Entering a room where a staff member's scene waits starts it at once, but
  not when turning back from a talk there, so a scene put aside stays put
  aside until the room is next walked into.
- The search order is a half sheet, as the other orders are.
- `tests/test_fit.gd` is kept: it tests how well a party fits a quest, not
  the screen. `tests/test_ui_fit.gd` and `tests/test_paper_scroll.gd` are
  replaced by `tests/test_paper_fit.gd` and `tests/test_paper.gd`, and
  `tests/test_notepad.gd` by `tests/test_talk_view.gd`.
- The screen turns to a talk with a move of its own, "face": a push in
  toward the counter, where the board's push in swells about the board.
  "turn_away" is the same reversed.
- Not yet built from the brief: tabs on the edge of a room's clipboard (an
  order a room talk needs lies beside the sheet, as at the desk); and
  people in the hall are drawn from their sprites, not from the portraits.

### The town: downtime

Pull request 4 of `docs/design/town-build-brief.md` (section 9) left these
open, decided as follows:

- **Tastes lean by `town.taste_lean`** (20): an activity they like adds it,
  one they avoid takes it off, and every weight is still at least 1.
- **A third of training counts only toward the room they train in**, and
  only with training on: training toward the yard, studying toward the Magic
  Room. A third of rest counts only for someone with something that heals,
  so it is not banked against a later hurt. A third third heals a day of
  everything that heals, as the morning does.
- **A day out has its outcomes as well as its effects**, rolled in the
  evening step before anyone's evening is drawn.
- **Staying in is resting at the guild hall**, so `evening_at` is the guild
  hall's place for everyone who stays in, and "" only for someone not here.
- **Whom an activity is done with** is the record's `with`: kin in town,
  a sweetheart, or someone who works where it is done. Others there doing
  the same are company too.
- **People at a place** are the adventurers there at the same time and the
  townspeople who work there; nothing yet moves townspeople about
  (pull request 5).
- **Only a brawl has witnesses**: the type with a part for those who saw.
  The other outcomes are between the people in them.
- **Dice are played against someone who works there**, and a loss beyond
  the purse is a debt to them. With nobody working there, there is no game.
- **Only an adventurer who is hit takes a hurt**: a townsperson's hurts
  would never heal, as nothing heals them yet.
- **Facts are `result`** (won or lost, where the brief wrote `won`) **and
  `went`** (made_up or fell_out), as the existing types name theirs. A new
  taste is at even odds liked or avoided, and never one they already have.
- **A visit home goes well** with a chance in 100 of the visitor's liking
  for them; both sides' morale moves by `town.family_morale` (2).
- **An outcome is strong enough to tell.** Most name someone else, and a
  memory of someone else is scaled by how close they are (`closeness` in
  `data/memory/appraisal.json`), so a stranger halves it: the part it
  happened to starts at 90, which a stranger brings to 45.
- **A townsperson's Charisma counts 0** when someone warms to them as a
  stranger, as section 10.3 has it, since outcomes are the first events a
  townsperson is in that can ask.
- **"Out in town"** is what the roster says, as code may not name a place.
- **Going out by day is a second roll with daily places off too.** The
  brief put it in the daily-places branch only, for anyone not in bed, at
  an exam or training; with `rooms.daily_places` off, as in the tests'
  fixture, that is everyone else in the hall, so they roll the same way.
  The golden master, which has daily places off, can then guard it.
- **Nobody is told a rumour of what they saw.** Gossip already passed over
  anyone in the event; a witness is passed over too, so a chain of tellers
  never leads back through someone who heard it after seeing it. It is the
  one thing here that changes a campaign with downtime off: the year at
  scale, from day 193.
- **`town.effects_cap` is 30**, not the brief's 20. With the town's later
  pull requests on, the golden campaign's one adventurer who likes a drink
  spends exactly 20 copper in a month (`test_downtime`), so it was 25; with
  K10's healing recipes (dispatch puzzle brief 15.3) the campaign runs
  differently and Ivo Kesh spends 26 in his second month. Nothing in play
  reads the cap; only that test does.
- **Nobody goes out by day in the tutorial week** (`Onboarding.keeps_in`),
  whose lessons send the clerk to people in the hall by name. Found at the
  final full run: since pull request 4, someone following the marks could
  not finish the first day's lessons.

### The town: gossip in town

Pull request 5 of `docs/design/town-build-brief.md` (section 10) left these
open, decided as follows:

- **A tie has `called`** for how the one it is to speaks of the
  townsperson ("my uncle"). A tie's `words` run the other way, who that one
  is to the townsperson ("his nephew"), so they cannot make "My uncle
  says". Ten ties to the cast have one, in draft; where the name reads
  better, as for a rival, there is none. A rumour line asks for it with
  `source_tied`, and ten new lines do, one each for ten kinds of news.
- **Those who stay in meet at the guild hall** of an evening, in its groups
  of six, as everyone at a place meets. No townsperson spends an evening
  there.
- **A townsperson's evening out** is to a place offering something chosen
  of an evening, but not the wild and not the guild hall, drawn evenly. The
  chance is `town.townsfolk_out_percent` (30), moved by sociability by
  `town.evening_sociable` as an adventurer's is.
- **By day only townspeople meet**, at work. An adventurer out for the day
  meets the town of an evening, and through something heard in town.
- **Something heard in town** is strength 90 for the one who listened, as
  every outcome's first part is, so a stranger's news is still strong enough
  to tell.
- **Close to home** counts a tie of kin, spouse, sweetheart, friend or rival
  (`Gossip.CLOSE_TIES`) as it counts the same kinds of pair; and a
  townsperson knows (`Gossip._knows`) anyone tied to them, either way, and
  their kin.
- **The posts draw on a generator of their own**, `"%d|posts:%d"` (the seed,
  the day), so the staff's talk never moves the evening's draws.
- **Mostly big news crosses between strangers.** A memory of someone else is
  scaled by closeness, which halves it for a stranger, and one under
  `memory.faded_below` (15) is never told. So the town passes on a death,
  someone badly hurt or a bad failure, and lets a small hurt go.
- **The day's telling is saved** while the town talks (`TownTalk.saved`,
  under its own name, and only with `town.gossip`). Section 6.5 left it
  unsaved, as nothing read it after the hall; the evening now does, and a
  game saved during the day would otherwise give everyone their two tells
  again (`test_town_gossip.gd`).
- **A made-up story drifts as any rumour does**, in its soft facts, as
  `gossip-lies-standing.md` section 2.3 says. `test_beliefs.gd` asked that
  none did, which held only while none happened to be retold.
- **Small news is passed on while it is fresh** (`gossip.small_news`).
  Measured at scale, most of what the town passed on was small bad news
  (someone hurt, a job gone badly, a brawl), second-hand and weakly held.
  News of juice under `juice_below` (4) is passed on only while it sits with
  the teller at `told_at` (25) or more, and small news they took badly at
  `bad_told_at` (35). Big news (a death, someone marked dead, a broken
  promise) still travels while it is remembered at all. Over the year at
  scale this halves the rumours passed on, to about 80 a day
  (`Gossip.told_below`). The tutorial's wrong story is staged only on
  someone who would still tell it, and its lesson opens only while there
  is such a person to point at (`Lessons._rumour_wrong`), so it never
  opens with nobody marked. In the followed week of seed 1234 nobody still
  tells it by day 6, and the optional lesson does not come.
- **A stranger's news counts half in a view**
  (`reputation.heard_by_closeness`). Closeness scales a heard memory, by
  half for news of a stranger, but a view counts a memory by its strength
  now over its strength when formed, so the halving did not reach it. The
  share closeness left is kept on the memory (`counts_percent`), and the
  view of the clerk (`Reputation`) and the town's view of the guild
  (`Repute`) count the memory at that share. What learning of it moves in
  trust and loyalty is unchanged. Without these two, news of deaths
  reached nearly the whole guild and the random clerk at scale was
  dismissed at day 112; with them the clerk keeps the post all year, and
  the reputation part of every month's review is fair.
- **The town is quiet at a week's end** (`town.week_end_talk_percent`,
  0). The night a week ends is the heaviest already: the weekly drift
  looks again at every pair of adventurers' feelings and kind. That night
  each group in town, by day and of an evening, falls into talk only this
  many in 100 times, drawn on a generator of its own
  (`"%d|week_end:%d:%s"`, the day and "day" or "evening"): at 0, nobody in
  town talks. The hall's own talk in the morning, the posts and something
  heard in town are as on any day, and news held back is passed on the
  next day: over the year at scale about as many rumours are passed on. Played
  side by side at scale, at 100, 25 and 0, a week's end took 202, 173 and
  154 ms on average, and 294, 264 and 223 ms at worst, so 25 was not
  enough to bring the worst night under its limit.
- **Speed.** Every meeting asks what each could tell the other, so the
  asking was made cheaper, with every trace unchanged. Each person's news
  is kept from day to day (`Gossip.news_of`, `Person.unfaded`), with the
  day each piece grows too weak to tell found once (`Memory.fades_on`).
  What a listener believes is one look-up a piece of news
  (`Beliefs.known_by`), and most meetings are of people who know all the
  other has to say, so the teller's part of the score, and the bond it
  needs, is worked out only once something is left to weigh
  (`Gossip._ranked`). The chain of tellers is walked only as far as
  `gossip.trace_links`. The town leaves everyone with more memories, and
  each morning their morale settles by all of them, so the memories still
  pulling are kept the same way (`Memory.memory_pull`, `Person.pulling`).
  Figures are in `architecture.md`, section 6.

### The town: advice

Pull request 6 of `docs/design/town-build-brief.md` (section 11) left these
open, decided as follows:

- **The words for each choice** are in the topic's record in
  `data/talk/topics.json`: "More resting", "Less drinking" (`choices`). The
  clerk says one of `ask` to advise something and one of `ask_against` to
  warn against it, by approach, with the activity's name. `Advice.validate`
  checks them with the rest of the data.
- **Advice needs `town.downtime`.** Without an evening there is nothing to
  choose, so the chat offers none.
- **Advice holds for `advice.days` evenings,** the evening of the day it is
  given and the six after (`until` is the last day it holds), and is let go
  at the end of its last evening. How far it moves them is worked out each
  time they choose, from their trust and tastes as they are then. Their
  answer in the chat says whether, as things stand, it moves them at all.
- **Judged once.** The first time they do it within its days, the advice
  is judged by what came of that day or evening, even when nothing did.
  After that it still leans their choice until its days are done, but is
  not judged again.
- **What went well or badly** (`Advice.WENT`): a good catch, a win at dice,
  a making-up, help given and a taste taken up went well; a brawl, started
  or hit in, a loss at dice and a falling-out went badly. Something heard in
  town, and coming to avoid something, are neither. When one evening brings
  both, it went badly.
- **Warned off something, done anyway, and it went well:** `took_advice` is
  written, so they can say so ("So much for keeping off the gambling"), but
  no trust moves, as the brief names none. Each `took_advice` carries
  `proved`, right or wrong, whether the advice was borne out, and its
  `reputation` entry goes by it: right counts 3 for the one advised and 1
  for anyone who hears of it, wrong -3 and -1.
- **Pressing** costs `advice.pressed_liking` on top of what the pressing
  approach costs anyway.
- **The clerk learns how it went only when told.** `took_advice` is written
  with the clerk not knowing, as every outcome in town is, and is strong
  enough to open a chat with (60, or 70 when it went badly).
- **Nothing on the screen shows advice standing.** The clerk can give it
  again, and new advice replaces old.
- **Save format version 13** gives everyone empty advice. Its version 12
  fixture (`tests/fixtures/save_v12.save`) was written by the game before
  this change, as the older ones were.

### The town: the desk

Pull request 7 of `docs/design/town-build-brief.md` (section 12) left these
open, decided as follows:

- **The ways a death is seen** are the four places `deaths_seen` is added
  to: a party's debrief, marking a party dead, the debrief of someone sent
  after a party who died on the way (a search that finds the lost confirms
  them, and they are seen when marked dead, which can then be done at
  once), and a death in town. `KinVisits.death_seen` adds the entry and
  finds the visitor then; they come the next morning, the first of the
  desk's visits.
- **Who comes:** a living townsperson in town (not the country) tied to
  the dead as kin or a spouse; failing that, as a friend; the first by id.
  One visit a death. Someone who has died by the morning does not come.
- **What they say of the dead** is their tie's words as their own ("his
  mother" is "my mother"); a tie with no words says "my kin", "my spouse"
  or "my friend".
- **What the clerk tells** is the newest `died` or `marked_dead` the dead
  played that part in, as the clerk has it (`Gossip.clerk_changes`).
  Plainly, the clerk's words say how they died and, where the clerk's
  version names someone, who would not turn back. The player sees those
  words on the choice before saying them.
- **The visit's own event** has the visitor and the clerk only; the dead
  are a fact (`dead`), as the brief says. Its `repute` entry is the brief's
  table now, as `marked_dead`'s was in pull request 3, so the answer moves
  the visitor's view at once; `clerk_caught`'s comes with pull request 8.
  The clerk's file says "Someone came to the desk about a death in the
  guild, and you softened it", worded by the answer.
- **The lie.** Softening a death the clerk's version blames someone for
  gives the visitor a belief from the clerk with `how` "lie", no blame, and
  the truth beside it. Nobody is told what they already believe, except
  this: someone who was there (a first-hand memory) still tells someone
  holding such a lie (`Beliefs.known_by` marks it false). Hearing it with
  the blame as it truly is catches the clerk out (`Gossip.lie_undone`,
  which writes `clerk_caught` as `check_caught` does), and so does
  softening it for someone who already knew. Softening a death nobody was
  blamed for is only kindness, `how` "told", and cannot be found out.
- **Unanswered** at the day's end they go home with nothing learned, and
  the morning log says so.
- **The overdue complaint** is named only with visits on: kin or a spouse
  of a member, alive and in town, the first by member and then by id; else
  the quest's client if they live in town; else the line is as it was and
  no event is written.
- **The visit is on the screen** as a townsperson at the counter, "Come
  about Hal", and its tag hears them out. With visits off the view has no
  `kin` list at all, so every view is as it was.
- **Save format version 14** has nobody waiting. Its version 13 fixture
  (`tests/fixtures/save_v13.save`) was written by the game before this
  change, as the older ones were.
- **The random player** answers someone at the desk 85 times in 100, with
  one of the answers on offer at random, and otherwise leaves them waiting
  all day. It draws for them only when the view has a `kin` list, so with
  visits off (as in the old saves' settings) it draws as it always did.

### The town: the guild's standing

Pull request 8 of `docs/design/town-build-brief.md` (section 13) left these
open, decided as follows:

- **The switch.** With `repute.enabled` off, only the types that counted
  before it count toward a view (`Repute.ALWAYS`: `quest_returned`,
  `marked_dead` and `kin_visit`), the refill puts every job back, the
  slips are as many, no rent is owed and no figure is kept, so every trace
  is as it was.
- **Retiring** writes `retired` (`Romance.retire`), not `left_guild`, which
  never has the reason "retired". The brief's row is on `retired`.
- **A repute with no part.** `retired` and `clerk_warned` have nobody in
  the town in them, so their entries name no part and everyone who hears
  of them counts at `others` (+1 and -2).
- **The rent.** `rent_owed` is written at a week's end, after the week's
  rent is taken, while the clerk is in arrears, once a week. The landlady
  is owed (`owed`) and the clerk owes (`owes`); she is the living
  townsperson with the role `landlord`, the first by id: Prue Hatchard. It
  is tellable, so the town hears of it.
- **The town's figure** is worked out when asked for (`Repute.town`), from
  each townsperson's view that day, rounded to a whole number. Nobody in
  town gives 0.
- **The refill's line** runs straight from 100 in 100 at -10 to 25 at -50,
  as the brief says, so a view of -30 gives 62.5, not the design's 50. The
  client's view is read on the month's first morning. A job whose client
  has died is judged by their view as any other.
- **Slips.** The day's count is drawn as before, then one fewer if it is
  two or more and the figure kept at the last month's end is below -25
  (`Repute.last_figure`); none fewer in the first month. So the slips
  follow the town's regard as the month's summary last worded it: its
  "low" band starts where the slips fall. Working the figure out afresh
  each morning, as first built, cost 11 ms a night at scale.
- **Tradespeople** settle at each month's end, after the review and before
  the month's summary, toward 35 plus the figure, kept within 0 to 100.
- **The month's summary** says one of five lines from
  `data/reports/repute.json`, by bands from the tuning (`repute.high_from`
  25, `good_from` 10, `fair_from` -10, `poor_from` -25; new keys, not in the
  brief's list). The figure at each month's end is kept
  (`Simulation.town_figures`, kind `then`), so a month's summary read later
  says what it said then. Save format version 15 keeps none from before;
  its version 14 fixture (`tests/fixtures/save_v14.save`) was written by
  the game before this change.
- **Hidden.** `guild_view` was already in `Visibility.HIDDEN`. The figures
  kept live on `Simulation`, which `Visibility` does not cover; only their
  band's words reach the screen.
- **The review** does not gain a fifth part, the design's default (its
  section 8.4).

### Onboarding: Wenna's last week

`docs/design/onboarding-build-brief.md` takes fourteen decisions of its own
(its section 15, B1 to B14). They are built as written, and listed here as
O1 to O14 so they are not mistaken for the UX rework's B1 to B14 above.

- O1. Wenna's caseload is the starting six. Her two parties take two each;
  the written cast arrive as they do now.
- O2. Lessons pick people by rule, never by id: the first talk is with the
  longest-serving of the six at home, the first-timer is day 1's applicant.
- O3. No same-day jobs. Every curated job is a town job home the next
  morning (one takes two days).
- O4. Buying a party's loot is part of its debrief's candle. Only a
  tradesperson's bill is a candle of its own.
- O5. The second party is expected on day 3, overdue on day 4 and home on
  day 5.
- O6. Two new request kinds, `train` and `unwell`, so that a request in the
  hall ends in a stamp.
- O7. The threat's first sign is a line in the second party's debrief until
  threats are built.
- O8. Day 1 ends with candles left, at her word.
- O9. In the mode "I know the work" she stays at the desk all week, says
  nothing unless asked, and still leaves on day 7.
- O10. A fallback applicant is the next written adventurer due after day 7,
  brought forward.
- O11. One lesson is offered at a time; done-early lines at most one a
  candle.
- O12. The tutorial is on by default for new campaigns, with a setting to
  start without it.
- O13. Room keepers give their rooms' lessons in their own voices.
- O14. Her lines show mid-conversation as narration only where the lesson
  asks for it; otherwise they wait for the talk to end.

Decided during the build, where the brief was silent or the code would not
have it as written. David can change any of them.

- O15. The week's state is saved beside the simulation's, not as one of its
  own fields: `Simulation.onboarding` is typed loosely and written by
  `save_extra`, so a campaign without the tutorial saves exactly the keys it
  always did and the golden master's hashes do not move. Every call from
  `Simulation` goes through a static helper on `Onboarding` that does nothing
  when there is no tutorial.
- O16. Looking at something on screen (the desk top, the tracking book, the
  cash box, your room, the hallway, the slate, recall) is told to the game
  with `noticed()`. It is a screen call, not an action: it uses no candle and
  no roll and is not in the action log. So a tutorial week is restored from
  its save, not replayed from the action log alone. The week's own record of
  what was looked at is in the save.
- O17. `outgoing_clerk` is a post only the tutorial knows
  (`Onboarding.GUIDE_POST`); it is not in `StaffPosts.POSTS`, so nothing else
  in the game can ask for its holder.
- O18. Her first question is a scene on her staff sheet, as every member of
  staff's scenes are. There is no `data/dialog/onboarding.json`.
- O19. Her leaving has event types of its own, `guide_leaving` and
  `guide_left`, and a third, `party_overdue`, for the party that is late.
  `tests/test_event_types.gd` counts 57 types where it counted 54.
- O20. Who sees her off is whoever in town has loyalty of 50 or more
  (tuning `onboarding.see_off_loyalty`).
- O21. On a curated job a party whose fit is 50 or better never comes home
  worse than a clean success, and no curated job comes home worse than a
  retreat. A party on one does not press on after a retreat, and nobody is
  hurt worse than lightly. The roll is still made, so the rolls after it are
  the ones they would have been.
- O22. The runner sent after the late party comes home with it, on day 5.
- O23. The member of the late party who comes home hurt never refuses the
  Infirmary in that week, so the lesson there can always be done.
- O24. If her last week's quota is missed she covers it: the week's summary
  counts it as met and says she did (`covered_week`), so a first week spent
  learning cannot count against the clerk.
- O25. The lines people say for the two new requests are in the dialog
  graph with the other requests'.
- O26. The lesson about your room moved from day 1 to day 2, so day 1 can
  end early without losing it.
- O27. The week's test checks what the guard promises (stamped work on
  offer at every candle of days 2 to 7, every candle spent by a clerk who
  does as she says, day 1 ending with candles left) and not the exact count
  of stamps the brief's table gives for each day, which the schedule and the
  fallbacks meet in more than one way.
- O28. The tradesperson's morning visit moved from `Simulation` to
  `DeskVisits`, to keep `simulation.gd` under its line limit with the
  week's hooks in it.
- O29. The flag for a random campaign with the tutorial is on
  `tools/play_month.gd`, the script that plays one, since
  `tools/random_player.gd` takes no flags.
- O30. There is no settings paper yet, so `game/tutorial` is set in
  `user://settings.cfg` or on the command line. Tests and tools, which never
  read the player's settings, play without her unless they ask.
- O31. Her marks are drawn by code as stand-ins, as she is (the Elder
  figure): a chalk tick and a red wax tag. She turns to face what she points
  at. With no arrows on screen to tick, the way to another view is marked
  where the clerk would go: the desk lip, the foot of the desk top, the
  hall's right edge.
- O32. Lines are written by background (`say.default`), and only `default`
  is read: the clerk has no background yet.
- O33. `docs/design/onboarding-tutorial-week.md`, the design this brief
  settles, was not to hand when this was built and is not in `docs/design/`.
- O34. The first build kept to the brief's rules for her voice and hand: no
  pop-ups, no arrows, a small static tick, lines that fade, a lesson nudged
  once and then dropped, and a first talk the player had to find. Played,
  it did not teach: a new player was lost in the first ten seconds and
  nothing noticed. For "Show me all of it" those rules are overridden on
  purpose, as O35 to O42 set out. The week's skeleton (start state,
  schedule, guard, rails, modes, save) is as the brief has it.
- O35. It starts itself. A letter of appointment lies open on the desk (a
  notice of type `appointment`, text in `data/onboarding/start.json`), and
  putting it down opens the talk with her. Each morning's scene opens the
  same way after the morning's notices. Her scene never opens over someone
  at the counter, and never takes the marks off them.
- O36. Her note is always on screen (`ui/onboarding/task_slip.gd`): the
  task, how to do it with the click or the key named, the step, the count
  of today's lessons, **Show me** and the skip (O47). In a talk it lies
  along the foot of the counter so it covers no speech. This is the pop-up
  the brief ruled out; it locks nothing.
- O37. Her line stays up until the next one. Asides still fade.
- O38. A lesson of more than one click is `steps`, each with its own task,
  how, marks and finish. `points_at` is a list in order of choice and only
  the first key that can be found is marked, so there is one thing to
  click at a time. Keys such as `posting_form` and `press:seal` work out
  the next blank from what is on screen (`ui/onboarding/guide_targets.gd`).
- O39. Marks are a chalk ring that breathes, and an arrow at the screen's
  edge with the key on a keycap when the thing is in another view. The
  brief's "no arrows" is overridden. Nothing dims and nothing is modal. A
  ring on someone a returned party's card half covers goes round the part
  that shows.
- O40. The stuck clock is real time, kept by the screen: 20 seconds on a
  step and she says its how aloud, then every 30. Candles no longer drop a
  lesson in the full mode. In "Only what matters" they still do.
- O41. Pinching out the candles with an essential lesson of the day undone
  is stopped once, with a line of hers, and allowed the second time. With
  the candles burnt down, a step that needs a stamp says the pad is dry
  and marks the snuffer instead.
- O42. The proof is a player, not a script: `tools/mark_follower.gd` reads
  nothing but the marks and the note, clicks what is ringed and presses
  the key on an arrow. `tests/test_ui_onboarding_follow.gd` has it play
  day 1, and then the whole week to her leaving, and every essential
  lesson must end done. Where the marks do not get an optional lesson done
  it lets the lesson go and the test lists it: today that is five, all on
  days 3 and 4 (listening at a table, ordering an exam, an appraisal,
  putting kit away, asking what the talk is). Their notes say how in
  words; their marks lead only to the first thing. They are the known
  holes, named in the test as `KNOWN_HOLES`.
- O43. New lessons `d3_home`, `d4_home`, `d6_home` and `d7_home`: debrief
  whoever is home before anything else. The follower found the gap: with
  day 2's parties unheard on day 3, nobody was free for the job of three.
- O44. The scripted clerk (`tools/tutorial_clerk.gd`) takes her scheduled
  jobs before the guard's filler, so a job that arrives on day 5 still
  goes out within the week now that some lessons end at the posting.
- O45. A talk can always be left. A player was locked in the close-up in
  the Training Yard: a talk begun while the screen already faced someone
  recorded the close-up itself as the place to turn back to, and the view
  manager refuses to go where it already is, so neither the turn back nor
  Esc did anything. Now a talk begun from the close-up goes back to what
  the close-up was of; the turn back, asked for mid-move, is made when the
  move is done (`ViewManager.go(..., wait)`); a move that never finishes
  is finished for it after a second; `back()` falls to the desk when a
  view names itself; and a close-up with nobody in it, no form out and
  nothing overheard is left by itself after a second (`Main._process`).
  `tests/test_ui_talk_leaves.gd` runs with the moves on, which no test
  did before.
- O46. The note is never empty-handed. With no lesson on offer,
  `Lessons.standing` reads the first of `start.json`'s `standing` records
  whose `when` holds: a party to hear, a client, an applicant, or the end
  of the day. It is worked out fresh for the view and kept nowhere, so
  saves and the game with the tutorial off are untouched. The marks lead
  there from any view, as for a lesson. The planned `waits_for` line on a
  lesson was not needed: the end-of-day record adds its `later` line by
  itself when a lesson of today's is waiting on the candles.
- O47. "Let it go" on the note was read as "Let's go", and one click of
  it dropped the lesson undone. The note's button is now **Show me**,
  which says the step again and flashes the mark and changes nothing.
  Skipping is a small link that asks "Skip it?" and needs **Yes, skip**.
  An essential lesson can still be skipped, with a plainer warning in the
  question: forbidding it would leave no way past a lesson whose moment
  has gone, which is the lock this change is there to end.
- O48. The note says what the mark says. Its **Now:** line is written
  from the mark on screen (the key on an arrow, a tag in a list, a ring),
  so a step whose words lag the ring no longer misleads. A new mark lands
  big and settles, and a finished step is ticked off on the note for four
  seconds ("Done:" or "Skipped:").
- O49. The note steps aside. Grown by the new lines it lay over the quest
  board, ring and all. It now moves to another corner whenever it would
  cover a mark (`TaskSlip.avoid`).
- O50. A new target key, `anyone`: someone in the hall, for choice one
  not waiting on an answer. The follow test now also checks, at every
  turn of the week, that the note says what to do and something is
  marked. Eight optional lessons still cannot be finished from the marks
  alone and are listed in the test's `KNOWN_HOLES`: `d3_offer_t7`,
  `d3_quarrel`, `d4_train`, `d4_mark`, `d4_appraise`, `d4_armoury`,
  `d4_talk`, `d6_correct`. That is three more than before, because the
  note now leads the follower to more of the desk's work between lessons
  and it meets lessons it used to miss. No essential lesson is among them.
- O51. A stamp lands on the paper on top. With an adventurer's file still
  open under a quest form, a rank stamp pressed on the form went through
  to the file beneath. `StampHand.box_at` now only takes a box on the
  topmost paper under the stamp.
- O52. The notes lesson leads under the desk. Signing an adventurer on
  ends the talk, so the lesson no longer rings the person: it points at
  their folder on the shelf (a new key, `file:<role>`), with the Down
  arrows that lead there.
- O53. The asking lesson rings the no. It marked the first line on the
  sheet, which is the yes, and a yes sends the asker out on the quest
  they asked for, so the later lesson found them gone. It now rings the
  refusal, and the offer lesson waits until they were turned down.
- O54. The quarrel lesson shows its way. The patch line sits on a later
  page of the sheet, so the ring fell back to the person. A line on a
  page not shown is now reached through the page corner, a person waiting
  on an answer is marked by Answer (a new key, `chat:<role>`), and a
  patch tried and failed ends the lesson too (`tried_patch`), since it
  cannot be asked twice in a day. Five lessons stay in `KNOWN_HOLES`:
  `d3_offer_t7` (stalls when another adventurer has taken that slip to
  the counter), `d4_mark`, `d4_appraise`, `d4_armoury`, `d6_correct`.
- O55. The exam lesson goes through the file. The exam is ordered from
  the Orders page of an adventurer's file, not the send chit, so the
  lesson marks the person, then File, then the seal box. A mark on a
  paper's page not shown (`press:` with a named box, `node:`) now rings
  the corner that turns toward it.
- O56. The appraisal and put-away lessons carry a real thing. The kit on
  the counter they pointed at was a guessed place on the screen with
  nothing there. New keys mark a thing lying on the desk top
  (`loose_thing`), then, with it in hand, the circle in the Magic Room
  (`appraise_circle`) or an empty place in the right store
  (`store_place`: loot to the Cellar, the rest to the Armoury), with the
  way to each. Putting away now needs a move into a store: laying a thing
  in the circle no longer finishes it unseen.
- O57. The rumour lesson always has a rumour to correct. On most seeds
  nobody had the second party's story wrong, so there was nothing to set
  right and the lesson could only be skipped, by the scripted clerk too.
  From day 6 the week gives one person who heard it a version with one
  soft fact changed (`wrong_story` in start.json), the lesson waits for
  a wrong version (`rumour_wrong`), and the guide marks that person
  (`holder:party_b`) instead of anyone. Only `d3_offer_t7` is left in
  `KNOWN_HOLES`.
- O58. The ring goes round the part of a person that can be clicked. A
  trader at the counter stood in front of the person marked, and the
  click landed on the trader. The ring now keeps clear of anyone drawn
  in front of the person, as it already did of the parties' cards.
- O59. The exam lesson runs the exam. Ordering The Mark was the whole
  lesson, and the exam was never played. `d4_mark` is now two steps:
  order it from the file, then run it from the exam's sheet (Begin, Next
  round, Finish and sign) until it is signed. It is done on `exam_run`:
  the clerk's own move finished the exam (a run played out at night does
  not count). The guide's marks reach the exam's sheet as they do the
  question sheet.
- O60. Her order book opens in the talk. Talking with Sister Thole (or
  someone in a bed), Her order book opened behind the talk, and only
  showed after Esc. It is now laid on the talk's desk, and goes back to
  her table, closed, when the talk ends. The guide marks her in the talk.
- O61. The rumour lesson asks the right person, once. "What's the talk?"
  was rung with whoever was at the counter, over and over. A new key
  (`holder_ask:<party role>`) rings it only while the person with the
  wrong story is at the counter, and with anyone else rings That's all,
  thanks. The wrong story is given, where there is a choice, to someone
  who would tell it first.
- O62. The note says to spend spare candles. With jobs posted and people
  free, the note said to end the day with candles left. Two `standing`
  records now come after a party home and before a client: send a party
  out on a job people are free for (`staffable`, marked by `@slip@`), or
  someone to train once training has been taught (`trainable`, marked by
  `@idle@`).
- O63. A lesson for the crate and the stores (`d5_crate`). Taking the
  crate, writing on a plate and moving a thing between places are known
  only to the screen; they are now reported as seen (`crate`, `label`,
  `rearranged`). The lesson waits for two things loose (`things_loose`),
  then marks the crate, the store's places and a plate (`crate`,
  `store_plate`).
- O64. A dispatch form can be put away, and swapped. The form had no way
  to close but Esc, and another slip could not be dispatched while it was
  out. It has a Put it away button; the waiting form on the desk lip
  offers Back to the form and Put it away; dispatching another slip puts
  the first form away. A slip in the tray can be pinned to the board from
  its tags, without carrying it. Wenna's lines and the keepers' are
  rewritten as a plain teacher (docs/content/lesson.md, How Wenna speaks).
- O65. What the screen-only follower found once the note spent candles.
  Sending parties out between lessons must not empty the hall the later
  lessons teach with: a job is offered only while start.json's
  `keep_home` people stay free, never the slip held for the asker's
  lesson, never one someone has taken to the counter, and never to
  someone who turned it down today; training is offered to anyone in the
  hall who has not refused a room today. The "debrief the party" note
  holds until a begun debrief is put away (`debrief_open`), and a written
  report is marked by its File it button. A paper left open at the desk
  is put down with Esc before the arrows turn the view, and a dispatch
  form left out is put away first. A person only a sliver of whom shows
  past those in front is marked only when nothing better is. Her leaving
  lesson (`d7_leave`) says to end the day and marks the snuffer.

### Quest resolution

`docs/design/quest-resolution-build-brief.md` takes its decisions as B1 to
B49 (section 17 of `quest-resolution-build-decisions.md`, with David's
answers). As they stand, in short:

- **Layers.** All three are decided at dispatch, in secret and in order
  (B2). The main layer keeps today's draw, and every new draw has a
  generator of its own, the main layer's harm included (B3, B44). Each stage
  sits behind a switch the tests' fixture leaves off (B4). A quest with no
  distance, a town job or the tutorial's, has no road layers (B7). Road
  layers are scored on the slip's distance, not the days walked (B49).
- **Roads.** Roads are data, one per file (B1). A road's hazards are a list
  of their own, `road_hazards`; `hidden_hazards` stays the work's (B9).
  Without the map, the desk's notes on the roads live on a page of the
  tracking book and a line on the dispatch form (B22).
- **Fit.** Today's party terms count in every layer (B5). Armoury kit counts
  in every layer its tag comes up in, with no cap; a consumable is spent in
  the first (B6, B33). Kit covers a hidden hazard nobody is skilled in, at
  strength 1, and never a visible tag (B32). With layers, fit has a floor of
  5 and no ceiling (B29).
- **Harm.** Hurt twice is badly hurt; badly hurt and harmed again has a 20%
  chance to die (B8). Earlier harm costs a later layer, hurt 5 and badly
  hurt 10, and the badly hurt are carried: counted in the mean rank, their
  item and armour still working, but no help to coverage or pools and no
  say (B38, B48). Shields and armour soak for their wearer, once a trip for
  each point, never undoing a death (B16, B34). Harm talents work once in
  each layer (B37).
- **Skills and attributes.** Discovery replaces percent relief (B10); the
  attribute rules replace the old bonus (B11); `data/field_skills.json`
  replaces the old table (B12). Field skills go from -3 to 3 (B28). The
  cast is not re-rated, so Perception often pools to 3 (B35); the starting
  six got full sheets, and the default attribute score is 10 (B36).
- **Choices.** Pressing on from a Retreat stays, apart from the hazard lean;
  a heroic member with people at risk always presses on (B13).
- **Medicine.** Each member carries one thing from the armoury, a healing
  item among them, and nobody carries their own (B17). Healing items cost
  as the requirements say (B18); tea and antidotes are built in full (B19);
  monster remedies were their own pull request (B20).
- **Results.** Pay follows the work's tier (B27). Notable loot is worth 60
  copper or more (B21). A retrieval pays only when the item reaches the
  guild (B25). A job done by a party that never came home is reported by
  the client three days after it was due, and pays (B26), even with a
  rescue out (B40). Speed changes real days only, not the expected date
  (B24), and the tracking book reads the expected dates (B30). A party
  turned back on the road is away the one-way distance, at least a day,
  plus its tier's days (B39). Searches and rescues keep their single roll
  (B23). A trip that ended on the road tells nothing of the job; a road
  tier is named only when it is the outcome (B47). Each travel tier counts
  as a main tier for memories and relations (B45).
- **The cast and the tutorial.** Dunmore's dented round shield is a shield
  (B41); Hob keeps his trip penalty, his knees and Athletics 1 (B42). Party
  A and Party B's road layers are written before day 1, and in week one no
  layer kills (B43). An item lent stays with the person it was handed to
  (B46).
- **Misfiled growth** came in Q8, with the fit penalty's end (B14, B15).
- **Balance.** The targets in the brief's 6.4 gate every stage (B31).

Where a stage left a rule open, it is settled as follows, numbered QR so it
is not mistaken for a stage.

- QR1. Each of the balance tool's runs rolls from a generator of its own,
  seeded from the tool's seed, the quest, the party's kind and the run's
  number. Every rule set, kit and chemistry sees the same rolls, so the
  figures compare like with like.
- QR2. Of the parties that meet a kind's rules, the one whose ranks sit
  closest together is chosen, then the first by id. When none meets them,
  the nearest is played and counted under "Nearest": the fewest tags out of
  place first, then the smallest rank gap.
- QR3. An F quest has no weak party.
- QR4. With `--ranks`, the lowest ranked are played a rank up first, and
  the highest a rank down first.
- QR5. "Best" kit is the gear or consumable with the largest bonus among
  those that help with the quest's demands, its visible tags and hidden
  hazards both, then the first by id. "Full" gives each member one, best
  first, starting again from the best when there are more members than
  items.
- QR6. Hurt counts a dispatch where at least one member came home hurt or
  badly hurt. Days away count only parties that came home.

Stage Q2, three layers and roads:

- QR7. No save version is added. Every new field on a party has a default
  that is what a trip of one roll would hold, and a quest's road fields come
  from its file. A load takes each piece of an adventurer's own kit afresh
  from their sheet (keeping only whether it was seen to), so the armour's
  and shields' soak reaches a save made before it.
- QR8. With the layers off nobody carries anything in particular: a party's
  `carried` stays empty and the kit is the party's, as before, so a save
  from before Q2 plays on exactly as a campaign played straight through.
- QR9. The roll of 100 that drops a tier is `roll.max` itself. A forced roll
  past it, which only a test can make, gives its margin and nothing more.
- QR10. Swift's bonus at the work is its tier's own `main_bonus`, so any
  road tier may carry one; there is no separate `travel.swift_bonus`.
- QR11. Until stage Q3 weighs it by Constitution, Hard going tires one of
  the living members, drawn evenly from the layer's own generator.
- QR12. The way home uses the main tiers against the road's fit. A Retreat
  there takes `travel.return_retreat_days` more; anything worse than a
  Retreat loses the loot, and on a retrieval job (`retrieve`) undoes a job
  done, which then counts as a Retreat.
- QR13. Who carries what is the dispatch form's kit lined up with the party
  (a 0 where someone carries nothing, trailing 0s trimmed), recorded so a
  replay keeps it. With no pairing, as in the balance tool, the kit goes to
  the members in order, one each.
- QR14. Armour and shields soak before the party's own kit (the surgeon's
  kit, a draught). A lent shield soaks for its carrier only, and counts
  toward the same `armour.max_soak_per_member`; soak spent in one layer is
  gone for the rest of the trip.
- QR15. Word from the client comes `overdue.job_done_word_days` after the day
  the slip said the party would be back, when the work was done and nobody
  came home, the job was not a retrieval, and nobody else is out on it. It
  pays as a debrief would, counts in the week it comes, and leaves the party
  in the tracking book; if the work was done after the deadline, the job
  has expired instead. It comes once.
- QR16. The tracking book's "on the road out", "at the work" and "on the
  way home" come from the day sent, the slip's distance and its work days.
- QR17. A road names its danger as a rank letter and never shows it; the
  slip and the dispatch form say only "By the Fenn road".

Stage Q3, pooling, field skills and attributes:

- QR18. A member's field skill on a quest (POL-4) is their rating less, for
  each condition, half the worst fall it gives an attribute the skill's
  `lowered_by` names, rounded toward zero, held between `sheet.field_min`
  and 3: a sprain's Dexterity -1 takes nothing, a broken leg's -3 a point
  off Athletics. Strength or Dexterity lower Athletics; Dexterity Locks and
  devices and Stealth; Wisdom Survival, Medicine, Animal handling and
  Perception; Charisma Persuasion and Deception; Intelligence Lore. The
  sheet's own rating, which the rest of the game reads, is left alone.
- QR19. Only the members on their feet pool, in field skills and in
  attributes: someone dead or badly hurt by an earlier layer adds nothing
  (B38). For Arcane a caster brings the casting attribute of their true
  class (`casting` in `data/classes.json`); anyone else brings nothing to
  that term.
- QR20. A pooled attribute is held at `attributes.term_cap` either way,
  in place of `pool.min` and `pool.max`, which hold field skills.
- QR21. A covered tag's bonus is the best pool among the skills that
  support it in the layer, held at `fit.field_bonus_cap`; a negative pool
  lowers the tag's strength but never below 1. Stealth supports Traps and
  Beasts on the road only. A gap is softened by the best pool among the
  skills that soften its tag.
- QR22. Each way's days are the distance less `road.speed_per_athletics` of
  it for each point of that layer's pooled Athletics (more for a pool below
  0), rounded half up, at least a day. The slip's expected date does not
  move (TIM-4); a party turned back comes home at the road out's pace.
- QR23. Persuasion eases dislike once, in the party's chemistry, which
  every layer reads. The low-morale cost is halved when the pooled rating
  reaches `persuasion.steadies_morale_at`.
- QR24. Deception reads the work's pools. Its extra piece is drawn after
  the rest, with loot's own generator, when the work succeeded; from
  `deception.better_loot_at`, a Triumph's loot is a step better (worn to
  sound, sound to fine).
- QR25. Lore's morale, rounded half up, is for the road out when the party
  reached the work and for the road home when it was a success there, and
  every member who comes home gains it at arrival, held 0 to 100.
- QR26. With pooling, a member's weight of being the one a tier hurts (100,
  more when worn out) also loses `harm.weight_per_con_point` for each point
  of their Constitution modifier, and gains it for each point below 0, at
  least 1. Hard going tires one member drawn by the same weights, in place
  of QR11's even draw.
- QR27. Pooling adds terms to every layer, so every layer's fit also takes
  `pool.base_shift` (-7), chosen with the balance tool to meet 6.4.
- QR28. The starting six's attributes, field skills and kit are drafts,
  marked with `draft_fields` as other drafted fields are, so the game lists
  them as warnings for review.

Stage Q4, hidden hazards and pushing on:

- QR29. Each hidden hazard in a layer is rolled for at the start of that
  layer, one draw each, in the order the quest lists them, from the party's
  own generator for the layer (`"%d|discover:%d:%s"`), drawn whether or not
  the chance is 0, so a change to one party's chances moves no other draw.
  The chance and the cover come from the members with a say (alive, on their
  feet and still with the party). Covering a tag means someone rates 1 or
  more in it, plus what the pooled field skills add to it there (FIT-7),
  never below 1; a talent's hazard relief for the tag counts as that many
  points (B10).
- QR30. `discover_points` on a skill's record names the tuning key for what
  it adds: a number for each pooled point (Lore, Animal handling, Locks and
  devices), or a list read at a pooled 1, 2 and 3 (Perception). A pool below
  0 takes off, for each point, what one point adds, or the list's first
  step (SKL-9). A skill that `discovers` anything needs `discover_points`,
  and one with `discover_points` must discover something:
  `FieldSkills.validate` says so.
- QR31. Gear covers a hazard (B32) only when no member with a say covers its
  tag: the first item, in the order the party carries them, whose `helps`
  names it, from a carrier still with the party who has not used it up. It
  counts as strength 1 and adds nothing to the chance of seeing the hazard;
  its bonus counts as it did in Q2.
- QR32. Every hazard in the layer is rolled for first; then each seen and
  not covered is decided in turn, and the first the party turns back from
  ends the layer. The party's draw and each member's own come from one
  generator for the layer (`"%d|push:%d:%s"`): one draw for the party, then
  one for each member who decides alone. A party with nobody on their feet
  to decide turns back. The one who led is the heroic member, or else the
  one whose lean is highest (the first of them on a tie).
- QR33. A layer the party turns back from still draws its roll, so every
  later draw is as it would have been. On the road out it ends in the first
  tier that never reaches the work ("Turned back"); at the work in a safe
  Retreat, with no pressing on; on the road home in a Retreat with
  `travel.return_retreat_days` added, which loses no loot and does not undo
  a retrieval. Nobody is hurt in any of them.
- QR34. Those who hold back while the rest go on are out of every later
  layer: its fit, its pools, its harm, hard going, the party's soak and the
  kit they carry. They come home safe with the party, on its day: a split on
  the road home adds `travel.return_retreat_days` to everyone's way home,
  and a split party whose others all die is still marked as returned. A
  member who is carried, badly hurt, goes back with those who hold back.
- QR35. Heroic is the sheet's `heroic` where the writer set it; otherwise
  Courage and Empathy both at `temperament.heroic_courage` and
  `temperament.heroic_empathy` or more, so a generated adventurer can be
  heroic. No cast sheet sets it and no quest sets `at_risk` yet: both are
  proposed in `docs/design/quest-resolution-build-decisions.md` for David.
- QR36. A trip writes one `pushed_on` event at its debrief, for the choice
  `Hazards.what_happened` finds on its layers: the first split, else the
  first push on. A trip that turned back writes none, even if it pushed on
  in an earlier layer. It went badly when the job was not done or anyone who
  went on came home hurt or did not come home; then, if nobody pressed on
  from a Retreat at the work, the one who led takes the blame for the
  trip's hurts and deaths, as pressing on does.
- QR37. With hazards on, the old relief for hidden hazards (a talent's, an
  expert's and Wisdom's) is not built at all (B10); a layer's hidden hazard
  term is the sum of its hazards' terms. Before a layer is reached, and in
  F3's preview, its hazards count as unseen.
- QR38. B13 with hazards on: from a Retreat at the work on an `at_risk` job,
  the first heroic member with a say always presses on, at Costly success
  with someone badly hurt, before the usual draw.
- QR39. Turning back safe costs completions, most of all for a strong party,
  which sees most of what is waiting: with the brief's values a strong party
  completed 87.7% against today's 88.9%, short of 6.4. The balance tool
  chose two values to meet it: Discipline takes a tenth off the lean, not a
  quarter (`temperament.discipline_weight`), and every layer's fit gets 3
  back with hazards on (`hazard.base_shift`), on top of pooling's -7.

Stage Q5, trouble on the way home:

- QR40. Whether something follows a party home is decided just before the
  road home's fit, from the party's own generator (`"%d|encounter:%d"`): one
  draw for whether, from 1 to 100, and one for what, both always drawn, so
  a change to the chance moves no other draw. It is decided only when the
  road home is walked: never for a party that never reached the work, whose
  work ended in a tier nobody comes home from, or that has nobody going
  home.
- QR41. The work's tier counts as `return.encounter_by_tier` names it; a
  tier it does not name counts as the nearest tier above it that it does,
  so Bad failure and Disaster are chased as a Retreat is. A party that
  turned back safe from a hazard at the work took a Retreat, and is chased
  as one.
- QR42. Notable loot (B21) is the loot the work's tier brings, rolled as the
  debrief rolls it (`Loot.roll`, with the debrief's own seed), without
  Deception's extra piece, worth `return.notable_loot_value` or more at full
  value. Carrying is notable loot, or what a retrieval job went to fetch
  when the work was done; either adds `return.encounter_carrying` once, and
  bandits may follow either.
- QR43. What follows is drawn by weight from every candidate at once: each
  of the job's tags (visible and hidden, each once) brings its entries in
  `data/return_trouble.json`, a road whose danger is above the job's true
  rank brings its own `encounters` with the road's line for each, and
  carrying brings bandits. It is added to the road home's hidden hazards
  after the road's own, even when the road already has one with its tag,
  and goes through discovery, cover, gear and pushing on or turning back
  like any other (RET-4); its harm counts its tag as the road's do.
- QR44. Stealth's `encounters` effect names a tuning number, as Survival's
  and the others' do, and the pool is of the members with a say. The lead
  tells what followed at the debrief, whether or not the party saw it
  coming.
- QR45. With the brief's values, a C job's party coming home with loot was
  followed less often than an F job's party: the cast who take C jobs pool
  more Stealth (1.7 against 1.0 on average), worth more than their longer
  roads, and a party carrying loot has mostly done well, where an F job's
  parties include those chased home from a Retreat. The balance tool chose
  two values to meet the brief's 10.4: carrying adds 20, not 10
  (`return.encounter_carrying`), and each pooled point of Stealth takes 5
  off, not 10 (`return.encounter_per_stealth`). Every target in 6.4 still
  holds.

Stage Q6, medicine and the kit:

- QR46. With `resolution.medicine`, the armoury lends a healing item as it
  lends gear: it goes out with one member, as their one thing (B17), and
  comes back to the counter with the party unless it was used. What was
  used is taken out of the armoury at arrival, and is on the dispatch
  record (`Party.medicine`). The brief had it leave at dispatch, as a
  consumable does; lending it means an unused draught is not lost. With
  the switch off the draught leaves at dispatch and soaks 1 for the party,
  as before.
- QR47. A layer's harm, then its talents, then the party's treatment: field
  treatment by pooled Medicine first, then `kit.uses_per_layer` items, each
  on the worst hurt (badly hurt, then hurt and not dressed, then hurt and
  dressed, in party order), with the item that does most for them and the
  cheapest of those; herbs cost nothing. Tea is used only when nothing helps
  anyone hurt, on whoever the road tired most. Nobody on their feet means
  no field treatment, but the most hurt still use what they carry.
- QR48. The healing draught without Medicine eases a badly hurt member to
  hurt and does nothing for someone merely hurt. Herbs are field dressings:
  "doubled" with Medicine is read as the dressings' own stronger work, a
  hurt member healed, since a dressing does not stack.
- QR49. Saving a life happens only in a layer whose tier brings the party
  home. At Medicine 3 the save is one draw, once a quest, on the first
  member who would die there (`"%d|medicine:%d"`); failing that, a temple
  blessing carried by anyone with the party, the one dying included, works
  by itself and is spent. Either brings them home badly hurt.
- QR50. What waits for arrival (an antidote, and a remedy that grows a
  loss back) works on the first survivor it can, in party order, each one
  on a different condition: an antidote on a sickness the trip gave them,
  halving it or, with Medicine, taking it away (B19); a regrowing remedy on
  one of the losses it names, old or new. One that finds nothing comes home
  unused.
- QR51. Where to buy them (11.3): there is no general store or temple
  trader. The apothecary sells field dressings, splints and salve and
  restorative tea, and from standing 10 the antidote; the enchanter sells
  the temple blessing from standing 20; the draught stays where it was. The
  new goods are on sale only with `resolution.medicine` (a trader's goods
  may name the switch they need), and only then does the armoury start
  with two field dressings, splints and salve and a tea. The Infirmary does
  not sell. The draught is worth 40 (MED-4) with the switch on and 25, as
  before, with it off (an item's `value_without`), and the two monster
  parts come home as loot only with it on (`needs`), so that with the
  switch off the game plays as it did. The draught sits on the new healing
  shelf either way.
- QR52. A monster remedy (Q6b) is made to order: a maker visiting with the
  switch on offers one of each remedy whose part the guild holds in its
  stores, not lent or lost, and making it does not use the part up. A
  party reaches for a remedy only when nothing ordinary would help that
  member. A side effect is drawn when the remedy is used, from a generator
  of the party's own for each draw (`"%d|remedy<n>:%d"`), and given at
  arrival to whoever it was used on. A regrowing remedy's is drawn as the
  trip is decided, at dispatch, and given at arrival only if the remedy
  finds a loss, on the loss's own place. The troll-blood mark is a lasting
  condition that costs nothing.
- QR53. Brief 11.5 names `tests/test_kit.gd` for soak moving off healing
  items; soak's tests are in `tests/test_gear.gd`, so the new test is
  there.
- QR54. The brief's values meet every target in 6.4 with medicine on, so
  none was changed. Medicine takes nothing from completions; it is felt in
  who comes home hurt: a fair party comes home with someone hurt 24% of
  the time against 32% with Q5's rules, a weak party 19% against 39%. The
  done when (11.6): a fair party with a Medicine 2 member and two draughts
  brings home 0.01 members badly hurt from a bad job against 0.18 without,
  a weak one 0.01 against 0.42.

Stage Q7, what the desk knows of the roads:

- QR55. The notes are the Simulation's (`road_notes`, the clerk's record,
  and `road_raises`, the world's), saved as any other variable; an old save
  has neither and starts with none, so no save step was needed. Everything
  is gated on `resolution.layers`: with it off no road is walked, the
  client has no road to be asked about, a tradesperson says nothing of one,
  and the view has no Roads page and the slip no note.
- QR56. The last word replaces any before it, whoever said it: a client's
  hearsay today stands over a party's account from last week. The page
  lists only roads with a note, by name; a road nobody has spoken of is
  not on it.
- QR57. A debrief's words come from the last stretch of road the party
  walked: the road home (what followed them, by its tag, or bandits after
  what they carried, or else the road home's tier), or else the road out
  that turned them back. A party that never came home says nothing. Q9
  gives the party its own words.
- QR58. A client speaks of a road only when asked ("How was the road,
  coming in?", once, a question's patience). What they heard is drawn by
  weight from the road's own encounters, from a generator of the client's
  own (`"%d|road_talk:<quest>"`), so asking again gives the same answer; a
  road a threat has made worse is "worse than it was". It is the desk's
  note, not a line on the slip.
- QR59. A tradesperson tells of one road each visit, drawn from every road
  by a generator of their own for the day (`"%d|road_talk:<trader>:<day>"`),
  as a second line after their greeting. Neither draw moves any other.
- QR60. A raise counts from its `from_day` (the day it was pushed) and may
  be less than 0, bringing a road back down; the danger is held between F
  and the top rank. The party meets the road as it is on the day it is
  sent (`Journeys.add_context`). Without the campaign's state (the balance
  tool, a view), every entry in a road's own `raised_by` counts, there
  being no day to hold one back. RET-5's hook: a threat entry in
  `data/return_trouble.json` names its `source`, and joins what can follow
  a party home on a road that source raises, whatever the road's danger
  against the job's.

Stage Q8, misfiled growth:

- QR61. The fit penalty goes with `resolution.misfiled` (on in
  `data/tuning.json`, off in the tests' fixture), not by setting
  `fit.per_misfiled_member` to 0 as the brief says: it stays -5 in
  `data/tuning.json` (0 in the fixture), and with the switch on `Fit`
  counts no cost whatever it holds. So the balance tool's `today`, and a
  game with the switch off, play as before.
- QR62. Growth is counted from the true rank on their sheet, where they
  started, not from the rank they are now: half the ranks from there to
  their potential, rounded down, so someone with one rank to grow stops
  where they are. It is read from `is_misfiled()` each time, so refiling
  moves it at once. The F3 overlay shows it (`ceiling`).
- QR63. Held at where they stop, they keep the experience that was over
  when they reached it and gain no more until refiled; at their potential
  it is cleared, as before. Refiled, they rise at the next debrief that
  pays.
- QR64. A step slower is the brief's ladder, slow going to half of slow.
  An attribute's chance is its sheet's growth halved: at a rank-up the
  draw is the same and is compared with the halved chance; in training it
  is halved before the training factor and the Magic Room's, then rounded.
- QR65. The yard log's sign (MIS-3): each log's `stalled` words follow a
  misfiled trainee's line every week, but not after a strain or an
  accident, nor in a week spent retraining toward the class on file, which
  is the cure (the week that finishes it is no longer misfiled). The test
  readings and the Font told already, and still do with the switch off.

Stage Q9, three-part debriefs:

- QR66. A skill is told only when it made the difference: when, from the
  same roll, the layer's tier would have been another without that skill's
  points (the field bonus it added to a covered tag, the cost it softened,
  Survival's road fit). Athletics is told only when it slowed the party;
  Lore's tales are told once a debrief, when they kept spirits up. Nothing is told of a layer
  a hazard turned the party back from. The note names whoever did most: the
  best rated of those it is owed to, or the worst when the pool is below 0.
  Resolver writes these as each layer is decided (`DebriefLayers.record`).
- QR67. Who saw a hazard is whoever covers its tag best, or else whoever
  rates best in the skills that notice it. When it was nobody's doing (a
  talent's, or luck), the party saw it together.
- QR68. A lead who would lie about the job (as "Anything the slip didn't
  tell you?" would) leaves its hidden hazards out of the parts, seen or not,
  and the skills that met them. An honest lead who tells one has told the
  clerk: the quest's slip shows its hidden hazards, as after that question.
- QR69. The parts come after the gist and before the dead, the pay and the
  loot. The opening's old lines for the way home, what followed the party,
  the choice at a hazard and the kit are said only when there are no parts.
  A part with nothing to tell is passed over. The lead tells every part, as
  "I" for what they did themselves; whoever went on or held back speaks for
  themselves. Healing items are told in the part where they were used. A
  way home that something followed tells what it was, who saw it, and how
  the fight went by the road home's tier (`fought`), in place of the road's
  line. Field dressings' line now reads "We bound {on} up" so that it reads
  well of the teller. A debrief's report holds `parts` only when there are
  some, so a trip without layers, and a save from before, keep the report
  they always had.
- QR70. The parts are drawn from a generator of the debrief's own
  (`"%d|debrief_parts:<party>"`), and never repeat a line in one debrief
  while its bank has another.
- QR71. The two questions are asked at the hub, once each, and cost
  nothing. "How was the road?" is offered for a trip on a road, "Did anyone
  see it coming?" for any trip in layers. The first is the lead's, the
  road's line for each stretch walked; a lead who would lie about a job that
  failed blames the road instead. The second tells the first hazard seen,
  by whoever saw it if they came home, or else by the most honest; with
  none seen, the first that took them by surprise, with its line. About a
  hidden hazard of the job it tells or keeps quiet as "Anything the slip
  didn't tell you?" does.
- QR72. B45's counts-as tier still names a trip turned back on the road for
  memories and relations; the debrief tells that road in its own words.

### Plots

`docs/design/plot-build-brief.md` takes its decisions as PB1 to PB40. Those
of stages P1 and P2, in short:

- **PB1.** Plot content is read and checked whatever the switch; a broken
  hand edit is caught before anyone turns plots on.
- **PB2.** The loaded villain and plots are read-only, all the way down.
- **PB3.** One villain. A file of a newer format leaves its whole plot out,
  and a newer villain file leaves out every plot.
- **PB4.** A fact's scope is its plot and its villain: any of a plot's
  content may name its own facts, its beats', the villain's and the
  agents'. Fact ids are unique within that scope.
- **PB5.** A band's changes to the villain's tracks are `tracks: {track:
  change}`.
- **PB6.** Each track has exactly one fallback route: the last, blocked by
  nothing, and able to fill (its own growth, or a beat or ripple on it that
  adds to its track).
- **PB7.** Priorities differ within a variant group.
- **PB8.** Exactly one plot starts the game: no `start.after`, not the
  hunt, and no `start.requires`.
- **PB30.** The villain and agents name a code-drawn `figure`, a key of
  `GRIDS` in `ui/art/figures.gd`, in place of portraits and sprites.
- **PB31.** A fact's `place` is a place id; a fact that lands on the map
  must have one.
- **PB32.** `deadline_day` 0 means no deadline.
- **PB33.** The last finale result must cover every place the finale can
  take. A finale part strikes a place in town: a district or building of
  the home town, never the country round it.
- **PB34.** Quest files never carry `plot`, `beat` or `slip`, and no longer
  carry `threat`; the game sets the first three on quests made from slips.
- **PB35.** `tells` are fact ids, checked; nothing reads them yet.
- **PB36.** A key fact's ways to be found are counted once per source: one
  slip's observation and its loot are two, two questions of one interview
  are one.
- **PB37.** The villain's and agents' names and ids are checked against
  every person the game has: the cast, the starting six, the staff (Wenna
  included), the townsfolk and the other desks' clerks. A shared family name
  is only a warning.
- **PB38.** The fields whose shapes come later (`standing`, `effects`,
  `hall_mood`, `helpers`) are lists, read, and listed as waiting when not
  empty.
- **PB39.** What waits for a later stage is one warning line per plot.
- A flag read anywhere must be set somewhere in the content: by a band, a
  visit choice, a let-go, a chase or a chase result, a recon's exposed
  flags, a finale result or a villain lesson.

Stage P2, the runner (`sim/plots.gd`):

- **PB9.** Plot day 1 is the day the plot starts: a beat's days from the
  start are `start_day + d - 1`. A beat anchored on a flag or on progress
  counts its days after the anchor's day: `anchor_day + d`.
- **PB10.** Beats slide past the first week (`onboarding.days`) whether or
  not the tutorial is played, keeping the width of their range: the sample's
  days 6 to 10 come out as days 8 to 12. The same content gives the same days
  in every game.
- **PB11.** A beat's window runs from the day it appears, for every entry,
  and each slip resolves on its own: one not dispatched when the window
  closes is ignored, whether or not another slip of the beat was sent. In
  P2 nothing is dispatched.
- **PB12.** An ignored band's flags, track changes and awareness apply; its
  standing, effects, aftermath and world prose wait for stage P10, and the
  inspector shows the prose.
- **PB13.** The stage is the last whose `from_pct` the highest progress so
  far has reached, so it never goes back.
- **PB14.** Each beat's day is one keyed draw (`"<seed>|plot:<plot>:<start
  day>:beat:<beat>:day"`), made once and never saved.
- **PB15.** (Replaced by P7, PB117 to PB133.) Until stage P7 a finale night
  was played by a stand-in, as if the clerk sent nobody: every part none of whose `removed_by` flags is set takes
  its place, and the result is the first whose `max_places_lost` covers the
  places lost. The finale is set the morning every track is full, for that
  night (no fact can warn of it before P3).
- **PB16.** At a plot's end its open slips resolve as ignored, their flags
  and awareness applying and their track changes dropped.
- **PB17.** A game with plots and no plot state starts the first plot the
  next morning, so content added to a running campaign plays.
- **PB18.** Awareness is a percentage, 0 to 100, carried from plot to plot as
  it is (David, 8 December). Each reaction fires once, the first time its
  level is reached.
- **PB19.** The start modifiers' worse percents add up, held at
  `plots.most_worse_percent` (90). A plot started worse fills each track to
  that share, rounded down, on its first route.
- **PB20.** The next plot starts on the day after the finale plus its gap
  plus every matching modifier's days, never before the day after.
- **PB21.** The next plot is chosen the night the last one ends: the first,
  by id, whose `start.after` names it and whose flags hold then.
- **PB22.** Visit beats never appear in P2.
- **PB23.** A ripple-entry beat appears and takes its variant group, with
  nothing to post.
- **PB24.** An observed beat appears, and its window runs from then.
- **PB25.** A fallen place stays fallen (David, 8 December: keep it fallen
  for now). `Simulation.fallen_places` is written only by `Places.fall`.
- **PB26.** The plots' World tables are one holder, `PlotWorld`, saved only
  once a plot has started, so a game without plots saves and plays exactly
  as before and neither golden master moves. Its fields are hidden
  (`Visibility.HIDDEN`), all but the history of plots ended. Both new
  `Simulation` variables are of kind `meta` (the brief had `holds` and
  `now`), since a variable a save leaves out to save under its own name must
  be, as `onboarding` is.
- **PB27.** Save format 16, a step that changes nothing, after recording
  `tests/fixtures/save_v15.save`.
- **PB28.** Eight event types (`plot_started`, `route_changed`,
  `stage_changed`, `beat_appeared`, `beat_resolved`, `finale_set`,
  `place_fell`, `plot_ended`), about no one, with every fact hidden and no
  file, so nobody remembers them, the hall hears nothing and the clerk is
  never told. A flag or awareness change rides in the facts of the event
  that made it.
- **PB29.** F3 turns from hidden to today's page, then to the plot page
  when the data has plots, then back to hidden.
- **PB40.** (Replaced by P8, PB134.) A plot's history keeps an empty
  `lessons` until stage P8; P2 triggers no villain lesson.

`docs/design/plot-p3-build-brief.md` goes on from PB41. Those of its first
part, the shape of draft 2:

- **PB41.** The files stay format 1. Nothing has been exported; the sample
  is the only content, and it changes with them.
- **PB42.** A line is words, or `{"text", "variants"}`, and the first
  variant whose flags hold is said. Each variant needs a text and at least
  one flag, and its flags must be set somewhere. One shape for every line
  (endings, harms, concerns, next, observations, the ignored line, hall
  talk, interview answers, finale results) keeps the checks and the export
  simple.
- **PB43.** An `unnoticed` line records no fact: who the clerk sends decides
  what the clerk learns. Every observation needs one.
- **PB44.** Falling through has an optional ninth band, `fell_through`.
  Without it nothing in the plot moves; a slip that can fall through needs
  its `fell_through` ending either way.
- **PB45.** The bad ending fits the most members, ties to the first
  written; else `any`, else the first. Undisciplined is Q4's own line
  (below 40); otherwise low is below 35 and high 65 or more. The checks
  hold `went_badly` to one entry per temperament, from `low_discipline`,
  `reckless`, `low_empathy` and `any`.
- **PB46.** Bold is high courage, cautious low courage, chatty high
  sociability, reserved low sociability, tried in that order.
- **PB47.** Plot slips name patience in words (`desperate`, `urgent`,
  `ordinary`, `brisk`: 10, 8, 6 and 4); ordinary quests in P4.
- **PB48.** The slip's `reward` is retired; the game pays the going rate
  for the claimed rank. A slip that still has one is told so, once.
- The region map was read for its place ids only, by the checks
  (`PlotContent.region_places`), until the map's own stage M1 loaded it
  (`Region`); a change to `data/region/map.json` runs the plot tests and
  the region's.
- A `cause` is allowed only on a slip with a disruption condition, since it
  opens only when the slip comes back hollow; it needs a place, every
  ending, at least one harm and both `next` lines, and its two bands are
  `done` and `failed`.
- `agent_status` never names the villain: it is for the plot's agents, and
  the villain is never caught (VIS-7, PB65).
- A clock track (PB67) is any track whose only route is its fallback. The
  sample's `cold_harvest` has one, which its `ignored` band adds to, so the
  sample shows the warning.
- Turning `plots.enabled` off in a game whose plot has started pauses it:
  its state is kept and saved, and nothing moves until it is on again.

Those of its second part, slips at the desk:

- **PB49.** A plot quest's `def_id` is `plot:<plot>:<beat>:<slip>`, and
  Quest and Party gain no saved variable: a plot quest is rebuilt from its
  slip on load, its client's words said as the plot stood the day it came
  in. What else P3 keeps lives in `PlotWorld` (`known`, `passing`,
  `withdrawn` so far), so no golden master moves and no save version
  changes. A plot quest whose plot has left the data is dropped on load,
  with a line in the log.
- **PB50.** Plot clients come before ordinary ones, and don't count
  against the day's slips.
- **PB51.** An observed beat's slips come the morning after the clerk
  learns one of its facts.
- **PB52.** A plot quest that leaves unsent waits for its window to
  resolve as ignored. One still waiting at the desk or on the board when
  the window closes leaves then, as a slip that lapsed. A slip sent once
  never resolves as ignored.
- **PB53.** A plot quest repelled or turned back goes back on the board as
  any quest does, and a later party may take it. The bands those results
  apply, and settling the slip again, come with part 3.
- **PB54.** A job that falls through costs the party the walk there and
  back and nothing else: no layers, no harm, no loot, no pay, nothing
  learned. A job in town takes them the day. The quest closes as a slip
  that lapsed, in the week's expired count; the client's view of the guild
  doesn't move. Its `fell_through` band, when written, is applied at the
  debrief, here rather than with the other bands in part 3.
- **PB60.** An ignored line is a morning notice of type `plot_word`, or
  passing talk when it is said in the hall (up from the next morning for
  `plots.passing_days`, 3). The notice names the slip's title only when the
  slip came to the desk: an observed beat's slips may never have.
- **PB62.** A member of staff as client says their post as `about`.
- **PB63.** Withdrawn quests leave the pool the morning their plot starts
  and come back at the first month's refill after it ends.
- **PB64.** `pool` ranges are plot days, as beat days are.

Those of its third part, the result, the debrief and the case notes:

- **PB55.** A party covers a disruption tag when `Hazards.strength` on the
  main layer is 1 or more, counted over everyone sent.
- **PB56.** A party marked dead with the job not done settles as
  `loud_failure`, and the slip leaves the board.
- **PB57.** Known plot facts are a clerk table in `PlotWorld` (`known`),
  not `ClerkKnowledge` entries. Each holds `where` as well: the place the
  source was back from, for the page.
- **PB58.** Case notes are a page of the tracking book, after Roads, shown
  once a fact is known.
- **PB59.** Plot hall talk is passing talk: a stranger's line at the
  counter end of the hall, heard once, up for three days (a hall day for
  its day only). It is heard as an overheard exchange is, in the talk
  view, and noted as overheard; it is never a fact.
- **PB61.** Nothing new is offered before a plot has started: `case_notes`
  and `passing` are keys of the view only once there is a `PlotWorld`, and
  a slip's questions join the debrief only for a plot quest.
- **PB65.** `caught` is refused for the villain wherever a status is set:
  the checks keep the villain out of `agent_status` altogether.
- **PB66.** The seven-month campaign comes with the Drive's content.
- **PB67.** A clock track is a track with only a fallback route; the
  checks warn when anything names it (part 1). It grows each morning, not
  each week, and its plot's night is the day it fills (The Drive, step 2).
- **PB68.** A tie's morale moves only after a bad band: any band but the
  four successes and `fell_through`, `ignored` included.
- A band's track changes and agents are applied as before; its band is
  kept per party sent (`PlotWorld.quests`, with the facts the clerk knew
  when they went and the number of times the slip was sent), so a party's
  band applies once whichever way word of it comes first.
- A band that closes a slip which would have gone back on the board
  (a disaster) ends the debrief's result as `plot_closed`: "The client
  won't be asking the guild again."
- The debrief's opening for a job that fell through is its ending alone,
  with no concern and no `next`: the party never saw the job.
- A loot piece of kind `normal` joins what the party sells at the debrief;
  `evidence` and `plot` pieces go to the desk for the guild, unsold. Each is
  an item (`plot_loot:<id>`), made from the plot's content when asked for.
- A member who holds back an observation with no topic is asked "Did
  anyone notice anything else?".
- The finale's night is as many days after it is set as the most warning
  any known warning fact gives (FIN-1); the notice (FIN-2) is a
  `plot_word` notice with that fact's words.
- `plot_fact_learned` is about no one, as the runner's other events are:
  the case notes are the clerk's record of it.

Those of its fourth part, causes and the first custom quest:

- The form is taken from the Case notes page of the tracking book, not
  from a drawer: the drawer under the desk holds books and stamps, and
  the case notes are where the places are. It is offered once the notes
  have a line (`view()["custom"]` is `{}` until then; PB61).
- A request is written onto the desk, free, and sent from there with the
  same offer, checks and kit as any slip; the fee is paid at dispatch,
  and a dispatch the budget cannot cover is refused. A request nobody was
  sent on is torn up the next morning, uncounted.
- The places are those of the facts in the case notes and of every plot
  slip that has come to the desk: a `region_place`, else the town
  `place`. A place's request with no cause behind it is an F-rank job at
  the distance of the first plot slip set there (else one day).
- The slip claims F whatever is there, and a cause's tags are hidden
  hazards: the clerk cannot know them. Its distance and road are the
  cause's, so a careful clerk may notice the road.
- The cause that counts is the one open at the place when the request is
  written. One closed by the debrief (by its flags, or by another party)
  is "gone": "There was nothing there to find."
- Go and look gets the cause's facts when the party reaches the place and
  someone comes home, whatever the tier, and counts toward the quota on a
  success. Deal with it is `done` on a success with the cause's condition
  met; otherwise `failed`, said with the `driven_off` ending, or with the
  temperament's `went_badly` ending after a disaster.
- A cause's condition that names an item holds when a member carried that
  item from the armoury.
- A party on a request marked dead settles a deal-with-it at an open
  cause as `failed`; the request never goes back on the board.
- `cause_opened` and `cause_closed` are about no one, as the runner's
  other events are.

`docs/design/plot-p4-build-brief.md` goes on from PB69. Those of its first
part, patience by need:

- **PB83.** Every ordinary quest names its patience, read behind
  `interview.named_patience` (on in the game, off in the tests' tuning); a
  file without one is ordinary. The draw is still made.
- **PB84.** The onboarding week keeps its curated patience, the most there
  is, and its files gain no field.
- **PB85.** The 48 words are set by need, from the client's own words:
  desperate when lives are at stake now, urgent when harm is spreading or a
  living has stopped, brisk for errands, officials and those after money,
  ordinary otherwise.

Those of its second part, the client's questions at the desk:

- **PB69.** A plot client's questions are topics of the intake's hub, asked
  in an approach; the hub has topics only while a client offers some
  (`"topics": "offered"`).
- **PB70.** The clerk's side of a slip question is one line of narration
  made from its `topic`, worded by the approach; the sheet shows its
  `prompt`.
- **PB71.** What was asked is kept as the conversation's flags
  (`slip_asked:<id>`), so a client who waits overnight remembers.
- **PB72.** A question's cost is moved by the approach as a chat's is, never
  below 1 unless it is free; only patience moves.
- **PB73.** Someone seen only once has the default temperament for the
  approach's rules.
- **PB74.** A mood line replaces `answer`, never adds to it; businesslike is
  the plain answer.
- **PB75.** An answer teaches its fact as `heard`, from the client, at the
  question's `conf`; a one-off client's source is `quest:<id>`.
- **PB86.** A question costing 2 or more is marked "(long)" on the sheet.
- **PB87.** P4 writes no new events: a fact heard writes
  `plot_fact_learned`.
- **PB88.** A quest's questions come through one function,
  `PlotInterview.questions`, which P5 extends with a ripple's question.

Rules the brief left open, in its second part:

- The slip entry of `data/talk/topics.json` says `"narrated": true`, so the
  clerk's side of a slip question is the narrator's; without it, the
  clerk's own.
- The dial goes from the sheet with a plot client's last open question, as
  the topics do.
- S34 counts a question that names a fact, with `after_mode` `any`, as one
  that can open, since the fact may come from anywhere; it names only the
  questions in a loop, not those that wait on one.
- A client walking out on a question is settled as on any other: the
  intake's own `walk_out` lines, and the quest marked walked out.

Those of its third part, lies and the truth:

- **PB76.** A client's lie is written, not weighed: `honesty.enabled`
  doesn't change it.
- **PB77.** The truth comes to pressing when `gives_pressing` is set, and in
  any tone once the clerk knows `gives_fact`; `truth_fact` is what the
  truth teaches.
- **PB78.** Pressing is the dial alone (David, 10 December). There is no
  follow-up after an answer: a question is asked once, in the tone the dial
  is set to.
- **PB79.** The clerk reads every client's lie against
  `interview.liar_charisma` (12), so from the first promotion (David, 10
  December: for now).
- **PB80.** A client's lie is marked as a chat's, with the shared shifty
  aside, and is not kept as a belief or put to them later.
- **PB81.** `truth` is a line, as every answer is.
- **PB82.** A lie that gives way when pressed never says its `pressing`
  line; the checks warn of one, and the converter writes it empty.

Rules the brief left open, in its third part:

- S36 also refuses a lie with no `truth`, in its own words: "the client
  lies, but has no truth to give".
- S37 names the fields a question that isn't a lie sets (`truth_fact`,
  `gives_pressing`, `gives_fact`), and asks for the truth by name when it is
  the `truth`.
- The shifty aside is drawn with the conversation's own random numbers, so
  a replay draws the same.

`docs/design/plot-p5-build-brief.md` goes on from PB88. Ripples:

- **PB89.** Ripples are placed at the week's end, after growth, never once
  the finale is set. Active is RIP-1, plus not used up, not cooling down and
  not already waiting; cooling counts from the day it last surfaced.
- **PB90.** The nudge is applied when placed (RIP-7), on the ripple's route
  when it is the track's, else on the track's route in use; never on a
  clock. `ripple.md`'s "when it surfaces" was wrong.
- **PB91.** Pressure is active ÷ cap: up to 1 faint, up to 2 clear, over 2
  plain. Every ripple placed in a week shares its clarity.
- **PB92.** A quest ripple attaches to an ordinary quest at the intake
  within `plots.ripple_days` (7) of the morning after placing; every attach
  field given must match; one ripple a quest, first placed first. It counts
  as surfaced when it attaches; one that never does lapses unused.
- **PB93.** Every surface of a quest ripple comes on its job. The debrief
  line and the find need the party to reach the job, come once, and are the
  lead's.
- **PB94.** Each surface has its shape: a debrief line is words; a question
  is `{"topic", "prompt", "answer"}`; a find is words (its name) or
  `{"name", "value"}`; gossip is words or `{"who", "text"}`; a notice is
  words or `{"title", "text"}`. Check S38.
- **PB95.** Every surface teaches at its clarity's confidence (faint
  hearsay, clear likely, plain reported), the find appraised and the gossip
  heard included.
- **PB96.** Two new ways a fact comes to the clerk: `overheard`, "Overheard
  in the hall", and `read`, "In the morning notices".
- **PB97.** A gossip line and a notice are from the ripple
  (`ripple:<plot>:<ripple>`), so one ripple is one source however often it
  is heard.
- **PB98.** A notice is learned when it is posted: it is on the desk that
  morning.
- **PB99.** The stranger who says a gossip line, when the writer names none,
  is a shared line of the new `overheard` kind in `data/lines/generic.json`.
  The lines are drafts for David.
- **PB100.** Three PlotWorld tables: `ripples` (times and the last day) and
  `ripples_waiting`, hidden, and `ripples_on`, seen through its surfaces.
- **PB101.** One new event, `ripple_placed`, about no one.
- **PB102.** What waits for a plot is dropped when it ends.
- **PB103.** A ripple's notice is its own paper, `plot_notice`, headed by
  its title or "Posted in town", so a slip's ignored word reads as before.

Rules the brief left open, for ripples:

- A ripple whose weight is below 1 is drawn as weight 1.
- The ripple's question is one more topic under "About the job", with the
  id `slip:ripple:<id>`, so the random player may ask it as any other.
- A ripple's find is valued at 0 copper unless its surface says otherwise,
  and is evidence: it goes to the stores, not the haggle.
- Placing writes `ripple_placed` for every ripple placed, a hall ripple with
  nothing to say at that clarity included.

`docs/design/plot-p6-build-brief.md` goes on from PB103. Visits and chases:

- **PB104.** A visit waits for its `when` as a beat waits for its flags,
  and never comes once the finale is set. An unseen agent becomes active
  when they come.
- **PB105.** The visitor is "A stranger" at the counter and in the talk; a
  caught agent is named. The clerk learns who someone is from the facts,
  not from a label.
- **PB106.** Hearing a visitor is free (open question 4). Sending someone
  after them is stamped work, `slot_costs.chase`, 1.
- **PB107.** One graph, `plot_visits`, made from the content when the game
  is made (with plots on), and again before a save is checked or read. Its
  node ids are made from the plot, beat and line ids.
- **PB108.** A scene's facts are learned at reported, how `saw`, from the
  visit. A chase's fact is from the pursuer, so the same fact seen at the
  desk and in the chase counts twice.
- **PB109.** Harm is the general `hurt` and `badly_hurt` conditions; `dead`
  is a death in town of a badly hurt.
- **PB110.** A chase's dropped piece is left at the counter as evidence,
  named by the result's text, teaching the result's fact when appraised.
- **PB111.** A caught agent is questioned at the desk, the morning after the
  catch (open question 5). The watch holds them until then.
- **PB112.** The `if_caught` facts are learned when the questioning ends, or
  at once when no scene is written (VIS-8).
- **PB113.** A visitor unheard at the day's end leaves as let go, and is
  written `unheard`. A held agent unheard is there again the next day.
- **PB114.** Who is in the hall is who could be seen sitting there: on the
  roster, free to sit (in town, debriefed, not badly hurt or resting), and
  in the hall room, not a bed or an exam.
- **PB115.** Two events, `plot_visit` and `plot_chase`, the runner's,
  unseen.
- **PB116.** Two PlotWorld tables: `visits`, shown, and `held`, hidden.

Rules the brief left open, for visits:

- The scene's choices are shown as written, as the clerk's line; the game's
  own choices are the clerk's actions in brackets: "(Let them go.)",
  "(Send someone after them.)", "(Send Tamsin Reed.)". The held agent's
  closing choice is "Take them back to the cells." Drafts for David.
- A chase whose results the margin reaches none of uses the last result.
- The dropped piece is worth nothing; its loot id is
  `chase:<plot>:<beat>:<result index>`.
- A scene line with no text says nothing and goes on; a speaker the game
  does not know is said as narration.
- The random player hears a visitor about seven times in ten, picking at
  random at each step.

- **PB117.** The night is a talk at the desk: one graph, `plot_finale`, made
  from every plot's finale when the game is made, with the clerk's choices
  built as they come. Its context, `FinaleTalk`, is reached through
  `PlotVisits.context`, so `Simulation` gains no line.
- **PB118.** Dusk is the end of the day. On the night's day, ending the day
  opens the night; the day ends once it is over. Whatever is not played by
  the day's end is played out with nobody more sent.
- **PB119.** Forewarned is a warning fact known when the finale is set.
  Forewarned, the guild master is at the counter that morning and back at
  dusk; otherwise he comes at dusk.
- **PB120.** Composing: the main source is the route that gave the track the
  most (the first listed on a tie); overflow is a rank for each
  `plots.overflow_step_percent` (50) of the threshold over it. Removing,
  weakening and worsening flags are read on the night.
- **PB121.** `weakened_by` moves the defence a step and takes no rank off
  (FIN-5 over FIN-3).
- **PB122.** A part's defence is `lost` when not written.
- **PB123.** The watch's list: a part in full when known; else its `unknown`
  line, else its wave's text, once a wave. A part with neither can't be sent
  to.
- **PB124.** Anyone free to join a party can be sent, at most
  `plots.finale_party_most` (4) to a part.
- **PB125.** A part is fought as a job with no road and no kit, on the plot
  stream (`finale:<part>`); a roll a test forces comes first.
- **PB126.** Bad failure counts as retreat and wipe-out as disaster; a party
  met with either of the last two doesn't come back.
- **PB127.** Helpers are `{"id", "name", "requires", "suits", "once",
  "worse_without"}`.
- **PB128.** A fallen place's people: one draw each on the plot stream,
  killed under `plots.finale_killed_percent` (10; 35 in a disaster,
  `finale_disaster_killed_percent`), else hurt under
  `plots.finale_hurt_percent` (40).
- **PB129.** A finale result may set agents' statuses (`agent_status`).
  Lessons wait for P8.
- **PB130.** Deaths on the night are written `finale_order` in the inquiry
  record, and the month review's deaths leave them out.
- **PB131.** Optional fields (`PlotContent.OPTIONAL`): a part's `defence`,
  `worse_by` and `unknown`; a wave's `hall`; the finale's `master`,
  `sergeant`, `runner`, `figure` and `entry`; a result's `agent_status`.
  Helpers are typed.
- **PB132.** One new event, `finale_part`, the runner's, unseen.
- **PB133.** The night's state is `PlotWorld.night`, kept apart from
  `running`, so the finale keeps its P2 shape and the clerk can see the night.

Rules the brief left open, for the finale:

- The clerk's choices are actions in brackets: "(Close the shutters for the
  night.)", "(Send someone to the temple.)", "(Send Tamsin Reed.)", "(Send
  Tamsin Reed and Oswin Hale again.)", "(That's all for there.)", "(Put the
  watch's reserve at the temple.)", "(Wait for word.)". The forewarned
  morning ends "(Keep everyone in.)". The entry scenes' drafts and these
  are for David.
- A known part on the list reads "{name}: rank {rank}, {tags}.", with the
  hazards the clerk knows among the tags.
- A party back is "{names} come back to the desk."; the part's result is
  said by the runner; at dawn, "Dead at {place}: {names}." and "Hurt at
  {place}: {names}.".
- Two parts of a wave at one place: the place falls once, to the worse.
- A part where the clerk began choosing and the day ended still gets whoever
  was chosen.
- The random player plays the night a choice at random at each step.

- **PB134.** Lessons are learned at a plot's end, after the night and before
  its history is written; each once. Their `sets` flags are among the
  plot's flags.
- **PB135.** A lesson with no `after_results` follows any result.
- **PB136.** An active agent who doesn't return (`returns: false`) is gone at
  the end of the plot. An agent never seen stays unseen.
- **PB137.** A visit never brings an agent who is caught, dead or gone; the
  inspector says "the visitor is gone".
- **PB138.** A hunt result's `ending` (`caught`, `killed` or `escaped`) is
  optional; left out, the villain escapes. Only the hunt's results may carry
  one.
- **PB139.** The hunt starts the morning after the running plot ends, at
  worse share 0; between plots, the morning after it opens. The plot it
  displaced waits in it (`after_hunt`) and comes after an escape, unless a
  plot is written to follow the hunt.
- **PB140.** Caught or killed, the runner starts nothing again; the hunt
  never reopens once it has run.
- **PB141.** Agent reactions fire while the agent is free (unseen or
  active), each once (`reactions_fired` keeps "agent:level"); their hall
  talk is heard as a band's. Their `effects` wait for P10.
- **PB142.** Three events: `lesson_learned`, `hunt_opened`, `agent_reacted`,
  the runner's, unseen.

Rules the brief left open, for the villain across plots:

- A need is keyed where its fact lives: a plot's fact by the first plot that
  has it, else the villain's (`villain/<fact>`).
- The hunt opening writes only its event; what the clerk sees is the hunt
  plot starting.
- The plot that waited for the hunt starts on its own day, or the morning
  after the hunt ends if that day has passed.

- **PB143.** Recon is the request form's second part: a posted plot job and
  a kind of recon. It is a request of the guild's own in every other way,
  written with `write_request(job quest id, kind)`.
- **PB144.** Only a posted job (on the board, not yet sent) can be scouted;
  every kind is offered, with its days.
- **PB145.** A recon is an F-rank job with no tags, at the job's distance
  and on its road.
- **PB146.** Its days at the place are its kind's `days`, at least one.
- **PB147.** The checks are judged once, at the debrief, by the survivors'
  pooled skill; the fact is noticed by the survivor best at it, ties to the
  lead.
- **PB148.** The chance of being seen is `exposure` less
  `plots.recon_stealth_percent` (10) per point of pooled Stealth, rolled on
  the recon's own stream; seen adds `plots.recon_spotted_awareness` (1) and
  sets the exposed flags.
- **PB149.** It counts toward the quota as go and look: reached, on a
  successful tier.
- **PB150.** One new event, `plot_recon`, the runner's, unseen.

Rules the brief left open, for recon:

- The form's second part reads "Or, to find out more about a job on the
  board:", each job as "{title} ({place})", then "How:" and the kinds:
  Scout, Watch, Ask around, Bring back a sample, Follow. Ringing in one part
  clears the other.
- The party's words: "We had a good look round {place}.", "We watched
  {place} as you asked.", "We asked around {place}.", "We brought back what
  we could from {place}.", "We kept after whoever came and went at
  {place}."; each fact found in its own words, or "Nothing there the job
  didn't tell you already."; and "We were seen, though. Someone had a long
  look at us on the way out." Drafts for David.
- A recon on a bad tier that got there still learns what it learned; it
  counts as failed.
- The random player writes a recon now and then (one morning in twenty with
  a job on the board).

- **PB151.** Effects are `{"kind", ...}` of five kinds (road, price, mix,
  posting, notice), the same shape on a stage, a band and an agent's
  reaction; a band's standing is `{"group", "by"}`.
- **PB152.** A road or a mix lasts while its source does: a stage's while
  the stage lasts, a band's or a reaction's until the plot running ends (a
  reaction between plots, until the next plot ends). A posting and a notice
  happen once. `PlotWorld.effects` keeps them.
- **PB153.** A road is raised through `RoadNotes.raise` as `plot:<id>` and
  brought down by a matching entry.
- **PB154.** A mix weights each pool quest 100 plus the mixes it matches,
  held at 0, with one roll; with none in force it is the old draw.
- **PB155.** A posting is an ordinary quest, coming in on its day unless
  that job is in play (this month's, or one in the tray, posted or away).
- **PB156.** A notice is a plot word in the morning's notices.
- **PB157.** A stage's hall mood is overheard when the stage begins, the
  first stage's at the plot's start.
- **PB158.** A standing is a `plot_standing` event the group remembers,
  counting toward their view of the guild by its `by`, with repute on.
- **PB159.** Prices load and wait for the market, with a warning.
- **PB160.** Each kind is checked; the old waiting machinery goes, as no
  other part of a plot waits for a stage.
- **PB161.** One new event, `plot_standing`, about the townsfolk and not
  tellable; one new PlotWorld variable, `effects`, hidden.

Rules the brief left open, for world effects:

- A band's road lasts past the stage it came in; only the plot's end brings
  it down.
- A mix matches a quest's visible tags and hidden hazards alike, since the
  plot knows what is really out there.
- A standing moves only the group's own view; nobody else counts it, as no
  one hears of it.
- Thrale's burning a farm the guild helped (VIL-6) needs a kind P10 does
  not have: a place burnt. It stays prose for the inspector.

- **PB162.** The Case notes page is the Field notes page, with the facts
  that land in the notes (`notes` or `both`). The code keeps the name
  `CaseNotes`.
- **PB163.** A fact that lands on the map needs a `place` or a
  `region_place`.
- **PB164.** A marker is at its region place's cell, else at its town place
  on the guild's cell.
- **PB165.** A marker's spread is 3 cells for hearsay, 2 likely, 1 reported,
  0 confirmed (MRK-9).
- **PB166.** The map is worked out from what the clerk knows when it is
  asked (MAP-2): no new saved state and no new event.
- **PB167.** Until stage M4 draws it, the map's markers are written out on a
  page of the tracking book, "The clerk's map", after the field notes. The
  request form's button is on the first of the two pages.
- **PB168.** The plots read the guild's cell and each place's cell and
  survey line from the region map; the rest waits for M1.

Rules the brief left open, for the clerk's map and field notes:

- A town place's marker has no survey line.
- A marker's line under it is the field notes' own: how sure, from whom,
  how long ago.
- The map page reads "The old survey: ..." under a place's name.

### The regional map

`docs/design/regional-map-build-brief.md` turns the regional map
requirements into nine stages, M1 to M9, and draft 3 of the requirements
adds a tenth, M10, the map redrawn. All ten are built, M9 for investigate
and resolve, scouting and patrol; escort waits. M10 took away the old
survey that M1 to M4 built on: what follows says what is so now, and where
M10 changed it.

**M1, the true map.** `Region.map()` reads `data/region/map.json` once.
Each cell has its terrain (`terrain`), its area (`area`, with the area's
danger rank), the
quickest way through it (`way`, `ways_at`) and any river crossing
(`crossing`). Places keep their name, kind, cell, area and survey line;
ways their kind and cells; areas their kind, danger and survey line.
Writers' notes are dropped as the file is read, and since stage M10 so are
the survey rows, what the old survey showed of each cell (CHT-6).
`PlotContent.region_map()`
reads through it. What the file gets wrong is reported by
`GameData.validate()`, and so is a data road that is not a way on the map
or a quest placed somewhere the map does not have.

`Routes` says what a step costs: a cell's terrain days
(`region.terrain_days`, in cells of open ground: plains and farmland 1,
forest and hills 1.5, ruins 1.25, deep forest and marsh 2, mountains 2.5, a
river waded away from a crossing 3, a lake never), or its way's when that
is quicker (`region.way_days`: road 0.8, path 0.9, trail 1), times the
season's factor, a quarter day each, and 1.414 times that for a diagonal. A
diagonal step never slips between two water cells unless a way runs on
across it, and a route can always end on its destination (the drowned
chapel is reached from the shore). `Routes.shortest` finds the quickest way
between two cells; `Routes.from_guild` the days to every cell, worked out
once.

The seasons follow the months (`Calendar.season_on`): the campaign starts
in spring, as the window in the clerk's room shows. Each season's entry in
`region.seasons` holds factors on crossing days, points on the follow
chance and steps of danger, each by terrain, way kind or crossing kind, and
the kinds of place it closes: in spring the fords take twice as long, in
winter the high pass is closed. Nothing walks a trip day by day until stage
M3, so for now the seasons are read by the tests and wait for it.

A quest file names its `region_place`, or for a job in town its `place`.
With `region.enabled` (on in the game, off in the tests' fixture), a
placed quest's `distance_days` is the shortest way from the guild in
summer for no party in particular, rounded, at least 1, and a job at a town
place has none (`Routes.distance_days`). The file's number stays as the
distance with the map off. Plot slips, requests of the guild's own and
recon go by their region place the same way; one with no region place
keeps the distance written. Everything that reads a quest's distance (the
slip, the posting form, the expected return, the road's fit, the fee for a
request) reads the map's. The longer trips stand (RGN-6): no deadline falls
short of its trip and its work, and the checks keep it so.

Rules the brief left open, for M1:

- A quest names `place` or `region_place`, never both.
- The guild's cell may not be water.
- Requests of the guild's own at a town place keep the distance of the
  first slip set there, as before.

**M2, routes and dispatch.** With `route.enabled` (on in the game, off in
the tests' fixture), a job on the map has a page on the dispatch form, "The
way there and home". `RoutePlans` plans on the clerk's map, never the true
one: its terrain and ways, charted everywhere since stage M10, in no season
(`Routes.NO_SEASON`). (Until M10 a blank cell cost `route.blank_days` of
open ground, with no ways on it.) The
first plan there and the plan home are the shortest. The clerk can lay
either through waypoints, up to eight (`plan_route(quest_id, out_points,
back_points, theirs)`, replayed like every action); each leg is the shortest
between its points. Below the map, each route's days and the desk's guess at
its danger, in words: the worst terrain on it
(`route.estimate_by_terrain`, from "quiet country" to "deadly country") and
the road notes the desk has for a way it follows. Never the true danger.

The party plans on the same map with costs of its own: off the ways a cell
costs `1 − route.per_survival × Survival − route.per_wilderness ×
wilderness`, both pooled, held between `route.cross_least` and
`route.cross_most`; a cautious party (mean Courage below `temperament.low`)
pays `route.cautious_off_way` more off the ways. Weighed over the trip there
and home on its own reckoning, its route is quicker or safer (cautious, and
off the ways for fewer cells). When it saves `route.argue_days` or more, or is
safer, the member with the most Survival argues for it when the job is
offered, with a `route_shorter` or `route_safer` line, and the form draws
their way in pencil with a button to take it. At dispatch a party that
prefers its own (saves `route.prefer_days` or more, or safer) and was not
given it keeps to the clerk's on one draw of its own generator (`"route"`):
`route.keep_base`, plus `keep_per_trust` for each point of mean trust above
where trust starts, plus `keep_per_discipline` for Discipline above the
middle, less `keep_per_ambition` for Ambition, less `keep_per_day_saved` for
each day saved, held between `keep_least` and `keep_most`. The party keeps the
route planned (`route_out`, `route_back`, `route_days`, `route_theirs`) and,
hidden, the route taken (`taken_out`, `taken_back`, `route_kept`). Until M3
walks it, the route taken changes nothing about how the trip goes.

Rules the brief left open, for M2:

- Routes that differ by less than `route.prefer_days` over the trip there and
  home are the same route to a party: no argument and no draw. On the map as
  drawn, most skilled parties have nothing to argue; the arguments come
  mostly from cautious parties keeping to the roads.
- A waypoint on a cell nobody can cross (a lake) is refused.
- A plan lasts until the party is sent or the day ends.
- The map frames the known country around the routes and the job, so a job
  close by is drawn large; the whole map shows when nothing is known.

**M3, navigation.** With `nav.enabled` (on in the game, off in the tests'
fixture; it needs the routes on), `Navigation.walk` works out the whole
trip at dispatch, before the layers, on the party's generator `"nav"`, so
nothing else draws differently. It starts at the guild on the route the
party took. At each step the Guide offers a cell: the next of the plan
while the party is on it, or, when it is lost, the first step of the
shortest true way from where it really is. The party takes it at its
follow chance (`nav.follow_by_way` or `nav.follow_by_terrain`, the
season's change off the ways, `nav.follow_per_survival`,
`follow_per_wilderness`, `follow_per_perception` and `follow_per_wisdom`
for the party's pooled ratings, and `nav.follow_by_map` (10) for the
clerk's map, charted everywhere since stage M10 (it was
`nav.follow_by_chart`, by what the map showed of the cell), held between
`nav.follow_min` and
`nav.follow_max`), halved while lost (`nav.lost_follow_factor`). Missing
it, it steps ahead toward where it believes the job is, or aside, the
sides weighted `nav.drift_side_weight`, less for each point of Survival;
never back, never into a cell nobody can cross. A step takes its cell's
days in the season of that day, for this party, less Athletics.

The party believes it is where its plan says. A step off the plan loses
it; a way or landmark the clerk's map shows sets it right and it plans
again on what it knows. A day ends each time the steps make a day; a lost
party then notices at its follow chance for the worst ground of the day,
spends `nav.bearings_days` getting its bearings, and plans again. Doubt
(`doubt.*`) adds `farther_per_cell` for each cell a step takes it further
from the job and takes `closer_per_cell` off for each nearer, adds
`realize_jump` times the number of times it has had to get its bearings,
`per_day_over` at each day's end past the days planned and
`low_morale_step` each step while the
party's mean morale is low. At a day's end it is weighed against
`doubt.limit_base`, more or less for the party's mean Courage, Ambition and
Discipline from the middle; past it the party turns for home, unless a
heroic member is with it on a job where lives hang. When the plan ends
where it believes the job is, it finds it within `arrive.found_within_cells`
of the true cell and is led the rest of the way; otherwise it sees it is
wrong at `Navigation.realize_chance` (`arrive.*`, with a point for each
note the clerk wrote of the job, three at most), gets its bearings and
goes on, or does not, and finds nothing there. Home is on the route home
from the job, or on the shortest way it knows from where it is; it is
found when the party really is at the guild. Past `nav.most_days` out it
turns, and past as many home it takes every clue, so no walk runs on.

`Roads.from_trip` makes the road from the trip: the danger out the worst
cell crossed on the way out on the day it was crossed (`Routes.danger_at`:
its area's rank and the season's step), the danger home the same on the
way home, a data road's raised danger raising the cells of its way; the
tags each way the terrain's (`region.terrain_tags`) where
`region.tag_min_cells` cells of it were crossed off the ways, and a data
road's own where as many of its cells were; the encounters from the cells
crossed home (`region.terrain_encounters`, or the data road's); the name
the data road walked furthest out, or the slip's. The road layers' days
are the days walked that way, and so is each road layer's base
(`road.per_day`). A trip that turned on doubt or found the wrong place
still rolls the road out, on the cells it crossed; if the road lets it
through, its main tier is a retreat named `nav.tiers`' "Turned back" or
"Found nothing there", it never reaches the work, and the debrief's way
there tells it (`lost_heart`, `found_nothing` in
`data/reports/debrief_layers.json`). The party keeps the trip (`trip`),
never shown.

Rules the brief left open, for M3:

- The season's change to the follow chance is added, as the tuning's
  seasons give points, not a factor.
- The jobs of the tutorial week's own are not walked: they go as the week
  has them.
- A plan that runs into a cell nobody can cross (a pass closed in
  winter; until stage M10, a blank cell that was a lake) is planned again
  around it.
- A trip that never reached the work is home after the days it walked,
  there and back, at least one.
- Hurts on the way add no doubt in version 1.
- Until stage M4, the tracking book and the searches go on as before:
  nothing shows where a party should be on the clerk's route, and a search
  does not look along it.

**M4, the clerk's map.** With `map.enabled` (on in the game,
off in the tests' fixture; it needs the walks on), `MapNotes` keeps what
the clerk adds to the map, in `Simulation.map_notes` (saved, the clerk's).
Until stage M10 it also kept the survey: after a debrief each cell the
party crossed was charted and each beside one at least sketchy (MB40), and
the dispatch form's map and both routes went by it. Since M10 the map is
charted from the start and a debrief charts nothing (CHT-1). After a
debrief (`MapNotes.after_debrief`, beside the road notes) the trip is kept
in pencil with the route there the clerk planned
(`map.pencil_most`, 20, the newest kept) and the form's map draws each, the
way walked in pencil and the plan faint and dashed beside it. The tracking
book's place for a party on the road (`Journeys.where`) adds where it
should be that day on the clerk's route, there or home, as the place
nearest that point of the route (`MapNotes.near`): from the days the slip
gives, never from the trip.

A news run or rescue sent after a party looks along the route the clerk
planned, there and home (`MapNotes.off_route`). The party's trip went
worst at one true cell (`MapNotes.trouble_cell`): in the layer whose harm
was worst (the worst fate, then how many it fell on), the most dangerous
cell crossed on that part of the walk on the day it was crossed, or the
cell of the work for the work; where nobody was hurt, the cell it turned
at. More than `search.off_route_cells` (3) from the route, the search
finds no trace (`Search.SEEN_NO_TRACE`): it confirms no deaths, saves
nobody (a rescue's result is `no_trace`), and the tracking book has "No
trace of them along the route marked". A party already home is still
found gone home.

Rules the brief left open, for M4:

- Until stage M10: the cells crossed are those walked there and home; a
  cell the party only stood beside is sketchy, even if the old survey had
  it blank; a place is known when its cell shows. Since M10 every cell and
  place is on the map.
- The tracking book places the party by the fraction of the slip's days
  gone, on the route planned, and names the nearest place as the crow
  flies.
- Three cells off is counted in steps, a diagonal one step, from the
  nearest cell of the route there or home.
- The map lies small on the desk top and opens out big; the layers are
  ticked on the big sheet, and the lie of the land and the danger guess,
  both washes, start off.
- A note is one line of sixty letters at most, one to a cell.
- The danger layer is the terrain's guess alone; what the desk has heard
  of a road waits for stage M5's markers.

The map itself lies small on the desk top, below the slip tray, while the
map grows (`view()["map_kept"]`): the whole map as it now stands
(`Simulation.region_map_view`, `MapNotes.view`), with no words, drawn
afresh whenever the desk top is shown. Clicked, it opens out big on a
sheet of its own (`ui/map/map_paper.gd`, the paper kind `"map"`, 1080 by
744): the whole map, drawn as the dispatch form draws it, 621 across, with
a box to tick for each layer in a column beside it (MAP-4), and beside the
boxes the key to the marks (stage M10). Put down, the small map shows the
layers as they were ticked.
The ground and the ways; the lie of the land
(MAP-5), off until ticked, a brown wash over each cell,
darker for harder ground, by its days to cross on the clerk's map in
half-steps from open ground (`"0"`) to three times it (`"4"`); the pencil
lines; the jobs posted, on the board or on the desk, at their places; the
parties away, where they should be on the clerk's route, with "on the road
out, near ..." under the pointer; and the plot's facts the clerk has heard
of (`ClerkMap`), at each place, as far as it may be off, faint when stale;
the desk's guess at the danger (MAP-8), off until ticked, a red wash over
each cell,
darker for each rank its terrain suggests above F
(`route.estimate_by_terrain`, as the dispatch form's guess); and the
clerk's own notes (MAP-3), the note and its day under the pointer. How
each is drawn is stage M10's. The boxes keep their ticks until the game is closed.

A click on the map picks a cell, ringed; the line under the boxes then
takes the clerk's note there, in the clerk's hand, up to sixty letters on
one line (`Simulation.note_on_map`, free, `MapNotes.write_note`). One
note a cell: writing again writes over it, and an empty line rubs it
out. The notes are kept in `map_notes` with the day written.

The map lies on the desk top rather than hanging
on the wall behind the desk (MAP-9): the base view looks across the
counter at the hall, so the wall behind the clerk is never seen, and the
desk top is where the clerk works. The tracking book still
writes the plot's markers out on a page of their own, as stage P11 left
it, until stage M5 moves them onto the map.

**M5, markers on the clerk's map.** With the clerk's map growing,
`RoadNotes.hear` also marks what it hears on the map
(`MapNotes.hear_road`), kept in `map_notes["markers"]`: `{"id", "about"
(the road, or `job:<quest id>`), "words", "x", "y", "reports",
"first_day", "heard_day", "seen_day", "moves", "was", "struck",
"raised"}`. A debrief's words go at the cell where the party's trip went
worst (`MapNotes.trouble_cell`), and so do the searchers' when they come
back from a party they reached, or from where it fell
(`RoadNotes.after_search`): the same words, so the party's own debrief
later makes a second report. A client's or a tradesperson's words go at
the middle cell of the road's way until someone sees the thing, when the
marker goes where it was seen. Words already marked on that road,
unstruck, add a report to that marker instead: `{"source", "from",
"origin", "day"}`, where the origin is the party (`party:<id>`), the
searchers (`search:<id>`), the client's job (`client:<quest id>`) or the
tradesperson (`trader:<id>`), and a second report from the same origin is
not counted (SRC-1, SRC-2).

`MapNotes.level` reads the reports: two different official sources
confirm, one reports, two other sources make it likely, one is hearsay;
a level the clerk raised it to by hand (`raised`) stands if higher. The
official sources (`RoadNotes.OFFICIAL`) are a debrief, the searchers,
staff and a coworker (MRK-3); nobody on the staff walks the roads yet and
coworkers are still to be designed, so nothing official is heard from
either (stage M6's talk counts a member of staff only for what they saw
themselves). A client posting a job is the surest word the desk gets (MRK-2):
`post_quest` puts a marker at the job's place (`MapNotes.posted`),
confirmed by the posting alone, with the fee shaken on and the rank
stamped, and the debrief of the job done strikes it (MRK-5). A job in
town has no place on the map, and a request of the guild's own is no
client's posting.

The map draws hearsay in pencil, likely in heavy pencil, reported in ink,
confirmed in ink stamped round, raised by hand in the clerk's own blue ink
(MB50), each with the area it may be in (`ClerkMap.SPREAD`: three cells for
hearsay down to none confirmed); stage M10 gave them the looks they have
now. A
pick by a marker on the opened map prints two boxes, "Raise a level"
and "Struck" (`Simulation.mark_on_map`, free): raising goes one level, to
confirmed at most; striking crosses it through, still readable, and
ticking it again takes the line off (MRK-5). Heard again after it is
struck, the same words make a new marker. A marker not heard of for
`map.marker_old_days` (28) is old and drawn faint (MRK-6). The last
`map.markers_most` (60) heard of are kept.

Things that move (MRK-7) are whatever followed a party home with a tag
in `road_notes.json`'s `moving` (beasts, the dead, armed men, something
in the sky) and bandits after what it carried. Seen again at another
cell, their marker goes there, with the day it was seen (`seen_day`),
and keeps the last three places it was seen before (`was`), drawn as
small rings joined by a dotted trail to where it is now, with an arrow.
Nothing says which way it was heading: no source says so yet.

The map's danger guess (MAP-8) is the terrain's, raised by what the desk
was told for certain (`MapNotes.danger_from`): a job's place to at least
the rank stamped on it, and a thing that moves, reported or confirmed,
one rank over the terrain's guess on the cells it may be off. Words of
the going ("quiet", "hard going") stay words, and struck, old and
hearsay markers raise nothing.

The map shows the markers heard of within a week, four weeks or any time
(MRK-8), ticked in a column beside it, one at a time (any time at first);
the view carries the day (`region_map_view()["day"]`) to count back from.
It replaced M5's first "Old news" box. The small map on the desk shows
what was ticked when the sheet was put down.

The plot's facts that land on the map (MAP-10) are drawn on it as any
other marker (red until stage M10, CHT-9), each with how sure the clerk is, who said it and how long ago under the
pointer, and with the map growing the tracking book no longer writes them
out on a page of their own; its field notes page keeps the request form's
button. Their levels are the case notes' own, and the clerk marks them
there, not by hand on the map. With the map growing, the tracking book's
Roads page is not written either (CHG-5). The old ledger (`road_notes`)
is still kept, for the dispatch form's words on a route.

Rules the brief left open, for M5:

- A debrief and the searchers are official reports; a client and a
  tradesperson are hearsay about a road. A client's posting confirms the
  job's own marker.
- "The same thing" is the same words of the same road, unstruck.
- "If they are willing to pay, it counts for a lot" (MRK-2): the job's
  stamped rank is the danger guess at its place.
- What moves is decided by what followed the party home, from
  `road_notes.json`; heading waits for a source that says it.
- The age filter starts at any time, so nothing the clerk knows is hidden
  until they choose; old markers are faint.

**M6, markers from conversation.** With the clerk's map growing, a
debrief writes, after the clerk's own marker, what the party saw on each
stretch of its road it walked (`MapNotes.sightings`): one `road_seen`
event a stretch, the road out and the road home, each with the words a
debrief would use for that stretch alone (`RoadNotes.stretches`), the cell
where that stretch went worst (`MapNotes.stretch_cell`), whether it moves,
and its origin, `party:<id>`, in its facts. The survivors play `saw`. It is
small news (juice 1, size 2, strength 35): told while fresh, remembered
about a week, never a chat opener (under `memory.volunteer_at`, and
`cannot_open`) and never what someone recalls of a friend. The stretch the
debrief told counts as told the clerk (`ClerkKnowledge.note_told`), so
nobody repeats it; the other reaches the desk only by talk. Gossip passes
it on as it passes anything, and since what passes is the event, its
origin goes with it: the origin is copied, never traced back (SRC-2).

Whenever the clerk comes to hold a sighting as told by someone
(`Gossip.clerk_believes`: asked in a chat, or an exchange overheard), it
goes on the map (`MapNotes.heard_in_talk`) as a report from the teller,
by name, with the source `talk` (`RoadNotes.TALK`): hearsay, counted by
the sighting's origin, at the cell where it was seen, ringed three cells
as hearsay is (MRK-9). A member of staff who was there would be `staff`,
an official report (MRK-3); none walk the roads yet. A sighting heard of
late is placed by the day it was seen (`hear_road`'s `seen_on`): it moves
a thing that moves only when it is newer than the marker's last sighting.
An origin first counted from hearsay that later reports officially (the
party's own debrief) counts as the report: a report's weight is a posting,
then an official source, then hearsay (`MapNotes._weight`).

The chat has "Anything on the roads?" under a new Roads heading (`roads`,
cost 1), and "Anything on {road}?" for each road on the next page (`road`,
`road:<road id>`), both only with the map growing. They tell the newest
sighting they remember of it (of any road, for `roads`), seen or heard,
unfaded, that they have not told the clerk, as a rumour line
(`generic.rumour.road_seen.*`, by `stretch` when they were there), with
`{road}` and `{words}` (the words said as a sentence of their own: "We
came home by the barrow road. Wolves in daylight."); with nothing to
tell, `roads.nothing`; someone cold to the clerk declines as they do the
talk. Asked straight, they say what they remember though they might not
pass it on unasked.

Rules the brief left open, for M6:

- The sightings that travel are the parties': each stretch of a road a
  party walked. Townspeople's own sightings wait for stage M8's causes.
- Hearsay is talk in the hall: a party member telling it in a chat is
  hearsay, not a report, since only a debrief is official.
- The rough area of hearsay is the three-cell ring the map already draws
  (`ClerkMap.SPREAD`); the marker sits on the cell it was seen at.
- Each road is its own topic, on the next page, so the first page keeps one
  question for all of them.

**M7, on the road.** With `notice.enabled` (on) and the clerk's map
growing, the debrief looks over the trip for what the party noticed off
its road (`RoadSights.look`, called as the report is built). What is on
the true map (`RoadSights.things`) is, until stage M8, the plot's causes
left open at a place of the region (`PlotWorld.causes` with the slip's
`cause.region_place`): each the size its rank gives
(`notice.size_by_rank`), there from the day it opened to the day it
closed. Since the true map keeps those days, the trip is checked cell by
cell against the true map as it stood on the day each cell was crossed
(FIX-2) without a step of its own each day. A thing is in reach when the
trip passed within `notice.within_cells` (3) of it on a day it was there;
one at the job's own place is the debrief's business, not a sighting.

Each thing in reach is noticed on one roll, seeded by the party and the
thing so nothing else moves, at a chance (`RoadSights.chance`) of
`notice.base` (25), plus `notice.per_size` (10) for its size, less
`notice.per_cell_off` (15) for each cell off the path at its nearest, plus
4, 6 and 3 for each point of the party's pooled Survival, Perception and
Stealth (`notice.per_survival`, `per_perception`, `per_stealth`) and 3 for
each of its Wilderness strength (`notice.per_wilderness`), held between
`notice.least` (2) and `notice.most` (90). A small thing passed at three
cells is a long shot; a big one beside the path, likely (ROD-2).

Whoever back has the best Perception saw it (ties to the lead, then the
order sent). At `notice.clear_at` (1) or better they saw what it was: the
words of the first of the thing's tags in `road_notes.json`'s `seen.clear`
("something big laired up"), and the marker at the thing. Otherwise
`seen.vague` ("something not right"), and the marker where they passed it.
The place named is the region's place nearest where the marker goes. All
of it, with the hint, the clerk's question and the answer, drawn from
`seen`'s lines, goes on the debrief report as `road_sights`.

In the debrief (`data/dialog/debrief.json`), the one who saw it hints at it
after the party's voices (`sight_hint`: "Coming home we saw something off
the road, over by Newton's Barrow."), unasked if they would tell the truth
(`DebriefTalk.tells_true`) and are not reserved (Sociability under
`temperament.low`); otherwise they say it after the answer to "How was the
road?" (ROD-3). Once hinted, the hub asks "What was it you saw over by
{place}?" (`sight_ask_<n>`, once): they answer as clearly as they saw it,
the answer goes in the notes, and `RoadSights.heard` puts it on the map
(`MapNotes.hear_sight`) as a debrief's report from them, `party:<id>`,
seen the day the trip came closest. A marker about a thing (`sight:<thing
id>`, kind `sight`) is named on the map by the nearest place the map
shows. Another party's report of the same thing confirms it (MRK-3); a
clear report moves a marker only guessed at, with its words; and a
reported or confirmed one raises the danger guess a rank over the
terrain's, as a thing that moves does.

Rules the brief left open, for M7:

- The look is at the debrief, over the trip walked, against the true map's
  days, not a step each day. It gives the same answer without the daily
  step, and a party that never comes home tells nothing.
- What the desk already knows does not stop a party noticing it. The party
  does not know what the desk knows, and a second report is what confirms.
- One roll a thing a trip, from its nearest pass, so a long walk beside it
  is not a sure thing.
- The pool is the party sent, who all walked out; the one who tells is
  among those back.
- Honesty and reserve decide whether it is said unasked, as with what a
  party noticed on a plot job (plot P3 brief, 8.5); Perception decides how
  much there is to tell.
- Sightings off the road do not pass in gossip yet, since M6's rumour lines
  are about a road.

**M8, seeding the world.** With `seed.enabled` (on, and only with the
region map), a regular job drawn from the pool does not walk in at once
(`DeskVisits.receive_slips` calls `Seeding.plant`). Its cause goes on the
true map at the job's region place, or at its town place for a job in town
(SEE-2), as a record in `Simulation.seeded`, and how it reaches the desk
is its reporting mode (SEE-3, SEE-4): the quest's own `reporting` where it
has one, `walks_in` for a job in town, otherwise by the kind of its place
(`seed.mode_by_kind`: every peopled kind is `either`), and `noticed` for
anywhere nobody lives.

- `walks_in`: its client walks in after `seed.walk_in_days` (0 to 1).
- `either`: its client walks in after `seed.either_days` (2 to 5), or the
  day after somebody notices it, whichever is first.
- `noticed`: it becomes a job only once somebody notices it, and its client
  walks in the next day.

Somebody notices a cause when a party tells the clerk of it in a debrief
(stage M7's sightings, now of the seeded causes too, `Seeding.noticed`),
or when someone passing sees it: a cause within `seed.passing_cells` (2)
of a way is seen at `seed.passing_base` (3) percent a day, plus
`seed.passing_per_size` (3) for each step of its size, on a draw of its
own (`Seeding.morning`, as the desk opens).

Nobody noticing makes it worse (SEE-6). After `seed.grow_days` (6) it grows
a rank, and its job comes in a rank harder than it was written, held at S.
A cause that must be noticed and never is strikes on its own after
`seed.strike_days` (8 to 16), its client walking in with the aftermath.
`seed.end_percent` (20) of those end on their own first, on a day before
they would strike (SEE-7), and the job goes back to the pool at the next
month's refill. A cause whose client walked in ends once its job is done
with. A cause at a peopled place with a tag of `seed.moving_tags` (the dead,
beasts, armed bands, flying things) sets out from `seed.move_cells` (6)
away, at an angle its seed draws, and comes straight on, a little each
day, to reach the place the day its client walks in (SEE-5): a party that
sees it twice on the way moves its marker.

The pacing rule (SEE-9): as the desk opens, after the day's slips, while
fewer than `seed.work_least` (3) jobs wait in the tray, on the desk or on
the board, one more is drawn from the pool and walks in that day. Every
draw from the pool (`WorldEffects.pick`) weighs a job twice over
(`seed.plot_area_weight`) when its place is within `seed.plot_area_cells`
(6) of a plot job in play or a plot's cause left open, and twice over
(`seed.town_low_weight`) for a job in town at `seed.town_low_rank` (E) or
under. A job whose cause is out there stays out of the pool until it
walks in or ends.

What is on the true map makes the country about it dangerous (REG-5). The
walk's state (`RoadNotes.state`) carries the troubles (`Seeding.troubles`):
the plot's causes left open, the seeded causes until they end, and the
plot's jobs in play at their places, placed there as they appear (SEE-8).
A trip's cell within `seed.danger_cells` (2) of troubles on the day it was
crossed is at least as dangerous as the worst of them less
`seed.danger_less` (1), a rank more for each other one there
(`Seeding.danger_near`), never counting the job's own place.

A party at the wrong place that does not see it (ARR-3) finds whatever the
true map holds nearest where it stopped, within `arrive.found_within_cells`
(2), that day (`Seeding.found`, the trip's `found`). It still counts as a
retreat, named `nav.tiers`' "Found something else"; the way there in the
debrief says the job was not what the client told of (`found_other`); and
the one who saw it says what it was unasked, clearly, with the marker at
the thing (`seen.hint.found`, `seen.detail.found`). Telling it notices it,
and a seeded cause's client comes in the next day.

Ended records are kept `seed.keep_days` (30), longer than any trip, and
then forgotten, but for one that made its job a rank harder: a quest's
rank comes back from its file on a load, and `Seeding.after_load` makes it
harder again.

Rules the brief left open, for M8:

- A cause is the job's own: one cause a job, at the job's place, with the
  job's tags and rank, and the slip comes from the quest's file as before.
  No cause of its own design waits on the data.
- Every peopled place is `either`, and every place nobody lives is
  `noticed`, so the villages bring their own trouble and the wild places
  wait for a party.
- A struck cause stays on the true map until its job is done with, so its
  danger lies about the place while the job waits.
- Only a mover at a peopled place moves: what must be noticed sits at its
  place, where somebody can find it.
- Someone passing is a chance of the world's, not a person; townspeople's
  own sightings in the hall still wait.
- The wrong place's find counts as noticing it, and the party's word is a
  debrief's report: the trip was honest.
- Seasonal weighting of the pool (SEA-3) waits on the seasons' quests.

**M9, custom missions.** With `mission.enabled` (on, and only with the
clerk's map), a request of the guild's own (`Causes`, plot stage P3) can
be aimed at a marker on the clerk's map (`Missions`, CUS-1). The form
(`Causes.form_view`) lists the places from the case notes and the slips as
before, then each marker the map shows that is not struck and not a
client's job, as `marker:<id>`, named by its words and the place the map
shows nearest it (`MapNotes.nearest_place_id`). The request goes to that
place.

- "Go and look" scouts it (CUS-2): they look, report and keep clear, so the
  request stays rank F and only the road is dangerous.
- "Deal with it" is investigate and resolve: whatever is there sets its
  true rank, and its tags are hidden hazards.

What is there (`Missions.trouble_at`) is the true map's, as the request is
written: the nearest seeded cause (M8) within `mission.search_cells` (3) of
the place on the day a party sent today should get there. It is kept on
the request with its rank, tags and clear words, so the quest is built the
same again on a load. The clerk sees an F-rank job and none of its tags
(CUS-4), and a party that meets something beyond it pushes on or turns
back by temperament, as for any hidden hazard. A plot's cause left open at
the place is dealt with as any request at a place from the case notes
deals with one.

When the party is back (`Missions.result`, `Missions.settle`), at the first
debrief, with anyone home to tell it:

- `looked`: the mission's word confirms the marker (`MapNotes.mission_back`,
  as sure as a posting, CUS-5), and the cause counts as noticed, so its
  client comes in the next day.
- `done` (a success at the main tier): the cause ends (`Seeding.resolve`)
  and its client never comes, and the marker is confirmed and struck. At a
  peopled place (`mission.thanks_kinds`), word of thanks comes
  `mission.thanks_days` (3) later, on a draw of its own: at
  `mission.pays_percent` (50) with money for the desk budget by the
  trouble's rank (`mission.pays_by_rank`, 20 copper at F, doubling to 1280
  at S), otherwise thanks and nothing more (CUS-6). It goes in the day's
  log.
- `failed`: the marker is confirmed and the cause noticed. It is still
  there.
- `nothing` (nothing there) or `gone` (it ended before they came): the
  marker is struck.
- `turned_back`: nothing is learned.

The lead tells it at the start of the debrief, from `road_notes.json`'s
`mission` lines.

With missions on, every request of the guild's own counts toward the quota
whatever comes of it (CUS-7, `Missions.counts_anyway`). Its loot is bought
at what it is truly worth, each piece its value at its true wear
(`Missions.appraised`, CUS-3): the loot menu offers "What's it worth, what
I've ticked?" in place of "What do you want for it?", and the price named
is the last word, with nothing to argue (`Bargain.FINAL`). Anyone sent on
one into danger `mission.beyond_ranks` (2) or more above their rank on
file goes in the inquiry record (`mission_beyond`, CUS-8), the clerk not
knowing it. The fee is the request's (`custom.fee_per_day`), from the desk
budget at dispatch.

Rules the brief left open, for M9:

- A mission is a request of the guild's own, so it needs the plots running
  (the plot world). The golden campaigns run without plots and play none.
- What is there is fixed when the request is written. A request nobody is
  sent on is torn up the next morning, so it is never more than a day old.
- Scouting keeps clear: a party sent to look faces the road, not what is
  there.
- Only the seeded causes count as something there. A plot's cause at the
  place is the plot's, as before.
- Thanks come from a peopled place only, and once.
- Escort waits (see the brief's stand-ins).

A patrol (CUS-2) is a third kind on the form, "Patrol it", for a fourth
kind of row: each road the desk has heard of (the tracking book's Roads
page) that is a way on the map, as `road:<id>`. Patrol goes with a road
and a road with patrol, and nothing else. The party walks the road as far
as the place within `mission.patrol_cells` (2) of it farthest from the
guild, short of a way out of the region (`Missions.along`), and meets
whatever the true map holds within those cells of it on the day it should
get there (`Missions.troubles_along`): the worst sets the job's true rank,
and all their tags are hidden hazards. Back at a success at the main tier,
it has put an end to each of them still there (their markers confirmed and
struck), and whatever has raised the road's danger (a plot's threat,
RD-4) is held off for `mission.patrol_days` (14): an entry against it
from today, and one putting it back after (`Missions.calm`). Beaten, each
of them is noticed and its marker confirmed. A quiet road is said to be
quiet. The lead tells it from `road_notes.json`'s `mission.patrol` lines,
with `{road}`.

- A patrol holds off what has raised a road's danger, and never makes a
  road safer than it is: with the map, a road's danger is its country's
  and the troubles near it, and the patrol deals with the troubles.
- The fee is the request's, by the days out to the far place, so a long
  road costs the desk more.

**M10, the map redrawn.** Draft 3 of the requirements (section 19, CHT-1
to CHT-9; MAP-6, MAP-10 to MAP-12; MRK-1 and MRK-10). The clerk's map is
charted from the first day: every cell, place and way shows, the routes
and the walks plan on the whole map, and a debrief adds only its pencil
line (CHT-1 to CHT-3). `nav.follow_by_map` (10) is added to every cell's
follow chance and any landmark sets a lost party right; `route.blank_days`
and `doubt.blank_cell` are gone (CHT-4). The danger guess, the lie of the
land, the jobs and the parties away are drawn on every cell (CHT-5). The
golden masters were recorded again (CHT-7); the balance run is above.

The map is drawn as a regular map (MAP-11, MAP-12) by
`ui/map/map_drawing.gd`: soft washes of each ground's colour blending with
no cell edges, trees, pines, hills and peaks drawn back to front, rivers
that wind, smooth roads with dashed paths and dotted trails, a small
picture for each kind of place and the town of Thornwick on the guild's
cell, the places named in the book's serif beside them and the areas in
spaced capitals across, a double border, and on the opened map and the
form a compass and a scale of two days on foot. The smaller the map, the
less is drawn: the small map on the desk has villages and towns, no names
and no frame. The view gives the town's name and each area's name and
middle (`RoutePlans.map_view`'s `town` and `areas`), never an area's
danger.

The marks (MRK-1, MRK-10, `ui/map/map_marks.gd`) each sit on a small halo
of paper: hearsay a hollow ring with a dashed ring round where it may be;
likely and reported a dot, with a soft wash over where it may be;
confirmed a dot in a stamped square set askew; raised by hand in the
clerk's blue ink; struck with a slanted line; old ones faded and drawn
under the rest; a thing seen moving with its dotted trail and an arrow; a
job posted a bold X; a party away a small blue flag on a staff; the
clerk's note a scrap of paper; a trip in graphite beside the faint plan.
On the desk's small map they are about half size. The plot's facts are
drawn like any other (CHT-9). The opened map's key, "The marks", stands
beside the layer boxes, a line for each kind of mark; under them it would
push the note line onto a second page.

### The dispatch puzzle

`docs/design/dispatch-puzzle-redesign.md` is the design and
`docs/design/dispatch-puzzle-build-brief.md` builds it in stages K0 to K9,
each behind a switch the tests' fixture leaves off. Stage K1 is the
resolver, behind `resolution.puzzle`:

- **Lines.** A quest asks a list of lines (`Puzzle`, `sim/puzzle.gd`). Each
  is a tag at a level from 0 to 6, a rule (`best`, the best member's level;
  `sum`, everyone's added; `everyone`, the lowest), a stake (`time`,
  `reward`, `blood` or `job`), a layer (`travel`, `main` or `return`) and
  how the slip shows it (`full`, `level_hidden` or `blank`). A quest record
  may write its own as `puzzle` and a plot slip as `truth.puzzle`, with
  `party_min` and `party_max`; at least one line stakes the job. Otherwise
  `Puzzle.of` builds the default when asked and writes nothing back: the
  visible tags at the true rank's level, the first for the job and the rest
  for blood; each hidden hazard a `blank` line for blood; with the layers,
  a road hazard in its own layer. The slip asks each default line at the
  level of the client's estimate of the rank (`claimed_rank`), or of the
  true rank once a debrief has told the clerk it (`Puzzle.asked_rank`). A
  line asked at another level than its truth carries it as `asked`; the
  clerk's side (the slip, the dispatch form, what the clerk saw at
  dispatch) reads the lines as asked (`Puzzle.as_asked`), and the party
  meets the truth. The party a quest takes is the block's,
  then the slip's truth's, then `party.min_size` to `party.max_size`, and
  dispatch holds to it.
- **The road.** Navigation still walks the route. The road out and the road
  home each add the road's own tags at its danger rank's level (F 1 to
  B 5), for time, by the best member, as `blank` lines: the slip never
  shows them (`Puzzle.route_lines`). A quest with no road meets every line
  at the work.
- **Cover.** `Cover.of` takes each member's skills for the line's tag at
  their level; someone badly hurt counts 0. A line nobody reaches is a gap,
  `shortfall.gap_levels` (3) short. The dispatch form reads the clerk's
  files (a claim is marked unproven); the resolver reads the truth, so a
  claim is settled on the job.
- **Shortfall.** Each line short rolls once (`Shortfall`), from a seed of
  the party's own, so nothing else's draws move: `percent_per_level`
  (8.33) for each level short, never more than `cap_percent` (25). A
  covered line never rolls. The main roll is still drawn and unused, so the
  main generator moves as it always has.
- **Stakes.** A line that fails costs its stake: Time, `stake.time_days`
  (2) more in that layer; Reward, the fee and loot times
  `stake.reward_factor` (0.5) for each; Blood, one member hurt, or, on a
  gap, badly hurt with `gap_death_percent` (25) of dying; the Job, a Retreat
  at the work, turned back on the road out, the loot lost on the way home
  (a retrieval undone).
- **Tiers.** Every line covered is a Clean success. Another stake failed is
  a Costly success, paid as a clean one times the reward factor for each
  Reward stake failed. The job failed is a Retreat, and any death a
  Disaster, as the brief's 6.3 has it. A road layer's tier is Smooth, Hard
  going, Turned back or the road's disaster the same way. The ids are in
  tuning `puzzle`.
- **What is off.** The fit and the roll, hidden hazard discovery, pressing
  on, pooling, trouble on the way home, road lore and herbs by the road
  (K-6). Navigation, talents, armour and shields, medicine and the healing
  items, and the tutorial week's rails stay: a curated job with every line
  covered comes home clean, and nobody dies in the first week.
- **The screen.** Only what the clerk can read (`PuzzleView`): the slip's
  lines in words ("Heavy combat 3, best, for the job"), with "?" for a
  level the client did not give, and the party it takes; never a `blank`
  line (how the desk learns of one is K5's). The dispatch form shows each
  line covered, short by so many, nobody or "?" for the people at the
  counter, with a gauge. (Since the quest slip's QS5 the form prints only
  the lines, and the gauge stands at the desk behind the job's slip.) A file shows its skills by tag, proven in ink,
  claimed in pencil, unknown as an empty box. No chance and no roll is
  shown anywhere.
- **Rank-ups.** With the puzzle, a rank-up raises the lead skill (the
  highest) to the new rank's level, and each tag its milestone names raises
  the member's best skill for that tag by one, or gives them the tag's
  first skill at 1. What the clerk knows of them does not change.
- **The party's record.** A party keeps `puzzle`: what the clerk saw at
  dispatch (`seen`, its `gauge`) and every line as the truth covered and
  rolled it (`rolled`), which no view shows.
- **Balance.** `--rules puzzle` (`tools/balance_puzzle.gd`) plays parties
  made for the run, a fair one covering every line, a thin one a level
  short on the job's line and a weak one with a gap where the first blood
  line was, and checks them against today's roster
  (`docs/balance/k1-puzzle.md`).

Stage K2 is the items, behind `items.enchant` (which needs the puzzle):

- **An enchantment.** A magical piece may carry `enchant` (`Enchant`,
  `sim/enchant.gd`): the skill it helps (or, for a plot piece, a pair of
  aspects on one of the grid's four spare cells, which helps none), its
  Grant runes (`grants`), its Boost runes (`boost`, 0 to 3) and one mark,
  a maker's mark or a curse. Its runes are worked out from that, never
  stored: the skill's two aspects, a rune a Boost, a rune a Grant, and the
  mark's.
- **The kit on a line.** The armoury lends the kit to the party, one piece
  a member at most, with no carrier. On each line `Cover` tries every way
  of using none or one piece for each of the tag's skills and keeps the
  best: fewest levels short, then the highest level, then the least on
  anyone's word, then the fewest pieces. A grant gives the skill at 1 to
  members who lack it, those with least for the tag first; then the boost
  raises everyone with the skill. Pieces never stack on a skill. The badly
  hurt are helped by nothing.
- **Curses.** Tithe takes from the skill at the pair of its aspects'
  opposites (Soul is its own): a level off a member for each Grant rune,
  then its boost off everyone with it. Unlucky (1 to 3) cuts the loot to half
  and, from level 2, adds to a short line's chance under the cap
  (`items.unlucky`).
  Hunger eats a Boost, or a grant-only piece's Grant, after each job it
  goes on, and the piece breaks at nothing. Dawdle (1 to 3) adds
  `items.dawdle_days` a level to each leg of the road. A levelled curse
  counts at the highest level in the kit. The temple lifts a curse for
  `money.temple_curse` (200), from the armoury ledger, in none of the day.
- **The armoury's price.** Found pieces go at a set price
  (`Enchant.value`): `items.price`'s base, so much a Boost and a Grant,
  more for a maker's mark, half for a curse, then the wear. The debrief
  offers "Keep it for the armoury" at that price or "Sell it yourselves, in
  town"; there is no haggle.
- **Content.** 24 found pieces, one a skill, at rank E to B in their tag's
  loot table, found only on a job of that rank or above; 4 plot pieces on
  the spare cells; and enchantments on 13 of the traders' goods and old
  relics. A cursed relic no longer curses its carrier (R7) with the switch
  on.
- **The screen.** The armoury ledger, the dispatch form's kit and the
  debrief's loot bill show each piece's card ("Shield work. Grants 1."),
  its mark included, at once; with reading on (K3, below), a found piece
  shows it only once it is read. A line the kit helps says which piece
  ("covered, with the rowan wand").

Stage K7 is the day in three segments, behind `calendar.segments` (with
`calendar.slots_per_day` 3; the tests' fixture keeps both off and eight):

- **What spends one.** A day is three segments, morning, afternoon and
  evening, and the three candles on the desk lip are they. Only sending a
  party out burns one (`Segments`, `sim/segments.gd`), and from K3 opening
  a piece under the glass; a quest of the desk's own is listed for when it
  is built. Every other
  stamp is free: interviews and posting, signing, debriefs, trade, the
  rooms' orders, the infirmary, searches, the tracking book's stamps. End
  the day when you like; End Day plays the rest of it out as before. The
  calendar is unchanged, so a save holds nothing new.
- **The screen.** The candles' tooltip names the segment the day is in.
  Only the dispatch form's seal finds the pad dry, once the three are
  burnt; it says "No part of the day is left to send a party out." The
  rack's pad never looks dry while the day is in segments.
- **The tutorial week** is laid over by `data/onboarding/segments.json`
  while the switch is on: its candle words become the day's, T3 is pinned
  on day 2 so day 1 ends after two dispatches with a segment left, and two
  people, not four, are kept at home for the lessons to come. The guard
  counts only what ends in a dispatch and brings a job for someone spare,
  or an applicant when nobody is; the lessons' clock counts the stamps
  pressed. Listening at a table waits for talk to hear (`talk_to_hear`),
  and the quarrel's lesson marks the next line on the sheet when one side
  comes to tell their story first. The words are a draft for David.

Stage K4 is the debrief as beats, behind `debrief.beats` (which needs the
puzzle; it came after K7, as section 17 of the brief orders them, and after
K2):

- **A beat a line.** `Beats.build` (`sim/beats.gd`) makes one beat for each
  line the party met, in layer order, from the party's `rolled` lines: a
  covered line (nothing short), a near miss (short, and its roll passed) or
  a failure. Each is told by the lead in its layer's part, after the road
  and before any treatment, and the report keeps them as `beats`.
- **Whose words.** A line someone tried is told in the words of the skill
  they were counted in (`Cover` now keeps it, `skills`, beside `by`): its
  `covered`, `near_miss` or `failed` line. A covered line that used a piece
  adds `with_item` ("The rowan wand earned its keep."); a failed one adds
  what its stake cost: days, the fee, blood (someone hurt, or not, by the
  harm that landed in that layer) or the job (by where: turned back,
  the end of the job, or what they were bringing home lost). A line nobody
  could try at all, a gap, is told by its tag (`nobody`).
- **Who is named.** Everyone counted on the line, by first name, the lead
  as "I" and last ("Bryn and I"). On a line everyone must meet that came
  up short, only those below its level.
- **A quest's own lines.** A quest record may carry `beat_lines`, `{tag:
  {"covered", "near_miss", "failed"}}`, each a line or a list, which win
  over the skill's for a line someone tried. A gap is told from the shared
  words all the same. A plot slip has none yet.
- **A death first.** The opening says "We lost ..." before the ending, and
  not again after the parts (`told_in_beats`).
- **Honest.** A lead who would lie still tells every beat: the slip shows
  the true lines after the debrief either way. A beat of a hidden hazard at
  the work tells the clerk of it, as an honest lead's part does.
- **The guild card.** When the debrief is stamped, for those who came home:
  each skill counted on a line covered is proven at its true level, by
  `card`; so is each claim the clerk leaned on at dispatch (the record's
  `seen`, on their word alone) where the slip's line came up short. A skill
  already proven at its level is left as it was.
- **The slip as the party found it.** Once a party has reached the work and
  debriefed it, the slip, the dispatch form's cover and what the clerk saw
  at the next dispatch read every line at its true level, the hidden ones
  too, under "As the party found it" (`Beats.as_known`).

Stage K3 is reading at the desk, behind `items.reading` (which needs the
enchantments; it came after K4):

- **Unread.** A magical piece with an `enchant`, found on a job, comes home
  unread (`Reading`, `sim/reading.gd`). The desk knows how many runes the
  glass shows and nothing more: the armoury ledger, the dispatch form's kit
  and the debrief's loot say "Unread. The glass shows 4 runes.", and no
  curse shows until its rune is lit. The traders' goods are not magical, and
  the seller says what each does. An unread piece works in the field all the
  same, good or bad. The armoury's price for one counts each rune the glass
  shows beyond two as a Boost, then the wear (`Reading.unread_price`); once
  read, the price is by the piece as it is now.
- **The glass.** "Read it under the glass" in the ledger opens a piece in
  store (`read_item`, step `open`), which spends a segment of the day, once
  a day for that piece; opening another puts the first away. The glass shows
  the runes as rough shapes in an order of the piece's own, drawn on its
  uid, that is not the rune order, and none of the mark's until every other
  rune left on it is lit.
- **A test.** A measure of a reagent laid on a rune (step `test`) is used
  up: the reagent itself, or a monster part that serves for its aspect,
  cheapest first. The rune lights if its aspect is the reagent's, flares if
  it is one of the two the reagent is opposed to, and otherwise does
  nothing; a Boost, Grant or mark rune does nothing until every domain rune
  left is lit, and then lights to any reagent. Each test puts
  `reading.stress` on the piece by its result. What did nothing and what
  flared on a slot is written on it.
- **Condition.** A piece starts at `reading.segment` (3) for each rune it
  was made with, the mark's included. A test that takes it across a
  segment's end burns out the rune under test for good (`gone`), except the
  test that first lights it; at nothing the piece breaks and is gone. A
  burnt Boost or Grant is one fewer; a burnt domain rune leaves the other
  aspect's double, or plain gear if that cell is spare; a burnt mark rune
  takes a level off the curse, and the last takes the curse. Working a lit
  rune again is how the desk takes off what it does not want.
- **The call.** The sheet lists what the piece could still be
  (`Reading.candidates`): the skills the lit aspects and the slots' notes
  allow, the Boost and Grant counts, and the marks. It never crosses off the
  truth. The call (step `call`) names the whole card: skill, Boost, Grants
  and the mark with its level. Right, the piece is known and its card
  shows; wrong costs `reading.wrong_call` (3) off the condition and burns
  nothing.
- **Arcane on the road.** After a job, the best of the survivors in the tag
  `data/reagents.json`'s `road` names (Arcane) lights runes on the unread
  pieces the party carried: at level 1, a rune on one piece; at 2, a rune on
  two; at 3, two runes on two. No stress and no reagent.
- **Reagents.** Seven in `data/reagents.json`, one for each aspect. The
  hedge mage brings the four common ones and the enchanter Mind's and
  Body's, `stock` (3) of each a visit; Soul's has no seller and is had from
  parts. The stores start with `starting`'s ten measures. Ten monster parts
  in `data/items.json` serve for one (`reagent`). A reagent is never lent as
  kit.
- **Appraisal.** Mirabel will not appraise an unread piece ("That one is
  read under the glass at the desk, not in the circle."); everything else
  she appraises as before, until K8 retires appraisal (`Appraisal`,
  `sim/appraisal.gd`, out of `Simulation`).
- **The screen.** The reading paper (`ui/desk/reading_paper.gd`, since DS5
  the reading kit, `ui/kits/reading_kit.gd`): the
  piece, its condition as a bar of segments, the strip of slots to pick
  from, the tray with the measures in store, the call's rows from the sheet
  (a row with one choice left is filled in), and what the last test did.
  A piece read or broken leaves the mat (the paper went back to the
  ledger; the kit stays up).
- **Saved.** An armoury entry keeps `read`, `gone`, `condition`, `notes`,
  `reading_day` and `known`. An entry without them is unread, untouched and
  whole, so a save needs no step.

Stage K5 is facts, the bestiary and missing lines, behind `interview.facts`
(which needs the puzzle). It is on in the game and off in the tests'
fixture:

- **Facts.** A quest record may carry `facts` (`docs/content/quest.md`):
  the creature, from `data/bestiary/`, how many (`one`, `few`, `pack` or
  `many`), the signs the client gives, the opener once clients stop naming
  creatures (`described`), a creature the client names wrongly, and what
  they say when asked what it looks like (`more`). Plot slips keep theirs
  (P4).
- **The bestiary drives the lines** (`FactsToTags.with_facts`, laid over
  `Puzzle.default_lines`). Each of the creature's tags is a line at the
  creature's level, `pack_adds` higher for a pack or many, never above
  `skills.max_level`, and blank. A creature's tag the quest lacks is added,
  staking `puzzle.other_stake`; a tag the quest had only because of the
  creature the client wrongly named is not a line. The other lines are as
  K1 makes them. The slip and the intake form list none of the creature's
  tags (`FactsToTags.slip_tags`). A quest with facts has no `puzzle` of its
  own.
- **Missing lines.** With the switch on, each blank line the facts call
  for (`FactsToTags.to_write`) is an empty line on the slip and the dispatch
  form, its rule and stake printed and never its tag or level. A hidden
  hazard's blank line and a road's are no line the client told of: they
  are not on the slip, the cover or the gauge, cannot be written on, and
  come after the client's lines, so nothing on the screen tells how many
  there are (K-61). Under an empty line the
  form has a short form: a tag and a level to ring, or none. Ringing both
  writes the line (`write_line`, free, no segment, while the slip is at the
  desk or on the board). The slip takes whatever is written; the cover and
  the gauge count it, and the gauge says how many lines are not written
  (since the quest slip's QS5, its window for the line shows a cream plate).
  The party still meets the truth, and what the clerk saw at dispatch is
  the line as written. After the debrief the slip shows every line as the
  party found it (`Beats.found`).
- **Naming.** Up to `interview.name_creature_until_day` (56) a client opens
  with `client_text`, which may name the creature; after it, with
  `described`. A client may name the wrong creature and describe the right
  one. Where the signs given fit another creature too, the intake offers
  "What does it look like?" (`has_more_signs`), and the client's answer is
  noted on the form.
- **The two books.** The Bestiary and the Book of Perils, books of their
  own in the drawer (K5b, below), as the clerk's copy has them (K5a), the
  Bestiary ending with the rules: the count rule, and the map's (a terrain
  crossed for `region.tag_min_cells` squares off the made roads gives its
  tag from `region.terrain_tags`, at the level of the road's danger, the
  tables K1's roads draw their lines from).
- **Saved.** A quest saves what the clerk wrote as `lines_written` only when
  there is any, so a save needs no step and a quest with none saves as
  before.
- **The content.** David approved the sample (nine creatures and the facts
  of eight quests), and the rest is written, as drafts: 62 creatures, every
  one in the ordinary quests and in The Drive's jobs, and facts for 24
  quests. Each quest with facts asks the level its rank already asked, so
  switching on moves no balance; only q014 changes, where the miller says
  rats and it is a drowned spirit, so the slip loses its Beasts line.
  Look-alikes: ghoul and barrow wight, basilisk and cockatrice, bear and
  owlbear (q035, where the client says owlbear and her son saw a bear),
  wolf and worg. A quest keeps its own lines where the client cannot know
  the creature (a hidden one, as in q005, q023 and q031), where the trouble
  is people (bandits, smugglers, the necromancer, the witch), where there is
  no creature (q016, q020), for the client's own goats (q001), and where the
  bestiary would give away the mystery (q010, q024, q040, q048). The count
  rule: a few is two or three, a pack four or more.
- **The Drive.** Its slips' lines are the plot's, not the bestiary's, so its
  entries are written to the levels most of their jobs ask. Some ask more,
  because the plot has made things worse: Ned Gallow's ogres, the wolves at
  Gothda's Rest, the manticore in the high pass, the night in Huge Covert,
  the trolls gone from the bridge and at Farmer's Joy, and the dragon on the
  Wastes. Some ask less: the rats in Mill Lane, Ada Wick's cockatrices, the
  boar in the drying meadow, the dogs on the river wall and the foxes under
  the bed.

Stage K5a, the two books' records, rules and filling in, is behind
`books.learning` (which needs the facts), on in the game and off in the
tests' fixture. The brief's section 10.8 has it as built, and decisions
K-43 to K-51:

- **The records.** Each creature has its kind, rarity, folk names, signs
  (ids into `data/bestiary/signs.json`), where it lives (kinds of place
  from the map), what it calls for by force and, for some, by bargain,
  each line with its counting and stake, its usual group, look-alikes,
  parts and lore. A peril has where it is found, how far it runs and its
  salvage. `GameData.validate()` checks both books (`Books.validate`).
- **The rules.** A pack or many adds to each line, less what the
  creature's usual group already brings; a peril adds by how far it runs;
  a creature and a peril on one tag make one line, the higher plus one.
  With the switch on, each line counts and stakes as the entry says.
- **What the clerk knows** (`books_known`, saved under its own name once
  there is anything). A common entry is printed whole; an uncommon one its
  name, kind, where it lives, three signs and which tags it calls for, at
  "?"; a rare one its name and hearsay. Each thing learned keeps its day
  and where it came from.
- **Filling in** (`BookLearning`). Only once a debrief confirms the job's
  creature or peril: the debrief writes the levels and two signs; the
  client the folk name they used and how many; a job done with every line
  covered the look-alikes and parts; a part brought home its line. A rare
  entry is an uncommon copy after one debrief and complete after two. A
  trader's part writes its line and a sign. Magister Quell sells a copied
  page while he is at the desk (`buy_page`, a stamp, from the desk budget:
  20, 60 or 150 copper by rarity; a rare page from Senior clerk).
- **Day 56.** Up to `interview.name_creature_until_day`, the month's pool
  takes only ordinary jobs whose creature and peril are common.
- **The view** (`BookViews`). Both books as the clerk's copy has them, in
  order of name: print for what was printed, the clerk's hand with the day
  and source for what was learned, a blank for the rest, and the indexes of
  names, signs and (the perils) places. Built once and kept until what
  they show changes, since they are most of what a view costs. The two
  books at the desk show them (K5b, below).
- **The content.** 90 creatures (the 62 built and 28 more) and 30 perils,
  as drafts, each with lore and its parts or salvage. Eleven quests' facts
  name a peril, at the level the quest's rank asks; four perils were
  fitted to their quests. A quest's peril counts only with the switch on.

Stage K5b puts the two books on screen. They show with the facts on, so in
the game now, each entry printed by its rarity with `books.learning` on.
The brief's section 10.9 has it as built, and decisions K-52 to K-55:

- **In the drawer.** The Bestiary (tanned hide, raised bands) and the Book
  of Perils (black, brass corners) stand after the three ledgers in the
  drawer under the desk, the same size as each other; each opens on the
  desk top, and putting it down goes back under the desk. The books in the
  drawer are a little narrower than before, and the cash box and the pouch
  stand further along, so five fit.
- **A book** (`ClerkBook`). Facing pages: the title and contents, then a
  page for each entry in order of name with an empty plate at the top, its
  name, and its rows, print for what was printed, the clerk's hand with the
  day and where from for what was learned, a ruled blank for the rest; then
  the indexes, every line a link, and the Bestiary's rules. Letter tabs
  down the right margin turn to a letter's first page.
- **Ribbons.** Two in each book's top margin. Click one not in the book to
  lay it in at the pages shown, one in the book to turn to its pages, one in
  the pages shown to take it out. The layout record keeps where they lie
  (`ribbons`), saved with the game.
- **Beside the form.** "Look it up in" under the dispatch form's lines
  opens either book beside the form, over the counter and a little smaller;
  it stays open while the form is written on. Its name again, Esc, or
  putting the form away puts it down.
- **The Collegium's page.** With the books learning, while Magister Quell
  is in town, an entry the copy does not show in full ends with a line to
  buy his copy of the page (`buy_page`), or why it cannot be bought now.

Stage K6 is what the clerk knows, behind `sheet.knowledge` (which needs the
puzzle). It is on in the game and off in the tests' fixture
(`SheetKnowledge`, `sim/sheet_knowledge.gd`):

- **Stones read attributes.** A stone (`data/stones.json`) writes each
  attribute it reads to the file, with the day and the stone, and proves no
  skill. The plain stone reads the six as a sign-up is stamped; the starting
  roster has its reading from day 1. The grey stone, hired from the
  Collegium for 20 copper, and the guild lodestone, free from Senior clerk,
  read someone in town again (`read_stone`, from the file's orders, a stamp
  and no segment).
- **Odd readings.** A sheet's `odd_reading` names the attributes a stone
  gives words for, not a number, written in the clerk's hand. Isaura Vell's
  and Nessa Pryce's Charisma and Bram Oxley's Wisdom read odd, as drafts.
- **The bout.** As a sign-up is stamped, the yard master proves each Heavy
  combat skill at its true level, by `bout`, and reports to the desk what
  was seen. No segment, no fee.
- **Trials.** The Send to chit lists each skill not yet proven, claims
  first. A trial takes the skill's room (`data/trials.json`, by tag), run by
  its keeper, one of its bookings, `trials.fee` (10) from the desk and
  `trials.days` (1); they may refuse. The night it ends the skill is proven
  at its true level, by `trial`, and the keeper reports. The attribute tests
  stay as they are.
- **The file** shows the attributes as read, and beside each proven skill
  the day and the way ("day 1, the bout").
- **Saved.** `attribute_knowledge` and `trial` save only when not empty, so
  a save needs no step.
- **The random player** sends someone to a trial every fourth day when the
  desk holds 40 copper, and now and then reads someone again with a stone.
- **The golden masters** were recorded again with it on. The first
  everyday campaign sends two people to trials and reads one again with a
  stone; the desk seldom holds more.

Stage K8 is the rooms that run themselves, behind `rooms.automatic`. Its
switch is on in the game and off in the tests' fixture; `Golden.SETTINGS`
turns it on and `Golden.old_save_settings` takes it off again (`Infirmary`,
`sim/infirmary.gd`; `SkillTraining`, `sim/skill_training.gd`):

- **She sees to them herself.** In the infirmary's morning round
  (`Infirmary.round`, moved out of Simulation unchanged), anyone in town
  with a wound, sickness or fatigue on file that heals and that nothing
  treats yet is looked over (her assessment, on the file) and given the
  first of its treatments `data/treatments.json` marks `automatic`: bed
  rest, or care where rest does nothing. No order, no fee, no stamp, and
  nobody refuses. In a bed if one is free, the bed paid by the night as
  before; at home at `infirmary.home_rest_percent` of what it saves if not.
  A hurt nobody has filed is left to them, and walk-ins come in as before.
- **The temple.** `temple_heal(adventurer_id)`, at the counter: the desk
  pays `money.temple_heal` (30) and each hurt on file that heals takes half
  the days it has left, rounded up, once each. The infirmary's view lists
  who the temple could be sent for (`temple_heal`), and why not.
- **Sent out hurt.** Someone hurt, not badly, counts `cover.hurt_penalty`
  (1) lower in every skill. The job counts the truth; the dispatch form
  counts what is on file and names them under the gauge (since the quest
  slip's QS4 and QS5, the job's slip writes them in its party, "Bryn
  Ashdown, hurt", and the gauge at the desk counts them lower).
- **Training.** `train(adventurer_id, skill_id)` is free: no stamp, fee or
  booking. They go to the room for the skill's tag (`data/trials.json`, as
  K6's trials), run by its keeper, for `training.days_per_level` (5), and
  may refuse. The night it ends the skill rises a level, in class or out,
  and is proven by `training` (one already at the top is proven where it
  is); the keeper reports. Someone gone by then has
  nothing filed. `train_options` lists each skill with its level as the
  file has it; the file shows the training under way (`skill_training`).
- **Retired orders.** With the switch on the assessment, and any treatment
  marked `automatic` or `retired` (the old temple and surgery), are refused
  as orders, as is training at a focus (`send_to_room` "train"). Mirabel
  appraises only a plot's evidence and an old working with no enchantment
  (`Appraisal.still_appraised`). Wardwork, a fitted limb, sitting with
  someone, the fitness slip ("send them out early"), the readings and the
  exams stay.
- **Saved.** A training under way saves as `skill_training` only when there
  is one, so a save needs no step.
- **The random player** sends someone to train every fourth day and now
  and then sends someone to the temple, with the switch on.
- **The screen** reads only the views. Sister Thole's order book has her
  note at its head (the view's `note`) in place of the assessment order,
  offers no order for a treatment she gives or the temple replaces (the
  view marks them not `enabled`), and on each card the temple order, sealed
  ("PAID"), or in faint ink why the temple cannot be sent for. The bedside
  tags offer Temple in place of Assess and Treat. The Send to chit has "Or
  training, to raise a skill a level" (`train_options`) in place of
  training at a focus (`training_options` is empty with the switch on), and
  its seal calls `train`. The file says what they are training. The
  appraisal order gives the armoury row's `no_appraisal` and keeps its seal
  box shut.
- **The tutorial week** is laid over by `data/onboarding/automatic_rooms.json`
  (draft) while the switch is on, after `segments.json` when the day is in
  segments too (`Onboarding.content_of` lays each overlay whose switch is on
  in turn, and `Onboarding.validate` checks the week as each lays it and as
  both do). Sister Thole's two lessons become "Go to the Infirmary", where
  she says she sees to the hurt herself, and a look at the card of the
  guide's late party's hurt in her order book, where the temple order is
  (the screen notices the book opened, `order_book`). Sending for the
  temple ends that lesson too, but it is not asked for, as the desk may be
  short of the fee (followed by marks alone, it has 25 copper on day 5). The training lesson is done by `train` on
  the chit, and comes after the exam lesson, as training keeps someone away
  some days and the exam's candidate is the one person a lesson needs then.
  Mirabel's appraisal lesson is retired: nothing the week brings is hers to
  appraise. A lesson an overlay marks `retired` does not load. None of the
  four asks for a stamp. The tutorial clerk trains a skill, and sends for
  the temple when the card offers it. `tests/test_onboarding_automatic_rooms.gd`
  plays the week with the switch on.
- **The golden master** was recorded again with the switch on: the random
  player's campaigns end day 56 with 16, 19 and 19 alive, against 19, 18
  and 18. The year at scale was not: it is recorded again once a build
  plan, with the plan's last pull request.
- **Tests of the orders it retires** (`test_stamping.gd`'s assessment
  order, `test_fix_p.gd`'s bedside treatment order) play on the tests'
  fixture, where the switch is off; `test_fix_p.gd` also opens the temple
  at a bedside in the game as it is.

Stage K9 is something on their mind, behind `dialog.minds`. It is off in
the game and in the tests' fixture while David reads the sample
(`Minds`, `sim/minds.gd`):

- **From an event.** Each morning, for each person in town and free to come
  to the desk, the candidates are their memories learned since the clerk
  last talked with them (a chat in the hall or one of these scenes) and
  within `minds.wait_days` (3), of a kind in `data/minds/kinds.json`: its
  event types, the part their memory plays, the facts that must fit, and
  for a kind about someone else, how much they must like them. Five kinds,
  by weight: a friend lost (`died` or `marked_dead`, 50), a job gone wrong
  (`quest_returned` short of a clean success, 40), a friend hurt (30), a
  falling-out (20) and a bad night at dice (10).
- **One a day across the hall.** The weightiest candidate with a scene that
  can be played comes to the counter, marked "Something on their mind"
  (ties go to the bigger event, then the stronger memory). Nobody has more
  than one thing on their mind a day. A scene not heard by
  closing is put away and may come back the next morning, while it waits.
- **A scene** (`data/minds/<kind>.json`) is played at the desk through the
  story dialog: two or three lines of theirs, the clerk's prompt, then two
  or three choices, each with a reply and small effects. A scene with
  `who` is that person's own and is chosen before the shared ones. Its
  blanks are `{name}`, `{other}`, `{quest}`, `{tag}`, and in a confession
  `{skill}`, in a lead `{road}` and `{words}`; a scene whose blanks cannot
  all be filled is not played.
- **Every choice leads somewhere.** A request asks for a promise (the kind's
  `request.promise`): accepted, the clerk makes it; refused, nothing;
  put off, it comes back once after `minds.wait_days`, without the choice
  to put it off again. A confession owns up to the skill they claimed
  furthest above what they have (for a job, one of its tags'), and the
  file takes it, thanked or rebuked, as claimed at the true level, by
  `confession`. A lead tells of something they saw on a road the clerk has
  not heard of; noted or pressed, it goes on the map as hearsay from them,
  and waved off, it does not.
- **D2's opener is off** with the switch on: nobody opens a chat with a
  memory, and the hall's "Something on their mind" is only for these.
- **Saved.** `mind_scene`, `mind_mark` and `mind_later` save only when set,
  so a save needs no step.
- **The random player** answers these scenes as it answers any story.

Stage K10 is alchemy, behind `items.alchemy` (which needs reading at the
desk), on in the game and off in the tests' fixture. Its simulation, its
kit and redesign 20.3's healing recipes are built (`Alchemy`,
`sim/alchemy.gd`; brief 15.1 to 15.3):

- **Materials.** The eighteen hides, monster parts, salvage and herbs a
  party brings home, and the herbs picked on the road, carry an `aspect`
  and `dry` in `data/items.json` (drafts). Where one also serves under the
  glass (`reagent`), the two agree, and so does any book's part or salvage
  line that names it. Troll blood is Body; crayfish shell, found on jobs
  for beasts, is the dry Water one.
- **Processes** (`data/processes.json`): grind (the mortar, one dry
  material, powder), steep (the kettle, one material, tincture), distil
  (the still, two of one aspect, essence) and burn (the crucible, one
  material, ash). Each takes its materials from the stores and puts one
  measure of its form, of their aspect, into the bench's stocks
  (`alchemy_stocks`, form to aspect to count).
- **Recipes** (`data/recipes.json`): an item and the stocks it needs, each a
  form and an aspect, `opposite` for its own aspect's opposite (Soul's is
  Soul), or none for any (the one with most left). A recipe never names a
  material. A common reagent is its aspect's powder, an uncommon one its
  essence, and grave wax, the rare one, Soul's essence and Soul's ash.
  Field dressings, the healing draught, restorative tea, the antivenom,
  the antidote and purging salts, holy water and fire oil follow redesign
  20.3. What is made goes on the desk, as a thing bought does, and is
  worth what its materials cost at the least and a quarter on top
  (`items.alchemy_worth_percent`), the reagents' prices included. With
  the bench off, each keeps its old worth (`value_without`).
- **The action** is `use_bench(step, args)`: `process` with the process and
  the materials' uids, or `make` with the recipe. No stamp, no segment and
  no roll; nothing fails or spoils.
- **Under the glass.** With the bench on, a part no longer serves as a
  measure by itself (`Reading.measures`): the bench makes the reagent.
- **Saved.** The stocks save under their own name once there are any, so a
  save needs no step.
- **The alchemy kit** (`ui/kits/alchemy_kit.gd`), at the lever's Alchemy
  stop, shows `Simulation.bench_view()`: the four tools on a bench board
  over the hatch, each with places for what it takes and a dish of what it
  has made, a heap for each aspect; the rack, a jar for each recipe as full
  as the stores hold of it, seven to a shelf; and a tray of the materials in the
  stores. Drag a material to a tool, or click it in the tray and then the
  tool; click a material in a tool to take it out; click a full tool to
  work it, and a jar to make what it holds. An empty tool turns the book of
  enchantments to its process, and a jar the stocks do not answer to its
  recipe. What lies in the tools stays while the kit is down.
- **The book of enchantments** prints an Alchemy section with the bench on,
  after the reagents, with its tab: each process with its tool, what goes
  in and what comes out, then the recipes. The materials index waits
  (K-63).
- **The random player** works the bench on about one day in three.

**The desk** (`docs/design/desk-build-brief.md`, stages DS1 to DS7; the
brief's sections 6.1, 7.1, 8.1, 9.1, 10.1 and 11.1 have them as built). This
replaces what the entries above say about the lip of the desk, the desk top,
the books in the drawer, the dispatch form opening at the counter at once,
the waiting form and "Look it up in" beside the form; those entries are kept
as the record of what was decided then.

- **One view.** The hall takes the top 648 rows of the picture and the
  desk the bottom 432, seen from above. The lip and the desk top are gone:
  what lay on either lies on the desk, in sight from the hall. The down
  arrow goes straight under the desk: the desk slides up until its front
  edge becomes the cupboard's underside, along the top of the view under
  it.
- **Where things land.** Goods from a bill and loot from a debrief land in
  the back band, from the bookends rightward, one place each; with the band
  full they pile at its right end and push their neighbours aside.
- **Props move.** Every prop is a piece of the desk's motion (DS1): it
  casts a shadow, is drawn 6 pixels higher while held, keeps the speed of
  its drag when let go, and stops against the trays, the spike, the map,
  the bookends, the candles and the rack. Pushed over the front edge it
  falls to the floor under the desk; clicked there, it comes back to the
  back band. None of this reaches the simulation: to it a thing on the
  floor or in the drawer is still at the desk.
- **Files rest on the desk.** **File** still opens a file at once. Put down
  at the desk, outside a talk, it rests closed as its folder with the sheet
  card on its front, and its place on the shelf is faint; a click lifts it
  again. The desk keeps four, and a fifth sends the oldest back to the
  shelf.
- **Candlelight.** In the evening the hall is washed warm and the props'
  shadows lengthen away from the candles.
- **Under the desk.** The bestiary and the book of perils stand in the
  bookends on the desk. The drawer keeps the three ledgers and, after them,
  the stored loot: a thing put there is out of the way and out of the
  crate, and still at the desk to the guild's books. The shelf of kits
  (the reading kit, the book of enchantments and the alchemy kit) and the
  stockroom of reagents stand at the right; the crate stands beside the
  drawer; the floor is along the bottom.
- **The bell** rings only when the clerk is away from the desk and from
  under it (DB-7).
- **Leaning in** is part of the desk view, not a move to another view.
  The hall slides up to a strip of its bottom 108 art rows and the desk
  spreads over the 252 below, in 0.4 seconds each way along the same
  curve. Each thing keeps its place on the desk: leaned in, the places are
  spread down the deeper desk (seven quarters as far from the back edge,
  on the art grid) and the pictures are not scaled. Nothing on the desk can
  be taken or moved while leaned in. The strip still takes clicks: whoever
  is clicked there has their tags opened once the view has levelled (DB-6).
- **The map unfolds on the desk.** The map's sheet is 248 art rows tall, to
  fit the leaned-in desk, with the map as large as fits beside its column
  of layers, and the sheet's heading over that column. It lies flat over
  the middle of the desk, clear of the candles and the stamp rack, and is
  not dragged about: a click on the sheet itself folds it, as Esc does
  before anything else, and as a click off it does.
- **The lever** stands at the desk's right end, a fixture: Alchemy at the
  top, Reading, Desk at the bottom, with D, R and A engraved. A drag, a
  click on a stop or the key moves it, 0.12 seconds a notch, with a clunk.
  The keys work at the desk, level or leaned in, while no paper is open
  over the screen and nothing is typed. A stop whose switch is off is
  pinned (Reading without `items.reading` and the enchantments, Alchemy
  without `items.alchemy`, the bench of K10; `Simulation.kits_view()`
  says which are free): the handle stops 8 art
  pixels short, the hover says why, and so does the clerk. A key pressed
  while the lever is busy waits, and only the last one counts.
- **The hatch** lies in the middle of the desk, a panel of its boards in a
  brass ring. Before it opens, everything over it, props and resting
  papers, is pushed to the nearer side by the desk's motion, never onto the
  map or off the desk; while open it is a fixture.
- **The kits** rise through the open hatch as clear layers over the
  leaned-in desk. The book of enchantments' place is a kit of its own,
  with the book lying closed in it (DS7), up with either kit, so it stays
  up from one to the other. The alchemy kit is K10's bench. Leaving the desk with a kit up
  puts everything away at once; Esc, a click in the strip, and the map all
  send the lever to Desk first. With a kit up, a click on the desk beside it
  does nothing.
- **The reading kit** replaces the reading paper. A piece is laid on the
  mat (from the hand, from the desk, or from the armoury ledger) and not
  opened until the glass is swung over it, the one click that spends a
  part of the day. A jar dragged onto a rune, or a rune and then a jar,
  tests it. The rune sheet is a small paper fixed in the kit (kind
  `runes`, 180 by 186 art pixels). The kit keeps the piece and the rune
  picked while it is down; the simulation keeps the reading itself.
- **The folders' places** on the desk moved 90 pixels left to clear the
  lever in DS5, and in DS6 to the party row's four places, two each side
  of the workspace in the middle.
- **The books beside a talk.** In the talk view at the desk, the bestiary
  and the book of perils lie closed along the bottom edge, clear of the
  papers on the right half. A click opens one beside the papers, a little
  smaller; a click on it again, or Esc, closes it, and opening the other
  closes the first. The dispatch form's "Look it up in" row is gone.
- **Dispatch starts at the desk.** **Dispatch** on a slip lays the job's
  slip in the workspace in the middle of the desk, a paper of its own kind
  (`job`, 90 by 140 art pixels, 130 by 240 leaned in over since the quest
  slip's QS4; `DeskSlip`, `ui/desk/desk_slip.gd`): the
  title and rating, and with the dispatch puzzle on the lines, each with
  its cover mark, the short form under a line not yet written, and the
  gauge along its foot on every page (since the quest slip's QS5 the cover
  marks and the gauge are off the slip, and the gauge stands behind it at
  the desk); then the party and the kit, a pick
  for each chartered party, **Put it back** and **Call them over**. It
  replaces the waiting form, which now
  waits only for a search order. A request said yes to, with the one who
  asked already named, still goes straight to the counter.
- **The party row.** Two places each side of the slip. A folder let go near
  a place joins the party there and snaps into it; a folder the desk's
  motion only nudges there does not (rule 3), and one dragged away leaves.
  Called over from the roster or from their tags, someone's folder takes
  the first free place, nearest the slip first; sent back, their file goes
  back on the shelf. The row's folders stay while others resting on the
  desk give way to the four kept.
- **The kit on the slip.** With the party kit on, a piece on the desk, or a
  line of the armoury ledger dragged out as a card, let go on the slip is
  ticked for the party and stays there, one piece for each person in the
  row at most; let go off the slip it is unticked, and a card is gone.
  Ticks on the dispatch form come back to the slip, and the slip's ticks
  fill the form when the row is called over.
- **Call them over** brings the row to the counter, in the row's order,
  with the form filled; with nobody in the row, the clerk goes to the
  counter alone, to the roster, so a party can still be put together
  without leaving it (the play fault David found). After the seal the folders go back on the shelf,
  the cards go, and the slip is clipped in the tracking book as before.
- **Results land on the desk.** A posting's slip lands in the back band and
  lies loose; dragged into the slip tray it goes in it. The tray keeps
  only the slips laid in it. A new file's folder lies on the desk until the
  day ends.
- **The book of enchantments** (DS7; `docs/design/enchantments-book-requirements.md`)
  lies closed in its place in the kit and opens over the kit's left, at
  0.86, clear of the rune sheet (`ClerkBook` with the book
  `enchantments`). Its sections run in the order a reading goes, each
  from a new page: aspects, runes, skills, what a piece does, curses,
  reading and reagents, then the indexes. Section tabs stand down its
  edge. A rune row draws the rune as the glass does (`ui/art/runes.gd`),
  and the tables (the aspects, the grid, the mirror, the road, the ring)
  run on over a page. A click on a lit rune in the glass, or on a skill,
  a count or a mark on the rune sheet, turns it to that line, opening it
  if it is closed. A click on anything but a paper, Esc, or the kit going
  down puts it back, and it opens again where it was left. Nothing in it
  is ever wrong: everything is printed from the start but the four spare
  cells of the grid and the makers' marks, which the clerk writes in when
  a piece is called right (`EnchantmentsBook.read()`), kept in
  `books_known["enchantments"]`. Every number comes from tuning or the
  data. The book is read through `Simulation.enchantments_view()`, not
  `view()`. Its words are `data/reports/enchantments_book.json`, drafts
  for David. The alchemy section comes with the bench (K10); the
  materials index still waits.
- **Not yet.** The rule that at most two papers are lifted at once comes
  with a later stage.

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
  `excuse`, `goodbye`, `not_today`, `aside`, `wont_go` (refusing a job
  for a `reason`: `grudge`, `never_split` or `grieving`, with `{person}`),
  `rumour` (passing news on: see "Writing a rumour line"), `shifty` (the
  aside after a lie the clerk reads, from the clerk's first promotion), or
  `fragment` (gossip overheard in the hall, with `dialog.fragments`: one
  line of narration with no topic, by `caught`, with `{name}` the teller,
  `{listener}`, `{about}` and `{quest}`; never a spoken line), or `reply`
  (what they say back when the clerk acknowledges what was on their mind,
  with `dialog.one_thing`: no topic, by valence and approach; plain and
  short, since everyone shares them), `fact` (the plain sentence that says
  what happened, in `data/facts/`, with `dialog.stances`), `stance` (how
  they take it, topic the stance: see `docs/content/stance.md`; a cast
  member's own on their sheet, everyone else's by `voice`) or `link` (the
  earlier job they tie it to, topic `person` or `job`, with `{earlier}`),
  or `plain` (asked again about a job, a person or work with nothing new
  since, with `dialog.long_gaps`: topic `quest`, `person` or `work`, by
  `voice`, with `{person}` or `{quest}`; short and plain, since everyone
  shares them).
- `topic`, for answers and declines: `keeping`, `yourself`,
  `yourself.reminder`, `yourself.nothing`, `work.seek`, `work.avoid`,
  `work.dread`, `work.open`, `work.none` (asked what to keep them off,
  with nothing they will say), `follow.none` (a follow-up with nothing
  more behind it, dialog D3), `work.with`, `work.not_with`, `quest`,
  `quest.incident`, `person`, `person.shared`, `person.relation`, `mediate`,
  `promise` (their reply to a promise, by `promise_kind`), `talk.nothing`
  (no news to pass on), `dodge.backstory`, `dodge.relationship`,
  `dodge.condition` (changing the subject rather than answer), and
  `contradiction.owned`, `contradiction.held` (a lie of theirs put to them,
  with `{about}`: the job, "you and {person}", or "it").
- `approach` limits a line to some approaches; leave it out for all.
- `when`: conditions, all of which must hold. About a memory: `valence_at_least`,
  `valence_at_most`, `strength_at_least`, `faded`, `tier`, `tag`, `role` (their
  part), `event_type`, `incident`, `days_since_at_most`,
  `clerk_posted_below_true`, `where` (the event's `where` fact, such as
  `infirmary`, `exam`, `town` or `desk`; `quest` for an event on a job that
  has none). About someone: `person`, `feeling_at_least`,
  `feeling_at_most`. About themselves: `morale_band`, `condition`,
  `trust_at_least`, `liking_at_least`, `patience_band`. About a fact:
  `fact_kind`, `told_before`. About what they are to the person asked about:
  `kind`, `romance`, `holds_grudge`, `feud`, `mentor_of`, `pupil_of`, `kin`,
  `romance_guarded`, `romance_denied` (a lie); about patching things up: `worked`; about a refusal:
  `reason`; about a promise just made: `promise_kind`; about a fragment of
  gossip: `caught` (`name`, `job`, `clerk` or `nothing`: what the clerk
  catches of it); about who is speaking: `voice` (the voice type a shared
  stance or link line is for); about news, for a fact line: `about_self`,
  `first_hand`.
- Placeholders: `{name}` (theirs), `{quest}`, `{person}`, `{tier}`,
  `{outcome}` (how a job ended, in words: "with the job done", from the
  event's `tier_words`; say this rather than `{tier}`), `{listener}` (in a
  fragment),
  `{days_ago}`, `{share}`, `{condition}`, `{place}`, `{fact}`, `{tag}`, `{item}`,
  `{until}` (the day a promise runs to), `{title}` (the exam an event happened
  in, or the clerk's new rank), `{earlier}` (in a link, the earlier job's
  title). For something done in town, `{place}` is the
  place's name ("the Barley Mow"), `{person}` may be a townsperson, and
  `{fact}` is the activity a new taste is for.
- `aside` is shown in brackets after the line. Never italics: those are kept
  for caught lies.
- `draft: true` marks a line waiting for review. Drafts are counted (F3), not failed.
- `repeatable: true` keeps a line on the short gap below when long gaps
  are on: for a line said often by design. Greetings, goodbyes, excuses,
  "not today", plain lines and fact sentences are repeatable already.

The most specific line that fits wins: one point per condition, two for
being their own, one for naming the approach. Nobody says the same line
(or variant) to the clerk twice within `talk.repeat_days`. With
`dialog.long_gaps`, a character's own line, and any stance or link line, is
spent longer once heard: `talk.spent_days`, doubling with each hearing up to
`talk.spent_max_days` (see stage D5 below). The voice fields
already on a sheet are lines too: `greetings`, `goodbyes`, `voice.keeping`
(healthy, steady or high), `keeping_low`, `hurt`, `badly_hurt`, and
`ask_work` (as `work.seek`).

The game checks every line on start, and `test_lines.gd` fails on an unknown
kind, topic, approach, condition or placeholder, conditions that contradict,
italics, or a gap in the fallbacks: `generic.json` must have a line for every
topic and valence band, an opener for every event someone can remember, and
a rumour for every tellable event.

### Writing a rumour line

A rumour is someone passing news on: to the clerk ("What's the talk?", or
asked about someone they only heard of), or to someone at their table, as
`{rumour}` in a `gossip` exchange (`data/lines/exchanges.json`). Its lines
are of kind `rumour`, with no topic, in `generic.json` or a sheet's `lines`:

```json
{"id": "generic.rumour.hurt.heard_blamed", "kind": "rumour",
 "when": [{"event_type": "hurt"}, {"first_hand": false}, {"blamed": true}],
 "text": ["{source} says {about} got hurt because {blamed} wouldn't turn back."]}
```

- Conditions of their own: `first_hand` (they were there), `drifted` (their
  version has changed in the telling), `about_self` (the news is about
  them), `blamed` (someone is blamed) and `source_tied` (they had it from a
  townsperson whose tie to them has `called`, so `{source}` is "my
  mother"). The memory conditions work too:
  `event_type`, `valence_at_least` and `valence_at_most`, `role` (their part,
  or `heard_of` for news they were told), `tier`, `where`, `days_since_at_most`.
- Placeholders of their own: `{about}` (whom it is about, not the speaker),
  `{source}` (whom they had it from: their name, or the tie's `called`), `{blamed}`, and `{reason}` (the words
  for a soft reason, from the `talk` topic in `data/talk/topics.json`).
- A rumour line is filled only from the event as the speaker believes it, so
  it can say something untrue. Write it so that it may be: "The way {source}
  tells it" rather than "It's true that". Never word a hidden fact.
- `generic.json` needs a rumour for every tellable event type, told by each
  part that remembers it and by someone who heard of it (`first_hand`
  false), in each valence band; `test_lines.gd` names any gap.

## Adding content

`docs/content/` has a blank record and a field list for each kind of content
(a quest, a place, a townsperson, an adventurer, a member of staff, an event
type) and a short how-to. The rule throughout: code never names a person, a place or a
quest. Anything one of them needs is a field, a flag or a reaction on a
record, and `tests/test_no_content_ids.gd` keeps it so; the few conditions
and the like that the rules rely on are listed in `sim/content_hooks.gd`.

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
| `voice` | `keeping`, `keeping_low`, `hurt`, `success`, `failure`, `ask_work`, `refused` (their reply to a no), and optionally `wont_go` (refusing a job for the old reasons; a grudge, a spouse or grief use `wont_go` lines in `lines`), `will_go` (saying yes to a job offered at the counter), `route_shorter` and `route_safer` (arguing at the counter for the party's own route, quicker or keeping to the roads, regional map M2), `ask_with` and `ask_not_with` (asking to go out with someone, or not to, with `{person}`), `promised` (their reply to a promise), and `farewell_loyalty`, `farewell_grief`, `farewell_follows`, `farewell_retired`, `farewell_stay`, `farewell_go` and `farewell_parting` (saying goodbye). Anyone's are in `adventurers.json` |
| `sign_up` | `patience` (optional), and the lines for the sign-up desk: `pitch`, `experience`, `motivation`, `limits` (all required), `react_class_same`, `react_class_other`, `react_rank_same`, `react_rank_above`, `react_rank_below`, `explained`, `signed`, `turned_away`, `leave` |
| `reactions` | Event name -> `{"loyalty", "morale", "trust", "liking", "once"}`. See `Reactions.EVENTS`. `paired_with:<id>` names someone. What the clerk decides moves trust; what the guild does moves loyalty |
| `dreads`, `masks_morale`, `never_refuses` | Tags they dread, whether they hide low spirits, whether they ever refuse a job |
| `seeks`, `avoids` | Tags of work they look for, and would rather not do |
| `downtime` | Optional: `{"likes": [...], "avoids": [...]}`, activity ids from `data/town/activities.json`: how they like to spend free time in town, and what they would rather not. Each leans its weight by `town.taste_lean`; a new taste may join them in play |
| `trust`, `liking` | Optional: where their bond with the clerk starts (otherwise `bond.trust_start`, and `bond.liking_start` nudged by sociability) |
| `lines` | Their own lines for chats in the hall (see "Writing lines") |
| `appraisal` | Optional: how they feel about an event their own way, as in an event type's `appraisal` (`data/events/`), by type: `{"filed": {"filed": {"away": {"valence": 50, "strength": 60}}}}` |
| `holds_on` | Optional: how long they hold on to things, as a percent of a memory's usual half-life (default 100) |
| `heroic` | Optional: true if, on a job with lives at stake, they go on past a hidden hazard whatever the rest decide, and press on from a Retreat. Without it, someone is heroic when their Courage and Empathy are both `temperament.heroic_courage` and `temperament.heroic_empathy` (75) or more. No cast sheet sets it yet |
| `leaves_with` | Optional: the id of someone they would leave the guild with (a spouse, or a partner or kin they like enough, is followed without it) |
| `gender`, `drawn_to` | For romance: `"man"`, `"woman"` or another word, and the genders they can be drawn to (`["women"]`, `["men", "women"]`, `[]`). Without `drawn_to` they take no part. Part 6 writes these for the cast |
| `fund`, `sends_home_percent` | Optional: what their pay goes toward, such as `{"id": "mill_fund", "label": "The mill fund", "target": 3000}` |
| `chemistry` | Other id -> how they feel about them on day 1, about -5 to 10. Ten times this is their starting liking (see `sim/relations.gd`) |
| `trust_in`, `respect_for`, `drawn_to_person`, `compatibility` | Optional: other id -> a number added to where their trust, respect or attraction toward that person starts, or the pair's compatibility outright |
| `kin`, `like_kin` | Optional: ids of family on the roster (written on both sheets), and of people they treat as family |
| `exchanges` | Optional: what they say to a named person at a table, in the shape `data/lines/exchanges.json` uses, with `people` naming the pair (see `sim/exchange_bank.gd`) |
| `talents` | Ids from `data/talents.json` |
| `potential`, `growth`, `attributes` | How far and fast they rise, and their six scores with each one's growth chance. A score the sheet leaves out is `attributes.default_score` (10, a modifier of 0) |
| `milestones`, `milestone_effects` | Each rank's milestone in words, and as effects: `skills`, `talents`, `temperament`, `voice`, `dreads_remove`, and `when_filed` (`{"class", ...}` applied only if filed in that class) |
| `field_skills` | All ten, rated `sheet.field_min` (-3) to 3; a missing one is 0. Without pooling an expert's relieve hidden hazards; with it, each is pooled with the party's and does what `data/field_skills.json` says. The twelve cast's ratings are as they were written, 0 to 3 (B35) |
| `skill_levels`, `skills_proven`, `skills_claimed` | The dispatch puzzle's skills (stage K0): skill id -> true level, 0 to `skills.max_level` (left out, the class's grants at the true rank); optional, skill id -> how the guild has already seen it (`card`, `bout`, `stone` or `trial`), proven on the clerk's sheet from the day they come; optional, skill id -> the level they claim, where the rule (their true levels, or what the class and rank they give would have) will not do. Nothing in play reads them until `resolution.puzzle` |
| `odd_reading` | Optional (dispatch puzzle K6): `{"attributes", "text"}`, the attributes a stone cannot put a number to, and what the clerk sees instead, in words with no digits |
| `inventory` | Their kit. An item may have `fit` (what it costs every party), and `fix`: `{"called", "how", "cost", "willing": {"loyalty_at_least", "or_quested_with"}, "accept", "refuse", "offer": {"text"}}`; `offer` is what the clerk says to suggest it, and names the fix ("The guild will pay for proper lessons with that rapier, if you'll take them."). Armour and shields have `soak` (1): with the layers on, a step taken off their wearer's own harm once a trip; basic armour also has `"soak_only": "badly_hurt"`, so it only turns badly hurt into hurt. A load takes each piece afresh from the sheet, so a change here reaches old saves |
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
| `people`, `places` | Who and where it concerns. Someone the game holds is named by id: an adventurer, or a townsperson written in `data/townsfolk/` (`"mags_dray"`). Anyone else is named in words (`"Rosa Kesh"`). A told fact keeps those it names by id in what the clerk learns |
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
"distance_at_least"}`), `flag`, `not_flag`, `kind_with` (`{"with", "kind"}`),
`romance_with` (`{"with", "romance"}`), `liking_at_least_for` and
`liking_below_for` (`{"with", "value"}`), `married`, `in_feud`, `grieving`,
and, the morning after a debrief, `debrief_tag`, `debrief_hidden`,
`debrief_completed`, `debrief_self_hurt`, `debrief_others_hurt`,
`debrief_badly_hurt` and `debrief_with`.

Effects: `loyalty`, `morale`, `trust`, `liking` (changes), `flag`, `clear_flag`, `rest_days` (in
town but not free to go out), `leave` (their words for where they went),
`fix_kit`, `refile`, `fund`, `sends_home_percent`, `fund_closed`, `fund_add`,
`desk_pays`, `chemistry` (`{id: points}`, moving liking by ten a point),
`relation` and `relation_both` (`{"with", "liking", "trust", "respect",
"attraction"}`, one way or both), `temperament`, `masks_morale`,
`dreads_remove`, and `other` (the same effects for the `with` person). Two
flags mean something to the game: `solo_only` (they refuse to go out with
anyone else) and `kit_willing` (they agree to have their kit seen to).

`test_data.gd` and the game's start-up check every beat.

A turning point (dialog D6) is a beat too, kept beside the sheet in
`data/turns/<who>.<name>.json` rather than in its `arc`: it waits on what has
happened to them, plays as a beat when it comes, and changes some of their
lines and voice for good. An arc's beats come first. See
`docs/content/turn.md`.

The questions one of the cast asks the clerk (dialog D7) are kept beside the
sheet too, in `data/questions/<who>.<name>.json`, in their own voice. See
`docs/content/question.md`.

## Writing a staff sheet

Each member of the guild's staff is one file in `data/staff/`, named by their
id. Sister Thole's (`margery_thole.json`) is the model; her full design sheet
is her tab in the Guild Staff doc. Stage 1 of the rooms plan needs only the
fields her room uses; later stages add the rest. Stage 2 adds Hugh Tallis
(the Testing Room), Jory Brask (the yard, who fights the D bout) and Thava
Sorn (the visiting examiner). Mirabel Lune (the Magic Room) has her record
ahead of rooms stage 7, without her bias rules.

| Field | What it is |
| --- | --- |
| `id`, `name`, `short_name`, `people`, `age`, `post` | Who they are. `short_name` is how the screen names them, such as "Sister Thole" |
| `signs_as` | Optional: how they sign an exam, such as "H. Tallis" |
| `room` | `infirmary`, `testing`, `yard`, `magic` or `away` |
| `counts_partly_martial` | Optional, `true` if left out: whether they count a partly martial class (a Rogue, in `data/class_roles.json`) as martial when a bias rule asks. Jory Brask's is `false` |
| `start` | Their `loyalty`, `morale`, `trust` (in you) and `liking`, 0 to 100 |
| `proctor_skills` | What they assess, treat or examine, rated 0 to 3: for the infirmary `fatigue`, `wounds`, `sickness`, `lasting`, `losses`, `magical`, `mind`, `care`, `surgery`, `talking`; for exams such as `exams_f_to_d`, `d_bout` or `exam_c`; for the Magic Room `font`, `circle`, `lantern`, `lantern_bargain_marks`, `appraisal`, `ward_upkeep`, `training_wizards` and `training_other_casters` |
| `bias` | The bias rules that apply to them, such as `[{"rule": "low_spirits"}]`. Every rule is written in `sim/bias.gd`; their story can switch one off |
| `voice` | `greeting`, `report`, `push`, `stop`, `overruled`, `death`, `goodbye` and `signature`, and any others their reports call on with `@key`, such as Thava's `pass` and `fail`. `{blanks}` such as `{full}` are filled in |
| `moves` | Move -> `{"loyalty", "morale", "trust", "liking"}`: how much something moves them, such as `overrule_failed` |
| `posts` | The posts they hold (`sim/staff_posts.gd`): `infirmary_keeper`, `yard_master`, `d_bout_opponent`, `examiner`, `warden`, `visiting_examiner`. Code finds staff by post, never by id, so a new member of staff takes over by taking the posts. Each post has exactly one holder |
| `called`, `figure` | Optional: the name used in passing ("Mirabel"), and how the screen draws them (`Wizard`, `Elder`, ...) |
| `reactions` | What they react to, and how: `{"on": event, "when": {detail: value}, "move": a move, "count": a tally}`. The game tells staff what happened (the events are listed in `sim/staff_reactions.gd`); the record decides who minds. A rule about one adventurer is a reaction too: `{"on": "refiled", "when": {"who": "hal_dray", "class": "Fighter"}, "move": "hal_filed_fighter"}` |
| `successors` | Optional: the kinds of successor they can take on from the retired, each with a `post`, `room`, `skills` and, to stand in for a post while a flag is set, `stands_in` |
| `bout_weakness`, `returning_test` | Optional: an opponent who may falter after a round of a bout, with the two lines for it; and the test format someone returning to their paperwork sits |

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
