extends Container
## Part of a lasting paper (a file, a tracking book row) with the stamp marks
## pressed on it (L3). Its content fills it; the marks sit where they were
## pressed, over the content, and scroll with it. They are kept in the layout
## record and drawn again when the paper is opened.

const StampMark := preload("res://ui/stamp_mark.gd")

const MARK_GROUP := "stamp_marks"
## A mark's size on a lasting paper.
const MARK_SIZE := 26


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for child: Node in get_children():
			var control := child as Control
			if control != null and not control.is_in_group(MARK_GROUP):
				fit_child_in_rect(control, Rect2(Vector2.ZERO, size))


func _get_minimum_size() -> Vector2:
	var out := Vector2.ZERO
	for child: Node in get_children():
		var control := child as Control
		if control != null and control.visible and not control.is_in_group(MARK_GROUP):
			out = out.max(control.get_combined_minimum_size())
	return out


## Draws the marks kept for this paper: each {stamp, x, y, tilt}.
func show_marks(marks: Array) -> void:
	for child: Node in get_children():
		if child.is_in_group(MARK_GROUP):
			child.queue_free()
	for mark: Dictionary in marks:
		add_mark(str(mark["stamp"]), Vector2(float(mark["x"]), float(mark["y"])), float(mark.get("tilt", -8.0)))


## Puts a mark on the paper at a point in its own pixels, kept inside it.
func add_mark(word: String, at: Vector2, tilt: float) -> Control:
	var mark := StampMark.new(word, MARK_SIZE)
	mark.add_to_group(MARK_GROUP)
	mark.name = "Mark_%s" % word.replace(" ", "_")
	add_child(mark)
	var inside := Vector2(clampf(at.x, 20.0, maxf(20.0, size.x - 20.0)), clampf(at.y, 14.0, maxf(14.0, size.y - 14.0)))
	mark.place(inside, tilt)
	return mark


## The marks on the paper.
func marks() -> Array[Control]:
	var out: Array[Control] = []
	for child: Node in get_children():
		if child.is_in_group(MARK_GROUP) and not child.is_queued_for_deletion():
			out.append(child as Control)
	return out
