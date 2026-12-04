extends GutTest
## The debrief as a conversation: the gist first, then what the clerk asks.

const H := preload("res://tests/helpers.gd")

const LIARS := {"temperament.honest_at": 50}


## Sends the party on q1, brings it back, and stamps its debrief. Returns the party id.
func _debriefed(sim: Simulation, member_ids: Array, margin: int = 20, kit: Array = []) -> int:
	var party_id := H.post_and_dispatch(sim, member_ids, margin, kit)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"], "the debrief is stamped")
	return party_id


func _sheet(sim: Simulation, party_id: int) -> Dictionary:
	return sim.conversation_view(Simulation.debrief_key(party_id))["sheet"]


func _offered(sim: Simulation, party_id: int) -> Array:
	return sim.conversation_view(Simulation.debrief_key(party_id))["choices"].map(
		func(choice: Dictionary) -> String: return str(choice["id"]))


func _who(id: String, fields: Dictionary = {}) -> Dictionary:
	return H.adventurer(id, "Cleric", "D", fields)


func test_the_gist_leaves_out_what_nobody_asked() -> void:
	var sim := H.quiet_sim({"claimed_rank": "E", "true_rank": "D", "hidden_hazards": ["beasts"]}, [_who("a1")])
	var draught := H.stored_uid(sim, "healing_draught")
	var party_id := _debriefed(sim, ["a1"], 20, [draught])
	var gist := H.said(sim, party_id)
	assert_string_contains(gist, "done", "they say how it went")
	assert_string_contains(gist, "The client paid", "and what it paid")
	assert_false(gist.contains("rank job"), "but not the rank")
	assert_false(gist.contains("Nobody warned us"), "nor the hazard")
	assert_false(gist.contains("draught"), "nor the kit")
	var sheet := _sheet(sim, party_id)
	for key: String in ["true_rank", "true_party_size", "hidden_hazards"]:
		assert_false(sheet.has(key), "no %s on the sheet yet" % key)
	assert_eq(_offered(sim, party_id), ["about_job", "about_party", "about_loot", "goodbye"])


func test_each_fact_reaches_the_sheet_and_the_board_only_once_told() -> void:
	var sim := H.quiet_sim({"claimed_rank": "E", "true_rank": "D", "hidden_hazards": ["beasts"], "party_size": 2},
		[_who("a1")])
	var party_id := _debriefed(sim, ["a1"], -10)
	var slip: Dictionary = sim.view()["board"][0]
	assert_false(slip.has("true_rank"))
	H.ask(sim, party_id, ["ask_rank"])
	assert_eq(_sheet(sim, party_id)["true_rank"], "D")
	slip = sim.view()["board"][0]
	assert_eq(slip["true_rank"], "D", "the board learns the rank")
	assert_false(slip.has("true_party_size"), "and nothing else yet")
	H.ask(sim, party_id, ["ask_hands"])
	assert_eq(sim.view()["board"][0]["true_party_size"], 2)
	assert_false(sim.view()["board"][0].has("hidden_hazards"))
	H.ask(sim, party_id, ["ask_hazards"])
	assert_eq(sim.view()["board"][0]["hidden_hazards"], ["Beasts"])
	assert_eq(_sheet(sim, party_id)["notes"].size(), 3, "rank, hands and hazard are noted")


func test_the_most_honest_survivor_owns_up_to_a_hidden_hazard() -> void:
	var sim := H.quiet_sim({"hidden_hazards": ["arcane"]}, [
		_who("a1", {"temperament": {"honesty": 20, "sociability": 90}}),
		_who("a2", {"temperament": {"honesty": 80}})], LIARS)
	var party_id := _debriefed(sim, ["a1", "a2"])
	H.ask(sim, party_id, ["ask_hazards"])
	var lines: Array = sim.conversation_view(Simulation.debrief_key(party_id))["transcript"]
	assert_eq(lines[lines.size() - 1]["name"], "Adventurer a2", "the honest one answers")
	assert_string_contains(H.said(sim, party_id), "magic")
	assert_true((sim.quests["q1"] as Quest).hazards_reported)


func test_a_liar_keeps_quiet_and_a_poor_liar_cannot_meet_your_eye() -> void:
	var poor := H.quiet_sim({"hidden_hazards": ["arcane"]},
		[_who("a1", {"temperament": {"honesty": 20}, "field_skills": {"deception": 0}})], LIARS)
	var smooth := H.quiet_sim({"hidden_hazards": ["arcane"]},
		[_who("a1", {"temperament": {"honesty": 20}, "field_skills": {"deception": 3}})], LIARS)
	for sim: Simulation in [poor, smooth]:
		var party_id := _debriefed(sim, ["a1"])
		H.ask(sim, party_id, ["ask_hazards"])
		assert_false(H.said(sim, party_id).contains("magic"))
		assert_false((sim.quests["q1"] as Quest).hazards_reported)
		assert_eq(_sheet(sim, party_id)["hidden_hazards"], [], "asked, and told nothing")
	assert_string_contains(H.said(poor, 1), "doesn't quite meet your eye")
	assert_false(H.said(smooth, 1).contains("meet your eye"), "a practised liar gives nothing away")


