extends GutTest
## The fit test (SCL-8, PAPER-2, with WIN-5 and WIN-6). Each paper is opened
## through the screen with the most the data allows on it. Nothing scrolls
## any more, so for every paper:
## - every block is on some page, and no block is taller than a page;
## - on each page, everything showing lies inside the sheet, and the sheet
##   lies inside the picture;
## - nothing that can be clicked is within 16 pixels of the picture's edge;
## - no label clips or shortens its text, and none is narrower than its text.
## Views and bubbles are walked the same way, less the paging.
## The picture is always laid out at 1920 by 1080 (test_picture.gd covers
## the taller and wider windows).

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const OptionTags := preload("res://ui/option_tags.gd")
const Paper := preload("res://ui/paper/paper.gd")
const Page := preload("res://ui/paper/page.gd")
const Picture := preload("res://ui/picture.gd")
const QuestSlip := preload("res://ui/desk/quest_slip.gd")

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
	var problems := _problems(root)
	assert_eq(problems.size(), 0, "%s fits the picture:\n%s" % [what, "\n".join(PackedStringArray(problems.slice(0, 15)))])


## A paper: every block on some page, none taller than a page, and each page
## walked in turn. Returns how many pages it has.
func _check_paper(paper: Paper, what: String) -> int:
	await wait_process_frames(5)
	assert_true(paper.is_visible_in_tree(), "%s is open" % what)
	if not paper.is_visible_in_tree():
		return 0
	paper.lay_out()
	assert_eq(paper.find_children("*", "ScrollContainer", true, false).size(), 0, "%s scrolls nowhere" % what)
	assert_eq(paper.overflowed(), [] as Array[String], "%s: no block is taller than a page" % what)
	var blocks := _blocks(paper)
	var lost: Array[String] = []
	for block: Control in blocks:
		if paper.body.page_of(block) < 0 or paper.body.page_of(block) >= paper.page_count():
			lost.append(str(block.name))
	assert_eq(lost, [] as Array[String], "%s: every block is on some page" % what)
	var picture := main.get_global_rect().grow(0.5)
	assert_true(picture.encloses(paper.get_global_rect()), "%s lies in the picture: %s" % [what, paper.get_global_rect()])
	var was := paper.page
	var pages := paper.page_count()
	gut.p("%s: %d blocks on %d pages" % [what, blocks.size(), pages])
	for index: int in pages:
		paper.turn_to(index)
		await wait_process_frames(2)
		var page_rect := Rect2(paper.body.global_position, paper.body.custom_minimum_size).grow(1.0)
		var outside: Array[String] = []
		for block: Control in _blocks(paper):
			if block.position.x > Page.AWAY.x / 2.0 and not page_rect.encloses(Rect2(block.global_position, block.size * block.scale)):
				outside.append("%s %s" % [block.name, Rect2(block.global_position, block.size * block.scale)])
		assert_eq(outside, [] as Array[String], "%s, page %d: nothing is outside the page %s" % [what, index + 1, page_rect])
		var problems := _problems(paper)
		assert_eq(problems.size(), 0, "%s, page %d of %d, fits:\n%s" % [what, index + 1, pages,
			"\n".join(PackedStringArray(problems.slice(0, 15)))])
	paper.turn_to(was)
	return pages


## A paper's blocks as they now are: a paper may be printed afresh between
## one look and the next.
func _blocks(paper: Paper) -> Array[Control]:
	var out: Array[Control] = []
	for child: Node in paper.body.get_children():
		var block := child as Control
		if block != null and block.visible and not block.top_level and not block.has_meta(Page.NEW_PAGE) \
				and not block.is_queued_for_deletion():
			out.append(block)
	return out


## Walks into a room, hearing out later any scene of a story waiting there.
func _go_in(id: String) -> void:
	await main.view_manager.go(id)
	await wait_process_frames(2)
	if main.view_manager.current() == "talk":
		main._put_aside()
		await wait_process_frames(2)
		await main.view_manager.go(id)
		await wait_process_frames(2)
	assert_eq(main.view_manager.current(), id)


