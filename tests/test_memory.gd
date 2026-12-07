extends GutTest
## Memories: how each person feels about what happened, how it fades, and
## where it makes their morale settle.

const H := preload("res://tests/helpers.gd")


func _cast_sheet(id: String) -> Dictionary:
	var sheet: Dictionary = GameData.read_json("res://data/cast/%s.json" % id)
	sheet["arrives_day"] = 0
	return sheet


func _memory_of(adventurer: Adventurer, sim: Simulation, type: String) -> Dictionary:
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		if sim.events.find(int(memory["event"]))["type"] == type:
			return memory
	return {}


func _memory(valence: int, strength: int, learned: int, half_life: int, floor_value: int = 0) -> Dictionary:
	return {"event": 1, "part": "member", "via": "lived", "learned": learned, "valence": valence,
		"strength": strength, "floor": floor_value, "half_life": half_life}


func test_bram_and_hal_come_away_from_the_same_heavy_combat_quest_feeling_opposite_ways() -> void:
	var sim := H.quiet_sim({"visible_tags": ["heavy_combat"], "party_size": 2},
		[_cast_sheet("bram_oxley"), _cast_sheet("hal_dray")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["bram_oxley", "hal_dray"], 20)
	var party_id := int(H.send(sim, "q1", ["bram_oxley", "hal_dray"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var bram := _memory_of(sim.find_adventurer("bram_oxley"), sim, "quest_returned")
	var hal := _memory_of(sim.find_adventurer("hal_dray"), sim, "quest_returned")
	assert_eq(sim.find_party(party_id).tier["id"], "clean_success")
	assert_lt(int(bram["valence"]), 0, "Bram dreads heavy combat: a sore memory")
	assert_gt(int(hal["valence"]), 0, "Hal looks for a fight: a proud one")
	assert_gt(int(bram["strength"]), int(hal["strength"]), "a dread sits harder")


func test_a_memory_fades_by_its_half_life_and_never_below_its_floor() -> void:
	var memory := _memory(-40, 80, 10, 7)
	assert_almost_eq(Memory.effective(memory, 10), 80.0, 0.01)
	assert_almost_eq(Memory.effective(memory, 17), 40.0, 0.01)
	assert_almost_eq(Memory.effective(memory, 24), 20.0, 0.01)
	var floored := _memory(-40, 80, 10, 7, 30)
	assert_almost_eq(Memory.effective(floored, 24), 30.0, 0.01, "held at its floor")
	assert_almost_eq(Memory.effective(floored, 500), 30.0, 0.01)
	var tuning := H.brief_tuning()
	assert_false(Memory.is_faded(memory, 24, tuning))
	assert_true(Memory.is_faded(memory, 31, tuning), "below memory.faded_below")


func test_half_life_grows_with_size_feeling_and_how_long_they_hold_on() -> void:
	var tuning := H.brief_tuning()
	assert_eq(Memory.half_life(1, 0, 100, tuning), 4)
	assert_eq(Memory.half_life(3, 0, 100, tuning), 14)
	assert_eq(Memory.half_life(3, -100, 100, tuning), 21, "a strong feeling stretches it by half")
	assert_eq(Memory.half_life(3, 0, 200, tuning), 28, "someone who broods holds on twice as long")
	assert_eq(Memory.half_life(3, 0, 100, tuning, 50), 7, "news heard in the hall fades faster")


func test_their_own_bad_injury_is_a_defining_memory_with_a_floor() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party_id := int(H.send(sim, "q1", ["a1", "a2"])["party_id"])
	sim.find_party(party_id).fates["a1"] = Outcome.FATE_BADLY_HURT
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	var own := _memory_of(sim.find_adventurer("a1"), sim, "hurt")
	assert_eq(own["part"], "hurt")
	assert_eq(int(own["floor"]), 20)
	var seen := _memory_of(sim.find_adventurer("a2"), sim, "hurt")
	assert_eq(seen["part"], "saw")
	assert_eq(seen["via"], "saw")
	assert_eq(int(seen["floor"]), 0)


func test_a_friends_death_weighs_more_than_a_strangers_and_never_fades_away() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("gone", "Fighter", "D"),
		H.adventurer("friend", "Cleric", "D", {"chemistry": {"gone": 6}}),
		H.adventurer("stranger", "Rogue", "D", {"chemistry": {"gone": 0}}),
	])
	var party_id := H.post_and_dispatch(sim, ["gone"], 20)
	var party := sim.find_party(party_id)
	party.fates["gone"] = Outcome.FATE_DEAD
	sim.find_adventurer("gone").alive = false
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	var friend := _memory_of(sim.find_adventurer("friend"), sim, "died")
	var stranger := _memory_of(sim.find_adventurer("stranger"), sim, "died")
	assert_lt(int(friend["valence"]), int(stranger["valence"]))
	assert_gt(int(friend["strength"]), int(stranger["strength"]))
	assert_eq(int(friend["floor"]), 40, "a friend's death never fades below its floor")
	assert_eq(int(stranger["floor"]), 0)


func test_a_sheet_can_feel_its_own_way_about_something() -> void:
	var sim := H.quiet_sim({}, [_cast_sheet("bram_oxley"), H.adventurer("a2", "Fighter", "D")])
	sim.set_file("bram_oxley", "class", "Druid")
	var bram := _memory_of(sim.find_adventurer("bram_oxley"), sim, "filed")
	assert_eq(int(bram["valence"]), 50, "Bram is glad to be filed as anything but a Barbarian")
	sim.set_file("a2", "class", "Monk")
	assert_lt(int(_memory_of(sim.find_adventurer("a2"), sim, "filed")["valence"]), 0, "most are not")


func test_fresh_memories_pull_where_morale_settles_and_the_pull_fades() -> void:
	var tuning := H.brief_tuning()
	var adventurer := Adventurer.new()
	adventurer.morale_base = 60
	adventurer.memories.append(_memory(-50, 60, 1, 7))
	assert_eq(Memory.resting_point(adventurer, 1, tuning), 54, "-50 x 60 x 20% / 100 = -6")
	assert_eq(Memory.resting_point(adventurer, 8, tuning), 57)
	assert_eq(Memory.resting_point(adventurer, 30, tuning), 60, "faded: no pull at all")
	for i: int in range(10):
		adventurer.memories.append(_memory(-100, 100, 1, 50))
	assert_eq(Memory.resting_point(adventurer, 1, tuning), 45, "never more than memory.morale_pull_cap")


## What pulls their morale is kept from day to day (Memory.memory_pull): on
## every day it is exactly what a fresh look over all their memories gives,
## as new memories come, old ones fade and one is let go (Quash).
func test_the_pull_kept_from_day_to_day_is_what_a_fresh_look_finds() -> void:
	var tuning := H.brief_tuning()
	var adventurer := Adventurer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var percent := tuning.get_float("memory.morale_pull_percent")
	var below := tuning.get_float("memory.faded_below")
	var wrong: Array[String] = []
	for day: int in range(1, 121):
		if day < 40 and day % 2 == 1:
			for i: int in 3:
				adventurer.memories.append(_memory(rng.randi_range(-100, 100), rng.randi_range(0, 100),
					day + rng.randi_range(-4, 0), rng.randi_range(1, 30),
					20 if rng.randi_range(1, 6) == 1 else rng.randi_range(0, 10)))
		if day == 20:
			adventurer.memories[4]["strength"] = 0
			adventurer.memories[4]["floor"] = 0
		var fresh := 0.0
		for memory: Dictionary in adventurer.memories:
			var strength := Memory.effective(memory, day)
			if strength >= below:
				fresh += float(memory["valence"]) * strength * percent / 10000.0
		var kept := Memory.memory_pull(adventurer, day, tuning)
		if kept != fresh:
			wrong.append("day %d: kept %f, a fresh look gives %f" % [day, kept, fresh])
	assert_eq(wrong, [] as Array[String])
	assert_gt(adventurer.memories.size(), 50)
	assert_lt(adventurer.pulling.size(), adventurer.memories.size(), "by the end some have faded")


func test_morale_recovers_more_slowly_with_a_fresh_bad_memory_then_settles_back() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"morale": 60})])
	var adventurer := sim.find_adventurer("a1")
	adventurer.morale = 45
	adventurer.memories.append(_memory(-60, 70, sim.calendar.day, 7))
	H.end_days(sim, 10)
	assert_lt(adventurer.morale, 60, "still held down ten days on")
	H.end_days(sim, 30)
	assert_eq(adventurer.morale, 60, "back where they usually sit once it fades")


