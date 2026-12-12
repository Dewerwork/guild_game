# The 3D hall look test

A stand-alone Godot scene that shows the guild hall in 3D from the clerk's
seat at the front desk, through a pixel-art filter. It tests whether a live 3D
hall, arranged by moving props in the editor, can give the game its look. It
is not part of the game: nothing in `sim/`, `ui/` or `data/` uses it, and the
game never loads it.

Everything lives in `res://prototype/hall3d/`:

| Path | What it is |
| --- | --- |
| `hall3d.tscn` | The hall. Open this. |
| `hall3d.gd` | The hall's root: time of day, light setups, camera, style filter, editing helpers |
| `props/` | One scene per prop, each with a model slot |
| `models/` | Where generated models go: `<prop_name>.glb` (empty for now) |
| `scripts/` | The prop slot, placeholders, palette reader, lights, marks, stand-ins, the picture |
| `shaders/` | The style filter, the outline pass, the sunlight shafts |
| `tools/` | Command-line screenshots and marks export |
| `hall3d_marks.json` | The staging marks, projected to the 640 by 360 picture |
| `hall3d_guild_hall.tscn` | The same look test around the guild hall model (see [The guild hall model](#the-guild-hall-model)) |
| `guild_hall/` | The guild hall model: 47 meshes, its scene and its script |
| `hall3d_guild_hall_marks.json` | The guild hall's staging marks |

Palette v2 is read from `res://art/palette/guild_palette_v2.gpl`, the
style guide's palette file. Every colour in the hall (placeholders, lights,
the filter) is a palette name, so changing the file changes the hall.

The model prompts are in [hall3d-model-prompts.md](hall3d-model-prompts.md).

## Open it and run it

1. Open the project in Godot 4.7. It uses the Compatibility renderer, like the
   game.
2. Open `res://prototype/hall3d/hall3d.tscn`.
   - The **3D** view is for arranging the hall. It shows the scene through the
     editor's camera, without the filter, with each staging mark drawn as a
     coloured disc, an arrow and its id.
   - The **2D** view shows the picture: what the desk camera sees, 640 by 360
     scaled by 3 to 1920 by 1080, through the style filter. It updates as you
     move things in the 3D view, so it is worth keeping open in a second
     window or flicking between the two.
3. Run it with **Run Current Scene** (F6). The game's own main scene is
   untouched.

Keys while it runs:

| Key | Does |
| --- | --- |
| 1, 2, 3, 4 | Morning, day, evening, night |
| P | Palette lock on and off |
| D | Dithering on and off |
| O | Outline on and off |
| G | Grain on and off |
| E | Show only the edges the outline pass found (red silhouettes, green creases) |

### Screenshots

The screenshots in the pull request come from a tool that needs a display,
which Godot's headless mode does not have. On Linux without one, use `xvfb-run`:

```bash
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 -s res://prototype/hall3d/tools/screenshots.gd -- --out=/tmp/hall3d
```

It saves `morning.png`, `day.png`, `evening.png` and `night.png` at 1920 by
1080. `--times=day,night` takes only some; `--raw` also saves each without the
palette lock and outline; `--edges` saves what the outline pass found.
`--scene=res://prototype/hall3d/hall3d_guild_hall.tscn` takes the guild hall
instead, and `--prefix=guild_hall_` puts a word in front of each file's name.

## Swap in a model

1. Save the model as `res://prototype/hall3d/models/<prop_name>.glb`, for
   example `models/table.glb`. The names are the prop scenes' names in
   `props/`, and each prop's prompt in
   [hall3d-model-prompts.md](hall3d-model-prompts.md) gives its file name.
2. That is all. The editor imports it, and every copy of that prop in the open
   hall shows the model in place of its placeholder, in the 3D view, the 2D
   view and in play. Take the file away and the placeholders come back.

The model is fitted to the prop's real size (in metres, one unit is a metre)
and set on the prop's origin, so a model can come in at any scale and with its
origin anywhere. What matters is that its **front faces −Z**, Godot's forward.
If one shows its back, set its fix (below) rather than editing the file.

Each prop node has these settings, under **Imported model** in the inspector:

| Setting | What it does |
| --- | --- |
| Fit | How the model is made the prop's size. **Auto** uses the prop's own way: **Stretch** to exactly the prop's box (room pieces, the counter, windows and doors, which must line up), **Box** to fit inside it at its own proportions (most furniture and clutter), **Height** or **Width** to match that one measure (coats, tankards, inkwells; plates and coat pegs). **None** shows the model as it comes, moved only by the fixes. |
| Model rotation degrees | Turns the model before it is fitted. Many generators face +Z: try Y 180. |
| Model scale | Scales the model after it is fitted, to make one bigger or smaller than its spec. |
| Model offset | Moves the model after it is fitted, in metres. |
| Use placeholder | Shows the placeholder even with a model there, to compare the two. |
| Reload model | Reads the file again. The hall also does this by itself whenever the editor's files change. |

The fixes are set on one prop node, so they apply to that copy. To fix every
copy, set them in the prop's scene in `props/`.

Each prop's size, its origin (the "align" point) and how it fits are in
`scripts/prop_specs.gd`, which also builds the placeholders. The model prompts
give the same sizes.

## Rearrange the hall

The scene tree is grouped:

| Group | Holds |
| --- | --- |
| Room | Floor and ceiling tiles, the walls (back, left, right), beams and posts, the partition |
| Furniture | The counter, tables and benches, the quest board, coat pegs, log pile (the hearth, windows and front door are in Room's back wall) |
| Clutter | What stands on the counter and tables, and hangs on the pegs |
| Lights | The sun and the bounce light (the fires and window light live on their props) |
| Marks | The staging marks, in groups by table, wall, counter, door, board and hallway |
| StandIns | Six stand-in figures |

Move props with the editor's move and rotate tools. While you drag, a prop
snaps to its own grid:

| Kind | Grid | Turns in steps of |
| --- | --- | --- |
| Room pieces (floor, ceiling, walls, beams, partition) | 0.5 m | 90° |
| Fixed to a wall (windows, doors, posts, quest board, coat pegs) | 1 cm | 90° |
| Furniture (counter, tables, benches, hearth, log pile) | 10 cm | 15° |
| Clutter | 1 cm | 15° |

Height snaps to 5 cm, or to the prop's grid if that is finer. A prop's
**Grid step** (under Snapping) overrides its grid; the root's **Snap in
editor** turns snapping off for everything.

To add a prop, drag its scene from `props/` into the right group in the scene
tree (or instance it with the chain-link button). Duplicate one with Ctrl+D.

The hall's numbers, to place things by hand:

- One unit is one metre. The floor is at y 0, the ceiling's underside at 4 m.
- The desk camera is at (0, 1.2, 0) looking down −Z. The hall runs from x −5
  (left wall) to x 7 (right wall) and from z 2 (behind the desk) to z −14
  (the back wall).
- Wall pieces are 2 m wide and 4.25 m tall (they run up past the ceiling
  tiles so no daylight leaks in where they meet). Their room side is on their
  origin: put them on the wall's line, on 2 m centres, turned to face into the
  room (back wall 180°, left wall −90°, right wall 90°).
- `wall_window` and `wall_door` have openings. A `window` goes in a window
  opening at 1.1 m up, a `door` in a door opening at the floor, both on the
  wall's line and turned the same way as the wall.
- Each window carries its daylight (a `Daylight` child), the hearth its `Fire`
  and each candle its `Flame`, so they move with them.

## The camera

On the root, under **Camera**:

| Setting | Default | What it does |
| --- | --- | --- |
| Camera position | (0, 1.2, 0) | Where the clerk's eyes are, in metres: seated, 35 cm above the counter top. |
| Camera angle | (0, 0, 0) | Tilt, turn and roll in degrees. Keep them at 0 for a true one-point perspective. |
| Camera fov | 40 | The vertical field of view, in degrees. |
| Lens shift | (0, 0.2) | Slides the picture without turning the camera, so upright lines stay upright. y raises the eye line: 0 puts it halfway down, 0.2 puts it 40% of the way down (the back wall's middle then sits about a third of the way down), 0.33 a third of the way down. x slides it sideways. |

With these the counter's near edge fills the bottom fifth of the picture, the
back wall's floor line is just above the middle, and someone standing 2 m from
the desk shows head and all.

## The style filter

One full-screen shader on the 3x upscale (`shaders/style_filter.gdshader`),
worked out per art pixel, so the picture stays on the 640 by 360 grid. Its
settings are on the root, under **Style filter**, in the order it applies them:

| Setting | Default | What it does |
| --- | --- | --- |
| Outline | on | Draws lines in the palette's outline colour (#17141f) where depth jumps (silhouettes) and where surfaces fold (creases). |
| Outline strength | 0.6 | How dark the lines are, from nothing to full outline colour. |
| Crease strength | 0.35 | How strong creases are next to silhouettes. |
| Silhouette threshold | 0.03 | How big a jump in depth makes a silhouette, as a share of the distance. Lower draws more lines. |
| Crease angle | 50 | How sharp a fold makes a crease, in degrees. Lower draws more lines. |
| Grain | off | Subtle moving film grain. |
| Grain strength | 0.2 | How strong the grain is. |
| Dither | on | Ordered (4 by 4 Bayer) dithering while snapping to the palette, so gradients break into a fine pattern rather than hard bands. |
| Dither strength | 0.2 | How much the dither moves a colour before it snaps: 0.2 is light, 1 is heavy. |
| Palette lock | on | Snaps every pixel to the nearest colour of palette v2, compared in OKLab, so "nearest" is how near they look. |
| Excluded ramps | none | Ramps the lock may not snap to (for example `arcane`), for when a colour turns up where it should not. |
| Show edges | off | Shows only what the outline pass found: red silhouettes, green creases. For tuning the two thresholds. |

The outline pass needs the 3D depth, which the Compatibility renderer does
not hand to a 2D shader. So a second 640 by 360 view of the same hall, from the
same camera, finds the edges (`shaders/edge_pass.gdshader`) and the filter
reads its result. It costs a second render of the hall at the art size.

## The light

The light rules from the style guide: shadows are a cool, deep blue-grey,
warmth comes from the light sources (sun, fire, candles), and nothing is pure
black or pure white (palette v2 has neither, and the lock keeps every pixel in
the palette).

### Time of day

The root's **Time of day** picks one of four light setups: morning, day,
evening or night. At night the sun is off, the windows are dark, and the
hearth and candles carry the room.

Each setup is a resource on the root, under **Light setups**. Click one open
to tune it; the hall changes as you type. Colours are palette names (the
inspector offers the list).

| Setting | What it does |
| --- | --- |
| Sun energy | How bright the sun is. 0 turns it off. |
| Sun colour | The sunlight's colour. |
| Sun height | How high the sun stands, in degrees above the horizon. Lower throws the window patches further into the room. |
| Sun from | Where it comes from, in degrees: 0 is straight in through the back wall, positive from the right as seen from the desk. |
| Window colour | The sky in the window panes. |
| Window brightness | How bright the panes are. |
| Window fill colour, energy | Soft light from each window into the room, without shadows. |
| Shaft colour, strength | The faint shafts of sunlight in the air between each window and the floor. |
| Dust motes | Dust drifting in the window light (only while the sun is out). |
| Ambient colour, energy | The light that fills every shadow. Keep it a cool blue-grey. |
| Bounce colour, energy | Soft light from behind the desk (the Lights/Bounce node), standing in for light bounced around the hall, so faces turned to the clerk and the counter top can be read. No shadows. |
| Exposure | Scales the whole picture's brightness. |
| Hearth | Multiplies the hearth's light. |
| Candles | Multiplies every candle's light. 0 snuffs them. |

The setups as they stand:

| | Sun | Windows | Ambient | Bounce | Hearth, candles |
| --- | --- | --- | --- | --- | --- |
| Morning | 2.4, fire_4, low (20°) from the right | sky_4 | cgrey_3, 1.1 | cream_2, 0.8 | 0.5, 0.3 |
| Day | 2.6, cream_3, 40° | sky_5 | cgrey_4, 1.2 | wgrey_4, 1.0 | 0.6, 0.4 |
| Evening | 2.2, fire_2, low (10°) from the left | fire_3 | blue_2, 0.9 | fire_3, 0.55 | 1.3, 1.1 |
| Night | off | sky_1, dim | blue_1, 1.0 | fire_2, 0.35 | 1.8, 1.4 |

### The lights themselves

- **Lights/Sun** is a directional light with shadows. The setup sets its
  direction, colour and brightness; its shadow settings are on the node.
- **Lights/Bounce** is a soft light without shadows behind and above the desk.
  Move it to change where the fill comes from; the setup sets its colour and
  brightness.
- **The hearth's Fire** and **each candle's Flame** (on the hearth and candle
  props) flicker, driven by noise. Each has its own seed, so no two pulse in
  step. Their settings:

  | Setting | What it does |
  | --- | --- |
  | Kind | candle or hearth: which of the setup's multipliers applies. |
  | Colour, hot colour | The light's colour when it burns low, and when it flares. |
  | Energy | Its brightness before the time of day scales it. |
  | Light range | How far it reaches, in metres. |
  | Flicker | How much the brightness wanders, as a share of it. |
  | Speed | How fast it wanders. |
  | Noise seed | 0 takes a seed from the node's place in the scene, so copies differ. Set one to fix it. |
  | Shadows | Whether the light casts shadows (the hearth's does; candles' do not, to keep it cheap). |
  | Flame size, flames, flame spread | The flame shapes: one teardrop for a candle, several in a row for the hearth. |

- **Each window's Daylight** holds the sky in its panes, its fill light, its
  sunlight shaft and its dust motes. Its settings are the glazed opening's
  size, how far the fill reaches, and how many motes drift in it.

## Staging marks

The staging marks are `Marker3D` nodes under **Marks**, each a place where
someone can be. A mark's position is the floor under the person: their feet,
or the middle of the seat for someone sitting. Each has:

| Field | Values |
| --- | --- |
| id | Its own name, for example `table1_far_2` or `counter_queue_1`. |
| pose | stand, sit, lean |
| facing | front (toward the desk), front_right, right, back_right, back (toward the back wall), back_left, left, front_left. Left and right are the picture's. |
| use | seat, wall, queue, talk, wait, door, board, hallway |
| group | Which marks belong together: a table's seats share one (`table1`), as do the counter's places (`counter`). |
| layer | The band of a 2D picture someone there is drawn in, back to front: back (along the back wall), behind_table, before_table, floor, counter (hidden below the waist). |

There are 40: six seats at each of the four tables, wall spots along the
left, back and right walls (one by the hearth), the talk spot at the counter,
four queue places running back from it toward the door, two places to wait,
the door, the board and the hallway (off to the left by the counter, as in
the 2D hall). Every one is in the picture.

Turning a mark in the editor sets its facing to the nearest of the eight, and
setting facing turns it. Marks snap to 5 cm while moved. The root's **Show
marks** hides their discs, arrows and ids; the desk camera never sees them.

To add one, duplicate a mark (Ctrl+D), then give it a new id.

### Stand-ins

The six figures under **StandIns** (capsule and sphere, 1.7 m tall, in
palette colours, two eyes for their facing) are only there to judge scale and
how people read through the filter: three seated, one queueing, one at the
counter, one at the board. Set a figure's **Mark** to stand it on a mark: it
takes the mark's place, facing and pose. Its cloth and skin ramps and height
are on the node too.

### Exporting the marks

Press **Export marks** on the root (under Editing), or from the command line:

```bash
godot --headless --path . -s res://prototype/hall3d/tools/export_marks.gd
```

Either writes the root's `marks_file`: `res://prototype/hall3d/hall3d_marks.json`
for this hall, `hall3d_guild_hall_marks.json` for the guild hall. The
command line exports both scenes; `--scene=PATH` exports one. The file holds
the camera, and for
each mark its fields, its place in the hall in metres, where its foot point
lands on the 640 by 360 picture (`screen`), where the top of a head would be
(`head`: 1.7 m up standing, 1.3 m sitting), how far it is from the eye,
whether any of a person there would show (`in_picture`), and whether the foot
point itself does (`foot_in_picture`: at the counter the feet are below the
picture's edge). Export again after moving marks or the camera: the test
checks that the file matches the hall.

## The guild hall model

`hall3d_guild_hall.tscn` is a second look test: the same desk camera, filter,
time of day, marks and stand-ins, around the guild hall model in `guild_hall/`
(from `Adventurers_Guild_Hall_Godot4.zip`) in place of the placeholder props.
Open it and run it like `hall3d.tscn`; the keys are the same.

| Morning | Day |
| --- | --- |
| ![Morning](hall3d-shots/guild_hall_morning.png) | ![Day](hall3d-shots/guild_hall_day.png) |
| **Evening** | **Night** |
| ![Evening](hall3d-shots/guild_hall_evening.png) | ![Night](hall3d-shots/guild_hall_night.png) |

### What it takes to show it

The model is a level asset, made to be looked at from outside as a cutaway,
with its own lights. To see it from the clerk's seat:

- **Its colours.** Godot 4.7's glTF import never turns on "vertex colour as
  albedo" for the first material in each file, though it does for the others.
  The first material is usually `Matte`, so most of the hall came in white.
  `guild_hall.gd` turns it on for every surface that has vertex colours, when
  the hall loads, and `Hall3DProp` does the same for models in `models/`.
  That and the paths are the only changes to the asset's own files.
- **Its size.** The asset says one unit is a metre, but its furniture is
  about 1.3 times life size (tables 0.97 m high, the counter 1.3 m, the doors
  2.8 m). It is placed at 0.77, turned half round, with the clerk's chair on
  the origin: the floor is at 0 and the desk camera looks down -Z, out at the
  door, as in the first hall.
- **Every wall up.** The front wall, the right wall, the roof and the trusses
  are switched on; the asset hides them, for its cutaway view.
- **The adapter.** `Room` (`scripts/whole_hall.gd`, `Hall3DWholeHall`) reads
  the model each time it loads and:
  - takes out the window glass (material `Glazed`), so the sky shows
    through, and puts a daylight (sky pane, fill light, sun shaft, dust) at
    each of the nine windows;
  - puts a flickering light at every flame (materials `flame` and `ember`):
    flames close together share one, and the one by the embers is the hearth,
    which casts shadows;
  - switches off the asset's own `LocalLights`;
  - cuts the big pieces (walls, floor, roof, trusses) into 2 m tiles.

The tiles are for the renderer. The Compatibility renderer lights each mesh
with at most eight omni lights and eight spot lights and leaves out the rest
without a warning, so a 12 m wall near sixteen flames would show only some of
them. Cut into tiles, each piece is near few enough lights. With the settings
as they are, no piece takes more than eight of either; the test checks it.

Because the adapter works from the model each time, moving furniture in
`guild_hall/guild_hall.tscn`, or swapping one of its meshes, moves the lights
with it. After moving furniture, export the marks again: the test checks that
every standing mark is clear of the hall's collision boxes.

The adapter's settings, on `Room`:

| Setting | What it does |
| --- | --- |
| `clear_window_glass`, `own_lights`, `window_light`, `flame_light` | Each step above, on or off |
| `candle_energy`, `candle_range` | One candle's light; flames that share a light make it brighter and reach further, by the square root of how many |
| `hearth_energy`, `hearth_range` | The hearth's light |
| `flame_merge` | How close flames are to share a light, in metres |
| `window_fill_range`, `window_fill_angle` | How far and how wide each window's fill light reaches |
| `window_motes` | Dust motes at each window |
| `tile_size` | The tiles' size; 0 leaves the pieces whole |

A longer candle range or a wider window fill can put a piece over eight
lights; the test names the piece.

### The layout

The model's hall is laid out differently from the first hall. From the clerk's
seat:

- the counter runs across the front, with the asset's ledger, inkwell, quill
  and candle on it, close to the eye and so large in the picture;
- the entrance is straight ahead at the far end, with two tables on the right
  and one running into the picture on the left;
- the hearth is on the right wall, out of the picture; the quest board is on
  the wall behind the clerk.

The marks are placed for this layout: the counter, a queue running back from
it (left of the door, so the door shows), two waiting spots, the tables'
seats, the walls, the hearth, the door and the board. Eleven of the 33 are
out of the picture (table 2, just off the right edge, two of table 1's near
seats, a spot on the left wall, the hearth and the board); the marks file
says which (`in_picture`).

### The asset's own notes

From the README that came with it (not copied, with its demo scene, project
file and preview pictures):

- Y is up, the entry faces +Z in the file, the floor surface is at Y 0.16,
  and the floor plan is about 12 by 9.6 m.
- The root of `guild_hall.tscn` has `show_front_wall`, `show_right_wall`,
  `show_roof`, `show_trusses` and `doors_open`, and the methods
  `set_cutaway()` and `set_doors_open()`. Hidden walls keep their collision.
- `NavigationRegion/Architecture` holds the building. The reception,
  furniture, quest board, hearth, storage and decorations are in their own
  nodes, each model with its own pivot and collider: move the parent node to
  move a piece and its collider. Things on a table follow the table, and the
  ledger's things follow the counter.
- `Markers/` holds the asset's own approach points (the entry, customer and
  clerk, the board, the hearth, the tables). The look test uses its own marks.
- The collision boxes are on physics layer 1. Navigation is set up but not
  baked: select `NavigationRegion` and bake it in the editor.

## The test

`tests/test_hall3d_prototype.gd` runs headless with the rest of the suite. It
loads the hall and checks that:

- the groups are there, and every prop shows a model or a placeholder;
- every prop scene builds its placeholder at its real size, on its origin;
- a `.glb` dropped into the models folder replaces the placeholder, fitted to
  size (it writes small test models to its own folder, not to `models/`);
- every mark has every field filled in with an allowed value, and a unique id;
- the stand-ins stand on their marks;
- palette v2 has its 161 colours, the outline colour is #17141f, and none is
  pure black or white;
- the picture is 640 by 360 scaled by 3 with nearest filtering, and the filter
  settings reach the filter;
- each time of day sets the light (no sun and dark windows at night);
- every flame has its own seed;
- `hall3d_marks.json` matches the hall, and every mark is in the picture.

`tests/test_hall3d_guild_hall.gd` does the same for the guild hall, and
checks that:

- every wall and the roof are up and the asset's own lights are off;
- all 47 meshes load, and every vertex-coloured surface shows its colours;
- the hall is at real size (the floor at 0, tables 0.75 m, the counter 1 m);
- the desk camera sits over the clerk's chair at seated eye height, with the
  counter in front and the door in the picture;
- each of the nine windows has a daylight and no glass is drawn in them;
- every flame has a light at it with its own seed, and one hearth casts
  shadows;
- each time of day sets the windows, the sun and the flames;
- no piece of the hall, nor any stand-in, is reached by more than eight omni
  or eight spot lights, by day and at night;
- a long triangle is cut at the tile borders without losing any of it;
- every mark is filled in, and every standing mark is clear of the furniture;
- `hall3d_guild_hall_marks.json` matches the hall, and the counter, the queue
  and the door are in the picture.

Run them on their own with:

```bash
godot --headless -s tools/run_tests.gd --path . -- --file=test_hall3d_prototype.gd,test_hall3d_guild_hall.gd
```

## What was guessed

- **The staging marks' values.** The brief names six fields from the staging
  requirements (MRK-1) and the facings rule (MRK-6), but that document is not
  in the repository (`docs/design/` has only the regional map's MRK-1 to 9).
  The fields are the brief's; the values each allows (the eight facings, the
  uses and layers above) are this prototype's own.
- **The layout.** `docs/design/layout-requirements.md` describes the 2D hall
  as flat layers, not a 3D scene (VIS-2), so this look test takes its layout
  from that document's description and the 2D hall in `ui/hall_scene.gd`: the
  partition and quest board close on the left, the tables across the floor,
  the door at the back right, the hallway off to the left. The sizes and
  places are guesses at a believable hall.
- **"The back wall about a third of the way down."** Read as the back wall's
  middle sitting a third of the way down the picture, which puts the eye line
  40% down (lens shift 0.2). Set the lens shift to 0.33 to put the eye line
  itself a third of the way down instead.
- **The light setups' numbers**, tuned by eye on the renders in the pull
  request.
- **The guild hall's scale**, 0.77, from its furniture: tables to 0.75 m, the
  counter to 1 m, the doors to 2.2 m.
- **The guild hall's camera**: 1.32 m over the clerk's chair, 5 cm forward,
  field of view 48, lens shift (0.25, 0.22), chosen to show the door and the
  tables on both sides. The ledger and candle are the asset's own and
  sit just in front of the eye; move them in `guild_hall/guild_hall.tscn`, or
  raise the camera, to give the room more of the picture.
- **What counts as a window**: glass at least 0.4 m wide and tall and under
  0.15 m thick. Other glass (bottles, lanterns) stays.
