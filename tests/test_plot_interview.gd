extends GutTest
## A plot client's own questions at the posting interview (plot P4 brief,
## 7.1 to 7.6): the slip's open questions as topics under their heading,
## with the dial; gates on questions asked and facts known; each asked once;
## the cost in each approach; the narration and the answer for the mood; the
## fact heard, its source and how sure; the fact counting at dispatch and
## bringing an observed beat; a client walking out on a question; and a
## client's lie, marked as the clerk can read it, and the truth it gives way
## to, pressed or faced with what the clerk knows (8.1 to 8.3; INT-1 to INT-6,
## SCR-1, FCT-3, RES-3, QST-4, VAR-1).

const H := preload("res://tests/helpers.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

const PLOT := "barrow_rising"
const GRAVES := "plot:barrow_rising:hollin_graves:graves"
const BELLS := "plot:barrow_rising:hollin_graves:bells"
const STONES := "plot:barrow_rising:standing_stones:stones"
const DROWNED := "plot:barrow_rising:drowned_bell:drowned_bell"
const FROM_BELOW := "barrow_rising/from_below"
const SEEN := "The earth was heaped outward, sir, as if pushed up from beneath."
const HAND := "barrow_rising/hand_sigil"
const PLAGUE_YEAR := "barrow_rising/plague_year_only"
## Jory Brask on the bells, lying and giving way.
const NO_ONE := "No one, I swear it. The door is barred from inside."
const ASH := "Nobody I could name. But the first morning there was a hand drawn in ash on the lychgate, fingers spread. I scrubbed it off before the village was up. I'd sooner nobody had seen it."
## And on the graves.
const ROBBERS := "Robbers, digging for rings. Same as any churchyard."
const PLAGUE := "Nobody dug them, and you've heard as much already. It was only the plague-year graves. Every one from that summer opened, and not one either side of it."


func _sim_with(change: Callable = func(_content: Dictionary) -> void: pass, overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	return Simulation.new(PlotHelpers.plot_content_with(change, PlotHelpers.plot_data(settings)), 1)


static func _graves(content: Dictionary) -> Dictionary:
	return PlotHelpers.slip_in(content, PLOT, "hollin_graves", "graves")


## The yardmaster's questions about the bells, to change.
static func _asked_of_bells(content: Dictionary) -> Array:
	return PlotHelpers.slip_in(content, PLOT, "hollin_graves", "bells")["interview"]["questions"]


## The sexton's questions, to change.
static func _asked_of_graves(content: Dictionary) -> Array:
	return _graves(content)["interview"]["questions"]


## A question shaped as the fixture's, with some fields given.
static func _question(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "topic": "about the " + id, "prompt": "Ask about the %s." % id, "cost": 1,
		"after_mode": "any", "after_nodes": [], "after_facts": [], "answer": "That's the %s." % id, "warm": "",
		"pressing": "", "reveals": "", "conf": "", "lie": false, "truth": "", "truth_fact": "", "gives_pressing": false,
		"gives_fact": ""}
	out.merge(fields, true)
	return out


## Plays to the morning a plot client walks in, and sees them. The intake's key.
func _see(sim: Simulation, quest_id: String = GRAVES, most_days: int = 40) -> String:
	assert_true(PlotHelpers.play_until(sim, func(s: Simulation) -> bool: return s.intake.has(quest_id), most_days),
		"%s came in" % quest_id)
	sim.see_client(quest_id)
	return Simulation.intake_key(quest_id)


## The slip's questions on the sheet now.
func _questions(sim: Simulation, key: String) -> Array:
	return (sim.conversation_view(key)["choices"] as Array).filter(func(choice: Dictionary) -> bool:
		return str(choice["id"]).begins_with("slip:"))


func _ids(choices: Array) -> Array:
	return choices.map(func(choice: Dictionary) -> String: return str(choice["id"]))


func _lines(sim: Simulation, key: String) -> int:
	return (sim.conversation_view(key)["transcript"] as Array).size()


## What was said since the transcript was n lines long: [speaker, text] each.
func _said_since(sim: Simulation, key: String, since: int) -> Array:
	return (sim.conversation_view(key)["transcript"] as Array).slice(since).map(func(line: Dictionary) -> Array:
		return [str(line["speaker"]), str(line["text"])])


func _known(sim: Simulation) -> Dictionary:
	return (sim.plot_world as PlotWorld).known


# --- On the sheet (7.1, 7.2, 7.6) --------------------------------------------------------


func test_an_ordinary_clients_sheet_has_no_questions_and_no_dial() -> void:
	# INT-1, PB69: with a plot running, a client from the ordinary pool is seen as ever.
	var sim := PlotHelpers.plot_sim(1)
	var ordinary: Array = sim.intake.filter(func(quest_id: String) -> bool:
		return not Quest.is_plot_def((sim.quests[quest_id] as Quest).def_id))
	assert_false(ordinary.is_empty(), "an ordinary client came in")
	sim.see_client(str(ordinary[0]))
	var key := Simulation.intake_key(str(ordinary[0]))
	var view := sim.conversation_view(key)
	assert_false(view.has("approaches"), "no dial")
	assert_false((view["choices"] as Array).any(func(choice: Dictionary) -> bool:
		return choice.has("topic") or choice.has("heading")), "nothing printed as a topic")
	assert_has(_ids(view["choices"]), "ask_hands", "the intake's own questions")
	assert_false(sim.ask(key, "slip:what_seen", "warm")["ok"], "nothing to ask in an approach")


func test_a_plot_clients_open_questions_are_topics_under_their_heading_with_the_dial() -> void:
	# INT-1, INT-2, SCR-1, PB70: the sheet shows the prompt.
	var sim := _sim_with()
	var key := _see(sim)
	var view := sim.conversation_view(key)
	assert_eq(_questions(sim, key), [{"id": "slip:what_seen", "text": "Ask what he saw.", "heading": "About the job",
		"topic": true, "more": false, "long": false}], "the one with no gate; the one after it waits, unhinted")
	assert_eq(str((view["choices"] as Array)[0]["id"]), "slip:what_seen", "the topics come first")
	for own: String in ["ask_hands", "ask_tried", "ask_else", "talk_fee", "turn_away"]:
		assert_has(_ids(view["choices"]), own, "the intake's own %s is still there" % own)
	assert_eq(_ids(view["approaches"]), ["warm", "businesslike", "pressing"], "the dial shows")


func test_a_question_is_asked_once_and_opens_the_one_after_it() -> void:
	# INT-2, PB71: what was asked is the conversation's flags.
	var sim := _sim_with()
	var key := _see(sim)
	assert_true(sim.ask(key, "slip:what_seen", "businesslike")["ok"])
	assert_eq(_ids(_questions(sim, key)), ["slip:anything_taken"], "asked, it goes, and the next opens")
	assert_has((sim.conversations[key] as Conversation).flags, "slip_asked:what_seen")
	assert_false(sim.ask(key, "slip:what_seen", "warm")["ok"], "not asked twice")
	assert_false(sim.ask(key, "slip:no_such_question", "warm")["ok"])
	assert_false(sim.ask(key, "ask_hands", "warm")["ok"], "the intake's own questions are chosen, not asked")
	assert_true(sim.ask(key, "slip:anything_taken", "warm")["ok"])
	assert_eq(_questions(sim, key), [], "nothing left to ask")
	assert_false(sim.conversation_view(key).has("approaches"), "the dial goes with the last question")
	assert_true(sim.choose(key, "ask_hands")["ok"], "and the rest of the interview goes on")


func test_a_gate_opens_on_any_or_all_it_names_and_on_a_fact_known_from_elsewhere() -> void:
	# INT-2, FCT-8: a fact counts at any confidence and from any source.
	var sim := _sim_with(func(content: Dictionary) -> void:
		var questions := _asked_of_graves(content)
		questions.append(_question("both", {"after_mode": "all", "after_nodes": ["what_seen", "anything_taken"]}))
		questions.append(_question("either", {"after_nodes": ["anything_taken"], "after_facts": ["cold_marks"]}))
		questions.append(_question("frost", {"after_facts": ["cold_marks"]}))
		questions.append(_question("frost_seen", {"after_mode": "all", "after_nodes": ["what_seen"],
			"after_facts": ["cold_marks"]})))
	var key := _see(sim)
	assert_eq(_ids(_questions(sim, key)), ["slip:what_seen"])
	CaseNotes.learn(sim, "barrow_rising/cold_marks", CaseNotes.NOTICED, "someone", "hearsay")
	assert_eq(_ids(_questions(sim, key)), ["slip:what_seen", "slip:either", "slip:frost"],
		"a fact a party brought back, as hearsay")
	sim.ask(key, "slip:what_seen", "warm")
	assert_eq(_ids(_questions(sim, key)), ["slip:anything_taken", "slip:either", "slip:frost", "slip:frost_seen"])
	sim.ask(key, "slip:anything_taken", "warm")
	assert_eq(_ids(_questions(sim, key)), ["slip:both", "slip:either", "slip:frost", "slip:frost_seen"],
		"all, once both are asked")


func test_a_question_costing_two_or_more_is_marked_long() -> void:
	# PB86: the standing stones' shepherd's question about the ring.
	var sim := _sim_with()
	var key := _see(sim, STONES, 60)
	var questions := _questions(sim, key)
	assert_eq(_ids(questions), ["slip:missing_stone"])
	assert_true(bool(questions[0]["long"]))


func test_the_slip_lines_name_only_the_prompt_and_the_topic() -> void:
	# Plot P4 brief, 9: the sheet's label is the prompt, the narration is made from the topic.
	var def: Dictionary = PlotHelpers.plot_data().talk_topics["topics"]["slip"]
	var holes := func(text: String) -> Array:
		return RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(text).map(func(found: RegExMatch) -> String:
			return found.get_string(1))
	assert_eq(holes.call(str(def["label"])), ["prompt"])
	for approach: String in ["warm", "businesslike", "pressing"]:
		assert_false((def["ask"][approach] as Array).is_empty(), approach)
		for line: Variant in def["ask"][approach]:
			assert_eq(holes.call(str(line)), ["topic"], str(line))


# --- Asking (7.3, 7.4) ---------------------------------------------------------------------


func test_the_clerk_asks_in_the_dials_words_and_the_client_answers_for_the_mood() -> void:
	# INT-3, INT-4, PB70, PB74: a mood line in place of the answer, never beside it;
	# businesslike is the plain answer, and so is pressing where nothing is written for it.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_graves(content)["interview"]["patience"] = "desperate"
		var questions := _asked_of_graves(content)
		for approach: String in ["warm", "businesslike", "pressing", "pressed"]:
			questions.append(_question(approach, {"topic": "what he saw", "answer": SEEN, "warm": "Since you ask kindly, sir.",
				"pressing": "All right, all right." if approach == "pressed" else ""})))
	var key := _see(sim)
	var heard := {
		"warm": [["narrator", "You ask, gently, what he saw."], ["client", "Since you ask kindly, sir."]],
		"businesslike": [["narrator", "You ask what he saw."], ["client", SEEN]],
		"pressing": [["narrator", "You ask what he saw, and don't look away."], ["client", SEEN]],
		"pressed": [["narrator", "You ask what he saw, and don't look away."], ["client", "All right, all right."]],
	}
	for question: String in heard:
		var before := _lines(sim, key)
		assert_true(sim.ask(key, "slip:" + question, "pressing" if question == "pressed" else question)["ok"])
		assert_eq(_said_since(sim, key, before), heard[question], "%s: the narration, then the client" % question)
	var last: Dictionary = (sim.conversation_view(key)["transcript"] as Array).back()
	assert_eq(str(last["name"]), "Osric Pye", "the client speaks under their name")


func test_an_answer_says_its_variant_for_the_plots_flags() -> void:
	# VAR-1: every answer is a line.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_asked_of_graves(content)[0]["answer"] = {"text": SEEN, "variants": [
			{"requires": ["hollin_graves_salted"], "excludes": [], "text": "Salt on every one of them now, sir."}]})
	var key := _see(sim)
	(sim.plot_world as PlotWorld).flags["hollin_graves_salted"] = sim.calendar.day
	var before := _lines(sim, key)
	sim.ask(key, "slip:what_seen", "warm")
	assert_eq(_said_since(sim, key, before).back(), ["client", "Salt on every one of them now, sir."])


