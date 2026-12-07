extends GutTest
## The family at the desk after a death (town-build-brief 12): kin, a
## spouse or else a friend in town comes the next morning, by each way the
## clerk learns of a death; each answer writes kin_visit and moves their
## view; paying spends the desk's money; a softened telling of a blamed
## death is a lie that someone who was there undoes; the overdue complaint
## names who made it; and with visits off nothing of it happens.

const H := preload("res://tests/helpers.gd")

const ON := {"town.kin_visits": true}
## Every rumour that is weighed passes, told as it is (no drift).
const ALWAYS := {"gossip.enabled": true, "gossip.base_percent": 100, "gossip.score.cap": 100, "gossip.score.discreet": 0,
	"gossip.exaggerate_percent": 0, "gossip.exaggerate_undisciplined_percent": 0, "gossip.wrong_person_percent": 0,
	"gossip.tells_per_day": 10}


func _sim(overrides: Dictionary = {}, fields: Dictionary = {}, people: Array = []) -> Simulation:
	var sheets := people if not people.is_empty() else [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D"),
		H.adventurer("a3", "Rogue", "D")]
	return H.quiet_sim(fields, sheets, ON.merged(overrides, true))


## A townsperson in town with this tie, and nobody else in town tied to the
## one it is to.
func _tied(sim: Simulation, id: String, to: String, kind: String, words: String = "", reach: String = "town") -> Townsperson:
	for other: Townsperson in sim.town.values():
		other.ties.assign(other.ties.filter(func(tie: Dictionary) -> bool: return str(tie.get("to", "")) != to))
	var person := Townsperson.from_def({"id": id, "name": "Ada Wick", "people": "Human", "age": 40, "work": "carter",
		"lives_at": "", "works_at": "", "ties": [{"to": to, "kind": kind, "words": words}], "temperament": {},
		"roles": ["family"], "reach": reach, "about": ""})
	sim.town[id] = person
	return person


func _untied(sim: Simulation, to: String) -> void:
	for other: Townsperson in sim.town.values():
		other.ties.assign(other.ties.filter(func(tie: Dictionary) -> bool: return str(tie.get("to", "")) != to))


func _last(sim: Simulation, type: String) -> Dictionary:
	for i: int in range(sim.events.events.size() - 1, -1, -1):
		if str(sim.events.events[i]["type"]) == type:
			return sim.events.events[i]
	return {}


func _count(sim: Simulation, type: String) -> int:
	return sim.events.events.filter(func(event: Dictionary) -> bool: return str(event["type"]) == type).size()


## Sends a party out, kills one of it, and hears them back. Returns the died event.
func _died_at_debrief(sim: Simulation, dead: String, members: Array, pressed_by: String = "") -> Dictionary:
	H.post(sim, "q1", "D", members.size())
	H.force_margin(sim, "q1", members, 20)
	var party_id := int(H.send(sim, "q1", members)["party_id"])
	var party := sim.find_party(party_id)
	party.pressed_on_by = pressed_by
	party.fates[dead] = Outcome.FATE_DEAD
	sim.find_adventurer(dead).alive = false
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)
	return _last(sim, "died")


## The teller passes on what they have for the listener, best first, until
## this event passes or they have nothing more. Returns what passed of it, or {}.
func _tell_until(sim: Simulation, teller_id: String, listener: Person, event_id: int) -> Dictionary:
	var today := Gossip.new_day({})
	var rng := RandomNumberGenerator.new()
	for i: int in range(10):
		var passed := Gossip.tell_one(sim, sim.find_adventurer(teller_id), listener, rng, today)
		if passed.is_empty() or int(passed["event"]) == event_id:
			return passed
	return {}


func _at_desk(sim: Simulation, dead: String) -> bool:
	return (sim.view()["kin"] as Array).any(func(row: Dictionary) -> bool: return str(row["id"]) == dead)


