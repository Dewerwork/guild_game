# Plot Build Brief: The Finale (P7)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P7 of `plot-content-requirements.md` (draft 2, 9 December, section 12) into work. When a plot's tracks are full, its finale is set for a night. On that night the guild master brings the watch's request to the desk, the clerk sends parties to the places the villain's forces strike, wave by wave, and the town wakes to what is left of it.

It was checked against the code at `378c85e` (P6 done). It follows the P6 brief in form, and its decisions go on from PB117 (section 10). David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so in section 10, and he can overrule any of it afterwards.

**Why now.** Since P2 a plot's night has been a stand-in: every part comes, nobody meets it, and every place falls. The finale is where everything the clerk learned and every job the guild did pays off or doesn't, so it is the stage the whole plot is for.

---

## 1. What this delivers

When the pull request is merged:

- **The finale is composed the morning it is set** (FIN-3): each part's rank and tags follow the route that fed its track most, and a track filled well past its threshold makes its parts a rank harder.
- **The guild master brings it** (FIN-15, FIN-16). Forewarned (the clerk knew a warning fact when the finale was set), he comes to the counter at the first candle on the night's day with the watch's word, and comes back at dusk. Taken by surprise, he comes at dusk with the bell ringing.
- **Dusk is the end of the day.** On the night's day, ending the day brings the guild master and the night instead. The day ends once the night is over.
- **The watch's list** shows each part the clerk knows of in full (name, rank, tags, the hazards the clerk knows), and the rest as their `unknown` line or their wave's text (FIN-3).
- **The night, wave by wave** (FIN-4): for each part of a wave the clerk may send one party, chosen one by one from everyone in town free to go (FIN-6, FIN-17), and place the night's helpers (FIN-7). Then the clerk waits for word, and each part is settled: its defence, moved a step by each of its `weakened_by` and `worse_by` flags (FIN-5), then by the party's tier and the helpers' steps.
- **Parties come back** (FIN-8): after a wave, a party that did not meet disaster comes back to the desk and can be sent again; the badly hurt and the dead drop out. The plot's runner brings word of a part nobody came back from.
- **Places fall** (FIN-9, FIN-10): a part ending lost or disaster takes its place when its wave ends, and the people who live there are hurt or killed by a draw on the plot stream, harder in a disaster.
- **Dawn** (FIN-12, FIN-13): the result is chosen by the places lost, its text is the morning, and its flags, awareness and agents' statuses apply. Play goes on.
- **Not the clerk's doing** (FIN-19): deaths on the night go in the inquiry record as the guild master's order, and the month review does not count them.
- **Without a player** (tests, the random player, a night left part way): the day's end plays out what is left with nobody more sent.
- **Nothing changes without plots**, and the golden masters don't move.

## 2. Where to start

- **Base:** the P6 branch, `claude/hopeful-darwin-aze6oe`.
- **Read first:** `plot-content-requirements.md` section 12 (FIN-1 to FIN-19); `docs/content/finale.md`; the P1 brief's 6.10 (the finale's shape) and the P2 brief's 12.6 (the stand-in night).
- **In `sim/`:** `plot_visits.gd` and `visit_talk.gd` (the model: a code-made graph and a context, harm in town), `plots.gd` (`_maybe_set_finale`, `night`, `_stand_in_night`, `_end`), `plot_results.gd` (`finale_night`, `warn`, `apply_effects`), `resolver.gd` (`fit_quest`, `fit_members`, `harm_weights`, `apply_harm_talents`), `outcome.gd`, `places.gd` (`fall`), `career.gd` (`deaths_in`), `plot_checks.gd` (`_shape`, `_finale_problems`, `WAITS`).
- **In `ui/`:** `main.gd` (`_on_end_day`, `_on_hear_visitor`). The night waiting for dusk is the view's `dusk`, not a visitor, so the hall shows only the forewarned guild master.

## 3. House rules this work must keep

- `sim/simulation.gd` is one line under its limit. This stage adds no line to it: the night's talk goes through `PlotVisits.context`, which `_context_for` already calls for every `visit:` key.
- Quest and Party gain no saved variable. A part's fight builds a Quest that is never stored.
- No content ids in `sim/` or `ui/`. The guild master's, sergeant's and runner's names are content (the finale's optional fields), with plain defaults.
- The golden masters do not move: everything here needs a running plot.
- Plot content is read-only once loaded.

## 4. What the code does differently from the requirements, and how this brief settles it

