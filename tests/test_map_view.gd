extends GutTest
## The clerk's map on the dispatch form (regional map M2; brief 7.5): the
## map is drawn from the views it is given, a click on it sends the party by
## a place (Shift for the way home) and a second click takes the place out,
## the days and the desk's guess are written under it, and a party that
## would rather go its own way has it drawn in pencil, to be taken with
## "Take their way". With routes off, or for a job in town, there is no map.
## The clerk's own map (M4) lies small on the desk and opens out big.
## Unfolded, it lies on the desk itself and the view leans in over it,
## inside the desk view (desk build brief DS4: DR-21 to DR-23, DR-32 to
## DR-35, DR-40, DR-41, DB-1, DB-2, DB-6, DB-7). It is drawn as a regular
## map, named where there is room, with the marks' new looks and their key,
## and the plot's facts drawn like any other (stage M10).

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const MapView := preload("res://ui/map/map_view.gd")
const MapMarks := preload("res://ui/map/map_marks.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const Paper := preload("res://ui/paper/paper.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const StampRack := preload("res://ui/desk/stamp_rack.gd")

const ON := {"region.enabled": true, "route.enabled": true}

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


## Wendle: a timid party would rather keep to the roads there.
func _start(overrides: Dictionary = ON, fields: Dictionary = {"region_place": "wendle"}) -> Simulation:
	var timid := {"temperament": {"courage": 20}}
	var quest := {"party_size": 2, "visible_tags": []}
	quest.merge(fields, true)
	var sim := H.quiet_sim(quest, [H.adventurer("a1", "Fighter", "D", timid), H.adventurer("a2", "Cleric", "D", timid)],
		overrides)
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	main.open_slip_tags("q1", Rect2(400, 300, 20, 20))
	(main.option_tags.find_child(H.box_name("Dispatch_q1"), true, false) as BaseButton).pressed.emit()
	await wait_process_frames(1)
	main.slip_reader.put_away()
	return sim


func _form() -> DispatchForm:
	return main.dispatch_form


func _find(node_name: String) -> Node:
	return _form().find_child(node_name, true, false)


func test_days_are_written_to_the_half_day() -> void:
	assert_eq(MapView.days_words(0.2), "½ day")
	assert_eq(MapView.days_words(1.0), "1 day")
	assert_eq(MapView.days_words(1.4), "1½ days")
	assert_eq(MapView.days_words(5.3), "5½ days")
	assert_eq(MapView.days_words(6.8), "7 days")


func test_a_click_names_a_cell_and_shift_means_the_way_home() -> void:
	var view := MapView.new()
	add_child_autofree(view)
	view.custom_minimum_size = Vector2(320, 320)
	view.size = Vector2(320, 320)
	view.show_map({"size": 64, "guild": [32, 32], "terrain": [], "survey": [], "ways": [], "crossings": [], "places": []})
	assert_eq(view.cell_at(Vector2(12, 7)), Vector2i(2, 1))
	assert_eq(view.cell_at(Vector2(-1, 7)), Vector2i(-1, -1))
	assert_eq(view.centre(Vector2i(2, 1)), Vector2(12.5, 7.5))
	watch_signals(view)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(12, 7)
	click.shift_pressed = true
	view._gui_input(click)
	assert_signal_emitted_with_parameters(view, "cell_clicked", [Vector2i(2, 1), true])


func test_waypoints_go_in_the_order_the_route_passes_them_and_come_out_again() -> void:
	var route := {"cells": [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0], [5, 0]], "points": [[4, 1]]}
	var points := DispatchForm.waypoints_after_click(route, Vector2i(1, 2))
	assert_eq(points, [[1, 2], [4, 1]], "a place nearer the start goes first")
	route["points"] = points
	assert_eq(DispatchForm.waypoints_after_click(route, Vector2i(5, 3)), [[1, 2], [4, 1], [5, 3]])
	assert_eq(DispatchForm.waypoints_after_click(route, Vector2i(4, 2)), [[1, 2]], "a click by a ring takes it out")


func test_the_form_shows_the_way_there_and_home() -> void:
	await _start()
	var block := _find("RouteMap") as Control
	assert_true(block.visible, "the map is on the form")
	var map := _find("MapView") as MapView
	assert_false(map._map.is_empty(), "drawn from the clerk's map")
	var note := str((_find("RouteNote") as Label).text)
	assert_string_contains(note, "There: ")
	assert_string_contains(note, "Home: ")
	assert_false(note.contains("unmapped"), "the map is charted from the start (M10)")
	assert_false((_find("TakeTheirWay") as Control).visible, "nobody has argued yet")


