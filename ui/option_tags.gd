extends Control
## The tags beside a clicked person (MNU-1, MNU-2, MNU-4): small paper labels,
## one per option, numbered. Number keys pick one; Esc or a click elsewhere
## closes them. They open to the person's right, or to their left near the
## right edge, and always wholly inside the picture.
##
## Every tag is free and in black ink: what is stamped is done with the
## guild seal on its paper (L3). Every tag is greyed once the campaign is over. Each keeps the node
## name of the front-desk card button it replaces (D14).
##
## What is offered comes from options_for(), from the public view only.

signal chosen(option_id: String, kind: String, person_id: String)

const UiKit := preload("res://ui/ui_kit.gd")

## Nothing that can be clicked sits closer than this to the picture's edge.
const EDGE := 24.0
const GAP := 6.0

## The person the tags are open for.
var kind: String = ""
var person_id: String = ""

var _column: VBoxContainer
var _options: Array[Dictionary] = []


func _init() -> void:
	name = "OptionTags"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_column = UiKit.vbox(4)
	_column.name = "Tags"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)


## The options for a clicked person, from the public view only. kind is
## "adventurer" (in the hall, or at the counter asking for work or a word),
## "party" (a returned party's bubble), "client", "applicant", "trader" or
## "kin" (someone come about a death, by the dead's id), "visitor" (the
## plot's visitor, by the visit's id); or a slip: "desk_slip" (in the slip tray), "board_slip" (pinned) or
## "lapsed_slip" (grey on the board). A view carrying "calling" ({"quest",
## "called"}, from the screen: a dispatch form is out) adds Call over or Send
## back on adventurers.
## Each is {"id", "label", "stamps", "enabled", "why", "node"}.
static func options_for(person_kind: String, id: String, view: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match person_kind:
		"guide":
			# The outgoing clerk, through the tutorial week: a word, and her book.
			out.append(_option("guide_talk", "Hear her out" if _guide_waits(view) else "Talk", "GuideTalk"))
			out.append(_option("crib_book", "Crib book", "GuideCribBook"))
		"adventurer":
			# With a dispatch form out on the desk, anyone can be called over to
			# the counter for the job, and sent back again (DSP-5).
			var calling: Dictionary = view.get("calling", {})
			if not calling.is_empty():
				var called: Array = calling["called"]
				if called.has(id):
					out.append(_option("send_back", "Send back", "SendBack_%s" % id))
				else:
					var over := _option("call_over", "Call over", "CallOver_%s" % id)
					if called.size() >= int(view["party_max"]):
						over["enabled"] = false
						over["why"] = "The counter takes %d at most." % int(view["party_max"])
					out.append(over)
			var asking := _asking(id, view)
			if asking.is_empty():
				out.append(_option("talk", "Talk", "Talk_%s" % id))
			elif str(asking["kind"]) == "story":
				out.append(_option("hear", "Hear them out", "HearStory_%s" % id))
			else:
				out.append(_option("answer", "Hear them out" if str(asking.get("kind", "work")) == "farewell" else "Answer",
					"AnswerRequest_%s" % id))
			out.append(_option("file", "File", "OpenFile_%s" % id))
			# Sending someone to a room for the day, on a chit (R3); and, in a
			# room, calling them up to the counter (CTR-11).
			var row := _hall_row(id, view)
			if bool(row.get("available", false)):
				out.append(_option("send_to", "Send to...", "SendTo_%s" % id))
			if _in_a_room(view):
				out.append(_option("come_to_desk", "Come to the desk", "ComeToDesk_%s" % id))
		"bed":
			# At a bedside in the Infirmary (ROM-5). With the rooms automatic
			# (K8) she sees to them herself, and the temple may be sent for.
			var row := _infirmary_row(id, view)
			var room: Dictionary = view.get("infirmary", {})
			if bool(room.get("automatic", false)):
				var people: Dictionary = (room.get("temple_heal", {}) as Dictionary).get("people", {})
				if str(people.get(id, "-")).is_empty():
					out.append(_option("bed_temple_heal", "Temple", "BedTemple_%s" % id))
			else:
				out.append(_option("bed_assess", "Assess", "BedAssess_%s" % id))
				out.append(_option("bed_treat", "Treat", "BedTreat_%s" % id))
			if bool(row.get("held", false)) and not bool(row.get("signed_fit", false)):
				out.append(_option("bed_sign_fit", "Sign fit", "BedSignFit_%s" % id))
			out.append(_option("send_home", "Send home", "BedSendHome_%s" % id))
			if not limb_for(row, view).is_empty():
				out.append(_option("fit_limb", "Fit limb", "BedFitLimb_%s" % id))
			out.append(_option("sit_with", "Sit with", "BedSitWith_%s" % id))
		"staff":
			# Talk to them where they work (R8; RM-5): a scene of their story
			# waiting is heard first.
			out.append(_option("staff_talk", "Hear them out" if _scene_waits(view, id) else "Talk", "StaffTalk_%s" % id))
			if id == StaffNames.id_in("infirmary_keeper"):
				out.append(_option("order_book", "Her order book", "OrderBook"))
			elif id == StaffNames.id_in("visiting_examiner"):
				for result: Dictionary in (view.get("examiner", {}) as Dictionary).get("results", []):
					if not bool(result.get("argued", false)):
						out.append(_option("argue", "Argue the result for %s" % result["name"], "Argue_%d" % int(result["run_id"])))
						break
		"party":
			out.append(_option("debrief", "Debrief", "Debrief_%s" % id))
		"client":
			var seen := _seen(view["desk"], id)
			out.append(_option("see_client", "Carry on" if seen else "See client", "SeeClient_%s" % id))
			out.append(_option("turn_away_client", "Turn away", "Reject_%s" % id))
		"applicant":
			var seen := _seen(view["applicants"], id)
			out.append(_option("see_applicant", "Carry on" if seen else "See applicant", "SeeApplicant_%s" % id))
			out.append(_option("turn_away_applicant", "Turn away", "TurnAway_%s" % id))
		"trader":
			out.append(_option("trade", "Trade", "Trade_%s" % id))
			out.append(_option("send_away", "Send away", "SendAway_%s" % id))
		"kin":
			# Someone come about a death (KinVisits): id is the dead's.
			out.append(_option("hear_kin", "Hear them out", "HearKin_%s" % id))
		"visitor":
			# The plot's visitor (PlotVisits): id is the visit's.
			out.append(_option("hear_visitor", "Hear them out", "HearVisitor_%s" % id.validate_node_name()))
		"desk_slip":
			# A posted slip in the slip tray (L4).
			out.append(_option("pick_up", "Take in hand", "PickUp_%s" % id))
			out.append(_option("pin_up", "Pin to the board", "PinUp_%s" % id))
			out.append(_option("dispatch_slip", "Dispatch", "Dispatch_%s" % id))
		"board_slip":
			# A slip pinned on the board (BRD-10).
			out.append(_option("take_down", "Take down", "TakeDown_%s" % id))
			out.append(_option("dispatch_slip", "Dispatch", "Dispatch_%s" % id))
		"waiting_form":
			# The form out on the desk lip, for a dispatch or a search.
			out.append(_option("back_to_form", "Back to the form", "BackToForm"))
			out.append(_option("put_away_form", "Put it away", "PutAwayForm"))
		"lapsed_slip":
			# A lapsed slip, grey on the board (BRD-11).
			out.append(_option("bin", "Into the basket", "Bin_%s" % id))
	var over: bool = view["campaign_over"]
	var slots := int(view["slots_left"])
	for option: Dictionary in out:
		if over:
			option["enabled"] = false
			option["why"] = "The campaign is over."
		elif option["stamps"] and slots <= 0:
			option["enabled"] = false
			option["why"] = "No time slots are left today."
	return out


## Someone's row in the hall view, or {}.
static func _hall_row(id: String, view: Dictionary) -> Dictionary:
	for row: Dictionary in view.get("hall", []):
		if str(row["id"]) == id:
			return row
	return {}


## Someone's row in the infirmary view (in a bed, kept back, or on file), or {}.
static func _infirmary_row(id: String, view: Dictionary) -> Dictionary:
	var room: Dictionary = view.get("infirmary", {})
	for group: String in ["beds", "held", "on_file"]:
		for row: Dictionary in room.get(group, []):
			if str(row["id"]) == id:
				return row
	return {}


## A limb in store that would help one of their known conditions, or {}.
static func limb_for(row: Dictionary, view: Dictionary) -> Dictionary:
	for cond: Dictionary in row.get("conditions", []):
		if not str(cond.get("fitted", "")).is_empty():
			continue
		for entry: Dictionary in view.get("armoury", []):
			if entry["in_store"] and (entry.get("restores", []) as Array).has(str(cond["id"])):
				return entry
	return {}


## Whether the clerk is in a room with staff, not at the desk.
static func _in_a_room(view: Dictionary) -> bool:
	return str(view.get("where", "desk")) in ["infirmary", "testing_room", "training_yard", "magic_room", "cellar"]


## Whether the outgoing clerk has something of her own to say. The screen
## puts onboarding_view()["guide"] in the view it offers tags from.
static func _guide_waits(view: Dictionary) -> bool:
	return bool((view.get("guide", {}) as Dictionary).get("has_word", false))


static func _option(id: String, label: String, node: String, stamps: bool = false) -> Dictionary:
	return {"id": id, "label": label, "stamps": stamps, "enabled": true, "why": "", "node": node}


## What someone at the counter wants: {"kind": "story"} for a word, their
## request for work or about someone, or {} for nothing.
static func _asking(id: String, view: Dictionary) -> Dictionary:
	for story: Dictionary in view["stories"]:
		if str(story["id"]) == id:
			return {"kind": "story"}
	for request: Dictionary in view["requests"]:
		if str(request["id"]) == id:
			return {"kind": str(request.get("kind", "work"))}
	return {}


static func _seen(rows: Array, id: String) -> bool:
	for row: Dictionary in rows:
		if str(row["id"]) == id:
			return bool(row.get("seen", false))
	return false


## Opens the tags beside `around`, the clicked person's rectangle on screen.
func open_for(person_kind: String, id: String, options: Array[Dictionary], around: Rect2) -> void:
	kind = person_kind
	person_id = id
	_options.assign(options)
	UiKit.clear(_column)
	for i: int in range(options.size()):
		_column.add_child(_tag(i, options[i]))
	visible = true
	_column.reset_size()
	var tag_size := _column.get_combined_minimum_size()
	var picture := get_rect()
	# `around` is on screen; the tags are placed in the stage's own pixels,
	# which a taller or wider window sets off from the screen's.
	around.position -= get_global_rect().position - picture.position
	var at := Vector2(around.end.x + GAP, around.position.y + around.size.y * 0.15)
	if at.x + tag_size.x > picture.end.x - EDGE:
		at.x = around.position.x - GAP - tag_size.x
	at.x = clampf(at.x, picture.position.x + EDGE, picture.end.x - EDGE - tag_size.x)
	at.y = clampf(at.y, picture.position.y + EDGE, picture.end.y - EDGE - tag_size.y)
	_column.position = at.round()


func close() -> void:
	visible = false
	UiKit.clear(_column)
	_options = []


func is_open() -> bool:
	return visible


## The tag for an option, while the tags are open; null if it is not offered.
func tag_for(option_id: String) -> Button:
	for i: int in range(_options.size()):
		if str(_options[i]["id"]) == option_id and i < _column.get_child_count():
			return _column.get_child(i) as Button
	return null


## Picks an option by its place, as its number key does.
func pick(index: int) -> void:
	if index < 0 or index >= _options.size() or not bool(_options[index]["enabled"]):
		return
	var option_id := str(_options[index]["id"])
	var picked_kind := kind
	var picked_id := person_id
	close()
	chosen.emit(option_id, picked_kind, picked_id)


## A paper tag: its words, with no number (UX-G1). Number keys still pick
## in order.
func _tag(index: int, option: Dictionary) -> Button:
	var label := str(option["label"])
	# Every tag is free and in black ink: stamping is done with the seal (L3).
	var tag := UiKit.button(label, str(option["node"]))
	var ink := UiKit.INK
	var paper := UiKit.paper_style(0, Color(0.976, 0.949, 0.886))
	paper.border_color = Color(ink, 0.75)
	paper.set_border_width_all(1)
	paper.border_width_left = 4
	paper.content_margin_left = 10
	paper.content_margin_right = 12
	paper.content_margin_top = 3
	paper.content_margin_bottom = 4
	var lit := paper.duplicate() as StyleBoxFlat
	lit.bg_color = Color(1, 0.97, 0.9)
	var faded := paper.duplicate() as StyleBoxFlat
	faded.bg_color = Color(0.9, 0.87, 0.8, 0.85)
	faded.border_color = Color(ink, 0.3)
	tag.add_theme_stylebox_override("normal", paper)
	tag.add_theme_stylebox_override("hover", lit)
	tag.add_theme_stylebox_override("pressed", lit)
	tag.add_theme_stylebox_override("hover_pressed", lit)
	tag.add_theme_stylebox_override("disabled", faded)
	tag.add_theme_color_override("font_pressed_color", ink)
	tag.add_theme_color_override("font_hover_pressed_color", ink)
	tag.add_theme_font_size_override("font_size", UiKit.fs(14))
	tag.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tag.disabled = not bool(option["enabled"])
	tag.tooltip_text = str(option["why"])
	tag.pressed.connect(func() -> void: pick(index))
	return tag


## Number keys pick a tag; Esc, or a click anywhere else, closes them. The
## click still goes on to whatever it was on.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
		elif key.keycode >= KEY_1 and key.keycode <= KEY_9:
			pick(key.keycode - KEY_1)
			get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and not _column.get_global_rect().has_point(click.global_position):
		close()


## True if this member of staff has a scene of their story waiting (R8).
static func _scene_waits(view: Dictionary, staff_id: String) -> bool:
	for row: Variant in (view.get("rooms", {}) as Dictionary).values():
		var keeper: Dictionary = (row as Dictionary).get("staff", {})
		if str(keeper.get("id", "")) == staff_id:
			return bool(keeper.get("scene", false))
		for helper: Dictionary in (row as Dictionary).get("helpers", []):
			if str(helper["id"]) == staff_id:
				return bool(helper.get("scene", false))
	return false