func test_what_they_say_of_each_other_follows_how_they_feel() -> void:
	var sim := H.quiet_sim({}, [
		_who("a1", {"temperament": {"honesty": 20, "sociability": 90}, "chemistry": {"a2": 5}}),
		_who("a2", {"temperament": {"honesty": 20}, "chemistry": {"a1": -5}})], LIARS)
	var party_id := _debriefed(sim, ["a1", "a2"])
	var party := sim.find_party(party_id)
	H.ask(sim, party_id, ["ask_member_1", "ask_member_2"])
	var bands := DebriefTalk.BANDS
	var a1_true := bands.find(str(party.member_bands["a1"]))
	var a2_true := bands.find(str(party.member_bands["a2"]))
	assert_eq(party.said_bands["a2"], bands[mini(a2_true + 1, 3)], "a friend talks them up")
	assert_eq(party.said_bands["a1"], bands[maxi(a1_true - 1, 0)], "a grudge talks them down")
	var members: Array = _sheet(sim, party_id)["members"]
	assert_eq(members[1]["said"], party.said_bands["a2"], "what was said goes on the sheet")


func test_an_honest_teller_says_it_as_it_was_and_speaks_of_the_file() -> void:
	var sim := H.quiet_sim({}, [
		_who("a1", {"temperament": {"sociability": 90}}),
		H.adventurer("a2", "Cleric", "E", {"claimed_rank": "D"})])
	var party_id := _debriefed(sim, ["a1", "a2"])
	var party := sim.find_party(party_id)
	H.ask(sim, party_id, ["ask_member_2"])
	assert_eq(party.said_bands["a2"], party.member_bands["a2"])
	assert_eq(party.file_gaps["a2"], "below", "filed at the D they claimed")
	assert_string_contains(H.said(sim, party_id), "the rank on file flatters Adventurer")


func test_someone_asked_about_themselves_speaks_up_for_themselves() -> void:
	var sim := H.quiet_sim({}, [_who("a1", {"temperament": {"honesty": 20}})], LIARS)
	var party_id := _debriefed(sim, ["a1"])
	var party := sim.find_party(party_id)
	assert_true(_offered(sim, party_id).has("about_party"))
	H.ask(sim, party_id, ["ask_self"])
	var truth := DebriefTalk.BANDS.find(str(party.member_bands["a1"]))
	assert_eq(party.said_bands["a1"], DebriefTalk.BANDS[mini(truth + 1, 3)])
	assert_false(H.ask(sim, party_id, ["ask_member_1"])["ok"], "a party of one is asked about themselves")


func test_how_they_got_on_and_a_liar_keeps_quarrels_in_the_family() -> void:
	var friends := H.quiet_sim({}, [_who("a1", {"chemistry": {"a2": 5}}), _who("a2", {"chemistry": {"a1": 5}})])
	var party_id := _debriefed(friends, ["a1", "a2"])
	H.ask(friends, party_id, ["ask_get_on"])
	assert_string_contains(H.said(friends, party_id), "like a house on fire")
	var feuding := [_who("a1", {"chemistry": {"a2": -5}, "temperament": {"sociability": 90}}),
		_who("a2", {"chemistry": {"a1": -5}})]
	var honest := H.quiet_sim({}, feuding)
	H.ask(honest, _debriefed(honest, ["a1", "a2"]), ["ask_get_on"])
	assert_string_contains(H.said(honest, 1), "at each other's throats")
	var feuding_liars := [_who("a1", {"chemistry": {"a2": -5}, "temperament": {"sociability": 90, "honesty": 20}}),
		_who("a2", {"chemistry": {"a1": -5}})]
	var quiet := H.quiet_sim({}, feuding_liars, LIARS)
	H.ask(quiet, _debriefed(quiet, ["a1", "a2"]), ["ask_get_on"])
	assert_false(H.said(quiet, 1).contains("throats"))
	assert_string_contains(H.said(quiet, 1), "Nobody fell out")


func test_each_says_how_they_are_holding_up_in_their_own_words() -> void:
	var sim := H.quiet_sim({}, [_who("a1", {"morale": 10}), _who("a2", {"morale": 10, "masks_morale": true})])
	sim.data.default_voice = GameData.read_json("res://data/adventurers.json")["default_voice"]
	var party_id := _debriefed(sim, ["a1", "a2"], 45)
	H.ask(sim, party_id, ["ask_spirits"])
	var lines: Array = sim.conversation_view(Simulation.debrief_key(party_id))["transcript"]
	var low: Array = sim.data.default_voice["keeping_low"]
	var well: Array = sim.data.default_voice["keeping"]
	var a1_line: Dictionary = lines[lines.size() - 2]
	var a2_line: Dictionary = lines[lines.size() - 1]
	assert_eq(a1_line["name"], "Adventurer a1")
	assert_true(low.has(a1_line["text"]), "low spirits show")
	assert_true(well.has(a2_line["text"]), "unless they hide them")


