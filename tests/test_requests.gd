extends GutTest
## Requests to go to a room (Requests.follows): trust in the clerk decides,
## with discipline, since the bond with the clerk replaced loyalty (N2), and
## the reactions about the clerk's judgement move trust.

const H := preload("res://tests/helpers.gd")


func _person(fields: Dictionary = {}) -> Adventurer:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", fields)])
	return sim.find_adventurer("a1")


func _chance(adventurer: Adventurer, overrides: Dictionary = {}) -> int:
	return int(Requests.follows(adventurer, "infirmary", "assess", 7, 3, H.brief_tuning(overrides))["chance"])


func test_trust_in_the_clerk_moves_the_chance() -> void:
	var adventurer := _person()
	adventurer.trust = 50
	var middle := _chance(adventurer)
	assert_eq(middle, 80, "the base, at trust 50 and discipline 50")
	adventurer.trust = 90
	assert_eq(_chance(adventurer), 100, "half of every point above 50")
	adventurer.trust = 10
	assert_eq(_chance(adventurer), 60)


func test_loyalty_no_longer_moves_the_chance() -> void:
	var adventurer := _person()
	adventurer.loyalty = 0
	var low := _chance(adventurer)
	adventurer.loyalty = 100
	assert_eq(_chance(adventurer), low)


func test_discipline_still_helps() -> void:
	var adventurer := _person({"temperament": {"discipline": 90}})
	assert_eq(_chance(adventurer), 90, "a quarter of every point above 50")


func test_someone_who_distrusts_the_clerk_refuses_to_be_assessed() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"requests.follow_min": 0})
	var adventurer := sim.find_adventurer("a1")
	adventurer.trust = 0
	adventurer.loyalty = 100
	# A chance of 55 still lets some days through, so try until one refuses.
	var refused := false
	for day: int in range(20):
		var result := sim.assess("a1")
		if not result["ok"] and result.has("refused_by"):
			refused = true
			break
		sim.end_day()
	assert_true(refused, "low trust, however loyal")


func test_the_clerks_judgement_moves_trust_not_loyalty() -> void:
	var defaults: Dictionary = GameData.read_json("res://data/adventurers.json")["default_reactions"]
	for event: String in ["overrule_failed", "overrule_trusted", "exam_called_against_wish"]:
		var entry: Dictionary = defaults[event]
		assert_false(entry.has("loyalty"), "%s moves no loyalty" % event)
		assert_true(entry.has("trust"), "%s moves trust" % event)
	assert_eq(int(defaults["overrule_failed"]["trust"]), -3)
	assert_eq(int(defaults["overrule_trusted"]["trust"]), 3)
	assert_eq(int(defaults["exam_called_against_wish"]["trust"]), -2)
	assert_eq(int(defaults["exam_passed"]["loyalty"]), 2, "passing is pride in the guild")


func test_the_floor_holds_at_no_trust_at_all() -> void:
	var adventurer := _person({"temperament": {"discipline": 0}})
	adventurer.trust = 0
	assert_eq(_chance(adventurer), 42, "80, less 25 for trust and 13 for discipline")
	assert_eq(_chance(adventurer, {"requests.follow_base": 20}), 10, "never below requests.follow_min")


func test_the_same_person_room_purpose_and_day_get_the_same_answer() -> void:
	var adventurer := _person()
	adventurer.trust = 30
	var tuning := H.brief_tuning()
	var first := Requests.follows(adventurer, "infirmary", "treat", 7, 3, tuning)
	for i: int in range(5):
		assert_eq_deep(Requests.follows(adventurer, "infirmary", "treat", 7, 3, tuning), first)
	var answers := {}
	for day: int in range(40):
		answers[Requests.follows(adventurer, "infirmary", "treat", 7, day, tuning)["follows"]] = true
	assert_eq(answers.size(), 2, "another day may answer otherwise")