func test_a_question_costs_its_patience_moved_by_the_approach_and_nothing_else() -> void:
	# INT-3, PB72, PB73: the sexton is seen only once, so has the default temperament.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_graves(content)["interview"]["patience"] = "desperate"
		_asked_of_graves(content).append(_question("long", {"cost": 2}))
		_asked_of_graves(content).append(_question("free", {"cost": 0})))
	var key := _see(sim)
	var quest: Quest = sim.quests[GRAVES]
	var long_one := _question("long", {"cost": 2})
	assert_eq(PlotInterview.temperament(sim, quest, "discipline"), sim.tuning.get_int("temperament.default"))
	assert_eq(PlotInterview.cost(sim, quest, long_one, "warm"), 2)
	assert_eq(PlotInterview.cost(sim, quest, long_one, "businesslike"), 2, "no discount at the default discipline")
	assert_eq(PlotInterview.cost(sim, quest, long_one, "pressing"), 3, "pressing costs one more")
	for approach: String in ["warm", "businesslike", "pressing"]:
		assert_eq(PlotInterview.cost(sim, quest, _question("free", {"cost": 0}), approach), 0, "free %s" % approach)
	assert_eq(PlotInterview.source(sim, quest), "quest:" + GRAVES, "someone seen only once")
	var talk: Conversation = sim.conversations[key]
	var before := talk.patience
	sim.ask(key, "slip:long", "pressing")
	assert_eq(talk.patience, before - 3, "spent from the client's patience")
	sim.ask(key, "slip:free", "pressing")
	assert_eq(talk.patience, before - 3, "a free question costs nothing, even pressed")
	assert_true(sim.events.events.all(func(event: Dictionary) -> bool: return event["type"] != "pressed_hard"),
		"a client pressed remembers nothing of it")

	# Jory Brask, the yardmaster, is on the staff: his own discipline counts,
	# and his bond with the clerk does not move.
	var bells_key := Simulation.intake_key(BELLS)
	sim.see_client(BELLS)
	var bells: Quest = sim.quests[BELLS]
	assert_eq(PlotInterview.source(sim, bells), "jory_brask")
	var jory: Person = sim.staff["jory_brask"]
	jory.temperament_overrides["discipline"] = 80
	assert_eq(PlotInterview.cost(sim, bells, long_one, "businesslike"), 1, "a disciplined client takes it plainly")
	assert_eq(PlotInterview.cost(sim, bells, _question("one"), "businesslike"), 1, "never below 1")
	var bond := [jory.trust, jory.liking]
	assert_true(sim.ask(bells_key, "slip:who_rings", "pressing")["ok"])
	assert_eq([jory.trust, jory.liking], bond, "only patience moves")


