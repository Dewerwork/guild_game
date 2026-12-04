extends GutTest
## Option tags (MNU-1, MNU-2, MNU-4): what each person is offered, from the
## public view only; number keys; tags always inside the picture; no tag
## stamps (L3); every tag greyed once the campaign is over;
## and everyone waiting at a crowded counter can be reached (D18).

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const OptionTags := preload("res://ui/option_tags.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const Picture := preload("res://ui/picture.gd")
const DeskView := preload("res://ui/views/desk_view.gd")

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data()
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


func _ids(options: Array[Dictionary]) -> Array:
	return options.map(func(option: Dictionary) -> String: return str(option["node"]))


func _view() -> Dictionary:
	# A copy: the simulation's view is shared with every other caller.
	var view := main.sim.view().duplicate()
	view["requests"] = [{"id": "a01", "kind": "work"}, {"id": "a02", "kind": "with", "about": "Ivo"},
		{"id": "a03", "kind": "not_with", "about": "Ivo"}, {"id": "a04", "kind": "farewell"}]
	view["stories"] = [{"id": "a05"}]
	view["desk"] = [{"id": "q900", "seen": false}, {"id": "q901", "seen": true, "mood": "Restless"}]
	view["applicants"] = [{"id": "p1", "seen": false}, {"id": "p2", "seen": true, "mood": "Patient"}]
	return view


func test_each_person_is_offered_what_their_card_offered() -> void:
	var view := _view()
	assert_eq(_ids(OptionTags.options_for("adventurer", "a09", view)), ["Talk_a09", "OpenFile_a09"], "in the hall")
	assert_eq(_ids(OptionTags.options_for("adventurer", "a01", view)), ["AnswerRequest_a01", "OpenFile_a01", "SendTo_a01"], "asking for work")
	assert_eq(_ids(OptionTags.options_for("adventurer", "a02", view)), ["AnswerRequest_a02", "OpenFile_a02", "SendTo_a02"], "asking to go with someone")
	assert_eq(_ids(OptionTags.options_for("adventurer", "a03", view)), ["AnswerRequest_a03", "OpenFile_a03", "SendTo_a03"], "asking not to")
	var farewell := OptionTags.options_for("adventurer", "a04", view)
	assert_eq(_ids(farewell), ["AnswerRequest_a04", "OpenFile_a04", "SendTo_a04"])
	assert_eq(str(farewell[0]["label"]), "Hear them out", "a farewell is heard out")
	assert_eq(_ids(OptionTags.options_for("adventurer", "a05", view)), ["HearStory_a05", "OpenFile_a05", "SendTo_a05"], "a word, and anyone free can be sent to a room (R3)")
	var party := OptionTags.options_for("party", "7", view)
	assert_eq(_ids(party), ["Debrief_7"], "a returned party's bubble has the one Debrief tag (D5)")
	assert_false(party[0]["stamps"], "in black: it lays the blank sheet out, and the seal opens it (L3)")
	var client := OptionTags.options_for("client", "q900", view)
	assert_eq(_ids(client), ["SeeClient_q900", "Reject_q900"])
	assert_eq(str(client[0]["label"]), "See client")
	assert_eq(str(OptionTags.options_for("client", "q901", view)[0]["label"]), "Carry on", "once seen")
	var applicant := OptionTags.options_for("applicant", "p1", view)
	assert_eq(_ids(applicant), ["SeeApplicant_p1", "TurnAway_p1"])
	assert_eq(str(OptionTags.options_for("applicant", "p2", view)[0]["label"]), "Carry on")
	assert_eq(_ids(OptionTags.options_for("trader", "t1", view)), ["Trade_t1", "SendAway_t1"])
	for option: Dictionary in OptionTags.options_for("client", "q900", view) + OptionTags.options_for("trader", "t1", view):
		assert_false(option["stamps"], "%s is free, in black" % option["node"])


func test_no_tag_stamps_so_none_greys_with_no_slot_left() -> void:
	var view := _view()
	view["slots_left"] = 0
	for kind_and_id: Array in [["adventurer", "a09"], ["party", "7"], ["client", "q900"], ["applicant", "p1"], ["trader", "t1"]]:
		for option: Dictionary in OptionTags.options_for(kind_and_id[0], kind_and_id[1], view):
			assert_false(option["stamps"], "%s is free: the seal does the stamping" % option["node"])
			assert_true(option["enabled"], "%s still works" % option["node"])


func test_every_tag_is_greyed_once_the_campaign_is_over() -> void:
	var view := _view()
	view["campaign_over"] = true
	for kind_and_id: Array in [["adventurer", "a09"], ["adventurer", "a01"], ["party", "7"], ["client", "q900"],
			["applicant", "p1"], ["trader", "t1"]]:
		for option: Dictionary in OptionTags.options_for(kind_and_id[0], kind_and_id[1], view):
			assert_false(option["enabled"], "%s is greyed" % option["node"])
			assert_eq(str(option["why"]), "The campaign is over.")


func test_number_keys_pick_a_tag_and_esc_closes_them() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	(main.hall.person_for(id) as BaseButton).pressed.emit()
	assert_true(main.option_tags.is_open())
	var key := InputEventKey.new()
	key.keycode = KEY_2
	key.pressed = true
	main.option_tags._input(key)
	assert_false(main.option_tags.is_open(), "picking closes them")
	assert_true(main.file_dialog.visible, "2 is File")
	assert_eq(main.file_dialog.adventurer_id, id)
	main.file_dialog.close_file()
	(main.hall.person_for(id) as BaseButton).pressed.emit()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	main.option_tags._input(escape)
	assert_false(main.option_tags.is_open(), "Esc closes them")
	assert_false(main.file_dialog.visible)


func test_talk_calls_them_to_the_counter_with_the_chat_on_the_notepad() -> void:
	var id := str(main.sim.view()["hall"][0]["id"])
	(main.hall.person_for(id) as BaseButton).pressed.emit()
	(main.option_tags.find_child("Talk_%s" % id, true, false) as BaseButton).pressed.emit()
	# The notepad is the question sheet now, in the talk view, face to face.
	assert_true(main.question_sheet.is_open(), "Talk opens the question sheet")
	assert_eq(main.counter()["id"], id, "with them at the counter")
	assert_eq(main.view_manager.current(), "talk", "face to face")
	assert_eq(main.talk_view.people_ids(), [id], "and nobody else")
	assert_false(main.file_dialog.visible, "the file stays shut until asked for")


func test_tags_carry_no_numbers() -> void:
	var options := OptionTags.options_for("adventurer", "a01", _view())
	main.option_tags.open_for("adventurer", "a01", options, Rect2(main.global_position + Vector2(600, 300), Vector2(45, 120)))
	var tags := main.option_tags.find_child("Tags", true, false).get_children()
	assert_eq(tags.size(), options.size(), "a tag for each option")
	for i: int in range(tags.size()):
		var tag := tags[i] as Button
		assert_eq(tag.text, str(options[i]["label"]), "the tag says what it does, and no more (UX-G1)")
		for digit: String in "0123456789".split(""):
			assert_false(tag.text.contains(digit), "no number on \"%s\"" % tag.text)
		assert_eq(tag.find_children("*", "Label", true, false).size(), 0, "nor beside it")
	main.option_tags.close()


func test_tags_stay_inside_the_picture_at_every_edge() -> void:
	var options := OptionTags.options_for("adventurer", "a01", _view())
	# The stage on screen, and what is left of it clear of the edge.
	var stage := Rect2(main.global_position, Picture.BASE)
	var picture := stage.grow(-OptionTags.EDGE)
	for place: Rect2 in [Rect2(0, 450, 45, 120), Rect2(1875, 450, 45, 120), Rect2(900, 0, 45, 60),
			Rect2(900, 1035, 45, 45), Rect2(1860, 1035, 60, 45), Rect2(900, 450, 45, 120)]:
		var around := Rect2(stage.position + place.position, place.size)
		main.option_tags.open_for("adventurer", "a01", options, around)
		await wait_process_frames(1)
		var tags := main.option_tags.find_child("Tags", true, false) as Control
		assert_true(picture.grow(0.5).encloses(tags.get_global_rect()), "tags beside %s sit inside the picture: %s" % [place, tags.get_global_rect()])
		if place.position.x > 1800:
			assert_lt(tags.get_global_rect().end.x, around.position.x + 1, "near the right edge they open to the left")
		elif place.position.x == 900 and place.position.y == 450:
			assert_almost_eq(tags.get_global_rect().position.x, around.end.x + OptionTags.GAP, 1.0, "with room, just to their right")
			assert_true(tags.get_global_rect().position.y >= around.position.y and tags.get_global_rect().position.y <= around.end.y,
				"and level with them, wherever the stage lies in the window")
		main.option_tags.close()


## The most crowded counter the starting roster allows: three clients, two
## applicants, two tradespeople, four asking for work or a word, and two
## parties back.
func _crowded_view() -> Dictionary:
	var view := main.sim.view().duplicate()  # a copy: the view is shared
	var hall: Array = view["hall"]
	view["requests"] = []
	view["stories"] = []
	assert_gte(hall.size(), 6, "six in the hall to crowd the counter with")
	for i: int in range(3):
		view["requests"].append({"id": str(hall[i]["id"]), "kind": "work"})
	view["stories"].append({"id": str(hall[3]["id"])})
	view["waiting_debrief"] = [
		{"id": 801, "member_ids": [str(hall[4]["id"])], "members": ["One"],
			"quest_title": "The Long Business", "kind": "quest"},
		{"id": 802, "member_ids": [str(hall[5]["id"])], "members": ["Two"],
			"quest_title": "The Other Business", "kind": "quest"}]
	view["desk"] = []
	for i: int in range(3):
		view["desk"].append({"id": "q9%02d" % i, "seen": false, "client_name": "A client", "client_about": "From the mill"})
	view["applicants"] = [{"id": "p1", "name": "Pell Applicant", "looks_like": "Fighter", "seen": false},
		{"id": "p2", "name": "Quill Applicant", "looks_like": "Cleric", "seen": false}]
	view["traders"] = [{"id": "t1", "name": "Hilde Vorn", "trade": "monster butcher", "attitude": "Cool",
		"greeting": "Pelts.", "buys": ["Hides"]}, {"id": "t2", "name": "Odo Smith", "trade": "smith",
		"attitude": "Warm", "greeting": "Steel.", "buys": ["Arms"]}]
	return view


func test_everyone_at_a_crowded_counter_can_be_reached() -> void:
	var view := _crowded_view()
	main.hall.show_view(view)
	var waiting: Array[Array] = []
	for row: Dictionary in view["requests"] + view["stories"]:
		waiting.append(["adventurer", str(row["id"])])
	for client: Dictionary in view["desk"]:
		waiting.append(["client", str(client["id"])])
	for applicant: Dictionary in view["applicants"]:
		waiting.append(["applicant", str(applicant["id"])])
	for trader: Dictionary in view["traders"]:
		waiting.append(["trader", str(trader["id"])])
	var spots := {}
	for entry: Array in waiting:
		var figure := main.hall.figure_for(entry[0], entry[1]) as HallPerson
		assert_not_null(figure, "%s %s is at the counter" % entry)
		if figure == null:
			continue
		assert_eq(figure.goal_scale, HallPerson.NEAR, "%s %s is up close" % entry)
		var x := roundi(figure.goal.x)
		assert_false(spots.has(x), "%s %s has a spot of their own (D18)" % entry)
		spots[x] = true
		figure.pressed.emit()
		assert_true(main.option_tags.is_open(), "clicking %s %s opens tags" % entry)
		assert_eq([main.option_tags.kind, main.option_tags.person_id], entry, "their own tags")
		main.option_tags.close()
	for party_id: int in [801, 802]:
		var bubble := main.hall.waiting_card_for(party_id)
		assert_not_null(bubble, "party %d waits with its bubble" % party_id)
		assert_not_null(bubble.find_child("Debrief_%d" % party_id, true, false), "and its Debrief tag")


func test_words_at_a_crowded_counter_never_cover_each_other() -> void:
	var view := _crowded_view()
	main.hall.show_view(view)
	for group: Array in [view["requests"] + view["stories"], view["desk"], view["applicants"], view["traders"]]:
		for row: Dictionary in group:
			for kind: String in ["adventurer", "client", "applicant", "trader"]:
				var figure := main.hall.figure_for(kind, str(row["id"])) as HallPerson
				if figure != null:
					figure.place_at(figure.goal, figure.goal_scale)
	main.hall.show_words()
	await wait_process_frames(2)
	var slips: Array = main.hall.find_child("Words", true, false).get_children()
	assert_gte(slips.size(), 6, "words over those asking, the moods seen and the tradespeople")
	for i: int in range(slips.size()):
		var rect := (slips[i] as Control).get_global_rect()
		assert_true(Rect2(main.global_position, Vector2(Picture.BASE.x, DeskView.LIP_TOP)).encloses(rect),
			"%s is inside the hall: %s" % [slips[i].name, rect])
		for j: int in range(i + 1, slips.size()):
			assert_false(rect.intersects((slips[j] as Control).get_global_rect()),
				"%s and %s do not overlap" % [slips[i].name, slips[j].name])