## Puts the hands where the pointer would be, in the middle of the picture.
func _hands_problems() -> Array[String]:
	main.hands.set_process(false)
	main.hands._follow(Picture.BASE / 2.0)
	return _problems(main.hands)


func _problems(root: Control) -> Array[String]:
	var picture := main.get_global_rect().grow(0.5)
	# Painted backdrops run on above and beside the stage, for taller and
	# wider windows (WIN-2).
	var painted := main.get_global_rect().grow_individual(Picture.BASE.x, Picture.EXTRA_TOP, Picture.BASE.x, 0.0).grow(0.5)
	var safe := main.get_global_rect().grow(-EDGE + 0.5)
	var out: Array[String] = []
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "Control", true, false))
	for node: Node in nodes:
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or not control.get_global_rect().has_area():
			continue
		if _put_away(control, root):
			continue
		var rect := control.get_global_rect()
		var frame := _clip_frame(control, root)
		var where := "%s (%s)" % [str(root.get_path_to(control)), control.get_class()]
		var backdrop := not _clickable(control) and control.mouse_filter == Control.MOUSE_FILTER_IGNORE \
			and (control is TextureRect or control is ColorRect or control.get_class() == "Control")
		if frame.has_area():
			if not painted.encloses(frame):
				out.append("%s is clipped by a frame off the picture: %s" % [where, frame])
			elif not backdrop and not picture.encloses(rect.intersection(frame)):
				out.append("%s shows off the picture: %s" % [where, rect.intersection(frame)])
		elif not (painted if backdrop else picture).encloses(rect):
			out.append("%s is off the picture: %s" % [where, rect])
		var shown := rect.intersection(frame) if frame.has_area() else rect
		if _clickable(control) and shown.has_area() and not safe.encloses(shown):
			out.append("%s is within %d pixels of the edge: %s" % [where, EDGE, shown])
		if control is Label:
			out.append_array(_label_problems(control as Label, where))
		if control is Button and (control as Button).clip_text:
			out.append("%s clips its text" % where)
	return out


## Whether a control is on a page that is not showing: a paper parks those
## far off to the left.
func _put_away(control: Control, root: Control) -> bool:
	var up: Node = control
	while up != null and up != root.get_parent():
		if up is Control and up.get_parent() is Page and (up as Control).position.x <= Page.AWAY.x / 2.0:
			return true
		up = up.get_parent()
	return false


## The frame of a control that clips what is in it (as the hall clips its
## art), or an empty rect if this control sits in none.
func _clip_frame(control: Control, root: Control) -> Rect2:
	var up := control.get_parent()
	while up != null and up != root.get_parent():
		if up is Control and (up as Control).clip_contents:
			return (up as Control).get_global_rect()
		up = up.get_parent()
	return Rect2()


## How far one paper lies over another, across.
func _overlap(under: Control, over: Control) -> float:
	var shared := under.get_global_rect().intersection(over.get_global_rect())
	return shared.size.x if shared.has_area() else 0.0


func _clickable(control: Control) -> bool:
	return control is BaseButton or control.is_in_group("writing")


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




# --- The papers ---------------------------------------------------------------------


func test_the_picture_is_1920_by_1080() -> void:
	assert_eq(main.size, Picture.BASE)
	assert_eq(Picture.BASE, Vector2(1920, 1080))


func test_the_walk_finds_what_does_not_fit() -> void:
	var holder := Control.new()
	holder.size = Picture.BASE
	main.add_child(holder)
	var off := UiKit.label("Off the picture")
	off.position = Vector2(1900, 1070)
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
	main._on_open_file(str(entry["id"]))
	main.file_dialog.open_file(entry, view)
	var pages := await _check_paper(main.file_dialog, "the adventurer file")
	assert_gt(pages, 1, "a full file runs to several pages")
	for order: String in ["FileRank", "SitWith", "OrderExam", "Nominate", "Petition", "Argue_900"]:
		assert_not_null(main.file_dialog.find_child(order, true, false), "%s is on the file" % order)


