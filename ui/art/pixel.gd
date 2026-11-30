extends RefCounted
## Helpers for painting pixel art into an Image in code. All the game's art is
## painted at start-up from these, at a small size, and shown scaled up with
## nearest-neighbour filtering so every pixel stays crisp.
##
## Art uses its own random number generators, never the simulation's, so
## painting never changes how a seeded month plays out.

## How many screen pixels one art pixel covers.
const SCALE := 3


static func blank(width: int, height: int) -> Image:
	return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)


static func texture(image: Image) -> ImageTexture:
	return ImageTexture.create_from_image(image)


## The image made SCALE times (or `factor` times) bigger, pixel for pixel.
static func scaled(image: Image, factor: int = SCALE) -> Image:
	var out := image.duplicate() as Image
	out.resize(image.get_width() * factor, image.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return out


static func px(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)


## Paints `color` over a pixel, letting what is underneath show through its alpha.
static func blend_px(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, image.get_pixel(x, y).blend(color))


static func rect(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	var area := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if area.has_area():
		image.fill_rect(area, color)


static func blend_rect(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			blend_px(image, xx, yy, color)


static func hline(image: Image, x: int, y: int, w: int, color: Color) -> void:
	rect(image, x, y, w, 1, color)


static func vline(image: Image, x: int, y: int, h: int, color: Color) -> void:
	rect(image, x, y, 1, h, color)


## A one-pixel frame around the rectangle's edge.
static func frame(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	hline(image, x, y, w, color)
	hline(image, x, y + h - 1, w, color)
	vline(image, x, y, h, color)
	vline(image, x + w - 1, y, h, color)


## Fills the rectangle with a random pick of `colors` per pixel. Earlier colours
## in the list are picked more often when `weights` is given.
static func speckle(image: Image, x: int, y: int, w: int, h: int, colors: Array, rng: RandomNumberGenerator,
		weights: Array = []) -> void:
	var total := 0.0
	for weight: float in weights:
		total += weight
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			var pick := rng.randi_range(0, colors.size() - 1)
			if total > 0.0:
				var roll := rng.randf() * total
				pick = 0
				while pick < weights.size() - 1 and roll > float(weights[pick]):
					roll -= float(weights[pick])
					pick += 1
			px(image, xx, yy, colors[pick])


## A checkerboard of two colours, the classic pixel-art blend.
static func dither(image: Image, x: int, y: int, w: int, h: int, a: Color, b: Color) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			px(image, xx, yy, a if (xx + yy) % 2 == 0 else b)


## A filled circle (or ellipse when rx and ry differ).
static func ellipse(image: Image, cx: float, cy: float, rx: float, ry: float, color: Color) -> void:
	for yy: int in range(floori(cy - ry), ceili(cy + ry) + 1):
		for xx: int in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx := (xx + 0.5 - cx) / rx
			var dy := (yy + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(image, xx, yy, color)


## Draws rows of characters, one pixel per character, looked up in `palette`.
## "." and any character missing from the palette are left untouched.
static func grid(image: Image, rows: Array, palette: Dictionary, x: int = 0, y: int = 0) -> void:
	for row_index: int in range(rows.size()):
		var row: String = rows[row_index]
		for col: int in range(row.length()):
			var key := row[col]
			if key != "." and palette.has(key):
				px(image, x + col, y + row_index, palette[key])


## Adds a one-pixel outline in `color` around every opaque pixel.
static func outline(image: Image, color: Color) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var source := image.duplicate() as Image
	for y: int in range(height):
		for x: int in range(width):
			if source.get_pixel(x, y).a > 0.0:
				continue
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + offset.x
				var ny := y + offset.y
				if nx >= 0 and ny >= 0 and nx < width and ny < height and source.get_pixel(nx, ny).a > 0.5:
					image.set_pixel(x, y, color)
					break


## Copies the opaque pixels of `source` onto `image` at (x, y).
static func stamp(image: Image, source: Image, x: int, y: int) -> void:
	image.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i(x, y))