func test_a_client_whose_patience_runs_out_on_a_question_walks_out() -> void:
	# INT-3: as on any other question, once the answer is said.
	var sim := _sim_with()
	var key := _see(sim)
	(sim.conversations[key] as Conversation).patience = 2
	var before := _lines(sim, key)
	assert_true(sim.ask(key, "slip:what_seen", "pressing")["ok"])
	var view := sim.conversation_view(key)
	assert_true(bool(view["ended"]))
	assert_eq(str(view["end_reason"]), "walked_out")
	assert_eq(_said_since(sim, key, before)[1], ["client", SEEN], "the answer, then the walking out")
	assert_false(sim.intake.has(GRAVES), "gone from the desk")
	assert_eq((sim.quests[GRAVES] as Quest).status, Quest.Status.WALKED_OUT)
	assert_true(CaseNotes.knows(sim, FROM_BELOW), "what they said before they went is kept")


# --- Facts heard (7.5) -----------------------------------------------------------------------


func test_an_answer_writes_its_fact_in_the_case_notes_as_heard_from_the_client() -> void:
	# INT-6, PB75.
	var sim := _sim_with()
	var key := _see(sim)
	sim.ask(key, "slip:what_seen", "warm")
	var entry: Dictionary = _known(sim)[FROM_BELOW]
	assert_eq(str(entry["how"]), CaseNotes.HEARD)
	assert_eq(str(entry["from"]), "quest:" + GRAVES, "someone seen once is their quest")
	assert_eq(str(entry["confidence"]), "likely", "at the question's confidence")
	assert_eq(int(entry["day"]), sim.calendar.day)
	var line: Dictionary = sim.view()["case_notes"][0]["lines"][0]
	assert_eq(str(line["text"]), "The graves were opened from below, not dug from above.")
	assert_eq(str(line["from"]), "Osric Pye, at the desk")
	assert_eq(str(line["sure"]), "Likely")
	var learned := PlotHelpers.plot_events(sim, "plot_fact_learned")
	assert_eq(str(learned.back()["facts"]["how"]), "heard")
	assert_eq(str(learned.back()["facts"]["fact"]), "from_below")


