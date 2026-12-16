extends RefCounted
## The desk's own motion (desk redesign DR-10 to DR-17; desk build brief,
## stage DS1): things on the desk slide, slow, bump and fall off the front, in
## a few lines of arithmetic rather than Godot's physics, so a button stays a
## button and every run comes out the same.
##
## It keeps bodies, each with a key (the layout record's, "item:<uid>" and the
## rest), a footprint in the desk's space (the sprite's box less its shadow:
## x from 0 to 1920, y from 0 at the back edge to 432 at the front), a
## velocity and a kind:
## - "heavy": a prop (a piece, goods, the ink pot, the coin pouch, a reagent
##   jar). Heavy props push apart where they overlap and bump off fixtures.
##   One whose middle crosses the front edge falls to the floor under the desk.
## - "paper": a slip, a sheet card, a stub. Papers never collide and never
##   fall: they lie in layers and stop at the front edge.
## - "fixture": the candles, the snuffer, the stamp rack, the lever, the
##   bookends, the trays, the spike, the hatch's rim. Fixtures never move.
##
## The motion decides nothing: where a thing lies is looks only, kept in the
## layout record, and nothing in the simulation reads it. It is the same on
## every run whatever the frame rate: `step` runs whole ticks of a sixtieth of
## a second and carries the rest over.

## A thing has fallen off the front edge and lies on the floor under the desk.
signal fell(key: String)

const HEAVY := "heavy"
const PAPER := "paper"
const FIXTURE := "fixture"
const KINDS: Array[String] = [HEAVY, PAPER, FIXTURE]

## The motion's ticks a second.
const RATE := 60
const TICK := 1.0 / RATE
## The desk's space, in screen pixels at rest (desk build brief, section 4).
const DESK := Rect2(0, 0, 1920, 432)
## What is left of a thing's speed after a second of sliding, by kind. A heavy
## prop slides further than a paper. Looks, not tuning.
const KEEP := {HEAVY: 0.05, PAPER: 0.01}
## Slower than this, in pixels a second, a thing has stopped.
const STOP_SPEED := 10.0
## A thrown thing keeps the speed of this last part of its drag, in seconds...
const THROW_WINDOW := 0.1
## ...up to this, in pixels a second.
const THROW_CAP := 2400.0
## How much of its speed a prop keeps, turned back, when it bumps a fixture or
## another prop.
const BOUNCE := 0.25
## How many times a tick pushes overlapping props apart.
const PASSES := 4


## One thing the motion moves, or does not.
class Body:
	var key: String
	var kind: String
	var rect: Rect2
	var velocity := Vector2.ZERO
	var layer := 0
	## "" on the desk, "floor" once fallen, or another place off the desk.
	var under := ""
	var held := false
	## The drag so far: when (seconds since it was lifted) and where.
	var drag_times: PackedFloat64Array = []
	var drag_places: PackedVector2Array = []


var desk := DESK
var _bodies: Dictionary = {}
## The keys in the order they were added, so every pass goes the same way.
var _order: Array[String] = []
var _carry := 0.0
var _top_layer := 0


func _init(space: Rect2 = DESK) -> void:
	desk = space


## Puts a thing in the motion, still, with its footprint. A layer below 0
## puts it on top. A thing already in it is replaced.
func add(key: String, kind: String, footprint: Rect2, layer: int = -1, under: String = "") -> void:
	assert(KINDS.has(kind), "a body is heavy, paper or a fixture")
	if not _bodies.has(key):
		_order.append(key)
	var body := Body.new()
	body.key = key
	body.kind = kind
	body.rect = footprint
	body.under = under
	_bodies[key] = body
	if layer < 0:
		_raise(body)
	else:
		body.layer = layer
		_top_layer = maxi(_top_layer, layer)


func remove(key: String) -> void:
	_bodies.erase(key)
	_order.erase(key)


func has(key: String) -> bool:
	return _bodies.has(key)


## Every key, in the order the things were added.
func keys() -> Array[String]:
	return _order.duplicate()


func footprint(key: String) -> Rect2:
	return (_bodies[key] as Body).rect


func velocity(key: String) -> Vector2:
	return (_bodies[key] as Body).velocity


## "heavy", "paper" or "fixture".
func kind(key: String) -> String:
	return (_bodies[key] as Body).kind


func layer(key: String) -> int:
	return (_bodies[key] as Body).layer