func test_the_file_beside_a_talk_at_its_longest_and_f3_over_it() -> void:
	var view := H.worst_file_view(main.sim.view())
	var entry := H.worst_file_entry(_first_in_hall(), main.sim.data)
	main._on_talk(str(entry["id"]))
	await wait_process_frames(3)
	assert_eq(main.view_manager.current(), "talk")
	var talk := main.sim.conversation_view(Simulation.chat_key(str(entry["id"])))
	main.question_sheet.show_conversation(H.padded_talk(talk, 60, 40))
	main._on_open_file(str(entry["id"]))
	main.file_dialog.open_file(entry, view)
	assert_gt(await _check_paper(main.question_sheet, "the question sheet's front"), 1, "forty topics run over the page")
	await _check_paper(main.file_dialog, "the file beside the talk")
	assert_true(_overlap(main.file_dialog, main.question_sheet) <= main.question_sheet.side_margin(),
		"the file leaves the question sheet's lines clear")
	main.question_sheet.show_side(2)
	assert_gt(await _check_paper(main.question_sheet, "the transcript on the sheet's back"), 1, "sixty lines run over the page")
	await _check(main.talk_view.bubbles, "the column of bubbles")
	main.toggle_debug()
	await wait_process_frames(3)
	assert_true(main.get_global_rect().grow(0.5).encloses(main.debug_overlay.get_global_rect()), "the F3 overlay lies in the picture")


func test_speech_bubbles_at_their_longest_at_every_counter_place() -> void:
	var long_line := {"speaker": "adventurer", "name": "Someone", "text": H.LONG_WORDS + " " + H.LONG_WORDS,
		"aside": "(they look at the door, then back at you, and say nothing more)", "index": 0, "can_recall": true}
	main.bubbles.fade_seconds = 0.0
	for x: float in [24.0, 450.0, main.hall.TALK_X, 1650.0, 1900.0]:
		main.bubbles.clear()
		for i: int in range(4):
			line_at(long_line, i)
			main.bubbles.say(long_line.duplicate(), Vector2(x, 420))
			main.bubbles.say(long_line.duplicate(), main.clerk_anchor(), true)
		await _check(main.bubbles, "the bubbles over someone at %d" % x)
		assert_gt(main.bubbles.shown().size(), 0, "some stay")
		assert_true(main.bubbles.shown().size() <= 6, "three at most for each speaker")
	# And face to face: the column in the talk view.
	main._on_talk(str(_first_in_hall()["id"]))
	await wait_process_frames(3)
	for i: int in range(6):
		line_at(long_line, i)
		main.talk_view.bubbles.say(long_line.duplicate(), i % 2 == 1, 480.0, true)
	await _check(main.talk_view.bubbles, "the column of bubbles at its longest")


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
	main.question_sheet.show_conversation(talk)
	await _check_paper(main.interview_dialog, "the posting form")
	await _check_paper(main.question_sheet, "the question sheet at the posting form")
	assert_true(_overlap(main.interview_dialog, main.question_sheet) <= 3.0, "the form lies beside the question sheet")
	# With a file opened over it, both still lie in the picture.
	var entry := H.worst_file_entry(_first_in_hall(), main.sim.data)
	main._on_open_file(str(entry["id"]))
	main.file_dialog.open_file(entry, H.worst_file_view(main.sim.view()))
	await _check_paper(main.file_dialog, "a file over the posting form")


