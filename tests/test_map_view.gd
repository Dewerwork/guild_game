extends GutTest
## The clerk's map on the dispatch form (regional map M2; brief 7.5): the
## map is drawn from the views it is given, a click on it sends the party by
## a place (Shift for the way home) and a second click takes the place out,
## the days and the desk's guess are written under it, and a party that
## would rather go its own way has it drawn in pencil, to be taken with
## "Take their way". With routes off, or for a job in town, there is no map.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const MapView := preload("res://ui/map/map_view.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")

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


func _start(overrides: Dictionary = ON, fields: Dictionary = {"region_place": "coldwater"}) -> Simulation:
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
	assert_string_contains(note, "unmapped")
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