func test_a_click_on_the_map_sends_them_by_a_place() -> void:
	var sim: Simulation = await _start()
	var map := _find("MapView") as MapView
	map.cell_clicked.emit(Vector2i(30, 36), false)
	assert_eq(sim.route_plans["q1"]["out"], [[30, 36]])
	assert_eq(_form()._route_view["out"]["points"], [[30, 36]], "the form draws the new route")
	map.cell_clicked.emit(Vector2i(31, 36), false)
	assert_eq(sim.route_plans["q1"]["out"], [], "a click beside the ring takes it out")
	map.cell_clicked.emit(Vector2i(30, 28), true)
	assert_eq(sim.route_plans["q1"]["back"], [[30, 28]], "Shift: the way home")
	assert_eq(sim.action_log.filter(func(a: Dictionary) -> bool: return a["action"] == "plan_route").size(), 3)


func test_a_party_that_would_rather_go_its_own_way_says_so_and_the_clerk_can_take_it() -> void:
	var sim: Simulation = await _start()
	main.call_over("a1")
	main.call_over("a2")
	main._on_offer("q1", ["a1", "a2"], [])
	var argued := str((_find("RouteArgued") as Label).text)
	assert_string_contains(argued, "would rather go their own way")
	assert_true((_find("TakeTheirWay") as Control).visible)
	assert_true((_find("MapView") as MapView)._theirs, "their way is drawn in pencil")
	(_find("TakeTheirWay") as BaseButton).pressed.emit()
	assert_eq(sim.route_plans["q1"]["theirs"], ["a1", "a2"])
	assert_string_contains(str((_find("RouteArgued") as Label).text), "which you took")
	assert_false((_find("TakeTheirWay") as Control).visible)


func test_with_routes_off_there_is_no_map() -> void:
	await _start({"region.enabled": true, "route.enabled": false})
	assert_false((_find("RouteMap") as Control).visible)
	assert_false((_find("RouteHeading") as Control).visible)


func test_a_job_in_town_has_no_map() -> void:
	await _start(ON, {})
	assert_false((_find("RouteMap") as Control).visible)


# --- The clerk's map, small on the desk and opened out big (M4; MAP-4, MAP-5, MAP-9) ---

const GROWING := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true,
	"resolution.layers": true}


func _on_the_desk(overrides: Dictionary) -> void:
	main.use_simulation(H.quiet_sim({"region_place": "westcombe", "party_size": 2, "visible_tags": []},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], overrides))
	main.refresh()
	await wait_process_frames(1)


func test_the_map_lies_small_on_the_desk_and_opens_out_big() -> void:
	await _on_the_desk(GROWING)
	var small: MapView = main.desk_view.desk_map_view
	assert_true(main.desk_view.desk_map.visible, "lying small on the desk")
	assert_true(small.whole, "the whole map, small")
	assert_eq(small.cells(), int(main.sim.region_map_view()["size"]), "the clerk's map drawn on it")
	assert_false(small.shows("lie"), "as the big sheet first shows it")
	main.desk_view.desk_map.pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk")
	assert_true(main.map_paper.visible, "opened out on the desk")
	var view := main.map_paper.map_view
	assert_gt(view.custom_minimum_size.x, small.size.x * 2.0, "much bigger")
	assert_true(view.whole, "the whole map")
	assert_true(view.shows("terrain"))
	assert_false(view.shows("lie"), "the lie of the land is ticked on to read it")
	main.map_paper.boxes["lie"].button_pressed = true
	assert_true(view.shows("lie"))
	main.map_paper.boxes["pencil"].button_pressed = false
	assert_false(view.shows("pencil"), "each layer is ticked off its own box")
	assert_eq(main.map_paper.overflowed(), [] as Array[String], "it fits its sheet")
	assert_false(main.map_paper.note_line.editable, "nothing to write at until a cell is picked")
	view.cell_clicked.emit(Vector2i(30, 31), false)
	assert_eq(view.picked, Vector2i(30, 31))
	assert_true(main.map_paper.note_line.editable)
	main.map_paper.note_line.text_submitted.emit("Ask about the mill")
	await wait_process_frames(1)
	assert_eq(str(main.sim.region_map_view()["notes"][0]["text"]), "Ask about the mill", "the clerk's note (MAP-3)")
	main.map_paper.pick(Vector2i(30, 31))
	assert_eq(main.map_paper.note_line.text, "Ask about the mill", "the note there, to change")
	main.map_paper.put_away()
	await wait_process_frames(1)
	assert_true(main.desk_view.desk_map.visible, "put down small again")
	assert_true(small.shows("lie"), "with the layers as ticked")
	assert_false(small.shows("pencil"))


