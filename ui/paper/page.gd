extends Control
## The pages of a paper (UXD-7). Blocks are its children; they fill a page
## top to bottom, and a block that does not fit starts the next page. A block
## is never split, except a paragraph added as flowing text, which breaks
## between lines. One page shows at a time (two, facing, for a book); the
## rest wait off the paper.
##
## Nothing here scrolls. A block taller than a whole page is scaled to fit
## and named in `overflowed`, which the fit test reads as a failure.

signal laid_out

## Blocks of this group break between lines across pages.
const FLOWS := "flows"
const PIECE := "piece_of"
## A marker with this meta starts a new page.
const NEW_PAGE := "new_page"
const KEEP_WITH_NEXT := "keep_with_next"
## Where blocks of other pages wait.
const AWAY := Vector2(-30000, 0)

## The room for blocks on one page.
var page_size: Vector2 = Vector2(456, 600):
	set(value):
		if not page_size.is_equal_approx(value):
			page_size = value
			queue_lay_out()
## How many pages show at once, side by side: 2 for a book.
var across: int = 1
## The space between facing pages.
var gutter: float = 0.0
## The space between blocks.
var gap: float = 9.0
## The page shown, from 0. For a book, the pair of pages.
var shown: int = 0:
	set(value):
		shown = value
		queue_lay_out()
## Blocks too tall for a page, by name.
var overflowed: Array[String] = []

var _pages: int = 1
var _queued: bool = false
var _laying: bool = false
## Which page each block lies on.
var _page_of: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	child_entered_tree.connect(_on_child_entered)
	child_exiting_tree.connect(func(_child: Node) -> void: queue_lay_out())
	set_process(false)


func _on_child_entered(child: Node) -> void:
	var block := child as Control
	if block == null or block.has_meta(PIECE):
		return
	if not block.minimum_size_changed.is_connected(queue_lay_out):
		block.minimum_size_changed.connect(queue_lay_out)
	if not block.visibility_changed.is_connected(queue_lay_out):
		block.visibility_changed.connect(queue_lay_out)
	queue_lay_out()


## How many pages (or pairs of pages, for a book) there are.
func page_count() -> int:
	return maxi(1, ceili(_pages / float(across)))


## The page a block lies on (the pair, for a book), or -1.
func page_of(block: Control) -> int:
	return int(_page_of.get(block.get_instance_id(), -across)) / across


## Asks for the blocks to be laid out again, on the next frame. Never in
## the same frame: a block's size settling must not chase its own tail.
func queue_lay_out() -> void:
	if _queued or _laying:
		return
	_queued = true
	set_process(true)


func _process(_delta: float) -> void:
	set_process(false)
	if _queued:
		lay_out()


