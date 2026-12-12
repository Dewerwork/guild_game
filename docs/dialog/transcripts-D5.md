# Transcript report: D5

Made by `tools/transcript_dump.gd` at commit b0e7d6d with stage D5 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 100 | 0% | 100% | 58 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 158 | 52% | 97% | 2789 | 77% | 96% | 201 | 33% |
| Asides & stage directions | 65 | 0% | 49% | 222 | 19% | 51% | 31 | 0% |
| Answers: people & relationships | 108 | 3% | 59% | 6645 | 89% | 95% | 475 | 33% |
| Answers: quests | 140 | 4% | 51% | 2747 | 82% | 83% | 159 | 74% |
| Kit & pay offers | 27 | 11% | 0% | 0 |  |  |  |  |
| Traders | 1491 | 81% | 0% | 1447 | 83% | 0% |  |  |
| Answers: about themselves | 42 | 5% | 21% | 4655 | 80% | 80% | 216 | 75% |
| Clerk's lines | 11981 | 82% |  | 34186 | 93% |  |  |  |
| Overheard: generic scenes | 0 |  |  | 0 |  |  | 81 | 0% |
| Openers (what's on their mind) | 119 | 0% | 50% | 960 | 19% | 65% | 436 | 31% |
| Debrief | 10309 | 54% | 0% | 9167 | 57% | 0% |  |  |
| Work, requests & refusals | 702 | 52% | 2% | 2941 | 82% | 75% | 100 | 38% |
| Greetings, goodbyes & excuses | 272 | 30% | 5% | 5803 | 95% | 49% | 83 | 69% |
| Overheard: written pair scenes | 24 | 0% | 0% | 23 | 0% | 0% | 93 | 10% |
| Quest intake (clients) | 8610 | 39% | 0% | 8530 | 38% | 0% |  |  |
| Sign-up | 461 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 849 | 57% | 0% | 847 | 64% | 0% |  |  |
| Story scenes | 454 | 0% | 0% | 372 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 9 | 22% | 0% |  |  |
| Promises | 8 | 0% | 63% | 0 |  |  | 78 | 5% |
| Advice | 197 | 52% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 84 | 11% | 0% | 113 | 31% | 0% |  |  |
| Replies to what's on their mind | 65 | 49% | 100% | 346 | 94% | 100% | 4 | 100% |
| Plain filler | 12 | 0% | 100% | 3193 | 87% | 100% | 15 | 100% |
| Stances | 85 | 0% | 51% | 274 | 0% | 45% | 260 | 45% |
| Links | 0 |  |  | 26 | 0% | 73% | 28 | 29% |
| Hall glimpses | 189 | 2% | 100% | 112 | 0% | 100% | 33 | 48% |
| **All lines** | 36552 | 58% | 3% | 85889 | 78% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 100 | 2820 | 38% | 415 / 329 / 233 / 92 | 43 (7 of 7) |
| Edda Quill | 99 | 2027 | 44% | 263 / 318 / 180 / 131 | 43 (5 of 7) |
| Tamsin Ferrow | 100 | 1598 | 41% | 385 / 149 / 114 / 6 | 33 (4 of 5) |
| Corvin Ashby | 114 | 1542 | 47% | 340 / 220 / 110 / 50 | 40 (5 of 6) |
| Hal Dray | 100 | 1425 | 51% | 319 / 267 / 87 / 56 | 52 (4 of 8) |
| Nessa Pryce | 99 | 1327 | 47% | 108 / 288 / 121 / 105 | 66 (5 of 8) |
| Isaura Vell | 99 | 1270 | 56% | 0 / 329 / 282 / 94 | 79 (7 of 8) |
| Dunmore Pike | 102 | 1136 | 53% | 107 / 314 / 138 / 47 | 64 (3 of 7) |
| Bram Oxley | 103 | 1045 | 59% | 272 / 218 / 122 / 9 | 49 (3 of 7) |
| Maren Voss | 103 | 848 | 58% | 0 / 275 / 114 / 103 | 82 (4 of 5) |
| Linna Kesh | 98 | 685 | 67% | 198 / 203 / 42 / 15 | 71 (2 of 6) |
| Ivo Kesh | 105 | 356 | 71% | 105 / 137 / 10 / 0 | 52 (1 of 5) |
| Sister Maelis (generated) | 0 | 2528 | 35% | 435 / 187 / 184 / 82 | 25 (8 of 8) |
| Garrick Stone (generated) | 15 | 2470 | 36% | 371 / 302 / 166 / 49 | 31 (7 of 8) |
| Odo Pell (generated) | 0 | 2096 | 35% | 470 / 141 / 95 / 35 | 28 (8 of 8) |
| Wren (generated) | 0 | 1955 | 39% | 325 / 136 / 210 / 95 | 41 (6 of 8) |
| Bryn Ashdown (generated) | 0 | 1930 | 37% | 444 / 129 / 84 / 60 | 15 (7 of 8) |
| Kit Reed (generated) | 0 | 1811 | 39% | 367 / 191 / 111 / 46 | 45 (6 of 8) |
| Lark Penhallow (generated) | 0 | 995 | 46% | 0 / 0 / 311 / 143 | 93 (6 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Dunmore Pike | 102 | 114 | 97% | 11 / 15 / 35 / 50 | never |
| Tamsin Ferrow | 100 | 76 | 93% | 31 / 10 / 7 / 23 | never |
| Isaura Vell | 99 | 60 | 93% | 0 / 15 / 21 / 20 | never |
| Corvin Ashby | 114 | 53 | 94% | 12 / 25 / 6 / 7 | never |
| Hal Dray | 100 | 53 | 98% | 7 / 11 / 23 / 11 | never |
| Bram Oxley | 103 | 52 | 92% | 15 / 10 / 14 / 9 | never |
| Hob Garrity | 100 | 50 | 98% | 21 / 17 / 8 / 3 | never |
| Maren Voss | 103 | 49 | 100% | 0 / 9 / 16 / 24 | never |
| Edda Quill | 99 | 48 | 94% | 4 / 22 / 11 / 8 | never |
| Nessa Pryce | 99 | 42 | 98% | 0 / 6 / 28 / 7 | never |
| Linna Kesh | 98 | 41 | 98% | 8 / 21 / 6 / 5 | never |
| Ivo Kesh | 105 | 36 | 100% | 0 / 21 / 0 / 15 | never |
| Kit Reed (generated) | 0 | 123 | 93% | 27 / 18 / 43 / 26 | never |
| Bryn Ashdown (generated) | 0 | 110 | 86% | 46 / 15 / 23 / 11 | never |
| Odo Pell (generated) | 0 | 86 | 93% | 27 / 40 / 10 / 3 | never |
| Wren (generated) | 0 | 76 | 84% | 23 / 13 / 12 / 16 | never |
| Garrick Stone (generated) | 15 | 72 | 96% | 19 / 16 / 20 / 14 | never |
| Sister Maelis (generated) | 0 | 65 | 100% | 14 / 22 / 3 / 26 | never |
| Lark Penhallow (generated) | 0 | 50 | 92% | 0 / 0 / 7 / 39 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 108 | Answers: quests | It went well. I'd go again. |
| 106 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 99 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 99 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 98 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 79 | Answers: about themselves | Well enough. Better with a job to do. |
| 74 | Answers: about themselves | Fit as a fiddle. Ready when you are. |
| 74 | Answers: about themselves | Never better. Bored, mostly. |
| 74 | Answers: people & relationships | Bryn's all right. |
| 63 | Plain filler | Nothing more on that job, clerk. |
| 61 | Plain filler | Nothing since I last told you. |
| 60 | Debrief | The way there |
| 59 | Answers: people & relationships | Tamsin's all right. |
| 59 | Answers: quests | Could have been better. Could have been worse. |
| 59 | Answers: quests | I'd rather not go through that again. |
| 59 | Answers: quests | It got done. That's about all I'll say for it. |
| 59 | Plain filler | I've told you what there is to tell about that one. |
| 59 | Plain filler | That's all there is on that one. |
| 58 | Answers: about themselves | Same as yesterday, more or less. |
| 56 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |
| 56 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 55 | Gossip, rumours & honesty | Nothing worth repeating. |
| 55 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 54 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |
| 53 | Debrief | The work |

## Misremembering

Summed over the campaigns: the memories people held at the end of something they were at, and how many had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, or passed on to someone else, in a version other than how it went.

| | Random | Curious |
| --- | ---: | ---: |
| Memories of something they were at | 6763 | 5585 |
| Drifted with them | 322 | 155 |
| Told the clerk in their version | 7 | 12 |
| Passed on in their version | 83 | 42 |

