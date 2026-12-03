extends GutTest
## The fit test (SCL-8, with WIN-5, WIN-6 and SCL-4). Each paper is opened
## through the screen with the most the data allows on it, and every control
## on it is walked once the layout settles:
## - it lies inside the 1280 by 720 picture, or inside a scrolling area whose
##   own frame does;
## - nothing that can be clicked is within 16 pixels of the picture's edge;
## - no label clips or shortens its text, and none is narrower than its text;
## - so everything in a sheet's head and foot is on screen without scrolling.
## The picture is always laid out at 1280 by 720 and scaled to the window, so
## there is no second size to lay out (D6): the stretch settings are checked
## instead, in test_window_fit.gd.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const OptionTags := preload("res://ui/option_tags.gd")

## Nothing that can be clicked sits this close to the picture's edge.
const EDGE := 16.0

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data({"examiner.months_between": 1})
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


## Waits for the layout to settle, then walks every visible control under root.
func _check(root: Control, what: String) -> void:
	await wait_process_frames(5)
	assert_true(root.is_visible_in_tree(), "%s is open" % what)
	var walked := root.find_children("*", "Control", true, false).filter(
		func(node: Node) -> bool: return (node as Control).is_visible_in_tree())
	assert_gt(walked.size(), 2, "%s has controls to walk" % what)
	gut.p("%s: %d controls walked" % [what, walked.size()])
	var problems := _problems(root)
	assert_eq(problems.size(), 0, "%s fits the picture:\n%s" % [what, "\n".join(PackedStringArray(problems.slice(0, 15)))])


func _problems(root: Control) -> Array[String]:
	var picture := main.get_global_rect().grow(0.5)
	var safe := main.get_global_rect().grow(-EDGE + 0.5)
	var out: Array[String] = []
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "Control", true, false))
	for node: Node in nodes:
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or not control.get_global_rect().has_area():
			continue
		var rect := control.get_global_rect()
		var frame := _scroll_frame(control, root)
		var where := "%s (%s)" % [str(root.get_path_to(control)), control.get_class()]
		if frame.has_area():
			if not picture.encloses(frame):
				out.append("%s scrolls in a frame off the picture: %s" % [where, frame])
		elif not picture.encloses(rect):
			out.append("%s is off the picture: %s" % [where, rect])
		var shown := rect.intersection(frame) if frame.has_area() else rect
		if _clickable(control) and shown.has_area() and not safe.encloses(shown):
			out.append("%s is within %d pixels of the edge: %s" % [where, EDGE, shown])
		if control is Label:
			out.append_array(_label_problems(control as Label, where))
		if control is Button and (control as Button).clip_text:
			out.append("%s clips its text" % where)
	return out


## The frame of the nearest scrolling area this control sits in, or of a
## control that clips what is in it (as the hall clips its art), or an empty
## rect if it sits in neither.
func _scroll_frame(control: Control, root: Control) -> Rect2:
	var up := control.get_parent()
	while up != null and up != root.get_parent():
		if up is ScrollContainer or (up is Control and (up as Control).clip_contents):
			return (up as Control).get_global_rect()
		up = up.get_parent()
	return Rect2()


func _clickable(control: Control) -> bool:
	return control is BaseButton or control is TextEdit or control is LineEdit


func _label_problems(label: Label, where: String) -> Array[String]:
	var out: Array[String] = []
	if label.clip_text:
		out.append("%s clips its text" % where)
	if label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
		out.append("%s shortens its text" % where)
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		for line: String in label.text.split("\n"):
			var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if width > label.size.x + 1.0:
				out.append("%s: \"%s\" is %d wide in a box %d wide" % [where, line, width, label.size.x])
	return out


func _first_in_hall() -> Dictionary:
	return main.sim.view()["hall"][0]


# --- The papers ---------------------------------------------------------------------


func test_the_picture_is_1280_by_720() -> void:
	assert_eq(main.size, Vector2(1280, 720))


