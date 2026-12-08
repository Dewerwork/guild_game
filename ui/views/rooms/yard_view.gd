extends "res://ui/views/room_view.gd"
## The Training Yard (R3, R5; ROM-1, ROM-3, TRN-4): Jory Brask by the weapon
## rack, and whoever is training, each with a word for what they are doing.
## His yard log is chalked on a board on the wall, a line per trainee for
## the latest week. The D exam is played here. Its fixture: the Long March
## route (RM-7).

const RoomArt := preload("res://ui/art/room_art.gd")

## Left of the Long March route's spot (x 1000, from the fixtures' records),
## and of the slate of an exam played here.
const BOARD := Rect2(262, 60, 690, 225)
const BOARD_PAD := 6.0
const CHALK := Color(0.93, 0.92, 0.86)
const CHALK_FAINT := Color(0.78, 0.77, 0.72)

var _board: PanelContainer
var _board_title: Label
var _board_lines: VBoxContainer
var _board_more: Label
## The log's lines: {"id", "line", "faint"}; and which boardful shows.
var _log_rows: Array[Dictionary] = []
var _log_page: int = 0


func _init() -> void:
	super("training_yard", RoomArt.yard(), "Training Yard")
	sim_room = "yard"
	_board = PanelContainer.new()
	_board.name = "YardLog"
	var slate := UiKit.style(Color("2f3236"), Color("1c1e21"), 6)
	slate.set_border_width_all(5)
	slate.border_color = Color("6e4729")
	_board.add_theme_stylebox_override("panel", slate)
	_board.position = BOARD.position
	_board.size = BOARD.size
	_board.custom_minimum_size = BOARD.size
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := UiKit.vbox(2)
	_board.add_child(column)
	_board_title = UiKit.label("Yard log", CHALK, 15)
	_board_title.add_theme_font_override("font", UiKit.HEADING_FONT)
	column.add_child(_board_title)
	# Nothing scrolls: the board shows what fits, and a click wipes it for
	# the lines that follow.
	_board_lines = UiKit.vbox(1)
	_board_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_board_lines)
	_board_more = UiKit.label("", CHALK_FAINT, 12)
	_board_more.name = "LogMore"
	_board_more.visible = false
	column.add_child(_board_more)
	_board.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _log_pages() > 1:
			show_log_page((_log_page + 1) % _log_pages()))
	add_child(_board)
	move_child(_board, 1)
	_board.visible = false


func staff_place() -> Vector2:
	return Vector2(345, 840)


## Chalks up Jory's yard log from the simulation's training view: the
## latest week's line for each trainee. Hidden while training is off.
func show_log(training: Dictionary) -> void:
	_board.visible = bool(training.get("enabled", false))
	_log_rows.clear()
	var lines: Array = training.get("log", [])
	_board_title.text = "Yard log, week %d" % int(training["week"]) if not lines.is_empty() else "Yard log"
	if lines.is_empty():
		_log_rows.append({"id": "", "line": "Nothing chalked up yet. %s writes it up at the week's end." % StaffNames.called("yard_master"), "faint": true})
	for row: Dictionary in lines:
		_log_rows.append({"id": str(row["id"]), "line": str(row["line"]), "faint": false})
	show_log_page(mini(_log_page, _log_pages() - 1))


## How tall a chalked line stands at the board's width.
func _line_height(text: String) -> float:
	var wide := BOARD.size.x - 2.0 * BOARD_PAD
	return ceilf(UiKit.BODY_FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, UiKit.fs(12)).y) + 1.0


## The log in boardfuls: [[row, ...], ...], each as many lines as fit.
func _log_boards() -> Array:
	var room := BOARD.size.y - 2.0 * BOARD_PAD - 2.0 * float(UiKit.fs(15)) - float(UiKit.fs(12)) - 12.0
	var out: Array = [[]]
	var used := 0.0
	for row: Dictionary in _log_rows:
		var tall := _line_height(str(row["line"]))
		if used > 0.0 and used + tall > room:
			out.append([])
			used = 0.0
		(out[-1] as Array).append(row)
		used += tall
	return out


func _log_pages() -> int:
	return _log_boards().size()


## Chalks up one boardful of the log.
func show_log_page(index: int) -> void:
	var boards := _log_boards()
	_log_page = clampi(index, 0, boards.size() - 1)
	for child: Node in _board_lines.get_children():
		_board_lines.remove_child(child)
		child.queue_free()
	for row: Dictionary in boards[_log_page]:
		var line := UiKit.wrapped(str(row["line"]), CHALK_FAINT if bool(row["faint"]) else CHALK, 12)
		if not str(row["id"]).is_empty():
			line.name = "Log_%s" % row["id"]
		_board_lines.add_child(line)
	_board_more.visible = boards.size() > 1
	_board_more.text = "%d of %d. Click for more." % [_log_page + 1, boards.size()]
	_board.mouse_filter = Control.MOUSE_FILTER_STOP if boards.size() > 1 else Control.MOUSE_FILTER_IGNORE
	_board.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if boards.size() > 1 else Control.CURSOR_ARROW


## Every line of the log, on whichever boardful, for tests.
func log_texts() -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in _log_rows:
		out.append(str(row["line"]))
	return out