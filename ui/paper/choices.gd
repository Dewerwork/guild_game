extends HFlowContainer
## Options printed on a paper (UXD-7): the clerk rings one in ink. Clicking
## another moves the ring. A disabled option is printed faint and cannot be
## ringed. It stands where a drop-down list stood, and answers to the same
## calls a list did (add_item, select, selected, get_item_id), so the papers
## that used one read the same.

signal chosen(id: Variant)
## As a list's: the index of the option ringed.
signal item_selected(index: int)

const UiKit := preload("res://ui/ui_kit.gd")
const PaperArt := preload("res://ui/art/paper_art.gd")

## More options than this go onto the next page as a block of their own.
const LONG := 8

## The index of the option ringed, or -1.
var selected: int = -1
var disabled: bool = false:
	set(value):
		disabled = value
		_show()
## Above 0, an option wider than this is wrapped onto more lines.
var wrap_at: float = 0.0
var item_count: int:
	get:
		return _items.size()

## Each {"text", "id", "disabled", "meta", "button", "ring"}.
var _items: Array[Dictionary] = []


func _init(node_name: String = "") -> void:
	if not node_name.is_empty():
		name = node_name
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 0)


## Adds an option. `id` is what chosen() carries; without one, the text.
## `node_name` names the option for those who look for it.
func add_item(text: String, id: Variant = null, node_name: String = "") -> void:
	var index := _items.size()
	var button := Button.new()
	button.name = node_name if not node_name.is_empty() else "Choice_%d" % index
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.add_theme_font_override("font", UiKit.BODY_FONT)
	button.add_theme_font_size_override("font_size", UiKit.fs(13))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxEmpty.new()
		box.content_margin_left = 9
		box.content_margin_right = 9
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", UiKit.INK)
	button.add_theme_color_override("font_hover_color", UiKit.HAND_INK)
	button.add_theme_color_override("font_pressed_color", UiKit.HAND_INK)
	button.add_theme_color_override("font_disabled_color", Color(UiKit.PRINT_FADED, 0.6))
	var ring := TextureRect.new()
	ring.name = "Ring"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_SCALE
	ring.visible = false
	button.add_child(ring)
	if wrap_at > 0.0:
		var font: Font = UiKit.BODY_FONT
		var points := UiKit.fs(13)
		var room := wrap_at - 18.0
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
			# Measured from the words: a wrapped button asked for its height
			# before it has a width answers for one long line.
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size = Vector2(wrap_at,
				font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, points).y + 6.0)
	button.pressed.connect(func() -> void: choose(index))
	add_child(button)
	_items.append({"text": text, "id": id if id != null else text, "disabled": false, "meta": null, "button": button, "ring": ring})
	_show()


func clear() -> void:
	for item: Dictionary in _items:
		(item["button"] as Node).queue_free()
	_items.clear()
	selected = -1


## Rings an option as the clerk would, and says so.
func choose(index: int) -> void:
	if disabled or index < 0 or index >= _items.size() or bool(_items[index]["disabled"]):
		return
	select(index)
	chosen.emit(_items[index]["id"])
	item_selected.emit(index)


## Rings an option without saying so (as a list's select()).
func select(index: int) -> void:
	selected = index if index >= 0 and index < _items.size() else -1
	_show()


## Rings the option with this id, if there is one. Returns whether there was.
func select_id(id: Variant) -> bool:
	for i: int in range(_items.size()):
		if _items[i]["id"] == id:
			select(i)
			return true
	return false


func selected_id() -> Variant:
	return _items[selected]["id"] if selected >= 0 else null


func get_selected_id() -> int:
	return int(_items[selected]["id"]) if selected >= 0 and typeof(_items[selected]["id"]) == TYPE_INT else selected


func get_item_id(index: int) -> Variant:
	return _items[index]["id"]


func get_item_text(index: int) -> String:
	return str(_items[index]["text"])


func set_item_text(index: int, text: String) -> void:
	_items[index]["text"] = text
	(_items[index]["button"] as Button).text = text


func set_item_disabled(index: int, off: bool) -> void:
	_items[index]["disabled"] = off
	_show()


func is_item_disabled(index: int) -> bool:
	return bool(_items[index]["disabled"])


func set_item_metadata(index: int, meta: Variant) -> void:
	_items[index]["meta"] = meta


func get_item_metadata(index: int) -> Variant:
	return _items[index]["meta"]


func get_selected_metadata() -> Variant:
	return _items[selected]["meta"] if selected >= 0 else null


func set_item_tooltip(index: int, text: String) -> void:
	(_items[index]["button"] as Button).tooltip_text = text.left(40)


## Whether the list is long enough to go on a page of its own.
func is_long() -> bool:
	return _items.size() > LONG


func _show() -> void:
	for i: int in range(_items.size()):
		var button := _items[i]["button"] as Button
		var ring := _items[i]["ring"] as TextureRect
		button.disabled = disabled or bool(_items[i]["disabled"])
		ring.visible = i == selected
		# For the tutorial's marks: a line already ringed is not pointed at.
		button.set_meta("ringed", i == selected)
		if ring.visible:
			var area := button.get_combined_minimum_size()
			ring.texture = PaperArt.ring(maxi(24, int(area.x)), maxi(18, int(area.y)), UiKit.HAND_INK)
