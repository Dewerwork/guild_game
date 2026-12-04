extends "res://ui/paper/paper.gd"
## The day book (DSK-2): what happened today, line by line, down the left
## page then the right; turn for more. The newest lines are at the end, so
## the book opens there.


func _init() -> void:
	super("ledger")
	name = "DayBookPaper"
	opens_at_end = true


## Opens the book on today's lines.
func open_book(view: Dictionary) -> void:
	show_view(view)
	open()


## Writes the book from the view: on opening, and again while it is open.
func show_view(view: Dictionary) -> void:
	clear()
	add_heading("Day book  ·  day %d" % int(view["day"]))
	var lines: Array = view["log"]
	if lines.is_empty():
		body.add_child(_line("Nothing yet today.", UiKit.INK_FAINT))
	for line: Variant in lines:
		body.add_child(_line(str(line), UiKit.INK))


## A line of the book, with the ruled line under it.
func _line(text: String, color: Color) -> Control:
	var holder := UiKit.vbox(2)
	holder.add_child(UiKit.wrapped(text, color, SMALL_PRINT))
	var ruled := rule()
	ruled.color = Color(0.53, 0.65, 0.78, 0.45)
	holder.add_child(ruled)
	return holder
