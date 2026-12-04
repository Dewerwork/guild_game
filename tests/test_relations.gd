extends GutTest
## Relationships: where feelings start, what moves them, what a pair are to
## each other, and that day 1 reads exactly as the sheets wrote it.

const H := preload("res://tests/helpers.gd")
const CAST := ["bram_oxley", "corvin_ashby", "dunmore_pike", "edda_quill", "hal_dray", "hob_garrity", "isaura_vell",
	"ivo_kesh", "linna_kesh", "maren_voss", "nessa_pryce", "tamsin_ferrow"]


func _sheet(id: String) -> Dictionary:
	var sheet: Dictionary = GameData.read_json("res://data/cast/%s.json" % id)
	sheet["arrives_day"] = 0
	return sheet


## Everyone, the twelve and the six, on the roster from day 1.
func _everyone_sim() -> Simulation:
	var people: Array = []
	for def: Variant in GameData.read_json("res://data/adventurers.json")["adventurers"]:
		people.append(def)
	for id: String in CAST:
		people.append(_sheet(id))
	var data := H.custom_data([H.quest("q1")], people, H.QUIET)
	return Simulation.new(data, 1)


func _bare(id: String, sheet: Dictionary = {}) -> Adventurer:
	var adventurer := Adventurer.new()
	adventurer.id = id
	adventurer.sheet = sheet
	return adventurer


func _quest_together(sim: Simulation, ids: Array, margin: int = 20) -> Party:
	H.post(sim, "q1", "D", ids.size())
	H.force_margin(sim, "q1", ids, margin)
	var party_id := int(H.send(sim, "q1", ids)["party_id"])
	return sim.find_party(party_id)


func _debrief(sim: Simulation, party: Party) -> void:
	H.end_days_until(sim, party.return_day)
	sim.debrief(party.id)


func _changes(sim: Simulation) -> Array:
	return sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "relation_changed")


func test_feelings_start_from_the_sheets_and_the_ranks_on_file() -> void:
	var sim := _everyone_sim()
	var bram := sim.find_adventurer("bram_oxley")
	var tamsin := sim.find_adventurer("tamsin_ferrow")
	assert_eq(int(bram.relations["tamsin_ferrow"]["liking"]), 60, "chemistry 6, ten to a point")
	assert_eq(int(bram.relations["tamsin_ferrow"]["trust"]), 50)
	assert_eq(int(bram.relations["tamsin_ferrow"]["respect"]), 50 + (tamsin.rank_on_file - bram.rank_on_file) * 5)
	assert_eq(int(bram.relations["tamsin_ferrow"]["attraction"]), 0)
	assert_eq(int(bram.liking_start["tamsin_ferrow"]), 60)
	var on_roster := bram.relations.keys().filter(func(id: String) -> bool: return sim.find_adventurer(id) != null)
	assert_eq(on_roster.size(), 17, "everyone else on the roster")
	assert_eq(bram.relations.size() - on_roster.size(), 1, "and the one person in town he is tied to")


func test_strangers_start_where_their_sociability_puts_them() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"temperament": {"sociability": 80}}),
		H.adventurer("b", "Cleric", "D", {"temperament": {"sociability": 60}}),
		H.adventurer("c", "Rogue", "D", {"trust_in": {"a": 20}, "respect_for": {"a": -10}, "drawn_to_person": {"b": 30}}),
	])
	assert_eq(int(sim.find_adventurer("a").relations["b"]["liking"]), 20, "(80 + 60) / 2 - 50, over 10, times 10")
	var c := sim.find_adventurer("c")
	assert_eq(int(c.relations["a"]["trust"]), 70, "a sheet's trust_in")
	assert_eq(int(c.relations["a"]["respect"]), 40, "a sheet's respect_for")
	assert_eq(int(c.relations["b"]["attraction"]), 30, "a sheet's drawn_to_person")


