extends PanelContainer
## The quest board: posted quests with the player's own rating.

signal dispatch_requested(quest_id: String)

const UiKit := preload("res://ui/ui_kit.gd")

var _heading: Label
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(8)
	add_child(column)
	_heading = UiKit.heading("Quest board")
	column.add_child(_heading)
	_scroll = UiKit.scroll_list(8)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	var posted: Array = view["board"]
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["month_over"]
	_heading.text = "Quest board (%d)" % posted.size()
	UiKit.clear(_list)
	for slip: Dictionary in posted:
		_list.add_child(_board_card(slip, view, can_stamp))
	if posted.is_empty():
		_list.add_child(UiKit.wrapped("Nothing is posted. See a client at the front desk and post their quest.", UiKit.TEXT_FAINT))


func _board_card(slip: Dictionary, view: Dictionary, can_stamp: bool) -> Control:
	var quest_id := str(slip["id"])
	var card := UiKit.paper(10)
	var column := UiKit.vbox(5)
	card.add_child(column)

	var title_row := UiKit.hbox(8)
	column.add_child(title_row)
	title_row.add_child(UiKit.wrapped(str(slip["title"]), UiKit.INK, UiKit.TITLE_SIZE))
	title_row.add_child(UiKit.label("Rated %s" % slip["rating"], UiKit.INK, UiKit.TITLE_SIZE))

	for line: String in UiKit.slip_facts(slip, int(view["day"])):
		column.add_child(UiKit.wrapped(line, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for line: String in UiKit.note_lines(slip["notes"]):
		column.add_child(UiKit.wrapped(line, UiKit.INK, UiKit.SMALL_SIZE))
	var truth := UiKit.known_truth(slip)
	if not truth.is_empty():
		column.add_child(UiKit.wrapped(truth, UiKit.INK_WARN, UiKit.SMALL_SIZE))
	if int(slip["attempts"]) > 0:
		column.add_child(UiKit.label("Sent out %d time%s before." % [
			slip["attempts"], "" if int(slip["attempts"]) == 1 else "s"], UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var dispatch := UiKit.button("Dispatch", "Dispatch_%s" % quest_id)
	dispatch.disabled = not can_stamp
	dispatch.size_flags_horizontal = Control.SIZE_SHRINK_END
	dispatch.pressed.connect(func() -> void: dispatch_requested.emit(quest_id))
	column.add_child(dispatch)
	return card