func test_the_walk_finds_what_does_not_fit() -> void:
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	main.add_child(holder)
	var off := UiKit.label("Off the picture")
	off.position = Vector2(1260, 700)
	holder.add_child(off)
	var cut := UiKit.label("A label much longer than its box")
	cut.clip_text = true
	cut.position = Vector2(400, 300)
	cut.size = Vector2(40, 20)
	holder.add_child(cut)
	var edge := UiKit.button("Too near", "TooNear")
	edge.position = Vector2(4, 300)
	holder.add_child(edge)
	await wait_process_frames(2)
	var problems := _problems(holder)
	assert_true(problems.any(func(p: String) -> bool: return p.contains("off the picture")), str(problems))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("clips its text")), str(problems))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("pixels of the edge")), str(problems))
	holder.queue_free()


func test_the_adventurer_file_at_its_longest() -> void:
	var view := H.worst_file_view(main.sim.view())
	var entry := H.worst_file_entry(_first_in_hall(), main.sim.data)
	main.file_dialog.open_file(entry, view)
	await _check(main.file_dialog, "the adventurer file")
	for order: String in ["FileRank", "SitWith", "OrderExam", "Nominate", "Petition", "Argue_900", "CloseFile"]:
		assert_not_null(main.file_dialog.find_child(order, true, false), "%s shows" % order)


func test_the_file_beside_a_talk_at_its_longest_and_f3_over_it() -> void:
	var view := H.worst_file_view(main.sim.view())
	var entry := H.worst_file_entry(_first_in_hall(), main.sim.data)
	main._on_talk(str(entry["id"]))
	var talk := main.sim.conversation_view(Simulation.chat_key(str(entry["id"])))
	main.notepad.show_conversation(H.padded_talk(talk, 60, 40))
	main.file_dialog.open_file(entry, view)
	await _check(main.notepad, "the notepad's first page")
	await _check(main.file_dialog, "the file beside the talk")
	assert_false(main.file_dialog.panel.get_global_rect().intersects(main.notepad.pad.get_global_rect()),
		"the file lies clear of the notepad")
	main.notepad.show_page(2)
	await _check(main.notepad, "the notepad's transcript")
	main.toggle_debug()
	await _check(main.debug_overlay, "the F3 overlay over the file")


func test_speech_bubbles_at_their_longest_at_every_counter_place() -> void:
	var id := str(_first_in_hall()["id"])
	main._on_talk(id)
	var long_line := {"speaker": "adventurer", "name": "Someone", "text": H.LONG_WORDS + " " + H.LONG_WORDS,
		"aside": "(they look at the door, then back at you, and say nothing more)", "index": 0, "can_recall": true}
	for x: float in [24.0, 300.0, main.hall.TALK_X, 1100.0, 1270.0]:
		main.bubbles.clear()
		for i: int in range(3):
			line_at(long_line, i)
			main.bubbles.say(long_line, Vector2(x, 150))
			main.bubbles.say(long_line, main.clerk_anchor(), true)
		await _check(main.bubbles, "the bubbles beside someone at %d" % x)
		assert_eq(main.bubbles.shown().size(), 3, "three stay")


func line_at(line: Dictionary, index: int) -> void:
	line["index"] = index


func test_the_posting_form_at_its_longest() -> void:
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	var key := Simulation.intake_key(quest_id)
	for round: int in range(6):
		for choice: Dictionary in main.sim.conversation_view(key).get("choices", []):
			if str(choice["id"]).begins_with("ask_") and not main.sim.conversation_view(key)["ended"]:
				main._on_choose(key, str(choice["id"]))
	var talk := H.padded_talk(main.sim.conversation_view(key), 60, 12)
	main.interview_dialog.show_view(talk, main.sim.view())
	main.notepad.show_conversation(talk)
	await _check(main.interview_dialog, "the posting form")
	await _check(main.notepad, "the notepad at the posting form")
	# With the client's file opened beside it, each takes half the desk.
	var entry := H.worst_file_entry(_first_in_hall(), main.sim.data)
	main.file_dialog.open_file(entry, H.worst_file_view(main.sim.view()))
	await _check(main.interview_dialog, "the posting form beside a file")
	await _check(main.file_dialog, "a file beside the posting form")
	assert_false(main.file_dialog.panel.get_global_rect().intersects(main.interview_dialog.panel.get_global_rect()),
		"side by side, not on top of each other")


