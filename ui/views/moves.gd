extends RefCounted
## The moves between views (SCR-1 to SCR-7), each a function of the old view,
## the new view and a duration, which returns once the move is done. The view
## manager blocks clicks while one runs, and turns every move into a cut when
## moves are skipped.
##
## Built so far:
## - "tilt_down": the desk to under it (DR-4). Both views slide up until the
##   desk's front edge has become the underside of the desk top along the
##   top of the view under the desk (UNDERSIDE deep), then stop. The desk is
##   drawn over the view coming up, so its edge meets the underside.
## - "tilt_up": back from under the desk to the desk, the same slide reversed.
## - "push_in": the desk to the board. The hall swells about the board until
##   the board view takes its place.
## - "pull_out": back from the board to the desk, the same reversed.
## - "swing": the desk to the hallway, turning right. The desk slides off to
##   the left while the hallway slides on from the right, its backdrop a
##   little slower than its front. "swing_left" turns the other way, and is
##   also the way back from a turn to the right.
## - "walk": the hallway to a door and through it. The hallway swells about
##   the door (the old view's `focus`) with a two-pixel bob, then the door
##   opens in three painted frames on the room (`door`).
## - "door": just the three frames, then the room: a number key at the desk.
## - "door_out": back out of a room, which fades off the hallway.

const View := preload("res://ui/views/view.gd")
const HallwayArt := preload("res://ui/art/hallway_art.gd")
const Picture := preload("res://ui/picture.gd")
## A slide carries a view right off a window taller or wider than the stage.
const HEIGHT := Picture.BASE.y + Picture.EXTRA_TOP * 2.0
## How deep the desk top's underside shows along the top of the view under
## the desk: a tilt slides the views by the rest of the stage.
const UNDERSIDE := 36.0
const TILT := Picture.BASE.y - UNDERSIDE
const WIDTH := Picture.BASE.x * 1.4
## How far the hallway swells toward a door, and how high the walk bobs.
const WALK_SWELL := 2.2
const BOB := 2.0
## The three frames of a door opening take this long in all.
const DOOR_SECONDS := 0.3
## The middle of the quest board in the hall, on screen: where push_in swells.
const BOARD_FOCUS := Vector2(120, 312)
const SWELL := 2.6
## Where the talk view swells from: the talking spot at the counter.
const FACE_FOCUS := Vector2(960, 470)
const FACE_SWELL := 1.5


## Every move this file builds, by name.
static func all() -> Dictionary:
	return {"tilt_down": tilt_down, "tilt_up": tilt_up, "push_in": push_in, "pull_out": pull_out,
		"swing": swing, "swing_left": swing_left, "walk": walk, "door": door, "door_out": door_out, "face": face, "turn_away": turn_away}


## Turning to face someone (UXD-5): the view swells toward where they stand
## while the talk view comes up through it.
static func face(old: View, new: View, seconds: float) -> void:
	new.visible = true
	if old == null or seconds <= 0.0:
		if old != null:
			old.visible = false
		return
	old.pivot_offset = FACE_FOCUS
	new.modulate.a = 0.0
	new.move_to_front()
	var tween := old.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(old, "scale", Vector2(FACE_SWELL, FACE_SWELL), seconds)
	tween.tween_property(new, "modulate:a", 1.0, seconds * 0.6).set_delay(seconds * 0.4)
	await tween.finished
	old.visible = false
	old.scale = Vector2.ONE
	new.modulate.a = 1.0


## Turning away again: the same reversed.
static func turn_away(old: View, new: View, seconds: float) -> void:
	new.visible = true
	if old == null or seconds <= 0.0:
		if old != null:
			old.visible = false
		return
	new.pivot_offset = FACE_FOCUS
	new.scale = Vector2(FACE_SWELL, FACE_SWELL)
	old.move_to_front()
	var tween := new.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(new, "scale", Vector2.ONE, seconds)
	tween.tween_property(old, "modulate:a", 0.0, seconds * 0.6)
	await tween.finished
	old.visible = false
	old.modulate.a = 1.0
	new.scale = Vector2.ONE


static func tilt_down(old: View, new: View, seconds: float) -> void:
	if old != null:
		old.move_to_front()
	await _slide(old, new, seconds, -TILT)


static func tilt_up(old: View, new: View, seconds: float) -> void:
	new.move_to_front()
	await _slide(old, new, seconds, TILT)


