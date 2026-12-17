# Item Pictures Build Brief: A Drawing for Every Item

Draft 2, 16 December 2026. For the Claude Code session that builds the new item pictures, and for David.

This brief turns the proposed item pictures into work: the ones on the design canvas, board 15 (today's beside the proposed) and board 14 (every item and furnishing with its new picture, as the stock book would show it). It was checked against the code at ff3cef6. The pictures are drawn already. Its appendix, `docs/design/item-pictures-drawings.md`, holds all 95, written as GDScript ready to copy in, with the painting function they were checked with. Where a detail was open, this brief decides it and lists the decision in section 10 (IP-1 onward).

Draft 2 takes in David's answers to draft 1's questions (section 13). He accepted its recommendations and asked for the furnishings to be drawn too. They are, and with them grave wax and the crate an unknown id falls back to, so `ItemArt` no longer needs its painted shapes, and they go.

Line numbers below are as of ff3cef6 and will drift; the function names will not.

As built, the drawings are in a JSON file, `ui/art/item_pictures.json`, not a script: a script keyed by item ids breaks the guard on content ids. Section 14 has this and the build's other departures.

---

## 1. What this delivers

When it is done:

- Every item has a picture of its own, drawn pixel by pixel in the game's palette: the 76 in `data/items.json`, the two remedies and the six reagents with a price, 84 in all. Today the 84 share 34 shapes in two colours each. Nine are the same bundle, seven the same gem, six the same bottle and six the same jar.
- The eight furnishings in the clerk's room are drawn the same way, and so is grave wax, the reagent nobody sells.
- The new pictures show wherever a thing is drawn now, and nothing else on screen changes. That covers the Armoury and the Cellar, a thing carried (in hand and as the ghost over a slot), the things at the desk and on the counter, the Magic Room's circle, and the furnishings' spots upstairs. Each is still 16 art pixels square, 48 on screen.
- Worn, sound and fine still look different. Worn things are duller and nicked, fine things a touch brighter with a glint. Today 18 of the 84 items look the same fine as sound, because the glint's fixed places miss them; after this, none do.
- A piece a plot's band brings back is drawn as a parcel in sacking, tied with cord and tagged. Today it falls back to a brown crate (2.1).
- An id with no drawing is drawn as a crate, as today, but a crate drawn like everything else.
- `ItemArt` paints only drawings. Its 41 painted shapes, and its reading of the data files, go.

The game's rules do not change, and neither do its data files.

## 2. Where to start

- **Base:** the default branch once `claude/blissful-keller-q9sgny` (this brief and its appendix) has merged into it.
- **Read first:**
  - This brief and `docs/design/item-pictures-drawings.md`.
  - The design canvas, boards 14 and 15, and the note beside them on how the pictures were made.
  - `CLAUDE.md` on running the tests.
- **In `ui/`:**
  - `art/item_art.gd`, the whole file (291 lines): `has_picture` (:24), `pictures` (:30), `picture` (:52), `image` (:60), `_line` (:83), `_paint` (:92).
  - `art/pixel.gd`: `grid` (:105) and `outline` (:115), which the new painting uses.
  - `art/figures.gd`: `GRIDS` (:31) and `image` (:544), the house's way of keeping a drawing as rows of letters with a palette.
  - The callers, which do not change: `views/store_view.gd` `_picture` (:384) and the ghost (:490), `views/desk_view.gd` `thing_button` (:181), `hands.gd` `picture_of` (:91), `views/rooms/magic_room_view.gd` `show_circle` (:132), and `views/own_room_view.gd` `_show_spots` (:193, the furnishings).
- **In `sim/`, to read only:** `plot_content.gd`, `LOOT_PREFIX` (:56) and `LOOT_PICTURE` (:58); `game_data.gd`, `item_def` (:1071).
- **Tests that pin today's pictures.** Both should pass unchanged:
  - `test_store_view.gd`, `test_every_item_has_a_picture_in_each_wear` (:186): every item has a picture in each wear, and worn differs from sound.
  - `test_reagents.gd`, `test_a_reagent_with_a_price_is_an_item_with_a_picture` (:55).
  - No test looks at a furnishing's picture today.
- **Other work in flight:** pull request #119 (dispatch puzzle K10, part one: the alchemy bench's simulation), open as of this draft, touches `data/items.json`, `data/reagents.json`, `tests/test_reagents.gd` and `ui/art/item_art.gd`. It adds no item with a picture of its own. It makes grave wax an item once the bench can make it (with a `value` of 30), so with it the items number 85; grave wax's drawing is already in `PICTURES`, and its reagent test still finds a picture. Its one change to `item_art.gd` is the comment above `FILES`, which this build removes; if the two meet, take this build's side. Nothing in this brief waits for it.

### 2.1 What the code does today

- Each record in `data/items.json`, `data/furnishings.json`, `data/reagents.json` and `data/remedies/*.json` has a `"picture"`: a shape, a main colour and a second colour, the colours by their names in the palette. `ItemArt.pictures()` reads all four once. `_paint` draws the shape, one of 34 for items and 7 more for furnishings, in the two colours, and `Pixel.outline` rings it.
- Worn darkens both colours, the main one also towards `STONE_2`, and puts nicks at three fixed places, (5, 6), (10, 9) and (7, 11), where something is painted. Fine puts white glints at (4, 3), (5, 2) and (3, 4) where anything is opaque. That is after the outline, so a glint can land on the outline; where all three places are empty, as on 18 items, fine looks the same as sound.
- An id with no picture falls back to a crate, `["crate", WOOD_4, WOOD_2]`.
- **Plot finds draw as that crate.** A piece a plot's band brings back has an id that begins `plot_loot:`. `GameData.item_def` builds its record on the fly with `PlotContent.LOOT_PICTURE`, a bundle in two stone colours. `ItemArt` never sees that record, because it reads only the data files, so `has_picture` is false for a plot find and its picture is the crate. This was checked in Godot at ff3cef6: `ItemArt.image("plot_loot:anything")` is the same image as for an id nobody knows.
- Nothing outside `item_art.gd` calls `pictures`, `_paint` or `_line`, or reads `FILES` or `REMEDIES`.

## 3. House rules this work must keep

Breaking any of them is a bug.

1. **No changes under `sim/`, and none to the data files.** The pictures are looks only. If anything seems to need a change there, stop and ask David.
2. Art is painted in code in `ui/art/`, the same every time for the same inputs. The drawings are constants in a script, as `figures.gd` keeps its figures.
3. **Every colour is the palette's.** A drawing's key names constants of `ui/art/palette.gd` and nothing else. No new colours.
4. The callers keep their calls. `ItemArt.picture(id, wear)`, `ItemArt.image(id, wear)` and `ItemArt.has_picture(id)` keep their names and arguments, so nothing outside `ui/art/` changes.
5. The drawings are copied as the appendix has them. A drawing that needs changing is changed in its rows, not painted over in code.
6. Tests are GUT tests, run as `CLAUDE.md` says. A new source or test file goes in `tests/modules.json`. Read the summary, not the exit code.
7. The README is kept current. Design documents use no em or en dashes.

## 4. The drawings (IP-1, IP-2)

- **A new script, `ui/art/item_pictures.gd`,** with three constants copied from the appendix:
  - `PICTURES`: the drawings by id, for the 84 items, the 8 furnishings and grave wax, in order of id;
  - `PLOT_FIND`: the drawing for every plot find;
  - `FALLBACK`: the crate, for an id with no drawing.

  It is about 2,060 lines, nearly all rows of letters.
- **A drawing** is a dictionary of two things:
  - `"rows"`: 16 strings of 16 letters, one letter to an art pixel.
  - `"key"`: each letter to its palette colour, as `P.BLUE_2`. Letters belong to their drawing; most drawings use five to eight.
  - `.` is empty. `#` is the outline colour drawn inside the thing: a hole, a seam, an eye, a gap between two pieces. It is in no key, and it never changes with wear.
- **The outer ring of every drawing is empty,** so the outline added round the outside always has room.
- **Some choices in the drawings were made on purpose.** David has seen them and they stand:
  - Things alike in kind are told apart by what they are, not by colour alone. The Ashford falchion lies flat with a knuckle bow and a red grip, where the silvered blade is drawn on the slant. The three rings have different bezels: a blue stone on the silver tongue ring, a red seal on the Calloway signet, a skull on the wight ring. The drover's whistle lies flat, so it is not taken for the drillmaster's baton or the rowan wand. The wolf-pelt rug lies sideways with its head toward you, grey, so it is not taken for the bear hide, which hangs spread and brown.
  - The blessed amulet is a lantern pendant, the guild's lamp. The dented arms are a nasal helm with a broken sword in front of it. The two-faced coin is two coins, each showing a head.
  - The furnishings follow their descriptions: the lamp's chimney has its dent, the painted view is the river at dusk, a herbal on the shelf has a leaf sticking out, the quilt has a corner folded back, the rosemary has a few blue flowers, and the washstand's basin is chipped at the rim. Grave wax is a candle burned down into its own pool.
  - Every pair of drawings differs in at least 10 pixels of shape alone (which pixels are painted), colour aside. The closest are the silver tongue ring beside the Calloway signet, and spring water beside the necromancer's phial.

## 5. Painting a drawing (IP-3 to IP-5)

`ItemArt.image(id, wear)` changes. `picture`, the cache and the callers do not.

1. **Find the drawing.** `PICTURES[id]` if there is one. Otherwise `PLOT_FIND` if the id begins with `PlotContent.LOOT_PREFIX`. Otherwise `FALLBACK`.
2. **Colour it for its wear.** Every colour in the key changes the same way. Worn is `colour.darkened(0.2).lerp(P.STONE_2, 0.2)`. Fine is `colour.lightened(0.08)`. Sound is the colour as drawn. `#` is always `P.OUTLINE`.
3. **Paint it.** `Pixel.grid` with the key, then `Pixel.outline(img, P.OUTLINE)`, as now.
4. **Mark the wear on the thing itself.** Take the painted pixels (every letter but `.` and `#`) in order from the top left: by x + y, then by y.
   - Worn: for each of today's three nick places, (5, 6), (10, 9) and (7, 11), the painted pixel nearest it becomes `P.OUTLINE`. On a tie, the first in that order.
   - Fine: the first painted pixel, and the pixels right of it and below it where they are painted, become white.
5. **`has_picture(id)`** is true for an id in `PICTURES` and for any plot find, and false otherwise.
6. **What goes:** `pictures()`, `FILES`, `REMEDIES`, `_paint` and `_line`. The file's opening comment says what it paints now.

Today's fixed places suited shapes that all filled the square the same way. The drawings fill it differently, so a nick at a fixed place can fall on empty space and a glint on the outline. The nearest painted pixel always marks the thing. Section A of the appendix gives steps 2 to 4 as one function, `_drawn(entry, wear)`. It was run in Godot 4.7.2 at ff3cef6 over all 95 drawings in all three wears, and its images matched the mockups to within one step in one colour channel.

The cache stays keyed by id and wear. Every plot find has the same picture, so all of them may share one cache entry under the prefix; that is a saving, not a rule.

## 6. Plot finds (IP-6)

- **One drawing for every plot find:** a parcel wrapped in sacking (`STONE_1` to `STONE_3`), tied crosswise with cord (`LEATHER_1`, `LEATHER_2`) in a bow, with a cream tag on a string (`CREAM_1`, a mark in `RED_1`). It says "brought back, not known yet", and it keeps to the stone colours `LOOT_PICTURE` names.
- `ItemArt` knows a plot find by `PlotContent.LOOT_PREFIX`. Using the constant, rather than copying the string, keeps the two in step.
- The simulation is untouched. `LOOT_PICTURE` stays as it is; once this is built, nothing on screen reads it.

## 7. What goes, and what stays (IP-7, IP-8)

- **The furnishings and grave wax are drawn,** in `PICTURES` beside the items. Furnishings show only sound, as now; their drawings take the three wears all the same, as everything does.
- **The painted shapes go:** all 41 of them, with `_paint`, `_line` and the reading of the data files. Nothing is left that only a shape could draw: an id with no drawing gets the crate, now `FALLBACK`.
- **The `"picture"` field stays in every data file,** and `Remedies` and `Reading` pass it on as now, but nothing on screen reads it once this is built. Taking it out touches `sim/remedies.gd`, `sim/reading.gd`, four kinds of data file and the tests of the `quests` module, so it is left for a change that is allowed to touch `sim/`. Meanwhile it does no harm. The README's note on the field says it is no longer drawn from.

## 8. Tests

- **Keep** `test_every_item_has_a_picture_in_each_wear` and `test_a_reagent_with_a_price_is_an_item_with_a_picture` as they are. Both must pass.
- **A new `tests/test_item_pictures.gd`:**
  1. Every item in `GameData.load_default().items`, and every furnishing, has a drawing. Every drawing is of an item, a furnishing or grave wax: no strays left behind by a renamed thing.
  2. Each drawing is well formed. It has 16 rows of 16. Every letter in its rows is `.`, `#` or in its key. Every letter in its key is used. Every colour in its key is a constant of the palette. Its outer ring is empty. `PLOT_FIND` and `FALLBACK` pass the same checks.
  3. No two drawings look alike: every pair in `PICTURES`, with `PLOT_FIND` and `FALLBACK`, differs in at least 8 pixels of shape (painted or not), colour aside. The closest pair today differs in 10.
  4. For every item, its worn, sound and fine pictures all differ from one another.
  5. A plot find has a picture: `has_picture` is true for an id with the prefix, its image is `PLOT_FIND`'s and not the crate, and two plot finds look the same.
  6. An id nobody knows has no picture by `has_picture`, and its image is `FALLBACK`'s.
- **`tests/modules.json`:** `ui/art/item_pictures.gd` joins the `ui_desk` module's `sources`, beside `ui/art/item_art.gd`, and `test_item_pictures.gd` its `tests`.
- **Golden masters.** Nothing under `sim/` or `data/` changes, so they stand. If either moves, find out why before recording it again.

## 9. The README and the screenshots

- **The README:**
  - a status row for this brief, saying what was built;
  - in "Project layout", under `ui/art/`, a line for `item_pictures.gd` ("The drawing of every item and furnishing, of a plot's finds and of the crate, as rows of letters"). `item_art.gd`'s line ("A small picture of every item, worn, sound or fine, and of every furnishing") still holds;
  - in the data files table, the rows for `data/remedies/` and `data/reagents.json` name a `picture`: say there that the screen no longer draws from it, and that the drawings are in `ui/art/item_pictures.gd`.
- **Screenshots** for the pull request, with `tools/screenshot.gd` at 1080 and 1200 high: `room_armoury`, `room_cellar`, `room_magic_room`, `hall` and `desk_top` (things on the counter and at the desk), and `room_stairs` (the furnishings). Pick a seed and enough days for the stores to hold worn and fine things, and for a furnishing or two to be bought. A plot find needs a campaign that reached a plot's end; if none is at hand, a test image of `PLOT_FIND` in its three wears will do.

## 10. Decisions this brief takes

| # | Question | Decision |
| --- | --- | --- |
| IP-1 | Where the drawings live | Constants in a new script, `ui/art/item_pictures.gd`, as `figures.gd` keeps its figures. Not in `data/`: nothing in the simulation reads a picture, and a data change would run the `quests` module's tests for looks alone. Not a file per thing: 95 files to keep in step with the data, where one script is checked whole by one test. As built, a JSON file in the same place, `ui/art/item_pictures.json` (section 14) |
| IP-2 | What a drawing is | 16 by 16 art pixels, as now. Rows of letters with a key of palette colours for each drawing. `.` empty, `#` outline inside. The outer ring empty |
| IP-3 | Worn and fine, now that a picture has many colours | Every colour changes the same way: worn, darkened 0.2 and then 0.2 of the way to `STONE_2`; fine, lightened 0.08. These are the mockup's. Fine stays about as quiet as today (David, draft 1's question 4) |
| IP-4 | Where the nicks and the glint go | Nicks on the painted pixels nearest today's three places. The glint on the painted pixel nearest the top left, and its right and lower neighbours. Never on empty space or the outline |
| IP-5 | An id with no drawing | The crate, drawn like everything else (`FALLBACK`). The painted shapes go. A test keeps every item and furnishing drawn |
| IP-6 | Plot finds | One drawing for all of them, a tied parcel with a tag in the stone colours of `LOOT_PICTURE`, chosen by `PlotContent.LOOT_PREFIX`. This ends the crate (David, draft 1's question 2) |
| IP-7 | The furnishings and grave wax | Drawn too (David, draft 1's question 1) |
| IP-8 | The data's `"picture"` field | It stays, unchanged and no longer drawn from. Taking it out is left for a change allowed to touch `sim/` |
| IP-9 | How many pull requests | One. The drawings show nothing without the painting, and the painting has nothing to show without the drawings |

## 11. Pull requests, in order

1. **Item pictures: a drawing for every item.** `ui/art/item_pictures.gd` from the appendix; the changes to `ItemArt` in section 5, the shapes taken out; `tests/test_item_pictures.gd`; `tests/modules.json`; the README; the screenshots.

Run the tests it touches, as `CLAUDE.md` says. That should be the `ui_desk` module; `--list` shows what the runner picks and why. No `--slow`: the change is not meant to leave the game as it was on screen, and the simulation does not move.

## 12. Done when

Played by hand at 1920 by 1080 and 1920 by 1200:

- In a full Armoury and a full Cellar, every thing can be told from every other at a glance, with no hover needed to tell the bundles, gems, bottles and jars apart.
- The same item worn, sound and fine, side by side, looks duller and nicked, as drawn, and brighter with a glint.
- A thing picked up shows the same drawing in hand and as the ghost over a slot, and at the desk.
- A thing laid in the Magic Room's circle for the warden shows its drawing there.
- A plot find shows the parcel, not the crate.
- The clerk's room shows each furnishing drawn, on its spot.
- The tests the runner picks pass, the new file among them, and the summary shows no `FAILED`, `DID NOT RUN` or `PROBLEM` line.

## 13. Questions answered

David answered draft 1's four questions on 16 December 2026, taking its recommendations and asking for one thing more.

1. **The furnishings.** Draw them too. They are in the appendix, with grave wax and the crate, and the painted shapes go (IP-5, IP-7).
2. **One picture for every plot find.** Yes, one parcel (IP-6). If a plot's piece ever wants a drawing of its own, the record `item_def` builds already carries a picture, and `ItemArt` could read it from there; that needs `ItemArt` to ask `GameData`, which it does not do now.
3. **The drawings.** They stand as drawn (section 4).
4. **Fine at a glance.** It stays about as quiet as today: a touch brighter, with a glint (IP-3).

No questions are open.

## 14. As built

Where the build departs from the text above:

- **The drawings are a JSON file, `ui/art/item_pictures.json`, not constants in `ui/art/item_pictures.gd`** (IP-1, section 4). `tests/test_no_content_ids.gd` keeps item and furnishing ids out of the strings of every script under `sim/` and `ui/`, unless `sim/content_hooks.gd` lists them with a reason (game scope 5.2). A script keyed by 93 ids broke it 91 times, and listing every one as a hook would leave the guard meaning nothing. The file holds what the script would have: `pictures` (for each id, a `key` from each letter to the name of a palette colour, and its `rows`), `plot_find` and `fallback`. It stays in `ui/art/`, not `data/`, for IP-1's reasons: only the screen reads it, and any change under `data/` runs the `golden` module's campaigns. `ItemArt` reads it once and turns the names into the palette's colours. The screen reads `data/fixtures.json` the same way already (`room_view.gd`).
- **`ItemArt.pictures()`** now gives every thing's own drawing by id, its colours read. The old `pictures()`, which gathered the data's `picture` fields, went with the shapes; nothing else called it. `ItemArt.drawing(id)` gives the drawing a thing is painted from: its own, the plot find's or the crate.
- **`PlotContent.LOOT_PREFIX`** joins the classes the screen may name, in `tests/test_ui_allowlist.gd`: the item art tells a plot find by its id's prefix, a word, not state.
- **The tests** (section 8) read the file as written, so a key naming a colour the palette lacks fails test 2, where `ItemArt` would leave that letter unpainted.
- **`tests/modules.json`** lists `ui/art/item_pictures.json` among the `ui_desk` module's `sources`.