func test_the_sign_up_form_at_its_longest() -> void:
	main._on_see_applicant("tamsin_ferrow")
	var key := Simulation.sign_up_key("tamsin_ferrow")
	for round: int in range(6):
		for choice: Dictionary in main.sim.conversation_view(key).get("choices", []):
			if str(choice["id"]).begins_with("ask_") and not main.sim.conversation_view(key)["ended"]:
				main._on_choose(key, str(choice["id"]))
	var talk := H.padded_talk(main.sim.conversation_view(key), 60, 12)
	main.sign_up_dialog.show_view(talk, main.sim.view())
	main.notepad.show_conversation(talk)
	await _check(main.sign_up_dialog, "the sign-up form")
	await _check(main.notepad, "the notepad at the sign-up form")


## Twenty in town and everything the data knows in the armoury.
func _crowded() -> Simulation:
	var people: Array = []
	for i: int in range(20):
		people.append(H.adventurer("a%02d" % i, ["Fighter", "Cleric", "Rogue", "Wizard"][i % 4], "D",
			{"name": "Bartholomew Ashdown-Pell the %dth" % (i + 3)}))
	var sim := H.quiet_sim({"visible_tags": ["beasts"]}, people)
	var ids: Array = main.sim.data.items.keys()
	ids.sort()
	for id: Variant in ids:
		sim._store(str(id))
	main.use_simulation(sim)
	return sim


func test_the_dispatch_form_with_twenty_in_town_and_every_item() -> void:
	var sim := _crowded()
	H.post(sim, "q1", "D")
	main.refresh()
	main._open_dispatch("q1", [])
	# Four at the counter, each with kit beside them and an answer by their name.
	for row: Dictionary in sim.view()["hall"]:
		if row["available"] and main.called_over().size() < 4:
			main.call_over(str(row["id"]))
	(main.dispatch_form.find_child("Offer", true, false) as BaseButton).pressed.emit()
	await _check(main.dispatch_form, "the dispatch form")


func test_the_search_order_with_twenty_in_town() -> void:
	var sim := _crowded()
	var party_id := H.post_and_dispatch(sim, ["a00"], 10)
	main.refresh()
	main._on_search_order(party_id)
	for row: Dictionary in sim.view()["hall"]:
		if row["available"] and main.called_over().size() < 4:
			main.call_over(str(row["id"]))
	await _check(main.search_order, "the search order")


func test_the_shelf_at_its_fullest() -> void:
	var people: Array = []
	for i: int in range(40):
		people.append(H.adventurer("a%02d" % i, ["Fighter", "Cleric", "Rogue", "Wizard"][i % 4], "D",
			{"name": "Bartholomew Ashdown-Pell the %dth" % (i + 3)}))
	var sim := H.quiet_sim({}, people)
	main.use_simulation(sim)
	for i: int in range(30, 40):
		sim._leave_guild(sim.find_adventurer("a%02d" % i), "quit")
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await main.go_to_shelf()
	await _check(main.shelf_view, "the shelf")
	var roster := main.shelf_view.find_child("Shelf_roster", true, false) as ScrollContainer
	assert_true(roster.get_h_scroll_bar().visible, "a full shelf scrolls sideways")


func test_the_stamp_rack_and_the_drawer() -> void:
	await _check(main.stamp_rack, "the stamp rack")
	await main.go_to_shelf()
	main.shelf_view.open_drawer(true)
	await _check(main.shelf_view.find_child("DrawerStamps", true, false), "the open drawer")


