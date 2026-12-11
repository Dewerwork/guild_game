# Transcript report: D1

Made by `tools/transcript_dump.gd` at commit 7f2eb89 with stage D1 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 72 | 0% | 100% | 80 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 180 | 65% | 96% | 14159 | 96% | 99% | 199 | 33% |
| Asides & stage directions | 143 | 26% | 73% | 430 | 50% | 47% | 31 | 0% |
| Answers: people & relationships | 51 | 0% | 65% | 5376 | 87% | 78% | 475 | 28% |
| Answers: quests | 56 | 0% | 55% | 6470 | 96% | 63% | 159 | 76% |
| Kit & pay offers | 25 | 24% | 0% | 0 |  |  |  |  |
| Traders | 1401 | 79% | 0% | 1543 | 81% | 0% |  |  |
| Answers: about themselves | 24 | 4% | 33% | 3465 | 77% | 60% | 216 | 75% |
| Clerk's lines | 10813 | 83% |  | 42229 | 96% |  |  |  |
| Overheard: generic scenes | 416 | 43% | 100% | 437 | 59% | 100% | 81 | 33% |
| Openers (what's on their mind) | 150 | 0% | 49% | 1224 | 15% | 55% | 436 | 31% |
| Debrief | 9211 | 54% | 0% | 10457 | 58% | 0% |  |  |
| Work, requests & refusals | 656 | 51% | 1% | 2285 | 84% | 41% | 100 | 28% |
| Greetings, goodbyes & excuses | 236 | 31% | 6% | 6822 | 98% | 58% | 83 | 67% |
| Overheard: written pair scenes | 23 | 0% | 0% | 37 | 0% | 0% | 93 | 13% |
| Quest intake (clients) | 8226 | 38% | 0% | 8967 | 39% | 0% |  |  |
| Sign-up | 415 | 0% | 0% | 430 | 0% | 0% |  |  |
| Staff talk | 807 | 61% | 0% | 832 | 63% | 0% |  |  |
| Story scenes | 395 | 0% | 0% | 384 | 0% | 0% |  |  |
| Promises | 6 | 0% | 67% | 0 |  |  | 78 | 5% |
| Advice | 120 | 41% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 88 | 8% | 0% | 86 | 7% | 0% |  |  |
| Hall glimpses | 0 |  |  | 0 |  |  | 12 | 67% |
| **All lines** | 33514 | 58% | 3% | 105713 | 84% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 87 | 2830 | 24% | 271 / 171 / 157 / 80 | 21 (7 of 7) |
| Tamsin Ferrow | 87 | 2723 | 19% | 276 / 121 / 77 / 54 | 21 (5 of 5) |
| Edda Quill | 86 | 2594 | 24% | 185 / 207 / 133 / 102 | 34 (6 of 7) |
| Corvin Ashby | 99 | 2547 | 22% | 252 / 165 / 81 / 61 | 19 (6 of 6) |
| Maren Voss | 90 | 1903 | 26% | 0 / 251 / 114 / 132 | 45 (5 of 6) |
| Hal Dray | 88 | 1802 | 30% | 215 / 148 / 71 / 98 | 26 (6 of 8) |
| Nessa Pryce | 86 | 1437 | 34% | 78 / 199 / 115 / 98 | 53 (7 of 8) |
| Linna Kesh | 85 | 1231 | 30% | 108 / 156 / 49 / 58 | 40 (4 of 6) |
| Bram Oxley | 90 | 1219 | 35% | 178 / 122 / 76 / 52 | 34 (4 of 7) |
| Dunmore Pike | 89 | 1123 | 37% | 71 / 200 / 97 / 53 | 45 (6 of 7) |
| Ivo Kesh | 93 | 1108 | 25% | 88 / 77 / 71 / 37 | 41 (3 of 5) |
| Isaura Vell | 87 | 1036 | 34% | 0 / 164 / 108 / 76 | 59 (5 of 7) |
| Bryn Ashdown (generated) | 0 | 3467 | 15% | 287 / 80 / 96 / 67 | 9 (8 of 8) |
| Odo Pell (generated) | 0 | 3334 | 16% | 326 / 65 / 91 / 55 | 18 (8 of 8) |
| Garrick Stone (generated) | 0 | 2669 | 20% | 267 / 155 / 66 / 59 | 18 (7 of 8) |
| Sister Maelis (generated) | 0 | 2598 | 20% | 295 / 112 / 62 / 50 | 19 (8 of 8) |
| Wren (generated) | 0 | 1969 | 26% | 248 / 128 / 87 / 56 | 23 (7 of 8) |
| Lark Penhallow (generated) | 0 | 1876 | 22% | 0 / 0 / 217 / 197 | 71 (8 of 8) |
| Kit Reed (generated) | 0 | 1666 | 23% | 235 / 62 / 40 / 51 | 17 (5 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Ivo Kesh | 93 | 84 | 86% | 11 / 14 / 19 / 28 | never |
| Dunmore Pike | 89 | 64 | 86% | 2 / 19 / 20 / 14 | never |
| Nessa Pryce | 86 | 64 | 94% | 0 / 28 / 9 / 23 | never |
| Corvin Ashby | 99 | 59 | 90% | 12 / 21 / 17 / 3 | never |
| Tamsin Ferrow | 87 | 50 | 92% | 32 / 6 / 8 / 0 | never |
| Maren Voss | 90 | 39 | 97% | 0 / 20 / 11 / 7 | never |
| Edda Quill | 86 | 36 | 97% | 9 / 12 / 9 / 5 | never |
| Linna Kesh | 85 | 34 | 97% | 4 / 9 / 15 / 5 | never |
| Hal Dray | 88 | 29 | 100% | 5 / 11 / 2 / 11 | never |
| Hob Garrity | 87 | 26 | 100% | 4 / 6 / 6 / 10 | never |
| Isaura Vell | 87 | 15 | 100% | 0 / 13 / 2 / 0 | never |
| Bram Oxley | 90 | 10 | 100% | 5 / 4 / 0 / 1 | never |
| Odo Pell (generated) | 0 | 77 | 95% | 25 / 29 / 6 / 13 | never |
| Bryn Ashdown (generated) | 0 | 64 | 97% | 32 / 0 / 18 / 12 | never |
| Garrick Stone (generated) | 0 | 56 | 95% | 20 / 14 / 16 / 3 | never |
| Kit Reed (generated) | 0 | 52 | 88% | 23 / 0 / 14 / 9 | never |
| Lark Penhallow (generated) | 0 | 35 | 94% | 0 / 0 / 21 / 12 | never |
| Sister Maelis (generated) | 0 | 34 | 94% | 6 / 0 / 12 / 14 | never |
| Wren (generated) | 0 | 33 | 94% | 17 / 5 / 6 / 3 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 1015 | Gossip, rumours & honesty | Nothing I've heard. Ask someone who's been out that way lately. |
| 483 | Gossip, rumours & honesty | Not a word. I've not been out, and nobody's said. |
| 415 | Gossip, rumours & honesty | Nothing new. You'd know as much as me. |
| 187 | Answers: quests | It went well. I'd go again. |
| 143 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 135 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 130 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 126 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 115 | Answers: quests | I'd rather not go through that again. |
| 102 | Answers: quests | It went badly, and I was there for all of it. |
| 84 | Answers: quests | It got done. That's about all I'll say for it. |
| 80 | Answers: quests | Could have been better. Could have been worse. |
| 64 | Debrief | The way there |
| 63 | Answers: quests | The slip said one thing. The job was another. |
| 60 | Greetings, goodbyes & excuses | Clerk. |
| 60 | Greetings, goodbyes & excuses | Morning, clerk. |
| 60 | Work, requests & refusals | Whatever's going. I'm not fussy. |
| 57 | Answers: people & relationships | Garrick's all right. |
| 55 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |
| 55 | Gossip, rumours & honesty | Nothing worth repeating. |
| 54 | Debrief | The work |
| 54 | Work, requests & refusals | Anything that pays. |
| 53 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |
| 52 | Answers: people & relationships | Bryn's all right. |
| 52 | Greetings, goodbyes & excuses | Hello again. |

