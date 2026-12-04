extends RefCounted
## The window's size on the screen (WIN-1 to WIN-4). The picture is always
## laid out at 1920 by 1080 and scaled to the window; a window of another
## shape shows more of the scene (picture.gd), so only the window's own size
## is chosen here.

## The sizes to open at, largest first.
const SIZES: Array[Vector2i] = [Vector2i(3840, 2160), Vector2i(2560, 1440), Vector2i(1920, 1200), Vector2i(1920, 1080),
	Vector2i(1280, 720)]
## The one size that is not 16:9: offered only on a 16:10 screen.
const TALL := Vector2i(1920, 1200)
## Never smaller than this, even on a screen too small for it.
const SMALLEST := Vector2i(480, 270)
## The smallest the window can be dragged to.
const MIN_SIZE := Vector2i(1280, 720)
## The title bar and borders, when the platform reports none.
const DEFAULT_FRAME := Vector2i(16, 48)


## The window size to open at: the largest of SIZES that fits inside `usable`
## once `frame` (title bar and borders) is taken off. If none fits, the largest
## 16:9 size that does, down to nothing smaller than 480 by 270. `screen` is
## the whole screen's size: 1920 by 1200 is offered only when it is 16:10.
static func choose(usable: Vector2i, frame: Vector2i, screen: Vector2i = Vector2i.ZERO) -> Vector2i:
	var room := usable - frame
	var tall_screen := screen.y > 0 and absf(float(screen.x) / float(screen.y) - 1.6) < 0.02
	for size: Vector2i in SIZES:
		if size == TALL and not tall_screen:
			continue
		if size.x <= room.x and size.y <= room.y:
			return size
	var step := maxi(mini(floori(room.x / 16.0), floori(room.y / 9.0)), SMALLEST.x / 16)
	return Vector2i(16 * step, 9 * step)


## True if a saved window size, with its frame, still fits the usable part of
## one of the screens now connected. A size saved on a bigger screen is not.
static func saved_fits(saved: Vector2i, usable_rects: Array[Rect2i], frame: Vector2i) -> bool:
	if saved.x < MIN_SIZE.x or saved.y < MIN_SIZE.y:
		return false
	for usable: Rect2i in usable_rects:
		if saved.x + frame.x <= usable.size.x and saved.y + frame.y <= usable.size.y:
			return true
	return false


## The usable part of every connected screen, which leaves out the taskbar.
static func usable_rects() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for screen: int in range(DisplayServer.get_screen_count()):
		out.append(DisplayServer.screen_get_usable_rect(screen))
	return out


## The window's title bar and borders: its size with decorations less its
## client size, or DEFAULT_FRAME when the platform reports nothing.
static func frame_of(window: Window) -> Vector2i:
	var frame := DisplayServer.window_get_size_with_decorations(window.get_window_id()) - window.size
	if frame.x <= 0 and frame.y <= 0:
		return DEFAULT_FRAME
	return frame


## Opens the window at a saved size if it still fits a screen, or at the size
## choose() picks for the window's own screen, centred in its usable part.
## Works in the pixels DisplayServer reports, so display scaling needs no
## special case.
static func open(window: Window, saved_size: Vector2i, saved_position: Vector2i, fullscreen: bool) -> void:
	window.min_size = MIN_SIZE
	var frame := frame_of(window)
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	if saved_size != Vector2i.ZERO and saved_fits(saved_size, usable_rects(), frame):
		window.size = saved_size
		window.position = saved_position
		var on_a_screen := false
		for rect: Rect2i in usable_rects():
			if rect.has_point(saved_position):
				on_a_screen = true
		if not on_a_screen:
			window.position = usable.position + (usable.size - saved_size) / 2
	else:
		var size := choose(usable.size, frame, DisplayServer.screen_get_size(window.current_screen))
		window.size = size
		window.position = usable.position + (usable.size - size - frame) / 2 + Vector2i(frame.x / 2, frame.y - frame.x / 2)
	if fullscreen:
		window.mode = Window.MODE_FULLSCREEN


## The window/whole_scale setting: the picture is scaled by whole numbers
## only, with bars round it, for even pixels on a 2560 by 1440 screen.
static func set_whole_scale(window: Window, on: bool) -> void:
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if on else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
