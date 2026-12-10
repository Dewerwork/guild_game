extends GutTest
## A plot quest's debrief in parts (plot P3 brief, 8.4, 8.5): the parts in
## order with a death first; each ending; the bad ending a party's
## temperament picks; the harm phrase; concerns and what should happen next
## by band; what the party noticed, said by whoever noticed it best, in their
## own words, or vaguer words and no fact when nobody could; the asked ones
## as the clerk's questions, each once; a member who holds back; and lines
## that change with the flags (DEB-1 to DEB-4, DEB-7, VAR-1, PB43, PB45,
## PB46).

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"
const GRAVES := "plot:barrow_rising:hollin_graves:graves"


func _sim_with(change: Callable = func(_content: Dictionary) -> void: pass, overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	return Simulation.new(PlotHelpers.plot_content_with(change, PlotHelpers.plot_data(settings)), 1)


static func _graves(content: Dictionary) -> Dictionary:
	return PlotHelpers.slip_in(content, PLOT, "hollin_graves", "graves")


## The graves with no disruption condition, so every success disrupts.
static func _plain(content: Dictionary) -> void:
	_graves(content)["disruption"] = {"facts": [], "tags": [], "item": ""}


func _to_graves(sim: Simulation) -> void:
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(GRAVES), 40),
		"the Hollin sexton came in")


## Posts the graves and sends the first of the free adventurers who will
## go, as many as asked for.
func _send(sim: Simulation, size: int = 1) -> Party:
	assert_true(H.post(sim, GRAVES, "D", size)["ok"], "posted")
	var chosen: Array = []
	for adventurer: Adventurer in sim.adventurers:
		if chosen.size() < size and adventurer.is_offered(sim.knowledge) and bool(sim.offer(GRAVES, [adventurer.id])["all_agree"]):
			chosen.append(adventurer.id)
	var sent := H.send(sim, GRAVES, chosen)
	assert_true(sent["ok"], "sent: %s" % [sent])
	return sim.find_party(int(sent.get("party_id", 0)))


func _force(sim: Simulation, party: Party, tier_id: String, reached: bool = true) -> void:
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == tier_id:
			party.tier = tier.duplicate(true)
	party.reached_work = reached
	party.returns = true
	party.word_day = 0
	party.return_day = sim.calendar.day + 1
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
		sim.find_adventurer(member_id).alive = true


func _debrief(sim: Simulation, party: Party) -> Dictionary:
	PlotHelpers.play_to(sim, party.return_day)
	var result := sim.debrief(party.id)
	assert_true(result["ok"], "debriefed: %s" % [result])
	return result


## Sets a member's skill on a quest to exactly rating.
static func _skill(data: GameData, member: Adventurer, skill: String, rating: int) -> void:
	member.trained_skills[skill] = 0
	member.trained_skills[skill] = rating - FieldSkills.rating(member, skill)


## A party of members, for the parts that need only who went.
static func _party_of(members: Array[Adventurer]) -> Party:
	var party := Party.new()
	party.id = 900
	for member: Adventurer in members:
		party.member_ids.append(member.id)
		party.fates[member.id] = Outcome.FATE_NONE
	party.lead_id = members[0].id
	return party


func _slip(sim: Simulation) -> Dictionary:
	return PlotDesk.slip_for(sim.data, GRAVES)


# --- The parts (8.4) -----------------------------------------------------------------


func test_the_parts_are_said_in_order_with_a_death_first() -> void:
	# DEB-1: a death, the ending, the concern, what should happen next.
	var sim := _sim_with(_plain)
	_to_graves(sim)
	var party := _send(sim, 2)
	_force(sim, party, "costly_success")
	var dead := sim.find_adventurer(party.member_ids[1])
	party.fates[dead.id] = Outcome.FATE_DEAD
	dead.alive = false
	var text := str(_debrief(sim, party)["report"]["text"])
	var slip := _slip(sim)
	var parts := ["We lost %s." % dead.name, str(slip["debrief"]["endings"]["done"]),
		str(slip["debrief"]["concern"]["undone"]), str(slip["debrief"]["next"]["undone"])]
	var at := -1
	for part: String in parts:
		var found := text.find(part)
		assert_true(found > at, "\"%s\" after the part before it, in: %s" % [part, text])
		at = found
	assert_eq(text.count("We lost"), 1, "the death is said once, first")
	assert_false(text.contains("Job's done") or text.contains("It's done. Don't ask"), "no generic gist")


