extends GutTest
## The picture (WIN-1 to WIN-4): a 1920 by 1080 stage, taller above on a
## 16:10 screen and wider either side on 21:9, and every view laid out
## inside what the window shows with nothing to click at its very edge.

const Picture := preload("res://ui/picture.gd")
const MainScene := preload("res://ui/main.tscn")

## Nothing clickable is nearer the edge of what shows than this.
const EDGE := 16.0


func test_the_stage_is_1920_by_1080_at_three_pixels_to_one() -> void:
	assert_eq(Picture.BASE, Vector2(1920, 1080))
	assert_eq(Vector2(Picture.GRID) * 3.0, Picture.BASE)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1920)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1080)


func test_at_16_by_9_the_window_shows_the_stage() -> void:
	assert_eq(Picture.visible_rect_for(Vector2(1920, 1080)), Rect2(0, 0, 1920, 1080))
	assert_eq(Picture.stage_origin(Vector2(1920, 1080)), Vector2.ZERO)


func test_at_16_by_10_the_extra_is_above() -> void:
	assert_eq(Picture.visible_rect_for(Vector2(1920, 1200)), Rect2(0, -120, 1920, 1200))
	assert_eq(Picture.stage_origin(Vector2(1920, 1200)), Vector2(0, 120), "the stage sits at the bottom")
	assert_true(Picture.EXTRA_TOP >= 120.0, "the art above reaches that far")


func test_at_21_by_9_the_extra_is_either_side() -> void:
	assert_eq(Picture.visible_rect_for(Vector2(2560, 1080)), Rect2(-320, 0, 2560, 1080))
	assert_eq(Picture.stage_origin(Vector2(2560, 1080)), Vector2(320, 0), "the stage sits in the middle")


func test_a_window_smaller_than_the_stage_still_shows_all_of_it() -> void:
	assert_eq(Picture.visible_rect_for(Vector2(1280, 720)), Rect2(0, 0, 1920, 1080))
	assert_eq(Picture.shown_size(null), Picture.BASE)


func _main_in(size: Vector2i) -> Node:
	var port := SubViewport.new()
	port.size = size
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(port)
	var main: Node = MainScene.instantiate()
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	port.add_child(main)
	return main


## Everything on show that takes a click: buttons, and controls that stop
## the mouse and have a pointing hand.
func _clickable(root: Node, out: Array[Control]) -> void:
	for child: Node in root.get_children():
		var control := child as Control
		if control != null:
			if not control.visible:
				continue
			var takes := control is BaseButton and not (control as BaseButton).disabled
			takes = takes or (control.mouse_filter == Control.MOUSE_FILTER_STOP
				and control.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
			if takes and control.size.x > 0.0 and control.size.y > 0.0:
				out.append(control)
		_clickable(child, out)


func _check_views(size: Vector2i) -> void:
	var main := _main_in(size)
	await wait_process_frames(3)
	var shown := Rect2(Vector2.ZERO, Vector2(size))
	assert_eq(main.position, Picture.stage_origin(Vector2(size)), "the stage is placed for %s" % size)
	assert_eq(main.size, Picture.BASE)
	var ids: Array = main.view_manager._views.keys()
	assert_gt(ids.size(), 8, "the hall, the desk, the board, the shelf, the hallway and the rooms")
	for id: String in ids:
		if id == "talk":
			continue
		await main.view_manager.go(id)
		await wait_process_frames(2)
		if main.view_manager.current() == "talk":
			# A scene of someone's story was waiting in the room: hear it out later.
			main._put_aside()
			await wait_process_frames(2)
			await main.view_manager.go(id)
			await wait_process_frames(2)
		var view: Control = main.view_manager.view_of(id)
		assert_true(view.visible, "%s shows (now in %s)" % [id, main.view_manager.current()])
		var found: Array[Control] = []
		_clickable(view, found)
		for control: Control in found:
			var rect := control.get_global_rect()
			if not shown.intersects(rect):
				continue
			assert_true(shown.grow(-EDGE).grow(0.5).encloses(rect),
				"%s at %s: %s is %s, inside %s less %d" % [id, size, main.get_path_to(control), rect, shown, EDGE])
	main.get_parent().remove_child(main)
	main.queue_free()


func test_every_view_lies_inside_the_window_at_1920_by_1080() -> void:
	await _check_views(Vector2i(1920, 1080))


func test_every_view_lies_inside_the_window_at_1920_by_1200() -> void:
	await _check_views(Vector2i(1920, 1200))


func test_the_fixed_things_lie_inside_the_window() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1920, 1200)]:
		var main := _main_in(size)
		await wait_process_frames(3)
		var shown := Rect2(Vector2.ZERO, Vector2(size))
		for control: Control in [main.stamp_rack, main.message]:
			if control != null and control.visible:
				assert_true(shown.encloses(control.get_global_rect()), "%s at %s" % [control.name, size])
