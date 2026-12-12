# Transcript report: D3

Made by `tools/transcript_dump.gd` at commit f157295 with stage D3 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 97 | 0% | 100% | 64 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 185 | 65% | 97% | 11570 | 94% | 99% | 201 | 30% |
| Asides & stage directions | 179 | 35% | 74% | 411 | 46% | 49% | 31 | 0% |
| Answers: people & relationships | 71 | 0% | 62% | 7166 | 88% | 81% | 475 | 31% |
| Answers: quests | 115 | 4% | 37% | 5398 | 94% | 64% | 159 | 77% |
| Kit & pay offers | 27 | 22% | 0% | 0 |  |  |  |  |
| Traders | 1527 | 81% | 0% | 1464 | 82% | 0% |  |  |
| Answers: about themselves | 35 | 3% | 26% | 2670 | 71% | 55% | 216 | 71% |
| Clerk's lines | 12094 | 83% |  | 39854 | 94% |  |  |  |
| Overheard: generic scenes | 537 | 51% | 100% | 436 | 67% | 100% | 81 | 37% |
| Openers (what's on their mind) | 158 | 0% | 47% | 1108 | 15% | 58% | 436 | 33% |
| Debrief | 10365 | 56% | 0% | 9518 | 56% | 0% |  |  |
| Work, requests & refusals | 700 | 51% | 2% | 2854 | 84% | 55% | 100 | 38% |
| Greetings, goodbyes & excuses | 281 | 31% | 3% | 6394 | 97% | 58% | 83 | 67% |
| Overheard: written pair scenes | 36 | 0% | 0% | 30 | 0% | 0% | 93 | 14% |
| Quest intake (clients) | 8928 | 39% | 0% | 8672 | 38% | 0% |  |  |
| Sign-up | 451 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 787 | 56% | 0% | 849 | 65% | 0% |  |  |
| Story scenes | 435 | 0% | 0% | 397 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 4 | 0% | 0% |  |  |
| Promises | 9 | 0% | 56% | 0 |  |  | 78 | 4% |
| Advice | 136 | 42% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 90 | 18% | 0% | 106 | 21% | 0% |  |  |
| Replies to what's on their mind | 40 | 35% | 100% | 212 | 90% | 100% | 4 | 100% |
| Hall glimpses | 0 |  |  | 0 |  |  | 12 | 67% |
| **All lines** | 37283 | 59% | 4% | 99601 | 82% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 87 | 3360 | 24% | 319 / 249 / 142 / 98 | 29 (7 of 7) |
| Tamsin Ferrow | 87 | 2461 | 24% | 305 / 139 / 93 / 64 | 27 (5 of 5) |
| Edda Quill | 86 | 2313 | 29% | 221 / 255 / 126 / 69 | 45 (6 of 7) |
| Corvin Ashby | 99 | 1765 | 32% | 297 / 163 / 75 / 29 | 19 (6 of 6) |
| Hal Dray | 88 | 1659 | 34% | 252 / 193 / 87 / 39 | 26 (7 of 8) |
| Nessa Pryce | 86 | 1585 | 33% | 97 / 239 / 118 / 71 | 54 (7 of 8) |
| Maren Voss | 90 | 1304 | 32% | 0 / 222 / 114 / 80 | 47 (4 of 5) |
| Isaura Vell | 87 | 1277 | 43% | 0 / 255 / 210 / 78 | 63 (7 of 8) |
| Dunmore Pike | 89 | 1239 | 38% | 94 / 238 / 105 / 32 | 53 (6 of 7) |
| Bram Oxley | 90 | 1086 | 43% | 208 / 143 / 107 / 11 | 46 (4 of 7) |
| Linna Kesh | 85 | 938 | 45% | 163 / 196 / 40 / 22 | 43 (5 of 6) |
| Ivo Kesh | 93 | 760 | 40% | 106 / 145 / 44 / 11 | 44 (3 of 5) |
| Sister Maelis (generated) | 0 | 3223 | 22% | 354 / 161 / 103 / 78 | 16 (8 of 8) |
| Odo Pell (generated) | 0 | 2915 | 20% | 377 / 101 / 70 / 34 | 19 (8 of 8) |
| Garrick Stone (generated) | 0 | 2816 | 23% | 298 / 208 / 96 / 50 | 17 (7 of 8) |
| Bryn Ashdown (generated) | 0 | 2281 | 23% | 343 / 91 / 59 / 39 | 9 (7 of 8) |
| Wren (generated) | 0 | 2240 | 26% | 287 / 118 / 105 / 71 | 25 (6 of 8) |
| Kit Reed (generated) | 0 | 1865 | 26% | 290 / 113 / 52 / 28 | 23 (6 of 8) |
| Lark Penhallow (generated) | 0 | 1719 | 25% | 0 / 0 / 285 / 142 | 73 (8 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Dunmore Pike | 89 | 124 | 93% | 0 / 39 / 39 / 37 | never |
| Edda Quill | 86 | 76 | 88% | 12 / 26 / 14 / 15 | never |
| Corvin Ashby | 99 | 67 | 91% | 13 / 18 / 12 / 18 | never |
| Ivo Kesh | 93 | 67 | 88% | 0 / 28 / 18 / 13 | never |
| Hob Garrity | 87 | 58 | 88% | 20 / 4 / 9 / 18 | never |
| Bram Oxley | 90 | 57 | 96% | 20 / 13 / 7 / 15 | never |
| Tamsin Ferrow | 87 | 48 | 92% | 29 / 5 / 0 / 10 | never |
| Hal Dray | 88 | 47 | 96% | 11 / 11 / 13 / 10 | never |
| Maren Voss | 90 | 41 | 98% | 0 / 13 / 6 / 21 | never |
| Linna Kesh | 85 | 40 | 98% | 12 / 10 / 12 / 5 | never |
| Isaura Vell | 87 | 34 | 91% | 0 / 13 / 9 / 9 | never |
| Nessa Pryce | 86 | 28 | 93% | 0 / 8 / 9 / 9 | never |
| Odo Pell (generated) | 0 | 77 | 94% | 27 / 26 / 14 / 5 | never |
| Wren (generated) | 0 | 65 | 95% | 17 / 7 / 24 / 14 | never |
| Garrick Stone (generated) | 0 | 61 | 95% | 17 / 6 / 14 / 21 | never |
| Sister Maelis (generated) | 0 | 58 | 97% | 14 / 26 / 7 / 9 | never |
| Bryn Ashdown (generated) | 0 | 51 | 96% | 44 / 2 / 0 / 3 | never |
| Kit Reed (generated) | 0 | 42 | 100% | 27 / 2 / 5 / 8 | never |
| Lark Penhallow (generated) | 0 | 36 | 100% | 0 / 0 / 16 / 20 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 698 | Gossip, rumours & honesty | Nothing I've heard. Ask someone who's been out that way lately. |
| 346 | Gossip, rumours & honesty | Not a word. I've not been out, and nobody's said. |
| 304 | Gossip, rumours & honesty | Nothing new. You'd know as much as me. |
| 135 | Answers: quests | It went well. I'd go again. |
| 133 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 131 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 128 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 105 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 93 | Answers: quests | I'd rather not go through that again. |
| 78 | Answers: quests | It went badly, and I was there for all of it. |
| 77 | Answers: quests | It got done. That's about all I'll say for it. |
| 68 | Answers: quests | Could have been better. Could have been worse. |
| 64 | Answers: quests | The slip said one thing. The job was another. |
| 60 | Answers: people & relationships | Bryn's all right. |
| 60 | Debrief | The way there |
| 57 | Greetings, goodbyes & excuses | Clerk. |
| 56 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 55 | Answers: people & relationships | Sister Maelis's all right. |
| 54 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 53 | Debrief | The work |
| 53 | Greetings, goodbyes & excuses | Morning, clerk. |
| 51 | Answers: people & relationships | Garrick's all right. |
| 51 | Answers: people & relationships | I don't know Bryn well enough to say. |
| 51 | Answers: people & relationships | Tamsin's all right. |
| 51 | Greetings, goodbyes & excuses | Hello again. |

