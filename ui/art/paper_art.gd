extends RefCounted
## Paper, painted in code (UXD-7): each kind of paper the clerk handles, at
## its own fixed size. A faint grain from a fixed noise, an uneven edge one
## art pixel deep, and a soft shadow below. Slips are rougher, cheaper paper;
## a file's pages lie in a folder with a tab; a book has a cover and a
## stitched spine. What is printed on a paper (its letterhead, its rules) is
## painted too; the words are drawn over it.

const Pixel := preload("res://ui/art/pixel.gd")

## Art pixels round the page for its shadow, and for a folder or a cover.
const MARGIN := 4

const PAGE := Color("efe4c9")
const PAGE_SHADE := Color("e2d5b7")
const SLIP := Color("e6d6ad")
const SLIP_SHADE := Color("d6c394")
const FADED := Color("8a6f4d")
const FOLDER := Color("c9a66b")
const FOLDER_DARK := Color("a8854f")
const COVER := Color("5a2f24")
const COVER_DARK := Color("3d1f18")
const THREAD := Color("d8c9a0")
const CREST_RED := Color("8f2a22")
const CREST_GOLD := Color("c79a3a")

static var _cache: Dictionary = {}


## The sheet for a paper of `kind`, `w` by `h` art pixels a page, `pages`
## across (2 for an open book). The texture is MARGIN wider all round.
static func sheet(kind: String, w: int, h: int, pages: int = 1, letterhead: bool = false) -> Texture2D:
	var key := "%s:%d:%d:%d:%s" % [kind, w, h, pages, letterhead]
	if not _cache.has(key):
		var full := w * pages
		var img := Pixel.blank(full + 2 * MARGIN, h + 2 * MARGIN)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		if kind == "file":
			_folder(img, full, h)
		elif kind == "ledger":
			Pixel.blend_rect(img, 2, 3, full + 5, h + 5, Color(0, 0, 0, 0.3))
			Pixel.rect(img, 1, 1, full + 6, h + 6, COVER)
			Pixel.frame(img, 1, 1, full + 6, h + 6, COVER_DARK)
		else:
			Pixel.blend_rect(img, MARGIN + 1, MARGIN + 2, full, h, Color(0, 0, 0, 0.26))
		var rough := kind in ["slip", "job"]
		for page: int in range(pages):
			_page(img, MARGIN + page * w, MARGIN, w, h, rough, rng)
		if kind == "ledger":
			# The stitched spine.
			var x := MARGIN + w
			Pixel.vline(img, x - 1, MARGIN, h, PAGE_SHADE.darkened(0.12))
			Pixel.vline(img, x, MARGIN, h, PAGE_SHADE.darkened(0.2))
			for y: int in range(MARGIN + 4, MARGIN + h - 4, 7):
				Pixel.rect(img, x - 1, y, 2, 3, THREAD)
		if letterhead:
			_crest(img, MARGIN + w / 2 - 4, MARGIN + 5)
			Pixel.hline(img, MARGIN + 10, MARGIN + 27, w - 20, Color(FADED, 0.6))
		if kind == "order":
			# A half sheet, torn from a pad along the top.
			for x: int in range(MARGIN, MARGIN + w, 3):
				Pixel.px(img, x, MARGIN, Color(0, 0, 0, 0))
		_cache[key] = Pixel.texture(Pixel.scaled(img))
	return _cache[key]


static func _page(img: Image, x: int, y: int, w: int, h: int, rough: bool, rng: RandomNumberGenerator) -> void:
	var paper := SLIP if rough else PAGE
	var shade := SLIP_SHADE if rough else PAGE_SHADE
	Pixel.rect(img, x, y, w, h, paper)
	# The grain: faint flecks, from a fixed noise.
	for i: int in range(w * h / (10 if rough else 28)):
		var fleck := shade if rng.randf() < 0.75 else paper.lightened(0.25)
		Pixel.blend_px(img, x + rng.randi_range(0, w - 1), y + rng.randi_range(0, h - 1), Color(fleck, 0.5 if rough else 0.32))
	Pixel.hline(img, x, y + h - 1, w, shade)
	Pixel.vline(img, x + w - 1, y, h, shade)
	# The uneven edge: a pixel nibbled here and there, along the top and the
	# left. Not along the bottom or the right: the sheet's shadow lies under
	# those edges, and showed through each nibble as a dark speck, which read
	# as the tops of a line of print cut off at the foot of the page.
	var clear := Color(0, 0, 0, 0)
	for i: int in range((w + h) / (3 if rough else 7)):
		match rng.randi_range(0, 3):
			0, 1: Pixel.px(img, x + rng.randi_range(1, w - 2), y, clear)
			_: Pixel.px(img, x, y + rng.randi_range(1, h - 2), clear)


