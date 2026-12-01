extends PanelContainer
## A faint box on a paper where a stamp is expected (STP-3). The paper says
## which stamps the box takes (the guild seal, the rank stamps F to S, or the
## drawer's Missing and Deceased) and what a press does.
##
## A box can stand for the whole paper: with `area` set, a press anywhere on
## that control counts, though the box is still drawn where the stamp goes.
## A paper with two seal actions has two boxes of its own, and a press counts
## for the box it lands in (L3-4).
##
## A box that is not ready says why in its own words, and a press on it does
## nothing. The held stamp (stamp_hand.gd) finds boxes by the group they
## join.

signal pressed_with(stamp: String, at: Vector2)

const UiKit := preload("res://ui/ui_kit.gd")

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

var _caption: Label


## `node_name` keeps the name of the button the box replaces (L1-14).
func _init(node_name: String, takes: Array, words: String, faint: bool = true) -> void:
	name = node_name
	stamps.assign(takes)
	caption = words
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.18) if faint else Color(0, 0, 0, 0)
	box.border_color = Color(UiKit.STAMP_RED, 0.4)
	box.set_border_width_all(2 if faint else 0)
	box.set_corner_radius_all(4)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	add_theme_stylebox_override("panel", box)
	custom_minimum_size = Vector2(120, 40)
	_caption = UiKit.wrapped(words, Color(UiKit.STAMP_RED, 0.65), UiKit.SMALL_SIZE)
	_caption.name = "BoxCaption"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)


## Says whether a press will do anything now, and why not.
func set_ready(on: bool, reason: String = "") -> void:
	can_press = on
	why = reason
	_caption.text = caption if on or reason.is_empty() else reason
	_caption.add_theme_color_override("font_color", Color(UiKit.STAMP_RED, 0.65) if on else UiKit.INK_FAINT)
	modulate.a = 1.0 if on else 0.7


func takes(stamp: String) -> bool:
	return stamps.has(stamp)


## Where a press counts for this box, on screen.
func hit_rect() -> Rect2:
	return area.get_global_rect() if area != null and is_instance_valid(area) else get_global_rect()


## A stamp pressed at `at` (on screen). Returns whether anything happened.
func press(stamp: String, at: Vector2) -> bool:
	if not can_press or not takes(stamp):
		return false
	pressed_with.emit(stamp, at)
	return true


## The box's middle, on screen: where a fast-path press lands.
func centre() -> Vector2:
	return get_global_rect().get_center()


## Every rank stamp, for a box that takes them.
static func rank_stamps() -> Array[String]:
	var out: Array[String] = []
	out.assign(RANKS)
	return out