func test_without_the_map_growing_there_is_no_map_on_the_desk() -> void:
	await _on_the_desk(ON)
	assert_false(main.desk_view.desk_map.visible)


func test_a_marker_on_the_map_is_raised_and_struck_by_hand() -> void:
	await _on_the_desk(GROWING)
	var road := str(main.sim.data.roads[0]["id"])
	RoadNotes.hear(main.sim, road, "wolves in daylight", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	main.desk_view.desk_map.pressed.emit()
	await wait_process_frames(2)
	var mark: Dictionary = (main.sim.region_map_view()["markers"] as Array).filter(
		func(each: Dictionary) -> bool: return int(each["id"]) >= 0)[0]
	main.map_paper.pick(Vector2i(int(mark["x"]), int(mark["y"])))
	var raise: BaseButton = main.map_paper.find_child("RaiseMarker", true, false)
	assert_not_null(raise, "a box to raise it")
	raise.button_pressed = true
	await wait_process_frames(1)
	mark = (main.sim.region_map_view()["markers"] as Array).filter(func(each: Dictionary) -> bool: return int(each["id"]) >= 0)[0]
	assert_eq(str(mark["level"]), "likely")
	assert_true(bool(mark["by_hand"]))
	main.map_paper.pick(Vector2i(int(mark["x"]), int(mark["y"])))
	(main.map_paper.find_child("StrikeMarker", true, false) as BaseButton).button_pressed = true
	await wait_process_frames(1)
	mark = (main.sim.region_map_view()["markers"] as Array).filter(func(each: Dictionary) -> bool: return int(each["id"]) >= 0)[0]
	assert_true(bool(mark["struck"]))


func test_the_map_shows_the_markers_heard_of_within_the_days_ticked() -> void:
	await _on_the_desk(GROWING)
	var road := str(main.sim.data.roads[0]["id"])
	RoadNotes.hear(main.sim, road, "wolves in daylight", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	RoadNotes.hear(main.sim, road, "quiet", RoadNotes.CLIENT, "Ma Tull", "client:q8")
	((main.sim.map_notes[MapNotes.MARKERS] as Array)[0] as Dictionary)["heard_day"] = main.sim.calendar.day - 10
	main.desk_view.desk_map.pressed.emit()
	await wait_process_frames(2)
	var view := main.map_paper.map_view
	var marks: Array = main.sim.region_map_view()["markers"]
	var old: Dictionary = marks.filter(func(mark: Dictionary) -> bool: return str(mark["texts"][0]).begins_with("wolves"))[0]
	var new: Dictionary = marks.filter(func(mark: Dictionary) -> bool: return str(mark["texts"][0]).begins_with("quiet"))[0]
	assert_true(main.map_paper.ages[0].button_pressed, "any time, at first")
	assert_true(view.heard_within(old) and view.heard_within(new))
	main.map_paper.ages[7].button_pressed = true
	assert_false(main.map_paper.ages[0].button_pressed, "one ticked at a time")
	assert_false(view.heard_within(old), "heard of ten days ago (MRK-8)")
	assert_true(view.heard_within(new))
	main.map_paper.put_away()
	await wait_process_frames(1)
	assert_eq(main.desk_view.desk_map_view.within_days, 7, "the small map as ticked")


func test_with_the_map_the_tracking_book_has_no_roads_page() -> void:
	await _on_the_desk(GROWING)
	RoadNotes.hear(main.sim, str(main.sim.data.roads[0]["id"]), "quiet", RoadNotes.CLIENT, "Ma Tull", "client:q7")
	main.tracking_book.open_book(main.sim.view())
	await wait_process_frames(1)
	var said: Array[String] = []
	for label: Label in main.tracking_book.find_children("*", "Label", true, false):
		said.append(label.text)
	assert_false(said.has("Roads"), "the map has what is heard of the roads (CHG-5)")


# --- The map redrawn (M10) --------------------------------------------------------------


func test_the_map_is_drawn_as_a_map_named_where_there_is_room() -> void:
	await _on_the_desk(GROWING)
	await wait_process_frames(1)
	var small: MapView = main.desk_view.desk_map_view
	assert_false(small.framed, "no border, compass or scale on the small map on the desk")
	assert_eq(small.named, [] as Array[String], "too small to name anything (MAP-12)")
	assert_eq(small.mark_scale(), MapView.SMALL_MARKS, "its marks at about half size (MRK-10)")
	main.desk_view.desk_map.pressed.emit()
	await wait_process_frames(3)
	var view := main.map_paper.map_view
	var map: Dictionary = main.sim.region_map_view()
	assert_eq(str(map["town"]), "Thornwick", "the home town, drawn on the guild's cell")
	assert_has(view.named, "Thornwick", "named on the opened map")
	assert_gt(view.named.size(), 12, "and the places round it")
	var areas: Array = (map["areas"] as Array).map(func(area: Dictionary) -> String:
		return str(area["name"]).trim_prefix("The ").trim_prefix("the ").to_upper())
	assert_true(view.named.any(func(name: String) -> bool: return areas.has(name)), "areas lettered across the map")
	assert_eq(view.mark_scale(), 1.0, "the marks at their size")
	assert_not_null(main.map_paper.find_child("Key", true, false), "the key to the marks beside the layers")
	assert_eq(main.map_paper.find_child("Key", true, false).find_children("Key_*", "", true, false).size(),
		MapMarks.KEY.size(), "a line for each kind of mark")
	assert_eq(main.map_paper.page_count(), 1, "the map, its boxes, its key and the note line on one sheet")
	assert_eq(main.map_paper.overflowed(), [] as Array[String])


func test_the_plots_facts_are_drawn_like_any_other_marker() -> void:
	var reported := {"level": "reported"}
	assert_eq(MapMarks.ink({"level": "reported", "plot": true}), MapMarks.ink(reported), "no red for the plot (MAP-10, CHT-9)")
	assert_eq(MapMarks.ink({"level": "reported", "by_hand": true}), MapMarks.CLERK, "raised by hand in the clerk's ink")
	assert_lt(MapMarks.ink({"level": "hearsay"}).a, MapMarks.ink({"level": "likely"}).a, "hearsay faint")
	assert_lt(MapMarks.ink({"level": "reported", "stale": true}).a, MapMarks.ink(reported).a, "old marks faded (MRK-6)")
	assert_lt(MapMarks.ink({"level": "reported", "struck": true}).a, MapMarks.ink(reported).a, "struck ones fade (MRK-5)")
	var marks: Array = [{"level": "confirmed"}, {"level": "hearsay", "stale": true}, {"level": "hearsay"}, reported]
	marks.sort_custom(MapMarks.draw_order)
	assert_eq(marks, [{"level": "hearsay", "stale": true}, {"level": "hearsay"}, reported, {"level": "confirmed"}],
		"old marks under, the surer over the less sure")


# --- Leaning in over the map (DS4) ----------------------------------------------------


## A rect on screen in the stage's own pixels.
func _on_stage(rect: Rect2) -> Rect2:
	return Rect2(rect.position - main.global_position, rect.size)


func _esc() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	main._input(key)


func test_the_map_unfolds_on_the_desk_and_the_view_leans_in_over_it() -> void:
	await _on_the_desk(GROWING)
	var desk := main.desk_view
	assert_eq(main.map_paper.get_parent(), desk.surface, "laid on the desk, not over the screen")
	assert_lte(Paper.SIZES["map"].y, 248, "the sheet fits the leaned-in desk's 252 rows")
	assert_eq(desk.leaning, "", "level at first")
	desk.desk_map.pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.view_manager.current(), "desk", "leaning in is inside the desk view")
	assert_eq(desk.leaning, "map")
	assert_eq(desk.lean_amount, 1.0)
	# The hall is a strip of its bottom 108 rows, the desk the 252 below (DB-1, DB-3).
	assert_eq(desk.hall.position.y, HallScene.TOP_LEFT.y - float(DeskView.DESK_TOP - DeskView.STRIP), "the hall up to its strip")
	assert_almost_eq(desk.hall.position.y + desk.hall.size.y, float(DeskView.STRIP), 0.5, "its bottom rows are the strip")
	assert_eq(desk.surface.position.y, float(DeskView.STRIP), "the desk from the strip down")
	assert_eq(desk.surface.size.y, float(DeskView.LEANED_DESK))
	# The art's rows count from the hall's own top, the ceiling above the stage included.
	assert_between(HallArt.COUNTER_TOP * DeskView.S + desk.hall.position.y, 0.0, float(DeskView.STRIP),
		"the counter is in the strip")
	assert_true(main.map_paper.visible, "unfolded")
	assert_false(desk.desk_map.visible, "and no longer lying small")
	assert_eq(main.map_paper.page_count(), 1, "all on one sheet")
	var sheet := _on_stage(main.map_paper.get_global_rect())
	assert_true(Rect2(0, DeskView.STRIP, 1920, DeskView.LEANED_DESK).encloses(sheet), "on the leaned-in desk: %s" % sheet)
	assert_false(sheet.intersects(_on_stage(main.stamp_rack.get_global_rect())), "clear of the stamp rack")
	assert_gt(main.map_paper.map_view.size.y, sheet.size.y * 0.8, "the map as large as fits")
	main.map_paper.boxes["lie"].button_pressed = true
	main.map_paper.put_away()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "", "folding levels the view")
	assert_eq(desk.hall.position.y, HallScene.TOP_LEFT.y, "the hall back where it was")
	assert_almost_eq(desk.hall.position.y + desk.hall.size.y, float(DeskView.DESK_TOP), 0.5, "ending where the desk begins")
	assert_eq(desk.surface.position.y, float(DeskView.DESK_TOP))
	assert_eq(main.stamp_rack.position.y, StampRack.RECT.position.y, "the rack back at the front")
	assert_true(desk.desk_map.visible, "folded small again")
	assert_true(desk.desk_map_view.shows("lie"), "with the layers kept")