func test_the_board_with_many_slips_and_notices() -> void:
	var quests: Array = []
	for i: int in range(14):
		quests.append(H.quest("q%02d" % i, {"title": "The Long Business of the %dth Drowned Bell at Sallow Fen" % (i + 3)}))
	var data := H.custom_data(quests, [H.adventurer("a1", "Fighter", "D")],
		{"intake.min_slips_per_day": 14, "intake.max_slips_per_day": 14})
	var sim := Simulation.new(data, 1)
	main.use_simulation(sim)
	for client: Dictionary in sim.view()["desk"]:
		H.post_and_pin(sim, str(client["id"]), "D")
	main._pin_notice({"type": "examiner_visit", "name": "Thava Sorn", "start_day": 24})
	main.refresh()
	await main.go_to_board()
	await _check(main.board_view, "the board")
	await wait_process_frames(3)
	assert_eq(_problems(main.hands), [] as Array[String], "the hands fit the picture")


func test_the_desk_with_slips_in_the_tray_and_on_the_spike() -> void:
	var data := H.custom_data([H.quest("q1"), H.quest("q2"), H.quest("q3"), H.quest("q4"), H.quest("q5")],
		[H.adventurer("a1", "Fighter", "D")], {"intake.min_slips_per_day": 5, "intake.max_slips_per_day": 5})
	var sim := Simulation.new(data, 1)
	main.use_simulation(sim)
	for client: Dictionary in sim.view()["desk"]:
		H.post(sim, str(client["id"]), "D")
	main.refresh()
	main.take_slip(str(sim.desk_slips[0]))
	await _check(main.desk_view.slip_tray, "the slip tray")
	await wait_process_frames(3)
	assert_eq(_problems(main.hands), [] as Array[String], "a slip in hand fits the picture")


func test_the_hallway() -> void:
	await main.go_to_hallway(true)
	await _check(main.hallway_view, "the hallway")


func test_the_stores_with_every_item_and_long_labels() -> void:
	var sim := main.sim
	for item_id: Variant in sim.data.items:
		for wear: String in ["worn", "fine"]:
			sim._store(str(item_id), wear, "armoury")
			sim._store(str(item_id), wear, "cellar")
	for store: String in ["armoury", "cellar"]:
		for spot: Dictionary in StoreView.spots_of(store):
			main.layout.set_label(str(spot["key"]), "W".repeat(30))
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await main.go_to_hallway(true)
	for store: String in ["armoury", "cellar"]:
		await main.enter_room(store)
		var view: StoreView = main.stores[store]
		assert_gt(view.bays(), 1, "%s has bays" % store)
		await _check(view, "the %s, first bay" % store)
		view.show_bay(view.bays() - 1)
		await _check(view, "the %s, last bay" % store)
		main.view_manager.back()
		await wait_process_frames(1)


func test_the_desk_with_things_on_it_and_the_counter_and_the_crate() -> void:
	var sim := main.sim
	for item_id: Variant in sim.data.items:
		sim._store(str(item_id))
	for i: int in range(8):
		sim._store("healing_draught", "sound", "counter")
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await _check(main.desk_view.find_child("DeskThings", true, false), "the things on the desk")
	await _check(main.desk_view.find_child("CounterThings", true, false), "the things on the counter")
	main.take_crate()
	await wait_process_frames(3)
	assert_eq(_problems(main.hands), [] as Array[String], "the crate in both hands fits")


func test_the_stock_ledger_with_everything() -> void:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	view["armoury"] = H.every_item(main.sim.data)
	main.armoury_dialog.open_for(view)
	await _check(main.armoury_dialog, "the stock ledger")


