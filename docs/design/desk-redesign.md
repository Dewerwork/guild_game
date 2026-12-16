# Desk Redesign: Two States, Physics, and the Lever

Draft 3, 16 December 2026. Needed for the version 1 playtest. A design note on how the clerk's desk looks and works. It covers the desk only: the split talk view, the quest board, the hallway and the rooms are unchanged. Markers as elsewhere: **[D]** decided by David, **[P]** proposed by Claude and not yet confirmed. Draft 3 settles what came up when draft 2 was checked against the code (section 14). The build brief is `desk-build-brief.md`.

## 1. Why

Since the 11 December playtest, the dispatch puzzle has made the desk the place where the thinking happens: laying a slip beside character sheets, dropping items onto it and watching the shortfall gauge move. Reading items is also done at the desk, and alchemy will be (stage K10 of `dispatch-puzzle-build-brief.md`, not built yet). Today that work is spread across a base view, a separate desk-top view and the split talk view. This redesign gathers it into one physical desk, with one place to look down to.

The risk to guard against is the playtest verdict, "five hours of filing paperwork". Handling things on the desk must be how the player thinks, never extra steps on top of the thinking. Click shortcuts stay (clicking a person still brings their file to hand; stamping still works).

## 2. The two states

- **DR-1 [D] State 1: the hall and the desk.** The upper part of the screen looks out over the guild hall; the lower part is the desk top. This is where the player works with the map, papers, people and props.
- **DR-2 [D] State 2: under the desk.** Looking down shows the space under the desk: what is stored there, and the floor.
- **DR-3 [D] The split.** 60% hall and 40% desk in state 1 (replaces the 80/20 split of UXD-1). The hall must stay tall enough that people are easy to click; the desk must hold a slip, two sheets and an item side by side.
- **DR-4 [P] The shared edge.** The desk's front edge sits in the same place in both states. Looking down tilts the view so that edge slides up to become the underside of the desk top, so the two states read as one space.

## 3. The split talk view

