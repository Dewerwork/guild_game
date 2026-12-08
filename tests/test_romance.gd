extends GutTest
## Romance and grief, on fixtures: who can be drawn to whom, an approach at a
## table, courting to a couple to a wedding, the modes a marriage settles,
## jealousy and break-ups, grief and leaving together, and the desk's part in it.

const H := preload("res://tests/helpers.gd")

## Romance in a hurry, with nothing else coming to the counter.
const FAST := {"romance.approach_percent": 100, "romance.courting_days": 1, "romance.couple_liking_at": 50,
	"romance.marriage_after_days": 1, "romance.proposal_percent": 100, "romance.breakup_percent": 0}


func _person(id: String, cls: String, gender: String, drawn: Array, fields: Dictionary = {}) -> Dictionary:
	var base := {"people": "Human", "age": 25, "gender": gender, "drawn_to": drawn,
		"temperament": {"sociability": 60, "courage": 50}}
	base.merge(fields, true)
	return H.adventurer(id, cls, "D", base)


## a (a man, bolder) and b (a woman) at one table, drawn to each other and
## fond; c (a man) drawn to b as well, and so set to be jealous. Different
## classes and c's sociability keep the other pairs quiet. With post_size,
## q1 is posted on day 1 for that many, before its client tires of waiting.
func _three(overrides: Dictionary = {}, a_fields: Dictionary = {}, b_fields: Dictionary = {}, c_fields: Dictionary = {},
		post_size: int = 0) -> Simulation:
	var all := FAST.duplicate()
	all.merge(overrides, true)
	var a := {"temperament": {"sociability": 60, "courage": 70}, "chemistry": {"b": 5, "c": 5}, "drawn_to_person": {"b": 60}}
	a.merge(a_fields, true)
	var b := {"chemistry": {"a": 5, "c": 5}, "drawn_to_person": {"a": 60}}
	b.merge(b_fields, true)
	var c := {"temperament": {"sociability": 45, "courage": 50}, "chemistry": {"a": 5, "b": 5}, "drawn_to_person": {"b": 60}}
	c.merge(c_fields, true)
	var sim := H.quiet_sim({}, [
		_person("a", "Fighter", "man", ["women"], a),
		_person("b", "Rogue", "woman", ["men"], b),
		_person("c", "Cleric", "man", ["women"], c),
	], all)
	if post_size > 0:
		H.post(sim, "q1", "D", post_size)
	return sim


func _events(sim: Simulation, type: String) -> Array:
	return sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == type)


func _romance(sim: Simulation, a: String, b: String) -> String:
	return str(sim.relations.pair_of(a, b).get("romance", ""))


func _liking(sim: Simulation, a: String, b: String) -> int:
	return int(sim.find_adventurer(a).relations[b]["liking"])


## Sends two out on q1 (posted already), one to their death, and the other
## brings the news home.
func _kill(sim: Simulation, id: String, with_id: String) -> void:
	H.force_margin(sim, "q1", [id, with_id], 20)
	var result := H.send(sim, "q1", [id, with_id])
	assert_true(result["ok"], str(result.get("error", "")))
	var party_id := int(result["party_id"])
	var party := sim.find_party(party_id)
	party.fates[id] = Outcome.FATE_DEAD
	sim.find_adventurer(id).alive = false
	H.end_days_until(sim, party.return_day)
	sim.debrief(party_id)


func test_who_can_be_drawn_to_whom() -> void:
	var sim := _three({"romance.approach_percent": 0})
	var a := sim.find_adventurer("a")
	var b := sim.find_adventurer("b")
	var c := sim.find_adventurer("c")
	assert_true(Relations.can_be_drawn(a, b, sim.relations, sim.tuning))
	assert_false(Relations.can_be_drawn(a, c, sim.relations, sim.tuning), "a is not drawn to men")
	a.age = 17
	assert_false(Relations.can_be_drawn(a, b, sim.relations, sim.tuning), "both must be adults")
	a.age = 25
	a.sheet["like_kin"] = ["b"]
	assert_false(Relations.can_be_drawn(a, b, sim.relations, sim.tuning), "like kin counts as kin")
	a.sheet.erase("like_kin")
	sim.relations.pair_of("b", "c")["romance"] = "couple"
	assert_false(Relations.can_be_drawn(a, b, sim.relations, sim.tuning), "b is taken")
	sim.relations.pair_of("b", "c")["romance"] = ""
	assert_true(Relations.can_be_drawn(a, b, sim.relations, sim.tuning))
	var no_age := H.quiet_sim({}, [H.adventurer("x", "Fighter", "D", {"gender": "man", "drawn_to": ["women"]}),
		H.adventurer("y", "Cleric", "D", {"gender": "woman", "drawn_to": ["men"]})])
	assert_false(Relations.can_be_drawn(no_age.find_adventurer("x"), no_age.find_adventurer("y"), no_age.relations, no_age.tuning),
		"a sheet without an age takes no part")


