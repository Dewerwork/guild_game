extends GutTest
## What people believe about events they were not at, or were told
## differently (architecture 2.4): the store itself, the one check that
## keeps hard facts from drifting, and what the game already records in it,
## which is hall news and what a party shades at its debrief.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")


func _event(id: int, type: String, people: Dictionary, facts: Dictionary = {}) -> Dictionary:
	return {"id": id, "day": 1, "type": type, "people": people, "facts": facts, "quest": "", "witnesses": []}


func test_a_belief_is_kept_and_found_by_who_holds_it_and_what_it_is_about() -> void:
	var beliefs := Beliefs.new()
	var left := _event(4, "left_guild", {"a1": "left", "a2": "in_hall"}, {"reason": "pay"})
	assert_true(beliefs.add("a2", left, "hearsay", "", 3))
	assert_true(beliefs.add("a3", left, "told", "a2", 5, {"reason": "a quarrel"}, {"reason": "pay"}))
	assert_eq(beliefs.of("a2").size(), 1)
	assert_eq(beliefs.about(4).size(), 2)
	assert_true(beliefs.knows("a3", 4))
	assert_false(beliefs.knows("a1", 4), "the one who left needs no belief: they were there")
	assert_false(beliefs.knows("a3", 5))
	var told: Dictionary = beliefs.of("a3")[0]
	assert_eq([told["how"], told["from"], told["day"]], ["told", "a2", 5])
	assert_eq(told["changes"], {"reason": "a quarrel"})
	assert_eq(told["truth"], {"reason": "pay"}, "the truth is kept beside what was told")
	assert_true(beliefs.of("nobody").is_empty())


func test_a_hard_fact_cannot_be_believed_otherwise() -> void:
	var beliefs := Beliefs.new()
	var promise := _event(2, "promise_made", {"a1": "promised", "clerk": "promised_them"}, {"until": 40})
	assert_false(beliefs.add("a2", promise, "told", "a1", 3, {"until": 60}))
	assert_push_error("until is a hard fact of a promise_made")
	assert_true(beliefs.rows.is_empty(), "nothing is kept of it")
	assert_true(beliefs.add("a2", promise, "told", "a1", 3, {"size": 4}), "how big it was is always soft")
	assert_false(beliefs.add("a2", promise, "dreamt", "", 3))
	assert_push_error("Nobody comes to believe something by")


func test_being_told_the_same_twice_is_one_belief() -> void:
	var beliefs := Beliefs.new()
	var left := _event(4, "left_guild", {"a1": "left"}, {"reason": "pay"})
	assert_true(beliefs.add_once("clerk", left, "told", "a2", 3, {"reason": "a quarrel"}, {"reason": "pay"}))
	assert_false(beliefs.add_once("clerk", left, "told", "a2", 4, {"reason": "a quarrel"}, {"reason": "pay"}))
	assert_true(beliefs.add_once("clerk", left, "told", "a3", 4, {"reason": "a quarrel"}, {"reason": "pay"}), "from someone else")
	assert_eq(beliefs.rows.size(), 2)


func test_something_that_never_happened_is_kept_apart_from_the_journal_with_its_truth() -> void:
	var beliefs := Beliefs.new()
	var lie := beliefs.add_unreal(6, "hurt", {"a1": "hurt"}, {"condition": "Badly hurt"}, 12)
	var made_up := beliefs.add_unreal(7, "left_guild", {"a2": "left"}, {})
	assert_true(Beliefs.is_unreal(int(lie["id"])))
	assert_false(Beliefs.is_unreal(12))
	assert_eq(beliefs.unreal_event(int(lie["id"])), lie)
	assert_eq(beliefs.truth_of(int(lie["id"])), 12, "the true event it stands in for")
	assert_eq(beliefs.truth_of(int(made_up["id"])), 0, "made up whole")
	assert_true(beliefs.unreal_event(12).is_empty())
	assert_true(beliefs.add("a3", lie, "told", "a1", 6))
	assert_true(beliefs.knows("a3", int(lie["id"])))


