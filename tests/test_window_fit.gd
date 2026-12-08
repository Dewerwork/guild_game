extends GutTest
## The window's size on start (WIN-3): the largest listed size that fits the
## usable screen once the title bar and borders are taken off, or the largest
## 16:9 size that fits.

const WindowFit := preload("res://ui/window_fit.gd")

const FRAMES: Array[Vector2i] = [Vector2i.ZERO, Vector2i(16, 48)]


func _check(usable: Vector2i, frame: Vector2i, screen: Vector2i = Vector2i.ZERO) -> Vector2i:
	var size := WindowFit.choose(usable, frame, screen)
	assert_true(size.x + frame.x <= usable.x and size.y + frame.y <= usable.y,
		"%s fits %s with a frame of %s" % [size, usable, frame])
	if size != WindowFit.TALL:
		assert_eq(size.x * 9, size.y * 16, "%s is 16:9" % size)
	assert_true(size.x >= 480 and size.y >= 270, "never smaller than 480 by 270")
	return size


func test_every_usable_size_gets_a_window_that_fits_and_keeps_its_shape() -> void:
	for usable: Vector2i in [Vector2i(3840, 2100), Vector2i(2560, 1400), Vector2i(1920, 1040), Vector2i(1366, 728),
			Vector2i(1280, 680), Vector2i(1024, 728)]:
		for frame: Vector2i in FRAMES:
			_check(usable, frame)


func test_the_largest_listed_size_that_fits_is_chosen() -> void:
	assert_eq(_check(Vector2i(3840, 2100), Vector2i(16, 48)), Vector2i(2560, 1440))
	assert_eq(_check(Vector2i(2560, 1400), Vector2i(16, 48)), Vector2i(1920, 1080))
	assert_eq(_check(Vector2i(1920, 1040), Vector2i(16, 48)), Vector2i(1280, 720))
	assert_eq(_check(Vector2i(1940, 1200), Vector2i(16, 48)), Vector2i(1920, 1080))
	assert_eq(_check(Vector2i(3840, 2160), Vector2i.ZERO), Vector2i(3840, 2160))


func test_1920_by_1200_is_offered_only_on_a_16_by_10_screen() -> void:
	assert_eq(_check(Vector2i(1920, 1200), Vector2i.ZERO, Vector2i(1920, 1200)), Vector2i(1920, 1200))
	assert_eq(_check(Vector2i(2560, 1560), Vector2i(16, 48), Vector2i(2560, 1600)), Vector2i(1920, 1200))
	assert_eq(_check(Vector2i(1940, 1260), Vector2i(16, 48), Vector2i(2560, 1440)), Vector2i(1920, 1080), "not on 16:9")
	assert_eq(_check(Vector2i(1940, 1160), Vector2i(16, 48), Vector2i(1920, 1200)), Vector2i(1920, 1080), "the taskbar leaves no room for the tall one")


func test_a_laptop_too_short_for_720_gets_the_largest_16_by_9_that_fits() -> void:
	# The common failure: 768 tall, less the taskbar and the title bar.
	assert_eq(_check(Vector2i(1366, 728), Vector2i(16, 48)), Vector2i(1200, 675))
	assert_eq(_check(Vector2i(1280, 680), Vector2i(16, 48)), Vector2i(1120, 630))
	assert_eq(_check(Vector2i(1024, 728), Vector2i(16, 48)), Vector2i(1008, 567))


func test_a_tiny_screen_still_gets_the_smallest_window() -> void:
	assert_eq(WindowFit.choose(Vector2i(400, 200), Vector2i.ZERO), Vector2i(480, 270))


func test_the_window_can_be_resized_and_keeps_its_picture() -> void:
	assert_true(bool(ProjectSettings.get_setting("display/window/size/resizable")), "resizable")
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_width")), 1920)
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_height")), 1080)
	assert_eq(str(ProjectSettings.get_setting("display/window/stretch/mode")), "canvas_items")
	assert_eq(str(ProjectSettings.get_setting("display/window/stretch/aspect")), "expand")
	assert_eq(WindowFit.MIN_SIZE, Vector2i(1280, 720))