func test_an_approach_at_a_table_starts_courting_and_stirs_jealousy() -> void:
	var sim := _three()
	sim.end_day()
	assert_eq(_romance(sim, "a", "b"), "courting")
	assert_eq(int(sim.relations.pair_of("a", "b")["romance_since"]), 2)
	var courting := _events(sim, "courting")
	assert_eq(courting.size(), 1)
	assert_eq(courting[0]["people"], {"a": "approached", "b": "approached_by"}, "the braver makes the approach")
	assert_eq(int(courting[0]["size"]), 3)
	assert_false(sim.knowledge.knows_event(int(courting[0]["id"])), "known only if overheard")
	var exchanges := _events(sim, "hall_exchange").filter(func(e: Dictionary) -> bool: return e["facts"]["interaction"] == "courting")
	assert_eq(exchanges.size(), 1, "and a notable exchange")
	var jealous := _events(sim, "jealous")
	assert_eq(jealous.size(), 1)
	assert_eq(jealous[0]["people"], {"c": "jealous", "b": "of", "a": "with"})
	assert_eq(_liking(sim, "c", "a"), 36, "romance.jealousy_liking in full, then the argument it led to at the table")
	assert_true(sim.find_adventurer("c").memories.any(func(m: Dictionary) -> bool: return int(m["event"]) == int(jealous[0]["id"])))
	assert_true(HallLife.has_grievance(sim, sim.find_adventurer("c"), sim.find_adventurer("a")), "c may argue with a")
	assert_false(HallLife.has_grievance(sim, sim.find_adventurer("c"), sim.find_adventurer("b")), "but not with b")


func test_courting_becomes_a_couple_or_ends_quietly() -> void:
	var sim := _three({"romance.courting_days": 2})
	sim.end_day()
	sim.end_day()
	assert_eq(_romance(sim, "a", "b"), "courting", "one day in")
	sim.end_day()
	assert_eq(_romance(sim, "a", "b"), "couple")
	var became := _events(sim, "became_couple")
	assert_eq(became.size(), 1)
	assert_eq(became[0]["people"], {"a": "partner", "b": "partner"})
	assert_eq(int(became[0]["size"]), 3)

	var cooled := _three({"romance.courting_days": 5})
	cooled.end_day()
	cooled.find_adventurer("b").relations["a"]["liking"] = 30
	cooled.end_day()
	assert_eq(_romance(cooled, "a", "b"), "")
	var broke := _events(cooled, "broke_up")
	assert_eq(broke.size(), 1)
	assert_eq(broke[0]["people"], {"b": "left_them", "a": "was_left"})
	assert_eq(int(broke[0]["size"]), 2, "quietly")


func test_a_couple_marries_and_the_hall_is_glad() -> void:
	var sim := _three({}, {"compatibility": {"b": 100}})
	H.end_days(sim, 2)
	assert_eq(_romance(sim, "a", "b"), "couple")
	H.end_days_until(sim, 8)
	assert_eq(_romance(sim, "a", "b"), "married")
	assert_eq(str(sim.relations.pair_of("a", "b")["mode"]), "together")
	var married := _events(sim, "married")
	assert_eq(married.size(), 1)
	assert_eq(married[0]["people"], {"a": "spouse", "b": "spouse", "c": "in_hall"})
	assert_eq(int(married[0]["size"]), 4)
	assert_true(sim.knowledge.knows_event(int(married[0]["id"])), "the clerk knows")
	var weddings := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "wedding")
	assert_eq(weddings.size(), 1)
	assert_eq(weddings[0]["names"], ["Adventurer a", "Adventurer b"])
	assert_eq(weddings[0]["mode"], "together")
	assert_eq(DeskVisits.would_ask_with(sim, sim.find_adventurer("a")), "b", "a together couple ask to go out together")
	sim.talk("a")
	sim.find_adventurer("a").trust = 60
	var said: Array = (sim.ask("adventurer:a", "person:b", "warm")["conversation"]["transcript"] as Array).map(
		func(l: Dictionary) -> String: return str(l["text"]))
	assert_true(said.any(func(t: String) -> bool: return t.contains("married")), "asked, they say so: %s" % str(said))
	# The wedding itself, on its own: everyone in the hall who likes either is glad.
	var day := _three({"romance.approach_percent": 0})
	day.relations.pair_of("a", "b")["romance"] = "couple"
	var guest := day.find_adventurer("c")
	var c_morale := guest.morale
	Romance.marry(day, day.find_adventurer("a"), day.find_adventurer("b"))
	assert_eq(guest.morale, c_morale + 3, "romance.wedding_morale")
	assert_eq(_events(day, "married")[0]["people"]["c"], "in_hall")


