extends GutTest
## Hall life: who sits with whom, what passes between them, feuds and
## sides, mentors and rivals on the road, and the hall drawn by table.

const H := preload("res://tests/helpers.gd")
const CAST := ["bram_oxley", "corvin_ashby", "dunmore_pike", "edda_quill", "hal_dray", "hob_garrity", "isaura_vell",
	"ivo_kesh", "linna_kesh", "maren_voss", "nessa_pryce", "tamsin_ferrow"]


func _sheet(id: String) -> Dictionary:
	var sheet: Dictionary = GameData.read_json("res://data/cast/%s.json" % id)
	sheet["arrives_day"] = 0
	return sheet


func _everyone_sim(seed_value: int = 1) -> Simulation:
	var people: Array = []
	for def: Variant in GameData.read_json("res://data/adventurers.json")["adventurers"]:
		people.append(def)
	for id: String in CAST:
		people.append(_sheet(id))
	return Simulation.new(H.custom_data([H.quest("q1")], people, H.QUIET), seed_value)


func _table_of(sim: Simulation, id: String) -> int:
	for t: int in range(sim.hall_tables.size()):
		if (sim.hall_tables[t] as Array).has(id):
			return t
	return -1


func _option(sim: Simulation, name: String, a: String, b: String) -> Dictionary:
	return {"name": name, "weight": 1, "a": sim.find_adventurer(a), "b": sim.find_adventurer(b)}


func _names(options: Array[Dictionary]) -> Array:
	return options.map(func(o: Dictionary) -> String: return o["name"])


func test_people_sit_with_those_they_like_and_the_lonely_stand() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 80}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 70}, "chemistry": {"a": 8}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": -3, "b": -3}}),
		H.adventurer("d", "Monk", "D", {"temperament": {"sociability": 20}}),
	])
	assert_eq_deep(sim.hall_tables, [["a", "b"], ["c"], [], []])
	assert_eq_deep(sim.hall_standing, ["d"])
	var view := sim.view()
	assert_eq(view["hall_groups"], [["a", "b"], ["c"], [], []], "the hall shows who sits with whom")
	for row: Dictionary in view["hall"]:
		assert_eq(int(row["table"]), {"a": 0, "b": 0, "c": 1, "d": -1}[row["id"]], str(row["id"]))


func test_a_grudge_never_shares_a_table_over_a_fortnight() -> void:
	var sim := _everyone_sim()
	for day: int in range(14):
		for pair: Array in [["hal_dray", "corvin_ashby"], ["isaura_vell", "a04"]]:
			var first := _table_of(sim, pair[0])
			assert_true(first < 0 or first != _table_of(sim, pair[1]), "day %d: %s" % [sim.calendar.day, str(pair)])
		sim.end_day()


func test_each_exchange_does_what_the_file_says() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 80, "empathy": 70}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 70}, "morale": 20}),
		H.adventurer("thick", "Rogue", "D", {"temperament": {"sociability": 40}}),
	])
	var a := sim.find_adventurer("a")
	var b := sim.find_adventurer("b")
	var start_morale := b.morale
	var out := HallLife.apply(sim, _option(sim, "banter", "a", "b"))
	assert_eq_deep(out["changes"], {"a": {"liking": 2}, "b": {"liking": 2}})
	assert_false(out["notable"])
	out = HallLife.apply(sim, _option(sim, "comfort", "a", "b"))
	assert_eq_deep(out["changes"], {"a": {}, "b": {"liking": 6, "trust": 4, "morale": 2}})
	assert_eq(b.morale, start_morale + 2)
	assert_true(out["notable"])
	out = HallLife.apply(sim, _option(sim, "teasing", "a", "b"))
	assert_eq(out["changes"]["b"], {"liking": 1}, "a sociable soul takes it well")
	assert_false(out["notable"])
	out = HallLife.apply(sim, _option(sim, "teasing", "a", "thick"))
	assert_eq(out["changes"]["b"], {"liking": -2}, "a quiet one does not")
	assert_true(out["notable"], "and that is remembered")
	out = HallLife.apply(sim, _option(sim, "argument", "a", "b"))
	assert_eq_deep(out["changes"], {"a": {"liking": -4, "trust": -1}, "b": {"liking": -4, "trust": -1}})
	assert_eq(int(a.relations["b"]["liking"]), 25 + 2 + 1 - 4, "where a stranger at 80 and 70 started, moved by the day")


