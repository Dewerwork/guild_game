extends Control
## A dialog that opens over the main screen: a sheet of paper laid over the
## desk. It dims the screen behind it and blocks clicks there until it closes.
##
## Every sheet has the same shape (SCL-5, D10):
## - a fixed `head` at the top, where add_heading() puts its heading;
## - a scrolling middle, `body`, as tall as its content up to what leaves the
##   whole sheet at most MAX_HEIGHT; subclasses fill it;
## - a fixed `foot`, where add_buttons() puts its row, and where error lines
##   and totals go, so they are always in reach.
## A dialog with two columns asks add_columns() for them in place of `body`:
## each column then scrolls on its own, and the middle fills the sheet's
## height. Never one scroll inside another (D15).

const UiKit := preload("res://ui/ui_kit.gd")
const PaperScroll := preload("res://ui/paper_scroll.gd")

## The strip along the bottom of the picture where the stamp rack lies (L3).
## Dialogs centre in the picture above it, so the rack is always in reach.
const FRONT_STRIP := 126.0
## No sheet is taller than this, leaving room above it and the front strip
## clear below it.
const MAX_HEIGHT := 900.0
const MARGIN_TOP := 27.0
const MARGIN_BOTTOM := 30.0
const GAP := 15

var panel: PanelContainer
## The tallest the whole sheet may be: MAX_HEIGHT, or less for a paper
## lying on the desk.
var max_height: float = MAX_HEIGHT
var head: VBoxContainer
## The scrolling middle, which holds `body`.
var middle: PaperScroll
var body: VBoxContainer
var foot: VBoxContainer
## The columns, while a dialog has them; null otherwise.
var columns: HBoxContainer

var _frame: VBoxContainer
var _dim: ColorRect
var _center: CenterContainer
var _column_parts: Array[Control] = []
var _fitting: bool = false
## Whether the columns take all the height the sheet allows.
var _fill: bool = true
## Where each scrolling part was, kept across a redraw of an open sheet.
var _kept: Array[int] = []


func _init(width: float = 620.0) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0.06, 0.035, 0.02, 0.66)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.offset_bottom = -FRONT_STRIP
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)

	panel = PanelContainer.new()
	var sheet := UiKit.paper_style(0, Color(0.949, 0.910, 0.816))
	sheet.content_margin_left = 39
	sheet.content_margin_right = 39
	sheet.content_margin_top = MARGIN_TOP
	sheet.content_margin_bottom = MARGIN_BOTTOM
	sheet.set_border_width_all(2)
	sheet.border_color = Color(0.55, 0.47, 0.33)
	sheet.shadow_color = Color(0, 0, 0, 0.5)
	sheet.shadow_size = 14
	sheet.shadow_offset = Vector2(3, 6)
	panel.add_theme_stylebox_override("panel", sheet)
	panel.custom_minimum_size = Vector2(UiKit.px(width), 0)
	_center.add_child(panel)

	_frame = UiKit.vbox(GAP)
	panel.add_child(_frame)
	head = UiKit.vbox(GAP)
	head.name = "Head"
	_frame.add_child(head)
	middle = PaperScroll.new(GAP)
	middle.name = "Middle"
	body = middle.list
	_frame.add_child(middle)
	foot = UiKit.vbox(8)
	foot.name = "Foot"
	_frame.add_child(foot)
	for part: Control in [head, body, foot]:
		part.minimum_size_changed.connect(_queue_fit)
	# The head and the foot show whenever they hold anything, at once, so what
	# is put in them can be pressed straight away.
	for part: Control in [head, foot]:
		part.visible = false
		part.child_entered_tree.connect(func(_child: Node) -> void: part.visible = true)
	_queue_fit()


func open() -> void:
	var was_open := visible
	visible = true
	_queue_fit()
	if was_open:
		_restore_places()
	else:
		middle.restore_place(0)


func close() -> void:
	visible = false
	clear_sheet()


