extends Control
## A dialog that opens over the main screen. It dims the screen behind it and
## blocks clicks there until it closes. Subclasses fill `body`.

const UiKit := preload("res://ui/ui_kit.gd")

var panel: PanelContainer
var body: VBoxContainer


func _init(width: float = 620.0) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = UiKit.panel(UiKit.PANEL, UiKit.PANEL_BORDER, 14)
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)

	body = UiKit.vbox(10)
	panel.add_child(body)


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	UiKit.clear(body)