func test_a_click_on_the_sheet_folds_the_map() -> void:
	await _on_the_desk(GROWING)
	await main.open_map()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(12, 12)
	main.map_paper._gui_input(press)
	assert_true(main.map_paper.visible, "pressed, not yet let go")
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	main.map_paper._gui_input(release)
	await wait_process_frames(1)
	assert_false(main.map_paper.visible, "a click on it again folds it (DR-33)")
	assert_eq(main.desk_view.leaning, "")


func test_leaning_in_spreads_the_desk_and_moves_nothing_on_it() -> void:
	await _on_the_desk(GROWING)
	var desk := main.desk_view
	var uid := H.stock(main.sim, "spell_scrolls")
	main.sim.move_item(uid, "desk")
	main.refresh()
	desk.show_waiting_form(true)
	await wait_process_frames(1)
	var key := "item:%d" % uid
	var place := desk.layout.desk_place(key)
	var piece := desk.piece_for(key)
	var form_at := desk.waiting_form.position
	assert_eq(piece.position, Vector2(float(place["x"]), float(place["y"])), "level, where the record keeps it")
	await main.open_map()
	var spread := Vector2(float(place["x"]), roundf(float(place["y"]) * DeskView.SPREAD / DeskView.S) * DeskView.S)
	assert_eq(piece.position, spread, "leaned in, its place spread down the desk (y times 7/4), on the grid")
	assert_eq(desk.tray.position, Vector2(DeskView.TRAY_AT.x, 180.0), "the tray too: 102 times 7/4, on the grid")
	assert_eq(desk.layout.desk_place(key), place, "its place is unchanged")
	assert_eq(piece.size, DeskView.THING, "its picture unchanged")
	assert_true(desk.motion.is_still(), "nothing on the desk moves")
	await main.level_view()
	assert_eq(piece.position, Vector2(float(place["x"]), float(place["y"])), "level again, where it lay")
	assert_eq(desk.waiting_form.position, form_at, "folding leaves the desk as it was (DR-35)")
	assert_eq(desk.tray.position, DeskView.TRAY_AT)


