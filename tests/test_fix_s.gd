extends GutTest
## Layout faults found in play, each kept fixed by a test here:
## an exam's slate ends before the sheet of moves, and whoever sits it is
## drawn once, with everyone else stood aside;
## hallway signs wrap and never cover each other, and the shut door note
## clears on leaving;
## the Magic Room's people stand clear of its staff and its circle, and a
## room's note is as big as its words, under everyone's feet, and clears;
## a click in the hall goes to the figure drawn under the pointer, the one
## further off when two are;
## four called over fit the talk view, and a room talk has no seam;
## narration has a backing, and a long bubble's last line is inside it;
## the yard log is clear of the Long March route, an empty spot in your room
## says what it is for, and a folder's words fit its tab.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const Figures := preload("res://ui/art/figures.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")
const TalkView := preload("res://ui/views/talk_view.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")
const MagicRoomView := preload("res://ui/views/rooms/magic_room_view.gd")
const YardView := preload("res://ui/views/rooms/yard_view.gd")
const OwnRoomView := preload("res://ui/views/own_room_view.gd")
const ShelfView := preload("res://ui/views/shelf_view.gd")
const BubbleColumn := preload("res://ui/talk/bubble_column.gd")
const Bubbles := preload("res://ui/bubbles.gd")
const Paper := preload("res://ui/paper/paper.gd")

var main: Main
var _was_quick: bool = false


func before_each() -> void:
	_was_quick = Paper.quick
	Paper.quick = true
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)
	Paper.quick = _was_quick


## a1 and a2 in the yard and a3 in the hall, in a quiet guild.
func _three() -> Simulation:
	var list: Array = []
	for i: int in range(3):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Wizard", "Cleric"][i], "E"))
	var sim := H.quiet_sim({}, list)
	sim.find_adventurer("a1").room_today = "yard"
	sim.find_adventurer("a2").room_today = "yard"
	sim.find_adventurer("a3").room_today = "hall"
	main.use_simulation(sim)
	return sim


func _people(count: int) -> Array:
	var out: Array = []
	for i: int in range(count):
		out.append({"id": "p%d" % i, "name": "Person %d" % i, "class": ["Fighter", "Wizard", "Cleric", "Rogue"][i % 4],
			"condition": "Healthy", "doing": "reading", "seen": "Person %d read quietly." % i})
	return out


# --- The exam ---------------------------------------------------------------------


func test_the_slate_ends_before_the_sheet_and_everyone_stands_left_of_it() -> void:
	assert_lt(ExamScene.SLATE.end.x, TalkView.SHEET_AT.x, "the slate ends before the sheet of moves")
	assert_gt(ExamScene.SLATE.size.x, 480.0, "and is still wide enough to read")
	var body := Figures.WIDTH * HallPerson.NEAR * 1.15 / 2.0
	assert_lt(ExamScene.CANDIDATE_AT.x + body * 0.7, ExamScene.SLATE.position.x, "the candidate stands left of it")
	assert_lt(ExamScene.PROCTOR_AT.x, ExamScene.CANDIDATE_AT.x, "and the proctor left of them")
	for count: int in [2, 3, 4, 5, 6]:
		var last := ExamScene.members_from(count) + (count - 1) * ExamScene.member_step(count)
		assert_lte(last, ExamScene.MEMBERS_TO + 0.5, "a party of %d ends left of the slate" % count)
		assert_gte(ExamScene.members_from(count), ExamScene.MEMBERS_FROM - 0.5, "and starts on the floor")


func test_the_candidate_is_drawn_once_when_the_exam_is_over_and_the_rest_stand_aside() -> void:
	var sim := _three()
	var result := sim.order_exam("a1", "D")
	assert_true(result["ok"], str(result.get("error", "")))
	var run_id := int(result["run"]["id"])
	main._open_exam(run_id, {})
	await wait_process_frames(4)
	var room: RoomView = main.rooms[str(main._exam["room"])]
	assert_eq(main._exam["people"], ["a1"], "the exam keeps who stands in front of the slate")
	assert_null(room.person_for("a1"), "the candidate is not among the room's people")
	var other := room.person_for("a2") as HallPerson
	if other != null:
		assert_lt(other.goal.x + Figures.WIDTH * HallPerson.NEAR / 2.0, ExamScene.PROCTOR_AT.x,
			"whoever else is in the room stands aside, left of the exam")
	# Call it: the run is over, and no longer among the open runs.
	main._on_exam_move(run_id, "call")
	await wait_process_frames(4)
	main.refresh()
	await wait_process_frames(2)
	assert_false(main._exam.is_empty(), "the finished exam still shows")
	assert_null(room.person_for("a1"), "and the candidate is still drawn once, in front of the slate")
	assert_not_null(room.exam, "where the slate is")