- **DR-5 [D] The split view stays** for talking (UXD-5 onward).
- **DR-6 [D] It is a separate, cleaner surface,** not the physical desk. It holds only the question sheet and the paper for this conversation (the slip being written, the file being checked, the form being signed). No props, no physics.
- **DR-7 [P] Results land on the desk.** When a conversation ends, whatever it produced (a new slip, loot handed over, an applicant's papers) arrives on the physical desk along the back edge.
- **DR-8 [P] Dispatch splits in two.** Building the party is desk work: the slip, sheets laid beside it, items dropped on it, the gauge. Calling the party over and asking them happens in the talk view, once the thinking is done.
- **DR-9 [P] Hidden tags are filled at the desk.** The interview collects the facts (what, where, how many). The slip then lands on the desk with lines missing, and the player works them out there with the bestiary and the map.
- **DR-9a [D] The two books open in the talk view.** The bestiary and the book of perils can be opened while the client is still at the counter, so the player can look something up and ask a follow-up.
- **DR-9b [P] How.** Both books lie closed along the bottom edge of the talk surface. Clicking one opens it over the papers; clicking it again closes it. The map is not in the talk view.

## 4. Physics

Light physics, for feel. It is cosmetic: like all placement (layout rule: nothing under `sim/` reads a layout), it never touches the simulation, so randomness in it cannot change a result.

- **DR-10 [D] The desk has physics so objects interact.**
- **DR-11 [P] Heavy props collide.** The seal, ink pot, coin pouch, items and reagent jars slide, bump each other and can be nudged aside.
- **DR-12 [P] Papers do not collide.** They stack and overlap by layer, as real paper does.
- **DR-13 [P] Held things are lifted.** A picked-up object passes over everything and collides only once put down.
- **DR-14 [P] Throws with friction.** A paper can be flicked aside and slides to a stop.
- **DR-15 [P] Things can fall off the front edge** and land on the floor in state 2. A rolled-off coin is found under the desk.
- **DR-16 [P] No rotation.** Rotated sprites shimmer and break the 3x pixel grid. Rotation is locked, or limited to a few fixed angles drawn as their own frames. Positions snap to art pixels when drawn.
- **DR-17 [D] The desk's own motion, not Godot physics.** Heavy props stay the desk objects they are now (`DeskObject`, a button), so clicking, tooltips, stamping and their tests keep working. Each has a size and a speed, and one small script moves them every frame: they slide and slow, overlapping props push apart, the side and back edges stop them, and one that crosses the front edge drops to the floor (DR-15). Papers are plain nodes sorted by layer. Tests step the motion directly instead of waiting for physics frames, and it comes out the same on every run. Godot's physics bodies are not used: Godot takes clicks on buttons before clicks on bodies, so a desk that mixed the two would be fiddly, and a dozen props do not need a physics engine.
- **DR-17a [D] Where things lie is looks.** Each prop's place on the desk and on the floor is kept in the layout record (`ui/layout.gd`), beside the slips' places and the books' ribbons. Its key joins the shuffle in `tests/test_layout.gd`, which proves the simulation never reads it.

## 5. How things look on the desk

- **DR-18 [P] Two heights.** Every prop has a resting sprite and a lifted sprite (a little larger, its shadow offset below). Picking up a paper raises it high enough to read over the hall.
- **DR-19 [P] Arrivals along the back edge.** New things land at the back, so the middle stays the player's workspace. The desk may get messy, but the game never drops something into the middle of what the player is doing.
- **DR-19a [D] The two books stand on the desk.** In state 1 the bestiary and the book of perils stand in bookends at one end of the back edge, since nearly every dispatch uses them (UXD-3: things in use sit on the desk). They are fixed, not moving props, so nothing knocks them off, and arrivals (DR-19) keep away from that end. Clicking one opens it on the desk.
- **DR-20 [P] Candlelight.** The candles light the desk. In the late segment, props cast longer shadows away from them and the hall darkens above.

## 6. The tilt

- **DR-21 [D] One tilt.** Close work (a kit or the map) tilts the view forward, with the same angle and timing every time.
- **DR-22 [D] What the tilt shows.** The desk grows to 70% of the screen and the hall shrinks to a strip at the top, so the player can still see the door and the counter.
- **DR-23 [D] Only one thing is leaned into at a time:** the map or one kit.

## 7. The lever and the kits

- **DR-24 [D] One kit per job.** The tools for a job come up together, not one tool at a time.
- **DR-25 [D] Kits live under the desk.**
- **DR-26 [D] The lever.** A single control like a ship's engine telegraph. Moving it to a setting opens a hatch in the desk top and that setting's kit rises through it. The player controls one thing to move between kits.
- **DR-27 [D] The stops.** Desk (rest), Reading and Alchemy; no spare stops for now (the stops are [D]; their look below is [P]). Brass plate, engraved stops, a handle that clunks into its notch, and a small bell when moved, as on a real telegraph.
- **DR-28 [P] The hatch.** A fixed panel in the desk top marked with a brass ring. When it opens, anything lying on it slides off to the sides.
- **DR-29 [P] Moving between kits.** Going straight from one kit to another sinks the first and raises the second while the view stays tilted. Going to Desk sinks the kit, closes the hatch and levels the view.
- **DR-30 [P] Work travels with its kit.** A half-read item sinks with the reading kit, with its rune sheet as far as it got, and comes back up as it was left.
- **DR-30a [D] One book of enchantments for both kits.** It holds the rune kinds and aspects, which reagents light or flare on each, the marks and curses, and alchemy's recipes (K10 planned its recipe book as "the same book as the rune sheet"). It is built on the same book code as the bestiary (`ClerkBook`, `ui/desk/clerk_book.gd`). The book does not exist yet. Like the bestiary (`bestiary-requirements.md`), it has a requirements note of its own: `enchantments-book-requirements.md`.
- **DR-30b [P] The book stays up between kits.** Going straight from one kit to the other, the book of enchantments stays open while the tools change.
- **DR-31 [P] Number keys move the lever,** and the player still sees it move.

### The kits

| Kit | What rises | Notes |
| --- | --- | --- |
| Reading | A mat, the glass, the reagent rack, the book of enchantments, the rune sheet | The item is set on the mat; the glass shows the rough rune shapes; a reagent jar is dragged onto one rune. The rune lighting, and the crack when a stress segment runs out, are where the physics pays off |
| Alchemy | The mortar, kettle, still and crucible, with a reagent rack and the book of enchantments | All four of K10's tools in one kit. Grinding, steeping, distilling and burning, K10's four processes, each done by hand |

## 8. The map

- **DR-32 [D] The map lies on the desk,** not in a kit.
- **DR-33 [D] It uses the same tilt.** Clicking the folded map unfolds it and leans the view in; clicking again folds it and levels the view. The hatch stays shut and the lever does not move.
- **DR-34 [D] A kit folds the map.** Moving the lever to a kit while the map is open folds the map away automatically.
- **DR-35 [P] Folding keeps the desk.** Opening the map lays it over everything without pushing props aside; folding it leaves everything as it was.

## 9. Under the desk

- **DR-36 [D] Under the desk holds** the adventurer files, the money (cash box and coin pouch), the drawer (stamps, stored loot), and the reagent and alchemy stockroom.
- **DR-36a [D] The ledgers stay in the drawer.** The tracking book, the day book and the stock ledger are records read, not things thought with. Clicking one brings it up onto the desk, open; closing it puts it back in the drawer, so they do not pile up.
- **DR-36b [D] Stored loot is the simulation's "desk" place.** A thing the guild owns can already lie at the desk (`Simulation.ITEM_ROOMS` in `sim/simulation.gd`), and no rule reads where a thing lies, so the drawer of loot is looks only. Unread pieces can wait there for the reading kit.
- **DR-37 [P] The stockroom.** Supplies live on a shelf here. The rack in a kit holds what is in use now and is restocked from below. What alchemy makes is stored here.
- **DR-38 [P] The kits are visible here** on their shelf, though they are reached through the lever.
- **DR-39 [P] The floor** collects whatever fell off the desk. Anything picked up here goes back to the desk.

## 10. Stepping away

- **DR-40 [D] The player can step away from anything,** and nothing forces them back. No view change, prompt or sound when someone walks up.
- **DR-41 [P] The hall strip shows who is waiting.** Since time only moves when a segment is spent, someone waiting at the counter costs nothing; the player sees them in the strip and levers back when ready.

## 11. What this replaces

| Earlier rule | Where | Change |
| --- | --- | --- |
| UXD-1: desk keeps about 20% of the base view; full desk top by looking down | `ux-direction-2026-12-03.md` (claude.ai project), built from `ux-rework-build-brief.md` | State 1 is the hall with a working desk at 40% (DR-3); looking down goes under the desk, not to the desk top |
| UXD-3: only things in use stay on the desk; books in a drawer or on a shelf | `ux-direction-2026-12-03.md` (claude.ai project), built from `ux-rework-build-brief.md` | Things in use still sit on the desk; kits and stock live under it (DR-25, DR-36) |
| UXD-4: money under the desk | `ux-direction-2026-12-03.md` (claude.ai project), built from `ux-rework-build-brief.md` | Kept (DR-36) |
| DSK-5: things that land sit along the edges; an open paper comes to the front | `layout-requirements.md` | Replaced by the physics desk (sections 4 and 5); arrivals along the back edge (DR-19). DSK-1 and DSK-4 were already replaced by UXD-1, UXD-5 and UXD-7 |
| Desk-top and under-desk views as separate moves (`tilt_down`) | `layout-build-plan.md` 4.2, which went from the desk to the shelf; `ux-rework-build-brief.md` section 5, which built today's three views (desk, desk top, under the desk) | State 1 to state 2 is the one look-down move (DR-4); the forward tilt is new (DR-21) |
| K3: reading on a paper on the desk top | `dispatch-puzzle-build-brief.md` section 8 | The reading kit (section 7) |
| K5b: the two books in the drawer under the desk, opened on the desk top | `dispatch-puzzle-build-brief.md` 10.5 and 10.9 | They stand on the desk (DR-19a) and open in the talk view (DR-9a, DR-9b) |
| K10: a bench paper on the desk top beside the reading paper | `dispatch-puzzle-build-brief.md` section 15 | The alchemy kit (section 7) |

For K3, K5b and K10 only the screen changes: the simulation's rules for reading, the books and alchemy stay as they are. When the redesign is built, `layout-requirements.md` marks DSK-5 as superseded by DR-19, as it marks the others.

## 12. Scope

- **DR-42 [D] Needed for the version 1 playtest.** This is part of finishing the redesign, not a new feature against the 10 December scope freeze.

## 13. Settled in draft 2

| Question | Answer |
| --- | --- |
| Books mid-interview | Both books open in the talk view (DR-9a) |
| Proportions | 40% desk at rest, 70% tilted (DR-3, DR-22) |
| Lever stops | Desk, Reading, Alchemy only (DR-27) |
| Scope | Version 1 playtest (DR-42) |

## 14. Settled in draft 3

| Question | Answer |
| --- | --- |
| The alchemy kit | K10's four tools in one kit (section 7) |
| The book of enchantments | To be built; one book for both kits (DR-30a) |
| Section 11's missing rows | K3, K5b and K10 added; only the screen changes |
| The ledgers | Stay in the drawer (DR-36a) |
| The two books in state 1 | In bookends on the desk (DR-19a) |
| Stored loot | The simulation's "desk" place, looks only (DR-36b) |
| The DSK row | DSK-5 only; `ux-rework-build-brief.md` section 5 cited |
| Physics | The desk's own motion, not Godot physics (DR-17, DR-17a) |
