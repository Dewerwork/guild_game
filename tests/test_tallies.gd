extends GutTest
## The tallies the game keeps are counts of what the Journal holds (they are
## kept because they are read often): after campaigns with every feature on,
## each one equals its count over the events. So the Journal stays the one
## history, and a tally that drifts from it is caught here.

const Golden := preload("res://tools/golden.gd")

var _sims: Array[Simulation] = []


func before_all() -> void:
	for campaign: Dictionary in Golden.CAMPAIGNS:
		_sims.append(Golden.play(campaign))


func _returned(sim: Simulation, id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.with(id, "quest_returned"):
		if str(event["people"][id]) == "member" and bool(event["facts"].get("completed", false)):
			out.append(event)
	return out


func test_quests_completed_and_by_rank_are_counts_of_quests_returned() -> void:
	var counted := 0
	for sim: Simulation in _sims:
		for adventurer: Adventurer in sim.adventurers:
			var events := _returned(sim, adventurer.id).filter(func(event: Dictionary) -> bool: return str(event["facts"].get("kind", "quest")) == "quest")
			assert_eq(adventurer.completed_quests, events.size(), "%s's quests completed" % adventurer.id)
			var by_rank := {}
			for event: Dictionary in events:
				var letter := str(event["facts"]["true_rank"])
				by_rank[letter] = int(by_rank.get(letter, 0)) + 1
			assert_eq(adventurer.completed_at_rank, by_rank, "%s's quests by rank" % adventurer.id)
			counted += events.size()
	assert_gt(counted, 50, "quests were completed")


func test_copper_earned_is_the_sum_of_shares() -> void:
	for sim: Simulation in _sims:
		for adventurer: Adventurer in sim.adventurers:
			var total := 0
			for event: Dictionary in _returned(sim, adventurer.id):
				total += int((event["facts"].get("share", {}) as Dictionary).get(adventurer.id, 0)) if event["facts"].get("share") is Dictionary \
					else int(event["facts"].get("share", 0))
			assert_eq(adventurer.earned, total, "%s's copper earned" % adventurer.id)


func test_quests_together_counts_quests_both_came_back_from() -> void:
	for sim: Simulation in _sims:
		var counts := {}
		for event: Dictionary in sim.events.of_type("quest_returned"):
			if not bool(event["facts"].get("completed", false)) or str(event["facts"].get("kind", "quest")) != "quest":
				continue
			var members: Array = []
			for id: Variant in event["people"]:
				if str(event["people"][id]) == "member":
					members.append(str(id))
			for i: int in range(members.size()):
				for j: int in range(i + 1, members.size()):
					var key := Chemistry.pair_key(members[i], members[j])
					counts[key] = int(counts.get(key, 0)) + 1
		assert_eq(sim.quests_together, counts)


func test_a_quests_attempts_count_the_parties_sent_on_it() -> void:
	for sim: Simulation in _sims:
		for quest_id: Variant in sim.quests:
			var sent := 0
			for event: Dictionary in sim.events.of_type("sent_out"):
				if str(event["quest"]) == str(quest_id) and str(event["facts"].get("kind", "quest")) == "quest":
					sent += 1
			assert_eq((sim.quests[quest_id] as Quest).attempts, sent, "%s's attempts" % quest_id)


func test_sparring_weeks_count_the_weeks_two_trained_together() -> void:
	for sim: Simulation in _sims:
		var counts := {}
		var seen := {}
		for event: Dictionary in sim.events.of_type("trained_week"):
			var pair: Array = (event["people"] as Dictionary).keys()
			if pair.size() != 2:
				continue
			var key := Chemistry.pair_key(str(pair[0]), str(pair[1]))
			if not seen.has("%s@%d" % [key, int(event["day"])]):
				seen["%s@%d" % [key, int(event["day"])]] = true
				counts[key] = int(counts.get(key, 0)) + 1
		assert_eq(sim.spar_weeks, counts)


func test_deaths_in_town_count_the_deaths_there() -> void:
	for sim: Simulation in _sims:
		var deaths := 0
		for event: Dictionary in sim.events.of_type("died"):
			if ["infirmary", "town", "exam"].has(str(event["facts"].get("where", ""))):
				deaths += 1
		assert_eq(sim.deaths_in_town, deaths)


func test_the_journals_indexes_hold_every_event_once() -> void:
	for sim: Simulation in _sims:
		var by_type := 0
		for type: String in EventLog.TYPES:
			var events := sim.events.of_type(type)
			by_type += events.size()
			for event: Dictionary in events:
				assert_eq(str(event["type"]), type)
		assert_eq(by_type, sim.events.events.size(), "every event is under its type")
		var loaded := Simulation.from_save(Golden.data(), bytes_to_var(var_to_bytes(sim.snapshot())))
		assert_eq(JournalLookups.yard_lines(loaded), JournalLookups.yard_lines(sim), "and the indexes are built again after a load")
		assert_eq(sim.events.after(sim.calendar.day - 7).size(),
			sim.events.events.filter(func(event: Dictionary) -> bool: return int(event["day"]) > sim.calendar.day - 7).size())
