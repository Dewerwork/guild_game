## Stage 2 of the conversation system: relationships and the hall

Seven parts, one commit each, on top of stage 1 (PR #9) and the merged base.

1. **Relationships.** Four one-way feelings per pair (liking, trust, respect, attraction), what each pair are to each other (kin, like kin, feud, grudge, mentor, rivals, close friends, friends) with hysteresis, compatibility, the event rules in `data/relations/events.json`, weekly drift, story conditions and effects. `Chemistry.feeling()` reads liking, so day 1 reads as before.
2. **Hall life.** Seating by liking at four tables of three, one exchange a pair a day from `data/relations/interactions.json`, notable exchanges remembered, feuds and sides, mentors and rivals on the road, the hall drawn by the day's groups.
3. **Overheard talk and talking about people.** Up to three audible exchanges a day under a bubble, the note with recall, the exchange bank (`data/lines/exchanges.json` and sheet `exchanges`), what the pair are to each other in the People answer, whom they would go out with and not, patching things up.
4. **Romance and grief.** Who can be drawn to whom, approaches at a table, courting to couple to wedding with the mode a marriage settles (together, never split, one retires), jealousy, break-ups, grief that stops work and can end a career, leaving together.
5. **Promises and farewells.** Six kinds of promise checked against every dispatch and each morning, the dispatch form's red ink, requests to go out with someone or not to, the goodbye visit the clerk can talk round.
6. **Content, drafted.** Every sheet carries gender, drawn_to, kin and starting feelings; about fifty new lines each, the desk words for requests and farewells, about a hundred written exchanges for the pairs the sheets describe and eighty-one generic ones. All marked `draft`.
7. **Tools.** `tools/relation_report.gd`, the random player listening in, answering the new requests and making promises, and two acceptance scenarios on the real cast.

659 tests pass headless, the rooms work's included.

### Numbers (relation report, seeds 21 to 60, 3-month campaigns, random clerk)

| | Before stage 2 | After |
| --- | --- | --- |
| Parties sent | 4148 | 2620 |
| Average fit | 57.36 | 53.80 |
| Average cohesion | 0.146 | 0.155 |
| Refusals | dread 45, rank 302, solo 57 | dread 27, rank 330, solo 9, grudge 2, grieving 4078 (attempts) |
| Departures | follows 12, story 7 | follows 14, grief 11 |
| Deaths / completed | 580 / 2178 | 384 / 1183 |

Also after: 185 people grieved at some point, 728 exchanges listened in on, patching up tried 19 and worked 8, promises made 47 (kept 14, broken 20), no romance formed, no farewell visits (a random clerk never earns the bond).

Three things these numbers say, left for David to decide rather than retuned here:

- **Grief dominates a random campaign.** With `grief.friend_at` 40 and a death rate this high, most of the roster is grieving most of the time, so the random clerk's attempts are refused and half as many parties go out. A played campaign has far fewer deaths; still, `grief.friend_at` 50 or `grief.days` 5 would soften it.
- **Romance almost never forms.** Attraction grows as the brief says (Corvin toward Tamsin reaches the high forties in a month of shared tables), but both must reach `romance.approach_at` 50 with liking 40, on a 20 percent daily roll, and attraction fades apart. Raising `romance.attraction_per_day` or lowering `approach_at` would let it happen in a season.
- **The quiet never sit.** Four tables of three seat twelve; once the generic six and the twelve are all in town, the six least sociable stand every day, so Hob and Dunmore (sociability 50 and 45) rarely share a table. A daily jitter on the seating order, or a fifth table, would fix it.

### Decisions beyond the brief

Listed under "Rules the brief left open" in the README, per block. The main ones: a bitter break-up drops both likings the hysteresis under the grudge line so the pair becomes a feud; one_retires is checked before never_split; retirement counts in the week's departures; a patched-up falling-out must be let go by every side that holds it; a partner follows a spouse who said goodbye the week after they went; promises are made from a recorded ask or choice, never an action of their own.

### The rooms work

The base gained rooms stages 1 and 2 (PR #11) while this was built; the last commit merges it in and keeps both: the morning runs the infirmary before the hall, the dispatch form checks Sister Thole's hold and then every refusal reason, a request at the desk may be for work, an exam, a person to go with or not, or a farewell, and a condition the clerk did not know of is one more refusal reason. The brief's section 20 still applies to the rooms plan's later stages: hall life should seat only those in the hall and run the same exchanges in the yard and at bedsides; sparring and drills should call `Relations.change()` instead of adding to `chemistry_bonus`; visits keep reading `Chemistry.feeling()`.

### For review

Everything marked `draft`: the sheet fields (gender and who is drawn to whom: everyone straight except Edda, who may be drawn to men or women, and Isaura, to women; Hob treats Tamsin as like kin; Corvin and Hal start with a little attraction toward Tamsin and Maren), the lines, the exchanges, and the generic six's ages.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_017PLmFVNv4daHanaTyHf3kf
