extends RefCounted
## Where the outgoing clerk's marks go: a table from a target key to how the
## thing is found on screen. The keys are data (data/onboarding/targets.json
## lists them; a lesson's or a step's points_at uses them); the table is code
## and holds no content id. A key ending in :* carries an id after the colon:
## a person's, a party's, a quest's, a tag's, a node's name.
##
## Each key says the view its thing lives in ("any" for a thing that goes
## where the clerk goes: a paper, the stamp rack) and the mark it takes: a
## chalk "tick" (a ring round the thing) or a wax "tag" on a paper's corner.
## A thing in another view is marked by an arrow on the way to it, with the
## key that goes that way.
##
## Some keys are worked out from what is on screen, so the mark is always on
## the next thing to click: "posting_form" is the next blank on the form,
## "press:seal" is the seal on the rack until it is in hand and then the box
## it goes in, "question_sheet" is the next line to ask.

const HallScene := preload("res://ui/hall_scene.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const StaffNames := preload("res://ui/staff_names.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")
const OptionTags := preload("res://ui/option_tags.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const Paper := preload("res://ui/paper/paper.gd")

const S := 3.0
## key: [the view it is in, the mark it takes].
const TABLE := {
	"guide": ["desk", "tick"],
	"hall": ["desk", "tick"],
	"put_down": ["any", "tick"],
	"under_desk": ["shelf", "tick"],
	"question_sheet": ["talk", "tick"],
	"sheet:*": ["talk", "tick"],
	"tone_dial": ["talk", "tick"],
	"file_shelf": ["shelf", "tick"],
	"sign_up_form": ["talk", "tick"],
	"candles": ["desk", "tick"],
	"the_board": ["desk", "tick"],
	"posting_form": ["talk", "tick"],
	"dispatch_form": ["any", "tick"],
	"drawer": ["shelf", "tick"],
	"tracking_book": ["shelf", "tick"],
	"snuffer": ["desk", "tick"],
	"stairs": ["hallway", "tick"],
	"debrief_sheet": ["talk", "tick"],
	"haggle_scale": ["talk", "tag"],
	"cash_box": ["shelf", "tick"],
	"slate": ["desk", "tick"],
	"hallway_arrows": ["hallway", "tick"],
	"yard_door": ["hallway", "tick"],
	"magic_door": ["hallway", "tick"],
	"infirmary_door": ["hallway", "tick"],
	"infirmary_keeper": ["infirmary", "tick"],
	"waiting_party": ["desk", "tick"],
	"send_chit": ["any", "tag"],
	"search_order": ["any", "tag"],
	"loose_thing": ["any", "tick"],
	"appraise_circle": ["any", "tick"],
	"store_place": ["any", "tick"],
	"crate": ["shelf", "tick"],
	"store_plate": ["armoury", "tick"],
	"trader": ["desk", "tick"],
	"a_table": ["desk", "tick"],
	"the_door": ["desk", "tick"],
	"crib_book": ["shelf", "tick"],
	"stamp_rack": ["any", "tick"],
	"slip_tray": ["desk", "tick"],
	"bare_cork": ["board", "tick"],
	"applicant": ["desk", "tick"],
	"anyone": ["desk", "tick"],
	"file:*": ["shelf", "tick"],
	"chat:*": ["desk", "tick"],
	# Resolved by the week to chat:<id> before the screen sees it.
	"holder:*": ["desk", "tick"],
	"holder_ask:*": ["talk", "tick"],
	"ask_of:*": ["talk", "tick"],
	"person:*": ["desk", "tick"],
	"party:*": ["desk", "tick"],
	"slip:*": ["desk", "tick"],
	"client:*": ["desk", "tick"],
	"tag:*": ["any", "tick"],
	"ask:*": ["talk", "tick"],
	"node:*": ["any", "tick"],
	"press:*": ["any", "tick"],
}
## The door each door key is.
const DOORS := {"stairs": "stairs", "yard_door": "training_yard", "magic_door": "magic_room", "infirmary_door": "infirmary"}
## Where the arrows that lead to another view are drawn, as places in the
## picture: down at the desk's edge, right at the hall's right edge, up at
## the top, and back (Esc) at the left edge.
const DOWN_WAY := Rect2(865, 950, 190, 84)
const RIGHT_WAY := Rect2(1700, 430, 190, 84)
const UP_WAY := Rect2(865, 40, 190, 84)
const BACK_WAY := Rect2(30, 480, 190, 84)
## The view each view is reached from; anything not here is reached from
## the hall ("desk"), and a room from the hallway.
const REACHED_FROM := {"shelf": "desk", "hallway": "desk", "board": "desk", "talk": "desk"}


## Every key the table knows, as targets.json writes them.
static func keys() -> Array[String]:
	var out: Array[String] = []
	out.assign(TABLE.keys())
	return out


## The table's row for a key, with or without an id after a colon; [] for a
## key it does not know.
static func row_of(key: String) -> Array:
	if TABLE.has(key):
		return TABLE[key]
	return TABLE.get("%s:*" % key.get_slice(":", 0), [])


## Where a key's mark goes while `now` is the view on screen: {"key",
## "rect" (on screen), "mark" ("tick" or "tag"), "way" (true when it is an
## arrow to another view), "press" (the key that goes that way, "" for a
## click), "heading"}, or {} when there is nowhere to put it.
## The least width and height of what is left of someone in the hall, past
## those in front of them, for the ring to go round it as a place to click:
## a short strip is the empty air over a head.
const MIN_CLICK_WIDE := 12.0
const MIN_CLICK_TALL := 30.0


static func find(main: Control, key: String, now: String) -> Dictionary:
	var row := row_of(key)
	if row.is_empty():
		return {}
	var id := key.substr(key.find(":") + 1) if key.contains(":") else ""
	if key == "put_down":
		# Whatever paper is in hand or on top is put down with Esc.
		if main._typing() or main._top_paper() != null or main._any_dialog_open():
			return {"key": key, "rect": _on(main, BACK_WAY), "mark": "tick", "way": true, "press": "Esc", "heading": "left"}
		return {}
	var found: Variant = _thing(main, key.get_slice(":", 0), id, now)
	var rect := _rect_of(found)
	if rect.has_area() and now == "desk" and key.get_slice(":", 0) in ["person", "chat", "client", "applicant", "trader", "guide"]:
		rect = _clear_of_cards(main, rect, found as Control if found is Control else null)
		# A sliver of someone is a poor place to click: a mark after it is
		# tried first, and this one only when nothing else is found.
		if rect.has_area() and (rect.size.x < MIN_CLICK_WIDE or rect.size.y < MIN_CLICK_TALL):
			return {"key": key, "rect": rect, "mark": str(row[1]), "way": false, "press": "", "heading": "", "poor": true}
	if rect.has_area() and now == "desk" and _under_a_paper(main, found, rect):
		# A paper lies open over it, in the hall or on the desk: Esc puts the
		# paper down first.
		return {"key": key, "rect": _on(main, BACK_WAY), "mark": "tick", "way": true, "press": "Esc", "heading": "left"}
	if rect.has_area():
		return {"key": key, "rect": rect, "mark": str(row[1]), "way": false, "press": "", "heading": ""}
	var way := _way(main, _home(main, key, str(row[0])), now)
	if not way.is_empty():
		way["key"] = key
		return way
	return {}


## Whether a paper lying open at the desk covers the middle of something in
## the hall or on the desk (a book lifted from the drawer, say), so a click
## there would land on the paper. What is on a paper, or drawn over every
## paper (the stamp rack), is not under one.
static func _under_a_paper(main: Control, found: Variant, rect: Rect2) -> bool:
	if found is Control:
		var control := found as Control
		if not (main.desk_view.is_ancestor_of(control) or main.hall.is_ancestor_of(control)):
			return false
	elif not found is Rect2:
		return false
	# Every paper showing: those laid at the desk, and the books, which lie
	# over the whole screen.
	var showing: Array[Control] = []
	for node: Node in main.get_tree().get_nodes_in_group(Paper.GROUP):
		var paper := node as Control
		if paper != null and main.is_ancestor_of(paper) and paper.is_visible_in_tree():
			showing.append(paper)
	for paper: Control in showing:
		if found is Control and (paper == found or paper.is_ancestor_of(found as Control)):
			return false
	for paper: Control in showing:
		if paper.get_global_rect().has_point(rect.get_center()):
			return true
	return false


## The part of someone in the hall that a returned party's card, or someone
## standing in front of them, does not cover, so the ring goes round what can
## be seen and clicked: the biggest strip of them to one side of, above or
## below what is over them.
static func _clear_of_cards(main: Control, rect: Rect2, figure: Control = null) -> Rect2:
	var best := rect
	for card: Variant in main.hall.waiting_cards() + main.hall.figures_over(figure):
		var over := (card as Control).get_global_rect().grow(4.0)
		if not (card as Control).is_visible_in_tree() or not over.intersects(best):
			continue
		var strips: Array[Rect2] = [
			Rect2(best.position, Vector2(over.position.x - best.position.x, best.size.y)),
			Rect2(Vector2(over.end.x, best.position.y), Vector2(best.end.x - over.end.x, best.size.y)),
			Rect2(best.position, Vector2(best.size.x, over.position.y - best.position.y)),
			Rect2(Vector2(best.position.x, over.end.y), Vector2(best.size.x, best.end.y - over.end.y))]
		var widest := Rect2()
		for strip: Rect2 in strips:
			if strip.size.x > 6.0 and strip.size.y > 6.0 and strip.get_area() > widest.get_area():
				widest = strip
		if widest.has_area():
			best = widest
	return best


static func _rect_of(found: Variant) -> Rect2:
	if found is StampBox and (found as Control).is_visible_in_tree():
		return (found as StampBox).box_rect()
	if found is Control and (found as Control).is_visible_in_tree():
		return (found as Control).get_global_rect()
	if found is Rect2:
		return found
	return Rect2()


## The view a thing is in now: a slip is in the tray on the desk until it
## is pinned, and then on the board in the hall; both are in the base view.
static func _home(main: Control, key: String, listed: String) -> String:
	if key.begins_with("slip:"):
		if str(main.layout.slip(key.get_slice(":", 1)).get("state", "")) == "taken":
			# Someone has taken it to the counter: it is on no cork to go to.
			return "any"
		return "desk"
	match key:
		"infirmary_keeper":
			# In a talk with her, she is here; the order book opens over the talk.
			return "talk" if str(main.counter().get("id", "")) == StaffNames.id_in("infirmary_keeper") else listed
		"loose_thing":
			var loose := _loose(main)
			if loose.is_empty():
				return "any"
			# On the desk or the counter; or only under it, fallen or stored.
			return "desk" if loose.any(func(row: Dictionary) -> bool:
				return str((main.layout.desk.get("item:%d" % int(row["uid"]), {}) as Dictionary).get("under", "")).is_empty()) \
				else "shelf"
		"appraise_circle":
			return "magic_room" if _holding_thing(main) else "any"
		"store_plate":
			# Any store's plates will do: the one the clerk is in.
			return main.view_manager.current() if main.stores.has(main.view_manager.current()) else listed
		"crate":
			# Carried already: nowhere to go for it.
			return "any" if main.hands.carrying_crate else listed
		"store_place":
			if not _holding_thing(main):
				return "any"
			# Loot to the Cellar, the rest to the Armoury (the crib book's rule).
			var uid := int(main.hands.next_item().get("uid", -1))
			for row: Dictionary in main.sim.view()["armoury"]:
				if int(row["uid"]) == uid:
					return "cellar" if str(row["kind"]) == "loot" else "armoury"
			return "armoury"
	if key.begins_with("chat:") and not OptionTags._asking(key.get_slice(":", 1), main.sim.view()).is_empty():
		# Waiting on an answer, they cannot be talked to: no way leads there.
		return "any"
	if key.begins_with("person:") or key.begins_with("chat:"):
		# Someone spending the day in a room is found there.
		for row: Dictionary in main.sim.view()["hall"]:
			if str(row["id"]) == key.get_slice(":", 1):
				var where: Variant = HallwayView.SIM_ROOMS.find_key(str(row.get("room", "hall")))
				return str(where) if where != null and main.rooms.has(str(where)) else "desk"
	return listed


## The things lying loose on the counter and the desk top, not in hand,
## the ones not yet appraised first.
static func _loose(main: Control) -> Array:
	var held: Array[int] = main.hands.held_uids()
	var out: Array = (main.sim.view()["armoury"] as Array).filter(func(row: Dictionary) -> bool:
		return bool(row["in_store"]) and str(row["room"]) in ["counter", "desk"] and not held.has(int(row["uid"])))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return not bool(a.get("appraised", false)) and bool(b.get("appraised", false)))
	return out


## Whether a thing of the guild's is in hand, to be carried somewhere.
static func _holding_thing(main: Control) -> bool:
	var item: Dictionary = main.hands.next_item()
	return str(item.get("kind", "")) == "thing"


## The arrow out of a talk or a paper: Esc.
static func leave(main: Control) -> Dictionary:
	return {"key": "put_down", "rect": _on(main, BACK_WAY), "mark": "tick", "way": true, "press": "Esc", "heading": "left"}


## The thing a key names: a Control, a Rect2 on screen, or null.
static func _thing(main: Control, kind: String, id: String, now: String) -> Variant:
	var hall: HallScene = main.hall
	match kind:
		"guide":
			return hall.guide_figure() if now == "desk" else null
		"question_sheet":
			return _next_line(main)
		"sheet":
			# The next line, but only while it is this person at the counter.
			return _next_line(main) if str(main._counter.get("id", "")) == id else null
		"ask":
			return _on_sheet(main, "Choice_%s" % id.replace(":", "_"))
		"ask_of":
			# Asked only of this person (<id>:<topic>): with someone else at
			# the counter, the line that ends that talk is rung instead.
			if main.counter().is_empty():
				return null
			if str(main.counter().get("id", "")) == id.get_slice(":", 0):
				return _on_sheet(main, "Choice_%s" % id.get_slice(":", 1))
			return _on_sheet(main, "Choice_goodbye")
		"node":
			if id.begins_with("Choice_") and (main.question_sheet.is_visible_in_tree() or main.exam_sheet.is_visible_in_tree()):
				var line := _on_sheet(main, id)
				if line != null:
					return line
			var named := _named(main, id)
			if named == null:
				var anywhere := _on_open_paper(main, id)
				return _toward_page(anywhere) if anywhere != null else null
			return named
		"chat":
			# The person, while their list would offer Talk: nobody waiting
			# on an answer from the desk.
			if OptionTags._asking(id, main.sim.view()).is_empty():
				return _thing(main, "person", id, now)
			return null
		"file":
			# Their folder on the shelf under the desk.
			return main.shelf_view.spine_for(id) if now == "shelf" else null
		"tag":
			return main.option_tags.tag_for(id) if main.option_tags.is_open() else null
		"press":
			return _press(main, id.get_slice(":", 0), id.get_slice(":", 1) if id.contains(":") else "")
		"tone_dial":
			return main.question_sheet.dial
		"file_shelf":
			return main.shelf_view.get_node_or_null("Title_roster")
		"sign_up_form":
			return _next_on_sign_up(main)
		"posting_form":
			return _next_on_posting(main)
		"dispatch_form":
			return _next_on_dispatch(main)
		"debrief_sheet":
			var line: Variant = _next_line(main)
			if line != null and main.debrief_dialog.is_visible_in_tree():
				return line
			# A written report, or a debrief with nothing left to ask: it is filed.
			var file_it := _named(main.debrief_dialog, "CloseDebrief")
			return file_it if file_it != null else main.debrief_dialog
		"send_chit":
			return main.send_chit
		"search_order":
			return main.search_order
		"stamp_rack":
			return main.stamp_rack
		"slip_tray":
			return main.desk_view.find_child("TraySlips", true, false)
		"bare_cork":
			return _bare_cork(main) if now == "board" else null
		"candles":
			return main.desk_view.candles
		"snuffer":
			return main.desk_view.end_day
		"slate":
			return main.desk_view.quota
		"the_board":
			return main.board_view.find_child("Cork", true, false) if now == "board" else main.desk_view.board
		"loose_thing":
			# A thing lying at the counter's end of the desk or on it, or fallen
			# or stored under it, not in hand.
			for row: Dictionary in _loose(main):
				var places: Array = ["CounterThing_%d", "DeskThing_%d"] if now == "desk" \
					else ["FloorThing_%d", "DrawerThing_%d"] if now == "shelf" else []
				var under: Control = main.desk_view if now == "desk" else main.shelf_view
				for place: String in places:
					var thing := _named(under, place % int(row["uid"]))
					if thing != null:
						return thing
			return null
		"appraise_circle":
			if now != "magic_room":
				return null
			# Something not yet appraised lying in the circle opens its order;
			# with a thing in hand, the circle takes it.
			for row: Dictionary in main.sim.view()["armoury"]:
				if bool(row["in_store"]) and str(row["room"]) == "magic_room" and not bool(row.get("appraised", false)) \
						and not main.hands.held_uids().has(int(row["uid"])):
					var lying := main.magic_room_view.find_child("CircleThing_%d" % int(row["uid"]), true, false) as Control
					if lying != null:
						return lying
			return main.magic_room_view.find_child("Circle", true, false) if _holding_thing(main) else null
		"crate":
			return main.shelf_view.crate if now == "shelf" and not main.hands.carrying_crate else null
		"store_plate":
			var shelves := main.stores.get(now) as StoreView
			return _named(shelves, "Plate_*") if shelves != null else null
		"store_place":
			var store := main.stores.get(now) as StoreView
			return store.free_cell() if store != null and _holding_thing(main) else null
		"drawer":
			return main.shelf_view.get_node_or_null("BookDrawer")
		"tracking_book":
			return main.shelf_view.tracking_book
		"cash_box":
			return main.shelf_view.desk_budget
		"crib_book":
			return main.shelf_view.crib_book
		"infirmary_keeper":
			var keeper := StaffNames.id_in("infirmary_keeper")
			if now == "talk":
				# Talking with her: she is clicked where she stands in the talk.
				return main.talk_view.figure_of(keeper)
			var ward := main.rooms.get("infirmary") as RoomView
			return ward.person_for(keeper) if ward != null and now == "infirmary" else null
		"stairs", "yard_door", "magic_door", "infirmary_door":
			return main.hallway_view.door_for(str(DOORS[kind]))
		"haggle_scale":
			for bar: Node in main.find_children("HaggleBar", "", true, false):
				if (bar as Control).is_visible_in_tree():
					return bar
		"trader":
			for trader: Dictionary in main.sim.view().get("traders", []):
				return hall.figure_for("trader", str(trader["id"]))
		"applicant":
			for applicant: Dictionary in main.sim.view()["applicants"]:
				return main.talk_view.figure_of(str(applicant["id"])) if now == "talk" else hall.figure_for("applicant", str(applicant["id"]))
		"anyone":
			# Whoever is in the hall, the first of them.
			if now == "desk":
				var view: Dictionary = main.sim.view()
				var other: Control = null
				for row: Dictionary in view["hall"]:
					var person: Control = hall.person_for(str(row["id"]))
					if person == null or not person.is_visible_in_tree():
						continue
					# Not, for choice, someone waiting on an answer: their
					# tags offer no Talk.
					if OptionTags._asking(str(row["id"]), view).is_empty():
						return person
					other = person
				return other
			return null
		"a_table":
			return Rect2(hall.table_top(0) - Vector2(60, 30), Vector2(120, 60)) if now == "desk" else null
		"the_door":
			return Rect2(hall.global_position + HallScene.DOOR * S - Vector2(45, 150), Vector2(90, 150)) if now == "desk" else null
		"person":
			if now == "talk":
				return main.talk_view.figure_of(id)
			if main.rooms.has(now):
				var room := main.rooms[now] as RoomView
				return room.person_for(id) if room != null else null
			return hall.person_for(id) if now == "desk" else null
		"party":
			return hall.waiting_card_for(int(id)) if now == "desk" else null
		"waiting_party":
			# Whichever returned party has not been heard yet.
			for party: Dictionary in main.sim.view().get("waiting_debrief", []):
				if now == "desk" and hall.waiting_card_for(int(party["id"])) != null:
					return hall.waiting_card_for(int(party["id"]))
		"client":
			return main.talk_view.figure_of(id) if now == "talk" else hall.client_for(id) if now == "desk" else null
		"slip":
			match now:
				"desk":
					# In the tray on the desk; else pinned, on the small board, or
					# not shown there: the board itself.
					var in_tray: Control = main.desk_view.find_child("DeskSlip_%s" % id, true, false)
					if in_tray != null:
						return in_tray
					var small: Control = main.desk_view.board.small_slip(id)
					var pinned: bool = (main.sim.view()["board"] as Array).any(func(quest: Dictionary) -> bool: return str(quest["id"]) == id)
					if small == null and pinned and str(main.layout.slip(id).get("state", "")) != "taken":
						return main.desk_view.board
					return small
				"board":
					return main.board_view.slip_on_cork(id)
	return null


# --- The next thing to click ---------------------------------------------------------


## A bit of the cork with nothing pinned over it, to pin a slip to.
static func _bare_cork(main: Control) -> Variant:
	var cork := main.board_view.find_child("Cork", true, false) as Control
	var pinned := main.board_view.find_child("Pinned", true, false) as Control
	if cork == null or pinned == null:
		return cork
	var room := cork.get_global_rect().grow(-40.0)
	var spot := Vector2(150, 110)
	var y := room.position.y
	while y + spot.y <= room.end.y:
		var x := room.position.x
		while x + spot.x <= room.end.x:
			var here := Rect2(Vector2(x, y), spot)
			# Not under her note either, which lies over this corner.
			var free: bool = not main.guide.slip.get_global_rect().grow(30.0).intersects(here)
			for slip: Node in pinned.get_children():
				if (slip as Control).get_global_rect().grow(8.0).intersects(here):
					free = false
					break
			if free:
				return here
			x += 60.0
		y += 60.0
	return cork


## Something on screen by its node's name, that can still be clicked: not a
## button that is greyed, nor a box already ticked.
static func _named(under: Control, node_name: String) -> Control:
	if under == null or node_name.is_empty():
		return null
	for node: Node in under.find_children(node_name, "Control", true, false):
		var control := node as Control
		# On screen: a page turned past is parked far off, not hidden.
		if not control.is_visible_in_tree() or not control.get_viewport_rect().intersects(control.get_global_rect()):
			continue
		var button := control as BaseButton
		if button != null and (button.disabled or (button.toggle_mode and button.button_pressed) or bool(button.get_meta("ringed", false))):
			continue
		return control
	return null


## The first line on the question sheet that can be asked.
static func _next_line(main: Control) -> Variant:
	if not main.question_sheet.is_visible_in_tree():
		return null
	for line: Button in main.question_sheet.lines_on_page():
		if not line.disabled and line.is_visible_in_tree():
			return line
	return null


## A line on the question sheet by its node's name: the line itself if it
## is on the page showing, or else the folded corner that turns toward its
## page; null when the sheet has no such line that can be clicked.
static func _on_sheet(main: Control, node_name: String) -> Control:
	# The question sheet in a talk, or the exam's sheet in its room.
	var sheet: Control = main.question_sheet if main.question_sheet.is_visible_in_tree() else main.exam_sheet
	if not sheet.is_visible_in_tree():
		return null
	for node: Node in sheet.find_children(node_name, "BaseButton", true, false):
		var line := node as BaseButton
		if line.disabled or bool(line.get_meta("ringed", false)) or line.is_queued_for_deletion():
			continue
		var turn := _toward_page(line)
		return turn if turn != null else _named(sheet, str(line.name))
	return null


## A thing on an open paper, on a page not shown: the corner that turns
## toward it. Null when it is on the page shown, or on no paper of pages.
static func _toward_page(thing: Control) -> Control:
	# The page is known by the block the thing is in.
	var block: Node = thing
	while block != null and not (block.get_parent() != null and block.get_parent().has_method("page_of")):
		block = block.get_parent()
	if block == null:
		return null
	var pages := block.get_parent()
	var page := int(pages.call("page_of", block))
	var shown := int(pages.get("shown"))
	if page < 0 or page == shown:
		return null
	var paper: Node = pages
	while paper != null and not paper.has_method("turn_to"):
		paper = paper.get_parent()
	return _named(paper as Control, "TurnOn" if page > shown else "TurnBack")


## The first control of that name on an open paper, on whatever page.
static func _on_open_paper(main: Control, node_name: String) -> Control:
	for node: Node in main.find_children(node_name, "Control", true, false):
		if (node as Control).is_visible_in_tree() and not node.is_queued_for_deletion():
			return node as Control
	return null


## Pressing a stamp in a box: the stamp on the rack until it is in hand,
## then the box. `stamp` is "seal" or a rank letter ("rank" for whichever
## is in hand, or the lowest); `box_name` picks the box, or the open
## paper's own seal box.
static func _press(main: Control, stamp: String, box_name: String) -> Variant:
	var box: StampBox = null
	if not box_name.is_empty():
		# A box on a page not shown: turn to it first.
		var anywhere := _on_open_paper(main, box_name)
		var turn := _toward_page(anywhere) if anywhere != null else null
		if turn != null:
			return turn
		box = _named(main, box_name) as StampBox
	elif stamp == "seal":
		box = main.seal_box_for_enter()
	else:
		box = _named(main, "FormRank") as StampBox
	if box == null or not box.can_press:
		return null
	var held: String = main.stamp_hand.held
	var in_hand: bool = held == stamp or (stamp == "rank" and StampBox.RANKS.has(held))
	if in_hand:
		return box
	return main.stamp_rack.stamp_for(StampBox.RANKS[0] if stamp == "rank" else stamp)


## The form of whoever is at the counter, as the game has it.
static func _form(main: Control) -> Dictionary:
	var counter: Dictionary = main._counter
	if counter.is_empty():
		return {}
	var talk: Dictionary = main.sim.conversation_view(str(counter.get("key", "")))
	return talk.get("form", {})


static func _next_on_posting(main: Control) -> Variant:
	if not main.interview_dialog.is_visible_in_tree():
		return null
	var form := _form(main)
	if form.is_empty():
		return main.interview_dialog
	var next: Variant = null
	if not bool(form.get("open", false)):
		next = _next_line(main)
	elif int(form.get("party_size", 0)) == 0:
		next = _named(main.interview_dialog, "FormParty_%d" % int(main.sim.view()["party_min"]))
	elif str(form.get("rating", "")).is_empty():
		next = _press(main, str(form.get("claimed_rank", "rank")), "FormRank")
	elif int(form.get("agreed_reward", 0)) == 0:
		next = _named(main.question_sheet, "Choice_accept_fee")
		if next == null:
			next = _named(main.question_sheet, "Choice_talk_fee")
		if next == null:
			next = _next_line(main)
	else:
		next = _press(main, "seal", "PostForm")
	return next if next != null else main.interview_dialog


static func _next_on_sign_up(main: Control) -> Variant:
	if not main.sign_up_dialog.is_visible_in_tree():
		return null
	var form := _form(main)
	if form.is_empty():
		return main.sign_up_dialog
	var next: Variant = null
	if not bool(form.get("open", true)):
		next = _next_line(main)
	elif str(form.get("class", "")).is_empty():
		next = _named(main.sign_up_dialog, "FormClass_%s" % str(form.get("claimed_class", "")))
		if next == null:
			# Nothing claimed yet: ask, and failing that ring any.
			next = _next_line(main)
		if next == null:
			next = _named(main.sign_up_dialog, "FormClass_*")
	elif str(form.get("rating", "")).is_empty():
		next = _press(main, str(form.get("claimed_rank", "rank")), "FormRank")
	else:
		next = _press(main, "seal", "SignForm")
	return next if next != null else main.sign_up_dialog


static func _next_on_dispatch(main: Control) -> Variant:
	if not main.dispatch_form.is_visible_in_tree():
		# The job's slip on the desk (DS6): Call them over goes to the counter.
		var job_slip: Control = main.desk_view.job_slip
		if job_slip.is_visible_in_tree():
			return _named(job_slip, "CallThemOver")
		return null
	var seal: Variant = _press(main, "seal", "Stamp")
	if seal != null:
		return seal
	var state := main.dispatch_form.find_child("FormState", true, false) as Label
	var offer := _named(main.dispatch_form, "Offer")
	if offer != null and state != null and state.text.begins_with("Offer"):
		return offer
	if main.roster.is_visible_in_tree() and main.called_over().is_empty():
		for node: Node in main.roster.find_children("Roster_*", "BaseButton", true, false):
			var box := node as BaseButton
			if box.is_visible_in_tree() and not box.disabled and not box.button_pressed:
				return box
	return main.dispatch_form


# --- The way there -------------------------------------------------------------------


## The views from a view back to the hall, itself first.
static func _line_home(main: Control, view: String) -> Array[String]:
	var out: Array[String] = [view]
	while out[-1] != "desk" and out.size() < 6:
		var at := out[-1]
		out.append(str(REACHED_FROM.get(at, "hallway" if main.rooms.has(at) else "desk")))
	return out


## The arrow that leads from the view on screen toward a thing's view: the
## next step only, with the key that takes it. {} when the thing is here, or
## goes wherever the clerk goes, or is in a talk (which nobody walks to).
static func _way(main: Control, home: String, now: String) -> Dictionary:
	if home == now or home in ["any", "talk"]:
		return {}
	# A dispatch form left out for another job: it is put away first.
	if now == "talk" and not main._calling.is_empty() and main._counter.is_empty():
		var put_away := _named(main.dispatch_form, "PutAway")
		if put_away != null:
			return {"rect": put_away.get_global_rect(), "mark": "tick", "way": false, "press": "", "heading": ""}
	# A paper left lying open at the desk (a party's written report, say)
	# keeps the arrow keys from turning the view: Esc puts it down first.
	if now in ["desk", "shelf"] and main._counter.is_empty() and main._calling.is_empty() \
			and main._top_paper() != null:
		return {"rect": _on(main, BACK_WAY), "mark": "tick", "way": true, "press": "Esc", "heading": "left"}
	var down := _line_home(main, home)
	var at := down.find(now)
	if at <= 0 and now == "talk":
		# A debrief is not walked away from: it is filed.
		var file_it := _named(main.debrief_dialog, "CloseDebrief")
		if file_it != null:
			return {"rect": file_it.get_global_rect(), "mark": "tick", "way": false, "press": "", "heading": ""}
	if at <= 0:
		# Not on the way: step back toward the hall first. With a book or a
		# notice open, Esc is what puts it down.
		var up: bool = now == "shelf" and not main._any_dialog_open()
		return {"rect": _on(main, UP_WAY if up else BACK_WAY), "mark": "tick", "way": true,
			"press": "Up" if up else "Esc", "heading": "up" if up else "left"}
	var next := down[at - 1]
	match next:
		"desk":
			if now == "talk":
				# An empty close-up: Esc turns back to the desk.
				return {"rect": _on(main, BACK_WAY), "mark": "tick", "way": true, "press": "Esc", "heading": "left"}
		"shelf":
			return {"rect": _on(main, DOWN_WAY), "mark": "tick", "way": true, "press": "Down", "heading": "down"}
		"hallway":
			return {"rect": _on(main, RIGHT_WAY), "mark": "tick", "way": true, "press": "Right", "heading": "right"}
		"board":
			return {"rect": main.desk_view.board.get_global_rect(), "mark": "tick", "way": false, "press": "", "heading": ""}
	if main.rooms.has(next):
		var door: Control = main.hallway_view.door_for(next)
		if door != null:
			return {"rect": door.get_global_rect(), "mark": "tick", "way": false, "press": "", "heading": ""}
	return {}


## A place in the picture, as it is on screen.
static func _on(main: Control, place: Rect2) -> Rect2:
	return Rect2(main.get_global_transform() * place.position, place.size * main.get_global_transform().get_scale())
