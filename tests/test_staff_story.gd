extends GutTest
## The staff's stories (R8): each arc's beats happen on their conditions and
## wait as scenes in their room; the plan's three done-when beats; bias breaks
## switch the right rule off for the right people; beats waiting for systems
## not built stay inert and are listed as warnings; a successor's staff record
## is built from their adventurer data; someone else's dead walks back in.

const H := preload("res://tests/helpers.gd")
const ExamsTest := preload("res://tests/test_exams.gd")

const LOSE := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_guild": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]}


func _cast_sim(ids: Array, overrides: Dictionary = {}, others: Array = []) -> Simulation:
	var cast: Array = others.duplicate()
	for sheet: Dictionary in GameData.read_cast("res://data/cast"):
		if ids.has(str(sheet["id"])):
			var copy := sheet.duplicate(true)
			copy["arrives_day"] = 0
			cast.append(copy)
	var all := {"requests.follow_base": 100}
	all.merge(overrides, true)
	return H.with_reactions(H.quiet_sim({}, cast, all))


func _sim(people: Array, overrides: Dictionary = {}) -> Simulation:
	var all := {"requests.follow_base": 100}
	all.merge(overrides, true)
	return H.quiet_sim({}, people, all)


func _member(sim: Simulation, id: String) -> Staff:
	return sim.staff[id]


## Talks to them, answers the waiting scene with the nth choice if it has
## any, and says goodbye. Returns everything said.
func _hear(sim: Simulation, staff_id: String, pick: int = 1) -> Array:
	var out := sim.talk_staff(staff_id)
	assert_true(out["ok"], str(out))
	var key := Simulation.staff_key(staff_id)
	var view: Dictionary = out["conversation"]
	var ids: Array = (view["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))
	if ids.has("scene_%d" % pick):
		view = sim.choose(key, "scene_%d" % pick)["conversation"]
	sim.choose(key, "goodbye")
	return (sim.conversation_view(key)["transcript"] as Array).map(func(line: Dictionary) -> String: return str(line["text"]))


func _said(lines: Array, words: String) -> bool:
	return lines.any(func(line: Variant) -> bool: return str(line).contains(words))


func test_her_hand_is_seen_on_the_third_morning_you_watch_the_infirmary() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var thole := _member(sim, "margery_thole")
	sim.look_in("infirmary")
	assert_eq(str(thole.scene.get("beat", "")), "day_one", "the first morning")
	_hear(sim, "margery_thole")
	for day: int in range(2):
		sim.end_day()
		sim.look_in("infirmary")
		sim.look_in("infirmary")
	assert_eq(str(thole.scene.get("beat", "")), "her_hand", "the third morning watched, not the third look (R8 done-when)")
	var trust := thole.trust
	var lines := _hear(sim, "margery_thole", 1)
	assert_true(_said(lines, "Her right hand shakes"), str(lines))
	assert_true(_said(lines, "Nobody will hear it from me."), "the clerk's answer")
	assert_eq(thole.trust, trust + 8, "you notice her hand and tell nobody")
	assert_true(thole.flags.has("hand_kept"))
	assert_true(thole.scene.is_empty(), "heard")


func test_a_scene_waits_in_their_room_until_heard() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	sim.look_in("infirmary")
	var row: Dictionary = sim.rooms_view()["infirmary"]["staff"]
	assert_true(bool(row["scene"]), "the room shows someone would like a word")
	assert_true(sim.take_notices().any(func(notice: Dictionary) -> bool: return notice["type"] == "staff_word"))
	sim.end_day()
	assert_eq(str(_member(sim, "margery_thole").scene["beat"]), "day_one", "still waiting the next day")
	_hear(sim, "margery_thole")
	assert_false(bool(sim.rooms_view()["infirmary"]["staff"]["scene"]))


func test_jory_tells_you_about_ned_after_you_call_one_of_his_bouts_rightly() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 80}})], LOSE)
	var jory := _member(sim, "jory_brask")
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	sim.test_move(run_id, "hold")
	assert_true(sim.find_run(run_id).is_open(), "losing, and Jory will not stop a brave fighter")
	var trust := jory.trust
	sim.test_move(run_id, "call")
	assert_eq(jory.count("bouts_called_right"), 1, "called, and right: they were losing")
	assert_eq(jory.trust, trust - 2 + 3, "a bout he would not have called, proved right")
	assert_eq(str(jory.scene["beat"]), "the_first_bout", "his first bout comes first")
	_hear(sim, "jory_brask")
	assert_eq(str(jory.scene["beat"]), "ned", "then Ned, as soon as the first is heard")
	var lines := _hear(sim, "jory_brask")
	assert_true(_said(lines, "Ned Fairweather"), str(lines))
	assert_true(_said(lines, "the Bull"))
	assert_true(jory.flags.has("told_ned"))