func _choice_ids(sim: Simulation, dead: String) -> Array:
	return (sim.conversation_view(Simulation.kin_key(dead))["choices"] as Array).map(
		func(choice: Dictionary) -> String: return str(choice["id"]))


# --- Who comes (12.1) -----------------------------------------------------------------


func test_kin_come_to_the_desk_the_morning_after_a_death_seen_at_the_debrief() -> void:
	var sim := _sim()
	var kin := _tied(sim, "ada_wick", "a1", "kin", "his mother")
	_died_at_debrief(sim, "a1", ["a1", "a2"])
	assert_true(sim.kin_visits.has("a1"), "found when the death is seen")
	assert_false(_at_desk(sim, "a1"), "but not at the desk until the next morning")
	sim.end_day()
	assert_true(_at_desk(sim, "a1"))
	var row: Dictionary = sim.view()["kin"][0]
	assert_eq([row["name"], row["about"], row["visitor"], row["tie"]], [kin.name, sim.find_adventurer("a1").name, kin.id, "my mother"],
		"their tie's words, as their own")
	var talk := sim.conversation_view(Simulation.kin_key("a1"))
	assert_string_contains(str(talk["transcript"][0]["text"]), "my mother")
	assert_eq(talk["transcript"][0]["name"], kin.name)
	assert_true(_choice_ids(sim, "a1").has("plain") and _choice_ids(sim, "a1").has("soften"))


func test_kin_come_after_a_party_is_marked_dead() -> void:
	var sim := _sim({}, {"distance_days": 3}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("home", "Cleric", "D")])
	_tied(sim, "ada_wick", "a1", "spouse", "her husband")
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	party.return_day = 30
	H.end_days_until(sim, party.expected_return_day + 1)
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_true(sim.mark_dead(party_id)["ok"])
	assert_true(sim.kin_visits.has("a1"))
	sim.end_day()
	assert_true(_at_desk(sim, "a1"))
	assert_string_contains(str(sim.conversation_view(Simulation.kin_key("a1"))["transcript"][0]["text"]), "my husband")
	assert_eq(KinVisits.death_event(sim, "a1")["type"], "marked_dead", "what the clerk tells is the marking")


func test_kin_come_after_a_death_in_town() -> void:
	var sim := _sim({"conditions.named": 1, "requests.follow_base": 100, "conditions.grave_untreated_death_percent": 100},
		{}, [H.adventurer("a1", "Fighter", "D")])
	_tied(sim, "ada_wick", "a1", "kin")
	var a1 := sim.find_adventurer("a1")
	var def := sim.data.condition_def("septic_wound")
	var cond := a1.add_condition(def, str((def["places"] as Array)[0]), sim.calendar.day, "own")
	sim.knowledge.set_condition_filed(cond, true)
	cond["aware"] = true
	while a1.alive and sim.calendar.day < 10:
		sim.end_day()
	assert_false(a1.alive)
	assert_true(sim.kin_visits.has("a1"))
	assert_false(_at_desk(sim, "a1"), "they died this morning: the family comes tomorrow")
	sim.end_day()
	assert_true(_at_desk(sim, "a1"))
	assert_string_contains(str(sim.conversation_view(Simulation.kin_key("a1"))["transcript"][0]["text"]), "my kin",
		"a tie with no words is spoken of by its kind")


func test_kin_come_after_someone_sent_after_a_party_dies_on_the_search() -> void:
	var sim := _sim({}, {"distance_days": 1, "work_days": 2}, [H.adventurer("a1", "Rogue", "F"), H.adventurer("a2", "Wizard", "F"),
		H.adventurer("a3", "Paladin", "C"), H.adventurer("a4", "Cleric", "C")])
	_tied(sim, "ada_wick", "a3", "kin")
	var party_id := H.post_and_dispatch(sim, ["a1", "a2"], -50)
	H.end_days_until(sim, 10)
	var rescue_id := int(sim.send_search(party_id, "rescue", ["a3", "a4"])["party_id"])
	var rescue := sim.find_party(rescue_id)
	rescue.fates["a3"] = Outcome.FATE_DEAD
	sim.find_adventurer("a3").alive = false
	H.end_days_until(sim, rescue.return_day)
	sim.debrief(rescue_id)
	assert_true(sim.kin_visits.has("a3"))
	sim.end_day()
	assert_true(_at_desk(sim, "a3"))


