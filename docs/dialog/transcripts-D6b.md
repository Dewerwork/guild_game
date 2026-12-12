# Transcript report: D6, second batch

Made by `tools/transcript_dump.gd` at commit 0621941 with the second batch of stage D6 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 79 | 0% | 100% | 64 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 142 | 46% | 94% | 2987 | 79% | 96% | 201 | 35% |
| Asides & stage directions | 67 | 0% | 40% | 246 | 20% | 46% | 35 | 0% |
| Answers: people & relationships | 67 | 0% | 72% | 7352 | 91% | 95% | 486 | 29% |
| Answers: quests | 115 | 7% | 49% | 2928 | 81% | 83% | 194 | 65% |
| Kit & pay offers | 32 | 22% | 0% | 0 |  |  |  |  |
| Traders | 1565 | 80% | 0% | 1473 | 82% | 0% |  |  |
| Answers: about themselves | 47 | 4% | 21% | 4883 | 82% | 81% | 241 | 69% |
| Clerk's lines | 11716 | 82% |  | 35629 | 93% |  |  |  |
| Overheard: generic scenes | 0 |  |  | 0 |  |  | 81 | 0% |
| Openers (what's on their mind) | 106 | 0% | 49% | 975 | 22% | 65% | 461 | 30% |
| Debrief | 9662 | 54% | 0% | 9123 | 56% | 0% |  |  |
| Work, requests & refusals | 596 | 45% | 2% | 3096 | 82% | 73% | 118 | 37% |
| Greetings, goodbyes & excuses | 235 | 35% | 4% | 6101 | 96% | 50% | 120 | 54% |
| Overheard: written pair scenes | 22 | 0% | 0% | 18 | 0% | 0% | 93 | 10% |
| Quest intake (clients) | 8855 | 38% | 0% | 8244 | 37% | 0% |  |  |
| Sign-up | 459 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 829 | 59% | 0% | 848 | 62% | 0% |  |  |
| Story scenes | 426 | 0% | 0% | 365 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 4 | 50% | 0% |  |  |
| Promises | 6 | 0% | 50% | 0 |  |  | 78 | 4% |
| Advice | 169 | 53% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 102 | 12% | 0% | 107 | 21% | 0% |  |  |
| Replies to what's on their mind | 53 | 40% | 100% | 363 | 96% | 100% | 4 | 100% |
| Plain filler | 13 | 0% | 100% | 3380 | 87% | 100% | 15 | 100% |
| Stances | 71 | 0% | 58% | 294 | 0% | 40% | 274 | 44% |
| Links | 1 | 0% | 100% | 26 | 0% | 85% | 28 | 21% |
| Hall glimpses | 154 | 4% | 100% | 117 | 0% | 100% | 33 | 55% |
| Turning points | 90 | 0% | 0% | 101 | 0% | 0% |  |  |
| **All lines** | 35679 | 57% | 2% | 89148 | 79% | 30% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 100 | 2729 | 38% | 415 / 332 / 182 / 120 | 43 (7 of 7) |
| Corvin Ashby | 114 | 1945 | 39% | 340 / 236 / 112 / 65 | 40 (5 of 6) |
| Edda Quill | 99 | 1856 | 44% | 263 / 247 / 223 / 82 | 64 (5 of 7) |
| Tamsin Ferrow | 100 | 1853 | 37% | 385 / 172 / 99 / 38 | 33 (4 of 5) |
| Dunmore Pike | 102 | 1443 | 51% | 107 / 287 / 164 / 172 | 77 (5 of 7) |
| Hal Dray | 100 | 1266 | 55% | 319 / 258 / 87 / 37 | 52 (4 of 8) |
| Maren Voss | 103 | 1142 | 47% | 0 / 280 / 150 / 102 | 73 (4 of 5) |
| Bram Oxley | 103 | 1105 | 56% | 272 / 175 / 100 / 69 | 50 (3 of 7) |
| Isaura Vell | 99 | 1101 | 57% | 0 / 305 / 190 / 135 | 81 (4 of 8) |
| Nessa Pryce | 99 | 1082 | 55% | 108 / 237 / 185 / 60 | 71 (4 of 8) |
| Ivo Kesh | 105 | 948 | 43% | 105 / 154 / 82 / 66 | 70 (3 of 5) |
| Linna Kesh | 98 | 679 | 71% | 198 / 192 / 89 / 0 | 71 (2 of 6) |
| Garrick Stone (generated) | 15 | 2747 | 34% | 371 / 302 / 159 / 99 | 31 (7 of 8) |
| Sister Maelis (generated) | 0 | 2375 | 35% | 435 / 171 / 149 / 73 | 25 (8 of 8) |
| Wren (generated) | 0 | 2243 | 34% | 325 / 159 / 156 / 118 | 40 (5 of 8) |
| Kit Reed (generated) | 0 | 2169 | 33% | 367 / 176 / 108 / 68 | 45 (6 of 8) |
| Odo Pell (generated) | 0 | 2154 | 34% | 470 / 140 / 89 / 44 | 28 (8 of 8) |
| Bryn Ashdown (generated) | 0 | 1754 | 37% | 444 / 110 / 67 / 35 | 15 (7 of 8) |
| Lark Penhallow (generated) | 0 | 1216 | 43% | 0 / 0 / 376 / 145 | 78 (7 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Tamsin Ferrow | 100 | 80 | 91% | 25 / 11 / 30 / 7 | never |
| Edda Quill | 99 | 62 | 97% | 4 / 20 / 15 / 21 | never |
| Hob Garrity | 100 | 61 | 98% | 21 / 15 / 14 / 10 | never |
| Isaura Vell | 99 | 58 | 93% | 0 / 15 / 25 / 14 | never |
| Corvin Ashby | 114 | 54 | 96% | 12 / 25 / 10 / 5 | never |
| Hal Dray | 100 | 50 | 94% | 8 / 12 / 9 / 18 | never |
| Bram Oxley | 103 | 45 | 96% | 15 / 13 / 3 / 12 | never |
| Dunmore Pike | 102 | 44 | 100% | 6 / 19 / 7 / 12 | never |
| Nessa Pryce | 99 | 36 | 83% | 0 / 12 / 13 / 5 | never |
| Maren Voss | 103 | 36 | 97% | 0 / 11 / 15 / 9 | never |
| Ivo Kesh | 105 | 30 | 97% | 4 / 15 / 10 / 0 | never |
| Linna Kesh | 98 | 27 | 96% | 8 / 12 / 6 / 0 | never |
| Odo Pell (generated) | 0 | 92 | 96% | 27 / 29 / 6 / 26 | never |
| Bryn Ashdown (generated) | 0 | 87 | 91% | 46 / 8 / 18 / 7 | never |
| Kit Reed (generated) | 0 | 86 | 99% | 27 / 28 / 12 / 18 | never |
| Wren (generated) | 0 | 71 | 92% | 17 / 28 / 5 / 15 | never |
| Garrick Stone (generated) | 15 | 68 | 93% | 19 / 15 / 16 / 13 | 103 (1 of 7) |
| Sister Maelis (generated) | 0 | 48 | 100% | 14 / 24 / 2 / 8 | never |
| Lark Penhallow (generated) | 0 | 46 | 93% | 0 / 0 / 28 / 15 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 91 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 90 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 87 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 86 | Answers: quests | It went well. I'd go again. |
| 82 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 79 | Answers: about themselves | Never better. Bored, mostly. |
| 76 | Answers: about themselves | Well enough. Better with a job to do. |
| 74 | Answers: about themselves | Fit as a fiddle. Ready when you are. |
| 73 | Answers: quests | It got done. That's about all I'll say for it. |
| 68 | Answers: quests | It went badly, and I was there for all of it. |
| 67 | Answers: quests | I'd rather not go through that again. |
| 66 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 65 | Answers: quests | Could have been better. Could have been worse. |
| 64 | Answers: people & relationships | Garrick's all right. |
| 63 | Answers: people & relationships | Wren's all right. |
| 61 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 59 | Debrief | The way there |
| 58 | Answers: about themselves | Same as yesterday, more or less. |
| 57 | Answers: people & relationships | Wren and I have been through a thing or two. |
| 55 | Answers: people & relationships | Corvin and I have been through a thing or two. |
| 55 | Answers: people & relationships | Garrick and I have been through a thing or two. |
| 55 | Plain filler | Nothing since I last told you. |
| 54 | Answers: about themselves | There's not much to tell. |
| 54 | Debrief | The work |
| 54 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |

## Misremembering

Summed over the campaigns: the memories people held at the end of something they were at, and how many had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, or passed on to someone else, in a version other than how it went.

| | Random | Curious |
| --- | ---: | ---: |
| Memories of something they were at | 6298 | 5661 |
| Drifted with them | 296 | 212 |
| Told the clerk in their version | 3 | 18 |
| Passed on in their version | 59 | 64 |

## Turning points

Summed over the campaigns: the turning points that came (`Turns`, `data/turns/`), and the lines said afterwards in their new words, in place of the lines they replaced.

| | Random | Curious |
| --- | ---: | ---: |
| Turning points that came | 25 | 26 |
| Lines said in their new words | 9 | 167 |

Campaigns each came in (random, curious):

- `bram_oxley.his_own_chair`: 1, 2
- `bram_oxley.stood_in_front`: 2, 1
- `corvin_ashby.dropping_the_act`: 1, 0
- `corvin_ashby.no_songs`: 1, 0
- `dunmore_pike.new_post`: 4, 0
- `dunmore_pike.speaking_up`: 3, 5
- `edda_quill.the_second_name`: 0, 4
- `hal_dray.passing_through`: 1, 0
- `hal_dray.too_far_ahead`: 2, 3
- `hal_dray.what_its_for`: 1, 0
- `hob_garrity.last_season`: 1, 0
- `hob_garrity.one_too_many`: 1, 5
- `nessa_pryce.done_waiting`: 3, 1
- `nessa_pryce.her_mothers_work`: 1, 4
- `tamsin_ferrow.held_the_door`: 3, 0
- `tamsin_ferrow.the_empty_chair`: 0, 1