## A folder under a file's pages, with a tab at the top.
static func _folder(img: Image, w: int, h: int) -> void:
	Pixel.blend_rect(img, 2, 4, w + 6, h + 4, Color(0, 0, 0, 0.28))
	Pixel.rect(img, 1, 2, w + 6, h + 5, FOLDER)
	Pixel.frame(img, 1, 2, w + 6, h + 5, FOLDER_DARK)
	Pixel.rect(img, w - 40, 0, 36, 4, FOLDER)
	Pixel.frame(img, w - 40, 0, 36, 5, FOLDER_DARK)
	Pixel.hline(img, w - 39, 4, 34, FOLDER)


## The guild's crest, small: a red shield with a gold chevron.
static func _crest(img: Image, x: int, y: int) -> void:
	Pixel.rect(img, x, y, 9, 7, CREST_RED)
	Pixel.rect(img, x + 1, y + 7, 7, 2, CREST_RED)
	Pixel.rect(img, x + 3, y + 9, 3, 1, CREST_RED)
	for i: int in range(4):
		Pixel.px(img, x + 1 + i, y + 5 - i, CREST_GOLD)
		Pixel.px(img, x + 7 - i, y + 5 - i, CREST_GOLD)


## The folded corner that says another page follows (or came before).
static func corner(forward: bool) -> Texture2D:
	var key := "corner:%s" % forward
	if not _cache.has(key):
		var img := Pixel.blank(12, 12)
		for y: int in range(12):
			for x: int in range(12):
				var in_fold := x + y >= 11 if forward else (11 - x) + y >= 11
				if in_fold:
					Pixel.px(img, x, y, PAGE_SHADE.darkened(0.08))
		for i: int in range(12):
			Pixel.px(img, 11 - i if forward else i, i, FADED)
		_cache[key] = Pixel.texture(Pixel.scaled(img))
	return _cache[key]


## An ink ring, drawn by hand round a choice: `w` by `h` screen pixels.
static func ring(w: int, h: int, ink: Color) -> Texture2D:
	var key := "ring:%d:%d:%s" % [w, h, ink.to_html()]
	if not _cache.has(key):
		var img := Pixel.blank(w, h)
		var rx := w / 2.0 - 2.0
		var ry := h / 2.0 - 2.0
		var steps := int((w + h) * 2.5)
		for i: int in range(steps + 12):
			var t := TAU * i / steps
			# The pen wanders a little, and overshoots where it began.
			var wobble := 1.0 + 0.035 * sin(t * 3.0 + 1.0) - 0.02 * float(i) / steps
			var at := Vector2(w / 2.0 + cos(t - 2.2) * rx * wobble, h / 2.0 + sin(t - 2.2) * ry * wobble)
			Pixel.rect(img, int(at.x) - 1, int(at.y) - 1, 2, 2, ink)
		_cache[key] = Pixel.texture(img)
	return _cache[key]


## A tick in ink, or a tick crossed out.
static func tick(crossed: bool, ink: Color) -> Texture2D:
	var key := "tick:%s:%s" % [crossed, ink.to_html()]
	if not _cache.has(key):
		var img := Pixel.blank(9, 9)
		for i: int in range(3):
			Pixel.px(img, 1 + i, 4 + i, ink)
			Pixel.px(img, 1 + i, 5 + i, ink)
		for i: int in range(6):
			Pixel.px(img, 3 + i, 6 - i, ink)
			Pixel.px(img, 3 + i, 7 - i, ink)
		if crossed:
			for i: int in range(9):
				Pixel.px(img, i, 4 + (1 if i % 3 == 0 else 0), ink)
		_cache[key] = Pixel.texture(Pixel.scaled(img))
	return _cache[key]