func test_hearsay_from_a_second_client_makes_it_likely() -> void:
	# FCT-3: two clients are two sources.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_asked_of_graves(content)[0]["conf"] = "hearsay"
		(PlotHelpers.slip_in(content, PLOT, "hollin_graves", "bells")["interview"]["questions"] as Array).append(
			_question("graves", {"reveals": "from_below", "conf": "hearsay"})))
	var key := _see(sim)
	sim.ask(key, "slip:what_seen", "warm")
	assert_eq(str(_known(sim)[FROM_BELOW]["confidence"]), "hearsay")
	sim.see_client(BELLS)
	sim.ask(Simulation.intake_key(BELLS), "slip:graves", "warm")
	assert_eq(str(_known(sim)[FROM_BELOW]["confidence"]), "likely")
	assert_eq(_known(sim)[FROM_BELOW]["sources"], ["quest:" + GRAVES, "jory_brask"])


func test_a_fact_heard_at_the_desk_counts_at_dispatch() -> void:
	# RES-3: the shepherd tells of the binding stone; a party covering undead comes back disrupted.
	var sim := _sim_with()
	var key := _see(sim, STONES, 60)
	sim.ask(key, "slip:missing_stone", "warm")
	assert_true(CaseNotes.knows(sim, "barrow_rising/binding_stone"))
	assert_true(H.post(sim, STONES, "D", 1)["ok"], "posted")
	var party := _send_covering(sim, STONES, "undead")
	assert_eq((sim.plot_world as PlotWorld).quests[STONES]["facts_at_dispatch"][str(party.id)],
		["barrow_rising/binding_stone"])
	_force(sim, party, "clean_success")
	assert_eq(PlotResults.band_for(sim, party, sim.quests[STONES]), "disrupted")