func test_the_sign_up_form_at_its_longest() -> void:
	main._on_see_applicant("tamsin_ferrow")
	var key := Simulation.sign_up_key("tamsin_ferrow")
	for round: int in range(6):
		for choice: Dictionary in main.sim.conversation_view(key).get("choices", []):
			if str(choice["id"]).begins_with("ask_") and not main.sim.conversation_view(key)["ended"]:
				main._on_choose(key, str(choice["id"]))
	var talk := H.padded_talk(main.sim.conversation_view(key), 60, 12)
	main.sign_up_dialog.show_view(talk, main.sim.view())
	main.question_sheet.show_conversation(talk)
	await _check_paper(main.sign_up_dialog, "the sign-up form")
	await _check_paper(main.question_sheet, "the question sheet at the sign-up form")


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
	await _check_paper(main.dispatch_form, "the dispatch form")


func test_the_search_order_with_twenty_in_town() -> void:
	var sim := _crowded()
	var party_id := H.post_and_dispatch(sim, ["a00"], 10)
	main.refresh()
	main._on_search_order(party_id)
	for row: Dictionary in sim.view()["hall"]:
		if row["available"] and main.called_over().size() < 4:
			main.call_over(str(row["id"]))
	await _check_paper(main.search_order, "the search order")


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
	var roster := main.shelf_view.find_child("Shelf_roster", true, false) as Control
	assert_false(roster is ScrollContainer, "a full shelf does not scroll: the folders stand closer")
	var frame := roster.get_global_rect().grow(1.0)
	var folders := 0
	for folder: Node in roster.find_children("*", "BaseButton", true, false):
		if (folder as Control).is_visible_in_tree():
			folders += 1
			assert_true(frame.encloses((folder as Control).get_global_rect()), "%s stands on the shelf" % folder.name)
	assert_eq(folders, 30, "every file on the roster has its folder in sight")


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
	# A slip on the board shows its first page small, its title cut to four
	# lines; it is read in full by picking it up (UX-F1).
	await wait_process_frames(5)
	var board_problems := _problems(main.board_view).filter(func(problem: String) -> bool:
		return not (problem.contains("/Title (Label) shortens its text")))
	assert_eq(board_problems, [] as Array[String], "the board fits the picture")
	main.read_slip("q13")
	await _check_paper(main.slip_reader, "a long slip read in full")
	main.slip_reader.put_away()
	await wait_process_frames(3)
	assert_eq(_hands_problems(), [] as Array[String], "the hands fit the picture")


func test_the_desk_with_slips_in_the_tray_and_on_the_spike() -> void:
	var data := H.custom_data([H.quest("q1"), H.quest("q2"), H.quest("q3"), H.quest("q4"), H.quest("q5")],
		[H.adventurer("a1", "Fighter", "D")], {"intake.min_slips_per_day": 5, "intake.max_slips_per_day": 5})
	var sim := Simulation.new(data, 1)
	main.use_simulation(sim)
	for client: Dictionary in sim.view()["desk"]:
		H.post(sim, str(client["id"]), "D")
	main.refresh()
	main.take_slip(str(sim.desk_slips[0]))
	await main.view_manager.go("desk")
	await _check(main.desk_view, "the desk with slips in the tray and on the spike")
	await wait_process_frames(3)
	assert_eq(_hands_problems(), [] as Array[String], "a slip in hand fits the picture")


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
	await _check(main.desk_view, "the hall and the desk with things on the counter and the desk")
	main.take_crate()
	await wait_process_frames(3)
	assert_eq(_hands_problems(), [] as Array[String], "the crate in both hands fits")


func test_the_stock_ledger_with_everything() -> void:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	view["armoury"] = H.every_item(main.sim.data)
	main.armoury_dialog.open_for(view)
	assert_gt(await _check_paper(main.armoury_dialog, "the stock ledger"), 1, "every item runs over the page")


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
	main.question_sheet.show_conversation(talk)
	await _check_paper(main.debrief_dialog, "the debrief")
	await _check_paper(main.question_sheet, "the question sheet at the debrief")
	assert_true(_overlap(main.debrief_dialog, main.question_sheet) <= 3.0, "the debrief lies beside the question sheet")
	# The loot is on a loose sheet of its own, clear of both.
	var bill := main.debrief_dialog.loot_bill
	await _check_paper(bill, "the loot bill")
	assert_true(_overlap(bill, main.debrief_dialog) <= 3.0, "the loot bill lies clear of the debrief sheet")
	assert_true(_overlap(bill, main.question_sheet) <= 3.0, "the loot bill lies clear of the question sheet")
	assert_null(main.debrief_dialog.find_child("Pick_0", true, false), "no loot on the debrief sheet")
	assert_not_null(bill.find_child("Pick_0", true, false), "the loot is on the bill")


