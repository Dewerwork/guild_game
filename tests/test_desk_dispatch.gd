extends GutTest
## Dispatch at the desk (desk build brief DS6; DR-7, DR-8, DR-9). The job's
## slip is laid in the workspace. A folder let go beside it joins the party
## row and snaps into its place; one the motion only nudged there does not
## (rule 3); dragged away, it leaves. A piece, or its card dragged out of the
## stock ledger, let go on the slip ticks it for the party, a piece each at
## most, and dragged off it is unticked. The gauge on the slip is
## cover_view's. "Call them over" brings the row to the counter with the
## dispatch form filled from the desk, and after the seal the folders go
## back on the shelf and the cards are gone. A posting's slip lands in the
## back band, and a new file's folder lies on the desk until the day ends.
## Like test_ui.gd, these press the real buttons and move the real mouse.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true}

var main: Main
## The test runner's own panels, out of the mouse's way while these run.
var _runner_panels: Array[Node] = []


func before_all() -> void:
	for label: Node in get_tree().root.find_children("TestOutput", "", true, false):
		var panel: Node = label
		while panel.get_parent() != null and not panel.get_parent().is_ancestor_of(self):
			panel = panel.get_parent()
		if panel != label.get_tree().root and bool(panel.get("visible")):
			panel.set("visible", false)
			_runner_panels.append(panel)


func after_all() -> void:
	for panel: Node in _runner_panels:
		if is_instance_valid(panel):
			panel.set("visible", true)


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


## Three in the hall, a job posted, and its slip laid on the desk.
func _start(overrides: Dictionary = ON) -> Simulation:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D"),
		H.adventurer("a3", "Rogue", "D")], overrides)
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	main.refresh()
	await main._open_dispatch("q1")
	await wait_process_frames(2)
	return sim


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = at
	click.global_position = at
	get_viewport().push_input(click, true)


func _mouse_move(from: Vector2, at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.relative = at - from
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)


## The hand takes hold at `from`, carries it to `to` and lets go there, held
## still a moment first so nothing is thrown.
func _carry(from: Vector2, to: Vector2) -> void:
	_mouse_button(from, true)
	for step: int in range(1, 7):
		_mouse_move(from.lerp(to, (step - 1) / 6.0), from.lerp(to, step / 6.0))
		await wait_process_frames(1)
	await wait_seconds(0.15)
	_mouse_move(to, to)
	await wait_seconds(0.15)
	_mouse_button(to, false)
	await wait_process_frames(2)


## Drags a piece lying on the desk so its corner comes to `corner`, in the
## desk's space, and lets it go there.
func _drag(key: String, corner: Vector2) -> void:
	var piece := main.desk_view.piece_for(key)
	assert_not_null(piece, "%s lies on the desk" % key)
	if piece == null:
		return
	var from := piece.get_global_rect().get_center()
	var to := (piece.get_parent() as Control).get_global_transform() * (corner + piece.size / 2.0)
	await _carry(from, to)


func _press(node_name: String, root: Node) -> void:
	var button := root.find_child(H.box_name(node_name), true, false)
	assert_not_null(button, "%s is there" % node_name)
	if button == null:
		return
	if H.is_box(button):
		main.press_stamp(H.stamp_for(button, node_name), button)
	else:
		(button as BaseButton).pressed.emit()


func _corner(key: String) -> Vector2:
	return main.desk_view.motion.footprint(key).position


func _texts(root: Node) -> String:
	var out: Array[String] = []
	for label: Node in root.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return "\n".join(PackedStringArray(out))


## Lays someone's file in the party row by hand: their folder rests on the
## desk, and is dragged beside the slip, into a place.
func _lay_in_row(id: String, place: int) -> void:
	main._rest_folder(id)
	await wait_process_frames(1)
	await _drag("file:%s" % id, DeskView.ROW_PLACES[place] + Vector2(24, 0))


