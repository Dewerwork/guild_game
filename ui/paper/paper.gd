extends Control
## A paper (UXD-7): a slip, a form, a file, a book, a notice. Every paper in
## the game is one of these. Its page is a fixed size for its kind, and what
## does not fit on one page goes on the next: papers turn, they never
## scroll. Nothing dims the screen behind one, and none has a Close button:
## a paper is put down by a click outside it or by Esc. It can be moved about
## the desk by dragging it, and stays where it is let go.
##
## A paper holds:
## - blocks (add_block, add_text, add_heading), which fill its pages;
## - a foot (set_foot, or anything added to `foot`), printed at the bottom of
##   every page, so a seal box is in reach whatever page shows;
## - a note() in faint print above the foot, such as a refusal.
## A folded corner at the bottom right turns on, one at the bottom left turns
## back; so do the arrow keys and Page Up and Page Down while the pointer is
## over the paper. clear() keeps the page the player is on.

signal put_down
signal page_turned(index: int)

const UiKit := preload("res://ui/ui_kit.gd")
const Page := preload("res://ui/paper/page.gd")
const PaperArt := preload("res://ui/art/paper_art.gd")
const Picture := preload("res://ui/picture.gd")
const StampMark := preload("res://ui/stamp_mark.gd")

const GROUP := "papers"
## One art pixel on screen.
const S := 3
## Page sizes, in art pixels.
const SIZES := {
	"slip": Vector2i(90, 120),
	# A job's slip laid out on the desk to dispatch (desk build brief DS6),
	# with the view leaned in over it (quest slip brief QS4): the read
	# sheet's width, as tall as the leaned-in desk's 252 rows allow with 6
	# to spare above and below.
	"job": Vector2i(130, 240),
	"order": Vector2i(130, 180),
	# A quest's slip read in full (quest slip brief QS3): one sheet of two
	# sides, the front for dispatch, the back the client's own words. Tall
	# enough that the busiest front (three lines found by a debrief) and the
	# busiest back (the longest request, four of the longest notes) are a
	# page each.
	"quest": Vector2i(130, 250),
	"form": Vector2i(180, 250),
	"file": Vector2i(180, 250),
	"ledger": Vector2i(180, 250),
	"notice": Vector2i(160, 220),
	"sheet": Vector2i(130, 210),
	# The clerk's map, opened out on the leaned-in desk (regional map M4;
	# DR-32): no taller than the desk's 252 rows there.
	"map": Vector2i(360, 248),
	# The reading kit's rune sheet (DS5), short enough to stand clear of the
	# stamp rack on the leaned-in desk.
	"runes": Vector2i(180, 186),
	# Loose sheets that lie together on the talk view's desk, each sized to
	# its place there: the debrief sheet with the loot bill under it; the
	# bill of sale with the trader's wares under it, and the guild's own
	# things to sell under the question sheet.
	"debrief": Vector2i(180, 175),
	"tally": Vector2i(166, 162),
	"bill": Vector2i(166, 185),
	"wares": Vector2i(166, 153),
	"stub": Vector2i(130, 102),
}
## The kinds with narrow margins: the small sheets.
const SMALL_KINDS := ["slip", "job", "order", "quest", "sheet", "runes", "tally", "bill", "wares", "stub"]
## The strip along the bottom of the picture where the stamp rack lies (L3).
const FRONT_STRIP := 96.0
## Text on paper: print, and small print.
const PRINT_SIZE := 13
const SMALL_PRINT := 12
## How much of a moved paper stays inside the picture, to take hold of.
const KEEP_IN := 120.0
const SLIDE_SECONDS := 0.2
const TURN_SECONDS := 0.15
const MARK_GROUP := "stamp_marks"
## A mark's size on a lasting paper.
const MARK_SIZE := 26

## Set by the game's tests and tools: papers appear at once.
static var quick: bool = false
## True from the click that put a paper away until that click is let go, so
## whatever lay under the pointer does not also take it (the snuffer).
static var put_away_by_click: bool = false

var kind: String = "form"
## The page shown, from 0 (for a book, the pair of facing pages).
var page: int:
	get:
		return body.shown
	set(value):
		turn_to(value)
## Where blocks go: the paper's pages.
var body: Page
## Printed at the bottom of every page.
var foot: VBoxContainer
## The sheet itself, for those who ask where the paper is on screen.
var panel: Control
## Whether a click outside the paper puts it down. A working paper that lies
## on the desk while the clerk deals with the hall keeps this off.
var outside_puts_down: bool = true
## Whether the paper opens at its last page: a book whose newest lines are
## at the end.
var opens_at_end: bool = false
## Whether the guild's letterhead is printed at the top.
var letterhead: bool = false

