# Talk portraits

Drawn portraits for the talk view go here. The game works without any: a
character with no file gets a stand-in built from their hall figure
(`ui/art/portraits.gd`).

## Files

- `<id>.png`: the portrait, 128 by 160 art pixels, on transparency. The
  game shows it at 3 screen pixels to the art pixel (384 by 480). The
  bottom 20 art rows stand behind the counter, so keep the face above them.
- `<id>.json`, optional, beside it:
  - `"bust": [x, y, 64, 64]`: the square cut used on the adventurer's file
    and for side figures at the counter. Without it the cut is
    `[32, 8, 64, 64]`.
  - `"head": [x, y]`: the middle of the forehead. A head bandage is drawn
    over the portrait there when the person is badly hurt. Without it no
    overlay is drawn.

`<id>` is the adventurer, staff or townsperson id as it is written in
`data/` (for example `a01`).

## Later

Generated characters, who have no fixed id before a campaign starts, get
layered portraits (a face, hair, clothing and gear drawn apart and put
together). That is part of the art plan, groups 4 and 5 of the art asset
list, and is not built yet.
