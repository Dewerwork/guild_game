extends GutTest
## Appraisal and curses (R7; CAR-10): an appraisal is refused unless the
## thing lies in the Magic Room; it shows what a magical thing does and
## whether it is cursed, and until then nobody knows; a magical thing is lent
## like gear; and a cursed thing lent out curses whoever carries it.

const H := preload("res://tests/helpers.gd")

const ON := {"magic.enabled": true, "requests.follow_base": 100}


func _sim() -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], ON)


func _row(sim: Simulation, uid: int) -> Dictionary:
	for row: Dictionary in sim.view()["armoury"]:
		if int(row["uid"]) == uid:
			return row
	return {}


func test_appraisal_is_refused_outside_the_magic_room() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "wight_ring")
	var out := sim.appraise(uid)
	assert_false(out["ok"])
	assert_string_contains(str(out["error"]), "Magic Room", "CAR-10")
	assert_true(sim.move_item(uid, "magic_room")["ok"])
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	out = sim.appraise(uid)
	assert_true(out["ok"], str(out))
	assert_eq(budget - sim.money.desk_budget, 10, "money.appraise_cost")
	assert_eq(sim.calendar.slots_left, slots - 1, "stamped")
	assert_false(sim.appraise(uid)["ok"], "once")


func test_a_cursed_thing_carried_to_the_circle_is_found_cursed_there() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "wight_ring")
	var before := _row(sim, uid)
	assert_true(bool(before["magical"]))
	assert_false(before.has("cursed"))
	assert_eq(str(before["does"]), "Unknown until appraised.", "nobody knows yet")
	sim.move_item(uid, "magic_room")
	var out := sim.appraise(uid)
	assert_true(bool(out["cursed"]))
	assert_string_contains(str(out["words"]), "Cursed. Do not lend it.")
	assert_string_contains(str(_row(sim, uid)["does"]), "Cursed")
	var plain := H.stock(sim, "spell_scrolls")
	sim.move_item(plain, "magic_room")
	assert_false(bool(sim.appraise(plain)["cursed"]))
	var hide := H.stock(sim, "wolf_pelts")
	sim.move_item(hide, "magic_room")
	assert_eq(str(sim.appraise(hide)["words"]), "Nothing in it but what you see.")


func test_a_cursed_thing_lent_out_curses_its_carrier() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "wight_ring")
	assert_true(bool(_row(sim, uid)["lendable"]), "a magical thing goes out like gear")
	H.post(sim, "q1", "D")
	H.force_margin_with_kit(sim, "q1", ["a1"], 20, [uid])
	var out := H.send(sim, "q1", ["a1"], [uid])
	assert_true(out["ok"], str(out))
	var carrier := sim.find_adventurer("a1")
	var curses := carrier.conditions.filter(func(cond: Dictionary) -> bool: return cond["id"] == "curse")
	assert_eq(curses.size(), 1)
	assert_false(sim.knowledge.knows_condition(curses[0]), "nobody knows")
	assert_false(bool(curses[0]["aware"]), "not even them")
	assert_eq(int(sim.find_stored(uid)["lent"]), int(out["party_id"]), "lent, and it comes back")


func test_a_magical_thing_helps_on_the_road() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "spell_scrolls")
	H.post(sim, "q1", "D")
	(sim.quests["q1"] as Quest).visible_tags.assign(["arcane"])
	var without := float(sim.debug_fit_preview("q1", ["a1"])["armoury"])
	var with_it := float(sim.debug_fit_preview("q1", ["a1"], [uid])["armoury"])
	assert_gt(with_it, without, "it does what it does, appraised or not")