func test_the_exam_title_wraps_inside_the_slate() -> void:
	var scene := ExamScene.new()
	add_child_autofree(scene)
	var title := scene.find_child("ExamTitle", true, false) as Label
	assert_ne(title.autowrap_mode, TextServer.AUTOWRAP_OFF, "a long title wraps rather than run under the sheet")
	await wait_process_frames(2)
	assert_almost_eq(scene.slate.size.x, ExamScene.SLATE.size.x, 1.0, "the slate keeps its width")


# --- The hallway -------------------------------------------------------------------


func test_signs_with_long_second_lines_wrap_and_never_cover_each_other() -> void:
	var hallway := main.hallway_view
	hallway.state_of = func(room: String, _view: Dictionary) -> Dictionary:
		return {"testing_room": {"text": "Exam in progress. The examiner would like a word"},
			"cellar": {"text": "Exam in progress"},
			"training_yard": {"text": "Sounds from the yard. Jory Brask would like a word"},
			"magic_room": {"text": "A glow under the door. Magister Mirabel Lune would like a word"},
			"infirmary": {"text": "A lamp is lit outside. Sister Margery Thole would like a word"}}.get(room, {})
	hallway.show_view(main.sim.view())
	var rects: Dictionary = hallway.sign_rects()
	var rooms: Array = rects.keys()
	for i: int in range(rooms.size()):
		var rect: Rect2 = rects[rooms[i]]
		assert_gte(rect.position.x, 0.0, "%s is inside the picture" % rooms[i])
		assert_lte(rect.end.x, 1920.0, "%s is inside the picture" % rooms[i])
		assert_gte(rect.position.y, 0.0, "%s is inside the picture" % rooms[i])
		for j: int in range(i + 1, rooms.size()):
			assert_false(rect.intersects(rects[rooms[j]]), "%s and %s do not cover each other" % [rooms[i], rooms[j]])
	var sign := hallway.find_child("Sign_infirmary", true, false) as Label
	assert_gt(sign.text.count("\n"), 1, "a long second line is wrapped")
	assert_lt((rects["infirmary"] as Rect2).size.x, 260.0, "to about a door's width")
	assert_string_contains(sign.text.replace("\n", " "), "Sister Margery Thole would like a word")


func test_the_shut_door_note_clears_on_leaving_the_hallway() -> void:
	await main.go_to_hallway(true)
	main.hallway_view.door_for("office").pressed.emit()
	var note := main.hallway_view.find_child("DoorNote", true, false) as Label
	assert_string_contains(note.text, "not to be disturbed")
	await main.view_manager.go("desk")
	await main.go_to_hallway(true)
	assert_eq(note.text, "", "it is not still standing there on coming back")


# --- Rooms -------------------------------------------------------------------------


func test_the_magic_rooms_people_stand_clear_of_its_staff_and_its_circle() -> void:
	var room := MagicRoomView.new()
	add_child_autofree(room)
	room.show_people({"id": "mirabel_lune", "name": "Magister Mirabel Lune", "figure": "Wizard"}, _people(12))
	var staff := room.person_for("mirabel_lune") as HallPerson
	var body := Figures.WIDTH * HallPerson.NEAR * 0.6
	for i: int in range(12):
		var person := room.person_for("p%d" % i) as HallPerson
		assert_not_null(person, "person %d has a place" % i)
		assert_gt(absf(person.goal.x - staff.goal.x), body, "person %d does not stand on the staff" % i)
		assert_false(Rect2(MagicRoomView.CIRCLE.position + Vector2(90, 30), MagicRoomView.CIRCLE.size - Vector2(180, 30)).has_point(person.goal),
			"nor in the circle where things are laid")