func test_on_day_one_every_feeling_and_every_fit_reads_as_before() -> void:
	var sim := _everyone_sim()
	var checked := 0
	for a: Adventurer in sim.adventurers:
		for b: Adventurer in sim.adventurers:
			if a == b:
				continue
			assert_almost_eq(Chemistry.feeling(a, b, sim.tuning), Chemistry.starting_feeling(a, b, sim.tuning), 0.1,
				"%s toward %s" % [a.id, b.id])
			checked += 1
	assert_eq(checked, 18 * 17)
	for ids: Array in [["bram_oxley", "tamsin_ferrow", "hob_garrity"], ["hal_dray", "corvin_ashby", "maren_voss", "ivo_kesh"],
			["a01", "isaura_vell", "a04"]]:
		var members: Array[Adventurer] = []
		for id: String in ids:
			members.append(sim.find_adventurer(id))
		var combined := Talents.combine(members, sim.data)
		var expected := 0.0
		var pairs := 0
		for i: int in range(members.size()):
			for j: int in range(i + 1, members.size()):
				var a := members[i]
				var b := members[j]
				expected += (Chemistry.starting_feeling(a, b, sim.tuning) + Chemistry.starting_feeling(b, a, sim.tuning)) / 2.0 \
					+ (Chemistry.talent_adjustment(a, b, combined, sim.tuning) + Chemistry.talent_adjustment(b, a, combined, sim.tuning)) / 2.0
				pairs += 1
		assert_almost_eq(Chemistry.party_cohesion(members, combined, sim.tuning), expected / pairs, 0.1, str(ids))


func test_day_one_has_only_the_two_grudges_the_prose_describes() -> void:
	var sim := _everyone_sim()
	var grudges := {}
	for key: Variant in sim.relations.pairs:
		var record: Dictionary = sim.relations.pairs[key]
		assert_ne(record["kind"], "feud", "no feuds on day 1: %s" % key)
		if record["kind"] == "grudge":
			grudges[key] = record["who"]
	assert_eq_deep(grudges, {Chemistry.pair_key("hal_dray", "corvin_ashby"): "hal_dray",
		Chemistry.pair_key("isaura_vell", "a04"): "isaura_vell"})


func test_a_job_that_went_well_warms_the_party_and_a_retreat_only_builds_trust() -> void:
	var good := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	_debrief(good, _quest_together(good, ["a1", "a2"], 20))
	var a1 := good.find_adventurer("a1")
	assert_eq_deep(a1.relations["a2"], {"liking": 3, "trust": 52, "respect": 52, "attraction": 0})
	assert_eq_deep(good.find_adventurer("a2").relations["a1"], {"liking": 3, "trust": 52, "respect": 52, "attraction": 0})
	var retreat := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	_debrief(retreat, _quest_together(retreat, ["a1", "a2"], -10))
	assert_eq(retreat.find_party(1).tier["id"], "retreat")
	var b1: Dictionary = retreat.find_adventurer("a1").relations["a2"]
	var b2: Dictionary = retreat.find_adventurer("a2").relations["a1"]
	assert_eq([int(b1["trust"]), int(b2["trust"])], [51, 51], "at least they got each other out")
	assert_eq(int(b1["liking"]) + int(b2["liking"]), 2, "no warmth from a retreat, but one saw the other hurt and felt for them")
	assert_eq([int(b1["respect"]), int(b2["respect"])], [50, 50])


func test_a_blow_taken_is_felt_most_by_the_one_spared() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("shield", "Fighter", "D"), H.adventurer("spared", "Cleric", "D")])
	var party := _quest_together(sim, ["shield", "spared"], 20)
	party.spared.append({"holder": "shield", "spared": "spared", "life": false})
	_debrief(sim, party)
	var spared: Dictionary = sim.find_adventurer("spared").relations["shield"]
	assert_eq(spared, {"liking": 18, "trust": 67, "respect": 62, "attraction": 0}, "+15/+15/+10, then the clean success")
	var shield: Dictionary = sim.find_adventurer("shield").relations["spared"]
	assert_eq(int(shield["liking"]), 8, "+5, then +3")


func test_pressing_on_that_got_someone_hurt_costs_the_presser_trust() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("bold", "Fighter", "D"), H.adventurer("hurt", "Cleric", "D")])
	var party := _quest_together(sim, ["bold", "hurt"], 20)
	party.pressed_on_by = "bold"
	party.fates["hurt"] = Outcome.FATE_HURT
	_debrief(sim, party)
	var toward_bold: Dictionary = sim.find_adventurer("hurt").relations["bold"]
	assert_eq(int(toward_bold["liking"]), -8 + 3)
	assert_eq(int(toward_bold["trust"]), 50 - 15 + 2)
	var pressed: Array = sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == "pressed_on")
	assert_true(pressed[0]["facts"]["went_badly"])


