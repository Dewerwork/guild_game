extends RefCounted
## The one place the picture's size is known (UXD-8). The game is laid out on
## a stage of 1920 by 1080, every art pixel 3 screen pixels wide. A window of
## another shape shows more of the scene, never bars: the stage keeps its
## bottom edge and its middle, so a 16:10 window shows 120 more pixels of
## wall above it, and a wider one more to either side. Backdrops are painted
## that much bigger than the stage; everything placed on them stays where it
## is, in the stage's own coordinates.

const BASE := Vector2(1920, 1080)
## Screen pixels per art pixel (Pixel.SCALE).
const S := 3
## The art grid of the stage, and how many more rows a backdrop paints above
## it for a taller window: enough for 16:10.
const GRID := Vector2i(640, 360)
const EXTRA_ROWS := 40
const EXTRA_TOP := EXTRA_ROWS * S


## The size the viewport shows, never less than the stage.
static func shown_size(viewport: Viewport) -> Vector2:
	var size := viewport.get_visible_rect().size if viewport != null else BASE
	return Vector2(maxf(size.x, BASE.x), maxf(size.y, BASE.y))


## What the window shows, in the stage's coordinates: the stage itself at
## 16:9; taller above it on 16:10, wider either side of it on 21:9.
static func visible_rect(viewport: Viewport) -> Rect2:
	return visible_rect_for(shown_size(viewport))


static func visible_rect_for(size: Vector2) -> Rect2:
	var shown := Vector2(maxf(size.x, BASE.x), maxf(size.y, BASE.y))
	return Rect2(Vector2(-floorf((shown.x - BASE.x) / 2.0), -(shown.y - BASE.y)), shown)


static func height(viewport: Viewport) -> float:
	return shown_size(viewport).y


## Where the stage's top left corner goes in a viewport of this size.
static func stage_origin(size: Vector2) -> Vector2:
	return -visible_rect_for(size).position