## Empties the head, the middle and the foot, and drops any columns. On a
## sheet that is open, the scroll places are kept for when it is filled again.
func clear_sheet() -> void:
	_kept.clear()
	if visible:
		for scroll: PaperScroll in _scrolls():
			_kept.append(scroll.keep_place())
	UiKit.clear(head)
	UiKit.clear(body)
	UiKit.clear(foot)
	head.visible = false
	foot.visible = false
	if columns != null:
		_frame.remove_child(columns)
		columns.queue_free()
		columns = null
		_column_parts.clear()
	middle.visible = true
	_queue_fit()


## A heading with a ruled line under it, as on a printed form, in the head.
func add_heading(text: String) -> Label:
	var heading := UiKit.heading(text)
	heading.add_theme_font_size_override("font_size", UiKit.fs(26))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(heading)
	head.add_child(heading_rule())
	return heading


## The ruled line under a heading.
static func heading_rule() -> Control:
	var line := UiKit.rule()
	line.color = Color(UiKit.INK, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	return line


## A row of buttons along the bottom, pushed to the right, in the foot.
func add_buttons(buttons: Array[Button]) -> HBoxContainer:
	var row := UiKit.hbox(10)
	row.name = "Buttons"
	row.add_child(UiKit.spacer())
	for button: Button in buttons:
		row.add_child(button)
	foot.add_child(row)
	return row


## Columns side by side in place of `body`. Each spec is {"ratio": stretch
## ratio, "min_width": pixels, "scroll": bool}. A column that scrolls is a
## scrolling area whose list is returned; one that does not is a plain
## column, for content with a scroll of its own (such as a conversation's
## transcript). With `fill`, the columns take all the height the sheet
## allows; without, the height of the tallest content, up to that. Returns
## each column's container.
func add_columns(specs: Array, fill: bool = true) -> Array[VBoxContainer]:
	middle.visible = false
	_fill = fill
	columns = UiKit.hbox(14)
	columns.name = "Columns"
	_frame.add_child(columns)
	_frame.move_child(columns, middle.get_index() + 1)
	var out: Array[VBoxContainer] = []
	var kept_index := 1
	for spec: Dictionary in specs:
		var part: Control
		var content: VBoxContainer
		if bool(spec.get("scroll", true)):
			var scroll := PaperScroll.new(int(spec.get("separation", 8)))
			if visible and kept_index < _kept.size():
				scroll.restore_place(_kept[kept_index])
			kept_index += 1
			part = scroll
			content = scroll.list
		else:
			content = UiKit.vbox(int(spec.get("separation", 8)))
			part = content
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_vertical = Control.SIZE_EXPAND_FILL
		part.size_flags_stretch_ratio = float(spec.get("ratio", 1.0))
		part.custom_minimum_size.x = float(spec.get("min_width", 0.0))
		columns.add_child(part)
		_column_parts.append(part)
		out.append(content)
		content.minimum_size_changed.connect(_queue_fit)
	_queue_fit()
	return out


## The height the middle may take: what is left of max_height once the head,
## the foot and the margins have theirs.
func middle_limit() -> float:
	var used := MARGIN_TOP + MARGIN_BOTTOM
	for part: Control in [head, foot]:
		if part.visible:
			used += part.get_combined_minimum_size().y + GAP
	return maxf(max_height - used, 60.0)


func _queue_fit() -> void:
	if _fitting:
		return
	_fitting = true
	_fit.call_deferred()


## Sizes the middle: a plain sheet takes its content's height up to the
## limit; columns fill the limit.
func _fit() -> void:
	_fitting = false
	var limit := middle_limit()
	if columns != null:
		var height := limit
		if not _fill:
			height = 0.0
			for part: Control in _column_parts:
				var natural := (part as PaperScroll).list.get_combined_minimum_size().y if part is PaperScroll \
					else part.get_minimum_size().y
				height = maxf(height, natural)
			height = minf(height, limit)
		for part: Control in _column_parts:
			part.custom_minimum_size.y = height
		columns.custom_minimum_size.y = height
		middle.custom_minimum_size.y = 0
	else:
		middle.fit_to_content(limit)


## Every scrolling area on the sheet, middle first: kept across a redraw.
func _scrolls() -> Array[PaperScroll]:
	var out: Array[PaperScroll] = [middle]
	for part: Control in _column_parts:
		if part is PaperScroll:
			out.append(part)
	return out


func _restore_places() -> void:
	if not _kept.is_empty():
		middle.restore_place(_kept[0])
