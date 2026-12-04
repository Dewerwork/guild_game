extends GutTest
## Your room (L7; OWN-1 to OWN-8): the stairs at the hallway's end open on
## it; the bed ends the day and the next morning starts at the desk; the
## strongbox's figures match the view, and it pays the week; furnishings
## bought on a bill land on the desk, are carried up (the large in both
## hands), put down on a spot, and stay there; the window shows the season.
## The plan's done-when is played through the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")

const ON := {"living.enabled": true, "trade.visit_chance_percent": 100}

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
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], ON)
	sim.money.purse = 100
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


## Every label's words under a node, joined.
func _text(root: Node) -> String:
	var out := ""
	for node: Node in root.find_children("*", "Label", true, false):
		out += (node as Label).text + "\n"
	return out


func _visiting(sim: Simulation) -> Market.Trader:
	for trader: Market.Trader in sim.traders:
		if trader.visiting:
			return trader
	return null


func _up_the_stairs() -> void:
	await main.go_to_hallway(true)
	(main.hallway_view.door_for("stairs") as Button).pressed.emit()
	await wait_process_frames(3)


func test_pay_the_rent_set_down_a_rug_and_go_to_bed() -> void:
	# The plan's done-when: at the end of a day, press the arrow, climb the
	# stairs, pay the week's rent at the strongbox, set down a rug you bought
	# that morning, and go to bed. The next morning you are at the desk.
	var sim := _start()
	var trader := _visiting(sim)
	assert_not_null(trader, "a tradesperson this morning")
	trader.furnishings.assign(["wolf_rug"])
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	main._on_trade(trader.id)
	_press("BuyFurnishing_wolf_rug", main.trade_dialog.wares)
	assert_eq(sim.money.purse, 86, "14 copper from your purse")
	var uid := int(sim.furnishings[0]["uid"])
	main.trade_dialog.close()
	await wait_process_frames(1)
	# What is bought lands on the desk: look down at the desk top to take it up.
	await main.go_to_desk_top()
	_press("DeskThing_%d" % uid, main.desk_top_view)
	main.view_manager.back()
	await wait_process_frames(1)
	assert_eq(main.view_manager.current(), "desk", "back up to the base view")
	assert_true(main.hands.holding("item:%d" % uid))
	assert_true(main.hands.is_full(), "a rug takes both hands")
	await _up_the_stairs()
	assert_eq(main.view_manager.current(), "stairs", "your room")
	_press("Strongbox", main.own_room_view)
	assert_true(main.strongbox_paper.visible)
	await wait_process_frames(2)
	_press("PayLiving", main.strongbox_paper)
	assert_eq(sim.money.purse, 76, "the week's 10 copper")
	assert_true(bool(sim.view()["living"]["paid"]))
	main.strongbox_paper.close()
	_press("Spot_floor_mid", main.own_room_view)
	assert_eq(str(sim.view()["furnishings"][0]["room"]), "own_room", "set down in your room")
	assert_eq(main.layout.furnishing_spot(uid), "floor_mid")
	assert_true(main.hands.is_empty_handed())
	var day := sim.calendar.day
	_press("Bed", main.own_room_view)
	assert_true(main.own_room_view.asking(), "Turn in for the night?")
	_press("TurnIn", main.own_room_view)
	await wait_process_frames(3)
	assert_eq(sim.calendar.day, day + 1, "the night passes")
	assert_eq(main.view_manager.current(), "desk", "the next morning you are at the desk")
	await _up_the_stairs()
	assert_eq(main.own_room_view.uid_at("floor_mid"), uid, "the rug stays where it was put")


func test_the_strongbox_says_what_the_view_says() -> void:
	var sim := _start()
	sim.arrears = 6
	sim.changed()  # changed directly, not by an action: tell the view cache
	await _up_the_stairs()
	_press("Strongbox", main.own_room_view)
	var living: Dictionary = sim.view()["living"]
	assert_string_contains((_find("Purse", main.strongbox_paper) as Label).text, "%d copper" % int(living["purse"]))
	assert_string_contains((_find("Due", main.strongbox_paper) as Label).text, "%d c" % int(living["due"]))
	assert_string_contains((_find("Due", main.strongbox_paper) as Label).text, "day %d" % int(living["due_day"]))
	assert_string_contains((_find("Arrears", main.strongbox_paper) as Label).text, "6 c")
	assert_string_contains(main.own_room_view.door_note(), "Owed", "the paper on the door says the same")


func test_a_short_purse_at_the_weeks_end_brings_a_notice() -> void:
	var sim := _start()
	sim.money.purse = 4
	var week := sim.calendar.week()
	while sim.calendar.week() == week:
		sim.end_day()
	var notice: Dictionary = {}
	for each: Dictionary in sim.take_notices():
		if each["type"] == "arrears":
			notice = each
	assert_false(notice.is_empty())
	main.notice_dialog.show_notice(notice)
	assert_true(main.notice_dialog.visible)
	assert_string_contains(_text(main.notice_dialog), "6 copper is owed")
	main.notice_dialog.close()


func test_guild_things_stay_downstairs_and_yours_stay_out_of_the_stores() -> void:
	var sim := _start()
	var trader := _visiting(sim)
	trader.furnishings.assign(["potted_rosemary"])
	sim.buy_furnishing(trader.id, "potted_rosemary")
	var pot := int(sim.furnishings[0]["uid"])
	main.refresh()
	main.pick_up_thing(pot)
	assert_true(main.hands.holding("item:%d" % pot))
	assert_false(main.hands.is_full(), "a pot takes one hand")
	main._put_thing_down(pot, "armoury")
	assert_eq(str(sim.view()["furnishings"][0]["room"]), "desk", "not into the guild's stores")
	main.hands.release("item:%d" % pot)
	var shield := int(sim.view()["armoury"][0]["uid"])
	main.pick_up_thing(shield)
	await _up_the_stairs()
	_press("Spot_wall", main.own_room_view)
	assert_ne(str(sim.find_stored(shield)["room"]), "own_room", "the guild's shield is not yours")


func test_the_window_shows_the_season_and_the_shelf_waits_for_letters() -> void:
	var sim := _start()
	await _up_the_stairs()
	assert_eq(main.own_room_view.season, "Spring", "month 1")
	sim.calendar.day = 3 * sim.calendar.days_in_month + 2
	sim.changed()  # changed directly, not by an action: tell the view cache
	main.refresh()
	assert_eq(main.own_room_view.season, "Summer", "month 4")
	assert_string_contains((_find("Shelf", main.own_room_view) as Label).text, "No letters", "L7-4")
