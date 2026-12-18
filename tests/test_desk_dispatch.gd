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
const C := preload("res://tests/test_conditions.gd")
const GaugeArt := preload("res://ui/art/gauge_art.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true}
## With the clerk's map to unfold and the reading kit to raise.
const MAP_AND_KIT := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "region.enabled": true,
	"route.enabled": true, "nav.enabled": true, "map.enabled": true}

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
## desk's space, and lets it go there. Leaned in, that corner is drawn
## further down the desk, spread as the view spreads it.
func _drag(key: String, corner: Vector2) -> void:
	var piece := main.desk_view.piece_for(key)
	assert_not_null(piece, "%s lies on the desk" % key)
	if piece == null:
		return
	var from := piece.get_global_rect().get_center()
	var drawn := main.desk_view.on_desk(corner)
	var to := (piece.get_parent() as Control).get_global_transform() * (drawn + piece.size / 2.0)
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


func _key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	main._input(key)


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
	# Leaned in over it (quest slip QS4, QB-12): each file lies over the one
	# to its left by its right margin only, 12 or 13 art pixels, and none
	# over the slip; the last ends an art pixel short of the lever.
	assert_eq(main.desk_view.leaning, "dispatch", "the view leans in over the slip")
	var wide := float(DeskView.FOLDER_ART.x * DeskView.S)
	assert_eq(DeskView.ROW_PLACES[0].x + wide - DeskView.ROW_PLACES[1].x, 36.0, "the left inner over the left outer")
	assert_eq(DeskView.ROW_PLACES[2].x + wide - DeskView.ROW_PLACES[3].x, 39.0, "the right outer over the right inner")
	assert_lte(DeskView.ROW_PLACES[1].x + wide, DeskView.WORK_AT.x, "two places left of the slip")
	assert_gte(DeskView.ROW_PLACES[2].x, DeskView.WORK_AT.x + slip.sheet_size().x, "and two right of it")
	assert_eq(DeskView.ROW_PLACES[3].x + wide, DeskView.LEVER_AT.x - DeskView.S, "an art pixel short of the lever")
	for place: Vector2 in DeskView.ROW_PLACES:
		assert_true(DeskView.FOLDER_SLOTS.has(place), "a folder's own place")
	# The file over another covers its margin, none of its words.
	await _lay_in_row("a1", 2)
	await _lay_in_row("a2", 3)
	var words := main.desk_view.piece_for("file:a1").find_child("Lines", true, false) as Control
	var over := main.desk_view.piece_for("file:a2")
	assert_lte(words.get_global_rect().end.x, over.get_global_rect().position.x, "the words clear of the file over them")
	assert_gt(main.desk_view.motion.footprint("file:a1").end.x, DeskView.ROW_PLACES[3].x, "which lies over its margin")


## Dispatch leans the view in over the job's slip (quest slip QS4, QB-13):
## it lies at its place, spread down the leaned-in desk as everything on it
## is, 6 art rows clear of each edge. Put it back levels the view.
func test_dispatch_leans_in_over_the_slip_and_put_it_back_levels_the_view() -> void:
	await _start()
	var desk := main.desk_view
	var slip := desk.job_slip
	assert_eq(desk.leaning, "dispatch")
	assert_eq(desk.lean_amount, 1.0, "all the way in")
	assert_eq(slip.sheet_size(), Vector2(390, 720), "130 by 240 art pixels")
	assert_eq(slip.position, desk.on_desk(DeskView.WORK_AT), "at its place, spread as the desk is")
	var leaned := Rect2(0, DeskView.STRIP, DeskView.DESK.size.x, DeskView.LEANED_DESK)
	var lies := Rect2(desk.get_global_transform().affine_inverse() * slip.get_global_position(), slip.sheet_size())
	assert_true(leaned.grow(-3.0 * DeskView.S).encloses(lies), "inside the leaned-in desk, with room: %s" % lies)
	assert_almost_eq(lies.position.y - leaned.position.y, 6.0 * DeskView.S, 0.5, "6 art rows below its back edge")
	assert_almost_eq(leaned.end.y - lies.end.y, 6.0 * DeskView.S, 0.5, "and 6 above its front")
	assert_false(desk.find_child("LeanedDesk", true, false).visible, "the desk takes clicks: nothing covers it")
	(slip.find_child("PutBack", true, false) as BaseButton).pressed.emit()
	await desk.lean_settled()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "", "put back, the view levels")
	assert_eq(desk.lean_amount, 0.0)


