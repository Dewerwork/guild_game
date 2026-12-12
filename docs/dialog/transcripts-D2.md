# Transcript report: D2

Made by `tools/transcript_dump.gd` at commit 746ef80 with stage D2 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 130 | 0% | 100% | 68 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 204 | 77% | 99% | 13242 | 96% | 99% | 199 | 31% |
| Asides & stage directions | 166 | 28% | 80% | 384 | 46% | 51% | 31 | 0% |
| Answers: people & relationships | 60 | 0% | 62% | 4859 | 87% | 78% | 475 | 30% |
| Answers: quests | 103 | 6% | 46% | 6044 | 94% | 65% | 159 | 70% |
| Kit & pay offers | 26 | 12% | 0% | 0 |  |  |  |  |
| Traders | 1598 | 80% | 0% | 1475 | 81% | 0% |  |  |
| Answers: about themselves | 30 | 13% | 23% | 3265 | 75% | 60% | 216 | 73% |
| Clerk's lines | 11760 | 82% |  | 39585 | 96% |  |  |  |
| Overheard: generic scenes | 515 | 55% | 100% | 409 | 67% | 100% | 81 | 40% |
| Openers (what's on their mind) | 146 | 0% | 53% | 1120 | 17% | 58% | 436 | 32% |
| Debrief | 9869 | 55% | 0% | 9700 | 56% | 0% |  |  |
| Work, requests & refusals | 709 | 51% | 1% | 2037 | 83% | 43% | 100 | 29% |
| Greetings, goodbyes & excuses | 276 | 31% | 5% | 6301 | 97% | 58% | 83 | 67% |
| Overheard: written pair scenes | 40 | 0% | 0% | 30 | 0% | 0% | 93 | 14% |
| Quest intake (clients) | 8813 | 39% | 0% | 8726 | 38% | 0% |  |  |
| Sign-up | 459 | 0% | 0% | 424 | 0% | 0% |  |  |
| Staff talk | 822 | 59% | 0% | 855 | 65% | 0% |  |  |
| Story scenes | 455 | 0% | 0% | 389 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 4 | 25% | 0% |  |  |
| Promises | 13 | 0% | 38% | 0 |  |  | 78 | 9% |
| Advice | 138 | 46% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 88 | 7% | 0% | 100 | 15% | 0% |  |  |
| Replies to what's on their mind | 43 | 30% | 100% | 206 | 88% | 100% | 4 | 100% |
| Hall glimpses | 0 |  |  | 0 |  |  | 12 | 67% |
| **All lines** | 36463 | 59% | 4% | 99223 | 83% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 87 | 3018 | 23% | 287 / 204 / 123 / 66 | 21 (7 of 7) |
| Tamsin Ferrow | 87 | 2673 | 20% | 282 / 110 / 74 / 68 | 21 (5 of 5) |
| Edda Quill | 86 | 2269 | 25% | 199 / 216 / 103 / 44 | 34 (6 of 7) |
| Corvin Ashby | 99 | 1954 | 27% | 274 / 146 / 62 / 51 | 19 (5 of 6) |
| Hal Dray | 88 | 1636 | 31% | 240 / 166 / 64 / 36 | 30 (8 of 8) |
| Nessa Pryce | 86 | 1377 | 34% | 93 / 208 / 99 / 68 | 52 (6 of 8) |
| Isaura Vell | 87 | 1368 | 36% | 0 / 228 / 196 / 66 | 62 (7 of 8) |
| Maren Voss | 90 | 1323 | 28% | 0 / 201 / 100 / 68 | 47 (4 of 5) |
| Bram Oxley | 90 | 1147 | 38% | 199 / 140 / 69 / 26 | 39 (4 of 7) |
| Dunmore Pike | 89 | 993 | 42% | 88 / 208 / 87 / 35 | 47 (6 of 7) |
| Linna Kesh | 85 | 925 | 39% | 153 / 170 / 29 / 11 | 42 (5 of 6) |
| Ivo Kesh | 93 | 760 | 35% | 95 / 133 / 29 / 7 | 44 (3 of 5) |
| Sister Maelis (generated) | 0 | 3158 | 18% | 310 / 136 / 77 / 60 | 19 (8 of 8) |
| Garrick Stone (generated) | 0 | 3022 | 19% | 273 / 174 / 89 / 46 | 14 (7 of 8) |
| Odo Pell (generated) | 0 | 2897 | 18% | 335 / 80 / 60 / 32 | 16 (8 of 8) |
| Bryn Ashdown (generated) | 0 | 2197 | 21% | 305 / 82 / 46 / 20 | 9 (8 of 8) |
| Wren (generated) | 0 | 2137 | 24% | 258 / 104 / 81 / 60 | 25 (6 of 8) |
| Kit Reed (generated) | 0 | 2112 | 21% | 265 / 101 / 42 / 30 | 25 (6 of 8) |
| Lark Penhallow (generated) | 0 | 1555 | 23% | 0 / 0 / 244 / 119 | 79 (7 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Linna Kesh | 85 | 68 | 96% | 13 / 28 / 16 / 8 | never |
| Hal Dray | 88 | 58 | 90% | 11 / 16 / 18 / 7 | never |
| Ivo Kesh | 93 | 58 | 90% | 0 / 18 / 28 / 6 | never |
| Edda Quill | 86 | 57 | 96% | 15 / 22 / 13 / 5 | never |
| Bram Oxley | 90 | 57 | 98% | 15 / 29 / 3 / 9 | never |
| Tamsin Ferrow | 87 | 56 | 91% | 30 / 5 / 13 / 3 | never |
| Dunmore Pike | 89 | 56 | 98% | 0 / 32 / 8 / 15 | never |
| Hob Garrity | 87 | 54 | 87% | 15 / 9 / 18 / 5 | never |
| Nessa Pryce | 86 | 50 | 92% | 0 / 4 / 21 / 21 | never |
| Corvin Ashby | 99 | 45 | 98% | 10 / 17 / 17 / 0 | never |
| Maren Voss | 90 | 36 | 100% | 0 / 8 / 5 / 23 | never |
| Isaura Vell | 87 | 33 | 100% | 0 / 14 / 12 / 7 | never |
| Odo Pell (generated) | 0 | 108 | 94% | 27 / 27 / 14 / 33 | never |
| Bryn Ashdown (generated) | 0 | 93 | 89% | 45 / 6 / 22 / 10 | never |
| Garrick Stone (generated) | 0 | 63 | 94% | 17 / 10 / 16 / 16 | never |
| Wren (generated) | 0 | 57 | 95% | 17 / 11 / 12 / 14 | never |
| Sister Maelis (generated) | 0 | 44 | 100% | 14 / 12 / 3 / 15 | never |
| Kit Reed (generated) | 0 | 43 | 98% | 27 / 2 / 13 / 0 | never |
| Lark Penhallow (generated) | 0 | 16 | 100% | 0 / 0 / 7 / 9 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 922 | Gossip, rumours & honesty | Nothing I've heard. Ask someone who's been out that way lately. |
| 471 | Gossip, rumours & honesty | Not a word. I've not been out, and nobody's said. |
| 404 | Gossip, rumours & honesty | Nothing new. You'd know as much as me. |
| 164 | Answers: quests | It went well. I'd go again. |
| 136 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 136 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 129 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 123 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 115 | Answers: quests | I'd rather not go through that again. |
| 94 | Answers: quests | It went badly, and I was there for all of it. |
| 87 | Answers: quests | It got done. That's about all I'll say for it. |
| 80 | Answers: quests | The slip said one thing. The job was another. |
| 78 | Answers: quests | Could have been better. Could have been worse. |
| 67 | Answers: people & relationships | Garrick's all right. |
| 63 | Answers: people & relationships | Bryn's all right. |
| 62 | Debrief | The way there |
| 59 | Greetings, goodbyes & excuses | Clerk. |
| 55 | Answers: about themselves | I've told you the most of it already. |
| 54 | Debrief | The work |
| 54 | Greetings, goodbyes & excuses | Morning, clerk. |
| 52 | Answers: people & relationships | Wren's all right. |
| 52 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |
| 52 | Work, requests & refusals | Whatever's going. I'm not fussy. |
| 51 | Greetings, goodbyes & excuses | Hello again. |
| 51 | Work, requests & refusals | Anything that pays. |