func test_a_bout_called_while_they_are_winning_is_not_called_right() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 80}})],
		{"exams.base": 1000, "exams.chance_max": 100})
	var run_id := int(sim.order_exam("a1", "D")["run"]["id"])
	sim.test_move(run_id, "hold")
	sim.test_move(run_id, "call")
	assert_eq(_member(sim, "jory_brask").count("bouts_called_right"), 0)


func test_mirabel_offers_linna_patronage_when_she_reaches_c() -> void:
	var sim := _cast_sim(["linna_kesh"])
	var mirabel := _member(sim, "mirabel_lune")
	sim.end_day()
	assert_ne(str(mirabel.scene.get("beat", "")), "linna", "not at E")
	var linna := sim.find_adventurer("linna_kesh")
	linna.true_rank = sim.data.rank_value("C")
	sim.end_day()
	assert_eq(str(mirabel.scene["beat"]), "linna", "R8 done-when")
	var lines := _hear(sim, "mirabel_lune")
	assert_true(_said(lines, "I will stand for you"), str(lines))
	assert_true(linna.flags.has("mirabel_patron"), "the way to Linna's dream is open")


func test_the_quiet_room_ends_low_spirits_and_gives_her_mind_skill_two() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var thole := _member(sim, "margery_thole")
	assert_eq(thole.skill("mind"), 0)
	thole.counts["mind_eased_in_bed"] = 2
	thole.fired_beats.assign(["day_one", "low_spirits", "book_of_beds", "her_hand", "bishops_letter", "joss", "an_orderly"])
	sim.end_day()
	assert_eq(str(thole.scene["beat"]), "the_quiet_room")
	assert_false(Bias.has(thole, "low_spirits"), "bias 1 is gone")
	assert_true(Bias.has(thole, "late_clearing"), "the rest stay")
	assert_eq(thole.skill("mind"), 2)
	assert_true(sim.fixtures_bought.has("quiet_room"), "the curtained bed by the window")
	assert_true(sim.fixtures_view().any(func(row: Dictionary) -> bool: return row["id"] == "quiet_room"))
	assert_false(sim.buy_fixture("quiet_room")["ok"], "it comes with a story, not an order")


func test_the_bell_stops_jory_letting_brave_fighters_go_on() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var jory := _member(sim, "jory_brask")
	jory.fired_beats.assign(["day_one", "the_first_bout", "ned"])
	jory.counts["bouts_called_right"] = 2
	sim.end_day()
	assert_eq(str(jory.scene["beat"]), "the_bell")
	assert_false(Bias.has(jory, "never_call_brave"))
	assert_true(Bias.has(jory, "pushes_brave"), "only bias 1")


func test_mirabels_talk_with_nessa_ends_borrowed_power_for_nessa_alone() -> void:
	var sim := _cast_sim(["nessa_pryce"], {}, [H.adventurer("w2", "Warlock", "D")])
	var mirabel := _member(sim, "mirabel_lune")
	var nessa := sim.find_adventurer("nessa_pryce")
	mirabel.fired_beats.assign(["day_one", "the_font", "the_chalk", "linna", "the_note"])
	nessa.room_today = "magic"
	assert_true(sim.alone_with(mirabel, "nessa_pryce"))
	StaffStory.check(sim)
	assert_eq(str(mirabel.scene["beat"]), "corra")
	assert_false(Bias.has_for(mirabel, "borrowed_power", nessa), "Nessa read as anyone")
	var warlock := sim.find_adventurer("w2")
	warlock.room_today = "hall"
	assert_true(Bias.has_for(mirabel, "borrowed_power", warlock), "any other warlock, still borrowed")
	assert_eq(Bias.reading_margins(mirabel, nessa, false), [] as Array[String])


