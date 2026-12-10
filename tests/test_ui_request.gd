extends GutTest
## A request of the guild's own on the screen (plot P3 brief, 10.2 and 15):
## offered on the Case notes page once it has a line, a place and a kind
## ringed, the guild seal pressed, and the slip lies on the desk.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")
const Paper := preload("res://ui/paper/paper.gd")

const STONES := "plot:barrow_rising:standing_stones:stones"

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 1
	main.start_data = PlotHelpers.plot_data({"calendar.months_in_campaign": 6})
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


## A node on a paper, by name, with the paper laid out as the clerk sees it.
func _find(node_name: String, root: Node) -> Node:
	if root is Paper and (root as Paper).visible:
		(root as Paper).lay_out()
	return root.find_child(node_name, true, false)


func test_the_form_is_on_the_case_notes_page_and_writes_a_slip() -> void:
	var sim: Simulation = main.sim
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(STONES), 60))
	sim.changed()
	main.tracking_book.open_book(sim.view())
	assert_null(_find("RequestForm", main.tracking_book), "nothing in the case notes yet")
	main.tracking_book.close()
	CaseNotes.learn(sim, "barrow_rising/binding_stone", CaseNotes.NOTICED, "someone", "reported")
	sim.changed()
	main.tracking_book.open_book(sim.view())
	var button := _find("RequestForm", main.tracking_book) as Button
	assert_not_null(button, "offered on the Case notes page")
	button.pressed.emit()
	await wait_process_frames(2)
	assert_true(main.request_order.visible, "the form lies on the desk")
	assert_false(main.tracking_book.visible, "the book is put away")
	var seal := _find("WriteRequest", main.request_order)
	assert_false(bool(seal.get("can_press")), "not before a place and a kind are ringed")
	(_find("Place_barrow_on_gallows_hill", main.request_order) as Button).pressed.emit()
	(_find("Kind_deal", main.request_order) as Button).pressed.emit()
	assert_true(bool(seal.get("can_press")))
	main.press_stamp(H.stamp_for(seal, "WriteRequest"), seal)
	await wait_process_frames(2)
	assert_true(sim.desk_slips.has("custom:1"), "the request lies on the desk")
	assert_eq(sim.quests["custom:1"].title, "Deal with it: the barrow on Gallows Hill")
	assert_false(main.request_order.visible, "and the form is put away")
