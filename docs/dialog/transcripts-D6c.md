# Transcript report: D6, third batch

Made by `tools/transcript_dump.gd` at commit d8169b0 with the third batch of stage D6 on top (the commit that adds this report): 8 campaigns of 4 months, as the dialog audit read (seeds 3, 7, 11, 21, 22, 23, 24, 25), each played by the random player and by the curious player (`tools/curious_player.gd`), every exchange that could be overheard listened in on. Every line said is counted: in chats, at the desk, overheard, and in story notices. A line "heard 3+ times" is one whose words came up three times or more in the same campaign. "Generic" is the shared bank: `data/lines/generic.json`, the default voice and `data/lines/exchanges.json`. Whether a line is bad or clunky is not counted here: that is graded by hand, from the transcripts the tool keeps.

## By category

| Category | Random: heard | 3+ times | generic | Curious: heard | 3+ times | generic | Written | Written heard |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Overheard: gossip | 74 | 0% | 100% | 56 | 0% | 100% | 3 | 0% |
| Gossip, rumours & honesty | 156 | 53% | 94% | 2754 | 77% | 95% | 201 | 35% |
| Asides & stage directions | 83 | 0% | 41% | 239 | 14% | 46% | 36 | 0% |
| Answers: people & relationships | 82 | 0% | 72% | 6348 | 90% | 94% | 491 | 28% |
| Answers: quests | 121 | 6% | 54% | 2824 | 80% | 82% | 212 | 63% |
| Kit & pay offers | 27 | 26% | 0% | 0 |  |  |  |  |
| Traders | 1490 | 80% | 0% | 1458 | 83% | 0% |  |  |
| Answers: about themselves | 51 | 6% | 24% | 4885 | 81% | 81% | 253 | 68% |
| Clerk's lines | 11870 | 82% |  | 33672 | 93% |  |  |  |
| Overheard: generic scenes | 0 |  |  | 0 |  |  | 81 | 0% |
| Openers (what's on their mind) | 113 | 3% | 50% | 924 | 17% | 61% | 480 | 31% |
| Debrief | 10098 | 54% | 0% | 8550 | 55% | 0% |  |  |
| Work, requests & refusals | 555 | 46% | 2% | 2978 | 81% | 74% | 124 | 38% |
| Greetings, goodbyes & excuses | 245 | 37% | 4% | 5818 | 94% | 49% | 135 | 54% |
| Overheard: written pair scenes | 27 | 0% | 0% | 22 | 0% | 0% | 93 | 11% |
| Quest intake (clients) | 8774 | 38% | 0% | 8302 | 37% | 0% |  |  |
| Sign-up | 459 | 0% | 0% | 423 | 0% | 0% |  |  |
| Staff talk | 792 | 58% | 0% | 858 | 62% | 0% |  |  |
| Story scenes | 422 | 0% | 0% | 346 | 0% | 0% |  |  |
| Farewells & last words | 0 |  |  | 4 | 25% | 0% |  |  |
| Promises | 6 | 0% | 33% | 0 |  |  | 78 | 5% |
| Advice | 187 | 48% | 100% | 0 |  |  | 6 | 100% |
| Kin at the desk | 108 | 8% | 0% | 106 | 9% | 0% |  |  |
| Replies to what's on their mind | 58 | 43% | 100% | 316 | 94% | 100% | 4 | 100% |
| Plain filler | 15 | 0% | 100% | 3106 | 86% | 100% | 15 | 100% |
| Stances | 69 | 0% | 54% | 265 | 0% | 45% | 283 | 39% |
| Links | 0 |  |  | 23 | 0% | 83% | 28 | 21% |
| Hall glimpses | 164 | 2% | 100% | 94 | 0% | 100% | 33 | 52% |
| Turning points | 141 | 0% | 0% | 149 | 0% | 0% |  |  |
| **All lines** | 36187 | 57% | 3% | 84520 | 78% | 29% |  |  |

## Running dry: the curious player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Hob Garrity | 100 | 2533 | 39% | 415 / 305 / 195 / 73 | 43 (7 of 7) |
| Corvin Ashby | 114 | 2194 | 35% | 343 / 223 / 141 / 53 | 40 (5 of 6) |
| Tamsin Ferrow | 100 | 2024 | 35% | 385 / 160 / 96 / 69 | 33 (4 of 5) |
| Edda Quill | 99 | 1700 | 45% | 263 / 232 / 182 / 82 | 64 (5 of 7) |
| Bram Oxley | 103 | 1297 | 48% | 272 / 211 / 78 / 62 | 50 (3 of 7) |
| Hal Dray | 100 | 1281 | 54% | 319 / 265 / 84 / 25 | 52 (4 of 8) |
| Isaura Vell | 99 | 1262 | 55% | 0 / 318 / 197 / 180 | 82 (5 of 8) |
| Dunmore Pike | 102 | 1074 | 60% | 105 / 252 / 171 / 121 | 94 (4 of 7) |
| Nessa Pryce | 99 | 1041 | 55% | 108 / 215 / 148 / 103 | 77 (3 of 8) |
| Ivo Kesh | 105 | 917 | 41% | 105 / 195 / 39 / 40 | 52 (3 of 5) |
| Maren Voss | 103 | 916 | 55% | 0 / 265 / 106 / 137 | 103 (4 of 5) |
| Linna Kesh | 98 | 760 | 59% | 196 / 173 / 35 / 45 | 60 (3 of 6) |
| Odo Pell (generated) | 0 | 2188 | 36% | 470 / 141 / 90 / 85 | 28 (8 of 8) |
| Garrick Stone (generated) | 15 | 2147 | 37% | 371 / 253 / 141 / 37 | 31 (7 of 8) |
| Sister Maelis (generated) | 0 | 2108 | 37% | 435 / 157 / 108 / 79 | 25 (8 of 8) |
| Kit Reed (generated) | 0 | 1857 | 38% | 367 / 178 / 143 / 14 | 45 (6 of 8) |
| Wren (generated) | 0 | 1680 | 38% | 325 / 151 / 128 / 26 | 35 (5 of 8) |
| Bryn Ashdown (generated) | 0 | 1538 | 39% | 444 / 98 / 44 / 17 | 15 (7 of 8) |
| Lark Penhallow (generated) | 0 | 1200 | 40% | 0 / 0 / 350 / 133 | 84 (7 of 8) |

## Running dry: the random player

Each person's lines in chats over the 8 campaigns: heard, fresh (words not heard from them before in that campaign), fresh lines by month, and the day they ran dry: the first day on which more than half of their lines in the 14 days before were ones heard already (at least 6 lines), as the median over the campaigns where it happened, with how many of the campaigns that was.

| Person | Own lines | Heard | Fresh | Fresh, months 1 / 2 / 3 / 4 | Ran dry (day) |
| --- | ---: | ---: | ---: | --- | --- |
| Corvin Ashby | 114 | 85 | 93% | 12 / 25 / 23 / 19 | never |
| Hob Garrity | 100 | 81 | 95% | 21 / 15 / 18 / 23 | never |
| Edda Quill | 99 | 79 | 92% | 4 / 27 / 24 / 18 | never |
| Dunmore Pike | 102 | 69 | 99% | 6 / 12 / 23 / 27 | never |
| Ivo Kesh | 105 | 62 | 94% | 4 / 15 / 21 / 18 | never |
| Tamsin Ferrow | 100 | 57 | 91% | 25 / 18 / 9 / 0 | never |
| Hal Dray | 100 | 55 | 91% | 8 / 12 / 9 / 21 | never |
| Isaura Vell | 99 | 36 | 100% | 0 / 10 / 11 / 15 | never |
| Bram Oxley | 103 | 35 | 97% | 15 / 13 / 6 / 0 | never |
| Maren Voss | 103 | 32 | 100% | 0 / 11 / 10 / 11 | never |
| Nessa Pryce | 99 | 27 | 78% | 0 / 12 / 9 / 0 | 69 (1 of 2) |
| Linna Kesh | 98 | 25 | 88% | 8 / 12 / 2 / 0 | never |
| Odo Pell (generated) | 0 | 96 | 95% | 27 / 32 / 11 / 21 | never |
| Kit Reed (generated) | 0 | 90 | 99% | 27 / 25 / 20 / 17 | never |
| Bryn Ashdown (generated) | 0 | 83 | 90% | 46 / 3 / 13 / 13 | never |
| Wren (generated) | 0 | 70 | 91% | 17 / 18 / 14 / 15 | never |
| Garrick Stone (generated) | 15 | 62 | 97% | 19 / 15 / 12 / 14 | never |
| Lark Penhallow (generated) | 0 | 55 | 93% | 0 / 0 / 27 / 24 | never |
| Sister Maelis (generated) | 0 | 52 | 96% | 14 / 19 / 10 / 7 | never |

## Said most often in one campaign: the curious player

| Times | Category | Line |
| ---: | --- | --- |
| 90 | Answers: quests | It went well. I'd go again. |
| 85 | Answers: about themselves | Never better. Bored, mostly. |
| 80 | Answers: quests | Good job, that one. I'm still pleased with it. |
| 79 | Answers: about themselves | Fit as a fiddle. Ready when you are. |
| 79 | Answers: about themselves | Well enough. Better with a job to do. |
| 70 | Greetings, goodbyes & excuses | Is that the time? I've things to see to. |
| 69 | Greetings, goodbyes & excuses | I should be getting on, clerk. |
| 69 | Greetings, goodbyes & excuses | That's me talked out, I think. Another day. |
| 68 | Answers: quests | I'd rather not go through that again. |
| 67 | Answers: people & relationships | Odo and I have been through a thing or two. |
| 64 | Answers: about themselves | Same as yesterday, more or less. |
| 64 | Work, requests & refusals | Nothing I won't do, if it pays. |
| 61 | Work, requests & refusals | Nothing comes to mind. Send me where you need me. |
| 60 | Plain filler | I've told you what there is to tell about that one. |
| 59 | Answers: quests | It got done. That's about all I'll say for it. |
| 57 | Answers: quests | Could have been better. Could have been worse. |
| 57 | Debrief | The way there |
| 55 | Gossip, rumours & honesty | It's been quiet. Nobody's said anything to me. |
| 54 | Answers: people & relationships | Wren's all right. |
| 54 | Answers: quests | It went badly, and I was there for all of it. |
| 54 | Gossip, rumours & honesty | Nothing worth repeating. |
| 53 | Plain filler | That's all there is on that one. |
| 52 | Answers: about themselves | There's not much to tell. |
| 51 | Answers: quests | The slip said one thing. The job was another. |
| 51 | Gossip, rumours & honesty | I don't listen to talk, and I don't pass it on. |

## Misremembering

Summed over the campaigns: the memories people held at the end of something they were at, and how many had drifted with them (`Misremember`); and the accounts of something someone was at that they told the clerk, or passed on to someone else, in a version other than how it went.

| | Random | Curious |
| --- | ---: | ---: |
| Memories of something they were at | 6445 | 5368 |
| Drifted with them | 324 | 210 |
| Told the clerk in their version | 9 | 19 |
| Passed on in their version | 72 | 63 |

## Turning points

Summed over the campaigns: the turning points that came (`Turns`, `data/turns/`), and the lines said afterwards in their new words, in place of the lines they replaced.

| | Random | Curious |
| --- | ---: | ---: |
| Turning points that came | 38 | 40 |
| Lines said in their new words | 21 | 277 |

Campaigns each came in (random, curious):

- `bram_oxley.his_own_chair`: 1, 1
- `bram_oxley.stood_in_front`: 2, 1
- `corvin_ashby.dropping_the_act`: 1, 0
- `corvin_ashby.no_songs`: 1, 0
- `dunmore_pike.new_post`: 3, 2
- `dunmore_pike.speaking_up`: 2, 3
- `edda_quill.the_second_name`: 3, 4
- `hal_dray.passing_through`: 1, 0
- `hal_dray.too_far_ahead`: 2, 3
- `hal_dray.what_its_for`: 1, 0
- `hob_garrity.last_season`: 0, 2
- `hob_garrity.one_too_many`: 1, 3
- `isaura_vell.field_notes`: 1, 4
- `isaura_vell.nobody_listening`: 1, 0
- `isaura_vell.short_lives`: 3, 2
- `ivo_kesh.the_joke_he_kept`: 2, 2
- `linna_kesh.a_second_plan`: 2, 0
- `linna_kesh.not_an_error`: 1, 3
- `maren_voss.goats_included`: 1, 2
- `maren_voss.turning_back`: 3, 2
- `maren_voss.worth_training`: 1, 0
- `nessa_pryce.done_waiting`: 2, 2
- `nessa_pryce.her_mothers_work`: 1, 3
- `tamsin_ferrow.held_the_door`: 2, 0
- `tamsin_ferrow.the_empty_chair`: 0, 1