func test_a_bill_of_sale_at_its_longest() -> void:
	main.use_simulation(H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")],
		{"trade.visit_chance_percent": 100}, {"traders": {"traders": [H.TEST_TRADER]}}))
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	var trader: Dictionary = (view["traders"][0] as Dictionary).duplicate(true)
	trader["stock"] = H.every_item(main.sim.data)
	trader["wants"] = H.every_item(main.sim.data)
	main._on_trade("t1")
	main.trade_dialog.open_for(trader, view, H.padded_talk(main.sim.conversation_view(Simulation.trade_key("t1")), 60, 0))
	await _check_paper(main.trade_dialog, "the bill of sale")
	# Their wares and the guild's things are loose sheets, each clear of the rest.
	var sheets: Array[Paper] = [main.trade_dialog, main.trade_dialog.wares, main.trade_dialog.goods, main.question_sheet]
	await _check_paper(main.trade_dialog.wares, "the trader's wares")
	await _check_paper(main.trade_dialog.goods, "the guild's things to sell")
	for i: int in range(sheets.size()):
		for j: int in range(i + 1, sheets.size()):
			assert_true(_overlap(sheets[i], sheets[j]) <= 3.0, "%s lies clear of %s" % [sheets[i].name, sheets[j].name])
	# Every thing ticked on both lists, the bill still fits its pages.
	for list: Paper in [main.trade_dialog.wares, main.trade_dialog.goods]:
		for box: Node in list.find_children("*", "BaseButton", true, false):
			if str(box.name).begins_with("Buy_") or str(box.name).begins_with("Sell_"):
				(box as BaseButton).set_pressed_no_signal(true)
	main.trade_dialog.show_talk({})
	await _check_paper(main.trade_dialog, "the bill of sale with everything ticked")
	await _check_paper(main.question_sheet, "the question sheet at the bill")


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
	await _go_in("infirmary")
	main.infirmary_view.show_beds(room, view["rooms"]["infirmary"])
	main.infirmary_paper.open_for(view, {"day": 9, "title": "Assessment", "lines": [H.long_text(300), H.long_text(200)]})
	await _check_paper(main.infirmary_paper, "the order book")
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
	await _go_in("training_yard")
	var yard: RoomView = main.rooms["training_yard"]
	yard.show_exam(run)
	if main.exam_sheet.get_parent() != yard:
		if main.exam_sheet.get_parent() != null:
			main.exam_sheet.get_parent().remove_child(main.exam_sheet)
		yard.add_child(main.exam_sheet)
	main.exam_sheet.open_for("The exam", main._exam_talk(run))
	await _check(yard, "the exam in the yard")
	await _check_paper(main.exam_sheet, "its moves on the clipboard")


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
	await _go_in("magic_room")
	var room: RoomView = main.rooms["magic_room"]
	room.show_exam(run)
	await _check(room, "a reading in the Magic Room, things in the circle")
	room.clear_exam()
	main.open_appraisal_order(int(sim.armoury.back()["uid"]))
	await _check_paper(main.appraisal_order, "the appraisal order")
	main.appraisal_order.close()
	main.open_ward_ledger()
	await _check_paper(main.ward_ledger, "Mirabel's ledger after thirty weeks")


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
	await _check_paper(main.strongbox_paper, "the strongbox, owing")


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
			await _check_paper(main.notice_dialog, "the %s notice" % notice["type"])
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
	await _check_paper(main.notice_dialog, "a month's summary with its review")
	main.notice_dialog.close()
	main.notice_dialog.show_notice({"type": "died_in_town", "id": "a01", "name": "Bartholomew Ashdown-Pell",
		"cause": "a wound gone bad", "in_bed": true, "exam": "", "last_words": H.long_text(300),
		"staff_line": H.long_text(200)})
	await _check_paper(main.notice_dialog, "a death in town")
	main.notice_dialog.close()
	main.notice_dialog.show_notice({"type": PlotDesk.NOTICE, "title": H.long_text(60), "text": H.long_text(400)})
	await _check_paper(main.notice_dialog, "word of a plot's job nobody took")
	main.notice_dialog.close()
	main.notice_dialog.show_notice({"type": Ripples.NOTICE, "title": H.long_text(60), "text": H.long_text(400)})
	await _check_paper(main.notice_dialog, "a plot's ripple posted in the morning")
	main.notice_dialog.close()
	main.notice_dialog.show_notice(H.longest_story_notice(main.sim.data))
	await _check_paper(main.notice_dialog, "the longest story scene")