func test_each_ending_opens_its_bands() -> void:
	var sim := _sim_with(_plain)
	_to_graves(sim)
	var slip := _slip(sim)
	var members: Array[Adventurer] = [sim.adventurers[0]]
	var party := _party_of(members)
	var endings: Dictionary = slip["debrief"]["endings"]
	var none := {"deaths": [], "injuries": []}
	for band: String in ["disrupted", "costly_disrupted", "hollow", "costly_hollow"]:
		assert_string_starts_with(PlotResults.opening(sim, party, slip, band, none, members, PLOT), str(endings["done"]))
	assert_string_starts_with(PlotResults.opening(sim, party, slip, "repelled", none, members, PLOT), str(endings["driven_off"]))
	assert_string_starts_with(PlotResults.opening(sim, party, slip, "turned_back", none, members, PLOT),
		str(endings["turned_back"]))
	var bad := PlotResults.opening(sim, party, slip, "loud_failure", none, members, PLOT)
	assert_true(bad.begins_with("We're back from Hollin, the opened graves in the churchyard. It went badly."), bad)


func test_a_turned_back_party_without_its_own_ending_uses_the_shared_lines() -> void:
	# DEB-1: turned_back is optional.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_plain(content)
		_graves(content)["debrief"]["endings"]["turned_back"] = "")
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "clean_success", false)
	var report: Dictionary = _debrief(sim, party)["report"]
	assert_false(report.has("plot_opening") and not str(report["plot_opening"]).is_empty())
	assert_true(str(report["text"]).contains("We never"), "the shared lines: %s" % report["text"])


func test_the_bad_ending_fits_the_party() -> void:
	# DEB-7, PB45.
	var sim := _sim_with()
	var entries := [{"temperament": "low_discipline", "text": "Undisciplined."},
		{"temperament": "reckless", "text": "Reckless."}, {"temperament": "low_empathy", "text": "Cold."},
		{"temperament": "any", "text": "Anyone."}]
	var who: Adventurer = sim.adventurers[0]
	var members: Array[Adventurer] = [who]
	who.temperament_overrides = {"discipline": 70, "courage": 50, "empathy": 50}
	assert_eq(PlotResults.bad_ending(sim, entries, members), "Anyone.", "nobody fits: any")
	who.temperament_overrides = {"discipline": 20, "courage": 50, "empathy": 50}
	assert_eq(PlotResults.bad_ending(sim, entries, members), "Undisciplined.")
	who.temperament_overrides = {"discipline": 20, "courage": 80, "empathy": 50}
	assert_eq(PlotResults.bad_ending(sim, entries.slice(1), members), "Reckless.")
	assert_eq(PlotResults.bad_ending(sim, entries, members), "Undisciplined.", "a tie goes to the first written")
	who.temperament_overrides = {"discipline": 70, "courage": 50, "empathy": 10}
	assert_eq(PlotResults.bad_ending(sim, entries, members), "Cold.")
	var other: Adventurer = sim.adventurers[1]
	other.temperament_overrides = {"discipline": 20, "courage": 50, "empathy": 50}
	var third: Adventurer = sim.adventurers[2]
	third.temperament_overrides = {"discipline": 20, "courage": 50, "empathy": 50}
	var three: Array[Adventurer] = [who, other, third]
	assert_eq(PlotResults.bad_ending(sim, entries, three), "Undisciplined.", "the one fitting most")
	who.temperament_overrides = {"discipline": 70, "courage": 50, "empathy": 50}
	assert_eq(PlotResults.bad_ending(sim, entries.slice(0, 1), members), "Undisciplined.", "no any: the first")


func test_the_harm_is_said_with_one_of_the_slips_phrases() -> void:
	var sim := _sim_with()
	_to_graves(sim)
	var slip := _slip(sim)
	var members: Array[Adventurer] = [sim.adventurers[0]]
	var party := _party_of(members)
	var one := PlotResults.harm_line(sim, party, slip, {"injuries": [{"name": "Hal Dray"}]}, PLOT)
	assert_string_starts_with(one, "Hal Dray was ")
	assert_true((slip["debrief"]["harms"] as Array).any(func(harm: String) -> bool: return one == "Hal Dray was %s." % harm), one)
	assert_eq(one, PlotResults.harm_line(sim, party, slip, {"injuries": [{"name": "Hal Dray"}]}, PLOT), "drawn on the plot stream")
	var two := PlotResults.harm_line(sim, party, slip, {"injuries": [{"name": "Hal Dray"}, {"name": "Ina Moss"}]}, PLOT)
	assert_string_starts_with(two, "Hal Dray and Ina Moss were ")
	assert_eq(PlotResults.harm_line(sim, party, slip, {"injuries": []}, PLOT), "", "nobody hurt")


