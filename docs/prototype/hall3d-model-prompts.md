# Model prompts for the 3D hall

One text-to-3D prompt per prop of the 3D hall look test, for Meshy, Tripo or
the like. Each model replaces a placeholder with no code change: save it as
the file name given, in `res://prototype/hall3d/models/`. How the swap works,
and the fixes for a model that comes in turned or off centre, are in
[hall3d-readme.md](hall3d-readme.md).

## For every prop

Add this style block to each prompt:

> Low-poly 3D game asset, hand-made storybook high-fantasy style. Worn wood,
> whitewashed plaster, wrought iron and brass. Muted, earthy colours. Simple
> hand-painted textures with soft colour variation, no photographic detail.
> No text, letters, numbers, runes or logos anywhere. A single object,
> centred, with no ground plane, base or background.

And these rules for the file:

- **Format:** `.glb`, textures embedded, Y up.
- **Facing:** the front, the side people see in the hall, faces **−Z**
  (Godot's forward). Many generators face +Z; if a model shows its back, set
  its **Model rotation degrees** to Y 180 rather than re-exporting.
- **Size:** the sizes below are the real ones, in metres (width along X ×
  height along Y × depth along Z, as the prop faces you). The hall fits each
  model to its size by its bounding box, so a model at another scale still
  works, but proportions should be close: furniture keeps its own and is
  fitted inside the box; room pieces, windows, doors and the counter are
  stretched to exactly the box.
- **Polygons:** a few hundred to a few thousand triangles. The hall is drawn
  at 640 by 360 and snapped to a palette, so detail below a few centimetres
  will not show.
- **Colours:** close to palette v2's ramps (`wood`, `wgrey`, `cgrey`,
  `steel`, `gold`, `cork`, `leather`, `rust`, `cream`) look best, but the
  filter snaps every pixel to the palette anyway.
- **Origin:** anywhere. The hall sets each model on its prop's anchor point.

## The room

### Floor tile

- **File:** `floor_tile.glb`
- **Size:** 2 × 0.1 × 2 m
- **Facing:** the boards' top is up; the planks run along Z.

> A square 2 by 2 metre section of old wooden floorboards, eight long planks
> side by side with one butt joint in each, worn smooth and darker along the
> seams, a few knots and scuffs, slightly uneven plank tones.

### Ceiling tile

- **File:** `ceiling_tile.glb`
- **Size:** 2 × 0.25 × 2 m
- **Facing:** the underside is the side seen; the joist runs along X.

> A square 2 by 2 metre section of a tavern ceiling seen from below: rough
> whitewashed plaster between boards, with one dark wooden joist running
> across the middle of the underside. A slab, flat on top.

### Plain wall

- **File:** `wall_plain.glb`
- **Size:** 2 × 4.25 × 0.35 m
- **Facing:** the room side faces −Z.

> A 2 metre wide, 4.25 metre tall section of a medieval hall's wall:
> whitewashed plaster, slightly uneven and stained, above dark wooden
> wainscot panelling 1.1 metres high, with a moulded rail on top, a skirting
> board, and upright stiles dividing it into four panels. A thick slab, the
> panelled face on one side only.

### Wall with a window opening

- **File:** `wall_window.glb`
- **Size:** 2 × 4.25 × 0.35 m
- **Facing:** the room side faces −Z.

> The same plastered wall section with dark panelled wainscot, with a
> rectangular opening 1 metre wide, from 1.15 to 3.15 metres up, centred.
> The wainscot runs on beneath the opening, its rail forming a deep wooden
> sill. The opening goes right through the wall and is empty.

### Wall with a door opening

- **File:** `wall_door.glb`
- **Size:** 2 × 4.25 × 0.35 m
- **Facing:** the room side faces −Z.

> The same plastered wall section with dark panelled wainscot, with a
> rectangular doorway 1.3 metres wide and 2.4 metres tall, centred and
> starting at the floor. The doorway goes right through the wall and is
> empty.

### Partition

- **File:** `partition.glb`
- **Size:** 2 × 2.4 × 0.12 m
- **Facing:** either side; the side facing −Z faces the room.

> A free-standing 2 metre section of a dark wooden panelled partition, 2.4
> metres tall, like a screen between a desk and a hall: a stout frame with
> rails and stiles and six raised panels, finished on both sides, a capping
> rail along the top.

### Ceiling beam

- **File:** `beam.glb`
- **Size:** 12 × 0.35 × 0.3 m
- **Facing:** it runs along X.

> A long, heavy, rough-hewn dark oak ceiling beam, adze marks along its
> faces, slightly irregular edges, a few cracks along the grain.

### Post

- **File:** `post.glb`
- **Size:** 0.3 × 4 × 0.3 m
- **Facing:** any.

> A tall square dark oak post, rough-hewn, with chamfered edges and a simple
> wider block at the foot.

### Window

- **File:** `window.glb`
- **Size:** 1.1 × 2.1 × 0.16 m
- **Facing:** the room side faces −Z.
- **Note:** leave the panes **open (no glass)**. The hall draws the sky, the
  daylight and the sunbeams behind the frame.