| # | Requirement | What the code has | How this brief settles it |
| --- | --- | --- | --- |
| R52 | The guild master is a staff record with figure, portrait and office (FIN-15) | No such record; adding one adds a member of staff to every game | A speaker named by the finale (`master`), with "The guild master" as the default, and the figure the finale names; no staff record yet (stand-in) |
| R53 | The night screen: lamplit paper (SCR-5, SCR-6) | The talk view | The night is a talk at the desk (PB117) |
| R54 | "He comes at dusk" | No time of day but candles | Dusk is the end of the day (PB118) |
| R55 | weakened_by takes a rank off (FIN-3) and moves the defence a step (FIN-5) | Both written on 9 December | A step on the defence only (PB121) |
| R56 | Fields the finale needs that its shape lacks: `defence`, `worse_by`, `unknown`, `hall`, helpers' shape, entry scenes, runner | The shape checks require every field | Optional fields, with defaults (PB131) |
| R57 | Overflow steps (FIN-3) | A track has no step | `plots.overflow_step_percent` of the threshold (PB120) |
| R58 | Its people are hurt or killed, and death notices, kin visits and grief follow (FIN-10) | Townsfolk have no harm or death | Drawn, recorded in the plot's history and read out at dawn; town life does not lose them yet (stand-in) |
| R59 | What a fallen place's record loses is gone (FIN-10) | Nothing reads the fallen places | Waits for world effects (P10) |
| R60 | The morning after is a scene with the guild master at the desk (FIN-12) | The plot ends at the night's end | Said at dawn, at the end of the night's talk (stand-in) |
| R61 | Deaths don't count against the clerk (FIN-19) | Every death in the month counts | Written in the inquiry record as `finale_order`; `Career.deaths_in` leaves them out (PB130) |

## 5. Files

