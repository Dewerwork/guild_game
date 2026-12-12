# Transcript report: D8

Made by `tools/transcript_dump.gd` at commit 63ff07c with stage D8 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 74 | 0% | 100% | 56 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 143 | 38% | 93% | 2730 | 78% | 95% | 201 | 34% |
| Asides & stage directions | 64 | 0% | 39% | 238 | 14% | 45% | 36 | 0% |
| Answers: people & relationships | 52 | 0% | 52% | 6322 | 74% | 92% | 507 | 30% |
| Answers: quests | 81 | 0% | 46% | 2806 | 74% | 80% | 233 | 66% |
| Kit & pay offers | 34 | 26% | 0% | 0 |  |  |  |  |
| Traders | 1428 | 81% | 0% | 1458 | 83% | 0% |  |  |
| Answers: about themselves | 37 | 0% | 30% | 4869 | 77% | 78% | 278 | 67% |
| Clerk's lines | 11166 | 82% |  | 33733 | 92% |  |  |  |
| Overheard: generic scenes | 0 |  |  | 0 |  |  | 81 | 0% |
| Openers (what's on their mind) | 56 | 0% | 50% | 839 | 18% | 60% | 480 | 30% |
| Debrief | 9420 | 55% | 0% | 8550 | 55% | 0% |  |  |
| Work, requests & refusals | 579 | 48% | 1% | 2959 | 77% | 70% | 140 | 45% |
| Greetings, goodbyes & excuses | 179 | 31% | 6% | 5648 | 93% | 45% | 143 | 58% |
| Overheard: written pair scenes | 22 | 0% | 0% | 22 | 0% | 0% | 93 | 8% |
| Quest intake (clients) | 8350 | 38% | 0% | 8302 | 37% | 0% |  |  |
| Sign-up | 447 | 0% | 0% | 423 | 0% | 0% |  |  |
| Staff talk | 793 | 59% | 0% | 858 | 62% | 0% |  |  |
| Story scenes | 411 | 0% | 0% | 346 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 4 | 25% | 0% |  |  |
| Promises | 4 | 0% | 75% | 0 |  |  | 78 | 4% |
| Advice | 153 | 49% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 99 | 15% | 0% | 106 | 9% | 0% |  |  |
| Replies to what's on their mind | 33 | 45% | 100% | 295 | 93% | 100% | 4 | 100% |
| Plain filler | 12 | 0% | 92% | 3054 | 68% | 83% | 39 | 100% |
| Stances | 36 | 0% | 56% | 257 | 0% | 44% | 283 | 37% |
| Links | 3 | 0% | 67% | 22 | 0% | 82% | 28 | 21% |
| Hall glimpses | 151 | 2% | 100% | 94 | 0% | 100% | 33 | 48% |
| Turning points | 153 | 0% | 0% | 149 | 0% | 0% |  |  |
| Questions for the clerk | 223 | 0% | 47% | 553 | 1% | 48% | 250 | 79% |
| **All lines** | 34203 | 57% | 2% | 84693 | 75% | 27% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 110 | 2545 | 45% | 460 / 367 / 240 / 90 | 53 (7 of 7) |
| Corvin Ashby | 122 | 2193 | 41% | 375 / 261 / 179 / 83 | 40 (5 of 6) |
| Tamsin Ferrow | 111 | 2026 | 43% | 446 / 210 / 122 / 91 | 36 (4 of 5) |
| Edda Quill | 99 | 1699 | 48% | 269 / 244 / 217 / 90 | 64 (5 of 7) |
| Bram Oxley | 103 | 1301 | 51% | 273 / 227 / 88 / 70 | 59 (3 of 7) |
| Hal Dray | 100 | 1288 | 56% | 329 / 278 / 85 / 25 | 52 (4 of 8) |
| Isaura Vell | 99 | 1268 | 58% | 0 / 325 / 217 / 192 | 87 (5 of 8) |
| Dunmore Pike | 102 | 1082 | 63% | 105 / 259 / 184 / 131 | 100 (4 of 7) |
| Nessa Pryce | 99 | 1051 | 58% | 108 / 228 / 164 / 109 | 81 (3 of 8) |
| Ivo Kesh | 105 | 940 | 43% | 105 / 211 / 43 / 46 | 54 (3 of 5) |
| Maren Voss | 103 | 913 | 58% | 0 / 270 / 108 / 151 | 89 (4 of 5) |
| Linna Kesh | 98 | 778 | 63% | 197 / 201 / 40 / 51 | 60 (3 of 6) |
| Odo Pell (generated) | 0 | 2197 | 46% | 586 / 188 / 126 / 116 | 29 (7 of 8) |
| Garrick Stone (generated) | 28 | 2141 | 46% | 437 / 322 / 173 / 45 | 32 (7 of 8) |
| Sister Maelis (generated) | 0 | 2126 | 50% | 568 / 213 / 167 / 112 | 35 (8 of 8) |
| Kit Reed (generated) | 0 | 1859 | 49% | 425 / 238 / 211 / 29 | 54 (6 of 8) |
| Wren (generated) | 0 | 1679 | 49% | 370 / 213 / 206 / 39 | 57 (4 of 8) |
| Bryn Ashdown (generated) | 0 | 1543 | 52% | 566 / 140 / 70 / 24 | 28 (7 of 8) |
| Lark Penhallow (generated) | 0 | 1201 | 48% | 0 / 0 / 387 / 187 | 84 (6 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Corvin Ashby | 122 | 100 | 94% | 23 / 40 / 16 / 15 | never |
| Tamsin Ferrow | 111 | 72 | 88% | 39 / 20 / 4 / 0 | never |
| Dunmore Pike | 102 | 65 | 98% | 3 / 14 / 19 / 28 | never |
| Edda Quill | 99 | 59 | 93% | 10 / 22 / 15 / 8 | never |
| Hob Garrity | 110 | 56 | 98% | 2 / 17 / 22 / 14 | never |
| Nessa Pryce | 99 | 51 | 96% | 5 / 14 / 24 / 6 | never |
| Bram Oxley | 103 | 42 | 98% | 24 / 3 / 7 / 7 | never |
| Maren Voss | 103 | 40 | 95% | 0 / 6 / 21 / 11 | never |
| Linna Kesh | 98 | 37 | 100% | 7 / 20 / 5 / 5 | never |
| Isaura Vell | 99 | 26 | 100% | 0 / 6 / 13 / 7 | never |
| Hal Dray | 100 | 22 | 100% | 0 / 12 / 5 / 5 | never |
| Ivo Kesh | 105 | 12 | 100% | 0 / 8 / 0 / 4 | never |
| Bryn Ashdown (generated) | 0 | 145 | 94% | 55 / 20 / 30 / 32 | never |
| Odo Pell (generated) | 0 | 81 | 94% | 43 / 14 / 6 / 13 | never |
| Lark Penhallow (generated) | 0 | 69 | 94% | 0 / 0 / 23 / 42 | never |
| Sister Maelis (generated) | 0 | 54 | 100% | 12 / 36 / 6 / 0 | never |
| Wren (generated) | 0 | 53 | 98% | 8 / 6 / 25 / 13 | never |
| Garrick Stone (generated) | 28 | 42 | 100% | 29 / 5 / 8 / 0 | never |
| Kit Reed (generated) | 0 | 35 | 100% | 23 / 12 / 0 / 0 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 59 | Answers: quests | It went well. I'd go again. |
| 57 | Answers: about themselves | Fit as a fiddle. Ready when you are. |
| 57 | Debrief | The way there |
| 56 | Answers: about themselves | Never better. Bored, mostly. |
| 55 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 55 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |
| 54 | Answers: about themselves | Well enough. Better with a job to do. |
| 54 | Gossip, rumours & honesty | Nothing worth repeating. |
| 53 | Answers: about themselves | Same as yesterday, more or less. |
| 53 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |
| 49 | Answers: quests | The slip said one thing. The job was another. |
| 48 | Answers: quests | It got done. That's about all I'll say for it. |
| 47 | Answers: quests | I'd rather not go through that again. |
| 47 | Debrief | The work |
| 42 | Answers: people & relationships | Bryn's all right. |
| 42 | Answers: quests | It went badly, and I was there for all of it. |
| 41 | Greetings, goodbyes & excuses | Hello again. |
| 41 | Greetings, goodbyes & excuses | Morning, clerk. |
| 39 | Answers: quests | Could have been better. Could have been worse. |
| 37 | Answers: people & relationships | Kit's all right. |
| 37 | Answers: people & relationships | Wren's all right. |
| 37 | Debrief | Make your case, then stop the needle on the bar. |
| 37 | Debrief | The client still wants it done, mind. |
| 37 | Debrief | The way home |
| 37 | Greetings, goodbyes & excuses | Clerk. |

## Misremembering

Summed over the campaigns: the memories people held at the end of something they were at, and how many had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, or passed on to someone else, in a version other than how it went.

| | Random | Curious |
| --- | ---: | ---: |
| Memories of something they were at | 6009 | 5362 |
| Drifted with them | 279 | 211 |
| Told the clerk in their version | 1 | 23 |
| Passed on in their version | 64 | 64 |

## Turning points

Summed over the campaigns: the turning points that came (`Turns`, `data/turns/`), and the lines said afterwards in their new words, in place of the lines they replaced.

| | Random | Curious |
| --- | ---: | ---: |
| Turning points that came | 42 | 40 |
| Lines said in their new words | 7 | 266 |

Campaigns each came in (random, curious):

- `bram_oxley.his_own_chair`: 0, 1
- `bram_oxley.stood_in_front`: 1, 1
- `corvin_ashby.dropping_the_act`: 1, 0
- `corvin_ashby.no_songs`: 3, 0
- `dunmore_pike.left_standing`: 1, 0
- `dunmore_pike.new_post`: 3, 2
- `dunmore_pike.speaking_up`: 1, 3
- `edda_quill.the_second_name`: 1, 4
- `hal_dray.too_far_ahead`: 4, 3
- `hob_garrity.last_season`: 2, 2
- `hob_garrity.one_too_many`: 0, 3
- `isaura_vell.field_notes`: 1, 4
- `isaura_vell.nobody_listening`: 1, 0
- `isaura_vell.short_lives`: 3, 2
- `ivo_kesh.the_joke_he_kept`: 2, 2
- `linna_kesh.a_second_plan`: 1, 0
- `linna_kesh.not_an_error`: 4, 3
- `maren_voss.goats_included`: 0, 2
- `maren_voss.turning_back`: 2, 2
- `maren_voss.worth_training`: 2, 0
- `nessa_pryce.done_waiting`: 2, 2
- `nessa_pryce.her_mothers_work`: 4, 3
- `tamsin_ferrow.held_the_door`: 2, 0
- `tamsin_ferrow.the_empty_chair`: 1, 1

## Questions for the clerk

Summed over the campaigns: the questions people asked the clerk (`Questions`, `data/questions/`), what the clerk did with them, and the answers that came back in a later chat.

| | Random | Curious |
| --- | ---: | ---: |
| Questions asked | 110 | 237 |
| Answered | 84 | 237 |
| Met with silence (or left) | 26 | 0 |
| Answers that came back later | 3 | 79 |
| Different questions asked | 30 | 34 |