func test_a_rooms_note_is_as_big_as_its_words_and_under_everyones_feet() -> void:
	var room := MagicRoomView.new()
	add_child_autofree(room)
	room.show_people({"id": "mirabel_lune", "name": "Magister Mirabel Lune", "figure": "Wizard"}, _people(12))
	room.say_note("Odo read quietly.")
	var short := room.note_rect()
	assert_lt(short.size.x, 300.0, "a short note is a small box")
	room.say_note("Carry something here to lay it in the circle for Mirabel to appraise.")
	var long := room.note_rect()
	assert_eq(room.note_text(), "Carry something here to lay it in the circle for Mirabel to appraise.")
	assert_lte(long.size.x, RoomView.NOTE_WIDE + 1.0, "a long one wraps")
	assert_gt(long.size.y, short.size.y)
	assert_lte(long.end.y, 1080.0, "inside the picture")
	for node: Node in room.find_child("People", true, false).get_children():
		var control := node as Control
		var rect := Rect2(control.position, control.size)
		if control is HallPerson:
			# The body, which is narrower than its box.
			rect = rect.grow_individual(-30, 0, -30, 0)
		assert_false(long.intersects(rect), "the note lies on nobody and on no word under their feet (%s)" % control.name)
	assert_false(long.intersects(MagicRoomView.CIRCLE), "nor on the circle")


func test_words_under_feet_are_drawn_over_every_figure() -> void:
	var room := RoomView.new("testing_room")
	add_child_autofree(room)
	room.show_people({}, _people(8), [], true)
	var seen_word := false
	for node: Node in room.find_child("People", true, false).get_children():
		if node is HallPerson:
			assert_false(seen_word, "no figure is drawn after a word, so none cuts one")
		else:
			seen_word = true
	assert_true(seen_word)
	for i: int in range(8):
		var person := room.person_for("p%d" % i) as HallPerson
		assert_lt(person.goal.x + Figures.WIDTH * HallPerson.NEAR / 2.0, ExamScene.PROCTOR_AT.x, "aside is left of an exam")


func test_a_rooms_note_clears_when_a_paper_opens_and_on_leaving() -> void:
	_three()
	await main.view_manager.go("magic_room")
	await wait_process_frames(3)
	if main.view_manager.current() == "talk":
		# A scene of Mirabel's story began on walking in: put it aside.
		main._put_aside()
		await wait_process_frames(3)
		await main.view_manager.go("magic_room")
		await wait_process_frames(3)
	main.magic_room_view.say_note("Carry something here.")
	main.open_ward_ledger()
	await wait_process_frames(2)
	assert_eq(main.magic_room_view.note_text(), "", "a paper opened in the room takes the note's place")
	for paper: Node in get_tree().get_nodes_in_group(Paper.GROUP):
		if main.is_ancestor_of(paper) and (paper as Control).visible:
			(paper as Paper).close()
	main.magic_room_view.say_note("Odo read quietly.")
	assert_eq(main.view_manager.current(), "magic_room")
	await main.view_manager.go("hallway")
	assert_eq(main.view_manager.current(), "hallway")
	assert_eq(main.magic_room_view.note_text(), "", "and it does not wait for the clerk to come back")


# --- The hall ----------------------------------------------------------------------


func test_a_figure_is_hit_only_where_it_is_drawn() -> void:
	var person := HallPerson.new()
	add_child_autofree(person)
	person.setup("x", "Fighter", 0, "X")
	person.place_at(Vector2(400, 600), HallPerson.NEAR)
	assert_true(person._has_point(person.size / 2.0), "the chest is the figure")
	assert_false(person._has_point(Vector2(2, 2)), "the empty corner of its box is not")
	assert_false(person._has_point(Vector2(person.size.x - 2.0, 2)), "nor the other")