func test_the_other_rules_move_the_right_people() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("soft", "Cleric", "D", {"temperament": {"empathy": 70}}),
		H.adventurer("hard", "Fighter", "D", {"temperament": {"empathy": 30}}),
		H.adventurer("hurt", "Rogue", "D"),
		H.adventurer("rival", "Monk", "D", {"temperament": {"ambition": 70}}),
		H.adventurer("rising", "Ranger", "D", {"temperament": {"ambition": 70}}),
	])
	var hurt_id := sim.events.write(1, "hurt", 2, {"hurt": "hurt", "soft": "saw", "hard": "saw"}, {"condition": "Hurt"})
	sim._relate_from_event(sim.events.find(hurt_id))
	assert_eq(int(sim.find_adventurer("soft").relations["hurt"]["liking"]), 2, "felt for them")
	assert_eq(int(sim.find_adventurer("hard").relations["hurt"]["liking"]), 0, "did not")

	sim.find_adventurer("hard").relations["hurt"]["liking"] = -55
	var sent_id := sim.events.write(1, "sent_out", 1, {"hard": "member", "hurt": "member"}, {"tags": []})
	sim._relate_from_event(sim.events.find(sent_id))
	assert_eq(int(sim.find_adventurer("hard").relations["hurt"]["liking"]), -58, "sent out with someone they hold a grudge against")
	assert_eq(int(sim.find_adventurer("hurt").relations["hard"]["liking"]), 0, "the other way round, nothing")

	sim.find_adventurer("soft").relations["hurt"]["liking"] = 45
	var back_id := sim.events.write(1, "came_back", 5, {"hurt": "came_back", "soft": "in_hall", "hard": "in_hall"}, {})
	sim._relate_from_event(sim.events.find(back_id))
	assert_eq(int(sim.find_adventurer("soft").relations["hurt"]["liking"]), 50, "a friend walked back in")
	assert_eq(int(sim.find_adventurer("hard").relations["hurt"]["liking"]), -58, "not a friend")

	assert_eq(sim.relations.kind_of("rival", "rising"), "rivals", "both ambitious, same rank, neither warm nor cold")
	var rose_id := sim.events.write(1, "rose_a_rank", 2, {"rising": "grew"}, {"rank": "C"})
	sim._relate_from_event(sim.events.find(rose_id))
	var rival: Dictionary = sim.find_adventurer("rival").relations["rising"]
	assert_eq([int(rival["liking"]), int(rival["respect"])], [-3, 55], "a rival rose a rank")
	assert_eq(int(sim.find_adventurer("soft").relations["rising"]["respect"]), 50, "nobody else minds")


func test_one_quest_can_only_move_a_pair_so_far() -> void:
	var tuning := H.brief_tuning()
	var a := _bare("a")
	var b := _bare("b")
	a.relations["b"] = {"liking": 0, "trust": 50, "respect": 50, "attraction": 0}
	var relations := Relations.new()
	relations.set_cap("party:1")
	assert_eq_deep(relations.change(a, b, {"liking": 15, "trust": 15}, tuning), {"liking": 15, "trust": 15})
	assert_eq(relations.change(a, b, {"liking": 15, "trust": 3}, tuning), {"liking": 5, "trust": 3}, "capped at 20")
	relations.clear_cap()
	assert_eq(relations.change(a, b, {"liking": 15}, tuning), {"liking": 15}, "a new quest, a new cap")
	assert_eq(int(a.relations["b"]["liking"]), 35)


func test_feelings_nothing_moved_drift_back_each_week() -> void:
	var tuning := H.brief_tuning()
	var a := _bare("a")
	var b := _bare("b")
	var c := _bare("c")
	a.relations["b"] = {"liking": 70, "trust": 55, "respect": 45, "attraction": 10}
	a.relations["c"] = {"liking": 20, "trust": 40, "respect": 50, "attraction": 0}
	a.liking_start = {"b": 60, "c": 0}
	var relations := Relations.new()
	relations.change(a, c, {"trust": 1}, tuning)
	var everyone: Array[Adventurer] = [a, b, c]
	relations.drift_week(everyone, tuning)
	assert_eq(a.relations["b"], {"liking": 69, "trust": 54, "respect": 46, "attraction": 8}, "a point back toward home")
	assert_eq(a.relations["c"], {"liking": 20, "trust": 41, "respect": 50, "attraction": 0}, "moved this week, so left alone")
	assert_true(relations.touched.is_empty(), "a new week")
	relations.drift_week(everyone, tuning)
	assert_eq(int(a.relations["c"]["liking"]), 19, "and now it drifts")


