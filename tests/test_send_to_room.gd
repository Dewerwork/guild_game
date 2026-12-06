extends GutTest
## Sending someone to a room (R3; WAT-2, WAT-3, WAT-5, WAT-6, SOC-4): they
## follow or refuse by trust, discipline and their regard for the room's
## staff; a refusal is filed in their voice with its reason, and costs the
## slot and nothing else; someone sent is there and busy for the day; and
## being sent to the infirmary unasked is read through temperament.

const H := preload("res://tests/helpers.gd")

## Every part of the chance at full weight, from an even start.
const WEIGHED := {"requests.follow_base": 50, "requests.follow_min": 0, "requests.trust_weight_percent": 100,
	"requests.discipline_weight_percent": 100, "requests.regard_weight_percent": 100}


func _sim(sheet: Dictionary, overrides: Dictionary = WEIGHED) -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", sheet)], overrides)


func _events(sim: Simulation, type: String) -> Array:
	return sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == type)


func test_the_willing_go_and_are_there_and_busy_for_the_day() -> void:
	var sim := _sim({"trust": 100, "temperament": {"discipline": 100}, "staff_regard": {"jory_brask": 100}})
	var slots := sim.calendar.slots_left
	var result := sim.send_to_room("a1", "training_yard", "day", "")
	assert_true(result["ok"], str(result.get("error", "")))
	assert_eq(sim.calendar.slots_left, slots - sim.tuning.get_int("slot_costs.send_to_room"))
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.room_of(adventurer), "yard")
	assert_false(adventurer.is_offered(sim.knowledge), "busy for the day, as a booked candidate is")
	var sent := _events(sim, "sent_to_room")
	assert_eq(sent.size(), 1)
	assert_eq_deep(sent[0]["people"], {"a1": "sent", EventLog.CLERK: "sent_them"})
	assert_eq(sent[0]["facts"]["room"], "yard")
	sim.end_day()
	assert_true(adventurer.is_offered(sim.knowledge), "free again in the morning")


func test_the_unwilling_refuse_in_their_own_words_and_the_slot_is_spent() -> void:
	var sim := _sim({"trust": 0, "temperament": {"discipline": 60}, "staff_regard": {"mirabel_lune": 50},
		"voice": {"refuses_room": ["I'd sooner not, thank you."]}})
	var slots := sim.calendar.slots_left
	var result := sim.send_to_room("a1", "magic", "day", "")
	assert_false(result["ok"])
	assert_string_contains(str(result["error"]), "I'd sooner not, thank you.")
	assert_eq(result["reason"], "trust", "what weighed most against it")
	assert_eq(sim.calendar.slots_left, slots - 1, "the slot is spent either way")
	var adventurer := sim.find_adventurer("a1")
	assert_ne(sim.room_of(adventurer), "magic")
	assert_eq(str(adventurer.reports[0]["kind"]), "refusal", "filed with the reports")
	var refused := _events(sim, "refused_room")
	assert_eq(refused.size(), 1)
	assert_eq_deep(refused[0]["people"], {"a1": "refused", EventLog.CLERK: "was_refused"})
	assert_eq(refused[0]["facts"]["reason"], "trust")


func test_regard_for_the_rooms_staff_counts() -> void:
	var fond := _sim({"trust": 50, "temperament": {"discipline": 50}, "staff_regard": {"jory_brask": 100}})
	assert_eq(int(Requests.follows(fond.find_adventurer("a1"), "yard", "day", 1, 1, fond.tuning, fond._keeper_id("yard"))["chance"]), 100)
	var wary := _sim({"trust": 50, "temperament": {"discipline": 50}, "staff_regard": {"jory_brask": 0}})
	assert_eq(int(Requests.follows(wary.find_adventurer("a1"), "yard", "day", 1, 1, wary.tuning, wary._keeper_id("yard"))["chance"]), 0)
	assert_eq(wary.send_to_room("a1", "yard", "day", "")["reason"], "regard")
	var quiet := _sim({"staff_regard": {"jory_brask": 0}}, {})
	assert_eq(int(Requests.follows(quiet.find_adventurer("a1"), "yard", "day", 1, 1, quiet.tuning, quiet._keeper_id("yard"))["chance"]),
		int(Requests.follows(_sim({}, {}).find_adventurer("a1"), "yard", "day", 1, 1, quiet.tuning)["chance"]),
		"with the fixture's weight of 0, regard changes nothing")


func test_only_the_yard_and_the_magic_room_for_the_day() -> void:
	var sim := _sim({"trust": 100})
	assert_false(sim.send_to_room("a1", "testing", "day", "")["ok"])
	assert_false(sim.send_to_room("a1", "yard", "train", "")["ok"], "training waits for R5")
	sim.find_adventurer("a1").in_bed = true
	assert_false(sim.send_to_room("a1", "yard", "day", "")["ok"], "someone in a bed stays there")


func test_being_sent_to_the_infirmary_unasked_is_read_through_temperament() -> void:
	var trust_after := func(temperament: Dictionary) -> int:
		var sim := H.with_reactions(H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"trust": 50, "temperament": temperament})],
			{"requests.follow_base": 100}))
		assert_true(sim.assess("a1")["ok"])
		return sim.find_adventurer("a1").trust
	assert_eq(trust_after.call({"discipline": 80}), 52, "the disciplined take it as care")
	assert_eq(trust_after.call({"discipline": 20, "ambition": 80}), 48, "the ambitious and wayward as distrust")
	assert_eq(trust_after.call({"discipline": 50, "ambition": 50}), 50, "anyone else, neither")
	assert_true(Reactions.is_known("sent_to_infirmary_unasked"))