## Puts every block on its page, and shows the page asked for.
func lay_out() -> void:
	if _laying:
		return
	_laying = true
	_queued = false
	overflowed.clear()
	_page_of.clear()
	for child: Node in get_children():
		if child.has_meta(PIECE):
			remove_child(child)
			child.queue_free()
	_unroll_tall()
	var page := 0
	var y := 0.0
	# [block, page, y, height]
	var placed: Array = []
	for child: Node in get_children():
		var block := child as Control
		if block == null or not block.visible or block.top_level:
			continue
		if block.has_meta(NEW_PAGE):
			if y > 0.0:
				page += 1
				y = 0.0
			block.position = AWAY
			continue
		block.scale = Vector2.ONE
		# A line of print wider than the page wraps rather than run off it.
		var print := block as Label
		if print != null and print.autowrap_mode == TextServer.AUTOWRAP_OFF and print.get_minimum_size().x > page_size.x + 0.5:
			print.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not is_equal_approx(block.size.x, page_size.x):
			block.size = Vector2(page_size.x, block.size.y)
		if block.is_in_group(FLOWS) and block is Label:
			var result := _flow_text(block as Label, page, y, placed)
			page = result[0]
			y = result[1]
			continue
		var height := block.get_combined_minimum_size().y
		if y > 0.0 and y + height > page_size.y + 0.5:
			page += 1
			y = 0.0
			# A heading left last on the page goes over with what it heads.
			if not placed.is_empty():
				var last: Array = placed.back()
				var head := last[0] as Control
				if head.has_meta(KEEP_WITH_NEXT) and int(last[1]) == page - 1 and float(last[2]) > 0.0 \
						and float(last[3]) + gap + height <= page_size.y + 0.5:
					last[1] = page
					last[2] = 0.0
					y = float(last[3]) + gap
		if height > page_size.y + 0.5:
			overflowed.append(str(block.name))
			var squeeze := page_size.y / height
			block.scale = Vector2(squeeze, squeeze)
			block.size = Vector2(page_size.x / squeeze, height)
			placed.append([block, page, y, page_size.y])
			y = page_size.y + gap
			continue
		block.size = Vector2(page_size.x, height)
		placed.append([block, page, y, height])
		y += height + gap
	_pages = page + 1
	shown = clampi(shown, 0, page_count() - 1)
	_queued = false
	for entry: Array in placed:
		var block := entry[0] as Control
		var on := int(entry[1])
		_page_of[block.get_instance_id()] = on
		var slot := on - shown * across
		if slot >= 0 and slot < across:
			block.position = Vector2(slot * (page_size.x + gutter), float(entry[2]))
		else:
			block.position = AWAY
	custom_minimum_size = Vector2(across * page_size.x + (across - 1) * gutter, page_size.y)
	_laying = false
	laid_out.emit()


## A column of parts taller than a page is unrolled: its parts become blocks
## of their own, in its place, so they can go over the page. The emptied
## column stays, hidden, under its name.
func _unroll_tall() -> void:
	for child: Node in get_children():
		var column := child as VBoxContainer
		if column == null or not column.visible or column.top_level or column.has_meta(NEW_PAGE) or column.get_child_count() < 2:
			continue
		if not is_equal_approx(column.size.x, page_size.x):
			column.size = Vector2(page_size.x, column.size.y)
		if column.get_combined_minimum_size().y <= page_size.y + 0.5:
			column.remove_meta("tall_since")
			continue
		# Wrapped print inside a column takes a frame to find its height:
		# only a column still too tall on a later frame is unrolled.
		var frame := Engine.get_process_frames()
		if not column.has_meta("tall_since"):
			column.set_meta("tall_since", frame)
			queue_lay_out.call_deferred()
			continue
		if int(column.get_meta("tall_since")) == frame:
			continue
		var at := column.get_index() + 1
		for part: Node in column.get_children():
			column.remove_child(part)
			add_child(part)
			move_child(part, at)
			at += 1
		column.visible = false


## A paragraph that may break across pages: the same text on each page it
## touches, each showing its own share of the lines.
func _flow_text(label: Label, page: int, y: float, placed: Array) -> Array:
	label.lines_skipped = 0
	label.max_lines_visible = -1
	var total := label.get_line_count()
	var line_height := float(label.get_line_height() + label.get_theme_constant("line_spacing"))
	var from := 0
	var piece := label
	while true:
		var room := int(floor((page_size.y - y + 0.5) / line_height))
		if room <= 0 and y > 0.0:
			page += 1
			y = 0.0
			continue
		var take := mini(maxi(room, 1), total - from)
		piece.lines_skipped = from
		piece.max_lines_visible = take if from + take < total or from > 0 else -1
		# The label's kept minimum is for the lines it showed before.
		piece.update_minimum_size()
		var height := take * line_height
		piece.size = Vector2(page_size.x, height)
		placed.append([piece, page, y, height])
		from += take
		y += height + gap
		if from >= total:
			break
		page += 1
		y = 0.0
		piece = label.duplicate(0) as Label
		piece.name = "%s_over_%d" % [label.name, from]
		piece.set_meta(PIECE, true)
		piece.remove_from_group(FLOWS)
		add_child(piece)
	return [page, y]