func test_a_debrief_at_its_longest() -> void:
	var people: Array = []
	for i: int in range(4):
		people.append(H.adventurer("a%d" % i, ["Fighter", "Cleric", "Rogue", "Wizard"][i], "D",
			{"name": "Bartholomew Ashdown-Pell the %dth" % (i + 3)}))
	var sim := H.quiet_sim({"distance_days": 1, "work_days": 1, "visible_tags": ["beasts"]}, people)
	main.use_simulation(sim)
	main.debrief_dialog.flash_seconds = 0.0
	var party_id := H.post_and_dispatch(sim, ["a0", "a1", "a2", "a3"], 40)
	H.end_days(sim, 3)
	main.refresh()
	main._on_debrief(party_id)
	H.ask_everything(sim, party_id)
	var key := Simulation.debrief_key(party_id)
	var talk := H.padded_talk(sim.conversation_view(key), 60, 0)
	var sheet: Dictionary = talk["sheet"]
	var loot: Array = sheet.get("loot", [])
	while not loot.is_empty() and loot.size() < 6:
		loot.append((loot[0] as Dictionary).duplicate(true))
	sheet["loot_state"] = "haggling"
	sheet["bargain"] = {"price": 240, "opening": 300, "phase": "strike", "needle": 50, "bands": []}
	main.debrief_dialog.show_debrief(talk, sim.view())
	main.notepad.show_conversation(talk)
	await _check(main.debrief_dialog, "the debrief")
	await _check(main.notepad, "the notepad at the debrief")
	main.lift_papers(true)
	await _check(main.debrief_dialog, "the debrief lifted over the hall")


func test_a_bill_of_sale_at_its_longest() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")],
		{"trade.visit_chance_percent": 100}, {"traders": {"traders": [H.TEST_TRADER]}}))
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	var trader: Dictionary = (view["traders"][0] as Dictionary).duplicate(true)
	trader["stock"] = H.every_item(main.sim.data)
	trader["wants"] = H.every_item(main.sim.data)
	main._on_trade("t1")
	main.trade_dialog.open_for(trader, view, H.padded_talk(main.sim.conversation_view(Simulation.trade_key("t1")), 60, 0))
	await _check(main.trade_dialog, "the bill of sale")
	await _check(main.notepad, "the notepad at the bill")


func test_the_infirmary_full() -> void:
	var view := main.sim.view().duplicate(true)  # a deep copy: it writes into the rooms and files
	var room: Dictionary = view["infirmary"]
	var beds: Array = []
	var held: Array = []
	for adventurer: Dictionary in view["hall"]:
		var worst := H.worst_file_entry(adventurer, main.sim.data)
		if beds.size() < int(room["bed_count"]):
			beds.append(worst)
		else:
			worst["in_bed"] = false
			held.append(worst)
	room["beds"] = beds
	room["held"] = held
	for treatment: Dictionary in room["treatments"]:
		treatment["enabled"] = true
	await main._on_infirmary()
	main.infirmary_view.show_beds(room, view["rooms"]["infirmary"])
	main.infirmary_paper.open_for(view, {"day": 9, "title": "Assessment", "lines": [H.long_text(300), H.long_text(200)]})
	await _check(main.infirmary_paper, "the order book")
	await _check(main.infirmary_view, "the Infirmary with its beds")


func test_an_exam_at_its_longest() -> void:
	main.use_simulation(Simulation.new(H.content_data({"requests.follow_base": 100}), 11))
	var candidate := ""
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			candidate = str(adventurer["id"])
	var run: Dictionary = main.sim.order_exam(candidate, "D")["run"]
	var longest := ""
	for record: Dictionary in main.sim.data.staff_defs:
		for lines: Variant in (record["voice"] as Dictionary).values():
			for line: Variant in lines:
				if str(line).length() > longest.length():
					longest = str(line)
	for i: int in range(40):
		var moved := main.sim.test_move(int(run["id"]), "push" if i < 2 else "hold")
		if not moved["ok"]:
			moved = main.sim.test_move(int(run["id"]), "hold")
		if not moved.get("run", {}).is_empty():
			run = moved["run"]
		if run.get("result") != null:
			break
	for entry: Dictionary in run["log"]:
		if entry.has("line"):
			entry["line"] = longest
	await main.view_manager.go("training_yard")
	var yard: RoomView = main.rooms["training_yard"]
	yard.show_exam(run)
	main._talk_view = "training_yard"
	main._show_talk_layer("training_yard")
	main.notepad.open_for("The exam", main._exam_talk(run))
	await _check(yard, "the exam in the yard")
	await _check(main.notepad, "its moves on the notepad")


