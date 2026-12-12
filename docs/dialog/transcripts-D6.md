# Transcript report: D6

Made by `tools/transcript_dump.gd` at commit 43ff706 with stage D6 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 86 | 0% | 100% | 58 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 145 | 53% | 96% | 2600 | 76% | 96% | 201 | 34% |
| Asides & stage directions | 69 | 0% | 45% | 228 | 20% | 50% | 31 | 0% |
| Answers: people & relationships | 75 | 4% | 57% | 6370 | 89% | 94% | 482 | 33% |
| Answers: quests | 121 | 2% | 45% | 2667 | 80% | 82% | 177 | 69% |
| Kit & pay offers | 22 | 14% | 0% | 0 |  |  |  |  |
| Traders | 1543 | 81% | 0% | 1471 | 81% | 0% |  |  |
| Answers: about themselves | 44 | 7% | 25% | 4498 | 80% | 80% | 228 | 72% |
| Clerk's lines | 11661 | 82% |  | 32760 | 93% |  |  |  |
| Overheard: generic scenes | 0 |  |  | 0 |  |  | 81 | 0% |
| Openers (what's on their mind) | 105 | 0% | 50% | 933 | 20% | 63% | 447 | 31% |
| Debrief | 9895 | 54% | 0% | 8483 | 56% | 0% |  |  |
| Work, requests & refusals | 657 | 51% | 2% | 2866 | 82% | 73% | 109 | 38% |
| Greetings, goodbyes & excuses | 240 | 28% | 5% | 5597 | 94% | 49% | 101 | 61% |
| Overheard: written pair scenes | 26 | 0% | 0% | 18 | 0% | 0% | 93 | 10% |
| Quest intake (clients) | 8561 | 38% | 0% | 8350 | 37% | 0% |  |  |
| Sign-up | 456 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 826 | 58% | 0% | 849 | 63% | 0% |  |  |
| Story scenes | 429 | 0% | 0% | 348 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 6 | 33% | 0% |  |  |
| Promises | 7 | 0% | 71% | 0 |  |  | 78 | 4% |
| Advice | 165 | 45% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 101 | 20% | 0% | 118 | 23% | 0% |  |  |
| Replies to what's on their mind | 59 | 54% | 100% | 330 | 93% | 100% | 4 | 100% |
| Plain filler | 14 | 21% | 100% | 2999 | 86% | 100% | 15 | 100% |
| Stances | 78 | 0% | 47% | 266 | 0% | 42% | 262 | 44% |
| Links | 1 | 0% | 0% | 22 | 0% | 77% | 28 | 29% |
| Hall glimpses | 178 | 3% | 100% | 104 | 0% | 100% | 33 | 55% |
| Turning points | 37 | 0% | 0% | 38 | 0% | 0% |  |  |
| **All lines** | 35601 | 58% | 3% | 82403 | 78% | 28% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 100 | 2835 | 39% | 415 / 350 / 244 / 100 | 44 (7 of 7) |
| Tamsin Ferrow | 100 | 1905 | 37% | 385 / 165 / 122 / 31 | 33 (4 of 5) |
| Edda Quill | 99 | 1715 | 48% | 263 / 334 / 175 / 43 | 63 (6 of 7) |
| Corvin Ashby | 114 | 1649 | 43% | 340 / 232 / 88 / 52 | 40 (5 of 6) |
| Hal Dray | 100 | 1241 | 54% | 319 / 230 / 90 / 28 | 52 (4 of 8) |
| Dunmore Pike | 102 | 1216 | 52% | 107 / 310 / 122 / 96 | 85 (4 of 7) |
| Bram Oxley | 103 | 1200 | 54% | 272 / 218 / 120 / 39 | 49 (3 of 7) |
| Nessa Pryce | 99 | 1155 | 48% | 108 / 273 / 128 / 50 | 70 (4 of 8) |
| Isaura Vell | 99 | 1074 | 57% | 0 / 362 / 175 / 73 | 80 (6 of 8) |
| Linna Kesh | 98 | 877 | 57% | 198 / 206 / 72 / 28 | 71 (2 of 6) |
| Maren Voss | 103 | 757 | 59% | 0 / 275 / 98 / 74 | 95 (4 of 5) |
| Ivo Kesh | 105 | 557 | 58% | 105 / 144 / 57 / 19 | 82 (2 of 5) |
| Sister Maelis (generated) | 0 | 2226 | 37% | 435 / 181 / 112 / 100 | 25 (8 of 8) |
| Garrick Stone (generated) | 15 | 2046 | 40% | 371 / 311 / 116 / 23 | 31 (7 of 8) |
| Odo Pell (generated) | 0 | 1878 | 38% | 470 / 140 / 87 / 13 | 28 (8 of 8) |
| Bryn Ashdown (generated) | 0 | 1807 | 38% | 444 / 124 / 68 / 42 | 15 (7 of 8) |
| Wren (generated) | 0 | 1761 | 39% | 325 / 147 / 185 / 34 | 40 (5 of 8) |
| Kit Reed (generated) | 0 | 1738 | 40% | 367 / 186 / 108 / 33 | 45 (6 of 8) |
| Lark Penhallow (generated) | 0 | 989 | 46% | 0 / 0 / 327 / 127 | 81 (6 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Corvin Ashby | 114 | 70 | 94% | 12 / 26 / 12 / 16 | never |
| Dunmore Pike | 102 | 66 | 98% | 11 / 15 / 14 / 25 | never |
| Isaura Vell | 99 | 60 | 93% | 0 / 15 / 21 / 20 | never |
| Hob Garrity | 100 | 59 | 98% | 21 / 17 / 7 / 13 | never |
| Nessa Pryce | 99 | 58 | 91% | 0 / 8 / 25 / 20 | never |
| Edda Quill | 99 | 52 | 92% | 4 / 22 / 10 / 12 | never |
| Hal Dray | 100 | 51 | 96% | 7 / 8 / 17 / 17 | never |
| Tamsin Ferrow | 100 | 48 | 94% | 25 / 6 / 9 / 5 | never |
| Bram Oxley | 103 | 48 | 94% | 15 / 10 / 7 / 13 | never |
| Ivo Kesh | 105 | 44 | 100% | 0 / 18 / 1 / 25 | never |
| Maren Voss | 103 | 39 | 100% | 0 / 11 / 16 / 12 | never |
| Linna Kesh | 98 | 33 | 100% | 8 / 13 / 10 / 2 | never |
| Bryn Ashdown (generated) | 0 | 105 | 87% | 46 / 15 / 23 / 7 | never |
| Wren (generated) | 0 | 77 | 90% | 23 / 13 / 8 / 25 | never |
| Kit Reed (generated) | 0 | 65 | 100% | 27 / 13 / 24 / 1 | never |
| Odo Pell (generated) | 0 | 65 | 100% | 27 / 32 / 0 / 6 | never |
| Garrick Stone (generated) | 15 | 61 | 97% | 19 / 14 / 14 / 12 | never |
| Lark Penhallow (generated) | 0 | 51 | 92% | 0 / 0 / 25 / 22 | never |
| Sister Maelis (generated) | 0 | 47 | 100% | 14 / 24 / 4 / 5 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 100 | Answers: quests | It went well. I'd go again. |
| 87 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 83 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 83 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 76 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 69 | Answers: about themselves | Fit as a fiddle. Ready when you are. |
| 66 | Answers: about themselves | Well enough. Better with a job to do. |
| 65 | Answers: about themselves | Never better. Bored, mostly. |
| 59 | Answers: quests | It got done. That's about all I'll say for it. |
| 58 | Answers: about themselves | Same as yesterday, more or less. |
| 58 | Answers: people & relationships | Wren's all right. |
| 58 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 57 | Plain filler | I've told you what there is to tell about that one. |
| 53 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |
| 53 | Plain filler | Nothing since I last told you. |
| 53 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 52 | Debrief | The way there |
| 52 | Plain filler | Nothing more on that job, clerk. |
| 51 | Gossip, rumours & honesty | Nothing worth repeating. |
| 51 | Plain filler | That's all there is on that one. |
| 49 | Answers: quests | I'd rather not go through that again. |
| 48 | Answers: people & relationships | Garrick's all right. |
| 48 | Answers: quests | Could have been better. Could have been worse. |
| 48 | Debrief | The work |
| 48 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |

## Misremembering

Summed over the campaigns: the memories people held at the end of something they were at, and how many had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, or passed on to someone else, in a version other than how it went.

| | Random | Curious |
| --- | ---: | ---: |
| Memories of something they were at | 6514 | 5388 |
| Drifted with them | 344 | 191 |
| Told the clerk in their version | 7 | 13 |
| Passed on in their version | 65 | 61 |

## Turning points

Summed over the campaigns: the turning points that came (`Turns`, `data/turns/`), and the lines said afterwards in their new words, in place of the lines they replaced.

| | Random | Curious |
| --- | ---: | ---: |
| Turning points that came | 10 | 10 |
| Lines said in their new words | 1 | 136 |

Campaigns each came in (random, curious):

- `corvin_ashby.dropping_the_act`: 2, 0
- `edda_quill.off_the_page`: 0, 1
- `edda_quill.the_second_name`: 1, 3
- `hob_garrity.last_season`: 2, 1
- `hob_garrity.one_too_many`: 0, 4
- `tamsin_ferrow.held_the_door`: 4, 0
- `tamsin_ferrow.the_empty_chair`: 1, 1

