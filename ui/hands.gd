extends Control
## The clerk's two hands (L4, L6; CAR-8; UXD-4). There are no boxes: what is
## held is drawn small beside the pointer and follows it over every view. Each
## hand holds one slip or one thing; slips and things share them. Or both
## hands carry the crate from under the desk, which holds everything that
## was on the desk and the counter. What is held stays held from view to
## view, and Esc does not drop it. A right click puts the last thing taken
## back where it was. Holding is not the simulation's business: a held thing
## still counts as being where it was picked up until it is put down.
##
## The thing taken last is the one used next: pinned to the board, laid back
## in the slip tray, or put down in a slot. With the crate, the next thing
## out of it is used.

signal changed
## A right click with something held: put the last thing taken back.
signal put_back_pressed

const UiKit := preload("res://ui/ui_kit.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const ItemArt := preload("res://ui/art/item_art.gd")
const Picture := preload("res://ui/picture.gd")

## How big a held thing is drawn, and where it sits from the pointer.
const HELD_SIZE := Vector2(54, 54)
const FROM_POINTER := Vector2(18, 12)
const SECOND_STEP := Vector2(42, 18)

## What each hand holds: {"kind": "slip", "id", "title"} or {"kind":
## "thing", "id": "item:<uid>", "uid", "title", "item", "wear"}, or {} when
## empty.
var held: Array[Dictionary] = [{}, {}]
## The hand used next.
var active: int = 0
## Whether both hands carry the crate, and the things in it, in the order
## they come out.
var carrying_crate: bool = false
var crate: Array[Dictionary] = []

var _slots: Array[TextureRect] = []
var _count: Label


func _init() -> void:
	name = "Hands"
	position = Vector2.ZERO
	size = Picture.BASE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in range(2):
		var hand := TextureRect.new()
		hand.name = "Hand_%d" % i
		hand.size = HELD_SIZE
		hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hand)
		_slots.append(hand)
	# How many things are in the crate: a figure, on the crate.
	_count = UiKit.label("", UiKit.TEXT, 12)
	_count.name = "CrateCount"
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	_show()


func _process(_delta: float) -> void:
	if is_empty_handed():
		return
	_follow(get_local_mouse_position())


func _follow(at: Vector2) -> void:
	_slots[active].position = at + FROM_POINTER
	_slots[1 - active].position = at + FROM_POINTER + SECOND_STEP
	_count.position = _slots[0].position + Vector2(HELD_SIZE.x, 0)
	if carrying_crate:
		_slots[0].position = at + FROM_POINTER
		_slots[1].position = at + FROM_POINTER


## Seen before the views' own controls, which would swallow the click.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT and not is_empty_handed():
		put_back_pressed.emit()
		get_viewport().set_input_as_handled()


## The picture drawn for something held.
static func picture_of(item: Dictionary) -> Texture2D:
	if str(item.get("kind", "")) == "thing" and item.has("item"):
		return ItemArt.picture(str(item["item"]), str(item.get("wear", "sound")))
	if str(item.get("kind", "")) == "thing":
		return DeskArt.crate(false)
	return DeskArt.small_slip(14, 18)


## Takes something in a free hand. Returns false if both are full or it is
## held already.
func hold(item: Dictionary) -> bool:
	if carrying_crate or holding(str(item["id"])):
		return false
	# Something large, such as a rug or a chair, takes both hands (L7).
	if bool(item.get("large", false)):
		if not is_empty_handed():
			return false
		held[0] = item.duplicate()
		held[1] = item.duplicate()
		_show()
		changed.emit()
		return true
	for i: int in [active, 1 - active]:
		if held[i].is_empty():
			held[i] = item.duplicate()
			active = i
			_show()
			changed.emit()
			return true
	return false


## Takes up the crate in both hands, with these things in it (CAR-8). Both
## hands must be empty. Returns false if not.
func hold_crate(things: Array) -> bool:
	if not is_empty_handed() or things.is_empty():
		return false
	carrying_crate = true
	crate.clear()
	for thing: Dictionary in things:
		crate.append(thing.duplicate())
	_show()
	changed.emit()
	return true


## Puts the crate back under the desk. What is still in it stays where it was.
func put_crate_back() -> void:
	carrying_crate = false
	crate.clear()
	_show()
	changed.emit()


## Lets go of something held, or takes it out of the crate. An empty crate
## goes back under the desk.
func release(id: String) -> void:
	for i: int in range(held.size()):
		if str(held[i].get("id", "")) == id:
			held[i] = {}
	for i: int in range(crate.size() - 1, -1, -1):
		if str(crate[i]["id"]) == id:
			crate.remove_at(i)
	if carrying_crate and crate.is_empty():
		carrying_crate = false
	_show()
	changed.emit()


func holding(id: String) -> bool:
	return held.any(func(item: Dictionary) -> bool: return str(item.get("id", "")) == id) \
		or crate.any(func(item: Dictionary) -> bool: return str(item["id"]) == id)


## What is used next: the next thing out of the crate; or the active hand's,
## or the other's if it is empty.
func next_item() -> Dictionary:
	if carrying_crate:
		return crate[0] if not crate.is_empty() else {}
	if not held[active].is_empty():
		return held[active]
	return held[1 - active]


func is_full() -> bool:
	return carrying_crate or held.all(func(item: Dictionary) -> bool: return not item.is_empty())


func is_empty_handed() -> bool:
	return not carrying_crate and held.all(func(item: Dictionary) -> bool: return item.is_empty())


## Every id held, the crate's included.
func held_ids() -> Array[String]:
	var out: Array[String] = []
	for item: Dictionary in held + crate:
		if not item.is_empty():
			out.append(str(item["id"]))
	return out


## The uids of every thing held, the crate's included.
func held_uids() -> Array[int]:
	var out: Array[int] = []
	for item: Dictionary in held + crate:
		if str(item.get("kind", "")) == "thing" and not out.has(int(item["uid"])):
			out.append(int(item["uid"]))
	return out


## Lets go of anything no longer in play: a slip gone from the desk and
## board, or a thing sold, lent or used up.
func keep_only(ids: Array) -> void:
	for i: int in range(held.size()):
		if not held[i].is_empty() and not ids.has(str(held[i]["id"])):
			held[i] = {}
	for i: int in range(crate.size() - 1, -1, -1):
		if not ids.has(str(crate[i]["id"])):
			crate.remove_at(i)
	if carrying_crate and crate.is_empty():
		carrying_crate = false
	_show()


func _show() -> void:
	for i: int in range(2):
		var hand := _slots[i]
		var item := held[i]
		if carrying_crate:
			hand.texture = DeskArt.crate(true) if i == 0 else null
			hand.visible = i == 0
			continue
		# Something large is in both hands, and is drawn once.
		hand.visible = not item.is_empty() and not (i == 1 and bool(item.get("large", false)))
		hand.texture = picture_of(item) if hand.visible else null
	_count.text = str(crate.size()) if carrying_crate else ""
	if is_inside_tree():
		_follow(get_local_mouse_position())