func test_a_never_split_couple_go_together_or_not_at_all() -> void:
	var sim := _three({}, {"compatibility": {"b": 100}, "temperament": {"sociability": 60, "courage": 70, "empathy": 80}}, {}, {}, 1)
	H.end_days_until(sim, 8)
	assert_eq(str(sim.relations.pair_of("a", "b")["mode"]), "never_split")
	var result := H.send(sim, "q1", ["a"])
	assert_false(result["ok"])
	assert_eq(result["reason"], "never_split")
	assert_eq(result["person"], "b")
	assert_true(str(result["error"]).contains("Adventurer"), str(result["error"]))
	sim.find_adventurer("b").injure(Adventurer.Condition.HURT, sim.tuning, "", 0, sim.knowledge)
	assert_false(H.send(sim, "q1", ["a"])["ok"], "an answer holds for the day (DSP-8)")
	sim.end_day()
	assert_true(H.send(sim, "q1", ["a"])["ok"], "unless the spouse is hurt")


func test_one_retires_to_keep_house_and_comes_back_if_widowed() -> void:
	var sim := _three({}, {"compatibility": {"b": 100}, "true_rank": "C", "claimed_rank": "C"},
		{"temperament": {"sociability": 60, "courage": 50, "ambition": 30}}, {}, 2)
	H.end_days_until(sim, 8)
	assert_eq(str(sim.relations.pair_of("a", "b")["mode"]), "one_retires")
	var b := sim.find_adventurer("b")
	assert_true(b.retired)
	assert_false(b.on_roster)
	assert_false(b.is_gone())
	var retired := _events(sim, "retired")
	assert_eq(retired.size(), 1)
	assert_eq(retired[0]["people"], {"b": "retired", "a": "spouse"})
	assert_true(sim.knowledge.knows_event(int(retired[0]["id"])))
	var notices := sim.take_notices()
	var wedding: Dictionary = notices.filter(func(n: Dictionary) -> bool: return n["type"] == "wedding")[0]
	assert_eq(wedding["retires"], "Adventurer b")
	assert_eq(sim.week_summary(1)["departures"], 1, "counted as leaving the roster")
	assert_true((sim.view()["hall"] as Array).any(func(r: Dictionary) -> bool: return r["id"] == "b" and r["retired"]), "still about the hall")
	assert_true(sim.hall_tables.any(func(t: Array) -> bool: return t.has("b")), "and still sits")
	assert_true(sim.find_adventurer("a").loyalty >= 50, "no loss of loyalty")
	_kill(sim, "a", "c")
	assert_true(b.on_roster, "widowed, she comes back to the roster")
	assert_false(b.retired)
	assert_eq(_romance(sim, "a", "b"), "")
	assert_true(sim.take_notices().any(func(n: Dictionary) -> bool: return n["type"] == "rejoined"))


