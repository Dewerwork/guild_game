extends "res://ui/views/view.gd"
## The talk view (UXD-5): talking with someone face to face. The left half
## is whoever is there, close, against the hall's wall (or the room they are
## in), behind the counter, with what is said in a column of bubbles above
## them. The right half is the desk: the question sheet at its right, and
## the dealing's paper at its left. In a room there is no desk: the right
## half is the room, with the clerk's clipboard over it.
##
## One person stands centred. Of several (a party, those called over, a pair
## overheard), whoever spoke last is centred at full size and the rest stand
## as busts along the counter; when someone else speaks the two swap places.
## Nobody's mood is printed (UX-E3). Clicking someone opens their tags.
##
## At the counter, the bestiary and the book of perils lie closed along the
## bottom edge of the right half (desk build brief DS6; DR-9a, DR-9b): a
## click opens one over the papers, to look something up while whoever is
## there still waits. The map is not here.

signal person_clicked(id: String, around: Rect2)
## One of the clerk's two books, closed along the edge, was clicked.
signal book_pressed(which: String)

const UiKit := preload("res://ui/ui_kit.gd")
const Picture := preload("res://ui/picture.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const TalkArt := preload("res://ui/art/talk_art.gd")
const Portraits := preload("res://ui/art/portraits.gd")
const BubbleColumn := preload("res://ui/talk/bubble_column.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")

const S := 3
const HALF := 960.0
const PERSON_X := 480.0
const PORTRAIT := Vector2(384, 480)
const PORTRAIT_TOP := 480.0
const COUNTER_TOP := 900.0
const BUST := 192.0
## Where the dealing's paper and the question sheet lie on the right half.
const PAPER_AT := Vector2(976, 40)
const SHEET_AT := Vector2(1514, 40)
## A second paper lies a little down and right of the first, whose edge shows.
const SECOND_PAPER_AT := Vector2(992, 76)
## Loose sheets that go with the dealing's paper lie clear of it and of the
## question sheet: the loot bill under the debrief sheet; the trader's wares
## under the bill of sale, and the guild's things to sell under the question
## sheet.
const LOOT_BILL_AT := Vector2(976, 577)
const WARES_AT := Vector2(976, 603)
const GOODS_AT := Vector2(1514, 680)
const CLIPBOARD := Rect2(1490, 16, 438, 690)
const SWAP_SECONDS := 0.2
## Where busts stand along the counter, by how near the middle.
const BUST_XS := [156.0, 804.0, 54.0, 906.0, 250.0, 710.0]
## The two books lying closed along the bottom edge of the right half, left
## of the stamp rack: each one's size in art pixels, and where the first lies.
const BOOK_ART := Vector2i(40, 26)
const BOOKS_AT := Vector2(984, 990)
const BOOK_STEP := 132.0
## The book covers: the bestiary in hide, the book of perils in black, as in
## the bookends on the desk.
const BOOK_COVERS := {"bestiary": "hide", "perils": "black"}
const BOOK_NAMES := {"bestiary": "The Bestiary", "perils": "The Book of Perils"}

var bubbles: BubbleColumn
## Papers laid in this view: they show only here.
var papers: Control
## Tests may set true to skip the slide.
var skip_moves: bool = false

var _wall: TextureRect
var _room: TextureRect
var _desk: TextureRect
var _room_right: TextureRect
var _clipboard: TextureRect
## The edge between the wall and the desk: only at the counter. A room is
## one picture across both halves, with no seam down it.
var _edge: ColorRect
var _counter: TextureRect
var _figures: Control
## The closed books along the edge, by which.
var _books: Dictionary = {}
var _book_row: Control
## Who is there, in the order they stand: [{"id", "name", "figure", "look", "condition"}].
var _people: Array = []
var _front: String = ""
var _made: Dictionary = {}


func _init() -> void:
	super()
	name = "TalkView"
	back_to = "desk"
	back_move = "turn_away"
	var rows := Picture.EXTRA_ROWS
	_wall = _picture(TalkArt.wall(320, 360 + rows), Vector2(0, -rows * S), Vector2(HALF, 1080 + rows * S))
	_wall.name = "Wall"
	# A room's own backdrop, when the talk is in a room: its left half here,
	# its right half under the clipboard.
	_room = _picture(null, Vector2(0, -rows * S), Vector2(HALF, 1080 + rows * S))
	_room.name = "Room"
	_room.visible = false
	_figures = Control.new()
	_figures.name = "People"
	_figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figures)
	_counter = _picture(TalkArt.counter(320, 60), Vector2(0, COUNTER_TOP), Vector2(HALF, 1080 - COUNTER_TOP))
	_counter.name = "Counter"
	_desk = _picture(Pixel.texture(HallArt.desk(320, 360 + rows)), Vector2(HALF, -rows * S), Vector2(HALF, 1080 + rows * S))
	_desk.name = "Desk"
	_room_right = _picture(null, Vector2(HALF, -rows * S), Vector2(HALF, 1080 + rows * S))
	_room_right.name = "RoomRight"
	_room_right.visible = false
	_clipboard = _picture(TalkArt.clipboard(int(CLIPBOARD.size.x / S), int(CLIPBOARD.size.y / S)), CLIPBOARD.position, CLIPBOARD.size)
	_clipboard.name = "Clipboard"
	_clipboard.visible = false
	# The edge between the two halves.
	var edge := ColorRect.new()
	edge.name = "Edge"
	edge.color = Color("1e140e")
	edge.position = Vector2(HALF - 3, -rows * S)
	edge.size = Vector2(6, 1080 + rows * S)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)
	_edge = edge
	bubbles = BubbleColumn.new()
	bubbles.foot = PORTRAIT_TOP - 12.0
	add_child(bubbles)
	_book_row = Control.new()
	_book_row.name = "TalkBooks"
	_book_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book_row)
	var x := BOOKS_AT.x
	for which: String in ["bestiary", "perils"]:
		var book := TextureButton.new()
		book.name = "TalkBook_%s" % which
		book.texture_normal = DeskArt.book(BOOK_ART.x, BOOK_ART.y, str(BOOK_COVERS[which]), false)
		book.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		book.ignore_texture_size = true
		book.stretch_mode = TextureButton.STRETCH_SCALE
		book.position = Vector2(x, BOOKS_AT.y)
		book.size = Vector2(BOOK_ART) * S
		book.focus_mode = Control.FOCUS_NONE
		book.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		book.tooltip_text = str(BOOK_NAMES[which])
		book.visible = false
		book.pressed.connect(func() -> void: book_pressed.emit(which))
		_book_row.add_child(book)
		_books[which] = book
		x += BOOK_STEP
	papers = Control.new()
	papers.name = "Papers"
	papers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	papers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(papers)