func test_a_person_clicked_in_the_strip_joins_the_row_with_the_view_still_leaned() -> void:
	await _start()
	var desk := main.desk_view
	main.hall.person_clicked.emit("adventurer", "a1", Vector2.ZERO)
	await wait_process_frames(2)
	assert_eq(main.job_row(), ["a1"] as Array[String], "their file goes down in the row")
	assert_eq(_corner("file:a1"), DeskView.ROW_PLACES[1], "in the first free place")
	assert_eq(desk.leaning, "dispatch", "and the view stays leaned in (QB-14)")
	assert_eq(main.view_manager.current(), "desk")
	main.hall.person_clicked.emit("adventurer", "a1", Vector2.ZERO)
	await wait_process_frames(1)
	assert_eq(main.job_row(), ["a1"] as Array[String], "clicked again, they keep their place")
	main.hall.person_clicked.emit("guide", "outgoing_clerk", Vector2.ZERO)
	await wait_process_frames(1)
	assert_eq(main._message_text.text, "Put the slip back first.", "anyone else in the hall waits")
	assert_false(main.option_tags.is_open(), "no tags open")
	assert_eq(desk.leaning, "dispatch")
	desk.level_pressed.emit()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "dispatch", "a click on the strip does not level it either")


func test_the_map_and_a_kit_take_the_view_from_the_slip_and_give_it_back() -> void:
	await _start(MAP_AND_KIT)
	var desk := main.desk_view
	await _lay_in_row("a1", 1)
	var leanings: Array[String] = []
	desk.leaning_changed.connect(func(what: String) -> void: leanings.append(what))
	assert_true(desk.desk_map.visible, "the map lies small on the desk, its edge clear of the slip")
	await main.open_map()
	assert_eq(desk.leaning, "map")
	assert_false(desk.job_slip.is_visible_in_tree(), "the slip is put by while the map is out")
	assert_eq(_corner("file:a1"), DeskView.ROW_PLACES[1], "the row's files stay where they lie")
	main.map_paper.put_away()
	await desk.lean_settled()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "dispatch", "folded, the slip has the view again")
	assert_true(desk.job_slip.is_visible_in_tree())
	_key(KEY_R)
	await main.lever_settled()
	assert_eq(desk.leaning, "reading", "the kit takes it")
	assert_false(desk.job_slip.is_visible_in_tree())
	assert_eq(_corner("file:a1"), DeskView.ROW_PLACES[1], "the hatch opens under the slip's place, not a file")
	_key(KEY_D)
	await main.lever_settled()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "dispatch", "the lever back to Desk, it gives it back")
	assert_true(desk.job_slip.is_visible_in_tree())
	assert_eq(main.job_row(), ["a1"] as Array[String], "the row as it was")
	assert_false(leanings.has(""), "the view never levelled in between: %s" % [leanings])


func test_leaving_the_desk_levels_the_view_and_coming_back_leans_in_again() -> void:
	await _start()
	var desk := main.desk_view
	await main.view_manager.go("shelf")
	await wait_process_frames(1)
	assert_eq(desk.leaning, "", "under the desk, the desk is level (QB-15)")
	assert_eq(desk.lean_amount, 0.0)
	await main.view_manager.go("desk")
	await desk.lean_settled()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "dispatch", "back at the desk, leaned in over the slip again")
	assert_eq(desk.lean_amount, 1.0)
	assert_true(desk.job_slip.is_visible_in_tree())


## Esc folds the map first, back to the slip, then puts the job away.
func test_esc_folds_the_map_before_it_puts_the_job_away() -> void:
	await _start(MAP_AND_KIT)
	var desk := main.desk_view
	await main.open_map()
	_key(KEY_ESCAPE)
	await desk.lean_settled()
	await wait_process_frames(2)
	assert_false(main.map_paper.visible, "the map folded")
	assert_eq(desk.leaning, "dispatch", "the slip has the view")
	assert_true(desk.job_slip.is_visible_in_tree())
	_key(KEY_ESCAPE)
	await desk.lean_settled()
	await wait_process_frames(2)
	assert_false(desk.job_slip.visible, "then the job is put away")
	assert_eq(desk.leaning, "")
	assert_eq(desk.lean_amount, 0.0)