func test_a_break_up_costs_both_and_a_bitter_one_leaves_a_grudge() -> void:
	var sim := _three({"romance.breakup_percent": 100})
	H.end_days_until(sim, 7)
	assert_eq(_romance(sim, "a", "b"), "couple")
	var before_a := _liking(sim, "a", "b")
	var before_b := _liking(sim, "b", "a")
	sim.end_day()
	assert_eq(_romance(sim, "a", "b"), "")
	# The next morning's exchange between them has moved liking too.
	var morning: Dictionary = sim.hall_exchanges.filter(func(e: Dictionary) -> bool: return e["a"] == "a" and e["b"] == "b")[0]
	assert_eq(_liking(sim, "a", "b"), before_a - 30 + int(morning["changes"]["a"].get("liking", 0)), "romance.breakup_liking")
	assert_eq(_liking(sim, "b", "a"), before_b - 30 + int(morning["changes"]["b"].get("liking", 0)))
	var broke := _events(sim, "broke_up")
	assert_eq(broke.size(), 1)
	assert_eq(int(broke[0]["size"]), 4)
	assert_eq(broke[0]["facts"]["was"], "couple")
	var memory: Dictionary = sim.find_adventurer("b").memories.filter(func(m: Dictionary) -> bool: return int(m["event"]) == int(broke[0]["id"]))[0]
	assert_eq(int(memory["floor"]), 25, "memory.floor.broke_up")
	assert_true(Relations.can_be_drawn(sim.find_adventurer("a"), sim.find_adventurer("b"), sim.relations, sim.tuning), "free again")

	var bitter := _three({"romance.breakup_percent": 100}, {"compatibility": {"b": 10}})
	H.end_days_until(bitter, 8)
	assert_true(_liking(bitter, "a", "b") <= -60 and _liking(bitter, "b", "a") <= -60, "under relations.grudge_at by the hysteresis")
	assert_eq(bitter.relations.kind_of("a", "b"), "feud")


func test_strains_raise_the_chance_of_a_break_up() -> void:
	var sim := _three({"romance.breakup_percent": 10, "romance.breakup_stress_percent": 5})
	H.end_days_until(sim, 4)
	var a := sim.find_adventurer("a")
	var b := sim.find_adventurer("b")
	assert_eq(Romance.breakup_percent(sim, a, b), 10, "compatibility 50: 10 x (100 - 50) / 50")
	sim._write_event("hall_exchange", 2, {"a": "arguer", "b": "arguer"}, {"interaction": "argument"}, [], "", false)
	assert_eq(Array(Romance.strains(sim, a, b)), ["argument"])
	assert_eq(Romance.breakup_percent(sim, a, b), 15)
	sim.relations.pair_of("a", "b")["romance"] = "married"
	assert_eq(Romance.breakup_percent(sim, a, b), 4, "a marriage, at romance.married_breakup_percent of that")


func test_grief_stops_work_and_may_end_a_career() -> void:
	var sim := _three({"grief.leave_percent": 100}, {}, {}, {"drawn_to_person": {}}, 2)
	H.end_days(sim, 2)
	assert_eq(_romance(sim, "a", "b"), "couple")
	_kill(sim, "a", "c")
	var day := sim.calendar.day
	var b := sim.find_adventurer("b")
	var c := sim.find_adventurer("c")
	assert_true(Grief.is_grieving(c, day), "a friend (liking grief.friend_at or more)")
	assert_eq(c.grieving_until, day + 7)
	assert_false(c.grieving_bereaved)
	assert_true(Grief.is_grieving(b, day))
	assert_eq(b.grieving_until, day + 14, "doubled for a partner")
	assert_true(b.grieving_bereaved)
	assert_eq(_romance(sim, "a", "b"), "", "a death ends it")
	var quest: Quest = sim.quests["q1"]
	var refusal := sim._refusal(c, quest, [c])
	assert_eq(refusal.get("reason", ""), "grieving")
	assert_eq(refusal.get("person", ""), "a")
	assert_true(str(refusal.get("line", "")).contains("Not yet") or str(refusal.get("line", "")).contains("few days"), str(refusal))
	assert_true(HallLife.needs_comfort(sim, c), "comforted first in the hall")
	H.end_days_until(sim, 14)
	assert_false(b.on_roster, "b, who lost a partner, has gone")
	assert_true(c.on_roster, "a friend grieves and stays")
	var left := sim.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(left.size(), 1)
	assert_eq(left[0]["reason"], "grief")
	assert_eq(left[0]["follows"], "Adventurer a")
	H.end_days_until(sim, day + 7)
	assert_false(Grief.is_grieving(c, sim.calendar.day), "a week, and c is back at work")
	assert_eq(sim._refusal(c, quest, [c]), {})


func test_someone_marked_dead_who_walks_back_in_is_grieved_no_more() -> void:
	var sim := _three({"romance.approach_percent": 0})
	var c := sim.find_adventurer("c")
	c.grieving_until = sim.calendar.day + 7
	c.grieving_for = "a"
	c.grieving_bereaved = true
	Grief.ended_for(sim, ["a"])
	assert_false(Grief.is_grieving(c, sim.calendar.day))
	assert_false(c.grieving_bereaved)