func test_the_jobs_slip_lies_in_the_workspace_and_the_form_waits_at_the_counter() -> void:
	await _start()
	var slip := main.desk_view.job_slip
	assert_eq(main.view_manager.current(), "desk", "Dispatch stays at the desk")
	assert_true(slip.is_visible_in_tree(), "the job's slip lies readable on the desk")
	assert_eq(slip.quest_id(), "q1")
	assert_almost_eq(slip.position.x, DeskView.WORK_AT.x, 0.5, "in the middle of the workspace")
	assert_false(main.desk_view.waiting_form.visible, "the slip stands for the form")
	assert_null(main.desk_view.find_child("DeskSlip_q1", true, false), "not also in the slip tray")
	assert_true(main.dispatch_form.visible, "the form is ready at the counter")
	assert_false(main.dispatch_form.is_visible_in_tree(), "out of sight from the desk")
	for place: int in range(DeskView.ROW_PLACES.size() - 1):
		var gap: float = DeskView.ROW_PLACES[place + 1].x - DeskView.ROW_PLACES[place].x
		assert_gte(gap, DeskView.FOLDER_ART.x * DeskView.S, "the row's places do not overlap")
	assert_lte(DeskView.ROW_PLACES[1].x + DeskView.FOLDER_ART.x * DeskView.S, DeskView.WORK_AT.x, "two places left of the slip")
	assert_gte(DeskView.ROW_PLACES[2].x, DeskView.WORK_AT.x + slip.sheet_size().x, "and two right of it")
	assert_lte(DeskView.ROW_PLACES[3].x + DeskView.FOLDER_ART.x * DeskView.S, DeskView.LEVER_AT.x, "short of the lever")


func test_a_folder_let_go_beside_the_slip_joins_the_row_and_dragged_away_leaves() -> void:
	await _start()
	main._rest_folder("a1")
	await wait_process_frames(1)
	assert_eq(main.job_row(), [] as Array[String], "a folder resting on the desk is not in the row")
	await _drag("file:a1", DeskView.ROW_PLACES[1] + Vector2(30, 0))
	assert_eq(main.job_row(), ["a1"] as Array[String], "let go against the slip's left side, it joins")
	assert_eq(_corner("file:a1"), DeskView.ROW_PLACES[1], "and snaps into its place")
	assert_string_contains(_texts(main.desk_view.job_slip), main._name_of("a1"), "the slip names the party")
	await _lay_in_row("a2", 2)
	assert_eq(main.job_row(), ["a1", "a2"] as Array[String], "the row reads left to right")
	# Into a taken place, it is refused and goes back to its own.
	await _drag("file:a2", DeskView.ROW_PLACES[1])
	assert_eq(main.job_row(), ["a1", "a2"] as Array[String])
	assert_eq(_corner("file:a2"), DeskView.ROW_PLACES[2], "back in its own place")
	# Let go between places, it leaves the row and lies where it was left.
	await _drag("file:a1", Vector2(200, 3))
	assert_eq(main.job_row(), ["a2"] as Array[String], "dragged away, it leaves")
	assert_true(main.layout.desk.has("file:a1"), "its folder still lies on the desk")


func test_a_folder_the_motion_nudges_beside_the_slip_does_not_join() -> void:
	await _start()
	main._rest_folder("a1")
	await wait_process_frames(1)
	var dropped: Array = []
	main.desk_view.piece_dropped.connect(func(key: String, _footprint: Rect2) -> void: dropped.append(key))
	main.desk_view.motion.move_to("file:a1", DeskView.ROW_PLACES[2] + Vector2(60, 0))
	main.desk_view.motion.push("file:a1", Vector2(-200, 0))
	main.desk_view.settle(90)
	await wait_process_frames(2)
	assert_lt(DeskView.ROW_PLACES[2].x - _corner("file:a1").x, DeskView.ROW_SNAP, "nudged into a place beside the slip")
	assert_eq(dropped, [], "nobody let it go")
	assert_eq(main.job_row(), [] as Array[String], "only the clerk's drop changes the row")


func test_a_piece_and_a_ledger_card_on_the_slip_tick_the_kit_a_piece_each_at_most() -> void:
	var sim := await _start()
	var shield := H.stored_uid(sim, "guild_shield")
	var draught := H.stored_uid(sim, "healing_draught")
	assert_gt(shield, 0)
	assert_gt(draught, 0)
	await _lay_in_row("a1", 1)
	var slip := main.desk_view.job_slip
	var slip_rect := slip.get_global_rect()
	# A card, dragged out of the stock ledger by the shield's line.
	main._on_armoury()
	await wait_process_frames(2)
	var line := main.armoury_dialog.find_child("Line_%d" % shield, true, false) as Control
	assert_not_null(line, "the shield's line in the ledger")
	await _carry(line.get_global_rect().get_center(), Vector2(slip_rect.end.x - 15, slip_rect.get_center().y + 90))
	assert_eq(main.job_kit(), [shield] as Array[int], "let go on the slip, its card ticks it")
	var card := main.desk_view.piece_for("card:%d" % shield)
	assert_not_null(card, "the shield's card lies on the slip")
	assert_true(main.desk_view.on_job_slip(main.desk_view.motion.footprint("card:%d" % shield)), "on it")
	assert_string_contains((slip.find_child("Kit", true, false) as Label).text, "shield")
	main.armoury_dialog.close()
	# A piece lying at the desk is its own card; one each at most.
	main.pick_up_thing(draught)
	main.put_down_on_desk(Vector2(334, 314))
	await wait_process_frames(1)
	var on_slip := DeskView.WORK_AT + Vector2(120, 200)
	await _drag("item:%d" % draught, on_slip)
	assert_eq(main.job_kit(), [shield] as Array[int], "one in the row: a second piece is refused")
	assert_eq(_corner("item:%d" % draught), on_slip, "it lies on the slip, unticked")
	await _lay_in_row("a2", 2)
	await _drag("item:%d" % draught, on_slip + Vector2(36, 30))
	assert_eq(main.job_kit(), [shield, draught] as Array[int], "two in the row: the piece ticks")
	assert_eq(_corner("item:%d" % draught), on_slip + Vector2(36, 30), "and stays where it was let go")
	assert_string_contains((slip.find_child("Kit", true, false) as Label).text, main._ledger_row(draught)["name"])
	# Dragged off the slip, each is unticked; the card is gone.
	await _drag("card:%d" % shield, Vector2(1500, 300))
	assert_eq(main.job_kit(), [draught] as Array[int], "the card dragged off unticks it")
	assert_null(main.desk_view.piece_for("card:%d" % shield), "and the card is gone")
	await _drag("item:%d" % draught, Vector2(1500, 300))
	assert_eq(main.job_kit(), [] as Array[int], "the piece dragged off unticks it")
	assert_not_null(main.desk_view.piece_for("item:%d" % draught), "and it lies where it was left")