func test_kinds_change_only_past_the_line_by_the_hysteresis() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"chemistry": {"a2": 4}}),
		H.adventurer("a2", "Cleric", "D", {"chemistry": {"a1": 4}})])
	var a1 := sim.find_adventurer("a1")
	var a2 := sim.find_adventurer("a2")
	assert_eq(sim.relations.kind_of("a1", "a2"), "friends", "day 1 reads the lines as written")
	a1.relations["a2"]["liking"] = 35
	sim._update_kind(a1, a2)
	assert_eq(sim.relations.kind_of("a1", "a2"), "friends", "still friends within the hysteresis")
	a1.relations["a2"]["liking"] = 29
	sim._update_kind(a1, a2)
	assert_eq(sim.relations.kind_of("a1", "a2"), "none")
	var changes := _changes(sim)
	assert_eq(changes.size(), 1)
	assert_eq_deep(changes[0]["facts"], {"from": "friends", "to": "none", "who": ""})
	assert_eq_deep(changes[0]["people"], {"a1": "party", "a2": "party"})
	assert_false(sim.knowledge.knows_event(int(changes[0]["id"])), "nobody announces it")
	assert_true(a1.memories.any(func(m: Dictionary) -> bool: return int(m["event"]) == int(changes[0]["id"])), "but both remember")
	a1.relations["a2"]["liking"] = 45
	sim._update_kind(a1, a2)
	assert_eq(sim.relations.kind_of("a1", "a2"), "none", "friends again only past 50")
	a1.relations["a2"]["liking"] = 50
	sim._update_kind(a1, a2)
	assert_eq(sim.relations.kind_of("a1", "a2"), "none", "and both must pass the line by the hysteresis")
	a2.relations["a1"]["liking"] = 50
	sim._update_kind(a1, a2)
	assert_eq(sim.relations.kind_of("a1", "a2"), "friends")
	assert_eq(_changes(sim).size(), 2)


func test_grudges_feuds_mentors_and_close_friends() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"chemistry": {"b": -5, "c": -5, "d": 8}, "trust_in": {"d": 15}}),
		H.adventurer("b", "Cleric", "D", {"chemistry": {"a": -5}}),
		H.adventurer("c", "Rogue", "D", {"chemistry": {"a": 0}}),
		H.adventurer("d", "Monk", "D", {"chemistry": {"a": 7}, "trust_in": {"a": 10}}),
		H.adventurer("elder", "Paladin", "C", {"talents": ["mentor"]}),
		H.adventurer("pupil", "Ranger", "F"),
	])
	assert_eq(sim.relations.kind_of("a", "b"), "feud", "both at or below the grudge line")
	assert_eq(sim.relations.kind_of("a", "c"), "grudge")
	assert_eq(sim.relations.pair_of("a", "c")["who"], "a", "who holds it")
	assert_eq(sim.relations.kind_of("a", "d"), "close_friends", "liking 70 or more and trust 60 or more, both ways")
	assert_eq(sim.relations.kind_of("elder", "pupil"), "none", "no quests together yet")
	sim.quests_together[Chemistry.pair_key("elder", "pupil")] = 2
	sim.find_adventurer("pupil").relations["elder"]["respect"] = 70
	sim._update_kind(sim.find_adventurer("elder"), sim.find_adventurer("pupil"))
	assert_eq(sim.relations.kind_of("elder", "pupil"), "mentor")
	assert_eq(sim.relations.pair_of("elder", "pupil")["who"], "elder")