var _back: TextureRect
var _head: Label
var _note: Label
var _turn_back: TextureButton
var _turn_on: TextureButton
var _count: Label
var _place: Vector2 = Vector2(-1, -1)
var _arranging: bool = false
var _dragging: bool = false
## True once the clerk has moved the paper, until it is put away.
var moved_by_hand: bool = false
var _drag_from: Vector2
var _slide: Tween
## The stamp marks kept on each page: page -> Array of {stamp, x, y, tilt},
## x and y in the sheet's own pixels.
var _marks: Dictionary = {}
var _marks_layer: Control
## Until the player turns a page, a paper that opens at its end stays there.
var _at_end: bool = false


func _init(paper_kind: String = "form", with_letterhead: bool = false) -> void:
	kind = paper_kind if SIZES.has(paper_kind) else "form"
	letterhead = with_letterhead
	add_to_group(GROUP)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = paper_theme()
	var across := 2 if kind == "ledger" else 1
	size = sheet_size()
	custom_minimum_size = size
	panel = self

	_back = TextureRect.new()
	_back.name = "Sheet"
	_back.texture = PaperArt.sheet(kind, SIZES[kind].x, SIZES[kind].y, across, letterhead)
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back.position = -Vector2(PaperArt.MARGIN, PaperArt.MARGIN) * S
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)

	if letterhead:
		_head = Label.new()
		_head.name = "Letterhead"
		_head.text = "Adventurers' Guild"
		_head.add_theme_font_override("font", UiKit.HEADING_FONT)
		_head.add_theme_font_size_override("font_size", 20)
		_head.add_theme_color_override("font_color", UiKit.PRINT_FADED)
		_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_head.position = Vector2(0, 48)
		_head.size = Vector2(SIZES[kind].x * S, 30)
		_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_head)

	body = Page.new()
	body.name = "Pages"
	body.across = across
	body.gutter = 2.0 * side_margin()
	body.position = Vector2(side_margin(), top_margin())
	body.laid_out.connect(_show_corners)
	add_child(body)

	_note = UiKit.wrapped("", UiKit.INK_FAINT, SMALL_PRINT)
	_note.name = "Note"
	_note.visible = false
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)

	foot = UiKit.vbox(6)
	foot.name = "Foot"
	foot.minimum_size_changed.connect(_queue_arrange)
	foot.child_entered_tree.connect(func(_child: Node) -> void: _queue_arrange())
	foot.child_exiting_tree.connect(func(_child: Node) -> void: _queue_arrange())
	add_child(foot)

	_marks_layer = Control.new()
	_marks_layer.name = "Marks"
	_marks_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marks_layer)
	_turn_back = _corner(false)
	_turn_on = _corner(true)
	_count = UiKit.label("", UiKit.PRINT_FADED, SMALL_PRINT)
	_count.name = "PageCount"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	_arrange()


## The theme for everything printed on a paper: print in dark brown, no
## panel borders, and buttons that read as words inked on the page.
static func paper_theme() -> Theme:
	var out := Theme.new()
	out.default_font = UiKit.BODY_FONT
	out.default_font_size = UiKit.fs(PRINT_SIZE)
	out.set_color("font_color", "Label", UiKit.INK)
	out.set_font_size("font_size", "Label", UiKit.fs(PRINT_SIZE))
	out.set_constant("line_spacing", "Label", 0)
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 6
	plain.content_margin_right = 6
	plain.content_margin_top = 2
	plain.content_margin_bottom = 2
	var under := StyleBoxFlat.new()
	under.bg_color = Color(0, 0, 0, 0)
	under.border_color = UiKit.HAND_INK
	under.border_width_bottom = 2
	under.content_margin_left = 6
	under.content_margin_right = 6
	under.content_margin_top = 2
	under.content_margin_bottom = 2
	for state: String in ["normal", "disabled", "focus"]:
		out.set_stylebox(state, "Button", plain)
	for state: String in ["hover", "pressed"]:
		out.set_stylebox(state, "Button", under)
	out.set_color("font_color", "Button", UiKit.HAND_INK)
	out.set_color("font_hover_color", "Button", UiKit.HAND_INK)
	out.set_color("font_pressed_color", "Button", UiKit.HAND_INK)
	out.set_color("font_disabled_color", "Button", Color(UiKit.PRINT_FADED, 0.7))
	out.set_font("font", "Button", UiKit.hand_font())
	out.set_font_size("font_size", "Button", UiKit.fs(PRINT_SIZE * 1.25))
	out.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	return out