func test_people_leave_together() -> void:
	# A spouse follows whatever they feel; here a's loyalty runs out the week they marry.
	var spouses := _three({"loyalty.leave_at": 15}, {"compatibility": {"b": 100}, "loyalty": 10})
	H.end_days_until(spouses, 8)
	assert_false(spouses.find_adventurer("a").on_roster)
	assert_false(spouses.find_adventurer("b").on_roster, "b follows a the same week")
	var notices := spouses.take_notices().filter(func(n: Dictionary) -> bool: return n["type"] == "departure")
	assert_eq(notices.size(), 2)
	assert_eq(notices[1]["reason"], "follows")
	assert_eq(notices[1]["follows"], "Adventurer a")
	assert_eq(_romance(spouses, "a", "b"), "", "and the pair is cleared")
	# A partner follows only when fond enough (leave.follow_liking_at).
	var fond := _three({"loyalty.leave_at": 15, "romance.proposal_percent": 0}, {"loyalty": 10}, {"chemistry": {"a": 7, "c": 5}})
	H.end_days_until(fond, 8)
	assert_eq(_events(fond, "married").size(), 0)
	assert_false(fond.find_adventurer("b").on_roster, "a partner liked 60 or more is followed")
	var cool := _three({"loyalty.leave_at": 15, "romance.approach_percent": 0}, {"loyalty": 10}, {"chemistry": {"a": 3, "c": 5}})
	cool.relations.pair_of("a", "b")["romance"] = "couple"
	H.end_days_until(cool, 8)
	assert_false(cool.find_adventurer("a").on_roster)
	assert_true(cool.find_adventurer("b").on_roster, "liked less, a partner is let go")
	assert_eq(_romance(cool, "a", "b"), "", "and the pair is cleared all the same")
	# Kin too.
	var kin := H.quiet_sim({}, [
		H.adventurer("a", "Fighter", "D", {"kin": ["b"], "loyalty": 10, "chemistry": {"b": 7}}),
		H.adventurer("b", "Cleric", "D", {"kin": ["a"], "chemistry": {"a": 7}}),
	], {"loyalty.leave_at": 15})
	H.end_days_until(kin, 8)
	assert_false(kin.find_adventurer("b").on_roster, "kin liked 60 or more follow")


func test_the_desk_feels_couples_and_grudges() -> void:
	var sim := H.with_reactions(_three({"romance.approach_percent": 0}, {}, {}, {}, 2))
	sim.relations.pair_of("a", "b")["romance"] = "couple"
	var a := sim.find_adventurer("a")
	var morale := a.morale
	H.force_margin(sim, "q1", ["a", "b"], 20)
	assert_true(H.send(sim, "q1", ["a", "b"])["ok"])
	assert_eq(a.morale, morale + 2, "sent_with_dear")
	var apart := H.with_reactions(_three({"romance.approach_percent": 0}, {}, {}, {}, 1))
	apart.relations.pair_of("a", "b")["romance"] = "couple"
	a = apart.find_adventurer("a")
	morale = a.morale
	var trust := a.trust
	H.force_margin(apart, "q1", ["a"], 20)
	assert_true(H.send(apart, "q1", ["a"])["ok"])
	assert_eq(a.morale, morale - 2, "split_up")
	assert_eq(a.trust, trust - 1)
	var grudge := _three({"romance.approach_percent": 0}, {}, {}, {}, 2)
	grudge.find_adventurer("a").relations["c"]["liking"] = -60
	var result := H.send(grudge, "q1", ["a", "c"])
	assert_false(result["ok"])
	assert_eq(result["reason"], "grudge")
	assert_eq(result["person"], "c")
	assert_true(str(result["error"]).contains("Not with Adventurer") or str(result["error"]).contains("count me out"), str(result["error"]))


func test_a_romance_replays_the_same() -> void:
	var first := _three({"romance.breakup_percent": 50})
	H.end_days_until(first, 16)
	assert_true(_events(first, "courting").size() >= 1)
	var replay := Simulation.new(first.data, first.rng_seed)
	for action: Dictionary in first.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(first.snapshot()))
	assert_eq(replay.events.events.size(), first.events.events.size())
