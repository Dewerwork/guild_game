# Plot Build Brief: The Villain Across Plots (P8)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P8 of `plot-content-requirements.md` (draft 2, 9 December, section 13) into work: what the villain carries from one plot to the next. Lessons learned at a plot's end, agents who come back or don't, the hunt that opens once the clerk knows enough, and the endings that close the villain's story.

It was checked against the code at `a618896` (P7 done). Its decisions go on from PB134 (section 9). David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so, and he can overrule any of it afterwards.

---

## 1. What this delivers

- **Lessons** (VIL-2): at each plot's end, every villain lesson not yet learned whose `after_results` holds the finale's result and whose flags hold is learned: its `sets` flags are set, it is remembered, and the plot's history lists it. A later plot can require those flags (`answers_lessons` names the lessons it answers).
- **Carry-over** (VIL-3): awareness already carries over. At a plot's end, an agent still active whose record says `returns: false` is gone, and a visit beat never brings an agent who is caught, dead or gone.
- **The hunt** (VIL-4): it opens the morning the clerk knows every fact the villain's `hunt.needs`. The hunt plot then starts the morning after the running plot ends (or the next morning, between plots), and the plot that would have come next waits until after it. Its finale's results carry an `ending`: `caught`, `killed` or `escaped`.
- **The endings** (VIL-5): caught or killed, no plot starts again, and the game goes on. Escaped, the plot written to follow the hunt comes next, or else the one that was waiting.
- **Agent reactions** (VIL-6): an agent's record may carry awareness reactions. Each fires once, the first time the villain's awareness reaches its level while the agent is free, and the hall hears its `hall_talk`. Its structured `effects` wait for world effects (P10).
- **Nothing changes without plots**, and nothing changes for a villain with no lessons, no hunt and no agent reactions.

## 2. Where to start

- `plot-content-requirements.md` section 13; `docs/content/villain.md`.
- `sim/plots.gd` (`_end`, `_next`, `morning`, `_add_awareness`), `sim/plot_visits.gd` (`why_waiting`), `sim/plot_world.gd` (`lessons`, `hunt`, `agents`, `reactions_fired`), `sim/plot_checks.gd` (`_villain_problems`, `_chain_problems`).

## 3. House rules

As P7: no line in `simulation.gd`, no saved variable on Quest or Party, no content ids in code, golden masters unmoved. This stage adds no PlotWorld variable: the plot waiting for the hunt rides in `next` and then in `running`.

## 4. What the code does differently, and how this brief settles it

| # | Requirement | What the code has | How this brief settles it |
| --- | --- | --- | --- |
| R62 | The hunt's results are the villain's endings (VIL-4) | A finale result has no ending | An optional result field, `ending` (PB138) |
| R63 | "Escaped means a later plot" | The hunt follows no plot | A plot may follow the hunt; else the plot the hunt displaced (PB139) |
| R64 | Agent reactions act in the world (VIL-6) | World effects are P10 | Hall talk now; effects with P10 (PB141) |
| R65 | "If the villain allows it" (VIL-3) | `returns` on each agent | `returns: false` makes an agent gone at the end of a plot they were active in (PB136) |

## 5. Files

- **New:** `sim/villain_arc.gd` (`VillainArc`), `data/events/lesson_learned.json`, `data/events/hunt_opened.json`, `data/events/agent_reacted.json`, `tests/test_villain_arc.gd`.
- **Changed:** `sim/plots.gd`, `sim/plot_visits.gd`, `sim/plot_content.gd` (an agent's `reactions`, a result's `ending`, `hunt_plot`), `sim/plot_checks.gd`, `sim/plot_world.gd` (comments), `ui/debug_text.gd` (the inspector lists agents' reactions and each ended plot's lessons), `tests/modules.json`, the README, `villain.md`, `finale.md`, `writing-a-plot.md`.

## 6. The rules

### 6.1 Lessons (VIL-2; PB134, PB135)

At a plot's end, after the night and before its history is written: each villain lesson, in order, not learned before, whose `after_results` names the result (or is empty: any result), and whose `requires` and `excludes` hold, is learned. Its `sets` flags are set (so they are among the plot's flags), its id goes in `PlotWorld.lessons` and the history's `lessons`, and `lesson_learned` is written. The lesson's `text` is the writer's, seen in the inspector.

### 6.2 Agents (VIL-3; PB136, PB137)

At a plot's end, every agent whose status is `active` and whose record says `returns: false` becomes `gone`. A visit beat whose visitor is an agent who is caught, dead or gone never comes; the inspector says why ("the visitor is gone").

### 6.3 The hunt (VIL-4, VIL-5; PB138 to PB140)

- `PlotWorld.hunt` runs `closed`, `open`, then `caught`, `killed` or `escaped`.
- Each morning while it is `closed`, with a hunt plot and at least one need, the hunt opens when the clerk knows every need; `hunt_opened` is written.
- Open, the hunt plot is the next plot: at the running plot's end it is chosen instead of the plot that follows, which waits (`next["after_hunt"]`); between plots it takes the place of the plot waiting to start, the next morning. It starts at the worse share 0.
- At the hunt's end, its result's `ending` (`escaped` when not written) is the hunt's state. Caught or killed: nothing follows, and no plot starts again. Escaped: the plot written to follow the hunt (`start.after` the hunt), else the plot that waited.

### 6.4 Agent reactions (VIL-6; PB141)

An agent may carry `reactions`: `[{"level", "text", "hall_talk": [{"who", "text"}], "effects": []}]`. When the villain's awareness first reaches a level, each agent reaction at or under it fires once, unless the agent is caught, dead or gone: its hall talk is heard in the hall (as a band's), and `agent_reacted` is written. Its `effects` wait for P10.

## 7. Checks

- A result's `ending` only on the hunt plot's finale, and one of `caught`, `killed`, `escaped`.
- An agent reaction's level 1 to 100, each level once per agent; its hall talk has who and a line.
- A warning while an agent reaction has effects (they wait for P10).

## 8. Tests

`tests/test_villain_arc.gd`: a lesson learned and its flags; a lesson once; a lesson that doesn't match; an agent who doesn't return is gone and never visits; the hunt opening, displacing the next plot, and each ending; an agent reaction heard in the hall, once, and not from a caught agent; the checks. Written, not run until David allows it.

## 9. Decisions this brief takes

- **PB134.** Lessons are learned at a plot's end, after the night and before its history; each once.
- **PB135.** A lesson with no `after_results` follows any result.
- **PB136.** An active agent who doesn't return is gone at the end of the plot.
- **PB137.** A visit never brings an agent who is caught, dead or gone.
- **PB138.** A hunt result's `ending` is optional; left out, the villain escapes.
- **PB139.** The hunt starts the morning after the running plot ends, at worse share 0; the plot it displaced waits for it, unless a plot is written to follow the hunt.
- **PB140.** Caught or killed, the runner starts nothing again; the hunt never reopens once it has run.
- **PB141.** Agent reactions fire while the agent is free (unseen or active), their hall talk heard as a band's; their effects with P10.
- **PB142.** Three events: `lesson_learned`, `hunt_opened`, `agent_reacted`, the runner's, unseen.

## 10. Stand-ins

- **The post-game** (VIL-5): nothing marks it. The game goes on with no plots.
- **The Drive's Thrale** burns a farm from the villain's level-20 reaction, which is inspector only; moving it to her record as an agent reaction waits for David.

## 11. Done when

The touched tests pass when David allows them to be run; the README, `villain.md` and `finale.md` say P8 is built.
