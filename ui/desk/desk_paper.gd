extends "res://ui/modal.gd"
## A paper lying on the desk top (DSK-4, DSK-5), with the hall still in view
## above it: a posting form, a sign-up form, a debrief sheet, a bill of sale,
## or an adventurer's file. It keeps the sheet's fixed head, scrolling middle
## and fixed foot, but nothing is dimmed and the hall can still be clicked.
##
## A paper lies in the place it is given on the desk, at most MAX_WIDTH wide
## and LYING_HEIGHT tall. Tab, or a click on its top edge, lifts it to full
## height over the hall for reading, and puts it back (L2-3). Long papers are
## read with the scroll bar either way.
##
## Whoever lays the papers out (Main) gives each its place: the clear middle
## of the desk, or half of it when a file lies beside a form. Main also takes
## Tab, so a file and a form beside it lift together.

signal lifted_changed(lifted: bool)

const HallScene := preload("res://ui/hall_scene.gd")

const MAX_WIDTH := 1000.0
## Where a paper lies: over the lower hall, above the desk lip.
const LYING_TOP := 380.0
## Lying down, a paper runs from the desk's back edge to the front strip,
## where the stamp rack lies.
const LYING_HEIGHT := 474.0
## Lifted, it rises over the hall, still clear of the front strip.
const LIFTED_HEIGHT := 1080.0 - FRONT_STRIP - 30.0
## Where the desk top starts, and the gap kept from its edges.
const DESK_TOP := HallScene.HEIGHT
const EDGE := 15.0
## A click this close to the paper's top edge lifts it or puts it down.
const GRIP := 21.0

## Whether the paper is lifted over the hall.
var lifted: bool = false
## The width the paper asks for, before the place it is given narrows it.
var wanted_width: float = 620.0
## The part of the picture the paper may use, lying down.
var place: Rect2 = Rect2(210, LYING_TOP, 1500, LYING_HEIGHT)


func _init(width: float = 620.0) -> void:
	super(minf(width, MAX_WIDTH))
	wanted_width = UiKit.px(minf(width, MAX_WIDTH))
	name = "DeskPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.visible = false
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.remove_child(panel)
	_center.visible = false
	add_child(panel)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_panel_input)
	panel.tooltip_text = ""
	max_height = LYING_HEIGHT
	panel.resized.connect(_place_panel)


## Gives the paper its place on the desk, lying down. A paper given half the
## desk keeps narrower margins.
func set_place(rect: Rect2) -> void:
	place = rect
	panel.custom_minimum_size.x = minf(wanted_width, rect.size.x)
	var sheet := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sheet != null:
		var margin := 21.0 if rect.size.x < 900.0 else 39.0
		sheet.content_margin_left = margin
		sheet.content_margin_right = margin
	_queue_fit()
	_place_panel()


## Lifts the paper to full height over the hall, or puts it back down.
func lift(on: bool) -> void:
	if lifted == on:
		return
	lifted = on
	max_height = LIFTED_HEIGHT if on else LYING_HEIGHT
	_queue_fit()
	_place_panel.call_deferred()
	lifted_changed.emit(on)


func close() -> void:
	lifted = false
	max_height = LYING_HEIGHT
	super()


func _fit() -> void:
	super()
	panel.reset_size()
	_place_panel()


## Lying down, the paper sits at the top of its place on the desk, centred
## across it; lifted, it rises to 20 pixels from the top of the picture.
func _place_panel() -> void:
	var paper_size := panel.get_combined_minimum_size()
	var x := place.position.x + maxf(0.0, (place.size.x - paper_size.x) / 2.0)
	var y := 30.0 if lifted else place.position.y
	panel.position = Vector2(roundf(x), roundf(y))
	panel.size = paper_size


## A click on the top edge lifts the paper or puts it down.
func _on_panel_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and click.position.y < GRIP:
		lift(not lifted)
		get_viewport().set_input_as_handled()
