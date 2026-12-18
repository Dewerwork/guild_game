extends GutTest
## Dispatch in person (L5; DSP-1 to DSP-7; UX brief 7.8; desk build brief
## DS6; quest slip QS4): Dispatch lays the job's slip on the desk, leaned in
## over, where the party is built; Call them over turns to the counter,
## where the dispatch form lies with the roster on a clipboard beside it,
## and ticking someone there calls them over and adds their file to the
## party row beside the slip. Esc steps back to the desk, where the slip
## still lies and a click on someone in the strip lays their file in the
## row, and people are sent back from their tags at the counter; the form and the
## row follow who stands there; "Offer the job" brings a
## tick or a cross by each name, and the words in bubbles; the seal takes
## only once everyone has a tick; someone Sister Thole kept back is signed
## fit at the counter; and the party walks out.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")
const Choices := preload("res://ui/paper/choices.gd")
const C := preload("res://tests/test_conditions.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const HallPerson := preload("res://ui/hall_person.gd")

const REFUSALS := {"refusal.morale_at": 20, "refusal.dread_morale_at": 45, "refusal.rank_gap": 2, "refusal.brave_at": 50}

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


## a1 and a3 will go; a2 is low in spirits and will not. q1 is on the desk.
func _start(sheets: Array = [{}, {"morale": 15, "voice": {"wont_go": ["Not today, clerk."]}}, {}]) -> Simulation:
	var list: Array = []
	for i: int in range(sheets.size()):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Cleric", "Rogue", "Wizard"][i % 4], "D", sheets[i]))
	var sim := H.quiet_sim({}, list, REFUSALS)
	H.post(sim, "q1", "D", 2)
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
	if not _enabled(button):
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


func _tag(person: String, tag: String) -> void:
	_press(person)
	_press(tag, main.option_tags)


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


## Esc in the talk view steps back to the hall to call others: the form
## waits on the desk lip (7.8).
func _to_hall() -> void:
	if main.view_manager.current() == "talk":
		main._input(_key(KEY_ESCAPE))
	assert_eq(main.view_manager.current(), "desk", "back in the hall")


## "Call them over" on the job's slip: face to face, with the form.
func _to_form() -> void:
	if main.view_manager.current() == "desk":
		_press("CallThemOver", main.desk_view)
	assert_eq(main.view_manager.current(), "talk", "the form is in the talk view")


## Send back, from the tags of someone standing in the talk view.
func _send_back(id: String) -> void:
	_press("Person_%s" % id, main.talk_view)
	_press("SendBack_%s" % id, main.option_tags)


## The slip's Dispatch tag, from the tray.
func _lay_out_form() -> void:
	main.open_slip_tags("q1", Rect2(400, 300, 20, 20))
	_press("Dispatch_q1", main.option_tags)
	await wait_process_frames(1)
	# The slip was taken up to read: the next click anywhere else puts it down.
	main.slip_reader.put_away()


## Call over, from the roster at the counter: from the desk, Call them over
## on the job's slip turns there first. (Leaned in over the slip, a click
## on someone in the strip lays their file in the row instead, QB-14.)
func _call(id: String) -> void:
	_to_form()
	var tick := _find("Roster_%s" % id, main.roster) as BaseButton
	assert_true(_enabled(tick), "%s can be ticked on the roster" % id)
	if _enabled(tick):
		tick.button_pressed = true
	assert_eq(main.view_manager.current(), "talk", "calling someone over turns to the counter")


func _form_text() -> String:
	return " ".join(PackedStringArray(main.dispatch_form.find_children("*", "Label", true, false).map(
		func(label: Label) -> String: return label.text)))


func test_people_are_called_over_and_sent_back_from_their_tags() -> void:
	_start()
	await _lay_out_form()
	var form := main.dispatch_form
	assert_true(form.visible, "the form is out")
	assert_eq(main.view_manager.current(), "desk", "the party is built at the desk")
	assert_true(main.desk_view.job_slip.is_visible_in_tree(), "the job's slip laid in the workspace")
	assert_false(main.desk_view.waiting_form.visible, "the slip stands for the form there")
	assert_true((_find("NobodyCalled", form) as Control).visible, "nobody at the counter yet")
	assert_false(bool((_find("CallThemOver", main.desk_view) as BaseButton).disabled), "with nobody in the row, it goes to the roster")
	_call("a1")
	assert_true(form.is_visible_in_tree(), "it lies on the desk in the talk view")
	assert_eq(form.get_parent(), main.talk_view.papers as Node)
	assert_true(main.roster.is_visible_in_tree(), "with the roster on the clipboard, to call others over from")
	_call("a3")
	assert_eq(main.called_over(), ["a1", "a3"] as Array[String])
	assert_eq(main.job_row(), ["a1", "a3"] as Array[String], "their files in the row beside the slip")
	assert_eq(main.talk_view.people_ids(), ["a1", "a3"] as Array[String], "those called over stand in the talk view")
	assert_eq(str(main.hall.talking()["kind"]), "called")
	assert_true(main.hall.is_talker_here(), "both stand at the counter")
	for id: String in ["a1", "a3"]:
		assert_not_null(_find("Row_%s" % id, form), "%s is on the form" % id)
		var figure := main.hall.person_for(id) as Control
		assert_almost_eq(float(figure.get("goal").x), HallScene.TALK_X, HallScene.TALK_ROOM, "%s at the talking spot" % id)
	# Their tags now offer to send them back, and nobody else is offered that.
	_press("Person_a1", main.talk_view)
	assert_not_null(_find("SendBack_a1", main.option_tags))
	assert_null(_find("CallOver_a1", main.option_tags))
	_press("SendBack_a1", main.option_tags)
	assert_eq(main.called_over(), ["a3"] as Array[String])
	assert_null(_find("Row_a1", form), "the form follows the counter")
	assert_eq(float(main.hall.person_for("a1").get("goal_scale")), HallPerson.FAR, "a1 is back in the hall, at hall scale")
	assert_eq(main.talk_view.people_ids(), ["a3"] as Array[String], "and gone from the talk view")
	assert_eq(main.job_row(), ["a3"] as Array[String], "and the row")
	assert_false(main.layout.desk.has("file:a1"), "a1's folder back on the shelf")
	_to_hall()
	assert_true(main.desk_view.job_slip.is_visible_in_tree(), "Esc steps back to the desk: the slip still lies there")
	assert_true(form.visible, "and the form is still out")
	_press("File_a1")
	assert_false(main.option_tags.is_open(), "leaned in over the slip, a click in the strip opens no tags")
	assert_eq(main.job_row(), ["a1", "a3"] as Array[String], "it lays a1's file in the row again")
	assert_eq(main.called_over(), ["a3"] as Array[String], "without calling them over")
	assert_eq(main.view_manager.current(), "desk")


func test_the_counter_takes_a_party_at_most() -> void:
	_start([{}, {}, {}, {}, {}])
	await _lay_out_form()
	for id: String in ["a1", "a2", "a3", "a4"]:
		_call(id)
	var tick := _find("Roster_a5", main.roster) as BaseButton
	assert_not_null(tick)
	assert_true(tick.disabled, "four is the most")
	_to_hall()
	_press("File_a5")
	assert_eq(main.job_row().size(), 4, "the row is full")
	assert_false(main.job_row().has("a5"))
	assert_string_contains(main._message_text.text, "all four are taken", "and the clerk says so")


func test_an_offer_writes_a_tick_or_a_cross_and_the_words_come_in_bubbles() -> void:
	var sim := _start()
	await _lay_out_form()
	var form := main.dispatch_form
	_call("a1")
	_call("a2")
	_press("Offer", form)
	assert_eq(form.mark_of("a1"), "yes")
	assert_eq(form.mark_of("a2"), "no")
	assert_not_null((_find("Mark_a2", form) as TextureRect).texture, "a cross by the name")
	assert_string_contains(_form_text(), "Won't go: “Not today, clerk.”")
	assert_true(main.talk_view.bubbles.texts().has("Not today, clerk."), "said aloud at the counter: %s" % str(main.talk_view.bubbles.texts()))
	assert_eq(main.talk_view.bubbles.texts().size(), 2, "each says their answer")
	assert_false(_enabled(_find("Stamp", form)), "the seal waits until everyone has a tick")
	var slots := sim.calendar.slots_left
	main.press_stamp("seal", _find("Stamp", form))
	assert_true(sim.parties.is_empty(), "nobody is sent")
	assert_eq(sim.calendar.slots_left, slots, "and the refusal costs nothing")
	# Asked again, the same words.
	_press("Offer", form)
	assert_eq(form.mark_of("a2"), "no")
	assert_true(main.talk_view.bubbles.texts().has("Not today, clerk."))
	assert_eq(slots, sim.calendar.slots_left, "asking is free")


## The form's lines are printed when it is filled and stay as printed while
## the counter changes (quest slip brief QS5, rule 4): how the row covers
## them is the gauge's, at the desk.
func test_the_form_s_lines_stay_as_printed_while_the_counter_changes() -> void:
	var list: Array = []
	for i: int in range(3):
		list.append(H.adventurer("a%d" % (i + 1), ["Fighter", "Cleric", "Rogue"][i], "D",
			{"morale": 15, "voice": {"wont_go": ["Not today, clerk."]}} if i == 1 else {}))
	var sim := H.quiet_sim({}, list, REFUSALS.merged({"resolution.puzzle": true}))
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	await _lay_out_form()
	var form := main.dispatch_form
	var printed := func() -> Array[String]:
		var out: Array[String] = []
		for label: Node in form.find_children("PuzzleLine*", "Label", true, false):
			out.append((label as Label).text)
		return out
	var lines: Array[String] = printed.call()
	assert_false(lines.is_empty(), "the job's lines are on the form")
	var slip_lines: Array = sim.quest_view(sim.quests["q1"])["puzzle"]["lines"]
	assert_eq(lines[0], str(slip_lines[0]["text"]), "as the slip reads them")
	assert_null(form.find_child("Gauge", true, false), "no gauge on the form")
	assert_null(form.find_child("PuzzleCover0", true, false), "nor cover words by its lines")
	_call("a1")
	assert_eq(printed.call(), lines, "someone called over")
	_call("a2")
	_press("Offer", form)
	assert_eq(form.mark_of("a2"), "no")
	assert_eq(printed.call(), lines, "ticked and crossed")
	_send_back("a2")
	assert_eq(printed.call(), lines, "sent back")


func test_a_changed_counter_clears_the_marks_and_all_yes_lets_the_seal_send_them() -> void:
	var sim := _start()
	await _lay_out_form()
	var form := main.dispatch_form
	_call("a1")
	_call("a2")
	_press("Offer", form)
	_send_back("a2")
	assert_eq(form.mark_of("a1"), "", "a change at the counter clears the marks")
	_call("a3")
	var slots := sim.calendar.slots_left
	_press("Offer", form)
	assert_eq(form.mark_of("a1"), "yes")
	assert_eq(form.mark_of("a3"), "yes")
	assert_eq(sim.calendar.slots_left, slots, "every candle still lit until the seal lands")
	_press("Stamp", form)
	assert_false(form.visible, "the form is done with")
	assert_eq(sim.parties.size(), 1)
	assert_eq_deep(sim.parties[0].member_ids, ["a1", "a3"])
	assert_eq(sim.calendar.slots_left, slots - sim.tuning.get_int("slot_costs.dispatch"))
	assert_true(main.hall.talking().is_empty(), "nobody left at the counter")
	assert_null(main.hall.person_for("a1"), "they walk out by the front door")
	assert_true(main.called_over().is_empty())
	assert_eq(main.view_manager.current(), "desk", "and the screen is back at the hall")
	assert_false(main.desk_view.waiting_form.visible, "with no form waiting")


func test_kit_beside_a_name_goes_with_them_and_a_change_of_kit_clears_the_marks() -> void:
	var sim := _start()
	await _lay_out_form()
	var form := main.dispatch_form
	_call("a1")
	_press("Offer", form)
	assert_eq(form.mark_of("a1"), "yes")
	var shield := H.stored_uid(sim, "guild_shield")
	var kit := _find("Kit_a1", form) as Choices
	assert_not_null(kit, "a kit list beside the name")
	var index := DispatchForm.kit_index(kit, shield)
	kit.choose(index)
	assert_eq(form.mark_of("a1"), "", "the kit changed: ask again")
	assert_false(_enabled(_find("Stamp", form)))
	_press("Offer", form)
	_press("Stamp", form)
	assert_eq(PackedStringArray(sim.parties[0].kit), PackedStringArray(["guild_shield"]))


func test_someone_kept_back_is_signed_fit_at_the_counter() -> void:
	var sim := _start()
	sim.find_adventurer("a1").held = true
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await _lay_out_form()
	var form := main.dispatch_form
	_call("a1")
	assert_string_contains(str((_find("Note_a1", form) as Label).text), "Sister Thole")
	assert_false(_enabled(_find("Offer", form)), "not asked until signed fit")
	_press("SignFit_a1", form)
	assert_true(sim.find_adventurer("a1").signed_fit)
	assert_string_contains(str((_find("Note_a1", form) as Label).text), "Signed fit by you")
	_press("Offer", form)
	assert_eq(form.mark_of("a1"), "yes")
	_press("Stamp", form)
	assert_eq(sim.parties.size(), 1)


func test_someone_who_cannot_go_is_greyed_with_the_reason() -> void:
	var sim := _start()
	C.give(sim, "a1", "broken_leg", true)
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	await _lay_out_form()
	var form := main.dispatch_form
	# The roster greys them; clicked in the strip, their file goes in the row
	# all the same, and Call them over brings them to the counter.
	_press("File_a1")
	_to_form()
	assert_eq(main.called_over(), ["a1"] as Array[String])
	assert_string_contains(str((_find("Note_a1", form) as Label).text), "broken leg")
	assert_false(_enabled(_find("Offer", form)), "they are not asked")
	assert_string_contains(_form_text(), "Send back")


func test_putting_the_form_away_sends_everyone_back() -> void:
	_start()
	await _lay_out_form()
	_call("a1")
	# There is no Cancel button any more: the form is put down.
	main.dispatch_form.put_away()
	assert_false(main.dispatch_form.visible)
	assert_eq(main.view_manager.current(), "desk", "back in the hall")
	assert_false(main.desk_view.waiting_form.visible, "nothing waits on the desk")
	assert_true(main.hall.talking().is_empty())
	assert_true(main.called_over().is_empty())
	_press("File_a1")
	assert_null(_find("CallOver_a1", main.option_tags), "no form out, no Call over")


func test_dispatch_from_the_board_comes_back_to_the_desk() -> void:
	var sim := _start()
	sim.pin_quest("q1")
	main.refresh()
	await main.go_to_board()
	main.open_slip_tags("q1", Rect2(400, 300, 20, 20))
	_press("Dispatch_q1", main.option_tags)
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "from the board, back to the desk")
	assert_true(main.desk_view.job_slip.is_visible_in_tree(), "with the slip laid out as the job")
	assert_eq(main.desk_view.job_slip.quest_id(), "q1")
	main.slip_reader.put_away()
	_call("a1")
	assert_true(main.dispatch_form.is_visible_in_tree(), "the form at the counter")