func test_with_no_tie_nobody_comes_and_kin_come_before_a_friend() -> void:
	var sim := _sim()
	_untied(sim, "a1")
	_died_at_debrief(sim, "a1", ["a1", "a2"])
	assert_false(sim.kin_visits.has("a1"))
	sim.end_day()
	assert_eq(sim.view()["kin"], [])
	var both := _sim()
	_tied(both, "zed_kin", "a1", "kin")
	var friend := Townsperson.from_def({"id": "abe_friend", "name": "Abe Friend", "ties": [{"to": "a1", "kind": "friend", "words": ""}],
		"reach": "town"})
	both.town["abe_friend"] = friend
	assert_eq(KinVisits.visitor_for(both, "a1").id, "zed_kin", "kin first, though a friend comes first by id")
	both.town.erase("zed_kin")
	assert_eq(KinVisits.visitor_for(both, "a1").id, "abe_friend", "failing kin, a friend")
	friend.alive = false
	assert_null(KinVisits.visitor_for(both, "a1"), "never the dead")
	_tied(both, "far_kin", "a1", "kin", "", "country")
	assert_null(KinVisits.visitor_for(both, "a1"), "nor anyone out in the country")


# --- The answers (12.3) -------------------------------------------------------------------


func test_each_answer_writes_kin_visit_and_moves_their_view() -> void:
	for answer: String in ["plain", "soften", "pay"]:
		var sim := _sim()
		var kin := _tied(sim, "ada_wick", "a1", "kin")
		var died := _died_at_debrief(sim, "a1", ["a1", "a2"])
		sim.end_day()
		assert_true(sim.choose(Simulation.kin_key("a1"), answer)["ok"], answer)
		var visit := _last(sim, "kin_visit")
		assert_eq_deep(visit["people"], {kin.id: "kin", EventLog.CLERK: "received"})
		assert_eq([visit["facts"]["dead"], visit["facts"]["answer"]], ["a1", answer])
		assert_eq(Repute.of(sim, kin), {"plain": -2, "soften": -1, "pay": 2}[answer], "%s moves their view" % answer)
		var told := sim.beliefs.latest(kin.id, int(died["id"]))
		assert_eq([told["how"], told["from"]], ["told", EventLog.CLERK], "they learn of it from the clerk")
		assert_true(kin.memories.any(func(memory: Dictionary) -> bool:
			return int(memory["event"]) == int(died["id"]) and str(memory["part"]) == EventLog.HEARD_PART), "and remember hearing it")
		assert_false(sim.kin_visits.has("a1"), "and go")
		assert_eq(sim.view()["kin"], [])


func test_left_unanswered_all_day_they_go_and_learn_nothing() -> void:
	var sim := _sim()
	var kin := _tied(sim, "ada_wick", "a1", "kin")
	var died := _died_at_debrief(sim, "a1", ["a1", "a2"])
	sim.end_day()
	sim.end_day()
	var visit := _last(sim, "kin_visit")
	assert_eq(visit["facts"]["answer"], "ignored")
	assert_lt(Repute.of(sim, kin), 0)
	assert_eq(Repute.amount_for("kin_visit", visit["facts"], "kin"), -3)
	assert_true(sim.beliefs.latest(kin.id, int(died["id"])).is_empty(), "nothing yet: they hear it in town")
	assert_false(sim.kin_visits.has("a1"))
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("went home without a word")))