func test_beliefs_survive_a_save_and_a_load() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var left := _event(4, "left_guild", {"a1": "left"}, {"reason": "pay"})
	sim.beliefs.add("a2", left, "told", "a3", 2, {"reason": "a quarrel"}, {"reason": "pay"})
	var lie := sim.beliefs.add_unreal(2, "hurt", {"a1": "hurt"}, {}, 4)
	var loaded := Simulation.from_save(H.content_data(), sim.snapshot())
	assert_eq(loaded.beliefs.rows, sim.beliefs.rows)
	assert_eq(loaded.beliefs.of("a2"), sim.beliefs.of("a2"), "and the indexes are built again")
	assert_eq(loaded.beliefs.about(4).size(), 1)
	assert_eq(loaded.beliefs.unreal_event(int(lie["id"])), lie)


## Every belief the game records in a campaign is checked against the truth
## it names. Under the dispatch puzzle the random player's parties mostly
## come home clean, and in these campaigns nobody shades a debrief, so the
## first campaign is also played with the puzzle off, where some do.
func test_what_a_campaign_records_agrees_with_the_truth() -> void:
	var counts := {"hearsay": 0, "told": 0, "gossip": 0, "lie": 0}
	var told_facts := {}
	var old_rules := Golden.SETTINGS.duplicate()
	old_rules["resolution.puzzle"] = false
	var plays: Array[Simulation] = []
	for campaign: Dictionary in Golden.CAMPAIGNS:
		plays.append(Golden.play(campaign))
	plays.append(Golden.play(Golden.CAMPAIGNS[0], H.content_data(old_rules)))
	for sim: Simulation in plays:
		for row: Dictionary in sim.beliefs.rows:
			var event := Gossip.event_of(sim, int(row["event"]))
			assert_false(event.is_empty(), "a belief is about an event in the Journal, or one the clerk made up")
			if event.has("lie_by"):
				_check_lie(sim, row, event)
				counts[row["how"]] = int(counts[row["how"]]) + 1
				continue
			if Beliefs.is_unreal(int(row["event"])):
				assert_eq(row["how"], "gossip", "something made up only travels as gossip")
				# From there it travels and drifts like any other rumour, in its
				# soft facts only (gossip-lies-standing.md 2.3), as checked below.
			var type := str(event["type"])
			counts[row["how"]] = int(counts[row["how"]]) + 1
			assert_gte(int(row["day"]), int(event["day"]), "nobody knows of it before it happens")
			if row["how"] == "hearsay":
				assert_eq(str(event["people"].get(row["knower"], "")), "in_hall", "hall news reaches those in the hall")
				assert_eq(row["changes"], {}, "and it reaches them as it was")
				continue
			if row["how"] == "gossip":
				# Checked in full by test_golden_campaigns.gd: here, only that
				# what drifted is soft and has its truth beside it.
				assert_eq((row["changes"] as Dictionary).keys(), (row["truth"] as Dictionary).keys())
				for fact: String in row["changes"]:
					assert_true(EventLog.is_soft(type, fact), "%s is soft" % fact)
				continue
			if str(row["from"]) == EventLog.CLERK:
				_check_desk(sim, row, type)
				counts["desk"] = int(counts.get("desk", 0)) + 1
				continue
			assert_eq(str(row["knower"]), EventLog.CLERK)
			assert_eq(type, "quest_returned")
			assert_true((event["people"] as Dictionary).has(row["from"]), "told by someone who came back")
			assert_false((row["changes"] as Dictionary).is_empty())
			assert_eq((row["changes"] as Dictionary).keys(), (row["truth"] as Dictionary).keys())
			for fact: String in row["changes"]:
				told_facts[fact] = true
				assert_true(EventLog.is_soft(type, fact), "%s is soft" % fact)
				assert_ne(row["changes"][fact], row["truth"][fact], "what was told is not how it was")
		# Everyone told of hall news has their belief, once.
		for event: Dictionary in sim.events.events:
			for id: Variant in event["people"]:
				if str(event["people"][id]) == "in_hall":
					assert_true(sim.beliefs.knows(str(id), int(event["id"])))
	assert_gt(int(counts["hearsay"]), 0, "the campaigns have hall news")
	assert_gt(int(counts["lie"]), 0, "and a lie")
	assert_gt(int(counts.get("desk", 0)), 0, "and a death told at the desk")


