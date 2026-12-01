extends RefCounted
## The moves between views (SCR-1 to SCR-7), each a function of the old view,
## the new view and a duration, which returns once the move is done. The view
## manager blocks clicks while one runs, and turns every move into a cut when
## moves are skipped.
##
## Built so far:
## - "tilt_down": the desk to the shelf under it. Both views slide up: the
##   desk goes off the top, its front edge passing last, and the shelf comes
##   up from below.
## - "tilt_up": back from the shelf to the desk, the same slide reversed.
## - "push_in": the desk to the board. The hall swells about the board until
##   the board view takes its place.
## - "pull_out": back from the board to the desk, the same reversed.

const View := preload("res://ui/views/view.gd")
const HEIGHT := 720.0
## The middle of the quest board in the hall, on screen: where push_in swells.
const BOARD_FOCUS := Vector2(258, 190)
const SWELL := 2.6


## Every move this file builds, by name.
static func all() -> Dictionary:
	return {"tilt_down": tilt_down, "tilt_up": tilt_up, "push_in": push_in, "pull_out": pull_out}


static func tilt_down(old: View, new: View, seconds: float) -> void:
	await _slide(old, new, seconds, -HEIGHT)


static func tilt_up(old: View, new: View, seconds: float) -> void:
	await _slide(old, new, seconds, HEIGHT)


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