func test_paying_spends_the_desks_money_and_is_not_offered_without_it() -> void:
	var sim := _sim()
	_tied(sim, "ada_wick", "a1", "kin")
	_died_at_debrief(sim, "a1", ["a1", "a2"])
	sim.end_day()
	var cost := sim.tuning.get_int("town.kin_payment")
	assert_eq(cost, 20)
	sim.money.desk_budget = cost - 1
	assert_false(_choice_ids(sim, "a1").has("pay"), "not offered while the desk cannot afford it")
	sim.money.desk_budget = 100
	assert_true(_choice_ids(sim, "a1").has("pay"))
	var spent := sim._current_week().spending
	assert_true(sim.choose(Simulation.kin_key("a1"), "pay")["ok"])
	assert_eq(sim.money.desk_budget, 100 - cost)
	assert_eq(sim._current_week().spending, spent + cost)


# --- Softening (12.3) ---------------------------------------------------------------------


func test_a_softened_telling_of_a_blamed_death_is_a_lie_that_someone_who_was_there_undoes() -> void:
	var sim := _sim(ALWAYS)
	var kin := _tied(sim, "ada_wick", "a3", "kin")
	var died := _died_at_debrief(sim, "a3", ["a1", "a2", "a3"], "a1")
	assert_eq(died["facts"]["blame"], "a1")
	sim.end_day()
	var plain := str(sim.conversation_view(Simulation.kin_key("a3"))["choices"][0]["text"])
	assert_string_contains(plain, "%s would not turn back" % sim.find_adventurer("a1").name, "plainly, the blame and all")
	assert_true(sim.choose(Simulation.kin_key("a3"), "soften")["ok"])
	var told := sim.beliefs.latest(kin.id, int(died["id"]))
	assert_eq([told["how"], told["from"], told["changes"], told["truth"]], ["lie", EventLog.CLERK, {"blame": ""}, {"blame": "a1"}],
		"a lie, with the truth beside it")
	assert_eq(_count(sim, Gossip.CAUGHT), 0)
	var marks := sim.marks_against
	assert_true(Gossip.tellable(sim, sim.find_adventurer("a2"), kin, 1.0).any(func(news: Dictionary) -> bool:
		return int(news["memory"]["event"]) == int(died["id"])), "someone who was there would tell it again")
	var heard := _tell_until(sim, "a2", kin, int(died["id"]))
	assert_eq(heard.get("changes", {"blame": "?"}), {}, "and tells it as it was")
	var caught := _last(sim, Gossip.CAUGHT)
	assert_false(caught.is_empty(), "and the lie is found out")
	assert_eq(caught["people"][kin.id], "caught_them")
	assert_eq(caught["facts"]["rumour"], int(died["id"]))
	assert_eq(sim.marks_against, marks + 1)


func test_a_plain_telling_is_not_told_again_and_a_softened_one_without_blame_is_only_kindness() -> void:
	var sim := _sim(ALWAYS)
	var kin := _tied(sim, "ada_wick", "a3", "kin")
	var died := _died_at_debrief(sim, "a3", ["a1", "a2", "a3"], "a1")
	sim.end_day()
	sim.choose(Simulation.kin_key("a3"), "plain")
	assert_eq(sim.beliefs.latest(kin.id, int(died["id"]))["changes"], {})
	assert_true(_tell_until(sim, "a2", kin, int(died["id"])).is_empty(), "they know it already")
	assert_eq(_count(sim, Gossip.CAUGHT), 0)
	var kind := _sim(ALWAYS)
	var other := _tied(kind, "ada_wick", "a3", "kin")
	var unblamed := _died_at_debrief(kind, "a3", ["a1", "a2", "a3"])
	kind.end_day()
	kind.choose(Simulation.kin_key("a3"), "soften")
	assert_eq(kind.beliefs.latest(other.id, int(unblamed["id"]))["how"], "told", "nobody was blamed: no lie")
	_tell_until(kind, "a2", other, int(unblamed["id"]))
	assert_eq(_count(kind, Gossip.CAUGHT), 0, "and nothing to find out")


