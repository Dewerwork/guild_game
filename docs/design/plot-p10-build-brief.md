# Plot Build Brief: World Effects (P10)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P10 of `plot-content-requirements.md` (draft 2, 9 December) into work: what a plot does to the town while it runs. It was checked against the code at P9. Its decisions go on from PB151 (section 9). David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so, and he can overrule any of it afterwards.

---

## 1. What this delivers

- **Structured effects** (WB-6): a stage's `effects`, a band's `effects` and an agent reaction's `effects` are lists of `{"kind", ...}`, one of five kinds, and a band's `standing` a list of `{"group", "by"}`. They are checked like any field.
- **Roads** (EFF-1): `{"kind": "road", "road", "danger"}` raises (or lowers) a road's danger by ranks through `RoadNotes.raise`, the hook roads kept for this, while its source lasts.
- **The intake's mix** (EFF-3): `{"kind": "mix", "tag" or "place", "weight"}` weights the ordinary jobs coming in, while its source lasts, so more undead jobs come in the late stage.
- **Standing** (EFF-4): a band's `{"group", "by"}` moves the view of the guild held by the town, a place's people or one townsperson, through the guild's repute (`sim/repute.gd`).
- **Postings** (EFF-5): `{"kind": "posting", "quest", "days"}` brings an ordinary job to the desk that many days later.
- **Notices and hall mood** (EFF-6): `{"kind": "notice", "text"}` is a line in the morning's notices; a stage's `hall_mood` lines are overheard in the hall when the stage begins.
- **Prices** (EFF-2): `{"kind": "price", "item" or "item_kind", "percent"}` is checked and loads, and waits for a hook in the market, with a warning.
- **The waiting warnings go**, but for prices.
- **The inspector** (F3) lists the effects in force and the postings to come.

## 2. Where to start

- `plot-content-requirements.md` EFF-1 to EFF-6, WB-6, VIL-6; `docs/content/plot.md` (stages), `beat.md` (bands), `villain.md` (reactions).
- `sim/road_notes.gd` (`raise`), `sim/desk_visits.gd` (`receive_slips`), `sim/repute.gd`, `sim/plot_results.gd` (`apply_effects`, `add_passing`), `sim/plots.gd` (`_start`, `_turn_stage`, `_end`), `sim/villain_arc.gd` (`react`).

## 3. House rules