func test_an_observed_beat_comes_the_morning_after_its_fact_is_heard() -> void:
	# QST-4: the drowned bell, observed on the fact the sexton tells.
	var sim := _sim_with(func(content: Dictionary) -> void:
		var bell := PlotHelpers.beat_in(content, PLOT, "drowned_bell")
		bell["appear"] = {"days": [0, 0], "after_flag": "", "at_progress_pct": 0}
		bell["window_days"] = 60
		for fact: Dictionary in PlotHelpers.beat_in(content, PLOT, "hollin_graves")["facts"]:
			if fact["id"] == "from_below":
				bell["facts"] = [fact.duplicate(true)])
	var key := _see(sim)
	assert_false(sim.intake.has(DROWNED), "not while nothing is known")
	sim.ask(key, "slip:what_seen", "warm")
	assert_false(sim.intake.has(DROWNED), "not the day it is heard")
	sim.end_day()
	assert_true(sim.intake.has(DROWNED), "the morning after")


# --- Lies (8.1 to 8.3) ----------------------------------------------------------------------


func test_a_lie_that_gives_way_pressed_is_told_warmly_or_plainly_and_the_truth_pressed() -> void:
	# INT-5, PB77, PB78: pressing is the dial alone; the truth teaches truth_fact,
	# and the lie nothing.
	var sim := _sim_with(func(content: Dictionary) -> void:
		for approach: String in ["warm", "businesslike"]:
			var again: Dictionary = _asked_of_bells(content)[0].duplicate(true)
			again["id"] = approach
			_asked_of_bells(content).append(again))
	var key := _see(sim, BELLS)
	for approach: String in ["warm", "businesslike"]:
		var before := _lines(sim, key)
		assert_true(sim.ask(key, "slip:" + approach, approach)["ok"])
		assert_eq(_said_since(sim, key, before)[1], ["client", NO_ONE], "asked %s, the lie" % approach)
		assert_true(bool((sim.conversations[key] as Conversation).transcript.back().get("lie", false)), "said as a lie")
	assert_false(CaseNotes.knows(sim, HAND), "a lie teaches nothing")
	var before := _lines(sim, key)
	sim.ask(key, "slip:who_rings", "pressing")
	assert_eq(_said_since(sim, key, before), [["narrator", "You ask who could be ringing them, and don't look away."],
		["client", ASH]], "pressed, the truth")
	assert_false((sim.conversations[key] as Conversation).transcript.back().has("lie"), "the truth is no lie")
	var entry: Dictionary = _known(sim)[HAND]
	assert_eq([str(entry["how"]), str(entry["from"]), str(entry["confidence"])], [CaseNotes.HEARD, "jory_brask", "hearsay"],
		"heard from him, at the question's confidence")


