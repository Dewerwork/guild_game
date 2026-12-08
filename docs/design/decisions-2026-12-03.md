# Decisions: Open Questions Answered

3 December 2026. David's answers to the open questions in `claude/feature-status.md`, with the values Claude made up where David asked for them. Checked against the code at `8371754`. Section 3 lists what a Claude Code session should change to apply them.

## 1. The answers

| # | Question | Decision |
| --- | --- | --- |
| 1 | Your screen | 1920 by 1200. Check the window opens at the largest 16:9 size that fits (1920 by 1080 inside the frame) and that the smallest size still reads |
| 2 | Seniority weights for examiner seats | Made up, section 2.1 |
| 3 | Examiner's visit | 7 days, up to 21 seats a season (3 a day) |
| 4 | Why Maren left Saltmarch | Made up, section 2.2 |
| 5 | Is Jory always the Silver Ledger's informer when that threat is drawn? | Yes |
| 6 | Does Hugh's Grey Book count toward the clerk's promotions? | Yes. Inquiries and losing a rank are still open, for when inquiries are designed |
| 7 | Name clashes | The coworker Odo Fenn becomes **Fenn Odo**, so Odo is the last name. Hester Lune becomes **Mirabel Lune**. Odo Pell, Hester Pike and Dunmore Pike keep their names |
| 8 | Exams more than one rank above the file | Allowed, sitting or nominated, as the code does now. The danger table prices it |
| 9 | Prices | Made up, section 2.3 |
| 10 | Rumour inventions, what is tellable, the reputation table, rank titles | Approved as built (with item 14) |
| 11 | Town size | 10 places and 50 named townsfolk for version 1 |
| 11 | Townsfolk at the desk | No. Only to post quests and for death notices, as now |
| 11 | Onboarding | Explained in section 2.4; waiting on David's answer |
| 12 | Custom quests and the quota | A custom quest counts toward the quota whatever its outcome. This replaces CUS-7 in `claude/regional-map-requirements.md` |
| 12 | "Close enough to find the site" | Decided in the region development phase |
| 13 | Art questions | David is handling the art. Closed here |
| 14 | Draft content | Everything marked `draft` is approved |

## 2. Values Claude made up

### 2.1 Seniority for examiner seats

Completed quests count most, then years adventuring before joining, then weeks in the guild:

| Key | Was | Now |
| --- | --- | --- |
| `examiner.seniority.per_quest` | 3 | 4 |
| `examiner.seniority.per_year_before` | 4 | 2 |
| `examiner.seniority.per_week` | 1 | 1 |

A year spent elsewhere is worth half a quest done here. Ties still go to the earliest nomination.

### 2.2 Why Maren left Saltmarch

The Saltmarch guildmaster, **Aldous Crane**, sells passes at the C exam. He cannot buy the visiting examiner, so he buys the proctor of the exam's first part, the field trial, and a candidate who pays is marked through it whatever happens.

Last autumn a wool merchant's son, **Piers Danning**, bought his pass. Crane sent him out on his first C job, a barrow clearance on the Gull Point road, and ordered Maren to lead it so that a famous name would stand behind the new rank. Maren had seen Piers in the yard and knew he was nowhere near C. She refused the job, went to Crane, and told him she knew what the pass had cost. Crane answered that the song made her hard to touch, but her father's mooring licence in the harbour was his to renew. Maren sold her horse the next day and walked inland. She has told nobody, because she has no proof, and because she half blames herself for not saying it to the Chapter.

The job went out under another leader. Piers came back from it; one of the party did not.

What this gives the story beats:

- It fits her sheet: a quest she refused, and a falling-out with the guildmaster she will not explain.
- Thava Sorn was examining at Saltmarch that week and suspects the passes (her sheet). On her second visit she asks the clerk what Maren knows.
- Maren tells the clerk only with high trust, and only if the clerk asks about Saltmarch directly. Pressing her before then is a held-back answer, not a lie: she is honest.
- If the clerk passes it to Thava, Thava takes it to the Chapter. That beat can wait on inquiries, as the other Thava beats do.
- The dead party member is a small weight Maren carries, the same as the two the song leaves out.