func test_softening_a_blamed_death_for_someone_who_already_knows_better_is_caught_at_once() -> void:
	var sim := _sim(ALWAYS)
	var kin := _tied(sim, "ada_wick", "a3", "kin")
	var died := _died_at_debrief(sim, "a3", ["a1", "a2", "a3"], "a1")
	sim.beliefs.tell("a2", kin.id, died, sim.calendar.day, {}, {})
	sim.end_day()
	sim.choose(Simulation.kin_key("a3"), "soften")
	assert_eq(_last(sim, Gossip.CAUGHT)["people"].get(kin.id, ""), "caught_them")


# --- The overdue complaint (12.4) -------------------------------------------------------


func test_an_overdue_complaint_names_a_members_kin_and_travels() -> void:
	var sim := _sim({}, {"distance_days": 3}, [H.adventurer("a1", "Fighter", "D")])
	var kin := _tied(sim, "ada_wick", "a1", "kin")
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	party.return_day = 30
	H.end_days_until(sim, party.expected_return_day + sim.tuning.get_int("overdue.complaint_after_days") + 2)
	var complained := _last(sim, "complained_overdue")
	assert_eq_deep(complained["people"], {kin.id: "complained"})
	assert_eq(complained["quest"], "q1")
	assert_true(EventLog.is_tellable("complained_overdue"))
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("Overnight, %s complained" % kin.name)))


func test_with_nobody_to_name_the_complaint_is_as_it_was() -> void:
	var sim := _sim({}, {"distance_days": 3}, [H.adventurer("a1", "Fighter", "D")])
	_untied(sim, "a1")
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	var party := sim.find_party(party_id)
	party.return_day = 30
	var quest: Quest = sim.quests["q1"]
	quest.client_id = ""
	H.end_days_until(sim, party.expected_return_day + sim.tuning.get_int("overdue.complaint_after_days") + 2)
	assert_eq(_count(sim, "complained_overdue"), 0)
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("Overnight, a family complained")))


# --- Off (12.5) -----------------------------------------------------------------------------


func test_with_visits_off_nobody_comes_and_the_complaint_names_nobody() -> void:
	var sim := _sim({"town.kin_visits": false})
	_tied(sim, "ada_wick", "a1", "kin")
	_died_at_debrief(sim, "a1", ["a1", "a2"])
	sim.end_day()
	assert_eq(sim.kin_visits, {})
	assert_false(sim.view().has("kin"), "the view is as it was")
	assert_false(sim.conversations.has(Simulation.kin_key("a1")))
	assert_eq(_count(sim, "kin_visit"), 0)
	var late := _sim({"town.kin_visits": false}, {"distance_days": 3}, [H.adventurer("a1", "Fighter", "D")])
	_tied(late, "ada_wick", "a1", "kin")
	var party := late.find_party(H.post_and_dispatch(late, ["a1"], 20))
	party.return_day = 30
	H.end_days_until(late, party.expected_return_day + late.tuning.get_int("overdue.complaint_after_days") + 2)
	assert_eq(_count(late, "complained_overdue"), 0)
	assert_true(late.day_log.any(func(line: String) -> bool: return line.contains("Overnight, a family complained")))


func test_a_visit_waiting_at_the_desk_survives_a_save_and_a_load() -> void:
	var sim := _sim()
	_tied(sim, "ada_wick", "a1", "kin")
	_died_at_debrief(sim, "a1", ["a1", "a2"])
	sim.end_day()
	var loaded := Simulation.from_save(sim.data, SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")["game"])
	assert_eq(loaded.kin_visits, sim.kin_visits)
	assert_true(loaded.choose(Simulation.kin_key("a1"), "plain")["ok"])
	assert_eq(_last(loaded, "kin_visit")["facts"]["answer"], "plain")