func test_the_gauge_on_the_slip_follows_cover_view() -> void:
	var sim := await _start()
	var gauge := func() -> String:
		var label := main.desk_view.job_slip.find_child("Gauge", true, false) as Label
		return label.text if label != null else "(no gauge)"
	var shield := H.stored_uid(sim, "guild_shield")
	assert_eq(gauge.call(), str(sim.cover_view("q1", [], [])["gauge"]["text"]), "nobody yet")
	await _lay_in_row("a1", 1)
	assert_eq(gauge.call(), str(sim.cover_view("q1", ["a1"], [])["gauge"]["text"]), "one in the row")
	await _lay_in_row("a2", 2)
	assert_eq(gauge.call(), str(sim.cover_view("q1", ["a1", "a2"], [])["gauge"]["text"]), "two")
	main._on_card_dropped(shield, main.desk_view.job_slip.get_global_rect().get_center())
	await wait_process_frames(1)
	assert_eq(gauge.call(), str(sim.cover_view("q1", ["a1", "a2"], [shield])["gauge"]["text"]), "and the kit")
	var line := main.desk_view.job_slip.find_child("PuzzleLine0", true, false) as Label
	var covered: Dictionary = sim.cover_view("q1", ["a1", "a2"], [shield])["lines"][0]
	assert_string_contains(line.text, str(covered["cover"]), "each line's cover mark")


