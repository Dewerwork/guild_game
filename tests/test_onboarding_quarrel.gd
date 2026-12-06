extends GutTest
## The staged quarrel (onboarding brief 6.6): on day 3 or later two people
## in the hall who fit the record have words the clerk overhears. From then
## on it is an ordinary falling-out: the clerk's file finds it, mediating is
## free and works as built, and unsettled it runs on past the week.

const O := preload("res://tests/onboarding_helpers.gd")
const H := preload("res://tests/helpers.gd")


## A week played by the clerk who follows the guide, up to the morning the
## quarrel has been staged. Returns the simulation, or null if it never was.
func _with_a_quarrel(mode: String = "full") -> Simulation:
	var sim := O.tutorial()
	var clerk := O.Clerk.new(mode)
	while sim.calendar.day <= 7 and O.ob(sim).quarrel.is_empty():
		clerk.play_until_bell(sim)
		if not O.ob(sim).quarrel.is_empty():
			break
		sim.end_day()
	return sim if not O.ob(sim).quarrel.is_empty() else null


func test_the_record_names_its_causes_and_their_lines() -> void:
	var record: Dictionary = O.data().onboarding["quarrel"]
	assert_gte(int(record["from_day"]), 3)
	var ids: Array = (record["causes"] as Array).map(func(cause: Dictionary) -> String: return str(cause["id"]))
	assert_eq(ids, ["loot_split", "picked_over", "debrief_slight"])
	for cause: Dictionary in record["causes"]:
		assert_has(Onboarding.QUARREL_BETWEEN, str(cause["between"]))
		assert_gte((cause["lines"] as Array).size(), 2)


func test_no_quarrel_is_staged_before_its_day() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var from_day := int(ob.content()["quarrel"]["from_day"])
	while sim.calendar.day < from_day:
		ob.stage_quarrel()
		assert_true(ob.quarrel.is_empty(), "day %d" % sim.calendar.day)
		sim.end_day()


func test_it_is_staged_between_two_in_the_hall_who_fit_the_record() -> void:
	var sim := _with_a_quarrel()
	assert_not_null(sim, "the week stages its quarrel")
	if sim == null:
		return
	var ob := O.ob(sim)
	var quarrel := ob.quarrel
	assert_gte(int(quarrel["day"]), 3)
	assert_lte(int(quarrel["day"]), 7)
	var a := sim.find_adventurer(str(quarrel["a"]))
	var b := sim.find_adventurer(str(quarrel["b"]))
	assert_ne(a, b)
	var hall := ob._in_the_hall()
	assert_has(hall, a)
	assert_has(hall, b)
	var cause := {}
	for each: Dictionary in ob.content()["quarrel"]["causes"]:
		if each["id"] == quarrel["cause"]:
			cause = each
	assert_false(cause.is_empty())
	if str(cause["between"]) == "same_job":
		var together := sim.parties.filter(func(party: Party) -> bool:
			return party.member_ids.has(a.id) and party.member_ids.has(b.id))
		assert_gt(together.size(), 0, "they were out on the same job")
	# It is a hall exchange the clerk overheard, with the record's lines.
	var event := sim.events.find(int(quarrel["event"]))
	assert_eq(str(event["type"]), "hall_exchange")
	assert_eq(str(event["facts"]["interaction"]), "argument")
	assert_eq(str(event["facts"]["cause"]), str(quarrel["cause"]))
	var heard: Dictionary = sim.overheard[str(quarrel["key"])]
	assert_eq((heard["lines"] as Array).size(), (cause["lines"] as Array).size())
	for line: Dictionary in heard["lines"]:
		assert_false(str(line["text"]).contains("{"), "names are filled in: %s" % line["text"])
	assert_eq(ob.role("quarrel_a"), a)
	assert_eq(ob.role("quarrel_b"), b)
	# Only one is ever staged.
	ob.stage_quarrel()
	assert_eq(ob.quarrel, quarrel)


func test_the_clerks_file_finds_it_and_mediating_is_free() -> void:
	var sim := _with_a_quarrel()
	if sim == null:
		pending("no quarrel was staged")
		return
	var ob := O.ob(sim)
	var a := sim.find_adventurer(str(ob.quarrel["a"]))
	var b := sim.find_adventurer(str(ob.quarrel["b"]))
	assert_has(sim.knowledge.fallings_out_of(a.id, sim.events)["with"], b.id)
	assert_has(sim.known_fallings_out(a.id), b.id)
	assert_has(sim.known_fallings_out(b.id), a.id)
	assert_false(ob.quarrel_settled())
	assert_true(Lessons.holds(ob, {"kind": "quarrel_open"}))
	assert_false(Lessons.holds(ob, {"kind": "quarrel_settled"}))
	# Asking one of them to patch it up is a topic in the hall, and costs no candle.
	var slots := sim.calendar.slots_left
	var open_before := ob.open_work()
	assert_true(sim.talk(a.id)["ok"])
	var key := Simulation.chat_key(a.id)
	var topics: Array = (sim.conversation_view(key)["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))
	assert_has(topics, "patch:%s" % b.id)
	var approach := str(sim.conversation_view(key)["approaches"][0]["id"])
	assert_true(sim.ask(key, "patch:%s" % b.id, approach)["ok"])
	assert_eq(sim.calendar.slots_left, slots, "mediating is free")
	assert_lte(ob.open_work(), open_before, "and the guard does not count it as work")
	var mediated := sim.events.with(a.id, "mediated")
	assert_eq(mediated.size(), 1)
	assert_eq(ob.quarrel_settled(), bool(mediated[0]["facts"]["worked"]), "settled if it worked, as built")


func test_brought_round_it_is_settled() -> void:
	var sim := _with_a_quarrel()
	if sim == null:
		pending("no quarrel was staged")
		return
	var ob := O.ob(sim)
	var a := sim.find_adventurer(str(ob.quarrel["a"]))
	var b := sim.find_adventurer(str(ob.quarrel["b"]))
	sim.talk(a.id)
	var approach := str(sim.conversation_view(Simulation.chat_key(a.id))["approaches"][0]["id"])
	var result := sim.mediate(a, b, approach, 1)
	assert_true(result["worked"], "a roll of 1 always brings them round")
	assert_true(ob.quarrel_settled())
	assert_true(Lessons.holds(ob, {"kind": "quarrel_settled"}))
	assert_does_not_have(sim.known_fallings_out(a.id), b.id)


func test_unsettled_it_runs_on_past_the_week() -> void:
	var sim := _with_a_quarrel("none")
	if sim == null:
		pending("no quarrel was staged")
		return
	var ob := O.ob(sim)
	var a := str(ob.quarrel["a"])
	var b := str(ob.quarrel["b"])
	while sim.calendar.day < 10:
		sim.end_day()
	assert_false(ob.active)
	assert_false(ob.quarrel_settled())
	assert_has(sim.known_fallings_out(a), b, "still a falling-out the clerk knows of")
