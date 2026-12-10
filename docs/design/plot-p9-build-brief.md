# Plot Build Brief: Recon (P9)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P9 of `plot-content-requirements.md` (draft 2, 9 December, section 9.3) into work: a party sent to find out more about a plot job before anyone takes it on. It was checked against the code at P8. Its decisions go on from PB143 (section 9). David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so, and he can overrule any of it afterwards.

---

## 1. What this delivers

- **Recon is a request of the guild's own** (REC-2, REC-6): the request form gains a second part, "To find out more about a job". The clerk rings a plot job on the board (posted, not yet sent) and a kind of recon (scout, watch, ask around, bring back a sample, follow), and seals it. The request lands on the desk and is sent from there as any slip, with the same offer and checks; the desk budget pays `custom.fee_per_day` for each day out.
- **The trip** (REC-1, REC-5): the job's `distance_days` there and back, on the job's road, and the recon's own `days` of that kind at the place (at least one; see the stand-ins). An F-rank job with no hazards: a recon is not a fight, but the road can still go wrong.
- **What they find** (REC-3): each of the slip's checks of that kind whose level the survivors' pooled skill (POL-2) reaches gives its fact, at reported, noticed by the survivor best at that skill. Level 0 always gives.
- **Being seen** (REC-4): the chance is the slip's `exposure`, less `plots.recon_stealth_percent` (10) for each point of the survivors' pooled Stealth. Seen, the slip's `exposed_flags` are set, the villain's awareness goes up `plots.recon_spotted_awareness` (1), and the debrief says so.
- **The debrief** says where they went, what they found (each fact's text) or that there was nothing more to find, and that they were seen.
- **The warning goes**: recon checks no longer wait.

## 2. Where to start

- `plot-content-requirements.md` 9.3; `docs/content/beat.md` (the `recon` block).
- `sim/causes.gd` (the request: `form_view`, `write`, `quest_for`, `result`, `did_it`, `settle`), `ui/desk/request_order.gd`, `tools/random_player.gd` (`_plots`).

## 3. House rules

As P8: no line in `simulation.gd` (the request is still written with `write_request(place, kind)`: for recon the place is the job's quest id and the kind is the recon's), no saved variable on Quest or Party, no content ids in code, golden masters unmoved. No new PlotWorld variable: a recon is a `PlotWorld.custom` entry with `kind` "recon", its `type` and its `slip`.

## 4. What the code does differently, and how this brief settles it

| # | Requirement | What the code has | How this brief settles it |
| --- | --- | --- | --- |
| R66 | "Scout and ask around back the same day" (REC-1) | Trips are counted in whole days, a party away at least a night | A recon's days at the place are at least one (PB146) |
| R67 | "Recon is a custom quest aimed at a posted slip" | The request form names a place and a kind | A second part of the same form names a job and a kind of recon (PB143) |
| R68 | Recon "can go wrong on the road" (REC-5) | The travel and return layers run on any quest with a road | A recon takes the job's road and distance; its layers run as an F-rank job's (PB145) |

## 5. Files

- **New:** `sim/recon.gd` (`Recon`), `data/events/plot_recon.json`, `tests/test_recon.gd`.
- **Changed:** `sim/causes.gd`, `sim/plot_checks.gd` (the waiting line goes), `ui/desk/request_order.gd`, `tools/random_player.gd`, `data/tuning.json` and `tests/fixtures/tuning_brief.json` (`plots.recon_stealth_percent`, `plots.recon_spotted_awareness`), `tests/test_plot_warnings.gd`, `tests/modules.json`, the README, `beat.md`.

## 6. The rules

### 6.1 The form (PB143, PB144)

`view()["custom"]` gains `"jobs"`: each plot job posted now, `{"quest_id", "title", "place": its place's name, "types": [{"type", "name", "days"}]}`, in the order the quests were made. The form is offered as before (PB61: once the case notes have a line). `write_request(quest_id, type)` writes a recon: refused unless the job is posted and the type is one of the five. The entry is `{"place", "kind": "recon", "type", "slip": the job's quest id, "day", "cause": "", "known": [], "band": ""}`.

### 6.2 The quest (PB145, PB146)

Titled "{Kind}: {the job's title}"; F-rank, claimed and true, no tags; the job's distance and road; `max(1, days)` days' work; no reward, no deadline. A party of one is asked; more may go.

### 6.3 Its result (PB147 to PB150)

- Not reaching the place: turned back, nothing found, nothing seen.
- Reaching it: `"spied"`. Once, at the debrief: the checks of its kind against the survivors' pooled skill (a field skill pooled as `Pooling.field`, an attribute as `Pooling.attribute`); each passed fact learned at reported, `noticed` by the survivor best at it, from the place. Then the exposure roll on its own stream (`"<seed>|recon:<quest id>"`): seen sets the exposed flags (with the day) and adds the awareness. `plot_recon` is written: `{plot, slip, type, facts, spotted}`.
- It counts toward the quota when they reached the place on a successful tier, as "go and look" does.
- A party marked dead before word comes: turned back.

### 6.4 The debrief's words (drafts for David)

- Where they went, by kind: "We had a good look round {place}." / "We watched {place} as you asked." / "We asked around {place}." / "We brought back what we could from {place}." / "We kept after whoever came and went at {place}."
- Then each fact found, in its own text; or "Nothing there the job didn't tell you already."
- Seen: "We were seen, though. Someone had a long look at us on the way out."
- A death first, as a request's: "We lost {names}."

## 7. Checks

The recon check's type is one of the five (the shape already checks it) and its skill a field skill or attribute (already). The waiting line for recon checks goes.

## 8. Tests

`tests/test_recon.gd`: the form's jobs; writing a recon and its refusals; the quest's shape; a party that reaches the place learns the facts its pooled skill reaches and not the others, from the best at it; level 0 always; seen and not seen with forced exposure (0 and 100); stealth lowering the chance; turned back learns nothing; the quota; the debrief's words; save and load mid-recon; nothing without plots. `test_plot_warnings.gd`: recon no longer waits. Written, not run until David allows it.

## 9. Decisions this brief takes

- **PB143.** Recon is the request form's second part: a posted plot job and a kind of recon. It is a request of the guild's own in every other way.
- **PB144.** Only a posted job (on the board, not yet sent) can be scouted; every kind is offered, with its days.
- **PB145.** A recon is an F-rank job with no tags, at the job's distance and on its road.
- **PB146.** Its days at the place are its kind's `days`, at least one.
- **PB147.** The checks are judged by the survivors' pooled skill, once, at the debrief; the fact is noticed by the survivor best at it, ties to the lead.
- **PB148.** The exposure chance is `exposure` less `plots.recon_stealth_percent` (10) per pooled Stealth point, rolled on the recon's own stream; seen adds `plots.recon_spotted_awareness` (1) and sets the exposed flags.
- **PB149.** It counts toward the quota as "go and look": reached, on a successful tier.
- **PB150.** One new event, `plot_recon`, the runner's, unseen.

## 10. Stand-ins

- **Back the same day** (REC-1): a recon of 0 days takes a day at the place, as the game counts trips in whole days.

## 11. Done when

The touched tests pass when David allows them to be run; the README and `beat.md` say P9 is built.