func _picture(texture: Texture2D, at: Vector2, area: Vector2) -> TextureRect:
	var out := TextureRect.new()
	out.texture = texture
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_SCALE
	out.position = at
	out.size = area
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(out)
	return out


## Where the talk is: the counter in the hall (null), or a room, by its backdrop.
## The clipboard is out at the desk too while the roster is on it.
var roster_board: bool = false:
	set(value):
		roster_board = value
		if _clipboard != null:
			_clipboard.visible = _room.visible or roster_board


func set_place(room_backdrop: Texture2D) -> void:
	var in_room := room_backdrop != null
	_wall.visible = not in_room
	_counter.visible = not in_room
	_desk.visible = not in_room
	_room.visible = in_room
	_room_right.visible = in_room
	_edge.visible = not in_room
	_clipboard.visible = in_room or roster_board
	# The books lie on the desk at the counter: a room has none.
	_book_row.visible = not in_room
	if in_room:
		var whole := room_backdrop.get_size()
		var left := AtlasTexture.new()
		left.atlas = room_backdrop
		left.region = Rect2(0, 0, whole.x / 2.0, whole.y)
		_room.texture = left
		var right := AtlasTexture.new()
		right.atlas = room_backdrop
		right.region = Rect2(whole.x / 2.0, 0, whole.x / 2.0, whole.y)
		_room_right.texture = right


## Whether the talk is in a room, on the clipboard.
func in_room() -> bool:
	return _room.visible


## Shows the clerk's books the guild keeps (the view's "books", with the
## facts on, K5b), closed along the edge; none without them.
func show_books(books: Dictionary) -> void:
	for which: String in _books:
		(_books[which] as Control).visible = books.has(which)


## A closed book along the edge, or null: for tests and the guide.
func book_button(which: String) -> BaseButton:
	return _books.get(which)


## Who is there, in the order they stand in the hall. The first is in front
## unless someone already there was.
func show_people(people: Array) -> void:
	_people = people.duplicate(true)
	var ids: Array = _people.map(func(person: Dictionary) -> String: return str(person["id"]))
	for id: String in _made.keys():
		if not ids.has(id):
			(_made[id] as Node).queue_free()
			_made.erase(id)
	for person: Dictionary in _people:
		var id := str(person["id"])
		if not _made.has(id):
			_made[id] = _make(person)
	if not ids.has(_front):
		_front = str(ids[0]) if not ids.is_empty() else ""
	_stand(false)


