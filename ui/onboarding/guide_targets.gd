extends RefCounted
## Where the outgoing clerk's marks go (onboarding build brief 8.2): a table
## from a target key to how the thing is found on screen. The keys are data
## (data/onboarding/targets.json lists them; a lesson's points_at uses them);
## the table is code and holds no content id. A key ending in :* carries a
## person's, party's or quest's id after the colon.
##
## Each key says the view its thing lives in and the mark it takes: a chalk
## "tick" beside a thing in the room, or a wax "tag" tied to a paper or a
## book. A thing in another view is marked on the way to it (WAYS).

const HallScene := preload("res://ui/hall_scene.gd")
const RoomView := preload("res://ui/views/room_view.gd")

const S := 3.0
## key: [the view it is in, the mark it takes].
const TABLE := {
	"guide": ["desk", "tick"],
	"desk_lip": ["desk", "tick"],
	"question_sheet": ["talk", "tag"],
	"tone_dial": ["talk", "tag"],
	"file_shelf": ["shelf", "tick"],
	"sign_up_form": ["talk", "tag"],
	"candles": ["desk", "tick"],
	"the_board": ["desk", "tick"],
	"posting_form": ["talk", "tag"],
	"dispatch_form": ["desk", "tag"],
	"drawer": ["shelf", "tick"],
	"tracking_book": ["shelf", "tag"],
	"snuffer": ["desk", "tick"],
	"stairs": ["hallway", "tick"],
	"debrief_sheet": ["talk", "tag"],
	"haggle_scale": ["talk", "tag"],
	"cash_box": ["shelf", "tag"],
	"slate": ["desk", "tick"],
	"hallway_arrows": ["desk", "tick"],
	"yard_door": ["hallway", "tick"],
	"magic_door": ["hallway", "tick"],
	"infirmary_door": ["hallway", "tick"],
	"send_chit": ["desk", "tag"],
	"search_order": ["desk", "tag"],
	"counter_kit": ["desk", "tick"],
	"trader": ["desk", "tick"],
	"a_table": ["desk", "tick"],
	"the_door": ["desk", "tick"],
	"crib_book": ["shelf", "tag"],
	"applicant": ["desk", "tick"],
	"person:*": ["desk", "tick"],
	"party:*": ["desk", "tick"],
	"slip:*": ["desk_top", "tag"],
	"client:*": ["desk", "tick"],
}
## The door each door key is.
const DOORS := {"stairs": "stairs", "yard_door": "training_yard", "magic_door": "magic_room", "infirmary_door": "infirmary"}
## Where the way on is marked, as a place in the picture: on the desk lip
## for what lies on or under the desk, at the hall's right edge for the
## hallway, at the foot of the desk top for the shelf under it.
const LIP_WAY := Rect2(900, 1002, 120, 30)
const HALLWAY_WAY := Rect2(1860, 420, 36, 120)
const SHELF_WAY := Rect2(900, 1026, 120, 30)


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
## "rect" (on screen), "mark" ("tick" or "tag"), "way" (true when it marks
## the way to another view)}, or {} when there is nowhere to put it.
static func find(main: Control, key: String, now: String) -> Dictionary:
	var row := row_of(key)
	if row.is_empty():
		return {}
	var found: Variant = _thing(main, key.get_slice(":", 0), key.get_slice(":", 1) if key.contains(":") else "", now)
	var rect := Rect2()
	if found is Control and (found as Control).is_visible_in_tree():
		rect = (found as Control).get_global_rect()
	elif found is Rect2:
		rect = found
	if rect.has_area():
		return {"key": key, "rect": rect, "mark": str(row[1]), "way": false}
	var way := _way(main, key, str(row[0]), now)
	if way.has_area():
		return {"key": key, "rect": way, "mark": "tick", "way": true}
	return {}


## The thing a key names: a Control, a Rect2 on screen, or null.
static func _thing(main: Control, kind: String, id: String, now: String) -> Variant:
	var hall: HallScene = main.hall
	match kind:
		"guide":
			return hall.guide_figure() if now == "desk" else null
		"desk_lip":
			return _on(main, LIP_WAY) if now == "desk" else null
		"question_sheet":
			return main.question_sheet
		"tone_dial":
			return main.question_sheet.dial
		"file_shelf":
			return main.shelf_view.get_node_or_null("Title_roster")
		"sign_up_form":
			return main.sign_up_dialog
		"posting_form":
			return main.interview_dialog
		"dispatch_form":
			return main.dispatch_form
		"debrief_sheet":
			return main.debrief_dialog
		"send_chit":
			return main.send_chit
		"search_order":
			return main.search_order
		"candles":
			return main.desk_view.candles
		"snuffer":
			return main.desk_view.end_day
		"slate":
			return main.desk_view.quota
		"the_board":
			return main.desk_view.board
		"counter_kit":
			return Rect2(hall.global_position + Vector2(150, HallScene.COUNTER_FEET_Y * S - 60), Vector2(240, 48)) if now == "desk" else null
		"drawer":
			return main.shelf_view.get_node_or_null("BookDrawer")
		"tracking_book":
			return main.shelf_view.tracking_book
		"cash_box":
			return main.shelf_view.desk_budget
		"crib_book":
			return main.shelf_view.crib_book
		"stairs", "yard_door", "magic_door", "infirmary_door":
			return main.hallway_view.door_for(str(DOORS[kind]))
		"hallway_arrows":
			return _on(main, HALLWAY_WAY) if now == "desk" else null
		"haggle_scale":
			for bar: Node in main.find_children("HaggleBar", "", true, false):
				if (bar as Control).is_visible_in_tree():
					return bar
		"trader":
			for trader: Dictionary in main.sim.view().get("traders", []):
				return hall.figure_for("trader", str(trader["id"]))
		"applicant":
			for applicant: Dictionary in main.sim.view()["applicants"]:
				return hall.figure_for("applicant", str(applicant["id"]))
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
			return hall.person_for(id)
		"party":
			return hall.waiting_card_for(int(id))
		"client":
			return main.talk_view.figure_of(id) if now == "talk" else hall.client_for(id)
		"slip":
			match now:
				"desk":
					return main.desk_view.board.small_slip(id)
				"desk_top":
					return main.desk_top_view.find_child("DeskSlip_%s" % id, true, false)
				"board":
					return main.board_view.slip_on_cork(id)
	return null


## The mark on the way to a thing that is in another view.
static func _way(main: Control, key: String, home: String, now: String) -> Rect2:
	var under_desk := home in ["desk_top", "shelf"]
	var down_the_hall: bool = home == "hallway" or main.rooms.has(home)
	if now == "desk" and under_desk:
		# A slip pinned on the board is on the board, not on the desk.
		return _on(main, LIP_WAY)
	if now == "desk" and down_the_hall:
		return _on(main, HALLWAY_WAY)
	if now == "desk_top" and home == "shelf":
		return _on(main, SHELF_WAY)
	if now == "hallway" and main.rooms.has(home):
		var door: Control = main.hallway_view.door_for(home)
		return door.get_global_rect() if door != null else Rect2()
	return Rect2()


## A place in the picture, as it is on screen.
static func _on(main: Control, place: Rect2) -> Rect2:
	return Rect2(main.get_global_transform() * place.position, place.size * main.get_global_transform().get_scale())