func test_leaning_takes_the_same_time_each_way() -> void:
	await _on_the_desk(GROWING)
	var desk := main.desk_view
	desk.skip_moves = false
	var start := Time.get_ticks_msec()
	desk.lean_in("map")
	assert_true(desk.is_leaning_moving(), "a move, not a cut")
	await desk.lean_settled()
	var going_in := Time.get_ticks_msec() - start
	assert_eq(desk.lean_amount, 1.0)
	start = Time.get_ticks_msec()
	desk.lean_out()
	assert_true(desk.is_leaning_moving())
	await desk.lean_settled()
	var coming_out := Time.get_ticks_msec() - start
	assert_eq(desk.lean_amount, 0.0)
	assert_between(going_in, 300, 800, "about %.1f seconds in" % DeskView.LEAN_SECONDS)
	assert_almost_eq(float(going_in), float(coming_out), 150.0, "the same time each way (DR-21)")
	desk.skip_moves = true
	desk.lean_in("map")
	assert_eq(desk.lean_amount, 1.0, "with moves skipped, a cut")
	desk.lean_out()
	assert_eq(desk.lean_amount, 0.0)


func test_esc_folds_the_map_before_anything_else() -> void:
	await _on_the_desk(GROWING)
	H.post(main.sim, "q1", "D", 2)
	main.refresh()
	await main.open_map()
	# A slip read close lies over everything, the map included.
	main.read_slip("q1")
	assert_true(main.slip_reader.visible and main.map_paper.visible)
	_esc()
	await wait_process_frames(1)
	assert_false(main.map_paper.visible, "Esc folds the map first")
	assert_eq(main.desk_view.leaning, "", "and levels the view")
	assert_true(main.slip_reader.visible, "before anything else is put down")
	_esc()
	assert_false(main.slip_reader.visible, "then Esc goes on as it did")
	assert_eq(main.view_manager.current(), "desk")