> A tall mullioned window frame in dark wood for a medieval hall: an outer
> frame with one upright mullion and one transom making four lights, each
> divided by thin crossing lead cames into small diamond or square panes.
> The panes are empty openings, no glass.

### Front door

- **File:** `door.glb`
- **Size:** 1.5 × 2.55 × 0.3 m
- **Facing:** the room side faces −Z.

> A heavy front door of thick vertical oak planks in a stout wooden frame
> with a lintel, three long black wrought-iron strap hinges with nail heads,
> a ring handle and a keyhole plate. Closed.

## Furniture

### Counter

- **File:** `counter.glb`
- **Size:** 4 × 0.85 × 0.75 m
- **Facing:** the customers' side faces −Z. **The clerk's side, facing +Z,
  is the one the hall shows**: its top edge runs across the bottom of the
  picture.

> A long, solid front-desk counter of worn dark wood for an adventurers'
> guild, 4 metres long: a thick plank top with a rounded, worn edge on the
> clerk's side and paler patches rubbed smooth by elbows and papers, a front
> of raised panels on the customers' side, and a shelf beneath on the
> clerk's side.

### Table

- **File:** `table.glb`
- **Size:** 2.4 × 0.76 × 0.8 m

> A long tavern trestle table: a thick top of three planks with worn,
> slightly rounded edges and old rings and scratches, on two splayed trestle
> legs joined by a stretcher.

### Bench

- **File:** `bench.glb`
- **Size:** 2.2 × 0.45 × 0.3 m

> A long, plain wooden tavern bench: a thick plank seat on two stout legs
> joined by a stretcher, worn smooth where people sit.

### Hearth

- **File:** `hearth.glb`
- **Size:** 3 × 4 × 0.9 m
- **Facing:** the back stands against the wall; the fire opening faces −Z.
- **Note:** leave the firebox open and without flames. The hall adds the
  fire and its light, about 0.45 m in from the back.

> A big stone fireplace for a guild hall: a wide firebox opening about 1.4
> metres wide and 1.25 metres tall, framed by stone jambs, with a deep,
> wide wooden mantel shelf on stone corbels at about 1.7 metres, and a stone
> chimney breast rising above it to the ceiling. A stone hearth slab in
> front, two iron firedogs and a few charred logs inside.

### Quest board

- **File:** `quest_board.glb`
- **Size:** 1.6 × 1.25 × 0.08 m
- **Facing:** the back hangs on the partition; the cork faces −Z.
- **Note:** the notices must be blank. The board is too far off to read.

> A large cork notice board in a heavy dark wooden frame, with a dozen
> blank paper notices of different sizes and paper tones pinned to it with
> red-headed pins, a few curled at the corners, and a small blank brass
> plaque fixed to the middle of the frame's top rail.

### Coat pegs

- **File:** `coat_pegs.glb`
- **Size:** 1.2 × 0.12 × 0.12 m
- **Facing:** the back is fixed to the wall; the pegs point toward −Z.

> A dark wooden wall rail 1.2 metres long with five turned wooden pegs
> angled slightly upward, fixed with iron nails.

### Log pile

- **File:** `log_pile.glb`
- **Size:** 0.79 × 0.41 × 0.4 m

> A small, neat stack of split firewood logs, bark on the outsides and pale
> split faces, three rows tapering toward the top.

## Clutter

### Coat

- **File:** `coat.glb`
- **Size:** 0.44 × 1 × 0.16 m
- **Facing:** hanging from its top back point, the front faces −Z.

> A heavy wool travelling coat hanging from a peg by its collar loop,
> falling in long folds, a little worn at the hem, a few buttons.

### Hat

- **File:** `hat.glb`
- **Size:** 0.36 × 0.16 × 0.36 m

> A wide-brimmed felt traveller's hat with a soft crown and a leather band,
> its brim a little floppy.

### Tankard

- **File:** `tankard.glb`
- **Size:** 0.12 × 0.13 × 0.1 m (width with the handle)

> A wooden tankard of staves bound with two iron hoops, with a handle on one
> side.

### Candle

- **File:** `candle.glb`
- **Size:** 0.1 × 0.1 × 0.1 m
- **Note:** no flame. The hall adds the flame and its light at 0.1 m up.

> A short, stubby wax candle with drips down its sides, standing in a small
> round brass dish with a finger loop.

### Loaf

- **File:** `loaf.glb`
- **Size:** 0.26 × 0.11 × 0.15 m

> A crusty oval loaf of country bread with slashes across its top and a
> floured crust.

### Plate

- **File:** `plate.glb`
- **Size:** 0.24 × 0.02 × 0.24 m

> A plain, round wooden trencher plate, worn and knife-scored.

### Bell

- **File:** `bell.glb`
- **Size:** 0.1 × 0.1 × 0.1 m

> A small brass counter bell, a domed bell on a round brass base with a
> plunger button on top, slightly tarnished.

### Inkwell

- **File:** `inkwell.glb`
- **Size:** 0.1 × 0.2 × 0.07 m (height with the quill)

> A small squat glass inkwell of dark blue glass with a pewter collar, with
> a long cream feather quill standing in it, leaning to one side.