func test_backstory_with_a_feeling_counts_but_their_sheet_says_where_they_start() -> void:
	var sheet := H.adventurer("a1", "Fighter", "D", {"morale": 60, "facts": [
		{"id": "a1.loss", "kind": "loss", "privacy": "open", "feeling": -80, "brief": "lost someone", "tell": ["Hm."]},
		{"id": "a1.trade", "kind": "trade", "privacy": "open", "feeling": 90, "brief": "a trade", "tell": ["Hm."]},
	]})
	var sim := H.quiet_sim({}, [sheet])
	var adventurer := sim.find_adventurer("a1")
	assert_almost_eq(Memory.backstory_pull(adventurer, sim.tuning), -8.0, 0.01, "only formative facts and losses count")
	assert_eq(adventurer.morale_base, 68)
	assert_eq(Memory.resting_point(adventurer, 1, sim.tuning), 60)


func test_news_in_the_hall_reaches_only_those_in_town() -> void:
	var sim := H.quiet_sim({"distance_days": 3}, [H.adventurer("away", "Fighter", "D"), H.adventurer("home", "Cleric", "D"),
		H.adventurer("leaver", "Rogue", "D", {"loyalty": 1})], {"loyalty.leave_at": 5})
	H.post_and_dispatch(sim, ["away"], 20)
	H.end_days(sim, 7)
	var left := sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "left_guild")
	assert_eq(left.size(), 1)
	assert_eq_deep(left[0]["people"], {"leaver": "left", "home": "in_hall"})
	assert_eq(_memory_of(sim.find_adventurer("away"), sim, "left_guild"), {}, "away on a quest, they did not see it")
	assert_eq(_memory_of(sim.find_adventurer("home"), sim, "left_guild")["via"], "saw")


func test_the_temperament_rules_are_checked() -> void:
	var data := H.content_data()
	assert_eq_deep(Memory.validate(data.appraisal, GameData.TEMPERAMENT), [])
	var bad_rule: Dictionary = data.appraisal.duplicate(true)
	(bad_rule["temperament"] as Array).append({"trait": "cunning", "events": {}})
	assert_false(Memory.validate(bad_rule, GameData.TEMPERAMENT).is_empty())