As P9: no line in `simulation.gd`, no saved variable on Quest or Party, no content ids in code, golden masters unmoved (with no mix in force the intake's draw is the same single roll as before). One new PlotWorld variable, `effects`, hidden. `PlotChecks` reads the kinds from `PlotContent`, not from `WorldEffects`, so the checks do not reach the simulation.

## 4. What the code does differently, and how this brief settles it

| # | Requirement | What the code has | How this brief settles it |
| --- | --- | --- | --- |
| R69 | Prices at the market (EFF-2) | `Market` keeps a trader's standing; its prices have no hook a plot can push | Price effects are checked and load with a warning; nothing applies them yet (PB159; stand-in) |
| R70 | Standing "read by the guild standing in town once it exists; until then, by clients' view of the guild" (EFF-4) | The town's view of the guild is `Repute`, built from what each townsperson remembers | A standing is an event the group remembers, counting toward their view by its `by` (PB158) |
| R71 | A posting is "a beat or quest id" (EFF-5) | Beats come to the desk by their own entry rules and windows | A posting names an ordinary quest; beats are not posted (PB155; stand-in) |
| R72 | Road danger "needs roads" (EFF-1); R5 kept `RoadNotes.raise` for "a threat raising a road" | `raise` adds an entry from today; a road's danger sums them | A plot raises with source `plot:<id>` and lowers with a matching entry when the effect ends (PB153) |
| R73 | Thrale burns a farm or fold the guild helped (VIL-6) | No effect kind burns a place | Not in P10: the reaction stays prose for the inspector (rules left open) |

## 5. Files

- **New:** `sim/world_effects.gd` (`WorldEffects`), `data/events/plot_standing.json`, `tests/test_world_effects.gd`.
- **Changed:** `sim/plot_content.gd` (the `effect` and `standing` shapes, the kinds), `sim/plot_checks.gd` (their checks; the price warning; the waiting machinery goes), `sim/plot_world.gd` (`effects`), `sim/visibility.gd`, `sim/plots.gd`, `sim/plot_results.gd`, `sim/villain_arc.gd`, `sim/desk_visits.gd` (the draw moves to `WorldEffects.pick`; one slip's coming in is `receive_slip`), `ui/debug_text.gd` (the inspector's list), `tests/test_plot_warnings.gd`, `tests/test_villain_arc.gd`, `tests/modules.json`, the README, `plot.md`, `beat.md`, `villain.md`, `writing-a-plot.md`.

## 6. The rules

### 6.1 The shapes (PB151)

```json
{"kind": "road", "road": "north_road", "danger": 1}
{"kind": "price", "item_kind": "food", "percent": 20}
{"kind": "mix", "tag": "undead", "weight": 200}
{"kind": "posting", "quest": "q007", "days": 3}
{"kind": "notice", "text": "The ford on the Hollin road is shut."}
```

A standing: `{"group": "town" | a place id | a townsperson id, "by": -5 to 5, not 0}`.

### 6.2 How long (PB152)

A road or a mix lasts while its source does: a stage's while the stage lasts, a band's until the plot running ends, a reaction's until the plot running ends (between plots, until the next plot ends). A posting and a notice happen once. `PlotWorld.effects` holds what lasts and the postings to come: `{"effect", "plot", "stage", "day", "due"}`, `due` -1 for what lasts.

### 6.3 When

- A plot starts: its first stage's effects and hall mood.
- The stage turns: what the stage before held ends; the new stage's effects and hall mood.
- A band is applied (`PlotResults.apply_effects`): its effects, then its standing.
- An agent reacts (`VillainArc.react`): its effects, under the plot running (or none).
- A plot ends: everything it held ends, and what a reaction between plots held. Postings still to come stay.
- Each morning, after the visits: the postings due come in.

### 6.4 Each kind (PB153 to PB159)

- **Road.** `RoadNotes.raise(road, "plot:<id>", danger)`; on ending, the same with `-danger`. The road is read for a job as ever (`Roads.for_quest`), so its rank shows in the trip.
- **Mix.** Each ordinary quest in the pool is weighted 100, plus the weight of each mix in force it matches (a tag among its visible tags and hidden hazards, or its place), held at 0. One roll on the game's stream picks it. With no mix in force the draw is the even one, as before.
- **Posting.** On its day the quest comes in and waits at the desk as one from the pool does (and is taken out of the pool), unless that job is in play already (this month's, or one in the tray, posted or away), when it is dropped.
- **Notice.** A plot word in the morning's notices, with no title.
- **Hall mood.** Each line is overheard from the next day for `plots.passing_days`, from "Someone in the hall" (a draft for David).
- **Standing.** The group: everyone in town, everyone who lives or works at the place, or the one townsperson. One `plot_standing` event about all of them, `by` held to 5 either way; each remembers it, and it counts toward their view of the guild by `by` (own) and nothing for anyone else. It counts with `repute.enabled`, as every other town event.
- **Price.** Nothing yet.

## 7. Checks (PB160)

- A road effect names a road in `data/roads/` and a danger not 0.
- A price effect has an item or an item_kind, and a percent not 0.
- A mix effect has a tag or a place, and a weight not 0.
- A posting names a quest in `data/quests/`.
- A notice has a text.
- A standing names town, a place or a townsperson, and moves 1 to 5 either way.
- Warnings: a plot, or an agent, with price effects: "Waiting: plot {id} has price effects, which wait for a hook in the market." The structured-effects warning, and the waiting list it lived in, go.

## 8. Tests

`tests/test_world_effects.gd`: a stage's road raised while it lasts and brought down when it turns; a band's lasting past the stage until the plot ends; the plot's end bringing its roads down; the draw unchanged with no mix and without plots; a mix weighting the draw and going with its stage; a mix below nothing; the groups; a standing moving the view, held to five, nothing for nobody; a posting coming in on its day, and not twice; a notice; the hall mood; a price doing nothing; an agent's reaction raising a road; the inspector's list; the checks' messages; good effects passing. `test_plot_warnings.gd` and `test_villain_arc.gd`: only price effects wait. Written, not run until David allows it.

## 9. Decisions this brief takes

- **PB151.** Effects are `{"kind", ...}` of five kinds (road, price, mix, posting, notice), the same shape on a stage, a band and an agent's reaction; a band's standing is `{"group", "by"}`.
- **PB152.** A road or a mix lasts while its source does (a stage, the plot running for a band or a reaction, the next plot's end for a reaction between plots); a posting and a notice happen once. `PlotWorld.effects` keeps them.
- **PB153.** A road is raised through `RoadNotes.raise` as `plot:<id>` and brought down by a matching entry.
- **PB154.** A mix weights each pool quest 100 plus the mixes it matches, held at 0, with one roll; with none in force it is the old draw, so nothing else moves.
- **PB155.** A posting is an ordinary quest, coming in on its day unless that job is in play.
- **PB156.** A notice is a plot word in the morning's notices.
- **PB157.** A stage's hall mood is overheard when the stage begins, the first stage's at the plot's start.
- **PB158.** A standing is a `plot_standing` event the group remembers, counting toward their view of the guild by its `by`, with repute on.
- **PB159.** Prices load and wait for the market, with a warning.
- **PB160.** The checks in section 7; the old waiting machinery goes, as no other part of a plot waits for a stage.
- **PB161.** One new event, `plot_standing`, about the townsfolk and not tellable; one new PlotWorld variable, `effects`, hidden.

## 10. Stand-ins

- **Prices** (EFF-2) wait for a hook in the market.
- **Beats as postings** (EFF-5): a posting names only an ordinary quest.
- **The hall mood's speaker**, "Someone in the hall", is a draft for David.

## 11. Done when

The touched tests pass when David allows them to be run; the README and the content pages say P10 is built.
