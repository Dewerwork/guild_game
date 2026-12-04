extends GutTest
## The staff on screen (R8.3): Talk on a member of staff, in their room,
## turns to face them there, with the question sheet and bubbles; a scene of
## their story waiting is played on walking in, in bubbles, with its choices
## on the question sheet, and a word on their door's sign meanwhile; a
## successor stands in their room with their adventurer figure. They press
## the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RoomView := preload("res://ui/views/room_view.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _start() -> Simulation:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("r1", "Cleric", "D",
		{"field_skills": {"medicine": 3}})], {"requests.follow_base": 100})
	main.use_simulation(sim)
	return sim


func _find(node_name: String, root: Node = null) -> Variant:
	var search_root: Node = main if root == null else root
	return search_root.find_child(H.box_name(node_name), true, false)


func _enabled(button: Variant) -> bool:
	return button is Control and (button as Control).is_visible_in_tree() and not bool(button.get("disabled"))


func _press(node_name: String, root: Node = null) -> void:
	var button: Variant = _find(node_name, root)
	assert_true(_enabled(button), "%s can be pressed" % node_name)
	if _enabled(button):
		(button as BaseButton).pressed.emit()


## What is said face to face, in the talk view's column of bubbles.
func _said() -> String:
	return "\n".join(PackedStringArray(main.talk_view.bubbles.texts()))


func test_talk_on_a_member_of_staff_opens_the_notepad_in_their_room() -> void:
	var sim := _start()
	_member_heard(sim, "hugh_tallis")
	await main.enter_room("testing_room")
	await wait_process_frames(2)
	var room: RoomView = main.rooms["testing_room"]
	var hugh := room.person_for("hugh_tallis")
	assert_not_null(hugh, "Hugh at his post")
	main._on_person_clicked("staff", "hugh_tallis", hugh.get_global_rect().get_center())
	_press("StaffTalk_hugh_tallis", main.option_tags)
	await wait_process_frames(1)
	assert_true(main.question_sheet.is_open(), "the question sheet, in the room")
	assert_eq(main.view_manager.current(), "talk", "face to face with him")
	assert_true(main.talk_view.in_room(), "against his room, not the hall's counter")
	assert_not_null(main.talk_view.figure_of("hugh_tallis"), "Hugh in front of the clerk")
	assert_string_contains(_said(), sim.staff["hugh_tallis"].line("greeting"), "his greeting in a bubble")
	_press("Choice_room", main.question_sheet)
	assert_string_contains(_said(), "sand tray")
	_press("Choice_goodbye", main.question_sheet)
	assert_false(main.question_sheet.is_open(), "the talk is over")
	assert_eq(main.view_manager.current(), "testing_room", "the talk was where he stands")


func test_a_waiting_scene_plays_on_walking_in_with_its_choices_on_the_notepad() -> void:
	var sim := _start()
	var thole: Staff = sim.staff["margery_thole"]
	thole.fired_beats.append("day_one")
	thole.beat_days["day_one"] = 1
	for day: int in range(2):
		sim.look_in("infirmary")
		sim.end_day()
	main.refresh()
	await main.enter_room("infirmary")
	await wait_process_frames(3)
	assert_eq(str(thole.scene.get("beat", "")), "her_hand", "the third morning watched is this one")
	assert_true(main.question_sheet.is_open(), "played on walking in")
	assert_eq(main.view_manager.current(), "talk", "face to face with her")
	assert_true(main.talk_view.in_room(), "in her room")
	assert_string_contains(_said(), "threading a needle")
	assert_true(_enabled(_find("Choice_scene_1", main.question_sheet)), "her choices on the question sheet")
	assert_null(_find("Choice_goodbye", main.question_sheet), "answered before anything else")
	_press("Choice_scene_1", main.question_sheet)
	assert_true(thole.flags.has("hand_kept"))
	assert_string_contains(_said(), "Nobody will hear it from me.")


func test_a_word_waits_on_their_door() -> void:
	var sim := _start()
	sim.look_in("yard")
	main.refresh()
	# Hover only names the door (UX-F2): the word is written on its sign.
	assert_eq(main.hallway_view.door_for("training_yard").tooltip_text, "Training Yard")
	var sign := main.hallway_view.find_child("Sign_training_yard", true, false) as Label
	assert_not_null(sign, "the yard's sign")
	# The sign's second line wraps at about a door's width.
	assert_string_contains(sign.text.replace("\n", " "), "Jory Brask would like a word")


func test_a_successor_stands_in_their_room_as_they_looked() -> void:
	var sim := _start()
	var retired := sim.find_adventurer("r1")
	retired.retired = true
	retired.on_roster = false
	sim.take_on_successor("r1", "orderly")
	main.refresh()
	await main.enter_room("infirmary")
	await wait_process_frames(2)
	var room: RoomView = main.rooms["infirmary"]
	var orderly := room.person_for("orderly_r1")
	assert_not_null(orderly, "beside Sister Thole")
	# Hover only names them; their post is the word under their feet.
	assert_string_contains(orderly.tooltip_text, sim.find_adventurer("r1").name)
	var post := room.find_child("Doing_orderly_r1", true, false) as Label
	assert_not_null(post, "their post, under their feet")
	assert_string_contains(post.text, "Orderly")
	main._on_person_clicked("staff", "orderly_r1", orderly.get_global_rect().get_center())
	assert_not_null(_find("StaffTalk_orderly_r1", main.option_tags), "they can be talked to")


## Hears any scene waiting for them, so the talk starts with a greeting.
func _member_heard(sim: Simulation, staff_id: String) -> void:
	var member: Staff = sim.staff[staff_id]
	member.fired_beats.append("day_one")
	member.scene = {}