func test_the_magic_room_with_a_reading_things_in_the_circle_and_the_ledger() -> void:
	main.use_simulation(Simulation.new(H.content_data({"requests.follow_base": 100, "magic.enabled": true}), 11))
	var sim := main.sim
	sim.money.desk_budget = 2000
	var candidate := ""
	for adventurer: Dictionary in sim.view()["hall"]:
		if adventurer["available"]:
			candidate = str(adventurer["id"])
	var run: Dictionary = sim.send_to_room(candidate, "magic", "reading", "circle")["run"]
	for i: int in range(12):
		var moved := sim.test_move(int(run["id"]), "push" if i < 4 else "hold")
		if not moved.get("run", {}).is_empty():
			run = moved["run"]
		if run.get("result") != null:
			break
	for item_id: String in ["wight_ring", "grave_goods", "spell_scrolls", "silver_trinkets", "wight_ring", "grave_goods",
			"spell_scrolls", "silver_trinkets", "wolf_pelts"]:
		sim._store(item_id)
		sim.move_item(int(sim.armoury.back()["uid"]), "magic_room")
	for week: int in range(1, 31):
		sim.ward_ledger.append({"week": week, "desk": 10, "warden": 10 if week < 25 else 0, "held": week < 25})
	sim.ward_state = "lapsed"
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await main.view_manager.go("magic_room")
	var room: RoomView = main.rooms["magic_room"]
	room.show_exam(run)
	await _check(room, "a reading in the Magic Room, things in the circle")
	room.clear_exam()
	main.open_appraisal_order(int(sim.armoury.back()["uid"]))
	await _check(main.appraisal_order, "the appraisal order")
	main.appraisal_order.close()
	main.open_ward_ledger()
	await _check(main.ward_ledger, "Hester's ledger after thirty weeks")


func test_your_room_with_every_spot_taken_and_the_strongbox_owing() -> void:
	main.use_simulation(Simulation.new(H.content_data({"living.enabled": true}), 11))
	var sim := main.sim
	sim.money.purse = 9999
	sim.arrears = 999
	for id: String in sim.data.furnishing_order:
		sim.furnishings.append({"uid": sim._new_uid(), "id": id, "room": "own_room"})
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await main.view_manager.go("stairs")
	var room: RoomView = main.rooms["stairs"]
	main.own_room_view.ask_turn_in()
	await _check(room, "your room, every spot taken, asking about bed")
	main.open_strongbox()
	await _check(main.strongbox_paper, "the strongbox, owing")


func test_overheard_talk_at_its_longest() -> void:
	var doc: Dictionary = GameData.read_json("res://data/lines/exchanges.json")
	var longest: Array = []
	var length := -1
	for exchange: Variant in doc.get("exchanges", []):
		var lines: Array = (exchange as Dictionary).get("lines", [])
		var total := 0
		for line: Variant in lines:
			total += str((line as Dictionary).get("text", "")).length()
		if total > length:
			length = total
			longest = lines
	var transcript: Array = []
	for line: Variant in longest:
		transcript.append({"can_recall": true, "index": transcript.size(), "name": "Bartholomew Ashdown-Pell",
			"speaker": "adventurer", "text": str((line as Dictionary).get("text", ""))})
	for table: int in range(4):
		main._play_overheard({"key": "overheard:1:0", "transcript": transcript, "choices": [], "ended": true}, table)
		await _check(main.bubbles, "talk overheard at table %d" % table)