func test_concerns_and_next_by_band() -> void:
	# DEB-2.
	var sim := _sim_with()
	_to_graves(sim)
	var slip := _slip(sim)
	var words: Dictionary = slip["debrief"]
	var members: Array[Adventurer] = [sim.adventurers[0]]
	var party := _party_of(members)
	var none := {"deaths": [], "injuries": []}
	var disrupted := PlotResults.opening(sim, party, slip, "disrupted", none, members, PLOT)
	assert_true(disrupted.ends_with("%s %s" % [words["concern"]["undone"], words["next"]["undone"]]), disrupted)
	var hollow := PlotResults.opening(sim, party, slip, "costly_hollow", none, members, PLOT)
	assert_true(hollow.ends_with("%s %s" % [words["concern"]["unfinished"], words["next"]["unfinished"]]), hollow)
	var repelled := PlotResults.opening(sim, party, slip, "repelled", none, members, PLOT)
	assert_true(repelled.ends_with(str(words["next"]["failure"])), repelled)
	assert_false(repelled.contains(str(words["concern"]["unfinished"])), "no concern after a failure")
	var bells := PlotDesk.slip_for(sim.data, "plot:barrow_rising:hollin_graves:bells")
	var only := PlotResults.opening(sim, party, bells, "hollow", none, members, PLOT)
	assert_true(only.ends_with("%s %s" % [bells["debrief"]["concern"]["undone"], bells["debrief"]["next"]["undone"]]),
		"the only concern written, and its next: %s" % only)


func test_a_line_says_its_variant_when_its_flags_hold() -> void:
	# VAR-1.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["endings"]["done"] = {"text": "Done, plainly.",
			"variants": [{"requires": ["hollin_left_alone"], "excludes": [], "text": "Done, at last."}]})
	_to_graves(sim)
	var slip := _slip(sim)
	var members: Array[Adventurer] = [sim.adventurers[0]]
	var none := {"deaths": [], "injuries": []}
	assert_string_starts_with(PlotResults.opening(sim, _party_of(members), slip, "disrupted", none, members, PLOT),
		"Done, plainly.")
	(sim.plot_world as PlotWorld).flags["hollin_left_alone"] = sim.calendar.day
	assert_string_starts_with(PlotResults.opening(sim, _party_of(members), slip, "disrupted", none, members, PLOT),
		"Done, at last.")


# --- What they noticed (8.5) ---------------------------------------------------------


func test_the_best_member_at_or_above_the_level_notices_ties_to_the_lead() -> void:
	var sim := _sim_with()
	var observation := {"skill": "perception", "level": 2}
	var a: Adventurer = sim.adventurers[0]
	var b: Adventurer = sim.adventurers[1]
	var both: Array[Adventurer] = [a, b]
	_skill(sim.data, a, "perception", 2)
	_skill(sim.data, b, "perception", 3)
	assert_eq(PlotResults.noticer(sim, observation, both, a.id), b, "the best")
	_skill(sim.data, b, "perception", 2)
	assert_eq(PlotResults.noticer(sim, observation, both, b.id), b, "a tie to the lead")
	assert_eq(PlotResults.noticer(sim, observation, both, ""), a, "then the order sent")
	_skill(sim.data, a, "perception", 1)
	_skill(sim.data, b, "perception", 1)
	assert_null(PlotResults.noticer(sim, observation, both, a.id), "nobody at the level")


func test_a_member_says_it_in_their_own_words() -> void:
	# PB46.
	var sim := _sim_with()
	var who: Adventurer = sim.adventurers[0]
	var observation := {"line": "Plain.", "bold": "Bold.", "cautious": "", "chatty": "Chatty.", "reserved": ""}
	who.temperament_overrides = {"courage": 80, "sociability": 80}
	assert_eq(PlotResults.temperament_line(sim.tuning, observation, who, null), "Bold.")
	who.temperament_overrides = {"courage": 50, "sociability": 80}
	assert_eq(PlotResults.temperament_line(sim.tuning, observation, who, null), "Chatty.")
	who.temperament_overrides = {"courage": 10, "sociability": 50}
	assert_eq(PlotResults.temperament_line(sim.tuning, observation, who, null), "Plain.", "cautious is not written")


