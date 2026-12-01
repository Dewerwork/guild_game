extends ScrollContainer
## A scrolling area on paper (SCL-1 to SCL-6): never sideways, with a bar in
## the paper's own ink that shows only when there is more than fits.
##
## It answers to the mouse wheel, dragging the thumb and clicking the track,
## as any scroll area does; to Page Up and Page Down while the pointer is over
## it; and to the up and down arrows, too, when no text box has the focus. A
## small ink mark at the top or bottom edge says there is more that way.
##
## `list` is the VBoxContainer that holds the content. With `max_height` set,
## the area is as tall as its content up to that height, then scrolls.

## How far one press of an arrow key moves.
const LINE_STEP := 40.0
## The bar is at least this wide, so it is easy to grab.
const BAR_WIDTH := 12.0

var list: VBoxContainer
## Above 0: the area takes its content's height, up to this.
var max_height: float = 0.0

var _mark_top: TextureRect
var _mark_bottom: TextureRect
var _fitting: bool = false


func _init(separation: int = 6) -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_v_scroll_bar().custom_minimum_size = Vector2(BAR_WIDTH, 0)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", separation)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(list)
	list.minimum_size_changed.connect(_queue_fit)
	_mark_top = _edge_mark(true)
	_mark_bottom = _edge_mark(false)


## The small ink marks that say there is more above or below. They are drawn
## over the content, so they are set apart from the scrolled children.
func _edge_mark(top: bool) -> TextureRect:
	var image := Image.create(14, 6, false, Image.FORMAT_RGBA8)
	var ink := Color(0.157, 0.122, 0.090, 0.7)
	for y: int in range(6):
		var row := y if top else 5 - y
		for x: int in range(7 - row - 1, 7 + row + 1):
			if x >= 0 and x < 14 and row < 6:
				image.set_pixel(x, y, ink)
	var mark := TextureRect.new()
	mark.texture = ImageTexture.create_from_image(image)
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.top_level = true
	mark.visible = false
	mark.name = "MoreAbove" if top else "MoreBelow"
	add_child(mark, false, Node.INTERNAL_MODE_BACK)
	return mark


func _process(_delta: float) -> void:
	var bar := get_v_scroll_bar()
	var more := is_visible_in_tree() and bar.visible and bar.max_value > bar.page
	var above := more and scroll_vertical > 0
	var below := more and scroll_vertical < int(bar.max_value - bar.page) - 1
	var rect := get_global_rect()
	var centre := rect.position.x + (rect.size.x - BAR_WIDTH) / 2.0 - 7.0
	_mark_top.visible = above
	_mark_bottom.visible = below
	if above:
		_mark_top.global_position = Vector2(centre, rect.position.y + 1.0)
	if below:
		_mark_bottom.global_position = Vector2(centre, rect.end.y - 7.0)


## Takes the content's height, up to max_height.
func _queue_fit() -> void:
	if max_height <= 0.0 or _fitting:
		return
	_fitting = true
	_fit.call_deferred()


func _fit() -> void:
	_fitting = false
	if max_height > 0.0 and is_instance_valid(list):
		custom_minimum_size.y = minf(list.get_combined_minimum_size().y, max_height)


## Sizes the area to its content now, up to `limit`, and keeps it so.
func fit_to_content(limit: float) -> void:
	max_height = limit
	_fit()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not is_visible_in_tree():
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	if handle_key(key.keycode, viewport.gui_get_hovered_control(), viewport.gui_get_focus_owner()):
		viewport.set_input_as_handled()


## Scrolls for Page Up and Page Down when `hovered` is in this area, and for
## the arrows too when `focused` is not a text box. True if it scrolled.
func handle_key(keycode: int, hovered: Control, focused: Control) -> bool:
	if hovered == null or (hovered != self and not is_ancestor_of(hovered)):
		return false
	var typing := focused is TextEdit or focused is LineEdit
	var page := maxf(size.y - LINE_STEP, LINE_STEP)
	match keycode:
		KEY_PAGEUP:
			scroll_vertical -= int(page)
		KEY_PAGEDOWN:
			scroll_vertical += int(page)
		KEY_UP:
			if typing:
				return false
			scroll_vertical -= int(LINE_STEP)
		KEY_DOWN:
			if typing:
				return false
			scroll_vertical += int(LINE_STEP)
		_:
			return false
	return true


## Keeps the place while the content is rebuilt: call before clearing, and
## pass what it returns to restore_place() after.
func keep_place() -> int:
	return scroll_vertical


## Puts the area back where it was, once the new content is laid out.
func restore_place(at: int) -> void:
	set_deferred("scroll_vertical", at)
	if is_inside_tree():
		await get_tree().process_frame
		if is_instance_valid(self):
			scroll_vertical = at