func test_a_click_on_someone_seated_behind_a_figure_at_the_counter_is_theirs() -> void:
	var hall: HallScene = main.hall
	var seated: HallPerson = null
	for id: String in hall._people:
		var person: HallPerson = hall._people[id]
		if is_equal_approx(person.goal_scale, HallPerson.FAR):
			# At a front table, where those at the counter stand in front.
			person.place_at(HallScene.SPOTS[0] * HallScene.S, HallPerson.FAR)
			seated = person
			break
	assert_not_null(seated, "someone sits in the hall")
	if seated == null:
		return
	# Nobody else in the way, whoever the day brought in.
	for id: String in hall._people:
		if hall._people[id] != seated:
			(hall._people[id] as HallPerson).visible = false
	# Someone stands at the counter right in front of them.
	var front := HallPerson.new()
	front.name = "Front"
	front.setup("front", "Fighter", 1, "Front")
	front.yields_to = hall._someone_behind
	hall._front.add_child(front)
	hall._clients["front"] = front
	var head: Vector2 = seated.get_global_transform() * Vector2(seated.size.x / 2.0, seated.size.y * 0.5)
	front.place_at(Vector2(seated.goal.x, HallScene.COUNTER_FEET_Y * HallScene.S), HallPerson.NEAR)
	await wait_process_frames(1)
	assert_true(front.get_global_rect().has_point(head), "the one in front covers the one behind")
	assert_eq(hall.figure_at(head), seated, "the click on the one behind is theirs")
	var chest: Vector2 = front.get_global_transform() * Vector2(front.size.x / 2.0, front.size.y * 0.75)
	if not seated.drawn_at_screen(chest, true):
		assert_eq(hall.figure_at(chest), front, "and the one in front is still clicked on their own body")
	hall._clients.erase("front")
	front.queue_free()


func test_what_is_said_in_the_hall_keeps_off_a_returned_partys_card() -> void:
	var bubbles := Bubbles.new()
	bubbles.fade_seconds = 0.0
	add_child_autofree(bubbles)
	var card := Rect2(400, 440, 345, 170)
	bubbles.keep_clear = func() -> Array: return [card]
	var bubble := bubbles.say({"speaker": "a", "name": "A", "text": "I said it clearly enough the first time.", "index": 0},
		Vector2(560, 600), false, true)
	assert_false(Rect2(bubble.position, bubble.size).intersects(card), "the bubble starts above the card")
	assert_lt(bubble.position.y + bubble.size.y, card.position.y)
	var free := bubbles.say({"speaker": "b", "name": "B", "text": "Quite.", "index": 1}, Vector2(1200, 600), false, true)
	assert_almost_eq(free.position.y + free.size.y, 600.0 - Bubbles.TAIL, 1.0, "one over no card stays over its speaker")


# --- The talk view -----------------------------------------------------------------


func test_four_called_over_fit_the_talk_view() -> void:
	for count: int in [1, 2, 3, 4, 5]:
		var areas := TalkView.bust_areas(count)
		assert_eq(areas.size(), count)
		for i: int in range(count):
			assert_gte(areas[i].position.x, 0.0, "bust %d of %d is not cut at the left edge" % [i, count])
			assert_lte(areas[i].end.x, TalkView.HALF, "nor past the half")
			for j: int in range(i + 1, count):
				assert_false(areas[i].grow(-1.0).intersects(areas[j]), "busts %d and %d of %d do not overlap" % [i, j, count])
	var two := TalkView.bust_areas(2)
	assert_eq(two[0].get_center().x, TalkView.BUST_XS[0], "one a side stands where it always did")
	assert_eq(two[1].get_center().x, TalkView.BUST_XS[1])
	assert_eq(two[0].size.x, TalkView.BUST)


func test_a_talk_in_a_room_has_no_seam_down_it() -> void:
	var view := TalkView.new()
	add_child_autofree(view)
	var edge := view.find_child("Edge", true, false) as Control
	assert_true(edge.visible, "the counter and the desk have an edge between them")
	view.set_place(main.magic_room_view.backdrop())
	assert_false(edge.visible, "a room is one picture, with no line down it")
	view.set_place(null)
	assert_true(edge.visible)


