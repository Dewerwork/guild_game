extends RefCounted
## The things on the desk top, painted in code in the hall's palette (DSK-2):
## the calendar, the candles and their snuffer, the tally slate, the cash box,
## the coin pouch, the morning tray, the Infirmary's bed board, an exam slip,
## the tracking book, the day book, the stock ledger and the message slip.
## Each is painted at art size and shown at Pixel.SCALE, so it reads clearly
## at three screen pixels to the art pixel. The same inputs always paint the
## same picture.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")
const Runes := preload("res://ui/art/runes.gd")

const PAPER := Color("efe4c9")
const PAPER_SHADE := Color("d8c9a6")
const PAPER_EDGE := Color("b9a67f")
const SLATE := Color("2f3236")
const SLATE_EDGE := Color("1c1e21")
const CHALK := Color("e9e6dc")

static var _cache: Dictionary = {}


static func _kept(key: String, painter: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = Pixel.texture(Pixel.scaled(painter.call()))
	return _cache[key]


## A soft shadow under something lying on the desk.
static func _shadow(img: Image, x: int, y: int, w: int, h: int) -> void:
	Pixel.blend_rect(img, x + 1, y + 1, w, h, Color(0, 0, 0, 0.28))


## A sheet of paper with a darker edge, for the calendar's page and slips.
static func _sheet(img: Image, x: int, y: int, w: int, h: int) -> void:
	Pixel.rect(img, x, y, w, h, PAPER)
	Pixel.hline(img, x, y + h - 1, w, PAPER_SHADE)
	Pixel.vline(img, x + w - 1, y, h, PAPER_SHADE)
	Pixel.frame(img, x, y, w, h, PAPER_EDGE)


## The calendar standing on the desk: a red header bound with brass rings and
## a page for the month below. Its words and day grid are drawn over it.
static func calendar(w: int, h: int) -> Texture2D:
	return _kept("calendar_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 2, w - 1, h - 2)
		_sheet(img, 0, 2, w - 1, h - 3)
		Pixel.rect(img, 0, 2, w - 1, 6, P.RED_1)
		Pixel.hline(img, 0, 2, w - 1, P.RED_2)
		Pixel.hline(img, 0, 7, w - 1, P.RED_0)
		for x: int in [6, w - 9]:
			Pixel.rect(img, x, 0, 2, 4, P.BRASS_1)
			Pixel.px(img, x, 0, P.BRASS_2)
		return img)


## One candle for a time slot: tall while it is left to burn, a stub once used.
static func candle(lit: bool) -> Texture2D:
	return _kept("candle_%s" % lit, func() -> Image:
		var img := Pixel.blank(7, 22)
		Pixel.ellipse(img, 3.0, 20.5, 3.5, 1.5, P.BRASS_0)
		Pixel.hline(img, 0, 20, 7, P.BRASS_1)
		if lit:
			Pixel.rect(img, 2, 6, 3, 14, P.CREAM_2)
			Pixel.vline(img, 4, 6, 14, P.CREAM_1)
			Pixel.px(img, 3, 5, P.WOOD_0)
			Pixel.px(img, 3, 4, P.FIRE_3)
			Pixel.px(img, 3, 3, P.FIRE_4)
			Pixel.px(img, 2, 4, P.FIRE_2)
			Pixel.px(img, 3, 2, P.FIRE_3)
		else:
			Pixel.rect(img, 2, 16, 3, 4, P.CREAM_0)
			Pixel.px(img, 3, 15, P.WOOD_0)
		return img)


## The snuffer: a little brass cone on a handle, for ending the day.
static func snuffer() -> Texture2D:
	return _kept("snuffer", func() -> Image:
		var img := Pixel.blank(14, 22)
		Pixel.ellipse(img, 7.0, 20.5, 5.5, 1.5, Color(0, 0, 0, 0.25))
		for i: int in range(5):
			Pixel.hline(img, 2 + i, 4 + i, 6 - i * 2 + 4, P.BRASS_1)
		Pixel.hline(img, 2, 4, 10, P.BRASS_2)
		Pixel.vline(img, 7, 9, 10, P.WOOD_3)
		Pixel.vline(img, 8, 9, 10, P.WOOD_2)
		Pixel.rect(img, 5, 18, 6, 2, P.WOOD_4)
		Pixel.hline(img, 5, 19, 6, P.WOOD_2)
		return img)


## A puff of smoke over a candle just snuffed by a stamp.
static func smoke() -> Texture2D:
	return _kept("smoke", func() -> Image:
		var img := Pixel.blank(9, 9)
		Pixel.ellipse(img, 4.0, 6.0, 3.0, 2.0, Color(0.85, 0.85, 0.85, 0.7))
		Pixel.ellipse(img, 5.0, 3.0, 2.5, 2.0, Color(0.9, 0.9, 0.9, 0.55))
		Pixel.ellipse(img, 3.5, 1.5, 1.5, 1.2, Color(0.95, 0.95, 0.95, 0.4))
		return img)


## The tally slate in its wooden frame. The tally marks are chalked over it.
static func slate(w: int, h: int) -> Texture2D:
	return _kept("slate_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		Pixel.rect(img, 0, 0, w - 1, h - 1, P.WOOD_3)
		Pixel.frame(img, 0, 0, w - 1, h - 1, P.WOOD_1)
		Pixel.rect(img, 2, 2, w - 5, h - 5, SLATE)
		Pixel.frame(img, 2, 2, w - 5, h - 5, SLATE_EDGE)
		Pixel.blend_rect(img, 4, 4, 6, 2, Color(1, 1, 1, 0.08))
		return img)


## One chalk tally mark: a stroke, or the stroke across four.
static func tally(count: int) -> Texture2D:
	return _kept("tally_%d" % count, func() -> Image:
		var img := Pixel.blank(11, 10)
		for i: int in range(mini(count, 4)):
			Pixel.vline(img, 1 + i * 2, 1, 8, CHALK)
		if count >= 5:
			for i: int in range(10):
				Pixel.px(img, i, 8 - floori(i * 0.7), CHALK)
		return img)


## The cash box: an iron-banded wooden box with a brass plate on its front.
static func cash_box(w: int, h: int) -> Texture2D:
	return _kept("cash_box_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 2, w - 1, h - 3)
		Pixel.rect(img, 0, 6, w - 1, h - 7, P.WOOD_4)
		Pixel.rect(img, 0, 2, w - 1, 5, P.WOOD_5)
		Pixel.frame(img, 0, 2, w - 1, h - 3, P.WOOD_0)
		Pixel.hline(img, 0, 6, w - 1, P.IRON_1)
		for x: int in [4, w - 6]:
			Pixel.vline(img, x, 2, h - 3, P.IRON_1)
		Pixel.rect(img, floori(w / 2.0) - 2, 4, 3, 4, P.BRASS_1)
		Pixel.rect(img, 6, h - 9, w - 13, 6, P.BRASS_1)
		Pixel.frame(img, 6, h - 9, w - 13, 6, P.BRASS_0)
		Pixel.hline(img, 7, h - 8, w - 15, P.BRASS_2)
		return img)


## The coin pouch, tied at the neck, with a paper tag hanging from the string.
static func pouch(w: int, h: int) -> Texture2D:
	return _kept("pouch_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		Pixel.ellipse(img, 9.0, h - 3.0, 8.0, 2.0, Color(0, 0, 0, 0.25))
		Pixel.ellipse(img, 9.0, h - 9.0, 8.0, 7.0, P.LEATHER_2)
		Pixel.ellipse(img, 7.0, h - 11.0, 3.0, 2.5, Color("9a6a40"))
		Pixel.rect(img, 6, 3, 6, 4, P.LEATHER_2)
		Pixel.hline(img, 5, 7, 8, P.BRASS_1)
		Pixel.px(img, 12, 7, P.CREAM_1)
		Pixel.hline(img, 13, 8, 4, P.CREAM_1)
		_sheet(img, 17, 5, w - 18, h - 10)
		return img)


## The clerk's map lying flat on the desk top (regional map M4): a sheet
## with a shadow. The map itself is drawn over it, live, by the desk top.
static func desk_map(w: int, h: int) -> Texture2D:
	return _kept("desk_map_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		_sheet(img, 0, 0, w - 1, h - 1)
		return img)


## The morning tray: a wooden tray with a stack of papers in it.
static func tray(w: int, h: int, papers: int) -> Texture2D:
	return _kept("tray_%d_%d_%d" % [w, h, mini(papers, 5)], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		Pixel.rect(img, 0, 0, w - 1, h - 1, P.WOOD_4)
		Pixel.frame(img, 0, 0, w - 1, h - 1, P.WOOD_0)
		Pixel.rect(img, 3, 3, w - 7, h - 7, P.WOOD_1)
		Pixel.frame(img, 3, 3, w - 7, h - 7, P.WOOD_0)
		for i: int in range(mini(papers, 5)):
			var y := h - 10 - i * 2
			_sheet(img, 6 + (i % 2), y - 8, w - 14, 9)
		return img)


## The Infirmary's bed board: a slate with a peg hole for each bed.
static func bed_board(w: int, h: int) -> Texture2D:
	return _kept("bed_board_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		Pixel.rect(img, 0, 0, w - 1, h - 1, P.WOOD_3)
		Pixel.frame(img, 0, 0, w - 1, h - 1, P.WOOD_1)
		Pixel.rect(img, 2, 2, w - 5, h - 5, SLATE)
		Pixel.frame(img, 2, 2, w - 5, h - 5, SLATE_EDGE)
		# A red cross painted in the corner, for the Infirmary.
		Pixel.rect(img, 5, 4, 1, 5, P.RED_2)
		Pixel.rect(img, 3, 6, 5, 1, P.RED_2)
		return img)


## A peg in the bed board: pushed in for a bed taken, an empty hole for one free.
static func peg(taken: bool) -> Texture2D:
	return _kept("peg_%s" % taken, func() -> Image:
		var img := Pixel.blank(5, 5)
		if taken:
			Pixel.ellipse(img, 2.0, 2.0, 2.0, 2.0, P.RED_1)
			Pixel.px(img, 1, 1, P.RED_2)
		else:
			Pixel.ellipse(img, 2.0, 2.0, 1.5, 1.5, SLATE_EDGE)
			Pixel.px(img, 2, 2, Color("101113"))
		return img)


## A slip propped up for an exam open today.
static func exam_slip(w: int, h: int) -> Texture2D:
	return _kept("exam_slip_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		_sheet(img, 0, 0, w - 1, h - 1)
		Pixel.rect(img, 0, 0, w - 1, 3, P.RED_1)
		Pixel.px(img, w - 5, 1, P.BRASS_2)
		return img)


## A bound book lying closed: the tracking book (red), the day book (blue)
## or the stock ledger (green), with a ribbon marking its place. The clerk's
## two books (K5b) are the same size in other bindings: the Bestiary in
## tanned hide with raised bands, the Book of Perils in black with brass
## corners.
static func book(w: int, h: int, cover: String, ribbon_red: bool) -> Texture2D:
	return _kept("book_%d_%d_%s_%s" % [w, h, cover, ribbon_red], func() -> Image:
		var colours := {"red": [P.RED_0, P.RED_1, P.RED_2], "blue": [P.BLUE_0, P.BLUE_1, P.BLUE_2],
			"green": [P.GREEN_0, P.GREEN_1, P.GREEN_2],
			"worn": [Color("5d3f28"), Color("7d5a3a"), Color("9c7650")],
			"hide": [Color("6b4a2a"), Color("9a6d3f"), Color("c09060")],
			"black": [Color("15120f"), Color("2b2622"), Color("4a423b")]}
		var shades: Array = colours.get(cover, colours["red"])
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		# The pages, seen at the edge, then the cover.
		Pixel.rect(img, 2, 2, w - 3, h - 3, PAPER_SHADE)
		Pixel.rect(img, 0, 0, w - 3, h - 3, shades[1])
		Pixel.frame(img, 0, 0, w - 3, h - 3, P.OUTLINE)
		Pixel.vline(img, 3, 1, h - 5, shades[0])
		Pixel.hline(img, 1, 1, w - 5, shades[2])
		if cover == "hide":
			for band: int in [h / 4, h / 2, 3 * h / 4]:
				Pixel.hline(img, 0, band, 6, shades[0])
		elif cover == "black":
			for corner: Vector2i in [Vector2i(1, 1), Vector2i(w - 6, 1), Vector2i(1, h - 6), Vector2i(w - 6, h - 6)]:
				Pixel.rect(img, corner.x, corner.y, 3, 3, P.BRASS_1)
		# A paper label on the cover, for the readout to sit on.
		_sheet(img, 7, 5, w - 15, h - 13)
		# The ribbon hanging out of the bottom.
		var ribbon := P.RED_2 if ribbon_red else Color("d8b04a")
		Pixel.vline(img, w - 8, h - 4, 4, ribbon)
		Pixel.vline(img, w - 7, h - 4, 3, ribbon)
		return img)


## The message slip: a strip of paper along the front edge of the desk.
static func message_slip(w: int, h: int) -> Texture2D:
	return _kept("message_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 0, w - 1, h - 1)
		_sheet(img, 0, 0, w - 1, h - 1)
		Pixel.vline(img, 2, 1, h - 3, Color(P.RED_1, 0.6))
		return img)


## A red ring drawn round a day on the calendar, for the examiner's visit.
static func ring() -> Texture2D:
	return _kept("ring", func() -> Image:
		var img := Pixel.blank(7, 5)
		for x: int in range(1, 6):
			Pixel.px(img, x, 0, P.RED_2)
			Pixel.px(img, x, 4, P.RED_2)
		for y: int in range(1, 4):
			Pixel.px(img, 0, y, P.RED_2)
			Pixel.px(img, 6, y, P.RED_2)
		return img)


## A rubber stamp standing on the rack: a turned wooden knob on a short neck
## over its rubber block. The seal is larger, with a brass collar. Rank
## stamps are told apart by the letter written over them.
static func stamp(kind: String) -> Texture2D:
	return _kept("stamp_%s" % ("seal" if kind == "seal" else "plain" if kind in ["missing", "deceased"] else "rank"),
		func() -> Image:
			var seal := kind == "seal"
			var w := 16 if seal else 12
			var img := Pixel.blank(w, 18)
			var mid := w / 2
			# The knob.
			Pixel.ellipse(img, mid - 0.5, 3.0, 3.5 if seal else 2.5, 2.6, P.WOOD_5)
			Pixel.px(img, mid - 1, 1, P.WOOD_6)
			# The neck, and the seal's brass collar.
			Pixel.rect(img, mid - 1, 5, 2, 6, P.WOOD_4)
			if seal:
				Pixel.rect(img, mid - 3, 9, 6, 2, P.BRASS_1)
				Pixel.hline(img, mid - 3, 9, 6, P.BRASS_2)
			# The block, with the red rubber under it.
			Pixel.rect(img, 1, 11, w - 2, 4, P.WOOD_3)
			Pixel.hline(img, 1, 11, w - 2, P.WOOD_4)
			Pixel.rect(img, 1, 15, w - 2, 2, P.RED_1)
			Pixel.hline(img, 1, 16, w - 2, P.RED_0)
			Pixel.outline(img, P.OUTLINE)
			return img)


## The stamp as it is held over the paper, tilted a little toward the pad.
static func stamp_held(kind: String) -> Texture2D:
	return stamp(kind)


## The ink pad in its tin: dark and wet while there are slots to spend, dry
## and pale once there are none (STP-8).
static func ink_pad(dry: bool) -> Texture2D:
	return _kept("ink_pad_%s" % dry, func() -> Image:
		var img := Pixel.blank(22, 9)
		_shadow(img, 0, 1, 21, 8)
		Pixel.rect(img, 0, 1, 21, 7, P.IRON_1)
		Pixel.hline(img, 0, 1, 21, P.IRON_2)
		Pixel.rect(img, 2, 2, 17, 4, Color("c9b79a") if dry else Color("3a1110"))
		if not dry:
			Pixel.hline(img, 2, 2, 17, Color("5e1a17"))
		Pixel.frame(img, 0, 1, 21, 7, P.IRON_0)
		return img)


## The wooden rack the stamps stand in, `w` art pixels long.
static func stamp_rack(w: int) -> Texture2D:
	return _kept("stamp_rack_%d" % w, func() -> Image:
		var img := Pixel.blank(w, 6)
		_shadow(img, 0, 1, w - 1, 5)
		Pixel.rect(img, 0, 1, w - 1, 4, P.WOOD_3)
		Pixel.hline(img, 0, 1, w - 1, P.WOOD_5)
		Pixel.hline(img, 0, 4, w - 1, P.WOOD_1)
		Pixel.frame(img, 0, 1, w - 1, 4, P.WOOD_0)
		return img)


## The spike filed debriefs' slips go on: a nail in a round wooden foot.
static func spike(slips: int) -> Texture2D:
	return _kept("spike_%d" % mini(slips, 6), func() -> Image:
		var img := Pixel.blank(14, 30)
		_shadow(img, 1, 24, 12, 5)
		Pixel.ellipse(img, 7.0, 26.0, 6.5, 3.0, P.WOOD_4)
		Pixel.hline(img, 2, 25, 10, P.WOOD_5)
		Pixel.vline(img, 7, 2, 23, P.IRON_2)
		Pixel.px(img, 7, 1, P.IRON_1)
		for i: int in range(mini(slips, 6)):
			var y := 21 - i * 3
			Pixel.rect(img, 2 + (i % 2), y, 10, 2, PAPER)
			Pixel.hline(img, 2 + (i % 2), y + 1, 10, PAPER_SHADE)
		return img)



## A tick or a cross written in ink beside a name on the dispatch form (DSP-7):
## a yes, or a no.
static func answer_mark(yes: bool) -> Texture2D:
	return _kept("answer_%s" % yes, func() -> Image:
		var img := Pixel.blank(12, 12)
		var ink := Color("2a2118") if yes else Color("8e2a1c")
		if yes:
			for i: int in range(4):
				Pixel.rect(img, 1 + i, 6 + i, 2, 2, ink)
			for i: int in range(7):
				Pixel.rect(img, 4 + i, 8 - i, 2, 2, ink)
		else:
			for i: int in range(9):
				Pixel.rect(img, 1 + i, 1 + i, 2, 2, ink)
				Pixel.rect(img, 9 - i, 1 + i, 2, 2, ink)
		return img)


## The crate kept under the desk (CAR-8), its edge showing at the front:
## empty, or with things in it.
static func crate(full: bool) -> Texture2D:
	return _kept("crate_%s" % full, func() -> Image:
		var img := Pixel.blank(18, 16)
		_shadow(img, 1, 13, 16, 3)
		Pixel.rect(img, 1, 4, 16, 11, P.WOOD_4)
		Pixel.frame(img, 1, 4, 16, 11, P.WOOD_1)
		Pixel.hline(img, 1, 9, 16, P.WOOD_2)
		for x: int in [5, 12]:
			Pixel.vline(img, x, 4, 11, P.WOOD_2)
		if full:
			Pixel.rect(img, 3, 1, 4, 4, P.STEEL_1)
			Pixel.rect(img, 9, 2, 5, 3, P.RED_2)
			Pixel.rect(img, 7, 0, 2, 5, P.WOOD_5)
		return img)


## A form lying on the desk lip, waiting while people are called over (B8):
## a sheet with a slip clipped to its corner.
static func waiting_form(w: int, h: int) -> Texture2D:
	return _kept("waiting_form_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_sheet(img, 0, 2, w - 2, h - 3)
		for y: int in range(8, h - 4, 4):
			Pixel.hline(img, 4, y, w - 18, PAPER_EDGE)
		_sheet(img, w - 14, 0, 12, 14)
		Pixel.rect(img, w - 10, 0, 4, 2, P.IRON_2)
		return img)


## A quest slip seen small, lying in the slip tray or fanned off the spike:
## cheap paper with a few lines on it.
static func small_slip(w: int, h: int, grey: bool = false) -> Texture2D:
	return _kept("small_slip_%d_%d_%s" % [w, h, grey], func() -> Image:
		var img := Pixel.blank(w, h)
		_sheet(img, 0, 0, w - 1, h - 1)
		if grey:
			Pixel.rect(img, 1, 1, w - 3, h - 3, Color("b8b3a8"))
		Pixel.hline(img, 3, 3, w - 8, P.WOOD_1)
		for y: int in range(7, h - 8, 3):
			Pixel.hline(img, 3, y, w - 9, PAPER_EDGE)
		return img)


## A piece's card (desk build brief DB-12), lifted from the stock ledger to
## lie on a job's slip: a stiff tag with its string hole at the top, the
## piece's picture going under it, and a line for the name.
static func piece_card(w: int, h: int) -> Texture2D:
	return _kept("piece_card_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 2, w - 2, h - 3)
		_sheet(img, 0, 0, w - 2, h - 3)
		Pixel.rect(img, w / 2 - 2, 2, 3, 2, P.OUTLINE)
		Pixel.hline(img, w / 2 - 1, 0, 1, P.WOOD_1)
		Pixel.hline(img, 3, h - 6, w - 8, PAPER_EDGE)
		return img)


## A paper lying in the morning tray to be read: the campaign's summary.
static func summary_paper(w: int, h: int) -> Texture2D:
	return _kept("summary_paper_%d_%d" % [w, h], func() -> Image:
		var img := Pixel.blank(w, h)
		_sheet(img, 0, 0, w - 1, h - 1)
		Pixel.rect(img, 3, 3, w - 8, 2, P.RED_1)
		for y: int in range(8, h - 4, 3):
			Pixel.hline(img, 3, y, w - 8, PAPER_EDGE)
		return img)


## A bookend at the left end of the desk's back band (DR-19a): an iron
## upright on a foot, seen from the front.
static func bookend() -> Texture2D:
	return _kept("bookend", func() -> Image:
		var img := Pixel.blank(8, 28)
		_shadow(img, 0, 24, 7, 3)
		Pixel.rect(img, 1, 0, 4, 26, P.IRON_1)
		Pixel.vline(img, 1, 0, 26, P.IRON_2)
		Pixel.rect(img, 0, 23, 7, 4, P.IRON_1)
		Pixel.hline(img, 0, 23, 7, P.IRON_2)
		Pixel.frame(img, 0, 23, 7, 4, P.IRON_0)
		return img)


## A book standing in the bookends, its spine to the clerk: the cover's
## colour, raised bands and a pale label. The same covers as book().
static func standing_book(w: int, h: int, cover: String) -> Texture2D:
	return _kept("standing_book_%d_%d_%s" % [w, h, cover], func() -> Image:
		var colours := {"hide": [Color("6b4a2a"), Color("9a6d3f"), Color("c09060")],
			"black": [Color("15120f"), Color("2b2622"), Color("4a423b")],
			"worn": [Color("5d3f28"), Color("7d5a3a"), Color("9c7650")],
			"enchantments": [P.BLUE_0, P.BLUE_1, P.BLUE_2]}
		var shades: Array = colours.get(cover, colours["worn"])
		var img := Pixel.blank(w, h)
		_shadow(img, 0, h - 3, w - 1, 3)
		Pixel.rect(img, 0, 0, w - 1, h - 1, shades[1])
		Pixel.frame(img, 0, 0, w - 1, h - 1, P.OUTLINE)
		Pixel.vline(img, 1, 1, h - 3, shades[2])
		Pixel.vline(img, w - 3, 1, h - 3, shades[0])
		for band: int in [3, h - 5]:
			Pixel.hline(img, 1, band, w - 3, shades[0])
			Pixel.hline(img, 1, band + 1, w - 3, shades[2])
		if cover == "enchantments":
			# The book of enchantments (DS7): the seven aspect runes stamped
			# in silver down its spine, between the bands.
			var step := (h - 12) / Runes.ASPECTS.size()
			for i: int in Runes.ASPECTS.size():
				for at: Vector2i in Runes.pixels(Runes.ASPECTS[i], 3):
					Pixel.px(img, (w - 4) / 2 + at.x, 7 + i * step + at.y, P.STEEL_2)
		else:
			_sheet(img, 3, h / 3, w - 7, h / 4)
		if cover == "black":
			Pixel.rect(img, 1, 1, 2, 2, P.BRASS_1)
			Pixel.rect(img, w - 4, h - 4, 2, 2, P.BRASS_1)
		return img)


## A paper resting on the desk as a small picture of its page (DB-4): its
## heading in ink and its lines as strokes, nothing to read. `heading` is
## the heading's colour; `clip` puts a slip clipped to its corner, for a form
## that people were called over for (B8).
static func resting_paper(w: int, h: int, heading: Color, clip: bool = false) -> Texture2D:
	return _kept("resting_paper_%d_%d_%s_%s" % [w, h, heading.to_html(), clip], func() -> Image:
		var img := Pixel.blank(w, h)
		_shadow(img, 0, 2, w - 2, h - 3)
		_sheet(img, 0, 2, w - 2, h - 3)
		Pixel.rect(img, 6, 8, w - 26, 3, heading)
		Pixel.hline(img, 6, 13, (w - 14) / 2, P.INK_PIXEL)
		var y := 19
		var line := 0
		while y < h - 8:
			var long := w - 14 - (6 if line % 3 == 2 else 0) - (14 if line % 5 == 4 else 0)
			Pixel.hline(img, 6, y, long, PAPER_EDGE)
			y += 4 if line % 4 != 3 else 7
			line += 1
		if clip:
			_sheet(img, w - 22, 0, 18, 22)
			Pixel.hline(img, w - 19, 5, 11, PAPER_EDGE)
			Pixel.hline(img, w - 19, 9, 11, PAPER_EDGE)
			Pixel.rect(img, w - 16, 0, 6, 2, P.IRON_2)
		return img)


## A folder lying closed on the desk (DB-5): a manila cover with the name
## tab along its top and room on its front for the sheet card clipped there.
static func folder_on_desk(w: int, h: int, shade: int = 0) -> Texture2D:
	return _kept("folder_on_desk_%d_%d_%d" % [w, h, shade], func() -> Image:
		var img := Pixel.blank(w, h)
		var cover := Color("d9c08c").darkened(0.05 * (shade % 3))
		_shadow(img, 0, 4, w - 1, h - 5)
		Pixel.rect(img, 0, 4, w - 2, h - 5, cover)
		Pixel.frame(img, 0, 4, w - 2, h - 5, Color("7d6238"))
		Pixel.hline(img, 1, h - 3, w - 4, Color("b89c64"))
		Pixel.rect(img, 6, 0, 40, 6, Color("efe4c9"))
		Pixel.frame(img, 6, 0, 40, 6, Color("7d6238"))
		# The clip that holds the card.
		Pixel.rect(img, w / 2 - 6, 3, 12, 4, P.IRON_2)
		Pixel.hline(img, w / 2 - 6, 3, 12, P.STEEL_2)
		return img)


## A kit on its shelf under the desk (DR-38), shut: a wooden case with brass
## corners and a handle. The reading kit is dark wood, the alchemy kit has a
## green cloth band.
static func kit_case(w: int, h: int, kind: String) -> Texture2D:
	return _kept("kit_case_%d_%d_%s" % [w, h, kind], func() -> Image:
		var img := Pixel.blank(w, h)
		var wood: Color = P.WOOD_2 if kind == "reading" else P.WOOD_3
		_shadow(img, 0, h - 3, w - 1, 3)
		Pixel.rect(img, 0, 4, w - 1, h - 5, wood)
		Pixel.frame(img, 0, 4, w - 1, h - 5, P.WOOD_0)
		Pixel.hline(img, 1, 5, w - 3, wood.lightened(0.15))
		Pixel.hline(img, 0, h / 2 + 2, w - 1, P.WOOD_0)
		if kind == "alchemy":
			Pixel.rect(img, 0, h / 2 - 2, w - 1, 3, P.GREEN_1)
		else:
			Pixel.rect(img, w / 2 - 4, h / 2, 8, 5, P.BRASS_1)
		for corner: Vector2i in [Vector2i(0, 4), Vector2i(w - 4, 4), Vector2i(0, h - 4), Vector2i(w - 4, h - 4)]:
			Pixel.rect(img, corner.x, corner.y, 3, 3, P.BRASS_1)
		# The handle on the lid.
		Pixel.hline(img, w / 2 - 6, 0, 12, P.BRASS_0)
		Pixel.vline(img, w / 2 - 6, 0, 4, P.BRASS_0)
		Pixel.vline(img, w / 2 + 5, 0, 4, P.BRASS_0)
		return img)
