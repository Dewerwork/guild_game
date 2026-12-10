# Plot Build Brief: Visits and Chases (P6)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P6 of `plot-content-requirements.md` (draft 2, 9 December) into work. A visit beat brings the villain or one of their agents to the front desk. They say what the writer gave them, the clerk can ask what the scene allows, and then they walk out. The clerk lets them go, or sends someone from the hall after them. A chase can hurt the one sent, drop something at the counter, teach a fact, or catch an agent, who is brought back under guard to be questioned once.

It was checked against the code at `ad382dc` (P5 done). It follows the P5 brief in form, and its decisions go on from PB104 (section 10). David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so in section 10, and he can overrule any of it afterwards.

**Why now.** The plot's jobs (P3), its clients (P4) and its ripples (P5) all show the villain's work from a distance. A visit is the one time the clerk meets them face to face, and the only way before the hunt to catch an agent at the desk's own doing.

---

## 1. What this delivers

When the pull request is merged:

- **A visit beat brings its visitor to the desk** on the morning of its drawn day, once its `when` holds (the villain's awareness and its flags), while its plot runs and before the finale is set (VIS-1). An agent seen for the first time becomes `active`.
- **The visitor waits at the counter like someone come about a death**, drawn as their record's figure, as "A stranger". "Hear them out" plays the scene in the talk view: the visitor's lines, the clerk's, narration, and the clerk's choices where written. A choice can teach its fact (reported, how `saw`) and set flags (VIS-3).
- **Then they leave** (VIS-5). The clerk lets them go (the let-go text and flags) or sends after them someone in the hall at that moment, for one candle.
- **The chase** (VIS-6) adds the pursuer's rating less the level for each test, plus a luck roll of −2 to +2 from the plot stream. The first result whose minimum the margin reaches is used: its text, harm to the pursuer (hurt, badly hurt, or dead through the death in town), its fact, a dropped piece left at the counter, its flags and track changes, and the agent's status. The chase's own flags are set whatever the result.
- **A caught agent is questioned once** (VIS-8). The watch brings them to the desk the next morning when their record has an `if_caught` scene. The facts they give are learned when it ends. With no scene, their `if_caught` facts are learned at once, at reported. Agents caught by a band (RUN-11) come the same way.
- **A visitor nobody hears leaves at the day's end**, as let go.
- **Nothing changes without plots.** With plots off, no files in `data/plots/`, or no visit beats, nothing comes to the desk and no graph is made, and the golden masters don't move.

## 2. Where to start

- **Base:** the P5 branch, `claude/hopeful-darwin-aze6oe`.
- **Read first:** `plot-content-requirements.md` section 10 (VIS-1 to VIS-9) and 15 (SCR-4); `docs/content/beat.md` (the visit) and `villain.md` (agents); the P1 brief's section 10 (the visit's shape).
- **In `sim/`:** `kin_visits.gd` and `kin_talk.gd` (the model: someone at the counter, a context, home at the day's end), `conversation.gd` and `dialog_script.gd` (graphs, `more_choices`), `plots.gd` (`_appear`, `_waiting`), `plot_results.gd` (`apply_effects`, `rating_in`, `views`), `case_notes.gd`, `plot_content.gd` (`loot_item`), `plot_checks.gd` (`_visit_problems`, `WAITS`), `desk_visits.gd` (`close_desk`), `finished_talks.gd`, `downtime.gd` (`_brawl`: harm in town).
- **In `ui/`:** `hall_scene.gd` and `main.gd` (everything they do for `kin`), `option_tags.gd`.

## 3. House rules this work must keep

All of section 3 of the earlier plot briefs holds. In particular:

1. **No content id in code.** Speakers, results, harms and statuses are the shape's own words.
2. **Quest and Party gain no saved variable.** Visits are a PlotWorld table (PB116).
3. **New randomness comes from the plot stream** (key `chase:<beat>`), so a chase moves no other draw.
4. **`sim/simulation.gd` gains three lines**, within its limit: a `visit:` branch in `_context_for` and the call that registers the visit graph when a game is made. Everything else is in `PlotVisits` and `VisitTalk`.

## 4. What the code does differently from the requirements, and how this brief settles it

Numbered on from the P5 brief's R43.

| # | The requirements assumed | The code at `ad382dc` | This brief |
| --- | --- | --- | --- |
| R44 | The villain and each agent get a portrait and a sprite (VIS-2, WB-7) | Records have a `figure`, a key of the code-drawn figures; there is no portrait art for anyone | The figure is the visitor's sprite at the counter and in the talk view. No portrait: a stand-in (section 12) |
| R45 | A visit uses one candle, like a client (VIS-4, open question 4) | Hearing a client costs no candle; candles go on stamped work | Hearing a visitor is free; sending someone after them is stamped work, `slot_costs.chase` (PB106) |
| R46 | The scene plays with three speakers, visitor, clerk and narration (VIS-3) | The engine's narration speaker is `narrator`, and a choice is said as the clerk's line | The scene is turned into a dialog graph when the game is made (PB107). Narration is `narrator`. The scene's choices are shown as the clerk's, as written |
| R47 | The chase choice is a slip on the counter naming who is in the hall (SCR-4) | No such paper exists | Two steps in the talk: "(Send someone after them.)", then one choice per adventurer in the hall. A stand-in for the slip (section 12) |
| R48 | A caught agent is held by the watch and questioned once (VIS-8, open question 5) | Nothing holds anyone | At the desk, the next morning, brought under guard (PB111) |
| R49 | Harm through the existing conditions and death paperwork (VIS-6) | A brawl adds a condition directly; a death in town has its own path | Hurt and badly hurt are the general conditions, added as a brawl adds them; dead is a death in town from a badly hurt (PB109) |
| R50 | Events: visit and chase (EVT-1) | | `plot_visit` and `plot_chase`, about no one (PB115) |
| R51 | The visitor is someone the hall can show (VIS-2) | A name shown at the counter would tell the clerk who they are | "A stranger" at the counter and in the talk; a caught agent by name (PB105) |

## 5. Files

New:

- `sim/plot_visits.gd`, class `PlotVisits`: arrivals, the graph, rows, the chase, caught agents, the day's end.
- `sim/visit_talk.gd`, class `VisitTalk`: the conversation's context.
- `data/events/plot_visit.json`, `data/events/plot_chase.json`.
- `tests/test_plot_visits.gd`.

Changed: `sim/plots.gd` (`_appear`, `_waiting`, `_end`, the inspector), `sim/plot_world.gd` (`visits`, `held`), `sim/plot_results.gd` (`apply_effects` catches agents; `views`), `sim/plot_content.gd` (the chase's dropped piece), `sim/plot_checks.gd` (`WAITS`, S39), `sim/case_notes.gd` (`saw`, `questioned`), `sim/desk_visits.gd` (`close_desk`), `sim/finished_talks.gd`, `sim/save_file.gd`, `sim/simulation.gd` (three lines), `ui/hall_scene.gd`, `ui/main.gd`, `ui/option_tags.gd`, `ui/debug_text.gd`, `data/tuning.json` and `tests/fixtures/tuning_brief.json` (`slot_costs.chase`), `tests/modules.json`, and the tests in section 9.

## 6. The rules

### 6.1 Arrival (VIS-1; PB104)

Each morning, in `Plots._appear`, a visit beat whose day has come, whose route (if any) is in use and whose `requires` and `excludes` hold also needs its `when`: the villain's awareness at least `awareness_at_least`, and every flag in `flags` set. Until then it waits, and the inspector says why. When it holds, the beat appears (`beat_appeared`) and `PlotVisits.arrive` brings the visitor: a visit record, and a conversation `visit:<beat>` started at once, so the visitor's opening lines are said before the clerk comes over, as a kin visit's are. An agent whose status is `unseen` becomes `active`.

### 6.2 The scene (VIS-3; PB107, PB108)

The scene's lines become nodes of one graph, `plot_visits`, made from every plot's visits and every agent's questioning when the game is made, and again when a save is checked or loaded. A line says its text as its speaker. A line with choices offers them; a choice with a `reveals` teaches that fact at reported, how `saw`, from the visit; its `flags` are set; it goes on to its `next`, or to the exit when it has none. A line without choices goes to its `next`, or to the exit.

### 6.3 The exit and the chase (VIS-5 to VIS-7; PB106, PB109, PB110)

The exit says its text, then offers two choices: "(Send someone after them.)", only while someone is in the hall and a candle is left, and "(Let them go.)". Letting them go says the let-go text and sets its flags. Sending someone shows one choice per adventurer in the hall (on the roster, free to sit in the hall, in the hall room; PB114), and "(Let them go.)" again.

Sending someone stamps the chase and runs it:

- **Margin.** For each test, the pursuer's rating in it (a field skill, else an attribute's modifier, as the disruption check reads it) less its level; summed; plus a luck roll from −2 to +2 on the plot stream (`chase:<beat>`).
- **The result** is the first, in the written order (best first, checked by P1), whose `min_margin` the margin reaches; when none, the last.
- **What it does:** its text is said as narration. Its harm: `hurt` or `badly_hurt` adds that general condition to the pursuer; `dead` adds a badly hurt and they die of it in town, with the death's notices and grief. Its fact is learned at reported, how `saw`, from the pursuer. Its item is left at the counter as an evidence piece named by its text; appraising it teaches the result's fact, so a chase's fact can be confirmed. Its flags, the chase's flags, and its track changes (on the track's route in use) are applied. Its `agent_status` is set on a visiting agent; the villain is never caught at a visit (VIS-7, checked by P1).

### 6.4 Caught agents (VIS-8; PB111, PB112)

Whenever an agent's status becomes `caught`, by a chase or a band, the plot world notes the day. The next morning, if their record has an `if_caught` scene, the watch brings them to the desk (`visit:held_<agent>`), and the clerk can question them as a visit: an opening narration line, the scene's lines and choices, and a closing choice. When it ends their `if_caught` facts are learned at reported, how `questioned`. With no scene, those facts are learned the morning after the catch. Either way, once. A held agent left unheard at the day's end comes back the next morning; the watch holds them until questioned.

### 6.5 At the day's end (PB113)

A visitor still at the desk when it closes walks out as if let go: the let-go flags are set, the visit is written as `unheard`, and the log says a stranger waited and left.

## 7. State, saving and events

`PlotWorld` gains two tables (PB116). Each may be missing from an older save and is then empty; the save version doesn't change.

- `visits`: visit id (the beat's id, or `held_<agent>`) -> `{"plot", "beat", "agent", "visitor", "day"}`, the visitors at the desk now. Shown: the clerk sees them at the counter.
- `held`: agent id -> `{"day", "questioned"}`. Hidden.

The conversation is saved as every conversation is, by graph name, and the graph is made again from the content before a save is checked or read. Two new events, about no one, every fact hidden: `plot_visit` (`plot`, `beat`, `visitor`, `answer`: `let_go`, `chased`, `questioned` or `unheard`) when a visit ends, and `plot_chase` (`plot`, `beat`, `pursuer`, `margin`, `result`). F3's plot page lists the visitors at the desk and the agents held.

## 8. Checks

- Visits leave `WAITS`: the waiting warning no longer counts them.
- **S39:** the visit graph made from the content passes the dialog checks against `VisitTalk.SPEC`. In practice this catches a scene's text with `{braces}` the game would try to fill.

## 9. Tests

New `tests/test_plot_visits.gd`: arrival on the drawn day, waiting on awareness and flags, never once the finale is set; the agent becoming active; the scene's lines, a choice's fact and flags; the exit's two choices, and no chase with nobody in the hall or no candle; the chase's margin and luck, each result chosen, harm (hurt, badly hurt, dead), the dropped piece at the counter and its appraisal, flags, tracks and agent status; a caught agent questioned the next morning with a scene and learned at once without one; a band catching an agent; leaving unheard at the day's end; save and load with a visitor at the desk; the rows in the view; nothing at all without plots.

Updated: `test_plot_events.gd` (the waiting text, `plot_visit`, and the day-23 checks that now depend on whether the stranger has come), `test_plot_runner.gd` (`quiet_stranger` now comes, and his let-go flag joins the flags set), `test_plot_warnings.gd` (the waiting line), `test_plot_checks.gd` (S39), `test_plot_scramble.gd` (unchanged in code; it scrambles `held`). The random player hears a visitor now and then, so the sample campaign's smoke test plays scenes and chases.

## 10. Decisions this brief takes

- **PB104.** A visit waits for its `when` as a beat waits for its flags, and never comes once the finale is set. An unseen agent becomes active when they come.
- **PB105.** The visitor is "A stranger" at the counter and in the talk; a caught agent is named. The clerk learns who someone is from the facts, not from a label.
- **PB106.** Hearing a visitor is free (open question 4). Sending someone after them is stamped work, `slot_costs.chase`, 1.
- **PB107.** One graph, `plot_visits`, made from the content when the game is made (with plots on), and again before a save is checked or read. Its node ids are made from the plot, beat and line ids.
- **PB108.** A scene's facts are learned at reported, how `saw`, from the visit. A chase's fact is from the pursuer, so the same fact seen at the desk and in the chase counts twice.
- **PB109.** Harm is the general `hurt` and `badly_hurt` conditions; `dead` is a death in town of a badly hurt.
- **PB110.** A chase's dropped piece is left at the counter as evidence, named by the result's text, teaching the result's fact when appraised.
- **PB111.** A caught agent is questioned at the desk, the morning after the catch (open question 5). The watch holds them until then.
- **PB112.** The `if_caught` facts are learned when the questioning ends, or at once when no scene is written (VIS-8).
- **PB113.** A visitor unheard at the day's end leaves as let go, and is written `unheard`. A held agent unheard comes back the next day.
- **PB114.** Who is in the hall is who could be seen sitting there: on the roster, free to sit (in town, debriefed, not badly hurt or resting), and in the hall room, not a bed or an exam.
- **PB115.** Two events, `plot_visit` and `plot_chase`, the runner's, unseen.
- **PB116.** Two PlotWorld tables: `visits`, shown; `held`, hidden.

## 11. Lines (drafts for David)

The game's own lines around a written scene. Choices are the clerk's actions, in brackets, as the talk shows a glance at the door:

- The exit: "(Send someone after them.)", "(Let them go.)"
- Choosing who: "(Send {name}.)"
- A held agent brought in: "The watch bring {visitor} to the desk in irons, to be asked what they know."
- Ending the questioning: "Take them back to the cells."
- The log, unheard: "A stranger waited at the desk all day, and left."

## 12. Stand-ins

- **The visitor's portrait** (VIS-2, WB-7): none. The record's code-drawn figure stands at the counter and in the talk view.
- **The chase slip** (SCR-4): two steps of choices in the talk view instead of a paper on the counter.
- **The watch** (VIS-8): one line of narration brings the held agent; there is no sergeant.

## 13. Done when

- The touched tests pass (when David allows them to be run), and the golden masters are unchanged.
- The README's status table, PB104 to PB116 and the rules left open are written; `beat.md`, `villain.md` and `writing-a-plot.md` say P6 is built.