## Told at the desk after a death (KinVisits.hear): someone from the town,
## told of a died or marked_dead in the clerk's version, with the blame left
## out where the clerk softened it.
func _check_desk(sim: Simulation, row: Dictionary, type: String) -> void:
	assert_true(sim.town.has(str(row["knower"])), "the desk tells someone from the town")
	assert_has(["died", "marked_dead"], type, "of a death")
	assert_has(["told", "lie"], str(row["how"]))
	assert_eq((row["changes"] as Dictionary).keys(), (row["truth"] as Dictionary).keys())
	for fact: String in row["changes"]:
		assert_true(EventLog.is_soft(type, fact), "%s is soft" % fact)
	if row["how"] == "lie" and (row["changes"] as Dictionary).has(KinVisits.BLAME):
		assert_eq(str(row["changes"][KinVisits.BLAME]), "", "softened, nobody is blamed")
		assert_ne(str(row["truth"][KinVisits.BLAME]), "", "where somebody was")


## A lie (Honesty.keep_lie) as the liar holds it, or as whoever they told it
## to: standing for something they were in, changing only its soft facts or
## denying it, and kept as told.
func _check_lie(sim: Simulation, row: Dictionary, lie: Dictionary) -> void:
	var liar := str(lie["lie_by"])
	if row["how"] == "lie":
		assert_eq(str(row["knower"]), liar, "only the liar holds a lie as their own")
	else:
		assert_eq(str(row["how"]), "told")
		assert_eq(str(row["from"]), liar, "a lie is had from the liar")
	assert_eq(row["changes"], {}, "a lie is kept as told, on its event")
	var truth := sim.events.find(int(lie["stands_for"]))
	assert_false(truth.is_empty(), "a lie stands for something that happened")
	assert_true((truth["people"] as Dictionary).has(liar), "that the liar was in")
	if str(lie["type"]) != Honesty.DENIAL:
		assert_eq(str(lie["type"]), str(truth["type"]))
		for fact: Variant in lie["said"]:
			assert_true(EventLog.is_soft(str(lie["type"]), str(fact)), "a lie changes only soft facts: %s" % fact)


const LIARS := {"temperament.honest_at": 50}


## Sends the party on q1, brings it back, and stamps its debrief.
func _debriefed(sim: Simulation, member_ids: Array) -> int:
	var party_id := H.post_and_dispatch(sim, member_ids, 20, [])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"], "the debrief is stamped")
	return party_id


func _told(sim: Simulation) -> Array[Dictionary]:
	return sim.beliefs.of(EventLog.CLERK)


## What the clerk was told that was not how it was: each a lie, kept as the
## teller's own story of the return standing for the truth (Honesty.keep_lie),
## with the truth of what it says on the clerk's row.
func _lies(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in _told(sim):
		var told := sim.beliefs.unreal_event(int(row["event"]))
		if row["how"] == "told" and told.has("lie_by"):
			out.append({"from": str(row["from"]), "told": told, "truth": row["truth"]})
	return out


func test_a_shaded_account_of_how_someone_did_is_the_clerks_belief_with_the_truth_beside_it() -> void:
	var sim := H.quiet_sim({}, [
		H.adventurer("a1", "Cleric", "D", {"temperament": {"honesty": 20, "sociability": 90}, "chemistry": {"a2": 5}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"honesty": 20}, "chemistry": {"a1": -5}})], LIARS)
	var party_id := _debriefed(sim, ["a1", "a2"])
	var party := sim.find_party(party_id)
	assert_true(_told(sim).is_empty(), "nothing is believed until it is told")
	H.ask(sim, party_id, ["ask_member_1", "ask_member_2"])
	var back := JournalLookups.return_of(sim, "q1")
	var seen := 0
	for lie: Dictionary in _lies(sim):
		var told: Dictionary = lie["told"]
		assert_eq([told["stands_for"], told["lie_by"]], [int(back["id"]), lie["from"]], "the teller's story of the return")
		assert_eq(sim.beliefs.latest(lie["from"], int(told["id"]))["how"], "lie", "which the teller keeps as their own")
		for subject: String in told["said_parts"]["member_bands"]:
			seen += 1
			assert_eq(told["facts"]["member_bands"][subject], party.said_bands[subject], "what was said")
			assert_eq(lie["truth"]["member_bands"][subject], party.member_bands[subject], "how it was")
			assert_ne(party.said_bands[subject], party.member_bands[subject])
	var shaded := 0
	for subject: String in party.said_bands:
		shaded += 1 if party.said_bands[subject] != party.member_bands[subject] else 0
	assert_eq(seen, shaded, "one lie told for each account that was not how it was")
	assert_gt(seen, 0)