func test_beats_that_wait_stay_inert_and_are_listed() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var hugh := _member(sim, "hugh_tallis")
	hugh.fired_beats.assign(["day_one", "the_first_charmer", "corvin", "eddas_chapter", "fenn_odo", "lark"])
	for i: int in range(3):
		sim.end_day()
	assert_true(hugh.scene.is_empty(), "the desk waits for the clerk's rank")
	assert_true(Bias.has(hugh, "charm_low"))
	var waiting := sim.data.warnings().filter(func(line: String) -> bool:
		return line.begins_with("Waiting") and not line.begins_with("Waiting: plot"))
	assert_eq(waiting.size(), 7, str(waiting))
	for words: String in ["\"The desk\"", "\"The informer\"", "\"The Waking\"", "\"Saltmarch, at the Chapter\"", "\"The S exam\"", "\"Hugh\"",
			"\"The recall\""]:
		assert_true(waiting.any(func(line: String) -> bool: return line.contains(words)), words)
	# Its effects, when the system comes, break the bias as the sheet says.
	StaffStory.apply(sim, hugh, StaffStory.beat_of(hugh.def, "the_desk")["effects"], {})
	assert_false(Bias.has(hugh, "charm_low"))


## The decisions of 3 December: Thava asks about Saltmarch on her second
## visit, and what she can be told depends on what Maren has told the clerk.
## Taking it to the Chapter waits for inquiries.
func test_thava_asks_about_saltmarch_and_what_maren_has_told_you_decides_the_answers() -> void:
	var sim := _cast_sim(["maren_voss"])
	var thava := _member(sim, "thava_sorn")
	var told := StaffStory.beat_of(thava.def, "saltmarch_told")
	var plain := StaffStory.beat_of(thava.def, "saltmarch")
	assert_false(told.has("waits_for") or plain.has("waits_for"), "the question no longer waits")
	assert_eq(StaffStory.beat_of(thava.def, "saltmarch_chapter")["waits_for"], "inquiries")
	var ids: Array = (thava.def["arc"] as Array).map(func(beat: Dictionary) -> String: return str(beat["id"]))
	assert_lt(ids.find("saltmarch_told"), ids.find("saltmarch"), "the told version is looked at first")
	var asked := {"told_fact": told["when"]["told_fact"]}
	assert_false(StaffStory.holds(sim, thava, asked), "Maren has told the clerk nothing")
	sim.find_adventurer("maren_voss").told_facts.append("maren.saltmarch_passes")
	assert_true(StaffStory.holds(sim, thava, asked))
	var fact: Dictionary = (sim.data.adventurer_def("maren_voss")["facts"] as Array).filter(
		func(entry: Dictionary) -> bool: return str(entry["id"]) == "maren.saltmarch_passes")[0]
	assert_eq(fact["privacy"], "secret", "the honesty rules decide when she tells it")


func test_jory_is_the_informer_whenever_the_silver_ledger_is_drawn() -> void:
	var sim := _cast_sim([])
	var informer := StaffStory.beat_of(_member(sim, "jory_brask").def, "the_informer")
	assert_eq(informer["waits_for"], "threats")
	assert_eq(informer["when"], {}, "nothing else needed, not even the bell")