func test_the_tracking_book_at_its_fullest() -> void:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	view["tracking"] = H.worst_tracking()
	main.tracking_book.open_book(view)
	await _check_paper(main.tracking_book, "the tracking book")


## The clerk's two books (K5b) with the game's own content, every entry
## printed in full (the longest a page gets), and the drawer they stand in;
## then the Bestiary as a new copy shows it, with each page for sale.
func test_the_two_books_at_their_fullest_and_the_drawer_with_them() -> void:
	main.use_simulation(Simulation.new(H.content_data({"resolution.puzzle": true, "interview.facts": true}), 11))
	main.refresh()
	await main.go_to_shelf()
	await _check(main.shelf_view, "the shelf with the two books in the drawer")
	for which: String in ["bestiary", "perils"]:
		await main._open_book(which)
		await _check_paper(main.clerk_books[which], "the %s" % which)
		(main.clerk_books[which] as Paper).close()
	# Learning, with every entry offered as a copied page.
	main.use_simulation(Simulation.new(H.content_data({"resolution.puzzle": true, "interview.facts": true,
		"books.learning": true}), 11))
	for trader: Market.Trader in main.sim.traders:
		trader.visiting = true
	main.sim.changed()
	main.refresh()
	await main._open_book("bestiary")
	await _check_paper(main.clerk_books["bestiary"], "the bestiary while learning, with pages for sale")
	(main.clerk_books["bestiary"] as Paper).close()


func test_the_day_book_with_sixty_lines() -> void:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	var lines: Array = []
	for i: int in range(60):
		lines.append("%d. %s" % [i + 1, H.LONG_WORDS])
	view["log"] = lines
	main.day_book.open_book(view)
	assert_gt(await _check_paper(main.day_book, "the day book"), 1, "sixty lines run over the page")


func test_option_tags_at_every_edge() -> void:
	var options := OptionTags.options_for("adventurer", "a01", {"requests": [{"id": "a01", "kind": "farewell"}],
		"stories": [], "campaign_over": false, "slots_left": 8})
	for around: Rect2 in [Rect2(0, 450, 45, 120), Rect2(1875, 450, 45, 120), Rect2(900, 0, 45, 60), Rect2(900, 1035, 45, 45)]:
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
	main.desk_view.show_view(view)
	main.say(H.long_text(150))
	await _check(main.desk_view, "the hall and the desk")
	await wait_process_frames(3)
	assert_true(main.message.is_visible_in_tree())
	assert_eq(_problems(main.message), [] as Array[String], "a long message fits")


# --- Papers the rework added ---------------------------------------------------------

func test_a_quest_slip_read_in_full_at_its_longest() -> void:
	var longest := H.longest_description(main.sim.data)
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	H.post(main.sim, quest_id, "D")
	main.refresh()
	main.read_slip(quest_id)
	await _check_paper(main.slip_reader, "a slip read in full")
	assert_gt(longest.length(), 0)