func test_a_lie_that_holds_is_told_pressed_in_its_pressing_line_where_one_is_written() -> void:
	# INT-5, PB74: without gives_pressing, pressing gets the lie, in the tone's words.
	var sim := _sim_with(func(content: Dictionary) -> void:
		_asked_of_bells(content).append(_question("plain_lie", {"lie": true, "truth": "The truth.",
			"gives_fact": "cold_marks"}))
		_asked_of_bells(content).append(_question("hard_lie", {"lie": true, "truth": "The truth.",
			"gives_fact": "cold_marks", "pressing": "I said no one, didn't I?"})))
	var key := _see(sim, BELLS)
	var before := _lines(sim, key)
	sim.ask(key, "slip:plain_lie", "pressing")
	sim.ask(key, "slip:hard_lie", "pressing")
	assert_eq(_said_since(sim, key, before), [["narrator", "You ask about the plain_lie, and don't look away."],
		["client", "That's the plain_lie."], ["narrator", "You ask about the hard_lie, and don't look away."],
		["client", "I said no one, didn't I?"]])
	var transcript := (sim.conversations[key] as Conversation).transcript
	assert_true(bool(transcript[-1].get("lie", false)) and bool(transcript[-3].get("lie", false)), "both said as lies")


func test_a_clerk_who_knows_the_fact_gets_the_truth_in_any_tone() -> void:
	# INT-5, PB77, PB78: asked before the sexton is heard, the yardmaster lies,
	# and the question is gone; a clerk who knows the graves were opened from
	# below gets the truth asked warmly.
	var sim := _sim_with(func(content: Dictionary) -> void:
		var again: Dictionary = _asked_of_bells(content)[1].duplicate(true)
		again["id"] = "what_opened_later"
		_asked_of_bells(content).append(again))
	var key := _see(sim)
	var bells_key := Simulation.intake_key(BELLS)
	sim.see_client(BELLS)
	var before := _lines(sim, bells_key)
	sim.ask(bells_key, "slip:what_opened", "warm")
	assert_eq(_said_since(sim, bells_key, before)[1], ["client", ROBBERS], "not knowing, the lie")
	assert_false(CaseNotes.knows(sim, PLAGUE_YEAR))
	sim.ask(key, "slip:what_seen", "warm")
	assert_true(CaseNotes.knows(sim, FROM_BELOW))
	assert_does_not_have(_ids(_questions(sim, bells_key)), "slip:what_opened", "a question answered with a lie is gone")
	before = _lines(sim, bells_key)
	sim.ask(bells_key, "slip:what_opened_later", "warm")
	assert_eq(_said_since(sim, bells_key, before)[1], ["client", PLAGUE], "knowing, the truth, asked warmly")
	assert_eq(str(_known(sim)[PLAGUE_YEAR]["confidence"]), "likely")


