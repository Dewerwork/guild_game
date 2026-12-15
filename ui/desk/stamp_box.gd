extends PanelContainer
## A printed box on a paper where a stamp is expected (STP-3; UX-E5): faded
## brown, with a small printed label under it ("Guild seal", "Rank",
## "Missing"). The paper says which stamps the box takes (the guild seal,
## the rank stamps F to S, or the drawer's Missing and Deceased) and what a
## press does.
##
## A box can stand for the whole paper: with `area` set, a press anywhere on
## that control counts, though the box is still drawn where the stamp goes.
## A paper with two seal actions has two boxes of its own, and a press counts
## for the box it lands in (L3-4).
##
## Nothing is written inside the box. When it is not ready, the reason is
## printed faintly beside it, and a press on it does nothing. The held stamp
## (stamp_hand.gd) finds boxes by the group they join.

signal pressed_with(stamp: String, at: Vector2)

const UiKit := preload("res://ui/ui_kit.gd")
const StampMark := preload("res://ui/stamp_mark.gd")

const GROUP := "stamp_boxes"
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]

## The stamps this box takes: "seal", rank letters, "missing", "deceased".
var stamps: Array[String] = []
## Whether a press here does something now.
var can_press: bool = true
## The opposite, as a button would say it.
var disabled: bool:
	get:
		return not can_press
## Why not, when it is not ready.
var why: String = ""
## When set, a press anywhere on this control counts for the box.
var area: Control = null
## What the box says when it is ready, such as "Seal here to post".
var caption: String = ""
## The action a press here is stamped for, when it may spend one of the day's
## segments (dispatch puzzle K7): "dispatch". Empty for every other box.
var action: String = ""

## The box itself, where the mark lands.
const BOX := Vector2(96, 54)

var _caption: Label
var _why: Label
var _box: Control


## `node_name` keeps the name of the button the box replaces (L1-14).
## `words` is the label printed under the box.
func _init(node_name: String, takes: Array, words: String, _faint: bool = true) -> void:
	name = node_name
	stamps.assign(takes)
	caption = words
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var row := UiKit.hbox(9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var column := UiKit.vbox(0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	_box = Control.new()
	_box.name = "Box"
	_box.custom_minimum_size = BOX
	_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.draw.connect(func() -> void:
		_box.draw_rect(Rect2(Vector2(1, 1), BOX - Vector2(2, 2)), Color(UiKit.PRINT_FADED, 0.9 if can_press else 0.45), false, 2.0))
	column.add_child(_box)
	_caption = UiKit.label(words, UiKit.PRINT_FADED, 12)
	_caption.name = "BoxCaption"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_caption)
	_why = UiKit.wrapped("", Color(UiKit.INK_FAINT, 0.85), 12)
	_why.name = "BoxWhy"
	_why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_why.custom_minimum_size = Vector2(150, 0)
	_why.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_why.visible = false
	row.add_child(_why)


## Leaves a mark in the box: what was stamped here stays to be seen.
func show_mark(word: String) -> void:
	var old := _box.get_node_or_null("StampMark")
	if old != null:
		_box.remove_child(old)
		old.queue_free()
	if word.is_empty():
		return
	var mark := StampMark.new(word, 30)
	mark.set_meta("word", word)
	_box.add_child(mark)
	mark.place(BOX / 2.0, -8.0)
	# Measured again once it is on the page: before that it has no theme to
	# size its word by, and would sit off the box.
	if not mark.is_inside_tree():
		mark.ready.connect(func() -> void: mark.place.call_deferred(BOX / 2.0, -8.0))


## The word stamped in the box, or "".
func mark() -> String:
	return str(_box.get_node("StampMark").get_meta("word")) if _box.has_node("StampMark") else ""


## Says whether a press will do anything now, and why not.
func set_ready(on: bool, reason: String = "") -> void:
	can_press = on
	why = reason
	_why.text = "" if on else reason
	_why.visible = not _why.text.is_empty()
	_box.queue_redraw()


func takes(stamp: String) -> bool:
	return stamps.has(stamp)


## Where a press counts for this box, on screen.
## The box alone, without the paper that counts as a press on it.
func box_rect() -> Rect2:
	return _box.get_global_rect()


func hit_rect() -> Rect2:
	return area.get_global_rect() if area != null and is_instance_valid(area) else _box.get_global_rect()


## A stamp pressed at `at` (on screen). Returns whether anything happened.
func press(stamp: String, at: Vector2) -> bool:
	if not can_press or not takes(stamp):
		return false
	pressed_with.emit(stamp, at)
	return true


## The box's middle, on screen: where a fast-path press lands.
func centre() -> Vector2:
	return _box.get_global_rect().get_center()


## Every rank stamp, for a box that takes them.
static func rank_stamps() -> Array[String]:
	var out: Array[String] = []
	out.assign(RANKS)
	return out