- **New:** `sim/plot_finale.gd` (`PlotFinale`: composing, the night's state and rules, the graph, the rows), `sim/finale_talk.gd` (`FinaleTalk`, the context), `data/events/finale_part.json`, `tests/test_plot_finale.gd`.
- **Changed:** `sim/plots.gd` (composes at the finale set, opens the night each morning, plays it out at night; the stand-in night is gone), `sim/plot_visits.gd` (the graph, the context and the rows include the finale's; `harm` is shared), `sim/plot_content.gd` (`OPTIONAL`, the helper and entry shapes), `sim/plot_checks.gd` (optional fields, helper checks, S40, the finale waits no longer), `sim/plot_results.gd` (the view's `dusk`), `sim/plot_world.gd` (its notes), `sim/career.gd`, `ui/main.gd`, `tools/random_player.gd`, `tools/convert_drive.gd` and the Drive's sidecar (optional fields carried through), `data/tuning.json` and the test fixture, `data/plots/the_drive/finale.json` (names only), `tests/modules.json`, the plot tests that read the night, and the docs.

## 6. The rules

### 6.1 Composing (FIN-3; PB120, PB121)

The morning the finale is set, each part not removed is composed and kept in the night's state:

- **Rank:** the part's rank, plus the main source's `rank_shift`, plus one for each full `plots.overflow_step_percent` of the track's threshold that the track stands over it; kept within the ranks.
- **Tags:** the part's, with the main source's `add_tags` added and `remove_tags` taken out.
- **The main source** is the route that gave the track the most (`by_route`); on a tie, the track's first route listed.

`removed_by`, `weakened_by` and `worse_by` are read on the night, so a flag set between the warning and the night still counts.

### 6.2 The guild master (FIN-15, FIN-16; PB118, PB119)

- **Forewarned** is whether the clerk knew a warning fact when the finale was set.
- Forewarned, on the morning of the night's day the guild master is at the counter, drawn as the finale's `figure`. "Hear them out" plays the forewarned entry; he goes, and comes back at dusk.
- On the night's day, ending the day brings the night: the forewarned return, or the surprise entry with the bell ringing. The day ends when the night's talk ends; ending the day again then goes on to the morning.

### 6.3 The watch's list (FIN-3; PB123)

Said after the entry, as narration, wave by wave. A part shows in full if the clerk knows any of its `revealed_by` facts: its name, rank and tags, and any of its hazards whose fact the clerk knows. Otherwise it shows as its `unknown` line, or, with none, its wave's `text`; a line said once for a wave is not said again for it. A part never shows when both are blank; nobody can be sent to it.

### 6.4 A wave (FIN-4, FIN-6, FIN-7, FIN-17; PB124 to PB127)

The wave's name is said. Then the clerk's choices:

- **"(Send someone to {where}.)"** for each part of the wave that comes, shows, and has nobody yet. `{where}` is the part's name when known, or its place's. Then one by one: "(Send {name}.)" for each adventurer free to go, or "(Send {names} again.)" for a party back from an earlier wave; "(That's all for there.)" ends the choosing. A party holds at most `plots.finale_party_most`.
- **"(Put {helper} at {where}.)"** for each helper whose `requires` hold, not placed this wave, not gone home (`once`), at each part it suits (`suits`, or any part when empty).
- **"(Wait for word.)"** settles the wave.

Free to go: on the roster, free to join a party (in town, debriefed, out of bed, not resting, nothing barring them), and not sent tonight unless back with their party.

Each part that comes is settled in order:

1. **Its defence** (`defence`, `lost` when not written), a step better for each `weakened_by` flag set and a step worse for each `worse_by` flag set.
2. **The party's tier**, if one went: the part fought as a quest with no road (its composed rank and tags, its hazards hidden; the fit and harm rules of any job; no kit lent), the roll and harm on the plot stream. Triumph two steps better, clean success one, costly success none, retreat and bad failure one worse, disaster and wipe-out one worse.
3. **Each helper placed**: a step better, or a step worse when one of its `worse_without` flags is not set.

Results run disaster, lost, costly, won, and can't pass either end. Harm is applied as the chase's: `hurt` and `badly_hurt` conditions, and death in town.

The reports, in order: for a party that comes back, "{names} come back to the desk."; then the part's result text, said by the runner (`runner`, "A runner from the watch"). After the last part, the wave's `hall` line, if written.

### 6.5 After a wave (FIN-8, FIN-9, FIN-10; PB126, PB128)

- A party whose tier was not disaster or wipe-out is back, less anyone no longer free to go. A disaster party isn't.
- Each lost or disaster part's place falls (`Places.fall`). For each townsperson who lives there, one draw on the plot stream: killed under `plots.finale_disaster_killed_percent` (disaster) or `plots.finale_killed_percent` (lost), otherwise hurt under `plots.finale_hurt_percent`.

### 6.6 Dawn (FIN-12, FIN-13, FIN-19; PB129, PB130)

After the last wave: the result whose `max_places_lost` first covers the places lost. Its text is said, then for each fallen place "Dead at {place}: {names}." and "Hurt at {place}: {names}.". Its flags, awareness and `agent_status` apply (`PlotResults.apply_effects`). The talk ends; at the day's end the plot ends as before, and its history keeps the people hurt and killed.

Each adventurer who died on the night is written in the inquiry record: `{"kind": "finale_order", "who": [id], "detail": "Sent to {where} on the guild master's order."}`. `Career.deaths_in` leaves out a death written so.

### 6.7 A night not played (PB118)

At the night's day end, whatever is left is played out with nobody more sent: each remaining wave is settled, then dawn. The talks still open are finished (`first_light`). With nobody at the desk at all, the night is every part's defence.

## 7. State, saving and events

- **The night's state** is `PlotWorld.night` (with its `plot`), kept apart from the hidden `running` because the clerk is in the hall that night. It is made when the finale is set: `forewarned`, `parts` (the composed rank, tags and hazards), `wave` (the next to settle), `picking`, `sent`, `helpers`, `gone_home`, `used`, `returned`, `results`, `tiers`, `lost`, `people`, `ordered`, `result`. It ends with the plot. `running["finale"]` keeps its P2 shape.
- **Keys:** `visit:finale:<plot>:entry` and `visit:finale:<plot>:night`. The graph is `plot_finale`, made from the content with `plot_visits` (PB117).
- **The history** of a plot gains `people`: `{id: {"harm": "hurt" | "killed", "place"}}`.
- **A new event, `finale_part`**: the plot, the part, who was sent, the tier and the result. The runner's, unseen, as `place_fell`.

## 8. Checks

- **Optional fields** (PB131): a missing optional field is not a problem; a present one is checked like any field.
- **Helpers:** ids unique; `suits` names parts of this finale; their flags are read flags.
- **A part's `worse_by`** is read flags, as `weakened_by`.
- **S40:** the finale's graph passes the dialog checks against `FinaleTalk.SPEC`, when nothing else is wrong.
- The finale and its helpers no longer wait (`WAITS` is empty).

## 9. Tests

`tests/test_plot_finale.gd`, on the sample: composing (route shift, overflow, tags), forewarned and surprise, the list, sending and the steps, a party back and sent again, a disaster party not back, helpers and `worse_without`, a fallen place's people, dawn's result and flags, the inquiry record and the month review, a night not played, save and load mid-night, the graph's check, and nothing without plots. `test_plot_events`, `test_plot_warnings` and `test_plot_checks` follow the new event, the waits gone and the new checks.

Written, and not run until David allows it.

## 10. Decisions this brief takes

- **PB117.** The night is a talk at the desk: one graph, `plot_finale`, made from every plot's finale when the game is made, with the clerk's choices built as they come (`more_choices`). Its context, `FinaleTalk`, is reached through `PlotVisits.context`.
- **PB118.** Dusk is the end of the day. On the night's day, ending the day opens the night; the day ends once it is over. Whatever is not played by the day's end is played out with nobody more sent.
- **PB119.** Forewarned is a warning fact known when the finale is set. Forewarned, the guild master is at the counter that morning and back at dusk; otherwise he comes at dusk.
- **PB120.** Composing: the main source is the route that gave the track most; overflow is a rank for each `plots.overflow_step_percent` (50) of the threshold over it. Removing and weakening flags are read on the night.
- **PB121.** `weakened_by` moves the defence a step and takes no rank off (FIN-5 over FIN-3), so a prepared place is not counted twice.
- **PB122.** A part's defence is `lost` when not written.
- **PB123.** The watch's list: in full when known; else the `unknown` line, else the wave's text, once per wave. A part with neither can't be sent to.
- **PB124.** Anyone free to join a party can be sent, at most `plots.finale_party_most` (4) to a part.
- **PB125.** A part is fought as a quest with no road and no kit, on the plot stream (`finale:<part>`).
- **PB126.** Bad failure counts as retreat; wipe-out as disaster.
- **PB127.** Helpers are `{"id", "name", "requires", "suits", "once", "worse_without"}`.
- **PB128.** A fallen place's people: one draw each, killed or hurt, from three tuning percentages.
- **PB129.** A result may set agents' statuses (`agent_status`, optional). Lessons wait for P8.
- **PB130.** Night deaths are written `finale_order` in the inquiry record and left out of the month review's deaths.
- **PB131.** Optional fields (`PlotContent.OPTIONAL`): a part's `defence`, `worse_by` and `unknown`; a wave's `hall`; the finale's `master`, `sergeant`, `runner`, `figure` and `entry` (`forewarned` and `surprise`, each a list of lines by `master`, `sergeant` or `narration`); a result's `agent_status`. Helpers are typed.
- **PB132.** One new event, `finale_part`.
- **PB133.** The night's state is `PlotWorld.night`, kept apart from `running`, so the finale's P2 shape stays and the clerk can see the night.

## 11. Lines (drafts for David)

The game's own lines around the written ones. The clerk's choices are actions in brackets.

- Forewarned, the morning (when no entry is written):
  - Narration: "The guild master comes down before the shutters are open, with a sergeant of the watch behind him."
  - Guild master: "The watch have asked for us tonight, clerk. Whatever's been coming, it comes after dark. Keep in everyone who can stand, and send nobody out of town today. I'll be back at dusk with the sergeant and what the watch know."
- Forewarned, at dusk: "At dusk the guild master is back at the desk, with the sergeant and a list."
- Taken by surprise (when no entry is written):
  - Narration: "The bell in the square starts at dusk, and doesn't stop. The guild master comes down the stairs two at a time, with a sergeant of the watch behind him."
  - Guild master: "The watch need everyone we have, clerk, and they need them now. Here's what they know."
- The list: the guild master, "This is what they expect, in the order they expect it."; a known part as "{name}: rank {rank}, {tags}."
- Choices: "(Send someone to {where}.)", "(Send {name}.)", "(Send {names} again.)", "(That's all for there.)", "(Put {helper} at {where}.)", "(Wait for word.)"
- A party back: "{names} come back to the desk." ("comes" for one)
- Dawn: "Dead at {place}: {names}.", "Hurt at {place}: {names}."

## 12. Stand-ins

- **The guild master** (FIN-15): no staff record, portrait or office; a speaker named by the finale, with the finale's figure at the counter. The Drive's finale names Godric Stannard, Sergeant Brew and Rosie Dray.
- **The sergeant**: named in the entry's lines only.
- **The night screen** (SCR-5, SCR-6): the talk view; the watch's list is narration.
- **The morning after** (FIN-12): said at dawn, at the end of the night's talk, not as a scene the next morning.
- **The town's dead** (FIN-10): drawn, recorded and read out at dawn, but town life does not lose them, and no notices, kin visits or grief follow, until townsfolk can die.
- **What a fallen place loses** (FIN-10): nothing yet; world effects (P10).
- **Refusing** (FIN-18): nobody refuses to go out again yet, so there is no refusing line.
- **The badly hurt** are not put to bed at once, as after a chase.

## 13. Done when

- The touched tests pass (when David allows them to be run), and the golden masters are unchanged.
- The README's status table, PB117 to PB133 and the rules left open are written; `finale.md` and `writing-a-plot.md` say P7 is built.
