# Transcript report: D0 baseline, before any dialog stage

Made by `tools/transcript_dump.gd` at commit 179a61f: 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 142 | 31% | 100% | 140 | 41% | 100% | 3 | 100% |
| Gossip, rumours & honesty | 184 | 60% | 94% | 13917 | 94% | 99% | 195 | 39% |
| Asides & stage directions | 451 | 19% | 88% | 4980 | 94% | 72% | 31 | 0% |
| Answers: people & relationships | 93 | 0% | 70% | 10560 | 88% | 70% | 475 | 45% |
| Answers: quests | 62 | 0% | 53% | 5648 | 83% | 59% | 159 | 77% |
| Kit & pay offers | 20 | 0% | 0% | 0 |  |  |  |  |
| Traders | 1413 | 79% | 0% | 1472 | 82% | 0% |  |  |
| Answers: about themselves | 30 | 10% | 37% | 3083 | 78% | 62% | 204 | 73% |
| Clerk's lines | 10749 | 83% |  | 39398 | 96% |  |  |  |
| Overheard: generic scenes | 384 | 39% | 100% | 378 | 48% | 100% | 81 | 38% |
| Openers (what's on their mind) | 150 | 0% | 52% | 1224 | 16% | 56% | 436 | 32% |
| Debrief | 9172 | 54% | 0% | 10040 | 58% | 0% |  |  |
| Work, requests & refusals | 638 | 49% | 1% | 2500 | 83% | 40% | 99 | 37% |
| Greetings, goodbyes & excuses | 240 | 33% | 6% | 6234 | 98% | 57% | 83 | 69% |
| Overheard: written pair scenes | 17 | 0% | 0% | 30 | 0% | 0% | 93 | 10% |
| Quest intake (clients) | 8173 | 38% | 0% | 8665 | 38% | 0% |  |  |
| Sign-up | 415 | 0% | 0% | 430 | 0% | 0% |  |  |
| Staff talk | 814 | 62% | 0% | 867 | 64% | 0% |  |  |
| Story scenes | 384 | 0% | 0% | 356 | 0% | 0% |  |  |
| Promises | 6 | 0% | 67% | 0 |  |  | 78 | 5% |
| Advice | 126 | 34% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 94 | 7% | 0% | 105 | 14% | 0% |  |  |
| **All lines** | 33757 | 58% | 4% | 110027 | 83% | 33% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 87 | 3702 | 27% | 344 / 251 / 239 / 150 | 21 (7 of 7) |
| Tamsin Ferrow | 87 | 3443 | 22% | 359 / 195 / 145 / 65 | 27 (5 of 5) |
| Corvin Ashby | 99 | 2749 | 27% | 321 / 230 / 127 / 75 | 19 (6 of 6) |
| Edda Quill | 86 | 2677 | 29% | 245 / 261 / 125 / 149 | 34 (6 of 7) |
| Hal Dray | 88 | 1985 | 33% | 244 / 202 / 126 / 81 | 29 (6 of 8) |
| Maren Voss | 90 | 1971 | 31% | 0 / 290 / 185 / 137 | 48 (5 of 6) |
| Ivo Kesh | 93 | 1567 | 24% | 107 / 100 / 99 / 72 | 40 (3 of 5) |
| Nessa Pryce | 86 | 1367 | 41% | 97 / 235 / 116 / 107 | 53 (7 of 8) |
| Dunmore Pike | 89 | 1337 | 42% | 89 / 264 / 137 / 71 | 51 (6 of 7) |
| Linna Kesh | 85 | 1308 | 38% | 135 / 189 / 83 / 90 | 36 (3 of 6) |
| Bram Oxley | 90 | 1212 | 40% | 228 / 161 / 60 / 37 | 35 (4 of 7) |
| Isaura Vell | 87 | 1086 | 42% | 0 / 223 / 149 / 79 | 59 (5 of 7) |
| Bryn Ashdown (generated) | 0 | 3399 | 20% | 354 / 123 / 116 / 85 | 10 (8 of 8) |
| Odo Pell (generated) | 0 | 3338 | 22% | 389 / 124 / 142 / 67 | 18 (8 of 8) |
| Sister Maelis (generated) | 0 | 2853 | 25% | 362 / 147 / 136 / 66 | 19 (8 of 8) |
| Garrick Stone (generated) | 0 | 2571 | 27% | 318 / 204 / 115 / 55 | 18 (7 of 8) |
| Wren (generated) | 0 | 2494 | 30% | 294 / 190 / 160 / 98 | 24 (7 of 8) |
| Lark Penhallow (generated) | 0 | 1920 | 26% | 0 / 0 / 259 / 247 | 74 (8 of 8) |
| Kit Reed (generated) | 0 | 1571 | 28% | 275 / 96 / 48 / 27 | 19 (5 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Ivo Kesh | 93 | 75 | 89% | 11 / 13 / 17 / 26 | never |
| Nessa Pryce | 86 | 72 | 96% | 0 / 29 / 12 / 28 | never |
| Dunmore Pike | 89 | 59 | 88% | 2 / 19 / 20 / 11 | never |
| Corvin Ashby | 99 | 50 | 94% | 14 / 21 / 10 / 2 | never |
| Tamsin Ferrow | 87 | 46 | 96% | 33 / 4 / 7 / 0 | never |
| Maren Voss | 90 | 44 | 98% | 0 / 20 / 15 / 8 | never |
| Edda Quill | 86 | 37 | 100% | 9 / 12 / 9 / 7 | never |
| Hal Dray | 88 | 32 | 97% | 5 / 12 / 2 / 12 | never |
| Hob Garrity | 87 | 29 | 93% | 5 / 11 / 9 / 2 | never |
| Linna Kesh | 85 | 28 | 96% | 4 / 9 / 8 / 6 | never |
| Isaura Vell | 87 | 15 | 100% | 0 / 13 / 2 / 0 | never |
| Bram Oxley | 90 | 10 | 100% | 5 / 4 / 0 / 1 | never |
| Odo Pell (generated) | 0 | 96 | 93% | 27 / 41 / 8 / 13 | never |
| Bryn Ashdown (generated) | 0 | 90 | 94% | 34 / 0 / 19 / 32 | never |
| Garrick Stone (generated) | 0 | 55 | 91% | 20 / 13 / 17 / 0 | never |
| Kit Reed (generated) | 0 | 54 | 91% | 24 / 0 / 16 / 9 | never |
| Lark Penhallow (generated) | 0 | 49 | 96% | 0 / 0 / 33 / 14 | never |
| Sister Maelis (generated) | 0 | 46 | 96% | 6 / 6 / 12 / 20 | never |
| Wren (generated) | 0 | 38 | 92% | 16 / 8 / 8 / 3 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 896 | Gossip, rumours & honesty | Nothing I've heard. Ask someone who's been out that way lately. |
| 463 | Gossip, rumours & honesty | Not a word. I've not been out, and nobody's said. |
| 385 | Gossip, rumours & honesty | Nothing new. You'd know as much as me. |
| 129 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 127 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 126 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 64 | Answers: people & relationships | Sister Maelis's all right. |
| 63 | Debrief | The way there |
| 60 | Answers: people & relationships | Wren's all right. |
| 60 | Greetings, goodbyes & excuses | Morning, clerk. |
| 59 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 59 | Greetings, goodbyes & excuses | Clerk. |
| 57 | Answers: people & relationships | Bryn's all right. |
| 55 | Answers: quests | "that job"? That was a while back. It's gone a bit hazy. |
| 54 | Answers: quests | It went well. I'd go again. |
| 54 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |
| 53 | Answers: people & relationships | Odo's all right. |
| 53 | Answers: quests | Can't say much about it now. It was last month. |
| 53 | Debrief | The work |
| 52 | Greetings, goodbyes & excuses | Hello again. |
| 51 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |
| 51 | Work, requests & refusals | Whatever's going. I'm not fussy. |
| 49 | Answers: about themselves | You've heard my stories, clerk. I'll not bore you twice. |
| 49 | Answers: people & relationships | Garrick's all right. |
| 49 | Gossip, rumours & honesty | Nothing worth repeating. |