func test_the_fit_preview_shows_on_the_form_under_f3() -> void:
	_start()
	await _lay_out_form()
	_call("a1")
	main.toggle_debug()
	var preview := _find("FitPreview", main.dispatch_form) as Label
	assert_true(preview.visible)
	assert_string_contains(preview.text, "DEBUG")
	main.toggle_debug()


func test_the_form_can_be_put_away_from_itself_and_from_the_desks_slip() -> void:
	_start()
	await _lay_out_form()
	_call("a1")
	_press("PutAway", main.dispatch_form)
	assert_false(main.dispatch_form.visible, "Put it away: the form is gone")
	assert_eq(main.called_over(), [] as Array[String], "and those called over go back")
	assert_false(main.desk_view.job_slip.visible, "the job's slip is off the workspace")
	assert_not_null(_find("DeskSlip_q1", main.desk_view), "back in the slip tray")
	await _lay_out_form()
	_to_hall()
	_press("PutBack", main.desk_view)
	assert_false(main.dispatch_form.visible)
	assert_false(main.desk_view.job_slip.visible, "Put it back: nothing waits on the desk")
	assert_false(main.desk_view.waiting_form.visible)


func test_a_slip_in_the_tray_is_pinned_without_carrying_it() -> void:
	var sim := _start()
	main.open_slip_tags("q1", Rect2(400, 300, 20, 20))
	_press("PinUp_q1", main.option_tags)
	assert_true(sim.board.has("q1"), "on the board")
	assert_eq(str(main.layout.slip("q1")["state"]), "live", "pinned up, at a bare place")