func test_a_days_changes_to_a_pair_are_capped() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a", "Fighter", "D", {"temperament": {"empathy": 70}}),
		H.adventurer("b", "Cleric", "D", {"morale": 20})])
	sim.relations.set_cap("hall:test", {}, sim.tuning.get_int("hall.daily_cap"))
	var first := HallLife.apply(sim, _option(sim, "comfort", "a", "b"))
	var second := HallLife.apply(sim, _option(sim, "comfort", "a", "b"))
	assert_eq(int(first["changes"]["b"]["liking"]), 6)
	assert_eq(int(second["changes"]["b"]["liking"]), 2, "8 a day, no more")
	sim.relations.clear_cap()


func test_what_can_pass_between_two_people_follows_who_they_are() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("chatty", "Fighter", "D", {"temperament": {"sociability": 75, "empathy": 30}}),
		H.adventurer("also", "Fighter", "D", {"temperament": {"sociability": 60}}),
		H.adventurer("sour", "Cleric", "D", {"temperament": {"sociability": 60}, "chemistry": {"chatty": -1}}),
		H.adventurer("kind", "Rogue", "D", {"temperament": {"sociability": 60, "empathy": 65}, "chemistry": {"low": 3}}),
		H.adventurer("low", "Monk", "D", {"temperament": {"sociability": 60}, "morale": 20}),
	])
	var chatty := sim.find_adventurer("chatty")
	var same := _names(HallLife.options(sim, chatty, sim.find_adventurer("also")))
	assert_has(same, "banter")
	assert_has(same, "shop_talk", "the same class")
	assert_has(same, "teasing")
	assert_does_not_have(same, "argument")
	var cross := _names(HallLife.options(sim, sim.find_adventurer("sour"), chatty))
	assert_has(cross, "argument", "liking under 0 one way")
	assert_does_not_have(cross, "banter")
	var comfort := HallLife.options(sim, sim.find_adventurer("kind"), sim.find_adventurer("low"))
	assert_has(_names(comfort), "comfort")
	var comforting: Dictionary = comfort.filter(func(o: Dictionary) -> bool: return o["name"] == "comfort")[0]
	assert_eq((comforting["a"] as Adventurer).id, "kind", "the kind one comforts")
	var nothing := _names(HallLife.options(sim, sim.find_adventurer("low"), sim.find_adventurer("sour")))
	assert_eq(nothing, ["banter"], "two plain people on a plain day")


func test_an_argument_is_remembered_by_both_and_seen_by_the_table() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 60}, "chemistry": {"b": -0.5, "c": 2}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": -0.5, "c": 2}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 55}, "chemistry": {"a": 2, "b": 2}}),
	])
	sim.end_day()
	assert_eq(sim.hall_tables[0], ["a", "b", "c"], "a shade cool, but within join_at")
	var arguments := sim.hall_exchanges.filter(func(e: Dictionary) -> bool: return e["interaction"] == "argument")
	assert_eq(arguments.size(), 1, str(sim.hall_exchanges))
	var event := sim.events.find(int(arguments[0]["event"]))
	assert_eq_deep(event["people"], {"a": "arguer", "b": "arguer"})
	assert_eq_deep(event["witnesses"], ["c"])
	assert_false(sim.knowledge.knows_event(int(event["id"])), "nobody told the desk")
	assert_eq(int(sim.find_adventurer("a").relations["b"]["liking"]), -5 - 4)
	for id: String in ["a", "b", "c"]:
		assert_true(sim.find_adventurer(id).memories.any(func(m: Dictionary) -> bool: return int(m["event"]) == int(event["id"])), id)
	assert_eq(sim.find_adventurer("c").memories.back()["via"], "saw")
	var quiet := sim.hall_exchanges.filter(func(e: Dictionary) -> bool: return e["interaction"] != "argument")
	assert_true(quiet.all(func(e: Dictionary) -> bool: return int(e["event"]) == 0), "banter leaves only its effects")


func test_a_feud_divides_the_hall() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 70}, "chemistry": {"b": -5, "c": 5}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 65}, "chemistry": {"a": -5}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": 5, "b": 0}}),
	])
	assert_eq(sim.relations.kind_of("a", "b"), "feud")
	var c := sim.find_adventurer("c")
	assert_eq(int(c.relations["b"]["liking"]), -1, "c sides with a: a point off b each morning")
	assert_ne(_table_of(sim, "c"), _table_of(sim, "b"), "and sits away from b")
	assert_eq(_table_of(sim, "c"), _table_of(sim, "a"))
	H.end_days(sim, 2)
	assert_eq(int(c.relations["b"]["liking"]), -3)


func test_a_mentor_speeds_the_pupils_growth() -> void:
	var with_mentor := _mentor_sim(true)
	var without := _mentor_sim(false)
	var base := Growth.base_xp(without.find_adventurer("pupil"), (without.quests["q1"] as Quest).true_rank, true, without.tuning)
	var gap := with_mentor.find_adventurer("pupil").xp - without.find_adventurer("pupil").xp
	assert_between(gap, roundi(base * 0.2) - 1, roundi(base * 0.2) + 1, "mentor.xp_percent more")


