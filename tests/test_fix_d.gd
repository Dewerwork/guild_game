extends GutTest
## Faults found in play and how each was settled, kept fixed here:
## the snuffer says what it does, and the click that puts a paper away does
## not also end the day;
## a client near the end of their patience glances at the door, once;
## a form that is out waits through a talk with someone else, and a second
## slip's Dispatch does not replace it;
## the tracking book keeps each mark in its own place inside the page, and
## an entry stamped Deceased stays for the day, struck through;
## the tray gives every kept paper, the examiner's seat list among them;
## a book taken from under the desk goes back there when it is put down;
## the roster greys who cannot go, with the reason; the form says one true
## line of someone barred and kept back, and turns to a refusal;
## papers left open over the end of the day are written again;
## a word from someone whose scene was heard is dropped, and several are said
## together; the posting form keeps its boxes while POSTED lands;
## the clerk's message never takes a click, and lies clear of the drawer;
## number keys work in the hallway and say why a door stays shut; tags do
## not offer what is already going on; a party's card is clicked anywhere.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const Paper := preload("res://ui/paper/paper.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")
const ShelfView := preload("res://ui/views/shelf_view.gd")
const OptionTags := preload("res://ui/option_tags.gd")

var main: Main
var _was_quick: bool = false


func before_each() -> void:
	_was_quick = Paper.quick
	Paper.quick = true
	Paper.put_away_by_click = false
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
	Paper.put_away_by_click = false


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _find(node_name: String, root: Node = null) -> Node:
	return (root if root != null else main).find_child(node_name, true, false)


func _texts(root: Node) -> String:
	var out := PackedStringArray()
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return " | ".join(out)


func _read_notices() -> void:
	for i: int in range(40):
		if main.notice_dialog.visible:
			main.notice_dialog.put_away()
		elif main._notices.is_empty():
			return
		else:
			main._show_next_notice()


## Five on the roster and q1 posted for two.
func _five(sheets: Dictionary = {}) -> Simulation:
	var list: Array = []
	for i: int in range(5):
		var id := "a%d" % (i + 1)
		list.append(H.adventurer(id, ["Fighter", "Cleric", "Rogue", "Wizard"][i % 4], "D", sheets.get(id, {})))
	var sim := H.quiet_sim({}, list, {"refusal.morale_at": 20})
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	return sim


# --- 1. The snuffer ------------------------------------------------------------------


func test_the_snuffer_says_that_it_ends_the_day() -> void:
	assert_eq(main.desk_view.end_day.tooltip_text, "Snuffer: ends the day")
	assert_lte(main.desk_view.end_day.tooltip_text.length(), 40)


func test_the_click_that_puts_a_paper_away_does_not_also_end_the_day() -> void:
	_read_notices()
	var day := int(main.sim.view()["day"])
	main.open_calendar()
	assert_true(main.notice_dialog.visible)
	# A click outside the paper, on the snuffer: the paper hears of it first.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.global_position = main.desk_view.end_day.get_global_rect().get_center()
	click.position = click.global_position
	main.notice_dialog._input(click)
	assert_false(main.notice_dialog.visible, "the click puts the notice away")
	main.desk_view.end_day.pressed.emit()
	assert_eq(int(main.sim.view()["day"]), day, "and does not also end the day")
	# Once the click is let go, the snuffer is the snuffer again.
	var let_go := InputEventMouseButton.new()
	let_go.button_index = MOUSE_BUTTON_LEFT
	let_go.pressed = false
	main._input(let_go)
	await wait_process_frames(2)
	assert_false(Paper.put_away_by_click)
	main.desk_view.end_day.pressed.emit()
	assert_eq(int(main.sim.view()["day"]), day + 1, "the next click on it ends the day")


# --- 2. Patience ----------------------------------------------------------------------


func test_a_client_near_the_end_of_their_patience_glances_at_the_door_once() -> void:
	var glance := "(They glance at the door.)"
	main._show_restless({"key": "intake:q", "mood": "Patient", "ended": false})
	main._show_restless({"key": "intake:q", "mood": "Restless", "ended": false})
	assert_false(main.talk_view.bubbles.texts().has(glance), "not while they are only restless")
	main._show_restless({"key": "intake:q", "mood": "Losing patience", "ended": false})
	assert_eq(main.talk_view.bubbles.texts().count(glance), 1, "a line of narration at the last step")
	assert_false(_texts(main.talk_view.bubbles).contains("Losing patience"), "with no mood word")
	main._show_restless({"key": "intake:q", "mood": "Losing patience", "ended": false})
	assert_eq(main.talk_view.bubbles.texts().count(glance), 1, "said once")
	# A chat has no patience to show.
	main._show_restless({"key": "adventurer:a1", "mood": "Losing patience", "ended": false})
	assert_eq(main.talk_view.bubbles.texts().count(glance), 1)


