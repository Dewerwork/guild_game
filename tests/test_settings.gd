extends GutTest
## The settings file (WIN-4): kept between runs, never touched by tests or
## tools, and a saved window too big for the screen is ignored.

const Settings := preload("res://ui/settings.gd")
const WindowFit := preload("res://ui/window_fit.gd")

var _path: String


func before_each() -> void:
	_path = "user://test_settings_%d.cfg" % Time.get_ticks_usec()


func after_each() -> void:
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func test_settings_are_saved_and_loaded_again() -> void:
	var saved := Settings.new(_path)
	saved.set_value("window/size", Vector2i(1920, 1080))
	saved.set_value("window/position", Vector2i(40, 30))
	saved.set_value("window/fullscreen", true)
	saved.set_value("views/skip_moves", true)
	var loaded := Settings.new(_path)
	assert_eq(loaded.get_value("window/size"), Vector2i(1920, 1080))
	assert_eq(loaded.get_value("window/position"), Vector2i(40, 30))
	assert_eq(loaded.get_value("window/fullscreen"), true)
	assert_eq(loaded.get_value("views/skip_moves"), true)
	assert_eq(loaded.get_value("window/nothing", 7), 7, "a missing key gives the default")


func test_settings_with_no_path_never_touch_the_disk() -> void:
	var memory := Settings.new("")
	memory.set_value("window/size", Vector2i(1280, 720))
	assert_eq(memory.get_value("window/size"), Vector2i(1280, 720))
	assert_false(FileAccess.file_exists(_path))


func test_a_saved_size_too_big_for_the_screen_is_ignored() -> void:
	var screens: Array[Rect2i] = [Rect2i(0, 0, 1440, 860)]
	var frame := Vector2i(16, 48)
	assert_false(WindowFit.saved_fits(Vector2i(1920, 1080), screens, frame), "saved on a bigger screen")
	assert_true(WindowFit.saved_fits(Vector2i(1280, 720), screens, frame))
	assert_true(WindowFit.saved_fits(Vector2i(1400, 800), screens, frame), "any size between that still fits")
	# The window is never smaller than 1280 by 720 now (the stage is 1920 by 1080).
	assert_eq(WindowFit.MIN_SIZE, Vector2i(1280, 720))
	assert_false(WindowFit.saved_fits(Vector2i(1200, 675), screens, frame), "smaller than the window may be dragged")
	assert_false(WindowFit.saved_fits(Vector2i(800, 450), screens, frame), "smaller than the window may be dragged")
	var two: Array[Rect2i] = [Rect2i(0, 0, 1440, 860), Rect2i(1440, 0, 2560, 1400)]
	assert_true(WindowFit.saved_fits(Vector2i(1920, 1080), two, frame), "it fits the second screen")
