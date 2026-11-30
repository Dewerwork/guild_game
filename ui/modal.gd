extends Control
## A dialog that opens over the main screen: a sheet of paper laid over the
## desk. It dims the screen behind it and blocks clicks there until it closes.
## Subclasses fill `body`, heading first.

const UiKit := preload("res://ui/ui_kit.gd")

var panel: PanelContainer
var body: VBoxContainer


func _init(width: float = 620.0) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.035, 0.02, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = PanelContainer.new()
	var sheet := UiKit.paper_style(0, Color(0.949, 0.910, 0.816))
	sheet.content_margin_left = 26
	sheet.content_margin_right = 26
	sheet.content_margin_top = 18
	sheet.content_margin_bottom = 20
	sheet.set_border_width_all(2)
	sheet.border_color = Color(0.55, 0.47, 0.33)
	sheet.shadow_color = Color(0, 0, 0, 0.5)
	sheet.shadow_size = 14
	sheet.shadow_offset = Vector2(3, 6)
	panel.add_theme_stylebox_override("panel", sheet)
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)

	body = UiKit.vbox(10)
	panel.add_child(body)


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	UiKit.clear(body)


## A heading with a ruled line under it, as on a printed form.
func add_heading(text: String) -> Label:
	var heading := UiKit.heading(text)
	heading.add_theme_font_size_override("font_size", 26)
	body.add_child(heading)
	var line := UiKit.rule()
	line.color = Color(UiKit.INK, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	body.add_child(line)
	return heading


## A row of buttons along the bottom, pushed to the right.
func add_buttons(buttons: Array[Button]) -> HBoxContainer:
	var row := UiKit.hbox(10)
	row.add_child(UiKit.spacer())
	for button: Button in buttons:
		row.add_child(button)
	body.add_child(row)
	return row