### 2.3 Prices

The clerk earns little at first: 5 copper commission a quest at a quota of 3 a week, plus 5 on sales. Living costs should bite without sinking a careful clerk.

**Living, per week:**

| Key | Was | Now | Why |
| --- | --- | --- | --- |
| `living.rent_per_week` | 6 | 5 | A small guild room over the hall, at a staff rate |
| `living.food_per_week` | 4 | 5 | Two meals a day from the hall's kitchen |

Ten copper a week in all, as before, now split evenly.

**Fixtures, from the desk budget** (starting budget 200):

| Fixture | Room | Was | Now |
| --- | --- | --- | --- |
| The oral exam table | Testing Room | 60 | 50 |
| The Long March route | Yard | 40 | 30 |
| The scrying mirror | Magic Room | 120 | 150 |
| Two more beds | Infirmary | 60 | 80 |
| New chalk lines | Magic Room | 40 | 40 |
| The quiet room | Infirmary | 0 | 0 (given by Sister Thole's story, not bought) |

Cheap fixtures that pay back through better exams come first; the mirror and the beds are things to save for.

**Furnishings, from the clerk's purse:** unchanged (3 to 16 copper). They are a week or two of savings each, which is the right size for something that only looks well.

### 2.4 What onboarding means

`claude/game-scope.md` added onboarding as a version 1 system: the game's tutorial, told inside the story instead of with pop-ups. The new clerk's first week is played normally, but someone at the guild walks them through each part of the job as it comes up: seeing a client and posting a quest, pinning the slip, matching and offering a job at the counter, stamping, a debrief, the tracking book, and a first visit to the rooms. Nothing is locked; the guide only points the way, and an experienced player can skip it.

Two things are open:

- **Is it wanted at all?** The alternative is no tutorial, or a short written guide.
- **Who does the guiding?** The scope doc's options are Hugh Tallis (the exam master, dry and exact), a coworker, or someone new, such as the senior clerk the player is replacing on their last week.

## 3. To apply in the code

For a Claude Code session on `claude/pensive-gauss-91me3q`. These are data and name changes; the golden master and old save fixtures will need recording again where names or tuning appear in them, and the pull request should say so.

1. **Tuning**, in both `data/tuning.json` and the tests' fixture where the fixture copies the value: `examiner.visit_days` 7 (keep `seats_per_day` 3), the seniority weights in 2.1, `living.rent_per_week` 5 and `living.food_per_week` 5.
2. **Fixture costs** in `data/fixtures.json`, as in 2.3.
3. **Fenn Odo:** the name in `data/desks.json` and every line that names him (Hugh's sheet and staff records, docs). Change the id `odo_fenn` to `fenn_odo` only if saves and the validator allow it cleanly; the id is not shown to the player.
4. **Mirabel Lune:** the name, short name and signature in `data/staff/hester_lune.json`, every line that names her, and `docs/staff/hester_lune.md`. Rename the id and files to `mirabel_lune` the same way, with a save upgrade step if the save holds the id.
5. **Maren:** add the Saltmarch story to `docs/cast/maren_voss.md` as hidden history, and as guarded or secret backstory facts in her sheet so the honesty rules apply. Write Maren's telling and Thava's beat to match 2.2. Thava's Saltmarch beat stays waiting on inquiries for its ending.
6. **Jory and the Silver Ledger:** make the informer beat unconditional when that threat is drawn. It still waits on the threats.
7. **Hugh's Grey Book:** record that it counts toward promotions; the beat stays waiting until the career review reads it. When it is built, a good Grey Book entry counts as a good mark in the review.
8. **Draft flags:** clear every `"draft": true` in `data/` and `docs/`, and the draft notes in the README's status table, so `GameData.warnings()` no longer lists them.
9. **Custom quests and the quota:** update CUS-7 in `claude/regional-map-requirements.md` (a project doc, not in the repository).
10. **The window:** on a 1920 by 1200 screen, check the opening size and take a screenshot at the smallest size.