## Slides the old view off by `by` and the new one on from the other side.
static func _slide(old: View, new: View, seconds: float, by: float) -> void:
	new.position = Vector2(0, -by)
	new.visible = true
	if old == null or seconds <= 0.0:
		new.position = Vector2.ZERO
		if old != null:
			old.visible = false
		return
	var tween := new.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(old, "position", Vector2(0, by), seconds)
	tween.tween_property(new, "position", Vector2.ZERO, seconds)
	await tween.finished
	old.visible = false
	old.position = Vector2.ZERO


static func push_in(old: View, new: View, seconds: float) -> void:
	new.visible = true
	if old == null or seconds <= 0.0:
		if old != null:
			old.visible = false
		return
	old.pivot_offset = BOARD_FOCUS
	new.modulate.a = 0.0
	var tween := old.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(old, "scale", Vector2(SWELL, SWELL), seconds)
	tween.tween_property(new, "modulate:a", 1.0, seconds * 0.5).set_delay(seconds * 0.5)
	await tween.finished
	old.visible = false
	old.scale = Vector2.ONE
	new.modulate.a = 1.0


static func pull_out(old: View, new: View, seconds: float) -> void:
	new.visible = true
	if old == null or seconds <= 0.0:
		if old != null:
			old.visible = false
		return
	new.pivot_offset = BOARD_FOCUS
	new.scale = Vector2(SWELL, SWELL)
	var tween := new.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(new, "scale", Vector2.ONE, seconds)
	tween.tween_property(old, "modulate:a", 0.0, seconds * 0.5)
	await tween.finished
	old.visible = false
	old.modulate.a = 1.0
	new.scale = Vector2.ONE



static func swing(old: View, new: View, seconds: float) -> void:
	await _swing(old, new, seconds, -WIDTH)


static func swing_left(old: View, new: View, seconds: float) -> void:
	await _swing(old, new, seconds, WIDTH)


## Slides the old view off sideways by `by` and the new one on from the other
## side. A view's "Backdrop" child lags a little behind the rest, so the back
## seems further off than the front (VIS-2).
static func _swing(old: View, new: View, seconds: float, by: float) -> void:
	new.visible = true
	if old == null or seconds <= 0.0:
		new.position = Vector2.ZERO
		if old != null:
			old.visible = false
		return
	new.position = Vector2(-by, 0)
	var back := new.get_node_or_null("Backdrop") as Control
	var tween := new.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(old, "position", Vector2(by, 0), seconds)
	tween.tween_property(new, "position", Vector2.ZERO, seconds)
	if back != null:
		back.position = Vector2(by * 0.15, 0)
		tween.tween_property(back, "position", Vector2.ZERO, seconds)
	await tween.finished
	old.visible = false
	old.position = Vector2.ZERO


static func walk(old: View, new: View, seconds: float) -> void:
	if old == null or seconds <= 0.0:
		await door(old, new, 0.0)
		return
	var focus: Vector2 = old.get("focus") if "focus" in old else Vector2(WIDTH / 2.0, HEIGHT / 2.0)
	old.pivot_offset = focus
	var tween := old.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(old, "scale", Vector2(WALK_SWELL, WALK_SWELL), seconds)
	# A step's bob: up and down twice on the way.
	var bob := old.create_tween()
	for i: int in range(4):
		bob.tween_property(old, "position:y", -BOB if i % 2 == 0 else 0.0, seconds / 4.0)
	await tween.finished
	bob.kill()
	await door(old, new, DOOR_SECONDS)
	old.scale = Vector2.ONE
	old.position = Vector2.ZERO


## The door opening in three painted frames over the room, then the room.
static func door(old: View, new: View, seconds: float) -> void:
	new.visible = true
	new.position = Vector2.ZERO
	if seconds <= 0.0 or new.get_parent() == null:
		if old != null:
			old.visible = false
		return
	var room := str(new.get("room_id")) if "room_id" in new else ""
	var frames := TextureRect.new()
	frames.name = "DoorFrames"
	frames.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frames.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frames.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frames.mouse_filter = Control.MOUSE_FILTER_STOP
	new.get_parent().add_child(frames)
	if old != null:
		old.visible = false
	for frame: int in range(3):
		frames.texture = HallwayArt.door_frame(room, frame)
		await frames.get_tree().create_timer(seconds / 3.0).timeout
	frames.queue_free()


static func door_out(old: View, new: View, seconds: float) -> void:
	new.visible = true
	new.position = Vector2.ZERO
	if old == null or seconds <= 0.0:
		if old != null:
			old.visible = false
		return
	var tween := old.create_tween()
	tween.tween_property(old, "modulate:a", 0.0, seconds)
	await tween.finished
	old.visible = false
	old.modulate.a = 1.0
