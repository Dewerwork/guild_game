# Transcript report: D4

Made by `tools/transcript_dump.gd` at commit 0d57d25 with stage D4 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 109 | 0% | 100% | 64 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 187 | 63% | 98% | 11506 | 94% | 99% | 201 | 32% |
| Asides & stage directions | 194 | 30% | 76% | 409 | 46% | 44% | 31 | 0% |
| Answers: people & relationships | 76 | 0% | 66% | 7408 | 88% | 80% | 475 | 32% |
| Answers: quests | 128 | 0% | 40% | 5378 | 94% | 63% | 159 | 76% |
| Kit & pay offers | 35 | 11% | 0% | 0 |  |  |  |  |
| Traders | 1494 | 80% | 0% | 1464 | 82% | 0% |  |  |
| Answers: about themselves | 37 | 5% | 27% | 2644 | 70% | 55% | 216 | 72% |
| Clerk's lines | 11963 | 82% |  | 40095 | 94% |  |  |  |
| Overheard: generic scenes | 547 | 55% | 100% | 436 | 67% | 100% | 81 | 40% |
| Openers (what's on their mind) | 111 | 0% | 28% | 770 | 15% | 38% | 436 | 31% |
| Debrief | 10411 | 55% | 0% | 9518 | 56% | 0% |  |  |
| Work, requests & refusals | 745 | 52% | 1% | 2826 | 84% | 55% | 100 | 38% |
| Greetings, goodbyes & excuses | 228 | 34% | 4% | 6167 | 97% | 58% | 83 | 67% |
| Overheard: written pair scenes | 33 | 0% | 0% | 30 | 0% | 0% | 93 | 14% |
| Quest intake (clients) | 8787 | 39% | 0% | 8672 | 38% | 0% |  |  |
| Sign-up | 451 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 819 | 58% | 0% | 849 | 65% | 0% |  |  |
| Story scenes | 440 | 0% | 0% | 397 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 4 | 0% | 0% |  |  |
| Promises | 7 | 0% | 71% | 0 |  |  | 78 | 4% |
| Advice | 152 | 44% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 76 | 16% | 0% | 106 | 21% | 0% |  |  |
| Replies to what's on their mind | 55 | 33% | 100% | 342 | 94% | 100% | 4 | 100% |
| Stances | 83 | 0% | 53% | 534 | 1% | 55% | 260 | 43% |
| Links | 1 | 0% | 0% | 38 | 0% | 66% | 28 | 39% |
| Hall glimpses | 0 |  |  | 0 |  |  | 12 | 75% |
| **All lines** | 37169 | 58% | 4% | 100081 | 82% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 100 | 3396 | 26% | 330 / 258 / 167 / 114 | 31 (7 of 7) |
| Tamsin Ferrow | 100 | 2476 | 25% | 309 / 144 / 93 / 66 | 27 (5 of 5) |
| Edda Quill | 99 | 2327 | 30% | 222 / 262 / 141 / 72 | 45 (6 of 7) |
| Corvin Ashby | 114 | 1778 | 33% | 301 / 170 / 88 / 30 | 19 (6 of 6) |
| Hal Dray | 100 | 1664 | 35% | 252 / 199 / 86 / 42 | 26 (7 of 8) |
| Nessa Pryce | 99 | 1598 | 35% | 97 / 251 / 120 / 84 | 58 (7 of 8) |
| Maren Voss | 103 | 1316 | 33% | 0 / 222 / 126 / 82 | 47 (4 of 5) |
| Isaura Vell | 99 | 1284 | 43% | 0 / 260 / 212 / 86 | 63 (7 of 8) |
| Dunmore Pike | 102 | 1250 | 40% | 96 / 243 / 115 / 40 | 53 (6 of 7) |
| Bram Oxley | 103 | 1095 | 45% | 210 / 147 / 122 / 9 | 46 (4 of 7) |
| Linna Kesh | 98 | 946 | 46% | 164 / 207 / 43 / 23 | 44 (5 of 6) |
| Ivo Kesh | 105 | 766 | 40% | 106 / 151 / 43 / 10 | 44 (3 of 5) |
| Sister Maelis (generated) | 0 | 3236 | 22% | 353 / 172 / 106 / 75 | 16 (8 of 8) |
| Odo Pell (generated) | 0 | 2926 | 21% | 378 / 105 / 85 / 35 | 19 (8 of 8) |
| Garrick Stone (generated) | 15 | 2831 | 24% | 301 / 224 / 102 / 53 | 20 (7 of 8) |
| Bryn Ashdown (generated) | 0 | 2288 | 24% | 350 / 92 / 63 / 40 | 9 (7 of 8) |
| Wren (generated) | 0 | 2255 | 27% | 287 / 124 / 112 / 81 | 25 (6 of 8) |
| Kit Reed (generated) | 0 | 1874 | 27% | 290 / 121 / 61 / 29 | 23 (6 of 8) |
| Lark Penhallow (generated) | 0 | 1741 | 27% | 0 / 0 / 305 / 158 | 73 (8 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Dunmore Pike | 102 | 95 | 96% | 0 / 38 / 24 / 29 | never |
| Corvin Ashby | 114 | 92 | 92% | 13 / 31 / 22 / 19 | never |
| Hob Garrity | 100 | 79 | 94% | 26 / 8 / 19 / 21 | never |
| Maren Voss | 103 | 63 | 98% | 0 / 4 / 19 / 39 | never |
| Edda Quill | 99 | 61 | 95% | 12 / 24 / 12 / 10 | never |
| Linna Kesh | 98 | 57 | 91% | 12 / 16 / 16 / 8 | never |
| Tamsin Ferrow | 100 | 50 | 90% | 31 / 5 / 0 / 9 | never |
| Hal Dray | 100 | 45 | 98% | 11 / 4 / 29 / 0 | never |
| Bram Oxley | 103 | 44 | 98% | 20 / 5 / 11 / 7 | never |
| Isaura Vell | 99 | 39 | 92% | 0 / 2 / 17 / 17 | never |
| Ivo Kesh | 105 | 31 | 100% | 0 / 18 / 10 / 3 | never |
| Nessa Pryce | 99 | 27 | 100% | 0 / 4 / 11 / 12 | never |
| Bryn Ashdown (generated) | 0 | 79 | 94% | 44 / 6 / 14 / 10 | never |
| Odo Pell (generated) | 0 | 72 | 96% | 27 / 28 / 14 / 0 | never |
| Kit Reed (generated) | 0 | 70 | 97% | 27 / 16 / 25 / 0 | never |
| Sister Maelis (generated) | 0 | 70 | 97% | 14 / 26 / 6 / 22 | never |
| Wren (generated) | 0 | 69 | 91% | 21 / 17 / 4 / 21 | never |
| Garrick Stone (generated) | 15 | 56 | 98% | 17 / 14 / 14 / 10 | never |
| Lark Penhallow (generated) | 0 | 27 | 100% | 0 / 0 / 9 / 18 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 680 | Gossip, rumours & honesty | Nothing I've heard. Ask someone who's been out that way lately. |
| 350 | Gossip, rumours & honesty | Not a word. I've not been out, and nobody's said. |
| 299 | Gossip, rumours & honesty | Nothing new. You'd know as much as me. |
| 134 | Answers: quests | It went well. I'd go again. |
| 134 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 131 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 127 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 104 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 90 | Answers: quests | I'd rather not go through that again. |
| 80 | Answers: quests | It went badly, and I was there for all of it. |
| 76 | Answers: quests | It got done. That's about all I'll say for it. |
| 70 | Answers: quests | Could have been better. Could have been worse. |
| 64 | Answers: quests | The slip said one thing. The job was another. |
| 61 | Answers: people & relationships | Bryn's all right. |
| 60 | Debrief | The way there |
| 54 | Answers: people & relationships | I don't know Bryn well enough to say. |
| 54 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 54 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 53 | Answers: people & relationships | Garrick's all right. |
| 53 | Debrief | The work |
| 52 | Answers: people & relationships | Sister Maelis's all right. |
| 51 | Answers: people & relationships | Tamsin's all right. |
| 49 | Greetings, goodbyes & excuses | Clerk. |
| 46 | Answers: people & relationships | Wren's all right. |
| 46 | Debrief | Make your case, then stop the needle on the bar. |

