extends GutTest
## Backstory is events before day 1 (architecture 2.3, PPL-3): each fact on
## a sheet is an event the Journal holds apart from the campaign's, built
## from the content and never saved, and it pulls on morale exactly as the
## fact did.

const H := preload("res://tests/helpers.gd")


## The pull as it was worked out before backstory was events: straight from
## the facts on the sheet.
func _pull_from_facts(person: Person, tuning: Tuning) -> float:
	var total := 0.0
	for fact: Dictionary in person.facts:
		if Memory.BACKSTORY_KINDS.has(str(fact.get("kind", ""))) and fact.has("feeling"):
			total += float(fact["feeling"]) * tuning.get_float("memory.backstory_strength") \
				* tuning.get_float("memory.morale_pull_percent") / 10000.0
	return total


func test_every_fact_on_every_sheet_is_an_event_before_day_1() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var seen := 0
	var ids := {}
	for adventurer: Adventurer in sim.adventurers:
		assert_eq(adventurer.backstory.size(), adventurer.facts.size(), adventurer.id)
		for i: int in range(adventurer.facts.size()):
			var fact: Dictionary = adventurer.facts[i]
			var event: Dictionary = adventurer.backstory[i]
			seen += 1
			assert_lt(int(event["id"]), 0, "before any event of the campaign")
			assert_false(ids.has(event["id"]), "each has its own id")
			ids[event["id"]] = true
			assert_eq(sim.events.find(int(event["id"])), event, "the Journal finds it by its id")
			assert_eq([event["type"], event["day"], event["people"]], ["backstory", 0, {adventurer.id: "lived"}])
			assert_eq([event["facts"]["fact"], event["facts"]["kind"], event["facts"]["privacy"]],
				[str(fact["id"]), str(fact["kind"]), str(fact["privacy"])])
			assert_eq(event["facts"].has("feeling"), fact.has("feeling"))
			assert_eq(EventLog.part_of(event, adventurer.id), "lived")
			assert_false(EventLog.is_soft("backstory", "privacy"), "what is private is a hard fact")
	assert_gt(seen, 100, "the content has backstory")
	assert_eq(sim.events.before.size(), seen)
	assert_true(sim.events.find(-(seen + 1)).is_empty())
	assert_true(sim.events.events.all(func(event: Dictionary) -> bool: return int(event["id"]) > 0))


func test_backstory_pulls_on_morale_exactly_as_the_facts_did() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var pulled := 0
	for adventurer: Adventurer in sim.adventurers:
		var now := Memory.backstory_pull(adventurer, sim.tuning)
		assert_eq(now, _pull_from_facts(adventurer, sim.tuning), adventurer.id)
		pulled += 1 if now != 0.0 else 0
	assert_gt(pulled, 3, "several people carry something that pulls")


func test_backstory_is_built_from_the_content_and_never_saved() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var saved := sim.snapshot()
	assert_false((saved["events"] as Dictionary).has("before"))
	for record: Dictionary in saved["adventurers"]:
		assert_false(record.has("backstory") or record.has("facts"))
	var loaded := Simulation.from_save(H.content_data(), saved)
	assert_eq(loaded.events.before, sim.events.before, "a load builds the same events again")
	for i: int in range(sim.adventurers.size()):
		assert_eq(loaded.adventurers[i].backstory, sim.adventurers[i].backstory)
		assert_eq(loaded.adventurers[i].morale_base, sim.adventurers[i].morale_base)


func test_someone_who_joins_later_brings_their_backstory() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.arrives_day > 0:
			assert_eq(adventurer.backstory.size(), adventurer.facts.size(), "%s, who signs up later" % adventurer.id)
