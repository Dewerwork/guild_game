extends RefCounted
## The tags' marks (quest slip brief QS2; QD-6): a small picture for each of
## the eight tags, 9 by 9 art pixels, printed beside a line on the slip and
## shown in the gauge's window for it. Painted in code from the grids below,
## in any ink, the same every time; shown at Pixel.SCALE. A sword, a fir
## tree, a speech bubble, a four-pointed star, a skull, a paw, a padlock and
## a bird in flight. A tag with no grid (one added to the data later) paints
## an empty ring, so nothing breaks; tests/test_tag_marks.gd fails until it
## has one.

const Pixel := preload("res://ui/art/pixel.gd")

## A mark's side, in art pixels.
const SIZE := 9
## Each tag's mark, top row first: "#" painted, "." clear.
const GRIDS := {
	"heavy_combat": [".......##", "......###", ".....###.", "#...###..", "##.###...", ".####....", "..##.....", ".#.##....", "#...#...."],
	"wilderness": ["....#....", "...###...", "..#####..", "...###...", "..#####..", ".#######.", "#########", "....#....", "...###..."],
	"negotiation": [".#######.", "#########", "##.#.#.##", "#########", ".#######.", "..##.....", "..#......", ".........", "........."],
	"arcane": ["....#....", "....#....", "...###...", "..#####..", "#########", "..#####..", "...###...", "....#....", "....#...."],
	"undead": ["..#####..", ".#######.", "#########", "#..#.#..#", "#..#.#..#", "####.####", ".#######.", "..#.#.#..", "..#####.."],
	"beasts": ["..##.##..", "..##.##..", "##.....##", "##.###.##", "..#####..", ".#######.", ".#######.", "..##.##..", "........."],
	"traps": ["..#####..", ".##...##.", ".#.....#.", ".#.....#.", "#########", "###...###", "####.####", "####.####", "#########"],
	"flying": ["..#......", "..##.....", "...##....", "...###.##", "#########", ".#######.", "...###...", "..#......", "........."],
}
## What a tag with no grid paints: a ring.
const NO_MARK := ["..#####..", ".#.....#.", "#.......#", "#.......#", "#.......#", "#.......#", "#.......#", ".#.....#.", "..#####.."]

static var _cache: Dictionary = {}


## True when the tag has a mark of its own.
static func has_mark(tag_id: String) -> bool:
	return GRIDS.has(tag_id)


## The tag's mark at art size, in `ink`, on clear.
static func image(tag_id: String, ink: Color) -> Image:
	var out := Pixel.blank(SIZE, SIZE)
	paint(out, tag_id, 0, 0, ink)
	return out


## Paints the tag's mark into `image` with its top left corner at (x, y).
static func paint(image: Image, tag_id: String, x: int, y: int, ink: Color) -> void:
	var rows: Array = GRIDS.get(tag_id, NO_MARK)
	for j: int in range(rows.size()):
		var row := str(rows[j])
		for i: int in range(row.length()):
			if row[i] == "#":
				Pixel.px(image, x + i, y + j, ink)


## The tag's mark in `ink`, at Pixel.SCALE (27 by 27 screen pixels).
static func mark(tag_id: String, ink: Color) -> Texture2D:
	var key := "%s:%s" % [tag_id, ink.to_html()]
	if not _cache.has(key):
		_cache[key] = Pixel.texture(Pixel.scaled(image(tag_id, ink)))
	return _cache[key]


## The mark as a picture to lay beside a line, with the tag's name for its
## hover.
static func picture(tag_id: String, ink: Color, label: String) -> TextureRect:
	var shown := TextureRect.new()
	shown.name = "Mark"
	shown.texture = mark(tag_id, ink)
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown.custom_minimum_size = Vector2(SIZE, SIZE) * Pixel.SCALE
	shown.stretch_mode = TextureRect.STRETCH_KEEP
	shown.tooltip_text = label
	shown.mouse_filter = Control.MOUSE_FILTER_PASS
	return shown