func under(key: String) -> String:
	return (_bodies[key] as Body).under


func is_held(key: String) -> bool:
	return (_bodies[key] as Body).held


## The things on the desk, bottom layer first, for drawing.
func in_layers() -> Array[String]:
	var out: Array[String] = []
	for key: String in _order:
		if (_bodies[key] as Body).under.is_empty():
			out.append(key)
	out.sort_custom(func(a: String, b: String) -> bool:
		if layer(a) != layer(b):
			return layer(a) < layer(b)
		return _order.find(a) < _order.find(b))
	return out


## Whether nothing on the desk is moving, so the view can stop stepping.
func is_still() -> bool:
	for key: String in _order:
		var body: Body = _bodies[key]
		if not body.held and body.under.is_empty() and body.velocity != Vector2.ZERO:
			return false
	return true


## Puts a thing's footprint's corner at a place, still. Nothing is pushed
## until the next tick.
func move_to(key: String, corner: Vector2) -> void:
	var body: Body = _bodies[key]
	if body.kind == FIXTURE:
		return
	body.rect.position = corner
	body.velocity = Vector2.ZERO


## Sets a thing sliding, in pixels a second. A fixture never moves.
func push(key: String, speed: Vector2) -> void:
	var body: Body = _bodies[key]
	if body.kind == FIXTURE or body.held or not body.under.is_empty():
		return
	body.velocity = speed


## Lifts a thing off the desk into the hand: it leaves the motion, passing
## over everything, and lies on top once put down. A fixture cannot be lifted.
func hold(key: String) -> bool:
	var body: Body = _bodies[key]
	if body.kind == FIXTURE:
		return false
	body.held = true
	body.under = ""
	body.velocity = Vector2.ZERO
	body.drag_times = PackedFloat64Array([0.0])
	body.drag_places = PackedVector2Array([body.rect.position])
	_raise(body)
	return true


## Moves a held thing's corner to a place, `seconds` after the last move.
func drag(key: String, corner: Vector2, seconds: float) -> void:
	var body: Body = _bodies[key]
	if not body.held:
		return
	body.rect.position = corner
	var last := body.drag_times[body.drag_times.size() - 1]
	body.drag_times.append(last + maxf(seconds, 0.0))
	body.drag_places.append(corner)
	# Only the last of the drag counts for a throw.
	while body.drag_times.size() > 2 and body.drag_times[1] < last + seconds - THROW_WINDOW:
		body.drag_times.remove_at(0)
		body.drag_places.remove_at(0)


## Puts a held thing down where it was let go, `seconds` after the last move.
## It keeps the speed of the last tenth of a second of its drag, up to a cap,
## and slides to a stop; a prop let go over another is pushed clear.
func let_go(key: String, seconds: float = 0.0) -> void:
	var body: Body = _bodies[key]
	if not body.held:
		return
	body.held = false
	body.velocity = _throw(body, seconds)
	body.drag_times = PackedFloat64Array()
	body.drag_places = PackedVector2Array()
	_raise(body)


## Advances the motion by `delta` seconds, in whole ticks, carrying the rest
## to the next call. Returns the ticks run.
func step(delta: float) -> int:
	_carry += maxf(delta, 0.0)
	var ticks := int(floor(_carry * RATE + 0.000001))
	_carry = maxf(_carry - float(ticks) / RATE, 0.0)
	for i: int in range(ticks):
		tick()
	return ticks


## One sixtieth of a second: things slide and slow, overlapping props push
## apart, the edges stop them, and a prop over the front edge falls.
func tick() -> void:
	for key: String in _order:
		var body: Body = _bodies[key]
		if _moves(body):
			body.rect.position += body.velocity * TICK
			body.velocity *= pow(float(KEEP[body.kind]), TICK)
			if body.velocity.length() < STOP_SPEED:
				body.velocity = Vector2.ZERO
	for i: int in range(PASSES):
		_push_apart()
		for key: String in _order:
			_keep_on_desk(_bodies[key])
	# Over a copy: whoever hears the fall may take the body away.
	for key: String in _order.duplicate():
		var body: Body = _bodies[key]
		if _moves(body) and body.kind == HEAVY and body.rect.get_center().y > desk.end.y:
			body.under = "floor"
			body.velocity = Vector2.ZERO
			fell.emit(key)