func _mentor_sim(mentoring: bool) -> Simulation:
	var sim := H.quiet_sim({}, [H.adventurer("elder", "Paladin", "C", {"talents": ["mentor"]}),
		H.adventurer("pupil", "Ranger", "F", {"potential": "C"})])
	if mentoring:
		sim.quests_together[Chemistry.pair_key("elder", "pupil")] = 2
		sim.find_adventurer("pupil").relations["elder"]["respect"] = 70
		sim._update_kind(sim.find_adventurer("elder"), sim.find_adventurer("pupil"))
		assert_eq(sim.relations.kind_of("elder", "pupil"), "mentor")
	H.post(sim, "q1", "D", 2)
	H.force_margin(sim, "q1", ["elder", "pupil"], 20)
	var party_id := int(H.send(sim, "q1", ["elder", "pupil"])["party_id"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	return sim


func test_rivals_push_each_other_on_the_road() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"ambition": 70}}),
		H.adventurer("b", "Monk", "D", {"temperament": {"ambition": 70}}),
	], {"rivals.press_on_percent": 100})
	assert_eq(sim.relations.kind_of("a", "b"), "rivals")
	H.post(sim, "q1", "D", 2)
	var with_rivals := int(sim.debug_fit_preview("q1", ["a", "b"])["fit"])
	H.force_margin(sim, "q1", ["a", "b"], -10)
	var party := sim.find_party(int(H.send(sim, "q1", ["a", "b"])["party_id"]))
	assert_eq(party.tier["id"], "costly_success", "a retreat they would not take")
	assert_ne(party.pressed_on_by, "")
	# The same two, no longer rivals: the fit loses rivals.fit.
	var plain := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"ambition": 70}}),
		H.adventurer("b", "Monk", "D", {"temperament": {"ambition": 70}}),
	], {"rivals.press_on_percent": 100})
	H.post(plain, "q1", "D", 2)
	plain.find_adventurer("a").temperament_overrides["ambition"] = 30
	plain._update_kind(plain.find_adventurer("a"), plain.find_adventurer("b"))
	assert_eq(plain.relations.kind_of("a", "b"), "none")
	assert_eq(with_rivals - int(plain.debug_fit_preview("q1", ["a", "b"])["fit"]), 2, "rivals.fit")


func test_the_same_seed_gives_the_same_hall() -> void:
	var first := _everyone_sim(5)
	var second := _everyone_sim(5)
	for day: int in range(6):
		assert_eq_deep(first.hall_tables, second.hall_tables)
		assert_eq(first.hall_exchanges.map(func(e: Dictionary) -> String: return e["interaction"]),
			second.hall_exchanges.map(func(e: Dictionary) -> String: return e["interaction"]))
		first.end_day()
		second.end_day()
	assert_eq(JSON.stringify(first.snapshot()), JSON.stringify(second.snapshot()))


func test_the_clerk_sees_who_sits_with_whom() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 70}, "chemistry": {"b": 5}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 60}, "chemistry": {"a": 5}}),
		H.adventurer("c", "Rogue", "D", {"temperament": {"sociability": 20}}),
	])
	var seen := sim.knowledge.entries.filter(func(e: Dictionary) -> bool: return e["how"] == "saw" and (e["events"] as Array).is_empty())
	assert_eq(seen.size(), 1)
	assert_eq(seen[0]["words"], "Adventurer a and Adventurer b sat together.")
	assert_eq(sim.adventurer_view(sim.find_adventurer("a"))["company"], ["Adventurer b"], "in words, in the file")
	assert_eq_deep(sim.adventurer_view(sim.find_adventurer("c"))["company"], [])
	assert_eq(Array(sim.known_people_of("a")), ["b"], "someone seen with them is a topic")
	sim.talk("a")
	var topics: Array = sim.conversation_view("adventurer:a")["choices"].filter(func(ch: Dictionary) -> bool: return str(ch["id"]).begins_with("person:"))
	assert_eq(topics.size(), 1)


func test_the_interactions_file_is_checked() -> void:
	assert_eq_deep(HallLife.validate(H.content_data().interactions), [])
	var bad := {"banter": {"weight": 1, "effects": {"a": {"glee": 2}}}, "sulking": {"weight": 1}}
	var problems := HallLife.validate(bad)
	assert_true(problems.any(func(p: String) -> bool: return p.contains("glee")))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("sulking")))
	assert_true(problems.any(func(p: String) -> bool: return p.contains("no entry for comfort")))