func test_an_orderly_is_taken_on_from_the_retired() -> void:
	var sim := _cast_sim(["edda_quill"])
	var edda := sim.find_adventurer("edda_quill")
	assert_gte(FieldSkills.rating(edda, "medicine"), 2)
	var thole := _member(sim, "margery_thole")
	thole.fired_beats.assign(["day_one", "low_spirits", "book_of_beds", "her_hand", "bishops_letter", "joss"])
	sim._leave_guild(edda, "story", "retired to write her history")
	sim.end_day()
	assert_eq(str(thole.scene["beat"]), "an_orderly")
	var lines := _hear(sim, "margery_thole", 1)
	assert_true(_said(lines, "Edda Quill has hung up their boots"), str(lines))
	var orderly: Staff = sim.staff.get("orderly_edda_quill")
	assert_not_null(orderly, "a staff record built from her adventurer data")
	assert_eq(orderly.name, "Edda Quill")
	assert_eq(orderly.room, "infirmary")
	assert_eq(str(orderly.def["post"]), "Orderly")
	assert_eq(orderly.skill("wounds"), mini(3, FieldSkills.rating(edda, "medicine")))
	assert_eq(sim.successor_of("edda_quill"), "orderly_edda_quill")
	assert_eq(str(orderly.def["people"]), edda.people)
	assert_true(StaffStory.retirees(sim, {"field_skill": "medicine", "at_least": 2}).is_empty(), "taken on, once")


func test_the_bout_veteran_fights_in_jorys_place() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D"), H.adventurer("r1", "Fighter", "C")])
	var jory := _member(sim, "jory_brask")
	jory.fired_beats.assign(["day_one", "the_first_bout", "brams_axe", "wrong_about_bram", "the_bout_he_wont_call",
		"ned", "beaten"])
	jory.flags.append("shoulder_gone")
	var veteran := sim.find_adventurer("r1")
	veteran.retired = true
	veteran.on_roster = false
	sim.end_day()
	assert_eq(str(jory.scene["beat"]), "the_bout_veteran")
	_hear(sim, "jory_brask", 1)
	assert_eq(sim._opponent_of({"opponent": "d_bout_opponent"}), "bout_veteran_r1", "the veteran fights the bout")
	assert_eq(str(sim.staff["bout_veteran_r1"].def["room"]), "yard")


func test_lark_penhallow_walks_back_in_with_no_back_pay() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], {"tests.enabled": true})
	var hugh := _member(sim, "hugh_tallis")
	hugh.fired_beats.assign(["day_one", "the_first_charmer", "corvin", "eddas_chapter", "fenn_odo"])
	var budget := sim.money.desk_budget
	H.end_days_until(sim, sim.calendar.days_in_month * sim.calendar.months_in_campaign / 2 + 1)
	assert_eq(str(hugh.scene.get("beat", "")), "lark", "in the second half of the year")
	var lark := sim.find_adventurer("lark_penhallow")
	assert_not_null(lark)
	assert_true(lark.on_roster)
	assert_eq(lark.adventurer_class, "Bard")
	var back := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "came_back")
	assert_eq(int(back[0]["facts"]["back_pay"]), 0, "never on your caseload: no back pay from this desk")
	var run := sim.find_run(sim._open_run_for(lark.id))
	assert_not_null(run, "Hugh examines her")
	assert_eq(run.proctor, "hugh_tallis")
	assert_eq(run.attribute, "charisma")
	assert_gte(sim.money.desk_budget, budget - 500)


func test_the_name_is_said_once_on_each_visit() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	var thava := _member(sim, "thava_sorn")
	thava.fired_beats.assign(["the_first_visit", "jory"])
	sim.visits[1] = {"start_day": 1, "end_day": 5, "runs": [], "over": false, "seated": true}
	thava.notes["died_on_visit"] = 1
	thava.notes["dead_name"] = "Ada Merrow"
	StaffStory.check(sim)
	assert_eq(str(thava.scene["beat"]), "the_name")
	var lines := _hear(sim, "thava_sorn")
	assert_true(_said(lines, "Ada Merrow."))
	StaffStory.check(sim)
	assert_true(thava.scene.is_empty(), "once on this visit")


func test_a_replay_tells_the_same_stories() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	for day: int in range(3):
		sim.look_in("infirmary")
		sim.look_in("yard")
		if not _member(sim, "margery_thole").scene.is_empty():
			_hear(sim, "margery_thole")
		sim.end_day()
	var replay := _sim([H.adventurer("a1", "Fighter", "D")])
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
