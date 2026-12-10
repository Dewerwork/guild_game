# Plot Build Brief: The Clerk's Map and Field Notes (P11)

10 December 2026. For Claude Code sessions working in `Dewerwork/guild_game`, and for David.

This brief turns stage P11 of `plot-content-requirements.md` (draft 2, 9 December) into work: the case notes move to the field notes and the clerk's map. It was checked against the code at P10. Its decisions go on from PB162 (section 9). David asked for the rest of the plot system to be built without stopping for answers (10 December): where this brief takes a side, it says so, and he can overrule any of it afterwards.

P11 needs the regional map, and the regional map's own stages (M1 to M9 in `regional-map-requirements.md`) are not built: nothing loads the map, draws it or places quests on it. So this stage builds what the plots need of the map, and leaves the drawing to M4 and M5, with a stand-in page until then (section 10).

---

## 1. What this delivers

- **Where a fact lands** (FCT-4) counts now: a fact that lands in the notes is written in the field notes; one that lands on the map is a marker on the clerk's map; `both`, both. What the clerk knows is the same either way (FCT-8).
- **The field notes**: the tracking book's Case notes page becomes the Field notes page, with the facts that land in the notes.
- **The clerk's map** (MAP-1, MAP-2, MAP-10): each fact the clerk knows that lands on the map is a marker at its place: on its region place's cell of the region map, or, at a town place, on the guild's cell. Each marker has how sure the clerk is (the four levels, MRK-1), who it came from and how long ago (MRK-6), whether it has gone stale (struck through, still readable, MRK-5), and how far from its place it may really be (MRK-9). It is worked out from what the clerk knows each time it is asked, so it keeps itself up to date and draws no conclusions.
- **A stand-in page**: until M4 draws the map, the tracking book writes the map's markers out on a page of their own, "The clerk's map", place by place, with what the old survey says of each place.
- **The check** a map fact must pass: a place or a region place.

## 2. Where to start

- `plot-content-requirements.md` FCT-4, FCT-4a, FCT-5, SCR-3; `regional-map-requirements.md` sections 4 and 5 (MAP, MRK), RGN-3; `docs/content/region-map.md`.
- `sim/case_notes.gd` (the page), `sim/plot_content.gd` (`region_places`), `ui/desk/tracking_book.gd`.

## 3. House rules

As P10: no line in `simulation.gd`, no saved variable on Quest or Party, no content ids in code, golden masters unmoved. No new PlotWorld variable and no new event: the map is a view of what the clerk knows. The code keeps its names (`CaseNotes`, `view()["case_notes"]`), so nothing that reads them moves.

## 4. What the code does differently, and how this brief settles it

| # | Requirement | What the code has | How this brief settles it |
| --- | --- | --- | --- |
| R74 | "The clerk's map and field notes. Case notes move to them." Needs the regional map | `data/region/map.json` is in the repository; only its place names are read (FCT-4a). No map is drawn | The plots read the guild's cell and each place's cell and survey line; the markers are worked out with their cells for M4 to draw, and written out meanwhile (PB164, PB167) |
| R75 | A marker's position is as good as its source (MRK-9) | Nothing has a position | Each marker carries a spread in cells by its confidence (PB165) |
| R76 | `map` and `both` facts "need a `place`" (PB31) | A fact may have a `region_place` as well (FCT-4a) | A region place will do (PB163) |
| R77 | "A slip outside the walls still names `country_round` as its `place` for the desk until P11" (FCT-4a) | A quest has no place of its own until M1 | Unchanged: quests take places from the map at M1. The desk already names a slip's region place first (the request form, recon, the case notes' headings) |

## 5. Files

- **New:** `sim/clerk_map.gd` (`ClerkMap`), `tests/test_clerk_map.gd`.
- **Changed:** `sim/plot_content.gd` (`region_map`, the `LANDS_*` words), `sim/case_notes.gd` (`in_notes`, `on_map`; the page keeps to the notes), `sim/plot_results.gd` (`views` gains `clerk_map`), `sim/plot_checks.gd` (a region place will do), `ui/desk/tracking_book.gd` (Field notes; the map page), `tests/modules.json`, the README, `plot.md`, `writing-a-plot.md`.

## 6. The rules

### 6.1 The region map (PB168)

`PlotContent.region_map()` reads, once: the guild's cell `{"x", "y"}`, and each place by id, `{"name", "x", "y", "survey"}` (its "What the old survey says", RGN-3). `region_places()` (id to name) is read from it. The rest of the map (terrain, survey rows, areas, ways) waits for M1.

### 6.2 Where a fact lands (PB162, PB163)

`notes` (the default) and `both` are written in the field notes; `map` and `both` are markers. A fact that lands on the map needs a `place` or a `region_place`.

### 6.3 The map (PB164 to PB166)

`view()["clerk_map"]`, once a plot has started: `{"guild": {"x", "y"}, "places": [{"id", "name", "x", "y", "survey", "markers": [{"text", "sure", "confidence", "from", "ago", "day", "stale", "spread"}]}]}`. Only places with a marker; newest first within a place, and places by their newest. A marker is at its fact's `region_place` when the region map has it, else at its town `place`, on the guild's cell, with no survey line. Its spread: hearsay 3 cells, likely 2, reported 1, confirmed 0. Its words (sure, from, ago) are the field notes'.

### 6.4 The tracking book (PB167)

The Field notes page, as the Case notes page was, with the facts that land in the notes. Then "The clerk's map": each place's name, "The old survey: ..." when it has a line, then each marker in the clerk's hand (struck through when stale), with how sure, from whom and how long ago. The button for a request of the guild's own is on the Field notes page, or on the map page when there are no field notes.

## 7. Checks

"{where}: the fact {id} lands on the map but has no place." now holds only when it has neither a `place` nor a `region_place`.

## 8. Tests

`tests/test_clerk_map.gd`: the map empty until a map fact is known; a map-only fact not in the field notes, and still known; both in both; a marker on its region place's cell with its survey line; a town place's on the guild's cell; the spread narrowing with each level; a stale marker struck; newest first; an unknown fact never on the map; no map without a plot; the check; the tracking book's two pages and the request button offered once. Written, not run until David allows it.

## 9. Decisions this brief takes

- **PB162.** The Case notes page is the Field notes page, with the facts that land in the notes (`notes` or `both`). The code keeps the name `CaseNotes`.
- **PB163.** A fact that lands on the map needs a `place` or a `region_place`.
- **PB164.** A marker is at its region place's cell, else at its town place on the guild's cell.
- **PB165.** A marker's spread is 3 cells for hearsay, 2 likely, 1 reported, 0 confirmed (MRK-9).
- **PB166.** The map is worked out from what the clerk knows when it is asked (MAP-2): no new saved state and no new event.
- **PB167.** Until M4 draws it, the map's markers are written out on a page of the tracking book, "The clerk's map", after the field notes. The request form's button is on the first of the two pages.
- **PB168.** The plots read the guild's cell and each place's cell and survey line from the region map; the rest waits for M1.

## 10. Stand-ins

- **The map is written out, not drawn.** M4 draws it from `view()["clerk_map"]`, which already has each marker's cell and spread.
- **What the regional map's stages bring** is not here: the survey charted over time, the terrain overlay, layers and filters, the clerk's own notes and pencil paths (M4); hand-raised levels, fading with age and road notes on the map (M5); markers from conversation (M6).

## 11. Done when

The touched tests pass when David allows them to be run; the README and the content pages say P11 is built, and with it the plot system.