## The read sheet (quest slip brief QS3): the busiest slip the data and play
## give, each side on a page of its own. The most lines any slip has (q048's
## three, found by a debrief with every amber word beside them), the longest
## request a quest's own file gives, and the most notes a campaign wrote on
## one slip (four, 348 letters in all: four of the longest note the client
## can give). A plot slip's request can be three times as long: its back runs
## on overleaf, and its front is still one page.
func test_the_busiest_quest_sheet_has_one_page_a_side() -> void:
	var data := H.content_data({"resolution.puzzle": true})
	main.use_simulation(Simulation.new(data, 11))
	var busiest := {}
	var request := ""
	for def: Dictionary in data.quests:
		var view := main.sim.quest_view(Quest.from_def(def, data, 1))
		if (view["puzzle"]["lines"] as Array).size() > (busiest.get("puzzle", {"lines": []})["lines"] as Array).size():
			busiest = view
		if str(view["client_text"]).length() > request.length():
			request = str(view["client_text"])
	assert_gte((busiest["puzzle"]["lines"] as Array).size(), 3, "a slip with three lines")
	busiest = busiest.duplicate(true)
	busiest.merge({"title": "The Toll Bridge at Carrow, and What Waits Under It", "reward": 12450, "rating": "B",
		"deadline_day": 40, "attempts": 3, "true_rank": "A", "true_party_size": 5, "hidden_hazards": [],
		"hazards_reported": true, "client_text": request, "client_name": "Bartholomew Ashdown-Pell",
		"road": "By the Old Toll Road and the high pass", "notes": [NOTE, NOTE, NOTE, NOTE]}, true)
	assert_eq(await _read_sheet(busiest, "the busiest quest sheet"), 2, "one page a side")
	assert_eq(_first_page(main.slip_reader, "Asks"), 1, "the back begins overleaf")
	main.slip_reader.put_away()
	await wait_process_frames(2)
	for plot: Dictionary in GameData.load_default().plots:
		for beat: Dictionary in plot.get("beats", []):
			for slip: Dictionary in beat.get("slips", []):
				if str(slip.get("client_text", "")).length() > request.length():
					request = str(slip["client_text"])
	assert_gte(request.length(), 590, "the longest request, a plot slip's")
	busiest["client_text"] = request
	assert_gte(await _read_sheet(busiest, "the sheet with the longest request"), 2)
	assert_eq(_first_page(main.slip_reader, "Asks"), 1, "its front is still one page")
	main.slip_reader.put_away()


