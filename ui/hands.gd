extends Control
## The clerk's two hands (L4, L6; CAR-8), at the bottom right of the picture
## over every view. Each holds one slip or one thing; slips and things share
## them. Or both hands carry the crate from under the desk, which holds
## everything that was on the desk and the counter. What is held stays held
## from view to view, and Esc does not drop it. Holding is not the
## simulation's business: a held thing still counts as being where it was
## picked up until it is put down.
##
## Clicking a hand makes it the one whose slip or thing is used next: pinned
## to the board, laid back in the slip tray, or put down in a slot. With the
## crate, the next thing out of it is used.

signal changed

const UiKit := preload("res://ui/ui_kit.gd")

## Where the hands are, at the bottom right, clear of the stamp rack.
const RECT := Rect2(1068, 640, 196, 62)
const HAND_SIZE := Vector2(94, 62)

## What each hand holds: {"kind": "slip", "id", "title"} or {"kind":
## "thing", "id": "item:<uid>", "uid", "title"}, or {} when empty.
var held: Array[Dictionary] = [{}, {}]
## The hand used next.
var active: int = 0
## Whether both hands carry the crate, and the things in it, in the order
## they come out.
var carrying_crate: bool = false
var crate: Array[Dictionary] = []

var _slots: Array[Button] = []


func _init() -> void:
	name = "Hands"
	position = RECT.position
	size = RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in range(2):
		var hand := UiKit.button("", "Hand_%d" % i)
		hand.position = Vector2(i * (HAND_SIZE.x + 8.0), 0)
		hand.size = HAND_SIZE
		hand.custom_minimum_size = HAND_SIZE
		hand.focus_mode = Control.FOCUS_NONE
		hand.clip_text = false
		hand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hand.add_theme_font_size_override("font_size", 11)
		hand.pressed.connect(func() -> void:
			active = i
			_show())
		add_child(hand)
		_slots.append(hand)
	_show()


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
			hand.text = "The crate" if i == 0 else "%d thing%s" % [crate.size(), "" if crate.size() == 1 else "s"]
			hand.tooltip_text = "Carrying the crate. Click a slot to put down the next thing in it: %s." % \
				str(crate[0].get("title", "")) if not crate.is_empty() else "Carrying the crate."
			var wood := UiKit.paper_style(4, Color(0.55, 0.36, 0.2))
			wood.border_color = UiKit.STAMP_RED
			wood.set_border_width_all(2)
			for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
				hand.add_theme_stylebox_override(state, wood)
			hand.add_theme_color_override("font_color", UiKit.TEXT)
			hand.add_theme_color_override("font_hover_color", UiKit.TEXT)
			continue
		hand.text = "Empty hand" if item.is_empty() else str(item.get("title", item["id"]))
		if i == 1 and bool(item.get("large", false)):
			hand.text = "(both hands)"
		if item.is_empty():
			hand.tooltip_text = "Nothing held."
		elif str(item.get("kind", "")) == "thing":
			hand.tooltip_text = "Holding %s. Click a slot in a store to put it down, or the desk's edge." % item.get("title", "")
		else:
			hand.tooltip_text = "Holding the slip for \"%s\". Click the cork to pin it, or the slip tray to lay it down." % \
				item.get("title", "")
		var box := UiKit.paper_style(4, Color(0.95, 0.91, 0.80) if not item.is_empty() else Color(0.3, 0.22, 0.16, 0.6))
		box.border_color = UiKit.STAMP_RED if i == active and not item.is_empty() else Color(0.2, 0.14, 0.1)
		box.set_border_width_all(2)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			hand.add_theme_stylebox_override(state, box)
		hand.add_theme_color_override("font_color", UiKit.INK if not item.is_empty() else UiKit.TEXT_FAINT)
		hand.add_theme_color_override("font_hover_color", UiKit.INK if not item.is_empty() else UiKit.TEXT)