func test_what_the_party_noticed_is_told_and_learned_and_what_it_missed_is_not() -> void:
	# DEB-3, PB43: the sample's graves: frost marks volunteered (Perception 2),
	# what was in the graves asked (Perception 1), which graves asked (Lore 2).
	var sim := _sim_with(_plain)
	_to_graves(sim)
	var party := _send(sim)
	var member := sim.find_adventurer(party.member_ids[0])
	_skill(sim.data, member, "perception", 2)
	_skill(sim.data, member, "lore", 0)
	_force(sim, party, "clean_success")
	var result := _debrief(sim, party)
	var slip := _slip(sim)
	var text := str(result["report"]["text"])
	assert_true(text.contains("%s: “%s”" % [member.name, slip["observations"][0]["line"]]), "volunteered, by them: %s" % text)
	var known: Dictionary = (sim.plot_world as PlotWorld).known
	assert_eq(str(known["barrow_rising/cold_marks"]["confidence"]), "reported")
	assert_eq(str(known["barrow_rising/cold_marks"]["from"]), member.id)
	var key := Simulation.debrief_key(party.id)
	assert_true(sim.choose(key, "about_job")["ok"])
	var shown: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return choice["text"])
	assert_has(shown, "What was in the graves?")
	assert_has(shown, "Which graves were opened?")
	assert_eq(shown.back(), "Something else.", "before the way back")
	var asked := sim.choose(key, "plot_ask_1")
	assert_true(asked["ok"])
	var said: Array = asked["conversation"]["transcript"]
	assert_eq(str(said.back()["text"]), str(slip["observations"][1]["line"]))
	assert_true(known.has("barrow_rising/nothing_taken"), "learned when asked")
	var shown_again: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return choice["text"])
	assert_does_not_have(shown_again, "What was in the graves?", "each once")
	assert_true(sim.choose(key, "plot_ask_2")["ok"])
	assert_eq(str((sim.conversation_view(key)["transcript"] as Array).back()["text"]), str(slip["observations"][2]["unnoticed"]))
	assert_false(known.has("barrow_rising/plague_year_only"), "nobody had the lore: no fact")


func test_a_party_that_never_reached_the_job_noticed_nothing() -> void:
	var sim := _sim_with(_plain)
	_to_graves(sim)
	var party := _send(sim)
	_force(sim, party, "clean_success", false)
	var report: Dictionary = _debrief(sim, party)["report"]
	assert_eq(report.get("plot_observations", []), [])


func test_an_observation_that_names_bands_is_had_only_from_one_of_them() -> void:
	# The Drive's salt road: what Sloe said, only a party that took him heard.
	# The sample's graves disrupt on every success here.
	for case: Array in [[["hollow", "costly_hollow"], 2], [["disrupted", "costly_disrupted"], 3]]:
		var sim := _sim_with(func(content: Dictionary) -> void:
			_plain(content)
			_graves(content)["observations"][1]["bands"] = case[0])
		_to_graves(sim)
		var party := _send(sim)
		_force(sim, party, "clean_success")
		var heard: Array = _debrief(sim, party)["report"].get("plot_observations", [])
		assert_eq(heard.size(), case[1], "waiting for %s" % [case[0]])
		var questions: Array = heard.map(func(said: Dictionary) -> String: return said["question"])
		assert_eq(questions.has("What was in the graves?"), case[1] == 3)


func test_a_member_who_holds_back_keeps_it_until_asked() -> void:
	# DEB-4: one who would not tell true keeps a volunteered observation back.
	var sim := _sim_with(_plain, {"temperament.honest_at": 50})
	_to_graves(sim)
	var party := _send(sim)
	var member := sim.find_adventurer(party.member_ids[0])
	_skill(sim.data, member, "perception", 2)
	member.temperament_overrides["honesty"] = 0
	if DebriefTalk.tells_true(member, sim.tuning):
		pending("this member tells true whatever their honesty")
		return
	_force(sim, party, "clean_success")
	var result := _debrief(sim, party)
	var line := str(_slip(sim)["observations"][0]["line"])
	assert_false(str(result["report"]["text"]).contains(line), "not told unasked")
	assert_false(CaseNotes.knows(sim, "barrow_rising/cold_marks"))
	var key := Simulation.debrief_key(party.id)
	sim.choose(key, "about_job")
	var shown: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return choice["id"])
	assert_has(shown, "plot_ask_0", "on the list of questions")
	assert_true(sim.choose(key, "plot_ask_0")["ok"])
	assert_true(CaseNotes.knows(sim, "barrow_rising/cold_marks"))
