extends GutTest
## Talking to staff (R8; RM-5, R8-2): data/dialog/staff_talk.json. They
## greet the clerk; a waiting beat is played first and must be answered
## before anything else; then how the room is, what their record lets them
## be asked (once each, some with a cost or a condition), and goodbye. Free.

const H := preload("res://tests/helpers.gd")


func _sim(overrides: Dictionary = {}) -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], overrides)


func _ids(view: Dictionary) -> Array:
	return (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))


func _texts(view: Dictionary) -> Array:
	return (view["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"]))


func test_the_graph_greets_tells_the_room_and_says_goodbye() -> void:
	var sim := _sim()
	var slots := sim.calendar.slots_left
	var out := sim.talk_staff("hugh_tallis")
	assert_true(out["ok"], str(out))
	assert_eq(sim.calendar.slots_left, slots, "free")
	var view: Dictionary = out["conversation"]
	assert_eq(_texts(view)[0], sim.staff["hugh_tallis"].line("greeting"), "his greeting")
	assert_eq(_ids(view), ["room", "ask_1", "goodbye"], "the room, his one ask so far, goodbye")
	var key := Simulation.staff_key("hugh_tallis")
	view = sim.choose(key, "room")["conversation"]
	assert_true(_texts(view).back().contains("sand tray"))
	assert_false(_ids(view).has("room"), "once")
	view = sim.choose(key, "goodbye")["conversation"]
	assert_true(view["ended"])
	assert_eq(_texts(view).back(), sim.staff["hugh_tallis"].line("goodbye"))


func test_a_waiting_beat_is_offered_first_and_must_be_answered() -> void:
	var sim := _sim()
	var thole: Staff = sim.staff["margery_thole"]
	thole.fired_beats.append("day_one")
	thole.beat_days["day_one"] = 1
	for day: int in range(3):
		sim.look_in("infirmary")
		sim.end_day()
	sim.look_in("infirmary")
	assert_eq(str(thole.scene["beat"]), "her_hand")
	var key := Simulation.staff_key("margery_thole")
	var view: Dictionary = sim.talk_staff("margery_thole")["conversation"]
	assert_true(_texts(view)[0].contains("threading a needle"), "the scene, not a greeting")
	assert_eq(_ids(view), ["scene_1", "scene_2"], "nothing else until it is answered")
	view = sim.choose(key, "scene_2")["conversation"]
	assert_true(_texts(view).has("The guild has to know, Sister."))
	assert_true(thole.flags.has("hand_told"))
	assert_true(_ids(view).has("goodbye"))
	assert_true(thole.scene.is_empty())


func test_a_scene_with_no_choices_is_heard_as_it_is_played() -> void:
	var sim := _sim()
	sim.look_in("yard")
	var jory: Staff = sim.staff["jory_brask"]
	assert_eq(str(jory.scene["beat"]), "day_one")
	var view: Dictionary = sim.talk_staff("jory_brask")["conversation"]
	assert_true(_texts(view).any(func(text: String) -> bool: return text.contains("CLERK!")))
	assert_true(jory.scene.is_empty())
	assert_true(_ids(view).has("goodbye"))


func test_jorys_tally_is_offered_after_ned_and_costs_the_desk() -> void:
	var sim := _sim()
	var jory: Staff = sim.staff["jory_brask"]
	assert_false(_ids(sim.talk_staff("jory_brask")["conversation"]).has("ask_1"), "not before Ned")
	sim.choose(Simulation.staff_key("jory_brask"), "goodbye")
	jory.fired_beats.append("ned")
	sim.money.desk_budget = 500
	var view: Dictionary = sim.talk_staff("jory_brask")["conversation"]
	assert_true(_ids(view).has("ask_1"))
	var trust := jory.trust
	view = sim.choose(Simulation.staff_key("jory_brask"), "ask_1")["conversation"]
	assert_eq(sim.money.desk_budget, 320, "180 copper")
	assert_eq(jory.trust, trust + 10, "you pay off his tally-stick")
	assert_false(_ids(view).has("ask_1"), "asked once")


func test_asking_hugh_about_lark_lands_by_his_trust() -> void:
	var low := _sim()
	low.talk_staff("hugh_tallis")
	low.choose(Simulation.staff_key("hugh_tallis"), "ask_1")
	assert_eq(low.staff["hugh_tallis"].trust, 47, "-3 below trust 70")
	var high := _sim()
	high.staff["hugh_tallis"].trust = 75
	high.talk_staff("hugh_tallis")
	high.choose(Simulation.staff_key("hugh_tallis"), "ask_1")
	assert_eq(high.staff["hugh_tallis"].trust, 77, "+2 at 70 or above")


func test_the_visiting_examiner_talks_only_while_she_is_here() -> void:
	var sim := _sim()
	assert_false(sim.talk_staff("thava_sorn")["ok"])
	sim.visits[1] = {"start_day": 1, "end_day": 5, "runs": [], "over": false, "seated": true}
	assert_true(sim.talk_staff("thava_sorn")["ok"])
	assert_false(sim.talk_staff("nobody")["ok"])


func test_someone_who_has_left_the_staff_cannot_be_talked_to() -> void:
	var sim := _sim()
	StaffStory.apply(sim, sim.staff["mirabel_lune"], {"staff_leave": true}, {})
	assert_false(sim.talk_staff("mirabel_lune")["ok"])
	assert_false(sim.send_to_room("a1", "magic", "reading", "font")["ok"], "no Warden to read anyone")