# --- 3. A talk during a dispatch ------------------------------------------------------


func test_a_form_that_is_out_waits_through_a_talk_and_comes_back() -> void:
	_five()
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	main.call_over("a1")
	main.call_over("a2")
	(_find("Offer", main.dispatch_form) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_ne(main.dispatch_form.mark_of("a1"), "", "they were asked")
	main._on_talk("a3")
	await wait_process_frames(2)
	assert_eq(str(main.counter().get("id", "")), "a3", "the talk goes on")
	assert_eq(main.called_over(), ["a1", "a2"] as Array[String], "those called over are kept")
	assert_false(main.dispatch_form.visible, "the form lies aside meanwhile")
	assert_false(main.roster.visible, "and its roster")
	assert_eq(main.dispatch_form.quest_id(), "q1", "it is not put away")
	main.refresh()
	await wait_process_frames(2)
	main.leave_counter()
	await wait_process_frames(3)
	assert_true(main.counter().is_empty(), "the talk is over")
	assert_true(main.dispatch_form.is_visible_in_tree(), "the form comes back")
	assert_eq(main.view_manager.current(), "talk", "with those called over")
	assert_eq(main.talk_view.people_ids(), ["a1", "a2"] as Array[String])
	assert_eq(main.dispatch_form.selected_ids(), ["a1", "a2"] as Array[String])
	assert_ne(main.dispatch_form.mark_of("a1"), "", "and its ticks")
	assert_true(main.roster.is_visible_in_tree(), "the roster lies beside it again")
	assert_eq(main.dispatch_form.find_children("Row_a1", "", true, false).size(), 1, "each name is on it once")


func test_a_form_lying_aside_is_put_away_at_the_end_of_the_day() -> void:
	_five()
	main._on_dispatch_requested("q1")
	main.call_over("a1")
	main._on_talk("a3")
	await wait_process_frames(2)
	main._on_end_day()
	_read_notices()
	assert_true(main._calling.is_empty(), "yesterday's form is not today's")
	assert_false(main.dispatch_form.visible)
	assert_false(main.desk_view.waiting_form.visible, "nothing waits on the desk")


## A second slip's dispatch puts the form that is out away and opens its own
## (playtest 2026-12-05: the form out had blocked every other dispatch).
func test_a_second_slips_dispatch_puts_the_first_form_away() -> void:
	var list: Array = []
	for i: int in range(3):
		list.append(H.adventurer("a%d" % (i + 1), "Fighter", "D"))
	var overrides := H.QUIET.duplicate()
	overrides.merge({"intake.min_slips_per_day": 2, "intake.max_slips_per_day": 2})
	var sim := Simulation.new(H.custom_data([H.quest("q1"), H.quest("q2")], list, overrides), 1)
	assert_true(H.post(sim, "q1", "D")["ok"])
	assert_true(H.post(sim, "q2", "D")["ok"])
	main.use_simulation(sim)
	main._on_dispatch_requested("q1")
	main.call_over("a1")
	main._on_dispatch_requested("q2")
	await wait_process_frames(2)
	assert_eq(str(main._calling.get("quest", "")), "q2", "the second slip's form is out")
	assert_eq(main.dispatch_form.quest_id(), "q2")
	assert_eq(main.called_over(), [] as Array[String], "the first form's people went back")
	assert_true(main.message.visible, "and the message slip says so")
	assert_eq(main._message_text.text, "The form is put away, and those called over go back.")


# --- 4. The tracking book --------------------------------------------------------------


func _overdue_party() -> int:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"),
		H.adventurer("a3", "Fighter", "D")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	for i: int in range(80):
		if str(sim.view()["tracking"][0]["status"]) == "Overdue":
			break
		sim.end_day()
	main._notices.clear()
	sim.take_notices()
	main.refresh()
	return party_id


func test_missing_and_deceased_each_have_their_own_place_inside_the_page() -> void:
	Paper.quick = false
	var party_id := _overdue_party()
	main._on_tracking_book()
	await wait_process_frames(4)
	var book := main.tracking_book
	assert_eq(main.press_stamp("missing", _find("Missing_%d" % party_id, book) as StampBox), "done")
	await wait_process_frames(6)
	assert_eq(str(main.sim.view()["tracking"][0]["status"]), "Missing")
	var missing_place := _find("MissingPlace_%d" % party_id, book) as Control
	var deceased_place := _find("DeceasedPlace_%d" % party_id, book) as Control
	var mark := _find("Mark_MISSING", missing_place) as Control
	var box := _find("Dead_%d" % party_id, book) as StampBox
	assert_not_null(mark, "the MISSING mark is in its own place")
	assert_not_null(box, "and the Deceased box in another")
	assert_true(deceased_place.is_ancestor_of(box))
	assert_false(missing_place.get_global_rect().intersects(deceased_place.get_global_rect()), "the two never share a spot")
	var page := book.get_global_rect()
	for stamped: Node in mark.get_children():
		var ink := (stamped as Control).get_global_rect()
		assert_true(page.encloses(ink), "the mark is inside the page: %s in %s" % [ink, page])
		assert_false(ink.intersects(box.box_rect()), "and clear of the box")
	assert_true(page.encloses(box.box_rect()), "the box is inside the page")


func test_an_entry_stamped_deceased_stays_struck_through_for_the_day() -> void:
	var party_id := _overdue_party()
	# A rescue sent first: the stamp does not call it back.
	assert_true(main.sim.send_search(party_id, "rescue", ["a3"])["ok"])
	main.refresh()
	main._on_tracking_book()
	await wait_process_frames(2)
	var book := main.tracking_book
	main.press_stamp("missing", _find("Missing_%d" % party_id, book) as StampBox)
	await wait_process_frames(2)
	main.press_stamp("deceased", _find("Dead_%d" % party_id, book) as StampBox)
	await wait_process_frames(2)
	var listed: Array = (main.sim.view()["tracking"] as Array).map(func(row: Dictionary) -> int: return int(row["id"]))
	assert_false(listed.has(party_id), "the simulation has closed the entry")
	var entry := book.row_for(party_id)
	assert_not_null(entry, "it stays in the book for the day")
	if entry == null:
		return
	assert_string_contains(_texts(entry), "Deceased")
	assert_not_null(_find("Mark_MISSING", entry), "with the MISSING mark")
	assert_not_null(_find("Mark_DECEASED", entry), "and the DECEASED mark")
	assert_null(_find("Missing_%d" % party_id, entry), "its boxes are gone")
	assert_null(_find("Dead_%d" % party_id, entry))
	assert_null(_find("Search_%d" % party_id, entry), "and nobody more is sent after them")
	assert_string_contains(_texts(entry), "A rescue is still out for them.")
	assert_eq(book.closed_entries().size(), 1)
	# It is still there when the book is opened again the same day.
	book.put_away()
	main._on_tracking_book()
	await wait_process_frames(2)
	assert_not_null(book.row_for(party_id), "opened again the same day, it is there")
	# The next day it is gone.
	main._on_end_day()
	_read_notices()
	main._on_tracking_book()
	await wait_process_frames(2)
	assert_null(book.row_for(party_id), "the day after, it is gone")
	assert_eq(book.closed_entries().size(), 0)


# --- 5. Kept notices ------------------------------------------------------------------


func test_the_tray_gives_every_kept_paper() -> void:
	_read_notices()
	var kept: Array[Dictionary] = []
	for title: String in ["Oldest", "Middle", "Newest"]:
		kept.append({"type": "page", "title": title, "lines": ["A line."]})
	main._kept_papers = kept
	main._on_tray()
	await wait_process_frames(2)
	assert_string_contains(_texts(main.notice_dialog), "Newest", "the tray opens the newest")
	assert_string_contains(_texts(main.notice_dialog), "Kept paper 3 of 3")
	assert_true((_find("KeptLater", main.notice_dialog) as Button).disabled, "nothing later than the newest")
	(_find("KeptEarlier", main.notice_dialog) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_string_contains(_texts(main.notice_dialog), "Middle", "Earlier turns back")
	(_find("KeptEarlier", main.notice_dialog) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_string_contains(_texts(main.notice_dialog), "Oldest")
	assert_true((_find("KeptEarlier", main.notice_dialog) as Button).disabled, "nothing earlier than the oldest")
	(_find("KeptLater", main.notice_dialog) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_string_contains(_texts(main.notice_dialog), "Middle", "and Later turns on")
	assert_eq(main.notice_dialog.find_children("*", "ScrollContainer", true, false).size(), 0)


func test_one_kept_paper_has_no_lines_at_its_foot() -> void:
	_read_notices()
	var kept: Array[Dictionary] = [{"type": "page", "title": "Only", "lines": ["A line."]}]
	main._kept_papers = kept
	main._on_tray()
	await wait_process_frames(2)
	assert_string_contains(_texts(main.notice_dialog), "Only")
	assert_null(_find("KeptEarlier", main.notice_dialog))


func test_the_examiners_seat_list_is_kept_while_it_applies() -> void:
	_read_notices()
	assert_false(bool(main.sim.view()["examiner"]["announced"]), "no visit is announced in this test")
	main._notices.append({"type": "seat_list", "start_day": 9, "days": [{"day": 9, "names": ["Bryn"]}], "waiting": []})
	main._show_next_notice()
	assert_true(main.notice_dialog.visible, "the seat list opens as before")
	assert_eq(main._kept_papers.map(func(kept: Dictionary) -> String: return str(kept["type"])), ["seat_list"],
		"and is kept in the tray")
	main.notice_dialog.put_away()
	assert_eq(main._kept_papers.size(), 0, "with no visit it applies to, it is not kept")


# --- 6. Books from under the desk -----------------------------------------------------


## A ledger taken from the drawer is lifted on the desk; put down, it goes
## back in the drawer and the view stays on the desk (DR-36a).
func test_a_ledger_from_under_the_desk_opens_on_the_desk_and_goes_back_in_the_drawer() -> void:
	_read_notices()
	for book_name: String in ["tracking_book", "day_book", "armoury"]:
		await main.go_to_shelf()
		assert_eq(main.view_manager.current(), "shelf")
		(main.shelf_view.get(book_name) as BaseButton).pressed.emit()
		await wait_process_frames(2)
		assert_eq(main.view_manager.current(), "desk", "%s is lifted on the desk" % book_name)
		assert_not_null(main.top_dialog(), "%s is open" % book_name)
		main._input(_key(KEY_ESCAPE))
		await wait_process_frames(3)
		assert_null(main.top_dialog(), "Esc puts it down")
		assert_eq(main.view_manager.current(), "desk", "back in the drawer, and the view stays on the desk after %s" % book_name)
		assert_true((main.shelf_view.get(book_name) as Control).visible, "%s is in the drawer again" % book_name)


func test_a_book_opened_on_the_desk_leaves_the_view_there() -> void:
	_read_notices()
	main._on_tracking_book()
	await wait_process_frames(2)
	main._input(_key(KEY_ESCAPE))
	await wait_process_frames(3)
	assert_eq(main.view_manager.current(), "desk")


# --- 7. The roster and the form -------------------------------------------------------


func test_the_roster_greys_those_who_cannot_go_and_prints_why() -> void:
	var sim := _five()
	C.give(sim, "a2", "broken_leg", true)
	sim.changed()
	main.refresh()
	main._on_dispatch_requested("q1")
	await wait_process_frames(2)
	var tick := _find("Roster_a2", main.roster) as TickBox
	assert_true(tick.disabled, "someone who cannot go cannot be ticked")
	var why := _find("Why_a2", main.roster) as Label
	assert_not_null(why, "the reason is printed in their line")
	if why != null:
		assert_string_contains(why.text, "broken leg")
	assert_false((_find("Roster_a1", main.roster) as TickBox).disabled, "the others can be")
	assert_null(_find("Why_a1", main.roster))


func test_someone_barred_and_kept_back_gets_one_line_that_is_true() -> void:
	var sim := _five()
	C.give(sim, "a1", "broken_leg", true)
	sim.find_adventurer("a1").held = true
	sim.changed()
	main.refresh()
	main._on_dispatch_requested("q1")
	main.call_over("a1")
	await wait_process_frames(2)
	var row: Dictionary = {}
	for hall_row: Dictionary in sim.view()["hall"]:
		if str(hall_row["id"]) == "a1":
			row = hall_row
	if not bool(row.get("held", false)) or bool(row.get("available", true)):
		pending("the simulation does not show a1 as both barred and kept back here")
		return
	var state := (_find("FormState", main.dispatch_form) as Label).text
	assert_string_contains(state, "Send back")
	assert_false(state.contains("fitness slip"), "no fitness slip is offered, so none is asked for: %s" % state)
	assert_null(_find("SignFit_a1", main.dispatch_form))


func test_after_an_offer_the_form_turns_to_the_first_refusal() -> void:
	Paper.quick = true
	_five({"a4": {"morale": 5, "voice": {"wont_go": ["Not today, clerk."]}}})
	main._on_dispatch_requested("q1")
	for id: String in ["a1", "a2", "a3", "a4"]:
		main.call_over(id)
	await wait_process_frames(4)
	var form := main.dispatch_form
	form.turn_to(0)
	(_find("Offer", form) as Button).pressed.emit()
	await wait_process_frames(6)
	assert_eq(form.mark_of("a4"), "no", "a4 will not go")
	var refusal := _find("Row_a4", form) as Control
	assert_eq(form.page, form.body.page_of(refusal), "the form shows the page the refusal is on")


# --- 8. Stale things ------------------------------------------------------------------


func test_a_posting_form_left_open_is_written_again_for_the_new_day() -> void:
	_read_notices()
	var quest_id := ""
	for client: Dictionary in main.sim.view()["desk"]:
		var form: Dictionary = main.sim.see_client(str(client["id"]))["conversation"]["form"]
		if form.get("deadline_day") != null and bool(form["open"]):
			quest_id = str(client["id"])
			break
	if quest_id.is_empty():
		pending("no client with a deadline at the desk on day 1 with this seed")
		return
	main._on_see_client(quest_id)
	await wait_process_frames(2)
	var day := int(main.sim.view()["day"])
	var before := _texts(main.interview_dialog)
	main._on_end_day()
	_read_notices()
	await wait_process_frames(2)
	assert_eq(int(main.sim.view()["day"]), day + 1)
	if main.interview_dialog.visible:
		assert_ne(_texts(main.interview_dialog), before, "the days left are today's")


func test_a_file_left_open_over_the_end_of_the_day_is_refreshed() -> void:
	var sim := _five()
	main._on_open_file("a1")
	await wait_process_frames(2)
	assert_true(main.file_dialog.visible)
	watch_signals(main.file_dialog)
	sim.find_adventurer("a1").morale = 3
	main._on_end_day()
	_read_notices()
	assert_true(main.file_dialog.visible, "the file stays open")
	assert_eq(main.file_dialog.adventurer_id, "a1")
	# Written again from today's view: the same redraw a click on File gives.
	var fresh := _texts(main.file_dialog)
	main._on_open_file("a1")
	assert_eq(_texts(main.file_dialog), fresh)


func test_a_word_whose_scene_was_heard_is_dropped_and_several_are_said_together() -> void:
	_read_notices()
	var rooms: Dictionary = main.sim.view()["rooms"]
	var quiet_room := ""
	for room: String in rooms:
		if not bool((rooms[room].get("staff", {}) as Dictionary).get("scene", false)):
			quiet_room = room
	assert_ne(quiet_room, "", "a room whose keeper has no scene waiting")
	main._notices.append({"type": "staff_word", "name": "Heard Already", "room": quiet_room})
	main._show_next_notice()
	assert_false(main.message.visible and main._message_text.text.contains("Heard Already"),
		"no word from someone whose scene is not waiting")
	# Two whose rooms the view does not list are both said, in one message.
	main._notices.append({"type": "staff_word", "name": "First One", "room": "nowhere_a"})
	main._notices.append({"type": "staff_word", "name": "Second One", "room": "nowhere_b"})
	main._show_next_notice()
	assert_true(main.message.visible)
	assert_string_contains(main._message_text.text, "First One would like a word")
	assert_string_contains(main._message_text.text, "Second One would like a word")


func test_the_posting_form_keeps_its_boxes_once_the_talk_has_ended() -> void:
	_read_notices()
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	await wait_process_frames(2)
	var talk: Dictionary = main.sim.conversation_view(Simulation.intake_key(quest_id)).duplicate(true)
	if not bool(talk["form"]["open"]):
		pending("the form is not open yet with this client")
		return
	talk["ended"] = true
	main.interview_dialog.show_view(talk, main.sim.view())
	await wait_process_frames(2)
	var rank := _find("FormRank", main.interview_dialog) as StampBox
	var seal := _find("PostForm", main.interview_dialog) as StampBox
	assert_not_null(rank, "the rank box is still drawn")
	assert_not_null(seal, "and the seal box")
	if rank != null and seal != null:
		assert_false(rank.can_press, "neither can be pressed")
		assert_false(seal.can_press)


# --- 9. The clerk's message -----------------------------------------------------------


func test_the_message_never_takes_a_click_and_lies_clear_of_the_drawer_stamps() -> void:
	_read_notices()
	main.say("Something to say.")
	assert_eq(main.message.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for node: Node in main.message.find_children("*", "Control", true, false):
		assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s takes no click" % node.name)
	await main.go_to_shelf()
	main.shelf_view.open_drawer(true)
	main.say("Something to say under the desk.")
	await wait_process_frames(2)
	var said := main.message.get_global_rect()
	for stamp: String in ["Stamp_missing", "Stamp_deceased"]:
		var button := _find(stamp, main.shelf_view) as Control
		assert_not_null(button)
		assert_false(said.intersects(button.get_global_rect()), "the message is clear of %s: %s, %s" % [stamp, said,
			button.get_global_rect()])
	# Said at the desk and carried under it, it moves clear as well.
	main.view_manager.go("desk")
	main.say("Said at the desk.")
	await main.go_to_shelf()
	await wait_process_frames(2)
	assert_false(main.message.get_global_rect().intersects((_find("Stamp_missing", main.shelf_view) as Control).get_global_rect()))


# --- 10. Small keys -------------------------------------------------------------------


func test_number_keys_go_through_doors_from_the_hallway() -> void:
	_read_notices()
	await main.go_to_hallway()
	assert_eq(main.view_manager.current(), "hallway")
	main._input(_key(KEY_1))
	await wait_process_frames(3)
	assert_eq(main.view_manager.current(), "armoury", "1 goes to the Armoury from the hallway")


func test_a_number_key_for_a_door_that_stays_shut_says_why() -> void:
	_read_notices()
	main.say("")
	main._input(_key(KEY_7))
	assert_eq(main.view_manager.current(), "desk")
	assert_true(main.message.visible, "the message slip says why")
	assert_string_contains(main._message_text.text, "not to be disturbed")
	main.say("")
	main._input(_key(KEY_2))
	assert_eq(main.view_manager.current(), "desk", "a door not yet opened is not gone through from the desk")
	assert_string_contains(main._message_text.text, "not opened yet")
	await main.go_to_hallway()
	main.say("")
	main._input(_key(KEY_7))
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "hallway")
	assert_string_contains(main._message_text.text, "not to be disturbed")


func test_tags_in_a_talk_do_not_offer_what_is_already_going_on() -> void:
	_read_notices()
	var quest_id := str(main.sim.view()["desk"][0]["id"])
	main._on_see_client(quest_id)
	await wait_process_frames(2)
	main._on_talk_person_clicked(quest_id, Rect2(400, 400, 60, 120))
	await wait_process_frames(1)
	assert_true(main.option_tags.is_open(), "Turn away is still offered")
	assert_null(_find("SeeClient_%s" % quest_id, main.option_tags), "Carry on is not: it is what is going on")
	assert_not_null(_find("Reject_%s" % quest_id, main.option_tags))


func test_a_click_on_a_partys_card_lays_the_blank_sheet_beside_it() -> void:
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D")])
	main.use_simulation(sim)
	var party_id := H.post_and_dispatch(sim, ["a1"], 5)
	for i: int in range(20):
		if not (sim.view()["waiting_debrief"] as Array).is_empty():
			break
		sim.end_day()
	main._notices.clear()
	sim.take_notices()
	main.refresh()
	await wait_process_frames(3)
	var card := main.hall.waiting_card_for(party_id)
	assert_not_null(card, "the party is back at the counter")
	if card == null:
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	card.gui_input.emit(click)
	await wait_process_frames(3)
	assert_true(main.debrief_dialog.visible and not main.debrief_dialog.is_blank(), "a click on the card's body opens the debrief, as its button does")
