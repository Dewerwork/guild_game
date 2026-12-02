extends "res://ui/views/room_view.gd"
## The Training Yard (R3, R5; ROM-1, ROM-3, TRN-4): Jory Brask by the weapon
## rack, and whoever is training, each with a word for what they are doing.
## His yard log is chalked on a board on the wall, a line per trainee for
## the latest week. The D exam is played here. Its fixture: the Long March
## route (RM-7).

const RoomArt := preload("res://ui/art/room_art.gd")

const BOARD := Rect2(300, 40, 460, 150)
const CHALK := Color(0.93, 0.92, 0.86)
const CHALK_FAINT := Color(0.78, 0.77, 0.72)

var _board: PanelContainer
var _board_title: Label
var _board_lines: VBoxContainer


func _init() -> void:
	super("training_yard", RoomArt.yard(), "Training Yard")
	sim_room = "yard"
	fixture_spots = {"long_march_route": Vector2(1000, 120)}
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
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_board_lines = UiKit.vbox(1)
	_board_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_board_lines)
	add_child(_board)
	move_child(_board, 1)
	_board.visible = false


func staff_place() -> Vector2:
	return Vector2(230, 560)


## Chalks up Jory's yard log from the simulation's training view: the
## latest week's line for each trainee. Hidden while training is off.
func show_log(training: Dictionary) -> void:
	_board.visible = bool(training.get("enabled", false))
	UiKit.clear(_board_lines)
	var lines: Array = training.get("log", [])
	_board_title.text = "Yard log, week %d" % int(training["week"]) if not lines.is_empty() else "Yard log"
	if lines.is_empty():
		_board_lines.add_child(UiKit.wrapped("Nothing chalked up yet. %s writes it up at the week's end." % StaffNames.called("yard_master"), CHALK_FAINT, 12))
	for row: Dictionary in lines:
		var line := UiKit.wrapped(str(row["line"]), CHALK, 12)
		line.name = "Log_%s" % row["id"]
		_board_lines.add_child(line)


## The board's lines, for tests.
func log_texts() -> Array[String]:
	var out: Array[String] = []
	for node: Node in _board_lines.get_children():
		if node is Label:
			out.append((node as Label).text)
	return out
