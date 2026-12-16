extends RefCounted
## The runes' shapes, in one place for everything that draws a rune (desk
## build brief DS7; enchantments-book-requirements 6): the reading kit's
## glass (ui/kits/reading_kit.gd) and the book of enchantments
## (ui/desk/clerk_book.gd), so the glass and the book draw a rune the same
## way. A shape is strokes across a unit square; draw() lays it in a rect.

## How wide a stroke is, in screen pixels (the art's ×3).
const WIDTH := 3.0
## The seven aspects' runes, in the aspects' order (data/aspects.json): as
## they are stamped down the book of enchantments' spine.
const ASPECTS: Array[String] = ["fire", "water", "wind", "earth", "mind", "body", "soul"]

## The rough shapes the glass draws an unread rune with, by the view's
## "shape": strokes across a unit square, the same whatever the rune is.
const ROUGH := [
	[[Vector2(0.3, 0.15), Vector2(0.7, 0.85)], [Vector2(0.75, 0.2), Vector2(0.25, 0.6)]],
	[[Vector2(0.5, 0.1), Vector2(0.5, 0.9)], [Vector2(0.2, 0.35), Vector2(0.8, 0.55)]],
	[[Vector2(0.2, 0.8), Vector2(0.5, 0.2), Vector2(0.8, 0.75)]],
	[[Vector2(0.25, 0.2), Vector2(0.75, 0.3), Vector2(0.3, 0.55), Vector2(0.7, 0.85)]],
	[[Vector2(0.35, 0.1), Vector2(0.35, 0.9)], [Vector2(0.65, 0.2), Vector2(0.6, 0.8)]],
	[[Vector2(0.2, 0.5), Vector2(0.8, 0.45)], [Vector2(0.45, 0.15), Vector2(0.55, 0.85)], [Vector2(0.2, 0.85), Vector2(0.4, 0.7)]],
	[[Vector2(0.7, 0.15), Vector2(0.3, 0.5), Vector2(0.7, 0.85)]],
	[[Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.75, 0.75)], [Vector2(0.3, 0.55), Vector2(0.45, 0.85)]],
]
## Each rune's own shape, once it lights (redesign 10's alphabet).
const SHAPES := {
	"fire": [[Vector2(0.2, 0.85), Vector2(0.5, 0.15), Vector2(0.8, 0.85), Vector2(0.2, 0.85)]],
	"water": [[Vector2(0.15, 0.4), Vector2(0.35, 0.25), Vector2(0.65, 0.55), Vector2(0.85, 0.4)],
		[Vector2(0.15, 0.7), Vector2(0.35, 0.55), Vector2(0.65, 0.85), Vector2(0.85, 0.7)]],
	"wind": [[Vector2(0.15, 0.3), Vector2(0.85, 0.3)], [Vector2(0.25, 0.5), Vector2(0.75, 0.5)], [Vector2(0.15, 0.7), Vector2(0.85, 0.7)]],
	"earth": [[Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.8, 0.8), Vector2(0.2, 0.8), Vector2(0.2, 0.2)],
		[Vector2(0.2, 0.5), Vector2(0.8, 0.5)]],
	"mind": [[Vector2(0.5, 0.15), Vector2(0.85, 0.5), Vector2(0.5, 0.85), Vector2(0.15, 0.5), Vector2(0.5, 0.15)],
		[Vector2(0.5, 0.42), Vector2(0.5, 0.58)]],
	"body": [[Vector2(0.5, 0.1), Vector2(0.5, 0.9)], [Vector2(0.2, 0.4), Vector2(0.8, 0.4)], [Vector2(0.3, 0.9), Vector2(0.5, 0.7), Vector2(0.7, 0.9)]],
	"soul": [[Vector2(0.5, 0.15), Vector2(0.8, 0.35), Vector2(0.8, 0.65), Vector2(0.5, 0.85), Vector2(0.2, 0.65),
		Vector2(0.2, 0.35), Vector2(0.5, 0.15)], [Vector2(0.5, 0.15), Vector2(0.5, 0.85)]],
	"boost": [[Vector2(0.5, 0.15), Vector2(0.5, 0.85)], [Vector2(0.25, 0.4), Vector2(0.5, 0.15), Vector2(0.75, 0.4)]],
	"grant": [[Vector2(0.2, 0.3), Vector2(0.5, 0.6), Vector2(0.8, 0.3)], [Vector2(0.5, 0.6), Vector2(0.5, 0.9)]],
	"maker": [[Vector2(0.2, 0.8), Vector2(0.2, 0.2), Vector2(0.5, 0.5), Vector2(0.8, 0.2), Vector2(0.8, 0.8)]],
	"tithe": [[Vector2(0.2, 0.2), Vector2(0.8, 0.8)], [Vector2(0.8, 0.2), Vector2(0.2, 0.8)], [Vector2(0.2, 0.5), Vector2(0.8, 0.5)]],
	"unlucky": [[Vector2(0.25, 0.2), Vector2(0.75, 0.8)], [Vector2(0.25, 0.8), Vector2(0.5, 0.5)], [Vector2(0.75, 0.2), Vector2(0.6, 0.35)]],
	"hunger": [[Vector2(0.2, 0.3), Vector2(0.35, 0.7), Vector2(0.5, 0.3), Vector2(0.65, 0.7), Vector2(0.8, 0.3)]],
	"dawdle": [[Vector2(0.2, 0.5), Vector2(0.4, 0.3), Vector2(0.6, 0.7), Vector2(0.8, 0.5)], [Vector2(0.2, 0.8), Vector2(0.8, 0.8)]],
}


## A rune's own shape, by its id (an aspect, "boost", "grant", "maker" or a
## curse); [] for an id with none.
static func shape(rune: String) -> Array:
	return SHAPES.get(rune, [])


## The rough shape an unread rune is drawn with, by the view's "shape".
static func rough(index: int) -> Array:
	return ROUGH[posmod(index, ROUGH.size())]


## Draws strokes across a rect on a canvas item, in ink.
static func draw(canvas: CanvasItem, strokes: Array, inside: Rect2, ink: Color, width: float = WIDTH) -> void:
	for stroke: Variant in strokes:
		var points := PackedVector2Array()
		for point: Variant in stroke:
			points.append(inside.position + (point as Vector2) * inside.size)
		canvas.draw_polyline(points, ink, width)


## A rune's shape as the pixels of a small square, `across` pixels a side,
## for a picture painted at the art's grid: the silver runes on the book of
## enchantments' binding (KitArt, DeskArt).
static func pixels(rune: String, across: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var last := float(across - 1)
	for stroke: Variant in shape(rune):
		var points: Array = stroke
		for i: int in range(points.size() - 1):
			var from := (points[i] as Vector2) * last
			var to := (points[i + 1] as Vector2) * last
			var steps := maxi(1, ceili(from.distance_to(to) * 2.0))
			for step: int in steps + 1:
				var at := Vector2i(from.lerp(to, float(step) / steps).round())
				if not out.has(at):
					out.append(at)
	return out