func test_the_kit_comes_up_only_if_the_guild_sent_some() -> void:
	var bare := H.quiet_sim({}, [_who("a1")])
	var bare_id := _debriefed(bare, ["a1"])
	H.ask(bare, bare_id, ["ask_self"])
	assert_false(_offered(bare, bare_id).has("ask_kit"))
	var kitted := H.quiet_sim({}, [_who("a1")])
	var kitted_id := _debriefed(kitted, ["a1"], 20, [H.stored_uid(kitted, "guild_shield")])
	H.ask(kitted, kitted_id, ["ask_self"])
	assert_true(_offered(kitted, kitted_id).has("ask_kit"))


func test_talk_from_the_road_lands_on_another_slip() -> void:
	var sim := H.quiet_sim({"visible_tags": ["undead"]}, [_who("a1")], {"debrief_talk.rumour_percent": 100})
	var party_id := _debriefed(sim, ["a1"])
	var other := Quest.new()
	other.id = "q9"
	other.title = "The Other Job"
	other.hidden_hazards.assign(["undead"])
	sim.quests["q9"] = other
	sim.board.append("q9")
	H.ask(sim, party_id, ["ask_out_there"])
	assert_string_contains(H.said(sim, party_id), "The Other Job")
	assert_eq(other.notes.size(), 1)
	assert_string_contains(str(other.notes[0]), "Heard from the party back from \"Test quest q1\"")
	assert_true(sim.data.rumour_lines["undead"].any(func(line: String) -> bool: return str(other.notes[0]).ends_with(line)))


func test_questions_are_free_asked_once_and_never_move_the_main_rolls() -> void:
	var sim := H.quiet_sim({"hidden_hazards": ["beasts"]}, [_who("a1"), _who("a2")])
	var party_id := _debriefed(sim, ["a1", "a2"])
	var slots := sim.calendar.slots_left
	var before := sim.rng.state
	H.ask_everything(sim, party_id)
	assert_eq(sim.calendar.slots_left, slots, "talking takes no time")
	assert_eq(sim.rng.state, before, "talking draws on the conversation's own generator")
	assert_false(_offered(sim, party_id).has("about_job"), "every question about the job has been asked")
	assert_false(_offered(sim, party_id).has("about_party"))
	assert_false(sim.choose(Simulation.debrief_key(party_id), "ask_rank")["ok"], "and each only once")


func test_filing_the_debrief_or_the_end_of_the_day_closes_it() -> void:
	var sim := H.quiet_sim({}, [_who("a1")])
	var party_id := _debriefed(sim, ["a1"])
	assert_true(sim.end_debrief(party_id)["ok"])
	var talk := sim.conversation_view(Simulation.debrief_key(party_id))
	assert_true(talk["ended"])
	assert_eq(talk["end_reason"], "filed")
	assert_eq(talk["transcript"][talk["transcript"].size() - 1]["text"], "Goodbye.", "they say goodbye")
	assert_false(sim.end_debrief(party_id)["ok"], "only once")
	var later := H.quiet_sim({}, [_who("a1")])
	var later_id := _debriefed(later, ["a1"])
	later._close_debriefs()
	assert_eq(later.conversation_view(Simulation.debrief_key(later_id))["end_reason"], "day_over",
		"the night closes a debrief still open")
	later.end_day()
	assert_true(later.conversation_view(Simulation.debrief_key(later_id)).is_empty(),
		"and the new day lets go of it (FinishedTalks)")
	assert_false(later.end_debrief(later_id)["ok"], "it cannot be filed after")


func test_how_each_did_is_judged_from_skill_rank_and_nerve() -> void:
	var data := H.custom_data([H.quest("q1")], [])
	var quest := Quest.new()
	quest.true_rank = 3
	quest.visible_tags.assign(["undead"])
	var strong := Adventurer.new()
	strong.id = "strong"
	strong.true_rank = 5
	strong.rank_on_file = 3
	strong.skills = {"undead": 3}
	var weak := Adventurer.new()
	weak.id = "weak"
	weak.true_rank = 1
	weak.rank_on_file = 3
	var party := Party.new()
	DebriefTalk.assess(party, quest, [strong, weak], data)
	assert_eq(party.member_bands["strong"], "carried")
	assert_eq(party.member_bands["weak"], "froze")
	assert_eq(party.file_gaps["strong"], "above")
	assert_eq(party.file_gaps["weak"], "below")
