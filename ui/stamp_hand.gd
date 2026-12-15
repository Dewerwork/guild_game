extends Control
## The stamp in the clerk's hand (L3; STP-1 to STP-8). Clicking a stamp on the
## rack, or in the drawer, picks it up and it follows the pointer; a right
## click or Esc puts it back. It stays held from view to view.
##
## A left click presses it where the pointer is. The paper under it that
## takes that stamp does what the stamp is for; the box it lands in decides
## which action on a paper with two. A press anywhere else, or on a paper
## that does not take that stamp, does nothing but make a dull thud. A stamp
## that spends a time slot (the seal, Missing and Deceased) leaves only a
## faint ring when none are left: the ink pad is dry. After a press that did
## something, the stamp goes back on the rack.
##
## Separate from the hands that carry slips and things (L4), so a slip can be
## held at the same time.

signal picked_up(stamp: String)
signal put_down
## A press that did nothing: `why` is "dry", "not_ready" or "nothing".
signal missed(stamp: String, at: Vector2, why: String)

const UiKit := preload("res://ui/ui_kit.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const StampMark := preload("res://ui/stamp_mark.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")

## Stamps that spend a time slot when they do anything.
const SPENDS := ["seal", "missing", "deceased"]
## The group every paper is in (Paper.GROUP).
const PAPERS := "papers"

## The stamp held, or "" for none.
var held: String = ""
## Whether a time slot is left for a press in a box: a callable taking the
## StampBox and returning bool. Main sets it. With the day in segments (K7)
## only a box whose action spends one can find the pad dry.
var can_spend: Callable = func(_box: StampBox) -> bool: return true
## The open dialog that covers everything under it, or null: a callable
## returning a Control. Only boxes inside it can be pressed while it is open.
var cover: Callable = func() -> Control: return null

var _picture: TextureRect
var _press_point: Vector2 = Vector2.INF
var _thud: AudioStreamPlayer


func _init() -> void:
	name = "StampHand"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture = TextureRect.new()
	_picture.name = "HeldStamp"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.visible = false
	add_child(_picture)
	_thud = AudioStreamPlayer.new()
	_thud.stream = _dull_sound()
	_thud.volume_db = -8.0
	add_child(_thud)


func is_holding() -> bool:
	return not held.is_empty()


func pick_up(stamp: String) -> void:
	held = stamp
	_picture.texture = DeskArt.stamp_held(stamp)
	_picture.visible = true
	_picture.position = get_local_mouse_position() - Vector2(18, 54)
	picked_up.emit(stamp)


func put_back() -> void:
	if held.is_empty():
		return
	held = ""
	_picture.visible = false
	put_down.emit()


## Presses the held stamp at a point on screen. Returns "done" if a paper did
## something, "dry" if no slot is left, "not_ready" if the box was not ready,
## or "nothing" if nothing there takes it.
## Why the last press on a box that was not ready did nothing, as the box says it.
var missed_reason: String = ""


func press_at(at: Vector2) -> String:
	if held.is_empty():
		return "nothing"
	return _press(held, box_at(at, held), at)


## Presses a stamp straight into a box, as the fast-path key does (STP-10),
## with the same dry pad and the same refusals as a press by hand.
func press_box(stamp: String, box: StampBox) -> String:
	return _press(stamp, box, box.centre() if box != null else Vector2.ZERO)


func _press(stamp: String, box: StampBox, at: Vector2) -> String:
	var outcome := "nothing"
	missed_reason = box.why if box != null and not box.can_press else ""
	if box == null or not box.is_visible_in_tree() or not box.takes(stamp):
		outcome = "nothing"
	elif not box.can_press:
		outcome = "not_ready"
	elif SPENDS.has(stamp) and not bool(can_spend.call(box)):
		outcome = "dry"
	else:
		_press_point = at
		if box.press(stamp, at):
			outcome = "done"
	if outcome == "done":
		put_back()
		return outcome
	_press_point = Vector2.INF
	if outcome == "dry":
		_faint_ring(at)
	elif is_inside_tree():
		_thud.play()
	missed.emit(stamp, at, outcome)
	return outcome


## The box a stamp pressed at `at` lands in: of the boxes there that take it,
## on the uppermost paper under the point, the one standing for the smallest
## part of that paper. A paper lying over another takes the press, never the
## one beneath it. Under an open dialog, only its own boxes count.
func box_at(at: Vector2, stamp: String) -> StampBox:
	if not is_inside_tree():
		return null
	var over: Control = cover.call()
	var top := _top_paper_at(at)
	var best: StampBox = null
	var best_size := INF
	for node: Node in get_tree().get_nodes_in_group(StampBox.GROUP):
		var box := node as StampBox
		if box == null or not box.is_visible_in_tree() or not box.takes(stamp):
			continue
		if over != null and not over.is_ancestor_of(box):
			continue
		var rect := box.hit_rect()
		if not rect.has_point(at):
			continue
		if top != null and not _on_paper(box, top):
			continue
		var size_of := rect.size.x * rect.size.y
		if size_of < best_size:
			best = box
			best_size = size_of
	return best


## The paper drawn uppermost at a point on screen, or null.
func _top_paper_at(at: Vector2) -> Control:
	var top: Control = null
	for node: Node in get_tree().get_nodes_in_group(PAPERS):
		var paper := node as Control
		if paper == null or not paper.is_visible_in_tree() or not paper.get_global_rect().has_point(at):
			continue
		if top == null or paper.is_greater_than(top):
			top = paper
	return top


## Whether a box belongs to this paper: on it, on a sheet that lies in it,
## or on the paper it lies in. A box on no paper (the desk's own) is covered
## by any paper over it.
static func _on_paper(box: StampBox, paper: Control) -> bool:
	var home: Node = box.get_parent()
	while home != null and not home.is_in_group(PAPERS):
		home = home.get_parent()
	if home == null:
		return false
	return home == paper or paper.is_ancestor_of(home) or home.is_ancestor_of(paper)


## Where the last press that did something landed, once: for the stamp mark.
## Vector2.INF if there was none.
func take_press_point() -> Vector2:
	var at := _press_point
	_press_point = Vector2.INF
	return at


func _input(event: InputEvent) -> void:
	if held.is_empty():
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_picture.position = motion.position - Vector2(18, 54)
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		if click.button_index == MOUSE_BUTTON_LEFT:
			# Off every box the click is an ordinary one, so a book can be
			# opened or a page turned with the stamp still in hand.
			var box := box_at(click.position, held)
			# A box that stands for its whole paper, and is not ready, leaves
			# the paper's own lines to be clicked: what it waits for is there.
			if box != null and not box.can_press and box.area != null and not box.box_rect().has_point(click.position):
				box = null
			if box != null:
				press_at(click.position)
				get_viewport().set_input_as_handled()
		elif click.button_index == MOUSE_BUTTON_RIGHT:
			put_back()
			get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		put_back()
		get_viewport().set_input_as_handled()


## The seal on a dry pad: a faint ring and nothing more (STP-8).
func _faint_ring(at: Vector2) -> void:
	var faint := Control.new()
	faint.name = "DryRing"
	faint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faint.modulate = Color(1, 1, 1, 0.25)
	add_child(faint)
	var ring := StampMark.new("", 26)
	faint.add_child(ring)
	ring.land(at)
	if is_inside_tree():
		var fade := faint.create_tween()
		fade.tween_interval(0.5)
		fade.tween_property(faint, "modulate:a", 0.0, 0.4)
		fade.tween_callback(faint.queue_free)


## A short dull thud, made in code: a low note that dies away at once.
static func _dull_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.09)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var t := float(i) / rate
		var level := sin(TAU * 110.0 * t) * exp(-t * 45.0) * 0.6
		data.encode_s16(i * 2, int(clampf(level, -1.0, 1.0) * 32767.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = data
	return sound