# --- Sizes ---------------------------------------------------------------------------

## The whole sheet on screen: one page, or two facing.
func sheet_size() -> Vector2:
	var one := Vector2(SIZES[kind]) * S
	return Vector2(one.x * (2 if kind == "ledger" else 1), one.y)


func side_margin() -> float:
	return 24.0 if kind in SMALL_KINDS else 36.0


func top_margin() -> float:
	if letterhead:
		return 96.0
	return 24.0 if kind in SMALL_KINDS else 36.0


func bottom_margin() -> float:
	return 42.0


## One page's width for blocks.
func page_width() -> float:
	return SIZES[kind].x * S - 2.0 * side_margin()


# --- Filling ------------------------------------------------------------------------

## A block: a heading, a row, a field, a paragraph. It is never split.
func add_block(block: Control) -> void:
	body.add_child(block)


## A paragraph that may break across pages. `style` is "print", "small",
## "faint" or "hand".
func add_text(text: String, style: String = "print") -> Label:
	var out: Label
	match style:
		"hand":
			out = UiKit.hand(text, PRINT_SIZE)
		"small":
			out = UiKit.label(text, UiKit.INK, SMALL_PRINT)
		"faint":
			out = UiKit.label(text, UiKit.INK_FAINT, SMALL_PRINT)
		_:
			out = UiKit.label(text, UiKit.INK, PRINT_SIZE)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.add_to_group(Page.FLOWS)
	body.add_child(out)
	return out


## The paper's heading, printed on the paper itself, with a rule under it.
func add_heading(text: String) -> Label:
	var block := UiKit.vbox(3)
	block.name = "Heading"
	var heading := UiKit.heading(text)
	heading.name = "HeadingText"
	heading.add_theme_font_size_override("font_size", UiKit.fs(18 if kind in SMALL_KINDS else 21))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	block.add_child(heading)
	block.add_child(rule())
	body.add_child(block)
	return heading


## What follows starts on a new page.
func start_page() -> void:
	var marker := Control.new()
	marker.name = "NewPage"
	marker.set_meta(Page.NEW_PAGE, true)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(marker)


## A smaller heading inside a paper.
func add_section(text: String) -> Label:
	var out := UiKit.title(text, UiKit.INK, 14)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A heading is never left at the foot of a page with what it heads overleaf.
	out.set_meta(Page.KEEP_WITH_NEXT, true)
	body.add_child(out)
	return out


## A printed rule line, in faded brown.
static func rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(UiKit.PRINT_FADED, 0.6)
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## A printed label and what is written against it, on one row.
static func field(label: String, value: Control) -> HBoxContainer:
	var row := UiKit.hbox(9)
	var printed := UiKit.label(label, UiKit.PRINT_FADED, SMALL_PRINT)
	printed.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(printed)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value)
	return row


## What is printed on every page: stamp boxes, fee lines, totals.
func set_foot(content: Control) -> void:
	UiKit.clear(foot)
	foot.add_child(content)


## Words to press, inked on the foot of the paper, pushed to the right.
func add_buttons(buttons: Array[Button]) -> HBoxContainer:
	var row := UiKit.hbox(12)
	row.name = "Buttons"
	row.add_child(UiKit.spacer())
	for button: Button in buttons:
		button.theme_type_variation = ""
		row.add_child(button)
	foot.add_child(row)
	return row


## A line in faint print above the foot, such as a refusal. "" takes it away.
func note(text: String) -> void:
	_note.text = text
	_note.visible = not text.is_empty()
	_queue_arrange()


func note_text() -> String:
	return _note.text


## Empties the paper before a redraw. The page the player is on is kept.
func clear() -> void:
	UiKit.clear(body)
	UiKit.clear(foot)
	_marks.clear()
	_draw_marks()
	_note.text = ""
	_note.visible = false
	_queue_arrange()


## As clear(): the name the old sheets used.
func clear_sheet() -> void:
	clear()


# --- Pages --------------------------------------------------------------------------

func page_count() -> int:
	return body.page_count()


func turn_to(index: int) -> void:
	_at_end = false
	var to := clampi(index, 0, page_count() - 1)
	if to == body.shown:
		return
	var forward := to > body.shown
	body.shown = to
	body.lay_out()
	page_turned.emit(to)
	if quick or not is_inside_tree() or not visible:
		return
	# The page lifts at the corner and slides in from the side.
	body.modulate.a = 0.0
	body.position.x = side_margin() + (30.0 if forward else -30.0)
	var turn := create_tween().set_parallel(true)
	turn.tween_property(body, "modulate:a", 1.0, TURN_SECONDS)
	turn.tween_property(body, "position:x", side_margin(), TURN_SECONDS)


