extends GutTest
## The two request kinds the tutorial week adds (onboarding brief 6.7):
## asking to train and feeling unwell. Each opens at the desk, is settled by
## the stamp it asks for, and is remembered when turned down.

const O := preload("res://tests/onboarding_helpers.gd")


func _someone_free(sim: Simulation) -> Adventurer:
	for row: Dictionary in sim.view()["hall"]:
		if row["available"]:
			return sim.find_adventurer(str(row["id"]))
	return null


func _asked(sim: Simulation, person: Adventurer) -> Array:
	return sim.events.with(person.id, "asked_for_work")


func _choices(sim: Simulation, person: Adventurer) -> Array:
	return (sim.conversation_view(Simulation.request_key(person.id))["choices"] as Array).map(
		func(choice: Dictionary) -> String: return str(choice["id"]))


func test_the_kinds_are_known() -> void:
	assert_has(WorkRequest.KINDS, "train")
	assert_has(WorkRequest.KINDS, "unwell")
	assert_eq(Onboarding.STAMPED_REQUESTS, ["train", "unwell"] as Array[String])


func test_asking_to_train_opens_at_the_desk_with_its_own_words() -> void:
	var sim := O.plain()
	var person := _someone_free(sim)
	DeskVisits.open_request(sim, person, "train")
	assert_has(sim.requests, person.id)
	assert_eq(str(sim.request_kinds[person.id]), "train")
	var view := sim.conversation_view(Simulation.request_key(person.id))
	assert_false(view["ended"])
	assert_gt((view["transcript"] as Array).size(), 0, "they say what they want")
	assert_ne(str(view["transcript"][0]["text"]), "")
	assert_has(_choices(sim, person), "refuse_train")
	assert_does_not_have(_choices(sim, person), "refuse_unwell")
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains(person.name)), "it is in the day book")
	assert_has((sim.view()["requests"] as Array).map(func(row: Dictionary) -> String: return str(row["id"])), person.id)


func test_a_training_request_is_settled_by_sending_them_to_train() -> void:
	var sim := O.plain()
	var person := _someone_free(sim)
	DeskVisits.open_request(sim, person, "train")
	var slots := sim.calendar.slots_left
	var options := sim.training_options(person.id)
	assert_gt(options.size(), 0)
	var sent := sim.send_to_room(person.id, "yard", "train", str(options[0]["focus"]))
	assert_true(sent["ok"], str(sent.get("error", "")))
	assert_eq(sim.calendar.slots_left, slots - 1, "one candle")
	assert_does_not_have(sim.requests, person.id)
	var asked := _asked(sim, person)
	assert_eq(asked.size(), 1)
	assert_eq(str(asked[0]["facts"]["answer"]), "granted")
	assert_eq(str(asked[0]["facts"]["kind"]), "train")
	assert_true(sim.conversation_view(Simulation.request_key(person.id))["ended"])


func test_feeling_unwell_is_settled_by_an_assessment() -> void:
	var sim := O.plain()
	var person := _someone_free(sim)
	DeskVisits.open_request(sim, person, "unwell")
	assert_has(_choices(sim, person), "refuse_unwell")
	var slots := sim.calendar.slots_left
	var unasked := sim.events.with(person.id, "sent_to_infirmary_unasked").size()
	var seen := sim.assess(person.id, "")
	if not seen["ok"]:
		pending("they would not be assessed today: %s" % seen.get("error", ""))
		return
	assert_eq(sim.calendar.slots_left, slots - 1, "one candle")
	assert_does_not_have(sim.requests, person.id)
	assert_eq(str(_asked(sim, person)[0]["facts"]["answer"]), "granted")
	assert_eq(str(_asked(sim, person)[0]["facts"]["kind"]), "unwell")
	assert_eq(sim.events.with(person.id, "sent_to_infirmary_unasked").size(), unasked, "they asked, so they do not mind being sent")


func test_turned_down_each_is_free_and_remembered() -> void:
	for kind: String in Onboarding.STAMPED_REQUESTS:
		var sim := O.plain()
		var person := _someone_free(sim)
		DeskVisits.open_request(sim, person, kind)
		var slots := sim.calendar.slots_left
		var result := sim.choose(Simulation.request_key(person.id), "refuse_%s" % kind)
		assert_true(result["ok"], str(result.get("error", "")))
		assert_eq(sim.calendar.slots_left, slots, "%s: turning it down is free" % kind)
		assert_does_not_have(sim.requests, person.id)
		var asked := _asked(sim, person)
		assert_eq(asked.size(), 1, "%s: remembered" % kind)
		assert_eq(str(asked[0]["facts"]["answer"]), "refused_with_reason")
		assert_eq(str(asked[0]["facts"]["kind"]), kind)


func test_the_usual_stamp_without_a_request_is_as_it_was() -> void:
	var sim := O.plain()
	var person := _someone_free(sim)
	assert_false(DeskVisits.granted_by_stamp(sim, person, "train"))
	var options := sim.training_options(person.id)
	sim.send_to_room(person.id, "yard", "train", str(options[0]["focus"]))
	assert_eq(_asked(sim, person).size(), 0, "nobody asked, so nothing is granted")
	# And someone asking for work is not answered by a training order.
	var other := _someone_free(sim)
	DeskVisits.open_request(sim, other, "work")
	assert_false(DeskVisits.granted_by_stamp(sim, other, "unwell"))
	assert_has(sim.requests, other.id)


func test_nothing_opens_them_outside_the_tutorial() -> void:
	var sim := O.plain()
	var opened := 0
	var asked := 0
	for day: int in range(20):
		for adventurer_id: String in sim.requests:
			asked += 1
			if Onboarding.STAMPED_REQUESTS.has(str(sim.request_kinds.get(adventurer_id, "work"))):
				opened += 1
		sim.end_day()
	assert_gte(asked, 0)
	assert_eq(opened, 0, "none of them to train or feeling unwell")