func test_the_notices_at_their_longest() -> void:
	# Two months, so there is a campaign summary as well as the months'.
	main.use_simulation(Simulation.new(H.content_data({"examiner.months_between": 1, "calendar.months_in_campaign": 2}), 11))
	var player := RandomPlayer.new(5)
	var notices: Array[Dictionary] = []
	while not main.sim.campaign_over:
		player.play_day(main.sim)
		notices.append_array(main.sim.take_notices())
	var wanted := {"campaign_summary": false, "seat_list": false}
	for notice: Dictionary in notices:
		if wanted.has(str(notice["type"])):
			wanted[str(notice["type"])] = true
			if str(notice["type"]) == "seat_list":
				for row: Dictionary in notice["days"]:
					while (row["names"] as Array).size() < 3:
						(row["names"] as Array).append("Bartholomew Ashdown-Pell")
			main.notice_dialog.show_notice(notice)
			await _check(main.notice_dialog, "the %s notice" % notice["type"])
			main.notice_dialog.close()
	assert_true(wanted["campaign_summary"], "the campaign summary came")
	# A month's summary with its review at its longest: every part poor, and
	# every line of what follows.
	var month: Dictionary = notices.filter(func(notice: Dictionary) -> bool: return notice["type"] == "month_summary")[0]
	var words: Dictionary = main.sim.data.reports["review"]
	var review := {"result": "poor", "result_words": words["results"]["poor"], "parts": [], "follows": []}
	for part: String in Career.PARTS:
		(review["parts"] as Array).append({"part": part, "name": words["parts"][part]["name"], "mark": "poor",
			"words": words["parts"][part]["poor"]})
	for key: String in Career.FOLLOWS:
		(review["follows"] as Array).append(str(words["follows"][key]).format({"title": "Deputy director"}))
	month["summary"]["review"] = review
	main.notice_dialog.show_notice(month)
	await _check(main.notice_dialog, "a month's summary with its review")
	main.notice_dialog.close()
	main.notice_dialog.show_notice({"type": "died_in_town", "id": "a01", "name": "Bartholomew Ashdown-Pell",
		"cause": "a wound gone bad", "in_bed": true, "exam": "", "last_words": H.long_text(300),
		"staff_line": H.long_text(200)})
	await _check(main.notice_dialog, "a death in town")
	main.notice_dialog.close()
	main.notice_dialog.show_notice(H.longest_story_notice(main.sim.data))
	await _check(main.notice_dialog, "the longest story scene")


func test_the_tracking_book_at_its_fullest() -> void:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	view["tracking"] = H.worst_tracking()
	main.tracking_book.open_book(view)
	await _check(main.tracking_book, "the tracking book")


func test_the_day_book_with_sixty_lines() -> void:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	var lines: Array = []
	for i: int in range(60):
		lines.append("%d. %s" % [i + 1, H.LONG_WORDS])
	view["log"] = lines
	main.day_book.open_book(view)
	await _check(main.day_book, "the day book")


func test_option_tags_at_every_edge() -> void:
	var options := OptionTags.options_for("adventurer", "a01", {"requests": [{"id": "a01", "kind": "farewell"}],
		"stories": [], "campaign_over": false, "slots_left": 8})
	for around: Rect2 in [Rect2(0, 300, 30, 80), Rect2(1250, 300, 30, 80), Rect2(600, 0, 30, 40), Rect2(600, 690, 30, 30)]:
		main.option_tags.open_for("adventurer", "a01", options, around)
		await _check(main.option_tags, "tags beside %s" % around)
		main.option_tags.close()


func test_the_desk_with_everything_on_it() -> void:
	main.use_simulation(Simulation.new(H.content_data({"examiner.months_between": 1}), 11))
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	view["tracking"] = H.worst_tracking()
	var lines: Array = []
	for i: int in range(60):
		lines.append(H.LONG_WORDS)
	view["log"] = lines
	main.desk_view.tray_papers = 9
	main.desk_view.show_view(view)
	main.desk_view.show_message(H.long_text(150))
	await _check(main.desk_view, "the desk")