func test_kin_and_like_kin_come_from_the_sheets_and_kin_must_be_mutual() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("ivo", "Rogue", "D", {"kin": ["linna"], "chemistry": {"linna": 9}}),
		H.adventurer("linna", "Wizard", "D", {"kin": ["ivo"], "chemistry": {"ivo": 9}}),
		H.adventurer("hob", "Ranger", "D", {"like_kin": ["tamsin"]}),
		H.adventurer("tamsin", "Fighter", "D"),
	])
	assert_eq(sim.relations.kind_of("ivo", "linna"), "kin", "kin before anything else")
	assert_eq(sim.relations.kind_of("hob", "tamsin"), "like_kin", "one sheet is enough")
	var one_way := H.custom_data([H.quest("q1")], [H.adventurer("x", "Rogue", "D", {"kin": ["y"]}), H.adventurer("y", "Rogue", "D")])
	var problems := one_way.validate()
	assert_true(problems.any(func(p: String) -> bool: return p.contains("not the other way round")), str(problems))
	var unknown := H.custom_data([H.quest("q1")], [H.adventurer("x", "Rogue", "D", {"trust_in": {"nobody": 5}})])
	assert_false(unknown.validate().is_empty(), "trust_in names someone real")


func test_compatibility_follows_temperament_tastes_and_life_stage() -> void:
	var tuning := H.brief_tuning()
	var a := _bare("a", {"temperament": {"honesty": 80, "discipline": 60, "sociability": 50, "ambition": 40, "empathy": 70}})
	var b := _bare("b", {"temperament": {"honesty": 60, "discipline": 60, "sociability": 70, "ambition": 60, "empathy": 50}})
	a.seeks.assign(["beasts", "undead"])
	b.seeks.assign(["beasts"])
	a.avoids.assign(["traps"])
	b.dreads.assign(["traps"])
	assert_eq(Relations.compatibility(a, b, tuning), 54, "50 - 6 for the gaps + 5 + 3 + 2 for empathy")
	a.age = 25
	b.age = 40
	a.people = "Human"
	b.people = "Human"
	assert_eq(Relations.compatibility(a, b, tuning), 40, "15 years apart: 7 beyond the free 8, 2 each")
	b.people = "Elf"
	b.age = 140
	assert_almost_eq(Relations.life_age(b, tuning), 28.0, 0.01, "an elf of 140 is 28 in human years")
	assert_eq(Relations.compatibility(a, b, tuning), 54)
	a.sheet["compatibility"] = {"b": 90}
	assert_eq(Relations.compatibility(a, b, tuning), 90, "a sheet's word is final")
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")])
	assert_eq(int(sim.relations.pair_of("a1", "a2")["compatibility"]), 50, "two plain people: neither here nor there")


func test_story_beats_can_read_and_move_feelings() -> void:
	var beat := {"id": "warm", "title": "A kind word", "when": {"days_signed_at_least": 1, "liking_at_least_for": {"with": "a2", "value": 20}},
		"opening": [{"speaker": "self", "text": "About a2."}],
		"effects": {"relation": {"with": "a2", "liking": 15, "trust": 5}, "relation_both": {"with": "a2", "respect": 4}}}
	# a2 is not one for banter, so nothing but the beat moves their feelings.
	var sim := H.single_quest_sim({}, [H.adventurer("a1", "Fighter", "D", {"arc": [beat], "chemistry": {"a2": 2}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"sociability": 40}, "chemistry": {"a1": 0}})], {"stories.max_per_day": 2})
	H.end_days(sim, 2)
	var a1 := sim.find_adventurer("a1")
	assert_true(a1.fired_beats.has("warm"), "liking 20 let it fire")
	assert_eq_deep(a1.relations["a2"], {"liking": 35, "trust": 55, "respect": 54, "attraction": 0})
	assert_eq(int(sim.find_adventurer("a2").relations["a1"]["respect"]), 54, "relation_both moves the other way too")
	var never := {"id": "feud", "title": "x", "when": {"in_feud": true}, "opening": [{"speaker": "self", "text": "x"}]}
	var problems := Story.validate("a1", {"arc": [never, {"id": "bad", "title": "x", "when": {"kind_with": {"with": "a2", "kind": "enemies"}},
		"opening": [{"speaker": "self", "text": "x"}]}]}, sim.data, {"a1": true, "a2": true})
	assert_true(problems.any(func(p: String) -> bool: return p.contains("kind_with")), str(problems))


func test_an_event_types_relations_rules_are_checked() -> void:
	assert_eq(H.content_data().relations_rules.size(), 13)
	var problems := Relations.validate_rules([{"from": "member", "to": "nobody", "liking": 1},
		{"event": "hurt", "from": "member", "to": "member", "liking": 1}, {"from": "saw", "to": "member"}],
		"quest_returned", ["member", "debriefed"])
	assert_eq(problems.size(), 3, str(problems))