func test_someone_clicked_in_the_strip_has_their_tags_opened_once_the_view_levels() -> void:
	await _on_the_desk(GROWING)
	var desk := main.desk_view
	await main.open_map()
	var figure: Control = null
	for id: String in ["a1", "a2"]:
		var each := main.hall.figure_for("adventurer", id)
		if each != null and each.visible and _on_stage(each.get_global_rect()).get_center().y < DeskView.STRIP:
			figure = each
	assert_not_null(figure, "someone shows in the strip")
	if figure == null:
		return
	desk.skip_moves = false
	(figure as BaseButton).pressed.emit()
	assert_false(main.option_tags.is_open(), "not while the view levels")
	assert_false(main.map_paper.visible, "the map folded first")
	await wait_seconds(DeskView.LEAN_SECONDS + 0.2)
	assert_eq(desk.lean_amount, 0.0, "level")
	assert_true(main.option_tags.is_open(), "then their tags open (DB-6)")
	assert_true(_on_stage(figure.get_global_rect()).get_center().y > DeskView.STRIP, "beside them where they stand, level")


func test_a_click_on_the_desk_outside_the_map_only_folds_it() -> void:
	await _on_the_desk(GROWING)
	var desk := main.desk_view
	await main.open_map()
	watch_signals(desk)
	# Over the morning tray, at the desk's left, beside the map.
	var at := desk.tray.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
	await wait_process_frames(1)
	assert_false(main.map_paper.visible, "the map folded")
	assert_eq(desk.leaning, "", "the view level")
	assert_signal_not_emitted(desk, "tray_pressed", "and the tray under the click not taken up")


func test_nothing_rings_at_the_desk_when_someone_arrives_leaned_in() -> void:
	await _on_the_desk(GROWING)
	await main.open_map()
	# Everyone at the counter is new to the bell.
	main._at_counter = {}
	main.refresh()
	await wait_process_frames(1)
	assert_false(main.bell_mark.visible, "no bell at the desk (DB-7)")
	assert_eq(main.view_manager.current(), "desk", "nothing changes the view (DR-40)")
	assert_eq(main.desk_view.leaning, "map", "still leaned in")
	assert_true(main.map_paper.visible, "the map still open")
	assert_false(main.desk_view.desk_map.visible, "and not also lying small")


func test_leaving_the_desk_leaves_it_level_with_the_map_folded() -> void:
	await _on_the_desk(GROWING)
	await main.open_map()
	await main.view_manager.go("shelf")
	assert_false(main.map_paper.visible)
	assert_eq(main.desk_view.leaning, "")
	assert_eq(main.desk_view.lean_amount, 0.0)