func test_a_clients_lie_shows_as_the_clerks_rank_allows() -> void:
	# PB79, PB80: read against interview.liar_charisma, 12, as a chat's lie is:
	# nothing before the first promotion, the shifty aside from rank 1, italics
	# from rank 4.
	var lying := func(content: Dictionary) -> void:
		PlotHelpers.slip_in(content, PLOT, "hollin_graves", "bells")["interview"]["patience"] = "desperate"
		for id: String in ["at_0", "at_1", "at_4"]:
			_asked_of_bells(content).append(_question(id, {"lie": true, "truth": "The truth.", "gives_pressing": true}))
	var sim := _sim_with(lying)
	var key := _see(sim, BELLS)
	var asides: Array = []
	for line: Dictionary in sim.data.lines_generic["lines"]:
		if line["kind"] == "shifty":
			for text: String in line["text"]:
				asides.append(text.replace("{name}", "Jory Brask"))
	var shown := {}
	for rank: int in [0, 1, 4]:
		sim.clerk_rank = rank
		sim.ask(key, "slip:at_%d" % rank, "warm")
		var line: Dictionary = (sim.conversation_view(key)["transcript"] as Array).back()
		shown[rank] = [str(line.get("mark", "")), str(line.get("aside", ""))]
		assert_false(line.has("lie"), "a line's lie is never in a view")
	assert_eq(shown[0], ["", ""], "rank 0 reads no one")
	assert_eq(shown[1][0], "aside")
	assert_has(asides, shown[1][1], "the shifty aside, with his name")
	assert_eq(shown[4], ["italics", ""])

	var hard_to_read := _sim_with(lying, {"interview.liar_charisma": 13})
	key = _see(hard_to_read, BELLS)
	hard_to_read.clerk_rank = 1
	hard_to_read.ask(key, "slip:at_1", "warm")
	var unread: Dictionary = (hard_to_read.conversation_view(key)["transcript"] as Array).back()
	assert_false(unread.has("mark"), "a read score under interview.liar_charisma reads nothing")
	assert_true(bool((hard_to_read.conversations[key] as Conversation).transcript.back()["lie"]), "still a lie")


func test_a_client_kept_overnight_remembers_what_was_asked() -> void:
	# PB71: the flags are the conversation's; a lie told yesterday stands.
	var sim := _sim_with()
	var key := _see(sim, BELLS)
	sim.ask(key, "slip:who_rings", "warm")
	sim.end_day()
	assert_true(sim.intake.has(BELLS), "still waiting")
	sim.see_client(BELLS)
	assert_eq(_ids(_questions(sim, key)), ["slip:what_opened"], "what was asked is not asked again")
	assert_has((sim.conversations[key] as Conversation).flags, "slip_asked:who_rings")


# --- Helpers for sending -----------------------------------------------------------------


## Sends one adventurer free who will go and has the skill for a tag. The party.
func _send_covering(sim: Simulation, quest_id: String, tag: String) -> Party:
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.is_offered(sim.knowledge) or adventurer.skill(tag) < 1:
			continue
		var sent := H.send(sim, quest_id, [adventurer.id])
		if sent["ok"]:
			return sim.find_party(int(sent["party_id"]))
	fail_test("nobody with %s would go on %s" % [tag, quest_id])
	return null


## Makes the party's trip come out at a main tier, home tomorrow, unhurt.
func _force(sim: Simulation, party: Party, tier_id: String) -> void:
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == tier_id:
			party.tier = tier.duplicate(true)
	party.reached_work = true
	party.returns = true
	party.word_day = 0
	party.return_day = sim.calendar.day + 1
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