## Lays the pages out now, for those who cannot wait a frame.
func lay_out() -> void:
	_arrange()
	body.lay_out()


## Blocks that were too tall for a page: the fit test wants none.
func overflowed() -> Array[String]:
	return body.overflowed


func _corner(forward: bool) -> TextureButton:
	var out := TextureButton.new()
	out.name = "TurnOn" if forward else "TurnBack"
	out.texture_normal = PaperArt.corner(forward)
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.focus_mode = Control.FOCUS_NONE
	out.tooltip_text = "Turn the page" if forward else "Turn back"
	out.visible = false
	out.pressed.connect(func() -> void: turn_to(body.shown + (1 if forward else -1)))
	add_child(out)
	return out


func _show_corners() -> void:
	var count := page_count()
	if _at_end and body.shown != count - 1:
		body.shown = count - 1
		return
	_draw_marks()
	_turn_back.visible = body.shown > 0
	_turn_on.visible = body.shown < count - 1
	_count.visible = count > 1
	_count.text = "%d of %d" % [body.shown + 1, count]


func _queue_arrange() -> void:
	if _arranging:
		return
	_arranging = true
	_arrange.call_deferred()


## Puts the foot and the note at the bottom of the sheet, and gives the
## pages the room that is left.
func _arrange() -> void:
	_arranging = false
	var sheet := sheet_size()
	var wide := sheet.x - 2.0 * side_margin()
	var bottom := sheet.y - bottom_margin()
	var has_foot := foot.get_child_count() > 0
	foot.visible = has_foot
	if has_foot:
		foot.size = Vector2(wide, 0)
		var foot_height := foot.get_combined_minimum_size().y
		foot.position = Vector2(side_margin(), bottom - foot_height)
		foot.size = Vector2(wide, foot_height)
		bottom = foot.position.y - 9.0
	if _note.visible:
		_note.size = Vector2(wide, 0)
		# Measured from the words: a wrapped label asked for its height in the
		# frame its width is set still answers for the width it had before.
		var note_font := _note.get_theme_font("font")
		var note_height := ceilf(note_font.get_multiline_string_size(_note.text, HORIZONTAL_ALIGNMENT_LEFT, wide,
			_note.get_theme_font_size("font_size"), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y) + 2.0
		# The label is held to that many lines, so it cannot keep itself
		# taller than its words on the strength of a width it once had.
		var line_height := maxf(1.0, note_font.get_height(_note.get_theme_font_size("font_size")))
		_note.max_lines_visible = maxi(1, int(round((note_height - 2.0) / line_height)))
		# Its kept minimum may still be for a width of nothing, a line for
		# each letter: asked again, it answers for the width it has now.
		_note.update_minimum_size()
		_note.position = Vector2(side_margin(), bottom - note_height)
		_note.size = Vector2(wide, note_height)
		# The room is taken by the words, whatever the label still thinks.
		bottom -= note_height + 6.0
	body.position = Vector2(side_margin(), top_margin())
	body.page_size = Vector2(page_width(), maxf(60.0, bottom - top_margin()))
	_turn_back.position = Vector2(0, sheet.y - 36)
	_turn_on.position = Vector2(sheet.x - 36, sheet.y - 36)
	_count.size = Vector2(sheet.x, 30)
	_count.position = Vector2(0, sheet.y - 36)


# --- Stamp marks ---------------------------------------------------------------------

## The marks kept for this paper, by page: {page: [{stamp, x, y, tilt}]}.
## Each is drawn on the page it was pressed on (STP-3).
func show_marks(by_page: Dictionary) -> void:
	_marks = by_page.duplicate(true)
	_draw_marks()


## Puts a mark on the page showing, at a point in the sheet's own pixels.
func add_mark(word: String, at: Vector2, tilt: float) -> void:
	var on_page: Array = _marks.get(body.shown, [])
	on_page.append({"stamp": word, "x": at.x, "y": at.y, "tilt": tilt})
	_marks[body.shown] = on_page
	_draw_marks()


## The marks on the page showing.
func marks() -> Array[Control]:
	var out: Array[Control] = []
	for child: Node in _marks_layer.get_children():
		if not child.is_queued_for_deletion():
			out.append(child)
	return out


func _draw_marks() -> void:
	for child: Node in _marks_layer.get_children():
		child.queue_free()
	var sheet := sheet_size()
	for mark: Dictionary in _marks.get(body.shown, []):
		var drawn := StampMark.new(str(mark["stamp"]), MARK_SIZE)
		drawn.add_to_group(MARK_GROUP)
		drawn.name = "Mark_%s" % str(mark["stamp"]).replace(" ", "_")
		_marks_layer.add_child(drawn)
		drawn.place(Vector2(clampf(float(mark["x"]), 30.0, sheet.x - 30.0), clampf(float(mark["y"]), 21.0, sheet.y - 21.0)),
			float(mark.get("tilt", -8.0)))


# --- Lying and being put down -------------------------------------------------------

## Where the sheet's top left corner lies, in its parent's pixels.
func lay_at(at: Vector2) -> void:
	# A paper the clerk has moved stays where it was left, until it is put away.
	if moved_by_hand and visible:
		return
	_place = at.round()
	if _slide != null and _slide.is_valid():
		_slide.kill()
	if not _dragging:
		position = _place


## Lays the sheet in the middle of a part of the picture, kept inside it
## where it fits.
func set_place(rect: Rect2) -> void:
	var sheet := sheet_size()
	lay_at(Vector2(rect.position.x + (rect.size.x - sheet.x) / 2.0,
		rect.position.y + maxf(0.0, (rect.size.y - sheet.y) / 2.0)))


## Where the paper lies when nobody has said: in the middle of the picture,
## clear of the stamp rack.
func default_place() -> Vector2:
	var sheet := sheet_size()
	return Vector2((Picture.BASE.x - sheet.x) / 2.0, maxf(12.0, (Picture.BASE.y - FRONT_STRIP - sheet.y) / 2.0)).round()


func open() -> void:
	var was_open := visible
	if _place.x < 0.0 and _place.y < 0.0:
		_place = default_place()
	visible = true
	_queue_arrange()
	body.queue_lay_out()
	if was_open:
		return
	body.shown = 0
	_at_end = opens_at_end
	move_to_front()
	position = _place
	if quick or not is_inside_tree():
		return
	# It slides in from the bottom of the picture.
	if _slide != null:
		_slide.kill()
	position = Vector2(_place.x, Picture.BASE.y)
	_slide = create_tween()
	_slide.tween_property(self, "position", _place, SLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	_dragging = false
	moved_by_hand = false
	clear()


## The player puts the paper down: it closes, and then the owner hears.
func put_away() -> void:
	if not visible:
		return
	close()
	put_down.emit()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_dragging = true
			_drag_from = click.global_position
			move_to_front()
		elif _dragging:
			_dragging = false
			# Moved, it stays where it is let go, with enough of it inside the
			# picture to take hold of again. Moving a paper never puts it away.
			if position.distance_to(_place) > 1.0:
				var sheet := sheet_size()
				position = Vector2(clampf(position.x, KEEP_IN - sheet.x, Picture.BASE.x - KEEP_IN),
					clampf(position.y, 0.0, Picture.BASE.y - KEEP_IN)).round()
				_place = position
				moved_by_hand = true
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		position = _place + (motion.global_position - _drag_from)
		accept_event()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and outside_puts_down:
		if not _over_any_paper(click.global_position):
			put_away_by_click = true
			put_away()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or page_count() < 2:
		return
	# The paper under the pointer turns; with the pointer over no paper, the
	# one with pages lying on top does.
	var pointer := get_global_mouse_position()
	if not get_global_rect().has_point(pointer) and (_over_any_paper(pointer) or not _is_top_with_pages()):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and focused.has_method("is_writing") and focused.call("is_writing"):
		return
	if turn_by_key(key.keycode):
		get_viewport().set_input_as_handled()


## Whether this is the uppermost paper on screen that has pages to turn.
func _is_top_with_pages() -> bool:
	var top: Control = null
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var paper := node as Control
		var pages := paper.get("body") as Page if paper != null else null
		if pages != null and paper.is_visible_in_tree() and pages.page_count() > 1:
			top = paper
	return top == self


## Right and Page Down turn on, Left and Page Up turn back. Returns whether
## a page was turned.
func turn_by_key(keycode: Key) -> bool:
	if keycode in [KEY_RIGHT, KEY_PAGEDOWN] and body.shown < page_count() - 1:
		turn_to(body.shown + 1)
		return true
	if keycode in [KEY_LEFT, KEY_PAGEUP] and body.shown > 0:
		turn_to(body.shown - 1)
		return true
	return false


## Whether a point on screen is over a paper, or over something a paper is
## used with (the stamp rack, the option tags), so a click there is not a
## click "outside".
func _over_any_paper(at: Vector2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(GROUP) + get_tree().get_nodes_in_group("paper_tools"):
		var other := node as Control
		if other != null and other.is_visible_in_tree() and other.get_global_rect().grow(6.0).has_point(at):
			return true
	return false