## Where everything but the fixtures lies, for the layout record's `desk`:
## each key to {x, y, layer, under}.
func places() -> Dictionary:
	var out := {}
	for key: String in _order:
		var body: Body = _bodies[key]
		if body.kind != FIXTURE:
			out[key] = {"x": body.rect.position.x, "y": body.rect.position.y, "layer": body.layer, "under": body.under}
	return out


func _moves(body: Body) -> bool:
	return body.kind != FIXTURE and not body.held and body.under.is_empty()


func _raise(body: Body) -> void:
	_top_layer += 1
	body.layer = _top_layer


## The speed of the last tenth of a second of a drag. None if the hand was
## still for that long before letting go.
func _throw(body: Body, seconds: float) -> Vector2:
	var count := body.drag_times.size()
	if count < 2:
		return Vector2.ZERO
	var now := body.drag_times[count - 1] + maxf(seconds, 0.0)
	var from := count - 1
	while from > 0 and body.drag_times[from - 1] >= now - THROW_WINDOW:
		from -= 1
	var span := now - body.drag_times[from]
	if from == count - 1 or span <= 0.0:
		return Vector2.ZERO
	return ((body.drag_places[count - 1] - body.drag_places[from]) / span).limit_length(THROW_CAP)


## Pushes overlapping heavy props apart along the shorter way out, half each,
## and a prop out of a fixture whole; a prop moving into the other bumps.
func _push_apart() -> void:
	for i: int in range(_order.size()):
		var a: Body = _bodies[_order[i]]
		if not _moves(a) or a.kind != HEAVY:
			continue
		for j: int in range(_order.size()):
			if j == i:
				continue
			var b: Body = _bodies[_order[j]]
			var b_fixed := b.kind == FIXTURE and b.under.is_empty()
			var b_heavy := b.kind == HEAVY and _moves(b)
			if not (b_fixed or (b_heavy and j > i)):
				continue
			var way := _way_out(a, b)
			if way == Vector2.ZERO:
				continue
			if b_fixed:
				a.rect.position += way
				var into := a.velocity.dot(-way.normalized())
				if into > 0.0:
					a.velocity += way.normalized() * into * (1.0 + BOUNCE)
			else:
				a.rect.position += way / 2.0
				b.rect.position -= way / 2.0
				var n := way.normalized()
				var closing := (b.velocity - a.velocity).dot(n)
				if closing > 0.0:
					# Equal weights: they share the push, with a little bounce.
					var change := n * closing * (1.0 + BOUNCE) / 2.0
					a.velocity += change
					b.velocity -= change


## How far `a` must move to be clear of `b`, along the shorter way out: of
## left or right the nearer, of up or down the nearer, and of those two the
## shorter. Zero if they do not overlap. Two ways as short part by the keys.
func _way_out(a: Body, b: Body) -> Vector2:
	var left := a.rect.end.x - b.rect.position.x
	var right := b.rect.end.x - a.rect.position.x
	var up := a.rect.end.y - b.rect.position.y
	var down := b.rect.end.y - a.rect.position.y
	if left <= 0.0 or right <= 0.0 or up <= 0.0 or down <= 0.0:
		return Vector2.ZERO
	var across := -left if left < right or (left == right and a.key < b.key) else right
	var along := -up if up < down or (up == down and a.key < b.key) else down
	if absf(across) <= absf(along):
		return Vector2(across, 0.0)
	return Vector2(0.0, along)


## The side edges and the back edge stop everything on the desk. A paper
## stops at the front edge too; a prop may hang over it, and falls once its
## middle is past (in `tick`).
func _keep_on_desk(body: Body) -> void:
	if not _moves(body):
		return
	var at := body.rect.position
	var size := body.rect.size
	if at.x < desk.position.x:
		at.x = desk.position.x
		body.velocity.x = maxf(body.velocity.x, 0.0)
	elif at.x + size.x > desk.end.x:
		at.x = desk.end.x - size.x
		body.velocity.x = minf(body.velocity.x, 0.0)
	if at.y < desk.position.y:
		at.y = desk.position.y
		body.velocity.y = maxf(body.velocity.y, 0.0)
	elif body.kind == PAPER and at.y + size.y > desk.end.y:
		at.y = desk.end.y - size.y
		body.velocity.y = minf(body.velocity.y, 0.0)
	body.rect.position = at