## Whoever spoke: they come to the middle, and whoever was there steps aside.
func bring_forward(id: String) -> void:
	if not _made.has(id) or id == _front:
		return
	_front = id
	_stand(true)


## By name, as a transcript line gives its speaker. Returns their id, or "".
func id_named(full_name: String) -> String:
	for person: Dictionary in _people:
		if str(person.get("name", "")) == full_name or str(person["id"]) == full_name:
			return str(person["id"])
	return ""


## Who is in front, or "".
func front() -> String:
	return _front


func people_ids() -> Array[String]:
	var out: Array[String] = []
	for person: Dictionary in _people:
		out.append(str(person["id"]))
	return out


## Someone's figure here, or null.
func figure_of(id: String) -> Control:
	return _made.get(id)


## The x their head is at, for a bubble's tail.
func head_x(id: String) -> float:
	var figure := figure_of(id)
	if figure == null:
		return PERSON_X
	return float(figure.get_meta("x", PERSON_X))


func clear() -> void:
	show_people([])
	bubbles.clear()


func _make(person: Dictionary) -> Control:
	var id := str(person["id"])
	var figure := TextureButton.new()
	figure.name = "Person_%s" % id.replace(":", "_")
	figure.ignore_texture_size = true
	figure.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figure.focus_mode = Control.FOCUS_NONE
	figure.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	figure.tooltip_text = str(person.get("name", "")).left(40)
	figure.set_meta("talk", Portraits.talk(id, int(person.get("look", 0)), str(person.get("condition", "Healthy")), str(person.get("figure", ""))))
	figure.set_meta("bust", Portraits.bust(id, int(person.get("look", 0)), str(person.get("condition", "Healthy")), str(person.get("figure", ""))))
	figure.pressed.connect(func() -> void: person_clicked.emit(id, figure.get_global_rect()))
	_figures.add_child(figure)
	return figure


## Where each of `count` busts stands along the counter: in turn left and
## right of whoever is in front, the first on each side nearest the middle.
## One a side stands at full size; more share the side, each smaller, so
## none covers another or is cut by the picture's edge.
static func bust_areas(count: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.resize(count)
	for side: int in range(2):
		var mine: Array[int] = []
		for i: int in range(side, count, 2):
			mine.append(i)
		if mine.is_empty():
			continue
		# The room this side of the person in front, whose picture is wider
		# than they are drawn.
		var from := 6.0 if side == 0 else PERSON_X + PORTRAIT.x / 2.0 - 18.0
		var to := PERSON_X - PORTRAIT.x / 2.0 + 18.0 if side == 0 else HALF - 6.0
		var wide := minf(BUST, (to - from) / mine.size())
		for k: int in range(mine.size()):
			var x: float = BUST_XS[side] if mine.size() == 1 else \
				(to - wide * (k + 0.5) if side == 0 else from + wide * (k + 0.5))
			out[mine[k]] = Rect2(roundf(x - wide / 2.0), COUNTER_TOP - wide + 12.0, wide, wide)
	return out


## Puts everyone in their place: the front one centred at full size, the
## rest as busts to either side, in the order they stand.
func _stand(slide: bool) -> void:
	var busts := bust_areas(maxi(0, _people.size() - 1))
	var side := 0
	for person: Dictionary in _people:
		var id := str(person["id"])
		var figure := _made[id] as TextureButton
		var area: Rect2
		if id == _front:
			figure.texture_normal = figure.get_meta("talk")
			area = Rect2(PERSON_X - PORTRAIT.x / 2.0, PORTRAIT_TOP, PORTRAIT.x, PORTRAIT.y)
			figure.set_meta("x", PERSON_X)
			_figures.move_child(figure, -1)
		else:
			figure.texture_normal = figure.get_meta("bust")
			area = busts[mini(side, busts.size() - 1)]
			side += 1
			figure.set_meta("x", area.get_center().x)
		if slide and not skip_moves and is_inside_tree() and figure.size != Vector2.ZERO:
			var move := figure.create_tween().set_parallel(true)
			move.tween_property(figure, "position", area.position, SWAP_SECONDS)
			move.tween_property(figure, "size", area.size, SWAP_SECONDS)
		else:
			figure.position = area.position
			figure.size = area.size