func test_narration_has_a_backing_and_a_long_bubble_holds_its_last_line() -> void:
	var column := BubbleColumn.new()
	column.slide_seconds = 0.0
	add_child_autofree(column)
	var told := column.say({"speaker": "narrator", "text": "They gather their things and go.", "index": 1}) as Label
	var band := told.get_theme_stylebox("normal") as StyleBoxFlat
	assert_not_null(band, "narration lies on a band")
	assert_gt(band.bg_color.a, 0.6, "dark enough to read over any wall")
	assert_eq(band.border_width_left, 0, "with no border: it is not a speech bubble")
	assert_null(told.get_node_or_null("Tail"), "and no tail")
	var long := column.say({"speaker": "a1", "name": "A", "index": 2, "text": H.LONG_WORDS + " " + H.LONG_WORDS})
	var words := long.get_node("Words") as Label
	await wait_process_frames(2)
	assert_gt(words.get_line_count(), 3, "a bubble of many lines")
	var needs := words.get_line_count() * words.get_line_height() + (words.get_line_count() - 1) * UiKit.LINE_SPACING
	assert_lte(words.position.y + needs, long.size.y - BubbleColumn.PAD_Y + 1.0, "its last line is clear of the border")


func test_a_long_name_takes_two_lines_beside_the_dial_not_one_word_a_line() -> void:
	var sheet := main.question_sheet
	var title := sheet.find_child("SheetTitle", true, false) as Label
	title.text = "Sister Margery Thole"
	sheet.dial.visible = true
	sheet._fit_title()
	var size := title.get_theme_font_size("font_size")
	var lines := UiKit.in_lines(title.text, title.size.x, size, UiKit.bold_font()).split("\n").size()
	assert_lte(lines, 2, "two lines at most")
	assert_lte(title.position.x + title.size.x, sheet.dial.position.x, "and it stops at the dial")


# --- Small ones --------------------------------------------------------------------


func test_the_yard_log_is_clear_of_the_long_march_route() -> void:
	var spot: Vector2 = RoomView.fixture_spots().get("long_march_route", Vector2(-1, -1))
	if spot.x < 0.0:
		for id: String in RoomView.fixture_spots():
			if id.contains("march"):
				spot = RoomView.fixture_spots()[id]
	assert_gt(spot.x, 0.0, "the route has a spot")
	assert_false(YardView.BOARD.grow(6.0).has_point(spot), "the fixture's button starts off the log board")
	assert_lt(YardView.BOARD.end.x, spot.x, "the board ends left of it")
	assert_lt(YardView.BOARD.end.x, ExamScene.SLATE.position.x, "and left of an exam's slate")


func test_an_empty_spot_in_your_room_says_what_it_is_for() -> void:
	await main.view_manager.go("stairs")
	main._on_own_spot("sill")
	assert_string_contains(main.own_room_view.note_text(), "window sill")
	assert_string_contains(main.own_room_view.note_text(), "furnishing")
	var spot := main.own_room_view.find_child("Spot_sill", true, false) as Button
	assert_string_contains(spot.tooltip_text, "window sill")
	assert_lte(spot.tooltip_text.length(), 40)


func test_a_folders_words_fit_its_tab() -> void:
	var shelf := main.shelf_view
	for full: String in ["Garrick Stone", "Sister Maelis", "Bartholomew Longfellow"]:
		var spine: Control = shelf._spine({"id": full, "name": full, "class_on_file": "Barbarian", "rank_on_file": "D", "examined": true}, "roster")
		add_child_autofree(spine)
		var name_label := spine.get_node("FolderName") as Label
		var size := name_label.get_theme_font_size("font_size")
		assert_false(name_label.text.contains("\n"))
		assert_lte(name_label.get_theme_font("font").get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x,
			main.shelf_view.TAB_WIDE + 0.5, "never run off the tab")
		if UiKit.BODY_FONT.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > ShelfView.TAB_WIDE:
			assert_eq(name_label.text_overrun_behavior, TextServer.OVERRUN_TRIM_ELLIPSIS, "a name too long is cut with a mark")
		var rank := spine.get_node("FolderRank") as Label
		assert_eq(rank.autowrap_mode, TextServer.AUTOWRAP_OFF, "the class is one line")
		assert_lte(UiKit.BODY_FONT.get_string_size("Barbarian", HORIZONTAL_ALIGNMENT_LEFT, -1, rank.get_theme_font_size("font_size")).x,
			rank.size.x, "printed small enough to fit")