func test_call_them_over_brings_the_row_to_the_counter_with_the_form_filled() -> void:
	var sim := await _start()
	var shield := H.stored_uid(sim, "guild_shield")
	await _lay_in_row("a2", 2)
	await _lay_in_row("a1", 1)
	main._on_card_dropped(shield, main.desk_view.job_slip.get_global_rect().get_center())
	await wait_process_frames(1)
	(main.desk_view.job_slip.find_child("CallThemOver", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk", "the screen turns to the counter")
	assert_eq(main.called_over(), ["a1", "a2"] as Array[String], "those in the row, in its order")
	assert_eq(main.talk_view.people_ids(), ["a1", "a2"] as Array[String], "standing at the counter")
	var form := main.dispatch_form
	assert_eq(form.selected_ids(), ["a1", "a2"] as Array[String], "the form names them")
	assert_eq(form.selected_kit(), [shield] as Array[int], "and has the kit ticked")
	# The tag path adds to the row: one list.
	main.call_over("a3")
	await wait_process_frames(1)
	assert_eq(main.job_row(), ["a3", "a1", "a2"] as Array[String], "called from their tags, their file joins the row")
	assert_eq(_corner("file:a3"), DeskView.ROW_PLACES[0])
	main.send_back("a3")
	assert_eq(main.job_row(), ["a1", "a2"] as Array[String], "sent back, they leave it")
	# Sealed: the slip is clipped, the folders go back, the cards are gone.
	(form.find_child("Offer", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_eq(form.mark_of("a1"), "yes")
	_press("Stamp", form)
	await wait_process_frames(2)
	assert_eq(sim.parties.size(), 1, "the party is sent")
	assert_eq_deep(sim.parties[0].member_ids, ["a1", "a2"])
	assert_false(main.desk_view.job_slip.visible, "the slip is off the desk")
	assert_eq(str(main.layout.slip("q1")["state"]), "clipped", "clipped in the tracking book")
	assert_false(main.layout.desk.has("file:a1"), "the folders back on the shelf")
	assert_false(main.layout.desk.has("file:a2"))
	assert_null(main.desk_view.piece_for("card:%d" % shield), "the card gone")


func test_a_job_put_back_goes_back_in_the_tray() -> void:
	await _start()
	await _lay_in_row("a1", 1)
	(main.desk_view.job_slip.find_child("PutBack", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_false(main.desk_view.job_slip.visible)
	assert_false(main.dispatch_form.visible, "the form is put away with it")
	assert_not_null(main.desk_view.find_child("DeskSlip_q1", true, false), "the slip lies in the tray")
	assert_eq(main.job_row(), [] as Array[String])
	assert_true(main.layout.desk.has("file:a1"), "the folder lies where it was")


## Esc at the counter steps back to the desk, where the slip waits with its
## row; Esc at the desk then puts the job away, as Put it back does.
func test_esc_steps_back_to_the_slip_and_then_puts_the_job_away() -> void:
	await _start()
	await _lay_in_row("a1", 1)
	(main.desk_view.job_slip.find_child("CallThemOver", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "talk")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	main._input(esc)
	await wait_process_frames(3)
	assert_eq(main.view_manager.current(), "desk", "back at the desk")
	assert_true(main.desk_view.job_slip.is_visible_in_tree(), "the slip waits")
	assert_eq(main.job_row(), ["a1"] as Array[String], "with its row")
	main._input(esc)
	await wait_process_frames(3)
	assert_false(main.desk_view.job_slip.visible, "put away")
	assert_eq(main.job_row(), [] as Array[String])
	assert_eq(main.called_over(), [] as Array[String], "those called over go back")


func test_a_posted_slip_lands_in_the_back_band_and_goes_in_the_tray_when_laid_there() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], {})
	main.use_simulation(sim)
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	sim.set_form("q1", "rating", "D")
	sim.set_form("q1", "party_size", 1)
	sim.choose(key, "talk_fee")
	sim.choose(key, "accept_fee")
	main._on_post("q1")
	await wait_process_frames(2)
	assert_true(sim.desk_slips.has("q1"), "posted")
	assert_true(main.layout.desk.has("slip:q1"), "its slip has a place on the desk")
	var lying := main.desk_view.piece_for("slip:q1")
	assert_not_null(lying, "it lies loose on the desk")
	assert_lt(_corner("slip:q1").y, DeskView.BAND_DEEP, "in the back band, where arrivals land")
	assert_eq(lying.name, "DeskSlip_q1")
	# Clicked, its tags open as in the tray.
	(lying as BaseButton).pressed.emit()
	await wait_process_frames(1)
	assert_not_null(main.option_tags.find_child("Dispatch_q1", true, false), "it can be dispatched from there")
	main.option_tags.close()
	main.slip_reader.put_away()
	# Dragged onto the slip tray, it goes in.
	await _drag("slip:q1", DeskView.SLIP_TRAY_AT + Vector2(60, 30))
	assert_false(main.layout.desk.has("slip:q1"), "laid in the tray")
	assert_null(main.desk_view.piece_for("slip:q1"))
	assert_not_null(main.desk_view.slip_tray.find_child("DeskSlip_q1", true, false), "it lies in the tray")
	# Taken in hand and put down on the desk, it lies loose again.
	main.take_slip("q1")
	main.put_down_on_desk(Vector2(1300, 200))
	await wait_process_frames(1)
	assert_true(main.layout.desk.has("slip:q1"), "put down on the desk, it lies there")
	assert_null(main.desk_view.slip_tray.find_child("DeskSlip_q1", true, false))


func test_a_new_files_folder_lies_on_the_desk_until_the_day_ends() -> void:
	await wait_process_frames(1)
	var id := "tamsin_ferrow"
	assert_not_null(main.hall.applicant_for(id), "she waits at the counter")
	_press("Applicant_%s" % id, main)
	_press("SeeApplicant_%s" % id, main.option_tags)
	await wait_process_frames(2)
	var dialog := main.sign_up_dialog
	assert_true(dialog.is_visible_in_tree(), "the sign-up form lies on the desk")
	_press("FormClass_Fighter", dialog)
	_press("FormRank_F", dialog)
	_press("SignForm", dialog)
	await wait_process_frames(2)
	assert_false(dialog.visible, "signed")
	assert_true(main.layout.desk.has("file:%s" % id), "her new file's folder lies on the desk")
	assert_not_null(main.desk_view.piece_for("file:%s" % id))
	main._on_end_day()
	await wait_process_frames(2)
	assert_false(main.layout.desk.has("file:%s" % id), "with the day, it goes back on the shelf")