## Someone on file as hurt (the infirmary's rooms on, K8) is written so in
## the party (QB-7).
func test_someone_on_file_as_hurt_is_written_so_in_the_party() -> void:
	var sim := await _start(ON.merged({"rooms.automatic": true}))
	C.give(sim, "a1", "hurt")
	main.refresh()
	await _lay_in_row("a1", 1)
	await _lay_in_row("a2", 2)
	var party := main.desk_view.job_slip.find_child("PartyNames", true, false) as Label
	assert_not_null(party, "the party, in the clerk's hand")
	assert_eq(party.text, "%s, hurt\n%s" % [main._name_of("a1"), main._name_of("a2")], "in the row's order")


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
	# Let go on the slip where the ledger does not lie over it.
	var below := maxf(slip_rect.get_center().y + 90, main.armoury_dialog.get_global_rect().end.y + 30)
	await _carry(line.get_global_rect().get_center(), Vector2(slip_rect.end.x - 15, below))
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
	# Leaned in, the desk's places are spread when drawn, so a piece let go
	# lies within a pixel of its corner, not on it. The map lies under the
	# slip's left side and pushes a piece off it, so it goes right of the map.
	var on_slip := DeskView.WORK_AT + Vector2(150, 200)
	await _drag("item:%d" % draught, on_slip)
	assert_eq(main.job_kit(), [shield] as Array[int], "one in the row: a second piece is refused")
	assert_almost_eq(_corner("item:%d" % draught), on_slip, Vector2.ONE, "it lies on the slip, unticked")
	await _lay_in_row("a2", 2)
	await _drag("item:%d" % draught, on_slip + Vector2(36, 30))
	assert_eq(main.job_kit(), [shield, draught] as Array[int], "two in the row: the piece ticks")
	assert_almost_eq(_corner("item:%d" % draught), on_slip + Vector2(36, 30), Vector2.ONE, "and stays where it was let go")
	assert_string_contains((slip.find_child("Kit", true, false) as Label).text, main._ledger_row(draught)["name"])
	# Dragged off the slip, each is unticked; the card is gone.
	await _drag("card:%d" % shield, Vector2(1500, 300))
	assert_eq(main.job_kit(), [draught] as Array[int], "the card dragged off unticks it")
	assert_null(main.desk_view.piece_for("card:%d" % shield), "and the card is gone")
	await _drag("item:%d" % draught, Vector2(1500, 300))
	assert_eq(main.job_kit(), [] as Array[int], "the piece dragged off unticks it")
	assert_not_null(main.desk_view.piece_for("item:%d" % draught), "and it lies where it was left")


func test_the_gauge_at_the_desk_follows_cover_view() -> void:
	var sim := await _start()
	var gauge = main.desk_view.gauge
	var shield := H.stored_uid(sim, "guild_shield")
	var needle_for := func(cover: Dictionary) -> float:
		var levels := int(cover["gauge"]["levels"])
		return GaugeArt.REST if levels <= 0 else GaugeArt.angle_for(float(cover["gauge"]["covered"]) / levels)
	assert_true(gauge.is_up(), "the gauge stands up over the slip")
	assert_eq(gauge.angle(), needle_for.call(sim.cover_view("q1", [], [])), "nobody yet")
	await _lay_in_row("a1", 1)
	assert_eq(gauge.angle(), needle_for.call(sim.cover_view("q1", ["a1"], [])), "one in the row")
	await _lay_in_row("a2", 2)
	assert_eq(gauge.angle(), needle_for.call(sim.cover_view("q1", ["a1", "a2"], [])), "two")
	main._on_card_dropped(shield, main.desk_view.job_slip.get_global_rect().get_center())
	await wait_process_frames(1)
	var cover := sim.cover_view("q1", ["a1", "a2"], [shield])
	assert_eq(gauge.angle(), needle_for.call(cover), "and the kit")
	var first: Dictionary = cover["lines"][0]
	assert_string_contains(gauge.window_key(0), ":%s:%s:" % [first["tag_id"], first["state"]], "each line's window")
	assert_eq(gauge.windows()[0].tooltip_text, UiKit.tip(str(first["window"])), "and its hover")
	assert_null(main.desk_view.job_slip.find_child("Gauge", true, false), "no gauge words on the slip")
	assert_null(main.desk_view.job_slip.find_child("PuzzleCover0", true, false), "nor cover words by its lines")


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
	assert_eq(main.desk_view.leaning, "", "the desk left level (QB-15)")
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
	await main.view_manager.go("desk")
	await main.desk_view.lean_settled()
	assert_eq(main.desk_view.leaning, "", "sealed, the desk is level again")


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
	await main.desk_view.lean_settled()
	assert_eq(main.desk_view.leaning, "dispatch", "leaned in over it again")
	assert_eq(main.job_row(), ["a1"] as Array[String], "with its row")
	main._input(esc)
	await wait_process_frames(3)
	assert_false(main.desk_view.job_slip.visible, "put away")
	assert_eq(main.desk_view.leaning, "", "and the view levels")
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