## The job's slip leaned in over at dispatch (quest slip brief QS4), 130 by
## 240: the busiest sheet above with each of its three lines written by the
## clerk (the short form under each, and the cover words QS5 takes off),
## four in the row, all on file as hurt, four pieces with their cards, and
## two charters to call.
func test_the_busiest_job_slip_with_four_in_the_row_and_four_pieces() -> void:
	var data := H.content_data({"resolution.puzzle": true, "interview.facts": true})
	var sim := Simulation.new(data, 11)
	main.use_simulation(sim)
	var busiest := {}
	for def: Dictionary in data.quests:
		var view := sim.quest_view(Quest.from_def(def, data, 1))
		if (view["puzzle"]["lines"] as Array).size() > (busiest.get("puzzle", {"lines": []})["lines"] as Array).size():
			busiest = view
	busiest = busiest.duplicate(true)
	busiest.merge({"id": "busiest", "title": "The Toll Bridge at Carrow, and What Waits Under It", "reward": 12450,
		"rating": "B", "deadline_day": 40, "client_name": "Bartholomew Ashdown-Pell",
		"road": "By the Old Toll Road and the high pass", "notes": [NOTE, NOTE, NOTE, NOTE]}, true)
	var lines: Array = busiest["puzzle"]["lines"]
	assert_gte(lines.size(), 3, "a slip with three lines")
	assert_true((busiest["puzzle"] as Dictionary).has("write"), "lines the clerk can write")
	for i: int in lines.size():
		lines[i].merge({"written": true, "index": i}, true)
	var items: Array = data.items.values().map(func(item: Dictionary) -> String: return str(item.get("name", "")))
	items.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var cover := {"lines": [], "gauge": {"text": "3 short in all. 3 on their word alone. 3 lines not written. "
		+ "Bartholomew, Bartholomew, Bartholomew and Bartholomew hurt, so a level lower in every skill.", "hurt": {}}}
	for i: int in lines.size():
		cover["lines"].append({"state": "short", "cover": "short 3?, with the %s, %s" % [items[0].to_lower(), items[1].to_lower()]})
	var names: Array = []
	var kit: Array = []
	for i: int in range(4):
		var id := "a%d" % i
		var name := "Bartholomew Ashdown-Pell the %dth" % (i + 13)
		names.append({"id": id, "name": name})
		cover["gauge"]["hurt"][id] = "%s, hurt" % name
		kit.append({"uid": i + 1, "name": items[i], "card": "Warding of the Old Toll Road"})
	var charter_names := data.charter_names.duplicate()
	charter_names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var charters: Array = []
	for i: int in range(2):
		charters.append({"id": i + 1, "name": charter_names[i], "members": [], "all_free": true})
	var slip := main.desk_view.job_slip
	slip.show_job(busiest, names, kit, cover, true, charters, 10)
	await main.desk_view.lean_in("dispatch")
	assert_eq(slip.sheet_size(), Vector2(390, 720), "130 by 240 art pixels")
	await _check_paper(slip, "the busiest job's slip")
	assert_gt(_first_page(slip, "Asks"), _first_page(slip, "CharterPicks"), "its back begins on a page of its own")
	main.desk_view.lean_out()


## The longest note a client gives at the counter (data/dialog/quest_intake.json).
const NOTE := "My neighbour's boy went out to see to it. He came back white as milk and won't say why."


## Lays a slip out to be read in full, as main.read_slip does, and checks it.
func _read_sheet(slip: Dictionary, what: String) -> int:
	QuestSlip.fill(main.slip_reader, slip, 10)
	main.slip_reader.lay_at(Vector2(Picture.BASE.x - main.slip_reader.sheet_size().x - 60.0, 90.0))
	main.slip_reader.open()
	return await _check_paper(main.slip_reader, what)


## The page a paper's block of this name is on, or -1.
func _first_page(paper: Paper, block_name: String) -> int:
	for block: Control in _blocks(paper):
		if block.name == block_name:
			return paper.body.page_of(block)
	return -1


func test_the_cash_box_ledger_with_many_lines() -> void:
	for i: int in range(40):
		main._cash_lines.append({"day": i + 1, "change": -1250 if i % 2 == 0 else 990, "after": 100000 - i})
	main.open_cash_box()
	await _check_paper(main.cash_ledger, "the cash box ledger")


func test_the_recall_note_with_many_things_remembered() -> void:
	var entries: Array = []
	for i: int in range(14):
		entries.append({"day": i + 1, "how": "heard", "from": "Bartholomew Ashdown-Pell", "words": H.LONG_WORDS})
	main._show_recall(entries)
	await _check_paper(main.recall_note, "the recall note")


func test_the_send_chit_with_every_room_and_test() -> void:
	main.use_simulation(Simulation.new(H.content_data({"requests.follow_base": 100, "magic.enabled": true, "training.enabled": true}), 11))
	var id := ""
	for adventurer: Dictionary in main.sim.view()["hall"]:
		if adventurer["available"]:
			id = str(adventurer["id"])
	main.open_send_chit(id)
	await _check_paper(main.send_chit, "the send chit")
	for room: String in ["testing", "yard", "magic", "library"]:
		if main.send_chit.has_method("choose_room") and main.send_chit.find_child("Room_%s" % room, true, false) != null:
			main.send_chit.choose_room(room)
			await _check_paper(main.send_chit, "the send chit for %s" % room)