func test_an_honest_account_leaves_no_belief() -> void:
	var sim := H.quiet_sim({"hidden_hazards": ["arcane"]}, [
		H.adventurer("a1", "Cleric", "D", {"temperament": {"honesty": 90, "sociability": 90}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"honesty": 90}})], LIARS)
	var party_id := _debriefed(sim, ["a1", "a2"])
	H.ask(sim, party_id, ["ask_member_1", "ask_member_2", "ask_hazards"])
	assert_true(_told(sim).is_empty(), "the clerk was told how it was")


func test_a_hazard_left_out_is_the_clerks_belief_that_there_was_none() -> void:
	var sim := H.quiet_sim({"hidden_hazards": ["arcane"]},
		[H.adventurer("a1", "Cleric", "D", {"temperament": {"honesty": 20}})], LIARS)
	var party_id := _debriefed(sim, ["a1"])
	H.ask(sim, party_id, ["ask_hazards"])
	var lies := _lies(sim).filter(func(lie: Dictionary) -> bool: return (lie["told"]["said"] as Array).has("hazards"))
	assert_eq(lies.size(), 1)
	assert_eq([lies[0]["from"], lies[0]["told"]["facts"]["hazards"], lies[0]["truth"]["hazards"]], ["a1", [], ["arcane"]])
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_eq(loaded.beliefs.of(EventLog.CLERK), _told(sim), "and it is saved")
	assert_eq(loaded.beliefs.unreal, sim.beliefs.unreal)


func test_worn_loot_called_sound_is_the_clerks_belief_once_told() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D", {"temperament": {"honesty": 20}})], LIARS)
	var party_id := _debriefed(sim, ["a1"])
	var party := sim.find_party(party_id)
	assert_false(party.loot.is_empty(), "the party brought something home")
	party.loot_wear.assign(party.loot.map(func(_piece: Variant) -> String: return "worn"))
	party.loot_said = DebriefTalk.claimed_wear(party.loot_wear, sim.find_adventurer("a1"), sim.tuning)
	sim.changed()
	H.ask(sim, party_id, ["ask_loot"])
	assert_true(party.loot_told)
	var lies := _lies(sim).filter(func(lie: Dictionary) -> bool: return (lie["told"]["said"] as Array).has("loot_wear"))
	assert_eq(lies.size(), 1)
	assert_eq(lies[0]["told"]["facts"]["loot_wear"], party.loot_said)
	assert_eq(lies[0]["truth"]["loot_wear"], party.loot_wear)
	assert_eq(lies[0]["from"], party.seller_id)


func test_a_chain_follows_what_each_teller_held_when_they_told_it_not_what_came_back_later() -> void:
	var beliefs := Beliefs.new()
	var made := beliefs.add_unreal(29, "left_guild", {"a1": "left"}, {"reason": "pay"})
	var id := int(made["id"])
	assert_true(beliefs.tell(EventLog.CLERK, "a2", made, 29))
	assert_true(beliefs.tell("a2", "a3", made, 29))
	assert_true(beliefs.tell("a3", EventLog.CLERK, made, 29), "the clerk's own story, back the same day")
	assert_true(beliefs.tell("a2", "a4", made, 30))
	assert_eq(beliefs.chain("a3", id), ["a2", EventLog.CLERK] as Array[String], "back to the clerk, who made it up")
	assert_eq(beliefs.chain("a4", id), ["a2", EventLog.CLERK] as Array[String])
	assert_eq(beliefs.chain(EventLog.CLERK, id), ["a3", "a2", EventLog.CLERK] as Array[String],
		"the clerk heard it back from someone who had it from the clerk")
	assert_eq(beliefs.chain("a3", id, 1), ["a2"] as Array[String], "at most one teller back")
