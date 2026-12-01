extends "res://ui/modal.gd"
## The day book, opened from the desk (DSK-2): what happened today, line by
## line, newest at the foot.


func _init() -> void:
	super(620.0)


## Opens the book on today's lines.
func open_book(view: Dictionary) -> void:
	show_view(view)
	open()
	_to_the_end.call_deferred()


## Writes the book from the view: on opening, and again while it is open.
func show_view(view: Dictionary) -> void:
	clear_sheet()
	add_heading("Day book  ·  day %d" % int(view["day"]))
	var lines: Array = view["log"]
	if lines.is_empty():
		body.add_child(_line("Nothing yet today.", UiKit.INK_FAINT))
	for line: Variant in lines:
		body.add_child(_line(str(line), UiKit.INK))
	var done := UiKit.button("Close", "CloseDayBook")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close)
	add_buttons([done])


func _line(text: String, color: Color) -> Control:
	var holder := PanelContainer.new()
	var ruled := StyleBoxFlat.new()
	ruled.bg_color = Color(0, 0, 0, 0)
	ruled.border_color = Color(0.53, 0.65, 0.78, 0.45)
	ruled.border_width_bottom = 1
	ruled.content_margin_top = 3
	ruled.content_margin_bottom = 3
	holder.add_theme_stylebox_override("panel", ruled)
	holder.add_child(UiKit.wrapped(text, color, 14))
	return holder


## The newest lines are at the foot, so the book opens there.
func _to_the_end() -> void:
	for i: int in range(2):
		await get_tree().process_frame
	middle.scroll_vertical = int(middle.get_v_scroll_bar().max_value)
