# Transcript report: Misremembering

Made by `tools/transcript_dump.gd` at commit 9a001dc with misremembering on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 109 | 0% | 100% | 50 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 187 | 62% | 98% | 11298 | 94% | 99% | 201 | 33% |
| Asides & stage directions | 181 | 29% | 78% | 388 | 43% | 43% | 31 | 0% |
| Answers: people & relationships | 87 | 0% | 63% | 6960 | 87% | 80% | 475 | 32% |
| Answers: quests | 120 | 0% | 41% | 5257 | 93% | 64% | 159 | 77% |
| Kit & pay offers | 36 | 11% | 0% | 0 |  |  |  |  |
| Traders | 1501 | 81% | 0% | 1453 | 82% | 0% |  |  |
| Answers: about themselves | 38 | 8% | 32% | 2611 | 69% | 54% | 216 | 73% |
| Clerk's lines | 11803 | 82% |  | 39173 | 94% |  |  |  |
| Overheard: generic scenes | 529 | 48% | 100% | 373 | 53% | 100% | 81 | 40% |
| Openers (what's on their mind) | 110 | 3% | 31% | 779 | 16% | 40% | 436 | 31% |
| Debrief | 10193 | 55% | 0% | 9404 | 56% | 0% |  |  |
| Work, requests & refusals | 712 | 49% | 2% | 2760 | 84% | 55% | 100 | 38% |
| Greetings, goodbyes & excuses | 234 | 33% | 4% | 6033 | 96% | 58% | 83 | 67% |
| Overheard: written pair scenes | 33 | 0% | 0% | 27 | 0% | 0% | 93 | 14% |
| Quest intake (clients) | 8736 | 39% | 0% | 8635 | 38% | 0% |  |  |
| Sign-up | 451 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 851 | 60% | 0% | 857 | 64% | 0% |  |  |
| Story scenes | 442 | 0% | 0% | 380 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 6 | 0% | 0% |  |  |
| Promises | 5 | 0% | 80% | 0 |  |  | 78 | 3% |
| Advice | 135 | 41% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 74 | 8% | 0% | 112 | 29% | 0% |  |  |
| Replies to what's on their mind | 57 | 42% | 100% | 358 | 93% | 100% | 4 | 100% |
| Stances | 83 | 0% | 52% | 520 | 1% | 53% | 260 | 45% |
| Links | 0 |  |  | 23 | 0% | 74% | 28 | 25% |
| Hall glimpses | 0 |  |  | 0 |  |  | 12 | 67% |
| **All lines** | 36707 | 58% | 4% | 97881 | 81% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 100 | 3239 | 26% | 330 / 247 / 169 / 108 | 31 (7 of 7) |
| Tamsin Ferrow | 100 | 2236 | 26% | 309 / 149 / 82 / 41 | 27 (5 of 5) |
| Edda Quill | 99 | 2235 | 31% | 222 / 237 / 134 / 96 | 45 (6 of 7) |
| Corvin Ashby | 114 | 1973 | 31% | 301 / 174 / 84 / 47 | 19 (6 of 6) |
| Hal Dray | 100 | 1621 | 33% | 254 / 190 / 64 / 35 | 26 (7 of 8) |
| Nessa Pryce | 99 | 1611 | 35% | 97 / 256 / 127 / 87 | 58 (7 of 8) |
| Dunmore Pike | 102 | 1322 | 37% | 96 / 238 / 105 / 55 | 52 (5 of 7) |
| Isaura Vell | 99 | 1236 | 45% | 0 / 260 / 203 / 89 | 63 (7 of 8) |
| Maren Voss | 103 | 1164 | 37% | 0 / 222 / 123 / 84 | 47 (4 of 5) |
| Bram Oxley | 103 | 1133 | 44% | 210 / 148 / 122 / 24 | 46 (4 of 7) |
| Linna Kesh | 98 | 908 | 45% | 164 / 194 / 24 / 30 | 44 (5 of 6) |
| Ivo Kesh | 105 | 664 | 41% | 106 / 123 / 32 / 11 | 44 (3 of 5) |
| Sister Maelis (generated) | 0 | 3130 | 22% | 353 / 172 / 106 / 50 | 16 (8 of 8) |
| Garrick Stone (generated) | 15 | 3114 | 22% | 301 / 217 / 109 / 56 | 20 (7 of 8) |
| Odo Pell (generated) | 0 | 2831 | 21% | 378 / 106 / 84 / 31 | 19 (8 of 8) |
| Bryn Ashdown (generated) | 0 | 2280 | 24% | 351 / 103 / 65 / 33 | 9 (7 of 8) |
| Wren (generated) | 0 | 1928 | 29% | 287 / 103 / 115 / 48 | 25 (6 of 8) |
| Kit Reed (generated) | 0 | 1874 | 27% | 290 / 121 / 61 / 29 | 23 (6 of 8) |
| Lark Penhallow (generated) | 0 | 1568 | 27% | 0 / 0 / 285 / 146 | 75 (8 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Corvin Ashby | 114 | 89 | 94% | 13 / 26 / 11 / 34 | never |
| Dunmore Pike | 102 | 82 | 98% | 0 / 32 / 28 / 20 | never |
| Maren Voss | 103 | 79 | 96% | 0 / 7 / 19 / 50 | never |
| Hob Garrity | 100 | 74 | 95% | 26 / 8 / 19 / 17 | never |
| Tamsin Ferrow | 100 | 59 | 90% | 31 / 9 / 4 / 9 | never |
| Edda Quill | 99 | 56 | 95% | 12 / 24 / 7 / 10 | never |
| Linna Kesh | 98 | 54 | 91% | 12 / 16 / 16 / 5 | never |
| Hal Dray | 100 | 52 | 96% | 11 / 3 / 22 / 14 | never |
| Bram Oxley | 103 | 44 | 98% | 20 / 5 / 11 / 7 | never |
| Ivo Kesh | 105 | 39 | 100% | 0 / 26 / 10 / 3 | never |
| Isaura Vell | 99 | 36 | 94% | 0 / 2 / 21 / 11 | never |
| Nessa Pryce | 99 | 27 | 100% | 0 / 6 / 11 / 10 | never |
| Bryn Ashdown (generated) | 0 | 82 | 91% | 44 / 6 / 14 / 11 | never |
| Kit Reed (generated) | 0 | 72 | 99% | 27 / 19 / 25 / 0 | never |
| Odo Pell (generated) | 0 | 71 | 96% | 27 / 28 / 13 / 0 | never |
| Wren (generated) | 0 | 68 | 97% | 21 / 17 / 4 / 24 | never |
| Sister Maelis (generated) | 0 | 64 | 98% | 14 / 26 / 6 / 17 | never |
| Garrick Stone (generated) | 15 | 43 | 100% | 17 / 6 / 7 / 13 | never |
| Lark Penhallow (generated) | 0 | 27 | 100% | 0 / 0 / 9 / 18 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 688 | Gossip, rumours & honesty | Nothing I've heard. Ask someone who's been out that way lately. |
| 350 | Gossip, rumours & honesty | Not a word. I've not been out, and nobody's said. |
| 299 | Gossip, rumours & honesty | Nothing new. You'd know as much as me. |
| 134 | Answers: quests | It went well. I'd go again. |
| 134 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 131 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 127 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 104 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 90 | Answers: quests | I'd rather not go through that again. |
| 80 | Answers: quests | It went badly, and I was there for all of it. |
| 73 | Answers: quests | It got done. That's about all I'll say for it. |
| 70 | Answers: quests | Could have been better. Could have been worse. |
| 64 | Answers: quests | The slip said one thing. The job was another. |
| 61 | Answers: people & relationships | Bryn's all right. |
| 60 | Debrief | The way there |
| 54 | Answers: people & relationships | I don't know Bryn well enough to say. |
| 54 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 54 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 53 | Answers: people & relationships | Garrick's all right. |
| 53 | Debrief | The work |
| 51 | Answers: people & relationships | Tamsin's all right. |
| 49 | Greetings, goodbyes & excuses | Clerk. |
| 46 | Debrief | Make your case, then stop the needle on the bar. |
| 46 | Greetings, goodbyes & excuses | Morning, clerk. |
| 46 | Work, requests & refusals | Whatever's going. I'm not fussy. |

## Misremembering

Summed over the campaigns: the memories people held at the end of something they were at, and how many had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, or passed on to someone else, in a version other than how it went.

| | Random | Curious |
| --- | ---: | ---: |
| Memories of something they were at | 6686 | 5686 |
| Drifted with them | 351 | 175 |
| Told the clerk in their version | 8 | 20 |
| Passed on in their version | 70 | 34 |

